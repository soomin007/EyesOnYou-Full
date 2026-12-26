extends Node

# 모바일 웹 가로 유도/강제 + 터치 기기 감지 + 탭 진행 헬퍼 (autoload).
#
# 1) 세로(portrait)일 때 모든 화면 위에 "가로로 돌려주세요" 안내(layer 128).
# 2) 웹이면 첫 사용자 제스처에 fullscreen + screen.orientation.lock('landscape') 시도(안드로이드 자동 가로).
# 3) is_touch_device(): 모바일 웹에서 부정확한 DisplayServer.is_touchscreen_available() 대신
#    브라우저에 물어 폰과 태블릿을 가린다(Stage/Tutorial/Main 게이팅이 사용). 터치 화면이 달린 노트북은 컴퓨터로 친다.
# 4) is_tap(event): 키보드 없는 폰에서 오프닝·브리핑·엔딩 등 진행성 화면이 화면 탭을 진행 입력으로 받게.

const FONT_PATH: String = "res://assets/fonts/Pretendard-Regular.otf"
# 폰에선 메뉴/설정/브리핑 UI가 데스크톱 비율(1280×720) 그대로라 너무 작아 누르기 어렵다 → 확대.
# 인게임(stage 그룹)은 HUD 가독성 위해 살짝만(월드도 확대되나 10%라 밸런스 영향 미미). 값은 실측 조정.
const MENU_UI_SCALE: float = 1.4
const PLAY_UI_SCALE: float = 1.1

var _layer: CanvasLayer = null
var _card: Control = null
var _font: Font = null
var _portrait: bool = false
var _touch_cached: int = -1  # -1 미판정, 0 아님, 1 터치 기기
var _portrait_paused: bool = false  # 세로 전환으로 우리가 건 pause인지 · 우리 것만 해제

# 터치 기기 여부(캐시). is_touchscreen_available()은 모바일 웹에서 false를 흔히 반환하므로 웹은 브라우저에 직접 묻는다.
func is_touch_device() -> bool:
	if _touch_cached == -1:
		_touch_cached = 1 if _detect_touch() else 0
	return _touch_cached == 1

# 손가락을 셀 수 있는가, 으뜸 장치가 마우스인가, 무슨 브라우저인가.
const ASK_BROWSER: String = "[(('ontouchstart' in window)||((navigator.maxTouchPoints||0)>0))?1:0, (window.matchMedia&&matchMedia('(pointer: fine)').matches)?1:0, navigator.userAgent].join('|')"

func _detect_touch() -> bool:
	if OS.has_feature("web"):
		var said: Variant = JavaScriptBridge.eval(ASK_BROWSER, true)
		if said != null:
			var part: PackedStringArray = str(said).split("|", true, 2)
			return is_handheld(part[0] == "1", part[1] == "1", part[2])
	return DisplayServer.is_touchscreen_available()

# 터치 화면이 달린 노트북도 손가락을 셀 수 있다고 답한다. 그런 컴퓨터를 폰으로 치면 화면 단추가 뜨고, 글쇠를 알려 주는
# 표지와 마우스 사격이 모두 사라진다. 그래서 컴퓨터라면 으뜸 장치가 마우스인지까지 본다.
static func is_handheld(fingers: bool, mouse_first: bool, agent: String) -> bool:
	var computer: bool = agent.contains("Windows") or agent.contains("CrOS") or agent.contains("X11")
	return fingers and not (computer and mouse_first)

# 터치 기기를 세로로 들고 있는가. 화면 배율이 16:9 를 지키므로(project.godot aspect "keep") 보이는 크기는 세로로 들어도 가로다.
# 창의 크기로 본다. 컴퓨터의 세로로 긴 창은 위아래가 비어도 그대로 할 수 있으므로 치지 않는다.
func is_portrait() -> bool:
	var s: Vector2i = get_window().size
	return is_touch_device() and s.y > s.x

# 화면 탭(터치)을 "진행/확인" 입력으로 받기 위한 헬퍼 · 진행성 화면이 jump/ui_skip 조건 옆에 OR로 쓴다.
# ScreenTouch만 인정한다(emulate 마우스 중복 방지 + 데스크톱 마우스 클릭엔 영향 없음).
func is_tap(event: InputEvent) -> bool:
	return event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed

