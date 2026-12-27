class_name HulkRig
extends ActorRig

# 막 3의 보스 SENTINEL. 어깨가 머리보다 높은 무쇠 덩어리가 분사구로 떠 있고, 두 팔 끝이 말뚝 박는 망치다.
# 3D 로 구운 조각(tools/bake/Hulk.gd)을 관절로 이어 움직인다. 그림이 오지 않았으면 예전 몸(SentinelRig)이 대신한다.
#
# 팔이 곧 상태다. 바닥에 떨어져 팔을 벌리고 누우면 때릴 때, 뒤로 당기면 돌진하기 직전, 머리 위로 들면 내리찍기 직전이다. 가슴 앞에 모은 팔(guard, clutch)은 맞지 않는 때다.
# 맞는 몸은 몸통(95x68)과 두 망치다. 망치의 상자는 그려진 관절에서 그때그때 가져온다(arms). 총알이 맞는 자리와 요원이 다치는 자리가 같다.
# 아래팔까지 맞게 하면 봇이 한 판에 서너 번 더 다쳐서 뺐다(2026-12-26).
# 떨어지거나 페이즈가 바뀌면 갑옷이 떨어져 나가 바닥에 구르고, 속불과 눈이 더 뜨거운 색이 된다.
#
# 조각의 앞은 -x 다. 왼쪽을 볼 때의 각도가 17도, 정면이 90도, 오른쪽을 볼 때가 163도다. 왼쪽부터 정면까지 다섯 각도로 구웠고(TURNS)
# 정면을 지나면 전체를 뒤집어 같은 그림을 거꾸로 쓴다. 몸이 좌우로 같게 지어져 있어서 정면에서 뒤집어도 이어진다.
# 돌 때는 머리가 먼저, 몸통이 그다음, 팔이 마지막이다. 어깨와 목과 허리의 자리는 3차원에 두고 각도마다 화면의 자리와 크기와 앞뒤를 셈한다.

const PAGE: String = "sentinel"
const SMALL := Vector2(0.5, 0.5)            # 조각은 두 배로 구웠다
const UPPER: float = 68.0                   # 어깨에서 팔꿈치까지
const TUBE: float = 56.0                    # 팔꿈치에서 아래팔 통의 끝까지
const GRIP: float = 18.0                    # 통의 끝에서 망치 가운데까지(쇠봉이 다 들어갔을 때)
const FACE: float = 34.0                    # 망치 가운데에서 앞면의 이빨 끝까지
const SOLE: float = 46.0                    # 망치 앞면의 반너비. 팔이 비스듬하면 모서리가 가운데보다 한참 낮다
const SHAFT: float = 74.0                   # 쇠봉의 위 끝에서 망치 가운데까지
# 망치에서 맞는 상자. 그려진 바깥선의 8할쯤이고, 조각의 관절이 원점이다
const HIT_HEAD := Rect2(-31.0, -13.0, 62.0, 38.0)
const NEAR_AT := Vector2(5.2, -38.0)
const FAR_AT := Vector2(-35.8, -38.0)
const NECK_AT := Vector2(-48.0, -6.0)
const WAIST_AT := Vector2(0.0, 34.0)
const BACK := Vector2(40.0, -84.0)          # 등에 케이블이 꽂힌 자리
const FOLD: float = 35.0                    # 바닥에 내려앉을 때 허리가 접혀 들어가는 길이
const BEHIND: float = 64.0                  # 떠 있는 동안 요원의 줄에서 뒤로 물러나 있는 깊이. 발판은 뒤로 36 까지 있다
const LANDED: float = 40.0                  # 발판에 내리찍고 섰을 때의 깊이. 발판의 뒤 끝을 딛고, 요원은 그 앞을 지나간다
# 몸을 돌리는 동안
const TURNS: Array[float] = [17.0, 35.0, 54.0, 72.0, 90.0]      # 구운 각도
const REST: float = 17.0                    # 옆모습. 멈춰 있을 때는 늘 이 각도다
const RATE: Vector3 = Vector3(820.0, 640.0, 640.0)                # 머리, 몸통, 팔이 도는 빠르기(도/초)
const LAG: Vector2 = Vector2(24.0, 20.0)                          # 머리가 이만큼 앞서면 몸통이, 몸통이 이만큼 앞서면 팔이 돌기 시작한다
const ARM_AT := Vector3(-16.0, -38.0, 70.0)                       # 어깨. 몸 가운데에서 앞(-x), 위(-y), 옆(z)
const NECK_X: float = -50.0
const EYE_D: float = 1306.0                                       # 이 거리에서 본 크기로 앞뒤의 팔을 키우고 줄인다
# 팔이 보는 쪽으로 뻗으면 길이는 줄고 굵기가 보인다. 조각마다 굵기를 길이로 나눈 값(위팔, 쇠봉, 통, 망치)
const STOUT: Array[float] = [0.45, 0.25, 0.55, 1.30]
const NEAR_BIG: float = 1.058
const FAR_BIG: float = 0.954
const FAR_DIM := Color(0.50, 0.55, 0.64)
const EYES: Array[Color] = [Color(1.0, 0.10, 0.05), Color(1.0, 0.26, 0.07), Color(1.0, 0.52, 0.22)]
const FIRES: Array[Color] = [Color(1.0, 0.30, 0.07), Color(1.0, 0.38, 0.09), Color(1.0, 0.52, 0.18)]
const ALARM := Color(1.0, 0.36, 0.20)
# 옛 VEIL 이 큰 공격을 시켰다(BossSentinel.order_t). 등의 케이블로 내려온 보랏빛이 몸에 닿으면 붉던 눈과 어깨의 등이 이 색으로 바뀌고, 그 순간 몸이 한 번 어긋난다
const RULED := Color(0.60, 0.27, 1.0)
const ORDER_T: float = 0.34                 # 시킨 다음 빛이 케이블을 타고 등에 닿기까지
const TEAR_T: float = 0.22
const TEAR: Shader = preload("res://assets/shaders/body_tear.gdshader")

