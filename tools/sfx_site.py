# 시설이 내는 소리(자체 제작). 인자는 저장할 폴더다. 예전에는 여섯 곳이 20Hz 의 울림 하나(drop_platform_descend)를 함께 써서
# 노트북과 폰에서는 아무 소리도 나지 않았다. 낙석처럼 미리 알려야 하는 것도 있으므로 저마다의 소리로 나눴다.
#   debris_near            천장이 갈라지고 부스러기가 떨어진다
#   shutter                모터가 사슬을 감고, 다 내려온 문이 쿵 닿는다
#   platform_gone          발판을 이루던 힘이 꺼진다. 음이 떨어지며 사라진다
#   water_rise             물이 밀려들고 거품이 올라온다
#   boss_sweep             커다란 것이 공기를 가르며 지나간다
#   drop_platform_descend  발판이 유압으로 내려와 자리를 잡는다
#   plate_step_inactive    전기가 끊긴 발판을 밟았다. 둔한 딸깍
#   light_clunk            긴 터널의 전등이 차례로 켜진다. 접점이 붙는 소리가 벽을 타고 멀리 울린다
import sys, wave
import numpy as np
SR = 44100
rng = np.random.default_rng(1986)
def band(x, lo, hi, order=2):
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1e-3)
    g = 1 / np.sqrt(1 + (f / hi) ** (2 * order))
    if lo > 0: g = g / np.sqrt(1 + (lo / f) ** (2 * order))
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))
def save(name, out, loud):
    k = int(SR * 0.03); out = out.copy(); out[-k:] *= np.linspace(1, 0, k)
    out = np.tanh(out / np.abs(out).max() * 1.7)
    m = int(SR * 0.05); y = band(out, 150, 8000)
    r = np.sqrt((y[:len(y) // m * m].reshape(-1, m) ** 2).mean(1)).max()
    out = out * min(loud / r, 0.95 / np.abs(out).max())
    w = wave.open(f'{sys.argv[1]}/{name}.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((out * 32767).astype('<i2').tobytes()); w.close()
def noise(n, lo, hi, order=2):
    x = band(rng.standard_normal(n), lo, hi, order)
    return x / np.sqrt((x ** 2).mean())
def since(t, at):
    return np.where(t >= at, t - at, 0.0), t >= at
def knock(t, at, gain, hz, drop=0.5, fade=26.0):
    u, on = since(t, at)
    ph = 2 * np.pi * (hz * u + hz * drop / 60.0 * (1 - np.exp(-u * 60)))
    return gain * on * np.minimum(u / 0.0012, 1) * (np.sin(ph) + 0.42 * np.sin(2 * ph) + 0.20 * np.sin(3 * ph)) * np.exp(-u * fade)
def puff(t, at, gain, lo, hi, fade):
    u, on = since(t, at)
    return gain * on * np.minimum(u / 0.0008, 1) * noise(len(t), lo, hi) * np.exp(-u * fade)
def metal(t, at, gain, base, fade):
    u, on = since(t, at)
    out = np.zeros_like(t)
    for r, a, d in [(1.0, 1.0, 1.0), (1.51, 0.7, 1.3), (2.37, 0.5, 1.7), (3.62, 0.3, 2.4)]:
        out += a * np.sin(2 * np.pi * base * r * u + rng.uniform(0, 6.28)) * np.exp(-u * fade * d * rng.uniform(0.85, 1.2))
    return gain * on * np.minimum(u / 0.0006, 1) * out
def span(sec):
    n = int(SR * sec); return n, np.arange(n) / SR
def hump(t, up, down, end):                                  # 서서히 커졌다가 잦아드는 크기
    return np.clip(t / up, 0, 1) * np.clip((end - t) / down, 0, 1)
def motor(t, hz, wob):                                       # 도는 기계. 이 하나하나가 지나가는 떨림이 얹힌다
    ph = 2 * np.pi * np.cumsum(np.broadcast_to(hz, t.shape)) / SR
    tone = sum(a * np.sin(h * ph + p) for h, a, p in [(1, 1.0, 0.0), (2, 0.7, 0.8), (3, 0.5, 2.1), (5, 0.28, 1.1), (7, 0.16, 0.3)])
    return tone * (1 + wob * np.sin(ph * 0.21))

# 천장이 갈라진다. 먼저 한 번 쩍 하고, 잔 부스러기가 점점 자주 떨어진다
n, t = span(1.05)
out = puff(t, 0.0, 1.0, 520, 3300, 78) + knock(t, 0.0, 0.8, 132.0, 0.6, 30) + puff(t, 0.11, 0.55, 700, 3600, 120) + puff(t, 0.17, 0.34, 420, 1900, 60)
for k in range(46):
    at = 0.10 + 0.86 * rng.random() ** 0.62
    out += puff(t, at, 0.30 * rng.uniform(0.25, 1.0), rng.uniform(1300, 2600), rng.uniform(3600, 7000), rng.uniform(240, 520))
out += 0.10 * noise(n, 900, 4200) * hump(t, 0.5, 0.3, 1.0)
save('debris_near', out, 0.15)

# 셔터. 모터가 사슬을 감는 동안 마디가 하나씩 걸리고, 끝에 닿는다
n, t = span(0.95)
run = hump(t, 0.05, 0.08, 0.68)
out = 0.20 * motor(t, 116.0 + 10 * np.clip(t / 0.3, 0, 1), 0.25) * run + 0.11 * noise(n, 300, 1700) * run
for k in range(11):
    out += metal(t, 0.03 + 0.058 * k, 0.16 * rng.uniform(0.7, 1.1), 760 + rng.uniform(-60, 60), 80)
out += knock(t, 0.69, 1.0, 96.0, 0.5, 24) + metal(t, 0.69, 0.30, 236, 13) + puff(t, 0.69, 0.55, 300, 2300, 48)
save('shutter', out, 0.15)

# 발판이 꺼진다
n, t = span(0.62)
hz = 96 + 560 * np.exp(-t * 6.5)
ph = 2 * np.pi * np.cumsum(hz) / SR
buzz = sum(np.sin(h * ph) / h for h in range(1, 9))
out = 0.75 * band(buzz, 90, 2600, 1) * np.minimum(t / 0.004, 1) * np.exp(-t * 6.0) + puff(t, 0.0, 0.6, 1100, 5200, 40) + 0.16 * noise(n, 700, 2600) * np.exp(-t * 9)
save('platform_gone', out, 0.17)

# 물이 밀려든다. 거친 물살 위로 거품이 올라온다
n, t = span(1.9)
swell = 0.75 + 0.25 * band(rng.standard_normal(n), 0, 5) / np.abs(band(rng.standard_normal(n), 0, 5)).max()
out = (0.8 * noise(n, 130, 620) + 0.34 * noise(n, 700, 2300, 1)) * swell * hump(t, 0.35, 0.9, 1.9)
for k in range(26):
    at = 0.15 + 1.35 * rng.random(); u, on = since(t, at)
    f0 = rng.uniform(260, 640); long = rng.uniform(0.03, 0.09)
    out += 0.34 * rng.uniform(0.3, 1.0) * on * np.sin(2 * np.pi * (f0 * u + f0 * 4.5 * u * u)) * np.exp(-((u - long * 0.5) / (long * 0.35)) ** 2) * (u < long * 2)
save('water_rise', out, 0.14)

# 커다란 것이 지나간다
n, t = span(1.15)
u = t / t[-1]
low, mid, high = noise(n, 90, 300), noise(n, 300, 900), noise(n, 900, 2400)
near = np.exp(-((u - 0.45) / 0.20) ** 2)
out = 0.75 * low * np.exp(-((u - 0.45) / 0.30) ** 2) + 0.85 * mid * near + 0.42 * high * near ** 2 + 0.35 * motor(t, 78 + 34 * near, 0.4) * near
save('boss_sweep', out, 0.17)

# 숨은 발판이 내려온다
n, t = span(1.0)
run = hump(t, 0.06, 0.10, 0.76)
out = 0.24 * motor(t, 138.0 - 26 * np.clip(t / 0.7, 0, 1), 0.15) * run + 0.20 * noise(n, 900, 3600, 1) * run * (0.5 + 0.5 * np.exp(-t * 4))
out += knock(t, 0.75, 1.0, 104.0, 0.5, 23) + puff(t, 0.75, 0.42, 260, 1300, 36) + metal(t, 0.76, 0.12, 410, 26)
save('drop_platform_descend', out, 0.16)

n, t = span(0.24)
save('plate_step_inactive', knock(t, 0.0, 1.0, 148.0, 0.4, 48) + puff(t, 0.0, 0.45, 260, 1100, 75) + puff(t, 0.052, 0.16, 900, 2200, 160), 0.10)

# 접점이 텅 붙고, 긴 터널이 그 소리를 여러 번 되돌려 준다
n, t = span(2.1)
dry = knock(t, 0.0, 1.0, 82.0, 0.7, 17) + puff(t, 0.0, 0.62, 380, 2100, 70) + metal(t, 0.0, 0.34, 212, 9) + metal(t, 0.045, 0.16, 640, 34)
far = np.zeros(n)
for at, g, hi in [(0.090, 0.34, 1500), (0.205, 0.27, 1200), (0.350, 0.20, 950), (0.540, 0.14, 780), (0.780, 0.09, 640)]:
    k = int(SR * at); far[k:] += g * band(dry, 60, hi)[:n - k]
tail = 0.075 * noise(n, 130, 900) * np.exp(-t * 2.9) * np.clip(t / 0.05, 0, 1)
save('light_clunk', dry + far + tail, 0.17)
