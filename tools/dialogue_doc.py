"""대사집을 코드에 맞춘다.

    python tools/dialogue_doc.py            브리핑과 지도 대사집(5절)의 방마다 있는 표를 코드와 영어판에서 다시 쓰고, 대사집 전체의 영어 칸을 영어판에 맞춘다
    python tools/dialogue_doc.py --check    대사집 전체에서 코드에 이미 없는 한국어 줄과 영어판과 다른 영어 칸을 찾아 알린다. 문서는 고치지 않는다

이름, 설명, 카드 속 한마디, 들어간 직후, 걸어가다가, 접속함과 이어받은 직후의 줄만 다시 쓴다. "화면"과 "케이블"의 설명, 그리고
그 밖의 자리에 나오는 줄(어두운 방의 무전, 열차 위의 말)은 손으로 적은 그대로 둔다. 대사집에 없는 방은 이름만 알려 준다.
"""
from __future__ import annotations

import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DOC = ROOT / "docs" / "dialogue" / "briefing_routes.md"
BOOKS = ("briefing_routes", "veil_ingame", "dark_rooms", "rival", "ui", "endings", "story_docs")
HIGH = "높음"
TOOK = {"gun": "포탑을", "beam": "탐조등을", "scan": "스캔 빔을", "lamps": "조명을", "steam": "증기를", "drip": "뜨거운 물을",
        "spark": "전기를", "weight": "화물 추를", "train": "열차를"}
CARD = [("이름", "", "name"), ("설명", "", "description"), ("카드 속 한마디", "", "veil_comment"), ("카드 속 한마디", HIGH, "veil_comment_warm"),
        ("들어간 직후", "", "entry_comment"), ("들어간 직후", HIGH, "entry_comment_warm"), ("들어간 직후", "다회차", "entry_comment_replay"),
        ("들어간 직후", "바로 앞이 높은 곳(감시탑, 외벽 옥상)", "entry_comment_high"), ("들어간 직후", "바로 앞이 높은 곳, 높음", "entry_comment_high_warm")]
SEEN = "접속함이 화면에 들어온 뒤"
AUTO = re.compile(r"^(이름|설명|카드 속 한마디|들어간 직후|걸어가다가(, \d번째 구역)?(, \?)?|접속함이 화면에 들어온 뒤|\S+( \S+)? 이어받은 직후)$")


def unquote(s: str) -> str:
    return "".join(json.loads(q) for q in re.findall(r'"(?:[^"\\]|\\.)*"', s))


def english() -> dict[str, str]:
    po = (ROOT / "locale" / "en.po").read_text(encoding="utf-8")
    pair = re.finditer(r'^msgid ((?:"(?:[^"\\]|\\.)*"\n?)+)msgstr ((?:"(?:[^"\\]|\\.)*"\n?)+)', po, re.M)
    return {unquote(m.group(1)): unquote(m.group(2)) for m in pair}


def plain(s: str) -> str:
    """줄바꿈과 강조 표시와 빈칸의 수를 지워, 두 글이 같은 말인지만 본다."""
    return re.sub(r"\s+", " ", re.sub(r"⏎|\\n|\n", " ", s).replace("[[", "").replace("]]", "").replace('\\"', '"')).strip()


def places() -> dict[str, dict]:
    run = subprocess.run([sys.executable, str(ROOT / "tools" / "hidden_desktop.py"), "--timeout", "120", "--", "--headless", "--path", str(ROOT),
                          "tools/dialogue_dump.tscn"], capture_output=True, encoding="utf-8", errors="replace")
    for ln in run.stdout.splitlines():
        if "[DIALOGUE] " in ln:
            return json.loads(ln.split("[DIALOGUE] ", 1)[1])
    sys.exit("[dialogue] 방의 말을 읽지 못했다\n" + run.stdout[-1500:])


def rows(place: dict) -> list[tuple[str, str, str]]:
    out = [(a, b, place[k]) for a, b, k in CARD if k in place]
    many = len(place["rooms"]) > 1
    for i, room in enumerate(place["rooms"], 1):
        for who, text, warm in room["lines"]:
            spot = "걸어가다가" + (f", {i}번째 구역" if many else "") + ("" if who == "veil" else ", ?")
            out.append((spot, "", text))
            if warm:
                out.append((spot, HIGH, warm))
    said = set()                    # 같은 말은 판마다가 아니라 처음 한 번만 한다. 표에도 한 번만 적는다
    for room in place["rooms"]:
        for what, hint, won in room["boxes"]:
            for spot, words in ((SEEN, hint), (f"{TOOK.get(what, what)} 이어받은 직후", won)):
                if words and words[0] not in said:
                    said.add(words[0])
                    out += [(spot, "", words[0]), (spot, HIGH, words[1])]
    return out


def cells(ln: str) -> list[str]:
    return [c.strip() for c in ln.strip().strip("|").split("|")]


