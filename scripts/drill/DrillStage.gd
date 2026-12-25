class_name DrillStage
extends StageDecoy

# 지나온 방들이 보스를 부수는 시험판의 방 하나. DrillTrial 이 연 방에서만 StageDecoy.of 가 이것을 물려받은 방마다의 스크립트를 세운다.
# 여기에는 어느 방에나 있는 것만 둔다: 싸움터의 양 끝, 닫힌 출구, 보스의 체력 막대, 화면 흔들림과 멈칫, VEIL 의 말, 쓰러지고 다시 서기.
#
# 싸움의 규칙은 한 문장이다. 보스는 언제나 요원이 있는 곳으로 곧장 온다(DrillBoss). 방마다 장치가 하나 있고, 보스가 거기까지 따라오면 부서진다.
# 방의 일이 끝나면(clear_room) 출구가 열린다. 쓰러지면 그 방의 처음에서 다시 선다. 방을 새로 여는 것이라 장치도 모두 제자리로 돌아온다.

const DAWN: float = 0.18                 # 방을 새로 열 때 어둠이 걷히는 시간
const LATE: float = 20.0                 # 보스가 온 뒤로 이만큼 장치를 쓰지 못하면 VEIL 이 방법을 짚어 준다
const FALLS: int = 2                     # 같은 방에서 이만큼 쓰러져도 짚어 준다
const STALE: float = 3.0                 # 이만큼 기다린 말은 버린다

static var live: DrillStage = null

var boss: DrillBoss = null
var falling: bool = false
var done: bool = false                   # 이 방의 일이 끝났다. 출구가 열려 있다
var here: Dictionary = {}                # 이 방을 적은 자료(DrillRooms.ROOMS)
var span: Vector2 = Vector2.ZERO
var aim_hp: int = 0                      # 보스의 체력이 여기까지 내려가면 총만으로 이 방의 고리를 떼어 낸 것이다
var _t: float = 0.0
var _fight_t: float = -1.0               # 보스가 온 뒤로 흐른 시간. 오기 전에는 음수다
var _bar: BossBar = null
var _goal: Area2D = null
var _door: DrillDoor = null
var _ends: Array[StaticBody2D] = []      # 싸움터의 양 끝을 막은 벽
var _quake: Vector3 = Vector3.ZERO       # 화면 흔들림. 크기, 남은 시간, 처음 시간
var _slow: float = 1.0                   # 멈칫이 끝난 뒤에 돌아갈 빠르기
var _later: Array = []
var _next: Array = []                    # 앞의 말이 사라지면 꺼낼 말 [글, 초, 급한가, 기다릴 시간]
var _hush: float = 0.0
var _duck: float = 0.0                   # 음악을 낮춘 정도(dB)
var _duck_to: float = 0.0

# ─── 방마다 다른 것 ───

# 방의 장치를 놓는다. 요원과 카메라가 다 선 뒤에 부른다.
func furnish() -> void:
	pass

# 매 프레임.
func run(_delta: float) -> void:
	pass

# 보스가 이 방에 들어온다. again 은 쓰러진 뒤에 다시 여는 것이라 짧게 하라는 뜻이다.
func enter_boss(_again: bool) -> void:
	pass

# 요원이 숨은 곳을 들여다볼 자리. 숨지 않았으면 INF 다(DrillBoss 가 물리 프레임마다 묻는다).
func peek_at(_p: Player) -> Vector2:
	return Vector2.INF

# 보스가 바닥을 쳤다. 이 방의 장치에 걸렸으면 참을 준다.
func on_slam(_at: Vector2, _hit: bool) -> bool:
	return false

# 알맹이까지 다한 보스가 요원을 쫓아온다. 그리고 터진다(마지막 방).
func on_last() -> void:
	pass

func on_burst(_at: Vector2, _caught: bool) -> void:
	pass

# 출구가 열렸다.
func opened() -> void:
	pass

# 장치에 걸려 있던 보스가 풀려날 때가 됐다.
func on_free() -> void:
	if done:
		boss.flee()
	else:
		boss._come_again()

# 보스가 요원에게 가려면 먼저 거쳐야 하는 자리와 그때의 빠르기(x, y, 빠르기). 곧장 갈 수 있으면 INF 다.
func via(_p: Player) -> Vector3:
	return Vector3.INF

# 보스가 요원의 옆에서 기다릴 수 있는 너비(왼쪽 끝, 오른쪽 끝)
func reach(_p: Player) -> Vector2:
	return Vector2(span.x + 90.0, span.y - 80.0)

# 지금은 보스가 몸을 낮추지 않는가. 이미 시작한 내려치기는 멈추지 않는다.
func high() -> bool:
	return false

# 요원이 선 바닥이 down 일 때 보스가 이보다 낮게 떠 있지 않을 높이(월드 y). down 을 그대로 주면 보스가 알아서 고른다.
func perch(down: float) -> float:
	return down

