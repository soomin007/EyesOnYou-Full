extends Control

# 크레딧 화면. 두 가지 모드 지원:
#   - standalone scene (game ending → credits → title)
#       set_meta("mode", "scene") 또는 기본값. 끝나면 Title로 이동.
#   - overlay (Settings에서 "크레딧 보기" → 그 자리에서 닫기)
#       open_as_overlay()로 진입. closed signal로 닫힘 알림.
#
# 본 화면은 단순 자동 스크롤 + ESC/뒤로 / SPACE / 클릭으로 종료.
# 방금 본 결말의 그림이 뒤에 그대로 남고, 이름은 왼쪽 기둥을 타고 올라간다. 설정에서 열면 첫 막의 골목이 깔린다.

signal closed

# 크레딧 본문. ANNOTATIONS:
#  [HEADER]   맡은 일. 맨 처음 것은 게임 이름이라 가장 크게 적는다
#  [SUB]      한 톤 낮은 보조 글
#  빈 줄      간격
#  그 외      이름과 곡명
# 마무리에 "감사합니다" 큰 글자 + 페이드.
const CREDITS_LINES: Array[String] = [
	"[HEADER]EYES ON YOU",
	"[SUB]VEIL과 함께하는 침투 작전",
	"",
	"",
	"[HEADER]Direction",
	"Soomin Kim",
	"[SUB]기획, 총괄, 디렉팅, 검수",
	"",
	"",
	"[HEADER]Development & Design",
	"Claude (Anthropic)",
	"[SUB]게임 디자인, 레벨 디자인, 시스템 디자인, GDScript 프로그래밍",
	"[SUB]VEIL의 대사, 엔딩, ARCTURUS 문서",
	"[SUB]코드로 만든 3D 그림과 효과음, UI, 디버깅",
	"[SUB]Soomin Kim의 디렉팅을 받아 작업",
	"",
	"",
	"[HEADER]Music",
	"Glass Protocol: 메인 테마",
	"Cold Gear: 외곽, 외벽",
	"Cold Wire: 시설 내부",
	"Broken Wire: 추적",
	"Violet Signal: SENTINEL, 대면",
	"Chrome Grit: 마지막 싸움",
	"Gravity Static: ???",
	"Ending A, B, C, D: 엔딩 장면",
	"[SUB]모든 곡은 Suno로 만들었습니다.",
	"",
	"",
	"[HEADER]Sound Effects",
	"Player, Enemy, Boss, Environment, UI, Story",
	"USC Optical Sound Effects Library: 실제로 녹음한 소리",
	"[SUB]효과음은 대부분 코드로 합성했고, 일부는 ElevenLabs로 만들었습니다.",
	"",
	"",
	"[HEADER]Engine",
	"Godot 4.8",
	"[SUB]GL Compatibility, Web Export",
	"",
	"",
	"[HEADER]Font",
	"Pretendard, Mona12, NeoDunggeunmo, D2Coding",
	"Droid Sans Japanese, Droid Sans Fallback",
	"",
	"",
	"",
	"[BIG]감사합니다",
	"",
	"",
	"[SUB]END",
]

const SCROLL_SPEED: float = 36.0   # px / sec
const SCROLL_FAST_MULT: float = 4.0  # SPACE 누르고 있으면 빨리 감기
const BOTTOM_GAP: float = 240.0
const COLUMN: float = 560.0        # 이름이 올라가는 기둥의 폭

var _is_overlay: bool = false
var _page: Control = null
var _scroll: VBoxContainer = null
var _view: Vector2 = Vector2(1280.0, 720.0)
var _margin: float = 88.0
var _tight: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _scroll_y: float = 0.0
var _content_height: float = 0.0
var _finished: bool = false
var _hint_label: UiHint = null
var _close_btn: Button = null       # 폰에서만 있다
# 진입 직후 입력 lockout, 게임 종료 후 점프 연타가 즉시 크레딧을 닫는 사고 방지.
var _input_lockout_t: float = GameState.INPUT_LOCKOUT_DURATION
# 화면을 누르고 있는 손가락(index), 폰에서 화면 홀드 = SPACE 홀드(빨리 감기)로 매핑.
var _touch_fingers: Dictionary = {}

