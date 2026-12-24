class_name MapPieces
extends RefCounted

# 경로 지도의 조각들. 지도에서 불이 켜진 방(Spot), 그 방의 카드(choice), 고른 방까지 가는 길(Way), 단계 눈금(Strip).
# 카드에는 낱말과 값이 나란히 적힌다. 어느 카드에서나 같은 것이 같은 자리에 있어 후보끼리 견줄 수 있고,
# 색이나 도형의 뜻을 따로 풀어 주는 줄이 필요 없다.

const REWARD_MARK: Dictionary = {"xp": "xp", "record": "heal", "recon": "recon"}

# ── 후보 카드 ─────────────────────────────────────────────
# 이름, 위험, 보상. 오른쪽 위에는 누가 권하는 길인지 적는다. 단추 노릇과 켜지는 모양은 UiKit.card 가 맡는다.
static func choice(route: Dictionary, by_veil: bool, by_rival: bool, box: Vector2, tight: bool) -> Button:
	var hidden: bool = bool(route.get("hidden", false))
	var fs: int = UiKit.read_size(tight)
	var pad: float = 20.0 if not tight else 14.0
	var b: Button = UiKit.card()
	b.custom_minimum_size = box
	b.size = box
	var v: VBoxContainer = UiKit.column(4 if not tight else 0)
	v.name = "Facts"
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.position = Vector2(pad, 0.0)
	v.size = Vector2(box.x - pad * 2.0, box.y)
	b.add_child(v)
	var top: HBoxContainer = UiKit.row(UiKit.S2)
	top.name = "Top"
	v.add_child(top)
	top.add_child(UiKit.label(UiKit.plain(str(route.get("name", "?"))), UiKit.HEAD if not tight else UiKit.BODY, UiKit.TEXT, 1))
	if bool(route.get("challenge", false)):
		top.add_child(_chip("도전", fs))
	var push: Control = UiKit.gap(0.0)
	push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(push)
	if by_veil:
		top.add_child(_says("star", "VEIL 추천", "VEIL", UiKit.VEIL, fs))
	if by_rival:
		top.add_child(_says("unknown", "누군가의 추천", "???", UiKit.on_steel(UiKit.RIVAL, 0.22), fs))   # 누구인지는 아직 모른다
	# 낱말의 폭을 맞춰 두 줄의 값이 같은 자리에서 시작한다.
	var lead: float = maxf(UiKit.text_width("위험", fs), UiKit.text_width("보상", fs)) + (14.0 if not tight else 10.0)
	var risk: int = clampi(int(route.get("risk", 0)), 0, 3)
	v.add_child(_fact("위험", lead, fs, UiMark.of("unknown", fs, UiKit.TEXT) if hidden else UiMark.gauge("risk", risk, 3, fs - 2.0, UiKit.RISK[risk]), ""))
	var kind: String = str(route.get("reward_type", ""))
	if hidden:
		v.add_child(_fact("보상", lead, fs, UiMark.of("unknown", fs, UiKit.TEXT), ""))
	elif REWARD_MARK.has(kind):
		var hue: Color = {"xp": UiKit.XP, "record": UiKit.HEAL, "recon": UiKit.RECON}[kind]
		v.add_child(_fact("보상", lead, fs, UiMark.of(str(REWARD_MARK[kind]), fs, hue), RouteData.reward_type_label(kind)))
	return b

# 화면에 붙인 뒤에 부른다. 이름과 추천이 한 줄에 다 들어가지 않으면 이름을 조금 줄이고, 그래도 넘치면 추천에 누구인지만 남긴다.
# 끝내 넘친 폭을 돌려준다.
static func settle(b: Button) -> float:
	var v: Control = b.get_node("Facts") as Control
	var top: Control = v.get_node("Top") as Control
	var room: float = b.size.x - v.position.x * 2.0      # 글이 넘치면 v 의 폭도 따라 늘어나므로 카드의 폭으로 잰다
	var title: Label = top.get_child(0) as Label
	var px: int = title.get_theme_font_size("font_size")
	UiKit.fit(top, room, int(px * 0.86))
	var who: Label = top.get_node_or_null("Says/Who") as Label
	if who != null and top.get_combined_minimum_size().x > room:
		who.text = str(who.get_meta("brief"))
		(who.get_parent().get_child(0) as Control).visible = who.text != "???"      # 물음표가 넷이 되지 않게 한다
		title.add_theme_font_size_override("font_size", px)
		UiKit.fit(top, room, UiKit.NOTE)
	return maxf(0.0, v.get_combined_minimum_size().x - room)

