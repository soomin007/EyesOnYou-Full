class_name DrillGate
extends Node2D

# 하역장의 무거운 문. 훈련장에서는 처음부터 올라가 있고, 문틀 양옆의 붉은 스위치를 쏘면 그대로 떨어진다. 밑에 보스가 있으면 찍어 누르고,
# 없으면 바닥까지 닫혔다가 조금 뒤에 다시 올라간다. 원점은 문이 서는 자리의 바닥이다. 문틀은 구운 방 그림에 들어 있다.

enum S { UP, FALL, SHUT, PIN, RISE }

const H: float = StageMidGate.GATE_H
const HALF: float = 24.0                 # 문 두께의 반
const OPEN: float = DrillRig.FULL.y + 70.0       # 올라가 있을 때 아래 끝이 바닥에서 떠 있는 높이. 보스가 겨우 지나갈 만큼이다
const HEAVY: float = 15000.0
const SHUT_T: float = 1.6
const RISE_T: float = 0.34
const KEY: Vector2 = Vector2(62.0, 33.0) # 스위치의 자리. 문의 가운데에서 옆으로, 바닥에서 위로. 땅에 서서 쏜 총알이 맞는 높이다

var stage: DrillDock = null
var state: int = S.UP
var edge: float = OPEN                   # 문의 아래 끝이 바닥에서 떠 있는 높이
var _v: float = 0.0
var _t: float = 0.0
var _jolt: float = 0.0
var _art: Node2D = null
var _lamp: Node2D = null
var _body: StaticBody2D = null
var _keys: Array[DrillSwitch] = []

func _ready() -> void:
	z_index = 3
	var roof: float = global_position.y - H + 6.0
	_art = Node2D.new()
	add_child(_art)
	DeviceArt.gate_door(_art, H, roof)
	_lamp = DeviceArt.lamp(_art, Vector2(0.0, H - 137.5), 20.0, 6.0, DeviceArt.AMBER, 0, 26.0, roof)
	_body = StaticBody2D.new()
	_body.collision_layer = 1
	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(HALF * 2.0, H)
	col.shape = box
	_body.add_child(col)
	add_child(_body)
	for way: float in [-1.0, 1.0]:
		var key := DrillSwitch.new()
		add_child(key)
		var x: float = KEY.x * way
		key.setup(Vector2(x, -KEY.y), PackedVector2Array([Vector2(x, -KEY.y - 26.0), Vector2(x, 22.0 - H), Vector2(44.0 * way, 22.0 - H)]), drop)
		_keys.append(key)
	_block(false)
	_place(0.0)

func up() -> bool:
	return state == S.UP

# 스위치를 살리거나 재운다.
func wake(on: bool) -> void:
	for key in _keys:
		key.wake(on and up())
	DeviceArt.set_lamp(_lamp, DeviceArt.DANGER if on or not up() else DeviceArt.AMBER)

# 스위치가 맞았다. 문을 붙들고 있던 것이 풀린다.
func drop() -> void:
	if not up():
		return
	state = S.FALL
	_v = 0.0
	wake(false)
	SfxPlayer.play_at("gate_unlock", global_position, 2.0, 1.5, "drill_gate")

# 문이 다시 올라간다.
func lift() -> void:
	state = S.RISE
	_block(false)
	SfxPlayer.play_at("gate_unlock", global_position, -2.0, 0.9, "drill_gate")

# 닫힌 문을 보스가 들이받았다.
func bang(px: float) -> void:
	_jolt = px

func _physics_process(delta: float) -> void:
	match state:
		S.FALL:
			_v += HEAVY * delta
			edge = maxf(edge - _v * delta, 0.0)
			if stage.under(edge):
				state = S.PIN
				edge = stage.pinned()
				_land()
				stage.on_crush()
			elif edge <= 0.0:
				state = S.SHUT
				_t = SHUT_T
				_land()
				stage.on_shut()
		S.SHUT:
			_t -= delta
			if _t <= 0.0:
				lift()
		S.RISE:
			edge = move_toward(edge, OPEN, OPEN / RISE_T * delta)
			if edge >= OPEN:
				state = S.UP
	_place(delta)

func _place(delta: float) -> void:
	_jolt = move_toward(_jolt, 0.0, 40.0 * delta)
	_art.position = Vector2(sin(stage.clock() * 90.0) * _jolt, -edge - H)

func _land() -> void:
	_jolt = 5.0
	_block(true)
	var p := stage.host.player as Player
	var gap: float = p.global_position.x - global_position.x
	if absf(gap) < HALF + 15.0:              # 문 밑에 서 있던 요원은 가까운 쪽으로 비켜 선다
		p.global_position.x = global_position.x + (HALF + 16.0) * (1.0 if gap >= 0.0 else -1.0)

# 지나갈 수 없게 막는다. 올라가 있을 때도 문의 아래 끝보다 위는 막혀 있다.
func _block(on: bool) -> void:
	_body.position.y = -H * 0.5 - (0.0 if on else OPEN)
