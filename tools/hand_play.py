"""손재주가 다른 봇 셋이 진짜 하트로 막을 끝까지 해 본다(tools/HandPlay.gd, tools/BotHand.gd).

    python tools/hand_play.py [--act 1] [--whole] [--hands new,usual,deft] [--seeds 8] [--routes rooftops,sewers] [--out <폴더>] [--jobs 5]
        막을 적으면 그 막의 처음에서, 앞의 막에서 받았을 만큼의 카드를 쥐고 시작한다. --whole 이면 막 1부터 그 막까지 이어서 한다
    python tools/hand_play.py --only pump_station [--act 1] [--seeds 8]     맵 하나만 빠르게. 쓰러지면 하트를 채워 그 방부터 다시 한다
    python tools/hand_play.py show <폴더> [--before <이전 폴더>]
    python tools/hand_play.py where <폴더> <손> <방:번호> [--step 300]      자리마다 몇 번 쓰러지고 무엇에 맞았는지

new 는 처음 해 보는 사람, usual 은 보통 사람, deft 는 익숙한 사람을 흉내 낸다. 하트 셋을 막의 끝까지 들고 가고, 쓰러지면 막의 처음부터 다시 한다.
봇의 손재주는 사람을 재서 얻은 것이 아니라 정한 것이다. 방을 고치기 전과 후를 비교하고, 어느 자리에서 쓰러지는지를 볼 때 쓴다.
"""
from __future__ import annotations

import argparse
import json
import statistics as st
import sys
import tempfile
import time
from collections import Counter, defaultdict
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from hidden_desktop import ROOT, isolated_env, run_headless  # noqa: E402

WHO = {"new": "처음 하는 사람", "usual": "보통 사람", "deft": "익숙한 사람", "hold": "공격을 누른 채 달려드는 사람"}
LEVELS = ["story", "rookie", "field", "veteran"]      # 난이도. scripts/state/Difficulty.gd 의 차례와 같다


def one(hand: str, seed: int, a: argparse.Namespace, tmp: Path) -> dict:
    routes = ",".join("route_" + r.removeprefix("route_") for r in a.routes.split(",") if r)
    env = isolated_env(tmp / f"{hand}{seed}", {"HAND_KIND": hand, "HAND_SEED": str(seed), "HAND_ACT": str(a.act - 1), "HAND_TRIES": str(a.tries), "HAND_ROUTES": routes, "HAND_LEVEL": str(LEVELS.index(a.level)), "HAND_WHOLE": "1" if a.whole else "", "HAND_HERE": "1" if a.here else "",
                                                       "HAND_ONLY": "route_" + a.only.removeprefix("route_") + (":" + a.room if a.room else "") if a.only else ""})
    try:
        _, log = run_headless(["--path", str(ROOT), "--audio-driver", "Dummy", "--fixed-fps", "60", "tools/hand_play.tscn"], env, a.timeout)
    except Exception as e:  # 시간 초과
        return {"hand": hand, "seed": seed, "end": type(e).__name__, "falls": [], "rooms": [], "play": 0.0, "level": 0}
    errs = [ln.strip() for ln in log.splitlines() if "SCRIPT ERROR" in ln or "Parse Error" in ln]
    for ln in log.splitlines():
        if ln.startswith("[HAND] DONE "):
            got = json.loads(ln[12:])
            got["errs"] = errs[:3]
            return got
    return {"hand": hand, "seed": seed, "end": "죽음 " + " / ".join(errs[:2] or log.splitlines()[-3:]), "falls": [], "rooms": [], "play": 0.0, "level": 0}