def rewrite() -> int:
    raw = DOC.read_bytes()
    lines = raw.decode("utf-8").replace("\r\n", "\n").split("\n")
    book, en, lost, changed = places(), english(), [], []
    out: list[str] = []
    room, i, met = "", 0, set()
    while i < len(lines):
        ln = lines[i]
        m = re.match(r"#### .*\(`(route_\w+)`\)", ln)
        if ln.startswith("#"):
            room = m.group(1) if m else ""
        if room not in book or not ln.startswith("| 자리 | 조건 |") or room in met:
            out.append(ln)
            i += 1
            continue
        met.add(room)
        j = i + 2
        old = []
        while j < len(lines) and lines[j].startswith("|"):
            old.append(lines[j])
            j += 1
        hand = [o for o in old if not AUTO.match(cells(o)[0])]
        known = {plain(cells(o)[2]) for o in hand}
        new = []
        for spot, when, ko in rows(book[room]):
            if plain(ko) in known:                # 손으로 적은 줄이 더 자세한 자리를 말한다(폐쇄 지하철)
                continue
            if ko not in en and re.search("[가-힣]", ko):
                lost.append(f"{room} {ko}")
            new.append("| %s | %s | %s | %s |" % (spot, when, ko.replace("\n", "⏎"), en.get(ko, "" if re.search("[가-힣]", ko) else ko).replace("\n", "⏎")))
        new += hand
        if new != old:
            changed.append(room)
        out += lines[i:i + 2] + new
        i = j
    text = "\n".join(out)
    DOC.write_bytes((text.replace("\n", "\r\n") if b"\r\n" in raw else text).encode("utf-8"))
    print(f"[dialogue] 다시 쓴 방 {len(changed)}곳: {', '.join(changed) or '없음'}")
    for rid in sorted(set(book) - met):
        print(f"[dialogue] 대사집에 없는 방: {rid} {book[rid].get('name', '')}")
    for s in lost:
        print(f"[dialogue] 영어가 없는 말: {s}")
    print(f"[dialogue] 영어판에 맞춘 영어 칸 {len(english_cells(True))}개")
    return 0


def english_cells(write: bool) -> list[str]:
    """KO 와 EN 이 나란한 표마다 영어 칸이 영어판과 같은지 본다. write 면 영어판의 말로 고친다. 영어판에 없는 말(이미 영어인 글, 여러 줄을 묶은 설명)은 그대로 둔다."""
    book = {plain(k): v for k, v in english().items() if v}
    odd: list[str] = []
    for name in BOOKS:
        path = DOC.parent / f"{name}.md"
        raw = path.read_bytes()
        lines = raw.decode("utf-8").replace("\r\n", "\n").split("\n")
        ko = en = -1
        for i, ln in enumerate(lines):
            if ln.startswith("|---"):
                head = cells(lines[i - 1])
                ko, en = (head.index("KO"), head.index("EN")) if "KO" in head and "EN" in head else (-1, -1)
            elif not ln.startswith("|"):
                ko = -1
            elif ko >= 0 and len(cells(ln)) > max(ko, en):
                row = cells(ln)
                want = book.get(plain(row[ko]))
                if want is not None and plain(row[en]) != plain(want):
                    odd.append(f"{name}.md:{i + 1} {row[ko][:60]}")
                    row[en] = want.replace("\n", "⏎")
                    lines[i] = "| " + " | ".join(row) + " |"
        if write and odd:
            text = "\n".join(lines)
            path.write_bytes((text.replace("\n", "\r\n") if b"\r\n" in raw else text).encode("utf-8"))
    return odd


def said() -> set[str]:
    """코드의 따옴표 속에 있는 글 전부. 주석에 남은 옛말은 치지 않는다."""
    out: set[str] = set()
    for f in sorted((ROOT / "scripts").rglob("*.gd")):
        for m in re.finditer(r'("(?:[^"\\]|\\.)*")|#[^\n]*', f.read_text(encoding="utf-8")):
            if m.group(1) and re.search("[가-힣]", m.group(1)):
                out.add(plain(m.group(1)[1:-1]))
    return out


def check() -> int:
    code = said()
    bad = 0
    for name in BOOKS:
        room, at, before = "", -1, ""
        for i, ln in enumerate((DOC.parent / f"{name}.md").read_text(encoding="utf-8").splitlines(), 1):
            if ln.startswith("#"):
                room = ln.strip("# ")
            if ln.startswith("|---"):                     # 표의 머리에서 한국어 칸을 찾는다. 그 칸이 없는 표는 말이 아니다
                at = cells(before).index("KO") if "KO" in cells(before) else -1
            elif not ln.startswith("|"):
                at = -1
            elif at >= 0 and len(cells(ln)) > at:
                ko = cells(ln)[at]
                if re.search("[가-힣]", ko) and plain(ko) not in code:
                    bad += 1
                    print(f"{name}.md:{i} [{room}] {ko}")
            before = ln
    odd = english_cells(False)
    for o in odd:
        print("영어판과 다르다", o)
    print(f"[dialogue] 코드에 없는 줄 {bad}개, 영어판과 다른 영어 칸 {len(odd)}개")
    return 1 if bad or odd else 0


if __name__ == "__main__":
    sys.exit(check() if "--check" in sys.argv else rewrite())
