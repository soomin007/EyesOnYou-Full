# -*- coding: utf-8 -*-
"""번역 도구. 한국어 원문이 곧 열쇠다.

  python tools/i18n.py scan [--kind fmt|join|plain|skip] [--file 이름]   스크립트에서 한국어 문장을 찾아 보여 준다
  python tools/i18n.py pot                         locale/messages.pot 을 새로 만들고 locale/*.po 를 맞춘다
  python tools/i18n.py lint [en ja ...]            자리표시(%d), 꼬리표([b]), 줄바꿈, 빈 번역, 남은 한글, 글꼴에 없는 글자를 검사한다
  python tools/i18n.py todo <언어> <파일.json>      아직 비어 있는 문장만 뽑아 준다(번역자에게 넘길 것)
  python tools/i18n.py check <언어> <파일.json>     번역된 json 을 po 에 넣기 전에 검사한다
  python tools/i18n.py fill <언어> <파일.json>      번역된 {원문: 번역} 을 po 에 넣는다
  python tools/i18n.py pack                        게임이 읽는 묶음(locale/book.bin)을 .po 들로 다시 만든다
  python tools/i18n.py pseudo                      빠진 곳을 찾는 가짜 언어(locale/xx.po)를 만든다
  python tools/i18n.py fonts <일본어.ttf> <중국어.ttf>   쓰인 글자만 남긴 글꼴을 assets/fonts 에 만든다

po 를 손으로 고쳤으면 pack 을 돌려야 게임에 나온다(pot 과 fill 은 알아서 돌린다). 잊으면 lint 가 알려 준다.
형식 문자열은 코드에서 Loc.t("...") % 값 으로 쓴다. 라벨과 단추의 글은 엔진이 알아서 바꾼다.
"""
import glob
import fnmatch
import json
import os
import re
import sys
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LOCALE = os.path.join(ROOT, "locale")
HAN = re.compile("[\uac00-\ud7a3\u3131-\u318e]")
LANGS = ["en", "ja", "zh_CN", "es", "pt_BR", "fr", "de", "ru"]
PLURAL = {}
BOOK = os.path.join(LOCALE, "book.bin")
BAR = "\x1f"          # 묶음에서 문장과 문장을 가르는 글자. 원문과 번역에는 나오지 않는다

# 플레이어에게 보이지 않는 파일과 자리. 여기 있는 문장은 번역하지 않는다.
SKIP_FILES = set()
SKIP_CALLS = {"print", "prints", "printt", "printerr", "print_rich", "push_warning", "push_error", "assert", "printraw", "print_debug"}
RULES = os.path.join(ROOT, "tools", "i18n_rules.json")
if os.path.exists(RULES):
    with open(RULES, encoding="utf-8") as _f:
        _r = json.load(_f)
    SKIP_FILES = set(_r.get("skip_files", []))
else:
    _r = {}


def skipped(path):
    """파일 이름이나, 빗금이 든 것은 scripts 아래 경로의 무늬(gfx/rooms/*)로 견준다."""
    rel = os.path.relpath(path, os.path.join(ROOT, "scripts")).replace("\\", "/")
    return any(fnmatch.fnmatch(rel if "/" in s else os.path.basename(path), s) for s in SKIP_FILES)


SKIP_RANGES = _r.get("skip_ranges", {})     # {파일: [[시작 글귀, 끝 글귀], ...]}
SKIP_TEXT = set(_r.get("skip_text", []))
NOTES = _r.get("notes", {})                 # {파일: 번역자에게 줄 설명}

# ── GDScript 낱말 나누기 ─────────────────────────────────

ESC = {"n": "\n", "t": "\t", "r": "\r", '"': '"', "'": "'", "\\": "\\", "a": "\a", "b": "\b", "f": "\f", "v": "\v", "\n": ""}


def unescape(s):
    out = []
    i = 0
    while i < len(s):
        c = s[i]
        if c == "\\" and i + 1 < len(s):
            d = s[i + 1]
            if d == "u":
                out.append(chr(int(s[i + 2:i + 6], 16)))
                i += 6
                continue
            if d == "U":
                out.append(chr(int(s[i + 2:i + 8], 16)))
                i += 8
                continue
            out.append(ESC.get(d, d))
            i += 2
            continue
        out.append(c)
        i += 1
    return "".join(out)


