class_name CoreTunnel
extends Control

# 14-2 드라이브 앞으로 가는 복도 · 2.5D 유사 1인칭 터널 프로토타입 (rival_veil_concept §7.1, 2026-08-12 회의 확정).
# 캄캄한 복도를 전방(↑/W)으로 걸으면 천장 전등이 하나씩 텅…텅…텅 순차 점등하고,
# 복도 끝에는 불 꺼진 보관실이 있고, 드라이브에서 새는 푸른빛만 보인다. 그 앞에 서면 마지막 등이 켜지고 드라이브를 내려다본다.
# 여기에는 눈이 달린 기계가 있었다. 옛 VEIL 은 바로 앞의 싸움에서 끝났고 눈 모양은 쓰지 않기로 해서 드라이브만 남겼다(2027-01-01).
#
# 구조: 비트 컨트롤러(이 노드 · 상태·진행·사운드)와 렌더러(TunnelView · 화면 전체 셰이더)를
# 분리한다. 손맛이 안 나오면 렌더러만 소실점 2D로 교체 가능(회의 결정: 비트는 렌더러와 분리).
# 진입 2경로(④): ① 실런 · 14-1 보스 클리어 → core_tunnel_live로 직결, 목격 비트에서 회수
# 리드아웃·고백·처리 선택 후 탈출 브리핑. ② 연습장 프로토 버튼 · 종료 패널(손맛 검증용).
# BGM: 무음 + 환경음(발소리·점등·목격 스팅)만 · 14-2 확정 사양. 현재 SFX는 기존 자산 대타.

# ── 비트 좌표 (z = 전방 거리, 월드 단위) ─────────────────────────────────────
# 복도의 치수와 전등, 드라이브의 자리는 assets/shaders/tunnel.gdshader 에 상수로 있다. 전등을 옮기면 두 곳을 함께 고친다.
# 2026-08-12 실플레이에서 "생각보다 조금 길다"는 말을 듣고 복도를 줄였고, 2027-01-01 에 "긴 거에 비해서 너무 지루하고 느려서"라는 말을 듣고 전등 한 칸(500)을 더 줄였다.
# 느린 걸음은 끝에 무엇이 있는지 겁나게 하려던 것인데, 이제는 싸움이 다 끝난 다음이라 기다리게만 했다. 걸음도 게임에서 달리는 빠르기로 맞췄다. 전등은 다섯이다.
const WITNESS_Z: float = 2880.0         # 받침 앞. 여기에서 멈춰 선다(끝 방의 그림을 구운 자리이므로 story.py 의 core_end 와 함께 고친다)
# 멈춘 다음의 차례(초). 어둠 속에 드라이브의 빛만 보이다가 천장의 등이 켜지고, 요원이 드라이브를 내려다본다.
const END_LAMP_AT: float = 0.55
const LOOK_AT: float = 1.25
const LOOK_TIME: float = 2.0
const WITNESS_TIME: float = 3.3
const WALK_SPEED: float = 240.0         # 전진 속도. 게임에서 달리는 빠르기(Player.SPEED)와 같다
const BACK_SPEED: float = 150.0
const STEP_BEAT: float = 7.2            # 걸음의 박자(1초에 도는 라디안). 반 바퀴에 한 걸음이다

const LIGHT_ZS: Array[float] = [500.0, 1000.0, 1500.0, 2000.0, 2500.0]
const LIGHT_AHEAD: float = 720.0        # 이만큼 앞의 전등이 켜진다 · 항상 한 걸음 앞을 비춤
const LIGHT_CASCADE_GAP: float = 0.5    # 연속 점등 최소 간격 · 빨리 걸어도 텅…텅…텅 리듬 유지

# ── 상태 (렌더러가 읽는다) ──────────────────────────────────────────────────
var player_z: float = 0.0
var view_bob: Vector2 = Vector2.ZERO    # 헤드밥 · 렌더러 투영 중심 오프셋
var debug_auto_walk: bool = false       # 검증 하니스용 · 전진 키 홀드와 동일

