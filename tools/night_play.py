"""어두운 방 시험판을 적어 준 길로 해 본다(tools/NightPlay.gd).

    python tools/night_play.py log  <길 이름 또는 할 일> [--from 1] [--hp 9]        그림 없이 빠르게. 무슨 일이 있었는지 적는다
    python tools/night_play.py pics <폴더> <길 이름 또는 할 일> [--film 0,600,30] [--size 1600x740] [--touch] [--sheet 묶음.jpg]
    python tools/night_play.py cards [--out 폴더] [--size 1600x740] [--touch] [--sheet 묶음.jpg]    첫 화면에서 시작해 안내와 끝 화면을 지나 메인 메뉴까지 나간다
    python tools/night_play.py check                                              적어 둔 길이 모두 출구에 닿는지 본다
"""
from __future__ import annotations

import argparse
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from hidden_desktop import run_hidden  # noqa: E402
from map_shots import ROOT, WINDOW_ARGS, cmd_sheet, isolated_env, run_headless  # noqa: E402

# 사람이 할 법한 길. 성격이 다른 셋이 모두 끝까지 가야 이 방이 한 가지 답만 받는 방이 아니다.
WAYS: dict[str, str] = {
    # 등 뒤로 붙어 하나씩 쓰러뜨리고, 등을 깨서 불러낸다
    "quiet": """wait 1; chase 0 3; go 640; leap 760; until floor 2; until lamp 2; tap attack; wait 0.1; leap 645; face r; until toward 1 1; until away 1 12; leap 760; chase 1 8; go 1384;
        go 1540; until toward 2 12; until away 2 12; leap 1660; chase 2 8; go 2200; until toward 3 9; go 2330; until away 3 9; go 2380; leap 2470; until floor 2;
        go 2690; until close 5 200 12; until away 5 9; until past 5 2885 4; leap 2810; chase 5 8; wait 0.5; tap attack; wait 0.2; leap 2690; face r; until close 6 300 14; until toward 6 3; until away 6 14; leap 2810; chase 6 9; go 3400; wait 2; go 3530; wait 0.5""",
    # 어둠 속에서 먼저 쏜다. 소리를 듣고 오는 다음 경비까지 맞는다
    "guns": """wait 0.5; go 330; tap attack; wait 0.4; go 640; leap 780; until floor 2; hold attack; go 960; until dead 1 5; free attack; go 1384;
        go 1540; until toward 2 12; until away 2 12; leap 1600; until floor 2; until man 9; tap attack; wait 0.5; leap 1500; hop 1600; until floor 2; go 1800; until man 9; tap attack; wait 0.5; leap 2060; go 2380; leap 2470; until floor 2;
        go 2690; until close 5 200 12; until away 5 9; leap 2810; until floor 1; hold attack; until dead 5 5; free attack; leap 2690; face r; until close 6 300 14; until toward 6 3; until away 6 14; leap 2810; hold attack; until dead 6 4; free attack;
        go 3400; wait 2; go 3530; wait 0.5""",
    # 되도록 싸우지 않고 위층으로 지나간다
    "over": """wait 1; chase 0 3; hop 560; until floor 2; hop 700; until floor 2; go 1300; go 1384; until floor 2; hop 1470; until floor 2; hop 1600; until floor 2; go 1800; until toward 3 9; until away 3 9;
        hop 2050; until floor 2; chase 3 5; go 2330; hop 2490; until floor 2; hop 2610; until floor 2; hop 2740; until floor 2; go 2790; face r; until lamp 6; tap attack; wait 0.1; go 2700; face r; until close 6 350 9; go 2870; until man 3; tap attack;
        wait 0.2; go 2700; face r; wait 4; until past 5 3150 14; until before 5 3080 9; go 2880; hop 3200; go 3400; wait 2; go 3530; wait 0.5""",
}


def _go(plan: str, a: argparse.Namespace, out: Path | None = None) -> tuple[int, str]:
    with tempfile.TemporaryDirectory(prefix="nightplay_", ignore_cleanup_errors=True) as td:
        env = isolated_env(Path(td), {"NIGHT_PLAN": WAYS.get(plan, plan), "NIGHT_FROM": str(a.frm), "NIGHT_HP": str(a.hp or ""),
                                      "NIGHT_FILM": a.film, "NIGHT_OUT": str(out.resolve()).replace("\\", "/") if out else "",
                                      "NIGHT_CAPTIONS": "1" if a.captions else ""})
        if a.touch:
            env["SHOT_TOUCH"] = "1"
        if plan == "cards":
            env |= {"NIGHT_CARDS": "1", "EOY_TRY": "dark"}
        if out is None:
            return run_headless(["--path", str(ROOT), "--audio-driver", "Dummy", "--fixed-fps", "60", "tools/night_play.tscn"], env, a.timeout)
        window = [a.size if x == "1280x720" else x for x in WINDOW_ARGS]
        return run_hidden(window + ["tools/night_play.tscn"], env, a.timeout)


def _tell(log: str) -> bool:
    ok = True
    for ln in log.splitlines():
        if "SCRIPT ERROR" in ln or "ERROR:" in ln or "at: " in ln or "Parse Error" in ln:
            print(ln)
            ok = ok and "SCRIPT ERROR" not in ln and "Parse Error" not in ln
        elif "[NIGHT]" in ln:
            print(ln.split("[NIGHT] ", 1)[1])
    return ok and "[NIGHT] DONE" in log


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    for name in ("log", "pics", "cards", "check"):
        p = sp.add_parser(name)
        if name == "pics":
            p.add_argument("out")
        if name == "cards":
            p.add_argument("--out", default="")
        if name in ("log", "pics"):
            p.add_argument("plan")
        p.add_argument("--from", dest="frm", type=int, default=0)
        p.add_argument("--hp", type=int, default=0)
        p.add_argument("--film", default="")
        p.add_argument("--size", default="1280x720")
        p.add_argument("--touch", action="store_true")
        p.add_argument("--captions", action="store_true")
        p.add_argument("--sheet", default="")
        p.add_argument("--cols", type=int, default=3)
        p.add_argument("--width", type=int, default=640)
        p.add_argument("--timeout", type=int, default=200)
    a = ap.parse_args()
    if a.cmd == "log":
        return 0 if _tell(_go(a.plan, a)[1]) else 1
    if a.cmd == "cards" and not a.out:
        return 0 if _tell(_go("cards", a)[1]) else 1
    if a.cmd in ("pics", "cards"):
        out = Path(a.out)
        out.mkdir(parents=True, exist_ok=True)
        for f in out.glob("*.png"):
            f.unlink()
        ok = _tell(_go("cards" if a.cmd == "cards" else a.plan, a, out)[1])
        if a.sheet:
            cmd_sheet(argparse.Namespace(dir=str(out), path=a.sheet, cols=a.cols, width=a.width, match=""))
        return 0 if ok else 1
    bad = 0
    with ThreadPoolExecutor(4) as ex:
        for name, (rc, log) in zip(WAYS, ex.map(lambda n: _go(n, a), WAYS)):
            last = next((ln.split("[NIGHT] ", 1)[1] for ln in reversed(log.splitlines()) if "끝. 출구" in ln), "로그 없음")
            good = "출구 닿음" in last and "SCRIPT ERROR" not in log
            bad += not good
            print("PASS" if good else "FAIL", name, last)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