def tokens(src):
    """(종류, 시작, 끝, 값) 목록. 종류: str, id, num, op, nl"""
    out = []
    i = 0
    n = len(src)
    while i < n:
        c = src[i]
        if c == "\n":
            out.append(("nl", i, i + 1, "\n"))
            i += 1
        elif c in " \t\r":
            i += 1
        elif c == "\\":
            i += 1
            while i < n and src[i] in " \t\r\n":     # 줄 잇기
                i += 1
        elif c == "#":
            while i < n and src[i] != "\n":
                i += 1
        elif c in "\"'" or (c in "&^r" and i + 1 < n and src[i + 1] in "\"'"):
            start = i
            pre = ""
            if c not in "\"'":
                pre = c
                i += 1
            q = src[i]
            if src[i:i + 3] == q * 3:
                j = src.index(q * 3, i + 3)
                body = src[i + 3:j]
                i = j + 3
            else:
                j = i + 1
                while src[j] != q:
                    j += 2 if src[j] == "\\" else 1
                body = src[i + 1:j]
                i = j + 1
            out.append(("str", start, i, (pre, body if pre == "r" else unescape(body))))
        elif c.isalpha() or c == "_" or ord(c) > 127:
            j = i + 1
            while j < n and (src[j].isalnum() or src[j] == "_"):
                j += 1
            out.append(("id", i, j, src[i:j]))
            i = j
        elif c.isdigit():
            j = i + 1
            while j < n and (src[j].isalnum() or src[j] in "._"):
                j += 1
            out.append(("num", i, j, src[i:j]))
            i = j
        else:
            two = src[i:i + 2]
            if two in ("==", "!=", "<=", ">=", "&&", "||", ":=", "->", "+=", "-=", "*=", "/=", "%=", "**", "<<", ">>"):
                out.append(("op", i, i + 2, two))
                i += 2
            else:
                out.append(("op", i, i + 1, c))
                i += 1
    return out


class Lit:
    __slots__ = ("file", "line", "start", "end", "text", "kind", "call", "func")

    def __init__(self, **k):
        for a, b in k.items():
            setattr(self, a, b)


def literals(path):
    """한 파일의 한국어 문장. 이어 붙인 글("가" + "나")은 하나로 합친다."""
    with open(path, encoding="utf-8", newline="") as f:
        src = f.read()
    tk = tokens(src)
    rel = os.path.relpath(path, ROOT).replace("\\", "/")
    base = os.path.basename(path)
    cuts = []
    for a, b in SKIP_RANGES.get(base, []):
        i = src.find(a)
        if i >= 0:
            j = src.find(b, i) if b else len(src)
            cuts.append((i, j if j >= 0 else len(src)))
    out = []
    stack = []            # 열린 괄호마다 바로 앞의 이름
    func = ""
    i = 0

    def near(k, step):
        k += step
        while 0 <= k < len(tk) and tk[k][0] == "nl" and stack:
            k += step
        return k

    while i < len(tk):
        kind, a, b, v = tk[i]
        if kind == "op" and v in "([{":
            p = tk[i - 1] if i else None
            stack.append(p[3] if v == "(" and p and p[0] == "id" else "")
        elif kind == "op" and v in ")]}":
            if stack:
                stack.pop()
        elif kind == "id" and v == "func":
            if i + 1 < len(tk) and tk[i + 1][0] == "id":
                func = tk[i + 1][3]
        elif kind == "str" and v[0] in ("", "r"):
            text = v[1]
            end = b
            j = i
            while True:                               # "가" + "나"
                k = near(j, 1)
                if k < len(tk) and tk[k][0] == "op" and tk[k][3] == "+":
                    m = near(k, 1)
                    if m < len(tk) and tk[m][0] == "str" and tk[m][3][0] == "":
                        text += tk[m][3][1]
                        end = tk[m][2]
                        j = m
                        continue
                break
            if HAN.search(text) and not any(x <= a < y for x, y in cuts):
                prv = near(i, -1)
                nxt = near(j, 1)
                pv = tk[prv][3] if prv >= 0 and tk[prv][0] in ("op", "id") else ""
                nv = tk[nxt][3] if nxt < len(tk) and tk[nxt][0] in ("op", "id") else ""
                what = "plain"
                if nv == "%":
                    what = "fmt"
                elif pv == "+" or nv == "+":
                    what = "join"
                elif pv in ("==", "!=", "in") or nv in ("==", "!=", "in"):
                    what = "cmp"
                elif nv == ":" and pv in ("{", ","):
                    what = "key"
                call = next((s for s in reversed(stack) if s), "")
                if any(s in SKIP_CALLS for s in stack):
                    what = "skip"
                out.append(Lit(file=rel, line=src.count("\n", 0, a) + 1, start=a, end=end, text=text, kind=what, call=call, func=func))
            i = j
        i += 1
    return out


