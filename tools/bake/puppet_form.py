"""최종 보스의 새 몸을 견주어 보려고 거칠게 빚은 모양. 방향이 정해질 때까지 멈춰 둔 일이고, 게임은 이 파일을 쓰지 않는다. 가면과 손과 마디를 numpy 의 거리 함수로 빚는다(tools/bake/puppet.py 가 쓴다).

자리의 단위는 게임의 px 이고 보스가 요원의 줄(깊이 0)에 있을 때의 크기다. x 오른쪽, y 아래, z 보는 쪽이다.
"""

from __future__ import annotations

import numpy as np

F = np.float32


def g(x, a, w):
    return np.exp(-((x - a) / w) ** 2)


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def smin(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0.0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def smax(a, b, k):
    return -smin(-a, -b, k)


# ── 가면 ──────────────────────────────────────────────────
# 한 점(CORE)에서 바깥으로 쏜 줄이 겉에 닿는 거리로 모양을 적는다. 그래서 겉의 어느 자리든 방향 하나로 정해지고, 거리 격자와 게임의 삼각형이 같은 함수에서 나온다.

HIGH = 72.0                                             # 가면의 반높이
CORE = np.array([0.0, -4.0, -46.0], F)


def disk(u, v):
    """네모를 둥근 판으로 편다. 네모의 가장자리가 가면의 테두리에 꼭 맞는다"""
    return u * np.sqrt(1.0 - v * v / 2.0), v * np.sqrt(1.0 - u * u / 2.0)


def brim_angle(ph):
    """앞에서 잰 테두리의 각. ph 는 화면에서 본 쪽이다"""
    side, top, low = np.radians(57.0), np.radians(56.0), np.radians(63.0)
    s = np.sin(ph)
    return np.where(s < 0.0, side + (top - side) * s * s, side + (low - side) * np.abs(s) ** 1.6)


def way(dx, dy):
    r, ph = np.sqrt(dx * dx + dy * dy), np.arctan2(dy, dx)
    al = r * brim_angle(ph)
    return np.stack([np.sin(al) * np.cos(ph), np.sin(al) * np.sin(ph), np.cos(al)], -1)


def egg(d, slim=1.0):
    """매끈한 얼굴의 바탕까지의 거리. 앞은 평평하고 턱은 뒤로 물러나지 않는다"""
    R = np.full(d.shape[:-1], 80.0, F)
    for _ in range(40):
        p = CORE + d * R[..., None]
        y = p[..., 1] / HIGH
        wide = 60.0 * slim * (1.0 - 0.30 * ss(0.10, 1.12, y) ** 1.25 - 0.10 * ss(-0.2, -1.1, y))
        q = np.abs((p[..., 1] - 1.0) / 78.0)
        deep = 72.0 + 5.0 * ss(-0.3, 1.0, y)
        f = np.abs(p[..., 0] / wide) ** 2.25 + q ** 2.6 + np.abs((p[..., 2] - CORE[2]) / deep) ** 2.0
        R = R * f ** -0.42
    return R


def carved(x, y):
    """얼굴의 굴곡. 자리도 돌려주는 값도 가면의 반높이에 견준 것이다"""
    ax = np.sqrt(x * x + 0.0004)
    h = np.zeros_like(x)
    ex, ey = 0.300, -0.050                                    # 눈의 가운데
    # 이마의 턱에서 코로 이어지는 한 줄과 그 밑의 골짜기
    brow = -0.285 - 0.045 * np.cos(np.clip((ax - 0.33) / 0.33, -1, 1) * np.pi / 2) + 0.16 * ss(0.38, 0.66, ax)
    h += 0.026 * g(y, brow, 0.105) * ss(0.04, 0.20, ax) * (1 - ss(0.46, 0.74, ax))
    sock = np.sqrt(((ax - ex) / 0.285) ** 2 + ((y - ey + 0.030) / 0.190) ** 2)
    h -= 0.088 * np.exp(-1.35 * sock ** 2.4)
    # 감은 눈. 눈알이 밀어 올린 둥근 눈꺼풀이고, 아래로 휜 금 하나로 닫힌다
    lid = ((ax - ex) / 0.225) ** 2 + ((y - ey - 0.004) / 0.150) ** 2
    h += 0.080 * np.exp(-1.15 * lid ** 1.35)
    t = (ax - ex) / 0.200
    line = ey + 0.022 + 0.066 * (1 - t * t) - 0.020 * t
    on = 1 - ss(0.80, 1.10, np.abs(t))
    under = ss(-0.004, 0.012, y - line)                      # 위 눈꺼풀이 아래 눈꺼풀을 덮는다
    h -= 0.017 * under * np.exp(-np.clip(y - line, 0, 1) / 0.055) * on
    h -= 0.012 * g(y, line + 0.003, 0.0100) * on
    h -= 0.0075 * g(y, ey - 0.082 + 0.040 * t * t, 0.017) * (1 - ss(0.70, 1.10, np.abs(t)))      # 눈꺼풀 위의 옅은 골
    # 코. 콧등은 가늘고 곧다
    ny = np.clip((y + 0.24) / 0.56, 0, 1)
    high = 0.044 + 0.138 * ny ** 1.5
    wide = 0.054 + 0.026 * ny ** 1.5
    along = ss(-0.46, -0.12, y) * (1 - ss(0.312, 0.372, y))
    h += high * along * np.exp(-np.abs(ax / wide) ** 2.0 * 0.85)
    h += 0.036 * np.exp(-((x / 0.058) ** 2 + ((y - 0.285) / 0.058) ** 2))
    h += 0.046 * np.exp(-(((ax - 0.074) / 0.036) ** 2 + ((y - 0.312) / 0.042) ** 2))
    h -= 0.020 * np.exp(-(((ax - 0.036) / 0.022) ** 2 + ((y - 0.358) / 0.016) ** 2))
    # 입. 작고 도톰하며 입꼬리가 아주 조금 올라간다
    h -= 0.009 * np.exp(-((x / 0.024) ** 2)) * ss(0.37, 0.42, y) * (1 - ss(0.46, 0.50, y))
    t = ax / 0.172
    ml = 0.553 - 0.024 * t ** 2 + 0.010 * np.exp(-(t / 0.32) ** 2)
    mon = np.exp(-np.abs(t / 0.93) ** 5)
    h += 0.036 * np.exp(-((x / 0.25) ** 2 + ((y - 0.555) / 0.17) ** 2))
    up = 0.050 * (1 - 0.45 * np.minimum(t, 1)) + 0.008 * np.exp(-((ax - 0.050) / 0.030) ** 2) - 0.006 * np.exp(-(x / 0.024) ** 2)
    a = (ml - y) / up                                          # 0 은 입술이 만나는 줄, 1 은 윗입술의 끝
    h += 0.030 * mon * np.where(a > 0, np.exp(-(np.abs(a - 0.35) / 0.55) ** 2.4), np.exp(-(0.35 / 0.55) ** 2.4) * np.exp(np.minimum(a, 0) * 6))
    lo = 0.070 * (1 - 0.40 * np.minimum(t, 1) ** 2)
    a = (y - ml) / lo
    h += 0.038 * mon * np.where(a > 0, np.exp(-(np.abs(a - 0.45) / 0.55) ** 2.4), np.exp(-(0.45 / 0.55) ** 2.4) * np.exp(np.minimum(a, 0) * 6))
    h -= 0.020 * g(y, ml, 0.0110) * np.exp(-np.abs(t / 1.02) ** 6)
    h -= 0.010 * np.exp(-(((ax - 0.185) / 0.022) ** 2 + ((y - 0.530) / 0.026) ** 2))      # 입꼬리의 우물
    h -= 0.022 * np.exp(-((x / 0.14) ** 2 + ((y - 0.698) / 0.046) ** 2))
    # 턱과 광대
    h += 0.050 * np.exp(-((x / 0.21) ** 2 + ((y - 0.830) / 0.125) ** 2))
    h += 0.026 * np.exp(-(((ax - 0.42) / 0.20) ** 2 + ((y - 0.17) / 0.18) ** 2))
    h -= 0.014 * np.exp(-(((ax - 0.36) / 0.14) ** 2 + ((y - 0.47) / 0.20) ** 2))
    return h


def face_reach(d, slim=1.0):
    R = egg(d, slim)
    p = CORE + d * R[..., None]
    return R + carved(p[..., 0] / HIGH / slim, p[..., 1] / HIGH) * HIGH


class Mask:
    """가면의 거리 함수. 방향마다의 거리를 판에 미리 재어 두고 찾아 쓴다"""

    N = 1200
    SPAN = 2.35                    # 판이 담는 기울기(x/z). 67도까지다

    def __init__(self, slim: float = 1.0, thick: float = 4.5):
        import cv2
        self.cv2, self.thick, self.slim = cv2, thick, slim
        t = np.linspace(-self.SPAN, self.SPAN, self.N, dtype=F)
        X, Y = np.meshgrid(t, t)
        d = np.stack([X, Y, np.ones_like(X)], -1)
        d /= np.linalg.norm(d, axis=-1, keepdims=True)
        self.R = face_reach(d, slim).astype(F)
        p = CORE + d * self.R[..., None]
        n = np.cross(np.gradient(p, axis=1), np.gradient(p, axis=0))
        n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-9)
        self.cos = np.abs((n * d).sum(-1)).astype(F)

    def look(self, img, tx, ty):
        k = (self.N - 1) / (2.0 * self.SPAN)
        shape = tx.shape
        a = (np.clip((tx + self.SPAN) * k, 0, self.N - 1)).astype(F).reshape(1, -1)
        b = (np.clip((ty + self.SPAN) * k, 0, self.N - 1)).astype(F).reshape(1, -1)
        out = np.empty(a.shape[1], F)
        step = 30000
        for i in range(0, a.shape[1], step):
            out[i:i + step] = self.cv2.remap(img, a[:, i:i + step], b[:, i:i + step], self.cv2.INTER_LINEAR)[0]
        return out.reshape(shape)

    def skin(self, p):
        """겉까지의 거리(안쪽이 음수)와 테두리까지의 거리(안쪽이 음수)"""
        v = p - CORE
        L = np.linalg.norm(v, axis=-1)
        z = np.maximum(v[..., 2], 0.36 * L)
        tx, ty = v[..., 0] / z, v[..., 1] / z
        d = (L - self.look(self.R, tx, ty)) * np.maximum(self.look(self.cos, tx, ty), 0.35)
        al = np.arccos(np.clip(v[..., 2] / np.maximum(L, 1e-6), -1, 1))
        return d, L * (al - brim_angle(np.arctan2(v[..., 1], v[..., 0])))

    def far(self, p):
        d, rim = self.skin(p)
        return smax(np.maximum(d, -(d + self.thick)), rim, 2.4)


