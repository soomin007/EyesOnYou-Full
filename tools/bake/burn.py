#!/usr/bin/env python3
"""소각로와 드럼통의 불길을 흐름을 풀어 만든다(story.py 의 disposal_destroy 와 end_destroy_hi 가 부른다).

    python tools/bake/burn.py 그림.jpg [--what kiln|drum] [--n 8] [--every 5]      표 하나로 본다

격자에 공기의 흐름을 풀고(부력, 소용돌이, 새지 않는 흐름), 쇠살 밑의 일곱 자리에서 솟는 것이 그 흐름을 타고 오르며 가장자리부터 타 없어진다.
자리를 띄워 두었으므로 다 타오른 때에도 혀 사이에 틈이 남는다. 노즐에서 심은 가는 결은 흐름에 실려 늘어나 불길의 속결이 된다.
사진기가 셔터를 연 동안을 겹쳐 담으므로 빠른 데는 번지고 느린 데는 또렷하다.

그림에는 색이 없다. 빛의 세기만 담고(0 ~ TOP), 색과 높이는 게임의 셰이더(flame_film.gdshader)가 정한다. 아래의 paint 는 그 셰이더와 같은 셈이다.
같은 값이면 언제나 같은 불이 나온다.
"""

from __future__ import annotations

import argparse
import sys

import cv2
import numpy as np

SUB = 8                              # 한 장(1/24초)을 몇 번에 나누어 푸는가
OPEN = 5                             # 그 가운데 셔터가 열려 있는 만큼
FPS = 24.0 * SUB
TOP = 1.6                            # 그림에 담는 가장 밝은 값
JETS = 7
SEED = 88                            # 여섯을 견주어 장마다의 밝기가 가장 고른 것을 골랐다


def _solve(div: np.ndarray, inv: np.ndarray) -> np.ndarray:
    """좌우는 이어지고 위아래는 막힌 상자에서 압력을 푼다"""
    h = div.shape[0]
    both = np.concatenate([div, div[::-1]], 0)
    return np.fft.irfft2(np.fft.rfft2(both) * inv, s=both.shape)[:h].astype(np.float32)


def _drift(img: np.ndarray, mx: np.ndarray, my: np.ndarray) -> np.ndarray:
    return cv2.remap(img, mx, my, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)


def _row(rng: np.random.Generator, w: int, s: float) -> np.ndarray:
    v = np.pad(rng.normal(0.0, 1.0, w).astype(np.float32), 96, mode="wrap")[None]
    v = cv2.GaussianBlur(v, (0, 0), s)[0, 96:-96]
    return v / max(1e-6, float(v.std()))


