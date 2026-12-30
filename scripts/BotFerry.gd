class_name BotFerry
extends BotRail

# 가시 구덩이 위를 오가는 승강대가 있는 방(화물 리프트)에서 봇이 하는 일. 구덩이 앞에서 기다렸다가 승강대에 올라타고,
# 다음 승강대나 건너편 땅에 뛰어서 닿을 만해지면 뛴다. BotDriver 가 매 틱 부르고, 참을 돌려주면 그 틱의 손은 여기서 다 쓴 것이다.
# 전에는 승강대를 모르고 가시 위를 걸어 건너서, 이 방들에서 맞은 수가 사람보다 훨씬 많게 나왔다(2026-12-27).
# 구덩이를 건너는 동안만 손을 쓰고 땅 위의 싸움은 BotDriver 가 한다. 스테이지의 스크립트를 이름으로 부르지 않으려고 승강대와 추는 무리로 찾는다.

const RUN: float = 240.0                 # 요원이 달리는 빠르기
const FALL: float = 1400.0
const PEAK: float = 192.0                # 두 번 뛰어 오르는 높이
const RISE: float = 0.66                 # 두 번 뛰어 꼭대기에 이르기까지
const CARE: float = 0.84                 # 닿을 수 있는 거리에서 이만큼까지만 믿고 뛴다
const TOE: float = 14.0                  # 발판의 끝에서 이만큼은 안쪽을 딛는다

var _pits: Array[Vector2] = []           # 승강대가 걸린 구덩이의 왼쪽 끝과 오른쪽 끝
var _boats: Array[Node2D] = []           # 옆으로 오가는 승강대. 왼쪽부터
var _pit := Vector2.ZERO                 # 건너는 중인 구덩이. 구덩이 앞이 아니면 비어 있다
var _to: Node2D = null                   # 뛰어서 내려설 승강대. 없으면 건너편 땅이다
var _ground: float = 600.0
var _stay: float = NAN                  # 구덩이 앞의 땅에서 총알을 뛰어넘는 중이면 도로 내려설 자리
var _aside: float = 0.0                 # 비스듬히 꽂히는 총알을 피해 옮겨 딛는 쪽
var _aside_t: float = 0.0
var _leaping: bool = false              # 구덩이 위에 떠 있다

# 옆으로 오가는 승강대가 구덩이 위에 걸린 방인가.
static func wanted(room: Variant) -> bool:
	return room is Dictionary and (room as Dictionary).get("moving_platforms", []).any(func(m: Dictionary) -> bool:
		return absf((m["from"] as Vector2).y - (m["to"] as Vector2).y) < 4.0 and _over(room, m["from"], m["to"]) != Vector2.ZERO)

# 그 승강대가 걸린 구덩이(가시가 깔린 바닥)
static func _over(room: Dictionary, from: Vector2, to: Vector2) -> Vector2:
	for s: Dictionary in room.get("spikes", []):
		var half: float = float(s["w"]) * 0.5
		if maxf(from.x, to.x) > float(s["x"]) - half and minf(from.x, to.x) < float(s["x"]) + half:
			return Vector2(float(s["x"]) - half, float(s["x"]) + half)
	return Vector2.ZERO

func aloft() -> bool:
	return _leaping

func _look(bot: BotDriver) -> void:
	_looked = true
	_dice.seed = 9300 + bot.luck
	var room: Dictionary = bot.get("_stage").get("_map_data")
	_ground = MapData.ground_y(room)
	for n in bot.get_tree().get_nodes_in_group("moving_platform"):
		var over: Vector2 = _over(room, n.get("_from"), n.get("_to"))
		if absf((n.get("_from") as Vector2).y - (n.get("_to") as Vector2).y) < 4.0 and over != Vector2.ZERO:
			_boats.append(n as Node2D)
			if not _pits.has(over):
				_pits.append(over)
	_boats.sort_custom(func(a: Node2D, b: Node2D) -> bool: return (a.get("_from") as Vector2).x < (b.get("_from") as Vector2).x)

