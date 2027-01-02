extends Node

# 인물의 움직임을 진짜 방에서 매 프레임 찍는다. 요원은 정해진 글쇠대로 달리고 서고 돌고 뛰고 쏘고, 적은 순찰하다가 요원을 알아챈다.
#   python tools/hidden_desktop.py --timeout 200 --env FILM_OUT=<폴더> --env FILM_JOB=agent -- \
#       --path . --audio-driver Dummy --windowed --resolution 1280x720 --fixed-fps 60 --disable-vsync res://tools/motion_film.tscn
# <폴더>/<이름>/00000.jpg 부터 남는다. 영상으로는 이렇게 묶는다.
#   ffmpeg -framerate 60 -i <폴더>/agent/%05d.jpg -c:v libx264 -crf 17 -pix_fmt yuv420p agent.mp4
# FILM_JOB 은 agent, aim(쏘는 자세), dash(대시. FILM_BOOST=3 이면 강화한 대시, FILM_DODGE=1 이면 총알을 흘려보낸 대시), wall(벽에 붙어 쏘기), patrol, shield, sniper, bomber, grenadier, caller 를 쉼표로 잇는다.
# 비우면 aim 과 dash 와 wall 을 뺀 전부를 찍는다.
# 놀이의 계산은 그림과 상관없으므로 자세 코드를 고친 앞뒤의 영상이 프레임마다 짝이 맞는다. 나란히 놓고 견준다.
# FILM_ROOM(방:번호), FILM_ZOOM(배율, 기본 2), FILM_CLIP=<시작>,<끝>, FILM_SKILLS(스킬:단계) 도 줄 수 있다.
# exit(달려서 출구로), exit_back(오른쪽에서), exit_drop(뛰어들어), exit_near(문 앞에 서 있다가), exit_hop(문 앞에서 뛰어), exit_dash(대시로),
# exit_under(문이 선 발판의 밑에서 뛰어올라), hide(대피 칸에 숨기)는
# 게임의 카메라 그대로 그 둘레만 오려 찍는다.
# 문 안과 칸 안의 원근은 카메라의 자리에 따라 달라지므로 카메라를 따로 두지 않는다. 방을 여럿 주려면 FILM_ROOM 에 쉼표로 잇는다.
# FILM_SPAN=4 이면 네 배 넓게, 곧 화면을 거의 다 찍는다.
# train(선로에 서 있다가 열차에 치이기), train_hide(대피 칸에 숨어 흘려보내기), train_deck(승강장 위에서 내려다보기), train_jump(뛰어올랐다가 치이기), train_foe(적이 치이기),
# train_shelter(적 셋이 대피 칸으로 피하기), train_death(치여 쓰러지기. 느려지는 한 박자를 화면 프레임마다)는 게임의 카메라 그대로 화면을 통째로 찍는다. FILM_AT=<x> 로 치이는 자리를, FILM_DIR=-1 로 오른쪽에서 오는 열차를,
# FILM_HP=<n> 으로 치이는 적의 체력을 고른다.
# keys(적어 준 글쇠대로)는 FILM_KEYS="10:+move_right 60:-move_right 62:+jump" 를 따라 하며 게임의 카메라 그대로 화면을 통째로 찍는다. FILM_AT=<x>,<y> 에서 출발하고,
# FILM_LEN(프레임 수), FILM_STEP(몇 프레임마다 찍을지), FILM_FOES=1(방의 적을 그대로 둔다)도 줄 수 있다. 장치를 쓰는 재미를 볼 때 쓴다.
# SHOT_LEVEL=0~4 는 난이도다. 옷과 하트가 달라진다.
# SHOT_TOUCH=1 이면 폰의 화면으로 찍는다. 카메라가 멈춘 방의 바닥이 올라온 채로 본다.

