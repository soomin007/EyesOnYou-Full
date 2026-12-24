"""지은 방을 정답 그림과 색으로 견준다. 조각을 포갠 그림과 한 번에 쏜 그림이 크게 다른 자리를 표 한 장에 모은다.

    python tools/bake/bake.py shoot back_alley_0 --spp 0.3               먼저 온전한 해상도로 굽는다
    python tools/bake/compare.py back_alley_0 <그림을 둘 폴더>           <방>_compare.jpg 를 만들고 다른 자리를 큰 것부터 적는다

표의 칸마다 위가 포갠 그림이고 아래가 정답이다. bake.py 의 check 는 깊이만 견주므로 그림에 담기지 않고 사라진 막대, 뒤집힌 차례,
속이 드러난 관, 등에서 떨어진 번진 빛을 알려 주지 않는다. 그런 것은 여기서 찾는다. 다음은 달라도 괜찮다.

    젖은 바닥과 타일의 번들거림      보는 자리에 따라 옮겨 다니는 빛이라 그림에는 한 자리에 굳는다
    굵은 관과 기둥의 5~8px 어긋남    둥근 것을 앞면 한 장에 담는 이 방식의 한계다
    셔터의 레일과 나가는 문의 표지   게임이 z 0 에 그리는 것에 맞춰 일부러 앞에 담았다

하늘과 먼 풍경이 비치는 자리는 견주지 않는다. 정답은 먼 층의 안개를 방의 값으로 셈해서 색이 다르다.
"""
import argparse
import contextlib
import io
import shutil
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bake as B  # noqa: E402

ROOMS = Path(__file__).resolve().parent / "rooms"
TRUE = "zz_truth"      # 정답을 구울 때 잠깐 쓰는 방의 이름
OFF = 13.0             # 화면 밝기(0~255)가 이만큼 넘게 달라야 다르다고 본다
# 따로 구워 얹는 빛줄기까지 한 번에 넣은 방. 안개에 넣는 빛의 묶음만 다르다. 등 부품의 glow 는 16~128 을 쓴다
WHOLE = '''extends "res://tools/bake/rooms/%s.gd"

func setting() -> Dictionary:
	var out: Dictionary = super.setting()
	var lamps: int = int(out.get("fog_lights", 0xFFFF)) | 0xF0
	for e in super.beams():
		lamps |= int((e as Dictionary)["fog_lights"])
	return out.merged({"fog_lights": lamps}, true)
'''


def cams_of(plan: dict) -> list[tuple[float, float, float]]:
    """화면이 이어지게 방을 훑는 카메라 자리들. 낮은 가로 방은 요원이 바닥에 서 있을 때의 높이 하나로 본다."""
    if "seats" in plan:
        return B.stops(plan, 1240.0, 660.0)
    x0, x1, _, y1 = plan["view"][:4]
    return [(float(x), float(y1), 1.0) for x in np.linspace(x0, x1, max(1, round((x1 - x0) / 1240.0) + 1))]


def truth(a: argparse.Namespace, cams: list[tuple]) -> list[np.ndarray]:
    tails = (".gd", ".gd.uid", ".look.json", ".words.json")
    try:
        (ROOMS / f"{TRUE}.gd").write_text(WHOLE % a.room, encoding="utf-8", newline="\n")
        for tail in tails[2:]:
            if (ROOMS / f"{a.room}{tail}").exists():
                shutil.copy(ROOMS / f"{a.room}{tail}", ROOMS / f"{TRUE}{tail}")
        b = argparse.Namespace(**{**vars(a), "room": TRUE})
        if B.shoot(b, ["truth"], cams):
            return []
        look = B.look_of(TRUE)
        return [cv2.resize(B.truth_pic(B.raw_dir(b), i, look)[0], (1280, 720), interpolation=cv2.INTER_AREA) for i in range(len(cams))]
    finally:
        for tail in tails:
            (ROOMS / f"{TRUE}{tail}").unlink(missing_ok=True)


