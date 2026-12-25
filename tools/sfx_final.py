"""최종 보스전에서만 나는 소리를 짓는다. 묶는 일은 sfx_day.py 가 한다.

옛 VEIL 은 시설의 제어 케이블에 매인 해진 두건이고, 천장 레일을 타는 정비용 팔 둘로 그 케이블을 잡아채 장치를 부린다(docs/design/final_boss.md).
그래서 소리도 네 가지 재료로 짓는다. 굵은 고무 케이블과 그 속을 흐르는 보랏빛, 장치에 꽂힌 쇠 플러그, 무거운 정비용 팔, 큰 천이다.
케이블 속의 울림은 지하철 시험판과 같은 함수(violet, cyan)로 짓는다. 같은 케이블이고, 쥐고 있는 두 VEIL 도 같기 때문이다.
왜 이렇게 지었는지는 docs/design/sfx_map.md 의 "최종 보스전의 케이블" 절에 있다.
"""

import numpy as np

from night_sound import R, TAU, Made, at_, db, drop, filt
from sfx_cut import cyan, sing, violet
from sfx_kit import (RE4, RE5, SOL3, SOL4, SOL5, air, arcs, clock, crackle, flicker, gate, groan, here, hinge, hump, later, mass, metal, motor, one_, push, scale, strike, swarm, swoop, thud)

# ── 재료 ────────────────────────────────────────────────────

def rubber(m: Made, n: int, rate: np.ndarray, hz: np.ndarray, soft: float = 0.9) -> np.ndarray:
    """굵은 고무가 버티다가 조금씩 미끄러지는 소리. 1초에 rate 번 미끄러지고, 그때마다 hz 의 높이로 둔하게 뿌득 한다.
    고무는 높은 소리를 먹어서 쇠줄처럼 울지 않는다. 뿌득거림이 촘촘해지는 것으로 팽팽해지는 만큼을 들려준다."""
    k = int(0.05 * R)
    out = np.zeros(n + k)
    when = 0.003
    while when < n / R - 0.001:
        i = int(when * R)
        f = float(hz[i])
        out[i:i + k] += m.r.uniform(0.45, 1.0) * strike(m, k, [[f, 0.0080, 1.0], [f * 1.53, 0.0065, 0.9], [f * 2.31, 0.0048, 0.75], [f * 3.62, 0.0030, 0.5]], soft)
        when += m.r.uniform(0.72, 1.28) / float(rate[i])
    return one_(out[:n])


def taut(m: Made, n: int, base: float) -> np.ndarray:
    """늘어져 있던 굵은 케이블이 당겨져 텅 하고 버틴다. 무거운 고무라서 줄처럼 오래 울지 않고, 두어 번 출렁인 다음 끝에 달린 쇠고리가 달그락거린다."""
    t = clock(n)
    phase = TAU * np.cumsum(base * (1 + 0.30 * np.exp(-t / 0.016))) / R
    body = sum(h**-0.20 * np.sin(h * phase + 0.8 * h) * np.exp(-t * h**0.70 / 0.120) for h in range(1, 15))
    out = one_(body * np.minimum(t / 0.0016, 1))
    ring = [[905, 0.030, 0.8], [1370, 0.034, 1.0], [2140, 0.020, 0.7], [3260, 0.011, 0.4]]
    for sec, g in ((0.004, 0.62), (0.040, 0.52), (0.070, 0.38), (0.094, 0.24)):
        out += at_(g * one_(strike(m, int(0.12 * R), scale(ring, m.r.uniform(0.97, 1.03)), 0.4)), sec, n)
    return out


def dying(m: Made, n: int, ours: bool, steps: tuple, top: float) -> np.ndarray:
    """끊어진 심에서 전기가 붙었다 떨어지며 죽어 간다. steps 는 [때, 크기] 들이고, 붙을 때마다 울림이 낮아지고 성겨진다."""
    out = np.zeros(n)
    for a, (sec, g) in enumerate(steps):
        q = int(0.075 * R)
        tq = clock(q)
        hz = top * 2 ** (-0.40 * a - 1.2 * tq)
        tone = cyan(q, hz, a) if ours else violet(q, hz, 2300)
        bite = arcs(m, q, 260, 1500, 7000, 0.2) * np.exp(-tq / 0.010)
        out += at_(g * (tone * gate(tq, 0.003, (0.016 if ours else 0.012) + 0.002 * a) + (0.30 if ours else 0.62) * bite), sec, n)
    return out


# ── 케이블 ──────────────────────────────────────────────────

def tug(i: int) -> np.ndarray:
    """팔이 케이블을 잡아챈다. 쇠집게가 고무를 철컥 물고, 케이블이 뿌드득 버티며 끌려 올라가다가, 팔이 내려가는 0.285초에 텅 하고 팽팽해진다.
    보랏빛은 그동안 케이블을 타고 달려서 0.55초에 플러그에 닿는다. 이 싸움에서 가장 자주 듣는 예고라 세 박자를 또렷이 두었다. 물리고, 당겨지고, 켜진다."""
    m = Made(1800 + i)
    n = int(0.95 * R)
    t = clock(n)
    u = [1.0, 0.97, 1.03][i]
    at = 0.285
    k = int(at * R)
    pull = np.clip(t[:k] / at, 0, 1)
    jaw = one_(hinge(m, n, 372.0 * u, 0.030, 0.5)) + 0.45 * mass(m, n, 271, 170, 1300, 12, 0.022, 2.2, 0.2, 0.6, u)
    strain = rubber(m, k, 30 + 62 * pull**1.4, u * 520 * 2 ** (0.75 * pull**1.2)) * (0.40 + 0.60 * pull) * np.minimum((k - np.arange(k)) / 400, 1)
    run = np.clip(t / 0.55, 0, 1)
    light = violet(n, 1 + 0.50 * run**1.5, 2200) * run**0.8 * np.where(t < 0.55, 1.0, np.exp(-later(t, 0.55) / 0.030)) * np.minimum(t / 0.05, 1)
    out = 1.05 * jaw + at_(0.50 * strain, 0.0, n) + at_(1.05 * taut(m, n - k, 98.0 * u), at, n) + 0.12 * light
    return here(filt(np.tanh(out * 1.1), 70, 6500, 2), 0.16, n, i)


