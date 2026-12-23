class_name FalseVeilRig
extends MachineRig

# 거짓 VEIL의 눈. 라이벌의 초상(겹겹의 쇠 눈꺼풀과 보라 홍채)과 같은 얼굴이고, 둘레의 고리는 화면 오른쪽 위에 늘 떠 있는
# VEIL의 표식(눈금 열두 개와 십자)을 보라로 뒤집은 것이다. 같은 표식을 쓰고 있어서 거짓말이 그림으로 보인다.
#
# 고리가 나와 있으면 실물이라 맞고, 고리가 들어가고 몸이 가로줄로 성기면 그려 낸 그림이라 맞지 않는다.
# 장이 넘어갈수록 고리가 네 조각으로 벌어진다(1장 닫힘, 2장 틈, 3장 활짝).

const SHELL := Color(0.355, 0.335, 0.455)
const SHELL_DEEP := Color(0.205, 0.19, 0.285)
const PLATE := Color(0.50, 0.475, 0.62)
const DARK := Color(0.075, 0.06, 0.12)
const IRIS_DEEP := Color(0.40, 0.20, 0.72)
const IRIS_COL := Color(0.66, 0.38, 1.0)
const IRIS_HOT := Color(0.90, 0.72, 1.0)

const SHELL_B: int = 0
const SHELL_T: int = 1
const IRIS: int = 2
const PUPIL: int = 3
const LID_T: int = 4
const LID_B: int = 5
const ARC: int = 6              # 6~9 고리 네 조각
const TICKS: int = 10
const BALL: int = 11
const HAND: int = 12            # VEIL 표식의 바늘. 여기서는 거꾸로 돈다
const HALO: int = 13
const LID_M: int = 14           # 위 눈꺼풀의 뒤 장
const SOCKET: int = 15
const GLINT: int = 16           # 유리에 비친 점. 홍채가 돌아도 제자리에 있다. 구운 몸에만 있다

const RING: float = 55.0
const VEIL_BOX := Vector2(168.0, 136.0)   # 간섭을 거는 네모

# FalseVeil.State 와 같은 순서
const PHASED: int = 0
const TELE: int = 1
const SOLID: int = 2
const FLEE: int = 3
const WARP: int = 4
const DYING: int = 5

var _out: float = 0.0           # 고리가 나온 정도
var _part: float = 0.0          # 고리가 벌어진 정도
var _turn: float = 0.0
var _ghost: float = 1.0
var _tear: float = 0.0
var _pupil: float = 1.0
var _copy: BackBufferCopy = null
var _veil: ColorRect = null
var _veil_mat: ShaderMaterial = null

func _init() -> void:
	head_top = -60.0
	middle = 0.0
	flash_gain = 0.7
	edge_light = Vector3(1.15, 0.74, 1.70)      # 라이벌의 보라
	bounds = Rect2(-120.0, -120.0, 240.0, 240.0)

func mount(parent: Node2D, key: String) -> ActorRig:
	super.mount(parent, key)
	_copy = BackBufferCopy.new()
	_copy.copy_mode = BackBufferCopy.COPY_MODE_RECT
	add_child(_copy)
	_veil = ColorRect.new()
	_veil.size = VEIL_BOX
	_veil.position = -VEIL_BOX * 0.5
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil_mat = ShaderMaterial.new()
	_veil_mat.shader = load("res://assets/shaders/interference.gdshader") as Shader
	_veil_mat.set_shader_parameter("size", VEIL_BOX)
	_veil.material = _veil_mat
	add_child(_veil)
	return self

func _leaves_body() -> bool:
	return false

# BackBufferCopy 의 RECT 방식은 GL Compatibility 에서 rect 를 노드 좌표가 아니라 화면 좌표로 읽는다(Godot 4.6.1 에서 확인).
# 그래서 네모가 화면의 어디에 놓이는지 매 프레임 계산해서 넣는다. 가장자리 여유는 물리 보간으로 늦게 따라오는 몫이다.
func _copy_rect() -> Rect2:
	var to_screen: Transform2D = get_viewport().get_final_transform() * get_global_transform_with_canvas()
	return (to_screen * Rect2(-VEIL_BOX * 0.5, VEIL_BOX)).grow_individual(60.0, 24.0, 60.0, 24.0)

