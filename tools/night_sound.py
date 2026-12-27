"""어두운 방 시험판의 소리를 짓는다(docs/design/dark_trial.md 의 소리 절).

    python tools/night_sound.py                   모두 지어 assets/bgm/night/ 에 넣고 scripts/night/NightCues.gd 를 다시 쓴다
    python tools/night_sound.py --only fx         효과음 묶음만(air, low, pulse, song, fx 가운데 쉼표로)
    python tools/night_sound.py --check           지어 둔 파일의 이음매를 잰다. 들릴 만한 이음매가 있으면 실패
    python tools/night_sound.py --wav <폴더>      낱낱의 소리를 wav 로도 남긴다(그림으로 볼 때)

계속 도는 소리는 다섯이다. air 는 방의 공기, low 는 낮은 울림, pulse 는 맥박, song 은 막의 곡에서 열여섯 마디를 잘라 이은 것,
dim 은 같은 자리의 곡을 벽 너머로 들리게 거른 것이다. low, pulse, song, dim 은 박자가 같아서 함께 시작하면 언제나 맞물린다.
웹에서는 버스 효과를 믿을 수 없으므로 거른 판을 여기서 미리 만들어 둔다.

효과음은 fx.mp3 한 파일에 이어 붙인다. 조각마다 온전한 mp3 이고, 어디서 어디까지인지는 NightCues.gd 의 표가 안다.
그래서 웹에서는 시험판을 열 때 여섯 파일만 받는다. pck 에는 들어가지 않는다(export_presets.cfg 가 assets/bgm 을 뺀다).
"""

import argparse
import hashlib
import inspect
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np

import ear

ROOT = Path(__file__).resolve().parent.parent
SFX = ROOT / "assets" / "sfx"
OUT = ROOT / "assets" / "bgm" / "night"
TABLE = ROOT / "scripts" / "night" / "NightCues.gd"
SONG = ROOT / "assets" / "bgm" / "Cold Wire.mp3"
R = 44100
TAU = 2 * np.pi
BASE = -6.0                        # SfxPlayer.BASE_DB

# 막의 곡은 130 BPM 이다. 두 마디의 표본 수를 정수로 두고 나머지를 그 배수로 맞춘다.
BAR2 = 162831
SONG_N = BAR2 * 8                  # 열여섯 마디, 29.54초
LOW_N = BAR2 * 4                   # 여덟 마디
AIR_N = R * 48
LEAD = 1152 * 5                    # 도는 소리의 앞에 끝부분을 이만큼 덧붙인다. mp3 가 앞을 뭉개도 도는 자리는 온전하다
TAIL = 1152                        # 끝에도 이만큼 이어 담고, 풀 때 버리게 적어 둔다(cut_tail)
SONG_AT = 1.735                    # 곡의 첫 마디가 시작하는 자리(초). 북이 울리기 9ms 앞이다
SONG_BARS = (8, 92)                # 여덟 마디씩 두 자리. 앞뒤가 가장 닮은 자리를 재서 골랐다


# ── 바탕이 되는 것 ───────────────────────────────────────────

def load(p: Path, ch: int = 1) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(p), "-map", "0:a:0", "-ac", str(ch), "-ar", str(R), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, ch).astype(np.float64).squeeze()


def db(v: float) -> float:
    return 10 ** (v / 20)


def filt(x: np.ndarray, lo: float = 0.0, hi: float = 0.0, order: int = 2) -> np.ndarray:
    """lo 와 hi 사이만 남긴다. 한 바퀴 도는 소리에 써도 이음매가 생기지 않는다."""
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / R), 1e-3)
    g = np.ones_like(f)
    if hi:
        g = g / np.sqrt(1 + (f / hi) ** (2 * order))
    if lo:
        g = g / np.sqrt(1 + (lo / f) ** (2 * order))
    return np.fft.irfft(np.fft.rfft(x, axis=0) * (g if x.ndim == 1 else g[:, None]), len(x), axis=0)


class Made:
    """씨앗이 정해진 재료 상자. 같은 씨앗이면 언제 지어도 같은 소리가 나온다."""

    def __init__(self, seed: int):
        self.r = np.random.default_rng(seed)

    def noise(self, n: int, lo: float, hi: float, order: int = 2) -> np.ndarray:
        x = filt(self.r.standard_normal(n), lo, hi, order)
        return x / (np.sqrt((x**2).mean()) + 1e-12)

    def ring(self, n: int, modes: list, bend: float = 0.0) -> np.ndarray:
        """때린 물건이 저마다의 높이로 우는 소리. modes 는 [Hz, 1/e 로 주는 시간, 크기] 들이다."""
        t = np.arange(n) / R
        out = np.zeros(n)
        for hz, fall, amp in modes:
            hz = hz * (1 + self.r.uniform(-0.012, 0.012))
            out += amp * np.sin(TAU * hz * t * (1 + bend * np.exp(-t * 60)) + self.r.uniform(-0.4, 0.4)) * np.exp(-t / fall)
        return out * np.minimum(t / 0.0004, 1)

    def grains(self, n: int, count: int, spread: float, start: float, lo: float, hi: float, size: float = 0.0016) -> np.ndarray:
        """부스러기가 바닥에 흩어지는 소리"""
        out = np.zeros(n)
        for _ in range(count):
            at = int((start + self.r.exponential(spread)) * R)
            k = int(size * self.r.uniform(0.6, 2.4) * R * 5)
            if at + k >= n:
                continue
            hz = np.exp(self.r.uniform(np.log(lo), np.log(hi)))
            u = np.arange(k) / R
            g = self.r.uniform(0.2, 1.0) ** 2 * np.exp(-(at / R - start) * 3.0)
            out[at:at + k] += g * (np.sin(TAU * hz * u) * 0.7 + self.r.standard_normal(k) * 0.35) * np.exp(-u / (size * self.r.uniform(0.7, 2.0)))
        return out


def at_(x: np.ndarray, sec: float, n: int) -> np.ndarray:
    k = int(sec * R)
    out = np.zeros(n)
    m = min(len(x), n - k)
    if m > 0:
        out[k:k + m] = x[:m]
    return out


def drop(n: int, hi: float, lo: float, fast: float, fall: float) -> np.ndarray:
    """높이가 떨어지는 낮은 소리. 몸통과 바닥이 받는 충격이다."""
    t = np.arange(n) / R
    return np.sin(TAU * (lo * t + (hi - lo) / fast * (1 - np.exp(-fast * t)))) * np.exp(-t * fall) * np.minimum(t / 0.0006, 1)


# ── 방의 울림 ────────────────────────────────────────────────

def room(seed: int, secs: float = 1.6, src: tuple = (15.0, 4.2, 1.4), ear: tuple = (17.4, 5.6, 1.7)) -> np.ndarray:
    """길이 38m, 폭 13m, 높이 8.5m 인 콘크리트 방이 짧은 소리 하나에 답하는 모양. 두 귀의 것이다.
    처음 90ms 는 벽과 바닥과 천장에 비친 자리를 하나하나 세고, 그 뒤는 높은 소리부터 사라지는 잔향이다."""
    m = Made(seed)
    n = int(secs * R)
    size = np.array([38.0, 13.0, 8.5])
    src, ear = np.array(src) + m.r.uniform(-0.4, 0.4, 3), np.array(ear)
    by = np.zeros((9, n, 2))
    for ix in range(-3, 4):
        for iy in range(-4, 5):
            for iz in range(-4, 5):
                for p in range(8):
                    q = np.array([p & 1, p >> 1 & 1, p >> 2 & 1])
                    pos = 2 * np.array([ix, iy, iz]) * size + (1 - 2 * q) * src
                    bounces = abs(2 * ix - q[0]) + abs(2 * iy - q[1]) + abs(2 * iz - q[2])
                    if bounces == 0 or bounces > 8:
                        continue
                    d = pos - ear
                    far = float(np.linalg.norm(d))
                    side = d[0] / far
                    for c in (0, 1):
                        sign = -1.0 if c == 0 else 1.0
                        k = (far - sign * side * 0.12) / 343.0 * R
                        if k < n - 1:
                            by[int(bounces), int(k), c] += (0.62 + 0.38 * sign * side) * 0.80**bounces / far * m.r.choice([1.0, 1.0, -1.0])
    early = np.zeros((n, 2))
    for b in range(1, 9):
        early += filt(by[b], 70.0, 7800.0 * 0.80**b, 1)
    t = np.arange(n) / R
    late = np.zeros((n, 2))
    edges = np.geomspace(60, 12000, 11)
    for i in range(10):
        mid = float(np.sqrt(edges[i] * edges[i + 1]))
        rt = float(np.interp(np.log(mid), np.log([80, 250, 800, 2000, 5000, 11000]), [1.45, 1.35, 1.15, 0.90, 0.52, 0.30]))
        gain = float(np.interp(np.log(mid), np.log([80, 250, 800, 2000, 5000, 11000]), [0.8, 1.0, 0.95, 0.62, 0.30, 0.10]))
        for c in (0, 1):
            late[:, c] += gain * m.noise(n, edges[i], edges[i + 1]) * np.exp(-6.908 * t / rt)
    rise = np.clip((t - 0.018) / 0.075, 0, 1) ** 1.5
    late *= rise[:, None]
    a, b = int(0.060 * R), int(0.110 * R)                      # 두 가지가 만나는 자리의 세기를 같게 맞춘다
    late *= np.sqrt((early[a:b] ** 2).mean() / (late[a:b] ** 2).mean()) * 1.25
    early *= np.clip(1.6 - t / 0.09, 0, 1)[:, None]
    ir = early + late
    ir[-int(0.2 * R):] *= np.linspace(1, 0, int(0.2 * R))[:, None] ** 2
    return ir / np.sqrt((ir**2).sum() / 2)


