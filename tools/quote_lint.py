"""검사와 사진 도구에 베껴 둔 대사가 지금 게임에 있는 말인지 본다.

    python tools/quote_lint.py

2026-12-28에 대사를 모두 다시 썼더니 검사 셋이 옛 말을 기다리다 떨어졌고, 사진 도구는 게임에 없는 말을 화면에 넣어 찍었다.
마침표나 느낌표로 끝나는 한국어 문장과, 들렸는지 묻는 자리(_heard_line, in str(told..), in VeilDialogue, 말을 담은 변수의
begins_with 와 contains)에 적은 토막을 모아
scripts 에 같은 글이 있는지 찾는다. 일부러 지어낸 문장은 MADE_UP 에 적는다. 통과하면 종료 코드 0.
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
# 줄바꿈과 자막의 차례를 보려고 지어낸 문장
MADE_UP = {"점검용 문장입니다.", "첫째 줄입니다.", "둘째 줄입니다.", "셋째 줄입니다.", "앞의 말입니다.", "저 경비를 보십시오.", "다음 말입니다.",
           "빨간 선이 하얘지면 비키세요. 보라색 배전함은 VEIL-1의 것입니다.", "저 경비는 이미 쓰러졌습니다.", "거드는 말입니다.", "그새 풀었습니다.", "앞에 한 명 있습니다.",
           "저 배전함을 그대로 두시면 포탑하고 열차는 앞으로 제가 맡겠습니다.\\n쏘셔도 됩니다. 그러면 저도 못 씁니다."}
SAID = re.compile(r"[가-힣][^\"]*(다|요|죠|까|오)[.!?]+$")
ASKED = [re.compile(r'_heard_line\("([^"]+)"\)'), re.compile(r'"([^"]+)" in (?:str\(told|VeilDialogue)'),
         re.compile(r'\b(?:now|said|s|_raw)\.(?:begins_with|contains)\("([^":]+)"\)')]


def flat(s: str) -> str:
    return re.sub(r"\s+", " ", s.replace("\\n", " ")).strip()


def main() -> int:
    game = flat(" ".join(p.read_text(encoding="utf-8") for p in sorted((ROOT / "scripts").rglob("*.gd"))))
    bad = []
    for p in sorted((ROOT / "tools").rglob("*.gd")):
        for i, line in enumerate(p.read_text(encoding="utf-8").splitlines(), 1):
            if line.strip().startswith("#"):
                continue
            quotes = [q for q in re.findall(r'"((?:[^"\\]|\\.)*)"', line) if SAID.search(q) and "|" not in q and q not in MADE_UP]      # "|" 는 갈라지면 안 되는 낱말의 짝을 적는 표시다
            quotes += [m for rule in ASKED for m in rule.findall(line)]
            bad += [f"{p.name}:{i} {q[:80]}" for q in quotes if re.search(r"[가-힣]", q) and flat(q) not in game]
    for b in bad:
        print("FAIL 게임에 없는 말을 적어 두었다", b)
    print("게임에 없는 대사 %d" % len(bad))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
