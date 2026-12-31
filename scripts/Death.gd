extends Control

# 사망 화면. 플레이 중에는 멈춘 화면 위에 얹히고(overlay_mode), 그 밖에는 그 막의 빈 장소가 뒤에 깔린다.
# 어둠이 쓰러진 요원 둘레로 좁혀 들고, 글은 요원이 없는 쪽 기둥에 앉는다.

const TYPE_INTERVAL: float = 0.05
const COLUMN: float = 486.0              # 글 기둥의 폭. 더 넓히면 화면 가운데에서 쓰러진 요원을 어느 쪽으로도 비켜 가지 못한다

var full_text: String = ""               # VEIL 이 하는 말. 한 글자씩 드러난다
var resume_text: String = ""             # 어디서 다시 시작하는지. 말이 끝나면 판으로 뜬다
var revealed: int = 0
var t: float = 0.0
var done: bool = false
# 진입 직후 1초 입력 lockout, 사망 직전 점프 연타가 다음 화면을 자동 advance하는 사고 방지.
var input_lockout_t: float = GameState.INPUT_LOCKOUT_DURATION
# 오버레이 모드(2026-09-03, 사망 한 박자 확장). Stage가 pause로 얼린 죽은 플레이 화면 위에
# 이 씬을 얹는다(StageDeath._open_death_overlay가 add_child 전에 켠다). 뒤가 비쳐 보이고,
# pause는 유지하다가 씬을 떠나는 순간 해제한다.
var overlay_mode: bool = false

var _page: Control = null
var _text: Label = null
var _tail: Control = null                # 말이 끝난 뒤에 드러나는 줄들
var _wide: float = 0.0                   # 글 기둥의 폭. 이보다 넓은 줄이 있으면 글이 오른쪽에 붙는 배치에서 화면 밖으로 나간다
var _hint: UiHint = null
var _title_btn: Control = null           # 폰에서만 있다
var _level_btn: Control = null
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
	full_text = VeilDialogue.death_tip("코어" if GameState.core_lost else GameState.hurt_by)
	if full_text == "":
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
	GameState.input_kind_changed.connect(_on_input_kind_changed)

