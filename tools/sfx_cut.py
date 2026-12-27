"""케이블을 끊고 VEIL 이 잇는 소리와, 폐쇄 지하철의 장치 소리를 짓는다. 묶는 일은 sfx_day.py 가 한다.

이 게임의 규칙은 하나다. 요원이 접속함을 쏘아 보랏빛 케이블을 끊으면, VEIL 이 그 장치를 이어받는다(docs/design/new_spine.md 3절).
그래서 소리도 누가 쥐고 있는지를 먼저 말한다. 두 VEIL 은 같은 솔에서 운다. 옛 VEIL 은 솔에 반음 위를 겹쳐 서로 부딪히며 거칠게 울고,
우리 VEIL 은 솔과 레와 높은 솔을 맑게 겹친다. 이어받는 소리는 부딪히던 반음이 풀려 맑아지는 모양이고, 도로 빼앗기는 소리는 그 반대다.
왜 이렇게 지었는지는 docs/design/sfx_map.md 의 "끊고 잇기" 절에 있다.
"""

import numpy as np

from night_sound import R, TAU, Made, at_, db, drop, filt
from sfx_kit import (DO5, RE4, RE5, RE6, SOL3, SOL4, SOL5, air, arcs, aside, blast, clock, fan, flicker, gate, groan, here, here_, hinge, hump, later, mass, metal, motor, one_, push, scale,
                     strike, swarm, swoop, thud, voice)

GRIP = (98.0, 104.0)                # 옛 VEIL 의 두 음. 솔과 그 반음 위
TOUCH = 0.20                        # 접속함의 등이 두 번 깜빡이고 켜지기까지(초). CutBox.wake 를 부른 때에서 잰 것이다
SEIZE = 0.24                        # 빼앗긴 장치의 접점이 떨어지는 때
LOCK = 0.43                         # 포탑의 조준선이 굳는 때. CutGun 은 0.44초, FinalGun 은 0.42초이다
AIMED = 0.62                        # 쏘는 때


def unit(x: np.ndarray) -> np.ndarray:
    return x / np.sqrt((x**2).mean() + 1e-12)


# ── 누가 쥐고 있는가 ──────────────────────────────────────────

def violet(n: int, up: np.ndarray | float = 1.0, hi: float = 1400.0) -> np.ndarray:
    """옛 VEIL 이 쥔 케이블의 울림. 솔과 반음 위의 음이 저마다 배음을 거느리고 부딪힌다. 배음이 높을수록 빨리 부딪혀서 1초에 서른 번쯤 거칠게 떨린다.
    up 은 순간마다 높이에 곱하는 배다."""
    up = np.broadcast_to(np.asarray(up, float), n)
    return unit(sum(voice(hz * up, 14, 150, hi) for hz in GRIP))


def cyan(n: int, up: np.ndarray | float = 1.0, seed: int = 0) -> np.ndarray:
    """우리 VEIL 이 쥔 케이블의 울림. 솔과 레와 높은 솔이 맑게 겹치고, 살짝 어긋난 짝이 1초에 한 번쯤 숨 쉬듯 일렁인다."""
    up = np.broadcast_to(np.asarray(up, float), n)
    m = Made(2090 + seed)
    out = np.zeros(n)
    for hz, g in ((SOL3, 1.0), (RE4, 0.72), (SOL4, 0.80), (RE5, 0.26), (SOL5, 0.14)):
        for off in (-0.5, 0.5):
            out += g * np.sin(TAU * np.cumsum((hz + off) * up) / R + m.r.uniform(0, TAU))
    return unit(out)


def sing(n: int, hz: np.ndarray, fall: float) -> np.ndarray:
    """VEIL 의 맑은 음. 유리막대를 솜으로 문지른 것처럼 배음이 거의 없고, 때리지 않으므로 부드럽게 솟는다."""
    t = clock(n)
    phase = TAU * np.cumsum(np.broadcast_to(np.asarray(hz, float), n)) / R
    out = np.zeros(n)
    for h, g, k in ((1, 1.0, 1.0), (2, 0.22, 0.60), (3, 0.09, 0.40), (4, 0.03, 0.30)):
        out += g * (np.sin(h * phase) + 0.7 * np.sin(1.0017 * h * phase + 0.5)) * np.exp(-t / (fall * k))
    return out * np.minimum(t / 0.012, 1) / 1.7


# ── 접속함 ──────────────────────────────────────────────────

def case(m: Made, n: int, hollow: float, u: float, fall: float, soft: float = 0.7) -> np.ndarray:
    """속이 빈 강철 함이 맞은 소리. 얇은 철판의 높이가 빽빽하게 울다가 금방 멎고, 함 속의 공기가 hollow 의 높이로 텅 하고 남는다.
    방패는 두꺼운 쇠판이라 맑고 길게 우는데, 함은 둔하고 짧다. 그 차이로 가른다."""
    t = clock(n)
    inside = (np.sin(TAU * hollow * t) + 0.42 * np.sin(TAU * hollow * 2.0 * t + 0.6)) * np.exp(-t / (fall * 1.5)) * np.minimum(t / 0.0012, 1)
    return 0.80 * mass(m, n, 271, 330, 2900, 17, fall, soft, 0.25, 0.55, u) + 0.72 * inside


def box_knock(i: int) -> np.ndarray:
    """접속함에 첫 총알이 맞았다. 속이 빈 강철 함이 텅 하고 낮은 솔로 운다. 아직 단단해서 아무것도 덜그럭거리지 않는다."""
    m = Made(2000 + i)
    n = int(0.40 * R)
    return here(filt(case(m, n, SOL3, [1.0, 0.975][i], 0.030), 130, 6500, 2), 0.16, n, i)


def box_loose(i: int) -> np.ndarray:
    """둘째 총알이 맞았다. 같은 함이 이번에는 다섯 음 위의 레로 울고, 경첩이 나간 뚜껑이 달그락거리고, 갇혀 있던 보랏빛이 지직거리며 샌다. 한 발만 더 맞히면 뜯긴다는 뜻이다."""
    m = Made(2010 + i)
    n = int(0.50 * R)
    t = clock(n)
    out = case(m, n, RE4, [1.22, 1.19][i], 0.030)
    lid = [[1240, 0.020, 0.8], [1910, 0.016, 1.0], [2870, 0.010, 0.7], [4300, 0.006, 0.4]]
    for sec, g in ((0.060, 0.62), (0.112, 0.48), (0.152, 0.34), (0.182, 0.22)):
        out += at_(g * strike(m, int(0.10 * R), scale(lid, 1 + 0.02 * m.r.uniform(-1, 1)), 0.35), sec + 0.004 * i, n)
    leak = violet(n, 1.5, 2600) * hump(later(t, 0.020), 0.050, 0.110)
    out += 0.34 * leak + 0.26 * arcs(m, n, 105, 1800, 7000, 0.45) * np.exp(-t / 0.13)
    return here(filt(out, 120, 7500, 2), 0.16, n, i)


