extends Node2D

# 튜토리얼 맵 디자인 (좌→우 진행)
#
#   x=0   200       900    1500       2200       2700    3200   3500  3800
#   |  시작  |  이동  |  점프  |  공격  |  레벨업  |  스킬  |  대시  | 탈출 |
#
# 단계: MOVE → JUMP → ATTACK → LEVELUP → SKILL → DASH → DONE

const STAGE_LENGTH: float = 3800.0
const GROUND_Y: float = 600.0
const PLAYER_START: Vector2 = Vector2(160.0, 540.0)

const MOVE_TRIGGER_X: float = 700.0

# 점프 구간: 3단 계단. 한 번 뛰면 108px, 공중에서 한 번 더 뛰면 192px 까지 오른다.
# 첫 발판(92)과 셋째 발판(80)은 한 번 뛰어 닿고, 둘째 발판(130)은 더블 점프라야 닿는다. 110 으로 두면 발끝이 2px 모자랄 뿐이라
# 조금만 더 잘 뛰면 될 것처럼 보인다. 배워야 할 것이 따로 있다고 알 만큼 높여 둔다.
const JUMP_PLATFORM_1: Vector2 = Vector2(1050.0, 520.0)
const JUMP_PLATFORM_2: Vector2 = Vector2(1280.0, 390.0)
const JUMP_PLATFORM_3: Vector2 = Vector2(1500.0, 310.0)
const JUMP_PICKUP: Vector2 = Vector2(1500.0, 270.0)

# 공격 구간: 1마리 더미
const ATTACK_DUMMY: Vector2 = Vector2(1850.0, GROUND_Y)

# 레벨업 구간: 2마리 더미 → 오브 → 자동 레벨업
const LEVELUP_DUMMY_A: Vector2 = Vector2(2350.0, GROUND_Y)
const LEVELUP_DUMMY_B: Vector2 = Vector2(2520.0, GROUND_Y)
const LEVELUP_TRIGGER_X: float = 2200.0

# 스킬 구간: 레벨업에서 고른 스킬을 직접 시험. 더미 2마리 · 가까이 붙어 있어
# AOE/관통 등 효과를 자연스럽게 체감. 패시브여도 그냥 사격으로 처리 가능.
const SKILL_DUMMY_A: Vector2 = Vector2(2820.0, GROUND_Y)
const SKILL_DUMMY_B: Vector2 = Vector2(2920.0, GROUND_Y)

# 대시 구간: 가시 + 차단막
# 가시 폭은 1회 대시 거리(720 × 0.18 ≈ 130px) 안에 들어가야 통과 가능
const SPIKE_X_START: float = 3160.0
const SPIKE_X_END: float = 3260.0

# 골
const GOAL_X: float = 3700.0

# 빛의 자리표에 적힌 이 방의 이름. tools/bake/RoomProbe.gd 가 같은 이름으로 잰다.
const LIGHT: String = "route_training:0"

enum Step { MOVE, JUMP, ATTACK, LEVELUP, SKILL, DASH, DONE }

# 칸마다 끝에 서는 빛 차단막. 자리는 바닥의 테이프와 같다(Training.gd). 그 칸에서 할 일을 마치면 열린다.
# 막이 마지막에 하나뿐일 때는, 할 일을 지나친 사람이 빈 방을 1500px 넘게 걸어가 까닭 모르게 막혔다.
const GATES: Dictionary = {
	Step.JUMP: 1650.0, Step.ATTACK: 2168.0, Step.LEVELUP: 2690.0, Step.SKILL: 3080.0, Step.DASH: 3420.0,
}
# 막이 꺼지는 소리가 끝날 때까지 VEIL 이 기다리는 틱 수. 함께 나면 그 소리가 막에서 난 것인지 VEIL 의 말에서 난 것인지 알 수 없다.
const GATE_RING: int = 32

var step: int = Step.MOVE
var player: CharacterBody2D
var camera: Camera2D
var hud: CanvasLayer
var hud_label: Label          # 지금 익히는 동작
var hud_count: Label          # 여섯 단계 가운데 몇 번째인지
var hud_steps: UiMark         # 같은 것을 눈금으로
var hud_strip: VBoxContainer  # 위 가운데의 알림
var hint: UiHint              # 아래의 조작 안내. 터치 기기에는 없다

var sign_move: KeySign
var sign_jump: KeySign
var sign_double: KeySign   # 첫 발판에 올라서면 둘째 발판 밑에 걸린다
var sign_drop: KeySign     # 맨 위까지 오른 다음 내려가는 안내
var sign_attack: KeySign
var sign_levelup: KeySign  # 레벨업에서 받은 스킬의 이름을 적는다
var sign_skill: KeySign
var sign_dash: KeySign