def show(runs: list[dict]) -> None:
    by = defaultdict(list)
    for r in runs:
        by[r["hand"]].append(r)
    for hand in [h for h in WHO if h in by]:
        rs = by[hand]
        ok = [r for r in rs if r["end"] == "PASS"]
        falls = [len(r["falls"]) for r in rs]
        print(f"\n{WHO[hand]} {len(rs)}판: 막을 끝낸 판 {len(ok)}, 쓰러진 횟수 평균 {st.mean(falls):.1f} (가운데 {st.median(falls):.0f}, 한 번도 안 쓰러진 판 {falls.count(0)}), "
              f"방 안에서 보낸 시간 {st.mean(r['play'] for r in rs):.0f}초")
        felled = {k: sum(r.get("felled", {}).get(k, 0) for r in rs) for k in ("butt", "gun", "mg", "rifle")}
        most = sum(felled.values())
        if most:
            print(f"  쓰러뜨린 적 {most}: " + ", ".join(f"{w} {felled[k]} ({100 * felled[k] / most:.0f}%)" for k, w in {"gun": "기본 총", "mg": "기관총", "rifle": "저격총", "butt": "개머리"}.items()))
        guns = {k: sum(r.get("guns", {}).get(k, 0) for r in rs) / len(rs) for k in ("fell", "took", "left")}
        if guns["fell"]:
            print(f"  한 판에 떨어진 총 {guns['fell']:.1f}, 주운 총 {guns['took']:.1f}, 쏘지 않고 버린 탄 {guns['left']:.0f}")
        odd = [f"{r['seed']}:{r['end'][:120]}" for r in rs if r["end"] not in ("PASS", "GAVE_UP")] + [e for r in rs for e in r.get("errs", [])][:3]
        if odd:
            print("  끝까지 못 잰 판", odd)
        rooms = defaultdict(list)
        for r in rs:
            for m in r["rooms"]:
                rooms[f"{m['id']}:{m['seg']}"].append(m)
        for k, ms in rooms.items():
            done = [m for m in ms if m["end"] == "GOAL"]
            t = st.mean(m["t"] for m in done) if done else 0.0
            hit = st.mean(m["hits"] for m in ms)
            fell = sum(m["end"] == "FELL" for m in ms)
            secs = sum(m["t"] for m in ms)
            print(f"  {k:22s} {len(ms):3d}번 들어가 {fell:2d}번 쓰러짐, 끝낸 판 {t:5.1f}초, 맞은 횟수 {hit:4.1f}, 1분에 {60 * sum(m['hits'] for m in ms) / max(secs, 1):4.1f}"
                  + (f", 경험치 {st.mean(m['xp'] for m in done):4.1f}" if done and all("xp" in m for m in done) else "")
                  + (f", 코어에 남은 체력 {st.mean(m['core'] for m in done):.0f} (가장 적을 때 {min(m['core'] for m in done):.0f})" if done and all("core" in m for m in done) else ""))
        where = Counter((f"{f['id']}:{f['seg']}", f["x"] // 200 * 200, f["by"]) for r in rs for f in r["falls"])
        if where:
            print("  쓰러진 자리", ", ".join(f"{k[0]} x{k[1]} {k[2]} {n}번" for k, n in where.most_common(8)))


def where(folder: str, hand: str, room: str, step: int) -> None:
    runs = [json.loads(p.read_text(encoding="utf-8")) for p in sorted(Path(folder).glob("*.json"))]
    runs = [r for r in runs if r["hand"] == hand]
    came = sum(f"{m['id']}:{m['seg']}" == room for r in runs for m in r["rooms"])
    fell = Counter(f["x"] // step * step for r in runs for f in r["falls"] if f"{f['id']}:{f['seg']}" == room)
    hits: dict[int, Counter] = defaultdict(Counter)
    for r in runs:
        for b in r.get("blows", []):
            if b["id"] == room:      # 62px 안에서 맞은 것은 총알이 아니라 개머리나 방패에 맞은 것이다
                hits[b["x"] // step * step]["붙어서" if b["near"] < 62 and b["by"] in ("정찰병", "방패병", "조준병", "경비 로봇", "대형 로봇", "자폭병") else b["by"]] += 1
    print(WHO[hand], room, came, "번 들어감")
    for x in sorted(set(hits) | set(fell)):
        print(f"  x {x:5d} 쓰러짐 {fell[x]:2d}  한 번에 맞은 수 {sum(hits[x].values()) / max(came, 1):.2f}  {dict(hits[x])}")


def main() -> int:
    if len(sys.argv) > 1 and sys.argv[1] == "where":
        ap = argparse.ArgumentParser()
        for name in ("cmd", "folder", "hand", "room"):
            ap.add_argument(name)
        ap.add_argument("--step", type=int, default=300)
        a = ap.parse_args()
        where(a.folder, a.hand, a.room, a.step)
        return 0
    if len(sys.argv) > 1 and sys.argv[1] == "show":
        ap = argparse.ArgumentParser()
        ap.add_argument("cmd")
        ap.add_argument("folder")
        ap.add_argument("--before")
        a = ap.parse_args()
        for title, f in [("이전", a.before), ("지금", a.folder)]:
            if f:
                print(f"== {title} {f}")
                show([json.loads(p.read_text(encoding="utf-8")) for p in sorted(Path(f).glob("*.json"))])
        return 0
    ap = argparse.ArgumentParser()
    ap.add_argument("--act", type=int, default=1)
    ap.add_argument("--hands", default="new,usual,deft")
    ap.add_argument("--seeds", type=int, default=8)
    ap.add_argument("--first", type=int, default=0, help="첫 시드")
    ap.add_argument("--tries", type=int, default=8, help="이만큼 쓰러지면 그 판은 그만둔다")
    ap.add_argument("--routes", default="")
    ap.add_argument("--only", default="", help="이 맵 하나만 하트 셋으로 되풀이한다. 막은 이 맵이 나오는 막으로 적는다. <맵>:2 처럼 적으면 그 방(0부터) 하나만 잰다")
    ap.add_argument("--room", "--seg", dest="room", default="", help="--only <맵>:<방> 과 같다")
    ap.add_argument("--here", action="store_true", help="막의 처음이 아니라 쓰러진 방의 처음부터 다시 한다(아직 없는 규칙을 미리 재 본다)")
    ap.add_argument("--level", default="field", choices=LEVELS, help="난이도. 견습 요원, 신입 요원, 현장 요원, 베테랑 요원")
    ap.add_argument("--whole", action="store_true", help="막 1부터 --act 의 막까지 이어서 한다. 아니면 그 막만, 앞의 막에서 받았을 카드를 쥐고 한다")
    ap.add_argument("--out", default="")
    ap.add_argument("--jobs", type=int, default=5)
    ap.add_argument("--timeout", type=int, default=240)
    a = ap.parse_args()
    t0 = time.time()
    with tempfile.TemporaryDirectory(prefix="hand_", ignore_cleanup_errors=True) as td, ThreadPoolExecutor(a.jobs) as ex:
        want = [(h, s) for s in range(a.first, a.first + a.seeds) for h in a.hands.split(",")]
        runs = list(ex.map(lambda w: one(w[0], w[1], a, Path(td)), want))
    if a.out:
        out = Path(a.out)
        out.mkdir(parents=True, exist_ok=True)
        for r in runs:
            (out / f"{r['hand']}_{r['seed']:02d}.json").write_text(json.dumps(r, ensure_ascii=False), encoding="utf-8")
    show(runs)
    print(f"\n[hand] {len(runs)}판, {time.time() - t0:.0f}초")
    return 0


if __name__ == "__main__":
    sys.exit(main())
