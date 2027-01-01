class_name UiMark
extends Control

# 화면에 쓰는 작은 그림 표식. 별, 점, 화살표, 자물쇠처럼 글자 기호로 때우기 쉬운 것을 도형으로 그린다.
# 크기는 custom_minimum_size 로 정하고, 색은 col 하나를 바탕으로 쓴다. n 과 of 는 눈금(위험, 장치, 단계)에만 쓴다.
#
#   UiMark.of("star", 18, UiKit.VEIL)          UiMark.gauge("risk", 2, 3, 14, UiKit.DANGER)

var kind: String = "dot"
var col: Color = Color.WHITE
var n: int = 0
var total: int = 0
var gap: float = 4.0
var marks: Array = []                    # 칸마다 다르게 그리는 눈금(devices). 비어 있으면 앞에서부터 n 칸을 채운다

static func of(k: String, s: float, c: Color) -> UiMark:
	var m := UiMark.new()
	m.kind = k
	m.col = c
	m.custom_minimum_size = Vector2(s, s)
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	m.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return m

# 시설의 장치 다섯. VEIL 에게 맡긴 것은 차 있고, 끊은 것은 빈 칸에 금이 가 있고, 아직 정하지 않은 것은 비어 있다.
# of_run 은 그것을 적어 둔 사전이다. 적지 않으면 지금 하는 판의 것이다.
static func devices(s: float, c: Color, of_run: Dictionary = GameState.held) -> UiMark:
	var how: Array = GameState.device_marks(of_run)
	var m: UiMark = gauge("device", 0, how.size(), s, c)
	m.marks = how
	return m

func mark(to: Array) -> void:
	if to != marks:
		marks = to
		_lay(to.size())
		queue_redraw()

# 칸으로 된 눈금. risk = 경고 띠 조각, device = 마름모, tier = 네모 칸, seg = 가로 토막
static func gauge(k: String, filled: int, count: int, s: float, c: Color) -> UiMark:
	var m: UiMark = UiMark.of(k, s, c)
	m.n = filled
	m._lay(count)
	return m

# 칸의 수에 맞춰 폭을 잡는다.
func _lay(count: int) -> void:
	total = count
	var s: float = custom_minimum_size.y
	var w: float = {"risk": 0.95, "device": 0.92, "tier": 1.0, "seg": 2.4}.get(kind, 1.0) * s
	gap = maxf(3.0, s * (0.26 if kind != "seg" else 0.62))
	custom_minimum_size.x = w * count + gap * (count - 1) + (s * 0.36 if kind == "risk" else 0.0)

func fill_to(k: int) -> void:
	if k != n:
		n = k
		queue_redraw()

func recolor(c: Color) -> void:
	if c != col:
		col = c
		queue_redraw()

