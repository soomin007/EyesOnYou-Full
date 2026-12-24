class_name DroneRig
extends MachineRig

# 드론. 양옆 회전날개로 떠 있는 남보라 육각 기체. 앞쪽에 큰 외눈이 달려 요원을 따라 눈동자를 굴린다.
# 배 밑 집게에 폭탄이 보이면 곧 떨어뜨린다는 뜻이다. 떨어뜨리고 나면 다시 차오를 때까지 집게가 비어 있다.
# 가는 쪽으로 몸을 기울이므로 멈춰 서는 순간(투하)이 눈에 보인다.

const INDIGO := Color(0.40, 0.42, 0.98)
const INDIGO_DEEP := Color(0.30, 0.31, 0.76)
const STEEL := Color(0.52, 0.54, 0.62)
const DARK := Color(0.155, 0.16, 0.235)
const IRIS := Color(0.86, 0.92, 1.0)            # VEIL 의 시안과 헷갈리지 않게 거의 흰색으로 둔다
const BOMB := Color(0.85, 0.40, 0.17)

const HULL: int = 0
const ROTOR_L: int = 1
const ROTOR_R: int = 2
const EYE_BONE: int = 3
const BOMB_BONE: int = 4
const CLAW_L: int = 5
const CLAW_R: int = 6
const STREAK_L: int = 7
const STREAK_R: int = 8
# 구운 몸에만 있는 뼈. 도는 동안의 번진 원판과 멎은 날개를 바꿔 보여 준다.
const DISC_L: int = 9
const DISC_R: int = 10
const BLADE_L: int = 11
const BLADE_R: int = 12

var _lean: float = 0.0
var _bob: float = 0.0
var _look: Vector2 = Vector2(1.0, 0.2)
var _load: float = 1.0
var _open: float = 0.0
var _cd: float = 0.0
var _spin: float = 0.0
var _dead_at: Vector2 = Vector2.ZERO
var _dead_ang: float = 0.0
var _dead_w: float = 0.0
var _bounced: bool = false

func _init() -> void:
	head_top = -17.0
	middle = 0.0
	ground_gap = 7.0
	thud = "shell_fall"
	thud_at = 0.0

func _paint(p: ActorPainter) -> void:
	_paint_rotor(p, ROTOR_L, STREAK_L)
	_paint_rotor(p, ROTOR_R, STREAK_R)
	# 배에 매단 폭탄
	p.bone = BOMB_BONE
	p.cloth(2.4)
	p.dome = 0.7
	p.disc(Vector2(0.0, 0.0), 3.7, 3.9, BOMB)
	p.outline = false
	p.plate(0.5)
	p.shape(p.box(-1.5, -4.8, 1.5, -3.2, 0.3), DARK)
	p.lamp(Vector2(1.1, 0.4), 0.9, Color(1.0, 0.86, 0.45), 4.0, 0.6)
	p.outline = true
	for side in [CLAW_L, CLAW_R]:
		var s: float = -1.0 if int(side) == CLAW_L else 1.0
		p.bone = int(side)
		p.plate(0.5)
		p.shape(p.rounded([Vector2(-1.0 * s, -0.8), Vector2(1.2 * s, -0.6), Vector2(3.0 * s, 3.4), Vector2(1.6 * s, 7.2), Vector2(0.2 * s, 6.4), Vector2(1.2 * s, 3.6)], 0.4), STEEL.darkened(0.15))
	_paint_hull(p)

func _paint_rotor(p: ActorPainter, bone_id: int, streak: int) -> void:
	p.bone = bone_id
	p.plate(0.8)
	# 회전축과 통
	p.shape(p.rounded([Vector2(-2.6, -2.2), Vector2(2.6, -2.2), Vector2(2.0, 4.6), Vector2(-2.0, 4.6)], 0.8), INDIGO)
	p.shape(p.box(-0.9, -4.4, 0.9, -1.8, 0.3), DARK)
	p.outline = false
	# 돌아가는 날개. 하나하나 보이지 않고 얇은 원판으로 번져 보인다.
	p.plate(0.4)
	p.dome = 0.0
	p.puff = 0.2
	p.disc(Vector2(0.0, -4.6), 9.4, 1.5, Color(0.74, 0.78, 0.92, 0.42), 0.0, 20)
	p.stroke([Vector2(-9.4, -4.7), Vector2(9.4, -4.7)], 0.7, Color(0.90, 0.93, 1.0, 0.75))
	p.bone = streak
	p.disc(Vector2(0.0, 0.0), 3.4, 0.9, Color(1.0, 1.0, 1.0, 0.55), 0.0, 12)
	p.outline = true