# 자세. 가까운 팔(위팔, 아래팔의 각도, 쇠봉이 나온 길이), 먼 팔, 몸의 숙임, 머리의 숙임, 허리를 접은 정도.
# 각도는 도이고 0 이 곧게 늘어뜨린 것, 앞으로 들수록 커진다.
const POSE: Dictionary = {
	"hover": [38.0, 10.0, 12.0, 50.0, 26.0, 10.0, 4.0, 0.0, 0.0],
	"coil": [-48.0, 62.0, 2.0, -36.0, 74.0, 2.0, -12.0, -4.0, 0.6],
	"ram": [-40.0, 92.0, 0.0, -62.0, 94.0, 4.0, 10.0, 8.0, 1.0],
	"raise": [158.0, 172.0, 30.0, 150.0, 168.0, 34.0, -8.0, 14.0, 0.0],
	"dive": [138.0, 162.0, 40.0, 130.0, 156.0, 40.0, 8.0, 14.0, 0.5],
	"plant": [104.0, 2.0, -4.0, 116.0, -6.0, -4.0, 5.0, 10.0, 1.0],
	"limp": [10.0, -6.0, 36.0, 20.0, 2.0, 40.0, 12.0, 22.0, 0.0],
	"fall": [104.0, 142.0, 26.0, -96.0, -138.0, 26.0, -16.0, -20.0, 0.0],
	"down": [62.0, 87.0, 12.0, -56.0, -86.0, 14.0, 9.0, 26.0, 1.0],
	"vent": [76.0, 40.0, 18.0, -58.0, -28.0, 18.0, -6.0, -12.0, 0.0],
	"guard": [30.0, 128.0, 0.0, 10.0, 142.0, 0.0, -4.0, 8.0, 0.3],
	"sleep": [6.0, 0.0, 4.0, 12.0, 6.0, 4.0, 8.0, 24.0, 0.0],
	"roar": [118.0, 138.0, 22.0, 128.0, 150.0, 22.0, -14.0, -18.0, 0.0],
	"clutch": [-8.0, 112.0, 0.0, 4.0, 104.0, 0.0, 6.0, 12.0, 0.0],
}
# 자세를 잡는 빠르기. 무거운 팔이라 조금 지나쳤다가 돌아온다
const PACE: Dictionary = {"hover": 5.0, "coil": 11.0, "ram": 24.0, "raise": 10.0, "dive": 15.0, "plant": 36.0, "limp": 6.0, "fall": 13.0, "down": 17.0, "vent": 9.0, "guard": 15.0, "sleep": 3.0,
	"roar": 13.0, "clutch": 8.0}

static var _forms: Dictionary = {}

var _hull: Node2D = Node2D.new()             # 숙이고 떨리는 몸 전체
var _yaw: Node2D = Node2D.new()              # 좌우로 도는 틀
var _torso: Node2D = null
var _skirt: Node2D = null
var _skull: Node2D = null
var _near: Array[Node2D] = []                # 위팔, 쇠봉, 통, 망치, 어깨
var _far: Array[Node2D] = []
var _lines: Array[CanvasItem] = []
var _back: Node2D = null
var _front: Node2D = null
var _now: PackedFloat32Array = PackedFloat32Array(POSE["hover"])
var _rush: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
var _act: String = "hover"
var _worn: int = -1                          # 갑옷이 떨어져 나간 정도(0~4)
var _side: float = 1.0                       # 1 이면 왼쪽(조각의 앞), -1 이면 오른쪽을 본다
var _ang: Vector3 = Vector3(17.0, 17.0, 17.0)     # 머리, 몸통, 팔이 지금 보는 각도(17~163)
var _flip: bool = false                      # 몸통이 정면을 지나 오른쪽을 본다. 이때는 _yaw 를 뒤집고 가까운 팔과 먼 팔이 바뀐다
var _lost: Array[bool] = [false, false]      # 어깨판이 떨어져 나간 팔. 가까운 팔, 먼 팔
var _first: int = 1                          # 먼저 뜯긴(또는 뜯길) 어깨가 지금 어느 팔인가. 0 가까운 팔, 1 먼 팔
var _ids: Dictionary = {}                    # 조각이 지금 입고 있는 그림
var _eye: float = 0.0
var _eye_col: Color = EYES[0]
var _fire: float = 0.4
var _fire_col: Color = FIRES[0]
var _jet: float = 0.0
var _thrust: float = 1.0                     # 허리 밑 분사구의 불. 증기에 맞아 떨어지면 꺼진다
var _tuck: float = 0.0                       # 머리를 어깨 사이로 집어넣은 정도
var _pod: float = 0.0
var _bay: float = 0.0
var _look: float = 0.0
var _step: float = 0.0                 # 이번에 흐른 시간. 고개를 돌리는 빠르기가 주사율을 타지 않게 _watch 가 쓴다
var _lift: float = 0.0                 # 바닥에 파묻히지 않게 몸을 들어 올린 높이
var _beat: float = 0.0
var _jolt: float = 0.0
var _wake: float = 0.0
var _puff: float = 0.0
var _gap: float = 9999.0                     # 몸 가운데에서 발밑 바닥까지
var _gap_t: float = 0.0
var _gone: bool = false
var _rule: float = 0.0                       # 옛 VEIL 의 빛이 눈과 등에 든 정도
var _torn: float = 0.0                       # 몸이 어긋나 있을 남은 시간
var _rip: ShaderMaterial = null              # 어긋난 몸을 그리는 재질. 처음 어긋날 때 만든다

func _init() -> void:
	head_top = -112.0
	middle = 0.0
	bounds = Rect2(-280.0, -280.0, 560.0, 560.0)

# 새 몸으로 그릴 수 있는가
static func able() -> bool:
	return BakedDevice.here(PAGE)

# ── 짓기 ──────────────────────────────────────────────────

func mount(parent: Node2D, key: String) -> ActorRig:
	name = "Visual"
	host = parent
	_key = key
	mat = BakedDevice.material_of(PAGE).duplicate() as ShaderMaterial
	mat.set_shader_parameter("back_light", Vector3(0.62, 0.74, 0.95) * 1.5)
	mat.set_shader_parameter("glare", 0.18)
	add_child(_yaw)
	_yaw.add_child(_hull)
	_back = Fx.canvas(_hull, _paint_back)
	_far = [_limb("hulk_upper"), _limb("hulk_piston"), _limb("hulk_barrel"), _limb("hulk_hammer"), _limb("hulk_shoulder_b", true)]
	for n in _far:
		n.modulate = FAR_DIM
	_skirt = _limb("hulk_skirt", true)
	_torso = _limb("hulk_body0", true)
	_skull = _limb("hulk_head0", true)
	_near = [_limb("hulk_upper"), _limb("hulk_piston"), _limb("hulk_barrel"), _limb("hulk_hammer"), _limb("hulk_shoulder", true)]
	_front = Fx.canvas(_hull, _paint_front)
	armor(_tier() * 2)
	_pose(0.0)
	parent.add_child(self)
	if parent.has_signal("killed"):
		parent.connect("killed", _on_killed)
	return self

