"""방마다 성격이 다른 봇 셋을 돌려 그 방이 무엇을 요구하는지 표로 만든다(tools/FunProbe.gd).

    python tools/fun_probe.py run <출력 폴더> [--only route_a,route_b:1] [--styles runner,camper,fighter] [--seeds 2] [--hits] [--plays 1]
    python tools/fun_probe.py show <폴더> [--before <이전 폴더>]
    python tools/fun_probe.py film <묶음 그림.jpg> --only route_a:1 [--style fighter] [--at 120,480,20] [--start x,y] [--cols 4] [--width 480]

film 은 봇 하나가 싸우는 모습을 일정한 간격(처음, 끝, 간격 프레임)으로 찍어 한 장으로 묶는다. 낱장은 같은 이름의 폴더에 남는다.
시드마다 봇이 조금씩 늦게 나서므로 판이 갈린다. 방 하나를 고치고 전과 견줄 때는 --seeds 6 으로 둘 다 잰다. 한 판으로는 우연과 가려지지 않는다.
run 의 --human 은 봇이 시드마다 다른 때에 잠깐씩 손을 놓게 한다. 늘 똑같이 움직이는 봇이 용케 피하던 자리가 드러난다.
run 의 --hand 는 봇의 손재주다(tools/BotHand.gd). 예전 봇은 총알을 거의 피하지 못하므로, 맞은 횟수를 사람과 비교할 때는 이것을 쓴다.
run 과 film 의 --plays 는 지금까지 완주한 횟수다. 홀수이면 거짓 표시가 다른 자리에 선다(맵 자료의 deceits_alt, feigns_alt).

표 읽는 법: runner 는 싸우지 않고 달리기만 한 봇, camper 는 멀리 서서 쏘기만 한 봇, fighter 는 평소 봇이다.
피해 숫자는 방 하나에서 맞은 횟수이고, 빈 시간은 화면에 적도 탄도 없던 가장 긴 시간(초)이다.
빈 시간 옆의 숫자는 그 시간이 시작하고 끝난 자리다(가로 방은 x, 세로 방은 y).
느낌표(!)는 120초 안에 끝내지 못한 방이고, X 는 지킬 것을 못 지켜 임무에 실패한 방이다.
막마다의 줄은 중앙값(평균)이다. 무너지는 맵처럼 봇이 기믹에 맞기만 하는 방이 평균을 끌어올리기 때문이다.
조각은 방 하나에서 얻은 회복 조각의 평균이다. 네 개가 체력 한 칸이다.
"""
from __future__ import annotations

import argparse
import statistics as st
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from hidden_desktop import fresh, run_hidden  # noqa: E402
from map_shots import ROOT, WINDOW_ARGS, cmd_sheet, isolated_env, run_headless  # noqa: E402

COLS = ["room", "act", "style", "seed", "end", "time", "dmg", "kills", "total", "near", "threat", "empty", "where", "shards", "said", "hush"]


def _shard(i: int, n: int, a: argparse.Namespace, out: Path, tmp: Path) -> tuple[int, str]:
    env = isolated_env(tmp / f"ud{i}", {
        "FUN_OUT": str(out / f"part{i}.csv").replace("\\", "/"), "FUN_SHARD": f"{i}/{n}",
        "FUN_ONLY": a.only or "", "FUN_STYLES": a.styles or "", "FUN_SEEDS": str(a.seeds),
        "FUN_HITS": "1" if a.hits else "", "FUN_PLAYS": str(a.plays), "FUN_HUMAN": "1" if getattr(a, "human", False) else "", "FUN_HAND": getattr(a, "hand", ""),
    })
    return run_headless(["--path", str(ROOT), "--audio-driver", "Dummy", "--fixed-fps", "60", "tools/fun_probe.tscn"], env, a.timeout)


