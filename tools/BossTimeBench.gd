extends Node

# SENTINEL 전투 시간 벤치(2026-08-25 신설 · sentinel_rework §8 목표 60~90s 검증).
# 이동 AI 없이 고정 화력 모델로 보스에 직접 타격을 넣어 격파까지의 게임 시간을 잰다.
# 페이즈 전환 무적·몫 바닥·열 방출·위장 자폭·재점화가 전부 실코드로 굴러간다.
# 실행: godot --headless --path . tools/boss_time_bench.tscn
# 변형: 기본 연사(0.42s/1) · 강화 연사(0.24s/1) · 고화력(0.42s/2) × 성장 보너스 0/16 ·
#       표준 17픽 살보(0.30s × [2,2,3,2,2] +16 · 2026-09-11 추가).
# 값의 성격(2026-09-11 1회차 소견으로 정정): **모델치이지 격파 시간 하한이 아니다.** 살보 모델은 볼리당
# 평균 2.2 피해(≈ 7 DPS)인데 같은 빌드의 제자리 봇 실탄(SentinelAudit ① · 오연사 전탄 + explosive 광역 + 관통)은
# 그 3배 넘게 깎는다(P1 몫 20을 1.3s에). 표준 빌드의 실제 하한은 SentinelAudit 제자리 런의 first_sd·kill 시각으로
# 읽는다 · 이 벤치는 "고정 DPS에서 페이즈 구조가 시간을 어떻게 나누는지" 보는 참고치. 08-25 기록(배기 포함)과는
# 비교 불가(모델 교체).
# "salvo" 키가 있으면 한 프레임에 발수만큼 take_damage를 따로 넣는다(오연사 5발이 한 볼리에 꽂히는 모델 ·
# 페이즈 몫 바닥이 볼리를 어떻게 끊는지 그대로 탄다). salvo 배열은 볼리마다 순환.

const VARIANTS: Array = [
	{"label": "기본(0.42s x1)", "interval": 0.42, "dmg": 1, "bonus": 0},
	{"label": "연사(0.24s x1)", "interval": 0.24, "dmg": 1, "bonus": 0},
	{"label": "고화력(0.42s x2)", "interval": 0.42, "dmg": 2, "bonus": 0},
	{"label": "만렙 근사(0.24s x2 +16)", "interval": 0.24, "dmg": 2, "bonus": 16},
	{"label": "표준 17픽 살보(0.30s x [2,2,3,2,2] +16 · 모델치 · 하한 아님)", "interval": 0.30, "salvo": [2, 2, 3, 2, 2], "bonus": 16},
]
const TIME_CAP: float = 300.0

func _ready() -> void:
	GameState.persist_blocked = true
	await get_tree().process_frame
	for v in VARIANTS:
		var d: Dictionary = v
		var salvo: Array = d.get("salvo", [])
		var secs: float = await _run_variant(float(d["interval"]), int(d.get("dmg", 1)), int(d["bonus"]), salvo)
		print("[BENCH] %s → %.1fs" % [str(d["label"]), secs])
	print("[BENCH] DONE")
	get_tree().quit(0)

func _run_variant(interval: float, dmg: int, bonus: int, salvo: Array = []) -> float:
	GameState.start_main_game()
	GameState.player_level = 99
	GameState.seen_enemies = ["patrol", "sniper", "drone", "bomber", "shield", "jammer", "elite", "caller"]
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
	# SENTINEL 배선은 SentinelDirector(Stage 자식 · 2026-09-11 분리) · boss·_boss_intro_skip은 디렉터 경유.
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
	if bonus > 0:
		boss.call("apply_hp_bonus", bonus)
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
				# 살보 · 한 볼리의 탄 수만큼 같은 프레임에 따로 박는다(탄마다 take_damage 1회 = 실탄과 같은 경로).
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
