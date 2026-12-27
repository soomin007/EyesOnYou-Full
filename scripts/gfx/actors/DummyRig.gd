class_name DummyRig
extends MachineRig

# 훈련용 더미. 용수철 기둥에 꽂은 자루 인형이고 가슴에 과녁이 그려져 있다. 맞으면 뒤로 넘어갔다가 오뚝이처럼 돌아온다.
# 탄이 통하지 않는 더미는 과녁 위에 강철판을 덧대 놓았다. 튕겨 나가는 까닭이 그림에 있다.

const SACK := Color(0.80, 0.66, 0.43)
const SACK_DEEP := Color(0.60, 0.47, 0.29)
const WOOD := Color(0.50, 0.355, 0.23)
const IRON := Color(0.34, 0.345, 0.38)
const STEEL := Color(0.68, 0.70, 0.75)
const TARGET := Color(0.86, 0.24, 0.20)
const PAPER := Color(0.93, 0.89, 0.80)

const STAND: int = 0
const POST: int = 1
const SACK_BONE: int = 2
const ARMS: int = 3
const SKULL: int = 4

var plated: bool = false
var _kicked: bool = false

func _init() -> void:
	rooted = true
	head_top = -42.0
	middle = -20.0
	thud_at = 0.42

func _paint(p: ActorPainter) -> void:
	p.bone = STAND
	p.plate(0.9)
	p.shape(p.rounded([Vector2(-11.0, 0.0), Vector2(-9.6, -2.8), Vector2(-4.0, -4.6), Vector2(4.0, -4.6), Vector2(9.6, -2.8), Vector2(11.0, 0.0)], 1.0), IRON)
	# 용수철
	p.bone = POST
	p.plate(0.6)
	for i in 4:
		var y: float = -1.6 - 1.9 * float(i)
		p.stroke([Vector2(-2.8, y), Vector2(2.8, y - 1.0)], 1.5, STEEL.darkened(0.12 * float(i % 2)))
	p.outline = true
	p.shape(p.box(-1.5, -14.0, 1.5, -8.0, 0.3), WOOD)
	# 가로 막대로 만든 팔
	p.bone = ARMS
	p.sep = 0.4
	p.plate(0.8)
	p.shape(p.rounded([Vector2(-12.6, -1.4), Vector2(12.6, -1.8), Vector2(12.6, 1.0), Vector2(-12.6, 1.4)], 0.7), WOOD)
	p.cloth(1.4)
	p.shape(p.smooth([Vector2(-13.4, -2.6), Vector2(-9.4, -2.4), Vector2(-9.6, 2.4), Vector2(-13.6, 2.6)], 3), SACK_DEEP)
	p.shape(p.smooth([Vector2(13.4, -3.0), Vector2(9.4, -2.6), Vector2(9.6, 2.0), Vector2(13.6, 2.2)], 3), SACK_DEEP)
	# 자루 몸통
	p.bone = SACK_BONE
	p.cloth(3.0)
	p.dome = 0.66
	p.shape(p.smooth([Vector2(-3.6, -20.4), Vector2(-7.8, -17.4), Vector2(-8.4, -9.0), Vector2(-7.0, -1.6), Vector2(-2.0, 0.4), Vector2(3.0, 0.4), Vector2(7.2, -1.8), Vector2(8.4, -9.0), Vector2(7.6, -17.4), Vector2(3.6, -20.4)], 4), SACK)
	p.sep = 0.0
	p.outline = false
	p.stroke([Vector2(-6.4, -2.6), Vector2(-7.0, -9.0), Vector2(-6.2, -16.4)], 0.6, SACK_DEEP)
	for i in 3:
		p.stroke([Vector2(-7.9 + 0.1 * float(i), -6.0 - 3.4 * float(i)), Vector2(-5.8 + 0.1 * float(i), -6.6 - 3.4 * float(i))], 0.7, SACK_DEEP.darkened(0.3))
	# 과녁
	p.plate(0.4)
	p.dome = 0.3
	p.disc(Vector2(1.0, -10.4), 6.0, 6.2, TARGET, 0.0, 20)
	p.disc(Vector2(1.0, -10.4), 4.1, 4.3, PAPER, 0.0, 18)
	p.disc(Vector2(1.0, -10.4), 2.1, 2.2, TARGET, 0.0, 14)
	if plated:
		# 총알을 튕겨 내는 강철판. 네 귀에 볼트가 박혀 있다.
		p.outline = true
		p.sep = 0.5
		p.plate(1.2)
		p.dome = 0.66
		p.shape(p.rounded([Vector2(-6.6, -17.4), Vector2(8.6, -17.4), Vector2(9.2, -10.0), Vector2(7.4, -2.6), Vector2(-5.4, -2.6), Vector2(-7.2, -10.0)], 1.4), STEEL)
		p.sep = 0.0
		p.outline = false
		for q in [Vector2(-4.6, -15.4), Vector2(6.6, -15.4), Vector2(-3.6, -4.8), Vector2(5.8, -4.8)]:
			p.disc(q, 1.0, 1.0, IRON, 0.0, 8)
		p.lit()
		p.shape(p.rounded([Vector2(-3.4, -11.6), Vector2(5.6, -11.6), Vector2(5.4, -9.0), Vector2(-3.2, -9.0)], 0.4), Color(1.0, 0.58, 0.24))
		p.glow(Vector2(1.0, -10.3), 9.0, 5.0, Color(1.0, 0.55, 0.20, 0.35))
	p.outline = true
	# 자루 머리. 목을 끈으로 묶었다.
	p.bone = SKULL
	p.sep = 0.4
	p.cloth(2.8)
	p.dome = 0.62
	p.shape(p.smooth([Vector2(-2.2, 0.6), Vector2(-5.0, -2.8), Vector2(-5.0, -7.6), Vector2(-1.6, -10.6), Vector2(2.6, -10.4), Vector2(5.4, -7.2), Vector2(5.0, -2.8), Vector2(2.4, 0.6)], 4), SACK.lightened(0.06))
	p.plate(0.5)
	p.shape(p.box(-2.8, -0.6, 2.9, 1.0, 0.4), WOOD)
	p.sep = 0.0
	p.outline = false
	# 꿰맨 눈
	var ink := Color(0.20, 0.13, 0.10)
	p.stroke([Vector2(-0.2, -6.8), Vector2(1.8, -4.6)], 0.8, ink)
	p.stroke([Vector2(1.8, -6.8), Vector2(-0.2, -4.6)], 0.8, ink)
	p.stroke([Vector2(3.4, -6.8), Vector2(4.8, -4.8)], 0.8, ink)
	p.stroke([Vector2(4.8, -6.8), Vector2(3.4, -4.8)], 0.8, ink)
	p.outline = true

