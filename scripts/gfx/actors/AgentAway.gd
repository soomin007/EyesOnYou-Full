class_name AgentAway
extends RefCounted

# 등을 돌린 요원. 출구로 걸어 들어가 계단을 오르는 동안(ExitWalk) AgentRig 의 그림을 이것으로 바꿔 끼운다.
#
# 옆에서 본 팔다리는 화면 위에서 흔들리지만, 등 뒤에서 본 팔다리는 깊이로 흔들려 짧아졌다 길어졌다 한다. 그래서 자세를 세 방향의
# 뼈대로 센 다음 방의 원근(Depth)으로 화면에 옮기고, 마디마다 그 각도로 구운 장을 골라 놓는다(tools/bake/agent_back_parts).
# 발은 세 방향의 자리로 적혀 있으므로 몸이 뒤로 물러나며 줄어도 디딘 자리에 그대로 남는다.
#
# x 는 화면의 오른쪽, y 는 아래, z 는 화면 안쪽이다. 오른쪽을 보는 요원의 오른손은 보는 사람 쪽(z 가 작은 쪽)에 있다.
# 왼쪽을 볼 때는 좌우를 뒤집어 같은 그림을 쓴다. 걸음은 Motion 을 이은 것(ExitSteps)이 정한다.

const SHEET: String = "agent_back"
const VIEW: Array[String] = ["_a", "_b", "_c"]
const YAW: Array[float] = [PI / 6.0, PI / 3.0, PI / 2.0]      # 화면 안쪽으로 돌아선 각도마다 한 벌씩 구웠다
const DOWN: float = 0.25                   # 구울 때 눈이 내려다본 각도와 윗몸이 기운 각도. agent_back_parts 의 것과 같다
const LEAN: float = 0.20

# 뼈. 팔다리는 한 마디가 둘씩 쓴다. 앞의 것에 그림을 붙이고, 뒤의 것은 마디가 들린 각도만 적어 장을 고르게 한다.
const TRUNK: int = 0
const HEAD: int = 1
const PACK: int = 2
const GUN: int = 3
const TAIL: int = 4
const WING_R: int = 5
const WING_L: int = 6
const SHADE: int = 7
const LEG: Array[int] = [8, 14]            # 허벅지, 정강이, 발. 앞이 보는 사람에게 가까운 쪽이다
const ARM: Array[int] = [20, 24]           # 위팔, 아래팔

const THIGH: float = 12.4
const SHIN: float = 11.4
const UARM: float = 7.8
const FARM: float = 7.6
const ANKLE: float = 2.4
const BALL: float = 3.4
const HEEL: float = 2.2
const HIPS: float = 3.1                    # 골반 가운데에서 엉덩이 관절까지
const SHOULDER: Vector3 = Vector3(-0.2, 14.2, 6.3)       # 골반에서 어깨 관절까지. 앞, 위, 옆
const NECK: Vector2 = Vector2(0.2, 17.0)

# 한 순간의 자세. 팔다리는 0 이 오른쪽, 1 이 왼쪽이다. flip 을 거치면 0 이 늘 보는 사람에게 가까운 쪽이 된다.
class Figure:
	var root: Vector3 = Vector3.ZERO       # 골반 밑의 땅
	var way: float = 0.0                   # 향한 쪽. 0 오른쪽, PI / 2 화면 안쪽, PI 왼쪽
	var hip: float = 23.6                  # 땅에서 골반까지
	var ahead: float = 0.0                 # 골반이 앞으로 나간 거리
	var sway: float = 0.0                  # 골반이 오른쪽으로 옮겨 간 거리
	var lean: float = LEAN
	var twist: float = 0.0                 # 오른 어깨가 앞으로 나온 각도
	var drop: float = 0.0                  # 두 어깨가 처진 거리
	var sole: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
	var tilt: PackedFloat32Array = PackedFloat32Array([0.0, 0.0])       # 뒤꿈치가 들린 각도
	var toe: PackedFloat32Array = PackedFloat32Array([0.0, 0.0])        # 발이 향한 쪽
	var firm: Array[bool] = [true, true]   # 땅을 딛고 있는가
	var swing: PackedFloat32Array = PackedFloat32Array([0.0, 0.0])      # 팔이 앞(1)과 뒤(-1) 사이의 어디에 있는가
	var brisk: float = 0.4                 # 팔을 흔드는 폭
	var bent: float = 0.6                  # 빈팔과 총을 든 팔의 팔꿈치를 굽힌 각도
	var held: float = 1.24

	func flip() -> void:
		root.x = -root.x
		way = PI - way
		sway = -sway
		twist = -twist
		sole = PackedVector3Array([sole[1] * Vector3(-1.0, 1.0, 1.0), sole[0] * Vector3(-1.0, 1.0, 1.0)])
		tilt = PackedFloat32Array([tilt[1], tilt[0]])
		toe = PackedFloat32Array([PI - toe[1], PI - toe[0]])
		firm = [firm[1], firm[0]]
		swing = PackedFloat32Array([swing[1], swing[0]])