# 점프 칸은 둘로 나눠 가르친다(_watch_climb). 앞쪽 절반은 한 번 뛰기, 뒤쪽 절반은 더블 점프다.
enum Climb { FIRST, DOUBLE, OVER }   # 첫 발판에 오르기 전, 둘째 발판을 앞에 두고, 둘째 발판에 오른 뒤
var climb: int = Climb.FIRST
var leapt: bool = false      # 첫 발판에서 뛰어올라 아직 내려서지 않았다
var stood_up: bool = false   # 마지막으로 디딘 곳이 발판 위다
var misses: int = 0          # 뛰었으나 둘째 발판에 오르지 못한 횟수
var press_cue: KeySign       # 그런 사람에게만, 누를 때가 되면 머리 위에 뜨는 글쇠
var jump_cap: String = "@jump"
var wall_told: bool = false

var jump_pickup: Area2D
var attack_dummy: TutorialDummy
var levelup_dummies: Array = []
var levelup_kills: int = 0
var levelup_triggered: bool = false
var levelup_overlay: CanvasLayer
var skill_dummies: Array = []
var skill_kills: int = 0
var skill_picked_id: String = ""

var spike_zone: Area2D
var gate: StaticBody2D     # 지금 칸을 막고 있는 차단막
var gate_light: Node2D     # 그 막의 빛
var _gate_frame: int = -10000      # 막이 마지막으로 꺼진 틱
var goal: Area2D
var goal_reached: bool = false

var pause_overlay: CanvasLayer
var settings_overlay: Control

# VEIL 존재감 · 조작만 가르치던 튜토리얼에 게임의 분위기·인물(VEIL)·배경(SILO-7)을 도입.
# 우상단에 VEIL 의 얼굴(VeilFace) + 단계마다 VEIL이 직접 말로 안내(TalkBox).
var talk_layer: CanvasLayer
var talk: TalkBox = null

# 요원과 표적과 장치는 훈련장에서 잰 빛을 받는다(RoomLight.gd).
func _enter_tree() -> void:
	RoomLight.guest = LIGHT

func _exit_tree() -> void:
	RoomLight.guest = ""

func _ready() -> void:
	add_to_group("stage")
	# 안전망: 이전 scene에서 paused가 carry되어 Tutorial이 freeze되는 패턴 차단.
	get_tree().paused = false
	# dash, double_jump는 GameState.STARTING_SKILLS로 이미 보유 (Title.reset에서 부여됨)
	GameState.player_hp = GameState.player_max_hp
	# 표적 둘이 남기는 구슬 두 개로 레벨이 꼭 오르게 채워 둔다. 문턱은 숫자로 적지 않고 물어본다.
	# 성장 곡선만 고쳤다가 레벨이 오르지 않아 여기서 아무도 나아가지 못한 적이 있다.
	GameState.player_xp = GameState.xp_to_next() - 2
	# 튜토리얼은 메인 테마 그대로. (타이틀에서 이미 main_theme이면 같은 트랙이라 끊기지 않음)
	BgmPlayer.play("main_theme")

	_build_background()
	_build_ground()
	_build_jump_section()
	_build_walls()
	_build_player()
	_build_camera()
	_build_signs()
	_build_jump_pickup()
	# attack_dummy는 ATTACK 단계 진입 시점에 spawn · 점프 단계 미리 죽이는 사고 방지.
	_build_spike_zone()
	_build_gate_emitters()
	_build_goal()
	_build_hud()
	_refresh_hud()
	_build_veil_presence()
	# 모바일 가상 패드 · 터치 기기에서만(player가 Player.gd라 이동/점프/사격/대시/스킬 그대로 동작).
	if OrientationGuard.is_touch_device():
		var pad := TouchControls.new()
		pad.hide_unowned = true   # 쓸 수 없는 버튼이 둘째 발판 밑의 표지를 가린다
		add_child(pad)
	# 어투 아크의 출발점 · 튜토리얼은 첫 접촉이라 가장 차갑고 격식 있는 격식체(~습니다).
	# 후반으로 갈수록 ~해요체로 풀린다(친근함). 동시에 SILO-7/요원/작전이라는 세계를 도입.
	_veil_say("통신 연결됐습니다, 요원. 여기는 훈련 구역입니다. 작전에 들어가기 전에 조작을 익혀 두십시오.", 5.0)

# ─── 배경 / 지면 ───────────────────────────────────────────────

# 배경, 바닥, 발판, 끝벽을 한 번에 그린다(Training.gd). 판정은 아래 함수들이 따로 만든다.
func _build_background() -> void:
	Training.build(self, Vector2(STAGE_LENGTH, 720.0), GROUND_Y, [
		{"pos": JUMP_PLATFORM_1, "w": 180.0},
		{"pos": JUMP_PLATFORM_2, "w": 180.0},
		{"pos": JUMP_PLATFORM_3, "w": 160.0},
	])

func _build_ground() -> void:
	var ground := StaticBody2D.new()
	ground.collision_layer = 1
	add_child(ground)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(STAGE_LENGTH + 400.0, 200.0)
	col.shape = shape
	col.position = Vector2(STAGE_LENGTH * 0.5, GROUND_Y + 100.0)
	ground.add_child(col)

func _build_walls() -> void:
	_make_wall(-50.0)
	_make_wall(STAGE_LENGTH + 50.0)

