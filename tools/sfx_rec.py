"""실제로 녹음한 소리를 게임의 소리로 쓴다. 묶고 크기를 맞추는 일은 sfx_day.py 가 한다.

    python tools/sfx_rec.py cut <원본 폴더>     TAKES 표대로 원본 녹음에서 토막을 잘라 tools/sounds/usc/ 에 둔다. 표를 고쳤을 때만 돌린다
    python tools/sfx_rec.py list                표와 토막의 길이를 늘어놓는다

사용자가 컴퓨터로 지은 소리 가운데 자폭병, 자폭 경보, 터널, 최종 보스를 별로라고 했다(2026-12-28). 그 자리만 녹음으로 바꾼다.
지키는 것은 셋이다.
  1. 소리 하나에 녹음 하나만 쓴다. 둘을 겹치면 어느 쪽이 무엇을 알리는지 알 수 없다
  2. 손을 거의 대지 않는다. 시작하는 자리에 맞춰 자르고, 아래의 웅웅거림만 걷고, 끝을 잦아들게 한다
  3. 가짓수가 여럿이면 같은 녹음의 다른 자리나, 5% 안에서 빠르기만 바꾼 것을 쓴다

원본은 서던캘리포니아 대학이 인터넷 아카이브에 CC0 로 공개한 효과음 모음집이다(docs/design/sfx_sources.md).
"""

import functools
import subprocess
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
HOME = ROOT / "tools" / "sounds" / "usc"
R = 44100

