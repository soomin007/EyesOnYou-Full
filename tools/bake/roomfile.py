"""구운 그림을 방이나 인물 하나마다(장치는 판 하나마다) 파일 하나로 묶고, 묶은 것의 이름표(scripts/gfx/RoomList.gd)를 적는다.

    python tools/bake/roomfile.py list               assets/baked/ 의 .room 을 읽어 이름표를 다시 적는다(브랜치를 합친 뒤에 돌린다)
    python tools/bake/roomfile.py gather             actors/ 에 낱장으로 놓인 <이름>_a.webp, <이름>_b.webp 를 묶고 낱장을 지운다
    python tools/bake/roomfile.py check              이름표가 파일과 맞고 낱장이 남지 않았는지 본다
    python tools/bake/roomfile.py open <이름> <폴더>  묶은 파일을 풀어 그림을 꺼내 본다. 이름은 rooms/subway_0, actors/guard 꼴이다
    python tools/bake/roomfile.py mark <방 ...|all>  지금 배치의 지문을 그 방의 그림에 다시 적는다. 배치는 바뀌었지만 그림은 그대로 맞을 때만 쓴다

파일 짜임: "EOYR", 머리 길이(u32), 머리(JSON: files 이름 → [자리, 길이], plan 자리표, mips), 이어서 webp 그림들.
게임에서는 scripts/gfx/RoomPages.gd 가 읽는다. 웹에서는 쓸 때 하나씩 받으므로 파일 수를 줄이는 것이 중요하다(itch.io 는 1,000개까지).
"""
from __future__ import annotations

import json
import struct
import sys
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BAKED = ROOT / "assets" / "baked"
KINDS = ("actors", "acts", "devices", "rooms", "story")
TABLE = ROOT / "scripts" / "gfx" / "RoomList.gd"
LAYS = ROOT / "tools" / "bake" / "rooms"          # <방>.lay 에 그 그림을 구운 배치의 지문이 있다(scripts/gfx/RoomMark.gd)


def bundle(name: str, plan: dict, pages: dict[str, bytes], kind: str = "rooms", mips: bool = False) -> int:
    """pages 는 그림 이름 → webp. 같은 입력이면 같은 파일이 나온다. mips 는 줄여 그리는 그림(인물, 장치)에 켠다."""
    if kind == "rooms" and "quads" in plan:
        import calm                          # 배경을 가라앉히는 데 쓰는 작은 그림. calm 도 이 파일을 쓰므로 여기서 부른다

        calm.add(plan, pages)
    body = wrap(plan, pages, mips)
    (BAKED / kind).mkdir(parents=True, exist_ok=True)
    (BAKED / kind / f"{name}.room").write_bytes(body)
    write_table()
    return len(body)


