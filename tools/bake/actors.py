"""인물 부품을 3D 로 굽고 인물마다 파일 하나로 모은다.

    python tools/bake/actors.py agent [--only head,leg] [--draft]     부품을 굽고 다시 모은다(--only 는 그 부품만 새로 굽는다)
    python tools/bake/actors.py agent --pack                          굽지 않고 모으기만 한다
    python tools/bake/actors.py agent --add arm_mg,arm_tube           이 부품만 굽거나(--pack 이면 굽지 않고) 지금 그림의 아래에 붙인다
    python tools/bake/actors.py agent --view <그림.png> [--only leg]  구운 부품을 빛을 비춰 크게 늘어놓은 표

만드는 순서는 셋이다. 부품 모양은 거리 함수로 적혀 있다(sdf.gdshaderinc 가 도구함, *_parts.gdshaderinc 가 부품).
Godot 을 보이지 않는 데스크톱에 띄워 부품마다 색, 법선과 구석 그늘, 광택, 윤곽을 찍는다(PartBake.gd).
찍은 것을 여기서 한 장으로 모으고, 자리표를 scripts/gfx/BakedParts.gd 에 적는다.

인물마다 파일 하나(assets/baked/actors/<인물>.room, 짜임은 roomfile.py)이고 그림 두 장이 들어 있다.
    a   rgb 바탕색, a 윤곽까지의 거리(0.5 가 윤곽, 안쪽이 크다. 1 이 바뀌면 게임 픽셀로 REACH x 2)
    b   rg 법선(화면 기준 x 오른쪽, y 아래), b 광택과 빛, a 구석 그늘
색은 손실 압축으로 담는다. 법선까지 그렇게 담으면 판의 이음매와 리벳이 뭉개지므로 b 는 값을 굵게 끊어 손실 없이 담는다.
빛은 굽지 않는다. 방마다 다른 빛은 assets/shaders/actor_baked.gdshader 가 비춘다.

두 마디 부품(다리, 소매, 장화, 장갑)은 관절을 굽힌 각도마다 한 장씩 있다. 셰이더가 지금 각도에 가장 가까운 장을 고르고
남은 각도만 비튼다. 그래서 무릎 뒤의 주름과 그늘이 굽힌 만큼 달라진다.

걸을 때 가슴이 도는 부품(turns 로 적은 것)은 굽힌 각도 자리에 가슴이 돈 각도를 넣어 돌아간 몸을 몇 장 굽는다. 셰이더가 지금
가슴이 돈 각도(uniform turn)에 가까운 장을 고른다. 자리표에는 장마다 늘어나는 각도에 100 을 더해 적어 굽힌 각도와 가른다.
"""
from __future__ import annotations

import argparse
import io
import json
import math
import os
import re
import sys
import tempfile
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "tools" / "bake"))
import roomfile  # noqa: E402
from hidden_desktop import isolated_env, run_hidden  # noqa: E402

DOTS = 4            # 게임 픽셀 하나에 그림 점 몇 개. 2560x1440 화면(게임 픽셀당 두 점)의 두 배다
REACH = 4.0         # 윤곽에서 이만큼(게임 픽셀)까지의 거리를 적는다. 정예의 빛무리가 이 안에서 번진다
CACHE = ROOT / "build" / "bake" / "actors"
TABLE = ROOT / "scripts" / "gfx" / "BakedParts.gd"


def bends(lo: float, hi: float, n: int) -> list[float]:
    return [math.radians(lo + (hi - lo) * i / max(n - 1, 1)) for i in range(n)]


class Turned(list):
    """가슴이 돈 각도마다 한 장씩 굽는 부품의 각도들."""


def turns(far: float, n: int) -> Turned:
    """먼 쪽 어깨가 앞으로 나온 -far 도에서 보는 쪽 어깨가 앞으로 나온 far 도까지."""
    return Turned(bends(-far, far, n))


# 부품: 이름 -> (셰이더의 부품 이름, 찍을 네모 [왼쪽, 위, 너비, 높이], 굽힌 각도들, 변형)
# 네모는 넉넉히 잡는다. 모을 때 그려진 데까지만 잘라 낸다.
AGENT: dict[str, tuple] = {
    "head": ("AGENT_HEAD", [-9, -15, 18, 19], [0.0], [0, 0, 0, 0]),
    "torso": ("AGENT_TORSO", [-9, -21, 18, 27], turns(28, 5), [0, 0, 0, 0]),
    "core": ("AGENT_CORE", [-1, -17, 11, 11], turns(28, 5), [0, 0, 0, 0]),
    "cowl": ("AGENT_COWL", [-9, -22, 18, 13], [0.0], [0, 0, 0, 0]),
    "belt": ("AGENT_BELT", [-9, -7, 18, 13], [0.0], [0, 0, 0, 0]),
    "leg": ("AGENT_LEG", [-19, -18, 26, 30], bends(0, 150, 16), [0, 0, 0, 0]),
    "leg_far": ("AGENT_LEG", [-19, -18, 26, 30], bends(0, 150, 16), [1, 0, 0, 0]),
    "boot": ("AGENT_BOOT", [-9, -9, 19, 15], bends(-60, 45, 8), [0, 0, 0, 0]),
    "sleeve": ("AGENT_SLEEVE", [-7, -12, 21, 22], bends(-160, -10, 16), [0, 0, 0, 0]),
    "pauldron": ("AGENT_PAULDRON", [-6, -6, 12, 13], [0.0], [0, 0, 0, 0]),
    "pauldron_big": ("AGENT_PAULDRON", [-6, -6, 12, 13], [0.0], [1, 0, 0, 0]),
    "grip": ("AGENT_HAND", [-7, -7, 15, 15], bends(45, 150, 8), [0, 0, 0, 0]),
    "palm": ("AGENT_HAND", [-7, -7, 15, 15], bends(30, 150, 9), [1, 0, 0, 0]),
    "tips": ("AGENT_HAND", [-7, -7, 15, 15], [0.0], [2, 0, 0, 0]),
}
AGENT |= {
    "pack": ("AGENT_PACK", [-14, -18, 20, 17], turns(28, 5), [0, 0, 0, 0]),
    "tail": ("AGENT_TAIL", [-7, -9, 14, 19], [0.0], [0, 0, 0, 0]),
    "frag": ("AGENT_FRAG", [-5, -6, 10, 11], [0.0], [0, 0, 0, 0]),
    "sash": ("AGENT_SASH", [-9, -19, 18, 21], [0.0], [0, 0, 0, 0]),
    "bracer": ("AGENT_PLATE", [-6, -3, 12, 12], [0.0], [0, 0, 0, 0]),
    "cuisse": ("AGENT_PLATE", [-7, -4, 14, 16], [0.0], [1, 0, 0, 0]),
    "cuirass": ("AGENT_PLATE", [-6, -19, 16, 16], [0.0], [2, 0, 0, 0]),
    "casque": ("AGENT_PLATE", [-9, -15, 18, 16], [0.0], [3, 0, 0, 0]),
}
for _g in range(1, 4):
    AGENT[f"jet{_g}"] = ("AGENT_JET", [-9, 1, 13, 15], [0.0], [_g, 0, 0, 0])
    AGENT[f"revive{_g}"] = ("AGENT_REVIVE", [-16, -29, 18, 25], [0.0], [_g, 0, 0, 0])
