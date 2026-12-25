class_name DrillHangar
extends DrillStage

# 마지막 방, 격납고. 갑옷을 다 잃은 보스가 알맹이만 남아 빨라진다. 세 번 잇달아 내려치고 조금 길게 박힌다.
# 새로 배울 것은 없다. 보스는 여전히 요원이 있던 곳에 내려앉으므로, 바닥의 증기 분출구 둘과 승강기 밑의 전극으로 끌어들이면 붙들린다.
# 체력이 다하면 요원을 끌어안고 터지려고 3초 동안 쫓아온다. 벗어나면 보스만 터진다. 걸리면 하트 하나를 잃지만 쓰러지지는 않는다.

const DROP: Vector2 = Vector2(1420.0, 1220.0)
const VENTS: Array[float] = [480.0, 1720.0]
const POLES: Vector2 = Vector2(1000.0, 1200.0)
const BITE: int = 36                     # 장치에 한 번 걸릴 때 깎이는 체력
const HOLD: float = 1.8

var hits: int = 0
var vents: Array[DecoyTrap] = []
var poles: DrillPoles = null
var _dark: ColorRect = null              # 폰에서만 깐다

func furnish() -> void:
	for n in host.get_children():                # 방이 하나뿐인 경로에는 DrillRooms.dress 가 닿지 않는다. 떠 있는 보상은 여기서 치운다
		if n.get_script() != null and (n.get_script() as Script).resource_path.ends_with("/ExpOrb.gd"):
			n.queue_free()
	for x in VENTS:
		vents.append(DecoyTrap.vent(host, Vector2(x, host.GROUND_Y)))
	poles = DrillPoles.new()
	poles.setup(POLES.x, POLES.y, host.GROUND_Y)
	host.add_child(poles)
	if BakedDevice.here("hazard"):
		DeviceBaked.arc(poles, poles.half, -2)
	poles.live = true

# 이 방은 바닥이 그림의 맨 밑에 있어서, 폰에서는 바닥에 선 요원과 보스가 단추에 가린다. 화면을 그만큼 내려 바닥을 단추 위로 올리고,
# 방의 그림이 끝나는 곳 밑은 같은 어둠으로 이어 칠한다.
func _fit_camera() -> void:
	var cam: Camera2D = host.camera
	if OrientationGuard.is_touch_device() and is_instance_valid(cam) and cam.is_inside_tree():
		cam.limit_bottom = roundi(host.GROUND_Y + Stage.TOUCH_FLOOR / cam.zoom.y)
		if _dark == null:
			_dark = ColorRect.new()
			_dark.color = Color(0.011, 0.015, 0.019)     # BakedRoom._under 와 같은 색
			_dark.position = Vector2(-600.0, host.GROUND_Y + 40.0)
			_dark.size = Vector2(host._world_size.x + 1200.0, 600.0)
			_dark.z_index = BakedRoom.BOTTOM - 1
			_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			host.add_child(_dark)
			_dark.tree_exiting.connect(func() -> void: RenderingServer.global_shader_parameter_set("view_lift", 0.0))
	super()

# 방의 원근은 PC 와 같아야 한다. 화면을 내린 만큼을 방의 셰이더에 알려 준다(Stage._show_lift 와 같은 값).
func run(_delta: float) -> void:
	if _dark == null:
		return
	var cam: Camera2D = host.camera
	var usual: float = host._world_size.y - host.get_viewport().get_visible_rect().size.y * 0.5 / cam.zoom.y
	RenderingServer.global_shader_parameter_set("view_lift", maxf(0.0, cam.get_screen_center_position().y - usual))

func enter_boss(again: bool) -> void:
	if not await rest(0.6 if not again else 0.25):
		return
	boss.fury = true
	boss.drop_in(DROP, 0.26)
	SfxPlayer.play_at("cover_break", Vector2(DROP.x, sky()), 1.0, 0.7, "boss_burst")
	engage()
	if await rest(1.0):
		say("core", "SENTINEL의 갑옷이 모두 떨어졌습니다. 몸이 가벼워져서 더 빠릅니다.", 3.2)

func hint() -> String:
	return "김이 새는 바닥이나 푸른 불꽃이 튀는 두 기둥 사이에 서 있다가 비키십시오. SENTINEL이 거기에 내려앉으면 붙들립니다."

