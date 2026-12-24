"""효과음이 실제로 들리는 크기를 잰다. 들어 볼 수 없는 자리에서도 "소리가 안 난다"를 숫자로 찾으려고 만들었다.

    python tools/sfx_level.py            들리는 크기 순서로 늘어놓는다
    python tools/sfx_level.py --check    너무 작거나, 힘이 귀에 안 들리는 낮은 울림에 몰린 파일이 있으면 실패
    python tools/sfx_level.py --trim     낮은 울림이 많은 mp3 에서 그 울림만 걷어 낸다. 들리는 소리는 그대로다

들리는 크기는 150~8000Hz 의 가장 센 50ms 에 SfxPlayer.VOLUME_OFFSETS 를 더한 값이다. 노트북과 폰의 스피커가 내는 띠가 이쯤이다.
30Hz 아래는 들리지 않으면서 소리의 여유를 잡아먹는다. 폭발음의 힘이 거의 다 20Hz 아래에 있으면 함께 나는 총소리까지 찌그러진다.
"""

import argparse
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np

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


def _load(p: Path) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(p), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32)


def measure(p: Path) -> dict:
    x = _load(p)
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
    if a.check:
        print("[sfx_level] 파일 %d개, 고칠 것 %d개" % (len(files), bad))
        return 1 if bad else 0
    return 0


if __name__ == "__main__":
    sys.exit(main())