func _paint_hull(p: ActorPainter) -> void:
	p.bone = HULL
	# 날개로 뻗은 팔과 뒤쪽 안테나
	p.plate(0.9)
	p.limb(Vector2(-6.0, -4.6), Vector2(-14.0, -6.6), 1.9, 1.4, INDIGO_DEEP)
	p.limb(Vector2(6.0, -4.6), Vector2(14.0, -6.6), 1.9, 1.4, INDIGO_DEEP)
	p.stroke([Vector2(-7.4, -4.0), Vector2(-12.6, 2.6)], 0.8, STEEL)
	p.disc(Vector2(-12.8, 2.9), 1.1, 1.1, STEEL, 0.0, 8)
	# 육각 기체. 위쪽 덮개가 눈썹처럼 눈 위로 나온다.
	p.sep = 0.4
	p.plate(1.8)
	p.dome = 0.7
	p.shape(p.rounded([Vector2(-10.6, 0.2), Vector2(-6.0, -8.0), Vector2(6.4, -8.0), Vector2(11.0, -0.4), Vector2(6.4, 7.0), Vector2(-5.6, 7.0)], 1.5), INDIGO)
	p.shape(p.rounded([Vector2(-7.6, 1.6), Vector2(-4.6, 6.4), Vector2(5.4, 6.4), Vector2(7.8, 2.6), Vector2(2.0, 3.8)], 0.8), INDIGO_DEEP)
	p.sep = 0.0
	p.outline = false
	p.stroke([Vector2(-9.0, -0.6), Vector2(-4.6, -1.0), Vector2(-2.6, -7.4)], 0.6, INDIGO_DEEP.darkened(0.4))
	for i in 3:
		p.stroke([Vector2(-8.0 + 1.5 * float(i), 0.6), Vector2(-6.6 + 1.5 * float(i), 3.2)], 0.7, INDIGO_DEEP.darkened(0.55))
	# 눈구멍
	p.plate(0.8)
	p.disc(Vector2(3.4, -0.4), 5.9, 5.9, STEEL.darkened(0.25))
	p.dome = 0.0
	p.disc(Vector2(3.4, -0.4), 4.9, 4.9, Color(0.05, 0.055, 0.09))
	p.bone = EYE_BONE
	p.lit()
	p.disc(Vector2.ZERO, 3.0, 3.0, IRIS)
	p.disc(Vector2.ZERO, 1.35, 1.35, Color(0.10, 0.12, 0.22))
	p.disc(Vector2(-0.8, -0.9), 0.7, 0.7, Color.WHITE, 0.0, 8)
	p.chan = 1
	p.glow(Vector2.ZERO, 9.5, 9.5, Color(IRIS.r * 0.8, IRIS.g * 0.85, IRIS.b, 0.50), 2.0)
	p.chan = 0
	# 눈 위로 내려온 덮개
	p.bone = HULL
	p.emit = 0.0
	p.outline = true
	p.plate(0.9)
	p.dome = 0.7
	p.sep = 0.5
	p.shape(p.smooth([Vector2(-3.8, -6.4), Vector2(2.0, -8.9), Vector2(8.2, -7.0), Vector2(10.6, -2.4), Vector2(6.8, -4.4), Vector2(2.6, -5.0), Vector2(-1.6, -3.6)], 4), INDIGO.lightened(0.10))
	p.sep = 0.0

# ── 3D 로 구운 몸 ─────────────────────────────────────────

func _sheet() -> String:
	return "drone"

func _paint_baked(p: BakedPainter) -> void:
	p.part("bomb", BOMB_BONE, -1, 0.0, -1.0)
	p.bone = BOMB_BONE
	p.glow(Vector2(1.25, 0.6), 4.6, 4.6, Color(1.0, 0.80, 0.35, 0.6))
	p.part("claw_l", CLAW_L, -1, 0.0, -0.5, 0.0, true)
	p.part("claw_r", CLAW_R, -1, 0.0, -0.5, 0.0, true)
	p.part("hull", HULL, -1, 0.0, 2.0, 0.0, true)
	for side in [0, 1]:
		var i: int = side
		p.part("motor", ROTOR_L + i, -1, 0.0, 1.5, 0.0, true)
		p.part("blade", BLADE_L + i, -1, 0.0, 1.5)
		# 돌아가는 날개. 하나하나 보이지 않고 얇은 원판으로 번진다. 앞쪽 테가 뒤쪽보다 밝다.
		p.bone = DISC_L + i
		p.outline = false
		p.lit()
		p.disc(Vector2.ZERO, 9.4, 1.7, Color(0.70, 0.75, 0.92, 0.30), 0.0, 20)
		(p as MachinePainter).arc(Vector2.ZERO, Vector2(9.2, 1.6), 0.0, PI, 0.6, Color(0.92, 0.95, 1.0, 0.70), 0.9)
		p.bone = STREAK_L + i
		p.disc(Vector2.ZERO, 3.4, 0.9, Color(1.0, 1.0, 1.0, 0.45), 0.0, 12)
	p.part("iris", EYE_BONE, -1, 0.0, 4.0, 0.0, false, false)
	p.bone = EYE_BONE
	p.chan = 1
	p.glow(Vector2.ZERO, 9.5, 9.5, Color(IRIS.r * 0.8, IRIS.g * 0.85, IRIS.b, 0.50), 2.0)
	p.chan = 0

