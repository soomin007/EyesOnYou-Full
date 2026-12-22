"""이펙트가 쓰는 잡음 그림을 만든다(assets/fx/fx_noise.png, 128x128, 이음매 없이 이어 붙는다).

    python tools/gen_fx_noise.py

빨강은 뭉게뭉게한 덩어리로 연기와 불덩이의 윤곽을 깎고, 초록은 잔결로 표면을 흔들고,
파랑은 뾰족하게 꺾이는 결로 번개와 갈라지는 고리에 쓴다. 난수 씨앗이 고정이라 다시 돌려도 같은 그림이 나온다.
"""

from pathlib import Path

import numpy as np
from PIL import Image

N = 128
OUT = Path(__file__).resolve().parents[1] / "assets" / "fx" / "fx_noise.png"


def perlin(cells: int, rng: np.random.Generator) -> np.ndarray:
    """가장자리가 맞물리는 펄린 잡음. 값은 대략 -0.7에서 0.7 사이다."""
    ang = rng.random((cells, cells)) * 2.0 * np.pi
    gx, gy = np.cos(ang), np.sin(ang)
    t = np.arange(N) * cells / N
    x, y = np.meshgrid(t, t)
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - x0, y - y0

    def corner(ix: np.ndarray, iy: np.ndarray, dx: np.ndarray, dy: np.ndarray) -> np.ndarray:
        return gx[iy % cells, ix % cells] * dx + gy[iy % cells, ix % cells] * dy

    u = fx ** 3 * (fx * (fx * 6 - 15) + 10)
    v = fy ** 3 * (fy * (fy * 6 - 15) + 10)
    top = corner(x0, y0, fx, fy) * (1 - u) + corner(x0 + 1, y0, fx - 1, fy) * u
    bot = corner(x0, y0 + 1, fx, fy - 1) * (1 - u) + corner(x0 + 1, y0 + 1, fx - 1, fy - 1) * u
    return top * (1 - v) + bot * v


def norm(a: np.ndarray) -> np.ndarray:
    lo, hi = np.percentile(a, 0.5), np.percentile(a, 99.5)
    return np.clip((a - lo) / (hi - lo), 0.0, 1.0)


def main() -> None:
    rng = np.random.default_rng(20261222)
    billow = sum(w * np.abs(perlin(c, rng)) for c, w in ((4, 1.0), (8, 0.6), (16, 0.3)))
    fine = sum(w * perlin(c, rng) for c, w in ((8, 1.0), (16, 0.6), (32, 0.35)))
    ridge = sum(w * perlin(c, rng) for c, w in ((4, 1.0), (16, 0.55), (32, 0.4)))
    img = np.stack([norm(billow), norm(fine), norm(ridge)], axis=-1)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray((img * 255.0 + 0.5).astype(np.uint8)).save(OUT, optimize=True)
    print(OUT, OUT.stat().st_size, "bytes")


if __name__ == "__main__":
    main()
