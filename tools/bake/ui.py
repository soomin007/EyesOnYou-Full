"""창과 버튼에 쓰는 강철판과 누름쇠를 3D 로 지어 굽는다. 결과는 한 장의 그림판(assets/ui/steel.webp)과 자리표(scripts/ui/SteelSheet.gd)다.

    python tools/bake/ui.py [--draft] [--view <그림.png>] [--only key_rest,plate]

판과 누름쇠는 앞에서 본 높이의 지도로 짓는다. 카메라가 조금 위에서 내려다보므로 아래쪽 옆면이 보이고, 거기서 두께가 읽힌다.
빛은 방의 그림과 같이 왼쪽 위에서 온다. 점마다 둘레의 지평선을 재어 하늘과 등이 가려지는 정도를 구하고, 옆면에 되비친 빛과
누름쇠 둘레의 등이 번지는 빛을 한 번 더 모은다.

아홉 조각으로 늘여 쓰므로 가장자리의 무늬는 PERIOD 마다 되풀이된다. 귀퉁이와 볼트는 늘어나지 않는다.
단위는 화면의 픽셀(1280x720 기준)이고 그림에는 한 픽셀을 점 두 개로 담는다.
"""
from __future__ import annotations

import argparse
import math
import re
import sys
import time
from multiprocessing import Pool
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "ui" / "steel.webp"
TABLE = ROOT / "scripts" / "ui" / "SteelSheet.gd"
DOTS = 2                 # 그림에 담는 촘촘함
ROOM = 44.0              # 지을 때의 귀퉁이. 등의 빛과 그늘이 이보다 멀리 닿지 않아야 가운데가 고르게 되풀이된다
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


def cut_rect(x, y, x0, y0, x1, y1, r, cut):
    """네 귀퉁이를 비스듬히 자른 네모. 자른 자리에 볼트가 앉는다."""
    d = rrect(x, y, x0, y0, x1, y1, r)
    cx, cy = (x0 + x1) * 0.5, (y0 + y1) * 0.5
    far = (np.abs(x - cx) + np.abs(y - cy) - ((x1 - x0) * 0.5 + (y1 - y0) * 0.5 - cut)) / math.sqrt(2.0)
    return -np.logaddexp(-d * 2.2, far * 2.2) / 2.2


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

NAVY = (0.0128, 0.0190, 0.0285)        # 판의 칠
CAP = (0.0262, 0.0372, 0.0535)         # 누름쇠의 칠. 판보다 한 단계 밝다
OXIDE = (0.0640, 0.0215, 0.0150)       # 위험한 누름쇠의 칠. 쇠에 바르는 붉은 녹막이다
COLLAR = (0.0150, 0.0185, 0.0235)
PRIMER = (0.105, 0.110, 0.112)
STEEL = (0.18, 0.185, 0.19)
VEIL = np.array([0.075, 0.60, 1.0], np.float32)


def near_corner(rl: Relief, e0, e1, reach, hurt=(1.0, 0.72, 0.62, 0.84)):
    """귀퉁이에 가까울수록 1. 물건은 귀퉁이부터 부딪혀 닳고, 늘어나는 자리에 큰 흠이 있으면 되풀이가 눈에 띈다.
    hurt 는 왼쪽 위, 오른쪽 위, 왼쪽 아래, 오른쪽 아래가 닳은 정도다. 넷이 똑같이 닳으면 꾸민 장식으로 보인다."""
    out = np.zeros(rl.x.shape, np.float32)
    for (cx, cy), k in zip(((e0, e0), (e1, e0), (e0, e1), (e1, e1)), hurt):
        out = np.maximum(out, k * smooth(reach, reach * 0.35, np.hypot(rl.x - cx, rl.y - cy)))
    return out


def wear(rl: Relief, where, near, seed, period, amount, sharp=1.0):
    """볼록한 모서리에서 칠이 벗겨진 자리. 밑칠이 먼저 드러나고 가운데에 쇠가 보인다.
    near 는 귀퉁이에 가까운 정도다. 늘어나는 변에는 벗겨진 자리를 두지 않고 닳아서 얇아진 칠만 둔다."""
    res = rl.res
    soft = cv2.GaussianBlur(rl.z, (0, 0), 0.9 * res)
    edge = np.clip((rl.z - soft) * 2.4 * sharp, 0.0, 1.0)
    big = fbm(rl.z.shape, 16.0, period, seed, res)
    small = fbm(rl.z.shape, 3.2, period, seed + 5, res)
    v = edge * near * (0.35 + 1.25 * big) + (small - 0.5) * 0.55 * near - (1.0 - amount)
    chip = smooth(0.0, 0.05, v) * where
    bare = smooth(0.10, 0.17, v) * where
    rl.paint(chip, PRIMER, 0.045, 0.62)
    rl.paint(bare, STEEL, 0.42, 0.36)
    rl.z -= chip * 0.16
    # 닿아서 닳은 모서리는 칠이 얇아져 조금 밝고 매끈하다
    rub = np.clip(edge * 0.50 * where * (1.0 - chip), 0.0, 0.26)[..., None]
    rl.base = rl.base * (1.0 - rub) + (rl.base * 2.4 + 0.006) * rub


