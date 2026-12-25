#!/usr/bin/env python3
"""막의 첫 그림 다섯 장을 3D 로 지어 굽고 막마다 한 묶음으로 만든다.

    python tools/bake/acts.py shoot 0 [--only near,who] [--res 1] [--spp 1]     막 0(화면에는 1막)의 그림을 굽는다. 날것은 BAKE_RAW/act0 에
    python tools/bake/acts.py view 0 그림.jpg [--none] [--crop x,y,w,h]          구운 것을 게임과 같은 차례로 겹쳐 본다. --none 은 사람이 없는 그림
    python tools/bake/acts.py pack 0                                             막 0 은 assets/title/act0.room, 나머지는 assets/baked/acts/act<번호>.room

장면은 ActsScene.gd, 굽는 하니스는 TitleBake.gd 다. 게임에서는 scripts/ui/BakedSheet.gd 가 그린다.
막 0 은 처음 켠 사람이 곧 보는 그림이라 pck 에 넣고, 나머지는 방의 그림처럼 쓰기 전에 받는다(tools/web_files.py 와 RoomPages.gd).
"""

from __future__ import annotations

import argparse
import json
import os
import struct
import sys
import tempfile
import time
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import bake  # noqa: E402
import roomfile  # noqa: E402
import title  # noqa: E402
from bake import ROOT, isolated_env, run_hidden  # noqa: E402
from title import GLOW, LAMP, MOON, RIM, SKY, SWEEP, YARD, ramp  # noqa: E402,F401

VIEW = [(640.0, 500.0), (720.0, 430.0), (760.0, 400.0), (956.0, 430.0), (900.0, 452.0)]      # ActsScene.gd 의 VIEW 와 같다
ALL = [-24, -24, 1328, 768]                                        # 화면 전체와 흔들리는 폭
NIGHT = {"exposure": 1.84, "lift": 0.012, "halo": 0.1, "halo_from": 1.2, "halo_top": 7.0}
HUB = (720.0 + 248.0 * 1.2, 430.0 - 104.0 * 1.2)                   # 환풍기의 축. 날개는 정면에서 굽는다
FULL = [-2000.0, -1999.0, 1.0, 0.5]                                 # 안개를 깊이와 관계없이 고루 둔다
MOST = 350_000                                                     # 묶음 하나의 크기