static func _form(id: String, kind: int) -> ArrayMesh:
	var key: String = "%s:%d" % [id, kind]
	if not _forms.has(key):
		_forms[key] = BakedDevice.new().part(id, Vector2.ZERO, {"grow": SMALL, "kind": kind, "own": Color.WHITE if kind == BakedDevice.Kind.LIGHT else Color.BLACK}).mesh()
	return _forms[key]

# 조각 하나. 뒤에 깔리는 윤곽, 몸, 그 위에 더해지는 제 불빛의 세 겹이다
func _limb(id: String, own: bool = false) -> Node2D:
	var n := Node2D.new()
	_hull.add_child(n)
	for kind in ([BakedDevice.Kind.LINE, BakedDevice.Kind.BODY, BakedDevice.Kind.LIGHT] if own else [BakedDevice.Kind.LINE, BakedDevice.Kind.BODY]):
		var m: MeshInstance2D = BakedDevice.show(_form(id, int(kind)), PAGE)
		m.material = mat
		if int(kind) == BakedDevice.Kind.LINE:
			m.z_index = -1
			m.visible = false
			_lines.append(m)
		n.add_child(m)
	return n

func _wear(n: Node2D, id: String) -> void:
	for i in n.get_child_count():
		(n.get_child(i) as MeshInstance2D).mesh = _form(id, [BakedDevice.Kind.LINE, BakedDevice.Kind.BODY, BakedDevice.Kind.LIGHT][i])

# 갑옷이 떨어져 나간 정도를 정한다. 0 온전, 1 먼 어깨, 2 옆판, 3 투구의 챙, 4 앞가슴과 가까운 어깨. 싸우는 중이면 떨어진 판이 바닥에 구른다
func armor(n: int) -> void:
	if n == _worn:
		return
	var was: int = _worn
	_worn = n
	var gone: int = (1 if n >= 1 else 0) + (1 if n >= 4 else 0)
	for i in [1, 0]:                                     # 먼 쪽부터 떨어진다
		var had: int = int(_lost[0]) + int(_lost[1])
		if had < gone and not _lost[i]:
			_lost[i] = true
			if was >= 0 and is_inside_tree():
				_drop("hulk_shoulder_b" if i == 1 else "hulk_shoulder", (_far if i == 1 else _near)[4], Vector2(-90.0, -260.0) if i == 1 else Vector2(70.0, -320.0), -3.0 if i == 1 else 3.4)
		elif had > gone and _lost[i]:
			_lost[i] = false
	_change()

# 각도와 부서진 정도에 맞는 그림으로 갈아입힌다
func _change() -> void:
	var a: Vector3 = _local()
	_suit(_torso, "hulk_body%d" % (2 if _worn >= 4 else (1 if _worn >= 2 else 0)), a.y)
	_suit(_skull, "hulk_head%d" % (1 if _worn >= 3 else 0), a.x)
	for i in 2:
		var arm: Array[Node2D] = _near if i == 0 else _far
		for k in 4:
			_suit(arm[k], ["hulk_upper", "hulk_piston", "hulk_barrel", "hulk_hammer"][k], a.z)
		_suit(arm[4], "hulk_stump" if _lost[i] else ("hulk_shoulder" if i == 0 or _turn_of(a.z) > 0 else "hulk_shoulder_b"), a.z)

func _suit(n: Node2D, id: String, deg: float) -> void:
	var k: int = _turn_of(deg)
	var to: String = id if k == 0 else "%s_t%d" % [id, int(TURNS[k])]
	if _ids.get(n, "") != to:
		_ids[n] = to
		_wear(n, to)

# 뒤집힌 틀에서 본 각도. 몸통은 언제나 90 이하이고, 먼저 돈 머리와 늦게 도는 팔은 90 을 넘기도 한다
func _local() -> Vector3:
	return Vector3(180.0, 180.0, 180.0) - _ang if _flip else _ang

# 그 각도에 가장 가까운 그림의 번호
static func _turn_of(deg: float) -> int:
	var d: float = minf(deg, 180.0 - deg)
	var best: int = 0
	for i in TURNS.size():
		if absf(TURNS[i] - d) < absf(TURNS[best] - d):
			best = i
	return best

# 옆모습에서 앞뒤로 뻗은 길이가 그 각도에서 보이는 몫. 멈춰 있을 때 1, 정면에서 0, 반대쪽을 보면 -1 이다
static func _reach_of(deg: float) -> float:
	return cos(deg_to_rad(deg)) / cos(deg_to_rad(REST))

# 머리, 몸통, 팔을 차례로 돌린다
func _swing(dt: float) -> void:
	var to: float = REST if _side > 0.0 else 180.0 - REST
	if dt <= 0.0:
		_ang = Vector3(to, to, to)
	else:
		_ang.x = _ease_turn(_ang.x, to, RATE.x, dt)
		if absf(_ang.x - _ang.y) >= LAG.x or is_equal_approx(_ang.x, to):
			_ang.y = _ease_turn(_ang.y, to, RATE.y, dt)
		if absf(_ang.y - _ang.z) >= LAG.y or is_equal_approx(_ang.y, to):
			_ang.z = _ease_turn(_ang.z, to, RATE.z, dt)
	if (_ang.y > 90.0) != _flip:
		_flip = not _flip
		if dt > 0.0:
			_trade()
	_change()

static func _ease_turn(from: float, to: float, rate: float, dt: float) -> float:
	return move_toward(from, to, minf(rate, 120.0 + absf(to - from) * 22.0) * dt)

# 정면을 지나는 순간 가까운 팔이 먼 팔이 된다. 팔은 있던 자리에 그대로 있고, 거기서부터 새 자세로 움직인다
func _trade() -> void:
	for i in 3:
		var now: float = _now[i]
		_now[i] = _now[i + 3]
		_now[i + 3] = now
		var rush: float = _rush[i]
		_rush[i] = _rush[i + 3]
		_rush[i + 3] = rush
	if _lost[0] or _lost[1]:
		_first = 1 - _first
	_lost.reverse()

# 떨어져 나간 조각을 바닥에 굴린다
func _drop(id: String, from: Node2D, v: Vector2, spin: float) -> void:
	var c := Chunk.new()
	var m: MeshInstance2D = BakedDevice.show(_form(id, BakedDevice.Kind.BODY), PAGE)
	m.material = mat
	c.add_child(m)
	c.v = Vector2(v.x * _side, v.y)
	c.spin = spin * _side
	host.get_parent().add_child(c)
	c.global_transform = from.global_transform
	c.keep = c.scale
	Fx.spark_shower(host.get_parent(), from.global_position, 0.9)

# ── ActorRig 의 약속 ──────────────────────────────────────

