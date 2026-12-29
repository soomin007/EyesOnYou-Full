extends Node

# SENTINEL 싸움을 봇이 끝까지 해 보며 재는 감사. 규칙은 docs/design/sentinel_rework.md 의 맨 위 절에 있다.
#   STEAM  증기로 꾀는 봇. 배전함에 손을 대고 구멍 너머로 돌아와 보스를 부르고, 떨어진 보스에게 달려가 쏜다. 싸움의 길이를 이 봇으로 맞춘다
#   GUN    총만 쓰는 봇. 배전함을 잠가 두고 끝까지 싸운다. 증기를 끝내 알아채지 못한 사람도 이길 수 있는지, 그리고 증기가 눈에 띄게 빠른지 본다
#   BURN   VEIL 이 증기를 맡지 않는 판. 배전함을 두 번 맞혀 두고, 보스가 구멍 위에 왔을 때 마지막 한 발을 쏜다
#   LAST   자폭(바닥, 가운데 층, 위층, 도망, 오르기)과 급습(제자리, 대시)이 그려진 만큼만 아픈지
#   STORY  스토리 모드. 한 번 떨어지면 절반이 깎이고, 총만으로도 끝난다
#   HURTS  보스가 쏘고 떨어뜨리는 것에 맞으면 체력이 주는지
# 실행: python tools/qa.py --only sentinel  (판마다 프로세스를 따로 띄운다. tools/AuditRuns.gd)
#   AUDIT_BUILDS=base,standard   요원의 스킬. 싸움의 길이는 base 로 맞춘다
#   AUDIT_CASES=STEAM,GUN,...    AUDIT_VERBOSE=1 이면 한 판의 고비를 시각과 함께 적는다
# 종료 코드 0 통과, 1 FAIL 있음, 2 감시견.

const AuditRuns = preload("res://tools/AuditRuns.gd")
const STAGE_SCENE: String = "res://scenes/stage.tscn"
const PLAYS: Array = ["STEAM", "GUN", "BURN"]      # 여러 판을 모아 판정하는 것
const TIME_CAP: float = 240.0

# 길이의 밴드(초). 여러 판의 평균이 이 안에 든다
const BAND: Dictionary = {"base.STEAM": Vector2(20.0, 45.0), "base.GUN": Vector2(40.0, 80.0), "standard.STEAM": Vector2(20.0, 45.0), "standard.GUN": Vector2(40.0, 90.0), "base.BURN": Vector2(20.0, 50.0)}
const FIRST_FALL_MAX: float = 25.0       # 처음 증기에 맞기까지. 이보다 길면 할 일을 알고도 기다리기만 하는 싸움이다
const STEAM_GAIN: float = 1.4            # 총만 쓴 싸움이 증기를 쓴 싸움보다 이만큼은 길다

const BULLET_RANGE: float = 495.0
const BULLET_RANGE_MS3: float = 718.0
const FAN_HALF_RAD: float = 0.349        # 연사 2단계의 부채꼴 반각
const FAN_HALF_RAD_MS1: float = 0.1745
const BOSS_HALF_H: float = 34.0
const BULLET_HALF_H: float = 3.0
const GROUND_Y: float = 1220.0
const PLATFORM_HALF_THICK: float = 12.0
const DECK2_TOP: Vector2 = Vector2(1100.0, 516.0)
const MID_TOP: Vector2 = Vector2(1290.0, 948.0)
const UPPER_TOP: Vector2 = Vector2(1100.0, 788.0)
const GROUND_MID: Vector2 = Vector2(1100.0, 1220.0)

var fails: int = 0
var skips: int = 0
var verbose: bool = false
var film: String = ""                 # 싸움을 찍어 둘 폴더. 적지 않으면 찍지 않는다
var batch: AuditRuns = AuditRuns.new()
var builds: Array = []
var cases: Array = []
var _plats: Array = []
var _bot: Node = null
var _st: Run = null
var _stage: Node = null
var _boss: BossSentinel = null
var _p: Player = null

# 한 판에서 센 것
class Run extends RefCounted:
	var t: float = 0.0
	var kill_t: float = -1.0
	var ours_t: Array = []               # 증기를 이어받은(끊기로 한 판이면 터뜨린) 때
	var fall_t: Array = []               # 떨어진 때
	var phase_t: Dictionary = {}         # 페이즈가 시작된 때
	var end_t: float = -1.0              # 자폭이 시작된 때
	var gun: int = 0                     # 총으로 깎은 체력
	var gun_down: int = 0                # 그 가운데 누워 있을 때 깎은 것
	var steam: int = 0                   # 떨어지면서 빠진 체력
	var open_t: float = 0.0              # 총알이 닿는 자리에서 보스를 보고 있던 시간
	var hits: int = 0
	var dmg: int = 0
	var deaths: int = 0
	var src: Dictionary = {}
	var seen: Dictionary = {}            # 패턴마다 본 횟수
	var max_hp: int = 0
	var lunge_marker_t: float = -99.0
	var lunge_marker_pos: Vector2 = Vector2.INF

func _build_defs() -> Dictionary:
	# standard 는 SENTINEL 의 방에 닿을 때쯤의 판이다. 셋째 단계는 막 4부터 나오므로(SkillTreeData.OPEN_ACT) 둘째 단계까지만 고른 열세 장이다.
	return {"standard": {"label": "standard", "picks": GameState.STANDARD_BUILD_LV18.slice(0, 13)}, "base": {"label": "base", "picks": []}}

