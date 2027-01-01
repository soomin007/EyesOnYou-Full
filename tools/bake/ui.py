"""화면에서 찍어 쓰는 작은 그림을 한 장에 모은다. 결과는 assets/ui/marks.webp 와 자리표(scripts/ui/MarkSheet.gd)다.

    python tools/bake/ui.py [--draft] [--view <그림.png>] [--only stage,veil]

- stage, target: 스킬 그림이 서는 작은 무대와 과녁. 높이의 지도로 지어 빛을 계산한다. 빛은 방의 그림과 같이 왼쪽 위에서 온다.
  카메라가 조금 위에서 내려다보므로 아래쪽 옆면이 보이고, 거기서 두께가 읽힌다.
- veil, prior: 말하는 이의 이름 앞에 앉는 작은 얼굴
- bracket: 말의 창을 잡는 조준틀의 귀퉁이

창과 버튼은 그림이 아니라 선과 면으로 그린다(scripts/ui/LightBox.gd). 단위는 화면의 픽셀(1280x720 기준)이고 그림에는 한 픽셀을 점 두 개로 담는다.
"""
from __future__ import annotations

import argparse
import base64
import json
import math
import re
import struct
import sys
import time
import zlib
from multiprocessing import Pool
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "ui" / "marks.webp"
TABLE = ROOT / "scripts" / "ui" / "MarkSheet.gd"
DOTS = 2                 # 그림에 담는 촘촘함
TILT = 0.36              # 위에서 내려다보는 정도. 1px 높은 면이 이만큼 위로 올라가 보인다
KEY_DIR = np.array([-0.52, -0.62, 0.588])
KEY_DIR /= np.linalg.norm(KEY_DIR)


# ── 모양 ──────────────────────────────────────────────────

def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def rrect(x, y, x0, y0, x1, y1, r):
    """둥근 네모까지의 거리. 안쪽이 양수다."""
    cx, cy = (x0 + x1) * 0.5, (y0 + y1) * 0.5
    qx = np.abs(x - cx) - ((x1 - x0) * 0.5 - r)
    qy = np.abs(y - cy) - ((y1 - y0) * 0.5 - r)
    out = np.hypot(np.maximum(qx, 0.0), np.maximum(qy, 0.0)) + np.minimum(np.maximum(qx, qy), 0.0)
    return r - out


