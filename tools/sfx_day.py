"""밝은 방의 효과음을 짓는다(docs/design/sfx_list.md 의 "밝은 방의 효과음" 절).

    python tools/sfx_day.py                  모두 지어 assets/bgm/day/ 의 두 묶음에 담고 scripts/DayCues.gd 를 다시 쓴다. 그 뒤에 --import 를 한 번 돌린다
    python tools/sfx_day.py --check          묶음을 다시 풀어, 예전 소리와 들리는 크기가 같은지와 찌그러지지 않는지를 잰다
    python tools/sfx_day.py --table          예전 소리와 새 소리를 한 줄씩 견준다(크기, 날카로움, 앞머리, 꼬리)
    python tools/sfx_day.py --wav <폴더>     새 소리를 낱낱의 wav 로도 남긴다

네트워크에서 받은 소리는 없다. numpy 로 짓고, 몇은 지금 게임에 있는 소리의 한 토막을 재료로 섞는다.
묶음은 둘이다. fx.mp3 는 게임이 켜진 뒤에 누구나 받고, thread.mp3 는 최종 보스전에서만 나는 소리라 그 싸움이 시작될 때 받는다(STAND).

어느 소리가 어떤 모양이어야 하는지는 docs/design/sfx_map.md 의 표가 정한다. 짓는 원칙은 여섯이다.
  1. 넓은 잡음이 확 터졌다가 바로 사라지는 모양(blast 와 fan)은 총에만 쓴다. 그 모양이 곧 총소리로 들린다
  2. 부딪히는 소리는 잡음을 붓지 않고 맞은 물건이 우는 소리(strike)로 짓는다. 붙어 있는 시간이 길수록 무른 물건이 된다
  3. 알리는 소리는 곡과 총이 비워 둔 1.5kHz 위로 배음을 내고, 저마다의 박자를 가진다
  4. 낮은 소리는 눌러서(tanh) 배음을 얹는다. 작은 스피커는 배음만 내지만 귀는 그것으로 낮은 소리를 짐작한다
  5. 자주 나는 소리는 짧게 끊고 셋에서 여섯으로 가른다. 변주끼리는 높이를 7% 안에서만 옮겨 한 물건으로 들리게 한다
  6. 모두 한 건물에 둔다. 어두운 방과 같은 콘크리트 방의 답을 짧게 줄여 옅게 깐다. 줍는 소리는 모두 솔, 도, 레만 쓴다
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

OUT = {"day_fx": ROOT / "assets" / "bgm" / "day" / "fx.mp3", "day_thread": ROOT / "assets" / "bgm" / "day" / "thread.mp3"}      # 이름은 BgmPlayer.TRACKS 의 것이다
TABLE = ROOT / "scripts" / "DayCues.gd"
LIMIT = {"day_fx": 1_000_000, "day_thread": 300_000}      # 묶음은 이 크기(바이트)를 넘지 않는다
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


def hump(t: np.ndarray, up: float, fall: float) -> np.ndarray:
    """둥글게 솟았다가 줄어드는 모양. 바람과 폭발처럼 딱 하고 시작하지 않아야 하는 소리에 쓴다."""
    return (0.5 - 0.5 * np.cos(np.pi * np.clip(t / up, 0, 1))) * np.exp(-np.maximum(t - up, 0) / fall)


def blast(t: np.ndarray, ms: float, bend: float = 1.1) -> np.ndarray:
    """총구의 압력파. ms 만에 0 을 지나 반대로 꺾인다. 딱 하고 갈라지는 소리라서 총에만 쓴다."""
    u = t * 1000 / ms
    return np.where(u < 14, (1 - u) * np.exp(-bend * u), 0.0)


def crackle(m: Made, n: int, rate: float, lo: float, hi: float) -> np.ndarray:
    """고르지 않은 잡음. 크기가 제멋대로인 낱알이 1초에 rate 개씩 쏟아진다. 부서지고 타는 소리의 결이다."""
    x = filt(m.r.poisson(rate / R, n) * m.r.standard_t(3, n), lo, hi, 2)
    return x / (np.sqrt((x**2).mean()) + 1e-12)


def fan(m: Made, n: int, rows: list, grit: float = 0.0) -> np.ndarray:
    """띠마다 저마다의 빠르기로 사라지는 넓은 잡음. 총에만 쓴다. 높은 소리가 먼저 사라져야 진짜 터진 소리로 들린다.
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
    """높이가 움직이는 바람. hz 는 순간마다의 가운데 높이이고, wide 는 띠의 너비(옥타브)다."""
    out = np.zeros(n)
    for mid in np.geomspace(45, 9800, 38):
        g = np.exp(-0.5 * (np.log2(mid / hz) / wide) ** 2)
        if g.max() > 0.002:
            out += g * m.noise(n, mid / 1.09, mid * 1.09)
    return out / np.sqrt((out**2).mean())


def reed(m: Made, n: int, hz: np.ndarray, wide: float) -> np.ndarray:
    """가늘게 우는 바람. 휘파람과 쇠 긁는 소리처럼 음에 가까운 잡음이 hz 를 따라 움직인다. wide 는 높이에 견준 띠의 너비다."""
    bw = max(wide * float(np.mean(hz)), 6.0)
    a, b = (filt(m.r.standard_normal(n), 0, bw, 2) for _ in range(2))
    phase = TAU * np.cumsum(hz) / R
    x = a * np.cos(phase) + b * np.sin(phase)
    return x / np.sqrt((x**2).mean())


def groan(m: Made, n: int, hz: np.ndarray, ratios: list, wide: float = 0.05) -> np.ndarray:
    """쇠가 찢어지고 늘어나는 소리. 정수배가 아닌 높이 여럿이 함께 미끄러지며 거칠게 운다. 배음이 고르면 전자음으로 들리므로 일부러 어긋나게 둔다."""
    out = sum(reed(m, n, hz * r, wide) / (1 + 0.45 * k) for k, r in enumerate(ratios))
    return out / np.sqrt((out**2).mean())


def thud(m: Made, n: int, hi: float, lo: float, fast: float, fall: float, puff: float = 0.45) -> np.ndarray:
    """낮은 충격. 사인만 쓰면 전자 북처럼 들리므로, 같은 높이를 따라 내려오는 바람을 puff 만큼 섞는다."""
    t = clock(n)
    wind = swoop(m, n, lo + (hi - lo) * np.exp(-fast * t), 0.38)
    return (1 - puff) * drop(n, hi, lo, fast, fall) + puff * 0.85 * wind * np.exp(-t * fall) * np.minimum(t / 0.0006, 1)


def strike(m: Made, n: int, modes: list, soft: float) -> np.ndarray:
    """때린 물건이 우는 소리. modes 는 [Hz, 1/e 로 주는 시간, 크기] 들이고, soft 는 두 물건이 붙어 있는 시간(ms)이다.
    쇠와 돌은 0.3ms 쯤 닿았다 튀어서 높은 소리까지 난다. 고무와 살은 5ms 쯤 붙어 있어서 높은 소리가 아예 나지 않는다.
    잡음을 붓지 않고도 무엇에 부딪혔는지가 들리는 까닭이 이것이다."""
    t = clock(n)
    out = np.zeros(n)
    for hz, fall, amp in modes:
        out += amp * np.sin(TAU * hz * (1 + m.r.uniform(-0.010, 0.010)) * t) * np.exp(-t / fall)
    touch = np.hanning(max(int(soft / 1000 * R), 2) + 2)[1:-1]
    return np.convolve(out, touch / touch.sum())[:n]


def mass(m: Made, n: int, thing: int, lo: float, hi: float, count: int, fall: float, soft: float, tilt: float = 0.5, damp: float = 0.8, u: float = 1.0) -> np.ndarray:
    """속이 찬 물건이 한 번 맞은 소리. 사인 몇 개만 울리면 실로폰처럼 들리므로, lo 와 hi 사이에 높이를 빽빽하게 흩어 놓는다.
    높이는 thing(물건)이 정하고 세기는 m(때린 자리)이 정한다. fall 은 lo 가 1/e 로 주는 시간이고 높을수록 빨리 사라진다."""
    body_ = np.random.default_rng(thing)
    rows = []
    for k in range(count):
        hz = lo * (hi / lo) ** ((k + body_.uniform(0.1, 0.9)) / count)
        rows.append([hz * u, fall * (lo / hz) ** damp * body_.uniform(0.75, 1.25), m.r.uniform(0.45, 1.0) * body_.choice([-1.0, 1.0]) * (lo / hz) ** tilt])
    x = strike(m, n, rows, soft)
    return x / (np.abs(x).max() + 1e-9)


def scale(modes: list, u: float, slow: float = 1.0) -> list:
    """같은 물건을 조금 크거나 작게. 높이는 u 배, 우는 시간은 slow 배가 된다."""
    return [[hz * u, fall * slow, g] for hz, fall, g in modes]


def swarm(m: Made, n: int, count: int, start: float, spread: float, lo: float, hi: float, fall: float = 0.0030) -> np.ndarray:
    """흩어지는 알갱이. 하나하나가 작게 때린 소리라서 잡음이 아니라 낱알로 들린다. start 초부터 쏟아지고 spread 초마다 성겨진다.
    떨어지는 박자는 정해 두고 조금씩만 흔든다. 박자까지 제멋대로이면 변주마다 다른 물건이 부서진 것처럼 들린다."""
    out = np.zeros(n)
    k = int(0.050 * R)
    for a in range(count):
        when = start - spread * np.log(1 - (a + 0.5) / (count + 0.3)) * m.r.uniform(0.86, 1.14)
        hz = np.exp(m.r.uniform(np.log(lo), np.log(hi)))
        ring = fall * np.sqrt(lo * hi) / hz
        g = m.r.uniform(0.35, 1.0) * np.exp(-(when - start) / (spread * 2.4))
        if when < n / R:
            out += at_(g * strike(m, k, [[hz, ring, 1.0], [hz * m.r.uniform(1.45, 1.9), ring * 0.6, 0.55]], 0.25), when, n)
    return out


def pluck(n: int, hz: np.ndarray, fall: float, count: int = 7, hi: float = 5200) -> np.ndarray:
    """팽팽한 줄을 튕긴 음. 높은 배음일수록 먼저 사라진다. 배음이 끝까지 남으면 전자음으로 들린다."""
    t = clock(n)
    phase = TAU * np.cumsum(hz) / R
    out = np.zeros(n)
    for h in range(1, count + 1):
        out += np.sin(phase * h * (1 + 0.0006 * h * h) + 0.9 * h) * h**-0.75 / np.sqrt(1 + (h * hz / hi) ** 6) * np.exp(-t * h**0.75 / fall)
    return out * np.minimum(t / 0.0018, 1)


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


def flicker(m: Made, n: int, lo: float, hi: float, deep: float) -> np.ndarray:
    """1초에 lo 번에서 hi 번 사이로 고르지 않게 들썩이는 크기. 불덩이가 뒤엉키고 옷자락이 펄럭이는 모양이다."""
    x = filt(m.r.standard_normal(n), lo, hi, 2)
    return np.clip(1 + deep * x / (2.0 * np.sqrt((x**2).mean())), 0.04, None)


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


def here_(x: np.ndarray, gain: float, n: int, which: int) -> np.ndarray:
    """두 줄짜리 소리를 방에 놓는다."""
    return x + conv(filt(x.mean(1), 170, 6500, 1), DRY[which % len(DRY)], n) * gain


def aside(x: np.ndarray, side: float) -> np.ndarray:
    """한 줄짜리 소리를 왼쪽(0)과 오른쪽(1) 사이에 놓는다."""
    return np.stack([x * (1 - side), x * side], 1) * 1.5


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


def air(n: int, hz: float, up: float, fall: float, seed: int, loose: float = 1.0) -> np.ndarray:
    """음을 길게 받쳐 주는 부드러운 소리. 살짝 어긋난 셋이 겹친다. loose 가 작을수록 천천히 일렁인다. 두 줄이다."""
    t = clock(n)
    m = Made(seed)
    out = np.zeros((n, 2))
    for c in (0, 1):
        for cents in (-6.0, 0.0, 6.5):
            f = hz * 2 ** (loose * (cents + (2.0 if c else -2.0)) / 1200)
            for h, g in ((1, 1.0), (2, 0.42), (3, 0.16), (4, 0.06)):
                out[:, c] += g * np.sin(TAU * f * h * t + m.r.uniform(0, TAU))
    return out * gate(t, up, fall)[:, None] / 3


def voice(hz: np.ndarray, count: int, lo: float, hi: float) -> np.ndarray:
    """높이가 움직이는 거친 음. 배음 count 개를 lo 와 hi 사이의 것만 남겨 겹친다. 모터와 경고음의 재료다."""
    phase = TAU * np.cumsum(hz) / R
    out = np.zeros(len(hz))
    for h in range(1, count + 1):
        f = h * hz
        out += np.sin(phase * h + 0.7 * h * h) / h**0.7 / np.sqrt(1 + (f / hi) ** 6) / np.sqrt(1 + (lo / f) ** 6)
    return out


