extends Node

# 재미 진단 하니스 · 방 하나를 성격이 다른 봇 셋으로 끝까지 플레이해 그 방이 플레이어에게 무엇을 요구하는지 잰다.
#   runner  싸우지 않고 골까지 달린다. 거의 안 맞고 지나가면 그 방은 아무것도 요구하지 않는 방이다.
#   camper  적이 사거리에 들어오면 멈춰 서서 쏘기만 한다. 피하지 않는데도 안 맞으면 멀리서 갈기면 되는 방이다.
#   fighter 평소의 BotDriver. 피하고 쫓으며 싸운다.
#   idle    들어온 자리에 서서 아무것도 하지 않는다(20초). 이때 죽는 적은 요원과 상관없이 저 혼자 죽은 것이다. FUN_STYLES 에 적을 때만 돈다.
# 재는 것은 난이도가 아니라 구조다. 재미의 판정은 사람이 한다(2026-09-11 사용자 결정).
#
# 실행: python tools/fun_probe.py run <출력 폴더> [--only route_a,route_b:1] [--styles runner,camper] [--seeds 2]
# 환경 변수: FUN_OUT, FUN_ONLY, FUN_SHARD(0/7), FUN_STYLES, FUN_SEEDS
# FUN_FILM 에 폴더를 주면 플레이하는 동안의 화면을 일정한 간격으로 찍는다(FUN_FILM_AT=처음,끝,간격, 단위는 프레임).
# 봇이 어떻게 싸우는지 숫자로 모자랄 때 눈으로 본다. python tools/fun_probe.py film 이 이 기능을 쓴다.
# FUN_START=x,y 이면 요원을 그 자리에 세우고 시작한다. 봇이 못 오르는 세로 방의 위층을 볼 때 쓴다.
# FUN_BUILDS 에 막 다섯의 기술을 JSON 으로 주면 BUILDS 대신 쓴다([{"fire_boost":1}, …]). 기술의 세기를 고치기 전과 후를 나란히 잴 때 쓴다.
# FUN_PLAYS=1 이면 한 번 완주한 사람의 판으로 돌린다(run --plays 1). 완주한 횟수가 홀수이면 거짓 표시가 다른 자리에 선다.
# FUN_HITS=1 이면 적이 장치에 죽을 때마다 때와 자리와 장치를, 맞을 때마다 자리와 때린 스크립트를, 유탄이 날아올 때마다 떨어질 자리를, 매복이 터질 때마다 앞에 남은
# 적의 수를, 수색 빔이 요원을 지나갈 때마다 숨어 있었는지를, 저격수마다 겨누고 쏜 횟수를, 엄폐물이 몇 초에 부서졌는지를
# 적는다(run --hits). 피해가 튀는 방에서 무엇이 때리는지, 유탄병과 저격수가 놓인 자리에서 정말 일을 하는지, 매복이 싸움과
# 겹치는지, 빔을 방마다 몇 번 만나는지, 숨을 자리가 싸움이 끝날 때까지 남는지 본다.

const STAGE_SCENE: String = "res://scenes/stage.tscn"
const SEED: int = 20261223
const HP_POOL: int = 60
const LIMIT_S: float = 120.0       # 웨이브 여섯 개짜리 방이 70초를 넘긴다
const START_SLIP: int = 13           # 시드 하나마다 봇이 늦게 나서는 프레임
const WALL_LIMIT_MS: int = 25000   # 실제 시간이 이만큼 걸리면 SLOW 로 끊는다. 적이나 탄이 끝없이 쌓이는 방을 찾아낸다
const SKIP: Array = ["route_lab", "route_core_recovery", "route_hidden"]   # 보스전은 전용 감사가 있고, 숨은 방에는 적이 없다
const SCREEN_X: float = 640.0

# 막마다 플레이어가 들고 있을 만한 기술(풀런에서 고르는 개수에 맞춘 중간값).
const BUILDS: Array = [
	{"dash": 1, "double_jump": 1},
	{"dash": 1, "double_jump": 1, "fire_boost": 1, "multishot": 1},
	{"dash": 1, "double_jump": 1, "fire_boost": 2, "multishot": 1, "explosive": 1},
	{"dash": 2, "double_jump": 1, "fire_boost": 2, "multishot": 2, "explosive": 1, "glide": 1},
	{"dash": 2, "double_jump": 1, "fire_boost": 3, "multishot": 3, "explosive": 2, "glide": 2},
]