def ease(a: float, b: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def _shine(f: np.ndarray, s: np.ndarray, age: np.ndarray) -> np.ndarray:
    """타는 정도 f, 결 s, 솟은 뒤의 시간 age 에서 빛의 세기로. 바깥의 막이 밝고 속은 비어 있으며 오를수록 식는다"""
    return ease(0.02, 0.34, f) * (1.0 - 0.45 * ease(0.40, 0.95, f)) * np.exp(0.34 * s) * (0.30 + 0.70 * np.exp(-age / 0.55))


def sheet(w: int, h: int, n: int, seed: int, warm: float = 1.3, tall: float = 1.9, power: float = 1.2, wide: float = 0.70, burn: float = 2.1, gust: float = 1.6,
          jets: int = JETS, span: tuple[float, float] = (0.0, 1.0), unit: float = 0.0) -> np.ndarray:
    """불길 한 겹을 초당 24장으로 담는다. (n, h, w) 의 빛의 세기다.
    낮은 격자에서 풀어 위로 tall 배 늘인다. 빠르게 솟는 불은 옆보다 위로 길게 찢어지기 때문이다.
    jets 는 솟는 자리의 수, span 은 그 자리들이 놓인 폭(0 ~ 1), unit 은 불길의 결과 빠르기를 정하는 크기다(소각로의 290px 너비가 1)"""
    rng = np.random.default_rng(seed)
    full, h = h, round(h / tall)
    pad = w // 6
    W, H = w + pad * 2, h + 24
    kx, ky = np.fft.rfftfreq(W) * 2.0 * np.pi, np.fft.fftfreq(H * 2) * 2.0 * np.pi
    k2 = (2.0 - 2.0 * np.cos(kx))[None, :] + (2.0 - 2.0 * np.cos(ky))[:, None]
    inv = np.where(k2 > 1e-9, -1.0 / np.maximum(k2, 1e-9), 0.0)
    X, Y = np.meshgrid(np.arange(W, dtype=np.float32), np.arange(H, dtype=np.float32))
    u, v, f, s, age = (np.zeros((H, W), np.float32) for _ in range(5))
    dt, unit = 1.0 / FPS, unit or w / 290.0
    deep = max(4, int(6 * unit))
    ramp = np.linspace(0.3, 1.0, deep, dtype=np.float32)[:, None]
    lift = 1.0 - np.clip(Y / H, 0.0, 1.0)
    # 솟는 자리마다 굵기와 세기가 다르고, 저마다 다른 때에 커졌다 작아진다
    each = (span[1] - span[0]) / jets
    at = span[0] + (np.arange(jets) + 0.5 + rng.uniform(-0.30, 0.30, jets)) * each
    fat = rng.uniform(0.70, 1.45, jets) * wide * each
    amp, spd, ph, walk = rng.uniform(0.74, 1.0, jets), rng.uniform(3.2, 7.4, jets), rng.uniform(0.0, 6.28, jets), rng.uniform(1.0, 2.6, jets)
    fine = [(_row(rng, W, k * unit), rng.uniform(-60.0, 60.0) * unit) for k in (1.3, 3.2)]
    x = (X[0] - pad) / w
    out, acc, t, tick, first = [], np.zeros((H, W), np.float32), 0.0, 0, round(warm * FPS)
    while len(out) < n:
        row = np.zeros(W, np.float32)
        for j in range(jets):
            c = at[j] + 0.25 * each * np.sin(t * walk[j] + ph[j])
            g = amp[j] * (0.84 + 0.18 * np.sin(t * spd[j] + ph[j] * 2.0) + 0.12 * np.sin(t * spd[j] * 2.3 + ph[j]))
            row = np.maximum(row, g * np.clip(1.35 * (1.0 - ((x - c) / fat[j]) ** 2), 0.0, 1.0))
        new = np.clip(row * (0.45 + 0.62 * power), 0.0, 1.0)[None] * ramp
        f[-deep:] = np.maximum(f[-deep:], new)
        s[-deep:] = sum(np.roll(q, int(sp * t)) for q, sp in fine)[None] * 0.7
        age[-deep:] = np.where(new > 0.05, 0.0, age[-deep:])
        draft = (150.0 + 170.0 * power) * unit / tall * (0.75 + 0.5 * lift)      # 굴뚝이 빨아올리는 바람
        v -= dt * 640.0 * unit * f * (0.55 + 0.75 * power)
        g = cv2.GaussianBlur(rng.normal(0.0, 1.0, (H, W)).astype(np.float32), (0, 0), 5.0 * unit) * 5.0 * unit
        u += dt * 4600.0 * unit * gust * g * (0.35 + 0.65 * np.clip(f * 2.0, 0.0, 1.0)) * (0.4 + 0.6 * power)
        curl = (np.roll(v, -1, 1) - np.roll(v, 1, 1)) * 0.5 - np.gradient(u, axis=0)
        gy, gx = np.gradient(cv2.GaussianBlur(np.abs(curl), (0, 0), 1.2))
        ln = np.sqrt(gx * gx + gy * gy) + 1e-3
        u += dt * 9.0 * (gy / ln) * curl
        v -= dt * 9.0 * (gx / ln) * curl
        u *= 0.9953
        v *= 0.9953
        v[0] = 0.0
        v[-1] = 0.0
        div = (np.roll(u, -1, 1) - np.roll(u, 1, 1)) * 0.5
        div[1:-1] += (v[2:] - v[:-2]) * 0.5
        div -= div.mean()
        pr = _solve(div, inv)
        u -= (np.roll(pr, -1, 1) - np.roll(pr, 1, 1)) * 0.5
        v[1:-1] -= (pr[2:] - pr[:-2]) * 0.5
        go, back = (X - dt * u, Y - dt * (v - draft)), (X + dt * u, Y + dt * (v - draft))
        u, v = _drift(u, *go), _drift(v, *go)
        df, ds = _drift(f, *go), _drift(s, *go)                    # 한 번 되돌려 보아 번진 몫을 바로잡는다
        f = np.clip(df + 0.40 * (f - _drift(df, *back)), 0.0, 1.0)
        s = np.clip(ds + 0.45 * (s - _drift(ds, *back)), -2.5, 2.5)
        age = _drift(age, *go) + dt
        f = np.clip(f - dt * (0.55 + 2.4 * (1.0 - f)) * (1.55 - 0.78 * min(power, 1.4)) * burn, 0.0, 1.0)
        t += dt
        tick += 1
        if tick <= first:
            continue
        j = (tick - first - 1) % SUB
        acc = _shine(f, s, age) if j == 0 else (acc + _shine(f, s, age) if j < OPEN else acc)
        if j == SUB - 1:
            g = cv2.resize(acc[:h, pad:pad + w] / OPEN, (w, full), interpolation=cv2.INTER_CUBIC)
            out.append(np.clip(g, 0.0, TOP))
    return np.stack(out)


def reel(w: int, h: int, n: int, seed: int, seam: int = 10, **how) -> np.ndarray:
    """끝과 처음이 이어지는 불길 n 장. 마지막 장 다음에 올 그림들을 처음 seam 장에 섞어 넣는다"""
    f = sheet(w, h, n + seam, seed, **how)
    for i in range(seam):
        f[i] += (f[n + i] - f[i]) * (1.0 - (i + 0.5) / seam)
    return f[:n]


def pyre(w: int, h: int, n: int, seed: int = 5) -> np.ndarray:
    """드럼통 하나에서 솟는 불. 통의 입구에 늘어선 네 자리에서 나와 위에서 한 줄기로 모인다. 작게 보이는 불이라 두 배로 풀어 줄인다"""
    f = reel(w * 2, h * 2, n, seed, jets=4, span=(0.26, 0.74), unit=1.0, wide=1.0, burn=1.25, gust=1.3)
    fade = ease(0.0, 0.20, (np.arange(h, dtype=np.float32) + 0.5) / h)[:, None]      # 그림의 위 끝에서 불꽃이 자로 자른 듯 끊기지 않게 한다
    return np.stack([cv2.resize(e, (w, h), interpolation=cv2.INTER_AREA) * fade for e in f])


# ── 셰이더와 같은 셈 ──────────────────────────────────────
# 색은 게임 속 폭발의 불꽃(fx_shapes.gdshaderinc 의 fire_ramp)과 같은 차례다.
RAMP = ((0.00, 0.28, (0.23, 0.050, 0.030)), (0.24, 0.48, (0.80, 0.19, 0.055)), (0.44, 0.68, (1.00, 0.47, 0.10)), (0.66, 0.92, (1.00, 0.80, 0.34)), (0.95, 1.25, (1.00, 0.97, 0.86)))


def fire_ramp(heat: np.ndarray) -> np.ndarray:
    c = np.zeros(heat.shape + (3,), np.float32) + np.float32([0.10, 0.018, 0.012])
    for a, b, col in RAMP:
        c += (np.float32(col) - c) * ease(a, b, heat)[..., None]
    return c


def paint(e: np.ndarray, rise: float, flip: float = 0.0, gain: float = 1.15, cool: float = 0.45, low: float = 0.34, spare: float = 0.0, spare_x: float = 0.5, spare_w: float = 0.2) -> tuple[np.ndarray, np.ndarray]:
    """그림 한 장(빛의 세기)을 화면 색과 가리는 정도로 바꾼다. rise 가 0 이면 불이 없고 1 이면 다 타오른 것이다"""
    h, w = e.shape
    if flip:
        e = e[:, ::-1]
    up = 1.0 - (np.arange(h, dtype=np.float32) + 0.5) / h
    k = low + (1.0 - low) * rise                                   # 불이 낮을 때는 납작하게 눌러 담는다
    src = np.clip((1.0 - up / k) * h - 0.5, -1.0, h - 1.0)
    e = cv2.remap(e, np.tile(np.arange(w, dtype=np.float32), (h, 1)), np.tile(src[:, None].astype(np.float32), (1, w)), cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT)
    y = np.clip(up / k, 0.0, 1.0)[:, None]
    e = e * gain * (1.0 - cool * y) - (1.0 - rise) * (0.10 + 0.55 * y)
    if spare > 0.0:                                                # 드라이브 앞에서는 옅고 낮다. 가운데(0 ~ 1), 반 너비, 덜어 낼 몫
        x = (np.arange(w, dtype=np.float32) + 0.5) / w
        e = e - spare * np.exp(-((x - spare_x) / spare_w) ** 2)[None] * (0.35 + 0.65 * y)
    e = np.maximum(e, 0.0) * ease(0.0, 0.10, up)[:, None]          # 밑동은 숯 사이에서 스르르 나온다
    glow = ease(0.02, 0.42, e)[..., None]
    return fire_ramp(e) * glow, 0.85 * ease(0.35, 0.95, e)[..., None]      # 옅은 가장자리는 빛을 더하기만 한다. 뒤를 가리면 겹친 자리에 검은 줄이 선다


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("to")
    ap.add_argument("--what", default="kiln", choices=["kiln", "drum"])
    ap.add_argument("--seed", type=int, default=0)
    ap.add_argument("--n", type=int, default=8)
    ap.add_argument("--every", type=int, default=5)
    ap.add_argument("--rise", type=float, default=1.0)
    a = ap.parse_args()
    drum = a.what == "drum"
    a.w, a.h = (120, 168) if drum else (290, 150)
    f = pyre(a.w, a.h, a.n * a.every, a.seed or 5) if drum else reel(a.w, a.h, a.n * a.every, a.seed or SEED)
    cols = 8 if drum else 4
    rows = -(-a.n // cols)
    out = np.zeros((rows * a.h * 2, cols * a.w * 2, 3), np.float32) + np.float32([0.07, 0.03, 0.02])
    for i in range(a.n):
        t = (slice(i // cols * a.h * 2, (i // cols + 1) * a.h * 2), slice(i % cols * a.w * 2, (i % cols + 1) * a.w * 2))
        for lag, flip in ([(0, False)] if drum else ((a.n * a.every // 2, True), (0, False))):
            big = cv2.resize(f[(i * a.every + lag) % len(f)], (a.w * 2, a.h * 2), interpolation=cv2.INTER_CUBIC)
            rgb, al = paint(big, a.rise, float(flip))
            out[t] = out[t] * (1.0 - al) + rgb
    cv2.imwrite(a.to, (np.clip(out[..., ::-1], 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 90])
    return 0


if __name__ == "__main__":
    sys.exit(main())