var _phase: String = "fade_in"          # fade_in / walk / witness / done
var _fade_alpha: float = 1.0
var _elapsed: float = 0.0
var _speed: float = 0.0                 # 관성 있는 현재 속도(+전방)
var _bob_phase: float = 0.0
var _last_step_cycle: int = 0
var _light_states: Array = []           # [{on: bool, t: float}] · t = 점등 후 경과
var _lights_on: int = 0
var _last_light_time: float = -10.0
var _clunk_kick: float = 0.0            # 점등 순간 시야가 살짝 내려앉는 충격
var _witness_t: float = 0.0
var _end_on: bool = false               # 끝 방의 등이 켜졌는가
var _touch_forward: bool = false
var _touch_back: bool = false
var _view: Control = null
var _hint: KeySign = null
var _end_panel: PanelContainer = null
# 실런 모드(④) · Stage 보스 클리어에서 core_tunnel_live로 진입. 목격 비트가 프로토 패널 대신
# 회수 리드아웃 → VEIL 고백 → 처리 선택(DisposalChoiceOverlay)을 실행하고 브리핑(탈출)으로 잇는다.
var _live: bool = false
const READOUT_W: float = 392.0           # 단말 글씨(16px)로 헥스 한 줄(열두 바이트)이 들어가는 폭
var _readout_panel: PanelContainer = null
var _readout_box: VBoxContainer = null
var _readout_lines: Array = []
var _readout_idx: int = 0
var _mono_font: Font = null   # 리드아웃 터미널 폰트(네오둥근모) · 15차
var _conf_lines: Array = []
var _conf_idx: int = 0
var _talk: TalkBox = null
# 다회차 스킵(2026-08-19 사용자 "거기까지 걸어가는 거 여러 번 보려니 답답하다").
# 첫 완주 전에는 못 건너뛴다 · 이 구간이 처음 보는 사람에겐 클라이맥스이기 때문.
# 건너뛰어도 처리 선택(disposal_choice)은 반드시 통과한다: 엔딩 분기가 여기서 갈린다.
var _skip_allowed: bool = false
var _skipped: bool = false
var _skip: Control = null
var _key: LineKey = LineKey.new()    # VEIL 의 말을 한 줄씩 넘긴다
var _next: Control = null
var _line: TalkLine = null
var _wait: float = 0.0               # 다음 줄까지 남은 시간

func _ready() -> void:
	# 진입 안전판 · 직전 화면(연습장 등)의 paused 누수 차단(SceneRouter.go와 동일 규약).
	get_tree().paused = false
	GameState.restrict_combat_input = false
	_live = GameState.core_tunnel_live
	DisposalArt.ahead()
	BgmPlayer.stop()
	for i in LIGHT_ZS.size():
		_light_states.append({"on": false, "t": 0.0})
	_view = TunnelView.of(self)
	add_child(_view)
	# 상하 비네트 · 셰이더(픽셀 단위 smoothstep+디더). draw_rect 6단 띠는 계단 줄무늬가
	# 보였다(사용자 지적 2026-08-14). 뷰 위, 라벨 아래.
	var vig := ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vig_mat := ShaderMaterial.new()
	vig_mat.shader = load("res://assets/shaders/tunnel_vignette.gdshader") as Shader
	vig.material = vig_mat
	add_child(vig)
	_hint = KeySign.of(["↑", "/", KeyNames.of(KEY_W)], ["↑"], ["move_up"], "전진", Vector2.ZERO)
	_hint.modulate.a = 0.0
	add_child(_hint)
	_seat()
	get_viewport().size_changed.connect(_seat)
	_skip_allowed = _live and GameState.playthrough_count >= 1
	if _live:
		GameState.save_drive_snapshot()
	if _live and GameState.reentry_act == PalimpsestStore.DRIVE:
		_do_skip.call_deferred()      # 처리만 다시 고르러 온 사람에게 복도를 또 걷게 하지 않는다
	elif _skip_allowed:
		_build_skip()