var _builds: Array = BUILDS
var _pool: int = HP_POOL
var _rows: PackedStringArray = PackedStringArray()
var _film: String = ""
var _clean: bool = false   # 소개용 사진. 디버그 표시와 효과음 자막을 감추고 레벨을 막에 맞춘다
var _hits: bool = OS.get_environment("FUN_HITS") != ""
var _film_at: PackedInt32Array = PackedInt32Array([0, 600, 20])
var _pull: int = int(OS.get_environment("FUN_PULL"))   # 필름의 이 프레임에 관문의 레버를 당긴 것으로 친다. 불이 꺼지는 방을 찍을 때 쓴다

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	process_mode = Node.PROCESS_MODE_ALWAYS
	# 코어가 뚫리면 게임이 사망 장면으로 바꾼다. 이 노드가 현재 장면이면 함께 지워져 측정이 끝나지 않으므로 미리 떼어 둔다.
	get_tree().current_scene = null
	_run.call_deferred()

func _run() -> void:
	var only: PackedStringArray = PackedStringArray()
	if OS.get_environment("FUN_ONLY") != "":
		only = OS.get_environment("FUN_ONLY").split(",")
	var styles: PackedStringArray = PackedStringArray(["runner", "camper", "fighter"])
	if OS.get_environment("FUN_STYLES") != "":
		styles = OS.get_environment("FUN_STYLES").split(",")
	if OS.get_environment("FUN_BUILDS") != "":
		_builds = JSON.parse_string(OS.get_environment("FUN_BUILDS"))
	_film = OS.get_environment("FUN_FILM")
	if _film != "":
		# 게임은 화면비를 지키지만, 필름은 창을 넓히면(film --size 1600x720) 그만큼 더 보이게 찍는다.
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		_pool = 5   # 하트 예순 개가 화면 위를 덮어 천장의 장치가 보이지 않는다
		GameState.sfx_captions = true   # 필름에는 소리가 없다. 소리로 먼저 오는 예고를 글로 남긴다
		_clean = OS.get_environment("FUN_CLEAN") == "1"
		if _clean:
			GameState.sfx_captions = false
			(get_node("/root/DebugOverlay").get("_layer") as CanvasLayer).visible = false
	if OS.get_environment("FUN_FILM_AT") != "":
		for i in 3:
			_film_at[i] = int(OS.get_environment("FUN_FILM_AT").get_slice(",", i))
	var seeds: int = maxi(1, int(OS.get_environment("FUN_SEEDS")))
	var shard: PackedStringArray = OS.get_environment("FUN_SHARD").split("/")
	var si: int = 0
	var sn: int = 1
	if shard.size() == 2:
		si = int(shard[0])
		sn = maxi(1, int(shard[1]))
	var k: int = 0
	for r in RouteData.ALL_ROUTES:
		var route: Dictionary = r
		var rid: String = str(route.get("id", ""))
		if SKIP.has(rid) and _film == "":      # 사진을 찍을 때는 적어 준 방이면 보스전도 찍는다
			continue
		for seg in MapData.segment_count(rid):
			if only.size() > 0 and not only.has(rid) and not only.has("%s:%d" % [rid, seg]):
				continue
			for st in styles:
				for sd in seeds:
					if k % sn == si:
						await _play(route, rid, seg, st, sd)
					k += 1
	print("[FUN] DONE")
	get_tree().quit()

# 방 하나가 끝날 때마다 바로 적는다. 중간에 멈춰도 어디까지 갔는지 보인다.
func _save() -> void:
	var path: String = OS.get_environment("FUN_OUT")
	if path == "":
		return
	var fa: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if fa != null:
		fa.store_string("\n".join(_rows))
		fa.close()

func _stage_index_for(route: Dictionary) -> int:
	for s in 15:
		if RouteData._stage_in_range(route, s):
			return s
	return 1

