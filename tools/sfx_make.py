# 열차와 수색등의 소리(자체 제작). 인자는 저장할 폴더다.
# 열차: 레일이 먼저 울고, 낮은 울림과 바퀴가 이음매를 밟는 소리가 두 번씩 짝지어 커진다. 지나갈 때는 바람과 바퀴가 한꺼번에 쏟아진다.
# 수색등: 접점이 붙는 철컥 소리 뒤에 안정기가 웅 하고 울리고, 등을 돌리는 모터가 따라 돈다.
import sys, wave
import numpy as np
SR = 44100
rng = np.random.default_rng(41)
def save(name, out, peak):
    k = int(SR * 0.025); out[-k:] *= np.linspace(1, 0, k)
    out = np.tanh(out / np.abs(out).max() * 1.25); out = out * (peak / np.abs(out).max())
    w = wave.open(f'{sys.argv[1]}/{name}.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((out * 32767).astype('<i2').tobytes()); w.close()
def shape(n, lo, hi, order):
    f = np.maximum(np.fft.rfftfreq(n, 1 / SR), 1e-3)
    g = 1 / np.sqrt(1 + (f / hi) ** (2 * order))
    if lo > 0: g = g / np.sqrt(1 + (lo / f) ** (2 * order))
    return np.fft.irfft(np.fft.rfft(rng.standard_normal(n)) * g, n)
def noise(n, lo, hi, order=2):
    x = shape(n, lo, hi, order)
    return x / np.sqrt((x ** 2).mean())
def slow(n, hz, depth):
    x = shape(n, 0, hz, 2)
    return 1.0 + depth * x / np.abs(x).max()
def clack(n, at, gain, body=520.0):
    t = np.arange(n) / SR - at
    on = t >= 0
    t = np.where(on, t, 0)
    knock = noise(n, body * 0.6, body * 2.2) * np.exp(-t * 48)
    thud = np.sin(2 * np.pi * (92 * t + 14 * (1 - np.exp(-t * 60)))) * np.exp(-t * 26)
    ring = np.sin(2 * np.pi * 1180 * t) * np.exp(-t * 60)
    return gain * on * np.minimum(t / 0.0015, 1) * (0.55 * knock + 1.0 * thud + 0.10 * ring)
# 다가온다. 예고 시간 2.2초와 같은 길이
n = int(SR * 2.2); t = np.arange(n) / SR; u = t / t[-1]
near = 0.50 * noise(n, 42, 115) * (0.10 + 0.90 * u ** 2.2) + 0.30 * noise(n, 150, 420) * (0.05 + 0.95 * u ** 2.8)
rail = (0.050 * noise(n, 1950, 2250, 1) * slow(n, 7, 0.6) + 0.034 * noise(n, 3150, 3500, 1) * slow(n, 9, 0.7)) * np.minimum(t / 0.10, 1) * (0.75 + 0.55 * u)
near = near + rail
for k in range(6):
    at = 0.10 + 0.36 * k
    g = 0.30 + 1.15 * (at / 2.2) ** 1.5
    near = near + clack(n, at, g) + clack(n, at + 0.085, g * 0.82, 470.0)
save('train_near', near * np.minimum(t / 0.03, 1), 0.72)
# 지나간다
n = int(SR * 1.6); t = np.arange(n) / SR
env = np.minimum(t / 0.05, 1) * np.where(t < 0.62, 1.0, np.exp(-(t - 0.62) * 4.2))
rush = 0.55 * noise(n, 45, 130) + 0.50 * noise(n, 160, 620) + 0.26 * noise(n, 700, 2400, 1)
out = rush * env * slow(n, 14, 0.25)
for k in range(9):
    at = 0.03 + 0.115 * k
    out = out + clack(n, at, 1.5 * float(np.interp(at, [0, 0.62, 1.2], [1, 1, 0.25])), 560.0)
save('train_pass', out, 0.88)
# 수색등이 켜지고 돌기 시작한다
n = int(SR * 1.25); t = np.arange(n) / SR; u = t / t[-1]
hum = sum(a * np.sin(2 * np.pi * 120 * h * t + p) for h, a, p in [(1, 1.0, 0), (2, 0.62, 0.7), (3, 0.34, 1.9), (4, 0.20, 0.4), (6, 0.10, 2.2)])
hum = hum * np.minimum(np.maximum(t - 0.07, 0) / 0.22, 1) * (1 + 0.14 * np.sin(2 * np.pi * 9 * t))
f = 210 + 120 * np.minimum(np.maximum(t - 0.20, 0) / 0.45, 1) ** 0.8
ph = 2 * np.pi * np.cumsum(f) / SR
motor = (0.5 * np.sin(ph) + 0.35 * np.sin(2.01 * ph) + 0.18 * np.sin(3.02 * ph)) * np.minimum(np.maximum(t - 0.20, 0) / 0.25, 1)
hiss = 0.045 * noise(n, 900, 2600, 1) * np.minimum(np.maximum(t - 0.05, 0) / 0.15, 1)
tail = np.where(t < 0.85, 1.0, np.exp(-(t - 0.85) * 7.5))
out = (0.42 * hum + 0.30 * motor + hiss) * tail + clack(n, 0.004, 1.5, 700.0) + clack(n, 0.055, 0.8, 900.0)
save('beam_near', out, 0.55)
# 차단기가 떨어지고 변압기의 울림이 가라앉는다. 불이 꺼지는 순간의 소리
n = int(SR * 2.4); t = np.arange(n) / SR
fall = 120 * np.exp(-np.maximum(t - 0.05, 0) * 1.25) + 17
ph = 2 * np.pi * np.cumsum(fall) / SR
hum = sum(a * np.sin(h * ph + p) for h, a, p in [(1, 1.0, 0), (2, 0.55, 0.7), (3, 0.30, 1.9), (4, 0.16, 0.4)]) * np.exp(-np.maximum(t - 0.05, 0) * 1.9)
fans = 0.30 * noise(n, 180, 900) * np.exp(-t * 2.6)
drop = clack(n, 0.004, 2.6, 420.0) + clack(n, 0.060, 1.5, 300.0) + 0.8 * np.sin(2 * np.pi * 46 * t) * np.exp(-t * 7.0) * np.minimum(t / 0.004, 1)
far = np.zeros(n); d = int(SR * 0.19)      # 방의 울림. 한 박자 늦게 되돌아온다
dry = 0.36 * hum + fans + drop
far[d:] = dry[:n - d]
save('power_cut', dry + 0.22 * far * np.exp(-t * 1.1), 0.86)
