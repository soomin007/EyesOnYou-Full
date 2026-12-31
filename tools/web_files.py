"""웹 빌드 옆에 배경음악과 구운 그림을 놓는다. 웹에서는 둘 다 pck 에 들어가지 않고 index.html 옆에서 쓸 때 하나씩 받아진다.

    python tools/web_files.py <빌드 폴더>             bgm/<곡 이름>.mp3 와 baked/<갈래>/<이름>.room 으로 복사
    python tools/web_files.py <빌드 폴더> --zip <파일>  복사한 뒤 itch.io 에 올릴 ZIP 까지 묶음(index.html 이 맨 위)
    python tools/web_files.py --check                 옮길 파일이 모두 있는지, 미리 컴파일하는 목록에서 빠진 셰이더가 없는지만 본다(tools/qa.py 의 lint 가 부른다)

곡 이름과 파일의 짝은 scripts/BgmPlayer.gd 의 TRACKS 에서, 구운 그림의 이름은 scripts/gfx/RoomList.gd 에서 읽는다.
받는 쪽은 scripts/WebMusic.gd 와 scripts/gfx/RoomPages.gd 이다. 배포 워크플로와 tools/web_check.py 가 부른다.
"""

import argparse
import re
import shutil
import subprocess
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def tracks() -> dict[str, Path]:
    src = (ROOT / "scripts" / "BgmPlayer.gd").read_text(encoding="utf-8")
    body = src[src.index("const TRACKS"):]
    body = body[:body.index("}")]
    return {k: ROOT / v for k, v in re.findall(r'"(\w+)":\s*"res://([^"]+)"', body)}


def baked() -> dict[str, Path]:
    src = (ROOT / "scripts" / "gfx" / "RoomList.gd").read_text(encoding="utf-8")
    src = src[src.index("const FILES"):]
    src = src[:src.index("\n}")]               # 그 밑의 LAID 도 방 이름을 열쇠로 쓴다
    return {k: ROOT / "assets" / "baked" / f"{k}.room" for k in re.findall(r'^\t"([\w/]+)":', src, re.M)}


def page() -> dict[str, Path]:
    """게임을 받는 동안 보이는 화면. export_presets.cfg 의 head_include 가 load/load.js 를 부른다. 달리는 요원(run)은 게임 속의 기다리는 화면과 함께 쓴다."""
    return {p.stem: p for p in [*sorted((ROOT / "assets" / "web").iterdir()), ROOT / "assets" / "ui" / "run.webp"] if p.suffix in (".js", ".webp")}


def shut_out(files: list[Path]) -> list[str]:
    """.gitignore 에 걸려 저장소에 올라가지 않는 파일. 내 컴퓨터에는 있어서 내 빌드는 멀쩡하고 배포한 것에만 빠진다."""
    names = "\n".join(p.relative_to(ROOT).as_posix() for p in files)
    r = subprocess.run(["git", "check-ignore", "--stdin"], input=names, capture_output=True, text=True, encoding="utf-8", cwd=ROOT)
    return [x for x in r.stdout.split("\n") if x]


def _put(out: Path, sub: str, files: dict[str, Path]) -> int:
    dst = out / sub
    dst.mkdir(parents=True, exist_ok=True)
    names = {f"{name}{path.suffix}" for name, path in files.items()}
    for old in dst.rglob("*"):                 # 예전 빌드에서 남은 것을 치운다
        if old.is_file() and old.relative_to(dst).as_posix() not in names:
            old.unlink()
    total = 0
    for name, path in files.items():
        if not path.exists():
            print(f"[web] 없음: {path.relative_to(ROOT)}")
            return 1
        (dst / name).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(path, dst / f"{name}{path.suffix}")
        total += path.stat().st_size
    print(f"[web] {sub}/ {len(files)}개 {total / 1e6:.0f} MB")
    return 0


def cold_shaders() -> list[str]:
    """미리 컴파일하는 목록(scripts/gfx/ShaderWarm.gd)에 없는 셰이더. 웹에서는 처음 그리는 순간에 게임이 멈춘다."""
    src = (ROOT / "scripts" / "gfx" / "ShaderWarm.gd").read_text(encoding="utf-8")
    known = set(re.findall(r'^\t\["(\w+)", \[', src, re.M))
    return [p.stem for p in sorted((ROOT / "assets" / "shaders").glob("*.gdshader")) if p.stem not in known]


def copy(out: Path) -> int:
    # 내보내기가 만든 index.png 는 색을 줄이지 않아 세 배쯤 크다. 게임보다 먼저 받는 파일이므로 줄여 둔 원본으로 바꾼다.
    if (out / "index.png").exists():
        shutil.copyfile(ROOT / "assets" / "splash.png", out / "index.png")
    if not {"load", "wall", "hall", "run"} <= page().keys():
        print("[web] 받는 동안 보이는 화면(assets/web)의 파일이 모자란다")
        return 1
    return _put(out, "bgm", tracks()) or _put(out, "baked", baked()) or _put(out, "load", page())


def pack(out: Path, dst: Path) -> int:
    dst.parent.mkdir(parents=True, exist_ok=True)
    files = [p for p in sorted(out.rglob("*")) if p.is_file() and p.resolve() != dst.resolve()]
    with zipfile.ZipFile(dst, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        for p in files:
            z.write(p, p.relative_to(out).as_posix())
    print(f"[web] {len(files)}개 파일 {dst.stat().st_size / 1e6:.1f} MB -> {dst.name}")
    return 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("out", nargs="?")
    ap.add_argument("--zip")
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args()
    if a.check:
        want = {**tracks(), **baked(), **page()}
        gone = [str(p.relative_to(ROOT)) for p in want.values() if not p.exists()]
        print(f"[web] 옮길 파일 {len(want)}개, 없는 것 {len(gone)}개 {' '.join(gone[:6])}")
        cold = cold_shaders()
        lost = shut_out(list(want.values()))
        if lost:
            print(f"[web] .gitignore 에 걸려 올라가지 않는 파일: {' '.join(lost)}")
        if cold:
            print(f"[web] ShaderWarm.gd 의 목록에 없는 셰이더: {' '.join(cold)}")
        sys.exit(1 if gone or cold or lost or len(want) < 40 else 0)
    if not a.out:
        ap.error("빌드 폴더를 적는다")
    folder = Path(a.out).resolve()
    if not (folder / "index.html").exists():
        print("[web] index.html 이 없는 폴더다")
        sys.exit(2)
    code = copy(folder)
    sys.exit(code or (pack(folder, Path(a.zip).resolve()) if a.zip else 0))
