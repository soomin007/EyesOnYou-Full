class_name PadMark

# 컨트롤러 버튼 그림. 네모난 글쇠와 한눈에 갈리도록 실제 버튼의 모양대로 그린다. 조작 안내(UiHint)와 훈련장의 표지(KeySign)가 함께 쓴다.
# 이름은 엑스박스의 것으로 적어 두고, 쥔 컨트롤러에 적힌 대로 바꿔 그린다. 플레이스테이션은 도형이고, 닌텐도는 A 와 B, X 와 Y 의 자리가 반대다.

const TONE: Dictionary = {"A": Color(0.42, 0.84, 0.50), "B": Color(0.96, 0.46, 0.42), "X": Color(0.46, 0.68, 1.0), "Y": Color(0.98, 0.84, 0.40)}
const PS_TONE: Dictionary = {"A": Color(0.56, 0.72, 1.0), "B": Color(0.98, 0.48, 0.46), "X": Color(0.94, 0.58, 0.84), "Y": Color(0.44, 0.86, 0.72)}
const SWAPPED: Dictionary = {"A": "B", "B": "A", "X": "Y", "Y": "X"}
const PS_SIDE: Dictionary = {"LB": "L1", "RB": "R1", "LT": "L2", "RT": "R2"}
const NIN_SIDE: Dictionary = {"LB": "L", "RB": "R", "LT": "ZL", "RT": "ZR"}
const WAY: Dictionary = {"→": 0, "↓": 1, "←": 2, "↑": 3, "D-Pad": -1}
const BODY := Color(0.085, 0.10, 0.125)
const RIM := Color(0.62, 0.68, 0.76)
const INK := Color(0.93, 0.95, 0.98)

static func knows(t: String) -> bool:
	return TONE.has(t) or PS_SIDE.has(t) or WAY.has(t) or _stick(t) or t == "START"

static func _stick(t: String) -> bool:
	return t == "스틱" or t == "왼쪽 스틱"

# 쥐고 있는 컨트롤러의 갈래. 이름은 브라우저와 윈도우가 다르게 알려 주므로 만든 회사의 번호까지 본다.
static var told: String = ""      # 화면을 찍는 도구가 정한 갈래

static func brand() -> String:
	if told != "":
		return told
	var n: String = Input.get_joy_name(GameState.pad_id).to_lower()
	for w: String in ["054c", "playstation", "dualshock", "dualsense", "ps3", "ps4", "ps5", "sony"]:
		if n.contains(w):
			return "ps"
	for w: String in ["057e", "nintendo", "switch", "joy-con", "pro controller"]:
		if n.contains(w):
			return "nin"
	return "ps" if n == "wireless controller" else "xbox"

static func wide(t: String, h: float) -> float:
	if PS_SIDE.has(t):
		return h * 1.36
	return h * 1.5 if t == "START" else h

# mid 를 가운데로 높이 h 안에 그린다.
static func draw(ci: CanvasItem, t: String, mid: Vector2, h: float) -> void:
	var line: float = maxf(1.6, h * 0.065)
	if TONE.has(t):
		_face(ci, t, mid, h, line)
	elif WAY.has(t):
		_cross(ci, int(WAY[t]), mid, h, line)
	elif _stick(t):
		ci.draw_circle(mid, h * 0.47, BODY, true, -1.0, true)
		ci.draw_arc(mid, h * 0.47, 0.0, TAU, 40, Color(RIM, 0.75), line, true)
		ci.draw_circle(mid, h * 0.31, RIM.darkened(0.52), true, -1.0, true)
		ci.draw_arc(mid, h * 0.31, 0.0, TAU, 36, RIM, line, true)
		_write(ci, "L", mid, h * 0.40, INK)
	elif t == "START":
		_plate(ci, Rect2(mid - Vector2(h * 0.70, h * 0.32), Vector2(h * 1.40, h * 0.64)), [h, h, h, h], line)
		if brand() == "nin":
			_write(ci, "+", mid, h * 0.62, INK)
			return
		for k in 3:
			var y: float = mid.y + (float(k) - 1.0) * h * 0.145
			ci.draw_line(Vector2(mid.x - h * 0.20, y), Vector2(mid.x + h * 0.20, y), INK, line, true)
	else:
		# 어깨 단추는 바깥쪽 위가 둥글고, 방아쇠는 위가 더 솟아 있다.
		var tall: float = h * (0.92 if t.ends_with("T") else 0.70)
		var left: bool = t.begins_with("L")
		var out: float = tall * 0.62
		var near: float = tall * (0.40 if t.ends_with("T") else 0.20)
		_plate(ci, Rect2(mid - Vector2(h * 0.64, tall * 0.5), Vector2(h * 1.28, tall)), [out if left else near, near if left else out, h * 0.10, h * 0.10], line)
		var b: String = brand()
		_write(ci, str(PS_SIDE[t]) if b == "ps" else str(NIN_SIDE[t]) if b == "nin" else t, mid, h * 0.46, INK)

