#!/usr/bin/env python3
"""게임을 받는 동안 보이는 화면의 그림을 만든다. 요원이 달리는 복도를 3D 로 구워 옆으로 이어 붙일 수 있게 하고, 게임 속 요원의 달리는 모습을 뽑는다.

    python tools/bake/load.py hall [--res 1] [--spp 1] [--pack]     복도(--pack 은 구워 둔 것을 다시 담기만 한다) -> assets/web/hall.webp, rush.webp (위쪽은 등이 켜진 복도, 아래쪽은 꺼진 복도)
    python tools/bake/load.py run                          달리는 요원 -> assets/web/run.webp (웹의 첫 화면), assets/ui/run.webp (게임 속의 기다리는 화면. 작게 나온다)
    python tools/bake/load.py stand                        받는 것이 멈췄을 때 서 있는 요원 -> assets/web/stand.webp, 그리고 assets/ui/run.webp 의 끝 칸

장면은 LoadScene.gd, 굽는 하니스는 TitleBake.gd, 요원은 tools/RunStrip.gd 다. 그리는 쪽은 assets/web/load.js 와 scripts/ui/WaitCover.gd 다.
"""

from __future__ import annotations

import argparse
import sys
import tempfile
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import acts  # noqa: E402
import bake  # noqa: E402
from bake import ROOT, isolated_env, run_hidden  # noqa: E402
from title import LAMP, SKY, ramp  # noqa: E402

LONG, LAP = 640.0, 40.0                    # 되풀이되는 길이(LoadScene.gd 의 LONG)와 이음매를 겹치는 폭
Y0, HIGH = 482.0, 140.0                    # 그림에 담는 높이
SCALE = 6.0                                # 화면(1280x720)에서 게임의 2.9배로 보인다. 큰 화면에서도 또렷하게 그 두 배로 담는다. 요원(run.webp)과 같다
SHOT = {"eye": (320.0, 400.0), "level": True, "box": [0, Y0, LONG + LAP, HIGH], "scale": SCALE, "see": ["hall"], "spp": 96}
SHOTS = [{**SHOT, "name": "on", "lights": LAMP | SKY, "amb": [0.0030, 0.0040, 0.0058, 0.05]}, {**SHOT, "name": "off", "lights": SKY, "amb": [0.0048, 0.0072, 0.0115, 0.05], "set": {"dim": 1}}]
LOOK = {"exposure": 1.5, "lift": 0.012, "halo": 0.12, "halo_from": 1.2, "halo_top": 7.0}
PAGE = np.array([8, 10, 13], np.float32) / 255.0      # load.js 의 바탕색
MOST = 60_000
# 달리는 동안 지나가는 복도는 옆으로 흘려 찍은 사진처럼 담는다. 또렷한 그림을 그대로 흘리면 60프레임에서도 기둥과 등 끝이 한 번에 17픽셀씩
# 건너뛰어 번쩍이고, 엔진이 켜지느라 프레임이 떨어지면 더 심해져서 눈이 아프다는 말을 들었다(2027-01-02).
# 셔터가 열려 있는 길이를 15프레임에서 한 번에 건너뛰는 거리(17h)보다 길게 잡으면 건너뛴 자리가 서로 겹쳐 이어져 보인다. h 는 load.js 의 것이다.
SHUTTER = 44.0
H_PER = 1120.0 / LONG                      # 장면의 1 이 몇 h 인가
LAMP_TOP = 0.9                             # 등은 흘리기 전에 밝기를 누른다. 그대로 흘리면 아주 밝은 것은 양 끝이 또렷하게 남는다
WIDE = 960                                 # 옆으로는 뭉개져 있으므로 성기게 담는다


def loop(img: np.ndarray) -> np.ndarray:
    """오른쪽 끝에 더 구운 폭을 왼쪽 끝에 겹쳐, 옆으로 이어 붙여도 이음매가 보이지 않게 한다"""
    lap = round(LAP * SCALE)
    n = img.shape[1] - lap
    k = np.linspace(0.0, 1.0, lap, dtype=np.float32)[None, :, None]
    out = img[:, :n].copy()
    out[:, :lap] = img[:, :lap] * k + img[:, n:] * (1.0 - k)
    return out


def smear(c: np.ndarray) -> np.ndarray:
    """옆으로 흘려 찍은 것처럼 번지게 한다. 이어 붙는 그림이라 오른쪽 끝과 왼쪽 끝도 이어서 번진다"""
    n = max(1, round(SHUTTER / H_PER * SCALE))
    top = c.max(axis=2, keepdims=True)
    w = c * np.minimum(1.0, LAMP_TOP / np.maximum(top, 1e-6))
    w = np.concatenate([w[:, -2 * n:], w, w[:, :2 * n]], 1)
    for _ in range(2):
        w = cv2.blur(w, (n, 1))
    return w[:, 2 * n:-2 * n]