# ── 손 ────────────────────────────────────────────────────
# 오른손을 적고 왼손은 뒤집는다. 손의 자리는 손목이 원점이고, 세 축은 S(엄지 쪽), A(손끝 쪽), D(손등 쪽)다.

FINGERS = {                       # 밑마디의 자리(S, A, D), 마디 셋의 길이, 밑과 끝의 반지름
    "index": ((16.5, 53.0, 1.0), (33.0, 20.5, 16.0), 6.3, 3.5),
    "middle": ((5.5, 56.0, 2.2), (37.0, 23.5, 17.0), 6.5, 3.6),
    "ring": ((-5.8, 53.5, 1.4), (34.0, 21.5, 16.5), 6.1, 3.4),
    "little": ((-16.0, 47.5, -0.8), (26.0, 16.0, 14.5), 5.2, 3.0),
}
THUMB = ((13.0, 13.0, -4.0), (27.0, 23.0, 18.0), 8.0, 4.3)


def bend(f, deg):
    """손등에서 손바닥 쪽으로 굽힌다. f 의 줄은 S, A, D 다"""
    c, s = np.cos(np.radians(deg)), np.sin(np.radians(deg))
    S, A, D = f
    return np.array([S, A * c - D * s, D * c + A * s])


def fan(f, deg):
    """엄지 쪽으로 벌린다"""
    c, s = np.cos(np.radians(deg)), np.sin(np.radians(deg))
    S, A, D = f
    return np.array([S * c - A * s, A * c + S * s, D])