# 걸음을 정하는 쪽. t 는 걸어 들어가기 시작한 뒤의 시간이다.
class Motion:
	extends RefCounted
	# 걸어가다가 그 뒤로 들어서는 난간. 방의 그림에 구워져 있다. 막대마다 두 끝의 자리(월드)와 굵기, 그리고 난간이 선 깊이다.
	var fence: Array[Vector4] = []
	var fence_r: Vector4 = Vector4.ONE
	var fence_at: float = 0.0
	var deep: float = 0.0                  # 문이 선 벽이 다른 방보다 더 물러난 깊이
	func root(_t: float) -> Vector3:
		return Vector3.ZERO
	func pose(_t: float, _g: Figure) -> void:
		pass

static var _meshes: Dictionary = {}

var motion: Motion = null
var clock: float = 0.0                     # 이번 물리 박자의 시간
var on: bool = false                       # 등을 돌린 그림을 쓰고 있는가. 그 전까지는 옆모습이 그대로 걷는다
var turned: float = 0.0                    # 옆모습이 안쪽으로 몸을 튼 정도. 등을 돌린 그림으로 넘어가기 직전에 1 이다
var gap: float = 0.0                       # 다리가 짧아 발이 디딘 자리에 닿지 못한 거리. 검사 도구가 읽는다
var _g: Figure = Figure.new()
var _view: int = -1
var _eye: Vector2 = Vector2.ZERO
var _at: Vector2 = Vector2.ZERO            # 몸을 나르는 노드가 화면에 그려지는 자리와 크기
var _size: float = 1.0
var _rig: ActorRig = null

# 지금 쓸 수 있는가. 웹에서 그림이 아직 오지 않았으면 쓸 수 없다.
static func ready() -> bool:
	return RoomPages.now("actors/" + SHEET) != null

# 옆모습이 마지막으로 그려진 때의 두 발. 오른발, 왼발 차례이고 x 는 몸에서 오른쪽, y 는 올라간 높이, z 는 뒤꿈치가 들린 각도다.
# 몸은 물리 박자보다 조금 늦게 그려지므로 그만큼 되돌려, 딛고 있던 발이 화면의 그 자리에 그대로 있게 한다.
static func soles_of(rig: AgentRig) -> PackedVector3Array:
	var late: float = rig._way.y - rig._seen
	var s: float = rig.face()
	var near := Vector3(rig.st.ff.x * s - late, -rig.st.ff.y, rig.st.fa)
	var far := Vector3(rig.st.bf.x * s - late, -rig.st.bf.y, rig.st.ba)
	return PackedVector3Array([near, far] if s > 0.0 else [far, near])

# ── 그리기 ────────────────────────────────────────────────

# 겉모습 하나에 그림이 셋이다. 짓는 데 몇 ms 가 들므로 AgentRig 가 한가할 때 한 장씩 지어 둔다. 더 지을 것이 없으면 거짓을 돌려준다.
static func warm(key: String, tiers: Dictionary) -> bool:
	for v in VIEW.size():
		if not _meshes.has(key + VIEW[v]):
			_mesh(key, tiers, v)
			return true
	return false

static func _mesh(key: String, tiers: Dictionary, v: int) -> ArrayMesh:
	var id: String = key + VIEW[v]
	if not _meshes.has(id):
		var t0: int = Time.get_ticks_usec()
		_meshes[id] = _paint(tiers, v)
		if OS.get_environment("ART_TIME") == "1":
			print("[ART] 등을 돌린 요원 %s %.1f ms" % [id, float(Time.get_ticks_usec() - t0) / 1000.0])
	return _meshes[id] as ArrayMesh