func _play(route: Dictionary, rid: String, seg: int, style: String, sd: int) -> void:
	GameState.start_main_game()
	HeldPlan.from_env(_stage_index_for(route))
	GameState.playthrough_count = int(OS.get_environment("FUN_PLAYS"))
	# 플레이 습관은 판마다 새로 시작한다. 평소 봇은 이 기록을 읽어 적을 찾아가 잡을지 정하는데, 앞서 달리기 봇이 돈 판의 습관이
	# 남아서 "싸우지 않는 사람"을 흉내 내며 지나갔다. 같은 방이 7초에 0대가 되기도 하고 30초에 9대가 되기도 했다.
	GameState._habits = PlaystyleProfile.new()
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.current_stage = _stage_index_for(route)
	GameState.record_route_choice(route, "")
	GameState.current_segment = seg
	GameState.bot_headless = true
	# 라이벌이 하트를 잠그는 장면은 키를 눌러야 넘어간다. 봇은 못 넘기고 문 앞에 서 있게 되므로 이미 본 것으로 친다.
	GameState.rival_lock_beat4_shown = true
	GameState.rival_lock_beat5_shown = true
	var act: int = GameState.act_for_stage(GameState.current_stage)
	var build: Dictionary = _builds[clampi(act, 0, _builds.size() - 1)]
	for key in build:
		GameState.skills[str(key)] = int(build[key])
	GameState.player_level = 99 if not _clean else int([2, 6, 10, 13, 16][clampi(act, 0, 4)])
	# 막 4부터 라이벌이 하트를 한두 칸 잠근다. 그만큼 미리 늘려 두지 않으면 방에 들어서는 순간과 회복을 집는 순간에 체력이 깎여,
	# 맞지 않았는데도 막 4는 1대, 막 5는 2대를 맞은 것으로 세었다.
	GameState.player_max_hp = _pool
	GameState.player_max_hp += GameState.rival_locks_active()
	GameState.player_hp = _pool
	seed(SEED + sd * 7919)
	var stage: Node = (load(STAGE_SCENE) as PackedScene).instantiate()
	add_child(stage)
	var who: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if who != null and _hits:
		who.connect("damaged", _log_hit.bind("%s:%d %s" % [rid, seg, style]))
	var start: String = OS.get_environment("FUN_START")
	if who != null and start != "":
		who.global_position = Vector2(float(start.get_slice(",", 0)), float(start.get_slice(",", 1)))
	# 시드마다 봇이 조금씩 늦게 나선다. 방에는 우연이 거의 없어서, 이렇게 하지 않으면 시드 셋이 똑같은 판 하나를 세 번 센다.
	for i in sd * START_SLIP:
		await get_tree().physics_frame
	var bot := BotDriver.new()
	bot.style = style if style != "fighter" else ""
	bot.setup(stage)
	if OS.get_environment("FUN_HUMAN") == "1":
		bot.falter(sd)
	if OS.get_environment("FUN_HAND") != "":
		(load("res://tools/BotHand.gd") as GDScript).new(OS.get_environment("FUN_HAND"), sd).call("take", bot)
	if style != "idle":
		add_child(bot)
	var kills0: int = GameState.kills_total
	var total: int = 0
	var frames: int = 0
	var dmg: int = 0
	var near: int = 0        # 화면 안에 살아 있는 적이 있던 프레임
	var threat: int = 0      # 적탄이 가까이 있거나 적이 공격을 예고하던 프레임
	var empty: int = 0       # 화면이 비어 있던 가장 긴 시간(프레임)
	var empty_now: int = 0
	var empty_from: Vector2 = Vector2.ZERO
	var empty_at: String = ""   # 그 시간이 시작하고 끝난 자리(가로 방은 x, 세로 방은 y)
	var tall: bool = str(MapData.get_layout(rid).get("world_type", "HORIZONTAL")).begins_with("VERTICAL")
	var spoken: Dictionary = {}   # 화면에 나온 말. VEIL 과 라이벌의 자막을 함께 센다
	var hush: int = 0             # 아무도 말하지 않은 가장 긴 시간(프레임)
	var hush_now: int = 0
	var shards: int = 0      # 얻은 회복 조각. 네 개가 체력 한 칸이므로 맞은 횟수에서 이만큼을 되찾는 셈이다
	var done: String = "TIME"
	var t0: int = Time.get_ticks_msec()
	var traps_set: int = _ambushes_left(stage)
	var beam: SweepBeam = (stage.get("gimmicks") as StageGimmicks)._sweep_beam_node
	var beam_gap: float = 0.0
	var snipers: Dictionary = {}   # 저격수마다 {처음 선 자리, 겨눈 횟수, 쏜 횟수}
	var covers: Dictionary = {}    # 부서지는 엄폐물의 노드 번호와 서 있는 x
	if _hits:
		for c in stage.get_children():
			if c is DestructibleCover:
				covers[c.get_instance_id()] = int((c as DestructibleCover).position.x)
	while frames < int((LIMIT_S if style != "idle" else 20.0) * 60.0):
		await get_tree().physics_frame
		hush_now += 1
		var box: Node = (stage.get("subtitles") as StageSubtitles)._talk
		if box != null and is_instance_valid(box):
			for c in box.get_children():
				if c is TalkLine and not spoken.has(c.get_instance_id()):
					spoken[c.get_instance_id()] = true
					hush_now = 0
		hush = maxi(hush, hush_now)
		frames += 1
		if _film != "" and frames == _pull:
			(stage.get("mid_gate") as StageMidGate)._open_mid_gate()
		if _film != "":
			if frames > _film_at[1]:
				break
			if frames >= _film_at[0] and (frames - _film_at[0]) % maxi(_film_at[2], 1) == 0:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s_%d_%s_%05d.png" % [_film, rid, seg, style, frames])
		if not is_instance_valid(stage) or not stage.is_inside_tree():
			done = "GONE"
			break
		if get_tree().current_scene != null:
			done = "LOST"
			break
		GameState.player_xp = 0
		shards += GameState.heal_shards
		GameState.heal_shards = 0
		if GameState.player_hp < _pool:
			dmg += _pool - GameState.player_hp
			GameState.player_hp = _pool
		if _film == "" and frames % 60 == 0 and Time.get_ticks_msec() - t0 > WALL_LIMIT_MS:   # 찍을 때는 그림을 저장하느라 느리다
			done = "SLOW"
			print("[FUN] SLOW %s:%d %s, 적 %d, 적탄 %d, 노드 %d" % [rid, seg, style,
				get_tree().get_node_count_in_group("enemy"), get_tree().get_node_count_in_group("enemy_bullet"), get_tree().get_node_count()])
			break
		var p: Node2D = get_tree().get_first_node_in_group("player") as Node2D
		if p == null:
			continue
		var seen: bool = false
		if _hits:
			_log_wits("%s:%d %s" % [rid, seg, style])
		var danger: bool = false
		var alive: int = 0
		for e in get_tree().get_nodes_in_group("enemy"):
			if not (e is Node2D) or (e as Node2D).get("dead") == true or (e as Node2D).get("harmless") == true:
				continue
			if _hits and e is Enemy and not e.has_meta("fun_env"):
				e.set_meta("fun_env", true)
				(e as Enemy).killed.connect(_log_env.bind(e, "%s:%d %s" % [rid, seg, style], frames, Engine.get_physics_frames()))
			alive += 1
			var d: Vector2 = (e as Node2D).global_position - p.global_position
			if absf(d.x) <= SCREEN_X and absf(d.y) <= 420.0:
				seen = true
				if e.has_method("veil_is_telegraphing") and bool(e.call("veil_is_telegraphing")) and d.length() < 620.0:
					danger = true
			if _hits and e is Enemy and (e as Enemy).behavior is SniperBehavior:
				_watch_sniper(e as Enemy, snipers)
			if _hits and e is Enemy and absf(d.x) <= SCREEN_X and absf(d.y) <= 360.0:
				_watch_life(e as Enemy, "%s:%d %s" % [rid, seg, style])
		for b in get_tree().get_nodes_in_group("enemy_bullet"):
			if b is Node2D and ((b as Node2D).global_position - p.global_position).length() < 320.0:
				danger = true
		for g in get_tree().get_nodes_in_group("enemy_grenade"):
			var spot: Vector2 = (g as EnemyGrenade).to
			if (spot - p.global_position).length() < 160.0:
				danger = true
			if _hits and not g.has_meta("fun_seen"):
				g.set_meta("fun_seen", true)
				print("[FUN] HIT %s:%d %s %d %d (던진 유탄)" % [rid, seg, style, int(spot.x), int(spot.y)])
		if _hits and _ambushes_left(stage) < traps_set:
			traps_set = _ambushes_left(stage)
			print("[FUN] HIT %s:%d %s %d %d (매복이 터짐, 화면 안에 남은 적 %d)" % [rid, seg, style, p.global_position.x, p.global_position.y, _in_view(p)])
		for id in covers.keys():
			var cover: DestructibleCover = instance_from_id(int(id)) as DestructibleCover
			if cover == null or cover._dead:
				print("[FUN] HIT %s:%d %s %d %d (엄폐물이 부서짐, 뒤의 숫자는 초)" % [rid, seg, style, int(covers[id]), frames / 60])
				covers.erase(id)
		if _hits and beam != null:
			var gap: float = p.global_position.x - beam._beam_x if beam._phase == "sweep" else 0.0
			if beam_gap > 0.0 and gap < 0.0:
				print("[FUN] HIT %s:%d %s %d %d (빔이 지나감, %s)" % [rid, seg, style, p.global_position.x, p.global_position.y, "숨음" if p.get("hiding") == true else "드러남"])
			beam_gap = gap
		total = maxi(total, alive + GameState.kills_total - kills0)
		near += 1 if seen else 0
		threat += 1 if danger else 0
		if seen or danger:
			empty_now = 0
		else:
			if empty_now == 0:
				empty_from = p.global_position
			empty_now += 1
			if empty_now > empty:
				empty = empty_now
				empty_at = "%d~%d" % ([empty_from.y, p.global_position.y] if tall else [empty_from.x, p.global_position.x])
		var arena_clear: bool = str(stage.get("_goal_type")) == "ENEMY_CLEAR" and frames > 240 \
			and bool(stage.call("_can_arena_clear"))
		if bool(stage.get("goal_reached")) or arena_clear:
			done = "GOAL"
			break
	for id in snipers:
		var one: Dictionary = snipers[id]
		var did: String = "겨누지도 못함" if int(one["aims"]) == 0 else ("겨누기만 함" if int(one["shots"]) == 0 else "쏨")
		print("[FUN] HIT %s:%d %s %d %d (저격수가 %s)" % [rid, seg, style, one["at"].x, one["at"].y, did])
	for c in get_tree().get_nodes_in_group("veil_lamp"):
		if c is DefenseCore:                  # 코어가 얼마나 얻어맞았는가. 요원이 맞은 수만 보면 이 방의 위험이 반만 보인다
			print("[FUN] CORE %s:%d %s %d/%d" % [rid, seg, style, int((c as DefenseCore)._hp), int((c as DefenseCore).max_hp)])
	if done == "TIME":
		print("[FUN] STUCK %s:%d %s, %s" % [rid, seg, style, _who_is_left()])
	bot.stop()
	bot.queue_free()
	var row: String = "%s:%d,%d,%s,%d,%s,%.1f,%d,%d,%d,%d,%d,%.1f,%s,%d,%d,%.1f" % [rid, seg, act + 1, style, sd, done, frames / 60.0, dmg,
		GameState.kills_total - kills0, total, roundi(100.0 * near / maxi(frames, 1)), roundi(100.0 * threat / maxi(frames, 1)), empty / 60.0, empty_at, shards, spoken.size(), hush / 60.0]
	_rows.append(row)
	_save()
	print("[FUN] ", row)
	GameState.bot_headless = false
	get_tree().paused = false
	Engine.time_scale = 1.0
	GameState.restrict_combat_input = false
	if is_instance_valid(stage):
		stage.queue_free()
	if get_tree().current_scene != null:
		get_tree().unload_current_scene()
	await get_tree().process_frame
	await get_tree().process_frame