func _dress_baked() -> void:
	# 몸통이 배 밑의 폭탄과 집게에 그늘을 드리운다
	mat.set_shader_parameter("bars", PackedVector4Array([Vector4(100 + HULL, -5.0, 6.0, 4.2), Vector4.ZERO, Vector4.ZERO, Vector4.ZERO,
			Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]))
	mat.set_shader_parameter("bar_z", PackedVector4Array([Vector4(2.9, 0.0, 0.0, 0.0), Vector4.ZERO]))

func _pose(dt: float) -> void:
	var v: Vector2 = vel()
	var fwd: float = v.x * face()
	_lean = ease_to(_lean, clampf(fwd / 125.0, -1.0, 1.0) * 0.30, 6.0, dt)
	_bob = sin(clock * 3.1) * 1.3
	# 눈동자는 요원을 따라간다.
	var to := Vector2(1.0, 0.25)
	if is_inside_tree():
		var hero: Node2D = get_tree().get_first_node_in_group("player") as Node2D
		if hero != null:
			to = hero.global_position + Vector2(0.0, -30.0) - global_position
			to.x *= face()
	_look = _look.lerp(to.normalized(), 1.0 - exp(-8.0 * dt)) if dt > 0.0 else to.normalized()
	# 폭탄은 다 채워졌을 때만 매달려 있다.
	var cd: float = mf("bomb_cd")
	if cd > _cd + 0.05:
		_open = 1.0
		_load = 0.0
	_cd = cd
	_open = maxf(0.0, _open - dt * 2.2)
	_load = ease_to(_load, 1.0 if cd <= 0.25 else 0.0, 10.0 if cd <= 0.25 else 40.0, dt)
	_spin += dt * 34.0
	glow.x = 0.75 + 0.25 * _load
	_place(Vector2(-hurt * 2.0, _bob + hurt * 1.5 - _open * 1.6), _lean - hurt * 0.25)

# 기체 전체를 한 덩어리로 옮기고 돌린다. 하위 부품은 기체 기준 자리다.
func _place(at: Vector2, ang: float) -> void:
	put(HULL, at, ang)
	put(ROTOR_L, tip(HULL, Vector2(-15.4, -6.6)), ang * 0.6)
	put(ROTOR_R, tip(HULL, Vector2(15.4, -6.6)), ang * 0.6)
	put(STREAK_L, tip(ROTOR_L, Vector2(cos(_spin) * 6.0, -4.7)), ang * 0.6)
	put(STREAK_R, tip(ROTOR_R, Vector2(cos(_spin * 1.07 + 1.0) * 6.0, -4.7)), ang * 0.6)
	put(EYE_BONE, tip(HULL, Vector2(3.4, -0.4) + _look * 1.7), 0.0)
	if _load > 0.04:
		put(BOMB_BONE, tip(HULL, Vector2(0.4, 10.8)), ang, _load)
	else:
		hide_bone(BOMB_BONE)
	put(CLAW_L, tip(HULL, Vector2(-2.6, 6.2)), ang + _open * 0.55)
	put(CLAW_R, tip(HULL, Vector2(3.4, 6.2)), ang - _open * 0.55)
	if baked == "":
		return
	if _dying < 0.35:
		put(DISC_L, tip(ROTOR_L, Vector2(0.0, -5.3)), ang * 0.6)
		put(DISC_R, tip(ROTOR_R, Vector2(0.0, -5.3)), ang * 0.6)
		hide_bone(BLADE_L)
		hide_bone(BLADE_R)
	else:
		for i in [DISC_L, DISC_R, STREAK_L, STREAK_R]:
			hide_bone(int(i))
		put(BLADE_L, tip(ROTOR_L, Vector2(0.0, -5.0)), ang * 0.6)
		put(BLADE_R, tip(ROTOR_R, Vector2(0.0, -5.0)), ang * 0.6 + 0.12)
	if _dying >= 0.0 and glow.x < 0.30:
		hide_bone(EYE_BONE)          # 눈이 꺼지면 검은 유리만 남는다

# 날개가 멎으며 빙글 돌아 떨어지고, 바닥에서 한 번 튄다.
func _pose_dying(t: float, dt: float) -> void:
	if _dead_w == 0.0:
		_dead_ang = _lean
		_dead_w = 7.5 if _fell_forward else -7.5
		_load = 0.0
	var landed: bool = global_position.y >= _floor - 0.5
	if landed and not _bounced:
		_bounced = true
		_fall_v = Vector2(_fall_v.x * 0.6, -150.0)
		global_position.y = _floor - 1.0
		_dead_w *= 0.35
	elif landed:
		_dead_w = 0.0001
		_dead_ang = lerp_angle(_dead_ang, 0.30 * signf(_dead_ang + 0.01) if absf(wrapf(_dead_ang, -PI, PI)) < PI * 0.5 else PI - 0.25, 1.0 - exp(-14.0 * dt))
	_dead_ang += _dead_w * dt
	_spin += dt * 34.0 * exp(-t * 4.0)
	_open = 0.4
	# 눈빛은 두 번 흔들리고 꺼진다.
	glow.x = maxf(0.0, 1.0 - t * 1.6) * (0.55 + 0.45 * cos(t * 15.0))
	_place(Vector2.ZERO, _dead_ang)