# 굽는 그림. box 는 [왼쪽, 위, 너비, 높이]이고 z 가 0 인 면의 좌표, 곧 화면의 자리다. who 는 세워 둘 사람(0 없음, 1 요원, 2 라이벌)이다
SHOTS: list[list[dict]] = [
    [
        {"name": "sky", "box": [-24, -24, 1328, 460], "scale": 1.0, "spp": 24, "see": ["sky"], "lights": 0, "clean": [], "far": 110000.0, "near": 90.0},
        {"name": "yard", "box": [-24, -24, 1328, 460], "scale": 1.5, "see": ["yard"], "lights": YARD | SWEEP, "fog": 0.00009, "fog_lights": YARD, "far": 26000.0, "near": 90.0, "amb": [0.0040, 0.0060, 0.0095, 0.05]},
        {"name": "yair", "box": [-24, -24, 1328, 460], "scale": 0.5, "spp": 96, "see": ["yard"], "lights": YARD, "fog": 0.00009, "fog_lights": YARD, "far": 6000.0, "near": 90.0, "air": True},
        {"name": "near", "box": [-24, 196, 1328, 548], "scale": 1.5, "see": ["near"], "lights": LAMP | SKY | MOON, "fog": 0.00034, "fog_lights": LAMP},
        {"name": "glow", "box": [700, 60, 560, 380], "scale": 0.5, "spp": 128, "see": ["near"], "lights": LAMP, "fog": 0.00034, "fog_lights": LAMP, "air": True},
        {"name": "who", "box": [738, 440, 140, 240], "scale": 1.5, "spp": 128, "see": ["who"], "lights": LAMP | RIM, "who": 1},
        {"name": "bare", "box": [600, 560, 340, 184], "scale": 0.75, "spp": 128, "see": ["near"], "lights": LAMP | SKY | MOON},
        {"name": "cast", "box": [600, 560, 340, 184], "scale": 0.75, "spp": 128, "see": ["near"], "lights": LAMP | SKY | MOON, "who": 1},
    ],
    [
        {"name": "back", "box": [748, 106, 440, 440], "scale": 1.0, "see": ["back"], "lights": LAMP | SWEEP},
        {"name": "blades", "eye": HUB, "box": [HUB[0] - 210, HUB[1] - 210, 420, 420], "scale": 1.5, "see": ["blades"], "lights": LAMP | SKY | SWEEP, "phase": 0},
        {"name": "wall", "box": ALL, "scale": 1.5, "see": ["wall"], "lights": LAMP | SKY | SWEEP},
        {"name": "deck", "box": [-24, 436, 1328, 308], "scale": 1.5, "see": ["deck"], "lights": LAMP | SKY | SWEEP},
        {"name": "ray0", "box": [240, 40, 1064, 704], "scale": 0.5, "spp": 192, "see": ["wall", "deck"], "lights": GLOW, "fog": 0.0007, "fog_lights": GLOW, "far": 1545.0, "room": [-2000.0, -1999.0, 1.0, 0.5], "air": True, "phase": 0},
        {"name": "ray1", "box": [240, 40, 1064, 704], "scale": 0.5, "spp": 192, "see": ["wall", "deck"], "lights": GLOW, "fog": 0.0007, "fog_lights": GLOW, "far": 1545.0, "room": [-2000.0, -1999.0, 1.0, 0.5], "air": True, "phase": 1},
        {"name": "who", "box": [780, 360, 150, 244], "scale": 1.5, "spp": 128, "see": ["who"], "lights": LAMP | RIM, "who": 1},
        {"name": "bare", "box": [620, 540, 480, 200], "scale": 0.75, "spp": 128, "see": ["deck"], "lights": LAMP | SKY | SWEEP},
        {"name": "cast", "box": [620, 540, 480, 200], "scale": 0.75, "spp": 128, "see": ["deck"], "lights": LAMP | SKY | SWEEP, "who": 1},
    ],
    [
        {"name": "hall", "box": ALL, "scale": 1.0, "see": ["hall"], "lights": LAMP | SKY},
        {"name": "led0", "box": ALL, "scale": 1.0, "see": ["led0"], "lights": LAMP},
        {"name": "led1", "box": ALL, "scale": 1.0, "see": ["led1"], "lights": LAMP},
        {"name": "core", "box": [890, -24, 240, 768], "scale": 1.5, "see": ["core"], "lights": LAMP | SKY},
        {"name": "cable", "box": ALL, "scale": 1.0, "see": ["cable"], "lights": LAMP | SKY},
        {"name": "halo", "box": ALL, "scale": 0.4, "spp": 192, "see": ["hall"], "lights": LAMP, "fog": 0.0004, "fog_lights": LAMP, "room": FULL, "air": True},
        {"name": "bridge", "box": [-24, 456, 1328, 180], "scale": 1.5, "see": ["bridge"], "lights": LAMP | SKY | MOON},
        {"name": "who", "box": [770, 392, 160, 180], "scale": 2.0, "spp": 128, "see": ["who"], "lights": LAMP | RIM, "who": 1},
        {"name": "bare", "box": [640, 540, 420, 90], "scale": 1.0, "spp": 128, "see": ["bridge"], "lights": LAMP | SKY | MOON},
        {"name": "cast", "box": [640, 540, 420, 90], "scale": 1.0, "spp": 128, "see": ["bridge"], "lights": LAMP | SKY | MOON, "who": 1},
    ],
    [
        {"name": "bore", "box": ALL, "scale": 1.5, "see": ["bore"], "lights": LAMP | SKY},
        {"name": "air", "box": ALL, "scale": 0.4, "spp": 192, "see": ["bore"], "lights": LAMP, "fog": 0.0003, "fog_lights": LAMP, "room": FULL, "air": True},
        {"name": "who", "box": [862, 396, 200, 270], "scale": 1.5, "spp": 128, "see": ["who"], "lights": LAMP | RIM, "who": 1},
        {"name": "bare", "box": [560, 560, 800, 184], "scale": 0.75, "spp": 128, "see": ["bore"], "lights": LAMP | SKY},
        {"name": "cast", "box": [560, 560, 800, 184], "scale": 0.75, "spp": 128, "see": ["bore"], "lights": LAMP | SKY, "who": 1},
    ],
    [
        {"name": "wall", "box": [-24, -24, 1328, 640], "scale": 1.0, "see": ["wall"], "lights": LAMP | SKY},
        {"name": "floor", "box": [-24, 560, 1328, 184], "scale": 1.0, "see": ["floor"], "lights": LAMP | SKY},
        {"name": "lamps", "box": [690, -24, 520, 330], "scale": 1.5, "see": ["lamps"], "lights": LAMP | SKY},
        {"name": "cone", "box": [420, 150, 744, 560], "scale": 0.5, "spp": 256, "see": ["wall", "floor"], "lights": LAMP, "fog": 0.0009, "fog_lights": LAMP, "room": FULL, "air": True},
        {"name": "who", "box": [700, 400, 184, 260], "scale": 1.5, "spp": 128, "see": ["who"], "lights": LAMP | SKY, "who": 1},
        {"name": "rival", "box": [1056, 400, 184, 260], "scale": 1.5, "spp": 128, "see": ["who"], "lights": RIM, "who": 2},
        {"name": "bare", "box": [560, 590, 480, 130], "scale": 0.75, "spp": 128, "see": ["floor"], "lights": LAMP | SKY},
        {"name": "cast", "box": [560, 590, 480, 130], "scale": 0.75, "spp": 128, "see": ["floor"], "lights": LAMP | SKY, "who": 1},
    ],
]