# 총만으로 이 방의 고리를 떼어 냈다. 보스가 달아난다.
func on_worn() -> void:
	boss.flee()
	clear_room(1.1)

# 오래 헤매는 요원에게 VEIL 이 짚어 주는 말.
func hint() -> String:
	return ""

# ─── 방을 여는 일 ───

func place() -> bool:
	here = DrillRooms.ROOMS[DrillRun.at]
	span = here["span"]
	boss = DrillBoss.new()
	boss.stage = self
	boss.position = Vector2((span.x + span.y) * 0.5, sky() - 400.0)
	host.add_child(boss)
	aim_hp = -1 if DrillRun.is_last() else maxi(boss.hp - DrillRun.CELL * int(here["rings"]), DrillRun.CORE)
	return true

func open_room() -> bool:
	live = self
	_ends = [_wall(span.x), _wall(span.y + 30.0)]
	_shut_exit()
	host.terrain._hide_hint_shown = true          # 대피 칸에 숨는 법은 시작 카드의 단추 안내에 적혀 있다
	var marks: Array = []
	for i in DrillRun.RINGS:
		marks.append(float(DrillRun.CORE + DrillRun.CELL * i) / float(DrillRun.TOUGH))
	_bar = BossBar.of("SENTINEL", Color(1.0, 0.62, 0.58), Color(0.95, 0.30, 0.30), marks)
	host.hud.strip.add_child(_bar)
	host.hud.strip.move_child(_bar, 0)
	_bar.fill.size.x = BossBar.W * float(boss.hp) / float(DrillRun.TOUGH)
	if DrillRun.at == 0 and DrillRun.falls == 0 and DrillRun.secs == 0.0:
		BgmPlayer.seek_current(25.0)              # 이 곡의 앞 25초는 조용한 쌓기다. 바로 싸우므로 건너뛴다
	_trim_hud()
	_fit_camera()
	host.get_viewport().size_changed.connect(_fit_camera)
	var p := host.player as Player
	p.damaged.connect(func() -> void:
		DrillRun.hurt += 1
		quake(7.0, 0.26))
	if not DrillRun.is_last():
		var r: Dictionary = DrillRooms.ROOMS[DrillRun.at + 1]
		RoomPages.want(RoomPages.needs(str(r["route"]), int(r["seg"])))      # 웹에서는 싸우는 동안 다음 방의 그림을 받아 둔다
	furnish()
	_dawn()
	enter_boss(DrillRun.tries > 0)
	return true

func _exit_tree() -> void:
	if live == self:
		live = null
		Engine.time_scale = 1.0
		BgmPlayer.set_extra_attenuation_db(0.0)

# 요원이 싸움터 밖으로 나가지 못하게 막는 벽(가로 60). 그림은 방마다 놓는다.
func _wall(x: float) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(60.0, 3000.0)
	col.shape = box
	body.add_child(col)
	body.position = Vector2(x, host.GROUND_Y - 1200.0)
	host.add_child(body)
	return body

# 싸움터의 왼쪽 끝을 막는 빛 차단막. 훈련장의 것이라 요원만 막는다.
func barrier(tall: float) -> void:
	var at := Vector2(span.x + 4.0, host.GROUND_Y - tall)
	DeviceArt.gate_emitters(host, at, tall, -2)
	var field: Node2D = DeviceArt.gate_field(host, tall)
	field.position = at
	field.z_index = -2
	field.modulate = DeviceArt.DANGER

# 체력과 VEIL 의 얼굴만 남긴다. 경험치와 점수와 스테이지 번호는 이 판에 없다.
func _trim_hud() -> void:
	var h: StageHud = host.hud
	for c: Control in [h.xp_bar.get_parent(), (h.slots["fire_boost"] as Control).get_parent(), h.stage_label.get_parent(), h.score_label, h.trust_mark]:
		c.visible = false
	for c in h.hp_hearts.get_parent().get_children():
		(c as Control).visible = c == h.hp_hearts

# 카메라를 싸움터에 가둔다. 화면이 싸움터보다 넓으면(폰) 막힌 끝의 바깥까지 보여 준다. 방의 그림은 거기까지 이어져 있다.
func _fit_camera() -> void:
	if not is_instance_valid(host.camera) or not host.camera.is_inside_tree():
		return
	var wide: float = host.get_viewport().get_visible_rect().size.x / host.camera.zoom.x
	host.camera.limit_left = int(maxf(0.0, minf(span.x, span.y - wide)))
	host.camera.limit_right = int(span.y)
	host.camera.reset_smoothing()

# ─── 출구 ───

