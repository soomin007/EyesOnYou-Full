class_name SayPace
extends RefCounted

# 말이 나오는 빠르기와 글자의 크기를 정한다. 짧게 외치는 말은 크고 빠르게, 머뭇거리는 말은 천천히 나오고, 문장이 끝나면 숨을 쉰다
# (2026-12-29 사용자 "산나비처럼 단어가 나오는 속도나 크기가 바뀌면"). 모든 말에 힘을 주면 금방 무뎌지므로 문장부호가 시키는 만큼만 하고,
# 더 세게 할 자리는 대사 옆에 문장마다 적는다(beats).
#
# 흔들림과 색은 읽는 데 걸리지 않는 만큼만 쓴다(2026-12-31 사용자 "산나비같은 색 변경이나 흔들림 효과"). 외치는 말의 글자는 나타나는 순간에만 떨리고
# 곧 멎는다. 떠 있는 내내 떨면 "글씨를 읽을 수 없다"(2026-08-14). 설정에서 화면 흔들림을 끄면 떨지 않는다. 색은 화면에 있는 것의 색을 부르는 낱말에만
# 그 색을 입힌다(HueWords). 번쩍이게 하지는 않는다.
#
# beats 에 적는 말: "" 문장부호대로, "quick" 급하게, "slow" 말을 고르며, "flat" 감정 없이 고르게, "firm" 낱말마다 끊어서 크게, "loud" 가장 크게
#
# 빠르기는 읽는 속도와 비교되어야 느껴진다(2026-12-31 사용자 "속도는 잘 모르겠지만, 글씨 크기는 훨씬 와닿네"). 전에는 보통 말이 1초에 예순 글자,
# 외치는 말이 백오십 글자여서 둘 다 한꺼번에 뜬 것처럼 보였다. 사람은 1초에 열두 글자쯤 읽는다. 그래서 보통 말은 그보다 조금 앞서 나오고,
# 외치는 말은 낱말째로 쏟아지고, 말을 고르는 말은 읽는 사람을 기다리게 하고, 단호한 말은 낱말 사이가 끊긴다.

const NATURAL: float = 0.030      # 자막에서 글자 하나가 나오는 사이(초)
const LONGEST: float = 1.5        # 자막 한 줄이 나오는 데 걸리는 가장 긴 시간(문장 사이의 숨은 빼고). 더 길면 그만큼 빨리 나온다
const APART: String = " \n\u200b"
const SHORT: float = 0.42         # 외치는 말은 이 폭(방의 몫)에 들어갈 때만 커진다. 길면 크기는 그대로 두고 빨리 나온다

var raw: String = ""              # 줄을 나눈 글
var total: float = 0.0            # 다 나올 때까지 걸리는 시간
var rows: int = 1
var wide: float = 0.0
var drop: float = 0.0             # 첫 줄에 큰 글자가 있을 때 이름표를 내릴 만큼
var taller: float = 0.0           # 큰 글자가 든 줄 때문에 더 높아진 만큼
var _size: int = 0
var _ink: int = 0
var _px: PackedInt32Array = PackedInt32Array()
var _at: PackedFloat32Array = PackedFloat32Array()
var _hue: PackedInt32Array = PackedInt32Array()          # 글자마다 입힐 색. 없으면 비어 있다
var _jolt: PackedFloat32Array = PackedFloat32Array()     # 글자마다 떨리는 폭(px)
var _shaky: bool = false
var _dye: Array = []              # [넘어갈 색, 몫]. 빼앗기는 목소리에만 있다(dye)
var _fx: Letters = null
var _said: float = 0.0            # 여기까지 나왔다(초)

static func of(body: String, size: int, room: float, most: int, ink: int, beats: Array = [], swell: bool = true, step: float = 0.0) -> SayPace:
	var p := SayPace.new()
	p._size = size
	p._ink = ink
	var said: String = Loc.t(body)
	var parts: PackedStringArray = _parts(said)
	var hows: PackedStringArray = PackedStringArray()
	var sizes: PackedInt32Array = PackedInt32Array()
	var extra: float = 0.0
	p._shaky = swell and GameState.camera_shake_enabled
	for k in parts.size():
		var how: String = str(beats[k]) if k < beats.size() else ""
		var s: int = size
		if how == "":
			if "!！".contains(parts[k].right(1)):
				how = "shout"
				if swell and UiKit.text_width(parts[k], _big(size, ink, false), ink) <= room * SHORT:
					s = _big(size, ink, false)
			elif parts[k].begins_with("..."):
				how = "doubt"
		elif how == "firm" or how == "loud":
			s = _big(size, ink, how == "loud")
		if s != size:
			extra += UiKit.text_width(parts[k], s, ink) - UiKit.text_width(parts[k], size, ink)
		hows.append(how)
		sizes.append(s)
	p.raw = UiKit.fold(body, size, maxf(room - extra, room * 0.5), most, ink)
	p.rows = p.raw.count("\n") + 1
	p._lay(said, parts, hows, sizes, step)
	return p

