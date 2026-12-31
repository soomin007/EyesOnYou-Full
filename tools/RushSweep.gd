extends Node

# 떼로 몰려오는 경비(scripts/stage/StageRush.gd)를 방마다 실제로 불러 본다. 요원은 선 바로 뒤에 서 있기만 하고 쏘지 않는다.
# 표에 적힌 수만큼 나와서 제때 땅에 내려서는가, 그 뒤 몇 초 동안 함정에 저절로 죽지 않는가, 가벼운 차림의 경비가 한 발에 쓰러지는가를 본다.
#   python tools/hidden_desktop.py --timeout 280 -- --headless --fixed-fps 60 --path . tools/rush_sweep.tscn
# RUSH_ONLY=gauntlet:0,back_alley:0 처럼 고르면 그 방만 보고, RUSH_PART=0/3 은 나눠서 볼 때의 몫이다.
# RUSH_LEVEL=3 이면 베테랑 요원으로 본다(scripts/state/Difficulty.gd 의 차례). 그때는 무리마다 한 명이 더 온다.

const LAND_BY: int = 200                 # 선을 지난 뒤 이 틱 안에 모두 내려선다
const WATCH: int = 330                   # 내려선 다음까지 지켜보는 시간
const LATE: int = 900                    # 베테랑 요원에게만 더 오는 한 사람은 좁은 발판에 자리가 날 때까지 기다리므로 이만큼까지 기다려 준다
const STRAY: float = 0.03                # 땅에 내려선 다음 요원을 쫓다가 함정을 밟는 경비는 서른에 하나까지 봐준다. 매달린 채로 죽는 것은 봐주지 않는다
const OURS: String = "VEIL의 "           # VEIL 이 움직이는 장치에 맞은 것은 저절로 죽은 것이 아니다

var fails: int = 0
var groups: int = 0
var lost: int = 0
var came: int = 0
var stage: Stage = null

func _ready() -> void:
	GameState.persist_blocked = true
	GameState.title_passed = true
	var only: String = OS.get_environment("RUSH_ONLY")
	if OS.get_environment("RUSH_LEVEL") != "":
		GameState.level = int(OS.get_environment("RUSH_LEVEL"))
	var part: PackedStringArray = (OS.get_environment("RUSH_PART") if OS.get_environment("RUSH_PART") != "" else "0/1").split("/")
	var n: int = 0
	for key: String in _rooms():
		n += 1
		if (only != "" and not only.split(",").has(key.trim_prefix("route_"))) or n % int(part[1]) != int(part[0]):
			continue
		await _room(key.get_slice(":", 0), int(key.get_slice(":", 1)), MapData.room(key.get_slice(":", 0), int(key.get_slice(":", 1)))["rush"])
	if lost > ceili(float(came) * STRAY):
		_bad("요원을 쫓다가 함정에 죽은 경비가 너무 많다")
	print("[RUSH] 무리 %d번, 경비 %d명 가운데 쫓다가 함정에 죽은 경비 %d명" % [groups, came, lost])
	print("[RUSH] %s" % ("ALL PASS" if fails == 0 else "%d FAIL" % fails))
	get_tree().quit(0 if fails == 0 else 1)

# 떼가 오는 모든 방. MapsRush 의 표에 있는 방과, 방 자료에 손으로 적은 방(길게 늘린 방)을 함께 본다.
func _rooms() -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in RouteData.every_place():
		var rid: String = str(r.get("id", ""))
		for seg in MapData.segment_count(rid):
			if not (MapData.room(rid, seg).get("rush", []) as Array).is_empty() and not out.has("%s:%d" % [rid, seg]):
				out.append("%s:%d" % [rid, seg])
	return out

func _bad(what: String) -> void:
	fails += 1
	print("[RUSH] FAIL ", what)

func _room(rid: String, seg: int, rows: Array) -> void:
	GameState.start_main_game()
	GameState.rival_lock_beat4_shown = true
	GameState.rival_lock_beat5_shown = true
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.player_level = 99
	var route: Dictionary = {"id": rid}
	for r: Dictionary in RouteData.every_place():
		if str(r.get("id", "")) == rid:
			route = r
	GameState.current_stage = int(route.get("min_stage", (route.get("available_stages", [0]) as Array)[0]))
	GameState.record_route_choice(route, "")
	GameState.current_segment = seg
	stage = (load("res://scenes/stage.tscn") as PackedScene).instantiate() as Stage
	add_child(stage)
	await _ticks(40)
	for row: Dictionary in rows:
		if row.has("door"):                      # 줄을 타고 내려오지 않는다. tools/RuleSmoke.gd 의 door_rush 가 본다
			continue
		await _group("%s:%d" % [rid.trim_prefix("route_"), seg], row)
	stage.queue_free()
	await _ticks(4)

func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _foes() -> Array:
	return get_tree().get_nodes_in_group("enemy").filter(func(e: Node) -> bool: return e is Enemy and stage.is_ancestor_of(e))

func _came() -> Array:
	return _foes().filter(func(e: Node) -> bool: return e.has_meta("rush"))

