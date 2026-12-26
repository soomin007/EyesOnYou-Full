extends Control

# 메인 메뉴. 키보드, 마우스, 패드, 터치가 모두 같은 흐름을 탄다.
#   STATE_MAIN  : 게임 시작 / 이어하기 / 기록 재진입 / 설정 ...
#   STATE_MODE  : 일반 모드와 스토리 모드의 문. 문마다 "튜토리얼부터"와 "바로 시작"이 있어 한 번만 누르면 시작한다 / 뒤로
#   STATE_LANGUAGE : 언어 고르기. 말을 바꾸면 화면을 처음부터 다시 짜야 하므로 여기에서만 바꾼다.
# 단계가 바뀔 때마다 page 를 비우고 다시 짠다. ESC와 패드 B는 한 단계 뒤로.
# 그림은 TitleArt 가 맡는다. 여기서는 그림 위에 글과 버튼을 놓고, 초점에 맞춰 등을 켜 달라고 할 뿐이다.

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
var settings_overlay: Control = null
var _reentry: CanvasLayer = null    # 열려 있는 기록 재진입 창
var state: int = STATE_MAIN
var _mode_names: Array = []           # 문 아래에 적힌 이름 둘. 고른 쪽만 밝다
var _leaving: bool = false            # 시작을 눌러 문이 열린 뒤
var _patch_title: Label = null
var _patch_date: Label = null
var _patch_body: VBoxContainer = null
var _patch_scroll: ScrollContainer = null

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
	# 웹 개인 플레이. 도감(seen_enemies)과 본 엔딩은 누적 영속. 부스 가정의 "매 진입=새 세션" 도감 리셋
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

func _item(body: String, kind: int, size_px: int, h: float, act: Callable) -> Button:
	var b: Button = UiKit.button(body, kind, size_px)
	b.custom_minimum_size.y = h
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(act)
	return b

func _key(body: String, kind: int, act: Callable) -> Button:
	var b: Button = UiKit.button(body, kind)
	b.custom_minimum_size.y = maxf(52.0, UiKit.touch())
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(act)
	return b

