"""효과음을 짓는 재료. sfx_day.py(밝은 방), sfx_cut.py(끊고 잇기), sfx_final.py(최종 보스전)가 함께 쓴다.

소리를 하나도 받아 오지 않고 numpy 로 짓는다. 어느 재료를 어느 소리에 쓸 수 있는지는 docs/design/sfx_map.md 가 정한다.
특히 blast 와 fan 은 총에만 쓴다. 넓은 잡음이 확 터졌다가 바로 사라지는 모양은 무엇에 써도 총소리로 들린다.
"""

import numpy as np

import night_sound as ns
from night_sound import R, SFX, TAU, Made, at_, conv, drop, filt

DRY: list[np.ndarray] = []          # 방의 답 넷. open_rooms 가 채운다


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


def later(t: np.ndarray, sec: float) -> np.ndarray:
    """sec 초 뒤에야 흐르기 시작하는 시계"""
    return np.maximum(t - sec, 0)


def one_(x: np.ndarray) -> np.ndarray:
    return x / (np.abs(x).max() + 1e-9)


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


def open_rooms() -> None:
    """어두운 방과 같은 콘크리트 방이다. 불이 켜진 방은 물건이 많아 덜 울리므로 뒤를 빨리 줄인다."""
    for s in range(4):
        ir = ns.room(700 + s, 0.8)
        DRY.append(ir * np.exp(-clock(len(ir)) * 11.0)[:, None])
