class_name RivalBossDirector
extends Node
# 14-1 라이벌 보스전 상태기 · 원래 Stage.gd의 14-1 절(P1·P2 · 가짜 클리어 · P3 · P3 캠핑 방지) · 2026-09-11 분리.
# rival_boss 맵(route_core_recovery)에서 StageClear._build_goal이 생성해 자식으로 붙이고 _init_rival_boss()를 부른다.
# Stage 멤버(player · goal_reached · _enemies_remaining · 자막·연출·스폰 헬퍼 · add_child)는 host. 경유 ·
# 물리 콜백 경로(killed → StageWaves._on_enemy_killed → 페이즈 전환 call_deferred)와 Stage._process(_tick_p3_camp)가
# 이 디렉터를 부른다. 내부 클래스 14종은 같은 폴더의 class_name 파일.

var host: Node = null   # Stage

# 계측 계약(rival_v3_harness_spec §3) · RivalAudit·RuleSmoke가 읽는다.
signal p1_transfer                  # 대기 안테나가 실제로 켜진 순간(이양 완료)
signal p1_drone_forced              # 트리클이 드론 보장으로 종류를 바꾼 순간
signal p3_front_wall_drawn(wall: Node)   # 2장 · 눈 앞에 벽이 섰다
signal p3_front_wall_skipped             # 2장 · 자리가 좁아 벽을 생략했다
signal p3_platform_erased(idx: int)      # 2장 · 진짜 발판 하나를 지웠다(_debris_mark_platforms 인덱스)
signal p3_platform_restored(idx: int)    # 그 발판을 되돌렸다

# ─── 14-1 라이벌 보스전 (rival_veil_concept §7.2) · P1 지휘(웨이브) → P2 빙의(시설) ───
# MapData "rival_boss": true(route_core_recovery)에서만. P1 = 선언적 웨이브(전원 엘리트 세트피스 +
# 재밍 노드). 전멸 시점에 클리어 대신 P2: 방 자체가 적 · 소등 + 벽 포탑 + 위장 함정 + 제어 노드
# 2기(재머 재사용, 측면 발판 위). 노드 전파괴 → 조명 복구 + 퇴장 대사 → 진짜 클리어(기존 회수
# 흐름 유지). 가짜 클리어 + P3(거짓 VEIL 분신전)은 다음 단계(③)에서 이 뒤에 끼어든다.
# 대사 = 라이벌 말투 A(결이 어긋난 정중함)·VEIL 보고체, 전부 플레이스홀더(dialogue_review).
var _rival_phase: int = 0            # 0=P1(지휘) 1=P2(빙의) 2=가짜클리어/P3 3=완료
var _rival_hold: bool = false        # 연출/P3 동안 클리어 보류
var _rival_p2_props: Array = []      # P2 소환물(포탑·함정·스윕·타이머) · 페이즈 종료 시 정리
var _rival_cast: CanvasModulate = null   # P2 소등 캐스트
var _rival_fx_layer: CanvasLayer = null  # 간섭 플래시용 레이어(보스전 내내 유지)
var _p1_spawn_timer: Timer = null    # P1 연속 증원 타이머
var _p1_spawn_idx: int = 0
var _p1_side: int = 0
# 다회차 기억 변주(2026-08-19 사용자 확정: "세지는 게 아니라 배치가 달라진다").
# 게이트 = rival_kills >= 1(한 번이라도 격파한 상대에게만). 수치(HP·예고·개수)는 불변,
# 배치·순서·방향만 회전(replay_support_plan §4.3-6 "네가 외운 자리에는 없다" 문법).
var _p2_first_side_attempt: int = -1   # 이번 시도에서 먼저 부순 P2 노드(0=좌 1=우) · 격파 시 영속 승격
# P3 후반 낙하 잔해(final_boss_rework §6-1).
var _p3_debris_nodes: Array = []
var _p2_turrets: Array = []          # P2 벽 포탄 포탑 [좌하, 우하] · 같은 인덱스 제어 코어가 전원을 댄다
var _p2_links: Array = []            # 기둥→포탑 전원 케이블 시각(RivalPowerLink)
var _p2_sweep_spoken: bool = false   # 첫 스윕 경고 1회(RivalSweep이 세팅)
var _p2_sweep: RivalSweep = null     # P2 스윕 · 코어 격파 시 대기 시간 단축
var _p1_discharges: Array = []       # 켜진 안테나마다 1기(RivalDeckDischarge · Stage 자식)
var _rival_bar_layer: CanvasLayer = null   # P1·P2 페이즈 목표 바(노드 합산 HP)
const RIVAL_P1_NODE_HP: int = 8      # P1 관측 안테나 방출부 · 기본값. 레벨 스케일은 아래 변수.
const RIVAL_P2_NODE_HP: int = 10     # P2 제어 코어 · 기본값.
# 노드 HP 성장 스케일 · 고정 값은 s13 시점 빌드(연사·관통 만렙)에 몇 초 만에 녹아
# "사실상 없는 페이즈"가 된다(사용자 2026-08-14). _init_rival_boss가 레벨 비례로 채운다.
var _rival_node_hp_p1: int = RIVAL_P1_NODE_HP
var _rival_node_hp_p2: int = RIVAL_P2_NODE_HP
# 목표물 덮개 폐지(2026-09-11 3차 리워크 §11.3) · 켜진 목표물은 항상 맞는다. 덮개 창(피해 상한 +
# 닫힘 2.4s)은 "한 번 쏘면 튕기는 소리 들으며 대기"만 남겼고, 강한 빌드일수록 대기 비율이 올라 보상
# 원칙과 반대로 갔다(사용자 판정). 길이는 ① 데크까지 도달 ② 데크 방전(RivalDeckDischarge)
# ③ 드론 보장 ④ 순차 가동 이양에서 온다 = 무적이 아니라 위협 밀도.
# P1 순차 가동 · 안테나 둘 중 하나만 켜져 있고(빔·접시 회전), 다른 하나는 꺼진 장치로 대기한다
# (어둡고 탄이 소리 없이 통과). 켜진 쪽이 무너지면 1.4s 예고 + 0.8s 상승 뒤 반대쪽이 켜진다
# (다른 자리의 기존 구조물이 켜지는 것 · "같은 자리에 다시 생기는" 재스폰이 아니다).
const P1_RISE: float = 0.8              # 대기 안테나 상승(어둡게 → 제 밝기 · 끝에 탄이 박히기 시작)
const P1_DECK_DRONE_MIN: int = 1        # 살아 있는 드론이 이 수보다 적으면 다음 증원은 드론 강제
var _p1_dormant: Node = null                  # 가동 전 안테나(이양 대상)
var _p1_dormant_ant: RivalAntenna = null
var _discharge_line_shown: bool = false       # 첫 데크 방전 예고 VEIL 경고 1회
# P2 포탄 포탑(RivalMortar) · 조준 대상 = 제어 코어가 선 중층 측면 발판(MapData "rival_boss").
# 맵 발판이 바뀌면 여기 두 값도 같이 고쳐야 한다(유일한 좌표 리터럴).
const P2_CORE_PLAT_W: float = 230.0     # 코어 발판 폭 · 불 폭 150보다 80px 넓다
const P2_CORE_SURFACE_Y: float = 1040.0 # 코어 발판 윗면(중심 1052 − 두께 절반 12)
const P2_MORTAR_ENABLE: float = 1.4     # 가동 유예 · 컷씬(1.35 · 세계 정지)이 끝나는 순간 첫 마크
const P1_TRICKLE_CAP: int = 5        # P1 동시 잡몹 상한 · 몰살 클러스터가 아니라 흐름 압박
const _P1_TYPES: Array = [0, 3, 2, 0, 4, 2, 3, 0]   # patrol·bomber·drone 회전(드론=수평 관통 사선 밖)

func _init_rival_boss() -> void:
	_rival_fx_layer = CanvasLayer.new()
	_rival_fx_layer.layer = 12
	host.add_child(_rival_fx_layer)
	# 노드 HP 레벨 스케일 · 예: lv18이면 P1 35 / P2 37. 길이의 실체는 체력이 아니라 덮개 창(체력/5 상한 ·
	# 닫힘 2.4s) · 체력은 창 수를 5개로 고정하는 분모일 뿐이다(2026-09-10 · 교대 실드 폐지와 함께 정리).
	# 2026-09-11 저녁: 레벨 기준(8+1.5lv)은 화력과 무관해 17픽에 1초 컷 → 기본값 × 기대 화력 배율(GameState.offense_factor).
	# 기본 빌드 12/14 = 순수 사격 5~6s · 17픽(×9.1) 109/127 = 데크 방문 2~3회 · 포탄 틈 3~4주기.
	_rival_node_hp_p1 = int(round(12.0 * GameState.offense_factor()))
	_rival_node_hp_p2 = int(round(14.0 * GameState.offense_factor()))
	# 다회차 기억 변주 · P1 · 첫 증원 진입 방향 미러 + 타입 회전 시작점 이동.
	# _p1_side 초기 0 = 첫 증원 우측(x2220). 격파 이력이 있으면 1로 시작 = 첫 증원 좌측.
	if GameState.rival_kills >= 1:
		_p1_side = 1
		_p1_spawn_idx = GameState.rival_kills % _P1_TYPES.size()
	# 페이즈 목표 바 · "공격이 되는지 알 길이 없다" 반려 기준의 P1·P2 판. 노드 합산 HP를 보스 바
	# 문법으로 상시 표시(P2 진입 시 다시 차오름 = 페이즈 문법). P3는 FalseVeil 바가 자리를 승계.
	if GameState.rival_phase_reached < 2:
		_build_rival_node_bar()
	# 페이즈 체크포인트(§7.2 확정: 하드코어 지양) · 사망 재시도는 도달한 페이즈부터.
	# P3(2)면 가짜 클리어 연출도 건너뛴다(반복 시 고문 + 한 번 속은 트릭은 재현 무의미).
	if GameState.rival_phase_reached >= 1:
		for e in get_tree().get_nodes_in_group("enemy"):
			(e as Node).queue_free()
		host._enemies_remaining = 0
		for i in host._wave_spawned.size():
			host._wave_spawned[i] = true
		if GameState.rival_phase_reached >= 2:
			call_deferred("_start_rival_p3", 3.6)
			get_tree().create_timer(1.4, false).timeout.connect(_p3_restart_line)   # 창 안내 재고지
		else:
			call_deferred("_start_rival_p2")
		return
	# P1 목표 태깅 · MapData가 스폰한 재머 2기 = 지휘 앵커(전부 파괴 = P2). hp 상향.
	# 리워크(§2.2): 재머 장치 뒤에 관측 안테나 타워를 세워 목표물의 격을 올린다. 장치 = 방출부.
	# 순차 가동(2026-09-10): 한 기만 켜져 있고(왼쪽 · 격파 이력이 있으면 오른쪽 = "외운 자리에는 없다"),
	# 다른 기는 덮개를 닫고 대기. 켜진 기가 무너지면 _p1_transfer_command가 대기 기를 켠다.
	var anchors: Array = []
	for e in get_tree().get_nodes_in_group("enemy"):
		if int((e as Node).get("enemy_type")) == 5:
			anchors.append(e)
	anchors.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.x < b.global_position.x)
	var active_idx: int = 1 if GameState.rival_kills >= 1 else 0
	for i in anchors.size():
		var e: Node = anchors[i]
		var is_active: bool = i == active_idx or anchors.size() == 1
		e.set_meta("rival_node", true)
		e.set("hp", _rival_node_hp_p1)
		var ant := RivalAntenna.new()
		ant.position = (e as Node2D).global_position + Vector2(0.0, 30.0)
		ant.powered = is_active
		host.add_child(ant)
		# killed = Bullet → Enemy.take_damage(물리 콜백) 경유라 전부 CONNECT_DEFERRED.
		# 람다가 아니라 이름 있는 메서드로 거는 이유: 여러 줄 람다 뒤에 연결 플래그를 붙일 수 없다.
		e.connect("killed", _on_p1_antenna_killed.bind(ant), CONNECT_DEFERRED)
		if is_active:
			_strip_jam(e)   # 켜진 기도 재밍 그늘 없음(2026-09-11 저녁)
			(e as CollisionObject2D).collision_layer = 4   # 켜진 기 = 항상 맞는다(덮개 폐지)
			_p1_attach_pip(e, ant)
			_p1_add_discharge(e, i)
			e.connect("killed", _on_p1_active_killed, CONNECT_DEFERRED)
		else:
			_p1_dormant = e
			_p1_dormant_ant = ant
			_p1_set_retracted(e)
	# P1 연속 증원 · 전멸이 목표가 아니다(만렙 관통·유도 빌드가 클러스터를 몰살해도 다음이 온다).
	# 소규모 투입이 끝없이 이어져 긴박을 만들고, 출구는 기둥 파괴뿐(목표형 전투 재설계 2026-08-12).
	_p1_spawn_timer = Timer.new()
	_p1_spawn_timer.wait_time = 3.0
	host.add_child(_p1_spawn_timer)
	_p1_spawn_timer.timeout.connect(_p1_trickle_tick)
	# 인트로 = 컷씬(2026-08-23 사용자 "스토리용 대사는 컷씬으로") · 1.0s 뒤 세계를 멈추고
	# 두 줄을 읽게 한다. 증원 타이머(2.6s)는 pause 동안 멈추므로 첫 투입은 컷씬 종료 ~1.6s 뒤.
	get_tree().create_timer(2.6, false).timeout.connect(_p1_grace_end)
	get_tree().create_timer(1.0, false).timeout.connect(_rival_intro_cutscene)