# 가리키는 카드는 초점이 오기 전에도 켜져 있다. 지도가 뜬 뒤 1초 동안에는 초점이 없기 때문이다.
static func light(b: Button, on: bool) -> void:
	b.add_theme_stylebox_override("normal", SteelBox.of("key_on" if on else "key_rest") if UiKit.steel() else UiKit.plate("focus" if on else "normal"))

static func _fact(what: String, lead: float, fs: int, mark: UiMark, value: String) -> HBoxContainer:
	var r: HBoxContainer = UiKit.row(7)
	var l: Label = UiKit.label(what, fs, UiKit.on_steel(UiKit.SOFT, 0.40))
	l.custom_minimum_size.x = lead - 7.0
	r.add_child(l)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(mark)
	if value != "":
		r.add_child(UiKit.label(value, fs, UiKit.TEXT, 1))
	return r

static func _says(mark: String, body: String, brief: String, col: Color, fs: int) -> HBoxContainer:
	var r: HBoxContainer = UiKit.row(5)
	r.name = "Says"
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var m: UiMark = UiMark.of(mark, float(fs) * (1.3 if mark == "unknown" else 1.0), col)      # 물음표는 획만 있어 같은 크기면 별보다 작아 보인다
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(m)
	var who: Label = UiKit.label(body, fs, col, 1)
	who.name = "Who"
	who.set_meta("brief", brief)
	r.add_child(who)
	return r

static func _chip(body: String, fs: int) -> PanelContainer:
	var c := PanelContainer.new()
	c.add_theme_stylebox_override("panel", UiKit.plate("normal", 7.0, 1.0, UiKit.DANGER) if not UiKit.steel() else SteelBox.of("slot", 7.0, 2.0))
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(UiKit.label(body, fs, UiKit.on_steel(UiKit.DANGER, 0.32), 1))
	return c

# ── 글의 줄바꿈 ───────────────────────────────────────────
# 한국어를 폭에 맞춰 그냥 꺾으면 "도울 수 / 없습니다"처럼 한 덩어리가 갈라진다. 줄 수는 그대로 두고, 붙어 다니는 낱말을 떼지 않으면서
# 문장이나 쉼표에서 나뉘는 자리를 고른다. 떼지 않고는 앉힐 수 없을 때만 한 줄을 더 쓴다. 다른 말은 그대로 돌려준다.
const LEAN: Array = ["수", "때", "것", "겁", "거", "쪽", "줄", "뿐", "만큼", "곳", "칸", "채", "듯", "적", "번", "전에", "뒤에", "안에", "앞에",
	"위에", "밑에", "만에", "사이", "동안", "있", "없", "않", "말고", "하지", "하고", "하는", "합니다", "해요", "됩니다", "돼요"]      # 앞말에 기대는 낱말의 첫머리
const LEAD: Array = ["안", "못", "잘", "더", "덜", "한", "두", "세", "네", "제", "그", "이", "저", "다", "꼭", "첫", "새", "몇", "숨은"]      # 뒷말에 기대는 낱말
static func fold(raw: String, fs: int, width: float) -> String:
	var body: String = Loc.t(raw)
	if Loc.lang != "ko":
		return body
	var out: PackedStringArray = PackedStringArray()
	for line in body.split("\n"):
		out.append(_fold_line(line, fs, width - 2.0))
	return "\n".join(out)

