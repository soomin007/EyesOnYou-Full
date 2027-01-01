#!/usr/bin/env python3
"""최종 보스의 두건 둘을 3D 로 지어 굽고 한 묶음씩 만든다. 큰 두건(shroud)과, 그것이 흘러내린 뒤에 남는 작은 두건(bare)이다.

    python tools/bake/shroud.py form                                    형태만 짓는다. 조각마다의 크기가 여기서 나온다
    python tools/bake/shroud.py skin [--only p0,r1] [--tags 0,eye] [--res 1] [--spp 1]     날것은 BAKE_RAW/shroud 에
    python tools/bake/shroud.py pack                                    assets/title/shroud.room (작은 두건은 assets/baked/actors/bare.room)
    python tools/bake/shroud.py view 그림.png                           겉면을 펼친 그림을 모아 본다
    python tools/bake/shroud.py look 그림.png [--spins 0,-34]           다 입은 모습을 앞에서 한 번에 찍어 본다. 형태와 빛을 고를 때 쓴다
    모두 앞에 --suit bare 를 붙이면 작은 두건의 것이 된다

큰 두건은 대화 창에 나오는 옛 VEIL 의 얼굴(scripts/ui/OldVeilFace.gd)도 쓰므로, 처음에 받는 파일(pck)에 든다.

장면은 ShroudScene.gd 와 BareScene.gd 다. 그림을 찍지 않고 겉면을 펼쳐 굽는다. 게임은 같은 겉면을 삼각형으로 갖고 있다가 돌리므로(scripts/gfx/Shroud.gd)
천과 얼굴의 단과 속의 어둠이 한 물건으로 돈다. 큰 두건은 폭마다 겉면을 따로 구우므로, 보스전(scripts/gfx/actors/BigHood.gd)에서 폭이 따로따로 벌어지고 흘러내린다.
이름이 i 로 시작하는 겉면은 그 폭의 속이다. 벌어진 틈으로 보이는 먼 쪽의 천이라 절반의 크기로 굽는다.
빛은 여섯을 굽는다. 고개를 왼쪽, 앞, 오른쪽으로 돌렸을 때의 방의 빛 셋과, 두 눈이 하나씩 천에 던지는 빛 둘과,
폭 하나만 따로 놓았을 때의 빛이다. 마지막 것이 없으면 다른 폭에 덮여 있던 데가 벌어졌을 때 새카맣게 나온다.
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

# 장면, 그림의 왼쪽 칸의 너비(오른쪽에 절반 크기의 칸이 붙는다), 묶음의 한도, 속까지 굽는 폭, 폭 하나만 놓았을 때의 빛을 굽는가
SUITS = {"shroud": ("res://tools/bake/ShroudScene.gd", 1024, 440_000, ("p3", "p4"), True),
         "bare": ("res://tools/bake/BareScene.gd", 640, 150_000, ("p0",), False)}
SUIT = "shroud"
UNIT = 10.0 / 3.0                # 장면의 몇이 게임의 1px 인가
LOOK = {"exposure": 1.9, "lift": 0.0, "halo": 0.0}
TEXEL = 1.6                      # 게임의 1px 에 화소 몇을 담는가
SPP = 900
SPINS = (-40, 0, 40)
PUT = {"page": 19, "who": 0, "phase": -1, "worn": 1, "skin": 1}


def packed(planes: list[np.ndarray]) -> str:
    """정수의 줄들을 이웃과의 차이로 바꿔 누른다. 게임에서는 Shroud.Pile 이 푼다"""
    out = b""
    for v in planes:
        d = np.diff(v.astype(np.int64), prepend=0) % 65536
        out += (d % 256).astype(np.uint8).tobytes() + (d // 256).astype(np.uint8).tobytes()
    return base64.b64encode(zlib.compress(out, 9)).decode("ascii")


def webp(img: np.ndarray, quality: int) -> bytes:
    """투명도도 조금 눌러 담는다. 올의 가장자리는 어차피 게임에서 줄여 그리며 뭉개진다"""
    b = io.BytesIO()
    Image.fromarray((img * 255.0 + 0.5).astype(np.uint8)).save(b, "WEBP", quality=quality, alpha_quality=80, method=6, exact=True)
    return b.getvalue()


def scene() -> str:
    return SUITS[SUIT][0]


def raw() -> Path:
    return acts.raw_dir(SUIT)


def form() -> dict:
    return json.loads((raw() / "form.json").read_text(encoding="utf-8"))


def sizes(f: dict) -> dict[str, tuple[int, int]]:
    """겉면마다 그림의 화소 수"""
    out = {n: (max(8, round(g["px"][0] * TEXEL)), max(8, round(g["px"][1] * TEXEL))) for n, g in f.items() if isinstance(g, dict)}
    for n in SUITS[SUIT][3]:
        out["i" + n[1:]] = (out[n][0] // 2, out[n][1] // 2)
    if SUIT == "shroud":
        out["tress"] = (round(64 * TEXEL), round(180 * TEXEL))
    for i, row in enumerate(f["fall"]):
        out[f"fall{i}"] = (100, 10)
    return out


def shots(f: dict) -> list[dict]:
    out = []
    size = sizes(f)
    for tag, spin, lights, spp in [(str(s), s, LAMP | SKY, SPP) for s in SPINS] + [("eye", 0, EYE, SPP // 2), ("eye2", 0, EYE2, SPP // 2)]:
        out.extend({"name": f"{n}_{tag}", "skin": n, "w": w, "h": h, "set": {**PUT, "spin": spin, "solo": int(n[1:]) + 1 if n[0] == "i" else 0}, "spp": spp, "lights": lights} for n, (w, h) in size.items())
    if SUITS[SUIT][4]:
        out.extend({"name": f"{n}_solo", "skin": n, "w": w // 2, "h": h // 2, "set": {**PUT, "spin": 0, "solo": int(n[1:]) + 1}, "spp": SPP // 2, "lights": LAMP | SKY} for n, (w, h) in size.items() if cloth(n))
    return sorted(out, key=lambda e: (e["set"]["solo"], e["set"]["spin"]))      # 같은 장면끼리 모아 한 번만 짓는다


def cloth(n: str) -> bool:
    return n[0] == "p"


def cmd_form(a: argparse.Namespace) -> int:
    a.only, a.res, a.spp = "", 1.0, 1.0
    return acts.shoot(raw(), scene(), [{"name": "form", "form": 1, "set": {**PUT, "spin": 0}}], a, acts.SKIN_ARGS)


def cmd_skin(a: argparse.Namespace) -> int:
    every = shots(form())
    names, tags = [o for o in a.only.split(",") if o], [o for o in a.tags.split(",") if o]
    keep = [s["name"] for s in every if (not names or s["skin"] in names) and (not tags or s["name"].rsplit("_", 1)[1] in tags)]
    a.only = ",".join(keep)
    return acts.shoot(raw(), scene(), every, a, acts.SKIN_ARGS)


def light(name: str) -> tuple[np.ndarray, np.ndarray]:
    r = Raw(SUIT, name)
    return bake.tone(np.repeat((r.c @ bake.LUM)[..., None], 3, 2), LOOK)[..., 1], r.al[..., 0]


def seats(size: dict[str, tuple[int, int]]) -> tuple[dict[str, list[int]], int]:
    """키 큰 것부터 줄을 세운다. 둘레에 두 화소씩 비워 옆의 것이 스며들지 않게 한다"""
    at, x, y, line = {}, 0, 0, 0
    for n, (w, h) in sorted(size.items(), key=lambda e: (-e[1][1], e[0])):
        if x + w + 4 > SUITS[SUIT][1]:
            x, y, line = 0, y + line, 0
        at[n] = [x + 2, y + 2, w, h]
        x += w + 4
        line = max(line, h + 4)
    return at, (y + line + 3) // 4 * 4


def sheet(f: dict) -> tuple[np.ndarray, dict[str, list[int]], int]:
    at, tall = seats(sizes(f))
    WIDE = SUITS[SUIT][1]
    alone = lambda n: SUITS[SUIT][4] and cloth(n)
    left = np.zeros((tall, WIDE, 4), np.float32)
    right = np.zeros((tall, WIDE, 3), np.float32)
    for n, (x, y, w, h) in at.items():
        big = lambda v: v if v.shape[:2] == (h, w) else cv2.resize(v, (w, h), interpolation=cv2.INTER_LINEAR)
        got = {t: light(f"{n}_{t}") for t in ("-40", "0", "40", "eye", "eye2", *(["solo"] if alone(n) else []))}
        al = big(got["0"][1])
        lamp = np.dstack([big(got[t][0] * got[t][1]) for t in ("-40", "0", "40")])
        own = np.dstack([big(got[t][0] * got[t][1]) for t in ("eye", "eye2")] + [big(got["solo"][0] * got["solo"][1]) if alone(n) else np.zeros((h, w), np.float32)])
        lap = lambda q: np.pad(q, ((2, 2), (2, 2), (0, 0)), mode="edge")
        left[y - 2:y + h + 2, x - 2:x + w + 2] = lap(np.dstack([lamp, al]))
        right[y - 2:y + h + 2, x - 2:x + w + 2] = lap(own)
    right = cv2.resize(right, (WIDE // 2, tall // 2), interpolation=cv2.INTER_AREA)
    right = np.dstack([right, np.ones(right.shape[:2], np.float32)])
    return np.clip(np.concatenate([left, np.concatenate([right, np.zeros((tall - tall // 2, WIDE // 2, 4), np.float32)], 0)], 1), 0.0, 1.0), at, tall


def cmd_pack(a: argparse.Namespace) -> int:
    f = form()
    img, at, tall = sheet(f)
    wide = img.shape[1]
    WIDE = SUITS[SUIT][1]
    grids = [n for n, g in f.items() if isinstance(g, dict)]
    points = [np.array(f[n]["p"], np.float64) for n in grids] + [np.array(row[0], np.float64) for row in f["fall"]] + [np.array(f["rim"], np.float64)]
    every = np.concatenate([p.reshape(-1, 3) for p in points]) / UNIT
    rim = points[-1].reshape(-1, 3) / UNIT
    plan = {"n": len(every), "shape": f["shape"], "grids": [[n, int(f[n]["nu"]), int(f[n]["nv"])] for n in grids], "wide": [[round(v / UNIT * 1.30, 2) for v in row[1]] for row in f["fall"]], "rim": len(rim),
            "axis": [round(float(v), 2) for v in rim.mean(0)], "dim": [round(WIDE / wide, 6), 0.0],
            "cells": {n: [round(v, 6) for v in (x / wide, y / tall, (x + w) / wide, (y + h) / tall)] for n, (x, y, w, h) in at.items()},
            "form": packed([np.round(every[:, i] * 32.0) for i in range(3)])}
    if "crown" in f:
        plan["crown"] = [round(v, 2) for v in f["crown"]]
    body = webp(img, a.quality)
    if SUIT == "shroud":
        whole = roomfile.wrap(plan, {"a": body}, mips=True)
        (acts.ROOT / "assets" / "title" / "shroud.room").write_bytes(whole)
        size = len(whole)
    else:
        size = roomfile.bundle(SUIT, plan, {"a": body}, "actors", mips=True)
    print(f"[{SUIT}] 그림 {wide}x{tall}, {len(body)} B, 점 {len(every)}, 모두 {size} B")
    return 0 if size <= SUITS[SUIT][2] else 1


def cmd_view(a: argparse.Namespace) -> int:
    img, _, tall = sheet(form())
    WIDE = SUITS[SUIT][1]
    pic = img[:, :WIDE, 1:2] + 0.10 * (1.0 - img[:, :WIDE, 3:4])
    cv2.imwrite(a.to, (np.clip(pic, 0.0, 1.0) * 255.0).astype(np.uint8))
    print(f"[{SUIT}] {WIDE}x{tall}")
    return 0


def cmd_look(a: argparse.Namespace) -> int:
    see = [f"p{i}" for i in range(7)] + ["stitch", "tie", "drip", "tress", "void"] if SUIT == "shroud" else ["p0", "p1", "stitch", "sock", "void"]
    spins = [int(v) for v in a.spins.split(",")]
    every = [{"name": f"look{i}", "eye": (0.0, 45.0 * UNIT), "box": [-150 * UNIT, -215 * UNIT, 300 * UNIT, 380 * UNIT], "scale": a.scale / UNIT, "spp": 64, "near": 700.0, "far": 6000.0,
              "see": see, "lights": LAMP | SKY | EYE, "set": {**PUT, "spin": v}, "clean": [[0, 1], [1, 4], [2, 2], [3, 5]]} for i, v in enumerate(spins)]
    a.only, a.res = "", 1.0
    if acts.shoot(raw(), scene(), every, a):
        return 1
    row = []
    for i in range(len(spins)):
        r = Raw(SUIT, f"look{i}")
        g = bake.tone(np.repeat((r.c @ bake.LUM)[..., None], 3, 2), LOOK)[..., 1]
        row.append(g + 0.16 * (1.0 - r.al[..., 0]))
    cv2.imwrite(a.to, (np.clip(np.concatenate(row, 1), 0.0, 1.0) * 255.0).astype(np.uint8))
    return 0


def main() -> int:
    global SUIT
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--suit", choices=list(SUITS), default="shroud")
    sp = ap.add_subparsers(dest="cmd", required=True)
    f = sp.add_parser("form")
    f.add_argument("--timeout", type=int, default=600)
    f.set_defaults(fn=cmd_form)
    s = sp.add_parser("skin")
    s.add_argument("--only", default="")
    s.add_argument("--tags", default="")
    s.add_argument("--res", type=float, default=1.0)
    s.add_argument("--spp", type=float, default=1.0)
    s.add_argument("--timeout", type=int, default=1500)
    s.set_defaults(fn=cmd_skin)
    p = sp.add_parser("pack")
    p.add_argument("--quality", type=int, default=82)
    p.set_defaults(fn=cmd_pack)
    v = sp.add_parser("view")
    v.add_argument("to")
    v.set_defaults(fn=cmd_view)
    k = sp.add_parser("look")
    k.add_argument("to")
    k.add_argument("--spins", default="0")
    k.add_argument("--spp", type=float, default=0.5)
    k.add_argument("--scale", type=float, default=2.0)
    k.add_argument("--timeout", type=int, default=600)
    k.set_defaults(fn=cmd_look)
    a = ap.parse_args()
    SUIT = a.suit
    return a.fn(a)


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
