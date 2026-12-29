# 인물의 말과 시설의 안내판에 쓰는 점 글꼴 assets/fonts/say_dots.ttf 를 만들고, 빠진 글자가 없는지 본다.
#
#   python tools/say_font.py <Mona12-Bold.woff2>   게임에 쓰는 글자만 추려 새로 만든다
#   python tools/say_font.py --check               원문과 번역에 나오는 글자가 다 들어 있는지 본다
#
# 원본은 모나12 의 굵은 글씨다(https://github.com/MonadABXY/mona-font 의 web/Mona12-Bold.woff2, SIL OFL 1.1).
# 허가서가 "Mona" 라는 이름을 고친 글꼴에 쓰지 못하게 하므로, 추린 파일은 이름을 "EoY Say" 로 바꾼다. 저작권 줄은 그대로 둔다.
# woff2 를 그대로 싣지 않는 까닭: 글꼴 엔진이 크기마다 파일을 통째로 풀어서, 처음 뜨는 자막이 늦어지고 메모리도 많이 든다.
#
# 한글은 KS X 1001 의 2,350자와 게임에 나오는 글자를 모두 넣는다. 한자는 번역에 나오는 것만 넣으므로,
# 일본어나 중국어 번역에 새 한자가 들어가면 --check 가 짚어 준다. 그때 원본을 다시 받아 만든다.
import os
import subprocess
import sys
import types

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
OUT = os.path.join(ROOT, "assets", "fonts", "say_dots.ttf")
NAME = "EoY Say"
# 원본에 없는 글자. 이 아홉 자는 뒤에 세운 글꼴이 대신 그린다(scripts/state/Loc.gd).
LACK = set("奖帘执拖摇滚热紧缘")
BLANK = set("\n\t\r\u200b\u202f\u00a0 ")


def used():
    import i18n
    out = set()
    for lang in i18n.LANGS:
        for k, v in i18n.read_po(os.path.join(i18n.LOCALE, lang + ".po")).items():
            out |= set(k) | set(v)
    return out - BLANK


def wanted():
    out = {ord(c) for c in used()}
    for a in range(0xB0, 0xC9):            # KS X 1001 의 한글
        for b in range(0xA1, 0xFF):
            out.add(ord(bytes((a, b)).decode("euc_kr")))
    for lo, hi in ((0x20, 0x7F), (0xA0, 0x180), (0x400, 0x460), (0x2010, 0x2040), (0x2190, 0x219A), (0x3000, 0x3040), (0x3041, 0x3100), (0xFF01, 0xFF61)):
        out |= set(range(lo, hi))
    return out


def _node_brotli():
    # brotli 모듈이 없으면 압축을 푸는 일만 Node 에 맡긴다.
    js = "const z=require('zlib');const c=[];process.stdin.on('data',d=>c.push(d)).on('end',()=>process.stdout.write(z.brotliDecompressSync(Buffer.concat(c))))"
    m = types.ModuleType("brotli")
    m.decompress = lambda d: subprocess.run(["node", "-e", js], input=bytes(d), stdout=subprocess.PIPE, check=True).stdout
    sys.modules["brotli"] = m


# 쌍지읒은 원본이 윗줄을 하나로 이어 그려서 '위쪽'이 '위족'으로 읽힌다(2026-12-29 지적). 윗줄을 두 개로 나눈다.
TOPS = {5: "##.##", 7: "###.###", 9: "####.####", 10: "####..####"}


