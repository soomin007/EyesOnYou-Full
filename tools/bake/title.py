#!/usr/bin/env python3
"""타이틀 화면을 3D 로 지어 굽고 한 묶음으로 만든다.

    python tools/bake/title.py shoot [--only home,agent] [--res 1] [--spp 1]     그림을 굽는다(날것은 BAKE_RAW/title 에)
    python tools/bake/title.py draft home sky,mid,+air:mid,wall,roof,agent 그림.jpg  구운 것을 겹쳐 본다. 자리는 home, menu, doors 이고 + 는 더하는 빛이다
    python tools/bake/title.py pack                                               assets/title/title.room 으로 묶는다
    python tools/bake/title.py pack --only torch                                  그 그림만 바꾸고 나머지는 묶어 둔 것을 그대로 쓴다. torch 는 wall 의 날것도 있어야 한다

난이도를 고르는 벽(night, level, beam2, cast0~4)은 그림자를 드리울 몸이 따로 있다. 몸의 자리와 크기는 CASTS 에 적는다.

    python tools/bake/title.py shoot --only night,level,beam2,calm,ready,aim,aim_up
    python tools/bake/title.py shade                                              경비와 로봇(TitleShade.gd), 옛 VEIL(FinalPose.gd)의 윤곽을 찍는다
    python tools/bake/title.py pack --only night,level,beam2,cast0,cast1,cast2,cast3,cast4

장면은 TitleScene.gd, 굽는 하니스는 TitleBake.gd, 요원을 끼운 추적기는 TitleTracer.gd 다. 게임에서는 scripts/ui/TitleBaked.gd 가 그린다.
"""

from __future__ import annotations

import argparse
import json
import math
import os
import struct
import subprocess
import sys
import tempfile
import time
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import bake  # noqa: E402
from bake import ROOT, isolated_env, run_hidden  # noqa: E402

ARGS = bake.BAKE_ARGS[:-1] + ["res://tools/bake/title_bake.tscn"]

# 빛 묶음. TitleScene.gd 의 G 와 같다
LAMP, SKY, MOON, YARD, GLOW, SWEEP, EYE, EYE2, DOOR0, DOOR1, IN0, IN1, MENU, RIM, TREE, TORCH, BEAM, LEVEL = (1 << i for i in range(18))

HOME, MENU_EYE, DOORS = (640.0, 430.0), (-780.0, 60.0), (-780.0, 706.0)
STILL = SKY | MOON | GLOW

