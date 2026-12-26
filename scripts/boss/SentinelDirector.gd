class_name SentinelDirector
extends Node
# 막3 보스 SENTINEL 배선 · 원래 Stage.gd의 SENTINEL 절(spawn·HP바·페이즈/자폭 hook·P2 시설 소환·인트로 컷씬·
# reveal·글리치 복선·자폭 라벨 틱) · 2026-09-11 분리. 보스 본체는 scripts/BossSentinel.gd(여기서 건드리지 않는다).
# lab 맵(MapData "boss" 메타)에서 StageWaves._spawn_enemies가 생성해 자식으로 붙이고 _spawn_boss(meta)를 부른다.
# Stage 멤버(자막·연출 헬퍼 · _on_enemy_killed · add_child · GROUND_Y)는 host. 경유 · boss와 소환 노드는 전부
# host(Stage)의 자식으로 붙인다(BossSentinel이 get_parent()에 폭탄·미사일·잔해를 붙이므로 부모는 Stage여야 한다).
# 이 디렉터를 부르는 자리: Stage._input → _boss_intro_input, Stage._process → _tick_boss, StageClear._begin_clear_sequence의
# _sentinel_reveal_done 게이트, StageWaves._on_enemy_killed(보스 killed도 wave_idx=-1로 같은 경로).
# 하니스(RuleSmoke·VerifyShots·BossTimeBench)는 stage.get("sentinel_director") 경유로 boss·_boss_intro_skip에 닿는다.

var host: Node = null   # Stage

# ─── 보스 SENTINEL spawn + UI + 페이즈/자폭 hook ───
# world_layout §2.10. lab 챔버에서 단독 등장.

var boss: Node = null
var boss_bar: BossBar = null
var _boss_purge_line_shown: bool = false  # 첫 열 방출 VEIL 해설 1회(2차 리워크 · 배기 해설 대체)
var _boss_fire_line_shown: bool = false   # 첫 잔류 불 해설 1회
var _boss_debris_line_shown: bool = false # 낙석 예고 1회(첫 자폭 카운트다운 시작 시)
var _flash_count: int = 0                 # detonated당 _screen_flash 호출 수(하니스 flash_rate 대조)
var boss_self_destruct_layer: CanvasLayer = null
var boss_self_destruct_plate: CountPlate = null
var boss_self_destruct_timer_t: float = 0.0
var boss_clear_dialogue_played: bool = false
# §7 SENTINEL reveal · 라이벌 첫 발화 비트. 보스 처치 후 정적→라이벌→내 VEIL 동요가 끝나야 회수로 진행.
var _sentinel_reveal_done: bool = false

func _init() -> void:
	add_to_group("boss_fight")   # 이 방의 졸병은 한 번에 하나만 겨눈다(EnemyTurns)

func _spawn_boss(boss_meta: Dictionary) -> void:
	var btype: String = str(boss_meta.get("type", "sentinel"))
	if btype != "sentinel":
		return
	var spawn_pos: Vector2 = boss_meta.get("spawn", Vector2(960.0, 280.0))
	boss = BossSentinel.new()
	boss.global_position = spawn_pos
	host.add_child(boss)
	# 시그널 연결 · 같은 killed 시그널을 ARENA enemy_clear가 인식하도록.
	boss.killed.connect(_on_boss_killed)
	boss.phase_changed.connect(_on_boss_phase_changed)
	boss.self_destruct_started.connect(_on_boss_self_destruct_started)
	boss.self_destruct_disarmed.connect(_on_boss_self_destruct_disarmed)
	boss.purge_started.connect(_on_boss_purge_started)
	boss.fire_patch_ignited.connect(_on_boss_fire_patch_ignited)
	boss.detonated.connect(_on_boss_detonated)
	boss.lunge_slam.connect(_on_boss_lunge_slam)
	boss.overheat_stalled.connect(_on_boss_overheat_stalled)
	boss.fell.connect(func(_at: Vector2) -> void: host._camera_shake(7.0, 0.3))
	boss.sweep_telegraphed.connect(_on_boss_sweep_telegraphed)
	_build_boss_hp_bar()
	# 플레이어 성장 스케일(2026-08-10) · 15스테이지 확장으로 s8 시점 화력이 원 설계(9스테이지)보다
	# 높아 보스가 너무 빨리 녹는다는 피드백. 공격 계열 티어 합 × 2 HP 가산.
	# 상한 12→16(2026-08-11): XP 곡선 상향과 짝 · 공격 만렙 도달 시에도 보스전이 싱겁지 않게(최대 40).
	# 2026-09-11 저녁 개정: 티어 합 × 2(상한 16)는 14배 화력 차이 앞에서 무의미했다(17픽에 표적이 1초 컷).
	# 체력 = 기본 52 × 기대 화력 배율(GameState.offense_factor · 기본 1.0 · 17픽 ≈ 9.1) → 빌드 무관 처치 시간 비슷.
	if not GameState.story_mode:
		boss.apply_hp_bonus(int(round(float(BossSentinel.HP_MAX) * (GameState.offense_factor() - 1.0))))
	_spawn_spotlights()
	# 페이즈 재시작(§9.4) · 사망 후 도달했던 페이즈부터. HP는 그 페이즈 진입 임계로 복원하고 시설 소환(P2)·
	# 잔해(P3)는 전환 때와 같은 경로로 다시 깐다(전환 연출·자막은 생략 · 임계는 성장 보너스 반영 뒤 값).
	# 4 = 위장 자폭 뒤 재점화 구간(sentinel_v2 §9.14-11 · restore_phase가 mini(4)로 받는다).
	if not GameState.story_mode and GameState.boss_phase_reached >= 2:
		boss.restore_phase(GameState.boss_phase_reached)
		_summon_facility_hazards.call_deferred()
		_refresh_boss_hp_bar()
	# 보스전 진입 안내 · 본편은 인트로 컷씬의 VEIL 대사가 대신한다(중복 방지). 스토리 모드는 인트로가
	# 없으므로 기존 1회성 안내 유지(피드백: 사격법 혼란).
	if GameState.story_mode:
		host._show_boss_alert("적 몸통 양쪽에 빨간불이 켜지면 곧 공격이 옵니다. 먼저 피하고, 그다음에 쏘십시오.", Color(0.95, 0.55, 0.55), 4.0)
	# §7 복선 · 전투 중 가끔 거짓-렌더 tell과 똑같은 지직거림을 흘린다(1회차엔 못 잡고, reveal 후 재해석).
	_start_boss_glitch_foreshadow()
	_play_boss_intro()

func _build_boss_hp_bar() -> void:
	# 눈금 70/35(HP_PHASE2/3_RATIO와 일치) · 몫 바닥에 HP바가 붙어 멈추는 것이 눈금 위로 읽히게.
	boss_bar = BossBar.of("SENTINEL", Color(1.0, 0.62, 0.58), Color(0.95, 0.30, 0.30),
		[BossSentinel.HP_PHASE2_RATIO, BossSentinel.HP_PHASE3_RATIO])
	host.hud.strip.add_child(boss_bar)
	host.hud.strip.move_child(boss_bar, 0)