func _make_wall(x: float) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	add_child(body)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(60.0, 1400.0)
	col.shape = shape
	col.position = Vector2(x, GROUND_Y - 400.0)
	body.add_child(col)

# ─── 구간별 플랫폼 ─────────────────────────────────────────────

func _build_jump_section() -> void:
	_make_platform(JUMP_PLATFORM_1.x, JUMP_PLATFORM_1.y, 180.0)
	_make_platform(JUMP_PLATFORM_2.x, JUMP_PLATFORM_2.y, 180.0)
	_make_platform(JUMP_PLATFORM_3.x, JUMP_PLATFORM_3.y, 160.0)

func _make_platform(x: float, y: float, w: float) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.add_to_group("platform")
	add_child(body)
	var col := CollisionShape2D.new()
	col.one_way_collision = true
	var shape := RectangleShape2D.new()
	shape.size = Vector2(w, 24.0)
	col.shape = shape
	col.position = Vector2(x, y)
	body.add_child(col)

# ─── 표지판 / HUD ──────────────────────────────────────────────

func _build_signs() -> void:
	# show-don't-tell · 글쇠 그림 + 한 단어. 부연 설명은 환경/연출에 맡김.
	# 더블 점프의 표지는 그것이 필요한 자리에 섰을 때 건다(_teach_double).
	sign_move = _sign(["@move_left", "@move_right"], ["←", "→"], ["move_left", "move_right"], "이동", Vector2(280.0, GROUND_Y - 200.0))
	# 점프는 SPACE 하나로 가르친다. 화살표를 쓰는 사람에게는 Z 를 함께 적는다 (패드는 A 한 버튼).
	sign_jump = _sign(_jump_keys(), ["A"], ["jump"], "점프", Vector2(950.0, GROUND_Y - 280.0))
	# 발판 아래쪽에 표시한다. JUMP_PICKUP(초록 보석, y=270)이 위에 있어 위쪽에 두면 겹친다. 맨 위까지 오른 다음에 보인다.
	sign_drop = _sign(["@move_down"], ["↓"], ["move_down"], "내려가기", Vector2(JUMP_PLATFORM_3.x, JUMP_PLATFORM_3.y + 90.0))
	# 사격은 마우스 왼쪽 단추와 글쇠가 같은 일을 한다.
	sign_attack = _sign(["LMB", "/", "@attack"], ["X", "RT"], ["attack"], "사격", Vector2(1750.0, GROUND_Y - 200.0))
	sign_dash = _sign(["@dash"], ["B"], ["dash"], "대시", Vector2(SPIKE_X_START + 100.0, GROUND_Y - 200.0))
	# sign_levelup과 sign_skill은 LEVELUP 종료 후 받은 스킬에 따라 만든다.
	sign_jump.visible = false
	sign_drop.visible = false
	sign_attack.visible = false
	sign_dash.visible = false

# 훈련장의 조작 표지. 벽의 관에 매달고, 발판 아래에 있는 것은 그 발판에 매단다.
func _sign(kb: Array, pad: Array, acts: Array, word: String, at: Vector2) -> KeySign:
	return _hang(KeySign.of(kb, pad, acts, word, at), at)

func _hang(s: KeySign, at: Vector2) -> KeySign:
	add_child(s)
	var from_y: float = Training.PIPE_Y
	for e in [JUMP_PLATFORM_2, JUMP_PLATFORM_3]:
		var deck: Vector2 = e
		if absf(at.x - deck.x) < 60.0 and at.y > deck.y:
			from_y = deck.y + 12.0
	s.hang(from_y)
	return s

func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 19
	add_child(hud)
	# 왼쪽 위 · 지금 익히는 동작을 크게, 그 밑에 몇 번째인지.
	var p: PanelContainer = _corner(Control.PRESET_TOP_LEFT, Vector2(16.0, 10.0))
	p.position = Vector2(16.0, 16.0)
	var v: VBoxContainer = UiKit.column(4)
	p.add_child(v)
	hud_label = UiKit.label("", UiKit.HEAD, UiKit.TEXT, 1)
	v.add_child(hud_label)
	var r: HBoxContainer = UiKit.row(10)
	v.add_child(r)
	hud_count = UiKit.label("", UiKit.NOTE, UiKit.SOFT)
	r.add_child(hud_count)
	hud_steps = UiMark.gauge("seg", 0, STEPS, 9.0, UiKit.VEIL)
	hud_steps.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(hud_steps)
	# 오른쪽 위 · 요원을 지켜보는 VEIL 의 눈. 본편의 HUD 와 같은 자리다.
	var e: PanelContainer = _corner(Control.PRESET_TOP_RIGHT, Vector2(8.0, 8.0))
	e.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	e.offset_right = -16.0
	e.offset_left = -16.0
	e.offset_top = 16.0
	e.add_child(VeilFace.small(StageHud.FACE))
	hud_strip = UiKit.column(10)
	hud_strip.set_anchors_preset(Control.PRESET_CENTER_TOP)
	hud_strip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hud_strip.offset_top = 16.0
	hud_strip.offset_bottom = 16.0
	hud.add_child(hud_strip)
	if not OrientationGuard.is_touch_device():
		var b: PanelContainer = _corner(Control.PRESET_CENTER_BOTTOM, Vector2(12.0, 6.0))
		b.grow_horizontal = Control.GROW_DIRECTION_BOTH
		b.grow_vertical = Control.GROW_DIRECTION_BEGIN
		b.offset_bottom = -10.0
		b.offset_top = -10.0
		hint = UiHint.of(GameState.controls_hint_line(), 0.5, UiKit.NOTE)
		hint.say_col = UiKit.TEXT
		hint.custom_minimum_size.x = hint.natural_width()
		b.add_child(hint)
	GameState.input_kind_changed.connect(_on_input_kind_changed)