func repaint(_id: String) -> void:
	pass

func flush() -> void:
	pass

func _leaves_body() -> bool:
	return false

func _place_marks() -> void:
	pass

func _watch_marks() -> void:
	pass

func _near_view() -> bool:
	if not is_inside_tree():
		return false
	var at: Vector2 = get_global_transform_with_canvas().origin
	var size: Vector2 = get_viewport().get_visible_rect().size
	return at.x > -360.0 and at.x < size.x + 360.0 and at.y > -360.0 and at.y < size.y + 360.0

func veil_line(col: Color, drawn: float = 1.0, broken: float = 0.0, thick: float = 1.5) -> bool:
	if _gone:
		return false
	var on: bool = col.a > 0.004 and _torn <= 0.0       # 어긋나는 동안에는 VEIL 의 윤곽도 끊긴다. 윤곽은 몸보다 뒤에 따로 그려져서 함께 밀리지 않는다
	for n in _lines:
		n.visible = on
	if on:
		mat.set_shader_parameter("line_col", Vector4(col.r, col.g, col.b, col.a))
		mat.set_shader_parameter("line_how", Vector4(drawn, broken, thick, 2.4))
		mat.set_shader_parameter("line_span", Vector2(global_position.y - 150.0, global_position.y + 190.0))
	return true

# ── 움직임 ────────────────────────────────────────────────

# 지금 잡을 자세의 이름. 시험판의 보스는 이것만 덮어쓰면 된다
func _stance() -> String:
	var sweep: int = int(f("_sweep_state"))
	if sweep == 1 or sweep == 3:
		return "coil"
	if sweep in [2, 4, 8]:
		return "ram"
	if sweep == 5:
		return "raise"
	if sweep == 6:
		# 바닥에 닿기 조금 전부터 내려친다. 닿는 순간에 망치도 바닥에 있어야 한다
		var to: Variant = host.get("_lunge_target")
		var far: float = global_position.distance_to((to as Vector2) + Vector2(0.0, -42.0)) if to is Vector2 else INF
		return "plant" if far < 110.0 else "dive"
	if sweep == 7:
		return "plant"
	if b("self_destruct_active"):
		return "clutch"
	if f("intro_hold") > 0.0:
		return str(["sleep", "hover", "roar", "hover"][clampi(int(f("waking")), 0, 3)])
	if f("phase_freeze_t") > 0.0:
		return "roar"
	if f("down") > 0.0:
		return ["fall", "down", "plant"][clampi(int(f("down")) - 1, 0, 2)] if f("down") < 3.0 or f("_down_t") > 0.24 else "hover"
	if f("stall_t") > 0.0:
		return "limp"
	return "hover"

# 어느 쪽을 보는가. 1 왼쪽, -1 오른쪽
func _facing() -> float:
	if int(f("_sweep_state")) in [1, 2, 3, 4, 8]:
		return -signf(f("_sweep_dir", 1.0))
	if _act in ["plant", "dive", "limp", "fall", "down", "sleep", "clutch"] or not is_inside_tree():
		return _side
	var hero: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if hero == null or absf(hero.global_position.x - global_position.x) < 46.0:
		return _side
	return 1.0 if hero.global_position.x < global_position.x else -1.0

func _pose(dt: float) -> void:
	if b("dead"):
		_burst(dt)
		return
	var tier: int = clampi(int(f("phase", 1.0)) - 1, 0, 2)
	_dress(tier)
	var was: String = _act
	_act = _stance()
	if was == "sleep" and _act != "sleep":
		_wake = 0.8                                      # 깨어나면 먼저 두 팔을 치켜든다
	_wake = maxf(0.0, _wake - dt)
	if _wake > 0.0 and _act == "hover":
		_act = "roar"
	if _act in ["plant", "down"] and was != _act and dt > 0.0:
		_jolt = 1.0
	_side = _facing()
	_swing(dt)
	var v: Vector2 = vel()
	var ahead: float = -v.x * _side                      # 앞으로 가는 빠르기
	var goal: PackedFloat32Array = PackedFloat32Array(POSE[_act])
	_sway(goal, ahead)
	_reach(goal, dt)
	_settle(goal, float(PACE[_act]), dt)
	_feel(dt, tier)
	_step = dt
	_put(v)

# 갑옷이 부서진 정도. 떨어진 횟수와 페이즈 가운데 앞선 쪽이다. 바닥에 처박힌 순간에 조각이 떨어져 나가고, 총으로만 싸워도 페이즈를 따라 벗겨진다
func _tier() -> int:
	return clampi(maxi(int(f("phase", 1.0)) - 1, int(f("falls"))), 0, 2)

# 갑옷과 불빛의 색. 시험판은 갑옷만 따로 정한다
func _dress(tier: int) -> void:
	armor(_tier() * 2)
	_eye_col = EYES[tier]
	_fire_col = FIRES[tier]

# 자세에 얹는 숨과 흔들림
func _sway(goal: PackedFloat32Array, ahead: float) -> void:
	var calm: float = 1.0 if _act in ["hover", "limp", "sleep", "vent"] else 0.25
	goal[0] += (3.0 * sin(clock * 1.15) - clampf(ahead * 0.045, -16.0, 16.0)) * calm
	goal[1] += (4.0 * sin(clock * 1.15 - 0.7) - clampf(ahead * 0.055, -20.0, 20.0)) * calm
	goal[3] += (3.4 * sin(clock * 1.0 + 1.9) - clampf(ahead * 0.045, -16.0, 16.0)) * calm
	goal[4] += (4.6 * sin(clock * 1.0 + 1.2) - clampf(ahead * 0.055, -20.0, 20.0)) * calm
	goal[6] += clampf(ahead / 640.0, -1.0, 1.0) * 9.0 * calm
	if _act == "limp":
		goal[6] += 5.0 * sin(clock * 2.1)
		goal[7] += 4.0 * sin(clock * 2.1 - 0.6)