# 게임의 소리 이름 -> 토막들. 토막은 [원본 파일 이름의 일부, 시작(초), 길이(초), 잦아드는 길이(초), 빠르기]
TAKES: dict = {
    # 자폭병. 도화선이 치익 하고 타들어 가는 소리와, 짧고 묵직한 폭발
    "enemy_bomber_beep": [["FIRESizz_Fuse burning", 0.50, 0.78, 0.10, 1.12], ["FIRESizz_Fuse burning", 0.50, 0.78, 0.10, 1.16], ["FIRESizz_Fuse burning", 0.50, 0.78, 0.10, 1.08]],
    "enemy_bomber_explode": [["Dull explosion", 0.0, 1.35, 0.5, 1.0], ["Dull explosion", 0.0, 1.35, 0.5, 1.05], ["Dull explosion", 0.0, 1.35, 0.5, 0.95]],
    # 알림. 잠수함의 비상 경보와 긴급 사이렌
    "boss_self_destruct_alarm": [["G45-02", 0.03, 1.95, 0.10, 1.0]],
    "siren_flash": [["G44-07", 2.10, 2.10, 0.50, 1.0]],
    # 무너지는 터널. 나무가 갈라지는 소리와, 벽이 무너지는 소리(사용자가 듣고 고른 2번)
    "cave_creak": [["Mine tunnel", 1.93, 0.55, 0.18, 1.0], ["Mine tunnel", 2.40, 0.55, 0.18, 1.0], ["Mine tunnel", 4.85, 0.55, 0.18, 1.0]],
    "cave_fall": [["Wall falls", 3.49, 1.87, 1.1, 1.0], ["Wall falls", 3.49, 1.87, 1.1, 1.06], ["Wall falls", 3.49, 1.87, 1.1, 0.95]],      # 돌이 닿는 순간에 울리므로 앞의 조용한 0.13초는 뺀다
    # 최종 보스. 쇠사슬이 끌리고, 쇳덩이가 돌바닥을 치고, 쇠붙이가 부딪혀 떨어지고, 철골이 뜯기는 소리. 케이블은 팽팽한 줄이 튕기는 소리로 끊어진다
    "arm_run": [["Chains moving", 2.455, 0.70, 0.20, 1.06], ["Chains moving", 2.455, 0.70, 0.20, 1.02]],
    "arm_sweep": [["Moving large metal", 5.175, 1.28, 0.50, 1.0], ["Moving large metal", 5.175, 1.28, 0.50, 0.96]],
    "hand_slam": [["Heavy metal objets", 0.0, 1.20, 0.50, 1.0], ["Heavy metal objets", 2.19, 1.20, 0.50, 1.0]],
    "hand_break": [["Metal objects hitting", 3.18, 1.40, 0.50, 1.0], ["Metal objects hitting", 3.18, 1.40, 0.50, 0.96]],
    "mask_crack": [["GIRDERS", 2.22, 1.25, 0.45, 1.0]],
    "head_fall": [["R28-55", 9.13, 0.80, 0.40, 0.85]],          # 천을 두른 두건이라 쇳소리가 아니라 속이 빈 나무를 치는 둔한 소리다
    "ring_snap": [["R16-31", 0.29, 0.72, 0.12, 1.0]],          # 쇠고리가 0.3초 사이로 두 번 튕긴다. 배선 고리의 양쪽이 차례로 끊기는 때(FinalRing.SNAP_T)와 맞다
    "ring_smash": [["Big heavy car", 0.195, 1.70, 0.70, 1.0]],
    "ring_land": [["Car crash metal sweet", 0.42, 1.70, 0.80, 1.0]],
    "weight_hoist": [["GIRDERS", 0.05, 1.55, 0.35, 1.0]],
    "thread_cut": [["Large Plucked Bow", 9.69, 0.70, 0.34, 1.0], ["Large Plucked Bow", 38.715, 0.70, 0.34, 1.0]],     # 팽팽하던 줄이 끊겨 튕긴다. 전기가 튀는 소리와 쇠고리 소리는 모두 별로라는 답을 받았고, 채찍 소리는 폭발음과 구분되지 않는다
    "thread_burn": [["G32-08", 2.65, 0.55, 0.12, 1.0], ["G32-08", 2.65, 0.55, 0.12, 1.05]],
    # 붙은 적을 총의 개머리로 친다(CloseHit). 둔하고 짧게 퍽 한다. 총알이 박히는 소리보다 낮고, 금방 사라진다
    "takedown": [["R29-27", 0.69, 0.20, 0.10, 1.0], ["R29-27", 0.69, 0.20, 0.10, 1.05], ["R29-27", 0.69, 0.20, 0.10, 0.95]],
    # 적이 높은 발판으로 올라온다. 로봇은 작은 로켓이 솟는 소리로 뛰고(EnemyFooting), 사람은 고리가 발판에 철컥 걸리는 소리를 낸다
    "robot_jump": [["rocket launching", 0.07, 0.60, 0.32, 1.0], ["rocket launching", 0.07, 0.60, 0.32, 1.06], ["rocket launching", 0.07, 0.60, 0.32, 0.95]],
    "hook_catch": [["Metal clicks", 19.495, 0.17, 0.08, 1.0], ["Metal clicks", 15.835, 0.17, 0.08, 1.0], ["Metal clicks", 12.685, 0.15, 0.08, 1.0]],
    "last_thread": [["Loud electrical", 0.04, 2.40, 1.20, 1.0]],          # 웅웅거리던 전기가 잦아든다. 싸우는 동안 들은 불꽃 소리와 다르다
}
# 날카로운 쇳소리를 누그러뜨린다 -> [이 높이(Hz)부터, 몇 dB 줄이는가]. 자주 들리는 소리라 귀가 아프겠다는 답을 받았다
SOFT: dict = {"hand_slam": [2200.0, 10.0]}
# 작게 시작해 커지는 것이 자연스러운 소리. 나무는 금이 가다가 갈라진다
SWELL = {"cave_creak"}
# 끊이지 않고 이어지는 소리 -> [원본, 시작, 길이, 이어 붙이는 자리를 겹치는 길이, 1초에 몇 개]
LOOPS: dict = {"cave_rumble": ["Boulders", 2.2, 3.4, 0.6, 22050]}


def _raw(p: Path, start: float, long: float) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-ss", f"{start:.3f}", "-t", f"{long:.3f}", "-i", str(p), "-ac", "1", "-ar", str(R), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).astype(float)


