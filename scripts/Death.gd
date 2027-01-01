extends Control

# 쓰러진 화면. 플레이 중에는 멈춘 화면 위에 얹히고(overlay_mode), 그 밖에는 그 막의 빈 장소가 뒤에 깔린다.
# 어둠이 쓰러진 요원 둘레로 좁혀 들고, 글은 요원이 없는 쪽 기둥에 앉는다.
# 읽을 것은 VEIL 의 말 하나이고, 고를 것은 셋까지다(2027-01-01, "너무 글이 많고 너저분해 보여"). 전에는 사망 원인, 다시 시작하는 자리, 난이도,
# 사망 횟수, 키 안내가 한꺼번에 떠서 글씨가 두 가지, 색이 다섯 가지였고, 정작 누를 것은 맨 아래의 작은 안내문이었다.
# 무엇에 쓰러졌는지는 VEIL 이 말하고, 어디부터 다시 하는지는 첫 줄의 이름이 말한다.

const TYPE_INTERVAL: float = 0.05
const COLUMN: float = 530.0              # 글 기둥의 폭. 더 넓히면 화면 가운데에서 쓰러진 요원을 어느 쪽으로도 비켜 가지 못한다
const COLUMN_TIGHT: float = 432.0

var full_text: String = ""               # VEIL 이 하는 말. 한 글자씩 드러난다
var resume_text: String = ""             # 어디서 다시 시작하는지. 첫 줄의 이름이 된다
var revealed: int = 0
var t: float = 0.0
var done: bool = false
# 진입 직후 1초 입력 lockout, 쓰러지기 직전에 두드리던 키가 첫 줄을 골라 버리는 사고 방지.
var input_lockout_t: float = GameState.INPUT_LOCKOUT_DURATION
# 오버레이 모드(2026-09-03, 사망 한 박자 확장). Stage가 pause로 얼린 죽은 플레이 화면 위에
# 이 씬을 얹는다(StageDeath._open_death_overlay가 add_child 전에 켠다). 뒤가 비쳐 보이고,
# pause는 유지하다가 씬을 떠나는 순간 해제한다.
var overlay_mode: bool = false

var _page: Control = null
var _text: Label = null
var _rows: Array = []                    # 고를 것들. 첫째가 다시 시작하는 줄이다
var _wide: float = 0.0                   # 글 기둥의 폭. 이보다 넓은 줄이 있으면 글이 오른쪽에 붙는 배치에서 화면 밖으로 나간다
var _tip: String = ""                    # 지금 하는 말이 어느 것을 피하는 법인지. 다 듣지 않고 넘기면 다음에 다시 말한다
var _levels: LevelList = null            # 떠 있는 난이도 창

func _ready() -> void:
	if not overlay_mode:
		# 안전망: 이전 scene에서 paused가 carry되어 Death가 freeze되는 패턴 차단.
		get_tree().paused = false
		var scene := ActScene.new(GameState.act_for_stage(GameState.current_stage), false)
		add_child(scene)
		var veil := ColorRect.new()
		veil.color = Color(UiKit.INK.r, UiKit.INK.g, UiKit.INK.b, 0.38)
		veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(veil)
	if GameState.core_lost:              # 요원은 쓰러지지 않았으므로 왜 끝났는지 늘 말해 준다
		full_text = str(VeilDialogue.DEATH_TIP["코어"])
	else:
		full_text = VeilDialogue.death_tip(GameState.hurt_by)
		if full_text != "":
			_tip = GameState.hurt_by
		else:
			full_text = VeilDialogue.get_death_briefing(GameState.death_count, GameState.followed_veil_last_choice)
	full_text = Loc.t(full_text)
	resume_text = _resume_line()
	# BGM 그대로 두되 살짝 먹먹하게, 트랙 전환 없이 -12dB ducking.
	# 재시도 시 stage._ready에서 set_ducked(false)로 복원.
	BgmPlayer.set_ducked(true)
	_layout()
	get_viewport().size_changed.connect(_layout)
	_page.modulate.a = 0.0
	var tw := _page.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_page, "modulate:a", 1.0, 0.3)

