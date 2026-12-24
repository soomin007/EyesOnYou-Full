# 쓰러지고 부서지는 소리(자체 제작). 인자는 저장할 폴더다. 여러 번 들어도 물리지 않게 두세 가지씩 만든다.
#   enemy_death   마지막 한 발이 들어간 순간. 방탄판이 깨지는 소리와 가슴에 오는 짧은 울림
#   body_fall     몸이 바닥에 닿는 순간. 골반과 어깨가 차례로 닿고 장비가 달그락거린다
#   shell_fall    드론처럼 껍데기가 쇠인 것이 바닥에 떨어진다. 한 번 크게 부딪히고 두 번 튄다
#   cover_break   엄폐물이 무너진다. 판이 갈라지고 조각이 쏟아진다
# 예전 파일은 힘이 거의 다 40Hz 아래에 있어서 노트북과 폰에서는 들리지 않았다. 그래서 몸통의 소리도 80Hz 위에 두고
# 배음을 얹어, 작은 스피커에서도 무게가 느껴지게 했다.
import sys, wave
import numpy as np
SR = 44100
rng = np.random.default_rng(1977)
def save(name, out, loud):
    k = int(SR * 0.03); out[-k:] *= np.linspace(1, 0, k)
    out = np.tanh(out / np.abs(out).max() * 1.9)
    m = int(SR * 0.05); y = band(out, 150, 8000)            # 작은 스피커가 내는 띠의 가장 센 50ms 를 loud 에 맞춘다
    r = np.sqrt((y[:len(y) // m * m].reshape(-1, m) ** 2).mean(1)).max()
    out = out * min(loud / r, 0.95 / np.abs(out).max())
    w = wave.open(f'{sys.argv[1]}/{name}.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((out * 32767).astype('<i2').tobytes()); w.close()
def band(x, lo, hi, order=2):
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1e-3)
    g = 1 / np.sqrt(1 + (f / hi) ** (2 * order))
    if lo > 0: g = g / np.sqrt(1 + (lo / f) ** (2 * order))
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))
def noise(n, lo, hi, order=2):
    x = band(rng.standard_normal(n), lo, hi, order)
    return x / np.sqrt((x ** 2).mean())
def since(t, at):
    return np.where(t >= at, t - at, 0.0), t >= at
def knock(t, at, gain, hz, drop=0.5, fade=26.0):            # 음이 떨어지는 몸통. 배음 둘을 얹는다
    u, on = since(t, at)
    ph = 2 * np.pi * (hz * u + hz * drop / 60.0 * (1 - np.exp(-u * 60)))
    return gain * on * np.minimum(u / 0.0012, 1) * (np.sin(ph) + 0.42 * np.sin(2 * ph) + 0.20 * np.sin(3 * ph)) * np.exp(-u * fade)
def puff(t, at, gain, lo, hi, fade):
    u, on = since(t, at)
    return gain * on * np.minimum(u / 0.0008, 1) * noise(len(t), lo, hi) * np.exp(-u * fade)
def metal(t, at, gain, base, fade):                         # 쇠와 플라스틱은 배음이 정수배가 아니다
    u, on = since(t, at)
    out = np.zeros_like(t)
    for r, a, d in [(1.0, 1.0, 1.0), (1.51, 0.7, 1.3), (2.37, 0.5, 1.7), (3.62, 0.3, 2.4)]:
        out += a * np.sin(2 * np.pi * base * r * u + rng.uniform(0, 6.28)) * np.exp(-u * fade * d * rng.uniform(0.85, 1.2))
    return gain * on * np.minimum(u / 0.0006, 1) * out
def span(sec):
    n = int(SR * sec); return n, np.arange(n) / SR

for i, hz in enumerate([128.0, 117.0], 1):
    n, t = span(0.36)
    out = puff(t, 0.0, 0.95, 650, 2900, 88) + knock(t, 0.002, 1.35, hz, 1.1, 21) + puff(t, 0.012, 0.42, 260, 1150, 26)
    out += metal(t, 0.018, 0.16, 860 + 90 * i, 46) + puff(t, 0.055, 0.22, 900, 2600, 60)
    save(f'enemy_death{i}', out, 0.26)
for i, (a, b, gap) in enumerate([(94.0, 108.0, 0.082), (88.0, 114.0, 0.070), (99.0, 104.0, 0.096)], 1):
    n, t = span(0.62)
    out = knock(t, 0.0, 1.0, a, 0.5, 27) + puff(t, 0.0, 0.62, 170, 760, 30) + knock(t, gap, 0.72, b, 0.4, 32) + puff(t, gap, 0.46, 200, 900, 34)
    for k in range(7):                                       # 탄창과 버클
        at = 0.015 + 0.24 * rng.random()
        out += metal(t, at, 0.085 * rng.uniform(0.5, 1.2), rng.uniform(1100, 2300), 70)
    out += metal(t, 0.205 + 0.02 * i, 0.26, 640 + 40 * i, 42) + puff(t, 0.205 + 0.02 * i, 0.26, 700, 2400, 90)      # 놓친 총
    out += metal(t, 0.300 + 0.02 * i, 0.12, 700 + 30 * i, 50)
    save(f'body_fall{i}', out, 0.15)
for i in (1, 2):
    n, t = span(0.80)
    out = np.zeros(n)
    for at, g in [(0.0, 1.0), (0.150 + 0.012 * i, 0.50), (0.262 + 0.02 * i, 0.24)]:
        out += g * (puff(t, at, 0.8, 420, 3100, 62) + knock(t, at, 0.75, 122.0 - 6 * i, 0.4, 30) + metal(t, at, 0.42, 330 + 26 * i, 15) + metal(t, at, 0.22, 1240 + 70 * i, 30))
    for k in range(8):
        out += metal(t, 0.10 + 0.45 * rng.random(), 0.06 * rng.uniform(0.4, 1.0), rng.uniform(1700, 3300), 60)
    save(f'shell_fall{i}', out, 0.19)
for i in (1, 2):
    n, t = span(1.05)
    out = puff(t, 0.0, 1.0, 480, 4100, 44) + knock(t, 0.0, 1.25, 98.0 + 7 * i, 0.9, 19) + puff(t, 0.01, 0.55, 200, 1000, 13) + metal(t, 0.0, 0.34, 270 + 24 * i, 17)
    for k in range(13):                                      # 갈라지는 판
        out += puff(t, 0.004 + 0.21 * rng.random() ** 1.4, 0.52 * rng.uniform(0.4, 1.0), rng.uniform(700, 1500), rng.uniform(2400, 4600), rng.uniform(110, 240))
    for k in range(20):                                      # 바닥에 흩어지는 조각
        at = 0.20 + 0.70 * rng.random() ** 1.5
        g = 0.46 * np.exp(-(at - 0.2) * 2.6) * rng.uniform(0.35, 1.0)
        out += knock(t, at, 0.5 * g, rng.uniform(190, 420), 0.2, 60) + puff(t, at, g, rng.uniform(300, 700), rng.uniform(1300, 2800), 85)
    save(f'cover_break{i}', out, 0.27)