def _file(name: str, i: int) -> Path:
    return HOME / f"{name}{i + 1}.flac"


def cut(src: Path) -> int:
    HOME.mkdir(parents=True, exist_ok=True)
    (HOME.parent / ".gdignore").touch()                       # 게임에 실리지 않는 재료다
    have = sorted(src.glob("*.flac"))
    done: dict = {}
    for name, rows in list(TAKES.items()) + [(k, [[v[0], v[1], v[2], 0.0, 1.0]]) for k, v in LOOPS.items()]:
        for i, (part, start, long, _, rate) in enumerate(rows):
            found = [p for p in have if part.lower() in p.name.lower()]
            assert found, f"{name}: 원본에 {part} 가 없다"
            if (part, start) in done:                         # 빠르기만 다른 것은 토막을 함께 쓴다
                continue
            done[(part, start)] = _file(name, i)
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", f"{max(0.0, start - 0.02):.3f}", "-t", f"{long * 1.08 + 0.06:.3f}", "-i", str(found[0]), "-ac", "1", "-ar", str(R),
                            "-sample_fmt", "s16", str(_file(name, i))], check=True)
    print(f"토막 {len(done)}개, {sum(p.stat().st_size for p in HOME.glob('*.flac')) / 1e6:.1f}MB")
    return 0


def _high(x: np.ndarray, hz: float) -> np.ndarray:
    f = np.fft.rfft(x)
    q = np.fft.rfftfreq(len(x), 1 / R)
    return np.fft.irfft(f / np.sqrt(1 + (hz / np.maximum(q, 1e-3)) ** 6), len(x))


@functools.lru_cache(200)
def take(name: str, i: int = 0) -> np.ndarray:
    """표의 토막 하나를 게임에 쓸 모양으로 돌려준다. 크기는 묶는 쪽이 맞춘다."""
    part, start, long, fall, rate = TAKES[name][i]
    first = next(k for k, row in enumerate(TAKES[name]) if row[0] == part and row[1] == start)
    x = _high(_raw(_file(name, first), 0.0, 60.0), 40.0)
    if name in SOFT:
        hz, db = SOFT[name]
        q = np.fft.rfftfreq(len(x), 1 / R)
        w = 1.0 / (1.0 + (hz / np.maximum(q, 1e-3)) ** 4)                     # 0 에서 1 로 넘어가는 비탈
        x = np.fft.irfft(np.fft.rfft(x) * 10 ** (-db * w / 20.0), len(x))
    if rate != 1.0:
        x = np.interp(np.arange(0, len(x) - 1, rate), np.arange(len(x)), x)
    loud = np.abs(x)
    k = max(0, int(np.argmax(loud > loud.max() * 0.12)) - int(0.004 * R))      # 소리가 시작하는 자리
    x = x[k if k < int(0.12 * R) else int(0.02 * R):][: int(long * R)]
    m = int(0.003 * R)
    x[:m] *= np.linspace(0, 1, m)
    m = min(len(x), int(fall * R))
    x[-m:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, m))
    return x


def around(name: str, rate: int) -> np.ndarray:
    """이음매 없이 도는 소리. 끝의 한 도막을 앞머리에 겹쳐 녹인다."""
    _, _, long, over, _ = LOOPS[name]
    x = _high(_raw(_file(name, 0), 0.02, long), 40.0)
    m = int(over * R)
    y = x[m:].copy()
    w = np.sqrt(np.linspace(0, 1, m))
    y[-m:] = y[-m:] * np.sqrt(np.linspace(1, 0, m)) + x[:m] * w
    f = np.fft.rfft(y)
    n = int(len(y) * rate / R)
    return np.fft.irfft(f[: n // 2 + 1], n) * (n / len(y))


def main() -> int:
    if len(sys.argv) > 2 and sys.argv[1] == "cut":
        return cut(Path(sys.argv[2]))
    for name, rows in TAKES.items():
        print(name, [f"{len(take(name, i)) / R:.2f}s" for i in range(len(rows))])
    return 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
