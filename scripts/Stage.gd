class_name Stage
extends Node2D
# 스테이지 한 판. 세계를 조립하는 순서(_ready, _build_world), 여러 모듈이 함께 쓰는 상태, 입력과 매 프레임 배선, 요원과 카메라를 맡는다.
# 나머지 기능은 scripts/stage/ 의 모듈로 나뉘어 있다. 모듈은 host 로 이 노드를 보고, 만든 노드는 모두 이 노드의 자식으로 붙인다.

# ─── 모듈 ───
var backdrop: StageBackdrop = StageBackdrop.new(self)            # 먼지, 색조, 탈출로 음악. 방 그림은 scripts/gfx/RoomArt.gd
var terrain: StageTerrain = StageTerrain.new(self)               # 바닥, 발판, 벽, 가시와 함정, 대피 칸
var gimmicks: StageGimmicks = StageGimmicks.new(self)            # 맵마다 다른 장치(추격 붕괴, 방어 코어, 스윕 빔, 열차, 수위, 탐조등, 바람 등)
var hud: StageHud = StageHud.new(self)                           # 체력, 경험치, 맵 이름, 신뢰도, 점수, 쿨다운
var subtitles: StageSubtitles = StageSubtitles.new(self)         # 자막, 대화 창, 보스 경보, 웨이브 배너
var waves: StageWaves = StageWaves.new(self)                     # 적 배치, 웨이브와 호출 증원, 처치 집계
var mid_gate: StageMidGate = StageMidGate.new(self)              # 중간 관문
var challenge: StageChallenge = StageChallenge.new(self)         # 도전 방
var secrets: StageSecrets = StageSecrets.new(self)               # 레버 비밀칸, 잠긴 문과 ARCTURUS 문서
var rewards: StageRewards = StageRewards.new(self)               # 경험치와 회복 오브, 황금 개체 보상
var archive: StageHiddenArchive = StageHiddenArchive.new(self)   # ??? 방(격리 서버실)의 단말기 시퀀스
var stage_clear: StageClear = StageClear.new(self)               # 골, 클리어 연출, 다음 장면으로
var rival_marks: StageRivalMarks = StageRivalMarks.new(self)     # 라이벌의 흔적(체력 칸 잠금, 화면 글리치, 막4와 막5의 색조)
var veil_beats: StageVeilBeats = StageVeilBeats.new(self)        # 맵을 지나며 나오는 VEIL 의 말과 시야 붕괴
var dark: StageDark = StageDark.new(self)                        # 레버를 당기면 불이 꺼지는 방
var night: StageNight = StageNight.new(self)                     # 어두운 방. 밝은 방에서는 아무것도 하지 않는다
var hall: StageHall = StageHall.of(self)                         # 방을 맡는 대본. 케이블이 있는 방과 시험판의 방에만 있다
var death: StageDeath = StageDeath.new(self)                     # 사망 한 박자와 사망 화면

func _init() -> void:
	# 모듈은 맨 앞의 자식이 된다. 자식은 뒤에서부터 지워지므로, 다른 노드가 사라지며 모듈을 부르는 동안에도 모듈이 살아 있다.
	for module: StageModule in [
		backdrop, terrain, gimmicks, hud, subtitles, waves, mid_gate, challenge,
		secrets, rewards, archive, stage_clear, rival_marks, veil_beats, dark, night, hall, death,
	]:
		add_child(module)

# 기본값 · MapData가 비었을 때 폴백. 실제로는 _ready에서 MapData 기반으로 덮어씀.
var STAGE_LENGTH: float = 4400.0
var GROUND_Y: float = 600.0
var PLAYER_START: Vector2 = Vector2(140.0, 540.0)

# world_layout 템플릿 시스템 · _ready에서 MapData에서 읽음
var _world_type: String = "HORIZONTAL"
var _world_size: Vector2 = Vector2(4400.0, 720.0)
var _camera_mode: String = "HORIZONTAL"
var _goal_type: String = "POSITION"
var _goal_pos: Vector2 = Vector2(4320.0, 540.0)

var player: CharacterBody2D
var camera: Camera2D

var levelup_overlay: CanvasLayer
var goal_reached: bool = false
var pending_levelup: bool = false

var pause_overlay: CanvasLayer
var settings_overlay: Control