def tock(i: int) -> np.ndarray:
    """꽂힌 플러그에 총알이 맞았다. 고리에 물린 쇳덩이가 툭 하고 짧게 울고, 안쪽의 핀이 드드득 긁히며 조금 뽑혀 나오고, 벌어진 틈으로 보랏빛이 지직 샌다.
    맞힐 때마다 부르는 쪽이 음을 올린다. 핀이 긁히는 잔걸음이 이 소리의 얼굴이다. 벽이나 방탄판에 맞은 총알에는 그것이 없다."""
    m = Made(1810 + i)
    n = int(0.36 * R)
    t = clock(n)
    u = [1.0, 0.985, 1.015][i]
    steel = one_(strike(m, n, scale([[SOL4, 0.046, 1.0], [631, 0.040, 0.9], [1065, 0.026, 0.8], [1790, 0.015, 0.5], [2900, 0.008, 0.3]], u), 0.8))
    pins = np.zeros(n)
    for a, (sec, g) in enumerate(((0.042, 0.66), (0.071, 0.84), (0.098, 0.92), (0.123, 0.70), (0.146, 0.42))):
        pins += at_(g * one_(strike(m, int(0.05 * R), scale([[1480, 0.0060, 1.0], [2360, 0.0046, 0.9], [3700, 0.0028, 0.5]], u * (1 + 0.045 * a)), 0.35)), sec, n)
    leak = violet(n, 1.5, 2600) * hump(later(t, 0.040), 0.040, 0.060) * 0.16 + 0.24 * arcs(m, n, 110, 1800, 7000, 0.4) * np.exp(-later(t, 0.04) / 0.07) * (t > 0.04)
    return here(filt(0.95 * steel + 0.78 * pins + leak, 160, 7500, 2), 0.14, n, i)


POP = ((0.012, 1.0), (0.060, 0.90), (0.112, 0.76), (0.170, 0.60), (0.234, 0.42), (0.304, 0.25))


def pulled(ours: bool, i: int) -> np.ndarray:
    """플러그가 뽑힌다. 빡빡하게 물려 있던 쇠가 뻑 하고 빠지고, 빈 소켓에서 불꽃이 한 움큼 튀고, 케이블의 전기가 여섯 번 붙었다 떨어지며 죽는다.
    지하철 시험판에서 접속함이 뜯길 때(line_cut)와 같은 일이라 죽어 가는 모양도 같다. 그쪽은 철판이 찢기고, 이쪽은 쇳덩이가 한 번에 빠진다.
    큰 소리는 0.36초 안에 끝난다. 그다음의 빈 박자에 VEIL 의 빛이 들어온다."""
    m = Made(1820 + i + 5 * ours)
    n = int(1.00 * R)
    t = clock(n)
    u = [1.0, 0.96][i]
    k = int(0.10 * R)
    tk = clock(k)
    pop = np.sin(TAU * np.cumsum(165 * u * 2 ** (1.7 * np.clip(tk / 0.030, 0, 1))) / R) * gate(tk, 0.002, 0.020)      # 빈 소켓이 열리며 속의 공기가 뻑 하고 솟는다
    collar = one_(hinge(m, n, 296.0 * u, 0.050, 0.5)) + 0.40 * one_(thud(m, n, 190 * u, 84, 42, 24, 0.35))
    shower = one_(swarm(m, n, 30, 0.010, 0.085, 2300, 7600, 0.0026))
    whip = swoop(m, n, 1250 * 2 ** (-1.4 * np.clip(later(t, 0.08) / 0.24, 0, 1)), 0.28) * hump(later(t, 0.070), 0.070, 0.060)
    slap = at_(mass(m, int(0.16 * R), 282, 120, 720, 12, 0.020, 4.5, 0.2, 0.6, u), 0.430 + 0.014 * i, n)
    out = at_(0.62 * pop, 0.0, n) + 0.78 * collar + 0.34 * shower + (0.78 if ours else 0.60) * dying(m, n, ours, POP, 2.0 if ours else 1.7) + 0.05 * whip + 0.24 * slap
    return here(filt(np.tanh(out * 1.1), 70, 8800, 2), 0.09, n, i)


def cut(i: int) -> np.ndarray:
    return pulled(False, i)


def seat(_: int) -> np.ndarray:
    """감겨 있던 케이블이 풀려 날아와 장치에 꽂힌다. 플러그가 0.3초 동안 허공을 휘익 가르며 다가오고, 고리에 철컥 물리고, 접점에서 보랏빛이 한 번 튄다.
    꽂히는 때는 팔이 케이블을 당겨 팽팽해지는 때와 같다. 그 소리는 낮은 데서 울리므로 이 소리의 걸쇠는 2kHz 위에서 또렷하게 물린다."""
    m = Made(1830)
    n = int(0.62 * R)
    t = clock(n)
    near = np.clip(t / 0.30, 0, 1)
    fly = swoop(m, n, 420 * 2 ** (1.9 * near**1.6), 0.26) * near**1.8 * np.clip((0.304 - t) / 0.010, 0, 1) * (0.55 + 0.45 * np.cos(TAU * 13.0 * t))      # 돌면서 날아온다
    k = n - int(0.300 * R)
    home = one_(hinge(m, k, 247.0, 0.046, 0.6)) + at_(0.62 * one_(hinge(m, int(0.2 * R), 415.0, 0.026, 0.4)), 0.030, k)
    home += 1.6 * one_(strike(m, k, [[2093, 0.050, 1.0], [2960, 0.045, 0.8], [4186, 0.040, 0.7], [5420, 0.030, 0.4]], 0.5))
    home += at_(1.28 * one_(strike(m, int(0.2 * R), [[2637, 0.050, 1.0], [3729, 0.040, 0.7], [5274, 0.030, 0.5]], 0.4)), 0.042, k)
    tk = clock(k)
    spark = violet(k, 1.5, 3000) * hump(later(tk, 0.028), 0.012, 0.045) * 0.17 + 0.34 * arcs(m, k, 170, 1800, 7000, 0.3) * np.exp(-tk / 0.05)
    out = 0.15 * fly + at_(0.90 * home + spark, 0.300, n)
    return here(filt(out, 100, 7500, 2), 0.18, n, 0)


def strung(i: int) -> np.ndarray:
    """쇠집게 둘이 케이블을 팽팽히 당긴다. 양쪽에서 철컥철컥 물고, 0.65초 동안 세 번에 나누어 끄윽, 끄윽, 끄윽 당기고, 달아오르는 보랏빛이 두 옥타브를 치솟으며 운다.
    끝을 맺지 않고 뚝 멎는다. 넷째 박자가 올 자리에서 탄다."""
    m = Made(1840 + i)
    n = int(0.70 * R)
    t = clock(n)
    u = [1.0, 1.035][i]
    tight = np.clip(t / 0.65, 0, 1)
    on = np.clip((0.655 - t) / 0.010, 0, 1)
    heave = np.zeros(n)
    for sec, g in ((0.0, 0.62), (0.215, 0.80), (0.430, 1.0)):                                 # 당길 때마다 확 세졌다가 조금 풀린다
        s = later(t, sec)
        heave = np.where(t >= sec, g * (0.34 + 0.66 * np.exp(-s / 0.075)) * np.clip(s / 0.012, 0, 1), heave)
    jaws = one_(hinge(m, n, 372.0 * u, 0.024, 0.5)) + at_(0.85 * one_(hinge(m, int(0.3 * R), 418.0 * u, 0.022, 0.5)), 0.058, n)
    strain = rubber(m, n, 18 + 70 * tight**1.8, u * 560 * 2 ** (1.0 * tight**1.3)) * (0.50 + 0.50 * tight)
    heat = violet(n, u * 2 ** (2.3 * tight**1.10), 7000) * (0.10 + 0.90 * tight**1.4)
    fry = crackle(m, n, 420, 3800, 9500) * tight**2.4
    out = 0.62 * jaws + (0.90 * strain + 0.46 * heat) * heave + 0.075 * np.clip(fry, -4, 4)
    return here(filt(np.tanh(out * 1.1) * on, 90, 8000, 2), 0.10, n, i)


