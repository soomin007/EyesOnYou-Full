"""지도의 카드와 길이 아홉 언어에서 제자리에 들어가는지 본다. 컴퓨터 크기와 폰 크기를 모두 돌린다.

    python tools/card_check.py                 아홉 언어 모두
    python tools/card_check.py --lang es,de    일부만

지도에 방이나 굴을 더하거나, 카드에 적는 낱말을 바꾸거나 번역했으면 돌린다. qa.py --all 에도 들어 있다.
무엇을 재는지는 tools/UiShots.gd 의 routemap_names 에 있다. 카드의 글자가 상자를 넘치거나, 어느 방에서 어느 방으로 가는
점선을 그을 수 없으면 떨어진다. 통과하면 종료 코드 0.
"""

import argparse
import os
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LANGS = ["ko", "en", "ja", "zh_CN", "es", "pt_BR", "fr", "de", "ru"]
PHONE = ["--touch", "--size", "1600x740"]


def look(lang: str, phone: bool, out: Path) -> tuple[str, list[str], int]:
    name = f"{lang} {'폰' if phone else '컴퓨터'}"
    cmd = [sys.executable, "tools/map_shots.py", "run", str(out / f"{lang}_{int(phone)}"), "--scene", "ui",
           "--only", "routemap_names", "--shards", "1"] + (PHONE if phone else [])
    p = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace",
                       env={**os.environ, "EOY_LANG": lang, "PYTHONIOENCODING": "utf-8"})
    said = [ln.strip() for ln in (p.stdout + p.stderr).splitlines() if "FAIL" in ln or "ERROR" in ln]
    return name, said, p.returncode


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--lang", default=",".join(LANGS))
    args = ap.parse_args()
    bad = 0
    with tempfile.TemporaryDirectory(prefix="cards_", ignore_cleanup_errors=True) as td, ThreadPoolExecutor(max_workers=3) as ex:
        jobs = [ex.submit(look, lang, phone, Path(td)) for lang in args.lang.split(",") for phone in (False, True)]
        for j in jobs:
            name, said, rc = j.result()
            if rc or said:
                bad += 1
                print(f"[cards] FAIL {name}")
                for ln in dict.fromkeys(said):
                    print("      " + ln[:200])
    print(f"[cards] {len(jobs) - bad}/{len(jobs)} 통과")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
