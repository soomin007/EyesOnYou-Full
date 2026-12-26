class_name DrillRig
extends HulkRig

# 부서져 가는 SENTINEL 의 겉모습. 보스의 생김새는 이 파일만 안다. 새 몸을 씌울 때는 부모를 바꾸고 아래의 것을 그 몸에 맞춘다.
# 맞는 자리와 내려치는 자리의 너비는 DrillBoss.BODY 가 맡는다.
#   FULL          그려지는 몸의 너비와 높이. 하역장의 문틈이 여기서 나온다
#   BELLY         등불이 달린 자리. 몸의 가운데에서 아래로
#   slant_to      장치에 걸렸을 때 몸이 기울 각도
#   wear(n)       지금까지 n 번 부서졌다. 속불과 눈빛의 단계(BossSentinel.phase)를 돌려준다
#   torn_at(i)    i 번째로 부서지는 판이 붙어 있는 자리. 몸의 가운데에서 잰다
#   scrap(i)      떨어져 나간 판의 그림. 원점은 그 한가운데다
#   eye_at()      눈의 자리. 몸의 가운데에서 잰다
#   lens(phase)   눈빛의 색
#   stand_out(k)  불 꺼진 방에서 몸이 드러나는 정도(0~1)

const FULL: Vector2 = Vector2(190.0, 150.0)
const BELLY: float = 72.0
const TIER: Array[int] = [1, 1, 2, 2, 3]
# 판이 붙어 있던 자리와, 그 판을 그릴 조각과 크기. 옆판과 투구의 챙은 따로 구운 것이 없어서 어깨판을 줄여 쓴다
const PLATES: Array = [
	[Vector2(-36.0, -38.0), "hulk_shoulder_b", Vector2(0.95, 0.95)],
	[Vector2(38.0, 8.0), "hulk_shoulder_b", Vector2(0.62, 0.70)],
	[Vector2(-70.0, -18.0), "hulk_shoulder", Vector2(0.60, 0.42)],
	[Vector2(6.0, -38.0), "hulk_shoulder", Vector2(1.0, 1.0)],
]
const LURK: Array[float] = [-70.0, -44.0, 2.0, -84.0, -60.0, 2.0, 14.0, -2.0, 0.3]     # 들여다보는 자세(HulkRig.POSE 와 같은 차례)
const GRAB: Array[float] = [74.0, 88.0, 24.0, 96.0, 104.0, 24.0, 12.0, -2.0, 0.0]        # 터지려고 쫓아오는 자세. 두 팔을 앞으로 뻗는다
const TALL: float = 48.0                 # 어깨판의 그림에서 절반 높이

var slant_to: float = 0.0
var _broken: int = 0

func wear(n: int) -> int:
	_broken = clampi(n, 0, PLATES.size())
	if _torso != null:
		armor(_broken)
	return TIER[_broken]

func torn_at(i: int) -> Vector2:
	var at: Vector2 = PLATES[i][0]
	if i == 0 or i == 3:                  # 두 어깨는 몸을 돌리면 가까운 쪽과 먼 쪽이 바뀐다
		at = PLATES[0 if (_first == 1) == (i == 0) else 3][0]
	return Vector2(at.x * _reach_of(_ang.y), at.y)

func eye_at() -> Vector2:
	if _skull == null:
		return Vector2.ZERO
	return _yaw.transform * (_hull.transform * (_skull.transform * Vector2(-34.0 * absf(_reach_of(_ang.x)), -1.0)))

static func lens(phase: int) -> Color:
	return EYES[clampi(phase - 1, 0, 2)]

func stand_out(k: float) -> void:
	if mat != null:
		mat.set_shader_parameter("back_light", Vector3(0.62, 0.74, 0.95) * lerpf(0.5, 2.4, k))

# 바닥에 누웠을 때 가운데가 떠 있는 높이는 "low" 에 적어 준다.
static func scrap(i: int) -> Node2D:
	var plate: Array = PLATES[i]
	var out := Node2D.new()
	var m: MeshInstance2D = BakedDevice.show(_form(str(plate[1]), BakedDevice.Kind.BODY), PAGE)
	out.add_child(m)
	out.scale = plate[2]
	out.set_meta("low", TALL * out.scale.y * 0.62)
	return out

# ── 부모가 묻는 것 ────────────────────────────────────────

