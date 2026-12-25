"""지나온 방들이 보스를 부수는 시험판을 봇으로 해 본다(tools/DrillPlay.gd).

    python tools/drill_play.py check [--runs 6]                     규칙을 하나씩 떼어 보고, 카드를 지나가 보고, 두 봇을 여러 판씩 견준다
    python tools/drill_play.py log knowing|careless|rules|scene|struck [--room 0] [--only] [--seed 1] [--talk]      그림 없이. 무슨 일이 있었는지 적는다
    python tools/drill_play.py pics <폴더> scene|knowing|cards|struck [--room 0] [--film hit-30,hit+90,6] [--size 1600x740] [--touch] [--sheet 묶음.jpg]
"""
from __future__ import annotations

import argparse
import re
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from hidden_desktop import run_hidden  # noqa: E402
from map_shots import ROOT, WINDOW_ARGS, cmd_sheet, isolated_env, run_headless  # noqa: E402

SCENE = "tools/drill_play.tscn"
BOTS = ("knowing", "careless")


def _go(mode: str, a: argparse.Namespace, seed: int = 1, out: Path | None = None) -> tuple[int, str]:
    with tempfile.TemporaryDirectory(prefix="drillplay_", ignore_cleanup_errors=True) as td:
        env = isolated_env(Path(td), {"DRILL_MODE": mode, "DRILL_SEED": str(seed), "DRILL_FILM": getattr(a, "film", ""),
                                      "DRILL_ROOM": str(getattr(a, "room", 0)), "DRILL_ONLY": "1" if getattr(a, "only", False) else "",
                                      "DRILL_TALK": "1" if getattr(a, "talk", False) else "",
                                      "DRILL_OUT": str(out.resolve()).replace("\\", "/") if out else ""})
        if getattr(a, "touch", False):
            env["SHOT_TOUCH"] = "1"
        if mode == "cards":
            env["EOY_TRY"] = "boss"
        if out is None:
            return run_headless(["--path", str(ROOT), "--audio-driver", "Dummy", "--fixed-fps", "60", SCENE], env, a.timeout)
        window = [a.size if x == "1280x720" else x for x in WINDOW_ARGS]
        return run_hidden(window + [SCENE], env, a.timeout)


def _tell(log: str) -> bool:
    ok = True
    told: set[str] = set()
    for ln in log.splitlines():
        if "SCRIPT ERROR" in ln or "ERROR:" in ln or "at: " in ln or "Parse Error" in ln:
            if ln not in told and len(told) < 12:
                print(ln)
            told.add(ln)
            ok = ok and "SCRIPT ERROR" not in ln and "Parse Error" not in ln
        elif "[DRILL]" in ln:
            print(ln.split("[DRILL] ", 1)[1])
    return ok and "[DRILL] DONE" in log


def _check(a: argparse.Namespace) -> int:
    jobs = [("rules", 1), ("cards", 1)] + [(k, s) for k in BOTS for s in range(1, a.runs + 1)]
    with ThreadPoolExecutor(4) as ex:
        logs = list(ex.map(lambda j: _go(j[0], a, j[1])[1], jobs))
    bad = 0
    rooms: dict[str, list[list[tuple[float, int, int, bool]]]] = {k: [] for k in BOTS}
    for (mode, seed), log in zip(jobs, logs):
        broken = [ln for ln in log.splitlines() if "SCRIPT ERROR" in ln or "ERROR: 미리" in ln]
        if mode in ("rules", "cards"):
            for ln in log.splitlines():
                if "[DRILL] PASS" in ln or "[DRILL] FAIL" in ln:
                    print(ln.split("[DRILL] ", 1)[1].rstrip())
            good = "[DRILL] DONE" in log and not broken
            print("PASS" if good else "FAIL", mode, *broken[:3])
        else:
            end = next((ln.split("[DRILL] ", 1)[1].strip() for ln in reversed(log.splitlines()) if "끝. " in ln), "로그 없음")
            good = "끝. 이김" in end and not broken
            rooms[mode].append([(float(m[1]), int(m[2]), int(m[3]), m[4] == "장치") for m in
                                re.finditer(r"번째 방 끝\. ([\d.]+)초, 맞은 횟수 (\d+), 쓰러진 횟수 (\d+), 보스 체력 \d+, (\S+)", log)])
            print("PASS" if good else "FAIL", mode, seed, end, *broken[:3])
        bad += not good
    for k in BOTS:
        games = [g for g in rooms[k] if g]
        if not games:
            continue
        print(f"{k}:")
        for i in range(max(len(g) for g in games)):
            rows = [g[i] for g in games if len(g) > i]
            print(f"  {i + 1}번째 방  평균 {sum(r[0] for r in rows) / len(rows):5.1f}초 ({min(r[0] for r in rows):.0f}~{max(r[0] for r in rows):.0f}), "
                  f"맞은 횟수 {sum(r[1] for r in rows) / len(rows):.1f}, 쓰러진 횟수 {sum(r[2] for r in rows) / len(rows):.1f}, 장치로 끝낸 판 {sum(r[3] for r in rows)}/{len(rows)}")
        print(f"  모두 {sum(sum(r[0] for r in g) for g in games) / len(games):.0f}초")
    return 1 if bad else 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    c = sp.add_parser("check")
    c.add_argument("--runs", type=int, default=6)
    g = sp.add_parser("log")
    g.add_argument("mode")
    p = sp.add_parser("pics")
    p.add_argument("out")
    p.add_argument("mode")
    p.add_argument("--size", default="1280x720")
    p.add_argument("--touch", action="store_true")
    p.add_argument("--sheet", default="")
    p.add_argument("--cols", type=int, default=3)
    p.add_argument("--width", type=int, default=640)
    for x in (g, p):
        x.add_argument("--room", type=int, default=0)
        x.add_argument("--only", action="store_true")
        x.add_argument("--seed", type=int, default=1)
        x.add_argument("--talk", action="store_true")
        x.add_argument("--film", default="")
    for x in (c, g, p):
        x.add_argument("--timeout", type=int, default=300)
    a = ap.parse_args()
    if a.cmd == "check":
        return _check(a)
    if a.cmd == "log":
        return 0 if _tell(_go(a.mode, a, a.seed)[1]) else 1
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    for f in out.glob("*.png"):
        f.unlink()
    ok = _tell(_go(a.mode, a, a.seed, out)[1])
    if a.sheet:
        cmd_sheet(argparse.Namespace(dir=str(out), path=a.sheet, cols=a.cols, width=a.width, match=""))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
