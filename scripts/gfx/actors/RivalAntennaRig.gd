class_name RivalAntennaRig
extends MachineRig

# 라이벌의 안테나 탑. 벌린 다리 사이에 교란 장치가 앉아 있고, 꼭대기의 접시가 하늘을 보며 돈다.
# 가장자리를 따라 도는 보라 등이 "켜져 있다"는 뜻이고, 꺼진 탑은 등이 꺼지고 접시가 고개를 숙인다.
# 무너지면 탑의 위 절반이 꺾여 늘어지고 접시가 바닥에 떨어져 잔해로 남는다.

const STEEL := Color(0.40, 0.375, 0.50)
const STEEL_DEEP := Color(0.22, 0.20, 0.30)
const DISH := Color(0.52, 0.49, 0.64)
const DARK := Color(0.09, 0.075, 0.14)
const LAMP := Color(0.70, 0.40, 1.0)
const LAMP_HOT := Color(0.92, 0.76, 1.0)

const BASE: int = 0
const MAST_L: int = 1
const MAST_U: int = 2
const BOWL: int = 3
const FEED: int = 4
const RIM: int = 5              # 5~12 가장자리를 도는 등 여덟 개
const LAMP_COUNT: int = 8

const TALL: float = 200.0
const JOINT: float = 124.0      # 꺾이는 마디의 높이
const APEX: float = 74.0        # 다리가 모이는 높이

var _side: float = 1.0
var _droop: float = 0.0
var _hang: float = 0.0
var _hang_v: float = 0.0

func _init() -> void:
	head_top = -TALL
	middle = -90.0
	bounds = Rect2(-150.0, -260.0, 300.0, 290.0)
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

# 두 기둥 사이를 엇갈린 살로 이은 철탑 한 구간
func _truss(p: ActorPainter, y0: float, y1: float, w0: float, w1: float, steps: int) -> void:
	p.outline = false
	p.plate(0.5)
	for i in steps:
		var k0: float = float(i) / float(steps)
		var k1: float = float(i + 1) / float(steps)
		var a: float = -1.0 if i % 2 == 0 else 1.0
		p.stroke([Vector2(a * lerpf(w0, w1, k0), lerpf(y0, y1, k0)), Vector2(-a * lerpf(w0, w1, k1), lerpf(y0, y1, k1))], 1.7, STEEL_DEEP)
	p.outline = true
	for s in [-1.0, 1.0]:
		p.stroke([Vector2(float(s) * w0, y0), Vector2(float(s) * w1, y1)], 3.0, STEEL)

