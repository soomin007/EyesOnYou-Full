"""시험판을 해 본 기록을 그대로 다시 섞어, 소리마다 곡과 다른 소리에 덮이지 않고 얼마나 들리는지를 잰다(docs/design/sfx_map.md 의 "재는 법").

소리를 하나씩 재면 저마다 또렷해도, 게임에서는 같은 때에 난 다른 소리가 덮을 수 있다. 어느 소리가 어디에서 덮이는지는 싸움 하나를 통째로 섞어 봐야 안다.

    python tools/final_play.py log reads --ears <기록>            먼저 기록을 남긴다. 지하철 시험판은 tools/cut_play.py 로 남긴다
    python tools/sfx_heard.py <기록> --song confront              소리마다 몇 번 났고, 얼마나 살아남았고, 얼마나 도드라졌는가
    python tools/sfx_heard.py <기록> --only plug_in,veil_take     그 소리가 난 때마다 한 줄씩 적는다
    python tools/sfx_heard.py <기록> --song boss --wav <파일>     섞은 것을 wav 로 남긴다. 스피커로는 나지 않는다

들리는 크기는 그 소리만 홀로 들을 때의 phon 이고, 괄호 안은 그 소리의 층이 정한 크기(scripts/SfxTier.gd)이다. 층보다 많이 작으면 거리나 겹침이나 부르는 자리가 줄인 것이다.
살아남는 몫은 홀로 날 때 들리는 크기 가운데 섞인 뒤에도 남는 만큼(%)이고, 도드라짐은 그 소리가 더해져서 커진 만큼(손)이다. 1손은 조용한 방의 40dB 만큼 들리는 크기이다.
두 귀와 작은 스피커에서 잰 것을 평균한다. 사람이 들은 결과가 아니라 귀를 어림한 값이다(tools/ear.py). 게임이 실제로 섞은 소리는 두 하니스의 movie 명령이 남긴다.
"""

import argparse
import functools
import re
import subprocess
import sys
import tempfile
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np

import ear
import sfx_day as day
import sfx_level
from night_sound import R, ROOT, SFX, db

FAR, WIDE = 2400.0, 1280.0                    # SfxPlayer 의 SFX_2D_MAX_DISTANCE 와 화면의 너비. 멀어지며 작아지는 정도는 층마다 다르다
HOLD, IN, OUT = 0.22, 70.0, 7.0               # 음악이 물러나는 때(SfxPlayer 의 DIP_HOLD, DIP_IN, DIP_OUT)
SPAN = 1.4                                    # 한 소리를 재는 길이(초). 이보다 긴 꼬리는 보지 않는다
SONG_DB = -8.0                                # BgmPlayer.BASE_DB


@functools.lru_cache(None)
def clip(key: str) -> np.ndarray:
    """기록에 적힌 소리 하나를 두 줄로 푼다. "이름:몇 번째"는 묶음에서 자르고, 그 밖의 것은 예전 파일이다."""
    if ":" not in key:
        return day.ears(SFX / key)
    name, i = key.split(":")
    a, n, _ = day.read_table()[name][int(i)]
    with tempfile.TemporaryDirectory() as td:
        p = Path(td) / "a.mp3"
        p.write_bytes(day.OUT[day.pack_of(name)].read_bytes()[a:a + n])
        return day.ears(p)


@functools.lru_cache(None)
def ring(name: str) -> tuple[np.ndarray, float]:
    """이어지는 소리 하나와, 그것이 1초에 나아가는 표본의 수"""
    a, n, rate, _ = day.read_loops()[name]
    x = np.frombuffer(day.OUT[day.pack_of(name)].read_bytes()[a:a + n], "<i2") / 32768
    return np.append(x, x[0]), float(rate)


def tier(cue: str, key: str) -> int:
    """그 소리의 층. 남의 소리를 빌리는 자리는 자리의 이름으로 찾는다."""
    of = sfx_level.tiers()["of"]
    name = re.sub(r"\d$", "", re.split(r"[:.]", key)[0])
    return of.get(name, of.get(cue, 2))


def placed(at: str, ear_: str, fade: float = 0.0) -> np.ndarray:
    """자리가 있는 소리가 두 귀에 닿는 크기. 멀수록 작고, 옆으로 갈수록 그쪽 귀에 크다."""
    if at == "-" or ear_ == "-":
        return np.ones(2)
    (x, y), (a, b) = (map(float, v.split(",")) for v in (at, ear_))
    side = 0.5 + 0.25 * min(max((x - a) / WIDE, -1), 1)
    return max(1 - np.hypot(x - a, y - b) / FAR, 0) ** fade * np.array([1 - side, side])


