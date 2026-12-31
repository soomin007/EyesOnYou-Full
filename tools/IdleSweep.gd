extends Node

# 요원을 보고도 서 있기만 하는 적이 있는 자리를 찾는다. 방마다 발판 위와 떼가 오는 바닥에 요원을 가만히 세워 두고 지켜본다.
#   python tools/hidden_desktop.py --timeout 290 -- --headless --fixed-fps 60 --path . tools/idle_sweep.tscn
# IDLE_ONLY=back_alley:0 처럼 고르면 그 방만, IDLE_PART=0/5 는 나눠서 볼 때의 몫, IDLE_LOG=1 이면 모든 자리를 적는다.
# IDLE_LOG=2 이면 가까운 적의 자리와 하는 일을 반 초마다 적는다. IDLE_AT=4397:487 이면 그 자리만 본다. IDLE_FILM=<폴더> 를 함께 적고 --headless 를 빼면 4틱마다 화면을 저장한다.
#
# 적이 요원을 알아채고 화면 안에 가까이 있는데 아무도 공격하지 않는 시간을 잰다. 4초를 넘으면 그 자리를 적는다.
# 2026-12-31 사용자가 첫 방의 트럭 지붕에서 "이 상태인데 얘네 왜 공격을 안 하지?" 하고 물은 데서 나왔다. 발판이 41px 높아서 경비 셋이 바라보기만 했다.
# 어두운 방과 보스의 방은 규칙이 따로 있어서 보지 않는다.

const WARM: int = 240                    # 떼가 내려와서 자리를 잡을 때까지
const WATCH: int = 600
const LONG_QUIET: float = 4.0            # 이보다 오래 아무도 공격하지 않으면 적는다
const NEAR: float = 520.0                # 이보다 먼 적은 다가오는 중일 수 있어 치지 않는다

var spots: int = 0
var bad: int = 0
var worst: Array = []
var stage: Stage = null

func _ready() -> void:
	GameState.persist_blocked = true
	GameState.title_passed = true
	var only: String = OS.get_environment("IDLE_ONLY")
	var part: PackedStringArray = (OS.get_environment("IDLE_PART") if OS.get_environment("IDLE_PART") != "" else "0/1").split("/")
	var n: int = 0
	for r: Dictionary in RouteData.every_place():
		var rid: String = str(r.get("id", ""))
		for seg in MapData.segment_count(rid):
			var data: Dictionary = MapData.room(rid, seg)
			if data.has("night") or data.has("boss") or str(data.get("camera_mode", "")) == "FIXED" or rid in ["route_hidden", "route_dock"]:
				continue
			var at: PackedStringArray = OS.get_environment("IDLE_AT").split(":")
			for spot: Vector2 in (_spots(data) if at.size() < 2 else [Vector2(float(at[0]), float(at[1]))] as Array[Vector2]):
				n += 1
				if (only != "" and not only.split(",").has("%s:%d" % [rid.trim_prefix("route_"), seg])) or n % int(part[1]) != int(part[0]):
					continue
				await _stand(r, seg, spot)
	print("[IDLE] 자리 %d곳 가운데 %d곳에서 %.0f초 넘게 아무도 공격하지 않았다" % [spots, bad, LONG_QUIET])
	get_tree().quit()

# 요원을 세울 자리. 적이나 떼가 오는 자리에서 가까운 발판의 양쪽 끝과, 떼를 부르는 선의 바닥이다.
func _spots(data: Dictionary) -> Array[Vector2]:
	var foes: Array[Vector2] = []
	for kind: String in data.get("enemies", {}):
		if kind in ["patrol", "shield", "bomber"]:
			for one: Variant in (data["enemies"] as Dictionary)[kind]:
				foes.append(MapData.enemy_pos(one))
	var out: Array[Vector2] = []
	for row: Dictionary in data.get("rush", []):
		for m: Variant in row["men"]:
			var x: float = float((m as Dictionary)["x"]) if m is Dictionary else float(m)
			foes.append(Vector2(x, float(row.get("y", MapData.floor_top(data, x)))))
		if row.has("x") and not row.has("door"):      # 닫힌 문의 자리에는 설 수 없다
			out.append(Vector2(float(row["x"]) + 20.0, MapData.floor_top(data, float(row["x"]) + 20.0)))
	for p: Dictionary in data.get("platforms", []):
		var at: Vector2 = p["pos"]
		if p.has("move") or p.has("path") or not foes.any(func(f: Vector2) -> bool: return absf(f.x - at.x) < 420.0 and absf(f.y - at.y) < 200.0):
			continue
		var half: float = maxf(0.0, float(p.get("w", 220.0)) * 0.5 - 26.0)
		for side: float in ([-half, half] if half > 40.0 else [0.0]):
			out.append(Vector2(at.x + side, at.y - 14.0))
	return out