func _draw() -> void:
	var s: float = minf(size.x, size.y) if total == 0 else size.y
	var c: Vector2 = size * 0.5
	var r: float = s * 0.5
	match kind:
		"star":
			var pts: PackedVector2Array = PackedVector2Array()
			for k in 10:
				pts.append(c + Vector2(0.0, r * 0.06) + Vector2.from_angle(-PI * 0.5 + PI * 0.2 * k) * r * (0.98 if k % 2 == 0 else 0.42))
			_fill(pts, col)
		"dot":
			draw_circle(c, r * 0.62, col, true, -1.0, true)
		"lamp":
			# 둥근 등. 켜진 채로 있고 깜빡이지 않는다
			draw_circle(c, r * 0.96, Color(col, 0.20), true, -1.0, true)
			draw_circle(c, r * 0.66, Color(col, 0.34), true, -1.0, true)
			draw_circle(c, r * 0.44, col.lerp(Color.WHITE, 0.35), true, -1.0, true)
		"ring":
			draw_arc(c, r * 0.62, 0.0, TAU, 28, col, maxf(1.5, r * 0.2) + 1.25, true)
		"diamond", "xp":
			_fill(_diamond(c, r * 0.94), col)
			if kind == "xp":
				_fill(PackedVector2Array([c + Vector2(0.0, -r * 0.94), c + Vector2(r * 0.94, 0.0), c]), col.lerp(Color.WHITE, 0.45))
		"heal":
			var t: float = r * 0.34
			draw_rect(Rect2(c.x - t, c.y - r * 0.86, t * 2.0, r * 1.72), col)
			draw_rect(Rect2(c.x - r * 0.86, c.y - t, r * 1.72, t * 2.0), col)
		"recon", "eye":
			_eye(c, r, col)
		"unknown":
			var f: Font = UiKit.font(2)
			var fs: int = int(s * 0.92)
			var w: float = f.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(f, Vector2(c.x - w * 0.5, c.y + fs * 0.36), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		"check":
			draw_polyline(PackedVector2Array([c + Vector2(-r * 0.62, r * 0.02), c + Vector2(-r * 0.14, r * 0.50), c + Vector2(r * 0.68, -r * 0.50)]), col, maxf(2.0, r * 0.26) + 1.25, true)
		"cross":
			var d: float = r * 0.52
			draw_line(c + Vector2(-d, -d), c + Vector2(d, d), col, maxf(2.0, r * 0.24) + 1.25, true)
			draw_line(c + Vector2(-d, d), c + Vector2(d, -d), col, maxf(2.0, r * 0.24) + 1.25, true)
		"lock":
			# 고리의 다리가 몸통 위로 곧게 올라와야 작은 크기에서도 자물쇠로 읽힌다
			draw_rect(Rect2(c.x - r * 0.66, c.y - r * 0.04, r * 1.32, r * 0.92), col)
			var bow := PackedVector2Array([c + Vector2(-r * 0.40, 0.0)])
			for k in 13:
				bow.append(c + Vector2(0.0, -r * 0.46) + Vector2.from_angle(PI + PI * float(k) / 12.0) * r * 0.40)
			bow.append(c + Vector2(r * 0.40, 0.0))
			draw_polyline(bow, col, maxf(1.5, r * 0.20) + 1.25, true)
		"box":
			# 케이블 두 줄이 꽂힌 배전함. 가운데의 창이 비어 있다
			var pipe: float = maxf(1.6, r * 0.20)
			for side: float in [-1.0, 1.0]:
				draw_polyline(PackedVector2Array([c + Vector2(side * r * 0.95, -r * 0.88), c + Vector2(side * r * 0.30, -r * 0.88), c + Vector2(side * r * 0.30, -r * 0.30)]), col, pipe + 1.0, true)
			var t3: float = r * 0.28
			for q: Rect2 in [Rect2(-0.72, -0.36, 1.44, 0.0), Rect2(-0.72, 0.92, 1.44, 0.0)]:
				draw_rect(Rect2(c + q.position * r + Vector2(0.0, 0.0 if q.position.y < 0.0 else -t3), Vector2(q.size.x * r, t3)), col)
			for side2: float in [-0.72, 0.72 - 0.28]:
				draw_rect(Rect2(c + Vector2(side2 * r, -0.36 * r), Vector2(t3, 1.28 * r)), col)
		"exit":
			# 열린 문틀과 밖으로 나가는 화살표
			var t2: float = maxf(1.6, r * 0.20)
			draw_polyline(PackedVector2Array([c + Vector2(r * 0.10, -r * 0.40), c + Vector2(r * 0.10, -r * 0.84), c + Vector2(-r * 0.80, -r * 0.84),
				c + Vector2(-r * 0.80, r * 0.84), c + Vector2(r * 0.10, r * 0.84), c + Vector2(r * 0.10, r * 0.40)]), col, t2 + 1.25, true)
			_arrow(c + Vector2(r * 0.26, 0.0), r * 0.92, 0.0, col)
		"left", "right", "up", "down":
			_arrow(c, r, {"left": PI, "right": 0.0, "up": -PI * 0.5, "down": PI * 0.5}[kind], col)
		"risk", "device", "tier", "seg":
			_gauge(s)

func _gauge(s: float) -> void:
	var off: Color = Color(col.r, col.g, col.b, 0.42)
	var w: float = {"risk": 0.95, "device": 0.92, "tier": 1.0, "seg": 2.4}.get(kind, 1.0) * s
	for k in total:
		var x: float = (w + gap) * k
		var on: bool = k < n if marks.is_empty() else int(marks[k]) == 1
		var pts: PackedVector2Array
		match kind:
			"risk":
				var sl: float = s * 0.36
				pts = PackedVector2Array([Vector2(x + sl, 1.0), Vector2(x + sl + w, 1.0), Vector2(x + w, s - 1.0), Vector2(x, s - 1.0)])
			"device":
				pts = _diamond(Vector2(x + w * 0.5, s * 0.5), s * 0.46)
				if not marks.is_empty() and int(marks[k]) == 2:
					var at := Vector2(x + w * 0.5, s * 0.5)
					draw_line(at + Vector2(-s * 0.36, s * 0.36), at + Vector2(s * 0.36, -s * 0.36), off, maxf(1.4, s * 0.12), true)
			_:
				pts = PackedVector2Array([Vector2(x + 0.5, 0.5), Vector2(x + w - 0.5, 0.5), Vector2(x + w - 0.5, s - 0.5), Vector2(x + 0.5, s - 0.5)])
		if on:
			var c: Color = col
			if kind == "risk":
				c = UiKit.RISK[clampi(n, 0, 3)]
			_fill(pts, c)
		else:
			_outline(pts, off if kind != "risk" else Color(0.62, 0.66, 0.70, 0.55))

func _diamond(c: Vector2, r: float) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(0.0, -r), c + Vector2(r, 0.0), c + Vector2(0.0, r), c + Vector2(-r, 0.0)])

func _arrow(c: Vector2, r: float, a: float, tone: Color) -> void:
	var f: Vector2 = Vector2.from_angle(a)
	var o: Vector2 = f.orthogonal()
	draw_line(c - f * r * 0.62, c + f * r * 0.2, tone, maxf(1.6, r * 0.24) + 1.25, true)
	_fill(PackedVector2Array([c + f * r * 0.74, c + f * r * 0.02 + o * r * 0.50, c + f * r * 0.02 - o * r * 0.50]), tone)

func _eye(c: Vector2, r: float, tone: Color) -> void:
	var up: PackedVector2Array = PackedVector2Array()
	var dn: PackedVector2Array = PackedVector2Array()
	for k in 13:
		var t: float = float(k) / 12.0
		var x: float = lerpf(-r, r, t)
		var y: float = sin(t * PI) * r * 0.60
		up.append(c + Vector2(x, -y))
		dn.append(c + Vector2(x, y))
	draw_polyline(up, tone, maxf(1.6, r * 0.18) + 1.25, true)
	draw_polyline(dn, tone, maxf(1.6, r * 0.18) + 1.25, true)
	draw_circle(c, r * 0.30, tone, true, -1.0, true)

func _fill(pts: PackedVector2Array, tone: Color) -> void:
	draw_colored_polygon(pts, tone)
	var ring: PackedVector2Array = pts.duplicate()
	ring.append(pts[0])
	draw_polyline(ring, tone, 2.25, true)

func _outline(pts: PackedVector2Array, tone: Color, w: float = 1.5) -> void:
	var ring: PackedVector2Array = pts.duplicate()
	ring.append(pts[0])
	ring.append(pts[1])
	draw_polyline(ring, tone, w + 1.25, true)