static func _fold_line(line: String, fs: int, width: float) -> String:
	var f: Font = UiKit.font(0)
	var words: PackedStringArray = line.split(" ", false)
	var n: int = words.size()
	var gap: float = f.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var to := PackedFloat32Array([0.0])      # 앞에서부터 쌓은 폭
	for w in words:
		to.append(to[to.size() - 1] + f.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + gap)
	if to[n] - gap <= width:
		return line
	var least: int = 1
	var head: int = 0
	for k in range(1, n):
		if to[k + 1] - to[head] - gap > width:
			least += 1
			head = k
	var first: String = ""
	for rows in [least, least + 1]:
		var wide: int = n + 1
		var cost := PackedFloat32Array()     # cost[q * wide + j] = 낱말 j 개를 q 줄에 앉힌 값. 작을수록 좋다
		cost.resize((rows + 1) * wide)
		cost.fill(INF)
		cost[0] = 0.0
		var cut := PackedInt32Array()
		cut.resize((rows + 1) * wide)
		for q in range(1, rows + 1):
			for j in range(q, n + 1):
				for i in range(q - 1, j):
					var x: float = to[j] - to[i] - gap
					if cost[(q - 1) * wide + i] == INF or (x > width and j - i > 1):
						continue
					var slack: float = (width - x) / width
					var c: float = cost[(q - 1) * wide + i] + slack * slack * (1.0 if j < n else 0.35)
					if j < n:
						c += _seam(words[j - 1], words[j])
					if c < cost[q * wide + j]:
						cost[q * wide + j] = c
						cut[q * wide + j] = i
		var got: String = ""
		var end: int = n
		for q in range(rows, 0, -1):
			var from: int = cut[q * wide + end]
			got = " ".join(words.slice(from, end)) + ("\n" + got if got != "" else "")
			end = from
		if first == "":
			first = got
		if cost[rows * wide + n] < 2.0:
			return got
	return first

static func _seam(before: String, after: String) -> float:
	var tail: String = before.right(1)
	if ".?!,".contains(tail):
		return -0.12 if tail == "," else -0.30
	return 3.0 if before in LEAD or LEAN.any(func(t: String) -> bool: return after.begins_with(t)) else 0.0

# ── 지도의 방 ─────────────────────────────────────────────
# 불이 켜진 방 하나. 방 그림이 조작반의 창 속에 들어앉고 이름만 단다. 고른 방은 창 둘레의 등이 켜진다.
# 마우스와 손가락으로는 여기를 눌러도 되지만 키는 카드에서 카드로만 옮겨 다닌다.
class Spot:
	extends Button

	const INSET: float = 11.0

	var lit: bool = false
	var _name: Label = null
	var _frame: StyleBox
	var _frame_on: StyleBox

	func setup(title: String, fs: int) -> void:
		focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "focus", "pressed", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		if UiKit.steel():
			_frame = SteelBox.of("well")
			_frame_on = SteelBox.of("slot_on")
		else:
			var thin: StyleBoxFlat = UiKit.plate("normal")
			thin.draw_center = false
			thin.border_color = Color(UiKit.SOFT.r, UiKit.SOFT.g, UiKit.SOFT.b, 0.62)
			_frame = thin
			var on: StyleBoxFlat = UiKit.plate("focus")
			on.draw_center = false
			_frame_on = on
		_name = UiKit.ground(UiKit.label(title, fs, UiKit.TEXT, 1), 6, 0.9)
		add_child(_name)

	# 이름을 왼쪽 아래에 앉힌다. 폭이 좁은 승강로에서는 글자를 줄이고, 그래도 넘치면 두 줄로 적는다.
	func _ready() -> void:
		if _name == null:
			return
		var room: float = size.x - INSET * 2.0
		UiKit.fit(_name, room, UiKit.NOTE)
		if _name.get_combined_minimum_size().x > room:
			# 긴 낱말이 가운데서 꺾이지 않게, 모자라면 양옆의 여백부터 줄인다
			for w in Loc.t(_name.text).split(" "):
				room = maxf(room, minf(UiKit.font(1).get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.NOTE).x + 2.0, size.x - 6.0))
			_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_name.custom_minimum_size.x = room
			_name.size = Vector2(room, 1.0)
			_name.get_line_count()      # 폭이 정해진 뒤에 줄을 나눠 봐야 몇 줄 높이인지 안다
		_name.reset_size()
		_name.position = Vector2((size.x - room) * 0.5, size.y - _name.size.y - 7.0).round()

	# 이름이 방 밖으로 나간 만큼. 낱말이 가운데서 꺾인 것도 넘친 것으로 친다. 화면에 자리를 잡은 뒤에 부른다.
	func spill() -> float:
		var over: Vector2 = _name.get_rect().end - size + Vector2(1.0, 4.0)
		var split: int = _name.get_line_count() - Loc.t(_name.text).replace("-", "- ").split(" ").size()
		return maxf(maxf(over.x, over.y), maxf(-_name.position.y - 2.0, 9.0 * float(split)))

	func set_lit(on: bool) -> void:
		if lit != on:
			lit = on
			queue_redraw()

	func _draw() -> void:
		# 이름 뒤에만 그늘을 깐다. 방 그림의 밝은 창이나 화면이 글자 사이로 비치지 않게 한다.
		var top: float = _name.position.y - 16.0
		var ink: Color = Color(UiKit.INK.r, UiKit.INK.g, UiKit.INK.b, 0.74)
		var none: Color = Color(ink.r, ink.g, ink.b, 0.0)
		draw_polygon(PackedVector2Array([Vector2(1.0, top), Vector2(size.x - 1.0, top), Vector2(size.x - 1.0, _name.position.y + 6.0), Vector2(1.0, _name.position.y + 6.0)]),
			PackedColorArray([none, none, ink, ink]))
		draw_rect(Rect2(1.0, _name.position.y + 6.0, size.x - 2.0, size.y - _name.position.y - 7.0), ink)
		draw_style_box(_frame, Rect2(Vector2.ZERO, size))
		if lit:
			draw_style_box(_frame_on, Rect2(Vector2.ZERO, size))