def cmd_run(a: argparse.Namespace) -> int:
    out = Path(a.out)
    fresh(out, ("part*.csv",))
    t0, bad, hits, cores, envs, booms, wits, lives = time.time(), 0, {}, {}, {}, [], {}, {}
    with tempfile.TemporaryDirectory(prefix="funprobe_", ignore_cleanup_errors=True) as td:
        with ThreadPoolExecutor(a.shards) as ex:
            for i, f in enumerate([ex.submit(_shard, i, a.shards, a, out, Path(td)) for i in range(a.shards)]):
                rc, log = f.result()
                for ln in log.splitlines():
                    if "[FUN] SLOW" in ln or "[FUN] STUCK" in ln:
                        print(ln, flush=True)
                    elif "[FUN] CORE" in ln:
                        room, style, left = ln.split("[FUN] CORE ")[1].split(" ")
                        cores.setdefault((room, style), []).append(int(left.split("/")[0]))
                    elif "[FUN] ENV" in ln:
                        room, style, t, x, y, by, kind = ln.split("[FUN] ENV ")[1].split(" ")
                        envs.setdefault((room, by), {}).setdefault(style, []).append((float(t), f"{t}초 {kind}({x},{y})"))
                    elif "[FUN] LIFE" in ln:
                        room, style, kind, secs, acts, far, first = ln.split("[FUN] LIFE ")[1].split(" ")
                        lives.setdefault(style, {}).setdefault(kind, []).append((float(secs), int(acts), int(far), float(first)))
                    elif "[FUN] BOOM" in ln:
                        booms.append(ln.split("[FUN] BOOM ")[1])
                    elif "[FUN] WALL" in ln or "[FUN] HOP" in ln:
                        what, room = ln.split("[FUN] ")[1].split(" ")[:2]
                        wits.setdefault(what, []).append(room)
                    elif "[FUN] HIT" in ln:
                        room, style, x, y, by = ln.split("[FUN] HIT ")[1].split(" ", 4)
                        hits.setdefault((room, by), {}).setdefault(style, []).append(f"{x},{y}")
                errs = [ln for ln in log.splitlines() if "SCRIPT ERROR" in ln or "Parse Error" in ln]
                if rc != 0 or errs or "[FUN] DONE" not in log:
                    bad += 1
                    print(f"[fun] shard {i} rc={rc}\n" + ("\n".join(errs[:8]) or log[-1200:]))
    for style, kinds in sorted(lives.items()):       # 쓰러진 적이 화면에서 산 시간의 가운뎃값과, 한 번도 공격하지 못한 몫
        for kind, them in sorted(kinds.items(), key=lambda kv: -len(kv[1])):
            secs, far, first = sorted(one[0] for one in them), sorted(one[2] for one in them), sorted(one[3] for one in them if one[3] >= 0)
            print(f"[fun] 산 시간 {style:8s} {kind:10s} {len(them):4d}명  {secs[len(secs) // 2]:5.1f}초  공격 못 하고 쓰러짐 {100 * sum(1 for one in them if one[1] == 0) // len(them):3d}%"
                  f"  쓰러진 거리 {far[len(far) // 2]:4d}  예고까지 {first[len(first) // 2] if first else -1:4.1f}초({100 * len(first) // len(them)}%)")
    for (room, by), who in sorted(hits.items()):
        print(f"{room[6:]:24s} {by}  " + "  ".join(f"[{k}] {' '.join(sorted(v, key=lambda s: int(s.split(',')[0])))}" for k, v in sorted(who.items())))
    for (room, by), who in sorted(envs.items()):
        print(f"{room[6:]:24s} 적이 {by} 에 죽음  " + "  ".join(f"[{k}] {len(v)}번: {', '.join(s for _, s in sorted(v))}" for k, v in sorted(who.items())))
    for (room, style), left in sorted(cores.items()):
        print(f"{room[6:]:24s} 코어에 남은 체력 [{style}] " + " ".join(map(str, sorted(left))))
    if booms:       # 자폭병이 요원에게서 얼마나 떨어진 데서 끝났는가. 다가오지 못하면 이 거리가 총이 닿는 거리(495)에 몰린다
        far = sorted(int(b.split()[2]) for b in booms)
        near = sum(d < 200 for d in far)
        print(f"자폭병 {len(far)}명이 끝난 거리: 가운데값 {far[len(far) // 2]}, 200 안 {near}명, 스스로 터짐 {sum(b.endswith('스스로') for b in booms)}명")
    for what, name in (("WALL", "방패 뒤에 숨은 적"), ("HOP", "총알을 뛰어 피한 일")):
        if what in wits:
            by_room = sorted(((wits[what].count(r), r[6:]) for r in set(wits[what])), reverse=True)
            print(f"{name} {len(wits[what])}번: " + ", ".join(f"{r} {n}" for n, r in by_room))
    print(f"[fun] rows={len(load(out))} bad_shards={bad} {time.time() - t0:.0f}s -> {out}")
    return 1 if bad else 0


def load(d: Path) -> list[dict]:
    rows = []
    for f in sorted(Path(d).glob("part*.csv")):
        for ln in f.read_text(encoding="utf-8").splitlines():
            if ln.strip():
                rows.append(dict(zip(COLS, ln.split(","))))
    return rows


def _table(d: Path) -> dict:
    t: dict = {}
    for r in load(d):
        t.setdefault((int(r["act"]), r["room"]), {}).setdefault(r["style"], []).append(r)
    return t


def _mean(rs: list[dict], k: str) -> float:
    return st.mean(float(r[k]) for r in rs) if rs else float("nan")


def _mid(rs: list[dict], k: str) -> float:
    return st.median(float(r[k]) for r in rs) if rs else float("nan")


