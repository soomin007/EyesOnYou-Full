"""폐쇄 지하철의 두 방을 봇으로 해 본다(tools/CutPlay.gd). 본편의 판을 그대로 연다.

    python tools/cut_play.py check [--runs 6]                     규칙을 하나씩 보고, 봇을 여러 판 돌린다
    python tools/cut_play.py log play|run|lost|rules [--room 0] [--only] [--seed 1] [--talk] [--pick cut|stay]      그림 없이. 무슨 일이 있었는지 적는다
    python tools/cut_play.py log play --ears <파일>               난 소리를 모두 파일에 적는다(때, 이름, 크기, 높이, 자리). 이어지는 소리의 크기와 도중에 멎은 소리도 나온다
    python tools/cut_play.py movie <이름> <하는 법> [--old]        엔진이 섞은 소리를 그림과 함께 <이름>.wav 와 <이름>.mp4 로 남긴다. 스피커로는 나지 않는다. --old 는 예전 소리로 듣는다
    python tools/cut_play.py pics <폴더> play|rules [--room 0] [--only] [--film cut-30,cut+90,6] [--size 1600x740] [--touch] [--sheet 묶음.jpg]
"""
from __future__ import annotations

import argparse
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from hidden_desktop import fresh, run_hidden  # noqa: E402
from map_shots import ROOT, WINDOW_ARGS, cmd_sheet, isolated_env, run_headless  # noqa: E402

SCENE = "tools/cut_play.tscn"
DOCKS = [("", "", "steam,spark,weight"), ("cut", "", "steam,spark,weight"), ("", "cut", "steam"), ("cut", "cut", "steam,spark"), ("", "cut", "")]      # 승강장에서 할 일, 막 1의 열차, 막 2에서 빼앗은 장치


def _go(mode: str, a: argparse.Namespace, seed: int = 1, out: Path | None = None, movie: Path | None = None) -> tuple[int, str]:
    with tempfile.TemporaryDirectory(prefix="cutplay_", ignore_cleanup_errors=True) as td:
        env = isolated_env(Path(td), {"CUT_MODE": mode, "CUT_SEED": str(seed), "CUT_FILM": getattr(a, "film", ""),
                                      "CUT_ROOM": str(getattr(a, "room", 0)), "CUT_ONLY": "1" if getattr(a, "only", False) else "",
                                      "CUT_TALK": "1" if getattr(a, "talk", False) else "", "CUT_PICK": getattr(a, "pick", ""), "CUT_EARS": "1" if getattr(a, "ears", "") else "",
                                      "CUT_TRAIN": getattr(a, "rail", ""), "CUT_TAKEN": getattr(a, "taken", "steam,spark,weight"),
                                      "CUT_OUT": str(out.resolve()).replace("\\", "/") if out else ""})
        if getattr(a, "touch", False):
            env["SHOT_TOUCH"] = "1"
        if getattr(a, "old", False):
            env["EOY_SFX"] = "old"
        if out is None and movie is None:
            try:
                return run_headless(["--path", str(ROOT), "--audio-driver", "Dummy", "--fixed-fps", "60", SCENE], env, a.timeout)
            except subprocess.TimeoutExpired as late:
                return 124, f"{late.output or ''}{late.stderr or ''}\n[CUT] {a.timeout:.0f}초를 넘겨 멈췄다"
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
        elif "[CUT]" in ln:
            print(ln.split("[CUT] ", 1)[1])
        elif ln.startswith("[FLASH] "):
            print(ln)
    return ok and "[CUT] DONE" in log


def _check(a: argparse.Namespace) -> int:
    jobs = [("rules", 1)] + [("play", s) for s in range(1, a.runs + 1)] + [("run", 1), ("lost", 1)]
    # 짝수 판은 VEIL 의 회선을 끊는다. 승강장은 배전함을 어떻게 하는가, 막 1에서 열차를 어떻게 했는가, 무엇을 빼앗아 왔는가를 바꾸어 가며 본다
    plans = [{"pick": "" if s % 2 else "cut"} for _, s in jobs]
    for pick, rail, taken in DOCKS:
        jobs.append(("play", len(jobs)))
        plans.append({"pick": pick, "room": 4, "rail": rail, "taken": taken})
    fell: list[str] = []

    def one(i: int) -> str:
        # 봇이 거듭 쓰러져 끝까지 못 간 판은 다른 씨앗으로 다시 본다. 여기서 보려는 것은 규칙이고, 얼마나 어려운지는 아래의 평균이 말한다
        log = ""
        for more in (0, 100, 200):
            log = _go(jobs[i][0], argparse.Namespace(**{**vars(a), **plans[i]}), jobs[i][1] + more)[1]
            if "끝. 못 지나감" not in log:
                break
            fell.append(f"{jobs[i][0]} {jobs[i][1] + more}")
        return log

    with ThreadPoolExecutor(4) as ex:
        logs = list(ex.map(one, range(len(jobs))))
    bad = 0
    rooms: list[list[tuple[float, int, int]]] = []
    for (mode, seed), plan, log in zip(jobs, plans, logs):
        dock = plan.get("room") == 4
        broken = [ln for ln in log.splitlines() if "SCRIPT ERROR" in ln or "ERROR: 미리" in ln or "FAIL 열차가 다른 것을" in ln]
        for ln in log.splitlines():
            if "[CUT] PASS" in ln or "[CUT] FAIL" in ln:
                print(ln.split("[CUT] ", 1)[1].rstrip())
        end = next((ln.split("[CUT] ", 1)[1].strip() for ln in reversed(log.splitlines()) if "끝. " in ln), "")
        good = "[CUT] DONE" in log and not broken
        print("PASS" if good else "FAIL", f"승강장 {plan['pick'] or 'stay'} {plan['rail'] or '-'} {plan['taken']}" if dock else mode, seed, end, *broken[:3])
        bad += not good
        if mode == "play" and not dock:
            rooms.append([(float(m[1]), int(m[2]), int(m[3])) for m in re.finditer(r"방 끝\. ([\d.]+)초, 맞은 횟수 (\d+), 쓰러진 횟수 (\d+)", log)])
    for i in range(max((len(g) for g in rooms), default=0)):
        rows = [g[i] for g in rooms if len(g) > i]
        print(f"  {i + 1}번째 방  평균 {sum(r[0] for r in rows) / len(rows):5.1f}초 ({min(r[0] for r in rows):.0f}~{max(r[0] for r in rows):.0f}), "
              f"맞은 횟수 {sum(r[1] for r in rows) / len(rows):.1f}, 쓰러진 횟수 {sum(r[2] for r in rows) / len(rows):.1f}")
    print(f"  봇이 끝까지 못 간 판 {len(fell)}개: {', '.join(sorted(fell)) or '없음'}")
    if len(fell) * 2 > len(jobs):
        print("FAIL 못 끝낸 판이 너무 많다")
        bad += 1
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
        x.add_argument("--pick", default="", choices=["", "cut", "stay"])      # stay 는 문 너머에 멈춰 서서 옛 VEIL 의 말을 다 듣고 나간다
        x.add_argument("--rail", default="", choices=["", "cut"])               # 승강장(--room 4)에서만 쓴다. cut 이면 막 1에서 열차를 끊은 판이다
        x.add_argument("--taken", default="steam,spark,weight")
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
            with tempfile.TemporaryDirectory(prefix="cutmovie_", ignore_cleanup_errors=True) as td:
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