# 화면 크기에 따라 자리가 달라지는 것. 터치 기기는 장면이 뜬 뒤에 배율이 바뀌므로 그때 다시 부른다.
func _seat() -> void:
	if not is_inside_tree():
		return
	var vs: Vector2 = get_viewport_rect().size
	if _hint != null and is_instance_valid(_hint):
		# 터치 기기는 화면 오른쪽 절반을 누르면 나아가므로 그쪽에 띄운다.
		_hint.move_to(Vector2(vs.x * (0.75 if OrientationGuard.is_touch_device() else 0.5), vs.y - 110.0))
	if _readout_panel != null and is_instance_valid(_readout_panel):
		# 글이 긴 말의 폰에서는 판이 아래로 길어진다. 밑에 뜨는 VEIL 의 말에 닿지 않을 만큼 위로 올린다.
		var tall: float = _readout_panel.get_combined_minimum_size().y
		var k: float = minf(1.0, (vs.y * 0.81 - 8.0) / tall)
		_readout_panel.scale = Vector2(k, k)
		var low: float = vs.y * 0.81 - tall * k
		_readout_panel.position = Vector2(roundf(vs.x * 0.05), roundf(clampf(low, 8.0, vs.y * 0.16)))

# 다회차 건너뛰기 안내. 터치 기기에는 글쇠가 없으므로 누르는 단추를 둔다.
func _build_skip() -> void:
	if OrientationGuard.is_touch_device():
		var b: Button = UiKit.button("건너뛰기", UiKit.QUIET)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_do_skip)
		_skip = b
	else:
		_skip = UiHint.two("ENTER : 건너뛰기", "START : 건너뛰기", 1.0, UiKit.NOTE)
	_skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_skip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_skip.offset_right = -24.0
	_skip.offset_left = -24.0
	# 폰의 자막은 넓어서 오른쪽 아래까지 온다. 단추를 자막 위에 둔다.
	_skip.offset_bottom = -20.0 if not OrientationGuard.is_touch_device() else -104.0
	_skip.offset_top = _skip.offset_bottom
	add_child(_skip)

func _process(delta: float) -> void:
	_elapsed += delta
	if _next != null and not _skipped:
		_hear(delta)
	_clunk_kick = maxf(0.0, _clunk_kick - delta * 3.2)
	for i in _light_states.size():
		var st: Dictionary = _light_states[i]
		if bool(st.get("on", false)):
			st["t"] = float(st.get("t", 0.0)) + delta
	match _phase:
		"fade_in":
			_fade_alpha = maxf(0.0, _fade_alpha - delta / 1.4)
			if _fade_alpha <= 0.0:
				_phase = "walk"
		"walk":
			_update_walk(delta)
			_update_lights()
			if player_z >= WITNESS_Z:
				_begin_witness()
		"witness":
			_speed = lerpf(_speed, 0.0, minf(1.0, delta * 5.0))
			player_z = minf(WITNESS_Z, player_z + _speed * delta)
			_witness_t += delta
			if not _end_on and _witness_t >= END_LAMP_AT:
				_light_end()
			if _witness_t >= WITNESS_TIME:
				_phase = "done"
				if _live:
					_begin_recovery_beat()
				else:
					_show_end_panel()
		"done":
			_witness_t += delta
	_update_bob(delta)
	_update_hint(delta)

# ── 걷기 ────────────────────────────────────────────────────────────────────
# 전진 = ↑/W · 화면은 전방(깊이)으로 가는데 →키는 어색하다는 실플레이 피드백(2026-08-12).
# ←/→도 계속 허용(수평 이동 근육기억 폴백). 물리 키 직접 판정이라 리매핑과 무관.
# 패드의 스틱과 십자 단추 위쪽은 ui_up 으로 받는다. 안내가 패드에도 ↑ 를 보여 준다.
func _forward_held() -> bool:
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		return true
	return Input.is_action_pressed("ui_up") or Input.is_action_pressed("move_right")

func _back_held() -> bool:
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		return true
	return Input.is_action_pressed("ui_down") or Input.is_action_pressed("move_left")

func _update_walk(delta: float) -> void:
	var forward: bool = _forward_held() or _touch_forward or debug_auto_walk
	var back: bool = (_back_held() or _touch_back) and not forward
	var target: float = 0.0
	if forward:
		target = WALK_SPEED
	elif back:
		target = -BACK_SPEED
	# 관성 · 출발은 무겁게, 정지는 조금 빠르게(발을 멈추는 느낌).
	var accel: float = 3.4 if absf(target) > 0.0 else 6.0
	_speed = lerpf(_speed, target, minf(1.0, delta * accel))
	player_z = clampf(player_z + _speed * delta, 0.0, WITNESS_Z)