# 굽는 그림. box 는 [왼쪽, 위, 너비, 높이]이고 벽 면(z 0)의 좌표다
SHOTS: list[dict] = [
    {"name": "sky", "eye": HOME, "box": [470, -72, 820, 812], "scale": 1.0, "spp": 24, "see": ["sky"], "lights": 0, "clean": [], "far": 110000.0, "near": 90.0},
    {"name": "mid", "eye": HOME, "box": [470, -72, 820, 900], "scale": 1.5, "see": ["yard", "tank"], "lights": YARD, "fog": 0.00011, "fog_lights": YARD, "far": 26000.0, "near": 90.0, "amb": [0.0040, 0.0060, 0.0095, 0.05]},
    {"name": "air", "eye": HOME, "box": [470, -214, 820, 1042], "scale": 0.5, "spp": 128, "see": ["yard", "tank"], "lights": YARD, "fog": 0.00011, "fog_lights": YARD, "far": 5600.0, "near": 90.0, "air": True},
    {"name": "sweep", "eye": HOME, "box": [550, 120, 350, 540], "scale": 0.75, "spp": 48, "see": ["yard", "tank"], "lights": SWEEP, "far": 9000.0, "near": 90.0, "amb": [0, 0, 0, 0]},
    {"name": "wall", "eye": HOME, "box": [-16, -16, 536, 752], "scale": 1.5, "see": ["wall", "lamp"], "lights": LAMP | SKY | GLOW, "fog": 0.00035, "fog_lights": LAMP},
    {"name": "roof", "eye": HOME, "box": [856, 340, 434, 530], "scale": 1.5, "see": ["roof"], "lights": STILL},
    {"name": "roofy", "eye": HOME, "box": [856, 340, 434, 530], "scale": 1.5, "spp": 128, "see": ["roof"], "lights": YARD, "amb": [0, 0, 0, 0]},
    {"name": "agent", "eye": HOME, "box": [966, 332, 160, 280], "scale": 1.5, "spp": 128, "see": ["agent"], "lights": STILL | YARD | RIM},
    {"name": "back", "eye": HOME, "box": [966, 332, 160, 280], "scale": 1.0, "spp": 128, "see": ["agent"], "lights": SKY | TREE},
    {"name": "torch", "eye": HOME, "box": [-16, 196, 536, 540], "scale": 1.0, "see": ["wall", "lamp"], "lights": TORCH, "amb": [0, 0, 0, 0]},
    {"name": "menu", "eye": MENU_EYE, "box": [-1436, -346, 1312, 752], "scale": 1.5, "see": ["wall", "menu"], "lights": SKY | MENU, "set": {"menu": 1}},
    {"name": "beam", "eye": MENU_EYE, "box": [-1200, -262, 840, 668], "scale": 1.0, "see": ["wall", "menu"], "lights": BEAM, "amb": [0, 0, 0, 0]},
    {"name": "night", "eye": MENU_EYE, "box": [-1436, -346, 1312, 752], "scale": 1.5, "see": ["wall", "menu"], "lights": SKY},
    {"name": "level", "eye": MENU_EYE, "box": [-1000, -346, 876, 752], "scale": 1.5, "see": ["wall", "menu"], "lights": LEVEL, "amb": [0, 0, 0, 0]},
    {"name": "beam2", "eye": MENU_EYE, "box": [-1436, -262, 756, 668], "scale": 0.75, "see": ["wall", "menu"], "lights": BEAM, "amb": [0, 0, 0, 0]},
    # 난이도를 고르는 벽에 그림자로 설 요원. 덮은 정도(윤곽)만 쓴다
    {"name": "calm", "eye": (962.3, 480.0), "box": [822, 270, 300, 340], "scale": 3.0, "spp": 8, "see": ["agent"], "lights": 0, "clean": [], "set": {"shade": 1, "turned": 25}},
    {"name": "ready", "eye": (962.3, 480.0), "box": [822, 270, 300, 340], "scale": 3.0, "spp": 8, "see": ["agent"], "lights": 0, "clean": [], "set": {"shade": 2, "turned": 80}},
    {"name": "aim", "eye": (962.3, 480.0), "box": [822, 270, 300, 340], "scale": 3.0, "spp": 8, "see": ["agent"], "lights": 0, "clean": [], "set": {"shade": 3, "turned": 80}},
    {"name": "aim_up", "eye": (962.3, 480.0), "box": [822, 270, 300, 340], "scale": 3.0, "spp": 8, "see": ["agent"], "lights": 0, "clean": [], "set": {"shade": 4, "turned": 80}},
    {"name": "doors", "eye": DOORS, "box": [-1436, 484, 1462, 752], "scale": 1.5, "see": ["wall", "doors", "street"], "lights": SKY},
    {"name": "door0", "eye": DOORS, "box": [-1436, 540, 860, 696], "scale": 0.6, "see": ["wall", "doors", "street"], "lights": DOOR0, "amb": [0, 0, 0, 0], "fog": 0.00035, "fog_lights": DOOR0},
    {"name": "door1", "eye": DOORS, "box": [-984, 540, 860, 696], "scale": 0.6, "see": ["wall", "doors", "street"], "lights": DOOR1, "amb": [0, 0, 0, 0], "fog": 0.00035, "fog_lights": DOOR1},
    {"name": "core0", "eye": DOORS, "box": [-1120, 584, 220, 330], "scale": 1.5, "spp": 96, "see": ["wall", "doors", "street"], "lights": DOOR0, "amb": [0, 0, 0, 0], "fog": 0.00035, "fog_lights": DOOR0},
    {"name": "core1", "eye": DOORS, "box": [-660, 584, 220, 330], "scale": 1.5, "spp": 96, "see": ["wall", "doors", "street"], "lights": DOOR1, "amb": [0, 0, 0, 0], "fog": 0.00035, "fog_lights": DOOR1},
    {"name": "edge", "eye": HOME, "box": [420, -360, 100, 1586], "scale": 0.5, "see": ["wall"], "lights": LAMP | SKY | GLOW},
    {"name": "fill", "eye": (-500.0, 200.0), "box": [-1500, -360, 2020, 1584], "scale": 0.5, "spp": 48, "see": ["wall", "lamp", "doors", "street", "menu"], "lights": LAMP | SKY | GLOW | MENU, "set": {"menu": 1}},
    {"name": "open0", "eye": DOORS, "box": [-1270, 590, 520, 640], "scale": 1.0, "see": ["wall", "doors", "street"], "lights": SKY | DOOR0 | IN0, "open": 0, "fog": 0.00035, "fog_lights": IN0},
    {"name": "open1", "eye": DOORS, "box": [-810, 590, 520, 640], "scale": 1.0, "see": ["wall", "doors", "street"], "lights": SKY | DOOR1 | IN1, "open": 1, "fog": 0.00035, "fog_lights": IN1},
]


def raw_dir() -> Path:
    d = Path(os.environ.get("BAKE_RAW") or Path(tempfile.gettempdir()) / "eoy_bake") / "title"
    d.mkdir(parents=True, exist_ok=True)
    return d


def cmd_shoot(a: argparse.Namespace) -> int:
    d = raw_dir()
    only = [s for s in (a.only or "").split(",") if s]
    unknown = set(only) - {s["name"] for s in SHOTS}
    if unknown:
        print(f"[title] 그런 그림은 없다: {', '.join(sorted(unknown))}")
        return 2
    Image.new("L", (1024, 512), 0).save(d / "glyphs.png")
    shots = [s for s in SHOTS if not only or s["name"] in only]
    job = {"shots": shots, "res": a.res, "spp": a.spp, "out": str(d).replace("\\", "/"), "glyphs": str(d / "glyphs.png").replace("\\", "/")}
    (d / "job.json").write_text(json.dumps(job), encoding="utf-8")
    t0 = time.time()
    with tempfile.TemporaryDirectory(prefix="title_", ignore_cleanup_errors=True) as td:
        env = isolated_env(Path(td), {"BAKE_JOB": str(d / "job.json").replace("\\", "/")})
        rc, log = run_hidden(ARGS, env, a.timeout)
    if rc != 0 or "[BAKE] DONE" not in log or "SCRIPT ERROR" in log or "[BAKE] FAIL" in log:
        bad = [ln for ln in log.splitlines() if any(k in ln for k in ("SCRIPT ERROR", "Parse Error", "ERROR: ", "at: ", "error:", "[BAKE]"))]
        print("\n".join(list(dict.fromkeys(bad))[:40]) or log[-3000:])
        print(f"[title] 실패 rc={rc}")
        return 1
    print("\n".join(ln for ln in log.splitlines() if ln.startswith("[BAKE]")))
    print(f"[title] {time.time() - t0:.1f}초 -> {d}")
    return 0