# 손가락으로 누르면 엔진이 마우스 클릭도 하나 만들어 보낸다. 탭과 클릭을 다 받는 화면이 이것까지 세면 한 번에 두 줄이 넘어간다.
func is_tap_echo(event: InputEvent) -> bool:
	return event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION

# 그리기 전용 Control · CanvasLayer는 _draw가 없어 자식 Control의 _draw에서 host._render를 부른다.
class _Card extends Control:
	var host: Object = null
	func _draw() -> void:
		if host != null and host.has_method("_render"):
			host.call("_render", self)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if ResourceLoader.exists(FONT_PATH):
		_font = load(FONT_PATH)
	if _font == null:
		_font = ThemeDB.fallback_font
	_layer = CanvasLayer.new()
	_layer.layer = 128  # 최상위 · 어떤 오버레이(일시정지·레벨업·연습장)보다도 위
	add_child(_layer)
	_card = _Card.new()
	_card.host = self
	_card.mouse_filter = Control.MOUSE_FILTER_STOP   # 안내에 가려 보이지 않는 버튼이 눌리지 않게
	_layer.add_child(_card)
	_refresh()
	get_viewport().size_changed.connect(_refresh)

func _refresh() -> void:
	_portrait = is_portrait()
	if _card != null:
		_card.position = Vector2.ZERO
		_card.size = get_viewport().get_visible_rect().size
		_card.visible = _portrait
		_card.queue_redraw()
	_update_portrait_pause()

# 세로(portrait)로 돌리면 인게임을 자동 일시정지 · 안내 카드 뒤에서 플레이어가 피격/추락하지 않게.
# stage(게임플레이)에서만. 우리가 건 pause(_portrait_paused)만 가로 복귀 시 해제해 사용자의
# 일시정지 메뉴(직접 연 pause)는 건드리지 않는다.
func _update_portrait_pause() -> void:
	if not is_touch_device():
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var in_stage: bool = tree.get_first_node_in_group("stage") != null
	if _portrait and in_stage:
		if not tree.paused:
			tree.paused = true
			_portrait_paused = true
	elif _portrait_paused:
		tree.paused = false
		_portrait_paused = false

# 터치 기기에서 메뉴 UI를 확대(인게임은 1.0). 씬 전환마다 반영되게 매 프레임 목표값을 맞춘다.
func _process(_delta: float) -> void:
	if not is_touch_device():
		return
	# size_changed를 놓친 경우(일부 모바일 웹 방향 전환) 대비해 portrait 상태를 매 프레임 재동기화.
	if is_portrait() != _portrait:
		_refresh()
	# 씬 전환으로 stage 등장/이탈은 size_changed와 무관 → 매 프레임 pause 조건 재확인(상태 변화 시에만 동작).
	_update_portrait_pause()
	# 앞 장면이 떨어지고 새 장면이 아직 붙지 않은 사이에도 여기를 지난다. 그때 방이 없다고 메뉴의 배율로 되돌리면
	# SceneRouter 가 미리 맞춰 둔 것이 풀려서, 방의 첫 화면이 한 번 크게 그려진다.
	var play: bool = get_tree().get_first_node_in_group("stage") != null
	if play or get_tree().current_scene != null:
		fit(play)

# 화면의 배율을 이 장면에 맞춘다. 장면을 바꾸기 바로 앞에서도 부른다(SceneRouter). 매 프레임 맞추는 것만으로는 새 장면의 첫 화면이 앞 장면의 배율로
# 그려지고, 방에 들어서자마자 뜨는 첫 자막이 메뉴의 좁은 폭에 맞춰 접힌다.
func fit(play: bool) -> void:
	if not is_touch_device():
		return
	var target: float = PLAY_UI_SCALE if play else MENU_UI_SCALE
	var win: Window = get_window()
	if win != null and not is_equal_approx(win.content_scale_factor, target):
		# 여기서 뷰포트의 size_changed 가 나간다. 장면이 바뀌는 사이라 앞 장면은 트리에서 떨어졌어도 아직 듣고 있다.
		# 그 신호를 듣는 함수는 is_inside_tree() 부터 본다.
		win.content_scale_factor = target