func _refresh_boss_hp_bar() -> void:
	if boss == null or not is_instance_valid(boss):
		return
	if boss_bar == null or not is_instance_valid(boss_bar):
		return
	# 분모는 인스턴스 max_hp · 성장 스케일(apply_hp_bonus)·스토리 축소가 반영된 실제 최대치.
	var ratio: float = clamp(float(boss.get("hp")) / maxf(float(boss.get("max_hp")), 1.0), 0.0, 1.0)
	# 위장 폭발 뒤 암전 · HP바 0 기만(§9.8).
	if boss.get("hp_display_zero"):
		ratio = 0.0
	boss_bar.fill.size.x = BossBar.W * ratio
	# 증기 과열 실속 중 · "지금이 보상 창"을 HP바 색으로도(과열 글로우와 같은 금색 계열).
	var stall_v = boss.get("stall_t")
	if stall_v != null and float(stall_v) > 0.0:
		boss_bar.fill.color = Color(0.98, 0.82, 0.30)
		return
	# 열 방출 중 · 주황(글로우와 같은 계열 · 피격은 가능하므로 "안 박힌다" 청백은 폐지).
	var purge_v = boss.get("_purge_t")
	if purge_v != null and float(purge_v) > 0.0:
		boss_bar.fill.color = Color(1.0, 0.62, 0.25)
		return
	# 페이즈에 따라 색 변화
	var ph: int = int(boss.get("phase"))
	match ph:
		1: boss_bar.fill.color = Color(0.95, 0.30, 0.30)
		2: boss_bar.fill.color = Color(0.95, 0.55, 0.20)
		3: boss_bar.fill.color = Color(1.0, 0.18, 0.18)

func _on_boss_phase_changed(new_phase: int) -> void:
	# 페이즈 재시작(final_boss_rework §9.4 · 2026-09-04) · 도달한 페이즈를 런에 기록. 사망 후 재도전은 여기부터.
	GameState.boss_phase_reached = maxi(GameState.boss_phase_reached, new_phase)
	# 페이즈 인지 · 화면 플래시 + 카메라 흔들림 + 강조 자막(큰 폰트 + 박스 배경).
	host._screen_flash(Color(1.0, 0.20, 0.22, 0.55), 0.06, 0.45)
	host._camera_shake(8.0 if new_phase == 2 else 14.0, 0.45)
	match new_phase:
		2:
			# 리워크(sentinel_rework §3 P2) · 시설 소환 = 룰 변화. 스폰은 물리 콜백 밖으로
			# (take_damage 경유 시그널 · known_issues "flushing 중 동기 스폰 금지").
			host._show_boss_alert("바닥 덮개가 열리고 있습니다. 물러나십시오.", Color(1.0, 0.78, 0.40), 3.2)
			_summon_facility_hazards.call_deferred()
		3:
			# EN: "It's getting wilder. It'll charge more often, and there's debris coming off the ceiling."
			host._show_boss_alert("움직임이 거칠어졌습니다. 더 자주 돌진하고, 천장에서도 잔해가 떨어집니다.", Color(1.0, 0.45, 0.45), 3.0)

# ─── P2 시설 소환(리워크 2026-08-22 · "시설이 연기하는 최종 보스") ───────────────
# 막1~2에서 배운 시설 기믹(증기 분출 · 방전 아크)이 보스의 무기로 무대에 등장한다 ·
# 바닥 해치 개방 연출 + SteamVent 2기 + ElectricArc 2구간. 보스 격파 시 함께 정리.
var _boss_facility_nodes: Array = []

func _summon_facility_hazards() -> void:
	if boss == null or not is_instance_valid(boss) or GameState.story_mode:
		return
	if not _boss_facility_nodes.is_empty():
		return
	SfxPlayer.play("hatch_open")
	# 해치 개방 플래시 · 지면 분출구 2곳 + 데크 1단 방전 구간 2곳(리워크 §8 재배치).
	for entry0 in [[480.0, host.GROUND_Y], [1720.0, host.GROUND_Y], [300.0, 668.0], [1900.0, 668.0]]:
		var h: Array = entry0
		var at := Vector2(float(h[0]), float(h[1]))
		var hatch := Fx.canvas(host, _draw_hatch, 2)
		hatch.position = at
		Fx.spark_shower(host, at + Vector2(0.0, -6.0), 1.1, Color(1.0, 0.76, 0.36))
		Fx.smoke_pop(host, at + Vector2(0.0, -8.0), 1.2, Color(0.30, 0.29, 0.31), at.y)
		var htw := hatch.create_tween()
		htw.tween_property(hatch, "modulate:a", 0.0, 1.2)
		htw.tween_callback(hatch.queue_free)
	# 증기 분출구 2기 · 냉각 설비의 회수 · "내려가면 보상" 자리. plume 620 = 분출 시 옅은
	# 열기둥이 호버 최상단(400)까지 닿는다 · 보스가 P2+ 고도 추적으로 내려온 순간 분출구
	# 기둥 위로 유인하면 과열 실속(카운터플레이). 열기둥은 플레이어 무해(짙은 증기만 위험).
	for entry in [[480.0, 0.0], [1720.0, 0.5]]:
		var e: Array = entry
		var vent := SteamVent.new()
		vent.position = Vector2(float(e[0]), host.GROUND_Y)
		vent.height = 220.0
		vent.plume_height = 620.0
		vent.phase = float(e[1])
		host.add_child(vent)
		_boss_facility_nodes.append(vent)
	# 방전 아크 2구간 · 변전 설비의 회수. 리워크 §8: 지면이 아니라 **정비 데크 1단 위**.
	# "플레이어는 상층에 있는데 바닥 함정이 무의미"(5차 갤러리) · 캠핑 비용이 캠핑 자리에 붙는다.
	# 데크 2단(중앙 꼭대기)은 아크 없음 · 대신 보스 고도 추적·스윕이 경합한다.
	for entry in [[180.0, 420.0, 0.0], [1780.0, 2020.0, 0.5]]:
		var e: Array = entry
		var arc := ElectricArc.new()
		host.add_child(arc)
		arc.setup(float(e[0]), float(e[1]), 668.0, float(e[2]), 1)
		_boss_facility_nodes.append(arc)
	# 학습 회수를 말로 1회 · "지나온 설비가 이 병기의 몸".
	get_tree().create_timer(1.2, false).timeout.connect(func() -> void:
		if is_inside_tree():
			host._show_veil_subtitle(VeilDialogue.banded("시설 장치를 끌어다 쓰고 있습니다. 증기는 바닥에서, 전기는 위쪽 발판에서 나옵니다.", "시설 장치를 끌어다 쓰네요. 증기는 바닥에서, 전기는 위쪽 발판에서 나와요."), 4.2))
	# 카운터플레이 티칭 1회(2026-08-22) · 설비는 보스만의 무기가 아니다.
	# EN: "That machine can't take heat. Drive it over a steam column and it'll stall for a moment."
	# ("기체" = 어려운 한자어 + 증기(氣體) 동음 오독 지적 · 무맥락 검수 1차, 2026-08-23)
	get_tree().create_timer(6.2, false).timeout.connect(func() -> void:
		if is_inside_tree() and boss != null and is_instance_valid(boss):
			host._show_veil_subtitle(VeilDialogue.banded("저 기계는 열에 약합니다. 증기 기둥 위로 몰아넣으면 잠깐 멈춥니다.", "저 기계, 열에 약해요. 증기 기둥 위로 몰아넣으면 잠깐 멈춥니다."), 4.0))