func _ready() -> void:
	add_to_group("stage")
	# 플레이 습관 프로필 수집 시작(실플레이만 · 연습장/스토리/봇은 내부 게이트로 제외).
	GameState.profile_stage_begin()
	# 안전망: 이전 scene에서 paused=true 상태가 carry되어 새 stage가 freeze되는 패턴 차단
	# (LevelUpOverlay/도전방 fail 등에서 paused 해제 누락 시 빈 화면).
	get_tree().paused = false
	# 진입 회복 = 막 단위(2026-08-24 회복 보상 구조 개편 · 4차 피드백 "회복 보상이 필요 없다"의
	# 근본 원인이 매 스테이지 풀 힐이었다). 막 첫 스테이지(사망 복귀 포함)에서만 가득 채우고,
	# 막 안에서는 체력이 스테이지를 넘어 이월된다 · 회복(record) 루트·바닥 회복 픽업이 실보상이 된다.
	# 스토리 모드·연습장은 종전대로 항상 가득(서사/실험 공간에 압력을 주지 않는다).
	# 방 체인 중간 방(세그먼트 1+)은 어느 규칙에서든 HP 유지 · 체인은 한 스테이지다.
	# 연습장에 다녀와서 "이어하기"로 돌아온 방도 새로 들어온 것이 아니므로 멈춘 때의 체력 그대로다.
	if GameState.current_segment == 0 and not GameState.resume_in_room:
		if GameState.story_mode or GameState.playground_active or GameState.is_act_start(GameState.current_stage):
			GameState.player_hp = GameState.effective_max_hp()
		else:
			# 막 중간 이월 · 잠금 활성 등으로 실효 최대가 줄었을 때를 대비한 클램프만.
			GameState.player_hp = mini(GameState.player_hp, GameState.effective_max_hp())
	GameState.resume_in_room = false
	# BGM · 맵별 트랙 선택. ??? 방은 Gravity Static, 보스 맵은 Chrome Grit,
	# 그 외에는 stage_index 기반으로 Cold Gear(초중반)/Cold Wire(중후반) 분기.
	# Death 화면에서 set_ducked(true)였다면 stage 재진입에서 원복.
	BgmPlayer.set_ducked(false)
	BgmPlayer.set_extra_attenuation_db(0.0)   # 탈출로에서 잦아든 채 죽었어도 다음 방은 제 음량으로
	_apply_bgm_for_current_route()
	# 모바일 가상 패드 · 터치 기기에서만(데스크톱 무영향). route 분기 전에 둬서 ??? 방 포함 모든 맵에 적용.
	_build_touch_controls()
	# ??? 맵은 적/가시/골이 없는 정적 시퀀스 맵 (별도 로직)
	if GameState.current_route_id == "route_hidden":
		archive._build_hidden_archive()
		return
	GameState.restrict_combat_input = false
	# MapData에서 세계 형태 / 시작 / 골 / 카메라 모드 로드
	_load_world_meta()
	_build_world()
	_build_player()
	_build_camera()
	hud._build_hud()
	waves._spawn_enemies()
	rewards._build_rewards()
	stage_clear._build_goal()
	veil_beats._setup_veil_mistakes()
	# 시야 붕괴 후속 맵 진입 경고 · _setup_veil_mistakes(연습장 early-return)와 분리해 따로 호출.
	# 자체적으로 veil_degraded를 검사하므로(self-gate), 연습장의 시야붕괴 토글로도 테스트된다.
	veil_beats._arm_degraded_hazard_warning()
	veil_beats._setup_veil_sight()
	veil_beats._build_interference()
	challenge._setup_challenge_mode()
	secrets._build_lever_puzzles()
	var taken: bool = night.open_room()          # 어두운 방에 접속함이 있을 수도 있어 둘 다 묻는다
	taken = hall.open_room() or taken
	if not taken and GameState.playground_active:      # 시험판의 방에는 연습장의 판을 띄우지 않는다
		add_child(PlaygroundOverlay.new())
	if GameState.cards_due > 0:
		_deal_cards.call_deferred()              # 카드를 미루던 자리에서 쓰러졌다가 돌아왔다
	RoomPages.want(RoomPages.ahead())             # 웹에서는 노는 동안 다음 방의 그림을 받아 둔다
	# 시야 역전 onset 멘트/연출은 이번 _ready에서 1회 소비 · 이후(재시도·다음 맵)엔 일반 degraded 처리.
	GameState.veil_reversal_pending = false
	# 정찰 보상 발동 안내(1회) · 강화가 조용히 켜지면 보상이 안 보인다. 효과는 VeilSight가 처리.
	if GameState.recon_note_pending and GameState.current_segment == 0:
		GameState.recon_note_pending = false
		if GameState.veilsight_recon_active:
			get_tree().create_timer(1.2, false).timeout.connect(func() -> void:
				if is_inside_tree():
					subtitles.tell(VeilDialogue.banded("정찰해 둔 자료가 있습니다. 숨은 레버와 보급품을 파란색으로 표시하겠습니다.", "정찰해 둔 자료가 있어요. 숨은 레버랑 보급품을 파란색으로 표시해 둘게요."), 3.6, null, {"once": "recon"}))