const Gait = preload("res://tools/GaitSheet.gd")
const Lesson = preload("res://scripts/Tutorial.gd")
const SEED: int = 20261223
const KEYS: Dictionary = {
	40: ["+move_right"], 150: ["-move_right"],                                   # 출발과 멈춤
	190: ["+move_left"], 230: ["-move_left", "+move_right"], 262: ["-move_right", "+move_left"],      # 돌아서기
	300: ["+jump"], 306: ["-jump"], 352: ["-move_left", "+move_right"],          # 달리다 뛰어 달리며 내려앉기
	372: ["+jump"], 376: ["-jump"], 392: ["+jump"], 396: ["-jump"], 452: ["-move_right"],              # 두 번 뛰고 서기
	480: ["+move_left"], 490: ["+attack"], 590: ["-attack"], 600: ["-move_left", "+move_right"],       # 달리며 쏘기
	620: ["+dash"], 623: ["-dash"], 650: ["-move_right"], 680: ["+attack"], 730: ["-attack"],          # 대시, 서서 쏘기
	760: ["+jump"], 764: ["-jump"], 782: ["+jump"], 786: ["-jump"],                                    # 제자리에서 두 번 뛰기
}
const AGENT_LEN: int = 880
# 벽에 붙어 쏘기. 60px 앞에서 쏘며 다가가 벽에 닿고, 멈춰 쏘고, 뛰어올라 쏘고, 물러난다.
# 폭발물 던지기. 서서, 달리면서, 뛰어오르면서 한 번씩 던진다
const LOB_LEN: int = 250
const LOB_KEYS: Dictionary = {10: ["+skill"], 46: ["-skill"], 96: ["+move_right"], 106: ["+skill"], 136: ["-skill"], 170: ["-move_right"],
	186: ["+jump"], 190: ["+skill"], 204: ["-skill"], 206: ["-jump"]}
const WALL_KEYS: Dictionary = {
	10: ["+attack", "+move_right"], 60: ["-move_right"], 110: ["+jump"], 114: ["-jump"], 175: ["-attack"], 200: ["+attack"], 206: ["-attack"], 260: ["+move_left"], 300: ["-move_left"],
}
const WALL_LEN: int = 310
# 쏘는 자세. 달리다 쏘고, 그치고 달리고, 뛰어 쏘며 내려앉고, 서서 쏘고, 돌아서며 쏜다.
const AIM_KEYS: Dictionary = {
	20: ["+move_right"], 70: ["+attack"], 140: ["-attack", "-move_right", "+move_left"],
	176: ["+jump"], 183: ["-jump"], 188: ["+attack"], 240: ["-attack", "-move_left"],
	285: ["+attack"], 335: ["+move_right"], 385: ["-attack"], 430: ["-move_right"],
}
const AIM_LEN: int = 460
# 대시. 달리다 대시하고 달려 나가기, 왼쪽으로 대시하고 멈추기, 떠서 대시하기, 선 채로 대시하기
const DASH_KEYS: Dictionary = {
	10: ["+move_right"], 50: ["+dash"], 53: ["-dash"], 95: ["-move_right"],
	130: ["+move_left"], 160: ["+dash"], 163: ["-dash", "-move_left"],
	210: ["+move_right"], 220: ["+jump"], 223: ["-jump"], 228: ["+dash"], 231: ["-dash"], 275: ["-move_right"],
	310: ["+dash"], 313: ["-dash"],
}
const DASH_LEN: int = 360
const FOES: Dictionary = {"patrol": 0, "sniper": 1, "bomber": 3, "shield": 4, "caller": 6, "grenadier": 7}
const FOE_CALM: int = 170         # 요원을 모르는 동안
const FOE_LEN: int = 470
const FOE_HOP: Dictionary = {"patrol": 385, "shield": 394, "bomber": 200, "grenadier": 404}      # 턱을 만난 것처럼 뛰어오르게 하는 때

var _out: String = ""
var _zoom: float = 2.0
var _clip := Vector2i(0, 1 << 30)
var _cam: Camera2D = null
var _short: float = 0.0                  # 등을 돌리고 걷는 동안 다리가 짧아 디딘 자리에서 떨어진 가장 먼 거리

func _ready() -> void:
	GameState.persist_blocked = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_environment("SHOT_TOUCH") == "1":
		OrientationGuard.set("_touch_cached", 1)   # 폰에서 보이는 대로(MapShots 와 같다)
	_out = OS.get_environment("FILM_OUT")
	if OS.get_environment("FILM_ZOOM") != "":
		_zoom = float(OS.get_environment("FILM_ZOOM"))
	var cut: PackedStringArray = OS.get_environment("FILM_CLIP").split(",")
	if cut.size() == 2:
		_clip = Vector2i(int(cut[0]), int(cut[1]))
	_run.call_deferred()