def gray(img: np.ndarray) -> np.ndarray:
    return cv2.GaussianBlur((np.clip(img, 0, 1) * 255) @ np.array([0.299, 0.587, 0.114], np.float32), (0, 0), 1.6)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("room")
    ap.add_argument("out", help="그림을 둘 폴더")
    ap.add_argument("--cam", default="", help="카메라 가운데 x,y. 세미콜론으로 여러 자리. 적지 않으면 방 전체를 훑는다")
    ap.add_argument("--top", type=int, default=10, help="표에 담을 자리의 수")
    ap.add_argument("--raw")
    ap.add_argument("--spp", type=float, default=0.6)
    ap.add_argument("--timeout", type=int, default=600)
    a = ap.parse_args()
    d = B.raw_dir(a)
    said = io.StringIO()
    with contextlib.redirect_stdout(said):
        parts, plan = B.develop(d, a.room, [])
        order = B.lay(parts, plan)
    print("\n".join([ln for ln in said.getvalue().splitlines() if "[lay]" in ln][:6]))
    near = [q for q in order if q.part.zone not in B.AWAY]
    cams = B.cams_of(a.cam, d) if a.cam else cams_of(plan)
    real = truth(a, cams)
    if not real:
        return 1
    found, pics = [], []
    for i, c in enumerate(cams):
        full = B.compose(order, c, 1.0)
        open_ = np.abs(full - B.compose(near, c, 1.0)).max(-1) > 1.5 / 255                # 먼 층이 비치는 자리
        diff = np.where(cv2.dilate(open_.astype(np.uint8), np.ones((5, 5), np.uint8)) > 0, 0.0, gray(full) - gray(real[i]))
        pics.append(full)
        for sign, name in ((-1, "어두움"), (1, "밝음")):
            _, _, stats, _ = cv2.connectedComponentsWithStats((diff * sign > OFF).astype(np.uint8), connectivity=8)
            found += [(int(s[4]), name, i, int(s[0]), int(s[1]), int(s[2]), int(s[3])) for s in stats[1:] if s[4] >= 60 and min(s[2], s[3]) >= 5]
    found.sort(reverse=True)
    print(f"[compare] {a.room}: 화면 {len(cams)}곳에서 다른 자리 {len(found)}개, 넓이 합 {sum(f[0] for f in found)}px²")
    w, h, z, cols = 176, 110, 2, 5
    top = found[:a.top]
    sheet = Image.new("RGB", (cols * (w * z + 6), max(1, -(-len(top) // cols)) * (h * z * 2 + 26)), (40, 90, 40))
    pen = ImageDraw.Draw(sheet)
    for n, (area, name, i, x, y, bw, bh) in enumerate(top):
        x0, y0 = min(max(x + bw // 2 - w // 2, 0), 1280 - w), min(max(y + bh // 2 - h // 2, 0), 720 - h)
        px, py = n % cols * (w * z + 6), n // cols * (h * z * 2 + 26)
        for k, img in enumerate((pics[i], real[i])):
            cell = np.clip(img[y0:y0 + h, x0:x0 + w] * 1.6, 0, 1)                         # 어두운 방이라 밝혀서 본다
            sheet.paste(Image.fromarray((cell * 255 + 0.5).astype(np.uint8)).resize((w * z, h * z), Image.LANCZOS), (px, py + 18 + k * (h * z + 3)))
        pen.text((px + 4, py + 3), f"{n}  cam {cams[i][0]:.0f},{cams[i][1]:.0f}  at {x},{y}  {bw}x{bh}", fill=(255, 255, 255))
        print(f"  {n:2d}  카메라 {cams[i][0]:.0f},{cams[i][1]:.0f} 의 화면 {x},{y} 에서 {bw}x{bh} 가 정답보다 {name} ({area}px²)")
    path = Path(a.out) / f"{a.room}_compare.jpg"
    path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(path, quality=90)
    print(f"[compare] {path}")
    return 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