# 맵 → BGM 트랙 매핑.
# BPM 점진 증가 (Glass→Cold Gear→Cold Wire→Chrome Grit) 순서를 stage 진행과 매칭.
# 외곽·외벽·지하 통로(초중반): early. 시설 내부(중후반): mid_late. 보스: boss. ???: hidden.
const _ROUTE_TRACKS: Dictionary = {
	"route_back_alley": "early",
	"route_rooftops":   "early",
	"route_subway":     "early",
	"route_watchtower": "early",
	"route_sewers":     "early",
	"route_parking_lot": "early",
	"route_demolition_zone": "early",
	"route_pump_station": "early",
	"route_substation":  "mid_late",
	"route_testing_grounds": "mid_late",
	"route_relay_station": "mid_late",
	"route_warehouse":   "mid_late",
	"route_checkpoint":  "mid_late",
	"route_control_corridor": "mid_late",
	"route_condenser":   "mid_late",
	"route_perimeter":   "early",
	"route_gauntlet":    "mid_late",
	"route_freight_lift": "mid_late",
	"route_car_cover":  "mid_late",
	"route_collapse":   "mid_late",
	"route_core_defense": "mid_late",
	"route_scanner_sweep": "mid_late",
	"route_holdout":     "mid_late",
	"route_cooling":    "mid_late",
	"route_ward":       "mid_late",
	"route_datacenter": "mid_late",
	"route_server_hall": "mid_late",
	"route_blackout":   "mid_late",
	"route_escape":     "mid_late",
	# 처리에 따라 갈리는 탈출 네 갈래. 본편(막 5)은 막의 곡이 우선하지만, 빠뜨리면 "early" 로 떨어지므로 적어 둔다.
	# 봉쇄 게이트만 뒤에서 빛이 쫓아오고 셔터가 닫히는 방이라 쫓기는 곡을 쓴다(_apply_bgm_for_current_route).
	"route_escape_extract": "pursuit",
	"route_escape_destroy": "confront",
	"route_escape_conceal": "confront",
	"route_escape_leave":   "confront",
	# lab(SENTINEL 보스) = confront(Violet Signal) · 0~25s 빌드업에 보스 인트로 컷씬을 정렬(2026-08-10).
	# §7 reveal(처치 직후 라이벌 첫 발화)까지 라이벌 테마가 이어져 "라이벌이 지켜보던 판"의 데뷔 무대가 된다.
	"route_lab":        "confront",
	"route_hidden":     "hidden",
	"route_dark_trial": "mid_late",
	"route_dark_alley": "mid_late",
}

func _apply_bgm_for_current_route() -> void:
	if StageHall.song != "":
		BgmPlayer.play(StageHall.song)
		return
	var rid: String = GameState.current_route_id if GameState.dock_from == "" else GameState.dock_from      # 승강장에서는 지나온 곳의 곡이 이어진다
	# 14-1 최종보스전 · 전용 트랙(Chrome Grit, 구 boss 슬롯 복권). confront(Violet Signal)는
	# 막5 전체와 공유돼 고유성이 없었다(사용자 확인 2026-08-16, final_boss_rework §4-③).
	if rid == "route_core_recovery":
		BgmPlayer.play("boss")
		return
	# 보스와 숨은 방, 봉쇄 게이트는 어느 막이든 제 곡을 쓴다.
	if rid == "route_lab" or rid == "route_hidden" or rid == "route_escape_extract":
		BgmPlayer.play(str(_ROUTE_TRACKS.get(rid, "early")))
		return
	# 막4+(라이벌 영역)는 막 기반 선곡(GameState.ACTS.bgm) · 막4/5에 겹쳐 등장하는 라우트가
	# 스테이지에 따라 자동 분기(pursuit/confront)하고, 신규 라우트가 매핑 누락으로 "early" 폴백되던
	# 함정(known_issues, core_recovery 사례)도 이 구간에선 원천 차단된다. 막1~3은 라우트 매핑 유지.
	if not GameState.story_mode and GameState.act_for_stage(GameState.current_stage) >= 3:
		BgmPlayer.play(str(GameState.act_def(GameState.current_stage).get("bgm", "mid_late")))
		return
	BgmPlayer.play(str(_ROUTE_TRACKS.get(rid, "early")))

func _load_world_meta() -> void:
	# MapData를 먼저 한 번 lookup해서 세계 차원·골·카메라 모드 결정.
	# (이후 _build_platforms가 다시 lookup해서 platform/적 사용)
	var data: Dictionary = MapData.get_layout(GameState.current_route_id)
	if data.is_empty():
		# MapData 명세 없음 · 기본값(HORIZONTAL 4400×720) 유지
		return
	_world_type = str(data.get("world_type", "HORIZONTAL"))
	_world_size = data.get("world_size", _world_size)
	_camera_mode = str(data.get("camera_mode", "HORIZONTAL"))
	_goal_type = str(data.get("goal_type", "POSITION"))
	_goal_pos = data.get("goal_pos", Vector2.ZERO)
	PLAYER_START = data.get("player_start", PLAYER_START)
	STAGE_LENGTH = _world_size.x
	# ground_y는 맵별로 명시 가능 (subway는 천장 낮아 ground_y=420 등)
	GROUND_Y = float(data.get("ground_y", _world_size.y - 120.0))

@warning_ignore("unused_private_class_variable")   # 모듈이 host._room_art 로 쓴다
var _room_art: bool = false   # 새 배경(scripts/gfx)이 이 방을 그렸다. 거짓이면 단색으로 자리만 보여 준다

func _build_room_art() -> void:
	_room_art = RoomArt.build(self, MapData.get_layout(GameState.current_route_id), _world_size, GROUND_Y, _camera_mode)

