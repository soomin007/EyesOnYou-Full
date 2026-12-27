extends Control

# 메인 메뉴. 키보드, 마우스, 패드, 터치가 모두 같은 흐름을 탄다.
#   STATE_MAIN  : 게임 시작 / 이어하기 / 기록 재진입 / 설정 ...
#   STATE_MODE  : 일반 모드와 스토리 모드의 문. 문마다 "튜토리얼부터"와 "바로 시작"이 있어 한 번만 누르면 시작한다 / 뒤로
#   STATE_LANGUAGE : 언어 고르기. 말을 바꾸면 화면을 처음부터 다시 짜야 하므로 여기에서만 바꾼다.
# 단계가 바뀔 때마다 page 를 비우고 다시 짠다. ESC와 패드 B는 한 단계 뒤로.
# 그림은 TitleArt 가 맡는다. 여기서는 그림 위에 글과 버튼을 놓고, 초점에 맞춰 등을 켜 달라고 할 뿐이다.
#
# 첫 화면의 글은 모두 제목을 칠한 벽에 적혀 있다(_word). 상자를 두르지 않고, 고른 글은 손전등이 비춘다. 저장고와 요원이 있는
# 오른쪽 그림에는 글을 얹지 않는다. 전에는 벽에 쇠 단추를 하나 박고 나머지는 글 여섯 개를 두 칸으로 흩어 놓았고, 요원의 발밑에는
# 누를 수도 없는 새 소식이 두 줄로 놓여 있었다(2026-12-27 사용자 지적).

enum { STATE_MAIN, STATE_MODE, STATE_NEWGAME_CONFIRM, STATE_PATCHNOTES, STATE_LANGUAGE }

const MENU_X: float = 52.0            # 메뉴의 왼쪽과 오른쪽 끝(그림 좌표). 제목을 칠한 벽 안에 머문다.
const MENU_END: float = 426.0

var art: TitleArt = null
var buttons_box: Control = null       # 지금 단계의 글과 버튼이 모두 들어 있는 판(검사 하니스도 이 이름으로 찾는다)
var _first: Button = null             # 초점을 잃었을 때 돌아갈 버튼
# F11 전체화면 안내(데스크톱 전용, 전체화면 아닐 때만). _process가 0.5s 폴링으로 노출 갱신.
var _f11_hint: UiHint = null
var _f11_poll_t: float = 0.0
var _hint: UiHint = null
var _hint_up: float = 0.0   # 글쇠 안내가 두 줄이 되면서 차지한 높이
var _hint_room: float = INF   # 한 줄에 함께 들어갈 수 있는 넓이. 전체 화면 안내가 윗줄에 따로 있으면 재지 않는다
var settings_overlay: Control = null
var _reentry: CanvasLayer = null    # 열려 있는 기록 재진입 창
var state: int = STATE_MAIN
var _mode_names: Array = []           # 문 아래에 적힌 이름 둘. 고른 쪽만 밝다
var _leaving: bool = false            # 시작을 눌러 문이 열린 뒤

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
	# 웹 개인 플레이. 본 적(seen_enemies)과 본 엔딩은 누적 영속. 부스 가정의 "매 진입=새 세션" 리셋
	# 제거(2026-06-23 방향 전환). 진행 이어하기는 별도 run.cfg가 담당(reset과 무관).
	GameState.save_settings()
	GameState.input_kind_changed.connect(_on_input_kind_changed)
	# 메인 테마(Glass Protocol)  타이틀/모드 선택/튜토리얼까지 동일 트랙 유지.
	BgmPlayer.play("main_theme")
	StageLoader.begin(get_tree())
	art = TitleArt.new(GameState.playthrough_count >= 1)
	add_child(art)
	buttons_box = _page()
	add_child(buttons_box)
	art.refit.connect(_rebuild)
	_set_state(STATE_MAIN)
	# 폰(키보드 없음)용 디버그 잠금 해제. 좌상단 숨은 영역 연속 탭. _set_state 뒤에 추가해 최상위(입력 우선).
	_build_debug_hotzone()
	if EndingBook.back:
		EndingBook.back = false
		EndingBook.show(self)