func _clear_facility_hazards() -> void:
	# 즉시 제거 · 노드 바인딩 페이드 트윈이 격파 프레임에서 완주를 보장하지 못했다
	# (2026-08-22 스모크 실측: 0.83s 뒤에도 잔존). 격파 플래시·소등이 이질감을 가린다.
	for n in _boss_facility_nodes:
		if is_instance_valid(n):
			(n as Node).queue_free()
	_boss_facility_nodes.clear()

# 증기 과열 실속(카운터플레이 성공) · 흔들림 + 첫 회에 보상 창을 말로.
var _boss_stall_line_shown: bool = false

# 첫 데크 스윕 예고 해설 1회(2026-08-25 7차 갤러리 "예고가 뭔 의민지 모르겠음") ·
# 붉은 경로선의 뜻(그 높이를 관통)과 대처(그 높이만 벗어나기)를 말로 한 번 짚는다.
var _boss_sweep_line_shown: bool = false

func _on_boss_sweep_telegraphed() -> void:
	if _boss_sweep_line_shown:
		# 실시간 콜(2026-09-11 저녁 · "보스전에 VEIL이 별 도움이 안 된다") · 매 예고마다 짧게 · 첫 설명의 핵심 구절만.
		host._show_veil_subtitle("높이를 바꾸십시오.", 1.4)
		return
	_boss_sweep_line_shown = true
	# 2차 리워크(2패스 · 김 꼬리 · 반환 재조준) 개정 · 무맥락 검수 2차: 주어("적이")를 넣고 배너·패치 노트와 같은 "돌진"으로 부른다 ·
	# 42음절 안팎이라 표시 5.5s. EN: "It charges along the red line, leaving steam. It turns at the wall and aims again, so
	#      move up or down."
	host._show_veil_subtitle(VeilDialogue.banded("적이 붉은 선 높이로 돌진합니다. 지나간 자리엔 김이 남습니다. 벽에서 돌아올 때 다시 겨누니, 높이를 바꾸십시오.", "적이 붉은 선 높이로 돌진해요. 지나간 자리엔 김이 남고, 벽에서 돌아올 때 한 번 더 겨누죠. 높이만 바꾸면 돼요."), 5.5)

func _on_boss_overheat_stalled() -> void:
	host._camera_shake(4.0, 0.2)
	if _boss_stall_line_shown:
		return
	_boss_stall_line_shown = true
	# EN: "It took the steam head-on. It's lost control and it's sinking. Shoot now."
	# (바닥 설비의 증기 기둥을 맞은 것이라 "증기"라고 부른다. SENTINEL 이 스스로 뿜는 것은 "김"이다)
	# 화면에 없는 부품 이름을 부르지 않고, 보스 위에 뜨는 글("과열로 멈춤")과 어긋나지 않게 말한다(무맥락 검수, 2026-08-23).
	host._show_veil_subtitle(VeilDialogue.banded("증기를 그대로 뒤집어썼습니다. 제어를 잃고 가라앉습니다. 지금 쏘십시오.", "증기를 제대로 뒤집어썼어요. 지금 쏘세요."), 3.4)

# 첫 열 방출(2차 리워크 · 배기 해설 대체) · 김의 "왜"와 대처(바로 밑·양옆 비우기)를 한 번은 말로.
# EN: "When its body heats up, it vents steam below and to both sides. Get clear of there."
func _on_boss_purge_started() -> void:
	if _boss_purge_line_shown:
		host._show_veil_subtitle("밑과 양옆에서 비키십시오.", 1.4)
		return
	_boss_purge_line_shown = true
	host._show_veil_subtitle(VeilDialogue.banded("몸체가 달아오르면 밑과 양옆으로 김을 뿜습니다. 그 자리에서 비키십시오.", "몸체가 달아오르면 밑과 양옆으로 김을 뿜어요. 그 자리만 비키면 돼요."), 4.0)

# 첫 잔류 불. EN: "Fire stays where the bombs land. Keep off that platform until it burns out."
func _on_boss_fire_patch_ignited(_pos: Vector2) -> void:
	if _boss_fire_line_shown:
		return
	_boss_fire_line_shown = true
	host._show_veil_subtitle(VeilDialogue.banded("폭탄이 떨어진 자리에 불이 남습니다. 꺼질 때까지 그 발판은 쓰지 마십시오.", "폭탄이 떨어진 자리에 불이 남아요. 꺼질 때까지만 그 발판을 피하세요."), 3.4)

# P4 급습 슬램 · 짧은 흔들림(연출만 · 피해는 보스).
func _on_boss_lunge_slam(_pos: Vector2) -> void:
	host._camera_shake(10.0, 0.3)

# 자폭 폭발(위장·진짜 공통) · 플래시 1회(screen_fx 게이트 · 광과민) + 흔들림 + SFX. 위장이면 시설 조명 1밴드 소등(암전 1.0s)
# 낙석 예고 자막은 카운트다운이 시작될 때 미리 나온다(_on_boss_self_destruct_started).
func _on_boss_detonated(_pos: Vector2, is_final: bool) -> void:
	if GameState.screen_fx_enabled:
		host._screen_flash(Color(1.0, 0.55, 0.25, 0.35), 0.08, 0.5)
		_flash_count += 1
	host._camera_shake(18.0, 0.6)
	SfxPlayer.play("bomb_explode", 0.0)
	SfxPlayer.play("hatch_open", -4.0, 1.0, "blast_layer")   # 폭발에 겹치는 쇳소리. 소리 자막은 "폭발" 하나면 된다
	if is_final or GameState.story_mode:
		return
	# 암전 · 화면 위 어둠 한 밴드가 1.0s 머물고 재점화 0.6s 동안 걷힌다(BLACKOUT_DURATION + REIGNITE_RAMP).
	var dark_layer := CanvasLayer.new()
	dark_layer.layer = 12
	host.add_child(dark_layer)
	var dark := ColorRect.new()
	dark.color = Color(0.0, 0.0, 0.02, 0.0)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark_layer.add_child(dark)
	var tw := dark.create_tween()
	tw.tween_property(dark, "color:a", 0.55, 0.2)
	tw.tween_interval(BossSentinel.BLACKOUT_DURATION - 0.2)
	tw.tween_property(dark, "color:a", 0.0, BossSentinel.REIGNITE_RAMP)
	tw.tween_callback(dark_layer.queue_free)
	# 낙석 예고 자막은 첫 자폭 카운트다운 시작 시점(_on_boss_self_destruct_started)으로 옮겼다. 폭발 뒤 0.3s에 띄우면
	# 재점화 자막(폭발 +1.0s)과 겹쳐 두 pill이 동시에 보이고, 마커 0.9s가 읽기도 전에 지나간다(수정 1회차).