# ── 3D 로 구운 몸 ─────────────────────────────────────────
# 부품의 원점은 위에서 쓰는 뼈와 같다(tools/bake/machines/dummy.gdshaderinc).

func _sheet() -> String:
	return "dummy"

func _paint_baked(p: BakedPainter) -> void:
	p.bone = STAND
	p.shade(Vector2(0.0, 0.8), 15.0, 3.2, 0.80)
	p.part("stand", STAND)
	p.part("spring", POST, -1, 0.0, 1.0)
	p.part("arms", ARMS, -1, 0.0, -3.0, 0.0, true)
	p.part("sack", SACK_BONE, -1, 0.0, 2.0, 0.0, true)
	if plated:
		p.part("plate", SACK_BONE, -1, 0.0, 6.0, 0.0, true)
		p.bone = SACK_BONE
		p.glow(Vector2(1.0, -10.3), 9.0, 5.0, Color(1.0, 0.55, 0.20, 0.35))
	p.part("skull", SKULL, -1, 0.0, 3.0, 0.0, true)

func _dress_baked() -> void:
	# 머리와 팔이 자루에, 자루가 용수철과 받침에 그늘을 떨군다.
	mat.set_shader_parameter("bars", PackedVector4Array([Vector4(SACK_BONE, -14.0, -5.0, 6.2), Vector4(SKULL, -6.0, -1.0, 3.4), Vector4.ZERO, Vector4.ZERO,
			Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]))
	mat.set_shader_parameter("bar_z", PackedVector4Array([Vector4(2.6, 4.0, 0.0, 0.0), Vector4.ZERO]))
	if plated:
		mat.set_shader_parameter("worn_p", PackedVector4Array([Vector4(SACK_BONE, 1.0, -10.3, 9.5), Vector4.ZERO]))
		mat.set_shader_parameter("worn_c", PackedVector4Array([Vector4(1.30, 0.62, 0.22, 11.0), Vector4.ZERO]))

func _pose(dt: float) -> void:
	# 맞은 쪽으로 넘어갔다가 흔들리며 돌아온다.
	if hurt > 0.9 and not _kicked:
		_kicked = true
		_spring_v += 13.0
	elif hurt < 0.5:
		_kicked = false
	_lay(spring(0.0, 130.0, 3.6, dt), sin(clock * 1.6) * 0.012)

func _lay(a: float, sway: float) -> void:
	put(STAND, Vector2.ZERO)
	put(POST, Vector2(0.0, -3.6), a * 0.55 + sway)
	put(SACK_BONE, tip(POST, Vector2(0.0, -8.4)), a + sway * 1.5)
	put(ARMS, tip(SACK_BONE, Vector2(0.4, -16.6)), a * 1.15 + sway * 2.0)
	put(SKULL, tip(SACK_BONE, Vector2(0.4, -19.6)), a * 1.35 + sway * 3.0)

func _pose_dying(t: float, _dt: float) -> void:
	var k: float = clampf(t / 0.42, 0.0, 1.0)
	var after: float = maxf(0.0, t - 0.42)
	_fall_v.x = 0.0
	_lay((k * k * 1.55 - absf(sin(after * 15.0)) * exp(-after * 8.0) * 0.12) * (1.0 if _fell_forward else -1.0), 0.0)