func _paint(p: ActorPainter) -> void:
	# 다리와 발판
	p.bone = BASE
	p.outline = true
	p.plate(1.0)
	for s in [-1.0, 1.0]:
		var d: float = float(s)
		p.shape(PackedVector2Array([Vector2(27.0 * d, -5.0), Vector2(47.0 * d, -5.0), Vector2(50.0 * d, 0.0), Vector2(24.0 * d, 0.0)]), STEEL_DEEP)
		p.limb(Vector2(37.0 * d, -4.0), Vector2(9.0 * d, -APEX), 3.0, 2.3, STEEL)
		p.outline = false
		p.stroke([Vector2(29.0 * d, -25.0), Vector2(17.6 * d, -31.0), Vector2(11.4 * d, -67.0)], 1.7, STEEL_DEEP)
		p.outline = true
	p.stroke([Vector2(-20.4, -46.0), Vector2(20.4, -46.0)], 2.4, STEEL_DEEP)
	p.shape(p.rounded([Vector2(-14.0, -APEX - 5.0), Vector2(14.0, -APEX - 5.0), Vector2(12.0, -APEX + 5.0), Vector2(-12.0, -APEX + 5.0)], 1.5), STEEL)
	# 철탑. 마디에서 둘로 나뉜다.
	p.bone = MAST_L
	_truss(p, -APEX - 4.0, -JOINT, 9.0, 7.0, 4)
	p.shape(p.rounded([Vector2(-9.6, -JOINT - 3.0), Vector2(9.6, -JOINT - 3.0), Vector2(9.6, -JOINT + 3.0), Vector2(-9.6, -JOINT + 3.0)], 1.2), STEEL)
	p.bone = MAST_U
	_truss(p, 0.0, -(TALL - JOINT) + 8.0, 7.0, 4.6, 5)
	p.lit(1.0, 1)
	p.disc(Vector2(0.0, -34.0), 2.0, 2.0, LAMP, 0.0, 10)
	p.chan = 0
	# 접시. 그릇, 안쪽, 가장자리 순서다.
	p.bone = BOWL
	p.plate(1.2)
	p.shape(p.rounded([Vector2(-6.4, 10.0), Vector2(-5.0, -2.0), Vector2(5.0, -2.0), Vector2(6.4, 10.0)], 1.5), STEEL_DEEP)
	p.plate(3.0)
	p.dome = 0.6
	var bowl := PackedVector2Array()
	for k in 17:
		var x: float = lerpf(-31.0, 31.0, float(k) / 16.0)
		bowl.append(Vector2(x, -13.0 + 15.0 * (1.0 - pow(absf(x) / 31.0, 2.2))))
	p.shape(bowl, DISH)
	p.outline = false
	for x in [-15.0, 15.0]:
		p.stroke([Vector2(float(x) * 1.25, -11.0), Vector2(float(x) * 0.5, 1.0)], 1.0, STEEL)
	p.outline = true
	p.plate(1.0)
	p.disc(Vector2(0.0, -13.0), 31.0, 7.0, DISH.lightened(0.12), 0.0, 32)
	p.outline = false
	p.disc(Vector2(0.0, -12.6), 27.6, 5.2, DARK, 0.0, 30)
	p.lit(1.0, 1)
	p.disc(Vector2(0.0, -12.2), 17.0, 3.2, LAMP.darkened(0.45), 0.0, 24)
	p.glow(Vector2(0.0, -14.0), 34.0, 15.0, Color(LAMP.r, LAMP.g, LAMP.b, 0.55), 1.8, 24, 5)
	p.chan = 0
	p.outline = true
	p.bone = FEED
	p.plate(0.6)
	p.stroke([Vector2(-10.0, 1.0), Vector2(0.0, -14.0)], 1.5, STEEL)
	p.stroke([Vector2(10.0, 1.0), Vector2(0.0, -14.0)], 1.5, STEEL)
	p.disc(Vector2(0.0, -15.0), 3.8, 3.8, STEEL_DEEP, 0.0, 14)
	p.outline = false
	p.lit(1.0, 1)
	p.disc(Vector2(0.0, -15.0), 2.7, 2.7, LAMP_HOT, 0.0, 12)
	p.glow(Vector2(0.0, -15.0), 13.0, 13.0, Color(LAMP.r, LAMP.g, LAMP.b, 0.75), 2.0, 16)
	for i in LAMP_COUNT:
		p.bone = RIM + i
		p.disc(Vector2.ZERO, 1.9, 1.5, LAMP_HOT, 0.0, 10)
		p.glow(Vector2.ZERO, 7.0, 6.0, Color(LAMP.r, LAMP.g, LAMP.b, 0.75), 2.0, 12)
	p.chan = 0
	p.outline = true

# ── 3D 로 구운 몸 ─────────────────────────────────────────

func _sheet() -> String:
	return "rival_antenna"

func _paint_baked(brush: BakedPainter) -> void:
	var p: MachinePainter = brush as MachinePainter
	p.chan = 1
	p.put("horn", BASE, Vector2.ZERO, -1.0)
	p.put("legs", BASE)
	p.put("mast_u", MAST_U, Vector2.ZERO, 0.4)
	p.put("mast_l", MAST_L, Vector2.ZERO, 0.6)
	p.outline = false
	p.bone = MAST_U
	p.glow(Vector2(0.0, -34.0), 9.0, 9.0, Color(LAMP.r, LAMP.g, LAMP.b, 0.70), 2.0, 14)
	p.put("dish", BOWL, Vector2.ZERO, 1.0, 0.0, true)
	p.bone = BOWL
	p.glow(Vector2(0.0, -14.0), 34.0, 15.0, Color(LAMP.r, LAMP.g, LAMP.b, 0.40), 1.8, 24, 5)
	p.put("feed", FEED, Vector2.ZERO, 1.4)
	p.bone = FEED
	p.glow(Vector2(0.0, -15.0), 14.0, 14.0, Color(LAMP.r, LAMP.g, LAMP.b, 0.75), 2.0, 16)
	p.lit(1.0, 1)
	for i in LAMP_COUNT:
		p.bone = RIM + i
		p.disc(Vector2.ZERO, 1.9, 1.5, LAMP_HOT, 0.0, 10)
		p.glow(Vector2.ZERO, 7.0, 6.0, Color(LAMP.r, LAMP.g, LAMP.b, 0.75), 2.0, 12)
	p.chan = 0
	p.emit = 0.0
	p.outline = true

