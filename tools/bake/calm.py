"""구운 방의 배경을 차분하게 가라앉히는 데 쓰는 작은 그림을 만들어 방 파일(.room)에 넣는다.

    python tools/bake/calm.py all            모든 방에 넣는다
    python tools/bake/calm.py rooftops_0 …   적은 방에만 넣는다
    python tools/bake/calm.py look <방> <폴더>  만든 그림을 꺼내 본다

왜 필요한가: 구운 방은 벽돌 줄눈과 전선과 창살까지 또렷해서 배경이 인물과 다툰다. 게임은 뒤로 물러난 면의 색을 둘레의 평균색 쪽으로
당겨 잔무늬의 대비만 줄인다(assets/shaders/baked.gdshader 의 settle). 밝은 곳과 어두운 곳의 큰 짜임은 그대로 남고, 윤곽도 흐려지지 않는다.
둘레의 평균은 화면에서 재려면 여러 번 읽어야 해서 여기서 미리 재어 둔다.

그림 짜임: 깊이를 넷으로 나누어 위에서 아래로 쌓는다. 칸마다 그 깊이에 있는 것만 모은 평균이라, 앞벽의 색이 뒤의 하늘에 번지지 않는다.
자리는 3D 의 x, y 이다(카메라가 움직여도 그림에 붙어 있다). 색은 방 그림과 같이 화면 색의 제곱근이다.
"""
from __future__ import annotations

import base64
import io
import sys
import zlib
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

import roomfile

EYE = 1300.0                          # 눈이 게임 면에서 떨어진 거리(셰이더의 EYE_D)
NEAR = -14.0                          # 이보다 앞에 있는 면은 가라앉히지 않으므로 모으지 않는다
CUTS = (-130.0, -330.0, -800.0)       # 깊이를 나누는 자리의 어림. 방마다 가까이에 있는 빈틈으로 옮긴다
W, H = 256, 64                        # 한 칸의 크기. 폰은 이 그림도 절반으로 줄여 받는다
CELL = 4.0                            # 모을 때 쓰는 칸의 크기(화면 픽셀)
SOFT = 14.0                           # 평균을 내는 폭(화면 픽셀, 표준편차). 이보다 잔 무늬만 옅어진다
SEAM = 0.010                          # 뒤로 뻗은 면이 나눈 깊이를 지나는 자리에서 두 칸의 평균이 이보다 다르면 금이 보인다(화면 색의 제곱근에서 잰 밝기)
BLEND = 0.30                          # 그런 자리에서 두 칸을 섞는 반 폭. 나눈 깊이에 대한 몫이다
FLAT = 0.45                           # 셰이더가 평균색 쪽으로 당기는 몫(CALM_FLAT 과 같은 수다)
MARGIN = 0.03                         # 칸의 가장자리에서 비워 두는 몫. 셰이더의 clamp 와 같은 수다
ADD = 16


def quads(plan: dict) -> np.ndarray:
    n = int(plan["quads"][0])
    raw = np.frombuffer(zlib.decompress(base64.b64decode(plan["quads"][1])), "<i4").reshape(8, n).astype(np.int64)
    q = np.cumsum(raw, axis=1).astype(np.float64)
    q[:6] *= 0.001
    q[6:] *= 0.000001
    return q.T


def cuts(z: np.ndarray, area: np.ndarray) -> list[float]:
    """네모가 없는 깊이로 나눈다. 비스듬한 면이 두 칸에 걸치면 그 자리에 금이 보이기 때문이다."""
    out = []
    for c in CUTS:
        lo, hi = c * 1.35, c * 0.7
        near = np.sort(z[(z > lo) & (z < hi)])
        edge = np.concatenate([[lo], near, [hi]])
        gap = np.diff(edge)
        i = int(np.argmax(gap))
        out.append(round(float((edge[i] + edge[i + 1]) / 2), 1))
    return out


