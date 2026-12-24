class_name JammerRig
extends MachineRig

# 재머. 바닥에 받침을 박고 케이블을 끌어온 보라색 교란 장치. 움직이지 않는 설치물이다.
# 가운데 분홍 고리는 이 기계의 눈이고, 꼭대기 공으로 고리들이 올라가는 모습이 "여기서 무언가를 내보낸다"는 뜻이다.

const PURPLE := Color(0.45, 0.24, 0.67)
const PURPLE_DEEP := Color(0.29, 0.155, 0.44)
const DARK := Color(0.17, 0.115, 0.23)
const STEEL := Color(0.60, 0.54, 0.68)
const RING := Color(0.98, 0.34, 0.92)
const BALL := Color(0.93, 0.47, 1.0)

const BASE: int = 0
const MAST: int = 1
const BALL_BONE: int = 2
const PRONG_L: int = 3
const PRONG_R: int = 4
const WAVE: int = 5             # 5, 6, 7 고리 셋
const CORE_BONE: int = 8
const STAND: int = 9            # 바닥보다 높은 자리에 놓였을 때 드러나는 받침대
const CABLE: int = 10
const BALL_OFF: int = 11       # 꺼진 유리알. 구운 몸에만 있다

var _gap: float = 0.0           # 장치 밑에서 바닥까지의 거리
var _gap_at: Vector2 = Vector2.INF
var _pulse: float = 0.0
var _shake: float = 0.0

func _init() -> void:
	head_top = -52.0
	middle = -22.0
	thud = "shell_fall"
	thud_at = 0.46

func _paint(p: ActorPainter) -> void:
	# 받침대. 네 다리가 벌어진 짧은 탁자라, 떠 있는 장치가 바닥에 놓인 물건으로 보인다. 평소에는 몸통 뒤에 숨어 있다.
	p.bone = STAND
	p.plate(0.8)
	for s in [-1.0, 1.0]:
		var d: float = float(s)
		p.limb(Vector2(8.0 * d, -34.0), Vector2(8.0 * d, -20.0), 1.8, 1.8, DARK)
		p.limb(Vector2(8.0 * d, -22.0), Vector2(14.0 * d, -2.0), 2.0, 1.7, DARK.lightened(0.10))
	p.stroke([Vector2(-11.0, -10.5), Vector2(11.0, -10.5)], 1.8, DARK)
	p.shape(p.rounded([Vector2(-21.0, 0.0), Vector2(-18.0, -3.2), Vector2(18.0, -3.2), Vector2(21.0, 0.0)], 0.8), PURPLE_DEEP)
	p.bone = CABLE
	# 뒤로 늘어진 케이블
	p.plate(0.6)
	p.stroke([Vector2(-10.0, -8.0), Vector2(-17.0, -6.4), Vector2(-19.6, -1.6), Vector2(-27.0, -0.9)], 2.0, DARK)
	p.stroke([Vector2(11.0, -6.0), Vector2(17.0, -4.0), Vector2(20.0, -1.0), Vector2(25.0, -0.8)], 1.6, DARK)
	# 기둥
	p.bone = MAST
	p.sep = 0.4
	p.plate(0.9)
	p.shape(p.rounded([Vector2(-3.6, 2.0), Vector2(-2.0, -13.0), Vector2(2.0, -13.0), Vector2(3.6, 2.0)], 0.7), STEEL)
	p.outline = false
	for i in 3:
		p.stroke([Vector2(-3.0 + 0.45 * float(i), -1.6 - 3.6 * float(i)), Vector2(3.0 - 0.45 * float(i), -1.6 - 3.6 * float(i))], 1.0, DARK)
	p.outline = true
	# 기둥 양옆에서 공을 감싸는 갈고리
	for side in [PRONG_L, PRONG_R]:
		var s: float = -1.0 if int(side) == PRONG_L else 1.0
		p.bone = int(side)
		p.plate(0.8)
		p.dome = 0.4
		p.shape(p.smooth([Vector2(0.0, 2.0), Vector2(4.6 * s, 0.4), Vector2(9.4 * s, -5.0), Vector2(10.6 * s, -13.6), Vector2(7.6 * s, -18.6), Vector2(8.2 * s, -12.4), Vector2(6.4 * s, -6.6), Vector2(2.6 * s, -3.0)], 4), PURPLE)
	p.sep = 0.0
	# 올라가는 고리들
	p.outline = false
	for i in 3:
		p.bone = WAVE + i
		p.lit()
		var ring: Array = []
		for k in 21:
			var g: float = TAU * float(k) / 20.0
			ring.append(Vector2(cos(g) * 7.4, sin(g) * 2.3))
		p.stroke(ring, 1.0, Color(BALL.r, BALL.g, BALL.b, 0.85))
	# 꼭대기 공
	p.bone = BALL_BONE
	p.lit()
	p.disc(Vector2.ZERO, 3.7, 3.7, BALL)
	p.disc(Vector2(-1.1, -1.2), 1.4, 1.4, Color(1.0, 0.92, 1.0), 0.0, 10)
	p.chan = 1
	p.glow(Vector2.ZERO, 17.0, 17.0, Color(BALL.r, BALL.g, BALL.b, 0.62), 2.0, 18)
	p.chan = 0
	p.outline = true
	_paint_base(p)