# 방출부가 무너지면 그 위의 안테나 타워도 무너진다(연출 노드·트윈이라 물리 틱 밖에서 돈다).
# bind 인자를 Variant로 받는 이유: deferred 호출은 한 프레임 뒤에 풀리고, 그 사이 스테이지가
# 정리되면 이미 해제된 객체가 들어온다. 타입 있는 매개변수면 그 시점에 "Trying to cast a freed
# object"로 터지므로, Variant로 받아 is_instance_valid로 먼저 걸러낸다.
func _on_p1_antenna_killed(_pos: Vector2, ant: Variant) -> void:
	if ant == null or not is_instance_valid(ant):
		return
	(ant as RivalAntenna).collapse()

# 켜진 기 격파 → 지휘 이양(예고 노드 추가 + 타이머 · 동기 스폰 금지 경로라 deferred).
func _on_p1_active_killed(_pos: Vector2) -> void:
	_p1_transfer_command()

# 목표물 미니 HP 바 + 안테나 흔들림 콜백(타격감).
func _p1_attach_pip(e: Node, ant: RivalAntenna) -> void:
	var pip := RivalNodeHpPip.new()
	pip.target = e
	pip.max_hp = _rival_node_hp_p1
	pip.jolt_cb = Callable(ant, "jolt")
	host.add_child(pip)

# 꺼진 장치 표현(2026-09-11 · 구 대기 덮개 대체) · 탄·폭발·유도가 소리 없이 통과하고(Enemy.take_damage
# 최상단 retracted 가드 · Bullet 유도 스캔 제외) 재밍 그늘도 없다. 어둡게 낮춘 알파가 "아직 표적이 아니다"를
# 그림으로 말한다 · 튕김 SFX 0(구 구조의 400~670회 튕김 소리가 반려 사유였다).
func _p1_set_retracted(e: Node) -> void:
	e.set_meta("retracted", true)
	(e as CollisionObject2D).collision_layer = 0
	(e as CanvasItem).modulate.a = 0.35
	e.remove_from_group("jammer")
	var jf := e.get_node_or_null("JamField")
	if jf != null:
		(jf as CanvasItem).visible = false

# 켜진 안테나의 데크 방전 1기 · 해저드는 타이머(물리) 구동 Stage 자식(물리 콜백 동기 스폰 금지 규약).
# 안테나가 무너지면 즉시 멎는다 · 데크 윗면 = 발판 중심 y − 12.
func _p1_add_discharge(e: Node, side: int) -> void:
	var disch := RivalDeckDischarge.new()
	disch.setup((e as Node2D).global_position.x, 724.0, side)
	host.add_child(disch)
	disch.discharge_telegraphed.connect(_on_discharge_telegraphed)
	_p1_discharges.append(disch)
	e.connect("killed", _on_p1_discharge_owner_killed.bind(disch), CONNECT_DEFERRED)

# 안테나가 무너지면 그 데크 방전도 멎고 사라진다(queue_free 경로라 물리 틱 밖에서).
func _on_p1_discharge_owner_killed(_pos: Vector2, disch: Variant) -> void:
	if disch == null or not is_instance_valid(disch):
		return
	var d: RivalDeckDischarge = disch as RivalDeckDischarge
	d.stop()
	_p1_discharges.erase(d)
	d.queue_free()

func _p1_stop_discharges() -> void:
	for d in _p1_discharges:
		if d != null and is_instance_valid(d):
			(d as Node).call("stop")
			(d as Node).queue_free()
	_p1_discharges.clear()

# 첫 데크 방전 예고 · 경고 1회. 화면 = 켜진 안테나 아래 데크 윗면을 따라 차오르는 보라 불꽃선 +
# 마스트 리브 발광 · 0.7s 뒤 데크 전체에 가로 아크. 답은 "데크를 떠난다"라서 문장도 그것만 지시한다.
func _on_discharge_telegraphed(_idx: int) -> void:
	if _rival_phase != 0 or host.goal_reached:
		return
	if _discharge_line_shown:
		host._show_veil_subtitle("그 발판에서 내려오십시오.", 1.2)   # 실시간 콜(2026-09-11 저녁)
		return
	_discharge_line_shown = true
	host._show_veil_subtitle(VeilDialogue.banded(
		"안테나가 전기를 모읍니다. 터지기 전에 그 발판에서 내려오십시오.",
		"안테나가 전기를 모으고 있어요. 터지기 전에 그 발판에서 내려오십시오."), 3.2)

# P1 지휘 이양 · 켜진 안테나가 무너지면 1.4s 예고(대기 안테나 자리) 뒤 대기 기가 켜진다.
func _p1_transfer_command() -> void:
	if _rival_phase != 0 or host.goal_reached or not is_inside_tree():
		return
	if _p1_dormant == null or not is_instance_valid(_p1_dormant) or bool(_p1_dormant.get("dead")):
		return
	_rival_beat_flash()
	host._new_wave_telegraph(1.4, (_p1_dormant as Node2D).global_position)
	get_tree().create_timer(1.4, false).timeout.connect(_p1_activate_dormant)

func _p1_activate_dormant() -> void:
	if _rival_phase != 0 or host.goal_reached or not is_inside_tree():
		return
	var e: Node = _p1_dormant
	_p1_dormant = null
	if e == null or not is_instance_valid(e) or bool(e.get("dead")):
		return
	SfxPlayer.play("hatch_open")
	# 상승 0.8s(형태 2 무적 = 장치가 올라오는 그림) · 이 사이엔 아직 꺼진 장치라 탄이 통과한다.
	# 이양 전체는 예고 1.4 + 상승 0.8 = 2.2s.
	var ant: RivalAntenna = _p1_dormant_ant
	_p1_dormant_ant = null
	if ant != null and is_instance_valid(ant):
		ant.power_on()
	(e as CanvasItem).create_tween().tween_property(e, "modulate:a", 1.0, P1_RISE)
	get_tree().create_timer(P1_RISE, false).timeout.connect(_p1_finish_rise.bind(e, ant))
	host._camera_shake(5.0, 0.25)
	# 검수(2026-09-11): "지휘"는 화면에 없는 개념 → 화면 그대로(빔이 자라고 접시가 돈다 = 켜졌다) · 인트로의
	# "불이 켜진 쪽부터"와 맞물린다.
	host._show_veil_subtitle(VeilDialogue.banded("반대쪽 안테나가 켜졌습니다. 저것도 부수십시오.", "반대쪽 안테나가 켜졌어요. 저것도 부숩시다."), 3.2)

# 상승 완료 · 여기서부터 표적이다(탄이 박히고 · 재밍 그늘이 돌아오고 · 자기 데크를 방전한다).
func _p1_finish_rise(e: Node, ant: RivalAntenna) -> void:
	if _rival_phase != 0 or host.goal_reached or not is_inside_tree():
		return
	if e == null or not is_instance_valid(e) or bool(e.get("dead")):
		return
	e.remove_meta("retracted")
	(e as CollisionObject2D).collision_layer = 4
	(e as CanvasItem).modulate.a = 1.0
	# 재밍 그늘은 켜지 않는다(2026-09-11 저녁 · 데크를 들락거리는 자리라 경계선에서 시야 비네트가 깜빡여 어지럽다 ·
	# 안테나의 위협은 이제 방전이 맡는다 · 일반 맵 교란기는 그대로).
	if ant != null and is_instance_valid(ant):
		_p1_attach_pip(e, ant)
	_p1_add_discharge(e, 1 if (e as Node2D).global_position.x > 1200.0 else 0)
	emit_signal("p1_transfer")

# 발화 유예 종료 · 첫 증원 투입 + 주기 재개. 가드는 _p1_trickle_tick과 동일 기준.
func _p1_grace_end() -> void:
	if _rival_phase != 0 or host.goal_reached or not is_inside_tree():
		return
	_p1_trickle_tick()
	if _p1_spawn_timer != null and is_instance_valid(_p1_spawn_timer):
		_p1_spawn_timer.start()

func _p1_trickle_tick() -> void:
	if _rival_phase != 0 or host.goal_reached or not is_inside_tree():
		if _p1_spawn_timer != null and is_instance_valid(_p1_spawn_timer):
			_p1_spawn_timer.stop()
		return
	var alive: int = 0
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not (e as Node).is_queued_for_deletion() \
				and not (e as Node).has_meta("rival_node"):
			alive += 1
	# 드론 보장(§11.8) · 데크 위까지 닿는 잡몹은 드론뿐이다(지상 3종은 계단·데크를 못 올라온다).
	# 살아 있는 드론이 없으면 회전 순서를 건너뛰고 이번 투입을 드론으로 바꾼다 = 데크에서 쏘는 동안
	# 반드시 폭탄 2연 투하를 한 번은 받는다. 회전 인덱스는 건드리지 않는다(다음 차례가 밀리지 않게).
	# 보장은 동시 상한보다 앞에 온다(2026-09-11 검토): 지상 3종은 계단을 못 올라와 죽지도 않으므로
	# 데크에서 쏘는 동안 상한 5에 눌러앉기 쉽고, 상한 return이 먼저 오면 "데크에 닿는 유일한 잡몹"
	# 보장이 통째로 건너뛰어진다(실측: 드론 가동률 0.87인데 폭탄 피해 출처 0). 보장 투입 1기까지만
	# 상한을 넘으므로 동시 수는 상한 + 1에서 멈춘다.
	var force_drone: bool = _p1_alive_drones() < P1_DECK_DRONE_MIN
	if alive >= P1_TRICKLE_CAP and not force_drone:
		return
	var kind: int = -1
	if force_drone:
		kind = 2
		emit_signal("p1_drone_forced")
	else:
		kind = int(_P1_TYPES[_p1_spawn_idx % _P1_TYPES.size()])
		_p1_spawn_idx += 1
	_p1_side = 1 if _p1_side <= 0 else -1
	var px: float = 180.0 if _p1_side < 0 else 2220.0
	var pos := Vector2(px, 520.0 if kind == 2 else 1190.0)
	host._new_wave_telegraph(0.6, Vector2(px, 1190.0))
	get_tree().create_timer(0.6, false).timeout.connect(_p1_do_spawn.bind(kind, pos))

