"""효과음이 실제로 들리는 크기를 잰다. 들어 볼 수 없는 자리에서도 "소리가 안 난다"를 숫자로 찾으려고 만들었다.

    python tools/sfx_level.py            들리는 크기 순서로 늘어놓는다
    python tools/sfx_level.py --check    너무 작거나, 힘이 귀에 안 들리는 낮은 울림에 몰린 파일이 있으면 실패
    python tools/sfx_level.py --set      assets/sfx 의 소리를 저마다의 층에 맞추는 SfxPlayer.VOLUME_OFFSETS 를 다시 쓴다. 그 뒤에 tools/sfx_day.py 로 묶음을 다시 맞춘다
    python tools/sfx_level.py --trim     낮은 울림이 많은 mp3 에서 그 울림만 걷어 낸다. 들리는 소리는 그대로다

소리마다 게임에서 얼마나 크게 들려야 하는지는 scripts/SfxTier.gd 의 다섯 층이 정한다. 여기서는 그 층에 맞는지를 귀를 어림한 크기(phon, tools/ear.py)로 잰다.
부르는 자리에서 dB 를 더해 층을 넘어서는 것도 찾는다. 하나씩 키우다 보면 층이 다시 무너진다.
낮은 울림은 150~8000Hz 밖의 힘으로 잰다. 노트북과 폰의 스피커가 내는 띠가 이쯤이다.
30Hz 아래는 들리지 않으면서 소리의 여유를 잡아먹는다. 폭발음의 힘이 거의 다 20Hz 아래에 있으면 함께 나는 총소리까지 찌그러진다.

어두운 방 시험판의 소리(assets/bgm/night/fx.mp3)는 표(scripts/night/NightCues.gd)대로 잘라 같은 잣대로 재고 이름 앞에 night/ 를 붙인다.
그 방에서는 소리가 정보라서, 소리끼리의 크기도 본다(ORDER). 도는 소리의 이음매는 tools/night_sound.py 의 check 가 본다.
밝은 방의 새 효과음(assets/bgm/day/)은 tools/sfx_day.py 가 재고, 이름 앞에 day/ 를 붙인다. 층마다의 크기가 그쪽에서도 같은 표를 따른다.
"""

import argparse
import functools
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np

import night_sound

ROOT = Path(__file__).resolve().parent.parent
SFX = ROOT / "assets" / "sfx"
RATE = 44100
RUMBLE = 0.35                 # 30Hz 아래에 힘이 이만큼 넘게 몰리면 걷어 낸다
BASE = -6.0                   # SfxPlayer.BASE_DB
USUAL, FAR = 450.0, 2400.0    # 자리가 있는 소리를 흔히 듣는 거리와 SfxPlayer.SFX_2D_MAX_DISTANCE
TOP = -3.0                    # assets/sfx 의 소리가 게임에서 넘지 않을 봉우리(dB)
RAISED = 1.5                  # 부르는 자리에서 이보다 더 키우면(dB) 층을 넘어선다
LOWERED = -4.0                # 가장 큰 층의 소리를 이보다 더 줄이면 그 층의 뜻을 잃는다
# 가장 큰 층의 소리를 일부러 작게 쓰는 자리. 까닭을 함께 적는다
HUSHED: dict = {
    ("boss_sweep", "scripts/final/FinalBare.gd"): "두건이 자리만 옮긴다. 피할 것이 없으므로 예고로 들리면 안 된다",
    ("boss_sweep", "scripts/drill/DrillBoss.gd"): "바닥에 표시가 뜨는 소리일 뿐이다. 겨누는 소리가 바로 뒤에 이어진다",
    ("hand_break", "scripts/final/FinalHand.gd"): "바로 뒤에 배선 고리가 끊긴다. 크면 그 소리를 덮는다",
    ("arc_hit", "scripts/decoy/DecoyStage.gd"): "배경에서 튀는 불꽃이다",
}