def scan(all_files=False):
    out = []
    for path in sorted(glob.glob(os.path.join(ROOT, "scripts", "**", "*.gd"), recursive=True)):
        if not all_files and skipped(path):
            continue
        out += literals(path)
    for path in sorted(glob.glob(os.path.join(ROOT, "scenes", "**", "*.tscn"), recursive=True)):
        with open(path, encoding="utf-8") as f:
            src = f.read()
        for m in re.finditer(r'^(text|placeholder_text|tooltip_text) = "((?:[^"\\]|\\.)*)"', src, re.M):
            t = unescape(m.group(2))
            if HAN.search(t):
                out.append(Lit(file=os.path.relpath(path, ROOT).replace("\\", "/"), line=src.count("\n", 0, m.start()) + 1, start=0, end=0, text=t, kind="plain", call="", func=""))
    return out


def catalog():
    """번역할 문장 {원문: [자리들]}, 나온 차례대로."""
    out = {}
    for x in scan():
        if x.kind in ("skip", "cmp") or x.text in SKIP_TEXT:
            continue
        out.setdefault(x.text, []).append(x)
    return out


# ── PO 읽고 쓰기 ──────────────────────────────────────────

def q(s):
    s = s.replace("\\", "\\\\").replace('"', '\\"').replace("\t", "\\t").replace("\r", "\\r")
    if "\n" not in s:
        return '"%s"' % s
    parts = s.split("\n")
    rows = ['"%s\\n"' % p for p in parts[:-1]] + (['"%s"' % parts[-1]] if parts[-1] else [])
    return '""\n' + "\n".join(rows)


def read_po(path):
    """{원문: 번역}. 지운 문장(#~)은 읽지 않는다."""
    out = {}
    if not os.path.exists(path):
        return out
    key = val = None
    cur = None
    fuzzy = False
    with open(path, encoding="utf-8") as f:
        rows = f.read().split("\n")
    for row in rows + [""]:
        if row.startswith("#~"):
            continue
        if row.startswith("msgid "):
            key, cur = unescape(row[7:-1]), "k"
        elif row.startswith("msgstr "):
            val, cur = unescape(row[8:-1]).replace(ZW, ""), "v"
        elif row.startswith('"') and cur:
            if cur == "k":
                key += unescape(row[1:-1])
            else:
                val += unescape(row[1:-1]).replace(ZW, "")
        elif row.strip() == "" or row.startswith("#"):
            if key is not None and val is not None:
                if key:
                    out[key] = val
                key = val = cur = None
    return out


# 웹 빌드에는 일본어와 중국어의 줄바꿈 사전이 없어 띄어쓰기가 없는 글은 끝까지 한 줄로 간다.
# 줄을 나눠도 되는 자리마다 폭 없는 빈칸(U+200B)을 넣어 둔다. 읽을 때(read_po)는 다시 걷어 낸다.
ZW = "\u200b"
WIDE = re.compile(r"[\u3040-\u30ff\u3400-\u9fff\uff01-\uff60\u3001-\u303f]")
NO_HEAD = set("、。，．・：；？！）］｝」』】〉》〕ーゝゞ々ぁぃぅぇぉっゃゅょゎァィゥェォッャュョヮヵヶ…‥～%％+＋)]},.!?:;'\"”’")
NO_TAIL = set("（［｛「『【〈《〔([{“‘")


