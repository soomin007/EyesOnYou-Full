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
from acts import ALL, FULL, NIGHT, Pic, Raw, cut_out, flat, glare, over_light, shadow, soft_onto  # noqa: E402,F401
from bake import ROOT  # noqa: E402
from title import BOARD, DOOR0, DOOR1, EYE, EYE2, GLOW, IN0, IN1, LAMP, MOON, RIM, SKY, SWEEP, TREE, YARD, ramp  # noqa: E402,F401

CARD = (928, 528)                                                  # 목표 카드(232x132)의 네 배

# 이름 → (StoryScene.gd 의 page, 눈의 자리(SEEN 과 같다), 굽는 그림들)
PAGES: dict[str, tuple[int, tuple[float, float], list[dict]]] = {
    "drive": (0, (464.0, 264.0), [
        {"name": "card", "box": [0, 0, *CARD], "scale": 0.5, "spp": 256, "see": ["table", "drive"], "lights": LAMP | SKY},
        {"name": "led", "box": [0, 0, *CARD], "scale": 0.25, "spp": 256, "see": ["table", "drive"], "lights": EYE2},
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


MAKE = {"drive": drive}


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