# 보스가 이 방에 있는 동안 출구는 내려온 셔터로 막혀 있다.
func _shut_exit() -> void:
	for n in host.get_children():
		if n is Area2D and (n as Area2D).body_entered.is_connected(host.stage_clear._on_goal_reached):
			_goal = n
			_goal.monitoring = false
	if _goal != null:
		_door = DrillDoor.new()
		_door.position = host.stage_clear._door
		host.add_child(_door)

# 이 방의 일이 끝났다. 셔터가 after 초 뒤에 올라간다.
func clear_room(after: float) -> void:
	if done:
		return
	done = true
	DrillRun.hp = mini(boss.hp, aim_hp)
	if not await rest(after) or falling:
		return
	if _door != null:
		_door.lift()
	if _goal != null:
		_goal.monitoring = true
	opened()

# 출구에 닿았다. 본편의 방 옮기기(StageClear._begin_segment_transition)와 같은 차례로 떠난다.
func finish() -> bool:
	host.subtitles.hush()
	GameState.restrict_combat_input = true
	(host.player as Player).clear_protect = true
	SfxPlayer.play("hatch_open")
	_walk_on()
	return true

func _walk_on() -> void:
	DrillRun.hp = mini(boss.hp, aim_hp) if is_instance_valid(boss) else DrillRun.hp
	if not DrillRun.is_last():
		var r: Dictionary = DrillRooms.ROOMS[DrillRun.at + 1]
		RoomPages.open(RoomPages.needs(str(r["route"]), int(r["seg"])))
	if not await host.stage_clear._leave(0.45):
		return
	if DrillRun.is_last():
		go("end")
	else:
		DrillRun.enter(DrillRun.at + 1)
		go("next")

# 재는 도구는 다음 방을 스스로 연다. 여기서 장면을 바꾸면 도구가 함께 사라진다.
func go(what: String) -> void:
	DrillRun.want = what
	if GameState.bot_headless:
		return
	if what == "end":
		(Trial.live as DrillTrial).over()
	else:
		SceneRouter.go(host.get_tree(), SceneRouter.STAGE)

# ─── 매 프레임 ───

func tick(delta: float) -> void:
	if live != self or falling:
		return
	_t += delta
	if is_instance_valid(boss):
		_bar.fill.size.x = BossBar.W * float(maxi(boss.hp, 0)) / float(DrillRun.TOUGH)
	if _fight_t >= 0.0 and not done:
		_fight_t += delta
		DrillRun.secs += delta
	if not host.goal_reached:
		run(delta)
	_shake(delta)
	_duck = move_toward(_duck, _duck_to, delta * (90.0 if _duck_to < _duck else 14.0))
	BgmPlayer.set_extra_attenuation_db(_duck)
	_speak(delta)

# 보스가 두 전극 사이에 내려앉아 감전된다.
func shock(q: DrillPoles, n: int, secs: float) -> void:
	q.burn(boss)
	boss.strike(n, secs)
	var mid: Vector2 = boss.global_position
	Fx.explosion(host, mid + Vector2(0.0, -10.0), 90.0)
	Fx.shockwave(host, Vector2(mid.x, host.GROUND_Y), 320.0, Fx.ARC_BLUE)
	Fx.spark_shower(host, mid, 2.4, Fx.ARC_BLUE)
	Fx.shards(host, mid, Color(0.62, 0.66, 0.74), 1.6, host.GROUND_Y - mid.y)
	FxLight.flash(mid, Fx.ARC_BLUE, 5.0, 900.0, 0.8, 80.0, 4.0)
	SfxPlayer.play_at("power_cut", mid, 3.0, 1.5, "drill_zap")
	SfxPlayer.play_at("lamp_break", mid, 2.0, 0.7)
	SfxPlayer.play_at("bomb_explode", mid, -1.0, 1.15, "boss_slam")
	quake(16.0, 0.6)
	freeze(0.10, 0.35, 0.35)

# 보스가 싸울 채비를 마쳤다.
func engage() -> void:
	_fight_t = 0.0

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

# 잠깐 멈춰 맞은 느낌을 싣고, 이어서 slow 배의 빠르기로 span 초 동안 보여 준 다음 풀어 준다. 초는 모두 실제 시간이다.
func freeze(secs: float, slow: float = 1.0, long: float = 0.0) -> void:
	if falling:
		return
	Engine.time_scale = 0.04
	if not await _real(secs) or falling:
		return
	Engine.time_scale = slow
	if long <= 0.0:
		return
	if not await _real(long) or falling:
		return
	var tw: Tween = host.create_tween().set_ignore_time_scale(true)
	tw.tween_property(Engine, "time_scale", 1.0, 0.30)

# 늦춘 속도와 상관없이 secs 초를 기다린다.
func _real(secs: float) -> bool:
	await host.get_tree().create_timer(secs, false, false, true).timeout
	return host.is_inside_tree()

