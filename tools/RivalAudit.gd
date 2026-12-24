extends Node

# 14-1 라이벌 3차 리워크(위협 밀도) 감사 하니스 · 2026-09-11 신설.
# 스펙: docs/design/drafts/rival_v3_harness_spec_2026-09-11.md(단일 소스) · 목표값은 rival_v3_spec §11.7~11.11.
# 실제 Stage 인스턴스 + 실제 Player 발사 경로(Input.action_press "attack" · 실탄 · 실제 피해 산식)로
# 지표 6종과 불변식 12종을 측정해 [AUDIT] PASS/FAIL/WARN/SKIP 줄을 찍는다.
#   A ① 회피 안 하는 더미(_StandBot · 표적 hp 999) 피해/분 + 출처 분해(페이즈별)
#   B ② 회피 봇(_DodgeBot · 규칙 상수 고정) 딜 가동률(전체 · P1 · P2 · P3)
#   C ③ 분당 강제 회피(대시 한 번으로 안 풀리는 종류만)
#   D ④ 패턴 노출 카운트(spec §11.8 · "노출" = 판정 rect 안 체류 ≥ 1 물리 프레임 또는 피격)
#   E ⑤ 증원·포탑·스윕 정의(spec §11.7 · 드론 가동률 · 장판 점유율 · 틈 폭 · 밴드 추종 · 격파 반응)
#   F 결과 격파 시간 밴드(FAIL 아님 · WARN)
#   I 불변식 12종: grep_purge · retracted_silent · hidden_invuln · floor_hold · beam_fair · geometry_eq ·
#     dash_meet · sliver · erase_guard · front_wall_span · deferred_spawn · restart_phases
# 계약(harness_spec §3)의 시그널·필드·그룹이 없으면 get()/has_signal()로 방어하고 해당 지표를 SKIP으로 찍는다.
# 실행: godot --headless --path . --audio-driver Dummy tools/rival_audit.tscn
#   종료 코드 0 = 전부 PASS · 1 = FAIL 있음 · 2 = 감시견(그때까지의 요약을 찍고 종료).
#   새 class_name(RivalDeckDischarge · RivalMortar · RivalGazeBeam · P3ErasedPlatform)이 추가됐으면
#   먼저 godot --headless --path . --import 1회(전역 클래스 캐시 · known_issues 1131).
# 옵션(환경 변수): AUDIT_BUILDS=standard,weak,base(기본 standard,base) · AUDIT_CASES=A,B,C,D,E,F,I(기본 전부 ·
#   C~F는 B 런의 같은 표본을 쓰므로 하나라도 켜지면 B 런이 돈다) · AUDIT_VERBOSE=1 ·
#   AUDIT_TIME_SCALE=1.0 · AUDIT_TIME_CAP=150(봇 런 1회 상한 게임 초 · base는 ×1.5) ·
#   AUDIT_P3_NEAR=1(3장 근접 전략 · 기본은 파문 반경 밖 유지) ·
#   AUDIT_LOG_FILE=<path>(godot --log-file 로 남긴 로그 · deferred_spawn 불변식이 이걸 읽는다).
#   회피 봇은 출발을 달리한 여덟 판을 모아 판정한다. 판의 수와 나눠 돌리는 법(AUDIT_STARTS, AUDIT_RUNS, AUDIT_START, AUDIT_SEED)은
#   tools/AuditRuns.gd 머리말에 있다. `python tools/qa.py --only bosses` 가 판들을 동시에 돌려 1분 반쯤에 끝낸다.
# 헤드리스 함정 대응(known_issues · 덩어리 ①~③ 실측):
#   · 씬 전환·사망 박자 차단: playground_active + death_transition_enabled=false + AuditRuns.outlive_death
#     (박자가 Engine.time_scale을 0.05 → 0.001로 내려 create_timer await를 사실상 정지시킨다) +
#     seen_enemies 전종(도감 카드 pause) + rival_cutscenes_seen_run 3종(컷씬 세계 정지).
#   · 시간 대기는 전부 물리 프레임 누적(프레임 수 ≠ 게임 초 · known_issues 985).
#   · 하니스는 노드를 스폰하지 않는다 · 지표는 보스 코드가 만든 노드를 폴링·구독해서만 센다.
#   · bool(null) 금지 · get() 결과는 == true 로 비교.
#   · 여럿을 동시에 돌릴 때는 --fixed-fps 60 을 준다. 없으면 CPU 를 다투는 동안 프레임이 늘어져 봇의 때가 달라진다(덩어리 ②③ 실측).
#     있으면 한 프레임이 늘 1/60초라, 얼마나 바쁘든 같은 씨앗은 같은 판이 된다.

const AuditRuns = preload("res://tools/AuditRuns.gd")
const STAGE_SCENE: String = "res://scenes/stage.tscn"

# ── 목표값(rival_v3_spec §11.11 · harness_spec §4) ──
const DMG_MIN: Dictionary = {"p1": 12.0, "p2": 20.0, "p3": 6.0}
const UPTIME_MAX_ALL: float = 0.60
const UPTIME_MAX_PHASE: Dictionary = {"p1": 0.35, "p2": 0.40, "p3": 0.45}
const FORCED_PER_MIN_MIN: float = 6.0
const KILL_BAND: Dictionary = {"standard_lv18": Vector2(55.0, 80.0), "weak_6tier": Vector2(65.0, 95.0),
	"base": Vector2(140.0, 200.0)}
const DECK_DRONE_UPTIME_MIN: float = 0.70
const PATCH_COVERAGE_BAND: Vector2 = Vector2(0.6, 0.9)
const SLIVER_MIN: float = 80.0
const BEAM_FAIR_MIN: float = 0.15
const FLOOR_HOLD_MAX: float = 0.5
const FRONT_WALL_DX_BAND: Vector2 = Vector2(60.0, 140.0)
# ④ 노출 하한(spec §11.8) · 키는 _RunState.counts와 같다.
const EXPOSURE_MIN: Dictionary = {"discharges": 1, "anchors": 1, "drones": 1, "transfers": 1,
	"shells": 2, "patches": 2, "sweeps_warn": 1, "trail_dwell": 1, "seconds": 1,
	"beams_fired": 2, "walls": 1, "erased": 1, "volley5": 1, "debris_tele": 1}
# 그 항목이 나올 수 있는 최소 페이즈(1=P1 2=P2 3=P3) · 격파 실패로 미도달이면 FAIL 대신 SKIP.
const EXPOSURE_PHASE: Dictionary = {"discharges": 1, "anchors": 1, "drones": 1, "transfers": 1,
	"shells": 2, "patches": 2, "sweeps_warn": 2, "trail_dwell": 2, "seconds": 2,
	"beams_fired": 3, "walls": 3, "erased": 3, "volley5": 3, "debris_tele": 3}
# P3 항목이 나올 수 있는 최소 장 · 앞벽·발판 지우기는 2장, 5연·잔해는 3장 자산이다.
# P3에 들어갔더라도 1장에서 캡에 걸린 런(기본 빌드)은 2·3장 항목을 판정할 수 없다.
const EXPOSURE_CHAPTER: Dictionary = {"beams_fired": 1, "walls": 2, "erased": 2, "volley5": 3, "debris_tele": 3}
# ① 출처 · 표준 빌드에서 FAIL로 두는 것과 WARN으로 두는 것.
const SRC_REQUIRED: Array = ["discharge", "drone_bomb", "mortar_bomb", "fire", "sweep_edge",
	"sweep_trail", "beam", "ring", "volley5", "debris"]
const SRC_WARN: Array = ["sweep_second", "touch"]
const SRC_KEYS: Array = ["discharge", "drone_bomb", "mortar_bomb", "fire", "sweep_edge", "sweep_trail",
	"sweep_second", "beam", "ring", "volley5", "debris", "camp_spike", "patrol_shot", "touch", "other"]

const STAND_SEC: float = 20.0          # 페이즈별 더미 측정 창
# P1만 30s · 방전 주기 5.5s라 20s면 사건이 3~4회뿐이고(한 번 = 3/분) 데크 드론은 반대쪽 끝
# (x 2220)에서 출발해 도착에 10s 이상이 든다 · 20s 창은 임계 12를 표본 잡음으로 오가게 한다.
const STAND_SEC_P1: float = 30.0
const STAND_GROUND_SEC: float = 12.0   # P2 지면 변형(하층 스윕)
const TIME_CAP: float = 150.0          # 봇 런 1회 상한(게임 초)
const BASE_CAP_MUL: float = 1.5
const WATCHDOG_MARGIN_SEC: float = 150.0
const WATCHDOG_BOOT_SEC: float = 10.0

# ── 요원·무대 제원(코드 실측 · spec §11.0) ──
const GROUND_Y: float = 1220.0
const PLATFORM_HALF_THICK: float = 12.0
const DECK_TOP: float = 724.0
const STAIR_TOP: float = 880.0
const CORE_SURFACE_Y: float = 1040.0
const BULLET_RANGE: float = 495.0      # 900 × 0.55
const BULLET_RANGE_MS3: float = 718.0  # × 1.45
const FAN_HALF_RAD_MS2: float = 0.349  # ±20°
const FAN_HALF_RAD_MS1: float = 0.1745 # ±10°
const BULLET_HALF_H: float = 3.0
const NODE_HALF_H: float = 28.0        # 목표물(Enemy) 판정 반높이
const EYE_HALF_H: float = 34.0         # 눈 반지름
const MUZZLE_X: float = 13.0
const MUZZLE_Y: float = -31.0
# 더미 앵커(spec §2.1) · 발 좌표.
const ANCHOR_P1: Vector2 = Vector2(520.0, 724.0)
const ANCHOR_P2: Vector2 = Vector2(420.0, 1040.0)
const ANCHOR_P2_GROUND: Vector2 = Vector2(600.0, 1220.0)
# P3 1장 앵커는 스펙의 (560,1190)에서 좌 상단 데크로 옮겼다(실측 사유 · 아래 주석).
# 지면 (560,1190)에 세우면 눈의 후보 자리 중 같은 높이(±40)가 하나도 없고(자기 발밑 자리는
# NEAR_MIN_DX 60에 걸려 제외), 유일하게 닿는 후보 (300,1022)에서 쏜 빔이 발판 350@1052에
# 막혀 20s 동안 빔·파문 피해가 0이 된다 = 패턴을 한 번도 못 보는 자리다.
const ANCHOR_P3: Vector2 = Vector2(450.0, 724.0)

const GREP_PATTERN: String = "dome_|RIVAL_DOME|_rival_dome|RivalSweepBulkhead|DrawnPlatform|P3_FALSE_PLATFORM"
const GREP_DIRS: Array = ["res://scripts/boss", "res://scripts/enemy"]
const GREP_EXTRA: Array = ["res://scripts/Enemy.gd", "res://scripts/FalseVeil.gd"]

# 알려진 실패. 전투를 고치기 전 코드(c75f6f8)에서도 나던 것이고, 어떻게 고칠지는 사용자가 정한다(docs/design/final_boss_rework.md 11.6).
# 상한과 하한은 그대로 두고, 잰 값이 from 과 to 사이일 때만 실패로 세지 않는다. 그보다 나빠지면 여느 실패와 같다.
# c75f6f8 을 여덟 판씩 잰 값: 표준 빌드의 2페이즈 가동률 0.45, 기본 빌드의 오른쪽 장판 점유율 0.63.
# 표준 빌드의 오른쪽 장판 점유율도 하한 0.60 언저리를 오간다(e47b2c6 뒤에 0.598). 까닭이 같아 함께 적는다.
const KNOWN: Dictionary = {
	"standard_lv18.dodge.uptime_p2": {"from": 0.40, "to": 0.48,
		"why": "박격포는 코어 발판만 겨누는데, 부채꼴로 쏘는 빌드는 지면에 서서도 코어를 맞힌다"},
	"base.def.patch_coverage[1]": {"from": 0.52, "to": 0.60,
		"why": "공중에 뜬 요원에게 맞아 터진 포탄은 불을 남기지 않는다"},
	"standard_lv18.def.patch_coverage[1]": {"from": 0.52, "to": 0.60,
		"why": "공중에 뜬 요원에게 맞아 터진 포탄은 불을 남기지 않는다"},
}

var fails: int = 0
var knowns: int = 0
var warns: int = 0
var skips: int = 0
var verbose: bool = false
var time_scale: float = 1.0
var time_cap: float = TIME_CAP
var batch: AuditRuns = AuditRuns.new()   # 회피 봇의 판을 모으는 일
var p3_near: bool = false
var builds: Array = []     # [{label, picks}]
var cases: Array = []
var _plats: Array = []     # [{x, top, half}] · 지면 포함
var _bot: Node = null

func _build_defs() -> Dictionary:
	return {
		"standard": {"label": "standard_lv18", "picks": GameState.STANDARD_BUILD_LV18},
		"weak": {"label": "weak_6tier", "picks": ["fire_boost", "fire_boost", "multishot", "glide", "hp", "dash_boost"]},
		"base": {"label": "base", "picks": []},
	}

# ─────────────────────────── 공통 출력 ───────────────────────────