def raw_dir(act: int | str) -> Path:
    """날것을 두는 곳. 막은 번호로, 이야기의 그림(story.py)은 이름으로 부른다"""
    d = Path(os.environ.get("BAKE_RAW") or Path(tempfile.gettempdir()) / "eoy_bake") / (act if isinstance(act, str) else f"act{act}")
    d.mkdir(parents=True, exist_ok=True)
    return d


def cmd_shoot(a: argparse.Namespace) -> int:
    shots = [{"eye": VIEW[a.act], **s, "set": {"act": a.act, "who": s.get("who", 0), "phase": s.get("phase", -1)}} for s in SHOTS[a.act]]
    shots.sort(key=lambda s: (s["set"]["who"], s["set"]["phase"]))
    return shoot(raw_dir(a.act), "res://tools/bake/ActsScene.gd", shots, a)


SKIN_ARGS = title.ARGS[:-1] + ["res://tools/bake/skin_bake.tscn"]      # 겉면을 펼쳐 굽는 하니스(SkinBake.gd)


def shoot(d: Path, scene: str, every: list[dict], a: argparse.Namespace, args: list[str] | None = None) -> int:
    """scene 을 지어 every 의 그림을 d 에 굽는다. a.only 가 있으면 그 이름만 굽는다. args 는 하니스를 바꿀 때 준다"""
    only = [s for s in (a.only or "").split(",") if s]
    unknown = set(only) - {s["name"] for s in every}
    if unknown:
        print(f"[acts] 그런 그림은 없다: {', '.join(sorted(unknown))}")
        return 2
    Image.new("L", (1024, 512), 0).save(d / "glyphs.png")
    shots = [s for s in every if not only or s["name"] in only]
    job = {"scene": scene, "shots": shots, "res": a.res, "spp": a.spp, "out": d.as_posix(), "glyphs": (d / "glyphs.png").as_posix()}
    (d / "job.json").write_text(json.dumps(job), encoding="utf-8")
    t0 = time.time()
    with tempfile.TemporaryDirectory(prefix="acts_", ignore_cleanup_errors=True) as td:
        rc, log = run_hidden(args or title.ARGS, isolated_env(Path(td), {"BAKE_JOB": (d / "job.json").as_posix()}), a.timeout)
    if rc != 0 or "[BAKE] DONE" not in log or "SCRIPT ERROR" in log or "[BAKE] FAIL" in log:
        bad = [ln for ln in log.splitlines() if any(k in ln for k in ("SCRIPT ERROR", "Parse Error", "ERROR: ", "at: ", "error:", "[BAKE]"))]
        print("\n".join(list(dict.fromkeys(bad))[:40]) or log[-3000:])
        print(f"[acts] 실패 rc={rc}")
        return 1
    print("\n".join(ln for ln in log.splitlines() if ln.startswith("[BAKE]")))
    print(f"[acts] {time.time() - t0:.1f}초 -> {d}")
    return 0


# ── 날것 다듬기 ───────────────────────────────────────────