# 크레딧 끝 메뉴 (scene 모드). "다시 플레이하기"는 포커스 시 글리치로 글자가 바뀐다.
var _menu_shown: bool = false
# 첫 완주 스팅어(관측 로그) 상태, 표시 중 재진입 방지 + ESC 조기 종료 시 정리용 참조.
var _stinger_active: bool = false
var _stinger_label: Label = null
var _replay_btn: Button = null
var _morph_tween: Tween = null
# 블록 셰이드(U+2591~2593, 2588)는 Pretendard 미커버 = 두부 위험. 커버 확인된 문자로 대체(2026-08-18).
const GLITCH_CHARS: String = "■□▪◇◆#@%&/\\?ㅁㅇㄹㅂㅈ"
const REPLAY_LABEL: String = "다시 플레이하기"
const REPLAY_LABEL_GLITCH: String = "남은 기록 찾으러 가기"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rng.seed = 20
	if _is_overlay:
		var alley := ActScene.new(0, true)
		add_child(alley)
	else:
		var art := EndingArt.new(EndingResolver.resolve(GameState.disposal_choice, GameState.truth_seen, GameState.facility_kept()))
		add_child(art)
		art.go(1.0, 0.0)          # 엔딩이 끝난 모습에서 이어진다
	_layout()
	get_viewport().size_changed.connect(_layout)
	GameState.input_kind_changed.connect(_on_input_kind_changed)
	# scene 모드 진입에서도 main_theme이 부드럽게 이어지도록 (이미 같은 트랙이면 무시됨).
	BgmPlayer.play("main_theme")

# 폰은 씬이 바뀐 뒤 한두 프레임 지나 배율이 정해진다. 크기가 바뀔 때마다 그림만 두고 다시 짠다.
func _layout() -> void:
	if not is_inside_tree():
		return
	_view = get_viewport().get_visible_rect().size
	if _view.x < 8.0:
		return
	_tight = _view.y < 600.0
	_margin = 88.0 if not _tight else 40.0
	if _page != null:
		remove_child(_page)
		_page.queue_free()
	_page = Control.new()
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	move_child(_page, 1)                     # 그림 바로 위, 메뉴 아래
	_content_height = 0.0
	_hint_label = null
	_close_btn = null
	_draw_shade()
	# 스크롤 컨테이너, 자식들을 위에서 아래로 쌓고 _scroll_y 만큼 위로 밀어 올림.
	# anchor_preset 없이 절대 좌표만, VBox는 자식이 추가되며 자동으로 세로로 자란다.
	_scroll = VBoxContainer.new()
	_scroll.add_theme_constant_override("separation", 6)
	_scroll.position = Vector2(_margin, _view.y - _scroll_y)
	_scroll.size = Vector2(COLUMN, 0)
	_scroll.alignment = BoxContainer.ALIGNMENT_BEGIN
	_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(_scroll)
	_build_lines()
	_draw_edges()
	# 안내, 우하단. ESC/뒤로 = 즉시 종료, SPACE 길게 = 빨리 감기 (overlay/scene 동일).
	if OrientationGuard.is_touch_device():
		# 폰은 화면을 누르고 있으면 빨리 감긴다. Esc 가 없으니 닫는 단추를 둔다.
		_close_btn = UiKit.button("닫기", UiKit.NORMAL, UiKit.BODY, 120.0)
		_close_btn.focus_mode = Control.FOCUS_NONE
		_close_btn.position = Vector2(_view.x - 120.0 - 24.0, _view.y - UiKit.touch() - 20.0)
		_close_btn.pressed.connect(_leave)
		_page.add_child(_close_btn)
	else:
		_hint_label = UiHint.of(_hint_text(), 1.0, UiKit.NOTE if _tight else UiKit.BODY)
		_hint_label.size = Vector2(420.0, 30.0)
		_hint_label.position = Vector2(_view.x - 420.0 - 32.0, _view.y - 30.0 - 24.0)
		_page.add_child(_hint_label)
	if _menu_shown or _stinger_active:
		_scroll.visible = false
		_hide_hints()

# 글 기둥 쪽만 어둡게 누른다. 오른쪽의 그림은 그대로 보인다.
func _draw_shade() -> void:
	var p := MeshPainter.new()
	var k: Color = UiKit.INK
	var full: Color = Color(k.r, k.g, k.b, 0.95)
	var reach: float = _margin + (330.0 if not _tight else 300.0)
	p.rect(0.0, 0.0, reach, _view.y, full)
	p.rect_h(reach, 0.0, 380.0, _view.y, full, Color(k.r, k.g, k.b, 0.0))
	p.commit(_page, 0, "Shade")

