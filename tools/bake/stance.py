"""방의 그림이 납작한 판정과 어긋나는 데를 굽기 전에 찾는다. 창도 그래픽 카드도 쓰지 않는다.

    python tools/bake/stance.py [방,방]                  방마다 한 줄씩 표로 적는다
    python tools/bake/stance.py [방,방] --long           걸린 자리를 하나씩 적는다
    python tools/bake/stance.py [방,방] --check          규칙을 어긴 방이 있으면 1 로 끝난다
    python tools/bake/stance.py [방,방] --keep 폴더       방마다 도형을 적은 json 을 남긴다

요원과 적의 판정은 깊이 0 인 면 하나에 있고 방의 그림에는 깊이가 있다. 그림이 다음 다섯을 지키면 둘이 어긋나 보이지 않는다
(까닭과 다른 게임의 예는 docs/design/art_style.md 의 "입체와 판정" 절에 있다).

  발앞    발이 놓이는 바닥은 요원의 줄보다 30 넘게 앞으로 나와 있다. 컨베이어는 28, 발판은 20 넘게 나와 있다. 이보다 짧으면 발이 앞 모서리의 흰 줄을 딛는다
  틈      요원의 줄에서 앞 끝까지 윗면이 끊기지 않는다
  길막이  부딪히지 않는 굵은 것은 요원의 줄에 걸쳐 있지 않다. 앞면이 -6 보다 뒤에 있어야 한다
  덩어리  밑에서 뚫고 올라가는 발판을 받치는 덩어리는 앞면이 -12 보다 뒤에 있다. 이보다 앞이면 몸이 덩어리 속을 지나는 것으로 보인다
  묻힘    앞 끝을 내고 덩어리를 물린 다음에도, 앞면에 붙어 있던 쇠붙이와 테두리와 칠이 제 몸의 앞에 그대로 보인다

재는 도형은 굽는 것과 같다. 방 파일이 짓고 tools/bake/Sill.gd 가 앞 끝을 낸 다음의 것이다(환경 변수 BAKE_SILL=0 을 주면 내기 전의 것을 잰다). 배치 자료에서 움직이는 발판과 부서지는 엄폐물처럼
게임이 따로 그리는 것은 방의 도형에 없으므로 여기서 재지 않는다(그것들은 tools/bake/Devices.gd 가 짓는다). 방에 함께 구운 장치도 길막이와 덩어리에서 뺀다.
"""

import argparse
import json
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from hidden_desktop import ROOT, isolated_env, run_headless  # noqa: E402

FLOOR = 30.0          # 바닥의 앞 끝이 나와 있어야 하는 만큼
BELT = 28.0           # 컨베이어의 앞 끝이 나와 있어야 하는 만큼
DECK = 20.0           # 발판의 앞 끝이 나와 있어야 하는 만큼. Sill.gd 는 이보다 짧은 것만 32 까지 내고, 방을 지은 사람이 더 낸 것은 그대로 둔다(OWN)
LANE = -6.0           # 부딪히지 않는 굵은 것의 앞면이 있어야 하는 데
BODY = -12.0          # 발판을 받치는 덩어리의 앞면이 있어야 하는 데
SHARE = 0.10          # 덩어리가 발판 밑의 이만큼을 넘게 막을 때만 센다
BURIED = 6.0          # 묻힌 것 가운데 앞에서 본 넓이가 이보다 작은 것은 화면에서 알아볼 수 없다
CELL = 4.0            # 앞면을 재는 칸의 크기

# 속이 비어 뒤가 비치는 도형(Kit.gd 의 S). 난간, 사다리, 격자, 줄 따위는 덩어리로 보이지 않는다
OPEN = {13, 14, 15, 16, 18, 19, 22, 28, 48, 49, 50, 52}
LEANS = {0, 1, 8, 9, 10, 11, 25}      # 기울여 놓으면 네모가 제 몸보다 훨씬 커지는 도형