# 첫 화면. 게임으로 들어가는 것은 크게 한 줄씩, 나머지는 두 줄로 모은다.
func _build_main() -> void:
	var tight: bool = _tight()
	var sub: Label = UiKit.label("VEIL과 함께하는 침투 작전", UiKit.read_size(tight), Color(0.84, 0.86, 0.88))
	_place(sub, 68.0, 268.0 if not tight else 265.0)
	var lead: int = UiKit.HEAD if not tight else UiKit.BODY
	var h: float = maxf(52.0, UiKit.touch())
	var low: float = UiKit.touch()
	var fs: int = UiKit.read_size(tight)
	var col: VBoxContainer = UiKit.column(0)
	_place(col, MENU_X, 324.0 if not tight else 310.0, _menu_w())
	var big: Array = []
	var small: Array = []
	big.append(_item("게임 시작", UiKit.QUIET, lead, h, _on_start_pressed))
	# 이어하기. 저장된 진행(run.cfg)이나 연습장에 가느라 내려놓은 판이 있을 때만. 웹에서 닫았다 와도 스테이지 사이부터 재개.
	if GameState.has_run():
		big.append(_item("이어하기", UiKit.QUIET, lead, h, _on_continue_pressed))
	# 기록 재진입(팔림프세스트). 한 번이라도 끝까지 간 다음부터 보인다. 스토리 모드만 마친 사람에게는 막의 기록이 없지만, 본 결말의 표가 이 속에 있다.
	if GameState.playthrough_count >= 1 and (GameState.has_any_confirmed_snapshot() or not GameState.endings_seen.is_empty()):
		big.append(_item("기록 재진입", UiKit.QUIET, lead, h, _on_reentry_pressed))
	small.append(_item("설정", UiKit.QUIET, fs, low, _on_settings_pressed))
	if _has_news():
		small.append(_item("업데이트 내역", UiKit.QUIET, fs, low, _set_state.bind(STATE_PATCHNOTES)))
	small.append(_item("피드백 보내기", UiKit.QUIET, fs, low, _on_feedback_pressed))
	if Loc.ready_langs().size() > 1:
		small.append(_item("언어 (Language)", UiKit.QUIET, fs, low, _set_state.bind(STATE_LANGUAGE)))
	# 검증 갤러리(개발용, 2026-08-23 사용자 요청). 실플레이 QA 큐 아티팩트로 바로 이동.
	# 디버그 빌드에서만 노출: 배포(release/웹 배포) 빌드에는 버튼 자체가 없다.
	# 개발용 "문서 열람"은 여기(메인 메뉴)가 아니라 설정 → 디버그 탭(SettingsDebugTab)에 있다.
	# 메뉴 버튼으로 냈다가 회수(2026-08-30 사용자 "메뉴 8개는 난잡, 디버그 탭에 넣으라 했다").
	if OS.is_debug_build():
		small.append(_item("검증 갤러리", UiKit.QUIET, fs, low, _on_verify_gallery_pressed))
	# 웹(브라우저)에선 get_tree().quit()이 탭을 못 닫고 페이지만 멈춤(브라우저 보안: 스크립트가
	# 사용자가 직접 연 탭을 못 닫음). 그래서 종료 버튼을 숨긴다(탭은 사용자가 닫음). 데스크톱만 종료 제공.
	if not OS.has_feature("web"):
		small.append(_item("게임 종료", UiKit.QUIET, fs, low, _on_quit_pressed))
	# 폰에서는 이어하기와 기록 재진입을 한 줄에 나란히 두어 누르는 높이를 지킨다.
	var pair: bool = tight and big.size() == 3
	if tight:
		var rows: int = (2 if pair else big.size()) + int(ceil(small.size() * 0.5))
		var fit_h: float = clampf((size.y - col.position.y - 14.0) / rows, UiKit.TOUCH, UiKit.touch())
		for b in big + small:
			(b as Button).custom_minimum_size.y = fit_h
	if pair:
		col.add_child(big[0])
		var two: HBoxContainer = UiKit.row(0)
		col.add_child(two)
		two.add_child(big[1])
		two.add_child(big[2])
	else:
		for b in big:
			col.add_child(b)
	col.add_child(UiKit.gap(7.0 if not tight else 3.0))
	var rule: ColorRect = UiKit.divider(Color(0.52, 0.56, 0.60, 0.36))
	col.add_child(rule)
	col.add_child(UiKit.gap(7.0 if not tight else 3.0))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(grid)
	for b in small:
		grid.add_child(b)
	_first = big[0]
	_wire_main_focus(big, small, pair)
	_build_hint()
	_build_news()

# 큰 항목은 위아래로, 작은 항목은 두 칸이라 좌우로도 옮겨 간다. 맨 위와 맨 아래는 서로 이어진다.
func _wire_main_focus(big: Array, small: Array, pair: bool) -> void:
	var rows: Array = []
	if pair:
		rows = [[big[0], big[0]], [big[1], big[2]]]
	else:
		for b in big:
			rows.append([b, b])
	for k in range(0, small.size(), 2):
		rows.append([small[k], small[mini(k + 1, small.size() - 1)]])
	for r in rows.size():
		for c in 2:
			var b: Button = rows[r][c]
			var up: Button = rows[(r + rows.size() - 1) % rows.size()][c]
			var down: Button = rows[(r + 1) % rows.size()][c]
			b.focus_neighbor_top = b.get_path_to(up)
			b.focus_neighbor_bottom = b.get_path_to(down)
			b.focus_neighbor_left = b.get_path_to(rows[r][0] as Button)
			b.focus_neighbor_right = b.get_path_to(rows[r][1] as Button)

func _build_hint() -> void:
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
			_f11_hint.position = bar.position - Vector2(0.0, 28.0)
			buttons_box.add_child(_f11_hint)
		else:
			bar.add_child(_f11_hint)

