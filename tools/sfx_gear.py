"""줍고, 고르고, 끝나고, 경고하는 소리의 재료. sfx_day.py 가 불러 쓴다.

사용자는 이 자리의 소리들이 유치하다고 했다(2026-12-27). 띠링 하고 올라가는 건반, 맑은 종, 전자음으로 뿅뿅거리는 경고음은
무엇이 움직인 소리인지 말해 주지 않아서 장난감으로 들린다. 그래서 여기의 소리는 모두 요원의 손이나 기계가 움직인 소리다.
세 겹으로 짓는다. 닿는 순간(짧고 넓은 띠), 몸통(재질마다 고르지 않게 어긋난 높이들), 꼬리(방의 이른 답)이다.
음을 넣더라도 가락을 만들지 않는다. 낮은 화음 하나가 물건 뒤에 깔릴 뿐이다.
"""
import functools

import numpy as np

from night_sound import R, TAU, Made, at_, drop, filt
from sfx_kit import RE4, SOL3, air, bubble, clock, crackle, flicker, groan, here, here_, hinge, hump, later, mass, metal, motor, one_, push, scale, strike, swoop, thud, voice


def two(x: np.ndarray) -> np.ndarray:
    return np.stack([x, x], 1)


def beats(n: int, when: np.ndarray, size: np.ndarray, blow: np.ndarray) -> np.ndarray:
    """같은 물건을 when 초마다 때린다. 때리는 세기는 size 다."""
    row = np.zeros(n + 1)
    for sec, g in zip(when, size):
        k = int(sec * R)
        if k < n:
            row[k] += g
    m = len(blow) + n
    size_ = 1 << int(np.ceil(np.log2(m)))
    return np.fft.irfft(np.fft.rfft(row, size_) * np.fft.rfft(blow, size_), size_)[:n]


def latch(m: Made, n: int, base: float, heavy: float) -> np.ndarray:
    """걸쇠가 걸린다. 얇은 혀가 먼저 딱 닿고, 0.02초 뒤에 몸통이 텅 하고 받는다."""
    tick = 0.45 * one_(strike(m, n, [[base * r, f, g] for r, f, g in ((5.3, 0.012, 1.0), (7.9, 0.009, 0.8), (11.7, 0.006, 0.5))], 0.3))
    body_ = one_(hinge(m, n, base, 0.045 * heavy, 1.1)) + 0.7 * one_(thud(m, n, base * 1.1, base * 0.45, 26, 13))
    return tick + at_(body_, 0.021, n)


# ── 자폭병 ────────────────────────────────────────────────

def fuse(i: int) -> np.ndarray:
    """자폭병이 스위치를 눌렀다. 안전핀이 빠지는 쇳소리, 낡은 기폭기의 접점이 드르르르 떨며 점점 빨라지는 소리, 심지가 타들어 가는 소리가 겹친다.
    예전 것은 2kHz 의 삐 소리가 열두 번 울려서 벨소리 같다고 했다. 여기에는 음이 없고, 떨리는 빠르기가 곧 터진다는 것을 알린다."""
    m = Made(2300 + i)
    n = int(0.80 * R)
    t = clock(n)
    u = [1.0, 0.97, 1.03][i]
    pin = one_(strike(m, n, [[1830 * u, 0.020, 1.0], [2610 * u, 0.016, 0.9], [3970 * u, 0.010, 0.7], [940 * u, 0.018, 0.6]], 0.35))
    when, sec, rate = [], 0.050, 34.0
    while sec < 0.70:
        when.append(sec)
        sec += m.r.uniform(0.94, 1.06) / rate
        rate = 34.0 + 74.0 * (sec / 0.70) ** 1.6
    when = np.array(when)
    size = (0.55 + 0.45 * when / 0.70) * m.r.uniform(0.75, 1.0, len(when))
    k = int(0.030 * R)
    reed_ = one_(strike(m, k, [[412 * u, 0.0055, 1.0], [655 * u, 0.0050, 0.95], [1130 * u, 0.0038, 0.85], [1710 * u, 0.0028, 0.6], [2480 * u, 0.0018, 0.4]], 0.4))
    buzz = np.tanh(1.7 * beats(n, when, size, reed_))
    burn = one_(crackle(m, n, 420, 1600, 5200) * (0.35 + 0.65 * t / 0.7)) * np.minimum(t / 0.05, 1)
    hiss = m.noise(n, 1900, 5600) * hump(later(t, 0.03), 0.10, 0.35) * flicker(m, n, 12, 60, 0.8)
    out = 0.55 * pin + 1.0 * buzz + 0.30 * burn + 0.16 * hiss
    return here(filt(out * np.minimum((n - np.arange(n)) / (0.07 * R), 1), 190, 6200, 2), 0.14, n, i)


