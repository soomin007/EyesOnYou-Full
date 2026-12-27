# 어두운 방 시험판의 소리(자체 제작). 인자는 저장할 폴더다.
#   등이 깨진다     필라멘트가 끊기는 짧은 전기 소리, 유리가 터지는 소리, 조각들이 바닥에 떨어져 구르는 소리
#   손전등을 누른다  스프링 단추가 눌렸다가 물리는 두 번의 짧은 딸깍 소리
#   뛰어들어 친다    옷자락이 공기를 가르는 소리와, 총의 개머리가 두꺼운 옷 위로 떨어지는 둔한 소리
import sys, wave
import numpy as np
SR = 44100
rng = np.random.default_rng(1224)
def save(name, out, peak):
    k = int(SR * 0.02); out[-k:] *= np.linspace(1, 0, k)
    out = np.tanh(out / np.abs(out).max() * 1.2); out = out * (peak / np.abs(out).max())
    w = wave.open(f'{sys.argv[1]}/{name}.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((out * 32767).astype('<i2').tobytes()); w.close()
def noise(n, lo, hi, order=2):
    f = np.maximum(np.fft.rfftfreq(n, 1 / SR), 1e-3)
    g = 1 / np.sqrt(1 + (f / hi) ** (2 * order))
    if lo > 0: g = g / np.sqrt(1 + (lo / f) ** (2 * order))
    x = np.fft.irfft(np.fft.rfft(rng.standard_normal(n)) * g, n)
    return x / np.sqrt((x ** 2).mean())
def after(t, at):
    return np.where(t >= at, t - at, 0.0), (t >= at)

# 유리 조각 하나. 얇은 유리는 배음이 정수배가 아닌 높은 울림 몇 개가 아주 짧게 난다.
def shard(t, at, gain, base):
    u, on = after(t, at)
    out = np.zeros_like(t)
    for r, a, d in [(1.0, 1.0, 34), (1.73, 0.7, 46), (2.41, 0.45, 60), (3.37, 0.25, 80)]:
        out += a * np.sin(2 * np.pi * base * r * u + rng.uniform(0, 6.28)) * np.exp(-u * d * rng.uniform(0.8, 1.3))
    return gain * on * out * np.minimum(u / 0.0006, 1)
n = int(SR * 1.15); t = np.arange(n) / SR
pop = 1.1 * noise(n, 300, 2600) * np.exp(-t * 95) + 0.9 * np.sin(2 * np.pi * (150 * t + 9 * (1 - np.exp(-t * 90)))) * np.exp(-t * 38)
crash = 0.85 * noise(n, 2300, 9500) * np.exp(-t * 26) * np.minimum(t / 0.001, 1) + 0.45 * noise(n, 1200, 4200) * np.exp(-t * 17)
out = pop + crash
for k in range(16):                                   # 터지는 순간의 조각들
    out += shard(t, 0.002 + 0.055 * rng.random(), 0.34 * rng.uniform(0.4, 1.0), rng.uniform(2300, 5600))
for k in range(17):                                   # 바닥에 떨어지는 조각들. 처음에 몰리고 뒤로 갈수록 드물고 작다
    at = 0.30 + 0.62 * rng.random() ** 1.8
    out += shard(t, at, 0.30 * np.exp(-(at - 0.30) * 3.0) * rng.uniform(0.35, 1.0), rng.uniform(1900, 5200))
save('lamp_break', out, 0.84)

n = int(SR * 0.16); t = np.arange(n) / SR
def tick(at, gain, hz):
    u, on = after(t, at)
    return gain * on * (0.8 * noise(n, hz * 0.7, hz * 2.4) * np.exp(-u * 420) + 0.7 * np.sin(2 * np.pi * hz * u) * np.exp(-u * 260) + 0.45 * np.sin(2 * np.pi * 310 * u) * np.exp(-u * 120))
save('torch_click', tick(0.002, 0.7, 1700.0) + tick(0.046, 1.0, 2350.0), 0.42)

n = int(SR * 0.30); t = np.arange(n) / SR
save('takedown_rush', 0.6 * noise(n, 260, 1500) * np.exp(-t * 74) + noise(n, 480, 2500) * np.minimum(t / 0.055, 1) ** 1.6 * np.exp(-np.maximum(t - 0.075, 0) * 24), 0.40)

n = int(SR * 0.42); t = np.arange(n) / SR
thump = 1.5 * np.sin(2 * np.pi * (72 * t + 12 * (1 - np.exp(-t * 46)))) * np.exp(-t * 25)
cloth = 0.95 * noise(n, 230, 1250) * np.exp(-t * 92) + 0.20 * noise(n, 520, 1900) * np.minimum(np.maximum(t - 0.035, 0) / 0.03, 1) * np.exp(-np.maximum(t - 0.075, 0) * 16)
def latch(at, gain, hz):
    u, on = after(t, at)
    return gain * on * (0.6 * noise(n, hz * 0.6, hz * 2.0) * np.exp(-u * 210) + 0.4 * np.sin(2 * np.pi * hz * u) * np.exp(-u * 150))
save('takedown', (thump + cloth) * np.minimum(t / 0.0015, 1) + latch(0.002, 0.34, 760.0) + latch(0.125, 0.10, 2630.0) + latch(0.190, 0.06, 2630.0), 0.66)