func _update_bob(delta: float) -> void:
	var amp: float = clampf(absf(_speed) / WALK_SPEED, 0.0, 1.0)
	if amp > 0.03:
		_bob_phase += delta * STEP_BEAT * amp
		var cycle: int = int(_bob_phase / PI)
		if cycle != _last_step_cycle:
			_last_step_cycle = cycle
			if _phase == "walk" or _phase == "witness":
				# 빈 복도라 발소리가 존재감을 가져야 함 · 실플레이 "살짝만 크게"(2026-08-12) 반영 +3dB.
				SfxPlayer.play("player_step", 1.0)
	# 진폭 하향 4.0/5.5/7.0 → 2.6/3.6/5.0(사용자 2026-08-14: 흔들림 과함). 접근성으로 껐으면
	# 시각 밥만 제거 · 걸음 리듬(_bob_phase)과 발소리는 유지.
	if not GameState.camera_shake_enabled:
		view_bob = Vector2.ZERO
	else:
		view_bob = Vector2(
			sin(_bob_phase) * 2.6 * amp,
			-absf(sin(_bob_phase)) * 3.6 * amp + _clunk_kick * 5.0)

# ── 순차 점등 · 진행이 이끈다 ───────────────────────────────────────────────
func _update_lights() -> void:
	for i in _light_states.size():
		var st: Dictionary = _light_states[i]
		if bool(st.get("on", false)):
			continue
		# 순서 강제 + 진행 트리거 + 최소 간격(cascade) · 셋 다 만족해야 점등.
		if i > 0:
			var prev: Dictionary = _light_states[i - 1]
			if not bool(prev.get("on", false)):
				break
		if player_z + LIGHT_AHEAD < LIGHT_ZS[i]:
			break
		if _elapsed - _last_light_time < LIGHT_CASCADE_GAP:
			break
		st["on"] = true
		st["t"] = 0.0
		_last_light_time = _elapsed
		_lights_on += 1
		_clunk_kick = 1.0
		# 접점이 "텅" 붙고 벽을 타고 울린다. 문 열리는 소리를 빌려 쓰던 것이 어색하다는 말을 듣고 따로 만들었다(2026-08-12, 다시 만듦 2026-12-24).
		SfxPlayer.play("light_clunk", 0.0)
		break

# 전등 밝기(0~1) · 점등은 완만한 단일 램프(블룸), 안정 후 미세한 형광등 숨결.
# ⚠ 고대비 스트로브 금지 · 초기 구현(21Hz 점멸)이 광과민성 발작 위험 + 눈 피로로 반려됨
# (사용자 2026-08-12). 점등 임팩트는 사운드(light_clunk)와 시야 킥이 담당한다.
# 렌더러가 매 프레임 부른다.
func lamp_intensity(idx: int) -> float:
	var st: Dictionary = _light_states[idx]
	if not bool(st.get("on", false)):
		return 0.0
	var tt: float = float(st.get("t", 0.0))
	var settle: float = 0.92 + 0.08 * sin(_elapsed * 2.3 + float(idx) * 1.7)
	var v: float = settle
	if tt < 0.45:
		v = lerpf(0.30, settle, tt / 0.45)
	return v

# 끝 방의 등(0~1). 복도의 등처럼 켜지는 순간 어느 만큼 밝고 나서 마저 차오른다.
func end_lamp() -> float:
	return lerpf(0.30, 1.0, clampf((_witness_t - END_LAMP_AT) / 0.45, 0.0, 1.0)) if _end_on else 0.0

# 드라이브를 내려다본 정도(0~1)
func look_down() -> float:
	return smoothstep(0.0, 1.0, (_witness_t - LOOK_AT) / LOOK_TIME) if _end_on else 0.0

# 다 내려다보면 드라이브가 화면의 가운데에서 조금 오른쪽 위에 온다. 왼쪽에는 단말의 글이, 아래에는 VEIL 의 말이 뜬다.
func current_focal() -> float:
	return lerpf(620.0, 1.5 * get_viewport_rect().size.y, look_down())

# 눈높이가 화면의 어디에 오는가(위에서부터의 비율)
func eye_line() -> float:
	return lerpf(0.52, -0.025, look_down())

# 눈이 향한 곳이 화면의 어디에 오는가(왼쪽에서부터의 비율). 터치 기기는 단말 창이 커서 더 비켜난다.
func eye_side() -> float:
	return lerpf(0.5, 0.67 if OrientationGuard.is_touch_device() else 0.6, look_down())

