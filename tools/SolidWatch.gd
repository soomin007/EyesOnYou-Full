extends RefCounted

# 움직이는 단단한 것이 벽이나 발판이나 문짝 속에 들어가 있는 틱을 센다(2026-12-26 신설).
# 그림이 3D 이므로 두께가 있는 것끼리 겹치면 종이판처럼 보인다. 시험판 둘은 FinalPlay 와 CutPlay 의 _pierced 가 재고,
# 본편의 방은 tools/SimTrace.gd 가 이것을 붙여 잰다.
#
# 실행: python tools/map_shots.py solid [--only route_a] [--frames 1800]

const SLACK: float = 6.0                 # 이만큼 겹친 것은 닿은 것으로 본다
const PAIR_X: float = 16.0               # 두 적이 이만큼 붙어 있으면 한 사람으로 보인다
const PAIR_T: int = 48                   # 0.8초. 달려들다 멈추거나 함정을 피해 모인 순간은 지나가는 것으로 본다
const EVERY: int = 4                     # 몇 틱에 한 번 보는가. 센 수에는 이만큼 곱한다
const PLATE: float = 8.0                 # 발판이 화면에 보이는 두께. 판정은 24 지만 그림은 앞 모서리만 이만큼 두껍다

var _n: Dictionary = {}                  # 무엇과 무엇 → [틱의 수, 처음 본 때, 그때의 자리]
var _box: RectangleShape2D = RectangleShape2D.new()
var _q: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
var _seen: Dictionary = {}               # 몸 → [지난번의 자리, 그때 겹친 것들]. 가만히 있는 몸은 다시 묻지 않는다

func look(stage: Node2D, f: int) -> void:
	if f % EVERY != 0:
		return
	var tree: SceneTree = stage.get_tree()
	var space: PhysicsDirectSpaceState2D = stage.get_world_2d().direct_space_state
	var foes: Array[Node2D] = []
	for g: String in ["enemy", "boss_hittable", "moving_platform", "cycle_shutter", "player"]:
		for n in tree.get_nodes_in_group(g):
			var b := n as CollisionObject2D
			if b == null or b.is_queued_for_deletion() or b.get("dead") == true or b in foes:
				continue
			if g == "enemy":
				foes.append(b)
			_probe(space, b, _name_of(b, g), f)
	for i in foes.size():
		for j in range(i + 1, foes.size()):
			var a: Vector2 = foes[i].global_position
			var b: Vector2 = foes[j].global_position
			# 걷다가 스쳐 지나가는 것은 세지 않는다. 그때는 하나가 반걸음 뒤로 물러선 것으로 그려진다(ActorRig._step_aside)
			if absf(a.x - b.x) < PAIR_X and absf(a.y - b.y) < 12.0 and _still(foes[i]) and _still(foes[j]):
				_count("겹쳐 선 두 적 %s, %s" % [_name_of(foes[i], "enemy"), _name_of(foes[j], "enemy")], f, a)

func _still(n: Node2D) -> bool:
	var b := n as CharacterBody2D
	return b != null and absf(b.velocity.x) <= 1.0

func _probe(space: PhysicsDirectSpaceState2D, b: CollisionObject2D, who: String, f: int) -> void:
	var id: int = b.get_instance_id()
	if _seen.has(id) and (_seen[id][0] as Vector2).is_equal_approx(b.global_position):
		for what: String in _seen[id][1]:
			_count(what, f, b.global_position)
		return
	_seen[id] = [b.global_position, []]
	for c in b.get_children():
		var cs := c as CollisionShape2D
		if cs == null or cs.disabled or not (cs.shape is RectangleShape2D):
			continue
		_box.size = ((cs.shape as RectangleShape2D).size - Vector2(SLACK, SLACK) * 2.0).max(Vector2(2.0, 2.0))
		_q.shape = _box
		_q.transform = cs.global_transform
		_q.collision_mask = 1
		_q.exclude = [b.get_rid()]
		for hit: Dictionary in space.intersect_shape(_q, 6):
			var o := hit["collider"] as Node2D
			if o == null:
				continue
			if o.is_in_group("platform") and not o.is_in_group("moving_platform"):
				if who == "요원":
					continue                     # 아래에서 뛰어 지나가는 중이다. 그때는 발판이 앞에 그려진다
				if _crossing(b):
					continue                     # 경비가 요원을 쫓아 층을 옮기는 중이다. 요원과 똑같이 발판을 지나간다
				if not _split(cs, o):
					continue                     # 낮은 발판 밑에 서 있다. 머리가 앞 모서리의 바로 밑에 온다
			var what: String = "%s 이(가) %s 속에" % [who, _name_of(o, "")]
			(_seen[id][1] as Array).append(what)
			_count(what, f, b.global_position)

# 발판을 뚫고 뛰어오르거나 내려서는 중인가(EnemyFooting).
func _crossing(b: Node) -> bool:
	var e := b as Enemy
	if e == null or e.behavior == null:
		return false
	var foot := e.behavior.get("foot") as EnemyFooting
	return foot != null and foot.step in [EnemyFooting.Step.AIR, EnemyFooting.Step.WIRE]

# 발판의 윗면이 몸을 가르고 지나가는가.
func _split(cs: CollisionShape2D, plate: Node2D) -> bool:
	var half: float = (cs.shape as RectangleShape2D).size.y * 0.5 - SLACK
	var y: float = cs.global_position.y
	for c in plate.get_children():
		var ps := c as CollisionShape2D
		if ps != null and ps.shape is RectangleShape2D:
			var top: float = ps.global_position.y - (ps.shape as RectangleShape2D).size.y * 0.5
			return y - half < top and y + half > top + PLATE
	return true

func _count(what: String, f: int, at: Vector2) -> void:
	if not _n.has(what):
		_n[what] = [0, f, at]
	_n[what][0] = int(_n[what][0]) + EVERY

func _name_of(n: Node2D, g: String) -> String:
	if g == "player":
		return "요원"
	if n is Enemy:
		return "%s@%d" % [Enemy.EnemyType.keys()[(n as Enemy).enemy_type], int((n as Enemy).origin_x)]
	if n.is_in_group("moving_platform"):
		return "움직이는 발판"
	if n.is_in_group("cycle_shutter"):
		return "셔터(%d)" % int(n.global_position.x)
	var at: Vector2 = n.global_position
	for c in n.get_children():
		var cs := c as CollisionShape2D
		if cs != null:
			at = cs.global_position
	var s: Script = n.get_script() as Script
	var kind: String = s.resource_path.get_file().get_basename() if s != null else "발판" if n.is_in_group("platform") else "벽"
	return "%s(%d,%d)" % [kind, int(at.x), int(at.y)]

func tell(room: String, least: int) -> void:
	var keys: Array = _n.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return int(_n[a][0]) > int(_n[b][0]))
	for k: String in keys:
		var v: Array = _n[k]
		if int(v[0]) >= (maxi(least, PAIR_T) if k.begins_with("겹쳐 선") else least):
			print("[SOLID] %s  %s  %d틱, %d번째 틱부터, 자리 (%d, %d)" % [room, k, int(v[0]), int(v[1]), int((v[2] as Vector2).x), int((v[2] as Vector2).y)])