LOOK = {"exposure": 1.84, "lift": 0.012, "halo": 0.1, "halo_from": 1.2, "halo_top": 7.0}
AT_DOOR = {**LOOK, "exposure": 9.0}                                # 문은 옥상보다 두 층 아래라 하늘빛이 덜 든다
LOOKS = {n: AT_DOOR for n in ("doors", "door0", "door1", "core0", "core1", "open0", "open1")}

LOGO_AT, CAP = (66.0, 62.0), 66.0                                  # TitleArt.gd 와 같은 값
PAINT = np.array([0.66, 0.655, 0.63], np.float32)                  # 벽에 칠한 흰 칠의 반사율


# ── 제목과 번호 칠하기 ─────────────────────────────────────────

def _arc(c, r, kx, a, b, n):
    return [(c[0] + math.cos(math.pi * (a + (b - a) * i / (n - 1))) * r * kx, c[1] + math.sin(math.pi * (a + (b - a) * i / (n - 1))) * r) for i in range(n)]


def glyph(ch: str, x: float, y: float, u: float) -> tuple[list, float]:
    """TitleArt.gd 의 _glyph 와 같은 글자꼴. ([바깥 윤곽, 도려낼 윤곽...], 너비)"""
    t = u * 0.205
    if ch == "E":
        w = u * 0.62
        p = [(0, 0), (w, 0), (w, t), (t, t), (t, (u - t) / 2), (w * 0.9, (u - t) / 2), (w * 0.9, (u + t) / 2), (t, (u + t) / 2), (t, u - t), (w, u - t), (w, u), (0, u)]
    elif ch == "Y":
        w = u * 0.82
        c = w / 2
        p = [(0, 0), (t * 1.16, 0), (c, u * 0.40), (w - t * 1.16, 0), (w, 0), (c + t / 2, u * 0.60), (c + t / 2, u), (c - t / 2, u), (c - t / 2, u * 0.60)]
    elif ch == "N":
        w = u * 0.76
        p = [(0, 0), (t * 1.12, 0), (w - t, u * 0.66), (w - t, 0), (w, 0), (w, u), (w - t * 1.12, u), (t, u * 0.34), (t, u), (0, u)]
    elif ch == "U":
        w = u * 0.72
        r = w / 2
        p = [(0, 0)] + _arc((r, u - r), r, 1.0, 1.0, 0.0, 40) + [(w, 0), (w - t, 0)] + _arc((r, u - r), r - t, 1.0, 0.0, 1.0, 40) + [(t, 0)]
    elif ch == "O":
        c = (u / 2, u / 2)
        rings = [_arc(c, u / 2, 1.0, 0.0, 2.0, 90), _arc(c, u / 2 - t * 0.86, 1.0, 0.0, 2.0, 90)]
        return [[(x + a, y + b) for a, b in ring] for ring in rings], u
    elif ch == "S":
        w = u * 0.64
        r = (u + t) / 4
        kx = w / 2 / r
        c0, c1 = (w / 2, r), (w / 2, u - r)
        p = _arc(c0, r, kx, -0.20, -1.5, 40) + _arc(c1, r - t, kx * 0.94, -0.5, 0.80, 40) + _arc(c1, r, kx, 0.80, -0.5, 40) + _arc(c0, r - t, kx * 0.94, -1.5, -0.20, 40)
    else:
        return [], u * 0.34
    return [[(x + a, y + b) for a, b in p]], w


def logo_mask(m: dict) -> np.ndarray:
    """벽 그림과 같은 크기의 글자 덮개(0~1)"""
    big = 4
    k = m["scale"] * big
    img = Image.new("L", (m["w"] * big, m["h"] * big), 0)
    d = ImageDraw.Draw(img)
    y = LOGO_AT[1]
    for word, u in (("EYES", CAP * 1.60), ("ON YOU", CAP)):
        x = LOGO_AT[0]
        for ch in word:
            rings, w = glyph(ch, x, y, u)
            for i, ring in enumerate(rings):
                d.polygon([((a - m["x"]) * k, (b - m["y"]) * k) for a, b in ring], fill=0 if i else 255)
            x += w + (u * 0.15 if ch != " " else 0.0)
        y += u + CAP * 0.30
    return np.asarray(img.resize((m["w"], m["h"]), Image.LANCZOS), np.float32) / 255.0


def cloudy(shape: tuple[int, int], size: float, seed: int, octaves: int = 4) -> np.ndarray:
    """0~1 의 얼룩. size 는 가장 큰 얼룩의 크기(화소)"""
    rng = np.random.default_rng(seed)
    out, amp, all_ = np.zeros(shape, np.float32), 1.0, 0.0
    for i in range(octaves):
        s = max(1.0, size / 2 ** i)
        n = rng.random((int(shape[0] / s) + 3, int(shape[1] / s) + 3)).astype(np.float32)
        out += amp * cv2.resize(n, (shape[1], shape[0]), interpolation=cv2.INTER_CUBIC)
        all_ += amp
        amp *= 0.6
    return out / all_


