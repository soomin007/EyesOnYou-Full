class_name EnemyWall
extends RefCounted

# 방패병을 앞세우는 일. 요원을 본 순찰병과 자폭병이 곁의 방패병 뒤로 들어가 함께 다가온다(docs/design/encounters.md).
# 요원의 총알은 앞에서 방패에 막히므로 뛰어넘거나, 위에서 치거나, 뒤에 붙은 자폭병을 터뜨려야 한다.
# 스토리 모드와 어두운 방에서는 쓰지 않는다. 농성 방의 웨이브는 나올 때 이미 짝을 지어 나온다(StageWaves._assign_wave_escorts).
# 제자리 경비(post)는 자리를 지킨다. 그 앞으로 방패병이 나오면 저절로 뒤에 선 셈이 된다.

const NEAR: float = 420.0       # 이 안에 있는 방패병을 찾는다
const PAST: float = 170.0       # 방패보다 앞에 나와 있어도 이만큼까지는 물러나 뒤에 붙는다
const FEW: int = 2              # 방패 하나 뒤에 서는 수. 나머지는 하던 대로 싸운다
const LEVEL_DY: float = 48.0    # 방패병과 뒤에 서는 적과 요원의 높이가 이만큼 이내로 같아야 방패가 쓸모 있다
const LOOK: float = 0.3         # 이만큼마다 찾는다
const REST: float = 2.5         # 떨어져 나온 뒤 다시 붙기까지
const IN_PLACE: float = 26.0    # 설 자리에 이만큼 가까우면 다 온 것으로 본다

var e: Enemy = null
var _rest: float = 0.0
var _told: bool = false

func _init(owner: Enemy) -> void:
	e = owner

# 교전 중 틱마다 한 번. 앞세운 방패병이 쓸모없어졌으면 떨어져 나오고, 없으면 새로 찾는다.
func look(delta: float, p: Node2D) -> void:
	if e.hunt or e.post or GameState.story_mode or NightRules.on:
		return
	_rest = maxf(_rest - delta, 0.0)
	if not is_instance_valid(e.escort_leader):     # 앞세운 방패병이 이미 사라졌다. 사라진 것은 as 로 바꾸기만 해도 오류가 난다
		e.escort_leader = null
	var now := e.escort_leader as Enemy
	if now != null:
		if not _covers(now, p):
			e.escort_leader = null
			_rest = REST
		return
	if _rest > 0.0:
		return
	_rest = LOOK
	var best: float = NEAR
	for node in e.get_tree().get_nodes_in_group("enemy"):
		var o := node as Enemy
		if o == null or o == e or o.behavior.id != "shield" or not _covers(o, p):
			continue
		var front: float = signf(p.global_position.x - o.global_position.x)
		var far: float = absf(o.global_position.x - e.global_position.x)
		if far < best and (e.global_position.x - o.global_position.x) * front <= PAST and _line(o).size() < FEW:
			best = far
			e.escort_leader = o

# 설 자리의 x. 여럿이 한 방패를 따르면 한 점에 모이지 않고 줄을 선다. 차례는 지금 요원에게 가까운 쪽부터라서 서로 엇갈려 지나가지 않는다.
func place(p: Node2D, first: float, apart: float) -> float:
	var lead_x: float = e.escort_leader.global_position.x
	var front: float = 1.0 if p.global_position.x > lead_x else -1.0
	var ahead: int = 0
	for o: Enemy in _line(e.escort_leader):
		var by: float = (o.global_position.x - e.global_position.x) * front
		if o != e and (by > 0.0 or (by == 0.0 and o.get_index() < e.get_index())):
			ahead += 1
	return lead_x - front * (first + apart * float(ahead))

# 뒤에 다 와서 섰다. 화면에 처음 보이는 순간 VEIL 이 평생 한 번 알려 준다.
func settled(at: float) -> void:
	if _told or absf(at - e.global_position.x) > IN_PLACE or not e.on_screen(40.0):
		return
	_told = true
	var stage: Node = e.get_tree().get_first_node_in_group("stage")
	if stage != null and stage.has_method("_tell") and not GameState.playground_active:
		stage.call("_tell", VeilDialogue.banded("방패 뒤에 한 명 숨었습니다. 뛰어넘어서 잡으십시오.", "방패 뒤에 한 명 숨었네요. 뛰어넘어서 잡으세요."), 3.0, e, {"topic": "behind_shield"})

# 그 방패병을 따르는 적들
func _line(lead: Node2D) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for node in e.get_tree().get_nodes_in_group("enemy"):
		var o := node as Enemy
		if o != null and not o.spent() and o.escort_leader == lead:
			out.append(o)
	return out

# 그 방패가 지금 요원의 총알을 막아 주는가.
func _covers(o: Enemy, p: Node2D) -> bool:
	if o.dead or o.harmless or o.is_disguised() or not o.senses.engaged() or o.dir != o.dir_to(p):
		return false
	if absf(o.global_position.y - e.global_position.y) > LEVEL_DY or absf(e.senses.player_floor - o.global_position.y) > LEVEL_DY:
		return false
	return (p.global_position.x - o.global_position.x) * (p.global_position.x - e.global_position.x) > 0.0