# 글이 화면 끝에서 뚝 잘리지 않게 위아래로 스며들게 한다.
func _draw_edges() -> void:
	var p := MeshPainter.new()
	var k: Color = UiKit.INK
	var on: Color = Color(k.r, k.g, k.b, 1.0)
	var off: Color = Color(k.r, k.g, k.b, 0.0)
	var h: float = _view.y * 0.13
	p.rect_v(0.0, 0.0, _margin + 330.0, h, on, off)
	p.rect_v(0.0, _view.y - h, _margin + 330.0, h, off, on)
	p.commit(_page, 0, "Edges")

func _on_input_kind_changed(_kind: String) -> void:
	if _hint_label != null and is_instance_valid(_hint_label):
		_hint_label.text = _hint_text()

func _hint_text() -> String:
	return GameState.hint(
		"SPACE : 빨리 감기   ESC : 닫기",
		"A : 빨리 감기   B : 닫기")

func _build_lines() -> void:
	var first: bool = true
	for raw in CREDITS_LINES:
		var line: String = UiKit.plain(raw)
		var l: Label = null
		if line.begins_with("[HEADER]"):
			l = UiKit.label(line.substr("[HEADER]".length()), UiKit.DISPLAY if first else UiKit.HEAD, UiKit.TEXT, 1)
			first = false
		elif line.begins_with("[SUB]"):
			l = UiKit.para(line.substr("[SUB]".length()), UiKit.BODY if not _tight else UiKit.NOTE, UiKit.SOFT, COLUMN)
		elif line.begins_with("[BIG]"):
			l = UiKit.label(line.substr("[BIG]".length()), UiKit.DISPLAY, UiKit.TEXT, 1)
		elif line.is_empty():
			_scroll.add_child(UiKit.gap(18.0))
			continue
		else:
			l = UiKit.label(line, UiKit.BODY, UiKit.TEXT)
		_scroll.add_child(l)
	# 컨테이너의 정확한 높이는 layout 후에야 계산됨. 다음 프레임에 측정.
	call_deferred("_measure_content")

func _measure_content() -> void:
	_content_height = _scroll.size.y

func _process(delta: float) -> void:
	if _input_lockout_t > 0.0:
		_input_lockout_t -= delta
	# 첫 완주의 기록 화면이 떠 있는 동안에도 멈춘다. 계속 밀어 올리면 다음 프레임에 메뉴가 떠서 그 화면이 보이지도 않고 지나간다.
	if _finished or _menu_shown or _stinger_active:
		return
	var speed: float = SCROLL_SPEED
	if Input.is_action_pressed("ui_skip") or Input.is_action_pressed("jump") or Input.is_action_pressed("ui_accept") or not _touch_fingers.is_empty():
		speed *= SCROLL_FAST_MULT
	_scroll_y += speed * delta
	_scroll.position.y = _view.y - _scroll_y
	# 끝까지 올라가면, scene 모드: 다시 플레이/나가기 메뉴. overlay 모드: 그냥 닫기.
	if _content_height > 0.0 and _scroll_y >= _content_height + BOTTOM_GAP:
		if _is_overlay:
			_finish(true)
		else:
			_show_end_menu()

# 화면 홀드를 빨리 감기로, 루트가 full-rect Control이라 탭이 gui_input에서 소비돼
# _unhandled_input엔 안 오므로 _input에서 직접 손가락을 추적한다(소비하지 않음: 끝 메뉴 버튼 탭 보존).
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touch_fingers[st.index] = true
		else:
			_touch_fingers.erase(st.index)

func _unhandled_input(event: InputEvent) -> void:
	# ESC는 최우선, 입력 락아웃과 무관하게 즉시 반응(락아웃은 점프 연타 차단용이라 ESC엔 불필요).
	if event.is_action_pressed("ui_cancel"):
		# 소비 표시를 분기 *전에*, 분기가 씬 전환을 일으키면 이 노드가 트리를 떠나
		# get_viewport()가 null이 된다(2026-08-20 ESC 연타 크래시의 직접 원인).
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()
		_leave()
		return
	if _input_lockout_t > 0.0:
		return

# ESC 와 폰의 닫기 단추가 함께 쓰는 나가는 길.
func _leave() -> void:
	if _is_overlay:
		# 오버레이, 짧게 페이드 후 닫기.
		_finish(false)
	elif not _menu_shown:
		# scene 모드 스크롤 중 ESC, 끝까지 기다리지 않고 바로 메뉴로.
		_show_end_menu()
	else:
		# 메뉴에서 ESC, 메인으로.
		_on_exit_pressed()

