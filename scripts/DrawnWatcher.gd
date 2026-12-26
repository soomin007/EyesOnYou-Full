class_name DrawnWatcher
extends Node2D

# 옛 VEIL 이 그려 넣은 병사. 잔류 탈출(escape_leave)의 길가에 서서 요원을 겨눈 채 배웅한다. MapData "fake_watchers".
# 몸도 그림자도 없다. 정찰병의 모양을 보라 한 색으로 옅게 물들인 것이라 뒤의 방이 비쳐 보이고, 이따금 그림이 옆으로 미끄러진다.
# 판정이 없어 쏘면 탄이 지나간다. 그때 그림이 찢겼다가 다시 붙고, 두 번 찢기면 흩어진다. 겨누기만 하고 쏘지 않는다.
#
# VEIL 이 진짜 적을 짚는 표시는 하늘색 윤곽과 네 모서리의 틀이다(VeilSight). 전에는 여기에도 보라색 꺾쇠를 둘렀는데 처음 보는 사람이
# 같은 표시로 읽었다(2026-12-26). 그래서 틀을 두르지 않고, 그림이 스스로 낸 윤곽만 둔다.

const LOOK: Shader = preload("res://assets/shaders/decoy_husk.gdshader")
const TINT: Color = Color(0.80, 0.52, 1.0)
const FILL: float = 0.24               # 물들이는 정도. 1 이면 뒤의 방이 비치지 않는다
const BOX: Rect2 = Rect2(-64.0, -92.0, 128.0, 104.0)
const SLIP_EVERY: float = 1.7          # 이만큼마다 한 번 그림이 미끄러진다
const SLIP_T: float = 0.11
const DRAW_T: float = 0.45             # 머리부터 발끝까지 그려지는 시간
const TEAR_T: float = 0.32             # 탄이 지나간 뒤 다시 붙기까지
const GONE_T: float = 0.45

var lifetime: float = 99999.0
var t: float = 0.0
var erasing: bool = false
var tear_hits: int = 0                 # 탄이 지나간 횟수
var alert: bool = true                 # 그림(GuardRig)이 읽는다. 총을 들고 겨눈 자세로 선다
var gaze: float = 0.0                  # 요원이 있는 높이 쪽으로 기운 각도. 이것도 그림이 읽는다
var _gone: float = 0.0
var _tear: float = 0.0
var _rig: ActorRig = null
var _copy: BackBufferCopy = null

func _ready() -> void:
	z_index = 1
	_copy = BackBufferCopy.new()       # 속을 비우려면 뒤의 방을 먼저 떠 두어야 한다
	_copy.copy_mode = BackBufferCopy.COPY_MODE_RECT
	add_child(_copy)
	_rig = CharacterArt.build_patrol(self) as ActorRig
	if _rig.baked != "":
		_rig.mat.shader = LOOK
		_rig.mat.set_shader_parameter("fill", FILL)
	else:                              # 구운 그림이 아직 오지 않았다(웹)
		_rig.mat.set_shader_parameter("edge_col", Color(TINT, 0.0))
		_rig.mat.set_shader_parameter("solid", Color(TINT, 0.7))
	_show()

func _process(delta: float) -> void:
	t += delta
	_tear = maxf(0.0, _tear - delta)
	if erasing:
		_gone += delta
		if _gone >= GONE_T:
			queue_free()
			return
	elif t >= lifetime:
		erase()
	var hero := get_tree().get_first_node_in_group("player") as Node2D
	if hero != null:
		var way: Vector2 = hero.global_position - global_position
		_rig.scale.x = -1.0 if way.x < 0.0 else 1.0
		gaze = clampf(atan2(way.y, maxf(absf(way.x), 60.0)), -0.8, 0.8)
	if not erasing and _tear <= 0.0:
		for b: Node in get_tree().get_nodes_in_group("player_bullet"):
			if b is Node2D and Rect2(-26.0, -60.0, 52.0, 66.0).has_point((b as Node2D).global_position - global_position):
				_tear = TEAR_T
				tear_hits += 1
				if tear_hits >= 2:
					erase()
				break
	_show()

func erase() -> void:
	erasing = true

func _show() -> void:
	var broken: float = 0.30 if t > 1.0 and fmod(t + position.x * 0.0013, SLIP_EVERY) < SLIP_T else 0.0      # 셋이 함께 미끄러지지 않는다
	broken = maxf(broken, maxf(0.75 * _tear / TEAR_T, _gone / GONE_T))
	var a: float = 0.92 * (1.0 - _gone / GONE_T)
	if _rig.veil_line(Color(TINT, a), clampf(t / DRAW_T, 0.0, 1.0), broken, 1.9):
		_copy.rect = (get_viewport().get_final_transform() * get_global_transform_with_canvas() * BOX).grow(24.0)      # GL Compatibility 는 rect 를 화면 좌표로 읽는다
	else:
		modulate.a = a * clampf(t / DRAW_T, 0.0, 1.0) * (1.0 - 0.6 * broken)
