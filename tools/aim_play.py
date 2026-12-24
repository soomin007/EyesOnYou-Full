"""총구를 겨눠 주는 시험판을 봇으로 해 본다(tools/AimPlay.gd).

    python tools/aim_play.py check [--runs 8]                     규칙을 하나씩 떼어 보고, 카드를 지나가 보고, 세 사람을 여러 판씩 견준다
    python tools/aim_play.py log walker|dodger|novice|camper|level|rules|cards [--seed 1] [--room 2] [--talk]      그림 없이 한 판. 무슨 일이 있었는지 적는다
    python tools/aim_play.py pics <폴더> dodger|level|cards [--room 2] [--film 0,600,30] [--flip 300] [--touch] [--sheet 묶음.jpg]
"""
from __future__ import annotations

import argparse
import re
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from hidden_desktop import run_hidden  # noqa: E402
from map_shots import ROOT, WINDOW_ARGS, cmd_sheet, isolated_env, run_headless  # noqa: E402

SCENE = "tools/aim_play.tscn"
PEOPLE = {"walker": "앞만 보고 쏘며 걷는 사람", "dodger": "뛰고 피하며 쏘는 사람", "novice": "늦고 자주 놓치는 사람", "camper": "서서 하나씩 쏘는 사람", "level": "조준을 끈 사람"}
ROW = re.compile(r"방(\d) ([\d.]+)초, 맞음 (\d+), 쓰러짐 (\d+), 처치 (\d+), 사격 (\d+), 맞힘 (\d+), 화면의 적 평균 ([\d.]+) 많을 때 (\d+), 셋 이상 (\d+)%, 서 있음 (\d+)%, 점프 (\d+), 대시 (\d+), 움직이며 쏨 (\d+)")


def _go(mode: str, a: argparse.Namespace, seed: int = 1, out: Path | None = None) -> tuple[int, str]:
    for _ in range(12):
        with tempfile.TemporaryDirectory(prefix="aimplay_", ignore_cleanup_errors=True) as td:
            env = isolated_env(Path(td), {"AIM_MODE": mode, "AIM_SEED": str(seed), "AIM_ROOM": str(getattr(a, "room", 0)),
                                          "AIM_FILM": getattr(a, "film", ""), "AIM_FLIP": str(getattr(a, "flip", 0)),
                                          "AIM_TALK": "1" if getattr(a, "talk", False) else "",
                                          "AIM_OUT": str(out.resolve()).replace("\\", "/") if out else ""})
            if getattr(a, "touch", False):
                env["SHOT_TOUCH"] = "1"
            if mode == "cards":
                env["EOY_TRY"] = "aim"
            if out is None:
                rc, log = run_headless(["--path", str(ROOT), "--audio-driver", "Dummy", "--fixed-fps", "60", SCENE], env, a.timeout)
            else:
                window = [a.size if x == "1280x720" else x for x in WINDOW_ARGS]
                rc, log = run_hidden(window + [SCENE], env, a.timeout)
        if rc != 3221225794:         # 함께 쓰는 자리가 다 찼다. 조금 뒤에 다시 연다
            break
        time.sleep(8)
    return rc, log


def _tell(log: str) -> bool:
    ok = True
    told: set[str] = set()
    for ln in log.splitlines():
        if "SCRIPT ERROR" in ln or "ERROR:" in ln or "at: " in ln or "Parse Error" in ln:
            if ln not in told and len(told) < 12:
                print(ln)
            told.add(ln)
            ok = ok and "SCRIPT ERROR" not in ln and "Parse Error" not in ln
        elif "[AIM]" in ln:
            print(ln.split("[AIM] ", 1)[1])
    return ok and "[AIM] DONE" in log


def _rows(log: str) -> list[dict]:
    keys = ("secs", "hits", "falls", "kills", "shots", "landed", "mean", "most", "busy", "still", "jumps", "dashes", "ran")
    return [dict(zip(keys, map(float, m.groups()[1:]))) for m in ROW.finditer(log)]