func _layout() -> void:
	if not is_inside_tree():
		return
	var view: Vector2 = get_viewport().get_visible_rect().size
	if view.x < 8.0:
		return
	# 창 크기가 바뀌어 다시 그릴 때는 고르던 줄을 잇는다.
	var at: int = 0
	for k in _rows.size():
		if is_instance_valid(_rows[k]) and (_rows[k] as Button).has_focus():
			at = k
	if _page != null:
		remove_child(_page)
		_page.queue_free()
	_page = Control.new()
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	var tight: bool = view.y < 600.0
	var m: float = 64.0 if not tight else 30.0
	_wide = COLUMN if not tight else COLUMN_TIGHT
	var body: Vector2 = _fallen_at(view)
	var right: bool = overlay_mode and body.x < m + _wide + 90.0
	_draw_shade(view, body, right, m + _wide)

	var v: VBoxContainer = UiKit.column(0)
	v.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	v.offset_left = view.x - m - _wide if right else m
	v.offset_bottom = -(64.0 if not tight else 22.0)
	v.offset_top = v.offset_bottom
	_page.add_child(v)
	v.add_child(UiKit.label("MISSION FAILED", UiKit.LOUD if not tight else UiKit.SIGN, UiKit.DANGER, UiKit.SAY))
	v.add_child(UiKit.gap(UiKit.S5 if not tight else UiKit.S2))
	v.add_child(_says(tight))
	v.add_child(UiKit.gap(UiKit.S6 if not tight else UiKit.S3))
	_rows.clear()
	_add_row(v, resume_text if resume_text != "" else "다시 시도", _restart_stage, tight)
	# 연습장과 시험판에는 난이도가 없고, 전설 요원으로 하는 판은 난이도를 바꿀 수 없다.
	if not GameState.is_side_trip() and Trial.live == null and not GameState.run_over:
		_add_row(v, "%s: %s" % [Loc.t("난이도"), Loc.t(Difficulty.NAMES[GameState.level])], _change_level, tight)
	_add_row(v, "메인 메뉴로", _leave, tight)
	UiKit.ring_focus(_rows)
	(_rows[mini(at, _rows.size() - 1)] as Button).grab_focus()
	SfxPlayer.wire_ui_buttons(v)         # 화면이 뜰 때는 고르는 소리를 내지 않는다
	_show_text()

# VEIL 의 말. 얼굴이 곁에 있으므로 이름은 적지 않는다.
# 다 드러났을 때의 높이를 먼저 잡아 두어 글자가 늘어도 위의 줄이 밀리지 않는다.
func _says(tight: bool) -> Control:
	var say: HBoxContainer = UiKit.row(UiKit.S4)
	var face: Control = UiKit.face("veil", 76.0 if not tight else 60.0, "worry")
	say.add_child(face)
	var px: int = UiKit.HEAD if not tight else UiKit.BODY
	var room: float = _wide - face.custom_minimum_size.x - UiKit.S4
	_text = UiKit.para(UiKit.by_sentence(full_text, px, room, UiKit.SAY), px, UiKit.TEXT, room, UiKit.SAY)
	_text.add_theme_constant_override("line_spacing", 6)
	_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	say.add_child(_text)
	return say

func _add_row(to: Control, says: String, act: Callable, tight: bool) -> void:
	var b: Button = UiKit.line_button(says, UiKit.HEAD if not tight else UiKit.BODY, UiKit.SAY)
	b.pressed.connect(act)
	UiKit.hover_focus(b, GameState.INPUT_LOCKOUT_DURATION)
	to.add_child(b)
	_rows.append(b)
	if OrientationGuard.is_touch_device():      # 폰에서는 줄마다 바탕이 보인다. 폭이 서로 다르면 너저분하다
		for r: Button in _rows:
			r.custom_minimum_size.x = maxf(r.custom_minimum_size.x, b.get_combined_minimum_size().x)
			b.custom_minimum_size.x = maxf(b.custom_minimum_size.x, r.get_combined_minimum_size().x)

