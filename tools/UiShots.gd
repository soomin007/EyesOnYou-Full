extends Node

# UI 화면과 캐릭터 결정적 촬영 하니스(2026-12-22 신설) · tools/MapShots.gd 의 짝.
# 타이틀, 노드맵, 브리핑, 레벨업, 스킬 트리, 설정, 사망, 엔딩, 크레딧, 튜토리얼, 코어 터널, 도감 카드,
# 잠금 컷씬, 일시정지, 전투 장면, 적과 요원 확대 줄 세우기를 같은 조건으로 찍는다.
# film_ 로 시작하는 것은 움직임을 여러 장 이어 붙인 띠다. 걸음, 대시, 사격, 쓰러짐이 실제 게임에서 어떻게 이어지는지 본다.
#
# 실행: python tools/map_shots.py run <출력 폴더> --scene ui [--only title,routemap]
# 환경 변수는 MapShots 와 같다(SHOT_OUT, SHOT_ONLY, SHOT_SHARD). SHOT_LIST=1 이면 이름만 찍고 끝낸다.

const SEED: int = 20261222
const STAGE_SCENE: String = "res://scenes/stage.tscn"

const JOBS: Array = [
	"title", "title_mode", "routemap", "routemap_act4", "briefing_first", "briefing_act2", "levelup",
	"skilltree", "settings", "settings_av", "death", "ending", "credits", "tutorial", "core_tunnel",
	"core_tunnel_deep", "bestiary", "lock_cutscene", "pause", "clear_banner", "combat", "explosion",
	"hud_skills", "lineup_ground", "lineup_elite", "lineup_marks", "lineup_player", "boss_sentinel", "boss_rival",
	"film_agent", "film_enemies", "film_enemies2", "film_death", "film_sentinel", "film_false_veil", "film_rival_nodes", "film_rival_core",
]

var _out: String = "user://ui_shots"
var _saved: int = 0

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_environment("SHOT_LIST") == "1":
		print("[SHOTS] JOBS ", ",".join(PackedStringArray(JOBS)))
		get_tree().quit()
		return
	var o: String = OS.get_environment("SHOT_OUT")
	if o != "":
		_out = o
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()

func _run() -> void:
	var only: PackedStringArray = PackedStringArray()
	if OS.get_environment("SHOT_ONLY") != "":
		only = OS.get_environment("SHOT_ONLY").split(",")
	var shard: PackedStringArray = OS.get_environment("SHOT_SHARD").split("/")
	var si: int = 0
	var sn: int = 1
	if shard.size() == 2:
		si = int(shard[0])
		sn = maxi(1, int(shard[1]))
	var picked: Array = []
	for id in JOBS:
		if only.size() == 0 or only.has(str(id)):
			picked.append(id)
	for i in picked.size():
		if i % sn == si:
			await _job(str(picked[i]))
	print("[SHOTS] DONE saved=", _saved)
	get_tree().quit()

# ─── 공용 ───

func _fresh(stage_idx: int = 1) -> void:
	GameState.start_main_game()
	GameState.player_level = 99
	GameState.seen_enemies = ["patrol", "sniper", "drone", "bomber", "shield", "jammer", "elite", "caller"]
	GameState.current_stage = stage_idx
	seed(SEED)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame

func _save(id: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img != null and img.save_png("%s/%s.png" % [_out, id]) == OK:
		_saved += 1
	else:
		print("[SHOTS] FAIL ", id)

func _clean(n: Node) -> void:
	if n != null and is_instance_valid(n):
		n.queue_free()
	get_tree().paused = false
	Engine.time_scale = 1.0
	GameState.restrict_combat_input = false
	await get_tree().process_frame
	await get_tree().process_frame

func _scene(path: String) -> Node:
	var n: Node = (load(path) as PackedScene).instantiate()
	add_child(n)
	return n

func _route(rid: String) -> Dictionary:
	for r in RouteData.ALL_ROUTES:
		var rd: Dictionary = r
		if str(rd.get("id", "")) == rid:
			return rd
	return {}

func _stage(rid: String, stage_idx: int, seg: int = 0) -> Node:
	_fresh(stage_idx)
	GameState.record_route_choice(_route(rid), "")
	GameState.current_segment = seg
	seed(SEED)
	return _scene(STAGE_SCENE)

func _player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

func _protect() -> void:
	var p: Node = _player()
	if p != null:
		p.set("clear_protect", true)

func _remove_enemies() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Node).queue_free()

