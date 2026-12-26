"""정비 팔의 마디에 두께를 줄 윤곽을 셈해 게임에 넘긴다.

    python tools/bake/devices.py --only "arm_*,ring*" --page crane      조각을 찍고 판으로 모은다
    python tools/bake/crane.py                                          윤곽을 다시 적는다. 마디의 모양을 바꾸었으면 꼭 돌린다

게임(scripts/gfx/actors/CraneArm.gd)은 이 윤곽을 앞뒤로 늘여 마디에 두께를 준다. 윤곽은 여기 적은 도형을 합친 것이고, 크기는 Crane.gd 가 짓는 몸과 같다.
처음에는 구운 그림의 가장자리를 따라 땄는데, 몸에 감긴 케이블까지 뒤로 늘어나서 널빤지를 층층이 쌓은 것처럼 보였다.
찍어 둔 조각이 있으면 도형이 그림 밖으로 나가지 않는지 함께 잰다.
단위는 게임의 px 이고 원점은 조각의 원점이다.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

import cv2
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
CACHE = ROOT / "build" / "bake" / "devices"
TO = ROOT / "scripts" / "gfx" / "actors" / "CraneShapes.gd"
UPPER, FORE = 128.0, 150.0
FINE = 24                         # 도형을 합칠 때 px 하나를 나누는 수
ROUGH = 0.14                      # 이만큼(px) 안에서는 점을 줄인다
TUCK = 0.35                       # 옆면이 앞면 그림의 밑으로 이만큼 들어간다. 둘 사이로 뒤가 비치지 않는다


def box(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def slat(ax, ay, bx, by, w0, w1=None):
    """두 점을 잇는 판. w0 과 w1 은 두 끝의 반너비다. Kit 의 bar 처럼 끝이 네모나다"""
    a, b = np.array([ax, ay]), np.array([bx, by])
    d = (b - a) / np.linalg.norm(b - a)
    n = np.array([-d[1], d[0]])
    w1 = w0 if w1 is None else w1
    return [tuple(a + n * w0), tuple(b + n * w1), tuple(b - n * w1), tuple(a - n * w0)]


# 셋을 적으면 원(x, y, 반지름), 넷 이상이면 다각형이다. Crane.gd 의 같은 이름의 함수가 짓는 몸이다
CLAW = [(41.0, -46.0, 12.6), slat(42.0, -46.0, 45.0, -22.0, 10.0), (44.6, -23.0, 10.2), box(33.0, -24.0, 54.8, -5.0), slat(38.0, -10.6, 23.0, -8.6, 7.4),
        box(18.4, -6.8, 53.6, 0.0), slat(27.0, -4.4, 13.6, -5.6, 4.4)]
FLAT = {                          # 되풀이되는 띠를 두르는 얇은 판
    "arm_cart": [box(-66, -20, -30, 8), box(30, -20, 66, 8), box(-70, -8, -64, 4), box(64, -8, 70, 4), box(-60, 4, 60, 26), box(-62, 22, 62, 28)],
    "arm_yoke": [(0.0, 0.0, 29.0), box(-19, -44, 19, 0), box(-21, -47, 21, -37)],
    "arm_fork": [(0.0, 0.0, 25.0), box(-15, -46, 15, 0), box(-16.4, -50, 16.4, -41)],
    "arm_neck": [box(-14, -92, 14, -70), box(-18, -72.2, 18, -68.6), box(-23, -69.4, 23, -63.8)],
    "arm_thumb": [box(-15, -8.4, 15, 8.4), box(-13, 2, 13, 30), box(-10.4, 26, 10.4, 38), box(-9.4, 32, 9.4, 42)],
}
LIMB = {                          # 펼쳐 찍은 옆면을 두르는 마디. 길이를 함께 적으면 좌우가 같은 마디라 오른쪽 반만 적는다
    "arm_upper": ([(0.0, 0.0, 28.0), slat(0.0, 14.0, 0.0, UPPER - 8.0, 23.0, 18.0), (0.0, UPPER, 24.0)], UPPER),
    "arm_fore": ([(0.0, 0.0, 22.0), slat(0.0, 12.0, 0.0, FORE - 8.0, 20.0, 14.0), box(-20, 58, 20, 96), box(-21.4, 56, 21.4, 61), box(-21, 93, 21, 98), (0.0, FORE, 17.0)], FORE),
    "arm_claw_r": (CLAW, 0.0),
}


def union(shapes: list, half: bool) -> np.ndarray:
    """도형을 합친 윤곽. 화면에서 시계 방향으로 돈다. half 면 x 가 0 보다 큰 쪽만 남긴다"""
    off = 80.0
    mask = np.zeros((round(280 * FINE), round(160 * FINE)), np.uint8)
    at = lambda p: [round((p[0] + off) * FINE), round((p[1] + off + 20.0) * FINE)]
    for s in shapes:
        if len(s) == 3:
            cv2.circle(mask, at(s), round(s[2] * FINE), 1, -1)
        else:
            cv2.fillPoly(mask, [np.array([at(p) for p in s], np.int32)], 1)
    r = round(TUCK * FINE)
    mask = cv2.erode(mask, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (r * 2 + 1, r * 2 + 1)))
    if half:
        mask[:, :round(off * FINE)] = 0
    lines, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    line = cv2.approxPolyDP(max(lines, key=cv2.contourArea), ROUGH * FINE, True)[:, 0, :].astype(np.float64)
    pts = line / FINE - np.array([off, off + 20.0])
    x, y = pts[:, 0], pts[:, 1]
    if np.sum(x * np.roll(y, -1) - np.roll(x, -1) * y) < 0.0:      # y 가 아래로 가는 좌표에서 시계 방향이면 넓이가 양수다
        pts = pts[::-1]
    return pts


def unrolled(shapes: list, long: float) -> np.ndarray:
    """점마다 x, y, 그리고 펼친 그림에서의 자리. long 이 있으면 관절에서 관절까지는 y 가 곧 그 자리이고, 양 끝의 둥근 데는 거기서부터 잰 길이다"""
    pts = union(shapes, long > 0.0)
    if long > 0.0:
        on = np.nonzero(pts[:, 0] < 0.03)[0]
        top, foot = on[np.argmin(pts[on, 1])], on[np.argmax(pts[on, 1])]
        pts = np.roll(pts, -top, axis=0)[:(foot - top) % len(pts) + 1]
    else:
        pts = np.roll(pts, -int(np.argmin(pts[:, 1])), axis=0)
        pts = np.vstack([pts, pts[:1]])
    run = np.concatenate([[0.0], np.cumsum(np.hypot(*np.diff(pts, axis=0).T))])
    if long > 0.0:
        y = pts[:, 1]
        a, b = (float(np.interp(v, y[np.r_[True, np.diff(y) > 0]], run[np.r_[True, np.diff(y) > 0]])) for v in (0.0, long))
        run = np.where(y < 0.0, run - a, np.where(y > long, long + run - b, y))
    return np.column_stack([pts, run])


def beyond(name: str, shapes: list) -> float:
    """도형이 구운 그림의 밖으로 나간 넓이의 몫. 찍어 둔 조각이 없으면 -1 이다"""
    if not (CACHE / f"{name}.bin").exists():
        return -1.0
    row = {r["name"]: r for r in json.loads((CACHE / "sheet.json").read_text(encoding="utf-8"))}[name]
    meta = json.loads((CACHE / f"{name}.json").read_text(encoding="utf-8"))
    raw = np.fromfile(CACHE / f"{name}.bin", dtype=np.float32).reshape(7, meta["h"], meta["w"], 4)
    cover = raw[4][..., 3] / np.maximum(raw[6][..., 3], 1.0)
    mask = np.zeros((meta["h"], meta["w"]), np.uint8)
    pts = (union(shapes, False) - np.array([row["x"], row["y"]])) * meta["scale"]
    cv2.fillPoly(mask, [np.round(pts).astype(np.int32)], 1)
    return float(((mask > 0) & (cover < 0.4)).sum()) / max(float(mask.sum()), 1.0)


def main() -> int:
    num = lambda v: f"{v:g}" if v != int(v) else f"{v:.1f}"
    out = ["class_name CraneShapes", "", "# 정비 팔의 마디마다 두께를 줄 윤곽. tools/bake/crane.py 가 적으므로 손으로 고치지 않는다.",
           "# 화면에서 시계 방향으로 돌고, 원점은 조각의 원점이다", "", "# 되풀이되는 띠를 두르는 얇은 판. 점마다 x 와 y", "const LINES: Dictionary = {"]
    bad = 0
    for name, shapes in FLAT.items():
        pts = union(shapes, False)
        out.append(f'\t"{name}": [' + ", ".join(num(round(float(v), 2)) for v in pts.reshape(-1)) + "],")
        off = beyond(name, shapes)
        bad += off > 0.02
        print(f"[crane] {name}: 점 {len(pts)}" + ("" if off < 0 else f", 그림 밖으로 나간 넓이 {off * 100:.1f}%"))
    out += ["}", "", "# 펼쳐 찍은 옆면을 두르는 마디. 점마다 x, y, 펼친 그림에서의 자리. 위팔과 아래팔은 오른쪽 반만 있다", "const SIDES: Dictionary = {"]
    for name, (shapes, long) in LIMB.items():
        got = unrolled(shapes, long)
        out.append(f'\t"{name}": [' + ", ".join(num(round(float(v), 2)) for v in got.reshape(-1)) + "],")
        off = beyond(name, shapes)
        bad += off > 0.02
        print(f"[crane] {name}: 점 {len(got)}, 펼친 자리 {got[0, 2]:.1f} ~ {got[-1, 2]:.1f}" + ("" if off < 0 else f", 그림 밖으로 나간 넓이 {off * 100:.1f}%"))
    TO.write_text("\n".join(out + ["}", ""]), encoding="utf-8", newline="\n")
    if bad:
        print("[crane] 도형이 그림보다 크다. Crane.gd 의 크기와 맞춘다")
    return 1 if bad else 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