# 쓰러진 요원이 화면 어디에 있는지. 오버레이가 아니면 그림의 볼거리가 있는 오른쪽을 돌려준다.
func _fallen_at(view: Vector2) -> Vector2:
	if overlay_mode:
		var pl: Node2D = get_tree().get_first_node_in_group("player") as Node2D
		if pl != null:
			var at: Vector2 = pl.get_global_transform_with_canvas().origin
			return Vector2(clampf(at.x, 0.0, view.x), clampf(at.y, 0.0, view.y))
	return Vector2(view.x * 0.76, view.y * 0.5)

# 요원 둘레만 남기고 어두워진다. 글 기둥 쪽은 한 번 더 누른다.
func _draw_shade(view: Vector2, at: Vector2, right: bool, reach: float) -> void:
	var p := MeshPainter.new()
	var k: Color = UiKit.INK
	if overlay_mode:
		var s: float = view.y / 720.0
		UiInk.iris(p, at, [[120.0 * s, 0.0], [210.0 * s, 0.34], [330.0 * s, 0.74], [560.0 * s, 0.90], [1700.0 * s, 0.93]], k)
		# 발밑의 땅과 그 아래 조작 안내는 덮는다.
		var under: Color = Color(k.r, k.g, k.b, 0.94)
		p.rect_v(0.0, at.y + 40.0 * s, view.x, 56.0 * s, Color(k.r, k.g, k.b, 0.0), under)
		p.rect(0.0, at.y + 96.0 * s, view.x, view.y, under)
	var full: Color = Color(k.r, k.g, k.b, 0.88)
	var none: Color = Color(k.r, k.g, k.b, 0.0)
	if right:
		p.rect(view.x - reach, 0.0, reach, view.y, full)
		p.rect_h(view.x - reach - 240.0, 0.0, 240.0, view.y, none, full)
	else:
		p.rect(0.0, 0.0, reach, view.y, full)
		p.rect_h(reach, 0.0, 240.0, view.y, full, none)
	p.commit(_page, 0, "Shade")

func _show_text() -> void:
	if _text != null:
		# 낱말이 쪼개지지 않게 끼워 넣은 이음 글자까지 함께 센다.
		_text.visible_characters = -1 if done else TextUtil.keep_all(full_text.substr(0, revealed)).length()

func _finish_text() -> void:
	revealed = full_text.length()
	done = true
	_show_text()

func _change_level() -> void:
	_finish_text()
	_levels = LevelList.open(self, "이미 얻은 점수는 그대로입니다.", func(fresh: bool) -> void:
		_levels = null
		input_lockout_t = LevelList.HOLD        # 고른 손이 곧바로 첫 줄까지 누르지 않게 한다
		if fresh:
			GameState.settle_fall()             # 어디부터 다시 할지는 난이도를 따른다
			resume_text = _resume_line()
			(_rows[0] as Button).grab_focus()
			_layout())

func _process(delta: float) -> void:
	if input_lockout_t > 0.0:
		input_lockout_t -= delta
	if done:
		return
	t += delta
	if t >= TYPE_INTERVAL:
		t = 0.0
		revealed += Loc.pace()
		if revealed >= full_text.length():
			_finish_text()
		else:
			_show_text()

# 화면이 막 떴을 때의 입력은 단추까지 내려가지 않게 여기서 삼킨다.
# 뒤로 가기(ESC)는 반드시 set_input_as_handled 로 소비한다(2026-09-11, "사망 화면에서 ESC로 나가면 타이틀 메뉴가 안 눌린다").
# 오버레이 모드에선 밑에 Stage가 살아 있다. ESC = ui_cancel이면서 pause 액션이기도 해서, 여기서 pause를 풀자마자
# 같은 이벤트가 Stage._unhandled_input(can_process가 방금 true가 됨)에 닿아 일시정지 메뉴를 열었다 = 트리가 다시
# pause된 채 타이틀이 로드 → 포커스만 움직이고 아무것도 안 눌리는 메뉴(known_issues 2026-09-11).
func _input(event: InputEvent) -> void:
	if _levels != null:
		return
	if input_lockout_t > 0.0:
		if event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton or event is InputEventScreenTouch:
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave()

