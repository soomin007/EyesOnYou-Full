"""스테이지가 쓰는 스크립트를 어떤 순서로 하나씩 읽을지 정해 scripts/StageLoader.gd 에 적는다.

    python tools/load_order.py            순서를 다시 적는다
    python tools/load_order.py --check    적힌 순서가 지금 스크립트와 맞는지만 본다(파일이 사라졌으면 실패)

남에게 기대지 않는 것부터 늘어놓아, 하나를 읽을 때 딸려 오는 양을 작게 만든다. 서로 물고 있는 묶음은 한 번에 읽힌다.
새 스크립트가 순서에 없어도 게임은 멀쩡하다. 그만큼 스테이지에 처음 들어갈 때 더 멈출 뿐이다.
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "scripts" / "StageLoader.gd"
START = "scripts/Stage.gd"
SMALL = 2500          # 이보다 작은 묶음은 다른 것이 읽힐 때 딸려 오게 둔다


def graph() -> tuple[dict[str, str], dict[str, set[str]]]:
    src: dict[str, str] = {}
    cls: dict[str, str] = {}
    for p in sorted((ROOT / "scripts").rglob("*.gd")):
        key = p.relative_to(ROOT).as_posix()
        text = re.sub(r"#.*", "", p.read_text(encoding="utf-8"))
        src[key] = text
        m = re.search(r"^class_name\s+(\w+)", text, re.M)
        if m:
            cls[m[1]] = key
    deps: dict[str, set[str]] = {}
    for key, text in src.items():
        bare = re.sub(r'"(?:[^"\\]|\\.)*"', '""', text)
        out = {cls[w] for w in set(re.findall(r"\b[A-Z]\w+\b", bare)) if w in cls}
        out |= {q for q in re.findall(r'(?:preload|load)\("res://(scripts/[^"]+\.gd)"\)', text) if q in src}
        deps[key] = out - {key}
    return src, deps


def groups(deps: dict[str, set[str]]) -> list[list[str]]:
    """서로 물고 있는 것끼리 묶어, 기대는 쪽이 뒤에 오게 늘어놓는다."""
    sys.setrecursionlimit(20000)
    idx: dict[str, int] = {}
    low: dict[str, int] = {}
    stack: list[str] = []
    on: set[str] = set()
    out: list[list[str]] = []

    def go(v: str) -> None:
        idx[v] = low[v] = len(idx)
        stack.append(v)
        on.add(v)
        for w in sorted(deps[v]):
            if w not in idx:
                go(w)
                low[v] = min(low[v], low[w])
            elif w in on:
                low[v] = min(low[v], idx[w])
        if low[v] == idx[v]:
            comp: list[str] = []
            while True:
                w = stack.pop()
                on.discard(w)
                comp.append(w)
                if w == v:
                    break
            out.append(comp)

    go(START)
    return out


def main() -> int:
    text = OUT.read_text(encoding="utf-8")
    if "--check" in sys.argv:
        gone = [p for p in re.findall(r'"(scripts/[^"]+\.gd)"', text) if not (ROOT / p).exists()]
        print("[load_order] 사라진 파일: " + ", ".join(gone) if gone else "[load_order] 맞음")
        return 1 if gone else 0
    src, deps = graph()
    rows = [max(g, key=lambda p: len(src[p])) for g in groups(deps) if sum(len(src[p]) for p in g) >= SMALL]
    body = "".join(f'\t"{p}",\n' for p in rows)
    new = re.sub(r"(const ORDER: Array = \[\n).*?(\n?\])", lambda m: m[1] + body + "]", text, count=1, flags=re.S)
    OUT.write_text(new, encoding="utf-8", newline="")
    print(f"[load_order] {len(rows)}개")
    return 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