func _paint_base(p: ActorPainter) -> void:
	p.bone = BASE
	# 바닥에 박은 받침 둘
	p.sep = 0.4
	p.plate(0.8)
	p.shape(p.rounded([Vector2(-21.0, 0.0), Vector2(-20.0, -3.4), Vector2(-14.0, -7.0), Vector2(-8.0, -8.0), Vector2(-9.0, 0.0)], 0.9), PURPLE_DEEP)
	p.shape(p.rounded([Vector2(21.0, 0.0), Vector2(20.0, -3.4), Vector2(14.0, -7.0), Vector2(8.0, -8.0), Vector2(9.0, 0.0)], 0.9), PURPLE_DEEP)
	# 몸통. 아래가 넓은 함이라 넘어지지 않을 물건으로 보인다.
	p.plate(1.8)
	p.dome = 0.7
	p.shape(p.rounded([Vector2(-15.4, -1.0), Vector2(-13.0, -21.0), Vector2(-9.0, -26.6), Vector2(9.0, -26.6), Vector2(13.0, -21.0), Vector2(15.4, -1.0)], 2.4), PURPLE)
	p.sep = 0.0
	p.outline = false
	# 볼트 박힌 아랫단과 옆 방열 틈
	p.plate(0.7)
	p.shape(p.rounded([Vector2(-14.8, -1.2), Vector2(-14.3, -5.4), Vector2(14.3, -5.4), Vector2(14.8, -1.2)], 0.6), DARK)
	for x in [-11.0, -4.0, 4.0, 11.0]:
		p.disc(Vector2(float(x), -3.3), 0.9, 0.9, STEEL, 0.0, 8)
	for i in 3:
		p.stroke([Vector2(-12.4 + 0.3 * float(i), -9.6 - 2.8 * float(i)), Vector2(-9.0 + 0.3 * float(i), -9.6 - 2.8 * float(i))], 0.9, DARK)
		p.stroke([Vector2(12.4 - 0.3 * float(i), -9.6 - 2.8 * float(i)), Vector2(9.0 - 0.3 * float(i), -9.6 - 2.8 * float(i))], 0.9, DARK)
	p.shape(p.rounded([Vector2(-8.6, -25.4), Vector2(8.6, -25.4), Vector2(7.6, -23.6), Vector2(-7.6, -23.6)], 0.4), PURPLE_DEEP)
	# 눈 자리
	p.plate(1.0)
	p.disc(Vector2(0.0, -14.4), 8.6, 8.6, DARK, 0.0, 24)
	p.bone = CORE_BONE
	p.lit()
	p.disc(Vector2.ZERO, 6.4, 6.4, RING, 0.0, 24)
	p.disc(Vector2.ZERO, 3.9, 3.9, DARK.darkened(0.45), 0.0, 20)
	p.disc(Vector2.ZERO, 2.0, 2.0, Color(1.0, 0.82, 1.0), 0.0, 14)
	p.chan = 1
	p.glow(Vector2.ZERO, 16.0, 16.0, Color(RING.r, RING.g, RING.b, 0.50), 2.0, 20)
	p.chan = 0
	p.emit = 0.0
	p.outline = true

# ── 3D 로 구운 몸 ─────────────────────────────────────────

func _sheet() -> String:
	return "jammer"

func _paint_baked(p: BakedPainter) -> void:
	p.bone = CABLE
	p.shade(Vector2(0.0, 0.6), 26.0, 3.4, 0.80)
	p.part("stand", STAND, -1, 0.0, -1.0)
	p.part("cable", CABLE, -1, 0.0, -1.0)
	_baked_waves(p as MachinePainter, PI)          # 고리의 뒤쪽 반은 기둥 뒤로 지나간다
	p.part("mast", MAST, -1, 0.0, 0.0)
	p.part("prong_l", PRONG_L, -1, 0.0, 1.0, 0.0, true)
	p.part("prong_r", PRONG_R, -1, 0.0, 1.0, 0.0, true)
	_baked_waves(p as MachinePainter, 0.0)
	p.part("ball_off", BALL_OFF, -1, 0.0, 2.0)
	p.part("ball", BALL_BONE, -1, 0.0, 2.0, 0.0, false, false)
	p.bone = BALL_BONE
	p.chan = 1
	p.glow(Vector2.ZERO, 17.0, 17.0, Color(BALL.r, BALL.g, BALL.b, 0.62), 2.0, 18)
	p.chan = 0
	p.part("base", BASE, -1, 0.0, 2.0, 0.0, true)
	p.part("core", CORE_BONE, -1, 0.0, 3.0, 0.0, false, false)
	p.bone = CORE_BONE
	p.chan = 1
	p.glow(Vector2.ZERO, 16.0, 16.0, Color(RING.r, RING.g, RING.b, 0.50), 2.0, 20)
	p.chan = 0

