"""적의 총을 주워 쓰는 시험 방을 봇으로 해 본다(tools/GunPlay.gd).

    python tools/gun_play.py check [--runs 4]                        규칙을 떼어 보고, 카드를 지나가 보고, 손재주가 다른 봇 셋이 네 방을 끝까지 간다
    python tools/gun_play.py log new|usual|deft|hold|rules|cards [--seed 1] [--room 2]        그림 없이 한 판
    python tools/gun_play.py pics <폴더> usual|cards|scene [--room 2] [--film 0,600,30] [--scene mg]
"""
from __future__ import annotations

import argparse
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from hidden_desktop import run_hidden  # noqa: E402
from map_shots import ROOT, WINDOW_ARGS, isolated_env, run_headless  # noqa: E402

SCENE = "tools/gun_play.tscn"


def go(mode: str, a: argparse.Namespace, seed: int = 1, out: Path | None = None) -> tuple[int, str]:
    for _ in range(12):
        with tempfile.TemporaryDirectory(prefix="gunplay_", ignore_cleanup_errors=True) as td:
            env = isolated_env(Path(td), {"GUN_MODE": mode, "GUN_SEED": str(seed), "GUN_ROOM": str(a.room) if a.room else "", "GUN_FILM": a.film, "GUN_SCENE": a.scene, "GUN_TALK": "1" if a.talk else "",
                                          "GUN_OUT": str(out.resolve()).replace("\\", "/") if out else ""})
            if mode == "cards":
                env["EOY_TRY"] = "guns"
            if out is None:
                rc, log = run_headless(["--path", str(ROOT), "--audio-driver", "Dummy", "--fixed-fps", "60", SCENE], env, a.timeout)
            else:
                window = [a.size if x == "1280x720" else x for x in WINDOW_ARGS]
                rc, log = run_hidden(window + [SCENE], env, a.timeout)
        if rc != 3221225794:         # 함께 쓰는 자리가 다 찼다. 조금 뒤에 다시 연다
            break
        time.sleep(8)
    return rc, log


def tell(log: str, quiet: bool = False) -> bool:
    ok = "[GUN] DONE 0" in log
    told: set[str] = set()
    for ln in log.splitlines():
        if "SCRIPT ERROR" in ln or "Parse Error" in ln or ("at: " in ln and ".gd:" in ln):
            if ln not in told and len(told) < 12:
                print(ln)
            told.add(ln)
            ok = ok and "ERROR" not in ln and "Parse Error" not in ln
        elif "[GUN]" in ln and (not quiet or " 방" in ln and " again" not in ln or "FAIL" in ln):
            print(ln)
    return ok


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("what", choices=["check", "log", "pics"])
    ap.add_argument("rest", nargs="*")
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--room", type=int, default=0)
    ap.add_argument("--runs", type=int, default=4)
    ap.add_argument("--film", default="")
    ap.add_argument("--talk", action="store_true")
    ap.add_argument("--scene", default="")
    ap.add_argument("--size", default="1280x720")
    ap.add_argument("--timeout", type=int, default=600)
    a = ap.parse_args()
    if a.what == "log":
        _, log = go(a.rest[0], a, a.seed)
        return 0 if tell(log) else 1
    if a.what == "pics":
        out = Path(a.rest[0])
        out.mkdir(parents=True, exist_ok=True)
        _, log = go(a.rest[1], a, a.seed, out)
        return 0 if tell(log) else 1
    ok = True
    jobs = [("rules", 1), ("cards", 1)] + [(who, s) for who in ("new", "usual", "hold") for s in range(1, a.runs + 1)]
    with ThreadPoolExecutor(4) as pool:
        for (mode, seed), (_, log) in zip(jobs, pool.map(lambda j: go(j[0], a, j[1]), jobs)):
            good = tell(log, quiet=mode not in ("rules", "cards"))
            print(f"== {mode} {seed}: {'PASS' if good else 'FAIL'}")
            ok = ok and good
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
