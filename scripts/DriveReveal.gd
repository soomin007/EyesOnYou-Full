class_name DriveReveal
extends Control

# 마지막 복도에서 드라이브를 뽑는 장면과, 그동안 요원의 눈앞에 떠 있는 바이저. CoreTunnel 이 요원을 받침 앞에 세운 다음에 begin 을 부른다.
# 전에는 왼쪽의 작은 표에 "빌드 서명: VEIL" 이 찍히고 VEIL 이 그것을 읽어 주었다. 표를 지나친 사람은 드라이브에 VEIL 이 들었다는 것을
# 끝까지 몰랐다(2027-01-01 사용자 "저 드라이브 내용이 veil-3 얘기였어? 몰랐네"). 그래서 글로 알리지 않고 플레이어가 제 손으로 겪게 한다.
# 길게 누르면 요원의 손이 드라이브를 뽑고, 그 순간 드라이브의 빛과 바이저와 VEIL 의 말이 한꺼번에 꺼진다.
# 처음에는 누르고 있는 동안에만 손이 움직였다. 중간에 떼면 손이 뒤로 돌아가고 VEIL 이 하던 말도 멈춰서 장면이 깨졌다(2027-01-02 사용자).
# 누르는 일이 "정말 뽑을 것인가"를 묻는 것과 장면을 돌리는 것을 함께 맡고 있었기 때문이다. 이제는 짧게 누르고 있으면 안내에 빛이 차고, 다 차면 그다음은 저절로 이어진다.
# 아무 소리도 없이 3초가 지나면 드라이브의 빛이 먼저 돌아오고 VEIL 이 뒤따라 돌아온다. VEIL 은 제 신호가 나오는 곳을 찾다가 손에 든 드라이브를 짚는다.
# 그때부터 드라이브의 빛은 VEIL 이 말할 때마다 함께 밝아진다. 결말의 "VEIL이 말을 할 때마다 깜박인다"가 여기에서 이어진다.

signal done

const SURE: float = 0.6                # 뽑겠다고 누르고 있어야 하는 시간(초). 글을 넘기려고 짧게 누른 것과 구별한다. 이동안 움직이는 것은 안내의 빛뿐이다
const DRAIN: float = 2.0               # 다 차기 전에 떼면 이 빠르기로 빛이 빠진다
const RUN: float = 2.4                 # 손이 나와서 뽑을 때까지 걸리는 시간(초). 시작하면 단추를 떼어도 멈추지 않는다
const REACH: float = 0.42              # 여기까지는 손이 다가와 집고, 그 뒤로는 당긴다
const TUG: float = 11.0                # 걸린 채로 끌려 올라오는 높이(px)
const OUT: float = 36.0                # 빠져나온 높이(px)
const CUT_AT: float = 0.82             # VEIL 의 말은 여기까지 나오다가 끊긴다(0~1). 어느 언어에서나 문장의 중간이다
# 뽑은 다음의 차례(초). 빛이 먼저 돌아오고 바이저가 그다음이다. 드라이브가 켜져야 VEIL 이 켜진다는 것이 이 차례로 보인다
const RAISE_AT: float = 0.55
const RAISE: float = 2.1
const WAKE_AT: float = 3.0
const WAKE: float = 1.1
const VISOR_AT: float = 3.8
const TALK_AT: float = 4.7
const SEEK: float = 2.6                # 조준틀이 드라이브를 찾는 시간(초)
const LEAVE: float = 0.7
const HUM_DB: float = -13.0            # 드라이브 앞에서 듣는 울림의 크기
# 조준틀이 훑는 자리. [때(0~1), 왼쪽, 위, 너비, 높이(화면의 비율)]. 마지막은 드라이브다
const SWEEP: Array = [[0.0, 0.03, 0.05, 0.94, 0.90], [0.26, 0.08, 0.13, 0.34, 0.46], [0.38, 0.08, 0.13, 0.34, 0.46], [0.62, 0.60, 0.09, 0.32, 0.42], [0.74, 0.60, 0.09, 0.32, 0.42]]

var end: CoreEnd = null                # 끝 방의 그림. 손과 드라이브를 여기에서 움직인다
var by_itself: bool = false            # 봇과 사진이 쓴다. 저절로 눌러 뽑고 말을 넘긴다
var skip_room: float = 0.0             # 오른쪽 아래에 건너뛰기 안내가 차지한 폭