def torn(m: Made, n: int, sec: float) -> np.ndarray:
    """공기가 찢어진 자국. 터진 뒤에 거친 덩어리들이 제멋대로 으르렁거린다. 폭탄보다 지저분하게 들리는 까닭이 이것이다."""
    t = clock(n)
    raw = one_(m.noise(n, 210, 1500) * flicker(m, n, 18, 90, 1.5)) + 0.6 * one_(m.noise(n, 700, 3000) * flicker(m, n, 30, 140, 1.8)) * np.exp(-t / 0.10)
    return np.tanh(3.2 * raw * np.exp(-t / sec)) * np.minimum(t / 0.004, 1)


# ── 큰 경고 ───────────────────────────────────────────────

@functools.lru_cache(2)
def overload(i: int) -> np.ndarray:
    """보스가 무너지며 자폭으로 넘어간다. 과열된 유압 펌프가 부우우 하고 돌수가 치솟고, 몸통의 볼트가 견디다 못해 하나씩 텅, 텅 튀고, 진동판으로 된 경적이 브앙, 브앙, 브앙 점점 급하게 운다.
    예전 것은 전자음이 또르르 내려가는 가락이었다."""
    m = Made(2320 + i)
    n = int(2.20 * R)
    t = clock(n)
    pump = one_(motor(m, n, 46 * 2 ** (1.35 * np.clip(t / 1.9, 0, 1) ** 1.4) * (1 + 0.02 * flicker(m, n, 4, 13, 1.0)), 1900)) * np.minimum(t / 0.10, 1) * (0.55 + 0.45 * t / 2.2)
    out = 0.62 * pump
    when, gap = 0.04, 0.56
    k = int(0.60 * R)
    tk = clock(k)
    for a in range(5):
        long = gap * 0.60
        hz = (173.0 if a % 2 == 0 else 163.0) * (1 + 0.05 * np.exp(-tk / 0.03)) * (1 + 0.012 * flicker(m, k, 20, 70, 1.0))
        horn = voice(hz, 22, 260, 2600) * np.minimum(tk / 0.018, 1) * np.where(tk < long, 1.0, np.exp(-(tk - long) / 0.030))
        out += at_((0.80 + 0.05 * a) * np.tanh(1.3 * one_(horn) * (0.85 + 0.15 * np.sign(np.sin(TAU * 57 * tk)))), when, n)
        when += gap
        gap *= 0.80
    for a, sec in enumerate((0.34, 0.92, 1.35, 1.62, 1.86)):
        out += at_(0.62 * one_(metal(m, k, 501 + a, 240.0 * (1 + 0.23 * a), 12, 0.070, 6.0, 0.2, 0.7)) + 0.5 * mass(m, k, 511, 110, 1500, 14, 0.035, 1.2, 0.3), sec, n)
    return here(filt(np.tanh(out), 70, 5600, 2) * np.minimum((n - np.arange(n)) / (0.12 * R), 1), 0.24, n, i, True)


