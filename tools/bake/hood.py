#!/usr/bin/env python3
"""최종 보스(버려진 옛 VEIL)의 두건과 거기서 뜯긴 천을 3D 로 지어 굽고 한 묶음으로 만든다.

    python tools/bake/hood.py shoot [--worn 0,1,2] [--rag 0,1,2,3,4,5] [--only lamp,eye,ring] [--res 1] [--spp 1]     날것은 BAKE_RAW/hood 에
    python tools/bake/hood.py view 그림.png [--worn 0,1,2] [--zoom 3] [--back 화면그림.png --at x,y]
    python tools/bake/hood.py rags 그림.png                    천 조각을 나란히 본다
    python tools/bake/hood.py pack
    python tools/bake/hood.py face [--shoot] [--res 1] [--spp 1]      대화의 얼굴(assets/portraits/old_veil.webp)

장면은 HoodScene.gd 다. 장마다 한 벌씩 셋이고, 벌마다 빛을 셋으로 나눠 굽는다.
  lamp  뒤 위에서 오는 흰 빛에 드러난 올. 투명도도 여기서 온다
  eye   타고 있는 눈이 올에 던지는 보라. 게임에서 눈이 밝은 만큼 더한다
  ring  얼굴 가장자리가 고리로 켜졌을 때 올에 닿는 보라
빛의 색은 하나씩이라 밝기만 담는다. 셋을 한 장에 나란히 놓으므로 압축해도 색이 번지지 않는다.
천 조각(rag)은 lamp 하나뿐이고 세 벌 아래 한 줄에 놓인다. 자리는 묶음의 plan 에 적는다.
게임에서는 scripts/gfx/actors/OldVeilRig.gd 가 그린다. 두건은 old_veil.gdshader, 천 조각은 old_veil_rag.gdshader 다. 속의 어둠과 두 눈은 셰이더가 그린다.
"""

from __future__ import annotations

import argparse
import io
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import acts  # noqa: E402
import bake  # noqa: E402
import roomfile  # noqa: E402
from acts import Raw  # noqa: E402
from title import EYE, EYE2, LAMP, SKY  # noqa: E402

UNIT = 10.0 / 3.0                # 장면의 몇이 게임의 1px 인가. 머리의 반지름(200)이 60px, 얼굴이 열린 자리의 반너비가 43px 이 된다. 맞는 원의 반지름은 34 다
TEXEL = 2.0                      # 게임의 1px 에 화소 몇을 담는가
BOX = [-300.0, -390.0, 600.0, 700.0]
RAG_TOP = -12.0
BUST = [-420.0, -550.0, 840.0, 1060.0]     # 대화의 얼굴이 담는 자리
BUST_TEXEL = 2.4
# 천 조각마다 [너비(HoodScene.gd 의 RAGS 와 같다), 양옆 여백, 담는 길이, 게임의 1px 에 담는 화소 수]
RAGS = [[766.0, 56.0, 1044.0, 1.3], [122.0, 16.0, 816.0, 1.6], [72.0, 12.0, 816.0, 1.6], [84.0, 12.0, 816.0, 1.6], [26.0, 12.0, 816.0, 1.6], [1300.0, 30.0, 160.0, 1.3]]
FLOOR = 5                        # 바닥에 퍼진 자락. 다른 조각과 달리 바닥(0)의 위를 담고, 조금 위에서 내려다본다
EYE_AT = (0.0, 150.0)            # HoodScene.gd 의 eye 와 같다
LOOK = {"exposure": 1.9, "lift": 0.0, "halo": 0.0}

MOST = 240_000                   # 묶음의 크기

SHOTS = [
    {"name": "lamp", "spp": 192, "see": ["hood"], "lights": LAMP | SKY},
    {"name": "eye", "spp": 160, "see": ["hood", "tips"], "lights": EYE},
    {"name": "ring", "spp": 160, "see": ["hood"], "lights": EYE2},
]