func _build_world() -> void:
	_build_room_art()
	backdrop._build_background()
	terrain._build_ground()
	terrain._build_platforms()
	terrain._build_moving_platforms()
	terrain._build_destructible_covers()
	terrain._build_hurdles()
	terrain._build_ceilings()
	backdrop._build_route_ambience()
	terrain._build_hazards()
	terrain._build_traps()
	secrets._build_locked_door()
	terrain._build_wall(-50.0)
	terrain._build_wall(STAGE_LENGTH + 50.0)
	gimmicks._build_chase_hazard()
	gimmicks._build_defense_core()
	terrain._build_cover_niches()
	gimmicks._build_sweep_beam()
	gimmicks._build_train_hazard()
	gimmicks._build_water_level()
	gimmicks._build_searchlights()
	gimmicks._build_wind()
	gimmicks._build_arc_zones()
	gimmicks._build_debris_zones()
	gimmicks._build_conveyors()
	gimmicks._build_shutters()
	gimmicks._build_drips()
	gimmicks._build_discharge_jets()
	dark.ready_room()
	night.ready_room()
	mid_gate._build_mid_gate()
	veil_beats._build_route_lines()
	gimmicks._build_fake_watchers()
	gimmicks._play_arrival_beat()

@warning_ignore("unused_private_class_variable")   # 모듈이 host._map_data 로 쓴다
var _map_data: Dictionary = {}

func _build_player() -> void:
	player = CharacterBody2D.new()
	player.set_script(load("res://scripts/Player.gd"))
	player.collision_layer = 2
	# 마스크 1(월드) + 8(14-1 P3 그려진 벽 · 요원과 내 탄만 막는 전용 레이어 · scripts/boss/DrawnWall.gd).
	player.collision_mask = 1 | 8
	var col := CollisionShape2D.new()
	col.name = "Collision"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(28.0, 56.0)
	col.shape = shape
	col.position = Vector2(0, -28.0)
	player.add_child(col)
	add_child(player)
	player.global_position = PLAYER_START
	player.reset_physics_interpolation()
	player.died.connect(death._on_player_died)
	player.damaged.connect(_on_player_damaged)
	player.revived.connect(_on_player_revived)
	# 접지 그림자 · 점프 중에도 착지 지점이 바닥에 남는다(전 엔티티 공통 폴리시 2026-08-17).
	var psh := GroundShadow.new()
	psh.target = player
	psh.base_width = 30.0
	player.set("shade", psh)
	add_child(psh)

func _build_camera() -> void:
	RenderingServer.global_shader_parameter_set("view_lift", 0.0)
	camera = Camera2D.new()
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.zoom = Vector2(1.0, 1.0)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	# camera_mode별 limits / parent 분기
	match _camera_mode:
		"HORIZONTAL":
			camera.limit_left = 0
			camera.limit_right = int(STAGE_LENGTH)
			camera.limit_top = -200
			camera.limit_bottom = int(GROUND_Y + 200.0)
			player.add_child(camera)
		"VERTICAL":
			camera.limit_left = 0
			camera.limit_right = int(_world_size.x)
			camera.limit_top = -200
			# 바닥(GROUND_Y) 살짝 아래까지만 · 이전 world_size.y+200은 floor_visual(GROUND_Y+300)
			# 너머라 맨 밑에 void가 비쳤음(사용자: "바닥 아래 뚫려보임").
			camera.limit_bottom = int(GROUND_Y + 120.0)
			player.add_child(camera)
		"FIXED":
			# ARENA · 카메라 고정. zoom으로 월드 전체가 보이도록.
			camera.limit_left = 0
			camera.limit_right = int(_world_size.x)
			camera.limit_top = 0
			camera.limit_bottom = int(_world_size.y)
			camera.position_smoothing_enabled = false
			_fit_arena_camera()
			# 화면 크기는 방이 열린 뒤에도 바뀐다(터치 기기는 다음 프레임에 화면 배율이 바뀐다). 한 번만 재면 둘레가 빈다.
			get_viewport().size_changed.connect(_fit_arena_camera)
			tree_exiting.connect(func() -> void: RenderingServer.global_shader_parameter_set("view_lift", 0.0))
			add_child(camera)
			camera.global_position = _world_size * 0.5
			camera.reset_physics_interpolation()
		"ARENA_FOLLOW":
			# 복층 아레나(14-1 리워크 §2.1) · 양 축 완만 추적 + 기본 살짝 줌 아웃(무대 스케일 체감).
			camera.limit_left = 0
			camera.limit_right = int(_world_size.x)
			camera.limit_top = 0
			camera.limit_bottom = int(_world_size.y)
			camera.zoom = Vector2(0.85, 0.85)
			player.add_child(camera)
		_:
			# 폴백
			camera.limit_left = 0
			camera.limit_right = int(STAGE_LENGTH)
			camera.limit_top = -200
			camera.limit_bottom = int(GROUND_Y + 200.0)
			player.add_child(camera)
	_follow_floor(0.0)      # 방이 열린 첫 장면부터 딛고 선 단에 맞춘다
	camera.make_current()