class Raw:
    """구운 그림 하나. c 는 빛(선형), al 은 덮은 정도, box 와 scale 은 자리"""

    def __init__(self, act: int | str, name: str):
        d = raw_dir(act)
        m = json.loads((d / f"{name}.json").read_text(encoding="utf-8"))
        got = bake.read(d, name, "color")
        self.dir, self.name = d, name
        self.c = np.maximum(got[..., :3], 0.0)
        self.al = np.clip(got[..., 3:4], 0.0, 1.0)
        self.x, self.y, self.w, self.h, self.scale = m["x"], m["y"], m["w"], m["h"], m["scale"]

    def base(self) -> np.ndarray:
        return bake.read(self.dir, self.name, "base")[..., :3]

    def meta(self) -> dict:
        return {"x": self.x, "y": self.y, "w": self.w, "h": self.h, "scale": self.scale}

    def grid(self) -> tuple[np.ndarray, np.ndarray]:
        """화소마다의 화면 자리"""
        x = self.x + (np.arange(self.w, dtype=np.float32) + 0.5) / self.scale
        y = self.y + (np.arange(self.h, dtype=np.float32) + 0.5) / self.scale
        return x, y[:, None]

    def onto(self, to: "Raw", img: np.ndarray | None = None) -> np.ndarray:
        """내 그림을 to 의 화소에 맞춰 옮긴다. 벗어난 데는 가장자리의 값이다"""
        img = self.c if img is None else img
        k = to.scale / self.scale
        if k < 1.0:
            img = cv2.resize(img, (round(self.w * k), round(self.h * k)), interpolation=cv2.INTER_AREA)
            k, sx, sy = 1.0, to.scale, to.scale
        else:
            sx = sy = self.scale
        fx = np.array([[k, 0, (self.x - to.x) * to.scale + (k - 1.0) * 0.5], [0, k, (self.y - to.y) * to.scale + (k - 1.0) * 0.5]], np.float32)
        return cv2.warpAffine(img, fx, (to.w, to.h), flags=cv2.INTER_LINEAR if k <= 1.0 else cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)


class Pic:
    """게임에 넣을 그림 하나. rgb 는 화면 색이고 투명도가 이미 곱해져 있다"""

    def __init__(self, name: str, r: Raw, rgb: np.ndarray, al: np.ndarray | None, layer: str, kind: str = "pic", quality: int = 88, scale: float = 0.0, **more):
        if scale and scale < r.scale:                              # 부드러운 빛은 성기게 담는다
            size = (round(r.w * scale / r.scale), round(r.h * scale / r.scale))
            rgb = cv2.resize(rgb, size, interpolation=cv2.INTER_AREA)
            al = None if al is None else cv2.resize(al, size, interpolation=cv2.INTER_AREA).reshape(size[1], size[0], 1)
        self.name, self.rgb, self.al, self.layer, self.kind, self.quality, self.more = name, rgb, al, layer, kind, quality, more
        self.at, self.size = [r.x, r.y], [r.w / r.scale, r.h / r.scale]


class Fire:
    """그림이 없는 자리. 게임이 거기에 불꽃을 그린다(fire.gdshader). at 은 밑의 가운데, burn 은 셰이더에 줄 값이다"""
    rgb = al = None

    def __init__(self, name: str, at: tuple[float, float], size: tuple[float, float], layer: str = "near", **burn):
        self.name, self.layer, self.kind, self.more = name, layer, "fire", {"burn": burn}
        self.at, self.size = [at[0] - size[0] * 0.5, at[1] - size[1]], list(size)


def glare(c: np.ndarray, scale: float, look: dict) -> np.ndarray:
    """전구처럼 아주 밝은 데의 빛이 렌즈에서 번진 만큼(선형)"""
    spill, pad, k = bake.halo(c, scale, look)
    if spill.size == 0:
        return np.zeros_like(c)
    p = int(pad * k)
    return cv2.resize(spill[p:-p, p:-p], (c.shape[1], c.shape[0]), interpolation=cv2.INTER_CUBIC).clip(0.0)


def cut_out(name: str, r: Raw, look: dict, layer: str = "near", shine: bool = True, **more) -> Pic:
    """투명한 데가 있는 그림. 빛이 투명한 데로 번진 몫은 뒤의 그림에 더해진다"""
    spill = glare(r.c * r.al, r.scale, look) if shine else np.zeros_like(r.c)
    rgb = bake.tone(r.c + spill, look) * r.al
    if shine:
        rgb = rgb + (1.0 - r.al) * np.maximum(bake.tone(spill, look) - bake.tone(np.zeros_like(spill), look), 0.0)
    return Pic(name, r, rgb, r.al, layer, **more)