func _corner(preset: int, pad: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.shade(pad.x, pad.y))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_anchors_preset(preset)
	hud.add_child(p)
	return p

func _on_input_kind_changed(_kind: String) -> void:
	if hint != null and is_instance_valid(hint):
		hint.text = GameState.controls_hint_line()
		hint.custom_minimum_size.x = hint.natural_width()
	for s in [sign_move, sign_jump, sign_double, press_cue, sign_drop, sign_dash, sign_attack, sign_skill]:
		if s != null and is_instance_valid(s):
			(s as KeySign).refresh()

const STEPS: int = 6

func _refresh_hud() -> void:
	var step_name := ""
	match step:
		Step.MOVE:    step_name = "이동"
		Step.JUMP:    step_name = "점프" if climb == Climb.FIRST else "더블 점프"
		Step.ATTACK:  step_name = "사격"
		Step.LEVELUP: step_name = "레벨 업"
		Step.SKILL:   step_name = "스킬 사용"
		Step.DASH:    step_name = "대시"
		Step.DONE:    step_name = "튜토리얼 완료"
	hud_label.text = step_name
	hud_count.text = "출구로 나가세요" if step == Step.DONE else Loc.t("튜토리얼 %d/%d") % [step + 1, STEPS]
	hud_steps.visible = step != Step.DONE
	hud_steps.fill_to(step + 1)

# ─── VEIL 존재감 (음성 자막) ──────────────────────────────
# 조작만 가르치던 튜토리얼에 인물(VEIL)·분위기·배경을 도입. 우상단의 살아있는 감시 눈 +
# 단계별 VEIL 음성. 어투는 게임 어투 아크의 시작점이라 가장 격식 있는 ~습니다체.
func _build_veil_presence() -> void:
	talk_layer = CanvasLayer.new()
	talk_layer.layer = 20
	add_child(talk_layer)
	talk = TalkBox.bottom()
	if hint != null:
		talk.lift = 14.0   # 조작 안내 줄 위
	talk_layer.add_child(talk)

func _veil_say(line: String, dur: float) -> void:
	if talk == null:
		return
	var left: int = _gate_frame + GATE_RING - Engine.get_physics_frames()
	if left > 0:
		_veil_after(float(left) / Engine.physics_ticks_per_second, line, dur)
		return
	SfxPlayer.play("veil_subtitle_in")
	talk.say("VEIL", line, dur)

# 한 자막 뒤에 다음 자막을 이어 보여준다(한 번에 몰지 않고 나눠서). delay 초 뒤 _veil_say 호출.
# 그사이에 다음 단계로 넘어갔으면 말하지 않는다. 대시를 할 자리에서 던지는 법을 말하게 된다.
func _veil_after(delay: float, line: String, dur: float) -> void:
	var was: int = step
	var tm := get_tree().create_timer(delay, false)
	tm.timeout.connect(func() -> void:
		if is_instance_valid(self) and is_inside_tree() and step == was:
			_veil_say(line, dur))

# ─── 인터랙션 노드 ─────────────────────────────────────────────

func _build_player() -> void:
	player = CharacterBody2D.new()
	player.set_script(load("res://scripts/Player.gd"))
	player.collision_layer = 2
	player.collision_mask = 1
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

func _build_camera() -> void:
	camera = Camera2D.new()
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.zoom = Vector2(1.0, 1.0)
	camera.limit_left = 0
	camera.limit_right = int(STAGE_LENGTH)
	camera.limit_top = -200
	camera.limit_bottom = int(GROUND_Y + 200.0)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	player.add_child(camera)
	camera.make_current()

func _build_jump_pickup() -> void:
	jump_pickup = Area2D.new()
	jump_pickup.collision_layer = 0
	jump_pickup.collision_mask = 2
	jump_pickup.position = JUMP_PICKUP
	add_child(jump_pickup)
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 22.0
	col.shape = shape
	jump_pickup.add_child(col)
	DeviceArt.token(jump_pickup)
	jump_pickup.body_entered.connect(_on_pickup_taken)

