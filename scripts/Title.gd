extends Control

# 제목과 메인 메뉴. 키보드, 마우스, 패드, 터치가 모두 같은 흐름을 탄다.
#   STATE_PRESS : 제목. 제목과 그림만 있고, 무엇이든 누르면 메뉴로 간다. 켤 때 한 번만 나온다(GameState.title_passed)
#   STATE_MAIN  : 게임 시작 / 이어하기 / 기록 재진입 / 설정 ...
#   STATE_LEVEL : 난이도 넷. 왼쪽에서 고르고, 가운데에서 그 규칙을 읽고, 오른쪽 벽의 그림자로 느낌을 본다 / 뒤로
#   STATE_DOORS : 문 둘. "튜토리얼부터"와 "바로 시작" 가운데 하나를 누르면 시작한다 / 뒤로
#   STATE_LANGUAGE : 언어 고르기. 말을 바꾸면 화면을 처음부터 다시 짜야 하므로 여기에서만 바꾼다.
# 단계가 바뀔 때마다 page 를 비우고 다시 짠다. ESC와 패드 B는 한 단계 뒤로.
# 그림은 TitleArt 가 맡는다. 여기서는 그림 위에 글과 버튼을 놓고, 초점에 맞춰 등을 켜 달라고 할 뿐이다.
#
# 메뉴의 글은 조용한 벽 한가운데에 크게 적혀 있다(_word). 상자를 두르지 않고, 고른 글은 위에서 VEIL 의 눈빛이 비춘다.
# 전에는 제목과 그림과 메뉴가 한 화면에 있었다. 눈이 그림으로 먼저 가고 정작 골라야 할 글은 왼쪽 벽에 몰려 있어서
# 제목과 메뉴를 두 단계로 나누었다(2026-12-28 사용자 지적).

enum { STATE_PRESS, STATE_MAIN, STATE_LEVEL, STATE_DOORS, STATE_NEWGAME_CONFIRM, STATE_LANGUAGE }

const MENU_X: float = 52.0            # 문 앞에서 제목과 뒤로 단추가 시작하는 자리(그림 좌표)
const MID: float = 640.0              # 메뉴가 놓이는 벽의 한가운데

var art: TitleArt = null
var buttons_box: Control = null       # 지금 단계의 글과 버튼이 모두 들어 있는 판(검사 하니스도 이 이름으로 찾는다)
var _first: Button = null             # 초점을 잃었을 때 돌아갈 버튼
# F11 전체화면 안내(데스크톱 전용, 전체화면 아닐 때만). _process가 0.5s 폴링으로 노출 갱신.
var _f11_hint: UiHint = null
var _f11_poll_t: float = 0.0
var _hint: UiHint = null
var _pick: PickFrame = null           # 고른 줄을 감싸는 네 귀퉁이
var _hint_up: float = 0.0   # 글쇠 안내가 두 줄이 되면서 차지한 높이
var _hint_room: float = INF   # 한 줄에 함께 들어갈 수 있는 넓이. 전체 화면 안내가 윗줄에 따로 있으면 재지 않는다
var settings_overlay: Control = null
var _reentry: CanvasLayer = null    # 열려 있는 기록 재진입 창
var state: int = STATE_MAIN
var _level: int = Difficulty.FIELD    # 고르고 있는 난이도
var _level_says: Array = []           # 그 난이도의 규칙을 적는 칸 넷(Difficulty.RULES 와 차례가 같다)
var _level_table: Control = null      # 그 칸들이 든 표
var _level_shut: Control = null       # 아직 열리지 않은 난이도에 초점이 있을 때 표 대신 보이는 글
var _level_prize: Control = null      # 표의 마지막 줄. 전설 요원으로 엔딩을 보면 얻는 것을 적는다. 다른 난이도에는 없다
var _level_note: Label = null         # 제목 밑의 한 줄. 전설 요원에서만 다른 말을 한다
var _level_mask: GlitchWord = null    # 아직 열리지 않은 이름을 가리는 글리치
var _leaving: bool = false            # 시작을 눌러 문이 열린 뒤
var _prompt: Label = null             # 제목에서 무엇이든 누르라는 글

func _ready() -> void:
	# 안전망 2중(2026-09-10, 14-1 검증 직행 뒤 타이틀 먹통 보고: 위아래 포커스는 움직이는데 Enter와 클릭이
	# 안 먹는다 = 트리 pause 잔존의 정확한 증상. 포커스 이동은 Viewport가 처리하지만 버튼 누름은
	# can_process()를 보므로 pause 상태에선 메뉴만 죽는다). 다른 씬(Briefing, Death, Ending, RouteMap, Tutorial)은
	# 전부 _ready에서 pause를 푸는데 타이틀만 빠져 있었다. ① 진입 시 pause와 time_scale 복원 ② 메뉴 자체를
	# PROCESS_MODE_ALWAYS로 두어 어떤 경로로 pause가 새어 들어와도 타이틀은 조작된다(타이틀엔 멈출 게 없다).
	# 실제 출발점은 사망 오버레이의 ESC가 밑 Stage의 pause 액션으로도 닿아 메뉴를 다시 연 것(Death.gd와 Stage.gd에서
	# 근본 수정). 여기는 같은 부류의 다음 사고를 막는 안전망.
	process_mode = Node.PROCESS_MODE_ALWAYS
	if get_tree().paused:
		push_warning("[Title] 이전 씬에서 pause가 넘어왔습니다. 타이틀에서 해제합니다.")
		get_tree().paused = false
	if not is_equal_approx(Engine.time_scale, 1.0):
		Engine.time_scale = 1.0
	GameState.reset()
	_level = GameState.level_last if not _shut(GameState.level_last) else Difficulty.FIELD
	# 웹 개인 플레이. 본 적(seen_enemies)과 본 엔딩은 누적 영속. 부스 가정의 "매 진입=새 세션" 리셋
	# 제거(2026-06-23 방향 전환). 진행 이어하기는 별도 run.cfg가 담당(reset과 무관).
	GameState.save_settings()
	GameState.input_kind_changed.connect(_on_input_kind_changed)
	# 메인 테마(Glass Protocol)  타이틀/모드 선택/튜토리얼까지 동일 트랙 유지.
	BgmPlayer.play("main_theme")
	StageLoader.begin(get_tree())
	art = TitleArt.new()
	add_child(art)
	buttons_box = _page()
	add_child(buttons_box)
	_pick = PickFrame.new()
	add_child(_pick)
	art.refit.connect(_rebuild)
	if GameState.title_passed:
		art.begin_at(TitleArt.MENU_AT)      # 게임에서 돌아왔을 때는 제목을 건너뛴다
	_set_state(STATE_MAIN if GameState.title_passed else STATE_PRESS)
	# 폰(키보드 없음)용 디버그 잠금 해제. 좌상단 숨은 영역 연속 탭. _set_state 뒤에 추가해 최상위(입력 우선).
	_build_debug_hotzone()
	if EndingBook.back:
		EndingBook.back = false
		EndingBook.show(self)

