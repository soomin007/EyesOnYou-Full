"""대사집(docs/dialogue)을 게임에서 뽑아 쓴다.

    python tools/dialogue_doc.py            일곱 권을 다시 쓰고 차례(INDEX.md)의 글자열 수를 맞춘다
    python tools/dialogue_doc.py --check    게임과 다른 책이 있으면 알리고 실패로 끝낸다. 문서는 고치지 않는다

2026-12-28 전에는 책마다 표를 손으로 적었고, 대사를 고칠 때마다 옛 줄이 남았다. 지금은 손으로 적는 글이 없다.
한국어는 코드에서, 영어는 locale/en.po 에서, 어디에 뜨는 말인지는 그 스크립트의 머리말과 함수 이름에서 가져온다.
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import i18n  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs" / "dialogue"
MARK = ("<!-- 아래 표는 tools/dialogue_doc.py 가 쓴다 -->", "<!-- 여기까지 -->")

# 책마다 싣는 스크립트. 앞에서부터 보고 처음 맞는 책에 싣는다. 어디에도 맞지 않으면 화면 문구다.
BOOKS = [
    ("briefing_routes", "브리핑과 지도와 방에서 하는 말", r"VeilDialogue|RouteData|RouteMap|Briefing|maps/"),
    ("dark_rooms", "불 꺼진 방에서 하는 말", r"night/|stage/StageNight|stage/StageDark"),
    ("rival", "옛 VEIL 과 최종 보스", r"final/|stage/StageRivalMarks|StoryDialogue"),
    ("endings", "드라이브를 고르는 일과 결말", r"EndingResolver|EndingBook|Ending|Credits|DisposalChoiceOverlay|CoreTunnel"),
    ("story_docs", "문서와 숨은 방과 기록 재진입", r"ArcturusDocumentOverlay|stage/StageHiddenArchive|stage/StageSecrets|Reentry"),
    ("veil_ingame", "방에서 하는 무전", r"stage/|enemy/|cut/|boss/|BossSentinel|VeilSight"),
    ("ui", "화면의 문구", r""),
]
KEYS = {"name": "이름", "veil_comment": "지도의 한마디", "entry_comment": "들어간 직후", "entry_comment_replay": "들어간 직후, 다시 하는 판",
        "entry_comment_high": "들어간 직후, 높은 곳에서 내려왔을 때"}


def book_of(path: str) -> str:
    for name, _title, pat in BOOKS:
        if re.match(pat, path):
            return name
    return "ui"


def cell(s: str) -> str:
    return s.replace("|", "\\|").replace("\n", "<br>")


class Script:
    """스크립트 하나. 줄 번호로 그 말이 어느 상수나 라우트에 있는지 찾는다."""

    def __init__(self, path: str) -> None:
        self.rows = (ROOT / "scripts" / path).read_text(encoding="utf-8").split("\n")
        note = [r[1:].strip() for r in self.rows[:14] if r.startswith("#")]
        first = re.split(r"(?<=[.다])\s", note[0])[0] if note else ""
        self.about = "" if len(first) < 6 or "─" in first else first

    def up(self, line: int, pat: str) -> str:
        for i in range(line - 1, -1, -1):
            m = re.match(pat, self.rows[i])
            if m:
                return m.group(1)
        return ""

    def spot(self, x) -> str:
        row = self.rows[x.line - 1]
        if x.file.endswith("RouteData.gd"):
            key = re.search(r'"(\w+)":\s*"', row)
            if key and key.group(1) in KEYS:
                return KEYS[key.group(1)]
        old = '"rival"' in row or '"old"' in row
        where = x.func or self.up(x.line, r"(?:const|var|static var) (\w+)")
        return ("옛 VEIL, " if old else "") + "`%s`" % where


def write() -> dict[str, str]:
    en = i18n.read_po(str(ROOT / "locale" / "en.po"))
    names: dict[str, str] = {}
    pages: dict[str, dict[str, list[str]]] = {b[0]: {} for b in BOOKS}
    count = {b[0]: 0 for b in BOOKS}
    scripts: dict[str, Script] = {}
    for text, spots in i18n.catalog().items():
        x = spots[0]
        path = x.file.replace("\\", "/").removeprefix("scripts/")
        s = scripts.setdefault(path, Script(path))
        book = book_of(path)
        head = "`%s`" % path
        if path == "RouteData.gd":
            rid = s.up(x.line, r'\s*"id":\s*"(\w+)"')
            if rid:
                if '"name"' in s.rows[x.line - 1]:
                    names[rid] = text
                head = "@" + rid
        elif path.startswith("maps/") and x.func:
            head = "@route" + x.func
        pages[book].setdefault(head, []).append("| %s | %s | %s |" % (cell(text), cell(en.get(text, "")), s.spot(x)))
        count[book] += 1
    out: dict[str, str] = {}
    for name, title, _pat in BOOKS:
        text = ["# %s" % title, "", "게임에서 뽑은 것이다. 손으로 고치지 않는다(`python tools/dialogue_doc.py`).", ""]
        for head, rows in pages[name].items():
            if head.startswith("@"):
                rid = head[1:]
                near = next((r for r in sorted(names, key=len, reverse=True) if rid.startswith(r)), "")
                text += ["## %s%s" % (names.get(near, rid), "" if rid == near else ", `%s`" % rid.removeprefix("route")), ""]
            else:
                about = scripts[head.strip("`")].about
                text += ["## %s" % head, ""] + ([about, ""] if about else [])
            text += ["| 한국어 | English | 자리 |", "|---|---|---|"] + rows + [""]
        out[name + ".md"] = "\n".join(text).replace("\u2014", ",")
    table = ["| 책 | 실린 것 | 글자열 수 |", "|---|---|---|"] + ["| [%s.md](%s.md) | %s | %d |" % (n, n, t, count[n]) for n, t, _p in BOOKS]
    index = (DOCS / "INDEX.md").read_text(encoding="utf-8")
    a, z = index.index(MARK[0]) + len(MARK[0]), index.index(MARK[1])
    out["INDEX.md"] = index[:a] + "\n\n" + "\n".join(table) + "\n\n" + index[z:]
    return out


def main() -> int:
    stale = []
    for name, text in write().items():
        path = DOCS / name
        if path.exists() and path.read_text(encoding="utf-8") == text:
            continue
        stale.append(name)
        if "--check" not in sys.argv:
            path.write_text(text, encoding="utf-8", newline="\n")
    if "--check" in sys.argv:
        print("[dialogue] " + ("게임과 다른 책: " + ", ".join(stale) if stale else "모두 게임과 같다"))
        return 1 if stale else 0
    print("[dialogue] 다시 쓴 책: " + (", ".join(stale) if stale else "없음"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