func _check(label: String, ok: bool, detail: String = "") -> void:
	print("[AUDIT] %s %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		fails += 1

func _skip(label: String, reason: String) -> void:
	print("[AUDIT] SKIP %s 재지 못함: %s" % [label, reason])
	skips += 1

func _info(line: String) -> void:
	print("[AUDIT] %s" % line)

func _vlog(line: String) -> void:
	if verbose:
		print("[AUDIT:v] %6.2f %s" % [_st.t if _st != null else 0.0, line])

# ─── 시작 ───

func _ready() -> void:
	GameState.persist_blocked = true
	verbose = OS.get_environment("AUDIT_VERBOSE") == "1"
	film = OS.get_environment("AUDIT_FILM")
	if film != "":
		DirAccess.make_dir_recursive_absolute(film)
	var defs: Dictionary = _build_defs()
	for key in _list("AUDIT_BUILDS", "base,standard"):
		if defs.has(key):
			builds.append(defs[key])
	cases = _list("AUDIT_CASES", "STEAM,GUN,BURN,LAST,STORY,HURTS")
	_load_lab_platforms()
	var budget: float = 200.0 + (60.0 if batch.only < 0 else 0.0)
	for c in cases:
		if c in PLAYS and not (batch.dir != "" and batch.only < 0):
			budget += (TIME_CAP + 10.0) * builds.size() * (1 if batch.only >= 0 else batch.starts)
	get_tree().create_timer(budget).timeout.connect(func() -> void:
		print("[AUDIT] WATCHDOG %.0f초. 그때까지 %d FAIL" % [budget, fails])
		get_tree().quit(2))
	await get_tree().process_frame
	_info("builds=%s cases=%s" % [str(builds.map(func(b: Dictionary) -> String: return str(b["label"]))), str(cases)])
	for b: Dictionary in builds:
		var mean: Dictionary = {}
		for c in PLAYS:
			if cases.has(c):
				mean[c] = await _plays(b, c)
		if batch.only < 0 and float(mean.get("STEAM", 0.0)) > 0.0 and float(mean.get("GUN", 0.0)) > 0.0:
			_check("%s 증기를 쓰면 눈에 띄게 빠르다" % b["label"], float(mean["GUN"]) >= float(mean["STEAM"]) * STEAM_GAIN, "총만 %.1f초, 증기 %.1f초" % [mean["GUN"], mean["STEAM"]])
	if cases.has("LAST"):
		await _audit_last(defs["standard"])
	if cases.has("STORY"):
		await _audit_story(defs["base"])
	if cases.has("HURTS"):
		await _audit_hurts(defs["standard"])
	if batch.only >= 0 and fails == 0:
		_info("%d번 판을 적었다" % batch.only)
	else:
		_info("ALL PASS (%d SKIP)" % skips if fails == 0 else "%d FAIL (%d SKIP)" % [fails, skips])
	get_tree().quit(0 if fails == 0 else 1)

func _list(key: String, fallback: String) -> Array:
	var v: String = OS.get_environment(key)
	return Array((fallback if v == "" else v).split(",", false)).map(func(s: String) -> String: return s.strip_edges())

func _load_lab_platforms() -> void:
	for pd: Dictionary in MapData._lab().get("platforms", []):
		var pos: Vector2 = pd["pos"]
		if pos.y < GROUND_Y - 1.0:
			_plats.append({"x": pos.x, "top": pos.y - PLATFORM_HALF_THICK, "half": float(pd["w"]) * 0.5})
	_plats.append({"x": 1100.0, "top": GROUND_Y, "half": 1100.0})

# ─── 방을 열고 닫기 ───

func _boot(b: Dictionary, phase: int = 0, story: bool = false, start: int = 0, held: int = 1) -> bool:
	batch.reseed(start)
	GameState.start_main_game()
	GameState.skills = GameState.STARTING_SKILLS.duplicate()
	GameState.player_max_hp = 3
	GameState.overflow_hp_bonus = 0
	for pick in b["picks"]:
		GameState.add_skill(str(pick))
	GameState.player_level = 99              # 레벨업 화면이 끼어들지 않게
	GameState.player_hp = GameState.effective_max_hp()
	GameState.story_mode = story
	GameState.debug_invincible = false
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.current_stage = 8
	for rd: Dictionary in RouteData.ALL_ROUTES:
		if str(rd.get("id", "")) == "route_lab":
			GameState.record_route_choice(rd, "")
	GameState.current_segment = 0
	GameState.held["steam"] = held
	GameState.boss_intro_seen_run = true
	GameState.boss_phase_reached = phase
	GameState.boss_holes = [[], [], [480], [480, 1720]][phase]
	GameState.playground_active = true       # 장면이 넘어가지 않게
	_stage = (load(STAGE_SCENE) as PackedScene).instantiate()
	add_child(_stage)
	get_tree().paused = false
	for i in 50:
		await get_tree().process_frame
	var sd: Node = _stage.get("sentinel_director")
	_boss = sd.get("boss") as BossSentinel if sd != null else null
	_p = get_tree().get_first_node_in_group("player") as Player
	if _boss == null or _p == null:
		_check("방이 열리고 보스가 선다", false)
		return false
	_stage.set("death_transition_enabled", false)
	AuditRuns.outlive_death(_p)
	_boss.killed.disconnect(Callable(sd, "_on_boss_killed"))
	_st = Run.new()
	_st.max_hp = _boss.max_hp
	_st.phase_t[_boss.phase] = 0.0
	_listen()
	return true

func _teardown() -> void:
	for id in RoomPages.unlisted(GameState.current_route_id, GameState.current_segment):
		_check("구운 그림이 미리 받을 목록(RoomPages.needs)에 있다", false, str(id))
	if is_instance_valid(_bot):
		_bot.queue_free()
	_bot = null
	for act in ["move_left", "move_right", "jump", "attack", "dash", "skill", "move_down"]:
		Input.action_release(act)
	get_tree().paused = false
	Engine.time_scale = 1.0
	GameState.restrict_combat_input = false
	GameState.boss_phase_reached = 0
	GameState.boss_holes = []
	GameState.playground_active = false
	GameState.story_mode = false
	if is_instance_valid(_stage):
		_stage.queue_free()
	_stage = null
	_boss = null
	_p = null
	await get_tree().process_frame
	await get_tree().process_frame

func _see(what: String) -> void:
	_st.seen[what] = int(_st.seen.get(what, 0)) + 1
	_vlog(what)

func _listen() -> void:
	var st: Run = _st
	_boss.killed.connect(func(_at: Vector2) -> void: st.kill_t = st.t)
	_boss.phase_changed.connect(func(n: int) -> void:
		st.phase_t[n] = st.t
		_vlog("페이즈 %d, 체력 %d/%d" % [n, _boss.hp, _boss.max_hp]))
	_boss.fell.connect(func(_at: Vector2) -> void:
		st.fall_t.append(st.t)
		_vlog("떨어졌다, 체력 %d/%d" % [_boss.hp, _boss.max_hp]))
	_boss.self_destruct_started.connect(func() -> void:
		st.end_t = st.t
		_see("자폭"))
	_boss.sweep_pass_started.connect(func(_i: int, _y: float) -> void: _see("돌진"))
	_boss.bomb_pair_dropped.connect(func() -> void: _see("폭탄"))
	_boss.lunge_slam.connect(func(_at: Vector2) -> void: _see("급습"))
	_boss.lunge_marker.connect(func(at: Vector2) -> void:
		st.lunge_marker_t = st.t
		st.lunge_marker_pos = at)
	for g in _holes():
		(g as SentinelSteam).box.cut.connect(func() -> void:
			st.ours_t.append(st.t)
			_vlog("배전함 x=%d" % int(g.x)))
	_p.damaged.connect(_on_hurt)

func _holes() -> Array:
	var hall := _stage.get("hall") as CutRoom
	return hall.devices.filter(func(d: Node2D) -> bool: return d is SentinelSteam) if hall != null else []

var _hp_was: int = 0

func _on_hurt() -> void:
	var d: int = _hp_was - GameState.player_hp
	if d > 0:
		_st.hits += 1
		_st.dmg += d
		_st.src[GameState.hurt_by] = int(_st.src.get(GameState.hurt_by, 0)) + 1
		_vlog("%s에 맞음, 요원 %s" % [GameState.hurt_by, str(_p.global_position.round())])
	if GameState.player_hp <= 0:
		_st.deaths += 1
		GameState.player_hp = GameState.effective_max_hp()      # 쓰러져도 판을 이어 끝까지 잰다
	_hp_was = GameState.player_hp

# 한 틱을 재고 넘긴다. 보스의 체력이 준 까닭은 떨어지는 순간인가로 가른다.
func _tick() -> void:
	if verbose and is_instance_valid(_boss) and Engine.get_physics_frames() % 60 == 0:
		_vlog("요원 %s 보스 %s 상태 %d 체력 %d 봇 %s %s 함 %s" % [str(_p.global_position.round()), str(_boss.global_position.round()), _boss._sweep_state, _boss.hp, str(_bot.get("evade_kind")), str(_bot.get("target")), str(_holes().map(func(g: SentinelSteam) -> int: return g.box.left if not g.box.done else -1))])
	var was: int = _boss.hp if is_instance_valid(_boss) else 0
	var fell: int = _st.fall_t.size()
	await get_tree().physics_frame
	_st.t += get_physics_process_delta_time()
	if not is_instance_valid(_boss):
		return
	var lost: int = maxi(0, was - _boss.hp)
	if _st.fall_t.size() > fell:
		_st.steam += lost
	else:
		_st.gun += lost
		if _boss.down != 0:
			_st.gun_down += lost
	if _geo_hit(_p.global_position + Vector2(13.0 * float(_p.facing), -31.0), _boss.global_position) and signf(_boss.global_position.x - _p.global_position.x) == float(_p.facing):
		_st.open_t += get_physics_process_delta_time()

# ─── 봇이 물어보는 것 ───

func _fan_half_rad() -> float:
	return [0.0, FAN_HALF_RAD_MS1, FAN_HALF_RAD, FAN_HALF_RAD][clampi(GameState.get_skill_tier("multishot"), 0, 3)]

# 총구가 muzzle 에 있을 때 총알 하나라도 보스에 닿는가.
func _geo_hit(muzzle: Vector2, boss_pos: Vector2) -> bool:
	var d: float = absf(boss_pos.x - muzzle.x)
	if d > (BULLET_RANGE_MS3 if GameState.get_skill_tier("multishot") >= 3 else BULLET_RANGE):
		return false
	return absf(boss_pos.y - muzzle.y) <= BOSS_HALF_H + BULLET_HALF_H + d * tan(_fan_half_rad())

# 불길(BossSentinel._SweepTrail) 안에 선 자리인가.
func _inside_trail(n: Node2D, pos: Vector2) -> bool:
	var y: float = n.get("band_y")
	var hh: float = n.get("half_h")
	return pos.x >= minf(n.get("x0"), n.get("x1")) and pos.x <= maxf(n.get("x0"), n.get("x1")) and pos.y >= y - hh and pos.y - 44.0 <= y + hh

# ─── 봇 ───

class _BotBase extends Node:
	var p: CharacterBody2D = null
	var boss: Node2D = null
	var audit: Node = null
	var pulses: Dictionary = {}
	var clock: float = 0.0
	var evading: bool = false
	var last_geo_ok: bool = false

	func pulse(action: String, ticks: int = 2) -> void:
		if pulses.has(action):
			return
		Input.action_press(action)
		pulses[action] = ticks

	func _tick_pulses() -> void:
		for k in pulses.keys():
			var left: int = int(pulses[k]) - 1
			if left <= 0:
				Input.action_release(str(k))
				pulses.erase(k)
			else:
				pulses[k] = left

	func release_all() -> void:
		for act in ["move_left", "move_right", "jump", "attack", "dash", "skill", "move_down"]:
			Input.action_release(act)
		pulses.clear()

	func _exit_tree() -> void:
		release_all()

	func alive() -> bool:
		return p != null and is_instance_valid(p) and boss != null and is_instance_valid(boss) and boss.get("dead") != true

	func muzzle() -> Vector2:
		return p.global_position + Vector2(13.0 * float(int(p.get("facing"))), -31.0)

	func face_boss() -> void:
		p.set("facing", 1 if boss.global_position.x >= p.global_position.x else -1)

	func move_dir(dir: int) -> void:
		if dir > 0:
			Input.action_release("move_left")
			Input.action_press("move_right")
		elif dir < 0:
			Input.action_release("move_right")
			Input.action_press("move_left")
		else:
			Input.action_release("move_left")
			Input.action_release("move_right")

# 한자리에 붙박인 봇. 자폭 시험에서만 쓴다.
class _StandBot extends _BotBase:
	var anchor: Vector2 = Vector2.ZERO
	func _physics_process(_delta: float) -> void:
		if alive():
			p.global_position = anchor
			p.velocity = Vector2.ZERO

# 피하면서 싸우는 봇. 정한 규칙대로만 움직인다.
#   쏘기는 상태가 아니라 자리로 정한다. 보스가 사거리 안이고 움직이는 쪽이 보스 쪽이면 걷거나 뛰거나 피하는 중에도 쏜다.
#   설 자리는 발판 단위로 고르고 서 있는 동안 바꾸지 않는다. 보스의 x 를 목표로 삼으면 매 프레임 길이 바뀌어 한 번도 닿지 못한다.
#   발판의 길은 가장 짧은 길로 찾고, 가장자리에서 뛴다. 불을 피할 때는 불 밖에 서면 된 것으로 친다.
class _DodgeBot extends _BotBase:
	const KEEP_MIN: float = 170.0        # 팔이 닿지 않는 거리
	const KEEP_MAX: float = 400.0
	const SWEEP_BAND: float = 60.0
	const FIRE_HALF_W: float = 75.0
	const FIRE_ESCAPE: float = 160.0
	const MISSILE_NEAR: float = 200.0
	const LUNGE_NEAR: float = 170.0
	const DEBRIS_ESCAPE: float = 80.0
	const UP_REACH: float = 280.0
	const EVADE_TIMEOUT: float = 4.0
	var st: RefCounted = null            # _RunState(공유 스캔 결과, 시그널 시각)
	var plats: Array = []
	var target: Vector2 = Vector2.INF
	var evade_kind: String = ""
	var evade_prio: int = 0
	var evade_t0: float = 0.0
	var _sd_started_t: float = -1.0
	var _sd_prev_active: bool = false
	var climb_path: Array = []
	var climb_done_t: float = -1.0
	var _lunge_handled_t: float = -99.0
	var _air_jump_cd: float = 0.0
	var _stuck_t: float = 0.0
	var script_mode: String = ""         # 자폭과 급습 시험에서 정해진 동작만 할 때. flee 달아나기, climb 오르기, lunge_stay 제자리, lunge_dash 대시
	var plan: String = "GUN"             # STEAM 증기로 꾄다, BURN 때를 맞춰 배전함을 쏜다, GUN 총만 쓴다
	var aim_box: CutBox = null           # 지금 쏘려는 배전함
	var hold_fire: bool = false          # 배전함에 마지막 한 발을 남겨 두고 기다린다
	var script_t0: float = -1.0
	var _flee_dash_t: float = 0.0
	var combat_enabled: bool = true
	var firing: bool = false             # 이 프레임 방아쇠(조준 일치 + 기하), 가동률 표본
	var _face_lock_t: float = 0.0        # 대시 직후 facing 고정(대시 속도는 매 프레임 facing을 읽는다)
	var _perch: Dictionary = {}          # 현재 사격 자리 발판 {top, lo, hi, x, half}
	const PERCH_MIN_SAFE_W: float = 30.0
	const FIRE_CUT_HALF: float = 80.0    # 불 반폭 75 + 여유
	const HOP_MAX_GAP: float = 260.0     # 발판 간 수평 틈 상한(2단 점프, 상승 190에서도 240×1.0s)
	const HOP_RISE_MIN: float = 20.0
	const HOP_RISE_MAX: float = 190.0
	const DROP_MAX_GAP: float = 60.0     # 내림 간선 수평 틈 상한(걸어서 떨어지는 거리)

	func _physics_process(delta: float) -> void:
		clock += delta
		_tick_pulses()
		_air_jump_cd = maxf(0.0, _air_jump_cd - delta)
		_face_lock_t = maxf(0.0, _face_lock_t - delta)
		if not alive():
			release_all()
			firing = false
			return
		var feet: Vector2 = p.global_position
		if script_mode != "":
			_scripted(feet, delta)
			return
		_track_sd(feet)
		_decide(feet)
		if evading:
			var reached: bool = _nav_to(target, delta)
			# 불 이탈은 "불 밖에 섰다"가 곧 성공(목표 x 정확 도달이 아니라), 사람은 한 발 비키고 다시 쏜다.
			if not reached and evade_kind == "fire" and p.is_on_floor() and not _in_fire(feet, FIRE_HALF_W + 16.0):
				reached = true
				move_dir(0)
			# 폭탄은 한 걸음 비키면 그만이다. 뛰어 올라 피하려다 제자리에서 맴돌지 않는다
			if not reached and evade_kind == "bomb" and (absf(feet.x - target.x) < 16.0 or clock - evade_t0 > 0.7):
				reached = true
				move_dir(0)
			if reached or clock - evade_t0 > EVADE_TIMEOUT:
				evading = false
				evade_kind = ""
				evade_prio = 0
				target = Vector2.INF
				move_dir(0)
		elif combat_enabled:
			_combat(feet, delta)
		_missile_check(feet)
		_lunge_check(feet)
		if combat_enabled:
			_update_fire(feet)
		else:
			Input.action_release("attack")
			firing = false

	# 방아쇠, 다음 프레임 Player facing(이동 입력이 있으면 그 방향, 없으면 봇이 보스 쪽으로 둔다)으로 총구를 잡고
	# 보스가 기하 안(사거리, 부채꼴 반각, 탄 반높이)이면 쏜다, 이동, 점프, 회피 상태와 무관, 등 뒤로는 안 쏜다.
	func _update_fire(feet: Vector2) -> void:
		if is_instance_valid(aim_box) and not evading:
			var to: float = aim_box.global_position.x - feet.x
			p.set("facing", 1 if to >= 0.0 else -1)
			firing = not hold_fire and absf(to) < 470.0 and absf(feet.y - 1220.0) < 8.0
			if firing:
				Input.action_press("attack")
			else:
				Input.action_release("attack")
			return
		var bpos: Vector2 = boss.global_position
		var toward: int = 1 if bpos.x >= feet.x else -1
		var axis: int = 0
		if Input.is_action_pressed("move_right"):
			axis = 1
		elif Input.is_action_pressed("move_left"):
			axis = -1
		var face: int = int(p.get("facing"))
		var aim_ok: bool = false
		if _face_lock_t > 0.0:
			aim_ok = false
		elif axis == 0:
			face = toward
			p.set("facing", toward)
			aim_ok = true
		else:
			face = axis
			aim_ok = axis == toward
		var mz: Vector2 = feet + Vector2(13.0 * float(face), -31.0)
		var geo: bool = audit != null and audit.call("_geo_hit", mz, bpos) == true
		last_geo_ok = geo
		firing = aim_ok and geo
		if firing:
			Input.action_press("attack")
		else:
			Input.action_release("attack")

	# 발밑 불 판정(x 반폭 half_w, y ∈ [surface-36, surface+8]).
	func _in_fire(pos: Vector2, half_w: float) -> bool:
		for n in get_tree().get_nodes_in_group("fire_patch"):
			if n is Node2D:
				var fp: Vector2 = (n as Node2D).global_position
				if absf(pos.x - fp.x) <= half_w and pos.y >= fp.y - 36.0 and pos.y <= fp.y + 8.0:
					return true
		return false

	# 발이 닿아 있는 발판 {top, lo, hi(걸을 수 있는 x 범위, 가장자리 20 안쪽), x, half}, 없으면 {}.
	func _platform_at(feet: Vector2) -> Dictionary:
		for pl in plats:
			var pd: Dictionary = pl
			var top: float = float(pd["top"])
			var half: float = float(pd["half"])
			var x: float = float(pd["x"])
			if absf(feet.y - top) <= 8.0 and absf(feet.x - x) <= half + 2.0:
				return {"top": top, "lo": maxf(x - half + 20.0, 120.0), "hi": minf(x + half - 20.0, 2080.0), "x": x, "half": half}
		return {}

	func _on_platform(feet: Vector2, pd: Dictionary) -> bool:
		if pd.is_empty():
			return false
		var top: float = float(pd["top"])
		# 그 위에서 점프 중(≤ 230 위)도 "그 자리"로 본다, 점프샷 중에 자리를 갈아타지 않게.
		return feet.y <= top + 24.0 and feet.y >= top - 230.0 and absf(feet.x - float(pd["x"])) <= float(pd["half"]) + 30.0

	# ── 위협 평가, 우선순위 높은 요청이 진행 중 회피를 덮는다 ──
	func _request(kind: String, prio: int, tgt: Vector2) -> void:
		if evading and evade_prio > prio:
			return
		if evading and evade_kind == kind and target.distance_to(tgt) < 40.0:
			return
		evading = true
		evade_kind = kind
		evade_prio = prio
		target = tgt
		evade_t0 = clock

	func _track_sd(feet: Vector2) -> void:
		var active: bool = boss.get("self_destruct_active") == true
		if active and not _sd_prev_active:
			_sd_started_t = clock
			climb_path.clear()
			climb_done_t = -1.0
		_sd_prev_active = active
		if not active:
			return
		if clock - _sd_started_t < 0.6:
			return
		var band_y: float = 900.0
		if audit != null:
			band_y = BossSentinel.SD_BAND_Y
		if feet.y >= band_y - 4.0:
			if climb_path.is_empty():
				climb_path = _build_climb_path(feet, band_y)
			if not climb_path.is_empty():
				var nxt: Vector2 = climb_path[0]
				if feet.distance_to(nxt) < 26.0 and p.is_on_floor():
					climb_path.pop_front()
					if not climb_path.is_empty():
						nxt = climb_path[0]
				_request("sd_climb", 9, nxt)
		elif climb_done_t < 0.0 and _sd_started_t >= 0.0:
			climb_done_t = clock - _sd_started_t

	func _decide(feet: Vector2) -> void:
		var sw: int = int(boss.get("_sweep_state"))
		var bpos: Vector2 = boss.global_position
		# 스윕 예고/패스, 예고 고도(+42 = 발 기준)와 60 안이면 다른 발판으로.
		if sw == 1 or sw == 2 or sw == 4:
			var sweep_y_feet: float = float(boss.get("_sweep_y")) + 42.0
			if absf(feet.y - sweep_y_feet) < SWEEP_BAND:
				_request("sweep", 7, _other_platform(feet, sweep_y_feet, SWEEP_BAND))
		# 김 꼬리 밴드 안 → 이탈(위 발판 우선).
		for n in get_tree().get_nodes_in_group("sweep_trail"):
			if n is Node2D and audit != null and audit.call("_inside_trail", n, feet) == true:
				var by_v: Variant = (n as Node).get("band_y")
				var band_feet: float = (float(by_v) if by_v != null else (n as Node2D).global_position.y) + 28.0
				_request("trail", 6, _other_platform(feet, band_feet, 60.0))
				break
		# 떠서 다가온 보스의 몸
		if sw == 0 and int(boss.get("down")) == 0 and p.is_on_floor():
			var gap: Vector2 = feet + Vector2(0.0, -28.0) - bpos
			if absf(gap.x) < 130.0 and absf(gap.y) < 95.0:
				var out: float = 1.0 if gap.x >= 0.0 else -1.0
				_request("body", 3, _lateral_target(feet, bpos.x + out * 260.0, bpos.x, 150.0))
		# 옛 VEIL 이 뿜으려는 구멍 위에 있다
		for n in get_tree().get_nodes_in_group("steam_vent"):
			var v := n as SteamVent
			if v != null and not v.ours and not v.dark and v._beat < SteamVent.TELEGRAPH + SteamVent.BURST and absf(feet.x - v.global_position.x) < 54.0 and feet.y > v.global_position.y - v.height:
				_request("steam", 5, _lateral_target(feet, v.global_position.x + _side_with_room(feet.x, 90.0) * 90.0, v.global_position.x, 54.0))
				break
		# 머리 위로 떨어지는 폭탄
		for n in get_tree().get_nodes_in_group("bomb"):
			var at: Vector2 = (n as Node2D).global_position
			if p.is_on_floor() and absf(feet.x - at.x) < 84.0 and at.y < feet.y and at.y > feet.y - 420.0:
				_request("bomb", 4, _lateral_target(feet, at.x + (1.0 if feet.x >= at.x else -1.0) * 110.0, at.x, 84.0))
				break
		# 불 장판, 발밑 판정 안이면 수평 160 이탈, 목표는 서 있는 발판 안으로(발판 밖 목표 = 낙하)
		# 이 발판에 설 자리가 없으면 다른 발판으로. 공중(점프 중 띠 통과)에서는 요청하지 않는다, 허공 목표로 점프 호를 버렸다.
		for n in get_tree().get_nodes_in_group("fire_patch"):
			if not p.is_on_floor():
				break
			if n is Node2D:
				var fp: Vector2 = (n as Node2D).global_position
				if absf(feet.x - fp.x) <= FIRE_HALF_W and feet.y >= fp.y - 36.0 and feet.y <= fp.y + 8.0:
					var side3: float = _side_with_room(feet.x, FIRE_ESCAPE)
					_request("fire", 4, _lateral_target(feet, fp.x + side3 * FIRE_ESCAPE, fp.x, FIRE_HALF_W + 16.0))
					break
		# 잔해 마커(TELE), 내 발판 위 내 x 근방이면 x 이탈 80.
		for n in get_tree().get_nodes_in_group("falling_debris"):
			if n is FallingDebris and int((n as Node).get("_state")) == FallingDebris.S.TELE:
				var dx2: float = float((n as Node).get("_drop_x"))
				var ly: float = float((n as Node).get("_land_y"))
				if absf(feet.x - dx2) <= 50.0 and absf(feet.y - ly) <= 24.0:
					var side4: float = _side_with_room(feet.x, DEBRIS_ESCAPE)
					_request("debris", 3, _lateral_target(feet, dx2 + side4 * DEBRIS_ESCAPE, dx2, 60.0))
					break

	# 수평 이탈 목표를 서 있는 발판 안으로 클램프, 발판 안에서 위험 반경(avoid_x ± avoid_r)을 못 벗어나거나 그 자리가 불이면
	# 반대쪽, 그래도 안 되면 다른 발판(위 280 안 우선, 아니면 아래). 공중이면 그대로(발판 미상).
	func _lateral_target(feet: Vector2, tx: float, avoid_x: float, avoid_r: float) -> Vector2:
		var cur: Dictionary = _platform_at(feet)
		if cur.is_empty():
			return Vector2(tx, feet.y)
		var lo: float = float(cur["lo"])
		var hi: float = float(cur["hi"])
		var cx: float = clampf(tx, lo, hi)
		if absf(cx - avoid_x) >= avoid_r and not _in_fire(Vector2(cx, feet.y), FIRE_HALF_W + 8.0):
			return Vector2(cx, feet.y)
		var ox: float = clampf(avoid_x - (tx - avoid_x), lo, hi)
		if absf(ox - avoid_x) >= avoid_r and not _in_fire(Vector2(ox, feet.y), FIRE_HALF_W + 8.0):
			return Vector2(ox, feet.y)
		return _other_platform(feet, feet.y, 20.0)

	# 미사일, 200px 안 접근 중이면 jump 1틱(두 볼리 = 두 번째도 jump, 대시 쿨 0.56 미충족).
	func _missile_check(feet: Vector2) -> void:
		var list: Array = get_tree().get_nodes_in_group("boss_missile")
		if list.is_empty():
			var stage: Node = boss.get_parent()
			if stage != null:
				for c in stage.get_children():
					var scr: Script = (c as Node).get_script() as Script
					if scr != null and str(scr.resource_path).ends_with("BossMissile.gd"):
						list.append(c)
		for m in list:
			if not (m is Node2D) or not is_instance_valid(m):
				continue
			var v_v: Variant = (m as Node).get("velocity")
			if not (v_v is Vector2):
				continue
			var to_me: Vector2 = (feet + Vector2(0.0, -28.0)) - (m as Node2D).global_position
			if to_me.length() < MISSILE_NEAR and (v_v as Vector2).dot(to_me) > 0.0:
				pulse("jump", 1)

	# 급습 마커, 마커와 x 거리 < 170이면 반대 방향 dash 1회(쿨 확인).
	func _lunge_check(feet: Vector2) -> void:
		if st == null:
			return
		var mt: float = float(st.get("lunge_marker_t"))
		if mt < 0.0 or clock - _lunge_handled_t < 2.0:
			return
		if st.get("t") == null or float(st.get("t")) - mt > 0.9:
			return
		var mpos: Variant = st.get("lunge_marker_pos")
		if not (mpos is Vector2) or (mpos as Vector2) == Vector2.INF:
			return
		if absf(feet.x - (mpos as Vector2).x) < LUNGE_NEAR and float(p.get("dash_cd")) <= 0.0:
			_lunge_handled_t = clock
			p.set("facing", -1 if boss.global_position.x >= feet.x else 1)
			_face_lock_t = 0.25   # 대시 동안 facing 고정(조준 복귀가 대시를 보스 쪽으로 되돌리던 결함)
			pulse("dash", 2)

	# 평시, 사격 자리(perch = 불 장판을 뺀 설 자리가 남은 가장 높은 발판, 데크 2단 → 플레이트 → 데크 1단 순)로
	# 올라가 보스와 수평 120~400 유지, 기하가 닿지 않고 보스가 위면 점프샷(지상 점프 + 낙하 중 공중 점프).
	# 사격 자체는 _update_fire가 매 프레임 기하로 결정한다(이동, 점프, 회피 중 포함).
	# 보스는 P1 y 500 고정, P2+ 플레이어 발 -340(400~860 클램프)이라 데크 2단(516)에서 지상 사격, 점프샷이 닿는다
	# (구름, 폭탄 쌍, 불이 그 자리를 치는 것이 스펙의 교환). 기본 빌드(수평탄, 2단 점프)도 데크 2단이 유일한 자리.
	func _combat(feet: Vector2, delta: float) -> void:
		aim_box = null
		var bpos: Vector2 = boss.global_position
		var toward: int = 1 if bpos.x > feet.x else -1
		# 증기에 맞아 떨어진 보스는 바닥에서만 맞는다. 사람이라면 내려가 쏘므로 봇도 내려가 옆에 선다
		if boss.get("down") in [1, 2]:
			_perch = {}
			if feet.y < 1190.0:
				_nav_to(Vector2(clampf(bpos.x - float(toward) * 200.0, 140.0, 2060.0), 1220.0), delta)
			else:
				_hold_range(feet, bpos, toward, 120.0, 2080.0)
			return
		if _lure(feet, delta):
			return
		# 급습하는 보스는 스스로 요원의 높이까지 내려온다. 높은 데를 찾아다니지 않고 바닥에서 피하고 쏜다
		if int(boss.get("phase")) >= 3:
			_perch = {}
			if feet.y < 1200.0 and p.is_on_floor():
				_nav_to(Vector2(clampf(feet.x, 700.0, 1500.0), 1220.0), delta)
			else:
				_hold_range(feet, bpos, toward, 120.0, 2080.0)
			return
		var perch: Dictionary = _choose_perch(feet)
		var lo: float = 120.0
		var hi: float = 2080.0
		var on_perch: bool = true
		if not perch.is_empty():
			lo = float(perch["lo"])
			hi = float(perch["hi"])
			# 자리에 "있다" = 발판 위에 섰거나(y 24 안) 발판 x 범위 안쪽 공중(점프샷), 옆에서 접근 중인 공중은 아니다
			# (접근 점프 중에 거리 유지 로직이 발판 밖이라며 이동을 끊어 틈에 떨어졌다).
			var over_x: bool = absf(feet.x - float(perch["x"])) <= float(perch["half"]) - 8.0
			var top: float = float(perch["top"])
			on_perch = (p.is_on_floor() and absf(feet.y - top) <= 24.0 and absf(feet.x - float(perch["x"])) <= float(perch["half"]) + 2.0) \
				or (not p.is_on_floor() and over_x and feet.y <= top + 24.0 and feet.y >= top - 230.0)
		if not on_perch:
			# 발판의 가장 가까운 지점으로, 보스 x를 목표에 넣지 않는다(추적 보스 = 매 프레임 경로 재계산).
			_nav_to(Vector2(clampf(feet.x, lo, hi), float(perch["top"])), delta)
			return
		_hold_range(feet, bpos, toward, lo, hi)
		_jump_shot(feet, bpos)

	# 증기로 꾄다. 남은 구멍이 없으면 총으로 싸운다.
	func _lure(feet: Vector2, delta: float) -> bool:
		if plan == "GUN" or boss.get("self_destruct_active") == true:
			return false
		var g: SentinelSteam = null
		for h: SentinelSteam in audit.call("_holes"):
			if h.alive() and (g == null or absf(h.x - feet.x) < absf(g.x - feet.x)):
				g = h
		if g == null:
			return false
		_perch = {}
		var inward: float = 1.0 if g.x < 1100.0 else -1.0
		if plan == "STEAM" and not g.ours:
			_nav_to(Vector2(g.box.home.x + inward * 20.0, 1220.0), delta)      # 다가가서 손을 댄다
			return true
		# 보스가 구멍을 지나야 저에게 닿는 쪽에 선다
		var beyond: float = -1.0 if boss.global_position.x > g.x else 1.0
		if plan == "BURN":
			# 구멍 곁에 서서 두 발을 먼저 맞혀 두고, 보스가 구멍 위에 왔을 때 마지막 한 발을 쏜다
			if _nav_to(Vector2(g.x + beyond * 80.0, 1220.0), delta) and not g.box.done:
				aim_box = g.box
				var soon: float = boss.global_position.x + float((boss.get("velocity") as Vector2).x) * 0.35
				hold_fire = g.box.left <= 1 and not (absf(soon - g.x) < 60.0 or absf(boss.global_position.x - g.x) < 50.0)
			return true
		_nav_to(Vector2(g.x + beyond * 110.0, 1220.0), delta)
		return true

	# 수평 거리 유지, 120 안이면 물러서고 400 밖이면 다가간다, 구간 끝(발판 끝, 불 앞)이면 멈춰서 쏜다
	# (보스 아래 통과는 접촉 피해, 사람은 안 한다).
	func _hold_range(feet: Vector2, bpos: Vector2, toward: int, lo: float, hi: float) -> void:
		var d: float = absf(bpos.x - feet.x)
		var dir: int = 0
		if d > KEEP_MAX:
			dir = toward
		elif d < KEEP_MIN:
			dir = -toward
		if dir != 0:
			var nx: float = feet.x + float(dir) * 30.0
			if nx < lo or nx > hi or _in_fire(Vector2(nx, feet.y), FIRE_HALF_W + 8.0):
				dir = 0
		move_dir(dir)

	# 점프샷, 보스 쪽 총구로 기하가 안 닿고 보스가 위(≤ 300)면 지상 점프, 낙하 중이면 공중 점프 1회.
	func _jump_shot(feet: Vector2, bpos: Vector2) -> void:
		var toward: int = 1 if bpos.x >= feet.x else -1
		var mz: Vector2 = feet + Vector2(13.0 * float(toward), -31.0)
		var d: float = absf(bpos.x - mz.x)
		if audit == null or d > KEEP_MAX + 60.0 or d < 130.0 or audit.call("_geo_hit", mz, bpos) == true:
			return
		var up: float = mz.y - bpos.y   # 보스가 위면 양수
		if up <= 0.0 or up > 300.0:
			return
		if p.is_on_floor():
			pulse("jump", 1)
		elif p.velocity.y > 20.0 and _air_jump_cd <= 0.0:
			pulse("jump", 1)
			_air_jump_cd = 0.22

	# 사격 자리, 서 있는(또는 그 위에서 뛰는) 자리는 유지, 아니면 지면 제외 가장 높은 발판 중 불 장판(x±80)을 뺀
	# 설 자리 ≥ 30이 남은 것, 반환 {top, lo, hi(걸을 수 있는 범위), x, half}.
	func _choose_perch(feet: Vector2) -> Dictionary:
		if not _perch.is_empty() and _on_platform(feet, _perch):
			return _perch
		var cands: Array = []
		for pl in plats:
			var pd: Dictionary = pl
			if float(pd["top"]) >= 1200.0:
				continue
			cands.append(pd)
		cands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["top"]) < float(b["top"]))
		for c in cands:
			var pd2: Dictionary = c
			if _safe_width(pd2) < PERCH_MIN_SAFE_W:
				continue
			var x: float = float(pd2["x"])
			var half: float = float(pd2["half"])
			_perch = {"top": float(pd2["top"]), "lo": x - half + 24.0, "hi": x + half - 24.0, "x": x, "half": half}
			return _perch
		return _perch   # 전부 불이면 직전 자리(빈 사전일 수 있음, 그때는 서 있는 곳에서 거리만 유지)

	# 발판에서 불 장판을 뺀 가장 넓은 연속 구간의 폭.
	func _safe_width(pd: Dictionary) -> float:
		var top: float = float(pd["top"])
		var lo: float = float(pd["x"]) - float(pd["half"]) + 24.0
		var hi: float = float(pd["x"]) + float(pd["half"]) - 24.0
		var segs: Array = [[lo, hi]]
		for f in get_tree().get_nodes_in_group("fire_patch"):
			if not (f is Node2D):
				continue
			var fp: Vector2 = (f as Node2D).global_position
			if absf(fp.y - top) > 20.0:
				continue
			var cut: Array = []
			for sg in segs:
				var a: float = float(sg[0])
				var b: float = float(sg[1])
				var fl: float = fp.x - FIRE_CUT_HALF
				var fr: float = fp.x + FIRE_CUT_HALF
				if fr <= a or fl >= b:
					cut.append([a, b])
					continue
				if fl > a:
					cut.append([a, fl])
				if b > fr:
					cut.append([fr, b])
			segs = cut
		var best: float = 0.0
		for sg in segs:
			best = maxf(best, float(sg[1]) - float(sg[0]))
		return best

	# 자폭 시나리오 전용, 기준점 = self_destruct_active true 에지(경보), 0.6s 반응 뒤 행동(봇 생성 시점
	# 기준이면 경보보다 먼저 움직여 등반 시간을 검증하지 못했다).
	#   flee: 보스 반대쪽 move + 0.56s마다 dash, climb: 3단 등반(climb_done_t = 경보 기준 완료 시각),
	#   lunge_stay: 아무것도 안 함, lunge_dash: 회피 봇의 _lunge_check 규칙 그대로(마커 170 안이면 반대 dash 1회).
	func _scripted(feet: Vector2, delta: float) -> void:
		if script_mode == "lunge_stay":
			return
		if script_mode == "lunge_dash":
			_lunge_check(feet)
			return
		if script_t0 < 0.0:
			if boss.get("self_destruct_active") != true:
				return
			script_t0 = clock
		if clock - script_t0 < 0.6:
			return
		if script_mode == "flee":
			var away: int = -1 if boss.global_position.x >= feet.x else 1
			p.set("facing", away)
			move_dir(away)
			_flee_dash_t += delta
			if _flee_dash_t >= 0.56:
				_flee_dash_t = 0.0
				pulse("dash", 2)
		elif script_mode == "climb":
			var band_y: float = 900.0
			if audit != null:
				band_y = BossSentinel.SD_BAND_Y
			if climb_path.is_empty() and climb_done_t < 0.0:
				climb_path = _build_climb_path(feet, band_y)
			if feet.y < band_y - 4.0 and p.is_on_floor() and climb_done_t < 0.0:
				climb_done_t = clock - script_t0
			if not climb_path.is_empty():
				if feet.distance_to(climb_path[0]) < 26.0 and p.is_on_floor():
					climb_path.pop_front()
				if not climb_path.is_empty():
					_nav_to(climb_path[0], delta)
				else:
					move_dir(0)
			else:
				move_dir(0)

	# ── 이동, 발판 기하 ──
	# 목표(발 좌표)로 이동, 한 점프(≤190) 이상 위면 중간 발판 경로를 깔아 단계별로, 아래면 가장자리 낙하/원웨이 통과.
	# 도달 시 true.
	var _path: Array = []
	var _path_drop: Array = []           # _path와 평행, 그 단이 내림(낙하/move_down)으로 닿는 단인가
	var _built_drop: Array = []          # _build_path_up 부산물
	var _path_goal: Vector2 = Vector2.INF
	func _nav_to(tgt: Vector2, delta: float) -> bool:
		var feet: Vector2 = p.global_position
		if absf(tgt.x - feet.x) < 16.0 and absf(tgt.y - feet.y) < 20.0 and p.is_on_floor():
			move_dir(0)
			_path.clear()
			_path_drop.clear()
			_path_goal = Vector2.INF
			return true
		# 한 번에 갈 수 있는 목표(190 안 위, 수평 틈 안) 만 직행, 아니면 발판 경로(140 위, 500 옆 목표에 직행해
		# 허공으로 뛰던 결함).
		var rise: float = feet.y - tgt.y
		var one_hop: bool = rise <= HOP_RISE_MAX and (rise <= HOP_RISE_MIN or absf(tgt.x - feet.x) <= HOP_MAX_GAP + 40.0)
		if not one_hop:
			# 경로 재계산, 목표 발판이 바뀌었거나(y 또는 x 240 이상) 떨어져서 첫 단이 한 점프(190) 밖으로 멀어졌을 때.
			# 이미 지나친(40 위에 선) 단은 버린다.
			# (내림 단은 위에 서 있는 것이 정상이라 버리지 않는다.)
			while not _path.is_empty() and p.is_on_floor() and feet.y <= float((_path[0] as Vector2).y) - 40.0 and _path_drop[0] != true:
				_path.pop_front()
				_path_drop.pop_front()
			var stale: bool = not _path.is_empty() and p.is_on_floor() and feet.y - float((_path[0] as Vector2).y) > 190.0
			var changed: bool = _path_goal == Vector2.INF or absf(_path_goal.y - tgt.y) > 24.0 or absf(_path_goal.x - tgt.x) > 240.0
			if changed or _path.is_empty() or stale:
				_path = _build_path_up(feet, tgt)
				_path_drop = _built_drop.duplicate()
				_path_goal = tgt
			if not _path.is_empty():
				if feet.distance_to(_path[0]) < 26.0 and p.is_on_floor():
					_path.pop_front()
					_path_drop.pop_front()
				if not _path.is_empty():
					_nav_step(_path[0], delta)
					return false
		else:
			_path.clear()
			_path_drop.clear()
			_path_goal = Vector2.INF
		_nav_step(tgt, delta)
		return false

	# 목표 발판까지 오르는 경로, 발판 그래프 최단 경로(다익스트라, 발판 ≈ 20개), 간선 = 20~190 위 + 수평 틈 ≤ 260
	# (2단 점프 기준). 그리디(단마다 최적)는 데크 2단 바로 아래 (1100,788)로 올라가 막혔다, 거기선 플레이트 600이 200 위,
	# 데크 1단 668은 555 옆이라 다음 단이 없다. 올바른 사다리 = 스텝 → 중층 → 상층(560/1640) → 데크 1단 → 플레이트 → 데크 2단.
	# 반환 = 발 좌표 웨이포인트 목록(각 단에서 다음 단에 가장 가까운 x, 마지막 단은 목표 x 클램프).
	func _build_path_up(feet: Vector2, goal: Vector2) -> Array:
		var n: int = plats.size()
		var goal_i: int = -1
		for i in n:
			var pd: Dictionary = plats[i]
			if absf(float(pd["top"]) - goal.y) <= 24.0 and absf(goal.x - float(pd["x"])) <= float(pd["half"]) + 30.0:
				goal_i = i
				break
		_built_drop.clear()
		if goal_i < 0:
			return []
		var dist: Array = []
		var prev: Array = []
		var done: Array = []
		for i in n:
			dist.append(1e18)
			prev.append(-1)
			done.append(false)
		# 시작 = 서 있는 발판(있으면, 그 발판의 오름, 내림 간선을 모두 쓴다), 공중이면 발 위치(점 구간)에서 오름 간선만.
		var cur: Dictionary = _platform_at(feet)
		var start_i: int = -1
		if not cur.is_empty():
			for i in n:
				var pd0: Dictionary = plats[i]
				if is_equal_approx(float(pd0["top"]), float(cur["top"])) and is_equal_approx(float(pd0["x"]), float(cur["x"])):
					start_i = i
					break
		if start_i >= 0:
			dist[start_i] = 0.0
		else:
			for i in n:
				var pd: Dictionary = plats[i]
				var rise: float = feet.y - float(pd["top"])
				if rise < HOP_RISE_MIN or rise > HOP_RISE_MAX:
					continue
				var gap: float = maxf(0.0, absf(feet.x - float(pd["x"])) - float(pd["half"]))
				if gap > HOP_MAX_GAP:
					continue
				dist[i] = gap + 40.0
		for _k in n:
			var u: int = -1
			var best: float = 1e18
			for i in n:
				if not done[i] and float(dist[i]) < best:
					best = float(dist[i])
					u = i
			if u < 0 or u == goal_i:
				break
			done[u] = true
			var pu: Dictionary = plats[u]
			var u_lo: float = float(pu["x"]) - float(pu["half"])
			var u_hi: float = float(pu["x"]) + float(pu["half"])
			for v in n:
				if done[v]:
					continue
				var pv: Dictionary = plats[v]
				var rise2: float = float(pu["top"]) - float(pv["top"])
				var v_lo: float = float(pv["x"]) - float(pv["half"])
				var v_hi: float = float(pv["x"]) + float(pv["half"])
				var gap2: float = maxf(0.0, maxf(v_lo - u_hi, u_lo - v_hi))
				var edge_cost: float
				if rise2 >= HOP_RISE_MIN and rise2 <= HOP_RISE_MAX:
					if gap2 > HOP_MAX_GAP:
						continue
					edge_cost = gap2 + 40.0
				elif rise2 <= -HOP_RISE_MIN and gap2 <= DROP_MAX_GAP:
					# 내림 간선(원웨이 발판, move_down 또는 가장자리 낙하), 막다른 발판((1100,788) = 데크 2단 바로 아래,
					# 위로 갈 단이 없다)에서 되돌아 내려오는 길(거기서 제자리 점프만 180초 했다).
					edge_cost = gap2 + 60.0 + absf(rise2) * 0.2
				else:
					continue
				var nd: float = float(dist[u]) + edge_cost
				if nd < float(dist[v]):
					dist[v] = nd
					prev[v] = u
		if float(dist[goal_i]) >= 1e17:
			return []   # _built_drop은 위에서 비웠다
		var chain: Array = []
		var ci: int = goal_i
		var guard: int = 0
		while ci >= 0 and guard < 32:
			guard += 1
			chain.push_front(ci)
			ci = int(prev[ci])
		var path: Array = []
		_built_drop.clear()
		var prev_top: float = feet.y
		for idx in chain.size():
			var pd3: Dictionary = plats[chain[idx]]
			var lo: float = float(pd3["x"]) - float(pd3["half"]) + 20.0
			var hi: float = float(pd3["x"]) + float(pd3["half"]) - 20.0
			_built_drop.append(float(pd3["top"]) > prev_top + 8.0)
			prev_top = float(pd3["top"])
			var px: float
			if idx == chain.size() - 1:
				px = clampf(goal.x, lo, hi)
			else:
				var nx_pd: Dictionary = plats[chain[idx + 1]]
				var n_lo: float = float(nx_pd["x"]) - float(nx_pd["half"]) + 20.0
				var n_hi: float = float(nx_pd["x"]) + float(nx_pd["half"]) - 20.0
				# 다음 단 구간에 가장 가까운 이 단의 점(겹치면 다음 단 중심 쪽, 떨어져 있으면 이 단의 가장자리).
				px = clampf(clampf(float(nx_pd["x"]), n_lo, n_hi), lo, hi)
			path.append(Vector2(px, float(pd3["top"])))
		return path

	var _dbg_tgt: Vector2 = Vector2.INF
	func _nav_step(tgt: Vector2, delta: float) -> void:
		_dbg_tgt = tgt
		var feet: Vector2 = p.global_position
		var dx: float = tgt.x - feet.x
		var dy: float = tgt.y - feet.y
		var x_tol: float = 6.0 if not p.is_on_floor() else 12.0
		if absf(dx) > x_tol:
			move_dir(1 if dx > 0.0 else -1)
			p.set("facing", 1 if dx > 0.0 else -1)
		else:
			move_dir(0)
		# 서 있는 발판의 가장자리(진행 방향 24px 앞이 발판 밖)인가, 위로든 아래로든 틈은 여기서 뛰어 건넌다.
		var at_edge: bool = false
		if p.is_on_floor() and absf(dx) > x_tol:
			var cur: Dictionary = _platform_at(feet)
			if not cur.is_empty():
				var nx: float = feet.x + (24.0 if dx > 0.0 else -24.0)
				at_edge = absf(nx - float(cur["x"])) > float(cur["half"]) - 4.0
		if dy < -20.0:
			if p.is_on_floor():
				# 먼저 걸어가 발판 아래 근처(140px, 점프 체공 0.77s × 240 = 185)에서 뛴다, 이른 점프는 호를 버린다.
				# 단, 서 있는 발판의 가장자리에 닿으면 거기서 뛴다(걸어서 떨어지던 원인).
				if at_edge or absf(dx) < 140.0 or (dy < -40.0 and absf(dx) < 60.0):
					pulse("jump", 1)
			elif p.velocity.y > 40.0 and feet.y > tgt.y + 10.0 and _air_jump_cd <= 0.0:
				pulse("jump", 1)
				_air_jump_cd = 0.22
		elif dy > 20.0:
			if p.is_on_floor() and absf(dx) < 40.0:
				pulse("move_down", 2)
			elif at_edge and absf(dx) > 60.0:
				pulse("jump", 1)   # 아래 발판이 옆에 떨어져 있다, 걸어 떨어지면 틈에 빠진다(데크 2단 → 플레이트 180)
			elif not p.is_on_floor() and absf(dx) > 60.0 and p.velocity.y > 40.0 and feet.y < tgt.y - 10.0 and _air_jump_cd <= 0.0:
				pulse("jump", 1)   # 공중 점프로 사거리 연장
				_air_jump_cd = 0.22
		# 막힘 감지, 전진 중 속도 0이면 점프.
		if absf(dx) > 12.0 and absf(p.velocity.x) < 18.0:
			_stuck_t += delta
			if _stuck_t > 0.35:
				pulse("jump", 1)
				_stuck_t = 0.0
		else:
			_stuck_t = 0.0

	# 밴드(발 기준 y ± band)를 벗어나는 다른 발판, 위 발판이 280 안이면 그쪽, 아니면 아래.
	func _other_platform(feet: Vector2, band_y: float, band: float) -> Vector2:
		var best_up: Dictionary = {}
		var best_up_d: float = 1e9
		var best_dn: Dictionary = {}
		var best_dn_d: float = 1e9
		for pl in plats:
			var pd: Dictionary = pl
			var top: float = float(pd["top"])
			if absf(top - band_y) < band + 10.0:
				continue
			var px: float = clampf(feet.x, float(pd["x"]) - float(pd["half"]) + 20.0, float(pd["x"]) + float(pd["half"]) - 20.0)
			var hd: float = absf(px - feet.x)
			# 보스 곁의 발판으로는 가지 않는다
			if absf(px - boss.global_position.x) < 150.0 and absf(top - 28.0 - boss.global_position.y) < 130.0:
				hd += 600.0
			if top < feet.y - 20.0 and feet.y - top <= UP_REACH:
				var score: float = hd + (feet.y - top) * 0.5
				if score < best_up_d:
					best_up_d = score
					best_up = {"x": px, "y": top}
			elif top > feet.y + 20.0:
				var score2: float = hd + (top - feet.y) * 0.3
				# 사격 자리로 한 번에 되돌아갈 수 없는 발판(막다른 (1100,788) 등)은 크게 미룬다, 거기로 떨어지면
				# 되오르는 데 5~6단(15~30s)이 든다(데크 2단에선 플레이트 600이 한 번에 돌아올 자리).
				if not _perch.is_empty() and not _one_hop(pd, _perch):
					score2 += 400.0
				if score2 < best_dn_d:
					best_dn_d = score2
					best_dn = {"x": px, "y": top}
		if not best_up.is_empty() and best_up_d < 520.0:
			return Vector2(float(best_up["x"]), float(best_up["y"]))
		if not best_dn.is_empty():
			return Vector2(float(best_dn["x"]), float(best_dn["y"]))
		if not best_up.is_empty():
			return Vector2(float(best_up["x"]), float(best_up["y"]))
		return Vector2(feet.x + _side_with_room(feet.x, 200.0) * 200.0, feet.y)

	# 발판 a에서 발판 b로 한 점프(20~190 위, 수평 틈 ≤ 260)로 오를 수 있는가.
	func _one_hop(a: Dictionary, b: Dictionary) -> bool:
		var rise: float = float(a["top"]) - float(b["top"])
		if rise < HOP_RISE_MIN or rise > HOP_RISE_MAX:
			return false
		var a_lo: float = float(a["x"]) - float(a["half"])
		var a_hi: float = float(a["x"]) + float(a["half"])
		var b_lo: float = float(b["x"]) - float(b["half"])
		var b_hi: float = float(b["x"]) + float(b["half"])
		return maxf(0.0, maxf(b_lo - a_hi, a_lo - b_hi)) <= HOP_MAX_GAP

	# 띠 위(y < band_y)까지 가장 가까운 x 열로 오르는 경로, 스텝(1084) → 중층(928~948) → 상층(788~800).
	func _build_climb_path(feet: Vector2, band_y: float) -> Array:
		var path: Array = []
		var cur_x: float = feet.x
		var cur_y: float = feet.y
		var guard: int = 0
		while cur_y >= band_y - 4.0 and guard < 5:
			guard += 1
			var best: Dictionary = {}
			var best_s: float = 1e9
			for pl in plats:
				var pd: Dictionary = pl
				var top: float = float(pd["top"])
				var rise: float = cur_y - top
				if rise < 60.0 or rise > 190.0:
					continue
				var px: float = clampf(cur_x, float(pd["x"]) - float(pd["half"]) + 20.0, float(pd["x"]) + float(pd["half"]) - 20.0)
				var s: float = absf(px - cur_x) + rise * 0.2
				if s < best_s:
					best_s = s
					best = {"x": px, "y": top}
			if best.is_empty():
				break
			path.append(Vector2(float(best["x"]), float(best["y"])))
			cur_x = float(best["x"])
			cur_y = float(best["y"])
		return path

	func _side_with_room(x: float, dist: float) -> float:
		if x + dist > 2080.0:
			return -1.0
		if x - dist < 120.0:
			return 1.0
		return 1.0 if x < 1100.0 else -1.0

