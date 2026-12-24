"""어두운 방 시험판의 섞인 소리를 창도 스피커도 없이 파일로 받아 잰다.

    python tools/night_mix.py <파일.wav> <길 이름 또는 할 일> [--old] [--hp 9] [--from 1]      섞인 소리를 받고, 긴장마다 들리는 크기와 층을 표로 적는다

방은 tools/night_play.py 와 같은 도구로 연다. Godot 의 영상 저장(--write-movie)은 소리를 장치 대신 파일로 보낸다.
--old 는 새 소리를 끄고 본편의 소리로 받는다. 둘을 견줄 때 쓴다.
"""

import argparse
import re
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from hidden_desktop import run_hidden  # noqa: E402
from map_shots import WINDOW_ARGS, isolated_env  # noqa: E402
from night_play import WAYS  # noqa: E402

LAYERS = ["공기", "울림", "맥박", "곡", "벽 너머"]
NAMES = {(0, 0): "조용함", (1, 0): "수상히 여김", (2, 0): "찾으러 옴", (3, 0): "들킴", (4, 1): "경보, 불이 켜짐",
         (3, 1): "다시 들킴", (2, 1): "경보 뒤 찾는 중", (1, 1): "경보 뒤 수상히 여김", (0, 1): "막 조용해짐"}


def record(out: Path, plan: str, old: bool, hp: int, start: int, timeout: int = 420) -> str:
    """섞인 소리를 out(wav)에 담고 실행 기록을 돌려준다."""
    with tempfile.TemporaryDirectory(prefix="nightmix_", ignore_cleanup_errors=True) as td:
        movie = Path(td) / "a.avi"
        env = isolated_env(Path(td), {"NIGHT_PLAN": WAYS.get(plan, plan), "NIGHT_FROM": str(start), "NIGHT_HP": str(hp or ""), "NIGHT_FILM": "", "NIGHT_OUT": "",
                                      "NIGHT_CAPTIONS": "", "EOY_SOUND": "old" if old else "new", "EOY_SOUND_LOG": "1"})
        rc, log = run_hidden(WINDOW_ARGS + ["--write-movie", str(movie).replace("\\", "/"), "tools/night_play.tscn"], env, timeout)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(movie), "-vn", "-c:a", "pcm_s16le", str(out)], check=True)
    return log


def loudness(p: Path, a: float, b: float) -> tuple[float, float]:
    """a 초에서 b 초까지의 크기(LUFS)와 가장 큰 순간(0.4초)"""
    log = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-ss", f"{a:.3f}", "-t", f"{b - a:.3f}", "-i", str(p), "-af", "ebur128=peak=true", "-f", "null", "-"],
                         capture_output=True, text=True, errors="replace").stderr
    now = [float(v) for v in re.findall(r"M:\s*(-?[\d.]+)", log)]
    whole = re.findall(r"I:\s+(-?[\d.]+) LUFS", log)
    return (float(whole[-1]) if whole else -70.0, max(now) if now else -70.0)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("out")
    ap.add_argument("plan")
    ap.add_argument("--old", action="store_true")
    ap.add_argument("--hp", type=int, default=0)
    ap.add_argument("--from", dest="frm", type=int, default=0)
    a = ap.parse_args()
    out = Path(a.out)
    log = record(out, a.plan, a.old, a.hp, a.frm)
    for ln in log.splitlines():
        if "SCRIPT ERROR" in ln or "Parse Error" in ln or "[NIGHT]" in ln:
            print(ln.split("[NIGHT] ", 1)[-1])
    rows = [[float(v) for v in m.groups()] for m in re.finditer(r"\[소리\] (\d+) (\d) (\d) (\S+) (\S+) (\S+) (\S+) (\S+)", log)]
    Path(str(out) + ".log").write_text(log, encoding="utf-8")
    if not rows:
        print("전체 %.1f LUFS, 가장 큰 순간 %.1f" % loudness(out, 0, 9999))
        return 0
    spans: list = []
    for r in rows:
        key = (int(r[1]), int(r[2]))
        if not spans or spans[-1][0] != key:
            spans.append([key, r[0] / 60, r[0] / 60, r])
        spans[-1][2], spans[-1][3] = r[0] / 60, r
    print("%-20s %7s %7s %8s %8s   %s" % ("긴장", "시작", "길이", "LUFS", "큰 순간", "끝에서 층의 크기(dB)"))
    for key, t0, t1, last in spans:
        if t1 - t0 < 0.45:
            continue
        i, m = loudness(out, t0, t1)
        print("%-20s %6.1fs %6.1fs %8.1f %8.1f   %s" % (NAMES.get(key, str(key)), t0, t1 - t0, i, m, ", ".join(
            "%s %.0f" % (LAYERS[k], v) for k, v in enumerate(last[3:]) if v > -60)))
    return 1 if "SCRIPT ERROR" in log or "Parse Error" in log else 0


if __name__ == "__main__":
    sys.exit(main())