def cmd_hall(a: argparse.Namespace) -> int:
    d = acts.raw_dir("load")
    if not a.pack:
        rc = acts.shoot(d, "res://tools/bake/LoadScene.gd", SHOTS, a)
        if rc:
            return rc
    rows = []
    for name in ("on", "off"):
        r = acts.Raw("load", name)
        c = smear(loop(r.c))
        wide = np.concatenate([c, c, c], 1)
        c = c + acts.glare(wide, r.scale, LOOK)[:, c.shape[1]:c.shape[1] * 2]
        rgb = bake.tone(c, LOOK)
        y = Y0 + (np.arange(r.h, dtype=np.float32) + 0.5) / r.scale
        edge = (ramp(y, Y0, Y0 + 14.0) * (1.0 - ramp(y, Y0 + HIGH - 13.0, Y0 + HIGH)))[:, None, None]
        rows.append(rgb * edge + PAGE * (1.0 - edge))
    img = np.concatenate(rows, 0)
    # 다 받고 엔진이 켜지는 동안에는 화면이 1초에 몇 장밖에 그려지지 않는다. 그때는 옆으로 달라지는 데가 없는 그림으로 바꿔, 건너뛰어도 보이지 않게 한다
    flat = np.repeat(img.mean(axis=1, keepdims=True), 8, axis=1)
    Image.fromarray((np.clip(flat, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8)).save(ROOT / "assets/web/rush.webp", quality=95, method=6)
    img = cv2.resize(img, (WIDE, img.shape[0]), interpolation=cv2.INTER_AREA)
    Image.fromarray((np.clip(img, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8)).save(ROOT / "assets/web/hall.webp", quality=a.quality, method=6)
    size = (ROOT / "assets/web/hall.webp").stat().st_size
    print(f"[load] hall.webp {img.shape[1]}x{img.shape[0]} {size / 1000:.1f} KB")
    return 0 if size < MOST else 1


def strip(zoom: float, still: bool = False, bare: bool = False) -> Image.Image | None:
    with tempfile.TemporaryDirectory(prefix="run_", ignore_cleanup_errors=True) as td:
        png = Path(td) / "run.png"
        args = ["--path", ".", "--audio-driver", "Dummy", "--windowed", "--resolution", "640x360", "--fixed-fps", "60", "--disable-vsync", "res://tools/run_strip.tscn"]
        rc, log = run_hidden(args, isolated_env(Path(td), {"RUN_OUT": png.as_posix(), "RUN_ZOOM": str(zoom), "RUN_STAND": "1" if still else "0", "RUN_BARE": "1" if bare else "0"}), 120.0)
        if rc or not png.exists():
            print(log[-2000:])
            return None
        img = Image.open(png).convert("RGBA")
        img.load()
    # 칸마다 그림이 옆 칸으로 넘어가지 않았는지 본다
    n = 1 if still else 16
    w = img.width // n
    for i in range(n):
        box = img.crop((i * w, 0, (i + 1) * w, img.height)).getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox()
        if box is None or box[0] < 2 or box[2] > w - 2:
            print(f"[load] {i}째 칸의 그림이 끝에 닿는다: {box}")
            return None
    return img


def keep(img: Image.Image | None, to: Path, quality: int) -> int:
    if img is None:
        return 1
    img.save(to, quality=min(quality, 70), method=6, alpha_quality=60)      # 테두리의 단계를 줄이면 용량이 3분의 1 넘게 준다. 눈으로는 구별되지 않는다
    print(f"[load] {to.relative_to(ROOT).as_posix()} {img.width}x{img.height} {to.stat().st_size / 1000:.1f} KB")
    return 0


def small(a: argparse.Namespace) -> int:
    """게임 속에서 쓰는 작은 띠. 달리는 열여섯 칸 뒤에 서 있는 모습을 한 칸 붙인다"""
    run, stand = strip(3.5), strip(3.5, True)
    if run is None or stand is None:
        return 1
    img = Image.new("RGBA", (run.width + stand.width, run.height))
    img.paste(run, (0, 0))
    img.paste(stand, (run.width, 0))
    return keep(img, ROOT / "assets/ui/run.webp", a.quality)


def cmd_run(a: argparse.Namespace) -> int:
    return keep(strip(SCALE, bare=True), ROOT / "assets/web/run.webp", a.quality) or small(a)


def cmd_stand(a: argparse.Namespace) -> int:
    return keep(strip(SCALE, True, True), ROOT / "assets/web/stand.webp", a.quality) or small(a)


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("what", choices=["hall", "run", "stand"])
    ap.add_argument("--res", type=float, default=1.0)
    ap.add_argument("--spp", type=float, default=1.0)
    ap.add_argument("--quality", type=int, default=92)
    ap.add_argument("--timeout", type=float, default=600.0)
    ap.add_argument("--pack", action="store_true")
    ap.add_argument("--only")
    a = ap.parse_args()
    sys.exit({"hall": cmd_hall, "run": cmd_run, "stand": cmd_stand}[a.what](a))