# 망치가 바닥 밑으로 들어가지 않게 한다. 쇠봉을 먼저 넣고, 그래도 길면 팔꿈치를 앞으로 벌린다.
# 돌진하는 동안에는 팔꿈치를 등 뒤로 더 치켜들고 망치를 가슴 앞에 눕혀 둔다. 앞으로 벌리면 두 팔이 바닥을 뚫고 늘어진 채 달려온다.
func _reach(goal: PackedFloat32Array, dt: float) -> void:
	_gap_t -= dt
	if _gap_t <= 0.0 and is_inside_tree():
		_gap_t = 0.05
		var d: float = Fx.ground_below(host.get_parent(), global_position, 320.0)
		_gap = d if d != FxLayer.NO_GROUND else 9999.0
	if _gap > 320.0:
		return
	var low: float = maxf(_gap, 42.0)
	goal[8] = maxf(goal[8], clampf((78.0 - low) / FOLD, 0.0, 1.0))
	var tight: bool = _act == "ram" or _act == "coil"
	for k in [0, 3]:
		var at: Vector2 = NEAR_AT if k == 0 else FAR_AT
		var big: float = NEAR_BIG if k == 0 else FAR_BIG
		for i in 14:
			var over: float = _foot(at, goal[k], goal[k + 1], goal[k + 2], big, goal[6]) - low
			if over <= 0.5:
				break
			if tight:
				goal[k] = maxf(goal[k] - 5.0, -104.0)
				goal[k + 1] = move_toward(goal[k + 1], 94.0 + goal[6], 5.0)
				goal[k + 2] = minf(goal[k + 2] + 3.0, 24.0)
			elif goal[k + 2] > -4.0:
				goal[k + 2] = maxf(-4.0, goal[k + 2] - over / big)
			else:
				goal[k] = minf(goal[k] + 7.0, 150.0)
				goal[k + 1] *= 0.8

# 망치 앞면의 낮은 모서리가 내려온 높이(몸 가운데에서 아래로)
func _foot(at: Vector2, up: float, fore: float, out: float, big: float, lean: float) -> float:
	var hit: Vector2 = at + Vector2(0.0, UPPER * big).rotated(deg_to_rad(up)) + Vector2(0.0, (TUBE + GRIP + out + FACE) * big).rotated(deg_to_rad(fore))
	return hit.rotated(-deg_to_rad(lean)).y + absf(sin(deg_to_rad(fore - lean))) * SOLE * big

# 바닥에 내려앉은 동안, 그려진 조각 가운데 가장 낮은 점이 바닥 밑이면 모자란 만큼 몸을 들어 올린다. 자세는 용수철처럼 늦게 따라가고 몸은 떨리므로
# 목표 자세를 바닥에 맞추는 것(_reach)만으로는 몇 픽셀씩 파묻힌다. 떠 있거나 떨어지는 동안에는 하지 않는다. 데크를 지나갈 때마다 몸이 튀어 오른다.
func _seat() -> void:
	var up: float = 0.0
	if _gap < 320.0 and vel().y < 160.0 and _act in ["plant", "limp", "down", "clutch", "guard"]:
		var body: Transform2D = _yaw.transform * _hull.transform
		var low: float = -INF
		for n in [_near[3], _far[3]]:
			for x in [-SOLE, SOLE]:
				low = maxf(low, (body * (n as Node2D).transform * Vector2(float(x), FACE)).y)
		for x in [-30.0, 30.0]:
			low = maxf(low, (body * _skirt.transform * Vector2(float(x), 50.0)).y)
		up = clampf(low - _gap, 0.0, 84.0)
	_lift = move_toward(_lift, up, _step * 520.0)
	_yaw.position.y -= _lift

func _settle(goal: PackedFloat32Array, pace: float, dt: float) -> void:
	if dt <= 0.0:
		for i in goal.size():
			_now[i] = goal[i]
			_rush[i] = 0.0
		return
	var n: int = maxi(1, int(ceilf(dt * 120.0)))
	var h: float = minf(dt, 0.1) / float(n)
	for _k in n:
		for i in goal.size():
			_rush[i] += (pace * pace * (goal[i] - _now[i]) - 1.5 * pace * _rush[i]) * h
			_now[i] += _rush[i] * h

# 눈, 속불, 신호등
func _feel(dt: float, tier: int) -> void:
	var eye: float = 1.0
	var fire: float = 0.36 + 0.10 * float(tier)
	match _act:
		"sleep":
			eye = 0.0
			fire = 0.12
		"limp":
			eye = 0.28 + 0.16 * sin(clock * 7.0)
			fire = 1.0
		"fall":
			eye = 0.10
			fire = 0.30
		"down":
			eye = 0.28 + 0.16 * sin(clock * 7.0)
			fire = 1.0
		"roar":
			eye = 1.7
			fire = 1.1
		"vent":
			eye = 0.7
			fire = 1.2
		"guard":
			eye = 0.7
		"raise", "coil":
			eye = 1.45
			fire += 0.25
		"clutch":
			# 터지기 전. 숨이 가빠지듯 속불이 커졌다 작아지고 점점 빨라진다. 초당 두 번 남짓을 넘기지 않는다
			_beat += dt * lerpf(0.9, 2.3, clampf(f("self_destruct_t") / 4.2, 0.0, 1.0))
			var pulse: float = 0.5 + 0.5 * sin(_beat * TAU)
			eye = 0.7 + 0.5 * pulse
			fire = 0.5 + 0.8 * pulse
	_eye = ease_to(_eye, eye, 9.0, dt) if dt > 0.0 else eye
	_fire = ease_to(_fire, fire, 5.0, dt) if dt > 0.0 else fire
	_tuck = ease_to(_tuck, 1.0 if _act in ["ram", "guard", "clutch"] else (0.5 if _act == "coil" else 0.0), 14.0, dt)
	_jet = ease_to(_jet, 1.0 if _act in ["ram", "dive"] else (0.30 if _act == "coil" else 0.0), 14.0, dt)
	var shown: bool = b("intro_hold") and int(f("waking")) == 3      # 등장 장면에서 VEIL 이 어깨의 등을 설명하는 동안
	_thrust = ease_to(_thrust, 0.0 if _act in ["fall", "down"] else 1.0, 16.0, dt) if dt > 0.0 else 1.0
	# 어깨의 붉은 등. VEIL 이 "빨간불이 켜지면 곧 공격합니다"라고 했으므로 돌진과 급습과 폭탄의 앞에 모두 켜진다
	_pod = ease_to(_pod, 1.0 if _act in ["coil", "raise"] or f("bomb_telegraph_t") > 0.0 or shown else 0.0, 16.0, dt)
	_bay = ease_to(_bay, 1.0 if f("bomb_telegraph_t") > 0.0 else 0.0, 16.0, dt)
	var ruled: bool = f("order_t", -1.0) >= ORDER_T
	if ruled and _rule <= 0.02 and dt > 0.0 and GameState.screen_fx_enabled:
		_torn = TEAR_T
	_rule = move_toward(_rule, 1.0 if ruled else 0.0, dt * (16.0 if ruled else 3.0))
	_tear(dt)
	_jolt = maxf(0.0, _jolt - dt * 4.0)
	mat.set_shader_parameter("struck", hurt * hurt * 0.8)
	if dt > 0.0:
		_smoke(dt)