# 카메라를 고정 확대 카메라로 바꾼다(캐릭터 근접 촬영).
func _zoom_cam(at: Vector2, zoom: float) -> Camera2D:
	var cam := Camera2D.new()
	cam.process_mode = Node.PROCESS_MODE_ALWAYS
	cam.zoom = Vector2(zoom, zoom)
	cam.global_position = at
	add_child(cam)
	cam.make_current()
	cam.reset_smoothing()
	cam.reset_physics_interpolation()
	return cam

func _hide_layers(stage: Node) -> void:
	for c in stage.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false

# 움직임을 한 장에 이어 붙인다. rows 의 한 줄은 [대상 또는 대상을 만드는 함수, 표본 수, 표본 사이 프레임, 매 프레임 할 일(프레임 번호)].
# 대상이 사라지면(처치) 마지막 자리를 계속 찍는다. 그 자리에 남는 쓰러짐까지 보려는 것이다.
func _film(id: String, rows: Array, cols: int, cell: Vector2i, zoom: float) -> void:
	var lines: int = 0
	for r in rows:
		lines += ceili(float((r as Array)[1]) / float(cols))
	var sheet := Image.create(cell.x * cols, cell.y * lines, false, Image.FORMAT_RGBA8)
	var line: int = 0
	for r in rows:
		var row: Array = r
		var who: Node2D = null
		if row[0] is Callable:
			who = (row[0] as Callable).call() as Node2D
			await _frames(2)
		else:
			who = row[0] as Node2D
		var n: int = row[1]
		var every: int = row[2]
		var act: Callable = row[3]
		var at: Vector2 = who.global_position
		var cam := _zoom_cam(at + Vector2(0.0, -26.0), zoom)
		var f: int = 0
		for i in n:
			for k in every:
				act.call(f)
				f += 1
				if is_instance_valid(who):
					at = who.global_position
				cam.global_position = at + Vector2(0.0, -26.0)
				await _frames(1)
			await RenderingServer.frame_post_draw
			var img: Image = get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(img, Rect2i(Vector2i(img.get_width(), img.get_height()) / 2 - cell / 2, cell),
					Vector2i((i % cols) * cell.x, (line + i / cols) * cell.y))
		line += ceili(float(n) / float(cols))
		cam.queue_free()
	if sheet.save_png("%s/%s.png" % [_out, id]) == OK:
		_saved += 1
	else:
		print("[SHOTS] FAIL ", id)

# ─── 화면별 ───

