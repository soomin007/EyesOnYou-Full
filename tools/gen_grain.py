"""배경 표면 질감(이어 붙여도 이음새가 없는 256x256 한 장)을 만든다. 채널마다 다른 결이다.
R = 콘크리트(얼룩과 잔 알갱이), G = 솔질한 금속(가로 결), B = 흘러내린 때(세로 줄)."""
import sys
import numpy as np
from PIL import Image

N = 256
rng = np.random.default_rng(20261222)
fx = np.fft.fftfreq(N)[None, :] * N
fy = np.fft.fftfreq(N)[:, None] * N


def field(filt: np.ndarray) -> np.ndarray:
    """흰 잡음을 주파수에서 걸러 이음새 없는 무늬를 만든다. 평균 0, 표준편차 1."""
    f = np.fft.fft2(rng.standard_normal((N, N))) * filt
    f[0, 0] = 0.0
    a = np.real(np.fft.ifft2(f))
    return a / a.std()


r = np.sqrt(fx**2 + fy**2)
blotch = field(1.0 / (1.0 + (r / 3.0) ** 2.2))
mid = field(np.exp(-((r - 18) / 12.0) ** 2))
speck = field(np.exp(-((r - 95) / 40.0) ** 2))
concrete = 0.55 * blotch + 0.30 * mid + 0.35 * speck
brushed = field(np.exp(-(fx / 5.0) ** 2) * np.exp(-((np.abs(fy) - 45) / 40.0) ** 2)) * 0.8 + 0.35 * field(1.0 / (1.0 + (r / 4.0) ** 2.0))
drips = field(np.exp(-(fy / 3.0) ** 2) * np.exp(-((np.abs(fx) - 16) / 16.0) ** 2))
grime = np.where(drips > 0, drips ** 1.3, drips * 0.4) * (0.6 + 0.4 * np.clip(field(1.0 / (1.0 + (r / 2.0) ** 2.2)), -1, 1)) + 0.25 * mid


def enc(a: np.ndarray) -> np.ndarray:
    a = (a - a.mean()) / a.std()
    return np.clip(np.rint(127.5 + a * 42.0), 0, 255).astype(np.uint8)


Image.fromarray(np.dstack([enc(concrete), enc(brushed), enc(grime)])).save(sys.argv[1], optimize=True)
