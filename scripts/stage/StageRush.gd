class_name StageRush
extends StageModule

# 떼로 몰려오는 경비. 요원이 정해 둔 선을 지나면 가벼운 차림의 경비(Enemy.swarm)가 천장에서 줄줄이 줄을 타고 내려온다.
# 방 자료의 "rush" 를 읽는다. 방마다 여러 번 온다.
#   {"x": 1200.0, "men": [1560.0, 1610.0, 860.0, {"kind": "shield", "x": 1700.0}]}
#   {"y": 1780.0, "at": 800.0, "from": 1350.0, "men": […]}      세로 방. y 를 지나 올라서면 온다. from 은 줄을 맨 자리의 높이이고, at 은 요원이 올라서는 x 로 검사 도구만 읽는다
#   {"x": 4300.0, "gate": true, "men": […]}      경비를 모두 잡아야 열리는 문 앞의 마지막 싸움. 이 사람들도 문이 세고, 자리가 날 때까지 기다렸다가 꼭 온다
#   {"x": 2620.0, "door": true, "men": […]}      레버로 여는 문(mid_gate) 너머에 처음부터 서 있다가, 문이 열리는 순간 요원 쪽으로 쏟아져 나온다. x 는 문의 자리이고, 문에서 가까운 사람부터 적는다
#   {"wave": 1, "after": 5.0, "men": […]}      문이 잠긴 방(웨이브)에서는 그 웨이브가 시작되고 after 초 뒤에 온다. 첫 웨이브가 0 이다
#   {"x": 1700.0, "elite": true} 는 무리의 앞장이다. 대형 로봇이 줄 없이 함께 뛰어내린다(막 4부터). 난이도가 "견습 요원"이면 여느 떼와 같다
#   {"x": 1700.0, "ace": true} 는 경비 로봇이 앞장서는 무리다(막 2부터). "arms": "mg" 를 함께 적으면 기관총을 들고 있다가 떨어뜨린다
#   {"x": 1700.0, "tough": true} 는 가벼운 차림이 아니라 여느 경비다
#   "next": true 는 앞 무리의 나머지다. 둘씩 나누어 자주 내리는 방에서 쓴다. 경험치를 또 남기지 않고, 난이도가 "견습 요원"이면 오지 않는다
#
# 2026-12-28 "적이 쏟아져 나오고 내가 쓸어 담아야 재미있는데 맵이 텅텅 빈 느낌이다. 뒤로 갈수록 강하든지 많든지 해야 한다"에서 나왔다.
# 뒤쪽 막의 경비는 수는 그대로인데 네 발씩 맞아야 쓰러져서, 방은 비어 보이고 총질은 지루했다. 그래서 단단함을 수로 바꿨다.
# - 한 발에 하나씩 쓰러진다. 가까이에서 잡으면 회복 조각이 나온다(HealShard). 떼는 위협이면서 체력을 되찾을 기회다.
# - 매달려 내려오는 동안에도 맞는다. 땅에 닿기 전에 뛰어서 쏘면 싸움이 짧아진다.
# - 동시에 겨누는 수와 총알 사이의 틈은 EnemyTurns 가 막는다. 수가 늘어도 피할 틈은 그대로다.
# - 화면에 싸우는 적이 많으면 자리가 날 때까지 기다렸다가 온다. 한꺼번에 겹치지 않고 끊이지 않게 이어진다.
# 2026-12-31 "조무래기들은 공격 한 방에 다 쓸려나가서 의미가 없어 보인다"에서 한 무리를 세우는 차례를 정했다.
# - 앞장이 요원에게서 가장 가까운 자리에 내려와 총알을 받는다. 맨 뒤에 두었을 때는 꿰뚫는 총알 한 발에 앞의 넷이 사라지고 로봇만 남았다.
# - 나머지는 앞장의 바로 뒤와, 요원의 등 뒤나 발판 위로 나눈다. 네 사람을 한 줄로 세우지 않는다(tools/PlacementRules.gd 의 _check_swept).
# - 표에는 앞장을 맨 먼저 적고, 등 뒤로 오는 사람을 맨 나중에 적는다. 난이도가 낮으면 뒤에서부터 덜어 내기 때문이다.
# 한 무리에 몇 사람이 오는지는 난이도에 따라 다르다(Difficulty.crew). 자리는 tools/RushPlan.gd 가 고르고 tools/PlacementRules.gd 가 검사한다.

