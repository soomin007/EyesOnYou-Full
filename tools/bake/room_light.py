"""방마다 인물이 받을 빛을 방 그림에서 잰다.

    python tools/bake/room_light.py              전 맵과 훈련장(route_training:0)을 찍고 재서 assets/baked/room_light.webp 와 scripts/gfx/RoomLightMap.gd 를 쓴다(1분쯤)
    python tools/bake/room_light.py --measure    찍어 둔 것으로 다시 재기만 한다

배경 그림이 크게 바뀌면 다시 돌린다. 하는 일은 이렇다. 배경만 찍은 화면을 놓고, 80픽셀마다 한 점을 골라 그 둘레의 밝은 곳을 모두
등으로 친다. 가까울수록, 밝을수록 세게 센다. 그 점에 선 인물에게 빛이 어느 쪽에서 무슨 색으로 오는지(주된 빛)와
위쪽과 아래쪽에서 은은히 스며드는 색(둘레 빛)이 나온다.     첫째 rgb 주된 빛의 색(가장 밝은 성분이 1), a 세기 / 둘째 rgb 위쪽 둘레 빛, a 방향 x / 셋째 rgb 아래쪽 둘레 빛, a 방향 y
세 겹을 그림 하나에 세로로 쌓는다. 색은 제곱근으로 적어 어두운 쪽을 잘게 나눈다. 방향은 -1~1 을 0~1 로 옮겨 적는다.
"""
from __future__ import annotations

import argparse
import json
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
from hidden_desktop import isolated_env, run_headless, run_hidden  # noqa: E402

CACHE = ROOT / "build" / "bake" / "rooms"
IMAGE = ROOT / "assets" / "baked" / "room_light.webp"
TABLE = ROOT / "scripts" / "gfx" / "RoomLightMap.gd"
CELL = 80.0          # 재는 점의 간격(월드 픽셀)
REACH = 560.0        # 이보다 먼 빛은 세지 않는다
LUMA = np.array([0.30, 0.55, 0.15], np.float32)
FRONT = 110.0        # 등이 인물보다 앞으로 나온 정도로 치는 값. 작을수록 빛이 옆에서 비스듬히 든다
WIDTH = 256          # 그림의 너비
# 빛의 세기를 적는 눈금. 방마다 잰 값의 가운데와 98 % 자리로 잡았던 값을 굳혀 두었다. 잴 때마다 새로 잡으면 방 하나를 새로 그릴 때
# 다른 방 60개에 선 인물의 밝기까지 함께 달라진다(2026-12-23, 견본 방을 고친 뒤 둘레 빛이 모든 방에서 18 % 밝아질 뻔했다).
MID, TOP = 0.275, 0.1375


def shoot(shards: int) -> None:
    CACHE.mkdir(parents=True, exist_ok=True)
    for old in CACHE.glob("*.*"):
        old.unlink()

    def one(i: int) -> tuple[int, str]:
        with tempfile.TemporaryDirectory(prefix="probe_", ignore_cleanup_errors=True) as td:
            env = isolated_env(Path(td), {"PROBE_OUT": str(CACHE).replace("\\", "/"), "PROBE_SHARD": f"{i}/{shards}", "EOY_TEX": "1"})
            return run_hidden(["--path", str(ROOT), "--audio-driver", "Dummy", "--windowed", "--resolution", "640x360", "--fixed-fps", "60",
                               "--disable-vsync", "res://tools/bake/room_probe.tscn"], env, 240)

    with ThreadPoolExecutor(max_workers=shards) as ex:
        for rc, log in ex.map(one, range(shards)):
            bad = [ln for ln in log.splitlines() if "SCRIPT ERROR" in ln or "Parse Error" in ln]
            print("\n".join(bad[:8] + [ln for ln in log.splitlines() if "[PROBE]" in ln]))
            if rc != 0 or bad:
                raise SystemExit(1)


def linear(c: np.ndarray) -> np.ndarray:
    c = c.astype(np.float32) / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4).astype(np.float32)