func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _stand(route: Dictionary, seg: int, at: Vector2) -> void:
	spots += 1
	GameState.start_main_game()
	GameState.rival_lock_beat4_shown = true
	GameState.rival_lock_beat5_shown = true
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.player_level = 99
	GameState.current_stage = int(route.get("min_stage", (route.get("available_stages", [0]) as Array)[0]))
	GameState.record_route_choice(route, "")
	GameState.current_segment = seg
	stage = (load("res://scenes/stage.tscn") as PackedScene).instantiate() as Stage
	add_child(stage)
	await _ticks(10)
	stage.set("death_transition_enabled", false)
	# 멀리 있는 떼까지 한꺼번에 오면 실제로는 볼 수 없는 장면이 된다. 이 자리에 이르렀을 때 막 왔을 무리만 남긴다.
	stage.rush._lines = stage.rush._lines.filter(func(row: Dictionary) -> bool:
		if row.has("wave"):
			return true
		var line: float = float(row.get("x", row.get("y", 0.0)))
		return absf(line - (at.x if row.has("x") else at.y)) < 460.0)
	for e in get_tree().get_nodes_in_group("enemy"):
		if absf((e as Node2D).global_position.x - at.x) > 900.0:
			e.queue_free()
	var p := stage.player as Player
	p.invuln = 9999.0
	p.global_position = at
	p.velocity = Vector2.ZERO
	stage.camera.reset_smoothing()
	var quiet: int = 0
	var most: int = 0
	var seen: String = ""
	for t in WARM + WATCH:
		await get_tree().physics_frame
		if not is_instance_valid(p) or stage.goal_reached:
			break
		p.invuln = 9999.0
		if stage.gimmicks._defense_core != null and is_instance_valid(stage.gimmicks._defense_core):
			stage.gimmicks._defense_core._hp = 99.0
		if get_tree().paused:
			get_tree().paused = false
		if OS.get_environment("IDLE_FILM") != "" and t % 4 == 0:
			get_viewport().get_texture().get_image().save_png("%s/f%05d.png" % [OS.get_environment("IDLE_FILM"), t / 4])
		if t < WARM:
			continue
		var near: Array[Enemy] = []
		var busy: bool = get_tree().get_nodes_in_group("enemy_bullet").any(func(b: Node) -> bool: return absf((b as Node2D).global_position.x - p.global_position.x) < NEAR)
		for n in get_tree().get_nodes_in_group("enemy"):
			var e := n as Enemy
			if e == null or e.dead or not e.behavior.wakes or not e.on_screen() or absf(e.global_position.x - p.global_position.x) > NEAR:
				continue
			if e.behavior.turn() != EnemyBehavior.Turn.NONE or e.behavior.is_telegraphing():
				busy = true
			if e.senses.mood == EnemySenses.Mood.ENGAGED and e.senses.sees:
				near.append(e)
		quiet = 0 if busy or near.is_empty() else quiet + 1
		if OS.get_environment("IDLE_LOG") == "2" and t % 30 == 0:
			for e: Enemy in near:
				var b: Object = e.behavior
				print("[IDLE] t %.1f %s (%d,%d) vx %d 상태 %s 웅크림 %s 갈 데 %s" % [float(t) / 60.0, e.behavior.id, int(e.global_position.x), int(e.global_position.y), int(e.velocity.x), str(b.get("state")), str(b.get("crouching")), str((b.get("leap") as EnemyLeap)._to) if b.get("leap") != null else "-"])
		if quiet > most:
			most = quiet
			if quiet % 30 == 0:
				var names: PackedStringArray = []
				for e: Enemy in near:
					names.append("%s%s%s%s(%d,%d)%s" % [e.behavior.id, "/조준병" if e.ace else "", "/제자리" if e.post else "", "/떼" if e.swarm else "", int(e.global_position.x - p.global_position.x), int(e.global_position.y - p.global_position.y), "" if absf(e.velocity.x) < 5.0 else "걸음"])
				seen = " ".join(names)
	var secs: float = float(most) / 60.0
	if secs >= LONG_QUIET:
		bad += 1
	if secs >= LONG_QUIET or OS.get_environment("IDLE_LOG") == "1":
		print("[IDLE] %s:%d (%d,%d) %.1f초 %s" % [str(route["id"]).trim_prefix("route_"), seg, int(at.x), int(at.y), secs, seen])
	stage.queue_free()
	await _ticks(4)
