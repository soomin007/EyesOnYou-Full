"""새로 지은 최종 보스전의 시험판을 봇으로 해 본다(tools/FinalPlay.gd).

    python tools/final_play.py check [--runs 6]                     규칙을 하나씩 떼어 보고, 카드를 지나가 보고, 세 봇을 여러 판씩 견준다
    python tools/final_play.py log reads|shoots|still|rules [--room 0] [--only] [--seed 1] [--react 0.26] [--talk]      그림 없이. 무슨 일이 있었는지 적는다
    python tools/final_play.py log reads --ears <파일>              난 소리를 모두 파일에 적는다(때, 이름, 크기, 높이, 자리). 이어지는 소리의 크기와 도중에 멎은 소리도 나온다
    python tools/final_play.py movie <이름> <하는 법> [--old]        엔진이 섞은 소리를 그림과 함께 <이름>.wav 와 <이름>.mp4 로 남긴다. 스피커로는 나지 않는다. --old 는 예전 소리로 듣는다
    python tools/final_play.py pics <폴더> reads|cards [--room 0] [--film cut-30,cut+90,6] [--size 1600x740] [--touch] [--sheet 묶음.jpg]
"""
from __future__ import annotations

import argparse
import re
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from hidden_desktop import fresh, run_hidden  # noqa: E402
from map_shots import ROOT, WINDOW_ARGS, cmd_sheet, isolated_env, run_headless  # noqa: E402

SCENE = "tools/final_play.tscn"
BOTS = ("reads", "shoots", "still")


def _go(mode: str, a: argparse.Namespace, seed: int = 1, out: Path | None = None, movie: Path | None = None) -> tuple[int, str]:
    with tempfile.TemporaryDirectory(prefix="finalplay_", ignore_cleanup_errors=True) as td:
        env = isolated_env(Path(td), {"FINAL_MODE": mode, "FINAL_SEED": str(seed), "FINAL_FILM": getattr(a, "film", ""),
                                      "FINAL_ROOM": str(getattr(a, "room", 0)), "FINAL_ONLY": "1" if getattr(a, "only", False) else "",
                                      "FINAL_TALK": "1" if getattr(a, "talk", False) else "", "FINAL_REACT": getattr(a, "react", ""), "FINAL_EARS": "1" if getattr(a, "ears", "") else "",
                                      "FINAL_OUT": str(out.resolve()).replace("\\", "/") if out else ""})
        if getattr(a, "touch", False):
            env["SHOT_TOUCH"] = "1"
        if getattr(a, "old", False):
            env["EOY_SFX"] = "old"
        if mode == "cards":
            env["EOY_TRY"] = "final"
        if out is None and movie is None:
            return run_headless(["--path", str(ROOT), "--audio-driver", "Dummy", "--fixed-fps", "60", SCENE], env, a.timeout)
        window = [a.size if x == "1280x720" else x for x in WINDOW_ARGS]
        return run_hidden(window + (["--write-movie", str(movie.resolve()).replace("\\", "/")] if movie else []) + [SCENE], env, a.timeout)


def _tell(log: str) -> bool:
    ok = True
    told: set[str] = set()
    for ln in log.splitlines():
        if "SCRIPT ERROR" in ln or "ERROR:" in ln or "at: " in ln or "Parse Error" in ln:
            if ln not in told and len(told) < 12:
                print(ln)
            told.add(ln)
            ok = ok and "SCRIPT ERROR" not in ln and "Parse Error" not in ln
        elif "[FINAL]" in ln:
            print(ln.split("[FINAL] ", 1)[1])
        elif ln.startswith("[FLASH] "):
            print(ln)
    return ok and "[FINAL] DONE" in log


