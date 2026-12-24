"""총구를 겨눠 주는 시험판을 봇으로 해 본다(tools/AimPlay.gd).

    python tools/aim_play.py check [--runs 8]                     규칙을 하나씩 떼어 보고, 카드를 지나가 보고, 사람 다섯을 여러 판씩 견준다
    python tools/aim_play.py skills [--runs 4]                    스킬마다 조준을 켰을 때와 껐을 때를 견준다
    python tools/aim_play.py plain [--runs 8]                     적을 본편 그대로 둔 방과 늘린 방에서 조준을 켰을 때와 껐을 때를 견준다
    python tools/aim_play.py log walker|dodger|novice|camper|level|rules|cards|quit [--seed 1] [--room 2] [--talk]      그림 없이 한 판. 무슨 일이 있었는지 적는다
    python tools/aim_play.py pics <폴더> dodger|level|cards [--room 2] [--film 0,600,30] [--flip 300] [--touch] [--crop 640x400] [--sheet 묶음.jpg]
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
                                          "AIM_TALK": "1" if getattr(a, "talk", False) else "", "AIM_SKILLS": getattr(a, "skills", ""),
                                          "AIM_PLAIN": "1" if getattr(a, "plain", False) else "",
                                          "AIM_OUT": str(out.resolve()).replace("\\", "/") if out else ""})
            if getattr(a, "touch", False):
                env["SHOT_TOUCH"] = "1"
            if mode in ("cards", "quit"):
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


def _crop(out: Path, log: str, w: int, h: int) -> None:
    """요원의 둘레만 남긴다. 요원은 오려 낸 그림의 가운데에서 조금 왼쪽 아래에 선다."""
    from PIL import Image
    for tag, x, y in re.findall(r"\[AIM-AT\] (\S+) (-?\d+) (-?\d+)", log):
        f = out / f"{tag}.png"
        with Image.open(f) as im:
            x0 = min(max(int(x) - w * 2 // 5, 0), max(im.width - w, 0))
            y0 = min(max(int(y) - h * 7 // 10, 0), max(im.height - h, 0))
            part = im.crop((x0, y0, x0 + w, y0 + h)).convert("RGB")
        part.save(f)


def _rows(log: str) -> list[dict]:
    keys = ("secs", "hits", "falls", "kills", "shots", "landed", "mean", "most", "busy", "still", "jumps", "dashes", "ran")
    return [dict(zip(keys, map(float, m.groups()[1:]))) for m in ROW.finditer(log)]


def _check(a: argparse.Namespace) -> int:
    jobs = [("rules", 1), ("cards", 1), ("quit", 1)] if a.room == 0 else []
    jobs += [(k, s) for k in PEOPLE for s in range(1, a.runs + 1)]
    with ThreadPoolExecutor(5) as ex:
        logs = list(ex.map(lambda j: _go(j[0], a, j[1])[1], jobs))
    bad = 0
    games: dict[str, list[list[dict]]] = {k: [] for k in PEOPLE}
    why: dict[str, dict[str, int]] = {k: {} for k in PEOPLE}
    said: list[int] = []
    level: list[int] = []
    for (mode, seed), log in zip(jobs, logs):
        broken = [ln for ln in log.splitlines() if "SCRIPT ERROR" in ln or "ERROR: 미리" in ln]
        good = "[AIM] DONE" in log and not broken
        if mode in ("rules", "cards", "quit"):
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
            m = re.search(r"VEIL 의 말 (\d+)", log)
            said.append(int(m[1]) if m else 99)
            m = re.search(r"레벨 (\d+)", log)
            if mode != "walker" and m:
                level.append(int(m[1]) - 1)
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
    if a.room:
        return 1 if bad else 0

    def expect(what: str, ok: bool, *extra: object) -> None:
        nonlocal bad
        bad += not ok
        print("PASS" if ok else "FAIL", what, *extra)

    walker, dodger, camper, off = (whole[k] for k in ("walker", "dodger", "camper", "level"))
    rooms = [mean([g[i] for g in games["dodger"]], lambda x: x["mean"]) for i in range(3)]
    print()
    expect("앞만 보고 쏘며 걸으면 방마다 두 번 넘게 맞는다", 2.0 <= walker["hits"] <= 5.0, f"{walker['hits']:.1f}번")
    expect("뛰고 피하며 쏘면 한 번 맞을까 말까 하다", dodger["hits"] <= 1.2 and walker["hits"] >= 3.0 * dodger["hits"], f"{dodger['hits']:.1f}번")
    expect("서서 쏘면 반 배 넘게 더 걸린다", camper["secs"] >= 1.5 * dodger["secs"], f"{camper['secs']:.0f}초와 {dodger['secs']:.0f}초")
    expect("조준을 끄면 반 배 넘게 더 걸리고 더 맞는다", off["secs"] >= 1.5 * dodger["secs"] and off["hits"] > 2.0 * dodger["hits"], f"{off['secs']:.0f}초, {off['hits']:.1f}번")
    expect("한 화면에 셋에서 다섯이 함께 있다", all(2.8 <= n <= 5.5 for n in rooms), *(f"{n:.1f}" for n in rooms))
    expect("방 하나가 1분을 넘지 않는다", max(x["secs"] for k in ("dodger", "novice") for g in games[k] for x in g) <= 60.0)
    expect("한 판에 VEIL 의 말이 넷을 넘지 않는다", max(said) <= 4, max(said))
    expect("방마다 한두 번 레벨이 오른다", 3 <= sum(level) / len(level) <= 6, f"한 판에 {sum(level) / len(level):.1f}번")
    return 1 if bad else 0


KITS = [("없음", "none"), ("사격 강화 3 (관통)", "fire_boost3"), ("다섯 갈래", "multishot2"), ("다섯 갈래, 먼 사거리", "multishot3"), ("활강 3 (유도)", "glide3"),
        ("대시 강화 3", "dash_boost3"), ("방어막 2", "barrier2"), ("셋 다 3", "fire_boost3,multishot3,glide3")]


def _pairs(a: argparse.Namespace, what: str, cases: list[tuple[str, object]]) -> int:
    """같은 사람이 조준만 켜고 끈다. 스킬이나 적의 짜임(what)에 따라 조준의 값이 어떻게 달라지는지 본다."""
    def one(job: tuple[object, str, int]) -> list[dict]:
        value, mode, seed = job
        return _rows(_go(mode, argparse.Namespace(**{**vars(a), what: value}), seed)[1])
    jobs = [(value, mode, s) for _, value in cases for mode in ("dodger", "level") for s in range(1, a.runs + 1)]
    with ThreadPoolExecutor(5) as ex:
        got = dict(zip(jobs, ex.map(one, jobs)))
    print(f"{'':22}{'조준을 켬: 초':>10} {'1분에':>5} {'방마다 맞음':>7} {'명중':>5}    {'조준을 끔: 초':>10} {'1분에':>5} {'방마다 맞음':>7} {'명중':>5}")
    for name, value in cases:
        line = f"{name:<18}"
        for mode in ("dodger", "level"):
            runs = [got[(value, mode, s)] for s in range(1, a.runs + 1)]
            runs = [r for r in runs if len(r) == 3]
            flat = [x for r in runs for x in r]
            secs = sum(x["secs"] for x in flat)
            line += (f"{secs / max(len(runs), 1):>12.1f} {sum(x['kills'] for x in flat) / max(secs, 1) * 60:>7.0f} {sum(x['hits'] for x in flat) / max(len(flat), 1):>9.1f} "
                     f"{sum(x['landed'] for x in flat) / max(sum(x['shots'] for x in flat), 1):>8.0%}    ")
        print(line)
    return 0


def main() -> int:
    sys.stdout.reconfigure(line_buffering=True)
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    c = sp.add_parser("check")
    c.add_argument("--runs", type=int, default=8)
    k = sp.add_parser("skills")
    k.add_argument("--runs", type=int, default=4)
    n = sp.add_parser("plain")
    n.add_argument("--runs", type=int, default=8)
    g = sp.add_parser("log")
    g.add_argument("mode")
    p = sp.add_parser("pics")
    p.add_argument("out")
    p.add_argument("mode")
    p.add_argument("--film", default="")
    p.add_argument("--flip", type=int, default=0)
    p.add_argument("--size", default="1280x720")
    p.add_argument("--touch", action="store_true")
    p.add_argument("--crop", default="", help="요원의 둘레만 남긴다. 예: 640x400")
    p.add_argument("--sheet", default="")
    p.add_argument("--cols", type=int, default=3)
    p.add_argument("--width", type=int, default=640)
    for x in (g, p):
        x.add_argument("--seed", type=int, default=1)
        x.add_argument("--talk", action="store_true")
        x.add_argument("--skills", default="", help="들고 시작할 스킬. 예: multishot3,glide3")
    for x in (c, k, n, g, p):
        x.add_argument("--room", type=int, default=0)
        x.add_argument("--timeout", type=int, default=300)
    a = ap.parse_args()
    if a.cmd == "check":
        return _check(a)
    if a.cmd == "skills":
        return _pairs(a, "skills", KITS)
    if a.cmd == "plain":
        return _pairs(a, "plain", [("본편의 적", True), ("이 판의 적", False)])
    if a.cmd == "log":
        return 0 if _tell(_go(a.mode, a, a.seed)[1]) else 1
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    for f in out.glob("*.png"):
        f.unlink()
    log = _go(a.mode, a, a.seed, out)[1]
    ok = _tell(log)
    if a.crop:
        _crop(out, log, *map(int, a.crop.split("x")))
    if a.sheet:
        cmd_sheet(argparse.Namespace(dir=str(out), path=a.sheet, cols=a.cols, width=a.width, match=""))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