# 구울 때와 같은 눈으로 본 자리. f 앞, u 위, r 오른쪽
static func _flat(f: float, u: float, r: float, v: int) -> Vector2:
	var back: float = f * sin(YAW[v]) - r * cos(YAW[v])
	return Vector2(f * cos(YAW[v]) + r * sin(YAW[v]), -u * cos(DOWN) - back * sin(DOWN))

static func _paint(tiers: Dictionary, v: int) -> ArrayMesh:
	var p := BakedPainter.new(SHEET)
	var n: String = VIEW[v]
	var hp: int = int(tiers.get("hp", 0))
	var bombs: int = int(tiers.get("explosive", 0))
	var shield: int = int(tiers.get("shield", 0))
	p.bone = SHADE
	p.shade(Vector2(0.0, 0.7), 15.0, 3.6, 0.80)
	if v < 2:
		_paint_wing(p, tiers, v, WING_L, -6.0)
		_paint_arm(p, hp, v, 1, -5.0)
		_paint_leg(p, tiers, v, 1, -3.6)
		if hp >= 2:
			p.part("cuirass" + n, TRUNK, -1, 0.0, 0.0)
	else:
		_paint_gun(p, tiers, v, -2.0)
		_paint_leg(p, tiers, v, 1, 0.0)
	_paint_leg(p, tiers, v, 0, 0.4)
	p.part("trunk" + n, TRUNK, -1, 0.0, 0.5, 0.0, true)
	if bombs > 0:
		p.part("sash" + n, TRUNK, -1, 0.0, 0.8, 0.0, true)
	for i in bombs:
		p.part_at("frag" + n, TRUNK, _flat(-4.6 + 3.4 * float(i), -0.6, 5.0, v), 1.0, true)
	p.part("tail" + n, TAIL, -1, 0.0, 1.0, 0.0, true)
	if v == 2:
		_paint_arm(p, hp, v, 1, 1.2)
		_paint_arm(p, hp, v, 0, 1.2)
	p.part("head" + n, HEAD, -1, 0.0, 1.5, 0.0, true)
	if hp >= 3:
		p.part("casque" + n, HEAD, -1, 0.0, 1.8, 0.0, true)
	p.part("pack" + n, PACK, -1, 0.0, 2.4, 0.0, true)
	if shield > 0:
		p.part("revive%d%s" % [shield, n], PACK, -1, 0.0, 2.5)
		p.bone = PACK
		p.glow(_flat(-6.6, 15.6, 0.0, v), 5.0, 5.0, Color(AgentRig.REVIVE.r, AgentRig.REVIVE.g, AgentRig.REVIVE.b, 0.40), 2.2)
	if v == 2:
		_paint_wing(p, tiers, v, WING_L, 2.8)
	_paint_wing(p, tiers, v, WING_R, 2.8)
	if v < 2:
		_paint_gun(p, tiers, v, 4.0)
		_paint_arm(p, hp, v, 0, 5.0)
	return p.to_mesh()

static func _paint_leg(p: BakedPainter, tiers: Dictionary, v: int, i: int, z: float) -> void:
	var n: String = VIEW[v]
	var b: int = LEG[i]
	p.pick("thigh" + n, b, z)
	if i == 0:
		p.pick("kit" + n, b, z + 0.1)
	if int(tiers.get("hp", 0)) >= 2 and i == 0:
		p.pick("cuisse" + n, b, z + 0.2, true)
	p.pick("shin" + n, b + 2, z + 0.1, true)
	if int(tiers.get("dash_boost", 0)) > 0:
		p.pick("jet" + n, b + 2, z + 0.2, true)
	p.pick("boot" + n, b + 4, z + 0.1)

static func _paint_arm(p: BakedPainter, hp: int, v: int, i: int, z: float) -> void:
	var n: String = VIEW[v]
	var b: int = ARM[i]
	# 뒤에서 볼수록 앞으로 굽힌 아래팔이 위팔 너머에 있다
	if v == 0:
		p.pick("uarm" + n, b, z, i == 0)
	p.pick("farm" + n, b + 2, z, i == 0)
	if hp >= 1 and i == 0:
		p.pick("bracer" + n, b + 2, z + 0.2, true)
	if v > 0:
		p.pick("uarm" + n, b, z + 0.3, i == 0)
	p.part(("pauldron_big" if hp >= 1 else "pauldron") + n, b, -1, 0.0, z + 0.6, 0.0, i == 0)

