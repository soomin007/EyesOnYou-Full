"""정비 팔의 마디마다 앞면 그림의 윤곽을 뽑아 게임에 넘긴다.

    python tools/bake/devices.py --only "arm_*,ring*" --page crane      조각을 찍고 판으로 모은다
    python tools/bake/crane.py                                          윤곽을 다시 뽑는다. 조각의 모양을 바꾸었으면 꼭 돌린다

게임(scripts/gfx/actors/CraneArm.gd)은 이 윤곽을 앞뒤로 늘여 마디에 두께를 준다. 앞면 그림과 옆면이 같은 데서 나오므로 어긋나지 않는다.
윤곽은 화면에서 시계 방향으로 돌고, 단위는 게임의 px, 원점은 조각의 원점이다.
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
# 두께를 줄 마디와, 윤곽에서 지울 돌기의 반너비(px). 몸에 감긴 케이블은 앞면에만 있어야 한다. 그대로 두면 옆면에 골이 진다
SLABS = {"arm_cart": 0.0, "arm_yoke": 0.0, "arm_upper": 6.0, "arm_fork": 5.0, "arm_fore": 6.0, "arm_neck": 0.0, "arm_claw_l": 3.0, "arm_claw_r": 3.0, "arm_thumb": 0.0}
ROUGH = 0.55                      # 이만큼(px) 안에서는 점을 줄인다


def outline(name: str, box: dict, bump: float) -> list[float]:
    meta = json.loads((CACHE / f"{name}.json").read_text(encoding="utf-8"))
    raw = np.fromfile(CACHE / f"{name}.bin", dtype=np.float32).reshape(7, meta["h"], meta["w"], 4)
    cover = raw[4][..., 3] / np.maximum(raw[6][..., 3], 1.0)
    fine = 4                      # 반쯤 덮인 점의 가운데를 지나는 줄을 찾으려고 네 배로 키워서 본다
    big = cv2.resize(np.pad(cover, 2), None, fx=fine, fy=fine, interpolation=cv2.INTER_LINEAR)
    per = meta["scale"] * fine
    mask = (big > 0.5).astype(np.uint8)
    if bump > 0.0:
        r = round(bump * per)
        mask = cv2.morphologyEx(np.pad(mask, r), cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (r * 2 + 1, r * 2 + 1)))[r:-r, r:-r]
    lines, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    line = max(lines, key=cv2.contourArea)
    line = cv2.approxPolyDP(line, ROUGH * per, True)[:, 0, :].astype(np.float64)
    pts = (line + 0.5) / per - 2.0 / meta["scale"] + np.array([box["x"], box["y"]])
    x, y = pts[:, 0], pts[:, 1]
    if np.sum(x * np.roll(y, -1) - np.roll(x, -1) * y) < 0.0:      # y 가 아래로 가는 좌표에서 시계 방향이면 넓이가 양수다
        pts = pts[::-1]
    return [round(float(v), 2) for v in pts.reshape(-1)]


def main() -> int:
    boxes = {r["name"]: r for r in json.loads((CACHE / "sheet.json").read_text(encoding="utf-8"))}
    out = ["class_name CraneShapes", "", "# 정비 팔의 마디마다 앞면 그림의 윤곽. tools/bake/crane.py 가 적으므로 손으로 고치지 않는다.",
           "# 화면에서 시계 방향으로 도는 점들의 x 와 y 이고, 원점은 조각의 원점이다", "", "const LINES: Dictionary = {"]
    for name, bump in SLABS.items():
        got = outline(name, boxes[name], bump)
        out.append(f'\t"{name}": [' + ", ".join(f"{v:g}" if v != int(v) else f"{v:.1f}" for v in got) + "],")
        print(f"[crane] {name}: 점 {len(got) // 2}")
    TO.write_text("\n".join(out + ["}", ""]), encoding="utf-8", newline="\n")
    return 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