# ─── 봇이 끝까지 하는 싸움 ───

# 출발을 달리한 여러 판을 모아 판정한다. 평균 길이를 돌려준다. 판을 나눠 돌릴 때는 한 판만 하고 적어 둔다(AuditRuns).
func _plays(b: Dictionary, plan: String) -> float:
	var label: String = "%s.%s" % [b["label"], plan]
	if batch.only >= 0:
		var one: Run = await _play(b, plan, batch.only)
		if one != null:
			batch.write(label, batch.only, one)
			_line(label, batch.only, one)
		return 0.0
	var runs: Array = []
	for i in batch.starts:
		var st: Run = null
		if batch.dir != "":
			st = Run.new()
			if not batch.read(label, i, st):
				_check("%s %d번 판" % [label, i], false, "적어 둔 판이 없다")
				continue
		else:
			st = await _play(b, plan, i)
		if st != null:
			_line(label, i, st)
			runs.append(st)
	return _judge(label, plan, runs) if not runs.is_empty() else 0.0

func _play(b: Dictionary, plan: String, start: int) -> Run:
	if not await _boot(b, 0, false, start, 2 if plan == "BURN" else 1):
		await _teardown()
		return null
	if plan == "GUN":                    # 지나가다 손이 닿아 열리지 않게 함까지 잠근다
		for g: SentinelSteam in _holes():
			g.box.guard(true)
			g.box.hands = false
	var bot := _DodgeBot.new()
	bot.p = _p
	bot.boss = _boss
	bot.audit = self
	bot.st = _st
	bot.plats = _plats
	bot.plan = plan
	for i in start * AuditRuns.STEP:
		await get_tree().physics_frame
	_hp_was = GameState.player_hp
	add_child(bot)
	_bot = bot
	while _st.t < TIME_CAP and _st.kill_t < 0.0 and is_instance_valid(_boss):
		await _tick()
		if film != "" and Engine.get_physics_frames() % 15 == 0:
			_photo(film.path_join("%s_%s_%d_%05d.jpg" % [b["label"], plan, start, int(_st.t * 60.0)]))
	var out: Run = _st
	await _teardown()
	return out