def skin(rl: Relief, seed, period, amp=0.020, stain=0.10):
    """칠한 쇠의 살결. 구워 붙인 칠의 자잘한 알갱이와, 오래 써서 생긴 아주 옅은 얼룩. 글이 놓이는 자리라 밝기는 거의 그대로다."""
    s, res = rl.z.shape, rl.res
    rl.z += (fbm(s, 1.5, period, seed, res, 2) - 0.5) * amp * rl.body
    rl.z += (fbm(s, 7.0, period, seed + 2, res, 2) - 0.5) * amp * 1.6 * rl.body
    cloud = (fbm(s, 42.0, period, seed + 3, res, 3) - 0.5) * 2.0
    rl.base *= (1.0 + stain * cloud)[..., None]
    rl.rough = np.clip(rl.rough * (1.0 - 0.5 * stain * cloud), 0.1, 1.0)


def bolt(rl: Relief, cx, cy, turn, r=4.5):
    """육각 구멍이 난 둥근 머리 볼트. 옴폭한 자리에 앉아 있다."""
    x, y = rl.x - cx, rl.y - cy
    d = np.hypot(x, y)
    seat = smooth(r + 2.0, r + 0.9, d)
    ground = float(np.median(rl.z[(d > r + 2.4) & (d < r + 3.2)]))
    rl.z = np.where(d < r + 2.2, rl.z - 1.5 * seat, rl.z)
    head = np.sqrt(np.clip(1.0 - (d / (r * 1.28)) ** 2, 0.0, 1.0))
    top = ground - 1.5 + 3.3 * (head - math.sqrt(1.0 - 1.0 / 1.28 ** 2)) / (1.0 - math.sqrt(1.0 - 1.0 / 1.28 ** 2))
    inside = d < r
    a = np.arctan2(y, x) + turn
    hexa = d * np.cos((a + math.pi / 6) % (math.pi / 3) - math.pi / 6)
    hole = smooth(2.25, 1.95, hexa)
    rl.z = np.where(inside, np.maximum(rl.z, top) - 2.6 * hole, rl.z)
    rl.paint(smooth(r + 0.25, r - 0.15, d), (0.052, 0.054, 0.058), 0.30, 0.34)
    rl.paint(hole, (0.010, 0.010, 0.011), 0.05, 0.6)
    rl.paint(smooth(r - 0.1, r + 0.25, d) * smooth(r + 1.9, r + 0.7, d), (0.006, 0.0075, 0.010), 0.04, 0.6)


def plate(res, bolts=True):
    """큰 창의 강철판. 두께가 있는 테두리, 안쪽의 홈, 귀퉁이의 볼트.
    볼트가 없는 것은 작은 창에 쓴다. 두께도 얇아서 한 화면에 큰 판과 함께 놓여도 큰 판이 먼저 보인다."""
    m, c, mid = 16.0, ROOM if bolts else 18.0, 128.0 if bolts else 64.0
    w = m * 2 + ROOM * 2 + mid
    rl = Relief(w, w, res)
    e0, e1 = m, w - m
    d = rrect(rl.x, rl.y, e0, e0, e1, e1, 7.0)
    rl.body = d > 0.0
    slab = (10.0 if bolts else 6.0) * (0.56 * smooth(0.0, 0.9, d) + 0.44 * np.sqrt(np.clip(1.0 - np.clip(1.0 - (d - 0.5) / 4.0, 0.0, 1.0) ** 2, 0.0, 1.0)))
    inner = cut_rect(rl.x, rl.y, e0 + 11.0, e0 + 11.0, e1 - 11.0, e1 - 11.0, 5.0, 17.5 if bolts else 0.0) if bolts else rrect(rl.x, rl.y, e0 + 7.0, e0 + 7.0, e1 - 7.0, e1 - 7.0, 4.0)
    groove = smooth(-2.6, -1.7, inner) * smooth(0.35, -0.55, inner)
    rl.z = (slab - (2.3 if bolts else 1.5) * groove - 0.7 * smooth(-0.6, 0.4, inner)).astype(np.float32)
    rl.paint(rl.body, NAVY, 0.04, 0.46)
    rl.paint(groove * 0.75, np.array(NAVY) * 0.42, 0.04, 0.62)
    skin(rl, 11, mid, stain=0.08)
    wear(rl, rl.body * smooth(0.6, 0.0, inner), near_corner(rl, e0, e1, 40.0 if bolts else 15.0), 23, mid, 0.58)
    if bolts:
        for k, (sx, sy) in enumerate([(e0, e0), (e1, e0), (e0, e1), (e1, e1)]):
            bolt(rl, sx + (13.6 if sx == e0 else -13.6), sy + (13.6 if sy == e0 else -13.6), [0.2, 0.75, 0.5, 0.05][k])
    return rl, (m, c, mid)