var part: String = ""                  # 걷는 동안은 비어 있다. find, ask, pull, dark, talk, leave 의 차례로 간다
var _t: float = 0.0
var _hold: float = 0.0                 # 안내에 빛이 찬 만큼(0~1)
var _p: float = 0.0
var _touch: bool = false
var _armed: bool = false               # 누르고 있는 키를 세어도 되는가. 걷던 손이 그대로 뽑지 않게 한다
var _gripped: bool = false
var _lit: float = 1.0
var _voice: float = 0.0
var _seek: float = -1.0                # 찾기 시작하면 0 부터 흐른다
var _locked: bool = false
var _lines: Array = []
var _at: int = 0
var _wait: float = 0.0
var _key: LineKey = LineKey.new()
var _line: TalkLine = null
var _cut_line: TalkLine = null
var _heard: float = 0.0
var _visor: Control = null
var _mark: Control = null
var _tag: VisorPane = null
var _talk: TalkBox = null
var _sign: KeySign = null
var _next: Control = null
var _hum: AudioStreamPlayer = null
var _hum_db: float = 0.0

static func of(the_end: CoreEnd) -> DriveReveal:
	var r := DriveReveal.new()
	r.end = the_end
	return r

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	end.put_back()
	SfxPlayer.bring("day_line")
	SfxPlayer.bring("day_cut")
	_visor = Control.new()
	_visor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_visor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_visor)
	_visor.add_child(VeilSight.still_rim())
	var face: VeilFace = VeilFace.small(StageHud.FACE)
	face.watch = false
	face.pose = VeilFace.TO_YOU
	face.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	face.offset_left = -StageHud.FACE - 26.0
	face.offset_right = -26.0
	face.offset_top = 24.0
	face.offset_bottom = 24.0 + StageHud.FACE
	_visor.add_child(face)
	_mark = Control.new()
	_mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark.draw.connect(_draw_mark)
	_visor.add_child(_mark)
	GameState.input_kind_changed.connect(_on_input_kind)

# 요원이 받침 앞에 섰다.
func begin() -> void:
	_talk = TalkBox.bottom()
	_talk.thumbs = false
	add_child(_talk)
	part = "find"
	_t = 0.0
	_line = _tell(VeilDialogue.DRIVE_FOUND, 600.0)

# 이 장면을 통째로 건너뛰었다. 바이저와 말을 거두고 드라이브는 받침에 둔다
func hush() -> void:
	part = "over"
	end.put_back()
	hide()
	for n: Node in [_sign, _next, _talk]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_sign = null
	_next = null
	_line = null

# 드라이브 곁으로 갈수록 울림이 커진다(0~1). VEIL 이 꺼져 있는 동안에는 나지 않는다
func near_hum(near: float) -> void:
	_hum_db = lerpf(-60.0, HUM_DB, near) if near > 0.0 else -80.0

func _process(delta: float) -> void:
	_t += delta
	if not _armed and part in ["find", "ask"]:
		_armed = LineKey.KEYS.any(func(k: StringName) -> bool: return Input.is_action_just_pressed(k)) or _early_hand()
	match part:
		"find":
			if _key.tick(delta):
				_line.hurry()
			if not _line.typing() and _t > 0.4:
				_ask()
		"ask":
			_wait_hold(delta)
		"pull":
			_pull(delta)
		"dark":
			_wait_dark()
		"talk":
			_hear(delta)
		"leave":
			_leave_it()
	_glow(delta)
	_visor.modulate.a = _lit
	if _seek >= 0.0:
		_seek += delta
		_mark.queue_redraw()
	_keep_hum(delta)

func _tell(body: String, hold: float) -> TalkLine:
	SfxPlayer.play("veil_subtitle_in")
	return _talk.say("VEIL", body, hold, 0.3, true)

# ── 뽑기 ──────────────────────────────────────────────────

func _ask() -> void:
	part = "ask"
	_sign = KeySign.words("화면을 길게 눌러 뽑기", Vector2.ZERO) if OrientationGuard.is_touch_device() else KeySign.of(["SPACE"], ["A"], [], "길게 눌러 뽑기", Vector2.ZERO)
	_sign.modulate.a = 0.0
	add_child(_sign)
	_seat()
	_sign.create_tween().tween_property(_sign, "modulate:a", 1.0, 0.25)

func _seat() -> void:
	if _sign != null and is_instance_valid(_sign):
		_sign.move_to(get_viewport_rect().size * Vector2(0.5, 0.67))

func _on_input_kind(_kind: String) -> void:
	if _sign != null and is_instance_valid(_sign):
		_sign.refresh()

func _pushing() -> bool:
	return by_itself or _touch or (_armed and _held())

func _held() -> bool:
	return LineKey.KEYS.any(func(k: StringName) -> bool: return Input.is_action_pressed(k))