@functools.lru_cache(1)
def siren(_: int) -> np.ndarray:
    """경보. 벽의 계전기가 철컥 붙고, 건물 옥상의 모터 사이렌이 무겁게 돌기 시작해 한 번 우우웅 치솟았다가 먼 벽에 되돌아온다.
    구멍 뚫린 쇠통이 공기를 썰어서 나는 소리라 바람이 함께 썰린다. 예전 것은 맑은 음 하나가 위아래로 미끄러져서 만화 같았다."""
    m = Made(2330)
    n = int(2.30 * R)
    t = clock(n)
    spin = 95 + 330 * (1 - np.exp(-t / 0.42)) * np.where(t < 1.15, 1.0, np.exp(-(t - 1.15) / 0.75))
    turn = TAU * np.cumsum(spin) / R
    chop = np.clip(np.sin(turn), 0, 1) ** 0.6 + 0.55 * np.clip(np.sin(turn * 1.2 + 0.7), 0, 1) ** 0.6      # 구멍이 열 개인 통과 열두 개인 통이 한 축에 있다
    tone_ = one_(filt(np.tanh(2.2 * (chop - chop.mean())), 160, 2600, 2))
    wind = one_(m.noise(n, 380, 3200) * chop)
    env = np.minimum(t / 0.22, 1) * np.where(t < 1.20, 1.0, np.exp(-(t - 1.20) / 0.36))
    far = (0.80 * tone_ + 0.42 * wind + 0.25 * one_(motor(m, n, spin / 6, 900))) * env
    y = np.zeros((n, 2))
    for sec, g, side in ((0.0, 1.0, 0.50), (0.093, 0.42, 0.25), (0.171, 0.34, 0.78), (0.287, 0.22, 0.35)):
        x = at_(filt(far, 150, 4200 - 1500 * min(sec * 8, 1), 1) * g, 0.06 + sec, n)
        y += np.stack([x * (1 - side), x * side], 1) * 2
    y += 0.95 * two(latch(m, n, 205.0, 1.0))
    return here_(y * np.minimum((n - np.arange(n)) / (0.15 * R), 1)[:, None], 0.20, n, 1)


# ── 줍기 ──────────────────────────────────────────────────

def chip(i: int) -> np.ndarray:
    """경험치를 줍는 소리. 손톱만 한 쇠 조각이 자석에 끌려 탁 붙고 한 번 더 잘게 떨린다. 잇달아 주우면 조각이 조금씩 작아져서 높아진다(DaySound).
    나무 건반의 맑은 음 하나였을 때는 뾰롱 하고 들렸다. 쇠 조각은 배음이 어긋나 있어서 음이 아니라 물건으로 들린다."""
    m = Made(2340 + i)
    n = int(0.22 * R)
    u = (1.0, 1.13, 1.27, 1.43)[i]
    piece = [[1120 * u, 0.026, 1.0], [1571 * u, 0.022, 0.8], [2087 * u, 0.017, 0.75], [2933 * u, 0.012, 0.5], [610 * u, 0.018, 0.7]]
    out = one_(strike(m, n, piece, 0.4)) + 0.5 * mass(m, n, 521, 420, 1900, 9, 0.010, 0.9, 0.2, 0.5, u)
    out += at_(0.42 * one_(strike(m, n, scale(piece, 1.04), 0.4)), 0.026, n) + at_(0.20 * one_(strike(m, n, scale(piece, 0.98), 0.4)), 0.043, n)
    return here(filt(out, 260, 6500, 2), 0.07, n, i)


def vial(i: int) -> np.ndarray:
    """회복 조각을 줍는 소리. 유리 약병이 쇠틀에 톡 꽂히고 속의 약이 찰랑한다."""
    m = Made(2350)
    n = int(0.42 * R)
    t = clock(n)
    u = [1.0, 0.985, 1.015][i]
    glass_ = one_(strike(m, n, [[1490 * u, 0.030, 1.0], [2230 * u, 0.026, 0.8], [2310 * u, 0.024, 0.6], [3480 * u, 0.014, 0.5]], 0.5))
    seat = one_(hinge(m, n, 345.0 * u, 0.022, 0.9)) + 0.4 * mass(m, n, 531, 220, 1200, 11, 0.018, 1.5, 0.3)
    slosh = sum(at_(one_(bubble(m, n, hz, 0.9, 0.030)) * g, sec, n) for hz, sec, g in ((420, 0.085, 0.62), (560, 0.135, 0.54), (690, 0.182, 0.40)))
    return here(filt(0.76 * glass_ + at_(0.70 * seat, 0.018, n) + slosh + 0.06 * m.noise(n, 900, 3200) * hump(later(t, 0.07), 0.03, 0.06), 200, 6000, 2), 0.10, n, i)