def key(res, state, coat=None, seed=31):
    """판에 박힌 누름쇠. 쇠테(collar)와 어두운 틈, 그 속에서 솟은 뚜껑으로 되어 있다. 틈의 바닥에 등이 있다.
    held 는 눌린 채 걸려 있는 누름쇠다. 지금 열려 있는 탭처럼, 고른 자리는 아니지만 켜져 있는 것에 쓴다. 등은 켜지 않는다."""
    m, c, mid = 16.0, 15.0, 64.0
    w = m * 2 + ROOM * 2 + mid
    rl = Relief(w, w, res)
    e0, e1 = m, w - m
    d = rrect(rl.x, rl.y, e0, e0, e1, e1, 8.0)
    rl.body = d > 0.0
    well = rrect(rl.x, rl.y, e0 + 3.6, e0 + 3.6, e1 - 3.6, e1 - 3.6, 5.6)
    lift = {"rest": 0.0, "on": 3.0, "down": -5.0, "off": -4.0, "held": -3.6}[state]
    cap = rrect(rl.x, rl.y, e0 + 5.6, e0 + 5.6, e1 - 5.6, e1 - 5.6, 4.6)
    collar = 4.4 * (0.6 * smooth(0.0, 0.7, d) + 0.4 * smooth(0.4, 1.7, d))
    z = collar * smooth(0.45, -0.25, well)
    face = 8.6 + lift
    body = face * (0.74 * smooth(-0.15, 0.95, cap) + 0.26 * smooth(0.75, 3.1, cap))
    z = np.where(cap > -0.15, np.maximum(z, body), z)
    rl.z = z.astype(np.float32)
    rl.paint(rl.body, COLLAR, 0.05, 0.40)
    in_cap = smooth(0.0, 0.25, cap)
    rl.paint(smooth(-0.1, 0.35, well) * (1.0 - in_cap), (0.0035, 0.0042, 0.0055), 0.03, 0.7)
    tone = np.array(CAP if coat is None else coat) * {"rest": 1.0, "on": 1.34, "down": 1.05, "off": 0.42, "held": 1.10}[state]
    rl.paint(in_cap, tone, 0.04, 0.40)
    skin(rl, seed, mid, stain=0.0)       # 큰 누름쇠에서는 되풀이가 잦아 얼룩이 무늬로 보인다. 알갱이만 둔다
    near = near_corner(rl, e0, e1, 14.0)
    if state != "off":
        wear(rl, in_cap * smooth(3.6, 2.2, cap), near, seed + 3, mid, 0.50)
    wear(rl, rl.body * smooth(0.0, -0.4, well), near, seed + 9, mid, 0.46)
    if state in ("on", "down"):
        strip = smooth(0.15, 0.55, well) * smooth(0.10, -0.25, cap)
        rl.glow = (strip[..., None] * VEIL * 3.4).astype(np.float32)
        rl.paint(strip, (0.30, 0.42, 0.50), 0.04, 0.5)
    return rl, (m, c, mid)


def well(res):
    """뚜껑에 파인 네모난 창. 그림 위에 덮는다. 가운데는 비어 있고 둘레의 테와 안쪽 그늘만 있다."""
    m, c, mid = 4.0, 16.0, 32.0
    w = m * 2 + ROOM * 2 + mid
    rl = Relief(w, w, res)
    d = rrect(rl.x, rl.y, m, m, w - m, w - m, 5.0)
    hole = rrect(rl.x, rl.y, m + 2.2, m + 2.2, w - m - 2.2, w - m - 2.2, 3.4)
    rl.body = d > 0.0
    rl.z = (6.0 + 0.9 * smooth(0.0, 0.8, d) - 6.9 * smooth(0.0, 0.8, hole)).astype(np.float32)
    rl.paint(np.ones_like(d), np.array(CAP), 0.04, 0.42)
    rl.paint(smooth(0.2, 0.5, d), COLLAR, 0.05, 0.36)
    rl.paint(smooth(0.5, 0.9, hole), (0.5, 0.5, 0.5), 0.0, 0.9)
    rl.hole = hole
    return rl, (m, c, mid)