func _run() -> void:
	var ask: String = OS.get_environment("FILM_JOB")
	if ask.begins_with("exit") or ask.begins_with("hide") or ask.begins_with("train") or ask == "keys":
		for one in OS.get_environment("FILM_ROOM").split(","):
			for id in ask.split(","):
				if id == "keys":
					await _by_keys(str(one).split(":"))
				elif id.begins_with("train"):
					await _on_rails(id)
				else:
					await _in_place(id, str(one).split(":"))
		print("[FILM] DONE")
		get_tree().quit()
		return
	for id in (["agent"] + FOES.keys() if ask == "" else Array(ask.split(","))):
		DirAccess.make_dir_recursive_absolute("%s/%s" % [_out, id])
		await _film(str(id))
	print("[FILM] DONE")
	get_tree().quit()

# 방 하나를 열고 적을 치운다.
func _open(room: PackedStringArray) -> Node:
	GameState.start_main_game()
	if OS.get_environment("SHOT_LEVEL") != "":
		GameState.level = int(OS.get_environment("SHOT_LEVEL"))
	GameState.gear = OS.get_environment("SHOT_GEAR")      # 스킨(sky, gold)
	GameState.player_level = 99
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.skills = _skills()
	if OS.get_environment("FILM_BOOST") != "":
		GameState.skills["dash_boost"] = int(OS.get_environment("FILM_BOOST"))
	GameState.rival_talk4_shown = true         # 이야기 장면이 끼어들지 않게 한다
	GameState.rival_talk5_shown = true
	GameState.pacifist_line_shown = true            # 한 발도 안 쏘고 나가면 대사를 읽을 틈이 더해져 마지막 방의 때가 달라진다
	for r in RouteData.every_place():
		var route: Dictionary = r
		if str(route.get("id", "")) == room[0]:
			for s in 15:
				if RouteData._stage_in_range(route, s):
					GameState.current_stage = s
					break
			GameState.record_route_choice(route, "")
	GameState.current_route_id = room[0]            # 갈림길에 나오지 않는 방도 이름으로 연다
	GameState.current_segment = int(room[1])
	seed(SEED)
	var stage: Node = (load("res://scenes/stage.tscn") as PackedScene).instantiate()
	add_child(stage)
	await _ticks(20)
	if OS.get_environment("FILM_FOES") != "1":
		for e in get_tree().get_nodes_in_group("enemy"):
			(e as Node).queue_free()
	for c in stage.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false
	return stage

# 요원이 익힌 스킬. FILM_SKILLS=max_hp:2,explosive:1 처럼 주면 그 겉모습으로 찍는다.
func _skills() -> Dictionary:
	var out: Dictionary = {"dash": 1, "double_jump": 1}
	for one in OS.get_environment("FILM_SKILLS").split(",", false):
		var kv: PackedStringArray = str(one).split(":")
		out[kv[0]] = int(kv[1]) if kv.size() > 1 else 1
	return out

# 튜토리얼의 마지막 단계를 연다.
func _lesson() -> Lesson:
	seed(SEED)
	var t := (load("res://scenes/tutorial.tscn") as PackedScene).instantiate() as Lesson
	add_child(t)
	await _ticks(20)
	t.step = Lesson.Step.DONE
	t._open_gate()
	for c in t.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false
	return t

