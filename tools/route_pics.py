"""맵 선택 화면에 거는 방 그림을 찍는다. 게임에서 도는 방을 글씨와 사람 없이 찍어 assets/routes/<길 이름>.webp 로 둔다.

    python tools/route_pics.py                       전부 다시 찍는다
    python tools/route_pics.py subway,sewers         적은 길만
    python tools/route_pics.py --sheet 묶음.jpg      찍지 않고 지금 있는 그림을 한 장에 모아 본다

방의 배치나 그림이 바뀌면 그 길만 다시 찍는다. 창은 보이지 않는 데스크톱에만 뜬다(tools/hidden_desktop.py).
"""

from __future__ import annotations

import argparse
import os
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image, ImageDraw

import map_shots as shots

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "routes"
SIZE = (752, 640)          # 화면에 놓는 크기의 두 배
QUALITY = 82
SHARDS = 3

# 길마다 화면 가운데에 둘 자리와 담을 폭(방의 좌표). 넷째 값은 몇째 방인가이고(0부터), 적지 않으면 첫 방이다. 그 길에만 있는 것이 한눈에 보이는 데를 고른다.
# 방의 길이를 바꾸면 같은 좌표가 다른 데를 비춘다. 그때는 여기도 함께 고치고 --sheet 로 모아 본다.
FRAMES = {
    "route_back_alley": (1501, 389, 640),
    "route_blackout": (2690, 372, 640),      # 등이 세 개만 켜진 모습. 켜진 데와 꺼진 데가 한 장에 담긴다(SHOT_RUN)
    "route_car_cover": (3098, 350, 640),
    "route_checkpoint": (1305, 360, 620),
    "route_collapse": (11703, 358, 620),
    "route_condenser": (1198, 340, 640),
    "route_control_corridor": (443, 457, 457),
    "route_cooling": (2364, 330, 600),
    "route_core_defense": (956, 502, 1139),
    "route_core_recovery": (623, 217, 560),
    "route_datacenter": (963, 305, 960),
    "route_demolition_zone": (948, 310, 600),
    "route_escape_conceal": (1984, 1179, 457),
    "route_escape_destroy": (310, 1810, 640, 2),
    "route_escape_extract": (3131, 373, 640, 3),
    "route_escape_leave": (3349, 533, 560),
    "route_escape": (3333, 410, 560),
    "route_freight_lift": (917, 380, 620),
    "route_gauntlet": (1231, 358, 640),
    "route_hidden": (2689, 380, 600),
    "route_holdout": (956, 386, 1049),
    "route_lab": (1089, 586, 536),
    "route_parking_lot": (1314, 490, 457),
    "route_perimeter": (1585, 405, 640),
    "route_pump_station": (3428, 350, 600),
    "route_relay_station": (337, 320, 640),
    "route_rooftops": (626, 2255, 640),
    "route_scanner_sweep": (3660, 370, 600),
    "route_server_hall": (818, 380, 640),
    "route_sewers": (1268, 450, 457),
    "route_substation": (1193, 335, 640),
    "route_subway": (585, 210, 640),
    "route_testing_grounds": (974, 330, 620),
    "route_training": (2110, 380, 620),      # 고르는 길은 아니다. 훈련장의 그림을 받는 동안 보인다(scripts/ui/WaitCover.gd)
    "route_ward": (657, 472, 457),
    "route_warehouse": (2093, 375, 640),
    "route_watchtower": (580, 1115, 680),
}


def _grade(im: Image.Image) -> Image.Image:
    """어두운 방도 작은 그림에서 알아볼 수 있게 가장 밝은 데를 끌어올린다. 색은 건드리지 않는다."""
    lum = im.convert("L")
    hist = lum.histogram()
    left, top = sum(hist) * 0.01, 255
    while top > 60 and sum(hist[top:]) < left:
        top -= 1
    gain = min(1.7, max(1.0, 205.0 / top))
    return im.point([min(255, round(255 * (min(1.0, v / 255 * gain)) ** 0.92)) for v in range(256)] * 3)


def _seg(name: str) -> int:
    return FRAMES[name][3] if len(FRAMES[name]) > 3 else 0


def shoot(names: list[str]) -> int:
    OUT.mkdir(parents=True, exist_ok=True)
    os.environ["UI_CLEAN"] = "1"      # 화면 위의 DEBUG 표시를 뺀다
    os.environ["SHOT_RUN"] = "3"      # 통신 두절 구역의 등은 셋만 켠다
    only = []
    for n in names:
        x, y, w = FRAMES[n][:3]
        only.append(f"{n}:{_seg(n)}@{x}:{y}:{720.0 / (w * SIZE[1] / SIZE[0]):.4f}")
    args = argparse.Namespace(only=",".join(only), frames=40, no_hud=True, no_actors=True, no_words=True, act=0, touch=False, night=False,
                              stand="", seams=False, cut=False, size="1920x1080", scene="map", timeout=280)
    bad = 0
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as td:
        raw = Path(td) / "raw"
        raw.mkdir()
        with ThreadPoolExecutor(SHARDS) as ex:
            for rc, log in ex.map(lambda i: shots._shard(i, SHARDS, args, raw, Path(td)), range(SHARDS)):
                if rc != 0:
                    print("[route_pics] rc", rc, log[-600:])
                    bad += 1
        for n in names:
            src = raw / f"{n}_s{_seg(n)}_0.png"
            if not src.exists():
                print("[route_pics] 못 찍음", n)
                bad += 1
                continue
            im = Image.open(src).convert("RGB")
            wide = round(im.height * SIZE[0] / SIZE[1])
            left = (im.width - wide) // 2
            _grade(im.crop((left, 0, left + wide, im.height)).resize(SIZE, Image.LANCZOS)).save(OUT / f"{n}.webp", quality=QUALITY, method=6)
    total = sum(p.stat().st_size for p in OUT.glob("*.webp"))
    print(f"[route_pics] {len(names)}장, 모두 {total // 1024} KB, 잘못 {bad}")
    return 1 if bad else 0


def sheet(path: Path) -> None:
    pics = sorted(OUT.glob("*.webp"))
    w, h, cols = 376, 320, 6
    rows = -(-len(pics) // cols)
    board = Image.new("RGB", (cols * w, rows * (h + 18)))
    pen = ImageDraw.Draw(board)
    for i, p in enumerate(pics):
        x, y = i % cols * w, i // cols * (h + 18)
        board.paste(Image.open(p).convert("RGB").resize((w, h), Image.LANCZOS), (x, y + 18))
        pen.text((x + 4, y + 3), p.stem, fill=(255, 255, 255))
    board.save(path, quality=84)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("names", nargs="?", default="")
    ap.add_argument("--sheet", default="")
    a = ap.parse_args()
    rc = 0
    if a.names or not a.sheet:
        names = [n if n.startswith("route_") else "route_" + n for n in a.names.split(",") if n] or list(FRAMES)
        rc = shoot(names)
    if a.sheet:
        sheet(Path(a.sheet))
    return rc


if __name__ == "__main__":
    sys.exit(main())