# ── 단계 ──────────────────────────────────────────────────

func _set_state(new_state: int) -> void:
	state = new_state
	match state:
		STATE_DOORS:
			art.walk_to(TitleArt.DOORS_AT)
		STATE_PRESS:
			art.walk_to(TitleArt.HOME)
		_:
			art.walk_to(TitleArt.MENU_AT)
	if state != STATE_LEVEL and state != STATE_DOORS:
		art.level(-1)                       # 문 앞에 서 있는 동안에는 그대로 둔다. 화면 밖이고, 뒤로 가면 다시 보인다
	art.torch_cut()
	art.open_door(-1)
	art.light_door(-1)
	_rebuild()

# 화면 크기가 바뀌거나 단계가 바뀌면 글과 버튼을 처음부터 다시 놓는다.
func _rebuild() -> void:
	if art == null or size.x < 8.0:
		return
	var old: Control = buttons_box
	buttons_box = _page()
	add_child(buttons_box)
	if old != null:
		move_child(buttons_box, old.get_index())
		remove_child(old)
		old.queue_free()
	_first = null
	_prompt = null
	_hint = null
	_f11_hint = null
	_level_says.clear()
	_level_table = null
	_level_shut = null
	_level_prize = null
	_level_note = null
	_level_mask = null
	match state:
		STATE_PRESS:
			_build_press()
		STATE_MAIN:
			_build_main()
		STATE_LEVEL:
			_build_level()
		STATE_DOORS:
			_build_doors()
		STATE_NEWGAME_CONFIRM:
			_build_confirm()
		STATE_LANGUAGE:
			_build_language()
	for b in _buttons_in(buttons_box, []):
		var btn: Button = b
		UiKit.hover_focus(btn)
	if _first != null:
		UiKit.focus_soon(_first)
	SfxPlayer.wire_ui_buttons(buttons_box)
	UiKit.enter(buttons_box, 0.10 if state != STATE_PRESS else 0.0)

# 폰은 메뉴 배율이 1.4 라 배치 높이가 514 로 준다. 그때는 간격과 글자를 한 단계 줄인다.
func _tight() -> bool:
	return size.y < 600.0

func _page() -> Control:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func _buttons_in(n: Node, out: Array) -> Array:
	for c in n.get_children():
		if c is Button:
			out.append(c)
		_buttons_in(c, out)
	return out

# 그림 좌표에 맞춰 놓는다.
func _place(c: Control, x: float, y: float, w: float = 0.0) -> Control:
	c.position = art.to_ui(Vector2(x, y)).round()
	if w > 0.0:
		c.size.x = w
		c.custom_minimum_size.x = w
	buttons_box.add_child(c)
	return c

func _key(body: String, kind: int, act: Callable) -> Button:
	var b: Button = UiKit.button(body, kind)
	b.custom_minimum_size.y = maxf(52.0, UiKit.touch())
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(act)
	return b

# 웹에 올린 판의 모습으로 그린다. 그곳에는 없는 줄(게임 종료, 검증 갤러리)이 빠진다. 화면을 찍는 도구(UiShots)가 켠다.
static var as_web: bool = false

const PAINT: Color = Color(0.86, 0.84, 0.80)      # 벽에 적힌 글. 제목과 같은 칠인데 등에서 멀어 어둡다. 고른 글의 빛이 여기까지 번져도 읽혀야 한다
const LIT: Color = Color(1.0, 0.99, 0.97)         # VEIL 의 눈빛이 비춘 글
const REST: Color = Color(0.64, 0.625, 0.60)       # 메뉴에서 고르지 않은 글. 고른 것과 한눈에 갈리게 어둡다. 벽과의 대비는 5:1 이다

const WORD_PAD: float = 16.0