func fade_alpha() -> float:
	return _fade_alpha

# ── 목격 비트 ───────────────────────────────────────────────────────────────
func _begin_witness() -> void:
	_phase = "witness"
	_witness_t = 0.0

func _light_end() -> void:
	_end_on = true
	_clunk_kick = 1.0
	SfxPlayer.play("light_clunk", 1.0)

func _update_hint(delta: float) -> void:
	if _hint == null:
		return
	# 걷기 전 4초 이상 머뭇거리면 조작 힌트 페이드 인 · 움직이면 사라짐.
	var want: bool = _phase == "walk" and player_z < 80.0 and _elapsed > 4.0 and absf(_speed) < 20.0
	var goal: float = 1.0 if want else 0.0
	_hint.modulate.a = lerpf(_hint.modulate.a, goal, minf(1.0, delta * 3.0))

# ── 실런 회수 비트(④) · 목격 → 복호화 리드아웃 → VEIL 고백 → 처리 선택 ──────────
# 회수 "문서"의 14-2 리디자인: 종이 오버레이(ArcturusDocumentOverlay) 대신 드라이브 곁 터미널
# 리드아웃(좌측, 줄 단위 타이핑 + terminal_typewrite). 문구 단일 소스 = VeilDialogue
# (스토리 lab 경로와 공유). 전 구간 타이머 체인(입력 불요) · 소프트락 안전판.
# 15차 리뉴얼(2026-08-31): 3단 복호화. ① 암호문 헥스가 빠르게 지나가고(자료가 아니라 해독
# 대상) ② DECRYPT 게이지가 차오른 뒤 ③ 평문 리드아웃. 마지막 빌드 서명(slow 플래그 단일
# 소스)은 글자 하나씩 + 틱 SFX + 스팅 + 시안 틴트 홀드 · 서명 공개가 이 비트의 정점이다.
func _begin_recovery_beat() -> void:
	_mono_font = load("res://assets/fonts/NeoDunggeunmo.ttf")
	# 드라이브 옆에 켜지는 단말 화면. 뒤의 방이 글자 사이로 비치지 않게 어두운 판을 깐다.
	_readout_panel = UiKit.screen(UiKit.S5, UiKit.S4, 0.90)
	_readout_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_readout_panel)
	_readout_box = UiKit.column(8)
	_readout_box.custom_minimum_size = Vector2(READOUT_W, 0.0)
	_readout_panel.add_child(_readout_box)
	UiKit.enter(_readout_panel, 0.0, 0.0, 0.3)
	var pre: Array = []
	for i in 4:
		var line: String = "%04x  " % (i * 12)
		for j in 12:
			line += "%02x " % (randi() % 256)
		pre.append({"kind": "hex", "text": line.strip_edges(), "delay": 0.14})
	pre.append({"kind": "gauge", "delay": 1.7})
	_readout_lines = pre + VeilDialogue.get_recovery_doc_lines()
	# 줄이 찍힐 때마다 판이 자라지 않게 다 찍힌 높이를 미리 잡는다.
	var full_h: float = 8.0 * (_readout_lines.size() - 1)
	for d0 in _readout_lines:
		full_h += _readout_height(d0 as Dictionary)
	_readout_box.custom_minimum_size.y = full_h
	_seat()
	_readout_idx = 0
	get_tree().create_timer(0.8, false).timeout.connect(_advance_readout)

# 한 줄이 차지할 높이. 말마다 글꼴의 높이가 다르고 긴 줄은 둘로 감기므로 그 글을 한 번 앉혀 보고 잰다.
func _readout_height(d: Dictionary) -> float:
	if str(d.get("kind", "")) == "blank":
		return 6.0
	var l: Label = _readout_label(_readout_text(d) if d.has("text") else "DECRYPT", Color.WHITE)
	_readout_box.add_child(l)
	l.size.x = READOUT_W
	var tall: float = l.get_minimum_size().y
	l.free()
	return tall

# 라벨과 값은 한 줄로 합친다. [[강조]] 표식은 종이 문서에서만 쓰므로 벗긴다.
func _readout_text(d: Dictionary) -> String:
	var body: String = Loc.t(str(d.get("text", ""))).replace("[[", "").replace("]]", "")
	return body if not d.has("label") else "%s: %s" % [Loc.t(str(d.get("label", ""))), body]

