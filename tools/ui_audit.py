"""화면 사진에서 글자 대비를 재고, 초점이 닿지 못하는 단추를 알린다.

  UI_AUDIT=1 python tools/map_shots.py run <폴더> --scene ui
  python tools/ui_audit.py <폴더> [--all]

글이 놓인 자리의 사진에서 바탕 밝기(가운데값)와 글자 밝기(가장 먼 끝)를 견준다. 24px 미만은 4.5 대 1, 그 이상은 3 대 1.
"""
import glob
import json
import os
import sys

from PIL import Image


def lum(c):
    v = [x / 255.0 for x in c[:3]]
    v = [x / 12.92 if x <= 0.03928 else ((x + 0.055) / 1.055) ** 2.4 for x in v]
    return 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2]


def ratio(img, box, col):
    crop = img.crop(box)
    px = sorted(lum(p) for p in crop.getdata())
    if len(px) < 40:
        return None
    ground = px[len(px) // 2]
    want = lum([x * 255 for x in col[:3]])
    ink = px[int(len(px) * 0.985)] if want >= ground else px[int(len(px) * 0.015)]
    # 위에 덮인 창이나 스크롤에 가려진 글은 제 색으로 보이지 않는다. 그런 자리는 재지 않는다.
    hope = want * col[3] + ground * (1.0 - col[3])
    if want >= ground and ink < hope * 0.55:
        return None
    a, b = max(ink, ground), min(ink, ground)
    return (a + 0.05) / (b + 0.05)


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    out = sys.argv[1]
    seen = {}
    lost = {}
    for path in sorted(glob.glob(os.path.join(out, "audit", "*.json"))):
        name = os.path.basename(path)[:-5]
        shot = os.path.join(out, name + ".png")
        if not os.path.exists(shot):
            continue
        with open(path, encoding="utf-8") as f:
            d = json.load(f)
        img = Image.open(shot).convert("RGB")
        k = img.width / d["size"][0]
        for s in d["said"]:
            x, y, w, h = [v * k for v in s["at"]]
            box = (max(0, int(x)), max(0, int(y)), min(img.width, int(x + w)), min(img.height, int(y + h)))
            if box[2] - box[0] < 6 or box[3] - box[1] < 6:
                continue
            r = ratio(img, box, s["col"])
            least = 3.0 if s["px"] >= 24 else 4.5
            if r is not None and (r < least or "--all" in sys.argv):
                key = (s["t"].replace("\u2060", "")[:28], s["px"])
                if key not in seen or seen[key][0] > r:
                    seen[key] = (r, name, s["col"][3], s["who"][-46:])
        if d["lost"]:
            lost[name] = (d["reach"], d["seats"], d["lost"])
    print("대비가 낮은 글 %d" % len(seen))
    for (t, px), (r, name, a, who) in sorted(seen.items(), key=lambda x: x[1][0]):
        print("  %.1f  %2dpx  a%.2f  %-20s %r  %s" % (r, px, a, name, t, who))
    print("초점이 닿지 못하는 단추가 있는 화면 %d" % len(lost))
    for name, (reach, seats, rows) in lost.items():
        print("  %s  닿음 %d / 단추 %d  %s" % (name, reach, seats, " | ".join(r[-60:] for r in rows[:5])))


if __name__ == "__main__":
    main()