# 점 글씨는 점 하나가 고르게 그려지는 크기에서만 키운다. VEIL 과 옛 VEIL 의 글씨는 12, 시설의 글씨는 16의 배수다.
static func _big(size: int, ink: int, most: bool) -> int:
	if size < UiKit.SAID:
		return 36 if most else 24
	return 48 if most else (32 if ink == UiKit.OLD else 36)

static func _ends(s: String, k: int) -> bool:
	if s[k] == "\n":
		return true
	if not TextUtil.STOPS.contains(s[k]):
		return false
	var next: String = s[k + 1] if k + 1 < s.length() else " "
	return " \n\u200b".contains(next) or ("。？！".contains(s[k]) and not TextUtil.STOPS.contains(next))

static func _parts(said: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var from: int = 0
	for k in said.length():
		if _ends(said, k) or k == said.length() - 1:
			var one: String = said.substr(from, k + 1 - from).lstrip(" \n\u200b").rstrip(" \n\u200b")
			if one != "" and one.trim_prefix("...") == "" and k < said.length() - 1:
				continue                    # 말을 여는 말줄임표는 뒤의 문장에 붙는다. 일본어와 중국어에서는 그 뒤에 줄을 나눌 자리가 있다
			if one != "":
				out.append(one)
			from = k + 1
	return out

# 접은 글의 글자마다 몇째 문장인지 찾아 크기와 나타나는 때를 적는다. 접을 때 지운 마침표는 건너뛴다.
func _lay(said: String, parts: PackedStringArray, hows: PackedStringArray, sizes: PackedInt32Array, step: float) -> void:
	var flat: String = ""
	var of_part: PackedInt32Array = PackedInt32Array()
	var opens: PackedByteArray = PackedByteArray()       # 문장 속에서 새 낱말이 시작되는 글자인가(문장의 첫 글자는 뺀다)
	var words: PackedInt32Array = PackedInt32Array()     # 문장마다 낱말이 몇 개인가
	for k in parts.size():
		var gap: bool = false
		words.append(1)
		for c in parts[k]:
			if APART.contains(c):
				gap = true
				continue
			flat += c
			of_part.append(k)
			opens.append(1 if gap else 0)
			words[k] += 1 if gap else 0
			gap = false
	var n: int = raw.length()
	if step <= 0.0:
		step = clampf(float(n) * NATURAL, 0.2, LONGEST) / maxf(float(n), 1.0)
	# 한국어보다 글자가 두 배쯤 많은 말은 글자 사이를 반으로 줄여 부른다. 숨은 글자 수와 상관없이 같은 길이로 쉰다.
	var breath: float = clampf(step * float(Loc.pace()) * 9.0, 0.16, 0.50)
	var at: float = 0.0
	var j: int = 0
	var part: int = 0
	for k in n:
		var c: String = raw[k]
		var open: bool = false
		if not APART.contains(c):
			var skip: int = 0
			while skip < 4 and j + skip < flat.length() and flat[j + skip] != c:
				skip += 1
			if skip < 4 and j + skip < flat.length():
				if of_part[j + skip] != part:
					part = of_part[j + skip]
					at += breath * _before(hows[part])
				open = opens[j + skip] == 1
				j += skip + 1
		var how: String = hows[part] if part < hows.size() else ""
		if c == "." and _dots(k):
			at += clampf(step * 7.0, 0.12, 0.26)
		else:
			at += _gap(how, step, open, words[part] if part < words.size() else 1)
		_px.append(sizes[part] if part < sizes.size() else _size)
		_at.append(at)
		_jolt.append(float(_px[k]) * (0.12 if how == "loud" else 0.08) if _shaky and (how == "loud" or how == "shout") else 0.0)
		if ",、，".contains(c):
			at += breath * 0.5
	total = at
	_shaky = not Array(_jolt).all(func(j: float) -> bool: return j == 0.0)
	_hue = HueWords.of(raw)
	var f: Font = UiKit.font(_ink)
	for row in _runs():
		var w: float = 0.0
		var high: float = f.get_height(_size)
		for run in row:
			high = maxf(high, f.get_height(int(run[1])))
			w += f.get_string_size(run[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(run[1])).x
			if wide == 0.0 and int(run[1]) > _size:
				drop = maxf(drop, f.get_ascent(int(run[1])) - f.get_ascent(_size))
		wide = maxf(wide, w)
		taller += high - f.get_height(_size)

func _dots(k: int) -> bool:
	return (k > 0 and raw[k - 1] == ".") or (k + 1 < raw.length() and raw[k + 1] == ".")

# 앞 글자가 나온 다음 이 글자가 나올 때까지(초). open 은 새 낱말이 시작되는 글자, words 는 이 문장의 낱말 수다.
# 낱말째로 나오는 말은 낱말이 많은 언어에서도 문장 하나에 걸리는 시간이 비슷하게 사이를 나눈다.
static func _gap(how: String, step: float, open: bool, words: int) -> float:
	match how:
		"shout":
			return minf(0.24 / float(words), 0.07) if open else 0.0
		"loud":
			return clampf(0.60 / float(words), 0.05, 0.18) if open else 0.0
		"firm":
			return clampf(1.40 / float(words), 0.14, 0.36) if open else 0.0
		"quick":
			return step * 0.42
		"doubt":
			return step * 1.9
		"slow":
			return step * 2.5
	return step

# 이 말투의 문장이 나오기 전에 쉬는 숨이 보통의 몇 배인가. 급한 말은 바로 잇고, 무거운 말은 뜸을 들인다.
static func _before(how: String) -> float:
	match how:
		"quick":
			return 0.5
		"shout", "loud":
			return 0.7
		"slow", "firm":
			return 1.6
	return 1.0

# 줄마다 크기와 색이 같은 것끼리 묶은 [글, 크기, 색]
func _runs() -> Array:
	var out: Array = [[]]
	for k in raw.length():
		if raw[k] == "\n":
			out.append([])
			continue
		var row: Array = out[-1]
		var hue: int = -1 if _hue.is_empty() else _hue[k]
		if row.is_empty() or int(row[-1][1]) != _px[k] or int(row[-1][2]) != hue:
			row.append(["", _px[k], hue])
		row[-1][0] = str(row[-1][0]) + raw[k]
	return out

func swells() -> bool:
	for s in _px:
		if s != _size:
			return true
	return false

# 나오는 글자가 to 색으로 물들게 한다. share 는 물든 쪽의 몫(0~1)이다. node 보다 먼저 부른다.
func dye(to: Color, share: float) -> void:
	_dye = [to, share]

# 글을 담을 노드. 크기나 색이 섞이거나 글자가 움직이는 말만 RichTextLabel 이다. 자리는 다 나온 글에 맞춰 두므로 나오는 동안 흔들리지 않는다.
func node(col: Color) -> Control:
	var out: Control = null
	if _dye.is_empty() and _hue.is_empty() and not _shaky and not swells():
		var l: Label = UiKit.para(raw, _size, col, 0.0, _ink)
		l.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		out = l
	else:
		var r := RichTextLabel.new()
		r.bbcode_enabled = true
		r.fit_content = true
		r.scroll_active = false
		r.autowrap_mode = TextServer.AUTOWRAP_OFF
		r.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_theme_font_override("normal_font", UiKit.font(_ink))
		r.add_theme_font_size_override("normal_font_size", _size)
		r.add_theme_color_override("default_color", col)
		r.add_theme_constant_override("line_separation", int(round(_size * 0.34)))
		var lines: PackedStringArray = PackedStringArray()
		for row in _runs():
			var s: String = ""
			for run in row:
				var body: String = TextUtil.keep_all(run[0]).replace("[", "[lb]")
				if int(run[2]) >= 0 and _dye.is_empty():
					body = "[color=#%s]%s[/color]" % [HueWords.COLORS[int(run[2])].to_html(false), body]
				s += body if int(run[1]) == _size else "[font_size=%d]%s[/font_size]" % [int(run[1]), body]
			lines.append(s)
		r.text = "\n".join(lines)
		if _shaky or not _dye.is_empty():
			_fx = Letters.new()
			_fx.take(self)
			r.install_effect(_fx)
			r.text = "[letters]%s[/letters]" % r.text
		out = r
	out.custom_minimum_size.x = wide + 2.0
	return out

# 나오기 시작한 지 t 초가 된 모습
func put(on: Control, t: float) -> void:
	if _fx != null:
		_fx.mark(minf(t, total), _said)
	_said = minf(t, total)
	var k: int = raw.length() if t >= total else _at.bsearch(t)
	var n: int = -1 if k >= raw.length() else TextUtil.keep_all(raw.substr(0, k)).length()
	if on is RichTextLabel:
		(on as RichTextLabel).visible_characters = n
	else:
		(on as Label).visible_characters = n

# 한 글자씩 세며 찍는 화면(브리핑, 엔딩)이 n 자를 찍고 더 쉴 시간. 문장이 끝나면 숨을 쉬고, 말줄임표는 점을 하나씩 찍는다.
static func rest(full: String, n: int, step: float) -> float:
	if n <= 0 or n >= full.length():
		return 0.0
	var c: String = full[n - 1]
	if c == "." and full[n] == ".":
		return clampf(step * 4.0, 0.08, 0.2)
	if _ends(full, n - 1):
		return clampf(step * 7.0, 0.14, 0.36)
	return clampf(step * 3.0, 0.06, 0.16) if ",、，".contains(c) else 0.0

# 글자를 하나씩 움직이고 물들인다. 외치는 말의 글자는 나타나면서 잠깐 떨리고 멎는다. 빼앗기는 목소리는 하늘색으로 나온 글자가 나오자마자 물든다.
# 문장의 앞쪽은 제 색으로 남고 뒤로 갈수록 상대의 색이 되며, 경계는 부드럽다. 전에는 다 나온 다음에 글자가 여기저기 하나씩 바뀌어서
# 얼룩덜룩했다(2026-12-31 사용자).
class Letters:
	extends RichTextEffect
	const SHAKE: float = 0.30         # 떨리는 시간
	const BEAT: float = 30.0          # 떨리는 동안 1초에 자리를 바꾸는 횟수
	const SINK: float = 0.40          # 글자 하나가 물드는 시간
	const SOFT: float = 0.30          # 물든 쪽과 물들지 않은 쪽이 섞이는 폭(글 길이의 몫)
	var bbcode: String = "letters"
	var to: Color = UiKit.RIVAL
	var share: float = 0.0
	var _at := PackedFloat32Array()   # 화면의 글자마다 나타나는 때. 줄이 끊기지 않게 끼워 넣은 글자(TextUtil.keep_all)까지 센다
	var _jolt := PackedFloat32Array()
	var _now: float = 0.0
	var _fresh: bool = true
	var _base: float = 0.0            # 글이 나오기 시작한 때

	func take(p: SayPace) -> void:
		if not p._dye.is_empty():
			to = p._dye[0]
			share = p._dye[1]
		var k: int = 0
		for row in p._runs():
			for run in row:
				var from: int = k
				var body: String = run[0]
				for c in TextUtil.keep_all(body):
					if k < from + body.length() and c == body[k - from]:
						k += 1
					_at.append(p._at[k - 1])
					_jolt.append(p._jolt[k - 1])
			_at.append(0.0 if _at.is_empty() else _at[-1])      # 줄이 바뀌는 자리
			_jolt.append(0.0)
			k += 1

	# 글이 t 초까지 나왔다. was 에서 한꺼번에 건너왔으면 그사이의 글자는 지금 나온 것이다.
	func mark(t: float, was: float) -> void:
		_now = t
		_fresh = true
		if t > was + 0.25:
			for i in _at.size():
				if _at[i] > was:
					_at[i] = t

	func _process_custom_fx(c: CharFXTransform) -> bool:
		if _fresh:
			_fresh = false
			_base = c.elapsed_time - _now
		var i: int = c.range.x
		if i >= _at.size():
			return true
		var age: float = c.elapsed_time - _base - _at[i]
		if _jolt[i] > 0.0 and age < SHAKE:
			var beat: float = floorf(maxf(age, 0.0) * BEAT) + float(i) * 0.37
			c.offset += Vector2(sin(beat * 12.99), cos(beat * 39.35)) * _jolt[i] * (1.0 - maxf(age, 0.0) / SHAKE)
		if share > 0.0:
			var edge: float = lerpf(1.0 + SOFT, -SOFT, share)
			var side: float = smoothstep(edge - SOFT, edge + SOFT, float(i) / maxf(float(_at.size() - 2), 1.0))
			c.color = c.color.lerp(Color(to, c.color.a), side * smoothstep(0.0, SINK, age))
		return true

# 이름표를 큰 글자의 글줄에 맞춘다.
static func seat(tag: Control, down: float) -> void:
	if down <= 0.0:
		tag.remove_theme_stylebox_override("normal")
		return
	var box := StyleBoxEmpty.new()
	box.content_margin_top = down
	tag.add_theme_stylebox_override("normal", box)