def over_light(c: np.ndarray, under: np.ndarray, look: dict) -> np.ndarray:
    """under 위에 더할 빛 c. 화면 색에서 뺀 값이라 그대로 더하면 함께 구운 것과 같다"""
    return np.maximum(bake.tone(under + c, look) - bake.tone(under, look), 0.0)


def shadow(name: str, full: Raw, bare: Raw, floor: float = 0.0, **more) -> Pic:
    """사람이 땅에 드리운 그늘. 사람이 있을 때와 없을 때의 빛을 견주어 검은 그림의 투명도로 만든다"""
    a = cv2.GaussianBlur(bare.c @ bake.LUM, (0, 0), 1.0)
    b = cv2.GaussianBlur(full.c @ bake.LUM, (0, 0), 1.0)
    look = more.pop("look")
    ta, tb = bake.tone(np.repeat(a[..., None], 3, 2), look)[..., 1], bake.tone(np.repeat(b[..., None], 3, 2), look)[..., 1]
    al = np.clip(1.0 - tb / np.maximum(ta, 1e-3), 0.0, 1.0)
    al = np.clip((al - 0.03) / 0.97, 0.0, 1.0)
    x, y = full.grid()
    edge = ramp(x - full.x, 2.0, 40.0) * ramp(full.x + full.w / full.scale - x, 2.0, 40.0) * ramp(y - full.y, floor, floor + 14.0)
    al = (al * edge)[..., None].astype(np.float32)
    return Pic(name, full, np.zeros(al.shape[:2] + (3,), np.float32), al, "near", quality=70, who=True, **more)


# ── 막마다 겹치는 차례 ────────────────────────────────────

def _seven(m: dict, at: tuple[float, float], high: float, cuts: tuple[float, float]) -> np.ndarray:
    """저장고의 몸통에 스텐실로 찍은 번호"""
    from PIL import ImageDraw, ImageFont
    big = 4
    k = m["scale"] * big
    font = ImageFont.truetype(str(ROOT / "assets/fonts/Pretendard-Regular.otf"), int(high * k))
    img = Image.new("L", (m["w"] * big, m["h"] * big), 0)
    d = ImageDraw.Draw(img)
    fat = int(high * 0.031 * k)
    l, t, r, b = d.textbbox((0, 0), "7", font=font, stroke_width=fat)
    cx, cy = (at[0] - m["x"]) * k, (at[1] - m["y"]) * k
    d.text((cx - (l + r) / 2, cy - (t + b) / 2), "7", fill=255, font=font, stroke_width=fat)
    for y in cuts:
        d.rectangle((0, (y - m["y"]) * k, m["w"] * big, (y + high * 0.025 - m["y"]) * k), fill=0)
    return np.asarray(img.resize((m["w"], m["h"]), Image.LANCZOS), np.float32) / 255.0


def act0(look: dict) -> list[Pic]:
    sky, yard, yair, near, glow = (Raw(0, n) for n in ("sky", "yard", "yair", "near", "glow"))
    m = yard.meta()
    seven = title.worn(_seven(m, (1046.0, 163.0), 78.0, (152.0, 176.0)), yard.base(), m["scale"], 23, 0.13)
    body = title.painted(yard.c, yard.base(), seven, title.PAINT * 0.62)
    haze = cv2.GaussianBlur(cv2.dilate(cv2.GaussianBlur(yair.c, (0, 0), 1.2), np.ones((5, 5), np.uint8)), (0, 0), 1.6)
    c = (sky.onto(yard) + 0.16 * yair.onto(yard, haze)) * (1.0 - yard.al) + body * yard.al
    far = Pic("far", yard, bake.tone(c + glare(c, yard.scale, look), look), None, "far", quality=88)
    x, y = near.grid()
    near.c = near.c * (1.0 - 0.3 * ramp(y, 664.0, 700.0) * ramp(x, 640.0, 860.0))[..., None]      # 맨 아래에는 도움말이 놓인다. 젖은 길의 번들거림이 글을 이기지 않게 누른다
    halo = cv2.GaussianBlur(glow.c, (0, 0), 1.5)
    under = yard.onto(glow, c)
    x, y = glow.grid()
    lit = over_light(halo, under, look) * (ramp(x - glow.x, 0.0, 60.0) * ramp(glow.x + glow.w / glow.scale - x, 0.0, 60.0) * ramp(y - glow.y, 0.0, 50.0))[..., None]
    return [far, Pic("glow", glow, lit, None, "near", "light", 85), cut_out("near", near, look, quality=88),
            shadow("cast", Raw(0, "cast"), Raw(0, "bare"), look=look), cut_out("who", Raw(0, "who"), look, shine=False, quality=92, who=True)]