def cap(res):
    """글쇠 표시에 그리는 낮은 글쇠. 쇠테도 등도 없고 누름쇠의 절반 높이라 누르는 버튼과 헷갈리지 않는다."""
    m, c, mid = 5.0, 8.0, 16.0
    w = m * 2 + ROOM * 2 + mid
    rl = Relief(w, w, res)
    e0, e1 = m, w - m
    d = rrect(rl.x, rl.y, e0, e0, e1, e1, 4.6)
    rl.body = d > 0.0
    top = rrect(rl.x, rl.y, e0 + 2.4, e0 + 1.8, e1 - 2.4, e1 - 2.8, 3.2)
    z = 4.4 * (0.42 * smooth(0.0, 0.6, d) + 0.58 * smooth(-1.6, 0.8, top))
    rl.z = (z - 0.55 * smooth(0.6, 5.5, top)).astype(np.float32)         # 손가락이 닿는 면은 조금 옴폭하다
    rl.paint(rl.body, np.array(CAP) * 0.92, 0.04, 0.42)
    rl.paint(smooth(-0.4, 0.6, top), np.array(CAP) * 1.42, 0.04, 0.46)
    skin(rl, 71, mid, stain=0.0)
    return rl, (m, c, mid)


def slot(res, lit=False):
    """판에 얕게 파인 홈. 한 판 안에서 칸을 나누는 데 쓴다. 어느 바탕에나 덧그리도록 그늘과 빛만 남긴다.
    lit 이면 홈의 둘레를 따라 가는 등이 켜지고 바닥이 조금 밝아진다."""
    m, c, mid = 13.0 if lit else 3.0, 9.0, 32.0
    w = m * 2 + ROOM * 2 + mid
    rl = Relief(w, w, res)
    d = rrect(rl.x, rl.y, m, m, w - m, w - m, 5.0)
    rl.z = (4.0 - 1.5 * smooth(-0.7, 0.8, d)).astype(np.float32)
    rl.paint(np.ones_like(d), NAVY, 0.04, 0.46)
    rl.paint(smooth(0.3, 1.0, d), np.array(NAVY) * (1.75 if lit else 0.66), 0.04, 0.5)
    if lit:
        strip = smooth(0.75, 1.10, d) * smooth(2.45, 2.10, d)
        rl.glow = (strip[..., None] * VEIL * 2.0).astype(np.float32)
    return rl, (m, c, mid)


def rail(res, lit=False):
    """막대의 홈과 켜고 끄기의 홈. 높이 10px 에 맞춘 둥근 끝이고, 더 높게 늘이면 켜고 끄기의 홈이 된다. lit 은 속에 켜진 등이다."""
    m, c, mid = 11.0 if lit else 3.0, 5.0, 16.0
    w = m * 2 + ROOM * 2 + mid
    rl = Relief(w, w, res)
    d = rrect(rl.x, rl.y, m, m, w - m, w - m, 5.0)
    rl.z = (6.0 - 3.4 * smooth(-0.5, 0.9, d)).astype(np.float32)
    rl.paint(np.ones_like(d), NAVY, 0.04, 0.46)
    rl.paint(smooth(0.1, 0.8, d), (0.0040, 0.0052, 0.0070), 0.04, 0.5)
    if lit:
        lamp = smooth(2.5, 3.2, d)
        rl.glow = (lamp[..., None] * VEIL * 0.62).astype(np.float32)
    return rl, (m, c, mid)


def knob(res, on=False):
    """막대와 켜고 끄기의 손잡이. 가운데에 손톱이 걸리는 홈이 하나 있다."""
    m, sx, sy = 7.0, 18.0, 26.0
    rl = Relief(m * 2 + sx, m * 2 + sy, res)
    d = rrect(rl.x, rl.y, m, m, m + sx, m + sy, 4.0)
    rl.body = d > 0.0
    top = rrect(rl.x, rl.y, m + 1.8, m + 1.4, m + sx - 1.8, m + sy - 2.2, 3.0)
    z = 6.4 * (0.5 * smooth(0.0, 0.7, d) + 0.5 * smooth(-1.2, 1.2, top))
    nick = np.abs(rl.x - (m + sx * 0.5))
    ends = smooth(6.0, 7.0, rl.y - m) * smooth(6.0, 7.0, m + sy - rl.y)
    rl.z = (z - 1.7 * smooth(1.5, 0.5, nick) * ends).astype(np.float32)
    rl.paint(rl.body, np.array(CAP) * 1.3, 0.05, 0.36)
    rl.paint(smooth(-0.4, 0.6, top), np.array(CAP) * (3.6 if on else 2.5), 0.05, 0.40)
    rl.paint(smooth(1.6, 0.9, nick) * ends, np.array(CAP) * 0.5, 0.04, 0.6)
    skin(rl, 77, 32.0, stain=0.0)
    return rl, (m, 0.0, 0.0)


