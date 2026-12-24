class_name MapPieces
extends RefCounted

# 경로 지도 위에 얹는 조각들. 고를 수 있는 방(Spot), 길(Lines), 단계 줄(Strip).

# ── 고를 수 있는 방 ───────────────────────────────────────
# 방 그림 전체가 버튼이다. 왼쪽 아래 원의 테두리 색이 위험도, 안의 도형이 보상 종류다.
class Spot:
	extends Button

	const MARK_GAP: float = 0.42         # 이름과 별 사이를 원 반지름에 견준 값. 1280x720 에서 10px 이다

	var risk: int = 0
	var kind: String = "unknown"
	var r: float = 24.0
	var lit: bool = false
	var line: HBoxContainer = null
	var tail: HBoxContainer = null
	var _name: Label = null
	var _shade: float = 0.0
	var _frame: StyleBox
	var _frame_on: StyleBox
	var _name_box: StyleBoxFlat = null

	func setup(title: String, risk_n: int, reward: String, fs: int, radius: float, marks: Array, chip: String) -> void:
		risk = risk_n
		kind = reward
		r = radius
		for st in ["normal", "hover", "focus", "pressed", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		if UiKit.steel():
			# 방 그림이 조작반의 창 속에 들어앉는다. 고른 방은 창 둘레의 등이 켜진다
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
		var m: UiMark = UiMark.of(reward, r * 0.98, UiKit.TEXT)
		m.size = m.custom_minimum_size
		m.position = _at() - m.size * 0.5
		add_child(m)
		var gap: int = int(round(r * MARK_GAP))
		line = UiKit.row(gap)
		if chip != "":
			var c := PanelContainer.new()
			c.add_theme_stylebox_override("panel", UiKit.plate("normal", 7.0, 1.0, UiKit.DANGER) if not UiKit.steel() else SteelBox.of("slot", 7.0, 2.0))
			c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c.add_child(UiKit.label(chip, UiKit.NOTE, UiKit.DANGER, 1))
			line.add_child(c)
		_name = UiKit.label(title, fs, UiKit.TEXT, 1)
		line.add_child(UiKit.ground(_name, 7, 0.9))
		tail = UiKit.row(gap)
		for e in marks:
			tail.add_child(UiMark.of(str(e[0]), fs + 1.0, e[1]))
		tail.visible = marks.size() > 0
		add_child(line)
		add_child(tail)

	# 이름도 별도 카드 밖으로 나가지 않게 앉힌다. 글자 폭은 화면에 붙은 뒤에야 바르게 재어진다.
	func _ready() -> void:
		if line == null:
			return
		line.reset_size()
		tail.reset_size()
		var gap: float = round(r * MARK_GAP)
		var room: float = size.x - 8.0
		var beside: float = _at().x + r + 8.0
		var whole: float = line.size.x + (gap + tail.size.x if tail.visible else 0.0)
		var y: float = _at().y
		if beside + line.size.x <= room:
			line.position = Vector2(beside, y - line.size.y * 0.5).round()
			if beside + whole > room:
				tail.position = Vector2(room - tail.size.x, 8.0).round()      # 낮은 카드. 별은 오른쪽 위 구석으로 간다
				return
		else:
			# 폭이 좁은 승강로. 이름을 원 위에 올린다.
			if 10.0 + line.size.x > room:
				_squeeze(room - 10.0)
			line.position = Vector2(10.0, y - r - line.size.y - 4.0).round()
			_shade = line.size.y + 14.0
			if 10.0 + whole > room:
				tail.position = Vector2(beside, y - tail.size.y * 0.5).round()
				return
		tail.position = Vector2(line.position.x + line.size.x + gap, line.position.y + (line.size.y - tail.size.y) * 0.5).round()

	# 원 위에 올려도 넘치는 이름. 세로로 긴 카드에서는 두 줄로 나누고, 낮은 카드에서는 글자를 조금 줄인다.
	func _squeeze(width: float) -> void:
		var fs: int = _name.get_theme_font_size("font_size")
		var body: String = Loc.t(_name.text)
		var cut: int = -1
		var best: float = INF
		for i in range(1, body.length() - 1):
			if body[i] == " " or body[i] == "\u200b":
				var w: float = maxf(UiKit.text_width(body.substr(0, i), fs), UiKit.text_width(body.substr(i + 1), fs))
				if w < best:
					best = w
					cut = i
		if cut > 0 and size.y > r * 2.0 + 90.0:
			_name.text = body.substr(0, cut) + "\n" + body.substr(cut + 1)
		for step in 4:
			line.reset_size()
			if line.size.x <= width:
				return
			_name.add_theme_font_size_override("font_size", fs - step - 1)
		line.reset_size()

	func _at() -> Vector2:
		return Vector2(r + 10.0, size.y - r - 10.0)

	# 길이 닿는 자리(부모 좌표)
	func port() -> Vector2:
		return position + _at()

	func set_lit(on: bool) -> void:
		if lit != on:
			lit = on
			queue_redraw()

	func _draw() -> void:
		var top: float = size.y - r * 2.0 - 20.0 - _shade
		var ink: Color = UiKit.INK
		draw_polygon(PackedVector2Array([Vector2(1, top), Vector2(size.x - 1, top), Vector2(size.x - 1, size.y - 1), Vector2(1, size.y - 1)]),
			PackedColorArray([Color(ink.r, ink.g, ink.b, 0.0), Color(ink.r, ink.g, ink.b, 0.0), Color(ink.r, ink.g, ink.b, 0.62), Color(ink.r, ink.g, ink.b, 0.62)]))
		# 이름 뒤. 방 그림의 밝은 창이나 화면이 글자 사이로 비치지 않게 한다.
		if _name_box == null:
			_name_box = UiKit.shade(0.0, 0.0, 0.66)
			_name_box.set_corner_radius_all(4)
		draw_style_box(_name_box, Rect2(line.position - Vector2(6.0, 1.0), line.size + Vector2(12.0, 2.0)))
		if UiKit.steel():
			draw_style_box(_frame, Rect2(Vector2.ZERO, size))
			if lit:
				draw_style_box(_frame_on, Rect2(Vector2.ZERO, size))
			SteelBox.stamp(self, "round", _at(), Color.WHITE if lit else Color(0.72, 0.72, 0.74), r / 23.0)
		else:
			draw_style_box(_frame_on if lit else _frame, Rect2(Vector2.ZERO, size))
			draw_circle(_at(), r, UiKit.PLATE_HI if lit else UiKit.PLATE, true, -1.0, true)
		draw_arc(_at(), r - 1.5, 0.0, TAU, 48, UiKit.RISK[clampi(risk, 0, 3)], 4.25, true)

# ── 길 ────────────────────────────────────────────────────
# 지나온 길은 실선, 갈 수 있는 길은 점선이다. 지금 고른 길만 시안이고 앞으로 흐른다.
class Lines:
	extends Control

	var past: PackedVector2Array = PackedVector2Array()
	var ways: Array = []                 # [{pts: PackedVector2Array, on: bool}]
	var here: Vector2 = Vector2.ZERO
	var tone: Color = Color.WHITE
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t = fmod(_t + delta * 26.0, 15.0)
		queue_redraw()

	func _draw() -> void:
		if past.size() >= 2:
			draw_polyline(past, Color(0, 0, 0, 0.55), 7.25, true)
			draw_polyline(past, Color(UiKit.SOFT.r, UiKit.SOFT.g, UiKit.SOFT.b, 0.75), 3.75, true)
		for pass_on in [false, true]:
			for e in ways:
				if bool(e["on"]) == pass_on:
					_dash(e["pts"], UiKit.VEIL if pass_on else Color(UiKit.SOFT.r, UiKit.SOFT.g, UiKit.SOFT.b, 0.72), 3.0 if pass_on else 2.0, _t if pass_on else 0.0)
		for k in range(0, past.size() - 1):
			draw_circle(past[k], 5.0, UiKit.INK, true, -1.0, true)
			draw_circle(past[k], 3.4, UiKit.SOFT, true, -1.0, true)
		draw_circle(here, 9.0, Color(0, 0, 0, 0.6), true, -1.0, true)
		draw_circle(here, 7.0, tone, true, -1.0, true)
		draw_circle(here, 3.0, UiKit.INK, true, -1.0, true)

	func _dash(pts: PackedVector2Array, col: Color, w: float, shift: float) -> void:
		var walked: float = -shift
		for k in pts.size() - 1:
			var a: Vector2 = pts[k]
			var b: Vector2 = pts[k + 1]
			var n: float = a.distance_to(b)
			var d: Vector2 = (b - a) / maxf(n, 0.001)
			var s: float = 0.0
			while s < n:
				var ph: float = fposmod(walked + s, 15.0)
				var go: float = minf(n - s, (9.0 - ph) if ph < 9.0 else (15.0 - ph))
				if ph < 9.0:
					draw_line(a + d * s, a + d * (s + go), Color(0, 0, 0, 0.5 * col.a), w + 3.0 + 1.25, true)
					draw_line(a + d * s, a + d * (s + go), col, w + 1.25, true)
				s += maxf(go, 0.05)
			walked += n

# ── 단계 줄 ───────────────────────────────────────────────
# 지나온 맵 이름, 지금, 아직 모르는 단계. 이름이 서로 닿을 만큼 촘촘하면 위아래로 엇갈려 적는다.
# 그래도 닿으면 오래된 이름부터 비운다. 지금 자리와 가장 가까운 이름은 늘 남는다.
class Strip:
	extends Control

	var names: Array = []
	var cur: int = 0
	var ext_start: int = 99
	var tone: Color = Color.WHITE
	var fade: float = 1.0                # 새로 드러나는 구간의 밝기

	func _draw() -> void:
		var n: int = names.size()
		if n == 0:
			return
		var f: Font = UiKit.font(0)
		var fs: int = UiKit.NOTE
		var pitch: float = size.x / n
		var zig: bool = pitch < 88.0
		var y: float = size.y * 0.5 if zig else 9.0
		for k in n - 1:
			var c: Color = Color(UiKit.SOFT.r, UiKit.SOFT.g, UiKit.SOFT.b, 0.80) if k < cur else UiKit.EDGE.lightened(0.10)
			if k + 1 >= ext_start:
				c = Color(UiKit.RIVAL.r, UiKit.RIVAL.g, UiKit.RIVAL.b, (0.70 if k < cur else 0.34) * fade)
			draw_line(Vector2(pitch * (k + 0.5) + 9.0, y), Vector2(pitch * (k + 1.5) - 9.0, y), c, 3.25, true)
		var seats: Dictionary = _seats(f, fs, pitch, y, zig)
		for k in n:
			var at: Vector2 = Vector2(pitch * (k + 0.5), y)
			var ext: bool = k >= ext_start
			var col: Color = UiKit.SOFT
			if ext:
				col = UiKit.RIVAL.lerp(UiKit.SOFT, 0.30)
			if k < cur:
				draw_circle(at, 5.0, col, true, -1.0, true)
			elif k == cur:
				col = tone
				draw_circle(at, 7.0, tone, true, -1.0, true)
				draw_circle(at, 3.0, UiKit.INK, true, -1.0, true)
			else:
				col.a = 0.95 * (fade if ext else 1.0)
				draw_arc(at, 4.5, 0.0, TAU, 20, col, 2.85, true)
			if seats.has(k):
				draw_string(f, seats[k] as Vector2, Loc.t(str(names[k])), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

	# 이름마다 앉을 자리. 지금부터 뒤로 거슬러 가며 앉히고, 옆 이름과 12px 보다 가까워지면 반대쪽 줄을 써 본다.
	func _seats(f: Font, fs: int, pitch: float, y: float, zig: bool) -> Dictionary:
		var out: Dictionary = {}
		var taken: Array = [[], []]      # 아래 줄, 위 줄에 놓인 [왼쪽, 오른쪽]
		var order: Array = [cur]
		for k in range(cur - 1, -1, -1):
			order.append(k)
		for k in range(cur + 1, names.size()):
			order.append(k)
		for k in order:
			var tw: float = f.get_string_size(Loc.t(str(names[k])), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var x: float = clampf(pitch * (float(k) + 0.5) - tw * 0.5, 0.0, maxf(0.0, size.x - tw))
			for row in ([int(k) % 2, 1 - int(k) % 2] if zig else [0]):
				var free: bool = true
				for t in taken[row]:
					if x < float(t[1]) + 12.0 and x + tw > float(t[0]) - 12.0:
						free = false
				if free:
					(taken[row] as Array).append([x, x + tw])
					out[k] = Vector2(x, y + 24.0 if row == 0 else y - 13.0)
					break
		return out
