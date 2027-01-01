"""적의 총을 주워 쓰는 소리를 짓는다(scripts/arms). 묶는 일은 sfx_day.py 가 한다.

저격총과 유탄 발사기는 적과 보스가 쓰는 소리(enemy_sniper_fire, bomb_throw)를 그대로 낸다. 같은 총은 같은 소리가 나야 한다.
새로 지은 것은 넷이다. 기관총은 0.1초마다 쏘므로 한 발이 짧게 끝나야 잇달아 나도 뭉개지지 않는다. 나머지는 줍고, 다 쓰고, 떨어지는 소리다.
"""

import numpy as np

from night_sound import R, Made, at_, filt
from sfx_kit import blast, clock, fan, here, hinge, hump, later, mass, metal, push, strike, swoop, thud


def chatter(i: int) -> np.ndarray:
    """기관총 한 발. 낮게 두 하고 치고, 바로 뒤에 쇠로 된 탄띠가 착 하고 걸린다. 이어 쏘면 두두두두 사이로 쇳소리가 섞여 들린다.
    요원의 총은 떨어지는 음이 있고 경비의 총은 뭉툭하다. 이 총은 쇳소리로 갈린다."""
    m = Made(2600 + i)
    n = int(0.24 * R)
    t = clock(n)
    u = [1.0, 0.97, 1.035, 0.985][i]
    out = 1.7 * filt(blast(t, 0.95 / u), 160, 7500, 1) + 1.25 * thud(m, n, 176 * u, 74 * u, 70, 40, 0.35)
    out += fan(m, n, [[150 * u, 0.62, 0.0005, 0.026], [330 * u, 0.70, 0.0004, 0.020], [760 * u, 0.50, 0.0003, 0.012], [1700 * u, 0.34, 0.0003, 0.007], [3600 * u, 0.16, 0.0002, 0.004]], 0.45)
    out = push(out, 2.0)
    k = int(0.09 * R)
    for sec, g, base in ((0.030 + 0.002 * (i % 3), 0.62, 1480.0), (0.056 + 0.003 * (i % 2), 0.40, 2050.0)):
        out += at_(g * metal(m, k, 2611, base, 8, 0.016, 3.4, 0.5, u=u), sec, n)
    return here(filt(out, 62, 8200, 2), 0.09, n, i, True)


def rack(i: int) -> np.ndarray:
    """총을 집어 든다. 집자마자 노리쇠를 당기고, 놓으면 더 낮고 단단하게 닫힌다. 철컥, 하고 멎으면 쏠 수 있다는 뜻이다."""
    m = Made(2620 + i)
    n = int(0.52 * R)
    t = clock(n)
    drag = m.noise(n, 1300, 4200) * hump(later(t, 0.030), 0.050, 0.016) * (0.6 + 0.4 * np.sin(2 * np.pi * 150 * t))
    back = strike(m, n, [[1180, 0.020, 0.8], [1730, 0.024, 1.0], [2540, 0.016, 0.7], [3900, 0.009, 0.4]], 0.35)
    home = hinge(m, n, 540.0, 0.036, 0.5) + 0.55 * mass(m, n, 32, 130, 700, 8, 0.030, 3.0, 0.3, 0.6)
    out = 1.15 * back + 0.16 * drag + at_(0.95 * home, 0.125, n)
    return here(filt(out, 110, 7000, 2), 0.12, n, i)


def spent(i: int) -> np.ndarray:
    """마지막 탄을 쏘았다. 빈 약실을 공이가 탁 하고 때리고, 총이 휙 던져진다."""
    m = Made(2630 + i)
    n = int(0.46 * R)
    t = clock(n)
    dry = strike(m, n, [[1960, 0.010, 0.9], [2870, 0.008, 1.0], [4300, 0.005, 0.5]], 0.25) + 0.5 * mass(m, n, 33, 420, 1500, 6, 0.010, 3.0, 0.3, 0.6)
    arm = 260 * 2 ** (1.3 * np.sin(np.pi * np.clip((t - 0.09) / 0.24, 0, 1)))
    out = 0.95 * dry + 0.60 * swoop(m, n, arm, 0.34) * hump(later(t, 0.085), 0.090, 0.055)
    return here(filt(out, 150, 7000, 2), 0.10, n, i)


def clatter(i: int) -> np.ndarray:
    """총이 바닥에 떨어진다. 쇠가 덜그럭 부딪히고 0.2초 뒤에 한 번 더 작게 튄다(FallenArm 이 튀는 시간과 같다). 손잡이와 총열이 따로 닿아서 덜그럭이 둘로 갈라지고,
    헐거운 고리가 크게 짤랑거린다. 이 둘이 없으면 배전함의 뚜껑이 덜컹거리는 소리(box_loose)로 들린다."""
    m = Made(2640 + i)
    n = int(0.62 * R)
    u = [1.0, 1.06][i]
    k = int(0.22 * R)
    out = np.zeros(n)
    ring = [[2680 * u, 0.034, 0.8], [3320 * u, 0.028, 1.0], [4450 * u, 0.018, 0.6]]
    for sec, g, hz in ((0.0, 1.0, 420.0), (0.070, 0.55, 617.0), (0.200, 0.72, 470.0), (0.290, 0.40, 693.0)):
        out += at_(g * hinge(m, k, hz * u, 0.030, 0.45), sec, n)
    for sec, g in ((0.018, 0.58), (0.062, 0.51), (0.214, 0.48), (0.262, 0.38)):
        out += at_(g * strike(m, k, ring, 0.25), sec, n)
    return here(filt(out, 190, 7000, 2), 0.18, n, i)


# ── 표 ──────────────────────────────────────────────────────
# 뜻은 sfx_day.py 의 같은 이름의 표에 적혀 있다. 시험 방(GunTrial)이 열릴 때만 받는다

PACKS: dict = {"day_arms": {
    "mg_fire": [chatter, 4, 64, ""],
    "arms_pick": [rack, 1, 64, ""],
    "arms_out": [spent, 1, 56, ""],
    "arms_drop": [clatter, 2, 56, ""],
}}
STAND = {
    "mg_fire": ["bullet_fire", -2.0, 0.80],
    "arms_pick": ["lever_pull", -2.0, 1.40],
    "arms_out": ["lever_pull", -5.0, 1.70],
    "arms_drop": ["cover_break", -8.0, 1.40],
}