def dump(names: list[str], out: Path) -> list[str]:
    """방 파일을 헤드리스로 지어 도형을 json 으로 받는다."""
    out.mkdir(parents=True, exist_ok=True)

    def one(part: list[str]) -> list[str]:
        with tempfile.TemporaryDirectory(prefix="stance_", ignore_cleanup_errors=True) as td:
            job = Path(td) / "job.json"
            job.write_text(json.dumps({"rooms": part, "out": out.as_posix()}), encoding="utf-8")
            rc, log = run_headless(["--path", str(ROOT), "--audio-driver", "Dummy", "--quit-after", "600", "res://tools/bake/stance.tscn"],
                                   isolated_env(Path(td) / "ud", {"STANCE_JOB": job.as_posix()}), 300)
            bad = [s.strip() for s in log.splitlines() if any(w in s for w in ("SCRIPT ERROR", "Parse Error", "[STANCE] FAIL", "기울어", "물렸다"))]
            return bad + ([] if "[STANCE] DONE" in log else [f"끝까지 돌지 못했다(rc {rc}): {log[-600:]}"])

    n = min(4, len(names))
    with ThreadPoolExecutor(n) as ex:
        return [s for r in ex.map(lambda i: one(names[i::n]), range(n)) for s in r]


def spans(prims: list, x: float, y: float) -> list[list[float]]:
    """x 에서 높이가 y 인 윗면을 이루는 도형들의 깊이 구간."""
    iv = sorted([p[8], p[11]] for p in prims if p[6] <= x <= p[9] and y - 3.0 <= p[7] <= y + 6.0 and p[11] > -200.0 and p[8] < 80.0)
    out: list[list[float]] = []
    for a, b in iv:
        if out and a <= out[-1][1] + 1.2:
            out[-1][1] = max(out[-1][1], b)
        else:
            out.append([a, b])
    return out


def reach(prims: list, x: float, y: float) -> tuple[float, bool]:
    """요원의 줄에서 끊기지 않고 앞으로 나온 길이와, 그 앞에 떨어져 놓인 것이 있는가."""
    front, torn = -99.0, False
    for a, b in spans(prims, x, y):
        if a <= 1.0 and b >= -3.0:
            front = b
        elif a > 1.0:
            torn = True
    return front, torn


def floor_at(m: dict, x: float) -> float:
    return min([m["ground"]] + [t for a, t, b, _ in m["terraces"] if a <= x <= b])


def faces(j: dict) -> tuple[np.ndarray, float]:
    """칸마다 요원의 줄에 가장 가까운 앞면의 깊이."""
    wide, tall = j["map"]["world"]
    top = -300.0
    w, h = int(wide / CELL) + 1, int((tall - top) / CELL) + 1
    f = np.full((h, w), -999.0, np.float32)
    for s, _, _, sprite, _, hidden, x0, y0, _, x1, y1, z1, turned, placed, *_ in j["prims"]:
        if hidden or sprite or placed or s in OPEN or not -40.0 < z1 < 24.0 or (turned and s in LEANS) or min(x1 - x0, y1 - y0) < 14.0:
            continue
        a, b = max(0, round(x0 / CELL)), min(w, round(x1 / CELL))
        c, d = max(0, round((y0 - top) / CELL)), min(h, round((y1 - top) / CELL))
        if a < b and c < d:
            f[c:d, a:b] = np.maximum(f[c:d, a:b], z1)
    return f, top