def bones(pose: dict) -> list[dict]:
    """마디의 목록. at 은 마디의 밑, f 는 세 축(줄마다 S, A, D)이다"""
    out = []
    for i, (name, (root, long, r0, r1)) in enumerate(FINGERS.items()):
        f = fan(np.eye(3), pose["fan"][i])
        at = np.array(root, float)
        rs = np.linspace(r0, r1, 4)
        for j in range(3):
            f = bend(f, pose["bend"][i][j])
            out.append({"finger": name, "j": j, "at": at, "f": f, "long": long[j], "r": (rs[j], rs[j + 1])})
            at = at + f[1] * long[j]
        out[-1]["tip"] = at
    root, long, r0, r1 = THUMB
    out_, over, b1, b2 = pose["thumb"]           # 옆으로 벌린 각, 손바닥 쪽으로 넘긴 각, 두 마디를 굽힌 각
    # 엄지는 다른 손가락과 직각에 가깝게 돌아앉아 있다
    A = np.array([np.sin(np.radians(out_)), np.cos(np.radians(out_)), 0.0])
    D0 = np.array([np.cos(np.radians(out_)), -np.sin(np.radians(out_)), 0.0])
    D = D0 * 0.80 + np.array([0.0, 0.0, 0.60])
    c, s = np.cos(np.radians(over)), np.sin(np.radians(over))
    A = A * c - np.array([0.0, 0.0, 1.0]) * s
    D = D - A * (D @ A)
    D /= np.linalg.norm(D)
    f = np.array([np.cross(A, D), A, D])
    at = np.array(root, float)
    rs = np.linspace(r0, r1, 4)
    for j in range(3):
        f = bend(f, [0.0, b1, b2][j])
        out.append({"finger": "thumb", "j": j, "at": at, "f": f, "long": long[j], "r": (rs[j], rs[j + 1])})
        at = at + f[1] * long[j]
    out[-1]["tip"] = at
    return out