def sear(i: int) -> np.ndarray:
    """팽팽하던 케이블에 전기가 0.3초 동안 탄다. 1초에 마흔 번쯤 붙었다 떨어지는 굵은 불꽃이 케이블의 울림을 통째로 흔든다. 높이는 그대로 버틴다. 플러그가 뽑힐 때(thread_cut)는 토막마다 낮아지며 죽는다.
    아픈 동안에만 나고 뚝 그친 다음, 그을린 고무가 몇 번 튄다."""
    m = Made(1850)
    n = int(0.60 * R)
    t = clock(n)
    u = [1.0, 0.97][i]
    on = np.minimum(t / 0.004, 1) * np.where(t < 0.30, 1.0, np.exp(-later(t, 0.30) / 0.012))
    beat = (0.5 + 0.5 * np.cos(TAU * 41 * (t + 0.0025 * np.sin(TAU * 6.7 * t) + 0.0012 * np.sin(TAU * 17 * t + i)))) ** 2.4
    roar = violet(n, u * 2.5 * 2 ** (0.12 * np.sin(np.pi * np.clip(t / 0.30, 0, 1))), 3400)
    fry = np.clip(crackle(m, n, 1500, 1100, 5200), -4, 4)
    out = (0.70 * roar * (0.10 + 0.90 * beat) + 0.12 * fry * (0.05 + 0.95 * beat)) * on
    out += 0.30 * one_(thud(m, n, 170, 70, 30, 17, 0.4)) + 0.16 * at_(swarm(m, int(0.29 * R), 9, 0.01, 0.09, 1800, 4800, 0.005), 0.300, n)
    return here(filt(np.tanh(out), 80, 8500, 2), 0.12, n, i)


def relay(i: int) -> np.ndarray:
    """접점 하나가 붙거나 떨어진다. 계전기의 쇠 혀가 틱 하고 넘어가고, 0.03초 뒤에 접점이 딱 닿으며 전기가 짧게 지잉 스친다. 음은 부르는 쪽이 정한다.
    붙을 때는 음이 차례로 올라가고, 떨어질 때는 내려간다. 0.075초마다 하나씩 이어져도 낱낱이 들리도록 뒤를 짧게 끊었다."""
    m = Made(1900 + i)
    n = int(0.30 * R)
    at = [0.030, 0.028, 0.032][i]
    s = later(clock(n), at)
    out = 0.62 * one_(strike(m, n, [[RE5 * 1.9, 0.0060, 1.0], [RE5 * 3.1, 0.0046, 0.8], [RE5 * 5.2, 0.0028, 0.4]], 0.30))
    for sec, g in ((at, 1.0), (at + 0.0066, 0.55)):                                           # 닿는 접점은 한 번 튄다
        out += at_(g * one_(strike(m, int(0.04 * R), [[RE5 * 2.76, 0.0056, 1.0], [RE5 * 4.4, 0.0040, 0.9], [RE5 * 7.1, 0.0024, 0.5]], 0.20)), sec, n)
    tone = (np.sin(TAU * RE5 * s) + 0.42 * np.sin(TAU * RE5 * 2 * s + 0.7) + 0.40 * np.sin(TAU * RE5 * 3 * s + 1.3) + 0.16 * np.sin(TAU * RE5 * 5 * s)) * gate(s, 0.003, 0.034) * (s > 0)
    tone *= 1 + 0.6 * np.sin(TAU * 98 * s)
    return here(filt(0.80 * out + 0.66 * tone, 240, 8500, 2), 0.14, n, i)


def farewell(_: int) -> np.ndarray:
    """VEIL 의 빛이 흐르던 케이블이 두건의 정수리에서 뽑힌다. 뽑히는 소리는 여느 플러그와 같지만 죽어 가는 울림이 맑다.
    그 자리에 VEIL 의 솔과 레가 남아 2초 넘게 멀어지고, 방에는 아무 소리도 남지 않는다. 음이 내려가지 않으므로 잃었다는 뜻으로 들리지 않는다."""
    n = int(3.20 * R)
    pop = pulled(True, 0)
    pop = pop * np.clip((len(pop) - np.arange(len(pop))) / (0.35 * len(pop)), 0, 1)
    t = clock(n)
    rest_ = np.zeros((n, 2))
    for hz, g, side, fall in ((SOL4, 1.0, 0.44, 0.80), (RE5, 0.80, 0.58, 0.72), (SOL5, 0.30, 0.38, 0.48), (SOL3, 0.42, 0.50, 0.86)):
        tone = at_(g * sing(int(2.9 * R), hz, fall), 0.150, n) * np.clip(later(t, 0.150) / 0.35, 0, 1)
        rest_ += np.stack([tone * (1 - side), tone * side], 1) * 1.5
    halo = 0.60 * air(n, SOL4, 0.55, 0.70, 1911, 0.3) + 0.42 * air(n, RE5, 0.60, 0.65, 1912, 0.3)
    return np.stack([at_(0.80 * pop, 0, n)] * 2, 1) + 0.16 * rest_ + 0.10 * halo


# ── 팔과 두건 ───────────────────────────────────────────────

def trolley(i: int) -> np.ndarray:
    """팔이 천장 레일을 타고 달려온다. 쇠바퀴가 드르르 구르고, 레일의 이음매를 넘을 때마다 앞바퀴와 뒷바퀴가 덜컹덜컹 짝을 지어 넘는다. 0.6초에 멎고, 부르는 쪽이 그때 걸쇠를 물린다(boss_lock).
    한 판에 서른 번쯤 난다. 그래서 바퀴의 구름을 둥글게 하고 모터는 뒤에 깔았다."""
    m = Made(1960)
    n = int(0.70 * R)
    t = clock(n)
    u = [1.0, 0.955][i]
    go = np.clip(t / 0.10, 0, 1) * np.clip((0.600 - t) / 0.050, 0, 1)
    pace = 0.35 + 0.65 * np.sin(np.pi * np.clip(t / 0.60, 0, 1)) ** 0.7                          # 달리기 시작해서 빨라졌다가 멎는다
    k = int(0.03 * R)
    roll = np.zeros(n + k)
    when = 0.004
    while when < 0.60:
        a = int(when * R)
        roll[a:a + k] += m.r.uniform(0.3, 1.0) * strike(m, k, scale([[330, 0.012, 0.8], [610, 0.010, 1.0], [980, 0.007, 0.7], [1700, 0.004, 0.4]], u), 1.2)
        when += m.r.uniform(0.6, 1.4) / (95.0 * pace[a])
    out = (1.10 * one_(roll[:n]) + 0.25 * one_(motor(m, n, u * (54 + 66 * pace), 1500))) * go
    wheel = [[186, 0.050, 0.9], [402, 0.040, 1.0], [733, 0.030, 0.8], [1290, 0.018, 0.5], [2210, 0.010, 0.25]]
    for sec, g in ((0.000, 0.90), (0.150, 0.60), (0.187, 0.80), (0.305, 0.65), (0.342, 0.85), (0.455, 0.60), (0.492, 0.75), (0.610, 0.55)):
        out += at_(g * one_(strike(m, int(0.20 * R), scale(wheel, u * m.r.uniform(0.98, 1.02)), 0.8)), sec, n)
    return here(filt(out, 80, 4200, 2), 0.18, n, i)