def cmd_shoot(a: argparse.Namespace) -> int:
    want = [int(v) for v in a.worn.split(",") if v]
    base = {"near": 1240.0, "far": 6000.0, "clean": [[0, 1], [1, 4], [2, 2], [3, 5]]}
    shots = [{**s, **base, "name": f"{s['name']}{w}", "eye": EYE_AT, "box": BOX, "scale": TEXEL / UNIT, "set": {"page": 19, "who": 0, "phase": -1, "worn": w}} for w in want for s in SHOTS]
    for r in (int(v) for v in a.rag.split(",") if v):
        wide, pad, long, texel = RAGS[r]
        half = wide * 0.5 + pad
        shots.append({**SHOTS[0], **base, "name": f"rag{r}", "eye": (0.0, -420.0 if r == FLOOR else 380.0), "box": [-half, -long + 24.0 if r == FLOOR else RAG_TOP, half * 2.0, long], "scale": texel / UNIT,
                      "set": {"page": 19, "who": 0, "phase": -1, "rag": r}})
    names = [s["name"] for s in shots]
    a.only = ",".join(n for n in names if any(n.startswith(o) for o in a.only.split(",") if o)) if a.only else ""
    return acts.shoot(acts.raw_dir("hood"), "res://tools/bake/HoodScene.gd", shots, a)


BUSTS = [
    {**SHOTS[0], "name": "bust_lamp"},
    {**SHOTS[1], "name": "bust_eye"},
    {**SHOTS[0], "name": "bust_rim"},
]