func drive(bot: BotDriver, p: CharacterBody2D, delta: float) -> bool:
	if not _looked:
		_look(bot)
	_cool = maxf(0.0, _cool - delta)
	_since += delta
	_leaping = false
	var at: Vector2 = p.global_position
	if not p.is_on_floor():
		if _pit == Vector2.ZERO:
			for one in _pits:                                                 # 싸우다가 구덩이 조금 앞에서 뛰었다. 건너뛰지 않고 그 앞에 내려선다
				if at.x > one.x - 190.0 and at.x < one.x + 40.0:
					_walk(-1.0 if at.x > one.x - 60.0 else 0.0)
					return true
				if p.velocity.x < 0.0 and at.x > one.y - 40.0 and at.x < one.y + 150.0:      # 건넌 다음에 물러서다가 등 뒤의 구덩이로 들어가지 않는다
					_walk(1.0)
					return true
			return false
		_leaping = true
		_fly(bot, at)
		return true
	_pit = Vector2.ZERO
	_stay = NAN
	for one in _pits:
		if at.x > one.x - 90.0 and at.x < one.y + 10.0:
			_pit = one
		if p.velocity.x < 0.0 and at.x >= one.y + 10.0 and at.x < one.y + 60.0:
			_walk(1.0)
			return true
	if _pit == Vector2.ZERO:
		return false
	var sunk: bool = at.y > _ground - 20.0 and at.x > _pit.x + 10.0      # 가시를 밟고 섰다
	if bot.style == "runner" or sunk or not _fire(bot, p):
		_hold(false)
	var foot: Vector2 = _footing(bot, at)
	var brim: float = foot.y - 20.0
	_to = _boat_at(at.x, brim)
	if _to == null and brim > _pit.y - TOE:                               # 발밑이 벌써 건너편 땅 위에 있다
		_walk(1.0)
		return true
	var gap: float = absf(_reach_to(_to, brim, at.y)) if _to != null else _pit.y + 26.0 - brim
	if gap <= _span(at.y - (_to.global_position.y - 12.0 if _to != null else _ground)):
		if (sunk or absf(brim - at.x) < 14.0) and _hop(bot):
			_hold(false)                                                       # 쏘면서 뛰면 느려서(168) 재어 둔 거리에 닿지 못한다
			_since = 0.0
			_walk(1.0 if _to == null or _to.global_position.x > at.x else -1.0)
			return true
		_walk(signf(brim - at.x) if absf(brim - at.x) > 6.0 and not sunk else 0.0)
		return true
	if sunk:                                                              # 빠졌으면 가까운 쪽으로 뛰어 나간다
		_walk(-1.0 if at.x - _pit.x < _pit.y - at.x else 1.0)
		return true
	_walk(0.0 if absf(brim - at.x) < 8.0 else signf(brim - at.x))
	var cool: float = _cool
	_to = null
	_dodge(bot, p, foot, delta)
	if _cool > cool:                                                      # 총알을 뛰어넘는 중이다. 딛고 있던 데로 되돌아온다
		_to = _under(at)
		_stay = at.x if _to == null else NAN
		_since = 9.0
	return true

# 기다리는 동안 날아오는 총알을 피한다. 손재주가 있는 봇은 그 손으로 보고 피하고, 비스듬히 꽂히는 총알은 대시하면 구덩이로 떨어지므로 넓은 쪽으로 옮겨 딛는다.
func _dodge(bot: BotDriver, p: CharacterBody2D, foot: Vector2, delta: float) -> void:
	if bot.hand == null:
		_duck_shots(bot, p)
		return
	_aside_t -= delta
	match str(bot.hand.call("dodge", p, bot.get("_clock"))):
		"jump":
			_hop(bot)
		"dash":
			var x: float = p.global_position.x
			_aside = -1.0 if x - foot.x > foot.y - x or _under(p.global_position) == null else 1.0
			_aside_t = 0.24
	if _aside_t > 0.0:
		_walk(_aside)