def seams(plan: dict, strip: np.ndarray, boxes: list, cut: list) -> list[float]:
    """나눈 깊이마다 이웃한 두 칸을 섞을 반 폭. 뒤로 뻗은 바닥과 옆벽이 그 깊이를 지나고 두 칸의 평균이 눈에 띄게 다를 때만 섞는다.
    비스듬한 면이 없는 깊이나 어둡고 고른 바닥은 0 이라서, 앞의 색이 뒤로 번지지 않고 셰이더도 한 번만 읽는다."""
    q = quads(plan)
    depth = [EYE - EYE / (1.0 - q[:, 6 + i]) for i in (0, 1)]
    keep = np.zeros(len(q), bool)
    eye = np.zeros((len(q), 2))
    at = 0
    movers = set(plan["rig"].get("hosts", [])) | {str(m["sprite"]) for m in plan["rig"].get("moves", [])}
    for e in plan["draw"]:
        for p in e["parts"]:
            n = int(p["n"])
            keep[at:at + n] = not (int(p["f"]) & ADD or e.get("front") or str(e["sprite"]) in movers)
            eye[at:at + n] = p["r"][0], p["r"][1]
            at += n
    par = (q[:, 6] + q[:, 7]) / 2
    x = ((q[:, 0] + q[:, 2]) / 2 - eye[:, 0] * par) / (1.0 - par)
    y = ((q[:, 1] + q[:, 3]) / 2 - eye[:, 1] * par) / (1.0 - par)
    area = np.abs((q[:, 2] - q[:, 0]) * (q[:, 3] - q[:, 1]))
    out = []
    for i, c in enumerate(cut):
        on = keep & (np.minimum(*depth) < c - 0.5) & (np.maximum(*depth) > c + 0.5) & (area > 60.0)
        worst = 0.0
        if on.any():
            lum = []
            for g in (i, i + 1):
                bx, by, bw, bh = boxes[g]
                u = np.clip((x[on] - bx) / bw, MARGIN, 1.0 - MARGIN) * W - 0.5
                v = np.clip((y[on] - by) / bh, MARGIN, 1.0 - MARGIN) * H - 0.5 + g * H
                got = cv2.remap(strip, u.astype(np.float32).reshape(-1, 1), v.astype(np.float32).reshape(-1, 1), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
                lum.append(got.reshape(-1, 3) @ np.array([0.30, 0.59, 0.11], np.float32))
            step = np.abs(lum[0] - lum[1]) * FLAT
            order = np.argsort(step)
            worst = float(step[order][np.searchsorted(np.cumsum(area[on][order]), 0.8 * area[on].sum())])      # 넓이로 센 다섯째 한 몫
        out.append(round(BLEND * abs(c), 1) if worst > SEAM else 0.0)
    return out


def gather(plan: dict, pages: dict[str, bytes]) -> tuple[np.ndarray, list, list]:
    """깊이 넷의 평균 그림과, 그림마다 덮는 자리, 깊이를 나눈 값."""
    q = quads(plan)
    par = (q[:, 6] + q[:, 7]) / 2
    z = EYE - EYE / (1.0 - par)
    area = np.abs((q[:, 2] - q[:, 0]) * (q[:, 3] - q[:, 1]))
    cut = cuts(z, area)
    art: dict[str, np.ndarray] = {}
    groups: list[list] = [[], [], [], []]
    at = 0
    movers = set(plan["rig"].get("hosts", [])) | {str(m["sprite"]) for m in plan["rig"].get("moves", [])}
    for e in plan["draw"]:
        page = str(e["page"])
        for p in e["parts"]:
            n = int(p["n"])
            first, at = at, at + n
            if int(p["f"]) & ADD or e.get("front") or str(e["sprite"]) in movers:
                continue
            for i in range(first, first + n):
                if z[i] > NEAR:
                    continue
                g = sum(z[i] <= c for c in cut)
                groups[g].append((i, page, float(p["r"][0]), float(p["r"][1]), float(p["k"])))
    strip = np.zeros((H * 4, W, 3), np.float32)
    boxes = []
    for g, some in enumerate(groups):
        if not some:
            boxes.append([0.0, 0.0, 1.0, 1.0])
            continue
        ids = np.array([s[0] for s in some])
        rx = np.array([s[2] for s in some])
        ry = np.array([s[3] for s in some])
        s_ = 1.0 - par[ids]
        x0 = (q[ids, 0] - rx * par[ids]) / s_
        x1 = (q[ids, 2] - rx * par[ids]) / s_
        y0 = (q[ids, 1] - ry * par[ids]) / s_
        y1 = (q[ids, 3] - ry * par[ids]) / s_
        weight = area[ids] / area[ids].sum()
        cell = CELL / float((s_ * weight).sum())
        # 가장 먼 하늘처럼 아주 넓은 것도 있으므로 칸 수에 끝을 둔다
        bx0, bx1, by0, by1 = x0.min(), x1.max(), y0.min(), y1.max()
        cell = max(cell, (bx1 - bx0) / 1600.0, (by1 - by0) / 900.0)
        w, h = int(np.ceil((bx1 - bx0) / cell)) + 1, int(np.ceil((by1 - by0) / cell)) + 1
        col = np.zeros((h, w, 3), np.float32)
        cov = np.zeros((h, w, 1), np.float32)
        for j, (i, page, _rx, _ry, k) in enumerate(some):
            if page not in art:
                art[page] = np.asarray(Image.open(io.BytesIO(pages[page])).convert("RGBA"), np.float32) / 255.0
            a = art[page]
            u, v = q[i, 4], q[i, 5]
            pw, ph = (q[i, 2] - q[i, 0]) * k, (q[i, 3] - q[i, 1]) * k
            u0, v0 = int(round(u)), int(round(v))
            piece = a[v0:max(v0 + 1, int(round(v + ph))), u0:max(u0 + 1, int(round(u + pw)))]
            if piece.size == 0:
                continue
            cx0, cx1 = (x0[j] - bx0) / cell, (x1[j] - bx0) / cell
            cy0, cy1 = (y0[j] - by0) / cell, (y1[j] - by0) / cell
            ix0, iy0 = int(np.floor(cx0 + 0.5)), int(np.floor(cy0 + 0.5))
            nx, ny = max(1, int(round(cx1 - cx0))), max(1, int(round(cy1 - cy0)))
            ix0, iy0 = min(ix0, w - nx), min(iy0, h - ny)
            fill = min(1.0, (cx1 - cx0) * (cy1 - cy0) / (nx * ny))
            small = cv2.resize(np.dstack([piece[..., :3] * piece[..., 3:], piece[..., 3]]), (nx, ny), interpolation=cv2.INTER_AREA).reshape(ny, nx, 4) * fill
            keep = 1.0 - small[..., 3:]
            col[iy0:iy0 + ny, ix0:ix0 + nx] = col[iy0:iy0 + ny, ix0:ix0 + nx] * keep + small[..., :3]
            cov[iy0:iy0 + ny, ix0:ix0 + nx] = cov[iy0:iy0 + ny, ix0:ix0 + nx] * keep + small[..., 3:]
        # 그림이 없는 곳은 가까운 색으로 채운다. 넓은 평균부터 깔고 좁은 평균을 얹는다.
        out = np.broadcast_to((col.sum((0, 1)) / max(1e-6, float(cov.sum()))).astype(np.float32), col.shape).copy()
        for wide in (SOFT * 6.0, SOFT * 2.5, SOFT):
            r = wide / CELL
            c_, k_ = cv2.GaussianBlur(col, (0, 0), r), cv2.GaussianBlur(cov, (0, 0), r).reshape(h, w, 1)
            t = np.clip(k_ / 0.35, 0.0, 1.0)
            out = out * (1.0 - t) + c_ / np.maximum(k_, 1e-5) * t
        # 칸의 가장자리를 조금 비워 이웃한 칸이 비쳐 들지 않게 한다
        mx, my = (w * cell) * MARGIN / (1 - 2 * MARGIN), (h * cell) * MARGIN / (1 - 2 * MARGIN)
        px, py = int(round(mx / cell)), int(round(my / cell))
        out = cv2.copyMakeBorder(out, py, py, px, px, cv2.BORDER_REPLICATE)
        strip[g * H:(g + 1) * H] = cv2.resize(out, (W, H), interpolation=cv2.INTER_AREA)
        bw, bh = (w + 2 * px) * cell, (h + 2 * py) * cell
        boxes.append([round(float(bx0 - px * cell), 2), round(float(by0 - py * cell), 2), round(float(bw), 2), round(float(bh), 2)])
    return strip, boxes, cut


def add(plan: dict, pages: dict[str, bytes]) -> None:
    """방의 자리표와 그림에 얹는다. 같은 방이면 늘 같은 것이 나온다."""
    pages.pop("calm", None)
    strip, boxes, cut = gather(plan, pages)
    b = io.BytesIO()
    Image.fromarray(np.clip(strip * 255.0 + 0.5, 0, 255).astype(np.uint8)).save(b, "WEBP", quality=88, method=6)
    pages["calm"] = b.getvalue()
    plan["calm"] = {"box": boxes, "cut": cut}
    soft = seams(plan, strip, boxes, cut)
    if any(soft):          # 섞을 데가 없는 방의 파일은 예전과 한 글자도 다르지 않다
        plan["calm"]["soft"] = soft


def main() -> int:
    a = sys.argv[1:]
    if len(a) == 3 and a[0] == "look":
        _plan, pages = roomfile.read("rooms/" + a[1])
        Path(a[2]).mkdir(parents=True, exist_ok=True)
        Image.open(io.BytesIO(pages["calm"])).resize((W * 4, H * 16)).save(Path(a[2]) / f"{a[1]}_calm.png")
        return 0
    if not a:
        print(__doc__)
        return 2
    names = [f.stem for f in sorted((roomfile.BAKED / "rooms").glob("*.room"))] if a == ["all"] else a
    for name in names:
        plan, pages = roomfile.read("rooms/" + name)
        size = roomfile.bundle(name, plan, pages)          # 묶을 때 add 가 불린다
        print(f"[calm] {name}: 그림 {len(pages['calm']) / 1024:.1f} KB, 나눈 깊이 {plan['calm']['cut']}, 파일 {size / 1e6:.2f} MB")
    return 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
