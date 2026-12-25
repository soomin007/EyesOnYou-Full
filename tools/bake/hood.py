#!/usr/bin/env python3
"""최종 보스(버려진 옛 VEIL)의 두건과 거기서 뜯긴 천을 3D 로 지어 굽고 한 묶음으로 만든다.

    python tools/bake/hood.py skin [--suit skin0,skin1,skin2,face] [--only cloth,brim] [--res 1] [--spp 1]     날것은 BAKE_RAW/hood 에
    python tools/bake/hood.py shoot [--worn 0,1,2] [--rag 0,1,2,3,4,5] [--only lamp,eye,ring] [--res 1] [--spp 1]
    python tools/bake/hood.py pack [--keep]                    assets/baked/actors/old_veil.room. --keep 이면 천은 두고 머리만 바꾼다
    python tools/bake/hood.py face                             대화의 얼굴(assets/title/old_veil.room)
    python tools/bake/hood.py view 그림.png [--worn 0,1,2] [--zoom 3] [--back 화면그림.png --at x,y]
    python tools/bake/hood.py rags 그림.png                    천 조각을 나란히 본다

장면은 HoodScene.gd 다. 굽는 것이 두 갈래다.
skin 은 고개를 돌리는 두건이다. 겉면을 펼쳐 구워(SkinBake.gd) 형태와 함께 담고, 게임이 삼각형으로 세워 돌린다. 장마다 한 벌씩 셋과 대화의 얼굴(face)이다.
shoot 는 방에 걸린 꺼진 두건(앞에서 찍은 그림 세 장)과 천 조각이다. 두건은 벌마다 빛을 셋으로 나눠 굽는다.
  lamp  뒤 위에서 오는 흰 빛에 드러난 올. 투명도도 여기서 온다
  eye   타고 있는 눈이 올에 던지는 보라. 게임에서 눈이 밝은 만큼 더한다
  ring  얼굴 가장자리가 고리로 켜졌을 때 올에 닿는 보라
빛의 색은 하나씩이라 밝기만 담는다.
천 조각(rag)은 lamp 하나뿐이고 세 벌 아래 한 줄에 놓인다. 자리는 묶음의 plan 에 적는다.
게임에서는 scripts/gfx/OldVeil.gd 가 그린다. 두건은 old_veil.gdshader, 천 조각과 꺼진 두건은 old_veil_rag.gdshader 다. 두 눈은 셰이더가 그린다.
"""

from __future__ import annotations

import argparse
import base64
import io
import json
import sys
import zlib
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

MOST = 340_000                   # 묶음의 크기
FACE_MOST = 130_000              # 대화의 얼굴은 처음에 받는 파일에 든다

SHOTS = [
    {"name": "lamp", "spp": 192, "see": ["hood"], "lights": LAMP | SKY},
    {"name": "eye", "spp": 160, "see": ["hood", "tips"], "lights": EYE},
    {"name": "ring", "spp": 160, "see": ["hood"], "lights": EYE2},
]


# ── 고개를 돌리는 두건 ────────────────────────────────────
# 그림을 찍지 않고 겉면을 펼쳐 굽는다. 게임은 같은 겉면을 삼각형으로 갖고 있다가 돌리므로 천과 얼굴의 단과 속의 어둠과 눈이 한 물건으로 돈다.
# 고개를 이만큼(도) 돌렸을 때의 빛을 저마다 굽고, 게임은 고개의 각에 맞춰 이웃한 둘을 섞는다
SPINS = (-40, 0, 40)
SKIN_SPP = 1200                  # 카메라로 찍은 그림이 아니라 잡음을 걷는 셰이더를 쓸 수 없다. 그만큼 많이 쏜다
PUT = {"page": 19, "who": 0, "phase": -1}
# 벌마다: 장면에 줄 값, 겉면마다 화소의 수, 얼굴 앞으로 흘러내린 올의 수(HoodScene.gd 의 FALLEN), 천장으로 오르는 타래의 수(HUNG)
_GAME = {"cloth": (640, 420), "brim": (600, 64), "wall": (300, 48), "fall": (112, 10)}
_BUST = {"cloth": (760, 470), "brim": (680, 80), "wall": (340, 48), "fall": (150, 12), "hung": (176, 40)}
SUITS = {
    "skin0": ({"worn": 0}, _GAME, 4, 0),
    "skin1": ({"worn": 1}, _GAME, 6, 0),
    "skin2": ({"worn": 2}, _GAME, 8, 0),
    "face": ({"worn": 1, "bust": 1}, _BUST, 13, 9),
}