def limb(p, long, r1, r2):
    """y 를 따라 놓인, 양 끝의 굵기가 다른 둥근 막대"""
    x = np.sqrt(p[..., 0] ** 2 + p[..., 2] ** 2)
    y = p[..., 1]
    k = (r1 - r2) / long
    a = np.sqrt(max(1.0 - k * k, 1e-6))
    q = np.stack([x, y], -1)
    m = q[..., 0] * a + q[..., 1] * k
    t = q[..., 1] * a - q[..., 0] * k
    d0 = np.sqrt(x * x + y * y) - r1
    d1 = np.sqrt(x * x + (y - long) ** 2) - r2
    return np.where(t < 0.0, d0, np.where(t > a * long, d1, m - r1))


GAP = 0.9                         # 마디 사이에 벌어진 틈(px)


def phalanx(p, long, r1, r2, last):
    """손가락 마디 하나의 세라믹 껍데기. 가운데가 조금 잘록하고, 밑은 앞 마디의 공을 감싸게 오목하다"""
    t = np.clip(p[..., 1] / long, 0.0, 1.0)
    q = p.copy()
    q[..., 2] = np.where(q[..., 2] < 0.0, q[..., 2] * 0.94, q[..., 2] * 1.07)      # 손바닥 쪽이 도톰하다
    end = long - (0.0 if last else r2 * 0.35)
    d = limb(q, end, r1 * 1.02, r2 * (0.86 if last else 0.98)) + 0.10 * r1 * np.sin(np.pi * np.clip(t * 1.05, 0, 1)) ** 2
    cup = r1 * 1.06 + GAP - np.linalg.norm(p, axis=-1)                        # 공이 들어앉는 자리
    d = smax(d, cup, 0.8)
    return smax(d, -(p[..., 1] - r1 * 0.30), 0.8)


def palm(p):
    """손바닥. 손등은 평평하고 손목으로 가며 좁아진다"""
    d = np.full(p.shape[:-1], 1e3, F)
    for root, long, r0, _ in FINGERS.values():
        a = np.array([root[0] * 0.52, 8.0, 0.0])
        b = np.array([root[0], root[1] - r0 * 0.9, root[2] - 0.5])
        v = b - a
        L = float(np.linalg.norm(v))
        A = v / L
        S = np.array([1.0, 0, 0]) - A * A[0]
        S /= np.linalg.norm(S)
        D = np.cross(S, A)
        q = p - a
        q = np.stack([q @ S, q @ A, q @ D], -1)
        d = smin(d, limb(q, L, 9.0, r0 * 1.16), 6.0)
    # 엄지 밑의 두둑
    q = p - np.array([11.0, 20.0, -6.0])
    d = smin(d, np.sqrt((q[..., 0] / 1.0) ** 2 + (q[..., 1] / 1.7) ** 2 + (q[..., 2] / 0.9) ** 2) - 8.5, 7.0)
    d = smax(d, p[..., 2] - 7.4, 4.0)                                         # 손등을 평평하게 깎는다
    for root, long, r0, _ in FINGERS.values():                                # 손가락의 공이 들어앉는 자리
        d = smax(d, r0 * 0.98 + GAP - np.linalg.norm(p - np.array(root), axis=-1), 0.8)
    return smax(d, 7.0 + GAP - np.linalg.norm(p - np.array([0.0, 0.0, 0.0]), axis=-1), 0.8)