# ── 가는 길 ───────────────────────────────────────────────
# 지금 선 곳에서 고른 방까지의 길 하나. 방 그림을 가로지르지 않고 방과 방 사이의 틈으로 간다.
# 고른 방이 바뀌면 새 길이 선 곳에서부터 뻗어 나간다.
class Way:
	extends Control

	const DOORS: Array = [Vector2(-6.0, 121.0), Vector2(-6.0, 257.0), Vector2(8.0, 179.0), Vector2(4.0, 452.0)]   # 구역마다 처음 들어서는 어귀(구역 좌표). 언제나 왼쪽 끝에서 들어온다
	const GAP: float = 17.0              # 방의 벽에서 틈 가운데까지
	const YARD: Rect2 = Rect2(-12.0, -4.0, 894.0, 538.0)   # 길이 다닐 수 있는 자리. 머리글과 카드 쪽으로는 나가지 않는다
	const GROW_T: float = 0.22

	var pts: PackedVector2Array = PackedVector2Array()
	var tone: Color = Color.WHITE
	var _t: float = 0.0
	var _grown: float = 1.0

	func lead(line: PackedVector2Array) -> void:
		if line == pts:
			return
		pts = line
		_grown = 0.0
		queue_redraw()

	func _process(delta: float) -> void:
		_t = fmod(_t + delta * 26.0, 15.0)
		_grown = minf(1.0, _grown + delta / GROW_T)
		queue_redraw()

	func _draw() -> void:
		if pts.is_empty():
			return
		var whole: float = 0.0
		for k in pts.size() - 1:
			whole += pts[k].distance_to(pts[k + 1])
		_dash(whole * _grown)
		if _grown >= 1.0 and pts.size() >= 2:
			var tip: Vector2 = pts[pts.size() - 1]
			var d: Vector2 = (tip - pts[pts.size() - 2]).normalized()
			var head: float = minf(11.0, tip.distance_to(pts[pts.size() - 2]) - 1.0)      # 마지막 토막이 짧으면 촉도 작다
			var side: Vector2 = d.orthogonal() * head * 0.62
			draw_colored_polygon(PackedVector2Array([tip + d * 2.0, tip - d * head + side, tip - d * head - side]), UiKit.VEIL)
		draw_circle(pts[0], 10.0, Color(0.0, 0.0, 0.0, 0.62), true, -1.0, true)
		draw_circle(pts[0], 7.5, tone, true, -1.0, true)
		draw_circle(pts[0], 3.2, UiKit.INK, true, -1.0, true)

	func _dash(upto: float) -> void:
		var walked: float = 0.0
		for k in pts.size() - 1:
			var a: Vector2 = pts[k]
			var n: float = a.distance_to(pts[k + 1])
			var d: Vector2 = (pts[k + 1] - a) / maxf(n, 0.001)
			var s: float = 0.0
			while s < n and walked + s < upto:
				var ph: float = fposmod(walked + s - _t, 15.0)
				var go: float = minf(minf(n - s, upto - walked - s), (9.0 - ph) if ph < 9.0 else (15.0 - ph))
				if ph < 9.0:
					draw_line(a + d * s, a + d * (s + go), Color(0.0, 0.0, 0.0, 0.5), 7.0, true)
					draw_line(a + d * s, a + d * (s + go), UiKit.VEIL, 3.6, true)
				s += maxf(go, 0.05)
			walked += n

	# 구역 좌표로 길을 찾는다. rects 는 그 구역의 방 전부, here 는 지금 선 방(없으면 크기가 0), door 는 구역의 어귀, goal 은 가려는 방이다.
	# 꺾인 데가 셋을 넘지 않는 길만 견주고, 짧고 덜 꺾인 것을 고른다. 갈 길이 없으면 빈 줄을 돌려준다.
	static func find(rects: Array, here: Rect2, door: Vector2, goal: Rect2) -> PackedVector2Array:
		if here.size.x > 0.0:
			var direct: PackedVector2Array = _direct(rects, here, goal)
			if not direct.is_empty():
				return direct
		var xs: Array = [door.x]
		var ys: Array = [door.y]
		for r in rects:
			var box: Rect2 = r
			xs.append_array([box.position.x - GAP, box.end.x + GAP])
			ys.append_array([box.position.y - GAP, box.end.y + GAP])
		var from: Array = [[door, door]]
		if here.size.x > 0.0:
			from = []
			for e in _exits(here):
				from.append([here.get_center(), e[1]])
		var best: PackedVector2Array = PackedVector2Array()
		var least: float = INF
		for s in from:
			for e in _exits(goal):
				var p: Vector2 = s[1]
				var q: Vector2 = e[1]
				var tries: Array = [[p, Vector2(p.x, q.y), q], [p, Vector2(q.x, p.y), q]]
				for x in xs:
					tries.append([p, Vector2(x, p.y), Vector2(x, q.y), q])
				for y in ys:
					tries.append([p, Vector2(p.x, y), Vector2(q.x, y), q])
				for t in tries:
					var line: PackedVector2Array = _straighten([s[0]] + (t as Array) + [e[0]])
					var cost: float = 34.0 * float(line.size() - 2)
					for k in line.size() - 1:
						cost += line[k].distance_to(line[k + 1])
					if cost < least and _clear(t as Array, rects):
						least = cost
						best = line
		return best

	# 바로 위아래나 옆에 있는 방으로는 꺾지 않고 곧장 간다.
	static func _direct(rects: Array, here: Rect2, goal: Rect2) -> PackedVector2Array:
		var c: Vector2 = here.get_center()
		var to: Vector2 = c
		var out: Vector2 = c
		if c.x > goal.position.x + 16.0 and c.x < goal.end.x - 16.0:
			to.y = goal.end.y if goal.end.y < c.y else goal.position.y
			out.y = here.position.y if to.y < c.y else here.end.y
		elif c.y > goal.position.y + 16.0 and c.y < goal.end.y - 16.0:
			to.x = goal.end.x if goal.end.x < c.x else goal.position.x
			out.x = here.position.x if to.x < c.x else here.end.x
		else:
			return PackedVector2Array()
		var d: Vector2 = (to - c).normalized() * 6.0
		return PackedVector2Array([c, to]) if _clear([out + d, to - d], rects) else PackedVector2Array()

	# 네 벽의 가운데. [벽, 그 바깥의 틈]
	static func _exits(r: Rect2) -> Array:
		var c: Vector2 = r.get_center()
		return [[Vector2(c.x, r.position.y), Vector2(c.x, r.position.y - GAP)], [Vector2(c.x, r.end.y), Vector2(c.x, r.end.y + GAP)],
			[Vector2(r.position.x, c.y), Vector2(r.position.x - GAP, c.y)], [Vector2(r.end.x, c.y), Vector2(r.end.x + GAP, c.y)]]

	static func _straighten(raw: Array) -> PackedVector2Array:
		var out: PackedVector2Array = PackedVector2Array()
		for v in raw:
			var p: Vector2 = v
			if not out.is_empty() and p.is_equal_approx(out[out.size() - 1]):
				continue
			if out.size() >= 2:
				var a: Vector2 = out[out.size() - 2]
				var b: Vector2 = out[out.size() - 1]
				if (is_equal_approx(a.x, b.x) and is_equal_approx(b.x, p.x)) or (is_equal_approx(a.y, b.y) and is_equal_approx(b.y, p.y)):
					out[out.size() - 1] = p
					continue
			out.append(p)
		return out

	static func _clear(way: Array, rects: Array) -> bool:
		for k in way.size() - 1:
			var a: Vector2 = way[k]
			var b: Vector2 = way[k + 1]
			if not YARD.has_point(a) or not YARD.has_point(b):
				return false
			var span: Rect2 = Rect2(a.min(b), (b - a).abs()).grow(5.0)
			for r in rects:
				if span.intersects(r as Rect2):
					return false
		return true