def syringe(i: int) -> np.ndarray:
    """체력이 차는 소리. 주입기가 팔에 탁 닿고 압축 공기가 치익 빠지며 약이 들어가고, 심장이 두근 하고 한 번 크게 뛴다."""
    m = Made(2360 + i)
    n = int(0.90 * R)
    t = clock(n)
    u = [1.0, 0.95, 1.04][i]
    out = 0.70 * one_(latch(m, n, 330.0 * u, 0.6))
    out += 0.50 * one_(swoop(m, n, 1500 * 2 ** (1.0 * np.clip(t / 0.22, 0, 1)), 0.45)) * hump(later(t, 0.050), 0.018, 0.085)
    for sec, g in ((0.30, 0.95), (0.47, 0.62)):
        out += at_(g * mass(m, int(0.3 * R), 541, 74, 420, 13, 0.050, 6.0, 0.35, 0.6), sec, n)
    return here(filt(out, 60, 5500, 2), 0.12, n, i)


# ── 고르기와 끝 ─────────────────────────────────────────────

@functools.lru_cache(1)
def powered(_: int) -> np.ndarray:
    """레벨이 올랐다. 장비의 축전기가 웅 하고 짧게 차고, 걸쇠 둘이 철컥, 텅 하고 잠기고, 낮은 화음이 그 무게를 받친다.
    건반이 네 음을 차례로 올라가던 것은 상자를 연 장난감 소리였다."""
    m = Made(2370)
    n = int(1.35 * R)
    t = clock(n)
    rise = np.clip(t / 0.17, 0, 1)
    charge = one_(voice(52 * 2 ** (1.0 * rise), 20, 120, 400 + 2200 * rise**2)) * np.where(t < 0.17, rise**1.6, np.exp(-(t - 0.17) / 0.030))
    out = two(0.34 * charge)
    out += np.stack([at_(one_(latch(m, n, 290.0, 0.9)), 0.150, n) * g for g in (1.0, 0.72)], 1) * 1.10
    big = one_(latch(m, n, 148.0, 1.5)) + 0.45 * one_(metal(m, n, 551, 262.0, 12, 0.16, 6.0, 0.3, 0.7))
    out += np.stack([at_(big, 0.285, n) * g for g in (0.85, 1.0)], 1) * 1.25
    pad = 0.55 * air(n, SOL3 / 2, 0.05, 0.42, 2371) + 0.42 * air(n, RE4 / 2, 0.06, 0.42, 2372) + 0.30 * air(n, SOL3, 0.08, 0.36, 2373)
    out += np.concatenate([np.zeros((int(0.29 * R), 2)), pad])[:n] * 0.60
    return here_(np.tanh(out), 0.22, n, 2)


def seated(i: int) -> np.ndarray:
    """기술을 고른 소리. 두툼한 모듈이 홈을 따라 스윽 밀려 들어가 철컥 맞물리고, 장비가 낮게 웅 하고 받아들인다."""
    m = Made(2380 + i)
    n = int(0.75 * R)
    t = clock(n)
    slide = one_(m.noise(n, 500, 2600) * flicker(m, n, 40, 160, 1.3)) * hump(t, 0.070, 0.022) * (t < 0.14)
    out = 0.40 * slide + at_(one_(latch(m, n, 232.0, 1.2)), 0.105, n) + at_(0.45 * one_(metal(m, n, 561, 415.0, 10, 0.055, 5.0, 0.3)), 0.128, n)
    hum = one_(voice(np.full(n, 98.0) * (1 + 0.03 * np.exp(-later(t, 0.13) / 0.05)), 14, 110, 900)) * hump(later(t, 0.13), 0.030, 0.150)
    return here(filt(np.tanh(1.2 * (out + 0.42 * hum)), 80, 5600, 2), 0.16, n, i, True)


