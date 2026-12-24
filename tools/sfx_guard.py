# 경비의 총소리(자체 제작). 인자는 저장할 폴더다. 여러 번 쏘아도 같은 소리로 들리지 않게 세 가지를 만든다.
# 요원의 총보다 낮고 마른 소리라 눈을 감고도 누가 쐈는지 갈린다.
#   터지는 순간   총구의 압력파. 1ms 안에 솟았다가 반대로 꺾인다
#   새는 가스     뒤따르는 거친 소리. 금방 잦아든다
#   몸통          가슴을 치는 낮은 소리. 작게만 깔린다
#   방의 울림     콘크리트 벽에 부딪혀 돌아오는 짧은 메아리와 옅은 잔향
#   노리쇠        뒤로 물러났다가 돌아오는 쇳소리 두 번
import sys, wave
import numpy as np
SR = 44100
rng = np.random.default_rng(77)
def save(name, out):
    k = int(SR * 0.03); out[-k:] *= np.linspace(1, 0, k)
    out = np.tanh(out / np.abs(out).max() * 2.6)
    m = int(SR * 0.05)                                     # 셋의 크기를 같게 맞춘다(처음 50ms 의 세기)
    out = out * min(0.33 / np.sqrt((out[:m] ** 2).mean()), 0.97 / np.abs(out).max())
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
def tick(t, at, gain, hz):
    u = np.where(t >= at, t - at, 0.0)
    return gain * (t >= at) * (0.6 * noise(len(t), hz * 0.7, hz * 1.9) * np.exp(-u * 260) + 0.5 * np.sin(2 * np.pi * hz * u) * np.exp(-u * 190))
def shot(crack, gas, body, room):
    n = int(SR * 0.62); t = np.arange(n) / SR
    tp = 0.00095 * crack
    wave0 = np.where(t < tp * 9, (1 - t / tp) * np.exp(-1.1 * t / tp), 0.0)
    blast = 3.6 * band(wave0, 120, 4200)
    hiss = gas * (0.92 * noise(n, 330, 2500) * np.exp(-t * 47) + 0.42 * noise(n, 190, 1100) * np.exp(-t * 23))
    low = body * 0.90 * np.sin(2 * np.pi * (92 * t + 12 * (1 - np.exp(-t * 70)))) * np.exp(-t * 36)
    dry = (blast + hiss + low) * np.minimum(t / 0.0003, 1)
    out = dry.copy()
    soft = band(dry, 160, 2400)
    for at, g in room:                                    # 벽과 바닥과 천장에서 돌아오는 소리
        k = int(SR * at); out[k:] += g * soft[:n - k]
    out += 0.085 * noise(n, 190, 1500) * np.exp(-t * 11.5) * np.clip((t - 0.012) / 0.02, 0, 1)
    out += tick(t, 0.046, 0.24, 1650.0) + tick(t, 0.083, 0.28, 1240.0)
    return band(out, 0, 4300, 1)
save('enemy_patrol_fire1', shot(1.00, 1.00, 1.00, [(0.0072, 0.34), (0.0131, 0.26), (0.0224, 0.21), (0.0367, 0.15), (0.0583, 0.10)]))
save('enemy_patrol_fire2', shot(1.12, 0.92, 1.10, [(0.0066, 0.31), (0.0142, 0.28), (0.0239, 0.18), (0.0391, 0.16), (0.0610, 0.09)]))
save('enemy_patrol_fire3', shot(0.92, 1.08, 0.92, [(0.0079, 0.33), (0.0125, 0.24), (0.0211, 0.22), (0.0350, 0.14), (0.0561, 0.11)]))
