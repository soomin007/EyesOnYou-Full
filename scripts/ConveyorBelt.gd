class_name ConveyorBelt
extends Node2D

# 물류 창고 시그니처 해저드 · 컨베이어 바닥(map_identity_rework §8, 2026-08-17).
# 지면 구간이 한 방향으로 흐른다: 결을 타면 빨라지고, 거스르면 느려진다(돌풍의 실내 변주 ·
# 공중이 아니라 지면에서만 민다). 피해는 없고 이동 자체가 룰 · 거스르는 벨트 위에서
# 자폭병/방패병과 싸우는 게 이 맵의 손맛.
# 그림은 DeviceArt. 옆면의 화살표가 흐르는 방향과 빠르기를 그대로 보여 준다(이어서 움직이고 깜빡이지 않는다).
#
# 사용: MapData "conveyors" = [{x1, x2, dir(1/-1), speed?}]. Player.floor_push_x에 세팅.

var x1: float = 400.0
var x2: float = 1200.0
var dir: int = 1
var speed: float = 120.0
var ground_y: float = 600.0

var _t: float = 0.0
var _pushing: bool = false
var _arrows: Node2D = null
var _step: float = 56.0      # 화살표 간격. 벨트 길이가 나누어떨어지게 맞춘다

func setup(cfg: Dictionary, g_y: float) -> void:
	x1 = float(cfg.get("x1", x1))
	x2 = float(cfg.get("x2", x2))
	dir = int(cfg.get("dir", 1))
	speed = float(cfg.get("speed", 120.0))
	ground_y = g_y
	z_index = -1
	add_to_group("conveyor_belt")
	_step = (x2 - x1) / maxf(1.0, roundf((x2 - x1) / 56.0))
	DeviceArt.belt(self, x1, x2, ground_y)
	_arrows = DeviceArt.belt_arrows(self, x1, x2, ground_y, dir, _step)
	DeviceArt.belt_caps(self, x1, x2, ground_y, dir)

func _physics_process(delta: float) -> void:
	if not is_inside_tree():
		return
	_t += delta
	var p: Node = get_tree().get_first_node_in_group("player")
	if p is Node2D:
		var pos: Vector2 = (p as Node2D).global_position
		var inside: bool = pos.x >= x1 and pos.x <= x2 and absf(pos.y - ground_y) < 12.0
		if inside:
			p.set("floor_push_x", speed * float(dir))
			_pushing = true
		elif _pushing:
			# 내가 밀던 경우에만 해제 · 다른 벨트가 세팅한 값을 덮지 않는다.
			p.set("floor_push_x", 0.0)
			_pushing = false
	# 화살표를 한 칸 안에서만 민다. 양 끝은 덮개에 가려 이음매가 보이지 않는다.
	_arrows.position.x = fmod(_t * speed, _step) * float(dir)

func _exit_tree() -> void:
	if not _pushing:
		return
	var tree := get_tree()
	if tree == null:
		return
	var p: Node = tree.get_first_node_in_group("player")
	if p != null:
		p.set("floor_push_x", 0.0)