# 적이 요원의 총이 아니라 장치에 죽었다. 방에 들어온 지 몇 초 만에 어디에서 무엇에 죽었는가.
# 이름 뒤에 +VEIL 이 붙으면 요원이 케이블을 끊어 VEIL 이 이어받은 장치가 친 것이다.
func _log_env(at: Vector2, e: Enemy, tag: String, seen_at: int, tick: int) -> void:
	var by: String = "?"
	for bt in Engine.capture_script_backtraces():
		for i in bt.get_frame_count():
			var file: String = bt.get_frame_file(i).get_file().get_basename()
			if by == "?" and not file in ["FunProbe", "Enemy", "CutStage"]:
				by = file
	if e.behavior.id == "bomber" and not NightRules.on:
		var p: Node2D = get_tree().get_first_node_in_group("player") as Node2D
		print("[FUN] BOOM %s %d %s%s" % [tag, int(at.distance_to(p.global_position)), by, " 스스로" if e.behavior.blew_up() else ""])
	if not e.env_killed:
		if not by.begins_with("Cut"):
			return
		by += "+VEIL"
	print("[FUN] ENV %s %.1f %d %d %s %s" % [tag, (seen_at + Engine.get_physics_frames() - tick) / 60.0, at.x, at.y, by, e.behavior.id])

