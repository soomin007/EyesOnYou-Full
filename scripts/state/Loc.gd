class_name Loc
extends RefCounted

# 화면에 나오는 말의 번역. 한국어 원문이 그대로 열쇠이고, 번역은 locale/<말>.po 에 있다.
# 게임은 그 파일들을 한데 묶은 locale/book.bin 에서 고른 말의 것만 읽는다. po 를 고치면 python tools/i18n.py pack 으로 묶음을 새로 만든다.
#
# 새 글을 넣을 때:
# - Label 과 Button 의 text 에 원문을 그대로 넣으면 엔진이 알아서 바꿔 그린다. 할 일이 없다.
# - 숫자나 이름을 끼우는 글은 틀을 먼저 옮긴다: Loc.t("남은 경비 %d") % n
#   원문을 + 로 잇지 않는다. 말마다 순서가 달라서 옮길 수 없다.
# - draw_string 으로 직접 그리거나 글자 수를 세는 자리(자막, 타자 연출, 폭 재기)는 받은 글을 Loc.t 에 한 번 넣는다.
#   UiKit 과 TextUtil 의 함수는 안에서 이미 그렇게 한다. 두 번 넣어도 괜찮다.
# - 그다음 python tools/i18n.py todo <말> <파일> 로 빠진 문장을 뽑아 옮기고 fill 로 넣는다.
#   한국어가 남은 자리는 가짜 언어(i18n.py pseudo)로 화면을 찍으면 나온다:
#   EOY_LANG=xx LOC_LEAK=1 python tools/map_shots.py run <폴더> --scene ui

const LANGS: Array = [
	["ko", "한국어"], ["en", "English"], ["ja", "日本語"], ["zh_CN", "简体中文"], ["es", "Español"],
	["pt_BR", "Português (Brasil)"], ["fr", "Français"], ["de", "Deutsch"], ["ru", "Русский"],
]
const BASE_FONT: String = "res://assets/fonts/Pretendard-Regular.otf"
# 터미널 문서에 쓰는 도트 글꼴. 여기에 없는 글자(러시아어, 한자)는 기본 글꼴에서 빌린다.
const DOT_FONT: String = "res://assets/fonts/NeoDunggeunmo.ttf"
# 인물의 말에 쓰는 점 글꼴(tools/say_font.py 로 만든다). 아홉 언어의 글자가 다 있고, 없는 한자 아홉 자만 기본 글꼴 쪽에서 빌린다.
const SAY_FONT: String = "res://assets/fonts/say_dots.ttf"
# 네오둥근모에 글자가 없는 말. 시설도 이 말들로는 SAY_FONT 로 적고, 글자 사이만 한 점씩 띄운다.
const NO_NEO: Array = ["ja", "zh_CN", "ru"]
# 기본 글꼴에 없는 글자를 채우는 글꼴. 번역문에 나오는 글자만 추려 담았다(tools/i18n.py fonts).
# 일본어 글꼴에는 전각 물음표와 괄호가 없어 중국어 글꼴에서 빌린다.
const HAN_JA: String = "res://assets/fonts/han_ja.ttf"
const HAN_ZH: String = "res://assets/fonts/han_zh.ttf"
const MORE_FONT: Dictionary = {"ja": [HAN_JA, HAN_ZH], "zh_CN": [HAN_ZH]}

# 배포본에는 이 묶음만 들어가고 .po 는 빠진다(export_presets.cfg). 짜임은 tools/i18n.py 의 pack 에 적었다.
const BOOK: String = "res://locale/book.bin"
const BAR: String = "\u001f"

const NO_STOP: Array = ["ko", "ja", "zh_CN"]      # 줄 끝에 마침표를 찍지 않는 말
const CLOSERS: String = "]\"'”’」』)） \u200b"

static var lang: String = "ko"
static var _book: Translation = null
static var _index: Dictionary = {}    # 묶음의 차례표: 말마다 [자리, 누른 크기, 푼 크기]
static var _index_end: int = 0        # 차례표가 끝나고 덩이가 시작되는 자리
static var _dot: Font = null          # 이웃 글꼴을 붙여 둔 채로 붙들고 있어야 풀려나지 않는다
static var _say: Font = null          # VEIL 의 글씨
static var _old: Font = null          # 시설의 글씨
static var _neo: FontFile = null      # 창의 크기에 맞춰 가장자리를 다듬는 네오둥근모
static var _prior: FontVariation = null      # 옛 VEIL 의 글씨

