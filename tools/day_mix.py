"""밝은 방의 그림과 섞인 소리를 창도 스피커도 없이 파일로 받는다. 같은 판을 예전 효과음과 새 효과음으로 견줄 때 쓴다.

    python tools/day_mix.py film <폴더> <방:번호> [--at 처음,끝] [--old] [--seed 0] [--play fighter]    그림과 소리(film.mp4, film.wav)와 기록(film.log)을 남긴다
    python tools/day_mix.py same <방:번호> [--at 처음,끝] <기준.wav>                         효과음을 켜지 않은 판의 소리가 기준과 표본까지 같은지 본다
    python tools/day_mix.py count [--only 방,방:번호]                                         온 방에서 소리마다 1분에 몇 번 나는지 센다

방은 tools/FunProbe.gd 의 봇이 정해진 씨앗으로 논다. 그래서 --old 를 붙이든 안 붙이든 같은 판이 나온다.
--at 은 방이 열린 뒤의 프레임이다(1초에 60). 소리와 그림은 그 앞의 여는 시간까지 모두 담기므로 자를 때는 기록의 시작 프레임을 본다.
예전 효과음으로 도는 값은 EOY_SFX=old 이다(scripts/DaySound.gd).
"""

import argparse
import collections
import hashlib
import re
import subprocess
import sys
import tempfile
import wave
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from hidden_desktop import ROOT, isolated_env, run_headless, run_hidden  # noqa: E402
from map_shots import WINDOW_ARGS  # noqa: E402

SCENE = "tools/day_mix.tscn"


def record(td: Path, room: str, at: tuple[int, int], new: bool, seed: int = 0, style: str = "fighter", timeout: int = 420) -> tuple[Path, str]:
    """방 하나를 놀게 하고 엔진이 쓴 영상(그림과 소리)과 기록을 돌려준다."""
    td.mkdir(parents=True, exist_ok=True)
    movie = td / "a.avi"
    env = isolated_env(td, {"FUN_ONLY": room, "FUN_STYLES": style, "FUN_SEEDS": str(seed + 1), "FUN_SHARD": f"{seed}/{seed + 1}", "FUN_PLAYS": "0", "FUN_CLEAN": "1",
                            "FUN_FILM": str(td).replace("\\", "/"), "FUN_FILM_AT": f"{at[0]},{at[1]},1000000", "EOY_SFX": "" if new else "old"})
    rc, log = run_hidden(WINDOW_ARGS + ["--write-movie", str(movie).replace("\\", "/"), SCENE], env, timeout)
    if rc != 0 or not movie.exists():
        raise SystemExit("[day_mix] 놀지 못했다 rc=%d\n%s" % (rc, log[-1500:]))
    return movie, log


def pcm(movie: Path) -> bytes:
    return subprocess.run(["ffmpeg", "-v", "error", "-i", str(movie), "-vn", "-f", "s16le", "-"], capture_output=True, check=True).stdout


def split(movie: Path, stem: Path) -> None:
    """엔진이 쓴 영상을 <stem>.wav(섞인 소리)와 <stem>.mp4 로 나눈다."""
    stem.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(movie), "-vn", "-c:a", "pcm_s16le", f"{stem}.wav"], check=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(movie), "-c:v", "libx264", "-preset", "slow", "-crf", "20", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "160k",
                    "-movflags", "+faststart", f"{stem}.mp4"], check=True)


def trouble(log: str) -> list[str]:
    return [ln for ln in log.splitlines() if "SCRIPT ERROR" in ln or "Parse Error" in ln]


def begin(log: str) -> int:
    """방이 열리고 봇이 나선 프레임. 앞의 여는 시간을 잘라 낼 때 쓴다."""
    m = re.search(r"\[시작\] (\d+)", log)
    return int(m[1]) if m else 0