# 몸을 한 장으로 모아 가로 띠로 어긋나게 그린다. 어긋나 있는 동안에만 모은다. 화면을 한 번 더 베끼는 일이라 늘 켜 둘 것이 아니다.
func _tear(dt: float) -> void:
	if _torn <= 0.0:
		return
	var was: float = _torn
	_torn = maxf(0.0, _torn - dt)
	var rid: RID = _yaw.get_canvas_item()
	if _torn <= 0.0 or _gone:
		_torn = 0.0
		RenderingServer.canvas_item_set_canvas_group_mode(rid, RenderingServer.CANVAS_GROUP_MODE_DISABLED)
		RenderingServer.canvas_item_clear(rid)               # 묶어 그리는 동안 엔진이 _yaw 에 넣어 둔 네모가 남아 흰 판으로 보인다
		_yaw.material = null
		return
	if _rip == null:
		_rip = ShaderMaterial.new()
		_rip.shader = TEAR
	if is_equal_approx(was, TEAR_T):
		_yaw.material = _rip
		for n in _lines:
			n.visible = false
		RenderingServer.canvas_item_set_canvas_group_mode(rid, RenderingServer.CANVAS_GROUP_MODE_TRANSPARENT, 60.0, true, 60.0)
	var u: float = 1.0 - _torn / TEAR_T
	_rip.set_shader_parameter("amount", smoothstep(0.0, 0.12, u) * (1.0 - 0.75 * smoothstep(0.45, 1.0, u)))
	_rip.set_shader_parameter("form", floorf(u * 3.0) + 1.0 + floorf(clock * 7.0))

# 배기관에서 나오는 연기. 돌진할 때와 열을 뱉을 때 잦아진다
func _smoke(dt: float) -> void:
	_puff -= dt
	if _puff > 0.0 or not is_inside_tree() or _fire < 0.2:
		return
	_puff = 0.16 if _act in ["ram", "vent", "roar"] else (0.30 if _act in ["limp", "down"] else 0.70)
	var at: Vector2 = _hull.global_transform * Vector2(74.0 * _reach_of(_local().y), -112.0)
	Fx.smoke_pop(host.get_parent(), at, 0.42 if _puff > 0.5 else 0.6, Color(0.16, 0.155, 0.16, 0.75))

# 몸이 서 있는 깊이. 이 몸은 두께가 90 이 넘어서 요원의 줄에 두면 요원이 몸속을 지나다니는 것으로 보인다. 그래서 돌진할 때만 줄로 나온다.
# 발판이 이 몸을 가려 주는 방(BossSentinel 이 z_index 를 내린 방)에서만 물러난다.
func _depth(dt: float) -> void:
	if host.z_index > -2:
		return
	var to: float = 0.0 if _act == "ram" else (LANDED if _act in ["dive", "plant", "down"] else BEHIND)
	_set_aside(move_toward(aside, to, dt * 420.0) if dt > 0.0 else to)

func _put(v: Vector2) -> void:
	var shake: float = 1.1 if _act in ["limp", "down", "clutch", "vent"] else (0.5 if _act == "coil" else 0.0)
	var bob: float = sin(clock * 1.5) * 2.4 if _act in ["hover", "sleep", "vent"] else 0.0
	_yaw.position = Vector2(sin(clock * 47.0), sin(clock * 41.0 + 1.0)) * shake * 0.6 + Vector2(0.0, bob + hurt * 1.6 + _jolt * _jolt * 5.0)
	_yaw.scale = Vector2(-1.0 if _flip else 1.0, 1.0)
	var a3: Vector3 = _local()
	var head: float = _reach_of(a3.x)
	var chest: float = _reach_of(a3.y)
	_hull.rotation = -deg_to_rad(_now[6]) * chest
	_watch(v)
	_skull.position = Vector2(NECK_AT.x * chest, NECK_AT.y) + Vector2(26.0 * _tuck * chest, _now[7] * 0.10 - 6.0 * _tuck)
	_skull.rotation = -deg_to_rad(_now[7] + _look) * head
	_skull.scale = Vector2(-1.0 if a3.x > 90.0 else 1.0, 1.0)
	_skirt.position = WAIST_AT - Vector2(0.0, FOLD * clampf(_now[8], 0.0, 1.0))
	_skirt.rotation = deg_to_rad(_now[6] * 0.55) * chest
	# 어깨는 몸통을 따라 돈다. 옆모습에서는 NEAR_AT 와 FAR_AT 이고 정면에서는 몸의 양옆이다
	var r: float = deg_to_rad(a3.y)
	var near_at := Vector2(cos(r) * ARM_AT.x + sin(r) * ARM_AT.z, ARM_AT.y)
	var far_at := Vector2(cos(r) * ARM_AT.x - sin(r) * ARM_AT.z, ARM_AT.y)
	_arm(_near, near_at, _now[0], _now[1], _now[2], EYE_D / (EYE_D + sin(r) * ARM_AT.x - cos(r) * ARM_AT.z), a3.z)
	_arm(_far, far_at, _now[3], _now[4], _now[5], EYE_D / (EYE_D + sin(r) * ARM_AT.x + cos(r) * ARM_AT.z), a3.z)
	var shade: Color = Color.WHITE.lerp(FAR_DIM, 0.5 - 0.5 * chest)
	for i in 5:
		_near[i].modulate = shade
		_far[i].modulate = Color.WHITE.lerp(FAR_DIM, 0.5 + 0.5 * chest)
	_stack(a3.y > 63.0)
	_seat()
	_depth(_step)
	_yaw.position = _yaw.position * _small + _off
	_yaw.scale *= _small
	# 주인이 투명하게 지울 때 겹친 조각이 비쳐 보이지 않게, 투명 대신 어둠으로 바꾼다
	var a: float = modulate.a
	var dim: float = lerpf(0.22, 1.0, a)
	_yaw.modulate = Color(dim, dim, dim, 1.0 / maxf(a, 0.05)) if a < 0.999 else Color.WHITE
	_burn(_torso, _fire_col, _fire)
	_burn(_skirt, _fire_col, (0.55 + 0.5 * _fire) * _thrust if _fire > 0.05 else 0.0)
	_burn(_near[4], _fire_col, _fire if _lost[0] else 0.0)
	_burn(_far[4], _fire_col, _fire if _lost[1] else 0.0)
	_burn(_skull, _eye_col.lerp(RULED * 1.25, _rule), _eye)
	_back.queue_redraw()
	_front.queue_redraw()