func _layout() -> void:
	if not is_inside_tree():
		return
	var view: Vector2 = get_viewport().get_visible_rect().size
	if view.x < 8.0:
		return
	if _page != null:
		remove_child(_page)
		_page.queue_free()
	_page = Control.new()
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	var tight: bool = view.y < 600.0
	var m: float = 64.0 if not tight else 30.0
	# VEIL 의 말은 쓰러진 요원의 바이저에 뜬 창이라 양옆에 창의 여백이 더 든다
	var pad: Vector2 = Vector2.ZERO
	if UiKit.steel():
		pad = Vector2(22.0, 20.0) if not tight else Vector2(16.0, 15.0)
	var wide: float = (COLUMN if not tight else 400.0) + pad.x * 2.0

	_wide = wide
	var body: Vector2 = _fallen_at(view)
	var right: bool = overlay_mode and body.x < m + wide + 90.0
	var x: float = view.x - m - wide if right else m
	_draw_shade(view, body, right, m + wide)

	var v: VBoxContainer = UiKit.column(UiKit.S5 if not tight else 14)
	v.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	v.offset_left = x
	v.offset_top = -(56.0 if not tight else 22.0)
	v.offset_bottom = v.offset_top
	_page.add_child(v)
	var top: VBoxContainer = UiKit.column(UiKit.S2 if not tight else 0)
	v.add_child(top)
	var fs0: int = UiKit.SAID if not tight else UiKit.BODY
	top.add_child(UiKit.label("MISSION FAILED", UiKit.LOUD if not tight else UiKit.SIGN, UiKit.DANGER, UiKit.SAY))
	# 무엇에 쓰러졌는지. 다음에 무엇을 다르게 할지는 여기에서 시작된다. 까닭을 모르면 적지 않는다.
	if GameState.core_lost:
		top.add_child(UiKit.label("지키던 코어가 부서짐", fs0, UiKit.TEXT, UiKit.SAY))
	elif GameState.hurt_by != "":
		var why: HBoxContainer = UiKit.row(UiKit.S3)
		why.add_child(UiKit.label("사망 원인", fs0, UiKit.SOFT, UiKit.SAY))
		why.add_child(UiKit.label(GameState.hurt_by, fs0, UiKit.TEXT, UiKit.SAY))
		top.add_child(why)
	var say: HBoxContainer = UiKit.row(UiKit.S4)
	var pane: VisorPane = null      # 이름은 창의 윗선에 걸친다
	if UiKit.steel():
		pane = VisorPane.of(UiKit.VEIL, pad.x, pad.y, "VEIL", false, UiKit.SAID if not tight else UiKit.BODY)
		pane.fill = 0.70
		pane.over = 6.0
		pane.body.add_child(say)
		pane.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		v.add_child(UiKit.gap(2.0))
		v.add_child(pane)
	else:
		v.add_child(say)
	var face: Control = UiKit.face("veil", 76.0 if not tight else 60.0, "worry")
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	say.add_child(face)
	var talk: VBoxContainer = UiKit.column(UiKit.S1)
	say.add_child(talk)
	if pane == null:
		talk.add_child(UiKit.label("VEIL", UiKit.read_size(tight), UiKit.VEIL, 1))
	else:
		talk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fs: int = UiKit.HEAD if not tight else UiKit.BODY
	# 다 드러났을 때의 높이를 먼저 잡아 두어 글자가 늘어도 위의 줄이 밀리지 않는다.
	var room: float = wide - pad.x * 2.0 - face.custom_minimum_size.x - UiKit.S4
	_text = UiKit.para(UiKit.by_sentence(full_text, fs, room, UiKit.SAY), fs, UiKit.TEXT, room, UiKit.SAY)
	_text.add_theme_constant_override("line_spacing", 6)
	talk.add_child(_text)
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING

	# 말이 끝나면 드러나는 줄. 자리는 처음부터 잡아 둔다.
	var tail: VBoxContainer = UiKit.column(UiKit.S4 if not tight else UiKit.S3)
	v.add_child(tail)
	_tail = tail
	if resume_text != "" and UiKit.steel():
		# 판에 얹으면 누르는 것처럼 보인다. 글만 굵게 적고, 누를 것은 아래의 글쇠와 단추뿐이다.
		tail.add_theme_constant_override("separation", UiKit.S2)
		tail.add_child(UiKit.label(resume_text, fs0, UiKit.TEXT, UiKit.SAY))
	elif resume_text != "":
		var box: PanelContainer = UiKit.panel(16.0, 7.0, 1.0)
		box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		box.add_child(UiKit.label(resume_text, UiKit.BODY, UiKit.TEXT, 1))
		tail.add_child(box)
	# 스테이지 번호는 적지 않는다. current_stage 는 이미 되감긴 값이고, 다시 서는 곳은 바로 위 칸이 말한다.
	if _may_change():
		tail.add_child(UiKit.label("%s  %s" % [Loc.t("난이도"), Loc.t(Difficulty.NAMES[GameState.level])], fs0, UiKit.SOFT, UiKit.SAY))
	if GameState.run_over:
		# 판이 끝났으므로 쓰러진 횟수는 늘 1이다. 어디까지 왔는지를 적고, 버리지 않고 잇는 길이 있다고 알려 준다.
		tail.add_child(UiKit.label(Loc.t("깬 스테이지  %d") % GameState.current_stage, fs0, UiKit.SOFT, UiKit.SAY))
		tail.add_child(UiKit.para(UiKit.by_sentence(Loc.t("난이도를 낮추면 하던 게임을 이어서 할 수 있습니다."), fs0, wide, UiKit.SAY), fs0, UiKit.TEXT, wide, UiKit.SAY))
	else:
		tail.add_child(UiKit.label(Loc.t("사망 횟수  %d") % GameState.death_count, fs0, UiKit.SOFT, UiKit.SAY))
	if UiKit.steel():
		tail.add_child(UiKit.gap(2.0 if not tight else 0.0))
	_title_btn = null
	_level_btn = null
	_hint = null
	if OrientationGuard.is_touch_device():
		# 폰에는 키가 없다. 어디를 눌러도 다시 시도하고, 난이도를 바꾸거나 타이틀로 가는 단추만 따로 둔다.
		var two: HBoxContainer = UiKit.row(UiKit.S3)
		var again: Button = UiKit.button("처음부터" if GameState.run_over else "다시 시도", UiKit.STRONG, UiKit.BODY, 150.0)
		var home: Button = UiKit.button("메인 메뉴", UiKit.NORMAL, UiKit.BODY, 120.0)
		var level: Button = UiKit.button("난이도 낮추기" if GameState.run_over else "난이도", UiKit.NORMAL, UiKit.BODY, 100.0)
		for b in [again, level, home] if _may_change() else [again, home]:
			(b as Button).focus_mode = Control.FOCUS_NONE
			two.add_child(b)
		tail.add_child(two)
		_title_btn = home
		if _may_change():
			_level_btn = level
		else:
			level.free()
	else:
		_hint = UiHint.of(_done_hint(), 0.0, UiKit.BODY)
		_hint.custom_minimum_size.x = wide
		tail.add_child(_hint)
	if right:
		# 말이 긴 언어에서는 폰의 단추 셋이 글 기둥보다 길다. 왼쪽에 남는 만큼 옮겨 화면 밖으로 나가지 않게 한다.
		v.offset_left = x - maxf(0.0, tail.get_combined_minimum_size().x - wide)
	_show_text()
	_tail.modulate.a = 1.0 if done else 0.0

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
	var tw := _tail.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_tail, "modulate:a", 1.0, 0.2)

