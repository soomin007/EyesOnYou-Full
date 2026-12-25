"""밝은 방의 새 효과음 한 벌을 짓는다(docs/design/sfx_list.md 의 "새 효과음" 절). 켜지 않으면 게임은 예전 소리를 그대로 쓴다.

    python tools/sfx_day.py                  모두 지어 assets/bgm/day/fx.mp3 에 묶고 scripts/DayCues.gd 를 다시 쓴다. 그 뒤에 --import 를 한 번 돌린다
    python tools/sfx_day.py --check          묶음을 다시 풀어, 예전 소리와 들리는 크기가 같은지와 찌그러지지 않는지를 잰다
    python tools/sfx_day.py --table          예전 소리와 새 소리를 한 줄씩 견준다(크기, 날카로움, 앞머리, 꼬리)
    python tools/sfx_day.py --wav <폴더>     새 소리를 낱낱의 wav 로도 남긴다

네트워크에서 받은 소리는 없다. numpy 로 짓고, 몇은 지금 게임에 있는 소리의 한 토막을 재료로 섞는다.

짓는 원칙은 다섯이다.
  1. 힘을 200Hz 에서 3kHz 사이에 둔다. 그보다 낮은 힘은 노트북과 폰에서 사라지고, 5kHz 위의 힘은 되풀이될수록 귀를 찌른다
  2. 층을 나눈다. 때리는 앞머리(처음 5ms), 무게를 주는 몸통(그 뒤 100ms), 장치가 움직이는 소리, 방의 답. 앞머리는 모두 같은 순간에 시작한다
  3. 낮은 소리는 눌러서(tanh) 배음을 얹는다. 작은 스피커는 배음만 내지만 귀는 그것으로 낮은 소리를 짐작한다
  4. 자주 나는 소리는 짧게 끊고 셋에서 여섯으로 가른다. 같은 것을 잇달아 틀지 않는 일은 DaySound 가 한다
  5. 모두 한 건물에 둔다. 어두운 방과 같은 콘크리트 방의 답을 짧게 줄여 옅게 깐다. 음이 있는 소리는 모두 솔, 도, 레만 쓴다
"""

import argparse
import functools
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np

import ear
import night_sound as ns
import sfx_level
from night_sound import R, ROOT, SFX, TAU, Made, at_, conv, db, drop, filt

OUT = ROOT / "assets" / "bgm" / "day" / "fx.mp3"
TABLE = ROOT / "scripts" / "DayCues.gd"
LIMIT = 1_000_000                   # 묶음은 1MB 를 넘지 않는다
DRY: list[np.ndarray] = []          # 방의 답 넷. main 에서 채운다
SONGS = {"Cold Gear": -8.0, "Cold Wire": -8.0, "Glass Protocol": -8.0}      # 소리가 얹히는 곡과 그 크기(BgmPlayer.BASE_DB). 곡마다 AT 초에서 한 토막씩 쓴다
AT = (38.0, 71.0, 109.0)
SONG: list[ear.Song] = []           # 곡 토막 아홉. main 에서 채운다


# ── 재료 ────────────────────────────────────────────────────

def clock(n: int) -> np.ndarray:
    return np.arange(n) / R


def gate(t: np.ndarray, up: float, fall: float) -> np.ndarray:
    """up 초에 솟고 fall 초마다 1/e 로 줄어드는 모양"""
    return np.minimum(t / up, 1) * np.exp(-np.maximum(t - up, 0) / fall)


def blast(t: np.ndarray, ms: float, bend: float = 1.1) -> np.ndarray:
    """총구와 폭약의 압력파. ms 만에 0 을 지나 반대로 꺾인다."""
    u = t * 1000 / ms
    return np.where(u < 14, (1 - u) * np.exp(-bend * u), 0.0)


def crackle(m: Made, n: int, rate: float, lo: float, hi: float) -> np.ndarray:
    """고르지 않은 잡음. 크기가 제멋대로인 낱알이 1초에 rate 개씩 쏟아진다. 부서지고 타는 소리의 결이다."""
    x = filt(m.r.poisson(rate / R, n) * m.r.standard_t(3, n), lo, hi, 2)
    return x / (np.sqrt((x**2).mean()) + 1e-12)


def fan(m: Made, n: int, rows: list, grit: float = 0.0) -> np.ndarray:
    """띠마다 저마다의 빠르기로 사라지는 잡음. 높은 소리가 먼저 사라져야 진짜 부딪힌 소리로 들린다.
    rows 는 [가운데 Hz, 크기, 솟는 시간, 1/e 로 주는 시간] 들이고, grit 만큼은 고르지 않은 잡음으로 채운다."""
    t = clock(n)
    out = np.zeros(n)
    for hz, g, up, fall in rows:
        x = m.noise(n, hz * 0.71, hz * 1.41)
        if grit:
            x = (1 - grit) * x + grit * crackle(m, n, hz * 1.5, hz * 0.71, hz * 1.41)
        out += g * x * gate(t, up, fall)
    return out


def swoop(m: Made, n: int, hz: np.ndarray, wide: float = 0.5) -> np.ndarray:
    """높이가 움직이는 바람. hz 는 순간마다의 가운데 높이다."""
    out = np.zeros(n)
    for mid in np.geomspace(45, 8200, 36):
        g = np.exp(-0.5 * (np.log2(mid / hz) / wide) ** 2)
        if g.max() > 0.002:
            out += g * m.noise(n, mid / 1.09, mid * 1.09)
    return out / np.sqrt((out**2).mean())


def thud(m: Made, n: int, hi: float, lo: float, fast: float, fall: float, puff: float = 0.45) -> np.ndarray:
    """낮은 충격. 사인만 쓰면 전자 북처럼 들리므로, 같은 높이를 따라 내려오는 바람을 puff 만큼 섞는다."""
    t = clock(n)
    wind = swoop(m, n, lo + (hi - lo) * np.exp(-fast * t), 0.38)
    return (1 - puff) * drop(n, hi, lo, fast, fall) + puff * 0.85 * wind * np.exp(-t * fall) * np.minimum(t / 0.0006, 1)


def metal(m: Made, n: int, thing: int, base: float, count: int, fall: float, top: float = 8.0, tilt: float = 0.4, damp: float = 0.75, u: float = 1.0) -> np.ndarray:
    """쇠판이나 쇠막대가 우는 소리. 고르지 않은 높이 여럿이 한꺼번에 울고, 높은 것부터 사라진다.
    높이는 thing(물건)이 정하고 세기는 m(때린 자리)이 정한다. 그래서 같은 물건을 다른 자리에서 때린 것처럼 갈린다."""
    body_ = np.random.default_rng(thing)
    ratio = np.concatenate([[1.0], 1 + (top - 1) * np.sort(body_.uniform(0.04, 1.0, count - 1)) ** 1.25])
    pair = body_.uniform(1.0025, 1.0070, count)
    rows = []
    for k, r in enumerate(ratio):
        g = m.r.uniform(0.30, 1.0) * r**-tilt
        rows.append([base * u * r, fall / r**damp, g])
        if k % 3 == 0:
            rows.append([base * u * r * pair[k], fall / r**damp, 0.7 * g])      # 가까운 두 높이가 맥놀이를 만든다
    return m.ring(n, rows) / np.sqrt(count)


def dust(m: Made, n: int, count: int, start: float, stop: float, lo: float, hi: float) -> np.ndarray:
    """조각이 튀는 소리. start 초부터 stop 초까지 흩어지고, 늦게 떨어질수록 작다."""
    out = np.zeros(n)
    k = int(0.02 * R)
    for when in start + (stop - start) * m.r.uniform(0, 1, count) ** 1.4:
        hz = np.exp(m.r.uniform(np.log(lo), np.log(hi)))
        chip = m.ring(k, [[hz, 0.0022, 1.0], [hz * m.r.uniform(1.4, 1.9), 0.0014, 0.7]]) + 0.4 * m.noise(k, lo, hi) * np.exp(-clock(k) / 0.0016)
        out += at_(chip * m.r.uniform(0.35, 1.0) * (1 - 0.7 * (when - start) / (stop - start)), when, n)
    return out


def bit(name: str, a: float, b: float, lo: float, hi: float, rate: float = 1.0) -> np.ndarray:
    """지금 게임에 있는 소리에서 a 초부터 b 초까지를 잘라 lo 와 hi 사이만 남긴 토막. 봉우리는 1 이다."""
    p = next(p for p in (SFX / f"{name}{e}" for e in (".mp3", ".wav")) if p.exists())
    x = ns.load(p, 1)[int(a * R):int(b * R)]
    x = np.interp(np.arange(0, len(x) - 1, rate), np.arange(len(x)), x)
    x = filt(x, lo, hi, 2) * np.minimum((len(x) - np.arange(len(x))) / (0.25 * len(x)), 1)
    return x / np.abs(x).max()


def push(x: np.ndarray, hard: float) -> np.ndarray:
    """눌러서 단단하게 만든다. 봉우리가 낮아지고 배음이 생긴다."""
    x = x / np.abs(x).max()
    return np.tanh(x * hard) / np.tanh(hard)


