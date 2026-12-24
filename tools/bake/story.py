#!/usr/bin/env python3
"""이야기 화면의 그림을 3D 로 지어 굽고 화면마다 한 묶음으로 만든다.

    python tools/bake/story.py shoot drive [--only near,who] [--res 1] [--spp 1]     날것은 BAKE_RAW/<이름> 에
    python tools/bake/story.py view drive 그림.jpg [--none] [--crop x,y,w,h]
    python tools/bake/story.py pack drive

이름: drive(브리핑의 목표 카드), disposal_extract, disposal_destroy, disposal_conceal, disposal_leave(드라이브를 처리하는 화면)

장면은 StoryScene.gd, 굽고 묶는 도구는 acts.py 의 것을 쓴다. 게임에서는 scripts/ui/BakedSheet.gd 가 그린다.
drive 는 처음 켠 사람이 보는 그림이라 pck 에 넣고(assets/title/), 나머지는 방의 그림처럼 쓰기 전에 받는다(assets/baked/story/).
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

import cv2
import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import acts  # noqa: E402
import bake  # noqa: E402
from acts import ALL, FULL, NIGHT, Fire, Pic, Raw, cut_out, flat, glare, over_light, shadow, soft_onto  # noqa: E402,F401
from bake import ROOT  # noqa: E402
from title import BOARD, DOOR0, DOOR1, EYE, EYE2, GLOW, IN0, IN1, LAMP, MOON, RIM, SKY, SWEEP, TREE, YARD, ramp  # noqa: E402,F401

CARD = (928, 528)                                                  # 목표 카드(232x132)의 네 배
BAND = [-24, 84, 1328, 500]                                        # 처리 화면에서 그림이 보이는 띠. 위의 제목과 아래의 선택지 뒤는 그늘이 덮는다
NEAR = [340, 150, 600, 340]                                        # 두 눈의 빛이 닿는 데

# 이름 → (StoryScene.gd 의 page, 눈의 자리(SEEN 과 같다), 굽는 그림들)
PAGES: dict[str, tuple[int, tuple[float, float], list[dict]]] = {
    "drive": (0, (464.0, 264.0), [
        {"name": "card", "box": [0, 0, *CARD], "scale": 0.5, "spp": 256, "see": ["table", "drive"], "lights": LAMP | SKY},
        {"name": "led", "box": [0, 0, *CARD], "scale": 0.25, "spp": 256, "see": ["table", "drive"], "lights": EYE2},
    ]),
    "disposal_extract": (1, (900.0, 232.0), [
        {"name": "all", "box": BAND, "scale": 1.5, "see": ["room", "bench", "case", "drive"], "lights": LAMP | SKY | MOON, "far": 26000.0},
        {"name": "eye", "box": NEAR, "scale": 0.75, "spp": 128, "see": ["bench", "case", "drive"], "lights": EYE},
    ]),
    "disposal_destroy": (2, (640.0, 226.0), [
        {"name": "inside", "box": [364, 150, 552, 320], "scale": 1.5, "spp": 128, "see": ["inside"], "lights": LAMP},
        {"name": "drive", "box": [520, 220, 240, 160], "scale": 1.5, "spp": 128, "see": ["drive"], "lights": LAMP},
        {"name": "eye", "box": [520, 220, 240, 160], "scale": 0.75, "spp": 128, "see": ["drive"], "lights": EYE},
        {"name": "front", "box": BAND, "scale": 1.5, "see": ["front"], "lights": LAMP | GLOW | SKY},
    ]),
    "disposal_conceal": (3, (600.0, 196.0), [
        {"name": "all", "box": BAND, "scale": 1.5, "see": ["chest", "drive"], "lights": LAMP | SKY},
        {"name": "eye", "box": NEAR, "scale": 0.75, "spp": 128, "see": ["chest", "drive"], "lights": EYE},
    ]),
    "disposal_leave": (4, (560.0, 300.0), [
        {"name": "all", "box": BAND, "scale": 1.5, "see": ["hall", "stand", "lamp", "drive", "who"], "lights": LAMP | SKY | MOON, "who": 1, "far": 26000.0},
        {"name": "cone", "box": BAND, "scale": 0.5, "spp": 192, "see": ["hall", "stand", "drive"], "lights": LAMP, "fog": 0.0008, "fog_lights": LAMP, "room": FULL, "air": True, "far": 2400.0},
        {"name": "eye", "box": NEAR, "scale": 0.75, "spp": 128, "see": ["stand", "drive"], "lights": EYE},
    ]),
}


def cmd_shoot(a: argparse.Namespace) -> int:
    page, eye, every = PAGES[a.what]
    shots = [{"eye": eye, **s, "set": {"page": page, "who": s.get("who", 0), "phase": s.get("phase", -1)}} for s in every]
    shots.sort(key=lambda s: (s["set"]["who"], s["set"]["phase"]))
    return acts.shoot(acts.raw_dir(a.what), "res://tools/bake/StoryScene.gd", shots, a)


# ── 화면마다 겹치는 차례 ──────────────────────────────────

def drive() -> list[Pic]:
    look = {**NIGHT, "exposure": 1.7, "halo": 0.14}
    card, led = Raw("drive", "card"), Raw("drive", "led")
    c = card.c * card.al
    pics = [Pic("card", card, bake.tone(c + glare(c, card.scale, look), look), None, "near", quality=90)]
    lit = over_light(cv2.GaussianBlur(led.c, (0, 0), 0.8), card.onto(led, c), look)
    pics.append(Pic("led", led, lit, None, "near", "light", 85, wave=[0.80, 0.20, 1.7, 0.0]))
    for q in pics:                                                 # 네 배로 지은 것을 카드의 크기로 놓는다
        q.at, q.size = [v / 4.0 for v in q.at], [v / 4.0 for v in q.size]
    return pics


def swell(x: np.ndarray, seed: int, long_: float) -> np.ndarray:
    """부드럽게 오르내리는 능선(-1 ~ 1). 같은 seed 면 같은 모양이다"""
    d = np.random.default_rng(seed)
    out = np.zeros_like(x)
    for i in range(5):
        k = 1.7 ** i
        out += np.sin(x / long_ * k * 6.2832 + d.uniform(0.0, 6.28)) / k
    return out / 2.2


def rgb(*v: float) -> np.ndarray:
    return np.array(v, np.float32)


def band(r: Raw, top: float = 46.0, foot: float = 60.0) -> np.ndarray:
    """그늘이 덮는 위아래 끝을 어둠으로 지운다"""
    _, y = r.grid()
    return (ramp(y - r.y, 0.0, top) * ramp(r.y + r.h / r.scale - y, 0.0, foot))[..., None]


def eyes(name: str, under: np.ndarray, base: Raw, look: dict, gain: float = 1.0) -> Pic:
    """VEIL 의 두 눈에서 새어 둘레에 닿은 빛. 아주 천천히 숨을 쉰다"""
    r = Raw(name, "eye")
    c = cv2.GaussianBlur(r.c * r.al, (0, 0), 0.7) * gain
    x, y = r.grid()
    edge = ramp(x - r.x, 0.0, 50.0) * ramp(r.x + r.w / r.scale - x, 0.0, 50.0) * ramp(y - r.y, 0.0, 40.0) * ramp(r.y + r.h / r.scale - y, 0.0, 40.0)
    return Pic("eye", r, over_light(c, base.onto(r, under), look) * edge[..., None], None, "near", "light", 85, wave=[0.88, 0.12, 1.9, 0.0])


def morning(r: Raw, horizon: float, x0: float, x1: float) -> np.ndarray:
    """열린 문 너머의 아침. 산 두 겹과 젖은 마당이 옅은 안개에 잠겨 있다(선형 빛)"""
    x, y = r.grid()
    x, y = np.broadcast_arrays(x, y)
    up = np.clip((horizon - y) / 90.0, 0.0, 1.0)[..., None]
    sky = rgb(0.92, 0.62, 0.36) * (1.0 - up) ** 1.8 + rgb(0.23, 0.33, 0.47) * (1.0 - (1.0 - up) ** 1.8)
    sun = lerp(x0, x1, 0.60)
    glow = np.exp(-(((x - sun) / 46.0) ** 2 + ((y - horizon + 22.0) / 26.0) ** 2))[..., None]
    c = sky + glow * rgb(1.7, 1.05, 0.50)
    for high, long_, seed, tone in ((34.0, 170.0, 3, rgb(0.44, 0.33, 0.27)), (19.0, 92.0, 8, rgb(0.20, 0.155, 0.135))):
        top = horizon - high * (0.62 + 0.38 * swell(x, seed, long_))
        c = np.where((y > top)[..., None], tone * (0.7 + 0.6 * glow) + 0.12 * glow, c)
    # 마당. 가까울수록 어둡고, 해가 비친 물기가 이쪽으로 길게 번들거린다
    d = np.clip((y - horizon) / 113.0, 0.0, 1.0)
    near = 1.0 / np.maximum(d, 0.012)
    rough = np.pad(np.random.default_rng(12).normal(0.0, 1.0, (256, 256)).astype(np.float32), 8, mode="wrap")
    rough = cv2.GaussianBlur(rough, (0, 0), 1.6)[8:-8, 8:-8] * 3.0
    u = ((x - 900.0) * near * 0.06).astype(np.int64) % 256
    v = (near * 34.0).astype(np.int64) % 256
    grain = rough[v, u] * np.clip(d * 6.0, 0.0, 1.0)
    wet = np.exp(-((x - lerp(sun, 1010.0, 1.0) - (sun - 1010.0) * (1.0 - d)) / (18.0 + 60.0 * d)) ** 2) * (0.75 + 0.35 * grain)
    yard = rgb(0.30, 0.225, 0.16) * ((1.0 - d) ** 3)[..., None] + rgb(0.062, 0.057, 0.055) * (1.0 + 0.16 * grain)[..., None] + rgb(0.95, 0.60, 0.33) * (np.clip(wet, 0.0, 2.0) * (0.30 + 0.70 * (1.0 - d) ** 1.5))[..., None]
    c = np.where((y > horizon)[..., None], yard, c)
    # 마당 끝의 울타리와 말뚝
    rail = np.zeros_like(x)
    for top, thick in ((horizon - 9.0, 0.8), (horizon - 3.0, 0.7), (horizon + 3.0, 0.8)):
        rail = np.maximum(rail, np.clip(1.2 - np.abs(y - top - 0.02 * (x - x0)) / thick, 0.0, 1.0))
    for post in (988.0, 1011.0, 1035.0, 1060.0, 1086.0, 1113.0, 1141.0):
        rail = np.maximum(rail, np.clip(1.6 - np.abs(x - post) / 1.0, 0.0, 1.0) * (y > horizon - 13.0 + 0.02 * (x - x0)) * (y < horizon + 7.0 + 0.02 * (x - x0)))
    return (c * (1.0 - 0.72 * rail[..., None])).astype(np.float32)


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def disposal_extract() -> list[Pic]:
    look = {**NIGHT, "exposure": 1.95, "halo": 0.16}
    r = Raw("disposal_extract", "all")
    c = r.c * r.al + morning(r, 232.0, 978.0, 1156.0) * (1.0 - r.al)
    c = c + glare(c, r.scale, look)
    return [Pic("all", r, bake.tone(c, look) * band(r), None, "near", quality=84), eyes("disposal_extract", c, r, look)]


def disposal_destroy() -> list[Pic]:
    look = {**NIGHT, "exposure": 1.7, "halo": 0.14}
    inside, thing, front = (Raw("disposal_destroy", n) for n in ("inside", "drive", "front"))
    c = inside.c * inside.al
    _, y = front.grid()
    front.al = np.where((y > front.y + front.h / front.scale - 2.0)[..., None], 1.0, front.al)
    lid = cut_out("front", front, look, quality=84)
    lid.rgb = lid.rgb * band(front)
    return [Pic("inside", inside, bake.tone(c + glare(c, inside.scale, look), look), None, "near", quality=82),
            Fire("back", (640.0, 436.0), (470.0, 262.0), seed=3.0, wide=1.06, fine=1.10, tall=1.22, ember=1.0),
            cut_out("drive", thing, look, quality=88), eyes("disposal_destroy", thing.c, thing, look),
            Fire("lick", (640.0, 437.0), (450.0, 104.0), seed=8.0, wide=1.04, fine=0.52, tall=0.92, ember=0.0), lid]


def disposal_conceal() -> list[Pic]:
    look = {**NIGHT, "exposure": 1.9, "halo": 0.14}
    r = Raw("disposal_conceal", "all")
    c = r.c * r.al
    c = c + glare(c, r.scale, look)
    return [Pic("all", r, bake.tone(c, look) * band(r), None, "near", quality=84), eyes("disposal_conceal", c, r, look)]


def disposal_leave() -> list[Pic]:
    look = {**NIGHT, "exposure": 1.95, "cool": [0.95, 0.98, 1.07], "warm": [0.99, 1.0, 1.01]}
    r, cone = Raw("disposal_leave", "all"), Raw("disposal_leave", "cone")
    _, y = r.grid()
    beyond = (rgb(0.30, 0.355, 0.44) * (0.75 + 0.5 * ramp(y, 206.0, 400.0))[..., None]).astype(np.float32)      # 문밖의 복도
    c = r.c * r.al + beyond * (1.0 - r.al) + 0.8 * soft_onto(cone, cv2.GaussianBlur(cone.c, (0, 0), 1.4), r)
    c = c + glare(c, r.scale, look)
    return [Pic("all", r, bake.tone(c, look) * band(r), None, "near", quality=84), eyes("disposal_leave", c, r, look)]


MAKE = {"drive": drive, "disposal_extract": disposal_extract, "disposal_destroy": disposal_destroy, "disposal_conceal": disposal_conceal, "disposal_leave": disposal_leave}


def cmd_view(a: argparse.Namespace) -> int:
    return acts.show(MAKE[a.what](), a, (232, 132) if a.what == "drive" else (1280, 720))


def home(what: str) -> Path:
    return ROOT / "assets" / ("title" if what == "drive" else "baked/story") / f"{what}.room"


def cmd_pack(a: argparse.Namespace) -> int:
    return acts.bundle(MAKE[a.what](), home(a.what), 45_000 if a.what == "drive" else acts.MOST)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    s = sp.add_parser("shoot")
    s.add_argument("what", choices=list(PAGES))
    s.add_argument("--only", default="")
    s.add_argument("--res", type=float, default=1.0)
    s.add_argument("--spp", type=float, default=1.0)
    s.add_argument("--timeout", type=int, default=900)
    s.set_defaults(fn=cmd_shoot)
    v = sp.add_parser("view")
    v.add_argument("what", choices=list(PAGES))
    v.add_argument("to")
    v.add_argument("--none", action="store_true")
    v.add_argument("--scale", type=float, default=1.0)
    v.add_argument("--crop", default="")
    v.add_argument("--gain", type=float, default=1.0)
    v.set_defaults(fn=cmd_view)
    k = sp.add_parser("pack")
    k.add_argument("what", choices=list(PAGES))
    k.set_defaults(fn=cmd_pack)
    a = ap.parse_args()
    return a.fn(a)


if __name__ == "__main__":
    sys.exit(main())