# 출구로 나가거나 대피 칸에 숨는 것을 게임의 카메라로 찍는다. 방 이름이 tutorial 이면 튜토리얼의 출구를 찍는다.
func _in_place(id: String, room: PackedStringArray) -> void:
	var lesson: bool = room[0] == "tutorial"
	var stage: Node = await _lesson() if lesson else await _open(room)
	GameState.bot_headless = true           # 다음 방으로 넘어가지 않는다
	var hero := get_tree().get_first_node_in_group("player") as Player
	hero.clear_protect = true
	var at: Vector2 = (stage as Lesson).goal.global_position if lesson else stage.get("_goal_pos") as Vector2
	var ground: float = Lesson.GROUND_Y if lesson else float(stage.get("GROUND_Y"))
	var foot: float = ground if lesson else at.y + StageClear.door_foot(stage.get("_map_data"), at)
	var top: float = foot - 16.0             # 발판에 꼭 맞춰 세우면 밑으로 빠진다. 조금 위에 놓고 내려앉기를 기다린다
	var n: int = 112
	var keys: Dictionary = {}
	if id == "hide":
		var bays: Array = (stage.get("_map_data") as Dictionary).get("cover_niches", [])
		at.x = float(bays[int(room[2]) if room.size() > 2 else 0])
		foot = ground
		top = foot - 16.0
		n = 130
		_seat(hero, Vector2(at.x - 150.0, top))
		keys = {4: ["+move_right"], 38: ["-move_right"], 46: ["+move_down"], 92: ["-move_down"], 104: ["+move_right"]}
	elif id == "exit_back":
		_seat(hero, Vector2(at.x + 110.0, top))
		keys = {4: ["+move_left"]}
	elif id == "exit_drop":
		_seat(hero, Vector2(at.x - 130.0, top))
		keys = {4: ["+move_right", "+jump"], 26: ["-jump"]}
		n = 134
	elif id == "exit_hop":
		_seat(hero, Vector2(at.x - 56.0, top))
		keys = {4: ["+jump"], 10: ["+move_right"], 16: ["-move_right"], 22: ["-jump"]}
		n = 134
	elif id == "exit_dash":
		_seat(hero, Vector2(at.x - 260.0, top))
		keys = {4: ["+move_right"], 30: ["+dash"], 33: ["-dash"]}
		n = 134
	elif id == "exit_under":
		_seat(hero, Vector2(at.x - 85.0, foot + 40.0))
		keys = {4: ["+move_right"], 6: ["+jump"], 24: ["-jump"], 26: ["-move_right"]}
		n = 134
	elif id == "exit_near":
		_seat(hero, Vector2(at.x - 46.0, top))
		keys = {4: ["+move_right"], 7: ["-move_right"]}
	else:
		_seat(hero, Vector2(at.x - 150.0, top))
		keys = {4: ["+move_right"]}
	await _ticks(70)
	get_tree().current_scene = null         # 튜토리얼과 스테이지의 마지막 방은 끝나면 다음 장면으로 넘어간다. 그때 이 도구까지 지워지지 않게 한다
	var dir: String = "%s/%s_%s" % [_out, id, "_".join(room)]
	DirAccess.make_dir_recursive_absolute(dir)
	var when: Dictionary = {}
	_short = 0.0
	for f in n:
		for k in keys.get(f, []):
			if str(k).begins_with("+"):
				Input.action_press(str(k).substr(1))
			else:
				Input.action_release(str(k).substr(1))
		await _ticks(1)
		await RenderingServer.frame_post_draw
		if get_tree().current_scene != null:
			when["다음 장면"] = f
			break
		_mark(when, f, hero, stage)
		var to: Transform2D = get_viewport().get_canvas_transform()
		var mid: Vector2 = to * Vector2(at.x, foot)
		var img: Image = get_viewport().get_texture().get_image()
		var wide := Vector2(200.0, 190.0) * to.get_scale().x * maxf(float(OS.get_environment("FILM_SPAN")), 1.0)
		var box := Rect2i(Vector2i(mid - Vector2(wide.x, wide.y)), Vector2i(Vector2(wide.x * 2.0, wide.y + 40.0 * to.get_scale().x)))
		img.get_region(box.intersection(Rect2i(Vector2i.ZERO, img.get_size()))).save_jpg("%s/%05d.jpg" % [dir, f], 0.94)
	for k in ["move_left", "move_right", "jump", "move_down"]:
		Input.action_release(k)
	if id.begins_with("exit"):
		var row: PackedStringArray = PackedStringArray()
		for k in when:
			if k != "닿음":
				row.append("%s %.2f초" % [k, float(int(when[k]) - int(when.get("닿음", 0))) / 60.0])
		print("[FILM] %s %d번 그림에서 닿은 뒤로 %s. 디딘 자리에서 떨어진 발 %.2f" % [dir.get_file(), int(when.get("닿음", -1)), ", ".join(row), _short])
	stage.queue_free()
	if get_tree().current_scene != null:
		get_tree().current_scene.queue_free()
	await _ticks(3)