def rake(i: int) -> np.ndarray:
    """팔이 집게를 바닥에 대고 방의 끝에서 끝까지 쓴다. 쇠집게가 바닥에 걸렸다 튀기를 1초에 스물두 번 하며 드드드드득 긁고, 그 밑에서 무거운 팔이 웅웅거린다. 1.37초에 멎는다."""
    m = Made(1980)
    n = int(1.50 * R)
    t = clock(n)
    u = [1.0, 0.95][i]
    k = int(0.06 * R)
    claw = np.zeros(n + k)
    when = 0.004
    while when < 1.34:
        a = int(when * R)
        claw[a:a + k] += m.r.uniform(0.55, 1.0) * strike(m, k, scale([[415, 0.026, 0.8], [688, 0.024, 1.0], [1105, 0.018, 0.9], [1790, 0.012, 0.7], [2870, 0.007, 0.45]], u * m.r.uniform(0.97, 1.03)), 0.5)
        when += m.r.uniform(0.85, 1.15) / 22.0
    grit = one_(m.noise(n, 700, 3800) * (0.35 + 0.65 * flicker(m, n, 12, 40, 1.0)))
    low = one_(m.noise(n, 90, 260) * flicker(m, n, 4, 14, 0.7))
    out = (0.90 * one_(claw[:n]) + 0.35 * grit + 0.40 * low) * np.minimum(t / 0.020, 1) * np.clip((1.37 - t) / 0.10, 0, 1) * (0.75 + 0.25 * np.sin(np.pi * np.clip(t / 1.37, 0, 1)))
    out += 0.80 * one_(strike(m, n, scale([[205, 0.050, 1.0], [415, 0.040, 0.8], [688, 0.030, 0.7]], u), 1.0))
    return here(filt(out, 90, 6000, 2), 0.18, n, i)


def slab(i: int) -> np.ndarray:
    """천장 레일에 매달린 정비용 팔의 쇠집게가 바닥을 찍는다. 집게가 쾅 하고 쇠 바닥을 물면, 늘어나 있던 기둥의 마디 셋이 그 위로 덜컹, 덜컹, 덜컹 차례로 내려앉고 기둥 전체가 드응 하고 운다.
    뒤따르는 세 마디가 이 소리의 얼굴이다. 큰 것이 내려앉는 소리(boss_slam)에도, 접속함을 때리는 소리(box_loose)에도 그런 걸음이 없다."""
    m = Made(1860 + i)
    n = int(1.30 * R)
    u = [1.0, 0.97][i]
    jaw = one_(metal(m, n, 233, 430.0, 12, 0.10, 5.0, 0.10, 0.45, u)) + 0.55 * one_(hinge(m, n, 190.0 * u, 0.050, 0.8))
    out = push(jaw + 0.6 * one_(drop(n, 150 * u, 66 * u, 26, 15.0)), 1.4)
    for a, (sec, g, v) in enumerate(((0.150, 0.85, 1.3), (0.285, 0.72, 1.6), (0.400, 0.58, 2.0))):
        k = int(0.4 * R)
        out += at_(g * one_(one_(metal(m, k, 236, 210.0 * v, 9, 0.06, 5.0, 0.0, 0.4, u)) + 0.6 * one_(hinge(m, k, 150.0 * v, 0.042, 0.8))), sec + 0.004 * i * a, n)
    out += 0.70 * one_(strike(m, n, [[139.5 * u, 0.40, 1.0], [226 * u, 0.32, 0.8], [341 * u, 0.26, 0.6]], 4.0))
    return here(filt(out, 60, 7500, 2), 0.18, n, i)


def smash(i: int) -> np.ndarray:
    """로봇 팔이 부러진다. 쇳덩이에 쾅 맞은 팔꿈치가 끼긱 꺾이고, 늘어나 있던 기둥의 마디가 우당탕 점점 낮게 주저앉고, 터진 유압 관에서 기름이 치이익 새고, 나사와 쇳조각이 바닥으로 쏟아진다.
    바닥을 찍는 소리(hand_slam)는 마디가 올라가며 고르게 내려앉고, 부러지는 소리는 내려가며 무너진다."""
    m = Made(1870 + i)
    n = int(1.35 * R)
    t = clock(n)
    u = [1.0, 0.96][i]
    blow = push(0.9 * mass(m, n, 241, 86, 760, 18, 0.060, 1.8, 0.2, 0.55, u) + 0.5 * one_(drop(n, 132 * u, 58 * u, 24, 15.0)), 1.4)
    k = int(0.40 * R)
    tk = clock(k)
    bend = groan(m, k, u * 760 * 2 ** (-0.9 * np.clip(tk / 0.22, 0, 1)), [1.0, 1.47, 2.09, 2.83, 3.9], 0.030) * hump(tk, 0.030, 0.070) * flicker(m, k, 18, 60, 0.8)
    out = 0.95 * blow + at_(0.20 * bend, 0.020, n)
    for sec, g, v in ((0.105, 0.70, 2.05), (0.182, 0.82, 1.62), (0.262, 0.92, 1.25), (0.356, 1.00, 0.92)):
        q = int(0.40 * R)
        out += at_(g * one_(one_(metal(m, q, 236, 205.0 * v, 10, 0.075, 5.0, 0.0, 0.45, u)) + 0.7 * one_(hinge(m, q, 142.0 * v, 0.045, 0.8))), sec + 0.006 * i, n)
    leak = swoop(m, n, 3600 * 2 ** (-0.8 * np.clip(later(t, 0.16) / 0.6, 0, 1)), 0.40) * np.clip(later(t, 0.16) / 0.04, 0, 1) * np.exp(-later(t, 0.20) / 0.17) * flicker(m, n, 12, 40, 0.5)
    out += 0.105 * leak + 0.46 * one_(swarm(m, n, 26, 0.30, 0.24, 1100, 4300, 0.0110))
    return here(filt(out, 62, 7500, 2), 0.20, n, i)