# 살아 있는 드론 수(목표물 제외) · 투하 폭탄이 데크까지 닿는 유일한 잡몹.
func _p1_alive_drones() -> int:
	var n: int = 0
	for e in get_tree().get_nodes_in_group("enemy"):
		var d := e as Node
		if not is_instance_valid(d) or d.is_queued_for_deletion() or bool(d.get("dead")):
			continue
		if d.has_meta("rival_node"):
			continue
		if int(d.get("enemy_type")) == 2:
			n += 1
	return n

func _p1_do_spawn(kind: int, pos: Vector2) -> void:
	if _rival_phase != 0 or host.goal_reached or not is_inside_tree():
		return
	var e: Node = host._spawn_enemy(kind, pos)
	if e != null:
		e.set_meta("p1_trickle", true)   # 수확 체감 대상 표시(아래 _p1_harvest_tick)
	host._enemies_remaining += 1

# ─── P1 트리클 증원 수확 체감(2026-08-31 판정 · 09-03 승인) ───
# 무한 증원의 XP 드롭은 유지하되(고전 중인 요원에겐 러버밴딩 구제), 빠른 연속 처치가 쌓이면
# 드롭이 성겨진다. 호출병·경보 증원의 "파밍 구멍 차단" 규칙(무보상)과 결이 같되, 여긴 구제
# 기능이 목적이라 완전 차단 대신 체감(遞減). 처치 간격이 벌어지면 피로도가 식어 전량 드롭으로
# 돌아온다. 점수·처치 집계는 그대로(드롭만 성겨진다).
const P1_HARVEST_SOFT: float = 6.0    # 이 피로도까지는 전량 드롭
const P1_HARVEST_HARD: float = 12.0   # 소프트~하드 = 2마리당 1드롭, 넘으면 3마리당 1드롭
const P1_HARVEST_COOL: float = 6.0    # 피로도 1이 식는 데 걸리는 초(6s에 한 마리꼴이면 안 쌓임)
var _p1_harvest_fatigue: float = 0.0
var _p1_harvest_last_ms: int = 0
var _p1_harvest_seq: int = 0
var _p1_harvest_spoken: bool = false

# 트리클 처치 1건 정산 · 오브를 떨굴지 반환. 사망 P1 리셋 시 Stage가 새로 뜨므로 자동 초기화.
func _p1_harvest_tick() -> bool:
	var now: int = Time.get_ticks_msec()
	if _p1_harvest_last_ms > 0:
		_p1_harvest_fatigue = maxf(0.0,
			_p1_harvest_fatigue - float(now - _p1_harvest_last_ms) / 1000.0 / P1_HARVEST_COOL)
	_p1_harvest_last_ms = now
	_p1_harvest_fatigue += 1.0
	if _p1_harvest_fatigue <= P1_HARVEST_SOFT:
		_p1_harvest_seq = 0
		return true
	_p1_harvest_seq += 1
	# 체감 진입 1회 안내 · 드롭이 조용히 사라지면 버그로 읽힌다(플레이어 경험 동기화 규칙).
	if not _p1_harvest_spoken:
		_p1_harvest_spoken = true
		host._show_veil_subtitle(VeilDialogue.banded(
			"증원만 계속 잡으면 얻는 것이 줄어듭니다. 목표는 위층 안테나입니다.",
			"증원만 계속 잡으면 얻는 게 줄어요. 위층 안테나부터 부숩시다."), 3.2)
	var period: int = 2 if _p1_harvest_fatigue <= P1_HARVEST_HARD else 3
	return _p1_harvest_seq % period == 0

# 살아있는 페이즈 목표 노드(rival_node) 수 · P1 기둥/P2 노드 공용 카운트.
func _rival_nodes_alive() -> int:
	var n: int = 0
	for e in get_tree().get_nodes_in_group("enemy"):
		if (e as Node).has_meta("rival_node") and is_instance_valid(e) \
				and not (e as Node).is_queued_for_deletion() and not bool((e as Node).get("dead")):
			n += 1
	return n

# 페이즈 전환 시 잡몹 소거 · 라이벌이 병력을 물린다(집계도 함께 리셋).
func _despawn_rival_mobs() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		var n := e as Node
		if n.has_meta("rival_node") or not is_instance_valid(n) or n.is_queued_for_deletion():
			continue
		n.queue_free()
	host._enemies_remaining = 0

# 화면 간섭 플래시 · 라이벌의 존재감 비트(입장·페이즈 전환·노드 파괴·퇴장에서 호출).
func _rival_beat_flash() -> void:
	if _rival_fx_layer != null and is_instance_valid(_rival_fx_layer):
		host._rival_interference_flash(_rival_fx_layer)

# 인트로 컷씬 · 라이벌 인사(변형 3종) + VEIL 목표 안내를 정지 화면에서 읽는다.
func _rival_intro_cutscene() -> void:
	if not is_inside_tree() or host.goal_reached:
		return
	# 발화 동기 플래시 제거(2026-08-14 2차) · 존재감은 카메라 흔들림만 남긴다.
	host._camera_shake(5.0, 0.25)
	# 사망 재시작(P1 리셋)에선 같은 컷씬을 다시 읽지 않는다(2026-08-30 사용자). 목표는 노드 바가 보여준다.
	if not GameState.rival_cutscene_first_time("intro"):
		return
	# 라이벌 기억(축 C) · 이미 쓰러뜨린 적 있는 회차엔 인사가 달라진다(그는 기억한다).
	# 정보 축적형 공개(2026-08-23) · 서버 로그 기발견자는 "아는 자 대접": 로그 말미의 미서명
	# 문자열("기다리고 있었습니다.")을 자기 것이라 자백한다. 그가 열람 사실을 아는 근거는
	# 기존 설정 그대로(세션 2 = 대상의 시야 스트림 열람). 다회차 인사가 우선(기억 언급 상한).
	var first: String
	if GameState.rival_kills >= 1:
		first = "'어서 오세요, 요원.' 지난번에도 이 인사였죠."
	elif GameState.found_server_log:
		# EN: "Welcome, agent. You read that recovered log in the server room.
		#      'I have been waiting.' I wrote that line."
		first = "어서 오세요, 요원. 서버에서 복구된 기록, 읽으셨죠.\n'기다리고 있었습니다.' 그 줄은 제가 쓴 겁니다."
	else:
		first = "어서 오세요, 요원. 여기서부터는 제 구역입니다."
	# VEIL 목표 안내 · 실물과 단어 일치 원칙(2026-08-14 "기둥" 반려) · 실물 = 상층 데크의 관측 안테나.
	# 순차 가동(2026-09-10) · 둘 중 켜진 쪽(빔·접시 회전)만 맞는다 · 꺼진 쪽은 덮개가 닫혀 있다.
	host._play_story_dialogue([
		{"who": "rival", "text": first},
		{"who": "veil", "text": "적은 끝이 없습니다. 다 잡을 생각은 마십시오.\n증원은 위층의 관측 안테나가 부릅니다. 불이 켜진 쪽부터 부수십시오."},
	])

func _start_rival_p2() -> void:
	if _rival_phase != 0 or host.goal_reached or not is_inside_tree():
		return
	_rival_phase = 1
	GameState.rival_phase_reached = 1
	host._break_rival_lock(1)
	if _p1_spawn_timer != null and is_instance_valid(_p1_spawn_timer):
		_p1_spawn_timer.stop()
	_p1_stop_discharges()
	_despawn_rival_mobs()
	SfxPlayer.play("boss_phase_change")
	host._run_glitch(0.7, 0.38)
	_rival_beat_flash()
	host._camera_shake(10.0, 0.4)
	# P2 오프닝 = 컷씬(2026-08-23) · 소등이 깔리고 제어 노드가 실스폰된 다음 박자(1.35s)에
	# 세계를 멈추고 두 줄을 읽는다(목표 안내의 지시 대상 = 제어 코어가 화면에 선 뒤).
	get_tree().create_timer(1.35, false).timeout.connect(_rival_p2_cutscene)
	# 소등 · 완만한 감광(고대비 점멸 금지, known_issues 광과민성 기준).
	_rival_cast = CanvasModulate.new()
	_rival_cast.color = Color(1, 1, 1)
	host.add_child(_rival_cast)
	var tw := _rival_cast.create_tween()
	tw.tween_property(_rival_cast, "color", Color(0.50, 0.43, 0.60), 1.4)
	# 벽 포탄 포탑 2기 · 하층 좌우. 지면 수평 사선(구 BulletTrap)은 폐지(2026-09-11 3차 리워크):
	# 점프 한 번이면 공짜로 통과하고, 정작 코어가 선 발판에는 아무 비용도 매기지 못했다. 포탄은
	# 코어 옆 발판 위에 떨어져 "코어 옆자리"를 값있게 만든다(§11.5 P2 삼지선다).
	# 인덱스 규약: [좌하, 우하] · 노드 side 0(좌) 격파 = 0 정지, side 1 = 1.
	var turret_cfgs: Array = [
		{"x": 110.0,  "y": 1182.0, "dir": "right", "plat": 350.0,  "phase": 0.0},
		{"x": 2290.0, "y": 1182.0, "dir": "left",  "plat": 2050.0, "phase": 1.3},
	]
	_p2_turrets.clear()
	for entry in turret_cfgs:
		var d: Dictionary = entry
		var mortar := RivalMortar.new()
		mortar.position = Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)))
		mortar.damage = 1
		host.add_child(mortar)
		var pcx: float = float(d.get("plat", 350.0))
		mortar.setup(host._dir_from_str(str(d.get("dir", "left"))),
			pcx - P2_CORE_PLAT_W * 0.5, pcx + P2_CORE_PLAT_W * 0.5,
			P2_CORE_SURFACE_Y, float(d.get("phase", 0.0)))
		_rival_p2_props.append(mortar)
		_p2_turrets.append(mortar)
	# 가동 유예 1.4s · 컷씬(1.35s 개시 · pause 동안 이 타이머도 정지)이 끝나는 순간 첫 마크가 선다.
	# 유예 5.5s였던 사유("어두워지고 뿅뿅대서 설명 대사를 읽을 수 없다", 2026-08-17)는 컷씬이 해소했고,
	# 5.5s를 두면 최속 빌드가 첫 착탄(3.2s) 전에 코어를 부숴 패턴을 한 번도 못 본다.
	for t2 in _p2_turrets:
		(t2 as Node).set_process(false)
	get_tree().create_timer(P2_MORTAR_ENABLE, false).timeout.connect(_p2_enable_turrets)
	# 제어 노드(제어 코어)는 즉시 놓지 않는다 · 소등과 동시에 그냥 생겨 "뜬금없다"는 반려
	# (사용자 2026-08-14). 스폰 텔레그래프 1.1s → 등장 스냅(SFX) 순서로 도착을 예고한다.
	# 위치 = 중층 측면 발판 위(복층 동선 강제).
	for cfg in [{"x": 350.0}, {"x": 2050.0}]:
		host._new_wave_telegraph(1.1, Vector2(float((cfg as Dictionary).get("x", 1200.0)), 1010.0))
	get_tree().create_timer(1.1, false).timeout.connect(_p2_spawn_nodes)
	# 스윕 · 보라빛 벽이 요원이 선 높이를 훑고, 지나간 자리에 잠깐 남는다. 승강 격벽 4기는 폐지
	# (2026-09-11 · 사용자 "대시로 피하면 그만이라 격벽의 필요를 못 느낀다") · 답은 높이를 옮기는 것 하나.
	var sweep := RivalSweep.new()
	sweep.host = self    # 첫 스윕 경고 1회(_p2_sweep_spoken)
	sweep.stage = host   # Stage · VEIL 자막(_show_veil_subtitle)
	# 다회차 기억 변주 · P2 스윕 · 첫 스윕이 "지난 격파에서 먼저 부순 쪽"에서 들어온다
	# (그 쪽을 기억하고 먼저 손봤다는 대사와 기계적으로 일치). 속도·주기·예고 시간은 불변.
	if GameState.rival_kills >= 1:
		# from_left는 매 경고 시작에서 반전된 뒤 스윕 · 첫 스윕을 좌측발로 만들려면 초기 false.
		sweep.from_left = GameState.rival_boss_first_side != 0
	host.add_child(sweep)
	sweep.t = RivalSweep.SWEEP_REST - 4.6   # 온보딩 유예 · 첫 경고를 P2+4.6s로 늦춰 안내 대사를 읽게
	_p2_sweep = sweep
	_rival_p2_props.append(sweep)

