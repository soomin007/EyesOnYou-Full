extends Node

# 시험판. 이름으로 부르면 게임을 켤 때마다 스테이지의 스크립트까지 모두 딸려 와 첫 화면이 늦게 뜬다. 그래서 열어 달라고 할 때만 경로로 읽는다.
const TRIALS: Dictionary = {
	"dark": "res://scripts/night/Trial.gd",      # 어두운 방
	"boss": "res://scripts/drill/DrillTrial.gd", # 지나온 방들이 부수는 보스
	"decoy": "res://scripts/decoy/DecoyTrial.gd", # 불 꺼진 격납고의 보스
	"aim": "res://scripts/aim/AimTrial.gd",      # 밝은 방에서 VEIL 이 겨눠 주는 총구
	"final": "res://scripts/final/FinalTrial.gd", # 새로 지은 최종 보스전
	"corridor": "res://scripts/final/CorridorTrial.gd", # 최종 보스전이 끝난 다음의 복도
	"leave": "res://scripts/final/LeaveTrial.gd", # 잔류 엔딩의 마지막 골목
	"guns": "res://scripts/arms/GunTrial.gd",    # 적의 총을 주워 쓰는 방
}

func _ready() -> void:
	# 저장 설정 로드는 GameState._ready(autoload · 메인 씬 _ready보다 먼저 실행)가 담당한다
	# (2026-08-24 이동: 하니스/F6 직부팅이 로드 없이 저장해 실데이터를 덮는 사고 차단).
	# 순서 중요: load_settings가 attack 이벤트를 cfg값으로 덮어쓰므로(erase+reload), 마우스 보강은
	# 그 뒤에 둬야 한다 · autoload가 항상 먼저 돌므로 여기서 보강하면 순서가 보장된다.
	_bind_default_mouse_inputs()
	_bind_wasd_to_ui()
	_bind_pause_fallback()
	GameState.apply_display_settings()
	Accessibility.apply()
	GameState.reset()
	# call_deferred로 미룸: _ready 중 부트스트랩 노드가 아직 트리에 붙는 중에 씬을 교체하면
	# "Parent node is busy adding/removing children" 경고가 난다. 한 프레임 미뤄 안전하게 전환.
	if TexLook.sample():      # 새 질감의 견본
		TexSample.begin(get_tree())
		return
	var trial: String = str(TRIALS.get(_asked(), ""))
	if trial != "":
		load(trial).begin(get_tree())
		return
	SceneRouter.go(get_tree(), SceneRouter.TITLE)

# 주소 끝의 ?try=dark 나 환경 변수 EOY_TRY 로 부른 시험판의 이름
func _asked() -> String:
	if OS.get_environment("EOY_TRY") != "":
		return OS.get_environment("EOY_TRY")
	return str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('try') || ''", true)) if OS.has_feature("web") else ""

# 마우스 좌/우 클릭을 attack/skill의 기본 이벤트로 보강(이미 있으면 그대로). load_settings 뒤에 호출 ·
# 좌클릭 사격·우클릭 스킬은 핵심 조작이라 cfg가 잃어버려도 항상 살아 있게 한다.
# 단 터치 기기에선 마우스를 바인딩하지 않는다 · emulate_mouse_from_touch가 켜져 있어(메뉴 탭 처리에
# 필요) 빈 화면 터치가 좌클릭=attack 오발사를 일으키기 때문. 인게임 사격은 가상 패드(TouchControls)가
# 전담하고, 메뉴 UI 탭은 emulate 마우스로 그대로 동작한다.
func _bind_default_mouse_inputs() -> void:
	if OrientationGuard.is_touch_device():
		return
	_ensure_mouse_event("attack", MOUSE_BUTTON_LEFT)
	_ensure_mouse_event("skill", MOUSE_BUTTON_RIGHT)

# P를 일시정지 보조 키로 상시 보강(2026-08-11 피드백) · 웹 전체화면에서 ESC는 브라우저가 먼저
# 소비(전체화면 해제)해 일시정지가 한 번에 안 열린다. 핵심 조작 보강 패턴(cfg가 잃어도 복구).
func _bind_pause_fallback() -> void:
	_ensure_key_event("pause", KEY_P)

func _ensure_mouse_event(action: String, btn: int) -> void:
	if not InputMap.has_action(action):
		return
	for e in InputMap.action_get_events(action):
		if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == btn:
			return
	# 마우스는 보조 입력 · 키보드 기본(J/L 등)이 먼저 표시되도록 맨 뒤에 추가.
	# (이전엔 마우스를 첫 슬롯에 넣어 HUD/안내가 마우스를 먼저 보여줘 키보드 유저가 혼란.)
	var ev := InputEventMouseButton.new()
	ev.button_index = btn
	InputMap.action_add_event(action, ev)

# WASD를 ui_left/right/up/down에 추가 → 메뉴/스킬 선택을 WASD로 이동 가능
# 동시에 ui_accept/cancel/방향에 패드 매핑이 빠져 있으면 보강 (Godot 빌트인이
# 누락된 환경 또는 기존 cfg 잔재로 비어 있을 때 대비).
func _bind_wasd_to_ui() -> void:
	_ensure_key_event("ui_up", KEY_W)
	_ensure_key_event("ui_down", KEY_S)
	_ensure_key_event("ui_left", KEY_A)
	_ensure_key_event("ui_right", KEY_D)
	# 패드 · A=accept, B=cancel, D-Pad/좌스틱 = 방향
	_ensure_pad_button("ui_accept", JOY_BUTTON_A)
	_ensure_pad_button("ui_cancel", JOY_BUTTON_B)
	_ensure_pad_button("ui_up", JOY_BUTTON_DPAD_UP)
	_ensure_pad_button("ui_down", JOY_BUTTON_DPAD_DOWN)
	_ensure_pad_button("ui_left", JOY_BUTTON_DPAD_LEFT)
	_ensure_pad_button("ui_right", JOY_BUTTON_DPAD_RIGHT)
	_ensure_pad_axis("ui_left",  JOY_AXIS_LEFT_X, -1.0)
	_ensure_pad_axis("ui_right", JOY_AXIS_LEFT_X,  1.0)
	_ensure_pad_axis("ui_up",    JOY_AXIS_LEFT_Y, -1.0)
	_ensure_pad_axis("ui_down",  JOY_AXIS_LEFT_Y,  1.0)
	_ensure_pad_axis("ui_focus_next", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_ensure_pad_axis("ui_focus_prev", JOY_AXIS_TRIGGER_LEFT, 1.0)

func _ensure_key_event(action: String, keycode: int) -> void:
	if not InputMap.has_action(action):
		return
	for e in InputMap.action_get_events(action):
		if e is InputEventKey and (e as InputEventKey).physical_keycode == keycode:
			return
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(action, ev)

func _ensure_pad_button(action: String, button_index: int) -> void:
	if not InputMap.has_action(action):
		return
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadButton and (e as InputEventJoypadButton).button_index == button_index:
			return
	var ev := InputEventJoypadButton.new()
	ev.device = SettingsStore.ANY_PAD
	ev.button_index = button_index
	InputMap.action_add_event(action, ev)

func _ensure_pad_axis(action: String, axis: int, value: float) -> void:
	if not InputMap.has_action(action):
		return
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadMotion:
			var jm := e as InputEventJoypadMotion
			if jm.axis == axis and signf(jm.axis_value) == signf(value):
				return
	var ev := InputEventJoypadMotion.new()
	ev.device = SettingsStore.ANY_PAD
	ev.axis = axis
	ev.axis_value = value
	InputMap.action_add_event(action, ev)