def suit_parts(name: str) -> list[tuple[str, tuple[int, int]]]:
    """벌 하나를 이루는 겉면의 이름과 화소의 수"""
    _, size, falls, hung = SUITS[name]
    return [(n, size[n]) for n in ("cloth", "brim", "wall")] + [(f"fall{i}", size["fall"]) for i in range(falls)] + [(f"hung{i}", size["hung"]) for i in range(hung)]


def suit_shots(name: str) -> list[dict]:
    """벌 하나의 겉면을 모두 굽는 목록. 장면에 줄 값이 같은 것끼리 모아야 장면을 덜 짓는다"""
    put = {**PUT, **SUITS[name][0], "skin": 1}
    out = [{"name": f"{name}_form", "form": 1, "set": {**put, "spin": 0}}]

    def add(tag: str, more: dict, **how) -> None:
        out.extend({"name": f"{name}_{n}_{tag}", "skin": n, "w": w, "h": h, "set": {**put, **more}, **how} for n, (w, h) in suit_parts(name))

    add("0", {"spin": 0}, spp=SKIN_SPP, lights=LAMP | SKY)
    add("eye", {"spin": 0}, spp=SKIN_SPP // 2, lights=EYE, **{"with": ["tips"]})
    if name == "face":           # 눈이 꺼진 두건은 뒤에서 오는 빛에 윤곽만 보인다
        add("ring", {"spin": 0, "rim": 1}, spp=SKIN_SPP // 2, lights=LAMP | SKY)
    else:
        add("ring", {"spin": 0}, spp=SKIN_SPP // 2, lights=EYE2)
    for s in SPINS:
        if s != 0:
            add(str(s), {"spin": s}, spp=SKIN_SPP, lights=LAMP | SKY)
    return out


def cmd_skin(a: argparse.Namespace) -> int:
    shots = [s for n in a.suit.split(",") for s in suit_shots(n)]
    a.only = ",".join(s["name"] for s in shots if any(o in s["name"] for o in a.only.split(",") if o)) if a.only else ""
    return acts.shoot(acts.raw_dir("hood"), "res://tools/bake/HoodScene.gd", shots, a, acts.SKIN_ARGS)


def seats(name: str) -> tuple[dict, int, int]:
    """겉면을 놓을 자리. 이름 → [x, y, 너비, 높이]. 둘레에 두 화소씩 비워 줄여 그릴 때 옆의 것이 스며들지 않게 한다"""
    parts = suit_parts(name)
    wide = parts[0][1][0] + 4
    at, x, y, line = {}, 0, 0, 0
    for n, (w, h) in parts:
        if x + w + 4 > wide:
            x, y, line = 0, y + line, 0
        at[n] = [x + 2, y + 2, w, h]
        x += w + 4
        line = max(line, h + 4)
    return at, wide, (y + line + 3) // 4 * 4


def suit_form(name: str) -> dict:
    return json.loads((acts.raw_dir("hood") / f"{name}_form.json").read_text(encoding="utf-8"))


def suit_sheet(name: str, form: dict) -> np.ndarray:
    """벌 하나의 그림. 왼쪽 칸의 RGB 는 고개를 왼쪽, 앞, 오른쪽으로 돌렸을 때의 밝기이고 알파는 덮은 정도다.
    오른쪽 칸은 가로세로 절반이고, R 은 타는 눈이 던지는 빛, G 는 고리의 빛(대화의 얼굴에서는 뒤에서 오는 빛)이다"""
    at, wide, tall = seats(name)
    left = np.zeros((tall, wide, 4), np.float32)
    right = np.zeros((tall, wide, 3), np.float32)
    for n, (x, y, w, h) in at.items():
        big = lambda v: v if v.shape[:2] == (h, w) else cv2.resize(v, (w, h), interpolation=cv2.INTER_LINEAR)      # 거칠게 구워 볼 때
        got = {t: light(f"{name}_{n}_{t}") for t in ("-40", "0", "40", "eye", "ring")}
        al = big(got["0"][1])
        lamp = np.dstack([big(got[t][0] * got[t][1]) for t in ("-40", "0", "40")])
        side_ = np.dstack([big(got[t][0] * got[t][1]) for t in ("eye", "ring")] + [np.zeros((h, w), np.float32)])
        if n == "wall":
            # 속으로 들어갈수록 어둠에 잠긴다
            deep = ((np.arange(h, dtype=np.float32) + 0.5) / h)[:, None, None]
            lamp, side_ = lamp * 0.55 * (1.0 - deep) ** 1.5, side_ * (1.0 - deep)
            al = np.ones_like(al)
        if n.startswith("hung"):
            # 타래의 밑동은 두건 속에 있다. 뜯긴 구멍으로 보일 때 환하면 천 위에 떠 있는 것처럼 보인다
            root = np.clip(((np.arange(w, dtype=np.float32) + 0.5) / w - 0.05) / 0.13, 0.0, 1.0)[None, :, None]
            lamp, side_ = lamp * root, side_ * root
        if n == "brim":
            # 띠의 양 끝은 천과 속의 어둠으로 스며든다. 그대로 끊으면 톱니가 보인다
            v = (np.arange(h, dtype=np.float32) + 0.5) / h
            ends = np.clip(np.minimum(v, 1.0 - v) / 0.07, 0.0, 1.0)[:, None]
            lamp, side_, al = lamp * ends[..., None], side_ * ends[..., None], al * ends
        # 가로나 세로로 끝이 이어지는 겉면은 없는 셈 치고 끝 화소를 늘인다
        lap = lambda v: np.pad(v, ((2, 2), (2, 2), (0, 0)), mode="edge")
        left[y - 2:y + h + 2, x - 2:x + w + 2] = lap(np.dstack([lamp, al]))
        right[y - 2:y + h + 2, x - 2:x + w + 2] = lap(side_)
    right = cv2.resize(right, (wide // 2, tall // 2), interpolation=cv2.INTER_AREA)
    right = np.dstack([right, np.ones(right.shape[:2], np.float32)])
    return np.concatenate([left, np.concatenate([right, np.zeros((tall - tall // 2, wide // 2, 4), np.float32)], 0)], 1)


def packed(planes: list[np.ndarray]) -> str:
    """정수의 줄들을 이웃과의 차이로 바꿔 누른다. 게임에서는 OldVeil.gd 가 푼다"""
    out = b""
    for v in planes:
        d = np.diff(v.astype(np.int64), prepend=0) % 65536
        out += (d % 256).astype(np.uint8).tobytes() + (d // 256).astype(np.uint8).tobytes()
    return base64.b64encode(zlib.compress(out, 9)).decode("ascii")


def suit_mesh(form: dict) -> dict:
    """게임이 세울 형태. 자리만 32분의 1px 로 담고, 바깥을 보는 쪽은 게임이 이웃한 점에서 셈한다"""
    points = [np.array(form[what]["p"], np.float64) for what in ("cloth", "brim", "wall")]
    lines = []
    for row in form["fall"] + form["hung"]:
        points.append(np.array(row[0], np.float64))
        lines.append([round(v / UNIT * 1.25, 2) for v in row[1]])
    points.append(np.array(form["rim"], np.float64))
    every = np.concatenate([p.reshape(-1, 3) for p in points]) / UNIT
    rim = points[-1].reshape(-1, 3) / UNIT
    return {"n": len(every), "grids": [[int(form[w]["nu"]), int(form[w]["nv"])] for w in ("cloth", "brim", "wall")], "falls": len(form["fall"]), "wide": lines, "rim": len(rim),
            "axis": [round(float(v), 2) for v in rim.mean(0)], "form": packed([np.round(every[:, i] * 32.0) for i in range(3)])}


def suits(names: list[str], quality: int) -> tuple[bytes, list[dict]]:
    """벌들을 위아래로 쌓은 그림과, 벌마다의 자리표"""
    forms = {n: suit_form(n) for n in names}
    sheets = [suit_sheet(n, forms[n]) for n in names]
    img = np.clip(np.concatenate(sheets, 0), 0.0, 1.0)
    tall, wide = img.shape[:2]
    out, top = [], 0
    for n, s in zip(names, sheets):
        at, w, h = seats(n)
        cell = {k: [round(v, 6) for v in (x / wide, (top + y) / tall, (x + cw) / wide, (top + y + ch) / tall)] for k, (x, y, cw, ch) in at.items()}
        out.append({"cells": cell, "dim": [round(w / wide, 6), round(top * 0.5 / tall, 6)], **suit_mesh(forms[n])})
        top += s.shape[0]
    return webp(img, quality), out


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


def cmd_face(a: argparse.Namespace) -> int:
    """대화의 얼굴. 게임의 두건과 같은 셰이더가 그리지만 두 배로 커 보이므로 따로 짓고, 고리의 자리에는 뒤에서 오는 빛이 온다. 늘 쓰이는 것이라 pck 에 든다"""
    img, plan = suits(["face"], a.quality)
    body = roomfile.wrap({"skins": plan}, {"b": img}, True)
    to = acts.ROOT / "assets/title/old_veil.room"
    to.write_bytes(body)
    print(f"[hood] {to.name}: 그림 {len(img)} B, 모두 {len(body)} B")
    return 0 if len(body) <= FACE_MOST else 1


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


def flat_page(quality: int) -> tuple[bytes, dict]:
    """앞에서 본 두건 세 벌과 늘어진 천을 담은 그림. 방에 걸린 꺼진 두건과 천이 쓴다"""
    rows = rows_of([0, 1, 2])
    wide = rows[0].shape[1]
    cells = [light(f"rag{r}")[:2] for r in range(len(RAGS))]
    deep = max(c[0].shape[0] for c in cells)
    low = cells[FLOOR][0].shape[0]
    line = np.zeros((deep + low, wide, 4), np.float32)
    top = sum(r.shape[0] for r in rows)
    tall = top + deep + low
    x, row = 0, []
    for r, (lamp, al) in enumerate(cells):
        h, w = lamp.shape
        if r == FLOOR:
            x, top = 0, top + deep
        assert x + w <= wide, "천 조각이 한 줄에 다 들어가지 않는다"
        line[top - tall + deep + low:top - tall + deep + low + h, x:x + w] = np.dstack([lamp * al] * 3 + [al])
        # 그림에서의 자리(0~1)와, 게임에서의 반너비와 길이(px). 게임은 이 네모를 띠로 삼는다
        row.append([round(v, 5) for v in (x / wide, top / tall, (x + w) / wide, (top + h) / tall, (RAGS[r][0] * 0.5 + RAGS[r][1]) / UNIT, RAGS[r][2] / UNIT)])
        x += w
    img = np.clip(np.concatenate(rows + [line], 0), 0.0, 1.0)
    print(f"[hood] 천의 그림 {img.shape[1]}x{img.shape[0]}")
    return webp(img, quality), {"rows": 3, "tall": round(rows[0].shape[0] / tall, 6), "box": box_px(), "rags": row}


def cmd_pack(a: argparse.Namespace) -> int:
    if a.keep:                   # 천은 그대로 두고 머리만 바꾼다
        plan, pages = roomfile.read("actors/old_veil")
        cloth = pages["a"]
    else:
        cloth, plan = flat_page(a.quality)
    hood, plan["skins"] = suits(["skin0", "skin1", "skin2"], a.quality)
    size = roomfile.bundle("old_veil", plan, {"a": cloth, "b": hood}, "actors", mips=True)
    print(f"[hood] actors/old_veil: 천 {len(cloth)} B, 머리 {len(hood)} B, 모두 {size} B")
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
    n = sp.add_parser("skin")
    n.add_argument("--suit", default="skin0,skin1,skin2,face")
    n.add_argument("--only", default="")
    n.add_argument("--res", type=float, default=1.0)
    n.add_argument("--spp", type=float, default=1.0)
    n.add_argument("--timeout", type=int, default=900)
    n.set_defaults(fn=cmd_skin)
    q = sp.add_parser("pack")
    q.add_argument("--quality", type=int, default=84)
    q.add_argument("--keep", action="store_true")
    q.set_defaults(fn=cmd_pack)
    f = sp.add_parser("face")
    f.add_argument("--quality", type=int, default=80)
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