# 적어 준 글쇠대로 움직이는 요원을 화면째 찍는다. 요원이 가장 높이 오른 자리와 남은 체력을 함께 알린다.
func _by_keys(room: PackedStringArray) -> void:
	var stage: Node = await _open(room)
	GameState.bot_headless = true
	GameState.player_hp = GameState.player_max_hp
	var hero := get_tree().get_first_node_in_group("player") as Player
	var at: PackedStringArray = OS.get_environment("FILM_AT").split(",", false)
	if at.size() == 2:
		_seat(hero, Vector2(float(at[0]), float(at[1])))
	var keys: Dictionary = {}
	for one in OS.get_environment("FILM_KEYS").split(" ", false):
		(keys.get_or_add(int(one.get_slice(":", 0)), []) as Array).append(one.get_slice(":", 1))
	var step: int = maxi(int(OS.get_environment("FILM_STEP")), 1)
	var dir: String = "%s/keys_%s" % [_out, "_".join(room)]
	DirAccess.make_dir_recursive_absolute(dir)
	get_tree().current_scene = null
	var high: float = INF
	for f in maxi(int(OS.get_environment("FILM_LEN")), 1):
		for k in keys.get(f, []):
			if str(k).begins_with("+"):
				Input.action_press(str(k).substr(1))
			else:
				Input.action_release(str(k).substr(1))
		await _ticks(1)
		high = minf(high, hero.global_position.y)
		if f % step == 0:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%05d.jpg" % [dir, f], 0.92)
	for k in ["move_left", "move_right", "jump", "move_down", "dash", "attack"]:
		Input.action_release(k)
	print("[FILM] %s 끝난 자리 %s, 가장 높이 오른 y %d, 체력 %d/%d" % [dir.get_file(), str(hero.global_position.round()), int(high), GameState.player_hp, GameState.player_max_hp])
	stage.queue_free()
	await _ticks(3)

# 선로에 열차를 불러 놓고 화면을 통째로 찍는다. 열차가 다 지나간 뒤 요원이 일어서는 데까지 담는다.
func _on_rails(id: String) -> void:
	var room: String = OS.get_environment("FILM_ROOM") if OS.get_environment("FILM_ROOM") != "" else "route_subway_old:1"
	var stage: Node = await _open(room.split(":"))
	GameState.player_hp = GameState.player_max_hp
	GameState.bot_headless = true           # 치여서 출구에 닿아도 다음 방으로 넘어가지 않는다
	var hero := get_tree().get_first_node_in_group("player") as Player
	var th := get_tree().get_first_node_in_group("train_hazard") as TrainHazard
	var floor_y: float = float(stage.get("GROUND_Y"))
	var map: Dictionary = stage.get("_map_data")
	var way: int = -1 if OS.get_environment("FILM_DIR") == "-1" else 1
	var at := Vector2(1850.0, floor_y - 16.0)
	if id == "train_hide":
		at.x = float((map["cover_niches"] as Array)[2])
	elif id == "train_deck":
		at = (map["platforms"][0]["pos"] as Vector2) + Vector2(0.0, -30.0)
	if OS.get_environment("FILM_AT") != "":
		at.x = float(OS.get_environment("FILM_AT"))
	_seat(hero, at)
	hero.facing = way
	th._t = INF
	if id == "train_death":
		GameState.player_hp = 1
		stage.set("death_transition_enabled", false)
	var foe: Node2D = null
	if id == "train_foe":
		_seat(hero, Vector2(float((map["cover_niches"] as Array)[2]), at.y))
		Input.action_press("move_down")
		foe = stage.call("_spawn_enemy", 0, Vector2(at.x, floor_y)) as Node2D
		foe.set("patrol_range", 10.0)
		if OS.get_environment("FILM_HP") != "":
			foe.set("hp", int(OS.get_environment("FILM_HP")))
	elif id == "train_shelter":
		_seat(hero, (map["platforms"][1]["pos"] as Vector2) + Vector2(0.0, -30.0))
		for x in [2060.0, 2120.0, 2330.0]:
			stage.call("_spawn_enemy", 0, Vector2(float(x), floor_y))
	await _ticks(70)
	get_tree().current_scene = null
	th._dir = way
	th._state = TrainHazard.S.TELEGRAPH
	th._t = 0.05 if id != "train_shelter" else th.telegraph
	th._assign_shelters()
	th._set_lights_red(true)
	if id == "train_hide":
		Input.action_press("move_down")
	var dir: String = "%s/%s_%s" % [_out, id, "r" if way < 0 else "l"]
	DirAccess.make_dir_recursive_absolute(dir)
	while th._state != TrainHazard.S.PASS or absf(th._train_x - at.x) > 1150.0:
		await _ticks(1)
		if foe != null and is_instance_valid(foe):
			foe.set("shelter_x", INF)          # 대피하지 않고 제자리에 있게 둔다
	for f in 130:
		if id == "train_jump" and f == 8:
			Input.action_press("jump")
		if id != "train_death":
			await _ticks(1)
		await RenderingServer.frame_post_draw
		if f >= _clip.x and f < _clip.y:
			get_viewport().get_texture().get_image().save_jpg("%s/%05d.jpg" % [dir, f - _clip.x], 0.92)
	Input.action_release("jump")
	Input.action_release("move_down")
	print("[FILM] %s 요원의 자리 %s, 체력 %d" % [dir.get_file(), str(hero.global_position.round()), GameState.player_hp])
	stage.queue_free()
	await _ticks(3)