# 받침에 다 오기 전부터 누르고 있던 손. 걷는 데 쓰지 않는 단추(스페이스, 패드의 A)면 그대로 센다. 안내대로 누르고 있는데 아무 일도 없으면
# 고장 난 것으로 보인다. 위쪽 화살표는 걷는 키이면서 뛰는 키라서, 걸어온 그대로 누르고 있으면 안내를 읽기도 전에 뽑힌다. 그것은 새로 눌러야 센다
static func _early_hand() -> bool:
	for k: StringName in LineKey.KEYS:
		for e: InputEvent in InputMap.action_get_events(k):
			if e is InputEventKey:
				var code: Key = (e as InputEventKey).physical_keycode
				if code == KEY_NONE:
					code = (e as InputEventKey).keycode
				if code != KEY_UP and Input.is_physical_key_pressed(code):
					return true
			elif e is InputEventJoypadButton and (e as InputEventJoypadButton).button_index != JOY_BUTTON_DPAD_UP:
				for pad: int in Input.get_connected_joypads():
					if Input.is_joy_button_pressed(pad, (e as InputEventJoypadButton).button_index):
						return true
	return false

func _wait_hold(delta: float) -> void:
	_hold = clampf(_hold + (delta / SURE if _pushing() else -delta / SURE * DRAIN), 0.0, 1.0)
	_sign.fill(_hold)
	if _hold < 1.0:
		return
	part = "pull"
	var gone: KeySign = _sign
	_sign = null
	var tw := gone.create_tween()
	tw.tween_property(gone, "modulate:a", 0.0, 0.3)
	tw.tween_callback(gone.queue_free)

func _pull(delta: float) -> void:
	_p = minf(_p + delta / RUN, 1.0)
	end.grab = clampf(_p / REACH, 0.0, 1.0)
	var u: float = clampf((_p - REACH) / (1.0 - REACH), 0.0, 1.0)
	end.up = TUG * u * u
	var force: float = 1.5 * smoothstep(0.0, 0.3, u) if GameState.camera_shake_enabled else 0.0
	end.sway = Vector2(sin(_t * 41.0), 0.7 * sin(_t * 53.0 + 1.0)) * force
	if end.grab >= 1.0 and not _gripped:
		SfxPlayer.play("drive_grip")
	_gripped = end.grab >= 1.0
	# 당기는 동안 VEIL 이 말을 한다. 글은 손과 함께 나아가므로 뽑히는 순간에는 늘 말을 하던 중이다
	if _p > 0.10 and _cut_line == null:
		_cut_line = _tell(VeilDialogue.DRIVE_PULL, 600.0)
	if _cut_line != null:
		_heard = maxf(_heard, (_p - 0.10) / 0.90)
		_cut_line.scrub(_heard * CUT_AT)
	if _p >= 1.0:
		_cut()

func _cut() -> void:
	part = "dark"
	_t = 0.0
	_lit = 0.0
	for c in _talk.get_children():
		(c as CanvasItem).hide()
		c.queue_free()
	_line = null
	SfxPlayer.play("drive_out")

func _wait_dark() -> void:
	end.up = lerpf(TUG, OUT, 1.0 - exp(-_t * 18.0))      # 걸려 있던 것이 풀리며 훅 빠진다
	end.lift = smoothstep(0.0, 1.0, (_t - RAISE_AT) / RAISE)
	end.sway = _held_sway() * end.lift
	if _t >= WAKE_AT and _voice <= 0.0:
		_voice = 0.001
		SfxPlayer.play("veil_take", -4.0)
	_lit = smoothstep(0.0, 1.0, (_t - VISOR_AT) / 0.6)
	if _t >= TALK_AT:
		part = "talk"
		_lines = VeilDialogue.DRIVE_BACK
		_build_next()
		_advance()

# 손에 든 것은 아주 조금 흔들린다
func _held_sway() -> Vector2:
	return Vector2(2.4 * sin(_t * 0.83), 1.8 * sin(_t * 1.27 + 0.6)) if GameState.camera_shake_enabled else Vector2.ZERO

# 드라이브의 빛. 꽂혀 있는 동안은 고르고, 뽑으면 꺼지고, 돌아온 다음에는 VEIL 의 목소리를 따라 오르내린다
func _glow(delta: float) -> void:
	match part:
		"dark":
			var back: float = clampf((_t - WAKE_AT) / WAKE, 0.0, 1.0)
			end.live = maxf(0.0, 1.0 - _t / 0.06) if _t < WAKE_AT else 0.8 * back * back
		"talk", "leave":
			var say: bool = _line != null and is_instance_valid(_line) and _line.typing()
			var goal: float = 0.62 + 0.38 * sin(_t * 15.0) * sin(_t * 6.1 + 1.0) if say else 0.12
			_voice = lerpf(_voice, goal, 1.0 - exp(-delta * (16.0 if say else 5.0)))
			end.live = 0.76 + 0.60 * _voice
		_:
			end.live = 1.0