def measure_room(meta: dict, raw: np.ndarray) -> np.ndarray:
    """(줄, 칸, 11) 배열. 주된 빛 rgb, 방향 xy 와 z, 위 rgb, 아래 rgb"""
    vw, vh = meta["view"]
    spots = np.array(meta["spots"], np.float32)
    nx, ny = int(np.ceil(meta["w"] / CELL)) + 1, int(np.ceil(meta["h"] / CELL)) + 1
    out = np.zeros((ny, nx, 12), np.float32)
    # 화면 하나를 8x8 묶음(80x45)으로 줄인다. 화면은 1 에서 잘리므로 등처럼 밝은 점은 줄이기 전에 실제 밝기를 되살린다.
    # 줄인 다음에 되살리면 몇 픽셀짜리 가로등이 어두운 벽에 묻혀 사라진다.
    shots, walls = [], []
    for k in range(len(spots)):
        lin = linear(raw[k])
        lamp = np.clip((lin @ LUMA - 0.16) / 0.6, 0.0, 1.0)[..., None] ** 2
        shots.append((lin * (1.0 + 60.0 * lamp)).reshape(45, 8, 80, 8, 3).mean((1, 3)))
        walls.append((lin * (1.0 + 2.0 * lamp)).reshape(45, 8, 80, 8, 3).mean((1, 3)))
    px, py = vw / 80.0, vh / 45.0
    gx = (np.arange(80) + 0.5) * px - vw / 2
    gy = (np.arange(45) + 0.5) * py - vh / 2
    lo, hi = spots.min(0), spots.max(0)
    for j in range(ny):
        for i in range(nx):
            at = np.array([i * CELL, j * CELL], np.float32)
            eye = np.clip(at, lo, hi)                                  # 인물이 여기 서면 카메라가 서는 자리
            k = int(((spots - eye) ** 2).sum(1).argmin())
            s = shots[k]
            dx = (spots[k][0] + gx - at[0])[None, :]
            dy = (spots[k][1] + gy - at[1])[:, None]
            r2 = dx ** 2 + dy ** 2
            near = np.clip(1.0 - r2 / REACH ** 2, 0.0, 1.0) ** 2 / (r2 + FRONT ** 2)
            w = near * px * py
            le = (s @ LUMA) * w
            d = np.sqrt(r2 + FRONT ** 2)
            out[j, i, 0:3] = (s * w[..., None]).sum((0, 1))
            out[j, i, 3] = (le * dx / d).sum()
            out[j, i, 4] = (le * dy / d).sum()
            out[j, i, 5] = (le * FRONT / d).sum()
            soft = np.clip(1.0 - r2 / REACH ** 2, 0.0, 1.0)
            up = soft * np.clip(0.5 - dy / 260.0, 0.0, 1.0)
            dn = soft * np.clip(0.5 + dy / 260.0, 0.0, 1.0)
            wide = walls[k]
            out[j, i, 6:9] = (wide * up[..., None]).sum((0, 1)) / max(up.sum(), 1e-4)
            out[j, i, 9:12] = (wide * dn[..., None]).sum((0, 1)) / max(dn.sum(), 1e-4)
    return out