func _on_pickup_taken(body: Node) -> void:
	if step != Step.JUMP:
		return
	if not (body is CharacterBody2D and body == player):
		return
	_advance_to.call_deferred(Step.ATTACK)   # 부딪힘을 셈하는 도중이다. 다음 표적은 셈이 끝난 뒤에 세운다

func _build_attack_dummy() -> void:
	# ATTACK 단계 진입 직전 lazy spawn · 점프 단계에 미리 등장하면 사용자가 도달해서
	# 사격 트리거가 무력화되는 버그(사용자 보고) 차단.
	attack_dummy = TutorialDummy.new()
	add_child(attack_dummy)
	attack_dummy.global_position = ATTACK_DUMMY
	attack_dummy.reset_physics_interpolation()
	attack_dummy.killed.connect(_on_attack_dummy_killed)

func _on_attack_dummy_killed(_pos: Vector2) -> void:
	if step != Step.ATTACK:
		return
	_advance_to.call_deferred(Step.LEVELUP)

func _spawn_levelup_dummies() -> void:
	# LEVELUP 단계 진입 시점에서야 생성 → 이전 단계에서 사격으로 미리 죽이는 사고 방지
	for pos in [LEVELUP_DUMMY_A, LEVELUP_DUMMY_B]:
		var d := TutorialDummy.new()
		add_child(d)
		d.global_position = pos
		d.reset_physics_interpolation()
		d.killed.connect(_on_levelup_dummy_killed)
		levelup_dummies.append(d)

func _on_levelup_dummy_killed(pos: Vector2) -> void:
	levelup_kills += 1
	_spawn_orb(pos + Vector2(0, -20.0))

func _spawn_orb(pos: Vector2) -> void:
	var orb := Node2D.new()
	orb.set_script(load("res://scripts/ExpOrb.gd"))
	add_child(orb)
	orb.global_position = pos
	orb.reset_physics_interpolation()

func _build_spike_zone() -> void:
	DeviceArt.spikes(self, Vector2((SPIKE_X_START + SPIKE_X_END) * 0.5, GROUND_Y - 9.0), SPIKE_X_END - SPIKE_X_START, false)

	# 닿는 자리는 본편의 가시와 같다(StageTerrain._build_spike).
	spike_zone = Area2D.new()
	spike_zone.collision_layer = 0
	spike_zone.collision_mask = 2
	spike_zone.position = Vector2((SPIKE_X_START + SPIKE_X_END) * 0.5, GROUND_Y - 16.0)
	add_child(spike_zone)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(SPIKE_X_END - SPIKE_X_START - 14.0, 24.0)
	col.shape = shape
	spike_zone.add_child(col)
	spike_zone.body_entered.connect(_on_spike_touched)

# 연습이라 체력은 깎지 않고 튕겨 내기만 한다. 밟아도 아무 일이 없으면 가시는 지나가도 되는 것으로 배운다.
func _on_spike_touched(body: Node) -> void:
	if body != player or float(player.get("dash_timer")) > 0.0 or float(player.get("invuln")) > 0.0:
		return
	SfxPlayer.play("spike_hit")
	SfxPlayer.play("player_hurt")
	Fx.hit_sparks(self, player.global_position + Vector2(0.0, -24.0), 0, Fx.PLAYER_HURT)
	var side: float = -1.0 if player.global_position.x < spike_zone.global_position.x else 1.0
	player.call("apply_knockback", Vector2(340.0 * side, -240.0), 0.28)
	player.set("invuln", 0.4)

# 발광기는 다섯 자리에 늘 있고, 빛은 지금 칸의 끝에만 켜진다. 본편의 관문과 같은 그림이라 붉은 막은 막힌 길임을 여기서 배운다.
func _build_gate_emitters() -> void:
	for x in GATES.values():
		DeviceArt.gate_emitters(self, Vector2(float(x), Training.PIPE_Y), GROUND_Y - Training.PIPE_Y, 2)

func _shut_gate(x: float) -> void:
	var h: float = GROUND_Y - Training.PIPE_Y
	gate = StaticBody2D.new()
	gate.collision_layer = 1
	gate.position = Vector2(x, Training.PIPE_Y)
	add_child(gate)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(20.0, h)
	col.shape = shape
	col.position = Vector2(0.0, h * 0.5)
	gate.add_child(col)
	gate_light = DeviceArt.gate_field(gate, h)
	gate_light.modulate = DeviceArt.DANGER
	gate.modulate = DeviceArt.fade(0.0)
	gate.create_tween().tween_property(gate, "modulate", DeviceArt.fade(1.0), 0.3)

# 막이 초록으로 바뀌었다가 사라진다.
func _open_gate() -> void:
	if gate == null:
		return
	SfxPlayer.play("ui_confirm", 4.0, 1.0, "field_off")
	_gate_frame = Engine.get_physics_frames()
	gate.collision_layer = 0
	gate_light.modulate = DeviceArt.GO
	var tw := gate.create_tween()
	tw.tween_property(gate, "modulate", DeviceArt.fade(0.0), 0.6)
	tw.tween_callback(gate.queue_free)
	gate = null