func _keep_hum(delta: float) -> void:
	if _hum == null:
		if _hum_db <= -60.0 or part == "dark":
			return
		var got: Array = SfxPlayer.loop("hum_cyan")
		if got.is_empty():
			return
		_hum = AudioStreamPlayer.new()
		_hum.stream = got[0]
		_hum.volume_db = -60.0
		_hum.set_meta("more", float(got[1]))
		add_child(_hum)
		_hum.play()
	var want: float = _hum_db + float(_hum.get_meta("more")) + SfxPlayer.room_db()
	if part == "dark" and _t < WAKE_AT:
		want = -80.0
	_hum.volume_db = move_toward(_hum.volume_db, want, delta * (900.0 if want <= -80.0 else 50.0))

# ── 돌아온 다음 ───────────────────────────────────────────

func _advance() -> void:
	if _at >= _lines.size():
		part = "leave"
		_t = 0.0
		_next.queue_free()
		_next = null
		if _line != null and is_instance_valid(_line):
			_line.leave(0.3)
		return
	var e: Dictionary = _lines[_at]
	_at += 1
	_line = _tell(str(e["text"]), float(e["dur"]))
	_wait = float(e["dur"]) + 0.8
	if bool(e.get("seek", false)):
		_seek = 0.0
		_wait = maxf(_wait, SEEK + 0.5)
	elif _seek >= 0.0 and _seek < SEEK:
		_seek = SEEK      # 찾는 것을 기다리지 않고 넘겼다

func _hear(delta: float) -> void:
	end.sway = _held_sway()
	_wait -= delta
	if _key.tick(delta) and not (is_instance_valid(_line) and _line.hurry()):
		_wait = 0.0
	if _wait <= 0.0:
		_advance()

# 고르는 화면의 드라이브가 놓이는 자리와 크기로 되돌아가며 바이저가 물러난다. 그 위로 고르는 화면이 떠오른다
func _leave_it() -> void:
	var u: float = smoothstep(0.0, 1.0, _t / LEAVE)
	end.held_k = lerpf(1.5, 1.0, u)
	end.sway = _held_sway() * (1.0 - u)
	_lit = 1.0 - u
	if _t >= LEAVE:
		part = "over"
		done.emit()

func _build_next() -> void:
	var touch: bool = OrientationGuard.is_touch_device()
	if touch:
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
	_next.offset_right = -24.0 - skip_room
	_next.offset_left = _next.offset_right
	_next.offset_bottom = -20.0 if not touch else -104.0      # 폰의 자막은 넓어서 오른쪽 아래까지 온다
	_next.offset_top = _next.offset_bottom
	add_child(_next)

# ── 제 신호가 나오는 곳을 찾는 조준틀 ─────────────────────

func _draw_mark() -> void:
	if _seek < 0.0:
		return
	var to: Rect2 = end.drive_on_screen().grow(14.0)
	var u: float = clampf(_seek / SEEK, 0.0, 1.0)
	var r: Rect2 = _swept(u, to)
	VisorPane.corners(_mark, r, 1.0 if u < 1.0 else 1.0 + 0.25 * maxf(0.0, 1.0 - (_seek - SEEK) / 0.25), Color(UiKit.VEIL, minf(1.0, _seek / 0.2)))
	if u >= 1.0 and not _locked:
		_locked = true
		SfxPlayer.play("lamp_lit", -3.0, 1.25)
		_tag = VisorPane.small(UiKit.VEIL, 10.0, 3.0)
		_tag.fill = 0.84
		_tag.arm = 0.0
		_tag.body.add_child(VisorPane.named(UiKit.label("VEIL", UiKit.SAID, UiKit.VEIL, UiKit.SAY), UiKit.VEIL, UiKit.SAID))
		_visor.add_child.call_deferred(_tag)
	if _tag != null and is_instance_valid(_tag):
		_tag.position = Vector2(to.position.x, to.position.y - _tag.size.y - 10.0)

func _swept(u: float, last: Rect2) -> Rect2:
	var view: Vector2 = get_viewport_rect().size
	var was := Rect2()
	var from: float = 0.0
	for e: Array in SWEEP:
		var now := Rect2(Vector2(float(e[1]), float(e[2])) * view, Vector2(float(e[3]), float(e[4])) * view)
		if u <= float(e[0]):
			return _between(was, now, (u - from) / maxf(float(e[0]) - from, 0.001)) if float(e[0]) > 0.0 else now
		was = now
		from = float(e[0])
	return _between(was, last, (u - from) / (1.0 - from))

static func _between(a: Rect2, b: Rect2, u: float) -> Rect2:
	var k: float = smoothstep(0.0, 1.0, u)
	return Rect2(a.position.lerp(b.position, k), a.size.lerp(b.size, k))

# 터치 기기에서는 화면의 어디를 눌러도 뽑는다. 마우스로 누르는 사람도 받아 준다
func _input(event: InputEvent) -> void:
	if part in ["find", "ask"]:
		if event is InputEventScreenTouch:
			_touch = event.pressed
		elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_touch = event.pressed