def flat(*raws: Raw) -> tuple[np.ndarray, Raw]:
    """앞의 것부터 차례로 덮은 빛(선형). 자리는 첫 그림의 것이다"""
    to = raws[0]
    c = to.c * to.al
    for r in raws[1:]:
        al = r.onto(to, r.al)[..., None]
        x, y = to.grid()
        there = ((x > r.x) & (x < r.x + r.w / r.scale) & (y > r.y) & (y < r.y + r.h / r.scale))[..., None]
        al = al * there
        c = c * (1.0 - al) + r.onto(to) * al
    return c, to


def act1(look: dict) -> list[Pic]:
    back, blades, wall, deck = (Raw(1, n) for n in ("back", "blades", "wall", "deck"))
    seen = Pic("back", back, bake.tone(back.c, look), None, "far", quality=85)
    turn = cut_out("blades", blades, look, "far", shine=False, quality=85)
    turn.more["spin"] = [720.0 + (HUB[0] - 720.0) * 1300.0 / 1600.0, 430.0 + (HUB[1] - 430.0) * 1300.0 / 1600.0, 1.44]
    under, _ = flat(wall, deck)
    pics = [seen, turn, cut_out("wall", wall, look, "far", quality=84), cut_out("deck", deck, look, quality=84)]
    for i in (0, 1):
        ray = Raw(1, f"ray{i}")
        x, y = ray.grid()
        # 왼쪽 아래로 뻗는 빛줄기만 남긴다. 등에 가까운 오른쪽은 그대로 두면 환풍기가 하얗게 묻힌다
        soft = cv2.GaussianBlur(ray.c, (0, 0), 1.6) * (0.94 * (1.0 - 0.82 * ramp(x + 0.5 * (y - 326.0), 800.0, 1010.0)))[..., None]
        edge = ramp(x - ray.x, 0.0, 400.0) * ramp(ray.x + ray.w / ray.scale - x, 0.0, 30.0) * ramp(y - ray.y, 40.0, 150.0) * ramp(ray.y + ray.h / ray.scale - y, 0.0, 60.0)
        lit = over_light(soft * np.array([1.08, 1.0, 0.88], np.float32), wall.onto(ray, under), look) * edge[..., None]
        pics.append(Pic(f"ray{i}", ray, lit, None, "near", "light", 85, wave=[0.74, 0.26, 1.35, 3.14159 * i]))
    return pics + [shadow("cast", Raw(1, "cast"), Raw(1, "bare"), look=look), cut_out("who", Raw(1, "who"), look, shine=False, quality=92, who=True)]


def act2(look: dict) -> list[Pic]:
    hall, core, cable, bridge, halo = (Raw(2, n) for n in ("hall", "core", "cable", "bridge", "halo"))
    soft = cv2.GaussianBlur(halo.c, (0, 0), 1.5)
    x, _ = hall.grid()
    back = (hall.c * (1.0 - cable.al) + cable.c * cable.al + soft_onto(halo, soft, hall)) * (0.42 + 0.58 * ramp(x, 160.0, 900.0))[None, :, None]      # 글이 앉는 왼쪽으로 갈수록 어둡다
    pics = [Pic("hall", hall, bake.tone(back, look), None, "far", quality=82)]
    for i in (0, 1):
        led = Raw(2, f"led{i}")
        x, y = led.grid()
        c = led.c * led.al * (1.0 - (x < 420.0) * (y > 600.0))[..., None]      # 막의 이름이 앉는 왼쪽 아래에는 표시등을 두지 않는다
        pics.append(Pic(f"led{i}", led, over_light(c + 0.22 * cv2.GaussianBlur(c, (0, 0), 2.6), back, look), None, "far", "light", 80, blink=[0.9 + 0.5 * i, 3.7 * i]))
    _, y = core.grid()
    core.c = (core.c + 0.7 * soft_onto(halo, soft, core)) * (1.0 - 0.62 * ramp(y, 600.0, 690.0))[..., None]      # 줄기의 밑동은 어둠에 잠긴다. 긴 도움말의 끝이 여기에 걸린다
    return pics + [cut_out("core", core, look, "far", quality=84), cut_out("bridge", bridge, look, quality=84),
                   shadow("cast", Raw(2, "cast"), Raw(2, "bare"), look=look), cut_out("who", Raw(2, "who"), look, shine=False, quality=92, who=True)]


