class_name RivalSocketRig
extends MachineRig

# 라이벌의 제어 코어가 앉은 낮은 받침. 라이벌의 눈꺼풀과 같은 쇠 껍질 두 장이 장치를 감싸듯 벌어져 있다.
# 1막의 안테나 탑이 세로로 높은 것과 달리 이것은 바닥에 납작하고 넓다.
# 무너지면 껍질이 양옆으로 넘어가 눕고 빛이 꺼진다.

const SHELL := Color(0.355, 0.335, 0.455)
const SHELL_DEEP := Color(0.205, 0.19, 0.285)
const PLATE := Color(0.50, 0.475, 0.62)
const DARK := Color(0.09, 0.075, 0.14)
const LAMP := Color(0.70, 0.40, 1.0)
const LAMP_HOT := Color(0.92, 0.76, 1.0)

const BASE: int = 0
const OUT_L: int = 1
const OUT_R: int = 2
const IN_L: int = 3
const IN_R: int = 4
const CORE: int = 5

var _open: float = 0.0

func _init() -> void:
	head_top = -44.0
	middle = -18.0
	bounds = Rect2(-120.0, -90.0, 240.0, 110.0)
	edge_light = Vector3(0.95, 0.74, 1.30)      # 라이벌의 보라

func _leaves_body() -> bool:
	return false

func _paint_aura(_p: ActorPainter) -> void:
	pass

func _paint_mark(_p: ActorPainter) -> void:
	pass

func _watch_marks() -> void:
	pass

func _place_marks() -> void:
	pass

# 받침 가장자리에서 솟아 안쪽으로 휘는 껍질 한 장. 원점은 경첩이다. d 는 바깥 방향(-1 왼쪽, 1 오른쪽)
func _petal(p: ActorPainter, d: float, h: float, w: float, col: Color) -> void:
	p.shape(p.smooth([Vector2(3.0 * d, 3.0), Vector2(6.5 * d, -h * 0.42), Vector2(1.0 * d, -h * 0.80), Vector2(-w * d, -h),
			Vector2(-(w - 4.0) * d, -h * 0.80), Vector2(-4.0 * d, -h * 0.40), Vector2(-5.0 * d, 3.0)], 5), col)

func _paint(p: ActorPainter) -> void:
	p.outline = false
	p.bone = CORE
	p.chan = 1
	p.glow(Vector2(0.0, -22.0), 46.0, 34.0, Color(LAMP.r, LAMP.g, LAMP.b, 0.55), 1.8, 26, 5)
	p.chan = 0
	p.outline = true
	for id in [OUT_L, OUT_R]:
		p.bone = int(id)
		p.plate(2.6)
		p.dome = 0.6
		_petal(p, -1.0 if int(id) == OUT_L else 1.0, 43.0, 17.0, SHELL)
	# 장치 뒤의 둥근 심지
	p.bone = CORE
	p.plate(2.0)
	p.disc(Vector2(0.0, -20.0), 14.0, 14.0, SHELL_DEEP, 0.0, 24)
	p.outline = false
	p.lit(1.0, 1)
	p.disc(Vector2(0.0, -20.0), 10.6, 10.6, LAMP.darkened(0.35), 0.0, 22)
	p.disc(Vector2(0.0, -20.0), 6.0, 6.0, LAMP_HOT, 0.0, 18)
	p.chan = 0
	p.outline = true
	for id in [IN_L, IN_R]:
		var d: float = -1.0 if int(id) == IN_L else 1.0
		p.bone = int(id)
		p.plate(2.0)
		p.dome = 0.5
		_petal(p, d, 28.0, 11.0, PLATE)
		p.outline = false
		p.lit(1.0, 1)
		p.stroke([Vector2(1.6 * d, -5.0), Vector2(2.6 * d, -13.0), Vector2(-0.6 * d, -20.0)], 1.5, LAMP)
		p.chan = 0
		p.outline = true
	# 바닥 받침. 옆으로 길게 뻗는다.
	p.bone = BASE
	p.plate(1.4)
	p.shape(PackedVector2Array([Vector2(-50.0, 0.0), Vector2(-45.0, -8.0), Vector2(45.0, -8.0), Vector2(50.0, 0.0)]), SHELL_DEEP)
	p.shape(PackedVector2Array([Vector2(-40.0, -5.0), Vector2(-35.0, -11.0), Vector2(35.0, -11.0), Vector2(40.0, -5.0)]), SHELL)
	for s in [-1.0, 1.0]:
		var d: float = float(s)
		p.shape(PackedVector2Array([Vector2(50.0 * d, -5.0), Vector2(66.0 * d, -4.0), Vector2(70.0 * d, 0.0), Vector2(50.0 * d, 0.0)]), SHELL)
		p.outline = false
		p.lit(1.0, 1)
		p.stroke([Vector2(18.0 * d, -8.2), Vector2(31.0 * d, -8.2)], 1.7, LAMP)
		p.chan = 0
		p.emit = 0.0
		p.stroke([Vector2(44.0 * d, -4.2), Vector2(39.0 * d, -4.2)], 1.3, DARK)
		p.outline = true

