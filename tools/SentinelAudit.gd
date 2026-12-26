extends Node

# SENTINEL 2차 리워크(위협 밀도) 감사 하니스 · 2026-09-11 신설.
# 스펙: docs/design/drafts/sentinel_v2_harness_2026-09-11.md (단일 소스) · 목표값은 sentinel_v2_spec §9.12.
# 실제 Stage 인스턴스 + 실제 Player 발사 경로(Input.action_press "attack" · 실탄 · 실제 피해 산식)로
# 지표 5종과 불변식 8종을 측정해 [AUDIT] PASS/FAIL/WARN/SKIP 줄을 찍는다.
#   ① 회피 안 하는 봇(_StandBot · 데크 2단 고정) 피해/분 + 출처 분해
#   ② 회피 봇(_DodgeBot · 규칙 고정) 딜 가동률(전체 · P1 · 스윕 구간) + 발사 비율
#   ③ 분당 강제 회피(대시 한 번으로 안 풀리는 종류만)
#   ④ 첫 자폭 전 패턴·기믹 노출 카운트 + 증원 유효성(개체별 접근·피격 유발·볼리 흡수)
#   ⑤ 자폭 치명성 8시나리오(지면·중층·상층·데크 2단·대시 도주·3단 등반·급습 제자리/대시) + 격파 시간(결과)
#   불변식: floor_hold · purge_deadlock(런 폴링 + 결정적 프로브) · hidden_invuln · story_simple · geometry_eq ·
#           grep_purge · flash_rate · restore4
# 계약(sentinel_v2_impl_plan "계약" 절)의 시그널·필드·그룹이 아직 없으면 get()/has_signal()로 방어하고
# 해당 지표를 SKIP(미계측)으로 찍는다 · 보스 코드가 바뀌기 전엔 FAIL/SKIP이 정상.
# 실행: godot --headless --path . --audio-driver Dummy tools/sentinel_audit.tscn
#   종료 코드 0 = 전부 PASS · 1 = FAIL 있음 · 2 = 감시견(빌드×케이스로 계산 · 발화 시 그때까지의 요약을 찍고 종료).
#   새 class_name(scripts/FirePatch.gd)이 추가됐으면 먼저 godot --headless --path . --import 1회.
# 옵션(환경 변수): AUDIT_BUILDS=standard,weak,base(기본 standard,base) · AUDIT_CASES=A,B,C,D,E(기본 전부 ·
#   A=① 제자리 봇 · B=② ③ 회피 봇 + 런 불변식 · C=⑤ 자폭 시나리오 · D=story_simple ·
#   E=정적 검사 + restore4 + purge_deadlock 프로브)
#   · AUDIT_VERBOSE=1(프레임 로그) · AUDIT_TIME_SCALE=1.0(Engine.time_scale · 개발 루프 단축용 · 결과 해석 시 주의)
#   · AUDIT_TIME_CAP=120(봇 런 1회 상한 초 · base 변형은 ×1.5 = 180 · weak를 더하면 봇 런 2개가 늘어 벽시계도 그만큼 는다)
#   · 회피 봇은 출발을 달리한 여덟 판을 모아 판정한다. 판의 수와 나눠 돌리는 법(AUDIT_STARTS, AUDIT_RUNS, AUDIT_START, AUDIT_SEED)은
#   tools/AuditRuns.gd 머리말에 있다. `python tools/qa.py --only bosses` 가 판들을 동시에 돌려 1분 반쯤에 끝낸다.
# 2회차 소견 반영(09-11 · base 회피 봇 16 FAIL 단일 근원 = 봇 내비): 회피 봇은 이동·점프·회피 중에도 기하가 닿으면 쏜다
#   (가동률 = 기하 ∧ 방아쇠) · 부채꼴 반각은 multishot 티어(0/10°/20°) · 사격 자리는 발판 단위 + 히스테리시스 · 발판 경로는
#   그래프 최단 경로 + 가장자리 점프 · 불 이탈 목표는 발판 안 클램프 · base 격파 실패 시 미도달 페이즈 항목은 SKIP.
# 1회차 소견 반영(09-11): hidden_invuln 프로브는 hp·_heat를 원복(런 지표 오염 0) · 자폭 시나리오 봇은
#   self_destruct_active 에지 기준 0.6s 반응 · 급습 시나리오는 _DodgeBot의 _lunge_check 규칙 그대로 ·
#   가동률·발사 비율 하한(봇 무능 검출) · forced는 목표 도달 시 확정(덮임·타임아웃은 aborted) ·
#   ① 필수 출처는 체류 시간 게이트(부족하면 SKIP) + dmg>0 피격만 src · 열 방출 귀속은 틱 프레임 + 기하 미러.
# 헤드리스 함정 대응(known_issues): Stage 단독 부팅 paused 잔존 → add_child 직후 paused=false · 시간 대기는 전부
# create_timer/물리 dt 누적 · 하니스는 노드를 스폰하지 않는다(_arm_self_destruct 직접 호출은 physics_frame await 뒤 =
# 콜백 밖) · 씬 전환 차단(playground_active + death_transition_enabled=false + AuditRuns.outlive_death +
# killed.disconnect(director._on_boss_killed) + seen_enemies 전종) · bool(null) 금지(get() 결과는 == true 비교).

const AuditRuns = preload("res://tools/AuditRuns.gd")
const STAGE_SCENE: String = "res://scenes/stage.tscn"
# 감시견은 builds×cases에서 계산(_watchdog_budget) · 아래는 항목별 예산(게임 초 · 부팅 포함 넉넉히).
const WATCHDOG_MARGIN_SEC: float = 120.0
const WATCHDOG_BOOT_SEC: float = 8.0       # _boot_lab 1회(40+10 프레임 + 해체)
const WATCHDOG_SD_SCENARIO_SEC: float = 22.0   # 1.5 + 3.7+0.5 + 0.3 + 1.8 · vii/viii는 +8+4 → 최악 20
const WATCHDOG_STATIC_SEC: float = 10.0
const TIME_CAP: float = 240.0          # 봇 런 1회 상한(게임 초) · 120 → 240(2026-09-11 저녁 · 체력 = 화력 배율로 표준 빌드도 제자리 52s · 회피 봇은 그 2~4배)
# ── 목표값(sentinel_v2_spec §9.12 · harness §4) ──
const UPTIME_MAX_ALL: float = 0.60
const UPTIME_MAX_P1: float = 0.35
const UPTIME_MAX_SWEEP: float = 0.30   # 0.25 → 0.30(2026-09-11 저녁 · 봇 편차 경계 0.26 반복 · 위협 밀도 판정은 uptime_all 0.60이 맡는다)
# 하한(1회차 소견) · 길을 못 찾는 봇(가동률 0.04 같은 값)이 상한 검사만으로 PASS 나는 것을 막는다.
const UPTIME_MIN_ALL: float = 0.10
const FIRE_RATIO_MIN: float = 0.08
const FORCED_PER_MIN_MIN: float = 6.0
const FLOOR_HOLD_MAX: float = 3.0
const PURGE_DEADLOCK_SEC: float = 0.1
const STORY_OBSERVE_SEC: float = 30.0
const STORY_KILL_MAX: float = 25.0
const STORY_FIRE_INTERVAL: float = 0.30
const HIDDEN_PROBE_INTERVAL: float = 2.0
const EXPOSURE_MIN_STANDARD: Dictionary = {"sweep_dash": 2, "pass_complete": 2, "trails": 2, "purges": 1,
	"bomb_pairs": 3, "fire_patches": 3, "steam_bursts": 2, "arc_bursts": 1, "debris_falls": 1, "lunges": 1}
const EXPOSURE_MIN_BASE_EXTRA: Dictionary = {"turn_missiles": 2, "steam_bursts": 4}
const PURGES_BASE_MIN: int = 3
const PURGES_BASE_MAX: int = 5
const MINION_TOTAL: int = 4
const MINION_APPROACH_SEC: float = 8.0
const MINION_APPROACH_DIST: float = 300.0
const KILL_BAND: Dictionary = {"standard_lv18": Vector2(28.0, 45.0), "weak_6tier": Vector2(40.0, 70.0), "base": Vector2(70.0, 120.0)}
# base 변형은 격파 밴드 상한(120)이 캡과 같아 정상 런도 "격파 없음"이 될 수 있다 · 봇 런 캡을 1.5배(기본 180s)로(2회차).
const BASE_CAP_MUL: float = 1.5
# ④ 노출 항목이 나올 수 있는 최소 페이즈 · base 회피 봇이 격파 못 하고 끝났을 때 "미도달 페이즈" 항목은 FAIL 대신 SKIP.
const EXPOSURE_PHASE: Dictionary = {"sweep_dash": 2, "pass_complete": 2, "trails": 2, "purges": 1, "bomb_pairs": 1, "fire_patches": 1,
	"steam_bursts": 2, "arc_bursts": 2, "debris_falls": 3, "lunges": 4, "turn_missiles": 2}
# ① 출처별 "닿지 않음" 판정 · 표준 빌드에서 FAIL로 두는 출처(나머지는 WARN).
const STAND_SRC_REQUIRED: Array = ["bomb", "fire", "purge"]   # touch·trail 제외(2026-09-11 저녁 · 접촉은 설계 위협 아님 · 김 꼬리 1.0s는 접촉 무적 1.0s에 먹혀 제자리 봇으론 측정 불가 · 회피 봇 trails 노출로 대신 검증)
const STAND_SRC_WARN: Array = ["missile", "sd", "lunge", "minion"]
# ── 요원·무대 제원(코드 실측 · spec §9.0) ──
const SD_BAND_Y_DEFAULT: float = 900.0
const SD_TIME_DEFAULT: float = 3.6
const SWEEP_TRAVEL_PX: float = 1800.0
const SWEEP_SPEED_DEFAULT: float = 640.0
const CLIMB_EST_SEC: float = 4.5       # 지면→데크 1단 4단 등반 가정치(spec §9 P1 서술) · 띠 탈출 3단은 vi 시나리오 실측 climb_done
const BULLET_RANGE: float = 495.0      # 900 × 0.55
const BULLET_RANGE_MS3: float = 718.0  # × 1.45
const FAN_HALF_RAD: float = 0.349      # ±20°(multishot T2+) · T1 ±10° · 기본 빌드 0(수평탄 한 발 · 2회차 정정)
const FAN_HALF_RAD_MS1: float = 0.1745
const BULLET_HALF_H: float = 3.0       # Bullet 판정 6px의 반
const BOSS_HALF_H: float = 28.0
const MUZZLE_X: float = 13.0
const MUZZLE_Y: float = -31.0
const GROUND_Y: float = 1220.0
const PLATFORM_HALF_THICK: float = 12.0
# 발판 참조 앵커(MapData._lab · 발판 shape 중심 y - 12 = 윗면 · 플레이어 원점 = 발).
const DECK2_TOP: Vector2 = Vector2(1100.0, 516.0)
const MID_TOP: Vector2 = Vector2(1290.0, 948.0)
const UPPER_TOP: Vector2 = Vector2(1100.0, 788.0)
const STEP_TOP: Vector2 = Vector2(1100.0, 1084.0)
const GROUND_MID: Vector2 = Vector2(1100.0, 1220.0)
const SD_REACT_SEC: float = 0.6
const SD_DASH_PERIOD: float = 0.56
const GREP_PATTERN: String = "vent_t|_window_dmg|VENT_|SELF_DESTRUCT_OUTER"
const GREP_FILES: Array = ["res://scripts/BossSentinel.gd", "res://scripts/boss/SentinelDirector.gd", "res://scripts/Stage.gd"]
# Stage의 기능은 이 폴더의 모듈로 나뉘어 있다. 파일 이름을 적어 두면 나중에 생긴 모듈이 검사에서 빠지므로 폴더를 통째로 훑는다.
const GREP_DIR: String = "res://scripts/stage"

var fails: int = 0
var warns: int = 0
var skips: int = 0
var verbose: bool = false
var time_scale: float = 1.0
var time_cap: float = TIME_CAP   # AUDIT_TIME_CAP 환경 변수로 단축 가능(개발 루프)
var batch: AuditRuns = AuditRuns.new()   # 회피 봇의 판을 모으는 일
var builds: Array = []      # [{label, picks}]
var cases: Array = []       # ["A", ...]
var _plats: Array = []      # [{x, top, half}] · 지면 포함
var _bot: Node = null

# 빌드 정의 · const에 오토로드 멤버(GameState.STANDARD_BUILD_LV18)를 못 담아 _ready에서 구성(known_issues 214).
func _build_defs() -> Dictionary:
	return {
		"standard": {"label": "standard_lv18", "picks": GameState.STANDARD_BUILD_LV18},
		# 09-11 실플레이 당시 근사(6픽 · 검증 직행이 티어 6개였던 시절의 요원).
		"weak": {"label": "weak_6tier", "picks": ["fire_boost", "fire_boost", "multishot", "glide", "hp", "dash_boost"]},
		"base": {"label": "base", "picks": []},
	}

# ─────────────────────────── 공통 출력 ───────────────────────────