func _build_goal() -> void:
	goal = Area2D.new()
	goal.collision_layer = 0
	goal.collision_mask = 2
	goal.position = Vector2(GOAL_X, GROUND_Y - 60.0)
	add_child(goal)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(60.0, 200.0)
	col.shape = shape
	goal.add_child(col)
	StageProps.exit_door(goal, 60.0)
	goal.body_entered.connect(_on_goal_reached)

# ─── 단계 전이 ────────────────────────────────────────────────

func _advance_to(next: int) -> void:
	step = next
	_open_gate()
	if GATES.has(step):
		_shut_gate(float(GATES[step]))
	match step:
		Step.JUMP:
			sign_jump.visible = true
			_veil_say("앞에 발판이 있습니다. 점프로 올라가십시오.", 3.0)
		Step.ATTACK:
			if jump_pickup != null:
				jump_pickup.queue_free()
				jump_pickup = null
			if press_cue != null:
				press_cue.queue_free()
				press_cue = null
			sign_drop.visible = true
			sign_attack.visible = true
			_build_attack_dummy()
			_veil_say("앞에 표적이 하나 있습니다. 쏘십시오.", 3.0)
		Step.LEVELUP:
			_spawn_levelup_dummies()
			_veil_say("적을 잡으면 경험치를 얻습니다. 레벨이 오르면 스킬을 고를 수 있습니다. 저 둘을 잡으십시오.", 4.0)
		Step.SKILL:
			_build_skill_sign()
			_spawn_skill_dummies()
			_veil_say("폭발물입니다. 꾹 눌렀다 놓으면 던집니다.", 3.5)
			_veil_after(4.3, "오래 누를수록 멀리 갑니다. 아래 방향을 누르면 취소됩니다.", 3.5)
		Step.DASH:
			sign_dash.visible = true
			_veil_say("앞에 가시가 있습니다. 대시로 지나가십시오.", 3.5)
		Step.DONE:
			_veil_say("점검 완료입니다. 요원이 저를 믿을수록 더 많이 도와드릴 수 있습니다.\n출구로 나가면 SILO-7입니다. 행운을 빕니다, 요원.", 5.5)
			# 골 빛이 충분한 시각 유도 · 별도 안내문 없음.
	_refresh_hud()

# ─── 더블 점프 ─────────────────────────────────────────────────

# 높은 발판만 세워 두면 두 번 뛸 수 있다는 것을 모르고 지나치는 사람이 있고, 칸에 들어설 때 말하면 쓸 자리에 가기 전에 잊는다.
# 그래서 첫 발판에 올라 둘째 발판을 마주했을 때 표지를 걸고 말한다. 둘째 발판은 더블 점프로만 닿으므로 해 보지 않고는 지나갈 수 없다.
# 두 번 못 오른 사람에게는 언제 누르는지 말하고, 다시 뛸 때 그 순간에 글쇠를 머리 위에 띄운다.
const MISSES: int = 2
const PRESS_FROM: float = -300.0   # 오르내리는 빠르기가 이 사이일 때 누르면 둘째 발판까지 오른다. 알아보고 누를 틈도 있다
const PRESS_TO: float = 380.0

func _watch_climb() -> void:
	if player.is_on_floor():
		var y: float = player.global_position.y
		if y < JUMP_PLATFORM_2.y:
			climb = Climb.OVER
		elif leapt and climb == Climb.DOUBLE:
			_miss()
		leapt = false
		stood_up = y < JUMP_PLATFORM_1.y
		if stood_up and climb == Climb.FIRST:
			_teach_double()
	elif stood_up and int(player.get("jumps_used")) > 0 and player.velocity.y < 0.0:
		leapt = true
	if press_cue != null:
		press_cue.visible = climb == Climb.DOUBLE and leapt and int(player.get("jumps_used")) == 1 \
				and player.velocity.y > PRESS_FROM and player.velocity.y < PRESS_TO

func _teach_double() -> void:
	climb = Climb.DOUBLE
	var at := Vector2(JUMP_PLATFORM_2.x, JUMP_PLATFORM_2.y + 96.0)
	sign_double = _hang(KeySign.twice(jump_cap, "A", "jump", "더블 점프", at), at)
	_refresh_hud()
	_veil_say("다음 발판은 높아서 더블 점프가 필요합니다. 공중에서 점프를 한 번 더 누르십시오.", 5.0)

func _miss() -> void:
	misses += 1
	if misses < MISSES or (misses - MISSES) % 3 != 0:
		return
	if press_cue == null:
		press_cue = KeySign.press(jump_cap, "A", "jump", Vector2(0.0, -100.0))
		press_cue.visible = false
		player.add_child(press_cue)
	_veil_say("뛰어올라 가장 높이 떴을 때 점프를 한 번 더 누르십시오.", 3.5)

# 점프 표지에 적을 글쇠. 키 설정에서 Space 를 다른 것으로 바꾼 사람에게는 Space 를 적지 않는다.
func _jump_keys() -> Array:
	var space := InputEventKey.new()
	space.physical_keycode = KEY_SPACE
	if not InputMap.event_is_action(space, "jump"):
		return ["@jump"]
	return ["@jump"] if GameState.action_label("jump") == KeyNames.of(KEY_SPACE) else ["@jump", "/", KeyNames.of(KEY_SPACE)]

