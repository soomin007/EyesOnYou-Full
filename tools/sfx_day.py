"""밝은 방의 효과음을 짓는다(docs/design/sfx_list.md 의 "밝은 방의 효과음" 절).

    python tools/sfx_day.py                  모두 지어 assets/bgm/day/ 의 네 묶음에 담고 scripts/DayCues.gd 를 다시 쓴다. 그 뒤에 --import 를 한 번 돌린다
    python tools/sfx_day.py --pack day_cut   고른 묶음만 다시 짓는다(쉼표로 여럿). 재료(sfx_kit.py)를 고쳤으면 모두 다시 짓는다
    python tools/sfx_day.py --check          묶음을 다시 풀어, 예전 소리와 들리는 크기가 같은지와 찌그러지지 않는지를 잰다
    python tools/sfx_day.py --table          예전 소리와 새 소리를 한 줄씩 견준다(크기, 날카로움, 앞머리, 꼬리)
    python tools/sfx_day.py --wav <폴더>     새 소리를 낱낱의 wav 로도 남긴다

네트워크에서 받은 소리는 없다. numpy 로 짓고, 몇은 지금 게임에 있는 소리의 한 토막을 재료로 섞는다.
묶음은 넷이다. fx.mp3 는 게임이 켜진 뒤에 누구나 받는다. 나머지 셋은 그 소리가 나는 곳에 들어갈 때 SfxPlayer.bring 으로 받는다.
line.mp3 는 케이블을 끊고 VEIL 이 잇는 소리이고(지하철 시험판과 최종 보스전), cut.mp3 는 지하철 시험판, thread.mp3 는 최종 보스전의 것이다.
재료는 sfx_kit.py 에 있고, 뒤의 셋에 드는 소리는 sfx_cut.py 와 sfx_final.py 가 짓는다. 이 파일은 밝은 방의 소리를 짓고 넷을 모두 묶고 잰다.

어느 소리가 어떤 모양이어야 하는지는 docs/design/sfx_map.md 의 표가 정한다. 짓는 원칙은 여섯이다.
  1. 넓은 잡음이 확 터졌다가 바로 사라지는 모양(blast 와 fan)은 총과 폭발과 총알이 박히는 소리에만 쓴다. 그 모양이 곧 총소리로 들린다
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
import sfx_cut
import sfx_final
import sfx_level
from night_sound import R, ROOT, SFX, TAU, Made, at_, conv, db, drop, filt
from sfx_kit import *                # 재료. night_sound.py 가 day.strike 처럼 이 파일의 이름으로도 부른다

DAY = ROOT / "assets" / "bgm" / "day"
OUT = {"day_fx": DAY / "fx.mp3", "day_line": DAY / "line.mp3", "day_cut": DAY / "cut.mp3", "day_thread": DAY / "thread.mp3"}      # 이름은 BgmPlayer.TRACKS 의 것이다
TABLE = ROOT / "scripts" / "DayCues.gd"
LIMIT = {"day_fx": 1_000_000, "day_line": 260_000, "day_cut": 360_000, "day_thread": 340_000}      # 묶음은 이 크기(바이트)를 넘지 않는다
SONGS = {"Cold Gear": -8.0, "Cold Wire": -8.0, "Glass Protocol": -8.0}      # 소리가 얹히는 곡과 그 크기(BgmPlayer.BASE_DB). 곡마다 AT 초에서 한 토막씩 쓴다
AT = (38.0, 71.0, 109.0)
SONG: list[ear.Song] = []           # 곡 토막 아홉. main 에서 채운다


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
    """경비의 총. 요원의 총보다 낮고 뭉툭하며 떨어지는 음이 없다. 본편의 것에 몸통과 방의 답을 더했다.
    12월 25일에 처음 지은 것이다. 다음 날 더 뭉툭하게 지은 것은 싸우는 중에 너무 안 들린다고 하여 이것으로 되돌렸다(2026-12-27)."""
    m = Made(1290 + i)
    n = int(0.52 * R)
    t = clock(n)
    dry = ns.load(SFX / f"enemy_patrol_fire{i + 1}.wav")
    out = at_(dry / np.abs(dry).max(), 0, n) + 0.80 * thud(m, n, 192, 80, 46, 23, 0.5)
    out += 0.50 * fan(m, n, [[260, 0.9, 0.0005, 0.044], [520, 0.85, 0.0004, 0.032], [1050, 0.6, 0.0003, 0.018], [2300, 0.32, 0.0003, 0.008], [4600, 0.15, 0.0002, 0.004]], 0.5)
    return here(filt(push(out, 1.7), 60, 7000, 2), 0.24, n, i + 1)


def rifle(i: int) -> np.ndarray:
    """저격수가 쏘는 소리. 이 게임에서 가장 굵은 총이다. 짧고 세게 갈라진 다음 낮은 소리가 길게 구르고, 먼 벽이 두 번 답한다.
    예전 것은 앞에 0.06초가 비어 있고 겨누던 선보다 0.1초 늦게 터졌다. 두 박자로 나눠 다시 지은 것보다 이것이 낫다고 하여 되돌렸다(2026-12-27)."""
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


# ── 총알이 닿은 것. 잡음을 붓지 않고, 맞은 물건이 저마다의 높이로 운다 ──

def wall(i: int) -> np.ndarray:
    """바리케이드와 코어가 총에 맞을 때, 천장의 조각이 바닥에 떨어질 때 나는 소리. 모래주머니를 친 듯 둔하게 툭 하고, 딱 하는 데도 우는 음도 없다.
    요원의 총알이 벽에 빗나갔을 때는 아무 소리도 내지 않는다. 처음 것은 총소리 같다고 했고 다시 지은 것은 물방울 같다며 왜 넣었느냐고 물었다(2026-12-27).
    소리는 맞혔을 때만 나야 맞힌 줄 안다."""
    m = Made(1220 + i)
    n = int(0.22 * R)
    t = clock(n)
    u = [1.0, 0.95, 1.06, 0.98][i]
    out = mass(m, n, 56, 120, 560, 12, 0.026, 8.0, 0.35, 0.6, u) + 0.05 * m.noise(n, 380, 1000) * hump(t, 0.020, 0.030)
    return here(filt(out, 90, 1500, 2), 0.07, n, i)


def hit(i: int) -> np.ndarray:
    """총알이 몸에 맞는 소리. 짧은 앞머리 뒤로 낮은 충격이 붙고, 곧바로 한 번 더 작게 으스러진다. 다치는 소리나 쓰러지는 소리가 같은 순간에 겹친다.
    두꺼운 천에 박히는 무른 소리로 다시 지었다가 벽에 맞는 소리와 헷갈린다고 하여 처음 것으로 되돌렸다(2026-12-27)."""
    m = Made(1210 + i)
    n = int(0.22 * R)
    t = clock(n)
    u = [1.0, 0.93, 1.07, 0.97][i]
    crush = [[310 * u, 0.62, 0.0004, 0.021], [620 * u, 0.72, 0.0003, 0.017], [1250 * u, 0.60, 0.0003, 0.012], [2500 * u, 0.42, 0.0002, 0.007], [5000 * u, 0.24, 0.0002, 0.0032]]
    out = 1.25 * thud(m, n, 300 * u, 112 * u, 70, 34, 0.4) + 0.9 * filt(blast(t, 0.8), 200, 8000, 1) + fan(m, n, crush, 0.5)
    out += at_(0.42 * fan(m, n, crush[:4], 0.75), 0.015 + 0.003 * (i % 3), n)
    return here(filt(push(out, 2.1), 78, 9500, 2), 0.12, n, i)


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

def boom(i: int, size: float = 1.0, sharp: float = 1.0, seed: int = 1270) -> np.ndarray:
    """폭발. 갈라지는 앞머리, 가슴을 미는 낮은 충격, 높은 소리부터 사그라드는 불덩이, 뒤늦게 떨어지는 조각의 네 층이다.
    낮은 층을 세게 눌러 200~600Hz 에 배음을 얹었다. 그래서 폰에서도 폭발로 들린다. 예전 것은 힘의 83% 가 150Hz 아래였다.
    앞머리를 없애고 부풀어 오르게 다시 지은 것은 눌린 것처럼 들린다고 하여, 요란한 이것으로 되돌렸다(2026-12-27)."""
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
    """자폭병이 터지는 소리. 폭탄이 터지는 소리를 더 크고 낮게 키우고, 등에 멘 것이 마저 터지듯 0.13초 뒤에 한 번 더 부푼다.
    딱 갈라지는 앞머리를 세우면 총소리 같다고 했고, 쇳조각을 튀기면 벨 소리처럼 맑다고 했다(2026-12-25, 12-27). 그래서 앞머리는 죽이고 쇳소리는 넣지 않는다."""
    first, after = boom(i, 1.20, 0.55, 1285), boom((i + 1) % 3, 0.80, 0.40, 1291)
    out = np.zeros((len(first), 2))
    out += first / np.abs(first).max()
    k = int(0.13 * R)
    tail = after[: len(out) - k] / np.abs(after).max() * 0.72
    out[k : k + len(tail)] += tail
    m = Made(1296 + i)
    n = len(out)
    t = clock(n)
    rain = np.zeros(n)
    for a in range(9):                                                                         # 벽과 천장에서 떨어진 것이 바닥에 둔하게 떨어진다
        rain += at_(mass(m, int(0.16 * R), 57, 120, 720, 10, 0.024, 4.0, 0.3, 0.6, m.r.uniform(0.8, 1.2)) * m.r.uniform(0.5, 1.0), 0.34 + 0.085 * a + m.r.uniform(0, 0.03), n) * 0.86**a
    under = drop(n, 92, 31, 6, 3.0) * np.minimum(t / 0.010, 1)                                  # 발밑이 꺼지는 낮은 음
    return out + (0.16 * rain / np.abs(rain).max() + 0.30 * np.tanh(2.0 * under))[:, None]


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
    return {k: float(re.search(r"^const %s: float = ([\d.]+)" % k, src, re.M)[1]) for k in ("AIM_TIME", "ELITE_AIM_TIME", "NEST_AIM_TIME")}


def aim(who: str, _: int = 0) -> np.ndarray:
    """저격수가 겨누는 소리. 겨누는 동안 톱니가 점점 빨리 감기고 음이 차오른다. 쏘는 소리로만 끝나야 하므로 끝을 맺지 않고 남는다.
    조준 시간이 저격수마다 다르므로 시간마다 하나씩 짓는다. 똑딱이와 걸쇠로 다시 지은 것보다 이것이 낫다고 하여 되돌렸다(2026-12-27).
    예전 것은 바람 소리에 가까워 다른 바람 소리와 섞였다. 감길 때마다 딱딱 끊겨야 싸우는 중에도 들린다."""
    m = Made(1300)
    total = aims()[who]
    n = int((total + 0.85) * R)
    t = clock(n)
    u = np.clip(t / total, 0, 1)
    hz = 392.0 * 2 ** (0.90 * u**1.4)
    beat = np.cumsum(8.0 + 17 * u**1.6) / R
    phase = TAU * np.cumsum(hz) / R
    tone = np.zeros((n, 2))
    for c in (0, 1):
        for h in range(1, 8):
            g = h**-0.55 * np.exp(-((hz * h / 2600) ** 2))
            tone[:, c] += g * (np.sin(phase * h * (1.004 if c else 0.997) + c) + 0.55 * np.sin(phase * h * 1.0595 + 2 * c))      # 반음을 겹쳐 편하지 않다
    pulse = 0.16 + 0.84 * (0.5 + 0.5 * np.cos(TAU * beat)) ** 2.2
    shape = db(-11 * (1 - u) ** 1.2) * np.minimum(t / 0.004, 1) * np.where(t > total, 0.60 * np.exp(-(t - total) / 0.36) + 0.40 * np.exp(-(t - total) / 0.03), 1.0)
    out = 0.42 * tone * pulse[:, None]
    k = int(0.045 * R)
    for when in np.append(0.0, t[1:][np.diff(np.floor(beat)) > 0]):                          # 톱니가 하나씩 걸린다
        if when < total + 0.35:
            tooth = metal(m, k, 131, 640.0, 8, 0.009, 4.5, 0.2) + 0.55 * m.noise(k, 900, 3000) * np.exp(-clock(k) * 230)
            out += at_(1.15 * tooth, when, n)[:, None]
    out = np.tanh(out * shape[:, None] * 0.9)
    return filt(out, 170, 5200, 2)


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


def curtain(_: int) -> np.ndarray:
    """길을 막던 빛의 막이 꺼지는 소리. 떠 있던 맑은 울림이 숨을 내쉬듯 다섯 반음쯤 내려앉으며 사라진다. 쇠가 부딪히는 것은 없다.
    훈련 구역에서 이 막이 꺼질 때 빗장 끄는 소리(bolt)를 냈더니 무엇에서 나는 소리인지 모르겠고 거슬린다는 말을 들었다(2026-12-27)."""
    n = int(0.85 * R)
    t = clock(n)
    fall = 2 ** (-0.42 * (1 - np.exp(-t / 0.16)))
    out = np.zeros((n, 2))
    for hz, amp, side in ((SOL4, 1.0, 0.44), (RE5, 0.62, 0.60), (SOL5, 0.20, 0.36), (RE6, 0.07, 0.62)):
        x = amp * np.sin(TAU * np.cumsum(hz * fall) / R) * np.exp(-t / (0.20 if hz < 600 else 0.13)) * np.minimum(t / 0.014, 1)
        out += np.stack([x * (1 - side), x * side], 1) * 1.6
    breath = np.stack([swoop(Made(1415 + c), n, 2600 * 2 ** (-1.7 * np.clip(t / 0.40, 0, 1)), 0.45) for c in (0, 1)], 1)
    out += 0.16 * breath * hump(t, 0.05, 0.13)[:, None]
    return here_(out, 0.24, n, 1)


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
    "field_off": [curtain, 1, 56, "ui_confirm"],
    "plate_step_inactive": [plate_off, 1, 56, ""],
    "plate_step_active": [plate_on, 1, 56, ""],
    "light_clunk": [switch, 1, 56, ""],
    "power_cut": [outage, 1, 56, ""],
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
}
# 같은 소리를 함께 쓰는 다른 자리의 이름. 묶음에는 한 번만 넣는다
SHARE = {"rumble": "collapse"}
# 화면 안의 자리에서 나는 소리. AudioStreamPlayer2D 는 가운데에서 두 귀에 절반씩 보내므로 6dB 작다
PLACED = {"bullet_impact_enemy", "bullet_impact_wall", "bullet_deflect_shield", "enemy_hurt", "enemy_death", "body_fall", "bomb_explode", "enemy_bomber_explode",
          "enemy_patrol_fire", "enemy_sniper_charge", "enemy_sniper_fire", "enemy_notice", "cover_break", "lamp_break", "enemy_grenade_throw", "bomb_throw",
          "enemy_drone_drop", "spike_hit", "boss_hurt", "boss_missile_launch", "boss_phase_change", "boss_death", "shell_fall", "beam_near", "boss_lock"}
# 띠의 힘은 이만큼(dB)까지 더 쓴다. 힘이 좁은 음역에 모인 소리는 같은 힘이라도 작게 들린다. 귀가 띠마다의 크기를 더해서 듣기 때문이다.
# 그래서 부딪히는 잡음을 물건이 우는 소리로 바꾸면 힘을 더 줘야 예전만큼 들린다. 들리는 크기(over 와 alone)는 그대로 지킨다
NEAR = 6.0
ALONE = 4.0                         # 홀로 들을 때의 크기는 이만큼(phon) 넘게 키우지 않는다
# 홀로 들을 때 더 커져도 되는 것
WEIGHTY = {"bomb_explode": 8.0, "enemy_patrol_fire": 9.0}     # 예전 폭발은 힘의 83%가 150Hz 아래에 있어서 홀로 들으면 총보다 작았다. 경비의 총은 아래 ROOMY 의 까닭과 같다
# 게임에서 나는 봉우리의 천장(dB). 이보다 높으면 꼭대기만 눌러 낮추고 크기를 다시 맞춘다.
# 세 갈래로 쏘는 총은 한 프레임에 셋이 벽이나 적에 맞아서 봉우리도 셋이 겹친다. 그런 소리(SPRAY)는 천장을 더 낮춘다.
ONCE, THRICE = -6.0, -10.0
SPRAY = {"bullet_impact_wall", "bullet_impact_enemy", "bullet_deflect_shield", "enemy_hurt"}
# 띠의 힘을 더 키워도 되는 것(dB). 까닭을 함께 적는다
LOUDER = {
    "ui_focus": [12.0, "예전 것은 거의 5kHz 위의 바스락거림뿐이라 띠의 힘으로는 견줄 수 없다"],
    "bullet_impact_enemy": [10.0, "적에게 맞은 소리가 다른 소리에 묻히면 맞혔는지 알 수 없다"],
    "enemy_patrol_fire": [10.0, "아래 ROOMY 의 까닭과 같다"],
    "bullet_impact_wall": [12.0, "둔한 소리라 힘이 낮은 데 모여 있다. 힘을 더 줘야 변주마다 같은 크기로 들린다"],
    "enemy_hurt": [10.0, "위와 같다"],
}
# 곡 위에서 예전과 다르게 도드라져야 하는 것(배). 1보다 작으면 예전보다 작게 들리도록 맞춘다. 까닭을 함께 적는다.
# 예전 소리끼리의 크기 차례에도 틀린 데가 있었다. 맞힌 것보다 빗나간 것이 크고, 폭발보다 던지는 것이 컸다. 하나하나를 예전 크기에 맞추기만 하면 그 차례까지 물려받는다
ROOMY = {
    "bullet_impact_wall": [0.42, "바리케이드와 코어가 맞을 때만 나는 소리가 되었다. 맞힌 소리보다 훨씬 작아야 헷갈리지 않는다"],
    "enemy_patrol_fire": [1.70, "사용자가 너무 안 들린다고 했다(2026-12-27). 예전 것의 크기에 맞추면 요원의 총의 절반도 되지 않아서, 싸우는 중에 누가 나를 쏘는지 들리지 않았다"],
    "enemy_death": [1.20, "쓰러뜨린 한 발이 그냥 맞힌 한 발보다 또렷해야 한다"],
    "bullet_deflect_shield": [0.85, "연달아 쏘는 동안 계속 난다. 예전 것은 요원의 총보다도 컸다"],
    "player_jump": [0.50, "걸음과 착지보다 15phon 이나 커서, 한 판에 수백 번 뛰는 동안 가장 귀에 걸리는 소리였다"],
    "player_jump_air": [0.50, "위와 같다"],
    "skill_active_use": [0.65, "던지는 소리가 그것이 터지는 소리보다 컸다. 예전에는 작아서 들리지 않는다는 말을 들었으므로 이보다 더 줄이지는 않는다. 그때 것은 힘의 87%가 150Hz 아래에 있었고 이것은 거의 없다"],
    "enemy_sniper_charge": [0.90, "음이 하나로 좁아져서 같은 크기면 더 귀를 찌른다"],
    "sniper_quick": [0.90, "위와 같다"],
    "sniper_nest": [0.90, "위와 같다"],
    "enemy_sniper_fire": [0.85, "예전 것은 요원의 총의 한 배 반으로 들렸다. 낫다고 고른 때의 크기에 맞춘다"],
    "bomb_explode": [2.1, "예전 폭발은 요원의 총보다 작게 들렸고, 그 1.7배로 맞춘 것도 눌린 것처럼 들린다고 했다(2026-12-27). 이 게임에서 가장 요란해도 되는 소리다"],
    "enemy_bomber_explode": [1.10, "폭탄이 터지는 소리보다 작으면 자폭이 하찮게 들린다"],
    "enemy_notice": [1.35, "예전 것은 싸우는 중에 총소리에 묻혀 0.2초 뒤에야 들렸다. 알아챈 것을 모르면 피할 수 없다"],
    "xp_collect": [1.25, "음이 하나로 좁아져서 같은 크기로는 총성 사이에서 사라진다"],
    "heal_shard": [1.25, "위와 같다"],
}
# 게임이 늘 높이를 바꿔 트는 소리와 그 배. 들리는 크기는 바꾼 뒤의 것으로 맞춘다
BENT = {"collapse": 0.66, "boss_lock": 1.35}
# 천천히 차오르는 것이 뜻인 소리. 그 밖의 것은 나야 할 순간에 바로 커져야 한다
SWELL = {"enemy_sniper_charge", "sniper_quick", "sniper_nest", "boss_windup", "jet", "boss_steam", "boss_missile_launch", "boss_dash"}
# 스스로 끝을 맺는 소리. 멎는 때에 뜻이 있어서 끝을 더 줄이지 않는다. 다른 두 파일이 채운다
ENDS: set = set()
# 예전보다 덜 도드라지는 채로 두는 것
SOFTER = {
    "player_death": "예전 것은 어느 소리보다 크고 1초를 울렸다. 띠의 힘을 맞췄으니 더 키우면 찌그러진다",
}
# 아래는 다른 두 파일이 채운다
WHERE: dict = {}                    # 이름 -> 묶음. 적지 않은 것은 day_fx 다
STAND: dict = {}                    # 예전 소리 한 벌에는 없는 소리 -> [대신할 예전 소리, 더하는 dB, 곱하는 높이]. 대신할 것이 없으면 이름을 비운다. 예전 소리로 들을 때는 아무 소리도 나지 않는다
WAS: dict = {}                      # 그 자리에서 예전 소리 여럿이 함께 나던 것 -> STAND 와 같은 꼴의 목록
SIZE: dict = {}                     # 예전에는 소리가 없던 자리 -> [이만큼 크게 들릴 예전 소리, 더하는 dB, 곱하는 높이, 까닭]
LOOPS: dict = {}                    # 끊이지 않고 되풀이되는 소리 -> [짓는 함수, 1초에 몇 개, dB]


def _join() -> None:
    for part in (sfx_cut, sfx_final):
        for table, into in ((part.PACKS, CUES), (getattr(part, "LOOPS", {}), LOOPS)):
            for pack, rows in table.items():
                into.update(rows)
                WHERE.update({name: pack for name in rows})
        for name in ("PLACED", "SPRAY", "SWELL", "ENDS", "WEIGHTY", "LOUDER", "SOFTER", "ROOMY", "STAND", "WAS", "SIZE"):
            globals()[name].update(getattr(part, name, ()))


_join()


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
    """name 이 갈아 끼울 예전 소리와, 그 자리에서 더하던 dB 와 높이. 예전에 소리가 없던 자리는 크기를 견줄 소리이다."""
    return (SIZE[name][:3] if name in SIZE else STAND.get(name)) or [CUES[name][3] or name if name in CUES else name, 0.0, 1.0]


def steady(name: str) -> float:
    """SfxPlayer 가 소리마다 늘 더하는 보정(dB). 예전 한 벌에 없는 소리에는 대신할 소리의 것을 더한다."""
    return sfx_level.offsets().get(STAND[name][0] if name in STAND else lent(name)[0], 0.0)


def in_game(name: str) -> float:
    """SfxPlayer 가 이 자리의 소리에 더하는 크기(dB). 자리가 있는 소리는 두 귀에 나뉘는 몫까지 친다."""
    return sfx_level.BASE + steady(name) - (6.0 if name in PLACED or (lent(name)[0] in PLACED and name not in STAND) else 0.0)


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
    own = lambda like: sfx_level.offsets().get(like, 0.0) - steady(name)
    if name in WAS:                                                        # 여럿이 함께 나던 자리는 섞어서 돌려준다
        xs = [bent(ears(old_files(like)[0]), high) * db(up + own(like)) for like, up, high in WAS[name]]
        out = np.zeros((max(map(len, xs)), 2))
        for x in xs:
            out[: len(x)] += x
        return [out]
    like, up, high = lent(name)
    return [bent(slowed(ears(p), name), high) * db(up + (own(like) if name in SIZE else 0.0)) for p in old_files(like)]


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


def build(keep: Path | None, packs: list[str]) -> dict:
    old = read_table() | read_loops() if len(packs) < len(OUT) else {}
    jobs = [(name, i) for name, c in CUES.items() for i in range(c[1]) if pack_of(name) in packs]
    with ThreadPoolExecutor(8) as ex:
        was = dict(ex.map(lambda k: (k, old_size(k)), dict.fromkeys(j[0] for j in jobs)))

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
    table: dict = {name: [] if pack_of(name) in packs else old[name] for name in CUES}
    blob = {pack: b"" for pack in packs}
    for (name, _), (raw, gain) in zip(jobs, parts):
        table[name].append([len(blob[pack_of(name)]), len(raw), round(gain, 1)])
        blob[pack_of(name)] += raw
    for name, (fn, rate, size) in LOOPS.items():                          # 되풀이되는 소리는 이음매가 없도록 눌러 담지 않고 그대로 끝에 붙인다
        if pack_of(name) not in packs:
            table[name] = old[name]
            continue
        x = fn()
        raw = (np.clip(x / np.abs(x).max() * 0.90, -1, 1) * 32767).astype("<i2").tobytes()
        table[name] = [len(blob[pack_of(name)]), len(raw), rate, size]
        blob[pack_of(name)] += raw
    for pack in packs:
        OUT[pack].parent.mkdir(parents=True, exist_ok=True)
        OUT[pack].write_bytes(blob[pack])
    return table | {a: table[b] for a, b in SHARE.items()}


def pack_of(name: str) -> str:
    return WHERE.get(name, "day_fx")


def write_table(table: dict) -> None:
    loops = "\n".join('\t"%s": {\n%s\n\t},' % (pack, "\n".join('\t\t"%s": [%d, %d, %d, %.1f],' % (k, *table[k]) for k in LOOPS if pack_of(k) == pack)) for pack in OUT if any(pack_of(k) == pack for k in LOOPS))
    table = {k: v for k, v in table.items() if k not in LOOPS}
    rows = "\n".join('\t"%s": {\n%s\n\t},' % (pack, "\n".join('\t\t"%s": [%s],' % (k, ", ".join("[%d, %d, %.1f]" % tuple(v) for v in vs)) for k, vs in table.items() if pack_of(k) == pack)) for pack in OUT)
    likes = "\n".join('\t"%s": "%s",' % (k, CUES[SHARE.get(k, k)][3]) for k in table if CUES[SHARE.get(k, k)][3])
    stands = "\n".join('\t"%s": ["%s", %.1f, %.2f],' % (k, *v) for k, v in STAND.items())
    TABLE.write_text(f'''class_name DayCues
extends RefCounted

# 밝은 방의 효과음 표. tools/sfx_day.py 가 쓴다. 손으로 고치지 않는다.
# 묶음(assets/bgm/day/)마다, 소리마다 [시작 바이트, 바이트 수, 예전 소리와 크기를 맞추는 dB] 들이다. 여럿이면 번갈아 튼다.
# day_fx 는 게임이 켜진 뒤에 받고, 나머지는 그 소리가 나는 곳에 들어갈 때 SfxPlayer.bring 으로 받는다.

const BYTES: Dictionary = {{{", ".join('"%s": %d' % (pack, p.stat().st_size) for pack, p in OUT.items())}}}          # 묶음의 크기. 받은 것이 이와 다르면 표와 짝이 맞지 않는 다른 판의 파일이다
const MARK: Dictionary = {{{", ".join('"%s": "%s"' % (pack, ns.mark(p)) for pack, p in OUT.items())}}}          # 묶음의 내용으로 지은 글자. 받는 주소에 붙여서, 소리를 고치면 브라우저가 쥐고 있던 것을 쓰지 않게 한다
const PACK: Dictionary = {{
{rows}
}}
# 끊이지 않고 되풀이되는 소리. 묶음의 끝에 16비트 한 줄로 붙어 있다. [시작 바이트, 바이트 수, 1초에 몇 개, 더하는 dB] 이고 SfxPlayer.loop 로 꺼내 쓴다.
const LOOP: Dictionary = {{
{loops}
}}
# 다른 소리를 빌려 쓰던 자리의 이름(SfxPlayer.play 의 cue)과 빌려 쓰던 소리. 그 둘이 함께 올 때 제 소리를 튼다.
const LIKE: Dictionary = {{
{likes}
}}
# 예전 소리 한 벌에는 없는 소리. 예전 소리로 들을 때와 묶음을 아직 받지 못했을 때는 [예전 소리, 더하는 dB, 곱하는 높이] 로 대신한다.
# 이름이 비어 있는 것은 예전에 소리가 없던 자리이다. 그때는 아무 소리도 내지 않는다.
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


def read_loops() -> dict:
    """되풀이되는 소리의 표. 이름 -> [시작 바이트, 바이트 수, 1초에 몇 개, dB]"""
    src = re.search(r"const LOOP: Dictionary = \{(.*?)\n\}", TABLE.read_text(encoding="utf-8"), re.S)[1]
    return {k: [int(a), int(b), int(c), float(d)] for k, a, b, c, d in re.findall(r'"(\w+)": \[(\d+), (\d+), (\d+), (-?[\d.]+)\]', src)}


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
    loops = read_loops()
    size = {pack: p.stat().st_size for pack, p in OUT.items()}
    bad = 0
    for pack, big in size.items():
        ends = max([c[0] + c[1] for k, v in table.items() for c in v if pack_of(k) == pack] + [c[0] + c[1] for k, c in loops.items() if pack_of(k) == pack])
        if big > LIMIT[pack] or ends != big or set(table) != set(CUES) | set(SHARE) or set(loops) != set(LOOPS) or f'"{pack}": "{ns.mark(OUT[pack])}"' not in TABLE.read_text(encoding="utf-8"):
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
            top = (np.where(e > 0.8 * e.max())[0][-1] + 1) / 100
            if abs(top - aims()[CUES[name][0].args[0]]) > 0.06:
                why.append("쏘는 때는 %.2f초인데 겨누는 소리가 %.2f초에 가장 크다. 다시 지어야 한다" % (aims()[CUES[name][0].args[0]], top))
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
        print("[sfx_day] 소리 %d가지 %d개, 되풀이되는 것 %d가지, %s, 고칠 것 %d개" % (len(new), sum(map(len, new.values())), len(loops), ", ".join("%s %dKB" % (OUT[pack].name, big // 1024) for pack, big in size.items()), bad))
    return bad


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--table", action="store_true")
    ap.add_argument("--wav", default="")
    ap.add_argument("--pack", default=",".join(OUT))
    a = ap.parse_args()
    if a.check or a.table:
        return min(compare(a.table), 1)
    keep = Path(a.wav) if a.wav else None
    if keep:
        keep.mkdir(parents=True, exist_ok=True)
    open_rooms()
    open_song()
    write_table(build(keep, a.pack.split(",")))
    return min(compare(True), 1)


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