def severed(ours: bool, i: int) -> np.ndarray:
    """셋째 총알에 접속함이 뜯기고 케이블이 끊긴다. 철판이 우지직 찢기고, 끊어진 심에서 전기가 여섯 번 지직거리며 붙었다 떨어지는데 붙을 때마다 울림이 낮아지고 성겨진다.
    크게 부풀었다 꺼지는 모양이면 폭발로 들리므로, 토막토막 끊기며 죽어 가는 모양으로 짓는다. 풀린 끝이 허공을 휙 돌아 바닥을 때리는 소리가 작게 남는다.
    큰 소리는 모두 0.36초 안에 끝난다. 그다음의 빈 박자에 VEIL 의 빛이 들어온다. ours 는 VEIL 의 회선을 끊을 때의 것이다. 꺼지는 울림이 맑다."""
    m = Made(2020 + i + 5 * ours)
    n = int(0.95 * R)
    t = clock(n)
    u = [1.0, 0.96][i]
    k = int(0.20 * R)
    tk = clock(k)
    rend = groan(m, k, u * 900 * 2 ** (-1.1 * np.clip(tk / 0.12, 0, 1)), [1.0, 1.52, 2.17, 2.90, 4.10], 0.045) * hump(tk, 0.012, 0.034)
    shreds = swarm(m, n, 12, 0.002, 0.026, 1100, 4400, 0.0060)
    pull = (0.40 if ours else 0.62) * one_(thud(m, n, 210 * u, 92, 40, 26, 0.35)) + 0.75 * one_(hinge(m, n, 262.0 * u, 0.045, 0.6))
    dying = np.zeros(n)
    for a, (sec, g) in enumerate(((0.012, 1.0), (0.062, 0.92), (0.116, 0.80), (0.176, 0.64), (0.242, 0.46), (0.314, 0.28))):
        q = int(0.075 * R)
        tq = clock(q)
        hz = (2.0 if ours else 1.5) * 2 ** (-0.40 * a - 1.2 * tq)                                  # 붙을 때마다 다섯 반음쯤 낮아진다
        tone = cyan(q, hz, a) if ours else violet(q, hz, 2300)
        bite = arcs(m, q, 260, 1500, 7000, 0.2) * np.exp(-tq / 0.010)
        dying += at_(g * (tone * gate(tq, 0.003, (0.016 if ours else 0.012) + 0.002 * a) + (0.30 if ours else 0.62) * bite), sec, n)
    whip = swoop(m, n, 1700 * 2 ** (-1.3 * np.clip(later(t, 0.07) / 0.2, 0, 1)), 0.25) * hump(later(t, 0.055), 0.060, 0.050)
    slap = at_(mass(m, int(0.12 * R), 281, 170, 950, 11, 0.016, 3.5, 0.2, 0.6, u), 0.420 + 0.012 * i, n)
    out = 0.20 * at_(rend, 0, n) + 0.42 * one_(shreds) + 0.85 * pull + (0.78 if ours else 0.60) * dying + 0.05 * whip + 0.20 * slap
    return here(filt(np.tanh(out * 1.1), 75, 8500, 2), 0.09, n, i)


def line_cut(i: int) -> np.ndarray:
    return severed(False, i)


def veil_cut(_: int) -> np.ndarray:
    return severed(True, 0)


def box_lid(i: int) -> np.ndarray:
    """뜯겨 나간 뚜껑이 바닥에 떨어진다. 얇은 철판이라 가볍고 높게 달그라앙 하고 몇 번 튀다 눕는다."""
    m = Made(2030 + i)
    n = int(0.62 * R)
    out = np.zeros(n)
    sheet = [[930, 0.050, 0.7], [1420, 0.045, 1.0], [1437, 0.043, 0.6], [2180, 0.034, 0.9], [3050, 0.022, 0.6], [4400, 0.012, 0.35]]
    when, gap = 0.0, 0.125
    for a in range(7):
        out += at_(0.78**a * strike(m, int(0.22 * R), scale(sheet, m.r.uniform(0.95, 1.06), 0.72**a), 0.45), when, n)
        when += gap * m.r.uniform(0.93, 1.07)
        gap *= 0.66
    return here(filt(out, 300, 7000, 2), 0.18, n, i)


def box_drop(i: int) -> np.ndarray:
    """떨어진 함이 바닥에 부딪힌다. 맞을 때 울던 그 함이 바닥에 눌려 둔하게 더컹 하고, 떨어져 나온 조임쇠와 속의 부품이 뒤따라 쩔그럭거린다. 튈 때마다 부르는 쪽이 줄인다."""
    m = Made(2035 + i)
    n = int(0.46 * R)
    u = [1.0, 0.95][i]
    out = 0.80 * case(m, n, 165.0, 0.86 * u, 0.034, 1.3) + 0.55 * mass(m, n, 283, 100, 620, 13, 0.022, 3.0, 0.25, 0.6, u)
    clip = [[1130, 0.034, 0.9], [1690, 0.030, 1.0], [2540, 0.019, 0.6], [3600, 0.010, 0.3]]
    for sec, g in ((0.046, 0.52), (0.094, 0.40), (0.150, 0.26)):
        out += at_(g * strike(m, int(0.16 * R), scale(clip, u * m.r.uniform(0.96, 1.04)), 0.5), sec + 0.005 * i, n)
    return here(filt(out, 80, 6000, 2), 0.18, n, i)


# ── VEIL 이 이어받는다 ────────────────────────────────────────

def veil_take(_: int) -> np.ndarray:
    """VEIL 이 장치를 이어받는다. 요원의 등에서 빛의 실이 스윽 뽑혀 올라가 0.2초 만에 닿고, 접점이 딸깍 붙고, 옛 VEIL 이 남긴 반음의 부딪힘이 스르르 풀려
    맑은 솔과 레로 가라앉는다. 어느 장치에서나 이 소리 하나만 난다. 높이도 크기도 흔들지 않는다."""
    m = Made(2040)
    n = int(1.70 * R)
    t = clock(n)
    u = np.clip(t / TOUCH, 0, 1)
    on = np.minimum(t / 0.008, 1) * np.clip((TOUCH + 0.012 - t) / 0.012, 0, 1)
    phase = TAU * np.cumsum(RE4 * 2 ** (2.0 * u**1.35)) / R
    thread = (np.sin(phase) + 0.35 * np.sin(2 * phase + 0.6) + 0.14 * np.sin(3 * phase + 1.1)) * db(-13 * (1 - u)) * on
    silk = swoop(m, n, 2300 * 2 ** (1.1 * u), 0.32) * flicker(m, n, 20, 70, 0.7) * db(-12 * (1 - u)) * on      # 천이 스치는 결. VEIL 은 천을 두른 얼굴이다
    draw = 0.60 * thread + 0.075 * silk
    near = np.stack([draw * (1.0 - 0.42 * u), draw * (0.58 + 0.42 * u)], 1)                                    # 등에서 나와 바깥으로 나간다
    click = [[1568, 0.013, 1.0], [2352, 0.010, 0.8], [3140, 0.007, 0.5]]
    tick = at_(strike(m, int(0.08 * R), click, 0.45), TOUCH, n) + at_(0.7 * strike(m, int(0.08 * R), scale(click, 1.122), 0.45), TOUCH + 0.034, n)
    k = n - int(TOUCH * R)
    s = clock(k)
    ease = np.exp(-s / 0.040)                                                                                  # 부딪히던 반음이 풀리는 빠르기
    chord = np.zeros((n, 2))
    for hz, off, g, side, fall in ((SOL4, 1.0, 1.00, 0.42, 0.42), (RE5, -1.0, 0.85, 0.60, 0.38), (SOL5, 1.0, 0.30, 0.34, 0.26), (SOL3, 1.0, 0.50, 0.50, 0.46)):
        chord += aside(at_(g * sing(k, hz * 2 ** (off * ease / 12), fall), TOUCH, n), side)
    pad = 0.55 * air(n, SOL4, 0.10, 0.36, 2041, 0.5) + 0.42 * air(n, RE5, 0.12, 0.34, 2042, 0.5)
    pad = np.stack([at_(c, TOUCH, n) for c in pad.T], 1)
    return here_(filt_(1.00 * near + 0.24 * one_(tick)[:, None] + 0.42 * chord + 0.20 * pad, 130, 8000), 0.30, n, 1)


def filt_(x: np.ndarray, lo: float, hi: float) -> np.ndarray:
    return np.stack([filt(c, lo, hi, 2) for c in x.T], 1)


