class_name JammerRig
extends ActorRig

# 재머. VEIL 의 신호를 막는 기계다. 무거운 몸이 바닥에 놓여 있고 그 위에서 긴 안테나가 돈다.
# 몸과 안테나는 배전함(CutBox)처럼 여섯 면을 가진 상자라, 화면이 옆으로 흐르면 옆면이 보이고 안테나가 돌면 앞면과 뒷면이 번갈아 보인다.
# 조각은 tools/bake/Jam.gd 가 짓는다. 그림이 없는 방(옛 그림을 켠 동안, 웹에서 아직 받는 중)에서는 _paint 의 옛 그림이 나온다.
#
# 구운 몸의 메시(body)는 땅의 그늘과 정예 표시만 그린다. 상자들은 이 노드의 자식이라 방의 빛과 원근을 장치와 똑같이 받는다.

const PAGE: String = "jam"
const CASE := Vector3(36.0, 34.0, 28.0)         # tools/bake/Jam.gd 와 같은 치수
const BAR := Vector3(56.0, 12.0, 8.0)
const BAR_Y: float = -56.0                      # 안테나의 가운데 높이
const YAW: float = 0.50                         # 몸을 비스듬히 돌려 놓은 각도. 앞면이 요원이 오는 왼쪽을 본다
const TURN: float = 2.5                         # 안테나가 한 바퀴 도는 시간(초). 전파가 이 박자로 퍼진다(JammerField)
const LAMP := Color(0.74, 0.30, 1.0)
const CASE_FACES: Dictionary = {"front": "jam_front", "back": "jam_back", "left": "jam_left", "right": "jam_right", "top": "jam_top"}
const BAR_FACES: Dictionary = {"front": "bar_front", "back": "bar_back", "left": "bar_left", "right": "bar_right", "top": "bar_top", "bottom": "bar_base"}
const WHIPS: Array = [["whip_long", Vector3(-14.0, -34.0, -9.6)], ["whip_short", Vector3(14.0, -34.0, -9.6)]]

const DARK := Color(0.17, 0.165, 0.20)
const STEEL := Color(0.52, 0.51, 0.58)

var solid: bool = false                         # 구운 상자로 서 있는가
var spin: float = 0.0                           # 안테나가 돈 각도
var power: float = 1.0                          # 등의 세기. 부서지면 꺼진다
var _under: MeshInstance2D = null               # 몸 뒤의 것들. 전선과 채찍 안테나
var _case: MeshInstance2D = null
var _bar: MeshInstance2D = null
var _shake: float = 0.0
var _gap: float = 0.0                           # 몸 밑에서 바닥까지의 거리
var _gap_at: Vector2 = Vector2.INF
var _lamp_now: float = -1.0
var _torn: Transform3D = Transform3D.IDENTITY   # 떨어져 나간 안테나의 자리와 방향
var _torn_v: Vector3 = Vector3.ZERO
var _torn_w: Vector3 = Vector3.ZERO

func _init() -> void:
	solid = RoomPages.known("devices/" + PAGE)      # 미리 그려 둘 때(warm)는 그림이 아직 오지 않았어도 그늘만 짓는다
	rooted = true
	head_top = -66.0
	middle = -24.0
	thud = "shell_fall"
	thud_at = 0.10

func mount(parent: Node2D, key: String) -> ActorRig:
	solid = BakedDevice.here(PAGE)
	if solid:
		_under = BakedDevice.blank(self, 0, "Behind")
		_case = BakedDevice.blank(self, 0, "Case")
		_bar = BakedDevice.blank(self, 0, "Bar")
	super(parent, key)
	move_child(body, 0)                         # 그늘은 상자 밑에 깔린다
	return self

func _mesh_id(key: String) -> String:
	return key + "#" if solid else key

# ── 상자로 세운 몸 ─────────────────────────────────────────

func _seat() -> Transform3D:
	return Transform3D(Basis(Vector3(0.0, 1.0, 0.0), -YAW), Vector3(0.0, -CASE.y * 0.5 + _gap, -ASIDE))

# 몸과 그 뒤의 것들을 놓는다. 흔들리거나 등의 밝기가 바뀔 때만 다시 부른다.
func _stand(leads: bool) -> void:
	var o: Dictionary = {"own": LAMP.lerp(Color(0.04, 0.04, 0.05), 1.0 - power), "gain": 0.5 + 0.5 * power}
	var seat: Transform3D = _seat()
	seat.origin.x += sin(clock * 70.0) * 1.6 * _shake
	var b := BakedDevice.new()
	if leads:
		b.plane("jam_lead", Transform3D(Basis.IDENTITY, Vector3(0.0, _gap, -ASIDE - 8.0)))
	for w: Array in WHIPS:
		var at: Vector3 = seat * ((w[1] as Vector3) + Vector3(0.0, CASE.y * 0.5, 0.0))
		b.plane(str(w[0]), Transform3D(Basis(Vector3(0.0, 0.0, 1.0), _shake * 0.34 * sin(clock * 38.0 + at.x) + 0.02 * sin(clock * 1.7 + at.x)), at))
	b.into(_under)
	b = BakedDevice.new()
	b.block(CASE_FACES, seat, CASE, o)
	b.plane("jam_mast", Transform3D(Basis.IDENTITY, Vector3(seat.origin.x, -CASE.y + _gap, -ASIDE)))
	b.into(_case)

func _sweep(frame: Transform3D) -> void:
	var eye: Vector2 = Depth.eye(self) - global_position if is_inside_tree() else Vector2(0.0, -300.0)
	var o: Dictionary = {"own": LAMP.lerp(Color(0.04, 0.04, 0.05), 1.0 - power), "gain": 0.5 + 0.5 * power}
	BakedDevice.new().block(BAR_FACES, frame, BAR, o, Vector3(eye.x, eye.y, Depth.EYE_D)).into(_bar)