def buried(j: dict) -> list[tuple]:
    """전에는 어떤 것의 앞에 있어 보였는데 옮긴 뒤에 그 속으로 들어간 도형과, 제가 묻어 있던 면에서 떨어진 칠. 도형은 뒤에 있는 것이 반 넘게 받치고 있던 것만 센다."""
    wide = j["map"]["world"][0]
    ps = [p for p in j["prims"] if not p[5] and p[15] > -90.0 and p[9] > -40.0 and p[6] < wide + 40.0]
    if not ps:
        return []
    now = np.array([p[6:12] for p in ps], np.float64)
    old = now.copy()
    old[:, 2], old[:, 5] = [p[14] for p in ps], [p[15] for p in ps]
    lean = np.array([p[12] and p[0] in LEANS for p in ps])
    who = np.array([p[3] for p in ps])
    out = []
    for n, p in enumerate(ps):
        u, v = old[n], now[n]
        area = (u[3] - u[0]) * (u[4] - u[1])
        if area < BURIED:
            continue
        w, h = np.minimum(old[:, 3], u[3]) - np.maximum(old[:, 0], u[0]), np.minimum(old[:, 4], u[4]) - np.maximum(old[:, 1], u[1])
        hit = (who == who[n]) & ~lean & (w > 0) & (h > 0) & (w * h > 0.5 * area) & (u[5] > old[:, 5] + 0.05) & (v[5] < now[:, 5] - 0.05)
        if hit.any():
            out.append((u[0], u[1], "%.0fx%.0f" % (u[3] - u[0], u[4] - u[1]), round(float(v[5] - now[hit, 5].max()), 1)))
    for _, x, y, a, b in j["marks"]:
        on = [p for p in ps if p[6] < x < p[9] and p[7] < y < p[10]]
        face = [p[11] for p in on if abs(p[15] - a) < 0.3]
        if face and not any(abs(p[11] - b) < 0.3 for p in on):
            out.append((x, y, "칠", round(b - max(face), 1)))
    return out