func _input(event: InputEvent) -> void:
	# F11 = 전체화면 토글(데스크톱, 사용자 2026-08-13). 메인 화면 버튼과 안 겹치는 표준 키.
	# 브라우저에서도 키다운이 제스처 핸들러라 fullscreen 요청이 허용된다.
	if event is InputEventKey:
		var fk := event as InputEventKey
		if fk.pressed and not fk.echo and (fk.keycode == KEY_F11 or fk.physical_keycode == KEY_F11):
			_toggle_fullscreen()
			get_viewport().set_input_as_handled()
			return
	# 자동 전체화면(설정 auto_fullscreen). 브라우저는 사용자 제스처 핸들러 안에서만 fullscreen/orientation
	# lock을 허용하므로 입력(터치/클릭/키 누름) 이벤트에서 시도한다. 1회성이 아니라 "전체화면이 아니면
	# 매 입력마다 재시도" → 사용자가 전체화면을 빠져나가도 다음 입력에 다시 들어간다(otherside 방식).
	# 데스크톱(비터치)은 자동 재진입이 성가시다는 피드백(2026-08-13)으로 제외 · F11 수동 토글만.
	if not GameState.auto_fullscreen:
		return
	if not is_touch_device():
		return
	if not _is_gesture(event):
		return
	# ESC는 재진입 트리거에서 제외(2026-08-11) · "빠져나가려는" 키인데 여기서 다시 전체화면에
	# 넣으면 웹에서 ESC(브라우저 전체화면 해제)→ESC(일시정지)가 재진입과 겹쳐 성가시다.
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.keycode == KEY_ESCAPE or k.physical_keycode == KEY_ESCAPE:
			return
	# 일시정지/설정 등 메뉴가 열려 있는 동안(paused)에도 강제 재진입하지 않는다.
	var tree := get_tree()
	if tree != null and tree.paused:
		return
	_enter_fullscreen()

# 브라우저가 전체 화면을 허락하는 입력인가. 손가락은 댈 때가 아니라 뗄 때부터 허락한다. 댈 때 청하면 첫 두드림은 늘 거절되고,
# 앞서 두드린 지 5초가 지나면 그다음도 거절된다.
func _is_gesture(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		return not (event as InputEventScreenTouch).pressed
	if event is InputEventMouseButton:
		return (event as InputEventMouseButton).pressed and event.device != InputEvent.DEVICE_ID_EMULATION
	if event is InputEventKey:
		var k := event as InputEventKey
		return k.pressed and not k.echo
	return false

func _enter_fullscreen() -> void:
	if OS.has_feature("web"):
		_try_web_landscape()
		return
	# 네이티브 · 데스크톱 키보드까지 매 입력 전체화면은 과하니 터치 기기(모바일 네이티브)만.
	if not is_touch_device():
		return
	var mode: int = DisplayServer.window_get_mode()
	if mode != DisplayServer.WINDOW_MODE_FULLSCREEN and mode != DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

# 현재 전체화면인가 · 웹은 브라우저 fullscreen 요소, 네이티브는 창 모드로 판정(F11 힌트 노출용).
func is_fullscreen_now() -> bool:
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval(
			"!!(document.fullscreenElement || document.webkitFullscreenElement)", true))
	var mode: int = DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN

# F11 토글 · 웹은 브라우저 전체화면 요청/해제, 네이티브는 창 모드 전환(+설정 동기화).
func _toggle_fullscreen() -> void:
	if OS.has_feature("web"):
		set_web_fullscreen(not is_fullscreen_now())
		return
	var mode: int = DisplayServer.window_get_mode()
	var now_fs: bool = mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if now_fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
	GameState.fullscreen = not now_fs
	GameState.save_settings()

# 웹의 전체 화면. F11 과 설정의 스위치가 함께 쓴다. 엔진의 window_set_mode 는 문서가 아니라 canvas 를 전체 화면으로 만들어서,
# F11 로 들어간 위에 겹치면 끌 때 하나만 꺼지고 전체 화면이 그대로 남는다.
func set_web_fullscreen(on: bool) -> void:
	if on:
		_try_web_landscape()
	elif is_fullscreen_now():
		JavaScriptBridge.eval("try{ if(document.exitFullscreen) document.exitFullscreen(); else if(document.webkitExitFullscreen) document.webkitExitFullscreen(); }catch(e){}", true)