def line_retake(_: int) -> np.ndarray:
    """옛 VEIL 이 장치를 도로 빼앗는다. 이어받는 소리를 거꾸로 놓은 모양이다. 맑던 솔과 레가 한 옥타브 넘게 끌려 내려가며 거칠어지고, 무거운 접점이 철컹 떨어지는 순간
    반음으로 부딪히는 보랏빛 울림이 솟아올라 0.7초에 뚝 멎는다. 이어받을 때는 실이 뽑혀 나가고, 빼앗길 때는 풀려 돌아온다."""
    m = Made(2050)
    n = int(1.25 * R)
    t = clock(n)
    u = np.clip(t / SEIZE, 0, 1) ** 1.2
    a, b = SOL4 * 2 ** (-1.0 * u), RE5 * 2 ** (-1.497 * u)                                                      # 196Hz 와 208Hz 로 떨어져 서로 부딪힌다
    pure = np.sin(TAU * np.cumsum(a) / R) + 0.9 * np.sin(TAU * np.cumsum(b) / R)
    rough = voice(a, 9, 150, 2400) + voice(b, 9, 150, 2400)
    dragged = ((1 - u) * pure / 1.4 + 0.8 * u * unit(rough)) * np.minimum(t / 0.010, 1) * np.clip((SEIZE + 0.03 - t) / 0.03, 0, 1)
    s = later(t, SEIZE)
    grip = violet(n, 1 + 0.26 * np.clip(s / 0.45, 0, 1), 1900) * np.clip(s / 0.012, 0, 1) * (0.42 + 0.58 * np.clip(s / 0.42, 0, 1) ** 1.6) * np.clip((0.70 - t) / 0.025, 0, 1)
    clack = at_(one_(hinge(m, int(0.6 * R), 147.0, 0.060, 1.0) + 0.45 * metal(m, int(0.6 * R), 291, 470.0, 12, 0.050, 5.0, 0.3)), SEIZE, n)
    silk = swoop(m, n, 4600 * 2 ** (-2.0 * u), 0.32) * flicker(m, n, 20, 70, 0.7) * hump(t, 0.05, 0.07)
    out = 0.46 * dragged + 0.40 * grip + 0.80 * clack + 0.075 * silk
    return here(filt(np.tanh(out * 1.1), 75, 7000, 2), 0.22, n, 2, True)


def old_breath(_: int) -> np.ndarray:
    """옛 VEIL 이 입을 연다. 케이블의 울림이 사람의 목처럼 울리며 "어" 하고 벌어졌다가 닫힌다. 말이 되지 못한 목소리라 섬뜩하지만, 갑자기 커지지 않으므로 놀라게 하지는 않는다."""
    n = int(1.50 * R)
    t = clock(n)
    wide = np.exp(-0.5 * ((t - 0.62) / 0.27) ** 2)                                                              # 입이 벌어진 정도
    f1, f2, f3 = 300 + 420 * wide, 850 + 330 * wide, 2350 + 150 * wide
    out = np.zeros(n)
    for a, base in enumerate(GRIP):
        hz = base * (0.96 + 0.05 * wide) * (1 + 0.004 * np.sin(TAU * 4.7 * t + a))
        phase = TAU * np.cumsum(hz) / R
        for h in range(1, 28):
            f = h * hz
            lips = sum(g / (1 + ((f - c) / w) ** 2) for c, w, g in ((f1, 70, 1.0), (f2, 95, 0.62), (f3, 150, 0.22)))
            out += np.sin(phase * h + 0.7 * h * h + a) * (lips + 0.03) / h**0.35
    out = unit(out) * np.clip(t / 0.18, 0, 1) ** 1.5 * (0.25 + 0.75 * wide) * np.exp(-later(t, 0.95) / 0.13)
    return here(filt(out, 90, 3600, 2), 0.34, n, 3, True)


# ── 포탑 ────────────────────────────────────────────────────

def turret_turn(_: int) -> np.ndarray:
    """축 늘어졌던 포탑이 깨어나 적 쪽으로 돌아선다. 작은 모터가 위잉 하고 0.16초를 돌고, 총몸이 척 멎고, 맑은 솔이 한 번 켜진다. 바로 뒤에 쏜다."""
    m = Made(2100)
    n = int(0.46 * R)
    t = clock(n)
    run = np.clip(t / 0.02, 0, 1) * np.clip((0.165 - t) / 0.02, 0, 1)
    out = 0.32 * motor(m, n, 110 + 190 * np.sin(np.pi * np.clip(t / 0.18, 0, 1)) ** 0.8, 3200) * run
    out += at_(0.95 * one_(strike(m, int(0.2 * R), [[560, 0.024, 1.0], [905, 0.020, 0.9], [1490, 0.014, 0.8], [2440, 0.009, 0.5]], 0.5)), 0.158, n)
    out += at_(0.24 * sing(int(0.28 * R), SOL5, 0.075), 0.158, n)
    return here(filt(out, 150, 7500, 2), 0.14, n, 0)


def turret_aim(_: int) -> np.ndarray:
    """옛 VEIL 의 포탑이 요원을 겨눈다. 짧은 모터가 가로로 지잉, 세로로 지잉 두 번 돌고, 선이 굳는 0.43초에 총몸이 착 물리고, 충전된 음 하나가 곧게 남았다가 쏘는 순간에 멎는다.
    저격수는 똑딱이가 빨라지고 포탑은 모터가 두 번 돈다. 부르는 쪽은 겨눔이 깨지면 멎게 한다."""
    m = Made(2110)
    n = int((AIMED + 0.10) * R)
    t = clock(n)
    out = np.zeros(n)
    for start, secs, lo, hi in ((0.0, 0.165, 250.0, 330.0), (0.215, 0.185, 330.0, 470.0)):
        run = np.clip((t - start) / 0.012, 0, 1) * np.clip((start + secs - t) / 0.012, 0, 1)
        hz = lo + (hi - lo) * np.clip((t - start) / secs, 0, 1)
        gear = voice(hz, 12, 500, 4200) * (0.72 + 0.28 * np.sin(TAU * np.cumsum(hz / 6) / R))
        out += 0.42 * unit(gear) * run
    latch = [[1040, 0.024, 0.9], [1570, 0.028, 1.0], [2350, 0.018, 0.8], [3600, 0.010, 0.4]]
    out += at_(1.35 * one_(strike(m, int(0.16 * R), latch, 0.4)), LOCK, n)
    hold = np.clip((t - LOCK) / 0.02, 0, 1) * np.clip((AIMED - t) / 0.008, 0, 1)
    out += 0.34 * (np.sin(TAU * 2093 * t) + 0.6 * np.sin(TAU * 2131 * t + 1.0) + 0.35 * np.sin(TAU * 1046.5 * t)) * hold
    return here(filt(np.tanh(out), 300, 7000, 2), 0.08, n, 0)


def gun_ours(i: int) -> np.ndarray:
    """VEIL 이 쥔 포탑이 경비를 쏜다. 화약보다 총열이 앞선다. 짧게 탁 하고 쏘면 가는 총열이 높은 레와 솔로 핑 하고 0.2초를 운다.
    세 발을 이어 쏘므로 핑핑핑 하고 들린다. 요원의 총과 경비의 총에는 음이 없어서, 음이 들리면 우리 편이 쏜 것이다."""
    m = Made(2120 + i)
    n = int(0.46 * R)
    t = clock(n)
    u = [1.0, 0.99, 1.01][i]
    out = 1.2 * filt(blast(t, 0.9 / u), 300, 6500, 1)
    out += fan(m, n, [[520 * u, 0.30, 0.0004, 0.012], [1100 * u, 0.50, 0.0003, 0.010], [2300 * u, 0.46, 0.0003, 0.008], [4200 * u, 0.24, 0.0002, 0.005]], 0.2)
    out = push(out, 1.7)
    ring = strike(m, n, [[RE6, 0.105, 1.0], [SOL5 * 2.0, 0.090, 0.75], [RE6 * 2.0, 0.050, 0.40], [SOL5, 0.080, 0.30]], 0.30)
    return here(filt(0.72 * out + 0.95 * one_(ring), 260, 9000, 2), 0.12, n, i + 1)


