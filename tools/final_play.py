"""본편의 14-1 최종 보스전을 봇으로 해 본다(tools/FinalPlay.gd).

    python tools/final_play.py check [--runs 6]                     규칙을 하나씩 떼어 보고, 시험 주소의 카드와 본편의 앞뒤 화면을 지나가 보고, 세 봇과 기술이 다른 세 판과 장치를 맡긴 판과 끊은 판을 견준다
    python tools/final_play.py pace [--runs 6] [--build weak,usual,strong] [--held 0]      케이블을 읽는 봇으로 장마다 걸린 시간과 총이 깎은 몫만 잰다
    python tools/final_play.py log reads|shoots|still|rules [--room 0] [--only] [--seed 1] [--react 0.26] [--talk]      그림 없이. 무슨 일이 있었는지 적는다
    python tools/final_play.py log reads --ears <파일>              난 소리를 모두 파일에 적는다(때, 이름, 크기, 높이, 자리). 이어지는 소리의 크기와 도중에 멎은 소리도 나온다
    python tools/final_play.py movie <이름> <하는 법> [--old]        엔진이 섞은 소리를 그림과 함께 <이름>.wav 와 <이름>.mp4 로 남긴다. 스피커로는 나지 않는다. --old 는 예전 소리로 듣는다
    python tools/final_play.py log seams                            브리핑과 지도를 거쳐 방이 열리고, 둘째 장에서 쓰러지면 사망 화면을 지나 그 장부터 다시 하고, 이기고 나가면 터널이 뜨는지 본편의 화면 그대로 지나가 본다. FLASH_WATCH=1 을 주고 pics 로 돌리면 그동안 번쩍이는 장면이 없는지도 본다
    python tools/final_play.py pics <폴더> reads|cards|seams [--room 0] [--film cut-30,cut+90,6] [--size 1600x740] [--touch] [--sheet 묶음.jpg]
    log, movie, pics 에는 --build weak|usual|strong 과 --held 1|2 를 더할 수 있다. 1 은 막 1의 끝에서 장치를 VEIL 에게 맡긴 판, 2 는 끊은 판이다.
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
ALONE = ("rules", "cards", "seams")      # 한 번만 돌면 되는 것
BUILDS = {"weak": "약한 판", "usual": "보통의 판", "strong": "센 판"}
ROW = re.compile(r"번째 장 끝\. ([\d.]+)초, 맞은 횟수 (\d+), 쓰러진 횟수 (\d+), 끊은 매듭 (\d+), 총으로 깎은 것 (\d+)/(\d+)")


def _go(mode: str, a: argparse.Namespace, seed: int = 1, out: Path | None = None, movie: Path | None = None) -> tuple[int, str]:
    with tempfile.TemporaryDirectory(prefix="finalplay_", ignore_cleanup_errors=True) as td:
        env = isolated_env(Path(td), {"FINAL_MODE": mode, "FINAL_SEED": str(seed), "FINAL_FILM": getattr(a, "film", ""),
                                      "FINAL_ROOM": str(getattr(a, "room", 0)), "FINAL_BUILD": getattr(a, "build", "") or "usual", "FINAL_HELD": str(getattr(a, "held", 0) or 0), "FINAL_ONLY": "1" if getattr(a, "only", False) else "",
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


def _play(a: argparse.Namespace, jobs: list[tuple[str, int, str, int]]) -> list[str]:
    """[봇, 씨앗, 기술의 판, 장치를 어떻게 했는가] 마다 한 판을 하고 로그를 준다."""
    def one(j: tuple[str, int, str, int]) -> str:
        return _go(j[0], argparse.Namespace(**{**vars(a), "build": j[2], "held": j[3]}), j[1])[1]
    with ThreadPoolExecutor(4) as ex:
        return list(ex.map(one, jobs))


def _games(logs: list[str]) -> list[list[tuple[float, ...]]]:
    return [g for g in ([tuple(map(float, m.groups())) for m in ROW.finditer(log)] for log in logs) if g]


def _goals(logs: dict[str, list[str]]) -> int:
    """본편에서 바라는 세기. 보통의 판은 3분에서 4분 반에 끝나고, 첫째 장에서 장치를 넷 넘게 빼앗고, 총은 체력의 3분의 1에서 절반을 깎는다. 가장 센 판도 첫째 장에서 장치를 셋은 빼앗는다."""
    usual, strong = _games(logs["usual"]), _games(logs["strong"])
    secs = sum(r[0] for g in usual for r in g) / max(1, len(usual))
    first = sum(g[0][3] for g in usual) / max(1, len(usual))
    gun = sum(r[4] for g in usual for r in g) / max(1.0, sum(r[5] for g in usual for r in g)) * 100.0
    least = min((g[0][3] for g in strong), default=0.0)
    bad = 0
    for ok, say in ((180.0 <= secs <= 270.0, f"보통의 판은 3분에서 4분 반에 끝난다 ({secs:.0f}초)"), (first > 4.0, f"보통의 판은 첫째 장에서 장치를 넷 넘게 빼앗는다 (평균 {first:.1f})"),
                    (33.0 <= gun <= 50.0, f"총이 깎은 몫은 3분의 1에서 절반 사이이다 ({gun:.0f}%)"), (least >= 3.0, f"센 판도 첫째 장에서 장치를 셋은 빼앗는다 (가장 적을 때 {least:.0f})")):
        print("PASS" if ok else "FAIL", say)
        bad += not ok
    return bad


def _table(name: str, logs: list[str]) -> None:
    games = _games(logs)
    if not games:
        return
    print(f"{name}:")
    for i in range(max(len(g) for g in games)):
        rows = [g[i] for g in games if len(g) > i]
        n = len(rows)
        gun = f", 총이 깎은 몫 {sum(r[4] for r in rows) / sum(r[5] for r in rows) * 100:.0f}%" if rows[0][5] > 20 else ""
        print(f"  {i + 1}번째 장  평균 {sum(r[0] for r in rows) / n:5.1f}초 ({min(r[0] for r in rows):.0f}~{max(r[0] for r in rows):.0f}), "
              f"맞은 횟수 {sum(r[1] for r in rows) / n:.1f}, 쓰러진 횟수 {sum(r[2] for r in rows) / n:.1f}, 끊은 매듭 {sum(r[3] for r in rows) / n:.1f} ({min(r[3] for r in rows):.0f}~{max(r[3] for r in rows):.0f}){gun}")
    whole = [sum(r[0] for r in g) for g in games]
    print(f"  모두 {sum(whole) / len(whole):.0f}초 ({min(whole):.0f}~{max(whole):.0f}), 총이 깎은 몫 {sum(r[4] for g in games for r in g) / sum(r[5] for g in games for r in g) * 100:.0f}%")


def _judge(mode: str, log: str) -> tuple[bool, str]:
    broken = [ln for ln in log.splitlines() if "SCRIPT ERROR" in ln or "ERROR: 미리" in ln or "[FINAL] FAIL" in ln]
    if mode in ALONE:
        return "[FINAL] DONE" in log and not broken, " ".join(broken[:3])
    end = next((ln.split("[FINAL] ", 1)[1].strip() for ln in reversed(log.splitlines()) if "끝. " in ln), "로그 없음")
    return ("끝. 이김" in end or mode == "still") and "[FINAL] DONE" in log and not broken, " ".join([end, *broken[:3]])


def _check(a: argparse.Namespace) -> int:
    runs = range(1, a.runs + 1)
    jobs = [(mode, 1, "usual", 0) for mode in ALONE]
    sets = [("reads", "usual", 0)] + [("reads", b, 0) for b in ("weak", "strong")] + [("reads", "usual", h) for h in (1, 2)] + [("shoots", "usual", 0), ("still", "usual", 0)]
    jobs += [(k, s, b, h) for k, b, h in sets for s in runs]
    logs = _play(a, jobs)
    bad = 0
    for (mode, seed, build, held), log in zip(jobs, logs):
        good, say = _judge(mode, log)
        if mode in ALONE:
            for ln in log.splitlines():
                if "[FINAL] PASS" in ln or "[FINAL] FAIL" in ln:
                    print(ln.split("[FINAL] ", 1)[1].rstrip())
        print("PASS" if good else "FAIL", mode, seed, build, held, say)
        bad += not good
    for k, b, h in sets:
        _table(f"{k} {BUILDS[b]}{['', ', 맡긴 장치', ', 끊은 장치'][h]}", [log for j, log in zip(jobs, logs) if j[0] == k and j[2:] == (b, h)])
    bad += _goals({b: [log for j, log in zip(jobs, logs) if j[0] == "reads" and j[2] == b] for b in ("usual", "strong")})
    return 1 if bad else 0


def _pace(a: argparse.Namespace) -> int:
    builds = [b for b in a.build.split(",") if b]
    jobs = [("reads", s, b, a.held) for b in builds for s in range(1, a.runs + 1)]
    logs = _play(a, jobs)
    bad = 0
    for j, log in zip(jobs, logs):
        good, say = _judge(j[0], log)
        bad += not good
        if not good:
            print("FAIL", *j, say)
    for b in builds:
        _table(BUILDS[b], [log for j, log in zip(jobs, logs) if j[2] == b])
    return 1 if bad else 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    c = sp.add_parser("check")
    c.add_argument("--runs", type=int, default=6)
    k = sp.add_parser("pace")
    k.add_argument("--runs", type=int, default=6)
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
    for x in (g, p, v, k):
        x.add_argument("--build", default="weak,usual,strong" if x is k else "usual")
        x.add_argument("--held", type=int, default=0)
    for x in (c, g, p, v, k):
        x.add_argument("--timeout", type=int, default=420)
    a = ap.parse_args()
    if a.cmd == "check":
        return _check(a)
    if a.cmd == "pace":
        return _pace(a)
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
