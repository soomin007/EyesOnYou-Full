extends Node

# 동작 궤적 기록 하니스(2026-12-22 신설) · 리팩토링이 플레이를 한 치도 안 바꿨음을 증명한다.
# 전 맵을 같은 난수와 고정 프레임으로 띄우고 BotDriver 가 실제 입력으로 플레이하는 동안, 요원, 적, 탄, 보스,
# 점수의 상태를 일정 간격으로 텍스트에 적는다. 코드를 옮기기 전과 후의 파일이 같아야 통과다.
#
# 실행: python tools/map_shots.py trace <출력 폴더> [--only route_a] 그리고 python tools/map_shots.py tracediff <이전> <이후>
# 환경 변수: TRACE_OUT, TRACE_ONLY, TRACE_SHARD(0/4), TRACE_FRAMES(기본 900 = 15초), TRACE_EVERY(기본 6)

const STAGE_SCENE: String = "res://scenes/stage.tscn"
const SEED: int = 20261222
const HP_POOL: int = 30

var _out: String = "user://sim_trace"
var _frames: int = 900
var _every: int = 6

func _ready() -> void:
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
	for r in RouteData.ALL_ROUTES:
		var route: Dictionary = r
		var rid: String = str(route.get("id", ""))
		for seg in MapData.segment_count(rid):
			if only.size() > 0 and not only.has(rid) and not only.has("%s:%d" % [rid, seg]):
				continue
			if k % sn == si:
				await _trace(route, rid, seg)
			k += 1
	print("[TRACE] DONE")
	get_tree().quit()

func _stage_index_for(route: Dictionary) -> int:
	for s in 15:
		if RouteData._stage_in_range(route, s):
			return s
	return 1

func _trace(route: Dictionary, rid: String, seg: int) -> void:
	GameState.start_main_game()
	GameState.seen_enemies = ["patrol", "sniper", "drone", "bomber", "shield", "jammer", "elite", "caller"]
	GameState.current_stage = _stage_index_for(route)
	GameState.record_route_choice(route, "")
	GameState.current_segment = seg
	GameState.bot_headless = true   # 방 체인 씬 전환 생략
	for pair in [["fire_boost", 1], ["multishot", 1], ["explosive", 1], ["dash", 1], ["double_jump", 1]]:
		GameState.skills[str((pair as Array)[0])] = int((pair as Array)[1])
	GameState.player_level = 99
	GameState.player_max_hp = HP_POOL
	GameState.player_hp = HP_POOL
	seed(SEED)
	var stage: Node = (load(STAGE_SCENE) as PackedScene).instantiate()
	add_child(stage)
	var bot := BotDriver.new()
	bot.setup(stage)
	add_child(bot)
	var lines: PackedStringArray = PackedStringArray()
	for f in _frames:
		await get_tree().physics_frame
		if not is_instance_valid(stage) or not stage.is_inside_tree():
			lines.append("f%d STAGE GONE" % f)
			break
		GameState.player_xp = 0
		if GameState.player_hp < HP_POOL:
			lines.append("f%d HIT %d" % [f, HP_POOL - GameState.player_hp])
			GameState.player_hp = HP_POOL
		if f % _every == 0:
			lines.append(_snapshot(f))
		if bool(stage.get("goal_reached")):
			lines.append("f%d GOAL" % f)
			break
	bot.stop()
	bot.queue_free()
	var fa: FileAccess = FileAccess.open("%s/%s_s%d.txt" % [_out, rid, seg], FileAccess.WRITE)
	if fa != null:
		fa.store_string("\n".join(lines))
		fa.close()
	else:
		print("[TRACE] FAIL open ", rid)
	GameState.bot_headless = false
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