# ── 단계 ──────────────────────────────────────────────────

func _set_state(new_state: int) -> void:
	state = new_state
	match state:
		STATE_MODE:
			art.walk_to(TitleArt.DOORS_AT)
		STATE_PATCHNOTES:
			art.walk_to(TitleArt.BOARD_AT)
		_:
			art.walk_to(TitleArt.HOME)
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
	_hint = null
	_f11_hint = null
	_mode_names.clear()
	match state:
		STATE_MAIN:
			_build_main()
		STATE_MODE:
			_build_mode()
		STATE_NEWGAME_CONFIRM:
			_build_confirm()
		STATE_PATCHNOTES:
			_build_patchnotes()
		STATE_LANGUAGE:
			_build_language()
	for b in _buttons_in(buttons_box, []):
		var btn: Button = b
		btn.focus_entered.connect(_on_focus_moved.bind(btn))
		UiKit.hover_focus(btn)
	if _first != null:
		UiKit.focus_soon(_first)
	SfxPlayer.wire_ui_buttons(buttons_box)
	UiKit.enter(buttons_box, 0.10 if state == STATE_MODE else 0.0)

# 폰은 메뉴 배율이 1.4 라 배치 높이가 514 로 준다. 그때는 간격과 글자를 한 단계 줄인다.
func _tight() -> bool:
	return size.y < 600.0

func _menu_w() -> float:
	return (art.to_ui(Vector2(MENU_END, 0.0)) - art.to_ui(Vector2(MENU_X, 0.0))).x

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

const PAINT: Color = Color(0.76, 0.74, 0.70)      # 벽에 적힌 글. 제목과 같은 칠인데 등에서 멀어 어둡다
const LIT: Color = Color(1.0, 0.985, 0.95)        # 손전등이 비춘 글