const APART: float = 0.15                          # 한 사람이 내려오고 다음 사람이 내려오기까지
const PACE: float = 480.0                          # 줄을 타고 내려오는 빠르기
const ROOM_FOR: Array[int] = [2, 3, 3, 4, 4]       # 화면에 이보다 많은 적이 남아 있으면 기다린다(막마다)
const FEW: int = 2                                 # 이만큼만 남았으면 같은 웨이브의 다음 무리를 일찍 부른다
const PATIENCE: float = 10.0                       # 이만큼 기다려도 자리가 나지 않으면 오지 않는다
const HOLD: int = 120                              # 설 자리가 나지 않아도 12초 뒤에는 내려온다
const CLEAR: float = 130.0                         # 요원의 머리 위로는 내려오지 않는다
const IN_SIGHT: float = 600.0                      # 화면의 반. 자리를 새로 고를 때는 요원이 볼 수 있는 데로 고른다
const PERIL: float = 46.0                          # 장치에 다치는 구간과 배전함에서 이만큼은 비켜 내려선다
const BESIDE: float = 46.0                         # 문 너머에 이어 세우는 사람 사이의 거리(PatrolBehavior.FRIEND_GAP)
const SALLY: float = 130.0                         # 문이 열리면 이만큼 걸어 나온 다음에 싸운다
const SAY: String = "위에서 내려옵니다! 바닥에 닿기 전에 쏘세요."

var behind_door: Array = []                        # 잠긴 문 너머에 서서 문이 열리기를 기다리는 무리
var _lines: Array = []                             # 아직 부르지 않은 무리
var _due: Array = []                               # 자리가 나기를 기다리는 무리 [자료, 기다린 시간]
var _wave_t: Dictionary = {}                       # 무리의 자료 → 그 웨이브가 시작한 뒤 흐른 시간

func arm() -> void:
	_lines = (host._map_data.get("rush", []) as Array).duplicate()
	if Difficulty.calm():
		_lines = _lines.filter(func(one: Dictionary) -> bool: return not one.has("next"))
	for one: Dictionary in _lines:
		if one.has("door") and behind_door.is_empty():      # 재는 도구가 표를 바꾸고 다시 부를 때 두 번 세우지 않는다
			_stand(one)
	_lines = _lines.filter(func(one: Dictionary) -> bool: return not one.has("door"))

# 문 너머에 서 있을 무리를 세운다. 문이 열리기 전에는 소리도 듣지 못하고 요원을 보지도 못한다(문이 가린다).
# 베테랑 요원에게만 더 오는 적은 방의 자료에 자리가 없으므로 맨 뒤에 이어 세운다.
func _stand(one: Dictionary) -> void:
	var men: Array = Difficulty.crew(one["men"])
	var last: float = float(one["x"])
	var out: float = 1.0                               # 문에서 멀어지는 쪽
	var gem: bool = true
	for i in men.size():
		var man: Dictionary = (men[i] as Dictionary).duplicate() if men[i] is Dictionary else {"x": float(men[i])}
		if i == 0:
			out = signf(float(man["x"]) - last)
		elif i >= (one["men"] as Array).size():
			man["x"] = last + BESIDE * out
		last = float(man["x"])
		var mine: bool = gem and _lead_of(man) == ""
		gem = gem and not mine
		var traits: Dictionary = _traits(man, mine)
		traits.merge({"face": int(-out), "post": true})
		if man.has("tough"):
			traits["ace"] = false                      # 문 너머로 보이는 모습이 판마다 달라지지 않게 한다
		var e := host.waves._spawn_enemy(int(StageWaves.KIND_IDS[str(man.get("kind", "patrol"))]), Vector2(float(man["x"]), MapData.floor_top(host._map_data, float(man["x"]))), -1, -1, false, false, traits) as Enemy
		e.set_meta("door", true)
		host._enemies_remaining += 1
		behind_door.append(e)

# 문이 열렸다(StageMidGate). 서 있던 무리가 앞장부터 문 밖으로 걸어 나와 싸운다. 문 안에 그대로 서서 쏘면 요원은 좁은 문틈으로 한 사람씩만 상대한다.
func burst() -> void:
	for e: Variant in behind_door:
		if not is_instance_valid(e) or (e as Enemy).dead:
			continue
		var man: Enemy = e
		man.remove_meta("door")
		man.post = false
		man.hunt = true
		man.senses.rouse()
		man.sally = man.global_position.x + float(man.face) * SALLY
	behind_door.clear()

