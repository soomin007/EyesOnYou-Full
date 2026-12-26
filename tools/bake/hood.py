#!/usr/bin/env python3
"""버려진 옛 VEIL 의 작은 두건(대화의 얼굴)을 3D 로 지어 굽고 한 묶음으로 만든다. 최종 보스의 몸은 shroud.py 가 굽는다.

    python tools/bake/hood.py skin [--only cloth,brim] [--res 1] [--spp 1]     날것은 BAKE_RAW/hood 에
    python tools/bake/hood.py face                                            assets/title/old_veil.room

장면은 HoodScene.gd 다. 고개를 돌리는 두건이라 앞에서 찍지 않고, 겉면을 펼쳐 구워(SkinBake.gd) 형태와 함께 담고, 게임이 삼각형으로 세워 돌린다.
빛의 색은 하나씩이라 밝기만 담는다. 게임에서는 scripts/gfx/OldVeil.gd 가 old_veil.gdshader 로 그리고, 두 눈은 셰이더가 그린다.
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
from title import EYE, LAMP, SKY  # noqa: E402

UNIT = 10.0 / 3.0                # 장면의 몇이 게임의 1px 인가. 머리의 반지름(200)이 60px, 얼굴이 열린 자리의 반너비가 43px 이 된다. 맞는 원의 반지름은 34 다
LOOK = {"exposure": 1.9, "lift": 0.0, "halo": 0.0}

FACE_MOST = 130_000              # 대화의 얼굴은 처음에 받는 파일에 든다

# ── 고개를 돌리는 두건 ────────────────────────────────────
# 그림을 찍지 않고 겉면을 펼쳐 굽는다. 게임은 같은 겉면을 삼각형으로 갖고 있다가 돌리므로 천과 얼굴의 단과 속의 어둠과 눈이 한 물건으로 돈다.
# 고개를 이만큼(도) 돌렸을 때의 빛을 저마다 굽고, 게임은 고개의 각에 맞춰 이웃한 둘을 섞는다
SPINS = (-40, 0, 40)
SKIN_SPP = 1200                  # 카메라로 찍은 그림이 아니라 잡음을 걷는 셰이더를 쓸 수 없다. 그만큼 많이 쏜다
PUT = {"page": 19, "who": 0, "phase": -1}
# 벌마다: 장면에 줄 값, 겉면마다 화소의 수, 얼굴 앞으로 흘러내린 올의 수(HoodScene.gd 의 FALLEN), 천장으로 오르는 타래의 수(HUNG)
_BUST = {"cloth": (760, 470), "brim": (680, 80), "wall": (340, 48), "fall": (150, 12), "hung": (176, 40)}
SUITS = {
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
    add("ring", {"spin": 0, "rim": 1}, spp=SKIN_SPP // 2, lights=LAMP | SKY)      # 눈이 꺼진 두건은 뒤에서 오는 빛에 윤곽만 보인다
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
    오른쪽 칸은 가로세로 절반이고, R 은 타는 눈이 던지는 빛, G 는 뒤에서 오는 빛이다"""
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


def cmd_face(a: argparse.Namespace) -> int:
    """구운 겉면을 묶는다. 늘 쓰이는 것이라 pck 에 든다"""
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


def webp(img: np.ndarray, quality: int) -> bytes:
    """투명도도 조금 눌러 담는다. 올의 가장자리는 어차피 게임에서 줄여 그리며 뭉개진다"""
    b = io.BytesIO()
    Image.fromarray((img * 255.0 + 0.5).astype(np.uint8)).save(b, "WEBP", quality=quality, alpha_quality=80, method=6, exact=True)
    return b.getvalue()


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    n = sp.add_parser("skin")
    n.add_argument("--suit", default="face")
    n.add_argument("--only", default="")
    n.add_argument("--res", type=float, default=1.0)
    n.add_argument("--spp", type=float, default=1.0)
    n.add_argument("--timeout", type=int, default=900)
    n.set_defaults(fn=cmd_skin)
    f = sp.add_parser("face")
    f.add_argument("--quality", type=int, default=80)
    f.set_defaults(fn=cmd_face)
    a = ap.parse_args()
    return a.fn(a)


if __name__ == "__main__":
    sys.exit(main())