# 한국어와 일본어와 중국어에서는 화면의 글에 마침표를 찍지 않는다. 영화 자막의 관례이다.
# 전에는 줄 끝의 것만 지웠더니, 문장 하나를 띄운 줄에는 없고 두 문장을 띄운 줄에는 가운데에만 남아 들쭉날쭉했다(2026-12-28 지적).
# 그래서 문장마다 줄을 바꾸고 마침표는 모두 지운다. 물음표와 느낌표와 말줄임표는 남긴다.
# 원문과 번역에는 마침표를 그대로 적는다. 문장이 어디에서 끝나는지로 줄을 나누기 때문이다. 지우는 일은 여기서만 한다.
static func bare(s: String) -> String:
	if not lang in NO_STOP or not (s.contains(".") or s.contains("。")):
		return s
	var out: PackedStringArray = PackedStringArray()
	for given in s.split("\n"):
		var row: String = ""
		var k: int = 0
		var n: int = given.length()
		while k < n:
			var ch: String = given[k]
			k += 1
			if not (ch == "。" or (ch == "." and _is_stop(given, k - 1))):
				row += ch
				continue
			while k < n and CLOSERS.contains(given[k]) and given[k] != " " and given[k] != "\u200b":
				row += given[k]                  # 따옴표와 괄호는 앞 문장에 남는다
				k += 1
			if ch == "。" or k >= n or given[k] == " " or given[k] == "\u200b":
				while k < n and (given[k] == " " or given[k] == "\u200b"):
					k += 1
				if k < n:
					out.append(row)
					row = ""
		out.append(row)
	return "\n".join(out)

# 이 점이 문장을 끝내는가. 말줄임표와 소수점과 주소(itch.io) 속의 점은 아니다.
static func _is_stop(s: String, k: int) -> bool:
	if k == 0 or s[k - 1] == ".":
		return false
	return k + 1 >= s.length() or CLOSERS.contains(s[k + 1])

static func t(s: String) -> String:
	if _book == null or s == "":
		return s
	var got: String = str(_book.get_message(s))
	return s if got == "" else got

# 낱말을 늘어놓는다. 일본어와 중국어는 쉼표의 모양이 다르다.
static func row(words: Array) -> String:
	return ("、" if lang.begins_with("ja") or lang.begins_with("zh") else ", ").join(PackedStringArray(words))

static func name_of(code: String) -> String:
	for l in LANGS:
		if str((l as Array)[0]) == code:
			return str((l as Array)[1])
	return code

static func path_of(code: String) -> String:
	return "res://locale/%s.po" % code

static func has(code: String) -> bool:
	if _index.is_empty():
		var f: FileAccess = FileAccess.open(BOOK, FileAccess.READ)
		if f != null:
			_index = JSON.parse_string(f.get_line()) as Dictionary
			_index_end = f.get_position()
	return code == "ko" or _index.has(code) or ResourceLoader.exists(path_of(code))

# 묶음에서 한 말의 문장들을 꺼낸다. "ko" 를 넣으면 열쇠인 원문들이 같은 차례로 나온다.
static func _page(code: String) -> PackedStringArray:
	var at: Array = _index[code]
	var f: FileAccess = FileAccess.open(BOOK, FileAccess.READ)
	f.seek(_index_end + int(at[0]))
	var raw: PackedByteArray = f.get_buffer(int(at[1])).decompress(int(at[2]), FileAccess.COMPRESSION_DEFLATE)
	return raw.get_string_from_utf8().split(BAR)

# 한국어로 볼 때의 묶음. 줄 끝의 마침표를 지운 글만 담는다. 나머지는 원문이 그대로 나온다.
static func _own() -> Translation:
	var out: Translation = Translation.new()
	if has("ko") and not _index.is_empty():
		for key in _page("ko"):
			var row: String = bare(key)
			if row != key:
				out.add_message(key, row)
	return out

static func _open(code: String) -> Translation:
	if not _index.has(code):   # 빠진 자리를 찾는 가짜 언어는 묶음에 없고 .po 만 있다
		return load(path_of(code)) as Translation
	var keys: PackedStringArray = _page("ko")
	var words: PackedStringArray = _page(code)
	var out: Translation = Translation.new()
	for i in keys.size():
		if words[i] != "":
			out.add_message(keys[i], words[i])
	return out

# 고를 수 있는 말. 번역 파일이 있는 것만 보여 준다.
static func ready_langs() -> Array:
	var out: Array = []
	for l in LANGS:
		var row: Array = l
		if has(str(row[0])):
			out.append(row)
	return out