@functools.lru_cache(1)
def sealed(_: int) -> np.ndarray:
    """판을 깼다. 등 뒤에서 두꺼운 철문이 쿠웅 닫히고 빗장이 철컹 걸린다. 쫓아오던 것이 끊겼다는 안도가 낮은 화음으로 남는다."""
    m = Made(2390)
    n = int(2.00 * R)
    door = push(0.7 * one_(drop(n, 150, 58, 14, 8.0)) + 1.0 * mass(m, n, 571, 82, 900, 22, 0.110, 2.0, 0.30, 0.6), 1.5)
    skin = one_(metal(m, n, 572, 176.0, 15, 0.34, 6.5, 0.35, 0.7))
    bolt = one_(latch(m, n, 262.0, 1.1)) + 0.4 * one_(metal(m, n, 573, 520.0, 9, 0.07, 4.0, 0.2))
    out = two(1.0 * door) + np.stack([skin * 0.36, np.roll(skin, 23) * 0.42], 1)
    out += np.stack([at_(bolt, 0.335, n) * g for g in (0.70, 0.95)], 1) * 0.75
    pad = 0.55 * air(n, SOL3 / 2, 0.20, 0.62, 2391) + 0.48 * air(n, RE4 / 2, 0.24, 0.62, 2392) + 0.42 * air(n, SOL3, 0.30, 0.58, 2393) + 0.22 * air(n, RE4, 0.36, 0.50, 2394)
    return here_(np.tanh(out + 0.95 * pad), 0.28, n, 0)


@functools.lru_cache(1)
def unbarred(_: int) -> np.ndarray:
    """방의 장치를 풀었다. 빗장 둘이 철컹, 철컹 물러나고 눌려 있던 공기가 푸우 빠진다."""
    m = Made(2400)
    n = int(1.05 * R)
    t = clock(n)
    out = one_(latch(m, n, 226.0, 1.2)) + at_(1.1 * one_(latch(m, n, 171.0, 1.5)), 0.170, n) + at_(0.42 * one_(metal(m, n, 581, 240.0, 12, 0.17, 6.0, 0.3, 0.7)), 0.192, n)
    out += 0.30 * one_(swoop(m, n, 1300 * 2 ** (-1.0 * np.clip(later(t, 0.2) / 0.5, 0, 1)), 0.6)) * hump(later(t, 0.20), 0.050, 0.170)
    pad = 0.42 * air(n, SOL3 / 2, 0.16, 0.32, 2401) + 0.34 * air(n, RE4 / 2, 0.20, 0.32, 2402)
    return here_(two(filt(np.tanh(out), 70, 5600, 2)) + 0.8 * pad, 0.20, n, 1)


@functools.lru_cache(1)
def stopped(_: int) -> np.ndarray:
    """실패. 차단기가 텅 떨어지고, 돌던 기계가 힘을 잃고 덜, 덜, 덜 멎는다. 방에 낮은 울림만 남는다.
    예전 것은 맑은 음이 11반음을 주르륵 미끄러져 내려갔다. 만화에서 넘어질 때 나는 소리다."""
    m = Made(2410)
    n = int(1.90 * R)
    t = clock(n)
    out = 1.0 * push(one_(latch(m, n, 132.0, 1.9)) + 0.6 * mass(m, n, 591, 78, 760, 18, 0.070, 2.2, 0.35, 0.6), 1.4)
    when, gap, g = 0.16, 0.052, 0.62                                                              # 돌아가던 축이 걸릴 때마다 덜컹거리고, 사이가 점점 벌어진다
    k = int(0.35 * R)
    while when < 1.35:
        out += at_(g * (0.8 * mass(m, k, 592, 105, 900, 14, 0.032, 1.6, 0.3, 0.6) + 0.4 * one_(hinge(m, k, 260.0, 0.022, 1.0))), when, n)
        when += gap
        gap *= 1.27
        g *= 0.93
    drag = one_(motor(m, n, 19 + 44 * np.exp(-t / 0.42), 900)) * np.exp(-t / 0.55) * np.minimum(t / 0.02, 1)
    room = one_(filt(m.r.standard_normal(n), 70, 240, 2)) * hump(later(t, 0.05), 0.25, 0.50)
    return here(filt(np.tanh(out + 0.50 * drag + 0.34 * room), 60, 4200, 2), 0.28, n, 3, True)


