# -*- coding: utf-8 -*-
# 쓰지 않는 말과 대신 쓸 말. 쓸 때는 훅(dialogue_watch.py)이 알려 주고, 커밋하기 전에는 tools/text_lint.py 가 화면 문구에서 찾아낸다.
# 이유와 더 긴 표는 docs/design/word_choice.md, 규칙은 CLAUDE.md 의 "말 쓰기 규칙"에 있다. 사용자가 새 낱말을 지적하면 여기에 한 줄을 더한다.
AVOID = {
    "비키": "공격이나 떨어지는 것은 '피하세요', 또는 어디로 가라고 적기",
    "끌고 오": "유인하다",
    "출구에 닿": "출구에 도착하다",
    "까닭": "이유",
    "견주": "비교하다",
    "둘레": "주변",
    "저마다": "각각",
    "들보": "철골",
    "채비": "준비",
}


def found(text: str) -> list:
    return [w for w in AVOID if w in text]