# 벽에 적힌 글 한 줄. 고르면 밝아지면서 오른쪽으로 step 만큼 나온다. 색을 못 가려도 자리로 알 수 있다.
func _word(body: String, size_px: int, h: float, act: Callable, step: float = 8.0, left: float = 16.0, right: float = 16.0) -> Button:
	var b: Button = UiKit.hotspot()
	var box := StyleBoxEmpty.new()
	box.content_margin_left = left
	box.content_margin_right = right
	for st in ["normal", "hover", "focus", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(st, box)
	b.text = body
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = h
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_override("font", UiKit.font(1))
	b.add_theme_font_size_override("font_size", size_px)
	b.add_theme_color_override("font_color", PAINT)
	for k in ["font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, LIT)
	b.set_meta("word", left)
	b.pressed.connect(act)
	if step > 0.0:
		for e in [[b.focus_entered, left + step], [b.focus_exited, left]]:
			(e[0] as Signal).connect(_slide_word.bind(b, box, float(e[1])))
	return b

func _slide_word(b: Button, box: StyleBoxEmpty, to: float) -> void:
	if b.is_inside_tree():
		b.create_tween().tween_property(box, "content_margin_left", to, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)

# 손전등이 비출 네모. 줄의 넓이가 아니라 글이 차지한 넓이다. 벽에 적힌 글을 고른 것이 아니면 넓이가 0 이다.
func _word_rect() -> Rect2:
	var b: Button = get_viewport().gui_get_focus_owner() as Button
	if settings_overlay != null or b == null or not b.has_meta("word") or not is_ancestor_of(b):
		return Rect2()
	var w: float = b.get_theme_font("font").get_string_size(b.atr(b.text), HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
	return Rect2(b.global_position + Vector2(float(b.get_meta("word")), 0.0), Vector2(w, b.size.y))

# 첫 화면. 게임으로 들어가는 것과 설정이 한 줄씩 내려가고, 가끔 쓰는 것은 맨 아래 한 줄에 작게 모인다.
# 하던 판이 있으면 이어하기가 맨 위에 서고 처음부터 골라져 있다.
func _build_main() -> void:
	var tight: bool = _tight()
	var sub: Label = UiKit.label("VEIL과 함께하는 침투 작전", UiKit.read_size(tight), Color(0.84, 0.86, 0.88))
	_place(sub, 68.0, 268.0 if not tight else 265.0)
	var plan: Array = []
	# 저장된 진행(run.cfg)이나 연습장에 가느라 내려놓은 판이 있을 때만. 웹에서 닫았다 와도 스테이지 사이부터 재개.
	if GameState.has_run():
		plan.append(["이어하기", _on_continue_pressed])
		plan.append(["새로 시작", _on_start_pressed])
	else:
		plan.append(["게임 시작", _on_start_pressed])
	# 기록 재진입(팔림프세스트). 한 번이라도 끝까지 간 다음부터 보인다. 스토리 모드만 마친 사람에게는 막의 기록이 없지만, 본 결말의 표가 이 속에 있다.
	if GameState.playthrough_count >= 1 and (GameState.has_any_confirmed_snapshot() or not GameState.endings_seen.is_empty()):
		plan.append(["기록 재진입", _on_reentry_pressed])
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
	if _has_news():
		more.append(["업데이트 내역", _set_state.bind(STATE_PATCHNOTES)])
	more.append(["피드백 보내기", _on_feedback_pressed])
	if Loc.ready_langs().size() > 1:
		more.append(["언어 (Language)", _set_state.bind(STATE_LANGUAGE)])

	_build_hint()
	var col: VBoxContainer = UiKit.column(0)
	_place(col, MENU_X, 324.0 if not tight else 306.0, _menu_w())
	# 손가락으로 누르는 기기에는 글쇠 안내가 없으므로 그 자리까지 내려온다. 글쇠 안내가 두 줄이 되는 언어에서는 한 줄만큼 올라간다.
	var foot: float = size.y - (UiKit.touch() + (10.0 if OrientationGuard.is_touch_device() else 56.0 + _hint_up))
	var h: float = clampf((foot - col.position.y - 6.0) / plan.size(), 44.0, maxf(52.0, UiKit.touch()))
	var rows: Array = []
	for e in plan:
		var b: Button = _word(str(e[0]), UiKit.HEAD if not tight else UiKit.BODY, h, e[1])
		col.add_child(b)
		rows.append([b])
	var links: HBoxContainer = UiKit.row(0)
	links.position = Vector2(col.position.x, foot).round()
	buttons_box.add_child(links)
	var small: Array = []
	for e in more:
		var b: Button = _word(str(e[0]), UiKit.NOTE + 1 if not tight else UiKit.NOTE, UiKit.touch(), e[1], 0.0, 16.0 if small.is_empty() else 11.0, 11.0)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		links.add_child(b)
		small.append(b)
		if str(e[0]) == "업데이트 내역" and GameState.news_waiting():
			_mark_new(b)
	rows.append(small)
	_first = rows[0][0]
	_wire_rows(rows)

# 아직 펴 보지 않은 업데이트가 있다는 작은 점. 글의 오른쪽 위에 붙는다.
func _mark_new(b: Button) -> void:
	var m: UiMark = UiMark.of("dot", 7.0, UiKit.VEIL)
	m.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	m.offset_left = -11.0
	m.offset_right = -4.0
	m.offset_top = -13.0
	m.offset_bottom = -6.0
	b.add_child(m)

# 초점이 옮겨 가는 길. rows 는 위에서 아래로 놓인 줄이고 줄마다 왼쪽부터 담는다. 위아래로는 이웃한 줄로, 좌우로는 같은 줄에서 옮겨 간다.
# 맨 위와 맨 아래는 서로 이어진다. 칸의 수가 다른 줄로 갈 때는 늘 첫 칸으로 간다. 전에는 한 칸짜리 줄에 이웃을 두 번 적어
# 나중에 적은 오른쪽 칸이 남는 바람에, 게임 시작에서 아래로 내리면 설정이 아니라 업데이트 내역으로 갔다.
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

func _build_hint() -> void:
	_hint_up = 0.0
	_hint_room = INF
	var bar: HBoxContainer = UiKit.row(22)
	bar.position = Vector2(art.to_ui(Vector2(68.0, 0.0)).x, size.y - 44.0)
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
		_f11_hint.visible = not OrientationGuard.is_fullscreen_now()
		# 낱말이 긴 언어에서는 한 줄에 다 넣으면 벽의 배관 위로 글자가 지나간다. 그때는 전체 화면 안내를 윗줄로 올린다.
		var room: float = art.to_ui(Vector2(436.0, 0.0)).x - bar.position.x
		if _hint.natural_width() + 22.0 + _f11_hint.natural_width() > room:
			_hint_up = 28.0
			_f11_hint.position = bar.position - Vector2(0.0, _hint_up)
			buttons_box.add_child(_f11_hint)
		else:
			_hint_room = room
			bar.add_child(_f11_hint)

# 전체 화면이 아닐 때만 보인다. 화면을 띄운 다음에 컨트롤러를 쥐면 앞의 안내가 길어지므로, 한 줄에 다 들어가지 않을 때도 감춘다.
func _f11_shows() -> bool:
	return not OrientationGuard.is_fullscreen_now() and _hint.natural_width() + 22.0 + _f11_hint.natural_width() <= _hint_room

# 업데이트 내역은 한국어로만 쓴다. 다른 말로 하는 사람에게는 읽지 못할 글을 내놓지 않는다.
func _has_news() -> bool:
	return Loc.lang == "ko" and not GameInfo.PATCH_NOTES.is_empty()

# 모드와 튜토리얼을 한 화면에서 묻는다. 전에는 모드를 고른 다음 화면에서 튜토리얼을 또 물었다. 처음 온 사람은 게임을
# 모르는 채로 두 번을 골라야 했으므로, 문마다 시작하는 길 둘을 나란히 두어 한 번만 누르면 시작하게 했다(2026-12-24).
# 문을 누르면 시작하지 않고 그쪽 문에 불이 켜지기만 한다. 폰에서는 그림부터 눌러 보는 사람이 많다.
func _build_mode() -> void:
	var tight: bool = _tight()
	var q: Label = UiKit.label("어느 모드로 시작할까요?", UiKit.DISPLAY if not tight else UiKit.HEAD, UiKit.TEXT, 1)
	_place(q, MENU_X + 14.0, 24.0 if not tight else 30.0)
	var texts: Array = [
		["일반 모드", "쓰러지면 그 막의 첫 스테이지로 돌아갑니다.", ["체력 3칸", Loc.t("스테이지 %d개") % GameState.stages_through_act3(), "보스전 3단계까지", "모든 종류의 적"], "normal"],
		["스토리 모드", "쓰러지지 않고 이야기를 끝까지 볼 수 있습니다.", ["체력이 줄지 않음", Loc.t("스테이지 %d개") % GameState.STORY_TOTAL_STAGES, "보스전 1단계만", "드론 없음"], "story"],
	]
	var y: float = size.y - (26.0 if not tight else 8.0) - UiKit.touch()
	var pitch: float = (art.to_ui(Vector2(float(TitleArt.DOOR_X[1]), 0.0)) - art.to_ui(Vector2(float(TitleArt.DOOR_X[0]), 0.0))).x
	var wide: float = minf(pitch - 20.0, 400.0)
	var order: Array = []
	for k in 2:
		var t: Array = texts[k]
		var top: Vector2 = art.to_ui(Vector2(float(TitleArt.DOOR_X[k]), 132.0))
		var keys: Array = _start_keys(k == 1, str(t[3]), Rect2(top.x - wide * 0.5, y, wide, UiKit.touch()))
		order.append_array(keys)
		var door: Button = UiKit.hotspot()
		door.focus_mode = Control.FOCUS_NONE
		door.position = Vector2(top.x - wide * 0.5, top.y).round()
		door.size = Vector2(wide, y - top.y - 6.0)
		for ev in [door.pressed, door.mouse_entered]:
			(ev as Signal).connect(_on_door_touched.bind(keys))
		buttons_box.add_child(door)
		var v: VBoxContainer = UiKit.column(UiKit.S2 if not tight else 3)
		v.position = Vector2(0.0, art.to_ui(Vector2(0.0, TitleArt.STREET_Y + (38.0 if not tight else 22.0))).y - door.position.y)
		v.size.x = wide
		door.add_child(v)
		var name_l: Label = UiKit.label(str(t[0]), UiKit.HEAD if not tight else UiKit.BODY, UiKit.SOFT, 1)
		_mode_names.append(name_l)
		v.add_child(name_l)
		v.add_child(UiKit.label(str(t[1]), UiKit.read_size(tight), UiKit.TEXT))
		for f in (t[2] as Array):
			v.add_child(UiKit.label(str(f), UiKit.read_size(tight), UiKit.SOFT))
		for l in v.get_children():
			(l as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# 폰에서는 왼쪽 아래까지 첫째 문의 단추가 차지하므로 오른쪽 끝에 둔다.
	var back: Button = UiKit.button("뒤로", UiKit.NORMAL, UiKit.BODY, 120.0 if not tight else 104.0)
	back.pressed.connect(_on_back_pressed)
	back.focus_entered.connect(_on_mode_focused.bind("back"))
	buttons_box.add_child(back)
	if tight:
		back.position = Vector2(size.x - back.custom_minimum_size.x - 16.0, y).round()
		order.append(back)
	else:
		back.position = Vector2(art.to_ui(Vector2(MENU_X, 0.0)).x, y).round()
		order.push_front(back)
	UiKit.ring_focus(order, false)

# 한쪽 문에서 시작하는 단추 둘. 튜토리얼을 마친 적이 없으면 "튜토리얼부터"를, 있으면 "바로 시작"을 먼저 권한다.
func _start_keys(story: bool, which: String, at: Rect2) -> Array:
	var r: HBoxContainer = UiKit.row(UiKit.S3 if not _tight() else UiKit.S1)
	r.position = at.position.round()
	r.size = at.size
	buttons_box.add_child(r)
	var keys: Array = []
	for learn in [true, false]:
		var offer: bool = learn != GameState.tutorial_done
		var b: Button = UiKit.button("튜토리얼부터" if learn else "바로 시작", UiKit.STRONG if offer else UiKit.NORMAL, UiKit.BODY if not _tight() else UiKit.NOTE + 1)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 1.0
		b.pressed.connect(_start.bind(story, learn))
		b.focus_entered.connect(_on_mode_focused.bind(which))
		r.add_child(b)
		keys.append(b)
		if offer and not story:
			_first = b
	return keys

# 문에 손을 대면 그쪽 단추로 초점을 옮긴다. 이미 그쪽을 보고 있으면 그대로 둔다.
func _on_door_touched(keys: Array) -> void:
	for b in keys:
		if (b as Button).has_focus():
			return
	(keys[1 if GameState.tutorial_done else 0] as Button).grab_focus()

# 진행 저장 덮어쓰기 경고(사용자 제안). 실제 삭제는 _start 에서 하고 여기서는 안내와 확인만.
func _build_confirm() -> void:
	var v: VBoxContainer = UiKit.column(UiKit.S3)
	var w: float = _menu_w() - 14.0
	if UiKit.steel():
		# 벽에 볼트로 붙인 조작반. 글과 누름쇠 둘이 한 판에 있다.
		var box := PanelContainer.new()
		var plate: SteelBox = UiKit.console(26.0, 24.0 if not _tight() else 18.0) as SteelBox
		plate.wash = Color(1.0, 0.70, 0.40, 0.20)       # 제목을 비추는 갓등의 빛이 판의 윗변에 닿는다
		box.add_theme_stylebox_override("panel", plate)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		w = _menu_w() - 8.0
		_place(box, MENU_X - 8.0, 284.0 if not _tight() else 268.0, w)
		box.add_child(v)
		w -= 52.0
	else:
		_place(v, MENU_X + 14.0, 296.0 if not _tight() else 276.0, w)
	var fs: int = UiKit.read_size(_tight())
	v.add_child(UiKit.para(UiKit.break_sentence("하던 게임이 있습니다. 새로 시작하면 그 기록은 지워집니다.", fs, w), fs, Color(1.0, 0.82, 0.66), w))
	v.add_child(UiKit.gap(2.0))
	var again: Button = _key("새로 시작", UiKit.RISKY, _set_state.bind(STATE_MODE))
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
	var top: float = 296.0 if not tight else 270.0
	_place(grid, MENU_X, top, _menu_w())
	var langs: Array = Loc.ready_langs()
	var lines: int = int(ceil((langs.size() + 1) * 0.5))
	var h: float = clampf((size.y - grid.position.y - 14.0) / lines, UiKit.TOUCH, maxf(52.0, UiKit.touch()))
	var list: Array = []
	for l in langs:
		var code: String = str((l as Array)[0])
		var b: Button = _word(str((l as Array)[1]), UiKit.read_size(tight), h, _on_language_picked.bind(code), 6.0)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		Loc.lend_font(b, code)
		if code == Loc.lang:
			_first = b
			for k in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
				b.add_theme_color_override(k, UiKit.VEIL)
		list.append(b)
	list.append(_word("뒤로", UiKit.read_size(tight), h, _set_state.bind(STATE_MAIN), 6.0))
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

# 업데이트 내역. 한 장짜리 글이라 고를 것이 없고, 뒤로만 누를 수 있다. 읽어 내리는 일은 NewsPage 가 맡는다.
func _build_patchnotes() -> void:
	var tight: bool = _tight()
	var wide: float = minf(1000.0, size.x - 32.0)
	var x: float = roundf((size.x - wide) * 0.5)
	var top: float = 62.0 if not tight else 12.0
	var foot: float = size.y - (26.0 if not tight else 8.0) - UiKit.touch()
	var page := NewsPage.new(tight)
	page.position = Vector2(x, top)
	page.size = Vector2(wide, foot - top - (16.0 if not tight else 8.0))
	buttons_box.add_child(page)
	var back: Button = UiKit.button("뒤로", UiKit.NORMAL, UiKit.BODY, 120.0)
	back.position = Vector2(x, foot).round()
	back.pressed.connect(_on_back_pressed)
	buttons_box.add_child(back)
	UiKit.ring_focus([back])
	_first = back
	if not OrientationGuard.is_touch_device():
		var keys: UiHint = UiHint.two("↑/↓/W/S/휠 : 스크롤   SPACE/ENTER : 닫기", "D-Pad/스틱 : 스크롤   A : 닫기", 1.0, UiKit.NOTE)
		keys.position = Vector2(x + 200.0, foot + UiKit.touch() * 0.5 - 12.0).round()
		keys.size.x = wide - 200.0
		buttons_box.add_child(keys)
	GameState.read_news()

# ── 초점 ──────────────────────────────────────────────────

func _on_focus_moved(b: Button) -> void:
	if b.is_inside_tree():
		art.look_at_ui(b.global_position + b.size * 0.5)

func _on_mode_focused(which: String) -> void:
	var k: int = {"normal": 0, "story": 1}.get(which, -1)
	art.light_door(k)
	for i in _mode_names.size():
		(_mode_names[i] as Label).add_theme_color_override("font_color", UiKit.TEXT if i == k else UiKit.SOFT)

func _on_input_kind_changed(_kind: String) -> void:
	_refresh_hint()
	_f11_poll_t = 0.0

func _refresh_hint() -> void:
	if _hint == null or not is_instance_valid(_hint):
		return
	_hint.text = GameState.hint("↑/↓ : 이동   ENTER : 선택", "D-Pad/스틱 : 이동   A : 선택")
	_hint.custom_minimum_size.x = _hint.natural_width()

func _process(delta: float) -> void:
	art.torch_on(_word_rect(), delta)
	# F11 안내(데스크톱). 전체화면이 아닐 때만 노출(0.5s 폴링).
	if _f11_hint != null and is_instance_valid(_f11_hint):
		_f11_poll_t -= delta
		if _f11_poll_t <= 0.0:
			_f11_poll_t = 0.5
			_f11_hint.visible = _f11_shows()
	# 포커스 가드. 메뉴에서 포커스가 사라지면(예: snu 입력 중 's'(이동 매핑)가 포커스를 이탈시킴)
	# 첫 버튼으로 회수. 설정이나 재진입 창이 떠 있을 땐 그 창이 포커스를 가지므로 건드리지 않는다.
	if settings_overlay == null and not is_instance_valid(_reentry) and _first != null and is_instance_valid(_first) and _first.is_inside_tree():
		if get_viewport().gui_get_focus_owner() == null:
			_first.grab_focus()

# ── 입력 ──────────────────────────────────────────────────

func _unhandled_input(event: InputEvent) -> void:
	if settings_overlay != null:
		return
	# 한 단계 뒤로 · ESC, 패드 B (둘 다 ui_cancel에 매핑).
	if event.is_action_pressed("ui_cancel"):
		if state != STATE_MAIN:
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

# 이스터에그 · 코나미 코드(↑↑↓↓←→←→ B A)로 숨은 대체 색 잠금 해제(데스크톱 키보드).
# 누른 키를 지켜보기만 하고 먹지 않는다.
const _KONAMI: Array = [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT, KEY_B, KEY_A]
var _konami_idx: int = 0

func _track_konami(ev: InputEventKey) -> void:
	if GameState.alt_skin_unlocked:
		return
	if ev.keycode == int(_KONAMI[_konami_idx]):
		_konami_idx += 1
		if _konami_idx >= _KONAMI.size():
			_konami_idx = 0
			GameState.alt_skin_unlocked = true
			GameState.alt_skin_enabled = true
			GameState.save_settings()
			_show_skin_unlock_toast()
	else:
		# 틀리면 리셋(단, 방금 키가 첫 키와 같으면 진행도 1로 유지).
		_konami_idx = 1 if ev.keycode == int(_KONAMI[0]) else 0

func _show_skin_unlock_toast() -> void:
	_toast("숨은 장비 색이 열렸습니다. 다음 게임부터 적용됩니다.", UiKit.VEIL, 2.8)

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
	# 진행 중 저장이 있으면 새 게임이 그걸 덮어쓴다고 먼저 경고(사용자 제안). 없으면 바로 모드 선택.
	if GameState.has_run():
		_set_state(STATE_NEWGAME_CONFIRM)
	else:
		_set_state(STATE_MODE)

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
func _start(story: bool, want_tutorial: bool) -> void:
	if _leaving:
		return
	_leaving = true
	GameState.story_mode = story
	GameState.clear_run()
	art.open_door(1 if story else 0)
	art.light_door(1 if story else 0)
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
		STATE_MODE:
			_set_state(STATE_MAIN)
		STATE_NEWGAME_CONFIRM:
			_set_state(STATE_MAIN)
		STATE_PATCHNOTES, STATE_LANGUAGE:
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
