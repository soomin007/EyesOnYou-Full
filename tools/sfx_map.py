"""소리마다의 모양을 재고, 소리끼리 얼마나 다르게 들리는지와 요원의 총소리와 얼마나 닮았는지를 낸다(docs/design/sfx_map.md).

소리를 들을 수 없는 자리에서 "다 비슷하게 들린다"를 숫자로 찾으려고 만들었다. 사람이 들은 결과가 아니라 귀를 어림한 값이다.

    python tools/sfx_map.py                       지금 게임에서 나는 소리의 표를 낸다(집안, 음역, 잡음, 앞머리, 꼬리, 음높이, 총과 닮은 정도)
    python tools/sfx_map.py --set old             예전 소리만으로. day 는 새로 지은 묶음만, night 는 어두운 방의 것이다
    python tools/sfx_map.py --pack <묶음> --cues <표>   다른 묶음을 잰다. git show 로 꺼낸 예전 묶음과 견줄 때 쓴다
    python tools/sfx_map.py --pairs 30            집안이 다른데 가까운 짝을 가까운 차례로 낸다
    python tools/sfx_map.py --fight               싸움 한복판(곡, 총, 폭발)에 얹었을 때 저마다 얼마나 살아남는지
    python tools/sfx_map.py --sheet <그림.png>     소리마다의 스펙트럼을 한 장에 모은다
    python tools/sfx_map.py --plan <그림.png>      소리끼리의 거리를 평면에 편다. 가까운 두 점은 비슷하게 들릴 소리다
    python tools/sfx_map.py --check               총이 아닌 소리가 총처럼 들리거나, 집안이 다른 두 소리가 너무 가깝거나, 코드가 없는 소리를 부르면 실패

두 소리의 거리는 두 자로 잰다.
  모양  소리마다 열두 가지를 재고, 하나하나를 "뚜렷이 다르다고 느낄 만한 폭"으로 나눠 견준다(STEP).
  그림  귀의 띠마다 느끼는 크기를 시간의 로그 눈금에 놓고, 두 그림이 겹치지 않는 몫을 센다.
거리 0 은 같은 소리이고, 한 물건의 변주끼리는 대개 0.5 아래, 뚜렷이 다른 물건은 2 위에 놓인다.
닮은 정도는 거리가 1 늘 때마다 1/e 로 준다. 사람이 두 자극을 헷갈리는 비율이 이렇게 줄어든다(Shepard 1987).
"""

import argparse
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np

import ear
import sfx_rec
from night_sound import R, ROOT, SFX, db

PHON = 75.0                         # 소리마다 이 크기로 맞춘 다음에 잰다. 큰 소리와 작은 소리의 차이는 여기서 보지 않는다


# ── 한 소리를 잰다 ───────────────────────────────────────────

FW, FHOP = 1024, 128                # 그림을 그리는 창(23ms)과 걸음(3ms)
_F = np.fft.rfftfreq(FW, 1 / R)
_INTO = np.stack([np.clip(1 - np.abs(ear.bark(_F) - b) / 0.5, 0, 1) for b in ear.BANDS])
_MIX = _INTO.T @ ear._SPREAD.T
_SENSE = 10 ** (ear._ear(_F) / 10)
EDGES = np.array([-0.012, 0.008, 0.018, 0.032, 0.052, 0.080, 0.125, 0.20, 0.32, 0.52, 0.85, 1.4, 2.4])      # 그림의 시간 눈금(초). 뒤로 갈수록 성기다


def even(x: np.ndarray) -> np.ndarray:
    """들리는 크기를 PHON 에 맞춘다."""
    for _ in range(3):
        x = x * db(PHON - ear.loudness(x))
    return x