# ─── 보스 인트로 컷씬(2026-08-10 사용자 제안) · Violet Signal 빌드업(0~25s)에 맞춘 대사 비트 ───
# 보스 AI 정지(intro_hold) + 전투 입력 잠금 + 레터박스 + SENTINEL/VEIL 대사. 점프/사격/확인 키로
# 스킵 가능, 스킵·재도전 시 BGM을 비트 시작(25s)으로 점프해 늘어짐 방지. 대사=플레이스홀더(사용자 재작성).
const BOSS_INTRO_MUSIC_KICK: float = 25.0
# 스킵은 이벤트 기반(Stage._input → _boss_intro_input) · 폴링(is_action_just_pressed)은 코루틴 재개 순서에 따라 한 프레임짜리
# just-pressed를 놓칠 수 있다(하니스에서 합성 입력 미검출로 확인, 2026-08-10).
var _boss_intro_active: bool = false
var _boss_intro_skip: bool = false

# 등장 장면의 카메라. 보스는 요원보다 한참 위에 매달려 있어서, 요원을 비추는 카메라로는 머리가 위쪽 검은 띠와 글상자에 가려
# 팔만 보였다(2026-12-25). 불이 꺼진 사이에 보스 쪽으로 옮겨 조금 당겨 비추고, 싸움이 시작되기 전에 요원에게 돌아온다.
const INTRO_ZOOM: float = 1.22
const INTRO_NEAR: float = 1.42                     # 말이 오가는 동안 여기까지 천천히 다가간다
const INTRO_CREEP: float = 15.0
const INTRO_LOOK: Vector2 = Vector2(0.0, -26.0)    # 글상자가 위에 뜨므로 보스를 화면 가운데보다 조금 아래에 둔다
const INTRO_HOME: float = 1.1                      # 요원에게 돌아오는 시간
var _cam_away: bool = false
var _cam_seat: Vector2 = Vector2.ZERO
var _cam_zoom: Vector2 = Vector2.ONE              # 돌아갈 배율. 싸움의 카메라(_frame_boss)가 바라는 값이라 돌아온 뒤에 다시 움직이지 않는다
var _cam_tw: Tween = null

func _look_at_boss(sec: float) -> void:
	var cam: Camera2D = host.camera
	if cam == null or cam.top_level or _boss_intro_skip:
		return
	_cam_away = true
	_cam_seat = cam.position
	if _frame_near == 0.0:
		_frame_near = cam.zoom.x
	var from: Vector2 = cam.get_screen_center_position()
	cam.position_smoothing_enabled = false
	cam.top_level = true
	cam.global_position = from
	cam.reset_physics_interpolation()
	_cam_go(boss.global_position + INTRO_LOOK, Vector2.ONE * INTRO_ZOOM, sec)
	_cam_tw.chain().tween_property(cam, "zoom", Vector2.ONE * INTRO_NEAR, INTRO_CREEP).set_trans(Tween.TRANS_LINEAR)

func _look_home(sec: float) -> void:
	if not _cam_away:
		return
	_cam_away = false
	var cam: Camera2D = host.camera
	if not is_inside_tree() or not is_instance_valid(cam) or not is_instance_valid(host.player):
		return                             # 등장 도중에 방을 떠났다
	_cam_zoom = Vector2.ONE * _frame_want(cam)
	var half: Vector2 = host.get_viewport().get_visible_rect().size * 0.5 / _cam_zoom
	var want: Vector2 = (host.player as Node2D).global_position + _cam_seat
	want.x = clampf(want.x, float(cam.limit_left) + half.x, maxf(float(cam.limit_left) + half.x, float(cam.limit_right) - half.x))
	want.y = clampf(want.y, float(cam.limit_top) + half.y, maxf(float(cam.limit_top) + half.y, float(cam.limit_bottom) - half.y))
	_cam_go(want, _cam_zoom, sec)
	_cam_tw.chain().tween_callback(_cam_back)

# 매달린 보스의 바로 앞에 경험치 보석이 놓여 있어서, 가까이 비추면 몸에 박힌 초록 눈처럼 보인다. 등장하는 동안만 감춘다.
func _show_loot(on: bool) -> void:
	for kind in ["exp_orb", "hp_orb"]:
		for n in get_tree().get_nodes_in_group(kind):
			(n as CanvasItem).visible = on

func _cam_go(to: Vector2, zoom: Vector2, sec: float) -> void:
	if _cam_tw != null and _cam_tw.is_valid():
		_cam_tw.kill()
	_cam_tw = create_tween()
	_cam_tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_cam_tw.tween_property(host.camera, "global_position", to, sec)
	_cam_tw.tween_property(host.camera, "zoom", zoom, sec)

func _cam_back() -> void:
	var cam: Camera2D = host.camera
	cam.top_level = false
	cam.position = _cam_seat
	cam.zoom = _cam_zoom
	cam.position_smoothing_enabled = true
	cam.reset_physics_interpolation()
	cam.reset_smoothing()

# Stage._input이 매 이벤트를 그대로 넘긴다(입력 처리 순서는 Stage 자리 유지).
func _boss_intro_input(event: InputEvent) -> void:
	if _boss_intro_active and not _boss_intro_skip:
		if event.is_action_pressed("jump") or event.is_action_pressed("attack") \
				or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_skip") \
				or OrientationGuard.is_tap(event):
			_boss_intro_skip = true
			host.get_viewport().set_input_as_handled()

func _play_boss_intro() -> void:
	if boss == null or not is_instance_valid(boss):
		return
	if GameState.story_mode:
		return
	if GameState.boss_intro_seen_run:
		# 죽고 재도전 · 인트로 반복은 늘어진다. 음악이 아직 빌드업 구간일 때만 비트로 점프.
		if BgmPlayer.get_current_position() < BOSS_INTRO_MUSIC_KICK:
			BgmPlayer.seek_current(BOSS_INTRO_MUSIC_KICK)
		return
	GameState.boss_intro_seen_run = true
	_boss_intro_active = true
	_boss_intro_skip = false
	boss.set("intro_hold", true)
	host.subtitles.band(true)
	_show_loot.call_deferred(false)         # 보석은 보스보다 늦게 놓인다
	GameState.restrict_combat_input = true
	# 레터박스 상하 바 · 시네마틱 신호.
	var bars := CanvasLayer.new()
	bars.layer = 30
	host.add_child(bars)
	host.hud.cinema(true)
	# 띠는 화면 변에 붙여 둔다. 터치 기기는 장면이 열린 다음 프레임에 화면 배율이 바뀌므로,
	# 크기를 한 번 읽어 정하면 띠가 화면 끝까지 닿지 않는다.
	for is_top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color(0.0, 0.0, 0.0, 0.92)
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if is_top else Control.PRESET_BOTTOM_WIDE)
		bar.offset_top = 0.0 if is_top else -64.0
		bar.offset_bottom = 64.0 if is_top else 0.0
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.modulate.a = 0.0
		bars.add_child(bar)
		var tw := bar.create_tween()
		tw.tween_property(bar, "modulate:a", 1.0, 0.5)
	_run_boss_intro_beats(bars)