func _bar_frame() -> Transform3D:
	return Transform3D(Basis(Vector3(0.0, 1.0, 0.0), -spin), Vector3(sin(clock * 70.0) * 2.4 * _shake, BAR_Y + _gap, -ASIDE))

# 상자들은 불이 꺼진 방에서 스스로 어두워진다. 요원의 손전등이나 비상등이 닿은 만큼(night_lit)만 되돌린다. 맞은 순간에는 번쩍인다.
func _tone() -> void:
	var k: float = 1.0
	if LightsOut.dark > 0.0:
		var lit: Variant = mat.get_shader_parameter("night_lit")
		k = lerpf(1.0, 3.0, LightsOut.dark * clampf(float(lit) if lit != null else 0.0, 0.0, 1.0))
	var c := Color(k, k, k).lerp(Color(1.7 * k, 1.6 * k, 1.75 * k), hurt)
	for m: MeshInstance2D in [_under, _case, _bar]:
		m.modulate = c

# ── 옛 그림 ────────────────────────────────────────────────

func _paint(p: ActorPainter) -> void:
	p.bone = 0
	p.outline = false
	p.glow(Vector2(0.0, 0.6), 30.0, 4.4, Color(0.0, 0.0, 0.0, 0.55), 1.4, 20)
	if solid:
		return
	p.outline = true
	p.plate(1.6)
	p.shape(p.rounded([Vector2(-18.0, 0.0), Vector2(-18.0, -34.0), Vector2(18.0, -34.0), Vector2(18.0, 0.0)], 2.0), DARK)
	p.shape(p.rounded([Vector2(-3.0, -33.0), Vector2(-3.0, -52.0), Vector2(3.0, -52.0), Vector2(3.0, -33.0)], 0.8), STEEL)
	p.shape(p.rounded([Vector2(-27.0, -50.0), Vector2(-27.0, -62.0), Vector2(27.0, -62.0), Vector2(27.0, -50.0)], 2.0), DARK.lightened(0.08))
	p.outline = false
	p.lit()
	for i in 4:
		p.stroke([Vector2(-12.0 + 4.0 * float(i), -14.0), Vector2(-12.0 + 4.0 * float(i), -18.0 - 3.4 * float(i))], 2.4, LAMP)
	p.stroke([Vector2(-20.0, -56.0), Vector2(20.0, -56.0)], 3.0, LAMP)

# ── 매 프레임 ──────────────────────────────────────────────

func _pose(dt: float) -> void:
	put(0, Vector2(0.0, _gap))
	if hurt > 0.9:
		_shake = 1.0
	var still: bool = _shake <= 0.0
	_shake = maxf(0.0, _shake - dt * 3.6)
	spin = fposmod(spin + TAU * dt / TURN, TAU)
	if not solid:
		return
	_find_floor()
	for m: MeshInstance2D in [_under, _case, _bar]:
		m.scale = Vector2(face(), 1.0) * unscale()      # 상자는 좌우로 뒤집을 수 없다. 뒤집으면 원근이 거꾸로 선다
	if not still or _lamp_now != power or dt == 0.0:
		_lamp_now = power
		_stand(true)
	_sweep(_bar_frame())
	_tone()

# 재머는 중력을 받지 않아 놓인 높이에 그대로 있다. 바닥까지의 거리를 재서 그만큼 내려 그린다.
func _find_floor() -> void:
	var at: Vector2 = host.global_position
	if at.is_equal_approx(_gap_at) or clock < 0.05:
		return
	_gap_at = at
	var ray := PhysicsRayQueryParameters2D.create(at + Vector2(0.0, -6.0), at + Vector2(0.0, 36.0), 1)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(ray)
	_gap = clampf((hit["position"] as Vector2).y - at.y, 0.0, 32.0) if not hit.is_empty() else 0.0
	_stand(true)

# 부서진다. 안테나가 축에서 떨어져 돌면서 바닥에 나뒹굴고, 몸은 등이 꺼진 채 그 자리에 남는다.
func _pose_dying(t: float, dt: float) -> void:
	_fall_v.x = 0.0
	put(0, Vector2.ZERO)
	if not solid:
		return
	if _torn_v == Vector3.ZERO:
		var way: float = 1.0 if _fell_forward else -1.0
		_gap = 0.0
		_torn = _bar_frame()
		_torn_v = Vector3(-150.0 * way, -300.0, 40.0)
		_torn_w = Vector3(3.0, 5.0 * way, -7.5 * way)
		_shake = 1.0
	_shake = maxf(0.0, _shake - dt * 2.4)
	power = 0.0 if t > 0.32 else (1.0 if fmod(t, 0.11) < 0.05 else 0.15)
	_torn_v.y += 1250.0 * dt
	_torn.origin += _torn_v * dt
	if _torn.origin.y > -6.0:
		_torn.origin.y = -6.0
		_torn_v = Vector3(_torn_v.x * 0.45, -_torn_v.y * 0.24 if _torn_v.y > 160.0 else 0.0, 0.0)
		_torn_w *= 0.35
	if _torn_w.length() > 0.02:
		_torn.basis = (Basis(_torn_w.normalized(), _torn_w.length() * dt) * _torn.basis).orthonormalized()
	_stand(true)
	_sweep(_torn)
	var dark: float = lerpf(1.0, 0.45, smoothstep(0.15, 0.7, t))
	var gone: float = 1.0 if stay else 1.0 - smoothstep(LIE_TIME - 0.6, LIE_TIME, t)
	for m: MeshInstance2D in [_under, _case, _bar]:
		m.modulate = Color(dark * gone, dark * gone, dark * gone, gone)