def screen(res):
    """쇠테 안에 어두운 유리를 끼운 화면. 남은 시간과 단말의 기록처럼 시설이 보여 주는 글이 여기에 뜬다."""
    m, c, mid = 14.0, 18.0, 64.0
    w = m * 2 + ROOM * 2 + mid
    rl = Relief(w, w, res)
    e0, e1 = m, w - m
    d = rrect(rl.x, rl.y, e0, e0, e1, e1, 6.0)
    rl.body = d > 0.0
    glass = rrect(rl.x, rl.y, e0 + 6.5, e0 + 6.5, e1 - 6.5, e1 - 6.5, 3.6)
    rim = 6.4 * (0.56 * smooth(0.0, 0.8, d) + 0.44 * np.sqrt(np.clip(1.0 - np.clip(1.0 - (d - 0.4) / 3.2, 0.0, 1.0) ** 2, 0.0, 1.0)))
    rl.z = (rim - 4.6 * smooth(-0.7, 0.4, glass)).astype(np.float32)
    rl.paint(rl.body, np.array(NAVY) * 1.35, 0.04, 0.44)
    rl.paint(smooth(-0.1, 0.4, glass), (0.0030, 0.0042, 0.0056), 0.05, 0.24)
    skin(rl, 53, mid, amp=0.014, stain=0.0)
    rl.z = np.where(glass > 0.3, 1.8, rl.z).astype(np.float32)           # 유리에는 칠의 알갱이가 없다
    wear(rl, rl.body * smooth(0.4, -0.4, glass), near_corner(rl, e0, e1, 16.0), 59, mid, 0.48)
    return rl, (m, c, mid)


def heart(res, lit=False):
    """체력 한 칸. 쇠테에 끼운 하트 모양의 유리이고, lit 이면 속의 등이 켜져 있다."""
    m, s = 9.0, 40.0
    rl = Relief(m * 2 + s, m * 2 + s, res)
    t = np.linspace(0.0, 2.0 * np.pi, 240, endpoint=False)
    hx = m + s * 0.5 + 16.0 * np.sin(t) ** 3 * s / 40.0
    hy = -(13.0 * np.cos(t) - 5.0 * np.cos(2 * t) - 2.0 * np.cos(3 * t) - np.cos(4 * t))
    hy = m + s * 0.5 + (np.where(hy > 0.0, 11.5 * np.tanh(hy / 11.5), hy) + 1.0) * s / 40.0      # 아래 끝을 눌러 짧고 둥글게 한다. HUD 의 하트와 같은 모양이다
    big = np.zeros(rl.x.shape, np.uint8)
    cv2.fillPoly(big, [np.int32(np.stack([hx, hy], 1) * res * 16)], 255, cv2.LINE_AA, 4)
    ins = cv2.distanceTransform((big > 127).astype(np.uint8), cv2.DIST_L2, 5) / res
    out = cv2.distanceTransform((big <= 127).astype(np.uint8), cv2.DIST_L2, 5) / res
    d = np.where(big > 127, ins, -out)                                   # 유리의 가장자리까지의 거리
    rl.body = d > -3.0
    rl.z = (3.4 * smooth(-3.0, -1.9, d) - 2.6 * smooth(-0.5, 0.5, d) + 1.5 * np.sqrt(np.clip(np.minimum(d, 7.0) / 7.0, 0.0, 1.0)) * (d > 0.0)).astype(np.float32)
    rl.paint(rl.body, np.array(CAP) * 1.5, 0.05, 0.36)
    rl.paint(smooth(-0.2, 0.3, d), (0.0085, 0.0125, 0.0120), 0.05, 0.16)
    if lit:
        core = smooth(0.2, 5.0, d)[..., None]
        rl.glow = (smooth(0.0, 0.8, d)[..., None] * (np.array([0.20, 1.05, 0.52]) * (1.0 - core) + np.array([0.62, 1.70, 1.10]) * core)).astype(np.float32)
    return rl, (m, 0.0, 0.0)


def disc(rl, cx, cy, r):
    return r - np.hypot(rl.x - cx, rl.y - cy)


def round_cap(res):
    """패드의 둥근 단추. 글쇠와 같은 재질이고 가운데가 조금 부풀었다. 글자의 색은 게임이 얹는다."""
    m, s = 5.0, 46.0
    rl = Relief(m * 2 + s, m * 2 + s, res)
    d = disc(rl, m + s * 0.5, m + s * 0.5, s * 0.5 - 0.5)
    rl.body = d > 0.0
    top = disc(rl, m + s * 0.5, m + s * 0.5 - 0.5, s * 0.5 - 2.8)
    dome = np.sqrt(np.clip(1.0 - np.clip(1.0 - top / (s * 0.5 - 2.8), 0.0, 1.0) ** 2, 0.0, 1.0))
    rl.z = (4.4 * (0.45 * smooth(0.0, 0.7, d) + 0.55 * smooth(-1.4, 0.8, top)) + 1.5 * dome * (top > 0.0)).astype(np.float32)
    rl.paint(rl.body, np.array(CAP) * 0.92, 0.04, 0.40)
    rl.paint(smooth(-0.4, 0.6, top), np.array(CAP) * 1.30, 0.04, 0.42)
    return rl, (m, 0.0, 0.0)


