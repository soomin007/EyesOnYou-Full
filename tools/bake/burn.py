#!/usr/bin/env python3
"""소각로에서 불이 올라 드라이브를 덮는 동안의 불길을 흐름을 풀어 만든다(story.py 의 disposal_destroy 가 부른다).

    python tools/bake/burn.py 그림.jpg [--n 40]      표 하나로 본다

격자에 공기의 흐름을 풀고(식은 데로 잡아끄는 부력, 소용돌이, 새지 않는 흐름), 쇠살 밑에서 타는 것이 그 흐름을 타고 오르며 식는다.
두께가 있어 보이도록 씨앗이 다른 세 겹을 겹친다. 같은 값이면 언제나 같은 불이 나온다.
"""

from __future__ import annotations

import argparse
import sys

import cv2
import numpy as np

FPS = 60.0


def _solve(div: np.ndarray, inv: np.ndarray) -> np.ndarray:
    """좌우는 이어지고 위아래는 막힌 상자에서 압력을 푼다"""
    h = div.shape[0]
    both = np.concatenate([div, div[::-1]], 0)
    return np.fft.irfft2(np.fft.rfft2(both) * inv, s=both.shape)[:h].astype(np.float32)


def _drift(img: np.ndarray, mx: np.ndarray, my: np.ndarray) -> np.ndarray:
    return cv2.remap(img, mx, my, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)


def _smooth(rng: np.random.Generator, w: int, s: float) -> np.ndarray:
    v = np.pad(rng.normal(0.0, 1.0, w).astype(np.float32), 64, mode="wrap")[None]
    v = cv2.GaussianBlur(v, (0, 0), s)[0, 64:-64]
    return v / max(1e-6, float(np.abs(v).max()))


def layer(w: int, h: int, n: int, step: float, seed: int, rise: list, tall: float = 1.9) -> np.ndarray:
    """불길 한 겹. (n, h, w) 의 타는 정도(0 ~ 1)를 돌려준다. rise 는 [초, 불의 세기]의 목록이다.
    낮은 격자에서 풀어 위로 tall 배 늘인다. 빠르게 솟는 불은 옆보다 위로 길게 찢어지기 때문이다"""
    rng = np.random.default_rng(seed)
    full, h = h, round(h / tall)
    pad = w // 5
    W, H = w + pad * 2, h + 20
    kx, ky = np.fft.rfftfreq(W) * 2.0 * np.pi, np.fft.fftfreq(H * 2) * 2.0 * np.pi
    k2 = (2.0 - 2.0 * np.cos(kx))[None, :] + (2.0 - 2.0 * np.cos(ky))[:, None]
    inv = np.where(k2 > 1e-9, -1.0 / np.maximum(k2, 1e-9), 0.0)
    X, Y = np.meshgrid(np.arange(W, dtype=np.float32), np.arange(H, dtype=np.float32))
    u, v, f = (np.zeros((H, W), np.float32) for _ in range(3))
    dt = 1.0 / FPS
    unit = w / 290.0                                               # 격자가 촘촘해도 빠르기가 같게
    out, shot, t = [], 0, 0.0
    waves = [(_smooth(rng, W, s * unit), rng.uniform(-90.0, 90.0) * unit, a) for s, a in ((30.0, 0.42), (13.0, 0.34), (5.0, 0.30))]
    edge = np.clip((0.5 - np.abs((X[0] - W * 0.5) / (w * 1.10))) * 6.0, 0.0, 1.0)
    deep = max(4, int(7 * unit))
    ramp = np.linspace(0.3, 1.0, deep, dtype=np.float32)[:, None]
    lift = 1.0 - np.clip(Y / H, 0.0, 1.0)
    while shot < n:
        power = float(np.interp(t, [e[0] for e in rise], [e[1] for e in rise]))
        # 쇠살 밑에서 타는 것. 자리마다 세기가 다르고 천천히 옆으로 흐르며 껌벅인다
        row = sum(np.roll(wv, int(sp * t)) * a * (0.75 + 0.25 * np.sin(t * 9.0 + i * 2.1)) for i, (wv, sp, a) in enumerate(waves))
        fuel = np.clip(0.52 + 0.75 * row + 0.45 * (power - 0.6), 0.0, 1.0) * edge * min(1.0, power * 2.4)
        f[-deep:] = np.maximum(f[-deep:], fuel[None] * ramp)
        draft = (150.0 + 170.0 * power) * unit / tall * (0.75 + 0.5 * lift)      # 굴뚝이 빨아올리는 바람
        # 부력과 소용돌이, 밑에서 이는 잔바람
        v -= dt * 640.0 * unit * f * (0.55 + 0.75 * power)
        gust = cv2.GaussianBlur(rng.normal(0.0, 1.0, (H, W)).astype(np.float32), (0, 0), 5.0 * unit) * 5.0 * unit
        u += dt * 2600.0 * unit * gust * (0.35 + 0.65 * np.clip(f * 2.0, 0.0, 1.0)) * (0.4 + 0.6 * power)
        curl = (np.roll(v, -1, 1) - np.roll(v, 1, 1)) * 0.5 - np.gradient(u, axis=0)
        gy, gx = np.gradient(cv2.GaussianBlur(np.abs(curl), (0, 0), 1.2))
        ln = np.sqrt(gx * gx + gy * gy) + 1e-3
        u += dt * 9.0 * (gy / ln) * curl
        v -= dt * 9.0 * (gx / ln) * curl
        u *= 0.985
        v *= 0.985
        v[0] = 0.0
        v[-1] = 0.0
        div = (np.roll(u, -1, 1) - np.roll(u, 1, 1)) * 0.5
        div[1:-1] += (v[2:] - v[:-2]) * 0.5
        div -= div.mean()
        pr = _solve(div, inv)
        u -= (np.roll(pr, -1, 1) - np.roll(pr, 1, 1)) * 0.5
        v[1:-1] -= (pr[2:] - pr[:-2]) * 0.5
        mx, my = X - dt * u, Y - dt * (v - draft)
        u, v, moved = _drift(u, mx, my), _drift(v, mx, my), _drift(f, mx, my)
        back = _drift(moved, X + dt * u, Y + dt * (v - draft))     # 한 번 되돌려 보아 번진 몫을 바로잡는다
        f = np.clip(moved + 0.45 * (f - back), 0.0, 1.0)
        f = np.clip(f - dt * (0.55 + 2.4 * (1.0 - f)) * (1.55 - 0.78 * min(power, 1.4)), 0.0, 1.0)
        t += dt
        if t >= step * shot - 1e-6:
            g = cv2.resize(f[:h, pad:pad + w], (w, full), interpolation=cv2.INTER_CUBIC)
            out.append(np.clip(g, 0.0, 1.0))
            shot += 1
    return np.stack(out)