def tear(m: Made, start: float, secs: float, n: int, u: float = 1.0) -> np.ndarray:
    """두꺼운 천이 찢어지는 소리. 실올이 하나씩 툭툭 끊어지는데 점점 빨라져서 쫘아악 하고 이어진다. 넓은 잡음을 붓지 않으므로 총소리가 되지 않는다."""
    out = np.zeros(n)
    k = int(0.022 * R)
    when = 0.0
    while when < secs:
        q = when / secs
        hz = u * 760 * 2 ** (1.5 * q) * 2 ** m.r.uniform(-0.55, 0.55)
        g = (0.30 + 0.70 * np.sin(np.pi * min(q * 1.08, 1.0)) ** 0.7) * m.r.uniform(0.25, 1.0)
        out += at_(g * strike(m, k, [[hz, 0.0034, 1.0], [hz * 1.63, 0.0025, 0.9], [hz * 2.9, 0.0015, 0.6]], 0.28), start + when, n)
        when += m.r.exponential(1.0) / (110 + 620 * np.sin(np.pi * min(0.12 + 0.88 * q, 1.0)) ** 0.8)
    return one_(out)


def rip(i: int) -> np.ndarray:
    """두건의 천이 찢긴다. 먼저 솔기가 투둑 터지고, 한 번 짧게 찌익 하고, 이어서 두건이 옆으로 쫘아아악 벌어지고, 벌어진 천이 펄럭펄럭 두 번 나부낀다."""
    m = Made(1880 + i)
    n = int(1.25 * R)
    t = clock(n)
    u = [1.0, 0.94][i]
    seam = np.zeros(n)
    for sec, g in ((0.0, 0.9), (0.034, 0.7), (0.060, 1.0)):
        seam += at_(g * mass(m, int(0.05 * R), 253, 260, 1700, 10, 0.0085, 1.0, 0.1, 0.6, u), sec, n)
    out = 0.62 * seam + 0.55 * tear(m, 0.075, 0.150, n, 0.9 * u) + 1.00 * tear(m, 0.290, 0.420, n, u)
    pull = swoop(m, n, 330 * 2 ** (0.9 * np.clip(later(t, 0.29) / 0.42, 0, 1)), 0.45) * hump(later(t, 0.27), 0.30, 0.09)      # 천이 바람을 안고 벌어진다
    flap = sum(at_(g * swoop(m, int(0.16 * R), np.full(int(0.16 * R), hz * u), 0.55) * hump(clock(int(0.16 * R)), 0.022, 0.034), sec, n) for sec, g, hz in ((0.775, 1.0, 420.0), (0.915, 0.62, 360.0)))
    return here(filt(out + 0.15 * pull + 0.20 * flap, 130, 8500, 2), 0.16, n, i)


def awake(_: int) -> np.ndarray:
    """꺼져 있던 눈이 되살아난다. 눈이 짧게 찡, 찌징 하고 두 번 헛켜졌다가 세 번째에 켜져서, 미끄러져 내려와 반음으로 부딪히며 버틴다.
    차오르는 눈빛(eye_gaze)과 같은 유리로 지었다. 그 눈이 하나 더 생겼다는 뜻이다. 가린 팔이 내려가는 순간에 난다."""
    m = Made(1885)
    n = int(1.15 * R)
    t = clock(n)
    lit = np.clip((t < 0.034) * 0.55 + (t > 0.150) * (t < 0.196) * 0.75 + (t > 0.232) * (t < 0.254) * 0.6 + (t > 0.400) * 1.0, 0, 1)
    lit = np.convolve(lit, np.hanning(200) / np.hanning(200).sum(), "same")
    s = later(t, 0.400)
    hold = np.clip(1 - 0.35 * np.clip(s / 0.10, 0, 1), 0, 1) * np.exp(-later(t, 0.62) / 0.16)
    out = np.zeros(n)
    for a, cents in enumerate((0.0, 1.0)):
        hz = GLASS * 2 ** ((-7.0 * np.clip(s / 0.16, 0, 1) ** 0.6 - cents) / 12)                               # 켜진 다음 다섯 음을 내려와 자리를 잡는다
        phase = TAU * np.cumsum(hz) / R + a
        for r, g in ((1.0, 1.0), (2.32, 0.40), (4.25, 0.20)):
            out += g * np.sin(r * phase)
    spit = arcs(m, n, 130, 2200, 7500, 0.35) * np.exp(-np.minimum(np.minimum(np.where(t < 0.150, t, 9), np.where((t >= 0.150) & (t < 0.400), t - 0.150, 9)), np.where(t >= 0.400, t - 0.400, 9)) / 0.022)
    low = violet(n, 1.0, 800) * np.clip(s / 0.20, 0, 1) * hold
    return here(filt(0.42 * out * lit * hold + 0.30 * spit + 0.10 * low, 80, 8000, 2), 0.24, n, 1)


def drape(_: int) -> np.ndarray:
    """큰 두건이 떨어져 발판에 얹힌다. 무거운 천 뭉치가 풀썩 내려앉고, 쇠 발판이 그 무게를 받아 두웅 하고, 뒤따라온 굵은 케이블 다발이 투두두둑 차례로 발판을 때린 다음, 천이 스르르 덮인다.
    폭발처럼 구르지 않도록 케이블이 떨어지는 박자를 앞세운다."""
    m = Made(1890)
    n = int(1.40 * R)
    t = clock(n)
    out = 0.85 * mass(m, n, 261, 66, 420, 14, 0.050, 9.0, 0.30, 0.6)
    out += 0.70 * one_(strike(m, n, [[104, 0.22, 1.0], [171, 0.20, 0.9], [263, 0.17, 0.9], [418, 0.11, 0.6]], 5.0))               # 발판이 받는다
    out += 0.16 * swoop(m, n, 230 + 260 * np.exp(-t / 0.08), 0.65) * hump(t, 0.030, 0.060)                      # 품었던 공기가 빠진다
    when, gap = 0.080, 0.056
    for a in range(9):
        out += at_((0.90 - 0.06 * a) * mass(m, int(0.12 * R), 262 + a % 4, 150, 800, 11, 0.018, 3.0, 0.20, 0.6, m.r.uniform(0.92, 1.08)), when, n)
        if a % 3 == 1:                                                                        # 케이블 끝의 플러그도 함께 떨어진다
            out += at_(0.26 * one_(strike(m, int(0.12 * R), [[830, 0.024, 1.0], [1310, 0.020, 0.9], [2140, 0.012, 0.5]], 0.6)), when + 0.012, n)
        when += gap * m.r.uniform(0.85, 1.15)
        gap *= 1.10
    out += 0.045 * swoop(m, n, 1100 * 2 ** (-0.6 * np.clip(t / 0.9, 0, 1)), 0.50) * hump(later(t, 0.06), 0.16, 0.28) * flicker(m, n, 9, 26, 1.0)
    return here(filt(out, 52, 5200, 2), 0.20, n, 2)


PILE = ((1.02, 0.45, 0.6), (1.18, 1.4, 1.0), (1.63, 0.95, 1.5), (1.74, 0.45, 1.3))      # 바닥에 닿는 때, 크기, 얇은 정도. 케이블 고리, 목을 감은 천, 큰 자락, 작은 자락의 차례다