func _baked_waves(p: MachinePainter, from: float) -> void:
	p.outline = false
	for i in 3:
		p.bone = WAVE + i
		p.lit()
		p.arc(Vector2.ZERO, Vector2(7.4, 2.3), from, from + PI, 1.0, Color(BALL.r, BALL.g, BALL.b, 0.85 if from == 0.0 else 0.50))

func _dress_baked() -> void:
	# 꼭대기의 공과 눈이 제 둘레의 갈고리와 함을 분홍으로 물들인다
	mat.set_shader_parameter("worn_p", PackedVector4Array([Vector4(BALL_OFF, 0.0, 0.0, 5.0), Vector4(BASE, 0.0, -14.4, 8.0)]))
	mat.set_shader_parameter("worn_c", PackedVector4Array([Vector4(1.30, 0.50, 1.35, 16.0), Vector4(0.90, 0.22, 0.80, 15.0)]))

func _pose(dt: float) -> void:
	_shake = maxf(0.0, _shake - dt * 4.0)
	if hurt > 0.9:
		_shake = 1.0
	# 재밍 구역의 테두리와 같은 박자로 숨 쉰다.
	_pulse = 0.5 + 0.5 * sin(clock * 2.2)
	var jolt: float = sin(clock * 60.0) * _shake
	_find_floor()
	put(CABLE, Vector2(0.0, _gap))
	if _gap > 4.0:
		put(STAND, Vector2(0.0, _gap))
	else:
		hide_bone(STAND)
	put(BASE, Vector2.ZERO, 0.0)
	put(CORE_BONE, Vector2(0.0, -14.4), 0.0, 0.94 + 0.10 * _pulse)
	put(MAST, Vector2(jolt * 0.6, -26.0), jolt * 0.05)
	var spread: float = 0.05 + 0.07 * _pulse
	put(PRONG_L, tip(MAST, Vector2(0.0, -1.0)), -spread + jolt * 0.05)
	put(PRONG_R, tip(MAST, Vector2(0.0, -1.0)), spread + jolt * 0.05)
	put(BALL_BONE, tip(MAST, Vector2(0.0, -18.6 - 1.0 * sin(clock * 1.7))), 0.0, 0.95 + 0.08 * _pulse)
	bones[BALL_OFF] = bones[BALL_BONE]
	for i in 3:
		# 고리 하나가 몸통에서 공까지 2.4초에 걸쳐 올라가며 작아진다.
		var k: float = fposmod(clock / 2.4 + float(i) / 3.0, 1.0)
		put(WAVE + i, tip(MAST, Vector2(0.0, lerpf(1.0, -17.0, k))), 0.0, sin(k * PI) * lerpf(1.15, 0.65, k))
	glow.x = (0.62 + 0.38 * _pulse) * (1.0 - 0.6 * _shake)

# 교란 장치는 중력을 받지 않아 놓인 높이에 그대로 떠 있다. 바닥까지의 거리를 재서 받침대로 메운다.
func _find_floor() -> void:
	var at: Vector2 = host.global_position
	if at.is_equal_approx(_gap_at) or clock < 0.05:
		return
	_gap_at = at
	var ray := PhysicsRayQueryParameters2D.create(at + Vector2(0.0, -6.0), at + Vector2(0.0, 36.0), 1)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(ray)
	_gap = 0.0
	if not hit.is_empty():
		var ground_at: Vector2 = hit["position"]
		_gap = clampf(ground_at.y - at.y, 0.0, 32.0)

# 기둥이 부러져 넘어지고 눈이 꺼진다. 바닥에 박은 몸통은 그 자리에 남았다가 사라진다.
func _pose_dying(t: float, dt: float) -> void:
	_fall_v.x = 0.0
	var k: float = clampf(t / 0.5, 0.0, 1.0)
	k = k * k
	var side: float = 1.0 if _fell_forward else -1.0
	hide_bone(STAND)
	put(CABLE, Vector2.ZERO)
	put(BASE, Vector2.ZERO, 0.0)
	put(MAST, Vector2(lerpf(0.0, 5.0 * side, k), lerpf(-26.0, -25.0, k)), k * 1.45 * side)
	put(PRONG_L, tip(MAST, Vector2(0.0, -1.0)), k * 1.45 * side - 0.12)
	put(PRONG_R, tip(MAST, Vector2(0.0, -1.0)), k * 1.45 * side + 0.12)
	var drop: Vector2 = tip(MAST, Vector2(0.0, -18.6))
	drop.y = minf(drop.y + maxf(0.0, t - 0.25) * maxf(0.0, t - 0.25) * 420.0, -3.4)
	put(BALL_BONE, drop, 0.0, 0.95)
	bones[BALL_OFF] = bones[BALL_BONE]
	for i in 3:
		hide_bone(WAVE + i)
	put(CORE_BONE, Vector2(0.0, -14.4), 0.0, 0.94)
	glow.x = maxf(0.0, 1.0 - t * 2.2)
	if baked != "" and glow.x < 0.25:
		hide_bone(BALL_BONE)         # 불이 꺼지면 어두운 유리만 남는다
		hide_bone(CORE_BONE)
		mat.set_shader_parameter("worn_c", PackedVector4Array([Vector4.ZERO, Vector4.ZERO]))