# 싸우는 봇을 0.25초마다 찍는다(AUDIT_FILM 에 폴더를 준다). 창이 있어야 하므로 그림 카드를 쓰는 다른 도구처럼 hidden_desktop 으로 띄운다.
func _photo(to: String) -> void:
	get_viewport().get_texture().get_image().save_jpg(to, 0.88)

func _line(label: String, start: int, st: Run) -> void:
	var secs := func(a: Array) -> String: return ", ".join(a.map(func(v: float) -> String: return "%.1f" % v))
	_info("%s %d번 판: %s, 이어받음 [%s] 떨어짐 [%s] 페이즈 [%s] 자폭 %.1f, 총 %d(누웠을 때 %d) 증기 %d / %d, 열린 시간 %.2f, 맞음 %d 쓰러짐 %d, %s" % [label, start,
		"%.1f초" % st.kill_t if st.kill_t >= 0.0 else "끝나지 않음", secs.call(st.ours_t), secs.call(st.fall_t), secs.call(st.phase_t.values()), st.end_t,
		st.gun, st.gun_down, st.steam, st.max_hp, st.open_t / maxf(st.t, 0.1), st.hits, st.deaths, str(st.seen)])

func _judge(label: String, plan: String, runs: Array) -> float:
	var n: float = float(runs.size())
	var done: Array = runs.filter(func(r: Run) -> bool: return r.kill_t >= 0.0)
	_check("%s 모든 판이 끝난다" % label, done.size() == runs.size(), "%d/%d" % [done.size(), runs.size()])
	if done.is_empty():
		return 0.0
	var secs: Array = done.map(func(r: Run) -> float: return r.kill_t)
	secs.sort()
	var mean: float = secs.reduce(func(a: float, v: float) -> float: return a + v, 0.0) / float(secs.size())
	var band: Vector2 = BAND.get(label, Vector2(0.0, TIME_CAP))
	_check("%s 길이의 평균이 %.0f~%.0f초" % [label, band.x, band.y], mean >= band.x and mean <= band.y, "평균 %.1f, 가장 짧은 판 %.1f, 가장 긴 판 %.1f" % [mean, secs[0], secs[-1]])
	var firsts: Array = runs.map(func(r: Run) -> float: return r.fall_t[0] if not r.fall_t.is_empty() else -1.0)
	if plan == "GUN":
		_check("%s 떨어지지 않고 끝난다" % label, runs.all(func(r: Run) -> bool: return r.fall_t.is_empty()))
	else:
		# 스킬을 잔뜩 익힌 총은 둘째 구멍까지 가지 않고 끝내기도 한다
		var least: int = 2 if label.begins_with("base") else 1
		_check("%s 구멍 둘로 %d번은 떨어뜨린다" % [label, least], runs.all(func(r: Run) -> bool: return r.fall_t.size() in [least, 2]), str(runs.map(func(r: Run) -> int: return r.fall_t.size())))
		var first: float = firsts.reduce(func(a: float, v: float) -> float: return a + v, 0.0) / n
		_check("%s 첫 증기까지 %.0f초 안" % [label, FIRST_FALL_MAX], firsts.min() >= 0.0 and first <= FIRST_FALL_MAX, "평균 %.1f, 가장 늦은 판 %.1f" % [first, firsts.max()])
	_check("%s 자폭은 한 번" % label, runs.all(func(r: Run) -> bool: return int(r.seen.get("자폭", 0)) == 1))
	_check("%s 페이즈를 하나씩 지난다" % label, runs.all(func(r: Run) -> bool: return r.phase_t.keys() == [1, 2, 3]))
	for what in ["폭탄", "돌진", "급습"]:
		_check("%s 반이 넘는 판에서 %s을 본다" % [label, what], AuditRuns.most(runs.map(func(r: Run) -> int: return int(r.seen.get(what, 0))), 1), str(runs.map(func(r: Run) -> int: return int(r.seen.get(what, 0)))))
	var src: Dictionary = {}
	var dmg: int = 0
	var deaths: int = 0
	var sec: float = 0.0
	for r: Run in runs:
		AuditRuns.add_into(src, r.src)
		dmg += r.dmg
		deaths += r.deaths
		sec += r.t
	_info("%s %s" % [label, AuditRuns.hits_line(dmg, deaths, src, sec)])
	return mean