# 단을 오르는 방("camera_steps")의 카메라. 딛고 선 단이 바뀌면 화면의 아래 끝을 그 단에 맞춰, 발이 늘 같은 높이에 보이게 한다.
# 뛰는 동안에는 옮기지 않는다. 뛸 때마다 화면이 오르내리면 어지럽다. limit_smoothed 는 쓰지 않는다. 켜 두면 방에 들어설 때
# 왼쪽 벽 바깥에서 미끄러져 들어온다.
var _stand_y: float = NAN    # 딛고 선 단의 윗면
var _view_floor: float = NAN # 화면의 아래 끝을 맞춘 단의 윗면. _stand_y 를 뒤따라간다

func _follow_floor(delta: float) -> void:
	if not _map_data.get("camera_steps", false) or not is_instance_valid(player):
		return
	if is_nan(_stand_y) or player.is_on_floor():
		_stand_y = MapData.floor_top(_map_data, player.global_position.x)
	if is_nan(_view_floor):
		_view_floor = _stand_y
	var gap: float = _stand_y - _view_floor
	_view_floor = move_toward(_view_floor, _stand_y, maxf(absf(gap) * 6.0, 40.0) * delta)
	camera.limit_bottom = roundi(_view_floor + 200.0)

# 방 전체가 화면에 들어오는 배율. 화면비가 어떻든 맞는다.
# 폰에서 그대로 두면 바닥이 화면 아래에 붙어서, 바닥에 선 요원과 적이 터치 단추에 가린다. 그래서 폰에서는 화면을 아래로 내려
# 바닥을 단추 위로 올려 보여 준다. 높이 뜬 드론이 잘리지 않는 데까지만 내리고, 요원이 높은 발판에 올라서면 다시 올린다.
# 원근은 그대로 두어야 하므로 내린 만큼을 셰이더에 알려 준다.
const TOUCH_FLOOR: float = 216.0     # 화면 아래에서 바닥까지. 단추는 모두 이 선 아래에 있다(TouchControls._layout)
const TOUCH_SINK: float = 190.0      # 가장 많이 내리는 만큼. 화면 위 끝이 100 이 되어 200 에 뜬 드론까지 보인다
const TOUCH_HEAD: float = 270.0      # 딛고 선 자리에서 두 번 뛴 요원의 머리까지
var view_lift: float = 0.0           # 지금 내린 만큼. 월드 픽셀이다
var _lift_most: float = 0.0

func _fit_arena_camera() -> void:
	if camera == null or not is_instance_valid(camera) or not is_inside_tree():
		return
	var seen: Vector2 = get_viewport().get_visible_rect().size
	var fit: float = minf(seen.x / _world_size.x, seen.y / _world_size.y)
	camera.zoom = Vector2(fit, fit)
	var floor_y: float = seen.y * 0.5 + (GROUND_Y - _world_size.y * 0.5) * fit
	_lift_most = clampf((floor_y - (seen.y - TOUCH_FLOOR)) / fit, 0.0, TOUCH_SINK) if OrientationGuard.is_touch_device() else 0.0
	_show_lift(_lift_most)

func _show_lift(to: float) -> void:
	view_lift = to
	var px: int = roundi(to)
	camera.limit_top = px
	camera.limit_bottom = roundi(_world_size.y) + px
	RenderingServer.global_shader_parameter_set("view_lift", float(px))

# 딛고 선 자리가 바뀔 때만 옮긴다. 뛸 때마다 화면이 오르내리면 어지럽다.
func _tick_lift(delta: float) -> void:
	if _lift_most <= 0.0 or not is_instance_valid(player):
		return
	if is_nan(_stand_y) or player.is_on_floor():
		_stand_y = player.global_position.y
	var want: float = clampf(_stand_y - TOUCH_HEAD, 0.0, _lift_most)
	if not is_equal_approx(want, view_lift):
		_show_lift(move_toward(view_lift, want, maxf(absf(want - view_lift) * 5.0, 40.0) * delta))

# ─── 보스 SENTINEL(막3 lab). 배선은 scripts/boss/SentinelDirector.gd(2026-09-11 분리) ───
# world_layout §2.10. lab 챔버에서 단독 등장. StageWaves._spawn_enemies 가 MapData "boss" 메타를 보고 디렉터를 생성해
# 자식으로 붙이고 _spawn_boss(meta)를 부른다. 보스 인스턴스는 sentinel_director.boss. 디렉터에 닿는 자리:
# 아래 _input(인트로 스킵 전달)과 _process(_tick_boss), StageClear._begin_clear_sequence(_sentinel_reveal_done 게이트),
# StageWaves._on_enemy_killed.
var sentinel_director: SentinelDirector = null

# 보스 인트로 스킵 · 판정은 SentinelDirector._boss_intro_input. Stage의 _input 자리에서 넘겨 입력 처리 순서를 그대로 둔다.
func _input(event: InputEvent) -> void:
	if sentinel_director != null:
		sentinel_director._boss_intro_input(event)

# ─── 14-1 라이벌 보스전. 상태기는 scripts/boss/RivalBossDirector.gd(2026-09-11 분리) ───
# rival_boss 맵(route_core_recovery)에서 StageClear._build_goal 이 디렉터를 생성해 자식으로 붙인다. 디렉터에 닿는 자리:
# StageWaves 의 _spawn_enemy(p1_trickle 수확 체감), _on_enemy_killed(페이즈 전환), _can_arena_clear(_rival_hold),
# StageSubtitles._show_veil_subtitle(P3 억압), 아래 _process(_tick_p3_camp).
var rival_director: RivalBossDirector = null

