class_name TrialHall
extends StageHall

# 방 하나가 통째로 한 장면인 대본이면 어디서나 쓰는 것을 모았다. 화면 흔들림과 멈칫, 음악 낮추기, 말을 한 줄씩 내보내는 일, 쓰러졌을 때의 어둠이다.
# 싸움의 규칙은 이것을 물려받은 쪽이 적는다(scripts/final/FinalStage.gd). 쓰러졌을 때의 어둠과 다시 여는 일은 시험판만 쓴다. 본편은 제 사망 화면을 쓴다.

const DAWN: float = 0.18                 # 방을 새로 열 때 어둠이 걷히는 시간
const STALE: float = 3.0                 # 이만큼 기다린 말은 버린다

var falling: bool = false                # 요원이 쓰러졌다. 방을 새로 열 때까지 아무것도 움직이지 않는다
var _t: float = 0.0
var _next: Array = []                    # 앞의 말이 사라지면 꺼낼 말 [누구, 글, 초, 급한가, 기다릴 시간]
var _later: Array = []                   # 말하는 중에 생긴 말 [이름, 누구, 글, 초, 버릴 때]
var _hush: float = 0.0
var _saying: String = ""                 # 지금 나오는 말의 이름
var _about: Dictionary = {}              # 말의 이름 → 그 말이 가리키는 것
var _other: float = 0.0                  # 옛 VEIL 이 말하고 있는 남은 시간. 그동안 VEIL 의 얼굴이 그쪽을 본다
var _duck: float = 0.0                   # 음악을 낮춘 정도(dB)
var _duck_to: float = 0.0
var _thaw: Tween = null                  # 느린 화면이 풀리는 중
var _frost: int = 0                      # 몇 번째로 건 느린 화면인가

# ─── 물려받은 쪽이 채우는 것 ───

# 이미 한 말을 적어 두는 사전. 방을 새로 열어도 남아야 한다.
func told() -> Dictionary:
	return {}

# 이 말이 지금 화면에 떴다. 밀려 있다가 버려진 말에는 부르지 않는다.
func spoke(_key: String) -> void:
	pass

# 쓰러진 다음에 방을 새로 연다.
func reopen() -> void:
	pass

# 옛 VEIL 의 말이 들려오는 자리(월드). 모르면 INF 이고, 그때는 VEIL 의 얼굴이 화면 가운데를 본다.
func rival_at() -> Vector2:
	return Vector2.INF

# ─── 화면 ───

func clock() -> float:
	return _t

# 매 프레임 부른다. 흔들림과 음악과 말이 여기서 나아간다.
func pass_time(delta: float) -> void:
	_t += delta
	_duck_music(delta)
	_speak(delta)

func _duck_music(delta: float) -> void:
	_duck = move_toward(_duck, _duck_to, delta * (90.0 if _duck_to < _duck else 14.0))
	BgmPlayer.set_extra_attenuation_db(_duck)

func quake(px: float, secs: float) -> void:
	host.quake(px, secs, _t)

# 잠깐 멈춰 맞은 느낌을 싣고, 이어서 slow 배의 빠르기로 long 초 동안 보여 준 다음 풀어 준다. 초는 모두 실제 시간이다.
# 앞에 건 것이 남아 있으면 끊고 새로 시작한다. 요원이 방금 맞아 느려져 있던 것도 같다. 남겨 두면 그쪽이 도중에 속도를 되돌려 큰 박자가 짧아진다.
func freeze(secs: float, slow: float = 1.0, long: float = 0.0) -> void:
	if falling:
		return
	_frost += 1
	var mine: int = _frost
	if _thaw != null:
		_thaw.kill()
	host.player.call("cancel_hit_slowmo")
	Engine.time_scale = 0.04
	if not await _beat(secs) or falling or mine != _frost:
		return
	Engine.time_scale = slow
	if long <= 0.0:
		return
	if not await _beat(long) or falling or mine != _frost:
		return
	_thaw = host.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_thaw.tween_property(Engine, "time_scale", 1.0, 0.30)

# 느린 화면을 세는 초. 방이 멈춘 동안에도 센다. 그러지 않으면 바로 그때 뜬 레벨업 카드나 메뉴가 끝까지 느리게 움직인다.
func _beat(secs: float) -> bool:
	await host.get_tree().create_timer(secs, true, false, true).timeout
	return is_instance_valid(host) and host.is_inside_tree()

# 늦춘 속도와 상관없이 secs 초를 기다린다.
func real(secs: float) -> bool:
	await host.get_tree().create_timer(secs, false, false, true).timeout
	return host.is_inside_tree()

# 음악을 db 만큼 낮췄다가 secs 초 뒤에 되돌린다. 큰 장면 뒤의 정적에 쓴다.
func hush_music(db: float, secs: float) -> void:
	_duck_to = db
	if await rest(secs):
		_duck_to = 0.0

# 화면의 왼쪽 끝과 오른쪽 끝(월드 x). 폰에서는 방보다 넓다.
func view_x() -> Vector2:
	var half: float = host.get_viewport().get_visible_rect().size.x * 0.5 / host.camera.zoom.x
	var mid: float = host.camera.get_screen_center_position().x
	return Vector2(mid - half, mid + half)

