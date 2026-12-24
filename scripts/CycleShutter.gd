class_name CycleShutter
extends AnimatableBody2D

# 차단 셔터(map_identity_rework §8, 2026-08-17). 지하 주차장에 있다. 그 방이 어두운 방이 된 뒤로는 올려 둔 채 움직이지 않는다(MapsGarage).
# 통로를 막는 셔터가 주기로 여닫힌다: 열림 → 경고(램프 호박) → 하강 → 닫힘 → 상승.
# 회피가 아니라 "타이밍 대기"의 룰 · 피해 없음. 안전 센서: 하강 중 문 아래 사람이 있으면
# 내려오다 멈춘다(실제 셔터 문법 · 끼임/밀림 물리 예외 원천 차단).
# 광과민: 램프는 색 전환 유지(점멸 없음) · 문은 연속 이동.
#
# 사용: MapData "shutters" = [{x, open?, closed?, phase?}]. Stage가 ground_y에 배치.

const DOOR_W: float = 26.0
const DOOR_H: float = 290.0
const PLAYER_H: float = 56.0   # 요원의 키(Stage._build_player)
const MOVE_SPEED: float = 330.0
const WARN_DUR: float = 1.0    # 열림 상태 마지막 1s = 경고(램프 호박)

enum S { OPEN, CLOSING, CLOSED, OPENING }

var open_dur: float = 3.4
var closed_dur: float = 2.6
var ground_y: float = 600.0

var _state: int = S.OPEN
var _t: float = 0.0
var _k: float = 0.0          # 0 = 완전 개방(문이 위) / 1 = 완전 폐쇄(문이 바닥)
var _top_y: float = 0.0      # 개방 시 문 중심 y
var _lamps: Array[Node2D] = []
var _lamp_col: Color = Color.BLACK

func setup(cfg: Dictionary, g_y: float) -> void:
	# sync_to_physics를 position 대입보다 먼저 꺼야 한다 · 기본값(true) 상태로 한 물리 틱을
	# 지나면 물리 서버가 트랜스폼을 (0,0)으로 역동기화해 x가 증발한다(MovingPlatform 주석과
	# 동일 함정 · 2026-08-17 하니스에서 재확인).
	sync_to_physics = false
	collision_layer = 1
	collision_mask = 0
	ground_y = g_y
	open_dur = float(cfg.get("open", 3.4))
	closed_dur = float(cfg.get("closed", 2.6))
	position = Vector2(float(cfg.get("x", 0.0)), 0.0)
	_t = fmod(float(cfg.get("phase", 0.0)) * (open_dur + closed_dur), open_dur)
	_top_y = ground_y - 280.0 - DOOR_H * 0.5   # 개방 시 문 하단 = 지면-280(점프 정점 위)
	add_to_group("cycle_shutter")
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(DOOR_W, DOOR_H)
	col.shape = shape
	add_child(col)
	_build_art()
	_apply()

# 문짝은 이 노드를 따라 움직이고, 상인방과 문턱과 상태등은 제자리에 있으므로 부모(Stage)에 붙인다.
func _build_art() -> void:
	DeviceArt.shutter_leaf(self, DOOR_W, DOOR_H, ground_y - 258.0)
	var fixed: Node = get_parent()
	var lintel: Vector2 = Vector2(position.x, ground_y - 280.0 + 24.0)
	var still: Array[Node2D] = [
		DeviceArt.shutter_case(fixed, lintel, lintel.y + 260.0, 2),
		DeviceArt.shutter_sill(fixed, Vector2(position.x, ground_y), -1),
	]
	for side in [-1.0, 1.0]:
		_lamps.append(DeviceArt.lamp(fixed, lintel + Vector2(34.0 * float(side), -24.0), 14.0, 8.0, DeviceArt.GO, 3))
	still.append_array(_lamps)
	for n in still:
		tree_exiting.connect(n.queue_free)

func _apply() -> void:
	# 문 중심 y · _k 보간(하단이 top-280 → 지면).
	position.y = lerpf(_top_y, ground_y - DOOR_H * 0.5, _k)

func _player_under_door() -> bool:
	var p: Node = get_tree().get_first_node_in_group("player")
	if not (p is Node2D):
		return false
	var pos: Vector2 = (p as Node2D).global_position
	# 문짝이 이미 머리보다 낮으면 옆에 붙어 선 것이다. 그때도 멈추면 반쯤 닫힌 문이 요원이 물러설 때까지 움직이지 않는다.
	return absf(pos.x - position.x) < DOOR_W * 0.5 + 22.0 and pos.y > _top_y and pos.y - PLAYER_H >= position.y + DOOR_H * 0.5

# 문짝 바로 밑에 적이 서 있는가. 그대로 내려가면 적이 바닥 속으로 밀려 들어간다. 옆에 붙어 선 적은 문을 붙들지 않는다.
func _foe_under_door() -> bool:
	var box := RectangleShape2D.new()
	box.size = Vector2(DOOR_W - 2.0, 10.0)
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = box
	q.transform = Transform2D(0.0, Vector2(position.x, position.y + DOOR_H * 0.5 + 6.0))
	q.collision_mask = 4
	return not get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()

func _physics_process(delta: float) -> void:
	if not is_inside_tree():
		return
	_t += delta
	match _state:
		S.OPEN:
			if _t >= open_dur:
				_state = S.CLOSING
				_t = 0.0
				SfxPlayer.play_at("shutter", global_position)   # 몇 초마다 되풀이되고 등이 먼저 알리므로 소리 자막은 두지 않는다
		S.CLOSING:
			# 안전 센서 · 문 아래 사람이 있으면 하강 정지(대기).
			if not _player_under_door() and not _foe_under_door():
				_k = minf(1.0, _k + MOVE_SPEED * delta / (ground_y - 280.0 - _top_y + DOOR_H * 0.5))
				_apply()
			if _k >= 1.0:
				_state = S.CLOSED
				_t = 0.0
		S.CLOSED:
			if _t >= closed_dur:
				_state = S.OPENING
				_t = 0.0
				SfxPlayer.play_at("gate_unlock", global_position, -12.0, 1.0, "shutter")
		S.OPENING:
			_k = maxf(0.0, _k - MOVE_SPEED * delta / (ground_y - 280.0 - _top_y + DOOR_H * 0.5))
			_apply()
			if _k <= 0.0:
				_state = S.OPEN
				_t = 0.0
	_tick_lamps()

# 상태등. 초록 = 열림, 호박 = 곧 닫힘, 빨강 = 닫히는 중이거나 닫힘. 색만 바뀌고 깜빡이지 않는다.
func _tick_lamps() -> void:
	var c: Color = DeviceArt.GO
	if _state == S.OPEN and _t > open_dur - WARN_DUR:
		c = DeviceArt.AMBER
	elif _state != S.OPEN:
		c = DeviceArt.DANGER
	if c == _lamp_col:
		return
	_lamp_col = c
	for n in _lamps:
		DeviceArt.set_lamp(n, c)