# 적이 화면에 들어온 뒤 몇 초를 살았고 그동안 몇 번 공격했는가. 공격은 예고를 0.4초 넘게 끌고 간 것만 센다.
# 한 번도 공격하지 못하고 쓰러지는 적이 많으면, 적마다 다르게 지은 공격과 예고를 아무도 보지 못한다.
func _watch_life(e: Enemy, tag: String) -> void:
	var now: int = Engine.get_physics_frames()
	if not e.has_meta("life"):
		var kind: String = "떼" if e.swarm else ("대형 로봇" if e.elite else ("경비 로봇" if e.ace else e.behavior.id))
		var fresh: Array = [now, 0, -1, -1]      # [화면에 들어온 틱, 공격한 횟수, 예고를 시작한 틱, 맨 처음 예고한 틱]
		e.set_meta("life", fresh)
		e.killed.connect(_log_life.bind(e, fresh, "%s %s" % [tag, kind]))
	var life: Array = e.get_meta("life")
	if e.veil_is_telegraphing():
		if int(life[2]) < 0:
			life[2] = now
		if int(life[3]) < 0:
			life[3] = now
	elif int(life[2]) >= 0:
		if now - int(life[2]) >= 24:
			life[1] = int(life[1]) + 1
		life[2] = -1

func _log_life(at: Vector2, e: Enemy, life: Array, tag: String) -> void:
	var p: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if e.env_killed or p == null:
		return
	print("[FUN] LIFE %s %.2f %d %d %.2f" % [tag, (Engine.get_physics_frames() - int(life[0])) / 60.0, int(life[1]),
		int(absf(at.x - p.global_position.x)), (int(life[3]) - int(life[0])) / 60.0 if int(life[3]) >= 0 else -1.0])