def conv(x: np.ndarray, ir: np.ndarray, n: int) -> np.ndarray:
    m = len(x) + len(ir)
    y = np.fft.irfft(np.fft.rfft(x, m)[:, None] * np.fft.rfft(ir, m, axis=0), m, axis=0)[:n]
    return np.pad(y, ((0, max(0, n - len(y))), (0, 0)))


def conv_loop(x: np.ndarray, ir: np.ndarray) -> np.ndarray:
    """한 바퀴 도는 소리에 울림을 입힌다. 끝에서 넘친 울림이 앞머리로 돌아온다."""
    k = np.zeros((len(x), 2))
    k[:len(ir)] = ir
    one = x if x.ndim == 2 else np.stack([x, x], 1)
    return np.fft.irfft(np.fft.rfft(one, axis=0) * np.fft.rfft(k, axis=0), len(x), axis=0)


ROOMS: list[np.ndarray] = []


def wet(x: np.ndarray, gain: float, n: int, which: int = 0, mono: bool = True) -> np.ndarray:
    """x 와 방의 답을 더한다. gain 은 답의 크기다."""
    y = conv(x, ROOMS[which % len(ROOMS)], n) * gain
    if mono:
        return at_(x, 0, n) + y.mean(1) * np.sqrt(2)
    return np.stack([at_(x, 0, n)] * 2, 1) + y


def bright():
    """밝은 방의 효과음을 짓는 도구(sfx_day.py). 요원의 발과 옷, 총알이 박히는 벽은 어느 방에서나 한 물건으로 들려야 하므로 같은 함수로 짓는다.
    밝은 방이 답하는 소리는 여기서 끄고, 이 방의 답을 따로 입힌다."""
    import sfx_day as day
    day.DRY[:] = [np.zeros((2, 2))]
    return day


def borrowed() -> str:
    """밝은 방에서 빌려 쓰는 함수들의 글로 지은 여덟 글자. 저쪽이 고쳐지면 이 글자가 달라져서, 이 묶음도 다시 지어야 한다는 것을 check 가 안다."""
    import sfx_day as day
    names = sorted(set(re.findall(r"\b(?:day|bright\(\))\.(\w+)\(", Path(__file__).read_text(encoding="utf-8"))))
    code = "".join(re.sub(r'""".*?"""|#[^\n]*|\s', "", inspect.getsource(getattr(day, n)), flags=re.S) for n in names if callable(getattr(day, n, None)))
    return hashlib.sha1(code.encode("utf-8")).hexdigest()[:8]


# ── 효과음 ──────────────────────────────────────────────────

def shot(i: int) -> np.ndarray:
    """요원의 총. 본편의 총소리에 가슴을 치는 낮은 소리와 방의 답, 먼 벽에서 돌아오는 소리, 바닥에 떨어지는 탄피를 더했다."""
    m = Made(300 + i)
    n = int(1.55 * R)
    dry = load(SFX / "bullet_fire.mp3")[: int(0.30 * R)]
    dry = np.interp(np.arange(0, len(dry), [0.975, 1.0, 1.03][i]), np.arange(len(dry)), dry)
    dry *= np.linspace(1, 0, len(dry)) ** 0.5 / np.abs(dry).max()
    k = len(dry)
    hit = dry + 0.42 * drop(k, 128, 50, 40, 24)
    out = wet(filt(hit, 45), 0.0, n, mono=False)
    push = filt(dry, 130, 6500, 1)
    out += conv(push, ROOMS[i], n) * 0.36
    for sec, g, hi, side in ((0.121, 0.075, 1700, 0.75), (0.214, 0.045, 1100, 0.3)):
        far = filt(push, 120, hi, 1) * g
        out[:, 0] += at_(far, sec + 0.002 * i, n) * (1 - side)
        out[:, 1] += at_(far, sec + 0.002 * i, n) * side
    case, when, gap = np.zeros(n), 0.40 + 0.03 * i, 0.115
    for b in range(6):
        u = m.r.uniform(0.96, 1.05)
        ping = m.ring(int(0.09 * R), [[2930 * u, 0.020, 1.0], [4710 * u, 0.015, 0.7], [6420 * u, 0.010, 0.5], [8350 * u, 0.007, 0.3]])
        case += at_(ping, when, n) * 0.62**b
        when, gap = when + gap, gap * 0.68
    return out + wet(case, 0.5, n, 1, mono=False) * 0.013


def rush(i: int) -> np.ndarray:
    """요원이 경비에게 뛰어든다. 발이 바닥을 박차고 옷자락이 공기를 가르는 소리뿐이다. 대시보다 짧고 작다."""
    m = Made(296 + i)
    n = int(0.40 * R)
    t = np.arange(n) / R
    u = [1.0, 1.06][i]
    out = 0.50 * drop(n, 128 * u, 60, 44, 40) + 0.42 * m.noise(n, 260, 1500) * np.exp(-t * 74)
    out += 0.80 * m.noise(n, 480 * u, 2500) * np.clip(t / 0.055, 0, 1) ** 1.6 * np.exp(-np.maximum(t - 0.075, 0) * 24)
    return wet(out, 0.04, n, i)


def felled(i: int) -> np.ndarray:
    """총의 개머리가 뒷덜미에 떨어진다. 둔하게 퍽 하고, 목에서 숨이 빠지고, 어깨끈의 쇠고리가 작게 달그락거린다."""
    m = Made(700 + i)
    n = int(0.62 * R)
    t = np.arange(n) / R
    u = [1.0, 0.93][i]
    out = 0.95 * drop(n, 215 * u, 72, 46, 25)
    out += 0.60 * m.noise(n, 230, 1250) * np.exp(-t * 92)                                                       # 두꺼운 옷 위로 퍽
    out += 0.34 * m.ring(n, [[408 * u, 0.024, 1.0], [752 * u, 0.017, 0.7], [1310 * u, 0.010, 0.5]])             # 단단한 개머리
    out += 0.17 * m.noise(n, 520, 1900) * np.clip((t - 0.035) / 0.030, 0, 1) * np.exp(-np.maximum(t - 0.075, 0) * 16)      # 빠지는 숨
    for sec, g in ((0.125, 0.085), (0.190, 0.050)):
        out += at_(g * m.ring(int(0.12 * R), [[2630 * u, 0.019, 1.0], [4090 * u, 0.012, 0.7], [5870 * u, 0.007, 0.4]]), sec, n)
    return wet(out, 0.03, n, i)


def guard_shot(i: int) -> np.ndarray:
    """경비의 총에서 총구와 가까운 벽의 소리. 멀어지면 이것이 먼저 작아진다."""
    n = int(0.55 * R)
    dry = load(SFX / f"enemy_patrol_fire{i + 1}.wav")
    dry = dry / np.abs(dry).max()
    out = at_(dry, 0, n) + 0.70 * drop(n, 165, 66, 42, 24)
    near = ROOMS[i][: int(0.09 * R)].copy() * np.clip(1.5 - np.arange(int(0.09 * R)) / R / 0.06, 0, 1)[:, None]
    return out + conv(out, near, n).mean(1) * 0.55


def guard_tail(i: int) -> np.ndarray:
    """경비의 총에 방이 답하는 소리. 멀어도 거의 줄지 않아서, 어디선가 쐈다는 것은 언제나 들린다."""
    dry = load(SFX / f"enemy_patrol_fire{i + 1}.wav")
    push = filt(dry / np.abs(dry).max(), 90, 2600, 1)
    n = int(1.5 * R)
    out = conv(push, ROOMS[i + 1], n)
    for sec, g, side in ((0.150, 0.34, 0.30), (0.285, 0.18, 0.72)):      # 먼 벽 둘이 차례로 되받는다. 어디선가 난 발소리나 쇠 소리에는 이 되울림이 없다
        far = at_(filt(push, 110, 1300, 1), sec + 0.004 * i, n) * g
        out[:, 0] += far * (1 - side)
        out[:, 1] += far * side
    return out


def hit_body(i: int) -> np.ndarray:
    """총알이 몸에 맞는 소리. 밝은 방과 같이 두꺼운 옷과 살이 퍽 하고 받는다. 낮고 짧으며 울리지 않는다. 벽에 맞는 소리와 눈을 감고도 갈린다."""
    n = int(0.80 * R)
    out = bright().hit(i)
    out = out / np.abs(out).max() + 0.60 * drop(len(out), [390, 360, 415][i], 92, 36, 30)
    return wet(filt(np.tanh(out * 1.3), 48), 0.02, n, i)


def hit_vest(i: int) -> np.ndarray:
    """방탄판이 받아 낸 소리. 단단한 판이 짧게 운다. 이 소리가 나면 경비는 아직 서 있다."""
    m = Made(330 + i)
    n = int(0.80 * R)
    t = np.arange(n) / R
    u = [1.0, 1.07, 0.94][i]
    out = 0.60 * drop(n, 170 * u, 88 * u, 50, 38)
    out += 0.50 * m.ring(n, [[612 * u, 0.050, 0.8], [948 * u, 0.044, 1.0], [1457 * u, 0.034, 0.8], [2190 * u, 0.024, 0.6], [3270 * u, 0.016, 0.45], [4840 * u, 0.010, 0.3]])
    out += 0.55 * m.noise(n, 1800, 8000) * np.exp(-t * 480)
    out += 0.35 * m.grains(n, 9, 0.012, 0.004, 1800, 5200, 0.0012)
    return wet(out, 0.13, n, i + 1)