# ── 열차 ────────────────────────────────────────────────────

def train_call(_: int) -> np.ndarray:
    """VEIL 이 부른 열차가 왼쪽 굴에서 경적을 울린다. 솔과 레와 솔을 함께 부는 공기 나팔이라 VEIL 의 화음이 열차의 목소리로 들린다.
    옛 VEIL 의 열차는 경적 없이 덮친다. 알려 주는 쪽과 알려 주지 않는 쪽의 차이다."""
    m = Made(2130)
    n = int(1.35 * R)
    t = clock(n)
    blow = np.clip(t / 0.045, 0, 1) * np.where(t < 0.52, 1.0, np.exp(-later(t, 0.52) / 0.060))
    bend = 2 ** ((-0.55 * np.exp(-t / 0.030) - 0.45 * np.clip(later(t, 0.50) / 0.12, 0, 1)) / 12)      # 공기가 차오를 때 음이 밀려 올라오고 끝에서 처진다
    out = np.zeros((n, 2))
    for hz, g, side in ((SOL3, 0.9, 0.34), (RE4, 1.0, 0.40), (SOL4, 0.85, 0.30)):
        out += aside(g * unit(voice(hz * bend * (1 + 0.002 * np.sin(TAU * 5.5 * t + hz)), 12, 220, 2300)) * blow, side)
    out += aside(0.10 * m.noise(n, 500, 3000) * blow, 0.35)
    near = np.stack([filt(c, 150, 700 + 2600 * 0.6, 2) for c in out.T], 1)
    far = np.stack([at_(filt(near.mean(1), 200, 1400, 1), sec, n) for sec in (0.115, 0.160)], 1)      # 굴이 늦게 되받는다
    return here_(0.42 * near + 0.26 * far, 0.55, n, 3)


def hiss(m: Made, n: int, start: float, secs: float, hz: float) -> np.ndarray:
    """제동 관에서 눌린 공기가 빠진다. 처음에 세게 나오고 높이가 처진다."""
    t = clock(n)
    s = later(t, start)
    return swoop(m, n, hz * 2 ** (-0.7 * np.clip(s / secs, 0, 1)), 0.45) * np.clip(s / 0.030, 0, 1) * np.exp(-s / (0.36 * secs)) * flicker(m, n, 14, 45, 0.35)


def coupler(m: Made, n: int, u: float) -> np.ndarray:
    """화물차 사이의 쇠고리가 부딪힌다"""
    return one_(0.8 * hinge(m, n, 128.0 * u, 0.050, 1.4) + 0.9 * mass(m, n, 301, 80, 760, 14, 0.030, 2.0, 0.3, 0.6, u))


def train_stop(_: int) -> np.ndarray:
    """열차가 멎는다. 차가 앞에서부터 차례로 밀려 덜컹덜컹 부딪히고, 제동 관의 공기가 푸쉬이 하고 길게 빠진다. 이제 올라타도 된다는 뜻이다."""
    m = Made(2140)
    n = int(1.40 * R)
    out = np.zeros(n)
    for sec, g, u in ((0.0, 1.0, 1.0), (0.085, 0.66, 1.07), (0.155, 0.42, 0.95), (0.215, 0.26, 1.1)):
        out += at_(g * coupler(m, int(0.3 * R), u), sec, n)
    out += 0.20 * hiss(m, n, 0.13, 1.00, 4300)
    return here(filt(out, 60, 9000, 2), 0.24, n, 2, True)


def train_go(_: int) -> np.ndarray:
    """열차가 떠난다. 제동이 츠읏 풀리고, 늘어져 있던 쇠고리가 0.26초부터 앞에서 뒤로 차례로 당겨지고, 전동기가 낮은 데서부터 올라간다. 그 뒤는 이어지는 바퀴 소리(train_roll)가 맡는다.
    앞의 0.3초를 비워 둔 까닭은, 열차를 되찾을 때 이 소리가 VEIL 이 이어받는 소리(veil_take)의 맑은 음과 같은 때에 나기 때문이다."""
    m = Made(2150)
    n = int(1.95 * R)
    t = clock(n)
    out = 0.20 * hiss(m, n, 0.0, 0.34, 5200)
    for a, (sec, g) in enumerate(((0.260, 0.85), (0.350, 0.75), (0.425, 0.62), (0.490, 0.50), (0.550, 0.38))):
        out += at_(g * coupler(m, int(0.3 * R), 1.0 - 0.03 * a), sec, n)
    hz = 58 + 150 * np.clip(later(t, 0.30) / 1.4, 0, 1) ** 0.9
    out += 0.30 * motor(m, n, hz, 1500) * np.clip(later(t, 0.32) / 0.22, 0, 1) * np.clip((1.82 - t) / 0.55, 0, 1)
    return here(filt(out, 50, 9000, 2), 0.20, n, 2, True)


def train_grab(_: int) -> np.ndarray:
    """달리던 열차가 갑자기 붙잡힌다. 빼앗기는 소리(line_retake)의 접점이 떨어지는 때에 맞춰, 뒤의 차들이 앞차를 쾅, 쾅, 쾅 들이받으며 쏠리고 제동 집게가 바퀴를 물어 쇳소리가 끼익 치솟는다.
    이어지는 비명은 train_brake 가 맡는다."""
    m = Made(2160)
    n = int(1.25 * R)
    t = clock(n)
    out = np.zeros(n)
    for a, (sec, g) in enumerate(((SEIZE, 1.0), (SEIZE + 0.092, 0.88), (SEIZE + 0.172, 0.74), (SEIZE + 0.240, 0.60), (SEIZE + 0.298, 0.46))):
        out += at_(g * coupler(m, int(0.34 * R), 1.0 + 0.07 * a), sec, n)
    hz = 900 * 2 ** (0.85 * np.clip(later(t, 0.10) / 0.30, 0, 1))
    out += 0.30 * groan(m, n, hz, [1.0, 1.51, 1.97, 2.64], 0.012) * hump(later(t, 0.10), 0.20, 0.20) * flicker(m, n, 9, 30, 0.6)
    return here(filt(push(out, 1.3), 60, 7000, 2), 0.24, n, 1, True)


def train_slam(i: int) -> np.ndarray:
    """열차의 앞머리가 사람을 친다. 살과 방탄 장비가 퍽 하고 눌리고 앞판이 텅 하고 운다. 부서진 장비가 선로로 쏟아져 0.6초 동안 자갈처럼 구르며 멀어진다.
    총알에 쓰러질 때보다 한참 무겁고 길다. 쇠집게가 바닥을 찍는 소리(hand_slam)는 찍고 바로 멎지만 이쪽은 구르는 꼬리가 길다."""
    m = Made(2170 + i)
    n = int(1.10 * R)
    u = [1.0, 0.95][i]
    out = np.zeros(n)
    for sec, g, v, soft in ((0.0, 1.0, 1.0, 3.0), (0.125 + 0.008 * i, 0.42, 1.25, 4.5)):
        k = int(0.30 * R)
        body = 1.0 * mass(m, k, 311, 112, 760, 17, 0.040, soft, 0.10, 0.5, u * v) + 0.35 * one_(drop(k, 150 * u, 66 * u, 26, 17.0))
        out += at_(g * push(body, 1.5), sec, n)
    hull = one_(strike(m, n, [[331 * u, 0.100, 0.8], [547 * u, 0.090, 1.0], [880 * u, 0.064, 0.8], [1390 * u, 0.040, 0.6]], 1.1))
    gear = one_(swarm(m, n, 26, 0.060, 0.300, 900, 3600, 0.0085))
    return here(filt(out + 0.36 * hull + 0.50 * gear, 65, 6500, 2), 0.18, n, i)