# 어두운 방. 바탕이 곡보다 열 몇 dB 작아서 더 작은 소리까지 들린다. 여기서부터의 크기는 귀에 들리는 크기(phon)다
NIGHT_QUIET = 45.0
# (큰 소리, 작은 소리, 적어도 이만큼, 까닭). 크기는 요원의 곁에서 났을 때의 것이다
ORDER = [
    ("gstep", "step", 3.0, "경비의 발소리가 제 발소리에 묻히면 다가오는 것을 모른다"),
    ("tread", "step", 1.5, "쇠 계단은 바닥보다 크게 울려야 한다"),
    ("gshot", "gstep", 5.0, "총소리가 군화 소리와 비슷하면 위협으로 들리지 않는다"),
    ("shot", "felled", 5.0, "손으로 쓰러뜨리는 소리는 총소리보다 훨씬 작아야 한다"),
    ("body", "fall", 2.0, "맞는 소리가 쓰러지는 소리보다 또렷해야 맞힌 순간을 안다"),
    ("radio", "gstep", 2.0, "무전을 치는 목소리가 발소리에 묻히면 먼저 끊어야 할 때를 놓친다"),
    ("lights", "radio", 3.0, "불이 켜지는 순간이 그때까지 들린 것 가운데 가장 커야 방이 바뀐 것을 안다"),
]


def _load(p: Path) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(p), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32)


def measure(p: Path) -> dict:
    return weigh(_load(p))