def blaze(w: int, h: int, n: int, step: float, rise: list) -> tuple[np.ndarray, np.ndarray]:
    """세 겹을 겹친 불길. 빛(선형, n x h x w x 3)과 뒤를 가리는 정도(n x h x w)를 돌려준다"""
    glow, veil = np.zeros((n, h, w, 3), np.float32), np.zeros((n, h, w), np.float32)
    for i, (seed, big, gain) in enumerate(((11, 1.0, 1.0), (23, 1.35, 0.8), (37, 0.8, 0.7))):
        lw, lh = round(w / big), round(h / big)
        f = layer(lw, lh, n, step, seed, [[a, b * (1.0 if i == 0 else 0.86)] for a, b in rise])
        for j in range(n):
            g = f[j] if big == 1.0 else np.clip(cv2.resize(f[j], (w, h), interpolation=cv2.INTER_CUBIC), 0.0, 1.0)
            sheet = np.clip((g - 0.05) / 0.95, 0.0, 1.0)
            grain = np.clip(0.62 + 1.9 * (sheet - cv2.GaussianBlur(sheet, (0, 0), h / 26.0)), 0.25, 1.5)      # 겹친 불길의 속결
            hot = np.clip(sheet ** 1.5 * grain, 0.0, 1.2)
            col = np.stack([1.30 * hot ** 1.0, 0.40 * hot ** 2.0, 0.060 * hot ** 3.6], -1)
            glow[j] = glow[j] * (1.0 - 0.40 * sheet[..., None]) + col * gain
            veil[j] = 1.0 - (1.0 - veil[j]) * (1.0 - 0.72 * np.clip(sheet * 1.5, 0.0, 1.0))
    return glow, veil


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("to")
    ap.add_argument("--n", type=int, default=40)
    ap.add_argument("--w", type=int, default=300)
    ap.add_argument("--h", type=int, default=168)
    a = ap.parse_args()
    glow, veil = blaze(a.w, a.h, a.n, 0.055, [[0.0, 0.0], [0.25, 0.25], [0.7, 0.9], [1.2, 1.35], [2.4, 1.2]])
    cols = 5
    pick = np.linspace(0, a.n - 1, min(a.n, 20)).round().astype(int)
    rows = -(-len(pick) // cols)
    out = np.zeros((rows * a.h, cols * a.w, 3), np.float32)
    for i, j in enumerate(pick):
        c = 1.0 - np.exp(-glow[j] * 1.1)
        out[i // cols * a.h:i // cols * a.h + a.h, i % cols * a.w:i % cols * a.w + a.w] = c ** (1.0 / 2.2)
    cv2.imwrite(a.to, (out[..., ::-1] * 255.0 + 0.5).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 88])
    return 0


if __name__ == "__main__":
    sys.exit(main())