for _g in range(1, 3):
    AGENT[f"wing{_g}"] = ("AGENT_WING", [-29, -11, 34, 18], [0.0], [_g, 0, 0, 0])
for _fb in range(4):
    for _ms in range(4):
        AGENT[f"gun{_fb}{_ms}"] = ("AGENT_GUN", [-14, -11, 38, 21], [0.0], [_fb, _ms, 0, 0])

# 주워 쓰는 총(scripts/arms). 모양이 다른 파일에 있으면 다섯째 칸에 그 파일을 적는다.
MACHINE_GUN = ("MACHINE_GUN", [-13, -10, 40, 19], [0.0], [0, 0, 0, 0], "gun_parts.gdshaderinc")
LAUNCHER = ("LAUNCHER", [-13, -11, 34, 18], [0.0], [0, 0, 0, 0], "gun_parts.gdshaderinc")
AGENT |= {"arm_mg": MACHINE_GUN, "arm_tube": LAUNCHER, "arm_rifle": ("SNIPER_GUN", [-13, -10, 46, 16], [0.0], [0, 0, 0, 0], "sniper_parts.gdshaderinc")}

GUARD: dict[str, tuple] = {
    "helmet": ("GUARD_HELMET", [-10, -15, 21, 19], [0.0], [0, 0, 0, 0]),
    "torso": ("GUARD_TORSO", [-11, -21, 24, 29], turns(28, 5), [0, 0, 0, 0]),
    "belt": ("GUARD_BELT", [-11, -8, 22, 15], [0.0], [0, 0, 0, 0]),
    "radio": ("GUARD_RADIO", [-15, -27, 18, 25], [0.0], [0, 0, 0, 0]),
    "leg": ("GUARD_LEG", [-19, -17, 27, 29], bends(0, 150, 16), [0, 0, 0, 0]),
    "leg_far": ("GUARD_LEG", [-19, -17, 27, 29], bends(0, 150, 16), [1, 0, 0, 0]),
    "boot": ("GUARD_BOOT", [-10, -10, 21, 17], bends(-60, 45, 8), [0, 0, 0, 0]),
    "sleeve": ("GUARD_SLEEVE", [-7, -12, 21, 22], bends(-160, -10, 16), [0, 0, 0, 0]),
    "pauldron": ("GUARD_PAULDRON", [-8, -8, 16, 16], [0.0], [0, 0, 0, 0]),
    "grip": ("GUARD_HAND", [-7, -7, 15, 15], bends(45, 150, 8), [0, 0, 0, 0]),
    "palm": ("GUARD_HAND", [-7, -7, 15, 15], bends(30, 150, 9), [1, 0, 0, 0]),
    "tips": ("GUARD_HAND", [-7, -7, 15, 15], [0.0], [2, 0, 0, 0]),
    "gun": ("GUARD_GUN", [-13, -10, 33, 21], [0.0], [0, 0, 0, 0]),
}

# 조준병. 정찰병의 부품에서 투구, 어깨판, 총만 크기가 다르다
ACE = {**GUARD, "helmet": ("GUARD_HELMET", [-10, -17, 23, 21], [0.0], [0, 0, 0, 0]), "pauldron": ("GUARD_PAULDRON", [-13, -16, 24, 26], [0.0], [0, 0, 0, 0]),
       "gun": ("GUARD_GUN", [-13, -11, 39, 22], [0.0], [0, 0, 0, 0])}

# 떼로 몰려오는 경비. 투구와 갑옷이 없고, 손과 장화와 허리띠와 총은 정찰병의 것이다
SWARM = {**{k: GUARD[k] for k in ("belt", "boot", "grip", "palm", "tips", "gun")}, "helmet": ("SWARM_HEAD", [-9, -13, 18, 18], [0.0], [0, 0, 0, 0]),
         "torso": ("SWARM_TORSO", [-11, -21, 22, 29], turns(28, 5), [0, 0, 0, 0]), "leg": ("SWARM_LEG", [-19, -17, 27, 29], bends(0, 150, 16), [0, 0, 0, 0]),
         "sleeve": ("SWARM_SLEEVE", [-7, -12, 21, 22], bends(-160, -10, 16), [0, 0, 0, 0])}

# 경비 로봇과 대형 로봇. 두 몸이 한 파일을 함께 쓴다. 이름이 big_ 이나 _plate 인 것은 대형 로봇만 붙인다(GuardRig)
ROBO: dict[str, tuple] = {
    **{k: ("ROBO_HAND", *GUARD[k][1:]) for k in ("grip", "palm", "tips")},
    "gun": ACE["gun"],
    "arm_mg": MACHINE_GUN,
    "helmet": ("ROBO_HEAD", [-10, -17, 20, 21], [0.0], [0, 0, 0, 0]),
    "big_helmet": ("ROBO_HEAD", [-11, -17, 21, 21], [0.0], [1, 0, 0, 0]),
    "torso": ("ROBO_TORSO", [-11, -20, 22, 26], turns(28, 5), [0, 0, 0, 0]),
    "radio": ("ROBO_PACK", [-14, -21, 16, 17], [0.0], [0, 0, 0, 0]),
    "leg": ("ROBO_LEG", [-19, -17, 27, 29], bends(0, 150, 16), [0, 0, 0, 0]),
    "boot": ("ROBO_FOOT", [-10, -10, 20, 17], bends(-60, 45, 8), [0, 0, 0, 0]),
    "sleeve": ("ROBO_ARM", [-7, -12, 21, 22], bends(-160, -10, 16), [0, 0, 0, 0]),
    "pauldron": ("ROBO_SHOULDER", [-7, -6, 14, 12], [0.0], [0, 0, 0, 0]),
    "big_pauldron": ("ROBO_SHOULDER", [-10, -12, 20, 20], [0.0], [1, 0, 0, 0]),
    "chest_plate": ("ROBO_CHEST_PLATE", [-7, -22, 20, 23], turns(28, 5), [0, 0, 0, 0]),
    "shin_plate": ("ROBO_SHIN_PLATE", [-6, -5, 13, 17], [0.0], [0, 0, 0, 0]),
}