func _try_web_landscape() -> void:
	if not OS.has_feature("web"):
		return
	# documentElement를 풀스크린으로 만든 뒤 가로로 잠근다(canvas 요소 선택 실패를 피함).
	# 이미 전체화면이면 즉시 반환(재요청으로 인한 깜빡임/에러 방지) → 매 입력 호출돼도 무해.
	# 실패(iOS Safari 등 orientation.lock 미지원)는 조용히 무시 · 세로 안내로 폴백.
	var js: String = """
	(function(){
	  if (document.fullscreenElement || document.webkitFullscreenElement) { return; }
	  var lock = function(){
	    try { if (screen.orientation && screen.orientation.lock) { screen.orientation.lock('landscape').catch(function(){}); } } catch(e){}
	  };
	  try {
	    var el = document.documentElement;
	    var req = el.requestFullscreen || el.webkitRequestFullscreen || el.mozRequestFullScreen;
	    if (req) {
	      var p = req.call(el);
	      if (p && p.then) { p.then(lock).catch(lock); } else { lock(); }
	    } else { lock(); }
	  } catch(e) { lock(); }
	})();
	"""
	JavaScriptBridge.eval(js, true)

func _render(card: Control) -> void:
	var vs: Vector2 = card.size
	card.draw_rect(Rect2(Vector2.ZERO, vs), Color(0.03, 0.04, 0.05, 0.98))
	if _font == null:
		return
	# 세로로 든 전화기와 가로로 눕힌 전화기. 글을 못 읽어도 뜻이 통한다.
	var c := Vector2(vs.x * 0.5, vs.y * 0.5 - 130.0)
	var ink := Color(0.902, 0.922, 0.949)
	var dim := Color(0.604, 0.651, 0.710, 0.55)
	_phone(card, c + Vector2(-86.0, 0.0), Vector2(56.0, 104.0), dim)
	_phone(card, c + Vector2(72.0, 24.0), Vector2(104.0, 56.0), ink)
	card.draw_arc(c + Vector2(-46.0, 24.0), 62.0, -PI * 0.46, -PI * 0.10, 24, ink, 4.25, true)
	var tip: Vector2 = c + Vector2(-46.0, 24.0) + Vector2.from_angle(-PI * 0.10) * 62.0
	card.draw_colored_polygon(PackedVector2Array([tip + Vector2(6.0, 13.0), tip + Vector2(-10.0, -1.0), tip + Vector2(9.0, -5.0)]), ink)
	var msg: String = Loc.t("기기를 가로로 돌려 주세요")
	var y: float = vs.y * 0.5 + 24.0
	card.draw_string(_font, Vector2(0.0, y), msg, HORIZONTAL_ALIGNMENT_CENTER, vs.x, _fit_size(msg, 40, vs.x - 48.0), ink)
	var sub: String = Loc.t("화면 회전 잠금이 켜져 있으면 꺼 주세요")
	card.draw_string(_font, Vector2(0.0, y + 46.0), sub, HORIZONTAL_ALIGNMENT_CENTER, vs.x, _fit_size(sub, 24, vs.x - 48.0), Color(0.604, 0.651, 0.710))

func _phone(card: Control, c: Vector2, s: Vector2, col: Color) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.075, 0.098, 0.133)
	box.border_color = col
	box.set_border_width_all(3)
	box.set_corner_radius_all(10)
	card.draw_style_box(box, Rect2(c - s * 0.5, s))
	var tall: bool = s.y > s.x
	card.draw_circle(c + (Vector2(0.0, s.y * 0.5 - 10.0) if tall else Vector2(s.x * 0.5 - 10.0, 0.0)), 2.6, col, true, -1.0, true)

# 세로로 든 화면은 폭이 좁다. 글이 넘치면 크기를 줄인다.
func _fit_size(body: String, want: int, room: float) -> int:
	var w: float = _font.get_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, -1, want).x
	return want if w <= room else int(float(want) * room / w)