def read(path: Path) -> tuple[list, dict]:
    """[때, 자리의 이름, 소리, 두 줄의 파형] 들과, 이어지는 소리 -> [때, 크기, 높이, 두 귀] 들"""
    rows, slips, loops = [], {}, defaultdict(list)
    for ln in path.read_text(encoding="utf-8").splitlines():
        p = ln.split()
        if len(p) == 3 and p[1] == "x":
            if p[2] in slips:
                rows[slips[p[2]]][3] = float(p[0])
        elif len(p) == 6 and p[1][0] == "~":
            loops[p[1][1:]].append([float(p[0]), float(p[2]), float(p[3]), placed(p[4], p[5])])
        elif len(p) == 8 and p[1] != "#" and re.fullmatch(r"\w+(:\d+|\.\w+)", p[2]):
            if p[7] != "0":
                slips[p[7]] = len(rows)
            rows.append([float(p[0]), p[1], p[2], 1e9, float(p[3]), float(p[4]), placed(p[5], p[6], sfx_level.tiers()["FADE"][tier(p[1], p[2])])])
    out = []
    for at, cue, key, end, gain, pitch, two in rows:
        x = day.bent(clip(key), pitch) * db(gain) * two
        out.append([at, cue, key, x[:max(int((end - at) * R), 1)] if end < 1e9 else x])
    return out, loops


def doubled(rows: list) -> dict:
    """같은 소리가 바로 다음 프레임에 또 난 횟수. 한 번만 내려던 소리가 두 번 나면 크고 흐리게 들린다. 한 프레임에 여럿을 맞힌 것은 치지 않는다."""
    last: dict = {}
    out: dict = defaultdict(int)
    for at, cue, _, _ in rows:
        if 0.008 < at - last.get(cue, -1.0) < 0.025:
            out[cue] += 1
        last[cue] = at
    return dict(out)


def lay_loops(y: np.ndarray, loops: dict) -> None:
    """이어지는 소리를 깐다. 0.05초마다 적힌 크기와 높이를 다음 줄까지 그대로 둔다."""
    for name, rows in loops.items():
        x, rate = ring(name)
        at = 0.0
        for k, (sec, gain, pitch, two) in enumerate(rows):
            n = int((min(rows[k + 1][0], sec + 0.05) if k + 1 < len(rows) else sec + 0.05) * R) - int(sec * R)
            steps = at + np.arange(n) * pitch * rate / R
            at = (at + n * pitch * rate / R) % (len(x) - 1)
            a = int(sec * R)
            piece = (np.interp(steps % (len(x) - 1), np.arange(len(x)), x) * db(gain))[:, None] * two
            y[a:a + n] += piece[: max(len(y) - a, 0)]