static func _paint_wing(p: BakedPainter, tiers: Dictionary, v: int, bone_id: int, z: float) -> void:
	var g: int = mini(int(tiers.get("glide", 0)), 2)
	if g > 0:
		p.part("wing%d%s%s" % [g, "_far" if v == 2 and bone_id == WING_L else "", VIEW[v]], bone_id, -1, 0.0, z)

static func _paint_gun(p: BakedPainter, tiers: Dictionary, v: int, z: float) -> void:
	var hot: bool = int(tiers.get("fire_boost", 0)) > 0
	var wide: bool = int(tiers.get("multishot", 0)) > 0
	var id: String = "gun00" + VIEW[v]
	if v == 0:
		id = "gun%d%d%s" % [int(hot), int(wide), VIEW[v]]
	elif v == 1 and (hot or wide):
		id = "gun11" + VIEW[v]
	p.part(id, GUN, -1, 0.0, z, 0.0, true)

# ── 바꿔 끼우기 ───────────────────────────────────────────

# AgentRig 가 뼈를 셰이더로 넘기기 바로 앞에서 부른다.
func dress(rig: AgentRig) -> void:
	_rig = rig
	var frac: float = Engine.get_physics_interpolation_fraction()
	var tick: float = rig.get_physics_process_delta_time()
	var now: float = maxf(clock - (1.0 - frac) * tick, 0.0)
	_eye = Depth.eye(rig.host)
	var left: bool = rig.face() < 0.0
	motion.pose(now, _g)
	var side: float = _g.way + atan2(_g.root.x - _eye.x, Depth.EYE_D + _g.root.z)
	if left:
		side = PI - side
	if not on:
		turned = smoothstep(0.0, 0.05, now)
		if now < 0.045 or side < deg_to_rad(14.0):
			return
		on = true
		_borrow(rig)
	# 노드는 지난 물리 박자와 이번 물리 박자 사이에 그려진다. 그 자리와 크기를 빼고 나머지를 뼈에 적는다.
	var a: Vector3 = motion.root(maxf(clock - tick, 0.0))
	var b: Vector3 = motion.root(clock)
	_at = Depth.seen(Vector2(a.x, a.y), a.z, _eye).lerp(Depth.seen(Vector2(b.x, b.y), b.z, _eye), frac)
	_size = lerpf(1.0 - Depth.pull(a.z), 1.0 - Depth.pull(b.z), frac)
	_go_behind_fence(rig.mat)
	if left:
		_g.flip()
		_eye.x = -_eye.x
		_at.x = -_at.x
	_look(side)
	var skin: ArrayMesh = _mesh(rig._key, rig.tiers, _view)
	if rig.body.mesh != skin:
		rig.body.mesh = skin
	rig.squash = Vector2.ONE
	rig.shift = Vector2.ZERO
	gap = 0.0
	_solve()

# 뒷모습의 그림을 재질에 끼운다. 옆모습의 팔다리에 맞춘 그늘과 가슴의 등은 끈다.
func _borrow(rig: AgentRig) -> void:
	var tex: Dictionary = RoomPages.now("actors/" + SHEET).tex
	rig.mat.set_shader_parameter("tex_a", tex["a"])
	rig.mat.set_shader_parameter("tex_b", tex["b"])
	rig.mat.set_shader_parameter("sheet", BakedParts.SIZE[SHEET])
	rig.mat.set_shader_parameter("dye_not", float(GUN))
	var none: PackedVector4Array = PackedVector4Array()
	none.resize(8)
	rig.mat.set_shader_parameter("bars", none)
	none.resize(2)
	rig.mat.set_shader_parameter("worn_c", none)

# 난간 뒤로 들어서면 그 막대가 지나는 자리를 비워, 방의 그림에 있는 난간이 몸 앞에 보이게 한다.
func _go_behind_fence(mat: ShaderMaterial) -> void:
	if motion.fence.is_empty():
		return
	var k: float = smoothstep(motion.fence_at - 1.0, motion.fence_at + 5.0, _g.root.z)
	mat.set_shader_parameter("fenced", k)
	if k <= 0.0:
		return
	var bars := PackedVector4Array()
	for bar in motion.fence:
		var a: Vector2 = Depth.seen(Vector2(bar.x, bar.y), motion.fence_at, _eye)
		var b: Vector2 = Depth.seen(Vector2(bar.z, bar.w), motion.fence_at, _eye)
		bars.append(Vector4(a.x, a.y, b.x, b.y))
	mat.set_shader_parameter("fence", bars)
	mat.set_shader_parameter("fence_r", motion.fence_r * (1.0 - Depth.pull(motion.fence_at)))

