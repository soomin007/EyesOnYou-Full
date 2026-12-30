class_name BotRail
extends RefCounted

# 달리는 열차가 있는 방(scripts/cut/CutLine.gd, CutMine.gd)에서 봇이 하는 일. BotDriver 가 매 틱 부르고, 참을 돌려주면 그 틱의 손은 여기서 다 쓴 것이다.
# 열차가 서면 지붕에 올라타고, 들보를 뛰어넘고, 지붕으로 뛰어든 적과 싸운다. 선로에 서 있는데 옛 VEIL 의 열차가 달려들면 두 번 뛰어 넘긴다.
# 무너지는 터널에서는 뒤에서 무너지는 벽보다 앞에 서고, 떨어지는 바위의 그늘에서 비키고, 선로가 끊긴 데서 건너편으로 뛴다.
# 선로를 걷는 일과 하역장은 여느 방과 같아 BotDriver 가 한다. 스테이지의 스크립트를 이름으로 부르지 않으려고 열차와 들보와 바위와 벽은 무리로 찾는다(tools/load_order.py).

const REACH: float = 470.0               # 이보다 가까운 것을 쏜다
const DUCK: float = 0.82                 # 날아오는 총알을 보고 뛰는 비율. 가끔은 못 피한다
const CLEAR: float = 48.0                # 바위가 떨어질 자리에서 이만큼 비켜선다
const AHEAD: float = 210.0               # 무너지는 벽에서 이만큼 앞에 선다
const CHASED: float = 340.0

var _train: Node2D = null
var _looked: bool = false
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()
var _met: Dictionary = {}                # 이미 보고 뛸지 정한 총알
var _cool: float = 0.0                   # 다시 뛰기까지
var _since: float = 9.0                  # 선로에서 뛰어오른 뒤 흐른 시간
var _wall: Node2D = null                 # 뒤에서 무너져 오는 벽
var _ways: Array = []                    # 벽에 쫓기기 전의 버릇 [style, hunt]

# 열차가 있는 방인가.
func here() -> bool:
	return is_instance_valid(_train)

func drive(bot: BotDriver, p: CharacterBody2D, delta: float) -> bool:
	if not _looked:
		_looked = true
		_dice.seed = 9100 + bot.luck
		_train = bot.get_tree().get_first_node_in_group("cut_train") as Node2D
		_wall = bot.get_tree().get_first_node_in_group("chase_hazard") as Node2D
		_ways = [bot.style, bot.hunt]
	if not here():
		return false
	if is_instance_valid(_wall):             # 벽이 바짝 오면 싸우던 것을 두고 달린다
		var chased: bool = p.global_position.x - float(_wall.call("front")) < CHASED and float(_wall.get("speed")) > 60.0
		bot.style = "runner" if chased else _ways[0]
		bot.hunt = not chased and _ways[1]
	_cool = maxf(0.0, _cool - delta)
	_since += delta
	var now: String = _train.call("phase")
	if now in ["WARN", "RUSH"] and p.global_position.y < float(_train.call("roof")) + 10.0:
		bot.set("_drop_t", 0.0)              # 신호가 빨간 동안에는 통로에서 선로로 뛰어내리지 않는다
	match now:
		"WARN":                              # 선로 위의 턱에 서 있으면 지나갈 때까지 거기서 기다린다
			if is_instance_valid(_wall) and bot.style != "runner" and p.is_on_floor() and p.global_position.y < float(_train.call("roof")) + 10.0 and float(_train.get("t")) > 0.6:
				_walk(0.0)
				_hold(false)
				return true
		"RUSH":
			return _leap(bot, p)
		"COME":
			if p.global_position.y < float(_train.call("roof")) + 10.0:      # 통로 위에서 열차가 서기를 기다린다
				_walk(0.0)
				_hold(false)
				return true
		"WAIT", "RIDE", "GRAB", "HALT":
			_ride(bot, p)
			return true
		"DONE":
			return _pull(bot, p)
		"FALL":                              # 선로가 끊겼다. 앞으로 뛴다
			if p.global_position.x > float(_train.call("brink")) + 300.0:
				return false
			_hold(false)
			_walk(1.0)
			_hop(bot)
			return true
	return false