# ─── 자폭과 급습 ───

func _audit_last(b: Dictionary) -> void:
	for one: Array in [["바닥", GROUND_MID, 3, "pin"], ["가운데 층", MID_TOP, 3, "pin"], ["위층", UPPER_TOP, 0, "pin"], ["꼭대기", DECK2_TOP, 0, "pin"],
			["달아나기", GROUND_MID, 3, "flee"], ["오르기", GROUND_MID, 0, "climb"]]:
		if not await _boot(b, 3):
			await _teardown()
			continue
		await _set_script(one[1], one[3])
		var took: int = await _until_blast(one[3])
		_check("자폭.%s 피해 %d" % [one[0], one[2]], took == int(one[2]), "%d" % took)
		await _teardown()
	for one: Array in [["제자리", "lunge_stay", 1], ["대시", "lunge_dash", 0]]:
		if not await _boot(b, 3):
			await _teardown()
			continue
		await _set_script(UPPER_TOP, one[1])
		_boss.global_position = Vector2(1400.0, 520.0)
		_boss.call("_begin_lunge")
		var slam: Array = [false]
		_boss.lunge_slam.connect(func(_at: Vector2) -> void: slam[0] = true)
		_p.invuln = 0.0
		_hp_was = GameState.player_hp
		for i in 180:
			await _tick()
			if slam[0]:
				break
		_check("급습.%s 피해 %d" % [one[0], one[2]], slam[0] and _st.dmg == int(one[2]), "찍음 %s, 피해 %d, %s" % [slam[0], _st.dmg, str(_st.src)])
		var hp: int = _boss.hp
		_boss.take_damage(1)
		_check("급습.%s 박혀 있는 동안 총알에 맞는다" % one[0], _boss.hp == hp - 1)
		await _teardown()