def hand(pose: dict, flip: bool = False):
    """손 하나의 거리 함수. (거리, 갈래)를 돌려준다. 갈래는 0 세라믹, 1 관절의 공, 2 손목의 쇠테다"""
    row = bones(pose)
    turn = np.array(pose["turn"], float)          # 줄마다 S, A, D 가 화면의 어느 쪽인가

    def f(p):
        q0 = p * np.array([-1.0, 1.0, 1.0]) if flip else p
        q0 = np.stack([q0 @ turn[0], q0 @ turn[1], q0 @ turn[2]], -1).astype(F)
        d = palm(q0)
        k = np.zeros(d.shape, np.uint8)

        def add(e, what):
            nonlocal d, k
            k = np.where(e < d, what, k).astype(np.uint8)
            d = np.minimum(d, e)

        for b in row:
            if b.get("gone"):
                continue
            q = q0 - b["at"]
            q = np.stack([q @ b["f"][0], q @ b["f"][1], q @ b["f"][2]], -1)
            near = np.linalg.norm(q - np.array([0.0, b["long"] * 0.5, 0.0]), axis=-1) - b["long"] * 0.5 - b["r"][0] * 1.5
            if near.min() > 6.0:
                add(near, 0)
                continue
            add(np.where(near > 6.0, near, phalanx(q, b["long"], b["r"][0], b["r"][1], b["j"] == 2)), 0)
            add(np.linalg.norm(q, axis=-1) - b["r"][0] * 0.86, 1)
        # 손목의 공과 쇠테
        add(np.linalg.norm(q0, axis=-1) - 6.4, 1)
        y = q0[..., 1]
        ring = np.sqrt((np.sqrt((q0[..., 0] / 1.18) ** 2 + (q0[..., 2] * 1.05) ** 2) - 8.6) ** 2 + np.maximum(np.abs(y + 7.0) - 4.2, 0.0) ** 2) - 1.5
        add(ring, 2)
        return d, k

    f.tips = [turn.T @ b["tip"] for b in row if "tip" in b]
    return f


# 손 모양. turn 의 줄은 손의 S(엄지 쪽), A(손끝 쪽), D(손등 쪽)가 화면의 어느 쪽인지다
def frame(a, d):
    A = np.array(a, float)
    A /= np.linalg.norm(A)
    D = np.array(d, float)
    D -= A * (D @ A)
    D /= np.linalg.norm(D)
    return np.array([np.cross(A, D), A, D])


POSES = {
    # 실을 당긴다. 손목이 높고 손가락이 저마다 다른 깊이로 내려온다
    "pull": {"fan": (7.0, 1.0, -4.0, -11.0), "bend": ((34.0, 40.0, 20.0), (50.0, 46.0, 24.0), (42.0, 40.0, 22.0), (22.0, 30.0, 16.0)), "thumb": (38.0, 40.0, 12.0, 18.0), "turn": frame((0.10, 0.62, 0.62), (0.05, -0.70, 0.70))},
    # 활짝 편다
    "open": {"fan": (16.0, 4.0, -8.0, -20.0), "bend": ((6.0, 12.0, 8.0), (4.0, 10.0, 8.0), (8.0, 12.0, 8.0), (10.0, 14.0, 10.0)), "thumb": (58.0, 12.0, 6.0, 8.0), "turn": frame((-0.18, -0.95, 0.28), (0.0, 0.28, -1.0))},
}


# ── 거푸집 ────────────────────────────────────────────────

def cast(f, paint, lo, hi, vox):
    """거리 함수를 격자에 잰다. 성긴 격자로 먼저 재고 겉에서 가까운 덩이만 촘촘히 다시 잰다. 거리는 칸의 수로 적는다"""
    B = 4
    n = [int(np.ceil((h - l) / vox / B)) for l, h in zip(lo, hi)]
    axis = [np.asarray(l + (np.arange(c, dtype=F) + 0.5) * B * vox, F) for l, c in zip(lo, n)]
    Z, Y, X = np.meshgrid(axis[2], axis[1], axis[0], indexing="ij")
    rough = f(np.stack([X, Y, Z], -1))[0].astype(F)
    near = np.repeat(np.repeat(np.repeat(np.sign(rough) * np.maximum(np.abs(rough) - B * vox * 0.9, 0.2 * vox), B, 0), B, 1), B, 2).astype(np.float16)
    near = near / vox
    look = np.full(near.shape + (4,), 128, np.uint8)
    hot = np.argwhere(np.abs(rough) < B * vox * 1.9)
    off = np.stack(np.meshgrid(np.arange(B), np.arange(B), np.arange(B), indexing="ij"), -1).reshape(-1, 3)
    step = 24000
    for i in range(0, len(hot), step):
        c = (hot[i:i + step, None] * B + off[None]).reshape(-1, 3)
        p = np.stack([lo[a] + (c[:, 2 - a].astype(F) + 0.5) * vox for a in range(3)], -1).astype(F)
        d, k = f(p)
        near[c[:, 0], c[:, 1], c[:, 2]] = d / vox
        look[c[:, 0], c[:, 1], c[:, 2]] = paint(p, k)
    return near, look