def hit_wall(i: int) -> np.ndarray:
    """총알이 콘크리트에 맞는 소리. 밝은 방의 둔한 툭 소리를 빌린다. 밝은 방에서는 빗나간 총알의 소리를 없앴지만(2026-12-27),
    어두운 방에서는 총알이 어디로 갔는지 보이지 않아 남긴다. 맞힌 소리로 들리지 않게 몸에 맞는 소리보다 작게 둔다.
    셋째만 튕겨 나가며 울게 했던 것은 뺐다. 작은 소리에 높은 울음이 붙으면 무엇에 맞았는지 도리어 헷갈린다."""
    n = int(1.05 * R)
    return wet(at_(bright().wall(i), 0, n), 0.17, n, i)


def hit_box(i: int) -> np.ndarray:
    """총알이 운반 상자에 맞는 소리. 얇은 쇠판이 텅 하고 울고, 헐거운 뚜껑이 두 번 덜그럭거린다. 속까지 울리는 쇠 계단보다 높고 짧다."""
    day = bright()
    m = Made(350 + i)
    n = int(0.95 * R)
    u = [1.0, 0.93][i]
    side = [[352, 0.050, 0.6], [566, 0.066, 1.0], [574, 0.060, 0.6], [905, 0.058, 0.9], [1385, 0.046, 0.8], [2020, 0.032, 0.6], [2910, 0.020, 0.4]]
    lid = day.strike(m, int(0.12 * R), day.scale([[1180, 0.016, 1.0], [1760, 0.013, 0.8], [2650, 0.010, 0.6]], u), 0.4)
    out = day.strike(m, n, day.scale(side, u), 0.7) + at_(0.42 * lid, 0.052, n) + at_(0.28 * lid, 0.098 + 0.006 * i, n)
    return wet(out, 0.12, n, i)


def step(i: int) -> np.ndarray:
    """요원의 발소리. 밝은 방에서 뛰던 그 고무 밑창이다. 뛰는 만큼 크게 튼다."""
    return wet(bright().step(i), 0.10, int(0.46 * R), i)


def guard_step(i: int, far: bool) -> np.ndarray:
    """경비의 발소리. 굽에 쇠를 댄 무거운 군화다. 굽이 딱 닿으며 쿵 하고, 0.09초 뒤에 앞이 한 번 더 딛는다. 요원의 고무 밑창에는 이 딱 하는 굽이 없다.
    멀리서는 높은 소리가 먼저 사라지고 울림이 남는다."""
    day = bright()
    m = Made(370 + i)
    n = int((1.00 if far else 0.66) * R)
    t = np.arange(n) / R
    u = m.r.uniform(0.95, 1.05)
    iron = [[905 * u, 0.017, 1.0], [1340 * u, 0.014, 0.9], [2010 * u, 0.010, 0.6], [2960 * u, 0.007, 0.35]]
    heel = day.mass(m, n, 71, 74, 480, 16, 0.040, 3.0, 0.22, 0.75, u) + 0.46 * day.strike(m, n, iron, 0.7)
    toe = day.mass(m, n, 72, 130, 760, 14, 0.020, 3.4, 0.25, 0.7, u) + 0.24 * day.strike(m, n, day.scale(iron, 1.22), 0.7)
    out = heel + at_(toe * m.r.uniform(0.62, 0.74), 0.092 + m.r.uniform(-0.006, 0.006), n)
    out += at_(0.045 * m.noise(n, 700, 2600) * day.hump(t, 0.018, 0.022), 0.050, n)                            # 밑창이 바닥을 쓴다
    if far:
        out = filt(out, 170, 1050, 1)                      # 150Hz 아래만 남기면 노트북과 폰에서는 멀리 있는 경비가 없는 것과 같다
        return out + conv(out, ROOMS[i % len(ROOMS)], n).mean(1) * 0.42
    out = np.tanh(out / np.abs(out).max() * 2.2)           # 뾰족한 앞머리를 눌러, 여럿이 한꺼번에 달려도 넘치지 않게 한다
    return wet(out, 0.13, n, i)


def tread(i: int, far: bool = False) -> np.ndarray:
    """쇠 계단을 밟는 소리. 같은 군화라서 바닥과 같은 박자로 두 번 딛고, 디딤판마다 조금씩 다른 높이로 울고, 볼트가 짧게 떤다."""
    day = bright()
    m = Made(380 + i)
    n = int((1.25 if far else 0.95) * R)
    t = np.arange(n) / R
    u = [1.0, 0.93, 1.07, 0.97, 1.12][i % 5]
    k = 0.72 if far else 0.85
    plate = [[151 * u, 0.110 * k, 0.7], [243 * u, 0.120 * k, 0.9], [397 * u, 0.110 * k, 1.0], [628 * u, 0.090 * k, 0.9], [931 * u, 0.070 * k, 0.75],
             [1405 * u, 0.050 * k, 0.55], [2030 * u, 0.036 * k, 0.36], [2870 * u, 0.024 * k, 0.22], [4010 * u, 0.015 * k, 0.12]]
    out = 0.62 * day.strike(m, n, plate, 0.9) + 0.34 * drop(n, 140, 82, 50, 48)
    out += at_(0.50 * day.strike(m, n, day.scale(plate, 1.06), 1.2), 0.094 + m.r.uniform(-0.005, 0.005), n)
    out += 0.10 * m.noise(n, 1100, 3800) * np.exp(-t * 20) * (0.5 + 0.5 * np.sign(np.sin(TAU * 44 * u * t))) * np.minimum(t / 0.004, 1)
    if far:
        out = filt(out, 300, 2000, 1)
        return out + conv(out, ROOMS[i % len(ROOMS)], n).mean(1) * 0.26
    return wet(out, 0.15, n, i)


def land(i: int) -> np.ndarray:
    """요원이 내려앉는 소리. 밝은 방의 것과 같다. 두 발이 무릎을 굽히며 툭툭 닿고 멜빵이 달그락거린다."""
    return wet(bright().land(i), 0.12, int(0.85 * R), i)


def jump(i: int) -> np.ndarray:
    """요원이 뛰는 소리. 밝은 방의 것에 옷자락을 더 길게 얹었다. 총소리가 덮지 않는 조용한 방이라 옷이 끝까지 들리고,
    그래야 입을 막고 쏜 총(hush)의 짧고 낮은 퍽 소리와 갈린다."""
    day = bright()
    out = day.jump(i)
    n = int(0.55 * R)
    t = day.clock(n)
    cloth = day.swoop(Made(1290 + i), n, 700 * 2 ** (1.51 * np.clip(t / 0.16, 0, 1)), 0.3) * day.hump(day.later(t, 0.016), 0.05, 0.088)
    return wet(at_(out, 0, n) + 0.7 * np.abs(out).max() / np.abs(cloth).max() * cloth, 0.09, n, i)


def dash(i: int) -> np.ndarray:
    """요원의 대시. 밝은 방의 것과 같다. 바람이 차올랐다가 뒤로 빠진다."""
    return wet(bright().dash(i).mean(1), 0.10, int(0.75 * R), i)


def body(i: int) -> np.ndarray:
    """쓰러진 몸이 바닥에 닿는 소리. 무릎이 먼저 꺾이고, 몸통이 철퍼덕 뒤따르고, 놓친 총과 장비가 바닥에서 달그락거린다. 세 박자라 한 번에 끝나는 다른 소리와 갈린다."""
    day = bright()
    m = Made(402 + i)
    n = int(1.35 * R)
    t = np.arange(n) / R
    u = [1.0, 0.95, 1.05][i]
    out = 0.50 * day.mass(m, n, 73, 120, 620, 12, 0.026, 5.0, 0.3, 0.6, u)
    out += at_(day.mass(m, n, 74, 62, 460, 16, 0.060, 7.5, 0.35, 0.6, u) + 0.45 * drop(n, 105 * u, 47, 34, 17), 0.150 + 0.008 * i, n)
    out += at_(0.10 * m.noise(n, 380, 1500) * day.hump(t, 0.045, 0.080), 0.140, n)                             # 옷이 바닥을 쓴다
    gun = [[620, 0.050, 0.8], [905, 0.044, 1.0], [1490, 0.030, 0.7], [2380, 0.018, 0.5]]
    for sec, g in ((0.300, 0.26), (0.375, 0.17), (0.425, 0.10)):
        out += at_(g * day.strike(m, int(0.22 * R), day.scale(gun, u * m.r.uniform(0.97, 1.03)), 0.6), sec + 0.006 * i, n)
    return wet(filt(out, 38), 0.16, n, i)


def lamp(_: int) -> np.ndarray:
    """등이 깨지는 소리. 본편의 유리 소리에, 전기가 튀고 우웅거리던 소리가 꺼지는 것과 방의 답을 더했다."""
    m = Made(410)
    n = int(1.8 * R)
    t = np.arange(n) / R
    dry = load(SFX / "lamp_break.wav")
    dry = at_(dry / np.abs(dry).max(), 0, n)
    arc = m.noise(n, 1300, 7200) * np.exp(-t * 19) * (np.sin(TAU * 120 * t + 2.2 * np.sin(TAU * 7 * t)) > 0.35) * np.clip(t / 0.02, 0, 1)
    hz = 60 * (1 + np.exp(-t * 5.0))
    dying = sum(np.sin(TAU * np.cumsum(hz * h) / R) / h for h in (1, 2, 3, 5)) * np.exp(-t * 6.5) * np.minimum(t / 0.004, 1)
    return wet(dry + 0.17 * arc + 0.16 * dying, 0.24, n, 2, mono=False)


