"""벽에 쓰는 콘크리트 높이 그림을 만든다(assets/fx/concrete.png, 1024x1024, 회색 한 장, 사방으로 이어진다).

    python tools/surface_tex.py

배경 셰이더(assets/shaders/backdrop.gdshader)는 이 그림의 밝기를 얼룩으로, 기울기를 굴곡으로 쓴다. 게임의 512px 이 그림 한 장이다.
굴곡으로 읽히는 것은 모래 알갱이, 기포 자국, 흙손 자국이고, 넓은 얼룩은 색으로만 보이게 아주 완만하게 둔다.
넓은 얼룩을 가파르게 만들면 부은 콘크리트가 아니라 바위처럼 보인다.
"""
from pathlib import Path

import numpy as np
from PIL import Image

N = 1024
ROOT = Path(__file__).resolve().parent.parent
rng = np.random.default_rng(20261223)


def band(lo: float, hi: float, stretch: float = 1.0) -> np.ndarray:
    """파장이 lo~hi px 인 잡음. 푸리에 공간에서 걸러 사방으로 이어진다. stretch 가 크면 가로로 길어진다."""
    fy = np.fft.fftfreq(N)[:, None]
    fx = np.fft.fftfreq(N)[None, :] * stretch
    f = np.sqrt(fx * fx + fy * fy)
    f[0, 0] = 1.0
    wave = 1.0 / f
    keep = np.exp(-0.5 * (np.log(wave / np.sqrt(lo * hi)) / (0.5 * np.log(hi / lo) + 1e-6)) ** 2)
    keep[0, 0] = 0.0
    out = np.real(np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * keep))
    return out / out.std()


def pores(count: int, where: np.ndarray) -> np.ndarray:
    """거푸집 면에 남는 기포 자국. 작은 것이 대부분이고 큰 것은 드물다. 얼룩이 진 쪽에 모인다."""
    out = np.zeros((N, N))
    made = 0
    while made < count:
        x, y = rng.integers(0, N, 2)
        if rng.random() > 0.25 + 0.75 * where[y, x]:
            continue
        made += 1
        r = min(1.1 + rng.pareto(2.6) * 1.3, 8.5)
        flat = rng.uniform(0.7, 1.0)
        turn = rng.uniform(0, np.pi)
        m = int(np.ceil(r + 2))
        yy, xx = np.mgrid[-m:m + 1, -m:m + 1]
        u = xx * np.cos(turn) + yy * np.sin(turn)
        v = (-xx * np.sin(turn) + yy * np.cos(turn)) / flat
        d = np.sqrt(u * u + v * v) / r
        bowl = np.clip(1.15 - d, 0.0, 1.0) ** 0.7 * min(1.0, 0.45 + r * 0.12)
        iy, ix = (y + yy) % N, (x + xx) % N
        out[iy, ix] = np.maximum(out[iy, ix], bowl)
    return out


def main() -> None:
    wide = band(160, 520)
    patch = 1.0 / (1.0 + np.exp(-1.6 * wide))
    h = 0.5 * np.ones((N, N))
    h += 0.050 * wide                                  # 넓은 얼룩. 기울기는 거의 없다
    h += 0.018 * band(26, 80)                          # 물기가 마르며 생긴 옅은 얼룩
    h += 0.020 * band(9, 26, stretch=0.22)             # 흙손이 가로로 지나간 자국
    h += 0.026 * band(2.4, 5.5) * (0.6 + 0.6 * patch)  # 모래 알갱이
    h -= 0.26 * pores(1500, patch)
    h = np.clip(h, 0.0, 1.0)
    h += 0.5 - h.mean()
    Image.fromarray((np.clip(h, 0, 1) * 255 + 0.5).astype(np.uint8), 'L').save(ROOT / 'assets/fx/concrete.png', optimize=True)
    print('assets/fx/concrete.png', (ROOT / 'assets/fx/concrete.png').stat().st_size // 1024, 'KB', '평균 %.3f 편차 %.3f' % (h.mean(), h.std()))


if __name__ == '__main__':
    main()