def _check(a: argparse.Namespace) -> int:
    jobs = [("rules", 1), ("cards", 1)] if a.room == 0 else []
    jobs += [(k, s) for k in PEOPLE for s in range(1, a.runs + 1)]
    with ThreadPoolExecutor(5) as ex:
        logs = list(ex.map(lambda j: _go(j[0], a, j[1])[1], jobs))
    bad = 0
    games: dict[str, list[list[dict]]] = {k: [] for k in PEOPLE}
    why: dict[str, dict[str, int]] = {k: {} for k in PEOPLE}
    for (mode, seed), log in zip(jobs, logs):
        broken = [ln for ln in log.splitlines() if "SCRIPT ERROR" in ln or "ERROR: 미리" in ln]
        good = "[AIM] DONE" in log and not broken
        if mode in ("rules", "cards"):
            for ln in log.splitlines():
                if "[AIM] PASS" in ln or "[AIM] FAIL" in ln:
                    print(ln.split("[AIM] ", 1)[1].rstrip())
            print("PASS" if good else "FAIL", mode, *broken[:3])
        else:
            rows = _rows(log)
            good = good and len(rows) == (1 if a.room else 3)
            if good:
                games[mode].append(rows)
            else:
                print("FAIL", mode, seed, f"방 {len(rows)}개만 끝냄", *broken[:3])
            m = re.search(r"맞은 까닭 \{(.*)\}", log)
            for k, n in re.findall(r'"([^"]+)": (\d+)', m[1] if m else ""):
                why[mode][k] = why[mode].get(k, 0) + int(n)
        bad += not good
    mean = lambda rows, f: sum(f(r) for r in rows) / max(len(rows), 1)  # noqa: E731
    if not all(games.values()):
        return 1
    print(f"\n{'':18}{'방':>3} {'초':>6} {'맞음':>5} {'쓰러짐':>5} {'처치':>5} {'명중':>5} {'화면의 적':>7} {'셋 이상':>6} {'서 있음':>5} {'점프':>4} {'대시':>4} {'움직이며 쏨':>5}")
    whole: dict[str, dict[str, float]] = {}
    for k, runs in games.items():
        for i in range(len(runs[0])):
            r = [g[i] for g in runs]
            hit = sum(x["landed"] for x in r) / max(sum(x["shots"] for x in r), 1)
            print(f"{PEOPLE[k]:<16}{i + 1:>4} {mean(r, lambda x: x['secs']):>7.1f} {mean(r, lambda x: x['hits']):>6.1f} {mean(r, lambda x: x['falls']):>6.1f} "
                  f"{mean(r, lambda x: x['kills']):>6.1f} {hit:>6.0%} {mean(r, lambda x: x['mean']):>8.1f} {mean(r, lambda x: x['busy']):>7.0f}% {mean(r, lambda x: x['still']):>7.0f}% {mean(r, lambda x: x['jumps']):>5.1f} "
                  f"{mean(r, lambda x: x['dashes']):>5.1f} {sum(x['ran'] for x in r) / max(sum(x['shots'] for x in r), 1):>8.0%}")
        whole[k] = {"secs": mean(runs, lambda g: sum(x["secs"] for x in g)), "hits": mean(runs, lambda g: sum(x["hits"] for x in g)) / len(runs[0]),
                    "miss": 1 - sum(x["landed"] for g in runs for x in g) / max(sum(x["shots"] for g in runs for x in g), 1),
                    "rate": sum(x["kills"] for g in runs for x in g) / sum(x["secs"] for g in runs for x in g) * 60}
        w = whole[k]
        print(f"{'':16} 합 {w['secs']:>6.1f}초, 방마다 맞음 {w['hits']:.1f}, 빗나감 {w['miss']:.0%}, 1분에 {w['rate']:.0f}기, 까닭 {why[k]}")
    return 1 if bad else 0


def main() -> int:
    sys.stdout.reconfigure(line_buffering=True)
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    c = sp.add_parser("check")
    c.add_argument("--runs", type=int, default=8)
    g = sp.add_parser("log")
    g.add_argument("mode")
    p = sp.add_parser("pics")
    p.add_argument("out")
    p.add_argument("mode")
    p.add_argument("--film", default="")
    p.add_argument("--flip", type=int, default=0)
    p.add_argument("--size", default="1280x720")
    p.add_argument("--touch", action="store_true")
    p.add_argument("--sheet", default="")
    p.add_argument("--cols", type=int, default=3)
    p.add_argument("--width", type=int, default=640)
    for x in (g, p):
        x.add_argument("--seed", type=int, default=1)
        x.add_argument("--talk", action="store_true")
    for x in (c, g, p):
        x.add_argument("--room", type=int, default=0)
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
