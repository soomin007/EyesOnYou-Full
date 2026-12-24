"""지은 방에서 옆면이나 윗면이 구워지지 않아 뒤가 비치는 자리를, 먼 것까지 포함해 찾는다.

    python tools/bake/bake.py shoot back_alley_0 --res 0.5 --spp 0.2     방을 고쳤으면 먼저 굽는다. 반 해상도면 된다
    python tools/bake/holes.py back_alley_0                              넓은 것부터 방의 자리(x, y, z)로 적는다
    python tools/bake/holes.py back_alley_0 --out <그림을 둘 폴더>       짚은 자리를 자홍으로 칠한 표 <방>_holes.jpg 도 만든다

정답 깊이에는 가까운 것이 있는데 포갠 그림에는 훨씬 뒤의 것이 보이는 자리를 모은다. bake.py 의 check 와 seams 는 z -325 보다 먼 것을
풍경으로 보고 셈에서 빼므로, 먼 망루의 옆벽이 통째로 빠져도 알려 주지 않는다. 흔한 까닭은 다음과 같다.

    덩어리의 둘레와 그 속의 벽이 3px 넘게 떨어져 있다      옆면 그림은 둘레에서 tol(기본 3px) 안에 있는 것만 담는다. 너비가 다른 것끼리는
                                                        덩어리를 나누고, 골함석처럼 골이 깊은 것은 tol 을 넉넉히 적는다
    덩어리의 sides 에 그 면을 적지 않았다                카메라가 위로 다니는 방은 윗면도 본다

폭이 대여섯 px 인 기둥의 옆면, 한 장에 담은 둥근 탱크의 가장자리, 하늘에 닿은 먼 풍경(par 0.5 너머)은 나와도 괜찮다.
"""
import argparse
import contextlib
import io
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bake as B  # noqa: E402

LEAST = 40             # 이보다 좁은 자리(제곱 px)는 가장자리에 남는 줄이다


def find(order: list, d: Path, cams: list[tuple], far: float) -> list[dict]:
    rows = []
    for i, c in enumerate(cams):
        raw = B.read(d, f"depth_{i}", "color")                     # [시차, 그림 번호, 무엇이든 맞았는가, 옆면을 따로 굽는 덩어리인가]
        both = B.compose(order, c, 1.0, depth=True)
        h, w = raw.shape[:2]
        true, name = raw[..., 0], both[:h, :w, 1].astype(int)
        got = np.where(name >= 0, both[:h, :w, 0], 1.0)
        miss = (raw[..., 2] > 0.5) & (true > -0.02) & (true < far) & (got - true > 0.02 + 0.1 * np.abs(true))
        miss = cv2.morphologyEx(miss.astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
        n, lab, box, _ = cv2.connectedComponentsWithStats(miss, connectivity=8)
        for j in range(1, n):
            if box[j][4] < LEAST:
                continue
            m = lab == j
            ys, xs = np.nonzero(m)
            s = 1.0 - float(np.median(true[m]))
            seen = name[m][name[m] >= 0]
            rows.append({"area": int(box[j][4]), "cam": c, "box": [int(v) for v in box[j][:4]], "n": i,
                         "at": (c[0] + (xs.mean() - B.SCREEN[0] / 2) / s / c[2], c[1] - B.EYE_UP + (ys.mean() - B.SCREEN[1] / 2 + B.EYE_UP * c[2]) / s / c[2], 1300.0 - 1300.0 / s),
                         "seen": order[int(np.bincount(seen).argmax())].part.name if len(seen) else "빈 곳"})
    return sorted(rows, key=lambda r: -r["area"])


def gather(rows: list[dict]) -> list[dict]:
    """여러 카메라에서 본 같은 자리를 하나로 묶는다."""
    out = []
    for r in rows:
        for g in out:
            if all(abs(p - q) < near for p, q, near in zip(g["at"], r["at"], (40.0, 24.0, 60.0))):
                g["times"] += 1
                g["sum"] += r["area"]
                break
        else:
            out.append({**r, "times": 1, "sum": r["area"]})
    return sorted(out, key=lambda g: -g["sum"])


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("room")
    ap.add_argument("--out", default="", help="표를 둘 폴더. 적지 않으면 글로만 적는다")
    ap.add_argument("--top", type=int, default=16)
    ap.add_argument("--far", type=float, default=0.5, help="이 시차보다 먼 것은 보지 않는다. 0.5 는 z -1300 이다")
    ap.add_argument("--again", action="store_true", help="방 그대로일 때 지난번에 구운 깊이를 다시 쓴다")
    ap.add_argument("--raw")
    ap.add_argument("--timeout", type=int, default=600)
    a = ap.parse_args()
    d = B.raw_dir(a)
    with contextlib.redirect_stdout(io.StringIO()):
        parts, plan = B.develop(d, a.room)
        order = B.lay(parts, plan)
    cams = B.grid_cams(plan)
    if not a.again and B.shoot(a, ["depth"], cams):
        return 1
    rows = find(order, d, cams, a.far)
    groups = gather(rows)
    print(f"[holes] {a.room}: 카메라 {len(cams)}자리에서 {len(rows)}곳, 같은 자리끼리 묶으면 {len(groups)}무리")
    for g in groups[:a.top]:
        x, y, z = g["at"]
        print(f"  합 {g['sum']:6d}px² 카메라 {g['times']:2d}자리  방의 x {x:.0f}, y {y:.0f}, z {z:.0f}  가장 넓은 데는 카메라 {g['cam'][0]:.0f},{g['cam'][1]:.0f} 의 화면 {g['box']}, 대신 {g['seen']} 이 보인다")
    if a.out and groups:
        w, h, z, cols = 260, 170, 2, 4
        top = groups[:a.top]
        sheet = Image.new("RGB", (cols * (w * z + 6), -(-len(top) // cols) * (h * z + 24)), (40, 90, 40))
        pen = ImageDraw.Draw(sheet)
        for n, g in enumerate(top):
            bx, by, bw, bh = g["box"]
            x0, y0 = min(max(bx + bw // 2 - w // 2, 0), int(B.SCREEN[0]) - w), min(max(by + bh // 2 - h // 2, 0), int(B.SCREEN[1]) - h)
            pic = np.clip(B.compose(order, g["cam"], 1.0) * 1.6, 0.0, 1.0)
            pic = cv2.rectangle((pic * 255 + 0.5).astype(np.uint8).copy(), (bx - 2, by - 2), (bx + bw + 1, by + bh + 1), (255, 0, 255), 1)
            px, py = n % cols * (w * z + 6), n // cols * (h * z + 24)
            sheet.paste(Image.fromarray(pic[y0:y0 + h, x0:x0 + w]).resize((w * z, h * z), Image.LANCZOS), (px, py + 18))
            pen.text((px + 4, py + 3), f"{n}  cam {g['cam'][0]:.0f},{g['cam'][1]:.0f}  x {g['at'][0]:.0f}  y {g['at'][1]:.0f}  z {g['at'][2]:.0f}", fill=(255, 255, 255))
        path = Path(a.out) / f"{a.room}_holes.jpg"
        path.parent.mkdir(parents=True, exist_ok=True)
        sheet.save(path, quality=90)
        print(f"[holes] {path}")
    return 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
