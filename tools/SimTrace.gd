extends Node

# 동작 궤적 기록 하니스(2026-12-22 신설) · 리팩토링이 플레이를 한 치도 안 바꿨음을 증명한다.
# 전 맵을 같은 난수와 고정 프레임으로 띄우고 BotDriver 가 실제 입력으로 플레이하는 동안, 요원, 적, 탄, 보스,
# 점수의 상태를 일정 간격으로 텍스트에 적는다. 코드를 옮기기 전과 후의 파일이 같아야 통과다.
#
# 실행: python tools/map_shots.py trace <출력 폴더> [--only route_a] 그리고 python tools/map_shots.py tracediff <이전> <이후>
# 환경 변수: TRACE_OUT, TRACE_ONLY, TRACE_SHARD(0/4), TRACE_FRAMES(기본 900 = 15초), TRACE_EVERY(기본 6)
#   TRACE_SOLID=1 이면 궤적을 적는 대신 움직이는 것이 벽과 발판을 뚫는 틱을 센다(tools/SolidWatch.gd)
#   TRACE_STILL=1 이면 요원이 들어온 자리에 가만히 서 있는다
#   TRACE_FILM=<폴더> 이면 창으로 띄워 방을 지나가는 모습을 TRACE_EVERY 프레임마다 남긴다(python tools/map_shots.py film).
#     체력과 레벨과 스킬은 그 방에 처음 온 사람만큼만 주고, 쓰러질 것 같으면 채운다
#   TRACE_OFF=<프레임> 이면 그때 요원을 달리는 열차의 꼬리 뒤로 떨어뜨린다. 열차가 있는 방에서만 쓴다
#   TRACE_PASSED=route_a,route_b 이면 그 방들을 지나온 판으로 친다. 되짚어 나가는 길의 방이 이것으로 정해진다(MapsHome)

const STAGE_SCENE: String = "res://scenes/stage.tscn"
const SEED: int = 20261222
const HP_POOL: int = 30

var _out: String = "user://sim_trace"
var _frames: int = 900
var _every: int = 6

func _ready() -> void:
	if OS.get_environment("SHOT_TOUCH") == "1":
		OrientationGuard.set("_touch_cached", 1)   # 폰에서 보이는 대로 찍는다(MapShots 와 같다)
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = 1000   # 모든 노드가 움직인 뒤에 적는다
	if OS.get_environment("TRACE_OUT") != "":
		_out = OS.get_environment("TRACE_OUT")
	if OS.get_environment("TRACE_FRAMES") != "":
		_frames = int(OS.get_environment("TRACE_FRAMES"))
	if OS.get_environment("TRACE_EVERY") != "":
		_every = maxi(1, int(OS.get_environment("TRACE_EVERY")))
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()

func _run() -> void:
	var only: PackedStringArray = PackedStringArray()
	if OS.get_environment("TRACE_ONLY") != "":
		only = OS.get_environment("TRACE_ONLY").split(",")
	var shard: PackedStringArray = OS.get_environment("TRACE_SHARD").split("/")
	var si: int = 0
	var sn: int = 1
	if shard.size() == 2:
		si = int(shard[0])
		sn = maxi(1, int(shard[1]))
	var k: int = 0
	for r in RouteData.every_place():
		var route: Dictionary = r
		var rid: String = str(route.get("id", ""))
		for seg in MapData.segment_count(rid):
			if only.size() > 0 and not only.has(rid) and not only.has("%s:%d" % [rid, seg]):
				continue
			if k % sn == si:
				await _trace(route, rid, seg)
				if not is_inside_tree():
					return                       # 게임이 다른 화면으로 넘어가며 이 장면을 치웠다. 마무리는 _exit_tree 가 했다
			k += 1
	_done = true
	print("[TRACE] DONE")
	get_tree().quit()

# 임무에 실패하면 게임이 결과 화면으로 넘어가면서 이 장면을 치운다. 그때까지 센 것을 적고 끝낸다. 남은 방은 재지 못한다.
var _told: Callable = Callable()
var _done: bool = false

