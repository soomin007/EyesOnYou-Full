"""그림체 재기. 요원, 적, 기계, 보스, 장치를 제자리에 세워 찍고, 그림마다 밝기와 색의 진하기와 잔무늬의 굵기를 재어 무리에서 튀는 것을 찾는다.

    python tools/style_check.py shoot <폴더>            사진을 찍는다(물건마다 있는 사진과 없는 사진. tools/UiShots.gd 의 style_family)
    python tools/style_check.py read <폴더> [--sheet 묶음.jpg]   사진을 읽어 표로 내고 기준을 벗어난 것을 짚는다
    두 명령에 --small 을 붙이면 보석과 폭탄과 총알처럼 작은 것을 찍어 묶음만 만든다
    python tools/style_check.py rooms <폴더>            map_shots.py run 으로 찍은 방 사진들의 값을 낸다(배경의 기준)

두 장의 차이로 물건의 윤곽을 얻으므로, 값은 모두 게임 화면에 실제로 보이는 크기와 빛에서 잰 것이다. 스스로 빛나는 자리(등, 불꽃, 전기)와
윤곽의 가장자리는 빼고 겉면만 잰다. 바닥에 누운 그림자도 찍을 때 감춘다. 재는 것과 기준의 까닭은 docs/design/art_style.md 에 있다.
"""
from __future__ import annotations

import argparse
import subprocess
import sys
from pathlib import Path

import cv2
import numpy as np

ROOT = Path(__file__).resolve().parents[1]


def lab(img: np.ndarray) -> np.ndarray:
    return cv2.cvtColor(img.astype(np.float32) / 255.0, cv2.COLOR_BGR2LAB)      # L 0~100, a, b


def blur(x: np.ndarray, s: float, w: np.ndarray) -> np.ndarray:
    """물건 안쪽만으로 흐린다. 바깥의 배경이 번져 들어오지 않게 무게로 나눈다."""
    top = cv2.GaussianBlur(x * w, (0, 0), s)
    low = cv2.GaussianBlur(w, (0, 0), s)
    return top / np.maximum(low, 1e-4)


def measure(pic: np.ndarray, mask: np.ndarray) -> dict | None:
    """겉면의 값. grain 은 점 하나 굵기의 얼룩, wear 는 둘에서 다섯 점 굵기의 얼룩, form 은 큰 명암이다. 모두 제 밝기에 견준 세기다.
    loud 는 진한 색(채도 32 위)이 몸에서 차지하는 넓이(%)다. 스스로 빛나는 자리도 센다."""
    lb = lab(pic)
    li, a, b = lb[..., 0], lb[..., 1], lb[..., 2]
    ch = np.hypot(a, b)
    m = mask.astype(np.uint8)
    core = cv2.erode(m, np.ones((3, 3), np.uint8), iterations=2)
    hot = cv2.dilate(((li > 78) | ((ch > 38) & (li > 60))).astype(np.uint8), np.ones((3, 3), np.uint8), iterations=2)     # 스스로 빛나는 자리
    skin = (core > 0) & (hot == 0)
    if skin.sum() < 120:              # 드론이 가장 작다. 그림자를 빼고 재면 겉면이 200점 남짓이다
        return None
    w = skin.astype(np.float32)
    y = np.log(np.maximum(li, 1.0) + 6.0)
    g0, g1, g2, g3 = y, blur(y, 0.8, w), blur(y, 2.4, w), blur(y, 9.0, w)
    v = li[skin]
    return {"area": int(m.sum()), "dark": float(np.percentile(v, 5)), "mid": float(np.median(v)), "light": float(np.percentile(v, 95)),
            "chroma": float(ch[core > 0].mean()), "loud": float((ch[core > 0] > 32).mean() * 100),
            "grain": float((g0 - g1)[skin].std() * 100), "wear": float((g1 - g2)[skin].std() * 100), "form": float((g2 - g3)[skin].std() * 100)}


KEYS = ("dark", "mid", "light", "chroma", "loud", "grain", "wear", "form")
HEAD = {"dark": "어두운 쪽", "mid": "가운데", "light": "밝은 쪽", "chroma": "색", "loud": "진한 넓이", "grain": "잔점", "wear": "얼룩", "form": "명암"}