func tick(delta: float) -> void:
	if (_lines.is_empty() and _due.is_empty()) or host.goal_reached or not is_instance_valid(host.player):
		return
	for i in range(_lines.size() - 1, -1, -1):
		if _called(_lines[i], delta):
			_due.append([_lines[i], 0.0])
			_lines.remove_at(i)
			host.waves._wave_pending_spawns += 1      # 문이 잠긴 방이 이들을 남겨 두고 끝나지 않는다
	if _due.is_empty():
		_call_early()
	if _due.is_empty():
		return
	var first: Array = _due[0]
	first[1] = float(first[1]) + delta
	if fighting() > ROOM_FOR[_act()] + Difficulty.more():
		if float(first[1]) > PATIENCE and not (first[0] as Dictionary).has("wave") and not (first[0] as Dictionary).has("gate"):
			_due.pop_front()
			host.waves._wave_pending_spawns -= 1
		return
	_due.pop_front()
	_drop(first[0])

func _called(one: Dictionary, delta: float) -> bool:
	if not one.has("wave"):
		return host.waves._ambush_line_crossed(one, host.player.global_position)
	if host.waves.begun() <= int(one["wave"]):
		return false
	_wave_t[one] = float(_wave_t.get(one, 0.0)) + delta
	return float(_wave_t[one]) >= float(one.get("after", 0.0))

# 떼까지 세는 웨이브에서 싸울 적이 거의 남지 않았으면, 정해 둔 시간을 기다리지 않고 다음 무리를 부른다.
# 빨리 쓰러뜨리는 사람에게는 끊이지 않게 오고, 느린 사람에게는 정해 둔 틈이 남는다.
# 웨이브의 첫 무리는 앞장선 적을 다 쓰러뜨려야 일찍 온다. 방패병이나 드론을 먼저 혼자 만나게 하려는 것이다.
func _call_early() -> void:
	if host.waves._wave_pending_spawns > 0:
		return
	for one: Dictionary in _lines:
		if wave_of(one) >= 0 and wave_of(one) == host.waves.begun() - 1:
			var left: Array = host.get_tree().get_nodes_in_group("enemy").filter(func(n: Node) -> bool: return n is Enemy and not (n as Enemy).spent())
			if left.size() <= (FEW if one.has("next") else 0):
				_due.append([one, 0.0])
				_lines.erase(one)
				host.waves._wave_pending_spawns += 1
			return

# 이 무리가 어느 웨이브의 수에 드는가. 떼까지 다 쓰러뜨려야 다음이 오는 웨이브("prev_gone")에서만 센다. 아니면 -1.
func wave_of(one: Dictionary) -> int:
	return int(one["wave"]) if one.has("wave") and host.waves.waits_for_all(int(one["wave"])) else -1

# 그 웨이브에 내려올 떼의 수.
func men_of(wave: int) -> int:
	var n: int = 0
	for one: Dictionary in _lines:
		if wave_of(one) == wave:
			n += Difficulty.crew(one["men"]).size()
	return n

func _act() -> int:
	return clampi(GameState.act_for_stage(GameState.current_stage), 0, ROOM_FOR.size() - 1)

# 화면에서 싸우고 있는 적의 수.
func fighting() -> int:
	var n: int = 0
	for node in host.get_tree().get_nodes_in_group("enemy"):
		var e := node as Enemy
		if e != null and not e.spent() and not e.has_meta("avoid_only") and not e.has_meta("door") and e.on_screen():
			n += 1
	return n

func _drop(one: Dictionary) -> void:
	var men: Array = Difficulty.crew(one.get("men", []))
	var gate: bool = bool(one.get("gate", false))
	if gate:
		host.mid_gate.reinforce(men.size())
	var top: float = CutWire.TOP
	if host._camera_mode == "VERTICAL":
		top = maxf(top + (host.get_viewport().get_canvas_transform().affine_inverse() * Vector2.ZERO).y, float(one.get("from", -INF)))
	SfxPlayer.play("hatch_open", 0.0, 1.0, "guards_in")
	host.subtitles.tell(SAY, 2.4, null, {"key": "rush_first", "once": "rush_first", "topic": "rush", "first": true, "wait": 1.2})
	var left: Array[Dictionary] = []
	for m: Variant in men:
		left.append(m if m is Dictionary else {"x": float(m)})
	for k in range((one.get("men", []) as Array).size(), left.size()):
		left[k]["x"] = _behind(left.slice(0, k), top, gate)
	var held: int = 0
	var gem: bool = not one.has("next")                # 이 무리의 경험치를 아직 아무에게도 맡기지 않았다
	while not left.is_empty():
		var k: int = _open(left, top, held)
		if k < 0:                                      # 내려설 자리가 난 사람이 없다. 자리가 날 때까지 기다린다
			held += 1
			if not await rest(0.1) or host.goal_reached:
				return
			continue
		held = 0
		var mine: bool = gem and _lead_of(left[k]) == ""
		gem = gem and not mine
		var e: Enemy = _lower(left[k], top, mine, wave_of(one))
		if gate:
			host.mid_gate.join(e)
		left.remove_at(k)
		if not left.is_empty() and not await rest(APART):
			return
	host.waves._wave_pending_spawns = maxi(0, host.waves._wave_pending_spawns - 1)