# 대사 비트 · 무대 연출(~4.3s) + 대사(~19s)가 미스킵 시 전투 개시를 음악 킥(25s)에 맞춘다.
func _run_boss_intro_beats(bars: CanvasLayer) -> void:
	# 무대 연출(리워크 2026-08-22 · sentinel_rework §3): 소등 → 격납 셔터 개방 → 조명 순차 점등.
	# "최종 방어선의 연극"에 걸맞은 등장 · 재도전은 _play_boss_intro의 seen_run 가드가 건너뛴다.
	var skipped: bool = await _boss_intro_stagecraft(bars)
	if not skipped:
		host._show_boss_alert("미등록 인원 1명 감지. 출입 권한 없음.", Color(1.0, 0.45, 0.40), 5.0, "SENTINEL")
		skipped = await _boss_intro_wait(4.8)
	if not skipped:
		host._show_boss_alert("격리 장비 SENTINEL 기동.", Color(1.0, 0.45, 0.40), 5.0, "SENTINEL")
		boss.set("waking", 1)
		host._camera_shake(3.0, 0.5)
		skipped = await _boss_intro_wait(4.8)
	if not skipped:
		# "커요"만 쓰면 주어 실종(사용자 지적 2026-08-10) · 대상을 명시.
		host._show_veil_subtitle(VeilDialogue.banded("적 몸통 양쪽에 빨간불이 켜지면 곧 공격이 옵니다. 먼저 피하고, 그다음에 쏘십시오.", "적 몸통 양쪽에 빨간불이 켜지면 곧 공격이 와요. 먼저 피하고, 그다음에 쏘세요."), 5.4)
		# 말하는 그 불을 실제로 켜 보인다
		skipped = await _boss_intro_wait(0.6)
		if not skipped:
			boss.set("waking", 3)
			skipped = await _boss_intro_wait(2.4)
		if not skipped:
			boss.set("waking", 1)
			skipped = await _boss_intro_wait(2.6)
	if not skipped:
		host._show_boss_alert("퇴거 불응. 제거 개시.", Color(1.0, 0.30, 0.28), 3.0, "SENTINEL")
		boss.set("waking", 2)
		host._camera_shake(7.0, 0.8)
		skipped = await _boss_intro_wait(3.3 - INTRO_HOME)
	if not skipped:
		_look_home(INTRO_HOME)             # 요원이 화면에 돌아온 다음에 조작을 돌려준다
		skipped = await _boss_intro_wait(INTRO_HOME + 0.1)
	_end_boss_intro(bars, skipped)

# 무대 연출 · 소등(0.5) → 격납 셔터 두 판이 갈라짐(1.2) → 조명 3개 순차 점등(1.35) →
# 어둠 걷힘(0.8). 전부 스킵 가능. 요소는 bars 레이어 자식이라 _end_boss_intro 정리에 편승.
func _boss_intro_stagecraft(bars: CanvasLayer) -> bool:
	var mid_x: float = 0.0
	# 소등 · 시설 조명이 죽는다.
	var dark := ColorRect.new()
	dark.color = Color(0.01, 0.01, 0.03, 0.0)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars.add_child(dark)
	bars.move_child(dark, 0)   # 레터박스 바 아래
	var tw := dark.create_tween()
	tw.tween_property(dark, "color:a", 0.74, 0.5)
	_look_at_boss(1.0)
	var skipped: bool = await _boss_intro_wait(1.0)
	# 격납 셔터 · 화면 상부 중앙의 두 판이 좌우로 갈라진다.
	if not skipped:
		mid_x = host.get_viewport().get_visible_rect().size.x * 0.5   # 화면 배율이 자리 잡은 뒤에 잰다
		SfxPlayer.play("hatch_open")
		host._camera_shake(4.0, 0.3)
		for side in [-1, 1]:
			var panel := shutter_panel(int(side))
			panel.position = Vector2(mid_x, 70.0)
			bars.add_child(panel)
			var ptw := panel.create_tween()
			ptw.tween_property(panel, "position:x", panel.position.x + 280.0 * float(side), 1.0) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
			ptw.parallel().tween_property(panel, "modulate:a", 0.4, 1.0)
		skipped = await _boss_intro_wait(1.2)
	# 실루엣 점등 · 조명 3개가 순차로 켜져 거대한 것을 비춘다.
	if not skipped:
		for i in 3:
			SfxPlayer.play("boss_alert_text", -8.0)
			var cone := spot_cone(mid_x + float(i - 1) * 130.0)
			cone.modulate.a = 0.0
			bars.add_child(cone)
			bars.move_child(cone, 1)   # 위아래 검은 띠보다 뒤
			var ct := cone.create_tween()
			ct.tween_property(cone, "modulate:a", 1.0, 0.25)
			skipped = await _boss_intro_wait(0.45)
			if skipped:
				break
	# 어둠 걷힘 · 경보와 함께 전장 조명 복구.
	var out := dark.create_tween()
	out.tween_property(dark, "color:a", 0.0, 0.8)
	if not skipped:
		skipped = await _boss_intro_wait(0.6)
	return skipped

# 지면과 데크의 해치가 열리는 틈으로 새는 빛
func _draw_hatch(ci: Node2D) -> void:
	Fx.shape(ci, FxRecipes.K_GLOW, Vector2(0.0, -6.0), Vector2(104.0, 30.0), Color(1.0, 0.70, 0.30, 0.75))
	Fx.shape(ci, FxRecipes.K_CORE, Vector2(0.0, -2.0), Vector2(64.0, 2.6), Color(1.0, 0.74, 0.34, 1.0))

# 격납 셔터 한 판(300x330). 맞물리는 자리가 x 0이고, side가 -1이면 왼쪽, 1이면 오른쪽 판이다.
# 구운 격납고에서는 그 방의 덧문을 구운 그림을 쓴다. 치수와 원점이 같아서 여닫는 연출은 그대로다.
static func shutter_panel(side: int) -> Node2D:
	if BakedRoom.live != null:
		var baked: Node2D = BakedRoom.live.loose("leaf_l" if side < 0 else "leaf_r")
		if baked != null:
			return baked
	var n := Node2D.new()
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var p := MeshPainter.new()
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.10)
	var x0: float = -300.0 if side < 0 else 0.0
	p.rect_v(x0, 0.0, 300.0, 330.0, Color(0.175, 0.195, 0.235), Color(0.085, 0.095, 0.120))
	p.rect(x0, 0.0, 300.0, 2.0, Color(0.42, 0.46, 0.54))
	# 위아래로 움푹 들어간 판 둘과 그 안의 세로 골
	var px: float = x0 + (14.0 if side < 0 else 34.0)
	for i in 2:
		var y: float = 16.0 + 168.0 * float(i)
		p.rect(px, y, 252.0, 130.0, Color(0.030, 0.034, 0.046))
		p.rect_v(px + 3.0, y + 4.0, 246.0, 123.0, Color(0.085, 0.096, 0.122), Color(0.135, 0.152, 0.188))
		for j in 6:
			p.rect_h(px + 16.0 + 40.0 * float(j), y + 10.0, 14.0, 111.0, Color(0.205, 0.228, 0.275), Color(0.090, 0.100, 0.126))
		p.rect(px, y + 130.0, 252.0, 1.5, Color(0.33, 0.37, 0.44))
	# 가운데를 가로지르는 보강 들보
	p.rect(x0, 180.0, 300.0, 5.0, Color(0.030, 0.034, 0.046))
	p.rect_v(x0, 149.0, 300.0, 31.0, Color(0.265, 0.295, 0.350), Color(0.140, 0.156, 0.192))
	p.rect(x0, 149.0, 300.0, 1.5, Color(0.47, 0.52, 0.60))
	for i in 6:
		p.disc(Vector2(px + 23.0 + 41.0 * float(i), 164.5), 3.2, Color(0.075, 0.084, 0.106))
		p.disc(Vector2(px + 22.4 + 41.0 * float(i), 163.7), 2.4, Color(0.40, 0.44, 0.51))
	# 맞물리는 날: 노랑과 검정 빗금을 두른 두꺼운 테
	var ex: float = -22.0 if side < 0 else 0.0
	p.rect(ex, 0.0, 22.0, 330.0, Color(0.055, 0.055, 0.060))
	for i in 9:
		var y2: float = 4.0 + 37.0 * float(i)
		var slant: float = 14.0 * float(side)
		p.poly(PackedVector2Array([Vector2(ex, y2 + 7.0 - slant * 0.5), Vector2(ex + 22.0, y2 + 7.0 + slant * 0.5), Vector2(ex + 22.0, y2 + 23.0 + slant * 0.5), Vector2(ex, y2 + 23.0 - slant * 0.5)]), Color(0.56, 0.42, 0.13))
	p.rect(-1.5 if side < 0 else 0.0, 0.0, 1.5, 330.0, Color(0.46, 0.50, 0.58))
	p.commit(n, 0, "Shutter")
	return n