def slough(_: int) -> np.ndarray:
    """셋째 장이 열리고, 껴입은 천이 한 겹씩 흘러내려 작은 두건이 나온다. 남은 솔기가 투둑 터지고, 무거운 천이 스르륵 스르륵 미끄러져 벗겨지고, 허공에서 느리게 나부끼다가 풀썩, 풀썩 바닥에 쌓인다.
    요원을 다치게 하는 것이 하나도 없는 순간이라 느리고 부드럽다. 천이 벗겨지고 닿는 때는 그림(BigHood)에 맞췄다."""
    m = Made(1905)
    n = int(2.15 * R)
    t = clock(n)
    out = np.zeros(n)
    for sec, g in ((0.050, 0.6), (0.092, 0.9), (0.235, 0.7), (0.440, 0.8)):                                   # 솔기가 터진다
        out += at_(0.50 * g * mass(m, int(0.06 * R), 253, 260, 1500, 10, 0.0095, 1.8, 0.2, 0.6), sec, n)
    for sec, secs, hz, g in ((0.0, 0.19, 1150.0, 0.85), (0.190, 0.21, 980.0, 0.8), (0.400, 0.34, 820.0, 1.0)):      # 스륵, 스륵, 스르륵 하고 겹겹이 미끄러진다
        k = int(secs * R)
        q = clock(k) / secs
        out += at_(0.27 * g * swoop(m, k, hz * 2 ** (-1.0 * q), 0.42) * np.sin(np.pi * q ** 0.75) ** 1.8 * flicker(m, k, 18, 55, 0.6), sec, n)
    fall = hump(later(t, 0.40), 0.35, 0.40) * (t < 1.72)
    out += 0.10 * swoop(m, n, 300 + 90 * np.sin(TAU * 2.6 * t), 0.50) * fall * (0.35 + 0.65 * (0.5 + 0.5 * np.cos(TAU * 5.2 * t)) ** 1.5)      # 떨어지며 느리게 나부낀다
    for a, (sec, g, thin) in enumerate(PILE):
        k = int(0.40 * R)
        q = clock(k)
        out += at_(1.05 * g * mass(m, k, 264 + a, 74 * thin, 400 * thin, 13, 0.036, 9.0, 0.30, 0.6), sec, n)
        out += at_(0.24 * g * swoop(m, k, 430 * thin * 2 ** (-1.1 * np.clip(q / 0.3, 0, 1)), 0.50) * hump(q, 0.050, 0.080), sec, n)      # 품었던 공기가 빠진다
    return here(filt(out, 58, 4600, 2), 0.20, n, 2)


def glide(i: int) -> np.ndarray:
    """두건이 케이블에 매달려 날아와 덮친다. 매단 케이블이 무게를 받아 뿌드득 늘어나고, 큰 천이 바람을 퍼덕퍼덕 가르며 다가왔다가 지나간다. 엔진도 빛도 아니다."""
    m = Made(1895 + i)
    n = int(1.15 * R)
    t = clock(n)
    u = [1.0, 0.95][i]
    near = np.exp(-0.5 * ((t - 0.46) / np.where(t < 0.46, 0.27, 0.17)) ** 2)
    beat = np.cumsum(9.0 + 8.0 * near) / R
    flap = (0.22 + 0.78 * (0.5 + 0.5 * np.cos(TAU * beat)) ** 1.8) * flicker(m, n, 20, 60, 0.35)
    wind = swoop(m, n, u * (190 + 560 * near) * 2 ** (-0.5 * np.clip((t - 0.46) / 0.3, 0, 1)), 0.55)
    k = int(0.34 * R)
    q = clock(k) / 0.34
    strain = rubber(m, k, 40 + 60 * np.sin(np.pi * q), u * 430 * 2 ** (0.5 * np.sin(np.pi * q))) * np.sin(np.pi * q) ** 0.8
    low = violet(n, u * 0.75 * 2 ** (0.45 * near), 900) * near**1.2
    out = 0.36 * wind * flap * near + at_(0.26 * strain, 0.0, n) + 0.12 * low
    return here(filt(out, 80, 4200, 2), 0.20, n, i)


GLASS = RE4 * 2 ** (25 / 12)           # 차오르는 눈빛이 멎는 높이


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


def stand(_: int) -> np.ndarray:
    """가짜 화면의 두 줄이 오므라들었다가 일어서서 눈이 된다. 화면에 어울리던 맑은 두 음이 0.62초 동안 저마다 미끄러져 내려와 반음 사이로 다가서고, 다 일어선 순간 서로 부딪히며 옛 VEIL 의 울림이 된다.
    갑자기 커지지 않는다. 다 된 줄 알았던 화면이 이쪽을 보고 있다는 것만 알린다."""
    n = int(1.75 * R)
    t = clock(n)
    u = np.clip(t / 0.62, 0, 1)
    s = u**1.7
    out = np.zeros((n, 2))
    env = np.clip(t / 0.05, 0, 1) * np.exp(-later(t, 0.80) / 0.30)
    for hz, goal, side in ((SOL5, SOL4, 0.34), (RE5 * 2, SOL4 * 104 / 98, 0.66)):
        phase = TAU * np.cumsum(hz * (goal / hz) ** s) / R
        tone = np.sin(phase) + (0.10 + 0.30 * s) * np.sin(2 * phase + 0.4) + (0.04 + 0.26 * s) * np.sin(3 * phase + 1.0) + 0.16 * s * np.sin(4 * phase)
        lean = side + (0.5 - side) * 0.55 * s                                                                  # 화면의 양쪽에서 가운데로 다가선다
        out += np.stack([tone * (1 - lean), tone * lean], 1) * (env * (0.50 + 0.50 * s))[:, None]
    low = violet(n, 1.0, 900) * np.clip(later(t, 0.46) / 0.24, 0, 1) ** 1.5 * np.exp(-later(t, 0.92) / 0.22)
    out = 0.55 * out + (0.34 * low)[:, None]
    return np.stack([here(filt(c, 80, 5200, 2), 0.24, n, 3) for c in out.T], 1)


def cloth(i: int) -> np.ndarray:
    """두건의 늘어진 천에 총알이 맞는다. 두꺼운 천이 풀썩 하고 총알을 삼키고 자락이 한 번 출렁인다. 아무것도 상하지 않았다는 뜻이다."""
    m = Made(1897 + i)
    n = int(0.40 * R)
    t = clock(n)
    u = [1.0, 0.94][i]
    out = 0.90 * mass(m, n, 263, 130, 760, 14, 0.022, 6.0, 0.25, 0.6, u)
    out += 0.18 * swoop(m, n, 520 * u * 2 ** (-0.7 * np.clip(t / 0.2, 0, 1)), 0.55) * hump(later(t, 0.035), 0.040, 0.050)
    return here(filt(out, 100, 3200, 2), 0.16, n, i)


# ── 배선 고리 ───────────────────────────────────────────────