func _advance_readout() -> void:
	if _skipped or not is_inside_tree():
		return
	if _readout_idx >= _readout_lines.size():
		get_tree().create_timer(1.0, false).timeout.connect(_begin_confession)
		return
	var d: Dictionary = _readout_lines[_readout_idx]
	_readout_idx += 1
	var kind: String = str(d.get("kind", "body"))
	var wait: float = float(d.get("delay", 0.6)) + 0.45
	if kind == "blank":
		var spacer := Control.new()
		spacer.custom_minimum_size = Vector2(0, 6)
		_readout_box.add_child(spacer)
	elif kind == "hex":
		# ① 암호문 · 의미 없는 바이트가 빠르게 지나간다(읽으라고 있는 줄이 아니다).
		_readout_box.add_child(_readout_label(str(d.get("text", "")), Color(0.45, 0.55, 0.66)))
		wait = float(d.get("delay", 0.14))
		SfxPlayer.play("terminal_typewrite", -8.0)
	elif kind == "gauge":
		# ② 복호화 게이지 · 블록 게이지 + % 카운트업(1.4s) · 해독이 지금 일어난다.
		var gl: Label = _readout_label("DECRYPT", Color(0.62, 0.92, 1.0))
		_readout_box.add_child(gl)
		var steps: int = 18
		var tw := gl.create_tween()
		tw.tween_method(func(v: float) -> void:
			if is_instance_valid(gl):
				var filled: int = int(round(v * float(steps) / 100.0))
				gl.text = "DECRYPT  %s%s  %d%%" % ["▓".repeat(filled), "░".repeat(steps - filled), int(v)]
		, 0.0, 100.0, 1.4)
		tw.tween_callback(func() -> void:
			if is_instance_valid(gl):
				gl.text = "DECRYPT  %s  100%%  OK" % "▓".repeat(steps))
		SfxPlayer.play("terminal_typewrite", -4.0)
	elif bool(d.get("slow", false)):
		# ③ 빌드 서명 · 라벨을 먼저 놓고 서명 글자를 하나씩 새긴다. 체인은 _type_signature가 이어감.
		var sig: String = Loc.t(str(d.get("text", ""))).replace("[[", "").replace("]]", "")
		var sl: Label = _readout_label("", Color(0.62, 0.92, 1.0))
		_readout_box.add_child(sl)
		_type_signature(sl, Loc.t(str(d.get("label", ""))), sig, 0)
		return
	else:
		var l: Label = _readout_label(_readout_text(d),
			Color(0.62, 0.92, 1.0) if kind == "title" else Color(0.80, 0.88, 0.94))
		_readout_box.add_child(l)
		SfxPlayer.play("terminal_typewrite", -4.0)
	get_tree().create_timer(wait, false).timeout.connect(_advance_readout)

# 리드아웃 공용 라벨 · 터미널 폰트(픽셀 16px 격자) + 외곽선.
func _readout_label(text: String, col: Color) -> Label:
	var l := Label.new()
	l.text = UiKit.plain(text)
	if _mono_font != null:
		l.add_theme_font_override("font", _mono_font)
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 4)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

# 빌드 서명 · 글자 하나씩(0.32s) + 틱 SFX. 완성 시 스팅 + 시안 틴트가 한 번 차올라 유지
# (점멸 아님 · 광과민 규칙) + 홀드 후 고백으로.
func _type_signature(l: Label, lab: String, full: String, i: int) -> void:
	if _skipped or not is_inside_tree() or not is_instance_valid(l):
		return
	l.text = "%s: %s" % [lab, full.substr(0, i)]
	if i > 0:
		SfxPlayer.play("ui_slider_tick", -2.0)
	if i >= full.length():
		SfxPlayer.play("veil_subtitle_in")
		var tint := ColorRect.new()
		tint.color = Color(0.30, 0.75, 1.0, 0.0)
		tint.set_anchors_preset(Control.PRESET_FULL_RECT)
		tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tint)
		var tw := tint.create_tween()
		tw.tween_property(tint, "color:a", 0.10, 0.7)
		get_tree().create_timer(1.6, false).timeout.connect(_begin_confession)
		return
	get_tree().create_timer(0.32, false).timeout.connect(_type_signature.bind(l, lab, full, i + 1))