# 점프에는 글쇠가 여럿 묶여 있다. 두 번 누르라는 표지에는 이 사람이 조금 전에 쓴 것을 적는다.
func _note_jump_key(ev: InputEventKey) -> void:
	var spot: int = ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode
	jump_cap = str({KEY_UP: "↑"}.get(spot, KeyNames.of(spot)))
	for s in [sign_double, press_cue]:
		if s != null and is_instance_valid(s) and str((s as KeySign).kb[0]) != jump_cap:
			(s as KeySign).kb.fill(jump_cap)
			(s as KeySign).refresh()

func _physics_process(_delta: float) -> void:
	if player == null:
		return
	var x: float = player.global_position.x
	if step == Step.MOVE and x >= MOVE_TRIGGER_X:
		_advance_to(Step.JUMP)
	elif step == Step.JUMP and x > float(GATES[Step.JUMP]):
		_advance_to(Step.ATTACK)   # 맨 위 발판에서 막을 뛰어넘었다. 더블 점프는 이미 해 본 사람이다
	elif step == Step.JUMP:
		_watch_climb()
		if not wall_told and x > float(GATES[Step.JUMP]) - 60.0 and player.is_on_floor():
			wall_told = true       # 발판에 오르지 않고 그 밑으로 걸어온 사람이다
			_veil_say("문이 잠겨 있습니다. 발판을 타고 맨 위까지 올라가 초록색 보석을 집으면 열립니다.", 4.0)
	if step == Step.LEVELUP:
		if not levelup_triggered and levelup_kills >= 2:
			levelup_triggered = true
	# 가시를 뛰어넘은 사람은 막 앞에서 대시해도 된다.
	if step == Step.DASH and x >= SPIKE_X_START and float(player.get("dash_timer")) > 0.0:
		_advance_to(Step.DONE)

# ExpOrb가 호출하는 콜백 (Stage와 동일한 시그니처)
func _on_xp_collected(leveled_up: bool) -> void:
	if step != Step.LEVELUP:
		return
	if leveled_up and levelup_overlay == null:
		_show_levelup()

func _show_levelup() -> void:
	get_tree().paused = true
	# 튜토리얼은 폭발물 스킬 단일 강제 · 액티브 스킬 사용법 학습 목적.
	# VEIL 멘트로 "튜토리얼이라 잠깐 빌려준다 · 본편엔 안 들어가요" 명시.
	# 본편 진입 시 GameState.start_main_game()이 skills를 STARTING_SKILLS로 초기화함.
	var explosive_card: Dictionary = SkillTreeData.make_card("explosive", 1)
	var advice: Dictionary = {
		"line": "이 스킬은 훈련용입니다. 작전에는 가져갈 수 없습니다.",
		"family": "",  # 단일 카드라 추천 표시 불필요
	}
	levelup_overlay = LevelUpOverlay.show(self, advice, _on_levelup_picked, [explosive_card])

func _on_levelup_picked(picked_id: String) -> void:
	levelup_overlay = null
	get_tree().paused = false
	skill_picked_id = picked_id
	_update_levelup_sign(picked_id)
	_advance_to(Step.SKILL)

# 스킬 표지판 · 레벨업에서 고른 스킬에 따라 키캡(액티브) / 안내문(패시브)을 동적으로 만든다.
# Active: 키캡(스킬 키 또는 마우스 우클릭) + "스킬"
# Passive: 텍스트 라벨. "자동 적용"과 할 일을 두 줄로 적는다.
func _build_skill_sign() -> void:
	if sign_skill != null:
		return  # 이미 만들었음
	var pos: Vector2 = Vector2(2880.0, GROUND_Y - 220.0)
	if skill_picked_id == "":
		# 안전망 · 스킬 미선택 시 그냥 사격으로 진행
		sign_skill = KeySign.words("표적 둘 더 쏘기", pos)
		add_child(sign_skill)
		return
	var skill: Dictionary = SkillSystem.find_by_id(skill_picked_id)
	if bool(skill.get("active", false)):
		var key_action: String = str(skill.get("key", ""))
		# kb 슬롯은 키보드/마우스 표시, pad 슬롯은 패드 버튼 표시.
		var kb_keys: Array
		var pad_keys: Array
		if key_action == "skill":
			kb_keys = ["RMB", "/", "@skill"]
			pad_keys = ["Y"]
		elif key_action == "dash":
			kb_keys = ["@dash"]
			pad_keys = ["B"]
		elif key_action != "":
			kb_keys = [_label_for_action(key_action)]
			pad_keys = [_label_for_action(key_action)]
		else:
			kb_keys = ["@skill"]
			pad_keys = ["Y"]
		# 폭발물(key=="skill")은 꾹 눌러 던지는 투척이라 라벨로 홀드를 명시. 그 외 액티브는 "스킬 사용".
		var skill_label: String = "꾹 눌러 던지기" if key_action == "skill" else "스킬 사용"
		sign_skill = _sign(kb_keys, pad_keys, [key_action if TouchControls.LOOK.has(key_action) else "skill"], skill_label, pos)
	else:
		var sname: String = str(skill.get("name", "패시브"))
		sign_skill = _hang(KeySign.words(Loc.t("%s 자동 적용\n표적 둘 쏘기") % Loc.t(sname), pos), pos)