def _may_break(c, n):
    return (WIDE.match(c) or WIDE.match(n)) and n not in NO_HEAD and c not in NO_TAIL and c not in " \n%" and n not in " \n"


def _kind(c):
    return "h" if "\u3041" <= c <= "\u309f" else "k" if "\u30a1" <= c <= "\u30ff" else "c" if "\u3400" <= c <= "\u9fff" else "a" if c.isascii() and c.isalpha() else ""


# 가타카나로만 이어진 이름은 이 낱말 앞에서 나눈다(ダブル/チャージ).
KATA_WORD = re.compile(r"(?<=[\u30a1-\u30ff]{3})(?=(?:チャージ|ショット|ダッシュ|ジャンプ|センター|サイズ))")


def _seams(s):
    """한자와 가타카나가 만나는 곳. 한 글자짜리 한자(ボス戦)는 이름처럼 짧은 글에서만 떼어 낸다."""
    name = len(s) <= 10 and not any(_kind(c) == "h" for c in s)
    runs = []
    for i, c in enumerate(s):
        if runs and runs[-1][0] == _kind(c):
            runs[-1][2] = i
        else:
            runs.append([_kind(c), i, i])
    out = {m.start() - 1 for m in KATA_WORD.finditer(s)}
    for a, b in zip(runs, runs[1:]):
        if a[0] + b[0] in ("kc", "ck", "ak") and (name or all(r[0] != "c" or r[2] > r[1] for r in (a, b))):
            out.add(a[2])
    return {i for i in out if _may_break(s[i], s[i + 1])}


def soft_breaks(s, lang):
    """중국어는 글자 사이마다, 일본어는 낱말 가운데에서 꺾이지 않게 히라가나나 문장부호가 끝나는 곳에서만 나눈다."""
    cut = set()
    for i in range(len(s) - 1):
        c, n = s[i], s[i + 1]
        if not _may_break(c, n):
            continue
        if lang != "ja" or c in "、。！？」』）" or ("\u3041" <= c <= "\u309f" and not "\u3041" <= n <= "\u309f"):
            cut.add(i)
    if lang == "ja":      # 끊을 곳 없이 길게 이어지는 토막은 어디서든 나눌 수 있게 한다
        cut |= _seams(s) | {m.start() - 1 for m in re.finditer(r"(?<=[\u3041-\u309f])(?=ください)", s)}
        last = -1
        for i in sorted(cut) + [len(s) - 1]:
            if i - last > 14:
                cut |= {k for k in range(last + 1, i) if _may_break(s[k], s[k + 1])}
            last = i
    return "".join(c + (ZW if i in cut else "") for i, c in enumerate(s))


def write_po(path, lang, cat, tr):
    head = {
        "Project-Id-Version": "Eyes on You",
        "Language": lang,
        "MIME-Version": "1.0",
        "Content-Type": "text/plain; charset=UTF-8",
        "Content-Transfer-Encoding": "8bit",
    }
    out = ['msgid ""', 'msgstr ""'] + ['"%s: %s\\n"' % kv for kv in head.items()] + [""]
    for text, where in cat.items():
        spots = []
        for x in where:
            s = "%s:%d" % (x.file.replace("scripts/", ""), x.line)
            if s not in spots:
                spots.append(s)
        note = NOTES.get(os.path.basename(where[0].file), "")
        if note:
            out.append("#. " + note)
        out.append("#: " + " ".join(spots[:4]))
        out.append("msgid " + q(text))
        out.append("msgstr " + q(soft_breaks(tr.get(text, ""), lang) if lang in ("ja", "zh_CN") else tr.get(text, "")))
        out.append("")
    gone = {k: v for k, v in tr.items() if k not in cat and v}
    for k, v in gone.items():
        for row in ("msgid " + q(k) + "\nmsgstr " + q(v)).split("\n"):
            out.append("#~ " + row)
        out.append("")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(out))
    return len(gone)


# ── 검사 ──────────────────────────────────────────────────

FMT = re.compile(r"%(?:%|[-+0# ]*\d*(?:\.\d+)?[sdfcxXov])")
TAG = re.compile(r"\[/?[a-z_]+(?:=[^\]]*)?\]")
HINT = re.compile(r"\S : \S")