static func _face(ci: CanvasItem, t: String, mid: Vector2, h: float, line: float) -> void:
	var b: String = brand()
	var tone: Color = PS_TONE[t] if b == "ps" else RIM if b == "nin" else TONE[t]
	if h > 40.0 and UiKit.steel():
		SteelBox.stamp(ci, "round", mid)
	else:
		ci.draw_circle(mid, h * 0.47, tone.darkened(0.80), true, -1.0, true)
	ci.draw_arc(mid, h * 0.47 - line * 0.5, 0.0, TAU, 44, tone, line * 1.15, true)
	if b != "ps":
		_write(ci, str(SWAPPED[t]) if b == "nin" else t, mid, h * 0.60, tone.lightened(0.45))
		return
	var r: float = h * 0.21
	var c: Color = tone.lightened(0.25)
	match t:
		"A":
			ci.draw_line(mid - Vector2(r, r), mid + Vector2(r, r), c, line * 1.4, true)
			ci.draw_line(mid + Vector2(-r, r), mid + Vector2(r, -r), c, line * 1.4, true)
		"B":
			ci.draw_arc(mid, r * 1.10, 0.0, TAU, 32, c, line * 1.4, true)
		"X":
			ci.draw_rect(Rect2(mid - Vector2(r, r), Vector2(r, r) * 2.0), c, false, line * 1.4)
		_:
			var up: Vector2 = Vector2(0.0, -h * 0.02)
			ci.draw_polyline(PackedVector2Array([mid + up + Vector2(0.0, -r * 1.2), mid + up + Vector2(r * 1.14, r * 0.82), mid + up + Vector2(-r * 1.14, r * 0.82), mid + up + Vector2(0.0, -r * 1.2)]), c, line * 1.4, true)

# 십자 버튼. way 가 있으면 그쪽 날개만 밝다.
static func _cross(ci: CanvasItem, way: int, mid: Vector2, h: float, line: float) -> void:
	var a: float = h * 0.155
	var b: float = h * 0.47
	var pts: PackedVector2Array = []
	for v: Vector2 in [Vector2(-a, -b), Vector2(a, -b), Vector2(a, -a), Vector2(b, -a), Vector2(b, a), Vector2(a, a), Vector2(a, b), Vector2(-a, b), Vector2(-a, a), Vector2(-b, a), Vector2(-b, -a), Vector2(-a, -a)]:
		pts.append(mid + v)
	ci.draw_colored_polygon(pts, RIM.darkened(0.62))
	if way >= 0:
		var f: Vector2 = Vector2.from_angle(PI * 0.5 * float(way))
		var o: Vector2 = f.orthogonal()
		ci.draw_colored_polygon(PackedVector2Array([mid + f * a + o * a, mid + f * b + o * a, mid + f * b - o * a, mid + f * a - o * a]), INK)
	pts.append(pts[0])
	ci.draw_polyline(pts, RIM, line, true)

static func _plate(ci: CanvasItem, r: Rect2, round_: Array, line: float) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = BODY.lightened(0.05)
	s.border_color = RIM
	s.set_border_width_all(maxi(1, roundi(line)))
	var top: float = minf(r.size.x, r.size.y) * 0.5
	s.corner_radius_top_left = roundi(minf(float(round_[0]), top * 1.6))
	s.corner_radius_top_right = roundi(minf(float(round_[1]), top * 1.6))
	s.corner_radius_bottom_right = roundi(minf(float(round_[2]), top))
	s.corner_radius_bottom_left = roundi(minf(float(round_[3]), top))
	ci.draw_style_box(s, r)

static func _write(ci: CanvasItem, t: String, mid: Vector2, px: float, col: Color) -> void:
	var fs: int = maxi(8, roundi(px))
	var f: Font = UiKit.font(1)
	ci.draw_string(f, mid + Vector2(-f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5, fs * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