# 체력과 자막은 남기고 방만 덮는 어둠.
func cover(a: float) -> ColorRect:
	var layer := CanvasLayer.new()
	layer.layer = 17
	host.add_child(layer)
	var veil := ColorRect.new()
	veil.color = Color(0.012, 0.018, 0.028, a)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(veil)
	return veil

func dawn() -> void:
	var veil: ColorRect = cover(1.0)
	var tw: Tween = veil.create_tween()
	tw.tween_property(veil, "color:a", 0.0, DAWN)
	tw.tween_callback(veil.get_parent().queue_free)

# ─── 쓰러지고 다시 서기 ───

func collapse() -> void:
	if falling:
		return
	falling = true
	_later.clear()
	_next = []
	_clear_words()
	for c in host.get_children():          # 맞은 순간 가장자리에 도는 붉은 빛은 느려진 동안 함께 늘어난다
		if c is CanvasLayer and c.layer == 35:
			c.queue_free()
	host._death_beat_active = true
	host.player.call("cancel_hit_slowmo")
	Engine.time_scale = 0.22
	var veil: ColorRect = cover(0.0)
	if not await real(0.48):
		return
	veil.create_tween().set_ignore_time_scale(true).tween_property(veil, "color:a", 1.0, 0.14)
	if not await real(0.18):
		return
	reopen()

# ─── 말 ───
# 같은 말을 두 번 하지 않는다. 한 번에 한 줄만 띄우고, 말하는 중에 생긴 말은 끝나기를 기다렸다가 너무 늦었으면 버린다.
# urgent 는 때를 놓치면 소용없는 말이다. 하던 말을 거두고 바로 나온다. who 가 "rival" 이면 옛 VEIL 의 말이다.

func say(key: String, line: String, secs: float, urgent: bool = false, who: String = "veil") -> void:
	if told().has(key):
		return
	told()[key] = true
	if falling or (_hush > 0.0 and not urgent):
		_later.append([key, who, line, secs, _t + STALE])
		return
	_next = [who, line, secs, urgent, 0.17 if _hush > 0.0 else 0.0]
	_hush = secs + 0.6
	_saying = key
	_other = 0.0
	_clear_words()

func speaking() -> bool:
	return _hush > 0.0

# VEIL 이 이 말을 할 때 얼굴에서 실을 뻗어 이것을 짚게 한다. 말을 하기 전에 불러 둔다.
func point_out(key: String, what: Node2D) -> void:
	_about[key] = what

# 이 말이 지금 나오고 있는가.
func saying(key: String) -> bool:
	return speaking() and _saying == key

# 옛 VEIL 의 말. 보통은 자막창에 뜬다. 최종 보스의 방은 큰 글씨로 띄운다(FinalStage).
func _other_says(line: String, secs: float) -> void:
	host.subtitles._show_rival_subtitle(line, secs)

# 떠 있는 말을 거둔다.
func _clear_words() -> void:
	host.subtitles.hush()

# 하던 말과 밀린 말을 모두 거둔다.
func silence() -> void:
	_next = []
	_later.clear()
	_hush = 0.0
	_other = 0.0
	_clear_words()

# 이 말만 거둔다. 말이 가리키던 것을 지나쳤을 때 쓴다. 다른 말이 나오는 중이면 그 말은 그대로 둔다.
func unsay(key: String) -> void:
	_later = _later.filter(func(q: Array) -> bool: return str(q[0]) != key)
	if saying(key):
		_next = []
		_hush = 0.17                         # 사라지는 동안에는 다음 말을 겹쳐 띄우지 않는다
		_saying = ""
		_other = 0.0
		_clear_words()

# 다른 목소리가 끼어들었다. 듣는 동안 VEIL 은 눈빛을 낮추고 그쪽을 본다.
func _listen(delta: float) -> void:
	if _other <= 0.0:
		return
	_other = maxf(0.0, _other - delta)
	var from: Vector2 = rival_at()
	VeilFace.listen(host.get_viewport().get_canvas_transform() * from if from.is_finite() else host.get_viewport().get_visible_rect().size * Vector2(0.5, 0.4))

func _speak(delta: float) -> void:
	_hush = maxf(0.0, _hush - delta)
	_listen(delta)
	if not _next.is_empty():
		_next[4] = float(_next[4]) - delta
		if float(_next[4]) <= 0.0:
			if str(_next[0]) == "rival":
				_other_says(str(_next[1]), float(_next[2]))
				_other = float(_next[2]) + 0.5
			else:
				host.subtitles._show_veil_subtitle(str(_next[1]), float(_next[2]), false, bool(_next[3]))
				var what: Variant = _about.get(_saying)
				if is_instance_valid(what):
					host.get_tree().call_group("veil_sight", "point", what, minf(float(_next[2]), 3.4))
			_next = []
			spoke(_saying)
	while _hush <= 0.0 and not _later.is_empty():
		var q: Array = _later.pop_front()
		told().erase(q[0])
		if _t <= float(q[4]):
			say(str(q[0]), str(q[2]), float(q[3]), false, str(q[1]))