# ── 손으로 다루는 것 ─────────────────────────────────────────

def ratchet(i: int) -> np.ndarray:
    """레버를 당긴다. 녹슨 톱니가 드르륵 네 번 걸리고, 긴 쇠막대가 끝까지 넘어가 텅 하고 받힌다. 막대가 한 번 되튄다."""
    m = Made(2420 + i)
    n = int(0.90 * R)
    t = clock(n)
    u = [1.0, 0.95, 1.05][i]
    out = np.zeros(n)
    for a, sec in enumerate((0.0, 0.052, 0.098, 0.139)):
        out += at_((0.62 + 0.07 * a) * one_(strike(m, n, [[610 * u, 0.012, 1.0], [1040 * u, 0.010, 0.9], [1730 * u, 0.007, 0.7], [2890 * u, 0.004, 0.5]], 0.4)), sec + m.r.uniform(-0.004, 0.004), n)
    out += 0.16 * groan(m, n, u * (240 + 120 * np.clip(t / 0.18, 0, 1)), [1.0, 1.47, 2.19, 3.3], 0.05) * hump(t, 0.12, 0.030)
    end = push(one_(hinge(m, n, 186.0 * u, 0.060, 0.9)) + 0.6 * mass(m, n, 601, 130, 1500, 18, 0.040, 1.0, 0.2, 0.6, u), 1.4) + 0.42 * one_(metal(m, n, 602, 330.0, 11, 0.13, 6.0, 0.3, 0.7, u))
    out += at_(1.05 * end, 0.205, n) + at_(0.26 * end, 0.300, n)
    return here(filt(out, 70, 6200, 2), 0.18, n, i)


def shot_of(i: int) -> np.ndarray:
    """처음 본 것을 기록하거나 숨은 것을 알아본 소리. 낡은 사진기의 셔터가 찰칵 끊고 필름이 지익 한 칸 감긴다.
    1.7kHz 의 종 하나가 길게 울리던 자리다."""
    m = Made(2430 + i)
    n = int(0.55 * R)
    t = clock(n)
    u = [1.0, 0.96, 1.05][i]
    blade = [[980 * u, 0.012, 0.9], [1660 * u, 0.012, 1.0], [2470 * u, 0.008, 0.8], [3900 * u, 0.005, 0.5]]
    out = 0.8 * one_(strike(m, n, blade, 0.35)) + at_(1.0 * one_(strike(m, n, scale(blade, 0.83), 0.5)) + 0.6 * mass(m, n, 611, 210, 1300, 12, 0.016, 1.2, 0.3), 0.055, n)
    teeth = 0.145 + np.arange(17) * 0.0115 * u
    out += 0.45 * beats(n, teeth, 0.6 + 0.4 * m.r.uniform(size=17), one_(strike(m, int(0.02 * R), [[1350 * u, 0.0030, 1.0], [2140 * u, 0.0025, 0.8], [3300 * u, 0.0016, 0.5]], 0.4)))
    out += 0.12 * one_(m.noise(n, 700, 2800)) * hump(later(t, 0.13), 0.05, 0.10)
    return here(filt(out, 170, 6500, 2), 0.09, n, i)


def squelch(i: int) -> np.ndarray:
    """VEIL 의 말이 뜬다. 무전기의 송신 단추가 딱 눌리고 짧은 잡음이 칙 열렸다 닫힌다."""
    m = Made(2440 + i)
    n = int(0.26 * R)
    t = clock(n)
    u = [1.0, 0.93, 1.08, 0.97][i]
    key = one_(strike(m, n, [[720 * u, 0.006, 1.0], [1480 * u, 0.005, 0.8], [2350 * u, 0.003, 0.5]], 0.5))
    long = 0.075 * u
    open_ = one_(m.noise(n, 650, 3000) * flicker(m, n, 60, 400, 0.9)) * np.minimum(later(t, 0.016) / 0.004, 1) * np.where(t < 0.016 + long, 1.0, np.exp(-(t - 0.016 - long) / 0.007))
    return filt(0.75 * key + 0.62 * open_ + at_(0.40 * key, 0.030 + long, n), 380, 3600, 2)