func _dress_baked() -> void:
	mat.set_shader_parameter("worn_p", PackedVector4Array([Vector4(FEED, 0.0, -10.0, 14.0), Vector4(BASE, 0.0, -34.0, 16.0)]))
	mat.set_shader_parameter("calm", 0.5)

func _pose(dt: float) -> void:
	var power: float = f("_boot_t", 1.0) if b("powered") else 0.0
	var fallen: bool = b("_collapsed")
	var t: float = f("_col_t")
	if clock <= dt * 1.5:
		_side = 1.0 if host.global_position.x < 1200.0 else -1.0
		_droop = 0.0 if power > 0.0 else 1.0
	var size: float = 0.55 if b("small") else 1.0
	scale = Vector2(size, size)
	_droop = ease_to(_droop, 0.0 if power > 0.0 else 1.0, 3.0, dt)
	var jolt: float = f("_jolt_t") / 0.22
	var shake: float = sin(clock * 70.0) * 3.0 * jolt
	put(BASE, Vector2.ZERO)
	put(MAST_L, Vector2(shake * 0.4, 0.0), shake * 0.004)
	# 꺾인 위쪽은 무게로 처졌다가 몇 번 흔들리고 멈춘다.
	var hang_to: float = 0.0
	if fallen and t > 0.16:
		hang_to = 2.25 * _side
		_hang_v += ((hang_to - _hang) * 26.0 - _hang_v * 3.4) * minf(dt, 0.05)
		_hang += _hang_v * minf(dt, 0.05)
	var joint := Vector2(shake * 0.8, -JOINT)
	put(MAST_U, joint, _hang + shake * 0.010)
	var up: float = TALL - JOINT - 4.0
	var head_at: Vector2 = joint + Vector2(sin(_hang), -cos(_hang)) * up
	var tilt: float = _side * 0.62 * _droop + sin(clock * 0.8) * 0.07 * (1.0 - _droop) + _hang + shake * 0.03
	if fallen:
		# 접시는 마디가 꺾이기 전에 먼저 떨어져 나가 테두리부터 바닥에 부딪히고, 한 번 튀면서 엎어진다.
		var land: float = 0.78
		var from := Vector2(0.0, -TALL + 4.0)
		var rest := Vector2(_side * 58.0, -27.0)
		if t < land:
			var k: float = t / land
			head_at = Vector2(lerpf(from.x, rest.x, k), lerpf(from.y, rest.y, k * k))
			tilt = _side * 2.6 * k
		else:
			var h: float = clampf((t - land) / 0.42, 0.0, 1.0)
			head_at = rest + Vector2(_side * 16.0 * h, 14.0 * h - 15.0 * sin(h * PI))
			tilt = _side * lerpf(2.6, PI, h)
	put(BOWL, head_at, tilt)
	var rot := Vector2(cos(tilt), sin(tilt))
	put(FEED, head_at + Vector2(12.0 * rot.y, -12.0 * rot.x), tilt, 1.0 if not fallen else 0.0)
	glow.x = power * (0.86 + 0.14 * sin(clock * 2.1)) if not fallen else maxf(0.0, 1.0 - t / 0.35)
	if baked != "":
		# 접시의 등과 다리 사이의 장치가 탑을 보라로 물들인다
		var lit := Vector3(LAMP.r, LAMP.g * 0.8, LAMP.b * 1.2) * glow.x
		mat.set_shader_parameter("worn_c", PackedVector4Array([Vector4(lit.x * 0.9, lit.y * 0.9, lit.z * 0.9, 34.0), Vector4(lit.x * 0.7, lit.y * 0.7, lit.z * 0.7, 46.0)]))
	var spin: float = f("_spin")
	for i in LAMP_COUNT:
		var a: float = spin + TAU * float(i) / float(LAMP_COUNT)
		var c := Vector2(cos(a) * 29.6, -13.0 + sin(a) * 6.2)
		# 뒤로 돌아간 등은 접시 테두리 너머라 작게 보인다.
		put(RIM + i, head_at + Vector2(c.x * rot.x - c.y * rot.y, c.x * rot.y + c.y * rot.x), tilt, lerpf(0.55, 1.0, 0.5 + 0.5 * sin(a)))