# 방패병을 앞세운 적과 총알을 뛰어 피한 적을 센다. 한 적이 여러 번 해도 방패는 한 번만, 피한 것은 할 때마다 센다.
func _log_wits(tag: String) -> void:
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e == null or e.dead:
			continue
		if e.escort_leader != null and not e.has_meta("walled"):
			e.set_meta("walled", true)
			print("[FUN] WALL %s %s" % [tag, e.behavior.id])
		if e.behavior is PatrolBehavior:
			var cd: float = (e.behavior as PatrolBehavior).hop_cd
			if cd > float(e.get_meta("hop_was", 0.0)):
				print("[FUN] HOP %s" % tag)
			e.set_meta("hop_was", cd)

# 맞은 자리와, 요원의 take_hit 을 부른 스크립트.
func _log_hit(tag: String) -> void:
	var p: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var by: String = "?"
	for bt in Engine.capture_script_backtraces():
		for i in bt.get_frame_count():
			var file: String = bt.get_frame_file(i).get_file().get_basename()
			if by == "?" and file != "FunProbe" and file != "Player":
				by = "%s.%s" % [file, bt.get_frame_function(i)]
	if by == "Enemy._check_touch_player":
		by = "몸에 닿음(%s)" % _nearest_kind(p.global_position)
	print("[FUN] HIT %s %d %d %s" % [tag, p.global_position.x, p.global_position.y, by])

func _watch_sniper(e: Enemy, all: Dictionary) -> void:
	var b := e.behavior as SniperBehavior
	var id: int = e.get_instance_id()
	if not all.has(id):
		all[id] = {"at": Vector2i(e.global_position), "aims": 0, "shots": 0, "aiming": false}
	var one: Dictionary = all[id]
	var aiming: bool = b.aim_line != null
	if aiming and not bool(one["aiming"]):
		one["aims"] = int(one["aims"]) + 1
	one["aiming"] = aiming
	one["shots"] = b.shots

func _ambushes_left(stage: Node) -> int:
	var waves := stage.get("waves") as StageWaves
	return waves._ambushes.size() if waves != null else 0

func _in_view(p: Node2D) -> int:
	var n: int = 0
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is Enemy and not (e as Enemy).dead and absf((e as Enemy).global_position.x - p.global_position.x) <= SCREEN_X:
			n += 1
	return n

func _nearest_kind(at: Vector2) -> String:
	var kind: String = "?"
	var best: float = INF
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is Enemy and not (e as Enemy).dead and (e as Enemy).global_position.distance_to(at) < best:
			best = (e as Enemy).global_position.distance_to(at)
			kind = (e as Enemy).behavior.id
	return kind

# 제한 시간까지 골에 못 간 방에서, 요원과 살아 있는 적이 어디에 있는가.
func _who_is_left() -> String:
	var p: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var out: Array = ["요원(%d,%d)" % [p.global_position.x, p.global_position.y]] if p != null else []
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is Node2D and (e as Node2D).get("dead") != true:
			var b: Variant = e.get("behavior")
			out.append("%s(%d,%d)" % [b.id if b != null else e.name, (e as Node2D).global_position.x, (e as Node2D).global_position.y])
	return " ".join(out)