# 층마다의 테두리. 까닭은 docs/design/art_style.md 의 "세 층"에 있다.
# 사람만 한 것은 부품이 두어 점 크기라 저절로 자글거린다. 그래서 큰 기계와 테두리가 다르다.
SMALL = {"agent", "agent_back", "guard", "ace", "swarm", "robo", "robo_big", "sniper", "bomber", "shield", "caller", "grenadier", "drone", "turret"}
SIGNAL = {"lift"}                                                              # 신호로 쓰는 색이 넓은 것(안전 줄무늬)
LIMITS = {"사람만 한 것": {"grain": (10, 25), "wear": (13, 31), "loud": (0, 26)},
          "큰 기계": {"grain": (3, 14), "wear": (4, 18), "loud": (0, 16)}}
OPEN = {"lift"}                                                               # 그물 철판이라 잔점이 본디 많다


def layer(name: str) -> str:
    return "사람만 한 것" if name in SMALL else "큰 기계"


def strays(rows: list[tuple[str, dict]]) -> list[str]:
    out = []
    for name, r in rows:
        for k, (lo, hi) in LIMITS[layer(name)].items():
            if (k == "loud" and name in SIGNAL) or (k != "loud" and name in OPEN):
                continue
            if not lo <= r[k] <= hi:
                out.append(f"{name}: {HEAD[k]} {r[k]:.1f} ({layer(name)}은 {lo}~{hi})")
    return out


def pairs(folder: Path) -> list[tuple[str, np.ndarray, np.ndarray]]:
    out = []
    for f in sorted(folder.glob("style_*_a.png")):
        a, b = cv2.imread(str(f)), cv2.imread(str(f).replace("_a.png", "_b.png"))
        d = np.abs(a.astype(np.int16) - b.astype(np.int16)).max(axis=2)
        m = (d > 7).astype(np.uint8)
        m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
        m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
        out.append((f.name[6:-6], a, m))
    return out


def table(rows: list[tuple[str, dict]]) -> None:
    print("%-16s" % "" + "".join("%9s" % HEAD[k] for k in KEYS))
    for name, r in rows:
        print("%-16s" % name + "".join("%10.1f" % r[k] for k in KEYS))


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("what", choices=["shoot", "read", "rooms"])
    ap.add_argument("folder", type=Path)
    ap.add_argument("--sheet", type=Path)
    ap.add_argument("--small", action="store_true", help="보석, 폭탄, 총알, 방에 붙은 작은 장치를 찍거나 모은다(값은 재지 않는다)")
    a = ap.parse_args()
    if a.what == "shoot":
        return subprocess.call([sys.executable, str(ROOT / "tools/map_shots.py"), "run", str(a.folder), "--scene", "ui", "--only",
                                "style_small" if a.small else "style_family", "--shards", "1"])
    if a.what == "rooms":
        rows = []
        for f in sorted(a.folder.glob("*.png")):
            pic = cv2.imread(str(f))
            m = np.zeros(pic.shape[:2], np.uint8)
            m[90:-40, 20:-20] = 1
            r = measure(pic, m)
            if r:
                rows.append((f.stem[:16], r))
        table(rows)
        print("%-16s" % "가운데값" + "".join("%10.1f" % float(np.median([r[k] for _, r in rows])) for k in KEYS))
        return 0
    rows, cells = [], []
    for name, pic, m in pairs(a.folder):
        r = measure(pic, m)
        ys, xs = np.nonzero(m)
        if len(xs):
            cx, cy = int(np.median(xs)), int(np.median(ys))
            x0, y0 = max(0, min(pic.shape[1] - 200, cx - 100)), max(0, min(pic.shape[0] - 160, cy - 80))
            cells.append((name, pic[y0:y0 + 160, x0:x0 + 200]))
        if r:
            rows.append((name, r))
    odd = []
    if not a.small:
        table(rows)
        odd = strays(rows)
        print("\n".join("[style] 벗어남 " + o for o in odd) or "[style] 벗어난 것이 없다")
    if a.sheet:
        cols = 5
        h, w = 320, 400
        out = np.zeros((h * ((len(cells) + cols - 1) // cols), w * cols, 3), np.uint8)
        for i, (name, c) in enumerate(cells):
            big = cv2.resize(c, (w, h), interpolation=cv2.INTER_CUBIC)
            cv2.putText(big, name, (8, 22), cv2.FONT_HERSHEY_SIMPLEX, 0.6, (230, 230, 230), 1, cv2.LINE_AA)
            y, x = (i // cols) * h, (i % cols) * w
            out[y:y + h, x:x + w] = big
        cv2.imwrite(str(a.sheet), out, [cv2.IMWRITE_JPEG_QUALITY, 90])
    return 1 if odd else 0


if __name__ == "__main__":
    sys.exit(main())