func _begin_confession() -> void:
	if _skipped or not is_inside_tree():
		return
	_conf_lines = VeilDialogue.get_recovery_confession()
	_conf_idx = 0
	_talk = TalkBox.bottom()
	_talk.thumbs = false
	add_child(_talk)
	_build_next()
	_advance_confession()

# 넘기는 안내. 회차를 거듭해 복도를 통째로 건너뛸 수 있는 판에서는 그 안내의 왼쪽에 선다.
func _build_next() -> void:
	if OrientationGuard.is_touch_device():
		var b: Button = UiKit.button("다음", UiKit.QUIET)
		b.focus_mode = Control.FOCUS_NONE
		b.button_down.connect(func() -> void: _key.touch = true)
		b.button_up.connect(func() -> void: _key.touch = false)
		_next = b
	else:
		_next = UiHint.two("SPACE : 다음", "A : 다음", 1.0, UiKit.NOTE)
	_next.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_next.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_next.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_next.offset_right = -24.0 if _skip == null else _skip.offset_right - _skip.size.x - 28.0
	_next.offset_left = _next.offset_right
	_next.offset_bottom = -20.0 if not OrientationGuard.is_touch_device() else -104.0
	_next.offset_top = _next.offset_bottom
	add_child(_next)

func _advance_confession() -> void:
	if _skipped or not is_inside_tree():
		return
	if _conf_idx >= _conf_lines.size():
		_next.queue_free()
		_next = null
		_line = null
		get_tree().create_timer(0.7, false).timeout.connect(_show_live_choice)
		return
	var ln: Dictionary = _conf_lines[_conf_idx]
	_conf_idx += 1
	var dur: float = float(ln.get("dur", 3.8))
	var line: String = str(ln.get("text", ""))
	SfxPlayer.play("veil_subtitle_in")
	# 다음 줄까지의 시간(_wait)이 따로 있으므로 치는 시간만큼 더 머무르지 않는다(cut).
	_line = _talk.say("VEIL", line, dur, 0.4, true)
	_wait = dur + 1.0

# 고백의 한 줄이 지나가기를 기다린다. 스페이스를 누르면 나오던 글이 다 나오고, 한 번 더 누르면 다음 줄이다.
func _hear(delta: float) -> void:
	_wait -= delta
	if _key.tick(delta) and not (is_instance_valid(_line) and _line.hurry()):
		_wait = 0.0
	if _wait <= 0.0:
		_advance_confession()

# 건너뛰기 · 걷기·목격·리드아웃·고백을 접고 처리 선택으로 직행한다. 진행 중이던 타이머
# 체인은 취소 핸들이 없으므로(설계상 입력 불요 체인) _skipped 가드로 무력화한다.
func _do_skip() -> void:
	if _skipped:
		return
	_skipped = true
	_phase = "done"
	_fade_alpha = 0.0
	_speed = 0.0
	player_z = WITNESS_Z
	_witness_t = WITNESS_TIME
	_end_on = true
	for st0 in _light_states:
		var st: Dictionary = st0
		st["on"] = true
		st["t"] = 2.0
	_lights_on = _light_states.size()
	for n in [_skip, _next, _hint, _readout_panel, _talk]:
		if n != null and is_instance_valid(n):
			(n as Node).queue_free()
	_skip = null
	_next = null
	_line = null
	_hint = null
	_readout_panel = null
	_readout_box = null
	_talk = null
	_show_live_choice()

func _show_live_choice() -> void:
	if not is_inside_tree():
		return
	DisposalChoiceOverlay.show(self, _on_live_choice_picked)

func _on_live_choice_picked(choice_id: String) -> void:
	# 처리 선택 저장 → 탈출(s15) 브리핑으로. 실런 플래그는 여기서 닫는다(경계 해제).
	GameState.disposal_choice = choice_id
	GameState.core_tunnel_live = false
	SceneRouter.go(get_tree(), SceneRouter.BRIEFING)

