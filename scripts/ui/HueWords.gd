class_name HueWords
extends RefCounted

# 화면에 있는 것의 색을 부르는 낱말은 그 색으로 적는다. "빨간 선"의 빨간은 빨갛고 "보라색 배전함"의 보라색은 보랏빛이다. 말과 물건이 한눈에 이어진다
# (2026-12-31 사용자 "산나비 같은 색 변경"). 첫 번째 VEIL 의 이름도 그의 케이블과 체력 막대의 보랏빛으로 적는다. 다른 말은 물들이지 않는다.
# 색이 많아지면 무엇이 중요한지 알 수 없다. 원문에 표식을 넣지 않고 낱말로 찾으므로 문구나 번역을 고쳐도 그대로 맞는다.

const COLORS: Array[Color] = [Color(1.0, 0.47, 0.44), UiKit.RIVAL, UiKit.VEIL, Color(1.0, 0.86, 0.36), Color(1.0, 0.66, 0.28), UiKit.XP]
# 말마다 빨강, 보라, 파랑, 노랑, 주황, 초록의 차례
const WORDS: Dictionary = {
	"ko": ["빨간불|빨간|붉은", "보라색|보랏빛", "하늘색|파란", "노란", "주황색", "초록색"],
	"en": ["red", "purple|violet", "light\\s+blue|blue", "yellow", "orange", "green"],
	"de": ["rot(?:e[nrsm]?)?", "lila|violett(?:e[nrsm]?)?", "(?:hell)?blau(?:e[nrsm]?)?", "gelb(?:e[nrsm]?)?", "orange(?:n?e?[nrsm]?)?", "grün(?:e[nrsm]?)?"],
	"es": ["roj[oa]s?", "morad[oa]s?|violetas?", "celestes?|azul(?:es)?", "amarill[oa]s?", "naranjas?", "verdes?"],
	"fr": ["rouges?", "violet(?:te)?s?", "bleue?s?", "jaunes?", "oranges?", "verte?s?"],
	"pt_BR": ["vermelh[oa]s?", "rox[oa]s?|violetas?", "azu(?:l|is)", "amarel[oa]s?", "laranjas?", "verdes?"],
	"ru": ["красн\\p{L}+", "фиолетов\\p{L}+", "голуб\\p{L}+|син(?:ий|яя|ее|ие|ей|юю|его|ему|им|их|ими)", "ж[её]лт\\p{L}+", "оранжев\\p{L}+", "зел[её]н\\p{L}+"],
	"ja": ["赤い?", "紫色?", "水色|青い?", "黄色い?", "オレンジ色?", "緑色?"],
	"zh_CN": ["红色?", "紫色?", "天蓝色?|蓝色?", "黄色?", "橙色?", "绿色?"],
}
const WHOLE: Array = ["en", "de", "es", "fr", "pt_BR", "ru"]      # 낱말을 띄어 쓰는 말. 다른 낱말의 한 토막에 걸리지 않게 앞뒤를 본다

static var _of: RegEx = null
static var _lang: String = ""

# 글자마다 COLORS 의 몇째인가. 물들이지 않는 글자는 -1 이다. 물들일 것이 없으면 빈 배열을 준다.
static func of(body: String) -> PackedInt32Array:
	var out := PackedInt32Array()
	if _of == null or _lang != Loc.lang:
		_lang = Loc.lang
		var rows: Array = (WORDS.get(_lang, WORDS["en"]) as Array).duplicate()
		rows[1] = str(rows[1]) + "|VEIL-1"
		var each: String = "|".join(rows.map(func(r: String) -> String: return "(" + r + ")"))
		_of = RegEx.create_from_string("(?i)(?<!\\p{L})(?:%s)(?![\\p{L}\\d])" % each if WHOLE.has(_lang) else "(?:%s)(?!\\d)" % each)
	for m in _of.search_all(body):
		if out.is_empty():
			out.resize(body.length())
			out.fill(-1)
		for k in COLORS.size():
			if m.get_start(k + 1) >= 0:
				for i in range(m.get_start(), m.get_end()):
					out[i] = k
				break
	return out