func _job(id: String) -> void:
	match id:
		"title":
			_fresh(0)
			var n := _scene("res://scenes/title.tscn")
			await _frames(40)
			await _save(id)
			await _clean(n)
		"title_mode":
			_fresh(0)
			var n := _scene("res://scenes/title.tscn")
			await _frames(10)
			n.call("_set_state", n.get("STATE_MODE"))
			await _frames(30)
			await _save(id)
			await _clean(n)
		"routemap", "routemap_act4":
			_fresh(1)
			GameState.player_level = 3
			GameState.route_history = ["route_back_alley"]
			if id == "routemap_act4":
				# 막4 첫 스테이지 · 이력은 유효 라우트 id 로 채워 불변식(이력 수 == 스테이지 번호)을 지킨다.
				var st: int = GameState.act_start_stage(3)
				var hist: Array = []
				for r in RouteData.ALL_ROUTES:
					if hist.size() < st:
						hist.append(str((r as Dictionary).get("id", "")))
				GameState.current_stage = st
				GameState.route_history = hist
			seed(SEED)
			var n := _scene("res://scenes/route_map.tscn")
			await _frames(50)
			await _save(id)
			await _clean(n)
		"briefing_first", "briefing_act2":
			_fresh(0 if id == "briefing_first" else GameState.act_start_stage(1))
			var n := _scene("res://scenes/briefing.tscn")
			await _frames(40)
			await _save(id + "_card")
			await _frames(200)
			await _save(id)
			await _clean(n)
		"levelup":
			_fresh(1)
			GameState.player_level = 3
			GameState.skills["fire_boost"] = 1
			var host := _stage_bare()
			await _frames(30)
			seed(SEED)
			LevelUpOverlay.show(host, {"line": "사격 강화를 권합니다.", "family": "", "skill_id": "fire_boost"},
				func(_p: Variant) -> void: pass)
			await _frames(40)
			await _save(id)
			await _clean(host)
		"skilltree":
			_fresh(3)
			for pair in [["fire_boost", 2], ["glide", 1], ["hp", 1], ["multishot", 1]]:
				GameState.skills[str((pair as Array)[0])] = int((pair as Array)[1])
			var o: Node = SkillTreeOverlay.open(self)
			await _frames(24)
			await _save(id)
			await _clean(o)
		"settings", "settings_av":
			_fresh(0)
			var n := _scene("res://scenes/settings.tscn")
			await _frames(20)
			if id == "settings_av":
				(n.get("tabs") as TabContainer).current_tab = 1
				await _frames(6)
			await _save(id)
			await _clean(n)
		"death":
			_fresh(3)
			GameState.death_count = 1
			var n := _scene("res://scenes/death.tscn")
			await _frames(260)
			await _save(id)
			await _clean(n)
		"ending":
			_fresh(14)
			GameState.disposal_choice = "extract"
			var n := _scene("res://scenes/ending.tscn")
			await _frames(180)
			await _save(id)
			await _clean(n)
		"credits":
			_fresh(0)
			var n := _scene("res://scenes/credits.tscn")
			await _frames(260)
			await _save(id)
			await _clean(n)
		"tutorial":
			_fresh(0)
			var n := _scene("res://scenes/tutorial.tscn")
			await _frames(95)
			await _save(id)
			await _clean(n)
		"core_tunnel", "core_tunnel_deep":
			_fresh(14)
			var n := _scene("res://scenes/core_tunnel.tscn")
			await _frames(100)
			if id == "core_tunnel_deep":
				n.set("player_z", float(n.get("WITNESS_Z")) - 1.0)
				await _frames(120)
			await _save(id)
			await _clean(n)
		"bestiary":
			var s := _stage("route_back_alley", 1)
			await _frames(30)
			BestiaryOverlay.show_card(s, "sniper")
			await _frames(40)
			await _save(id)
			BestiaryOverlay._active = false
			await _clean(s)
		"lock_cutscene":
			var s := _stage("route_pump_station", GameState.act_start_stage(3))
			await _frames(40)
			_protect()
			s.call("_play_rival_lock_beat", 4, 0)
			await _frames(170)
			await _save(id)
			await _clean(s)
		"pause":
			var s := _stage("route_back_alley", 1)
			await _frames(40)
			s.call("_show_pause")
			await _frames(10)
			await _save(id)
			await _clean(s)
		"clear_banner":
			var s := _stage("route_back_alley", 1)
			await _frames(40)
			_protect()
			s.call("_do_clear_fade", 0.8)
			s.call("_show_clear_banner", [
				{"text": "무피격 통과  +150", "perf": true},
				{"text": "경비 전원 처치  +150", "perf": true},
			], "피격 0. 이 구간, 깨끗하게 지나셨습니다.")
			await _frames(55)
			await _save(id)
			await _clean(s)
		"combat":
			# 다중사격 부채꼴 + 명중 불꽃 + 적 사격이 한 화면에.
			var s := _stage("route_back_alley", 1)
			GameState.skills["multishot"] = 2
			GameState.skills["fire_boost"] = 1
			await _frames(36)
			_protect()
			var p := _player()
			var target: Node2D = _nearest_enemy(p)
			if target != null and p != null:
				p.set("facing", 1)
				p.global_position = target.global_position + Vector2(-230.0, 0.0)
				p.reset_physics_interpolation()
				await _frames(40)
				p.call("_try_attack")
				await _frames(7)
				p.call("_try_attack")
				await _frames(3)
			await _save(id)
			await _clean(s)
		"explosion":
			var s := _stage("route_back_alley", 1)
			await _frames(30)
			_protect()
			var p := _player()
			var bomb := Bomb.new()
			bomb.global_position = p.global_position + Vector2(190.0, -60.0)
			s.add_child(bomb)
			for i in 90:
				await _frames(1)
				if not is_instance_valid(bomb):
					break
			await _frames(5)
			await _save(id)
			await _clean(s)
		"hud_skills":
			_fresh(7)
			var s := _stage("route_server_hall", 7)
			for pair in [["fire_boost", 3], ["multishot", 3], ["glide", 2], ["explosive", 2], ["hp", 3], ["barrier", 2], ["dash_boost", 2]]:
				GameState.skills[str((pair as Array)[0])] = int((pair as Array)[1])
			await _frames(20)
			_protect()
			s.call("_refresh_hud")
			await _frames(30)
			await _save(id)
			await _clean(s)
		"lineup_ground", "lineup_elite":
			var s := _stage("route_back_alley", 1)
			await _frames(12)
			_remove_enemies()
			_protect()
			var gy: float = float(s.get("GROUND_Y"))
			var kinds: Array = [0, 1, 4, 3, 6, 5, 2]
			for i in kinds.size():
				var k: int = int(kinds[i])
				if id == "lineup_elite":
					GameState.playground_active = true
					GameState.debug_force_elite = true
				var e: Node = s.call("_spawn_enemy", k, Vector2(900.0 + float(i) * 62.0, gy if k != 2 else gy - 44.0))
				GameState.playground_active = false
				GameState.debug_force_elite = false
				if e != null:
					e.set("harmless", true)
					e.set_physics_process(false)
			await _frames(2)
			# 한 번 바닥에 내려놓는다. 그래야 그림이 공중이 아니라 서 있는 자세를 잡는다.
			for e in get_tree().get_nodes_in_group("enemy"):
				if int(e.get("enemy_type")) != 2:
					var body: CharacterBody2D = e as CharacterBody2D
					body.velocity = Vector2(0.0, 120.0)
					body.move_and_slide()
					body.velocity = Vector2.ZERO
			var p := _player()
			if p != null:
				p.global_position = Vector2(838.0, gy)
				p.reset_physics_interpolation()
			await _frames(14)
			_hide_layers(s)
			var cam := _zoom_cam(Vector2(1064.0, gy - 50.0), 2.5)
			await _frames(3)
			await _save(id)
			cam.queue_free()
			await _clean(s)
		"lineup_marks":
			# 왼쪽부터 황금 개체 둘, 다른 적의 모습을 쓴 적 둘(방패병이 정찰병으로, 정찰병이 호출병으로), 막 맞은 적 셋이다.
			var s := _stage("route_back_alley", 1)
			await _frames(12)
			_remove_enemies()
			_protect()
			var gy: float = float(s.get("GROUND_Y"))
			var plan: Array = [[0, -1, "shiny"], [1, -1, "shiny"], [4, 0, ""], [0, 6, ""], [4, -1, "hurt"], [0, -1, "hurt"], [2, -1, "hurt"]]
			var made: Array = []
			for i in plan.size():
				var one: Array = plan[i]
				var k: int = int(one[0])
				var e: Node = s.call("_spawn_enemy", k, Vector2(880.0 + float(i) * 62.0, gy if k != 2 else gy - 44.0), -1, int(one[1]))
				e.set("harmless", true)
				e.set_physics_process(false)
				if str(one[2]) == "shiny":
					e.set("shiny", true)
				if str(one[2]) == "hurt":
					e.set("hp", 9)
				made.append(e)
			await _frames(2)
			for e in made:
				if int(e.get("enemy_type")) != 2:
					var body: CharacterBody2D = e as CharacterBody2D
					body.velocity = Vector2(0.0, 120.0)
					body.move_and_slide()
					body.velocity = Vector2.ZERO
			await _frames(20)
			_hide_layers(s)
			var cam := _zoom_cam(Vector2(1064.0, gy - 50.0), 2.5)
			await _frames(3)
			for i in plan.size():
				if str((plan[i] as Array)[2]) == "hurt":
					(made[i] as Node).call("take_damage", 1, -1)
			await _frames(2)
			await _save(id)
			cam.queue_free()
			await _clean(s)
		"lineup_player":
			# 요원 · 맨몸과 스킬 부착물 전부를 나란히(왼쪽 = 기본).
			var s := _stage("route_back_alley", 1)
			await _frames(12)
			_remove_enemies()
			_protect()
			var gy: float = float(s.get("GROUND_Y"))
			var p := _player()
			for i in 4:
				var holder := Node2D.new()
				holder.position = Vector2(980.0 + float(i) * 70.0, gy)
				s.add_child(holder)
				var v: Node2D = CharacterArt.build_player(holder)
				if i > 0:
					var sk: Dictionary = {}
					for line in ["fire_boost", "multishot", "explosive", "glide", "dash_boost", "hp", "barrier"]:
						sk[line] = i
					CharacterArt.attach_player_skill_parts(v.get_node("Torso") as Node2D, sk)
			if p != null:
				p.global_position = Vector2(900.0, gy)
				p.reset_physics_interpolation()
			await _frames(14)
			_hide_layers(s)
			var cam := _zoom_cam(Vector2(1050.0, gy - 40.0), 3.4)
			await _frames(3)
			await _save(id)
			cam.queue_free()
			await _clean(s)
		"film_agent":
			var s := _stage("route_back_alley", 1)
			await _frames(20)
			_remove_enemies()
			var p := _player()
			p.global_position = Vector2(900.0, float(s.get("GROUND_Y")))
			p.reset_physics_interpolation()
			await _frames(10)
			_hide_layers(s)
			# 오른쪽 달리기, 점프, 달리며 사격, 대시, 멈춰 사격, 왼쪽으로 돌아 달리기
			var keys: Dictionary = {
				1: ["+move_right"], 34: ["+jump"], 40: ["-jump"], 92: ["+attack"], 96: ["-attack"], 116: ["+dash"], 118: ["-dash"],
				140: ["-move_right"], 158: ["+attack"], 160: ["-attack"], 176: ["+move_left"], 206: ["-move_left"],
			}
			await _film(id, [[p, 40, 5, func(f: int) -> void:
				for k in keys.get(f, []):
					if str(k).begins_with("+"):
						Input.action_press(str(k).substr(1))
					else:
						Input.action_release(str(k).substr(1))]], 8, Vector2i(160, 136), 1.6)
			await _clean(s)
		"film_enemies", "film_enemies2":
			var s := _stage("route_back_alley", 1)
			await _frames(20)
			_remove_enemies()
			_protect()
			var gy: float = float(s.get("GROUND_Y"))
			var p := _player()
			_hide_layers(s)
			# 종류, 요원과의 거리, 띄울 높이, 표본 간격, 쓰러뜨릴 프레임
			var cast: Array = [[0, 200.0, 0.0, 16, 210], [0, 420.0, 0.0, 14, 190], [1, 420.0, 0.0, 12, 160], [2, 150.0, -150.0, 12, 150]] \
					if id == "film_enemies" else [[3, 260.0, 0.0, 12, 60], [3, 150.0, 0.0, 9, 9999], [4, 120.0, 0.0, 12, 150], [6, 330.0, 0.0, 14, 190]]
			var rows: Array = []
			for one in cast:
				var c: Array = one
				rows.append([func() -> Node2D:
					_remove_enemies()
					p.global_position = Vector2(900.0, gy)
					p.reset_physics_interpolation()
					return s.call("_spawn_enemy", int(c[0]), Vector2(900.0 + float(c[1]), gy + float(c[2]))) as Node2D,
					16, int(c[3]), func(f: int) -> void:
						if f == int(c[4]):
							for e in get_tree().get_nodes_in_group("enemy"):
								(e as Node).call("take_damage", 99, 1)])
			await _film(id, rows, 8, Vector2i(160, 112), 1.5)
			await _clean(s)
		"film_death":
			var s := _stage("route_back_alley", 1)
			await _frames(20)
			_remove_enemies()
			var p := _player()
			p.global_position = Vector2(900.0, float(s.get("GROUND_Y")))
			p.reset_physics_interpolation()
			await _frames(10)
			s.set("death_transition_enabled", false)
			await _film(id, [[p, 16, 4, func(f: int) -> void:
				if f == 6:
					GameState.player_hp = 1
					p.set("invuln", 0.0)
					p.call("take_hit", 1)]], 8, Vector2i(160, 136), 1.6)
			await _clean(s)
		"film_sentinel":
			# 열 방출, 돌진(예고부터), 과열 실속과 페이즈 전환, 자폭 카운트다운을 차례로 찍는다.
			var s := _stage("route_lab", 8)
			await _frames(30)
			_protect()
			_hide_layers(s)
			var sd: Node = s.get("sentinel_director")
			sd.set("_boss_intro_skip", true)
			var b: Node2D = sd.get("boss") as Node2D
			b.set("intro_hold", false)
			var p := _player()
			p.global_position = Vector2(1290.0, 930.0)
			await _frames(20)
			var steps: Array = [["_begin_purge", 14], ["_begin_sweep", 13], ["_enter_stall", 16], ["_arm_self_destruct", 30]]
			var rows: Array = []
			for one in steps:
				var c: Array = one
				rows.append([b, 8, int(c[1]), func(f: int) -> void:
					if f == 1 and is_instance_valid(b):
						b.call(str(c[0]))
					if f == 66 and str(c[0]) == "_enter_stall" and is_instance_valid(b):
						b.set("stall_t", 0.0)
						b.call("_transition_to", 3)])
			await _film(id, rows, 4, Vector2i(320, 236), 1.0)
			await _clean(s)
		"film_false_veil":
			# 1장(그림, 예고, 실체), 2장(자리 옮김, 도망 자리, 벽이 찢긴 뒤), 3장(자리 옮김, 결투), 눈을 감는 마지막 순서다.
			_fresh(13)
			GameState.rival_cutscenes_seen_run = ["intro", "p2", "p3"]
			GameState.record_route_choice(_route("route_core_recovery"), "")
			GameState.rival_phase_reached = 2
			seed(SEED)
			var s := _scene(STAGE_SCENE)
			await _frames(60)
			_protect()
			_hide_layers(s)
			var rd: Node = s.get("rival_director")
			var fv: Node2D = rd.get("_false_veil") as Node2D
			var rows: Array = [
				[fv, 8, 12, func(f: int) -> void:
					if f == 1:
						fv.set("state", 0)
						fv.set("_state_t", 2.8)],
				[fv, 8, 12, func(f: int) -> void:
					if f == 1:
						fv.call("debug_force_chapter", 2)
					if f == 66:
						fv.call("notify_wall_torn")],
				[fv, 8, 10, func(f: int) -> void:
					if f == 1:
						fv.call("debug_force_chapter", 3)
					if f == 56:
						fv.call("take_damage", 1, 1)],
				[fv, 8, 14, func(f: int) -> void:
					if f == 1 and is_instance_valid(fv):
						fv.set("state", 5)
						fv.set("_die_t", 0.0)]]
			await _film(id, rows, 4, Vector2i(300, 236), 1.0)
			await _clean(s)
			GameState.rival_phase_reached = 0
		"film_rival_nodes":
			# 안테나 탑(켜져 있음, 맞고 무너짐, 꺼져 있다가 켜짐)과 제어 코어의 받침(나타남, 맞고 무너짐)이다.
			_fresh(13)
			GameState.rival_cutscenes_seen_run = ["intro", "p2", "p3"]
			GameState.record_route_choice(_route("route_core_recovery"), "")
			seed(SEED)
			var s := _scene(STAGE_SCENE)
			await _frames(40)
			_protect()
			_hide_layers(s)
			var ants: Array = []
			for c in s.get_children():
				if c is RivalAntenna:
					ants.append(c)
			var lit: Node2D = ants[0]
			var dim: Node2D = ants[1]
			var probe := Node2D.new()
			s.add_child(probe)
			probe.global_position = lit.global_position + Vector2(0.0, -76.0)
			var probe2 := Node2D.new()
			s.add_child(probe2)
			probe2.global_position = dim.global_position + Vector2(0.0, -76.0)
			var rows: Array = [
				[probe, 8, 11, func(f: int) -> void:
					if f == 14:
						lit.call("jolt")
					if f == 30:
						for e in get_tree().get_nodes_in_group("enemy"):
							if int(e.get("enemy_type")) == 5 and (e as Node2D).global_position.distance_to(lit.global_position) < 120.0:
								e.call("take_damage", 999, 1)],
				[probe2, 4, 20, func(f: int) -> void:
					if f == 14:
						dim.call("power_on")]]
			await _film(id, rows, 4, Vector2i(300, 300), 1.0)
			await _clean(s)
		"film_rival_core":
			_fresh(13)
			GameState.rival_cutscenes_seen_run = ["intro", "p2", "p3"]
			GameState.record_route_choice(_route("route_core_recovery"), "")
			GameState.rival_phase_reached = 1
			seed(SEED)
			var s := _scene(STAGE_SCENE)
			await _frames(60)
			_protect()
			_hide_layers(s)
			var sock: Node2D = null
			for i in 240:
				for c in s.get_children():
					if c is RivalCoreSocket and sock == null:
						sock = c as Node2D
				if sock != null:
					break
				await _frames(1)
			var rows: Array = [
				[sock, 8, 11, func(f: int) -> void:
					if f == 20:
						sock.call("jolt")
					if f == 34:
						for e in get_tree().get_nodes_in_group("enemy"):
							if int(e.get("enemy_type")) == 5 and (e as Node2D).global_position.distance_to(sock.global_position) < 120.0:
								e.call("take_damage", 999, 1)]]
			await _film(id, rows, 4, Vector2i(300, 180), 1.0)
			await _clean(s)
			GameState.rival_phase_reached = 0
		"boss_sentinel":
			var s := _stage("route_lab", 8)
			await _frames(30)
			_protect()
			var sd: Node = s.get("sentinel_director")
			if sd != null:
				sd.set("_boss_intro_skip", true)
				var b: Node = sd.get("boss")
				if b != null:
					b.set("intro_hold", false)
					b.set("hp", 37)
					b.call("take_damage", 2, 0)
			var p := _player()
			if p != null:
				p.global_position = Vector2(1290.0, 930.0)
			await _frames(110)
			await _save(id)
			await _clean(s)
		"boss_rival":
			_fresh(13)
			GameState.rival_cutscenes_seen_run = ["intro", "p2", "p3"]
			GameState.record_route_choice(_route("route_core_recovery"), "")
			GameState.rival_phase_reached = 1
			seed(SEED)
			var s := _scene(STAGE_SCENE)
			await _frames(200)
			_protect()
			await _save(id)
			await _clean(s)
			GameState.rival_phase_reached = 0

func _stage_bare() -> Node:
	return _stage("route_back_alley", 1)

func _nearest_enemy(p: Node2D) -> Node2D:
	var best: Node2D = null
	if p == null:
		return null
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is Node2D and int(e.get("enemy_type")) == 0:
			if best == null or p.global_position.distance_to((e as Node2D).global_position) < p.global_position.distance_to(best.global_position):
				best = e as Node2D
	return best