@warning_ignore("unused_private_class_variable")   # 모듈이 host._enemies_remaining 로 쓴다
var _enemies_remaining: int = 0  # ARENA enemy_clear 카운트

var _death_beat_active: bool = false
var death_transition_enabled: bool = true   # 하니스(RuleSmoke)가 끈다 · 오버레이 없이 박자만 검증

func _on_player_damaged() -> void:
	# 도전 방: 피격 = 시간 페널티(1피격 강제 종료 폐지 · 2026-08-29 사용자 "스치기만 해도 갑자기
	# 꺼지는 게 어이없다"). 체력은 평소처럼 깎이고, 도전은 시간이 다 돼야 실패한다.
	if challenge.challenge_active and not challenge.challenge_failed and not goal_reached:
		challenge._challenge_hit_penalty()
	# 맞으면 화면 가장자리만 짧게 붉어지고 카메라가 살짝 흔들린다.
	# 가장자리가 물들어도 그 밑의 방이 비쳐 보이는 세기. 밝은 빨강을 진하게 덮으면 어두운 방에서는 그 순간 화면이 하얗게 튄 것처럼 보인다.
	_edge_flash(Color(0.84, 0.07, 0.10, 0.36), 0.05, 0.34)
	_camera_shake(6.0, 0.18)
	VeilFace.feel("worry", 1.4)

func _on_player_revived() -> void:
	# 부활 · 강한 흰 플래시 (전체 화면이 잠깐 밝아짐)
	_screen_flash(Color(1.0, 1.0, 1.15, 0.85), 0.05, 0.5)

# 설정에서 번쩍임을 끄면 이만큼 옅고 느리게만 물든다. 무슨 일이 있었는지는 알아야 하므로 아예 없애지는 않는다.
const FLASH_SOFT: float = 0.3

# 가장자리에서 안쪽으로 옅어지는 색. 화면 전체를 덮으면 맞은 순간에 피할 곳이 안 보이고,
# 붉은 화면이 통째로 번쩍이는 것은 광과민성 기준에서도 가장 피해야 하는 것이다.
func _edge_flash(col: Color, fade_in: float, fade_out: float) -> void:
	if not GameState.screen_fx_enabled:
		col.a *= FLASH_SOFT
		fade_in = maxf(fade_in, 0.2)
	var layer := CanvasLayer.new()
	layer.layer = 35
	add_child(layer)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/veil_vignette.gdshader")
	mat.set_shader_parameter("rim_px", 190.0)
	mat.set_shader_parameter("corner_dark", 0.0)
	mat.set_shader_parameter("screen_px", get_viewport_rect().size)
	var paint: Callable = func(a: float) -> void: mat.set_shader_parameter("calm_color", Color(col.r, col.g, col.b, a))
	paint.call(0.0)
	var rect := ColorRect.new()
	rect.material = mat
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)
	var tw := rect.create_tween()
	tw.tween_method(paint, 0.0, col.a, fade_in)
	tw.tween_method(paint, col.a, 0.0, fade_out)
	tw.tween_callback(layer.queue_free)

func _screen_flash(col: Color, fade_in: float, fade_out: float) -> void:
	if not GameState.screen_fx_enabled:
		col.a *= FLASH_SOFT
		fade_in = maxf(fade_in, 0.2)
	var layer := CanvasLayer.new()
	layer.layer = 35
	add_child(layer)
	var rect := ColorRect.new()
	rect.color = Color(col.r, col.g, col.b, 0.0)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)
	var tw := rect.create_tween()
	tw.tween_property(rect, "color:a", col.a, fade_in)
	tw.tween_property(rect, "color:a", 0.0, fade_out)
	tw.tween_callback(layer.queue_free)

# 화면을 흔든다. 흔들리는 중에 또 부르면 센 쪽을 따르고, 끝나면 늘 제자리로 돌아온다.
var _quake: Vector3 = Vector3.ZERO      # 크기(px), 남은 시간, 처음 시간
var _quake_t: float = 0.0

func _camera_shake(magnitude: float, duration: float) -> void:
	if GameState.camera_shake_enabled:
		quake(magnitude, duration, float(randi() % 628) * 0.01)   # 떨리기 시작하는 자리가 매번 다르다. 하니스는 seed() 하나로 재현된다

func quake(px: float, secs: float, at: float) -> void:
	if not GameState.camera_shake_enabled or px < _quake.x * clampf(_quake.y / maxf(_quake.z, 0.01), 0.0, 1.0):
		return
	_quake = Vector3(px, secs, secs)
	_quake_t = at

func still() -> void:
	_quake = Vector3.ZERO
	camera.offset = Vector2.ZERO