# 출구로 나가는 동안의 때를 프레임으로 적는다. 화면을 덮는 검은 막은 StageClear._do_clear_fade 가 레이어 38 에 만든다.
func _mark(when: Dictionary, f: int, hero: Player, stage: Node) -> void:
	var walk: ExitWalk = hero.leaving
	if walk == null:
		return
	if not when.has("닿음"):
		when["닿음"] = f
	var rig := hero.visual as AgentRig
	if rig != null and rig.away != null and rig.away.on:
		_short = maxf(_short, rig.away.gap)
	if walk.inside and not when.has("문턱"):
		when["문턱"] = f
	if walk.gone and not when.has("가림"):
		when["가림"] = f
	for c in stage.get_children():
		if c is CanvasLayer and (c as CanvasLayer).layer == 38 and c.get_child_count() > 0:
			var a: float = (c.get_child(0) as ColorRect).color.a
			if a > 0.0 and not when.has("어두워지기 시작"):
				when["어두워지기 시작"] = f
			if a >= 0.845 and not when.has("다 어두움"):
				when["다 어두움"] = f

func _film(id: String) -> void:
	var room: PackedStringArray = (OS.get_environment("FILM_ROOM") if OS.get_environment("FILM_ROOM") != "" else "route_freight_lift:0").split(":")
	var stage: Node = await _open(room)
	var hero := get_tree().get_first_node_in_group("player") as Node2D
	hero.set("clear_protect", true)
	var floor_y: float = float(stage.get("GROUND_Y"))
	_cam = Camera2D.new()
	_cam.zoom = Vector2(_zoom, _zoom)
	add_child(_cam)
	if id in ["agent", "aim", "dash", "wall", "lob"]:
		var at := Vector2(200.0, floor_y)
		if id == "wall":
			# 앞으로 걸어가다 만나는 첫 단단한 것 앞에 세운다. 그런 것이 있는 방을 FILM_ROOM 으로 준다(route_holdout:0 등).
			var q := PhysicsRayQueryParameters2D.create(at + Vector2(0.0, -30.0), at + Vector2(3000.0, -30.0), 1)
			var hit: Dictionary = hero.get_world_2d().direct_space_state.intersect_ray(q)
			at.x = (hit["position"] as Vector2).x - 75.0 if not hit.is_empty() else at.x
			print("[FILM] 벽 x ", hit.get("position"), " ", hit.get("collider"))
		_seat(hero, at)
		await _ticks(10)
		var keys: Dictionary = {"agent": KEYS, "aim": AIM_KEYS, "dash": DASH_KEYS, "wall": WALL_KEYS, "lob": LOB_KEYS}[id]
		await _shoot(id, {"agent": AGENT_LEN, "aim": AIM_LEN, "dash": DASH_LEN, "wall": WALL_LEN, "lob": LOB_LEN}[id], hero, func(f: int) -> void:
			if id == "dash" and f in [55, 233] and OS.get_environment("FILM_DODGE") == "1":
				hero.call("_near_dodge")
			if id == "lob" and keys.has(f):
				hero.set("skill_charges", int(hero.get("skill_max_charges")))      # 셋을 이어서 던지게 다시 채운다
			for k in keys.get(f, []):
				if str(k).begins_with("+"):
					Input.action_press(str(k).substr(1))
				else:
					Input.action_release(str(k).substr(1)))
	else:
		_seat(hero, Vector2(2430.0, floor_y))
		seed(SEED)
		var foe := stage.call("_spawn_enemy", int(FOES[id]), Vector2(470.0, floor_y)) as Node2D
		# 이 방의 적은 처음부터 요원을 안다. 평소의 걸음과 돌아서기를 보려고 모르는 상태로 되돌리고 순찰 폭을 줄인다.
		foe.set("hunt", false)
		foe.set("roused", false)
		foe.set("patrol_range", 80.0)
		await _ticks(10)
		await _shoot(id, FOE_LEN, foe, func(f: int) -> void:
			hero.set("clear_protect", true)
			if f == int(FOE_HOP.get(id, -1)) and (foe as CharacterBody2D).is_on_floor():
				# 바닥에 있으면 다음 틱이 솟는 속도를 지우므로 여기서 한 번 띄운다.
				(foe as CharacterBody2D).velocity.y = Enemy.HUNT_HOP_VELOCITY
				(foe as CharacterBody2D).move_and_slide()
			if id == "sniper" and f < FOE_CALM:
				# 저격수는 요원이 가려져 안 보일 때만 자리를 옮긴다. 그동안 요원을 바닥 밑에 두고, 중간에 반대쪽으로 옮겨 돌아서게 한다.
				hero.set_physics_process(false)
				_seat(hero, Vector2(470.0 + (400.0 if f < 100 else -400.0), floor_y + 160.0))
			if f == FOE_CALM:
				hero.set_physics_process(true)
				_seat(hero, Vector2(foe.global_position.x + 250.0 * float(foe.get("dir")), floor_y)))
	_cam.queue_free()
	stage.queue_free()
	await _ticks(3)