def cmd_show(a: argparse.Namespace) -> int:
    now = _table(Path(a.out))
    old = _table(Path(a.before)) if a.before else {}
    print(f"{'막 방':32s}{'달리기 봇':>14s}{'멀리서 쏘는 봇':>16s}{'평소 봇':>18s}{'화면에 적':>9s}{'위협':>6s}{'빈 시간':>8s}")
    for (act, room), s in sorted(now.items()):
        cells = []
        for k in ("runner", "camper", "fighter"):
            rs = s.get(k, [])
            c = f"{_mean(rs, 'time'):.0f}초 {_mean(rs, 'dmg'):.1f}" if rs else "-"
            if rs and any(r["end"] == "LOST" for r in rs):
                c += "X"
            elif rs and any(r["end"] != "GOAL" for r in rs):
                c += "!"
            o = old.get((act, room), {}).get(k)
            if o:
                c += f"({_mean(o, 'dmg'):.1f})"
            if k == "fighter" and rs:
                c += f" {_mean(rs, 'kills'):.0f}/{_mean(rs, 'total'):.0f}"
            cells.append(c)
        f = s.get("fighter") or s.get("camper") or s.get("runner")
        print(f"{act} {room[6:]:26s}{cells[0]:>16s}{cells[1]:>18s}{cells[2]:>22s}{_mean(f, 'near'):>8.0f}%{_mean(f, 'threat'):>7.0f}%{_mean(f, 'empty'):>8.1f}  {f[0].get('where', '')}")
    for act in range(1, 6):
        parts = []
        for k in ("runner", "camper", "fighter"):
            rs = [r for (ac, _), s in now.items() if ac == act for r in s.get(k, [])]
            os_ = [r for (ac, _), s in old.items() if ac == act for r in s.get(k, [])]
            if rs:
                parts.append(f"{k} 피해 {_mid(rs, 'dmg'):.1f}({_mean(rs, 'dmg'):.1f})"
                             + (f" [전 {_mid(os_, 'dmg'):.1f}({_mean(os_, 'dmg'):.1f})]" if os_ else "")
                             + f" 무피해 {100 * sum(r['dmg'] == '0' for r in rs) // len(rs)}%"
                             + (f" 조각 {_mean([r for r in rs if 'shards' in r], 'shards'):.1f}" if any('shards' in r for r in rs) else ""))
        print(f"막 {act}: " + " / ".join(parts))
    return 0


def cmd_film(a: argparse.Namespace) -> int:
    path = Path(a.path)
    d = path.with_suffix("")
    fresh(d)
    with tempfile.TemporaryDirectory(prefix="funfilm_", ignore_cleanup_errors=True) as td:
        env = isolated_env(Path(td), {"FUN_ONLY": a.only, "FUN_STYLES": a.style, "FUN_SEEDS": "1", "FUN_FILM_AT": a.at,
                                      "FUN_START": a.start, "FUN_CLEAN": "1" if a.clean else "", "FUN_PLAYS": str(a.plays), "FUN_PULL": str(a.pull),
                                      "FUN_FILM": str(d.resolve()).replace("\\", "/")})
        rc, log = run_hidden([a.size if x == "1280x720" else x for x in WINDOW_ARGS] + ["tools/fun_probe.tscn"], env, a.timeout)
    if rc != 0 or "[FUN] DONE" not in log or "SCRIPT ERROR" in log:
        print(log[-1500:])
        return 1
    return cmd_sheet(argparse.Namespace(dir=str(d), path=str(path), cols=a.cols, width=a.width, match=""))


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    r = sp.add_parser("run")
    r.add_argument("out")
    r.add_argument("--only")
    r.add_argument("--hits", action="store_true", help="맞은 자리와 때린 스크립트를 방마다 모아 적는다")
    r.add_argument("--human", action="store_true", help="봇이 시드마다 다른 때에 잠깐씩 손을 놓게 한다")
    r.add_argument("--hand", default="", help="봇의 손재주. new, usual, deft 가운데 하나(tools/BotHand.gd). 적지 않으면 예전 봇이다")
    r.add_argument("--styles")
    r.add_argument("--seeds", type=int, default=1)
    r.add_argument("--plays", type=int, default=0, help="지금까지 완주한 횟수. 홀수이면 거짓 표시가 다른 자리에 선다")
    r.add_argument("--shards", type=int, default=7)
    r.add_argument("--timeout", type=int, default=900)
    r.set_defaults(fn=cmd_run)
    s = sp.add_parser("show")
    s.add_argument("out")
    s.add_argument("--before")
    s.set_defaults(fn=cmd_show)
    fl = sp.add_parser("film")
    fl.add_argument("path")
    fl.add_argument("--only", required=True)
    fl.add_argument("--style", default="fighter")
    fl.add_argument("--at", default="120,480,20")
    fl.add_argument("--start", default="", help="요원을 세울 자리 x,y. 비우면 방의 출발점이다")
    fl.add_argument("--plays", type=int, default=0, help="지금까지 완주한 횟수. 홀수이면 거짓 표시가 다른 자리에 선다")
    fl.add_argument("--size", default="1280x720", help="창 크기. 폰 가로는 1600x720")
    fl.add_argument("--pull", type=int, default=0, help="이 프레임에 관문의 레버를 당긴다. 불이 꺼지는 방을 찍을 때 쓴다")
    fl.add_argument("--clean", action="store_true", help="소개용 사진. 디버그 표시와 효과음 자막을 감춘다")
    fl.add_argument("--cols", type=int, default=4)
    fl.add_argument("--width", type=int, default=480)
    fl.add_argument("--timeout", type=int, default=200)
    fl.set_defaults(fn=cmd_film)
    a = ap.parse_args()
    return a.fn(a)


if __name__ == "__main__":
    sys.exit(main())