def fizz(m: Made, n: int, rate: float, lo: float, hi: float, full: np.ndarray) -> np.ndarray:
    """귀에 꽂은 기계가 지직거린다. 값이 1초에 rate 번 바뀌는 거친 잡음이 토막토막 끊긴다. full 은 순간마다 소리가 나는 몫이다."""
    k = np.arange(n) // int(R / rate)
    on = m.r.uniform(0, 1, k.max() + 1)[k] < full
    step_ = np.repeat(m.r.uniform(-1, 1, n // 6 + 1), 6)[:n]
    x = filt(step_ * np.convolve(on * 1.0, np.hanning(66) / np.hanning(66).sum(), "same"), lo, hi, 2)
    return x / (np.abs(x).max() + 1e-9)


def arcs(m: Made, n: int, rate: float, lo: float, hi: float, miss: float) -> np.ndarray:
    """전기가 튀는 소리. 1초에 rate 번 짧은 불꽃이 인다. 크기가 제멋대로이고 miss 만큼은 빠져야 전기로 들린다."""
    out = np.zeros(n)
    k = int(0.007 * R)
    for j in range(int(n / R * rate)):
        spark = m.noise(k, lo, hi) * np.exp(-clock(k) / 0.0012) * m.r.uniform(0.35, 1.0) * (m.r.uniform() > miss)
        out += at_(spark, max((j + m.r.uniform(-0.05, 0.05)) / rate, 0.0), n)
    return out / (np.abs(out).max() + 1e-9)


def bubble(m: Made, n: int, hz: float, up: float, fall: float) -> np.ndarray:
    """물속의 거품 하나. 떠오르며 작아지므로 높이가 올라간다."""
    t = clock(n)
    return np.sin(TAU * np.cumsum(hz * (1 + up * t / fall)) / R) * np.exp(-t / fall) * np.minimum(t / 0.003, 1)


BLADE = [[1370, 0.095, 0.6], [1383, 0.090, 0.5], [1810, 0.060, 0.4], [2210, 0.085, 1.0], [2236, 0.080, 0.7], [3270, 0.055, 0.8], [3850, 0.036, 0.35], [4480, 0.032, 0.4]]      # 가늘고 긴 쇠가시
SOL3, DO4, RE4, SOL4, DO5, RE5, SOL5, DO6, RE6 = 196.00, 261.63, 293.66, 392.00, 523.25, 587.33, 783.99, 1046.50, 1174.66      # 막마다 곡의 조가 달라도 거슬리지 않는 세 음


# ── 총. 넓은 잡음이 확 터졌다가 사라지는 모양은 이 집안에만 준다 ─────

def shot(i: int) -> np.ndarray:
    """요원의 총. 딱 하는 압력파와 짧은 몸통이 0.1초 안에 사라지고, 노리쇠가 두 번 짤깍인다. 이 게임에서 가장 날카롭게 솟는 소리다."""
    m = Made(1100 + i)
    n = int(0.42 * R)
    t = clock(n)
    u = [1.0, 0.965, 1.03, 0.985][i]
    out = 1.9 * filt(blast(t, 0.70 / u), 220, 10000, 1)
    out += fan(m, n, [[230 * u, 0.30, 0.0004, 0.028], [440 * u, 0.44, 0.0003, 0.024], [860 * u, 0.55, 0.0003, 0.020], [1750 * u, 0.58, 0.0003, 0.0150], [3400 * u, 0.44, 0.0002, 0.0095],
                      [6400 * u, 0.22, 0.0002, 0.0048]], 0.35)
    out += 0.70 * thud(m, n, 290 * u, 112 * u, 85, 40)
    hz = 340 * u + 1050 * np.exp(-t * 150)                                                   # 짧게 떨어지는 음. 이 총만의 표정이다
    out += 0.26 * np.sin(TAU * np.cumsum(hz) / R) * np.exp(-t * 62)
    out += at_(0.42 * bit("bullet_fire", 0.0, 0.046, 260, 6800, u), 0, n)
    out = push(out, 1.8)
    for sec, g, base in ((0.044 + 0.003 * i, 0.15, 1720.0), (0.079 + 0.002 * i, 0.11, 1340.0)):      # 노리쇠가 물러났다가 돌아온다
        k = int(0.05 * R)
        out += at_(metal(m, k, 21, base, 7, 0.012, 4.0, u=u) + 0.4 * m.noise(k, 1200, 4600) * np.exp(-clock(k) * 280), sec, n) * g
    return here(filt(out, 70, 11000, 2), 0.18, n, i, True)


def guard_shot(i: int) -> np.ndarray:
    """경비의 총. 요원의 총보다 한 옥타브쯤 낮고 뭉툭하며, 0.09초 뒤에 복도의 벽이 한 번 답한다. 높은 소리는 거의 없다."""
    m = Made(1290 + i)
    n = int(0.46 * R)
    t = clock(n)
    u = [1.0, 0.97, 1.03][i]
    out = 2.1 * filt(blast(t, 1.7 / u), 120, 3000, 1)
    out += fan(m, n, [[210 * u, 0.38, 0.0008, 0.026], [420 * u, 0.85, 0.0006, 0.025], [840 * u, 0.95, 0.0005, 0.021], [1650 * u, 0.55, 0.0004, 0.013]], 0.15)
    out += 0.30 * thud(m, n, 205 * u, 92 * u, 40, 34, 0.5)
    dry = push(out, 1.9)
    out = filt(dry, 110, 3000, 2) + at_(filt(dry, 190, 1500, 1), 0.094, n) * 0.52
    return here(out, 0.14, n, i + 1)


def rifle(i: int) -> np.ndarray:
    """저격수가 쏘는 소리. 총알이 소리보다 빨라서, 갈라지는 소리가 먼저 귀를 때리고 0.07초 뒤에 낮은 폭음이 닿는다. 그다음 복도를 짧게 구른다.
    이 두 박자는 다른 총에 없다. 갈라지는 소리는 결을 고르게 해서 두 변주의 첫머리가 같은 크기로 선다."""
    m = Made(1310 + i)
    n = int(0.95 * R)
    t = clock(n)
    u = [1.0, 0.96][i]
    whip = 2.2 * filt(blast(t, 0.42), 500, 12000, 1)
    whip += fan(m, n, [[900 * u, 0.40, 0.0003, 0.012], [1800 * u, 0.62, 0.0002, 0.011], [3600 * u, 0.62, 0.0002, 0.008], [7000 * u, 0.36, 0.0002, 0.0045]], 0.10)
    whip = push(whip, 1.8)
    gun = 1.2 * thud(m, n, 190 * u, 58 * u, 24, 12.0, 0.45) + fan(m, n, [[130 * u, 0.70, 0.0020, 0.085], [260 * u, 0.80, 0.0016, 0.068], [520 * u, 0.62, 0.0012, 0.046], [1040 * u, 0.32, 0.0008, 0.026]], 0.35)
    gun = push(gun, 2.1)
    roll = swoop(m, n, 210 + 380 * np.exp(-t / 0.18), 0.7) * hump(t, 0.07, 0.17) * flicker(m, n, 4, 13, 0.4)
    out = 1.85 * whip + at_(0.80 * gun + 0.24 * roll, 0.068 + 0.003 * i, n)
    out = here(filt(out, 46, 12000, 2), 0.22, n, i, True, 140.0)
    for sec, g, side, hi in ((0.205, 0.17, 0.74, 1800), (0.330, 0.09, 0.28, 1200)):
        out += aside(at_(filt(whip + 0.7 * gun, 180, hi, 1), sec + 0.004 * i, n) * g, side)
    return out


# ── 총알이 닿은 것. 잡음을 붓지 않고, 맞은 물건이 저마다의 높이로 운다 ──

def wall(i: int) -> np.ndarray:
    """총알이 벽에 맞는 소리. 단단한 돌이 딱 튀고, 0.05초 뒤에 부스러기 하나가 뒤따른다. 총보다 한 옥타브 가까이 높고 마르다.
    맞히지 못한 총알이 내는 소리이고 셋 가운데 하나는 이것이라서 가장 짧고 작아야 한다."""
    m = Made(1220 + i)
    n = int(0.24 * R)
    u = [1.0, 0.95, 1.06, 0.98][i]
    out = 0.95 * mass(m, n, 51, 1150, 4300, 16, 0.0100, 0.30, 0.10, 0.75, u)
    out += 0.24 * mass(m, n, 52, 420, 1000, 6, 0.0100, 0.60, 0.3, 0.7, u)
    out += 0.34 * swarm(m, n, 5, 0.018, 0.018, 2200, 4600, 0.0030)
    out += at_(0.34 * mass(m, n, 51, 1500, 4300, 8, 0.0060, 0.35, 0.1, 0.7, u * 1.12), 0.052 + 0.003 * i, n)
    return here(filt(out, 420, 7000, 2), 0.06, n, i)


def hit(i: int) -> np.ndarray:
    """총알이 몸에 맞는 소리. 두꺼운 옷과 살이 퍽 하고 받는다. 3ms 쯤 붙었다 떨어지는 무른 것이라 높은 소리가 없다.
    작은 스피커에서도 벽에 맞는 소리보다 또렷하게 들리도록 속이 빈 쪽으로 떨어지는 음을 470Hz 에서 시작한다."""
    m = Made(1210 + i)
    n = int(0.24 * R)
    t = clock(n)
    u = [1.0, 0.95, 1.05, 0.98][i]
    out = 1.0 * mass(m, n, 53, 170, 1250, 18, 0.024, 3.0, 0.15, 0.6, u) + 0.55 * drop(n, 470 * u, 165 * u, 55, 34) * np.minimum(t / 0.0025, 1)
    out += 0.16 * m.noise(n, 420 * u, 1300 * u) * hump(t, 0.006, 0.012)
    return here(filt(np.tanh(out * 1.2), 110, 1900, 2), 0.05, n, i)


def plate(i: int) -> np.ndarray:
    """맞았지만 아직 서 있다. 가슴의 얇은 방탄판이 팅 하고 짧게 운다. 몸에 맞는 둔한 소리와 겹쳐도 따로 들리게 높은 데서만 운다."""
    m = Made(1240 + i)
    n = int(0.22 * R)
    u = [1.0, 1.04, 0.97][i]
    pane = [[1180, 0.024, 0.55], [1660, 0.032, 1.0], [1681, 0.030, 0.6], [2070, 0.024, 0.35], [2490, 0.023, 0.70], [2518, 0.022, 0.4], [2930, 0.016, 0.25], [3420, 0.012, 0.30], [4700, 0.007, 0.10]]
    out = strike(m, n, scale(pane, u), 0.45) + at_(0.30 * strike(m, n, scale(pane, u * 1.012, 0.7), 0.5), 0.021 + 0.002 * i, n)
    out += 0.40 * mass(m, n, 54, 800, 3000, 12, 0.009, 0.5, 0.2, 0.6, u)
    return here(filt(out, 600, 6500, 2), 0.07, n, i + 1)


def shield(i: int) -> np.ndarray:
    """방패가 받아 낸 소리. 두꺼운 강철판이 깡 하고 0.2초를 운다. 이 소리가 나면 정면으로는 뚫리지 않는다. 연달아 쏘는 총알마다 나므로 더 길게 울리지 않는다."""
    m = Made(1230 + i)
    n = int(0.42 * R)
    u = [1.0, 0.97, 1.035][i]
    slab = [[392, 0.085, 0.55], [397, 0.080, 0.4], [655, 0.088, 1.0], [662, 0.084, 0.7], [1010, 0.072, 1.0], [1019, 0.068, 0.6], [1480, 0.056, 0.85], [2060, 0.042, 0.65], [2790, 0.030, 0.40], [3700, 0.020, 0.2]]
    out = strike(m, n, scale(slab, u), 0.6)
    return here(filt(np.tanh(out / np.abs(out).max() * 1.2), 200, 7500, 2), 0.10, n, i)


# ── 쓰러지고 부서지는 것. 음이 뚝 떨어진다 ─────────────────────────

def kill(i: int) -> np.ndarray:
    """마지막 한 발. 방탄판이 콰직 깨지고, 속이 빈 큰 북이 꺼지듯 낮은 울림이 두 옥타브를 0.15초에 뚝 떨어진다.
    이렇게 떨어지는 소리는 전장에서 이것뿐이라 보지 않아도 쓰러뜨린 줄 안다. 북의 높이들은 정수배가 아니어서 전자음으로 들리지 않는다."""
    m = Made(1250 + i)
    n = int(0.50 * R)
    t = clock(n)
    u = [1.0, 0.96, 1.04][i]
    out = np.zeros(n)
    for sec, g, v in ((0.0, 0.46, 1.0), (0.021, 0.36, 1.22), (0.041, 0.26, 1.45)):               # 판이 세 번에 나뉘어 갈라진다
        out += at_(g * mass(m, int(0.12 * R), 55, 1100, 3800, 14, 0.010, 0.4, 0.1, 0.7, u * v), sec, n)
    hz = u * (118 + 520 * np.exp(-t / 0.085))
    skin = np.zeros(n)
    for k, (r, g, fall) in enumerate(((1.0, 1.0, 0.090), (1.594, 0.62, 0.066), (2.136, 0.40, 0.052), (2.653, 0.26, 0.042), (3.156, 0.16, 0.034))):
        skin += g * np.sin(TAU * np.cumsum(hz * r) / R + 1.3 * k) * np.exp(-t / fall)
    out += at_(0.68 * skin * np.minimum(t / 0.006, 1), 0.004, n)
    out += 0.24 * swarm(m, n, 4, 0.085, 0.045, 1500, 3800, 0.0060)
    return here(filt(np.tanh(out * 1.1), 70, 6500, 2), 0.09, n, i)


def body(i: int) -> np.ndarray:
    """쓰러진 몸이 바닥에 닿는 소리. 엉덩이와 어깨가 차례로 털썩 내려앉고, 놓친 총이 옆에서 달그락거린다. 옷이 먼저 닿아서 딱 하는 데가 없다."""
    m = Made(1260 + i)
    n = int(0.66 * R)
    t = clock(n)
    u = [1.0, 0.96, 1.04][i]
    out = np.zeros(n)
    for sec, g, v in ((0.0, 1.0, 1.0), (0.095 + 0.006 * i, 0.80, 1.14)):
        out += at_(g * mass(m, n, 56, 72, 430, 13, 0.052, 13.0, 0.35, 0.6, u * v), sec, n)
    out += 0.045 * m.noise(n, 400, 1100) * hump(t, 0.050, 0.060)
    for sec, g in ((0.215 + 0.006 * i, 0.46), (0.292 + 0.008 * i, 0.30), (0.340 + 0.009 * i, 0.18)):        # 총이 튄다
        out += at_(g * strike(m, n, scale([[710, 0.026, 0.7], [960, 0.022, 0.5], [1130, 0.024, 1.0], [1720, 0.016, 0.7], [2130, 0.012, 0.4], [2600, 0.010, 0.4]], u), 0.6), sec, n)
    return here(filt(out, 55, 5500, 2), 0.14, n, i)


def husk(i: int) -> np.ndarray:
    """부서진 드론의 껍데기가 떨어지는 소리. 속이 빈 얇은 쇠통이 덜그럭 튀고, 튈 때마다 사이가 짧아지며 잦아든다."""
    m = Made(1670 + i)
    n = int(0.90 * R)
    u = [1.0, 0.95][i]
    out = np.zeros(n)
    when, gap = 0.0, 0.170
    for a in range(7):
        g = 0.72**a
        out += at_(g * (metal(m, int(0.30 * R), 151, 410.0, 12, 0.055, 7.0, 0.35, 0.7, u * m.r.uniform(0.97, 1.03)) * 1.1 + 0.45 * mass(m, int(0.30 * R), 57, 240, 1500, 12, 0.014, 0.9, 0.3, 0.6, u)), when, n)
        when += gap
        gap *= 0.70
    return here(filt(out, 170, 5500, 2), 0.18, n, i)


# ── 폭발. 딱 하지 않고 부풀어 올라 오래 구른다 ─────────────────────

def boom(i: int, size: float = 1.0, seed: int = 1270) -> np.ndarray:
    """폭발. 공기를 밀어내며 0.03초 동안 부풀고, 낮은 불덩이가 뒤엉키며 구르고, 덩어리가 뒤늦게 떨어진다.
    갈라지는 앞머리를 없앴다. 그것이 있으면 아무리 커도 큰 총소리로 들린다. 낮은 층을 눌러 200~500Hz 에 배음을 얹어서 폰에서도 무겁다."""
    m = Made(seed + i)
    n = int(1.45 * size * R)
    t = clock(n)
    u = [1.0, 0.95, 1.04][i] / size**0.25
    churn = flicker(m, n, 3.5, 12, 0.9)
    low = 1.0 * drop(n, 150 * u, 40 * u, 7, 3.6 / size) + 0.70 * drop(n, 262 * u, 84 * u, 8, 5.6 / size)
    low = low * np.minimum(t / 0.008, 1) * (1 + 0.35 * (churn - 1))
    swell = swoop(m, n, 110 * u + 390 * u * np.exp(-t / (0.15 * size)), 0.75) * hump(t, 0.028, 0.22 * size) * churn
    fire = swoop(m, n, 300 * u + 900 * u * np.exp(-t / (0.11 * size)), 0.55) * hump(t, 0.032, 0.12 * size) * flicker(m, n, 7, 22, 1.0)
    out = push(1.15 * low + 1.0 * swell, 2.3) + 0.27 * fire
    lumps = int(9 * size)
    for a in range(lumps):                                                                     # 덩어리가 뒤늦게 바닥에 떨어진다. 자리를 고르게 나눠서 변주끼리 길이가 같다
        hz, when = m.r.uniform(210, 560), 0.20 * size + 0.62 * size * ((a + m.r.uniform(0.2, 0.8)) / lumps) ** 1.2
        lump = strike(m, int(0.12 * R), [[hz, 0.020, 1.0], [hz * 1.62, 0.014, 0.8], [hz * 2.6, 0.008, 0.4]], 1.6)
        out += at_(lump * m.r.uniform(0.6, 1.0) * 0.15 * np.exp(-(when - 0.20) * 2.2), when, n)
    return here(filt(out, 36, 4200, 1), 0.22, n, i, True, 90.0)


def burst(i: int) -> np.ndarray:
    """자폭병이 터지는 소리. 땅이 꺼지듯 낮은 음이 두 번 가라앉고, 몸에 두른 쇳조각이 사방으로 튀어 땡그랑거리며 잦아든다.
    넓은 잡음을 거의 쓰지 않는다. 잡음으로 지은 것은 아무리 크고 길어도 총소리로 들렸다."""
    m = Made(1285 + i)
    n = int(1.30 * R)
    u = [1.0, 0.95][i]
    out = np.zeros(n)
    for sec, g, v in ((0.0, 1.0, 1.0), (0.135, 0.60, 0.80)):
        k = n - int(sec * R)
        t = clock(k)
        ph = TAU * np.cumsum(u * v * (48 + 200 * np.exp(-t / 0.110))) / R
        drum = sum(a * np.sin(b * ph + 0.7 * b) * np.exp(-t * b**0.55 / 0.25) for b, a in ((1, 1.0), (2, 0.80), (3, 0.62), (4, 0.42), (6, 0.22), (8, 0.10))) * np.minimum(t / 0.014, 1)
        roll = swoop(m, k, 85 + 300 * np.exp(-t / 0.14), 0.8) * hump(t, 0.034, 0.24) * flicker(m, k, 4, 13, 0.9)
        out += at_(g * (1.30 * drum + 0.47 * roll), sec, n)
    out = here(filt(push(out, 1.7), 40, 2300, 1), 0.20, n, i, True, 90.0)
    when = 0.080
    for a, side in enumerate((0.25, 0.75, 0.4, 0.85, 0.15, 0.6, 0.3, 0.7, 0.5, 0.2)):
        hz = 2000 * 2 ** (0.90 * ((a * 0.618 + 0.3 * i) % 1.0))                                  # 조각마다 크기가 다르다
        chip = strike(m, int(0.14 * R), [[hz, 0.022, 1.0], [hz * 1.013, 0.020, 0.6], [hz * 1.58, 0.015, 0.8], [hz * 2.43, 0.009, 0.4]], 0.45)
        out += aside(at_(chip, when, n), side) * 0.60 * 0.86**a
        when += 0.040 + 0.011 * a + m.r.uniform(-0.006, 0.006)                                  # 튀는 사이가 점점 벌어진다
    return out


# ── 몸의 움직임. 고무 밑창과 천과 바람 ─────────────────────────────

def step(i: int) -> np.ndarray:
    """요원이 뛰는 발소리. 고무 밑창이 바닥을 톡 딛고 앞코가 살짝 쓸린다. 여섯의 크기는 같고 높이와 앞뒤 박자만 다르다."""
    m = Made(1160 + i)
    n = int(0.22 * R)
    t = clock(n)
    u = [1.0, 0.95, 1.05, 0.97, 1.07, 0.93][i]
    out = mass(m, n, 58, 170, 1000, 15, 0.0140, 3.2, 0.25, 0.6, u)
    out += at_(0.42 * mass(m, n, 59, 300, 1200, 10, 0.0090, 2.8, 0.2, 0.6, u), 0.036 + 0.003 * (i % 3), n)
    out += at_(0.060 * m.noise(n, 800, 2300) * hump(t, 0.014, 0.015), 0.022, n)
    return here(filt(out, 110, 2800, 2), 0.10, n, i)


def jump(i: int) -> np.ndarray:
    """바닥을 차고 뛰는 소리. 고무 밑창이 톡 밀고 떨어지며 음이 한 옥타브 넘게 올라가고, 옷자락이 짧게 스친다.
    한 판에 수백 번 나므로 걸음과 착지의 집안에 둔다. 바람 소리로 채우면 대시와 섞이고 귀가 피곤하다."""
    m = Made(1170 + i)
    n = int(0.22 * R)
    t = clock(n)
    u = [1.0, 0.95, 1.05][i]
    sole = mass(m, n, 58, 230, 1000, 13, 0.0110, 2.6, 0.22, 0.6, u)
    hz = u * 250 * 2 ** (1.25 * np.clip(t / 0.060, 0, 1) ** 0.8)
    lift = (np.sin(TAU * np.cumsum(hz) / R) + 0.45 * np.sin(TAU * np.cumsum(hz * 2.01) / R + 0.5) + 0.8 * reed(m, n, hz, 0.12)) * np.minimum(t / 0.004, 1) * np.exp(-t / 0.026)
    cloth = swoop(m, n, 820 * u * 2 ** (1.1 * np.clip(t / 0.10, 0, 1)), 0.34) * hump(later(t, 0.014), 0.034, 0.030)
    return here(filt(0.75 * sole + 0.42 * lift + 0.34 * cloth, 130, 5000, 2), 0.06, n, i)


def hop(i: int) -> np.ndarray:
    """공중에서 한 번 더 뛰는 소리. 디딜 바닥이 없으니 옷자락만 획 채인다. 뛰는 소리보다 한 옥타브 높고 좁다."""
    m = Made(1175 + i)
    n = int(0.22 * R)
    t = clock(n)
    u = [1.0, 1.05][i]
    out = swoop(m, n, 1150 * u * 2 ** (1.25 * np.clip(t / 0.095, 0, 1)), 0.17) * hump(t, 0.032, 0.030)
    out += 0.30 * reed(m, n, 500 * u * 2 ** np.clip(t / 0.070, 0, 1), 0.10) * np.minimum(t / 0.005, 1) * np.exp(-t / 0.030)
    return here(filt(out, 300, 7000, 2), 0.07, n, i)


def land(i: int) -> np.ndarray:
    """내려앉는 소리. 두 발이 무릎을 굽히며 툭툭 닿고, 멜빵의 고리가 달그락거린다."""
    m = Made(1180 + i)
    n = int(0.30 * R)
    t = clock(n)
    u = [1.0, 0.97, 1.03][i]
    out = mass(m, n, 60, 96, 700, 15, 0.026, 5.0, 0.32, 0.6, u) + at_(0.72 * mass(m, n, 60, 96, 700, 15, 0.022, 4.5, 0.32, 0.6, u * 1.10), 0.042, n)
    out += at_(0.040 * swoop(m, n, 1000 - 450 * np.clip(t / 0.12, 0, 1), 0.6) * hump(t, 0.030, 0.040), 0.024, n)
    for a, g in enumerate((0.11, 0.07)):
        out += at_(g * strike(m, int(0.08 * R), [[2150 * u, 0.011, 1.0], [2700 * u, 0.009, 0.5], [3260 * u, 0.007, 0.7]], 0.4), 0.072 + 0.030 * a + m.r.uniform(0, 0.004), n)
    return here(filt(out, 80, 6000, 2), 0.08, n, i)


def dash(i: int) -> np.ndarray:
    """대시. 바람이 슈욱 차올랐다가 뒤로 빠진다. 0.05초에 가장 크고, 옷자락이 펄럭인다. 발을 차는 소리를 빼서 총과 섞이지 않는다.
    셋은 가장 큰 때와 펄럭이는 빠르기까지 다르다. 두 귀는 거의 같은 바람을 듣는다. 서로 다른 바람을 들려주면 몸이 아니라 방 전체가 움직이는 것처럼 어지럽다."""
    m = Made(1190 + i)
    n = int(0.42 * R)
    t = clock(n)
    u = [1.0, 0.92, 1.07][i]
    peak = [0.050, 0.058, 0.044][i]
    path = u * (560 + 1750 * np.exp(-0.5 * ((t - peak) / 0.040) ** 2))
    wind = swoop(m, n, path, 0.36)
    out = np.stack([0.95 * wind + 0.32 * swoop(Made(1195 + i + 7 * c), n, path * (1.0 + 0.07 * c), 0.36) for c in (0, 1)], 1)
    out *= (hump(t, peak, 0.064) * (1 + 0.30 * np.sin(TAU * [27, 23, 31][i] * t + i)))[:, None]
    return filt(here_(out, 0.08, n, i), 110, 8500, 2)


def dodge(_: int) -> np.ndarray:
    """대시로 공격을 흘려보냈다. 무언가가 귓가를 왼쪽에서 오른쪽으로 스쳐 지나가며 낮아지고, 맑은 음 하나가 남는다. 잘했다는 뜻이다."""
    n = int(0.62 * R)
    t = clock(n)
    path = 620 + 2300 / (1 + np.exp((t - 0.085) / 0.022))
    by = swoop(Made(1198), n, path, 0.26) * hump(t, 0.070, 0.045)
    side = np.clip(0.15 + 0.70 * (t - 0.03) / 0.13, 0.15, 0.85)
    out = np.stack([by * np.sqrt(1 - side), by * np.sqrt(side)], 1) * 1.2
    out += at_(0.26 * glass(n, RE6, 0.13) + 0.20 * wood(n, RE5, 0.12, 0.4), 0.085, n)[:, None]
    return here_(out, 0.18, n, 0)


# ── 던지고 떨어뜨리는 것. 손이나 기계가 먼저 딸깍하고, 그다음에 물건이 날아간다 ──

def later(t: np.ndarray, sec: float) -> np.ndarray:
    """sec 초 뒤에야 흐르기 시작하는 시계"""
    return np.maximum(t - sec, 0)


def toss(i: int) -> np.ndarray:
    """요원이 폭발물을 던지는 소리. 쇠고리가 팅 하고 빠진 다음에 팔이 휘둘러지고, 폭발물이 빙글빙글 돌며 멀어진다. 던지는 것은 예고이므로 뒤따르는 폭발보다 작고 가볍다."""
    m = Made(1200 + i)
    n = int(0.44 * R)
    t = clock(n)
    u = [1.0, 0.95][i]
    pin = [[1890, 0.024, 0.6], [2380, 0.028, 1.0], [2403, 0.026, 0.6], [3710, 0.016, 0.5], [5200, 0.008, 0.15]]
    out = 0.70 * strike(m, n, scale(pin, u), 0.45) + at_(0.30 * strike(m, n, scale(pin, u * 1.09, 0.7), 0.45), 0.034, n)
    arm = 280 * u * 2 ** (1.25 * np.sin(np.pi * np.clip((t - 0.02) / 0.18, 0, 1)))
    out += 0.50 * swoop(m, n, arm, 0.34) * hump(later(t, 0.020), 0.070, 0.045)
    spin = 0.5 + 0.5 * np.cos(TAU * 17 * later(t, 0.120))
    hz = 620 * u * np.exp(-0.9 * t)
    out += (0.34 * swoop(m, n, hz, 0.16) + 0.10 * np.sin(TAU * np.cumsum(hz) / R)) * hump(later(t, 0.110), 0.030, 0.085) * spin**1.5
    return here(filt(out, 150, 6000, 2), 0.10, n, i)


def lob(i: int) -> np.ndarray:
    """경비가 수류탄을 던지는 소리. 두꺼운 소매가 훅 휘둘러지고, 속이 빈 쇠뭉치가 훙, 훙, 훙 돌며 날아온다. 빈 구멍을 바람이 스치므로 도는 때마다 낮은 휘파람이 난다."""
    m = Made(1440 + i)
    n = int(0.70 * R)
    t = clock(n)
    u = [1.0, 0.95][i]
    arm = 190 * u * 2 ** (1.15 * np.sin(np.pi * np.clip(t / 0.20, 0, 1)))
    out = 0.90 * swoop(m, n, arm, 0.38) * hump(t, 0.075, 0.040)
    turn = np.cumsum(8.5 + 5 * np.clip(t / 0.5, 0, 1)) / R + 0.15
    near = 0.5 + 0.5 * np.cos(TAU * turn)
    hz = 520 * u * (1 + 0.10 * np.sin(TAU * turn))
    hoot = np.sin(TAU * np.cumsum(hz) / R) + 0.30 * np.sin(TAU * np.cumsum(hz * 2.0) / R + 0.4) + 0.55 * reed(m, n, hz, 0.07)
    out += 0.75 * hoot * near**2.2 * hump(later(t, 0.110), 0.060, 0.210)
    return here(filt(out, 100, 3200, 2), 0.16, n, i)


def pop(i: int) -> np.ndarray:
    """보스의 포구가 포탄을 밀어내는 소리. 속이 빈 통이 퐁 하고 짧게 운다. 마개가 빠지듯 높이가 뛰어오르고, 포탄이 가는 휘파람을 불며 떠오른다."""
    m = Made(1450 + i)
    n = int(0.55 * R)
    t = clock(n)
    u = [1.0, 0.95][i]
    hz = u * (170 + 290 * (1 - np.exp(-t / 0.030)))
    ph = TAU * np.cumsum(hz) / R
    tube = sum(g * np.sin(k * ph + 0.6 * k) * np.exp(-t * k**0.5 / 0.046) for k, g in ((1, 1.0), (3, 0.62), (5, 0.42), (7, 0.26), (9, 0.14))) * np.minimum(t / 0.008, 1)       # 한쪽이 막힌 통은 홀수 배음만 운다
    tube += 0.18 * reed(m, n, hz * 4, 0.35) * hump(t, 0.012, 0.026)
    fly = 700 * u * 2 ** (1.3 * np.clip(t / 0.40, 0, 1))
    out = 1.0 * tube + (0.20 * np.sin(TAU * np.cumsum(fly) / R) + 0.20 * reed(m, n, fly, 0.07)) * hump(later(t, 0.040), 0.090, 0.120)
    return here(filt(out, 120, 4600, 2), 0.14, n, i)


def release(i: int) -> np.ndarray:
    """드론이 폭탄을 놓는 소리. 걸쇠가 찰칵 열리고 폭탄이 휘파람을 불며 떨어진다. 내려가는 휘파람이 떨어진다는 뜻이다."""
    m = Made(1460 + i)
    n = int(0.66 * R)
    t = clock(n)
    u = [1.0, 0.95][i]
    latch = [[980, 0.011, 1.0], [1530, 0.009, 0.9], [1890, 0.007, 0.5], [2420, 0.006, 0.6], [3350, 0.004, 0.4]]
    out = 1.0 * strike(m, n, scale(latch, u), 0.5) + at_(0.70 * strike(m, n, scale(latch, u * 0.86), 0.5), 0.042, n)
    fall = u * 1850 * 2 ** (-1.35 * np.clip((t - 0.05) / 0.45, 0, 1) ** 1.2) * (1 + 0.008 * np.sin(TAU * 13 * t))
    ph = TAU * np.cumsum(fall) / R
    out += (0.50 * np.sin(ph) + 0.20 * np.sin(2 * ph + 1) + 0.08 * np.sin(3 * ph + 2) + 0.22 * reed(m, n, fall, 0.10)) * hump(later(t, 0.050), 0.060, 0.170)
    return here(filt(out, 300, 6000, 2), 0.18, n, i)


# ── 다침. 둔하게 박히고, 귀에 꽂은 기계가 두 음을 떨어뜨린다 ────────

def hurt(i: int) -> np.ndarray:
    """요원이 다쳤다. 몸에 둔하게 박히는 소리 위로, 귀에 꽂은 기계의 거친 경고음이 두 번 내려온다.
    이 두 음은 다른 데서 쓰지 않는다. 총소리 한복판에서도 맞은 줄 알게 하는 것은 크기가 아니라 이 가락이다."""
    m = Made(1140 + i)
    n = int(0.62 * R)
    t = clock(n)
    u = [1.0, 0.98, 1.02][i]
    out = 1.20 * mass(m, n, 61, 74, 420, 14, 0.050, 7.0, 0.40, 0.6, u) + 0.40 * drop(n, 190, 64, 30, 14) * np.minimum(t / 0.004, 1)
    for sec, hz, g in ((0.010, 740.0, 1.0), (0.134, 523.0, 1.0)):
        k = int(0.26 * R)
        tt = clock(k)
        tone = pluck(k, u * hz * (1 - 0.30 * tt), 0.130, 6, 4200) + 0.65 * pluck(k, u * hz * 1.0595 * (1 - 0.30 * tt), 0.115, 6, 4200)      # 반음 옆을 겹쳐 거칠다
        out += at_(0.46 * g * tone * (0.80 + 0.20 * np.sin(TAU * 47 * tt)), sec, n)
    out += at_(0.09 * fizz(Made(1140), n, 60, 700, 3600, 0.62 - 1.2 * t) * np.exp(-t * 7), 0.060, n)
    return here(filt(np.tanh(out * 0.9), 52, 6000, 2), 0.12, n, i)


def down(_: int) -> np.ndarray:
    """요원이 쓰러졌다. 귀에 꽂은 기계의 경고음이 1초에 걸쳐 끝까지 가라앉으며 더듬더듬 꺼지고, 그 밑에서 무릎이 바닥에 닿는다."""
    m = Made(1150)
    n = int(1.65 * R)
    t = clock(n)
    out = 0.70 * mass(m, n, 62, 62, 330, 13, 0.090, 9.0, 0.40, 0.6)
    hz = 66 + 640 * np.exp(-t / 0.42)
    dim = 420 + 3400 * np.exp(-t / 0.36)                                                      # 뒤로 갈수록 귀가 먹먹해진다
    tone = voice(hz, 12, 120, dim) + 0.55 * voice(hz * 1.0595, 12, 120, dim)
    beat = np.arange(n) // int(0.055 * R)
    full = m.r.uniform(0, 1, beat.max() + 1)[beat] < 1.12 - 0.60 * t                         # 뒤로 갈수록 자주 끊긴다
    full |= t < 0.22
    out += 0.62 * tone * np.convolve(full * 1.0, np.hanning(260) / np.hanning(260).sum(), "same") * np.exp(-t * 1.6) * np.minimum(t / 0.004, 1)
    out += at_(0.42 * mass(m, n, 62, 70, 380, 13, 0.070, 9.0, 0.40, 0.6), 0.31, n)
    return here(filt(np.tanh(out * 0.8), 40, 6000, 2), 0.10, n, 1)


# ── 줍기와 보상. 나무 건반의 맑은 음이 올라간다 ─────────────────────

def orb(i: int) -> np.ndarray:
    """경험치를 줍는 소리. 나무 건반을 솜채로 살짝 친 음이다. 잇달아 주우면 솔, 도, 레, 솔로 올라간다(DaySound).
    작은 소리가 싸우는 중에 들리려면 힘이 한 음에 모여 있어야 한다. 배음으로 흩어 놓으면 띠마다 곡에 덮인다. 그래서 배음은 거의 빼고, 채가 닿는 톡 소리로 나무인 줄 알게 한다."""
    m = Made(1330 + i)
    n = int(0.46 * R)
    hz = (SOL5, DO6, RE6, SOL5 * 2)[i]
    bar = 0.80 * wood(n, hz, 0.120, 0.22) + 0.24 * wood(n, hz * 1.0035, 0.100, 0.1)            # 건반의 두 면이 살짝 어긋나게 운다
    return here(bar + 0.10 * wood(n, hz / 2, 0.050, 0.3) + 0.20 * mass(m, n, 85, 700, 3600, 12, 0.0045, 0.7, 0.1, 0.4), 0.08, n, i)


def shard(_: int) -> np.ndarray:
    """회복 조각을 줍는 소리. 경험치와 같은 나무 소리에 부드러운 두 음이 겹친다. 모인 만큼 높아지는 것은 게임이 한다."""
    n = int(0.62 * R)
    out = 0.30 * wood(n, SOL4, 0.080, 0.4) + 1.0 * wood(n, SOL5, 0.110, 0.35) + at_(1.15 * wood(n, RE6, 0.190, 0.30), 0.070, n)
    soft = air(n, RE6, 0.080, 0.150, 1340).mean(1)
    return here(out + 0.40 * soft, 0.12, n, 0)


def heal(_: int) -> np.ndarray:
    """체력이 차는 소리. 숨을 들이쉬듯 화음이 차오르고 그 위로 두 음이 올라간다."""
    n = int(0.95 * R)
    t = clock(n)
    out = 0.50 * air(n, SOL4, 0.090, 0.20, 1351) + 0.42 * air(n, RE5, 0.130, 0.22, 1352) + 0.24 * air(n, SOL5, 0.170, 0.20, 1354)
    tune = wood(n, SOL5, 0.15, 0.9) + 0.5 * wood(n, SOL4, 0.14, 0.6) + at_(1.0 * wood(n, RE6, 0.19, 0.9) + 0.5 * wood(n, RE5, 0.16, 0.6), 0.090, n)
    out += np.stack([tune] * 2, 1) * 0.72
    out += 0.10 * np.stack([swoop(Made(1353 + c), n, 700 * 2 ** (1.6 * np.clip(t / 0.28, 0, 1)), 0.4) for c in (0, 1)], 1) * hump(t, 0.16, 0.09)[:, None]
    return here_(out, 0.20, n, 1)


def level(_: int) -> np.ndarray:
    """레벨이 올랐다. 경험치를 주울 때의 네 음이 한꺼번에 이어지고 화음이 받친다."""
    n = int(1.40 * R)
    out = np.zeros((n, 2))
    for k, (hz, side) in enumerate(((SOL4, 0.38), (DO5, 0.60), (RE5, 0.42), (SOL5, 0.55))):
        x = at_(wood(n, hz, 0.21 + 0.05 * (k == 3), 0.85) + 0.85 * wood(n, hz * 2, 0.17 + 0.05 * (k == 3), 0.8), 0.066 * k, n) * (1.0, 0.84, 0.86, 0.94)[k]
        out += np.stack([x * (1 - side), x * side], 1) * 1.6
    out += 0.26 * air(n, SOL4, 0.12, 0.34, 1361) + 0.20 * air(n, RE5, 0.16, 0.34, 1362) + 0.14 * air(n, SOL5, 0.22, 0.32, 1363)
    out += at_(0.26 * glass(n, SOL5 * 2, 0.24) + 0.14 * glass(n, RE5 * 4, 0.24), 0.200, n)[:, None]
    return here_(out, 0.22, n, 2)


def pick(_: int) -> np.ndarray:
    """기술을 고른 소리. 자물쇠가 철컥 맞물리고, 그 위에서 두 음이 함께 울린다."""
    m = Made(1370)
    n = int(0.90 * R)
    lock = strike(m, n, [[196, 0.050, 1.0], [310, 0.042, 0.9], [523, 0.028, 0.7], [880, 0.015, 0.4]], 1.4)
    lock = lock * 0.55 + at_(0.60 * strike(m, n, [[262, 0.045, 1.0], [415, 0.036, 0.9], [698, 0.022, 0.6], [1174, 0.012, 0.35]], 1.2), 0.055, n)
    out = np.stack([lock * 0.62] * 2, 1)
    for hz, sec, side in ((SOL4, 0.055, 0.42), (RE5, 0.059, 0.58), (SOL5, 0.140, 0.50), (RE6, 0.144, 0.46)):
        x = at_(wood(n, hz, 0.17, 0.8), sec, n) * 0.58
        out += np.stack([x * (1 - side), x * side], 1) * 1.6
    out += 0.20 * air(n, SOL4, 0.080, 0.19, 1371) + 0.16 * air(n, RE5, 0.100, 0.19, 1372) + at_(0.15 * glass(n, SOL5 * 2, 0.14), 0.142, n)[:, None]
    return here_(out, 0.20, n, 3)


def clear(_: int) -> np.ndarray:
    """판을 깼다. 낮은 솔에서 시작해 네 음이 넓게 올라가고 화음이 남는다."""
    n = int(1.90 * R)
    out = np.zeros((n, 2))
    for k, (hz, side) in enumerate(((SOL3, 0.50), (RE4, 0.36), (SOL4, 0.62), (RE5, 0.48))):
        x = at_(wood(n, hz, 0.36, 0.7) + 0.45 * wood(n, hz * 2, 0.24, 0.5), 0.105 * k, n) * (1.0 - 0.06 * k)
        out += np.stack([x * (1 - side), x * side], 1) * 1.5
    out += 0.40 * air(n, SOL3, 0.08, 0.55, 1381) + 0.34 * air(n, SOL4, 0.22, 0.52, 1382) + 0.24 * air(n, RE5, 0.34, 0.48, 1383) + 0.10 * air(n, SOL5, 0.42, 0.44, 1384)
    out += (0.35 * drop(n, 130, 98, 18, 5.0))[:, None] + at_(0.14 * glass(n, SOL5 * 2, 0.40), 0.320, n)[:, None]
    return here_(out, 0.28, n, 0)


def solved(_: int) -> np.ndarray:
    """방의 장치를 풀었다. 판을 깬 소리의 앞 토막만 짧게 쓴다."""
    n = int(0.95 * R)
    out = np.zeros((n, 2))
    for k, (hz, side) in enumerate(((RE4, 0.40), (SOL4, 0.58), (RE5, 0.48))):
        x = at_(wood(n, hz, 0.20, 0.8) + 0.6 * wood(n, hz * 2, 0.15, 0.6), 0.075 * k, n) * (1.0, 0.85, 0.90)[k]
        out += np.stack([x * (1 - side), x * side], 1) * 1.6
    out += 0.20 * air(n, SOL4, 0.06, 0.26, 1391) + 0.13 * air(n, RE5, 0.12, 0.26, 1392) + at_(0.16 * glass(n, SOL5 * 2, 0.20), 0.152, n)[:, None]
    return here_(out, 0.20, n, 1)


# ── 예고. 저마다 다른 박자를 가진 음이다. 곡과 총이 비워 둔 1.5kHz 위로 배음을 낸다 ──

@functools.lru_cache(1)
def aims() -> dict:
    """저격수의 조준 시간들(초). 게임의 규칙에서 읽는다. 규칙을 고치면 겨누는 소리도 다시 지어야 때가 맞고, 다시 짓지 않으면 --check 가 알린다."""
    src = (ROOT / "scripts" / "enemy" / "SniperBehavior.gd").read_text(encoding="utf-8")
    return {k: float(re.search(r"^const %s: float = ([\d.]+)" % k, src, re.M)[1]) for k in ("AIM_TIME", "ELITE_AIM_TIME", "NEST_AIM_TIME", "LOCK_TIME")}


def aim(who: str, _: int = 0) -> np.ndarray:
    """저격수가 겨누는 소리. 조준선이 굳을 때까지 똑딱이가 점점 빨라지고, 굳는 순간에 걸쇠가 착 물리고, 물린 다음에는 가는 음 하나만 곧게 남았다가
    쏘는 순간에 멎는다. 걸쇠 소리를 듣고 움직이면 피한다. 조준 시간이 저격수마다 다르므로 시간마다 하나씩 짓는다.
    예전 것과 처음 지은 새것은 언제나 2초 가까이 울려서, 총소리 뒤에도 남고 언제 피해야 하는지를 알려 주지 않았다."""
    m = Made(1300)
    total = aims()[who]
    lock = total - aims()["LOCK_TIME"]
    n = int((total + 0.30) * R)
    t = clock(n)
    u = np.clip(t / lock, 0, 1)
    ph = TAU * np.cumsum(880.0 * 2 ** (0.75 * u**1.2)) / R
    whine = np.sin(ph) + 0.35 * np.sin(2 * ph + 0.6) + 0.55 * np.sin(1.0145 * ph + 1.1)          # 어긋난 짝을 겹쳐 편하지 않다
    low = -9 * (0.5 / lock) ** 0.5                                                              # 처음의 크기(dB). 오래 겨눌수록 크게 시작한다. 작은 채로 길면 곡에 묻힌다
    out = 0.30 * whine * np.where(t >= lock, 0.80, db(low * (1 - u))) * np.minimum(t / 0.006, 1)
    when = 0.0
    while when < lock - 0.030:                                                                 # 똑딱이의 사이는 0.14초에서 0.05초까지 좁아진다
        out += at_((0.85 + 0.15 * when / lock) * strike(m, int(0.06 * R), [[1480, 0.012, 0.9], [2230, 0.011, 1.0], [2960, 0.008, 0.5]], 0.45), when, n)
        when += 0.140 - 0.088 * when / lock
    latch = [[1180, 0.020, 0.8], [1760, 0.030, 1.0], [1783, 0.028, 0.6], [2640, 0.020, 0.7], [3900, 0.010, 0.3]]
    out += at_(1.25 * strike(m, int(0.2 * R), latch, 0.4), lock, n) + at_(0.7 * strike(m, int(0.2 * R), scale(latch, 0.84), 0.5), lock - 0.020, n)
    return here(filt(np.tanh(out * np.where(t > total, np.exp(-(t - total) / 0.030), 1.0)), 320, 6500, 2), 0.08, n, 0)


def notice(_: int) -> np.ndarray:
    """경비가 알아챈 소리. 팽팽한 줄을 튕긴 듯한 두 음이 쨍 하고 올라간다. 줍는 소리의 나무 음과 헷갈리지 않게, 줄마다 반의반음 어긋난 짝을 겹쳐 끝이 떨린다."""
    n = int(0.44 * R)
    out = np.zeros(n)
    for sec, hz, g, fall in ((0.0, 880.0, 0.75, 0.050), (0.078, 1318.5, 1.0, 0.105)):
        k = n - int(sec * R)
        t = clock(k)
        bend = hz * (1 - 0.030 * np.exp(-t / 0.010)) * (1 + 0.007 * np.sin(TAU * 13 * t) * np.clip(t / 0.05, 0, 1))
        out += at_(g * (pluck(k, bend, fall, 4, 4200) + 0.50 * pluck(k, bend * 1.0145, fall, 4, 4200)), sec, n)
    return here(filt(out, 400, 5600, 2), 0.12, n, 0)


def windup(_: int) -> np.ndarray:
    """보스가 큰 것을 준비하는 소리. 무거운 모터가 으르렁거리며 차오르고, 그 위로 가는 울음이 한 옥타브를 올라간다.
    저격수의 충전과 달리 톱니가 없고 밑이 세 옥타브 낮아서, 누가 준비하는지가 들린다."""
    m = Made(1470)
    n = int(1.30 * R)
    t = clock(n)
    u = np.clip(t / 0.78, 0, 1)
    hz = 84 * 2 ** (1.30 * u**1.25)
    growl = 0.62 + 0.38 * np.sin(TAU * np.cumsum(23 + 21 * u) / R)
    engine = voice(hz, 30, 160, 1500 + 1500 * u) + 0.8 * voice(hz * 1.017, 30, 160, 1500 + 1500 * u)
    whine = TAU * np.cumsum(1300 * 2 ** (0.85 * u)) / R
    shape = db(-6 * (1 - u)) * np.minimum(t / 0.010, 1) * np.where(t > 0.78, np.exp(-(t - 0.78) / 0.085), 1.0)
    out = np.tanh((0.24 * engine * growl + 0.62 * (np.sin(whine) + 0.30 * np.sin(2 * whine + 1)) * (0.82 + 0.18 * np.sin(TAU * 31 * t))) * shape * 1.2)
    return here(filt(out, 140, 6000, 2), 0.10, n, 1)


def locked(_: int) -> np.ndarray:
    """보스가 겨누던 자리를 굳히는 소리. 이가 두 번 빠르게 걸리고 큰 걸쇠가 철컥 물린 다음, 물린 쇠가 높이를 바꾸지 않고 곧게 운다.
    차오르던 것이 여기서 멎어야 이제 비켜도 따라오지 않는다는 것이 들린다. 게임이 1.35배로 높여 틀므로(BENT) 그만큼 낮고 길게 지어 둔다."""
    m = Made(1720)
    h = 1 / BENT["boss_lock"]
    n = int(0.46 / h * R)
    out = 1.0 * hinge(m, n, 300.0 * h, 0.052 / h, 0.45) + 0.62 * strike(m, n, [[1175 * h, 0.150 / h, 1.0], [1767 * h, 0.110 / h, 0.7], [3530 * h, 0.040 / h, 0.3]], 0.4)
    out = at_(out, 0.046 / h, n)
    for when, g in ((0.0, 0.55), (0.024, 0.75)):
        out += at_(g * strike(m, n, [[1500 * h, 0.007 / h, 0.8], [2600 * h, 0.005 / h, 1.0], [3900 * h, 0.004 / h, 0.6]], 0.35), when / h, n)
    return here(filt(out, 150, 6500, 2), 0.14, n, 2)


def call(_: int) -> np.ndarray:
    """경비가 무전으로 동료를 부르는 소리. 삐비빅 하는 부름 신호가 두 번 울리고, 사이에서 목소리가 지직거린다. 1.1초 안에 끊으면 오지 않으므로 처음부터 또렷해야 한다."""
    m = Made(1480)
    n = int(1.30 * R)
    t = clock(n)
    out = np.zeros(n)
    k = int(0.055 * R)
    tt = clock(k)
    for a in (0.0, 0.52):
        for j, hz in enumerate((1568.0, 1568.0, 2093.0)):
            out += at_(0.55 * (np.sin(TAU * hz * tt) + 0.55 * np.sin(TAU * 2 * hz * tt + 1) + 0.18 * np.sin(TAU * 0.5 * hz * tt)) * np.minimum(tt / 0.002, 1) * np.minimum((0.050 - tt).clip(0) / 0.006, 1), a + 0.078 * j, n)
    word = np.clip(np.sin(TAU * np.cumsum(5.6 + 1.6 * np.sin(TAU * 1.3 * t)) / R), 0, 1) ** 0.7                 # 음절
    speak = voice(118 + 34 * np.sin(TAU * 2.1 * t + 1) + 14 * np.sin(TAU * 5.3 * t), 26, 350, 2600)
    mouth = filt(speak, 480, 880, 2) + 0.8 * filt(speak, 1250, 1500 + 500, 2)
    talk = ((t > 0.235) & (t < 0.500)) | ((t > 0.755) & (t < 1.12))
    out += 0.50 * np.tanh(2.2 * mouth) * word * np.convolve(talk * 1.0, np.hanning(300) / np.hanning(300).sum(), "same")
    out += 0.10 * fizz(m, n, 60, 900, 3600, np.where(talk, 0.65, 0.0))
    return here(filt(out, 420, 4200, 2), 0.14, n, 2)


def horn(_: int) -> np.ndarray:
    """보스의 경고 문구가 뜰 때. 낮은 경적이 뚜, 뚜 두 번 운다. 두 번째가 반음 높아 편하지 않다."""
    n = int(0.80 * R)
    out = np.zeros(n)
    for sec, hz, long in ((0.0, 311.0, 0.105), (0.175, 330.0, 0.230)):
        k = int(0.48 * R)
        t = clock(k)
        blow = voice(hz * (1 - 0.02 * np.exp(-t / 0.02)), 11, 200, 3000) + 0.7 * voice(np.full(k, hz * 1.498), 7, 200, 3000)
        out += at_(blow * np.minimum(t / 0.012, 1) ** 1.5 * np.where(t < long, 1.0, np.exp(-(t - long) / 0.045)) * (0.90 + 0.10 * np.sin(TAU * 29 * t)), sec, n)
    return here(filt(np.tanh(out * 0.35), 180, 4200, 2), 0.22, n, 1)


def lamp(_: int) -> np.ndarray:
    """수색등이 켜져 돌기 시작한다. 접점이 철컥 붙고, 안정기가 웅 하고 울리고, 등을 돌리는 모터가 찌이잉 따라 돈다."""
    m = Made(1680)
    n = int(1.30 * R)
    t = clock(n)
    out = 0.85 * hinge(m, n, 300.0, 0.030, 0.8)
    on = np.clip(later(t, 0.03) / 0.06, 0, 1) * np.where(t < 0.92, 1.0, np.exp(-(t - 0.92) / 0.10))
    out += 0.30 * voice(np.full(n, 120.0), 20, 200, 2600) * on * (0.85 + 0.15 * np.sin(TAU * 9 * t))
    turn = 1050 * 2 ** (0.55 * np.clip((t - 0.10) / 0.35, 0, 1))
    out += 0.34 * (np.sin(TAU * np.cumsum(turn) / R) + 0.45 * np.sin(TAU * np.cumsum(turn * 2.01) / R)) * (0.70 + 0.30 * np.sin(TAU * 26 * t)) * np.clip(later(t, 0.09) / 0.12, 0, 1) * on
    return here(filt(out, 170, 5200, 2), 0.18, n, 2)


# ── 전기와 증기와 물과 불. 무엇에 다쳤는지가 들려야 다음에 피한다 ──────

def arc(i: int) -> np.ndarray:
    """전기에 닿은 소리. 1초에 백 번 넘게 튀는 불꽃이 지지직 이어지다가 툭 끊긴다. 밑에는 전기의 웅웅거림이 깔린다."""
    m = Made(1500 + i)
    n = int(0.44 * R)
    t = clock(n)
    u = [1.0, 0.96, 1.04][i]
    on = np.convolve((((t < 0.105) | ((t > 0.132) & (t < 0.262))) * 1.0), np.hanning(130) / np.hanning(130).sum(), "same")
    out = 1.0 * push(arcs(m, n, 118 * u, 1500, 6000, 0.10), 1.6) + 0.11 * voice(np.full(n, 118 * u), 18, 100, 2200)
    return here(filt(out * on, 110, 7500, 2), 0.10, n, i)


def steam(i: int) -> np.ndarray:
    """뜨거운 김을 뒤집어쓴 소리. 높은 김이 쉬이익 하고 0.3초를 이어진다. 낮은 데가 비어 있다."""
    m = Made(1510 + i)
    n = int(0.62 * R)
    t = clock(n)
    u = [1.0, 0.95][i]
    shape = np.minimum(t / 0.014, 1) * np.where(t < 0.26, 1.0, np.exp(-(t - 0.26) / 0.085))
    out = swoop(m, n, u * 4300 * 2 ** (-0.35 * t / 0.5), 0.42) + 0.30 * reed(m, n, np.full(n, 2300 * u), 0.08)      # 관이 살짝 휘파람을 분다
    return here(filt(out * shape * flicker(m, n, 14, 40, 0.12), 1300, 9000, 2), 0.12, n, i)


def splash(i: int) -> np.ndarray:
    """물에 휩쓸린 소리. 물이 철썩 덮치고 거품이 보글보글 떠오른다. 거품은 높이가 올라가는 음이라 물인 줄 안다."""
    m = Made(1520 + i)
    n = int(0.66 * R)
    t = clock(n)
    u = [1.0, 0.97][i]
    out = 0.20 * swoop(m, n, u * (480 + 900 * np.exp(-0.5 * ((t - 0.040) / 0.030) ** 2)), 0.36) * hump(t, 0.034, 0.040)
    order = np.random.default_rng(1520).uniform(0, 1, (19, 3))                                # 거품의 차례는 변주끼리 같다. 조금씩만 다르게 떠오른다
    for a in range(19):
        hz, when = u * (560 + 1000 * order[a, 0] ** 1.2) * m.r.uniform(0.97, 1.03), 0.010 + 0.023 * a * (0.90 + 0.20 * order[a, 1])
        out += at_((0.5 + 0.5 * order[a, 2]) * 0.62 * np.exp(-when * 2.0) * bubble(m, int(0.14 * R), hz, 0.26, 15.0 / hz + 0.010), when, n)
    return here(filt(out, 260, 5200, 2), 0.14, n, i)


def drip(i: int) -> np.ndarray:
    """찬 물방울이 떨어지는 소리. 퐁 하고 올라가는 방울 하나와 작은 방울 하나다."""
    m = Made(1530 + i)
    n = int(0.30 * R)
    u = [1.0, 0.95, 1.05][i]
    out = bubble(m, n, 1080 * u, 0.24, 0.022) + at_(0.70 * bubble(m, n, 1720 * u, 0.20, 0.016), 0.072, n)
    return here(filt(out, 350, 6000, 2), 0.24, n, i)


def flame(i: int) -> np.ndarray:
    """불에 덴 소리. 불티가 타닥타닥 튀고 그 밑에서 불길이 화르륵 너울거린다."""
    m = Made(1540 + i)
    n = int(0.60 * R)
    t = clock(n)
    u = [1.0, 0.96][i]
    roar = swoop(m, n, u * (420 + 520 * np.clip(t / 0.10, 0, 1) * np.exp(-t / 0.22)), 0.42) * hump(t, 0.045, 0.120) * flicker(m, n, 11, 27, 1.2)
    out = 0.40 * roar
    for a in range(24):                                                                      # 타닥타닥. 마른 것이 튀는 소리는 아주 짧고 높다
        when = 0.006 + 0.017 * a * m.r.uniform(0.80, 1.20)
        hz = m.r.uniform(1900, 4600)
        out += at_(m.r.uniform(0.25, 1.0) ** 1.5 * np.exp(-when * 3.2) * strike(m, int(0.02 * R), [[hz, 0.0016, 1.0], [hz * 1.6, 0.0011, 0.7], [hz * 0.55, 0.0022, 0.5]], 0.15), when, n)
    return here(filt(out, 200, 8000, 2), 0.08, n, i)


def rock(i: int) -> np.ndarray:
    """떨어진 콘크리트 덩이에 맞은 소리. 무겁게 쿵 하고 조각이 와르르 굴러 내린다."""
    m = Made(1550 + i)
    n = int(0.72 * R)
    u = [1.0, 0.95][i]
    out = 1.2 * mass(m, n, 63, 95, 900, 16, 0.050, 2.4, 0.45, 0.65, u)
    for a in range(15):
        when = 0.05 + 0.034 * a * m.r.uniform(0.9, 1.1)
        out += at_(m.r.uniform(0.35, 0.8) * np.exp(-2.6 * when) * mass(m, int(0.06 * R), 64 + a, 420, 1700, 7, 0.0085, 0.9, 0.3, 0.6, u), when, n)
    return here(filt(out, 80, 3800, 2), 0.16, n, i)


def spike(i: int) -> np.ndarray:
    """쇠 가시에 찔린 소리. 날이 챙 하고 울며 박힌다. 가늘고 긴 쇠라서 높은 데서 오래 운다."""
    m = Made(1560 + i)
    n = int(0.56 * R)
    t = clock(n)
    u = [1.0, 0.96][i]
    out = 0.16 * reed(m, n, u * 1500 * 2 ** (1.15 * np.clip(t / 0.030, 0, 1)), 0.10) * hump(t, 0.026, 0.010)
    out += at_(0.80 * strike(m, n, scale(BLADE, u), 0.4), 0.020, n)
    out += at_(0.60 * mass(m, n, 80, 110, 420, 10, 0.034, 6.0, 0.4, 0.6, u), 0.020, n)                        # 몸에 박힌다
    return here(filt(out, 90, 7000, 2), 0.14, n, i)


def blade(_: int) -> np.ndarray:
    """가시가 바닥에서 솟는 소리. 스르릉 미끄러져 올라와 챙 하고 선다. 찔린 소리에서 몸에 박히는 층만 뺐다."""
    n = int(0.62 * R)
    t = clock(n)
    slide = reed(Made(1565), n, 1250 * 2 ** (1.3 * np.clip(t / 0.090, 0, 1)), 0.08) * hump(t, 0.085, 0.012)
    return here(filt(0.30 * slide + at_(0.80 * strike(Made(1566), n, BLADE, 0.4), 0.088, n), 300, 7000, 2), 0.14, n, 1)


def jet(_: int) -> np.ndarray:
    """관에서 물줄기가 쏴아 뿜어 나오는 소리. 물줄기가 서 있는 1.3초 동안 이어지고, 거품이 쉴 새 없이 꾸르륵거린다."""
    m = Made(1570)
    n = int(1.55 * R)
    t = clock(n)
    shape = np.clip(t / 0.10, 0, 1) ** 1.3 * np.where(t < 1.16, 1.0, np.exp(-(t - 1.16) / 0.10)) * (1 - 0.25 * np.clip(t / 1.2, 0, 1))
    out = (0.24 * swoop(m, n, 620 + 160 * np.sin(TAU * 0.9 * t), 0.45) * flicker(m, n, 7, 20, 0.9) + 0.26 * m.noise(n, 2600, 6000) * flicker(m, n, 9, 30, 0.35)) * shape
    for a in range(75):
        hz, when = 480 + 900 * m.r.uniform(0, 1) ** 1.4, 0.04 + 0.0155 * a * m.r.uniform(0.95, 1.05)
        out += at_(0.55 * m.r.uniform(0.3, 1.0) * bubble(m, int(0.10 * R), hz, 0.18, 10.0 / hz + 0.008), when, n) * np.where(t < 1.25, 1.0, np.exp(-(t - 1.25) / 0.05))
    return here(filt(out, 150, 6500, 2), 0.14, n, 0)


def vent(_: int) -> np.ndarray:
    """보스가 열을 뿜어내는 소리. 마개가 덜컹 열리고, 눌려 있던 김이 1.6초를 거세게 빠진다."""
    m = Made(1580)
    n = int(1.95 * R)
    t = clock(n)
    shape = np.clip(later(t, 0.05) / 0.09, 0, 1) ** 1.4 * np.where(t < 1.45, 1.0, np.exp(-(t - 1.45) / 0.14)) * np.exp(-t * 0.35)
    out = 0.70 * swoop(m, n, 2100 * 2 ** (0.9 * np.exp(-t / 0.5)), 0.55) + 0.55 * swoop(m, n, np.full(n, 330.0), 0.5) * flicker(m, n, 6, 20, 0.6)
    out = out * shape + 0.75 * strike(m, n, [[205, 0.075, 1.0], [331, 0.065, 0.9], [540, 0.045, 0.7], [907, 0.026, 0.45]], 1.6)
    return here(filt(out, 110, 7000, 2), 0.24, n, 1)


# ── 문과 기계. 철컥 물리고, 모터가 고르게 돌고, 쿵 멎는다 ─────────────

def hinge(m: Made, n: int, base: float, fall: float, soft: float) -> np.ndarray:
    """무거운 쇳덩이가 맞물리는 소리. 같은 물건이 base 만큼 높거나 낮다."""
    return strike(m, n, [[base * r, fall / r**0.7, g] for r, g in ((1.0, 0.9), (1.61, 1.0), (2.28, 0.8), (3.42, 0.6), (4.9, 0.4), (7.1, 0.22))], soft)


def motor(m: Made, n: int, hz: np.ndarray, hi: float = 1500) -> np.ndarray:
    """감속기를 물린 모터. 고른 웅웅거림과 톱니가 맞물리는 높은 소리에, 바퀴가 돌 때마다 들썩이는 쇳바람이 섞인다."""
    turn = TAU * np.cumsum(hz) / R
    hum = voice(hz * (1 + 0.004 * flicker(m, n, 3, 17, 1.0)), 16, 140, hi)
    teeth = voice(hz * 6.02, 3, 200, 3200) * (0.7 + 0.3 * np.sin(turn / 4))
    grit = m.noise(n, 260, max(hi, 1200)) * (0.45 + 0.55 * np.abs(np.sin(turn / 2))) ** 2
    unit = lambda x: x / np.sqrt((x**2).mean())
    return unit(1.0 * unit(hum) + 0.40 * unit(teeth) + 0.55 * unit(grit))


def door(_: int) -> np.ndarray:
    """출구의 문. 빗장이 철컥 풀리고, 모터가 0.4초를 돌며 문을 밀어 올리고, 쿵 하고 멎는다. 세 박자가 문이라는 뜻이다."""
    m = Made(1400)
    n = int(1.05 * R)
    t = clock(n)
    latch = hinge(m, n, 262.0, 0.052, 0.6) + 0.5 * metal(m, n, 101, 900.0, 12, 0.040, 5.0, 0.2)
    out = 0.95 * latch + at_(0.62 * hinge(m, n, 300.0, 0.040, 0.6), 0.062, n)
    hz = 92 + 58 * np.clip((t - 0.09) / 0.26, 0, 1)
    out += 0.28 * motor(m, n, hz, 2600) * np.clip((t - 0.09) / 0.035, 0, 1) * np.clip((0.50 - t) / 0.04, 0, 1)
    out += 0.15 * swoop(m, n, 7200 * 2 ** (-0.9 * np.clip(t / 0.5, 0, 1)), 0.35) * np.clip(later(t, 0.075) / 0.025, 0, 1) * np.where(t < 0.36, 1.0, np.exp(-(t - 0.36) / 0.07))      # 눌려 있던 공기가 빠진다
    out += at_(1.0 * hinge(m, int(0.45 * R), 132.0, 0.095, 1.6) + 0.35 * metal(m, int(0.45 * R), 102, 520.0, 12, 0.060, 6.0, 0.3), 0.490, n)
    return here(filt(out, 90, 10000, 2), 0.20, n, 2)


def bolt(_: int) -> np.ndarray:
    """잠긴 문의 빗장이 풀리는 소리. 쇠막대가 드르르륵 길게 끌려 나오고 끝에서 쿵 걸린다."""
    m = Made(1410)
    n = int(1.05 * R)
    out = 0.75 * hinge(m, n, 196.0, 0.050, 0.9)
    k = int(0.05 * R)
    for a in range(15):                                                                      # 쇠막대의 이가 하나씩 걸리며 끌린다
        out += at_((0.44 + 0.020 * a) * m.r.uniform(0.8, 1.0) * strike(m, k, [[640 * 1.012**a, 0.011, 1.0], [1080 * 1.012**a, 0.009, 1.0], [1720 * 1.012**a, 0.006, 0.8], [2490, 0.004, 0.5], [3300, 0.003, 0.3]], 0.45), 0.040 + 0.0205 * a, n)
    end = hinge(m, n, 141.0, 0.120, 1.2) + 0.5 * metal(m, n, 111, 430.0, 12, 0.070, 6.0, 0.35)
    out += at_(0.95 * end, 0.372, n)
    return here(filt(out, 80, 5600, 2), 0.22, n, 3, False, 140.0)


def press(m: Made, n: int, u: float) -> np.ndarray:
    """발판이 눌리는 소리. 두꺼운 철판이 덜컥 내려앉는다. 살아 있는 발판과 죽은 발판이 함께 쓴다."""
    out = 0.95 * mass(m, n, 81, 220, 1300, 14, 0.018, 1.8, 0.25, 0.6, u)
    return out + at_(1.0 * hinge(m, n, 232.0 * u, 0.028, 1.3), 0.050, n)


def plate_off(_: int) -> np.ndarray:
    """전기가 끊긴 발판. 덜컥 눌리기만 하고 아무 일도 일어나지 않는다."""
    n = int(0.34 * R)
    return here(filt(press(Made(1690), n, 1.0), 90, 2200, 2), 0.10, n, 0)


def plate_on(_: int) -> np.ndarray:
    """살아 있는 발판. 같은 발판이 덜컥 눌리고, 이어서 접점이 붙으며 낮은 전기가 웅 하고 올라온다."""
    m = Made(1691)
    n = int(0.72 * R)
    t = clock(n)
    out = 1.0 * filt(press(m, n, 1.0), 90, 3200, 2) + at_(0.62 * strike(m, n, [[1490, 0.014, 1.0], [2360, 0.010, 0.9], [3580, 0.006, 0.6]], 0.35), 0.105, n)
    hz = 120 * (0.55 + 0.45 * np.clip((t - 0.09) / 0.14, 0, 1))
    out += 0.34 * voice(hz, 28, 160, 3200) * hump(later(t, 0.090), 0.090, 0.140)
    return here(out, 0.14, n, 0)


def switch(_: int) -> np.ndarray:
    """전등의 큰 스위치가 올라가는 소리. 철컥 하고 붙은 다음 형광등이 두 번 깜박이며 징 하고 운다. 넓은 데서 벽이 답한다."""
    m = Made(1700)
    n = int(1.10 * R)
    t = clock(n)
    clack = hinge(m, n, 262.0, 0.042, 0.9)
    out = 1.0 * clack
    lit = np.convolve((((t > 0.10) & (t < 0.125)) | ((t > 0.17) & (t < 0.19)) | (t > 0.235)) * 1.0, np.hanning(200) / np.hanning(200).sum(), "same")
    out += 0.26 * voice(np.full(n, 120.0), 26, 700, 3400) * lit * np.exp(-later(t, 0.235) / 0.20)
    for sec, g in ((0.23, 0.26), (0.46, 0.13)):
        out += at_(filt(clack, 200, 1500, 1), sec, n) * g
    return here(filt(out, 120, 5200, 2), 0.22, n, 1)


def outage(_: int) -> np.ndarray:
    """전기가 나가는 소리. 차단기가 철컹 떨어지고, 방을 채우던 전기의 울림이 1초에 걸쳐 가라앉아 사라진다."""
    m = Made(1710)
    n = int(1.60 * R)
    t = clock(n)
    out = 0.80 * hinge(m, n, 158.0, 0.080, 1.4)
    hz = 36 + 90 * np.exp(-later(t, 0.06) / 0.42)
    out += 0.50 * voice(hz, 24, 110, 500 + 2600 * np.exp(-t / 0.30)) * np.exp(-t / 0.55) * np.minimum(t / 0.004, 1)
    whine = 420 + 2300 * np.exp(-later(t, 0.05) / 0.26)
    out += 0.17 * np.sin(TAU * np.cumsum(whine) / R) * np.exp(-t / 0.33) * np.minimum(t / 0.02, 1)
    return here(filt(out, 60, 5000, 2), 0.24, n, 2)


def gone(_: int) -> np.ndarray:
    """발판이 사라지는 소리. 줄 하나가 스윽 그어지고, 유리가 사그라들듯 여린 울림이 아래로 꺼진다."""
    m = Made(1720)
    n = int(0.95 * R)
    t = clock(n)
    line = 900 * 2 ** (1.5 * np.clip(t / 0.21, 0, 1))
    out = 0.30 * reed(m, n, line, 0.10) * hump(t, 0.19, 0.012)
    fade = np.zeros(n)
    for a, r in enumerate((1.0, 1.335, 1.79, 2.42, 3.05)):
        fade += (1.0 - 0.12 * a) * np.sin(TAU * np.cumsum(740 * r * 2 ** (-1.0 * np.clip(later(t, 0.21) / 0.42, 0, 1))) / R + a) * np.exp(-later(t, 0.21) / (0.16 / r**0.4))
    out += 0.36 * fade * np.clip(later(t, 0.20) / 0.012, 0, 1)
    return here(filt(out, 250, 6000, 2), 0.22, n, 3)


# ── 보스의 몸. 큰 쇠통이 운다 ───────────────────────────────────

def hull(i: int) -> np.ndarray:
    """보스가 맞은 소리. 속이 빈 큰 쇠통이 떵 하고 길게 울고 속의 기계가 으드득거린다. 방패보다 한 옥타브 넘게 낮다."""
    m = Made(1590 + i)
    n = int(0.95 * R)
    t = clock(n)
    u = [1.0, 0.96][i]
    shell = [[147, 0.22, 0.5], [246, 0.24, 1.0], [251, 0.23, 0.7], [388, 0.20, 1.0], [394, 0.19, 0.6], [471, 0.15, 0.4], [585, 0.14, 1.0], [591, 0.13, 0.5], [861, 0.085, 0.9], [1090, 0.06, 0.55], [1270, 0.045, 0.6], [1730, 0.030, 0.4]]
    out = strike(m, n, scale(shell, u), 0.8)
    grind = u * (300 - 110 * np.clip(t / 0.3, 0, 1)) * (1 + 0.05 * flicker(m, n, 20, 60, 1.0))
    return here(filt(out / np.abs(out).max() + 0.16 * groan(m, n, grind, [1.0, 1.61, 2.7, 4.1], 0.08) * hump(later(t, 0.02), 0.04, 0.11), 80, 5000, 2), 0.18, n, i)


def rocket(i: int) -> np.ndarray:
    """분사구에 불이 붙어 날아가는 소리. 0.1초에 걸쳐 부풀어 오르고, 높이가 올라가며 멀어진다. 폭발은 가라앉고 이것은 올라간다."""
    m = Made(1600 + i)
    n = int(1.10 * R)
    t = clock(n)
    u = [1.0, 0.95][i]
    path = u * 330 * 2 ** (2.2 * np.clip(t / 0.60, 0, 1) ** 0.8)
    out = 1.0 * swoop(m, n, path, 0.42) * hump(t, 0.075, 0.260) * flicker(m, n, 22, 60, 0.5)
    out += 0.34 * reed(m, n, path * 1.9, 0.06) * hump(t, 0.090, 0.220)
    out += 0.60 * mass(m, n, 84, 170, 1200, 14, 0.034, 1.6, 0.3, 0.6, u)                        # 걸쇠가 풀리며 튕긴다
    return here(filt(out, 110, 6200, 2), 0.18, n, i)


def rush(i: int) -> np.ndarray:
    """보스가 몸을 날려 돌진하는 소리. 분사구가 울컥 열리고, 무거운 기계의 울음이 눈앞을 지나가며 뚝 낮아진다.
    미사일은 높이가 올라가며 멀어지고 이것은 내려가며 지나간다. 요원의 대시는 천이 스치는 바람이라 쇳소리가 없다."""
    m = Made(1605 + i)
    n = int(0.95 * R)
    t = clock(n)
    u = [1.0, 0.95][i]
    pass_ = 1 / (1 + np.exp(-(t - 0.24) / 0.035))                                             # 0.24초에 앞을 지나간다
    hz = u * 176 * 2 ** (0.35 * np.clip(t / 0.22, 0, 1) - 0.95 * pass_)
    near = np.exp(-0.5 * (np.minimum(t - 0.22, 0) / 0.115) ** 2) * np.exp(-np.maximum(t - 0.22, 0) / 0.150)
    out = 0.62 * (voice(hz, 24, 120, 3600) + 0.8 * voice(hz * 1.014, 24, 120, 3600)) * (0.80 + 0.20 * np.sin(TAU * 38 * t))
    out += 0.30 * voice(hz * 6.3, 3, 300, 5200) + 0.30 * swoop(m, n, hz * 5.5, 0.38)
    out = np.tanh(out * near * 1.2)
    out += 0.92 * mass(m, n, 86, 150, 1100, 13, 0.036, 1.4, 0.35, 0.6, u)                      # 분사구가 열린다
    return here(filt(out, 90, 5200, 2), 0.16, n, i)


def slam(i: int) -> np.ndarray:
    """보스가 몸으로 바닥을 내리찍는 소리. 쇠로 된 큰 몸이 콘크리트를 쿵 때리고, 0.1초 뒤에 몸체가 한 번 더 털썩 내려앉고, 깨진 바닥이 튄다.
    폭탄은 부풀어 구르고 이것은 딱 한 번에 떨어진다. 두 박자와 쇠의 울음이 몸으로 친 것임을 알린다."""
    m = Made(1612 + i)
    n = int(1.05 * R)
    t = clock(n)
    u = [1.0, 0.96][i]
    low = drop(n, 210 * u, 52 * u, 20, 9.0) * np.minimum(t / 0.002, 1)
    hit_ = 1.0 * mass(m, n, 87, 78, 900, 20, 0.085, 1.3, 0.42, 0.60, u)
    ring_ = metal(m, n, 163, 205.0, 14, 0.230, 8.0, 0.22, 0.62, u)
    out = push(0.9 * low + 1.1 * hit_, 1.9) + 0.80 * ring_ / np.abs(ring_).max()
    again = 0.62 * mass(m, n, 87, 92, 1100, 18, 0.060, 1.6, 0.40, 0.60, u) + 0.34 * metal(m, n, 164, 310.0, 12, 0.095, 6.0, 0.35, 0.7, u)
    out += at_(again, 0.108, n)
    out += 0.26 * swarm(m, n, 7, 0.14, 0.13, 420, 1900, 0.0075)
    return here(filt(out, 48, 5000, 2), 0.20, n, i)


def fallin(i: int) -> np.ndarray:
    """건물이 무너지는 소리. 큰 덩이들이 앞서거니 뒤서거니 굴러떨어지고 그 밑이 우르르 떨린다.
    게임이 0.66배로 늦추어 틀므로(BENT) 그만큼 높고 짧게 지어 둔다. 예전에는 폭탄 소리를 늦춰 썼는데, 사용자가 제 폭탄 소리 같다고 했던 자리다."""
    m = Made(1670 + i)
    n = int(1.25 * R)
    t = clock(n)
    shape = np.minimum(t / 0.05, 1) * np.where(t < 0.42, 1.0, np.exp(-(t - 0.42) / 0.24))
    out = 0.30 * swoop(m, n, np.full(n, 150.0), 0.55) * shape * flicker(m, n, 9, 26, 1.0)
    order = np.random.default_rng(1670).uniform(0, 1, (34, 2))                                  # 덩이의 크기와 차례는 변주끼리 같다
    order[0] = 1.0, 0.0
    for a in range(34):
        when = 0.004 + 0.026 * a * m.r.uniform(0.94, 1.06)
        big = (0.35 + 0.65 * order[a, 0]) * (1.7 if a == 0 else np.exp(-3.4 * max(when - 0.26, 0)))                # 첫 덩이가 가장 크다
        lo = (130 + 330 * order[a, 1] ** 1.6) * m.r.uniform(0.96, 1.04)
        out += at_(big * mass(m, int(0.17 * R), 68 + a % 5, lo, lo * 6.5, 9, 0.030 * (130 / lo) ** 0.4, 1.5, 0.40, 0.6), when, n)
    return here(filt(np.tanh(out * 0.9), 70, 4200, 2), 0.24, n, i)


def freed(_: int) -> np.ndarray:
    """잠겨 있던 체력 칸이 풀리는 소리. 쇠고리가 철컥 끊어지고, 회복할 때의 음이 그 뒤로 올라간다."""
    m = Made(1355)
    n = int(1.15 * R)
    snap = 0.8 * hinge(m, n, 330.0, 0.045, 0.5) + 0.45 * strike(m, n, [[1240, 0.050, 1.0], [1960, 0.040, 0.9], [2890, 0.026, 0.7], [4130, 0.015, 0.4]], 0.3)
    out = 0.80 * snap + at_(0.50 * strike(m, n, [[1510, 0.034, 1.0], [2380, 0.024, 0.8], [3490, 0.015, 0.5]], 0.3), 0.070, n)
    for sec, hz, g in ((0.150, SOL4, 0.70), (0.225, RE5, 0.80), (0.300, SOL5, 1.0)):
        out += at_(g * wood(n, hz, 0.20, 0.8), sec, n)
    return here(out + at_(0.30 * air(n, SOL4, 0.10, 0.22, 1356).mean(1), 0.150, n), 0.18, n, 1)


def shift(_: int) -> np.ndarray:
    """보스가 모습을 바꾸는 소리. 장갑판이 철컥, 철컥, 철컥 자리를 옮기고 그 밑에서 모터가 차오른다."""
    m = Made(1610)
    n = int(1.50 * R)
    t = clock(n)
    out = np.zeros(n)
    for sec, base, g in ((0.0, 118.0, 1.0), (0.17, 156.0, 0.80), (0.31, 187.0, 0.80), (0.62, 104.0, 1.0)):
        out += at_(g * (hinge(m, n, base, 0.085, 1.4) + 0.5 * metal(m, n, 161, base * 3.1, 14, 0.050, 6.0, 0.3)), sec, n)
    hz = 78 * 2 ** (1.7 * np.clip((t - 0.06) / 0.55, 0, 1))
    out += 0.42 * motor(m, n, hz, 2600) * np.clip((t - 0.06) / 0.08, 0, 1) * np.where(t < 0.62, 1.0, np.exp(-(t - 0.62) / 0.10)) * (0.8 + 0.2 * np.sin(TAU * 31 * t))
    return here(filt(out, 70, 5200, 2), 0.26, n, 2)


def stall(_: int) -> np.ndarray:
    """보스의 엔진이 꺼지는 소리. 돌던 모터가 털털거리며 가라앉다가 툭 멎는다."""
    m = Made(1620)
    n = int(1.70 * R)
    t = clock(n)
    hz = 46 + 210 * np.exp(-t / 0.42)
    cough = np.clip(0.55 + 0.75 * np.sin(TAU * np.cumsum(13 * np.exp(-t / 0.9) + 2) / R), 0, 1)
    out = 0.55 * motor(m, n, hz, 2000) * cough * np.minimum(t / 0.02, 1) * np.exp(-t * 1.1) * np.clip((1.22 - t) / 0.05, 0, 1)
    out += at_(0.55 * hinge(m, int(0.4 * R), 96.0, 0.085, 3.0), 1.200, n)
    return here(filt(out, 70, 4200, 2), 0.26, n, 3)


def clang(_: int) -> np.ndarray:
    """폭발에 겹치는 쇳소리. 두꺼운 철판이 우그러지며 끼이익 늘어나고 길게 운다. 낮은 폭발이 비워 둔 가운데 음역을 맡는다."""
    m = Made(1630)
    n = int(1.40 * R)
    t = clock(n)
    sheet = metal(m, n, 141, 590.0, 20, 0.70, 6.5, 0.15, 0.55)
    way = 640 * 2 ** (0.7 * np.sin(np.pi * np.clip(t / 0.34, 0, 1))) * (1 + 0.05 * flicker(m, n, 14, 50, 1.0))
    out = 1.0 * sheet / np.abs(sheet).max() + 0.42 * groan(m, n, way, [1.0, 1.47, 2.13, 3.21, 4.6], 0.06) * hump(later(t, 0.02), 0.09, 0.11)
    return here(filt(out, 300, 6500, 2), 0.24, n, 0)


def wreck(_: int) -> np.ndarray:
    """보스가 무너지는 소리. 큰 쇠통이 끼이익 찢어지며 가라앉고, 장갑판이 하나씩 떨어져 나가고, 마지막에 몸통이 바닥에 떨어진다. 폭발은 다른 소리가 맡는다."""
    m = Made(1730)
    n = int(2.40 * R)
    t = clock(n)
    out = np.zeros(n)
    for sec, base, g in ((0.0, 132.0, 0.80), (0.26, 171.0, 0.50), (0.45, 118.0, 0.60), (0.73, 150.0, 0.50), (0.94, 109.0, 0.60)):
        out += at_(g * (hinge(m, n, base, 0.110, 1.4) + 0.5 * metal(m, n, 171, base * 2.7, 14, 0.090, 7.0, 0.3)), sec, n)
    tear = 540 * 2 ** (-1.7 * np.clip(t / 1.15, 0, 1)) * (1 + 0.07 * flicker(m, n, 6, 26, 1.0))
    out += 0.40 * groan(m, n, tear, [1.0, 1.41, 1.93, 2.71, 3.62, 5.1], 0.05) * hump(t, 0.09, 0.9) * flicker(m, n, 12, 40, 0.8) * np.clip((1.22 - t) / 0.06, 0, 1)
    out += at_(1.35 * mass(m, n, 82, 52, 520, 16, 0.130, 5.0, 0.45, 0.6) + 0.8 * hinge(m, n, 88.0, 0.160, 2.4), 1.240, n)
    out += 0.45 * swarm(m, n, 14, 1.32, 0.17, 700, 2600, 0.010)
    return here(filt(np.tanh(out * 0.8), 46, 5200, 2), 0.26, n, 3)


# ── 부서지고 구겨지는 것 ───────────────────────────────────────

def crumble(i: int) -> np.ndarray:
    """몸을 숨기던 적재함이 부서지는 소리. 강판이 우지끈 우그러지고, 떨어져 나간 철판이 챙그랑거리며 0.7초를 구른다."""
    m = Made(1640 + i)
    n = int(1.05 * R)
    t = clock(n)
    u = [1.0, 0.95][i]
    out = 0.85 * mass(m, n, 83, 130, 1100, 15, 0.034, 1.6, 0.35, 0.6, u)
    bend = u * 430 * 2 ** (0.8 * np.sin(np.pi * np.clip(t / 0.16, 0, 1))) * (1 + 0.04 * flicker(m, n, 20, 60, 1.0))
    out += 0.34 * groan(m, n, bend, [1.0, 1.53, 2.27, 3.41], 0.07) * hump(later(t, 0.010), 0.040, 0.055)
    for a, (sec, g) in enumerate(((0.13, 0.62), (0.235, 0.50), (0.31, 0.42), (0.405, 0.32), (0.475, 0.26), (0.53, 0.20), (0.60, 0.15))):
        out += at_(g * metal(m, int(0.40 * R), 181 + a % 3, (540.0, 760.0, 1010.0)[a % 3], 10, 0.075, 6.0, 0.3, 0.7, u) * 1.4, sec * m.r.uniform(0.97, 1.03), n)
    return here(filt(out, 95, 5600, 2), 0.18, n, i)


def shatter(i: int) -> np.ndarray:
    """전등이 깨지는 소리. 얇은 유리가 쨍 하고 갈라져 조각이 짤랑거리며 떨어진다. 낮은 데가 없다."""
    m = Made(1650 + i)
    n = int(0.90 * R)
    out = 0.8 * strike(m, n, [[2650, 0.030, 0.8], [3480, 0.026, 1.0], [4620, 0.018, 0.8], [6100, 0.010, 0.5]], 0.25)
    for _ in range(26):
        when = 0.012 + m.r.exponential(0.13)
        hz = np.exp(m.r.uniform(np.log(2300), np.log(6200)))
        if when < 0.72:
            out += at_(m.r.uniform(0.2, 0.8) * np.exp(-1.6 * when) * strike(m, int(0.12 * R), [[hz, 0.022, 1.0], [hz * 1.37, 0.014, 0.6]], 0.25), when, n)
    return here(filt(out, 1200, 9000, 2), 0.18, n, i)


def paper(_: int) -> np.ndarray:
    """봉투를 여는 소리. 두꺼운 종이가 바스락 구겨지고 속지가 스르륵 미끄러져 나온다."""
    m = Made(1660)
    n = int(0.85 * R)
    t = clock(n)
    out = np.zeros(n)
    for _ in range(30):
        when = m.r.choice([0.02, 0.10, 0.19]) + m.r.exponential(0.022)
        out += at_(m.r.uniform(0.2, 1.0) * m.noise(int(0.02 * R), 1100, 5200) * hump(clock(int(0.02 * R)), 0.0025, 0.0035), when, n)
    out += 0.55 * reed(m, n, 1700 * 2 ** (0.9 * np.clip((t - 0.26) / 0.30, 0, 1)), 0.45) * hump(later(t, 0.26), 0.15, 0.07) * flicker(m, n, 18, 45, 0.5)
    return here(filt(out, 700, 6500, 1), 0.10, n, 1)


# ── 실. 최종 보스전에서만 난다. 뼈대는 팽팽한 쇠줄이고, 몸은 도자기와 천이다 ─────
# 긴 쇠줄을 때리면 높은 소리가 먼저 닿고 낮은 소리가 뒤따라서 광선총 소리가 난다(스타워즈의 총소리가 그렇게 녹음한 것이다).
# 그래서 여기서는 줄을 때리지 않고 당기고 뜯는다. 배음은 모두 한꺼번에 시작하고, 높이는 줄이 팽팽해지는 만큼만 움직인다.

def wire(n: int, hz: np.ndarray, fall: float, stiff: float = 3e-4, spot: float = 0.17, count: int = 30, tilt: float = 0.7, damp: float = 0.6, top: float = 5200.0) -> np.ndarray:
    """팽팽한 쇠줄을 뜯은 소리. 뻣뻣한 줄이라 위의 배음일수록 정수배보다 조금씩 높고(stiff), 뜯은 자리(spot)에 마디가 있는 배음은 빠진다.
    배음마다 아주 조금 어긋난 짝을 두어 맥놀이를 만든다. 짝이 없으면 전자음으로 들린다."""
    t = clock(n)
    hz = np.broadcast_to(np.asarray(hz, float), n)
    phase = TAU * np.cumsum(hz) / R
    out = np.zeros(n)
    for h in range(1, count + 1):
        r = h * np.sqrt(1 + stiff * h * h)
        if r * hz.mean() > 11000:
            break
        g = abs(np.sin(np.pi * h * spot)) * h**-tilt / (1 + (r * hz.mean() / top) ** 2)
        out += g * np.exp(-t * h**damp / fall) * (np.sin(r * phase + 1.7 * h) + 0.6 * np.sin(1.0021 * r * phase + 0.6 * h))
    return one_(out * np.minimum(t / 0.0014, 1))


def one_(x: np.ndarray) -> np.ndarray:
    return x / (np.abs(x).max() + 1e-9)


def creak(m: Made, n: int, rate: np.ndarray, hz: np.ndarray) -> np.ndarray:
    """줄이 버티다가 조금씩 미끄러지는 소리. 1초에 rate 번 미끄러지고, 그때마다 줄이 그 순간의 높이(hz)로 짧게 운다. 빨라질수록 끼익 하고 이어진다."""
    k = int(0.07 * R)
    out = np.zeros(n + k)
    when = 0.003
    while when < n / R - 0.001:
        i = int(when * R)
        f = float(hz[i])
        out[i:i + k] += m.r.uniform(0.5, 1.0) * strike(m, k, [[f, 0.022, 0.6], [f * 2.02, 0.017, 1.0], [f * 3.07, 0.013, 0.9], [f * 4.15, 0.010, 0.7], [f * 6.4, 0.006, 0.45], [f * 9.1, 0.003, 0.25]], 0.45)
        when += m.r.uniform(0.75, 1.25) / float(rate[i])
    return one_(out[:n])


def tile(m: Made, n: int, thing: int, base: float, u: float = 1.0, fall: float = 0.030, soft: float = 0.35) -> np.ndarray:
    """도자기 조각 하나가 부딪힌 소리. 유리보다 낮고 쇠보다 빨리 멎는다. 조각이 클수록 오래 붙어 있어서(soft) 높은 소리가 줄어든다."""
    body_ = np.random.default_rng(thing)
    ratio = [1.0, body_.uniform(1.5, 1.7), body_.uniform(2.2, 2.6), body_.uniform(3.1, 3.7), body_.uniform(4.4, 5.2)]
    return one_(strike(m, n, [[base * u * r, fall / r**0.55, m.r.uniform(0.6, 1.0) * r**-0.35] for r in ratio], soft))


def tug(i: int) -> np.ndarray:
    """손이 굵은 쇠줄을 확 잡아챈다. 느슨하던 줄이 탁 걸리고, 끄윽 버티며 팽팽해지다가, 손이 내려가는 0.22초에 트웅 하고 운다.
    이 싸움에서 가장 자주 듣는 예고라 두 박자를 또렷이 두었다. 첫 박자에 돌아보고 둘째 박자에 어느 장치인지 본다."""
    m = Made(1800 + i)
    n = int(0.95 * R)
    t = clock(n)
    u = [1.0, 0.97, 1.03][i]
    at = 0.220
    k = int(at * R)
    tight = np.clip(t[:k] / at, 0, 1)
    base = u * RE4 / 2
    take = wire(int(0.14 * R), base, 0.075, 2.4e-4, 0.11, 30, 0.10, 0.35, 4000)
    strain = creak(m, k, 26 + 58 * tight**1.5, base * 2 ** (0.85 * tight**1.3)) * (0.35 + 0.65 * tight) * np.minimum((k - np.arange(k)) / 300, 1)
    tt = clock(n - k)
    low = wire(n - k, base * (1 + 0.018 * np.exp(-tt / 0.045)), 0.40, 2.4e-4, 0.13, 30, 0.45, 0.42, 2800)
    high = wire(n - k, base * 2.004 * (1 + 0.018 * np.exp(-tt / 0.045)), 0.36, 2.0e-4, 0.21, 16, 0.55, 0.42, 3600)
    ring_ = 1.00 * low + 0.55 * high
    ring_ = ring_ + 0.70 * filt(ring_, 1350, 2700, 2)                                       # 줄을 묶은 쇠고리가 함께 운다. 이 음역이 곡과 총 사이로 뚫고 나온다
    out = 0.95 * at_(take + 0.8 * filt(take, 1350, 2700, 2), 0.0, n) + at_(0.26 * strain, 0.0, n) + at_(ring_, at, n)
    return here(filt(np.tanh(out * 1.2), 75, 5200, 2), 0.16, n, i)


def ping(i: int) -> np.ndarray:
    """매듭에 총알이 맞았다. 팽팽한 가는 줄이 핑 하고 맑게 운다. 맞는 순간 줄이 당겨져 높이가 살짝 솟았다가 제자리로 온다. 맞힐 때마다 부르는 쪽이 음을 올린다."""
    n = int(0.46 * R)
    t = clock(n)
    hz = SOL5 * (1 + 0.030 * np.exp(-t / 0.014))
    out = wire(n, hz, 0.150, 5e-4, [0.27, 0.24, 0.30][i], 9, 0.55, 0.75, 4600) + 0.35 * wire(n, hz * 2.0, 0.090, 8e-4, 0.31, 4, 0.6, 0.8, 5200)
    return here(filt(out, 420, 8000, 2), 0.14, n, i)


def cut(i: int) -> np.ndarray:
    """실이 끊긴다. 팽팽하던 줄이 팅 하고 끊어지며 높이를 잃고, 풀린 끝이 휘리릭 허공을 때리고, 그 자리에서 우리 VEIL 의 맑은 음이 피어난다.
    맞힐 때 울리던 솔에서 레로 뛰어올라 끝나므로, 맞힐 때마다 올라가던 음이 여기서 풀린다. 이 싸움에서 음이 남는 소리는 이것뿐이다."""
    m = Made(1820 + i)
    n = int(1.45 * R)
    t = clock(n)
    slack = 2 ** (-1.7 * (1 - np.exp(-t / 0.075)))
    snap = wire(n, SOL5 * slack, 0.105, 4e-4, 0.23, 16, 0.45, 0.45, 6200) + 0.70 * wire(n, SOL4 * 1.003 * slack, 0.140, 5e-4, 0.17, 18, 0.55, 0.5, 4200)
    tick = strike(m, n, [[2650, 0.012, 1.0], [3920, 0.009, 0.8], [5800, 0.006, 0.5]], 0.25)
    flap = 0.5 + 0.5 * np.cos(TAU * np.cumsum(30 * np.exp(-t / 0.22) + 7) / R)
    whip = swoop(m, n, 2900 * 2 ** (-1.9 * np.clip(later(t, 0.02) / 0.30, 0, 1)), 0.22) * hump(later(t, 0.020), 0.030, 0.095) * flap**1.6
    dry = 0.80 * one_(snap) + 0.22 * one_(tick) + 0.16 * whip
    sing = at_(0.80 * bell(n, RE6, 0.36), 0.105, n)
    out = here(filt(dry, 230, 9000, 2), 0.16, n, i, True) + here(sing, 0.30, n, i + 1, True)
    halo = air(n, RE5, 0.050, 0.34, 1825) + 0.55 * air(n, RE6, 0.030, 0.30, 1826)
    return out + 0.26 * np.stack([at_(c, 0.105, n) for c in halo.T], 1)


def bell(n: int, hz: float, fall: float) -> np.ndarray:
    """우리 VEIL 의 맑은 음. 가는 줄을 솜으로 건드린 것처럼 배음이 거의 없고, 가까운 두 줄이 천천히 맥놀이한다."""
    t = clock(n)
    out = np.zeros(n)
    for h, g, k in ((1, 1.0, 1.0), (2, 0.20, 0.55), (3, 0.10, 0.36), (4, 0.03, 0.25)):
        out += g * (np.sin(TAU * hz * h * t) + 0.7 * np.sin(TAU * hz * h * 1.0016 * t + 0.5)) * np.exp(-t / (fall * k))
    return one_(out * np.minimum(t / 0.006, 1))


def strung(i: int) -> np.ndarray:
    """두 손 사이에 건 실이 팽팽해진다. 0.65초 동안 줄이 끼익끼익 버티며 높아지고, 가닥이 셋 자리를 잡으며 튄다. 끝을 맺지 않고 뚝 멎는다. 그다음 순간에 탄다."""
    m = Made(1840 + i)
    n = int(0.70 * R)
    t = clock(n)
    u = [1.0, 1.04][i]
    tight = np.clip(t / 0.65, 0, 1)
    hz = u * 330 * 2 ** (1.25 * tight**1.4)
    on = np.minimum(t / 0.02, 1) * np.clip((0.655 - t) / 0.012, 0, 1)
    out = 0.75 * creak(m, n, 13 + 62 * tight**2.0, hz) * (0.62 + 0.38 * tight)
    hum = sum(reed(m, n, hz * h, 0.012) * h**-0.6 for h in (2, 3, 4, 5, 7))
    out += 0.16 * hum / np.sqrt((hum**2).mean()) * (0.10 + 0.90 * tight**1.5)
    for sec, g, up in ((0.17, 0.55, 3.0), (0.36, 0.65, 3.0), (0.51, 0.75, 3.0)):
        f = float(hz[int(sec * R)])
        out += at_(g * wire(int(0.16 * R), f * up, 0.045, 5e-4, 0.24, 6, 0.6, 0.7, 5200), sec, n)
    return here(filt(out * on, 320, 7500, 2), 0.12, n, i)


def sear(i: int) -> np.ndarray:
    """그 실이 0.3초 동안 탄다. 끝까지 팽팽하던 줄이 지이잉 울부짖으며 높이를 잃고 겉이 지글거린다. 아픈 동안에만 나고 뚝 그친다. 전기보다 고르고 불보다 높다."""
    m = Made(1850 + i)
    n = int(0.62 * R)
    t = clock(n)
    u = [1.0, 0.97][i]
    on = np.minimum(t / 0.006, 1) * np.where(t < 0.30, 1.0, np.exp(-(t - 0.30) / 0.018))
    hz = u * RE5 * 1.26 * 2 ** (-0.60 * np.clip(t / 0.30, 0, 1) ** 1.4) * (1 + 0.004 * np.sin(TAU * 31 * t))
    cry = voice(hz, 7, 420, 3300) + 0.8 * voice(hz * 1.0045, 7, 420, 3300)
    fry = crackle(m, n, 900, 2600, 8000)
    out = (0.78 * one_(cry) * (0.84 + 0.16 * np.sin(TAU * 62 * t)) + 0.045 * np.clip(fry, -4, 4)) * on
    out += at_(0.18 * wire(n, u * RE4, 0.09, 5e-4, 0.2, 14, 0.6, 0.6, 3000), 0.300, n)                 # 식은 줄이 툭 늘어진다
    out += 0.12 * swarm(m, n, 6, 0.32, 0.07, 2600, 5200, 0.004)
    return here(filt(out, 260, 8000, 2), 0.14, n, i)


def slab(i: int) -> np.ndarray:
    """1톤쯤 되는 도자기 손이 쇠 바닥을 짚는다. 속이 빈 단단한 덩이가 쿵 부딪히고 바로 멎은 다음, 손가락 마디가 달그락달그락 점점 빠르게 잦아든다. 폭발처럼 부풀거나 구르지 않는다."""
    m = Made(1860 + i)
    n = int(0.78 * R)
    u = [1.0, 0.96, 1.04][i]
    out = 1.0 * push(0.9 * drop(n, 176 * u, 70 * u, 26, 15.0) * np.minimum(clock(n) / 0.0015, 1) + 0.9 * mass(m, n, 233, 118, 640, 14, 0.036, 1.0, 0.22, 0.5, u), 1.5)
    out += 0.30 * tile(m, n, 234, 385.0, u, 0.036, 0.6)
    when, gap = 0.128, 0.080
    for a in range(7):
        out += at_(0.44 * 0.84**a * tile(m, int(0.16 * R), 236 + a % 3, (900.0, 1080.0, 800.0)[a % 3], u, 0.022, 0.45), when * m.r.uniform(0.985, 1.015), n)
        when += gap
        gap *= 0.78
    return here(filt(out, 60, 6000, 2), 0.12, n, i)


def smash(i: int) -> np.ndarray:
    """그 손이 부서진다. 도자기가 쩍 갈라지고, 손목째 떨어져 나간 덩이가 쿵 하고, 크고 작은 조각이 와르르 쏟아져 바닥을 구른다. 유리보다 한 옥타브 낮다."""
    m = Made(1870 + i)
    n = int(1.30 * R)
    u = [1.0, 0.96][i]
    out = 0.62 * at_(rift(m, int(0.10 * R), u * 0.80, 8), 0.0, n)
    out += at_(1.05 * push(mass(m, int(0.4 * R), 241, 92, 620, 14, 0.070, 1.6, 0.3, 0.55, u), 1.4), 0.056, n)
    for a in range(24):
        when = 0.085 + 0.68 * ((a + 0.5) / 24) ** 1.4 * m.r.uniform(0.95, 1.05)
        big = m.r.uniform(0.0, 1.0)
        out += at_((0.20 + 0.36 * big) * np.exp(-1.2 * when) * tile(m, int(0.24 * R), 242 + a % 5, 1700 * 2 ** (-1.6 * big), u, 0.024 + 0.030 * big), when, n)
    out += at_(0.34 * tile(m, int(0.25 * R), 248, 690.0, u, 0.050), 0.52, n) + at_(0.22 * tile(m, int(0.25 * R), 248, 710.0, u, 0.045), 0.68, n)
    return here(filt(out, 85, 7000, 2), 0.22, n, i)


def rift(m: Made, n: int, u: float, count: int) -> np.ndarray:
    """도자기에 금이 가는 소리. 작은 갈라짐이 점점 촘촘하게 잇달아서 쩌억 하고 하나로 들린다. 한 번에 터지지 않으므로 총소리가 되지 않는다."""
    out = np.zeros(n)
    when, gap = 0.0, 0.0145
    for a in range(count):
        big = 0.35 + 0.65 * (a + 1) / count
        out += at_(big * tile(m, int(0.06 * R), 251 + a % 2, (1240.0, 1510.0)[a % 2], u * (1 + 0.035 * a), 0.0095), when, n)
        when += gap
        gap *= 0.80
    return one_(out)


def crack(i: int) -> np.ndarray:
    """가면에 금이 간다. 바로 귀 앞에서 마른 소리가 쩌적 하고, 한 박자 쉬었다가 금이 조금 더 번진다. 방이 답하지 않는다."""
    m = Made(1880 + i)
    n = int(0.42 * R)
    u = [1.0, 0.95][i]
    out = at_(rift(m, int(0.14 * R), u, 9), 0.0, n) + at_(0.45 * rift(m, int(0.10 * R), u * 1.16, 4), 0.170, n) + at_(0.26 * rift(m, int(0.08 * R), u * 1.30, 3), 0.255, n)
    return filt(out, 500, 8500, 2)


def drape(_: int) -> np.ndarray:
    """머리가 떨어져 발판에 얹힌다. 큰 천이 풀썩 내려앉고, 뒤따라온 케이블 다발이 투두두둑 차례로 발판을 때리고, 천이 스르르 덮인다.
    폭발처럼 구르지 않도록 케이블이 떨어지는 박자를 앞세운다."""
    m = Made(1890)
    n = int(1.30 * R)
    t = clock(n)
    out = 0.85 * mass(m, n, 261, 66, 420, 14, 0.050, 9.0, 0.30, 0.6)
    out += 0.16 * swoop(m, n, 230 + 260 * np.exp(-t / 0.08), 0.65) * hump(t, 0.030, 0.060)                      # 품었던 공기가 빠진다
    when, gap = 0.080, 0.056
    for a in range(9):
        out += at_((0.90 - 0.06 * a) * mass(m, int(0.12 * R), 262 + a % 4, 150, 800, 11, 0.018, 3.0, 0.20, 0.6, m.r.uniform(0.92, 1.08)), when, n)
        when += gap * m.r.uniform(0.85, 1.15)
        gap *= 1.10
    out += 0.055 * swoop(m, n, 1100 * 2 ** (-0.6 * np.clip(t / 0.9, 0, 1)), 0.50) * hump(later(t, 0.06), 0.16, 0.26) * flicker(m, n, 9, 26, 1.0)
    sag = SOL3 / 2 * 2 ** (-0.35 * np.clip(clock(int(1.1 * R)) / 0.5, 0, 1))
    out += at_(0.62 * wire(int(1.1 * R), sag, 0.26, 7e-4, 0.13, 24, 0.55, 0.55, 1500), 0.030, n)                 # 매달던 줄이 두우웅 하고 처진다
    return here(filt(out, 52, 4200, 2), 0.20, n, 2)


def glide(i: int) -> np.ndarray:
    """머리가 실에 매달려 날아와 덮친다. 큰 천이 바람을 퍼덕퍼덕 가르며 다가왔다가 지나가고, 매단 줄이 무게를 받아 우우웅 휘어 운다. 엔진도 빛도 아니다."""
    m = Made(1895 + i)
    n = int(1.15 * R)
    t = clock(n)
    u = [1.0, 0.95][i]
    near = np.exp(-0.5 * ((t - 0.46) / np.where(t < 0.46, 0.27, 0.17)) ** 2)
    beat = np.cumsum(9.0 + 8.0 * near) / R
    flap = (0.22 + 0.78 * (0.5 + 0.5 * np.cos(TAU * beat)) ** 1.8) * flicker(m, n, 20, 60, 0.35)
    wind = swoop(m, n, u * (190 + 560 * near) * 2 ** (-0.5 * np.clip((t - 0.46) / 0.3, 0, 1)), 0.55)
    hz = u * RE4 / 2 * 2 ** (0.45 * near - 0.25 * np.clip((t - 0.5) / 0.4, 0, 1))
    bow = sum(reed(m, n, hz * h, 0.010) * h**-0.35 for h in (2, 3, 4, 5, 6, 8, 10))
    out = 0.34 * wind * flap * near + 0.13 * bow / np.sqrt((bow**2).mean()) * near**0.7
    out += 0.36 * wire(n, u * RE4 / 2 * 2 ** (0.45 * near), 0.17, 3e-4, 0.14, 26, 0.30, 0.40, 3600)              # 몸을 던지는 순간 줄이 퉁 하고 놓인다
    return here(filt(out, 95, 4200, 2), 0.20, n, i)


def stare(_: int) -> np.ndarray:
    """타는 눈에 빛이 차오른다. 0.4초 동안 낮은 데서 두 옥타브를 미끄러져 올라가다 뚝 멎는다. 유리잔을 문지르는 소리라서 톱니로 감기는 저격수나 으르렁거리는 기계와 다르다.
    멎는 음은 우리 VEIL 의 맑은 음보다 반음 높아서 편하지 않다. 멎으면 쏜다."""
    n = int(0.62 * R)
    t = clock(n)
    k = np.clip(t / 0.40, 0, 1)
    hz = RE4 * 2 ** (1 / 12 + 2.0 * k**1.25)
    phase = TAU * np.cumsum(hz) / R
    rub = np.zeros(n)
    for r, g in ((1.0, 1.0), (2.32, 0.55), (4.25, 0.30), (6.63, 0.16)):                                       # 잔의 울림은 배음이 정수배가 아니다
        rub += g * (np.sin(r * phase) + 0.8 * np.sin(r * 1.011 * phase + 1.0)) / np.sqrt(1 + (r * hz / 5200) ** 4)
    on = db(-5 * (1 - k)) * np.minimum(t / 0.012, 1) * np.clip((0.408 - t) / 0.008, 0, 1)
    return here(filt(rub * on * (0.88 + 0.12 * np.sin(TAU * 17 * t)), 150, 7000, 2), 0.22, n, 1)


def plink(i: int) -> np.ndarray:
    """글자가 실에 하나씩 끌려 올라간다. 가는 줄을 손끝으로 뜯고, 그 줄이 당겨지며 온음을 미끄러져 올라간다. 부르는 쪽이 음을 정한다."""
    n = int(0.62 * R)
    t = clock(n)
    pull = 2 ** (2 / 12 * np.clip((t - 0.10) / 0.22, 0, 1) ** 1.5)
    out = wire(n, RE5 * pull * (1 + 0.006 * np.exp(-t / 0.03)), 0.155, 1.6e-4, [0.29, 0.26, 0.32][i], 12, 0.95, 0.70, 3800)
    out = out * np.minimum(t / 0.010, 1) + 0.05 * Made(1900 + i).noise(n, 900, 2600) * hump(t, 0.008, 0.006)      # 손끝의 살이 줄을 놓는다
    return here(filt(out, 240, 7000, 2), 0.16, n, i)


def farewell(_: int) -> np.ndarray:
    """마지막 실 한 가닥이 끊긴다. 톡 하고 끊어진 자리에서 맑은 음 하나가 나와 3초를 넘게 멀어진다. 실이 끊길 때마다 듣던 그 음이다."""
    m = Made(1910)
    n = int(3.60 * R)
    t = clock(n)
    snip = 0.16 * strike(m, n, [[1960, 0.010, 1.0], [2940, 0.008, 0.7], [4400, 0.005, 0.4]], 0.5)
    note = at_(bell(n, RE6, 0.95), 0.030, n) + 0.30 * at_(bell(n, RE5, 1.10), 0.030, n)
    out = here(snip + 0.75 * note, 0.42, n, 3, True)
    halo = air(n, RE5, 0.30, 0.95, 1911, 0.25) + 0.50 * air(n, RE6, 0.20, 0.85, 1912, 0.2)
    return out + 0.17 * halo


def hoist(i: int) -> np.ndarray:
    """천장의 권양기가 추를 감아올린다. 제동이 덜컥 풀리고, 톱니가 처음에는 드문드문 걸리다가 0.5초부터 따라라락 빠르게 물리고, 끝에서 철컥 잠긴다. 추가 들리는 때와 멎는 때가 소리에 있다."""
    m = Made(1920 + i)
    n = int(1.55 * R)
    t = clock(n)
    u = [1.0, 0.96][i]
    tooth = [[410, 0.026, 0.8], [690, 0.022, 1.0], [1130, 0.016, 0.9], [1870, 0.010, 0.7], [2950, 0.006, 0.4]]
    out = 1.00 * hinge(m, n, 330.0 * u, 0.050, 0.6)
    when = 0.150
    a = 0
    while when < 1.27:
        out += at_((0.55 if when < 0.48 else 0.60) * m.r.uniform(0.85, 1.0) * strike(m, int(0.10 * R), scale(tooth, u * (1.0 if a % 2 else 1.09)), 0.5), when, n)
        when += 0.120 if when < 0.48 else 0.0605 * m.r.uniform(0.96, 1.04)
        a += 1
    run = np.clip(later(t, 0.46) / 0.08, 0, 1) * np.clip((1.30 - t) / 0.03, 0, 1)
    out += 0.13 * motor(m, n, 58 + 22 * np.clip((t - 0.46) / 0.5, 0, 1), 1300) * run
    out += at_(0.85 * hinge(m, int(0.25 * R), 205.0 * u, 0.050, 0.8), 1.300, n)
    return here(filt(out, 110, 5200, 2), 0.18, n, i)


# ── 메뉴. 나무를 손톱으로 건드린 소리다. 방이 답하지 않는다 ─────────────

def knock(n: int, hz: float, fall: float) -> np.ndarray:
    """속이 찬 나무토막을 톡 친 소리. 건반과 달리 울림이 거의 없다."""
    t = clock(n)
    return (np.sin(TAU * hz * t) * np.exp(-t / fall) + 0.55 * np.sin(TAU * hz * 2.57 * t) * np.exp(-t / (fall * 0.45)) + 0.22 * np.sin(TAU * hz * 4.8 * t) * np.exp(-t / (fall * 0.25))) * np.minimum(t / 0.0009, 1)


def ui_focus(i: int) -> np.ndarray:
    """단추 위로 옮겨 갈 때. 손톱으로 나무를 살짝 건드린 만큼이다."""
    return knock(int(0.10 * R), (880.0, 784.0)[i], 0.0085)


def ui_confirm(_: int) -> np.ndarray:
    """골랐다. 낮은 나무토막에서 높은 나무토막으로 톡톡 올라간다."""
    n = int(0.30 * R)
    return 0.8 * knock(n, 523.0, 0.020) + at_(1.0 * knock(n, 784.0, 0.030), 0.058, n)


def ui_cancel(_: int) -> np.ndarray:
    """물렀다. 고른 소리를 거꾸로 내려온다."""
    n = int(0.30 * R)
    return 0.9 * knock(n, 698.0, 0.018) + at_(1.0 * knock(n, 440.0, 0.032), 0.062, n)


def ui_open(_: int) -> np.ndarray:
    """메뉴가 열린다. 나무토막 둘이 도록 울리고 서랍이 스윽 열린다."""
    n = int(0.40 * R)
    t = clock(n)
    out = 0.9 * knock(n, 392.0, 0.045) + at_(0.9 * knock(n, 587.0, 0.045), 0.050, n)
    return out + 0.22 * swoop(Made(1430), n, 900 * 2 ** (0.9 * np.clip(t / 0.16, 0, 1)), 0.35) * hump(t, 0.080, 0.045)


# 이름 -> [짓는 함수, 가짓수, 초당 kbit, 크기를 맞출 예전 소리(이름이 같으면 비운다)]
# 예전 소리 하나를 여러 자리에서 빌려 쓰던 것은 자리의 이름(SfxPlayer.play 의 cue)으로 갈라 짓는다. 그때 넷째 칸이 빌려 쓰던 소리다
CUES: dict = {
    "bullet_fire": [shot, 4, 128, ""],
    "enemy_patrol_fire": [guard_shot, 3, 64, ""],
    "enemy_sniper_fire": [rifle, 2, 96, ""],
    "bullet_impact_wall": [wall, 4, 72, ""],
    "bullet_impact_enemy": [hit, 4, 64, ""],
    "enemy_hurt": [plate, 3, 72, ""],
    "bullet_deflect_shield": [shield, 3, 64, ""],
    "enemy_death": [kill, 3, 64, ""],
    "body_fall": [body, 3, 56, ""],
    "shell_fall": [husk, 2, 64, ""],
    "cover_break": [crumble, 2, 64, ""],
    "lamp_break": [shatter, 2, 72, ""],
    "bomb_explode": [boom, 3, 96, ""],
    "enemy_bomber_explode": [burst, 2, 96, ""],
    "player_step": [step, 6, 64, ""],
    "player_jump": [jump, 3, 56, ""],
    "player_jump_air": [hop, 2, 56, "player_jump"],
    "player_land": [land, 3, 56, ""],
    "player_dash": [dash, 3, 96, ""],
    "near_dodge": [dodge, 1, 96, ""],
    "skill_active_use": [toss, 2, 64, ""],
    "enemy_grenade_throw": [lob, 2, 56, ""],
    "bomb_throw": [pop, 2, 56, ""],
    "enemy_drone_drop": [release, 2, 56, ""],
    "player_hurt": [hurt, 3, 64, ""],
    "player_death": [down, 1, 64, ""],
    "xp_collect": [orb, 4, 56, ""],
    "heal_shard": [shard, 1, 56, ""],
    "hp_collect": [heal, 1, 72, ""],
    "levelup": [level, 1, 88, ""],
    "skill_pick": [pick, 1, 80, ""],
    "stage_clear_chime": [clear, 1, 80, ""],
    "challenge_clear": [solved, 1, 80, ""],
    "enemy_notice": [notice, 1, 56, ""],
    "enemy_sniper_charge": [functools.partial(aim, "AIM_TIME"), 1, 80, ""],
    "sniper_quick": [functools.partial(aim, "ELITE_AIM_TIME"), 1, 80, "enemy_sniper_charge"],
    "sniper_nest": [functools.partial(aim, "NEST_AIM_TIME"), 1, 80, "enemy_sniper_charge"],
    "boss_windup": [windup, 1, 56, "enemy_sniper_charge"],
    "boss_lock": [locked, 1, 56, "light_clunk"],
    "enemy_call": [call, 1, 56, "enemy_sniper_charge"],
    "boss_alert_text": [horn, 1, 56, ""],
    "beam_near": [lamp, 1, 56, ""],
    "spike_hit": [spike, 2, 64, ""],
    "spike_rise": [blade, 1, 64, "spike_hit"],
    "arc_hit": [arc, 3, 72, "spike_hit"],
    "steam_hit": [steam, 2, 64, "spike_hit"],
    "water_hit": [splash, 2, 56, "spike_hit"],
    "drip_hit": [drip, 3, 56, "spike_hit"],
    "fire_hit": [flame, 2, 64, "spike_hit"],
    "rock_hit": [rock, 2, 56, "spike_hit"],
    "jet": [jet, 1, 56, "hatch_open"],
    "boss_steam": [vent, 1, 56, "hatch_open"],
    "hatch_open": [door, 1, 64, ""],
    "gate_unlock": [bolt, 1, 64, ""],
    "plate_step_inactive": [plate_off, 1, 56, ""],
    "plate_step_active": [plate_on, 1, 56, ""],
    "light_clunk": [switch, 1, 56, ""],
    "power_cut": [outage, 1, 56, ""],
    "platform_gone": [gone, 1, 56, ""],
    "boss_hurt": [hull, 2, 56, ""],
    "boss_missile_launch": [rocket, 2, 56, ""],
    "boss_dash": [rush, 2, 56, "boss_missile_launch"],
    "boss_slam": [slam, 2, 64, "bomb_explode"],
    "collapse": [fallin, 2, 56, "bomb_explode"],
    "lock_break": [freed, 1, 64, "gate_unlock"],
    "boss_phase_change": [shift, 1, 64, ""],
    "boss_death": [wreck, 1, 64, ""],
    "boss_stall": [stall, 1, 48, "hatch_open"],
    "blast_layer": [clang, 1, 64, "hatch_open"],
    "envelope": [paper, 1, 64, "hatch_open"],
    "ui_focus": [ui_focus, 2, 56, ""],
    "ui_confirm": [ui_confirm, 1, 56, ""],
    "ui_cancel": [ui_cancel, 1, 56, ""],
    "ui_pause_open": [ui_open, 1, 56, ""],
    "thread_tug": [tug, 3, 64, ""],
    "thread_hit": [ping, 3, 64, ""],
    "thread_cut": [cut, 2, 96, ""],
    "thread_line": [strung, 2, 64, ""],
    "thread_burn": [sear, 2, 72, ""],
    "hand_slam": [slab, 3, 64, ""],
    "hand_break": [smash, 2, 64, ""],
    "mask_crack": [crack, 2, 72, ""],
    "head_fall": [drape, 1, 64, ""],
    "head_swoop": [glide, 2, 64, ""],
    "eye_gaze": [stare, 1, 64, ""],
    "letter_pluck": [plink, 3, 56, ""],
    "last_thread": [farewell, 1, 88, ""],
    "weight_hoist": [hoist, 2, 56, ""],
}
# 최종 보스전에서만 나는 소리(실). 예전 소리 한 벌에는 이것들이 없다. 이름마다 [대신할 예전 소리, 더하는 dB, 곱하는 높이] 를 적는다.
# 예전 소리로 들을 때와 묶음을 아직 받지 못했을 때는 그것이 나고, 새 소리의 크기도 그것이 그 자리에서 들리던 크기에 맞춘다. 그래서 부르는 쪽은 dB 를 적지 않아도 된다
STAND = {
    "thread_tug": ["lever_pull", -2.0, 1.25],
    "thread_hit": ["bullet_impact_enemy", 1.0, 1.2],
    "thread_cut": ["skill_active_use", 2.0, 1.3],
    "thread_line": ["boss_sweep", -6.0, 1.3],
    "thread_burn": ["beam_near", -2.0, 1.6],
    "hand_slam": ["bomb_explode", -7.0, 1.1],
    "hand_break": ["cover_break", 2.0, 0.8],
    "mask_crack": ["cover_break", -3.0, 0.7],
    "head_fall": ["bomb_explode", -1.0, 0.7],
    "head_swoop": ["boss_missile_launch", -5.0, 1.3],
    "eye_gaze": ["enemy_sniper_charge", -2.0, 1.6],
    "letter_pluck": ["xp_collect", 8.0, 0.8],
    "last_thread": ["skill_active_use", -8.0, 0.9],
    "weight_hoist": ["shutter", 5.0, 1.2],
}
# 같은 소리를 함께 쓰는 다른 자리의 이름. 묶음에는 한 번만 넣는다
SHARE = {"rumble": "collapse"}
# 화면 안의 자리에서 나는 소리. AudioStreamPlayer2D 는 가운데에서 두 귀에 절반씩 보내므로 6dB 작다
PLACED = {"bullet_impact_enemy", "bullet_impact_wall", "bullet_deflect_shield", "enemy_hurt", "enemy_death", "body_fall", "bomb_explode", "enemy_bomber_explode",
          "enemy_patrol_fire", "enemy_sniper_charge", "enemy_sniper_fire", "enemy_notice", "cover_break", "lamp_break", "enemy_grenade_throw", "bomb_throw",
          "enemy_drone_drop", "spike_hit", "boss_hurt", "boss_missile_launch", "boss_phase_change", "boss_death", "shell_fall", "beam_near", "platform_gone",
          "boss_lock", "thread_tug", "thread_hit", "thread_cut", "hand_slam", "hand_break", "head_fall", "head_swoop", "eye_gaze", "weight_hoist"}
# 띠의 힘은 이만큼(dB)까지 더 쓴다. 힘이 좁은 음역에 모인 소리는 같은 힘이라도 작게 들린다. 귀가 띠마다의 크기를 더해서 듣기 때문이다.
# 그래서 부딪히는 잡음을 물건이 우는 소리로 바꾸면 힘을 더 줘야 예전만큼 들린다. 들리는 크기(over 와 alone)는 그대로 지킨다
NEAR = 6.0
ALONE = 4.0                         # 홀로 들을 때의 크기는 이만큼(phon) 넘게 키우지 않는다
# 홀로 들을 때 더 커져도 되는 것
WEIGHTY = {"bomb_explode": 6.0, "hand_slam": 6.0, "head_fall": 6.0}     # 예전 폭발은 힘의 83%가 150Hz 아래에 있어서 홀로 들으면 총보다 작았다. 뒤의 둘은 그것을 빌려 쓰던 자리다
# 게임에서 나는 봉우리의 천장(dB). 이보다 높으면 꼭대기만 눌러 낮추고 크기를 다시 맞춘다.
# 세 갈래로 쏘는 총은 한 프레임에 셋이 벽이나 적에 맞아서 봉우리도 셋이 겹친다. 그런 소리(SPRAY)는 천장을 더 낮춘다.
ONCE, THRICE = -6.0, -10.0
SPRAY = {"bullet_impact_wall", "bullet_impact_enemy", "bullet_deflect_shield", "enemy_hurt"}
# 띠의 힘을 더 키워도 되는 것(dB). 까닭을 함께 적는다
LOUDER = {
    "ui_focus": [12.0, "예전 것은 거의 5kHz 위의 바스락거림뿐이라 띠의 힘으로는 견줄 수 없다"],
    "eye_gaze": [9.0, "음 하나로 좁아서 같은 힘으로는 곡에 묻힌다"],
    "hand_slam": [9.0, "예전 폭발의 힘은 거의 150Hz 아래에 있어서 띠의 힘으로는 견줄 수 없다"],
    "bullet_impact_enemy": [10.0, "좁은 데서 우는 무른 소리라 띠의 힘을 더 줘야 예전만큼 들린다. 적에게 맞은 소리가 벽에 맞은 소리보다 작으면 맞혔는지 알 수 없다"],
    "enemy_hurt": [10.0, "위와 같다"],
}
# 곡 위에서 예전과 다르게 도드라져야 하는 것(배). 1보다 작으면 예전보다 작게 들리도록 맞춘다. 까닭을 함께 적는다.
# 예전 소리끼리의 크기 차례에도 틀린 데가 있었다. 맞힌 것보다 빗나간 것이 크고, 폭발보다 던지는 것이 컸다. 하나하나를 예전 크기에 맞추기만 하면 그 차례까지 물려받는다
ROOMY = {
    "bullet_impact_wall": [0.70, "빗나간 총알이 맞힌 총알보다 3phon 컸다. 벽에 맞는 소리는 싸우는 내내 나므로 가장 작아야 한다"],
    "enemy_death": [1.20, "쓰러뜨린 한 발이 그냥 맞힌 한 발보다 또렷해야 한다"],
    "bullet_deflect_shield": [0.85, "연달아 쏘는 동안 계속 난다. 예전 것은 요원의 총보다도 컸다"],
    "player_jump": [0.50, "걸음과 착지보다 15phon 이나 커서, 한 판에 수백 번 뛰는 동안 가장 귀에 걸리는 소리였다"],
    "player_jump_air": [0.50, "위와 같다"],
    "skill_active_use": [0.65, "던지는 소리가 그것이 터지는 소리보다 컸다. 예전에는 작아서 들리지 않는다는 말을 들었으므로 이보다 더 줄이지는 않는다. 그때 것은 힘의 87%가 150Hz 아래에 있었고 이것은 거의 없다"],
    "enemy_sniper_charge": [0.90, "음이 하나로 좁아져서 같은 크기면 더 귀를 찌른다"],
    "sniper_quick": [0.90, "위와 같다"],
    "sniper_nest": [0.90, "위와 같다"],
    "enemy_sniper_fire": [0.90, "갈라지는 앞머리가 예전 것보다 높이 있어서 같은 크기면 더 날카롭다"],
    "bomb_explode": [1.7, "낮은 울림뿐이던 것에 가운데 음역이 생겨 곡 위로 올라온다. 띠의 힘은 예전과 같다. 예전 폭발은 요원의 총보다 작게 들렸다"],
    "enemy_notice": [1.35, "예전 것은 싸우는 중에 총소리에 묻혀 0.2초 뒤에야 들렸다. 알아챈 것을 모르면 피할 수 없다"],
    "xp_collect": [1.25, "음이 하나로 좁아져서 같은 크기로는 총성 사이에서 사라진다"],
    "heal_shard": [1.25, "위와 같다"],
    "hand_slam": [1.7, "폭발과 같은 배만큼 올린다. 빌려 쓰던 예전 폭발은 작은 스피커에서 거의 들리지 않아서, 줄을 당기는 소리보다 10phon 이나 작았다"],
    "head_fall": [1.7, "위와 같다"],
    "thread_cut": [1.3, "최종 보스전에서 요원이 해낸 일을 알리는 소리다. 다른 무엇보다 또렷해야 한다"],
}
# 게임이 늘 높이를 바꿔 트는 소리와 그 배. 들리는 크기는 바꾼 뒤의 것으로 맞춘다
BENT = {"collapse": 0.66, "boss_lock": 1.35}
# 천천히 차오르는 것이 뜻인 소리. 그 밖의 것은 나야 할 순간에 바로 커져야 한다
SWELL = {"enemy_sniper_charge", "sniper_quick", "sniper_nest", "boss_windup", "spike_rise", "jet", "boss_steam", "platform_gone", "boss_missile_launch", "boss_dash", "thread_tug", "thread_line", "head_swoop", "eye_gaze"}
# 스스로 끝을 맺는 소리. 멎는 때에 뜻이 있어서 끝을 더 줄이지 않는다
ENDS = {"enemy_sniper_charge", "sniper_quick", "sniper_nest"}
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


def lent(name: str) -> list:
    """name 이 갈아 끼울 예전 소리와, 그 자리에서 더하던 dB 와 높이"""
    return STAND.get(name) or [CUES[name][3] or name if name in CUES else name, 0.0, 1.0]


def in_game(name: str) -> float:
    """SfxPlayer 가 이 자리의 소리에 더하는 크기(dB). 자리가 있는 소리는 두 귀에 나뉘는 몫까지 친다."""
    like = lent(name)[0]
    return sfx_level.BASE + sfx_level.offsets().get(like, 0.0) - (6.0 if name in PLACED or (like in PLACED and name not in STAND) else 0.0)


def weigh(x: np.ndarray, gain: float) -> dict:
    """게임에서의 크기로 잰다. band 는 sfx_level.py 와 같은 잣대(150~8000Hz 의 가장 센 50ms)이고 BASE 를 빼고 적는다.
    alone 은 홀로 들을 때의 크기(phon), over 는 곡 위에서 도드라지는 만큼(손)이다."""
    y = x * db(gain)
    return {"band": ns.loud(y) - sfx_level.BASE, "alone": ear.both(y), "over": SONG[0].above(y), "peak": 20 * np.log10(np.abs(y).max() + 1e-9)}


def bent(x: np.ndarray, high: float) -> np.ndarray:
    """높이를 high 배로 트는 모양. 그만큼 짧아지거나 길어진다."""
    if high == 1.0:
        return x
    at, was = np.arange(0, len(x) - 1, high), np.arange(len(x))
    return np.interp(at, was, x) if x.ndim == 1 else np.stack([np.interp(at, was, c) for c in x.T], 1)


def slowed(x: np.ndarray, name: str) -> np.ndarray:
    """게임이 늘 높이를 바꿔 트는 소리(BENT)는 그렇게 튼 모양으로 돌려준다."""
    return bent(x, BENT.get(name, 1.0))


def old_takes(name: str) -> list[np.ndarray]:
    """name 이 갈아 끼울 예전 소리들. 그 자리에서 나던 높이와 dB 로 돌려준다. in_game 은 아직 더하지 않은 것이다."""
    like, up, high = lent(name)
    return [bent(slowed(ears(p), name), high) * db(up) for p in old_files(like)]


def old_size(name: str) -> dict:
    """그 크기. 여럿이면 평균이다."""
    got = [weigh(x, in_game(name)) for x in old_takes(name)]
    return {k: float(np.mean([g[k] for g in got])) for k in got[0]}


def fit(x: np.ndarray, name: str, was: dict) -> float:
    """게임에서 들리는 크기를 예전 것에 맞추는 dB. 곡 위에서 도드라지는 만큼을 맞추되, 띠의 힘과 홀로 들을 때의 크기는 정한 폭 넘게 키우지 않는다.
    곡 없이 잰 크기로만 맞추면, 곡과 음역이 겹치는 소리는 게임에서 묻히고 높은 소리만 살아남는다."""
    goal = was["over"] * ROOMY.get(name, [1.0])[0]
    top = was["band"] + LOUDER.get(name, [NEAR])[0] - weigh(x, in_game(name))["band"]
    lo, hi = top - 32.0, top
    fits = lambda g: (lambda now: now["over"] <= goal and now["alone"] <= was["alone"] + WEIGHTY.get(name, ALONE))(weigh(x, in_game(name) + g))
    if fits(top):
        return top
    for _ in range(9):
        mid = (lo + hi) / 2
        lo, hi = (mid, hi) if fits(mid) else (lo, mid)
    return lo


def make(name: str, i: int) -> np.ndarray:
    x = CUES[name][0](i)
    loud = np.abs(x) if x.ndim == 1 else np.abs(x).max(1)
    x = x[: min(max(int(np.where(loud > 0.012 * loud.max())[0][-1] * 1.04), int(0.10 * R)), len(x))]      # 들리지 않는 뒤쪽은 받는 크기만 늘린다
    k = int(0.02 * R) if name in ENDS else int(len(x) * 0.35)      # 울림이 뚝 끊기지 않게 끝을 줄인다
    x[-k:] = (x[-k:].T * np.cos(np.linspace(0, np.pi / 2, k)) ** 2).T
    return x / np.abs(x).max() * 0.90


def pressed(x: np.ndarray, over: float) -> np.ndarray:
    """봉우리만 over dB 만큼 눌러 낮춘다. 봉우리의 0.6배 아래는 건드리지 않으므로 소리의 모양은 그대로이다."""
    big = np.abs(x).max()
    top = big * db(-over)
    knee = 0.6 * top
    a = np.abs(x)
    return np.sign(x) * np.where(a <= knee, a, knee + (top - knee) * np.tanh((a - knee) / (top - knee)))


def build(keep: Path | None) -> dict:
    jobs = [(name, i) for name, c in CUES.items() for i in range(c[1])]
    with ThreadPoolExecutor(8) as ex:
        was = dict(ex.map(lambda k: (k, old_size(k)), CUES))

    def one(job: tuple) -> tuple[bytes, float]:
        name, i = job
        x = make(name, i)
        ch = 1 if x.ndim == 1 else 2
        with tempfile.TemporaryDirectory() as td:
            for k in range(4):
                p = Path(td) / f"{k}.mp3"                      # 푼 소리를 길로 기억해 두므로(ears) 다시 지을 때마다 이름을 바꾼다
                ns.mp3(x, p, ch, R, CUES[name][2])
                back = ears(p)
                gain = fit(slowed(back, name), name, was[name])
                over = 20 * np.log10(np.abs(back).max()) + gain + in_game(name) - (THRICE if name in SPRAY else ONCE)
                if over <= 0.0:
                    break
                x = pressed(x, over + 0.6)                     # 누른 만큼 크기를 다시 맞추면 봉우리가 조금 올라오므로 넉넉히 누른다
                x = x / np.abs(x).max() * 0.90
            if keep:
                ns.wav(keep / f"{name}{i + 1}.wav", x)
            return p.read_bytes(), gain

    with ThreadPoolExecutor(6) as ex:
        parts = list(ex.map(one, jobs))
    table: dict = {}
    blob = {pack: b"" for pack in OUT}
    for (name, _), (raw, gain) in zip(jobs, parts):
        table.setdefault(name, []).append([len(blob[pack_of(name)]), len(raw), round(gain, 1)])
        blob[pack_of(name)] += raw
    for pack, p in OUT.items():
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_bytes(blob[pack])
    return table | {a: table[b] for a, b in SHARE.items()}


def pack_of(name: str) -> str:
    return "day_thread" if name in STAND else "day_fx"


def write_table(table: dict) -> None:
    rows = "\n".join('\t"%s": {\n%s\n\t},' % (pack, "\n".join('\t\t"%s": [%s],' % (k, ", ".join("[%d, %d, %.1f]" % tuple(v) for v in vs)) for k, vs in table.items() if pack_of(k) == pack)) for pack in OUT)
    likes = "\n".join('\t"%s": "%s",' % (k, CUES[SHARE.get(k, k)][3]) for k in table if CUES[SHARE.get(k, k)][3])
    stands = "\n".join('\t"%s": ["%s", %.1f, %.2f],' % (k, *v) for k, v in STAND.items())
    TABLE.write_text(f'''class_name DayCues
extends RefCounted

# 밝은 방의 효과음 표. tools/sfx_day.py 가 쓴다. 손으로 고치지 않는다.
# 묶음(assets/bgm/day/)마다, 소리마다 [시작 바이트, 바이트 수, 예전 소리와 크기를 맞추는 dB] 들이다. 여럿이면 번갈아 튼다.
# day_fx 는 게임이 켜진 뒤에 받고, day_thread 는 최종 보스전이 시작될 때 받는다.

const BYTES: Dictionary = {{{", ".join('"%s": %d' % (pack, p.stat().st_size) for pack, p in OUT.items())}}}          # 묶음의 크기. 받은 것이 이와 다르면 표와 짝이 맞지 않는 다른 판의 파일이다
const MARK: Dictionary = {{{", ".join('"%s": "%s"' % (pack, ns.mark(p)) for pack, p in OUT.items())}}}          # 묶음의 내용으로 지은 글자. 받는 주소에 붙여서, 소리를 고치면 브라우저가 쥐고 있던 것을 쓰지 않게 한다
const PACK: Dictionary = {{
{rows}
}}
# 다른 소리를 빌려 쓰던 자리의 이름(SfxPlayer.play 의 cue)과 빌려 쓰던 소리. 그 둘이 함께 올 때 제 소리를 튼다.
const LIKE: Dictionary = {{
{likes}
}}
# 예전 소리 한 벌에는 없는 소리. 예전 소리로 들을 때와 묶음을 아직 받지 못했을 때는 [예전 소리, 더하는 dB, 곱하는 높이] 로 대신한다.
const STAND: Dictionary = {{
{stands}
}}
''', encoding="utf-8", newline="\n")


def read_table() -> dict:
    src = re.search(r"const PACK: Dictionary = \{(.*?)\n\}", TABLE.read_text(encoding="utf-8"), re.S)[1]
    out: dict = {}
    for name, body_ in re.findall(r'^\t+"(\w+)": \[(.*)\],$', src, re.M):
        out[name] = [[int(a), int(b), float(c)] for a, b, c in re.findall(r"\[(\d+), (\d+), (-?[\d.]+)\]", body_)]
    return out


def takes(table: dict) -> dict:
    """묶음을 표대로 잘라 되푼다. 이름 -> 두 줄짜리 소리들. 크기는 맞추는 dB 를 곱한 뒤의 것이다."""
    blob = {pack: p.read_bytes() for pack, p in OUT.items()}

    def one(name: str, cut_: list) -> np.ndarray:
        with tempfile.TemporaryDirectory() as td:
            p = Path(td) / "a.mp3"
            p.write_bytes(blob[pack_of(name)][cut_[0]:cut_[0] + cut_[1]])
            return ears(p) * db(cut_[2])

    jobs = [(name, c) for name, cuts in table.items() for c in cuts]
    with ThreadPoolExecutor(8) as ex:
        got = list(ex.map(lambda j: one(*j), jobs))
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
    size = {pack: p.stat().st_size for pack, p in OUT.items()}
    bad = 0
    for pack, big in size.items():
        ends = max(c[0] + c[1] for k, v in table.items() for c in v if pack_of(k) == pack)
        if big > LIMIT[pack] or ends != big or set(table) != set(CUES) | set(SHARE) or f'"{pack}": "{ns.mark(OUT[pack])}"' not in TABLE.read_text(encoding="utf-8"):
            print("        %s 가 표와 다르거나 %d 바이트를 넘는다(%d 바이트). python tools/sfx_day.py 로 다시 짓고 --import 한다" % (OUT[pack].name, LIMIT[pack], big))
            return 1
    new = {k: [slowed(x, k) for x in xs] for k, xs in takes(table).items() if k not in SHARE}
    if show:
        print("%-22s %22s   %21s   %22s   %12s %13s %13s %13s %13s" % ("", "띠의 힘(dB)", "홀로 들을 때(phon)", "곡 위에서(손)", "날카로움", "앞머리(ms)", "꼬리(ms)", "150Hz 아래", "작은 스피커"))
    with ThreadPoolExecutor(8) as ex:
        sizes = dict(ex.map(lambda k: (k, (old_size(k), [weigh(x, in_game(k)) for x in new[k]])), new))
    for name, xs in new.items():
        files = old_takes(name)
        was, now = sizes[name]
        band, alone, over = (float(np.mean([v[k] for v in now])) for k in ("band", "alone", "over"))
        times = over / was["over"] / ROOMY.get(name, [1.0])[0]
        why = []
        if band > was["band"] + LOUDER.get(name, [NEAR])[0] + 0.3:
            why.append("띠의 힘이 예전보다 %.1f dB 크다" % (band - was["band"]))
        if times > 1.15 or alone > was["alone"] + WEIGHTY.get(name, ALONE) + 1.0:
            why.append("예전보다 크다(곡 위에서 %.2f배, 홀로 들을 때 %+.1f phon)" % (times, alone - was["alone"]))
        if times < 0.80 and name not in SOFTER:
            why.append("곡에 묻힌다(예전의 %.2f배)" % times)
        if max(v["alone"] for v in now) - min(v["alone"] for v in now) > 2.5:
            why.append("변주끼리 크기가 %.1f phon 다르다" % (max(v["alone"] for v in now) - min(v["alone"] for v in now)))
        if max(v["peak"] for v in now) > (THRICE if name in SPRAY else ONCE) + 0.5:
            why.append("봉우리가 %.1f dB 라 다른 소리와 겹치면 찌그러진다" % max(v["peak"] for v in now))
        if max(sfx_level.weigh(x.mean(1))["rumble"] for x in xs) > sfx_level.RUMBLE:
            why.append("힘이 30Hz 아래에 몰렸다")
        if max(shape(x)["rise"] for x in xs) > 60 and name not in SWELL:
            why.append("앞머리가 늦다")
        if isinstance(CUES[name][0], functools.partial) and CUES[name][0].args[0] in aims():
            e = np.abs(xs[0]).max(1)[: len(xs[0]) // 441 * 441].reshape(-1, 441).max(1)
            ends = (np.where(e > 0.25 * e.max())[0][-1] + 1) / 100
            if abs(ends - aims()[CUES[name][0].args[0]]) > 0.06:
                why.append("쏘는 때는 %.2f초인데 겨누는 소리가 %.2f초에 멎는다. 다시 지어야 한다" % (aims()[CUES[name][0].args[0]], ends))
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
        print("[sfx_day] 소리 %d가지 %d개, %s, 고칠 것 %d개" % (len(new), sum(map(len, new.values())), ", ".join("%s %dKB" % (OUT[pack].name, big // 1024) for pack, big in size.items()), bad))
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
        raw = subprocess.run(["ffmpeg", "-v", "error", "-ss", str(job[1]), "-t", "2.4", "-i", str(ROOT / "assets" / "bgm" / f"{job[0]}.mp3"), "-ac", "2", "-ar", str(R), "-f", "f32le", "-"],
                             capture_output=True, check=True).stdout
        return np.frombuffer(raw, "<f4").reshape(-1, 2).astype(float) * db(SONGS[job[0]])
    with ThreadPoolExecutor(9) as ex:
        SONG.append(ear.Song(list(ex.map(cut, [(k, sec) for k in SONGS for sec in AT]))))


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
