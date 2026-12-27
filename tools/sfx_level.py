"""효과음이 실제로 들리는 크기를 잰다. 들어 볼 수 없는 자리에서도 "소리가 안 난다"를 숫자로 찾으려고 만들었다.

    python tools/sfx_level.py            들리는 크기 순서로 늘어놓는다
    python tools/sfx_level.py --check    너무 작거나, 힘이 귀에 안 들리는 낮은 울림에 몰린 파일이 있으면 실패
    python tools/sfx_level.py --trim     낮은 울림이 많은 mp3 에서 그 울림만 걷어 낸다. 들리는 소리는 그대로다

들리는 크기는 150~8000Hz 의 가장 센 50ms 에 SfxPlayer.VOLUME_OFFSETS 를 더한 값이다. 노트북과 폰의 스피커가 내는 띠가 이쯤이다.
30Hz 아래는 들리지 않으면서 소리의 여유를 잡아먹는다. 폭발음의 힘이 거의 다 20Hz 아래에 있으면 함께 나는 총소리까지 찌그러진다.

어두운 방 시험판의 소리(assets/bgm/night/fx.mp3)는 표(scripts/night/NightCues.gd)대로 잘라 같은 잣대로 재고 이름 앞에 night/ 를 붙인다.
그 방에서는 소리가 정보라서, 소리끼리의 크기도 본다(ORDER). 도는 소리의 이음매는 tools/night_sound.py 의 check 가 본다.
밝은 방의 새 효과음(assets/bgm/day/fx.mp3)은 예전 소리와 들리는 크기가 같은지를 tools/sfx_day.py 가 재고, 이름 앞에 day/ 를 붙인다.
"""

import argparse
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
QUIET = -34.0                 # 이보다 작으면 음악에 묻혀 들리지 않는다
RUMBLE = 0.35                 # 30Hz 아래에 힘이 이만큼 넘게 몰리면 걷어 낸다
BASE = -6.0                   # SfxPlayer.BASE_DB
# 일부러 작거나 낮은 것. 까닭을 함께 적는다
SOFT = {
    "ui_focus": "단추 위를 지날 때마다 난다. 거의 안 들릴 만큼 작게 정했다",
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
    bad = 0
    for p, m in sorted(got.items(), key=lambda kv: kv[1]["loud"] + off.get(re.sub(r"\d$", "", kv[0].stem), 0.0)):
        key = re.sub(r"\d$", "", p.stem)
        level = m["loud"] + off.get(key, 0.0)
        why = []
        if level < QUIET and key not in SOFT:
            why.append("들리지 않는다")
        if m["rumble"] > RUMBLE:
            why.append("힘의 %.0f%% 가 30Hz 아래에 있다" % (m["rumble"] * 100))
        if why or not a.check:
            print("%6.1f dB  %-28s %s" % (level, p.name, ", ".join(why)))
        bad += bool(why)
    bad += night(a.check)
    if a.check:
        import sfx_day                 # 저쪽도 이 파일을 읽으므로 쓸 때 부른다
        bad += sfx_day.compare(False)
        print("[sfx_level] 파일 %d개와 어두운 방과 밝은 방의 묶음, 고칠 것 %d개" % (len(files), bad))
        return 1 if bad else 0
    return 0


if __name__ == "__main__":
    sys.exit(main())
