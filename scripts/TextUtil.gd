class_name TextUtil
extends RefCounted

# 표시용 텍스트 유틸.
#
# keep_all · 한글 어절 단위 줄바꿈(2026-08-21 사용자 "'조여옵니/다'처럼 음절이 꺾인다"):
# Godot(ICU) 줄바꿈은 한글 음절 사이를 전부 줄바꿈 후보로 봐서 AUTOWRAP_WORD_SMART로도
# 어절이 깨진다. 로케일 태그(ko-u-lw-keepall)는 4.6에서 무시됨(실측) → WORD JOINER(U+2060)를
# 공백/개행이 아닌 인접 문자 사이에 삽입해 줄바꿈 후보를 어절 경계(공백)로 한정한다.
# ⚠ 표시 직전의 라벨 텍스트에만 쓸 것 · 비교·검색·저장 문자열에 쓰면 원문과 달라진다.
# 일본어는 띄어 쓰지 않으므로, 번역 파일에 넣어 둔 폭 없는 빈칸(U+200B, tools/i18n.py)만 남기고 묶는다.
# 웹에는 일본어 줄바꿈 사전이 없어 어차피 그 자리에서만 꺾인다. PC 에서도 같은 자리에서 꺾이게 하려는 것이다.
# 중국어는 어느 글자 뒤에서 꺾여도 되므로 묶지 않는다.
static func keep_all(raw: String) -> String:
	var s: String = Loc.t(raw)
	var wj: String = char(0x2060)
	var out: String = ""
	if Loc.lang == "ja":
		for i in s.length():
			out += s[i]
			if i + 1 < s.length() and not " \n\u200b".contains(s[i]) and not " \n\u200b".contains(s[i + 1]):
				out += wj
		return out
	if Loc.lang != "ko":
		return s   # 다른 말은 엔진의 줄바꿈이 맞다
	for i in s.length():
		var c: String = s[i]
		out += c
		if i + 1 < s.length():
			var n: String = s[i + 1]
			if c != " " and c != "\n" and n != " " and n != "\n" and not _is_kana_or_han(c) and not _is_kana_or_han(n):
				out += wj
	return out

static func _is_kana_or_han(ch: String) -> bool:
	var u: int = ch.unicode_at(0)
	return (u >= 0x3000 and u <= 0x30FF) or (u >= 0x3400 and u <= 0x9FFF) or (u >= 0xFF00 and u <= 0xFFEF)