func _exit_tree() -> void:
	if _done:
		return
	if _told.is_valid():
		_told.call()
	print("[TRACE] LEFT")
	print("[TRACE] DONE")
	get_tree().quit()

func _stage_index_for(route: Dictionary) -> int:
	for s in 15:
		if RouteData._stage_in_range(route, s):
			return s
	return 1

func _trace(route: Dictionary, rid: String, seg: int) -> void:
	GameState.start_main_game()
	HeldPlan.from_env(_stage_index_for(route))
	GameState._habits = PlaystyleProfile.new()      # 앞 방에서 싸운 버릇을 봇이 읽지 않게 한다. 방의 차례만 달라져도 기록이 어긋났다(2026-12-26)
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.current_stage = _stage_index_for(route)
	for been in OS.get_environment("TRACE_PASSED").split(",", false):
		GameState.route_history.append(been)
	GameState.record_route_choice(route, "")
	GameState.current_segment = seg
	GameState.bot_headless = true   # 방 체인 씬 전환 생략
	GameState.level = Difficulty.STORY if OS.get_environment("TRACE_STORY") == "1" else Difficulty.FIELD
	for pair in [["fire_boost", 1], ["multishot", 1], ["explosive", 1], ["dash", 1], ["double_jump", 1]]:
		GameState.skills[str((pair as Array)[0])] = int((pair as Array)[1])
	GameState.player_level = 99
	GameState.player_max_hp = HP_POOL
	GameState.player_hp = HP_POOL
	var film: String = OS.get_environment("TRACE_FILM")
	if film != "":
		film = "%s/%s_%d" % [film, rid, seg]
		# 이 도구는 세계가 멈춰도 돈다. 하트가 잠기는 장면이 열리면 요원이 그 뒤에서 계속 움직이는 필름이 되므로 이미 본 것으로 둔다.
		GameState.rival_lock_beat4_shown = true
		GameState.rival_lock_beat5_shown = true
		_as_newcomer(film)
	seed(SEED)
	if OS.get_environment("TRACE_SOLID") == "1":
		print("[ROOM] %s:%d" % [rid, seg])
	var stage: Node = (load(STAGE_SCENE) as PackedScene).instantiate()
	add_child(stage)
	var solid: RefCounted = (load("res://tools/SolidWatch.gd") as GDScript).new() if OS.get_environment("TRACE_SOLID") == "1" else null
	# 스쳐 지나가던 둘이 요원을 알아채고 멈칫하는 동안(20틱)에는 겹쳐 설 수 있다. 곧 서로 비켜서므로 그보다 긴 것만 적는다
	_told = Callable() if solid == null else Callable(solid, "tell").bind("%s:%d" % [rid, seg], 24)
	var bot := BotDriver.new()
	bot.setup(stage)
	if OS.get_environment("TRACE_STILL") != "1":
		add_child(bot)
	var lines: PackedStringArray = PackedStringArray()
	for f in _frames:
		await get_tree().physics_frame
		if not is_instance_valid(stage) or not stage.is_inside_tree():
			lines.append("f%d STAGE GONE" % f)
			break
		GameState.player_xp = 0
		if film != "":
			if OS.get_environment("TRACE_OFF") == str(f) and get_tree().get_first_node_in_group("cut_train") != null:
				(stage.get("player") as Node2D).global_position = Vector2(float(get_tree().get_first_node_in_group("cut_train").call("tail")) - 90.0, 590.0)
			if GameState.player_hp <= 1:
				GameState.player_hp = GameState.player_max_hp
			if f % _every == 0:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s/%05d.jpg" % [film, f], 0.92)
			if bool(stage.get("goal_reached")) and f > 90 and _left(f):
				break
			continue
		if GameState.player_hp < HP_POOL:
			lines.append("f%d HIT %d" % [f, HP_POOL - GameState.player_hp])
			GameState.player_hp = HP_POOL
		if solid != null:
			solid.call("look", stage, f)
		elif f % _every == 0:
			lines.append(_snapshot(f))
		if bool(stage.get("goal_reached")):
			lines.append("f%d GOAL" % f)
			break
	bot.stop()
	bot.queue_free()
	if film != "":
		await _clear(stage)
		return
	if solid != null:
		_told.call()
		await _clear(stage)
		return
	var fa: FileAccess = FileAccess.open("%s/%s_s%d.txt" % [_out, rid, seg], FileAccess.WRITE)
	if fa != null:
		fa.store_string("\n".join(lines))
		fa.close()
	else:
		print("[TRACE] FAIL open ", rid)
	await _clear(stage)