# 업데이트 내역은 한국어로만 쓴다. 다른 말로 하는 사람에게는 읽지 못할 글을 내놓지 않는다.
func _has_news() -> bool:
	return Loc.lang == "ko" and not GameInfo.PATCH_NOTES.is_empty()

# 오른쪽 아래 새 소식 한 줄. 전체 내용은 업데이트 내역에서 편다.
func _build_news() -> void:
	var patch: Dictionary = GameInfo.latest_patch()
	if patch.is_empty() or not _has_news():
		return
	var v: VBoxContainer = UiKit.column(2)
	var head: HBoxContainer = UiKit.row(UiKit.S2)
	head.add_child(UiKit.label("최근 업데이트", UiKit.NOTE, UiKit.SOFT))
	head.add_child(UiKit.label(str(patch.get("date", "")), UiKit.NOTE, UiKit.SOFT))
	v.add_child(head)
	var x: float = art.to_ui(Vector2(924.0, 0.0)).x
	v.add_child(UiKit.para(UiKit.plain(str(patch.get("title", ""))), UiKit.read_size(_tight()), UiKit.TEXT, size.x - x - 16.0))
	buttons_box.add_child(v)
	v.position = Vector2(x, art.to_ui(Vector2(0.0, 634.0 if not _tight() else 612.0)).y)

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
	var rows: int = int(ceil((langs.size() + 1) * 0.5))
	var h: float = clampf((size.y - grid.position.y - 14.0) / rows, UiKit.TOUCH, maxf(52.0, UiKit.touch()))
	var list: Array = []
	for l in langs:
		var code: String = str((l as Array)[0])
		var b: Button = _item(str((l as Array)[1]), UiKit.QUIET, UiKit.read_size(tight), h, _on_language_picked.bind(code))
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		Loc.lend_font(b, code)
		if code == Loc.lang:
			_first = b
			for k in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
				b.add_theme_color_override(k, UiKit.VEIL)
		list.append(b)
		grid.add_child(b)
	var back: Button = _item("뒤로", UiKit.QUIET, UiKit.read_size(tight), h, _set_state.bind(STATE_MAIN))
	list.append(back)
	grid.add_child(back)
	if _first == null:
		_first = list[0]
	_wire_main_focus([], list, false)
	_build_hint()

func _on_language_picked(code: String) -> void:
	GameState.language = code
	GameState.save_settings()
	Loc.use(code)
	_set_state(STATE_MAIN)

# 업데이트 내역. 왼쪽 목록에서 고르면 오른쪽 판에 펴진다.
func _build_patchnotes() -> void:
	var tight: bool = _tight()
	var x: float = art.to_ui(Vector2(48.0, 0.0)).x
	var list_w: float = 516.0 if not tight else 400.0
	var top: float = 74.0 if not tight else 46.0
	var foot: float = size.y - (28.0 if not tight else 14.0) - UiKit.touch()
	var sc: ScrollContainer = UiKit.scroll()
	sc.position = Vector2(x, top).round()
	sc.size = Vector2(list_w, floorf((foot - top - 14.0) / UiKit.touch()) * UiKit.touch())
	sc.follow_focus = true
	buttons_box.add_child(sc)
	var list: VBoxContainer = UiKit.column(0)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	var items: Array = []
	for i in GameInfo.PATCH_NOTES.size():
		var p: Dictionary = GameInfo.PATCH_NOTES[i]
		var b: Button = _item("%s   %s" % [str(p.get("date", "")), UiKit.plain(str(p.get("title", "")))], UiKit.QUIET, UiKit.read_size(tight), UiKit.touch(), func() -> void: pass)
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.clip_text = true
		b.focus_entered.connect(_fill_patch.bind(p))
		list.add_child(b)
		items.append(b)
	var back: Button = UiKit.button("뒤로", UiKit.NORMAL, UiKit.BODY, 120.0)
	back.position = Vector2(x, foot).round()
	back.pressed.connect(_on_back_pressed)
	buttons_box.add_child(back)
	items.append(back)
	UiKit.ring_focus(items)
	var px: float = x + list_w + 28.0
	var panel: PanelContainer = UiKit.panel(UiKit.S5, UiKit.S5)
	panel.position = Vector2(px, top).round()
	panel.size = Vector2(size.x - px - x, foot + UiKit.touch() - top)
	panel.custom_minimum_size = panel.size
	buttons_box.add_child(panel)
	var v: VBoxContainer = UiKit.column(UiKit.S2)
	panel.add_child(v)
	_patch_date = UiKit.label("", UiKit.BODY, UiKit.SOFT)
	_patch_title = UiKit.para("", UiKit.HEAD, UiKit.TEXT, 0.0, 1)
	v.add_child(_patch_title)
	v.add_child(_patch_date)
	v.add_child(UiKit.gap(4.0))
	v.add_child(UiKit.divider())
	v.add_child(UiKit.gap(4.0))
	_patch_scroll = UiKit.scroll()
	_patch_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_patch_scroll)
	_patch_body = UiKit.column(UiKit.S3)
	_patch_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_patch_scroll.add_child(_patch_body)
	if not GameInfo.PATCH_NOTES.is_empty():
		_fill_patch(GameInfo.PATCH_NOTES[0])
		_first = items[0]
	else:
		_first = back