func _tick_quake(delta: float) -> void:
	if _quake.y <= 0.0 or not is_instance_valid(camera):
		return
	_quake.y -= delta
	_quake_t += delta
	var u: float = clampf(_quake.y / _quake.z, 0.0, 1.0)
	camera.offset = Vector2(sin(_quake_t * 71.0), sin(_quake_t * 59.0 + 1.3)) * _quake.x * u * u

func _process(delta: float) -> void:
	hud._refresh_hud()
	if sentinel_director != null:
		sentinel_director._tick_boss(delta)
	challenge._tick_challenge(delta)
	backdrop.tick(delta)
	veil_beats._tick_trap_warning()
	veil_beats._tick_avoid_warning()
	subtitles.tick(delta)
	mid_gate._tick_mid_gate(delta)
	dark.tick(delta)
	night.tick(delta)
	hall.tick(delta)
	waves.tick_ambushes()
	if rival_director != null:
		rival_director._tick_p3_camp(delta)
	terrain._tick_hide_zone()
	_follow_floor(delta)
	_tick_lift(delta)
	_tick_quake(delta)

# 카드를 고르기 전에 한 번 더 오르면 다음 카드로 이어서 띄운다. 전에는 뒤의 것이 말없이 사라졌다.
func _on_xp_collected(leveled_up: bool) -> void:
	if not leveled_up:
		return
	GameState.cards_due += 1
	if not pending_levelup:
		_deal_cards()

func _deal_cards() -> void:
	pending_levelup = true
	_show_levelup()

func _show_levelup() -> void:
	while night.down() or hall.busy():     # 어두운 방에서 쓰러졌다가 다시 서는 사이와, 달리는 열차 위에서는 고르게 하지 않는다
		await get_tree().process_frame
		if not is_inside_tree():
			return
	get_tree().paused = true
	var advice: Dictionary = VeilDialogue.get_levelup_advice(GameState.skills, GameState.current_route_tags, GameState.current_route_id)
	levelup_overlay = LevelUpOverlay.show(self, advice, _on_levelup_picked)

func _on_levelup_picked(_picked_id: String) -> void:
	var was: CanvasLayer = levelup_overlay
	levelup_overlay = null
	GameState.cards_due = maxi(0, GameState.cards_due - 1)
	if GameState.cards_due > 0:
		while is_instance_valid(was):        # 앞의 카드가 걷힌 다음에 띄운다. 겹쳐 띄우면 앞의 카드가 사라지면서 체력 표시를 새 카드 위에 도로 켠다
			await get_tree().process_frame
		if is_inside_tree():
			_show_levelup()
		return
	pending_levelup = false
	# 쓰러지는 사이에 조각을 먹어 뜬 카드면, 사망 화면이 멈춰 둔 세계를 다시 움직이지 않는다.
	get_tree().paused = death.screen != null

func _unhandled_input(event: InputEvent) -> void:
	# 사망 박자·사망 오버레이 중엔 일시정지 메뉴를 열지 않는다(2026-09-11). Death 오버레이가 ESC로 pause를 푼
	# 직후 같은 ESC가 여기 닿으면 메뉴가 열려 트리가 다시 pause된 채 타이틀로 넘어갔다(Death 쪽 set_input_as_handled와
	# 이중 방어 · 사망 화면 위에 일시정지 메뉴가 겹치는 것 자체도 무의미하다).
	if _death_beat_active:
		return
	if event.is_action_pressed("pause") and levelup_overlay == null:
		if pause_overlay == null:
			_show_pause()
		else:
			_hide_pause()

# 모바일 가상 패드 · 터치 기기에서만 생성한다(데스크톱/키보드 플레이엔 영향 없음).
# 게이팅은 OrientationGuard.is_touch_device() · 모바일 웹에서 부정확한 is_touchscreen_available()
# 대신 navigator.maxTouchPoints로 확인한다.
func _build_touch_controls() -> void:
	if not OrientationGuard.is_touch_device():
		return
	add_child(TouchControls.new())

func _show_pause() -> void:
	get_tree().paused = true
	SfxPlayer.play("ui_pause_open")
	pause_overlay = PauseHelper.build(self, _on_pause_resume, _on_pause_settings, _on_pause_to_title)
	add_child(pause_overlay)
	hud.show_all(false)

func _hide_pause() -> void:
	if pause_overlay != null:
		SfxPlayer.play("ui_cancel")
		pause_overlay.queue_free()
		pause_overlay = null
		hud.show_all(true)
	get_tree().paused = false

func _on_pause_resume() -> void:
	_hide_pause()

func _on_pause_settings() -> void:
	if settings_overlay != null:
		return
	var packed := load(SceneRouter.SETTINGS) as PackedScene
	if packed == null:
		return
	settings_overlay = packed.instantiate()
	settings_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	if pause_overlay != null:
		pause_overlay.add_child(settings_overlay)
	else:
		add_child(settings_overlay)
	if settings_overlay.has_signal("closed"):
		settings_overlay.closed.connect(_on_settings_closed)

func _on_settings_closed() -> void:
	if settings_overlay != null:
		settings_overlay.queue_free()
		settings_overlay = null

func _on_pause_to_title() -> void:
	if Trial.live != null:
		Trial.live.leave()
		return
	get_tree().paused = false
	GameState.reset()
	SceneRouter.go(get_tree(), SceneRouter.TITLE)