def here(x: np.ndarray, gain: float, n: int, which: int = 0, stereo: bool = False, low: float = 170.0) -> np.ndarray:
    """방에 놓는다. 어두운 방과 같은 방의 답이지만 짧고 옅다."""
    y = conv(filt(x, low, 6500, 1), DRY[which % len(DRY)], n) * gain
    if stereo:
        return np.stack([at_(x, 0, n)] * 2, 1) + y
    return at_(x, 0, n) + y.mean(1) * np.sqrt(2)


def wood(n: int, hz: float, fall: float, bright: float = 1.0) -> np.ndarray:
    """나무 건반을 솜채로 친 음. 배음이 정수배가 아니라 때린 느낌이 나고, 높은 배음은 금방 사라진다."""
    t = clock(n)
    out = np.zeros(n)
    for part, g, k in ((1.0, 1.0, 1.0), (2.0, 0.16 * bright, 0.55), (3.94, 0.30 * bright, 0.22), (9.3, 0.05 * bright, 0.08)):
        if hz * part < 9000:
            out += g * np.sin(TAU * hz * part * t) * np.exp(-t / (fall * k))
    return out * np.minimum(t / 0.0022, 1)


def glass(n: int, hz: float, fall: float) -> np.ndarray:
    """맑은 끝음. 보상으로 들리는 자리에만 아주 옅게 얹는다."""
    t = clock(n)
    return sum(g * np.sin(TAU * hz * r * t) * np.exp(-t / (fall * k)) for r, g, k in ((1.0, 1.0, 1.0), (2.76, 0.30, 0.45), (5.40, 0.09, 0.2)) if hz * r < 9000) * np.minimum(t / 0.004, 1)


def air(n: int, hz: float, up: float, fall: float, seed: int) -> np.ndarray:
    """음을 길게 받쳐 주는 부드러운 소리. 살짝 어긋난 셋이 겹친다. 두 줄이다."""
    t = clock(n)
    m = Made(seed)
    out = np.zeros((n, 2))
    for c in (0, 1):
        for cents in (-6.0, 0.0, 6.5):
            f = hz * 2 ** ((cents + (2.0 if c else -2.0)) / 1200)
            for h, g in ((1, 1.0), (2, 0.42), (3, 0.16), (4, 0.06)):
                out[:, c] += g * np.sin(TAU * f * h * t + m.r.uniform(0, TAU))
    return out * gate(t, up, fall)[:, None] / 3


SOL3, DO4, RE4, SOL4, DO5, RE5, SOL5 = 196.00, 261.63, 293.66, 392.00, 523.25, 587.33, 783.99      # 막마다 곡의 조가 달라도 거슬리지 않는 세 음


# ── 요원 ────────────────────────────────────────────────────

def shot(i: int) -> np.ndarray:
    """요원의 총. 딱 하는 압력파, 낮고 단단한 몸통, 뒤따르는 노리쇠. 높은 소리는 앞의 0.01초에만 둔다."""
    m = Made(1100 + i)
    n = int(0.42 * R)
    t = clock(n)
    u = [1.0, 0.965, 1.03, 0.985][i]
    out = 1.8 * filt(blast(t, 0.80 / u), 180, 9000, 1)
    out += fan(m, n, [[210 * u, 0.40, 0.0004, 0.034], [420 * u, 0.52, 0.0003, 0.027], [840 * u, 0.54, 0.0003, 0.021], [1700 * u, 0.46, 0.0003, 0.0145], [3300 * u, 0.33, 0.0002, 0.0090],
                      [6300 * u, 0.19, 0.0002, 0.0045]], 0.35)
    out += 0.95 * thud(m, n, 280 * u, 104 * u, 85, 33)
    hz = 340 * u + 1050 * np.exp(-t * 150)                                                   # 짧게 떨어지는 음. 이 총만의 표정이다
    out += 0.24 * np.sin(TAU * np.cumsum(hz) / R) * np.exp(-t * 62)
    out += at_(0.42 * bit("bullet_fire", 0.0, 0.046, 260, 6800, u), 0, n)
    out = push(out, 1.8)
    for sec, g, base in ((0.044 + 0.003 * i, 0.105, 1420.0), (0.079 + 0.002 * i, 0.075, 1090.0)):      # 노리쇠가 물러났다가 돌아온다
        k = int(0.05 * R)
        out += at_(metal(m, k, 21, base, 7, 0.010, 4.0, u=u) + 0.4 * m.noise(k, 900, 4200) * np.exp(-clock(k) * 260), sec, n) * g
    return here(filt(out, 62, 10500, 2), 0.20, n, i, True)