# 옆모습에서 먼 팔은 몸통 뒤에 있다. 정면에 가까워지면 두 팔이 모두 앞으로 나온다
func _stack(front: bool) -> void:
	var out: bool = _far[0].get_index() > _torso.get_index()
	if out == front:
		return
	for i in 5:
		_hull.move_child(_far[i], _skull.get_index() - 1 if front else 1 + i)

func _burn(n: Node2D, col: Color, k: float) -> void:
	var m: CanvasItem = n.get_child(2) as CanvasItem
	m.visible = k > 0.01
	m.modulate = Color(col.r * k, col.g * k, col.b * k, k)

func _watch(_v: Vector2) -> void:
	var to: float = 0.0
	if is_inside_tree() and _act in ["hover", "coil", "raise", "vent", "guard"]:
		var hero: Node2D = get_tree().get_first_node_in_group("player") as Node2D
		if hero != null:
			var d: Vector2 = hero.global_position + Vector2(0.0, -28.0) - global_position
			to = clampf(rad_to_deg(atan2(d.y, maxf(absf(d.x), 60.0))) * 0.55 - _now[6], -16.0, 26.0)
	_look = ease_to(_look, to, 6.3, _step)

# deg 는 팔이 보는 각도다. 팔은 몸의 앞뒤로 휘두르므로 정면에 가까우면 그만큼 짧아 보인다
func _arm(a: Array[Node2D], at: Vector2, up: float, fore: float, out: float, big: float, deg: float) -> void:
	var c: float = _reach_of(deg)
	var u: Vector2 = Vector2(0.0, 1.0).rotated(deg_to_rad(up)) * Vector2(c, 1.0)
	var along: Vector2 = Vector2(0.0, 1.0).rotated(deg_to_rad(fore)) * Vector2(c, 1.0)
	var el: Vector2 = at + u * UPPER * big
	var hit: Vector2 = el + along * (TUBE + GRIP + clampf(out, -6.0, 50.0)) * big
	var way: float = -1.0 if deg > 90.0 else 1.0
	a[0].transform = _bone(u, STOUT[0], way, big, at)
	a[1].transform = _bone(along, STOUT[1], way, big, hit - along * SHAFT * big)
	a[2].transform = _bone(along, STOUT[2], way, big, el)
	a[3].transform = _bone(along, STOUT[3], way, big, hit)
	a[4].transform = Transform2D(-0.10 * clampf(sin(deg_to_rad(up)), -1.0, 1.0) * c, Vector2(big * way, big), 0.0, at)

# 한 조각의 자리. dir 은 화면에 보이는 방향이고 그 길이가 1 보다 짧은 만큼 보는 쪽으로 뻗어 있다
static func _bone(dir: Vector2, stout: float, way: float, big: float, at: Vector2) -> Transform2D:
	var seen: float = minf(dir.length(), 1.0)
	return Transform2D(dir.angle() - PI * 0.5, Vector2(big * way, big * (seen + sqrt(1.0 - seen * seen) * stout)), 0.0, at)

# 두 눈의 가운데(방 좌표). 탐조등이 여기서 나간다(SentinelEye)
func eye_at() -> Vector2:
	return _skull.global_transform * Vector2(-34.0 * absf(_reach_of(_local().x)), -1.0)

# 등에서 케이블이 꽂힌 자리(주인의 자리에서 잰 값). 옛 VEIL 의 빛이 여기로 들어온다(SentinelLeash)
func back_at() -> Vector2:
	return transform * (_yaw.transform * (_hull.transform * Vector2(BACK.x * _reach_of(_local().y), BACK.y)))

# 두 망치의 맞는 상자. 주인의 자리에서 잰 [가운데, 도는 각도, 크기] 이다. 그려진 조각의 자리를 그대로 옮기므로 그림과 판정이 어긋나지 않는다
func arms() -> Array[Array]:
	var out: Array[Array] = []
	if _gone or _near.is_empty():
		return out
	var body: Transform2D = transform * _yaw.transform * _hull.transform
	for n in [_near[3], _far[3]]:
		var at: Transform2D = body * (n as Node2D).transform
		var along: Vector2 = at.basis_xform(Vector2.DOWN)
		out.append([at * HIT_HEAD.get_center(), along.angle() - PI * 0.5, HIT_HEAD.size * Vector2(at.basis_xform(Vector2.RIGHT).length(), along.length())])
	return out

# ── 불과 빛 ───────────────────────────────────────────────