def hurt(i: int) -> np.ndarray:
    """요원이 맞았다. 제 몸에 박히는 소리라 경비가 맞는 소리보다 낮고 가깝다. 귀에 꽂은 기계가 밝은 방에서처럼 거칠게 두 번 울고, 높은 소리가 가늘게 남는다."""
    day = bright()
    m = Made(414 + i)
    n = int(1.5 * R)
    t = np.arange(n) / R
    out = 1.0 * drop(n, 165, 44, 42, 13) + 0.70 * day.mass(m, n, 75, 110, 720, 16, 0.034, 4.5, 0.25, 0.6)
    warn = day.hurt(i)
    warn = filt(warn if warn.ndim == 1 else warn.mean(1), 420, 5000, 2)
    out += at_(0.42 * warn / np.abs(warn).max(), 0.012, n)
    out += 0.040 * np.sin(TAU * (3150 + 60 * i) * t) * np.clip(t / 0.10, 0, 1) * np.exp(-np.maximum(t - 0.1, 0) * 3.4)
    return wet(np.tanh(out * 1.3), 0.08, n, i, mono=False)


def down(_: int) -> np.ndarray:
    """요원이 쓰러졌다. 맞는 소리 뒤로 낮은 소리가 길게 가라앉고, 다시 설 때에는 조용해져 있다."""
    m = Made(417)
    n = int(1.7 * R)
    t = np.arange(n) / R
    out = 1.0 * drop(n, 150, 34, 9, 3.6) + 0.60 * m.noise(n, 140, 760) * np.exp(-t * 38) + 0.32 * m.noise(n, 1000, 4600) * np.exp(-t * 240)
    out += 0.35 * drop(n, 300, 68, 9, 5.0) + at_(0.20 * m.noise(n, 300, 1900) * np.minimum(t / 0.05, 1) * np.exp(-t * 9), 0.08, n)
    return wet(np.tanh(out * 1.4), 0.26, n, 1, mono=False)


def whiz(i: int) -> np.ndarray:
    """경비의 총알이 곁을 스치는 소리. 가는 휘파람이 0.1초 만에 두 옥타브를 떨어지며 지나간다. 요원의 대시처럼 넓은 바람이 아니다."""
    day = bright()
    m = Made(425 + i)
    n = int(0.42 * R)
    t = np.arange(n) / R
    path = 1500 + 4300 / (1 + np.exp((t - 0.045 - 0.006 * i) / 0.014))
    out = day.reed(m, n, path, 0.07) * day.hump(t, 0.034, 0.034) + 0.30 * day.reed(m, n, path * 0.5, 0.12) * day.hump(t, 0.046, 0.040)
    return wet(out, 0.10, n, i)


def notice(_: int) -> np.ndarray:
    """경비가 알아챈 순간. 굵은 줄을 한 번 치고 손으로 막은 듯한 낮은 소리다. 반음을 겹쳐서 편하지 않다."""
    m = Made(420)
    n = int(1.5 * R)
    t = np.arange(n) / R
    out = np.zeros(n)
    for f0, g in ((65.41, 1.0), (130.81, 0.85), (138.59, 0.75), (196.0, 0.40), (277.18, 0.32)):
        for h in range(1, 9):
            hz = f0 * h * np.sqrt(1 + 0.0004 * h * h)
            out += g / h**1.15 * np.sin(TAU * hz * t + m.r.uniform(0, TAU)) * np.exp(-t * (2.6 + 1.5 * h)) * np.minimum(t / (0.003 + 0.002 * h), 1)
    out = out / np.abs(out).max() + 0.40 * drop(n, 120, 49, 45, 20) + 0.10 * m.noise(n, 500, 2600) * np.exp(-t * 60)
    return wet(np.tanh(out * 1.4), 0.30, n, 0, mono=False)