# 정찰병 다음에 만든 적은 두 다리가 같은 그림을 쓴다. 먼 쪽 다리는 게임 셰이더가 깊이를 보고 어둡게 한다.
SHIELD: dict[str, tuple] = {
    "helmet": ("SHIELD_HELMET", [-10, -15, 20, 19], [0.0], [0, 0, 0, 0]),
    "torso": ("SHIELD_TORSO", [-12, -22, 24, 29], turns(28, 5), [0, 0, 0, 0]),
    "belt": ("SHIELD_BELT", [-12, -8, 24, 17], [0.0], [0, 0, 0, 0]),
    "leg": ("SHIELD_LEG", [-20, -18, 29, 31], bends(0, 150, 16), [0, 0, 0, 0]),
    "boot": ("SHIELD_BOOT", [-11, -11, 23, 18], bends(-60, 45, 8), [0, 0, 0, 0]),
    "sleeve": ("SHIELD_SLEEVE", [-8, -13, 23, 24], bends(-160, -10, 16), [0, 0, 0, 0]),
    "pauldron": ("SHIELD_PAULDRON", [-9, -9, 18, 18], [0.0], [0, 0, 0, 0]),
    "grip": ("SHIELD_HAND", [-8, -8, 16, 16], bends(30, 150, 8), [0, 0, 0, 0]),
    "baton": ("SHIELD_BATON", [-5, -7, 12, 23], [0.0], [0, 0, 0, 0]),
    "shield": ("SHIELD_PLATE", [-13, -21, 28, 48], bends(14, 90, 8), [0, 0, 0, 0]),       # 각도는 앞면이 보는 쪽으로 돌아선 정도다
}

SNIPER: dict[str, tuple] = {
    "hood": ("SNIPER_HOOD", [-11, -15, 22, 20], [0.0], [0, 0, 0, 0]),
    "torso": ("SNIPER_TORSO", [-11, -18, 21, 25], turns(28, 5), [0, 0, 0, 0]),
    "cape": ("SNIPER_CAPE", [-15, -6, 24, 28], [0.0], [0, 0, 0, 0]),
    "hem": ("SNIPER_HEM", [-12, -19, 24, 24], turns(28, 5), [0, 0, 0, 0]),
    "leg": ("SNIPER_LEG", [-18, -17, 26, 29], bends(0, 150, 16), [0, 0, 0, 0]),
    "boot": ("SNIPER_BOOT", [-10, -10, 21, 17], bends(-60, 60, 9), [0, 0, 0, 0]),
    "sleeve": ("SNIPER_SLEEVE", [-7, -12, 21, 22], bends(-160, -10, 16), [0, 0, 0, 0]),
    "grip": ("SNIPER_HAND", [-7, -7, 15, 15], bends(30, 150, 8), [0, 0, 0, 0]),
    "palm": ("SNIPER_HAND", [-7, -7, 15, 15], bends(30, 150, 8), [1, 0, 0, 0]),
    "tips": ("SNIPER_HAND", [-7, -7, 15, 15], [0.0], [2, 0, 0, 0]),
    "gun": ("SNIPER_GUN", [-13, -10, 46, 16], [0.0], [0, 0, 0, 0]),
}

BOMBER: dict[str, tuple] = {
    "head": ("BOMBER_HEAD", [-9, -13, 21, 18], [0.0], [0, 0, 0, 0]),
    "torso": ("BOMBER_TORSO", [-9, -15, 20, 22], turns(28, 5), [0, 0, 0, 0]),
    "belt": ("BOMBER_BELT", [-9, -7, 19, 12], [0.0], [0, 0, 0, 0]),
    "pack": ("BOMBER_PACK", [-15, -27, 19, 31], [0.0], [0, 0, 0, 0]),
    "leg": ("BOMBER_LEG", [-16, -15, 23, 24], bends(0, 150, 16), [0, 0, 0, 0]),
    "boot": ("BOMBER_BOOT", [-10, -9, 20, 16], bends(-60, 60, 9), [0, 0, 0, 0]),
    "sleeve": ("BOMBER_SLEEVE", [-6, -11, 19, 19], bends(-160, -10, 16), [0, 0, 0, 0]),
    "fist": ("BOMBER_HAND", [-7, -7, 14, 14], bends(0, 170, 9), [0, 0, 0, 0]),
    "open": ("BOMBER_HAND", [-7, -7, 14, 14], bends(0, 60, 3), [3, 0, 0, 0]),
    "switch": ("BOMBER_SWITCH", [-4, -8, 8, 13], [0.0], [0, 0, 0, 0]),
}

GRENADIER: dict[str, tuple] = {
    "helmet": ("GRENADIER_HELMET", [-11, -16, 23, 19], [0.0], [0, 0, 0, 0]),
    "torso": ("GRENADIER_TORSO", [-12, -18, 25, 25], turns(28, 5), [0, 0, 0, 0]),
    "belt": ("GRENADIER_BELT", [-10, -5, 21, 13], [0.0], [0, 0, 0, 0]),
    "collar": ("GRENADIER_COLLAR", [-12, -21, 24, 12], [0.0], [0, 0, 0, 0]),
    "shell": ("GRENADIER_SHELL", [-6, -7, 12, 13], [0.0], [0, 0, 0, 0]),
    "bag": ("GRENADIER_BAG", [-9, -11, 18, 20], [0.0], [0, 0, 0, 0]),
    "leg": ("GRENADIER_LEG", [-19, -18, 27, 30], bends(0, 150, 16), [0, 0, 0, 0]),
    "boot": ("GRENADIER_BOOT", [-12, -11, 25, 20], bends(-60, 60, 9), [0, 0, 0, 0]),
    "sleeve": ("GRENADIER_SLEEVE", [-8, -13, 23, 24], bends(-160, -10, 16), [0, 0, 0, 0]),
    "pauldron": ("GRENADIER_PAULDRON", [-7, -7, 14, 14], [0.0], [0, 0, 0, 0]),
    "cup": ("GRENADIER_HAND", [-7, -4, 9, 15], [0.0], [0, 0, 0, 0]),
    "thumb": ("GRENADIER_HAND", [-5, -5, 10, 11], [0.0], [1, 0, 0, 0]),
    "open": ("GRENADIER_HAND", [-8, -8, 16, 16], bends(0, 60, 3), [3, 0, 0, 0]),
}