# 지금 딛고 선 것의 왼쪽 끝과 오른쪽 끝. 구덩이 앞의 땅이면 구덩이의 가장자리까지이다.
func _footing(bot: BotDriver, at: Vector2) -> Vector2:
	var b: Node2D = _under(at)
	if b != null:
		return Vector2(b.global_position.x - float(b.get("_w")) * 0.5, b.global_position.x + float(b.get("_w")) * 0.5)
	if at.y > _ground - 20.0:
		return Vector2(at.x, _pit.x - 14.0) if at.x < _pit.x + 10.0 else Vector2(at.x, at.x + 20.0)
	for w in bot.get_tree().get_nodes_in_group("cut_load"):
		if absf((w as Node2D).global_position.x - at.x) < 70.0:
			return Vector2((w as Node2D).global_position.x - 52.0, (w as Node2D).global_position.x + 52.0)
	return Vector2(at.x - 20.0, at.x + 20.0)

func _under(at: Vector2) -> Node2D:
	for b in _boats:
		if absf(at.y - (b.global_position.y - 12.0)) < 9.0 and absf(at.x - b.global_position.x) < float(b.get("_w")) * 0.5 + 14.0:
			return b
	return null

# 이 구덩이에서 다음에 탈 승강대. 지금 탄 것보다 오른쪽에 있는 것 가운데 가장 가까운 것이다.
func _boat_at(x: float, brim: float) -> Node2D:
	var now: Node2D = null
	for b in _boats:
		if absf(x - b.global_position.x) < float(b.get("_w")) * 0.5 + 14.0 and absf(brim + 20.0 - b.global_position.x - float(b.get("_w")) * 0.5) < 2.0:
			now = b
	for b in _boats:
		var far: float = maxf((b.get("_from") as Vector2).x, (b.get("_to") as Vector2).x) + float(b.get("_w")) * 0.5
		if b == now or far < x + 40.0 or far < _pit.x or (b.get("_from") as Vector2).x > _pit.y:
			continue
		if now == null or (b.get("_from") as Vector2).x > (now.get("_from") as Vector2).x:
			return b
	return null

# 뛰어서 내려설 때 그 승강대의 가까운 끝까지 가야 하는 거리. 이미 위에 겹쳐 있으면 0
func _reach_to(b: Node2D, brim: float, feet: float) -> float:
	var secs: float = _airtime(feet - (b.global_position.y - 12.0))
	var x: float = (b.call("_pos_at", float(b.get("_t")) + secs) as Vector2).x
	var half: float = float(b.get("_w")) * 0.5 - TOE
	return maxf(0.0, maxf(x - half - brim, brim - x - half))

# 발보다 up 만큼 높은 자리에 두 번 뛰어 내려서기까지 걸리는 시간
static func _airtime(up: float) -> float:
	return RISE + sqrt(maxf(0.0, PEAK - up) * 2.0 / FALL)

static func _span(up: float) -> float:
	return -1.0 if up > PEAK - 8.0 else RUN * _airtime(up) * CARE

# 떠 있는 동안. 내려설 자리 쪽으로 몸을 옮기고 한 번 더 뛴다. 이미 넉넉히 닿으면 두 번째는 뛰지 않는다.
func _fly(bot: BotDriver, at: Vector2) -> void:
	_hold(false)
	var to := Vector2(_pit.y + 40.0, _ground)
	if not is_nan(_stay):
		to = Vector2(_stay, _ground)
	elif is_instance_valid(_to):
		to = Vector2((_to.call("_pos_at", float(_to.get("_t")) + 0.15) as Vector2).x, _to.global_position.y - 12.0)
	var off: float = to.x - at.x
	_walk(0.0 if absf(off) < 18.0 else signf(off))
	if _since > 0.26 and _since < 0.34 and (at.y > to.y - 60.0 or absf(off) > 70.0):
		_jump(bot, 12)