func _fill_patch(patch: Dictionary) -> void:
	if _patch_body == null or not is_instance_valid(_patch_body):
		return
	for c in _patch_body.get_children():
		_patch_body.remove_child(c)
		c.queue_free()
	_patch_title.text = TextUtil.keep_all(UiKit.plain(str(patch.get("title", ""))))
	_patch_date.text = str(patch.get("date", ""))
	for item in patch.get("items", []):
		var r: HBoxContainer = UiKit.row(UiKit.S3)
		var m: UiMark = UiMark.of("dot", 9.0, UiKit.SOFT)
		m.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		m.custom_minimum_size.y = 22.0
		r.add_child(m)
		var l: Label = UiKit.para(UiKit.plain(str(item)), UiKit.read_size(_tight()), UiKit.TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(l)
		_patch_body.add_child(r)
	_patch_scroll.scroll_vertical = 0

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

func _refresh_hint() -> void:
	if _hint == null or not is_instance_valid(_hint):
		return
	_hint.text = GameState.hint("↑/↓ : 이동   ENTER : 선택", "D-Pad/스틱 : 이동   A : 선택")
	_hint.custom_minimum_size.x = _hint.natural_width()

func _process(delta: float) -> void:
	# F11 안내(데스크톱). 전체화면이 아닐 때만 노출(0.5s 폴링).
	if _f11_hint != null and is_instance_valid(_f11_hint):
		_f11_poll_t -= delta
		if _f11_poll_t <= 0.0:
			_f11_poll_t = 0.5
			_f11_hint.visible = not OrientationGuard.is_fullscreen_now()
	# 포커스 가드. 메뉴에서 포커스가 사라지면(예: snu 입력 중 's'(이동 매핑)가 포커스를 이탈시킴)
	# 첫 버튼으로 회수. 설정이나 재진입 창이 떠 있을 땐 그 창이 포커스를 가지므로 건드리지 않는다.
	if settings_overlay == null and not is_instance_valid(_reentry) and _first != null and is_instance_valid(_first) and _first.is_inside_tree():
		if get_viewport().gui_get_focus_owner() == null:
			_first.grab_focus()

# ── 입력 ──────────────────────────────────────────────────

func _unhandled_input(event: InputEvent) -> void:
	if settings_overlay != null:
		return
	# 업데이트 내역의 긴 글은 좌우 키로 밀어 읽는다(초점은 목록에 남는다).
	if state == STATE_PATCHNOTES and _patch_scroll != null and is_instance_valid(_patch_scroll):
		if event.is_action_pressed("ui_right", true) or event.is_action_pressed("ui_left", true):
			_patch_scroll.scroll_vertical += 90 if event.is_action_pressed("ui_right", true) else -90
			get_viewport().set_input_as_handled()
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
# 폰(키보드 없음)은 황금 3처치로 대신 열린다(StageRewards._reward_shiny_kill). 추적만 하고 입력은 소비 안 함.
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