func _spawn_skill_dummies() -> void:
	for pos in [SKILL_DUMMY_A, SKILL_DUMMY_B]:
		var d := TutorialDummy.new()
		# 총으로는 안 죽고 스킬(폭발물)로만 처치되도록 · 스킬 사용법 학습 강제.
		d.skill_only = true
		add_child(d)
		d.global_position = pos
		d.reset_physics_interpolation()
		d.killed.connect(_on_skill_dummy_killed)
		d.bullet_deflected.connect(_on_skill_dummy_bullet_deflected)
		skill_dummies.append(d)

var skill_deflect_hint_shown: bool = false

func _on_skill_dummy_bullet_deflected() -> void:
	# 첫 튕김에만 안내. 이후엔 시각만으로 (주황 + 외곽 광택).
	if skill_deflect_hint_shown:
		return
	skill_deflect_hint_shown = true
	_show_skill_hint_toast()

func _show_skill_hint_toast() -> void:
	# 예전에는 이 줄을 방 안의 좌표에 붙여 화면 밖에 떠 있었다. 화면에 고정된 띠에 붙인다.
	# 무엇을 누르는지는 표적 위 안내판이 기기에 맞는 그림으로 보여 준다. 폰에는 키가 없으므로 여기에 키 이름을 적지 않는다.
	var note: AlertPlate = AlertPlate.of("이 표적에는 총알이 통하지 않습니다. 폭발물을 던지세요.", Color(1.0, 0.78, 0.40))
	hud_strip.add_child(note)
	note.run(3.0)

func _on_skill_dummy_killed(_pos: Vector2) -> void:
	if step != Step.SKILL:
		return
	skill_kills += 1
	if skill_kills >= 2:
		_advance_to.call_deferred(Step.DASH)

func _update_levelup_sign(picked_id: String) -> void:
	if picked_id == "":
		return
	var skill: Dictionary = SkillSystem.find_by_id(picked_id)
	var sname: String = str(skill.get("name", picked_id))
	var how: String = ""
	if bool(skill.get("active", false)):
		how = "스킬 버튼으로 사용"
	else:
		how = "누르지 않아도 적용됨"
	if sign_levelup != null and is_instance_valid(sign_levelup):
		sign_levelup.queue_free()
	var at := Vector2(2420.0, GROUND_Y - 280.0)
	sign_levelup = _hang(KeySign.words(Loc.t("%s 획득\n%s") % [Loc.t(sname), Loc.t(how)], at), at)

func _label_for_action(action: String) -> String:
	return GameState.action_label(action)

func _on_goal_reached(body: Node) -> void:
	if goal_reached:
		return
	if step != Step.DONE:
		return
	if not (body is CharacterBody2D and body == player):
		return
	goal_reached = true
	VeilFace.feel("glad", 2.4)
	var walk: ExitWalk = ExitWalk.lead(player as Player, goal.global_position + Vector2(0.0, 60.0))
	if not await walk.until_inside(self):
		return
	await get_tree().create_timer(0.35, false).timeout
	if is_inside_tree():
		_finish_tutorial()

func _finish_tutorial() -> void:
	GameState.tutorial_done = true
	GameState.explained = []        # 훈련을 다시 마친 사람은 처음부터 배우려는 사람이다. 전에 들은 설명도 다시 해 준다
	GameState.save_settings()
	# reset()이 아니라 start_main_game() · 튜토리얼에서 고른 스킬 보존
	GameState.start_main_game()
	SceneRouter.go(get_tree(), SceneRouter.BRIEFING)

# ─── 일시정지 / 설정 ──────────────────────────────────────────

func _unhandled_input(event: InputEvent) -> void:
	if levelup_overlay != null:
		return
	if event is InputEventKey and event.is_action_pressed("jump"):
		_note_jump_key(event as InputEventKey)
	if event.is_action_pressed("pause"):
		if pause_overlay == null:
			_show_pause()
		else:
			_hide_pause()

func _show_pause() -> void:
	get_tree().paused = true
	pause_overlay = PauseHelper.build(self, _on_pause_resume, _on_pause_settings, _on_pause_to_title)
	add_child(pause_overlay)
	hud.visible = false
	talk_layer.visible = false

func _hide_pause() -> void:
	if pause_overlay != null:
		pause_overlay.queue_free()
		pause_overlay = null
		hud.visible = true
		talk_layer.visible = true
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
	get_tree().paused = false
	GameState.reset()
	SceneRouter.go(get_tree(), SceneRouter.TITLE)