func on_slam(at: Vector2, _hit: bool) -> bool:
	for v in vents:
		if v.holds(at):
			_scald(v)
			return true
	if poles.holds(at):
		hits += 1
		shock(poles, BITE, HOLD)
		return true
	return false

# 분출구의 김이 보스를 떠받쳐 붙들어 둔다.
func _scald(v: DecoyTrap) -> void:
	hits += 1
	v.fire(HOLD, boss)
	boss.strike(BITE, HOLD)
	var mid: Vector2 = boss.global_position
	Fx.explosion(host, mid, 100.0)
	Fx.shockwave(host, v.position, 300.0, Color(1.0, 0.80, 0.62))
	Fx.spark_shower(host, mid, 2.0)
	Fx.shards(host, mid, Color(0.62, 0.66, 0.74), 1.6, host.GROUND_Y - mid.y)
	SfxPlayer.play_at("bomb_explode", mid, 1.0, 0.9, "boss_slam")
	quake(15.0, 0.5)
	freeze(0.10, 0.4, 0.3)

func _let_go() -> void:
	for v in vents:
		v.let_go()
	poles.rest()

func on_free() -> void:
	_let_go()
	super()

# ─── 끝 ───

func on_last() -> void:
	done = true
	_later.clear()
	_let_go()
	for v in vents:
		v.dead = true
	SfxPlayer.play_at("boss_self_destruct_alarm", boss.global_position)
	SfxPlayer.play_at("boss_phase_change", boss.global_position, -2.0, 0.85)
	Fx.explosion(host, boss.global_position, 110.0)
	quake(12.0, 0.45)
	freeze(0.14)
	hush_music(-10.0, 3.0)
	say("last", "SENTINEL이 곧 터집니다. 붉은 원에서 벗어나십시오.", 2.8, true)

func on_burst(at: Vector2, caught: bool) -> void:
	var p := host.player as Player
	var away: float = 1.0 if p.global_position.x >= at.x else -1.0
	_later.clear()
	host.subtitles.hush()                        # 터지는 순간에는 글을 모두 치운다
	var b: float = DrillBoss.BLAST
	Fx.explosion(host, at, b * 1.25)
	Fx.chain_blast(host, Vector2(at.x, minf(at.y, host.GROUND_Y - b * 0.62)), b * 1.15)     # 잇달아 터지는 불꽃이 바닥 밑에 그려지지 않게 들어 올린다
	Fx.shockwave(host, at, b * 2.4, Color(1.0, 0.72, 0.42))
	Fx.shards(host, at, Color(0.62, 0.66, 0.74), 2.8, Fx.ground_below(host, at, 1400.0))
	Fx.spark_shower(host, at, 3.0)
	Fx.rubble(host, Vector2(at.x, host.GROUND_Y), 2.8)
	FxLight.flash(at, Color(1.0, 0.72, 0.42), 5.0, 1500.0, 1.4, 90.0, 2.6)
	SfxPlayer.play_at("bomb_explode", at, 4.0, 0.66, "boss_slam")
	SfxPlayer.play("boss_death", 0.0, 0.9)
	quake(26.0, 1.2)
	hush_music(-30.0, 6.0)
	if caught:
		if GameState.player_hp > 1:
			p.invuln = 0.0
			p.take_hit(1)
		else:
			p.damaged.emit()
		p.apply_knockback(Vector2(away * 380.0, -330.0), 0.4)
	elif p.global_position.distance_to(at) < b + 420.0:
		p.apply_knockback(Vector2(away * 330.0, -330.0), 0.42)
	freeze(0.12, 0.24, 1.0)
	for i in 3:                                  # 파편이 흩어지며 한 번씩 더 터진다
		if not await rest(0.10 + 0.05 * float(i)):
			return
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var spot := Vector2(at.x + side * (110.0 + 60.0 * float(i)), at.y - 70.0 + 22.0 * float(i))
		Fx.explosion(host, spot, 130.0 - 18.0 * float(i))
		Fx.shockwave(host, spot, 210.0, Color(1.0, 0.62, 0.34))
		SfxPlayer.play_at("bomb_explode", spot, -2.0, 0.95 + 0.12 * float(i), "drill_after%d" % i)
		quake(14.0, 0.5)
	if await rest(1.9):
		go("end")
