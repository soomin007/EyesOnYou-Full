"""스테이지가 쓰는 스크립트를 어떤 순서로 하나씩 읽을지 정해 scripts/StageLoader.gd 에 적는다.

    python tools/load_order.py            순서를 다시 적는다
    python tools/load_order.py --check    적힌 파일이 다 있는지, 서로 물고 있는 묶음이 커지지 않았는지,
                                          스테이지 앞에 뜨는 화면들이 스테이지의 스크립트까지 읽지 않는지 본다

남에게 기대지 않는 것부터 늘어놓아, 하나를 읽을 때 딸려 오는 양을 작게 만든다. 서로 물고 있는 묶음은 한 번에 읽힌다.
새 스크립트가 순서에 없어도 게임은 멀쩡하다. 그만큼 스테이지에 처음 들어갈 때 더 멈출 뿐이다.
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "scripts" / "StageLoader.gd"
START = "scripts/Stage.gd"
ALSO = ["scripts/cut/CutRoom.gd", "scripts/cut/CutLine.gd", "scripts/cut/CutDock.gd", "scripts/cut/CutMine.gd", "scripts/arms/HeldArm.gd"]      # Stage 가 경로로 읽는 것(StageHall, Arms.HELD). 첫 스테이지부터 쓰이므로 미리 읽어 둔다
SMALL = 2500          # 이보다 작은 묶음은 다른 것이 읽힐 때 딸려 오게 둔다
TIED = 36             # Stage 와 서로 물고 있어 한 번에 읽히는 스크립트의 수(지금 35개. 스테이지의 모듈이 하나 늘 때마다 하나씩 는다). 이보다 늘면 스테이지에 처음 들어갈 때 화면이 멈춘다
BEFORE = ["main", "title", "briefing", "route_map", "settings", "credits"]      # 스테이지보다 먼저 뜨는 화면. 여기서 Stage 를 읽으면 그 화면이 늦게 뜬다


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


def way_to_stage(deps: dict[str, set[str]], scene: str) -> list[str]:
    """이 화면을 열 때 Stage 까지 딸려 온다면, 이름으로 부른 차례를 돌려준다."""
    text = (ROOT / "scenes" / f"{scene}.tscn").read_text(encoding="utf-8")
    if scene == "main":
        text += (ROOT / "project.godot").read_text(encoding="utf-8")      # 게임을 켤 때 저절로 서는 것도 함께 읽힌다
    came: dict[str, str] = {p: "" for p in re.findall(r"res://(scripts/[^\"]+\.gd)", text)}
    todo = list(came)
    while todo:
        v = todo.pop(0)
        for w in sorted(deps.get(v, ())):
            if w not in came:
                came[w] = v
                todo.append(w)
    way: list[str] = []
    at = START if START in came else ""
    while at:
        way.insert(0, Path(at).stem)
        at = came[at]
    return way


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
    for p in ALSO:
        if p not in idx:
            go(p)
    return out


def rows_of(src: dict, deps: dict) -> list[str]:
    return [max(g, key=lambda p: len(src[p])) for g in groups(deps) if sum(len(src[p]) for p in g) >= SMALL]


def main() -> int:
    text = OUT.read_text(encoding="utf-8")
    if "--check" in sys.argv:
        listed = re.findall(r'"(scripts/[^"]+\.gd)"', text)
        src, deps = graph()
        gone = [p for p in listed if not (ROOT / p).exists()]
        if gone:
            print("[load_order] 사라진 파일: " + ", ".join(gone))
        lost = [p for p in rows_of(src, deps) if p not in listed]       # 새로 만든 스크립트. 빠져 있으면 방에 들어서는 순간에 한꺼번에 읽는다
        if lost:
            print("[load_order] 목록에 없는 스크립트: " + ", ".join(lost) + " (python tools/load_order.py 를 다시 돌린다)")
        if not gone and not lost:
            print("[load_order] 맞음")
        early = {s: way_to_stage(deps, s) for s in BEFORE}
        for scene, way in early.items():
            if way:
                # 이름 대신 load("res://...")로 그때 읽거나, 함께 쓰는 작은 것을 제 파일로 떼어 낸다
                print(f"[load_order] {scene} 화면이 스테이지의 스크립트까지 읽는다: " + ", ".join(way))
        big = max(groups(deps), key=len)
        if len(big) > TIED:
            # 그림이나 그림자처럼 밑에서 쓰이는 것이 Player 나 Stage 를 이름으로 부르면 그 위의 것까지 한 묶음이 된다. get("...")으로 읽으면 묶이지 않는다.
            print(f"[load_order] 서로 물고 있는 스크립트가 {len(big)}개로 늘었다(한도 {TIED}개): " + ", ".join(sorted(big)))
        return 1 if gone or lost or len(big) > TIED or any(early.values()) else 0
    src, deps = graph()
    rows = rows_of(src, deps)
    body = "".join(f'\t"{p}",\n' for p in rows)
    new = re.sub(r"(const ORDER: Array = \[\n).*?(\n?\])", lambda m: m[1] + body + "]", text, count=1, flags=re.S)
    OUT.write_text(new, encoding="utf-8", newline="")
    print(f"[load_order] {len(rows)}개")
    return 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