# 음악을 db 만큼 낮췄다가 secs 초 뒤에 되돌린다. 큰 장면 뒤의 정적에 쓴다.
func hush_music(db: float, secs: float) -> void:
	_duck_to = db
	if await rest(secs):
		_duck_to = 0.0

# 화면에 보이는 가장 위(월드 y). 천장으로 드나드는 보스가 쓴다.
func sky() -> float:
	if not is_instance_valid(host.camera) or not host.camera.is_inside_tree():
		return host.GROUND_Y - 640.0
	return host.camera.get_screen_center_position().y - host.get_viewport().get_visible_rect().size.y * 0.5 / host.camera.zoom.y

func clock() -> float:
	return _t

# 마지막 방이 아니면 보스는 여기까지만 깎인다. 알맹이는 마지막 방의 몫이다.
func least() -> int:
	return 0 if DrillRun.is_last() else DrillRun.CORE * 4 / 5

# 고리 하나가 뜯겨 나갔다. 조각이 요원 쪽으로 튀어 올랐다가 바닥에 떨어져 남는다.
func on_shed(at: Vector2, ang: float) -> void:
	var s := DrillShard.new()
	s.position = at
	s.rotation = ang
	s.ground = host.GROUND_Y
	s.v = shed_way(at)
	s.spin = 9.0 * signf(s.v.x)
	host.add_child(s)

func shed_way(at: Vector2) -> Vector2:
	return Vector2(150.0 if at.x < (span.x + span.y) * 0.5 else -150.0, -720.0)

# 화면의 왼쪽 끝과 오른쪽 끝(월드 x).
func view_x() -> Vector2:
	var half: float = host.get_viewport().get_visible_rect().size.x * 0.5 / host.camera.zoom.x
	var mid: float = host.camera.get_screen_center_position().x
	return Vector2(mid - half, mid + half)

# ─── 쓰러지고 다시 서기 ───

func fall() -> bool:
	if boss == null:
		return false
	if not falling:
		falling = true
		DrillRun.tries += 1
		DrillRun.falls += 1
		_later.clear()
		_next = []
		host.subtitles.hush()
		for c in host.get_children():          # 맞은 순간 가장자리에 도는 붉은 빛은 느려진 동안 함께 늘어난다
			if c is CanvasLayer and c.layer == 35:
				c.queue_free()
		_beat()
	return true

func _beat() -> void:
	host._death_beat_active = true
	host.player.call("cancel_hit_slowmo")
	Engine.time_scale = 0.22
	var veil: ColorRect = _cover(0.0)
	if not await _real(0.48):
		return
	veil.create_tween().set_ignore_time_scale(true).tween_property(veil, "color:a", 1.0, 0.14)
	if not await _real(0.18):
		return
	DrillRun.open()
	go("again")

# 체력과 자막은 남기고 방만 덮는 어둠.
func _cover(a: float) -> ColorRect:
	var layer := CanvasLayer.new()
	layer.layer = 17
	host.add_child(layer)
	var veil := ColorRect.new()
	veil.color = Color(0.012, 0.018, 0.028, a)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(veil)
	return veil

func _dawn() -> void:
	var veil: ColorRect = _cover(1.0)
	var tw: Tween = veil.create_tween()
	tw.tween_property(veil, "color:a", 0.0, DAWN)
	tw.tween_callback(veil.get_parent().queue_free)

# ─── VEIL 의 말 ───
# 같은 말을 두 번 하지 않는다. 한 번에 한 줄만 띄우고, 말하는 중에 생긴 말은 끝나기를 기다렸다가 너무 늦었으면 버린다.
# urgent 는 때를 놓치면 소용없는 말이다. 하던 말을 거두고 바로 나온다.
func say(key: String, line: String, secs: float, urgent: bool = false) -> void:
	if DrillRun.told.has(key):
		return
	DrillRun.told[key] = true
	if falling or (_hush > 0.0 and not urgent):
		_later.append([key, line, secs, _t + STALE])
		return
	_next = [line, secs, urgent, 0.17 if _hush > 0.0 else 0.0]
	_hush = secs + 0.6
	host.subtitles.hush()

func _speak(delta: float) -> void:
	_hush = maxf(0.0, _hush - delta)
	if not _next.is_empty():
		_next[3] = float(_next[3]) - delta
		if float(_next[3]) <= 0.0:
			host.subtitles._show_veil_subtitle(str(_next[0]), float(_next[1]), false, bool(_next[2]))
			_next = []
	while _hush <= 0.0 and not _later.is_empty():
		var q: Array = _later.pop_front()
		DrillRun.told.erase(q[0])
		if _t <= float(q[3]):
			say(str(q[0]), str(q[1]), float(q[2]))
	if _hush <= 0.0 and not done and hint() != "" and _fight_t > 1.0 and (_fight_t > LATE or DrillRun.tries >= FALLS):
		say("hint%d" % DrillRun.at, hint(), 6.0)