# P2 제어 코어 2기 실스폰(텔레그래프 1.1s 뒤) · 중층 측면 발판. 코어는 켜져 있으면 항상 맞는다:
# 교대 실드(편 따라 막힘 · 2.8s 플립)·같은 자리 재접속 재스폰·재밍 그늘·접촉 피해·피해 상한 덮개는
# 전부 폐지(좁은 발판에 겹친 규칙들이 "복잡하고 짜증"의 실체). 길이는 위협 밀도가 댄다.
func _p2_spawn_nodes() -> void:
	if _rival_phase != 1 or host.goal_reached or not is_inside_tree():
		return
	SfxPlayer.play("hatch_open")
	_p2_links.clear()
	var side: int = 0
	for cfg in [{"x": 350.0}, {"x": 2050.0}]:
		var cd: Dictionary = cfg
		var node: CharacterBody2D = host._spawn_enemy(5, Vector2(float(cd.get("x", 1200.0)), 1010.0))
		node.set("hp", _rival_node_hp_p2)
		node.set_meta("rival_node", true)
		node.collision_layer = 4         # 항상 맞는다(덮개 폐지 2026-09-11)
		# 재밍 그늘(링·마커 소등·시야 붕괴 비네트) 제거 · 제어 코어는 교란기가 아니고, 좁은 발판에서
		# 코어 옆에 서는 순간 시야가 무너지던 것이 "재머용 시야 제한" 반려의 실체였다.
		node.remove_from_group("jammer")
		var jf2 := node.get_node_or_null("JamField")
		if jf2 != null:
			jf2.queue_free()
		# 제어 코어 소켓 비주얼 · P1 안테나(수직)와 어휘를 바꾼 낮은 돔(2026-08-17,
		# "P2가 P1과 별 차이 없다 + 그놈의 기둥" 반영. 이전: 소형 안테나 마스트 재사용).
		var sock := RivalCoreSocket.new()
		sock.position = (node as Node2D).global_position + Vector2(0.0, 30.0)
		host.add_child(sock)
		_rival_p2_props.append(sock)
		# killed = 물리 콜백 경유 · 전부 CONNECT_DEFERRED(연출 붕괴 · 트윈 · 타이머).
		node.connect("killed", _on_p2_socket_killed.bind(sock), CONNECT_DEFERRED)
		# 피격 피드백 · 미니 HP 바 + 소켓 흔들림(타격감 · P1과 동형).
		var pip2 := RivalNodeHpPip.new()
		pip2.target = node
		pip2.max_hp = _rival_node_hp_p2
		pip2.jolt_cb = Callable(sock, "jolt")
		host.add_child(pip2)
		_rival_p2_props.append(pip2)
		# "부술 이유"를 눈에 보이게(사용자 2026-08-14) · 노드가 같은 쪽 벽 포탑(상하 2기)에
		# 전원을 댄다. 케이블 시각 + 격파 시 그쪽 포탑 정지(_on_p2_node_down).
		node.killed.connect(_on_p2_node_down.bind(side), CONNECT_DEFERRED)
		if side < _p2_turrets.size() and _p2_turrets[side] is Node2D:
			var link := RivalPowerLink.new()
			# 경유점: 노드 소켓 → 수직 강하 → 바닥 덕트(사선 아래) → 포탑 뒤 벽면 수직 런
			# (배선 리워크 2026-09-03 · 사선 높이의 대각 케이블 폐지, 사유는 클래스 주석).
			var npos: Vector2 = (node as Node2D).global_position
			var trap_n: RivalMortar = _p2_turrets[side] as RivalMortar
			var tpos: Vector2 = trap_n.global_position
			var wall_x: float = tpos.x - trap_n.direction.x * 18.0   # 장착면 쪽(포구 반대)
			var duct_y: float = 1210.0                               # 지면 살짝 위 · 포탑(1182) 아래
			link.pts = PackedVector2Array([
				npos + Vector2(0.0, 24.0),
				Vector2(npos.x, duct_y),
				Vector2(wall_x, duct_y),
				Vector2(wall_x, tpos.y),
			])
			host.add_child(link)
			_p2_links.append(link)
			_rival_p2_props.append(link)
		else:
			_p2_links.append(null)
		side += 1
	host._enemies_remaining += 2

# 제어 코어가 무너지면 그 소켓도 주저앉는다(연출 · 물리 틱 밖).
func _on_p2_socket_killed(_pos: Vector2, sock: Variant) -> void:
	if sock == null or not is_instance_valid(sock):
		return
	(sock as RivalCoreSocket).collapse()

# P2 포탄 포탑 가동 · 컷씬이 끝난 직후 호출된다. 노드 격파로 이미 꺼진 포탑(powered_off)은 되살리지 않는다.
func _p2_enable_turrets() -> void:
	if _rival_phase != 1 or host.goal_reached or not is_inside_tree():
		return
	for t2 in _p2_turrets:
		if t2 != null and is_instance_valid(t2) and not (t2 as Node).has_meta("powered_off"):
			(t2 as Node).set_process(true)

# P2 오프닝 컷씬 · 라이벌(기억 변형 포함) + VEIL 목표 안내.
func _rival_p2_cutscene() -> void:
	if not is_inside_tree() or host.goal_reached or _rival_phase != 1:
		return
	# 사망 재시작에선 생략(2026-08-30) · 포탑 전원 = 제어 코어 규칙은 한 번 읽으면 충분하다.
	if not GameState.rival_cutscene_first_time("p2"):
		return
	# 다회차 기억 변형 대사 · 기존 라인 "대체"(발화 수 증가 없음 · 기억 언급 런당 1~2회 상한 준수).
	# 기억의 대상은 플레이어가 아니라 이전 작전 기록(4번째 벽 금지, replay_support_plan §4.3).
	var first: String
	if GameState.rival_kills >= 1 and GameState.rival_boss_first_side >= 0:
		var side_word: String = "왼쪽" if GameState.rival_boss_first_side == 0 else "오른쪽"
		first = "지난번에는 %s 회선부터 끊으셨죠. 배선은 바꿔 뒀습니다." % side_word
	else:
		first = "병사들이 아깝네요. 그럼, 방하고 싸워 보시죠."
	# 케이블 시각과 짝 · 장치의 기능(포탑 전원)과 위협(코어 옆 발판에 떨어지는 포탄)을 한 번에 짚는다.
	# 단어는 실물(제어 코어 · 발판 · 포탄)과 일치 · 컷씬이 끝나는 즉시 첫 마크가 선다.
	host._play_story_dialogue([
		{"who": "rival", "text": first},
		{"who": "veil", "text": "포탑 전원은 발판 위 저 제어 코어 둘입니다.\n포탄은 코어 옆 발판에 떨어집니다. 코어를 끊으면 그쪽 포탑이 멎습니다."},
	])

# P2 제어 코어 격파 → 그 코어가 전원을 대던 같은 쪽 벽 포탑이 죽는다 · 파괴의 보상 즉시 체감.
# 같은 자리 재접속 재스폰(2026-08-19 길이 공사)은 폐지(2026-09-10 · "하나 없앤 자리에 다시 생기는 전개가
# 납득이 안 된다"). 대신 남은 위협이 조여 온다: 스윕 대기가 2.0 → 1.4s로 줄어 사이클이 6.1 → 5.5s가 된다
# (먼저 끊은 쪽의 결정에 결과가 따라붙는다 · §11.4).
func _on_p2_node_down(_pos: Vector2, side: int) -> void:
	# 다회차 기억 · 이번 시도에서 먼저 부순 쪽(최초 1회만). 격파 확정 시 영속 승격 ·
	# 실패한 시도는 기억되지 않는다(라이벌이 기억하는 건 자기가 진 판).
	if _p2_first_side_attempt < 0:
		_p2_first_side_attempt = side
	if _p2_sweep != null and is_instance_valid(_p2_sweep):
		_p2_sweep.rest_dur = RivalSweep.SWEEP_REST_FAST
	if side < _p2_links.size():
		var link = _p2_links[side]
		if link != null and is_instance_valid(link):
			(link as Node).call("power_off")
	if side < _p2_turrets.size():
		var trap = _p2_turrets[side]
		if trap != null and is_instance_valid(trap):
			(trap as Node).set_meta("powered_off", true)   # 온보딩 유예 해제 타이머가 되살리지 않게
			# stop() = 진행 중이던 착탄 마크를 지우고 멎는다. set_process(false)만 걸면 마크가 발판에
			# 얼어붙어 안전해진 자리에 거짓 예고가 남는다(2026-09-11 검토 · RivalMortar.stop 주석).
			var mt := trap as RivalMortar
			if mt != null:
				mt.stop()
			else:
				(trap as Node).set_process(false)
			var tw := (trap as Node2D).create_tween()
			tw.tween_property(trap, "modulate", Color(0.4, 0.42, 0.5, 0.75), 0.5)
			SfxPlayer.play_at("plate_step_inactive", (trap as Node2D).global_position)

func _build_rival_node_bar() -> void:
	_rival_bar_layer = CanvasLayer.new()
	_rival_bar_layer.layer = 21
	host.add_child(_rival_bar_layer)
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_rival_bar_layer.add_child(holder)
	var name_lbl := Label.new()
	name_lbl.text = "?"
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.add_theme_color_override("font_color", Color(0.85, 0.50, 1.0))
	name_lbl.position = Vector2(320.0, 77.0)
	name_lbl.size = Vector2(112.0, 20.0)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	holder.add_child(name_lbl)
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.06, 0.10, 0.85)
	bg.position = Vector2(440.0, 84.0)
	bg.size = Vector2(400.0, 8.0)
	holder.add_child(bg)
	var fill := ColorRect.new()
	fill.color = Color(0.85, 0.55, 1.0)
	fill.position = Vector2(440.0, 84.0)
	fill.size = Vector2(400.0, 8.0)
	holder.add_child(fill)
	var upd := RivalNodeBarUpdater.new()
	upd.host = self
	upd.fill = fill
	_rival_bar_layer.add_child(upd)

# ─── 가짜 클리어(§7.2 확정 연출) · P2 종료를 "이긴 척"으로 위장한다 ───
# 진짜 클리어 문법 재현(챔 + 소등 페이드 + STAGE CLEAR 문구) → 글리치 찢김 → 거짓 VEIL 등장.
# goal_reached는 켜지 않는다(가짜). 전 구간 타이머 체인(입력 불요) = 소프트락 안전판.
var _fake_clear_layer: CanvasLayer = null
var _fake_clear_rect: ColorRect = null
var _fake_clear_label: Label = null

