class_name ConveyorBelt
extends Node2D

# 물류 창고 시그니처 해저드 · 컨베이어 바닥(map_identity_rework §8, 2026-08-17).
# 지면 구간이 한 방향으로 흐른다: 결을 타면 빨라지고, 거스르면 느려진다(돌풍의 실내 변주 ·
# 공중이 아니라 지면에서만 민다). 피해는 없고 이동 자체가 룰 · 거스르는 벨트 위에서
# 자폭병/방패병과 싸우는 게 이 맵의 손맛.
# 그림은 DeviceArt. 옆면의 화살표가 흐르는 방향과 빠르기를 그대로 보여 준다(이어서 움직이고 깜빡이지 않는다).
#
# 사용: MapData "conveyors" = [{x1, x2, dir(1/-1), speed?}]. Player.floor_push_x에 세팅.
# 바닥에 발을 붙인 적도 함께 싣는다(2026-12-26). 벨트의 끝에 매달린 추(CutWeight) 밑으로 적이 실려 오는 것이 물류 창고의 재미다.
# 요원에게서 먼 적은 싣지 않는다. 그러지 않으면 방에 들어선 때부터 실려 가서, 요원이 볼 때는 모두 벨트의 끝에 몰려 있다.

const GAIN: float = 45.0
const CARRY: float = 760.0        # 요원에게서 이만큼 안에 든 적부터 싣는다. 화면의 반 너비보다 조금 넓다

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
		_carry(pos.x, delta)
	# 화살표를 한 칸 안에서만 민다. 양 끝은 덮개에 가려 이음매가 보이지 않는다.
	_arrows.position.x = fmod(_t * speed, _step) * float(dir)

# x 에 선 것이 벨트에 실려 가는 빠르기. 벨트가 없으면 0 이다.
static func flow_at(tree: SceneTree, x: float) -> float:
	for n in tree.get_nodes_in_group("conveyor_belt"):
		var b := n as ConveyorBelt
		if x >= b.x1 and x <= b.x2:
			return b.speed * float(b.dir)
	return 0.0

# 적이 벨트에 밀리는 빠르기. 벨트(120~140)가 적의 걸음(84~115)보다 빨라서, 거슬러 오는 적은 제자리걸음만 하거나 뒤로 밀렸다(2026-12-31).
# 거슬러 걷는 적은 1초에 GAIN 만큼씩은 나아가게 한다. flow 는 그 자리의 벨트가 흐르는 빠르기다.
static func push_on(e: Enemy, flow: float) -> float:
	var against: float = -e.velocity.x * signf(flow)
	return signf(flow) * minf(absf(flow), maxf(against - GAIN, 0.0)) if against > 1.0 else flow

# 바닥에 선 적을 싣고 간다. 벽이나 다른 몸에 막히면 그 자리에서 미끄러진다.
func _carry(agent_x: float, delta: float) -> void:
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e == null or e.dead or e.behavior.flies or not e.is_on_floor():
			continue
		if e.global_position.x < x1 or e.global_position.x > x2 or absf(e.global_position.y - ground_y) > 12.0 or absf(e.global_position.x - agent_x) > CARRY:
			continue
		var push := Vector2(push_on(e, speed * float(dir)) * delta, 0.0)
		if not e.test_move(e.global_transform.translated(Vector2(0.0, -2.0)), push):
			e.global_position += push

func _exit_tree() -> void:
	if not _pushing:
		return
	var tree := get_tree()
	if tree == null:
		return
	var p: Node = tree.get_first_node_in_group("player")
	if p != null:
		p.set("floor_push_x", 0.0)