def mouse(res, left):
    """마우스. 눌러야 할 단추만 사격의 노랑이다."""
    m, sx, sy = 5.0, 34.0, 46.0
    rl = Relief(m * 2 + sx, m * 2 + sy, res)
    d = rrect(rl.x, rl.y, m, m, m + sx, m + sy, 16.0)
    rl.body = d > 0.0
    hump = np.sqrt(np.clip(1.0 - np.clip(1.0 - d / 11.0, 0.0, 1.0) ** 2, 0.0, 1.0))
    cx, cut = m + sx * 0.5, m + sy * 0.45
    seam = np.maximum(smooth(1.1, 0.5, np.abs(rl.x - cx)) * (rl.y < cut), smooth(1.1, 0.5, np.abs(rl.y - cut)))
    rl.z = (6.0 * hump - 1.2 * seam * (d > 1.0)).astype(np.float32)
    rl.paint(rl.body, np.array(CAP) * 1.45, 0.04, 0.40)
    side = (rl.x < cx) if left else (rl.x > cx)
    rl.paint(smooth(0.0, 0.6, d) * side * (rl.y < cut), (0.62, 0.42, 0.075), 0.04, 0.40)
    rl.paint(seam * (d > 0.4), np.array(CAP) * 0.30, 0.04, 0.6)
    wheel = rrect(rl.x, rl.y, cx - 2.6, m + 6.0, cx + 2.6, m + 16.0, 2.6)
    rl.z = np.maximum(rl.z, (6.0 * hump + 1.6 * smooth(0.0, 1.4, wheel)) * (wheel > 0.0)).astype(np.float32)
    rl.paint(smooth(-0.3, 0.3, wheel), np.array(CAP) * 0.55, 0.04, 0.5)
    return rl, (m, 0.0, 0.0)


def lamp(res):
    """쇠테에 박힌 작은 둥근 등. 흰 등으로 굽고 색은 게임이 입힌다."""
    m, s = 9.0, 14.0
    rl = Relief(m * 2 + s, m * 2 + s, res)
    c = m + s * 0.5
    d, bulb = disc(rl, c, c, s * 0.5), disc(rl, c, c, s * 0.5 - 2.2)
    rl.body = d > 0.0
    dome = np.sqrt(np.clip(1.0 - np.clip(1.0 - bulb / (s * 0.5 - 2.2), 0.0, 1.0) ** 2, 0.0, 1.0))
    rl.z = (2.6 * smooth(0.0, 0.8, d) - 1.2 * smooth(-0.4, 0.3, bulb) + 1.8 * dome * (bulb > 0.0)).astype(np.float32)
    rl.paint(rl.body, np.array(COLLAR), 0.05, 0.40)
    rl.paint(smooth(-0.2, 0.3, bulb), (0.10, 0.10, 0.10), 0.05, 0.20)
    core = smooth(0.0, 3.6, bulb)[..., None]
    rl.glow = (smooth(0.0, 0.6, bulb)[..., None] * (0.75 + 0.95 * core) * np.ones(3)).astype(np.float32)
    return rl, (m, 0.0, 0.0)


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
    return np.dstack([np.clip(tone(a), 0, 1), np.ones(a.shape[:2])]).astype(np.float32), (0.0, 0.0, 0.0)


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
    return rl, (m, 0.0, 0.0)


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
    return s, (2.0, 0.0, 0.0)


def lens(_res):
    """라이벌의 이름 앞에 앉는 작은 눈. 살아 있는 눈동자는 라이벌만의 것이다. 지름 22px."""
    n, k = 26 * int(DOTS), 8
    yy, xx = (np.mgrid[0:n * k, 0:n * k] + 0.5) / (DOTS * k)
    x, y = xx - 13.0, yy - 13.0
    q, r = np.hypot(x, y), 11.0
    v = np.zeros_like(q) + 0.034
    v = np.where(np.abs(q - r * 0.90) < 0.9, 0.86, v)
    v = np.where(q < r * 0.60, 0.52 + 0.16 * np.clip((x + y) / r, -1.0, 1.0), v)       # 홍채. 빛을 받는 쪽의 맞은편이 밝다
    v = np.where(np.abs(q - r * 0.58) < 0.7, 0.96, v)
    v = np.where(q < r * 0.25, 0.03, v)
    v = np.where(np.hypot(x + r * 0.18, y + r * 0.20) < r * 0.13, 1.0, v)
    a = (q < r).astype(np.float32)
    s = _shrink(np.dstack([v * a] * 3 + [a]).astype(np.float32), k)
    s[..., :3] /= np.maximum(s[..., 3:], 1e-4)
    return s, (2.0, 0.0, 0.0)