# 요원을 자리에 세우고 정해진 동작만 하는 봇을 붙인다.
func _set_script(at: Vector2, mode: String) -> void:
	_boss.bomb_cd = 99.0
	_boss._lunge_cd = 99.0
	for fd in _boss._debris_nodes:
		if is_instance_valid(fd):
			(fd as Node).queue_free()
	_boss._debris_nodes.clear()
	GameState.player_hp = GameState.effective_max_hp()
	var bot: _BotBase
	if mode == "pin":
		var sb := _StandBot.new()
		sb.anchor = at - Vector2(0.0, 1.0)
		bot = sb
	else:
		var db := _DodgeBot.new()
		db.st = _st
		db.plats = _plats
		db.script_mode = mode
		db.combat_enabled = false
		bot = db
	bot.p = _p
	bot.boss = _boss
	bot.audit = self
	_p.global_position = at - Vector2(0.0, 1.0)
	_p.velocity = Vector2.ZERO
	_p.reset_physics_interpolation()
	add_child(bot)
	_bot = bot
	for i in 60:
		_boss.global_position = Vector2(1500.0, 520.0)
		await _tick()

# 자폭시키고 폭발할 때까지 기다려 요원이 잃은 체력을 돌려준다.
func _until_blast(mode: String) -> int:
	var blew: Array = [false]
	_boss.detonated.connect(func(_at: Vector2) -> void: blew[0] = true)
	_hp_was = GameState.player_hp
	_boss.call("_arm_self_destruct")
	while _st.t < 12.0 and not blew[0]:
		_p.invuln = 0.0
		_p.barrier_ready = false
		await _tick()
	_check("자폭.%s 터진다" % mode, blew[0])
	if mode == "climb":
		var up: float = _bot.get("climb_done_t")
		_check("자폭.오르기 띠 위까지 제때 오른다", up >= 0.0 and up < BossSentinel.SELF_DESTRUCT_TIME, "%.1f초 / %.1f초" % [up, BossSentinel.SELF_DESTRUCT_TIME])
	return _st.dmg

