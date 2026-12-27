extends Node

# SENTINEL 을 한 발도 빗나가지 않고 내내 맞혔을 때 얼마나 걸리는지 잰다. 봇이 움직이지 않으므로 싸움의 길이가 아니라 그 아래 끝이다.
# 체력(BossSentinel.HP_MAX)과 화력의 배율(toughen)을 고칠 때 스킬마다의 차이가 뒤집히지 않는지 본다. 진짜 길이는 tools/SentinelAudit.gd 가 잰다.
# 실행: python tools/hidden_desktop.py --timeout 300 -- --headless --path . --fixed-fps 60 tools/boss_time_bench.tscn
# power 는 GameState.offense_factor 가 그 스킬에서 내는 값이다. salvo 는 한 번에 닿는 총알의 수이고 볼리마다 돌아간다.

const VARIANTS: Array = [
	{"label": "처음 총", "interval": 0.42, "power": 1.0},
	{"label": "피해 두 배", "interval": 0.42, "dmg": 2, "power": 2.0},
	{"label": "피해 두 배, 빠른 연사", "interval": 0.29, "dmg": 2, "power": 2.86},
	{"label": "17픽(부채꼴까지)", "interval": 0.29, "salvo": [4, 4, 6, 4, 4], "power": 9.1},
]
const TIME_CAP: float = 300.0

func _ready() -> void:
	GameState.persist_blocked = true
	await get_tree().process_frame
	for v in VARIANTS:
		var d: Dictionary = v
		var salvo: Array = d.get("salvo", [])
		var secs: float = await _run_variant(float(d["interval"]), int(d.get("dmg", 1)), float(d["power"]), salvo)
		print("[BENCH] %s → %.1fs" % [str(d["label"]), secs])
	print("[BENCH] DONE")
	get_tree().quit(0)

func _run_variant(interval: float, dmg: int, power: float, salvo: Array = []) -> float:
	GameState.start_main_game()
	GameState.player_level = 99
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.current_stage = 8
	var route: Dictionary = {}
	for r in RouteData.ALL_ROUTES:
		if str((r as Dictionary).get("id", "")) == "route_lab":
			route = r
	GameState.record_route_choice(route, "")
	var stage: Node = (load("res://scenes/stage.tscn") as PackedScene).instantiate()
	add_child(stage)
	for i in 40:
		await get_tree().process_frame
	# SENTINEL 배선은 SentinelDirector(Stage 자식, 2026-09-11 분리), boss·_boss_intro_skip은 디렉터 경유.
	var sd: Node = stage.get("sentinel_director") as Node
	var boss: Node = null if sd == null else (sd.get("boss") as Node)
	if boss == null:
		stage.queue_free()
		return -1.0
	var p: Node = get_tree().get_first_node_in_group("player")
	if p != null:
		p.set("clear_protect", true)
	boss.set("intro_hold", false)
	sd.set("_boss_intro_skip", true)
	boss.call("toughen", power)
	for i in 10:
		await get_tree().process_frame
	var t: float = 0.0
	var acc: float = 0.0
	var volley_idx: int = 0
	while is_instance_valid(boss) and not bool(boss.get("dead")) and t < TIME_CAP:
		await get_tree().physics_frame
		var dt: float = get_physics_process_delta_time()
		t += dt
		acc += dt
		if acc >= interval and is_instance_valid(boss):
			acc = 0.0
			if salvo.is_empty():
				boss.call("take_damage", dmg, 0)
			else:
				# 살보, 한 볼리의 탄 수만큼 같은 프레임에 따로 박는다(탄마다 take_damage 1회 = 실탄과 같은 경로).
				var shots: int = int(salvo[volley_idx % salvo.size()])
				volley_idx += 1
				for i in shots:
					if is_instance_valid(boss) and not bool(boss.get("dead")):
						boss.call("take_damage", 1, 0)
	get_tree().paused = false
	Engine.time_scale = 1.0
	GameState.restrict_combat_input = false
	stage.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	return t