func _start_fake_clear() -> void:
	if _rival_phase != 1 or host.goal_reached or not is_inside_tree():
		return
	_rival_phase = 2
	_rival_hold = true
	GameState.restrict_combat_input = true
	# P2 무대 정돈 · 조명 복구 + 소환물 정리("정말 끝난 것처럼").
	if _rival_cast != null and is_instance_valid(_rival_cast):
		var tw := _rival_cast.create_tween()
		tw.tween_property(_rival_cast, "color", Color(1, 1, 1), 0.8)
	for p in _rival_p2_props:
		# is_instance_valid를 먼저 · 전원 케이블(RivalPowerLink)은 power_off 0.6s 뒤 자체 해제되므로
		# 배열에 해제된 참조가 남고, 해제 인스턴스에 `is`를 먼저 대면 런타임 에러로 이 함수가
		# 통째로 중단돼 가짜 클리어 체인이 영구 정지한다(P2→P3 동결, 사용자 재현 3회).
		if is_instance_valid(p):
			(p as Node).queue_free()
	_rival_p2_props.clear()
	_p2_turrets.clear()
	_p2_links.clear()
	_p2_sweep = null
	if _rival_bar_layer != null and is_instance_valid(_rival_bar_layer):
		_rival_bar_layer.queue_free()
		_rival_bar_layer = null
	# 진짜 클리어 문법 · 챔 + 검은 페이드 + 문구.
	SfxPlayer.play("stage_clear_chime")
	_fake_clear_layer = CanvasLayer.new()
	_fake_clear_layer.layer = 44
	host.add_child(_fake_clear_layer)
	_fake_clear_rect = ColorRect.new()
	_fake_clear_rect.color = Color(0, 0, 0, 0.0)
	_fake_clear_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fake_clear_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fake_clear_layer.add_child(_fake_clear_rect)
	var ftw := _fake_clear_rect.create_tween()
	ftw.tween_property(_fake_clear_rect, "color:a", 0.88, 1.2)
	_fake_clear_label = Label.new()
	_fake_clear_label.text = "STAGE CLEAR"
	_fake_clear_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fake_clear_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fake_clear_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fake_clear_label.add_theme_font_size_override("font_size", 46)
	_fake_clear_label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.85))
	_fake_clear_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_fake_clear_label.add_theme_constant_override("outline_size", 6)
	_fake_clear_label.modulate.a = 0.0
	_fake_clear_layer.add_child(_fake_clear_label)
	var ltw := _fake_clear_label.create_tween()
	ltw.tween_interval(0.9)
	ltw.tween_property(_fake_clear_label, "modulate:a", 1.0, 0.7)
	# 장식 라인 2줄(중앙에서 확장) + 하단 가짜 정산 문구 · 진짜 클리어 UI다운 밀도.
	# 중앙은 실제 뷰포트 폭에서 계산 · 설계 폭(1280)의 640을 박으면 와이드 화면에서
	# 문구(앵커 중앙)와 축이 어긋난다(2026-08-15 보고).
	var fc_cx: float = host.get_viewport().get_visible_rect().size.x * 0.5
	for ry in [318.0, 402.0]:
		var rule := ColorRect.new()
		rule.color = Color(0.85, 0.80, 0.70, 0.55)
		rule.position = Vector2(fc_cx, ry)
		rule.size = Vector2(0.0, 1.0)
		_fake_clear_layer.add_child(rule)
		var rt := rule.create_tween()
		rt.tween_interval(1.1)
		rt.tween_property(rule, "position:x", fc_cx - 240.0, 0.5)
		rt.parallel().tween_property(rule, "size:x", 480.0, 0.5)
	var sub := Label.new()
	sub.text = "보상 정산 중..."
	sub.set_anchors_preset(Control.PRESET_FULL_RECT)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sub.position = Vector2(0.0, 76.0)
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color(0.62, 0.60, 0.55))
	sub.modulate.a = 0.0
	_fake_clear_layer.add_child(sub)
	var stw := sub.create_tween()
	stw.tween_interval(1.7)
	stw.tween_property(sub, "modulate:a", 1.0, 0.5)
	# 라이벌 기억(축 C, 확정 ⓐ) · 이미 이 마술을 본 관객에게는 같은 마술을 두 번 하지 않는다:
	# 자기 폭로 한 마디 후 곧장 찢고 P3로. 첫 목격이면 정식 체인(3.4s 유지 → 예고 → 본 찢김).
	var fake_seen_before: bool = GameState.rival_fake_clear_seen
	# "이미 봤음" 확정은 찢김이 실제로 재생된 시점(_fake_clear_tear)으로 이동(감사 A-7) ·
	# 여기서 미리 저장하면 연출 전에 이탈(일시정지→처음으로)해도 다음 회차 트릭이 영구 소실된다.
	if fake_seen_before:
		get_tree().create_timer(1.0, false).timeout.connect(_fake_clear_self_expose)
	else:
		get_tree().create_timer(3.4, false).timeout.connect(_fake_clear_pretear)

# 축 C · 가짜 클리어 재방문: 라이벌이 스스로 걷어치운다(전개 자체가 회차에 반응한다는 신호).
func _fake_clear_self_expose() -> void:
	if host.goal_reached or not is_inside_tree() or _fake_clear_layer == null:
		return
	host._show_rival_subtitle("이건 이미 보셨죠.", 2.2)
	get_tree().create_timer(0.9, false).timeout.connect(_fake_clear_tear)

# 찢김은 두 박자 · 예고(짧고 약한 흔들림) 뒤 한 호흡 쉬고 본 찢김. "너무 빠르고 갑작스럽다"
# 실플레이 반려(2026-08-13) 반영: 전개를 늘리고 램프를 완만하게. 강도(peak)는 추후 별도 튜닝.
func _fake_clear_pretear() -> void:
	if host.goal_reached or not is_inside_tree() or _fake_clear_layer == null:
		return
	host._run_glitch(0.55, 0.3)
	get_tree().create_timer(1.1, false).timeout.connect(_fake_clear_tear)

# 본 찢김 · 화면 전체 글리치 셰이더(슬라이스 변위 + RGB 분리)로 클리어 UI를 통째로 찢는다.
# 피크에서 문구가 오염되고, 닫히던 화면이 도로 열린다. (라벨 흔들기 반려 → 셰이더 재작업.)
func _fake_clear_tear() -> void:
	if host.goal_reached or not is_inside_tree() or _fake_clear_layer == null:
		return
	# "이미 봤음" 확정 · 찢김이 실제로 시작되는 이 시점에 기록(감사 A-7). 연출 전에 이탈하면
	# 미기록으로 남아 다음 회차에 정식 트릭을 다시 보여준다.
	GameState.rival_fake_clear_seen = true
	GameState.save_settings()
	SfxPlayer.play("boss_alert_text")
	# 강도 하향 2.2/0.9 → 1.6/0.65 · 본 찢김은 유지하되 눈 아픈 피크를 깎는다(2026-08-14).
	host._run_glitch(1.6, 0.65)
	_rival_beat_flash()
	get_tree().create_timer(0.55, false).timeout.connect(_fake_clear_corrupt)
	get_tree().create_timer(2.4, false).timeout.connect(_fake_clear_end)

func _fake_clear_corrupt() -> void:
	if _fake_clear_label != null and is_instance_valid(_fake_clear_label):
		# ■ = U+25A0(KS X 1001) · U+25AE는 Pretendard 서브셋에 없어 웹에서 두부(× 글리프와 동형 오류).
		_fake_clear_label.text = "S T■G E   C L E■R"
		_fake_clear_label.add_theme_color_override("font_color", Color(0.72, 0.42, 1.0))
		var jt := _fake_clear_label.create_tween()
		jt.tween_property(_fake_clear_label, "position", Vector2(10.0, -5.0), 0.16)
		jt.tween_property(_fake_clear_label, "position", Vector2(-7.0, 4.0), 0.2)
		jt.tween_property(_fake_clear_label, "modulate:a", 0.0, 0.6)
	if _fake_clear_rect != null and is_instance_valid(_fake_clear_rect):
		var rtw := _fake_clear_rect.create_tween()
		rtw.tween_property(_fake_clear_rect, "color:a", 0.0, 1.0)

func _fake_clear_end() -> void:
	if host.goal_reached or not is_inside_tree():
		return
	if _fake_clear_layer != null and is_instance_valid(_fake_clear_layer):
		_fake_clear_layer.queue_free()
	_fake_clear_layer = null
	_fake_clear_rect = null
	_fake_clear_label = null
	GameState.restrict_combat_input = false
	# P3 오프닝 = 컷씬(2026-08-23) · 눈이 먼저 등장해 응시하고(그림 상태 정지 화면),
	# 다음 프레임에 세계를 멈춰 자백 + VEIL 안내 2줄을 읽는다. 컷씬 종료 후 응시 유예 3.0s가
	# 마저 흐른 뒤 첫 볼리. VEIL 줄이 온전히 나오는 건 억압 연출의 예외 · 판별 정보는 컷씬이
	# 전달하고, 억압(1.4s 끊김)은 전투 중 보조 자막이 담당한다(사용자 2026-08-23 가독 우선).
	_start_rival_p3(3.0)
	call_deferred("_p3_opening_cutscene")

# P3 오프닝 컷씬 · 자백(이번 런 이력 변형 3종) + VEIL 동요·창 안내.
func _p3_opening_cutscene() -> void:
	if not is_inside_tree() or host.goal_reached or _rival_phase != 2:
		return
	# 사망 재시작에선 자백 컷씬(세계 정지)을 생략하고 짧은 창 안내 1줄만 전투 중에 흘린다(2026-08-30).
	if not GameState.rival_cutscene_first_time("p3"):
		get_tree().create_timer(1.4, false).timeout.connect(_p3_restart_line)
		return
	# 정보 축적형 공개(2026-08-23) · 자백이 이번 런의 이력을 회수한다: 막4+ 루트맵에서 유인
	# (? 귀띔)을 따랐으면 "그것도 나였다", 봤지만 안 따랐으면 그 불신을 짚는다. 조우 없으면 원형.
	var confession: String
	if GameState.rival_lure_followed >= 1:
		# EN: "You know this screen. I drew it. Those tips I gave you
		#      when you picked your routes. Also my voice."
		confession = "이 화면, 익숙하시죠. 제가 그렸습니다.\n경로 고를 때 드린 귀띔도, 제 목소리였고요."
	elif GameState.rival_lure_shown >= 1:
		# EN: "You know this screen. I drew it. And you never once took my word at the forks."
		confession = "이 화면, 익숙하시죠. 제가 그렸습니다.\n경로 고를 때는 저를 한 번도 안 믿으시더니."
	else:
		confession = "이 화면, 익숙하시죠. 제가 그렸습니다."
	# B안(2026-09-04) · 이 순간 화면 = 스캔라인 짜임의 눈 하나(그림 상태). 안내는 창 문법만.
	# 그려진 벽·발판은 2장에 실제로 나타날 때 라이벌이 직접 말한다(화면에 없는 것을 미리 지칭하지 않는다).
	host._play_story_dialogue([
		{"who": "rival", "text": confession},
		# EN: "That signal just now. It wasn't mine."
		{"who": "veil", "text": "방금 그 신호, 제가 보낸 게 아닙니다."},
		# EN: "That eye is only a picture right now. Bullets land only while it shows itself."
		{"who": "veil", "text": "저 눈, 지금은 그림입니다. 모습을 드러내는 동안에만 탄이 박힙니다."},
	])

# 재시작·체크포인트 진입용 짧은 창 안내 · 억압(1.4s 컷) 안에 핵심어가 들어가게 짧게.
func _p3_restart_line() -> void:
	if not is_inside_tree() or host.goal_reached or _rival_phase != 2:
		return
	# EN: "Bullets land only while the eye shows itself."
	host._show_veil_subtitle("눈이 드러날 때만 탄이 박힙니다.", 3.0)