# ─── 스토리 모드 ───

func _audit_story(b: Dictionary) -> void:
	if not await _boot(b, 0, true):
		await _teardown()
		return
	var holes: Array = _holes()
	_check("스토리.구멍은 하나", holes.size() == 1, "%d" % holes.size())
	var acc: float = 0.0
	_p.clear_protect = true
	while _st.t < 60.0 and _st.kill_t < 0.0 and is_instance_valid(_boss):
		await _tick()
		acc += get_physics_process_delta_time()
		if acc >= 1.6 and is_instance_valid(_boss):      # 넷에 하나쯤 맞히는 총
			acc = 0.0
			_boss.take_damage(1)
	_check("스토리.총만으로도 끝난다", _st.kill_t >= 0.0 and _st.kill_t <= 30.0, "%.1f초" % _st.kill_t)
	_check("스토리.돌진도 급습도 없다", not _st.seen.has("돌진") and not _st.seen.has("급습"), str(_st.seen))
	await _teardown()
	if not await _boot(b, 0, true):
		await _teardown()
		return
	var g: SentinelSteam = _holes()[0]
	g.box.touch()
	_p.clear_protect = true
	_p.global_position = Vector2(g.x - 110.0, GROUND_Y - 1.0)
	while _st.t < 30.0 and _st.fall_t.is_empty():
		await _tick()
	_check("스토리.한 번 떨어지면 절반이 깎인다", not _st.fall_t.is_empty() and _boss.hp <= _boss.max_hp / 2, "%d/%d, %.1f초" % [_boss.hp, _boss.max_hp, _st.t])
	await _teardown()