def wrap(plan: dict, pages: dict[str, bytes], mips: bool = False) -> bytes:
    """묶은 파일의 내용. pck 에 드는 것(assets/title/)은 이름표에 적지 않으므로 이것만 쓴다"""
    files, blobs, at = {}, [], 0
    for page in sorted(pages):
        files[page] = [at, len(pages[page])]
        blobs.append(pages[page])
        at += len(pages[page])
    top: dict = {"files": files, "plan": plan}
    if mips:
        top["mips"] = True
    head = json.dumps(top, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    head += b" " * (-len(head) % 4)
    return b"EOYR" + struct.pack("<I", len(head)) + head + b"".join(blobs)


def read(name: str) -> tuple[dict, dict[str, bytes]]:
    b = (BAKED / f"{name}.room").read_bytes()
    if b[:4] != b"EOYR":
        raise ValueError(f"{name}: 묶은 파일이 아니다")
    n = struct.unpack("<I", b[4:8])[0]
    head = json.loads(b[8:8 + n])
    return head["plan"], {k: b[8 + n + a:8 + n + a + size] for k, (a, size) in head["files"].items()}


def loose() -> list[Path]:
    """actors/ 에 낱장으로 남은 첫째 그림들."""
    return sorted((BAKED / "actors").glob("*_a.webp"))


def gather() -> None:
    for first in loose():
        who = first.stem[:-2]
        parts = sorted(p for p in first.parent.glob(f"{who}_?.webp"))
        size = bundle(who, {}, {p.stem[-1]: p.read_bytes() for p in parts}, "actors", True)
        for p in parts:
            p.unlink()
            p.with_name(p.name + ".import").unlink(missing_ok=True)
        print(f"[rooms] actors/{who}: {len(parts)}장, {size / 1e6:.2f} MB")


def files() -> list[Path]:
    return [f for kind in KINDS for f in sorted((BAKED / kind).glob("*.room"))]


def table() -> str:
    rows = []
    for f in files():
        b = f.read_bytes()
        rows.append(f'\t"{f.parent.name}/{f.stem}": [{len(b)}, "{zlib.crc32(b):08x}"],\n')
    return ("class_name RoomList\n\n"
            "# 구운 그림 파일: 이름 → [파일 크기, 내용에서 뽑은 값]. 내용이 바뀌면 주소도 바뀌어 브라우저가 예전 파일을 쓰지 않는다.\n"
            "# tools/bake/roomfile.py 가 적는다. 손으로 고치지 않는다.\n"
            "const FILES: Dictionary = {\n" + "".join(rows) + "}\n\n"
            "# 방 이름 → 그 그림을 구운 배치의 지문(RoomMark). 지금 배치와 다르면 그 방은 예전 그림으로 나온다.\n"
            "const LAID: Dictionary = {\n" + "".join(f'\t"{f.stem}": {f.read_text(encoding="utf-8").strip()},\n' for f in sorted(LAYS.glob("*.lay"))
                                                   if (BAKED / "rooms" / f"{f.stem}.room").exists()) + "}\n")


def note(room: str, lay: int) -> None:
    (LAYS / f"{room}.lay").write_text(f"{lay}\n", encoding="utf-8", newline="\n")


def mark(rooms: list[str]) -> int:
    sys.path.insert(0, str(ROOT / "tools"))
    from map_shots import isolated_env, run_headless
    import tempfile

    with tempfile.TemporaryDirectory(prefix="marks_", ignore_cleanup_errors=True) as td:
        _rc, log = run_headless(["--path", str(ROOT), "--audio-driver", "Dummy", "tools/bake/marks.tscn"], isolated_env(Path(td), {}), 90)
    now = {ln.split()[1]: int(ln.split()[2]) for ln in log.splitlines() if ln.startswith("[MARK] ")}
    if not now:
        print(log[-1500:])
        return 1
    for room in now if rooms == ["all"] else rooms:
        if room not in now:
            print(f"[rooms] {room} 은 구운 방이 아니거나 맵 자료에 없다")
            continue
        note(room, now[room])
    write_table()
    print(f"[rooms] 지문 {len(list(LAYS.glob('*.lay')))}개")
    return 0


def write_table() -> None:
    TABLE.write_text(table(), encoding="utf-8", newline="\n")


def main() -> int:
    a = sys.argv[1:]
    if a == ["list"]:
        write_table()
        for kind in KINDS:
            some = [f.stat().st_size for f in files() if f.parent.name == kind]
            print(f"[rooms] {kind} {len(some)}개, {sum(some) / 1e6:.1f} MB")
        return 0
    if a == ["gather"]:
        gather()
        write_table()
        return 0
    if a == ["check"]:
        same = TABLE.read_text(encoding="utf-8").replace("\r\n", "\n") == table()
        print("[rooms] 이름표가 파일과 맞다" if same else "[rooms] 이름표가 파일과 다르다. python tools/bake/roomfile.py list 를 돌린다")
        if loose():
            print("[rooms] 묶지 않은 낱장이 있다: " + ", ".join(p.name for p in loose()) + ". python tools/bake/roomfile.py gather 를 돌린다")
        return 0 if same and not loose() else 1
    if len(a) > 1 and a[0] == "mark":
        return mark(a[1:])
    if len(a) == 3 and a[0] == "open":
        plan, pages = read(a[1])
        out = Path(a[2])
        out.mkdir(parents=True, exist_ok=True)
        for k, b in pages.items():
            (out / f"{k}.webp").write_bytes(b)
        (out / "plan.json").write_text(json.dumps(plan, ensure_ascii=False, indent=1), encoding="utf-8")
        print(f"[rooms] {len(pages)}장 -> {out}")
        return 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
