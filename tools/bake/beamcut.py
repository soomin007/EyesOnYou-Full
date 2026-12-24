"""빛줄기가 비스듬한 벽이나 바닥을 앞뒤로 갈라 그려서 생긴 줄을 찾는다. 그래픽 카드를 쓰지 않고 방 서른 개에 8초쯤 걸린다.

    python tools/bake/beamcut.py [방 이름 ...]

빛줄기는 한 깊이에 놓인 판이다. 비스듬한 면이 그 깊이를 지나면 뒤쪽 토막에만 빛이 얹혀, 갈라진 자리에 밝기가 뚝 바뀌는 줄이 선다.
match, check, seams 는 자리만 재므로 이 줄을 찾지 못한다. 후보만 알려 주는 것이니 화면에서 눈으로 확인하고, 보이면 beams() 의
"behind" 를 그 면 뒤로 옮기거나 빛줄기를 면이 지나지 않는 깊이로 옮겨 다시 굽는다.
"""
import collections
import io
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import calm
import roomfile


def scan(room):
    plan, pages = roomfile.read("rooms/" + room)[:2]
    q = calm.quads(plan); art = {}; parts = []; at = 0
    for e in plan["draw"]:
        for p in e["parts"]:
            n = int(p["n"]); parts.append((at, at + n, str(e["page"]), p, str(e.get("sprite", "")))); at += n
    beams = [t for t in parts if int(t[3]["f"]) & 32]
    walls = collections.defaultdict(list)                       # 같은 눈과 배율로 구운 비스듬한 토막들
    for a, b, page, p, spr in parts:
        if int(p["f"]) & 16 or spr: continue
        for i in range(a, b):
            if abs(q[i, 6] - q[i, 7]) > 0.002: walls[(float(p["r"][0]), float(p["r"][1]), float(p["k"]), int(p["f"]) & 12)].append(i)
    out = []
    for a, b, page, p, _ in beams:
        if page not in art: art[page] = np.asarray(Image.open(io.BytesIO(pages[page])).convert("RGB"), np.float32) / 255.0
        im = art[page]; rb = p["r"]; k = float(p["k"]); pb = q[a, 6]
        def light(X, Y):
            v = np.zeros(len(X))
            for j in range(a, b):
                on = (X >= q[j, 0]) & (X < q[j, 2]) & (Y >= q[j, 1]) & (Y < q[j, 3])
                if on.any():
                    u = np.clip((q[j, 4] + (X[on] - q[j, 0]) * k).astype(int), 0, im.shape[1] - 1); w = np.clip((q[j, 5] + (Y[on] - q[j, 1]) * k).astype(int), 0, im.shape[0] - 1)
                    v[on] = (im[w, u] ** 2) @ np.array([0.3, 0.59, 0.11]) * float(p.get("g", 1.0)) * 255
            return v
        for (rx, ry, _k, way), ids in walls.items():
            back = [i for i in ids if i < a]; front = [i for i in ids if i >= b]
            if not back or not front: continue
            F = q[front]
            for i in back:
                s = q[i]
                for side in ((0,) if way == 4 else (1,)):        # 0 은 세로로 갈라진 곳(벽), 1 은 가로로 갈라진 곳(바닥과 천장)
                    lo, hi = (0, 2) if side == 0 else (1, 3); m0, m1 = (1, 3) if side == 0 else (0, 2)
                    for edge, other in ((hi, lo), (lo, hi)):
                        near = np.where(np.abs(F[:, other] - s[edge]) < 4.0)[0]
                        for j in near:
                            t0, t1 = max(s[m0], F[j, m0]), min(s[m1], F[j, m1])
                            if t1 - t0 < 4: continue
                            tt = np.arange(t0 + 1, t1 - 1, 2.0)
                            if (F[j, 6] + F[j, 7] - s[6] - s[7]) * (1 if edge == hi else -1) * (s[7] - s[6]) <= 0: continue
                            pe = float(s[7] if edge == hi else s[6])
                            if abs(pe - pb) > 0.03: continue
                            along = (rb[0] - rx) * pe if side == 0 else (rb[1] - ry) * pe
                            cross = (rb[1] - ry) * pe if side == 0 else (rb[0] - rx) * pe
                            E = np.full(len(tt), s[edge] + along); T = tt + cross
                            v = light(E, T) if side == 0 else light(T, E)
                            if v.size:
                                z = 1300 - 1300 / (1 - pe); W = (T - (rb[1] if side == 0 else rb[0]) * pe) / (1 - pe); hot = W[v > 2]      # 방의 좌표
                                at_ = (float(s[edge]) - (rx if side == 0 else ry) * pe) / (1 - pe)
                                out.append((side, round(at_ / 4) * 4, round(1300 - 1300 / (1 - pb)), round(rb[0]), float(v.sum() * 2), float((v > 2).sum() * 2), float(v.max()), z, float(hot.min()) if hot.size else 1e9, float(hot.max()) if hot.size else -1e9))
    sums = collections.defaultdict(lambda: [0.0, 0.0, 0.0, 0.0, 1e9, -1e9])
    for side, x, z, rx, tot, ln, top, zz, lo, hi in out:
        t = sums[(side, x, z, rx)]; t[0] += tot; t[1] += ln; t[2] = max(t[2], top); t[3] = zz; t[4] = min(t[4], lo); t[5] = max(t[5], hi)
    return sorted(((t[1], t[0] / max(t[1], 1), t[2], key, t[3], t[4], t[5]) for key, t in sums.items() if t[1] >= 24), reverse=True, key=lambda e: e[0] * e[1])

rooms = sys.argv[1:] or sorted(p.stem for p in (roomfile.BAKED / "rooms").glob("*.room"))
for r in rooms:
    got = scan(r)
    print(f"{r:20s} {len(got)}곳", *[f"\n    {'벽의 세로줄 x' if k[0] == 0 else '바닥의 가로줄 y'} {k[1]}, z {zz:.0f}, {'y' if k[0] == 0 else 'x'} {lo:.0f}~{hi:.0f}, 빛줄기의 깊이 {k[2]}와 눈 {k[3]}: 길이 {ln:.0f}px, 밝기 차이 {me:.1f}(가장 큰 데 {top:.1f})" for ln, me, top, k, zz, lo, hi in got[:5]], flush=True)