CALLER: dict[str, tuple] = {
    "head": ("CALLER_HEAD", [-9, -13, 19, 19], [0.0], [0, 0, 0, 0]),
    "torso": ("CALLER_TORSO", [-8, -17, 17, 22], turns(28, 5), [0, 0, 0, 0]),
    "belt": ("CALLER_BELT", [-9, -4, 18, 10], [0.0], [0, 0, 0, 0]),
    "radio": ("CALLER_RADIO", [-17, -21, 15, 24], [0.0], [0, 0, 0, 0]),
    "whip": ("CALLER_WHIP", [-2, -1, 4, 30], [0.0], [0, 0, 0, 0]),
    "leg": ("CALLER_LEG", [-17, -16, 24, 26], bends(0, 150, 16), [0, 0, 0, 0]),
    "boot": ("CALLER_BOOT", [-10, -9, 20, 16], bends(-60, 60, 9), [0, 0, 0, 0]),
    "sleeve": ("CALLER_SLEEVE", [-6, -11, 19, 19], bends(-160, -10, 16), [0, 0, 0, 0]),
    "fist": ("CALLER_HAND", [-7, -7, 14, 14], bends(0, 170, 9), [0, 0, 0, 0]),
    "open": ("CALLER_HAND", [-7, -7, 14, 14], bends(0, 60, 3), [3, 0, 0, 0]),
    "handset": ("CALLER_HANDSET", [-5, -8, 8, 16], [0.0], [0, 0, 0, 0]),
    "cord": ("CALLER_CORD", [-11, 4, 13, 8], [0.0], [0, 0, 0, 0]),
}

# 등을 돌린 요원(agent_back_parts). 출구로 걸어 들어갈 때만 쓴다. 화면 안쪽으로 30, 60, 90도 돌아선 몸을 a, b, c 로 굽는다.
# 두 마디를 이어 굽지 않고 마디마다 앞으로 들린 각도를 바꿔 가며 굽는다. 덮개와 분사구처럼 마디에 붙은 부품은 그 마디와 같은 각도들을 쓴다.
AWAY = {"a": 30, "b": 60, "c": 90}
# 문에 닿는 자리와 빠르기를 천여 가지로 바꿔 걸려 보고, 실제로 나오는 각도만 남겼다. 사이의 각도는 가까운 장을 돌리고 줄여서 맞춘다.
THIGHS = bends(-32, 80, 5)
SHINS = bends(-98, 14, 5)
SOLES = bends(-10, 56, 4)
UPPERS = bends(-20, 20, 3)
FORES = bends(10, 98, 5)
HOLDS = FORES[2:]         # 총을 든 팔은 늘 굽어 있다
AGENT_BACK: dict[str, tuple] = {}
for _v, _deg in AWAY.items():
    _y = math.radians(_deg)
    AGENT_BACK |= {
        f"trunk_{_v}": ("BACK_TRUNK", [-13, -24, 26, 34], [0.0], [_y, 0, 0, 0]),
        f"head_{_v}": ("BACK_HEAD", [-11, -17, 22, 24], [0.0], [_y, 0, 0, 0]),
        f"casque_{_v}": ("BACK_CASQUE", [-11, -17, 22, 24], [0.0], [_y, 3, 0, 0]),
        f"pack_{_v}": ("BACK_PACK", [-14, -21, 26, 24], [0.0], [_y, 0, 0, 0]),
        f"sash_{_v}": ("BACK_SASH", [-11, -21, 22, 28], [0.0], [_y, 0, 0, 0]),
        f"tail_{_v}": ("BACK_TAIL", [-9, -11, 18, 24], [0.0], [_y, 0, 0, 0]),
        f"frag_{_v}": ("BACK_FRAG", [-5, -6, 10, 12], [0.0], [_y, 0, 0, 0]),
        f"pauldron_{_v}": ("BACK_PAULDRON", [-6, -7, 12, 16], [0.0], [_y, 0, 0, 0]),
        f"pauldron_big_{_v}": ("BACK_PAULDRON", [-6, -7, 12, 16], [0.0], [_y, 1, 0, 0]),
        f"thigh_{_v}": ("BACK_THIGH", [-9, -9, 18, 28], THIGHS, [_y, 1, 0, 0]),
        f"kit_{_v}": ("BACK_KIT", [-9, -9, 18, 28], THIGHS, [_y, 0, 0, 0]),
        f"cuisse_{_v}": ("BACK_CUISSE", [-10, -9, 20, 28], THIGHS, [_y, 1, 0, 0]),
        f"shin_{_v}": ("BACK_SHIN", [-9, -9, 18, 28], SHINS, [_y, 1, 0, 0]),
        f"jet_{_v}": ("BACK_JET", [-11, -12, 22, 32], SHINS, [_y, 2, 0, 0]),
        f"boot_{_v}": ("BACK_BOOT", [-8, -8, 18, 18], SOLES, [_y, 0, 0, 0]),
        f"uarm_{_v}": ("BACK_UARM", [-8, -8, 16, 22], UPPERS, [_y, 0, 0, 0]),
        f"farm_{_v}": ("BACK_FARM", [-9, -9, 18, 26], FORES, [_y, 0, 0, 0]),
        f"bracer_{_v}": ("BACK_BRACER", [-9, -9, 18, 26], HOLDS, [_y, 0, 0, 0]),
    }
    for _g in range(1, 4):
        AGENT_BACK[f"revive{_g}_{_v}"] = ("BACK_REVIVE", [-19, -31, 30, 28], [0.0], [_y, _g, 0, 0])
    for _g in range(1, 3):
        AGENT_BACK[f"wing{_g}_{_v}"] = ("BACK_WING", [-13, -10, 26, 32], [0.0], [_y, _g, 1, 0])