# 보스가 하고 있는 일을 자세로 옮긴다
func _stance() -> String:
	var me := host as DrillBoss
	match me.act:
		DrillBoss.Act.DROP:
			return "dive" if me.act_t > 0.05 else "plant"
		DrillBoss.Act.TRACK:
			return "raise"
		DrillBoss.Act.LOCK:
			if me.act_t > DrillBoss.DIVE_T:
				return "raise"
			return "plant" if global_position.distance_to(me.spot + Vector2(0.0, -DrillBoss.SINK)) < 110.0 else "dive"
		DrillBoss.Act.STUCK:
			return "plant"
		DrillBoss.Act.PEEK:
			return "vent" if me._sweep_state == 0 else "raise"
		DrillBoss.Act.HELD:
			return "limp"
		DrillBoss.Act.FLEE:
			return "guard"
		DrillBoss.Act.LAST:
			return "clutch"
	return "ram" if me.tight else "hover"

# 터지려고 쫓아올 때도 요원을 본다
func _facing() -> float:
	var me := host as DrillBoss
	if me.act != DrillBoss.Act.LAST:
		return super()
	var gap: float = me.stage.host.player.global_position.x - me.global_position.x
	return _side if absf(gap) < 40.0 else -signf(gap)

func _dress(_tier: int) -> void:
	armor(_broken)
	_eye_col = EYES[TIER[_broken] - 1]
	_fire_col = FIRES[TIER[_broken] - 1]

# 싸우는 동안 떨어지는 판은 DrillShard 가 그린다. 터질 때 흩어지는 팔과 머리만 부모에게 맡긴다
func _drop(id: String, from: Node2D, v: Vector2, turn: float) -> void:
	if b("dead"):
		super(id, from, v, turn)

# 대피소를 들여다볼 때는 두 팔을 뒤로 물리고 머리만 들이민다. 팔이 앞에 있으면 숨은 요원을 가린다.
# 기울기는 자세의 숙임에 더한다. 몸 전체를 돌리면 망치가 바닥 밑으로 들어간다(HulkRig._reach 가 숙임까지 보고 팔을 접는다).
func _sway(goal: PackedFloat32Array, ahead: float) -> void:
	var me := host as DrillBoss
	var own: Array[float] = []
	if me.act == DrillBoss.Act.PEEK and _act == "vent":
		own = LURK
	elif me.act == DrillBoss.Act.LAST and me.act_t > DrillBoss.HOLD_T:
		own = GRAB
	for i in own.size():
		goal[i] = own[i]
	super(goal, ahead)
	goal[6] -= rad_to_deg(slant_to) * _side
	_gap_t = 0.0                           # 바닥까지의 거리를 프레임마다 잰다. 내리꽂힐 때는 한 프레임에 수십 픽셀을 움직인다

# 부모는 목표 자세만 바닥에 맞춘다. 팔은 용수철처럼 늦게 따라가므로 몸이 기울거나 튕기는 동안 망치가 바닥 밑으로 들어간다.
# 그리기 바로 앞에서 한 번 더 재어, 모자란 만큼만 팔꿈치를 들고 망치를 바닥에 반듯이 세운다.
# 들여다볼 때는 재지 않는다. 앞에 있던 두 팔이 몸 밑을 지나 뒤로 가야 하는데, 막으면 앞에 걸려 숨은 요원을 가린다.
func _put(v: Vector2) -> void:
	if _gap < 320.0 and (host as DrillBoss).act != DrillBoss.Act.PEEK:
		_clear(0, NEAR_AT, NEAR_BIG)
		_clear(3, FAR_AT, FAR_BIG)
	super(v)

func _clear(k: int, at: Vector2, big: float) -> void:
	var low: float = maxf(_gap, DrillBoss.SINK)
	var from := Vector3(_now[k], _now[k + 1], _now[k + 2])
	if _foot(at, from.x, from.y, from.z, big, _now[6]) <= low:
		return
	var way: float = 1.0 if from.x + from.y >= 0.0 else -1.0      # 뒤로 물린 팔은 뒤로 든다
	var free := Vector3(125.0 * way + _now[6], _now[6], -4.0)
	var under: float = 0.0
	var over: float = 1.0
	for i in 9:
		var mid: float = (under + over) * 0.5
		var q: Vector3 = from.lerp(free, mid)
		if _foot(at, q.x, q.y, q.z, big, _now[6]) > low:
			under = mid
		else:
			over = mid
	var to: Vector3 = from.lerp(free, over)
	_now[k] = to.x
	_now[k + 1] = to.y
	_now[k + 2] = to.z