func _paint_aura(_p: ActorPainter) -> void:
	pass

func _paint_mark(_p: ActorPainter) -> void:
	pass

func _watch_marks() -> void:
	pass

func _place_marks() -> void:
	pass

# ── 그리기 ────────────────────────────────────────────────

func _at(a: float, r: float) -> Vector2:
	return Vector2(sin(a), -cos(a)) * r

# 아래위로 둥근 껍질 한 겹. 바깥 호(가로 w0, 높이 h0)와 안쪽 호(가로 w1, 높이 h1) 사이. side 가 -1 이면 위쪽.
func _crescent(w0: float, h0: float, w1: float, h1: float, side: float, drop: float = 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 17:
		var a: float = PI * float(k) / 16.0
		# 바깥도 눈초리가 뾰족하게 빠진다. 달걀이 아니라 눈으로 읽히게 하는 선이다.
		out.append(Vector2(-cos(a) * w0, side * pow(sin(a), 1.12) * h0 + drop))
	for k in 17:
		var a: float = PI * float(16 - k) / 16.0
		# 눈초리로 갈수록 가늘어지는 아몬드 모양
		out.append(Vector2(-cos(a) * w1, side * pow(sin(a), 1.25) * h1 + drop))
	return out

func _paint(p: ActorPainter) -> void:
	p.outline = false
	p.bone = HALO
	p.chan = 1
	p.glow(Vector2.ZERO, 92.0, 74.0, Color(IRIS_COL.r, IRIS_COL.g, IRIS_COL.b, 0.30), 1.8, 28, 6)
	p.chan = 0
	_paint_ring(p)
	p.outline = true
	# 눈알이 앉은 속
	p.bone = SOCKET
	p.plate(3.0)
	p.disc(Vector2.ZERO, 42.0, 31.0, DARK, 0.0, 36)
	p.outline = false
	p.bone = BALL
	# 흰자위 대신 겹겹의 조리개 날이 있다.
	p.plate(1.0)
	for i in 16:
		var a0: float = TAU * (float(i) + 0.08) / 16.0
		var a1: float = TAU * (float(i) + 0.92) / 16.0
		p.shape(PackedVector2Array([
				Vector2(sin(a0) * 17.5, -cos(a0) * 17.5), Vector2(sin(a0 + 0.12) * 37.5, -cos(a0 + 0.12) * 28.0),
				Vector2(sin(a1 + 0.12) * 37.5, -cos(a1 + 0.12) * 28.0), Vector2(sin(a1) * 17.5, -cos(a1) * 17.5)]),
				SHELL_DEEP.lerp(IRIS_DEEP, 0.12 if i % 2 == 0 else 0.26))
	p.outline = true
	_paint_iris(p)
	_paint_lids(p)
	_paint_shell(p)

func _paint_ring(p: ActorPainter) -> void:
	for i in 4:
		p.bone = ARC + i
		p.outline = true
		p.plate(0.8)
		var arc := PackedVector2Array()
		for k in 13:
			arc.append(_at(lerpf(-0.74, 0.74, float(k) / 12.0), RING + 2.1))
		for k in 13:
			arc.append(_at(lerpf(0.74, -0.74, float(k) / 12.0), RING - 2.1))
		p.shape(arc, SHELL_DEEP)
		p.outline = false
		p.lit(1.0, 2)
		var line: Array = []
		for k in 13:
			line.append(_at(lerpf(-0.71, 0.71, float(k) / 12.0), RING))
		p.stroke(line, 1.9, IRIS_COL)
		# 눈금 셋과 십자 끝
		for a in [-0.5236, 0.0, 0.5236]:
			var long: float = 5.6 if absf(float(a)) < 0.01 else 3.4
			p.stroke([_at(float(a), RING - long), _at(float(a), RING + long * 0.7)], 1.9 if long > 4.0 else 1.5, IRIS_HOT)
		p.glow(_at(0.0, RING), 15.0, 9.0, Color(IRIS_COL.r, IRIS_COL.g, IRIS_COL.b, 0.42), 2.0, 14)
		p.chan = 0
	p.bone = HAND
	p.lit(1.0, 2)
	p.stroke([_at(0.0, 41.0), _at(0.0, RING - 6.0)], 2.2, IRIS_HOT)
	p.disc(_at(0.0, RING - 6.0), 2.4, 2.4, IRIS_HOT, 0.0, 12)
	p.chan = 0

func _paint_iris(p: ActorPainter) -> void:
	p.bone = IRIS
	p.outline = false
	p.plate(1.4)
	p.disc(Vector2.ZERO, 19.4, 19.4, SHELL_DEEP, 0.0, 32)
	p.lit(1.0, 1)
	p.disc(Vector2.ZERO, 17.2, 17.2, IRIS_DEEP, 0.0, 32)
	p.disc(Vector2.ZERO, 12.4, 12.4, IRIS_COL, 0.0, 28)
	# 기계 홍채. 살 스물넷이 바깥으로 뻗는다.
	for i in 24:
		var a: float = TAU * float(i) / 24.0
		p.stroke([_at(a, 9.0), _at(a, 12.0 if i % 2 == 0 else 16.4)], 0.8, IRIS_DEEP.darkened(0.35) if i % 2 == 0 else IRIS_COL.lightened(0.15))
	var ring_in: Array = []
	for k in 25:
		ring_in.append(_at(TAU * float(k) / 24.0, 14.6))
	p.stroke(ring_in, 0.8, IRIS_DEEP.darkened(0.45))
	p.disc(Vector2.ZERO, 8.6, 8.6, IRIS_HOT, 0.0, 22)
	p.glow(Vector2.ZERO, 34.0, 34.0, Color(IRIS_COL.r, IRIS_COL.g, IRIS_COL.b, 0.40), 2.0, 24, 5)
	p.bone = PUPIL
	p.lit()
	p.disc(Vector2.ZERO, 7.0, 7.0, Color(0.035, 0.02, 0.07), 0.0, 22)
	p.bone = IRIS
	p.chan = 1
	p.disc(Vector2(-4.6, -5.2), 2.3, 2.0, Color(1.0, 0.97, 1.0), -0.5, 12)
	p.chan = 0
	p.emit = 0.0
	p.outline = true

# 속눈꺼풀. 바깥 껍질 밑으로 드나들며 눈을 감긴다. 위쪽은 두 장이 겹쳐 있어서 감을 때 차례로 내려온다.
# 앞 장(LID_T)은 눈의 윗선을 따라 휘고, 뒤 장(LID_M)은 아랫선에 맞는 완만한 선이라 다 감으면 편안히 감긴 눈이 된다.
func _paint_lids(p: ActorPainter) -> void:
	p.outline = false
	p.sep = 0.5
	p.bone = LID_B
	p.plate(2.4)
	p.dome = 0.7
	p.shape(_crescent(37.8, 35.6, 37.0, 15.5, 1.0), SHELL)
	p.stroke(_lid_line(15.5, 1.0), 1.4, PLATE)
	p.bone = LID_M
	p.plate(2.0)
	p.dome = 0.6
	var pts := PackedVector2Array()
	for k in 13:
		var x: float = lerpf(-33.0, 33.0, float(k) / 12.0)
		pts.append(Vector2(x, -24.0 + 4.0 * (1.0 - pow(x / 33.0, 2.0))))
	pts.append(Vector2(26.0, -36.0))
	pts.append(Vector2(-26.0, -36.0))
	p.shape(pts, SHELL.lerp(PLATE, 0.45))
	var low: Array = []
	for k in 13:
		var x: float = lerpf(-32.0, 32.0, float(k) / 12.0)
		low.append(Vector2(x, -25.0 + 4.0 * (1.0 - pow(x / 33.0, 2.0))))
	p.stroke(low, 1.4, PLATE.lightened(0.18))
	p.bone = LID_T
	p.plate(2.4)
	p.dome = 0.7
	p.shape(_crescent(37.8, 38.0, 37.0, 19.5, -1.0), PLATE)
	p.stroke(_lid_line(19.5, -1.0), 1.4, PLATE.lightened(0.30))
	p.sep = 0.0
	p.outline = true

func _lid_line(h: float, side: float) -> Array:
	var out: Array = []
	for k in 15:
		var a: float = lerpf(0.16, PI - 0.16, float(k) / 14.0)
		out.append(Vector2(-cos(a) * 37.4, side * (pow(sin(a), 1.25) * h + 1.3)))
	return out

# 바깥 껍질. 위아래 모두 두 겹이고 이음매가 바깥으로 벌어져 나간다. 이마의 쐐기판이 가장 앞에 있다.
func _paint_shell(p: ActorPainter) -> void:
	var seam: Color = SHELL_DEEP.darkened(0.45)
	p.bone = SHELL_B
	p.sep = 0.5
	p.plate(4.0)
	p.dome = 0.8
	p.shape(_crescent(48.5, 37.0, 37.0, 16.6, 1.0), SHELL_DEEP)
	p.outline = false
	p.plate(2.4)
	p.dome = 0.5
	p.shape(_crescent(42.0, 25.4, 37.6, 17.4, 1.0), SHELL)
	p.sep = 0.0
	for s in [-1.0, 1.0]:
		var d: float = float(s)
		p.stroke([Vector2(15.0 * d, 23.6), Vector2(19.0 * d, 33.4)], 0.9, seam)
		p.stroke([Vector2(31.0 * d, 16.6), Vector2(36.5 * d, 22.0)], 0.9, seam)
		p.disc(Vector2(25.5 * d, 25.6), 1.5, 1.5, seam, 0.0, 10)
	# 턱판
	p.plate(1.6)
	p.shape(PackedVector2Array([Vector2(-9.0, 27.4), Vector2(9.0, 27.4), Vector2(6.0, 35.6), Vector2(-6.0, 35.6)]), SHELL)
	p.outline = true
	p.bone = SHELL_T
	p.sep = 0.5
	p.plate(4.4)
	p.dome = 0.85
	p.shape(_crescent(50.0, 40.0, 37.0, 20.4, -1.0), SHELL)
	p.outline = false
	p.plate(2.6)
	p.dome = 0.55
	p.shape(_crescent(44.0, 29.4, 37.6, 21.2, -1.0), PLATE)
	p.sep = 0.0
	for s in [-1.0, 1.0]:
		var d: float = float(s)
		p.stroke([Vector2(17.0 * d, -27.0), Vector2(22.5 * d, -36.0)], 1.0, seam)
		p.stroke([Vector2(33.0 * d, -18.6), Vector2(39.5 * d, -25.0)], 1.0, seam)
		p.disc(Vector2(28.4 * d, -27.4), 1.7, 1.7, seam, 0.0, 10)
	# 이마의 쐐기판
	p.outline = true
	p.plate(2.0)
	p.shape(PackedVector2Array([Vector2(-12.0, -40.6), Vector2(12.0, -40.6), Vector2(7.6, -28.4), Vector2(0.0, -25.2), Vector2(-7.6, -28.4)]), PLATE.lightened(0.10))
	p.outline = false
	p.stroke([Vector2(-6.4, -34.0), Vector2(6.4, -34.0)], 0.9, seam)
	# 눈초리에서 새는 빛
	p.lit(1.0, 1)
	for s in [-1.0, 1.0]:
		p.stroke([Vector2(34.0 * float(s), 0.2), Vector2(47.0 * float(s), 0.4)], 1.5, IRIS_COL)
	p.chan = 0
	p.emit = 0.0
	p.outline = true

func _curve(w: float, h: float, side: float) -> Array:
	var out: Array = []
	for k in 15:
		var a: float = lerpf(0.22, PI - 0.22, float(k) / 14.0)
		out.append(Vector2(-cos(a) * w, side * sin(a) * h))
	return out

# ── 3D 로 구운 몸 ─────────────────────────────────────────

func _sheet() -> String:
	return "false_veil"

func _paint_baked(brush: BakedPainter) -> void:
	var p: MachinePainter = brush as MachinePainter
	p.outline = false
	p.bone = HALO
	p.chan = 1
	p.glow(Vector2.ZERO, 92.0, 74.0, Color(IRIS_COL.r, IRIS_COL.g, IRIS_COL.b, 0.30), 1.8, 28, 6)
	p.chan = 2
	for i in 4:
		p.put("arc", ARC + i, Vector2.ZERO, -2.0)
		p.bone = ARC + i
		p.glow(_at(0.0, RING), 15.0, 9.0, Color(IRIS_COL.r, IRIS_COL.g, IRIS_COL.b, 0.42), 2.0, 14)
	p.put("hand", HAND, Vector2.ZERO, -1.5)
	p.chan = 0
	p.put("socket", SOCKET, Vector2.ZERO, -1.0)
	p.put("blades", BALL, Vector2.ZERO, 0.0, 0.0, false, false)
	p.chan = 1
	p.put("iris", IRIS, Vector2.ZERO, 1.0, 0.0, true, false)
	p.bone = IRIS
	p.glow(Vector2.ZERO, 34.0, 34.0, Color(IRIS_COL.r, IRIS_COL.g, IRIS_COL.b, 0.40), 2.0, 24, 5)
	p.chan = 0
	p.put("pupil", PUPIL, Vector2.ZERO, 1.4, 0.0, false, false)
	p.bone = GLINT
	p.lit(1.0, 1)
	p.disc(Vector2(-4.6, -5.2), 2.3, 2.0, Color(1.0, 0.97, 1.0), -0.5, 12)
	p.chan = 0
	p.emit = 0.0
	# 눈꺼풀. 드리운 그늘이 홍채를 덮어 눈이 껍질 속에 앉아 보인다.
	p.put("lid_b", LID_B, Vector2.ZERO, 2.0, 0.0, true, false)
	p.put("lid_m", LID_M, Vector2.ZERO, 2.2, 0.0, true, false)
	p.put("lid_t", LID_T, Vector2.ZERO, 2.4, 0.0, true, false)
	p.chan = 1
	p.put("slit", SOCKET, Vector2.ZERO, 3.0, 0.0, false, false)
	p.chan = 0
	p.put("low", SHELL_B, Vector2.ZERO, 4.0, 0.0, true)
	p.put("top", SHELL_T, Vector2.ZERO, 4.2, 0.0, true)
	p.outline = true

func _dress_baked() -> void:
	# 껍질이 제 뒤의 고리와 살에 그늘을 떨군다
	mat.set_shader_parameter("bars", PackedVector4Array([Vector4(SOCKET + 100, -22.0, 22.0, 32.0)]))
	mat.set_shader_parameter("bar_z", PackedVector4Array([Vector4(4.0, 0.0, 0.0, 0.0)]))
	mat.set_shader_parameter("worn_p", PackedVector4Array([Vector4(IRIS, 0.0, 0.0, 12.0)]))
	mat.set_shader_parameter("calm", 0.35)

# ── 움직임 ────────────────────────────────────────────────

func _pose(dt: float) -> void:
	var state: int = int(f("state"))
	var chapter: int = int(f("chapter", 1.0))
	var t: float = f("_state_t")
	var lid: float = clampf(f("_lid"), 0.0, 1.0)
	var ghost_to: float = 0.0
	var show: float = 1.0
	var pupil_to: float = 1.0
	var out_to: float = 0.0
	var tear_to: float = 0.0
	match state:
		PHASED:
			ghost_to = 1.0
		TELE:
			var k: float = clampf(t / (0.5 if chapter == 2 else 0.7), 0.0, 1.0)
			ghost_to = 1.0 - k
			pupil_to = lerpf(1.0, 0.60, k)
			out_to = 0.35 * k
		SOLID:
			pupil_to = 0.60
			out_to = 1.0
		FLEE:
			ghost_to = 0.55
		WARP:
			ghost_to = 0.9
			tear_to = 1.0 - clampf(t / 0.45, 0.0, 1.0)
		DYING:
			show = 1.0 - clampf((f("_die_t") - 1.1) / 0.8, 0.0, 1.0)
			out_to = 1.0
			ghost_to = clampf((f("_die_t") - 0.5) / 1.2, 0.0, 1.0)
	_ghost = ease_to(_ghost, ghost_to, 16.0, dt)
	_tear = ease_to(_tear, tear_to, 14.0, dt)
	_out = ease_to(_out, out_to, 14.0 if out_to > _out else 7.0, dt)
	_pupil = ease_to(_pupil, pupil_to, 12.0, dt)
	_part = ease_to(_part, [0.0, 0.42, 1.0][clampi(chapter - 1, 0, 2)] + (0.8 if state == DYING else 0.0), 4.0, dt)
	_turn += dt * lerpf(0.16, 0.62, _part)
	var gaze := Vector2.ZERO
	var raw: Variant = host.get("_gaze")
	if raw != null:
		gaze = raw
	gaze = Vector2(clampf(gaze.x, -10.0, 10.0), clampf(gaze.y, -10.0, 10.0) * 0.55)
	hurt = clampf(f("_hit_flash_t") / 0.25, 0.0, 1.0)
	var bob := Vector2(0.0, sin(clock * 1.3) * 1.8 * (1.0 - _out))
	var flinch: float = hurt * 0.16
	glow.x = (0.62 + 0.38 * (1.0 - _ghost)) * (1.0 - 0.55 * lid)
	glow.y = clampf(_out * 1.1, 0.0, 1.0) * (0.86 + 0.14 * sin(clock * 3.0))
	put(HALO, bob)
	put(SOCKET, bob)
	put(BALL, bob + gaze * 0.62)
	# 위아래 껍질은 응시할 때 살짝 벌어진다.
	var wide: float = 1.4 * _out
	put(SHELL_T, bob + Vector2(0.0, -wide))
	put(SHELL_B, bob + Vector2(0.0, wide * 0.8))
	put(IRIS, bob + gaze, -clock * 0.10)
	put(PUPIL, bob + gaze * 1.12, 0.0, _pupil)
	var shut: float = clampf(lid + flinch, 0.0, 1.0)
	put(LID_T, bob + Vector2(0.0, 10.0 * shut - wide))
	put(LID_M, bob + Vector2(0.0, 23.5 * shut - wide))
	put(LID_B, bob + Vector2(0.0, -12.6 * shut + wide * 0.8))
	for i in 4:
		var a: float = PI * 0.5 * float(i) + _turn + _part * 0.10 * sin(clock * 0.9 + float(i) * 1.7)
		var out := Vector2(sin(a), -cos(a))
		# 들어가 있을 때는 껍질 뒤에 숨는다.
		put(ARC + i, bob + out * (_part * 9.0 * _out), a, lerpf(0.62, 1.0, _out))
	put(HAND, bob, -clock * 0.9, lerpf(0.62, 1.0, _out))
	modulate = Color.WHITE.lerp(Color(1.9, 1.7, 2.2), hurt * 0.42)
	mat.set_shader_parameter("weave", _ghost * 0.82)
	# 구운 몸은 비칠수록 셰이더가 일부러 진하게 그리므로, 사라질 때는 그만큼 미리 옅게 준다.
	mat.set_shader_parameter("fade", show if baked == "" else 1.0 - sqrt(1.0 - show))
	if baked != "":
		put(GLINT, bob + gaze * 1.06)
		mat.set_shader_parameter("worn_c", PackedVector4Array([Vector4(IRIS_COL.r * glow.x * 1.1, IRIS_COL.g * glow.x * 0.8, IRIS_COL.b * glow.x * 1.3, 40.0)]))
	if _veil != null:
		var on: bool = _ghost > 0.02 or _tear > 0.02
		_copy.visible = on
		_veil.visible = on
		if on:
			_copy.rect = _copy_rect()
			_veil_mat.set_shader_parameter("amount", _ghost * 0.85 * show)
			_veil_mat.set_shader_parameter("tear", _tear * show)