# 불이 꺼진 열차를 깨우는 레버(승강장). 앞에 서서 사격 단추를 누른다.
func _pull(bot: BotDriver, p: CharacterBody2D) -> bool:
	for n in bot.get_tree().get_nodes_in_group("lever"):
		var off: float = (n as Node2D).global_position.x - p.global_position.x
		if n.get("locked") == true or absf(off) > 260.0:
			continue
		var up: bool = p.global_position.y - (n as Node2D).global_position.y > 60.0      # 레버가 머리 위의 턱에 있다. 두 번 뛰어 오른다
		_walk(0.0 if absf(off) < 14.0 else signf(off))
		_hold(absf(off) < 14.0 and not up)
		if up and p.is_on_floor():
			if absf(off) < 60.0 and _hop(bot):
				_since = 0.0
		elif _since > 0.25 and _since < 0.32:
			_jump(bot, 12)
		return true
	return false

# 닫힌 문의 뒤에 있는 적인가. 거기에 총을 쏘다가는 여섯 초 뒤에 그 적을 포기해, 문이 열렸을 때 못 본 체하고 걸어 들어간다.
func shut_away(p: Node2D, e: Node2D) -> bool:
	if not here():
		return false
	var up := Vector2(0.0, -31.0)
	return not p.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(p.global_position + up, e.global_position + up, 1)).is_empty()

# 옛 VEIL 의 열차가 달려든다. 두 번 뛰어 지붕을 넘긴다.
func _leap(bot: BotDriver, p: CharacterBody2D) -> bool:
	var gap: float = float(_train.call("tail")) - p.global_position.x
	var low: bool = p.global_position.y > float(_train.call("roof")) + 10.0
	if gap < -900.0 or gap > 980.0 or (not low and p.is_on_floor()):
		return false
	_walk(0.0)
	_hold(false)
	if p.is_on_floor():
		if _hop(bot):
			_since = 0.0
	elif _since > 0.25 and _since < 0.32:
		_jump(bot, 12)
	return true

func _ride(bot: BotDriver, p: CharacterBody2D) -> void:
	var tail: float = _train.call("tail")
	var front: float = _train.call("front")
	var roof: float = _train.call("roof")
	var mid: float = (tail + front) * 0.5
	var held: bool = str(_train.call("phase")) == "GRAB"
	# 앞머리의 앞에 내려섰다. 앞면이 가로막으므로 그 자리에서 두 번 뛰어 지붕으로 넘어간다.
	if _train.get("aboard") != true and p.global_position.x > front - 6.0 and p.global_position.x < front + 130.0 and p.global_position.y > roof + 2.0:
		_hold(false)
		_walk(0.0 if p.global_position.x > front + 14.0 or not p.is_on_floor() else 1.0)
		if p.is_on_floor():
			if _hop(bot):
				_since = 0.0
		elif _since > 0.25 and _since < 0.32:
			_jump(bot, 12)
		return
	if _train.get("aboard") != true and p.is_on_floor():
		_hold(false)
		if p.global_position.y > roof + 110.0:      # 선로에 서 있다. 꼬리의 발판이나 앞머리로 오른다
			_toward(bot, p, Vector2(tail - 24.0, roof + 64.0) if p.global_position.x < mid else Vector2(front - 30.0, roof))
		else:
			_toward(bot, p, Vector2(tail + 80.0, roof))
		return
	var v: float = _train.get("v")
	var fore: float = -1.0 if v < -1.0 else 1.0      # 열차가 달려가는 쪽. 탈출하는 길에서는 거꾸로 간다(CutHome)
	for b in bot.get_tree().get_nodes_in_group("cut_beam"):
		var gap: float = ((b as Node2D).global_position.x - p.global_position.x) * fore
		if gap > 0.0 and gap < maxf(absf(v), 120.0) * 0.27 and p.is_on_floor():
			_hop(bot)
	var shot: bool = _fire(bot, p) if bot.style != "runner" or held else false      # 달리기만 하는 봇도 막히면 쏜다
	if not shot:
		_hold(false)
	_duck_shots(bot, p)
	var to: float = front - 190.0 if held else mid + 120.0 * fore
	if is_instance_valid(_wall):
		to = minf(maxf(to, float(_wall.call("front")) + AHEAD), front - 40.0)
	var off: float = to - p.global_position.x
	var way: float = _off_rocks(bot, p, front)
	if way != 0.0:
		_hold(false)
		_walk(way)
	elif shot and (held or absf(off) <= 160.0):
		_face_only(p)
	else:
		_walk(0.0 if absf(off) < 20.0 else signf(off))