def cmd_face(a: argparse.Namespace) -> int:
    """대화의 얼굴 한 장. 게임의 두건과 같은 셰이더가 그리므로 놓는 차례가 같고, 고리의 자리에는 뒤에서 오는 빛이 온다"""
    if a.shoot:
        shots = [{**s, "near": 1240.0, "far": 6000.0, "clean": [[0, 1], [1, 4], [2, 2], [3, 5]], "eye": EYE_AT, "box": BUST, "scale": BUST_TEXEL / UNIT,
                  "set": {"page": 19, "who": 0, "phase": -1, "worn": 1, "bust": 1, "rim": int(s["name"] == "bust_rim")}} for s in BUSTS]
        a.only = ",".join(s["name"] for s in shots if s["name"].split("_")[1] in a.only.split(",")) if a.only else ""
        got = acts.shoot(acts.raw_dir("hood"), "res://tools/bake/HoodScene.gd", shots, a)
        if got != 0:
            return got
    lamp, al, _ = light("bust_lamp")
    h, wide = (v // 4 * 4 for v in lamp.shape)
    y = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]
    x = np.linspace(0.0, 1.0, wide, dtype=np.float32)[None, :]
    soft = lambda v, lo, hi: np.clip((v - lo) / (hi - lo), 0.0, 1.0) ** 2 * (3.0 - 2.0 * np.clip((v - lo) / (hi - lo), 0.0, 1.0))
    # 타래의 위와 천의 아래와 양옆은 어둠으로 스러진다. 잘린 자리가 보이지 않게 한다
    keep = soft(y, 0.01, 0.15) * (1.0 - soft(y, 0.70, 0.87)) * soft(np.minimum(x, 1.0 - x), 0.012, 0.055)
    half = []
    for n in ("eye", "rim"):
        v, a_, _ = light(f"bust_{n}")
        half.append(cv2.resize((v * a_)[:h, :wide] * keep, (wide // 2, h // 2), interpolation=cv2.INTER_AREA))
    side = np.concatenate(half, 0)
    al = al[:h, :wide] * keep
    grey = np.concatenate([lamp[:h, :wide] * al, side], 1)
    # 오른쪽 칸은 불투명하게 둔다. 엔진이 다시 압축할 때 투명한 데의 색을 버린다
    img = np.dstack([grey, grey, grey, np.concatenate([al, np.ones_like(side)], 1)])
    to = acts.ROOT / "assets/portraits/old_veil.webp"
    b = io.BytesIO()
    Image.fromarray((np.clip(img, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8)).save(b, "WEBP", quality=a.quality, alpha_quality=90, method=6, exact=True)
    to.write_bytes(b.getvalue())
    print(f"[hood] {to.name}: {img.shape[1]}x{h}, {len(b.getvalue())} B, box {[round(v / UNIT, 3) for v in BUST]}")
    return 0


def light(name: str) -> tuple[np.ndarray, np.ndarray, Raw]:
    """화면 밝기(0~1)와 투명도"""
    r = Raw("hood", name)
    grey = bake.tone(np.repeat((r.c @ bake.LUM)[..., None], 3, 2), LOOK)[..., 1]
    return grey, r.al[..., 0], r


def rows_of(worns: list[int]) -> list[np.ndarray]:
    """벌마다 한 줄이다. 줄의 왼쪽 3분의 2 가 lamp, 오른쪽 3분의 1 의 위가 eye, 아래가 ring(가로세로 절반). 모두 투명도를 곱한 밝기다"""
    rows = []
    for w in worns:
        lamp, al, _ = light(f"lamp{w}")
        h, wide = lamp.shape
        h, wide = h // 2 * 2, wide // 2 * 2
        half = []
        for n in ("eye", "ring"):
            v, a, _ = light(f"{n}{w}")
            half.append(cv2.resize((v * a)[:h, :wide], (wide // 2, h // 2), interpolation=cv2.INTER_AREA))
        grey = np.concatenate([(lamp * al)[:h, :wide], np.concatenate(half, 0)], 1)
        cover = np.concatenate([al[:h, :wide], np.zeros((h, wide // 2), np.float32)], 1)
        rows.append(np.dstack([grey, grey, grey, cover]))
    return rows


def box_px() -> list[float]:
    return [round(v / UNIT, 3) for v in BOX]


def cmd_pack(a: argparse.Namespace) -> int:
    rows = rows_of([0, 1, 2])
    wide = rows[0].shape[1]
    cells = [light(f"rag{r}")[:2] for r in range(len(RAGS))]
    deep = max(c[0].shape[0] for c in cells)
    low = cells[FLOOR][0].shape[0]
    line = np.zeros((deep + low, wide, 4), np.float32)
    top = sum(r.shape[0] for r in rows)
    tall = top + deep + low
    x, seats = 0, []
    for r, (lamp, al) in enumerate(cells):
        h, w = lamp.shape
        if r == FLOOR:
            x, top = 0, top + deep
        assert x + w <= wide, "천 조각이 한 줄에 다 들어가지 않는다"
        line[top - tall + deep + low:top - tall + deep + low + h, x:x + w] = np.dstack([lamp * al] * 3 + [al])
        # 그림에서의 자리(0~1)와, 게임에서의 반너비와 길이(px). 게임은 이 네모를 띠로 삼는다
        seats.append([round(v, 5) for v in (x / wide, top / tall, (x + w) / wide, (top + h) / tall, (RAGS[r][0] * 0.5 + RAGS[r][1]) / UNIT, RAGS[r][2] / UNIT)])
        x += w
    img = np.clip(np.concatenate(rows + [line], 0), 0.0, 1.0)
    plan = {"rows": 3, "tall": round(rows[0].shape[0] / tall, 6), "box": box_px(), "rags": seats}
    size = roomfile.bundle("old_veil", plan, {"a": webp(img, a.quality)}, "actors", mips=True)
    print(f"[hood] actors/old_veil: {img.shape[1]}x{img.shape[0]}, {size} B")
    return 0 if size <= MOST else 1


def cmd_rags(a: argparse.Namespace) -> int:
    out = []
    for r in range(len(RAGS)):
        lamp, al, _ = light(f"rag{r}")
        k = 1.6 / RAGS[r][3]
        lamp, al = (cv2.resize(v, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC) for v in (lamp * al, al))
        one = (lamp * 0.62 + 0.07 * (1.0 - al))[..., None] * np.array([0.885, 0.925, 0.96], np.float32)
        deep = round(1052.0 / UNIT * 1.6)
        out.append(np.pad(one[:deep], ((0, deep - min(deep, one.shape[0])), (0, 0), (0, 0)), constant_values=0.07))
    img = np.concatenate(out, 1)
    img = cv2.resize(img, None, fx=a.zoom, fy=a.zoom, interpolation=cv2.INTER_CUBIC)
    cv2.imwrite(a.to, (np.clip(img, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8))
    return 0


def webp(img: np.ndarray, quality: int) -> bytes:
    """투명도도 조금 눌러 담는다. 올의 가장자리는 어차피 게임에서 줄여 그리며 뭉개진다"""
    b = io.BytesIO()
    Image.fromarray((img * 255.0 + 0.5).astype(np.uint8)).save(b, "WEBP", quality=quality, alpha_quality=80, method=6, exact=True)
    return b.getvalue()


def cmd_view(a: argparse.Namespace) -> int:
    """셰이더가 하는 일을 어림해 한 줄로 늘어놓는다"""
    out = []
    for w in a.worn.split(","):
        lamp, al, r = light(f"lamp{w}")
        lamp = lamp * a.lamp
        bone = np.array([0.96, 0.925, 0.885], np.float32)
        violet = np.array([0.62, 0.30, 1.0], np.float32)
        x, y = r.grid()
        px, py = x / UNIT, y / UNIT
        void = np.clip((1.0 - np.hypot(px / 60.0, (py + 6.0) / 62.4)) * 40.0, 0.0, 1.0)[..., None]
        img = np.zeros(lamp.shape + (3,), np.float32) + np.array([0.012, 0.008, 0.020], np.float32) * void
        for cx, cy, ew, eh, live in ((-19.5, 2.0, 8.2, 15.5, 1.0), (20.0, 9.0, 7.4, 5.4, 0.34)):
            q = ((np.abs(px - cx) / ew) ** 2.35 + (np.abs(py - cy) / eh) ** 2.35) ** (1 / 2.35)
            body = np.clip((1.0 - q) * 6.0, 0.0, 1.0)[..., None]
            core = np.clip((1.0 - q) * 1.6, 0.0, 1.0)[..., None]
            glow = np.exp(-np.maximum(np.hypot(px - cx, (py - cy) * 0.7) - ew, 0.0) / 8.0)[..., None]
            img = img + live * (body * violet * 1.1 + core * np.array([0.3, 0.5, 0.0], np.float32) + glow * violet * 0.34) * void
        cover = np.maximum(void[..., 0], 0.0)
        s = al[..., None]
        img = img * (1.0 - s) + lamp[..., None] * bone * s
        cover = cover * (1.0 - al) + al
        if a.eye > 0.0:
            e = light(f"eye{w}")
            img = img + e[0][..., None] * violet * e[1][..., None] * a.eye
        if a.ring > 0.0:
            e = light(f"ring{w}")
            img = img + e[0][..., None] * violet * e[1][..., None] * a.ring
        size = (round(r.w / r.scale / UNIT * a.zoom), round(r.h / r.scale / UNIT * a.zoom))
        how = cv2.INTER_AREA if size[0] < r.w else cv2.INTER_CUBIC
        img = cv2.resize(np.clip(img, 0.0, 1.0), size, interpolation=how)
        cover = np.clip(cv2.resize(cover, size, interpolation=how), 0.0, 1.0)[..., None]
        back = np.zeros_like(img) + np.array([0.060, 0.070, 0.082], np.float32)
        if a.back:
            b = cv2.imread(a.back)[..., ::-1].astype(np.float32) / 255.0
            cx, cy = (float(v) for v in a.at.split(","))
            fx = np.array([[a.zoom, 0, size[0] * 0.5 - cx * a.zoom], [0, a.zoom, -BOX[1] / UNIT * a.zoom - cy * a.zoom]], np.float32)
            back = cv2.warpAffine(b, fx, size, borderMode=cv2.BORDER_REPLICATE)
        out.append(back if a.bare else back * (1.0 - cover) + img)
    cv2.imwrite(a.to, (np.clip(np.concatenate(out, 1), 0.0, 1.0)[..., ::-1] * 255.0 + 0.5).astype(np.uint8))
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    s = sp.add_parser("shoot")
    s.add_argument("--worn", default="0,1,2")
    s.add_argument("--rag", default="0,1,2,3,4,5")
    s.add_argument("--only", default="")
    s.add_argument("--res", type=float, default=1.0)
    s.add_argument("--spp", type=float, default=1.0)
    s.add_argument("--timeout", type=int, default=600)
    s.set_defaults(fn=cmd_shoot)
    q = sp.add_parser("pack")
    q.add_argument("--quality", type=int, default=84)
    q.set_defaults(fn=cmd_pack)
    f = sp.add_parser("face")
    f.add_argument("--shoot", action="store_true")
    f.add_argument("--only", default="")
    f.add_argument("--res", type=float, default=1.0)
    f.add_argument("--spp", type=float, default=1.0)
    f.add_argument("--timeout", type=int, default=600)
    f.add_argument("--quality", type=int, default=92)
    f.set_defaults(fn=cmd_face)
    g = sp.add_parser("rags")
    g.add_argument("to")
    g.add_argument("--zoom", type=float, default=1.6)
    g.set_defaults(fn=cmd_rags)
    v = sp.add_parser("view")
    v.add_argument("to")
    v.add_argument("--worn", default="0,1,2")
    v.add_argument("--zoom", type=float, default=3.0)
    v.add_argument("--eye", type=float, default=1.0)
    v.add_argument("--ring", type=float, default=0.0)
    v.add_argument("--lamp", type=float, default=1.0)
    v.add_argument("--bare", action="store_true")
    v.add_argument("--back", default="")
    v.add_argument("--at", default="640,360")
    v.set_defaults(fn=cmd_view)
    a = ap.parse_args()
    return a.fn(a)


if __name__ == "__main__":
    sys.exit(main())