def picture(x: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """0.003초마다 귀의 띠마다 느끼는 크기(시간 x 띠)와 그 시각. 앞에 0.02초의 빈 자리를 둔다."""
    one = np.atleast_2d(x.T) if x.ndim == 2 else x[None]
    win = np.hanning(FW)
    k = win.sum() / 2
    pad = int(0.02 * R)
    heard = []
    for ch in np.pad(one, ((0, 0), (pad + FW // 2, FW))):
        spec = np.fft.rfft(np.lib.stride_tricks.sliding_window_view(ch, FW)[::FHOP] * win, axis=1)
        power = np.abs(spec) ** 2 / k**2 / 2 * (k * k * 4 / (FW * (win**2).sum())) * _SENSE
        level = np.maximum(10 * np.log10(np.einsum("ij,jk->ik", power, _MIX) + 1e-14) + ear.FULL_SCALE, 1e-3)
        heard.append(np.where(level > 40, 2 ** ((level - 40) / 10), (level / 40) ** 2.642) / 3.1)
    got = np.mean(heard, 0)
    return got, np.arange(len(got)) * FHOP / R - 0.02


def weighted(x: np.ndarray) -> np.ndarray:
    """귀의 감도를 곱한 파형"""
    n = len(x)
    f = np.fft.rfftfreq(2 * n, 1 / R)
    return np.fft.irfft(np.fft.rfft(x, 2 * n, axis=0) * (10 ** (ear._ear(f) / 20) if x.ndim == 1 else 10 ** (ear._ear(f) / 20)[:, None]), 2 * n, axis=0)[:n]


def outline(x: np.ndarray) -> np.ndarray:
    """1ms 마다의 크기. 낮은 소리의 물결을 세지 않게 6ms 로 천천히 놓는다."""
    y = np.abs(weighted(x))
    y = y if y.ndim == 1 else np.sqrt((y**2).mean(1))
    k = R // 1000
    raw = y[: len(y) // k * k].reshape(-1, k).max(1)
    out = np.empty_like(raw)
    now = 0.0
    for i, v in enumerate(raw):
        now = max(v, now * np.exp(-1 / 6))
        out[i] = now
    return out


def tone(x: np.ndarray) -> np.ndarray:
    """0.012초마다 [시각, 크기, 음이 이어지는 정도, 음높이(Hz)]. 이어지는 정도는 8~20ms 뒤의 제 모습과 얼마나 같은가이다.
    잡음은 그사이에 제 모습을 잃고, 음은 그대로 간다. 높이가 하나인 띠 잡음도 여기서는 잡음으로 센다."""
    one = weighted(x if x.ndim == 1 else x.mean(1))
    w, hop = 2048, 512
    win = np.hanning(w)
    base = np.fft.irfft(np.abs(np.fft.rfft(win, 2 * w)) ** 2)[:w]
    lag = np.arange(w)
    far = (lag >= int(0.008 * R)) & (lag <= int(0.020 * R))
    near = (lag >= int(R / 2400)) & (lag <= int(R / 55))
    rows = []
    for i in range(0, len(one) + w // 2, hop):
        seg = np.zeros(w)
        cut = one[max(i - w // 2, 0): i + w // 2]
        seg[w - len(cut) if i < w // 2 else 0:][: len(cut)] = cut
        e = float((seg**2).sum())
        if e < 1e-12:
            continue
        ac = np.fft.irfft(np.abs(np.fft.rfft(seg * win, 2 * w)) ** 2)[:w]
        r = ac / (ac[0] + 1e-20) / np.maximum(base / base[0], 0.05)
        keep = float(np.clip(r[far].max(), 0, 1))
        hill = np.zeros(w, bool)
        hill[1:-1] = (r[1:-1] >= r[:-2]) & (r[1:-1] > r[2:]) & (r[1:-1] > 0.05) & near[1:-1]      # 맨 앞의 내리막은 음이 아니라 소리가 둥근 만큼이다
        p = int(np.argmax(hill & (r > 0.88 * r[hill].max()))) if hill.any() else int(R / 100)      # 거의 같은 봉우리가 여럿이면 가장 높은 음을 고른다
        rows.append([i / R, np.sqrt(e), keep, R / p])
    return np.array(rows)


def look(x: np.ndarray) -> dict:
    """한 소리의 모양. 크기는 모두 같게 맞춘 다음에 잰다. 4ms 보다 빨리 솟는 것은 모두 딱 하는 소리로 들리므로 4ms 로 친다."""
    x = even(np.asarray(x, float))
    pic, t = picture(x)
    total = pic.sum(1)
    start = int(np.argmax(total > 0.10 * total.max()))
    z = ear.BANDS
    sums = pic.sum(0)
    mid = float((sums * z).sum() / sums.sum())
    wide = float(np.sqrt((sums * (z - mid) ** 2).sum() / sums.sum()))
    mass = np.cumsum(total) / total.sum()
    head, tail = pic[mass <= max(0.25, mass[start + 2])].sum(0), pic[mass > 0.70].sum(0)
    drift = float((tail * z).sum() / tail.sum() - (head * z).sum() / head.sum())

    env = outline(x)
    top = env.max()
    a, peak = int(np.argmax(env >= 0.10 * top)), int(np.argmax(env))
    first = a                                             # 여러 번 나는 소리는 첫 번째 것이 얼마나 빨리 솟는지를 본다
    while first < peak and (env[first] < 0.45 * top or env[first:first + 25].max() > 1.25 * env[first]):
        first += 1
    b = a + int(np.argmax(env[a:] >= 0.70 * env[first]))
    fall = float(np.where(env >= 0.10 * top)[0][-1] - np.where(env >= 0.60 * top)[0][-1])      # 큰 데가 끝나고 사라지기까지. 봉우리에서 재면 여러 번 나는 소리는 변주마다 달라진다
    whole = float(np.where(env >= 0.05 * top)[0][-1] - a)

    rows = tone(x)
    w = rows[:, 1] ** 2                                   # 큰 자리의 음이 그 소리의 음이다
    keep = float((w * rows[:, 2]).sum() / w.sum())
    sure = w * np.clip((rows[:, 2] - 0.45) / 0.35, 0, 1)
    if sure.sum() > 0.02 * w.sum():
        oct_ = np.log2(rows[:, 3])
        order = np.argsort(oct_)
        cum = np.cumsum(sure[order]) / sure.sum()
        height = float(2 ** oct_[order][np.searchsorted(cum, 0.5)])
        way = np.cumsum(sure) / sure.sum()
        first, last = sure * (way <= max(0.34, way[np.argmax(sure > 0)])), sure * (way > 0.66)
        glide = float(np.clip(12 * ((last * oct_).sum() / max(last.sum(), 1e-12) - (first * oct_).sum() / max(first.sum(), 1e-12)), -14, 14))      # 그보다 큰 것은 대개 옥타브를 잘못 짚은 것이다
    else:
        height, glide = 0.0, 0.0

    # 몇 번 나는가. 3ms 마다의 크기가 새로 솟는 자리를 센다
    k = np.exp(-0.5 * (np.arange(-6, 7) / 2.2) ** 2)
    soft = np.convolve(total, k / k.sum(), "same")
    up = np.maximum(np.diff(soft, prepend=0), 0)
    hits, last_at = 0, -99
    rise = 0.0
    for i in range(len(soft)):
        rise = rise + up[i] if up[i] > 0 else 0.0
        if rise > 0.16 * soft.max():
            if i - last_at > 0.028 * R / FHOP:
                hits += 1
            last_at = i
            rise = 0.0 if up[i] <= 0 else rise
    hits = max(hits, 1)
    # 떨림. 크기의 물결이 4~20Hz 로 흔들리는 폭과 25~150Hz 로 거친 폭이다
    loudpart = env > 0.06 * top
    n = len(env)
    slow = np.fft.irfft(np.fft.rfft(np.log(env + 0.01 * top), 2 * n) * np.exp(-0.5 * (np.fft.rfftfreq(2 * n, 0.001) / 3.0) ** 2), 2 * n)[:n]
    ac = np.log(env + 0.01 * top) - slow
    f = np.fft.rfftfreq(2 * n, 0.001)
    part = lambda lo, hi: float(np.std(np.fft.irfft(np.fft.rfft(ac * loudpart, 2 * n) * ((f >= lo) & (f < hi)), 2 * n)[:n][loudpart])) if loudpart.sum() > 8 else 0.0

    grid = np.stack([pic[(t - t[start] >= lo) & (t - t[start] < hi)].mean(0) if ((t - t[start] >= lo) & (t - t[start] < hi)).any() else np.zeros(len(z)) for lo, hi in zip(EDGES[:-1], EDGES[1:])])
    blur = np.array([0.25, 0.5, 0.25])
    grid = np.apply_along_axis(lambda v: np.convolve(v, blur, "same"), 1, grid)
    return {"mid": mid, "wide": wide, "drift": drift, "rise": max(float(b - a), 4.0), "fall": max(fall, 20.0), "long": max(whole, 25.0), "keep": keep, "height": height, "glide": glide,
            "hits": hits, "sway": part(4, 20), "rough": part(25, 150), "grid": grid / grid.sum()}


def hz(z: float) -> float:
    """귀의 띠(Bark)를 Hz 로"""
    f = np.geomspace(20, 16000, 400)
    return float(np.interp(z, ear.bark(f), f))


# ── 두 소리를 견준다 ─────────────────────────────────────────

# 이만큼 다르면 뚜렷이 다르다고 친다. 솟는 시간과 음역의 가운데와 스펙트럼의 변화는 음색 연구가 되풀이해 찾은 것이라 폭을 좁게 잡았다
STEP = {"mid": 2.6, "rise": 1.5, "fall": 1.5, "long": 1.7, "wide": 1.7, "drift": 3.2, "keep": 0.36, "glide": 7.0, "hits": 1.0, "sway": 0.40, "rough": 0.35, "height": 10.0}
LOG = {"rise", "fall", "long", "hits"}      # 몇 배인지로 견주는 것. 폭은 2를 몇 번 곱한 만큼인지다


def shape_gap(a: dict, b: dict) -> float:
    s = 0.0
    for k, step in STEP.items():
        if k == "height":
            both = min(a["keep"], b["keep"])
            d = 12 * abs(np.log2(a["height"] / b["height"])) * np.clip((both - 0.4) / 0.4, 0, 1) if a["height"] and b["height"] else 0.0
        elif k == "glide":
            d = abs(a["glide"] * np.clip((a["keep"] - 0.3) / 0.4, 0, 1) - b["glide"] * np.clip((b["keep"] - 0.3) / 0.4, 0, 1))
        else:
            d = abs(np.log2(a[k] / b[k])) if k in LOG else abs(a[k] - b[k])
        s += min(d / step, 2.5) ** 2
    return float(np.sqrt(s))


def grid_gap(a: dict, b: dict) -> float:
    return float(0.5 * np.abs(a["grid"] - b["grid"]).sum())


def gap(a: dict, b: dict) -> float:
    """두 소리의 거리. 모양의 거리와 그림의 거리를 반씩 본다."""
    return 0.5 * shape_gap(a, b) + 0.5 * grid_gap(a, b) * 4.0


def between(xs: list, ys: list) -> float:
    """두 종류의 거리. 변주가 여럿이면 저마다 가장 가까운 상대까지의 거리를 평균한다."""
    d = np.array([[gap(a, b) for b in ys] for a in xs])
    return float((d.min(1).mean() + d.min(0).mean()) / 2)


def alike(d: float) -> float:
    return float(100 * np.exp(-d))


def looks(sounds: dict) -> dict:
    """이름 -> 소리들을 이름 -> 모양들로"""
    jobs = [(k, x) for k, xs in sounds.items() for x in xs]
    with ThreadPoolExecutor(10) as ex:
        got = list(ex.map(lambda j: look(j[1]), jobs))
    out: dict = {}
    for (k, _), g in zip(jobs, got):
        out.setdefault(k, []).append(g)
    return out


def mean(v: list) -> dict:
    return {k: float(np.mean([x[k] for x in v])) for k in v[0] if k != "grid"}


# ── 소리의 지도 ──────────────────────────────────────────────

# 집안 -> 그 집안의 소리들(docs/design/sfx_map.md 의 표와 같다). 집안이 다르면 소리도 뚜렷이 달라야 한다.
# 이름은 SfxPlayer 의 것이고, 다른 소리를 빌려 쓰던 자리에 제 소리를 준 것은 자막 이름(cue)이다.
FAMILY: dict = {
    "요원의 총": ["bullet_fire", "mg_fire"],
    "적의 총": ["enemy_patrol_fire", "enemy_sniper_fire"],
    "총알이 닿은 것": ["bullet_impact_wall", "bullet_impact_enemy", "enemy_hurt", "bullet_deflect_shield"],
    "쓰러지고 부서짐": ["enemy_death", "body_fall", "shell_fall", "cover_break", "lamp_break", "collapse", "cave_fall"],
    "폭발": ["bomb_explode", "enemy_bomber_explode"],
    "몸의 움직임": ["player_step", "player_jump", "player_jump_air", "player_land", "player_dash", "near_dodge"],
    "던지고 떨어뜨림": ["skill_active_use", "enemy_grenade_throw", "bomb_throw", "enemy_drone_drop"],
    "다침": ["player_hurt", "player_death"],
    "줍기와 보상": ["xp_collect", "heal_shard", "hp_collect", "levelup", "skill_pick", "stage_clear_chime", "challenge_clear", "lock_break"],
    "예고": ["enemy_notice", "enemy_sniper_charge", "sniper_quick", "sniper_nest", "boss_windup", "boss_lock", "enemy_call", "enemy_bomber_beep", "train_near", "beam_near", "debris_near", "cave_creak", "boss_alert_text", "siren_flash", "boss_self_destruct_alarm"],
    "전기와 증기와 물과 불": ["spike_hit", "arc_hit", "steam_hit", "water_hit", "drip_hit", "fire_hit", "rock_hit", "jet", "boss_steam", "water_rise"],
    "문과 기계": ["hatch_open", "gate_unlock", "field_off", "lever_pull", "plate_step_inactive", "plate_step_active", "light_clunk", "shutter", "drop_platform_descend", "power_cut", "weight_hoist",
               "gate_up", "gate_down", "gate_land", "panel_fall", "beam_knock"],
    "보스의 몸": ["boss_missile_launch", "boss_dash", "boss_slam", "boss_phase_change", "boss_hurt", "boss_weak", "boss_death", "boss_stall", "boss_sweep", "blast_layer"],
    "열차": ["train_pass", "train_call", "train_stop", "train_go", "train_grab", "train_slam", "shutter_burst"],
    "메뉴": ["ui_focus", "ui_confirm", "ui_cancel", "ui_pause_open", "ui_slider_tick"],
    "종이": ["envelope"],
    "케이블": ["box_knock", "box_loose", "line_cut", "veil_cut", "box_lid", "box_drop", "thread_tug", "thread_hit", "thread_cut", "plug_in", "thread_line", "thread_burn", "last_thread", "letter_pluck"],
    "드라이브": ["drive_grip", "drive_out"],
    "이어받기": ["veil_take", "lamp_lit", "station_wake"],
    "치기": ["takedown"],
    "적이 올라옴": ["robot_jump", "hook_catch"],
    "빼앗기": ["line_retake", "old_breath"],
    "포탑": ["turret_turn", "turret_aim"],
    "우리 편의 총": ["gun_ours"],
    "총을 줍고 버림": ["arms_pick", "arms_out", "arms_drop"],
    "멈춤": ["station_rest"],
    "옛 VEIL 의 몸": ["arm_run", "arm_sweep", "hand_slam", "hand_break", "mask_crack", "eye_wake", "head_fall", "hood_shed", "head_swoop", "eye_gaze", "eyes_stand", "cloth_hit"],
    "배선 고리": ["ring_snap", "ring_smash", "ring_land"],
}
# 어두운 방의 소리들(scripts/night/NightCues.gd 의 이름)
NIGHT: dict = {
    "요원의 총": ["shot"],
    "뛰어들어 치기": ["rush", "felled"],
    "적의 총": ["gshot", "gtail", "whiz"],
    "총알이 닿은 것": ["body", "vest", "wall", "box"],
    "몸의 움직임": ["step", "land", "jump", "dash"],
    "경비의 발": ["gstep", "gfar", "tread", "tfar"],
    "쓰러지고 부서짐": ["fall", "lamp"],
    "다침": ["hurt", "down"],
    "예고": ["notice", "tear", "radio", "rise", "lights", "dark", "unlink", "link"],
    "방": ["gate", "drip", "groan", "knock"],
}
KIN = {name: house for table in (FAMILY, NIGHT) for house, names in table.items() for name in names}
GUNS = ("요원의 총", "적의 총")
MINE = "bullet_fire"


# ── 소리를 모은다 ────────────────────────────────────────────

def old_set() -> dict:
    """예전 소리. 게임에서 나는 크기로 돌려준다."""
    import sfx_day as day
    names = sorted({re.sub(r"\d$", "", p.stem) for p in SFX.iterdir() if p.suffix in (".mp3", ".ogg", ".wav")})
    with ThreadPoolExecutor(8) as ex:
        return dict(ex.map(lambda n: (n, [day.ears(p) * db(day.in_game(n)) for p in day.old_files(n)]), names))


def day_set(pack: str = "", cues: str = "") -> dict:
    """밝은 방의 새 소리 묶음. 묶음과 표를 주면 그것을 읽는다(예전에 지은 것과 견줄 때)."""
    import sfx_day as day
    keep = day.OUT, day.TABLE
    if pack:
        day.OUT, day.TABLE = {"day_fx": Path(pack)}, Path(cues)
    got = day.takes(day.read_table())
    day.OUT, day.TABLE = keep
    return {n: [day.slowed(x, n) * db(day.in_game(n)) for x in xs] for n, xs in got.items() if n not in day.SHARE}


def night_set() -> dict:
    """어두운 방의 효과음 묶음"""
    import night_sound as ns
    blob = (ns.OUT / "fx.mp3").read_bytes()
    table = {k: v for k, v in ns.read_table().items() if k not in ("buzz", "jam")}

    def one(cut: list) -> np.ndarray:
        with tempfile.TemporaryDirectory() as td:
            p = Path(td) / "a.mp3"
            p.write_bytes(blob[cut[0]:cut[0] + cut[1]])
            ch = int(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "stream=channels", "-of", "csv=p=0", str(p)], capture_output=True, text=True, check=True).stdout.strip().strip(","))
            x = ns.load(p, ch) * db(cut[2] - 6.0)
            return np.stack([x, x], 1) if ch == 1 else x

    with ThreadPoolExecutor(8) as ex:
        out = {k: list(ex.map(one, v)) for k, v in table.items()}
    out["gshot"] = [t + np.pad(g, ((0, max(len(t) - len(g), 0)), (0, 0)))[: len(t)] for g, t in zip(out["gshot"], out["gtail"])]      # 경비의 총은 언제나 방의 답과 함께 난다
    return out


def sounds(which: str, pack: str = "", cues: str = "") -> dict:
    if which == "night":
        return night_set()
    if which == "old":
        return old_set()
    got = day_set(pack, cues)
    return got if which == "day" else old_set() | got


# ── 표와 짝 ─────────────────────────────────────────────────

def rivals(f: dict, a: str) -> list:
    """집안이 다른 소리들을 가까운 차례로. [거리, 이름] 들이다."""
    return sorted([between(f[a], f[b]), b] for b in f if b != a and KIN.get(a) != KIN.get(b) and (a in KIN) == (b in KIN))


def table(f: dict, gun: str) -> None:
    print("%-26s %6s %5s %6s %6s %6s %5s %7s %6s %4s %5s %5s  %7s  %s" % ("", "음역Hz", "너비", "앞ms", "꼬리ms", "길이ms", "음", "높이Hz", "움직임", "번", "떨림", "거침", "총과(%)", "가장 가까운 남"))
    last = ""
    order = [n for n in KIN if n in f] + [n for n in f if n not in KIN]
    for n in order:
        if KIN.get(n, "") != last:
            last = KIN.get(n, "")
            print("[%s]" % (last or "집안을 적지 않은 것"))
        q = mean(f[n])
        near = rivals(f, n)[:1] if n in KIN else []
        print("%-26s %6.0f %5.1f %6.0f %6.0f %6.0f %5.2f %7s %6s %4.1f %5.2f %5.2f  %7.0f  %s" % (
            n + (" x%d" % len(f[n]) if len(f[n]) > 1 else ""), hz(q["mid"]), q["wide"], q["rise"], q["fall"], q["long"], q["keep"], "%.0f" % q["height"] if q["keep"] > 0.45 else "", "%+.0f" % q["glide"] if q["keep"] > 0.45 else "",
            q["hits"], q["sway"], q["rough"], alike(between(f[n], f[gun])), "%s %.2f" % (near[0][1], near[0][0]) if near else ""))


def sums(f: dict, gun_: str = MINE) -> dict:
    """한 벌을 몇 낱말로. 집안이 다른 짝의 거리와 총과 닮은 정도이다."""
    names = [n for n in f if n in KIN]
    d = [between(f[a], f[b]) for i, a in enumerate(names) for b in names[i + 1:] if KIN[a] != KIN[b]]
    gun = [alike(between(f[n], f[gun_])) for n in names if KIN[n] not in GUNS]
    return {"kinds": len(names), "pairs": len(d), "mid": float(np.median(d)), "close": sum(v < NEAR for v in d), "alone": float(np.mean([rivals(f, n)[0][0] for n in names])),
            "gun": float(np.mean(gun)), "guns": sum(g > GUN for g in gun), "worst": max(gun)}


NEAR = 1.2                          # 집안이 다른 두 소리는 이만큼은 떨어져야 한다
GUN = 30.0                          # 총이 아닌 소리가 요원의 총과 닮은 정도(%)는 이보다 작아야 한다
SAME = 0.9                          # 한 소리의 변주끼리는 이보다 가까워야 한 물건으로 들린다
RECORDED = 1.9                      # 녹음은 정말로 한 물건이 낸 소리라, 갈라지는 금의 수처럼 때마다 다른 것이 있어도 한 물건으로 들린다
NIGHT_NEAR, NIGHT_SAME = 1.05, 1.4  # 어두운 방은 큰 콘크리트 방이 모든 소리에 같은 꼬리를 달아서 거리가 그만큼 줄고, 꼬리를 잰 값은 변주마다 흔들린다
# 사용자가 두 가지를 들어 보고 고른 소리(2026-12-25 와 12-27). 지도는 귀를 대신해 재는 것이라, 귀가 고른 소리에는 자리를 넓혀 준다.
# 그래도 아주 붙지는 않도록 이만큼은 떨어져야 하고, 요원의 총과도 이보다 더 닮으면 안 된다
PICKED = {"bullet_impact_enemy", "enemy_hurt", "enemy_patrol_fire", "enemy_sniper_fire", "bomb_explode"}
PICKED_NEAR, PICKED_GUN = 0.70, 50.0
# 일부러 가깝게 두는 짝. 까닭을 함께 적는다
KNOWN: dict = {
    ("plug_in", "line_retake"): "둘 다 옛 VEIL 이 케이블을 꽂는 소리다",
    ("enemy_bomber_explode", "boss_dash"): "자폭병은 중간 보스와 한 방에 서지 않는다",
    ("enemy_bomber_explode", "last_thread"): "자폭병은 최종 보스와 한 방에 서지 않는다",
    ("boss_hurt", "box_knock"): "배전함(CutBox)은 보스가 있는 방에 놓지 않는다",
    ("cave_creak", "arm_run"): "정비 팔은 최종 보스의 방에만 있고, 무너지는 천장은 무너지는 터널에만 있다",
    ("cave_creak", "hand_slam"): "위와 같다",
    ("cave_creak", "box_loose"): "무너지는 터널에는 배전함이 없다",
    ("cave_creak", "challenge_clear"): "무너지는 소리는 터널을 빠져나오면 그치고, 이 소리는 그 뒤에 결과판과 함께 난다",
    ("cave_fall", "boss_slam"): "무너지는 터널에는 보스가 없다",
    ("cave_fall", "ring_smash"): "배선 고리도 최종 보스의 방에만 있다",
    ("cave_fall", "boss_death"): "무너지는 터널에는 보스가 없다. 보스가 무너지는 소리와는 닮아도 된다",
    ("lever_pull", "hand_slam"): "최종 보스의 방에는 레버가 없다",
    ("boss_dash", "cave_fall"): "무너지는 터널에는 보스가 없다",
    ("boss_dash", "hand_slam"): "돌진하는 중간 보스와 최종 보스의 팔은 다른 방에 있다",
    ("boss_dash", "ring_land"): "배선 고리는 최종 보스의 방에만 있고, 돌진하는 보스는 다른 방에 있다",
    ("blast_layer", "hand_slam"): "첫 보스의 폭발과 최종 보스의 팔은 다른 방에 있다",
    ("blast_layer", "ring_land"): "위와 같다",
    ("cave_fall", "ring_land"): "배선 고리는 최종 보스의 방에만 있고, 무너지는 천장은 무너지는 터널에만 있다",
    ("hand_slam", "ring_land"): "둘 다 쇳덩이가 바닥을 치는 일이다. 고리는 싸움에서 한 번만 떨어진다",
    ("ring_smash", "weight_hoist"): "배선 고리가 무대를 부술 때는 다른 장치가 모두 멎어 있다",
    ("ring_smash", "train_near"): "위와 같다",
    ("ring_smash", "train_pass"): "위와 같다",
    ("mask_crack", "train_pass"): "두건이 찢길 때는 다른 장치가 모두 멎어 있다",
    ("mask_crack", "enemy_bomber_explode"): "자폭병은 최종 보스와 한 방에 서지 않는다",
    ("arm_sweep", "enemy_bomber_explode"): "위와 같다",
    ("arc_hit", "thread_burn"): "둘 다 전기가 튀어 다치는 일이라 닮아도 뜻이 같다",
    ("arm_sweep", "shutter_burst"): "열차가 셔터를 뚫는 일은 지하철 방에만 있다",
}
# 한 집안이지만 헷갈리면 뜻이 뒤집히는 짝. [이만큼은 떨어져야 한다, 까닭]
APIECE: dict = {
    ("box_knock", "box_loose"): [1.2, "배전함에 한 발이 남았다는 것을 소리로 안다"],
    ("box_loose", "line_cut"): [1.2, "끊긴 순간을 앞의 두 발과 헷갈리면 한 발을 더 쏜다"],
    ("line_cut", "veil_cut"): [1.0, "옛 VEIL 의 케이블과 우리 VEIL 의 케이블이다"],
    ("line_retake", "old_breath"): [1.2, "빼앗겼다는 것과 옛 VEIL 이 아직 있다는 것은 다른 말이다"],
    ("gate_up", "gate_down"): [1.0, "문이 열리는지 닫히는지"],
    ("thread_hit", "thread_cut"): [1.2, "플러그가 뽑혔는지 아직 꽂혀 있는지를 소리로 안다"],
    ("thread_tug", "thread_line"): [1.2, "집게 하나가 케이블을 쥐면 장치가 치고, 집게 둘이 당기면 그 케이블이 탄다. 피하는 법이 다르다"],
    ("thread_burn", "thread_cut"): [1.2, "케이블이 타면 요원이 다치고, 플러그가 뽑히면 요원이 해낸 것이다"],
    ("thread_hit", "letter_pluck"): [1.2, "빛이 플러그에 닿는 소리는 이제 쏘라는 말이고, 플러그가 맞은 소리는 쏜 것이 닿았다는 말이다"],
    ("hood_shed", "head_swoop"): [1.2, "흘러내리는 천은 요원을 다치게 하지 않고, 덮치는 두건은 다치게 한다"],
    ("thread_cut", "last_thread"): [1.2, "마지막 케이블을 끊는 소리는 싸우는 동안 열 번 넘게 들은 소리와 달라야 한다"],
}
# 변주끼리 일부러 다르게 둔 것
APART = {"xp_collect": "이어서 주우면 음이 한 칸씩 올라간다", "drip": "방울이 하나이거나 둘이다", "groan": "건물의 다른 데서 다른 쇠가 운다"}


# 크기의 차례. 앞의 것이 뒤의 것보다 이만큼(phon) 넘게 커야 한다. 여럿을 묶은 것은 게임에서 한꺼번에 나는 소리들이다.
# 소리를 하나씩 예전 크기에 맞추기만 하면 예전 소리의 틀린 차례까지 물려받는다. 맞힌 것보다 빗나간 것이 크고, 폭발보다 던지는 것이 크고, 뛰는 소리가 걸음보다 15phon 컸다.
HIT, DOWN = ("bullet_impact_enemy", "enemy_hurt"), ("bullet_impact_enemy", "enemy_death")
ORDER = [
    (HIT, ("bullet_impact_wall",), 2.0, "맞힌 것이 빗나간 것보다 또렷해야 한다"),
    (DOWN, HIT, 0.5, "쓰러뜨린 한 발이 그냥 맞힌 한 발보다 또렷해야 한다"),
    (("bomb_explode",), ("skill_active_use",), 2.0, "터지는 것이 던지는 것보다 커야 한다"),
    (("bomb_explode",), ("bullet_fire",), 1.0, "폭발이 총보다 커야 한다"),
    (("enemy_bomber_explode",), ("bullet_fire",), 1.0, "위와 같다"),
    (("enemy_sniper_fire",), ("bullet_fire",), 1.0, "가장 위험한 총이 가장 커야 한다"),
    (("player_dash",), ("player_jump",), 4.0, "늘 하는 몸짓은 가끔 하는 몸짓보다 작아야 한다"),
    (("player_jump",), ("player_land",), 3.0, "뛰는 것은 내려앉는 것보다 또렷해야 한다"),
    (("bullet_fire",), ("bullet_deflect_shield",), 0.0, "연달아 나는 소리가 요원의 총을 넘지 않아야 한다"),
    (("box_loose",), ("box_knock",), 1.0, "한 발 남은 배전함이 더 또렷해야 한다"),
    (("line_cut",), ("box_loose",), 5.0, "끊기는 순간이 그 앞의 두 발보다 훨씬 커야 한다"),
    (("enemy_patrol_fire",), ("gun_ours",), 2.0, "우리 포탑의 총은 위험하지 않으므로 적의 총보다 작아야 한다"),
    (("thread_cut",), ("thread_hit",), 5.0, "플러그가 뽑히는 순간이 그 앞의 맞는 소리보다 훨씬 커야 한다"),
]
# 크기가 같아야 하는 짝. 둘의 차이가 이만큼(phon) 안이어야 한다
EVEN = [(("station_wake",), ("station_rest",), 2.0, "역을 맡기는 쪽과 끊는 쪽이 같은 무게로 들려야 한다. 한쪽이 크면 그쪽이 정답처럼 들린다")]


def size_of(s: dict, names: tuple) -> float:
    """names 를 한꺼번에 낼 때의 크기(phon). 변주마다 재어 평균한다."""
    def both(k: int) -> np.ndarray:
        xs = [s[n][k % len(s[n])] for n in names]
        out = np.zeros((max(map(len, xs)), 2))
        for x in xs:
            out[:len(x)] += x if x.ndim == 2 else x[:, None]
        return out
    return float(np.mean([ear.both(both(k)) for k in range(max(len(s[n]) for n in names))]))


def ranks(s: dict) -> int:
    """크기의 차례가 뒤집힌 짝을 적고 그 수를 돌려준다."""
    bad = 0
    for big, small, least, why in ORDER:
        a, b = size_of(s, big), size_of(s, small)
        if a < b + least:
            print("        %s(%.1f phon) 가 %s(%.1f phon) 보다 %.1f phon 넘게 커야 한다. %s" % (" + ".join(big), a, " + ".join(small), b, least, why))
            bad += 1
    for one, two, most, why in EVEN:
        a, b = size_of(s, one), size_of(s, two)
        if abs(a - b) > most:
            print("        %s(%.1f phon) 와 %s(%.1f phon) 의 크기가 %.1f phon 안에 있어야 한다. %s" % (" + ".join(one), a, " + ".join(two), b, most, why))
            bad += 1
    return bad


# ── 싸움 한복판 ──────────────────────────────────────────────

SHOT_GAP = 0.42                     # 요원이 이어서 쏘는 사이(초). Player.gd 의 것이다
CUTS = (("Cold Gear", 38.0), ("Cold Wire", 71.0), ("Glass Protocol", 109.0))
TELL = ["enemy_notice", "enemy_sniper_charge", "boss_windup", "boss_lock", "enemy_call", "enemy_bomber_beep", "train_near", "beam_near", "debris_near", "boss_self_destruct_alarm", "enemy_patrol_fire", "enemy_sniper_fire",
        "enemy_hurt", "enemy_death", "bullet_deflect_shield", "player_hurt", "xp_collect", "heal_shard", "hp_collect", "levelup", "hatch_open", "gate_unlock", "arc_hit", "steam_hit"]


def brawl(s: dict) -> list:
    """곡 위에서 싸우는 3초. 요원이 0.42초마다 쏘고, 총알이 벽과 적에 번갈아 맞고, 경비가 세 번 쏘고, 0.55초에 폭탄이 터진다."""
    n = 3 * R
    out = []
    for c, (song, sec) in enumerate(CUTS):
        raw = subprocess.run(["ffmpeg", "-v", "error", "-ss", str(sec), "-t", "3", "-i", str(ROOT / "assets" / "bgm" / f"{song}.mp3"), "-ac", "2", "-ar", str(R), "-f", "f32le", "-"], capture_output=True, check=True).stdout
        y = np.frombuffer(raw, "<f4").reshape(-1, 2).astype(float)[:n] * db(-8.0)
        lay = [("bullet_fire", 0.05 + SHOT_GAP * k, k) for k in range(7)]
        lay += [("bullet_impact_wall" if k % 2 else "bullet_impact_enemy", 0.05 + SHOT_GAP * k + 0.10, k) for k in range(7)]
        lay += [("enemy_patrol_fire", t + 0.05 * c, k) for k, t in enumerate((0.36, 1.22, 2.08))] + [("bomb_explode", 0.55, c)]
        for name, at, k in lay:
            x = s[name][k % len(s[name])]
            a = int(at * R)
            m = min(len(x), n - a)
            y[a:a + m] += x[:m]
        out.append(y)
    return out


def fight(s: dict) -> dict:
    """싸움 한복판에 얹은 소리마다 [살아남는 몫(%), 도드라지는 만큼(손), 들리기까지(ms)]. 총과 폭발에 견주어 여섯 때에 얹어 평균한다."""
    beds = brawl(s)
    bare = [[ear.felt(b, thr) for thr in (ear.HEADPHONES, ear.SMALL)] for b in beds]

    def one(name: str) -> tuple:
        got = []
        for x in s[name][:2]:
            x = x[: int(0.9 * R)]
            own = [ear.felt(x, thr).sum(1) for thr in (ear.HEADPHONES, ear.SMALL)]
            for b, was in zip(beds, bare):
                for k in range(6):
                    at = int((0.60 + SHOT_GAP * k / 6) * R)
                    y = b.copy()
                    y[at:at + len(x)] += x
                    for thr, w, o in zip((ear.HEADPHONES, ear.SMALL), was, own):
                        a = at // ear.HOP
                        up = np.maximum(ear.felt(y, thr) - w, 0).sum(1)[a:a + len(o)]
                        m = min(len(up), len(o))
                        live = o[:m] > 0.10 * o.max()
                        soft = np.convolve(up, np.ones(5) / 5, "same")
                        hear = np.where(soft >= 1.5)[0]
                        got.append([100 * min(up[:m][live].sum() / o[:m][live].sum(), 1.0), soft.max(), hear[0] * 10.0 if len(hear) else 900.0])
        return name, [float(v) for v in np.mean(got, 0)]

    with ThreadPoolExecutor(8) as ex:
        return dict(ex.map(one, [n for n in TELL if n in s]))


# ── 그림 ─────────────────────────────────────────────────────

INK, PAPER, FAINT = (236, 238, 242), (17, 19, 24), (120, 126, 138)
HUES = [(255, 196, 84), (255, 132, 74), (232, 224, 200), (196, 120, 96), (255, 86, 86), (120, 200, 255), (110, 170, 150), (255, 110, 170), (150, 230, 120), (255, 240, 110), (90, 220, 220), (150, 160, 190), (190, 130, 255), (120, 120, 255), (170, 210, 170), (214, 196, 170), (230, 160, 210), (160, 236, 255), (170, 90, 220), (140, 150, 120), (0, 200, 255), (200, 200, 220), (206, 150, 255), (246, 238, 250)]


def _font(size: int):
    from PIL import ImageFont
    return ImageFont.truetype(str(ROOT / "assets" / "fonts" / "Pretendard-Regular.otf"), size)


def tile(x: np.ndarray, w: int, h: int, secs: float) -> np.ndarray:
    """한 소리의 그림. 가로는 시간, 세로는 음역(100Hz 에서 12kHz, 로그), 밝기는 귀의 감도를 곱한 크기(50dB 폭)이다."""
    one = x if x.ndim == 1 else x.mean(1)
    one = np.pad(even(one), (int(0.03 * R), int((secs + 0.1) * R)))
    win = np.hanning(1024)
    spec = np.abs(np.fft.rfft(np.lib.stride_tricks.sliding_window_view(np.pad(one, 512), 1024)[:: max(int(secs * R / w), 1)][:w] * win, axis=1)) ** 2 * _SENSE
    rows = np.geomspace(12000, 90, h + 1)
    cum = np.concatenate([np.zeros((len(spec), 1)), np.cumsum(spec, 1)], 1)
    at = rows / (R / 1024)
    pick = lambda v: np.stack([np.interp(v, np.arange(cum.shape[1]), c) for c in cum])
    p = np.maximum(pick(at[:-1] + 0.5) - pick(at[1:] + 0.5), 0) / (at[:-1] - at[1:])
    lv = np.clip((10 * np.log10(p.T + 1e-12) - 10 * np.log10(p.max() + 1e-12) + 50) / 50, 0, 1)
    stops = np.array([[17, 19, 24], [40, 44, 92], [150, 54, 110], [240, 120, 60], [255, 240, 190]], float)
    k = lv * (len(stops) - 1)
    i = np.minimum(k.astype(int), len(stops) - 2)
    return (stops[i] + (stops[i + 1] - stops[i]) * (k - i)[..., None]).astype(np.uint8)


def sheet(sets: list, names: list, out: Path, secs: float = 0.6, cols: int = 8) -> None:
    """소리마다 한 칸. sets 가 여럿이면(예전, 처음 새것, 지금) 한 칸 안에 위아래로 놓는다."""
    from PIL import Image, ImageDraw
    w, h, gap_ = 186, 84, 10
    high = len(sets) * (h + 3) + 24
    rows = -(-len(names) // cols)
    im = Image.new("RGB", (cols * (w + gap_) + gap_, rows * (high + gap_) + gap_), PAPER)
    d = ImageDraw.Draw(im)
    f = _font(14)
    for i, n in enumerate(names):
        x0, y0 = gap_ + (i % cols) * (w + gap_), gap_ + (i // cols) * (high + gap_)
        d.text((x0, y0), n, font=f, fill=INK)
        for j, s in enumerate(sets):
            if n in s:
                im.paste(Image.fromarray(tile(s[n][0], w, h, secs)), (x0, y0 + 21 + j * (h + 3)))
            else:
                d.rectangle([x0, y0 + 21 + j * (h + 3), x0 + w, y0 + 21 + j * (h + 3) + h], outline=(44, 48, 58))
    im.save(out)


def plan(f: dict, out: Path, title: str) -> None:
    """소리끼리의 거리를 평면에 편 그림. 가까운 두 점은 비슷하게 들릴 소리이다."""
    from PIL import Image, ImageDraw
    names = [n for house in FAMILY.values() for n in house if n in f]
    dist = np.array([[0.0 if a == b else between(f[a], f[b]) for b in names] for a in names])
    n = len(names)
    c = np.eye(n) - 1 / n
    val, vec = np.linalg.eigh(-0.5 * c @ dist**2 @ c)
    xy = vec[:, -2:][:, ::-1] * np.sqrt(np.maximum(val[-2:][::-1], 0))
    for _ in range(400):                                   # 멀고 가까운 차례가 살도록 조금씩 옮긴다
        v = xy[:, None] - xy[None]
        r = np.sqrt((v**2).sum(-1)) + 1e-6
        k = np.where(np.eye(n) > 0, 0, (r - dist) / r / np.maximum(dist, 0.3))
        xy -= 0.02 * (k[..., None] * v).sum(1)
    g = names.index(MINE)
    xy = xy - xy[g]
    im = Image.new("RGB", (1100, 760), PAPER)
    d = ImageDraw.Draw(im)
    s = 115.0
    mid = np.array([330.0, 380.0])
    if xy[:, 0].mean() < 0:
        xy[:, 0] *= -1
    for ring in (1, 2, 3, 4):
        d.ellipse([mid[0] - ring * s, mid[1] - ring * s, mid[0] + ring * s, mid[1] + ring * s], outline=(38, 42, 52))
    houses = list(FAMILY)
    for i, name in enumerate(names):
        hue = HUES[houses.index(KIN[name]) % len(HUES)]
        px, py = mid + xy[i] * s
        d.ellipse([px - 5, py - 5, px + 5, py + 5], fill=hue)
        d.text((px + 8, py - 8), name, font=_font(12), fill=hue)
    d.text((14, 10), title, font=_font(18), fill=INK)
    im.save(out)


# ── 부르는 자리 ──────────────────────────────────────────────

def calls() -> list:
    """게임이 소리를 부르는 자리들. [소리의 이름, 자리의 이름(cue), 파일:줄] 이다. 한 줄에서 이름을 골라 넘기면("a" if 쥐었나 else "b") 고를 수 있는 이름마다 하나씩 적는다."""
    out = []
    for p in sorted((ROOT / "scripts").rglob("*.gd")):
        src = p.read_text(encoding="utf-8")
        for m in re.finditer(r'SfxPlayer\.play(?:_at)?\(\s*"(\w+)"((?: if [^",]*? else "\w+")*)([^\n]*)', src):
            where = "%s:%d" % (p.relative_to(ROOT).as_posix(), src[:m.start()].count("\n") + 1)
            out += [[name, cue, where] for name in [m[1]] + re.findall(r'else "(\w+)"', m[2]) for cue in re.findall(r'"(\w*)"', m[3].split("SfxPlayer.")[0]) or [""]]
    return out


def stray() -> int:
    """이름이 틀려 아무 소리도 나지 않는 자리와, 지어 놓고 아무 데서도 부르지 않는 소리를 적는다."""
    import sfx_day as day
    known = set(re.findall(r'"(\w+)"', re.search(r"const KNOWN_SFX: Array\[String\] = \[(.*?)\n\]", (ROOT / "scripts" / "SfxPlayer.gd").read_text(encoding="utf-8"), re.S)[1])) | set(day.STAND)
    used = calls()
    bad = 0
    for name, where in sorted({(name, where) for name, _, where in used}):
        if name not in known:
            print("        %s 이 부르는 %s 는 없는 소리라 아무것도 나지 않는다" % (where, name))
            bad += 1
    pairs = {(name, cue) for name, cue, _ in used}
    for cue, c in list(day.CUES.items()) + [(a, day.CUES[b]) for a, b in day.SHARE.items()]:
        if c[3] and cue != "player_jump_air" and (c[3], cue) not in pairs:
            print("        %s 를 부르는 자리가 없다(%s 를 빌려 쓰며 이 이름을 넘기는 곳이 있어야 한다)" % (cue, c[3]))
            bad += 1
    whole = "".join(p.read_text(encoding="utf-8") for p in (ROOT / "scripts").rglob("*.gd") if p.name != "DayCues.gd")
    for name in [n for n in day.STAND if n not in {n for n, _, _ in used}] + list(day.LOOPS):
        if whole.count('"%s"' % name) - whole.count('"%s":' % name) < (1 if name in day.LOOPS else 2):      # DaySound.TUNED 에만 적힌 것은 부르는 것이 아니다
            print("        %s 를 부르는 자리가 없다" % name)
            bad += 1
    return bad


# ── 명령 ─────────────────────────────────────────────────────

def check(f: dict, gun: str, near: float = NEAR, same: float = SAME) -> int:
    """지도를 벗어난 소리를 적고 그 수를 돌려준다."""
    bad = 0
    names = [n for n in f if n in KIN]
    for n in names:
        most = PICKED_GUN if n in PICKED else GUN
        if KIN[n] not in GUNS and alike(between(f[n], f[gun])) > most:
            print("        %s 가 요원의 총과 %.0f%% 닮았다(%.0f%% 를 넘지 않아야 한다)" % (n, alike(between(f[n], f[gun])), most))
            bad += 1
        if len(f[n]) > 1 and n not in APART:
            far = max(gap(a, b) for i, a in enumerate(f[n]) for b in f[n][i + 1:])
            top = RECORDED if n in sfx_rec.TAKES else same
            if far > top:
                print("        %s 의 변주끼리 거리가 %.2f 라 한 물건으로 들리지 않는다(%.1f 아래여야 한다)" % (n, far, top))
                bad += 1
    for (a, b), (least, why) in APIECE.items():
        if a in f and b in f and between(f[a], f[b]) < least:
            print("        %s 와 %s 의 거리가 %.2f 다(%.1f 넘게 떨어져야 한다). %s" % (a, b, between(f[a], f[b]), least, why))
            bad += 1
    for i, a in enumerate(names):
        for b in names[i + 1:]:
            least = PICKED_NEAR if PICKED & {a, b} else near
            if KIN[a] != KIN[b] and (a, b) not in KNOWN and (b, a) not in KNOWN and between(f[a], f[b]) < least:
                print("        %s(%s) 와 %s(%s) 의 거리가 %.2f 다(%.2f 넘게 떨어져야 한다)" % (a, KIN[a], b, KIN[b], between(f[a], f[b]), least))
                bad += 1
    return bad


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--set", default="now", choices=("now", "day", "old", "night"))
    ap.add_argument("--pack", default="", help="다른 묶음(mp3). --cues 와 함께 준다")
    ap.add_argument("--cues", default="", help="그 묶음의 표(DayCues.gd)")
    ap.add_argument("--pairs", type=int, default=0)
    ap.add_argument("--fight", action="store_true")
    ap.add_argument("--sheet", default="")
    ap.add_argument("--plan", default="")
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args()
    s = sounds(a.set, a.pack, a.cues)
    gun = "shot" if a.set == "night" else MINE
    if a.fight:
        whole = old_set() | s
        print("%-26s %10s %12s %10s" % ("", "살아남는 몫", "도드라짐(손)", "들리기까지"))
        for n, (part, size, when) in sorted(fight(whole).items(), key=lambda v: v[1][0]):
            print("%-26s %9.0f%% %12.1f %8.0fms" % (n, part, size, when))
        return 0
    if a.sheet:
        sheet([s], [n for n in KIN if n in s] or sorted(s), Path(a.sheet))
        return 0
    f = looks(s)
    if a.plan:
        plan(f, Path(a.plan), "소리끼리의 거리")
        return 0
    if a.pairs:
        rows = sorted([between(f[x], f[y]), x, y] for i, x in enumerate(f) for y in list(f)[i + 1:] if KIN.get(x) != KIN.get(y) or a.set == "night")
        for d, x, y in rows[: a.pairs]:
            print("%5.2f  %-26s %-26s" % (d, x, y))
        return 0
    if a.check:
        dark = looks(night_set())
        bad = check(f, MINE) + ranks(s) + check(dark, "shot", NIGHT_NEAR, NIGHT_SAME) + stray()
        print("[sfx_map] 밝은 방 %d가지와 어두운 방 %d가지, 지도를 벗어난 것 %d개" % (len([n for n in f if n in KIN]), len(dark), bad))
        return min(bad, 1)
    table(f, gun)
    if gun == MINE:
        v = sums(f)
        print("\n%d가지. 집안이 다른 짝 %d쌍의 가운데 거리 %.2f, 거리 %.1f 안의 짝 %d쌍, 가장 가까운 남까지 평균 %.2f\n총이 아닌 소리가 요원의 총과 닮은 정도 평균 %.0f%%, 가장 큰 것 %.0f%%, %.0f%% 를 넘는 것 %d가지" % (
            v["kinds"], v["pairs"], v["mid"], NEAR, v["close"], v["alone"], v["gun"], v["worst"], GUN, v["guns"]))
    return 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