def bracket(_res, wide=18.0):
    """조준틀의 왼쪽 위 귀퉁이. 나머지 셋은 뒤집어 쓴다. 꺾인 점은 (8, 8)이고 팔의 길이는 18px 이다."""
    n, k = 32 * int(DOTS), 6
    yy, xx = (np.mgrid[0:n * k, 0:n * k] + 0.5) / (DOTS * k) - 8.0
    d = np.minimum(np.hypot(xx - np.clip(xx, 0.0, wide), yy), np.hypot(xx, yy - np.clip(yy, 0.0, 18.0)))
    a = np.maximum(0.95 * smooth(1.35, 0.85, d), 0.30 * np.exp(-d / 2.3) * smooth(7.6, 4.0, d))
    return np.dstack([np.ones((32 * int(DOTS),) * 2 + (3,), np.float32), _shrink(a.astype(np.float32), k)[..., 0]]), (8.0, 0.0, 0.0)


# ── 찍기 ──────────────────────────────────────────────────

def tone(c):
    c = np.maximum(c, 0.0)
    c = c * (1.0 + c / 3.2) / (1.0 + c)            # 등의 밝은 데가 하얗게 날아가지 않게 눌러 담는다
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1 / 2.4) - 0.055)


OVERLAY = ("slot", "slot_on", "rail", "rail_on")         # 바탕 위에 그늘과 빛만 덧그리는 조각


def shoot(rl: Relief, azims, steps, edge_px, window=False, overlay=False):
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
    if window:
        hole = see(smooth(0.4, 0.9, rl.hole))
        dark = np.clip(1.0 - fl, 0.0, 1.0) * hole
        cover = np.clip(body - hole, 0.0, 1.0)
        a = cover + dark * 0.85
        rgb = tone(small(c * cover[..., None] / 1.0)) / np.maximum(small(cover)[..., None], 1e-3)
        aa = small(a)
        rgb = rgb * (small(cover) / np.maximum(aa, 1e-3))[..., None]
        return np.dstack([np.clip(rgb, 0, 1), np.clip(aa, 0, 1)])
    if overlay:
        # 홈이 없는 판의 색과 견주어, 어두워진 만큼은 검은 막으로 밝아진 만큼은 흰 막으로 옮긴다. 등은 제 색으로 남긴다
        cold = tone(small(see(col - rl.glow)))
        plain = np.median(cold[:2].reshape(-1, 3), 0)
        lum = np.array([0.2126, 0.7152, 0.0722])
        dl = (cold @ lum) - float(plain @ lum)
        dark, lite = np.clip(-dl / float(plain @ lum), 0.0, 1.0), np.clip(dl / (1.0 - float(plain @ lum)), 0.0, 1.0)
        a, rgb = np.maximum(dark, lite), (lite > dark).astype(np.float32)[..., None] * np.array([0.66, 0.83, 1.0], np.float32)
        if rl.glow.any():
            lit = tone(small(np.maximum(c - see(col - rl.glow), 0.0)))
            la = np.clip(lit.max(-1) * 1.15, 0.0, 1.0)
            k_ = np.maximum(la + a * (1.0 - la), 1e-4)
            rgb = (lit / np.maximum(lit.max(-1), 1e-3)[..., None] * la[..., None] + rgb * (a * (1.0 - la))[..., None]) / k_[..., None]
            a = k_
        yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
        near = np.minimum(np.minimum(xx, a.shape[1] - 1 - xx), np.minimum(yy, a.shape[0] - 1 - yy)) / DOTS
        return np.dstack([np.clip(rgb, 0, 1), np.clip(a * smooth(0.0, min(7.0, edge_px), near), 0, 1)])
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


def tuck(s, m, c, mid):
    """넉넉한 귀퉁이로 지은 그림을 쓰는 크기로 줄인다. 귀퉁이의 안쪽 끝은 가운데의 되풀이로 부드럽게 넘어가 이음매가 없다."""
    a, big, n = int(m * DOTS), int(ROOM * DOTS), int(mid * DOTS)
    k, b = a + int(c * DOTS), max(1, int(min(5.0, c * 0.4) * DOTS))
    if c >= ROOM or mid <= 0.0:
        return s
    for _ in range(2):
        s = s.transpose(1, 0, 2)
        core = s[a + big:a + big + n]
        head, tail = s[:k].copy(), s[-k:].copy()
        w = smooth(0.0, 1.0, (np.arange(b) + 0.5) / b)[:, None, None]
        head[-b:] = head[-b:] * (1.0 - w) + core[-b:] * w
        tail[:b] = tail[:b] * w + core[:b] * (1.0 - w)
        s = np.concatenate([head, core, tail], 0)
    return s