# 돌아선 각도에 가장 가까운 한 벌을 고른다. 두 벌의 가운데에서 떨지 않게 조금 버틴다.
func _look(side: float) -> void:
	var best: int = 0
	for v in YAW.size():
		if absf(side - YAW[v]) < absf(side - YAW[best]):
			best = v
	if _view < 0 or absf(side - YAW[best]) + 0.06 < absf(side - YAW[_view]):
		_view = best

# 세 방향의 자리가 화면에서, 몸을 나르는 노드 기준으로 어디인가
func _seen(at: Vector3) -> Vector2:
	return (Depth.seen(Vector2(at.x, at.y), at.z, _eye) - _at) / _size

func _put(i: int, at: Vector2, ang: float, s: float = 1.0) -> void:
	_rig.bones[i] = Vector4(cos(ang) * s, sin(ang) * s, at.x, at.y)

func _solve() -> void:
	var f := Vector3(cos(_g.way), 0.0, sin(_g.way))
	var r := Vector3(f.z, 0.0, -f.x)
	var pelvis: Vector3 = _g.root + f * _g.ahead + r * _g.sway - Vector3(0.0, _g.hip, 0.0)
	var up: Vector3 = f * sin(_g.lean) - Vector3(0.0, cos(_g.lean), 0.0)
	var fore: Vector3 = f * cos(_g.lean) + Vector3(0.0, sin(_g.lean), 0.0)
	var wide: Vector3 = r * cos(_g.twist) + fore * sin(_g.twist)

	# 몸통. 구울 때의 목과 지금의 목이 놓인 쪽을 견주어 그만큼 돌린다.
	var at: Vector2 = _seen(pelvis)
	var neck: Vector3 = pelvis + up * NECK.y + fore * NECK.x
	var way: Vector2 = _seen(neck) - at
	var was: Vector2 = _flat(sin(LEAN) * NECK.y + cos(LEAN) * NECK.x, cos(LEAN) * NECK.y - sin(LEAN) * NECK.x, 0.0, _view)
	var bow: float = atan2(way.x, -way.y) - atan2(was.x, -was.y)
	_put(TRUNK, at, bow)
	_put(PACK, at, bow)
	_put(HEAD, _seen(neck), bow * 0.5)
	var c: float = cos(YAW[_view])
	_put(TAIL, _seen(pelvis + up * 1.6 - fore * 2.6), bow * 0.6 + _g.twist * 0.5 + 0.10 * c)
	var hinge: Vector3 = pelvis + up * 12.6 - fore * 5.6
	_put(WING_R, _seen(hinge + wide * 3.0), bow)
	_put(WING_L, _seen(hinge - wide * 3.0), bow)
	_put(SHADE, _seen(_g.root + f * _g.ahead), 0.0, clampf(1.0 - (_g.root.z - motion.deep - 60.0) / 14.0, 0.0, 1.0))

	for i in 2:
		var o: float = 1.0 - 2.0 * float(i)
		_leg(i, pelvis + r * HIPS * o + f * (-1.6 * _g.twist * o * 3.0), f, r * o)
		var arm: float = _g.swing[i] * _g.brisk
		# 가까운 쪽 손은 총을 옆구리에 끼고 있어 덜 흔들린다
		var lift: float = arm * 0.55 - 0.06 if i == 0 else arm
		var fold: float = _g.held + 0.10 * _g.swing[i] if i == 0 else _g.bent + 0.22 * _g.swing[i]
		_arm(i, pelvis + up * SHOULDER.y + fore * SHOULDER.x + wide * SHOULDER.z * o + Vector3(0.0, _g.drop, 0.0), f, r * o, lift, fold)

# 발바닥의 자리와 들린 각도에서 발목의 자리. 뒤꿈치를 들면 발볼을, 발끝을 들면 뒤꿈치를 축으로 돈다.
static func ankle(sole: Vector3, tilt: float, toe: float) -> Vector3:
	var px: float = BALL if tilt > 0.0 else -HEEL
	var turn: Vector2 = Vector2(-px, -ANKLE).rotated(tilt)
	return sole + Vector3(cos(toe), 0.0, sin(toe)) * (px + turn.x) + Vector3(0.0, turn.y, 0.0)