# 그 방에 처음 온 사람만큼만 준다. 레벨 99 의 화면은 아무도 보지 않는다.
func _as_newcomer(film: String) -> void:
	DirAccess.make_dir_recursive_absolute(film)
	(get_node("/root/DebugOverlay").get("_layer") as CanvasLayer).visible = false
	var at: int = GameState.current_stage
	GameState.player_level = 1 + at
	GameState.player_max_hp = 3 + (1 if at > 5 else 0)
	GameState.player_hp = GameState.player_max_hp
	var k: int = 0
	for id: String in ["fire_boost", "multishot", "explosive"]:
		GameState.skills[id] = 1 if k * 3 < at else 0
		k += 1
	_gone_at = -1

var _gone_at: int = -1

# 문에 닿은 뒤로 1.5초를 더 찍는다. 출구로 들어가는 모습까지 본다.
func _left(f: int) -> bool:
	if _gone_at < 0:
		_gone_at = f
	return f - _gone_at > 90

func _clear(stage: Node) -> void:
	GameState.bot_headless = false
	if not is_inside_tree():
		return
	get_tree().paused = false
	Engine.time_scale = 1.0
	GameState.restrict_combat_input = false
	if is_instance_valid(stage):
		stage.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame

func _v(p: Vector2) -> String:
	return "%.2f,%.2f" % [p.x, p.y]

func _snapshot(f: int) -> String:
	var parts: PackedStringArray = PackedStringArray()
	parts.append("f%d ts%.2f kills%d score%d" % [f, Engine.time_scale, GameState.kills_total, GameState.score])
	var p: Node = get_tree().get_first_node_in_group("player")
	if p is Node2D:
		parts.append("P(%s v%s)" % [_v((p as Node2D).global_position), _v(p.get("velocity") as Vector2)])
	for e in get_tree().get_nodes_in_group("enemy"):
		if not (e is Node2D) or (e as Node).is_queued_for_deletion():
			continue
		var n: Node2D = e as Node2D
		var vel: Variant = n.get("velocity")
		parts.append("E%s(%s v%s hp%s d%s)" % [str(n.get("enemy_type")), _v(n.global_position),
			_v(vel as Vector2) if vel is Vector2 else "-", str(n.get("hp")), str(n.get("dead"))])
	# 탄, 폭탄, 미사일, 오브처럼 스테이지에 붙는 움직이는 것 전부(스크립트 이름과 자리).
	var movers: Dictionary = {}
	for c in get_tree().get_nodes_in_group("trace_extra") + _stage_children():
		if not (c is Area2D or c is RigidBody2D):
			continue
		var key: String = _script_name(c as Node)
		if not movers.has(key):
			movers[key] = []   # PackedStringArray 는 값 타입이라 사전에서 꺼내 append 하면 복사본만 자란다
		(movers[key] as Array).append(_v((c as Node2D).global_position))
	var keys: Array = movers.keys()
	keys.sort()
	for k in keys:
		parts.append("%s[%s]" % [str(k), " ".join(PackedStringArray(movers[k] as Array))])
	return " | ".join(parts)

func _stage_children() -> Array:
	var st: Node = get_tree().get_first_node_in_group("stage")
	return st.get_children() if st != null else []

func _script_name(n: Node) -> String:
	var s: Script = n.get_script() as Script
	if s == null:
		return n.get_class()
	var path: String = s.resource_path
	return path.get_file().get_basename() if path != "" else n.get_class() + "+inner"