# ── 프로토 종료 패널 · 본편에선 위 회수 비트가 이 자리를 대신한다(연습장 전용) ──
func _show_end_panel() -> void:
	if _end_panel != null:
		return
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mid)
	_end_panel = UiKit.panel(UiKit.S5, UiKit.S5)
	mid.add_child(_end_panel)
	var v: VBoxContainer = UiKit.column(UiKit.S3)
	_end_panel.add_child(v)
	v.add_child(UiKit.label("터널 시험 구간의 끝입니다", UiKit.HEAD, UiKit.TEXT, 1))
	v.add_child(UiKit.para("본편에서는 여기에서 드라이브를 어떻게 할지 고릅니다.", UiKit.BODY, UiKit.SOFT, 460.0))
	v.add_child(UiKit.gap(UiKit.S2))
	var preview_btn: Button = UiKit.button("선택 화면 보기", UiKit.STRONG)
	preview_btn.pressed.connect(_on_preview_choice)
	v.add_child(preview_btn)
	var again_btn: Button = UiKit.button("처음부터 다시")
	again_btn.pressed.connect(_restart)
	v.add_child(again_btn)
	var exit_btn: Button = UiKit.button("메인 메뉴로")
	exit_btn.pressed.connect(_exit_to_title)
	v.add_child(exit_btn)
	UiKit.ring_focus([preview_btn, again_btn, exit_btn])
	GameState.arm_focus_with_delay(_end_panel, preview_btn, 0.6)

func _on_preview_choice() -> void:
	# 목격 → 선택의 이음새 체감용. 프로토라 선택 결과는 저장하지 않는다(실런 오염 방지).
	if _end_panel != null:
		_end_panel.visible = false
	DisposalChoiceOverlay.show(self, _on_proto_choice_picked)

func _on_proto_choice_picked(_choice_id: String) -> void:
	if _end_panel != null:
		_end_panel.visible = true

func _restart() -> void:
	player_z = 0.0
	_speed = 0.0
	_bob_phase = 0.0
	_last_step_cycle = 0
	_lights_on = 0
	_last_light_time = -10.0
	_elapsed = 0.0
	_witness_t = 0.0
	_end_on = false
	_clunk_kick = 0.0
	_phase = "fade_in"
	_fade_alpha = 1.0
	for i in _light_states.size():
		var st: Dictionary = _light_states[i]
		st["on"] = false
		st["t"] = 0.0
	if _end_panel != null:
		_end_panel.get_parent().queue_free()
		_end_panel = null

func _exit_to_title() -> void:
	GameState.reset()
	SceneRouter.go(get_tree(), SceneRouter.TITLE)

func _unhandled_input(event: InputEvent) -> void:
	# 다회차 건너뛰기 · 실런 이탈 차단(_live 조기 return)보다 먼저 본다. 이탈이 아니라
	# 같은 씬 안에서 처리 선택으로 건너뛰는 것이라 오조작 위험이 없다.
	# ui_skip 액션을 쓰지 않는다 · ui_skip에 든 Space·패드 A가 점프 키와 겹쳐, 습관성
	# 점프 입력 한 번에 연출 전체가 날아간다(2026-08-19 검토에서 발견). 라벨과 같은 Enter 와 패드의 START 만.
	if _skip_allowed and not _skipped and event is InputEventJoypadButton:
		if event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_START:
			get_viewport().set_input_as_handled()
			_do_skip()
			return
	if _skip_allowed and not _skipped and event is InputEventKey:
		var sk := event as InputEventKey
		if sk.pressed and not sk.echo \
				and (sk.physical_keycode == KEY_ENTER or sk.physical_keycode == KEY_KP_ENTER):
			_do_skip()
			return
	# ESC/P 타이틀 복귀는 연습장 프로토 전용 · 실런에선 짧은 클라이맥스 구간이라 오조작 이탈 차단.
	if _live:
		return
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and (key.keycode == KEY_ESCAPE or key.keycode == KEY_P):
			_exit_to_title()

func _input(event: InputEvent) -> void:
	# 터치(폰) · 화면 우측 절반 홀드 = 전진, 좌측 = 후진. 종료 패널이 뜬 뒤엔 버튼에 양보.
	if _phase == "done":
		_touch_forward = false
		_touch_back = false
		return
	if event is InputEventScreenTouch:
		var tch := event as InputEventScreenTouch
		var right_half: bool = tch.position.x > get_viewport_rect().size.x * 0.5
		if tch.pressed:
			_touch_forward = right_half
			_touch_back = not right_half
		else:
			_touch_forward = false
			_touch_back = false