# 머리 위에서 바위가 떨어질 자리에 서 있으면 비켜설 쪽을 준다. 앞머리의 끝에 몰리지 않는 한 가까운 쪽으로 비킨다.
func _off_rocks(bot: BotDriver, p: CharacterBody2D, front: float) -> float:
	for n in bot.get_tree().get_nodes_in_group("cut_rock"):
		var id: int = n.get_instance_id()
		if not _met.has(id):
			_met[id] = _dice.randf() < DUCK
		var d: float = p.global_position.x - float(n.call("spot"))
		if _met[id] and absf(d) < CLEAR:
			return 1.0 if d >= 0.0 and p.global_position.x + CLEAR - d < front - 16.0 else -1.0
	return 0.0

var _aim: float = 0.0                    # 쏘려는 쪽

# 같은 높이에 쏠 것이 있으면 그쪽을 보고 쏜다. 쏘는 중이면 참이다.
func _fire(bot: BotDriver, p: CharacterBody2D) -> bool:
	var best: float = REACH
	_aim = 0.0
	for n in bot.get_tree().get_nodes_in_group("enemy"):
		var e := n as Node2D
		if e == null or e.get("dead") == true or e.get("harmless") == true:
			continue
		var d: Vector2 = e.global_position - p.global_position
		if absf(d.y) < 26.0 and absf(d.x) < best and not (int(e.get("enemy_type")) == 4 and signf(d.x) == -signf(float(e.get("dir")))):
			best = absf(d.x)
			_aim = signf(d.x)
	for n in bot.get_tree().get_nodes_in_group("cut_box"):
		var b := n as Node2D
		var d: Vector2 = b.global_position - (p.global_position + Vector2(0.0, -31.0))
		if (bot.cuts or here()) and b.get("done") != true and b.get("veils") != true and int(b.get("collision_layer")) != 0 and absf(d.y) < 22.0 and absf(d.x) < best:
			best = absf(d.x)
			_aim = signf(d.x)
	if _aim == 0.0:
		return false
	_hold(int(p.get("facing")) == int(_aim))
	return true

func _face_only(p: CharacterBody2D) -> void:
	_walk(_aim if int(p.get("facing")) != int(_aim) else 0.0)

func _duck_shots(bot: BotDriver, p: CharacterBody2D) -> void:
	for n in bot.get_tree().get_nodes_in_group("enemy_bullet"):
		var b := n as Node2D
		var v: Variant = b.get("velocity")
		if not (v is Vector2) or not p.is_on_floor():
			continue
		var d: Vector2 = b.global_position - p.global_position
		if d.y > -60.0 and d.y < 4.0 and signf((v as Vector2).x) == -signf(d.x) and absf(d.x) < 105.0:
			var id: int = b.get_instance_id()
			if not _met.has(id):
				_met[id] = _dice.randf() < DUCK
			if _met[id]:
				_hop(bot)

func _toward(bot: BotDriver, p: CharacterBody2D, at: Vector2) -> void:
	var d: Vector2 = at - p.global_position
	_walk(0.0 if absf(d.x) < 7.0 else signf(d.x))
	if (d.y < -20.0 and absf(d.x) < 130.0) or p.is_on_wall():
		_hop(bot)

# ─── 손 ───

func _walk(way: float) -> void:
	_set_key("move_left", way < 0.0)
	_set_key("move_right", way > 0.0)

# 구덩이를 뛰어 건너는 중인가. 사람은 떠 있는 동안에는 손을 멈추지 않는다(BotFerry)
func aloft() -> bool:
	return false

func _hold(down: bool) -> void:
	_set_key("attack", down)

func _set_key(key: String, down: bool) -> void:
	if down and not Input.is_action_pressed(key):
		Input.action_press(key)
	elif not down and Input.is_action_pressed(key):
		Input.action_release(key)

func _hop(bot: BotDriver) -> bool:
	if _cool > 0.0 or not (bot.get("_player") as CharacterBody2D).is_on_floor():
		return false
	_cool = 0.3
	_jump(bot, 14)
	return true

func _jump(bot: BotDriver, ticks: int) -> void:
	if int(bot.get("_jump_pulse")) == 0:
		Input.action_press("jump")
		bot.set("_jump_pulse", ticks)
