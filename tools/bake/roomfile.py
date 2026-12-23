"""구운 방 하나를 파일 하나로 묶고, 묶은 방의 이름표(scripts/gfx/RoomList.gd)를 적는다.

    python tools/bake/roomfile.py list            assets/baked/rooms/ 를 읽어 이름표를 다시 적는다(브랜치를 합친 뒤에 돌린다)
    python tools/bake/roomfile.py check           이름표가 파일과 맞는지만 본다
    python tools/bake/roomfile.py open <방> <폴더>  묶은 파일을 풀어 그림을 꺼내 본다

파일 짜임: "EOYR", 머리 길이(u32), 머리(JSON: files 이름 → [자리, 길이], plan 자리표), 이어서 webp 그림들.
게임에서는 scripts/gfx/RoomPages.gd 가 읽는다. 웹에서는 방마다 하나씩 받으므로 파일 수를 줄이는 것이 중요하다(itch.io 는 1,000개까지).
"""
from __future__ import annotations

import json
import struct
import sys
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ROOMS = ROOT / "assets" / "baked" / "rooms"
TABLE = ROOT / "scripts" / "gfx" / "RoomList.gd"


def bundle(room: str, plan: dict, pages: dict[str, bytes]) -> int:
    """pages 는 그림 이름 → webp. 같은 입력이면 같은 파일이 나온다."""
    files, blobs, at = {}, [], 0
    for name in sorted(pages):
        files[name] = [at, len(pages[name])]
        blobs.append(pages[name])
        at += len(pages[name])
    head = json.dumps({"files": files, "plan": plan}, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    head += b" " * (-len(head) % 4)
    ROOMS.mkdir(parents=True, exist_ok=True)
    body = b"EOYR" + struct.pack("<I", len(head)) + head + b"".join(blobs)
    (ROOMS / f"{room}.room").write_bytes(body)
    write_table()
    return len(body)


def read(room: str) -> tuple[dict, dict[str, bytes]]:
    b = (ROOMS / f"{room}.room").read_bytes()
    if b[:4] != b"EOYR":
        raise ValueError(f"{room}: 방 파일이 아니다")
    n = struct.unpack("<I", b[4:8])[0]
    head = json.loads(b[8:8 + n])
    return head["plan"], {k: b[8 + n + a:8 + n + a + size] for k, (a, size) in head["files"].items()}


def table() -> str:
    rows = []
    for f in sorted(ROOMS.glob("*.room")):
        b = f.read_bytes()
        rows.append(f'\t"{f.stem}": [{len(b)}, "{zlib.crc32(b):08x}"],\n')
    return ("class_name RoomList\n\n"
            "# 구운 그림이 있는 방: 이름 → [파일 크기, 내용에서 뽑은 값]. 내용이 바뀌면 주소도 바뀌어 브라우저가 예전 파일을 쓰지 않는다.\n"
            "# tools/bake/roomfile.py 가 적는다. 손으로 고치지 않는다.\n"
            "const ROOMS: Dictionary = {\n" + "".join(rows) + "}\n")


def write_table() -> None:
    TABLE.write_text(table(), encoding="utf-8", newline="\n")


def main() -> int:
    a = sys.argv[1:]
    if a == ["list"]:
        write_table()
        print(f"[rooms] 방 {len(list(ROOMS.glob('*.room')))}개, {sum(f.stat().st_size for f in ROOMS.glob('*.room')) / 1e6:.1f} MB")
        return 0
    if a == ["check"]:
        same = TABLE.read_text(encoding="utf-8").replace("\r\n", "\n") == table()
        print("[rooms] 이름표가 파일과 맞다" if same else "[rooms] 이름표가 파일과 다르다. python tools/bake/roomfile.py list 를 돌린다")
        return 0 if same else 1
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
