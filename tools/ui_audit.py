"""화면 사진에서 글자 대비를 재고, 제 칸을 넘친 글과 서로 겹친 글과 화면 밖으로 나간 판과 초점이 닿지 못하는 단추를 알린다.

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
    raw = [lum(p) for p in crop.getdata()]
    px = sorted(raw)
    if len(px) < 40:
        return None
    ground = px[len(px) // 2]
    want = lum([x * 255 for x in col[:3]])
    # 글보다 훨씬 넓은 칸(단추, 표의 이름 칸)에서는 글자의 몫이 작아 흐린 가장자리만 잡힌다. 글이 놓인 자리로 좁혀 잰다.
    far = [i for i, v in enumerate(raw) if (v - ground) * (1 if want >= ground else -1) > 0.35 * abs(want - ground)]
    if len(far) >= 12:
        w = crop.width
        xs = [i % w for i in far]
        x0, x1, y0, y1 = min(xs), max(xs) + 1, far[0] // w, far[-1] // w + 1
        px = sorted(v for y in range(y0, y1) for v in raw[y * w + x0:y * w + x1])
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
    spilt = {}
    under = {}
    gone = []
    read = 0
    blind = 0
    for path in sorted(glob.glob(os.path.join(out, "audit", "*.json"))):
        name = os.path.basename(path)[:-5]
        shot = os.path.join(out, name + ".png")
        if not os.path.exists(shot):
            continue
        with open(path, encoding="utf-8") as f:
            d = json.load(f)
        img = Image.open(shot).convert("RGB")
        for s in d["said"]:
            if s.get("over"):
                spilt.setdefault((s["t"].replace("\u2060", "")[:44], s["over"][2]), []).append((s["over"][0], s["over"][1], name, s["who"][-40:]))
            x, y, w, h = s["at"]
            box = (max(0, int(x)), max(0, int(y)), min(img.width, int(x + w)), min(img.height, int(y + h)))
            if box[2] - box[0] < 6 or box[3] - box[1] < 6:
                continue
            r = ratio(img, box, s["col"])
            if s.get("under") and r is not None:      # 다 가려진 글은 뒤에 깔린 창의 것이다
                under.setdefault((s["t"].replace("\u2060", "")[:44], s["under"][2]), []).append((s["under"][0], s["under"][1], name))
            read += r is not None
            blind += r is None
            least = 3.0 if s["px"] >= 24 else 4.5
            if r is not None and (r < least or "--all" in sys.argv):
                key = (s["t"].replace("\u2060", "")[:28], s["px"])
                if key not in seen or seen[key][0] > r:
                    seen[key] = (r, name, s["col"][3], s["who"][-46:])
        if d["lost"]:
            lost[name] = (d["reach"], d["seats"], d["lost"])
        for far, who in d.get("out", []):
            gone.append((far, name, who))
    # 재지 못한 글이 많으면 자리가 어긋난 것이다. 그때는 아래의 "낮은 글 0"을 믿지 않는다.
    print("대비를 잰 글 %d, 가려져 재지 못한 글 %d" % (read, blind))
    print("대비가 낮은 글 %d" % len(seen))
    for (t, px), (r, name, a, who) in sorted(seen.items(), key=lambda x: x[1][0]):
        print("  %.1f  %2dpx  a%.2f  %-20s %r  %s" % (r, px, a, name, t, who))
    print("제 칸을 넘친 글 %d" % len(spilt))
    for (t, frame), rows in sorted(spilt.items(), key=lambda x: -max(r[0] + r[1] for r in x[1])):
        x, y, name, who = max(rows)
        print("  가로 %5.1f  세로 %5.1f  %-14s %-20s 화면 %d  %r  %s" % (x, y, frame, name, len(rows), t, who))
    print("단추나 다른 글과 겹친 글 %d" % len(under))
    for (t, b), rows in sorted(under.items(), key=lambda x: -max(r[1] for r in x[1])):
        x, y, name = max(rows, key=lambda r: r[1])
        print("  가로 %5.1f  세로 %5.1f  %-20s 화면 %d  %r  상대 %r" % (x, y, name, len(rows), t, b))
    print("화면 밖으로 나간 판 %d" % len(gone))
    for far, name, who in sorted(gone, reverse=True):
        print("  %5.1f  %-20s %s" % (far, name, who[-70:]))
    print("초점이 닿지 못하는 단추가 있는 화면 %d" % len(lost))
    for name, (reach, seats, rows) in lost.items():
        print("  %s  닿음 %d / 단추 %d  %s" % (name, reach, seats, " | ".join(r[-60:] for r in rows[:5])))


if __name__ == "__main__":
    main()