def weigh(x: np.ndarray) -> dict:
    spec = np.fft.rfft(x)
    hz = np.fft.rfftfreq(len(x), 1 / RATE)
    power = np.abs(spec) ** 2
    spec[(hz < 150) | (hz >= 8000)] = 0
    y = np.fft.irfft(spec, len(x))
    m = int(RATE * 0.05)
    y = y[: max(len(y) // m, 1) * m]
    loud = np.sqrt((y.reshape(-1, m) ** 2).mean(1)).max() if len(y) >= m else np.sqrt((y**2).mean())
    return {"loud": 20 * np.log10(loud + 1e-9), "rumble": float(power[hz < 30].sum() / power.sum()), "peak": 20 * np.log10(np.abs(x).max() + 1e-9)}


def offsets() -> dict[str, float]:
    src = (ROOT / "scripts" / "SfxPlayer.gd").read_text(encoding="utf-8")
    block = re.search(r"const VOLUME_OFFSETS[^{]*\{(.*?)\n\}", src, re.S)[1]
    return {k: float(v) for k, v in re.findall(r'"(\w+)":\s*(-?[\d.]+)', block)}


@functools.lru_cache(1)
def tiers() -> dict:
    """scripts/SfxTier.gd 의 표. HEARD, FADE, DIP 는 층마다의 값이고, of 는 이름 -> 층(0 이 가장 큰 층), nudge 는 이름 -> 벗어난 만큼이다."""
    src = re.sub(r"#[^\n]*", "", (ROOT / "scripts" / "SfxTier.gd").read_text(encoding="utf-8"))
    out: dict = {k: [float(v) for v in re.search(r"const %s: Array\[float\] = \[(.*?)\]" % k, src)[1].split(",")] for k in ("HEARD", "FADE", "DIP")}
    out["OFTEN"] = re.findall(r'"(\w+)"', re.search(r"const OFTEN: Array\[String\] = \[(.*?)\]", src)[1])
    rows = re.findall(r"\n\t\[(.*?)\],", re.search(r"const LAYERS: Array = \[(.*?)\n\]", src, re.S)[1], re.S)
    out["of"] = {name: i for i, row in enumerate(rows) for name in re.findall(r'"(\w+)"', row)}
    out["nudge"] = {k: float(v) for k, v in re.findall(r'"(\w+)": (-?[\d.]+)', re.search(r"const NUDGE: Dictionary = \{(.*?)\n\}", src, re.S)[1])}
    return out


def layer(name: str) -> tuple[int, float]:
    """그 소리의 층(0 이 가장 큰 층)과 게임에서 들려야 할 크기(phon)"""
    t = tiers()
    return t["of"][name], t["HEARD"][t["of"][name]] + t["nudge"].get(name, 0.0)


@functools.lru_cache(1)
def calls() -> list:
    """게임이 소리를 부르는 자리들. [이름, 더하는 dB 들, 자리가 있는가, 파일:줄] 이고, 남의 소리를 빌리는 자리는 자리의 이름(cue)으로 적는다. dB 를 셈해서 넘기는 자리는 빈 목록이다."""
    like = dict(re.findall(r'^\t"(\w+)": "(\w+)",$', (ROOT / "scripts" / "DayCues.gd").read_text(encoding="utf-8").replace("\r", ""), re.M))
    picks = lambda a: [v.strip() for v in re.sub(r"\bif .*? else\b", "|", a).split("|")]
    out = []
    for p in sorted((ROOT / "scripts").rglob("*.gd")):
        src = p.read_text(encoding="utf-8")
        for m in re.finditer(r"SfxPlayer\.play(_at)?\(", src):
            args, cur, deep, quote = [], "", 0, False
            for c in src[m.end():]:
                quote ^= c == '"'
                if not quote and c in ")]}" and deep == 0:
                    break
                deep += 0 if quote else (c in "([{") - (c in ")]}")
                if c == "," and deep == 0 and not quote:
                    args.append(cur)
                    cur = ""
                else:
                    cur += c
            args.append(cur)
            k = 1 if m[1] else 0
            ups = [float(v) for v in picks(args[1 + k]) if re.fullmatch(r"-?[\d.]+", v)] if len(args) > 1 + k else [0.0]
            cues = re.findall(r'"(\w*)"', args[3 + k]) if len(args) > 3 + k else []
            for name in re.findall(r'"(\w+)"', "|".join(picks(args[0]))):
                for key in dict.fromkeys(c if like.get(c) == name else name for c in cues or [""]):
                    out.append((key, ups, bool(m[1]), "%s:%d" % (p.relative_to(ROOT).as_posix(), src[:m.start()].count("\n") + 1)))
    return out


def away(name: str) -> float:
    """자리가 있는 소리가 흔히 듣는 거리에서 작아지는 만큼(dB). 두 귀에 나뉘는 몫은 SfxPlayer 가 되돌려 준다(BOTH_EARS)."""
    if name not in tiers()["of"]:
        return 0.0
    at = [c[2] for c in calls() if c[0] == name]
    return 20 * np.log10(1 - USUAL / FAR) * tiers()["FADE"][layer(name)[0]] if at and np.mean(at) >= 0.5 else 0.0


def raised() -> int:
    """부르는 자리에서 더하는 dB 가 층을 넘어서거나 무너뜨리는 곳을 적고 그 수를 돌려준다."""
    bad = 0
    for name, ups, _, where in calls():
        for v in ups:
            if v > RAISED or (v < LOWERED and tiers()["of"].get(name) == 0 and (name, where.split(":")[0]) not in HUSHED):
                print("        %s 가 %s 를 %+.0f dB 로 부른다. 크기는 scripts/SfxTier.gd 의 층으로 정한다" % (where, name, v))
                bad += 1
    return bad


def night(check: bool) -> int:
    """어두운 방의 효과음 묶음을 재고, 고칠 것의 수를 돌려준다."""
    table = night_sound.read_table()
    blob = (night_sound.OUT / "fx.mp3").read_bytes()
    table.pop("buzz")
    tail = table.pop("jam")                                      # 파일의 맨 끝에 있는 것
    bad = 0
    if tail[0] + tail[1] != len(blob):
        print("        night/fx.mp3 의 길이가 표와 다르다. python tools/night_sound.py --only fx 로 다시 짓고 --import 한다")
        return 1

    def one(cut: list) -> dict:
        channels = 1 if (blob[cut[0] + 3] >> 6) == 3 else 2       # mp3 조각의 넷째 바이트 앞 두 자리가 11 이면 한 줄이다
        raw = subprocess.run(["ffmpeg", "-v", "error", "-i", "-", "-ac", str(channels), "-ar", str(RATE), "-f", "f32le", "-"],
                             input=blob[cut[0]:cut[0] + cut[1]], capture_output=True, check=True).stdout
        x = np.frombuffer(raw, np.float32).reshape(-1, channels).astype(np.float64) * 10 ** (cut[2] / 20)
        return weigh(x.mean(1)) | {"loud": night_sound.heard(x), "peak": 20 * np.log10(np.abs(x).max() + 1e-9)}

    jobs = [(name, i, cut) for name, cuts in table.items() for i, cut in enumerate(cuts)]
    with ThreadPoolExecutor(8) as ex:
        got = list(ex.map(lambda j: one(j[2]), jobs))
    level: dict[str, list[float]] = {}
    for (name, i, _), m in sorted(zip(jobs, got), key=lambda r: r[1]["loud"]):
        level.setdefault(name, []).append(m["loud"])
        why = []
        if m["loud"] < NIGHT_QUIET:
            why.append("들리지 않는다")
        if m["rumble"] > RUMBLE:
            why.append("힘의 %.0f%% 가 30Hz 아래에 있다" % (m["rumble"] * 100))
        if m["peak"] + BASE > -1.0:
            why.append("봉우리가 %.1f dB 라 다른 소리와 겹치면 찌그러진다" % (m["peak"] + BASE))
        if why or not check:
            print("%6.1f phon %-26s %s" % (m["loud"], "night/%s%d" % (name, i + 1), ", ".join(why)))
        bad += bool(why)
    for big, small, gap, why in ORDER:
        now = float(np.mean(level[big]) - np.mean(level[small]))
        if now < gap:
            print("        night/%s 가 night/%s 보다 %.1f phon 만 크다(%.1f 이상이어야 한다). %s" % (big, small, now, gap, why))
            bad += 1
    return bad + night_sound.check(quiet=check)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--set", action="store_true")
    ap.add_argument("--trim", action="store_true")
    a = ap.parse_args()
    files = sorted(p for p in SFX.iterdir() if p.suffix in (".mp3", ".ogg", ".wav"))
    off = offsets()
    with ThreadPoolExecutor(8) as ex:
        got = dict(zip(files, ex.map(measure, files)))
    if a.trim:
        for p, m in got.items():
            if p.suffix == ".mp3" and m["rumble"] > RUMBLE:
                with tempfile.TemporaryDirectory() as td:
                    out = Path(td) / p.name
                    hp = "highpass=f=36:poles=2:precision=f64,highpass=f=36:poles=2:precision=f64"
                    room = -1.0 - BASE - off.get(re.sub(r"\d$", "", p.stem), 0.0)      # 게임에서 찌그러지지 않는 가장 높은 봉우리
                    if m["peak"] > room:
                        hp += ",alimiter=level=false:attack=1:release=40:limit=%.3f" % min(10 ** (room / 20), 1.0)
                    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(p), "-af", hp, "-c:a", "libmp3lame", "-b:a", "192k", str(out)], check=True)
                    now = measure(out)
                    if abs(now["loud"] - m["loud"]) > 1.5:
                        print("그대로 둠", p.name, "들리는 크기가 %.1f dB 달라진다" % (now["loud"] - m["loud"]))
                        continue
                    p.write_bytes(out.read_bytes())
                print("%-26s 낮은 울림 %2.0f%% -> %2.0f%%, 봉우리 %5.1f -> %5.1f dB, 들리는 크기 %5.1f -> %5.1f" % (
                    p.name, m["rumble"] * 100, now["rumble"] * 100, m["peak"], now["peak"], m["loud"], now["loud"]))
        return 0
    import ear
    import sfx_day                     # 저쪽도 이 파일을 읽으므로 쓸 때 부른다
    kinds: dict[str, list[Path]] = {}
    for p in files:
        kinds.setdefault(re.sub(r"\d$", "", p.stem), []).append(p)
    known = set(re.findall(r'"(\w+)"', re.search(r"const KNOWN_SFX: Array\[String\] = \[(.*?)\n\]", (ROOT / "scripts" / "SfxPlayer.gd").read_text(encoding="utf-8"), re.S)[1]))
    lost = (known | set(sfx_day.CUES) | set(sfx_day.SHARE)) - set(tiers()["of"])
    for name in sorted(lost):
        print("        %s 의 층이 scripts/SfxTier.gd 에 없다" % name)
    bad = len(lost)
    for name, v in tiers()["nudge"].items():
        if abs(v) > 3.0 or name not in tiers()["of"]:
            print("        %s 를 층에서 %+.1f phon 벗어나게 두었다. 3 을 넘으면 층을 옮긴다" % (name, v))
            bad += 1
    rows = {}
    for name in sorted(set(kinds) & known):
        xs = [sfx_day.ears(p) for p in kinds[name]]
        base = sfx_day.in_game(name) - off.get(name, 0.0)
        _, goal = layer(name)
        lo, hi = -50.0, TOP - base - 20 * np.log10(max(np.abs(x).max() for x in xs))      # 봉우리가 TOP 을 넘지 않는 데까지만 키운다
        for _ in range(12):
            mid = (lo + hi) / 2
            lo, hi = (mid, hi) if np.mean([ear.both(x * 10 ** ((base + mid) / 20)) for x in xs]) <= goal else (lo, mid)
        rows[name] = (round(lo, 1), goal, float(np.mean([ear.both(x * 10 ** ((base + off.get(name, 0.0)) / 20)) for x in xs])))
    if a.set:
        sp = ROOT / "scripts" / "SfxPlayer.gd"
        src = sp.read_bytes().decode("utf-8")
        nl = "\r\n" if "\r\n" in src else "\n"
        table = "".join('\t"%s": %.1f,%s' % (k, v[0], nl) for k, v in rows.items())
        sp.write_bytes(re.sub(r"(const VOLUME_OFFSETS: Dictionary = \{\r?\n).*?(\r?\n\})", lambda m: m[1] + table.rstrip() + m[2], src, flags=re.S).encode("utf-8"))
        print("SfxPlayer.VOLUME_OFFSETS 를 다시 썼다(%d가지)" % len(rows))
        return 0
    for name, (want, goal, now) in sorted(rows.items(), key=lambda kv: -kv[1][2]):
        worst = max(got[p]["rumble"] for p in kinds[name])
        why = []
        if abs(want - off.get(name, 0.0)) > 0.8:
            why.append("%d층은 %.1f phon 으로 들려야 한다. --set 으로 다시 맞춘다" % (layer(name)[0] + 1, goal))
        elif name not in sfx_day.CUES and name not in sfx_day.SHARE and now < goal - 2.0:
            why.append("봉우리에 막혀 제 층(%.1f phon)까지 커지지 않는다. 소리를 다시 지어야 한다" % goal)
        if worst > RUMBLE:
            why.append("힘의 %.0f%% 가 30Hz 아래에 있다" % (worst * 100))
        if why or not a.check:
            print("%6.1f phon %d층 %-28s %s" % (now, layer(name)[0] + 1, name, ", ".join(why)))
        bad += bool(why)
    bad += raised()
    bad += night(a.check)
    if a.check:
        bad += sfx_day.compare(False)
        print("[sfx_level] 파일 %d개와 어두운 방과 밝은 방의 묶음, 고칠 것 %d개" % (len(files), bad))
        return 1 if bad else 0
    return 0


if __name__ == "__main__":
    sys.exit(main())