# 그 자리 가까이에 있는 것들의 이름.
func _near(at: Vector2) -> String:
	var out: PackedStringArray = []
	for n in stage.find_children("*", "Node2D", true, false):
		var s: Script = n.get_script() as Script
		var d: Vector2 = (n as Node2D).global_position - at
		if s != null and absf(d.x) < 90.0 and absf(d.y) < 170.0 and not n is Enemy and str(s.get_global_name()) != "":
			var name: String = "%s%s(%d,%d)" % [OURS if n.get("ours") == true or (n is CutLoad and (n as CutLoad).who == CutLoad.Who.OURS) else "", s.get_global_name(), int(d.x), int(d.y)]
			if not out.has(name):
				out.append(name)
	return " ".join(out.slice(0, 8))

func _group(room: String, row: Dictionary) -> void:
	groups += 1
	var p: Player = stage.player as Player
	p.set_physics_process(false)
	p.invuln = 9999.0
	var at: float = stage._world_size.x * 0.5
	if row.has("x"):
		at = float(row["x"]) + 6.0 * signf(float(row["x"]) - stage.PLAYER_START.x)
	if row.has("wave"):
		stage.rush._lines.clear()                # 적을 치우면 다음 무리나 다음 웨이브가 바로 온다. 그들까지 섞이지 않게 먼저 비운다
	for e: Enemy in _foes():                    # 앞의 무리와 먼저 서 있던 적은 치운다. 여기서는 새로 온 무리만 본다
		e.remove_from_group("enemy")
		e.queue_free()
	await _ticks(2)
	p.global_position = Vector2(at, MapData.floor_top(stage._map_data, at))
	if row.has("y"):                             # 세로 방에서는 떼가 오는 지붕에 올라서 있는다
		p.global_position = Vector2(float(row["at"]), float(row["y"]) - 14.0)
		stage.camera.reset_smoothing()
	var name: String = "%s %s" % [room, "x%d" % int(row["x"]) if row.has("x") else ("y%d" % int(row["y"]) if row.has("y") else "웨이브 %d" % (int(row["wave"]) + 1))]
	if row.has("wave"):
		stage.rush._drop(row)
	var men: Array = []                         # [적, 내려선 틱, 죽은 틱, 마지막 자리, 곁에 있던 것, 자폭병인가]
	var want: int = Difficulty.crew(row["men"]).size()
	var late: int = want - (row["men"] as Array).size()      # 늦어도 되는 사람의 수
	var t: int = -1
	while t < WATCH - 1 or (late > 0 and t < LATE and (men.size() < want or men.any(func(m: Array) -> bool: return int(m[1]) < 0 and int(m[2]) < 0))):
		t += 1
		await get_tree().physics_frame
		if stage.gimmicks._defense_core != null:
			stage.gimmicks._defense_core._hp = 99.0    # 지켜야 할 코어가 무너지면 방이 끝나 버린다
		for e: Enemy in _came():
			if not men.any(func(m: Array) -> bool: return m[0] == e):
				men.append([e, -1, -1, e.global_position, "", e.behavior.id == "bomber"])
		for m: Array in men:
			if not is_instance_valid(m[0]) or (m[0] as Enemy).dead:
				if int(m[2]) < 0:
					m[2] = t
					m[4] = _near(m[3])
				continue
			m[3] = (m[0] as Enemy).global_position
			if int(m[1]) < 0 and (m[0] as Enemy).is_on_floor():
				m[1] = t
	came += men.size()
	if men.size() != want:
		_bad("%s: %d명이 와야 하는데 %d명이 왔다" % [name, want, men.size()])
	for m: Array in men:
		var foot: Vector2 = m[3]
		if int(m[2]) >= 0 and (OURS in str(m[4]) or (bool(m[5]) and foot.distance_to(p.global_position) < 120.0)):
			continue                                # 요원 앞까지 온 자폭병은 할 일을 하고 터진 것이다
		if int(m[2]) >= 0 and men.any(func(b: Array) -> bool: return bool(b[5]) and absi(int(b[2]) - int(m[2])) <= 1 and (b[3] as Vector2).distance_to(foot) < 200.0):
			continue                                # 곁에서 터진 자폭병에 말려든 것이다. 함정이 아니라 요원 앞에서 벌어진 일이다
		if int(m[2]) >= 0 and int(m[1]) >= 0:
			lost += 1
			print("[RUSH] %s: (%d,%d)에서 요원을 쫓다가 %d틱에 함정에 죽었다. 곁에 있던 것: %s" % [name, int(foot.x), int(foot.y), int(m[2]), m[4]])
		elif int(m[2]) >= 0:
			_bad("%s: (%d,%d)에서 줄에 매달린 채 %d틱에 저절로 죽었다. 곁에 있던 것: %s" % [name, int(foot.x), int(foot.y), int(m[2]), m[4]])
		elif int(m[1]) >= LAND_BY and late > 0:
			late -= 1
		elif int(m[1]) < 0 or int(m[1]) > LAND_BY:
			_bad("%s: (%d,%d)의 경비가 %d틱에 내려섰다" % [name, int(foot.x), int(foot.y), int(m[1])])
		elif (m[0] as Enemy).swarm:
			var e: Enemy = m[0]
			e.take_damage(1, 1)
			if not e.dead:
				_bad("%s: 가벼운 차림의 경비가 한 발에 쓰러지지 않는다" % name)
