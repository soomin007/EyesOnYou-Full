#!/usr/bin/env python3
"""이야기 화면의 그림을 3D 로 지어 굽고 화면마다 한 묶음으로 만든다.

    python tools/bake/story.py shoot drive [--only near,who] [--res 1] [--spp 1]     날것은 BAKE_RAW/<이름> 에
    python tools/bake/story.py view drive 그림.jpg [--none] [--crop x,y,w,h]
    python tools/bake/story.py pack drive
    python tools/bake/story.py tiles <사진>     결말 표의 작은 그림 아홉(assets/baked/ending_tiles.webp)

이름: drive(브리핑의 목표 카드), disposal_extract, disposal_destroy, disposal_conceal, disposal_leave(드라이브를 처리하는 화면)
      end_extract_hi, end_extract_lo, end_destroy_hi, end_destroy_lo, end_conceal_hi, end_conceal_lo, end_leave_hi, end_leave_lo, end_truth(결말)

장면은 StoryScene.gd, 굽고 묶는 도구는 acts.py 의 것을 쓴다. 게임에서는 scripts/ui/BakedSheet.gd 가 그린다.
drive 는 처음 켠 사람이 보는 그림이라 pck 에 넣고(assets/title/), 나머지는 방의 그림처럼 쓰기 전에 받는다(assets/baked/story/).
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import acts  # noqa: E402
import bake  # noqa: E402
import burn  # noqa: E402
from acts import ALL, FULL, NIGHT, Fire, Pic, Raw, cut_out, flat, glare, over_light, shadow, soft_onto  # noqa: E402,F401
from bake import ROOT  # noqa: E402
from title import DOOR0, DOOR1, EYE, EYE2, GLOW, IN0, IN1, LAMP, MOON, RIM, SKY, SWEEP, TREE, YARD, ramp  # noqa: E402,F401

CARD = (928, 528)                                                  # 목표 카드(232x132)의 네 배
HEAD, TAIL = DOOR0, DOOR1                                          # 전조등과 후미등
SKYBOX = [-24, -24, 1328, 500]                                     # 결말의 하늘과 먼 도시. 가까운 것보다 느리게 흔들린다
LANDBOX = [-24, 240, 1328, 504]                                    # 결말의 땅과 그 위의 것
BAND = [-24, 84, 1328, 500]                                        # 처리 화면에서 그림이 보이는 띠. 위의 제목과 아래의 선택지 뒤는 그늘이 덮는다
NEAR = [340, 150, 600, 340]                                        # 틈의 빛이 닿는 데

CASE = [448, 16, 384, 436]                                         # 운반함과 여닫는 뚜껑이 지나는 자리
SHADE = [-24, -24, 872, 612]                                       # 뚜껑의 그늘이 지나는 작업대
STORE = [-410, -660, 2100, 1490]                                   # 마지막 복도의 끝 방. 걸음을 멈춘 자리에서 화각을 좁히는 동안 보이는 데를 모두 담는다
KILN = [340, 150, 600, 350]                                        # 소각로의 아가리로 보이는 굴
RACK = [340, 340, 600, 100]                                        # 드라이브 앞쪽의 쇠살
POUCH = [500, 300, 280, 344]                                       # 주머니의 앞자락
REACH = [-24, 150, 948, 594]                                       # 장갑 낀 손과 소매
TUCK = 84.0                                                        # 드라이브가 주머니 속으로 내려가는 길이(StoryScene.gd 와 같다)
WAY = [208, 200, 114, 204]                                         # 요원이 걸어 나가는 문의 구멍
GONE = 15                                                          # 문이 다 닫힌 장의 번호(StoryScene.gd 와 같다)
BREATH = [0.80, 0.20, 1.35, 0.0]                                   # 드라이브의 틈에서 새는 빛이 숨 쉬는 결. 한 번에 4.7초쯤 걸린다
GRAB = 5                                                           # 드라이브를 집는 손이 오므리는 장수(StoryScene.gd 와 같다)
CARD = [530, 230, 220, 148]                                         # 마지막 복도의 끝에 꽂힌 드라이브
LIP = [512, 336, 256, 40]                                           # 그 아래를 앞에서 무는 턱
FIST = [620, 120, 690, 670]                                         # 드라이브를 집은 손과 소매
TIPS = [620, 184, 180, 200]                                         # 그 가운데 드라이브와 턱을 가리는 데
SHUT = 23                                                          # 뚜껑이 다 닫힌 장의 번호(StoryScene.gd 와 같다)

# 이름 → (StoryScene.gd 의 page, 눈의 자리(SEEN 과 같다), 굽는 그림들)
PAGES: dict[str, tuple[int, tuple[float, float], list[dict]]] = {
    "drive": (0, (464.0, 264.0), [
        {"name": "card", "box": [0, 0, *CARD], "scale": 0.5, "spp": 256, "see": ["table", "drive"], "lights": LAMP | SKY},
        {"name": "led", "box": [0, 0, *CARD], "scale": 0.25, "spp": 256, "see": ["table", "drive"], "lights": EYE2},
    ]),
    "disposal_extract": (1, (640.0, 330.0), [
        {"name": "desk", "box": ALL, "scale": 1.5, "see": ["bench"], "lights": LAMP | SKY, "phase": -2},
        {"name": "bare", "box": SHADE, "scale": 0.25, "spp": 96, "see": ["bench"], "lights": LAMP | SKY, "phase": -2},
        {"name": "thing", "box": CASE, "scale": 1.5, "spp": 96, "see": ["case", "lid", "drive"], "lights": LAMP | SKY, "phase": 0},
        {"name": "eye", "box": CASE, "scale": 0.75, "spp": 128, "see": ["case", "lid", "drive", "thread"], "lights": EYE, "phase": 0},
        *({"name": f"f{i:02d}", "box": CASE, "scale": 1.0, "see": ["case", "lid", "drive", "thread"], "lights": LAMP | SKY | EYE, "phase": i} for i in range(SHUT + 1)),
        *({"name": f"s{i:02d}", "box": SHADE, "scale": 0.25, "spp": 96, "see": ["bench"], "lights": LAMP | SKY, "phase": i} for i in range(SHUT + 1)),
    ]),
    "disposal_destroy": (2, (640.0, 130.0), [
        *({"name": f"inside{i}", "box": KILN, "scale": 1.5, "spp": 128, "see": ["inside", "rack"], "lights": LAMP | (GLOW if i else 0), "phase": i} for i in (0, 1)),
        *({"name": f"rack{i}", "box": RACK, "scale": 1.5, "spp": 128, "see": ["rack"], "lights": LAMP | (GLOW if i else 0), "phase": i, "far": 1364.0} for i in (0, 1)),
        *({"name": f"drive{i}", "box": [530, 230, 220, 148], "scale": 1.5, "spp": 128, "see": ["drive"], "lights": LAMP | RIM | (GLOW if i else 0), "phase": i} for i in (0, 1, 2)),
        *({"name": f"front{i}", "box": ALL, "scale": 1.5, "see": ["front"], "lights": LAMP | SKY | (GLOW if i else 0), "phase": i} for i in (0, 1)),
        {"name": "eye", "box": [420, 220, 440, 250], "scale": 0.75, "spp": 128, "see": ["drive", "thread", "inside", "rack"], "lights": EYE, "phase": 0},
    ]),
    "disposal_conceal": (3, (640.0, 250.0), [
        {"name": "chest", "box": ALL, "scale": 1.5, "see": ["chest"], "lights": LAMP | SKY, "phase": 0},
        {"name": "mouth", "box": [496, 170, 390, 350], "scale": 1.5, "see": ["chest"], "lights": LAMP | SKY, "phase": 1},
        {"name": "drive", "box": [530, 230, 220, 148], "scale": 1.5, "spp": 128, "see": ["drive"], "lights": LAMP | SKY | RIM, "phase": 0},
        {"name": "eye", "box": NEAR, "scale": 0.75, "spp": 128, "see": ["chest", "drive", "thread"], "lights": EYE, "phase": 0},
        *({"name": f"pouch{i}", "box": POUCH, "scale": 1.5, "see": ["pouch"], "lights": LAMP | SKY, "phase": i} for i in (0, 1)),
        {"name": "lip", "box": POUCH, "scale": 0.75, "spp": 128, "see": ["pouch"], "lights": EYE, "phase": 0},
        {"name": "thru", "box": POUCH, "scale": 0.75, "spp": 32, "see": ["pouch"], "lights": 1024, "phase": 2},
        {"name": "hand", "box": REACH, "scale": 1.5, "see": ["hand"], "lights": LAMP | SKY, "phase": 2},
        {"name": "palm", "box": REACH, "scale": 0.75, "spp": 128, "see": ["hand"], "lights": EYE2, "phase": 2},
    ]),
    "disposal_leave": (4, (560.0, 262.0), [
        {"name": "all", "box": ALL, "scale": 1.5, "see": ["hall", "stand", "drive", "who"], "lights": SKY, "who": 1, "phase": 0, "far": 26000.0},
        {"name": "door", "box": ALL, "scale": 1.0, "see": ["hall", "stand", "drive", "who"], "lights": MOON, "who": 1, "phase": 0, "far": 26000.0},
        {"name": "lamp", "box": ALL, "scale": 1.5, "see": ["hall", "stand", "drive", "who"], "lights": LAMP, "who": 1, "phase": 0, "far": 26000.0},
        {"name": "cone", "box": ALL, "scale": 0.5, "spp": 192, "see": ["hall", "stand", "drive"], "lights": LAMP, "phase": 0, "fog": 0.0008, "fog_lights": LAMP, "room": FULL, "air": True, "far": 2400.0},
        {"name": "eye", "box": [380, 190, 520, 300], "scale": 0.75, "spp": 128, "see": ["stand", "drive", "thread"], "lights": EYE, "phase": 0},
        *({"name": f"w{i:02d}", "box": WAY, "scale": 1.5, "spp": 48, "see": ["hall", "who"], "lights": MOON | SKY, "who": 1, "phase": i, "far": 26000.0} for i in range(GONE + 1)),
    ]),
    "core_end": (21, (640.0, 24.0), [{"phase": 0, **s, "dist": 1000.0, "near": 880.0, "far": 5600.0} for s in (
        {"name": "hall", "box": STORE, "scale": 0.9, "spp": 96, "see": ["hall", "stand", "lip"], "lights": LAMP | SKY, "phase": GRAB + 1},
        {"name": "near", "box": [420, 180, 440, 660], "scale": 2.8, "spp": 128, "see": ["stand"], "lights": LAMP | SKY, "phase": GRAB + 1},
        {"name": "shut", "box": [430, 290, 420, 200], "scale": 1.4, "spp": 192, "see": ["stand"], "lights": LAMP | SKY},
        {"name": "lip", "box": LIP, "scale": 4.0, "spp": 192, "see": ["lip"], "lights": LAMP | SKY},
        {"name": "cone", "box": STORE, "scale": 0.4, "spp": 192, "see": ["hall", "stand", "lip"], "lights": LAMP, "fog": 0.00020, "fog_lights": LAMP, "room": FULL, "air": True, "phase": GRAB + 1},
        {"name": "drive", "box": CARD, "scale": 4.0, "spp": 192, "see": ["drive"], "lights": LAMP | SKY},
        {"name": "eye", "box": CARD, "scale": 4.0, "spp": 192, "see": ["drive", "thread"], "lights": EYE},
        {"name": "pool", "box": [380, 150, 520, 420], "scale": 1.0, "spp": 192, "see": ["stand"], "lights": EYE},
        {"name": "pool_lip", "box": LIP, "scale": 2.0, "spp": 192, "see": ["lip"], "lights": EYE},
    )]),
    # 거기서 드라이브를 뽑는 손. 다 집은 손은 받침이 없는 데서 찍는다(who 1). 뽑아 든 다음에 크게 보이는 모습이라서다
    "core_hand": (21, (640.0, 24.0), [{"dist": 1000.0, "near": 880.0, "far": 5600.0, **s} for s in (
        {"name": "held", "box": CARD, "scale": 4.0, "spp": 192, "see": ["drive"], "lights": LAMP | SKY, "phase": GRAB, "who": 1},
        *({"name": f"h{i}", "box": FIST, "scale": 1.5, "spp": 96, "see": ["hand"], "lights": LAMP | SKY | RIM, "phase": i} for i in range(1, GRAB)),
        {"name": f"h{GRAB}", "box": FIST, "scale": 3.0, "spp": 128, "see": ["hand"], "lights": LAMP | SKY | RIM, "phase": GRAB, "who": 1},
        {"name": "glow", "box": [600, 180, 360, 260], "scale": 1.5, "spp": 192, "see": ["hand"], "lights": EYE, "phase": GRAB, "who": 1},
    )]),
    "end_extract_hi": (10, (700.0, 424.0), [
        {"name": "far", "box": SKYBOX, "scale": 1.0, "spp": 48, "see": ["far"], "lights": SKY, "far": 110000.0},
        {"name": "near", "box": LANDBOX, "scale": 1.5, "spp": 96, "see": ["near", "who"], "lights": SKY | MOON | HEAD | TAIL | EYE, "who": 1, "near": 1240.0, "far": 26000.0},
        {"name": "beam", "box": [260, 340, 700, 240], "scale": 0.5, "spp": 256, "see": ["near", "who"], "lights": HEAD, "who": 1, "near": 1240.0, "far": 1400.0, "fog": 0.0032, "fog_lights": HEAD, "room": FULL, "air": True},
    ]),
    "end_extract_lo": (11, (700.0, 424.0), [
        {"name": "far", "box": SKYBOX, "scale": 1.0, "spp": 48, "see": ["far"], "lights": SKY, "far": 110000.0},
        {"name": "near", "box": LANDBOX, "scale": 1.5, "spp": 96, "see": ["near", "who"], "lights": SKY | MOON | HEAD | TAIL, "who": 1, "near": 1240.0, "far": 26000.0},
    ]),
    "end_destroy_hi": (12, (700.0, 420.0), [
        {"name": "far", "box": SKYBOX, "scale": 1.0, "spp": 64, "see": ["far"], "lights": SKY | YARD | SWEEP, "far": 110000.0},
        {"name": "near", "box": [-24, 220, 1328, 524], "scale": 1.5, "spp": 96, "see": ["near", "drum", "who"], "lights": LAMP | SKY, "who": 1, "near": 1240.0, "far": 3000.0},
        {"name": "drive", "box": [720, 360, 80, 60], "scale": 1.5, "spp": 256, "see": ["drive"], "lights": LAMP | EYE, "near": 1240.0},
        {"name": "drum", "box": [710, 390, 100, 120], "scale": 1.5, "spp": 256, "see": ["drum"], "lights": LAMP | SKY, "near": 1240.0},
    ]),
    "end_destroy_lo": (13, (700.0, 420.0), [
        {"name": "far", "box": SKYBOX, "scale": 1.0, "spp": 64, "see": ["far"], "lights": SKY | YARD | SWEEP, "far": 110000.0},
        {"name": "near", "box": [-24, 220, 1328, 524], "scale": 1.5, "spp": 96, "see": ["near", "drum", "who"], "lights": LAMP | SKY | MOON, "who": 1, "near": 1240.0, "far": 3000.0},
    ]),
    "end_conceal_hi": (14, (850.0, 398.0), [
        {"name": "far", "box": SKYBOX, "scale": 1.0, "spp": 64, "see": ["far"], "lights": SKY, "far": 110000.0},
        {"name": "near", "box": [-24, -24, 1328, 768], "scale": 1.5, "spp": 96, "see": ["near", "who"], "lights": SKY | MOON | EYE, "who": 1, "near": 1240.0, "far": 26000.0},
    ]),
    "end_conceal_lo": (15, (780.0, 404.0), [
        {"name": "far", "box": SKYBOX, "scale": 1.0, "spp": 64, "see": ["far"], "lights": SKY, "far": 110000.0},
        {"name": "near", "box": [-24, 180, 1328, 564], "scale": 1.5, "spp": 128, "see": ["near", "who"], "lights": LAMP | SKY, "who": 1, "near": 1240.0, "far": 11000.0},
        {"name": "eye", "box": [640, 320, 240, 200], "scale": 0.75, "spp": 128, "see": ["near", "who"], "lights": EYE, "who": 1, "near": 1240.0},
        {"name": "cone", "box": [420, 190, 760, 400], "scale": 0.5, "spp": 256, "see": ["near", "who"], "lights": LAMP, "who": 1, "near": 1240.0, "far": 700.0, "fog": 0.0032, "fog_lights": LAMP, "room": FULL, "air": True},
    ]),
    "end_truth": (18, (720.0, 432.0), [
        {"name": "near", "box": ALL, "scale": 1.5, "spp": 128, "see": ["near", "eyes"], "lights": LAMP | SKY, "near": 1240.0, "far": 6000.0},
        {"name": "eye", "box": ALL, "scale": 0.75, "spp": 128, "see": ["near"], "lights": EYE, "near": 1240.0, "far": 6000.0},
        {"name": "self", "box": ALL, "scale": 0.75, "spp": 128, "see": ["near"], "lights": 0, "near": 1240.0, "far": 6000.0},      # 올이 스스로 내는 빛. eye 에서 뺀다
        {"name": "who", "box": [640, 340, 160, 190], "scale": 1.5, "spp": 192, "see": ["who"], "lights": LAMP | SKY | EYE, "who": 1, "near": 1240.0, "far": 6000.0},
        {"name": "bare", "box": [540, 450, 360, 290], "scale": 0.75, "spp": 128, "see": ["near"], "lights": LAMP | SKY | EYE, "near": 1240.0, "far": 6000.0},
        {"name": "cast", "box": [540, 450, 360, 290], "scale": 0.75, "spp": 128, "see": ["near"], "lights": LAMP | SKY | EYE, "who": 1, "near": 1240.0, "far": 6000.0},
    ]),
    "sentinel": (20, (640.0, 400.0), [
        {"name": "near", "box": ALL, "scale": 1.5, "spp": 128, "see": ["near"], "lights": LAMP | SKY, "near": 1240.0, "far": 6000.0},
        {"name": "eye", "box": ALL, "scale": 0.75, "spp": 128, "see": ["near"], "lights": EYE, "near": 1240.0, "far": 6000.0},
        {"name": "self", "box": ALL, "scale": 0.75, "spp": 128, "see": ["near"], "lights": 0, "near": 1240.0, "far": 6000.0},
        {"name": "who", "box": [200, 330, 220, 230], "scale": 1.5, "spp": 192, "see": ["who"], "lights": LAMP | SKY | EYE, "who": 1, "near": 1240.0, "far": 6000.0},
    ]),
    "rival_old": (19, (720.0, 432.0), [
        {"name": "near", "box": ALL, "scale": 1.5, "spp": 128, "see": ["near", "eyes"], "lights": LAMP | SKY, "near": 1240.0, "far": 6000.0},
        {"name": "eye", "box": ALL, "scale": 0.75, "spp": 128, "see": ["near"], "lights": EYE, "near": 1240.0, "far": 6000.0},
        {"name": "self", "box": ALL, "scale": 0.75, "spp": 128, "see": ["near"], "lights": 0, "near": 1240.0, "far": 6000.0},
        {"name": "who", "box": [480, 320, 200, 210], "scale": 1.5, "spp": 192, "see": ["who"], "lights": LAMP | SKY | EYE, "who": 1, "near": 1240.0, "far": 6000.0},
    ]),
    "end_leave_hi": (16, (700.0, 360.0), [
        {"name": "near", "box": ALL, "scale": 1.5, "spp": 128, "see": ["near"], "lights": LAMP | SKY, "near": 1240.0, "far": 3000.0},
        {"name": "eye", "box": [340, 100, 480, 460], "scale": 0.75, "spp": 128, "see": ["near"], "lights": EYE, "near": 1240.0},
        {"name": "lamp", "box": [600, 100, 230, 190], "scale": 0.75, "spp": 128, "see": ["near"], "lights": EYE2, "near": 1240.0},
    ]),
    "end_leave_lo": (17, (700.0, 360.0), [
        {"name": "near", "box": ALL, "scale": 1.5, "spp": 96, "see": ["near"], "lights": SKY, "near": 1240.0, "far": 3000.0},
        {"name": "sill", "box": [760, 400, 420, 220], "scale": 1.0, "spp": 192, "see": ["near"], "lights": LAMP, "near": 1240.0, "far": 3000.0},
        {"name": "eye", "box": [340, 100, 480, 460], "scale": 0.75, "spp": 128, "see": ["near"], "lights": EYE, "near": 1240.0},
        {"name": "led", "box": [414, 300, 160, 150], "scale": 1.5, "spp": 256, "see": ["near"], "lights": EYE2, "near": 1240.0, "phase": 1},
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


def rgb(*v: float) -> np.ndarray:
    return np.array(v, np.float32)


def band(r: Raw, top: float = 46.0, foot: float = 60.0) -> np.ndarray:
    """그늘이 덮는 위아래 끝을 어둠으로 지운다"""
    _, y = r.grid()
    return (ramp(y - r.y, 0.0, top) * ramp(r.y + r.h / r.scale - y, 0.0, foot))[..., None]


def eyes(name: str, under: np.ndarray, base: Raw, look: dict, gain: float = 1.0, bloom: float = 0.0) -> Pic:
    """드라이브의 틈에서 새어 둘레에 닿은 빛. 아주 천천히 숨을 쉰다. bloom 은 둘레의 공기에 번지는 몫"""
    r = Raw(name, "eye")
    c = cv2.GaussianBlur(r.c * r.al, (0, 0), 0.7) * gain
    if bloom > 0.0:
        c = c + sum(cv2.GaussianBlur(np.minimum(c, 1.6), (0, 0), s * r.scale) * w for s, w in ((9.0, 0.50), (26.0, 0.62), (60.0, 0.50))) * bloom
    x, y = r.grid()
    edge = ramp(x - r.x, 0.0, 50.0) * ramp(r.x + r.w / r.scale - x, 0.0, 50.0) * ramp(y - r.y, 0.0, 40.0) * ramp(r.y + r.h / r.scale - y, 0.0, 40.0)
    return Pic("eye", r, over_light(c, base.onto(r, under), look) * edge[..., None], None, "near", "light", 85, wave=BREATH)


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def film(name: str, shots: list[Pic], cols: int, reel: list, **more) -> Pic:
    """차례로 넘기는 그림들을 판 하나에 줄지어 담는다. reel 은 [진행(0~1), 몇째 장]의 목록이고, 게임은 이웃한 두 장을 섞어 보인다.
    snap 을 적으면 섞지 않고 한 장씩 넘긴다. 불길처럼 빠른 것을 섞으면 두 겹으로 흐려지기 때문이다"""
    h, w = shots[0].rgb.shape[:2]
    rows = -(-len(shots) // cols)
    out = Pic.__new__(Pic)
    out.rgb = np.zeros((h * rows, w * cols, 3), np.float32)
    out.al = np.zeros((h * rows, w * cols, 1), np.float32)
    for i, q in enumerate(shots):
        y, x = i // cols * h, i % cols * w
        out.rgb[y:y + h, x:x + w] = q.rgb
        out.al[y:y + h, x:x + w] = 1.0 if q.al is None else q.al
    out.name, out.layer, out.kind, out.quality = name, "near", "film", shots[0].quality
    out.at, out.size, out.more = shots[0].at, shots[0].size, {"film": [cols, rows, len(shots)], "reel": reel, **more}
    return out


def curve(keys: list, p: float) -> list[float]:
    """[[진행, 값...], ...]을 곧은 선으로 이어 p 에서의 값들을 얻는다. BakedSheet.gd 의 _at 과 같다"""
    was = keys[0]
    for e in keys:
        if e[0] >= p:
            u = 0.0 if e[0] <= was[0] else (p - was[0]) / (e[0] - was[0])
            return [a + (b - a) * u for a, b in zip(was[1:], e[1:])]
        was = e
    return list(was[1:])


def still(pics: list[Pic], p: float, t: float = 0.0) -> list[Pic]:
    """누르고 있는 정도가 p 이고 화면이 뜬 지 t 초가 지났을 때 보이는 그림들"""
    out = []
    for q in pics:
        if q.kind == "flame":
            n = q.still(p, t)
            out += [n] if n else []
            continue
        if q.rgb is None:
            continue
        n = Pic.__new__(Pic)
        n.__dict__.update(q.__dict__)
        if q.kind == "film":
            cols, rows, many = q.more["film"]
            f = min(curve(q.more["reel"], p)[0], many - 1.0)
            f = round(f) if q.more.get("snap") else f
            h, w = q.rgb.shape[0] // rows, q.rgb.shape[1] // cols
            pick = lambda img, i: img[i // cols * h:i // cols * h + h, i % cols * w:i % cols * w + w]      # noqa: E731
            i, j = int(f), min(int(f) + 1, many - 1)
            n.rgb, n.al = (pick(v, i) * (1.0 - f + i) + pick(v, j) * (f - i) for v in (q.rgb, q.al))
            n.kind = "pic"
        on = curve(q.more["on"], p)[0] if "on" in q.more else 1.0
        if on <= 0.0:
            continue
        n.rgb = n.rgb * on
        if n.kind != "light":
            n.al = (np.ones(n.rgb.shape[:2] + (1,), np.float32) if n.al is None else n.al) * on
        if "go" in q.more:
            dx, dy = curve(q.more["go"], p)
            n.at = [q.at[0] + dx, q.at[1] + dy]
        out.append(n)
    return out


def disposal_extract() -> list[Pic]:
    look = {**NIGHT, "exposure": 1.95, "halo": 0.16}
    desk, thing, eye, bare = (Raw("disposal_extract", n) for n in ("desk", "thing", "eye", "bare"))
    c = desk.c * desk.al
    pics = [Pic("desk", desk, bake.tone(c + glare(c, desk.scale, look), look), None, "near", quality=80)]
    # 뚜껑이 작업대에 드리운 그늘. 뚜껑이 있을 때와 없을 때의 빛을 견준 검은 그림이다
    dim, x, y = [], *bare.grid()
    edge = (ramp(x - bare.x, 0.0, 24.0) * ramp(bare.x + bare.w / bare.scale - x, 0.0, 30.0) * ramp(bare.y + bare.h / bare.scale - y, 0.0, 30.0))[..., None]
    soft = lambda r: bake.tone(cv2.GaussianBlur(r.c, (0, 0), 0.7), look) @ bake.LUM      # noqa: E731
    lit = np.maximum(soft(bare), 1e-3)
    for i in range(SHUT + 1):
        r = Raw("disposal_extract", f"s{i:02d}")
        al = np.clip((1.0 - soft(r) / lit - 0.02) / 0.98, 0.0, 1.0)[..., None].astype(np.float32) * edge
        dim.append(Pic("", r, np.zeros(al.shape[:2] + (3,), np.float32), al, "near", quality=60))
    reel = [[0.0, 0.0], [0.04, 0.0], [0.45, 7.0], [0.78, SHUT - 4.0], [0.86, SHUT - 4.0], [0.97, SHUT], [1.0, SHUT]]
    pics.append(film("shade", dim, 6, reel))
    pics.append(cut_out("thing", thing, look, quality=86, on=[[0.0, 1.0], [0.06, 1.0], [0.07, 0.0]]))
    glow = eyes("disposal_extract", thing.c * thing.al, thing, look)
    glow.more["on"] = [[0.0, 1.0], [0.04, 0.0]]
    pics.append(glow)
    pics.append(film("lid", [cut_out("", Raw("disposal_extract", f"f{i:02d}"), look, quality=74) for i in range(SHUT + 1)], 6, reel, on=[[0.0, 0.0], [0.04, 1.0]]))
    return pics


FLAME = (290, 150)                                                  # 소각로의 불길 한 장의 크기(px)
PYRE = (120, 168)                                                   # 결말의 드럼통에서 솟는 불 한 장의 크기(px)
LOOP = 48                                                          # 불길의 장수. 초당 24장으로 돌고 끝과 처음이 이어진다


def flames(what: str = "kiln") -> np.ndarray:
    """불길의 그림들(빛의 세기). kiln 은 소각로, drum 은 드럼통이다. 푸는 데 몇 초가 걸리므로 날것 옆에 담아 둔다"""
    to = acts.raw_dir("end_destroy_hi" if what == "drum" else "disposal_destroy") / "flames.npy"
    if not to.exists() or to.stat().st_mtime < Path(burn.__file__).stat().st_mtime:
        np.save(to, (burn.pyre(*PYRE, LOOP) if what == "drum" else burn.reel(*FLAME, LOOP, burn.SEED)).astype(np.float16))
    return np.load(to).astype(np.float32)


class Blaze:
    """돌고 도는 불길 한 겹. 판에는 빛의 세기만 있고 색과 높이는 게임의 셰이더(flame_film.gdshader)가 정한다. at 은 밑의 가운데다.
    rise 는 [누르는 정도, 타오른 정도]의 목록, lag 는 몇 장 어긋나게 시작하는가, how 는 셰이더에 줄 값이다. src 를 적으면 그 이름의 판을 함께 쓴다.
    what 은 어느 불을 담는가(flames 참고)"""
    al = None
    quality = 66

    def __init__(self, name: str, at: tuple[float, float], size: tuple[float, float], rise: list, lag: int = 0, src: str = "", what: str = "kiln", **how):
        self.name, self.layer, self.kind, self.src, self.what = name, "near", "flame", src, what
        self.at, self.size = [at[0] - size[0] * 0.5, at[1] - size[1]], list(size)
        self.more = {"film": [8, LOOP // 8, LOOP], "fps": 24.0, "lag": lag, "rise": rise, "how": how, **({"src": src} if src else {})}
        self.rgb = None
        if not src:
            w, h = PYRE if what == "drum" else FLAME
            sheet = np.zeros((h * (LOOP // 8), w * 8), np.float32)
            for i, f in enumerate(flames(what)):
                sheet[i // 8 * h:i // 8 * h + h, i % 8 * w:i % 8 * w + w] = f / burn.TOP
            self.rgb = np.repeat(sheet[..., None], 3, 2)

    def still(self, p: float, t: float) -> Pic | None:
        up = curve(self.more["rise"], p)[0]
        if up <= 0.0:
            return None
        e = flames(self.what)[int(t * 24.0 + self.more["lag"]) % LOOP]
        w, h = round(self.size[0]), round(self.size[1])
        n = Pic.__new__(Pic)
        n.__dict__.update(self.__dict__)
        n.rgb, n.al = burn.paint(cv2.resize(e, (w, h), interpolation=cv2.INTER_LINEAR), up, **{k: v for k, v in self.more["how"].items() if not k.startswith("climb")})
        n.kind = "pic"
        return n


def disposal_destroy() -> list[Pic]:
    look = {**NIGHT, "exposure": 1.8, "halo": 0.16}
    raw = {n: Raw("disposal_destroy", n) for n in ("inside0", "inside1", "rack0", "rack1", "drive0", "drive1", "drive2", "front0", "front1", "eye")}
    raw["drive1"].c = raw["drive1"].c * 0.62                       # 다 그을린 드라이브. 등진 불길보다 훨씬 어두워야 모습이 남는다
    lit = {"on": [[0.0, 0.0], [0.15, 0.0], [0.90, 1.0]], "shiver": [0.13, 7.5]}      # 불길이 둘레를 비추는 정도. 불길을 따라 일렁인다
    pics = []
    for n, on in (("inside0", {}), ("inside1", lit)):
        r = raw[n]
        c = r.c * r.al
        # 뜨거운 공기 너머라 벽이 아른거린다. 숯 가까운 아래쪽이 가장 많이 흔들린다
        pics.append(Pic(n, r, bake.tone(c + glare(c, r.scale, look), look), None, "near", quality=82, haze=[0.9, 40.0, 210.0, 46.0], **on))
    # 드라이브 뒤에서 두 겹이 오르고 앞에서 한 겹이 낮게 핥는다. 불길을 등진 드라이브가 검은 모습으로 끝까지 보인다
    pics.append(Blaze("blaze", (640.0, 408.0), (600.0, 272.0), [[0.0, 0.0], [0.10, 0.0], [0.92, 1.0]]))
    pics.append(Blaze("mid", (632.0, 412.0), (560.0, 250.0), [[0.0, 0.0], [0.18, 0.0], [1.0, 1.0]], 21, "blaze", flip=1.0))
    # 앞쪽의 쇠살은 뒤의 불길을 가리고, 맨 앞의 가로보는 앞의 불길도 가린다
    _, y = raw["rack0"].grid()
    for part, keep in (("rack", 1.0 - ramp(y, 393.0, 397.0)), ("beam", ramp(y, 393.0, 397.0))):
        some = []
        for i, on in ((0, {}), (1, lit)):
            r = Raw("disposal_destroy", f"rack{i}")
            r.al = r.al * keep[..., None]
            some.append(cut_out(f"{part}{i}", r, look, shine=False, quality=78, **on))
        if part == "rack":
            pics += some
        else:
            beam = some
    for n, on in (("drive0", None), ("drive2", [[0.0, 0.0], [0.24, 0.0], [0.60, 1.0]]), ("drive1", [[0.0, 0.0], [0.56, 0.0], [0.96, 1.0]])):
        pics.append(cut_out(n, raw[n], look, quality=86, **({"on": on} if on else {})))
    glow = eyes("disposal_destroy", raw["drive0"].c, raw["drive0"], look)
    del glow.more["wave"]                                          # 여기서는 숨을 쉬지 못하고 가늘게 떤다. 불이 닿으면 떨림이 멎고 천천히 꺼진다
    glow.more.update(shiver=[0.30, 5.0], on=[[0.0, 1.0], [0.30, 1.0], [0.70, 0.62], [1.0, 0.34], [1.55, 0.0]])
    pics.append(glow)
    pics.append(Blaze("lick", (640.0, 428.0), (600.0, 190.0), [[0.0, 0.0], [0.34, 0.0], [1.0, 0.92]], 11, "blaze", flip=1.0, spare_x=0.5, spare_w=0.17, spare=0.40))
    pics += beam
    for n, on in (("front0", {}), ("front1", lit)):
        pics.append(cut_out(n, raw[n], look, quality=80, **on))
    return pics


def disposal_conceal() -> list[Pic]:
    look = {**NIGHT, "exposure": 1.9, "halo": 0.14}
    raw = {n: Raw("disposal_conceal", n) for n in ("chest", "mouth", "drive", "eye", "pouch0", "pouch1", "lip", "thru", "hand", "palm")}
    # 손이 와서 덮고(0 ~ 0.42), 드라이브와 함께 내려간다(0.42 ~ 0.86)
    down = [[0.0, 0.0, 0.0], [0.42, 0.0, 0.0], [0.86, 0.0, TUCK]]
    reach = [[0.0, -300.0, 150.0], [0.18, -170.0, 40.0], [0.42, 0.0, -TUCK], [0.86, 0.0, 0.0]]
    hide = [[0.0, 1.0], [0.42, 1.0], [0.56, 0.0]]
    chest = raw["chest"]
    c = chest.c * chest.al
    pics = [Pic("chest", chest, bake.tone(c + glare(c, chest.scale, look), look), None, "near", quality=80)]
    pics.append(cut_out("mouth", raw["mouth"], look, quality=80, on=[[0.0, 0.0], [0.42, 0.0], [0.70, 1.0]]))
    pics.append(cut_out("drive", raw["drive"], look, quality=86, go=down, on=[[0.0, 1.0], [0.84, 1.0], [0.86, 0.0]]))
    glow = eyes("disposal_conceal", c, chest, look)
    glow.more.update(go=down, on=hide)
    pics.append(glow)
    pics.append(cut_out("pouch0", raw["pouch0"], look, quality=82))
    pics.append(cut_out("pouch1", raw["pouch1"], look, quality=82, on=[[0.0, 0.0], [0.45, 0.0], [0.84, 1.0]]))
    under = raw["pouch0"].c * raw["pouch0"].al
    lip = raw["lip"]
    pics.append(Pic("lip", lip, over_light(cv2.GaussianBlur(lip.c * lip.al, (0, 0), 0.7), raw["pouch0"].onto(lip, under), look), None, "near", "light", 85, wave=BREATH, on=hide))
    thru = raw["thru"]
    lit = cv2.GaussianBlur(thru.c * thru.al, (0, 0), 0.7)
    pics.append(Pic("thru", thru, over_light(lit, raw["pouch1"].onto(thru, raw["pouch1"].c * raw["pouch1"].al), look), None, "near", "light", 85, wave=BREATH, on=[[0.0, 0.0], [0.60, 0.0], [0.86, 1.0]]))
    hand = raw["hand"]
    _, y = hand.grid()
    hand.al = hand.al * ramp(hand.y + hand.h / hand.scale - y, 2.0, 74.0)[..., None]      # 손을 올릴 때 소매의 밑동이 잘려 보이지 않게 아래를 지운다
    al = cv2.GaussianBlur(hand.al[..., 0], (0, 0), 7.0 * hand.scale)
    far = cv2.GaussianBlur(hand.al[..., 0], (0, 0), 24.0 * hand.scale)
    move = np.float32([[1, 0, 12.0 * hand.scale], [0, 1, 17.0 * hand.scale]])
    al = 0.62 * cv2.warpAffine(al, move, al.shape[::-1], borderMode=cv2.BORDER_REPLICATE) + 0.26 * cv2.warpAffine(far, move, al.shape[::-1], borderMode=cv2.BORDER_REPLICATE)
    pics.append(Pic("shade", hand, np.zeros(al.shape + (3,), np.float32), al[..., None], "near", quality=60, scale=0.5, go=reach))
    pics.append(cut_out("hand", hand, look, quality=84, go=reach))
    palm = raw["palm"]
    pics.append(Pic("palm", palm, over_light(cv2.GaussianBlur(palm.c * palm.al, (0, 0), 0.7), hand.onto(palm, hand.c * hand.al), look), None, "near", "light", 85, wave=BREATH,
        go=reach, on=[[0.0, 0.0], [0.30, 0.0], [0.46, 1.0], [0.60, 0.8], [0.86, 0.6]]))
    return pics


def disposal_leave() -> list[Pic]:
    look = {**NIGHT, "exposure": 1.95, "cool": [0.95, 0.98, 1.07], "warm": [0.99, 1.0, 1.01]}
    raw = {n: Raw("disposal_leave", n) for n in ("all", "door", "lamp", "cone", "eye")}

    def corridor(r: Raw) -> np.ndarray:                            # 문밖의 복도. 끝의 벽과 바닥이 만나는 줄이 있어야 요원이 땅을 딛는다
        _, y = r.grid()
        v = 0.62 + 0.34 * ramp(y, 206.0, 366.0)
        v = np.where(y > 367.0, 0.70 - 0.24 * ramp(y, 367.0, 402.0), v)
        return (rgb(0.30, 0.355, 0.44) * v[..., None]).astype(np.float32)

    base, door, lamp = raw["all"], raw["door"], raw["lamp"]
    dark = base.c * base.al
    pics = [Pic("all", base, bake.tone(dark, look), None, "near", quality=80)]
    sun = door.c * door.al
    sun = sun + glare(sun + corridor(door) * (1.0 - door.al), door.scale, look)
    pics.append(Pic("door", door, over_light(sun, base.onto(door, dark), look), None, "near", "light", 82, on=[[0.0, 1.0], [0.44, 1.0], [0.70, 0.52], [0.93, 0.0]]))
    under = dark + soft_onto(door, sun, lamp)
    top = lamp.c * lamp.al + 0.8 * soft_onto(raw["cone"], cv2.GaussianBlur(raw["cone"].c, (0, 0), 1.4), lamp)
    top = top + glare(top, lamp.scale, look)
    pics.append(Pic("lamp", lamp, over_light(top, under, look), None, "near", "light", 82,
        on=[[0.0, 1.0], [0.10, 1.0], [0.12, 0.30], [0.15, 0.92], [0.24, 0.92], [0.26, 0.12], [0.29, 0.62], [0.34, 0.0]]))
    shots = []
    for i in range(GONE + 1):
        r = Raw("disposal_leave", f"w{i:02d}")
        x, y = r.grid()
        c = r.c * r.al + corridor(r) * (1.0 - r.al)
        al = (ramp(x, 210.0, 213.0) * ramp(320.0 - x, 0.0, 3.0) * ramp(y, 204.0, 207.0) * ramp(402.0 - y, 0.0, 3.0))[..., None].astype(np.float32)
        shots.append(Pic("", r, bake.tone(c, look) * al, al, "near", quality=80))
    pics.append(film("walk", shots, 8, [[0.0, 0.0], [0.06, 0.0], [1.0, float(GONE)]]))
    glow = eyes("disposal_leave", under + top, lamp, look)
    glow.more["on"] = [[0.0, 1.0], [0.34, 1.15], [0.93, 1.35]]
    pics.append(glow)
    return pics


CORE = {**NIGHT, "exposure": 1.95, "cool": [0.95, 0.98, 1.07], "warm": [0.99, 1.0, 1.01]}      # 마지막 복도의 끝 방


def core_end() -> list[Pic]:
    """마지막 복도의 끝. 등이 켜지기 전에는 드라이브의 틈에서 새는 빛만 보인다(scripts/gfx/CoreEnd.gd).
    드라이브를 뽑아 들므로 방과 빈 받침, 드라이브, 그 아래를 앞에서 무는 턱, 드라이브가 내는 빛을 따로 담는다"""
    look = CORE
    hall, near, cone, lip, drive, eye, pool, pool_lip, shut = (Raw("core_end", n) for n in ("hall", "near", "cone", "lip", "drive", "eye", "pool", "pool_lip", "shut"))
    air = 0.8 * cv2.GaussianBlur(cone.c, (0, 0), 1.4)
    c = hall.c * hall.al + soft_onto(cone, air, hall)
    c = c + glare(c, hall.scale, look)
    x, y = hall.grid()
    # 구운 데가 끝나는 가장자리는 어둠에 묻는다. 옆으로 긴 화면에서 그림의 끝이 드러나지 않는다
    edge = (ramp(x, -404.0, -230.0) * ramp(1684.0 - x, 0.0, 174.0) * ramp(826.0 - y, 0.0, 50.0))[..., None].astype(np.float32)
    lit = [[0.0, 0.0], [1.0, 1.0]]
    pics = [Pic("hall", hall, bake.tone(c, look) * edge, None, "room", quality=80, on=lit)]
    for r in (near, lip, drive):
        r.c = r.c + soft_onto(cone, air, r)
    pics.append(cut_out("stand", near, look, "room", shine=False, quality=88, on=lit))
    # 꽂힌 드라이브가 받침에 드리운 그늘. 뽑으면 걷힌다
    bare = bake.tone(near.onto(shut, near.c), look) @ bake.LUM
    dark = bake.tone(shut.c + soft_onto(cone, air, shut), look) @ bake.LUM
    al = np.clip((1.0 - dark / np.maximum(bare, 1e-3) - 0.03) / 0.97, 0.0, 1.0)[..., None].astype(np.float32) * shut.al
    pics.append(Pic("shade", shut, np.zeros(al.shape[:2] + (3,), np.float32), al, "shade", quality=70, on=lit))
    pics.append(cut_out("drive", drive, look, "card", shine=False, quality=90, on=lit))
    pics.append(cut_out("lip", lip, look, "lip", shine=False, quality=88, on=lit))
    # 드라이브의 표시등 열다섯 개가 내는 빛. 등은 드라이브와 함께 움직이고, 받침에 떨어진 빛은 그 자리에 남는다
    seam = cv2.GaussianBlur(eye.c * eye.al, (0, 0), 0.5)
    pics.append(Pic("thread", eye, over_light(seam, drive.c * drive.al, look), None, "thread", "light", 90, wave=BREATH, on=lit))
    pics.append(halo(eye, drive, look))
    for name, r, under, layer in (("pool", pool, near, "pool"), ("pool_lip", pool_lip, lip, "pool_lip")):
        x, y = r.grid()
        soft = ramp(x - r.x, 0.0, 50.0) * ramp(r.x + r.w / r.scale - x, 0.0, 50.0) * ramp(y - r.y, 0.0, 40.0) * ramp(r.y + r.h / r.scale - y, 0.0, 40.0) if name == "pool" else np.ones((r.h, r.w), np.float32)
        pics.append(Pic(name, r, over_light(cv2.GaussianBlur(r.c * r.al, (0, 0), 0.7), under.onto(r, under.c * under.al), look) * soft[..., None], None, layer, "light", 85, wave=BREATH, on=lit))
    return pics


def halo(eye: Raw, drive: Raw, look: dict) -> Pic:
    """드라이브의 틈 둘레의 공기에 번진 빛. 판 밖까지 나가므로 넓게 잡아 성기게 담는다"""
    r = Raw.__new__(Raw)
    r.dir, r.name = eye.dir, "halo"
    r.x, r.y, r.scale = CARD[0] - 150.0, CARD[1] - 130.0, 1.0
    r.w, r.h = CARD[2] + 300, CARD[3] + 260
    k = r.scale / eye.scale
    small = cv2.resize(np.minimum(eye.c * eye.al, 1.6), (round(eye.w * k), round(eye.h * k)), interpolation=cv2.INTER_AREA)
    c = np.zeros((r.h, r.w, 3), np.float32)
    c[130:130 + small.shape[0], 150:150 + small.shape[1]] = small
    c = sum(cv2.GaussianBlur(c, (0, 0), s) * w for s, w in ((7.0, 0.30), (20.0, 0.34), (46.0, 0.30)))
    x, y = r.grid()
    edge = ramp(x - r.x, 0.0, 60.0) * ramp(r.x + r.w - x, 0.0, 60.0) * ramp(y - r.y, 0.0, 50.0) * ramp(r.y + r.h - y, 0.0, 50.0)
    return Pic("halo", r, over_light(c, np.full_like(c, 0.01), look) * edge[..., None], None, "thread", "light", 85, wave=BREATH, on=[[0.0, 0.0], [1.0, 1.0]])


def core_hand() -> list[Pic]:
    """드라이브를 뽑는 손. 진행(0~1)은 손이 다가와 다 집을 때까지다. 드라이브보다 앞에 온 손가락은 깊이로 갈라 한 번 더 담는다"""
    look = CORE
    held, glow = Raw("core_hand", "held"), Raw("core_hand", "glow")
    step = [[0.0, 0.0], [0.45, 0.0], [1.0, GRAB - 1.0]]
    sharp, soft = [[0.97, 0.0], [1.0, 1.0]], [[0.0, 1.0], [0.999, 1.0], [1.0, 0.0]]

    def fist(name: str) -> Raw:
        """깊이 접힌 주름에서는 광선이 가끔 빗나가 실금이 난다. 주변의 색으로 메운다"""
        r = Raw("core_hand", name)
        n = round(1.5 * r.scale) * 2 + 1
        al = cv2.morphologyEx(r.al[..., 0], cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (n, n)))[..., None]
        near_ = cv2.GaussianBlur(r.c * r.al, (0, 0), 1.2 * r.scale) / np.maximum(cv2.GaussianBlur(r.al[..., 0], (0, 0), 1.2 * r.scale)[..., None], 1e-3)
        hole = ramp(al - r.al, 0.02, 0.20)
        r.c = r.c * (1.0 - hole) + near_ * hole
        r.al = al
        return r

    def front(r: Raw) -> np.ndarray:
        """드라이브의 앞판보다 앞에 있는 몫"""
        z = bake.read(r.dir, r.name, "shape")[..., 3]
        hit = Raw(r.dir.name, r.name).al[..., 0]           # 메운 실금에는 깊이가 없으므로 주변의 깊이를 쓴다
        near_ = cv2.GaussianBlur(z * hit, (0, 0), r.scale) / np.maximum(cv2.GaussianBlur(hit, (0, 0), r.scale), 1e-3)
        return ramp(np.where(hit > 0.9, z, near_), -7.0, -1.0)[..., None].astype(np.float32)      # 드라이브 뒤에 댄 손끝은 -10 까지 나온다

    def crop(p: Pic, box: list[int], scale: float) -> Pic:
        """그림에서 box 만 잘라 낸다"""
        x, y = round((box[0] - p.at[0]) * scale), round((box[1] - p.at[1]) * scale)
        w, h = round(box[2] * scale), round(box[3] * scale)
        p.rgb, p.al = p.rgb[y:y + h, x:x + w], p.al[y:y + h, x:x + w]
        p.at, p.size = [box[0], box[1]], [w / scale, h / scale]
        return p

    frames, tips = [], []
    for i in range(1, GRAB + 1):
        r = fist(f"h{i}")
        whole = cut_out("", r, look, shine=False, quality=80)
        tip = cut_out("", r, look, shine=False, quality=84)
        m = front(r)
        tip.rgb, tip.al = tip.rgb * m, tip.al * m
        if r.scale > 1.5:
            size = (round(r.w * 1.5 / r.scale), round(r.h * 1.5 / r.scale))
            for p in (whole, tip):
                p.rgb, p.al = cv2.resize(p.rgb, size, interpolation=cv2.INTER_AREA), cv2.resize(p.al, size, interpolation=cv2.INTER_AREA)[..., None]
        frames.append(whole)
        tips.append(crop(tip, TIPS, 1.5))
    hand = film("reach", frames, 3, step, on=soft)
    near = film("reach_tips", tips, 3, step, on=soft)
    hand.layer, near.layer = "back", "tips"
    shut = fist(f"h{GRAB}")
    still_ = cut_out("fist", shut, look, "back", shine=False, quality=84, on=sharp)
    tip = cut_out("fist_tips", shut, look, "tips", shine=False, quality=88, on=sharp)
    m = front(shut)
    tip.rgb, tip.al = tip.rgb * m, tip.al * m
    c = cv2.GaussianBlur(glow.c * glow.al, (0, 0), 0.8)
    al = np.clip(held.onto(glow, held.al), 0.0, 1.0)
    if al.ndim == 2:
        al = al[..., None]
    gx, gy = glow.grid()
    inside = ((gx > held.x) & (gx < held.x + held.w / held.scale) & (gy > held.y) & (gy < held.y + held.h / held.scale))[..., None]
    seen = np.maximum(1.0 - al * inside, front(glow))                 # 드라이브에 가린 손가락의 빛은 뺀다
    return [hand, still_, cut_out("held", held, look, "card", shine=False, quality=90, on=[[0.45, 0.0], [0.95, 1.0]]), near, crop(tip, TIPS, shut.scale),
            Pic("shine", glow, over_light(c, shut.onto(glow, shut.c * shut.al), look) * seen, None, "shine", "light", 85, wave=BREATH, on=[[0.45, 0.0], [1.0, 1.0]])]


def beyond(r: Raw, look: dict) -> Pic:
    """하늘과 먼 도시"""
    return Pic("far", r, bake.tone(r.c, look), None, "far", quality=84)


def ahead(name: str, r: Raw, look: dict, under: Raw | None = None, air: Raw | None = None, gain: float = 1.0) -> Pic:
    """땅과 그 위의 모든 것. 안개에 번진 빛(air)은 뒤의 하늘까지 덮으므로 그 몫은 투명한 데에 더해 둔다"""
    pic = cut_out(name, r, look, quality=86)
    if air is not None:
        x, y = air.grid()
        edge = ramp(x - air.x, 0.0, 80.0) * ramp(air.x + air.w / air.scale - x, 0.0, 80.0) * ramp(y - air.y, 0.0, 60.0) * ramp(air.y + air.h / air.scale - y, 0.0, 60.0)
        soft = soft_onto(air, cv2.GaussianBlur(air.c, (0, 0), 1.4) * edge[..., None] * gain, r)
        base = r.c * r.al + (under.onto(r, under.c) * (1.0 - r.al) if under is not None else 0.0)
        pic.rgb = pic.rgb + np.maximum(bake.tone(base + soft, look) - bake.tone(base, look), 0.0)
    return pic


def extract_hi() -> list[Pic]:
    look = {**NIGHT, "exposure": 1.95, "halo": 0.14}
    far, near, beam = (Raw("end_extract_hi", n) for n in ("far", "near", "beam"))
    return [beyond(far, look), ahead("near", near, look, far, beam)]


def extract_lo() -> list[Pic]:
    look = {**NIGHT, "exposure": 1.95, "halo": 0.14}
    far, near = (Raw("end_extract_lo", n) for n in ("far", "near"))
    return [beyond(far, look), ahead("near", near, look)]


def destroy_hi() -> list[Pic]:
    look = {**NIGHT, "exposure": 1.95, "halo": 0.14}
    far, near, thing, drum = (Raw("end_destroy_hi", n) for n in ("far", "near", "drive", "drum"))
    # 불은 드럼통의 테 안에서 솟는다. 불꽃은 게임이 그리므로 그 둘레에 번지는 빛은 따로 얹는다
    air = outside(640.0, 236.0, 240.0, 240.0, 0.5)
    x, y = air.grid()
    d = np.hypot(x - 760.0, (y - 356.0) * 0.86)
    air.c = (rgb(1.0, 0.36, 0.085) * (0.115 / (1.0 + (d / 26.0) ** 2) * ramp(d, 118.0, 30.0))[..., None]).astype(np.float32)
    haze = Pic("haze", air, over_light(air.c, near.onto(air, near.c * near.al), look), None, "near", "light", 85, wave=[0.88, 0.12, 5.6, 0.0])
    # 불길은 소각로의 것과 같은 도구로 푼다. 불티만 예전의 셰이더가 뿌린다
    full = [[0.0, 1.0]]
    return [beyond(far, look), ahead("near", near, look), haze, Blaze("flame", (760.0, 412.0), PYRE, full, what="drum", gain=1.36, cool=0.30, climb=0.036, climb_top=0.072), Fire("ember", (760.0, 411.0), (132.0, 208.0), seed=5.0, wide=0.50, lit=0.0, ember=1.0),
            cut_out("drive", thing, look, quality=90), Blaze("lick", (760.0, 413.0), (116.0, 104.0), [[0.0, 0.40]], 19, "flame", what="drum", flip=1.0, climb=0.036, climb_top=0.072), cut_out("drum", drum, look, quality=88)]


def destroy_lo() -> list[Pic]:
    look = {**NIGHT, "exposure": 1.95, "halo": 0.14}
    far, near = (Raw("end_destroy_lo", n) for n in ("far", "near"))
    sky = beyond(far, look)
    x, y = far.grid()
    sky.rgb = sky.rgb * (1.0 - 0.34 * (1.0 - ramp(x, 200.0, 660.0)) * (1.0 - ramp(y, 130.0, 236.0)))[..., None]      # 제목이 앉는 자리. 아홉 장 가운데 하늘이 가장 밝다
    return [sky, ahead("near", near, look), Fire("smoke", (762.0, 402.0), (300.0, 400.0), seed=2.0, smoke=0.62)]


def conceal_hi() -> list[Pic]:
    look = {**NIGHT, "exposure": 1.95, "halo": 0.15}
    far, near = (Raw("end_conceal_hi", n) for n in ("far", "near"))
    return [beyond(far, look), ahead("near", near, look)]


def conceal_lo() -> list[Pic]:
    look = {**NIGHT, "exposure": 1.95, "halo": 0.15}
    far, near, cone = (Raw("end_conceal_lo", n) for n in ("far", "near", "cone"))
    return [beyond(far, look), ahead("near", near, look, far, cone), eyes("end_conceal_lo", near.c * near.al, near, look, 0.07, 0.7)]


def outside(x: float, y: float, w: float, h: float, scale: float = 1.0) -> Raw:
    """그릴 자리만 있는 빈 그림"""
    r = Raw.__new__(Raw)
    r.x, r.y, r.w, r.h, r.scale = x, y, round(w * scale), round(h * scale), scale
    r.c = np.zeros((r.h, r.w, 3), np.float32)
    r.al = np.ones((r.h, r.w, 1), np.float32)
    return r


def leave_hi() -> list[Pic]:
    """불 켜진 복도로 문이 열린 방에 드라이브가 남아 있다. p 가 1 이 되면 VEIL 이 깨어난다. 틈의 빛이 밝아지고 벽의 카메라에 하늘빛 등이 켜진다"""
    look = {**NIGHT, "exposure": 1.95, "halo": 0.16}
    near, lamp = (Raw("end_leave_hi", n) for n in ("near", "lamp"))
    c = near.c * near.al
    glow = eyes("end_leave_hi", c, near, look, 1.25, 1.5)
    glow.more["on"] = [[0.0, 0.42], [1.0, 1.0]]
    return [Pic("near", near, bake.tone(c + glare(c, near.scale, look), look), None, "near", quality=86), glow,
            Pic("lamp", lamp, over_light(lamp.c * lamp.al, near.onto(lamp, c), look), None, "near", "light", 85, on=[[0.0, 0.0], [0.25, 0.0], [1.0, 1.0]])]


def leave_lo() -> list[Pic]:
    look = {**NIGHT, "exposure": 1.95, "halo": 0.14}
    near, sill = Raw("end_leave_lo", "near"), Raw("end_leave_lo", "sill")
    c = near.c * near.al
    # p 가 0.5 가 되면 문 밑으로 새던 복도의 빛이 꺼지고, 1 이 되면 방까지 어둠에 잠겨 드라이브의 표시등만 남는다
    x, y = sill.grid()
    soft = ramp(x - sill.x, 0.0, 60.0) * ramp(sill.x + sill.w / sill.scale - x, 0.0, 60.0) * ramp(y - sill.y, 0.0, 40.0) * ramp(sill.y + sill.h / sill.scale - y, 0.0, 40.0)
    under = Pic("sill", sill, over_light(sill.c * sill.al + glare(sill.c * sill.al, sill.scale, look), near.onto(sill, c), look) * soft[..., None], None, "near", "light", 88, on=[[0.0, 1.0], [0.3, 0.0]])
    glow = eyes("end_leave_lo", c, near, look, 1.0, 1.3)
    glow.more["wave"] = [0.76, 0.24, 1.25, 0.0]
    glow.more["on"] = [[0.0, 1.0], [0.5, 1.0], [1.0, 0.30]]
    # 자막이 말하는 드라이브의 표시등. 스스로 빛나는 틈도 함께 찍히므로 호박색인 몫만 고른다
    led = Raw("end_leave_lo", "led")
    a = led.c * led.al
    a = 0.6 * a * np.clip((a[..., :1] - a[..., 2:]) / np.maximum(a[..., :1], 1e-4) * 1.6, 0.0, 1.0)
    a = a + sum(cv2.GaussianBlur(np.minimum(a, 6.0), (0, 0), s * led.scale) * w for s, w in ((1.3, 0.9), (4.5, 1.3), (13.0, 1.8)))
    x, y = led.grid()
    edge = ramp(x - led.x, 0.0, 30.0) * ramp(led.x + led.w / led.scale - x, 0.0, 30.0) * ramp(y - led.y, 0.0, 30.0) * ramp(led.y + led.h / led.scale - y, 0.0, 30.0)
    blink = Pic("led", led, over_light(a, near.onto(led, c), look) * edge[..., None], None, "near", "light", 94, wave=[0.5, 0.5, 3.6, 0.0])
    return [Pic("near", near, bake.tone(c + glare(c, near.scale, look), look), None, "near", quality=85, on=[[0.0, 1.0], [0.5, 1.0], [1.0, 0.22]]), under, glow, blink]


def truth() -> list[Pic]:
    look = {**NIGHT, "exposure": 1.95, "halo": 0.18}
    near, eye, own, who = (Raw("end_truth", n) for n in ("near", "eye", "self", "who"))
    eye.c = np.clip(eye.c * eye.al - own.c * own.al, 0.0, None)
    c = near.c * near.al
    x, y = near.grid()
    face = (ramp(np.hypot((x - 720.0) / 86.0, (y - 294.0) / 52.0), 1.0, 0.8))[..., None]      # 두 눈의 가장자리는 어둠으로 번진다
    c = c + (cv2.GaussianBlur(c, (0, 0), 1.9 * near.scale) - c) * face
    c = c * ((1.0 - (1.0 - ramp(x, 400.0, 560.0)) * (1.0 - ramp(y, 128.0, 240.0))) ** 2.2)[..., None]      # 제목이 앉는 자리에서는 끊어진 가닥이 어둠에 잠긴다
    shine = over_light(cv2.GaussianBlur(eye.c * eye.al, (0, 0), 0.7), near.onto(eye, c), look)
    return [Pic("near", near, bake.tone(c + glare(c, near.scale, look), look), None, "near", quality=84), Pic("eye", eye, shine, None, "near", "light", 85, wave=[0.86, 0.14, 1.1, 0.0]),
            shadow("cast", Raw("end_truth", "cast"), Raw("end_truth", "bare"), look=look), cut_out("who", who, look, shine=False, quality=92)]


def rival_old() -> list[Pic]:
    look = {**NIGHT, "exposure": 1.9, "halo": 0.20}
    near, eye, own, who = (Raw("rival_old", n) for n in ("near", "eye", "self", "who"))
    eye.c = np.clip(eye.c * eye.al - own.c * own.al, 0.0, None)
    c = near.c * near.al
    x, y = near.grid()
    face = (ramp(np.hypot((x - 610.0) / 40.0, (y - 216.0) / 58.0), 1.0, 0.7) + ramp(np.hypot((x - 738.0) / 40.0, (y - 250.0) / 34.0), 1.0, 0.7))[..., None]
    c = c + (cv2.GaussianBlur(c, (0, 0), 3.4 * near.scale) - c) * np.clip(face, 0.0, 1.0)
    shine = over_light(cv2.GaussianBlur(eye.c * eye.al, (0, 0), 0.7), near.onto(eye, c), look)
    return [Pic("near", near, bake.tone(c + glare(c, near.scale, look), look), None, "near", quality=84), Pic("eye", eye, shine, None, "near", "light", 85, wave=[0.86, 0.14, 1.1, 0.0]),
            cut_out("who", who, look, shine=False, quality=92)]


def sentinel() -> list[Pic]:
    look = {**NIGHT, "exposure": 2.1, "halo": 0.18}
    near, eye, own, who = (Raw("sentinel", n) for n in ("near", "eye", "self", "who"))
    eye.c = np.clip(eye.c * eye.al - own.c * own.al, 0.0, None)
    c = near.c * near.al
    shine = over_light(cv2.GaussianBlur(eye.c * eye.al, (0, 0), 0.7), near.onto(eye, c), look)
    return [Pic("near", near, bake.tone(c + glare(c, near.scale, look), look), None, "near", quality=84), Pic("eye", eye, shine, None, "near", "light", 85, wave=[0.86, 0.14, 1.1, 0.0]),
            cut_out("who", who, look, shine=False, quality=92)]


MAKE = {"core_end": core_end, "core_hand": core_hand, "sentinel": sentinel, "rival_old": rival_old, "end_truth": truth, "end_conceal_hi": conceal_hi, "end_conceal_lo": conceal_lo, "end_leave_hi": leave_hi, "end_leave_lo": leave_lo, "end_destroy_hi": destroy_hi, "end_destroy_lo": destroy_lo, "drive": drive, "end_extract_hi": extract_hi, "end_extract_lo": extract_lo, "disposal_extract": disposal_extract, "disposal_destroy": disposal_destroy, "disposal_conceal": disposal_conceal, "disposal_leave": disposal_leave}


def cmd_view(a: argparse.Namespace) -> int:
    return acts.show(still(MAKE[a.what](), a.at), a, (232, 132) if a.what == "drive" else (1280, 720))


def home(what: str) -> Path:
    return ROOT / "assets" / ("title" if what in ("drive", "core_end") else "baked/story") / f"{what}.room"      # 꼭 나와야 하는 작은 그림은 pck 에 넣는다


def cmd_pack(a: argparse.Namespace) -> int:
    return acts.bundle(MAKE[a.what](), home(a.what), 45_000 if a.what == "drive" else acts.MOST)


def cmd_tiles(a: argparse.Namespace) -> int:
    """결말 표(scripts/EndingBook.gd)의 작은 그림 아홉. python tools/map_shots.py run <폴더> --scene ui --only ending_tiles 가 찍은 것을 받는다."""
    to = ROOT / "assets/baked/ending_tiles.webp"
    Image.open(a.shot).convert("RGB").save(to, quality=86, method=6)
    print(f"{to.relative_to(ROOT)} {to.stat().st_size} 바이트")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    t = sp.add_parser("tiles")
    t.add_argument("shot")
    t.set_defaults(fn=cmd_tiles)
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
    v.add_argument("--at", type=float, default=0.0, help="누르고 있는 정도(0 ~ 1)")
    v.set_defaults(fn=cmd_view)
    k = sp.add_parser("pack")
    k.add_argument("what", choices=list(PAGES))
    k.set_defaults(fn=cmd_pack)
    a = ap.parse_args()
    return a.fn(a)


if __name__ == "__main__":
    sys.exit(main())