# 벽에 적힌 글 한 줄. 고르면 밝아지면서, big 이면 조금 커진다. 색을 못 가려도 크기로 알 수 있다.
func _word(body: String, size_px: int, h: float, act: Callable, big: bool = false) -> Button:
	var b: Button = UiKit.hotspot()
	var box := StyleBoxEmpty.new()
	box.content_margin_left = WORD_PAD
	box.content_margin_right = WORD_PAD
	for st in ["normal", "hover", "focus", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(st, box)
	b.text = body
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size.y = h
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_override("font", UiKit.font(1))
	b.add_theme_font_size_override("font_size", size_px)
	b.add_theme_color_override("font_color", PAINT)
	for k in ["font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, LIT)
	b.set_meta("word", true)
	b.pressed.connect(act)
	if big:
		b.add_theme_color_override("font_color", REST)
		b.focus_entered.connect(_swell_word.bind(b, 1.12))
		b.focus_exited.connect(_swell_word.bind(b, 1.0))
	return b

func _swell_word(b: Button, to: float) -> void:
	if b.is_inside_tree():
		b.pivot_offset = Vector2(b.size.x * 0.5 if b.alignment == HORIZONTAL_ALIGNMENT_CENTER else WORD_PAD, b.size.y * 0.5)
		b.create_tween().tween_property(b, "scale", Vector2(to, to), 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)

# 눈빛이 비출 네모. 줄의 넓이가 아니라 글이 차지한 넓이다. 벽에 적힌 글을 고른 것이 아니면 넓이가 0 이다.
func _word_rect() -> Rect2:
	if state == STATE_PRESS and _prompt != null and is_instance_valid(_prompt):
		return Rect2(_prompt.global_position, _prompt.size)
	var b: Button = get_viewport().gui_get_focus_owner() as Button
	if settings_overlay != null or b == null or not b.has_meta("word") or not is_ancestor_of(b):
		return Rect2()
	return _said(b)

# 단추에서 글이 차지한 네모. 왼쪽에 맞춘 글은 단추의 한가운데에 있지 않다.
func _said(b: Button) -> Rect2:
	var f: Font = b.get_theme_font("font")
	var px: int = b.get_theme_font_size("font_size")
	var w: float = 0.0
	var lines: PackedStringArray = b.atr(b.text).split("\n")
	for l in lines:
		w = maxf(w, f.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	var box: Rect2 = b.get_global_rect()
	var at: Vector2 = box.get_center()
	var half: Vector2 = Vector2(w * 0.5, px * 0.66 + f.get_height(px) * 0.5 * (lines.size() - 1)) * b.scale
	if b.alignment == HORIZONTAL_ALIGNMENT_LEFT:
		at.x = box.position.x + WORD_PAD * b.scale.x + half.x
	return Rect2(at - half, half * 2.0)

# 제목. 고를 것이 없고, 무엇이든 누르면 메뉴로 넘어간다. 웹에서는 이 한 번의 입력으로 소리도 켜진다.
func _build_press() -> void:
	var tight: bool = _tight()
	_place(UiKit.label("VEIL과 함께하는 침투 작전", UiKit.read_size(tight), Color(0.94, 0.95, 0.96)), 68.0, 268.0 if not tight else 265.0)
	_prompt = UiKit.label("", UiKit.HEAD if not tight else UiKit.BODY, LIT, 1)
	_place(_prompt, 68.0, 334.0 if not tight else 326.0)
	_refresh_prompt()
	var tw: Tween = _prompt.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_prompt, "modulate:a", 0.55, 1.1)
	tw.tween_property(_prompt, "modulate:a", 1.0, 1.1)

func _refresh_prompt() -> void:
	if _prompt == null or not is_instance_valid(_prompt):
		return
	_prompt.text = "화면을 누르세요" if OrientationGuard.is_touch_device() else GameState.hint("아무 키나 누르세요", "아무 버튼이나 누르세요")
	_prompt.reset_size()

# 제목에서 무엇이든 눌렀는가. 전체 화면이나 창을 옮기는 글쇠는 빼 둔다.
const _NOT_ANY: Array = [KEY_F11, KEY_ALT, KEY_CTRL, KEY_SHIFT, KEY_META, KEY_CAPSLOCK, KEY_NUMLOCK, KEY_PRINT, KEY_TAB, KEY_VOLUMEDOWN, KEY_VOLUMEUP, KEY_VOLUMEMUTE]

func _any_press(ev: InputEvent) -> bool:
	if ev is InputEventKey:
		return ev.is_pressed() and not ev.is_echo() and not (ev as InputEventKey).keycode in _NOT_ANY and not (ev as InputEventKey).alt_pressed
	return (ev is InputEventMouseButton or ev is InputEventJoypadButton or ev is InputEventScreenTouch or ev is InputEventAction) and ev.is_pressed()

func _leave_title() -> void:
	GameState.title_passed = true
	SfxPlayer.play("ui_confirm")
	_set_state(STATE_MAIN)
	UiKit.hold_clicks(self, 0.4)      # 손가락으로 누르면 마우스로 누른 것도 뒤따라온다. 그것이 메뉴의 단추에 닿지 않게 한다

# 메뉴. 게임으로 들어가는 것과 설정이 벽 한가운데에 한 줄씩 내려가고, 가끔 쓰는 것은 그 아래 한 줄에 작게 모인다.
# 하던 판이 있으면 이어하기가 맨 위에 서고 처음부터 골라져 있다.
func _build_main() -> void:
	var tight: bool = _tight()
	var plan: Array = []
	# 저장된 진행(run.cfg)이나 연습장에 가느라 내려놓은 판이 있을 때만. 웹에서 닫았다 와도 스테이지 사이부터 재개.
	if GameState.has_run():
		plan.append(["이어하기", _on_continue_pressed])
		plan.append(["새로 시작", _on_start_pressed])
	else:
		plan.append(["게임 시작", _on_start_pressed])
	# 기록 재진입(팔림프세스트). 한 번이라도 끝까지 간 다음부터 보인다. 본 결말의 표도 이 속에 있다.
	if GameState.playthrough_count >= 1 and (GameState.has_any_confirmed_snapshot() or not GameState.endings_seen.is_empty()):
		plan.append(["막 선택", _on_reentry_pressed])
	plan.append(["설정", _on_settings_pressed])
	# 웹(브라우저)에선 get_tree().quit()이 탭을 못 닫고 페이지만 멈춤(브라우저 보안: 스크립트가
	# 사용자가 직접 연 탭을 못 닫음). 그래서 종료 버튼을 숨긴다(탭은 사용자가 닫음). 데스크톱만 종료 제공.
	if not OS.has_feature("web") and not as_web:
		plan.append(["게임 종료", _on_quit_pressed])
	# 검증 갤러리(개발용, 2026-08-23 사용자 요청). 실플레이 QA 큐 아티팩트로 바로 이동.
	# 디버그 빌드에서만 노출: 배포(release/웹 배포) 빌드에는 버튼 자체가 없다.
	# 개발용 "문서 열람"은 여기(메인 메뉴)가 아니라 설정 → 디버그 탭(SettingsDebugTab)에 있다.
	# 메뉴 버튼으로 냈다가 회수(2026-08-30 사용자 "메뉴 8개는 난잡, 디버그 탭에 넣으라 했다").
	if OS.is_debug_build() and not as_web:
		plan.append(["검증 갤러리", _on_verify_gallery_pressed])
	var more: Array = []
	more.append(["피드백 보내기", _on_feedback_pressed])
	if Loc.ready_langs().size() > 1:
		more.append(["언어 (Language)", _set_state.bind(STATE_LANGUAGE)])

	_build_hint()
	var mid: float = art.to_ui(Vector2(MID, 0.0)).x
	# 손가락으로 누르는 기기에는 글쇠 안내가 없으므로 그 자리까지 내려온다. 글쇠 안내가 두 줄이 되는 언어에서는 한 줄만큼 올라간다.
	var foot: float = size.y - (UiKit.touch() + (10.0 if OrientationGuard.is_touch_device() else 64.0 + _hint_up))
	var top: float = art.to_ui(Vector2(0.0, 196.0 if not tight else 186.0)).y
	var few: bool = plan.size() <= 4 and not tight
	var h: float = clampf((foot - top) / plan.size(), 44.0, maxf(78.0 if few else 60.0, UiKit.touch()))
	var wide: float = minf(520.0, size.x - 40.0)
	var col: VBoxContainer = UiKit.column(0)
	col.custom_minimum_size.x = wide
	col.position = Vector2(mid - wide * 0.5, top + (foot - top - h * plan.size()) * 0.42).round()
	buttons_box.add_child(col)
	var rows: Array = []
	for e in plan:
		var b: Button = _word(str(e[0]), UiKit.DISPLAY if few else (32 if not tight else UiKit.HEAD), h, e[1], true)
		col.add_child(b)
		rows.append([b])
	var links: HBoxContainer = UiKit.row(0)
	links.alignment = BoxContainer.ALIGNMENT_CENTER
	links.position = Vector2(mid - size.x * 0.5, foot).round()
	links.custom_minimum_size.x = size.x
	buttons_box.add_child(links)
	var small: Array = []
	for e in more:
		var b: Button = _word(str(e[0]), UiKit.read_size(tight), UiKit.touch(), e[1])
		b.add_theme_color_override("font_color", REST.lightened(0.12))
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		links.add_child(b)
		small.append(b)
	rows.append(small)
	_first = rows[0][0]
	_wire_rows(rows)
	if GameState.legend_open and not GameState.legend_told:
		GameState.legend_told = true
		GameState.save_settings()
		_toast("전설 요원 난이도가 열렸습니다.", UiKit.VEIL, 3.6)
	elif GameState.gears.has("gold") and not GameState.gold_told:
		GameState.gold_told = true
		GameState.save_settings()
		_toast("금색 스킨을 얻었습니다. 설정에서 바꾸세요.", UiKit.VEIL, 5.0)

# 초점이 옮겨 가는 길. rows 는 위에서 아래로 놓인 줄이고 줄마다 왼쪽부터 담는다. 위아래로는 이웃한 줄로, 좌우로는 같은 줄에서 옮겨 간다.
# 맨 위와 맨 아래는 서로 이어진다. 칸의 수가 다른 줄로 갈 때는 늘 첫 칸으로 간다. 전에는 한 칸짜리 줄에 이웃을 두 번 적어
# 나중에 적은 오른쪽 칸이 남는 바람에, 게임 시작에서 아래로 내리면 설정이 아니라 옆 칸으로 갔다.
func _wire_rows(rows: Array) -> void:
	for r in rows.size():
		var row: Array = rows[r]
		for c in row.size():
			var b: Button = row[c]
			for e in [[-1, "focus_neighbor_top"], [1, "focus_neighbor_bottom"]]:
				var to: Array = rows[posmod(r + int(e[0]), rows.size())]
				b.set(str(e[1]), b.get_path_to(to[c if to.size() == row.size() else 0] as Button))
			b.focus_neighbor_left = b.get_path_to(row[maxi(c - 1, 0)] as Button)
			b.focus_neighbor_right = b.get_path_to(row[mini(c + 1, row.size() - 1)] as Button)

# 글쇠 안내. 화면 아래 한가운데에 놓는다.
func _build_hint() -> void:
	_hint_up = 0.0
	_hint_room = size.x - 60.0
	var bar: HBoxContainer = UiKit.row(22)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.position = Vector2(0.0, size.y - 44.0)
	bar.custom_minimum_size.x = size.x
	buttons_box.add_child(bar)
	# 손가락으로 누르는 기기에는 글쇠 안내가 필요 없다.
	bar.visible = not OrientationGuard.is_touch_device()
	_hint = UiHint.of("", 0.0, UiKit.NOTE)
	bar.add_child(_hint)
	_refresh_hint()
	# F11 전체화면 안내(사용자 2026-08-14). 데스크톱(비터치)에서 전체화면이 아닐 때만 보인다.
	# 모바일(터치)은 자동 전체화면이 담당하므로 뺀다.
	if not OrientationGuard.is_touch_device():
		_f11_hint = UiHint.of("F11 : 전체 화면", 0.0, UiKit.NOTE)
		_f11_hint.custom_minimum_size.x = _f11_hint.natural_width()
		_f11_hint.visible = _f11_shows()
		bar.add_child(_f11_hint)

# 전체 화면이 아닐 때만 보인다. 화면을 띄운 다음에 컨트롤러를 쥐면 앞의 안내가 길어지므로, 한 줄에 다 들어가지 않을 때도 감춘다.
func _f11_shows() -> bool:
	return not GameState.is_pad_mode() and not OrientationGuard.is_fullscreen_now() and _hint.natural_width() + 22.0 + _f11_hint.natural_width() <= _hint_room

# 난이도. 왼쪽에서 고르고, 가운데에서 고른 것의 규칙을 읽고, 오른쪽 벽의 그림자로 느낌을 본다. 눈이 왼쪽에서 오른쪽으로 한 번만 지나간다.
# 전에는 이름 넷과 규칙을 벽 한가운데에 위아래로 쌓아서, 고르는 것과 읽는 것이 한 덩어리로 보였다(2026-12-31 사용자 지적).
# 처음 온 사람은 게임이 얼마나 어려운지 모르는 채로 고른다. 그래서 규칙을 숫자로 적고, 도중에 바꿀 수 있다고 여기에서 말해 둔다.
# 맨 아래의 전설 요원은 열리기 전까지 이름을 글리치로 가리고, 초점을 옮기면 벽의 불을 끄고 어떻게 여는지만 알려 준다(2027-01-01 사용자 제안).
const LEVEL_X: float = 66.0                           # 이름이 시작하는 자리(그림 좌표). 제목의 왼쪽 끝과 같다
const RULES_X: Vector2 = Vector2(420.0, 792.0)        # 규칙을 적는 자리의 왼쪽 끝과 오른쪽 끝. 그 너머는 그림자의 자리다

func _build_level() -> void:
	var tight: bool = _tight()
	var hand: bool = OrientationGuard.is_touch_device()
	_build_hint()
	_place(UiKit.label("난이도", UiKit.DISPLAY if not tight else UiKit.HEAD, UiKit.TEXT, 1), LEVEL_X, 24.0)
	var left: float = art.to_ui(Vector2(LEVEL_X, 0.0)).x
	_level_note = UiKit.label("", UiKit.read_size(tight), UiKit.SOFT)
	_place(_level_note, LEVEL_X + 2.0, 78.0 if not tight else 66.0)
	var read: Vector2 = Vector2(art.to_ui(Vector2(RULES_X.x, 0.0)).x, art.to_ui(Vector2(RULES_X.y, 0.0)).x)
	var foot: float = size.y - (UiKit.touch() + (8.0 if hand else 62.0 + _hint_up))
	var top: float = art.to_ui(Vector2(0.0, 104.0 if not tight else 112.0)).y
	var n: int = Difficulty.NAMES.size()
	var h: float = clampf((foot - 10.0 - top) / n, 40.0, maxf(84.0, UiKit.touch()))
	var wide: float = read.x - left - 8.0
	var col: VBoxContainer = UiKit.column(0)
	col.custom_minimum_size.x = wide
	col.position = Vector2(left - WORD_PAD, top + maxf(0.0, foot - 10.0 - top - h * n) * 0.42).round()
	buttons_box.add_child(col)
	var rows: Array = []
	# 이름의 글자 크기는 모두 같다. 고르면 1.12배로 커지고 귀퉁이 표시가 양옆으로 나가므로, 그만큼 남기고 가장 긴 이름에 맞춘다.
	# 이름이 긴 언어에서는 글자를 줄이는 대신 괄호를 아랫줄로 내린다. 고를 것이 옆의 표보다 작으면 눈이 표로 먼저 간다.
	var names: Array = range(n).map(func(k: int) -> String: return Difficulty.title(k))
	var most: float = read.x - left - 36.0
	var full: int = 32 if not tight else UiKit.HEAD - 2
	var px: int = _name_size(names, full, most)
	if px < full - 4:
		names = names.map(func(s: String) -> String: return s.replace(" (", "\n("))
		px = _name_size(names, mini(full - 4, int((h - 16.0) / 2.9)), most)
	for k in n:
		var b: Button = _word(str(names[k]), px, h, _on_level_picked.bind(k), true)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_entered.connect(_on_level_focused.bind(k))
		col.add_child(b)
		rows.append([b])
		if _shut(k):
			_level_mask = GlitchWord.over(b, px, WORD_PAD, REST, LIT)
			b.set_meta("ui_press", "ui_cancel")
	_build_rules(read, col.position.y + h * n * 0.5)
	var back: Button = _word("뒤로", UiKit.read_size(tight), UiKit.touch(), _on_back_pressed)
	back.alignment = HORIZONTAL_ALIGNMENT_LEFT
	back.add_theme_color_override("font_color", REST.lightened(0.12))
	back.custom_minimum_size.x = 120.0
	back.position = Vector2(left - WORD_PAD, foot).round()
	buttons_box.add_child(back)
	rows.append([back])
	_first = rows[_level][0]
	_wire_rows(rows)
	_on_level_focused(_level)

# 아직 열리지 않은 난이도인가
func _shut(k: int) -> bool:
	return k == Difficulty.LEGEND and not GameState.legend_open

# 이름이 모두 room 에 들어가는 가장 큰 글자. full 보다 크게 하지 않는다.
func _name_size(names: Array, full: int, room: float) -> int:
	var px: int = full
	for s in names:
		for l in str(s).split("\n"):
			while px > 14 and UiKit.text_width(l, px, 1) * 1.12 > room:
				px -= 1
	return px

# 규칙의 표. 낱말 넷은 그대로 있고 값만 바뀐다. 줄마다 가장 긴 값이 들어갈 높이를 미리 잡아 두어, 난이도를 옮겨도 줄이 움직이지 않는다.
# 줄의 간격은 왼쪽 이름의 간격보다 좁다. 같으면 줄마다 이름 하나의 설명으로 잘못 읽힌다. at 은 표의 왼쪽 끝과 오른쪽 끝, mid 는 가운데의 높이다.
func _build_rules(at: Vector2, mid: float) -> void:
	var tight: bool = _tight()
	var px: int = UiKit.read_size(tight) + (2 if not tight else 1)
	var name_w: float = 0.0
	for w in Difficulty.RULES:
		name_w = maxf(name_w, UiKit.text_width(Loc.t(w), px))
	name_w = ceilf(name_w) + (28.0 if not tight else 18.0)
	var room: float = at.y - at.x - name_w
	var list: VBoxContainer = UiKit.column(0)
	list.custom_minimum_size.x = at.y - at.x
	buttons_box.add_child(list)
	_level_table = list
	var line := Color(REST, 0.26)
	list.add_child(UiKit.divider(line))
	var tall: float = 1.0
	for k in Difficulty.RULES.size():
		var most: int = 1
		for lv in Difficulty.NAMES.size():
			most = maxi(most, UiKit.by_sentence(Difficulty.rules(lv)[k], px, room).count("\n") + 1)
		var high: float = roundf(px * 1.34 * most + (26.0 if not tight else 14.0))
		tall += high + 1.0
		_level_says.append(_rule_row(list, Difficulty.RULES[k], "", px, name_w, room, high))
		list.add_child(UiKit.divider(line))
	# 얻은 사람에게는 더 적지 않는다. 줄이 하나 늘어도 위의 네 줄은 제자리에 있도록 높이(tall)에 넣지 않는다.
	if not GameState.gears.has("gold"):
		_level_prize = UiKit.column(0)
		list.add_child(_level_prize)
		var what: String = UiKit.by_sentence(Loc.t("엔딩을 보면 금색 스킨을 얻습니다."), px, room)
		_rule_row(_level_prize, "보상", what, px, name_w, room, roundf(px * 1.34 * (what.count("\n") + 1) + (26.0 if not tight else 14.0)))
		_level_prize.add_child(UiKit.divider(line))
	list.position = Vector2(at.x, mid - tall * 0.5).round()
	if not _shut(Difficulty.LEGEND):
		return
	var how: HBoxContainer = UiKit.row(UiKit.S3)
	how.add_child(UiMark.of("lock", 22.0 if not tight else 18.0, REST.lightened(0.12)))
	var width: float = at.y - at.x - (38.0 if not tight else 32.0)
	how.add_child(UiKit.para(UiKit.fold("현장 요원이나 베테랑 요원으로 엔딩을 보면 열립니다.", px, width), px, LIT, width))
	buttons_box.add_child(how)
	how.position = Vector2(at.x, mid - how.get_combined_minimum_size().y * 0.5).round()
	_level_shut = how

# 표의 한 줄. 왼쪽에 이름을, 오른쪽에 값을 적고 값을 적는 칸을 돌려준다.
func _rule_row(into: Control, title: String, says: String, px: int, name_w: float, room: float, high: float) -> Label:
	var row: HBoxContainer = UiKit.row(0)
	row.custom_minimum_size.y = high
	var what: Label = UiKit.label(title, px, REST.lightened(0.12))
	what.custom_minimum_size.x = name_w
	row.add_child(what)
	var l: Label = UiKit.para(says, px, LIT, room)
	row.add_child(l)
	into.add_child(row)
	return l

func _on_level_focused(k: int) -> void:
	_level = k
	var shut: bool = _shut(k)
	art.level(TitleBaked.DARK if shut else k)
	_level_table.visible = not shut
	if _level_prize != null:
		_level_prize.visible = k == Difficulty.LEGEND
	if _level_shut != null:
		_level_shut.visible = shut
	# 시작하면 끝날 때까지 바꾸지 못하는 난이도는 전설 요원 하나다. 고르기 전에 알려 준다.
	_level_note.text = "전설 요원으로 시작하면 도중에 난이도를 바꿀 수 없습니다." if k == Difficulty.LEGEND and not shut else "난이도는 게임 중에도 바꿀 수 있습니다."
	UiKit.style(_level_note, UiKit.read_size(_tight()), UiKit.SOFT)
	UiKit.fit(_level_note, art.to_ui(Vector2(700.0, 0.0)).x - _level_note.position.x)      # 벽에 비친 빛까지는 가지 않는다
	if shut:
		return
	var rules: Array[String] = Difficulty.rules(k)
	for i in _level_says.size():
		var l: Label = _level_says[i]
		l.text = TextUtil.keep_all(UiKit.by_sentence(rules[i], l.get_theme_font_size("font_size"), l.custom_minimum_size.x))

func _on_level_picked(k: int) -> void:
	if _shut(k):
		_level_mask.refuse()
		return
	_level = k
	_set_state(STATE_DOORS)

# 문 둘. 왼쪽은 튜토리얼로, 오른쪽은 첫 스테이지로 간다. 튜토리얼을 마친 적이 없으면 왼쪽을, 있으면 오른쪽을 먼저 권한다.
# 문을 누르면 시작하지 않고 그쪽에 불이 켜지기만 한다. 폰에서는 그림부터 눌러 보는 사람이 많다.
func _build_doors() -> void:
	var tight: bool = _tight()
	_place(UiKit.label("어디에서 시작할까요?", UiKit.DISPLAY if not tight else UiKit.HEAD, UiKit.TEXT, 1), MENU_X + 14.0, 24.0 if not tight else 24.0)
	# 괄호의 "보통" 같은 말은 앞 화면에서 읽었으니 이름만 적는다. 길어지면 왼쪽 문의 전등에 글이 묻힌다.
	var said: String = "%s: %s" % [Loc.t("난이도"), Loc.t(Difficulty.NAMES[_level])]
	# 폰에서는 앞 화면에서 이름을 누르는 순간 넘어오므로, 고른 난이도의 규칙을 여기에서 읽고 되돌아갈 수 있게 한다.
	if OrientationGuard.is_touch_device():
		said += "   " + Loc.t(Difficulty.ABOUT[_level])
	var chosen: Label = UiKit.label(said, UiKit.read_size(tight), UiKit.SOFT)
	_place(chosen, MENU_X + 16.0, 78.0 if not tight else 62.0)
	UiKit.fit(chosen, size.x - chosen.position.x - 20.0)
	var y: float = size.y - (26.0 if not tight else 8.0) - UiKit.touch()
	var pitch: float = (art.to_ui(Vector2(float(TitleArt.DOOR_X[1]), 0.0)) - art.to_ui(Vector2(float(TitleArt.DOOR_X[0]), 0.0))).x
	var wide: float = minf(pitch - 20.0, 320.0)
	var order: Array = []
	for k in 2:
		var learn: bool = k == 0
		var offer: bool = learn != GameState.tutorial_done
		var top: Vector2 = art.to_ui(Vector2(float(TitleArt.DOOR_X[k]), 132.0))
		var key: Button = UiKit.button("튜토리얼부터" if learn else "바로 시작", UiKit.STRONG if offer else UiKit.NORMAL, UiKit.BODY, wide)
		key.position = Vector2(top.x - wide * 0.5, y).round()
		key.pressed.connect(_start.bind(learn))
		key.focus_entered.connect(art.light_door.bind(k))
		order.append(key)
		if offer:
			_first = key
		var door: Button = UiKit.hotspot()
		door.focus_mode = Control.FOCUS_NONE
		door.position = Vector2(top.x - wide * 0.5, top.y).round()
		door.size = Vector2(wide, y - top.y - 6.0)
		for ev in [door.pressed, door.mouse_entered]:
			(ev as Signal).connect(func() -> void:
				if not key.has_focus():
					key.grab_focus())
		buttons_box.add_child(door)
		buttons_box.add_child(key)
		var about: Label = UiKit.para("조작을 익힌 다음 첫 스테이지로 갑니다." if learn else "첫 스테이지로 바로 갑니다.", UiKit.read_size(tight), UiKit.TEXT, wide)
		about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		about.position = Vector2(0.0, art.to_ui(Vector2(0.0, TitleArt.STREET_Y + (62.0 if not tight else 34.0))).y - door.position.y)
		door.add_child(about)
	# 폰에서는 왼쪽 아래까지 첫째 문의 단추가 차지하므로 오른쪽 끝에 둔다.
	var back: Button = UiKit.button("뒤로", UiKit.NORMAL, UiKit.BODY, 120.0 if not tight else 104.0)
	back.pressed.connect(_on_back_pressed)
	back.focus_entered.connect(art.light_door.bind(-1))
	buttons_box.add_child(back)
	if tight:
		back.position = Vector2(size.x - back.custom_minimum_size.x - 16.0, y).round()
		order.append(back)
	else:
		back.position = Vector2(art.to_ui(Vector2(MENU_X, 0.0)).x, y).round()
		order.push_front(back)
	UiKit.ring_focus(order, false)

# 진행 저장 덮어쓰기 경고(사용자 제안). 실제 삭제는 _start 에서 하고 여기서는 안내와 확인만.
func _build_confirm() -> void:
	var v: VBoxContainer = UiKit.column(UiKit.S3)
	var w: float = minf(460.0, size.x - 40.0)
	var at := Vector2(art.to_ui(Vector2(MID, 0.0)).x - w * 0.5, art.to_ui(Vector2(0.0, 236.0 if not _tight() else 214.0)).y).round()
	var box: PanelContainer = UiKit.panel(26.0, 24.0 if not _tight() else 18.0)
	box.position = at
	box.custom_minimum_size.x = w
	buttons_box.add_child(box)
	box.add_child(v)
	w -= 52.0
	var fs: int = UiKit.read_size(_tight())
	v.add_child(UiKit.para(UiKit.break_sentence("하던 게임이 있습니다. 새로 시작하면 그 기록은 지워집니다.", fs, w), fs, Color(1.0, 0.82, 0.66), w))
	v.add_child(UiKit.gap(2.0))
	var again: Button = _key("새로 시작", UiKit.RISKY, _set_state.bind(STATE_LEVEL))
	var cancel: Button = _key("취소", UiKit.NORMAL, _set_state.bind(STATE_MAIN))
	v.add_child(again)
	v.add_child(cancel)
	UiKit.ring_focus([again, cancel])
	_first = cancel
	_build_hint()

# 언어 고르기. 이름은 저마다의 글자로 적는다. 지금 고른 말은 시안색이다.
func _build_language() -> void:
	var tight: bool = _tight()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var langs: Array = Loc.ready_langs()
	var lines: int = int(ceil((langs.size() + 1) * 0.5))
	var wide: float = minf(620.0, size.x - 40.0)
	var top: float = art.to_ui(Vector2(0.0, 204.0 if not tight else 186.0)).y
	var foot: float = size.y - (14.0 if OrientationGuard.is_touch_device() else 60.0)
	var h: float = clampf((foot - top) / lines, UiKit.TOUCH, maxf(66.0, UiKit.touch()))
	grid.custom_minimum_size.x = wide
	grid.position = Vector2(art.to_ui(Vector2(MID, 0.0)).x - wide * 0.5, top + (foot - top - h * lines) * 0.42).round()
	buttons_box.add_child(grid)
	var list: Array = []
	for l in langs:
		var code: String = str((l as Array)[0])
		var b: Button = _word(str((l as Array)[1]), UiKit.BODY if tight else UiKit.HEAD, h, _on_language_picked.bind(code))
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		Loc.lend_font(b, code)
		if code == Loc.lang:
			_first = b
			for k in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
				b.add_theme_color_override(k, UiKit.VEIL)
		list.append(b)
	list.append(_word("뒤로", UiKit.BODY if tight else UiKit.HEAD, h, _set_state.bind(STATE_MAIN)))
	if _first == null:
		_first = list[0]
	var rows: Array = []
	for k in list.size():
		grid.add_child(list[k])
		if k % 2 == 0:
			rows.append([list[k]])
		else:
			(rows.back() as Array).append(list[k])
	_wire_rows(rows)
	_build_hint()

func _on_language_picked(code: String) -> void:
	GameState.language = code
	GameState.save_settings()
	Loc.use(code)
	_set_state(STATE_MAIN)

# ── 초점 ──────────────────────────────────────────────────

func _on_input_kind_changed(_kind: String) -> void:
	_refresh_prompt()
	_refresh_hint()
	_f11_poll_t = 0.0

func _refresh_hint() -> void:
	if _hint == null or not is_instance_valid(_hint):
		return
	if state == STATE_MAIN:
		_hint.text = GameState.hint("↑/↓ : 이동   ENTER/SPACE : 선택", "D-Pad/스틱 : 이동   A : 선택")
	else:
		_hint.text = GameState.hint("↑/↓ : 이동   ENTER/SPACE : 선택   ESC : 뒤로", "D-Pad/스틱 : 이동   A : 선택   B : 뒤로")
	_hint.custom_minimum_size.x = _hint.natural_width()

func _process(delta: float) -> void:
	var at: Rect2 = _word_rect()
	art.torch_on(at, delta)
	_pick.follow(at if state != STATE_PRESS and at.size.x > 0.0 else Rect2(), delta)
	# F11 안내(데스크톱). 전체화면이 아닐 때만 노출(0.5s 폴링).
	if _f11_hint != null and is_instance_valid(_f11_hint):
		_f11_poll_t -= delta
		if _f11_poll_t <= 0.0:
			_f11_poll_t = 0.5
			_f11_hint.visible = _f11_shows()
	# 포커스 가드. 메뉴에서 포커스가 사라지면(예: snu 입력 중 's'(이동 매핑)가 포커스를 이탈시킴)
	# 첫 버튼으로 회수. 설정이나 재진입 창이 떠 있을 땐 그 창이 포커스를 가지므로 건드리지 않는다.
	if state != STATE_PRESS and settings_overlay == null and not is_instance_valid(_reentry) and _first != null and is_instance_valid(_first) and _first.is_inside_tree():
		if get_viewport().gui_get_focus_owner() == null:
			_first.grab_focus()

# ── 입력 ──────────────────────────────────────────────────

func _unhandled_input(event: InputEvent) -> void:
	if settings_overlay != null:
		return
	# 한 단계 뒤로 · ESC, 패드 B (둘 다 ui_cancel에 매핑).
	if event.is_action_pressed("ui_cancel"):
		if state != STATE_MAIN and state != STATE_PRESS:
			_on_back_pressed()
			get_viewport().set_input_as_handled()

# 디버그 잠금 해제 키 시퀀스("snu") 추적은 _input에서 · _unhandled_input은 포커스/
# 내비게이션 시스템이 키를 소비한 뒤 호출되므로 's'(move_down 매핑)가 안 잡힘.
# (사용자 보고: snu 입력해도 잠금 해제 안 됨.)
# _input은 raw 이벤트 · 여기서는 추적만 하고 set_input_as_handled 호출 안 함 → 기존
# 이동/포커스 동작은 그대로 유지.
func _input(event: InputEvent) -> void:
	if settings_overlay != null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_track_debug_unlock_sequence(event as InputEventKey)
		_track_konami(event as InputEventKey)
	if state == STATE_PRESS and _any_press(event):
		_leave_title()
		get_viewport().set_input_as_handled()      # 같은 Enter 로 메뉴의 첫 단추까지 눌리지 않게 한다

# 이스터에그 · 코나미 코드(↑↑↓↓←→←→ B A)로 숨은 대체 색 잠금 해제(데스크톱 키보드).
# 누른 키를 지켜보기만 하고 먹지 않는다.
const _KONAMI: Array = [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT, KEY_B, KEY_A]
var _konami_idx: int = 0

func _track_konami(ev: InputEventKey) -> void:
	if GameState.gears.has("sky"):
		return
	if ev.keycode == int(_KONAMI[_konami_idx]):
		_konami_idx += 1
		if _konami_idx >= _KONAMI.size():
			_konami_idx = 0
			GameState.gears.append("sky")
			GameState.gear = "sky"
			GameState.save_settings()
			_show_skin_unlock_toast()
	else:
		# 틀리면 리셋(단, 방금 키가 첫 키와 같으면 진행도 1로 유지).
		_konami_idx = 1 if ev.keycode == int(_KONAMI[0]) else 0

func _show_skin_unlock_toast() -> void:
	_toast("하늘색 스킨을 얻었습니다. 지금부터 적용됩니다.", UiKit.VEIL, 2.8)

func _toast(body: String, col: Color, hold: float) -> void:
	var p: PanelContainer = UiKit.panel(UiKit.S4, UiKit.S2 + 2, 0.97, false)
	p.add_child(UiKit.label(body, UiKit.BODY, col))
	add_child(p)
	p.reset_size()
	p.position = Vector2((size.x - p.size.x) * 0.5, 20.0).round()
	var tw: Tween = p.create_tween()
	tw.tween_interval(hold)
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(p.queue_free)

const _DEBUG_CODE: String = "snu"
var _debug_input_buffer: String = ""

# 폰용 디버그 잠금 해제 · 좌상단 숨은 hot-zone을 빠르게 연속 탭(안드로이드 "빌드 번호 7번 탭" 방식).
# gui_input으로 받아 좌표 공간/스케일 문제 없이 동작. 데스크톱은 "snu" 키 시퀀스와 병행(둘 다 유효).
const _DEBUG_TAP_TARGET: int = 7
const _DEBUG_TAP_WINDOW_MS: int = 2000  # 이 간격 넘게 뜸하면 카운트 리셋(우발 방지)
var _debug_hotzone: Control = null
var _debug_tap_count: int = 0
var _debug_tap_last_ms: int = 0

func _build_debug_hotzone() -> void:
	_debug_hotzone = Control.new()
	_debug_hotzone.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_debug_hotzone.position = Vector2.ZERO
	_debug_hotzone.custom_minimum_size = Vector2(120, 120)
	_debug_hotzone.size = Vector2(120, 120)
	# PASS = 뒤 요소를 막지 않고 관찰만(빈 코너라도 gui_input은 받음). 탭=emulate 좌클릭으로 들어옴.
	_debug_hotzone.mouse_filter = Control.MOUSE_FILTER_PASS
	_debug_hotzone.gui_input.connect(_on_debug_hotzone_input)
	add_child(_debug_hotzone)

func _on_debug_hotzone_input(event: InputEvent) -> void:
	if GameState.debug_unlocked:
		return
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if not (mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT):
		return
	var now: int = Time.get_ticks_msec()
	if now - _debug_tap_last_ms > _DEBUG_TAP_WINDOW_MS:
		_debug_tap_count = 0
	_debug_tap_last_ms = now
	_debug_tap_count += 1
	if _debug_tap_count >= _DEBUG_TAP_TARGET:
		_debug_tap_count = 0
		GameState.debug_unlocked = true
		_show_debug_unlock_toast()

func _track_debug_unlock_sequence(ev: InputEventKey) -> void:
	if GameState.debug_unlocked:
		return
	# 키 라벨 가져오기 · 알파벳만 인정. unicode가 0이면 keycode로 폴백.
	var ch_int: int = ev.unicode
	if ch_int == 0:
		ch_int = ev.keycode
	if ch_int < 0x20 or ch_int > 0x7E:
		return
	var ch: String = String.chr(ch_int).to_lower()
	if ch.length() != 1:
		return
	_debug_input_buffer += ch
	if _debug_input_buffer.length() > _DEBUG_CODE.length():
		_debug_input_buffer = _debug_input_buffer.substr(_debug_input_buffer.length() - _DEBUG_CODE.length())
	if _debug_input_buffer == _DEBUG_CODE:
		GameState.debug_unlocked = true
		_show_debug_unlock_toast()

func _show_debug_unlock_toast() -> void:
	_toast("설정에 디버그 탭이 열렸습니다.", UiKit.VEIL, 2.4)

# ── 버튼이 하는 일 ────────────────────────────────────────

func _on_start_pressed() -> void:
	# 진행 중 저장이 있으면 새 게임이 그걸 덮어쓴다고 먼저 경고(사용자 제안). 없으면 바로 난이도를 고른다.
	if GameState.has_run():
		_set_state(STATE_NEWGAME_CONFIRM)
	else:
		_set_state(STATE_LEVEL)

func _on_continue_pressed() -> void:
	# 이어하기. 저장된 런을 GameState에 복원하고 루트 선택(스테이지 사이)으로 복귀. 내려놓은 판이 있으면 멈춘 방으로 간다.
	var to: String = GameState.continue_run()
	if to != "":
		SceneRouter.go(get_tree(), to)

func _on_reentry_pressed() -> void:
	# 기록 재진입(팔림프세스트) · 막 경계 선택 오버레이. 선택 시 오버레이가 직접 씬 전환.
	if _reentry == null or not is_instance_valid(_reentry):
		_reentry = ReentryOverlay.show(self)

# 새 게임을 시작한다. 고른 문이 열리고, 그 빛이 화면을 덮은 뒤에 넘어간다. 이전 진행 저장(run.cfg)은 여기서 지운다.
func _start(want_tutorial: bool) -> void:
	if _leaving:
		return
	_leaving = true
	GameState.level = _level
	GameState.level_last = _level
	GameState.save_settings()
	GameState.clear_run()
	art.open_door(0 if want_tutorial else 1)
	art.light_door(0 if want_tutorial else 1)
	var tw: Tween = create_tween()
	tw.tween_property(buttons_box, "modulate:a", 0.0, 0.10)
	tw.tween_interval(0.16)
	tw.tween_property(self, "modulate", Color.BLACK, 0.22)
	await tw.finished
	if want_tutorial:
		SceneRouter.go(get_tree(), SceneRouter.TUTORIAL)
	else:
		# 튜토리얼은 끝날 때 부른다. 건너뛰면 여기서 불러야 첫 막에서 쓰러졌을 때 되돌아갈 기준이 선다.
		GameState.start_main_game()
		SceneRouter.go(get_tree(), SceneRouter.BRIEFING)

func _on_back_pressed() -> void:
	if _leaving:
		return
	match state:
		STATE_DOORS:
			_set_state(STATE_LEVEL)
		STATE_LEVEL:
			_set_state(STATE_MAIN)
		STATE_NEWGAME_CONFIRM:
			_set_state(STATE_MAIN)
		STATE_LANGUAGE:
			_set_state(STATE_MAIN)

func _on_settings_pressed() -> void:
	if settings_overlay != null:
		return
	var packed := load(SceneRouter.SETTINGS) as PackedScene
	if packed == null:
		return
	settings_overlay = packed.instantiate()
	add_child(settings_overlay)
	if settings_overlay.has_signal("closed"):
		settings_overlay.closed.connect(_on_settings_closed)

func _on_settings_closed() -> void:
	if settings_overlay != null:
		settings_overlay.queue_free()
		settings_overlay = null
	# 설정 닫힌 뒤 포커스가 사라져 키/패드 입력이 먹히지 않던 버그. 첫 버튼에 다시 포커스.
	if is_instance_valid(_first):
		UiKit.focus_soon(_first)

# 설정의 언어 줄에서 온다.
func open_language() -> void:
	_on_settings_closed()
	_set_state(STATE_LANGUAGE)

func _on_feedback_pressed() -> void:
	GameState.open_feedback()

# 검증 갤러리(개발용) · 세션이 관리하는 QA 큐 아티팩트. URL이 바뀌면 여기와
# 메모리 verify-gallery-routine을 함께 갱신한다.
const VERIFY_GALLERY_URL: String = "https://claude.ai/code/artifact/54f220b5-974e-404e-b270-98750e6b69d4"

func _on_verify_gallery_pressed() -> void:
	GameState.open_page(VERIFY_GALLERY_URL)

func _on_quit_pressed() -> void:
	get_tree().quit()