def _dots(g, unit):
    """점으로만 그린 글자를 칸으로 읽는다. 돌려주는 것은 채운 칸 {(가로, 세로)} 이고 세로는 위로 갈수록 크다."""
    ends = [0] + [e + 1 for e in g.endPtsOfContours]
    walls = []
    for a, b in zip(ends, ends[1:]):
        pts = list(g.coordinates[a:b])
        walls += [(p, q) for p, q in zip(pts, pts[1:] + pts[:1]) if p[0] == q[0]]
    out = set()
    for y in range(g.yMin // unit, g.yMax // unit):
        at = (y + 0.5) * unit
        for x in range(g.xMin // unit, g.xMax // unit):
            if sum((1 if q[1] > p[1] else -1) for p, q in walls if p[0] > (x + 0.5) * unit and min(p[1], q[1]) < at < max(p[1], q[1])):
                out.add((x, y))
    return out


def _outline(cells, unit):
    """채운 칸들의 테두리. 칸마다 따로 그리면 크기가 맞지 않을 때 칸 사이에 실금이 보인다."""
    from fontTools.pens.ttGlyphPen import TTGlyphPen
    way = {}
    for x, y in cells:
        for no, a, b in (((x, y + 1), (x, y + 1), (x + 1, y + 1)), ((x + 1, y), (x + 1, y + 1), (x + 1, y)),
                         ((x, y - 1), (x + 1, y), (x, y)), ((x - 1, y), (x, y), (x, y + 1))):
            if no not in cells:
                way.setdefault(a, []).append(b)
    pen = TTGlyphPen(None)
    while way:
        start = min(way)
        at, d, line = start, None, [start]
        while True:
            nexts = way[at]
            turn = lambda b: 0 if d is None else (b[0] - at[0]) * d[1] - (b[1] - at[1]) * d[0]
            to = max(nexts, key=turn)              # 모서리끼리 닿은 칸은 오른쪽으로 꺾어 따로 두른다
            nexts.remove(to)
            if not nexts:
                del way[at]
            d, at = (to[0] - at[0], to[1] - at[1]), to
            if at == start:
                break
            line.append(at)
        keep = [p for i, p in enumerate(line) if (p[0] - line[i - 1][0], p[1] - line[i - 1][1]) != (line[(i + 1) % len(line)][0] - p[0], line[(i + 1) % len(line)][1] - p[1])]
        pen.moveTo((keep[0][0] * unit, keep[0][1] * unit))
        for p in keep[1:]:
            pen.lineTo((p[0] * unit, p[1] * unit))
        pen.closePath()
    return pen.glyph()


def part_tops(f):
    unit = f["head"].unitsPerEm // 12
    n = 0
    for code, name in f.getBestCmap().items():
        if not 0xC9DC <= code <= 0xCC27:       # 쌍지읒으로 시작하는 글자
            continue
        cells = _dots(f["glyf"][name], unit)
        top = max(y for _, y in cells)
        x0 = min(x for x, y in cells if y == top)
        run = next(k for k in range(1, 13) if (x0 + k, top) not in cells)
        if run in TOPS:
            cells -= {(x0 + k, top) for k, c in enumerate(TOPS[run]) if c == "."}
            g = _outline(cells, unit)
            f["glyf"][name] = g
            g.recalcBounds(f["glyf"])
            f["hmtx"][name] = (f["hmtx"][name][0], g.xMin)
            n += 1
    return n


def build(src):
    try:
        import brotli  # noqa: F401
    except ImportError:
        _node_brotli()
    from fontTools import subset
    opt = subset.Options()
    opt.layout_features = ["ccmp", "locl", "kern"]
    opt.name_IDs = ["*"]
    opt.notdef_outline = True
    opt.drop_tables += ["COLR", "CPAL"]
    opt.flavor = None
    f = subset.load_font(src, opt)
    have = set(f.getBestCmap())
    s = subset.Subsetter(opt)
    s.populate(unicodes=sorted(wanted() & have))
    s.subset(f)
    f.flavor = None
    print("윗줄을 나눈 글자", part_tops(f))
    plain = NAME.replace(" ", "")
    for r in f["name"].names:
        new = {1: NAME, 3: "1.0;EOY;" + plain, 4: NAME, 6: plain, 16: NAME, 18: NAME, 21: NAME, 25: plain}.get(r.nameID)
        if new:
            r.string = new
    f["name"].setName("Subset of Mona12 Bold, renamed for the game Eyes on You.", 10, 3, 1, 0x409)
    subset.save_font(f, OUT, opt)
    print("글자", len(f.getBestCmap()), "크기", os.path.getsize(OUT) // 1024, "KB")


def check():
    from fontTools.ttLib import TTFont
    f = TTFont(OUT, lazy=True)
    have = f.getBestCmap()
    lost = sorted(c for c in used() if ord(c) not in have and c not in LACK)
    named = [r.toUnicode() for r in f["name"].names if r.nameID in (1, 3, 4, 6, 16)]
    bad = bool(lost) or any("mona" in n.lower() for n in named)
    print("say_dots.ttf 글자 %d, 게임에 나오는데 없는 글자 %d %s, 이름 %s" % (len(have), len(lost), "".join(lost), named[0]))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    arg = [a for a in sys.argv[1:] if not a.startswith("--")]
    if arg:
        build(arg[0])
    elif "--check" not in sys.argv:
        print(__doc__ or open(__file__, encoding="utf-8").read().split("import os")[0])
        sys.exit(0)
    sys.exit(check())