# ─── P3 · 거짓 VEIL의 눈(FalseVeil) 3장 구조 + 무표시 위협 + 무대 다시 그리기 ───
# (final_boss_rework §9 B안 · 2026-09-04) 1장 겨눔(창 학습) → 2장 추격(눈이 도망가며 벽·발판을 그린다)
# → 3장 대면(그릴 방이 없다 · 배경이 와이어로 벗겨지고 잔해가 떨어진다 · 상시 실체 결투).
# 장 전환 = 무대 실변형 + 자막(명명 연출 = 룰 변화 원칙). '가짜' 어휘·억제 미사일·창당 상한 전부 폐지.
var _false_veil: Node2D = null
var _p3_assist_timer: Timer = null
var _p3_assist_spoken: bool = false   # 지각 보조 의도 발화 1회(이후 표시는 시안 취소선이 말한다)
var _p3_bar_layer: CanvasLayer = null
var _p3_chapter: int = 1
var _p3_drawn: Array = []             # 2장 그림(앞벽) · 다시 그릴 때/3장 진입 시 정리
var _p3_front_wall: Node = null        # 2장 · 지금 눈 앞에 선 벽(찢어야 창이 열린다)
var _p3_erased: Node2D = null          # 2장 · 지금 지워 둔 진짜 발판 1개(누적 ≤ 1)
var _p3_beam_line_shown: bool = false  # 1장 첫 조준선 안내 1회
var _p3_front_wall_line_shown: bool = false   # 2장 첫 앞벽 안내 1회
var _p3_erase_line_shown: bool = false        # 지워진 발판 보조 안내 1회(= _p3_assist_spoken 계약명)
var _p3_redraw_band: Node2D = null    # 2장 다시 그리기 예고 밴드(스윕 예고 문법)
var _p3_wire: Node2D = null           # 3장 · 배경 와이어 벗김 오버레이
var _p3_shudder_timer: Timer = null

# 2장 무대 변형(3차 리워크 §11.4 · 2026-09-11) · 슬롯 벽 9 + 거짓 발판 6을 폐지하고 자리 종속 2개로.
#  ① 앞벽 1 = 눈과 요원 사이 P3_FRONT_WALL_DX에 선다. 이 벽을 찢는 것이 창을 여는 유일한 행동이라
#     위치가 자리에 묶인다(슬롯 회전이 필요 없어졌다 · §11.14 "벽이 자리 종속").
#  ② 지우기 1 = 진짜 발판 하나를 실제로 끈다. 밟을 이유 없는 거짓 다리 대신 쓰던 길이 사라진다.
const P3_FRONT_WALL_DX: float = 110.0      # 눈에서 요원 쪽으로 이만큼
const P3_FRONT_WALL_MIN_DX: float = 60.0   # 클램프 후 이만큼도 못 남으면 벽을 세우지 않는다
const P3_WALL_HALF_W: float = 12.0         # DrawnWall 폭 24의 절반(발판 span 안에 들게)
# 지우지 않는 발판 · 상층 연결 계단 2개(여기가 끊기면 데크로 오를 길이 사라진다 · §11.13 리스크 9).
const P3_ERASE_EXCLUDE: Array = [Vector2(700.0, 892.0), Vector2(1700.0, 892.0)]
const P3_ERASE_ASSIST_DX: float = 320.0    # 지각 보조(시안 취소선)를 긋는 거리

func _build_fv_bar(fv: Node2D) -> void:
	_p3_bar_layer = CanvasLayer.new()
	_p3_bar_layer.layer = 21
	host.add_child(_p3_bar_layer)
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_p3_bar_layer.add_child(holder)
	var name_lbl := Label.new()
	name_lbl.text = "?"
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.add_theme_color_override("font_color", Color(0.85, 0.50, 1.0))
	name_lbl.position = Vector2(320.0, 77.0)
	name_lbl.size = Vector2(112.0, 20.0)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	holder.add_child(name_lbl)
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.06, 0.10, 0.85)
	bg.position = Vector2(440.0, 84.0)
	bg.size = Vector2(400.0, 8.0)
	holder.add_child(bg)
	var fill := ColorRect.new()
	fill.color = Color(0.45, 0.38, 0.55)
	fill.position = Vector2(440.0, 84.0)
	fill.size = Vector2(400.0, 8.0)
	holder.add_child(fill)
	# 장 경계 눈금 · 1장 30% / 2장 40% / 3장 30%(final_boss_rework §9.2).
	for frac in [0.70, 0.30]:
		var tick := ColorRect.new()
		tick.color = Color(0.10, 0.07, 0.14, 0.95)
		tick.position = Vector2(440.0 + 400.0 * float(frac) - 1.0, 83.0)
		tick.size = Vector2(2.0, 10.0)
		holder.add_child(tick)
	var upd := FalseVeilBarUpdater.new()
	upd.fv = fv
	upd.fill = fill
	_p3_bar_layer.add_child(upd)

# hold = 개시 응시 유예(FalseVeil intro_hold) · 컷씬 개정(2026-08-23) 후 읽기는 컷씬이 담당,
# 유예는 응시 비트 전담. 첫 흐름 3.0s(컷씬 종료 후 눈맞춤 한 박자 뒤 첫 볼리) ·
# 체크포인트 재진입 3.6s(컷씬 없음 · 재고지 자막 1.4s를 덮는 최소 창).
func _start_rival_p3(hold: float = 3.0) -> void:
	if host.goal_reached or not is_inside_tree() or _false_veil != null:
		return
	_rival_phase = 2
	_rival_hold = true
	_p3_chapter = 1
	GameState.rival_phase_reached = 2
	host._break_rival_lock(2)
	host._run_glitch(0.6, 0.38)
	var fv := FalseVeil.new()
	# 눈 HP 레벨 스케일 · 고정 6은 s13 빌드에 SOLID 한두 창이면 녹아 "재미도 감동도 없다"
	# (사용자 2026-08-14). 2026-08-15 재상향(8+1.5lv, lv18=35). B안은 이 HP를 3장 몫 30/40/30으로
	# 나눈다(FalseVeil) · 길이는 상한 튕김 대신 구조(2장 항법 · 3장 결투)가 보장한다.
	# 눈 체력도 화력 배율로(2026-09-11 저녁) · 기본 56 = 1장 3창 · 2장 5창 · 3장 8s / 17픽 510 = 1장 2창 · 2장 4창 · 3장 5s.
	fv.max_hp = int(round(56.0 * GameState.offense_factor()))
	fv.hp = fv.max_hp
	fv.intro_hold = hold
	# 실체화 후보 = 각 데크·지면의 가슴 높이(데크 y - 30 · 수평 사격으로 바로 맞는 높이) 13곳.
	# 1장·3장은 FalseVeil._pick_near_anchor가 플레이어가 닿을 수 있는 곳을, 2장은 _pick_perch가
	# 먼 도망 자리를 고른다(known_issues "이동 속도 × 창 길이 ≥ 거리").
	var p3_anchors: Array = [
		Vector2(560.0, 1190.0), Vector2(1840.0, 1190.0),            # 지면
		Vector2(300.0, 1022.0), Vector2(2100.0, 1022.0),            # 좌·우 낮은 데크(1052)
		Vector2(1100.0, 970.0), Vector2(1300.0, 970.0),             # 중앙 낮은 데크(1000)
		Vector2(640.0, 862.0), Vector2(1760.0, 862.0),              # 중층(892)
		Vector2(1200.0, 830.0),                                     # 중앙 상단(860)
		Vector2(380.0, 706.0), Vector2(520.0, 706.0),               # 좌 상단 데크(736)
		Vector2(1880.0, 706.0), Vector2(2020.0, 706.0),             # 우 상단 데크(736)
	]
	fv.setup(p3_anchors)
	# 다회차 기억 변주(§7) · 2장 도망 자리 순서·그림 자리 순서를 회차로 회전("네가 외운 자리에는 없다").
	# 개수·창 길이·HP는 불변.
	fv.memory_shift = GameState.rival_kills
	# deferred · volley_started는 take_damage(물리 콜백)에서 발화, 동기 스폰은 flushing 에러
	# (2026-08-20 실플레이 로그 실측 · BossSentinel 소환과 동형). redraw도 같은 경로(물리 틱 안).
	fv.volley_started.connect(_on_p3_volley, CONNECT_DEFERRED)
	# defeated도 take_damage(물리 콜백) 발화다 · 핸들러가 무대 정리·queue_free·time_scale까지 건드려
	# 물리 틱 안에서 돌면 안 된다(2026-09-11 검토 · deferred_spawn 불변식 대상).
	fv.defeated.connect(_on_false_veil_defeated, CONNECT_DEFERRED)
	fv.chapter_changed.connect(_on_p3_chapter_changed, CONNECT_DEFERRED)
	fv.redraw_requested.connect(_on_p3_redraw_requested, CONNECT_DEFERRED)
	fv.beam_aimed.connect(_on_p3_beam_aimed, CONNECT_DEFERRED)
	fv.position = Vector2(1200.0, 600.0)
	host.add_child(fv)
	_false_veil = fv
	_build_fv_bar(fv)
	# 신뢰 = 지각 보조(§7.2): warm이 가장 자주, thaw는 드물게, cold는 혼자 읽는다(tell은 전원 상시).
	# 3차 리워크 보조 대상 = 2장에서 지워 둔 진짜 발판(시안 취소선 · 거짓 발판 폐지).
	var band: String = GameState.veil_register_band()
	if band != "cold":
		_p3_assist_timer = Timer.new()
		_p3_assist_timer.wait_time = 6.0 if band == "warm" else 10.0
		host.add_child(_p3_assist_timer)
		_p3_assist_timer.timeout.connect(_veil_assist_tick)
		_p3_assist_timer.start()

# 장 전환(FalseVeil chapter_changed) · 무대 실변형 + 자막 + 연출.
# 2 = 추격: 첫 자리 이동과 함께 redraw_requested가 따라오므로 여기선 자막·연출만.
# 3 = 대면: 그림 전부 소거 + 배경 와이어 벗김 + 낙하 잔해 3존 + 방 진동(기존 후반 자산 유지).
func _on_p3_chapter_changed(ch: int) -> void:
	if host.goal_reached or not is_inside_tree():
		return
	_p3_chapter = ch
	host._run_glitch(0.55, 0.32)
	_rival_beat_flash()
	SfxPlayer.play("boss_phase_change")
	if ch == 2:
		# EN: "Sharp eyes. Then let me fix the room. One wall up, one floor gone."
		host._show_rival_subtitle("잘 보시네요. 그럼 방을 고치죠. 벽 하나 세우고, 발판 하나 지우고.", 3.4)
	elif ch == 3:
		_p3_clear_drawn(true)
		_p3_front_wall = null
		_p3_restore_erased()   # 지운 발판은 3장 진입에 전부 돌아온다(방이 그대로 남는다)
		if _p3_redraw_band != null and is_instance_valid(_p3_redraw_band):
			_p3_redraw_band.queue_free()
			_p3_redraw_band = null
		if _p3_assist_timer != null and is_instance_valid(_p3_assist_timer):
			_p3_assist_timer.stop()
		# EN: "...Nothing left to draw. Then we finish it in this room, as it is."
		host._show_rival_subtitle("...더 그릴 게 없군요. 그럼 이 방 그대로 끝내죠.", 3.2)
		# 배경 벗김 · 발판 윤곽이 와이어로 남고 화면 전체에 옅은 스캔라인(1.5s에 걸쳐 차오름 · 점멸 없음).
		if _p3_wire == null or not is_instance_valid(_p3_wire):
			var wire := P3Wire.new()
			wire.plats = host._debris_mark_platforms()
			host.add_child(wire)
			_p3_wire = wire
		# 낙하 잔해 3존(final_boss_rework §6-1) · 진동이 실제 붕괴로 이어지는 체감.
		# 존이 최상단 데크(300~600/1800~2100)와 중앙 상단(1090~1310)을 전부 덮는다(캠핑 대책 ②).
		if _p3_debris_nodes.is_empty():
			var plats: Array = host._debris_mark_platforms()
			# first = 첫 예고까지의 초(§11.4) · 3장 창이 1.2s밖에 안 되는 빌드에서도 잔해를 한 번은 본다
			# (구 어림 phase·2.2는 첫 착지 4.3s라 17픽 3장에서 한 번도 안 나왔다).
			for cfg0 in [{"x_min": 290.0, "x_max": 1000.0, "interval": 6.0, "first": 0.8},
					{"x_min": 1000.0, "x_max": 1400.0, "interval": 8.0, "first": 0.8},
					{"x_min": 1400.0, "x_max": 2110.0, "interval": 6.5, "first": 0.8}]:
				var fd := FallingDebris.new()
				host.add_child(fd)
				fd.setup(cfg0, 1220.0, plats)
				_p3_debris_nodes.append(fd)
		if _p3_shudder_timer == null or not is_instance_valid(_p3_shudder_timer):
			_p3_shudder_timer = Timer.new()
			_p3_shudder_timer.wait_time = 3.2
			host.add_child(_p3_shudder_timer)
			_p3_shudder_timer.timeout.connect(_p3_room_shudder)
			_p3_shudder_timer.start()

