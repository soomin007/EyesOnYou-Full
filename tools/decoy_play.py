"""보스를 꾀는 시험판을 봇으로 해 본다(tools/DecoyPlay.gd).

    python tools/decoy_play.py check [--runs 8] [--goals]           규칙을 하나씩 떼어 보고, 카드를 지나가 보고, 두 봇을 여러 판씩 견준다
    python tools/decoy_play.py log knowing|careless|idle|rules [--seed 1] [--talk]      그림 없이 한 판. 무슨 일이 있었는지 적는다
    python tools/decoy_play.py pics <폴더> knowing|careless|cards|moves [--film 0,600,30] [--size 1600x740] [--touch] [--sheet 묶음.jpg]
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

SCENE = "tools/decoy_play.tscn"


def _go(mode: str, a: argparse.Namespace, seed: int = 1, out: Path | None = None) -> tuple[int, str]:
    with tempfile.TemporaryDirectory(prefix="decoyplay_", ignore_cleanup_errors=True) as td:
        env = isolated_env(Path(td), {"DECOY_MODE": mode, "DECOY_SEED": str(seed), "DECOY_FILM": getattr(a, "film", ""),
                                      "DECOY_TALK": "1" if getattr(a, "talk", False) else "",
                                      "DECOY_OUT": str(out.resolve()).replace("\\", "/") if out else ""})
        if getattr(a, "touch", False):
            env["SHOT_TOUCH"] = "1"
        if mode == "cards":
            env["EOY_TRY"] = "decoy"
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
        elif "[DECOY]" in ln:
            print(ln.split("[DECOY] ", 1)[1])
    return ok and "[DECOY] DONE" in log


def _check(a: argparse.Namespace) -> int:
    jobs = [("rules", 1), ("cards", 1)] + [(k, s) for k in ("knowing", "careless") for s in range(1, a.runs + 1)]
    with ThreadPoolExecutor(4) as ex:
        logs = list(ex.map(lambda j: _go(j[0], a, j[1])[1], jobs))
    bad = 0
    games: dict[str, list[dict]] = {"knowing": [], "careless": []}
    for (mode, seed), log in zip(jobs, logs):
        broken = [ln for ln in log.splitlines() if "SCRIPT ERROR" in ln or "ERROR: 미리" in ln]
        if mode in ("rules", "cards"):
            for ln in log.splitlines():
                if "[DECOY] PASS" in ln or "[DECOY] FAIL" in ln:
                    print(ln.split("[DECOY] ", 1)[1].rstrip())
            good = "[DECOY] DONE" in log and not broken
            print("PASS" if good else "FAIL", mode, *broken[:3])
        else:
            end = next((ln.split("[DECOY] ", 1)[1] for ln in reversed(log.splitlines()) if "끝. " in ln), "로그 없음")
            good = "이김" in end and "못 이김" not in end and not broken
            if m := re.search(r"이김, ([\d.]+)초, 쓰러진 횟수 (\d+), 맞은 횟수 (\d+),.* \((.*)\), 쏜 횟수 .*긴 시간 ([\d.]+)초", end):
                games[mode].append({"secs": float(m[1]), "falls": int(m[2]), "hits": int(m[3]),
                                    "kinds": {w.split()[-1] for w in m[4].split(", ") if w}, "still": float(m[5])})
            print("PASS" if good else "FAIL", mode, seed, end, *broken[:3])
        bad += not good
    know, care = games["knowing"], games["careless"]
    if not know or not care:
        return 1
    mean = lambda rows, key: sum(r[key] for r in rows) / len(rows)  # noqa: E731
    fell = sum(r["falls"] > 0 for r in care) / len(care)
    full = sum(len(r["kinds"]) == 3 for r in know) / len(know)       # 분출구와 데크와 전선. 분출구는 둘이다
    for ok, what in (
        (35 <= mean(know, "secs") <= 55, f"규칙을 아는 봇은 평균 {mean(know, 'secs'):.0f}초에 이긴다(35~55)"),
        (all(r["falls"] == 0 for r in know), "규칙을 아는 봇은 쓰러지지 않는다"),
        (full >= 0.75, f"규칙을 아는 봇의 {full:.0%} 가 분출구와 데크와 전선을 모두 쓴다(75% 이상)"),
        (mean(care, "hits") >= 2, f"모르는 봇은 한 판에 평균 {mean(care, 'hits'):.1f}번 맞는다(2번 이상)"),
        (0.2 <= fell <= 0.65 or len(care) < 8, f"모르는 봇의 {fell:.0%} 가 한 번은 쓰러진다(20~65%, 여덟 판보다 적으면 적기만 한다)"),
        (max(r["still"] for r in know + care) <= 2.0, f"어두울 때 보스가 노리지 않는 시간은 길어야 {max(r['still'] for r in know + care):.1f}초다(2.0 이하)"),
    ):
        # 이 싸움은 본편에 넣지 않기로 하고 그대로 남겨 두었다(docs/design/backlog.md). 바탕인 BossSentinel 은 본편의 보스로 계속 바뀌므로
        # 세기는 적기만 하고, 열려서 규칙대로 끝까지 가는지만 판정한다. 세기까지 판정하려면 --goals 를 붙인다.
        bad += a.goals and not ok
        print("PASS" if ok else "FAIL" if a.goals else "잰 값", what)
    return 1 if bad else 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    c = sp.add_parser("check")
    c.add_argument("--runs", type=int, default=8)
    c.add_argument("--goals", action="store_true")
    g = sp.add_parser("log")
    g.add_argument("mode")
    g.add_argument("--seed", type=int, default=1)
    g.add_argument("--talk", action="store_true")
    g.add_argument("--film", default="")
    p = sp.add_parser("pics")
    p.add_argument("out")
    p.add_argument("mode")
    p.add_argument("--seed", type=int, default=1)
    p.add_argument("--talk", action="store_true")
    p.add_argument("--film", default="")
    p.add_argument("--size", default="1280x720")
    p.add_argument("--touch", action="store_true")
    p.add_argument("--sheet", default="")
    p.add_argument("--cols", type=int, default=3)
    p.add_argument("--width", type=int, default=640)
    for x in (c, g, p):
        x.add_argument("--timeout", type=int, default=300)
    a = ap.parse_args()
    if a.cmd == "check":
        return _check(a)
    if a.cmd == "log":
        return 0 if _tell(_go(a.mode, a, a.seed)[1]) else 1
    out = Path(a.out)
    fresh(out)
    ok = _tell(_go(a.mode, a, a.seed, out)[1])
    if a.sheet:
        cmd_sheet(argparse.Namespace(dir=str(out), path=a.sheet, cols=a.cols, width=a.width, match=""))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