AGENT_BACK |= {
    # 똑바로 등을 돌리면 가슴판은 보이지 않고, 왼쪽 날개는 오른쪽 것을 뒤집은 그림이라야 한다
    "cuirass_a": ("BACK_CUIRASS", [-11, -21, 22, 24], [0.0], [math.radians(30), 2, 0, 0]),
    "cuirass_b": ("BACK_CUIRASS", [-11, -21, 22, 24], [0.0], [math.radians(60), 2, 0, 0]),
    "wing1_far_c": ("BACK_WING", [-13, -10, 26, 32], [0.0], [math.radians(90), 1, -1, 0]),
    "wing2_far_c": ("BACK_WING", [-13, -10, 26, 32], [0.0], [math.radians(90), 2, -1, 0]),
}
# 총은 옆에서 멀어질수록 짧아 보여 겉모습의 차이가 줄어든다. 화력 강화와 다중 사격이 있고 없음만 가른다.
for _n, _v, _fb, _ms in (("gun00_a", 30, 0, 0), ("gun10_a", 30, 3, 0), ("gun01_a", 30, 0, 2), ("gun11_a", 30, 3, 2), ("gun00_b", 60, 0, 0), ("gun11_b", 60, 3, 2), ("gun00_c", 90, 0, 0)):
    AGENT_BACK[_n] = ("BACK_GUN", [-12, -12, 32, 32], [0.0], [math.radians(_v), _fb, _ms, 0])

GRENADIER |= {"arm_tube": LAUNCHER, "grip": ("GRENADIER_HAND", [-9, -9, 19, 19], bends(45, 150, 8), [10, 0, 0, 0]),
    "palm": ("GRENADIER_HAND", [-9, -9, 19, 19], bends(30, 150, 9), [11, 0, 0, 0])}

# 인물을 더할 때는 부품 파일과 부품 표를 하나씩 만들고 여기에 한 줄을 적는다. 끝의 수는 게임 픽셀 하나에 찍을 점 수이고, 적지 않으면 DOTS 다.
# 적은 점 셋으로 찍는다. 2560x1440 에서도 화면 점보다 촘촘해 넷과 구별되지 않고, 그림과 메모리는 절반이 된다. 컷신에서 크게 보는 요원만 넷이다.
ACTORS = {
    "agent": ("agent_parts.gdshaderinc", AGENT),
    "agent_back": ("agent_back_parts.gdshaderinc", AGENT_BACK, 2.5),        # 점 수가 정수가 아니므로 네모의 너비와 높이는 짝수로 적는다
    "guard": ("guard_parts.gdshaderinc", GUARD, 3),
    "ace": ("ace_parts.gdshaderinc", ACE, 3),
    "swarm": ("swarm_parts.gdshaderinc", SWARM, 3),
    "robo": ("robo_parts.gdshaderinc", ROBO, 3),
    "shield": ("shield_parts.gdshaderinc", SHIELD, 3),
    "sniper": ("sniper_parts.gdshaderinc", SNIPER, 3),
    "bomber": ("bomber_parts.gdshaderinc", BOMBER, 3),
    "grenadier": ("grenadier_parts.gdshaderinc", GRENADIER, 3),
    "caller": ("caller_parts.gdshaderinc", CALLER, 3),
}


def plan(actor: str) -> tuple[str, dict[str, tuple], float]:
    """인물의 부품 파일, 부품 표, 점 수."""
    file, parts, *dots = ACTORS[actor]
    return file, parts, dots[0] if dots else DOTS


# 정예의 빛무리는 윤곽에서 3.7픽셀까지 번진다. 부품 표의 네모에 모양이 바싹 붙어 있으면 빛무리가 반듯하게 잘리므로
# 적은 네모를 사방으로 이만큼 넓혀 굽는다. 남는 자리는 cells() 가 잘라 내니 그림은 커지지 않는다.
# 정예가 되지 않는 요원과, machines.py 가 끼워 넣는 기계는 표에 적힌 네모를 그대로 쓴다.
MARGIN = 4.0
WIDENED = frozenset(ACTORS) - {"agent", "agent_back"}
# 윤곽 둘레에 남기는 폭(게임 픽셀). 정예의 빛무리도 VEIL 의 윤곽도 두르지 않는 그림은 테두리와 그늘이 번지는 만큼만 남긴다.
# 이런 그림은 1초 남짓 쓰고 마는 것이기도 해서, 눈에 띄지 않을 만큼 값을 더 굵게 끊고 쓰지 않는 거리는 적지 않는다. 파일이 3분의 1쯤 준다.
SNUG = {"agent_back": 1.9}
DEEP = 1.25               # 셰이더가 읽는 가장 깊은 안쪽 거리(가장자리의 빛)


def frame(actor: str, rect: list[float]) -> list[float]:
    pad = MARGIN if actor in WIDENED else 0.0
    return [rect[0] - pad, rect[1] - pad, rect[2] + pad * 2, rect[3] + pad * 2]


# ── 굽기 ──────────────────────────────────────────────────

def bake(actor: str, only: set[str], draft: bool) -> None:
    file, parts, dots = plan(actor)
    out = CACHE / actor
    out.mkdir(parents=True, exist_ok=True)
    jobs = []
    for name, (part, box, angles, opt, *other) in parts.items():
        if only and name not in only:
            continue
        rect = frame(actor, box)
        for old in out.glob(f"{name}_[0-9][0-9]_*.png"):
            old.unlink()
        jobs.append({"name": name, "file": other[0] if other else file, "part": part, "rect": rect, "dots": [int(rect[2] * dots), int(rect[3] * dots)], "bends": angles,
                     "opt": opt, "fine": 2 if draft else 4, "rays": 12 if draft else 28})
    with tempfile.TemporaryDirectory(prefix="partbake_", ignore_cleanup_errors=True) as td:
        spec = Path(td) / "jobs.json"
        spec.write_text(json.dumps(jobs), encoding="utf-8")
        env = isolated_env(Path(td) / "ud", {"BAKE_JOBS": str(spec).replace("\\", "/"), "BAKE_OUT": str(out).replace("\\", "/")})
        rc, log = run_hidden(["--path", str(ROOT), "--rendering-method", "forward_plus", "--rendering-driver", "vulkan", "--audio-driver", "Dummy",
                              "--windowed", "--resolution", "320x180", "--disable-vsync", "res://tools/bake/part_bake.tscn"], env, 240)
    # 셰이더 예열(ShaderWarm)이 Vulkan 에서 내는 파이프라인 오류는 굽기와 상관없다. 우리 셰이더와 스크립트의 오류만 본다.
    bad = [ln for ln in log.splitlines() if "SHADER ERROR" in ln or "SCRIPT ERROR" in ln or "Parse Error" in ln]
    done = [ln for ln in log.splitlines() if "[BAKE]" in ln]
    print("\n".join(bad[:30] + done))
    if rc != 0 or bad or not done:
        print(log[-3000:] if not bad else "")
        raise SystemExit(1)