# 위에서 내리쬐는 조명 하나. 등 쪽이 밝고 아래와 양옆으로 스러진다.
static func spot_cone(cx: float) -> Node2D:
	var n := Node2D.new()
	n.position = Vector2(cx, -10.0)
	var paint: Callable = func(ci: Node2D) -> void:
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		var idx := PackedInt32Array()
		var rows: Array[float] = [0.0, 0.3, 0.65, 1.0]
		var fall: Array[float] = [0.42, 0.24, 0.10, 0.0]
		for r in 4:
			for c in 5:
				var u: float = float(c) * 0.5 - 1.0
				pts.append(Vector2(u * lerpf(28.0, 132.0, rows[r]), 350.0 * rows[r]))
				cols.append(Color(0.80, 0.90, 1.0, fall[r] * (1.0 - absf(u))))
				if r > 0 and c > 0:
					var o: int = (r - 1) * 5 + c - 1
					idx.append_array(PackedInt32Array([o, o + 1, o + 5, o + 1, o + 6, o + 5]))
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, cols)
		Fx.shape(ci, FxRecipes.K_GLOW, Vector2(0.0, 6.0), Vector2(74.0, 34.0), Color(0.86, 0.94, 1.0, 0.8))
	Fx.canvas(n, paint)
	return n

# sec 동안 대기 · _boss_intro_input이 세운 스킵 플래그를 매 프레임 확인. 스킵 시 true.
# (씬 전환/보스 소멸 시에도 안전 종료.)
func _boss_intro_wait(sec: float) -> bool:
	var t: float = 0.0
	while t < sec:
		await get_tree().process_frame
		if not is_inside_tree() or boss == null or not is_instance_valid(boss):
			return true
		if not get_tree().paused:
			t += get_process_delta_time()
		if _boss_intro_skip:
			return true
	return false

func _end_boss_intro(bars: CanvasLayer, skipped: bool) -> void:
	_boss_intro_active = false
	_look_home(0.22)                       # 장면을 건너뛴 때만 남아 있다
	host.subtitles.band(false)
	_show_loot(true)
	host.hud.cinema(false)
	GameState.restrict_combat_input = false
	if boss != null and is_instance_valid(boss):
		boss.set("intro_hold", false)
	if skipped:
		BgmPlayer.seek_current(BOSS_INTRO_MUSIC_KICK)
	if bars != null and is_instance_valid(bars):
		for c in bars.get_children():
			if c is CanvasItem:
				var tw := (c as CanvasItem).create_tween()
				tw.tween_property(c, "modulate:a", 0.0, 0.4)
		var cleanup := bars.create_tween()
		cleanup.tween_interval(0.5)
		cleanup.tween_callback(bars.queue_free)

func _on_boss_self_destruct_started() -> void:
	# 화면 전체 경고 · 위 가운데의 카운트다운
	boss_self_destruct_timer_t = 0.0
	boss_self_destruct_layer = CanvasLayer.new()
	boss_self_destruct_layer.layer = 23
	host.add_child(boss_self_destruct_layer)
	# 붉은 비네트
	var rect := ColorRect.new()
	rect.color = Color(0.95, 0.20, 0.20, 0.18)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_self_destruct_layer.add_child(rect)
	# 펄스 · 위험 신호
	var tw := rect.create_tween()
	tw.set_loops()
	tw.tween_property(rect, "color:a", 0.32, 0.4)
	tw.tween_property(rect, "color:a", 0.10, 0.4)
	# 남은 시간과 피하는 법 · 보스가 화면 가운데에 있어 가운데에 두면 보스 위에 박혀 보인다.
	# 판정 = 붉은 띠(y ≥ 900) 안 전부 3 · 거리 무관(§9.8). EN: "Get above the red band"
	boss_self_destruct_plate = CountPlate.of("SENTINEL OVERLOAD", Color(1.0, 0.85, 0.30), "붉은 띠 위로 올라가십시오")
	boss_self_destruct_plate.set_time(BossSentinel.SELF_DESTRUCT_TIME)
	host.hud.strip.add_child(boss_self_destruct_plate)
	if GameState.story_mode or boss == null or not is_instance_valid(boss):
		return
	if boss.get("_fake_destruct_done"):
		# 두 번째(진짜) 자폭 · 위장을 한 번 본 플레이어에게 이번이 진짜임을 말로. 띠 위(y < 900)면 피해 0이라 "더 높이"는
		# 없는 지시(수정 1회차 삭제). EN: "This time it's real. Get above the red band."
		host._show_veil_subtitle(VeilDialogue.banded("이번에는 진짜입니다. 붉은 띠 위로 올라가십시오.", "이번에는 진짜예요. 붉은 띠 위로 올라가세요."), 3.0)
	elif not _boss_debris_line_shown:
		# 첫 자폭 · 폭발 뒤 낙석(상층 발판 4곳 주황 마커 0.9s → 덩이)을 카운트다운(SELF_DESTRUCT_TIME) 동안 미리 알린다. 폭발 직후에
		# 띄우던 것을 앞당김: 재점화 자막과 겹치지 않고, 마커가 뜨기 전에 읽힌다. 급습 마커(붉은 타원)와 구분되게 색으로
		# 지칭. EN: "When it blows, debris comes down from the ceiling. If you see an orange mark, get off that
		#      platform."
		_boss_debris_line_shown = true
		host._show_veil_subtitle(VeilDialogue.banded("적이 터지면 천장에서 잔해가 떨어집니다. 주황 표시가 뜨면 그 발판에서 비키십시오.", "적이 터지면 천장에서 잔해가 떨어져요. 주황 표시가 뜨는 발판만 피하세요."), 4.2)