def faults(src, dst):
    out = []
    a = [m for m in FMT.findall(src) if m != "%%"]
    b = [m for m in FMT.findall(dst) if m != "%%"]
    if not a:
        # 끼울 자리가 없는 글의 "40% faster", "30 % de plus" 는 퍼센트일 뿐이다.
        b = [m for m in b if " " not in m]
    if a != b:
        out.append("자리표시 %s -> %s" % (a, b))
    if a and src.count("%%") != dst.count("%%"):
        out.append("%% 개수")
    if sorted(TAG.findall(src)) != sorted(TAG.findall(dst)):
        out.append("꼬리표 %s -> %s" % (TAG.findall(src), TAG.findall(dst)))
    if HAN.search(dst):
        out.append("한글이 남음")
    if src.startswith("\n") != dst.startswith("\n") or src.endswith("\n") != dst.endswith("\n"):
        out.append("앞뒤 줄바꿈")
    if (src[:1] == " ") != (dst[:1] == " ") or (src[-1:] == " ") != (dst[-1:] == " "):
        out.append("앞뒤 빈칸")
    if "\u2014" in dst:
        out.append("긴 줄표")
    if src.count("\n") != dst.count("\n"):
        out.append("줄 수 %d -> %d" % (src.count("\n") + 1, dst.count("\n") + 1))
    if src.count("[[") != dst.count("[[") or src.count("]]") != dst.count("]]"):
        out.append("[[ ]] 개수")
    if src.count("|") != dst.count("|"):
        out.append("| 개수")
    if HINT.search(src) and len(HINT.findall(src)) != len(HINT.findall(dst)):
        out.append("조작 안내의 '키 : 하는 일' 꼴")
    if re.search(r"\S   \S", src) and len(re.findall(r"\S   (?=\S)", src)) != len(re.findall(r"\S   (?=\S)", dst)):
        out.append("항목 사이 빈칸 셋")
    return out


def keyword_faults(cat, tr):
    """| 로 나뉜 낱말은 같은 파일의 번역문 어딘가에 똑같은 꼴로 나와야 굵게 칠해진다."""
    out = []
    for k, where in cat.items():
        v = tr.get(k, "")
        if "|" not in k or not v:
            continue
        body = " ".join(tr.get(o, "") for o, w in cat.items() if o != k and any(x.file.endswith("BestiaryData.gd") for x in w))
        lost = [w for w in v.split("|") if w and w not in body]
        if lost:
            out.append((k, v, ["설명에 없는 낱말 %s" % lost]))
    return out


# 일본어와 중국어 글꼴에는 번역에 쓰인 글자만 담겨 있다(fonts). 거기 없는 글자는 PC 에서는 운영체제의 글꼴로 나와 티가 나지 않지만,
# 웹에는 빌릴 글꼴이 없다.
DRAWN = set()


def undrawn(lang, v):
    if lang not in ("ja", "zh_CN"):
        return []
    if not DRAWN:
        try:
            from fontTools.ttLib import TTFont
        except ImportError:
            return []
        for name in ("Pretendard-Regular.otf", "han_ja.ttf", "han_zh.ttf"):
            DRAWN.update(TTFont(os.path.join(ROOT, "assets", "fonts", name), lazy=True).getBestCmap())
    lost = sorted({c for c in v if ord(c) > 32 and c != ZW and ord(c) not in DRAWN})
    return ["글꼴에 없는 글자 " + "".join(lost)] if lost else []


def lint(langs, given=None):
    cat = catalog()
    bad = 0
    for lang in langs:
        tr = given if given is not None else read_po(os.path.join(LOCALE, lang + ".po"))
        empty = [k for k in cat if not tr.get(k)]
        rows = []
        longer = []
        for k in cat:
            v = tr.get(k)
            if not v:
                continue
            f = faults(k, v) + undrawn(lang, v)
            if f:
                rows.append((k, v, f))
            wide = max(len(r) for r in v.split("\n"))
            base = max(sum(1.75 if HAN.match(c) else 1.0 for c in r) for r in k.split("\n"))
            if base >= 4 and wide > base * 1.9 and wide - base > 10:
                longer.append((k, v))
        rows += keyword_faults(cat, tr)
        print("[%s] 문장 %d, 빈 번역 %d, 잘못 %d, 많이 길어짐 %d" % (lang, len(cat), len(empty), len(rows), len(longer)))
        for k, v, f in rows[:60]:
            print("   잘못 | %s | %r -> %r" % (", ".join(f), k[:70], v[:90]))
        for k in empty[:8]:
            print("   빔   | %r" % k[:90])
        if "--long" in sys.argv:
            for k, v in longer:
                print("   김   | %r -> %r" % (k[:70], v[:110]))
        bad += len(rows) + len(empty)
    return bad


