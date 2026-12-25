"""최종 보스전에서만 나는 소리를 짓는다. 묶는 일은 sfx_day.py 가 한다(docs/design/sfx_map.md 의 "최종 보스전의 실" 절)."""

import numpy as np

from night_sound import R, TAU, Made, at_, db, drop, filt
from sfx_kit import RE4, RE5, RE6, SOL3, SOL4, SOL5, air, clock, crackle, flicker, here, hinge, hump, later, mass, metal, motor, one_, push, reed, strike, scale, swarm, swoop, voice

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
    """천장 레일에 매달린 정비용 팔의 쇠집게가 바닥을 찍는다. 집게가 쾅 하고 쇠 바닥을 물면, 늘어나 있던 기둥의 마디 셋이 그 위로 덜컹, 덜컹, 덜컹 차례로 내려앉고 기둥 전체가 드응 하고 운다.
    뒤따르는 세 마디가 이 소리의 얼굴이다. 큰 것이 내려앉는 소리(boss_slam)에도, 접속함을 때리는 소리(box_loose)에도 그런 걸음이 없다."""
    m = Made(1860 + i)
    n = int(1.30 * R)
    u = [1.0, 0.97, 0.985][i]
    jaw = one_(metal(m, n, 233, 430.0, 12, 0.10, 5.0, 0.10, 0.45, u)) + 0.55 * one_(hinge(m, n, 190.0 * u, 0.050, 0.8))
    out = push(jaw + 0.6 * one_(drop(n, 150 * u, 66 * u, 26, 15.0)), 1.4)
    for a, (sec, g, v) in enumerate(((0.150, 0.85, 1.3), (0.285, 0.72, 1.6), (0.400, 0.58, 2.0))):
        k = int(0.4 * R)
        out += at_(g * one_(one_(metal(m, k, 236, 210.0 * v, 9, 0.06, 5.0, 0.0, 0.4, u)) + 0.6 * one_(hinge(m, k, 150.0 * v, 0.042, 0.8))), sec + 0.004 * i * a, n)
    out += 0.70 * one_(strike(m, n, [[139.5 * u, 0.40, 1.0], [226 * u, 0.32, 0.8], [341 * u, 0.26, 0.6]], 4.0))
    return here(filt(out, 60, 7500, 2), 0.18, n, i)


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


# 묶음 -> 이름 -> [짓는 함수, 가짓수, 초당 kbit, ""]
PACKS: dict = {"day_thread": {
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
}}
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
# 아래는 sfx_day.py 의 같은 이름의 표에 더해진다. 뜻도 거기에 적혀 있다
PLACED = {"thread_tug", "thread_hit", "thread_cut", "hand_slam", "hand_break", "head_fall", "head_swoop", "eye_gaze", "weight_hoist"}
WEIGHTY = {"hand_slam": 6.0, "head_fall": 6.0}
LOUDER = {
    "eye_gaze": [9.0, "음 하나로 좁아서 같은 힘으로는 곡에 묻힌다"],
    "hand_slam": [9.0, "예전 폭발의 힘은 거의 150Hz 아래에 있어서 띠의 힘으로는 견줄 수 없다"],
}
ROOMY = {
    "hand_slam": [1.7, "폭발과 같은 배만큼 올린다. 빌려 쓰던 예전 폭발은 작은 스피커에서 거의 들리지 않아서, 줄을 당기는 소리보다 10phon 이나 작았다"],
    "head_fall": [1.7, "위와 같다"],
    "thread_cut": [1.3, "최종 보스전에서 요원이 해낸 일을 알리는 소리다. 다른 무엇보다 또렷해야 한다"],
}
SWELL = {"thread_tug", "thread_line", "head_swoop", "eye_gaze"}
