"""소리가 얼마나 크게, 얼마나 날카롭게 들리는지 귀를 흉내 내어 재는 자. 들어 볼 수 없는 자리에서 두 소리를 견줄 때 쓴다.

띠의 힘만 재면 낮은 소리와 높은 소리를 같은 값으로 친다. 귀는 그렇지 않다. 200Hz 의 소리를 1000Hz 의 소리와 같은 힘으로 틀면
훨씬 작게 들린다. 그래서 힘만 맞춰 낮은 소리를 밝은 소리로 갈면 게임이 갑자기 시끄러워진다.
여기서는 주파수마다 귀의 감도(ISO 226 의 60phon)를 곱하고, 귀의 띠(Bark)로 나눠 띠마다 눌러 더하고, 0.1초쯤 이어 들은 만큼으로 센다.
돌려주는 값은 phon 에 가깝다. 10 이 늘면 두 배로 크게 들린다. 절대값보다 두 소리의 차이를 믿는다.
"""

import numpy as np

R = 44100
W = 2048
HOP = 441
F = np.fft.rfftfreq(W, 1 / R)
_HZ = [20, 25, 31.5, 40, 50, 63, 80, 100, 125, 160, 200, 250, 315, 400, 500, 630, 800, 1000, 1250, 1600, 2000, 2500, 3150, 4000, 5000, 6300, 8000, 10000, 12500, 16000]
_SPL = [109.5, 104.2, 99.1, 94.2, 89.9, 85.9, 82.0, 78.7, 75.6, 72.5, 69.9, 67.5, 65.4, 63.5, 62.1, 61.0, 60.2, 60.0, 61.9, 62.7, 60.1, 57.8, 56.6, 57.5, 60.9, 65.9, 70.7, 72.4, 70.4, 85.0]
FULL_SCALE = 91.0                   # 크기가 1 인 사인이 88dB SPL 로 들리는 자리에서 듣는다고 친다. 곡은 65dB 쯤이 된다


def _ear(hz: np.ndarray) -> np.ndarray:
    return -np.interp(np.log(np.maximum(hz, 20)), np.log(_HZ), np.array(_SPL) - 60.0) - 60.0 * (hz < 20)


def bark(hz: np.ndarray) -> np.ndarray:
    return 13 * np.arctan(0.00076 * hz) + 3.5 * np.arctan((hz / 7500) ** 2)


BANDS = np.arange(0.5, 24.5, 0.5)
_INTO = np.stack([np.clip(1 - np.abs(bark(F) - b) / 0.5, 0, 1) for b in BANDS])
_SPREAD = np.stack([10 ** (np.where(BANDS >= b, -12.0 * (BANDS - b), 27.0 * (BANDS - b)) / 10) for b in BANDS], 1)      # 한 띠의 소리는 이웃 띠를, 그중에도 위쪽을 함께 가린다
_MIX = _INTO.T @ _SPREAD.T

HEADPHONES = np.ones_like(F)
SMALL = 1 / (1 + (300 / np.maximum(F, 1)) ** 4) / (1 + (F / 12000) ** 4)      # 노트북과 폰의 스피커. 300Hz 아래는 한 옥타브마다 12dB 씩 줄어든다


def felt(x: np.ndarray, through: np.ndarray = HEADPHONES) -> np.ndarray:
    """0.01초마다 귀의 띠마다 느끼는 크기(손). 시간 x 띠. x 는 한 줄이나 두 줄이고, 두 줄이면 두 귀의 평균이다."""
    one = np.atleast_2d(np.asarray(x, float).T)
    n = one.shape[1]
    win = np.hanning(W)
    k = win.sum() / 2
    heard = []
    for ch in np.pad(one, ((0, 0), (W // 2, W))):
        spec = np.fft.rfft(np.stack([ch[i:i + W] * win for i in range(0, n + W // 2, HOP)]), axis=1)
        power = np.abs(spec) ** 2 / k**2 / 2 * (k * k * 4 / (W * (win**2).sum())) * through * 10 ** (_ear(F) / 10)
        heat = np.einsum("ij,jk->ik", power, _MIX)               # 행렬 곱(@)은 스레드 여럿이 한꺼번에 부르면 서로를 기다리느라 일곱 배 느려진다
        level = np.maximum(10 * np.log10(heat + 1e-14) + FULL_SCALE, 1e-3)
        heard.append(np.where(level > 40, 2 ** ((level - 40) / 10), (level / 40) ** 2.642) / 3.1)
    return np.mean(heard, 0)


def loudness(x: np.ndarray, through: np.ndarray = HEADPHONES) -> float:
    """홀로 들을 때 가장 크게 들리는 순간의 크기(phon)"""
    now, top = 0.0, 0.0
    for v in felt(x, through).sum(1):                            # 짧은 소리는 작게 들리고, 끝난 소리는 천천히 잊힌다
        now += (1 - np.exp(-HOP / R / (0.022 if v > now else 0.050))) * (v - now)
        top = max(top, now)
    return float(40 + 10 * np.log2(top)) if top >= 1 else float(40 * (top + 0.0005) ** 0.35)


def both(x: np.ndarray) -> float:
    """헤드폰과 작은 스피커에서 들리는 크기의 가운데"""
    return (loudness(x) + loudness(x, SMALL)) / 2


class Song:
    """곡이 흐르는 자리. 소리를 그 위에 얹어 얼마나 도드라지는지 잰다."""

    def __init__(self, pieces: list) -> None:
        self.pieces = pieces
        self.bare = [[felt(p, thr) for thr in (HEADPHONES, SMALL)] for p in pieces]

    def above(self, x: np.ndarray) -> float:
        """곡만 들릴 때보다 커지는 만큼(손). 가장 센 50ms 의 것이고, 토막마다 헤드폰과 작은 스피커에서 잰 값의 평균이다.
        곡과 음역이 겹치는 소리는 홀로 들을 때 아무리 커도 곡에 묻힌다."""
        got = []
        for piece, bare in zip(self.pieces, self.bare):
            at = int(0.05 * R)
            y = piece[:at + len(x) + W].copy()
            k = min(len(x), len(y) - at)
            y[at:at + k] += x[:k] if x.ndim == 2 else x[:k, None]
            for thr, was in zip((HEADPHONES, SMALL), bare):
                now = felt(y, thr)
                m = min(len(now), len(was)) - W // HOP                 # 자른 끝은 곡이 끊긴 자리라 보지 않는다
                up = np.maximum(now[:m] - was[:m], 0).sum(1)
                got.append(np.convolve(up, np.ones(5) / 5, "same").max())
        return float(np.mean(got))


def sharpness(x: np.ndarray) -> float:
    """날카로움. 귀의 띠 가운데 높은 쪽이 차지하는 몫이다. 1 안팎이면 둥글고, 2 를 넘으면 쨍하다."""
    x = np.asarray(x, float)
    x = x if x.ndim == 1 else x.mean(1)
    hz = np.fft.rfftfreq(len(x), 1 / R)
    power = np.abs(np.fft.rfft(x)) ** 2 * 10 ** (_ear(hz) / 10)
    band = np.array([(power * np.clip(1 - np.abs(bark(hz) - b) / 0.5, 0, 1)).sum() for b in BANDS]) + 1e-12
    part = np.where(band < band.max() * 1e-5, 0.0, (band / band.max()) ** 0.23)
    heavy = np.where(BANDS > 15.8, 0.15 * np.exp(0.42 * (BANDS - 15.8)) + 0.85, 1.0)
    return float(0.11 * (part * heavy * BANDS).sum() / part.sum())