def periodic(m: Made, n: int, rate: int, lo: float, hi: float, tilt: float) -> np.ndarray:
    """끝과 처음이 그대로 이어지는 잡음"""
    f = np.fft.rfftfreq(n, 1 / rate)
    shape = np.where((f >= lo) & (f <= hi), (lo / np.maximum(f, 1)) ** tilt, 0.0)
    return unit(np.fft.irfft(shape * m.r.uniform(0.5, 1.0, len(f)) * np.exp(1j * m.r.uniform(0, TAU, len(f))), n))


def wrapped(x: np.ndarray, start: int, n: int) -> np.ndarray:
    """start 에서 시작한 소리를 n 의 고리에 얹는다. 넘친 꼬리는 앞으로 돌아온다."""
    out = np.zeros(n)
    np.add.at(out, (start + np.arange(len(x))) % n, x)
    return out


SLOW = 11025                        # 되풀이되는 소리는 눌러 담지 않으므로 거칠게 담는다. 5.5kHz 까지 남는다


# ── 무너지는 갱도(scripts/cut/CaveIn.gd) ─────────────────────────────

def cave_creak(i: int) -> np.ndarray:
    """천장이 무너지기 0.75초 전. 굵은 갱목이 뚝 하고 첫 금이 간 뒤 끄으으 하고 울다가 점점 빨라지고, 쇠 버팀목이 휘며 낮게 신음하고, 나뭇결이 뚝, 뚝 터지다가 마지막에 우지끈 부러진다. 이 소리를 듣고 뛴다.
    나무가 우는 소리는 결이 걸렸다 미끄러지기를 되풀이하는 것이라, 고른 음이 아니라 고르지 않은 두드림을 빠르게 이어서 짓는다."""
    m = Made(2500 + i)
    n = int(1.05 * R)
    t = clock(n)
    u = [1.0, 0.97, 1.03][i]
    k = int(0.05 * R)
    beam = one_(mass(m, k, 701, 170, 1900, 15, 0.011, 0.9, 0.15, 0.45, u))
    when, sec = [], 0.0
    while sec < 0.74:                                                                          # 걸렸다 미끄러지는 사이가 갈수록 짧아진다
        when.append(sec)
        sec += m.r.uniform(0.86, 1.14) / (26 + 62 * (sec / 0.74) ** 1.5)
    out = np.zeros(n)
    for sec in when:
        out += at_((0.42 + 0.50 * sec / 0.74) * m.r.uniform(0.7, 1.0) * beam, sec, n)
    bend = u * 255 * 2 ** (0.45 * np.clip(t / 0.7, 0, 1) ** 2) * (1 + 0.035 * flicker(Made(2508), n, 5, 19, 1.0))
    out = np.tanh(1.3 * out) + 0.52 * one_(groan(m, n, bend, [1.0, 1.52, 2.31, 3.17, 4.4], 0.045)) * np.minimum(t / 0.10, 1) * np.where(t < 0.76, 1.0, np.exp(-(t - 0.76) / 0.05))
    for sec, g in ((0.0, 1.30), (0.215, 0.62), (0.455, 0.74), (0.745, 1.45), (0.772, 0.95), (0.806, 0.70)):       # 결이 터진다. 끝의 셋은 한꺼번에 우지끈이다
        sec += m.r.uniform(-0.012, 0.012) if 0 < sec < 0.7 else 0.0
        out += at_(g * (0.75 * one_(strike(m, int(0.12 * R), [[640 * u, 0.012, 1.0], [1130 * u, 0.010, 0.9], [1890 * u, 0.007, 0.8], [3050 * u, 0.004, 0.6]], 0.25)) + 0.55 * mass(m, int(0.12 * R), 702, 130, 900, 11, 0.020, 1.4, 0.3)), sec, n)
    out += 0.24 * one_(swarm(Made(2509), n, 16, 0.10, 0.45, 900, 3600, 0.0035))                              # 틈으로 자갈이 흘러내린다
    return here(filt(out, 95, 5600, 2), 0.24, n, 2)


def cave_fall(i: int) -> np.ndarray:
    """천장 한 칸이 통째로 내려앉는다. 수십 톤의 바위판이 쿠웅 하고 바닥을 치고, 집채만 한 덩이들이 그 위로 쿵, 쿠궁 포개지고, 잔돌이 와르르 구르다가 멎고, 밀려난 공기와 먼지가 갱도를 훑고 지나간다.
    폭발과 가르는 것은 앞머리다. 터지는 바람이 없고, 무거운 것이 여러 번 떨어진다."""
    m = Made(2510 + i)
    n = int(1.75 * R)
    t = clock(n)
    u = [1.0, 0.95, 1.06][i]
    slab = push(0.75 * one_(drop(n, 118 * u, 43 * u, 13, 7.0)) + 1.0 * mass(m, n, 711, 74, 1100, 24, 0.105, 2.4, 0.30, 0.55, u), 2.2)
    out = 1.0 * slab
    k = int(0.5 * R)
    for a, (sec, g, lo) in enumerate(((0.110, 0.80, 118), (0.205, 0.66, 92), (0.335, 0.72, 104), (0.520, 0.46, 135), (0.700, 0.34, 120))):
        sec += m.r.uniform(-0.012, 0.012)
        out += at_(g * push(mass(m, k, 712 + a, lo * u, 1300, 17, 0.060, 1.8, 0.30, 0.6), 1.5), sec, n)
    order = np.random.default_rng(2510).uniform(0, 1, 34)                                       # 잔돌의 크기와 차례는 변주끼리 같다
    for a in range(34):
        when = 0.05 + 1.15 * ((a + 0.5) / 34) ** 1.25 + m.r.uniform(-0.008, 0.008)
        lo = 230 + 760 * order[a] ** 1.5
        out += at_((0.20 + 0.34 * (1 - order[a])) * np.exp(-1.25 * when) * mass(m, int(0.12 * R), 721 + a % 6, lo, lo * 5, 8, 0.016, 0.8, 0.30, 0.55), max(when, 0), n)
    out += 0.34 * one_(swoop(m, n, 620 * 2 ** (-1.4 * np.clip(t / 1.2, 0, 1)), 0.95)) * hump(later(t, 0.03), 0.09, 0.42) * flicker(m, n, 5, 22, 0.9)
    return here(filt(np.tanh(out), 48, 4800, 2), 0.32, n, i, True)


def cave_rumble() -> np.ndarray:
    """무너지는 앞머리의 낮은 울림. 땅속에서 바위가 서로 갈리며 우르르릉 끓고, 가끔 큰 덩이가 둥 하고 부딪힌다. 가까울수록 부르는 쪽이 키운다.
    땅의 울림은 60Hz 아래에 있지만 작은 스피커에서는 거기가 나지 않으므로, 바위가 갈리는 150~900Hz 를 함께 둔다."""
    m = Made(2520)
    n = int(2.4 * SLOW)
    t = np.arange(n) / SLOW
    wave = lambda k, ph: np.sin(TAU * k * t / 2.4 + ph)                                        # 고리를 k 번 도는 물결
    boil = np.clip(1 + 0.30 * wave(5, 0.4) + 0.24 * wave(9, 2.1) + 0.20 * wave(17, 1.2) + 0.16 * wave(31, 0.2), 0.1, None)
    out = 0.72 * periodic(m, n, SLOW, 38, 150, 0.4) * np.clip(1 + 0.22 * wave(3, 1.0) + 0.18 * wave(7, 2.7), 0.1, None)
    out += 0.62 * periodic(m, n, SLOW, 150, 880, 0.6) * boil + 0.10 * periodic(m, n, SLOW, 900, 3200, 0.6) * boil**2
    for a in range(11):
        lo = m.r.uniform(80, 210)
        x = coarse(mass(m, int(0.45 * R), 731 + a % 5, lo, lo * 9, 13, 0.055, 2.2, 0.35, 0.6))
        out += wrapped(m.r.uniform(0.7, 1.7) * one_(x), int((a + m.r.uniform(0.1, 0.8)) / 11 * n), n)
    return np.tanh(out * 0.55)