def soft_onto(r: Raw, img: np.ndarray, to: Raw) -> np.ndarray:
    return np.maximum(r.onto(to, img), 0.0)


def act3(look: dict) -> list[Pic]:
    bore, air = Raw(3, "bore"), Raw(3, "air")
    soft = 0.8 * cv2.GaussianBlur(air.c, (0, 0), 1.4)
    c = 0.8 * bore.c * bore.al
    lit = over_light(soft, bore.onto(air, c), look)
    return [Pic("bore", bore, bake.tone(c, look), None, "far", quality=82), Pic("air", air, lit, None, "far", "light", 85, wave=[0.92, 0.08, 1.7, 0.0]),
            shadow("cast", Raw(3, "cast"), Raw(3, "bare"), look=look), cut_out("who", Raw(3, "who"), look, shine=False, quality=92, who=True)]


VIOLET = np.array([0.62, 0.30, 1.0], np.float32)                      # 라이벌의 얼굴가리개


def act4(look: dict) -> list[Pic]:
    wall, floor, lamps, cone, rival = (Raw(4, n) for n in ("wall", "floor", "lamps", "cone", "rival"))
    soft = cv2.GaussianBlur(cone.c, (0, 0), 1.4)
    under, _ = flat(wall, floor)
    x, y = cone.grid()
    edge = ramp(x - cone.x, 0.0, 60.0) * ramp(cone.x + cone.w / cone.scale - x, 0.0, 60.0) * ramp(cone.y + cone.h / cone.scale - y, 0.0, 40.0)
    lit = over_light(soft, wall.onto(cone, under), look) * edge[..., None]
    # 같은 몸을 쓰므로 청록으로 빛나는 데만 골라 보라로 바꾼다
    glow = np.maximum(rival.c[..., 1:3].min(2) - rival.c[..., 0] * 1.15, 0.0)[..., None]
    rival.c = np.repeat(rival.c[..., :1], 3, 2) * np.array([0.92, 0.96, 1.12], np.float32)
    lens = np.tanh(glow * 1.5) * VIOLET * 0.80
    rival.c = np.where(glow > 0.02, lens, rival.c)
    them = cut_out("rival", rival, look, shine=False, quality=92, who=True)
    spill = 0.34 * cv2.GaussianBlur(lens * rival.al, (0, 0), 3.0) + 0.95 * cv2.GaussianBlur(lens * rival.al, (0, 0), 12.0)
    them.rgb = them.rgb + np.maximum(bake.tone(spill, look) - bake.tone(np.zeros_like(spill), look), 0.0) * (1.0 - them.rgb)      # 투명한 데에 더한 빛은 뒤의 그림에 그대로 더해진다
    return [Pic("wall", wall, bake.tone(wall.c * wall.al, look), None, "far", quality=84), cut_out("floor", floor, look, quality=84), cut_out("lamps", lamps, look, quality=88),
            Pic("cone", cone, lit, None, "near", "light", 88, wave=[0.95, 0.05, 1.1, 0.0]),
            shadow("cast", Raw(4, "cast"), Raw(4, "bare"), look=look), them, cut_out("who", Raw(4, "who"), look, shine=False, quality=92, who=True)]


MAKE = [act0, act1, act2, act3, act4]
LOOKS = [NIGHT, {**NIGHT, "exposure": 1.9, "cool": [0.86, 1.05, 0.97], "warm": [0.95, 1.0, 0.96]},
         {**NIGHT, "exposure": 2.1, "cool": [0.96, 0.99, 1.05], "warm": [0.99, 1.0, 1.02]},
         {**NIGHT, "exposure": 1.9, "cool": [0.985, 1.0, 1.02], "warm": [1.0, 1.0, 0.995]},
         {**NIGHT, "exposure": 2.0, "cool": [0.95, 0.98, 1.07], "warm": [0.99, 1.0, 1.01]}]


def cmd_view(a: argparse.Namespace) -> int:
    return show(MAKE[a.act](LOOKS[a.act]), a)