def fizz(m: Made, n: int, rate: float, lo: float, hi: float, full: np.ndarray) -> np.ndarray:
    """귀에 꽂은 기계가 지직거린다. 값이 1초에 rate 번 바뀌는 거친 잡음이 토막토막 끊긴다. full 은 순간마다 소리가 나는 몫이다."""
    k = np.arange(n) // int(R / rate)
    on = m.r.uniform(0, 1, k.max() + 1)[k] < full
    step_ = np.repeat(m.r.uniform(-1, 1, n // 6 + 1), 6)[:n]
    x = filt(step_ * np.convolve(on * 1.0, np.hanning(66) / np.hanning(66).sum(), "same"), lo, hi, 2)
    return x / (np.abs(x).max() + 1e-9)


def hurt(i: int) -> np.ndarray:
    """요원이 다쳤다. 몸에 박히는 둔한 소리에, 옷이 구겨지고 귀에 꽂은 기계가 짧게 지직거린다."""
    m = Made(1140 + i)
    n = int(0.62 * R)
    t = clock(n)
    u = [1.0, 0.94, 1.06][i]
    out = 1.35 * thud(m, n, 245 * u, 76 * u, 48, 17, 0.4) + 1.0 * filt(blast(t, 1.4), 120, 6500, 1)
    out += fan(m, n, [[230, 0.55, 0.0006, 0.060], [460, 0.64, 0.0005, 0.046], [920, 0.55, 0.0005, 0.032], [1850, 0.36, 0.0004, 0.018], [3600, 0.20, 0.0003, 0.009], [6400, 0.09, 0.0002, 0.004]], 0.45)
    out = push(out, 2.3)
    out += at_(0.18 * swoop(m, n, 900 + 500 * np.exp(-t * 14), 0.8) * gate(t, 0.018, 0.055), 0.030, n)
    out += at_(0.26 * fizz(m, n, 58, 420, 3400, 0.80 - 1.3 * t) * np.exp(-t * 11), 0.030, n)
    return here(filt(out, 52, 9000, 2), 0.20, n, i, True)


def down(_: int) -> np.ndarray:
    """요원이 쓰러졌다. 다치는 소리보다 깊게 가라앉고, 무릎이 바닥에 닿고, 지직거림이 천천히 꺼진다."""
    m = Made(1150)
    n = int(1.55 * R)
    t = clock(n)
    out = 1.35 * thud(m, n, 215, 48, 13, 5.0, 0.35) + 0.55 * drop(n, 430, 96, 13, 6.5) + 1.0 * filt(blast(t, 1.9), 90, 6500, 1)
    out += fan(m, n, [[170, 0.70, 0.001, 0.17], [340, 0.74, 0.0008, 0.12], [680, 0.60, 0.0006, 0.078], [1360, 0.40, 0.0005, 0.043], [2700, 0.23, 0.0004, 0.018], [5400, 0.10, 0.0003, 0.007]], 0.45)
    out = push(out, 2.2)
    out += at_(0.30 * m.ring(n, [[88, 0.075, 1.0], [143, 0.060, 0.8], [231, 0.035, 0.5]]) + 0.16 * m.noise(n, 240, 1700) * np.exp(-t * 28), 0.31, n)
    out += at_(0.30 * fizz(m, n, 46, 330, 3000, 0.85 - 0.62 * t) * np.exp(-t * 2.9), 0.055, n)
    return here(filt(out, 40, 8500, 2), 0.30, n, 1, True)


def step(i: int) -> np.ndarray:
    """요원이 뛰는 발소리. 밑창이 바닥을 짧게 때린다. 여섯의 크기는 같고 높이와 앞뒤 박자만 다르다."""
    m = Made(1160 + i)
    n = int(0.24 * R)
    t = clock(n)
    u = [1.0, 0.91, 1.08, 0.95, 1.13, 0.87][i]
    out = 0.46 * m.ring(n, [[148 * u, 0.017, 0.9], [236 * u, 0.014, 1.0], [392 * u, 0.009, 0.6]])
    out += 0.80 * fan(m, n, [[190 * u, 0.70, 0.0012, 0.020], [420 * u, 0.95, 0.0009, 0.015], [900 * u, 0.90, 0.0007, 0.011], [1900 * u, 0.55, 0.0006, 0.007], [3800 * u, 0.26, 0.0005, 0.004], [7000, 0.09, 0.0004, 0.002]], 0.35)
    toe = 0.18 * m.ring(n, [[205 * u, 0.011, 0.9], [330 * u, 0.009, 0.8]]) + 0.46 * m.noise(n, 420, 2800) * np.exp(-t * 130) * np.minimum(t / 0.002, 1)
    out += at_(toe, 0.026 + 0.004 * (i % 3), n) * (0.75 + 0.1 * (i % 2))
    out += 0.055 * dust(m, n, 7, 0.006, 0.070, 1700, 4600)
    return here(filt(np.tanh(out * 1.2), 95, 8000, 2), 0.16, n, i)


def jump(i: int) -> np.ndarray:
    """바닥을 차고 뛰는 소리. 누른 순간에 밑창이 먼저 차고, 옷자락이 뒤따라 올라간다."""
    m = Made(1170 + i)
    n = int(0.34 * R)
    t = clock(n)
    u = [1.0, 0.93, 1.06][i]
    out = 0.42 * m.ring(n, [[142 * u, 0.021, 1.0], [231 * u, 0.016, 0.8]])
    out += 0.85 * fan(m, n, [[230 * u, 0.6, 0.002, 0.026], [520 * u, 0.8, 0.002, 0.020], [1100 * u, 0.85, 0.0015, 0.015], [2300 * u, 0.52, 0.001, 0.010], [4600 * u, 0.22, 0.0008, 0.005]], 0.3)
    rise = 420 * u * 2 ** (1.9 * np.clip(t / 0.15, 0, 1))
    out += 0.44 * swoop(m, n, rise, 0.6) * gate(t, 0.030, 0.045)
    return here(filt(out, 90, 8000, 2), 0.13, n, i)


def hop(i: int) -> np.ndarray:
    """공중에서 한 번 더 뛰는 소리. 옷자락은 같고, 바닥을 차는 소리 대신 공기를 짧게 밀어낸다."""
    m = Made(1175 + i)
    n = int(0.36 * R)
    t = clock(n)
    u = [1.0, 1.06][i]
    out = 0.70 * thud(m, n, 360 * u, 170 * u, 40, 30, 0.6) + 0.80 * fan(m, n, [[480 * u, 0.8, 0.002, 0.030], [980 * u, 0.75, 0.0015, 0.024], [2000 * u, 0.46, 0.001, 0.014], [4200 * u, 0.20, 0.001, 0.007]], 0.15)
    rise = 560 * u * 2 ** (1.9 * np.clip(t / 0.14, 0, 1))
    out += 0.50 * swoop(m, n, rise, 0.55) * gate(t, 0.028, 0.050)
    return here(filt(out, 110, 8000, 2), 0.13, n, i)


def land(i: int) -> np.ndarray:
    """두 발이 차례로 닿고 장비가 내려앉는 소리. 예전 것은 힘의 92% 가 150Hz 아래라 작은 스피커에서 들리지 않았다."""
    m = Made(1180 + i)
    n = int(0.36 * R)
    t = clock(n)
    u = [1.0, 0.93, 1.07][i]
    out = np.zeros(n)
    for sec, g in ((0.0, 1.0), (0.017 + 0.004 * i, 0.72)):
        foot = 0.46 * m.ring(n, [[112 * u, 0.026, 1.0], [181 * u, 0.022, 1.0], [284 * u, 0.014, 0.7]])
        foot += 0.86 * fan(m, n, [[170 * u, 0.85, 0.0012, 0.032], [340 * u, 1.0, 0.0010, 0.025], [760 * u, 0.85, 0.0008, 0.016], [1700 * u, 0.48, 0.0006, 0.010], [3500 * u, 0.21, 0.0005, 0.005], [6500, 0.08, 0.0004, 0.0025]], 0.35)
        out += at_(foot, sec, n) * g
    out = np.tanh(out * 0.8)
    out += at_(0.12 * swoop(m, n, 1200 - 500 * np.clip(t / 0.1, 0, 1), 0.7) * gate(t, 0.020, 0.040), 0.030, n)
    for a in range(3):                                                                        # 멜빵과 탄창이 달그락거린다
        k = int(0.05 * R)
        out += at_(0.13 * metal(m, k, 31 + a, m.r.uniform(1200, 1900), 6, 0.010, 3.0), 0.045 + 0.030 * a + m.r.uniform(0, 0.012), n)
    return here(filt(out, 70, 8000, 2), 0.17, n, i)


def dash(i: int) -> np.ndarray:
    """대시. 첫 순간에 몸이 튀어 나가고 바람이 0.05초에 가장 커졌다가 지나간다. 예전 것은 대시가 끝난 뒤에야 가장 컸다."""
    m = Made(1190 + i)
    n = int(0.44 * R)
    t = clock(n)
    u = [1.0, 0.94][i]
    path = u * (520 + 1500 * np.exp(-0.5 * ((t - 0.050) / 0.034) ** 2))
    shape = np.minimum(t / 0.045, 1) ** 1.3 * np.exp(-np.maximum(t - 0.05, 0) / 0.055)
    body = swoop(m, n, path, 0.62)
    out = np.stack([0.8 * body + 0.45 * swoop(Made(1195 + i + 7 * c), n, path * (1.0 + 0.06 * c), 0.62) for c in (0, 1)], 1) * (shape * (1 + 0.18 * np.sin(TAU * 31 * t)))[:, None]
    kick = 0.95 * thud(m, n, 215 * u, 88 * u, 45, 26) + 0.55 * fan(m, n, [[320, 0.8, 0.001, 0.020], [800, 0.8, 0.0008, 0.014], [1900, 0.5, 0.0006, 0.008], [4200, 0.22, 0.0004, 0.004]], 0.3)
    wetted = here(filt(kick, 70, 7500, 2), 0.15, n, i, True)
    return filt(out * 0.85 + wetted, 75, 8500, 2)


def toss(i: int) -> np.ndarray:
    """폭발물을 던지는 소리. 쇠고리가 빠지고 팔이 바람을 가른다. 낮게 미는 소리를 깔아 손을 떠난 순간을 알게 하고, 뒤이어 터지는 소리와 겹치지 않게 짧게 끊는다."""
    m = Made(1200 + i)
    n = int(0.42 * R)
    t = clock(n)
    u = [1.0, 0.95][i]
    out = 1.0 * thud(m, n, 265 * u, 122 * u, 40, 23, 0.5)
    out += 0.55 * fan(m, n, [[420, 0.8, 0.002, 0.030], [900, 0.8, 0.0015, 0.022], [1900, 0.5, 0.001, 0.013], [4000, 0.22, 0.0008, 0.006]], 0.3)
    arm = 480 * u * 2 ** (1.7 * np.sin(np.pi * np.clip(t / 0.18, 0, 1)))                       # 팔이 휘둘러지는 만큼 올라갔다가 내려온다
    out += 0.90 * swoop(m, n, arm, 0.55) * gate(t, 0.040, 0.060)
    out = push(out, 1.6)
    for sec, g in ((0.0, 0.30), (0.038, 0.16)):
        out += at_(g * metal(m, int(0.09 * R), 41, 1480 * u, 7, 0.016, 3.2), sec, n)
    return here(filt(out, 80, 8000, 2), 0.16, n, i, True)


# ── 맞고 막히고 부서지는 소리 ─────────────────────────────────

def hit(i: int) -> np.ndarray:
    """총알이 몸에 맞는 소리. 짧은 앞머리 뒤로 낮은 충격이 붙고, 곧바로 한 번 더 작게 으스러진다. 다치는 소리나 쓰러지는 소리가 같은 순간에 겹친다."""
    m = Made(1210 + i)
    n = int(0.22 * R)
    t = clock(n)
    u = [1.0, 0.93, 1.07, 0.97][i]
    crush = [[310 * u, 0.62, 0.0004, 0.021], [620 * u, 0.72, 0.0003, 0.017], [1250 * u, 0.60, 0.0003, 0.012], [2500 * u, 0.42, 0.0002, 0.007], [5000 * u, 0.24, 0.0002, 0.0032]]
    out = 1.25 * thud(m, n, 300 * u, 112 * u, 70, 34, 0.4) + 0.9 * filt(blast(t, 0.8), 200, 8000, 1) + fan(m, n, crush, 0.5)
    out += at_(0.42 * fan(m, n, crush[:4], 0.75), 0.015 + 0.003 * (i % 3), n)
    return here(filt(push(out, 2.1), 78, 9500, 2), 0.12, n, i)


def wall(i: int) -> np.ndarray:
    """총알이 벽에 맞는 소리. 예전 것은 쇠를 때리는 쨍한 소리가 0.2초쯤 울렸다. 마른 콘크리트가 톡 튀고 가루가 조금 떨어지는 소리로 바꿨다."""
    m = Made(1220 + i)
    n = int(0.26 * R)
    t = clock(n)
    u = [1.0, 0.92, 1.09, 0.96][i]
    out = 0.36 * m.ring(n, [[258 * u, 0.013, 0.8], [412 * u, 0.012, 1.0], [668 * u, 0.008, 0.7]])
    out += 1.15 * fan(m, n, [[270 * u, 0.55, 0.0005, 0.019], [540 * u, 0.70, 0.0004, 0.016], [1050 * u, 0.76, 0.0003, 0.012], [2000 * u, 0.62, 0.0002, 0.008], [3800 * u, 0.36, 0.0002, 0.0048], [7000, 0.15, 0.0002, 0.0025]], 0.6)
    out = push(out + 0.6 * filt(blast(t, 0.5), 300, 9000, 1), 1.7)
    out += 0.15 * dust(m, n, 14, 0.010, 0.105, 1200, 4600)
    return here(filt(out, 120, 9000, 2), 0.15, n, i)


def shield(i: int) -> np.ndarray:
    """방패가 받아 낸 소리. 두꺼운 판이 짧게 운다. 이 소리가 나면 정면으로는 뚫리지 않는다. 예전 것은 5kHz 의 쇳소리가 1초를 울렸다."""
    m = Made(1230 + i)
    n = int(0.46 * R)
    t = clock(n)
    u = [1.0, 0.965, 1.04][i]
    out = 1.9 * metal(m, n, 53, 438.0, 20, 0.070, 8.0, 0.10, 0.60, u)
    out += 0.60 * thud(m, n, 250 * u, 134 * u, 60, 36) + 0.60 * filt(blast(t, 0.5), 260, 9000, 1)
    out += 0.62 * fan(m, n, [[700, 0.6, 0.0003, 0.012], [1500, 0.75, 0.0002, 0.008], [3200, 0.45, 0.0002, 0.005], [6500, 0.18, 0.0002, 0.0025]], 0.45)
    return here(filt(push(out, 1.6), 95, 9000, 2), 0.18, n, i)


def plate(i: int) -> np.ndarray:
    """맞았지만 아직 서 있다. 방탄판에 금이 가는 짧고 마른 소리다. 맞는 소리의 몸통 위에 얹히도록 가운데 음역만 쓴다."""
    m = Made(1240 + i)
    n = int(0.24 * R)
    t = clock(n)
    u = [1.0, 1.06, 0.95][i]
    out = 1.35 * metal(m, n, 61, 612.0, 13, 0.027, 6.5, 0.25, 0.7, u)
    out += 0.60 * fan(m, n, [[800 * u, 0.7, 0.0003, 0.012], [1600 * u, 0.85, 0.0002, 0.008], [3200 * u, 0.45, 0.0002, 0.0045], [6200, 0.16, 0.0002, 0.0022]], 0.75)
    for sec, g in ((0.012, 0.55), (0.027, 0.36), (0.044, 0.18)):                              # 금이 번진다
        out += at_(g * fan(m, n, [[1000 * u, 0.7, 0.0002, 0.005], [2100 * u, 0.8, 0.0002, 0.0035], [4200 * u, 0.3, 0.0002, 0.002]], 0.85), sec + 0.003 * i, n)
    return here(filt(np.tanh(out * 1.3), 180, 8500, 2), 0.14, n, i + 1)


def kill(i: int) -> np.ndarray:
    """마지막 한 발. 맞는 소리보다 깊고 길어서, 보지 않아도 쓰러뜨린 줄 안다. 방탄판이 깨져 조각이 튄다."""
    m = Made(1250 + i)
    n = int(0.46 * R)
    t = clock(n)
    u = [1.0, 0.94, 1.055][i]
    out = 1.45 * at_(thud(m, n, 265 * u, 74 * u, 27, 14, 0.4), 0.004, n) + 0.9 * filt(blast(t, 1.2), 150, 8000, 1)
    out += fan(m, n, [[240 * u, 0.62, 0.0006, 0.055], [480 * u, 0.74, 0.0005, 0.042], [960 * u, 0.66, 0.0004, 0.029], [1900 * u, 0.46, 0.0003, 0.017], [3800 * u, 0.26, 0.0002, 0.0085], [7000, 0.10, 0.0002, 0.004]], 0.6)
    out = push(out, 2.2)
    out += 0.17 * dust(m, n, 12, 0.014, 0.150, 900, 3400)
    out += at_(0.34 * metal(m, int(0.14 * R), 71, 690.0, 9, 0.024, 4.0, u=u), 0.030, n)
    return here(filt(out, 56, 8800, 2), 0.20, n, i)


def body(i: int) -> np.ndarray:
    """쓰러진 몸이 바닥에 닿는 소리. 엉덩이와 어깨가 차례로 닿고, 놓친 총이 옆에 떨어진다."""
    m = Made(1260 + i)
    n = int(0.62 * R)
    t = clock(n)
    u = [1.0, 0.95, 1.05][i]
    out = np.zeros(n)
    for sec, g, base in ((0.0, 1.0, 112.0), (0.074 + 0.010 * i, 0.70, 130.0)):
        fall_ = thud(m, n, base * 1.7 * u, base * u, 40, 25, 0.5) + 0.45 * m.ring(n, [[base * 1.9 * u, 0.026, 1.0], [base * 3.1 * u, 0.017, 0.7]])
        fall_ += 0.66 * fan(m, n, [[260, 0.8, 0.002, 0.034], [560, 0.8, 0.0015, 0.026], [1200, 0.48, 0.001, 0.016], [2600, 0.20, 0.001, 0.008]], 0.3)
        out += at_(fall_, sec, n) * g
    out = np.tanh(out * 0.9)
    out += 0.10 * swoop(m, n, 1300 - 700 * np.clip(t / 0.2, 0, 1), 0.7) * gate(t, 0.030, 0.070)
    for sec, g in ((0.196 + 0.012 * i, 0.50), (0.268 + 0.016 * i, 0.25)):                      # 총이 한 번 튄다
        k = int(0.12 * R)
        out += at_(g * (metal(m, k, 81, 640.0, 9, 0.020, 4.5, u=u) + 0.25 * m.noise(k, 700, 3200) * np.exp(-clock(k) * 160)), sec, n)
    return here(filt(out, 62, 7000, 2), 0.20, n, i)


# ── 폭발 ────────────────────────────────────────────────────

def boom(i: int, size: float = 1.0, sharp: float = 1.0, seed: int = 1270) -> np.ndarray:
    """폭발. 갈라지는 앞머리, 가슴을 미는 낮은 충격, 높은 소리부터 사그라드는 불덩이, 뒤늦게 떨어지는 조각의 네 층이다.
    낮은 층을 세게 눌러 200~600Hz 에 배음을 얹었다. 그래서 폰에서도 폭발로 들린다. 예전 것은 힘의 83% 가 150Hz 아래였다."""
    m = Made(seed + i)
    n = int(1.45 * size * R)
    t = clock(n)
    u = [1.0, 0.94, 1.05][i] / size**0.25
    slow = filt(m.r.standard_normal(n), 5, 26)
    churn = 1 + 0.55 * slow / np.abs(slow).max()                                               # 불덩이가 뒤엉키며 들썩인다
    punch = 1 + 0.9 * np.exp(-t / 0.030)                                                       # 첫 0.03초가 가장 세다
    low = 1.5 * drop(n, 172 * u, 45 * u, 12, 5.4 / size) + 0.55 * drop(n, 345 * u, 92 * u, 14, 8.0 / size)
    low += fan(m, n, [[95 * u, 0.85, 0.004, 0.20 * size], [190 * u, 1.00, 0.003, 0.18 * size]], 0.3) * churn
    fire = fan(m, n, [[380 * u, 1.00, 0.0025, 0.150 * size], [760 * u, 0.85, 0.002, 0.110 * size], [1500 * u, 0.58 * sharp, 0.0015, 0.070 * size],
                      [3000 * u, 0.34 * sharp, 0.001, 0.040 * size], [5600 * u, 0.17 * sharp, 0.0005, 0.022 * size], [8500, 0.07 * sharp, 0.0005, 0.012]], 0.45) * churn
    crack = 2.2 * filt(blast(t, 1.8), 110, 9000, 1) + sharp * fan(m, n, [[1300, 0.9, 0.0003, 0.013], [2700, 0.8, 0.0003, 0.009], [5200, 0.45, 0.0002, 0.005]], 0.5)
    out = push((push(low, 2.6) * 1.05 + 0.42 * fire) * punch + 0.62 * crack, 1.9)
    roar = m.noise(n, 120, 760) * np.minimum(t / 0.09, 1) * np.exp(-np.maximum(t - 0.09, 0) / (0.23 * size)) * churn
    out += 0.115 * roar
    out += 0.085 * m.grains(n, int(60 * size), 0.20 * size, 0.07, 800, 3600, 0.0019)
    for _ in range(14):                                                                        # 덩어리가 뒤늦게 바닥에 떨어진다
        k = int(0.09 * R)
        hz, when = m.r.uniform(260, 700), 0.16 + 0.75 * size * m.r.uniform(0, 1) ** 1.3
        lump = m.ring(k, [[hz, 0.012, 1.0], [hz * 1.63, 0.009, 0.8], [hz * 2.7, 0.006, 0.4]]) + 0.4 * m.noise(k, 500, 3000) * np.exp(-clock(k) * 190)
        out += at_(lump * m.r.uniform(0.4, 1.0) * 0.060 * np.exp(-when * 1.9), when, n)
    return here(filt(out, 36, 9500, 2), 0.34, n, i, True, 120.0)


def burst(i: int) -> np.ndarray:
    """자폭병이 터지는 소리. 폭탄보다 앞머리가 날카롭고 길며, 몸에 두른 쇳조각이 흩어진다."""
    m = Made(1285 + i)
    x = boom(i, 1.25, 1.45, 1280)
    n = len(x)
    out = x / np.abs(x).max()
    for a in range(16):
        k = int(0.10 * R)
        ping = metal(m, k, 91 + a, m.r.uniform(900, 2100), 6, 0.016, 3.0)
        side, when = m.r.uniform(0.25, 0.75), 0.04 + m.r.exponential(0.17)
        if when < 1.0:
            out += np.stack([at_(ping, when, n) * (1 - side), at_(ping, when, n) * side], 1) * 0.16 * np.exp(-1.4 * when)
    return out


# ── 경비 ────────────────────────────────────────────────────

def guard_shot(i: int) -> np.ndarray:
    """경비의 총. 요원의 총보다 낮고 뭉툭하며 떨어지는 음이 없다. 본편의 것에 몸통과 방의 답을 더했다."""
    m = Made(1290 + i)
    n = int(0.52 * R)
    t = clock(n)
    dry = ns.load(SFX / f"enemy_patrol_fire{i + 1}.wav")
    out = at_(dry / np.abs(dry).max(), 0, n) + 0.80 * thud(m, n, 192, 80, 46, 23, 0.5)
    out += 0.50 * fan(m, n, [[260, 0.9, 0.0005, 0.044], [520, 0.85, 0.0004, 0.032], [1050, 0.6, 0.0003, 0.018], [2300, 0.32, 0.0003, 0.008], [4600, 0.15, 0.0002, 0.004]], 0.5)
    return here(filt(push(out, 1.7), 60, 7000, 2), 0.24, n, i + 1)


def aim(_: int) -> np.ndarray:
    """저격수가 겨누는 소리. 0.8초 동안 톱니가 점점 빨리 감기고 음이 차오른다. 쏘는 소리로만 끝나야 하므로 끝을 맺지 않고 남는다.
    예전 것은 바람 소리에 가까워 다른 바람 소리와 섞였다. 감길 때마다 딱딱 끊겨야 싸우는 중에도 들린다."""
    m = Made(1300)
    n = int(1.65 * R)
    t = clock(n)
    u = np.clip(t / 0.80, 0, 1)
    hz = 392.0 * 2 ** (0.90 * u**1.4)
    beat = np.cumsum(8.0 + 17 * u**1.6) / R
    phase = TAU * np.cumsum(hz) / R
    tone = np.zeros((n, 2))
    for c in (0, 1):
        for h in range(1, 8):
            g = h**-0.55 * np.exp(-((hz * h / 2600) ** 2))
            tone[:, c] += g * (np.sin(phase * h * (1.004 if c else 0.997) + c) + 0.55 * np.sin(phase * h * 1.0595 + 2 * c))      # 반음을 겹쳐 편하지 않다
    pulse = 0.16 + 0.84 * (0.5 + 0.5 * np.cos(TAU * beat)) ** 2.2
    shape = db(-11 * (1 - u) ** 1.2) * np.minimum(t / 0.004, 1) * np.where(t > 0.80, 0.60 * np.exp(-(t - 0.80) / 0.36) + 0.40 * np.exp(-(t - 0.80) / 0.03), 1.0)
    out = 0.42 * tone * pulse[:, None]
    k = int(0.045 * R)
    for when in np.append(0.0, t[1:][np.diff(np.floor(beat)) > 0]):                          # 톱니가 하나씩 걸린다
        if when < 1.15:
            tooth = metal(m, k, 131, 640.0, 8, 0.009, 4.5, 0.2) + 0.55 * m.noise(k, 900, 3000) * np.exp(-clock(k) * 230)
            out += at_(1.15 * tooth, when, n)[:, None]
    out = np.tanh(out * shape[:, None] * 0.9)
    return filt(out, 170, 5200, 2)


def rifle(i: int) -> np.ndarray:
    """저격수가 쏘는 소리. 이 게임에서 가장 굵은 총이다. 짧고 세게 갈라진 다음 낮은 소리가 길게 구르고, 먼 벽이 두 번 답한다.
    예전 것은 앞에 0.06초가 비어 있고 겨누던 선보다 0.1초 늦게 터졌다."""
    m = Made(1310 + i)
    n = int(1.05 * R)
    t = clock(n)
    u = [1.0, 0.95][i]
    out = 2.3 * filt(blast(t, 0.75), 150, 11000, 1) + 1.15 * thud(m, n, 235 * u, 68 * u, 32, 13, 0.45)
    out += fan(m, n, [[170 * u, 0.50, 0.0006, 0.090], [340 * u, 0.68, 0.0005, 0.070], [680 * u, 0.74, 0.0004, 0.047], [1360 * u, 0.66, 0.0003, 0.030], [2700 * u, 0.52, 0.0003, 0.018],
                      [5200 * u, 0.32, 0.0002, 0.010], [8500, 0.16, 0.0002, 0.005]], 0.5)
    out += at_(0.50 * bit("enemy_sniper_fire", 0.098, 0.235, 300, 8000, u), 0, n)
    out = push(out, 2.2)
    far = filt(out, 160, 1800, 1)
    out = here(filt(out, 48, 11000, 2), 0.34, n, i, True, 140.0)
    for sec, g, side in ((0.118, 0.130, 0.72), (0.207, 0.080, 0.30)):
        back = at_(filt(far, 150, 1800 if sec < 0.15 else 1000, 1), sec + 0.004 * i, n) * g
        out += np.stack([back * (1 - side), back * side], 1) * 1.4
    return out


def notice(_: int) -> np.ndarray:
    """경비가 알아챈 소리. 둥글게 올라가는 두 음이다. 예전 것과 뜻은 같고, 단추 소리가 아니라 줄을 튕긴 소리로 들리게 했다."""
    m = Made(1320)
    n = int(0.42 * R)
    out = np.zeros(n)
    for sec, hz, g, fall in ((0.0, SOL4, 0.75, 0.040), (0.078, RE5, 1.0, 0.085)):
        k = n - int(sec * R)
        t = clock(k)
        pluck = np.sin(TAU * hz * t + 1.5 * np.exp(-t * 48) * np.sin(TAU * hz * 1.41 * t)) + 0.16 * np.sin(TAU * hz * 1.029 * t + 0.6 * np.exp(-t * 60) * np.sin(TAU * hz * 2 * t))
        out += at_(g * (pluck * np.exp(-t / fall) * np.minimum(t / 0.0015, 1) + 0.25 * m.noise(k, 600, 2600) * np.exp(-t * 240)), sec, n)
    return here(filt(out, 160, 4600, 2), 0.20, n, 0)


# ── 줍고 고르고 여는 소리 ─────────────────────────────────────

def orb(i: int) -> np.ndarray:
    """경험치를 줍는 소리. 나무 건반을 솜채로 살짝 친 음이다. 잇달아 주우면 솔, 도, 레, 솔로 올라간다(DaySound)."""
    n = int(0.30 * R)
    hz = (SOL4, DO5, RE5, SOL5)[i]
    m = Made(1330 + i)
    t = clock(n)
    out = wood(n, hz, 0.075, 0.8) + 0.30 * wood(n, hz / 2, 0.045, 0.4) + 0.05 * m.noise(n, 700, 2600) * np.exp(-t * 330)
    return here(out, 0.14, n, i)


def shard(_: int) -> np.ndarray:
    """회복 조각을 줍는 소리. 경험치와 같은 나무 소리에 부드러운 두 음이 겹친다. 모인 만큼 높아지는 것은 게임이 한다."""
    n = int(0.40 * R)
    out = wood(n, SOL4, 0.100, 0.6) + at_(0.75 * wood(n, RE5, 0.090, 0.5), 0.042, n)
    soft = air(n, SOL4 / 2, 0.018, 0.075, 1340).mean(1)
    return here(out + 0.40 * soft, 0.16, n, 0)


def heal(_: int) -> np.ndarray:
    """체력이 차는 소리. 숨을 들이쉬듯 차오르는 화음에 두 음이 올라간다. 예전 것은 줍고 0.1초 뒤에야 들렸다."""
    m = Made(1350)
    n = int(0.90 * R)
    t = clock(n)
    out = 0.55 * air(n, SOL3, 0.045, 0.20, 1351) + 0.42 * air(n, RE4, 0.070, 0.22, 1352)
    out += np.stack([wood(n, SOL4, 0.16, 0.6) + at_(0.95 * wood(n, RE5, 0.19, 0.55), 0.085, n)] * 2, 1) * 0.75
    out += 0.10 * np.stack([swoop(Made(1353 + c), n, 500 + 900 * np.clip(t / 0.25, 0, 1), 0.6) for c in (0, 1)], 1) * gate(t, 0.10, 0.10)[:, None]
    out[:, 0] += 0.30 * drop(n, 190, 98, 30, 14)
    out[:, 1] += 0.30 * drop(n, 190, 98, 30, 14)
    return here_(out, 0.20, n, 1)


def level(_: int) -> np.ndarray:
    """레벨이 올랐다. 경험치를 주울 때의 네 음이 한꺼번에 이어지고 화음이 받친다. 예전 것은 힘의 거의 전부가 2.5kHz 위에 있었다."""
    n = int(1.40 * R)
    t = clock(n)
    out = np.zeros((n, 2))
    for k, (hz, side) in enumerate(((SOL4, 0.38), (DO5, 0.60), (RE5, 0.42), (SOL5, 0.55))):
        x = at_(wood(n, hz, 0.21 + 0.05 * (k == 3), 0.75) + 0.35 * wood(n, hz / 2, 0.15, 0.4), 0.062 * k, n) * (0.80 + 0.07 * k)
        out += np.stack([x * (1 - side), x * side], 1) * 1.5
    out += 0.34 * air(n, SOL3, 0.10, 0.34, 1361) + 0.26 * air(n, RE4, 0.14, 0.34, 1362) + 0.16 * air(n, SOL4, 0.20, 0.32, 1363)
    out += at_(0.20 * glass(n, SOL5 * 2, 0.22) + 0.10 * glass(n, RE5 * 2, 0.26), 0.190, n)[:, None]
    out += (0.55 * drop(n, 165, 65.4, 24, 8.5))[:, None]
    return here_(out, 0.26, n, 2)


def pick(_: int) -> np.ndarray:
    """기술을 고른 소리. 자물쇠가 맞물리는 낮은 소리 위에 두 음이 함께 울린다."""
    m = Made(1370)
    n = int(0.85 * R)
    t = clock(n)
    lock = 1.0 * drop(n, 215, 82, 42, 18) + 0.55 * m.ring(n, [[263, 0.030, 1.0], [418, 0.024, 0.8], [671, 0.016, 0.5], [1102, 0.010, 0.3]]) + 0.40 * fan(m, n, [[600, 0.7, 0.0005, 0.014], [1500, 0.5, 0.0004, 0.008]], 0.4)
    out = np.stack([push(lock, 1.5) * 0.75] * 2, 1)
    for hz, sec, side in ((SOL4, 0.0, 0.42), (RE5, 0.004, 0.58), (SOL5, 0.082, 0.50)):
        x = at_(wood(n, hz, 0.17, 0.75), sec, n) * 0.62
        out += np.stack([x * (1 - side), x * side], 1) * 1.6
    out += 0.24 * air(n, SOL3, 0.030, 0.19, 1371) + 0.18 * air(n, RE4, 0.040, 0.19, 1372) + at_(0.13 * glass(n, SOL5 * 2, 0.12), 0.084, n)[:, None]
    return here_(out, 0.22, n, 3)


def clear(_: int) -> np.ndarray:
    """판을 깼다. 낮은 솔에서 시작해 네 음이 넓게 올라가고 화음이 남는다."""
    n = int(1.90 * R)
    out = np.zeros((n, 2))
    for k, (hz, side) in enumerate(((SOL3, 0.50), (RE4, 0.36), (SOL4, 0.62), (RE5, 0.48))):
        x = at_(wood(n, hz, 0.36, 0.7) + 0.30 * wood(n, hz * 2, 0.20, 0.4), 0.105 * k, n) * (1.0 - 0.06 * k)
        out += np.stack([x * (1 - side), x * side], 1) * 1.5
    out += 0.42 * air(n, SOL3 / 2, 0.08, 0.55, 1381) + 0.34 * air(n, SOL3, 0.22, 0.52, 1382) + 0.24 * air(n, RE4, 0.34, 0.48, 1383) + 0.10 * air(n, SOL4, 0.42, 0.44, 1384)
    out += (0.60 * drop(n, 150, 49, 18, 6.0))[:, None] + at_(0.12 * glass(n, SOL5 * 2, 0.40), 0.320, n)[:, None]
    return here_(out, 0.30, n, 0)


def solved(_: int) -> np.ndarray:
    """방의 장치를 풀었다. 판을 깬 소리의 앞 토막만 짧게 쓴다."""
    n = int(0.95 * R)
    out = np.zeros((n, 2))
    for k, (hz, side) in enumerate(((RE4, 0.40), (SOL4, 0.58), (RE5, 0.48))):
        x = at_(wood(n, hz, 0.20, 0.75) + 0.25 * wood(n, hz / 2, 0.14, 0.4), 0.075 * k, n)
        out += np.stack([x * (1 - side), x * side], 1) * 1.5
    out += 0.28 * air(n, SOL3, 0.06, 0.26, 1391) + 0.18 * air(n, RE4, 0.12, 0.26, 1392) + at_(0.14 * glass(n, SOL5 * 2, 0.20), 0.152, n)[:, None]
    return here_(out, 0.24, n, 1)


def door(_: int) -> np.ndarray:
    """출구의 문. 빗장이 풀리고, 눌려 있던 공기가 빠지며 문이 밀려 올라가 멎는다. 예전 것은 9kHz 의 바람 소리뿐이었다."""
    m = Made(1400)
    n = int(1.00 * R)
    t = clock(n)
    out = 1.5 * metal(m, n, 101, 172.0, 14, 0.038, 12.0, 0.35) + 0.6 * thud(m, n, 176, 92, 45, 27) + 0.5 * fan(m, n, [[500, 0.8, 0.0006, 0.018], [1300, 0.7, 0.0005, 0.010], [2900, 0.38, 0.0004, 0.005], [6000, 0.14, 0.0003, 0.003]], 0.4)
    hiss = swoop(m, n, 2300 * np.exp(-t * 2.4) + 420, 0.85) * np.clip((t - 0.03) / 0.03, 0, 1) * np.exp(-np.maximum(t - 0.06, 0) / 0.13)
    run = np.clip((t - 0.05) / 0.06, 0, 1) * np.clip((0.47 - t) / 0.05, 0, 1)
    hz = 86 + 40 * np.clip((t - 0.05) / 0.30, 0, 1)
    motor = np.tanh(2.0 * np.sin(TAU * np.cumsum(hz) / R) + 0.8 * np.sin(TAU * np.cumsum(hz * 2.02) / R + 1))
    motor = filt(motor + 0.6 * m.noise(n, 180, 1100) * (1 + 0.5 * np.sin(TAU * np.cumsum(hz / 3) / R)), 150, 1300, 1)
    out += 0.28 * hiss + 0.17 * motor * run
    k = int(0.3 * R)
    out += at_(1.0 * metal(m, k, 102, 126.0, 12, 0.046, 10.0, 0.5) + 0.24 * m.noise(k, 300, 2400) * np.exp(-clock(k) * 70), 0.462, n)
    return here(filt(np.tanh(out * 1.1), 70, 8000, 2), 0.26, n, 2, True)


def bolt(_: int) -> np.ndarray:
    """잠긴 문의 빗장이 풀리는 소리. 무거운 쇠막대가 두 번에 걸쳐 빠진다. 본편의 소리를 가운데 층으로 썼다."""
    m = Made(1410)
    n = int(0.95 * R)
    t = clock(n)
    out = np.zeros(n)
    for sec, g, u in ((0.0, 0.72, 1.10), (0.128, 1.0, 1.0)):
        bar = 1.05 * thud(m, n, 210 * u, 80 * u, 36, 16, 0.35) + 1.7 * metal(m, n, 111, 149.0, 18, 0.086, 13.0, 0.42, 0.7, u)
        bar += 0.60 * fan(m, n, [[420, 0.8, 0.0006, 0.026], [950, 0.8, 0.0005, 0.017], [2100, 0.55, 0.0004, 0.009], [4600, 0.24, 0.0003, 0.004]], 0.5)
        out += at_(bar, sec, n) * g
    out += at_(0.55 * bit("gate_unlock", 0.10, 0.30, 180, 6000), 0.040, n)
    out += 0.10 * m.noise(n, 500, 2200) * (np.sin(TAU * 52 * t) > 0.2) * np.clip((t - 0.02) / 0.01, 0, 1) * np.clip((0.125 - t) / 0.01, 0, 1)      # 쇠막대가 끌린다
    return here(filt(push(out, 1.9), 52, 8000, 2), 0.30, n, 3, True, 140.0)


# ── 메뉴 ────────────────────────────────────────────────────

def ui_focus(i: int) -> np.ndarray:
    """단추 위로 옮겨 갈 때. 손톱으로 나무를 살짝 건드린 만큼이다."""
    n = int(0.10 * R)
    return wood(n, (RE5, DO5)[i], 0.016, 0.9) + 0.12 * Made(1420 + i).noise(n, 700, 2600) * np.exp(-clock(n) * 420)


def ui_confirm(_: int) -> np.ndarray:
    """골랐다. 낮은 음에서 높은 음으로 짧게 두 번. 예전 것은 144Hz 의 낮은 음이라 폰에서는 거의 들리지 않았다."""
    n = int(0.36 * R)
    out = wood(n, SOL4, 0.055, 0.8) + 0.45 * drop(n, 230, 130, 50, 34) + at_(1.0 * wood(n, RE5, 0.080, 0.7), 0.052, n)
    return here(out, 0.12, n, 0)


def ui_cancel(_: int) -> np.ndarray:
    """물렀다. 고른 소리를 거꾸로 내려온다."""
    n = int(0.36 * R)
    out = 0.9 * wood(n, RE5, 0.045, 0.7) + at_(1.0 * wood(n, SOL4, 0.080, 0.6) + 0.45 * drop(n, 190, 110, 40, 30), 0.052, n)
    return here(out, 0.12, n, 1)


def ui_open(_: int) -> np.ndarray:
    """메뉴가 열린다. 낮은 두 음이 함께 부드럽게 울린다."""
    n = int(0.60 * R)
    out = wood(n, SOL3, 0.13, 0.7) + 0.8 * wood(n, RE4, 0.12, 0.7) + at_(0.5 * wood(n, SOL4, 0.10, 0.5), 0.045, n)
    both = np.stack([out, out], 1) + 0.5 * air(n, SOL3, 0.030, 0.12, 1430)
    return here_(both, 0.16, n, 2)


def here_(x: np.ndarray, gain: float, n: int, which: int) -> np.ndarray:
    """두 줄짜리 소리를 방에 놓는다."""
    return x + conv(filt(x.mean(1), 170, 6500, 1), DRY[which % len(DRY)], n) * gain


# 이름 -> [짓는 함수, 가짓수, 초당 kbit, 크기를 맞출 예전 소리(이름이 같으면 비운다)]
CUES: dict = {
    "bullet_fire": [shot, 4, 128, ""],
    "bullet_impact_enemy": [hit, 4, 88, ""],
    "bullet_impact_wall": [wall, 4, 88, ""],
    "bullet_deflect_shield": [shield, 3, 88, ""],
    "enemy_hurt": [plate, 3, 88, ""],
    "enemy_death": [kill, 3, 88, ""],
    "body_fall": [body, 3, 72, ""],
    "player_step": [step, 6, 72, ""],
    "player_jump": [jump, 3, 72, ""],
    "player_jump_air": [hop, 2, 72, "player_jump"],
    "player_land": [land, 3, 72, ""],
    "player_dash": [dash, 2, 112, ""],
    "player_hurt": [hurt, 3, 112, ""],
    "player_death": [down, 1, 96, ""],
    "bomb_explode": [boom, 3, 128, ""],
    "enemy_bomber_explode": [burst, 2, 128, ""],
    "skill_active_use": [toss, 2, 96, ""],
    "xp_collect": [orb, 4, 64, ""],
    "heal_shard": [shard, 1, 64, ""],
    "hp_collect": [heal, 1, 80, ""],
    "levelup": [level, 1, 96, ""],
    "skill_pick": [pick, 1, 96, ""],
    "enemy_patrol_fire": [guard_shot, 3, 80, ""],
    "enemy_sniper_charge": [aim, 1, 80, ""],
    "enemy_sniper_fire": [rifle, 2, 128, ""],
    "enemy_notice": [notice, 1, 64, ""],
    "hatch_open": [door, 1, 96, ""],
    "gate_unlock": [bolt, 1, 96, ""],
    "stage_clear_chime": [clear, 1, 96, ""],
    "challenge_clear": [solved, 1, 96, ""],
    "ui_focus": [ui_focus, 2, 56, ""],
    "ui_confirm": [ui_confirm, 1, 64, ""],
    "ui_cancel": [ui_cancel, 1, 64, ""],
    "ui_pause_open": [ui_open, 1, 80, ""],
}
# 화면 안의 자리에서 나는 소리. AudioStreamPlayer2D 는 가운데에서 두 귀에 절반씩 보내므로 6dB 작다
PLACED = {"bullet_impact_enemy", "bullet_impact_wall", "bullet_deflect_shield", "enemy_hurt", "enemy_death", "body_fall", "bomb_explode", "enemy_bomber_explode",
          "enemy_patrol_fire", "enemy_sniper_charge", "enemy_sniper_fire", "enemy_notice"}
NEAR = 1.5                          # 띠의 힘이 이만큼 안에 있으면 같은 크기로 친다(sfx_level.py 가 파일을 고칠 때 쓰는 폭과 같다)
ALONE = 4.0                         # 홀로 들을 때의 크기는 이만큼(phon) 넘게 키우지 않는다
# 띠의 힘을 더 키워도 되는 것(dB). 까닭을 함께 적는다
LOUDER = {
    "ui_focus": [12.0, "예전 것은 거의 5kHz 위의 바스락거림뿐이라 띠의 힘으로는 견줄 수 없다"],
}
# 곡 위에서 예전보다 더 도드라져도 되는 것(배). 까닭을 함께 적는다
ROOMY = {
    "bomb_explode": [1.7, "낮은 울림뿐이던 것에 가운데 음역이 생겨 곡 위로 올라온다. 띠의 힘은 예전과 같다. 예전 폭발은 요원의 총보다 작게 들렸다"],
}
# 예전보다 덜 도드라지는 채로 두는 것
SOFTER = {
    "player_death": "예전 것은 어느 소리보다 크고 1초를 울렸다. 띠의 힘을 맞췄으니 더 키우면 찌그러진다",
}


# ── 묶고 재기 ────────────────────────────────────────────────

@functools.lru_cache(400)
def ears(p: Path) -> np.ndarray:
    """두 귀에 닿는 두 줄. ffmpeg 이 한 줄과 두 줄을 서로 바꿀 때 크기를 3dB 바꾸므로 제 줄 수대로 푼다."""
    ch = int(subprocess.run(["ffprobe", "-v", "error", "-select_streams", "a:0", "-show_entries", "stream=channels", "-of", "csv=p=0", str(p)], capture_output=True, text=True, check=True).stdout.strip().strip(","))
    x = ns.load(p, ch)
    return np.stack([x, x], 1) if ch == 1 else x


def old_files(name: str) -> list[Path]:
    return sorted(p for p in SFX.iterdir() if p.suffix in (".mp3", ".ogg", ".wav") and re.fullmatch(re.escape(name) + r"\d?", p.stem))


def in_game(name: str) -> float:
    """SfxPlayer 가 이 소리에 더하는 크기(dB). 자리가 있는 소리는 두 귀에 나뉘는 몫까지 친다."""
    return sfx_level.BASE + sfx_level.offsets().get(name, 0.0) - (6.0 if name in PLACED else 0.0)


def weigh(x: np.ndarray, gain: float) -> dict:
    """게임에서의 크기로 잰다. band 는 sfx_level.py 와 같은 잣대(150~8000Hz 의 가장 센 50ms)이고 BASE 를 빼고 적는다.
    alone 은 홀로 들을 때의 크기(phon), over 는 곡 위에서 도드라지는 만큼(손)이다."""
    y = x * db(gain)
    return {"band": ns.loud(y) - sfx_level.BASE, "alone": ear.both(y), "over": SONG[0].above(y), "peak": 20 * np.log10(np.abs(y).max() + 1e-9)}


def old_size(name: str) -> dict:
    """예전 소리의 크기. 여럿이면 평균이다."""
    got = [weigh(ears(p), in_game(name)) for p in old_files(name)]
    return {k: float(np.mean([g[k] for g in got])) for k in got[0]}


def fit(x: np.ndarray, name: str, like: str, was: dict) -> float:
    """게임에서 들리는 크기를 예전 것에 맞추는 dB. 곡 위에서 도드라지는 만큼을 맞추되, 띠의 힘과 홀로 들을 때의 크기는 정한 폭 넘게 키우지 않는다.
    곡 없이 잰 크기로만 맞추면, 곡과 음역이 겹치는 소리는 게임에서 묻히고 높은 소리만 살아남는다."""
    goal = was["over"] * ROOMY.get(name, [1.0])[0]
    top = was["band"] + LOUDER.get(name, [NEAR])[0] - weigh(x, in_game(like))["band"]
    lo, hi = top - 32.0, top
    fits = lambda g: (lambda now: now["over"] <= goal and now["alone"] <= was["alone"] + ALONE)(weigh(x, in_game(like) + g))
    if fits(top):
        return top
    for _ in range(9):
        mid = (lo + hi) / 2
        lo, hi = (mid, hi) if fits(mid) else (lo, mid)
    return lo


def make(name: str, i: int) -> np.ndarray:
    x = CUES[name][0](i)
    k = int(len(x) * 0.35)                                 # 울림이 뚝 끊기지 않게 끝을 줄인다
    x[-k:] = (x[-k:].T * np.cos(np.linspace(0, np.pi / 2, k)) ** 2).T
    return x / np.abs(x).max() * 0.90


def build(keep: Path | None) -> dict:
    jobs = [(name, i) for name, c in CUES.items() for i in range(c[1])]
    with ThreadPoolExecutor(8) as ex:
        was = dict(ex.map(lambda k: (k, old_size(CUES[k][3] or k)), CUES))

    def one(job: tuple) -> tuple[bytes, float]:
        name, i = job
        x = make(name, i)
        ch = 1 if x.ndim == 1 else 2
        with tempfile.TemporaryDirectory() as td:
            p = Path(td) / "a.mp3"
            ns.mp3(x, p, ch, R, CUES[name][2])
            back = ears(p)
            if keep:
                ns.wav(keep / f"{name}{i + 1}.wav", x)
            return p.read_bytes(), fit(back, name, CUES[name][3] or name, was[name])

    with ThreadPoolExecutor(6) as ex:
        parts = list(ex.map(one, jobs))
    table: dict = {}
    blob = b""
    for (name, _), (raw, gain) in zip(jobs, parts):
        table.setdefault(name, []).append([len(blob), len(raw), round(gain, 1)])
        blob += raw
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(blob)
    return table


def write_table(table: dict) -> None:
    rows = "\n".join('\t"%s": [%s],' % (k, ", ".join("[%d, %d, %.1f]" % tuple(v) for v in vs)) for k, vs in table.items())
    TABLE.write_text(f'''class_name DayCues
extends RefCounted

# 밝은 방의 새 효과음 표. tools/sfx_day.py 가 쓴다. 손으로 고치지 않는다.
# 묶음(assets/bgm/day/fx.mp3)에서 소리마다 [시작 바이트, 바이트 수, 예전 소리와 크기를 맞추는 dB] 들이다. 여럿이면 번갈아 튼다.

const PACK: Dictionary = {{
{rows}
}}
''', encoding="utf-8", newline="\n")


def read_table() -> dict:
    src = TABLE.read_text(encoding="utf-8")
    out: dict = {}
    for name, body_ in re.findall(r'^\t"(\w+)": \[(.*)\],$', src, re.M):
        out[name] = [[int(a), int(b), float(c)] for a, b, c in re.findall(r"\[(\d+), (\d+), (-?[\d.]+)\]", body_)]
    return out


def takes(table: dict) -> dict:
    """묶음을 표대로 잘라 되푼다. 이름 -> 두 줄짜리 소리들. 크기는 맞추는 dB 를 곱한 뒤의 것이다."""
    blob = OUT.read_bytes()

    def one(cut: list) -> np.ndarray:
        with tempfile.TemporaryDirectory() as td:
            p = Path(td) / "a.mp3"
            p.write_bytes(blob[cut[0]:cut[0] + cut[1]])
            return ears(p) * db(cut[2])

    jobs = [(name, cut) for name, cuts in table.items() for cut in cuts]
    with ThreadPoolExecutor(8) as ex:
        got = list(ex.map(lambda j: one(j[1]), jobs))
    out: dict = {}
    for (name, _), x in zip(jobs, got):
        out.setdefault(name, []).append(x)
    return out


def shape(x: np.ndarray) -> dict:
    """앞머리와 꼬리의 길이(ms), 힘의 가운데 높이, 작은 스피커에서 잃는 힘"""
    one = x if x.ndim == 1 else x.mean(1)
    k = R // 1000
    e = np.abs(one[: len(one) // k * k]).reshape(-1, k).max(1)
    top = e.max()
    first = int(np.argmax(e > top * 0.5))
    tail = np.where(e > top * 0.1)[0]
    hz = np.fft.rfftfreq(len(one), 1 / R)
    p = np.abs(np.fft.rfft(one)) ** 2
    small = p / (1 + (300 / np.maximum(hz, 1)) ** 4)
    return {"rise": first, "tail": int(tail[-1] - np.argmax(e)), "low": float(p[hz < 150].sum() / p.sum()), "high": float(p[hz > 5000].sum() / p.sum()), "lost": float(10 * np.log10(small.sum() / p.sum()))}


def compare(show: bool) -> int:
    """예전 소리와 새 소리를 견준다. 고칠 것의 수를 돌려준다."""
    open_song()
    table = read_table()
    size = OUT.stat().st_size
    bad = 0
    if size > LIMIT or max(c[0] + c[1] for v in table.values() for c in v) != size or set(table) != set(CUES):
        print("        day/fx.mp3 가 표와 다르거나 1MB 를 넘는다(%d 바이트). python tools/sfx_day.py 로 다시 짓고 --import 한다" % size)
        return 1
    new = takes(table)
    if show:
        print("%-22s %22s   %21s   %22s   %12s %13s %13s %13s %13s" % ("", "띠의 힘(dB)", "홀로 들을 때(phon)", "곡 위에서(손)", "날카로움", "앞머리(ms)", "꼬리(ms)", "150Hz 아래", "작은 스피커"))
    with ThreadPoolExecutor(8) as ex:
        sizes = dict(ex.map(lambda k: (k, (old_size(CUES[k][3] or k), [weigh(x, in_game(CUES[k][3] or k)) for x in new[k]])), new))
    for name, xs in new.items():
        files = [ears(p) for p in old_files(CUES[name][3] or name)]
        was, now = sizes[name]
        band, alone, over = (float(np.mean([v[k] for v in now])) for k in ("band", "alone", "over"))
        times = over / was["over"] / ROOMY.get(name, [1.0])[0]
        why = []
        if band > was["band"] + LOUDER.get(name, [NEAR])[0] + 0.3:
            why.append("띠의 힘이 예전보다 %.1f dB 크다" % (band - was["band"]))
        if times > 1.15 or alone > was["alone"] + ALONE + 1.0:
            why.append("예전보다 크다(곡 위에서 %.2f배, 홀로 들을 때 %+.1f phon)" % (times, alone - was["alone"]))
        if times < 0.80 and name not in SOFTER:
            why.append("곡에 묻힌다(예전의 %.2f배)" % times)
        if max(v["alone"] for v in now) - min(v["alone"] for v in now) > 2.5:
            why.append("변주끼리 크기가 %.1f phon 다르다" % (max(v["alone"] for v in now) - min(v["alone"] for v in now)))
        if max(v["peak"] for v in now) > -1.0:
            why.append("봉우리가 %.1f dB 라 다른 소리와 겹치면 찌그러진다" % max(v["peak"] for v in now))
        if max(sfx_level.weigh(x.mean(1))["rumble"] for x in xs) > sfx_level.RUMBLE:
            why.append("힘이 30Hz 아래에 몰렸다")
        if max(shape(x)["rise"] for x in xs) > 60 and name != "enemy_sniper_charge":
            why.append("앞머리가 늦다")
        bad += bool(why)
        if show:
            a, b = [shape(x) for x in files], [shape(x) for x in xs]
            pair = lambda k, f, s=1.0: "%s -> %s" % (f % (s * np.mean([v[k] for v in a])), f % (s * np.mean([v[k] for v in b])))
            print("%-24s %6.1f -> %6.1f (%+5.1f)   %5.1f -> %5.1f (%+4.1f)   %5.1f -> %5.1f (%.2f배)   %4.2f -> %4.2f %13s %13s %13s %15s" % (
                name + (" x%d" % len(xs) if len(xs) > 1 else ""), was["band"], band, band - was["band"], was["alone"], alone, alone - was["alone"], was["over"], over, over / was["over"],
                np.mean([ear.sharpness(x) for x in files]), np.mean([ear.sharpness(x) for x in xs]), pair("rise", "%.0f"), pair("tail", "%.0f"), pair("low", "%.0f%%", 100), pair("lost", "%.0f dB")))
        if why:
            print("        day/%s: %s" % (name, ", ".join(why)))
    if show or __name__ == "__main__":
        print("[sfx_day] 소리 %d가지 %d개, %dKB, 고칠 것 %d개" % (len(new), sum(map(len, new.values())), size // 1024, bad))
    return bad


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--table", action="store_true")
    ap.add_argument("--wav", default="")
    a = ap.parse_args()
    if a.check or a.table:
        return min(compare(a.table), 1)
    keep = Path(a.wav) if a.wav else None
    if keep:
        keep.mkdir(parents=True, exist_ok=True)
    open_rooms()
    open_song()
    write_table(build(keep))
    return min(compare(True), 1)


def open_rooms() -> None:
    """어두운 방과 같은 콘크리트 방이다. 불이 켜진 방은 물건이 많아 덜 울리므로 뒤를 빨리 줄인다."""
    for s in range(4):
        ir = ns.room(700 + s, 0.8)
        DRY.append(ir * np.exp(-clock(len(ir)) * 11.0)[:, None])


def open_song() -> None:
    if SONG:
        return
    def cut(job: tuple) -> np.ndarray:
        raw = subprocess.run(["ffmpeg", "-v", "error", "-ss", str(job[1]), "-t", "1.3", "-i", str(ROOT / "assets" / "bgm" / f"{job[0]}.mp3"), "-ac", "2", "-ar", str(R), "-f", "f32le", "-"],
                             capture_output=True, check=True).stdout
        return np.frombuffer(raw, "<f4").reshape(-1, 2).astype(float) * db(SONGS[job[0]])
    with ThreadPoolExecutor(9) as ex:
        SONG.append(ear.Song(list(ex.map(cut, [(k, sec) for k in SONGS for sec in AT]))))


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