def judge(j: dict) -> dict:
    m = j["map"]
    seen = [p for p in j["prims"] if not p[5]]
    still = [p for p in seen if not p[3]]
    wide = m["world"][0]
    pits = [(a - 16.0, b + 16.0, y) for a, y, b in m["spikes"]]
    pits += [(a, b, y) for a, y, b in m["pits"]]
    pits += [(e - 28.0, e + 28.0, y) for a, y, b in m["belts"] for e in (a, b)]      # 컨베이어의 두 끝은 게임이 덮개를 그린다
    got: dict = {"room": j["room"], "발앞": [], "틈": [], "길막이": [], "덩어리": [], "묻힘": buried(j), "floor": 99.0, "deck": 99.0}

    hung = {e["sprite"] for e in j["rig"].get("moves", []) if "half" in e}      # 게임이 흔드는 매단 발판. 멈춰 있을 때는 지은 자리에 있다
    top_of = [p for p in seen if (not p[3] or p[3] in hung) and p[9] - p[6] > 6.0 and -400.0 < p[7]]
    x = 8.0
    while x < wide:
        y = floor_at(m, x)
        if not any(a < x < b and abs(y - t) < 30.0 for a, b, t in pits):
            front, torn = reach(top_of, x, y)
            got["floor"] = min(got["floor"], front)
            belt = any(a < x < b for a, _, b in m["belts"])      # 컨베이어는 바닥의 앞 끝보다 6 뒤에 앉아 있다
            if front < (BELT if belt else FLOOR):
                got["틈" if torn else "발앞"].append((x, y, "컨베이어" if belt else "바닥", round(front, 1)))
        x += 24.0
    for n, (x0, y0, x1, _) in enumerate(m["platforms"]):
        fronts = []
        x = x0 + 8.0
        while x < x1 - 6.0:
            if not any(a - 6.0 < x < b + 6.0 and abs(y0 - t) < 30.0 for a, b, t in pits):
                fronts.append(reach(top_of, x, y0))
            x += 12.0
        if not fronts:
            continue
        short = [f for f in fronts if f[0] < DECK]
        got["deck"] = min(got["deck"], float(np.median([f[0] for f in fronts])))
        if len(short) > 0.2 * len(fronts):
            got["틈" if any(t for _, t in short) else "발앞"].append((x0, y0, f"발판 {n}", round(min(f[0] for f in short), 1)))

    walks = [(0.0, m["ground"], wide)] + [(a, t, b) for a, t, b, _ in m["terraces"]]
    decks = [(a, t, b) for a, t, b, _ in m["platforms"]]
    solid = m["hurdles"] + m["covers"] + m["ceilings"]
    for s, _, zone, _, _, _, x0, y0, z0, x1, y1, z1, turned, placed, *_ in still:
        if placed or s in OPEN or z1 <= LANE or z0 > 24.0 or z1 > 60.0 or zone == "front" or min(x1 - x0, y1 - y0) < 20.0 or (x1 - x0) * (y1 - y0) < 1600.0 or (turned and s in LEANS):
            continue
        if any(y0 >= t - 4.0 and x1 > a and x0 < b for a, t, b in walks) or any(y0 >= t - 5.0 and y1 <= t + 40.0 and x0 >= a - 18.0 and x1 <= b + 18.0 for a, t, b in decks):
            continue
        if any(x1 > q[0] - 12.0 and x0 < q[2] + 12.0 and y1 <= q[3] + 30.0 and y0 >= q[1] - 40.0 for q in solid) or x0 < 0.0 or x1 > wide:
            continue
        if any(x1 > a - 10.0 and x0 < b + 10.0 and y1 > t - 70.0 and y0 < t - 4.0 for a, t, b in walks + decks):
            got["길막이"].append((x0, y0, "%.0fx%.0f" % (x1 - x0, y1 - y0), round(z1, 1)))

    f, top = faces(j)
    for n, (x0, y0, x1, y1) in enumerate(m["platforms"]):
        under = min([floor_at(m, (x0 + x1) * 0.5)] + [q[1] for q in m["platforms"] if q[1] > y1 + 8.0 and min(q[2], x1) - max(q[0], x0) > 0.6 * (x1 - x0)])
        a, b = max(0, round(x0 / CELL)), round(x1 / CELL)
        c, d = round((y1 - top) / CELL), round((under - top) / CELL)
        if c >= d or a >= b:
            continue
        near = f[c:d, a:b]
        close = near > BODY
        if close.mean() > SHARE:
            got["덩어리"].append((x0, y0, "발판 %d, %.0f%%" % (n, close.mean() * 100.0), round(float(np.median(near[close])), 1)))
    return got


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("rooms", nargs="?", default="")
    ap.add_argument("--long", action="store_true")
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--keep")
    ap.add_argument("--from", dest="old", help="지난번에 --keep 으로 남긴 폴더를 다시 읽는다")
    a = ap.parse_args()
    names = [s for s in a.rooms.split(",") if s] or sorted(p.stem for p in (HERE / "rooms").glob("*.gd") if not p.stem.startswith("zz_"))
    with tempfile.TemporaryDirectory(prefix="stance_out_", ignore_cleanup_errors=True) as td:
        out = Path(a.old or a.keep or td).resolve()
        notes = [] if a.old else dump(names, out)
        rows = [judge(json.loads((out / f"{n}.json").read_text(encoding="utf-8"))) for n in names if (out / f"{n}.json").exists()]
    kinds = ["발앞", "틈", "길막이", "덩어리", "묻힘"]
    rows.sort(key=lambda r: -sum(len(r[k]) for k in kinds))
    print(f"{'방':<22}{'바닥 앞':>8}{'발판 앞':>8}" + "".join(f"{k:>6}" for k in kinds))
    for r in rows:
        deck = "-" if r["deck"] > 90.0 else f"{r['deck']:.1f}"
        print(f"{r['room']:<22}{r['floor']:>10.1f}{deck:>10}" + "".join(f"{len(r[k]) or '-':>8}" for k in kinds))
        if a.long:
            for k in kinds:
                for x, y, what, z in r[k][:12]:
                    print(f"    {k}  x {x:.0f} y {y:.0f}  {what}  {'제 면에서' if k == '묻힘' else '앞면'} {z}")
    for s in notes:
        if a.long or "물렸다" not in s:
            print("[stance]", s)
    bad = [r["room"] for r in rows if any(r[k] for k in kinds)]
    missing = len(names) - len(rows)
    print(f"[stance] 방 {len(rows)}개, 규칙을 어긴 방 {len(bad)}개" + (f", 읽지 못한 방 {missing}개" if missing else ""))
    return 1 if missing or (a.check and bad) else 0


if __name__ == "__main__":
    sys.exit(main())