def tear(_: int) -> np.ndarray:
    """VEIL 이 그리지 않은 윤곽이 찢기는 소리. 신호가 토막토막 끊기며 낮아진다. 방이 아니라 귀에 꽂은 기계에서 나는 소리라 울리지 않는다."""
    m = Made(442)
    n = int(0.95 * R)
    t = np.arange(n) / R
    k = np.arange(n) // int(R / 38)                          # 1초에 서른여덟 번 값이 바뀐다
    pick = m.r.uniform(0, 1, k.max() + 1)
    pitch = 1700 * 0.90**k * (0.72 + 0.62 * pick[k])
    tone = np.tanh(2.2 * np.sin(TAU * np.cumsum(pitch) / R))
    rough = m.r.uniform(-1, 1, n // 7 + 1)[np.arange(n) // 7] * (0.4 + 0.6 * np.roll(pick, 3)[k])
    out = filt((0.42 * tone + 0.62 * rough) * (pick[k] > 0.22), 240, 5200, 1)
    out *= np.minimum(t / 0.003, 1) * np.exp(-t * 4.6)
    return out + 0.55 * drop(n, 210, 58, 10, 7)


def gate(_: int) -> np.ndarray:
    """문의 빗장이 풀리는 소리. 본편의 소리를 이 방에 놓았다."""
    dry = load(SFX / "gate_unlock.mp3")
    dry = np.interp(np.arange(0, len(dry), 0.95), np.arange(len(dry)), dry)
    return wet(dry / np.abs(dry).max(), 0.28, len(dry) + int(0.8 * R), 2, mono=False)


def drip(i: int) -> np.ndarray:
    """멀리서 고인 물에 떨어지는 물방울. 높이가 살짝 올라가며 끝난다."""
    m = Made(430 + i)
    n = int(1.35 * R)
    out = np.zeros(n)
    for sec, g in ([(0.0, 1.0)], [(0.0, 0.8), (0.19, 0.4)], [(0.0, 1.0)], [(0.0, 0.7), (0.31, 0.55)])[i]:
        hz, k = m.r.uniform(820, 1750), int(0.16 * R)
        u = np.arange(k) / R
        plink = np.sin(TAU * (hz * u + hz * 2.6 * u**2)) * np.exp(-u * m.r.uniform(48, 80)) * np.minimum(u / 0.0012, 1)
        plink += 0.12 * m.noise(k, 1800, 5200) * np.exp(-u * 520)
        out += at_(plink * g, sec, n)
    return wet(filt(out, 300, 5200, 1) * 0.45, 0.80, n, i, mono=False)


def groan(i: int) -> np.ndarray:
    """식은 쇠가 줄어들며 우는 소리. 붙었다 미끄러지기를 되풀이하는 박자가 느려졌다 빨라진다."""
    m = Made(440 + i)
    n = int([3.6, 2.9, 4.2][i] * R)
    t = np.arange(n) / R
    wander = filt(m.r.standard_normal(n), 0.3, 2.2)
    wander /= np.abs(wander).max()
    rate = [54, 71, 43][i] * (1 + 0.16 * wander + 0.10 * np.sin(np.pi * t / t[-1]))
    phase = np.cumsum(rate) / R
    slip = np.diff(np.floor(phase), prepend=0.0) * m.r.uniform(0.5, 1.0, n)
    rub = slip * 9 + 0.02 * m.noise(n, 200, 1500) * (phase % 1)
    out = np.zeros(n)
    f = np.fft.rfftfreq(n, 1 / R)
    spec = np.fft.rfft(rub)
    for hz, q, g in ((168, 26, 1.0), (283, 34, 0.9), (437, 30, 0.75), (664, 26, 0.45), (957, 22, 0.25), (1310, 18, 0.12)):
        hz *= [1.0, 1.17, 0.86][i]
        out += np.fft.irfft(spec * g / (1 + 1j * q * (f / hz - hz / np.maximum(f, 1e-3))), n)
    out *= np.clip(t / 0.7, 0, 1) ** 1.6 * np.clip((t[-1] - t) / 1.3, 0, 1) ** 1.4 * (0.65 + 0.35 * np.abs(wander))
    out /= np.abs(out).max()
    return wet(filt(out, 90, 1500, 1) * 0.22, 0.85, n, i, mono=False)


def knock(i: int) -> np.ndarray:
    """건물 어딘가에서 관이 한 번 울리는 소리. 발소리로 들리지 않게 길게 운다."""
    m = Made(450 + i)
    n = int(2.4 * R)
    u = [1.0, 0.82][i]
    pipe = m.ring(n, [[97 * u, 0.42, 1.0], [156 * u, 0.36, 0.8], [251 * u, 0.28, 0.6], [408 * u, 0.18, 0.4], [663 * u, 0.10, 0.2]]) * np.minimum(np.arange(n) / R / 0.006, 1)
    return wet(filt(pipe, 60, 900, 1) * 0.30, 0.80, n, i, mono=False)


CALL = 1.15                         # 경비가 무전을 치는 시간. NightRules.CALL 이 조금 바뀌면 게임이 rise 의 빠르기를 맞추고, 많이 바뀌면 check 가 알려 준다
BEAT = BAR2 / 8 / R                 # 곡의 한 박(초)


def radio(i: int) -> np.ndarray:
    """경비가 무전을 치는 목소리. 낱말은 없다. 모음의 울림을 이어 붙여 말의 빠르기로 끊고, 무전기의 좁은 띠로 걸렀다."""
    m = Made(470 + 3 * i)
    n = int(1.30 * R)
    t = np.arange(n) / R
    mouth = np.array([[730, 1190, 2500], [560, 900, 2450], [320, 2050, 2850], [340, 860, 2300], [500, 1750, 2500], [620, 1050, 2600]], float)
    shape = np.zeros((n, 3)) + mouth[0]
    open_ = np.zeros(n)
    breath = np.zeros(n)
    lift = np.zeros(n)
    at, last = 0.075, -1
    while at < CALL - 0.17:
        long = m.r.uniform(0.080, 0.150)
        pick = int(m.r.integers(len(mouth)))
        pick = (pick + 1) % len(mouth) if pick == last else pick
        last = pick
        a, b = int(at * R), int((at + long) * R)
        shape[a:] = mouth[pick]
        u = np.linspace(0, 1, b - a)
        open_[a:b] = np.minimum(u / 0.16, 1) * np.minimum((1 - u) / 0.30, 1) * m.r.uniform(0.6, 1.0)
        lift[a:b] = m.r.uniform(-0.06, 0.12)
        if m.r.uniform() < 0.6:                            # 자음
            k = int(0.030 * R)
            breath[a - k // 2:a - k // 2 + k] = np.hanning(k) * m.r.uniform(0.4, 1.0)
        at += long + (m.r.uniform(0.06, 0.10) if m.r.uniform() < 0.24 else 0.014)
    k = int(0.034 * R)                                     # 입의 모양은 미끄러지듯 바뀐다
    soft = lambda v: np.convolve(np.pad(v, (k, k), "edge"), np.hanning(k) / np.hanning(k).sum(), "same")[k:-k]
    shape = np.stack([soft(shape[:, c]) for c in range(3)], 1)
    pitch = (112 + 21 * i) * (1.06 - 0.16 * t / CALL) * (1 + soft(lift)) * (1 + 0.012 * m.noise(n, 2, 14))
    phase = TAU * np.cumsum(pitch) / R
    out = np.zeros(n)
    for h in range(2, 27):
        f = h * pitch
        out += np.sin(phase * h) * sum(g / (1 + ((f - shape[:, c]) / w) ** 2) for c, (g, w) in enumerate(((1.0, 85), (0.75, 110), (0.42, 160))))
    out = out / np.abs(out).max() * soft(open_) + 0.42 * m.noise(n, 1900, 3600) * breath * 0.4
    on = (t < CALL - 0.045) * 1.0
    hiss = m.noise(n, 700, 3400) * (0.040 * on + 0.30 * np.exp(-t * 60) + 0.34 * np.exp(-np.maximum(t - CALL + 0.13, 0) * 34) * (t > CALL - 0.13))
    out = filt(np.tanh(3.4 * filt(out, 430, 2700, 4)) * 0.8 + hiss, 420, 3100, 4)
    return wet(out, 0.26, n, i)


def rise(_: int) -> np.ndarray:
    """무전이 이어지는 동안 차오르는 소리. 가장 커진 순간에 방의 불이 켜진다. 무전을 먼저 끊으면 이 소리도 그 자리에서 끊긴다."""
    m = Made(476)
    n = int(CALL * R)
    t = np.arange(n) / R
    u = t / CALL
    out = np.zeros(n)
    for a in range(11):                                    # 바람의 띠가 낮은 데서 높은 데로 옮겨 간다
        mid = 240 * 1.36**a
        out += 0.75 * m.noise(n, mid * 0.80, mid * 1.24) * np.exp(-0.5 * ((u - (a + 1.0) / 11.0) / 0.13) ** 2)
    phase = TAU * np.cumsum(130.81 * 2 ** (u**1.7)) / R    # 도에서 한 옥타브 위의 도까지. 곡의 첫 음으로 이어진다
    tone = sum(g * np.sin(phase * h) + 0.5 * g * np.sin(phase * h * 1.0595 + 1) for h, g in ((1, 1.0), (2, 0.8), (3, 0.5), (4, 0.3), (6, 0.16)))
    out += 0.75 * tone * (0.62 + 0.38 * np.sin(TAU * np.cumsum(4.5 + 15 * u**2) / R))
    return out * db(1) ** (-25 * (1 - u) ** 1.15) * np.minimum(t / 0.05, 1)


def lights(_: int) -> np.ndarray:
    """들켜서 방에 불이 들어온다. 차단기가 올라가고, 형광등이 몇 번 튀며 켜지고, 경적이 두 번 운다.
    경적은 이 순간에 처음부터 흐르기 시작하는 곡의 둘째 박과 넷째 박에 놓여 곡의 일부로 들린다."""
    m = Made(480)
    n = int(2.9 * R)
    dry = load(SFX / "light_clunk.wav")
    t = np.arange(n) / R
    out = 0.8 * at_(dry / np.abs(dry).max(), 0, n) + 0.32 * drop(n, 128, 44, 34, 11)
    out += 0.62 * m.ring(n, [[287, 0.17, 0.9], [451, 0.14, 0.8], [733, 0.11, 0.8], [1190, 0.075, 0.6], [1880, 0.045, 0.4]]) + 0.34 * m.noise(n, 500, 5200) * np.exp(-t * 75)
    for sec, g in ((0.055, 0.8), (0.140, 0.45), (0.225, 1.0), (0.290, 0.40)):
        k = int(0.11 * R)
        u = np.arange(k) / R
        ping = m.ring(k, [[2140, 0.020, 0.5], [3390, 0.013, 0.4], [5150, 0.007, 0.25]])
        arc = m.noise(k, 1500, 7500) * (np.sin(TAU * 120 * u) > 0.1) * np.exp(-u * 38)
        out += at_(g * (0.30 * ping + 0.11 * arc), sec, n)
    k = int(BEAT * R)
    u = np.arange(k) / R
    horn = sum(np.sin(TAU * hz * h * u + h) / h for hz in (261.63, 277.18, 196.0) for h in range(1, int(2700 / hz)))
    horn = filt(np.tanh(1.3 * horn), 330, 2300, 2) * np.minimum(u / 0.014, 1) * np.minimum((BEAT - u) / 0.05, 1)
    out += at_(0.30 * horn, BEAT, n) + at_(0.15 * horn, BEAT * 3, n)
    return wet(out, 0.34, n, 1, mono=False)


def dark(_: int) -> np.ndarray:
    """VEIL 이 방의 불을 다시 껐다. 차단기가 철컥 내려가고, 방을 채우던 전기 소리가 웅 하고 두 옥타브를 가라앉으며 꺼진다. 불이 켜질 때와 거꾸로다."""
    dry = load(SFX / "power_cut.wav")
    n = int(1.7 * R)
    t = np.arange(n) / R
    hz = 60 + 180 * np.exp(-t / 0.30)
    hum_ = sum(np.sin(TAU * np.cumsum(hz * h) / R + 0.8 * h) / h**0.8 for h in (1, 2, 3, 4, 5, 7)) * np.exp(-t / 0.36) * np.minimum(t / 0.012, 1)
    out = 0.9 * at_(dry[: int(0.16 * R)] / np.abs(dry).max() * np.linspace(1, 0, int(0.16 * R))[: len(dry)], 0, n) + 0.62 * filt(hum_, 60, 2600, 1)
    return wet(out, 0.12, n, 2, mono=False)


def unlink(_: int) -> np.ndarray:
    """VEIL 과의 연결이 끊긴다. 귀에 꽂은 기계가 지직거리며 낮아지다가 툭 멎는다."""
    m = Made(490)
    n = int(0.70 * R)
    t = np.arange(n) / R
    k = np.arange(n) // int(R / 44)
    pick = m.r.uniform(0, 1, k.max() + 1)
    rough = m.r.uniform(-1, 1, n // 6 + 1)[np.arange(n) // 6] * (pick[k] > 0.30 + 0.4 * t)
    tone = np.sin(TAU * np.cumsum(784 * 0.5 ** (t / 0.24)) / R) * (pick[k] > 0.25)
    out = (filt(0.8 * rough, 500, 4300, 1) + 0.42 * tone * np.exp(-t * 3.0)) * np.minimum(t / 0.004, 1) * np.clip((0.47 - t) / 0.002, 0, 1)
    return out + at_(0.8 * drop(n, 240, 70, 60, 30) + 0.3 * m.noise(n, 900, 3800) * np.exp(-t * 330), 0.47, n)


def link(_: int) -> np.ndarray:
    """VEIL 이 돌아왔다. 지직거림이 걷히고 맑은 음 둘이 올라간다."""
    m = Made(491)
    n = int(0.95 * R)
    t = np.arange(n) / R
    rough = m.r.uniform(-1, 1, n // 6 + 1)[np.arange(n) // 6]
    out = 0.55 * filt(rough, 700, 4300, 1) * np.exp(-t * 15) * np.minimum(t / 0.004, 1)
    for hz, sec in ((523.25, 0.10), (783.99, 0.21)):
        u = np.maximum(t - sec, 0)
        out += 0.55 * (np.sin(TAU * hz * u) + 0.28 * np.sin(TAU * hz * 2 * u) * np.exp(-u * 9) + 0.10 * np.sin(TAU * hz * 3 * u) * np.exp(-u * 16)) * np.minimum(u / 0.006, 1) * np.exp(-u * 5.5)
    return out


BUZZ_RATE = 11025
BUZZ_DB = -18.0
JAM_DB = -19.0


def jamming() -> np.ndarray:
    """방해 장치가 내는 소리. 지직거리는 띠와 가는 삑 소리가 1초에 여섯 번 끊겼다 이어진다. 1초마다 되풀이된다."""
    m = Made(465)
    n = BUZZ_RATE
    t = np.arange(n) / n
    f = np.fft.rfftfreq(n, 1 / n)
    grit = np.fft.irfft(np.where((f > 600) & (f < 3900), (600 / np.maximum(f, 1)) ** 0.35, 0.0) * np.exp(1j * m.r.uniform(0, TAU, len(f))), n)
    beat = np.clip(4.0 * (np.sin(TAU * 6 * t) + 0.25), 0, 1)
    other = np.clip(4.0 * (np.sin(TAU * 6 * t + np.pi) - 0.35), 0, 1) * (np.floor(t * 6) % 3 != 1)
    out = 0.50 * grit / np.sqrt((grit**2).mean()) * beat
    out += other * (0.55 * np.sin(TAU * 1180 * t + 2.0 * np.sin(TAU * 30 * t)) + 0.25 * np.sin(TAU * 1770 * t))
    out += sum(g * np.sin(TAU * hz * t + m.r.uniform(0, TAU)) for hz, g in ((100, 0.35), (200, 0.30), (300, 0.20), (500, 0.10)))
    return np.tanh(out * 0.8) / np.tanh(1.6) * 0.8


# 끝까지 커지거나 말하듯 이어지는 소리. 뒤를 천천히 줄이지 않는다
WHOLE = ("radio", "rise")


def buzz() -> np.ndarray:
    """켜진 등이 가까이에서 우는 소리. 1초마다 되풀이된다."""
    m = Made(460)
    n = BUZZ_RATE
    t = np.arange(n) / n
    out = sum(g * np.sin(TAU * hz * t + m.r.uniform(0, TAU)) for hz, g in ((120, 1.0), (240, 0.7), (360, 0.5), (480, 0.22), (600, 0.30), (840, 0.12), (1080, 0.14), (1560, 0.06), (2160, 0.05)))
    out *= 1 + 0.10 * np.sin(TAU * 3 * t) + 0.06 * np.sin(TAU * 7 * t + 1)
    f = np.fft.rfftfreq(n, 1 / n)
    fizz = np.fft.irfft(np.where((f > 900) & (f < 4200), 1.0, 0.0) * np.exp(1j * m.r.uniform(0, TAU, len(f))), n)
    out += 0.16 * fizz / np.sqrt((fizz**2).mean()) * (1 + 0.8 * np.sin(TAU * 120 * t))
    return out / np.abs(out).max() * 0.9


# 이름 -> [짓는 함수, 가짓수, 게임에서 들리는 크기(phon), 줄 수, 초당 kbit]
# 크기는 요원의 곁에서 났을 때의 것이고 heard 로 잰다. 10 이 늘면 두 배로 크게 들린다. 본편보다 바탕이 조용해서
# 요원의 총과 경비의 총과 몸에 맞는 소리를 본편의 것보다 키웠다. 소리끼리 지켜야 할 차례는 sfx_level.py 의 ORDER 에 있다.
CUES: dict = {
    "shot": [shot, 3, 86.8, 2, 96],
    "rush": [rush, 2, 71.5, 1, 64],
    "felled": [felled, 2, 79.0, 1, 72],
    "gshot": [guard_shot, 3, 85.3, 1, 80],
    "gtail": [guard_tail, 3, 74.7, 2, 80],
    "body": [hit_body, 3, 81.2, 1, 64],
    "vest": [hit_vest, 3, 80.1, 1, 64],
    "wall": [hit_wall, 3, 75.2, 1, 80],
    "box": [hit_box, 2, 75.8, 1, 64],
    "step": [step, 5, 70.3, 1, 56],
    "gstep": [lambda i: guard_step(i, False), 4, 74.4, 1, 56],
    "gfar": [lambda i: guard_step(i, True), 4, 69.8, 1, 40],
    "tread": [tread, 5, 72.7, 1, 64],
    "tfar": [lambda i: tread(i, True), 3, 68.2, 1, 40],
    "land": [land, 2, 74.2, 1, 56],
    "jump": [jump, 2, 71.3, 1, 56],
    "dash": [dash, 2, 79.2, 1, 64],
    "fall": [body, 3, 78.2, 1, 64],
    "lamp": [lamp, 1, 85.5, 2, 96],
    "hurt": [hurt, 2, 81.3, 2, 80],
    "down": [down, 1, 80.8, 2, 80],
    "whiz": [whiz, 2, 80.3, 1, 80],
    "notice": [notice, 1, 72.9, 2, 96],
    "tear": [tear, 1, 76.6, 1, 80],
    "gate": [gate, 1, 77.6, 2, 80],
    "radio": [radio, 2, 80.8, 1, 64],
    "rise": [rise, 1, 83.9, 1, 80],
    "lights": [lights, 1, 85.3, 2, 96],
    "dark": [dark, 1, 79.8, 2, 80],
    "unlink": [unlink, 1, 80.9, 1, 80],
    "link": [link, 1, 70.5, 1, 64],
    "drip": [drip, 4, 53.2, 2, 64],
    "groan": [groan, 3, 61.4, 2, 56],
    "knock": [knock, 2, 49.2, 2, 56],
}


# ── 계속 도는 소리 ───────────────────────────────────────────

def hum(m: Made, n: int, shape, seed_side: bool = True) -> np.ndarray:
    """끝과 처음이 이어지는 잡음. 주파수마다 위상만 제멋대로인 물결을 더하면 n 표본마다 되풀이된다."""
    f = np.fft.rfftfreq(n, 1 / R)
    amp = shape(np.maximum(f, 1e-3))
    amp[0] = 0
    out = []
    for _ in range(2 if seed_side else 1):
        out.append(np.fft.irfft(amp * np.exp(1j * m.r.uniform(0, TAU, len(f))) * np.sqrt(-np.log(m.r.uniform(1e-9, 1, len(f)))), n))
    x = np.stack(out if seed_side else out * 2, 1)
    return x / np.sqrt((x**2).mean())


def slow(m: Made, n: int, cycles: list, depth: float) -> np.ndarray:
    """한 바퀴에 몇 번 오르내리는지로 정한 느린 물결. dB 로 depth 만큼 오르내리고 크기의 배수로 돌려준다."""
    t = np.arange(n) / n
    w = sum(np.sin(TAU * (c * t + m.r.uniform())) / (1 + 0.2 * k) for k, c in enumerate(cycles))
    return db(1) ** (w / np.abs(w).max() * depth)


def bell(f: np.ndarray, hz: float, wide: float) -> np.ndarray:
    return np.exp(-0.5 * (np.log2(f / hz) / wide) ** 2)


def make_air() -> np.ndarray:
    """불 꺼진 설비실의 공기. 바람이 지나는 관, 건물의 낮은 울림, 전기가 우는 소리로만 짓는다.
    물방울과 쇠가 우는 소리는 되풀이되면 티가 나므로 여기 넣지 않고 게임이 드물게 따로 튼다."""
    m = Made(510)
    n = AIR_N
    t = np.arange(n) / R
    low = hum(m, n, lambda f: 1 / f**0.9 * (f > 26) * (f < 150) / (1 + (f / 85) ** 4), False)
    duct = hum(m, n, lambda f: bell(f, 330, 0.95) / np.sqrt(f) + 0.30 * bell(f, 1150, 0.8) / np.sqrt(f))
    out = 0.90 * low * slow(m, n, [2, 5], 2.0)[:, None]
    out += 0.62 * duct * np.stack([slow(m, n, [3, 7, 11], 3.0), slow(m, n, [2, 5, 13], 3.0)], 1)
    for k, (hz, wide, g) in enumerate(((208, 0.055, 0.17), (238, 0.050, 0.20), (269, 0.055, 0.16), (397, 0.050, 0.13), (531, 0.050, 0.08))):
        moan = hum(m, n, lambda f, hz=hz, wide=wide: bell(f, hz, wide))
        out += g * moan * slow(m, n, [1 + k % 3, 4 + k], 8.0)[:, None]      # 관의 바람은 높이가 옮겨 다닌다
    out += 0.065 * hum(m, n, lambda f: bell(f, 3600, 0.75) / f**0.5) * slow(m, n, [3, 5], 2.5)[:, None]
    wire = sum(g * np.sin(TAU * hz * t + m.r.uniform(0, TAU)) for hz, g in ((120, 0.16), (180, 0.05), (240, 0.075), (360, 0.040), (480, 0.018), (600, 0.020)))
    out += (wire * slow(m, n, [2, 3], 1.5))[:, None] * np.array([1.0, 0.8])
    return out


def make_low() -> np.ndarray:
    """경비가 수상히 여길 때 깔리는 낮은 울림. 막의 곡과 같은 C 음이고, 반음 위의 음이 드나들며 불편하게 만든다.
    작은 스피커에서도 있는 줄 알게 200Hz 위의 배음을 남겼다."""
    m = Made(520)
    n = LOW_N
    t = np.arange(n) / R
    lock = lambda hz: round(hz * n / R) * R / n            # 한 바퀴에 딱 맞는 높이로 옮긴다
    out = np.zeros((n, 2))
    for hz, g, depth in ((65.41, 1.0, 1.5), (65.74, 0.55, 2.0), (98.0, 0.42, 4.0), (130.81, 0.60, 3.0), (131.4, 0.34, 3.0), (138.59, 0.30, 9.0),
                         (196.0, 0.26, 5.0), (261.6, 0.20, 5.0), (277.2, 0.13, 9.0), (392.0, 0.10, 6.0), (523.3, 0.045, 6.0)):
        for c in (0, 1):
            out[:, c] += g * np.sin(TAU * lock(hz) * t + m.r.uniform(0, TAU)) * slow(m, n, [1, 2, 3], depth)
    out = np.tanh(out * 0.55) / 0.55
    bow = hum(m, n, lambda f: bell(f, 262, 0.10) + 0.7 * bell(f, 392, 0.08) + 0.5 * bell(f, 555, 0.10) + 0.25 * bell(f, 1100, 0.5))
    out += 0.26 * bow * slow(m, n, [2, 3, 5], 6.0)[:, None]
    return out + conv_loop(out, ROOMS[1]) * 0.35


def make_pulse() -> np.ndarray:
    """찾으러 올 때의 맥박. 한 마디에 두 번, 쿵 하고 뒤이어 작게 한 번 더 친다. 사이마다 마른 쇳소리가 시계처럼 간다."""
    m = Made(530)
    n = BAR2
    beat = n / 8
    out = np.zeros(n)

    def put(x: np.ndarray, sample: float, g: float) -> None:
        idx = (np.arange(len(x)) + int(round(sample))) % n
        np.add.at(out, idx, x * g)

    k = int(0.5 * R)
    t = np.arange(k) / R
    for b in range(4):
        thud = np.tanh(1.9 * drop(k, 132, 50, 46, 11.5)) + 0.20 * m.noise(k, 240, 900) * np.exp(-t * 95) + 0.05 * m.noise(k, 1500, 4200) * np.exp(-t * 260)
        soft = np.tanh(1.5 * drop(k, 104, 46, 46, 15)) + 0.13 * m.noise(k, 200, 700) * np.exp(-t * 95)
        put(filt(thud, 34), b * 2 * beat, 1.0)
        put(filt(soft, 34), (b * 2 + 0.5) * beat, 0.52)
    for q in range(16):                                   # 여덟째 음표마다. 쿵 소리가 나는 자리에서는 쉰다
        if q % 4 in (0, 1):
            continue
        tick = m.ring(int(0.06 * R), [[2180, 0.007, 1.0], [3260, 0.005, 0.7], [5350, 0.003, 0.4]])
        put(tick, (q * 0.5) * beat, 0.10 if q % 4 == 2 else 0.055)
    both = np.stack([out, out], 1)
    return both + conv_loop(out, ROOMS[2]) * 0.16


def make_song() -> np.ndarray:
    """막의 곡에서 여덟 마디씩 두 자리를 잘라 잇는다. 잇는 자리는 북이 울리기 바로 앞이고 10ms 동안 엇바꾼다."""
    src = load(SONG, 2)
    bar = 4 * 60 / 130 * R
    half = SONG_N // 2
    x = int(0.010 * R)
    out = np.zeros((SONG_N, 2))
    begin = [int(round(SONG_AT * R + b * bar)) for b in SONG_BARS]
    for i, a in enumerate(begin):
        out[i * half:(i + 1) * half] = src[a:a + half]
    w = np.linspace(0, 1, x)[:, None]
    for i in range(2):                                    # i 번째 조각의 끝에서 다음 조각의 바로 앞 소리로 넘어간다
        nxt = begin[(i + 1) % 2]
        e = (i + 1) * half
        out[e - x:e] = out[e - x:e] * np.cos(w * np.pi / 2) + src[nxt - x:nxt] * np.sin(w * np.pi / 2)
    return out


def make_dim(song: np.ndarray) -> np.ndarray:
    """벽 너머에서 들리는 같은 곡. 경비가 요원을 놓쳤을 때 곡이 여기로 물러난다. 아직 끝나지 않았다는 뜻이다."""
    x = filt(song, 38, 430, 2)
    return x * 0.85 + conv_loop(x, ROOMS[0]) * 0.40


# 이름 -> [표본 수, 들리는 크기(LUFS), 줄 수, 표본율, 초당 kbit]
LOOPS: dict = {
    "air": [AIR_N, -27.0, 2, 44100, 64],
    "low": [LOW_N, -20.0, 2, 44100, 64],
    "pulse": [BAR2, -20.0, 1, 44100, 64],
    "song": [SONG_N, -14.5, 2, 44100, 112],
    "dim": [SONG_N, -18.0, 1, 22050, 48],
}


# ── 쓰기와 재기 ─────────────────────────────────────────────

def wav(p: Path, x: np.ndarray) -> None:
    ch = 1 if x.ndim == 1 else x.shape[1]
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", str(ch), "-i", "-", "-c:a", "pcm_f32le", str(p)],
                   input=x.astype("<f4").tobytes(), check=True)


def mp3(x: np.ndarray, p: Path, ch: int, rate: int, kbit: int) -> None:
    if ch == 1 and x.ndim == 2:
        x = x.mean(1)
    # LAME 은 넣은 것보다 0.45dB 작게 담는다. 그만큼 미리 올린다.
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", str(ch), "-i", "-", "-ar", str(rate),
                    "-map_metadata", "-1", "-id3v2_version", "0", "-c:a", "libmp3lame", "-compression_level", "0", "-b:a", f"{kbit}k", str(p)],
                   input=(x / 0.95).astype("<f4").tobytes(), check=True)


def crc16(data: bytes) -> int:
    c = 0
    for b in data:
        c ^= b
        for _ in range(8):
            c = (c >> 1) ^ 0xA001 if c & 1 else c >> 1
    return c


def cut_tail(p: Path, extra: int) -> None:
    """파일의 끝에 덧붙인 extra 표본을 풀 때 버리게 한다. mp3 의 첫 조각에는 앞뒤에서 버릴 양이 적혀 있다(LAME 표).
    끝을 그냥 자르면 마지막 표본이 뭉개져서 도는 자리에서 딱 소리가 난다."""
    raw = bytearray(p.read_bytes())
    at = raw.find(b"Info", 0, 200)
    at = at if at >= 0 else raw.find(b"Xing", 0, 200)
    lame = at + 120                                        # "Info", 표시, 조각 수, 크기, 차례표 100, 품질
    pad = (raw[lame + 22] & 15) << 8 | raw[lame + 23]
    now = pad + extra
    assert raw[lame:lame + 4] in (b"LAME", b"Lavc", b"Lavf") and now < 4096, "mp3 의 표를 읽지 못했다"
    raw[lame + 22] = raw[lame + 22] & 0xF0 | now >> 8
    raw[lame + 23] = now & 255
    head = 0
    raw[lame + 34:lame + 36] = crc16(bytes(raw[head:lame + 34])).to_bytes(2, "big")
    p.write_bytes(bytes(raw))


def lufs(p: Path) -> float:
    log = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", str(p), "-af", "ebur128", "-f", "null", "-"], capture_output=True, text=True, errors="replace").stderr
    return float(re.findall(r"I:\s+(-?[\d.]+) LUFS", log)[-1])


def loud(x: np.ndarray) -> float:
    """150~8000Hz 의 가장 센 50ms(sfx_level.py 와 같은 잣대). 두 줄이면 한 줄의 평균 힘으로 잰다. 곧 한쪽 귀에 닿는 크기다."""
    one = x if x.ndim == 2 else x[:, None]
    spec = np.fft.rfft(one, axis=0)
    hz = np.fft.rfftfreq(len(one), 1 / R)
    spec[(hz < 150) | (hz >= 8000)] = 0
    one = np.fft.irfft(spec, len(one), axis=0)
    m = int(R * 0.05)
    k = len(one) // m
    return float(10 * np.log10((one[: k * m] ** 2).mean(1).reshape(k, m).mean(1).max() + 1e-12))


def heard(x: np.ndarray) -> float:
    """게임에서 들리는 크기(phon). 힘(loud)만 맞추면 잡음을 뺀 소리가 훨씬 작게 들린다. 발소리를 고무 밑창으로 바꿀 때 힘은 같은데 13phon 이 작아졌다."""
    return ear.both(x * db(BASE))


def fitted(x: np.ndarray, want: float) -> float:
    """want phon 으로 들리게 하는 dB"""
    gain = 0.0
    for _ in range(4):
        gain += want - heard(x * db(gain))
    return gain


def seam(x: np.ndarray, n: int, lead: int, rate: int) -> dict:
    """도는 자리에서 파형과 스펙트럼이 다른 자리보다 튀는지 본다. 값은 다른 자리들 가운데 몇 %째로 큰지다."""
    one = (x if x.ndim == 1 else x.mean(1))[lead:lead + n]
    ring = np.concatenate([one[-rate:], one, one[:rate]])
    jump_ = np.abs(np.diff(ring))
    here = float(jump_[rate - 2:rate + 1].max())
    w = 1024
    win = np.hanning(w)
    ref = np.linspace(rate, rate + n - 2 * w, 1500).astype(int)

    def flux(at: int) -> float:
        a = np.abs(np.fft.rfft(ring[at - w:at] * win)) + 1e-6
        b = np.abs(np.fft.rfft(ring[at:at + w] * win)) + 1e-6
        return float(np.abs(20 * np.log10(b / a)).mean())

    others = np.array([flux(a) for a in ref])
    steps = np.array([float(jump_[a - 2:a + 1].max()) for a in ref])
    return {"step": float((steps < here).mean() * 100), "flux": float((others < flux(rate)).mean() * 100), "flux_db": flux(rate), "flux_mid": float(np.median(others))}


def build_loops(want: set, keep: Path | None) -> dict:
    got: dict = {}
    made: dict = {}
    if "air" in want:
        made["air"] = make_air()
    if "low" in want:
        made["low"] = make_low()
    if "pulse" in want:
        made["pulse"] = make_pulse()
    if "song" in want:
        made["song"] = make_song()
        made["dim"] = make_dim(made["song"])
    OUT.mkdir(parents=True, exist_ok=True)
    for name, x in made.items():
        n, target, ch, rate, kbit = LOOPS[name]
        full = np.concatenate([x[-LEAD:], x, x[:TAIL]])
        full = full * 0.2 / np.sqrt((full**2).mean())
        p = OUT / f"{name}.mp3"
        with tempfile.TemporaryDirectory() as td:
            w = Path(td) / "a.wav"
            wav(w, full if ch == 2 else np.stack([full.mean(1)] * 2, 1))
            full = full * db(target - lufs(w))
        top = np.abs(full).max()
        if top > 0.92:                                    # 봉우리만 눌러 여유를 지킨다
            full = np.tanh(full / top * 1.15) / np.tanh(1.15) * 0.92
        mp3(full, p, ch, rate, kbit)
        cut_tail(p, TAIL * rate // R)
        if keep:
            wav(keep / f"{name}.wav", full)
        got[name] = p
    return got


def build_fx(keep: Path | None) -> dict:
    """효과음을 지어 한 파일에 이어 붙이고 표를 돌려준다."""
    OUT.mkdir(parents=True, exist_ok=True)
    jobs = [(name, i) for name, c in CUES.items() for i in range(c[1])]

    def one(job: tuple) -> tuple[bytes, float]:
        name, i = job
        make, _, want, ch, kbit = CUES[name]
        x = make(i)
        k = int(0.012 * R if name in WHOLE else len(x) * 0.5)      # 울림이 뚝 끊기지 않게 뒤 절반을 천천히 줄인다
        x[-k:] = (x[-k:].T * np.cos(np.linspace(0, np.pi / 2, k)) ** 2).T
        x = x / np.abs(x).max() * 0.90
        with tempfile.TemporaryDirectory() as td:
            p = Path(td) / "a.mp3"
            mp3(x, p, ch, R, kbit)
            back = load(p, ch)
            if keep:
                wav(keep / f"{name}{i + 1}.wav", x)
            return p.read_bytes(), fitted(back, want)

    with ThreadPoolExecutor(6) as ex:
        parts = list(ex.map(one, jobs))
    table: dict = {}
    blob = b""
    for (name, _), (raw, gain) in zip(jobs, parts):
        table.setdefault(name, []).append([len(blob), len(raw), round(gain, 1)])
        blob += raw
    for name, made in (("buzz", buzz()), ("jam", jamming())):      # 도는 소리는 mp3 로 줄이면 이음매가 생긴다
        hum_ = (made * 32767).astype("<i2").tobytes()
        table[name] = [len(blob), len(hum_), BUZZ_RATE]
        blob += hum_
    (OUT / "fx.mp3").write_bytes(blob)
    return table


def mark(p: Path) -> str:
    """묶음의 내용으로 지은 여덟 글자. 웹에서 받는 주소에 붙인다. 소리를 고쳐도 묶음의 크기는 그대로일 때가 많아서, 크기로는 새 판인지 알 수 없다."""
    return hashlib.sha1(p.read_bytes()).hexdigest()[:8]


def write_table(table: dict) -> None:
    buzz_, jam_ = table.pop("buzz"), table.pop("jam")
    rows = "\n".join('\t"%s": [%s],' % (k, ", ".join("[%d, %d, %.1f]" % tuple(v) for v in vs)) for k, vs in table.items())
    loops = "\n".join('\t"%s": %.6f,' % (k, v[0] / R) for k, v in LOOPS.items())
    TABLE.write_text(f'''class_name NightCues
extends RefCounted

# 어두운 방 시험판의 소리 표. tools/night_sound.py 가 쓴다. 손으로 고치지 않는다.

const LEAD: float = {LEAD / R:.6f}      # 도는 소리의 앞에 덧붙인 끝부분(초). 여기서 시작하고, 끝에 닿으면 여기로 돌아온다

# 도는 소리의 길이(초)
const LOOPS: Dictionary = {{
{loops}
}}

const CALL: float = {CALL:.2f}          # 무전을 치는 소리와 차오르는 소리의 길이(초)
const BYTES: int = {(OUT / "fx.mp3").stat().st_size}         # 효과음 묶음의 크기. 받은 파일의 크기가 다르면 이 표와 짝이 맞지 않는 예전 파일이다
const MARK: String = "{mark(OUT / "fx.mp3")}"  # 묶음의 내용으로 지은 글자. 받는 주소에 붙여서, 소리를 고치면 브라우저가 쥐고 있던 것을 쓰지 않게 한다
const BORROWED: String = "{borrowed()}"      # 밝은 방의 소리를 짓는 함수의 글로 지은 글자. 저쪽을 고치면 이 묶음도 다시 짓는다

# 효과음 묶음(assets/bgm/night/fx.mp3)에서 소리마다 [시작 바이트, 바이트 수, 크기를 맞추는 dB] 들. 여럿이면 번갈아 튼다.
const PACK: Dictionary = {{
{rows}
}}

# 켜진 등과 방해 장치가 우는 소리. 저마다 1초짜리 16비트 한 줄이다. [시작 바이트, 바이트 수, 표본율, 크기를 맞추는 dB]
const BUZZ: Array = [{buzz_[0]}, {buzz_[1]}, {buzz_[2]}, {BUZZ_DB:.1f}]
const JAM: Array = [{jam_[0]}, {jam_[1]}, {jam_[2]}, {JAM_DB:.1f}]
''', encoding="utf-8", newline="\n")


def read_table() -> dict:
    src = TABLE.read_text(encoding="utf-8")
    block = re.search(r"const PACK[^{]*\{(.*?)\n\}", src, re.S)[1]
    out: dict = {}
    for name, body_ in re.findall(r'"(\w+)": \[(.*)\],', block):
        out[name] = [[int(a), int(b), float(c)] for a, b, c in re.findall(r"\[(\d+), (\d+), (-?[\d.]+)\]", body_)]
    for name in ("buzz", "jam"):
        out[name] = [int(v) for v in re.search(r"const %s: Array = \[(\d+), (\d+), (\d+)," % name.upper(), src).groups()]
    return out


def check(quiet: bool = False) -> int:
    """도는 소리의 길이와 이음매를 잰다. quiet 면 고칠 것만 적는다."""
    bad = 0
    now = float(re.search(r"const CALL: float = ([\d.]+)", (TABLE.parent / "NightRules.gd").read_text(encoding="utf-8"))[1])
    if not 0.8 < now / CALL < 1.25:
        print("        무전의 길이가 %.2f초인데 소리는 %.2f초로 지었다. tools/night_sound.py 의 CALL 을 고쳐 다시 짓는다" % (now, CALL))
        bad += 1
    if f'MARK: String = "{mark(OUT / "fx.mp3")}"' not in TABLE.read_text(encoding="utf-8"):
        print("        night/fx.mp3 가 NightCues.gd 의 표와 짝이 맞지 않는다. python tools/night_sound.py 로 다시 짓고 --import 한다")
        bad += 1
    if f'BORROWED: String = "{borrowed()}"' not in TABLE.read_text(encoding="utf-8"):
        print("        밝은 방에서 빌려 쓰는 소리의 함수가 바뀌었다. python tools/night_sound.py --only fx 로 어두운 방의 묶음도 다시 짓고 --import 한다")
        bad += 1
    if not quiet:
        print("%-6s %8s %8s %7s %22s %22s" % ("이름", "길이", "크기", "KB", "이음매의 파형(%째)", "이음매의 스펙트럼(%째)"))
    for name, (n, target, ch, rate, _) in LOOPS.items():
        p = OUT / f"{name}.mp3"
        raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(p), "-f", "f32le", "-"], capture_output=True, check=True).stdout
        x = np.frombuffer(raw, np.float32).reshape(-1, ch).astype(np.float64)
        scale = rate / R
        m, lead = int(round(n * scale)), int(round(LEAD * scale))
        exact = len(x) == m + lead
        s = seam(x, m, lead, rate)
        # 곡과 맥박은 북이 울리는 자리에서 돈다. 그 자리의 스펙트럼이 크게 바뀌는 것은 북이지 이음매가 아니므로 파형만 본다.
        if name == "pulse":
            one = np.concatenate([x[lead:lead + m, 0]] * 2)
            hits = [float(np.abs(np.diff(one[m // 4 * k - 8:m // 4 * k + 60])).max()) for k in (4, 1, 2, 3)]
            s["step"] = 50.0 * hits[0] / max(hits[1:])         # 50 이면 다른 북과 똑같이 시작한다
        rough = s["step"] > (60.0 if name == "pulse" else 99.7) or (name in ("air", "low") and s["flux"] > 99.0)
        wrong = rough or not exact
        bad += wrong
        if quiet and not wrong:
            continue
        print("%-6s %7.2fs %8.1f %7.0f %14.1f %20.1f   (%.1f dB, 보통 %.1f)%s%s" % (
            name, n / R, lufs(p) + (3.0 if ch == 1 else 0.0), p.stat().st_size / 1024, s["step"], s["flux"], s["flux_db"], s["flux_mid"], "" if exact else "  길이가 다르다 %d" % (len(x) - m - lead), "  이음매가 들린다" if rough else ""))
    if not quiet:
        print("[night_sound] 여섯 파일 %.0fKB, 고칠 것 %d개" % (sum(f.stat().st_size for f in OUT.glob("*.mp3")) / 1024, bad))
    return bad


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--only", default="")
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--wav", default="")
    a = ap.parse_args()
    if a.check:
        return min(check(), 1)
    keep = Path(a.wav) if a.wav else None
    if keep:
        keep.mkdir(parents=True, exist_ok=True)
    want = set(filter(None, a.only.split(","))) or {"air", "low", "pulse", "song", "fx"}
    for s in range(4):
        ROOMS.append(room(700 + s))
    if want - {"fx"}:
        build_loops(want, keep)
    table = build_fx(keep) if "fx" in want else read_table()
    write_table(table)
    return min(check(), 1)


if __name__ == "__main__":
    sys.exit(main())