def measure() -> None:
    rooms = {}
    t0 = time.time()
    for f in sorted(CACHE.glob("*.json")):
        meta = json.loads(f.read_text(encoding="utf-8"))
        raw = np.fromfile(f.with_suffix(".raw"), np.uint8).reshape(len(meta["spots"]), 360, 640, 3)
        rooms[meta["room"]] = (meta, measure_room(meta, raw))
    if not rooms:
        raise SystemExit("[light] 찍어 둔 것이 없다. --measure 없이 돌린다")
    pull = np.concatenate([np.linalg.norm(g[..., 3:6], axis=-1).ravel() for _, g in rooms.values()])
    amb = np.concatenate([g[..., 6:12].reshape(-1, 6).max(-1) for _, g in rooms.values()])
    mid, top = float(np.median(pull)), float(np.percentile(amb, 98))
    print(f"[light] 방 {len(rooms)}개, 주된 빛 세기 10% {np.percentile(pull, 10):.3f} 가운데 {mid:.3f}(눈금 {MID}) 90% {np.percentile(pull, 90):.3f}, 둘레 빛 98% {top:.4f}(눈금 {TOP}), {time.time() - t0:.0f}초")
    # 방마다 네모 하나씩 차곡차곡 놓는다. 같은 자리에 세 겹(주된 빛, 위, 아래)이 세로로 쌓인다.
    table, spots, x, y, row = {}, [], 0, 0, 0
    for name, (_, g) in sorted(rooms.items(), key=lambda kv: (-kv[1][1].shape[0], kv[0])):
        ny, nx = g.shape[:2]
        if x + nx > WIDTH:
            x, y, row = 0, y + row, 0
        table[name] = (x, y, nx, ny)
        spots.append((x, y, g))
        x, row = x + nx, max(row, ny)
    tall = y + row
    img = np.zeros((tall * 3, WIDTH, 4), np.float32)
    for x, y, g in spots:
        ny, nx = g.shape[:2]
        v = g[..., 3:6]
        size = np.linalg.norm(v, axis=-1, keepdims=True)
        way = v / np.maximum(size, 1e-6)
        img[y:y + ny, x:x + nx] = np.concatenate([np.sqrt(g[..., 0:3] / np.maximum(g[..., 0:3].max(-1, keepdims=True), 1e-6)), size / (size + MID)], -1)
        img[y + tall:y + tall + ny, x:x + nx] = np.concatenate([np.sqrt(np.clip(g[..., 6:9] / TOP, 0, 1)), way[..., 0:1] * 0.5 + 0.5], -1)
        img[y + 2 * tall:y + 2 * tall + ny, x:x + nx] = np.concatenate([np.sqrt(np.clip(g[..., 9:12] / TOP, 0, 1)), way[..., 1:2] * 0.5 + 0.5], -1)
    img = (np.clip(img, 0, 1) * 255.0).round().astype(np.uint8)
    IMAGE.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(img).save(IMAGE, lossless=True, exact=True, quality=100, method=6)
    rule = IMAGE.with_name(IMAGE.name + ".import")
    if not rule.exists():
        rule.write_text("[remap]\n\nimporter=\"image\"\ntype=\"Image\"\n\n[deps]\n\nsource_file=\"res://assets/baked/room_light.webp\"\n\n[params]\n", encoding="utf-8", newline="\n")
    ln = ["class_name RoomLightMap", "", "# 방마다 잰 빛의 자리표. tools/bake/room_light.py 가 적으므로 손으로 고치지 않는다.",
          "# 방 이름 -> 그림 속 네모 [x, y, 가로 점 수, 세로 점 수]. 점 하나가 월드 CELL 픽셀이고, 같은 네모가 세로로 TALL 만큼씩 떨어져 세 겹 있다.", "",
          f"const CELL: float = {CELL}", f"const TALL: int = {tall}", "", "const ROOMS: Dictionary = {"]
    ln += [f"\t\"{k}\": [{v[0]}, {v[1]}, {v[2]}, {v[3]}]," for k, v in sorted(table.items())]
    ln += ["}", ""]
    TABLE.write_text("\n".join(ln), encoding="utf-8", newline="\n")
    print(f"[light] {IMAGE.name} {img.shape[1]}x{img.shape[0]} {IMAGE.stat().st_size // 1024} KB, 점 {sum(v[2] * v[3] for v in table.values())}개")


def bring_in() -> None:
    """엔진이 새 그림을 가져오게 한다. 표에 적힌 자리는 그림의 높이에 맞춰져 있어서, 엔진이 예전 그림을 들고 있으면 게임이 그림의 바깥을 읽다 오류를 낸다."""
    with tempfile.TemporaryDirectory(prefix="light_", ignore_cleanup_errors=True) as td:
        rc, log = run_headless(["--path", str(ROOT), "--import"], isolated_env(Path(td)), 120)
    if rc != 0:
        print(log[-2000:])
        raise SystemExit("[light] 엔진이 새 그림을 가져오지 못했다. 게임을 띄우기 전에 가져오기를 따로 돌린다")
    print("[light] 엔진이 새 그림을 가져왔다")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--measure", action="store_true")
    ap.add_argument("--shards", type=int, default=3)
    a = ap.parse_args()
    if not a.measure:
        shoot(a.shards)
    measure()
    bring_in()
    return 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