static func use(code: String) -> void:
	if _book != null:
		TranslationServer.remove_translation(_book)
		_book = null
	lang = "ko"
	if code != "ko" and has(code):
		lang = code
		_book = _open(code)
		if code in NO_STOP:
			for key in _book.get_message_list():
				_book.add_message(key, bare(str(_book.get_message(key))))
	else:
		_book = _own()
	if _book != null:
		_book.locale = lang
		TranslationServer.add_translation(_book)
	var more: Array[Font] = []
	for p in MORE_FONT.get(lang, []):
		if ResourceLoader.exists(str(p)):
			more.append(load(str(p)) as Font)
	var base: Font = load(BASE_FONT) as Font
	base.fallbacks = more
	if lang != "ko" and _dot == null:
		_dot = load(DOT_FONT) as Font
	if _dot != null:
		var next: Array[Font] = []
		if lang != "ko":
			next.append(base)
			next.append_array(more)
		_dot.fallbacks = next
	if _say != null:
		_seat_voice()
	TranslationServer.set_locale(lang)

# 옛 VEIL 의 글씨. 지금의 VEIL 과 뼈대는 같고 세로로 길다. 같은 회사가 만든 앞 번호의 기계이기 때문이다.
# 전에는 둥근 네오둥근모로 "~해요" 라고 말해서 최종 보스가 귀여워 보였다(2026-12-28 사용자 지적).
const PRIOR_TALL: float = 4.0 / 3.0
static func prior() -> Font:
	voice(false)
	if _prior == null:
		_prior = FontVariation.new()
		_prior.base_font = _say
		_prior.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(0.0, PRIOR_TALL), Vector2.ZERO)
		_prior.spacing_glyph = 1
		_prior.spacing_top = 5
	return _prior

# 말하는 글씨. 화면은 UiKit.SAY 와 UiKit.OLD 로 부른다.
static func voice(old: bool) -> Font:
	if _say == null:
		_say = load(SAY_FONT) as Font
		_seat_voice()
	return _old if old else _say

# 시설의 숫자판. 숫자의 폭이 모두 같아 줄어드는 동안 흔들리지 않는다. 어느 말에서나 이 숫자를 쓴다.
static func clock() -> Font:
	voice(true)
	return _neo

static func _seat_voice() -> void:
	var base: Font = load(BASE_FONT) as Font
	var near: Array[Font] = [base]
	_say.fallbacks = near
	if _neo == null:
		# 문서 화면은 점이 딱 떨어지는 크기로만 쓰므로 가장자리를 다듬지 않고 임포트한다. 말은 창의 크기에 따라 점이 반씩 걸치므로 다듬은 것을 따로 둔다.
		_neo = (load(DOT_FONT) as FontFile).duplicate() as FontFile
		_neo.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		var next: Array[Font] = [_say, base]
		_neo.fallbacks = next
	if not NO_NEO.has(lang):
		_old = _neo
		return
	var wide := FontVariation.new()
	wide.base_font = _say
	wide.spacing_glyph = 2
	_old = wide

# 한 글자씩 찍는 연출에서 한 번에 드러낼 글자 수. 한국어 한 글자는 알파벳 두 자 남짓에 맞먹는다.
# 일본어와 중국어는 글자마다 줄바꿈 자리 표시(U+200B)가 끼어 있어 역시 두 자씩이다.
static func pace() -> int:
	return 1 if lang == "ko" else 2

# 언어 이름은 그 말의 글자로 적으므로, 다른 말로 켜져 있어도 그 말의 글꼴을 빌려 와야 보인다.
static func lend_font(l: Control, code: String) -> void:
	if MORE_FONT.has(code) and ResourceLoader.exists(str(MORE_FONT[code][0])):
		l.add_theme_font_override("font", load(str(MORE_FONT[code][0])) as Font)

# 처음 켠 사람에게는 기기의 언어로 보여 준다. 번역이 없는 말이면 영어다.
static func guess() -> String:
	var here: String = OS.get_locale()
	for l in LANGS:
		var code: String = str((l as Array)[0])
		if here.get_slice("_", 0) == code.get_slice("_", 0):
			return code
	return "en"

# 설정에서 고른 말, 없으면 기기의 언어. 하니스는 EOY_LANG=en 처럼 정할 수 있고, 정하지 않으면 늘 한국어다.
static func boot(chosen: String) -> void:
	var forced: String = OS.get_environment("EOY_LANG")
	if forced != "":
		use(forced)
	elif chosen != "":
		use(chosen)
	elif OS.has_feature("editor"):
		use("ko")
	else:
		use(guess())