def show(pics: list[Pic], a: argparse.Namespace, size: tuple[int, int] = (1280, 720)) -> int:
    """게임과 같은 차례로 겹친 그림을 a.to 에 적는다"""
    out = np.zeros((int(size[1] * a.scale), int(size[0] * a.scale), 3), np.float32)
    for q in pics:
        if q.rgb is None or (a.none and q.more.get("who")):
            continue
        size = (max(1, round(q.size[0] * a.scale)), max(1, round(q.size[1] * a.scale)))
        how = cv2.INTER_AREA if size[0] < q.rgb.shape[1] else cv2.INTER_CUBIC
        rgb = cv2.resize(q.rgb, size, interpolation=how)
        al = np.zeros(rgb.shape[:2] + (1,), np.float32) if q.kind == "light" else (np.ones(rgb.shape[:2] + (1,), np.float32) if q.al is None else cv2.resize(q.al, size, interpolation=how)[..., None])
        x, y = round(q.at[0] * a.scale), round(q.at[1] * a.scale)
        x0, y0, x1, y1 = max(0, x), max(0, y), min(out.shape[1], x + size[0]), min(out.shape[0], y + size[1])
        t = (slice(y0 - y, y1 - y), slice(x0 - x, x1 - x))
        out[y0:y1, x0:x1] = out[y0:y1, x0:x1] * (1.0 - al[t]) + rgb[t]
    if a.crop:
        x, y, w, h = (float(v) * a.scale for v in a.crop.split(","))
        out = out[int(y):int(y + h), int(x):int(x + w)]
    cv2.imwrite(a.to, (np.clip(out * a.gain, 0.0, 1.0)[..., ::-1] * 255.0 + 0.5).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 92])
    return 0


def home(act: int) -> Path:
    return ROOT / "assets" / ("title" if act == 0 else "baked/acts") / f"act{act}.room"


def cmd_pack(a: argparse.Namespace) -> int:
    return bundle(MAKE[a.act](LOOKS[a.act]), home(a.act))


def bundle(pics: list[Pic], to: Path, most: int = MOST) -> int:
    """그림들을 한 파일로 묶는다. assets/baked 밑에 놓은 것은 이름표에도 적는다"""
    down = 0
    while True:                                                    # 크기를 넘으면 화질을 조금씩 내린다
        blobs, files, plan, at = [], {}, {}, 0
        for q in pics:
            plan[q.name] = {"at": q.at, "size": q.size, "layer": q.layer, "kind": q.kind, **q.more}
            if q.rgb is None:
                continue
            img = np.sqrt(np.clip(q.rgb, 0.0, 1.0))                # 어두운 데의 단계를 아낀다. 셰이더가 제곱해서 되돌린다
            if q.al is not None:
                img = np.concatenate([img, np.clip(q.al, 0.0, 1.0).reshape(img.shape[:2] + (1,))], 2)
            blob = bake._webp(img, max(40, q.quality - down))
            files[q.name] = [at, len(blob)]
            blobs.append(blob)
            at += len(blob)
        head = json.dumps({"files": files, "plan": {"order": [q.name for q in pics], "pics": plan}}, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
        head += b" " * (-len(head) % 4)
        body = b"EOYR" + struct.pack("<I", len(head)) + head + b"".join(blobs)
        if len(body) <= most or down >= 30:
            break
        down += 3
    for q, b in zip([q for q in pics if q.rgb is not None], blobs):
        print(f"  {q.name:6s} {q.rgb.shape[1]}x{q.rgb.shape[0]}  화질 {q.quality - down}  {len(b) / 1000:.1f} KB{'  투명' if q.al is not None else ''}")
    to.parent.mkdir(parents=True, exist_ok=True)
    to.write_bytes(body)
    if "baked" in to.parts:
        roomfile.write_table()
    print(f"[acts] {len(pics)}장, {len(body) / 1e6:.3f} MB -> {to}")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    s = sp.add_parser("shoot")
    s.add_argument("act", type=int)
    s.add_argument("--only", default="")
    s.add_argument("--res", type=float, default=1.0)
    s.add_argument("--spp", type=float, default=1.0)
    s.add_argument("--timeout", type=int, default=900)
    s.set_defaults(fn=cmd_shoot)
    v = sp.add_parser("view")
    v.add_argument("act", type=int)
    v.add_argument("to")
    v.add_argument("--none", action="store_true")
    v.add_argument("--scale", type=float, default=1.0)
    v.add_argument("--crop", default="")
    v.add_argument("--gain", type=float, default=1.0)
    v.set_defaults(fn=cmd_view)
    k = sp.add_parser("pack")
    k.add_argument("act", type=int)
    k.set_defaults(fn=cmd_pack)
    a = ap.parse_args()
    return a.fn(a)


if __name__ == "__main__":
    sys.exit(main())