# 베테랑 요원에게만 더 오는 적의 자리. 방의 자료에는 이들의 자리가 없다. 맨 나중에 내려오므로 되도록 요원에게서 먼 쪽에 세운다.
# 앞에 온 사람과 같은 자리에 두면 그 사람이 비켜날 때까지 줄에 오르지 못하고, 싸움이 끝나 갈 때 혼자 내려온다.
# 앞장(표의 첫 사람)이 온 쪽부터 찾는다. 무리가 앞뒤로 나뉘어 오므로, 먼 쪽만 보면 등 뒤에 적힌 사람의 곁에 로봇이 하나 더 내려온다.
func _behind(men: Array, top: float, gate: bool) -> float:
	var me: float = host.player.global_position.x
	var spots: Array = men.map(func(m: Dictionary) -> float: return float(m["x"]))
	var front: float = signf(float(men[0]["x"]) - me)
	spots.sort_custom(func(a: float, b: float) -> bool: return absf(a - me) > absf(b - me) if signf(a - me) == signf(b - me) else signf(a - me) == front)
	var far: float = maxf(IN_SIGHT, absf(float(spots[0]) - me))
	var bad: Array[Vector2] = perils(host._map_data, gate)
	for box: Dictionary in host._map_data.get("boxes", []):
		bad.append(Vector2.ONE * (box["box"] as Vector2).x)      # 배전함의 기둥에 걸린다
	for way: float in [1.0, -1.0]:                     # 요원에게서 멀어지는 쪽을 먼저 보고, 자리가 없으면 다가서는 쪽을 본다
		for from: float in spots:
			for dx: float in [66.0, 44.0, 88.0, 110.0, 132.0, 154.0, 176.0, 198.0, 220.0]:
				var x: float = from + dx * way * (signf(from - me) if from != me else 1.0)
				if x > 60.0 and x < host._world_size.x - 60.0 and absf(x - me) >= CLEAR and absf(x - me) <= far \
						and spots.all(func(other: float) -> bool: return absf(other - x) >= 40.0) \
						and not bad.any(func(r: Vector2) -> bool: return x > r.x - PERIL and x < r.y + PERIL) \
						and absf(host.waves._land_under(Vector2(x, top)) - host.waves._land_under(Vector2(from, top))) <= 4.0:
					return x
	return float(spots[0])                             # 좁은 발판이 꽉 찼다. 누가 비켜날 때까지 기다렸다가 온다(_open)

# 지금 내려보낼 수 있는 첫 사람. 없으면 -1. held 는 아무도 내려보내지 못한 채 지난 시간(0.1초씩)이다.
# 앞사람이 그 밑에 있거나 좁은 발판이 꽉 찼으면 다른 자리의 사람부터 내려온다. 그래도 자리가 나지 않으면 HOLD 뒤에는 그냥 내려온다.
func _open(left: Array[Dictionary], top: float, held: int) -> int:
	for i in left.size():
		var x: float = float(left[i]["x"])
		if held < 8 and absf(host.player.global_position.x - x) < CLEAR:
			continue                                   # 요원이 그 밑에 있으면 비켜날 때까지 잠깐 기다린다
		if held >= HOLD or host.waves.has_landing(Vector2(x, top), PACE):
			return i
	return -1

# 요원이 그 밑에서 비켜나지 않으면 내려오는 사람이 자리를 옮긴다. 닫힌 문에 붙어 있던 사람의 머리 위로 떼가 떨어져서, 피할 곳이 없이 몸에 맞았다(2026-12-31).
# 같은 높이의 바닥이 있는 쪽으로만 옮긴다. 세로 방은 발판이 좁아서 그대로 둔다.
func _aside(x: float, top: float) -> float:
	var me: float = host.player.global_position.x
	if absf(me - x) >= CLEAR or host._camera_mode == "VERTICAL":
		return x
	var way: float = signf(x - me) if x != me else -1.0
	for side: float in [way, -way]:
		var there: float = me + side * CLEAR
		if there > 60.0 and there < host._world_size.x - 60.0 and absf(host.waves._land_under(Vector2(there, top)) - host.waves._land_under(Vector2(x, top))) <= 4.0:
			return there
	return x