# 3장 · 방 렌더가 흔들린다(짧은 글리치 + 미세 흔들림, 광과민 기준 내 저강도).
func _p3_room_shudder() -> void:
	if host.goal_reached or _false_veil == null or not is_instance_valid(_false_veil):
		if _p3_shudder_timer != null and is_instance_valid(_p3_shudder_timer):
			_p3_shudder_timer.stop()
		return
	host._run_glitch(0.35, 0.22)
	host._camera_shake(3.0, 0.18)

# 2장 · 눈이 새 자리에 앉으며 무대를 다시 그린다. 예고 밴드(스윕 예고 문법 1.0s · 요원과 자리 사이
# 구간) → 기존 그림 소거 → 새 그림(앞벽 1 + 발판 1 지우기). 예고 중 다시 요청되면 최신 것만.
func _on_p3_redraw_requested(perch: Vector2, _prev: Vector2) -> void:
	if _rival_phase != 2 or host.goal_reached or not is_inside_tree() or _p3_chapter != 2:
		return
	if host.player == null or not is_instance_valid(host.player):
		return
	var px: float = host.player.global_position.x
	var x0: float = minf(px, perch.x) - 80.0
	var x1: float = maxf(px, perch.x) + 80.0
	if _p3_redraw_band != null and is_instance_valid(_p3_redraw_band):
		_p3_redraw_band.queue_free()
	var band := P3RedrawBand.new()
	band.x0 = x0
	band.x1 = x1
	host.add_child(band)
	_p3_redraw_band = band
	SfxPlayer.play("enemy_sniper_charge", -4.0)
	band.finished.connect(func() -> void:
		_p3_draw_region(x0, x1, perch))

# 2장 무대 변형 본체 · 앞벽 1 + 발판 지우기 1(3차 리워크 §11.4 R8·R9).
# 구간(x0~x1)은 예고 밴드가 이미 보여 준 범위라 변형은 그 안에서만 일어난다.
func _p3_draw_region(_x0: float, _x1: float, perch: Vector2) -> void:
	if _rival_phase != 2 or host.goal_reached or not is_inside_tree() or _p3_chapter != 2:
		return
	if host.player == null or not is_instance_valid(host.player):
		return
	_p3_clear_drawn(true)
	_p3_front_wall = null
	if _false_veil != null and is_instance_valid(_false_veil):
		_false_veil.set("front_wall", null)
	var px: float = host.player.global_position.x
	var py: float = host.player.global_position.y
	var plats: Array = host._debris_mark_platforms()
	# 눈이 앉은 발판 · 자리 y는 윗면보다 18px 위(실체화 후보 좌표 규약). 없으면 지면이다.
	var perch_i: int = _p3_plat_index(plats, perch.x, perch.y + 18.0)
	var span_a: float = 0.0
	var span_b: float = 2400.0
	var floor_y: float = 1220.0
	if perch_i >= 0:
		var pp: Dictionary = plats[perch_i]
		span_a = float(pp.get("x_min", 0.0))
		span_b = float(pp.get("x_max", 0.0))
		floor_y = float(pp.get("y", 1220.0)) - 12.0
	# ① 앞벽 · 요원 쪽으로 110px. 자리 발판 밖으로 나가면 허공에 뜨므로 span 안으로 클램프하고,
	# 눈과의 거리가 60px도 안 남으면(좁은 계단 자리) 아예 세우지 않는다 = 그 자리는 사거리 규칙으로 열린다.
	var side: float = 1.0 if px >= perch.x else -1.0
	var wx: float = clampf(perch.x + side * P3_FRONT_WALL_DX,
		span_a + P3_WALL_HALF_W, span_b - P3_WALL_HALF_W)
	if absf(wx - perch.x) < P3_FRONT_WALL_MIN_DX:
		emit_signal("p3_front_wall_skipped")
	else:
		var wall := DrawnWall.new()
		wall.h = 150.0 if perch_i < 0 else 120.0
		host.add_child(wall)
		wall.global_position = Vector2(wx, floor_y)
		wall.reset_physics_interpolation()
		# 찢김은 Bullet의 물리 콜백 안이다 · 눈의 창 개방은 반드시 deferred로 넘긴다.
		wall.torn_by_shot.connect(_on_p3_front_wall_torn, CONNECT_DEFERRED)
		_p3_drawn.append(wall)
		_p3_front_wall = wall
		if _false_veil != null and is_instance_valid(_false_veil):
			_false_veil.set("front_wall", wall)
		emit_signal("p3_front_wall_drawn", wall)
		if not _p3_front_wall_line_shown:
			_p3_front_wall_line_shown = true
			# EN: "Shoot the wall. The eye is behind it."
			host._show_veil_subtitle("벽을 쏘십시오. 눈은 그 뒤에 있습니다.", 3.0)
	# ② 발판 지우기 · 이전에 지운 것을 먼저 되돌려 누적이 항상 1개다.
	# 제외 = 눈이 앉은 발판(거기만 남기면 접근이 불가) · 요원 발밑(발밑이 빠지는 건 부당) · 상층 계단 2개.
	_p3_restore_erased()
	# 요원과 자리의 중점에 가장 가까운 발판 · 높이까지 본다(x만 보면 동선과 무관한 층이 뽑힌다).
	var mid: Vector2 = Vector2((px + perch.x) * 0.5, (py + perch.y) * 0.5)
	var foot_i: int = _p3_plat_index(plats, px, py)
	var best_i: int = -1
	var best_d: float = 1.0e9
	for i in plats.size():
		if i == perch_i or i == foot_i:
			continue
		var pd: Dictionary = plats[i]
		var cx: float = (float(pd.get("x_min", 0.0)) + float(pd.get("x_max", 0.0))) * 0.5
		var cy: float = float(pd.get("y", 0.0))
		if _p3_erase_excluded(cx, cy):
			continue
		var d: float = Vector2(cx, cy).distance_to(mid)
		if d < best_d:
			best_d = d
			best_i = i
	if best_i < 0:
		return
	var bd: Dictionary = plats[best_i]
	var bx: float = (float(bd.get("x_min", 0.0)) + float(bd.get("x_max", 0.0))) * 0.5
	var ep := P3ErasedPlatform.new()
	ep.plat_idx = best_i
	host.add_child(ep)
	if ep.erase({"x": bx, "y": float(bd.get("y", 0.0)),
			"w": float(bd.get("x_max", 0.0)) - float(bd.get("x_min", 0.0))}):
		_p3_erased = ep
		emit_signal("p3_platform_erased", best_i)
	else:
		ep.queue_free()

# 발판 목록에서 (x, 윗면 y)에 해당하는 인덱스 · 없으면 -1(지면).
func _p3_plat_index(plats: Array, x: float, surface_y: float) -> int:
	for i in plats.size():
		var pd: Dictionary = plats[i]
		if x < float(pd.get("x_min", 0.0)) - 8.0 or x > float(pd.get("x_max", 0.0)) + 8.0:
			continue
		if absf(float(pd.get("y", 0.0)) - 12.0 - surface_y) > 10.0:
			continue
		return i
	return -1

func _p3_erase_excluded(cx: float, cy: float) -> bool:
	for ex_raw in P3_ERASE_EXCLUDE:
		var ex: Vector2 = ex_raw
		if absf(cx - ex.x) < 2.0 and absf(cy - ex.y) < 2.0:
			return true
	return false

# 앞벽이 내 탄에 찢어졌다 · 눈이 그 자리에서 즉시 모습을 드러낸다(찢김 = 빔 2연의 예고).
func _on_p3_front_wall_torn() -> void:
	if _rival_phase != 2 or host.goal_reached or not is_inside_tree():
		return
	if _false_veil == null or not is_instance_valid(_false_veil):
		return
	_false_veil.call("notify_wall_torn")

# 지워 둔 발판 복원 · 다음 자리·3장 진입·페이즈 종료에서 부른다(누적 ≤ 1 보장).
func _p3_restore_erased() -> void:
	if _p3_erased == null or not is_instance_valid(_p3_erased):
		_p3_erased = null
		return
	var idx: int = int(_p3_erased.get("plat_idx"))
	_p3_erased.call("restore")
	_p3_erased = null
	emit_signal("p3_platform_restored", idx)

# 1장 첫 조준선 · 선이 곧 발사선이라는 안내 1회.
func _on_p3_beam_aimed(_idx: int) -> void:
	if host.goal_reached or not is_inside_tree() or _p3_beam_line_shown:
		return
	if _p3_chapter != 1:
		return
	_p3_beam_line_shown = true
	# EN: "It fires along that line. Step off the line."
	host._show_veil_subtitle("저 선으로 쏩니다. 선에서 비키십시오.", 3.0)

# 앞벽 소거 · fade=true면 흩어지는 연출로, false면 즉시(지운 발판 복원은 _p3_restore_erased).
func _p3_clear_drawn(fade: bool) -> void:
	for n in _p3_drawn:
		if n != null and is_instance_valid(n):
			if fade and (n as Node).has_method("fade_out"):
				(n as Node).call("fade_out")
			else:
				(n as Node).queue_free()
	_p3_drawn.clear()

# P3 무대 소품 정리(격파·페이즈 종료 공용) · 앞벽·지운 발판 복원·예고 밴드·와이어·캠핑 경고/가시.
func _p3_clear_stage_props() -> void:
	_p3_clear_drawn(false)
	_p3_front_wall = null
	_p3_restore_erased()
	if _p3_redraw_band != null and is_instance_valid(_p3_redraw_band):
		_p3_redraw_band.queue_free()
	_p3_redraw_band = null
	if _p3_wire != null and is_instance_valid(_p3_wire):
		_p3_wire.queue_free()
	_p3_wire = null
	if _p3_camp_warn != null and is_instance_valid(_p3_camp_warn):
		_p3_camp_warn.queue_free()
	_p3_camp_warn = null
	if _p3_camp_spikes != null and is_instance_valid(_p3_camp_spikes):
		_p3_camp_spikes.queue_free()
	_p3_camp_spikes = null

# P3 볼리 · 눈이 잠복에 들어갈 때(1장)·3장 홀수 워프마다 "무표시 진짜 위협" 투입(VeilSight가 마커 생략 ·
# 라이벌이 렌더를 쥔 방에서 내 VEIL의 표식이 지워진다). 누적 상한 3 · 안 잡고 버티는 플레이어에게 무한 적체 방지.
func _on_p3_volley() -> void:
	if _rival_phase != 2 or host.goal_reached or not is_inside_tree():
		return
	var alive_p3: int = 0
	for e in get_tree().get_nodes_in_group("enemy"):
		if (e as Node).has_meta("no_marker"):
			alive_p3 += 1
	if alive_p3 >= 3:
		return
	SfxPlayer.play("hatch_open")
	for p in [Vector2(180.0, 1190.0), Vector2(2220.0, 1190.0)]:
		var n: CharacterBody2D = host._spawn_enemy(0, p)
		n.set_meta("no_marker", true)
	host._enemies_remaining += 2