# ── 게임이 읽는 묶음 ─────────────────────────────────────────
# .po 는 언어마다 한국어 원문과 자리 주석을 되풀이해서 여덟 개가 2.9MB 이다. 웹에서는 첫 화면을 보기 전에 모두 내려받아야 하므로,
# 원문은 한 번만 적고 번역은 같은 차례로 늘어놓아 눌러 담는다. 읽는 쪽은 scripts/state/Loc.gd 이다.
# 짜임: {"ko": [자리, 누른 크기, 푼 크기], "en": [...]} 한 줄, 그 뒤에 zlib 으로 누른 덩이들.

def pages():
    tr = {lang: read_po(os.path.join(LOCALE, lang + ".po")) for lang in LANGS}
    keys = sorted(set().union(*tr.values()))
    out = {"ko": keys}
    for lang in LANGS:
        out[lang] = [soft_breaks(tr[lang].get(k, ""), lang) for k in keys]   # read_po 가 걷어 낸 줄바꿈 자리 표시를 도로 넣는다
    return out


def pack():
    head, body = {}, b""
    for code, rows in pages().items():
        assert not any(BAR in r for r in rows), "문장을 가르는 글자가 글에 들어 있다"
        raw = BAR.join(rows).encode("utf-8")
        z = zlib.compress(raw, 9)
        head[code] = [len(body), len(z), len(raw)]
        body += z
    with open(BOOK, "wb") as f:
        f.write(json.dumps(head).encode("ascii") + b"\n" + body)
    print("묶음", os.path.getsize(BOOK), "바이트")


def read_book():
    if not os.path.exists(BOOK):
        return {}
    with open(BOOK, "rb") as f:
        head = json.loads(f.readline())
        body = f.read()
    return {code: zlib.decompress(body[at:at + n]).decode("utf-8").split(BAR) for code, (at, n, _) in head.items()}


# ── 명령 ──────────────────────────────────────────────────

