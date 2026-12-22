"""웹 빌드를 이 컴퓨터에서 뽑아 브라우저로 확인할 수 있게 띄운다(배포하지 않는다).

    python tools/web_check.py build <폴더>            웹으로 내보내고 파일 크기를 적는다
    python tools/web_check.py serve <폴더> [--port 8931]

데스크톱에서는 멀쩡한 셰이더가 WebGL2 에서만 깨지는 일이 있어, 셰이더나 그리기 방식을 바꾸면 push 전에 확인한다.
소리는 끈 채로 뜬다(사용자가 다른 일을 하는 중일 수 있다). 소리를 확인하려면 --sound 로 내보낸다.
"""

import argparse
import functools
import http.server
import os
import re
import subprocess
import sys
import time
from pathlib import Path

import web_music
from hidden_desktop import BELOW_NORMAL, GODOT, IS_WIN, NO_WINDOW, ROOT


def build(out: Path, sound: bool, debug: bool) -> int:
    out.mkdir(parents=True, exist_ok=True)
    t0 = time.time()
    # 내보내기 틀(export_templates)이 실제 APPDATA 에 있어 여기서는 APPDATA 를 바꾸지 않는다. 에디터 모드라 세이브는 안 건드린다.
    p = subprocess.run([GODOT, "--headless", "--path", str(ROOT), "--export-debug" if debug else "--export-release", "Web", str(out / "index.html")],
                       capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=280,
                       creationflags=(BELOW_NORMAL | NO_WINDOW) if IS_WIN else 0)
    html = out / "index.html"
    log = p.stdout + p.stderr
    if p.returncode != 0 or not html.exists():
        print("\n".join(ln for ln in log.splitlines() if "ERROR" in ln)[:2000] or log[-1500:])
        return 1
    if not sound:
        s = html.read_text(encoding="utf-8")
        s2 = re.sub(r'"args":\[\]', '"args":["--audio-driver","Dummy"]', s)
        if s2 == s:
            print("[web] 경고: 소리를 끄는 자리를 못 찾았다")
        html.write_text(s2, encoding="utf-8")
    if web_music.copy(out) != 0:
        return 1
    for f in sorted(out.glob("index.*")):
        if f.suffix in (".pck", ".wasm"):
            print(f"[web] {f.name} {f.stat().st_size / 1e6:.1f} MB")
    print(f"[web] {time.time() - t0:.0f}초 -> {out}")
    return 0


def serve(out: Path, port: int) -> int:
    h = functools.partial(http.server.SimpleHTTPRequestHandler, directory=str(out))
    print(f"[web] http://localhost:{port}/  (127.0.0.1 에서만 열린다)")
    http.server.ThreadingHTTPServer(("127.0.0.1", port), h).serve_forever()
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    b = sp.add_parser("build")
    b.add_argument("out")
    b.add_argument("--sound", action="store_true")
    b.add_argument("--debug", action="store_true", help="스크립트 오류 위치까지 콘솔에 찍히는 디버그 빌드")
    s = sp.add_parser("serve")
    s.add_argument("out")
    s.add_argument("--port", type=int, default=8931)
    a = ap.parse_args()
    out = Path(a.out).resolve()
    if ROOT in out.parents and "build" not in out.parts:
        print("[web] 저장소 안에는 내보내지 않는다. 바깥 폴더를 준다")
        return 2
    return build(out, a.sound, a.debug) if a.cmd == "build" else serve(out, a.port)


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    os.chdir(ROOT)
    sys.exit(main())