func _on_input_kind_changed(_kind: String) -> void:
	if _hint != null:
		_hint.text = _done_hint()

func _done_hint() -> String:
	if GameState.run_over:
		return GameState.hint("SPACE : 처음부터   TAB : 난이도 낮추기   ESC : 메인 메뉴", "A : 처음부터   Y : 난이도 낮추기   B : 메인 메뉴")
	if _may_change():
		return GameState.hint("SPACE : 다시 시도   TAB : 난이도 바꾸기   ESC : 메인 메뉴", "A : 다시 시도   Y : 난이도 바꾸기   B : 메인 메뉴")
	return GameState.hint("SPACE : 다시 시도   ESC : 메인 메뉴", "A : 다시 시도   B : 메인 메뉴")

# 연습장과 시험판에는 난이도가 없다.
func _may_change() -> bool:
	return not GameState.is_side_trip() and Trial.live == null

func _change_level() -> void:
	if not done:
		_finish_text()
	_levels = LevelList.open(self, "이미 얻은 점수는 그대로입니다.", func(fresh: bool) -> void:
		_levels = null
		input_lockout_t = LevelList.HOLD        # 고른 손이 곧바로 다시 시도까지 누르지 않게 한다
		if fresh:
			GameState.settle_fall()             # 어디부터 다시 할지는 난이도를 따른다
			resume_text = _resume_line()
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

# 모바일: 화면 탭이 UI Control에 먹히기 전에 받으려 _unhandled_input 대신 _input을 쓴다.
# 소비한 입력은 반드시 set_input_as_handled(2026-09-11, "사망 화면에서 ESC로 나가면 타이틀 메뉴가 안 눌린다").
# 오버레이 모드에선 밑에 Stage가 살아 있다. ESC = ui_cancel이면서 pause 액션이기도 해서, 여기서 pause를 풀자마자
# 같은 이벤트가 Stage._unhandled_input(can_process가 방금 true가 됨)에 닿아 일시정지 메뉴를 열었다 = 트리가 다시
# pause된 채 타이틀이 로드 → 포커스만 움직이고 아무것도 안 눌리는 메뉴(known_issues 2026-09-11).
func _input(event: InputEvent) -> void:
	if input_lockout_t > 0.0 or _levels != null:
		return
	var tap: bool = OrientationGuard.is_tap(event)
	# 폰의 단추도 여기서 가려낸다. 탭은 버튼까지 내려가지 않는다.
	if _may_change() and (_level_key(event) or (tap and done and _level_btn != null and _level_btn.get_global_rect().has_point((event as InputEventScreenTouch).position))):
		get_viewport().set_input_as_handled()
		_change_level()
		return
	var home: bool = tap and done and _title_btn != null and _title_btn.get_global_rect().has_point((event as InputEventScreenTouch).position)
	if home or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if Trial.live != null:      # 시험 주소로 들어온 판이다. 시험판이 제 카드와 저장 막기를 걷고 타이틀로 보낸다
			Trial.live.leave()
			return
		GameState.reset()
		get_tree().paused = false   # 오버레이 모드의 pause 해제(비오버레이에선 이미 false, 무해)
		SceneRouter.go(get_tree(), SceneRouter.TITLE)
		return
	if event.is_action_pressed("ui_skip") or event.is_action_pressed("jump") or tap:
		get_viewport().set_input_as_handled()
		if not done:
			_finish_text()
			return
		_restart_stage()

static func _level_key(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.is_pressed() and not event.is_echo() and (event as InputEventKey).keycode == KEY_TAB
	return event is InputEventJoypadButton and event.is_pressed() and (event as InputEventJoypadButton).button_index == JOY_BUTTON_Y

func _restart_stage() -> void:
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