# 무리의 앞장이면 어느 로봇인가. 앞장이 아니면 빈 글자다. "견습 요원"에는 기관총을 든 로봇만 앞장을 선다.
func _lead_of(man: Dictionary) -> String:
	return "" if Difficulty.calm() and not man.has("arms") else ("elite" if man.get("elite") == true else ("ace" if man.get("ace") == true else ""))

# 표에 적힌 한 사람의 성질. 경험치는 무리에서 하나만 남긴다(gem). 떼가 저마다 남기면 카드를 고르느라 싸움이 끊긴다. 앞장은 제 몫을 따로 남긴다.
func _traits(man: Dictionary, gem: bool) -> Dictionary:
	var kind: String = str(man.get("kind", "patrol"))
	var lead: String = _lead_of(man)
	if lead != "":
		return {"gem": man.get("gem", true), lead: true, "arms": str(man.get("arms", ""))}
	var traits: Dictionary = {"gem": gem or kind != "patrol", "arms": str(man.get("arms", ""))}
	if kind == "patrol" and not man.has("tough"):
		traits["swarm"] = true
	return traits

# 한 사람을 내려보낸다.
func _lower(man: Dictionary, top: float, gem: bool, wave: int) -> Enemy:
	var kind: String = str(man.get("kind", "patrol"))
	var traits: Dictionary = _traits(man, gem)
	var at: Vector2 = host.waves.free_landing(Vector2(_aside(float(man["x"]), top), top), PACE)
	var e := host.waves._spawn_enemy(int(StageWaves.KIND_IDS[kind]), at, wave, -1, false, false, traits) as Enemy
	e.set_meta("rush", true)
	host._enemies_remaining += 1
	CutWire.of(host, e, top).pace = PACE
	return e

# 사람이 내려서면 다치거나 이상해 보이는 x 의 구간들. 표를 만드는 도구(tools/PlacementRules.gd)도 이것으로 자리를 거른다.
static func perils(layout: Dictionary, gate: bool = false) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var at := func(v: Variant, half: float) -> void:
		var x: float = (v as Vector2).x if v is Vector2 else float(v)
		out.append(Vector2(x - half, x + half))
	var all: Array = []
	for one: Dictionary in layout.get("boxes", []) + layout.get("held", []):
		all.append(one)
		all.append_array(one.get("with", []))
	for one: Dictionary in all:
		for v in one.get("vents", []) + one.get("drips", []):
			at.call(v, 24.0)
		for v in one.get("weights", []):
			at.call(v, 44.0)
		for z in one.get("zones", []):
			if z is Dictionary:
				at.call((z as Dictionary)["x"], float((z as Dictionary)["w"]) * 0.5)
	for key: String in ["steam_vents", "drips", "arc_zones", "traps", "discharge_jets", "tripwires", "moving_platforms", "spikes", "pits"]:
		for v in layout.get(key, []):
			var d: Dictionary = v if v is Dictionary else {}
			if d.has("x"):
				at.call(d["x"], float(d.get("w", 48.0)) * 0.5)
			elif d.has("pos"):
				at.call(d["pos"], float(d.get("w", 48.0)) * 0.5 + absf(float(d.get("range", 0.0))))
			elif d.has("from"):                      # 오가는 승강대. 내려오는 길을 가로지른다
				var span: Vector2 = Vector2(minf(d["from"].x, d["to"].x), maxf(d["from"].x, d["to"].x))
				out.append(Vector2(span.x - float(d.get("w", 180.0)) * 0.5, span.y + float(d.get("w", 180.0)) * 0.5))
			elif d.has("x_min"):
				out.append(Vector2(float(d["x_min"]), float(d["x_max"])))
	var g: Dictionary = layout.get("mid_gate", {})
	if not g.is_empty():
		at.call(g.get("x", 0.0), 40.0)
		if str(g.get("mode", "lever")) == "clear" and not gate:      # 전멸 관문은 처음에 놓인 경비와 문 앞의 마지막 떼만 센다
			var zone: Array = g.get("zone", [0.0, 0.0])
			out.append(Vector2(float(zone[0]) - 40.0, float(g.get("x", 0.0))))
	return out
