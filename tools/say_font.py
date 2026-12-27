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