def hanger(_: int) -> np.ndarray:
    """배선 고리를 매단 쇠줄이 끊어진다. 한쪽이 타앙 하고 끊어지자 큰 고리가 끼이이익 기울고, 0.32초 뒤에 남은 쪽마저 타앙 끊어지며 고리가 놓이고, 끊어진 줄의 끝이 천장을 때리며 쩔그럭거린다.
    두 번 끊기고 그 사이에 쇠가 우는 것이 얼굴이다."""
    m = Made(1930)
    n = int(1.30 * R)
    t = clock(n)
    link = lambda k, u: one_(1.0 * one_(metal(m, k, 401, 300.0 * u, 13, 0.360, 6.0, -0.05, 0.42)) + 0.50 * one_(hinge(m, k, 233.0 * u, 0.050, 0.35)))
    hz = 300 * 2 ** (0.55 * np.sin(np.pi * np.clip(later(t, 0.03) / 0.36, 0, 1)))
    lean = groan(m, n, hz, [1.0, 1.44, 2.13, 2.96, 4.3], 0.016) * hump(later(t, 0.030), 0.12, 0.10) * np.clip((0.345 - t) / 0.02, 0, 1) * flicker(m, n, 10, 38, 0.7)
    out = 0.86 * link(n, 1.19) + 0.30 * lean + at_(1.0 * link(int(0.98 * R), 1.0), 0.320, n)
    out += 0.16 * one_(strike(m, n, [[98, 0.30, 1.0], [157, 0.24, 0.8]], 3.0))
    for sec, g in ((0.395, 0.50), (0.452, 0.60), (0.517, 0.48), (0.590, 0.36), (0.676, 0.24), (0.780, 0.14)):
        out += at_(g * one_(strike(m, int(0.12 * R), scale([[1150, 0.020, 0.9], [1840, 0.018, 1.0], [2950, 0.011, 0.6], [4300, 0.006, 0.3]], m.r.uniform(0.90, 1.12)), 0.35)), sec, n)
    return here(filt(out, 70, 7500, 2), 0.24, n, 1)


def crash(_: int) -> np.ndarray:
    """떨어진 배선 고리가 가운데 발판을 부순다. 속이 찬 쇠고리가 콰앙 하고 발판을 꺾고, 큰 고리가 종처럼 두우웅 울고, 부러진 발판의 철판들이 와장창 쏟아진다.
    폭발이 아니다. 낮은 데서 부풀어 오르지 않고, 처음부터 쇠가 운다."""
    m = Made(1940)
    n = int(1.70 * R)
    ram = push(0.40 * one_(drop(n, 128, 47, 18, 11.0)) + 0.9 * mass(m, n, 402, 72, 820, 20, 0.060, 2.0, 0.1, 0.5), 1.4)
    bell = one_(strike(m, n, [[139, 0.70, 0.55], [141.2, 0.66, 0.45], [367, 0.72, 1.0], [371, 0.70, 0.8], [688, 0.55, 1.0], [694, 0.52, 0.6], [1096, 0.36, 0.8], [1583, 0.22, 0.6], [2150, 0.13, 0.4]], 1.0))
    k = int(0.5 * R)
    tk = clock(k)
    fold = groan(m, k, 610 * 2 ** (-0.8 * np.clip(tk / 0.3, 0, 1)), [1.0, 1.38, 2.02, 2.71, 3.7], 0.028) * hump(tk, 0.030, 0.110) * flicker(m, k, 14, 50, 0.8)
    out = 0.70 * ram + 1.00 * bell + at_(0.20 * fold, 0.010, n)
    for a in range(11):                                                                       # 부러진 발판의 조각
        when = 0.085 + 0.70 * ((a + 0.4) / 11) ** 1.3
        big = m.r.uniform(0.0, 1.0)
        out += at_((0.34 + 0.24 * big) * np.exp(-0.9 * when) * one_(metal(m, int(0.40 * R), 403 + a % 4, 1150 * 2 ** (-1.7 * big), 11, 0.045 + 0.060 * big, 5.0, 0.30)), when, n)
    return here(filt(np.tanh(out * 0.95), 48, 8000, 2), 0.30, n, 2, True)


def ground(_: int) -> np.ndarray:
    """그 고리가 바닥에 떨어져 갈라진다. 둔하고 낮은 쿵 다음에 쪼개진 쇠테가 바닥에서 와르릉와르릉 돌다가 점점 빨라지며 눕는다. 동전이 멎을 때의 박자를 아주 무겁게 늦춘 것이다."""
    m = Made(1950)
    n = int(1.70 * R)
    out = 0.85 * push(0.45 * one_(drop(n, 104, 41, 16, 14.0)) + 0.8 * mass(m, n, 411, 62, 520, 18, 0.045, 3.0, 0.2, 0.55), 1.3)
    when, gap = 0.165, 0.205
    a = 0
    while gap > 0.040:
        g = 0.95 * 0.92**a
        out += at_(g * one_(one_(metal(m, int(0.36 * R), 412, 186.0 * (1.0 if a % 2 else 1.09), 11, 0.085, 5.0, 0.25, 0.5)) + 0.5 * mass(m, int(0.36 * R), 413, 90, 520, 11, 0.030, 2.0, 0.3, 0.6)), when, n)
        when += gap
        gap *= 0.86
        a += 1
    out += 0.26 * one_(swarm(m, n, 22, 0.040, 0.26, 700, 3000, 0.012))
    return here(filt(out, 45, 6500, 2), 0.26, n, 3, True)


def hoist(_: int) -> np.ndarray:
    """천장의 권양기가 추를 감아올린다. 제동이 덜컥 풀리고, 톱니가 처음에는 드문드문 걸리다가 0.5초부터 따라라락 빠르게 물리고, 끝에서 철컥 잠긴다. 추가 들리는 때와 멎는 때가 소리에 있다."""
    m = Made(1920)
    n = int(1.55 * R)
    t = clock(n)
    tooth = [[410, 0.026, 0.8], [690, 0.022, 1.0], [1130, 0.016, 0.9], [1870, 0.010, 0.7], [2950, 0.006, 0.4]]
    out = 1.00 * hinge(m, n, 330.0, 0.050, 0.6)
    when = 0.150
    a = 0
    while when < 1.27:
        out += at_((0.55 if when < 0.48 else 0.60) * m.r.uniform(0.85, 1.0) * strike(m, int(0.10 * R), scale(tooth, 1.0 if a % 2 else 1.09), 0.5), when, n)
        when += 0.120 if when < 0.48 else 0.0605 * m.r.uniform(0.96, 1.04)
        a += 1
    run = np.clip(later(t, 0.46) / 0.08, 0, 1) * np.clip((1.30 - t) / 0.03, 0, 1)
    out += 0.13 * motor(m, n, 58 + 22 * np.clip((t - 0.46) / 0.5, 0, 1), 1300) * run
    out += at_(0.85 * hinge(m, int(0.25 * R), 205.0, 0.050, 0.8), 1.300, n)
    return here(filt(out, 110, 5200, 2), 0.18, n, 0)


# ── 표 ──────────────────────────────────────────────────────
# 뜻은 sfx_day.py 의 같은 이름의 표에 적혀 있다. 케이블을 끊고 VEIL 이 잇는 소리는 지하철 시험판과 함께 쓰므로 sfx_cut.py 의 day_line 묶음에 있다