JOBS = {
    "plate": lambda r: plate(r, True),
    "slab": lambda r: plate(r, False),
    "key_rest": lambda r: key(r, "rest"),
    "key_on": lambda r: key(r, "on"),
    "key_down": lambda r: key(r, "down"),
    "key_off": lambda r: key(r, "off"),
    "red_rest": lambda r: key(r, "rest", OXIDE),
    "red_on": lambda r: key(r, "on", OXIDE),
    "red_down": lambda r: key(r, "down", OXIDE),
    "well": lambda r: well(r),
    "key_held": lambda r: key(r, "held"),
    "cap": lambda r: cap(r),
    "slot": lambda r: slot(r),
    "slot_on": lambda r: slot(r, True),
    "rail": lambda r: rail(r),
    "rail_on": lambda r: rail(r, True),
    "knob": lambda r: knob(r),
    "knob_on": lambda r: knob(r, True),
    "screen": lambda r: screen(r),
    "heart": lambda r: heart(r),
    "heart_on": lambda r: heart(r, True),
    "round": lambda r: round_cap(r),
    "mouse_l": lambda r: mouse(r, True),
    "mouse_r": lambda r: mouse(r, False),
    "lamp": lambda r: lamp(r),
    "stage": lambda r: stage(r),
    "target": lambda r: target(r),
    "veil": lambda r: veil(r),
    "lens": lambda r: lens(r),
    "bracket": lambda r: bracket(r),
    "bracket_cut": lambda r: bracket(r, 9.9),
}


def lab_l(rgb):
    c = np.where(rgb <= 0.04045, rgb / 12.92, ((rgb + 0.055) / 1.055) ** 2.4)
    y = c @ np.array([0.2126, 0.7152, 0.0722])
    return np.where(y > 0.008856, 116 * np.cbrt(y) - 16, 903.3 * y)


def one(job):
    name, draft, f = job
    cv2.setNumThreads(2)
    t0 = time.time()
    rl, (m, c, mid) = JOBS[name](4 if draft else 6)
    s = rl if isinstance(rl, np.ndarray) else shoot(rl, 24 if draft else 36, 12 if draft else 16, m, name == "well", name in OVERLAY).astype(np.float32)
    np.savez(f, img=s, box=(m, c, mid))
    s = tuck(s, m, c, mid)
    if mid <= 0.0:
        return f"[ui] {name:9s} {s.shape[1]}x{s.shape[0]} {time.time() - t0:.0f}초"
    p0, p1 = int((m + c) * DOTS), int((m + c + mid) * DOTS)
    lv = lab_l(s[p0:p1, p0:p1, :3])
    return f"[ui] {name:9s} {s.shape[1]}x{s.shape[0]} {time.time() - t0:.0f}초  가운데 L {lv.mean():.1f} 폭 {np.percentile(lv, 99) - np.percentile(lv, 1):.2f}"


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
    got, meta = {}, {}
    for name in JOBS:
        z = np.load(cache / f"{name}.npz")
        meta[name] = [float(v) for v in z["box"]]
        got[name] = tuck(z["img"], *meta[name])
    # 한 장에 모으기. 큰 것부터 줄지어 놓는다
    gap, width = 4, 1024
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
    lines = ["class_name SteelSheet", "extends RefCounted", "", "# tools/bake/ui.py 가 적는다. 손으로 고치지 않는다.",
             "# 이름 -> [그림판에서의 네모(점), 바깥 여백, 귀퉁이, 되풀이되는 길이(화면 픽셀)]", f"const DOTS: float = {float(DOTS)}", "const AT: Dictionary = {"]
    for name in JOBS:
        px, py = at[name]
        h, w = got[name].shape[:2]
        m, c, mid = meta[name]
        lines.append(f'\t"{name}": [Rect2({px}, {py}, {w}, {h}), {m}, {c}, {mid}],')
    lines.append("}")
    TABLE.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print(f"[ui] {OUT.name} {img.size[0]}x{img.size[1]} {OUT.stat().st_size / 1024:.1f}KB")
    if a.view:
        al = sheet[..., 3:]
        Image.fromarray(((sheet[..., :3] * al + np.array([0.20, 0.185, 0.165]) * (1 - al)) * 255).astype(np.uint8)).save(a.view)


if __name__ == "__main__":
    sys.exit(main())