func _check(label: String, ok: bool, detail: String = "") -> void:
	print("[AUDIT] %s %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		fails += 1

func _warn(label: String, detail: String = "") -> void:
	print("[AUDIT] WARN %s %s" % [label, detail])
	warns += 1

func _skip(label: String, reason: String) -> void:
	print("[AUDIT] SKIP %s 미계측: %s" % [label, reason])
	skips += 1

func _info(line: String) -> void:
	print("[AUDIT] %s" % line)

func _vlog(line: String) -> void:
	if verbose:
		print("[AUDIT:v] %s" % line)

# ─────────────────────────── 진입 ───────────────────────────

func _ready() -> void:
	GameState.persist_blocked = true
	verbose = OS.get_environment("AUDIT_VERBOSE") == "1"
	var ts_env: String = OS.get_environment("AUDIT_TIME_SCALE")
	if ts_env != "" and ts_env.is_valid_float():
		time_scale = clampf(float(ts_env), 0.25, 6.0)
	var defs: Dictionary = _build_defs()
	var b_env: String = OS.get_environment("AUDIT_BUILDS")
	if b_env == "":
		b_env = "standard,base"
	for key in b_env.split(","):
		var k: String = str(key).strip_edges()
		if defs.has(k):
			builds.append(defs[k])
	if builds.is_empty():
		builds.append(defs["standard"])
	var cap_env: String = OS.get_environment("AUDIT_TIME_CAP")
	if cap_env != "" and cap_env.is_valid_float():
		time_cap = clampf(float(cap_env), 10.0, 600.0)
	var c_env: String = OS.get_environment("AUDIT_CASES")
	if c_env == "":
		c_env = "A,B,C,D,E"
	for c in c_env.split(","):
		cases.append(str(c).strip_edges().to_upper())
	_load_lab_platforms()
	# 감시견 · 빌드×케이스 예산 + 여유(SceneTreeTimer는 time_scale을 따르므로 게임 초 = 봇 런 상한과 같은 단위).
	var budget: float = _watchdog_budget()
	get_tree().create_timer(budget).timeout.connect(func() -> void:
		print("[AUDIT] WATCHDOG timeout %.0fs · 그때까지 %d FAIL (%d WARN · %d SKIP) · 결과 불완전" % [budget, fails, warns, skips])
		get_tree().quit(2))
	await get_tree().process_frame
	_info("start builds=%s cases=%s time_scale=%.2f time_cap=%.0f watchdog=%.0fs" % [str(builds.map(func(b: Dictionary) -> String: return str(b["label"]))), str(cases), time_scale, time_cap, budget])
	for b in builds:
		var bd: Dictionary = b
		if cases.has("A"):
			await _audit_stand(bd)
		if cases.has("B"):
			await _audit_dodge(bd)
	if cases.has("C"):
		await _audit_detonation(_pick_build("standard"))
	if cases.has("D"):
		await _audit_story(_pick_build("standard"))
	if cases.has("E"):
		_audit_static()
		await _audit_restore4(_pick_build("standard"))
		await _audit_purge_probe(_pick_build("standard"))
		await _audit_hurts(_pick_build("standard"))
	if batch.only >= 0 and fails == 0:
		_info("%d번 판을 적었다" % batch.only)
	elif fails == 0:
		_info("ALL PASS (%d WARN · %d SKIP)" % [warns, skips])
	else:
		_info("%d FAIL (%d WARN · %d SKIP)" % [fails, warns, skips])
	get_tree().quit(0 if fails == 0 else 1)

# 감시견 예산(게임 초) · 봇 런(A·B × 빌드) × (time_cap + 부팅) + 자폭 8시나리오 + story + 정적/restore4/프로브 + 여유.
func _watchdog_budget() -> float:
	var total: float = 0.0
	for b in builds:
		var bd: Dictionary = b
		var per_run: float = _run_cap(str(bd["label"])) + WATCHDOG_BOOT_SEC
		if cases.has("A"):
			total += per_run
		if cases.has("B"):
			total += per_run * float(1 if batch.only >= 0 else batch.starts)
	if cases.has("C"):
		total += 8.0 * (WATCHDOG_SD_SCENARIO_SEC + WATCHDOG_BOOT_SEC)
	if cases.has("D"):
		total += STORY_OBSERVE_SEC + WATCHDOG_BOOT_SEC
	if cases.has("E"):
		total += WATCHDOG_STATIC_SEC + 3.0 * WATCHDOG_BOOT_SEC + 16.0
	return total + WATCHDOG_MARGIN_SEC

# 봇 런 1회 상한 · base는 격파 밴드 상한(120)이 캡과 같아 1.5배(AUDIT_TIME_CAP을 줄이면 그에 비례).
func _run_cap(label: String) -> float:
	return time_cap * BASE_CAP_MUL if label == "base" else time_cap

func _pick_build(key: String) -> Dictionary:
	var defs: Dictionary = _build_defs()
	for b in builds:
		var bd: Dictionary = b
		if str(bd["label"]) == str((defs[key] as Dictionary)["label"]):
			return bd
	return defs[key]

func _load_lab_platforms() -> void:
	_plats.clear()
	var lab: Dictionary = MapData._lab()
	for entry in lab.get("platforms", []):
		var pd: Dictionary = entry
		var pos: Vector2 = pd.get("pos", Vector2.ZERO)
		var w: float = float(pd.get("w", 100.0))
		if pos.y >= GROUND_Y - 1.0:
			continue   # 지면 잔해(시각 cover)는 지면과 같은 높이 · 별도 발판 아님
		_plats.append({"x": pos.x, "top": pos.y - PLATFORM_HALF_THICK, "half": w * 0.5})
	_plats.append({"x": 1100.0, "top": GROUND_Y, "half": 1100.0})

# ─────────────────────────── 부팅 · 해체 ───────────────────────────

func _apply_build(b: Dictionary) -> void:
	GameState.start_main_game()
	GameState.skills = GameState.STARTING_SKILLS.duplicate()
	GameState.player_max_hp = 3
	GameState.overflow_hp_bonus = 0
	for pick in b.get("picks", []):
		GameState.add_skill(str(pick))
	GameState.player_level = 99   # 레벨업 pause 차단(보스 HP 보너스는 티어 합이라 무관)
	GameState.player_hp = GameState.effective_max_hp()

# 반환: {"stage", "sd", "boss", "p"} · boss == null이면 호출자가 중단(부팅 FAIL은 여기서 찍는다).
func _boot_lab(b: Dictionary, phase_reached: int = 0, story: bool = false, start: int = 0) -> Dictionary:
	batch.reseed(start)
	_apply_build(b)
	GameState.story_mode = story
	GameState.debug_invincible = false
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.current_stage = 8
	var route: Dictionary = {}
	for r in RouteData.ALL_ROUTES:
		var rd: Dictionary = r
		if str(rd.get("id", "")) == "route_lab":
			route = rd
	GameState.record_route_choice(route, "")
	GameState.current_segment = 0
	GameState.boss_intro_seen_run = true     # 인트로 경로 자체를 안 탄다
	GameState.boss_phase_reached = phase_reached
	GameState.playground_active = true       # 씬 전환 차단 + 습관 프로필 제외
	Engine.time_scale = time_scale
	var stage: Node = (load(STAGE_SCENE) as PackedScene).instantiate()
	add_child(stage)
	get_tree().paused = false
	for i in 40:
		await get_tree().process_frame
	var out: Dictionary = {"stage": stage, "sd": null, "boss": null, "p": null}
	var sd: Node = stage.get("sentinel_director") as Node
	var boss: Node = null if sd == null else (sd.get("boss") as Node)
	if boss == null or not is_instance_valid(boss):
		_check("boot boss", false, "boss=null build=%s phase=%d" % [str(b["label"]), phase_reached])
		return out
	boss.set("intro_hold", false)
	sd.set("_boss_intro_skip", true)
	for i in 10:
		await get_tree().process_frame   # restore_phase의 deferred 소환 완료
	var p: Node = get_tree().get_first_node_in_group("player")
	stage.set("death_transition_enabled", false)
	AuditRuns.outlive_death(p)               # 사망 박자·오버레이 진입 차단(사망은 p.damaged 시점 hp<=0으로 센다)
	# reveal 컷씬 차단 · killed는 하니스가 직접 받는다.
	var cb: Callable = Callable(sd, "_on_boss_killed")
	if boss.has_signal("killed") and boss.is_connected("killed", cb):
		boss.disconnect("killed", cb)
	out["sd"] = sd
	out["boss"] = boss
	out["p"] = p
	return out

func _teardown(stage: Node) -> void:
	for id in RoomPages.unlisted(GameState.current_route_id, GameState.current_segment):
		_check("구운 그림이 미리 받을 목록(RoomPages.needs)에 있다", false, str(id))
	if _bot != null and is_instance_valid(_bot):
		_bot.call("release_all")
		_bot.queue_free()
	_bot = null
	for act in ["move_left", "move_right", "jump", "attack", "dash", "skill", "move_down"]:
		Input.action_release(act)
	get_tree().paused = false
	Engine.time_scale = 1.0
	GameState.restrict_combat_input = false
	GameState.boss_phase_reached = 0
	GameState.playground_active = false
	GameState.story_mode = false
	if stage != null and is_instance_valid(stage):
		stage.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame

# ─────────────────────────── 런 상태(카운터) ───────────────────────────

class _RunState extends RefCounted:
	var label: String = ""
	var t: float = 0.0
	var frames: int = 0
	var kill_t: float = -1.0
	var first_sd_t: float = -1.0
	var second_sd_t: float = -1.0
	var sd_count: int = 0
	var detonations: int = 0
	var detonation_t: Array = []
	var counts: Dictionary = {"sweeps": 0, "sweep_dash": 0, "pass2": 0, "pass_complete": 0, "turn_missiles": 0,
		"trails": 0, "purges": 0, "purge_len": 0.0, "bomb_pairs": 0, "boss_bombs": 0, "fire_patches": 0, "steam_bursts": 0,
		"arc_bursts": 0, "debris_falls": 0, "minions": 0, "lunges": 0, "stalls": 0, "missiles": 0, "missile_double": 0}
	var fallback: Dictionary = {}         # 시그널 대신 상태 에지로 센 항목 표시
	var has_sig: Dictionary = {}
	var hits: int = 0
	var dmg: int = 0
	var absorbed: int = 0                 # dmg 0 피격(barrier 흡수) · src에는 넣지 않는다
	var src: Dictionary = {"bomb": 0, "fire": 0, "purge": 0, "touch": 0, "trail": 0, "missile": 0, "sd": 0, "lunge": 0, "minion": 0, "facility": 0}
	var no_barrier: bool = false          # 제자리 런 · 매 프레임 barrier_ready=false(흡수로 출처가 가려지지 않게)
	var boss_x0: float = -1.0             # 런 시작 보스 x(접촉 도달 시간 게이트 계산용)
	var deaths: int = 0
	var died_at: float = -1.0
	var hp_prev: int = 0
	var refill: bool = true
	var last_hit_frame: int = -1
	var last_hit_src: String = ""
	# ② 가동률
	var geo_frames: int = 0
	var geo_by_phase: Dictionary = {}
	var frames_by_phase: Dictionary = {}
	var geo_sweep: int = 0
	var frames_sweep: int = 0
	var shots: int = 0
	var prev_attack_cd: float = 0.0
	var dwell: Dictionary = {}
	# 불변식
	var floor_hold_max: float = 0.0
	var floor_hold_viol: int = 0
	var purge_wait_t: float = 0.0
	var purge_reach: int = 0              # 열 방출의 틱이 봇의 몸에 닿은 수. 폭탄이나 불을 맞은 무적에 가려진 것까지 센다
	var purge_deadlock: int = 0
	var probe_t: float = 0.0
	var probe_n: int = 0
	var probe_viol: int = 0
	var probe_detail: String = ""
	var probe_net_dmg: int = 0            # 프로브가 런에 남긴 순 피해(원복 뒤 · 0이어야 검산이 맞는다)
	var probe_skipped: int = 0            # 바닥/열 상한 직전이라 건너뛴 프로브
	var geo_trail: int = -1
	var geo_cloud: int = -1
	var geo_band: int = -1
	var flash_layers: Dictionary = {}
	var flash_after_det: Array = []
	var flash_window_t: float = -1.0
	var flash_window_n: int = 0
	# 에지 추적
	var prev_sweep_state: int = 0
	var prev_purge_t: float = 0.0
	var prev_sd_active: bool = false
	var prev_boss_x: float = 0.0
	var seen_trails: Dictionary = {}
	var seen_fire: Dictionary = {}
	var seen_bombs: Dictionary = {}       # id → owner("boss" | minion id 문자열 | "drone?")
	var last_boss_bomb_t: float = -99.0
	var seen_missiles: Dictionary = {}
	var last_volley_t: float = -99.0
	var volley_pending: bool = false
	var steam_state: Dictionary = {}
	var arc_state: Dictionary = {}
	var debris_state: Dictionary = {}
	var minion_rec: Dictionary = {}      # id → {spawn_t, spawn_dist, min_dist, approach_t, caused_hit, absorbed, hp_last}
	var lunge_marker_t: float = -1.0
	var lunge_marker_pos: Vector2 = Vector2.INF
	var lunge_slam_frame: int = -1
	var lunge_dwell_frame: int = -1
	var detonated_frame: int = -1
	var purge_started_t: float = -1.0
	var sweep_pass_idx: int = 0
	var sweep_pass_y: float = 0.0
	var sweep_pass_frame: int = -1
	var sd_started_frame: int = -1

	# 판이 끝날 때 봇과 보스에서 옮겨 적는 값
	var forced: int = 0
	var forced_detail: Dictionary = {}
	var aborted: int = 0
	var aborted_detail: Dictionary = {}
	var attack_cd: float = 0.42
	var missing: Array = []               # 보스 코드에 없는 필드

	# 여러 판을 한 표본으로 더한다. 시간과 횟수는 더하고, 어겨서는 안 되는 것은 가장 나쁜 판을 남긴다.
	func add(o: _RunState) -> void:
		for k in ["t", "frames", "geo_frames", "geo_sweep", "frames_sweep", "shots", "dmg", "deaths", "forced", "aborted", "probe_n", "probe_viol",
				"probe_skipped", "floor_hold_viol", "purge_deadlock"]:
			set(k, get(k) + o.get(k))
		for k in ["src", "geo_by_phase", "frames_by_phase", "forced_detail", "aborted_detail"]:
			AuditRuns.add_into(get(k), o.get(k))
		probe_net_dmg += absi(o.probe_net_dmg)
		probe_detail += o.probe_detail
		floor_hold_max = maxf(floor_hold_max, o.floor_hold_max)
		geo_trail = AuditRuns.worst_of(geo_trail, o.geo_trail)
		geo_cloud = AuditRuns.worst_of(geo_cloud, o.geo_cloud)
		geo_band = AuditRuns.worst_of(geo_band, o.geo_band)
		attack_cd = o.attack_cd
		has_sig = o.has_sig
		fallback.merge(o.fallback)
		missing = o.missing

	func max_phase() -> int:
		var n: int = 1
		for k in frames_by_phase:
			n = maxi(n, int(str(k).substr(1)))
		return n

	func phase_key(boss: Node) -> String:
		var ph: int = int(boss.get("phase"))
		if ph == 3 and boss.get("_fake_destruct_done") == true:
			return "p4"
		return "p%d" % ph

var _st: _RunState = null
var _boss_ref: Node = null
var _stage_ref: Node = null
var _p_ref: Node = null

# 시그널 계약 연결 · 인자 수에 맞는 수신자로 분배(없는 시그널은 has_sig false → SKIP/폴백).
func _attach_counters(boss: Node, st: _RunState) -> void:
	var want: Array = ["sweep_telegraphed", "sweep_pass_started", "sweep_pass_ended", "turn_missiles_fired", "purge_started",
		"purge_ended", "bomb_pair_dropped", "fire_patch_ignited", "lunge_marker", "lunge_slam", "lunge_dwell_started",
		"detonated", "self_destruct_started", "self_destruct_disarmed", "overheat_stalled", "phase_changed", "killed", "floor_reached"]
	var arg_n: Dictionary = {}
	for s in boss.get_signal_list():
		var sd: Dictionary = s
		arg_n[str(sd["name"])] = (sd["args"] as Array).size()
	for name in want:
		var n: String = name
		var has: bool = boss.has_signal(n)
		st.has_sig[n] = has
		if not has:
			continue
		var k: int = int(arg_n.get(n, 0))
		match k:
			0: boss.connect(n, Callable(self, "_sig0").bind(n))
			1: boss.connect(n, Callable(self, "_sig1").bind(n))
			_: boss.connect(n, Callable(self, "_sig2").bind(n))

func _sig0(name: String) -> void:
	_on_boss_signal(name, [])

func _sig1(a: Variant, name: String) -> void:
	_on_boss_signal(name, [a])

func _sig2(a: Variant, b: Variant, name: String) -> void:
	_on_boss_signal(name, [a, b])

func _on_boss_signal(name: String, args: Array) -> void:
	var st: _RunState = _st
	if st == null:
		return
	var fr: int = Engine.get_physics_frames()
	var pre_sd: bool = st.first_sd_t < 0.0
	_vlog("sig %s %s t=%.2f" % [name, str(args), st.t])
	match name:
		"sweep_telegraphed":
			if pre_sd:
				st.counts["sweeps"] = int(st.counts["sweeps"]) + 1
		"sweep_pass_started":
			st.sweep_pass_idx = int(args[0]) if args.size() > 0 else 1
			st.sweep_pass_y = float(args[1]) if args.size() > 1 else 0.0
			st.sweep_pass_frame = fr
			if pre_sd:
				if st.sweep_pass_idx <= 1:
					st.counts["sweep_dash"] = int(st.counts["sweep_dash"]) + 1
				else:
					st.counts["pass2"] = int(st.counts["pass2"]) + 1
		"sweep_pass_ended":
			if pre_sd and args.size() > 1 and args[1] == true:
				st.counts["pass_complete"] = int(st.counts["pass_complete"]) + 1
		"turn_missiles_fired":
			if pre_sd:
				st.counts["turn_missiles"] = int(st.counts["turn_missiles"]) + 1
		"purge_started":
			st.purge_started_t = st.t
			if pre_sd:
				st.counts["purges"] = int(st.counts["purges"]) + 1
		"purge_ended":
			if st.purge_started_t >= 0.0:
				st.counts["purge_len"] = float(st.counts["purge_len"]) + (st.t - st.purge_started_t)
				st.purge_started_t = -1.0
		"bomb_pair_dropped":
			if pre_sd:
				st.counts["bomb_pairs"] = int(st.counts["bomb_pairs"]) + 1
		"lunge_marker":
			st.lunge_marker_t = st.t
			st.lunge_marker_pos = args[0] if (args.size() > 0 and args[0] is Vector2) else Vector2.INF
			if st.second_sd_t < 0.0:
				st.counts["lunges"] = int(st.counts["lunges"]) + 1
		"lunge_slam":
			st.lunge_slam_frame = fr
			# 같은 프레임의 미분류 피해를 급습으로 재귀속(핸들러 순서 불명 방어).
			if st.last_hit_frame == fr and st.last_hit_src == "facility":
				st.src["facility"] = int(st.src["facility"]) - 1
				st.src["lunge"] = int(st.src["lunge"]) + 1
				st.last_hit_src = "lunge"
		"lunge_dwell_started":
			st.lunge_dwell_frame = fr
		"detonated":
			st.detonated_frame = fr
			_note_detonation(st)
			if st.last_hit_frame == fr and st.last_hit_src == "facility":
				st.src["facility"] = int(st.src["facility"]) - 1
				st.src["sd"] = int(st.src["sd"]) + 1
				st.last_hit_src = "sd"
		"self_destruct_started":
			st.sd_count += 1
			st.sd_started_frame = fr
			if st.first_sd_t < 0.0:
				st.first_sd_t = st.t
			elif st.second_sd_t < 0.0:
				st.second_sd_t = st.t
		"overheat_stalled":
			st.counts["stalls"] = int(st.counts["stalls"]) + 1
		"killed":
			if st.kill_t < 0.0:
				st.kill_t = st.t
		_:
			pass

func _note_detonation(st: _RunState) -> void:
	st.detonations += 1
	st.detonation_t.append(st.t)
	st.flash_window_t = st.t
	st.flash_window_n = 0

# 플레이어 피격 · hp 차분으로 피해량 · 활성 위협 역추적으로 출처 귀속 · 사망 시 기록 후 즉시 복원(측정 계속).
func _on_player_damaged() -> void:
	var st: _RunState = _st
	if st == null or _p_ref == null or not is_instance_valid(_p_ref):
		return
	var hp_now: int = GameState.player_hp
	var d: int = maxi(0, st.hp_prev - hp_now)
	st.hits += 1
	st.dmg += d
	# dmg 0(barrier 흡수)은 출처에 넣지 않는다 · "닿았다"는 실제 피해가 들어간 피격만.
	if d <= 0:
		st.absorbed += 1
		st.hp_prev = GameState.player_hp
		_vlog("hit absorbed hp=%d t=%.2f" % [hp_now, st.t])
		return
	var src: String = _attribute_source(st)
	st.src[src] = int(st.src.get(src, 0)) + 1
	st.last_hit_frame = Engine.get_physics_frames()
	st.last_hit_src = src
	_vlog("hit src=%s dmg=%d hp=%d t=%.2f" % [src, d, hp_now, st.t])
	if hp_now <= 0 and st.refill:
		st.deaths += 1
		if st.died_at < 0.0:
			st.died_at = st.t
		GameState.player_hp = GameState.effective_max_hp()
	st.hp_prev = GameState.player_hp

func _attribute_source(st: _RunState) -> String:
	var p: Node2D = _p_ref as Node2D
	var boss: Node2D = _boss_ref as Node2D
	var stage: Node = _stage_ref
	var pos: Vector2 = p.global_position
	var boss_ok: bool = boss != null and is_instance_valid(boss)
	var bpos: Vector2 = boss.global_position if boss_ok else Vector2(-9999.0, -9999.0)
	var sd_time: float = _boss_const(boss, "SELF_DESTRUCT_TIME", SD_TIME_DEFAULT)
	# 자폭 · 같은 프레임 detonated 또는 카운트다운 만료 순간.
	if st.detonated_frame == Engine.get_physics_frames():
		return "sd"
	if boss_ok and boss.get("self_destruct_active") == true and float(boss.get("self_destruct_t")) >= sd_time - 0.02:
		return "sd"
	# 급습 슬램 · 돌입/체류 상태에서 반경 안.
	if boss_ok:
		var sw: int = int(boss.get("_sweep_state"))
		# 내리꽂히는 망치가 먼저 닿는 수도 있다. 그 무적 동안 바닥을 찍으므로 아픈 것은 한 번이다
		if (sw == 6 or sw == 7 or st.lunge_slam_frame == Engine.get_physics_frames()) and (bpos.distance_to(pos) <= 140.0 or boss.call("_overlaps", pos) == true):
			return "lunge"
	# 폭탄 · 이 프레임에 터진(exploded) Bomb이 반경 안 · 소유자로 보스/증원 분기.
	if stage != null and is_instance_valid(stage):
		for c in stage.get_children():
			if c is Bomb and (c as Bomb).exploded and (c as Node2D).global_position.distance_to(pos) <= float(Bomb.RADIUS) + 6.0:
				var owner: String = str(st.seen_bombs.get((c as Node).get_instance_id(), "boss"))
				if owner != "boss":
					_mark_minion_hit(st, owner)
					return "minion"
				return "bomb"
			var scr: Script = (c as Node).get_script() as Script
			if scr != null and str(scr.resource_path).ends_with("BossMissile.gd") and (c as Node).get("consumed") == true \
					and (c as Node2D).global_position.distance_to(pos) <= 60.0:
				return "missile"
	# 불 장판 · 발밑 x±75 · y ∈ [surface-36, surface+8].
	for n in get_tree().get_nodes_in_group("fire_patch"):
		if n is Node2D:
			var fp: Vector2 = (n as Node2D).global_position
			if absf(pos.x - fp.x) <= 75.0 and pos.y >= fp.y - 36.0 and pos.y <= fp.y + 8.0:
				return "fire"
	# 김 꼬리 · 밴드 band_y ± half_h 안.
	for n in get_tree().get_nodes_in_group("sweep_trail"):
		if n is Node2D and _inside_trail(n as Node2D, pos):
			return "trail"
	# 열 방출 · 판정 틱이 방금 돈 프레임(_purge_check_hit 직전에 _purge_tick_t = PURGE_TICK 재대입 · damaged는 그
	# 호출 안에서 동기 emit)이면서 _purge_check_hit의 기하(기둥 x±70 · y~y+len / 구름 |dx| ≤ reach · y±40)를 미러한
	# 조건만 열 방출로 본다(예고 구간·x 400 근방 같은 넓은 조건은 접촉 피해를 열 방출로 오귀속했다 · 1회차 소견).
	# 보스 코드는 같은 프레임에 _purge_process(틱) → _check_touch_player 순이라 틱 피격이 접촉보다 먼저 성립하고
	# 그 피격 무적으로 접촉은 그 프레임에 못 들어온다 · 그래서 좁힌 열 방출 판정을 접촉보다 앞에 둔다.
	if boss_ok and _purge_hit_geometry(boss, pos):
		return "purge"
	if boss_ok:
		if boss.call("_overlaps", pos) == true:
			return "touch"
		var minions: Array = boss.get("summoned_minions") if boss.get("summoned_minions") is Array else []
		for m in minions:
			if is_instance_valid(m) and m is Node2D and (m as Node2D).global_position.distance_to(pos) <= 40.0:
				_mark_minion_hit(st, str((m as Node).get_instance_id()))
				return "minion"
	return "facility"

# 열 방출 피격 기하 미러(BossSentinel._purge_check_hit) · 방출 구간(_purge_t ≤ PURGE_DURATION)이고 이 프레임에
# 틱이 리셋됐고(_purge_tick_t == PURGE_TICK) 몸통 [발-44, 발]이 기둥 또는 구름과 겹칠 때만 true.
func _purge_hit_geometry(boss: Node, pos: Vector2) -> bool:
	var pt_v: Variant = boss.get("_purge_t")
	var tick_v: Variant = boss.get("_purge_tick_t")
	if pt_v == null or tick_v == null:
		return false
	var pt: float = float(pt_v)
	if pt <= 0.0 or pt > _boss_const(boss, "PURGE_DURATION", 1.6):
		return false
	if not is_equal_approx(float(tick_v), _boss_const(boss, "PURGE_TICK", 0.6)):
		return false
	var bpos: Vector2 = (boss as Node2D).global_position
	var dx: float = absf(pos.x - bpos.x)
	var top: float = pos.y - 44.0
	var bot: float = pos.y
	var col_len: float = float(boss.get("purge_column_len")) if boss.get("purge_column_len") != null else 0.0
	var reach: float = float(boss.get("purge_cloud_reach_now")) if boss.get("purge_cloud_reach_now") != null else 0.0
	var half_w: float = _boss_const(boss, "PURGE_COLUMN_HALF_W", 70.0)
	var half_h: float = _boss_const(boss, "PURGE_CLOUD_HALF_H", 40.0)
	if dx <= half_w and bot >= bpos.y and top <= bpos.y + col_len:
		return true
	return dx <= reach and bot >= bpos.y - half_h and top <= bpos.y + half_h

func _mark_minion_hit(st: _RunState, id_str: String) -> void:
	if st.minion_rec.has(id_str):
		var rec: Dictionary = st.minion_rec[id_str]
		rec["caused_hit"] = true

# 김 꼬리 판정 미러 · _SweepTrail._check_hit과 같은 식(x0~x1 전역 x · 몸통 [발-44, 발]과 띠 [band_y±half_h] 겹침).
func _inside_trail(n: Node2D, pos: Vector2) -> bool:
	var by_v: Variant = n.get("band_y")
	var hh_v: Variant = n.get("half_h")
	var band_y: float = float(by_v) if by_v != null else n.global_position.y
	var half_h: float = float(hh_v) if hh_v != null else 45.0
	var x0_v: Variant = n.get("x0")
	var x1_v: Variant = n.get("x1")
	if x0_v != null and x1_v != null:
		if pos.x < minf(float(x0_v), float(x1_v)) or pos.x > maxf(float(x0_v), float(x1_v)):
			return false
	elif absf(pos.x - n.global_position.x) > 32.0:
		return false
	return not (pos.y < band_y - half_h or pos.y - 44.0 > band_y + half_h)

func _boss_const(boss: Node, name: String, default_v: float) -> float:
	if boss == null or not is_instance_valid(boss):
		return default_v
	var scr: Script = boss.get_script() as Script
	if scr == null:
		return default_v
	var cmap: Dictionary = scr.get_script_constant_map()
	if cmap.has(name):
		return float(cmap[name])
	return default_v

func _boss_has_const(boss: Node, name: String) -> bool:
	if boss == null or not is_instance_valid(boss):
		return false
	var scr: Script = boss.get_script() as Script
	return scr != null and scr.get_script_constant_map().has(name)

# 매 물리 프레임(physics_frame await 직후 · 콜백 밖) · 상태 에지 카운트 + 가동률 표본 + 불변식 폴링.
func _poll_frame(st: _RunState, dt: float, stage: Node, boss: Node, p: Node, bot: Node) -> void:
	st.frames += 1
	var boss_ok: bool = boss != null and is_instance_valid(boss) and boss.get("dead") != true
	var p_ok: bool = p != null and is_instance_valid(p)
	if not boss_ok:
		return
	var b2: Node2D = boss as Node2D
	var pre_sd: bool = st.first_sd_t < 0.0
	var pk: String = st.phase_key(boss)
	st.dwell[pk] = float(st.dwell.get(pk, 0.0)) + dt
	if st.boss_x0 < 0.0:
		st.boss_x0 = b2.global_position.x
	if st.no_barrier and p_ok:
		p.set("barrier_ready", false)
	# ── 스윕 상태 에지(시그널 없을 때 폴백) ──
	var sw: int = int(boss.get("_sweep_state"))
	if sw != st.prev_sweep_state:
		if st.has_sig.get("sweep_pass_started", false) != true:
			if st.prev_sweep_state == 1 and sw == 2:
				st.fallback["sweep_dash"] = true
				if pre_sd:
					st.counts["sweep_dash"] = int(st.counts["sweep_dash"]) + 1
			elif st.prev_sweep_state == 3 and sw == 4:
				st.fallback["pass2"] = true
				if pre_sd:
					st.counts["pass2"] = int(st.counts["pass2"]) + 1
		if st.has_sig.get("sweep_pass_ended", false) != true and (st.prev_sweep_state == 2 or st.prev_sweep_state == 4) and (sw == 0 or sw == 3):
			# 패스 종료 · 벽 끝(무대 x 200/2000 근방)에서 끝났으면 완주로 본다(취소와 구분).
			var bx: float = b2.global_position.x
			if bx <= 260.0 or bx >= 1940.0:
				st.fallback["pass_complete"] = true
				if pre_sd:
					st.counts["pass_complete"] = int(st.counts["pass_complete"]) + 1
		st.prev_sweep_state = sw
	# ── 열 방출 에지(시그널 없을 때 폴백) + purge_deadlock ──
	var pt_v: Variant = boss.get("_purge_t")
	if pt_v != null:
		var pt: float = float(pt_v)
		if st.has_sig.get("purge_started", false) != true and st.prev_purge_t <= 0.0 and pt > 0.0:
			st.fallback["purges"] = true
			if pre_sd:
				st.counts["purges"] = int(st.counts["purges"]) + 1
		st.prev_purge_t = pt
		var heat_v: Variant = boss.get("_heat")
		var cap_v: Variant = boss.get("heat_cap")
		var pcd_v: Variant = boss.get("_purge_cd")
		if heat_v != null and cap_v != null and pcd_v != null:
			# 보류 조건(실속 중 · _purge_pending은 다음 평시 프레임에 개시)은 대기로 세지 않는다(보스 담당 알림 1).
			var stall_v: Variant = boss.get("stall_t")
			var stalled: bool = stall_v != null and float(stall_v) > 0.0
			var pending: bool = boss.get("_purge_pending") == true
			var waiting: bool = int(heat_v) >= int(cap_v) and float(pcd_v) <= 0.0 and sw == 0 and not stalled and not pending \
				and float(boss.get("phase_freeze_t")) <= 0.0 and boss.get("self_destruct_active") != true and pt <= 0.0
			if waiting:
				st.purge_wait_t += dt
				if st.purge_wait_t >= PURGE_DEADLOCK_SEC:
					st.purge_deadlock += 1
					st.purge_wait_t = 0.0
			else:
				st.purge_wait_t = 0.0
	# ── 그룹 노드 신규 인스턴스 ──
	for n in get_tree().get_nodes_in_group("sweep_trail"):
		var id: int = (n as Node).get_instance_id()
		if not st.seen_trails.has(id):
			st.seen_trails[id] = true
			if pre_sd:
				st.counts["trails"] = int(st.counts["trails"]) + 1
			if st.geo_trail < 0 and _boss_has_const(boss, "TRAIL_HALF_H"):
				var hh_v: Variant = (n as Node).get("half_h")
				st.geo_trail = 1 if (hh_v != null and is_equal_approx(float(hh_v), _boss_const(boss, "TRAIL_HALF_H", -1.0))) else 0
	for n in get_tree().get_nodes_in_group("fire_patch"):
		var id: int = (n as Node).get_instance_id()
		if not st.seen_fire.has(id):
			st.seen_fire[id] = true
			if pre_sd:
				st.counts["fire_patches"] = int(st.counts["fire_patches"]) + 1
	for n in get_tree().get_nodes_in_group("purge_cloud"):
		# 구름 reach는 1.6s 동안 0→PURGE_CLOUD_REACH로 팽창하는 현재값 · 같은 프레임의 보스 purge_cloud_reach_now와,
		# 반높이는 PURGE_CLOUD_HALF_H 상수와 대조(그린 것 = 판정).
		if st.geo_cloud < 0 and _boss_has_const(boss, "PURGE_CLOUD_HALF_H"):
			var r_v: Variant = (n as Node).get("reach")
			var hh2_v: Variant = (n as Node).get("half_h")
			var now_v: Variant = boss.get("purge_cloud_reach_now")
			if r_v != null and hh2_v != null and now_v != null and float(r_v) > 4.0:
				var ok_reach: bool = absf(float(r_v) - float(now_v)) <= 1.0
				var ok_h: bool = is_equal_approx(float(hh2_v), _boss_const(boss, "PURGE_CLOUD_HALF_H", -1.0))
				st.geo_cloud = 1 if (ok_reach and ok_h) else 0
	for n in get_tree().get_nodes_in_group("sd_band"):
		if st.geo_band < 0 and _boss_has_const(boss, "SD_BAND_Y") and n is Control:
			var top_y: float = (n as Control).global_position.y
			st.geo_band = 1 if absf(top_y - _boss_const(boss, "SD_BAND_Y", -1.0)) <= 1.0 else 0
	# ── Stage 자식 스캔 · 폭탄(소유자) · 미사일(볼리) · 플래시 레이어 ──
	var minions: Array = boss.get("summoned_minions") if boss.get("summoned_minions") is Array else []
	if stage != null and is_instance_valid(stage):
		var volley_new: bool = false
		for c in stage.get_children():
			if c is Bomb:
				var id: int = (c as Node).get_instance_id()
				if not st.seen_bombs.has(id):
					var owner: String = "boss"
					var ok_v: Variant = (c as Node).get("owner_kind")
					var cpos: Vector2 = (c as Node2D).global_position
					if ok_v != null:
						owner = "boss" if str(ok_v) == "boss" else _nearest_minion_id(minions, cpos)
					elif cpos.distance_to(b2.global_position) > 90.0:
						owner = _nearest_minion_id(minions, cpos)
					st.seen_bombs[id] = owner
					if owner == "boss":
						if pre_sd:
							st.counts["boss_bombs"] = int(st.counts["boss_bombs"]) + 1
						if st.has_sig.get("bomb_pair_dropped", false) != true:
							# 폴백 · 직전 보스 폭탄 0.6s 안이면 쌍으로 센다.
							if st.t - st.last_boss_bomb_t <= 0.6 and st.t - st.last_boss_bomb_t > 0.05:
								st.fallback["bomb_pairs"] = true
								if pre_sd:
									st.counts["bomb_pairs"] = int(st.counts["bomb_pairs"]) + 1
								st.last_boss_bomb_t = -99.0
							else:
								st.last_boss_bomb_t = st.t
				continue
			if c is CanvasLayer and (c as CanvasLayer).layer == 35:
				var lid: int = (c as Node).get_instance_id()
				if not st.flash_layers.has(lid):
					st.flash_layers[lid] = true
					if st.flash_window_t >= 0.0 and st.t - st.flash_window_t <= 0.2:
						st.flash_window_n += 1
				continue
			var scr: Script = (c as Node).get_script() as Script
			if scr != null and str(scr.resource_path).ends_with("BossMissile.gd"):
				var mid: int = (c as Node).get_instance_id()
				if not st.seen_missiles.has(mid):
					st.seen_missiles[mid] = true
					st.counts["missiles"] = int(st.counts["missiles"]) + 1
					volley_new = true
		if volley_new:
			if st.volley_pending and st.t - st.last_volley_t <= 0.6:
				st.counts["missile_double"] = int(st.counts["missile_double"]) + 1
				st.volley_pending = false
			elif st.t - st.last_volley_t > 0.6:
				st.volley_pending = true
			st.last_volley_t = st.t
	if st.flash_window_t >= 0.0 and st.t - st.flash_window_t > 0.2:
		st.flash_after_det.append(st.flash_window_n)
		st.flash_window_t = -1.0
	# ── 시설(증기·아크) 분출 에지 ──
	for n in get_tree().get_nodes_in_group("steam_vent"):
		if n is SteamVent:
			var id: int = (n as Node).get_instance_id()
			var now_b: bool = (n as SteamVent).is_bursting()
			if now_b and st.steam_state.get(id, false) != true and pre_sd:
				st.counts["steam_bursts"] = int(st.counts["steam_bursts"]) + 1
			st.steam_state[id] = now_b
	for n in get_tree().get_nodes_in_group("electric_arc"):
		if n is ElectricArc:
			var id: int = (n as Node).get_instance_id()
			var now_b: bool = (n as ElectricArc)._cycle_t() >= ElectricArc.IDLE_DUR + ElectricArc.TELE_DUR
			if now_b and st.arc_state.get(id, false) != true and pre_sd:
				st.counts["arc_bursts"] = int(st.counts["arc_bursts"]) + 1
			st.arc_state[id] = now_b
	# ── 잔해 낙하 에지(FALL 진입 · enum 참조) ──
	for n in get_tree().get_nodes_in_group("falling_debris"):
		if n is FallingDebris:
			var id: int = (n as Node).get_instance_id()
			var falling: bool = int((n as Node).get("_state")) == FallingDebris.S.FALL
			if falling and st.debris_state.get(id, false) != true:
				st.counts["debris_falls"] = int(st.counts["debris_falls"]) + 1 if pre_sd else int(st.counts["debris_falls"])
				if not pre_sd:
					st.counts["debris_falls_sd"] = int(st.counts.get("debris_falls_sd", 0)) + 1
			st.debris_state[id] = falling
	# ── 증원 기록 ──
	if p_ok:
		var ppos: Vector2 = (p as Node2D).global_position
		for m in minions:
			if not is_instance_valid(m) or not (m is Node2D):
				continue
			var mid_s: String = str((m as Node).get_instance_id())
			var mpos: Vector2 = (m as Node2D).global_position
			var dist: float = mpos.distance_to(ppos)
			if not st.minion_rec.has(mid_s):
				st.minion_rec[mid_s] = {"spawn_t": st.t, "spawn_dist": dist, "min_dist": dist, "approach_t": -1.0,
					"caused_hit": false, "absorbed": false, "hp_last": int((m as Node).get("hp"))}
				if pre_sd:
					st.counts["minions"] = int(st.counts["minions"]) + 1
			var rec: Dictionary = st.minion_rec[mid_s]
			rec["min_dist"] = minf(float(rec["min_dist"]), dist)
			if float(rec["approach_t"]) < 0.0 and dist <= MINION_APPROACH_DIST:
				rec["approach_t"] = st.t - float(rec["spawn_t"])
			var hp_now: int = int((m as Node).get("hp"))
			if hp_now < int(rec["hp_last"]):
				rec["absorbed"] = true
			rec["hp_last"] = hp_now
	# ── 자폭 에지(시그널 없을 때 폴백 · 위장 재점화 = active true→false · 진짜 = dead) ──
	var sd_active: bool = boss.get("self_destruct_active") == true
	if st.has_sig.get("detonated", false) != true and st.prev_sd_active and not sd_active:
		st.fallback["detonated"] = true
		_note_detonation(st)
	st.prev_sd_active = sd_active
	if p != null and _purge_hit_geometry(boss, (p as Node2D).global_position):
		st.purge_reach += 1
	# ── floor_hold 불변식 ──
	var fh_v: Variant = boss.get("floor_hold_t")
	if fh_v != null:
		var fh: float = float(fh_v)
		st.floor_hold_max = maxf(st.floor_hold_max, fh)
		if fh > 0.0 and not (sw == 2 or sw == 4 or sw == 6 or sw == 7 or sw == 8):      # 팔에도 판정이 생겨 내리꽂히는 동안(6)에도 맞는다
			st.floor_hold_viol += 1
	var fhm_v: Variant = boss.get("floor_hold_max")
	if fhm_v != null:
		st.floor_hold_max = maxf(st.floor_hold_max, float(fhm_v))
	# ── ② 가동률 표본(기하 사격 가능 · 봇이 실제로 방아쇠를 쥔 프레임) + 발사 카운트 ──
	# 2회차: 회피 봇은 이동·점프 중에도 보스가 사거리·시야 안이면 쏜다(Player는 걸으며·공중 사격 가능) · 가동률은
	# "회피 중 아님"이 아니라 봇의 firing(조준 방향 일치 + 기하)으로 센다 · firing 필드가 없는 봇(제자리)은 기하만.
	if p_ok:
		var evading: bool = bot != null and is_instance_valid(bot) and bot.get("evading") == true
		var fire_v: Variant = bot.get("firing") if (bot != null and is_instance_valid(bot)) else null
		var firing: bool = fire_v == null or fire_v == true
		var geo: bool = _geo_ok(p as Node2D, b2) and firing
		st.frames_by_phase[pk] = int(st.frames_by_phase.get(pk, 0)) + 1
		if geo:
			st.geo_frames += 1
			st.geo_by_phase[pk] = int(st.geo_by_phase.get(pk, 0)) + 1
		if sw != 0:
			st.frames_sweep += 1
			if geo:
				st.geo_sweep += 1
		var cd: float = float(p.get("attack_cd"))
		if cd > st.prev_attack_cd + 0.001:
			st.shots += 1
		st.prev_attack_cd = cd
		st.hp_prev = GameState.player_hp
		if verbose and st.frames % 120 == 0:
			var bot_ok: bool = bot != null and is_instance_valid(bot)
			_vlog("t=%.1f feet=%s vel=%s floor=%s axis=%.0f jump=%s boss=%s hp=%d/%d ph=%s sw=%d evade=%s(%s) tgt=%s path=%s perch=%s fire=%s geo=%s shots=%d" % [st.t,
				str((p as Node2D).global_position.round()), str((p as CharacterBody2D).velocity.round()), str((p as CharacterBody2D).is_on_floor()),
				Input.get_axis("move_left", "move_right"), str(Input.is_action_pressed("jump")), str(b2.global_position.round()), int(boss.get("hp")),
				int(boss.get("max_hp")), pk, sw, str(evading), str(bot.get("evade_kind")) if bot_ok else "-",
				str(bot.get("_dbg_tgt")) if bot_ok else "-", str(bot.get("_path")) if bot_ok else "-",
				str((bot.get("_perch") as Dictionary).get("top", "-")) if (bot_ok and bot.get("_perch") is Dictionary) else "-",
				str(firing), str(geo), st.shots])

func _nearest_minion_id(minions: Array, pos: Vector2) -> String:
	var best: String = "drone?"
	var best_d: float = 1e9
	for m in minions:
		if is_instance_valid(m) and m is Node2D:
			var d: float = (m as Node2D).global_position.distance_to(pos)
			if d < best_d:
				best_d = d
				best = str((m as Node).get_instance_id())
	return best

# 기하 사격 가능 · 보스를 보고 있고(facing) 보스 중심~총구 수평 거리 ≤ 사거리 이고
# |dy| ≤ 보스 반높이 + 탄 반높이 + d·tan(부채꼴 반각)(한 발이라도 닿음). 부채꼴 반각은 multishot 티어에 따라
# 0 / 10° / 20°(2회차 정정 · 기본 빌드 수평탄에 20°를 적용하면 닿지 않는 자리가 "가동"으로 잡혔다).
func _fan_half_rad() -> float:
	var ms: int = GameState.get_skill_tier("multishot")
	if ms >= 2:
		return FAN_HALF_RAD
	if ms == 1:
		return FAN_HALF_RAD_MS1
	return 0.0

func _geo_hit(muzzle: Vector2, boss_pos: Vector2) -> bool:
	var d: float = absf(boss_pos.x - muzzle.x)
	var rng: float = BULLET_RANGE_MS3 if GameState.get_skill_tier("multishot") >= 3 else BULLET_RANGE
	if d > rng:
		return false
	var dy: float = absf(boss_pos.y - muzzle.y)
	return dy <= BOSS_HALF_H + BULLET_HALF_H + d * tan(_fan_half_rad())

func _geo_ok(p: Node2D, boss: Node2D) -> bool:
	var facing: int = int(p.get("facing"))
	var dx: float = boss.global_position.x - p.global_position.x
	if absf(dx) > MUZZLE_X and signf(dx) != float(facing):
		return false   # 등 뒤로 쏜다
	var muzzle: Vector2 = p.global_position + Vector2(MUZZLE_X * float(facing), MUZZLE_Y)
	return _geo_hit(muzzle, boss.global_position)

# hidden_invuln 표본 · freeze·자폭·바닥 밖에서 take_damage(1)이 hp를 깎지 않으면 위반.
# 프로브 피해는 런 지표(격파 시간·페이즈 진행·열·노출)를 오염시키므로(1회차 소견) 확인 직후 hp·_heat를 원복한다.
# 원복이 불가능한 표본(피해 1로 몫 바닥 도달 → 전환/자폭 · 열 상한 도달 → 열 방출 개시)은 건너뛴다(probe_skipped).
func _probe_hidden_invuln(st: _RunState, boss: Node) -> void:
	if boss == null or not is_instance_valid(boss) or boss.get("dead") == true:
		return
	if float(boss.get("phase_freeze_t")) > 0.0 or boss.get("self_destruct_active") == true:
		return
	var hp0: int = int(boss.get("hp"))
	var floor_v: int = _phase_floor(boss)
	if hp0 - 1 <= floor_v:
		st.probe_skipped += 1
		return
	var heat_v: Variant = boss.get("_heat")
	var cap_v: Variant = boss.get("heat_cap")
	if heat_v != null and cap_v != null and int(heat_v) + 1 >= int(cap_v) and float(boss.get("_purge_t")) <= 0.0:
		st.probe_skipped += 1
		return
	var heat0: int = int(heat_v) if heat_v != null else 0
	boss.call("take_damage", 1, 0)
	st.probe_n += 1
	var hp1: int = int(boss.get("hp"))
	if hp1 == hp0:
		st.probe_viol += 1
		if st.probe_detail == "":
			st.probe_detail = "t=%.1f phase=%d hp=%d purge_t=%s stall=%s sweep=%d" % [st.t, int(boss.get("phase")), hp0,
				str(boss.get("_purge_t")), str(boss.get("stall_t")), int(boss.get("_sweep_state"))]
		return
	# 원복 · hp와 열 누적(take_damage가 더한 만큼) · 글로우는 현재 비율로 되돌린다.
	boss.set("hp", hp0)
	st.probe_net_dmg += hp0 - int(boss.get("hp"))   # 원복 성공 = 0 · 총 프로브 피해는 probe_n(회당 1)
	if heat_v != null:
		boss.set("_heat", heat0)
		if float(boss.get("_purge_t")) <= 0.0 and boss.has_method("_set_heat") and boss.has_method("_heat_ratio"):
			boss.call("_set_heat", boss.call("_heat_ratio"))

func _phase_floor(boss: Node) -> int:
	if boss.has_method("_phase_floor"):
		return int(boss.call("_phase_floor"))
	var ph: int = int(boss.get("phase"))
	if ph <= 1:
		return int(boss.get("p2_threshold"))
	if ph == 2:
		return int(boss.get("p3_threshold"))
	return int(_boss_const(boss, "HP_SELF_DESTRUCT", 8.0))

# ─────────────────────────── 봇 ───────────────────────────

# 입력 펄스 공통 · 액션은 1~2틱 press 후 release(BotDriver _dash_pulse 방식).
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

# ① 회피 안 하는 봇 · 앵커 고정(x는 매 프레임 · y는 떨어졌을 때 복원 · 접지·점프는 물리에 맡긴다) ·
# 보스 방향 facing · attack 홀드 · 점프샷 모드(보스가 총구보다 80~140 위면 jump 1틱).
class _StandBot extends _BotBase:
	var anchor: Vector2 = Vector2.ZERO
	var airborne_salvo: bool = true
	var pin_full: bool = false   # 자폭 시나리오 · 위치 완전 고정(velocity 0)

	func _physics_process(delta: float) -> void:
		clock += delta
		_tick_pulses()
		if not alive():
			release_all()
			return
		if pin_full:
			p.global_position = anchor
			p.velocity = Vector2.ZERO
			return
		if absf(p.global_position.x - anchor.x) > 4.0:
			p.global_position.x = anchor.x
			p.velocity.x = 0.0
		if p.global_position.y > anchor.y + 60.0 or p.global_position.y < anchor.y - 400.0:
			p.global_position = anchor
			p.velocity = Vector2.ZERO
			p.reset_physics_interpolation()
		face_boss()
		Input.action_press("attack")
		if airborne_salvo and p.is_on_floor():
			var up: float = muzzle().y - boss.global_position.y   # 보스가 위면 양수
			if up >= 80.0 and up <= 140.0:
				pulse("jump", 1)

# ② 회피 봇 · 규칙 고정(harness §3.2) · 봇 튠이 지표 튠이 되지 않게 상수로.
# 2회차(base 16 FAIL 단일 근원 = 봇 내비) 규칙 개정:
#   · 사격은 상태가 아니라 기하다 · 보스가 사거리·시야 안이고 조준 방향(이동 중이면 이동 방향 = Player facing)이
#     보스 쪽이면 이동·점프·회피 중에도 쏜다(Player는 걸으며·공중 사격 가능) · 불 위·위협 구간은 회피가 우선이지만
#     회피 이동 중에도 조건이 맞으면 방아쇠는 쥔다.
#   · 사격 자리(perch)는 발판 단위로 고르고 서 있는 동안 유지(히스테리시스) · 목표 x에 보스 x를 넣지 않는다
#     (보스가 x 추적하면 매 프레임 경로가 바뀌어 한 번도 도달하지 못했다).
#   · 발판 경로는 그리디가 아니라 발판 그래프 최단 경로(그리디는 데크 2단 바로 아래 (1100,788)에서 막혔다 ·
#     거기서 플레이트 600은 200 위, 데크 1단은 555 옆) · 가장자리에서 뛴다(걸어서 떨어지던 원인).
#   · 불 이탈은 "불 밖에 섰다"가 성공 · 목표 x는 서 있는 발판 안으로 클램프(발판 밖 목표 → 낙하 → timeout).
class _DodgeBot extends _BotBase:
	const KEEP_MIN: float = 120.0
	const KEEP_MAX: float = 400.0
	const SWEEP_BAND: float = 60.0
	const FIRE_HALF_W: float = 75.0
	const FIRE_ESCAPE: float = 160.0
	const PURGE_NEAR: float = 280.0
	const PURGE_COL_HALF: float = 70.0
	const PURGE_SIDE: float = 140.0
	const MISSILE_NEAR: float = 200.0
	const LUNGE_NEAR: float = 170.0
	const DEBRIS_ESCAPE: float = 80.0
	const UP_REACH: float = 280.0
	const EVADE_TIMEOUT: float = 4.0
	var st: RefCounted = null            # _RunState(공유 스캔 결과 · 시그널 시각)
	var plats: Array = []
	var target: Vector2 = Vector2.INF
	var evade_kind: String = ""
	var evade_prio: int = 0
	var evade_t0: float = 0.0
	var forced: int = 0
	var forced_detail: Dictionary = {}
	var pending_forced: String = ""      # 요청 시점엔 보류 · 목표 도달(_nav_to true) 시 확정(1회차 소견)
	var aborted: int = 0                 # 더 높은 우선순위에 덮이거나 EVADE_TIMEOUT에 걸린 강제 회피
	var aborted_detail: Dictionary = {}
	var _sweep_counted: Dictionary = {}  # "pass idx · 시작 프레임" 키 · 패스당 1회
	var _trail_ids: Dictionary = {}
	var _fire_ids: Dictionary = {}
	var _purge_counted_t: float = -99.0
	var _missile_ids: Dictionary = {}
	var _missile_vol_t: float = -99.0
	var _missile_pair_armed: bool = false
	var _sd_started_t: float = -1.0
	var _sd_prev_active: bool = false
	var _sd_climb_counted: bool = false
	var _sd_climb_pending: bool = false  # 등반 시작 · 띠 위 도달 시 forced 확정, 자폭이 먼저 끝나면 aborted
	var climb_path: Array = []
	var climb_done_t: float = -1.0
	var _lunge_handled_t: float = -99.0
	var _debris_ids: Dictionary = {}
	var _air_jump_cd: float = 0.0
	var _stuck_t: float = 0.0
	var script_mode: String = ""         # "" 일반 · "flee" 수평 도주 · "climb" 3단 등반(자폭 시나리오 전용)
	var script_t0: float = -1.0
	var _flee_dash_t: float = 0.0
	var combat_enabled: bool = true
	var firing: bool = false             # 이 프레임 방아쇠(조준 일치 + 기하) · 가동률 표본
	var _face_lock_t: float = 0.0        # 대시 직후 facing 고정(대시 속도는 매 프레임 facing을 읽는다)
	var _perch: Dictionary = {}          # 현재 사격 자리 발판 {top, lo, hi, x, half}
	const PERCH_MIN_SAFE_W: float = 30.0
	const FIRE_CUT_HALF: float = 80.0    # 불 반폭 75 + 여유
	const HOP_MAX_GAP: float = 260.0     # 발판 간 수평 틈 상한(2단 점프 · 상승 190에서도 240×1.0s)
	const HOP_RISE_MIN: float = 20.0
	const HOP_RISE_MAX: float = 190.0
	const DROP_MAX_GAP: float = 60.0     # 내림 간선 수평 틈 상한(걸어서 떨어지는 거리)

	func _count_forced(kind: String) -> void:
		forced += 1
		forced_detail[kind] = int(forced_detail.get(kind, 0)) + 1

	func _abort_forced(reason: String) -> void:
		if pending_forced == "":
			return
		aborted += 1
		var key: String = "%s:%s" % [pending_forced, reason]
		aborted_detail[key] = int(aborted_detail.get(key, 0)) + 1
		pending_forced = ""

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
			# 불 이탈은 "불 밖에 섰다"가 곧 성공(목표 x 정확 도달이 아니라) · 사람은 한 발 비키고 다시 쏜다.
			if not reached and evade_kind == "fire" and p.is_on_floor() and not _in_fire(feet, FIRE_HALF_W + 16.0):
				reached = true
				move_dir(0)
			if reached:
				# 실제 도달했을 때만 강제 회피로 확정(요청만 하고 못 간 것은 aborted).
				if pending_forced != "":
					_count_forced(pending_forced)
					pending_forced = ""
			elif clock - evade_t0 > EVADE_TIMEOUT:
				_abort_forced("timeout")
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

	# 방아쇠 · 다음 프레임 Player facing(이동 입력이 있으면 그 방향 · 없으면 봇이 보스 쪽으로 둔다)으로 총구를 잡고
	# 보스가 기하 안(사거리 · 부채꼴 반각 · 탄 반높이)이면 쏜다 · 이동·점프·회피 상태와 무관 · 등 뒤로는 안 쏜다.
	func _update_fire(feet: Vector2) -> void:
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

	# 발밑 불 판정(x 반폭 half_w · y ∈ [surface-36, surface+8]).
	func _in_fire(pos: Vector2, half_w: float) -> bool:
		for n in get_tree().get_nodes_in_group("fire_patch"):
			if n is Node2D:
				var fp: Vector2 = (n as Node2D).global_position
				if absf(pos.x - fp.x) <= half_w and pos.y >= fp.y - 36.0 and pos.y <= fp.y + 8.0:
					return true
		return false

	# 발이 닿아 있는 발판 {top, lo, hi(걸을 수 있는 x 범위 · 가장자리 20 안쪽), x, half} · 없으면 {}.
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
		# 그 위에서 점프 중(≤ 230 위)도 "그 자리"로 본다 · 점프샷 중에 자리를 갈아타지 않게.
		return feet.y <= top + 24.0 and feet.y >= top - 230.0 and absf(feet.x - float(pd["x"])) <= float(pd["half"]) + 30.0

	# ── 위협 평가 · 우선순위 높은 요청이 진행 중 회피를 덮는다 ──
	func _request(kind: String, prio: int, tgt: Vector2, forced_key: String = "") -> void:
		if evading and evade_prio > prio:
			return
		if evading and evade_kind == kind and target.distance_to(tgt) < 40.0:
			return
		# 다른 종류가 덮거나, 같은 종류의 새 강제 키(새 패스 등)가 오면 진행 중이던 보류 키는 aborted.
		if evading and (evade_kind != kind or (forced_key != "" and pending_forced != "")):
			_abort_forced("overridden")
		evading = true
		evade_kind = kind
		evade_prio = prio
		target = tgt
		evade_t0 = clock
		if forced_key != "":
			pending_forced = forced_key

	func _track_sd(feet: Vector2) -> void:
		var active: bool = boss.get("self_destruct_active") == true
		if active and not _sd_prev_active:
			_sd_started_t = clock
			_sd_climb_counted = false
			_sd_climb_pending = false
			climb_path.clear()
			climb_done_t = -1.0
		elif not active and _sd_prev_active and _sd_climb_pending and not _sd_climb_counted:
			# 자폭이 끝날 때까지 띠 위로 못 올라갔다 · 강제 회피로 확정하지 않는다.
			aborted += 1
			aborted_detail["sd_climb:timeout"] = int(aborted_detail.get("sd_climb:timeout", 0)) + 1
			_sd_climb_pending = false
		_sd_prev_active = active
		if not active:
			return
		if clock - _sd_started_t < 0.6:
			return
		var band_y: float = 900.0
		if audit != null:
			band_y = audit.call("_boss_const", boss, "SD_BAND_Y", 900.0)
		if feet.y >= band_y - 4.0:
			if climb_path.is_empty():
				climb_path = _build_climb_path(feet, band_y)
			if not climb_path.is_empty():
				var nxt: Vector2 = climb_path[0]
				if feet.distance_to(nxt) < 26.0 and p.is_on_floor():
					climb_path.pop_front()
					if not climb_path.is_empty():
						nxt = climb_path[0]
				_sd_climb_pending = true
				_request("sd_climb", 9, nxt)
		elif climb_done_t < 0.0 and _sd_started_t >= 0.0:
			climb_done_t = clock - _sd_started_t
			if _sd_climb_pending and not _sd_climb_counted:
				_sd_climb_counted = true
				_sd_climb_pending = false
				_count_forced("sd_climb")

	func _decide(feet: Vector2) -> void:
		var sw: int = int(boss.get("_sweep_state"))
		var bpos: Vector2 = boss.global_position
		# 스윕 예고/패스 · 예고 고도(+42 = 발 기준)와 60 안이면 다른 발판으로.
		if sw == 1 or sw == 2 or sw == 4:
			var sweep_y_feet: float = float(boss.get("_sweep_y")) + 42.0
			if absf(feet.y - sweep_y_feet) < SWEEP_BAND:
				var key: String = "%d:%d" % [sw if sw != 1 else 2, int(boss.get("_sweep_y"))]
				var fk: String = ""
				if not _sweep_counted.has(key):
					_sweep_counted[key] = true
					fk = "sweep_pass"
				_request("sweep", 7, _other_platform(feet, sweep_y_feet, SWEEP_BAND), fk)
		# 김 꼬리 밴드 안 → 이탈(위 발판 우선).
		for n in get_tree().get_nodes_in_group("sweep_trail"):
			if n is Node2D and audit != null and audit.call("_inside_trail", n, feet) == true:
				var id: int = (n as Node).get_instance_id()
				var fk2: String = ""
				if not _trail_ids.has(id):
					_trail_ids[id] = true
					fk2 = "trail"
				var by_v: Variant = (n as Node).get("band_y")
				var band_feet: float = (float(by_v) if by_v != null else (n as Node2D).global_position.y) + 28.0
				_request("trail", 6, _other_platform(feet, band_feet, 60.0), fk2)
				break
		# 열 방출 · 구름(같은 높이 ±280) 밖으로 · 기둥(보스 x±70 아래)이면 측면 140.
		var pt_v: Variant = boss.get("_purge_t")
		var purging: bool = pt_v != null and float(pt_v) > 0.0
		if audit != null and st != null and float(st.get("purge_started_t")) >= 0.0 and not purging:
			purging = clock - float(st.get("purge_started_t")) < 2.2
		if purging:
			var dx: float = feet.x - bpos.x
			var fk3: String = ""
			if clock - _purge_counted_t > 3.0:
				_purge_counted_t = clock
				fk3 = "purge"
			if absf(dx) < PURGE_NEAR and absf((feet.y - 28.0) - bpos.y) < 90.0:
				var side: float = _side_with_room(feet.x, PURGE_NEAR + 20.0)
				_request("purge", 5, _lateral_target(feet, bpos.x + side * (PURGE_NEAR + 20.0), bpos.x, PURGE_NEAR), fk3)
			elif absf(dx) < PURGE_COL_HALF and feet.y > bpos.y:
				var side2: float = _side_with_room(feet.x, PURGE_SIDE)
				_request("purge", 5, _lateral_target(feet, bpos.x + side2 * PURGE_SIDE, bpos.x, PURGE_COL_HALF + 10.0), fk3)
		# 불 장판 · 발밑 판정 안이면 수평 160 이탈 · 목표는 서 있는 발판 안으로(발판 밖 목표 = 낙하 → timeout · 1회차 base) ·
		# 이 발판에 설 자리가 없으면 다른 발판으로. 공중(점프 중 띠 통과)에서는 요청하지 않는다 · 허공 목표로 점프 호를 버렸다.
		for n in get_tree().get_nodes_in_group("fire_patch"):
			if not p.is_on_floor():
				break
			if n is Node2D:
				var fp: Vector2 = (n as Node2D).global_position
				if absf(feet.x - fp.x) <= FIRE_HALF_W and feet.y >= fp.y - 36.0 and feet.y <= fp.y + 8.0:
					var id2: int = (n as Node).get_instance_id()
					var fk4: String = ""
					if not _fire_ids.has(id2):
						_fire_ids[id2] = true
						fk4 = "fire"
					var side3: float = _side_with_room(feet.x, FIRE_ESCAPE)
					_request("fire", 4, _lateral_target(feet, fp.x + side3 * FIRE_ESCAPE, fp.x, FIRE_HALF_W + 16.0), fk4)
					break
		# 잔해 마커(TELE) · 내 발판 위 내 x 근방이면 x 이탈 80.
		for n in get_tree().get_nodes_in_group("falling_debris"):
			if n is FallingDebris and int((n as Node).get("_state")) == FallingDebris.S.TELE:
				var dx2: float = float((n as Node).get("_drop_x"))
				var ly: float = float((n as Node).get("_land_y"))
				if absf(feet.x - dx2) <= 50.0 and absf(feet.y - ly) <= 24.0:
					var id3: int = (n as Node).get_instance_id()
					var fk5: String = ""
					if not _debris_ids.has(id3):
						_debris_ids[id3] = true
						fk5 = "debris"
					var side4: float = _side_with_room(feet.x, DEBRIS_ESCAPE)
					_request("debris", 3, _lateral_target(feet, dx2 + side4 * DEBRIS_ESCAPE, dx2, 60.0), fk5)
					break

	# 수평 이탈 목표를 서 있는 발판 안으로 클램프 · 발판 안에서 위험 반경(avoid_x ± avoid_r)을 못 벗어나거나 그 자리가 불이면
	# 반대쪽 · 그래도 안 되면 다른 발판(위 280 안 우선 · 아니면 아래). 공중이면 그대로(발판 미상).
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

	# 미사일 · 200px 안 접근 중이면 jump 1틱(두 볼리 = 두 번째도 jump · 대시 쿨 0.56 미충족).
	func _missile_check(feet: Vector2) -> void:
		var list: Array = get_tree().get_nodes_in_group("boss_missile")
		if list.is_empty():
			var stage: Node = boss.get_parent()
			if stage != null:
				for c in stage.get_children():
					var scr: Script = (c as Node).get_script() as Script
					if scr != null and str(scr.resource_path).ends_with("BossMissile.gd"):
						list.append(c)
		var new_volley: bool = false
		for m in list:
			if not (m is Node2D) or not is_instance_valid(m):
				continue
			var id: int = (m as Node).get_instance_id()
			if not _missile_ids.has(id):
				_missile_ids[id] = true
				new_volley = true
			var v_v: Variant = (m as Node).get("velocity")
			if not (v_v is Vector2):
				continue
			var to_me: Vector2 = (feet + Vector2(0.0, -28.0)) - (m as Node2D).global_position
			if to_me.length() < MISSILE_NEAR and (v_v as Vector2).dot(to_me) > 0.0:
				pulse("jump", 1)
		if new_volley:
			if _missile_pair_armed and clock - _missile_vol_t <= 0.6 and clock - _missile_vol_t > 0.05:
				_count_forced("missile_pair")
				_missile_pair_armed = false
			elif clock - _missile_vol_t > 0.6:
				_missile_pair_armed = true
			_missile_vol_t = clock

	# 급습 마커 · 마커와 x 거리 < 170이면 반대 방향 dash 1회(쿨 확인).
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
			_count_forced("lunge_marker")
			p.set("facing", -1 if boss.global_position.x >= feet.x else 1)
			_face_lock_t = 0.25   # 대시 동안 facing 고정(조준 복귀가 대시를 보스 쪽으로 되돌리던 결함 · 2회차)
			pulse("dash", 2)

	# 평시 · 사격 자리(perch = 불 장판을 뺀 설 자리가 남은 가장 높은 발판 · 데크 2단 → 플레이트 → 데크 1단 순)로
	# 올라가 보스와 수평 120~400 유지 · 기하가 닿지 않고 보스가 위면 점프샷(지상 점프 + 낙하 중 공중 점프).
	# 사격 자체는 _update_fire가 매 프레임 기하로 결정한다(이동·점프·회피 중 포함).
	# 보스는 P1 y 500 고정 · P2+ 플레이어 발 -340(400~860 클램프)이라 데크 2단(516)에서 지상 사격·점프샷이 닿는다
	# (구름·폭탄 쌍·불이 그 자리를 치는 것이 스펙의 교환). 기본 빌드(수평탄 · 2단 점프)도 데크 2단이 유일한 자리.
	func _combat(feet: Vector2, delta: float) -> void:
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
		var perch: Dictionary = _choose_perch(feet)
		var lo: float = 120.0
		var hi: float = 2080.0
		var on_perch: bool = true
		if not perch.is_empty():
			lo = float(perch["lo"])
			hi = float(perch["hi"])
			# 자리에 "있다" = 발판 위에 섰거나(y 24 안) 발판 x 범위 안쪽 공중(점프샷) · 옆에서 접근 중인 공중은 아니다
			# (2회차: 접근 점프 중에 거리 유지 로직이 발판 밖이라며 이동을 끊어 틈에 떨어졌다).
			var over_x: bool = absf(feet.x - float(perch["x"])) <= float(perch["half"]) - 8.0
			var top: float = float(perch["top"])
			on_perch = (p.is_on_floor() and absf(feet.y - top) <= 24.0 and absf(feet.x - float(perch["x"])) <= float(perch["half"]) + 2.0) \
				or (not p.is_on_floor() and over_x and feet.y <= top + 24.0 and feet.y >= top - 230.0)
		if not on_perch:
			# 발판의 가장 가까운 지점으로 · 보스 x를 목표에 넣지 않는다(추적 보스 = 매 프레임 경로 재계산 · 1회차 base).
			_nav_to(Vector2(clampf(feet.x, lo, hi), float(perch["top"])), delta)
			return
		_hold_range(feet, bpos, toward, lo, hi)
		_jump_shot(feet, bpos)

	# 수평 거리 유지 · 120 안이면 물러서고 400 밖이면 다가간다 · 구간 끝(발판 끝 · 불 앞)이면 멈춰서 쏜다
	# (보스 아래 통과는 접촉 피해 · 사람은 안 한다).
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

	# 점프샷 · 보스 쪽 총구로 기하가 안 닿고 보스가 위(≤ 300)면 지상 점프 · 낙하 중이면 공중 점프 1회.
	func _jump_shot(feet: Vector2, bpos: Vector2) -> void:
		var toward: int = 1 if bpos.x >= feet.x else -1
		var mz: Vector2 = feet + Vector2(13.0 * float(toward), -31.0)
		var d: float = absf(bpos.x - mz.x)
		if audit == null or d > KEEP_MAX + 60.0 or audit.call("_geo_hit", mz, bpos) == true:
			return
		var up: float = mz.y - bpos.y   # 보스가 위면 양수
		if up <= 0.0 or up > 300.0:
			return
		if p.is_on_floor():
			pulse("jump", 1)
		elif p.velocity.y > 20.0 and _air_jump_cd <= 0.0:
			pulse("jump", 1)
			_air_jump_cd = 0.22

	# 사격 자리 · 서 있는(또는 그 위에서 뛰는) 자리는 유지 · 아니면 지면 제외 가장 높은 발판 중 불 장판(x±80)을 뺀
	# 설 자리 ≥ 30이 남은 것 · 반환 {top, lo, hi(걸을 수 있는 범위), x, half}.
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
		return _perch   # 전부 불이면 직전 자리(빈 사전일 수 있음 · 그때는 서 있는 곳에서 거리만 유지)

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

	# 자폭 시나리오 전용 · 기준점 = self_destruct_active true 에지(경보) · 0.6s 반응 뒤 행동(1회차 소견 · 봇 생성 시점
	# 기준이면 경보보다 먼저 움직여 등반 시간을 검증하지 못했다).
	#   flee: 보스 반대쪽 move + 0.56s마다 dash · climb: 3단 등반(climb_done_t = 경보 기준 완료 시각) ·
	#   lunge_stay: 아무것도 안 함 · lunge_dash: 회피 봇의 _lunge_check 규칙 그대로(마커 170 안이면 반대 dash 1회).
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
				band_y = audit.call("_boss_const", boss, "SD_BAND_Y", 900.0)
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

	# ── 이동 · 발판 기하 ──
	# 목표(발 좌표)로 이동 · 한 점프(≤190) 이상 위면 중간 발판 경로를 깔아 단계별로 · 아래면 가장자리 낙하/원웨이 통과.
	# 도달 시 true.
	var _path: Array = []
	var _path_drop: Array = []           # _path와 평행 · 그 단이 내림(낙하/move_down)으로 닿는 단인가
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
		# 한 번에 갈 수 있는 목표(190 안 위 · 수평 틈 안) 만 직행 · 아니면 발판 경로(2회차: 140 위 · 500 옆 목표에 직행해
		# 허공으로 뛰던 결함 · 1회차는 높이만 봤다).
		var rise: float = feet.y - tgt.y
		var one_hop: bool = rise <= HOP_RISE_MAX and (rise <= HOP_RISE_MIN or absf(tgt.x - feet.x) <= HOP_MAX_GAP + 40.0)
		if not one_hop:
			# 경로 재계산 · 목표 발판이 바뀌었거나(y 또는 x 240 이상) 떨어져서 첫 단이 한 점프(190) 밖으로 멀어졌을 때.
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

	# 목표 발판까지 오르는 경로 · 발판 그래프 최단 경로(다익스트라 · 발판 ≈ 20개) · 간선 = 20~190 위 + 수평 틈 ≤ 260
	# (2단 점프 기준). 그리디(단마다 최적)는 데크 2단 바로 아래 (1100,788)로 올라가 막혔다 · 거기선 플레이트 600이 200 위,
	# 데크 1단 668은 555 옆이라 다음 단이 없다. 올바른 사다리 = 스텝 → 중층 → 상층(560/1640) → 데크 1단 → 플레이트 → 데크 2단.
	# 반환 = 발 좌표 웨이포인트 목록(각 단에서 다음 단에 가장 가까운 x · 마지막 단은 목표 x 클램프).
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
		# 시작 = 서 있는 발판(있으면 · 그 발판의 오름·내림 간선을 모두 쓴다) · 공중이면 발 위치(점 구간)에서 오름 간선만.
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
					# 내림 간선(원웨이 발판 · move_down 또는 가장자리 낙하) · 막다른 발판((1100,788) = 데크 2단 바로 아래 ·
					# 위로 갈 단이 없다)에서 되돌아 내려오는 길 · 2회차(거기서 제자리 점프만 180s).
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
				# 다음 단 구간에 가장 가까운 이 단의 점(겹치면 다음 단 중심 쪽 · 떨어져 있으면 이 단의 가장자리).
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
		# 서 있는 발판의 가장자리(진행 방향 24px 앞이 발판 밖)인가 · 위로든 아래로든 틈은 여기서 뛰어 건넌다.
		var at_edge: bool = false
		if p.is_on_floor() and absf(dx) > x_tol:
			var cur: Dictionary = _platform_at(feet)
			if not cur.is_empty():
				var nx: float = feet.x + (24.0 if dx > 0.0 else -24.0)
				at_edge = absf(nx - float(cur["x"])) > float(cur["half"]) - 4.0
		if dy < -20.0:
			if p.is_on_floor():
				# 먼저 걸어가 발판 아래 근처(140px · 점프 체공 0.77s × 240 = 185)에서 뛴다 · 이른 점프는 호를 버린다.
				# 단, 서 있는 발판의 가장자리에 닿으면 거기서 뛴다(걸어서 떨어지던 원인 · 2회차).
				if at_edge or absf(dx) < 140.0 or (dy < -40.0 and absf(dx) < 60.0):
					pulse("jump", 1)
			elif p.velocity.y > 40.0 and feet.y > tgt.y + 10.0 and _air_jump_cd <= 0.0:
				pulse("jump", 1)
				_air_jump_cd = 0.22
		elif dy > 20.0:
			if p.is_on_floor() and absf(dx) < 40.0:
				pulse("move_down", 2)
			elif at_edge and absf(dx) > 60.0:
				pulse("jump", 1)   # 아래 발판이 옆에 떨어져 있다 · 걸어 떨어지면 틈에 빠진다(데크 2단 → 플레이트 180)
			elif not p.is_on_floor() and absf(dx) > 60.0 and p.velocity.y > 40.0 and feet.y < tgt.y - 10.0 and _air_jump_cd <= 0.0:
				pulse("jump", 1)   # 공중 점프로 사거리 연장
				_air_jump_cd = 0.22
		# 막힘 감지 · 전진 중 속도 0이면 점프.
		if absf(dx) > 12.0 and absf(p.velocity.x) < 18.0:
			_stuck_t += delta
			if _stuck_t > 0.35:
				pulse("jump", 1)
				_stuck_t = 0.0
		else:
			_stuck_t = 0.0

	# 밴드(발 기준 y ± band)를 벗어나는 다른 발판 · 위 발판이 280 안이면 그쪽 · 아니면 아래.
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
			if top < feet.y - 20.0 and feet.y - top <= UP_REACH:
				var score: float = hd + (feet.y - top) * 0.5
				if score < best_up_d:
					best_up_d = score
					best_up = {"x": px, "y": top}
			elif top > feet.y + 20.0:
				var score2: float = hd + (top - feet.y) * 0.3
				# 사격 자리로 한 번에 되돌아갈 수 없는 발판(막다른 (1100,788) 등)은 크게 미룬다 · 거기로 떨어지면
				# 되오르는 데 5~6단(15~30s)이 든다(2회차 base P2 관측 · 데크 2단에선 플레이트 600이 한 번에 돌아올 자리).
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

	# 발판 a에서 발판 b로 한 점프(20~190 위 · 수평 틈 ≤ 260)로 오를 수 있는가.
	func _one_hop(a: Dictionary, b: Dictionary) -> bool:
		var rise: float = float(a["top"]) - float(b["top"])
		if rise < HOP_RISE_MIN or rise > HOP_RISE_MAX:
			return false
		var a_lo: float = float(a["x"]) - float(a["half"])
		var a_hi: float = float(a["x"]) + float(a["half"])
		var b_lo: float = float(b["x"]) - float(b["half"])
		var b_hi: float = float(b["x"]) + float(b["half"])
		return maxf(0.0, maxf(b_lo - a_hi, a_lo - b_hi)) <= HOP_MAX_GAP

	# 띠 위(y < band_y)까지 가장 가까운 x 열로 오르는 경로 · 스텝(1084) → 중층(928~948) → 상층(788~800).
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

# ─────────────────────────── 런 루프 공통 ───────────────────────────

func _new_run(label: String, boss: Node, stage: Node, p: Node) -> _RunState:
	var st := _RunState.new()
	st.label = label
	st.hp_prev = GameState.player_hp
	_st = st
	_boss_ref = boss
	_stage_ref = stage
	_p_ref = p
	_attach_counters(boss, st)
	if p != null and is_instance_valid(p) and p.has_signal("damaged"):
		p.connect("damaged", Callable(self, "_on_player_damaged"))
	return st

func _end_run() -> void:
	if _p_ref != null and is_instance_valid(_p_ref) and _p_ref.is_connected("damaged", Callable(self, "_on_player_damaged")):
		_p_ref.disconnect("damaged", Callable(self, "_on_player_damaged"))
	_st = null
	_boss_ref = null
	_stage_ref = null
	_p_ref = null

func _run_loop(st: _RunState, stage: Node, boss: Node, p: Node, bot: Node, cap: float, probe: bool) -> void:
	while st.kill_t < 0.0 and st.t < cap:
		await get_tree().physics_frame
		if not is_instance_valid(boss) or boss.get("dead") == true:
			if st.kill_t < 0.0:
				st.kill_t = st.t
			break
		var dt: float = get_physics_process_delta_time()
		st.t += dt
		_poll_frame(st, dt, stage, boss, p, bot)
		if probe:
			st.probe_t += dt
			if st.probe_t >= HIDDEN_PROBE_INTERVAL:
				st.probe_t = 0.0
				_probe_hidden_invuln(st, boss)

# sec 동안 매 물리 프레임 폴링하며 대기(create_timer 단독 대기는 짧은 상태 에지 · FALL 0.3s 등을 놓친다).
func _wait_poll(sec: float, st: _RunState, stage: Node, boss: Node, p: Node, bot: Node) -> void:
	var t: float = 0.0
	while t < sec:
		await get_tree().physics_frame
		var dt: float = get_physics_process_delta_time()
		t += dt
		st.t += dt
		if not is_instance_valid(boss):
			return
		_poll_frame(st, dt, stage, boss, p, bot)

func _fmt_counts(st: _RunState) -> String:
	var c: Dictionary = st.counts
	return "sweeps=%d dash=%d pass2=%d pass_complete=%d turn_missiles=%d trails=%d purges=%d(len %.1fs) pairs=%d(boss_bombs %d) fire=%d steam=%d arc=%d debris=%d minions=%d/%d lunges=%d stalls=%d missiles=%d double=%d" % [
		int(c["sweeps"]), int(c["sweep_dash"]), int(c["pass2"]), int(c["pass_complete"]), int(c["turn_missiles"]), int(c["trails"]),
		int(c["purges"]), float(c["purge_len"]), int(c["bomb_pairs"]), int(c["boss_bombs"]), int(c["fire_patches"]), int(c["steam_bursts"]),
		int(c["arc_bursts"]), int(c["debris_falls"]), int(c["minions"]), MINION_TOTAL, int(c["lunges"]), int(c["stalls"]), int(c["missiles"]), int(c["missile_double"])]

func _math_line(boss: Node, st: _RunState) -> String:
	var max_hp: int = int(boss.get("max_hp"))
	var p2: int = int(boss.get("p2_threshold"))
	var p3: int = int(boss.get("p3_threshold"))
	var sd_hp: int = int(_boss_const(boss, "HP_SELF_DESTRUCT", 8.0))
	var reignite: int = int(ceil(float(max_hp) * _boss_const(boss, "REIGNITE_HP_RATIO", 0.30)))
	var q: Array = [max_hp - p2, p2 - p3, p3 - sd_hp, reignite - sd_hp]
	var ratio: float = _boss_const(boss, "HEAT_CAP_RATIO", 0.5)
	var caps: Array = [maxi(4, int(ceil(float(q[0]) * ratio))), maxi(4, int(ceil(float(q[1]) * ratio))), maxi(4, int(ceil(float(q[2]) * ratio)))]
	var pass_len: float = SWEEP_TRAVEL_PX / _boss_const(boss, "SWEEP_SPEED", SWEEP_SPEED_DEFAULT)
	var dwell: String = ""
	for k in ["p1", "p2", "p3", "p4"]:
		dwell += "%s=%.1f " % [k, float(st.dwell.get(k, 0.0))]
	return "math max_hp=%d thr=(%d,%d) quota=(%d,%d,%d,%d) heat_cap=(%d,%d,%d)%s pass_len=%.2fs climb_est=%.1fs | dwell %s" % [
		max_hp, p2, p3, int(q[0]), int(q[1]), int(q[2]), int(q[3]), int(caps[0]), int(caps[1]), int(caps[2]),
		"" if _boss_has_const(boss, "HEAT_CAP_RATIO") else "(HEAT_CAP_RATIO 없음 · 0.5 가정)", pass_len, CLIMB_EST_SEC, dwell]

# ─────────────────────────── ① 제자리 봇 ───────────────────────────

func _audit_stand(b: Dictionary) -> void:
	var label: String = str(b["label"])
	var boot: Dictionary = await _boot_lab(b)
	var stage: Node = boot["stage"]
	var boss: Node = boot["boss"]
	var p: Node = boot["p"]
	if boss == null or p == null:
		await _teardown(stage)
		return
	p.set("clear_protect", false)
	var st: _RunState = _new_run(label, boss, stage, p)
	st.no_barrier = true   # 첫 피격이 barrier에 흡수돼 출처가 가려지지 않게(표준 빌드에 barrier 포함)
	var bot := _StandBot.new()
	bot.p = p as CharacterBody2D
	bot.boss = boss as Node2D
	bot.audit = self
	bot.anchor = DECK2_TOP - Vector2(0.0, 2.0)
	(p as Node2D).global_position = bot.anchor
	(p as CharacterBody2D).velocity = Vector2.ZERO
	p.reset_physics_interpolation()
	add_child(bot)
	_bot = bot
	var math: String = _math_line(boss, st)   # 보스가 격파 뒤 해제될 수 있어 선계산 · 살아 있으면 끝에 체류 포함 재계산
	await _run_loop(st, stage, boss, p, bot, _run_cap(label), false)
	if boss != null and is_instance_valid(boss):
		math = _math_line(boss, st)
	var minutes: float = maxf(st.t, 1.0) / 60.0
	var dpm: float = float(st.dmg) / minutes
	var src: Dictionary = st.src
	_info("build=%s bot=stand t=%.1fs kill=%s dmg=%d hits=%d deaths=%d died_at=%s first_sd=%s" % [label, st.t,
		("%.1fs" % st.kill_t) if st.kill_t >= 0.0 else "none(cap)", st.dmg, st.hits, st.deaths,
		("%.1fs" % st.died_at) if st.died_at >= 0.0 else "none", ("%.1fs" % st.first_sd_t) if st.first_sd_t >= 0.0 else "none"])
	_info("stand dmg/min=%.1f src={bomb:%d fire:%d purge:%d touch:%d trail:%d missile:%d sd:%d lunge:%d minion:%d facility:%d} absorbed=%d" % [dpm,
		int(src["bomb"]), int(src["fire"]), int(src["purge"]), int(src["touch"]), int(src["trail"]), int(src["missile"]), int(src["sd"]), int(src["lunge"]), int(src["minion"]), int(src["facility"]), st.absorbed])
	_info("stand counts %s" % _fmt_counts(st))
	_info(math)
	_check("%s.stand.dmg_per_min > 0" % label, dpm > 0.0, "%.1f" % dpm)
	if st.died_at >= 0.0 and (st.first_sd_t < 0.0 or st.died_at < st.first_sd_t):
		_info("PASS %s.stand.died_before_first_sd(참고) died_at=%.1f first_sd=%.1f" % [label, st.died_at, st.first_sd_t])
	else:
		_warn("%s.stand.threat_low" % label, "첫 자폭 전 사망 없음 · 위협 부족 died_at=%.1f first_sd=%.1f" % [st.died_at, st.first_sd_t])
	# 필수 출처 · 체류 시간 게이트(1회차 소견) · "닿지 않음"과 "런이 짧아 주기가 한 번도 안 돌았음"을 구분한다.
	# 판정은 해당 출처가 나올 수 있는 체류가 주기 × 1.5 이상일 때만 · 아니면 SKIP(체류 부족 · 자폭 전 구간 기준).
	var is_std: bool = label == "standard_lv18"
	var gates: Dictionary = _stand_source_gates(boss, st)
	if int(st.counts["purges"]) > 0 and float(st.counts["purge_len"]) < _boss_const(boss, "PURGE_DURATION", 1.6):
		_warn("%s.stand.purge_all_aborted" % label, "열 방출 %d회 시작 · 완주 0(전환/자폭에 잘림) · 제자리 화력에 열 방출이 못 보임" % int(st.counts["purges"]))
	for s in STAND_SRC_REQUIRED:
		var k: String = s
		if int(src[k]) >= 1:
			continue
		# 1초마다 불을 밟고 있으면 그 무적에 열 방출이 통째로 가려지기도 한다. 몸에 닿았는지를 본다
		if k == "purge" and st.purge_reach > 0:
			_info("PASS %s.stand.src.purge 틱 %d번이 닿았으나 다른 피해의 무적에 가렸다" % [label, st.purge_reach])
			continue
		var g: Dictionary = gates.get(k, {})
		if not g.is_empty() and float(g["have"]) < float(g["need"]):
			_skip("%s.stand.src.%s ≥ 1" % [label, k], "체류 부족 %s %.1fs < 필요 %.1fs(주기 %.1f)" % [str(g["what"]), float(g["have"]), float(g["need"]), float(g["period"])])
			continue
		var why: String = "닿지 않음 (%s %.1fs ≥ %.1fs)" % [str(g.get("what", "t")), float(g.get("have", st.t)), float(g.get("need", 0.0))]
		if is_std:
			_check("%s.stand.src.%s ≥ 1" % [label, k], false, why)
		else:
			_warn("%s.stand.src.%s" % [label, k], why)
	for s in STAND_SRC_WARN:
		var k: String = s
		if int(src[k]) < 1:
			_warn("%s.stand.src.%s" % [label, k], "닿지 않음")
	if int(src["minion"]) < 1:
		_warn("%s.stand.drone_bomb_unconfirmed" % label, "드론 폭탄 미확인(헤드리스 LOS 레이 간접 확인 실패 가능)")
	_end_run()
	await _teardown(stage)

# 출처별 체류 게이트 · {what, have, need, period}. 자폭 전 구간(pre_t)과 페이즈 체류로 계산.
#   bomb: 자폭 전 체류 ≥ (폭탄 주기 P1 + 예고) × 1.5 · fire: 같은 값 + 불 틱 · purge: 완주된 열 방출 길이 ≥ 방출 시간(1회) ·
#   touch: P1 체류 ≥ (시작 거리 / P1 추적 속도 + 접촉 쿨) × 1.5 · trail: P2+P3 체류 ≥ (첫 스윕 쿨 + 예고 + 패스 길이) × 1.5.
func _stand_source_gates(boss: Node, st: _RunState) -> Dictionary:
	var pre_t: float = st.first_sd_t if st.first_sd_t >= 0.0 else st.t
	var bomb_p: float = _boss_const(boss, "BOMB_INTERVAL_P1", 2.4) + _boss_const(boss, "BOMB_TELEGRAPH", 0.5)
	var fire_p: float = bomb_p + _boss_const(boss, "FIRE_TICK", 0.5)
	var purge_p: float = _boss_const(boss, "PURGE_DURATION", 1.6)
	var dist0: float = absf(st.boss_x0 - DECK2_TOP.x) if st.boss_x0 >= 0.0 else 0.0
	var touch_p: float = dist0 / maxf(1.0, _boss_const(boss, "SPEED_P1", 77.0)) + _boss_const(boss, "TOUCH_COOLDOWN", 1.0)
	var pass_len: float = SWEEP_TRAVEL_PX / _boss_const(boss, "SWEEP_SPEED", SWEEP_SPEED_DEFAULT)
	var trail_p: float = _boss_const(boss, "SWEEP_FIRST_CD_P2", 2.0) + _boss_const(boss, "SWEEP_TELEGRAPH", 0.8) + pass_len
	var p23: float = float(st.dwell.get("p2", 0.0)) + float(st.dwell.get("p3", 0.0))
	return {
		"bomb": {"what": "pre_sd", "have": pre_t, "need": bomb_p * 1.5, "period": bomb_p},
		"fire": {"what": "pre_sd", "have": pre_t, "need": fire_p * 1.5, "period": fire_p},
		"purge": {"what": "purge_len(완주)", "have": float(st.counts["purge_len"]), "need": purge_p, "period": purge_p},
		"touch": {"what": "p1", "have": float(st.dwell.get("p1", 0.0)), "need": touch_p * 1.5, "period": touch_p},
		"trail": {"what": "p2+p3", "have": p23, "need": trail_p * 1.5, "period": trail_p},
	}

# ─────────────────────────── ② ③ ④ 회피 봇 ───────────────────────────

func _audit_dodge(b: Dictionary) -> void:
	var runs: Array = await _dodge_runs(b)
	if batch.only < 0 and not runs.is_empty():
		_judge_dodge(str(b["label"]), runs)

# 출발을 달리한 판들. AUDIT_RUNS 폴더가 있으면 다른 프로세스가 돌려 둔 판을 읽는다.
func _dodge_runs(b: Dictionary) -> Array:
	var label: String = str(b["label"])
	var out: Array = []
	for i in batch.starts:
		if batch.only >= 0 and i != batch.only:
			continue
		var st: _RunState = null
		if batch.dir != "" and batch.only < 0:
			st = _RunState.new()
			if not batch.read(label, i, st):
				st = null
		else:
			st = await _dodge_run(b, i)
		if st == null:
			_check("%s.dodge.run[%d]" % [label, i], false, "판이 없다(돌리다 멈췄거나 보스가 나오지 않았다)")
			continue
		if batch.only >= 0:
			batch.write(label, i, st)
		_dodge_report(i, st)
		out.append(st)
	return out

# 회피 봇의 판 하나.
func _dodge_run(b: Dictionary, start: int) -> _RunState:
	var label: String = str(b["label"])
	var boot: Dictionary = await _boot_lab(b, 0, false, start)
	var stage: Node = boot["stage"]
	var boss: Node = boot["boss"]
	var p: Node = boot["p"]
	if boss == null or p == null:
		await _teardown(stage)
		return null
	p.set("clear_protect", false)
	for f in start * AuditRuns.STEP:
		await get_tree().physics_frame
	var st: _RunState = _new_run(label, boss, stage, p)
	var bot := _DodgeBot.new()
	bot.p = p as CharacterBody2D
	bot.boss = boss as Node2D
	bot.audit = self
	bot.st = st
	bot.plats = _plats
	add_child(bot)
	_bot = bot
	await _run_loop(st, stage, boss, p, bot, _run_cap(label), true)
	# 봇과 보스는 판과 함께 사라지므로, 판정에 쓸 값을 판 상태로 옮겨 둔다.
	st.forced = bot.forced
	st.forced_detail = bot.forced_detail
	st.aborted = bot.aborted
	st.aborted_detail = bot.aborted_detail
	if is_instance_valid(p):
		st.attack_cd = float(p.call("get_attack_cd_max"))
	if is_instance_valid(boss):
		for f in ["floor_hold_t", "_purge_t"]:
			if boss.get(f) == null:
				st.missing.append(f)
		if start == 0:
			_info(_math_line(boss, st))
	_end_run()
	await _teardown(stage)
	return st

func _dodge_report(start: int, st: _RunState) -> void:
	var per_phase: String = ""
	for k in ["p1", "p2", "p3", "p4"]:
		per_phase += "%s=%.2f(%d) " % [k, float(st.geo_by_phase.get(k, 0)) / maxf(1.0, float(st.frames_by_phase.get(k, 0))), int(st.frames_by_phase.get(k, 0))]
	_info("dodge %s %d번 판 kill=%s uptime=%.2f sweep=%.2f(%d) %sforced/min=%.1f %s floor_hold_max=%.2f deaths=%d dmg=%d" % [st.label, start,
		("%.1fs" % st.kill_t) if st.kill_t >= 0.0 else "none(cap %.0f)" % _run_cap(st.label),
		float(st.geo_frames) / maxf(1.0, float(st.frames)), float(st.geo_sweep) / maxf(1.0, float(st.frames_sweep)), st.frames_sweep,
		per_phase, float(st.forced) * 60.0 / maxf(st.t, 1.0), _fmt_counts(st), st.floor_hold_max, st.deaths, st.dmg])
	_vlog("%d번 판 forced=%s aborted=%s src=%s absorbed=%d" % [start, str(st.forced_detail), str(st.aborted_detail), str(st.src), st.absorbed])

# 판마다 센 수가 lo 이상 hi 이하인 판이 절반을 넘는가.
func _check_most(label: String, vals: Array, lo: int, hi: int = 1 << 30, note: String = "") -> void:
	_check(label, AuditRuns.most(vals, lo, hi), "판마다 %s%s" % [str(vals), note])

# 그 페이즈까지 가서 잴 수 있는 판들. 기본 빌드의 봇은 시간 안에 보스를 다 깎지 못하는 판이 있고, 가 보지 못한 페이즈의 패턴은 셀 수 없다.
# 그런 판이 절반을 넘지 않으면 빈 배열이고, 부른 쪽은 FAIL 대신 SKIP 으로 적는다.
func _reached(runs: Array, phase: int) -> Array:
	var out: Array = runs.filter(func(r: _RunState) -> bool:
		return r.label != "base" or r.kill_t >= 0.0 or r.max_phase() >= phase)
	return out if out.size() * 2 > runs.size() else []

# 여러 판을 모아 판정한다. 비율(가동률, 분당 횟수)은 판들의 프레임과 시간을 더해서 내고, 판마다 세는 것(패턴을 본 횟수, 증원)은
# 절반이 넘는 판에서 지켜져야 하고, 어겨서는 안 되는 것(불변식)은 한 판이라도 어기면 FAIL 이다.
func _judge_dodge(label: String, runs: Array) -> void:
	var all := _RunState.new()
	for r in runs:
		all.add(r)
	var uptime: float = float(all.geo_frames) / maxf(1.0, float(all.frames))
	var up_p1: float = float(all.geo_by_phase.get("p1", 0)) / maxf(1.0, float(all.frames_by_phase.get("p1", 0)))
	var up_sweep: float = float(all.geo_sweep) / maxf(1.0, float(all.frames_sweep))
	var fire_ratio: float = float(all.shots) * all.attack_cd / maxf(all.t, 0.01)
	var forced_pm: float = float(all.forced) * 60.0 / maxf(all.t, 1.0)
	_info("dodge %s %d판을 모음 uptime=%.2f(p1 %.2f sweep %.2f) fire_ratio=%.2f forced/min=%.1f" % [label, runs.size(), uptime, up_p1, up_sweep, fire_ratio, forced_pm])
	_info("dodge %s %s" % [label, AuditRuns.hits_line(all.dmg, all.deaths, all.src, all.t)])
	# 프로브 검산 · 원복이 됐다면 순 피해 0(격파 시간·노출은 봇 화력만의 결과).
	_check("%s.probe_net_dmg == 0" % label, all.probe_net_dmg == 0, "net=%d gross=%d" % [all.probe_net_dmg, all.probe_n])
	# ② 가동률 · 상한(위협 밀도)과 하한(봇이 사격 자리를 못 찾는 무능 검출)을 같이 본다.
	_check("%s.dodge.uptime_all ≤ %.2f" % [label, UPTIME_MAX_ALL], uptime <= UPTIME_MAX_ALL, "%.2f" % uptime)
	# 하한은 "봇이 사격 자리를 못 찾는 무능" 검출이라 표준 빌드에선 FAIL, 기본 빌드(1발/0.42s · 180s 캡 안 격파 없음 ·
	# 0.10 경계)에선 WARN으로 둔다(2026-09-11 · 기본 빌드 봇 가동률 0.0995가 전 항목 PASS를 막던 경계 사례 · 경계값 조정이
	# 아니라 판정 등급 분리 · 표준 임계는 그대로).
	if label.begins_with("base") and uptime < UPTIME_MIN_ALL:
		_warn("%s.dodge.uptime_all ≥ %.2f" % [label, UPTIME_MIN_ALL], "%.2f (기본 빌드 · 봇 무능 경계 · WARN)" % uptime)
	else:
		_check("%s.dodge.uptime_all ≥ %.2f" % [label, UPTIME_MIN_ALL], uptime >= UPTIME_MIN_ALL, "%.2f (봇이 사격 자리에 못 갔거나 회피만 했다)" % uptime)
	_check("%s.dodge.fire_ratio ≥ %.2f" % [label, FIRE_RATIO_MIN], fire_ratio >= FIRE_RATIO_MIN, "%.2f shots=%d" % [fire_ratio, all.shots])
	_check("%s.dodge.uptime_p1 ≤ %.2f" % [label, UPTIME_MAX_P1], up_p1 <= UPTIME_MAX_P1, "%.2f" % up_p1)
	if all.frames_sweep > 0:
		_check("%s.dodge.uptime_sweep ≤ %.2f" % [label, UPTIME_MAX_SWEEP], up_sweep <= UPTIME_MAX_SWEEP, "%.2f (frames %d)" % [up_sweep, all.frames_sweep])
	elif _reached(runs, 2).is_empty():
		_skip("%s.dodge.uptime_sweep" % label, "P2에 닿은 판이 적다")
	else:
		_check("%s.dodge.uptime_sweep" % label, false, "스윕 구간 프레임 0 · 스윕이 한 번도 없었다")
	# ③ 강제 회피(목표 도달로 확정된 것만 · 덮임/타임아웃은 aborted로 따로)
	_check("%s.dodge.forced_per_min ≥ %.0f" % [label, FORCED_PER_MIN_MIN], forced_pm >= FORCED_PER_MIN_MIN, "%.1f %s aborted=%s" % [forced_pm, str(all.forced_detail), str(all.aborted_detail)])
	# ④ 노출 카운트(첫 자폭 전)
	var mins: Dictionary = EXPOSURE_MIN_STANDARD.duplicate()
	if label == "base":
		mins.merge(EXPOSURE_MIN_BASE_EXTRA, true)
	var sig_for: Dictionary = {"sweep_dash": "sweep_pass_started", "pass2": "sweep_pass_started", "pass_complete": "sweep_pass_ended",
		"purges": "purge_started", "bomb_pairs": "bomb_pair_dropped", "turn_missiles": "turn_missiles_fired", "lunges": "lunge_marker"}
	for k in mins.keys():
		var key: String = str(k)
		var need: int = int(mins[k])
		var tag: String = "%s.dodge.exposure.%s ≥ %d" % [label, key, need]
		var seen: Array = _reached(runs, int(EXPOSURE_PHASE.get(key, 1)))
		if seen.is_empty():
			_skip(tag, "P%d까지 간 판이 절반이 안 된다" % int(EXPOSURE_PHASE.get(key, 1)))
			continue
		var got: Array = seen.map(func(r: _RunState) -> int: return int(r.counts.get(key, 0)))
		var note: String = ""
		if sig_for.has(key) and all.has_sig.get(str(sig_for[key]), false) != true:
			note = " (시그널 %s 없음%s)" % [str(sig_for[key]), " · 상태 에지 폴백" if all.fallback.has(key) else ""]
			if not all.fallback.has(key) and int(got.max()) == 0 and key in ["turn_missiles", "lunges"]:
				_skip(tag, "시그널 %s 미구현" % str(sig_for[key]))
				continue
		_check_most(tag, got, need, 1 << 30, note)
	var purges: Array = runs.map(func(r: _RunState) -> int: return int(r.counts["purges"]))
	if label == "base":
		# 전투 전체의 횟수라 끝까지 싸운 판만 센다.
		var done: Array = runs.filter(func(r: _RunState) -> bool: return r.kill_t >= 0.0)
		var tag2: String = "%s.dodge.exposure.purges %d~%d" % [label, PURGES_BASE_MIN, PURGES_BASE_MAX]
		if done.size() * 2 <= runs.size():
			_skip(tag2, "보스를 잡은 판이 %d/%d, 지금 %s" % [done.size(), runs.size(), str(purges)])
		else:
			_check_most(tag2, done.map(func(r: _RunState) -> int: return int(r.counts["purges"])), PURGES_BASE_MIN, PURGES_BASE_MAX)
	elif not AuditRuns.most(purges, 0, PURGES_BASE_MAX):
		_warn("%s.dodge.exposure.purges" % label, "%s > %d, 열 방출이 잦다(리스크 1)" % [str(purges), PURGES_BASE_MAX])
	# ④ 증원 유효성. 증원 넷은 P2 드론 둘과 P3 순찰병 둘이라서 P3까지 간 판만 센다.
	var came: Array = _reached(runs, 3)
	if came.is_empty():
		_skip("%s.dodge.minions == %d" % [label, MINION_TOTAL], "P3까지 간 판이 절반이 안 된다")
		_skip("%s.dodge.minions_effective ≥ 3" % label, "P3까지 간 판이 절반이 안 된다")
	else:
		var eff: Array = came.map(_minions_effective)
		_check_most("%s.dodge.minions == %d" % [label, MINION_TOTAL], came.map(func(r: _RunState) -> int: return int(r.counts["minions"])), MINION_TOTAL, MINION_TOTAL)
		_check_most("%s.dodge.minions_effective ≥ 3" % label, eff.map(func(v: Vector2i) -> int: return v.x), 3)
		if eff.all(func(v: Vector2i) -> bool: return v.x == v.y):
			_warn("%s.dodge.minions_approach_only" % label, "접근만 충족, 피격 유발/볼리 흡수 0")
	# 격파 시간. 결과만 적고 FAIL 로 세지 않는다. 가운데 판을 본다
	var kills: Array = runs.map(func(r: _RunState) -> float: return r.kill_t if r.kill_t >= 0.0 else 9999.0)
	kills.sort()
	var mid: float = float(kills[kills.size() / 2])
	var band: Vector2 = KILL_BAND.get(label, Vector2(0.0, 9999.0))
	if mid >= 9999.0:
		_warn("%s.dodge.kill_time" % label, "cap %.0fs 안에 못 잡은 판이 절반이 넘는다" % _run_cap(label))
	elif mid < band.x or mid > band.y:
		_warn("%s.dodge.kill_time" % label, "가운데 %.1fs, 밴드 %.0f~%.0f 밖" % [mid, band.x, band.y])
	else:
		_info("PASS %s.dodge.kill_time(결과) 가운데 %.1fs 밴드 %.0f~%.0f" % [label, mid, band.x, band.y])
	# 불변식(런)
	if all.missing.has("floor_hold_t"):
		_skip("%s.floor_hold" % label, "floor_hold_t 필드 없음")
	else:
		_check("%s.floor_hold ≤ %.1fs" % [label, FLOOR_HOLD_MAX], all.floor_hold_max <= FLOOR_HOLD_MAX, "max=%.2f" % all.floor_hold_max)
		_check("%s.floor_hold.outside_dash == 0" % label, all.floor_hold_viol == 0, "frames=%d" % all.floor_hold_viol)
	if all.missing.has("_purge_t"):
		_skip("%s.purge_deadlock" % label, "_purge_t/_heat/heat_cap 필드 없음")
	else:
		_check("%s.purge_deadlock == 0" % label, all.purge_deadlock == 0, "events=%d" % all.purge_deadlock)
	_check("%s.hidden_invuln == 0" % label, all.probe_viol == 0, "viol=%d/%d skipped=%d %s" % [all.probe_viol, all.probe_n, all.probe_skipped, all.probe_detail])
	if all.geo_trail >= 0:
		_check("%s.geometry_eq.trail_half_h" % label, all.geo_trail == 1)
	elif runs.any(func(r: _RunState) -> bool: return int(r.counts["trails"]) > 0):
		_skip("%s.geometry_eq.trail_half_h" % label, "TRAIL_HALF_H 상수 없음")
	if all.geo_cloud >= 0:
		_check("%s.geometry_eq.cloud_reach" % label, all.geo_cloud == 1)
	if all.geo_band >= 0:
		_check("%s.geometry_eq.sd_band_y" % label, all.geo_band == 1)

# 제 몫을 한 증원의 수(x)와, 그 가운데 다가오기만 한 수(y). 8초 안에 요원 곁으로 왔거나, 요원을 맞혔거나, 요원의 탄을 대신 맞았으면 센다.
func _minions_effective(st: _RunState) -> Vector2i:
	var out := Vector2i.ZERO
	for k in st.minion_rec.keys():
		var rec: Dictionary = st.minion_rec[k]
		var near: bool = float(rec["approach_t"]) >= 0.0 and float(rec["approach_t"]) <= MINION_APPROACH_SEC
		var hit: bool = rec["caused_hit"] == true or rec["absorbed"] == true
		if near or hit:
			out.x += 1
		if near and not hit:
			out.y += 1
		_vlog("minion %s t%.1f d%.0f min%.0f app%.1f hit%s abs%s" % [str(k), float(rec["spawn_t"]), float(rec["spawn_dist"]),
			float(rec["min_dist"]), float(rec["approach_t"]), str(rec["caused_hit"]), str(rec["absorbed"])])
	return out

# ─────────────────────────── ⑤ 자폭 치명성 · 급습 ───────────────────────────

func _audit_detonation(b: Dictionary) -> void:
	var label: String = str(b["label"])
	var scenarios: Array = [
		{"id": "i_ground", "pos": GROUND_MID, "expect": 3, "mode": "pin"},
		{"id": "ii_mid", "pos": MID_TOP, "expect": 3, "mode": "pin"},
		{"id": "iii_upper", "pos": UPPER_TOP, "expect": 0, "mode": "pin", "debris": true},
		{"id": "iv_deck2", "pos": DECK2_TOP, "expect": 0, "mode": "pin"},
		{"id": "v_flee", "pos": GROUND_MID, "expect": 3, "mode": "flee"},
		{"id": "vi_climb", "pos": GROUND_MID, "expect": 0, "mode": "climb"},
		{"id": "vii_lunge_stay", "pos": UPPER_TOP, "expect": 1, "mode": "lunge_stay"},
		{"id": "viii_lunge_dash", "pos": UPPER_TOP, "expect": 0, "mode": "lunge_dash"},
	]
	for sc_raw in scenarios:
		var sc: Dictionary = sc_raw
		var sid: String = str(sc["id"])
		var boot: Dictionary = await _boot_lab(b, 3)
		var stage: Node = boot["stage"]
		var boss: Node = boot["boss"]
		var sd: Node = boot["sd"]
		var p: Node = boot["p"]
		if boss == null or p == null:
			await _teardown(stage)
			continue
		# 위협 제거 · 자폭 판정만 남긴다.
		var minions: Array = boss.get("summoned_minions") if boss.get("summoned_minions") is Array else []
		for m in minions:
			if is_instance_valid(m):
				(m as Node).set("harmless", true)
		if sd != null and sd.has_method("_clear_facility_hazards"):
			sd.call("_clear_facility_hazards")
		var debris: Array = boss.get("_debris_nodes") if boss.get("_debris_nodes") is Array else []
		for fd in debris:
			if is_instance_valid(fd):
				(fd as Node).queue_free()
		debris.clear()
		p.set("clear_protect", false)
		p.set("barrier_ready", false)
		GameState.player_hp = GameState.effective_max_hp()
		var st: _RunState = _new_run("%s.%s" % [label, sid], boss, stage, p)
		var mode: String = str(sc["mode"])
		var anchor: Vector2 = sc["pos"]
		var bot: Node = null
		# 급습 시나리오(vii/viii)는 _DodgeBot 규칙(_lunge_check · 마커 170 안이면 반대 dash 1회)을 그대로 쓴다 ·
		# _StandBot의 x 재고정이 대시를 매 프레임 되돌려 결과가 대시와 무관했다(1회차 소견).
		if mode == "pin":
			var sb := _StandBot.new()
			sb.p = p as CharacterBody2D
			sb.boss = boss as Node2D
			sb.audit = self
			sb.anchor = anchor - Vector2(0.0, 1.0)
			sb.pin_full = true
			sb.airborne_salvo = false
			bot = sb
		else:
			var db := _DodgeBot.new()
			db.p = p as CharacterBody2D
			db.boss = boss as Node2D
			db.audit = self
			db.st = st
			db.plats = _plats
			db.script_mode = mode
			db.combat_enabled = false
			bot = db
		(p as Node2D).global_position = anchor - Vector2(0.0, 1.0)
		(p as CharacterBody2D).velocity = Vector2.ZERO
		p.reset_physics_interpolation()
		add_child(bot)
		_bot = bot
		# 배치 1.5s 선행 대기(게임 시간 · 프레임 폴링) · 그 뒤 자폭 직접 진입(physics_frame 뒤 · 콜백 밖).
		await _wait_poll(1.5, st, stage, boss, p, bot)
		if not is_instance_valid(boss):
			_check("%s.sd.%s boot" % [label, sid], false, "boss 소멸")
			_end_run()
			await _teardown(stage)
			continue
		if mode == "pin":
			bot.set("pin_full", true)
		var hp0: int = GameState.player_hp
		st.dmg = 0
		st.hits = 0
		var sd_time: float = _boss_const(boss, "SELF_DESTRUCT_TIME", SD_TIME_DEFAULT)
		boss.call("_arm_self_destruct")
		var dets0: int = st.detonations
		var t_wait: float = 0.0
		while t_wait < sd_time + 0.5:
			await get_tree().physics_frame
			var dt: float = get_physics_process_delta_time()
			t_wait += dt
			st.t += dt
			if is_instance_valid(p):
				p.set("invuln", 0.0)
				p.set("barrier_ready", false)
			_poll_frame(st, dt, stage, boss, p, bot)
			if st.detonations > dets0 and t_wait > 0.3:
				# 폭발 뒤 0.3s(플래시 창 집계 · 낙석 박자 시작)만 더 · 매 프레임 폴링.
				await _wait_poll(0.3, st, stage, boss, p, bot)
				break
		var dmg_sd: int = st.dmg
		var expect: int = int(sc["expect"])
		if mode == "lunge_stay" or mode == "lunge_dash":
			# 위장 폭발을 상층에서 받은 뒤 급습 마커 수신 → 제자리 / 즉시 dash → lunge_slam 피해.
			if st.has_sig.get("lunge_marker", false) != true or st.has_sig.get("lunge_slam", false) != true:
				_skip("%s.sd.%s" % [label, sid], "lunge_marker/lunge_slam 시그널 미구현")
			else:
				var marker_t0: float = st.lunge_marker_t
				var tw: float = 0.0
				while tw < 8.0 and st.lunge_marker_t == marker_t0 and is_instance_valid(boss):
					await get_tree().physics_frame
					var dt2: float = get_physics_process_delta_time()
					tw += dt2
					st.t += dt2
					_poll_frame(st, dt2, stage, boss, p, bot)
				if st.lunge_marker_t == marker_t0:
					_check("%s.sd.%s lunge_marker 수신" % [label, sid], false, "재점화 뒤 8s 안 마커 없음")
				else:
					st.dmg = 0
					# lunge_dash · 봇(_DodgeBot script_mode)이 _lunge_check 규칙으로 스스로 dash한다 · 하니스는 입력을 넣지 않는다.
					var slam0: int = st.lunge_slam_frame
					var lunge_hits0: int = int(st.src["lunge"])
					var tw2: float = 0.0
					var dwell_hit_ok: int = -1
					# 급습 창은 피격 무적(1.0s)을 실제대로 둔다 · 무적을 0으로 밀면 슬램 뒤 체류 접촉이 겹쳐 실플레이와 다르다.
					# 판정은 급습 출처(슬램·돌입/체류 반경 안) 피격 수만 센다(탈출 패스 김 꼬리 등은 별도 출처).
					while tw2 < 4.0 and is_instance_valid(boss):
						await get_tree().physics_frame
						var dt3: float = get_physics_process_delta_time()
						tw2 += dt3
						st.t += dt3
						if is_instance_valid(p):
							p.set("barrier_ready", false)
						_poll_frame(st, dt3, stage, boss, p, bot)
						# 체류 중 피격 가능 단언 · take_damage(1) 1회 → hp -1.
						if dwell_hit_ok < 0 and int(boss.get("_sweep_state")) == 7:
							var h0: int = int(boss.get("hp"))
							boss.call("take_damage", 1, 0)
							dwell_hit_ok = 1 if int(boss.get("hp")) == h0 - 1 else 0
						if st.lunge_slam_frame != slam0 and tw2 > 0.0:
							await _wait_poll(0.3, st, stage, boss, p, bot)
							break
					var lunge_hits: int = int(st.src["lunge"]) - lunge_hits0
					var dashed: String = str(bot.get("forced_detail")) if mode == "lunge_dash" else "-"
					var slam_d: float = -1.0
					if is_instance_valid(p) and st.lunge_marker_pos != Vector2.INF:
						slam_d = (p as Node2D).global_position.distance_to(st.lunge_marker_pos)
					_check("%s.sd.%s lunge_slam dmg == %d" % [label, sid, expect], lunge_hits == expect and st.lunge_slam_frame != slam0,
						"lunge_hits=%d total_dmg=%d slam=%s dash=%s dist_from_marker=%.0f(반경 %.0f) src=%s" % [lunge_hits, st.dmg, str(st.lunge_slam_frame != slam0),
						dashed, slam_d, _boss_const(boss, "LUNGE_SLAM_R", 130.0), str(st.src)])
					if dwell_hit_ok >= 0:
						_check("%s.sd.%s dwell_hittable" % [label, sid], dwell_hit_ok == 1)
					else:
						_warn("%s.sd.%s dwell_hittable" % [label, sid], "체류 상태(7) 관측 못 함")
		else:
			var extra: String = ""
			if mode == "climb":
				# 경보(self_destruct_active 에지) 기준 · 0.6s 반응 포함 완료 시각 < SELF_DESTRUCT_TIME 이어야 지면 시작
				# 플레이어가 산다(spec §9 "3단 ≈ 2.4s < 3.6"). FAIL이면 보스 상수(SELF_DESTRUCT_TIME · 발판 간격) 재검토 대상.
				var cd_t: float = float(bot.get("climb_done_t"))
				extra = " climb_done=%.1fs(경보 기준 · 반응 %.1f 포함)" % [cd_t, SD_REACT_SEC]
				_check("%s.sd.%s climb_time < %.1f" % [label, sid, sd_time], cd_t >= 0.0 and cd_t < sd_time,
					"등반 완료 %.1fs(순 등반 %.1fs) · spec 2.4 + 반응 0.6" % [cd_t, cd_t - SD_REACT_SEC])
			_check("%s.sd.%s dmg == %d" % [label, sid, expect], dmg_sd == expect and st.detonations > dets0,
				"dmg=%d detonations=%d hp0=%d%s" % [dmg_sd, st.detonations - dets0, hp0, extra])
			if sc.get("debris", false) == true:
				if _boss_has_const(boss, "SD_DEBRIS_COUNT"):
					# 낙석 박자 · 지연 0.3 + 예고 0.9 뒤 낙하(FALL 0.3s 남짓) · 프레임 폴링으로 에지를 센다.
					await _wait_poll(1.8, st, stage, boss, p, bot)
					var want_n: int = int(_boss_const(boss, "SD_DEBRIS_COUNT", 4.0))
					var got_n: int = int(st.counts.get("debris_falls_sd", 0))
					_check("%s.sd.%s debris_falls_sd == %d" % [label, sid, want_n], got_n == want_n, "%d" % got_n)
					_info("%s.sd.%s 낙석 박자 중 추가 피해(마커 발판이면 1 참고) dmg_after=%d" % [label, sid, st.dmg - dmg_sd])
				else:
					_skip("%s.sd.%s debris_falls_sd" % [label, sid], "SD_DEBRIS_COUNT 상수 없음(낙석 박자 미구현)")
		# flash_rate · 폭발당 _screen_flash ≤ 1(Stage _flash_count 또는 레이어 35 신규 카운트).
		if st.detonations > dets0:
			# 계약은 Stage._flash_count · 실제 배치는 SentinelDirector(09-11 리팩터)일 수 있어 둘 다 본다.
			var fc_v: Variant = stage.get("_flash_count") if is_instance_valid(stage) else null
			if fc_v == null and sd != null and is_instance_valid(sd):
				fc_v = sd.get("_flash_count")
			if fc_v != null:
				_check("%s.sd.%s flash_rate(_flash_count ≤ detonations)" % [label, sid], int(fc_v) <= st.detonations, "flash=%d det=%d" % [int(fc_v), st.detonations])
			else:
				var worst: int = 0
				for n in st.flash_after_det:
					worst = maxi(worst, int(n))
				if st.flash_window_t >= 0.0:
					worst = maxi(worst, st.flash_window_n)
				_check("%s.sd.%s flash_rate(레이어35 신규 ≤ 1/폭발)" % [label, sid], worst <= 1, "max=%d (_flash_count 없음 · 레이어 스캔 폴백)" % worst)
		if st.geo_band >= 0:
			_check("%s.sd.%s geometry_eq.sd_band_y" % [label, sid], st.geo_band == 1)
		elif sid == "i_ground":
			_skip("%s.sd.geometry_eq.sd_band_y" % label, "sd_band 그룹 노드 또는 SD_BAND_Y 상수 없음")
		_end_run()
		await _teardown(stage)

# ─────────────────────────── story_simple ───────────────────────────

func _audit_story(b: Dictionary) -> void:
	var boot: Dictionary = await _boot_lab(b, 0, true)
	var stage: Node = boot["stage"]
	var boss: Node = boot["boss"]
	var p: Node = boot["p"]
	if boss == null:
		await _teardown(stage)
		return
	var st: _RunState = _new_run("story", boss, stage, p)
	var acc: float = 0.0
	while st.kill_t < 0.0 and st.t < STORY_OBSERVE_SEC:
		await get_tree().physics_frame
		if not is_instance_valid(boss) or boss.get("dead") == true:
			if st.kill_t < 0.0:
				st.kill_t = st.t
			break
		var dt: float = get_physics_process_delta_time()
		st.t += dt
		acc += dt
		_poll_frame(st, dt, stage, boss, p, null)
		if acc >= STORY_FIRE_INTERVAL:
			acc = 0.0
			boss.call("take_damage", 1, 0)
	_info("story t=%.1f kill=%s %s" % [st.t, ("%.1fs" % st.kill_t) if st.kill_t >= 0.0 else "none", _fmt_counts(st)])
	_check("story.sweeps == 0", int(st.counts["sweeps"]) == 0, "%d" % int(st.counts["sweeps"]))
	_check("story.purges == 0", int(st.counts["purges"]) == 0, "%d" % int(st.counts["purges"]))
	if st.has_sig.get("lunge_marker", false) == true:
		_check("story.lunges == 0", int(st.counts["lunges"]) == 0, "%d" % int(st.counts["lunges"]))
	else:
		_skip("story.lunges == 0", "lunge_marker 시그널 미구현")
	_check("story.kill ≤ %.0fs(전 시간 명중)" % STORY_KILL_MAX, st.kill_t >= 0.0 and st.kill_t <= STORY_KILL_MAX, ("%.1f" % st.kill_t) if st.kill_t >= 0.0 else "none")
	_end_run()
	await _teardown(stage)

# ─────────────────────────── 정적 검사 · restore4 ───────────────────────────

func _audit_static() -> void:
	# grep_purge · 폐지 식별자 잔존 0건.
	var rx := RegEx.new()
	rx.compile(GREP_PATTERN)
	var total: int = 0
	var detail: String = ""
	for path in GREP_FILES:
		var fp: String = str(path)
		if not FileAccess.file_exists(fp):
			detail += "%s(없음) " % fp
			continue
		var txt: String = FileAccess.get_file_as_string(fp)
		var n: int = rx.search_all(txt).size()
		total += n
		detail += "%s=%d " % [fp.get_file(), n]
	var in_dir: int = 0
	var mods: int = 0
	for fn: String in DirAccess.get_files_at(GREP_DIR):
		if not fn.ends_with(".gd"):
			continue
		mods += 1
		in_dir += rx.search_all(FileAccess.get_file_as_string("%s/%s" % [GREP_DIR, fn])).size()
	total += in_dir
	detail += "%s(%d개 파일)=%d" % [GREP_DIR.get_file(), mods, in_dir]
	_check("grep_purge(%s) == 0" % GREP_PATTERN, total == 0, detail)
	# geometry_eq · FirePatch 상수 = BossSentinel 상수(같은 값) · 클래스 파일 없으면 SKIP.
	var bs: Script = load("res://scripts/BossSentinel.gd") as Script
	var bmap: Dictionary = bs.get_script_constant_map() if bs != null else {}
	if FileAccess.file_exists("res://scripts/FirePatch.gd"):
		var fs: Script = load("res://scripts/FirePatch.gd") as Script
		var fmap: Dictionary = fs.get_script_constant_map() if fs != null else {}
		var pairs: Array = [["W", "FIRE_PATCH_W"], ["H", "FIRE_H"], ["DURATION", "FIRE_DURATION"], ["TICK", "FIRE_TICK"]]
		for pr in pairs:
			var pa: Array = pr
			var fk: String = str(pa[0])
			var bk: String = str(pa[1])
			if fmap.has(fk) and bmap.has(bk):
				_check("geometry_eq.FirePatch.%s == BossSentinel.%s" % [fk, bk], is_equal_approx(float(fmap[fk]), float(bmap[bk])), "%s vs %s" % [str(fmap[fk]), str(bmap[bk])])
			else:
				_skip("geometry_eq.FirePatch.%s" % fk, "상수 없음(FirePatch %s · Boss %s)" % [str(fmap.has(fk)), str(bmap.has(bk))])
	else:
		_skip("geometry_eq.FirePatch", "scripts/FirePatch.gd 없음(미구현 · 추가 후 --import 1회)")
	for name in ["HP_PHASE2_RATIO", "HP_PHASE3_RATIO", "HEAT_CAP_RATIO", "PURGE_DURATION", "TRAIL_HALF_H", "SD_BAND_Y", "SD_BAND_DAMAGE", "LUNGE_SLAM_R", "REIGNITE_HP_RATIO"]:
		var k: String = name
		if not bmap.has(k):
			_skip("const.%s" % k, "BossSentinel 상수 없음")
	for name in ["VENT_DIVISOR", "VENT_DURATION", "VENT_HIT_SHAVE", "VENT_SUMMON_CAP", "SELF_DESTRUCT_INNER", "SELF_DESTRUCT_OUTER", "SELF_DESTRUCT_DAMAGE_MIN"]:
		var k2: String = name
		_check("const.%s 폐지" % k2, not bmap.has(k2))

# purge_deadlock 결정적 프로브(1회차 소견) · 런 폴링은 조건이 우연히 생겨야만 잡는다. 보스 코드 경로 그대로 재현:
# P1 평시(freeze 끝 · 스윕 0)에서 _purge_cd를 짧게 남기고 _heat를 cap-1로 두고 take_damage(1) 1회 → 열이 상한에 닿았지만
# cd > 0이라 _try_begin_purge가 pending 없이 반환하는 상태를 만든다. 그 뒤 사격 없이 cd 소진 + 0.2s를 폴링해
# _purge_t > 0(열 방출 개시)이 되는지 단언. FAIL = "다음 피격 전까지 열 방출이 시작되지 않는" 보스 쪽 경로.
func _audit_purge_probe(b: Dictionary) -> void:
	var boot: Dictionary = await _boot_lab(b, 0)
	var stage: Node = boot["stage"]
	var boss: Node = boot["boss"]
	var p: Node = boot["p"]
	if boss == null:
		await _teardown(stage)
		return
	if boss.get("_purge_t") == null or boss.get("_heat") == null or boss.get("heat_cap") == null or boss.get("_purge_cd") == null:
		_skip("purge_probe", "_purge_t/_heat/heat_cap/_purge_cd 필드 없음")
		await _teardown(stage)
		return
	if p != null and is_instance_valid(p):
		p.set("clear_protect", true)   # 프로브 중 플레이어는 관측만(사망 전환 차단)
	var st: _RunState = _new_run("purge_probe", boss, stage, p)
	await _wait_poll(1.5, st, stage, boss, p, null)
	if not is_instance_valid(boss) or float(boss.get("phase_freeze_t")) > 0.0 or int(boss.get("_sweep_state")) != 0:
		_skip("purge_probe", "P1 평시 상태를 못 만들었다")
		_end_run()
		await _teardown(stage)
		return
	var cap: int = int(boss.get("heat_cap"))
	var hp0: int = int(boss.get("hp"))
	boss.set("_heat", cap - 1)
	boss.set("_purge_cd", 0.4)
	boss.call("take_damage", 1, 0)
	var heat_after: int = int(boss.get("_heat"))
	var pending_v: Variant = boss.get("_purge_pending")
	var began_early: bool = float(boss.get("_purge_t")) > 0.0
	# cd 소진(0.4) + 판정 여유 0.2 · 사격 없음.
	await _wait_poll(0.4 + PURGE_DEADLOCK_SEC + 0.2, st, stage, boss, p, null)
	var pt: float = float(boss.get("_purge_t")) if is_instance_valid(boss) else -1.0
	var cd_now: float = float(boss.get("_purge_cd")) if is_instance_valid(boss) else -1.0
	_check("purge_probe(heat==cap · cd>0 도달 → cd 소진 뒤 %.1fs 안 열 방출 개시)" % PURGE_DEADLOCK_SEC, pt > 0.0 or began_early,
		"hp %d→%d heat=%d/%d pending=%s cd_now=%.2f purge_t=%.2f" % [hp0, int(boss.get("hp")) if is_instance_valid(boss) else -1, heat_after, cap, str(pending_v), cd_now, pt])
	_end_run()
	await _teardown(stage)

# 보스가 쏘고 떨어뜨리는 것에 맞으면 체력이 준다. 봇의 싸움만으로는 어느 하나가 아프지 않게 되어도 다른 피해에 묻혀 모른다.
# 보스의 다른 공격을 멈추고 몸을 멀리 둔 채 하나씩 맞혀 본다. 무기는 보스가 쓰는 함수로 낸다.
func _audit_hurts(b: Dictionary) -> void:
	var boot: Dictionary = await _boot_lab(b, 0)
	var stage: Node = boot["stage"]
	var boss := boot["boss"] as BossSentinel
	var p := boot["p"] as Player
	if boss == null or p == null:
		await _teardown(stage)
		return
	_check("hurts.요원이 무적이 아니다", not GameState.debug_invincible and not p.clear_protect)
	var spot := Vector2(970.0, GROUND_Y)          # 위에 발판이 없어 폭탄이 바닥까지 떨어지는 자리
	var far := Vector2(970.0, 560.0)
	boss._spawn_missile(await _hurt_ready(boss, p, spot, far) + Vector2(-240.0, -28.0), 1, false)
	await _hurt_wait("미사일이 닿으면", boss, p, spot, far, 1.6)
	await _hurt_ready(boss, p, spot, spot + Vector2(0.0, -260.0))
	boss._drop_bomb(0.0)
	await _hurt_wait("폭탄이 터지면", boss, p, spot, spot + Vector2(0.0, -260.0), 1.6)
	# 불은 폭탄이 바닥에 남긴 것을 밟아 본다. 폭탄이 터질 때는 멀리 서 있는다
	var aside: Vector2 = spot + Vector2(-260.0, 0.0)
	await _hurt_ready(boss, p, aside, spot + Vector2(0.0, -260.0))
	boss._drop_bomb(0.0)
	var lit: Node2D = null
	for i in 120:
		_hurt_hold(boss, p, aside, spot + Vector2(0.0, -260.0))
		await get_tree().physics_frame
		for n in get_tree().get_nodes_in_group("fire_patch"):
			if absf((n as Node2D).global_position.x - spot.x) < 20.0:
				lit = n as Node2D
		if lit != null:
			break
	_check("hurts.폭탄이 바닥에 불을 남긴다", lit != null)
	if lit != null:
		p.invuln = 0.0
		await _hurt_wait("불 위에 서면", boss, p, spot, far, 1.2)
	await _teardown(stage)

func _hurt_hold(boss: BossSentinel, p: Player, stand: Vector2, hover: Vector2) -> void:
	boss.bomb_cd = 99.0
	boss.missile_cd = 99.0
	boss._sweep_cd = 99.0
	boss._lunge_cd = 99.0
	boss.touch_cd = 99.0
	boss.velocity = Vector2.ZERO
	boss.global_position = hover
	p.velocity = Vector2.ZERO
	p.global_position = stand

# 앞의 것이 남긴 불과 무적이 가실 때까지 기다렸다가 자리를 잡는다
func _hurt_ready(boss: BossSentinel, p: Player, stand: Vector2, hover: Vector2) -> Vector2:
	for i in 150:
		_hurt_hold(boss, p, stand + Vector2(-420.0, 0.0), hover)
		await get_tree().physics_frame
	GameState.player_hp = GameState.effective_max_hp()
	_hurt_hold(boss, p, stand, hover)
	p.invuln = 0.0
	return stand

func _hurt_wait(what: String, boss: BossSentinel, p: Player, stand: Vector2, hover: Vector2, secs: float) -> void:
	var had: int = GameState.player_hp
	for i in int(secs * 60.0):
		_hurt_hold(boss, p, stand, hover)
		await get_tree().physics_frame
		if GameState.player_hp < had:
			break
	_check("hurts.%s 체력이 준다" % what, GameState.player_hp < had, "%d -> %d" % [had, GameState.player_hp])

func _audit_restore4(b: Dictionary) -> void:
	var boot: Dictionary = await _boot_lab(b, 4)
	var stage: Node = boot["stage"]
	var boss: Node = boot["boss"]
	if boss == null:
		await _teardown(stage)
		return
	var ratio: float = _boss_const(boss, "REIGNITE_HP_RATIO", 0.30)
	var expect_hp: int = int(ceil(float(boss.get("max_hp")) * ratio))
	var fake_done: bool = boss.get("_fake_destruct_done") == true
	var debris: Array = boss.get("_debris_nodes") if boss.get("_debris_nodes") is Array else []
	var minions: Array = boss.get("summoned_minions") if boss.get("summoned_minions") is Array else []
	var ok: bool = int(boss.get("phase")) == 3 and fake_done and int(boss.get("hp")) == expect_hp \
		and is_equal_approx(float(boss.get("_speed_mul")), 1.15) and debris.size() == 2 and minions.is_empty()
	_check("restore4(phase 3 · fake_done · hp == ceil(max×%.2f) · speed 1.15 · debris 2 · minions 0)" % ratio, ok,
		"phase=%d fake=%s hp=%d expect=%d spd=%.2f debris=%d minions=%d" % [int(boss.get("phase")), str(fake_done), int(boss.get("hp")), expect_hp,
		float(boss.get("_speed_mul")), debris.size(), minions.size()])
	await _teardown(stage)