PACKS: dict = {"day_thread": {
    "thread_tug": [tug, 3, 64, ""],
    "thread_hit": [tock, 3, 64, ""],
    "thread_cut": [cut, 2, 72, ""],
    "plug_in": [seat, 1, 64, ""],
    "thread_line": [strung, 2, 64, ""],
    "thread_burn": [sear, 2, 72, ""],
    "last_thread": [farewell, 1, 72, ""],
    "letter_pluck": [relay, 3, 64, ""],
    "arm_run": [trolley, 2, 56, ""],
    "arm_sweep": [rake, 2, 56, ""],
    "hand_slam": [slab, 2, 64, ""],
    "hand_break": [smash, 2, 64, ""],
    "mask_crack": [rip, 1, 72, ""],
    "eye_wake": [awake, 1, 64, ""],
    "head_fall": [drape, 1, 64, ""],
    "hood_shed": [slough, 1, 56, ""],
    "head_swoop": [glide, 2, 64, ""],
    "eye_gaze": [stare, 1, 64, ""],
    "eyes_stand": [stand, 1, 64, ""],
    "cloth_hit": [cloth, 2, 56, ""],
    "ring_snap": [hanger, 1, 64, ""],
    "ring_smash": [crash, 1, 88, ""],
    "ring_land": [ground, 1, 72, ""],
    "weight_hoist": [hoist, 1, 56, ""],
}}
STAND = {
    "thread_tug": ["lever_pull", -2.0, 1.25],
    "thread_hit": ["bullet_impact_enemy", 1.0, 1.2],
    "thread_cut": ["skill_active_use", 2.0, 1.3],
    "plug_in": ["light_clunk", 0.0, 1.5],
    "thread_line": ["boss_sweep", -6.0, 1.3],
    "thread_burn": ["beam_near", -2.0, 1.6],
    "last_thread": ["skill_active_use", -8.0, 0.9],
    "letter_pluck": ["xp_collect", 8.0, 0.8],
    "arm_run": ["boss_sweep", -10.0, 1.5],
    "arm_sweep": ["boss_sweep", 1.0, 1.15],
    "hand_slam": ["bomb_explode", -7.0, 1.1],
    "hand_break": ["cover_break", 2.0, 0.8],
    "mask_crack": ["cover_break", -3.0, 0.7],
    "eye_wake": ["", 0.0, 1.0],
    "head_fall": ["bomb_explode", -1.0, 0.7],
    "hood_shed": ["boss_sweep", -4.0, 0.7],
    "head_swoop": ["boss_missile_launch", -5.0, 1.3],
    "eye_gaze": ["enemy_sniper_charge", -2.0, 1.6],
    "eyes_stand": ["", 0.0, 1.0],
    "cloth_hit": ["bullet_impact_enemy", 1.0, 1.2],
    "ring_snap": ["shutter", 1.0, 0.7],
    "ring_smash": ["bomb_explode", 0.0, 0.7],
    "ring_land": ["", 0.0, 1.0],
    "weight_hoist": ["shutter", 5.0, 1.2],
}
SIZE: dict = {
    "thread_cut": ["lamp_break", 0.0, 0.85, "빌려 쓰던 폭발물 스킬의 소리에 맞추면 보스의 팔이 부러지는 소리보다 작다. 지하철 시험판에서 같은 일이 나는 소리(line_cut)보다 4phon 쯤 작게 둔다. 이 싸움에서는 열 번 넘게 난다"],
    "eye_wake": ["enemy_sniper_charge", -2.0, 1.0, "예전에는 소리가 없었다. 차오르는 눈빛(eye_gaze)과 같은 눈이므로 크기도 맞춘다"],
    "eyes_stand": ["enemy_sniper_charge", -4.0, 1.0, "예전에는 소리가 없었다. 놀라게 하지 않으려고 차오르는 눈빛보다 작게 둔다"],
    "arm_run": ["boss_sweep", -6.0, 1.5, "빌려 쓰던 소리는 곡에 묻혀 거의 들리지 않았다. 팔이 다가오는 것을 알아야 비킨다"],
    "plug_in": ["light_clunk", 4.0, 1.5, "팔이 케이블을 팽팽히 당기는 소리와 같은 때에 꽂힌다. 빌려 쓰던 소리의 크기로는 그 소리에 묻힌다"],
    "ring_land": ["bomb_explode", -1.0, 0.7, "예전에는 소리가 없었다. 발판을 부수는 소리 바로 뒤에 이어지므로 조금 작다"],
}
PLACED = {"thread_tug", "thread_hit", "thread_cut", "plug_in", "arm_run", "arm_sweep", "hand_slam", "hand_break", "head_fall", "hood_shed", "head_swoop", "eye_gaze", "cloth_hit", "weight_hoist"}
WEIGHTY = {"head_swoop": 6.0, "hand_slam": 6.0, "head_fall": 6.0, "ring_smash": 6.0, "ring_land": 6.0}
LOUDER = {
    "eye_gaze": [11.0, "음 하나로 좁아서 같은 힘으로는 곡에 묻힌다"],
    "hand_slam": [9.0, "예전 폭발의 힘은 거의 150Hz 아래에 있어서 띠의 힘으로는 견줄 수 없다"],
    "head_fall": [9.0, "위와 같다"],
}
SOFTER = {"eyes_stand": "가짜 클리어 화면에서는 곡이 꺼져 있어서 이 소리가 홀로 난다. 곡 위로 올라올 만큼 키우면 놀라게 하는 소리가 된다"}
ROOMY = {
    "hand_slam": [1.7, "폭발과 같은 배만큼 올린다. 빌려 쓰던 예전 폭발은 작은 스피커에서 거의 들리지 않아서, 케이블을 당기는 소리보다 10phon 이나 작았다"],
    "head_fall": [1.7, "위와 같다"],
    "head_swoop": [1.6, "셋째 장에서 가장 아픈 공격인데, 그 앞에서 케이블을 거는 소리와 걸쇠가 물리는 소리보다 작았다"],
    "eye_gaze": [1.4, "눈길에 닿은 줄 모르면 총알을 피할 수 없다. 곡 위로 거의 올라오지 않았다"],
    "hood_shed": [1.4, "셋째 장이 열리는 순간이고, 바닥에 쌓이는 뒷부분은 멎었던 곡이 다시 시작하는 때와 겹친다. 빌려 쓰던 소리의 크기로는 그 뒷부분이 묻힌다"],
    "ring_snap": [1.3, "떨어진 두 팔이 바닥에 부딪히는 소리와 겹친다. 고리가 놓였다는 것을 알아야 그 밑을 본다"],
    "ring_smash": [1.7, "예전 폭발은 작은 스피커에서 거의 들리지 않았다"],
    "ring_land": [1.7, "위와 같다"],
}
ENDS = {"hood_shed"}                   # 마지막 자락이 바닥에 닿는 소리가 끝에 있다
SWELL = {"thread_tug", "thread_line", "head_swoop", "eye_gaze", "plug_in", "eyes_stand"}