def _check(a: argparse.Namespace) -> int:
    jobs = [("rules", 1), ("cards", 1)] + [(k, s) for k in BOTS for s in range(1, a.runs + 1)]
    with ThreadPoolExecutor(4) as ex:
        logs = list(ex.map(lambda j: _go(j[0], a, j[1])[1], jobs))
    bad = 0
    rooms: dict[str, list[list[tuple[float, int, int, int]]]] = {k: [] for k in BOTS}
    for (mode, seed), log in zip(jobs, logs):
        broken = [ln for ln in log.splitlines() if "SCRIPT ERROR" in ln or "ERROR: 미리" in ln or "FAIL 요원이 바닥 밑" in ln or "FAIL 단단한 것끼리" in ln]
        if mode in ("rules", "cards"):
            for ln in log.splitlines():
                if "[FINAL] PASS" in ln or "[FINAL] FAIL" in ln:
                    print(ln.split("[FINAL] ", 1)[1].rstrip())
            good = "[FINAL] DONE" in log and not broken
            print("PASS" if good else "FAIL", mode, *broken[:3])
        else:
            end = next((ln.split("[FINAL] ", 1)[1].strip() for ln in reversed(log.splitlines()) if "끝. " in ln), "로그 없음")
            good = ("끝. 이김" in end or mode == "still") and not broken
            rooms[mode].append([(float(m[1]), int(m[2]), int(m[3]), int(m[4])) for m in
                                re.finditer(r"번째 장 끝\. ([\d.]+)초, 맞은 횟수 (\d+), 쓰러진 횟수 (\d+), 끊은 매듭 (\d+)", log)])
            print("PASS" if good else "FAIL", mode, seed, end, *broken[:3])
        bad += not good
    for k in BOTS:
        games = [g for g in rooms[k] if g]
        if not games:
            continue
        print(f"{k}:")
        for i in range(max(len(g) for g in games)):
            rows = [g[i] for g in games if len(g) > i]
            print(f"  {i + 1}번째 장  평균 {sum(r[0] for r in rows) / len(rows):5.1f}초 ({min(r[0] for r in rows):.0f}~{max(r[0] for r in rows):.0f}), "
                  f"맞은 횟수 {sum(r[1] for r in rows) / len(rows):.1f}, 쓰러진 횟수 {sum(r[2] for r in rows) / len(rows):.1f}, 끊은 매듭 {sum(r[3] for r in rows) / len(rows):.1f}")
        print(f"  모두 {sum(sum(r[0] for r in g) for g in games) / len(games):.0f}초")
    return 1 if bad else 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    c = sp.add_parser("check")
    c.add_argument("--runs", type=int, default=6)
    g = sp.add_parser("log")
    g.add_argument("mode")
    g.add_argument("--ears", default="")
    p = sp.add_parser("pics")
    p.add_argument("out")
    p.add_argument("mode")
    p.add_argument("--size", default="1280x720")
    p.add_argument("--touch", action="store_true")
    p.add_argument("--sheet", default="")
    p.add_argument("--cols", type=int, default=3)
    p.add_argument("--width", type=int, default=640)
    v = sp.add_parser("movie")
    v.add_argument("out")
    v.add_argument("mode")
    v.add_argument("--size", default="1280x720")
    v.add_argument("--old", action="store_true")
    v.add_argument("--ears", default="")
    for x in (g, p, v):
        x.add_argument("--room", type=int, default=0)
        x.add_argument("--only", action="store_true")
        x.add_argument("--seed", type=int, default=1)
        x.add_argument("--talk", action="store_true")
        x.add_argument("--react", default="")
        x.add_argument("--film", default="")
    for x in (c, g, p, v):
        x.add_argument("--timeout", type=int, default=300)
    a = ap.parse_args()
    if a.cmd == "check":
        return _check(a)
    if a.cmd in ("log", "movie"):
        if a.cmd == "log":
            log = _go(a.mode, a, a.seed)[1]
        else:
            import day_mix
            with tempfile.TemporaryDirectory(prefix="finalmovie_", ignore_cleanup_errors=True) as td:
                log = _go(a.mode, a, a.seed, movie=Path(td) / "a.avi")[1]
                day_mix.split(Path(td) / "a.avi", Path(a.out))
        if a.ears:
            Path(a.ears).write_text("\n".join(ln.split("[EAR] ", 1)[1] for ln in log.splitlines() if "[EAR] " in ln), encoding="utf-8")
        return 0 if _tell(log) else 1
    out = Path(a.out)
    fresh(out)
    ok = _tell(_go(a.mode, a, a.seed, out)[1])
    if a.sheet:
        cmd_sheet(argparse.Namespace(dir=str(out), path=a.sheet, cols=a.cols, width=a.width, match=""))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