# 지각 보조는 시안 취소선(시각)이 말한다 · 지울 때마다 말로 중계하던 로테이션은 "작위적·오글거림" 반려
# (사용자 2026-08-14 3차). 첫 표시 때 의도 한 줄만, 이후엔 침묵. 대상 = 지금 지워 둔 진짜 발판 1개
# (요원 320px 안 · 거짓 발판 폐지로 대상이 하나가 됐다 · §11.4 지각 보조).
func _veil_assist_tick() -> void:
	if host.goal_reached or _false_veil == null or not is_instance_valid(_false_veil):
		if _p3_assist_timer != null and is_instance_valid(_p3_assist_timer):
			_p3_assist_timer.stop()
		return
	if host.player == null or not is_instance_valid(host.player):
		return
	if _p3_erased == null or not is_instance_valid(_p3_erased):
		return
	if bool(_p3_erased.get("marked")):
		return
	if _p3_erased.global_position.distance_to(host.player.global_position) > P3_ERASE_ASSIST_DX:
		return
	_p3_erased.call("mark_by_veil")
	if not _p3_assist_spoken:
		_p3_assist_spoken = true
		_p3_erase_line_shown = true
		# EN: "That floor is gone. Step on it and you fall through."
		host._show_veil_subtitle("저 발판, 지워졌습니다. 밟으면 빠집니다.", 2.6)

func _on_false_veil_defeated() -> void:
	if _rival_phase != 2 or host.goal_reached:
		return
	_rival_phase = 3
	GameState.rival_phase_reached = 0   # 정복 · 체크포인트 경계 해제(지속 플래그 원칙)
	GameState.rival_kills += 1          # 라이벌 기억(축 C) · 처치 누적(다음 회차 인트로 변형)
	# 다회차 기억 · 이번 격파의 공략 방식을 영속 프로필로(다음 회차 변주의 씨앗).
	# P2를 체크포인트로 건너뛴 시도(-1)는 이전 기억을 지우지 않는다.
	if _p2_first_side_attempt >= 0:
		GameState.rival_boss_first_side = _p2_first_side_attempt
	if _false_veil != null and is_instance_valid(_false_veil):
		GameState.rival_boss_explosive = int(_false_veil.get("last_hit_from_dir")) == 0
	GameState.save_settings()
	if _p3_assist_timer != null and is_instance_valid(_p3_assist_timer):
		_p3_assist_timer.stop()
	if _p3_shudder_timer != null and is_instance_valid(_p3_shudder_timer):
		_p3_shudder_timer.stop()
	if _p3_bar_layer != null and is_instance_valid(_p3_bar_layer):
		_p3_bar_layer.queue_free()
		_p3_bar_layer = null
	for fd in _p3_debris_nodes:
		if is_instance_valid(fd):
			(fd as Node).queue_free()
	_p3_debris_nodes.clear()
	_p3_clear_stage_props()
	# 격파 슬로우 비트(§2.4) · 시간이 잠깐 늘어지고 눈이 천천히 감긴다(FalseVeil DYING 연출과 정렬).
	Engine.time_scale = 0.35
	get_tree().create_timer(0.55, true, false, true).timeout.connect(func() -> void:
		Engine.time_scale = 1.0)
	# 잔여 무표시 위협 정리 · 분신이 소멸하면 그 손도 흩어진다.
	for e in get_tree().get_nodes_in_group("enemy"):
		if (e as Node).has_meta("no_marker"):
			(e as Node).queue_free()
	host._enemies_remaining = 0
	# 격파 비트 = 컷씬(2026-08-23) · 슬로우 비트와 눈 감김이 한 박자(1.3s) 흐른 뒤 세계를
	# 멈추고 두 줄을 읽는다(정지 화면 = 소멸 중인 눈). 종료 시 출구 개방.
	get_tree().create_timer(1.3, false).timeout.connect(_rival_defeat_cutscene)

# 격파 컷씬 · 처치 반응(정보 축적형 공개 2026-08-23: 공개의 본전) + 퇴장 예고.
# 서버 로그 기발견자에겐 출신(삭제가 덜 끝난 옛 빌드)을 로그의 말로 자백하고, 미발견자에겐
# 최소 보장 한 줄(내 VEIL보다 먼저 만들어졌다는 암시)로 하한선을 깐다. 상한은 §2.2 준수 ·
# 출신까지만, 원본/복제 선언 금지.
func _rival_defeat_cutscene() -> void:
	if not is_inside_tree() or host.goal_reached:
		return
	var first: String
	if GameState.found_server_log:
		# EN: "...You've stripped away every picture I drew. You saw the log.
		#      The old build they never finished deleting. That's me."
		first = "...제 그림을 전부 걷어내셨군요. 로그에서 보셨죠.\n삭제가 덜 끝난 옛 빌드. 그게 접니다."
	else:
		# EN: "...You've stripped away every picture I drew.
		#      That voice at your side, agent. It was built after me."
		first = "...제 그림을 전부 걷어내셨군요.\n지금 요원 곁의 그 목소리. 저보다 나중에 만들어진 겁니다."
	host._play_story_dialogue([
		{"who": "rival", "text": first},
		{"who": "rival", "text": "방을 내드리죠. 다음 방은 더 깊습니다."},
	], _rival_boss_release)

func _rival_boss_release() -> void:
	if not is_inside_tree() or host.goal_reached:
		return
	_rival_hold = false
	# 즉시 14-2 터널로 끊지 않는다("대뜸 복도로 보내지 말 것", 사용자 2026-08-14). 일반 맵
	# 문법대로 우측에 출구가 열리고 걸어서 나간다. 출구 도달 → 클리어 시퀀스 →
	# _transition_after_clear의 route_core_recovery 분기 → 14-2 터널(CoreTunnel). ARENA 보너스
	# XP는 _on_arena_cleared를 안 거치므로 여기서 직접 준다.
	var data: Dictionary = MapData.get_layout(GameState.current_route_id)
	var bonus_xp: int = int(data.get("arena_clear_xp", 0))
	if bonus_xp > 0:
		GameState.add_xp(bonus_xp, false)
	host._goal_type = "POSITION"
	host._goal_pos = Vector2(2280.0, 1160.0)
	host._build_goal_position()
	SfxPlayer.play("gate_unlock")

# ─── P3 캠핑 방지 = 경고 후 가시(final_boss_rework §9.3 · 사용자 확정 2026-09-03) ───
# 판정은 3차 개정(2026-08-21)의 **체류 범위 창** 그대로: 최근 이동이 300px 폭 안에 머무는 동안 타이머가
# 흐른다(왕복·점프는 창 안 = 캠핑, 다른 데크로 실제 이동만 리셋). 2.5s 체류 → 서 있는 발판 가장자리에
# 바이올렛 경고 1.2s(경고음) → 그 발판에 "그려진 가시"(진짜 가시 문법 · dmg 1)가 솟았다가 3.2s 뒤 사라진다.
# 억제 미사일(본체 위치 누설 · 15차 반려)은 폐지. 경고 중 창을 벗어나면 취소.
const P3_CAMP_SPAN: float = 300.0
const P3_CAMP_TIME: float = 2.5
const P3_CAMP_WARN: float = 1.2
const P3_CAMP_SPIKE_LIFE: float = 3.2
var _p3_min_x: float = 1e9
var _p3_max_x: float = -1e9
var _p3_camp_t: float = 0.0
var _p3_camp_warn: Node2D = null
var _p3_camp_spikes: Node2D = null
var _p3_camp_line_shown: bool = false

func _p3_camp_reset(px: float) -> void:
	_p3_min_x = px
	_p3_max_x = px
	_p3_camp_t = 0.0
	if _p3_camp_warn != null and is_instance_valid(_p3_camp_warn):
		_p3_camp_warn.queue_free()
	_p3_camp_warn = null

# 요원이 서 있는 구간 · 발밑 발판(윗면이 발에서 6px 안)이 있으면 그 발판 전체, 없으면 지면의 발밑 ±150px.
# 반환 {x0, x1, y(윗면)}.
func _p3_stand_segment() -> Dictionary:
	var px: float = host.player.global_position.x
	var py: float = host.player.global_position.y
	for pd_raw in host._debris_mark_platforms():
		var pd: Dictionary = pd_raw
		var top: float = float(pd.get("y", 0.0)) - 12.0
		if px >= float(pd.get("x_min", 0.0)) - 6.0 and px <= float(pd.get("x_max", 0.0)) + 6.0 and absf(py - top) <= 6.0:
			return {"x0": float(pd.get("x_min", 0.0)), "x1": float(pd.get("x_max", 0.0)), "y": top}
	return {"x0": px - 150.0, "x1": px + 150.0, "y": host.GROUND_Y}

func _tick_p3_camp(delta: float) -> void:
	if _rival_phase != 2 or _false_veil == null or not is_instance_valid(_false_veil):
		_p3_camp_reset(0.0)
		_p3_min_x = 1e9
		_p3_max_x = -1e9
		return
	if host.player == null or not is_instance_valid(host.player):
		return
	# 가시가 솟아 있는 동안은 재판정 없음(연속 발동 방지) · 사라지면 새 창.
	if _p3_camp_spikes != null and is_instance_valid(_p3_camp_spikes):
		return
	var px: float = host.player.global_position.x
	_p3_min_x = minf(_p3_min_x, px)
	_p3_max_x = maxf(_p3_max_x, px)
	if _p3_max_x - _p3_min_x > P3_CAMP_SPAN:
		# 창을 벗어나는 실제 이동 · 현 위치부터 새 창(경고 중이었으면 취소).
		_p3_camp_reset(px)
		return
	_p3_camp_t += delta
	if _p3_camp_warn == null and _p3_camp_t >= P3_CAMP_TIME:
		var seg: Dictionary = _p3_stand_segment()
		var wn := P3CampWarn.new()
		wn.x0 = float(seg.get("x0", px - 150.0))
		wn.x1 = float(seg.get("x1", px + 150.0))
		wn.y = float(seg.get("y", host.GROUND_Y))
		host.add_child(wn)
		_p3_camp_warn = wn
		SfxPlayer.play("enemy_sniper_charge", -6.0)
		if not _p3_camp_line_shown:
			_p3_camp_line_shown = true
			# EN: "Move. Purple on the ledge means spikes are coming."
			# (억압 1.4s 컷 안에 행동 지시가 들어가게 앞에 둔다 · 무맥락 검수 비고 2026-09-04)
			host._show_veil_subtitle("자리를 옮기십시오. 발판이 보라색으로 물들면 가시가 솟습니다.", 3.2)
	elif _p3_camp_warn != null and is_instance_valid(_p3_camp_warn) and _p3_camp_t >= P3_CAMP_TIME + P3_CAMP_WARN:
		var x0: float = float(_p3_camp_warn.get("x0"))
		var x1: float = float(_p3_camp_warn.get("x1"))
		var top: float = float(_p3_camp_warn.get("y"))
		_p3_camp_warn.queue_free()
		_p3_camp_warn = null
		_p3_raise_camp_spikes(x0, x1, top)
		_p3_camp_reset(px)

# 그려진 가시 · 진짜 가시(_spawn_toggleable_spike · 판정 있음)에 바이올렛 재질 + 솟음/잦아듦 트윈.
func _p3_raise_camp_spikes(x0: float, x1: float, top: float) -> void:
	var cx: float = (x0 + x1) * 0.5
	var w: float = maxf(60.0, (x1 - x0) - 24.0)
	var g: Node2D = host._spawn_toggleable_spike(cx, w, top - 6.0, 1)
	g.modulate = Color(0.85, 0.60, 1.0, 0.0)
	g.position = Vector2(0.0, 18.0)
	var tw := g.create_tween()
	tw.set_parallel(true)
	tw.tween_property(g, "modulate:a", 1.0, 0.22)
	tw.tween_property(g, "position:y", 0.0, 0.25).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(P3_CAMP_SPIKE_LIFE)
	tw.chain().tween_property(g, "modulate:a", 0.0, 0.35)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(g):
			g.queue_free()
		if _p3_camp_spikes == g:
			_p3_camp_spikes = null)
	SfxPlayer.play_at("spike_hit", Vector2(cx, top), -10.0)
	_p3_camp_spikes = g

# 14-1 안테나·코어 공용 · 재밍 그늘(jammer 그룹 + JamField) 제거(2026-09-11 저녁 · 시야 비네트 어지러움).
func _strip_jam(e: Node) -> void:
	e.remove_from_group("jammer")
	var jf := e.get_node_or_null("JamField")
	if jf != null:
		jf.queue_free()