# ─── 바깥에서 Stage 의 이름으로 닿는 것 ───
# 보스 디렉터, 적과 봇, 검증 하니스(tools/)가 쓴다. 본문은 모듈에 있고 여기서는 넘기기만 한다.
# Stage 안과 모듈끼리는 이 목록을 거치지 않고 모듈을 바로 부른다.
var challenge_active: bool:
	get: return challenge.challenge_active
	set(v): challenge.challenge_active = v
var challenge_failed: bool:
	get: return challenge.challenge_failed
	set(v): challenge.challenge_failed = v
var challenge_time_remaining: float:
	get: return challenge.challenge_time_remaining
	set(v): challenge.challenge_time_remaining = v
var challenge_dark_root: Control:
	get: return challenge.challenge_dark_root
	set(v): challenge.challenge_dark_root = v
@warning_ignore("unused_private_class_variable")
var _mid_gate_mode: String:
	get: return mid_gate._mid_gate_mode
	set(v): mid_gate._mid_gate_mode = v
@warning_ignore("unused_private_class_variable")
var _mid_gate_opened: bool:
	get: return mid_gate._mid_gate_opened
	set(v): mid_gate._mid_gate_opened = v
@warning_ignore("unused_private_class_variable")
var _wave_spawned: Array:
	get: return waves._wave_spawned
	set(v): waves._wave_spawned = v

func _show_veil_subtitle(message: String, duration: float, _plain_prefix: bool = false, fast_in: bool = false) -> void:
	subtitles._show_veil_subtitle(message, duration, _plain_prefix, fast_in)

func _tell(line: String, secs: float, about: Variant = null, how: Dictionary = {}) -> void:
	subtitles.tell(line, secs, about, how)

func _show_rival_subtitle(message: String, duration: float) -> void:
	subtitles._show_rival_subtitle(message, duration)

func _purge_subtitles() -> void:
	subtitles._purge_subtitles()

func _play_story_dialogue(lines: Array, on_done: Callable = Callable(), showcase: Control = null) -> void:
	subtitles._play_story_dialogue(lines, on_done, showcase)

func _show_boss_alert(message: String, color: Color, duration: float, who: String = "VEIL") -> void:
	subtitles._show_boss_alert(message, color, duration, who)

func _refresh_hud() -> void:
	hud._refresh_hud()

func _spawn_enemy(kind: int, pos: Vector2, wave_idx: int = -1, disguise_kind: int = -1, feign: bool = false, no_reward: bool = false) -> CharacterBody2D:
	return waves._spawn_enemy(kind, pos, wave_idx, disguise_kind, feign, no_reward)

func _spawn_wave(idx: int) -> void:
	waves._spawn_wave(idx)

func _on_enemy_killed(at_position: Vector2, wave_idx: int = -1, shiny: bool = false, elite: bool = false, no_reward: bool = false, skip_orb: bool = false) -> void:
	waves._on_enemy_killed(at_position, wave_idx, shiny, elite, no_reward, skip_orb)

func _can_arena_clear() -> bool:
	return waves._can_arena_clear()

func _new_wave_telegraph(lifetime: float, pos: Vector2) -> Node2D:
	return waves._new_wave_telegraph(lifetime, pos)

func request_caller_summon(caller: Node2D) -> void:
	waves.request_caller_summon(caller)

func gate_blocks_sound(x0: float, x1: float) -> bool:
	return mid_gate.blocks_sound(x0, x1)

func _dir_from_str(s: String) -> Vector2:
	return terrain._dir_from_str(s)

func _spawn_toggleable_spike(center_x: float, w: float, base_y: float, dmg: int = 1) -> Node2D:
	return terrain._spawn_toggleable_spike(center_x, w, base_y, dmg)

func _debris_mark_platforms() -> Array:
	return gimmicks._debris_mark_platforms()

func _run_glitch(duration: float, peak: float) -> void:
	rival_marks._run_glitch(duration, peak)

func _rival_interference_flash(layer: CanvasLayer) -> void:
	rival_marks._rival_interference_flash(layer)

func _break_rival_lock(count: int) -> void:
	rival_marks._break_rival_lock(count)

func _play_rival_lock_beat(act_num: int, tries_left: int = 24) -> void:
	rival_marks._play_rival_lock_beat(act_num, tries_left)

func _build_goal_position() -> void:
	stage_clear._build_goal_position()

func _show_clear_banner(lines: Array, veil_line: String) -> void:
	stage_clear._show_clear_banner(lines, veil_line)

func _do_clear_fade(duration: float) -> void:
	stage_clear._do_clear_fade(duration)

func _lab_recovery_doc_lines() -> Array:
	return stage_clear._lab_recovery_doc_lines()

func _arcturus_document_lines() -> Array:
	return secrets._arcturus_document_lines()

func _server_log_doc_lines() -> Array:
	return secrets._server_log_doc_lines()

func _start_challenge_run() -> void:
	challenge._start_challenge_run()

func _open_death_overlay() -> void:
	death._open_death_overlay()