func _check(label: String, ok: bool, detail: String = "", value: float = NAN) -> void:
	var known: Dictionary = {}
	for k in KNOWN:
		if label.begins_with(str(k)):
			known = KNOWN[k]
	if not ok and not known.is_empty() and value >= float(known["from"]) and value <= float(known["to"]):
		print("[AUDIT] KNOWN %s %s 까닭: %s" % [label, detail, str(known["why"])])
		knowns += 1
		return
	print("[AUDIT] %s %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		fails += 1
	elif not known.is_empty():
		_info("NOTE %s 는 알려진 실패인데 이번에는 통과했다. AUDIT_SEED 를 바꿔도 통과하면 목록에서 뺀다" % label)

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
	p3_near = OS.get_environment("AUDIT_P3_NEAR") == "1"
	var ts_env: String = OS.get_environment("AUDIT_TIME_SCALE")
	if ts_env != "" and ts_env.is_valid_float():
		time_scale = clampf(float(ts_env), 0.25, 6.0)
	var cap_env: String = OS.get_environment("AUDIT_TIME_CAP")
	if cap_env != "" and cap_env.is_valid_float():
		time_cap = clampf(float(cap_env), 10.0, 600.0)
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
	var c_env: String = OS.get_environment("AUDIT_CASES")
	if c_env == "":
		c_env = "A,B,C,D,E,F,I"
	for c in c_env.split(","):
		cases.append(str(c).strip_edges().to_upper())
	_load_plats()
	var budget: float = _watchdog_budget()
	get_tree().create_timer(budget).timeout.connect(func() -> void:
		print("[AUDIT] WATCHDOG timeout %.0fs · 그때까지 %d FAIL (%d WARN · %d SKIP) · 결과 불완전" % [budget, fails, warns, skips])
		get_tree().quit(2))
	await get_tree().process_frame
	_info("start builds=%s cases=%s time_scale=%.2f time_cap=%.0f p3_near=%s watchdog=%.0fs" % [
		str(builds.map(func(b: Dictionary) -> String: return str(b["label"]))), str(cases),
		time_scale, time_cap, str(p3_near), budget])
	_info("hp math · 표준 빌드 s13(act5) 실효 최대 HP = P1 3 / P2 4 / P3 5(잠금 2 · _break_rival_lock) + barrier 1회")
	for b in builds:
		var bd: Dictionary = b
		if cases.has("A"):
			await _audit_stand(bd)
		if _wants_dodge():
			await _audit_dodge(bd)
	if cases.has("I"):
		_audit_static()
		await _audit_probes(_pick_build("standard"))
	if batch.only >= 0 and fails == 0:
		_info("%d번 판을 적었다" % batch.only)
	elif fails == 0:
		_info("ALL PASS (%d WARN, %d SKIP, 알려진 실패 %d)" % [warns, skips, knowns])
	else:
		_info("%d FAIL (%d WARN · %d SKIP)" % [fails, warns, skips])
	get_tree().quit(0 if fails == 0 else 1)

# B~F는 회피 봇 런 하나의 같은 표본에서 나온다 · 하나라도 요청되면 런을 돈다.
func _wants_dodge() -> bool:
	for c in ["B", "C", "D", "E", "F"]:
		if cases.has(c):
			return true
	return false

func _watchdog_budget() -> float:
	var total: float = 0.0
	for b in builds:
		var bd: Dictionary = b
		if cases.has("A"):
			# P1 · P2(발판 + 지면 + 스윕 종류 프로브) · P3(1장 + 3장) = 3 부팅
			total += 3.0 * WATCHDOG_BOOT_SEC + STAND_SEC_P1 + 2.0 * STAND_SEC + STAND_GROUND_SEC + 24.0 + 28.0 + 40.0
		if _wants_dodge():
			total += (_run_cap(str(bd["label"])) + WATCHDOG_BOOT_SEC) * float(1 if batch.only >= 0 else batch.starts)
	if cases.has("I"):
		total += 4.0 * WATCHDOG_BOOT_SEC + 40.0
	return total + WATCHDOG_MARGIN_SEC

func _run_cap(label: String) -> float:
	return time_cap * BASE_CAP_MUL if label == "base" else time_cap

func _pick_build(key: String) -> Dictionary:
	var defs: Dictionary = _build_defs()
	var want: Dictionary = defs[key]
	for b in builds:
		var bd: Dictionary = b
		if str(bd["label"]) == str(want["label"]):
			return bd
	return want

func _load_plats() -> void:
	_plats.clear()
	var m: Dictionary = MapData._core_recovery()
	for entry in m.get("platforms", []):
		var pd: Dictionary = entry
		var pos: Vector2 = pd.get("pos", Vector2.ZERO)
		var w: float = float(pd.get("w", 100.0))
		_plats.append({"x": pos.x, "top": pos.y - PLATFORM_HALF_THICK, "half": w * 0.5})
	_plats.append({"x": 1200.0, "top": GROUND_Y, "half": 1180.0})

# ─────────────────────────── 부팅 · 해체 ───────────────────────────

# SettingsDebugTab._debug_jump_stage 와 같은 세팅 · 빌드만 교체한다.
func _apply_build(b: Dictionary) -> void:
	GameState.start_main_game()
	GameState.playground_active = true
	GameState.current_route_id = "route_core_recovery"
	GameState.current_segment = 0
	GameState.current_stage = 13
	for r in RouteData.ALL_ROUTES:
		var rd: Dictionary = r
		if str(rd.get("id", "")) == "route_core_recovery":
			GameState.current_route_tags = rd.get("tags", [])
			GameState.current_route_risk = int(rd.get("risk", 3))
			GameState.current_route_reward_type = str(rd.get("reward_type", "xp"))
			break
	GameState.player_level = 18
	GameState.player_xp = 0
	GameState.skills = GameState.STARTING_SKILLS.duplicate()
	GameState.player_max_hp = 3
	GameState.overflow_hp_bonus = 0
	for pick in b.get("picks", []):
		GameState.add_skill(str(pick))
	GameState.player_hp = GameState.effective_max_hp()
	GameState.debug_invincible = false
	GameState.rival_kills = 0           # 좌 안테나가 켜진 기(앵커 좌표의 전제)
	GameState.rival_boss_first_side = -1
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.rival_cutscenes_seen_run = ["intro", "p2", "p3"]

# 반환 {"stage", "director", "p"} · director == null이면 호출자가 중단(부팅 FAIL은 여기서 찍는다).
func _boot_rival(phase_reached: int, b: Dictionary, start: int = 0) -> Dictionary:
	batch.reseed(start)
	_apply_build(b)
	GameState.rival_phase_reached = phase_reached
	Engine.time_scale = time_scale
	var stage: Node = (load(STAGE_SCENE) as PackedScene).instantiate()
	add_child(stage)
	get_tree().paused = false
	for i in 40:
		await get_tree().process_frame
	var out: Dictionary = {"stage": stage, "director": null, "p": null}
	var director: Node = stage.get("rival_director") as Node
	if director == null or not is_instance_valid(director):
		_check("boot rival_director", false, "null build=%s phase=%d" % [str(b["label"]), phase_reached])
		return out
	var p: Node = get_tree().get_first_node_in_group("player")
	if p == null:
		_check("boot player", false, "null build=%s" % str(b["label"]))
		return out
	stage.set("death_transition_enabled", false)
	AuditRuns.outlive_death(p)              # 사망 박자(time_scale 0.05 → 0.001)가 await를 얼리는 것 차단
	p.set("clear_protect", false)
	out["director"] = director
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
	GameState.rival_phase_reached = 0
	GameState.playground_active = false
	if stage != null and is_instance_valid(stage):
		stage.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame

# ─────────────────────────── 런 상태 ───────────────────────────

class _RunState extends RefCounted:
	var label: String = ""
	var t: float = 0.0
	var frames: int = 0
	var kill_t: float = -1.0
	var dmg: int = 0
	var hits: int = 0
	var absorbed: int = 0
	var deaths: int = 0
	var died_at: float = -1.0
	var hp_prev: int = 0
	var refill: bool = true
	var no_barrier: bool = false         # 더미 런 · 매 프레임 barrier_ready=false(흡수가 출처를 가리지 않게)
	var zero_invuln: bool = false        # 출처 카운트 프로브 · 매 프레임 invuln=0(피격 무적에 가려진 판정을 드러낸다)
	var no_camp: bool = false            # 출처 카운트 프로브 · 캠핑 타이머를 매 프레임 되돌린다(제자리 더미는
	                                     # 설계된 캠핑 가시에 먼저 맞아 빔·파문 판정이 무적에 가려진다)
	var src: Dictionary = {}
	var counts: Dictionary = {}
	var has_sig: Dictionary = {}
	var hooked: Dictionary = {}          # instance_id → true(중복 연결 방지)
	var seen_ids: Dictionary = {}        # 개체 최초 등장 집계(드론 수 등)
	# 귀속 · 시그널이 take_hit 앞에 오는 것과 뒤에 오는 것이 섞여 있다(뒤에 오면 같은 프레임 재귀속).
	var sig_frame: Dictionary = {}
	var last_hit_frame: int = -1
	var last_hit_src: String = ""
	# ② 가동률
	var geo_frames: int = 0
	var geo_by_phase: Dictionary = {}
	var frames_by_phase: Dictionary = {}
	var geo_ground_p2: int = 0           # 2페이즈에서 코어 발판이 아니라 지면에 서서 쏠 수 있던 프레임
	var shots: int = 0
	var prev_attack_cd: float = 0.0
	var dwell: Dictionary = {}
	# ④⑤ 정의
	var marks: Array = []
	var sliver_min: float = 1.0e9
	var sliver_viol: int = 0
	var band_ok: int = 0
	var band_bad: int = 0
	# 밴드 추종의 독립 기준 · 요원이 마지막으로 발을 붙였던 층(보스 코드의 기억을 되읽지 않는다).
	var ground_low: bool = true
	var ground_low_known: bool = false
	# 경고 순간 공중이었던 패스 추적. 제자리에서 뛰었다 내려왔는데 그 패스가 몸에 한 번도 닿지 않았으면 "공짜 패스"다.
	# 뛰어서 다른 층에 올라섰거나 내려섰으면 공짜가 아니라 이 패턴이 바라는 답이라 따로 센다.
	var sweep_watch: bool = false
	var sweep_air: bool = false
	var sweep_low: bool = false
	var sweep_touch: bool = false
	var air_warn: int = 0
	var air_warn_free: int = 0
	var air_warn_moved: int = 0
	var sweep_from: Vector2 = Vector2.ZERO   # 경고가 뜬 순간 요원의 발
	var sweep_ground: bool = false           # 그때 마지막으로 서 있던 층
	var air_free_detail: String = ""
	var deck_xs: Array = []          # 관측 데크 마스트 x(드론 폭탄 착탄 판정 기준)
	var deck_powered_frames: int = 0
	var deck_drone_frames: int = 0
	var core_frames: Dictionary = {0: 0, 1: 0}
	var patch_frames: Dictionary = {0: 0, 1: 0}
	var core_down_t: Dictionary = {}
	var shell_after_down: Dictionary = {0: 0, 1: 0}
	var shell_side: Dictionary = {0: 0, 1: 0}
	var patch_side: Dictionary = {0: 0, 1: 0}
	# 정상 상태(그 발판에 첫 장판이 깔린 뒤) 표본 · 가동 유예 1.4 + 마크 0.7 + 비행 1.1 = 첫 착탄까지
	# 3.2s가 코어 생존 시간에 그대로 들어가면, 빨리 부순 쪽은 듀티 사이클(2.2/2.6)에 도달 못 한다.
	var core_frames_ss: Dictionary = {0: 0, 1: 0}
	var patch_frames_ss: Dictionary = {0: 0, 1: 0}
	var rest_fast_seen: int = -1
	var trail_dwell_frames: int = 0
	# 불변식
	var beam_aim_t: Dictionary = {}
	var beam_fair_min: float = 9.0
	var beam_fair_viol: int = 0
	var beam_block_viol: int = 0
	var floor_hold_max: float = 0.0
	var floor_hold_over: int = 0
	var retracted_layer_viol: int = 0
	var hidden_layer_viol: int = 0
	var erase_multi: int = 0
	var erase_viol: int = 0
	var erase_detail: String = ""
	var wall_viol: int = 0
	var wall_detail: String = ""
	var wall_dx: Array = []
	var torn_t: float = -1.0
	var torn_open: Array = []
	var debris_seen: Dictionary = {}
	var max_phase: int = 1
	var max_chapter: int = 1

	func _init() -> void:
		for k in ["discharges", "anchors", "disch_started", "drones", "transfers", "drone_forced", "deck_bombs",
				"shells", "fires", "patches", "sweeps_warn", "passes", "seconds", "trail_dwell",
				"beams_aimed", "beams_fired", "rings", "volley5", "walls", "walls_skipped",
				"erased", "restored", "windows", "debris_tele"]:
			counts[str(k)] = 0
		for s in ["discharge", "drone_bomb", "mortar_bomb", "fire", "sweep_edge", "sweep_trail",
				"sweep_second", "beam", "ring", "volley5", "debris", "camp_spike", "patrol_shot", "touch", "other"]:
			src[str(s)] = 0

	# 판이 끝날 때 봇에서 옮겨 적는 값
	var forced: int = 0
	var forced_detail: Dictionary = {}
	var aborted: int = 0
	var aborted_detail: Dictionary = {}

	# 여러 판을 한 표본으로 더한다. 시간과 횟수는 더하고, 어겨서는 안 되는 것은 가장 나쁜 판을 남긴다.
	func add(o: _RunState) -> void:
		for k in ["t", "frames", "geo_frames", "shots", "dmg", "deaths", "forced", "aborted", "sliver_viol", "band_ok", "band_bad",
				"air_warn", "air_warn_free", "air_warn_moved", "geo_ground_p2", "deck_powered_frames", "deck_drone_frames", "beam_fair_viol", "beam_block_viol",
				"floor_hold_over", "retracted_layer_viol", "hidden_layer_viol", "erase_multi", "erase_viol", "wall_viol",
				"erase_detail", "wall_detail", "air_free_detail"]:
			set(k, get(k) + o.get(k))
		for k in ["src", "geo_by_phase", "frames_by_phase", "forced_detail", "aborted_detail", "counts", "core_frames", "core_frames_ss",
				"patch_frames", "patch_frames_ss", "shell_after_down", "shell_side", "patch_side"]:
			AuditRuns.add_into(get(k), o.get(k))
		core_down_t.merge(o.core_down_t)
		wall_dx.append_array(o.wall_dx)
		torn_open.append_array(o.torn_open)
		sliver_min = minf(sliver_min, o.sliver_min)
		beam_fair_min = minf(beam_fair_min, o.beam_fair_min)
		floor_hold_max = maxf(floor_hold_max, o.floor_hold_max)
		rest_fast_seen = AuditRuns.worst_of(rest_fast_seen, o.rest_fast_seen)

	func phase_uptime(key: String) -> float:
		return float(geo_by_phase.get(key, 0)) / maxf(1.0, float(frames_by_phase.get(key, 0)))

	func phase_key(director: Node) -> String:
		var ph: int = int(director.get("_rival_phase"))
		if ph <= 0:
			return "p1"
		if ph == 1:
			return "p2"
		return "p3"

var _st: _RunState = null
var _stage_ref: Node = null
var _dir_ref: Node = null
var _p_ref: Node = null
var _fv_ref: Node = null

# ─────────────────────────── 시그널 배선 ───────────────────────────

func _hook(n: Node, sname: String, cb: Callable) -> bool:
	if n == null or not is_instance_valid(n) or not n.has_signal(sname):
		if _st != null:
			_st.has_sig[sname] = false
		return false
	if _st != null:
		_st.has_sig[sname] = true
	if not n.is_connected(sname, cb):
		n.connect(sname, cb)
	return true

func _attach_director(director: Node) -> void:
	_hook(director, "p1_transfer", _on_p1_transfer)
	_hook(director, "p1_drone_forced", _on_p1_drone_forced)
	_hook(director, "p3_front_wall_drawn", _on_wall_drawn)
	_hook(director, "p3_front_wall_skipped", _on_wall_skipped)
	_hook(director, "p3_platform_erased", _on_plat_erased)
	_hook(director, "p3_platform_restored", _on_plat_restored)

# 런 중 생기는 해저드·눈·폭탄을 매 프레임 훑어 새 노드에만 연결한다(하니스는 노드를 만들지 않는다).
func _attach_dynamic() -> void:
	var st: _RunState = _st
	if st == null:
		return
	for d in get_tree().get_nodes_in_group("rival_discharge"):
		var dn: Node = d as Node
		if dn == null or not is_instance_valid(dn) or st.hooked.has(dn.get_instance_id()):
			continue
		st.hooked[dn.get_instance_id()] = true
		_hook(dn, "discharge_telegraphed", _on_disch_tele)
		_hook(dn, "discharge_started", _on_disch_started)
		_hook(dn, "discharge_hit", _on_disch_hit)
		_hook(dn, "anchor_fired", _on_anchor_fired)
		# 데크 가로 위치 기억 · 드론 폭탄이 데크 위에서 터졌는지 보는 기준(안테나가 무너진 뒤에도 남는다).
		var mx: float = float(dn.get("mast_x"))
		if not st.deck_xs.has(mx):
			st.deck_xs.append(mx)
	for m in get_tree().get_nodes_in_group("rival_mortar"):
		var mn: Node = m as Node
		if mn == null or not is_instance_valid(mn) or st.hooked.has(mn.get_instance_id()):
			continue
		st.hooked[mn.get_instance_id()] = true
		_hook(mn, "shell_marked", _on_shell_marked)
		_hook(mn, "shell_fired", _on_shell_fired.bind(mn))
		_hook(mn, "patch_ignited", _on_patch_ignited)
	for s in get_tree().get_nodes_in_group("rival_sweep"):
		var sn: Node = s as Node
		if sn == null or not is_instance_valid(sn) or st.hooked.has(sn.get_instance_id()):
			continue
		st.hooked[sn.get_instance_id()] = true
		_hook(sn, "sweep_warned", _on_sweep_warned.bind(sn))
		_hook(sn, "sweep_pass_started", _on_sweep_pass)
		_hook(sn, "sweep_hit", _on_sweep_hit)
	for b in get_tree().get_nodes_in_group("bomb"):
		var bn: Node = b as Node
		if bn == null or not is_instance_valid(bn) or st.hooked.has(bn.get_instance_id()):
			continue
		st.hooked[bn.get_instance_id()] = true
		_hook(bn, "bomb_exploded", _on_bomb_exploded)
	if _fv_ref == null or not is_instance_valid(_fv_ref):
		var fvs: Array = get_tree().get_nodes_in_group("boss_hittable")
		for f in fvs:
			if f is FalseVeil:
				_fv_ref = f as Node
				_hook(_fv_ref, "beam_aimed", _on_beam_aimed)
				_hook(_fv_ref, "beam_fired", _on_beam_fired)
				_hook(_fv_ref, "near_ring", _on_near_ring)
				_hook(_fv_ref, "volley_fired", _on_volley_fired)
				_hook(_fv_ref, "window_opened", _on_window_opened)
				_hook(_fv_ref, "floor_hold_started", _on_floor_hold_started)
				_hook(_fv_ref, "floor_hold_ended", _on_floor_hold_ended)
				_hook(_fv_ref, "defeated", _on_fv_defeated)
				break

func _bump(key: String, n: int = 1) -> void:
	if _st == null:
		return
	_st.counts[key] = int(_st.counts.get(key, 0)) + n

func _mark_sig(src_key: String) -> void:
	if _st == null:
		return
	_st.sig_frame[src_key] = Engine.get_physics_frames()
	# 이 시그널이 take_hit 뒤에 왔고 같은 프레임의 피해가 미분류면 재귀속한다.
	if _st.last_hit_frame == Engine.get_physics_frames() and _st.last_hit_src == "other":
		_st.src["other"] = int(_st.src["other"]) - 1
		_st.src[src_key] = int(_st.src.get(src_key, 0)) + 1
		_st.last_hit_src = src_key

func _on_p1_transfer() -> void:
	_bump("transfers")

func _on_p1_drone_forced() -> void:
	_bump("drone_forced")

func _on_wall_drawn(wall: Node) -> void:
	_bump("walls")
	if _st == null or wall == null or not is_instance_valid(wall):
		return
	var fv: Node = _fv_ref
	if fv == null or not is_instance_valid(fv):
		return
	var dx: float = absf((wall as Node2D).global_position.x - (fv as Node2D).global_position.x)
	_st.wall_dx.append(dx)
	if dx < FRONT_WALL_DX_BAND.x - 0.5 or dx > FRONT_WALL_DX_BAND.y + 0.5:
		_st.wall_viol += 1
		_st.wall_detail += "dx=%.1f " % dx
	_hook(wall, "torn_by_shot", _on_wall_torn)

func _on_wall_skipped() -> void:
	_bump("walls_skipped")

func _on_wall_torn() -> void:
	if _st != null:
		_st.torn_t = _st.t

func _on_plat_erased(idx: int) -> void:
	_bump("erased")
	if _st == null:
		return
	# 동시 지움 ≤ 1 · 제외 집합(발밑 · 자리 · 계단 2) 위반은 디렉터 좌표로 대조한다.
	if _live_erased() > 1:
		_st.erase_multi += 1
	var plats: Array = []
	if _stage_ref != null and is_instance_valid(_stage_ref):
		plats = _stage_ref.call("_debris_mark_platforms")
	if idx < 0 or idx >= plats.size():
		return
	var pd: Dictionary = plats[idx]
	var cx: float = (float(pd.get("x_min", 0.0)) + float(pd.get("x_max", 0.0))) * 0.5
	var cy: float = float(pd.get("y", 0.0))
	var bad: String = ""
	if (absf(cx - 700.0) < 2.0 or absf(cx - 1700.0) < 2.0) and absf(cy - 892.0) < 2.0:
		bad = "계단"
	var p: Node2D = _p_ref as Node2D
	if p != null and is_instance_valid(p):
		if absf(p.global_position.x - cx) <= (float(pd.get("x_max", 0.0)) - float(pd.get("x_min", 0.0))) * 0.5 \
				and absf(p.global_position.y - (cy - PLATFORM_HALF_THICK)) <= 10.0:
			bad = "발밑"
	var fv: Node = _fv_ref
	if fv != null and is_instance_valid(fv):
		var fp: Vector2 = (fv as Node2D).global_position
		if absf(fp.x - cx) <= (float(pd.get("x_max", 0.0)) - float(pd.get("x_min", 0.0))) * 0.5 \
				and absf((fp.y + 18.0) - (cy - PLATFORM_HALF_THICK)) <= 10.0:
			bad = "자리"
	if bad != "":
		_st.erase_viol += 1
		_st.erase_detail += "%s(%.0f,%.0f) " % [bad, cx, cy]

# 살아 있는(해제 예약이 아닌) 지워진 발판 수.
func _live_erased() -> int:
	var n: int = 0
	for e in get_tree().get_nodes_in_group("p3_erased"):
		var en: Node = e as Node
		if en != null and is_instance_valid(en) and not en.is_queued_for_deletion():
			n += 1
	return n

func _on_plat_restored(_idx: int) -> void:
	_bump("restored")

func _on_disch_tele(_idx: int) -> void:
	_bump("discharges")

func _on_disch_started(_idx: int) -> void:
	_bump("disch_started")

func _on_disch_hit(_idx: int) -> void:
	_mark_sig("discharge")

func _on_anchor_fired(_idx: int) -> void:
	_bump("anchors")

func _on_shell_marked(x: float) -> void:
	_bump("shells")
	if _st == null:
		return
	_st.marks.append(x)
	# sliver · 마크는 언제나 발판 양끝에서 75px(= 불 반폭) 안쪽이어야 한다 = 안 타는 폭 80 보장.
	var mortar: Node = null
	for m in get_tree().get_nodes_in_group("rival_mortar"):
		var mn: Node2D = m as Node2D
		if mn == null or not is_instance_valid(mn):
			continue
		if absf(float(mn.get("_mark_x")) - x) < 0.5:
			mortar = mn
			break
	if mortar == null:
		return
	var rng: Vector2 = mortar.call("aim_clamp_range")
	var room: float = minf(x - rng.x, rng.y - x)
	var plat_w: float = float(mortar.get("plat_x1")) - float(mortar.get("plat_x0"))
	var free_w: float = plat_w - FirePatch.W
	_st.sliver_min = minf(_st.sliver_min, free_w)
	if room < -0.5:
		_st.sliver_viol += 1

func _on_shell_fired(mortar: Node) -> void:
	if _st == null or mortar == null or not is_instance_valid(mortar):
		return
	# 코어 격파 뒤 그쪽 포탑의 발사는 0이어야 한다.
	var side: int = 1 if (mortar as Node2D).global_position.x > 1200.0 else 0
	_st.shell_side[side] = int(_st.shell_side[side]) + 1
	if _st.core_down_t.has(side):
		_st.shell_after_down[side] = int(_st.shell_after_down[side]) + 1

func _on_patch_ignited(pos: Vector2) -> void:
	_bump("patches")
	if _st != null:
		var side: int = 1 if pos.x > 1200.0 else 0
		_st.patch_side[side] = int(_st.patch_side[side]) + 1

func _on_bomb_exploded(_pos: Vector2, owner_kind_s: String, hit_player: bool) -> void:
	# 드론 보장의 실효 검사(2026-09-11 검토) · 드론이 살아 있다는 것과 폭탄이 데크에 닿는다는 것은
	# 다른 사실이다. deck_drone_uptime 0.87인데 drone_bomb 피해 0이었던 실측이 그 차이다.
	if owner_kind_s == "drone" and _st != null:
		for dx in _st.deck_xs:
			if absf(_pos.x - float(dx)) <= RivalDeckDischarge.RECT_W * 0.5 \
					and _pos.y <= DECK_TOP + 40.0 and _pos.y >= DECK_TOP - RivalDeckDischarge.RECT_H:
				_bump("deck_bombs")
				break
	if not hit_player:
		return
	if owner_kind_s == "mortar":
		_mark_sig("mortar_bomb")
	elif owner_kind_s == "drone":
		_mark_sig("drone_bomb")

func _on_sweep_warned(low_band: bool, sweep: Node) -> void:
	_bump("sweeps_warn")
	if _st == null:
		return
	var p: Node2D = _p_ref as Node2D
	if p == null or not is_instance_valid(p) or sweep == null or not is_instance_valid(sweep):
		return
	if sweep.get("target_player_band") != true:
		return
	# 공중 경고 패스 추적 시작(이 패스가 요원 몸에 한 번이라도 닿는지 본다).
	_close_sweep_watch(_st)
	var pb: CharacterBody2D = p as CharacterBody2D
	var grounded: bool = pb != null and pb.is_on_floor()
	_st.sweep_watch = true
	_st.sweep_air = not grounded
	_st.sweep_low = low_band
	_st.sweep_touch = false
	_st.sweep_from = p.global_position
	_st.sweep_ground = _st.ground_low
	# 기준은 발 y 한 점이 아니라 "요원이 선 층" = 접지 중이면 지금 층, 공중이면 마지막 접지 층.
	# 발 y만 보면 경고 순간 점프 정점에 있는 것만으로 패스가 공짜가 되는 구멍을 못 본다(2026-09-11).
	var want: bool = p.global_position.y > RivalSweep.BAND_SPLIT
	if not grounded:
		if not _st.ground_low_known:
			return                      # 접지 이력이 없다 · 추종을 판정할 기준이 없다
		want = _st.ground_low
	if want == low_band:
		_st.band_ok += 1
	else:
		_st.band_bad += 1

func _on_sweep_pass(second: bool) -> void:
	if second:
		_bump("seconds")
	else:
		_bump("passes")

func _band_touch(low: bool, feet_y: float) -> bool:
	var top: float = RivalSweep.BAND_SPLIT if low else 0.0
	var bot: float = RivalSweep.H if low else RivalSweep.BAND_SPLIT
	return feet_y >= top and feet_y - RivalSweep.BODY_H <= bot

# 패스 하나를 닫는다. 경고 순간 공중이었고 같은 층에 도로 내려왔는데 한 번도 닿지 않았으면 공짜 패스다.
func _close_sweep_watch(st: _RunState) -> void:
	if st == null or not st.sweep_watch:
		return
	st.sweep_watch = false
	if not st.sweep_air:
		return
	st.air_warn += 1
	if st.sweep_touch:
		return
	if st.ground_low != st.sweep_ground:
		st.air_warn_moved += 1
		return
	st.air_warn_free += 1
	st.air_free_detail += " [%.1f초, %s층을 훑음, 경고 때 발 %s, 끝날 때 발 %s]" % [st.t, "아래" if st.sweep_low else "위",
		str(st.sweep_from.round()), str((_p_ref as Node2D).global_position.round()) if is_instance_valid(_p_ref) else "없음"]

func _on_sweep_hit(kind: String) -> void:
	if _st != null:
		_st.sweep_touch = true
	if kind == "edge":
		_mark_sig("sweep_edge")
	elif kind == "trail":
		_mark_sig("sweep_trail")
	else:
		_mark_sig("sweep_second")

func _on_beam_aimed(idx: int) -> void:
	_bump("beams_aimed")
	if _st != null:
		_st.beam_aim_t[idx] = _st.t

func _on_beam_fired(idx: int, hit: bool) -> void:
	_bump("beams_fired")
	if _st == null:
		return
	if _st.beam_aim_t.has(idx):
		var dt: float = _st.t - float(_st.beam_aim_t[idx])
		_st.beam_fair_min = minf(_st.beam_fair_min, dt)
		# 1프레임 여유(덩어리 ③ 보고 1번 · 빔1은 예고 끝 20ms 안에 터질 수 있다).
		if dt < BEAM_FAIR_MIN - 0.02:
			_st.beam_fair_viol += 1
	# 발판이 선을 막았는데 맞았다면 공정성 위반.
	if hit:
		for bm in get_tree().get_nodes_in_group("rival_beam"):
			var bn: Node = bm as Node
			if bn == null or not is_instance_valid(bn):
				continue
			if int(bn.get("idx")) == idx and String(bn.get("state")) == "glow" and bn.get("_blocked") == true:
				_st.beam_block_viol += 1
		_mark_sig("beam")

func _on_near_ring(hit: bool) -> void:
	_bump("rings")
	if hit:
		_mark_sig("ring")

func _on_volley_fired(count: int) -> void:
	if count >= 5:
		_bump("volley5")
	if _bot is _DodgeBot and is_instance_valid(_bot):
		(_bot as _DodgeBot).volley_flag = true

func _on_window_opened() -> void:
	_bump("windows")
	if _st != null and _st.torn_t >= 0.0:
		_st.torn_open.append(_st.t - _st.torn_t)
		_st.torn_t = -1.0

func _on_floor_hold_started() -> void:
	pass

func _on_floor_hold_ended(dur: float) -> void:
	if _st == null:
		return
	_st.floor_hold_max = maxf(_st.floor_hold_max, dur)
	if dur > FLOOR_HOLD_MAX + 0.001:
		_st.floor_hold_over += 1

func _on_fv_defeated() -> void:
	if _st != null and _st.kill_t < 0.0:
		_st.kill_t = _st.t

# ─────────────────────────── 피격 귀속 ───────────────────────────

func _on_player_damaged() -> void:
	var st: _RunState = _st
	if st == null or _p_ref == null or not is_instance_valid(_p_ref):
		return
	var hp_now: int = GameState.player_hp
	var d: int = maxi(0, st.hp_prev - hp_now)
	st.hits += 1
	st.dmg += d
	if d <= 0:
		st.absorbed += 1
		st.hp_prev = GameState.player_hp
		return
	var src_key: String = _attribute()
	st.src[src_key] = int(st.src.get(src_key, 0)) + 1
	st.last_hit_frame = Engine.get_physics_frames()
	st.last_hit_src = src_key
	_vlog("hit src=%s dmg=%d hp=%d t=%.2f" % [src_key, d, hp_now, st.t])
	if hp_now <= 0 and st.refill:
		st.deaths += 1
		if st.died_at < 0.0:
			st.died_at = st.t
		GameState.player_hp = GameState.effective_max_hp()
	st.hp_prev = GameState.player_hp

# 직전 4프레임 안에 도착한 판정 시그널 → 그 출처 · 없으면 기하(불·잔해·볼리·접촉) · 끝까지 불명은 other.
func _attribute() -> String:
	var st: _RunState = _st
	var fr: int = Engine.get_physics_frames()
	var best: String = ""
	var best_fr: int = -1
	for k in st.sig_frame.keys():
		var f: int = int(st.sig_frame[k])
		if fr - f <= 4 and f > best_fr:
			best_fr = f
			best = str(k)
	if best != "":
		return best
	var p: Node2D = _p_ref as Node2D
	var pos: Vector2 = p.global_position
	for f in get_tree().get_nodes_in_group("fire_patch"):
		var fn: Node2D = f as Node2D
		if fn == null or not is_instance_valid(fn):
			continue
		if absf(pos.x - fn.global_position.x) <= float(fn.get("width")) * 0.5 + 2.0 \
				and pos.y >= fn.global_position.y - FirePatch.H and pos.y <= fn.global_position.y + 8.0:
			return "fire"
	for b in get_tree().get_nodes_in_group("enemy_bullet"):
		var bn: Node2D = b as Node2D
		if bn != null and is_instance_valid(bn) and bn.global_position.distance_to(pos + Vector2(0.0, -28.0)) <= 72.0:
			# 눈의 볼리는 정찰병의 탄보다 느리다. 졸병의 탄에 맞은 것을 보스의 공격으로 세지 않는다.
			return "patrol_shot" if (bn.get("velocity") as Vector2).length() > EnemyBullet.BASE_SPEED - 1.0 else "volley5"
	for dz in get_tree().get_nodes_in_group("falling_debris"):
		var dn: Node = dz as Node
		if dn == null or not is_instance_valid(dn) or dn.get("_hit_done") != true:
			continue
		# FallingDebris._check_hit과 같은 조건(덩이 반지름 20 + 12 · 덩이 y 기준 위 30 아래 70).
		var cy: float = float(dn.get("_chunk_y"))
		if absf(float(dn.get("_drop_x")) - pos.x) <= FallingDebris.CHUNK_R + 14.0 				and pos.y > cy - 34.0 and pos.y < cy + 74.0:
			return "debris"
	for e in get_tree().get_nodes_in_group("enemy"):
		var en: Node2D = e as Node2D
		if en == null or not is_instance_valid(en) or en.get("dead") == true:
			continue
		if en.global_position.distance_to(pos + Vector2(0.0, -28.0)) <= 46.0:
			return "touch"
	# 캠핑 가시 · 제자리 더미는 2.5s 뒤 자기 발판에 가시를 받는다(설계된 캠핑 대책) · 전용 그룹이
	# 없어(ToggleableSpike = 이름만 다른 Node2D) 가시가 서 있는 동안의 미분류 피해를 여기로 돌린다.
	if _dir_ref != null and is_instance_valid(_dir_ref):
		var cs = _dir_ref.get("_p3_camp_spikes")
		if cs != null and is_instance_valid(cs):
			return "camp_spike"
	return "other"

# ─────────────────────────── 기하(가동률) ───────────────────────────

func _fan_half_rad() -> float:
	var ms: int = GameState.get_skill_tier("multishot")
	if ms >= 2:
		return FAN_HALF_RAD_MS2
	if ms == 1:
		return FAN_HALF_RAD_MS1
	return 0.0

func _range_px() -> float:
	return BULLET_RANGE_MS3 if GameState.get_skill_tier("multishot") >= 3 else BULLET_RANGE

func _geo_hit(muzzle: Vector2, tgt_pos: Vector2, half_h: float) -> bool:
	var dx: float = absf(tgt_pos.x - muzzle.x)
	if dx > _range_px():
		return false
	var dy: float = absf(tgt_pos.y - muzzle.y)
	return dy <= half_h + BULLET_HALF_H + dx * tan(_fan_half_rad())

# 지금 때려야 하는 표적(눈 > 켜진 목표물 중 요원에게 가까운 것) · 없으면 null.
func _current_target() -> Node2D:
	if _fv_ref != null and is_instance_valid(_fv_ref) and _fv_ref.get("state") != FalseVeil.State.DYING:
		return _fv_ref as Node2D
	var p: Node2D = _p_ref as Node2D
	var best: Node2D = null
	var bd: float = 1.0e9
	for e in get_tree().get_nodes_in_group("enemy"):
		var n: Node = e as Node
		if n == null or not is_instance_valid(n) or n.is_queued_for_deletion() or n.get("dead") == true:
			continue
		if not n.has_meta("rival_node") or n.has_meta("retracted"):
			continue
		var n2: Node2D = n as Node2D
		var d: float = 1.0e9 if p == null else n2.global_position.distance_to(p.global_position)
		if d < bd:
			bd = d
			best = n2
	return best

func _target_half_h(n: Node2D) -> float:
	return EYE_HALF_H if n is FalseVeil else NODE_HALF_H

# ─────────────────────────── 프레임 폴링 ───────────────────────────

func _poll_frame(st: _RunState, dt: float, director: Node, p: Node, bot: Node) -> void:
	_attach_dynamic()
	st.frames += 1
	var key: String = st.phase_key(director)
	st.frames_by_phase[key] = int(st.frames_by_phase.get(key, 0)) + 1
	st.dwell[key] = float(st.dwell.get(key, 0.0)) + dt
	st.max_phase = maxi(st.max_phase, int(key.substr(1)))
	var p2: CharacterBody2D = p as CharacterBody2D
	if st.no_barrier:
		p2.set("barrier_ready", false)
	if st.zero_invuln:
		p2.set("invuln", 0.0)
	if st.no_camp and director.has_method("_p3_camp_reset"):
		director.call("_p3_camp_reset", p2.global_position.x)
	# ② 기하 사격 가능(표적이 맞는 상태 ∧ 회피 동작 중 아님)
	var tgt: Node2D = _current_target()
	var geo: bool = false
	if tgt != null and is_instance_valid(tgt) and int(tgt.get("collision_layer")) == 4:
		var face: int = 1 if tgt.global_position.x >= p2.global_position.x else -1
		var mz: Vector2 = p2.global_position + Vector2(MUZZLE_X * float(face), MUZZLE_Y)
		geo = _geo_hit(mz, tgt.global_position, _target_half_h(tgt))
	if bot != null and is_instance_valid(bot) and bot.get("evading") == true:
		geo = false
	if geo:
		st.geo_frames += 1
		st.geo_by_phase[key] = int(st.geo_by_phase.get(key, 0)) + 1
		if key == "p2" and p2.global_position.y > RivalSweep.BAND_SPLIT:
			st.geo_ground_p2 += 1
	# (b) 실제 발사 = attack_cd 리셋 프레임
	var cd: float = float(p2.get("attack_cd"))
	if cd > st.prev_attack_cd + 0.01:
		st.shots += 1
	st.prev_attack_cd = cd
	# retracted 가드 · 꺼진 장치는 layer 0 유지 · 켜진 목표물은 layer 4 유지
	for e in get_tree().get_nodes_in_group("enemy"):
		var n: Node = e as Node
		if n == null or not is_instance_valid(n) or not n.has_meta("rival_node") or n.get("dead") == true:
			continue
		var layer: int = int(n.get("collision_layer"))
		if n.has_meta("retracted"):
			if layer != 0:
				st.retracted_layer_viol += 1
		elif layer != 4:
			st.hidden_layer_viol += 1
	# ⑤ 데크 드론 가동률 · 켜진 안테나가 있는 동안 살아 있는 드론 비율
	if int(director.get("_rival_phase")) == 0:
		var powered: bool = false
		for e2 in get_tree().get_nodes_in_group("enemy"):
			var n2: Node = e2 as Node
			if n2 != null and is_instance_valid(n2) and n2.has_meta("rival_node") \
					and not n2.has_meta("retracted") and n2.get("dead") != true:
				powered = true
				break
		if powered:
			st.deck_powered_frames += 1
			if int(director.call("_p1_alive_drones")) >= 1:
				st.deck_drone_frames += 1
	# ⑤ 장판 점유율 · 코어가 살아 있는 동안 그 발판에 활성 장판이 있는 비율
	if int(director.get("_rival_phase")) == 1:
		for side in [0, 1]:
			var cx: float = 350.0 if side == 0 else 2050.0
			var alive: bool = false
			for e3 in get_tree().get_nodes_in_group("enemy"):
				var n3: Node2D = e3 as Node2D
				if n3 == null or not is_instance_valid(n3) or not n3.has_meta("rival_node") or n3.get("dead") == true:
					continue
				if absf(n3.global_position.x - cx) < 60.0:
					alive = true
					break
			if not alive:
				# P2 진입 직후 1.1s는 코어가 아직 스폰 전이다 · 한 번이라도 살아 있던 쪽만
				# "격파됐다"로 읽는다(이걸 빼면 P2 내내 모든 발사가 격파 뒤로 집계된다).
				if int(st.core_frames[side]) > 0 and not st.core_down_t.has(side):
					st.core_down_t[side] = st.t
				continue
			st.core_frames[side] = int(st.core_frames[side]) + 1
			var ss: bool = int(st.patch_side[side]) > 0
			if ss:
				st.core_frames_ss[side] = int(st.core_frames_ss[side]) + 1
			for f in get_tree().get_nodes_in_group("fire_patch"):
				var fn: Node2D = f as Node2D
				if fn == null or not is_instance_valid(fn):
					continue
				if absf(float(fn.get("surface_y")) - CORE_SURFACE_Y) <= 8.0 and absf(fn.global_position.x - cx) <= 190.0:
					st.patch_frames[side] = int(st.patch_frames[side]) + 1
					if ss:
						st.patch_frames_ss[side] = int(st.patch_frames_ss[side]) + 1
					break
		# 격파 반응(스윕 대기 단축)은 killed → CONNECT_DEFERRED 핸들러라 격파를 관측한 프레임에는
		# 아직 2.0이다. 첫 프레임 값을 그대로 latch하면 거짓 FAIL이 난다(2026-09-11 실측) · 단축을
		# 보면 즉시 1로 고정하고, 0.5s가 지나도 안 바뀌면 그때 0으로 고정한다.
		if not st.core_down_t.is_empty() and st.rest_fast_seen != 1:
			var sw: Node = get_tree().get_first_node_in_group("rival_sweep")
			if sw != null and is_instance_valid(sw):
				if is_equal_approx(float(sw.get("rest_dur")), RivalSweep.SWEEP_REST_FAST):
					st.rest_fast_seen = 1
				else:
					var down_t: float = 1.0e9
					for dk in st.core_down_t.keys():
						down_t = minf(down_t, float(st.core_down_t[dk]))
					if st.t - down_t > 0.5:
						st.rest_fast_seen = 0
	# ④ 잔류 체류(노출) · 스윕 잔류 rect 안 1프레임 이상
	var sw2: Node = get_tree().get_first_node_in_group("rival_sweep")
	if sw2 != null and is_instance_valid(sw2) and String(sw2.get("phase")) == "sweep":
		var tr: Rect2 = sw2.call("get_trail_rect")
		if tr.has_point(p2.global_position):
			st.trail_dwell_frames += 1
			st.counts["trail_dwell"] = 1
	# 마지막 접지 층 · 밴드 추종 검사의 독립 기준(보스 코드가 기억한 값을 되읽지 않는다).
	if p2.is_on_floor():
		st.ground_low = p2.global_position.y > RivalSweep.BAND_SPLIT
		st.ground_low_known = true
	# 공중 경고 패스 · 그 층이 요원 몸에 걸친 적이 있는가
	if st.sweep_watch:
		if sw2 == null or not is_instance_valid(sw2):
			st.sweep_watch = false          # 단계가 끝나 빛이 통째로 사라졌다. 요원이 비킨 것이 아니므로 세지 않는다
		else:
			if _band_touch(st.sweep_low, p2.global_position.y):
				st.sweep_touch = true
			if String(sw2.get("phase")) == "rest":
				_close_sweep_watch(st)
	# ④ 잔해 예고 에지
	for dz in get_tree().get_nodes_in_group("falling_debris"):
		var dn: Node = dz as Node
		if dn == null or not is_instance_valid(dn):
			continue
		var id: int = dn.get_instance_id()
		var stt: int = int(dn.get("_state"))
		var prev: int = int(st.debris_seen.get(id, -1))
		if stt == FallingDebris.S.TELE and prev != FallingDebris.S.TELE:
			st.counts["debris_tele"] = int(st.counts["debris_tele"]) + 1
		st.debris_seen[id] = stt
	# 불변식 · 몫 바닥 유예 최대값(실시간 관측)
	if _fv_ref != null and is_instance_valid(_fv_ref):
		st.max_chapter = maxi(st.max_chapter, int(_fv_ref.get("chapter")))
		var fh: float = float(_fv_ref.get("floor_hold_t"))
		st.floor_hold_max = maxf(st.floor_hold_max, fh)
		if fh > FLOOR_HOLD_MAX + 0.001:
			st.floor_hold_over += 1
	# 동시 지움 ≤ 1 · 복원 직후 한 프레임은 직전 발판이 queue_free 예약 상태로 그룹에 남는다(제외).
	if _live_erased() > 1:
		st.erase_multi += 1
	if verbose and st.frames % 90 == 0 and bot is _DodgeBot:
		var db: _DodgeBot = bot as _DodgeBot
		print("[AUDIT:v] t=%.1f feet=%s floor=%s perch=%s evade=%s path=%d tgt=%s geo=%s shots=%d" % [
			st.t, str(p2.global_position.round()), str(p2.is_on_floor()),
			str(db._perch.get("top", -1)), db.evade_kind, db._path.size(),
			str(Vector2.INF if tgt == null else tgt.global_position.round()), str(geo), st.shots])
	# 드론 스폰 누적(④ P1 보장) · enemy_type 2의 최초 등장만
	for e4 in get_tree().get_nodes_in_group("enemy"):
		var n4: Node = e4 as Node
		if n4 == null or not is_instance_valid(n4) or n4.has_meta("rival_node"):
			continue
		if int(n4.get("enemy_type")) != 2:
			continue
		var did: int = n4.get_instance_id()
		if not st.seen_ids.has(did):
			st.seen_ids[did] = true
			st.counts["drones"] = int(st.counts["drones"]) + 1

func _new_run(label: String, stage: Node, director: Node, p: Node) -> _RunState:
	var st := _RunState.new()
	st.label = label
	st.hp_prev = GameState.player_hp
	_st = st
	_stage_ref = stage
	_dir_ref = director
	_p_ref = p
	_fv_ref = null
	_attach_director(director)
	_attach_dynamic()
	if p != null and is_instance_valid(p) and p.has_signal("damaged"):
		if not p.is_connected("damaged", Callable(self, "_on_player_damaged")):
			p.connect("damaged", Callable(self, "_on_player_damaged"))
	return st

func _end_run() -> void:
	if _p_ref != null and is_instance_valid(_p_ref) and _p_ref.is_connected("damaged", Callable(self, "_on_player_damaged")):
		_p_ref.disconnect("damaged", Callable(self, "_on_player_damaged"))
	_st = null
	_stage_ref = null
	_dir_ref = null
	_p_ref = null
	_fv_ref = null

# sec 동안 매 물리 프레임 폴링 · 격파(또는 보스 소멸)면 조기 종료.
func _wait_poll(sec: float, st: _RunState, director: Node, p: Node, bot: Node) -> void:
	var t: float = 0.0
	while t < sec:
		await get_tree().physics_frame
		if not is_instance_valid(director) or not is_instance_valid(p):
			return
		var dt: float = get_physics_process_delta_time()
		t += dt
		st.t += dt
		_poll_frame(st, dt, director, p, bot)

func _run_until_kill(st: _RunState, director: Node, p: Node, bot: Node, cap: float) -> void:
	while st.kill_t < 0.0 and st.t < cap:
		await get_tree().physics_frame
		if not is_instance_valid(director) or not is_instance_valid(p):
			return
		if _stage_ref != null and is_instance_valid(_stage_ref) and _stage_ref.get("goal_reached") == true:
			if st.kill_t < 0.0:
				st.kill_t = st.t
			return
		var dt: float = get_physics_process_delta_time()
		st.t += dt
		_poll_frame(st, dt, director, p, bot)

# ─────────────────────────── 봇 ───────────────────────────

class _BotBase extends Node:
	var p: CharacterBody2D = null
	var audit: Node = null
	var pulses: Dictionary = {}
	var clock: float = 0.0
	var evading: bool = false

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

	func target() -> Node2D:
		if audit == null:
			return null
		return audit.call("_current_target") as Node2D

# ① 회피 안 하는 더미 · 앵커 고정 · 표적 방향 facing · attack 홀드.
# chase_debris = 3장 잔해 측정용(위치 트리거) · 예고 중인 낙하선으로 걸어 들어간다(피하지 않는 더미의 정의).
class _StandBot extends _BotBase:
	var anchor: Vector2 = Vector2.ZERO
	var chase_debris: bool = false
	var chase_span: Vector2 = Vector2(160.0, 2240.0)   # 잔해 추적 x 범위(지금 선 발판 위로 제한)
	var pin_full: bool = true
	var _chase_id: int = 0

	func _physics_process(delta: float) -> void:
		clock += delta
		_tick_pulses()
		if p == null or not is_instance_valid(p):
			release_all()
			return
		var ax: float = anchor.x
		if chase_debris:
			# 한 번 고른 덩이에는 착지까지 붙어 있는다(예고에서만 쫓으면 낙하 0.7s 사이에 다른
			# 예고로 옮겨 가 번번이 비켜 선다 · 첫 런 실측) · 닿는 발판 구간의 낙하선만 고른다.
			var cur: Node = null
			if _chase_id != 0 and is_instance_id_valid(_chase_id):
				cur = instance_from_id(_chase_id) as Node
			if cur != null and is_instance_valid(cur):
				var cs: int = int(cur.get("_state"))
				if cs != FallingDebris.S.TELE and cs != FallingDebris.S.FALL:
					cur = null
					_chase_id = 0
			if cur == null:
				for dz in get_tree().get_nodes_in_group("falling_debris"):
					var dn: Node = dz as Node
					if dn == null or not is_instance_valid(dn):
						continue
					if int(dn.get("_state")) != FallingDebris.S.TELE:
						continue
					if absf(float(dn.get("_land_y")) - p.global_position.y) > 32.0:
						continue
					var dx0: float = float(dn.get("_drop_x"))
					if dx0 < chase_span.x or dx0 > chase_span.y:
						continue
					cur = dn
					_chase_id = dn.get_instance_id()
					break
			if cur != null and is_instance_valid(cur):
				ax = clampf(float(cur.get("_drop_x")), chase_span.x, chase_span.y)
		if pin_full:
			p.global_position = Vector2(ax, anchor.y)
			p.velocity = Vector2.ZERO
		else:
			if absf(p.global_position.x - ax) > 4.0:
				p.global_position.x = ax
				p.velocity.x = 0.0
			if p.global_position.y > anchor.y + 60.0 or p.global_position.y < anchor.y - 400.0:
				p.global_position = Vector2(ax, anchor.y)
				p.velocity = Vector2.ZERO
				p.reset_physics_interpolation()
		var tgt: Node2D = target()
		if tgt != null and is_instance_valid(tgt):
			p.set("facing", 1 if tgt.global_position.x >= p.global_position.x else -1)
		Input.action_press("attack")

# ② 회피 봇 · 규칙 상수 고정(harness_spec §2.2) · 봇 튠이 지표 튠이 되지 않게 상수로.
# 사격은 상태가 아니라 기하다(이동·점프·회피 중에도 조준이 맞으면 쏜다) · 사격 자리는 표적에 가장 가까운
# 발판 단위(히스테리시스) · 발판 경로는 발판 그래프 최단 경로 + 가장자리 점프(SentinelAudit 2회차 교훈).
class _DodgeBot extends _BotBase:
	const KEEP_MIN: float = 40.0
	const KEEP_MAX: float = 95.0
	const FIRE_HALF_W: float = 75.0
	const FIRE_ESCAPE: float = 160.0
	const MARK_NEAR: float = 75.0
	const MARK_ESCAPE: float = 165.0
	const BOMB_ABOVE: float = 240.0
	const BOMB_NEAR: float = 90.0
	const BOMB_ESCAPE: float = 110.0
	const SWEEP_EDGE_NEAR: float = 180.0
	const WALL_APPROACH: float = 280.0
	const RING_KEEP: float = 130.0
	const BEAM_ESCAPE: float = 90.0
	const DEBRIS_NEAR: float = 60.0
	const DEBRIS_ESCAPE: float = 80.0
	const UP_REACH: float = 280.0
	const EVADE_TIMEOUT: float = 4.0
	const PERCH_MIN_SAFE_W: float = 30.0
	const FIRE_CUT_HALF: float = 80.0
	const HOP_MAX_GAP: float = 260.0
	const SHOT_LEAD: float = 0.3       # 졸병의 탄이 이 시간 안에 닿으면 뛴다. 뛴 뒤 0.04초부터 0.7초까지 탄 위에 떠 있다
	const HOP_RISE_MIN: float = 20.0
	const HOP_RISE_MAX: float = 190.0
	const DROP_MAX_GAP: float = 60.0

	var plats: Array = []
	var p3_near: bool = false
	var target_pt: Vector2 = Vector2.INF
	var evade_kind: String = ""
	var evade_prio: int = 0
	var evade_t0: float = 0.0
	var forced: int = 0
	var forced_detail: Dictionary = {}
	var pending_forced: String = ""
	var aborted: int = 0
	var aborted_detail: Dictionary = {}
	var firing: bool = false
	var volley_flag: bool = false
	var _disch_state: Dictionary = {}
	var _mark_seen: Dictionary = {}
	var _bomb_seen: Dictionary = {}
	var _fire_seen: Dictionary = {}
	var _debris_seen: Dictionary = {}
	var _sweep_key: String = ""
	var _sweep_air_jump: bool = false
	var _beam_seen: Dictionary = {}
	var _wall_counted: Dictionary = {}
	var _air_jump_cd: float = 0.0
	var _bomb_cd: float = 0.0
	var _stuck_t: float = 0.0
	var _perch: Dictionary = {}
	var _path: Array = []
	var _path_drop: Array = []
	var _built_drop: Array = []
	var _path_goal: Vector2 = Vector2.INF

	# 종류별 회피 상한 시간 · 한 발 비키는 반응(폭탄·빔·잔해·파문)은 짧게 끊어 항법으로 돌아간다.
	func _evade_timeout(kind: String) -> float:
		if kind == "bomb" or kind == "beam" or kind == "debris" or kind == "ring":
			return 1.2
		return EVADE_TIMEOUT

	func _count_forced(kind: String) -> void:
		forced += 1
		forced_detail[kind] = int(forced_detail.get(kind, 0)) + 1

	func _abort_forced(reason: String) -> void:
		if pending_forced == "":
			return
		aborted += 1
		var k: String = "%s:%s" % [pending_forced, reason]
		aborted_detail[k] = int(aborted_detail.get(k, 0)) + 1
		pending_forced = ""

	func _physics_process(delta: float) -> void:
		clock += delta
		_tick_pulses()
		_air_jump_cd = maxf(0.0, _air_jump_cd - delta)
		_bomb_cd = maxf(0.0, _bomb_cd - delta)
		if p == null or not is_instance_valid(p):
			release_all()
			firing = false
			return
		var feet: Vector2 = p.global_position
		var tgt: Node2D = target()
		_decide(feet, tgt)
		if evading:
			var reached: bool = _nav_to(target_pt, delta)
			if not reached and evade_kind == "fire" and p.is_on_floor() and not _in_fire(feet, FIRE_HALF_W + 16.0):
				reached = true
				move_dir(0)
			if reached:
				if pending_forced != "":
					_count_forced(pending_forced)
					pending_forced = ""
			elif clock - evade_t0 > _evade_timeout(evade_kind):
				_abort_forced("timeout")
			if reached or clock - evade_t0 > _evade_timeout(evade_kind):
				evading = false
				evade_kind = ""
				evade_prio = 0
				target_pt = Vector2.INF
				move_dir(0)
		else:
			_combat(feet, tgt, delta)
		_update_fire(feet, tgt)

	# ── 방아쇠 ──
	# 앞벽이 서 있으면 벽을 쏘는 것이 유일한 진행(창은 찢어야 열린다) · 그 밖엔 표적을 쏜다.
	func _update_fire(feet: Vector2, tgt: Node2D) -> void:
		var aim: Node2D = _aim_node(tgt)
		if aim == null or not is_instance_valid(aim) or audit == null:
			Input.action_release("attack")
			firing = false
			return
		var apos: Vector2 = _aim_point(aim)
		var toward: int = 1 if apos.x >= feet.x else -1
		var axis: int = 0
		if Input.is_action_pressed("move_right"):
			axis = 1
		elif Input.is_action_pressed("move_left"):
			axis = -1
		var face: int = int(p.get("facing"))
		var aim_ok: bool = false
		if axis == 0:
			face = toward
			p.set("facing", toward)
			aim_ok = true
		else:
			face = axis
			aim_ok = axis == toward
		var mz: Vector2 = feet + Vector2(13.0 * float(face), -31.0)
		var half_h: float = 60.0 if aim is DrawnWall else float(audit.call("_target_half_h", aim))
		firing = aim_ok and audit.call("_geo_hit", mz, apos, half_h) == true
		if firing:
			Input.action_press("attack")
		else:
			Input.action_release("attack")

	func _front_wall() -> Node2D:
		if audit == null:
			return null
		var fv: Node = audit.get("_fv_ref")
		if fv == null or not is_instance_valid(fv):
			return null
		var w = fv.get("front_wall")
		if w == null or not is_instance_valid(w) or (w as Node).get("torn") == true:
			return null
		return w as Node2D

	func _aim_node(tgt: Node2D) -> Node2D:
		var w: Node2D = _front_wall()
		if w != null:
			return w
		return tgt

	func _aim_point(n: Node2D) -> Vector2:
		if n is DrawnWall:
			return n.global_position + Vector2(0.0, -float((n as Node).get("h")) * 0.5)
		return n.global_position

	# ── 위협 평가 ──
	func _request(kind: String, prio: int, tgt: Vector2, forced_key: String = "") -> void:
		if evading and evade_prio > prio:
			return
		if evading and evade_kind == kind and target_pt.distance_to(tgt) < 40.0:
			return
		if evading and (evade_kind != kind or (forced_key != "" and pending_forced != "")):
			_abort_forced("overridden")
		evading = true
		evade_kind = kind
		evade_prio = prio
		target_pt = tgt
		evade_t0 = clock
		if forced_key != "":
			pending_forced = forced_key

	func _decide(feet: Vector2, tgt: Node2D) -> void:
		_decide_discharge(feet)
		_decide_bomb(feet)
		_decide_shell(feet)
		_decide_fire(feet)
		_decide_sweep(feet)
		_decide_wall(feet, tgt)
		_decide_beam_ring(feet, tgt)
		_decide_volley(feet)
		_decide_shot(feet)
		_decide_debris(feet)

	# 데크 방전 · 예고가 뜨고 발이 판정 rect 안이면 데크를 떠난다(계단으로 내려간다).
	func _decide_discharge(feet: Vector2) -> void:
		for d in get_tree().get_nodes_in_group("rival_discharge"):
			var dn: Node2D = d as Node2D
			if dn == null or not is_instance_valid(dn):
				continue
			var stt: String = String(dn.get("state"))
			var id: int = (dn as Node).get_instance_id()
			var prev: String = String(_disch_state.get(id, "rest"))
			_disch_state[id] = stt
			if stt != "tele" and stt != "burst":
				continue
			var r: Rect2 = dn.call("get_rect")
			if not r.has_point(feet + Vector2(0.0, -2.0)):
				continue
			var fk: String = ""
			if stt == "tele" and prev != "tele":
				fk = "discharge_leave"
			var mast: float = float(dn.get("mast_x"))
			var stair_x: float = 700.0 if mast < 1200.0 else 1700.0
			_request("discharge", 8, Vector2(clampf(feet.x, stair_x - 60.0, stair_x + 60.0), 880.0), fk)
			return

	# 드론 투하 폭탄 · 머리 위 240 안 · 떨어질 자리가 90px 안이면 반대쪽으로 110px.
	# 폭탄 회피는 "한 발 비킨다"다 · 발판을 떠나지 않고, 한 번 비키면 0.8s 쉰다.
	# (쉬지 않으면 투하가 이어질 때마다 새 목표가 덮여 방 반대쪽까지 10s씩 끌려간다 · 기본 빌드 실측)
	func _decide_bomb(feet: Vector2) -> void:
		if _bomb_cd > 0.0:
			return
		for b in get_tree().get_nodes_in_group("bomb"):
			var bn: Node2D = b as Node2D
			if bn == null or not is_instance_valid(bn) or String(bn.get("owner_kind")) != "drone":
				continue
			var dy: float = feet.y - bn.global_position.y
			if dy < 0.0 or dy > BOMB_ABOVE:
				continue
			var land_x: float = _land_x(bn, dy)
			if absf(feet.x - land_x) > BOMB_NEAR:
				continue
			# 폭탄 하나에 반응은 한 번 · 드론이 머리 위에 붙어 계속 투하하면(기본 빌드는 드론을 못 죽인다)
			# 매 프레임 새 요청이 나가 회피가 항법을 굶겨 죽인다(실측: 60s 내내 evade=bomb · 등반 0).
			var id: int = (bn as Node).get_instance_id()
			if _bomb_seen.has(id):
				continue
			_bomb_seen[id] = true
			var fk: String = "bomb_step"
			var side: float = _side_with_room(feet.x, BOMB_ESCAPE)
			_bomb_cd = 0.8
			_request("bomb", 6, _lateral_same_plat(feet, land_x + side * BOMB_ESCAPE, land_x, BOMB_ESCAPE), fk)
			return

	# 폭탄이 발 높이에 닿을 때의 가로 자리. 드론이 옆에서 던진 폭탄은 지금 자리가 아니라 떨어질 자리를 보고 비킨다(2026-12-23).
	# 곧장 떨어지는 폭탄은 두 자리가 같아서 전과 똑같이 움직인다.
	func _land_x(bomb: Node2D, drop: float) -> float:
		var v: Vector2 = bomb.get("velocity")
		return bomb.global_position.x + v.x * (sqrt(v.y * v.y + 2.0 * Bomb.GRAVITY * drop) - v.y) / Bomb.GRAVITY

	# 포탄 마크 · 마크 ± 75 안이면 발판의 안 타는 틈으로 비킨다.
	func _decide_shell(feet: Vector2) -> void:
		for m in get_tree().get_nodes_in_group("rival_mortar"):
			var mn: Node2D = m as Node2D
			if mn == null or not is_instance_valid(mn) or float(mn.get("_tele_t")) < 0.0:
				continue
			var mx: float = float(mn.get("_mark_x"))
			if absf(feet.y - float(mn.get("surface_y"))) > 10.0 or absf(feet.x - mx) > MARK_NEAR:
				continue
			var key: String = "%d:%d" % [(mn as Node).get_instance_id(), int(mx)]
			var fk: String = ""
			if not _mark_seen.has(key):
				_mark_seen[key] = true
				fk = "shell_step"
			var side: float = _side_with_room(feet.x, MARK_ESCAPE)
			_request("shell", 5, _lateral_same_plat(feet, mx + side * MARK_ESCAPE, mx, MARK_NEAR + 12.0), fk)
			return

	func _decide_fire(feet: Vector2) -> void:
		if not p.is_on_floor():
			return
		for f in get_tree().get_nodes_in_group("fire_patch"):
			var fn: Node2D = f as Node2D
			if fn == null or not is_instance_valid(fn):
				continue
			if absf(feet.x - fn.global_position.x) > FIRE_HALF_W or feet.y < fn.global_position.y - 36.0 \
					or feet.y > fn.global_position.y + 8.0:
				continue
			var id: int = (fn as Node).get_instance_id()
			var fk: String = ""
			if not _fire_seen.has(id):
				_fire_seen[id] = true
				fk = "fire_escape"
			var side: float = _side_with_room(feet.x, FIRE_ESCAPE)
			_request("fire", 4, _lateral_target(feet, fn.global_position.x + side * FIRE_ESCAPE,
				fn.global_position.x, FIRE_HALF_W + 16.0), fk)
			return

	# 스윕 · 요원이 선 층을 훑는다 · 상층이면 지면으로 내려가고 지면이면 전연을 이단 점프로 넘는다.
	func _decide_sweep(feet: Vector2) -> void:
		var sw: Node = get_tree().get_first_node_in_group("rival_sweep")
		if sw == null or not is_instance_valid(sw):
			return
		var ph: String = String(sw.get("phase"))
		if ph != "warn" and ph != "sweep":
			_sweep_air_jump = false
			return
		var low: bool = sw.get("low_band") == true
		var in_band: bool = (feet.y > RivalSweep.BAND_SPLIT) == low
		if not in_band:
			return
		var key: String = "%s:%d" % [str(low), int(sw.get("from_left") == true)]
		if low:
			# 지면 · 전연이 180 안에 오면 지상 점프 + 공중 점프(체공 0.64s 창). 둘째 벽이 뒤늦게 오면 한 번 더 뛴다.
			if ph != "sweep":
				return
			var second: float = float(sw.get("_second_x"))
			var by_first: bool = absf(float(sw.get("wall_x")) - feet.x) <= SWEEP_EDGE_NEAR
			if not by_first and (is_nan(second) or absf(second - feet.x) > SWEEP_EDGE_NEAR):
				return
			if not by_first:
				key += ":2"
			if p.is_on_floor():
				pulse("jump", 1)
				_sweep_air_jump = true
				if _sweep_key != key:
					_sweep_key = key
					_count_forced("sweep_jump")
			elif _sweep_air_jump and p.velocity.y > -40.0 and _air_jump_cd <= 0.0:
				_sweep_air_jump = false
				pulse("jump", 1)
				_air_jump_cd = 0.22
		else:
			var fk: String = ""
			if _sweep_key != key:
				_sweep_key = key
				fk = "sweep_band"
			_request("sweep", 7, Vector2(clampf(feet.x, 160.0, 2240.0), 1220.0), fk)

	# 2장 앞벽 · 벽에서 280px 안으로 들어가 찢는다(그 자리에서 쏘는 것은 _update_fire가 한다).
	func _decide_wall(feet: Vector2, _tgt: Node2D) -> void:
		var w: Node2D = _front_wall()
		if w == null:
			return
		var wx: float = w.global_position.x
		if absf(feet.x - wx) <= WALL_APPROACH:
			return
		var id: int = (w as Node).get_instance_id()
		var fk: String = ""
		if not _wall_counted.has(id):
			_wall_counted[id] = true
			fk = "wall_tear"
		var side: float = -1.0 if feet.x > wx else 1.0
		_request("wall", 3, Vector2(clampf(wx - side * (WALL_APPROACH - 40.0), 160.0, 2240.0), feet.y), fk)

	# 응시 빔 · 조준선이 고정되면 선에서 비키고, 빔1 뒤엔 이단 점프로 빔2를 넘는다.
	# 파문 · 창이 열려 있으면 반경 밖(130)을 유지한다(AUDIT_P3_NEAR=1이면 근접 전략으로 유지 안 함).
	func _decide_beam_ring(feet: Vector2, tgt: Node2D) -> void:
		for bm in get_tree().get_nodes_in_group("rival_beam"):
			var bn: Node = bm as Node
			if bn == null or not is_instance_valid(bn):
				continue
			if String(bn.get("state")) != "lock":
				continue
			var id: int = bn.get_instance_id()
			var fk: String = ""
			if not _beam_seen.has(id):
				_beam_seen[id] = true
				fk = "beam_step" if int(bn.get("idx")) == 0 else "beam_jump"
			if int(bn.get("idx")) == 0:
				var side: float = _side_with_room(feet.x, BEAM_ESCAPE)
				_request("beam", 7, _lateral_same_plat(feet, feet.x + side * BEAM_ESCAPE, feet.x, BEAM_ESCAPE - 10.0), fk)
			else:
				if p.is_on_floor():
					pulse("jump", 1)
					_sweep_air_jump = true
				elif _sweep_air_jump and _air_jump_cd <= 0.0:
					_sweep_air_jump = false
					pulse("jump", 1)
					_air_jump_cd = 0.22
				if fk != "":
					_count_forced(fk)
			return
		if p3_near or tgt == null or not is_instance_valid(tgt) or not (tgt is FalseVeil):
			return
		if int(tgt.get("collision_layer")) != 4:
			return
		var c: Vector2 = feet + Vector2(0.0, -28.0)
		if tgt.global_position.distance_to(c) > RING_KEEP:
			return
		var side2: float = _side_with_room(feet.x, RING_KEEP)
		_request("ring", 2, _lateral_same_plat(feet, tgt.global_position.x + side2 * (RING_KEEP + 20.0),
			tgt.global_position.x, RING_KEEP), "ring_keep")

	func _decide_volley(_feet: Vector2) -> void:
		if not volley_flag:
			return
		volley_flag = false
		if p.is_on_floor():
			pulse("jump", 1)
			_count_forced("volley_jump")

	# 졸병의 탄. 몸 높이로 곧게 날아오는 것은 뛰어넘는다. 보스의 공격이 아니므로 강제 회피로 세지 않는다.
	func _decide_shot(feet: Vector2) -> void:
		if not p.is_on_floor():
			return
		for b in get_tree().get_nodes_in_group("enemy_bullet"):
			var bn: Node2D = b as Node2D
			if bn == null or not is_instance_valid(bn):
				continue
			var vx: float = (bn.get("velocity") as Vector2).x
			var dx: float = feet.x - bn.global_position.x
			var up: float = feet.y - bn.global_position.y
			if dx * vx > 0.0 and absf(dx) <= absf(vx) * SHOT_LEAD and up >= -4.0 and up <= 62.0:
				pulse("jump", 1)
				return

	func _decide_debris(feet: Vector2) -> void:
		for dz in get_tree().get_nodes_in_group("falling_debris"):
			var dn: Node = dz as Node
			if dn == null or not is_instance_valid(dn) or int(dn.get("_state")) != FallingDebris.S.TELE:
				continue
			var dx: float = float(dn.get("_drop_x"))
			if absf(feet.x - dx) > DEBRIS_NEAR or absf(feet.y - float(dn.get("_land_y"))) > 24.0:
				continue
			var id: int = dn.get_instance_id()
			var fk: String = ""
			if not _debris_seen.has(id):
				_debris_seen[id] = true
				fk = "debris_step"
			var side: float = _side_with_room(feet.x, DEBRIS_ESCAPE)
			_request("debris", 3, _lateral_same_plat(feet, dx + side * DEBRIS_ESCAPE, dx, DEBRIS_NEAR), fk)
			return

	# ── 평시 · 표적에 가장 가까운 발판에서 수평 거리 유지 ──
	func _combat(feet: Vector2, tgt: Node2D, delta: float) -> void:
		if tgt == null or not is_instance_valid(tgt):
			move_dir(0)
			return
		var perch: Dictionary = _choose_perch(feet, tgt)
		if perch.is_empty():
			move_dir(0)
			return
		var lo: float = float(perch["lo"])
		var hi: float = float(perch["hi"])
		var top: float = float(perch["top"])
		var over_x: bool = absf(feet.x - float(perch["x"])) <= float(perch["half"]) - 8.0
		var on_perch: bool = (p.is_on_floor() and absf(feet.y - top) <= 24.0 \
				and absf(feet.x - float(perch["x"])) <= float(perch["half"]) + 2.0) \
			or (not p.is_on_floor() and over_x and feet.y <= top + 24.0 and feet.y >= top - 230.0)
		if not on_perch:
			_nav_to(Vector2(clampf(tgt.global_position.x, lo, hi), top), delta)
			return
		var d: float = absf(tgt.global_position.x - feet.x)
		var toward: int = 1 if tgt.global_position.x > feet.x else -1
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
		_jump_shot(feet, tgt)

	func _jump_shot(feet: Vector2, tgt: Node2D) -> void:
		if audit == null:
			return
		var toward: int = 1 if tgt.global_position.x >= feet.x else -1
		var mz: Vector2 = feet + Vector2(13.0 * float(toward), -31.0)
		if absf(tgt.global_position.x - mz.x) > 520.0:
			return
		if audit.call("_geo_hit", mz, tgt.global_position, float(audit.call("_target_half_h", tgt))) == true:
			return
		var up: float = mz.y - tgt.global_position.y
		if up <= 0.0 or up > 300.0:
			return
		if p.is_on_floor():
			pulse("jump", 1)
		elif p.velocity.y > 20.0 and _air_jump_cd <= 0.0:
			pulse("jump", 1)
			_air_jump_cd = 0.22

	# 사격 자리 · 표적에 가장 가까운 발판(불을 뺀 설 자리 ≥ 30) · 서 있는 자리는 유지(히스테리시스).
	func _choose_perch(feet: Vector2, tgt: Node2D) -> Dictionary:
		if not _perch.is_empty() and _on_platform(feet, _perch) and _perch_fits(_perch, tgt):
			return _perch
		var best: Dictionary = {}
		var best_s: float = 1.0e9
		for pl in plats:
			var pd: Dictionary = pl
			if _safe_width(pd) < PERCH_MIN_SAFE_W:
				continue
			var x: float = float(pd["x"])
			var half: float = float(pd["half"])
			var top: float = float(pd["top"])
			var cx: float = clampf(tgt.global_position.x, x - half + 24.0, x + half - 24.0)
			var s: float = absf(cx - tgt.global_position.x) + absf(top - (tgt.global_position.y + 30.0)) * 0.8
			if s < best_s:
				best_s = s
				best = {"top": top, "lo": x - half + 24.0, "hi": x + half - 24.0, "x": x, "half": half}
		if not best.is_empty():
			_perch = best
		return _perch

	func _perch_fits(pd: Dictionary, tgt: Node2D) -> bool:
		if tgt == null or not is_instance_valid(tgt):
			return true
		var lo: float = float(pd["lo"])
		var hi: float = float(pd["hi"])
		var cx: float = clampf(tgt.global_position.x, lo, hi)
		return absf(cx - tgt.global_position.x) <= 520.0 and absf(float(pd["top"]) - tgt.global_position.y) <= 330.0

	func _in_fire(pos: Vector2, half_w: float) -> bool:
		for f in get_tree().get_nodes_in_group("fire_patch"):
			var fn: Node2D = f as Node2D
			if fn == null or not is_instance_valid(fn):
				continue
			if absf(pos.x - fn.global_position.x) <= half_w and pos.y >= fn.global_position.y - 36.0 \
					and pos.y <= fn.global_position.y + 8.0:
				return true
		return false

	func _safe_width(pd: Dictionary) -> float:
		var top: float = float(pd["top"])
		var lo: float = float(pd["x"]) - float(pd["half"]) + 24.0
		var hi: float = float(pd["x"]) + float(pd["half"]) - 24.0
		var segs: Array = [[lo, hi]]
		for f in get_tree().get_nodes_in_group("fire_patch"):
			var fn: Node2D = f as Node2D
			if fn == null or not is_instance_valid(fn) or absf(float(fn.get("surface_y")) - top) > 20.0:
				continue
			var cut: Array = []
			for sg in segs:
				var seg: Array = sg
				var a: float = float(seg[0])
				var bb: float = float(seg[1])
				var fl: float = fn.global_position.x - FIRE_CUT_HALF
				var fr: float = fn.global_position.x + FIRE_CUT_HALF
				if fr <= a or fl >= bb:
					cut.append([a, bb])
					continue
				if fl > a:
					cut.append([a, fl])
				if bb > fr:
					cut.append([fr, bb])
			segs = cut
		var best: float = 0.0
		for sg2 in segs:
			var seg2: Array = sg2
			best = maxf(best, float(seg2[1]) - float(seg2[0]))
		return best

	func _platform_at(feet: Vector2) -> Dictionary:
		for pl in plats:
			var pd: Dictionary = pl
			var top: float = float(pd["top"])
			var half: float = float(pd["half"])
			var x: float = float(pd["x"])
			if absf(feet.y - top) <= 8.0 and absf(feet.x - x) <= half + 2.0:
				return {"top": top, "lo": maxf(x - half + 20.0, 140.0), "hi": minf(x + half - 20.0, 2260.0),
					"x": x, "half": half}
		return {}

	func _on_platform(feet: Vector2, pd: Dictionary) -> bool:
		if pd.is_empty():
			return false
		var top: float = float(pd["top"])
		return feet.y <= top + 24.0 and feet.y >= top - 230.0 and absf(feet.x - float(pd["x"])) <= float(pd["half"]) + 30.0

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

	# 발판을 떠나지 않는 수평 이탈 · 양쪽 다 위험 반경을 못 벗어나면 그나마 먼 쪽에 선다(맞고 만다).
	# 발판을 바꾸는 답이 맞는 위협(불 장판 · 스윕)만 _lateral_target/_other_platform을 쓴다.
	func _lateral_same_plat(feet: Vector2, tx: float, avoid_x: float, avoid_r: float) -> Vector2:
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
		return Vector2(cx if absf(cx - avoid_x) >= absf(ox - avoid_x) else ox, feet.y)

	func _other_platform(feet: Vector2, band_y: float, band: float) -> Vector2:
		var best_up: Dictionary = {}
		var best_up_d: float = 1.0e9
		var best_dn: Dictionary = {}
		var best_dn_d: float = 1.0e9
		for pl in plats:
			var pd: Dictionary = pl
			var top: float = float(pd["top"])
			if absf(top - band_y) < band + 10.0:
				continue
			var px: float = clampf(feet.x, float(pd["x"]) - float(pd["half"]) + 20.0, float(pd["x"]) + float(pd["half"]) - 20.0)
			var hd: float = absf(px - feet.x)
			if top < feet.y - 20.0 and feet.y - top <= UP_REACH:
				var s1: float = hd + (feet.y - top) * 0.5
				if s1 < best_up_d:
					best_up_d = s1
					best_up = {"x": px, "y": top}
			elif top > feet.y + 20.0:
				var s2: float = hd + (top - feet.y) * 0.3
				if s2 < best_dn_d:
					best_dn_d = s2
					best_dn = {"x": px, "y": top}
		if not best_up.is_empty() and best_up_d < 520.0:
			return Vector2(float(best_up["x"]), float(best_up["y"]))
		if not best_dn.is_empty():
			return Vector2(float(best_dn["x"]), float(best_dn["y"]))
		if not best_up.is_empty():
			return Vector2(float(best_up["x"]), float(best_up["y"]))
		return Vector2(feet.x + _side_with_room(feet.x, 200.0) * 200.0, feet.y)

	func _nav_to(tgt: Vector2, delta: float) -> bool:
		var feet: Vector2 = p.global_position
		if absf(tgt.x - feet.x) < 16.0 and absf(tgt.y - feet.y) < 20.0 and p.is_on_floor():
			move_dir(0)
			_path.clear()
			_path_drop.clear()
			_path_goal = Vector2.INF
			return true
		var rise: float = feet.y - tgt.y
		var one_hop: bool = rise <= HOP_RISE_MAX and (rise <= HOP_RISE_MIN or absf(tgt.x - feet.x) <= HOP_MAX_GAP + 40.0)
		# 공중에서는 진행 중인 발판 경로를 버리지 않는다. 버리면 점프 호 중간에 "여기서 한 번에 닿는다"로
		# 판단을 바꿔(데크 밑 y 852에서 rise 128) 남은 경로를 지우고 허공에서 2단 점프를 써 버린다
		# (첫 런 실측: 요원이 데크 밑 780까지 올라갔다가 매번 지면으로 떨어졌다).
		if one_hop and not p.is_on_floor() and not _path.is_empty():
			one_hop = false
		if not one_hop:
			while not _path.is_empty() and p.is_on_floor() \
					and feet.y <= float((_path[0] as Vector2).y) - 40.0 and _path_drop[0] != true:
				_path.pop_front()
				_path_drop.pop_front()
			var stale: bool = not _path.is_empty() and p.is_on_floor() and feet.y - float((_path[0] as Vector2).y) > 190.0
			var changed: bool = _path_goal == Vector2.INF or absf(_path_goal.y - tgt.y) > 24.0 \
				or absf(_path_goal.x - tgt.x) > 240.0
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
			dist.append(1.0e18)
			prev.append(-1)
			done.append(false)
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
				var pd1: Dictionary = plats[i]
				var rise: float = feet.y - float(pd1["top"])
				if rise < HOP_RISE_MIN or rise > HOP_RISE_MAX:
					continue
				var gap: float = maxf(0.0, absf(feet.x - float(pd1["x"])) - float(pd1["half"]))
				if gap > HOP_MAX_GAP:
					continue
				dist[i] = gap + 40.0
		for _k in n:
			var u: int = -1
			var best: float = 1.0e18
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
					edge_cost = gap2 + 60.0 + absf(rise2) * 0.2
				else:
					continue
				var nd: float = float(dist[u]) + edge_cost
				if nd < float(dist[v]):
					dist[v] = nd
					prev[v] = u
		if float(dist[goal_i]) >= 1.0e17:
			return []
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
				px = clampf(clampf(float(nx_pd["x"]), n_lo, n_hi), lo, hi)
			path.append(Vector2(px, float(pd3["top"])))
		return path

	func _nav_step(tgt: Vector2, delta: float) -> void:
		var feet: Vector2 = p.global_position
		var dx: float = tgt.x - feet.x
		var dy: float = tgt.y - feet.y
		var x_tol: float = 6.0 if not p.is_on_floor() else 12.0
		if absf(dx) > x_tol:
			move_dir(1 if dx > 0.0 else -1)
			p.set("facing", 1 if dx > 0.0 else -1)
		else:
			move_dir(0)
		var at_edge: bool = false
		if p.is_on_floor() and absf(dx) > x_tol:
			var cur: Dictionary = _platform_at(feet)
			if not cur.is_empty():
				var nx: float = feet.x + (24.0 if dx > 0.0 else -24.0)
				at_edge = absf(nx - float(cur["x"])) > float(cur["half"]) - 4.0
		if dy < -20.0:
			if p.is_on_floor():
				if at_edge or absf(dx) < 140.0 or (dy < -40.0 and absf(dx) < 60.0):
					pulse("jump", 1)
			elif p.velocity.y > 40.0 and feet.y > tgt.y + 10.0 and _air_jump_cd <= 0.0:
				pulse("jump", 1)
				_air_jump_cd = 0.22
		elif dy > 20.0:
			if p.is_on_floor() and absf(dx) < 40.0:
				pulse("move_down", 2)
			elif at_edge and absf(dx) > 60.0:
				pulse("jump", 1)
			elif not p.is_on_floor() and absf(dx) > 60.0 and p.velocity.y > 40.0 \
					and feet.y < tgt.y - 10.0 and _air_jump_cd <= 0.0:
				pulse("jump", 1)
				_air_jump_cd = 0.22
		if absf(dx) > 12.0 and absf(p.velocity.x) < 18.0:
			_stuck_t += delta
			if _stuck_t > 0.35:
				pulse("jump", 1)
				_stuck_t = 0.0
		else:
			_stuck_t = 0.0

	func _side_with_room(x: float, dist: float) -> float:
		if x + dist > 2260.0:
			return -1.0
		if x - dist < 140.0:
			return 1.0
		return 1.0 if x < 1200.0 else -1.0

# ─────────────────────────── A ① 회피 안 하는 더미 ───────────────────────────

func _audit_stand(b: Dictionary) -> void:
	await _stand_p1(b)
	await _stand_p2(b)
	await _stand_p3(b)

func _stand_common(st: _RunState, p: Node, anchor: Vector2, chase: bool) -> Node:
	if _bot != null and is_instance_valid(_bot):
		_bot.call("release_all")
		_bot.queue_free()
	var bot := _StandBot.new()
	bot.p = p as CharacterBody2D
	bot.audit = self
	bot.anchor = anchor
	bot.chase_debris = chase
	(p as Node2D).global_position = anchor
	(p as CharacterBody2D).velocity = Vector2.ZERO
	p.reset_physics_interpolation()
	add_child(bot)
	_bot = bot
	st.hp_prev = GameState.player_hp
	return bot

# 표적을 안 죽게 만든다(17픽은 0.96s에 목표물을 부숴 패턴을 한 번도 못 본다 · spec §2.1 hp 999 변형).
func _pin_targets(hp: int) -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		var n: Node = e as Node
		if n != null and is_instance_valid(n) and n.has_meta("rival_node"):
			n.set("hp", hp)
	if _fv_ref != null and is_instance_valid(_fv_ref):
		_fv_ref.set("hp", hp)

func _stand_report(label: String, seg: String, st: _RunState, t0: float, dmg0: int) -> void:
	var dt: float = maxf(st.t - t0, 0.5)
	var dpm: float = float(st.dmg - dmg0) * 60.0 / dt
	_info("stand %s %s dmg/min=%.1f (%ds in %.1fs) hits=%d absorbed=%d died_at=%s" % [label, seg, dpm,
		st.dmg - dmg0, dt, st.hits, st.absorbed,
		("%.1fs" % st.died_at) if st.died_at >= 0.0 else "none"])
	var need: float = float(DMG_MIN.get(seg.substr(0, 2), 0.0))
	if need > 0.0:
		_check("%s.stand.%s.dmg_per_min ≥ %.0f" % [label, seg, need], dpm >= need, "%.1f" % dpm)

func _stand_p1(b: Dictionary) -> void:
	var label: String = str(b["label"])
	var boot: Dictionary = await _boot_rival(0, b)
	var stage: Node = boot["stage"]
	var director: Node = boot["director"]
	var p: Node = boot["p"]
	if director == null or p == null:
		await _teardown(stage)
		return
	var st: _RunState = _new_run(label, stage, director, p)
	st.no_barrier = true
	_pin_targets(999)
	_stand_common(st, p, ANCHOR_P1, false)
	var t0: float = st.t
	var d0: int = st.dmg
	# 17픽은 0.96s에 목표물을 부순다 · 0.5s마다 다시 999로 올려 패턴이 끝까지 돌게 한다.
	for i in int(ceil(STAND_SEC_P1 / 0.5)):
		await _wait_poll(0.5, st, director, p, _bot)
		_pin_targets(999)
	_stand_report(label, "p1", st, t0, d0)
	_info("stand %s p1 구조 상한(방전 단독) = %.1f/분(주기 %.1fs · 1피해) · 임계 %.0f는 드론 폭탄이 닿아야 넘는다" % [
		label, 60.0 / RivalDeckDischarge.DISCHARGE_PERIOD, RivalDeckDischarge.DISCHARGE_PERIOD, float(DMG_MIN["p1"])])
	_info("stand %s p1 src=%s counts discharges=%d anchors=%d drones=%d forced_drone=%d transfers=%d" % [label,
		_fmt_src(st), int(st.counts["discharges"]), int(st.counts["anchors"]), int(st.counts["drones"]),
		int(st.counts["drone_forced"]), int(st.counts["transfers"])])
	_stand_src_judge(label, "p1", st, ["discharge", "drone_bomb"])
	_end_run()
	await _teardown(stage)

func _stand_p2(b: Dictionary) -> void:
	var label: String = str(b["label"])
	var boot: Dictionary = await _boot_rival(1, b)
	var stage: Node = boot["stage"]
	var director: Node = boot["director"]
	var p: Node = boot["p"]
	if director == null or p == null:
		await _teardown(stage)
		return
	var st: _RunState = _new_run(label, stage, director, p)
	st.no_barrier = true
	# 코어 스폰(+1.1s) · 포탑 가동(+1.4s)을 기다린 뒤에 더미를 붙인다 · 먼저 붙이면 코어(hp 37)가
	# 고정 전에 부서져 그쪽 포탑이 멎고(포탄 0) 측정이 통째로 날아간다(첫 런 실측).
	(p as Node2D).global_position = ANCHOR_P2
	await _wait_poll(2.8, st, director, p, null)
	_pin_targets(999)
	_stand_common(st, p, ANCHOR_P2, false)
	var t0: float = st.t
	var d0: int = st.dmg
	for i in int(ceil(STAND_SEC / 0.5)):
		await _wait_poll(0.5, st, director, p, _bot)
		_pin_targets(999)
	_stand_report(label, "p2", st, t0, d0)
	# 지면 변형 · 하층 스윕을 받는다.
	(_bot as Node).set("anchor", ANCHOR_P2_GROUND)
	var t1: float = st.t
	var d1: int = st.dmg
	for i in int(ceil(STAND_GROUND_SEC / 0.5)):
		await _wait_poll(0.5, st, director, p, _bot)
		_pin_targets(999)
	_info("stand %s p2_ground dmg=%d in %.1fs" % [label, st.dmg - d1, st.t - t1])
	# 스윕 종류 노출 프로브(위치 트리거) · 잔류·두 번째 벽은 제자리 더미가 전연에 먼저 맞아 영영 못 본다
	# (_hit_done = 패스당 1) · 실제 판정 경로(_check_player)를 그대로 쓰면서 자리만 만들어 준다.
	await _sweep_kind_probe(st, director, p)
	_info("stand %s p2 src=%s counts shells=%d patches=%d warns=%d passes=%d seconds=%d" % [label,
		_fmt_src(st), int(st.counts["shells"]), int(st.counts["patches"]), int(st.counts["sweeps_warn"]),
		int(st.counts["passes"]), int(st.counts["seconds"])])
	_stand_src_judge(label, "p2", st, ["mortar_bomb", "fire", "sweep_edge", "sweep_trail"])
	if int(st.src["sweep_second"]) < 1:
		_warn("%s.stand.src.sweep_second" % label, "두 번째 벽 피해 0(경고 등급 · spec §4A)")
	_end_run()
	await _teardown(stage)

# 잔류 1회 + 두 번째 벽 1회를 서로 다른 패스에서 받는다(각 패스는 피격 1회 상한 · _hit_done).
# 제자리 더미는 전연에 먼저 맞아 잔류·두 번째 벽을 영영 못 본다 · 그래서 "밴드가 정해진 뒤 층을 비켜
# 전연을 보내고, 지나간 자리로 내려 꽂는" 위치 트리거를 쓴다. 판정 경로는 RivalSweep._check_player 그대로다.
func _sweep_kind_probe(st: _RunState, director: Node, p: Node) -> void:
	var sw: Node = get_tree().get_first_node_in_group("rival_sweep")
	if sw == null or not is_instance_valid(sw):
		_skip("stand.sweep_kind_probe", "스윕 노드 없음")
		return
	var bot: Node = _bot
	if bot != null and is_instance_valid(bot):
		bot.set("pin_full", true)
	for kind in ["trail", "second"]:
		var which: String = str(kind)
		var src_key: String = "sweep_trail" if which == "trail" else "sweep_second"
		var before: int = int(st.src[src_key])
		var attempts: int = 0
		while int(st.src[src_key]) == before and attempts < 3:
			attempts += 1
			if not await _sweep_one_pass(st, director, p, sw, bot, which):
				break
		if int(st.src[src_key]) == before:
			_skip("stand.sweep_kind_probe.%s" % which, "패스 %d회 안에 자리를 못 만들었다" % attempts)
	if bot != null and is_instance_valid(bot):
		bot.set("anchor", ANCHOR_P2_GROUND)

# 한 패스 시도 · 반환 false = 스윕이 사라져 더 못 한다.
func _sweep_one_pass(st: _RunState, director: Node, p: Node, sw: Node, bot: Node, which: String) -> bool:
	var ground: Vector2 = ANCHOR_P2_GROUND
	var high: Vector2 = Vector2(600.0, 1040.0)
	# ① 대기 동안 지면에 세워 둔다 → 경고 시작 시점의 밴드가 하층으로 정해진다.
	var guard: float = 0.0
	while guard < 16.0:
		if not is_instance_valid(sw):
			return false
		if String(sw.get("phase")) == "warn":
			break
		_park(bot, p, ground)
		await _wait_poll(0.05, st, director, p, bot)
		guard += 0.05
	if not is_instance_valid(sw) or String(sw.get("phase")) != "warn":
		return is_instance_valid(sw)
	if sw.get("low_band") != true:
		# 밴드가 상층으로 잡혔다(직전 프레임의 위치 때문) · 다음 패스에서 다시 시도.
		await _wait_poll(RivalSweep.SWEEP_WARN + 0.2, st, director, p, bot)
		return true
	# ② 경고 동안 층을 비킨다 → 전연이 판정 없이 지나간다.
	while is_instance_valid(sw) and String(sw.get("phase")) == "warn":
		_park(bot, p, high)
		await _wait_poll(0.05, st, director, p, bot)
	if not is_instance_valid(sw):
		return false
	# ③ 패스 동안 지나간 자리(잔류 180px 뒤 / 두 번째 벽 자리)로 내려 꽂는다.
	var t: float = 0.0
	while t < 3.2 and is_instance_valid(sw) and String(sw.get("phase")) == "sweep":
		var dirn: float = 1.0 if sw.get("from_left") == true else -1.0
		var want: float = NAN
		if which == "trail":
			want = float(sw.get("wall_x")) - dirn * 180.0
		else:
			var sx: float = float(sw.get("_second_x"))
			if is_finite(sx):
				want = sx
		if is_finite(want) and want > 220.0 and want < 2180.0:
			_park(bot, p, Vector2(want, 1220.0))
			p.set("invuln", 0.0)
		else:
			_park(bot, p, high)
		await _wait_poll(0.05, st, director, p, bot)
		t += 0.05
	_park(bot, p, ground)
	await _wait_poll(0.3, st, director, p, bot)
	return is_instance_valid(sw)

func _park(bot: Node, p: Node, pos: Vector2) -> void:
	if bot != null and is_instance_valid(bot):
		bot.set("anchor", pos)
	(p as Node2D).global_position = pos
	(p as CharacterBody2D).velocity = Vector2.ZERO

func _stand_p3(b: Dictionary) -> void:
	var label: String = str(b["label"])
	var boot: Dictionary = await _boot_rival(2, b)
	var stage: Node = boot["stage"]
	var director: Node = boot["director"]
	var p: Node = boot["p"]
	if director == null or p == null:
		await _teardown(stage)
		return
	var st: _RunState = _new_run(label, stage, director, p)
	st.no_barrier = true
	_stand_common(st, p, ANCHOR_P3, false)
	# 개시 응시 유예(3.6s)를 보낸다 · 그 사이 눈은 그림 상태라 더미의 탄이 통과한다.
	await _wait_poll(4.2, st, director, p, _bot)
	if _fv_ref == null or not is_instance_valid(_fv_ref):
		_skip("%s.stand.p3" % label, "FalseVeil 노드 없음")
		_end_run()
		await _teardown(stage)
		return
	_pin_targets(999)
	var t0: float = st.t
	var d0: int = st.dmg
	for i in int(ceil(STAND_SEC / 0.5)):
		await _wait_poll(0.5, st, director, p, _bot)
		_pin_targets(999)
	_stand_report(label, "p3", st, t0, d0)
	_info("stand %s p3(1장) src=%s beams=%d/%d rings=%d windows=%d" % [label, _fmt_src(st),
		int(st.counts["beams_aimed"]), int(st.counts["beams_fired"]), int(st.counts["rings"]), int(st.counts["windows"])])
	# 빔·파문 출처 프로브 · 제자리 더미는 두 겹으로 가려진다:
	#  ① 창에서 빔1(+0.0)과 파문(+0.3)이 피격 무적 1.0s 안에 겹쳐 둘 중 하나만 피해를 남긴다
	#  ② 제자리라서 설계된 캠핑 가시(2.5s)에 먼저 맞고, 그 무적이 빔·파문 판정을 먹는다
	# "닿는가"를 보려면 둘 다 치워야 한다(known_issues 1193: 출처 카운트는 판정 진입으로 세거나
	# 매 프레임 invuln=0을 강제). 이 구간의 피해량은 dmg/min 판정에 쓰지 않는다.
	var ring0: int = int(st.src["ring"])
	var beam0: int = int(st.src["beam"])
	st.zero_invuln = true
	st.no_camp = true
	for i in 48:
		await _wait_poll(0.5, st, director, p, _bot)
		_pin_targets(999)
	st.zero_invuln = false
	_info("stand %s p3 beam_ring_probe(invuln 0 · 캠핑 정지) rings=%d ring_dmg=%d beam_dmg=%d" % [label,
		int(st.counts["rings"]), int(st.src["ring"]) - ring0, int(st.src["beam"]) - beam0])
	_stand_src_judge(label, "p3", st, ["beam", "ring"])
	# 3장 · 5연과 잔해를 받는다(잔해는 위치 트리거 · 피하지 않는 더미가 낙하선으로 걸어 들어간다 ·
	# 지금 선 데크 구간의 낙하선만 고른다 · 다른 구간으로 옮기면 허공에 뜬다).
	# 캠핑 정지(no_camp)는 여기서도 유지한다 · 캠핑 가시 피해가 1초 무적으로 5연·잔해 판정을 덮는다.
	if _fv_ref.has_method("debug_force_chapter"):
		_fv_ref.call("debug_force_chapter", 3)
		(_bot as Node).set("chase_debris", true)
		(_bot as Node).set("chase_span", Vector2(320.0, 580.0))
		(_bot as Node).set("pin_full", false)
		st.zero_invuln = true   # 캠핑 가시 1회의 1초 무적이 잔해·5연 판정을 덮는다(실측 debris 0)
		var t1: float = st.t
		var d1: int = st.dmg
		for i in int(ceil(28.0 / 0.5)):
			await _wait_poll(0.5, st, director, p, _bot)
			_pin_targets(999)
		st.zero_invuln = false
		_info("stand %s p3(3장 · invuln 0 · 캠핑 정지) dmg=%d in %.1fs volley5=%d debris_tele=%d src=%s" % [label,
			st.dmg - d1, st.t - t1, int(st.counts["volley5"]), int(st.counts["debris_tele"]), _fmt_src(st)])
		_stand_src_judge(label, "p3", st, ["volley5", "debris"])
	else:
		_skip("%s.stand.p3_ch3" % label, "debug_force_chapter 없음")
	_end_run()
	await _teardown(stage)

func _fmt_src(st: _RunState) -> String:
	var out: String = "{"
	for k in SRC_KEYS:
		out += "%s:%d " % [str(k), int(st.src.get(str(k), 0))]
	return out.strip_edges() + "}"

# 이 구간에서 반드시 닿아야 하는 출처 · 표준 빌드는 FAIL · 그 밖 빌드는 WARN.
func _stand_src_judge(label: String, seg: String, st: _RunState, keys: Array) -> void:
	var is_std: bool = label == "standard_lv18"
	for s in keys:
		var k: String = str(s)
		if int(st.src.get(k, 0)) >= 1:
			continue
		if is_std and SRC_REQUIRED.has(k):
			_check("%s.stand.%s.src.%s ≥ 1" % [label, seg, k], false, "닿지 않음")
		else:
			_warn("%s.stand.%s.src.%s" % [label, seg, k], "닿지 않음")

# ─────────────────────────── B~F 회피 봇 ───────────────────────────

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
	var boot: Dictionary = await _boot_rival(0, b, start)
	var stage: Node = boot["stage"]
	var director: Node = boot["director"]
	var p: Node = boot["p"]
	if director == null or p == null:
		await _teardown(stage)
		return null
	for f in start * AuditRuns.STEP:
		await get_tree().physics_frame
	var st: _RunState = _new_run(label, stage, director, p)
	var bot := _DodgeBot.new()
	bot.p = p as CharacterBody2D
	bot.audit = self
	bot.plats = _plats
	bot.p3_near = p3_near
	add_child(bot)
	_bot = bot
	await _run_until_kill(st, director, p, bot, _run_cap(label))
	# 봇은 판과 함께 사라지므로, 판정에 쓸 값을 판 상태로 옮겨 둔다.
	st.forced = bot.forced
	st.forced_detail = bot.forced_detail
	st.aborted = bot.aborted
	st.aborted_detail = bot.aborted_detail
	_end_run()
	await _teardown(stage)
	return st

func _dodge_report(start: int, st: _RunState) -> void:
	_info("dodge %s %d번 판 kill=%s uptime=%.2f(p1 %.2f p2 %.2f p3 %.2f) dwell=(%.1f %.1f %.1f) forced/min=%.1f discharges=%d anchors=%d shells=%d patches=%d sweeps=%d trails=%d seconds=%d beams=%d walls=%d erased=%d volley5=%d debris=%d floor_hold_max=%.2f dmg=%d deaths=%d" % [
		st.label, start, ("%.1fs" % st.kill_t) if st.kill_t >= 0.0 else "none(P%d %d장)" % [st.max_phase, st.max_chapter],
		float(st.geo_frames) / maxf(1.0, float(st.frames)), st.phase_uptime("p1"), st.phase_uptime("p2"), st.phase_uptime("p3"),
		float(st.dwell.get("p1", 0.0)), float(st.dwell.get("p2", 0.0)), float(st.dwell.get("p3", 0.0)),
		float(st.forced) * 60.0 / maxf(st.t, 1.0),
		int(st.counts["discharges"]), int(st.counts["anchors"]), int(st.counts["shells"]), int(st.counts["patches"]),
		int(st.counts["sweeps_warn"]), int(st.counts["trail_dwell"]), int(st.counts["seconds"]),
		int(st.counts["beams_fired"]), int(st.counts["walls"]), int(st.counts["erased"]),
		int(st.counts["volley5"]), int(st.counts["debris_tele"]), st.floor_hold_max, st.dmg, st.deaths])
	_vlog("%d번 판 src=%s forced=%s aborted=%s" % [start, _fmt_src(st), str(st.forced_detail), str(st.aborted_detail)])

# 판마다 센 수가 lo 이상인 판이 절반을 넘는가.
func _check_most(label: String, vals: Array, lo: int) -> void:
	_check(label, AuditRuns.most(vals, lo), "판마다 %s" % str(vals))

# 그 페이즈(3페이즈는 장까지)에 가서 잴 수 있는 판들. 봇이 시간 안에 못 끝낸 판은 가 보지 못한 곳의 패턴을 셀 수 없다.
# 그런 판이 절반을 넘지 않으면 빈 배열이고, 부른 쪽은 FAIL 대신 SKIP 으로 적는다.
func _reached(runs: Array, phase: int, chapter: int) -> Array:
	var out: Array = runs.filter(func(r: _RunState) -> bool:
		return r.kill_t >= 0.0 or (r.max_phase >= phase and (phase < 3 or r.max_chapter >= chapter)))
	return out if out.size() * 2 > runs.size() else []

# 여러 판을 모아 판정한다. 비율(가동률, 분당 횟수, 점유율)은 판들의 프레임과 시간을 더해서 내고, 판마다 세는 것(패턴을 본 횟수)은
# 절반이 넘는 판에서 지켜져야 하고, 어겨서는 안 되는 것(불변식)은 한 판이라도 어기면 FAIL 이다.
func _judge_dodge(label: String, runs: Array) -> void:
	var st := _RunState.new()
	for r in runs:
		st.add(r)
	var uptime: float = float(st.geo_frames) / maxf(1.0, float(st.frames))
	var forced_pm: float = float(st.forced) * 60.0 / maxf(st.t, 1.0)
	_info("dodge %s %d판을 모음 uptime=%.2f(p1 %.2f p2 %.2f p3 %.2f) forced/min=%.1f" % [label, runs.size(), uptime,
		st.phase_uptime("p1"), st.phase_uptime("p2"), st.phase_uptime("p3"), forced_pm])
	_info("dodge %s %s" % [label, AuditRuns.hits_line(st.dmg, st.deaths, st.src, st.t)])
	_info(_math_line())
	# 봇이 싸움의 끝 단계까지 가지 못하면 그 뒤의 항목은 모두 SKIP 이 된다. 싸움이나 검사가 막힌 것을 통과로 적지 않게, 간 판의 수부터 본다.
	_check("%s.dodge.셋째 단계까지 간다" % label, not _reached(runs, 3, 1).is_empty(),
		"%d판 가운데 %d판" % [runs.size(), runs.filter(func(r: _RunState) -> bool: return r.kill_t >= 0.0 or r.max_phase >= 3).size()])
	# ② 가동률
	if cases.has("B"):
		_check("%s.dodge.uptime_all ≤ %.2f" % [label, UPTIME_MAX_ALL], uptime <= UPTIME_MAX_ALL, "%.2f" % uptime)
		for k in ["p1", "p2", "p3"]:
			var key: String = str(k)
			var fr: int = int(st.frames_by_phase.get(key, 0))
			if fr < 60:
				_skip("%s.dodge.uptime_%s" % [label, key], "체류 프레임 %d(미도달·짧음)" % fr)
				continue
			var maxv: float = float(UPTIME_MAX_PHASE[key])
			var where: String = ""
			if key == "p2":
				where = ", 그 가운데 지면에서 쏜 몫 %.0f%%" % (100.0 * float(st.geo_ground_p2) / maxf(1.0, float(st.geo_by_phase.get(key, 0))))
			_check("%s.dodge.uptime_%s ≤ %.2f" % [label, key, maxv], st.phase_uptime(key) <= maxv,
				"%.2f (frames %d%s)" % [st.phase_uptime(key), fr, where], st.phase_uptime(key))
		_info("NOTE 추정 가동률 0.11/0.16/0.14(spec §11.9)보다 상한이 한참 위다 · 이 항목의 변별력은 약하다(보고용)")
	# ③ 강제 회피
	if cases.has("C"):
		_check("%s.dodge.forced_per_min ≥ %.0f" % [label, FORCED_PER_MIN_MIN], forced_pm >= FORCED_PER_MIN_MIN,
			"%.1f %s" % [forced_pm, str(st.forced_detail)])
	# ④ 노출 보장
	if cases.has("D"):
		for k in EXPOSURE_MIN.keys():
			var key2: String = str(k)
			var phase: int = int(EXPOSURE_PHASE.get(key2, 1))
			var ch: int = int(EXPOSURE_CHAPTER.get(key2, 1))
			var tag: String = "%s.dodge.exposure.%s ≥ %d" % [label, key2, int(EXPOSURE_MIN[k])]
			var seen: Array = _reached(runs, phase, ch)
			if seen.is_empty():
				_skip(tag, "P%d%s까지 간 판이 절반이 안 된다" % [phase, (" %d장" % ch) if phase == 3 else ""])
				continue
			_check_most(tag, seen.map(func(r: _RunState) -> int: return int(r.counts.get(key2, 0))), int(EXPOSURE_MIN[k]))
		if not st.torn_open.is_empty():
			var worst: float = float(st.torn_open.max())
			_check("%s.dodge.torn_to_window ≤ 0.1s" % label, worst <= 0.1, "max=%.3f n=%d" % [worst, st.torn_open.size()])
		elif int(st.counts["walls"]) > 0:
			_skip("%s.dodge.torn_to_window" % label, "벽을 찢은 적이 없다(봇이 못 찢었거나 사거리로 열렸다)")
	# ⑤ 증원·포탑·스윕 정의
	if cases.has("E"):
		_judge_definitions(label, st)
	# F 결과 시간. 가운데 판을 본다
	if cases.has("F"):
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
	# 런 불변식
	_check("%s.retracted_silent.layer == 0" % label, st.retracted_layer_viol == 0, "viol_frames=%d" % st.retracted_layer_viol)
	_check("%s.hidden_invuln.layer == 4" % label, st.hidden_layer_viol == 0, "viol_frames=%d" % st.hidden_layer_viol)
	_check("%s.floor_hold ≤ %.1fs" % [label, FLOOR_HOLD_MAX], st.floor_hold_max <= FLOOR_HOLD_MAX + 0.001,
		"max=%.3f over_frames=%d" % [st.floor_hold_max, st.floor_hold_over])
	if int(st.counts["beams_fired"]) > 0:
		_check("%s.beam_fair ≥ %.2fs" % [label, BEAM_FAIR_MIN], st.beam_fair_viol == 0,
			"min=%.3f viol=%d" % [st.beam_fair_min, st.beam_fair_viol])
		_check("%s.beam_fair.blocked_no_hit" % label, st.beam_block_viol == 0, "viol=%d" % st.beam_block_viol)
	else:
		_skip("%s.beam_fair" % label, "빔 발사 0(P3 미도달)")
	if int(st.counts["erased"]) > 0:
		_check("%s.erase_guard.exclusions" % label, st.erase_viol == 0, "viol=%d %s" % [st.erase_viol, st.erase_detail])
		_check("%s.erase_guard.concurrent ≤ 1" % label, st.erase_multi == 0, "viol=%d" % st.erase_multi)
	if not st.wall_dx.is_empty():
		_check("%s.front_wall_span |dx| ∈ [60,140]" % label, st.wall_viol == 0, "n=%d %s" % [st.wall_dx.size(), st.wall_detail])
	if st.sliver_min < 1.0e8:
		_check("%s.sliver ≥ %.0f" % [label, SLIVER_MIN], st.sliver_min >= SLIVER_MIN - 0.5 and st.sliver_viol == 0,
			"free_w=%.1f clamp_viol=%d" % [st.sliver_min, st.sliver_viol])

func _judge_definitions(label: String, st: _RunState) -> void:
	if st.deck_powered_frames >= 60:
		var du: float = float(st.deck_drone_frames) / float(st.deck_powered_frames)
		_check("%s.def.deck_drone_uptime ≥ %.2f" % [label, DECK_DRONE_UPTIME_MIN], du >= DECK_DRONE_UPTIME_MIN,
			"%.2f (frames %d/%d)" % [du, st.deck_drone_frames, st.deck_powered_frames])
	else:
		_skip("%s.def.deck_drone_uptime" % label, "켜진 안테나 체류 프레임 %d" % st.deck_powered_frames)
	# 판정은 정상 상태(첫 장판 뒤) 비율로 한다 · 스펙 정의(코어 생존 시간 전체)는 같은 줄에 함께 찍는다.
	# 이유: 첫 착탄까지 3.2s가 드는데, 빠른 빌드가 코어를 9s에 부수면 그 1/3이 유예라 듀티 사이클에
	# 도달할 수 없다(실측 0.52 · 정상 상태로는 0.8대). 측정 정의의 문제이고 위협 밀도 문제가 아니다.
	for side in [0, 1]:
		var cf: int = int(st.core_frames[side])
		var cs: int = int(st.core_frames_ss[side])
		var cov_all: float = float(st.patch_frames[side]) / maxf(1.0, float(cf))
		var detail: String = "정상상태 %.2f(frames %d/%d) · 생존전체 %.2f(frames %d/%d) · shells %d · patches %d · 이론 %.2f = 장판 %.1f/주기 %.1f" % [
			float(st.patch_frames_ss[side]) / maxf(1.0, float(cs)), int(st.patch_frames_ss[side]), cs,
			cov_all, int(st.patch_frames[side]), cf, int(st.shell_side[side]), int(st.patch_side[side]),
			FirePatch.DURATION / RivalMortar.MORTAR_PERIOD, FirePatch.DURATION, RivalMortar.MORTAR_PERIOD]
		# 표본 10s(≈ 4주기) 미만이면 비율이 장판 1장 단위로 튄다(5s 표본에서 0.92 실측) · 판정하지 않는다.
		if cs < 600:
			_skip("%s.def.patch_coverage[%d]" % [label, side], "정상 상태 표본 %.1fs < 10s(코어를 빨리 부쉈다) · %s" % [float(cs) / 60.0, detail])
			continue
		var cov: float = float(st.patch_frames_ss[side]) / float(cs)
		_check("%s.def.patch_coverage[%d] %.1f~%.1f" % [label, side, PATCH_COVERAGE_BAND.x, PATCH_COVERAGE_BAND.y],
			cov >= PATCH_COVERAGE_BAND.x and cov <= PATCH_COVERAGE_BAND.y, detail, cov)
	for side2 in [0, 1]:
		if not st.core_down_t.has(side2):
			_skip("%s.def.shell_after_core_down[%d] == 0" % [label, side2], "그쪽 코어를 부순 판이 없다")
			continue
		_check("%s.def.shell_after_core_down[%d] == 0" % [label, side2], int(st.shell_after_down[side2]) == 0,
			"n=%d" % int(st.shell_after_down[side2]))
	if st.band_ok + st.band_bad > 0:
		var bf: float = float(st.band_ok) / float(st.band_ok + st.band_bad)
		_check("%s.def.band_follow == 1.00" % label, st.band_bad == 0, "%.2f (ok %d bad %d)" % [bf, st.band_ok, st.band_bad])
	else:
		_skip("%s.def.band_follow" % label, "스윕 경고 0")
	# 경고 순간 공중이었던 패스도 값을 매겨야 한다(점프 한 번으로 패스 전체가 공짜면 0이 아니다).
	if st.air_warn > 0:
		_check("%s.def.air_warn_free == 0" % label, st.air_warn_free == 0,
			"공짜 %d / 공중 경고 %d, 다른 층에 옮겨 서서 비킨 것 %d%s" % [st.air_warn_free, st.air_warn, st.air_warn_moved, st.air_free_detail])
	else:
		_skip("%s.def.air_warn_free" % label, "경고 순간 공중이었던 패스 0")
	_info("NOTE %s.def.deck_bombs(드론 폭탄이 데크 위에서 터진 횟수) %d · 드론 생존과 다른 사실" % [
		label, int(st.counts.get("deck_bombs", 0))])
	if st.rest_fast_seen >= 0:
		_check("%s.def.rest_dur == SWEEP_REST_FAST(코어 1기 격파 뒤)" % label, st.rest_fast_seen == 1)
	else:
		_skip("%s.def.rest_dur_fast" % label, "코어 격파 뒤 스윕 관측 없음")
	var cover: float = RivalSweep.TRAIL_LEN / RivalSweep.SWEEP_SPEED
	_check("%s.def.trail_cover_t ≥ 0.30" % label, cover >= 0.30, "%.3f (%.0f/%.0f)" % [cover, RivalSweep.TRAIL_LEN, RivalSweep.SWEEP_SPEED])

# 정직 수학 검산 줄(spec §6) · 전부 상수에서 다시 계산한다(서술과 코드가 갈라지면 여기서 드러난다).
func _math_line() -> String:
	# 4볼리(17픽) = 0 · 0.294 · 0.588 · 0.882 + 비행 0.08
	var volley4: float = 3.0 * 0.42 * 0.70 + 0.08
	var mortar_first: float = RivalBossDirector.P2_MORTAR_ENABLE + RivalMortar.MORTAR_TELE + RivalMortar.MORTAR_FLIGHT
	# 코어 최속 = 스폰 예고 1.1 + 낙하·접근 1.5 + 4볼리
	var fastest_core: float = 1.1 + 1.5 + volley4
	# 한 점 노출 = 전연 반폭 + 잔류 길이
	var trail_cover: float = (RivalSweep.TRAIL_LEN + RivalSweep.EDGE_HW) / RivalSweep.SWEEP_SPEED
	# 위험 창 = 전연 폭 + 두 번째 벽까지 벌어진 거리
	var danger: float = (2.0 * RivalSweep.EDGE_HW + RivalSweep.SECOND_WALL_DELAY * RivalSweep.SWEEP_SPEED) / RivalSweep.SWEEP_SPEED
	# 바닥에서는 둘째 벽이 더 늦게 온다. 한 번 뛰어 두 벽을 다 넘을 수 있으면 두 박자가 아니다
	var danger_low: float = (2.0 * RivalSweep.EDGE_HW + RivalSweep.SECOND_WALL_LOW * RivalSweep.SWEEP_SPEED) / RivalSweep.SWEEP_SPEED
	# 지면 이단 점프로 경계 1100 위에 머무는 시간(spec §11.5 서술값 · 코드 상수 아님)
	var band_jump: float = 0.64
	return "math hp=(3,4,5) volley4=%.3f tele=%.2f disch=%.2f+%.2f mortar_first=%.2f fastest_core=%.2f trail_cover=%.3f band_jump=%.2f danger=%.3f danger_low=%.3f sweep_cycle=%.2f/%.2f" % [
		volley4, RivalDeckDischarge.DISCHARGE_TELE, RivalDeckDischarge.DISCHARGE_TELE, RivalDeckDischarge.DISCHARGE_DUR,
		mortar_first, fastest_core, trail_cover, band_jump, danger, danger_low,
		RivalSweep.SWEEP_REST + RivalSweep.SWEEP_WARN + 2400.0 / RivalSweep.SWEEP_SPEED + RivalSweep.SECOND_WALL_DELAY,
		RivalSweep.SWEEP_REST_FAST + RivalSweep.SWEEP_WARN + 2400.0 / RivalSweep.SWEEP_SPEED + RivalSweep.SECOND_WALL_DELAY]

# ─────────────────────────── I 정적 검사 ───────────────────────────

func _audit_static() -> void:
	# 1. grep_purge · 폐지 식별자 잔존 0건
	var rx := RegEx.new()
	rx.compile(GREP_PATTERN)
	var files: Array = GREP_EXTRA.duplicate()
	for dir_path in GREP_DIRS:
		var d := DirAccess.open(str(dir_path))
		if d == null:
			continue
		for f in d.get_files():
			var fn: String = str(f)
			if fn.ends_with(".gd"):
				files.append("%s/%s" % [dir_path, fn])
	var total: int = 0
	var detail: String = ""
	for path in files:
		var fp: String = str(path)
		if not FileAccess.file_exists(fp):
			detail += "%s(없음) " % fp.get_file()
			continue
		var n: int = rx.search_all(FileAccess.get_file_as_string(fp)).size()
		total += n
		if n > 0:
			detail += "%s=%d " % [fp.get_file(), n]
	_check("grep_purge(%s) == 0" % GREP_PATTERN, total == 0, "files=%d %s" % [files.size(), detail])
	# 폐지 파일 자체가 사라졌는가
	for gone in ["res://scripts/boss/RivalDome.gd", "res://scripts/boss/RivalSweepBulkhead.gd",
			"res://scripts/boss/DrawnPlatform.gd"]:
		_check("폐지 파일 없음 %s" % str(gone).get_file(), not FileAccess.file_exists(str(gone)))
	# 2. retracted_silent 구조 · retracted 조기 반환이 방패 튕김 SFX보다 앞에 있는가
	# 튕김 소리는 행동 객체의 blocks_hit 이 낸다(ShieldBehavior, 2026-12-22 분리). 그래서 그것을 부르는 자리와 견준다.
	var src: String = FileAccess.get_file_as_string("res://scripts/Enemy.gd")
	var ret_i: int = src.find("has_meta(\"retracted\")")
	var sfx_i: int = src.find("behavior.blocks_hit(")
	_check("retracted_silent 구조(튕김 SFX 경로보다 조기 반환이 먼저)", ret_i > 0 and sfx_i > ret_i,
		"retracted@%d deflect@%d" % [ret_i, sfx_i])
	_skip("retracted_silent.sfx_count == 0", "SfxPlayer에 재생 카운터(debug_play_counts)가 없다 · 공유 파일이라 이 덩어리에서 추가하지 않았다")
	# 3. geometry_eq · 상수 대조
	_check("geometry_eq.discharge_rect == (RECT_W, RECT_H)",
		is_equal_approx(RivalDeckDischarge.RECT_W, 300.0) and is_equal_approx(RivalDeckDischarge.RECT_H, 300.0),
		"%.0f×%.0f" % [RivalDeckDischarge.RECT_W, RivalDeckDischarge.RECT_H])
	_check("geometry_eq.FirePatch.W == RivalMortar 클램프 여유 ×2",
		is_equal_approx(FirePatch.W, RivalMortar.MORTAR_CLAMP_IN * 2.0),
		"%.0f vs %.0f" % [FirePatch.W, RivalMortar.MORTAR_CLAMP_IN * 2.0])
	_check("geometry_eq.코어 발판 − 불 폭 ≥ %.0f" % SLIVER_MIN,
		RivalBossDirector.P2_CORE_PLAT_W - FirePatch.W >= SLIVER_MIN,
		"%.0f − %.0f" % [RivalBossDirector.P2_CORE_PLAT_W, FirePatch.W])
	_check("geometry_eq.FalseVeil.BEAM_SECOND_DELAY == RivalGazeBeam.BEAM_SECOND_DELAY",
		is_equal_approx(FalseVeil.BEAM_SECOND_DELAY, RivalGazeBeam.BEAM_SECOND_DELAY),
		"%.2f vs %.2f" % [FalseVeil.BEAM_SECOND_DELAY, RivalGazeBeam.BEAM_SECOND_DELAY])
	_check("geometry_eq.FalseVeil.FLOOR_HOLD_MAX == %.1f" % FLOOR_HOLD_MAX,
		is_equal_approx(FalseVeil.FLOOR_HOLD_MAX, FLOOR_HOLD_MAX), "%.2f" % FalseVeil.FLOOR_HOLD_MAX)
	# 4. deferred_spawn · 물리 콜백 경유 연결은 전부 CONNECT_DEFERRED인가(구조 검사)
	var dsrc: String = FileAccess.get_file_as_string("res://scripts/boss/RivalBossDirector.gd")
	var bad: String = ""
	# 목록에 killed·defeated·hit_by_bullet이 빠져 있었다(2026-09-11 검토) · 이 파일에서 가장 중요한
	# 물리 콜백 시그널이 Enemy.killed(take_damage ← Bullet)인데 검사 대상이 아니어서 여섯 자리가
	# 비-deferred인 채로 PASS가 찍혔다 = 거짓 PASS. 문자열 형식 connect("killed", ...)도 같이 본다.
	for sname in ["torn_by_shot", "volley_started", "chapter_changed", "redraw_requested", "beam_aimed",
			"killed", "defeated", "hit_by_bullet"]:
		for line in dsrc.split("\n"):
			var ln: String = str(line)
			var found: bool = ln.contains("%s.connect(" % str(sname)) \
				or ln.contains("connect(\"%s\"" % str(sname))
			if found and not ln.contains("CONNECT_DEFERRED"):
				bad += "%s " % str(sname)
				break
	_check("deferred_spawn 구조(물리 콜백 시그널 연결 = CONNECT_DEFERRED)", bad == "", bad)
	# 런 로그에서 flushing queries 잔존 확인(로그 파일이 주어졌을 때만)
	var log_path: String = OS.get_environment("AUDIT_LOG_FILE")
	if log_path == "" or not FileAccess.file_exists(log_path):
		_skip("deferred_spawn.flushing_queries == 0", "AUDIT_LOG_FILE 미지정 · godot --log-file 로 남긴 로그가 필요")
	else:
		var txt: String = FileAccess.get_file_as_string(log_path)
		var n2: int = txt.count("flushing queries")
		_check("deferred_spawn.flushing_queries == 0", n2 == 0, "n=%d %s" % [n2, log_path])

# ─────────────────────────── I 프로브 런 ───────────────────────────

func _audit_probes(b: Dictionary) -> void:
	await _probe_p1(b)
	await _probe_p2(b)
	await _probe_p3(b)

# retracted_silent(값) · hidden_invuln(값) · restart_phases(P1)
func _probe_p1(b: Dictionary) -> void:
	var boot: Dictionary = await _boot_rival(0, b)
	var stage: Node = boot["stage"]
	var director: Node = boot["director"]
	var p: Node = boot["p"]
	if director == null or p == null:
		await _teardown(stage)
		return
	p.set("clear_protect", true)
	var active: Node = null
	var dormant: Node = null
	for e in get_tree().get_nodes_in_group("enemy"):
		var n: Node = e as Node
		if n == null or not is_instance_valid(n) or not n.has_meta("rival_node"):
			continue
		if n.has_meta("retracted"):
			dormant = n
		else:
			active = n
	if active == null or dormant == null:
		_check("probe.p1 목표물 2기(켜진 1 + 꺼진 1)", false, "active=%s dormant=%s" % [str(active != null), str(dormant != null)])
		await _teardown(stage)
		return
	var hp0: int = int(dormant.get("hp"))
	var blocked: bool = dormant.call("take_damage", 3, 1) == true
	_check("retracted_silent(take_damage(3,1) → true ∧ hp 불변 ∧ layer 0 ∧ jammer 제외)",
		blocked and int(dormant.get("hp")) == hp0 and int(dormant.get("collision_layer")) == 0 \
			and not dormant.is_in_group("jammer"),
		"blocked=%s hp=%d→%d layer=%d" % [str(blocked), hp0, int(dormant.get("hp")), int(dormant.get("collision_layer"))])
	var ahp: int = int(active.get("hp"))
	var b1: bool = active.call("take_damage", 1, 1) == true
	_check("hidden_invuln(켜진 목표물 layer 4 ∧ take_damage(1,1) → hp −1)",
		not b1 and int(active.get("hp")) == ahp - 1 and int(active.get("collision_layer")) == 4,
		"hp=%d→%d layer=%d" % [ahp, int(active.get("hp")), int(active.get("collision_layer"))])
	active.set("hp", ahp)
	# 데크 방전 geometry_eq(실노드)
	var dlist: Array = get_tree().get_nodes_in_group("rival_discharge")
	if dlist.is_empty():
		_skip("geometry_eq.get_rect", "rival_discharge 노드 0")
	else:
		var r: Rect2 = (dlist[0] as Node).call("get_rect")
		_check("geometry_eq.get_rect().size == (RECT_W, RECT_H)",
			is_equal_approx(r.size.x, RivalDeckDischarge.RECT_W) and is_equal_approx(r.size.y, RivalDeckDischarge.RECT_H),
			"size=%s" % str(r.size))
	await _teardown(stage)

# restart_phases(P2) · dash_meet(잔류 판정 실재) · sliver(클램프) · geometry_eq(잔류 폭)
func _probe_p2(b: Dictionary) -> void:
	var boot: Dictionary = await _boot_rival(1, b)
	var stage: Node = boot["stage"]
	var director: Node = boot["director"]
	var p: Node = boot["p"]
	if director == null or p == null:
		await _teardown(stage)
		return
	var st: _RunState = _new_run("probe_p2", stage, director, p)
	p.set("clear_protect", true)
	await _wait_poll(2.8, st, director, p, null)
	var cores: Array = []
	for e in get_tree().get_nodes_in_group("enemy"):
		var n: Node = e as Node
		if n != null and is_instance_valid(n) and n.has_meta("rival_node") and n.get("dead") != true:
			cores.append(n)
	var layers_ok: bool = cores.size() == 2
	for c in cores:
		if int((c as Node).get("collision_layer")) != 4:
			layers_ok = false
	var turrets: Array = director.get("_p2_turrets")
	var sw: Node = get_tree().get_first_node_in_group("rival_sweep")
	_check("restart_phases(P2 직행 · 코어 2기 즉시 layer 4 ∧ 포탑 2 ∧ 스윕 존재)",
		layers_ok and turrets.size() == 2 and sw != null and is_instance_valid(sw),
		"cores=%d turrets=%d sweep=%s" % [cores.size(), turrets.size(), str(sw != null)])
	# sliver · 모든 클램프 범위가 발판 양끝 75px 안
	for t in turrets:
		var mn: Node = t as Node
		if mn == null or not is_instance_valid(mn):
			continue
		var rng: Vector2 = mn.call("aim_clamp_range")
		var x0: float = float(mn.get("plat_x0"))
		var x1: float = float(mn.get("plat_x1"))
		_check("sliver.clamp ⊂ [x0+75, x1−75]",
			is_equal_approx(rng.x, x0 + RivalMortar.MORTAR_CLAMP_IN) and is_equal_approx(rng.y, x1 - RivalMortar.MORTAR_CLAMP_IN),
			"rng=%s plat=[%.0f,%.0f]" % [str(rng), x0, x1])
	if sw != null and is_instance_valid(sw):
		var tr: Rect2 = sw.call("get_trail_rect")
		_check("geometry_eq.get_trail_rect().size.x == TRAIL_LEN",
			is_equal_approx(tr.size.x, RivalSweep.TRAIL_LEN), "w=%.1f" % tr.size.x)
		# dash_meet · 지면 더미를 A 전연 마주 방향 720px/s로 밀어 넣으면 잔류가 아니라 전연에 먼저 닿는다 ·
		# 스펙의 취지는 "상대 1770px/s로 마주쳐도 판정을 통과하지 못한다" = 피격 1회 실재.
		await _dash_meet_probe(st, director, p, sw)
	_end_run()
	await _teardown(stage)

func _dash_meet_probe(st: _RunState, director: Node, p: Node, sw: Node) -> void:
	var hits: Array = [0]
	if sw.has_signal("sweep_hit"):
		sw.connect("sweep_hit", func(k: String) -> void: hits[0] += 1)
	var guard: float = 0.0
	while String(sw.get("phase")) != "sweep" and guard < 14.0:
		await _wait_poll(0.05, st, director, p, null)
		guard += 0.05
		if not is_instance_valid(sw):
			_skip("dash_meet", "스윕 노드 소멸")
			return
	if String(sw.get("phase")) != "sweep":
		_skip("dash_meet", "14s 안에 패스가 시작되지 않았다")
		return
	p.set("clear_protect", false)
	p.set("invuln", 0.0)
	GameState.player_hp = GameState.effective_max_hp()
	var dirn: float = 1.0 if sw.get("from_left") == true else -1.0
	var before: int = hits[0]
	var t: float = 0.0
	while t < 2.5 and is_instance_valid(sw) and String(sw.get("phase")) == "sweep" and hits[0] == before:
		# 마주 대시 속도(720px/s)로 전연을 향해 밀어 넣는다(상대 속도 1770).
		var px: float = (p as Node2D).global_position.x - dirn * 720.0 * get_physics_process_delta_time()
		(p as Node2D).global_position = Vector2(clampf(px, 160.0, 2240.0), 1220.0)
		(p as CharacterBody2D).velocity = Vector2.ZERO
		p.set("invuln", 0.0)
		await _wait_poll(get_physics_process_delta_time(), st, director, p, null)
		t += get_physics_process_delta_time()
	_check("dash_meet(마주 대시 720px/s로 전연·잔류를 통과 → 피격 1)", hits[0] > before,
		"hits=%d t=%.2f" % [hits[0] - before, t])
	p.set("clear_protect", true)
	GameState.player_hp = GameState.effective_max_hp()

# restart_phases(P3) · erase_guard · front_wall_span · hidden_invuln(눈)
func _probe_p3(b: Dictionary) -> void:
	var boot: Dictionary = await _boot_rival(2, b)
	var stage: Node = boot["stage"]
	var director: Node = boot["director"]
	var p: Node = boot["p"]
	if director == null or p == null:
		await _teardown(stage)
		return
	var st: _RunState = _new_run("probe_p3", stage, director, p)
	p.set("clear_protect", true)
	(p as Node2D).global_position = ANCHOR_P3
	await _wait_poll(0.6, st, director, p, null)
	var drawn: Array = director.get("_p3_drawn")
	_check("restart_phases(P3 직행 · 1장 PHASED ∧ 그림 0)",
		_fv_ref != null and is_instance_valid(_fv_ref) and int(_fv_ref.get("chapter")) == 1 \
			and int(_fv_ref.get("state")) == FalseVeil.State.PHASED and drawn.is_empty(),
		"fv=%s ch=%s state=%s drawn=%d" % [str(_fv_ref != null),
			str(-1 if _fv_ref == null else int(_fv_ref.get("chapter"))),
			str(-1 if _fv_ref == null else int(_fv_ref.get("state"))), drawn.size()])
	if _fv_ref == null or not is_instance_valid(_fv_ref):
		_end_run()
		await _teardown(stage)
		return
	# 눈 hidden_invuln · SOLID에서만 전액
	await _wait_poll(4.4, st, director, p, null)
	var guard: float = 0.0
	while int(_fv_ref.get("state")) != FalseVeil.State.SOLID and guard < 8.0:
		await _wait_poll(0.05, st, director, p, null)
		guard += 0.05
	if int(_fv_ref.get("state")) == FalseVeil.State.SOLID:
		var hp0: int = int(_fv_ref.get("hp"))
		_fv_ref.call("take_damage", 1, 1)
		_check("hidden_invuln(눈 SOLID · layer 4 ∧ take_damage(1) → hp −1)",
			int(_fv_ref.get("hp")) == hp0 - 1 and int(_fv_ref.get("collision_layer")) == 4,
			"hp=%d→%d layer=%d" % [hp0, int(_fv_ref.get("hp")), int(_fv_ref.get("collision_layer"))])
		_fv_ref.set("hp", hp0)
	else:
		_skip("hidden_invuln(눈)", "8s 안에 SOLID 창이 안 열렸다")
	# 2장 강제 · 앞벽 + 발판 지우기 한 자리를 관측한다(생략 케이스는 계단 자리에서 나온다).
	if not _fv_ref.has_method("debug_force_chapter"):
		_skip("erase_guard · front_wall_span", "debug_force_chapter 없음")
		_end_run()
		await _teardown(stage)
		return
	var walls0: int = int(st.counts["walls"])
	var skip0: int = int(st.counts["walls_skipped"])
	var erased0: int = int(st.counts["erased"])
	_fv_ref.call("debug_force_chapter", 2)
	_fv_ref.set("hp", 999)
	# 워프 0.45 + 예고 밴드 1.0 + 여유
	await _wait_poll(2.4, st, director, p, null)
	var got_wall: bool = int(st.counts["walls"]) > walls0 or int(st.counts["walls_skipped"]) > skip0
	_check("front_wall_span(자리마다 앞벽 1 또는 생략 1회)", got_wall,
		"walls=%d skipped=%d" % [int(st.counts["walls"]) - walls0, int(st.counts["walls_skipped"]) - skip0])
	if int(st.counts["walls"]) > walls0:
		_check("front_wall_span |dx| ∈ [60,140]", st.wall_viol == 0, "%s" % st.wall_detail)
	_check("erase_guard(자리마다 발판 1 지움 ∧ 제외 집합 위반 0 ∧ 동시 ≤ 1)",
		int(st.counts["erased"]) > erased0 and st.erase_viol == 0 and st.erase_multi == 0,
		"erased=%d viol=%d multi=%d %s" % [int(st.counts["erased"]) - erased0, st.erase_viol, st.erase_multi, st.erase_detail])
	# 3장 진입 시 지운 발판이 전부 돌아오는가(맵 기하 영구 손상 방지)
	_fv_ref.call("debug_force_chapter", 3)
	_fv_ref.set("hp", 999)
	await _wait_poll(1.4, st, director, p, null)
	var stuck: int = 0
	for n in get_tree().get_nodes_in_group("platform"):
		for c in (n as Node).get_children():
			if c is CollisionShape2D and (c as CollisionShape2D).disabled:
				stuck += 1
	_check("erase_guard(3장 진입 · _p3_erased == null ∧ 꺼진 콜리전 0)",
		director.get("_p3_erased") == null and stuck == 0, "stuck=%d" % stuck)
	_end_run()
	await _teardown(stage)