def coarse(x: np.ndarray) -> np.ndarray:
    """R 로 지은 소리를 SLOW 로 성기게"""
    return filt(x, 25, 5000, 4)[:: R // SLOW]


def train_roll() -> np.ndarray:
    """달리는 열차의 지붕. 이음매를 넘는 바퀴가 덜컹덜컹 두 번씩 1.8초에 세 번 울고, 그 밑으로 레일이 낮게 구르고, 귀에는 바람이 스친다. 빠르기는 부르는 쪽이 높이로 바꾼다."""
    m = Made(2180)
    n = int(1.8 * SLOW)
    t = np.arange(n) / SLOW
    wave = lambda k, ph: np.sin(TAU * k * t / 1.8 + ph)                                       # 고리를 k 번 도는 물결
    roll = 0.62 * periodic(m, n, SLOW, 55, 420, 0.7) * (1 + 0.16 * wave(4, 0.3) + 0.12 * wave(7, 1.9))
    wind = 0.30 * periodic(m, n, SLOW, 420, 4200, 0.75) * (1 + 0.24 * wave(2, 0.9) + 0.18 * wave(5, 2.2) + 0.10 * wave(11, 0.4))
    hum = 0.13 * sum(np.sin(TAU * round(hz * 1.8) / 1.8 * t + k) for k, hz in enumerate((118, 236, 354, 590, 826)))
    out = roll + wind + hum
    wheel = [[96, 0.050, 1.0], [171, 0.044, 1.0], [287, 0.034, 0.9], [506, 0.024, 0.8], [880, 0.015, 0.6], [1560, 0.008, 0.35]]
    for a in range(3):
        for sec, g in ((0.02, 1.0), (0.138, 0.74)):
            x = coarse(strike(m, int(0.4 * R), scale(wheel, m.r.uniform(0.96, 1.05)), 1.3))
            out += wrapped(2.6 * g * (1.0, 0.86, 0.94)[a] * one_(x), int((0.6 * a + sec) * SLOW), n)
    return np.tanh(out * 0.55)


def train_brake() -> np.ndarray:
    """바퀴가 쇠에 물려 운다. 높이가 어긋난 쇳소리 여럿이 저마다 들썩이며 끼이이 하고 이어지고, 갈리는 소리가 그 밑에 깔린다. 느려질수록 부르는 쪽이 높이를 낮춘다."""
    m = Made(2185)
    n = SLOW
    t = np.arange(n) / SLOW
    out = np.zeros(n)
    for hz, g in ((1187, 0.50), (1786, 1.0), (1831, 0.7), (2407, 0.55), (2963, 0.75), (3571, 0.40), (4210, 0.22)):
        wob = 1 + 0.45 * np.sin(TAU * int(m.r.integers(5, 17)) * t + m.r.uniform(0, TAU)) + 0.25 * np.sin(TAU * int(m.r.integers(23, 41)) * t + m.r.uniform(0, TAU))
        out += g * wob * np.sin(TAU * hz * t + 2.2 * np.sin(TAU * int(m.r.integers(2, 5)) * t + m.r.uniform(0, TAU)) + m.r.uniform(0, TAU))
    grind = periodic(m, n, SLOW, 500, 3600, 0.4) * (1 + 0.4 * np.sin(TAU * 13 * t))
    return np.tanh(0.30 * out + 0.34 * grind)


# ── 셔터와 문과 들보 ──────────────────────────────────────────

def shutter_burst(_: int) -> np.ndarray:
    """열차가 셔터를 뚫는다. 앞머리가 쾅 들이받고, 겹친 철판이 끼이이익 길게 찢기고, 아홉 조각이 울며 왼쪽에서 오른쪽으로 날아간다.
    폭발처럼 낮은 데서 부풀지 않는다. 쇠가 우는 소리가 처음부터 끝까지 앞선다."""
    m = Made(2200)
    n = int(1.90 * R)
    ram = push(0.55 * one_(drop(n, 140, 52, 20, 12.0)) + 0.9 * mass(m, n, 321, 84, 900, 20, 0.070, 1.8, 0.15, 0.5), 1.5)
    k = int(0.85 * R)
    tk = clock(k)
    slide = 1.0 + 0.55 * np.sin(np.pi * np.clip(tk / 0.55, 0, 1)) - 0.55 * np.clip(later(tk, 0.30) / 0.40, 0, 1)      # 찢기는 소리가 치솟았다가 처진다
    rip = groan(m, k, 520 * slide * (1 + 0.04 * np.sin(TAU * 8 * tk)), [1.0, 1.41, 2.06, 2.73, 3.62, 4.9], 0.018) * hump(tk, 0.05, 0.20) * flicker(m, k, 12, 50, 0.9)
    out = np.stack([0.80 * ram] * 2, 1) + aside(at_(0.42 * rip, 0.012, n), 0.46)
    for a in range(14):                                                                       # 찢긴 판이 울며 날아간다
        when = 0.045 + 0.86 * ((a + 0.4) / 14) ** 1.4
        big = m.r.uniform(0.0, 1.0)
        base = 1350 * 2 ** (-2.1 * big)
        panel = one_(metal(m, int(0.6 * R), 322 + a % 4, base, 14, 0.090 + 0.110 * big, 5.0, 0.30))
        sway = 1 + 0.55 * np.sin(TAU * m.r.uniform(9, 17) * clock(len(panel)) + m.r.uniform(0, TAU))       # 도는 판은 이쪽을 볼 때마다 커진다
        out += aside(at_((0.42 + 0.26 * big) * np.exp(-0.8 * when) * panel * sway, when, n), float(np.clip(0.30 + 0.60 * when, 0, 0.92)))
    return here_(filt_(np.tanh(out * 0.9), 55, 9000), 0.42, n, 2)


def panel_fall(i: int) -> np.ndarray:
    """뜯긴 셔터의 철판 한 장이 바닥에 떨어진다. 얇고 넓은 판이라 쩌어엉 하고 울면서 휘청휘청 떨리고, 다시 한 번 튀어 덮인다."""
    m = Made(2210)
    n = int(1.05 * R)
    t = clock(n)
    u = [1.0, 0.98, 1.02][i]
    sheet = lambda k, fall, v: one_(metal(m, k, 335, 350.0, 11, fall, 5.5, 0.45, 0.40, u * v))
    flap = 1 + 0.80 * np.sin(TAU * (9.0 - 2.5 * np.clip(t / 0.6, 0, 1)) * t + 0.9)
    out = sheet(n, 0.260, 1.0) * flap / 1.75 + 0.14 * mass(m, n, 332, 150, 800, 12, 0.022, 1.2, 0.25, 0.6, u)
    out += at_(0.36 * sheet(int(0.5 * R), 0.100, 1.06), 0.262 + 0.010 * i, n)
    return here(filt(out, 150, 7000, 2), 0.20, n, i)


SLAT = [[430, 0.020, 0.8], [760, 0.018, 1.0], [1280, 0.013, 0.9], [2150, 0.008, 0.6], [3400, 0.005, 0.35]]      # 말아 올리는 문의 살 하나


def slats(m: Made, n: int, start: float, stop: float, first: float, last: float, u0: float, u1: float) -> np.ndarray:
    """문의 살이 틀에 걸리며 드르륵 말린다. 1초에 first 번에서 last 번으로 바뀐다."""
    out = np.zeros(n)
    when = start
    a = 0
    while when < stop:
        k = (when - start) / (stop - start)
        out += at_(m.r.uniform(0.75, 1.0) * strike(m, int(0.09 * R), scale(SLAT, (u0 + (u1 - u0) * k) * (1.0 if a % 2 else 1.07)), 0.5), when, n)
        when += 1.0 / (first + (last - first) * k) * m.r.uniform(0.95, 1.05)
        a += 1
    return out


def gate_up(_: int) -> np.ndarray:
    """선로의 문이 말려 올라간다. 걸쇠가 딸깍 풀리고, 살이 드르르르르륵 점점 빠르고 높게 감기다가 0.55초에 상인방에 턱 걸린다.
    감기는 살이 소리의 거의 전부이다. 모터의 울음을 넣으면 보스가 모습을 바꾸는 소리(boss_phase_change)와 가까워진다."""
    m = Made(2220)
    n = int(0.95 * R)
    out = 0.34 * one_(hinge(m, n, 352.0, 0.022, 0.5)) + 0.95 * slats(m, n, 0.045, 0.545, 30, 58, 1.00, 1.62)
    out += at_(0.62 * one_(hinge(m, int(0.35 * R), 236.0, 0.040, 1.0)), 0.555, n)
    return here(filt(out, 140, 9000, 2), 0.20, n, 2)


def gate_down(_: int) -> np.ndarray:
    """선로의 문이 풀려 내려온다. 살이 드르르르 낮아지며 쏟아진다. 내려올수록 빨라져서 바닥에 닿기 직전에 가장 촘촘하다. 바닥에 닿는 소리는 gate_land 가 맡는다."""
    m = Made(2230)
    n = int(0.60 * R)
    out = 0.90 * slats(m, n, 0.0, 0.392, 30, 74, 1.42, 0.98)
    return here(filt(out, 160, 8000, 2), 0.20, n, 2)


def gate_land(i: int) -> np.ndarray:
    """내려온 문의 밑단이 바닥에 닿는다. 속이 빈 쇠 밑단이 덩 하고 콘크리트를 찍고, 매달려 있던 살들이 그 위로 차르르륵 느려지며 포개진다.
    포개지는 살이 이 소리의 얼굴이다. 다른 쇳덩이가 떨어지는 소리에는 이런 잔걸음이 없다."""
    m = Made(2240 + i)
    n = int(0.80 * R)
    u = [1.0, 0.97][i]
    bar = one_(strike(m, n, scale([[176, 0.075, 0.8], [298, 0.105, 1.0], [512, 0.085, 0.8], [840, 0.060, 0.55], [1390, 0.036, 0.4]], u), 1.6)) + 0.34 * one_(drop(n, 142 * u, 78 * u, 30, 24.0))
    pile = slats(m, n, 0.030, 0.42, 46, 17, 1.24 * u, 0.98 * u) * np.exp(-clock(n) / 0.26)
    return here(filt(push(0.75 * bar, 1.2) + 0.95 * one_(pile), 80, 7500, 2), 0.20, n, i)


def beam_knock(_: int) -> np.ndarray:
    """달리는 열차 위에서 요원이 낮은 들보에 걸린다. 두꺼운 에이치빔이 터텅 하고 두 번 맞고 길게 운다. 다치는 소리는 따로 난다."""
    m = Made(2250)
    n = int(1.50 * R)
    beam = [[131, 0.26, 0.35], [262, 0.36, 0.7], [407, 0.38, 0.9], [410, 0.36, 0.7], [688, 0.32, 1.0], [693, 0.30, 0.6], [1015, 0.24, 0.80], [1490, 0.15, 0.55], [2230, 0.080, 0.32]]
    hit = lambda k, soft: one_(strike(m, k, beam, soft)) + 0.35 * mass(m, k, 351, 120, 620, 12, 0.022, 3.0, 0.3, 0.6)
    out = 0.72 * hit(n, 1.6) + at_(1.0 * hit(int(1.3 * R), 1.0), 0.085, n)
    return here(filt(out, 90, 6000, 2), 0.26, n, 1)


# ── 맡기거나 끊거나 ───────────────────────────────────────────

def lamp_lit(_: int) -> np.ndarray:
    """꺼져 있던 등 하나가 VEIL 의 빛에 켜진다. 톡 하고 붙은 다음 관 속의 빛이 맑은 솔로 떨리며 자리를 잡는다. 켜질 때마다 부르는 쪽이 음을 올린다."""
    m = Made(2260)
    n = int(0.62 * R)
    t = clock(n)
    lit = np.convolve((((t > 0.030) & (t < 0.052)) | (t > 0.085)) * 1.0, np.hanning(180) / np.hanning(180).sum(), "same")
    glow = sing(n, SOL4, 0.16) + 0.55 * sing(n, SOL5, 0.12) + 0.30 * sing(n, RE6, 0.09)
    out = 0.50 * one_(strike(m, n, [[720, 0.012, 0.8], [1310, 0.011, 1.0], [2260, 0.007, 0.6]], 0.6)) + 0.75 * glow * lit
    return here(filt(out, 250, 6500, 2), 0.30, n, 1)


def station_wake(_: int) -> np.ndarray:
    """역을 VEIL 에게 맡긴다. VEIL 의 목소리 하나가 둘이 되고 넷이 되고 여덟이 되어 왼쪽에서 오른쪽으로 역을 채운다. 아름답지만 어디에서나 같은 목소리가 난다.
    마지막에 그 밑으로 낮은 솔이 들어온다. 옛 VEIL 의 울림이 서 있던 바로 그 음이고, 반음 위의 그림자가 한 번 스친다."""
    m = Made(2270)
    n = int(3.20 * R)
    t = clock(n)
    out = np.zeros((n, 2))
    crowd = [(SOL4, 0.00, 0.50), (RE5, 0.22, 0.42), (SOL3, 0.44, 0.58), (SOL5, 0.48, 0.34), (RE4, 0.74, 0.66), (DO5, 0.80, 0.24), (RE5, 0.86, 0.76), (SOL4, 0.92, 0.16), (RE6, 1.02, 0.84), (SOL5, 1.10, 0.90)]
    for a, (hz, start, side) in enumerate(crowd):
        s = later(t, start)
        sway = 1 + 0.0028 * np.sin(TAU * (4.1 + 0.23 * a) * t + a) * np.clip(s / 0.5, 0, 1)      # 사람의 목소리처럼 저마다 흔들린다
        phase = TAU * np.cumsum(hz * 2 ** (m.r.uniform(-5, 5) / 1200) * sway) / R
        tone = sum(g * np.sin(h * phase + a * h) for h, g in ((1, 1.0), (2, 0.34), (3, 0.20), (4, 0.07), (5, 0.05)))
        up = np.clip(s / 0.20, 0, 1) ** 1.3 * np.exp(-later(t, 1.75) / 0.46)
        out += aside(tone * up * (0.75 if a < 3 else 0.50) * (SOL4 / hz) ** 0.25, side)
    root = (np.sin(TAU * GRIP[0] * t) + 0.62 * np.sin(TAU * GRIP[0] * 2 * t + 0.4) + 0.42 * np.sin(TAU * GRIP[0] * 3 * t + 1.1) + 0.20 * np.sin(TAU * GRIP[0] * 4 * t)) * np.clip(later(t, 1.05) / 0.7, 0, 1) * np.exp(-later(t, 2.0) / 0.40)
    shade = voice(np.full(n, GRIP[1]), 8, 150, 1200) * np.exp(-0.5 * ((t - 1.95) / 0.16) ** 2)
    out += (0.95 * root + 0.20 * shade)[:, None]
    return here_(filt_(out, 60, 6000), 0.55, n, 3)


def station_rest(_: int) -> np.ndarray:
    """역이 멈춘다. 케이블이 끊기는 소리(veil_cut)와 함께 부르므로 앞의 0.4초는 비켜 준다. 돌던 환풍기가 가라앉고, 배전반의 접점이 가까운 데서 먼 데로 텅, 텅, 텅, 텅 떨어지고,
    식는 쇠가 몇 번 틱틱거리다가 굴의 낮은 공기만 남는다. 슬프게도 잘못한 것처럼도 들리지 않게, 비어 있는 솔과 레에서 고르게 멎는다."""
    m = Made(2280)
    n = int(3.40 * R)
    t = clock(n)
    fan_hz = 46 + 112 * np.exp(-later(t, 0.20) / 0.70)
    spin = unit(voice(fan_hz, 14, 120, 1100)) + 0.25 * unit(periodic(m, n, R, 200, 1400, 0.8)) * (0.6 + 0.4 * np.sin(TAU * np.cumsum(fan_hz / 7) / R))
    out = np.stack([0.30 * spin * np.exp(-later(t, 0.35) / 0.55) * np.clip(t / 0.35, 0, 1) ** 2] * 2, 1)
    for sec, g, side, hi in ((0.46, 1.00, 0.44, 5200), (0.92, 0.80, 0.64, 3200), (1.44, 0.60, 0.28, 2100), (2.02, 0.42, 0.72, 1400)):
        k = int(0.9 * R)
        relay = one_(hinge(m, k, 172.0, 0.090, 0.8) + 0.7 * metal(m, k, 361, 560.0, 12, 0.090, 5.0, 0.3))
        far = filt(relay, 70, hi, 1) + at_(0.4 * filt(relay, 150, 0.6 * hi, 1), 0.115, k)                   # 굴이 되받는다
        out += aside(at_(1.7 * g * far, sec, n), side)
    for a in range(9):                                                                        # 식는 쇠
        when = 1.05 + 1.8 * ((a + 0.5) / 9) ** 1.1
        out += aside(at_((0.20 - 0.012 * a) * one_(strike(m, int(0.12 * R), [[1870 * m.r.uniform(0.85, 1.2), 0.022, 1.0], [3300, 0.010, 0.5]], 0.4)), when, n), float(m.r.uniform(0.2, 0.8)))
    void = sum(g * np.sin(TAU * hz * t + ph) for hz, g, ph in ((SOL3 / 2, 0.8, 0.0), (SOL3, 0.60, 0.7), (RE4, 0.52, 1.6), (SOL4, 0.16, 0.2)))
    breeze = periodic(m, n, R, 130, 700, 0.9)
    out += ((0.13 * void + 0.07 * breeze) * np.clip(later(t, 0.70) / 0.8, 0, 1) * np.exp(-later(t, 2.20) / 0.45))[:, None]
    return here_(filt_(out, 60, 6500), 0.60, n, 3)


# ── 케이블의 울림. 끊이지 않고 되풀이된다 ─────────────────────────

def hum_violet() -> np.ndarray:
    """보랏빛 케이블의 울림. violet 과 같은 두 음이 1초마다 이어진다."""
    t = np.arange(SLOW) / SLOW
    out = np.zeros(SLOW)
    for a, hz in enumerate(GRIP):
        for h in range(1, 15):
            f = hz * h
            out += h**-0.62 * np.sin(TAU * f * t + 0.7 * h * h + 1.9 * a) / np.sqrt(1 + (f / 1500) ** 6) / np.sqrt(1 + (150 / f) ** 4)
    return np.tanh(unit(out) * 0.5)


def hum_cyan() -> np.ndarray:
    """하늘빛 케이블의 울림. 맑은 세 음이 1초에 한 번 숨을 쉰다."""
    t = np.arange(SLOW) / SLOW
    out = sum(g * np.sin(TAU * hz * t + ph) for hz, g, ph in ((196, 1.0, 0.0), (197, 0.8, 1.0), (294, 0.7, 0.4), (293, 0.5, 2.0), (392, 0.7, 1.3), (393, 0.5, 0.2), (588, 0.22, 0.9), (784, 0.12, 2.6)))
    return np.tanh(unit(out) * 0.5)


# ── 표 ──────────────────────────────────────────────────────
# 뜻은 sfx_day.py 의 같은 이름의 표에 적혀 있다

PACKS: dict = {
    "day_line": {
        "box_knock": [box_knock, 2, 64, ""],
        "box_loose": [box_loose, 2, 64, ""],
        "line_cut": [line_cut, 2, 72, ""],
        "veil_cut": [veil_cut, 1, 72, ""],
        "box_lid": [box_lid, 2, 56, ""],
        "box_drop": [box_drop, 2, 56, ""],
        "veil_take": [veil_take, 1, 112, ""],
        "line_retake": [line_retake, 1, 88, ""],
        "old_breath": [old_breath, 1, 56, ""],
        "turret_turn": [turret_turn, 1, 64, ""],
        "turret_aim": [turret_aim, 1, 64, ""],
        "gun_ours": [gun_ours, 3, 64, ""],
    },
    "day_cut": {
        "train_call": [train_call, 1, 88, ""],
        "train_stop": [train_stop, 1, 88, ""],
        "train_go": [train_go, 1, 80, ""],
        "train_grab": [train_grab, 1, 72, ""],
        "train_slam": [train_slam, 2, 72, ""],
        "shutter_burst": [shutter_burst, 1, 112, ""],
        "panel_fall": [panel_fall, 3, 56, ""],
        "cave_creak": [cave_creak, 3, 64, ""],
        "cave_fall": [cave_fall, 3, 96, ""],
        "gate_up": [gate_up, 1, 64, ""],
        "gate_down": [gate_down, 1, 56, ""],
        "gate_land": [gate_land, 2, 56, ""],
        "beam_knock": [beam_knock, 1, 56, ""],
        "lamp_lit": [lamp_lit, 1, 64, ""],
        "station_wake": [station_wake, 1, 96, ""],
        "station_rest": [station_rest, 1, 88, ""],
    },
}
# 되풀이되는 소리 -> [짓는 함수, 1초에 몇 개, dB]. 크기는 scripts/cut/CutSound.gd 가 거리와 빠르기로 더 줄인다
LOOPS: dict = {
    "day_line": {"hum_violet": [hum_violet, SLOW, -10.0], "hum_cyan": [hum_cyan, SLOW, -6.0]},
    "day_cut": {"train_roll": [train_roll, SLOW, -13.0], "train_brake": [train_brake, SLOW, -13.0], "cave_rumble": [cave_rumble, SLOW, -10.0]},
}
STAND: dict = {
    "box_knock": ["bullet_impact_enemy", 1.0, 1.24],
    "box_loose": ["bullet_impact_enemy", 1.0, 1.38],
    "line_cut": ["lamp_break", 2.0, 0.85],
    "veil_cut": ["lamp_break", 2.0, 0.85],
    "box_lid": ["", 0.0, 1.0],
    "box_drop": ["", 0.0, 1.0],
    "veil_take": ["ui_confirm", -4.0, 1.5],
    "line_retake": ["power_cut", 0.0, 0.8],
    "old_breath": ["power_cut", -8.0, 0.62],
    "turret_turn": ["", 0.0, 1.0],
    "turret_aim": ["enemy_sniper_charge", -3.0, 1.35],
    "gun_ours": ["enemy_patrol_fire", 0.0, 1.18],
    "train_call": ["train_pass", 0.0, 1.0],
    "train_stop": ["", 0.0, 1.0],
    "train_go": ["train_near", -4.0, 1.2],
    "train_grab": ["", 0.0, 1.0],
    "train_slam": ["", 0.0, 1.0],
    "shutter_burst": ["bomb_explode", 3.0, 0.8],
    "panel_fall": ["", 0.0, 1.0],
    "cave_creak": ["debris_near", 0.0, 0.86],
    "cave_fall": ["bomb_explode", 0.0, 0.60],
    "gate_up": ["hatch_open", 2.0, 0.85],
    "gate_down": ["hatch_open", -2.0, 0.70],
    "gate_land": ["", 0.0, 1.0],
    "beam_knock": ["", 0.0, 1.0],
    "lamp_lit": ["ui_confirm", -6.0, 0.8],
    "station_wake": ["ui_confirm", -2.0, 1.1],
    "station_rest": ["", 0.0, 1.0],
}
SPRAY = {"box_knock", "box_loose"}
SWELL = {"cave_creak", "veil_take", "old_breath", "turret_aim", "station_wake", "station_rest", "train_go", "train_grab"}
ENDS = {"turret_aim", "cave_creak"}
