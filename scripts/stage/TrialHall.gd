class_name TrialHall
extends StageDecoy

# 시험판의 방이면 어디서나 쓰는 것을 모았다. 화면 흔들림과 멈칫, 음악 낮추기, 말을 한 줄씩 내보내는 일, 쓰러졌을 때의 어둠이다.
# 싸움의 규칙은 이것을 물려받은 쪽이 적는다(scripts/final/FinalStage.gd).

const DAWN: float = 0.18                 # 방을 새로 열 때 어둠이 걷히는 시간
const STALE: float = 3.0                 # 이만큼 기다린 말은 버린다

var falling: bool = false                # 요원이 쓰러졌다. 방을 새로 열 때까지 아무것도 움직이지 않는다
var _t: float = 0.0
var _quake: Vector3 = Vector3.ZERO       # 화면 흔들림. 크기, 남은 시간, 처음 시간
var _next: Array = []                    # 앞의 말이 사라지면 꺼낼 말 [누구, 글, 초, 급한가, 기다릴 시간]
var _later: Array = []                   # 말하는 중에 생긴 말 [이름, 누구, 글, 초, 버릴 때]
var _hush: float = 0.0
var _duck: float = 0.0                   # 음악을 낮춘 정도(dB)
var _duck_to: float = 0.0

# ─── 물려받은 쪽이 채우는 것 ───

# 이미 한 말을 적어 두는 사전. 방을 새로 열어도 남아야 한다.
func told() -> Dictionary:
	return {}

# 쓰러진 다음에 방을 새로 연다.
func reopen() -> void:
	pass

# ─── 화면 ───

func clock() -> float:
	return _t

# 매 프레임 부른다. 흔들림과 음악과 말이 여기서 나아간다.
func pass_time(delta: float) -> void:
	_t += delta
	_shake(delta)
	_duck = move_toward(_duck, _duck_to, delta * (90.0 if _duck_to < _duck else 14.0))
	BgmPlayer.set_extra_attenuation_db(_duck)
	_speak(delta)

func quake(px: float, secs: float) -> void:
	if GameState.camera_shake_enabled and px >= _quake.x * clampf(_quake.y / maxf(_quake.z, 0.01), 0.0, 1.0):
		_quake = Vector3(px, secs, secs)

func _shake(delta: float) -> void:
	if _quake.y > 0.0:
		_quake.y -= delta
		var u: float = clampf(_quake.y / _quake.z, 0.0, 1.0)
		host.camera.offset = Vector2(sin(_t * 71.0), sin(_t * 59.0 + 1.3)) * _quake.x * u * u
	else:
		host.camera.offset = Vector2.ZERO

# 잠깐 멈춰 맞은 느낌을 싣고, 이어서 slow 배의 빠르기로 long 초 동안 보여 준 다음 풀어 준다. 초는 모두 실제 시간이다.
func freeze(secs: float, slow: float = 1.0, long: float = 0.0) -> void:
	if falling:
		return
	Engine.time_scale = 0.04
	if not await real(secs) or falling:
		return
	Engine.time_scale = slow
	if long <= 0.0:
		return
	if not await real(long) or falling:
		return
	var tw: Tween = host.create_tween().set_ignore_time_scale(true)
	tw.tween_property(Engine, "time_scale", 1.0, 0.30)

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

# 체력과 VEIL 의 얼굴만 남긴다. 경험치와 점수와 스테이지 번호는 시험판에 없다.
func trim_hud() -> void:
	var h: StageHud = host.hud
	for c: Control in [h.xp_bar.get_parent(), (h.slots["fire_boost"] as Control).get_parent(), h.stage_label.get_parent(), h.score_label, h.trust_mark]:
		c.visible = false
	for c in h.hp_hearts.get_parent().get_children():
		(c as Control).visible = c == h.hp_hearts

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
	host.subtitles.hush()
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
	host.subtitles.hush()

func speaking() -> bool:
	return _hush > 0.0

# 하던 말과 밀린 말을 모두 거둔다.
func silence() -> void:
	_next = []
	_later.clear()
	_hush = 0.0
	host.subtitles.hush()

func _speak(delta: float) -> void:
	_hush = maxf(0.0, _hush - delta)
	if not _next.is_empty():
		_next[4] = float(_next[4]) - delta
		if float(_next[4]) <= 0.0:
			if str(_next[0]) == "rival":
				host.subtitles._show_rival_subtitle(str(_next[1]), float(_next[2]))
			else:
				host.subtitles._show_veil_subtitle(str(_next[1]), float(_next[2]), false, bool(_next[3]))
			_next = []
	while _hush <= 0.0 and not _later.is_empty():
		var q: Array = _later.pop_front()
		told().erase(q[0])
		if _t <= float(q[4]):
			say(str(q[0]), str(q[2]), float(q[3]), false, str(q[1]))
