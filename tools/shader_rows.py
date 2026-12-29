"""셰이더가 꼭짓점에서 화소로 넘기는 값의 줄 수를 센다.

오래된 그래픽 칩은 varying 을 15줄까지만 넘긴다. 엔진의 2D 셰이더가 그중 9줄을 이미 쓰므로 우리 몫은 여섯 줄이다.
규격대로라면 드라이버가 작은 값들을 한 줄에 모아 담지만, 모으지 못하는 것도 있다. 넘치면 그 셰이더로 그리는 것이 통째로 보이지 않는다.
2026-12-29 에 성능이 낮은 패드에서 방은 보이는데 요원의 몸만 보이지 않는다는 말을 듣고 넷씩 묶어 두었다.

    python tools/shader_rows.py            # 넘치는 셰이더가 있으면 적고 1 로 끝난다
    python tools/shader_rows.py --compile  # 가려진 화면에서 셰이더를 하나씩 컴파일해 오류도 센다. 창 없이 도는 검사는 셰이더를 컴파일하지 않는다
"""
import glob
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OURS = 6

bad = 0
files = sorted(glob.glob(os.path.join(ROOT, "assets", "shaders", "*.gdshader")))
for path in files:
    text = open(path, encoding="utf-8").read()
    rows = sum(int(n or 1) for n in re.findall(r"^\s*varying\s+(?:flat\s+)?\w+\s+\w+\s*(?:\[\s*(\d+)\s*\])?\s*;", text, re.M))
    if rows > OURS:
        bad += 1
        print("[rows] %s: %d줄. %d줄이 되게 넷씩 묶는다" % (os.path.basename(path), rows, OURS))
print("[rows] 셰이더 %d개, 넘치는 것 %d개" % (len(files), bad))
if "--compile" in sys.argv:
    run = [sys.executable, os.path.join(ROOT, "tools", "hidden_desktop.py"), "--timeout", "90", "--", "--path", ".", "--audio-driver", "Dummy",
           "--windowed", "--resolution", "320x180", "res://tools/shader_check.tscn"]
    said = subprocess.run(run, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace")
    lines = (said.stdout + said.stderr).splitlines()
    wrong = [ln for ln in lines if "SHADER ERROR" in ln]
    seen = sum(ln.startswith("[shader] ") and ln.endswith(".gdshader") for ln in lines)
    print("[rows] 컴파일한 것 %d개, 오류 %d개" % (seen, len(wrong)))
    for ln in wrong[:8]:
        print("FAIL " + ln)
    bad += len(wrong) + (seen != len(files))
sys.exit(1 if bad else 0)