# fade_long=true, 자동 종료(긴 1.5s 페이드, 여운). false, 수동 ESC(짧은 0.3s).
func _finish(fade_long: bool) -> void:
	if _finished:
		return
	_finished = true
	var fade_dur: float = 1.5 if fade_long else 0.3
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, fade_dur)
	tw.tween_callback(_actually_finish)

func _actually_finish() -> void:
	if _is_overlay:
		emit_signal("closed")
		return
	# scene 모드  타이틀로.
	GameState.reset()
	_goto_scene(SceneRouter.TITLE)

# 씬 전환 단일 출구, deferred(입력 전파 중 동기 전환 = 크래시, 2026-08-20) + ESC/버튼
# 연타 이중 발화 가드.
var _leaving: bool = false

func _goto_scene(path: String) -> void:
	if _leaving:
		return
	_leaving = true
	SceneRouter.go(get_tree(), path)

# Settings에서 호출. closed 시그널을 듣고 부모가 free하면 됨.
func open_as_overlay() -> void:
	_is_overlay = true

# ─── 크레딧 끝 메뉴 (scene 모드) ──────────────────────────────────
# "다시 플레이하기" = 명시적 다회차 신호(GameState.replaying). 물음표 방 첫 단말기가
# VEIL-1 대신 추가 풀로 변형된다(부스 기기≠사람 문제 회피). 포커스 시 글자가 글리치로
# "베일의 진실에 더 다가가기"로 치직거리며 바뀐다.
func _show_end_menu() -> void:
	if _menu_shown:
		return
	# 첫 완주 스팅어(관측 로그, lore_expansion §3-4), 메뉴보다 먼저 1화면. 타이틀의
	# "막 선택" 버튼이 처음 나타나는 순간과 서사적 짝(해금 = 폭로). 1회만(영속).
	# 결말 미리보기에서는 틀지 않는다. 여기서 본 것으로 적히면 진짜로 끝까지 간 날에 나오지 않는다.
	if not _is_overlay and not _stinger_active and GameState.playthrough_count >= 1 \
			and not GameState.observer_stinger_seen and not GameState.is_side_trip():
		_show_observer_stinger()
		return
	# 스팅어 도중 ESC 등으로 메뉴가 먼저 오면 스팅어를 정리하고 본 것으로 기록.
	if _stinger_label != null and is_instance_valid(_stinger_label):
		_stinger_label.queue_free()
		_stinger_label = null
		GameState.observer_stinger_seen = true
		GameState.save_settings()
	_menu_shown = true
	_hide_hints()
	# 스크롤 중 ESC로 메뉴를 띄우면 _process가 _menu_shown에서 멈춰 크레딧 본문이 그 자리에
	# 정지 → 메뉴 버튼과 겹친다(끝까지 자동 스크롤된 경우엔 위로 올라가 안 보임). 본문을 숨겨 분리.
	if is_instance_valid(_scroll):
		_scroll.visible = false
	# 메뉴는 타이틀과 같은 자리, 왼쪽 아래에 세로로 선다. 오른쪽의 그림은 그대로 남는다.
	var vb: VBoxContainer = UiKit.column(UiKit.S3)
	vb.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	vb.grow_vertical = Control.GROW_DIRECTION_BEGIN
	vb.offset_left = _margin
	vb.offset_top = -(76.0 if not _tight else 32.0)
	vb.offset_bottom = vb.offset_top
	add_child(vb)
	_replay_btn = UiKit.button(REPLAY_LABEL, UiKit.STRONG, UiKit.HEAD if not _tight else UiKit.BODY, 380.0)
	_replay_btn.pressed.connect(_on_replay_pressed)
	_replay_btn.focus_entered.connect(_on_replay_focus)
	_replay_btn.focus_exited.connect(_on_replay_unfocus)
	_replay_btn.mouse_entered.connect(_on_replay_focus)
	_replay_btn.mouse_exited.connect(_on_replay_unfocus)
	vb.add_child(_replay_btn)
	var feedback_btn: Button = UiKit.button("피드백 보내기", UiKit.NORMAL, UiKit.BODY, 380.0)
	feedback_btn.pressed.connect(_on_feedback_pressed)
	vb.add_child(feedback_btn)
	var exit_btn: Button = UiKit.button("메인 메뉴로", UiKit.NORMAL, UiKit.BODY, 380.0)
	exit_btn.pressed.connect(_on_exit_pressed)
	vb.add_child(exit_btn)
	UiKit.ring_focus(vb.get_children(), true)
	for c in vb.get_children():
		UiKit.hover_focus(c as Button)
	vb.modulate.a = 0.0
	vb.create_tween().tween_property(vb, "modulate:a", 1.0, 0.6)
	# 잠깐 "다시 플레이하기"를 보여준 뒤(0.6s) 포커스 → 그 순간 글리치로 변형.
	GameState.arm_focus_with_delay(self, _replay_btn, 0.6)