# ── 3D 로 구운 몸 ─────────────────────────────────────────

func _sheet() -> String:
	return "rival_socket"

func _paint_baked(brush: BakedPainter) -> void:
	var p: MachinePainter = brush as MachinePainter
	p.outline = false
	p.bone = CORE
	p.chan = 1
	p.glow(Vector2(0.0, -22.0), 46.0, 34.0, Color(LAMP.r, LAMP.g, LAMP.b, 0.55), 1.8, 26, 5)
	p.put("base", BASE, Vector2.ZERO, -1.0)
	p.put("out_l", OUT_L, Vector2.ZERO, 0.0, 0.0, true)
	p.put("out_r", OUT_R, Vector2.ZERO, 0.0, 0.0, true)
	p.put("core", CORE, Vector2.ZERO, 0.6, 0.0, true)
	p.put("in_l", IN_L, Vector2.ZERO, 1.0, 0.0, true)
	p.put("in_r", IN_R, Vector2.ZERO, 1.0, 0.0, true)
	p.chan = 0
	p.outline = true

func _dress_baked() -> void:
	mat.set_shader_parameter("worn_p", PackedVector4Array([Vector4(CORE, 0.0, -22.0, 12.0)]))
	mat.set_shader_parameter("calm", 0.5)

func _pose(dt: float) -> void:
	var fallen: bool = b("_collapsed")
	var t: float = f("_col_t")
	var shake: float = sin(clock * 70.0) * 3.0 * (f("_jolt_t") / 0.22)
	# 처음 나올 때는 껍질이 닫혀 있다가 열린다.
	_open = ease_to(_open, 1.0, 5.0, dt)
	var ang: float = lerpf(-0.42, 0.0, _open) + 0.025 * sin(clock * 1.6)
	var drop: float = 0.0
	if fallen:
		# 넘어가 눕는다. 바닥에 닿으면 조금 튄다.
		var k: float = clampf(t / 0.55, 0.0, 1.0)
		drop = 1.42 * k * k - 0.12 * sin(clampf((t - 0.55) / 0.30, 0.0, 1.0) * PI)
	put(BASE, Vector2(shake * 0.3, 0.0))
	put(CORE, Vector2(shake, 6.0 * clampf(t / 0.6, 0.0, 1.0) if fallen else 0.0), 0.0, 1.0)
	for id in [OUT_L, IN_L, OUT_R, IN_R]:
		var d: float = -1.0 if int(id) == OUT_L or int(id) == IN_L else 1.0
		var inner: bool = int(id) == IN_L or int(id) == IN_R
		var at := Vector2(d * (27.0 if inner else 36.0) + shake, -8.0)
		put(int(id), at, d * (ang * (0.8 if inner else 1.0) + drop * (0.92 if inner else 1.0)))
	glow.x = 0.86 + 0.07 * sin(clock * 2.0) if not fallen else maxf(0.0, 1.0 - t / 0.4)
	if baked != "":
		mat.set_shader_parameter("worn_c", PackedVector4Array([Vector4(LAMP.r * glow.x * 1.1, LAMP.g * glow.x * 0.9, LAMP.b * glow.x * 1.3, 46.0)]))
