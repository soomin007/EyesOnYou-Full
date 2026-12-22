"""웹 빌드 옆에 배경음악을 놓는다. 웹에서는 곡이 pck 에 들어가지 않고 index.html 옆 bgm/ 에서 하나씩 받아진다(scripts/WebMusic.gd).

    python tools/web_music.py <빌드 폴더>             bgm/<곡 이름>.mp3 로 복사
    python tools/web_music.py <빌드 폴더> --zip <파일>  복사한 뒤 itch.io 에 올릴 ZIP 까지 묶음(index.html 이 맨 위)

곡 이름과 파일의 짝은 scripts/BgmPlayer.gd 의 TRACKS 에서 읽는다. 배포 워크플로와 tools/web_check.py 가 부른다.
"""

import argparse
import re
import shutil
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def tracks() -> dict[str, Path]:
    src = (ROOT / "scripts" / "BgmPlayer.gd").read_text(encoding="utf-8")
    body = src[src.index("const TRACKS"):]
    body = body[:body.index("}")]
    return {k: ROOT / v for k, v in re.findall(r'"(\w+)":\s*"res://([^"]+)"', body)}


def copy(out: Path) -> int:
    dst = out / "bgm"
    dst.mkdir(parents=True, exist_ok=True)
    total = 0
    for name, path in tracks().items():
        if not path.exists():
            print(f"[bgm] 없음: {path.relative_to(ROOT)}")
            return 1
        shutil.copyfile(path, dst / f"{name}.mp3")
        total += path.stat().st_size
    print(f"[bgm] {len(tracks())}곡 {total / 1e6:.0f} MB -> bgm/")
    return 0


def pack(out: Path, dst: Path) -> int:
    dst.parent.mkdir(parents=True, exist_ok=True)
    files = [p for p in sorted(out.rglob("*")) if p.is_file() and p.resolve() != dst.resolve()]
    with zipfile.ZipFile(dst, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        for p in files:
            z.write(p, p.relative_to(out).as_posix())
    print(f"[bgm] {len(files)}개 파일 {dst.stat().st_size / 1e6:.1f} MB -> {dst.name}")
    return 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("out")
    ap.add_argument("--zip")
    a = ap.parse_args()
    folder = Path(a.out).resolve()
    if not (folder / "index.html").exists():
        print("[bgm] index.html 이 없는 폴더다")
        sys.exit(2)
    code = copy(folder)
    sys.exit(code or (pack(folder, Path(a.zip).resolve()) if a.zip else 0))