# 피하는 법을 다 듣기 전에 넘겼으면 다음에 다시 말한다.
func _heard() -> void:
	if not done and _tip != "":
		GameState.unlearn("fell:" + _tip)

func _leave() -> void:
	_heard()
	if Trial.live != null:      # 시험 주소로 들어온 판이다. 시험판이 제 카드와 저장 막기를 걷고 타이틀로 보낸다
		Trial.live.leave()
		return
	GameState.reset()
	get_tree().paused = false   # 오버레이 모드의 pause 해제(비오버레이에선 이미 false, 무해)
	SceneRouter.go(get_tree(), SceneRouter.TITLE)

func _restart_stage() -> void:
	_heard()
	get_tree().paused = false   # 오버레이 모드의 pause 해제, 전환될 새 씬이 얼어 있으면 안 된다
	if GameState.run_over:      # 전설 요원. 하던 것을 모두 버리고 같은 난이도로 새 판을 시작한다
		GameState.start_main_game()
		SceneRouter.go(get_tree(), SceneRouter.BRIEFING)
		return
	GameState.player_hp = GameState.effective_max_hp()
	# 보스전 사망 = 같은 자리, 도달한 단계부터(14-1 은 rival_phase_reached, SENTINEL 은 boss_phase_reached 를 그대로 둔다).
	# 판정은 settle_fall이 "죽은 맵" 기준으로 세운 플래그만 본다. current_route_id로 보면 막
	# 되감기 뒤 직전 맵이 lab인 막4 사망이 보스전으로 오인된다(2026-08-29 실사고). 연습장은 늘 그 방을 다시 연다.
	if GameState.death_restart_in_place or GameState.playground_active:
		SceneRouter.go(get_tree(), SceneRouter.STAGE)
		return
	# 본편 사망 = 막 첫 스테이지(2026-08-23 통일). current_stage 후퇴, 저장은 settle_fall이
	# 이미 마쳤고, 여기선 브리핑으로 보낸다(막 첫 구역의 루트 재선택부터).
	SceneRouter.go(get_tree(), SceneRouter.BRIEFING)

# 어디부터 다시 시작하는지는 반드시 화면에 적는다. settle_fall 이 이미 되돌린 뒤라 current_stage 가 곧 다시 시작할 자리다.
# 보스전은 닿은 단계의 번호를 그대로 적는다(14-1 = 두 팔/두 눈/어둠/마지막 케이블, SENTINEL = 1/2/3페이즈).
func _resume_line() -> String:
	if GameState.playground_active:
		return ""
	if GameState.run_over:
		return "게임 처음부터 다시 시작"
	if not GameState.death_restart_in_place:
		return Loc.t("%d막 첫 스테이지부터 다시 시작") % (GameState.act_for_stage(GameState.current_stage) + 1)
	if GameState.leaving():
		return "이 방부터 다시 시작"
	if GameState.hall_place > 0:
		if GameState.hall_place == 1 and GameState.current_route_id == "route_collapse":
			return "터널 입구부터 다시 시작"
		return ["터널 입구부터 다시 시작", "열차에 올라탄 자리부터 다시 시작", "하역장부터 다시 시작"][clampi(GameState.hall_place, 1, 3) - 1]
	var ph: int = 1
	if GameState.current_route_id == "route_core_recovery":
		ph = GameState.rival_phase_reached + 1
	elif GameState.current_route_id == "route_lab":
		ph = maxi(1, GameState.boss_phase_reached)
	else:
		return "이 스테이지부터 다시 시작"
	if ph <= 1:
		return "보스전 처음부터 다시 시작"
	return Loc.t("보스전 %d단계부터 다시 시작") % ph