# ── 모으기 ────────────────────────────────────────────────

def read(actor: str, name: str, k: int) -> dict[str, np.ndarray]:
    d = CACHE / actor
    return {p: np.asarray(Image.open(d / f"{name}_{k:02d}_{p}.png")) for p in ("col", "nrm", "mat", "cut")}


def reach_of(cut: np.ndarray, dots: float) -> np.ndarray:
    """네 배로 찍은 윤곽에서 거리(게임 픽셀, 안쪽이 양수)를 재고 제 크기로 줄인다."""
    solid = (cut > 127).astype(np.uint8)
    inside = cv2.distanceTransform(solid, cv2.DIST_L2, 5)
    outside = cv2.distanceTransform(1 - solid, cv2.DIST_L2, 5)
    d = np.where(solid > 0, inside - 0.5, 0.5 - outside) / (dots * 4)
    h, w = d.shape
    return d.reshape(h // 4, 4, w // 4, 4).mean((1, 3))


def bleed(img: np.ndarray, known: np.ndarray) -> np.ndarray:
    """윤곽 바깥을 가장 가까운 안쪽 값으로 채운다. 작게 줄일 때 가장자리에 검은 테가 끼지 않는다."""
    if known.all() or not known.any():
        return img
    _, lab = cv2.distanceTransformWithLabels((~known).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
    ys, xs = np.nonzero(known)
    table = np.zeros((lab.max() + 1, img.shape[2]), img.dtype)
    table[lab[ys, xs]] = img[ys, xs]
    return table[lab]


def coarse(ch: np.ndarray, step: int, blur: float = 0.0) -> np.ndarray:
    """눈에 보이지 않는 잔 떨림을 지우고 값을 굵게 끊는다. 손실 없이 실리는 칸은 이 떨림이 파일의 절반을 차지한다."""
    v = ch.astype(np.float32)
    if blur > 0.0:
        v = cv2.GaussianBlur(v, (0, 0), blur)
    return np.clip(np.round(v / step) * step, 0, 255).astype(np.uint8)


def cells(actor: str, only: set[str] | None = None) -> dict[str, dict]:
    _, parts, dots = plan(actor)
    out: dict[str, dict] = {}
    for name, (_, rect, angles, *_) in parts.items():
        if only and name not in only:
            continue
        a_list, b_list, lo, hi = [], [], np.array([10**6] * 2), np.array([-1, -1])
        for k in range(len(angles)):
            raw = read(actor, name, k)
            if raw["cut"].max() < 128:
                raise SystemExit(f"[pack] {name} 의 {k}번째 장이 비어 있다. 모양이 네모 밖에 있거나 거리 함수가 틀렸다")
            near = reach_of(raw["cut"], dots)
            pad = (raw["col"].shape[1] / dots - rect[2]) * 0.5       # 네모를 넓혀 구웠으면 그만큼 물린다
            known = raw["col"][..., 3] > 0
            col = bleed(raw["col"][..., :3], known)
            nrm = bleed(raw["nrm"], known)
            mat = bleed(raw["mat"], known)
            # 광택 한 칸에 빛까지 적는다. 0~0.9 는 광택, 그 위는 스스로 빛나는 정도다.
            shine, glow = mat[..., 0] / 255.0, mat[..., 1] / 255.0
            gloss = np.where(glow > 0.02, 0.92 + 0.08 * glow, np.minimum(shine, 0.90))
            rough = 2 if actor in SNUG else 1
            kept = np.clip(near, -SNUG[actor] - 0.3, DEEP) if actor in SNUG else near
            a = np.dstack([col, coarse(np.clip(127.5 + kept / REACH * 127.5, 0, 255), 2 * rough, 0.7)])
            b = np.dstack([coarse(nrm[..., :2], 4 * rough), coarse(gloss * 255, 3 * rough), coarse(nrm[..., 2], 6 * rough, 0.8)])
            a_list.append(a)
            b_list.append(b)
            ys, xs = np.nonzero(near > -SNUG.get(actor, REACH - 0.6))
            lo = np.minimum(lo, [xs.min(), ys.min()])
            hi = np.maximum(hi, [xs.max() + 1, ys.max() + 1])
        tight = [w for w, hit in (("왼쪽", lo[0] == 0), ("위", lo[1] == 0), ("오른쪽", hi[0] == near.shape[1]), ("아래", hi[1] == near.shape[0])) if hit]
        if tight:
            print(f"[pack] {actor} 의 {name} 은 네모의 {', '.join(tight)}이 좁다. 정예의 빛무리가 거기서 잘린다")
        lo = np.maximum(lo - 1, 0)
        out[name] = {"a": [a[lo[1]:hi[1], lo[0]:hi[0]] for a in a_list], "b": [b[lo[1]:hi[1], lo[0]:hi[0]] for b in b_list],
                     "dots": dots, "at": (float(rect[0] - pad + lo[0] / dots), float(rect[1] - pad + lo[1] / dots)), "size": (int(hi[0] - lo[0]), int(hi[1] - lo[1])),
                     "b0": angles[0], "db": (angles[1] - angles[0] if len(angles) > 1 else 0.0) + (100.0 if isinstance(angles, Turned) else 0.0), "n": len(angles)}
    return out


def place(blocks: list[tuple[str, int, int]], width: int) -> tuple[dict[str, tuple[int, int]], int]:
    """키 큰 것부터 왼쪽 위의 가장 낮은 자리에 놓는다(스카이라인)."""
    sky = [0] * width
    at = {}
    for name, w, h in sorted(blocks, key=lambda b: (-b[2], -b[1])):
        best = None
        x = 0
        while x + w <= width:
            y = max(sky[x:x + w])
            if best is None or y < best[1]:
                best = (x, y)
            x += 4
        if best is None:
            raise SystemExit(f"{name} 이 너비 {width} 에 들어가지 않는다")
        x, y = best
        for i in range(x, x + w):
            sky[i] = y + h
        at[name] = (x, y)
    return at, max(sky)


def webp(sheet: np.ndarray, **how) -> bytes:
    f = io.BytesIO()
    Image.fromarray(sheet).save(f, "WEBP", exact=True, method=6, **how)
    return f.getvalue()


def pack(actor: str) -> dict:
    got = cells(actor)
    best = None
    for width in (512, 768, 1024, 1536, 2048):
        blocks = []
        cols = {}
        for name, c in got.items():
            w, h = c["size"]
            w, h = (w + 3) // 4 * 4, (h + 3) // 4 * 4
            c["cell"] = (w, h)
            # 여러 장짜리는 전체 너비를 넘지 않는 선에서 되도록 네모나게 접는다
            k = min(c["n"], max(1, width // w), max(1, round(math.sqrt(c["n"] * h / w) * 1.35)))
            cols[name] = k
            blocks.append((name, k * w, -(-c["n"] // k) * h))
        try:
            at, height = place(blocks, width)
        except SystemExit:
            continue
        tall = 4 * math.ceil(height / 4)
        if tall <= width * 2 and (best is None or width * tall < best[0]):
            best = (width * tall, width, tall, at, cols)
    _, width, tall, at, cols = best
    side = 64
    tall = -(-tall // side) * side
    sheet_a = np.zeros((tall, width, 4), np.uint8)
    sheet_b = np.zeros((tall, width, 4), np.uint8)
    sheet_b[..., :2] = 128
    sheet_b[..., 3] = 255
    table = {}
    for name, c in got.items():
        x0, y0 = at[name]
        w, h = c["cell"]
        for k in range(c["n"]):
            x, y = x0 + (k % cols[name]) * w, y0 + (k // cols[name]) * h
            ch, cw = c["a"][k].shape[:2]
            sheet_a[y:y + ch, x:x + cw] = c["a"][k]
            sheet_b[y:y + ch, x:x + cw] = c["b"][k]
        table[name] = [x0, y0, w, h, cols[name], c["n"], round(c["at"][0], 3), round(c["at"][1], 3), round(c["b0"], 5), round(c["db"], 5)]
        if c["dots"] != DOTS:
            table[name].append(c["dots"])
    pages = {"a": webp(sheet_a, quality=84 if actor in SNUG else 90, alpha_quality=100), "b": webp(sheet_b, lossless=True, quality=100)}
    size = roomfile.bundle(actor, {}, pages, "actors", True)
    used = sum(c["n"] * c["cell"][0] * c["cell"][1] for c in got.values()) / (width * tall)
    print(f"[pack] {actor} {width}x{tall}, 채운 비율 {used:.0%}, 색 {len(pages['a']) // 1024} + 법선 {len(pages['b']) // 1024} = {size // 1024} KB, "
          f"부품 {len(got)}개 {sum(c['n'] for c in got.values())}장")
    return {"size": [width, tall], "parts": table}


def add(actor: str, names: set[str]) -> dict:
    """새 부품만 지금 그림의 아래에 붙인다. 다른 부품의 찍은 그림이 이 컴퓨터에 없을 때 쓴다. 이미 있던 부품의 점은 그대로 옮긴다."""
    old = read_table()[actor]
    width, tall = old["size"]
    parts = {k: v for k, v in old["parts"].items() if k not in names}
    _, pages = roomfile.read(f"actors/{actor}")
    was = {k: np.asarray(Image.open(io.BytesIO(pages[k])).convert("RGBA")) for k in ("a", "b")}
    floor = max((row[1] + row[3] * -(-row[5] // row[4]) for row in parts.values()), default=0)
    got = cells(actor, names)
    for c in got.values():
        c["cell"] = tuple((v + 3) // 4 * 4 for v in c["size"])
    at, more = place([(n, c["cell"][0] * c["n"], c["cell"][1]) for n, c in got.items()], width)
    side = 64
    high = -(-(floor + more) // side) * side
    sheet_a = np.zeros((high, width, 4), np.uint8)
    sheet_b = np.zeros((high, width, 4), np.uint8)
    sheet_b[..., :2] = 128
    sheet_b[..., 3] = 255
    sheet_a[:floor], sheet_b[:floor] = was["a"][:floor], was["b"][:floor]
    for name, c in got.items():
        w, h = c["cell"]
        x0, y0 = at[name][0], at[name][1] + floor
        for k in range(c["n"]):
            ch, cw = c["a"][k].shape[:2]
            sheet_a[y0:y0 + ch, x0 + k * w:x0 + k * w + cw] = c["a"][k]
            sheet_b[y0:y0 + ch, x0 + k * w:x0 + k * w + cw] = c["b"][k]
        parts[name] = [x0, y0, w, h, c["n"], c["n"], round(c["at"][0], 3), round(c["at"][1], 3), round(c["b0"], 5), round(c["db"], 5)]
        if c["dots"] != DOTS:
            parts[name].append(c["dots"])
    # 색은 한 번 더 손실 압축을 거치므로 처음 모을 때(90)보다 곱게 담는다
    out = {"a": webp(sheet_a, quality=94, alpha_quality=100), "b": webp(sheet_b, lossless=True, quality=100)}
    size = roomfile.bundle(actor, {}, out, "actors", True)
    print(f"[add] {actor} {width}x{tall} -> {width}x{high}, 더한 부품 {', '.join(got)}, {size // 1024} KB")
    return {"size": [width, high], "parts": parts}


def read_table() -> dict[str, dict]:
    """자리표에 이미 적힌 인물들. 구운 부품이 이 컴퓨터에 없어도 다른 인물의 자리를 그대로 남긴다."""
    if not TABLE.exists():
        return {}
    text = TABLE.read_text(encoding="utf-8")
    out = {m[1]: {"size": [int(float(m[2])), int(float(m[3]))], "parts": {}} for m in re.finditer(r'"(\w+)": Vector2\(([\d.]+), ([\d.]+)\)', text)}
    actor = ""
    for ln in text[text.index("const PARTS"):].splitlines():
        if m := re.match(r'\t"(\w+)": \{', ln):
            actor = m[1]
        elif m := re.match(r'\t\t"(\w+)": (\[.*\]),', ln):
            out[actor]["parts"][m[1]] = json.loads(m[2])
    return out


def write_table(done: dict[str, dict]) -> None:
    old = read_table()
    old.update(done)
    ln = ["class_name BakedParts", "", "# 구운 인물 그림의 자리표. tools/bake/actors.py 가 적으므로 손으로 고치지 않는다.",
          "# 부품마다 [그림 속 x, y, 한 장의 너비, 높이, 한 줄에 놓인 장수, 장수, 왼쪽 위 자리 x, y(뼈 기준, 게임 픽셀), 첫 장의 굽힌 각도, 장마다 늘어나는 각도]",
          "# 장마다 늘어나는 각도가 100 을 넘으면 100 을 뺀 값이고, 관절을 굽힌 각도가 아니라 가슴이 돈 각도로 장을 고른다.",
          "# DOTS 와 다르게 찍은 인물의 부품은 끝에 제 점 수를 한 칸 더 적는다.",
          "", f"const DOTS: float = {DOTS}.0        # 게임 픽셀 하나에 그림 점 몇 개", f"const REACH: float = {REACH}       # 윤곽 거리의 범위(게임 픽셀)", ""]
    ln.append("const SIZE: Dictionary = {")
    for actor, d in old.items():
        ln.append(f"\t\"{actor}\": Vector2({d['size'][0]}.0, {d['size'][1]}.0),")
    ln += ["}", "", "const PARTS: Dictionary = {"]
    for actor, d in old.items():
        ln.append(f"\t\"{actor}\": {{")
        for name, row in d["parts"].items():
            ln.append(f"\t\t\"{name}\": {row},")
        ln.append("\t},")
    ln += ["}", ""]
    TABLE.write_text("\n".join(ln), encoding="utf-8", newline="\n")


# ── 보기 ──────────────────────────────────────────────────

def light(a: dict[str, np.ndarray], zoom: int, dots: float) -> Image.Image:
    """부품 하나에 게임과 비슷한 빛을 비춰 본다. 조각을 고칠 때만 쓴다."""
    col = (a["col"][..., :3] / 255.0) ** 2.2
    cov = a["col"][..., 3:] / 255.0
    n = a["nrm"][..., :2] / 127.5 - 1.0
    nz = np.sqrt(np.clip(1.0 - (n ** 2).sum(-1), 0.0, 1.0))
    nn = np.dstack([n, nz])
    ao = a["nrm"][..., 2:] / 255.0
    shine, glow = a["mat"][..., 0:1] / 255.0, a["mat"][..., 1:2] / 255.0
    key = np.array([-0.42, -0.72, 0.55])
    key /= np.linalg.norm(key)
    nl = np.clip((nn @ key)[..., None], 0, 1)
    up = 0.5 - 0.5 * nn[..., 1:2]
    amb = np.array([0.10, 0.12, 0.16]) * (1 - up) + np.array([0.28, 0.34, 0.44]) * up
    half = key + np.array([0, 0, 1.0])
    half /= np.linalg.norm(half)
    power = 4.0 + 120.0 * shine ** 2
    spec = np.clip((nn @ half)[..., None], 0, 1) ** power * (0.03 + 0.8 * shine ** 2)
    c = col * (nl * np.array([2.0, 1.9, 1.75]) * (0.35 + 0.65 * ao) + amb * ao) + spec * ao + col * glow * 1.6
    c = 1.0 - np.exp(-c * 1.15)
    c = c ** (1 / 2.2)
    bg = np.array([0.13, 0.15, 0.18])
    out = c * cov + bg * (1 - cov)
    img = Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8))
    return img.resize((round(img.width * zoom * DOTS / dots), round(img.height * zoom * DOTS / dots)), Image.LANCZOS)


def view(actor: str, only: set[str], path: str, zoom: int, every: int) -> None:
    _, parts, dots = plan(actor)
    shots = []
    for name, (_, _, angles, *_) in parts.items():
        if only and name not in only or not (CACHE / actor / f"{name}_00_col.png").exists():
            continue
        for k in range(0, len(angles), every if len(angles) > 1 else 1):
            shots.append((f"{name} {math.degrees(angles[k]):.0f}" if len(angles) > 1 else name, light(read(actor, name, k), zoom, dots)))
    width, x, y, row, spots = 1600, 0, 0, 0, []
    for label, im in shots:
        if x + im.width > width:
            x, y, row = 0, y + row, 0
        spots.append((x, y, im, label))
        x += im.width
        row = max(row, im.height)
    sheet = Image.new("RGB", (width, y + row), (33, 38, 46))
    from PIL import ImageDraw
    d = ImageDraw.Draw(sheet)
    for x, y, im, label in spots:
        sheet.paste(im, (x, y))
        d.text((x + 4, y + 2), label, fill=(230, 200, 120))
    sheet.save(path)
    print(f"[view] {len(shots)}장 -> {path} {sheet.size}")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("actor", choices=list(ACTORS))
    ap.add_argument("--only", default="")
    ap.add_argument("--draft", action="store_true", help="거칠게 굽는다. 모양을 고치는 동안 쓴다")
    ap.add_argument("--pack", action="store_true", help="굽지 않고 모으기만 한다")
    ap.add_argument("--add", default="", help="이 부품들만 굽고 지금 그림의 아래에 붙인다")
    ap.add_argument("--view", default="", help="구운 부품을 늘어놓은 그림을 만든다(모으지 않는다)")
    ap.add_argument("--zoom", type=int, default=2)
    ap.add_argument("--every", type=int, default=3)
    a = ap.parse_args()
    only = {s for s in a.only.split(",") if s}
    if a.view:
        view(a.actor, only, a.view, a.zoom, a.every)
        return 0
    if a.add:
        names = set(a.add.split(","))
        if not a.pack:
            bake(a.actor, names, a.draft)
        write_table({a.actor: add(a.actor, names)})
        return 0
    if not a.pack:
        bake(a.actor, only, a.draft)
    write_table({a.actor: pack(a.actor)})
    return 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