func _on_boss_self_destruct_disarmed() -> void:
	if boss_self_destruct_layer != null and is_instance_valid(boss_self_destruct_layer):
		boss_self_destruct_layer.queue_free()
		boss_self_destruct_layer = null
	if boss_self_destruct_plate != null and is_instance_valid(boss_self_destruct_plate):
		boss_self_destruct_plate.queue_free()
		boss_self_destruct_plate = null
	# 위장 자폭 재점화(보스 생존) vs 진짜 사망 · 같은 시그널이라 생존 여부로 가른다.
	var b: Node = get_tree().get_first_node_in_group("boss")
	if b != null and is_instance_valid(b) and not bool(b.get("dead")):
		# 페이즈 재시작 체크포인트 4 = 재점화부터(§9.14-11).
		GameState.boss_phase_reached = maxi(GameState.boss_phase_reached, 4)
		# 급습 마커 = 붉은 타원 · 낙석의 주황 표시와 다른 색으로 부른다(같은 "그림자"로 부르면 첫 플레이어가 둘을 못 가른다).
		# EN: "It was a trick. It's getting back up. If a red mark shows up under you, move."
		host._show_veil_subtitle(VeilDialogue.banded("속임수였습니다. 다시 떠오릅니다. 발밑에 붉은 표시가 생기면 비키십시오.", "속임수였네요. 다시 떠올라요. 발밑에 붉은 표시가 생기면 비키세요."), 3.6)

func _on_boss_killed(at_position: Vector2) -> void:
	# 요원이 먼저 쓰러졌으면 이긴 것이 아니다. 도달한 단계를 지우지 않아야 그 단계부터 다시 싸운다.
	if host._death_beat_active:
		return
	GameState.boss_phase_reached = 0   # 정복 · 페이즈 체크포인트 해제(지속 플래그 경계 원칙)
	_fade_spotlights()
	# Boss는 ARENA enemy_clear에 자연스럽게 잡히도록 wave_idx=-1로 처리하되,
	# 추가로 VEIL 보스 처치 대사 시퀀스를 깔아준다.
	host._on_enemy_killed(at_position, -1)
	if boss_clear_dialogue_played:
		return
	boss_clear_dialogue_played = true
	# 리워크(§3 격파): 소환 설비 정리 + "순순한 셧다운" · 조명이 위에서부터 순차 소등되고
	# 옅은 어둠이 reveal까지 잔류. 저항 없는 소등이 "너무 쉽게 무너졌다"는 위화감을 만들고,
	# 곧이은 라이벌 첫 발화(_play_sentinel_reveal)가 그 위화감을 회수한다.
	_clear_facility_hazards()
	if not GameState.story_mode:
		var off_layer := CanvasLayer.new()
		off_layer.layer = 12
		host.add_child(off_layer)
		var vs: Vector2 = host.get_viewport().get_visible_rect().size
		for i in 3:
			var band := ColorRect.new()
			band.color = Color(0.0, 0.0, 0.02, 0.0)
			band.position = Vector2(0.0, vs.y * float(i) / 3.0)
			band.size = Vector2(vs.x, vs.y / 3.0 + 1.0)
			band.mouse_filter = Control.MOUSE_FILTER_IGNORE
			off_layer.add_child(band)
			var btw := band.create_tween()
			btw.tween_interval(0.35 * float(i))
			btw.tween_property(band, "color:a", 0.26, 0.4)
	# 보스 HP 바 페이드아웃
	if boss_bar != null and is_instance_valid(boss_bar):
		boss_bar.leave()
	# §7 SENTINEL = 페이크 보스 reveal · "이긴 순간을 이긴 것 같지 않게". 예전 자신만만한 처치 대사
	# ("처리됐어요, 회수해요") 대신, 정적 한 박자 → 라이벌 VEIL 첫 발화(§1 맹점의 실연) → 내 VEIL 동요.
	# 승리 챔은 _begin_clear_sequence(lab)에서 억제되고, 회수(문서+처리선택)는 reveal이 끝난 뒤 이어진다.
	# (BossSentinel은 §7대로 3막 페이크 보스로 잔류. 대사=플레이스홀더 §7 예시 · 사용자 검토/재작성.)
	_play_sentinel_reveal()

# §7 SENTINEL reveal 시퀀스 · 정적 → 라이벌 첫 발화(바이올렛, 화자 불명) → 내 VEIL 동요.
# 완료 시 _sentinel_reveal_done을 켜, _begin_clear_sequence가 회수 단계로 넘어가도록 게이트한다.
func _play_sentinel_reveal() -> void:
	# 정적 한 박자 · stage_clear_chime은 lab에서 억제됨(보스 죽는 소리만 여운).
	await get_tree().create_timer(1.2, false).timeout
	if not is_inside_tree():
		return
	# reveal = 컷씬(2026-08-23) · 정지 화면(쓰러진 SENTINEL) 위에서 두 줄을 읽는다.
	# 라이벌 첫 발화 · 화자 불명(정체는 14-1에서 공개). 재작성(2026-08-22 사용자 "'시설이
	# 내민 손끝' 너무 이상함"): 은유 전면 폐기, 잡은 것의 실체(경비 장비)를 그대로 말하고
	# "진짜 상대"의 존재만 남긴다. 승리를 깎아내리는 첫 목소리라는 비트는 유지.
	# EN: "Nicely done, Agent. That was just a machine I left by the door. The drive is further in. Take your time."
	# 내 VEIL 동요 · §1 맹점 테마의 첫 실연(2026-08-14: 감정 직진술 대신 말끝 흐림).
	host._play_story_dialogue([
		{"who": "rival", "text": "수고하셨습니다, 요원. 그건 문 앞에 세워 둔 경비 장비입니다.\n드라이브는 더 안쪽에 있습니다. 천천히 오십시오."},
		{"who": "veil", "mood": "worry", "text": "방금 그 목소리는 제 회선으로 들어왔는데, 제 목록에 없는 상대입니다.\n언제부터 듣고 있었는지도 모르겠습니다."},
	], _finish_sentinel_reveal)

func _finish_sentinel_reveal() -> void:
	_sentinel_reveal_done = true

# §7 복선 · 보스전 중 가끔(랜덤 간격) 거짓-렌더 tell과 같은 붉은-바이올렛 지직거림을 보스에 흘린다.
# 처치 대사 시작(boss_clear_dialogue_played) 후엔 멈춘다. 타이머는 보스 자식이라 보스와 함께 free.
func _start_boss_glitch_foreshadow() -> void:
	if boss == null or not is_instance_valid(boss):
		return
	var timer := Timer.new()
	timer.one_shot = false
	timer.wait_time = randf_range(7.0, 12.0)
	boss.add_child(timer)
	timer.timeout.connect(func() -> void:
		if boss == null or not is_instance_valid(boss) or boss_clear_dialogue_played:
			return
		_boss_glitch_flash()
		timer.wait_time = randf_range(7.0, 12.0)
	)
	timer.start()