# 첫 완주 스팅어, 관측 로그 문법의 시스템 텍스트 1화면(부관체, 숫자 미명시, lore §4).
# 페이드 인 → 4.6s 유지 → 페이드 아웃 → 플래그 영속 → 끝 메뉴. ESC로 건너뛰면
# _show_end_menu 쪽 정리 분기가 플래그를 대신 기록한다.
func _show_observer_stinger() -> void:
	_stinger_active = true
	_hide_hints()
	if is_instance_valid(_scroll):
		_scroll.visible = false
	var lbl: Label = UiKit.para("기록 보관 완료.\n감시 종료. 대상: VEIL-3, 현장 요원.\n\n지워지지 않은 기록 발견. 덮어쓰기 대기 중.", UiKit.HEAD if not _tight else UiKit.BODY, UiKit.TEXT, 0.0)
	lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	lbl.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	lbl.grow_vertical = Control.GROW_DIRECTION_BOTH
	lbl.offset_left = _margin
	lbl.modulate.a = 0.0
	add_child(lbl)
	_stinger_label = lbl
	var tw := lbl.create_tween()
	tw.tween_property(lbl, "modulate:a", 1.0, 1.2)
	tw.tween_interval(4.6)
	tw.tween_property(lbl, "modulate:a", 0.0, 1.0)
	tw.tween_callback(func() -> void:
		if _stinger_label != null and is_instance_valid(_stinger_label):
			_stinger_label.queue_free()
		_stinger_label = null
		GameState.observer_stinger_seen = true
		GameState.save_settings()
		_show_end_menu()
	)

func _hide_hints() -> void:
	for c in [_hint_label, _close_btn]:
		if c != null and is_instance_valid(c):
			(c as Control).visible = false

func _on_replay_focus() -> void:
	_glitch_morph(_replay_btn, REPLAY_LABEL_GLITCH)

func _on_replay_unfocus() -> void:
	# 포커스도 마우스도 없을 때만 원래 글자로, 한쪽이라도 걸려 있으면 글리치 라벨 유지.
	if is_instance_valid(_replay_btn) and not _replay_btn.has_focus():
		_glitch_morph(_replay_btn, REPLAY_LABEL)

# 글자가 글리치 문자로 흩어졌다 목표 텍스트로 수렴 (~0.3s). reveal 0→1로 점점 또렷해진다.
func _glitch_morph(btn: Button, target: String) -> void:
	if not is_instance_valid(btn):
		return
	if _morph_tween != null and _morph_tween.is_valid():
		_morph_tween.kill()
	_morph_tween = btn.create_tween()
	_morph_tween.tween_method(func(r: float) -> void:
		if is_instance_valid(btn):
			btn.text = _scramble(target, r)
	, 0.0, 1.0, 0.30)
	_morph_tween.tween_callback(func() -> void:
		if is_instance_valid(btn):
			btn.text = target)

func _scramble(target: String, reveal: float) -> String:
	var out: String = ""
	for i in target.length():
		var ch: String = target[i]
		if ch == " ":
			out += ch
		elif _rng.randf() < reveal:
			out += ch
		else:
			out += GLITCH_CHARS[_rng.randi() % GLITCH_CHARS.length()]
	return out

func _on_replay_pressed() -> void:
	# 결말 미리보기에서는 새 판을 시작하지 않고 타이틀로 간다. 시작하면 첫 갈림길 지도가 하던 판의 저장을 덮어쓴다.
	if GameState.is_side_trip():
		_on_exit_pressed()
		return
	# 명시적 다회차, 물음표 변형 활성. 새 런(노멀) 시작.
	if _leaving:
		return
	GameState.replaying = true
	GameState.reset()
	GameState.level = GameState.level_last
	GameState.start_main_game()   # 첫 막에서 쓰러졌을 때 되돌아갈 기준을 세운다
	_goto_scene(SceneRouter.BRIEFING)

func _on_feedback_pressed() -> void:
	GameState.open_feedback()

func _on_exit_pressed() -> void:
	if _leaving:
		return
	GameState.replaying = false
	GameState.reset()
	_goto_scene(SceneRouter.TITLE)