def worn(mask: np.ndarray, base: np.ndarray, scale: float, seed: int, keep: float) -> np.ndarray:
    """오래된 칠이 남은 정도. 콘크리트의 결을 따라 벗겨지고, 가장자리와 낮은 자리부터 먼저 떨어진다. keep 이 클수록 많이 남는다."""
    h, w = mask.shape
    grit = base @ bake.LUM
    grit = np.clip((grit - cv2.GaussianBlur(grit, (0, 0), 7.0 * scale)) / max(1e-4, float(grit.std())), -2.0, 2.0) * 0.045
    n = 0.52 * cloudy((h, w), 34.0 * scale, seed) + 0.48 * cloudy((h, w), 7.0 * scale, seed + 1, 3)
    edge = cv2.GaussianBlur(mask, (0, 0), 2.4 * scale)
    drip = cv2.resize(cloudy((max(2, h // 24), w), 9.0 * scale, seed + 2, 2), (w, h), interpolation=cv2.INTER_LINEAR)
    v = n + grit + 0.10 * np.clip(edge * 2.0 - 1.0, 0.0, 1.0) - 0.10 * np.clip(drip - 0.62, 0.0, 1.0) * 3.0
    cut = 0.50 - keep
    chips = np.clip((v - cut) / 0.030 + 0.5, 0.0, 1.0)
    thin = 0.80 + 0.20 * np.clip((v - cut) / 0.16, 0.0, 1.0)          # 떨어지지 않은 데도 닳아서 밑이 조금 비친다
    return mask * chips * thin


def painted(c: np.ndarray, base: np.ndarray, m: np.ndarray, col: np.ndarray, even: float = 0.0) -> np.ndarray:
    """바탕색을 칠의 색으로 바꾼다. 받는 빛은 그대로이므로 이음매의 그늘과 등의 빛이 칠 위에도 남는다.
    even 은 칠 위에서 등에 가까운 데와 먼 데의 차이를 줄이는 몫이다. 제목의 첫 글자가 어둠에 묻히지 않게 한다."""
    light = c / np.maximum(base, 0.035)
    if even > 0.0:
        l = np.maximum(cv2.GaussianBlur(light @ bake.LUM, (0, 0), 6.0), 1e-4)
        top = float(np.percentile(l[m > 0.5], 85))
        light = light * np.clip((top / l) ** even, 1.0, 2.0)[..., None]
    return c * (1.0 - m[..., None]) + light * col * m[..., None]


def seven(m: dict) -> np.ndarray:
    """저장고의 몸통에 스텐실로 찍은 번호"""
    from PIL import ImageFont
    big = 4
    k = m["scale"] * big
    font = ImageFont.truetype(str(ROOT / "assets/fonts/Pretendard-Regular.otf"), int(134 * k))
    img = Image.new("L", (m["w"] * big, m["h"] * big), 0)
    d = ImageDraw.Draw(img)
    fat = int(4.2 * k)
    l, t, r, b = d.textbbox((0, 0), "7", font=font, stroke_width=fat)
    cx, cy = (724.0 - m["x"]) * k, (393.0 - m["y"]) * k
    d.text((cx - (l + r) / 2, cy - (t + b) / 2), "7", fill=255, font=font, stroke_width=fat)
    for y in (374.0, 416.0):
        d.rectangle((0, (y - m["y"]) * k, m["w"] * big, (y + 3.4 - m["y"]) * k), fill=0)
    return np.asarray(img.resize((m["w"], m["h"]), Image.LANCZOS), np.float32) / 255.0


def meta(name: str) -> dict:
    return json.loads((raw_dir() / f"{name}.json").read_text(encoding="utf-8"))


def lit(name: str) -> tuple[np.ndarray, np.ndarray]:
    """[빛(선형), 덮은 정도]"""
    raw = bake.read(raw_dir(), name, "color")
    return np.maximum(raw[..., :3], 0.0), np.clip(raw[..., 3:4], 0.0, 1.0)


MOON_AT, MOON_R = (1132.0, 118.0), 33.0                            # TitleScene.gd 의 하늘에 적힌 달과 같다


def moonlit(c: np.ndarray, m: dict) -> np.ndarray:
    """구운 달은 납작한 원판이다. 오른쪽 위에서 빛을 받는 둥근 그늘과 달무리를 더하고, 달무리에 묻힐 별을 지운다."""
    x = (m["x"] + (np.arange(m["w"], dtype=np.float32) + 0.5) / m["scale"] - MOON_AT[0]) / MOON_R
    y = (m["y"] + (np.arange(m["h"], dtype=np.float32) + 0.5) / m["scale"] - MOON_AT[1])[:, None] / MOON_R
    r = np.sqrt(x * x + y * y)
    out = ramp(r, 1.05, 1.12)
    sky = cv2.GaussianBlur(c * out[..., None], (0, 0), 14.0) / np.maximum(cv2.GaussianBlur(out, (0, 0), 14.0), 1e-3)[..., None]
    face = 1.0 - ramp(r, 0.92, 0.95)
    disc = cv2.GaussianBlur(c * face[..., None], (0, 0), 1.5) / np.maximum(cv2.GaussianBlur(face, (0, 0), 1.5), 1e-3)[..., None]
    mean = c[r < 0.9].mean(0)
    to = 0.42 * x - 0.30 * y + 0.86 * np.sqrt(np.maximum(1.0 - r * r, 0.0))
    shade = ramp(to, 0.0, 0.62) * (1.0 - ramp(r, 0.985, 1.015))
    past = np.maximum(r - 1.0, 0.0)
    ring = mean * (0.085 * np.exp(-past * 2.2) + 0.030 * np.exp(-past * 0.55))[..., None]
    near = 1.0 - ramp(r, 1.4, 3.2)
    c = c * (1.0 - near[..., None]) + sky * near[..., None]
    return c * (1.0 - shade[..., None]) + 1.22 * disc * shade[..., None] + ring


def finished(name: str) -> tuple[np.ndarray, np.ndarray]:
    """칠까지 마친 빛(선형)과 덮은 정도"""
    c, al = lit(name)
    m = meta(name)
    if name == "wall":
        base = bake.read(raw_dir(), name, "base")[..., :3]
        c = painted(c, base, worn(logo_mask(m), base, m["scale"], 5, 0.155), PAINT, 0.36)
    elif name == "sky":
        c = moonlit(c, m)
    elif name in ("mid", "sweep"):
        base = bake.read(raw_dir(), name, "base")[..., :3]
        c = painted(c, base, worn(seven(m), base, m["scale"], 23, 0.13), PAINT * 0.62)
        c = c * (0.7 if name == "sweep" else 1.0)
    elif name == "roof":
        c = c + 0.34 * lit("roofy")[0]                             # 단지의 등이 거친 바닥에 번진 빛은 얼룩져 보이므로 옅게만 둔다
    elif name == "air":
        # 저장고의 윤곽 바로 바깥이 성긴 화소 때문에 어둡게 파이지 않도록 한 화소 넓힌 뒤 고른다
        c = cv2.GaussianBlur(cv2.dilate(cv2.GaussianBlur(c, (0, 0), 1.2), np.ones((5, 5), np.uint8)), (0, 0), 1.6)
        c = c * 0.4                                                # 하늘은 단지의 빛에 덜 물든다. 다 더하면 밤하늘이 뿌옇게 뜬다
    return c * calm(m, name)[..., None], al


def ramp(v: np.ndarray, a: float, b: float) -> np.ndarray:
    k = np.clip((v - a) / (b - a), 0.0, 1.0)
    return k * k * (3.0 - 2.0 * k)


STREET = 896.0
ON_WALL = ("wall", "edge", "fill", "doors", "door0", "door1", "core0", "core1", "open0", "open1")


def calm(m: dict, name: str) -> np.ndarray:
    """글이 놓이는 데를 가라앉힌다. 메뉴는 제목 아래의 벽에, 모드의 설명은 문 앞의 길에 놓인다."""
    if name not in ON_WALL and name != "roof":
        return np.ones((m["h"], m["w"]), np.float32)
    x = m["x"] + (np.arange(m["w"], dtype=np.float32) + 0.5) / m["scale"]
    y = (m["y"] + (np.arange(m["h"], dtype=np.float32) + 0.5) / m["scale"])[:, None]
    if name == "roof":                                             # 새 소식이 놓이는 옥상 바닥
        text = ramp(x, 890.0, 926.0) * (1.0 - ramp(x, 1190.0, 1250.0)) * ramp(y, 608.0, 636.0) * (1.0 - ramp(y, 682.0, 712.0))
        return (1.0 - 0.55 * text).astype(np.float32)
    wall = 1.0 - 0.55 * ramp(y, 234.0, 278.0) * (1.0 - ramp(x, 436.0, 470.0)) * (1.0 - ramp(y, 520.0, 640.0) * (1.0 - ramp(x, -140.0, -20.0)))
    road = 1.0 - 0.94 * ramp(y, STREET + 22.0, STREET + 78.0) + 0.10 * ramp(y, STREET + 232.0, STREET + 300.0)
    return (wall * road).astype(np.float32)


def light(name: str, on: str) -> np.ndarray:
    """on 그림 위에 더할 빛. 화면 색에서 뺀 값이라 세기 1 로 더하면 함께 구운 것과 같다."""
    m, b = meta(name), meta(on)
    c, _ = finished(name)
    under, _ = finished(on)
    k = m["scale"] / b["scale"]
    x, y = (m["x"] - b["x"]) * m["scale"], (m["y"] - b["y"]) * m["scale"]
    small = cv2.resize(under, (round(b["w"] * k), round(b["h"] * k)), interpolation=cv2.INTER_AREA if k < 1 else cv2.INTER_LINEAR)
    cut = cv2.warpAffine(small, np.array([[1, 0, -x], [0, 1, -y]], np.float32), (m["w"], m["h"]), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    look = LOOKS.get(on, LOOK)
    return np.maximum(bake.tone(cut + c, look) - bake.tone(cut, look), 0.0)


def draft(names: list[str], eye_box: tuple[float, float], scale: float) -> np.ndarray:
    """날것을 자리에 맞춰 겹친 초벌 화면(1280x720 의 scale 배)"""
    out = np.zeros((int(720 * scale), int(1280 * scale), 3), np.float32)
    for n in names:
        add = n.startswith("+")                       # +door0:doors 는 doors 위에 더하는 빛이다
        if add:
            n, on = n[1:].split(":")
            pic = light(n, on)
            al = np.zeros(pic.shape[:2] + (1,), np.float32)
        else:
            c, al = finished(n)
            pic = bake.tone(c, LOOKS.get(n, LOOK)) * al
        m = meta(n)
        k = scale / m["scale"]
        size = (max(1, round(m["w"] * k)), max(1, round(m["h"] * k)))
        how = cv2.INTER_AREA if k < 1.0 else cv2.INTER_CUBIC
        pic, al = cv2.resize(pic, size, interpolation=how), cv2.resize(al, size, interpolation=how)[..., None]
        x, y = round((m["x"] - eye_box[0]) * scale), round((m["y"] - eye_box[1]) * scale)
        x0, y0 = max(0, x), max(0, y)
        x1, y1 = min(out.shape[1], x + size[0]), min(out.shape[0], y + size[1])
        if x1 <= x0 or y1 <= y0:
            continue
        q = (slice(y0 - y, y1 - y), slice(x0 - x, x1 - x))
        out[y0:y1, x0:x1] = out[y0:y1, x0:x1] * (1.0 - al[q]) + pic[q]
    return np.clip(out, 0.0, 1.0)


def cmd_draft(a: argparse.Namespace) -> int:
    at = {"home": (0.0, 0.0), "doors": (-1420.0, 500.0), "menu": (-1420.0, -330.0)}[a.seat]
    img = draft(a.names.split(","), at, a.scale)
    if a.crop:
        x, y, w, h = (float(v) * a.scale for v in a.crop.split(","))
        img = img[int(y):int(y + h), int(x):int(x + w)]
    if a.gain != 1.0:
        img = np.clip(img * a.gain, 0.0, 1.0)
    cv2.imwrite(a.to, (img[..., ::-1] * 255.0 + 0.5).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 92])
    return 0


# ── 난이도를 고르는 벽의 그림자 ───────────────────────────────

# 난이도마다 벽에 서는 몸. [윤곽, 발의 x, 발의 y, 키, 번짐, 짙기, 왼쪽을 보는가]이고 자리와 크기는 1280x720 화면의 px 이다.
# 요원은 언제나 맨 왼쪽에 서서 오른쪽을 본다. 이야기에서만 혼자이고 총이 없다. 뒤에 선 큰 로봇은 벽에서 멀어 더 번지고 옅다.
# 전설 요원에서는 옛 VEIL 이 위에서 내려온다. 서 있는 몸이 아니라서(HANG) 둘째와 셋째 값은 전체의 가운데 x 와 집게 끝의 y 이다.
# 총구와 상대의 머리 사이는 50px 쯤 비운다. 닿으면 한 덩어리로 뭉쳐 누가 무엇을 하는지 읽히지 않는다.
CASTS: list[list[tuple]] = [
    [("calm", 1024, 744, 510, 5.0, 1.0, False)],
    [("ready", 896, 744, 470, 5.0, 1.0, False), ("guard", 1180, 724, 412, 5.0, 1.0, True)],
    [("aim", 860, 744, 450, 5.0, 1.0, False), ("guard_up", 1106, 726, 398, 5.0, 1.0, True), ("guard", 1244, 730, 404, 6.0, 1.0, True)],
    [("giant_up", 1172, 796, 752, 7.0, 0.95, True), ("aim", 852, 744, 404, 4.0, 1.0, False)],
    [("hood", 1022, 508, 514, 6.0, 0.96, False), ("aim_up", 968, 742, 240, 3.0, 1.0, False)],
]
HANG: tuple = ("hood",)
CAST_BOX, CAST_K = (720, 0, 560, 720), 0.5                         # 그림자를 담는 자리(화면)와 배율. 번진 그림자라 반 크기면 넉넉하다


def whole(s: np.ndarray, robot: bool) -> np.ndarray:
    """게임 속 인물은 작게 그리려고 머리가 크고 다리가 짧다. 벽에 크게 드리우면 인형으로 보이므로 사람의 비율로 고친다(TitleScene.gd 의 요원과 같은 비율)."""
    zoom, foot, hip, neck = 10.0, (560.0, 920.0), 25.0, 43.0       # TitleShade.gd 의 ZOOM 과 FOOT, 골반과 목의 높이(게임의 px)
    tall, head = (1.05, 0.95) if robot else (1.14, 0.84)
    y = (1060.0 - np.arange(1100, dtype=np.float32)) / zoom
    x = (np.arange(s.shape[1], dtype=np.float32) - foot[0]) / zoom
    xx, yy = np.meshgrid(x, y)
    yy = np.where(yy < hip * tall, yy / tall, yy - hip * tall + hip)
    k = 1.0 + (1.0 / head - 1.0) * ramp(yy, neck, neck + 2.0)
    yy = np.where(yy > neck, neck + (yy - neck) * k, yy)
    return cv2.remap(s, ((1.0 + (xx - 1.0) * k) * zoom + foot[0]).astype(np.float32), (foot[1] - yy * zoom).astype(np.float32), cv2.INTER_LINEAR, borderValue=0)


def outline(name: str) -> np.ndarray:
    """몸의 윤곽(0~1)"""
    if (raw_dir() / f"{name}.json").exists():
        return lit(name)[1][..., 0]
    s = cv2.imread(str(raw_dir() / f"{name}.png"), cv2.IMREAD_GRAYSCALE).astype(np.float32) / 255.0
    if name in HANG:
        return np.clip((s - 0.3) / 0.4, 0.0, 1.0)
    return whole(np.clip((s - 0.62) / 0.2, 0.0, 1.0), name.startswith("giant"))      # 몸 가장자리의 옅은 그늘을 뺀다


def cast(rows: list[tuple]) -> np.ndarray:
    """벽에 남는 빛의 몫(0 그림자, 1 다 받음)"""
    bx, by, bw, bh = CAST_BOX
    k = CAST_K * 4.0                                               # 크게 얹고 줄인다
    left = np.ones((int(bh * k), int(bw * k)), np.float32)
    for name, x, y, tall, blur, dark, flip in rows:
        s = outline(name)
        rows_ = np.where(s.max(1) > 0.5)[0]
        cols = np.where(s[0 if name in HANG else rows_[-1] - s.shape[0] // 12:rows_[-1]].max(0) > 0.5)[0]
        z = tall / float(rows_[-1] - rows_[0]) * k
        fx, sx = float(cols[0] + cols[-1]) * 0.5, -z if flip else z
        if z < 0.8:
            s = cv2.GaussianBlur(s, (0, 0), 0.5 / z)
        at = np.array([[sx, 0.0, (x - bx) * k - fx * sx], [0.0, z, (y - by) * k - float(rows_[-1]) * z]], np.float32)
        s = cv2.warpAffine(s, at, (left.shape[1], left.shape[0]), flags=cv2.INTER_LINEAR)
        left *= 1.0 - dark * cv2.GaussianBlur(s, (0, 0), blur * k)
    return cv2.resize(left, (int(bw * CAST_K), int(bh * CAST_K)), interpolation=cv2.INTER_AREA)


def cmd_shade(a: argparse.Namespace) -> int:
    """경비와 로봇과 옛 VEIL 의 윤곽을 찍는다. 요원의 윤곽은 shoot --only calm,ready,aim,aim_up 이 만든다."""
    d = raw_dir()
    with tempfile.TemporaryDirectory(prefix="title_", ignore_cleanup_errors=True) as td:
        env = isolated_env(Path(td), {"SHADE_OUT": str(d).replace("\\", "/")})
        rc, log = run_hidden(bake.BAKE_ARGS[:-1] + ["--quit-after", "900", "res://tools/bake/title_shade.tscn"], env, 90)
    if rc != 0 or "[BAKE] DONE" not in log or "SCRIPT ERROR" in log:
        print(log[-3000:])
        return 1
    print("\n".join(ln for ln in log.splitlines() if ln.startswith("[BAKE]")))
    return shade_hood(d)


# 옛 VEIL 은 싸움터에 매달린 모습을 그대로 찍는다. 팔이 매달린 레일(위에서 70px)은 벽에 드리우면 천장처럼 보여서 자르고, 잘린 자리는 화면의 위 끝에 둔다.
HOOD: dict = {"chapter": 0, "hud": False, "takes": [
    {"tag": "rest", "home": True, "put": [560, 596], "alone": True, "shots": [20]},
    {"tag": "hood", "put": [560, 596], "do": [["L", "=global_position", ["v2", 470, 520]], ["R", "=global_position", ["v2", 810, 520]]], "shots": [2]}]}


def shade_hood(d: Path) -> int:
    with tempfile.TemporaryDirectory(prefix="title_", ignore_cleanup_errors=True) as td:
        job = Path(td) / "job.json"
        job.write_text(json.dumps(HOOD), encoding="utf-8")
        rc = subprocess.run([sys.executable, "tools/final_pose.py", str(job), str(Path(td) / "out"), "--size", "2560x1440", "--timeout", "100"], cwd=ROOT).returncode
        if rc != 0:
            return rc
        s = cv2.imread(str(Path(td) / "out" / "hood_002.png"), cv2.IMREAD_UNCHANGED)[..., 3]
    s[:140] = 0
    cv2.imwrite(str(d / "hood.png"), s)
    print("[BAKE] hood")
    return 0


# ── 묶기 ────────────────────────────────────────────────

# 그리는 차례. [이름, 층, 갈래(pic 그림, light 더하는 빛, cast 그 빛을 가리는 그림자), 더할 바탕, 가장자리를 지우는 폭(왼쪽, 위, 오른쪽, 아래), 쓰는 자리, 화질]
SHEET: list[tuple] = [
    ("sky", "far", "pic", "", (0, 0, 0, 0), "home", 97),
    ("mid", "mid", "pic", "", (0, 0, 0, 0), "home", 91),
    ("air", "mid", "light", "mid", (0, 0, 0, 0), "home", 99),
    ("sweep", "mid", "light", "mid", (0, 0, 0, 0), "home", 85),
    ("fill", "near", "pic", "", (0, 0, 0, 0), "way", 71),
    ("edge", "near", "pic", "", (0, 0, 0, 0), "way", 71),
    ("wall", "near", "pic", "", (16, 16, 0, 16), "home", 93),
    ("torch", "near", "light", "wall", (0, 10, 60, 0), "home", 87),
    ("roof", "near", "pic", "", (0, 0, 0, 0), "home", 91),
    ("agent", "near", "pic", "", (0, 0, 0, 0), "home", 97),
    ("menu", "near", "pic", "", (16, 16, 16, 16), "menu", 85),
    ("beam", "near", "light", "menu", (30, 10, 30, 10), "menu", 85),
    ("night", "near", "pic", "", (16, 16, 16, 16), "level", 81),
    ("level", "near", "light", "night", (90, 0, 0, 0), "level", 82),
    ("beam2", "near", "light", "night", (16, 10, 40, 10), "level", 83),
    ("cast0", "", "cast", "", (0, 0, 0, 0), "level", 93),
    ("cast1", "", "cast", "", (0, 0, 0, 0), "level", 93),
    ("cast2", "", "cast", "", (0, 0, 0, 0), "level", 93),
    ("cast3", "", "cast", "", (0, 0, 0, 0), "level", 93),
    ("cast4", "", "cast", "", (0, 0, 0, 0), "level", 93),
    ("doors", "near", "pic", "", (16, 16, 150, 16), "doors", 89),
    ("door0", "near", "light", "doors", (60, 40, 120, 30), "doors", 87),
    ("core0", "near", "light", "doors", (0, 0, 0, 0), "doors", 91),
    ("door1", "near", "light", "doors", (120, 40, 60, 30), "doors", 87),
    ("core1", "near", "light", "doors", (0, 0, 0, 0), "doors", 91),
    ("open0", "near", "pic", "", (70, 40, 70, 60), "doors", 89),
    ("open1", "near", "pic", "", (70, 40, 70, 60), "doors", 89),
    ("back", "", "pic", "", (0, 0, 0, 0), "", 97),
]


def inner(m: dict, core: str, soft: float = 16.0) -> np.ndarray:
    """core 그림이 맡는 몫(0~1). 넓은 빛에서는 이만큼 빼고 촘촘한 빛에서는 이만큼만 남긴다."""
    c = meta(core)
    x = m["x"] + (np.arange(m["w"], dtype=np.float32) + 0.5) / m["scale"] - c["x"]
    y = (m["y"] + (np.arange(m["h"], dtype=np.float32) + 0.5) / m["scale"] - c["y"])[:, None]
    w, h = c["w"] / c["scale"], c["h"] / c["scale"]
    return ramp(np.minimum(x, w - x), 1.0, soft) * ramp(np.minimum(y, h - y), 1.0, soft)


def glare(name: str, c: np.ndarray, al: np.ndarray) -> np.ndarray:
    """전구와 창처럼 아주 밝은 데의 빛이 렌즈에서 번진 만큼(선형)"""
    spill, pad, k = bake.halo(c * al, meta(name)["scale"], LOOK)
    if spill.size == 0:
        return np.zeros_like(c)
    p = int(pad * k)
    return cv2.resize(spill[p:-p, p:-p], (c.shape[1], c.shape[0]), interpolation=cv2.INTER_CUBIC).clip(0.0)


GLARE = ("mid", "wall", "agent")                          # 번짐을 더하는 그림. 투명한 데로 번진 몫은 뒤의 그림에 더해진다


def picture(name: str, kind: str, on: str) -> tuple[np.ndarray, np.ndarray | None]:
    """[화면 색(곱해진 투명도), 투명도]"""
    if kind == "light":
        c = light(name, on)
        if name.startswith("door"):
            c = c * (1.0 - inner(meta(name), "core" + name[-1]))[..., None]
        elif name.startswith("core"):
            c = c * inner(meta(name), name)[..., None]
        return c, None
    c, al = finished(name)
    look = LOOKS.get(name, LOOK)
    spill = glare(name, c, al) if name in GLARE else np.zeros_like(c)
    rgb = bake.tone(c + spill, look)
    if float(al.min()) > 0.985:
        return rgb, None
    return rgb * al + (1.0 - al) * np.maximum(bake.tone(spill, look) - bake.tone(np.zeros_like(c), look), 0.0), al


def cmd_pack(a: argparse.Namespace) -> int:
    out = ROOT / "assets" / "title"
    out.mkdir(parents=True, exist_ok=True)
    pics, blobs, at, files = {}, [], 0, {}
    only = [s for s in a.only.split(",") if s]
    had, had_from, kept = b"", 0, {}
    if only:
        had = (out / "title.room").read_bytes()
        had_from = 8 + struct.unpack("<I", had[4:8])[0]
        kept = json.loads(had[8:had_from].decode("utf-8"))
    for name, layer, kind, on, soft, seat, quality in SHEET:
        if only and name not in only:                              # 묶어 둔 것을 그대로 옮긴다
            a0, n0 = kept["files"][name]
            files[name] = [at, n0]
            blobs.append(had[had_from + a0:had_from + a0 + n0])
            at += n0
            pics[name] = kept["plan"]["pics"][name]
            continue
        if kind == "cast":                                         # 빛의 몫이라 제곱근을 씌우지 않는다
            img = np.repeat(cast(CASTS[int(name[-1])])[..., None], 3, 2)
            m = {"x": CAST_BOX[0] - 1420.0, "y": CAST_BOX[1] - 330.0, "w": img.shape[1], "h": img.shape[0], "scale": CAST_K}
            al = None
        else:
            m = meta(name)
            rgb, al = picture(name, kind, on)
            img = np.sqrt(np.clip(rgb, 0.0, 1.0))                  # 어두운 데의 단계를 아낀다. 셰이더가 제곱해서 되돌린다
        if al is not None:
            img = np.concatenate([img, al], 2)
        blob = bake._webp(img, max(1, quality + a.quality))
        files[name] = [at, len(blob)]
        blobs.append(blob)
        at += len(blob)
        pics[name] = {"at": [m["x"], m["y"]], "size": [m["w"] / m["scale"], m["h"] / m["scale"]], "soft": list(soft), "layer": layer, "kind": kind, "seat": seat}
        print(f"  {name:6s} {m['w']}x{m['h']}  {len(blob) / 1000:.1f} KB{'  투명' if al is not None else ''}")
    head = json.dumps({"files": files, "plan": {"order": [s[0] for s in SHEET], "pics": pics}}, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    head += b" " * (-len(head) % 4)
    body = b"EOYR" + struct.pack("<I", len(head)) + head + b"".join(blobs)
    (out / "title.room").write_bytes(body)
    print(f"[title] {len(SHEET)}장, {len(body) / 1e6:.3f} MB -> {out / 'title.room'}")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    s = sp.add_parser("shoot")
    s.add_argument("--only", default="")
    s.add_argument("--res", type=float, default=1.0)
    s.add_argument("--spp", type=float, default=1.0)
    s.add_argument("--timeout", type=int, default=1500)
    s.set_defaults(fn=cmd_shoot)
    k = sp.add_parser("pack")
    k.add_argument("--quality", type=int, default=0, help="모든 그림의 화질에 더할 값. 크기를 맞출 때 쓴다")
    k.add_argument("--only", default="", help="다시 묶을 그림. 비우면 모두 다시 묶는다")
    k.set_defaults(fn=cmd_pack)
    sp.add_parser("shade").set_defaults(fn=cmd_shade)
    v = sp.add_parser("draft")
    v.add_argument("seat")
    v.add_argument("names")
    v.add_argument("to")
    v.add_argument("--scale", type=float, default=1.0)
    v.add_argument("--crop", default="")
    v.add_argument("--gain", type=float, default=1.0)
    v.set_defaults(fn=cmd_draft)
    a = ap.parse_args()
    return a.fn(a)


if __name__ == "__main__":
    sys.exit(main())