# 짧은 붉은-바이올렛 지직거림 오버레이(거짓 렌더 tell과 같은 톤)를 보스 위에 잠깐 얹는다.
# modulate 기반이 아니라 별도 오버레이 노드라 보스 피격/페이즈 플래시와 충돌하지 않는다(known_issues).
func _boss_glitch_flash() -> void:
	if not GameState.screen_fx_enabled:
		return
	if boss == null or not is_instance_valid(boss):
		return
	var g := Node2D.new()
	g.z_index = 40
	g.global_position = (boss as Node2D).global_position
	host.add_child(g)
	for i in range(5):
		var r := ColorRect.new()
		var viol: bool = i % 2 == 0
		r.color = Color(0.72, 0.42, 1.0, 0.42) if viol else Color(1.0, 0.20, 0.32, 0.46)
		var ox: float = randf_range(-10.0, 10.0)
		var oy: float = randf_range(-118.0, 10.0)
		r.position = Vector2(-70.0 + ox, oy)
		r.size = Vector2(140.0, randf_range(6.0, 13.0))
		g.add_child(r)
	var tw := g.create_tween()
	tw.tween_interval(0.26)
	tw.tween_property(g, "modulate:a", 0.0, 0.14)
	tw.tween_callback(g.queue_free)

# 매 프레임 · Stage._process가 부른다. HP바 갱신 + 자폭 카운트다운 라벨.
func _tick_boss(delta: float) -> void:
	if boss == null or not is_instance_valid(boss):
		return
	_refresh_boss_hp_bar()
	_frame_boss(delta)
	# 자폭 카운트다운 라벨 갱신
	if boss_self_destruct_plate != null and is_instance_valid(boss_self_destruct_plate):
		if bool(boss.get("self_destruct_active")):
			boss_self_destruct_timer_t = float(boss.get("self_destruct_t"))
			boss_self_destruct_plate.set_time(BossSentinel.SELF_DESTRUCT_TIME - boss_self_destruct_timer_t)

# ─── 보스와 요원을 한 화면에 담기 ───
# 첫 단계의 보스는 높이 500 에 떠 있는데, 요원이 바닥에 서면 화면의 위 끝이 453 이라 몸이 체력 바 뒤로 들어갔다.
# 보스의 높이는 데크에서 쏜 탄이 닿는 높이라 옮길 수 없다. 그래서 가려질 때만 둘 다 보일 만큼 카메라가 천천히 물러난다.
# 여럿을 함께 담는 카메라의 흔한 해법이다(Itay Keren, "Scroll Back", GDC 2015).
const FRAME_FAR: float = 0.76          # 높이 720 화면의 한계. 이보다 더 물러나면 인물이 작아져 읽기 어렵다
const FRAME_HEAD: float = 128.0        # 보스의 가운데가 화면 위에서 이만큼 내려와 있어야 머리가 체력 바에 가리지 않는다
var _frame_near: float = 0.0           # 방이 정한 평소 배율

func _frame_boss(delta: float) -> void:
	var cam: Camera2D = host.camera
	if cam == null or not is_instance_valid(cam) or host.player == null or host._death_beat_active or cam.top_level:
		return                             # top_level 은 등장 장면이 카메라를 데려간 동안이다
	if _frame_near == 0.0:
		_frame_near = cam.zoom.x
	var z: float = lerpf(cam.zoom.x, _frame_want(cam), 1.0 - exp(-1.8 * delta))
	cam.zoom = Vector2(z, z)

func _frame_want(cam: Camera2D) -> float:
	if not is_instance_valid(boss):
		return _frame_near
	var h: float = host.get_viewport_rect().size.y
	var by: float = (boss as Node2D).global_position.y
	var py: float = host.player.global_position.y
	# 카메라는 요원을 따라가되 방의 아래 끝을 넘지 않는다. 두 경우 가운데 덜 물러나도 되는 쪽을 고른다.
	var low: float = (h - FRAME_HEAD) / maxf(1.0, float(cam.limit_bottom) - by)
	var free: float = (h * 0.5 - FRAME_HEAD) / (py - by) if py > by else INF
	# 터치 화면은 글자를 키우느라 보이는 높이가 720 보다 낮다. 화면에서 인물이 차지하는 크기가 같도록 한계도 낮춘다.
	var far: float = minf(FRAME_FAR * minf(1.0, h / 720.0), _frame_near)
	return clampf(maxf(low, free), far, _frame_near)

# ─── 추적 스포트라이트(2026-09-11 저녁 · 사용자 "등장 연출의 스포트라이트를 보스전 내내 적용해 보자") ───
# 인트로에서 켜진 조명 3개가 꺼지지 않고 보스를 따라다닌다: 천장(y 40)에 고정된 세 광원이 보스 위치로
# 원뿔을 내리고, 보스 발밑에 옅은 광원 타원. 판정 없음 · 격파 시 페이드. 알파는 낮게(0.09) 두어
# 광과민·가독을 해치지 않는다. 인트로의 화면 공간 원뿔(bars 레이어)과 달리 월드 공간이라 카메라 추적에 맞다.
var _spotlights: Array = []

class _BossSpotlight extends Node2D:
	var target: Node = null
	var apex_dx: float = 0.0
	const APEX_Y: float = 40.0
	func _ready() -> void:
		z_index = -1   # 보스 뒤에 깔린다. 앞에 두면 빛기둥 세 겹이 몸을 뿌옇게 덮는다
	func _process(_delta: float) -> void:
		queue_redraw()
	# 빛기둥은 등 쪽이 밝고 내려올수록 옅어지며, 양옆 가장자리는 투명하게 풀린다. 또렷한 사다리꼴로 보이지 않게 한다.
	func _draw() -> void:
		if target == null or not is_instance_valid(target) or bool(target.get("dead")):
			return
		var tp: Vector2 = to_local((target as Node2D).global_position)
		var apex := Vector2(tp.x + apex_dx, APEX_Y)
		var top := Color(0.85, 0.92, 1.0, 0.17)
		var low := Color(0.85, 0.92, 1.0, 0.035)
		var none := Color(0.85, 0.92, 1.0, 0.0)
		var foot: Vector2 = tp + Vector2(0.0, 40.0)
		draw_polygon(PackedVector2Array([apex + Vector2(-5.0, 0.0), apex + Vector2(5.0, 0.0), foot + Vector2(42.0, 0.0), foot + Vector2(-42.0, 0.0)]),
				PackedColorArray([top, top, low, low]))
		for s in [-1.0, 1.0]:
			var side: float = float(s)
			draw_polygon(PackedVector2Array([apex + Vector2(5.0 * side, 0.0), apex + Vector2(16.0 * side, 0.0), foot + Vector2(94.0 * side, 0.0), foot + Vector2(42.0 * side, 0.0)]),
					PackedColorArray([top, none, none, low]))

func _spawn_spotlights() -> void:
	if boss == null or not is_instance_valid(boss) or GameState.story_mode:
		return
	for dx in [-150.0, 0.0, 150.0]:
		var sl := _BossSpotlight.new()
		sl.target = boss
		sl.apex_dx = float(dx)
		sl.modulate.a = 0.0
		host.add_child(sl)
		_spotlights.append(sl)
		var tw := sl.create_tween()
		tw.tween_interval(3.0 if not _boss_intro_skip else 0.2)   # 인트로 점등 뒤에 이어 받는다
		tw.tween_property(sl, "modulate:a", 1.0, 0.6)

func _fade_spotlights() -> void:
	for n in _spotlights:
		if is_instance_valid(n):
			var tw := (n as CanvasItem).create_tween()
			tw.tween_property(n, "modulate:a", 0.0, 1.2)
			tw.tween_callback((n as Node).queue_free)
	_spotlights.clear()
