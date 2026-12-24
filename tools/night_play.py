"""어두운 방 시험판을 적어 준 길로 해 본다(tools/NightPlay.gd).

    python tools/night_play.py log  <길 이름 또는 할 일> [--from 1] [--hp 9]        그림 없이 빠르게. 무슨 일이 있었는지 적는다
    python tools/night_play.py pics <폴더> <길 이름 또는 할 일> [--film 0,600,30] [--size 1600x740] [--touch] [--sheet 묶음.jpg]
    python tools/night_play.py cards [--out 폴더] [--size 1600x740] [--touch] [--sheet 묶음.jpg]    첫 화면에서 시작해 안내와 끝 화면을 지나 메인 메뉴까지 나간다
    python tools/night_play.py check                                              살피며 가는 길이 모두 한 번도 쓰러지지 않고 출구에 닿는지, 규칙이 말한 대로 도는지 본다
    python tools/night_play.py odds [--runs 12] [--logs 폴더] [--picks chain,pierce]    보이면 쏘고 앞으로 가기만 하는 사람을 여러 판 흉내 내어, 만남마다 몇 번 쓰러지는지 센다.
                                                                                  --picks 는 만남을 지날 때마다 익힐 스킬이다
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

# 살피며 가는 사람이 할 법한 길. 성격이 다른 둘이 모두 한 번도 쓰러지지 않고 끝까지 가야 이 방이 한 가지 답만 받는 방이 아니다.
WAYS: dict[str, str] = {
    # 등 뒤로 붙어 하나씩 쓰러뜨리고, 등을 깨거나 쓰러진 몸을 미끼로 다음 경비를 불러낸다
    "quiet": """wait 1; chase 0 3; go 640; leap 760; until floor 2; until lamp 2; tap attack; wait 0.1; leap 645; face r; until toward 1 1; until away 1 12; leap 760; chase 1 8; go 1384;
        go 1540; until toward 2 12; until away 2 12; leap 1660; chase 2 8; leap 1550; face r; until mood 7 LOST 14; leap 1660; chase 7 8;
        go 2690; face r; until close 5 200 12; until away 5 9; until past 5 2826 4; leap 2808; chase 5 4; leap 2690; face r; until close 6 330 12; until away 6 14; leap 2810; chase 6 9;
        go 3275; face r; tap attack; wait 0.3; expect not wired 0; go 3400; until open 4; go 3530; wait 0.5""",
    # 위층으로 다니며 길을 막는 경비만 쓰러뜨린다
    "over": """wait 1; chase 0 3; go 560; leap 500; until steps 1; hold move_right; until level -1 440 4; free move_right; go 1600; go 1800; until toward 3 9; until away 3 9; hop 2050; until floor 2; chase 3 5;
        go 2400; until level -1 600 2; chase 7 5; go 2460; leap 2500; until steps 1; hold move_right; until level -1 440 3; free move_right; go 2785; face r; until lamp 6; tap attack; until mood 6 LOST 12;
        go 2965; chase 6 6; go 3275; face r; tap attack; wait 0.3; expect not wired 0; go 3400; until open 4; go 3530; wait 0.5""",
}

# 본편의 첫 방에 같은 규칙을 입힌 것(MapsTrial._dark_alley).
ALLEY: dict[str, str] = {
    # 발판을 타고 넘어 아홉 명을 모두 등 뒤에서 쓰러뜨린다
    "roof": """wait 0.3; go 290; leap 400; until floor 1; hop 660; until floor 1; until away 1 6; chase 1 3; chase 0 3; go 1060; until toward 3 8; until away 3 8; chase 3 4; go 1230; leap 1150; until floor 1; chase 2 3;
        go 1180; until toward 5 8; until away 5 8; hop 1440; chase 5 4; until toward 7 9; until away 7 9; hop 1716; until floor 1; chase 4 3; go 1815; until toward 6 8; until away 6 8; leap 1850; chase 6 4;
        go 1975; hop 2255; until floor 1; until toward 7 9; until away 7 9; chase 7 5; until toward 8 9; until away 8 9; chase 8 5; go 2680; wait 0.5""",
    # 앞방에서 고른 스킬을 믿고 멈추지 않는다
    "run": "learn chain; learn sweep; wait 0.3; rush 40",
}
WAYS |= {"alley_" + k: v for k, v in ALLEY.items()}

# 규칙 하나씩. 설계 문서에 적은 대로 정말 그런지 본다.
RULES: dict[str, str] = {
    "등 뒤에서 쏘면 멀리서도 한 발에 쓰러진다": "wait 1; put 170 600; until man 2; tap attack; wait 0.5; expect dead 0 0; expect shots 1 0",
    "마주 보고 쏘면 두 발을 버틴다": "wait 1; put 1040 600; until man 2; tap attack; wait 0.3; expect alive 1 2 0; until dead 1 4; expect shots 1 0",
    "경비는 총소리를 듣고 한 박자 뒤에 돌아본다": "wait 1; put 1384 600; face l; tap attack; expect mood 2 UNAWARE 0; wait 0.12; expect mood 2 UNAWARE 0; wait 0.4; expect mood 2 SEEKING 0",
    "계단 앞은 지나가고, 뛰어올라 디디면 걸어서 오르내린다": "wait 1; seat 0 1000 600; go 560; expect level -1 600 0; leap 500; until steps 1; expect steps 0; hold move_right; until level -1 440 3; expect level -1 440 0; free move_right; wait 0.2; hold move_left; wait 0.5; expect steps 0; until level -1 600 3; free move_left; expect level -1 600 0",
    "무전이 끝나기 전에 쓰러뜨리면 증원이 오지 않는다": "wait 1; hp 30; put 950 600; face r; until man 2; hold attack; until dead 1 4; free attack; wait 2; expect not raised 1 0",
    "무전이 끝나면 불이 켜지고 증원이 온다": "wait 1; hp 30; put 900 600; until mood 1 ENGAGED 4; expect not alarm 0; wait 0.9; expect not alarm 0; wait 0.4; expect alarm 0; until crew 3 5; expect crew 3 0",
    "VEIL 이 불을 끄면 경비가 요원을 놓치고, 못 찾은 증원은 돌아간다": "wait 1; hp 60; slay 0; put 900 600; until raised 1 6; until crew 2 3; until not alarm 12; expect not alarm 0; slay 2; slay 3; slay 7; put 2100 600; until not crew 1 40; expect not crew 1 0",
    "불이 켜진 방에서는 마주 본 경비도 한 발이다": "wait 1; hp 30; put 900 600; face r; until raised 1 6; until man 2; tap attack; wait 0.3; expect dead 1 0",
    "연속 조준은 조용히 하나를 쓰러뜨린 다음 한 발로 셋까지 맞힌다": """wait 1; learn mark; put 400 600; face r; tap attack; wait 0.2; expect dead 0 0; expect armed 0; expect shots 0 0;
        seat 1 580 600; seat 2 620 600; seat 7 655 600; wait 0.45; tap attack; wait 0.4; expect dead 1 0; expect dead 2 0; expect dead 7 0; expect not armed 0; expect shots 1 0""",
    "대시 제압은 마주 본 경비도 소리 없이 쓰러뜨린다": """wait 1; learn sweep; put 1110 600; face r; dash; wait 0.3; expect dead 1 0; expect shots 0 0; expect mood 2 UNAWARE 0; expect not raised 1 0;
        put 3270 600; wait 0.8; dash; wait 0.3; expect not wired 0""",
    "관통탄은 마주 본 경비를 두 발에 쓰러뜨리고 뒤의 경비까지 맞힌다": "wait 1; learn pierce; seat 7 1250 600; put 1040 600; face r; until man 2; tap attack; wait 0.3; expect alive 1 1 0; expect alive 7 2 0; until dead 1 4; expect shots 1 0",
    "가속은 쓰러뜨릴 때마다 대시를 채우고, 3초 뒤에 풀린다": "wait 1; learn chain; dash; expect not rush 0; slay 0; wait 0.1; expect rush 0; wait 2.7; expect rush 0; wait 0.4; expect not rush 0",
    "빠른 소등은 5초 만에 불을 끈다": "wait 1; hp 60; learn dark; put 900 600; until raised 1 6; wait 4.7; expect alarm 0; wait 0.6; expect not alarm 0",
    "방어막은 고르자마자 차 있다": "wait 1; learn barrier; wait 0.1; expect shield 0",
    "방해 장치 곁에서는 VEIL 이 끊기고, 부수면 돌아와 문을 연다": "wait 1; hp 30; slay 5; slay 6; put 3000 600; wait 0.3; expect not cut 0; put 3420 600; wait 0.2; expect cut 0; wait 2.4; expect not open 0; put 3200 600; face r; expect cut 0; hold attack; until not wired 3; free attack; wait 0.2; expect not cut 0; put 3420 600; until open 4; expect open 0",
    "아래에 있던 경비들이 위층의 총소리를 듣고 계단으로 올라온다": "wait 1; put 900 440; face r; tap attack; put 1310 440; expect level 1 600 0; until level 0 440 9; expect level 0 440 0; until level 1 440 12; expect level 1 440 0",
}


def _go(plan: str, a: argparse.Namespace, out: Path | None = None) -> tuple[int, str]:
    with tempfile.TemporaryDirectory(prefix="nightplay_", ignore_cleanup_errors=True) as td:
        env = isolated_env(Path(td), {"NIGHT_PLAN": WAYS.get(plan, plan), "NIGHT_FROM": str(a.frm), "NIGHT_HP": str(a.hp or ""),
                                      "NIGHT_FILM": a.film, "NIGHT_OUT": str(out.resolve()).replace("\\", "/") if out else "",
                                      "NIGHT_CAPTIONS": "1" if a.captions else "", "NIGHT_PICKS": getattr(a, "picks", "")})
        if a.touch:
            env["SHOT_TOUCH"] = "1"
        if a.room or plan.startswith("alley_"):
            env["EOY_NIGHT_ROOM"] = a.room or "alley"
        if plan == "cards":
            env |= {"NIGHT_CARDS": "1", "EOY_TRY": "dark"}
        if out is None:
            return run_headless(["--path", str(ROOT), "--audio-driver", "Dummy", "--fixed-fps", "60", "tools/night_play.tscn"], env, a.timeout)
        window = [a.size if x == "1280x720" else x for x in WINDOW_ARGS]
        return run_hidden(window + ["tools/night_play.tscn"], env, a.timeout)


# 꾀를 부리지 않는 사람은 끝까지 갈 수는 있되 값을 치러야 한다. 모두 합쳐 이만큼은 쓰러지고, 이보다 자주 쓰러지지는 않는다.
ODDS: dict[str, tuple[float, float]] = {"": (1.0, 8.0), "alley": (0.4, 5.0)}


def _odds(a: argparse.Namespace) -> int:
    def one(seed: int) -> tuple[int, list[int], float, str, str]:
        log = _go(f"casual 145 {seed}", a)[1]
        falls, act = [0, 0, 0], 0
        for ln in log.splitlines():
            act = int(m.group(1)) if (m := re.search(r"만남: \d -> (\d)", ln)) else act
            falls[act] += "쓰러짐:" in ln
        end = next((ln.split("[NIGHT] ", 1)[1].strip() for ln in reversed(log.splitlines()) if "끝. 출구" in ln), "로그 없음")
        if a.logs:
            Path(a.logs).mkdir(parents=True, exist_ok=True)
            Path(a.logs, f"{seed}.txt").write_text(log, encoding="utf-8")
        good = "출구 닿음" in end and "SCRIPT ERROR" not in log
        return seed, falls, float(end.split()[0]) if good else 0.0, end, "PASS" if good else "FAIL"

    with ThreadPoolExecutor(5) as ex:
        runs = list(ex.map(one, range(1, a.runs + 1)))
    for seed, falls, secs, end, word in runs:
        print(word, seed, falls, f"{secs:.0f}초" if word == "PASS" else end)
    mean = [sum(r[1][k] for r in runs) / len(runs) for k in range(3)]
    want = ODDS[a.room]
    fine = all(r[4] == "PASS" for r in runs) and want[0] <= sum(mean) <= want[1]
    print("PASS" if fine else "FAIL", "만남마다 쓰러진 횟수 평균 %s, 합 %.1f (바라는 범위 %.1f ~ %.1f), 걸린 시간 평균 %.0f초" % (
        [round(m, 1) for m in mean], sum(mean), *want, sum(r[2] for r in runs) / len(runs)))
    return 0 if fine else 1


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
    for name in ("log", "pics", "cards", "check", "odds"):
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
        p.add_argument("--room", default="", choices=["", "alley"])
        p.add_argument("--sheet", default="")
        p.add_argument("--cols", type=int, default=3)
        p.add_argument("--width", type=int, default=640)
        p.add_argument("--timeout", type=int, default=400 if name == "odds" else 200)
        if name == "odds":
            p.add_argument("--runs", type=int, default=12)
            p.add_argument("--logs", default="")
            p.add_argument("--picks", default="")
    a = ap.parse_args()
    if a.cmd == "odds":
        return _odds(a)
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
            good = "출구 닿음, 쓰러진 횟수 0," in last and "SCRIPT ERROR" not in log
            bad += not good
            print("PASS" if good else "FAIL", name, last)
        for name, (rc, log) in zip(RULES, ex.map(lambda n: _go(RULES[n], a), RULES)):
            lost = [ln.split("[NIGHT] ", 1)[1] for ln in log.splitlines() if "FAIL:" in ln or "SCRIPT ERROR" in ln]
            good = not lost and "PASS:" in log and "[NIGHT] DONE" in log
            bad += not good
            print("PASS" if good else "FAIL", name, " / ".join(lost))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