def film(a: argparse.Namespace) -> int:
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="daymix_", ignore_cleanup_errors=True) as td:
        movie, log = record(Path(td), a.room, a.at, not a.old, a.seed, a.play)
        (out / "film.log").write_text(log, encoding="utf-8")
        split(movie, out / "film")
        frames = subprocess.run(["ffmpeg", "-v", "error", "-i", str(movie), "-an", "-c:v", "copy", "-f", "framemd5", "-"], capture_output=True, text=True, check=True).stdout
        (out / "film.frames").write_text("\n".join(ln.split(",")[-1].strip() for ln in frames.splitlines() if not ln.startswith("#")), encoding="utf-8")
    c = collections.Counter(re.findall(r"\[낸 소리\] \d+ (\S+)", log))
    print("[day_mix] 시작 프레임 %d, 소리 %d번: %s" % (begin(log), sum(c.values()), ", ".join("%s %d" % kv for kv in c.most_common())))
    with wave.open(str(out / "film.wav")) as w:
        x = np.abs(np.frombuffer(w.readframes(w.getnframes()), "<i2").astype(int)).reshape(-1, w.getnchannels()).max(1)
        full = np.where(x >= 32700)[0]
        print("[day_mix] 섞인 소리의 봉우리 %.1f dB, 꽉 찬 표본 %d개%s" % (20 * np.log10(x.max() / 32768 + 1e-9), len(full), "(%.1f초부터)" % (full[0] / w.getframerate()) if len(full) else ""))
    print("\n".join(trouble(log)[:6]))
    return 1 if trouble(log) else 0


def same(a: argparse.Namespace) -> int:
    with tempfile.TemporaryDirectory(prefix="daymix_", ignore_cleanup_errors=True) as td:
        movie, log = record(Path(td), a.room, a.at, False, a.seed)
        now = pcm(movie)
    was = subprocess.run(["ffmpeg", "-v", "error", "-i", a.base, "-f", "s16le", "-"], capture_output=True, check=True).stdout
    ok = now == was and not trouble(log)
    how = "기준과 똑같다"
    if len(now) != len(was):
        how = "기준과 길이가 다르다(기준 %d개)" % (len(was) // 4)
    elif now != was:
        off = np.flatnonzero((np.frombuffer(now, "<i2") != np.frombuffer(was, "<i2")).reshape(-1, 2).any(1))
        how = "기준과 다르다(표본 %d개, %.2f초부터)" % (len(off), off[0] / 48000)
    print("[day_mix] %s, 표본 %d개, %s" % (how, len(now) // 4, hashlib.sha1(now).hexdigest()[:12]))
    print("\n".join(trouble(log)[:6]), end="")
    return 0 if ok else 1


def count(a: argparse.Namespace) -> int:
    n = 6
    with tempfile.TemporaryDirectory(prefix="daymix_", ignore_cleanup_errors=True) as td:
        def one(i: int) -> tuple[int, str]:
            env = isolated_env(Path(td) / f"u{i}", {"FUN_ONLY": a.only, "FUN_STYLES": "fighter", "FUN_SEEDS": "1", "FUN_SHARD": f"{i}/{n}", "FUN_PLAYS": "0"})
            return run_headless(["--path", str(ROOT), "--audio-driver", "Dummy", "--fixed-fps", "60", SCENE], env, 900)
        with ThreadPoolExecutor(n) as ex:
            got = list(ex.map(one, range(n)))
    c: collections.Counter = collections.Counter()
    secs, rooms, bad = 0.0, 0, 0
    for _, log in got:
        c.update(re.findall(r"\[낸 소리\] \d+ (\S+)", log))
        for m in re.finditer(r"\[FUN\] route_\w+:\d+,\d+,fighter,\d+,\w+,([\d.]+)", log):
            secs, rooms = secs + float(m[1]), rooms + 1
        bad += len(trouble(log))
    print("[day_mix] 방 %d개, %.1f분, 오류 %d개" % (rooms, secs / 60, bad))
    for k, v in c.most_common():
        print("%-26s %6d번  1분에 %6.1f번" % (k, v, v / max(secs / 60, 1e-6)))
    return 1 if bad else 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    span = lambda s: tuple(int(v) for v in s.split(","))
    f = sub.add_parser("film")
    f.add_argument("out")
    f.add_argument("room")
    f.add_argument("--old", action="store_true")
    f.add_argument("--play", default="fighter")
    s = sub.add_parser("same")
    s.add_argument("room")
    s.add_argument("base")
    for p in (f, s):
        p.add_argument("--at", type=span, default=(0, 900))
        p.add_argument("--seed", type=int, default=0)
    c = sub.add_parser("count")
    c.add_argument("--only", default="")
    a = ap.parse_args()
    return {"film": film, "same": same, "count": count}[a.cmd](a)


if __name__ == "__main__":
    sys.exit(main())