func _seat(who: Node2D, at: Vector2) -> void:
	who.global_position = at
	who.reset_physics_interpolation()

func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame

func _shoot(id: String, n: int, who: Node2D, act: Callable) -> void:
	var at: Vector2 = who.global_position
	var rig: HumanRig = null
	for c in who.find_children("*", "", true, false):
		if c is HumanRig:
			rig = c as HumanRig
	var soles := Gait.Soles.new()
	var bad: PackedStringArray = PackedStringArray()
	var kick: float = 0.0
	var shots: PackedStringArray = PackedStringArray()
	for f in n:
		if is_instance_valid(who):
			act.call(f)
			at.x = who.global_position.x
		# 높이는 따라가지 않는다. 몸이 오르내리는 것이 그대로 보여야 한다.
		_cam.global_position = Vector2(at.x, at.y - minf(110.0, 330.0 / _zoom))
		_cam.make_current()
		_cam.reset_physics_interpolation()
		var before: float = who.global_position.x if is_instance_valid(who) else 0.0
		await _ticks(1)
		await RenderingServer.frame_post_draw
		var skid: bool = id == "bomber" and is_instance_valid(rig) and int(rig.mf("state")) == BomberRig.ARM      # 무장한 자폭병은 일부러 미끄러진다
		if is_instance_valid(rig) and rig.grounded() and not skid:
			# 화면에는 물리 보간으로 한 박자 늦은 자리에 그려진다.
			soles.feed(rig, lerpf(before, who.global_position.x, Engine.get_physics_interpolation_fraction()))
			if soles.now > 1.0:
				bad.append("%d(%.1f)" % [f, soles.now])
		else:
			soles.seat = [{}, {}]
		if is_instance_valid(rig) and rig.get("_kick") != null:
			# 쏜 순간 보이는 총구가 발에서 떠 있는 높이(게임 픽셀). 판정은 요원이 31, 정찰병이 18 이다. 멀수록 탄이 크게 꺾여 보인다.
			if float(rig.get("_kick")) > kick + 0.2 and rig.has_method("muzzle_at"):
				shots.append("%.1f" % (who.global_position.y - (rig.call("muzzle_at") as Vector2).y))
			kick = float(rig.get("_kick"))
		if id == "lob" and is_instance_valid(rig) and float(rig.get("_toss")) >= 0.0 and float(rig.get("_toss")) < 0.09:
			print("[FILM] 놓은 뒤 %.3f초, 손에 쥔 것의 자리 %s" % [float(rig.get("_toss")), rig.tip(ActorRig.HAND_B, Vector2(2.0, 1.8))])
		if f >= _clip.x and f < _clip.y:
			get_viewport().get_texture().get_image().save_jpg("%s/%s/%05d.jpg" % [_out, id, f - _clip.x], 0.94)
	print("[FILM] %s 딛은 발이 가장 많이 밀린 거리 %.2f, 1 을 넘은 프레임 %d %s" % [id, soles.worst, bad.size(), " ".join(bad.slice(0, 14))])
	if not shots.is_empty():
		print("[FILM] %s 쏜 순간 총구의 높이 %s" % [id, ", ".join(shots)])
	for k in ["move_left", "move_right", "jump", "attack", "dash", "skill"]:
		Input.action_release(k)