def main():
    sys.stdout.reconfigure(encoding="utf-8")
    arg = [a for a in sys.argv[1:] if not a.startswith("--")]
    cmd = arg[0] if arg else "help"
    if cmd == "scan":
        kind = sys.argv[sys.argv.index("--kind") + 1] if "--kind" in sys.argv else ""
        name = sys.argv[sys.argv.index("--file") + 1] if "--file" in sys.argv else ""
        n = {}
        for x in scan():
            n[x.kind] = n.get(x.kind, 0) + 1
            if (kind and x.kind != kind) or (name and name not in x.file):
                continue
            if kind or name:
                print("%s:%d [%s] %s(%s) %r" % (x.file, x.line, x.kind, x.func, x.call, x.text))
        print("합계", n, "서로 다른 문장", len(catalog()))
    elif cmd == "pot":
        os.makedirs(LOCALE, exist_ok=True)
        cat = catalog()
        write_po(os.path.join(LOCALE, "messages.pot"), "", cat, {})
        for lang in LANGS:
            p = os.path.join(LOCALE, lang + ".po")
            gone = write_po(p, lang, cat, read_po(p))
            print(lang, "빈 번역", sum(1 for k in cat if not read_po(p).get(k)), "지워진 문장", gone)
        print("문장", len(cat), "글자", sum(len(k) for k in cat))
        pack()
    elif cmd == "lint":
        bad = lint(arg[1:] or LANGS)
        if read_book() != pages():
            print("   묶음이 .po 와 다름 | python tools/i18n.py pack 을 돌려 locale/book.bin 을 새로 만든다")
            bad += 1
        sys.exit(1 if bad else 0)
    elif cmd == "todo":
        cat = catalog()
        tr = read_po(os.path.join(LOCALE, arg[1] + ".po"))
        en = read_po(os.path.join(LOCALE, "en.po")) if arg[1] != "en" else {}
        rows = []
        for k, v in cat.items():
            if tr.get(k):
                continue
            row = {"ko": k, "where": "%s:%d %s" % (v[0].file, v[0].line, v[0].func), "note": NOTES.get(os.path.basename(v[0].file), "")}
            if en.get(k):
                row["en"] = en[k]
            rows.append(row)
        with open(arg[2], "w", encoding="utf-8") as f:
            json.dump(rows, f, ensure_ascii=False, indent=1)
        print("남은 문장", len(rows))
    elif cmd == "check":
        with open(arg[2], encoding="utf-8") as f:
            new = json.load(f)
        if isinstance(new, list):
            new = {r["ko"]: r.get("tr", "") for r in new}
        cat = catalog()
        lost = [k for k in new if k not in cat]
        for k in lost[:10]:
            print("   원문에 없는 열쇠 | %r" % k[:90])
        sys.exit(1 if lint([arg[1]], new) or lost else 0)
    elif cmd == "fill":
        cat = catalog()
        p = os.path.join(LOCALE, arg[1] + ".po")
        tr = read_po(p)
        with open(arg[2], encoding="utf-8") as f:
            new = json.load(f)
        if isinstance(new, list):
            new = {r["ko"]: r.get("tr", "") for r in new}
        lost = [k for k in new if k not in cat]
        for k, v in new.items():
            if k in cat and v:
                tr[k] = v
        write_po(p, arg[1], cat, tr)
        print("넣음", len(new) - len(lost), "원문에 없는 열쇠", len(lost))
        for k in lost[:20]:
            print("   ", repr(k[:100]))
        pack()
    elif cmd == "pack":
        pack()
    elif cmd == "pseudo":
        cat = catalog()

        def fake(s):
            out = []
            for part in re.split(r"(%%|%[-+0# ]*\d*(?:\.\d+)?[sdfcxXov]|\[\[|\[/?[A-Za-z_]+(?:=[^\]]*)?\])", s):
                out.append(part if part[:1] in "%[" else HAN.sub("äöx", part))
            return "".join(out)
        os.makedirs(LOCALE, exist_ok=True)
        write_po(os.path.join(LOCALE, "xx.po"), "xx", cat, {k: fake(k) for k in cat})
        print("가짜 언어 문장", len(cat))
    elif cmd == "fonts":
        fonts(arg[1], arg[2])
    else:
        print(__doc__)


def fonts(ja, zh):
    from fontTools import subset
    from fontTools.ttLib import TTFont
    base = set(TTFont(os.path.join(ROOT, "assets", "fonts", "Pretendard-Regular.otf")).getBestCmap())
    lack = set()   # 일본어 글꼴에 없는 글자. 전각 문장부호가 그렇다. 중국어 글꼴에 담아 빌려 쓴다
    for lang, src, name in [("ja", ja, "han_ja.ttf"), ("zh_CN", zh, "han_zh.ttf")]:
        used = lack | set("".join(read_po(os.path.join(LOCALE, lang + ".po")).values()))
        used |= set("日本語简体中文、。，！？「」『』（）：；・～…")
        need = {ord(c) for c in used} - {c for c in base if not (0x3000 <= c < 0xa000 or 0xff00 <= c < 0xfff0)}
        have = set(TTFont(src).getBestCmap())
        opt = subset.Options()
        opt.layout_features = ["*"]
        opt.name_IDs = ["*"]
        opt.notdef_outline = True
        f = subset.load_font(src, opt)
        s = subset.Subsetter(opt)
        s.populate(unicodes=sorted(need & have))
        s.subset(f)
        lack = {chr(c) for c in need - have}
        out = os.path.join(ROOT, "assets", "fonts", name)
        subset.save_font(f, out, opt)
        print(lang, "글자", len(need & have), "없는 글자", "".join(chr(c) for c in sorted(need - have) if c > 32), "크기", os.path.getsize(out) // 1024, "KB")


if __name__ == "__main__":
    main()