# ─── 보스의 무기 ───

# 봇의 싸움만으로는 어느 하나가 아프지 않게 되어도 다른 피해에 묻혀 모른다. 보스의 다른 공격을 멈추고 몸을 멀리 둔 채 하나씩 맞혀 본다.
func _audit_hurts(b: Dictionary) -> void:
	if not await _boot(b):
		await _teardown()
		return
	_check("hurts.요원이 무적이 아니다", not GameState.debug_invincible and not _p.clear_protect)
	var spot := Vector2(970.0, GROUND_Y)          # 위에 발판이 없어 폭탄이 바닥까지 떨어지는 자리
	var far := Vector2(970.0, 560.0)
	_boss._spawn_missile(await _hurt_ready(spot, far) + Vector2(-240.0, -28.0), 1, false)
	await _hurt_wait("미사일이 닿으면", spot, far, 1.6)
	await _hurt_ready(spot, spot + Vector2(0.0, -260.0))
	_boss._drop_bomb(0.0)
	await _hurt_wait("폭탄이 터지면", spot, spot + Vector2(0.0, -260.0), 1.6)
	# 불은 폭탄이 바닥에 남긴 것을 밟아 본다. 폭탄이 터질 때는 멀리 서 있는다
	var aside: Vector2 = spot + Vector2(260.0, 0.0)          # 두 배전함(720, 1480)에 몸이 닿지 않는 쪽이다
	await _hurt_ready(aside, spot + Vector2(0.0, -260.0))
	_boss._drop_bomb(0.0)
	var lit: Node2D = null
	for i in 120:
		_hurt_hold(aside, spot + Vector2(0.0, -260.0))
		await get_tree().physics_frame
		for n in get_tree().get_nodes_in_group("fire_patch"):
			if absf((n as Node2D).global_position.x - spot.x) < 20.0:
				lit = n as Node2D
		if lit != null:
			break
	_check("hurts.폭탄이 바닥에 불을 남긴다", lit != null)
	if lit != null:
		_p.invuln = 0.0
		await _hurt_wait("불 위에 서면", spot, far, 1.2)
	# 옛 VEIL 이 쥔 구멍은 요원을 다치게 하고, VEIL 이 이어받으면 그러지 않는다
	var g: SentinelSteam = _holes()[0]
	var on := Vector2(g.x, GROUND_Y)
	await _hurt_ready(on, far)
	await _hurt_wait("옛 VEIL 의 증기에", on, far, 5.0)
	g.box.touch()
	await _hurt_ready(on, far)
	var had: int = GameState.player_hp
	for i in 300:
		_hurt_hold(on, far)
		await get_tree().physics_frame
	_check("hurts.이어받은 증기는 요원을 다치게 하지 않는다", g.ours and GameState.player_hp == had)
	await _teardown()

func _hurt_hold(stand: Vector2, hover: Vector2) -> void:
	_boss.bomb_cd = 99.0
	_boss._sweep_cd = 99.0
	_boss._lunge_cd = 99.0
	_boss.touch_cd = 99.0
	_boss.velocity = Vector2.ZERO
	_boss.global_position = hover
	_p.velocity = Vector2.ZERO
	_p.global_position = stand

# 앞의 것이 남긴 불과 무적이 가실 때까지 기다렸다가 자리를 잡는다
func _hurt_ready(stand: Vector2, hover: Vector2) -> Vector2:
	for i in 150:
		_hurt_hold(stand + Vector2(-420.0 if stand.x > 700.0 else 300.0, 0.0), hover)
		await get_tree().physics_frame
	GameState.player_hp = GameState.effective_max_hp()
	_hurt_hold(stand, hover)
	_p.invuln = 0.0
	_p.barrier_ready = false
	return stand

func _hurt_wait(what: String, stand: Vector2, hover: Vector2, secs: float) -> void:
	var had: int = GameState.player_hp
	for i in int(secs * 60.0):
		_hurt_hold(stand, hover)
		await get_tree().physics_frame
		if GameState.player_hp < had:
			break
	_check("hurts.%s 체력이 준다" % what, GameState.player_hp < had, "%d -> %d" % [had, GameState.player_hp])