func _paint_back(ci: Node2D) -> void:
	var c: Color = _fire_col
	if _fire > 0.02:
		Fx.shape(ci, FxRecipes.K_GLOW, Vector2(4.0, 6.0), Vector2(150.0, 118.0), Color(c.r, c.g, c.b, 0.10 + 0.20 * _fire))
	var lift: float = (0.0 if _fire < 0.05 else _thrust) * (1.0 - 0.75 * clampf(_now[8], 0.0, 1.0))
	if lift > 0.02:
		var tall: float = (46.0 + 10.0 * _fire + 5.0 * sin(clock * 23.0)) * lift
		ci.draw_set_transform(_skirt.position + Vector2(0.0, 40.0), PI + _skirt.rotation, Vector2.ONE)
		Fx.shape(ci, FxRecipes.K_FLAME, Vector2(0.0, -tall * 0.5), Vector2(24.0, tall * 0.5), Color(1.0, 0.50, 0.16, 0.85), fposmod(clock * 0.9, 1.0), 11)
		Fx.shape(ci, FxRecipes.K_GLOW, Vector2(0.0, -10.0), Vector2(58.0, 40.0), Color(c.r, c.g, c.b, 0.42 * lift))
	if _jet > 0.03:
		for e in [[Vector2(76.0, -34.0), 0.0, 96.0, 17.0], [Vector2(74.0, -12.0), 0.35, 74.0, 12.0]]:
			var at: Vector2 = (e[0] as Vector2) * Vector2(_reach_of(_local().y), 1.0)
			var tall: float = float(e[2]) * _jet * maxf(_reach_of(_local().y), 0.3) * (1.0 + 0.10 * sin(clock * 38.0 + float(e[1]) * 9.0))
			ci.draw_set_transform(at, PI * 0.5 + float(e[1]) * 0.3, Vector2.ONE)
			Fx.shape(ci, FxRecipes.K_FLAME, Vector2(0.0, -tall * 0.5), Vector2(float(e[3]), tall * 0.5), Color(1.0, 0.56, 0.20, minf(1.0, _jet * 1.4)), fposmod(clock * 1.3 + float(e[1]), 1.0), 23)
			Fx.shape(ci, FxRecipes.K_GLOW, Vector2.ZERO, Vector2(52.0, 40.0), Color(1.0, 0.48, 0.16, 0.5 * _jet))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _paint_front(ci: Node2D) -> void:
	if _eye > 0.02:
		ci.draw_set_transform(_skull.position, _skull.rotation, Vector2.ONE)
		var c: Color = _eye_col.lerp(RULED, _rule)
		var eye := Vector2(-34.0 * _reach_of(_local().x), -1.0)
		Fx.shape(ci, FxRecipes.K_GLOW, eye, Vector2(46.0, 24.0), Color(c.r, c.g, c.b, 0.42 * minf(_eye, 1.6)))
		Fx.shape(ci, FxRecipes.K_STREAK, eye, Vector2(38.0 + 26.0 * maxf(_eye - 1.0, 0.0), 2.4), Color(1.0, lerpf(c.g, 1.0, 0.35), lerpf(c.b, 1.0, 0.25), 0.40 * minf(_eye, 1.6)))
	if _rule > 0.03:
		ci.draw_set_transform(Vector2(BACK.x * _reach_of(_local().y), BACK.y), 0.0, Vector2.ONE)
		Fx.shape(ci, FxRecipes.K_GLOW, Vector2.ZERO, Vector2(62.0, 54.0) * (0.8 + 0.5 * _torn / TEAR_T), Color(RULED.r, RULED.g, RULED.b, 0.62 * _rule))
	if _pod > 0.03:
		var lamp: Color = ALARM.lerp(RULED, _rule)
		for n in [_near[4], _far[4]]:
			ci.draw_set_transform((n as Node2D).position + Vector2(-31.0 * _reach_of(_local().z), -10.0), 0.0, Vector2.ONE)
			Fx.shape(ci, FxRecipes.K_GLOW, Vector2.ZERO, Vector2(40.0, 40.0) * _pod, Color(lamp.r, lamp.g, lamp.b, 0.85 * _pod))
			Fx.shape(ci, FxRecipes.K_CORE, Vector2.ZERO, Vector2(7.0, 9.0) * _pod, Color(lerpf(1.0, 0.74, _rule), lerpf(0.34, 0.46, _rule), lerpf(0.24, 1.0, _rule), 0.95 * _pod))
	if _bay > 0.03:
		ci.draw_set_transform(_skirt.position + Vector2(0.0, 38.0), 0.0, Vector2.ONE)
		Fx.shape(ci, FxRecipes.K_GLOW, Vector2.ZERO, Vector2(52.0, 30.0) * _bay, Color(ALARM.r, ALARM.g, ALARM.b, 0.75 * _bay))
		Fx.shape(ci, FxRecipes.K_CORE, Vector2.ZERO, Vector2(16.0, 6.0) * _bay, Color(1.0, 0.72, 0.50, 0.95 * _bay))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# ── 끝 ────────────────────────────────────────────────────

# 터졌다. 망치와 통과 머리가 떨어져 바닥에 구르고, 남은 몸통은 주인이 0.4초 동안 지운다
func _burst(_dt: float) -> void:
	if _gone:
		return
	_gone = true
	_tear(0.0)
	for n in _lines:
		n.visible = false
	_yaw.modulate = Color.WHITE
	_eye = 0.0
	_burn(_skull, _eye_col, 0.0)
	if not is_inside_tree():
		return
	for e in [["hulk_hammer", _near[3], Vector2(-210.0, -420.0), -5.0], ["hulk_barrel", _near[2], Vector2(-120.0, -520.0), 4.0], ["hulk_hammer", _far[3], Vector2(230.0, -380.0), 5.6],
			["hulk_barrel", _far[2], Vector2(150.0, -470.0), -4.4], ["hulk_head1", _skull, Vector2(-60.0, -640.0), 3.2]]:
		_drop(str(e[0]), e[1] as Node2D, e[2] as Vector2, float(e[3]))
		(e[1] as Node2D).visible = false
	for n in [_near[0], _near[1], _far[0], _far[1]]:
		(n as Node2D).visible = false
	_front.queue_redraw()

# 떨어져 나간 무쇠 조각. 모서리가 바닥에 닿으면 튀고, 두 번 튄 다음 가까운 쪽으로 넘어가 눕는다
class Chunk:
	extends Node2D

	const TIP: float = 520.0                      # 넘어갈 때 빨라지는 정도(도/초²)
	const SINK: float = 6.0                       # 구운 네모의 둘레에 남은 빈 자리. 이만큼 내려야 조각이 바닥에 붙어 보인다

	var v := Vector2.ZERO
	var spin: float = 0.0
	var keep := Vector2.ONE
	var _t: float = 0.0
	var _low: float = NAN
	var _hits: int = 0
	var _box := Rect2(-20.0, -20.0, 40.0, 40.0)   # 조각의 크기

	func _ready() -> void:
		z_index = 1
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		for c in get_children():
			var m := c as MeshInstance2D
			if m != null and m.mesh != null:
				var a: AABB = m.mesh.get_aabb()
				_box = m.transform * Rect2(a.position.x, a.position.y, a.size.x, a.size.y)
				break

	# 돌아간 조각의 가장 낮은 모서리까지
	func _foot() -> float:
		var y: float = -INF
		for q: Vector2 in [_box.position, _box.end, Vector2(_box.position.x, _box.end.y), Vector2(_box.end.x, _box.position.y)]:
			y = maxf(y, (global_transform.basis_xform(q)).y)
		return y

	func _process(delta: float) -> void:
		_t += delta
		if is_nan(_low):
			var d: float = Fx.ground_below(get_parent(), global_position, 1400.0)
			_low = global_position.y + d + SINK if d != FxLayer.NO_GROUND else INF
		if _hits < 2:
			v.y = minf(v.y + 1400.0 * delta, 1200.0)
			position += v * delta
			rotation += spin * delta
			if v.y > 0.0 and global_position.y + _foot() >= _low:
				global_position.y = _low - _foot()
				_hits += 1
				Fx.land_dust(get_parent(), Vector2(global_position.x, _low), 1.0 if _hits == 1 else 0.5)
				v = Vector2(v.x * 0.45, -v.y * 0.24)
				spin *= 0.35
		elif _low < INF:
			var flat: float = roundf(rotation / (PI * 0.5)) * PI * 0.5
			if not is_equal_approx(rotation, flat):
				spin = absf(spin) + deg_to_rad(TIP) * delta
				rotation = move_toward(rotation, flat, spin * delta)
				global_position.y = _low - _foot()
		if _t > 3.2:
			modulate.a = clampf(1.0 - (_t - 3.2) / 0.8, 0.0, 1.0)
			if _t > 4.0:
				queue_free()