# 다리 하나. 발은 디딘 자리에 두고 엉덩이에서 거기까지 무릎을 접어 잇는다.
func _leg(i: int, from: Vector3, f: Vector3, out: Vector3) -> void:
	var tilt: float = _g.tilt[i]
	var ff := Vector3(cos(_g.toe[i]), 0.0, sin(_g.toe[i]))
	var foot: Vector3 = ankle(_g.sole[i], tilt, _g.toe[i])
	var d: Vector3 = foot - from
	var far: float = d.length()
	var l: float = clampf(far, 4.0, THIGH + SHIN - 0.05)
	gap = maxf(gap, far - l) if _g.firm[i] else gap
	var u: Vector3 = d / maxf(far, 0.001)
	var way: Vector3 = f + ff * 0.6 + out * 0.16
	way = (way - u * way.dot(u)).normalized()
	var k: float = (THIGH * THIGH + l * l - SHIN * SHIN) / (2.0 * THIGH * l)
	var knee: Vector3 = from + u * THIGH * k + way * THIGH * sqrt(maxf(1.0 - k * k, 0.0))
	foot = from + u * l
	var b: int = LEG[i]
	_limb("thigh", b, from, knee, f, THIGH)
	_limb("shin", b + 2, knee, foot, f, SHIN)
	var row: Array = BakedParts.PARTS[SHEET]["boot" + VIEW[_view]]
	var turned_by: float = (tilt - _frame(row, tilt)) * cos(YAW[_view])
	_put(b + 4, _seen(foot), turned_by)
	_put(b + 5, Vector2.ZERO, turned_by + tilt)

# 팔 하나. lift 는 위팔이 앞으로 들린 각도, fold 는 팔꿈치를 굽힌 각도다.
func _arm(i: int, from: Vector3, f: Vector3, out: Vector3, lift: float, fold: float) -> void:
	var elbow: Vector3 = from + (f * sin(lift) + Vector3(0.0, cos(lift), 0.0) + out * 0.17).normalized() * UARM
	var u: Vector3 = (f * sin(lift + fold) + Vector3(0.0, cos(lift + fold), 0.0) - out * 0.05).normalized()
	var wrist: Vector3 = elbow + u * FARM
	_limb("uarm", ARM[i], from, elbow, f, UARM)
	_limb("farm", ARM[i] + 2, elbow, wrist, f, FARM)
	if i == 0:
		_put(GUN, _seen(wrist + u * 2.4), 0.0)

# 구운 장들 가운데 이 각도에 가장 가까운 것의 각도
func _frame(row: Array, pitch: float) -> float:
	var step: float = row[9]
	return float(row[8]) + step * clampf(roundf((pitch - float(row[8])) / step), 0.0, float(row[5]) - 1.0)

# 마디 하나를 놓는다. 그림은 마디가 아래로 서 있게 구웠으므로(agent_back_parts 의 stood) 화면에서 누운 만큼 돌리고, 짧아 보이는 만큼 맞춘다.
# 보는 쪽으로 곧장 뻗어 거의 점으로 보이는 마디는 누운 각도를 말할 수 없어 구울 때 돌려 세우지 않았다. 여기서도 같은 정도로 덜 돌린다.
func _limb(id: String, b: int, from: Vector3, to: Vector3, f: Vector3, long: float) -> void:
	var v: Vector3 = to - from
	var pitch: float = atan2(v.dot(f), v.y)
	var k: float = _frame(BakedParts.PARTS[SHEET][id + VIEW[_view]], pitch)
	var way := Vector2(sin(k) * cos(YAW[_view]), cos(k) * cos(DOWN) - sin(k) * sin(YAW[_view]) * sin(DOWN))
	var m: float = way.length()
	var lie: float = atan2(-way.x, way.y)
	var stood: float = smoothstep(0.15, 0.40, m)
	var a: Vector2 = _seen(from)
	var d: Vector2 = _seen(to) - a
	var sure: float = smoothstep(2.0, 6.0, d.length())
	var ang: float = lerp_angle(lie * stood, atan2(-d.x, d.y) - lie * (1.0 - stood), sure)
	_put(b, a, ang, lerpf(1.0, clampf(d.length() / maxf(long * m, 0.1), 0.82, 1.22), sure))
	_put(b + 1, Vector2.ZERO, ang + pitch)