def song(name: str, secs: float) -> np.ndarray:
    """게임에서 나는 크기의 곡. 조용한 앞머리가 있는 곡은 건너뛴다(BgmPlayer.LOOP_OFFSETS)."""
    src = (ROOT / "scripts" / "BgmPlayer.gd").read_text(encoding="utf-8")
    path = re.search(r'"%s":\s*"res://([^"]+)"' % re.escape(name), src)
    if path is None:
        sys.exit("BgmPlayer.TRACKS 에 %s 라는 곡이 없다" % name)
    skip = re.search(r'"%s":\s*([\d.]+)' % re.escape(name), src)
    raw = subprocess.run(["ffmpeg", "-v", "error", "-ss", skip[1] if skip else "0", "-stream_loop", "-1", "-i", str(ROOT / path[1]), "-t", str(secs), "-ac", "2", "-ar", str(R), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, "<f4").reshape(-1, 2).astype(float) * db(SONG_DB)


def leaned(n: int, rows: list) -> np.ndarray:
    """큰 두 층이 나는 동안 음악이 물러난 만큼(곱하는 수)"""
    step = 0.01
    deep = np.zeros(int(n / R / step) + 2)
    want: dict = {}
    for at, cue, key, _ in rows:
        if cue in sfx_level.tiers()["OFTEN"]:
            continue
        k = int(at / step)
        want[k] = max(want.get(k, 0.0), sfx_level.tiers()["DIP"][tier(cue, key)])
    now, to, left = 0.0, 0.0, 0.0
    for k in range(len(deep)):
        if want.get(k, 0.0) > 0.0:
            to = max(want[k], to if left > 0.0 else 0.0)
            left = HOLD
        now = min(now + IN * step, to) if left > 0.0 and now < to else now if left > 0.0 else max(now - OUT * step, 0.0)
        left -= step
        deep[k] = now
    return 10 ** (-np.interp(np.arange(n) / R, np.arange(len(deep)) * step, deep) / 20)


def measure(rows: list, y: np.ndarray, only: set) -> list:
    """[때, 자리의 이름, 소리, 살아남는 몫, 도드라짐] 들"""
    def one(row: list) -> list | None:
        at, cue, key, x = row
        a = int(at * R)
        s, e = max(a - int(0.15 * R), 0), min(a + min(len(x), int(SPAN * R)), len(y))
        if e - a < 512:
            return None
        whole = y[s:e]
        own = np.zeros_like(whole)
        own[a - s:] = x[: e - a]
        got = []
        for thr in (ear.HEADPHONES, ear.SMALL):
            alone = ear.felt(own, thr).sum(1)
            more = np.maximum(ear.felt(whole, thr) - ear.felt(whole - own, thr), 0).sum(1)
            live = alone > 0.10 * alone.max()
            got.append([100 * min(more[live].sum() / max(alone[live].sum(), 1e-9), 1.0), np.convolve(more, np.ones(5) / 5, "same").max()])
        return [at, cue, key] + [float(v) for v in np.mean(got, 0)]

    want = [r for r in rows if not only or r[1] in only or re.split(r"[:.]", r[2])[0] in only]
    with ThreadPoolExecutor(8) as ex:
        return [r for r in ex.map(one, want) if r]


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("log", type=Path)
    ap.add_argument("--song", default="", help="함께 깔 곡의 이름(BgmPlayer.TRACKS). 주지 않으면 곡 없이 잰다")
    ap.add_argument("--only", default="", help="이 이름들만, 난 때마다 한 줄씩")
    ap.add_argument("--wav", type=Path, default=None, help="섞은 것을 남길 파일")
    a = ap.parse_args()
    rows, loops = read(a.log)
    if not rows:
        sys.exit("기록에 소리가 없다. 하니스에 --ears 를 주어 남긴 파일이어야 한다")
    y = np.zeros((int((max(r[0] for r in rows) + 4.0) * R), 2))
    for at, _, _, x in rows:
        i = int(at * R)
        y[i:i + len(x)] += x[: len(y) - i]
    lay_loops(y, loops)
    if a.song:
        bed = song(a.song, len(y) / R)[: len(y)]
        y[: len(bed)] += bed * leaned(len(bed), rows)[:, None]
    peak = np.abs(y).max(1)
    full = np.where(peak > 1.0)[0]
    print("섞은 소리의 봉우리 %.1f dB, 0dB 를 넘은 표본 %d개%s" % (20 * np.log10(peak.max()), len(full), "(%s초)" % ", ".join("%.1f" % v for v in sorted(set(np.round(full / R, 1)))[:12]) if len(full) else ""))
    if a.wav:
        import night_sound
        night_sound.wav(a.wav, np.clip(y, -1, 1))
    only = {v for v in a.only.split(",") if v}
    got = measure(rows, y, only)
    if only:
        for at, cue, key, part, top in got:
            print("%8.2f초  %-20s %-24s 살아남는 몫 %3.0f%%  도드라짐 %5.1f손" % (at, cue, key, part, top))
        return 0
    by = defaultdict(list)
    with ThreadPoolExecutor(8) as ex:
        size = {id(r): v for r, v in zip(rows, ex.map(lambda r: ear.both(r[3]) if len(r[3]) > 512 else 0.0, rows))}
    heard = {(at, cue, key): size[id(r)] for r in rows for at, cue, key, _ in [r]}
    for at, cue, key, part, top in got:
        by[re.sub(r"\d$", "", re.split(r"[:.]", key)[0])].append([part, top, heard[at, cue, key]])
    of = sfx_level.tiers()["of"]
    print("%-24s %5s %4s %22s %14s %14s" % ("", "번", "층", "들리는 크기(phon)", "살아남는 몫", "도드라짐(손)"))
    for name, v in sorted(by.items(), key=lambda kv: (of.get(kv[0], 2), -float(np.median([w[1] for w in kv[1]])))):
        v = np.array(v)
        print("%-24s %5d %3d층 %10.1f (%.0f) %8.0f%% (%.0f) %8.1f (%.1f)" % (
            name, len(v), of.get(name, 2) + 1, np.median(v[:, 2]), sfx_level.layer(name)[1] if name in of else 0.0, np.median(v[:, 0]), v[:, 0].min(), np.median(v[:, 1]), v[:, 1].min()))
    print("가운데 값이다. 크기의 괄호 안은 층이 정한 크기이고, 나머지 괄호 안은 가장 작은 값이다")
    twice = doubled(rows)
    if twice:
        print("바로 다음 프레임에 또 난 소리: " + ", ".join("%s %d번" % kv for kv in twice.items()))
    return 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