# ── 단계 눈금 ─────────────────────────────────────────────
# 지나온 칸은 차 있고, 지금 칸은 크고, 남은 칸은 비어 있다. 막 4부터 드러나는 칸은 보라색이다.
class Strip:
	extends Control

	const PITCH: float = 18.0
	const POP: float = 2.2               # 칸 하나가 튀어나와 제자리에 앉는 동안 다음 칸이 몇이나 따라 나오는지

	var total: int = 0
	var cur: int = 0
	var ext_start: int = 99
	var tone: Color = Color.WHITE
	var fade: float = 1.0                # 새로 드러나는 구간이 어디까지 나왔는지(0~1)

	# 지금까지 드러난 칸의 수. 단계의 총수도 이만큼만 적는다.
	func shown() -> int:
		if fade >= 1.0:
			return total
		var n: int = 0
		for k in total:
			n += 1 if k < ext_start or _out(k) > 0.0 else 0
		return n

	func _out(k: int) -> float:
		if k < ext_start or fade >= 1.0:
			return 1.0
		return clampf((fade * (float(total - ext_start) + POP) - float(k - ext_start)) / POP, 0.0, 1.0)

	func _draw() -> void:
		var pitch: float = size.x / maxf(1.0, float(total))
		var z: float = minf(1.0, pitch / PITCH * 1.1)      # 폰에서 눈금을 좁게 놓으면 점도 작아진다
		for k in total:
			var at: Vector2 = Vector2(pitch * (float(k) + 0.5), size.y * 0.5)
			var col: Color = UiKit.SOFT if k < ext_start else UiKit.RIVAL.lerp(UiKit.SOFT, 0.24)
			var out: float = _out(k)
			var big: float = 1.0 + (1.0 - out) * 2.4
			if out > 0.0 and out < 1.0:
				draw_circle(at, (4.0 + 16.0 * out) * z, Color(UiKit.RIVAL.r, UiKit.RIVAL.g, UiKit.RIVAL.b, 0.42 * (1.0 - out)), true, -1.0, true)
			if k == cur:
				draw_circle(at, 6.4 * z, tone, true, -1.0, true)
				draw_circle(at, 2.6 * z, UiKit.INK, true, -1.0, true)
			elif k < cur:
				draw_circle(at, 4.4 * z, col, true, -1.0, true)
			elif out > 0.0:
				draw_arc(at, 3.8 * big * z, 0.0, TAU, 24, col, 2.4 * z, true)