def noise(shape, cell, period, seed, res):
    """cell px 마다 값이 바뀌는 부드러운 잡음. 가로세로 period px 마다 되풀이된다."""
    n = max(1, int(round(period / cell)))
    g = np.random.default_rng(seed).random((n, n)).astype(np.float32)
    g = np.pad(g, ((1, 3), (1, 3)), mode="wrap")
    p = int(round(period * res))
    u = (np.arange(p, dtype=np.float32) + 0.5) / p * n + 0.5
    mx, my = np.meshgrid(u, u)
    tile = cv2.remap(g, mx, my, cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)
    h, w = shape
    return np.tile(tile, (h // p + 2, w // p + 2))[:h, :w]


def fbm(shape, cell, period, seed, res, steps=4):
    out, amp, total = np.zeros(shape, np.float32), 1.0, 0.0
    for k in range(steps):
        if cell / 2 ** k * res < 1.6:
            break
        out += amp * noise(shape, cell / 2 ** k, period, seed + 17 * k, res)
        total += amp
        amp *= 0.55
    return out / total


class Relief:
    """높이의 지도 하나와 점마다의 재질."""

    def __init__(self, w, h, res):
        self.res, self.w, self.h = res, w, h
        gx = (np.arange(int(w * res), dtype=np.float32) + 0.5) / res
        gy = (np.arange(int(h * res), dtype=np.float32) + 0.5) / res
        self.x, self.y = np.meshgrid(gx, gy)
        s = self.x.shape
        self.z = np.zeros(s, np.float32)
        self.base = np.zeros(s + (3,), np.float32)
        self.f0 = np.full(s, 0.04, np.float32)
        self.rough = np.full(s, 0.45, np.float32)
        self.glow = np.zeros(s + (3,), np.float32)
        self.body = np.zeros(s, bool)       # 물건이 있는 자리. 나머지는 그늘만 받는 바탕이다

    def paint(self, mask, col, f0=0.04, rough=0.45):
        m = np.clip(mask, 0.0, 1.0).astype(np.float32)
        self.base = self.base * (1.0 - m[..., None]) + np.array(col, np.float32) * m[..., None]
        self.f0 = self.f0 * (1.0 - m) + f0 * m
        self.rough = self.rough * (1.0 - m) + rough * m


# ── 빛 ────────────────────────────────────────────────────

def sky(az, el, glow=1.0):
    """방향마다의 밝기. 왼쪽 위의 넓은 등, 위쪽이 조금 밝은 차가운 하늘, 오른쪽 아래의 약한 되비침."""
    d = np.stack([np.cos(el) * math.cos(az), np.cos(el) * math.sin(az), np.sin(el)], -1)
    up = np.clip(-d[..., 1] * 0.5 + 0.5, 0.0, 1.0)
    out = np.array([0.30, 0.36, 0.46]) * (0.10 + 0.34 * up + 0.26 * d[..., 2:3].squeeze(-1))[..., None]
    c = d @ KEY_DIR
    lamp = smooth(math.cos(math.radians(24.0)), math.cos(math.radians(13.0)), c)
    out = out + np.array([1.0, 0.92, 0.80]) * (11.0 * lamp)[..., None]
    back = np.clip(d @ np.array([0.70, 0.55, 0.45]), 0.0, 1.0) ** 6
    return out + np.array([0.34, 0.50, 0.70]) * (0.22 * back)[..., None]


def light(rl: Relief, azims: int, steps: int):
    res = rl.res
    z = rl.z
    gy, gx = np.gradient(z, 1.0 / res)
    nz = 1.0 / np.sqrt(gx * gx + gy * gy + 1.0)
    nx, ny = -gx * nz, -gy * nz
    h, w = z.shape
    dist = np.geomspace(0.35, 26.0, steps)
    els = np.linspace(0.0, math.pi / 2, 91)
    white = sky(0.0, np.array([math.pi / 2]))      # 모양만 맞추면 되므로 크기는 아래에서 다시 맞춘다
    flat = np.zeros(3)
    tables = []
    for a in range(azims):
        az = 2.0 * math.pi * (a + 0.5) / azims
        s = sky(az, els)
        ca = np.cumsum((s * (np.cos(els) ** 2)[:, None])[::-1], 0)[::-1] * (math.pi / 180.0)
        cb = np.cumsum((s * (np.sin(els) * np.cos(els))[:, None])[::-1], 0)[::-1] * (math.pi / 180.0)
        tables.append((az, ca.astype(np.float32), cb.astype(np.float32)))
        flat += cb[0]
    flat *= 2.0 * math.pi / azims
    gain = math.pi / float(flat @ np.array([0.2126, 0.7152, 0.0722]))      # 반듯이 누운 면이 받는 빛을 1 로 맞춘다
    dphi = 2.0 * math.pi / azims
    direct = np.zeros((h, w, 3), np.float32)
    bounce = np.zeros((h, w, 3), np.float32)
    lamp_seen = np.zeros((h, w), np.float32)
    key_az = math.atan2(KEY_DIR[1], KEY_DIR[0])
    key_el = math.asin(KEY_DIR[2])
    wsum = 0.0
    rad = None
    for turn in range(2):
        pack = np.dstack([z, rad if turn else np.zeros((h, w, 3), np.float32)]).astype(np.float32)
        for az, ca, cb in tables:
            dx, dy = math.cos(az), math.sin(az)
            nd = nx * dx + ny * dy
            top = -nd / np.maximum(nz, 1e-3)
            el0 = np.arctan(top)
            for s in dist:
                m = np.float32([[1, 0, -dx * s * res], [0, 1, -dy * s * res]])
                q = cv2.warpAffine(pack if turn else z, m, (w, h), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
                slope = ((q[..., 0] if turn else q) - z) / s
                hit = slope > top
                if not hit.any():
                    continue
                el1 = np.where(hit, np.arctan(slope), el0)
                if turn:
                    f = nd * ((el1 - el0) * 0.5 + (np.sin(2 * el1) - np.sin(2 * el0)) * 0.25) + nz * (np.sin(el1) ** 2 - np.sin(el0) ** 2) * 0.5
                    bounce += q[..., 1:] * np.maximum(f, 0.0)[..., None] * dphi
                el0 = el1
                top = np.where(hit, slope, top)
            if turn == 0:
                i = np.clip(el0 * 180.0 / math.pi, 0.0, 89.0)
                k = i.astype(np.int32)
                fr = (i - k)[..., None]
                aa = ca[k] * (1 - fr) + ca[k + 1] * fr
                bb = cb[k] * (1 - fr) + cb[k + 1] * fr
                direct += np.maximum(aa * nd[..., None] + bb * nz[..., None], 0.0) * dphi
                near = max(0.0, 1.0 - abs((az - key_az + math.pi) % (2 * math.pi) - math.pi) / (dphi * 1.6))
                if near > 0:
                    lamp_seen += near * smooth(key_el + 0.22, key_el - 0.22, el0)
                    wsum += near
        if turn == 0:
            direct *= gain
            lamp_seen /= wsum
            rad = (rl.base * direct / math.pi + rl.glow).astype(np.float32)
    n = np.dstack([nx, ny, nz])
    return n, direct / math.pi, bounce / math.pi, lamp_seen


def shine(rl: Relief, n, seen, amb):
    """등과 하늘이 면에 비친 것."""
    v = np.array([0.0, -TILT, 1.0])
    v = v / np.linalg.norm(v)
    nv = np.clip(n @ v, 0.05, 1.0)
    a2 = np.maximum(rl.rough, 0.08) ** 4
    out = np.zeros(n.shape, np.float32)
    rng = np.random.default_rng(3)
    t = np.cross(KEY_DIR, [0, 0, 1.0]); t /= np.linalg.norm(t)
    b = np.cross(KEY_DIR, t)
    for k in range(14):
        r = math.tan(math.radians(17.0)) * math.sqrt((k + 0.5) / 14)
        p = 2.39996 * k + rng.random() * 0.1
        l = KEY_DIR + (t * math.cos(p) + b * math.sin(p)) * r
        l /= np.linalg.norm(l)
        hh = (l + v) / np.linalg.norm(l + v)
        nh = np.clip(n @ hh, 0.0, 1.0)
        nl = np.clip(n @ l, 0.0, 1.0)
        d = a2 / (math.pi * (nh * nh * (a2 - 1.0) + 1.0) ** 2)
        g = 0.5 / (nl * np.sqrt(nv * nv * (1 - a2) + a2) + nv * np.sqrt(nl * nl * (1 - a2) + a2) + 1e-5)
        f = rl.f0 + (1.0 - rl.f0) * (1.0 - float(l @ hh)) ** 5
        out += (np.minimum(d * g * f * nl, 6.0) * seen)[..., None] * np.array([1.0, 0.93, 0.83], np.float32) * (2.3 / 14)
    # 하늘이 비친 것. 위를 보는 모서리는 밝고 아래를 보는 모서리는 어둡다
    r = 2.0 * (n @ v)[..., None] * n - v
    up = np.clip(-r[..., 1] * 0.62 + r[..., 2] * 0.18 + 0.30, 0.0, 1.0) ** 1.6
    f = rl.f0 + (1.0 - rl.f0) * (1.0 - nv) ** 5 * (1.0 - rl.rough) ** 2
    return out + (f * up * amb)[..., None] * np.array([0.42, 0.52, 0.66], np.float32)


# ── 물건 ──────────────────────────────────────────────────

CAP = (0.0262, 0.0372, 0.0535)         # 과녁의 받침에 바른 칠
STEEL = (0.18, 0.185, 0.19)


def skin(rl: Relief, seed, period, amp=0.020, stain=0.10):
    """칠한 쇠의 살결. 구워 붙인 칠의 자잘한 알갱이와, 오래 써서 생긴 아주 옅은 얼룩. 글이 놓이는 자리라 밝기는 거의 그대로다."""
    s, res = rl.z.shape, rl.res
    rl.z += (fbm(s, 1.5, period, seed, res, 2) - 0.5) * amp * rl.body
    rl.z += (fbm(s, 7.0, period, seed + 2, res, 2) - 0.5) * amp * 1.6 * rl.body
    cloud = (fbm(s, 42.0, period, seed + 3, res, 3) - 0.5) * 2.0
    rl.base *= (1.0 + stain * cloud)[..., None]
    rl.rough = np.clip(rl.rough * (1.0 - 0.5 * stain * cloud), 0.1, 1.0)


# ── 스킬 그림의 무대 ──────────────────────────────────────

def stage(res):
    """스킬 그림이 서는 작은 무대. 판에 뚫린 창 속의 방이다. 콘크리트 벽과 쇠를 덧댄 바닥뿐이고, 위에 달린 등 하나가 비춘다.
    요원과 총알이 주인공이므로 벽은 어둡고 무늬가 거의 없다. 계열의 색은 게임이 옅게 입힌다. 바닥은 위에서 136px 자리다."""
    w, h, floor = 420.0, 158.0, 136.0
    rl = Relief(w, h, min(res, 4))
    x, y = rl.x, rl.y
    s = x.shape
    rl.body[:] = True
    big = lambda cell, seed, steps=4: np.pad(fbm((s[0], s[0]), cell, h, seed, rl.res, steps), ((0, 0), (0, s[1] - s[0])), mode="reflect") if s[1] <= 2 * s[0] - 1 else fbm((s[1], s[1]), cell, w, seed, rl.res, steps)[: s[0]]
    rl.paint(np.ones(s), (0.060, 0.063, 0.068), 0.04, 0.78)
    rl.base *= (1.0 + 0.34 * (big(70.0, 71) - 0.5) + 0.22 * (big(9.0, 72) - 0.5))[..., None]
    rl.z = (0.30 * (big(16.0, 73) - 0.5) + 0.16 * (big(2.2, 74, 2) - 0.5)).astype(np.float32)
    # 거푸집을 이은 자리와 못 구멍. 간격이 고르지 않다
    for cx in (92.0, 251.0, 372.0):
        rl.z -= 0.9 * smooth(1.0, 0.35, np.abs(x - cx))
    rl.z -= 0.9 * smooth(1.0, 0.35, np.abs(y - 58.0))
    for cx, cy in ((76.0, 24.0), (108.0, 24.0), (235.0, 24.0), (267.0, 24.0), (76.0, 92.0), (108.0, 92.0), (235.0, 92.0), (267.0, 92.0), (388.0, 24.0), (388.0, 92.0)):
        rl.z -= 1.9 * smooth(2.5, 1.7, np.hypot(x - cx, y - cy))
    # 바닥판. 앞으로 나온 턱의 모서리에 쇠를 댔다
    lip = y - floor
    slab = smooth(-0.5, 0.5, lip)
    rl.z = rl.z * (1.0 - slab) + slab * (9.0 - 2.2 * smooth(2.4, 0.0, lip) + 0.16 * (big(3.0, 75, 2) - 0.5)).astype(np.float32)
    rl.paint(slab, (0.046, 0.049, 0.054), 0.04, 0.70)
    rl.paint(slab * smooth(4.6, 4.0, lip), (0.135, 0.142, 0.150), 0.30, 0.42)
    n, direct, bounce, seen = light(rl, 24, 12)
    c = rl.base * (direct + bounce) + shine(rl, n, seen, np.clip(direct.mean(-1), 0.0, 1.0))
    # 등은 하나뿐이다. 가운데에서 조금 왼쪽 위에 달려 있고, 멀어질수록 어둡다
    far = ((x - 196.0) / 1.25) ** 2 + (y + 46.0) ** 2 + 78.0 ** 2
    pool = (46.0 ** 2 + 78.0 ** 2) ** 1.5 / far ** 1.5
    c = c * (np.array([0.20, 0.23, 0.28]) * 0.62 + pool[..., None] * np.array([1.22, 1.16, 1.06]) * 0.98)
    # 벽에서 바닥으로 이어지는 구석의 그늘
    c *= (1.0 - 0.42 * (1.0 - slab) * np.exp(-np.clip(floor - y, 0.0, None) / 9.0))[..., None]
    k = int(round(rl.res / DOTS))
    a = cv2.resize(c.astype(np.float32), (s[1] // k, s[0] // k), interpolation=cv2.INTER_AREA)
    return np.dstack([np.clip(tone(a), 0, 1), np.ones(a.shape[:2])]).astype(np.float32), 0.0


def target(res):
    """비스듬히 왼쪽을 보는 둥근 과녁. 두꺼운 강철 원판을 받침에 세웠다. 크기는 32x92, 과녁의 한가운데는 (13, 33)이다."""
    m = 8.0
    rl = Relief(m * 2 + 32.0, m * 2 + 92.0, res)
    x, y = rl.x - m, rl.y - m
    oval = lambda cx: 1.0 - np.hypot((x - cx) / 10.5, (y - 33.0) / 32.5)      # 원판의 앞면과 뒷면. 가운데가 1, 가장자리가 0 이다
    front, back = oval(13.0) * 10.5, oval(18.0) * 10.5
    post = np.minimum(2.6 - np.abs(x - 19.0), np.minimum(y - 40.0, 86.0 - y))
    foot = rrect(x, y, 5.0, 83.0, 32.0, 92.0, 2.0)
    dome = lambda d, tall, soft: tall * (0.5 * smooth(0.0, 0.8, d) + 0.5 * np.sqrt(np.clip(1.0 - np.clip(1.0 - d / soft, 0.0, 1.0) ** 2, 0.0, 1.0)))
    z = np.maximum(dome(post, 3.4, 2.4) * (post > 0), dome(foot, 6.0, 2.6))
    z = np.maximum(z, 5.2 * smooth(0.0, 0.7, back))
    rl.z = np.where(front > 0.0, np.maximum(z, 5.6 + (1.4 + 0.16 * (x - 2.5)) * smooth(0.0, 1.0, front)), z).astype(np.float32)
    rl.body = (front > 0) | (back > 0) | (post > 0) | (foot > 0)
    rl.paint(rl.body, np.array(CAP) * 1.7, 0.05, 0.44)
    on = smooth(-0.1, 0.4, front)
    r = 1.0 - front / 10.5
    rl.paint(on, (0.30, 0.29, 0.27), 0.05, 0.50)
    ring = smooth(0.24, 0.21, r) + smooth(0.45, 0.48, r) * smooth(0.72, 0.69, r)
    rl.paint(on * np.clip(ring, 0.0, 1.0), (0.36, 0.085, 0.040), 0.05, 0.50)
    skin(rl, 81, 92.0 + m * 2, amp=0.03, stain=0.18)
    # 맞은 자국. 칠이 떨어져 쇠가 드러나 있다
    for cx, cy, q in ((11.0, 29.0, 3.2), (14.5, 41.0, 2.6), (9.0, 45.0, 2.2), (15.5, 22.0, 2.0)):
        q = q - np.hypot((x - cx) * 2.2, y - cy)
        rl.paint(smooth(-0.5, 0.4, q) * on, STEEL, 0.40, 0.36)
        rl.z -= (0.8 * smooth(-0.5, 1.6, q) * on).astype(np.float32)
    return rl, m


# ── 빛 ────────────────────────────────────────────────────
# 바이저에 뜨는 것은 물건이 아니라 빛이라 굽지 않고 바로 그린다. 희게 그려 두고 말하는 이의 색은 게임이 입힌다.
# 그림판에 함께 두는 것은 한 번에 그려지게 하려는 것이다.

def _shrink(a, k):
    h, w = a.shape[0] // k, a.shape[1] // k
    return a[:h * k, :w * k].reshape(h, k, w, k, -1).mean((1, 3))


def hood_rows():
    """VEIL 의 두건을 옆에서 잰 줄(VeilFace.ROWS). 높이, 옆 반지름, 앞이 벌어진 각의 반을 돌려준다."""
    src = (ROOT / "scripts" / "ui" / "VeilFace.gd").read_text(encoding="utf-8")
    body = re.search(r"const ROWS: PackedFloat32Array = \[(.*?)\]", src, re.S)[1]
    t = np.array([float(v) for v in re.findall(r"-?\d+\.\d+", body)], np.float32).reshape(-1, 6)
    return t[:, 1], t[:, 2], t[:, 5]


def veil(_res):
    """VEIL 의 이름 앞에 앉는 작은 얼굴. 화면 귀퉁이의 얼굴(VeilFace)을 22px 에 맞게 줄여 그린 것이다. 두 눈이 먼저 보여야 한다."""
    n, k = 26 * int(DOTS), 8
    yy, xx = (np.mgrid[0:n * k, 0:n * k] + 0.5) / (DOTS * k)
    u = 8.4                                                     # 머리의 반지름 1 이 화면에서 차지하는 길이
    x, y = (xx - 13.0) / u, (yy - 14.8) / u
    at, wide, gape = hood_rows()
    r = np.interp(y, at, wide, left=0.0)
    a = np.arcsin(np.clip(x / np.maximum(r, 1e-3), -1.0, 1.0))  # 그 자리가 머리의 어느 쪽을 보고 있는지
    lit = np.clip(np.sin(a) * KEY_DIR[0] + np.cos(a) * KEY_DIR[2] - 0.42 * y * -KEY_DIR[1], 0.0, 1.0)
    v = (0.36 + 0.52 * lit) * (0.80 + 0.20 * np.cos(a * 15.0))  # 빛의 실
    hole = np.interp(y, at, gape, left=0.0)
    into = (hole - np.abs(a)) * r * u                           # 얼굴이 드러난 가장자리에서 안쪽으로 들어간 거리(px)
    v = np.where(into > 0.0, 0.03, v)
    v = np.maximum(v, 0.80 * np.exp(-((into + 0.35) / 0.55) ** 2) * (hole > 0.05))   # 두건의 단
    q = np.hypot((np.abs(x) - 0.33) / 0.150, (y - 0.04) / 0.250)
    v = np.maximum(v, np.where(into > 0.0, 0.42 * np.exp(-np.maximum(q - 1.0, 0.0) * 1.5), 0.0))
    v = np.where(q < 1.0, 1.0, v)
    on = (np.abs(x) < r).astype(np.float32) * smooth(1.12, 0.94, y)
    s = _shrink(np.dstack([v * on] * 3 + [on]).astype(np.float32), k)
    s[..., :3] /= np.maximum(s[..., 3:], 1e-4)
    return s, 2.0


def shroud():
    """최종 보스가 뒤집어쓴 두건의 옆선(높이와 반너비)과 얼굴이 열린 자리의 둘레. 게임이 그리는 메시(assets/title/shroud.room)에서 읽는다."""
    raw = (ROOT / "assets" / "title" / "shroud.room").read_bytes()
    plan = json.loads(raw[8:8 + struct.unpack("<I", raw[4:8])[0]])["plan"]
    b = np.frombuffer(zlib.decompress(base64.b64decode(plan["form"])), np.uint8).reshape(6, -1).astype(np.int64)
    p = np.stack([((np.cumsum(b[2 * i] + b[2 * i + 1] * 256) + 32768) % 65536 - 32768) / 32.0 for i in range(3)], 1)
    return np.array(plan["shape"]), p[-plan["rim"]:, :2]


def prior(_res):
    """옛 VEIL 의 이름 앞에 앉는 작은 얼굴. 최종 보스의 두건(BigHood)을 22px 에 맞게 줄여 그린 것이다.
    정수리는 대화 창의 얼굴(ui/OldVeilFace.gd)처럼 둥글게 오므렸다. 한쪽 눈만 타고 다른 눈은 꺼져 가지만, 둘이 나란히 보여야 얼굴로 읽힌다."""
    n, k = 26 * int(DOTS), 8
    yy, xx = (np.mgrid[0:n * k, 0:n * k] + 0.5) / (DOTS * k)
    u = 0.092                                                   # 게임의 두건 1px 이 화면에서 차지하는 길이
    x, y = (xx - 13.0) / u, (yy - 14.8) / u
    side, rim = shroud()
    r = np.interp(y, side[:, 0], side[:, 1])
    r = np.where(y < -84.0, 66.5 * np.sqrt(np.clip(1.0 + (y + 84.0) / 40.0, 1e-4, 1.0)), r)      # 셰이더의 gathered 와 같은 둥근 정수리
    a = np.arcsin(np.clip(x / r, -1.0, 1.0))
    lit = np.clip(np.sin(a) * KEY_DIR[0] + np.cos(a) * KEY_DIR[2] - 0.0042 * y * -KEY_DIR[1], 0.0, 1.0)
    v = (0.36 + 0.60 * lit) * (0.88 + 0.12 * np.cos(a * 9.0))
    # 목에 감은 천. 겹겹이 늘어진 주름이 먼저 보인다
    sag = y - 15.0 * (1.0 - (x / 62.0) ** 2)
    wrap = smooth(68.0, 58.0, np.abs(x)) * smooth(36.0, 42.0, y)
    v = v + (0.13 + 0.30 * smooth(-0.4, 0.9, np.cos(sag * 2.0 * math.pi / 21.0)) - v) * wrap
    hole = np.zeros(x.shape, np.uint8)
    cv2.fillPoly(hole, [np.round((rim * u + [13.0, 14.8]) * DOTS * k).astype(np.int32)], 1)
    v = np.where(hole > 0, 0.03, v)
    for at, size, glow in ((-30.0, 1.16, 1.0), (30.0, 1.04, 0.56)):      # 타는 눈과 꺼져 가는 눈
        q = np.hypot((x - at) / (12.6 * size), (y - 4.0) / (20.5 * size))
        v = np.maximum(v, np.where(hole > 0, 0.34 * glow * np.exp(-np.maximum(q - 1.0, 0.0) * 1.8), 0.0))
        v = np.where(q < 1.0, glow, v)
    on = ((np.abs(x) < r) * (y > -124.0) * smooth(119.0, 100.0, y)).astype(np.float32)
    s = _shrink(np.dstack([v * on] * 3 + [on]).astype(np.float32), k)
    s[..., :3] /= np.maximum(s[..., 3:], 1e-4)
    return s, 2.0


def bracket(_res, wide=18.0):
    """조준틀의 왼쪽 위 귀퉁이. 나머지 셋은 뒤집어 쓴다. 꺾인 점은 (8, 8)이고 팔의 길이는 18px 이다."""
    n, k = 32 * int(DOTS), 6
    yy, xx = (np.mgrid[0:n * k, 0:n * k] + 0.5) / (DOTS * k) - 8.0
    d = np.minimum(np.hypot(xx - np.clip(xx, 0.0, wide), yy), np.hypot(xx, yy - np.clip(yy, 0.0, 18.0)))
    a = np.maximum(0.95 * smooth(1.35, 0.85, d), 0.30 * np.exp(-d / 2.3) * smooth(7.6, 4.0, d))
    return np.dstack([np.ones((32 * int(DOTS),) * 2 + (3,), np.float32), _shrink(a.astype(np.float32), k)[..., 0]]), 8.0


# ── 찍기 ──────────────────────────────────────────────────

def tone(c):
    c = np.maximum(c, 0.0)
    c = c * (1.0 + c / 3.2) / (1.0 + c)            # 등의 밝은 데가 하얗게 날아가지 않게 눌러 담는다
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1 / 2.4) - 0.055)


def shoot(rl: Relief, azims, steps, edge_px):
    n, direct, bounce, seen = light(rl, azims, steps)
    amb = np.clip(direct.mean(-1) * 0.8 + 0.2 * seen, 0.0, 1.2)
    col = rl.base * (direct + bounce) + shine(rl, n, seen, amb) + rl.glow
    fall = direct.mean(-1)                                       # 바탕이 받는 빛. 1 보다 작은 만큼이 그늘이다
    spill = bounce
    # 비스듬히 내려다본다. 높은 면부터 훑어 처음 닿는 자리를 찾는다
    res = rl.res
    h, w = rl.z.shape
    top = float(rl.z.max()) + 0.05
    got = np.zeros((h, w), bool)
    src = np.zeros((h, w), np.float32)
    ys = np.arange(h, dtype=np.float32)[:, None] * np.ones((1, w), np.float32)
    xs = np.arange(w, dtype=np.float32)[None, :] * np.ones((h, 1), np.float32)
    for z in np.arange(top, -0.05, -0.10):
        at = ys + np.float32(z * TILT * res)
        zz = cv2.remap(rl.z, xs, at, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
        hit = ~got & (zz >= z)
        src[hit] = at[hit]
        got |= hit
    src[~got] = ys[~got]
    see = lambda a: cv2.remap(a.astype(np.float32), xs, src, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    c, body, fl, sp = see(col), see(rl.body.astype(np.float32)), see(fall), see(spill)
    if rl.glow.any():
        lamp = see(rl.glow)
        halo = sum(w_ * cv2.GaussianBlur(lamp, (0, 0), s_ * res, borderType=cv2.BORDER_CONSTANT) for s_, w_ in ((1.6, 0.10), (4.0, 0.16)))
        c = c + halo
        sp = sp + halo * 0.55
    k = int(round(res / DOTS))
    small = lambda a: cv2.resize(a, (w // k, h // k), interpolation=cv2.INTER_AREA)
    flat = float(np.median(fl[: int(2 * res)]))
    shade = np.clip(1.0 - fl / flat, 0.0, 1.0) * 0.92
    glow = np.clip(sp * 2.6, 0.0, 1.0) if rl.glow.any() else np.zeros_like(sp)
    ga = glow.max(-1)
    # 물건은 그대로, 바탕에는 검은 그늘과 등이 번진 빛만 남긴다
    a = body + (1.0 - body) * np.clip(ga + shade * (1.0 - ga), 0.0, 1.0)
    lin = c * body[..., None] + (1.0 - body)[..., None] * glow * 0.55
    premul = np.dstack([small(tone(lin / np.maximum(a, 1e-3)[..., None]) * a[..., None]), small(a)])
    aa = premul[..., 3]
    # 가장자리로 갈수록 그늘과 빛이 0 이 되게 해 네모난 자국이 남지 않게 한다
    hh, ww = aa.shape
    yy, xx = np.mgrid[0:hh, 0:ww]
    edge = np.minimum(np.minimum(xx, ww - 1 - xx), np.minimum(yy, hh - 1 - yy)) / DOTS
    fade = smooth(0.0, min(7.0, edge_px), edge)
    rgb = premul[..., :3] / np.maximum(aa, 1e-3)[..., None]
    return np.dstack([np.clip(rgb, 0, 1), np.clip(aa * fade, 0, 1)])


JOBS = {
    "stage": stage,
    "target": target,
    "veil": veil,
    "prior": prior,
    "bracket": bracket,
    "bracket_cut": lambda r: bracket(r, 9.9),
}


def one(job):
    name, draft, f = job
    cv2.setNumThreads(2)
    t0 = time.time()
    rl, m = JOBS[name](4 if draft else 6)
    s = rl if isinstance(rl, np.ndarray) else shoot(rl, 24 if draft else 36, 12 if draft else 16, m).astype(np.float32)
    np.savez(f, img=s, out=m)
    return f"[ui] {name:11s} {s.shape[1]}x{s.shape[0]} {time.time() - t0:.0f}초"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--draft", action="store_true")
    ap.add_argument("--only", default="")
    ap.add_argument("--view", default="")
    ap.add_argument("--quality", type=int, default=90)
    a = ap.parse_args()
    cache = ROOT / "build" / "bake" / "ui"
    cache.mkdir(parents=True, exist_ok=True)
    only = [s for s in a.only.split(",") if s]
    todo = [(n, a.draft, cache / f"{n}.npz") for n in JOBS if not only or n in only or not (cache / f"{n}.npz").exists()]
    with Pool(min(5, len(todo) or 1)) as pool:
        for line in pool.imap(one, todo):
            print(line, flush=True)
    got, out = {}, {}
    for name in JOBS:
        z = np.load(cache / f"{name}.npz")
        got[name], out[name] = z["img"], float(z["out"])
    # 한 장에 모으기. 큰 것부터 줄지어 놓는다
    gap, width = 4, 848
    x = y = row = 0
    at = {}
    for name in sorted(got, key=lambda n: -got[n].shape[0]):
        h, w = got[name].shape[:2]
        if x + w > width:
            x, y, row = 0, y + row + gap, 0
        at[name] = (x, y)
        x += w + gap
        row = max(row, h)
    sheet = np.zeros((y + row, width, 4), np.float32)
    for name, (px, py) in at.items():
        h, w = got[name].shape[:2]
        sheet[py:py + h, px:px + w] = got[name]
    img = Image.fromarray((np.clip(sheet, 0, 1) * 255 + 0.5).astype(np.uint8))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.save(OUT, "WEBP", quality=a.quality, method=6, exact=True, alpha_quality=95)
    lines = ["class_name MarkSheet", "extends RefCounted", "", "# tools/bake/ui.py 가 적는다. 손으로 고치지 않는다.",
             "# 이름 -> [그림판에서의 네모(점), 바깥 여백(화면 픽셀)]", f"const DOTS: float = {float(DOTS)}", "const AT: Dictionary = {"]
    for name in JOBS:
        px, py = at[name]
        h, w = got[name].shape[:2]
        lines.append(f'\t"{name}": [Rect2({px}, {py}, {w}, {h}), {out[name]}],')
    lines.append("}")
    TABLE.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print(f"[ui] {OUT.name} {img.size[0]}x{img.size[1]} {OUT.stat().st_size / 1024:.1f}KB")
    if a.view:
        al = sheet[..., 3:]
        Image.fromarray(((sheet[..., :3] * al + np.array([0.20, 0.185, 0.165]) * (1 - al)) * 255).astype(np.uint8)).save(a.view)


if __name__ == "__main__":
    sys.exit(main())
