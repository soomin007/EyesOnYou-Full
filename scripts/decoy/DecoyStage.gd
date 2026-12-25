class_name DecoyStage
extends StageDecoy

# 불 꺼진 격납고에서 보스를 꾀는 시험판의 진행. DecoyTrial 이 연 방에서만 StageDecoy.of 가 이것을 세운다.
# 맵은 본편의 격납고(route_lab)를 그대로 쓴다.
#
#   LIT     보스는 요원이 있는 자리를 내리찍는다. 붉은 고리와 0.7초를 여기서 배운다
#   DARK    VEIL 이 격납고의 불을 끊는다. 보스는 요원을 못 보고, VEIL 은 보스가 믿는 자리에 요원의 실루엣을 그린다.
#           총을 쏘면 실루엣이 그 자리로 옮겨 온다. 함정 위에서 쏘고 비키면 보스가 거기에 처박힌다.
#           한 번 처박히고 나면 보스가 피하는 버릇을 읽는다. 짚은 자리에는 점선으로 된 실루엣을 하나 더 그린다
#   FLARE   고압 데크에 처박히면 전기가 튀어 격납고가 환해진다. 보스가 요원을 보고 몰아치고, VEIL 이 다시 끈다
#   끝      체력이 다한 보스가 실루엣을 끌어안고 터진다. 못 벗어나면 하트를 하나 잃지만 쓰러지지는 않는다
#
# 어두울 때는 꾀를 내고 밝을 때는 손이 바쁘다. 쓰러지면 사망 화면으로 가지 않는다. 1초 안에 마지막으로 처박은 때로 돌아간다(fall).

enum Part { LIT, DARK, FLARE, OVER }

const SLAMS: int = 2                 # 밝을 때 이만큼 내리찍으면 불을 끈다
const RUSH: int = 3                  # 다시 환해졌을 때 몰아치는 횟수
const READS: int = 3                 # 함정을 한 번도 못 썼어도 어두울 때 이만큼 치고 나면 버릇을 읽는다
const BOSS_AT: Vector2 = Vector2(1100.0, 520.0)
const BOSS_BACK: Vector2 = Vector2(1240.0, 760.0)       # 어두운 구간을 다시 시작할 때 보스의 자리
const DECK_Y: float = 668.0
const WIRE: Vector3 = Vector3(1046.0, 1154.0, 1208.0)    # 승강기 밑의 고압 전선. 왼쪽 끝, 오른쪽 끝, 높이
const BERTH: float = 108.0           # 보스가 그 전선에서 비켜 떨어지는 거리

# 불이 꺼지는 차례(초). StageDark 의 레버보다 빠르다. 싸우는 중이라 오래 멈춰 세우지 않는다.
const FALL: float = 0.14
const REST: float = 0.40
const WAVE: float = 1700.0
const MUSIC_BACK: float = 1.0
const HUSH_DB: float = -14.0
const AFTER_DB: float = -3.0
const DAWN: float = 1.4              # 보스가 멈춘 뒤 불이 돌아오는 시간
const FLARE_UP: float = 0.26         # 전기가 튀어 환해지는 시간
const BLAZE: float = 1.3             # 보스가 터진 불빛이 가라앉는 시간

const ZOOM: Vector2 = Vector2(0.70, 0.85)       # 카메라가 물러나고 다가가는 끝
const ZOOM_TOUCH: float = 0.76       # 폰에서는 덜 물러난다. 요원이 너무 작아진다
const LATE: float = 20.0             # 어두울 때 이만큼 함정을 하나도 쓰지 못하면 VEIL 이 아직 써 보지 않은 것을 짚어 준다
const FALLS: int = 2                 # 어두운 구간에서 이만큼 쓰러져도 짚어 준다
const STALE: float = 3.0
const WASH: Color = Color(0.34, 0.39, 0.48)

var boss: DecoyBoss = null
var part: int = Part.LIT
var traps: Array[DecoyTrap] = []
var husk: DecoyHusk = null           # 보스가 지금 믿는 자리
var struck: DecoyHusk = null         # 붉은 고리가 멈춘 자리. 곧 맞는다
var ghost: DecoyHusk = null          # 보스가 버릇으로 짚은 자리
var falls: int = 0
var dark_falls: int = 0
var falling: bool = false

var _t: float = 0.0
var _dark_t: float = -1.0            # 불이 꺼진 뒤로 흐른 시간. 꺼지기 전에는 음수다
var _dawn: float = -1.0
var _cut_in: float = -1.0            # 불을 끌 때까지 남은 시간
var _bright: float = 0.0             # FLARE 동안 환해진 정도(0~1)
var _blaze: float = 0.0              # 보스가 터진 불빛(1 에서 0 으로)
var _slams: int = 0
var _blows: int = 0                  # 어두울 때 내리찍은 횟수
var _crashes: int = 0
var _quiet: float = 0.0              # 어두울 때 아무 함정도 쓰지 못한 채 흐른 시간
var _shown: Array[int] = []          # VEIL 이 이미 짚어 준 함정의 종류
var _kept: Dictionary = {}           # 다시 설 때의 처음. 보스의 체력과 이미 쓴 함정
var _aim: DecoyAim = null
var _lamp: DecoyLamp = null
var _veil: Node2D = null             # VEIL 이 그리는 줄과 꺾쇠
var _bar: BossBar = null
var _spots: Array = []
var _lines: MeshInstance2D = null
var _wash: CanvasModulate = null
var _streak: Array = []              # 실루엣이 옮겨 간 자취 [어디서, 어디로, 지난 시간]
var _glow: float = 0.2               # 보스 몸의 밝기
var _spark_t: float = 0.0
var _quake: Vector3 = Vector3.ZERO   # 화면 흔들림. 크기, 남은 시간, 처음 시간
var _cam_at: Vector2 = Vector2.ZERO
var _touch: bool = false
var _stand: float = 0.0              # 요원이 마지막으로 딛고 선 높이
var _sink: float = 0.0               # 폰에서 바닥을 단추 위로 올리려고 화면을 내린 만큼
var _told: Dictionary = {}
var _later: Array = []
var _next: Array = []                # 앞의 말이 사라지면 꺼낼 말 [글, 초, 급한가, 기다릴 시간]
var _saying: Array = []              # 지금 하는 말 [열쇠, 꺼낸 때]
var _hush: float = 0.0

# ─── 방을 여는 일 ───

# 시험판의 방이면 보스를 세우고 참을 준다(StageWaves). 이 방은 적을 다 쓰러뜨려도 저절로 끝나지 않는다. 끝은 여기서 낸다.
func place() -> bool:
	host._goal_type = "SEQUENCE"
	boss = DecoyBoss.new()
	boss.stage = self
	boss.position = BOSS_AT
	host.add_child(boss)
	boss.killed.connect(_on_killed)
	return true

# 요원과 카메라와 화면 표시가 다 선 뒤에 부른다.
func open_room() -> bool:
	if boss == null:
		return false
	for n in host.get_children():
		if n.get_script() == preload("res://scripts/ExpOrb.gd"):
			n.queue_free()               # 레벨업 카드가 싸움을 끊지 않게 치운다
	traps = [DecoyTrap.vent(host, Vector2(480.0, host.GROUND_Y)), DecoyTrap.vent(host, Vector2(1720.0, host.GROUND_Y)),
		DecoyTrap.deck(host, 180.0, 420.0, DECK_Y), DecoyTrap.deck(host, 1780.0, 2020.0, DECK_Y), DecoyTrap.wire(host, WIRE.x, WIRE.y, WIRE.z)]
	for t in traps:
		t.side = -1 if t.position.x < host._world_size.x * 0.5 else 1
		t.who = host.player
	_aim = DecoyAim.new()
	_aim.player = host.player as Player
	_aim.boss = boss
	host.add_child(_aim)
	_lamp = DecoyLamp.new()
	_lamp.boss = boss
	host.add_child(_lamp)
	_veil = Fx.canvas(host, _draw_veil, 3)
	_veil.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_bar = BossBar.of("SENTINEL", Color(1.0, 0.62, 0.58), Color(0.95, 0.30, 0.30))
	host.hud.strip.add_child(_bar)
	host.hud.strip.move_child(_bar, 0)
	_hang_spots()
	_trim_hud()
	_cam_at = host.camera.position
	_touch = OrientationGuard.is_touch_device()
	_stand = host.player.global_position.y
	if _touch:
		_floor_under_map()
	# 첫 화면부터 제자리에서 시작한다. 터치 기기는 방이 열린 다음 프레임에 화면 배율이 바뀌므로 그때 한 번 더 맞춘다.
	_snap()
	host.get_viewport().size_changed.connect(_snap)
	(host.player as Player).damaged.connect(func() -> void: quake(7.0, 0.26))
	BgmPlayer.seek_current(25.0)
	return true

func _exit_tree() -> void:
	if boss != null:
		Engine.time_scale = 1.0
		LightsOut.reset()
		BgmPlayer.set_extra_attenuation_db(0.0)
		RenderingServer.global_shader_parameter_set("view_lift", 0.0)

# 체력과 VEIL 의 얼굴만 남긴다. 경험치와 점수와 스테이지 번호는 이 방에 없다.
func _trim_hud() -> void:
	var h: StageHud = host.hud
	for c: Control in [h.xp_bar.get_parent(), (h.slots["fire_boost"] as Control).get_parent(), h.stage_label.get_parent(), h.score_label, h.trust_mark]:
		c.visible = false
	for c in h.hp_hearts.get_parent().get_children():
		(c as Control).visible = c == h.hp_hearts

# 본편처럼 천장의 등 셋이 보스를 비춘다. 불을 끄면 함께 꺼진다.
func _hang_spots() -> void:
	_drop_spots()
	for dx: float in [-150.0, 0.0, 150.0]:
		var s := SentinelDirector._BossSpotlight.new()
		s.target = boss
		s.apex_dx = dx
		host.add_child(s)
		_spots.append(s)

func _drop_spots() -> void:
	for s in _spots:
		if is_instance_valid(s):
			(s as Node).queue_free()
	_spots.clear()

# ─── 매 프레임 ───

func tick(delta: float) -> void:
	if boss == null or _aim == null:
		return
	_t += delta
	var p := host.player as Player
	if part != Part.OVER:
		DecoyTrial.took += delta
	if _cut_in > 0.0:
		_cut_in -= delta
		if _cut_in <= 0.0 and part in [Part.LIT, Part.FLARE]:
			_cut()
	_darken(p, delta)
	_smoulder(delta)
	_suspect(p)
	for t in traps:
		var hot: float = _heat_of(t)
		t.warm = move_toward(t.warm, hot, delta / (0.45 if hot > t.warm else 0.2))
	if not _streak.is_empty():
		_streak[2] = float(_streak[2]) + delta
		if float(_streak[2]) > 0.34:
			_streak = []
	_veil.queue_redraw()
	if is_instance_valid(_bar) and is_instance_valid(boss):
		_bar.fill.size.x = BossBar.W * float(boss.hp) / float(boss.max_hp)
	_frame(p, delta)
	_speak(delta)

# 붉은 고리나 짚은 자리가 이 함정 위에 놓인 정도. 짚은 자리는 고리가 멈추기 전부터 반쯤 달아올라 맞춰졌다는 것을 알린다.
func _heat_of(t: DecoyTrap) -> float:
	if not is_instance_valid(boss) or boss.dead:
		return 0.0
	var set_down: bool = boss.act in [DecoyBoss.Act.LOCK, DecoyBoss.Act.HOP]
	if set_down and t.holds(boss.spot):
		return 1.0
	return (1.0 if set_down else 0.5) if boss.guess != Vector2.INF and t.holds(boss.guess) else 0.0

# 보스가 짚은 자리에 점선 실루엣을 세우고, 짚은 자리가 옮겨 가면 따라 옮긴다.
func _suspect(p: Player) -> void:
	if not is_instance_valid(boss) or boss.dead or boss.act in [DecoyBoss.Act.LOCK, DecoyBoss.Act.HOP]:
		return
	if boss.guess == Vector2.INF:
		_let_go(ghost)
		ghost = null
	elif is_instance_valid(ghost):
		ghost.slide(boss.guess)
	else:
		ghost = DecoyHusk.suspect(host, p, boss.guess)
		SfxPlayer.play_at("enemy_notice", boss.global_position, -4.0, 0.8)
		_say("read", "적이 요원의 피하는 버릇을 읽기 시작했습니다.", 2.6)

# 불이 꺼지는 정도와 음악, VEIL 이 훑어 나가는 물결, 방의 셰이더에 알려 줄 등불.
func _darken(p: Player, delta: float) -> void:
	if _dark_t < 0.0:
		return
	_dark_t += delta
	LightsOut.flash_t = maxf(0.0, LightsOut.flash_t - delta)
	LightsOut.lit = is_instance_valid(boss) and boss.caught
	var k: float = 0.84 * smoothstep(0.0, FALL, _dark_t) + 0.16 * smoothstep(FALL, 0.8, _dark_t)
	# 환해지는 까닭은 셋이다. 데크에서 튄 전기, 보스가 터진 불빛, 싸움이 끝나고 돌아오는 불.
	_bright = move_toward(_bright, 1.0 if part == Part.FLARE else 0.0, delta / (FLARE_UP if part == Part.FLARE else 0.05))
	_blaze = move_toward(_blaze, 0.0, delta / BLAZE)
	if _dawn >= 0.0:
		_dawn += delta
	var glow: float = maxf(maxf(_bright, _blaze), smoothstep(0.0, DAWN, _dawn))
	k *= 1.0 - glow
	LightsOut.show(k)
	if _wash != null:
		_wash.color = Color.WHITE.lerp(WASH, k)
	if _dawn < 0.0:
		var hush: float = HUSH_DB * smoothstep(0.0, FALL, _dark_t) if _dark_t < MUSIC_BACK else lerpf(HUSH_DB, AFTER_DB, smoothstep(MUSIC_BACK, MUSIC_BACK + 1.4, _dark_t))
		if is_instance_valid(boss) and boss.hp <= 0:
			hush = HUSH_DB                   # 끝 장면에서는 경보가 앞에 나선다
		BgmPlayer.set_extra_attenuation_db(hush * (1.0 - _bright))
	if _dark_t < REST:
		LightsOut.wave_at = p.global_position + Vector2(0.0, -30.0)
	elif is_finite(LightsOut.wave_r):
		if LightsOut.wave_r == 0.0:
			VeilFace.feel("spot", 1.6)
		LightsOut.wave_r = (_dark_t - REST) * WAVE
		if LightsOut.wave_r > host._world_size.length():
			LightsOut.wave_r = INF
	var m: ShaderMaterial = _lines.material
	m.set_shader_parameter("me", p.global_position)
	m.set_shader_parameter("wave_at", LightsOut.wave_at)
	m.set_shader_parameter("wave_r", minf(LightsOut.wave_r, 100000.0))
	m.set_shader_parameter("shown", (1.0 - smoothstep(0.0, DAWN * 0.5, _dawn)) * (1.0 - _bright))
	host.dark._light_agent(p, delta)
	if is_instance_valid(boss):
		var stuck: bool = boss.act == DecoyBoss.Act.STUCK or boss.dead
		_glow = move_toward(_glow, 0.75 if stuck else 0.24, delta * (6.0 if stuck else 1.6))
		var rig := boss.visual as ActorRig
		if rig != null and rig.mat != null:
			rig.mat.set_shader_parameter("night_lit", _glow)
	if BakedRoom.live != null:
		var at := PackedVector4Array()
		var on := PackedFloat32Array()
		if _lamp.visible and is_instance_valid(boss):
			at.append(_lamp.pool())
			on.append(boss.lamp)
		for t in traps:
			if t.kind == DecoyTrap.Kind.WIRE and t.live():       # 늘 튀는 전기가 승강기를 비춘다
				at.append(Vector4(t.position.x, t.position.y - 96.0, 74.0, t.position.y))
				on.append(0.42 + 0.30 * t.warm)
		_paint("lamp_n", at.size())
		if not at.is_empty():
			_paint("lamp_at", at)
			_paint("lamp_on", on)

func _paint(key: String, value: Variant) -> void:
	for m in BakedRoom.live._skins.values():
		(m as ShaderMaterial).set_shader_parameter(key, value)

# ─── 불을 끄는 일 ───

func _cut() -> void:
	_cut_in = -1.0
	part = Part.DARK
	_keep()
	SfxPlayer.play("power_cut")
	quake(5.0, 0.24)
	_go_dark()
	boss.go_blind()
	_cast()
	_say("cut", "제가 불을 껐습니다. 적은 이제 요원을 볼 수 없습니다.", 2.8, true)

# 쓰러지면 여기로 돌아온다.
func _keep() -> void:
	if boss.hp > 0:
		_kept = {"hp": boss.hp, "spent": traps.map(func(t: DecoyTrap) -> bool: return t.spent)}

func _go_dark() -> void:
	_dark_t = 0.0
	LightsOut.on = true
	LightsOut.wave_r = 0.0
	_drop_spots()
	if BakedRoom.live == null and _wash == null:
		_wash = CanvasModulate.new()
		host.add_child(_wash)
	if _lines == null:
		_lines = host.dark._build_lines()
		host.add_child(_lines)

# ─── 보스가 알려 오는 일 (DecoyBoss 가 물리 프레임에 부른다) ───

func trap_at(at: Vector2) -> DecoyTrap:
	for t in traps:
		if t.holds(at):
			return t
	return null

# 전기가 흐르는 전선을 비켜 칠 자리. 몸이 전선에 닿지 않을 만큼 떨어진다.
func clear_of_wire(at: Vector2) -> float:
	for t in traps:
		if t.kind == DecoyTrap.Kind.WIRE and t.live() and absf(at.x - t.position.x) < BERTH and absf(at.y - t.position.y) < 60.0:
			return t.position.x + BERTH * (1.0 if at.x >= t.position.x else -1.0)
	return at.x

# 총구의 불빛이 났다. 보스가 믿는 자리가 그리로 옮겨 간다. 실루엣을 끌어안은 다음에는 옮기지 못한다.
func on_shot() -> void:
	if boss.act == DecoyBoss.Act.HUG:
		return
	var from: Vector2 = _believed()
	_cast()
	if from != Vector2.INF and from.distance_to(husk.position) > 120.0 and not boss.reads:
		_say("moved", "총을 쏘면 그 자리가 드러납니다. 적은 그 자리로 옵니다.", 3.0)

func on_caught() -> void:
	_let_go(husk)
	husk = null
	SfxPlayer.play_at("light_clunk", boss.global_position, -6.0)
	_say("caught", "적의 불빛에 걸렸습니다. 빛에서 벗어나십시오.", 2.4, true)

# 등불에서 벗어났다. 마지막으로 보인 자리에 실루엣이 남는다. 붉은 고리가 이미 멈췄으면 그 실루엣은 보스가 바닥을
# 친 뒤에 보인다. 곧 맞을 자리와 다음에 노릴 자리가 나란히 서 있으면 어느 쪽이 맞을 자리인지 알 수 없다.
func on_slipped() -> void:
	_cast()
	husk.held = boss.act == DecoyBoss.Act.LOCK

# 오래 찾다가 발소리를 듣고 알아냈다.
func on_heard() -> void:
	_cast()

func on_locked(_at: Vector2) -> void:
	if part != Part.DARK:
		return
	_let_go(struck)
	if is_instance_valid(husk):
		struck = husk
	else:
		struck = DecoyHusk.cast(host, host.player as Player, boss.spot.y)
	husk = null

# again 은 버릇으로 짚은 자리까지 뛰어가 친 둘째 내리찍기라는 뜻이다.
func on_slammed(at: Vector2, hit: bool, trap: DecoyTrap, again: bool) -> void:
	_let_go(struck)
	struck = null
	if again or trap != null:
		_let_go(ghost)
		ghost = null
	if is_instance_valid(husk):
		husk.held = false
	if trap != null:
		_crash(at, trap)
	else:
		quake(7.5 if again else 6.0, 0.22)
	if part == Part.LIT:
		_slams += 1
		if trap != null:
			_cut_in = DecoyBoss.STUCK_T + 0.05       # 처박힌 보스를 실컷 쏜 다음이다. 보스가 일어서는 순간에 불이 나간다
		elif _slams >= SLAMS:
			_cut_in = 0.22
	elif part == Part.FLARE:
		if trap != null:
			_keep()
	elif part == Part.DARK:
		_blows += 1
		if trap != null or _blows >= READS:
			boss.reads = true
		if trap != null:
			_keep()
			if trap.kind == DecoyTrap.Kind.DECK:
				_flare()
		elif hit and again:
			_say("again", "요원이 피할 쪽을 적이 알고 있습니다. 반대로 피하십시오.", 3.0, true)
		elif hit:
			_say("ring", "붉은 고리가 멈추면 바로 벗어나십시오.", 2.6, true)
		elif not boss.reads:                         # 규칙은 싸움의 앞에서만 말한다. 버릇을 읽기 시작했으면 이미 겪어서 안다
			_say("rule", "적은 마지막으로 본 자리를 내리칩니다.", 3.0)

# 요원이 짚은 쪽과 다르게 피했다. 점선 실루엣이 깨지고 보스는 버릇을 잊는다. 이미 뛰었으니 빈자리를 친다.
func on_misread() -> void:
	if is_instance_valid(ghost):
		SfxPlayer.play_at("lamp_break", ghost.position, -5.0, 1.3)
		Fx.shards(host, ghost.position + Vector2(0.0, -30.0), DecoyHusk.TINT, 0.8)
	_let_go(ghost)
	ghost = null

# ─── 다시 환해진 동안 ───

func _flare() -> void:
	part = Part.FLARE
	LightsOut.on = false
	boss.see_again(RUSH)
	_let_go(husk)
	husk = null
	_hang_spots()
	SfxPlayer.play("light_clunk", 2.0, 0.8)

# 몰아치기를 마쳤다. 다시 끈다.
func on_rushed() -> void:
	if part == Part.FLARE:
		_cut_in = 0.05

# ─── 끝 장면 ───

# 체력이 다했다. 환하면 VEIL 이 바로 끈다. 보스는 마지막으로 본 자리로 온다.
func on_last() -> void:
	for t in traps:
		t.dead = true
		t.hint = 0.0
		t.let_go()
	_let_go(ghost)
	_let_go(struck)
	ghost = null
	struck = null
	if part != Part.DARK:
		_cut()
	elif not is_instance_valid(husk):
		_cast()
		boss.known = host.player.global_position
	_later.clear()
	SfxPlayer.play_at("boss_self_destruct_alarm", boss.global_position)
	SfxPlayer.play_at("boss_phase_change", boss.global_position, -2.0, 0.85)
	Fx.explosion(host, boss.global_position, 110.0)
	quake(12.0, 0.45)
	_freeze(0.14)
	_say("last", "적이 터지려 합니다. 붉은 고리 밖으로 벗어나십시오.", 2.6, true)

func on_hug() -> void:
	struck = husk
	husk = null

func on_burst(at: Vector2, caught: bool) -> void:
	var p := host.player as Player
	var mid: Vector2 = at + Vector2(0.0, -40.0)
	var away: float = 1.0 if p.global_position.x >= at.x else -1.0
	_let_go(struck)
	struck = null
	_blaze = 1.0
	Fx.shards(host, mid, DecoyHusk.TINT, 2.0)
	Fx.explosion(host, mid, DecoyBoss.BLAST * 1.1)
	Fx.chain_blast(host, mid, DecoyBoss.BLAST)
	Fx.shockwave(host, at, DecoyBoss.BLAST * 1.6, Color(1.0, 0.62, 0.32))
	Fx.rubble(host, at, 2.6)
	Fx.spark_shower(host, mid, 2.4)
	SfxPlayer.play_at("bomb_explode", at, 4.0, 0.72, "boss_slam")
	quake(24.0, 1.0)
	if caught:
		if GameState.player_hp > 1:
			p.invuln = 0.0
			p.take_hit(1)
		else:
			p.damaged.emit()
		p.apply_knockback(Vector2(away * 380.0, -330.0), 0.4)
	elif p.global_position.distance_to(at) < DecoyBoss.BLAST + 420.0:
		p.apply_knockback(Vector2(away * 330.0, -330.0), 0.42)       # 폭발을 등지고 떠밀려 뜬다. 뜬 채로 느린 화면이 지나간다
	if is_instance_valid(host.subtitles._talk):
		host.subtitles._talk.hide()                # 터지는 순간에는 글을 모두 치운다. 뒤에 할 말도 없다
	_slow_down()

# 터지는 순간을 천천히 보여 준다.
func _slow_down() -> void:
	Engine.time_scale = 0.06
	if not await _real(0.10):
		return
	Engine.time_scale = 0.26
	if not await _real(0.85):
		return
	var tw: Tween = host.create_tween().set_ignore_time_scale(true)
	tw.tween_property(Engine, "time_scale", 1.0, 0.35)

# 지금 실루엣이 서 있는 자리. 붉은 고리가 멈춘 실루엣도 센다. 없으면 INF 다.
func _believed() -> Vector2:
	if is_instance_valid(husk):
		return husk.position
	return struck.position if is_instance_valid(struck) else Vector2.INF

# 요원이 있는 자리에 실루엣을 새로 그린다. 앞의 것이 멀리 있었으면 거기서 여기로 옮겨 온 자취를 긋는다.
func _cast() -> void:
	var p := host.player as Player
	var from: Vector2 = _believed()
	_let_go(husk)
	husk = DecoyHusk.cast(host, p, boss.floor_under(p.global_position))
	if from != Vector2.INF and from.distance_to(husk.position) > 60.0:
		_streak = [from, husk.position, 0.0]

func _let_go(h: DecoyHusk) -> void:
	if is_instance_valid(h):
		h.shatter()

# ─── 처박히는 순간 ───

func _crash(at: Vector2, trap: DecoyTrap) -> void:
	_crashes += 1
	_quiet = 0.0
	for t in traps:
		t.hint = 0.0
	VeilFace.feel("glad", 2.0)
	var mid: Vector2 = boss.global_position
	SfxPlayer.play_at("bomb_explode", at, 2.0, 0.86, "boss_slam")
	SfxPlayer.play_at("boss_phase_change", at, -3.0)
	SfxPlayer.play_at("hatch_open", at, 0.0, 0.8, "boss_stall")
	quake(15.0, 0.55)
	host._screen_flash(Color(1.0, 0.92, 0.80, 0.20), 0.03, 0.30)
	Fx.explosion(host, mid, 150.0)
	Fx.shockwave(host, at, 250.0, Color(1.0, 0.62, 0.32))
	Fx.rubble(host, at, 2.2)
	Fx.spark_shower(host, mid + Vector2(0.0, -20.0), 2.0)
	match trap.kind:
		DecoyTrap.Kind.VENT:
			for i in 3:
				Fx.steam_puff(host, at + Vector2(-46.0 + 46.0 * float(i), -14.0), Vector2(-0.5 + 0.5 * float(i), -1.0).normalized(), 2.4)
			_say("vent", "적이 분출구에 처박혔습니다. 지금 쏘십시오.", 2.2, true)
		DecoyTrap.Kind.DECK:
			for t in traps:                  # 좌우의 데크는 한 줄로 이어져 있다
				t.spent = t.spent or t.kind == DecoyTrap.Kind.DECK
			_say("deck", "적이 고압 전선에 걸렸습니다. 지금 쏘십시오.", 2.2, true)
		DecoyTrap.Kind.WIRE:
			_say("wire", "적이 요원의 버릇에 속아 전선에 뛰어들었습니다.", 2.4, true)
	_spark_t = 0.0
	_freeze(0.13)

# 처박혀 있는 동안 불똥과 전기가 계속 튄다.
func _smoulder(delta: float) -> void:
	if not is_instance_valid(boss) or boss.dead or boss.act != DecoyBoss.Act.STUCK:
		return
	_spark_t -= delta
	if _spark_t > 0.0:
		return
	_spark_t = 0.36
	var mid: Vector2 = boss.global_position
	Fx.spark_shower(host, mid + Vector2(24.0 * sin(_t * 9.0), -12.0), 1.1)
	for t in traps:
		if t.kind != DecoyTrap.Kind.VENT and t.burning():
			SfxPlayer.play_at("spike_hit", mid, -9.0, 1.2, "arc_hit")

# 잠깐 멈춰 맞은 느낌을 싣는다. 쓰러지는 중이면 그쪽이 시간을 쥐고 있다.
func _freeze(secs: float) -> void:
	if falling:
		return
	Engine.time_scale = 0.05
	await host.get_tree().create_timer(secs, false, false, true).timeout
	if host.is_inside_tree() and not falling:
		Engine.time_scale = 1.0

func quake(px: float, secs: float) -> void:
	if GameState.camera_shake_enabled and px >= _quake.x * clampf(_quake.y / maxf(_quake.z, 0.01), 0.0, 1.0):
		_quake = Vector3(px, secs, secs)

# ─── 카메라 ───

# 요원과 보스와 붉은 고리가 한 화면에 들어오게 가운데로 밀고, 멀면 조금 물러난다.
func _frame(p: Player, delta: float) -> void:
	var cam: Camera2D = host.camera
	var box := Rect2(p.global_position + Vector2(0.0, -30.0), Vector2.ZERO)
	if is_instance_valid(boss):
		box = box.expand(boss.global_position + Vector2(0.0, -40.0))
		if boss.knows or boss.act == DecoyBoss.Act.LOCK:
			box = box.expand(boss.spot)
		if boss.guess != Vector2.INF:
			box = box.expand(boss.guess)
	var shift: Vector2 = box.get_center() - (p.global_position + Vector2(0.0, -30.0))
	shift = Vector2(clampf(shift.x, -300.0, 300.0), clampf(shift.y, -170.0, 120.0))
	var view: Vector2 = host.get_viewport().get_visible_rect().size
	var near: float = minf(view.x / (box.size.x + 420.0), view.y / (box.size.y + 330.0))
	near = clampf(near, ZOOM_TOUCH if _touch else ZOOM.x, ZOOM.y) * minf(1.0, view.y / 720.0)
	var k: float = 1.0 - exp(-2.6 * delta)
	var sink: float = _sink_for(p, _cam_at.y + shift.y, view.y * 0.5 / near, box.position.y, Stage.TOUCH_FLOOR / near)
	cam.position = cam.position.lerp(_cam_at + shift + Vector2(0.0, sink), k)
	cam.zoom = cam.zoom.lerp(Vector2(near, near), 1.0 - exp(-1.7 * delta))
	if _touch:
		_sink = lerpf(_sink, sink, k)
		cam.limit_bottom = roundi(host._world_size.y + _sink)
		# 원근은 PC 와 같아야 한다. 실제로 내려간 만큼을 방의 셰이더에 알려 준다(Stage._show_lift 와 같은 값).
		var usual: float = host._world_size.y - view.y * 0.5 / cam.zoom.y
		RenderingServer.global_shader_parameter_set("view_lift", maxf(0.0, cam.get_screen_center_position().y - usual))
	if _quake.y > 0.0:
		_quake.y -= delta
		var u: float = clampf(_quake.y / _quake.z, 0.0, 1.0)
		cam.offset = Vector2(sin(_t * 71.0), sin(_t * 59.0 + 1.3)) * _quake.x * u * u
	else:
		cam.offset = Vector2.ZERO

# 미끄러지지 않고 바로 제자리에 놓는다.
func _snap() -> void:
	if boss == null or not is_instance_valid(host.camera) or not host.camera.is_inside_tree():
		return
	_frame(host.player as Player, 100.0)
	host.camera.reset_smoothing()

# 폰에서 화면을 얼마나 내려야 요원이 딛고 선 바닥과 붉은 고리가 단추 위에 보이는가. 높이 뜬 보스가 화면 위로 잘리지 않는 데까지만 내린다.
# 뛸 때마다 화면이 오르내리지 않게 딛고 선 높이로 잰다.
func _sink_for(p: Player, off_y: float, half: float, top: float, thumbs: float) -> float:
	if p.is_on_floor():
		_stand = p.global_position.y
	if not _touch:
		return 0.0
	var low: float = _stand
	if is_instance_valid(boss) and boss.act in [DecoyBoss.Act.TRACK, DecoyBoss.Act.LOCK, DecoyBoss.Act.DWELL]:
		low = maxf(low, boss.spot.y)
	var mid: float = minf(p.global_position.y + off_y, host._world_size.y - half)
	var need: float = maxf(0.0, low - (mid + half - thumbs))
	if is_instance_valid(boss) and absf(boss.global_position.x - p.global_position.x) > 700.0:
		return need                    # 보스가 멀면 요원이 단추에 가리지 않는 쪽이 먼저다
	return clampf(need, 0.0, maxf(0.0, top - 70.0 - (mid - half)))

# 폰에서는 방의 그림이 끝나는 곳 밑이 드러난다. 바닥 밑의 어둠을 이어 칠한다(BakedRoom._under 와 같은 색).
func _floor_under_map() -> void:
	var dark := ColorRect.new()
	dark.color = Color(0.011, 0.015, 0.019)
	dark.position = Vector2(-600.0, host.GROUND_Y + 40.0)
	dark.size = Vector2(host._world_size.x + 1200.0, 600.0)
	dark.z_index = BakedRoom.BOTTOM - 1
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(dark)

# ─── VEIL 이 그리는 것 ───

# 실루엣이 옮겨 간 자취와, 짚어 주는 함정을 두르는 꺾쇠.
func _draw_veil(ci: Node2D) -> void:
	if not _streak.is_empty():
		var a: Vector2 = _streak[0]
		var b: Vector2 = _streak[1]
		var u: float = clampf(float(_streak[2]) / 0.34, 0.0, 1.0)
		var up := Vector2(0.0, -30.0)
		Fx.thread(ci, a.lerp(b, smoothstep(0.0, 0.7, u)) + up, a.lerp(b, smoothstep(0.0, 0.45, u)) + up, 7.0, Color(DecoyHusk.TINT, 0.8 * (1.0 - u)))
	for t in traps:
		if t.hint <= 0.0 or t.spent:
			continue
		var w: float = t.half - (34.0 if t.kind == DecoyTrap.Kind.VENT else 10.0)
		var h: float = 74.0
		var col := Color(DecoyHusk.TINT, t.hint * (0.62 + 0.30 * sin(_t * 3.0)))
		for sx: float in [-1.0, 1.0]:
			var x: float = t.position.x + w * sx
			ci.draw_polyline(PackedVector2Array([Vector2(x - 15.0 * sx, t.position.y - h), Vector2(x, t.position.y - h), Vector2(x, t.position.y - h + 18.0)]), col, 2.2, true)
			ci.draw_polyline(PackedVector2Array([Vector2(x - 15.0 * sx, t.position.y + 6.0), Vector2(x, t.position.y + 6.0), Vector2(x, t.position.y - 12.0)]), col, 2.2, true)

# 남은 함정 가운데 쉬운 것부터(분출구, 데크, 전선), 같은 종류면 요원에게서 가까운 것을 짚어 준다.
# fresh 면 한 번 써 보았거나 이미 짚어 준 종류는 뒤로 미룬다. 여기서는 꺾쇠만 두르고, 말은 조용해지면 _speak 가 꺼낸다.
func _point_out(fresh: bool = false) -> void:
	_quiet = 0.0
	var known: Array = []
	if fresh:
		known = traps.filter(func(t: DecoyTrap) -> bool: return t.spent).map(func(t: DecoyTrap) -> int: return t.kind) + _shown
	var best: DecoyTrap = null
	var far: float = INF
	for t in traps:
		var d: float = absf(t.position.x - host.player.global_position.x) + 6000.0 * float(t.kind) + (30000.0 if t.kind in known else 0.0)
		if not t.spent and d < far:
			best = t
			far = d
	if best == null:
		return
	for t in traps:
		t.hint = 1.0 if t == best else 0.0
	_shown.append(best.kind)

# 짚어 준 함정을 쓰는 요령.
func _trick(t: DecoyTrap) -> String:
	var where: String = "왼쪽" if t.side < 0 else "오른쪽"
	match t.kind:
		DecoyTrap.Kind.VENT:
			return "%s 분출구 위에서 쏘고, 바로 비키십시오." % where
		DecoyTrap.Kind.DECK:
			return "%s 위 발판에서 쏘고, 바로 뛰어내리십시오." % where
	return "가운데 전선 쪽으로 두 번 잇달아 피하십시오. 그러면 적이 앞질러 뛰다가 전선에 걸립니다."

# ─── 끝 ───

func _on_killed(_at: Vector2) -> void:
	part = Part.OVER
	(host.player as Player).clear_protect = true
	_let_go(husk)
	husk = null
	_later.clear()
	_next = []
	_bar.fill.size.x = 0.0
	_bar.leave(1.0)
	VeilFace.feel("glad", 3.0)
	var rig: Node2D = boss.visual
	var tw: Tween = rig.create_tween()
	tw.tween_property(rig, "modulate:a", 0.0, 0.16)
	_dawn = 0.0                        # 터진 불빛이 가라앉는 동안 격납고의 불이 돌아온다
	LightsOut.on = false
	LightsOut.lit = false
	if not await rest(DAWN + 0.5):
		return
	if Trial.live is DecoyTrial:
		(Trial.live as DecoyTrial).over(falls)

# ─── 쓰러지고 다시 서기 ───

# 요원이 쓰러졌다(StageDeath). 이 방이 맡으면 참을 준다.
func fall() -> bool:
	if boss == null:
		return false
	if not falling and part != Part.OVER:
		falling = true
		falls += 1
		if part != Part.LIT:
			dark_falls += 1
		_hold_tongue()
		_beat()
	return true

func _beat() -> void:
	host._death_beat_active = true
	host.player.call("cancel_hit_slowmo")
	Engine.time_scale = 0.22
	var layer := CanvasLayer.new()
	layer.layer = 17                 # 체력과 자막은 남기고 방만 덮는다
	host.add_child(layer)
	var veil := ColorRect.new()
	veil.color = Color(0.012, 0.018, 0.028, 0.0)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(veil)
	if not await _real(0.48):
		return
	var tw: Tween = veil.create_tween().set_ignore_time_scale(true)
	tw.tween_property(veil, "color:a", 1.0, 0.14)
	if not await _real(0.18):
		return
	Engine.time_scale = 1.0
	_restart()
	tw = veil.create_tween()
	tw.tween_interval(0.05)
	tw.tween_property(veil, "color:a", 0.0, 0.18)
	tw.tween_callback(layer.queue_free)
	host._death_beat_active = false
	falling = false

# 늦춘 속도와 상관없이 secs 초를 기다린다.
func _real(secs: float) -> bool:
	await host.get_tree().create_timer(secs, false, false, true).timeout
	return host.is_inside_tree()

func _restart() -> void:
	var p := host.player as Player
	for b in host.get_tree().get_nodes_in_group("player_bullet"):
		b.queue_free()
	GameState.player_hp = GameState.effective_max_hp()
	p.global_position = host.PLAYER_START
	p.velocity = Vector2.ZERO
	p.facing = 1
	p.dash_timer = 0.0
	p.dash_cd = 0.0
	p.attack_cd = 0.0
	p.fire_slow_t = 0.0
	p.invuln = 0.4
	p.aim_tilt = 0.0
	p.reset_physics_interpolation()
	var rig := p.visual as AgentRig
	if rig != null:
		rig.rise()
	for h: DecoyHusk in [husk, struck, ghost]:
		if is_instance_valid(h):
			h.queue_free()
	husk = null
	struck = null
	ghost = null
	_streak = []
	_quake = Vector3.ZERO
	_slams = mini(_slams, SLAMS - 1)      # 밝은 구간을 처음부터 되풀이하지 않는다. 한 번만 더 보고 불을 끈다
	_cut_in = -1.0
	var in_dark: bool = part != Part.LIT
	if part == Part.FLARE:
		part = Part.DARK
		_bright = 0.0
		LightsOut.on = true
		_drop_spots()
	var spent: Array = _kept.get("spent", [])
	var shown: bool = traps.any(func(t: DecoyTrap) -> bool: return t.hint > 0.0)
	for i in traps.size():
		traps[i].mend(in_dark and bool(spent[i]))
		traps[i].hint = 0.0
	if in_dark:
		boss.put_back(BOSS_BACK, int(_kept["hp"]), true)
		LightsOut.flash_t = 0.0
		LightsOut.wave_r = 0.0
		_dark_t = REST * 0.5          # 이미 어둡다. VEIL 이 다시 훑는 데서 이어 간다
		LightsOut.show(1.0)
		if dark_falls >= FALLS or shown:
			_point_out()
	else:
		boss.put_back(BOSS_AT, boss.max_hp, false)
	_stand = p.global_position.y
	_snap()

# ─── VEIL 의 말 ───
# 같은 말을 두 번 하지 않는다. 말하는 중에 할 말이 또 생기면 끝나기를 기다리고, 너무 늦었으면 다음 기회로 미룬다.
# urgent 는 때를 놓치면 소용없는 말이다. 하던 말이 끝나기를 기다리지 않는다.
func _say(key: String, line: String, secs: float, urgent: bool = false) -> void:
	if _told.has(key) or part == Part.OVER:
		return
	_told[key] = true
	if falling or (_hush > 0.0 and not urgent):
		_later.append([key, line, secs, _t + STALE])
		return
	# 하던 말이 다 사라진 다음에 꺼낸다. 함정에 처박히는 순간에는 시간이 멈칫해서, 함께 두면 두 줄이 몇 프레임 겹쳐 보인다.
	# 말은 한 번에 하나만 띄운다. 두 줄이 쌓이면 바닥에 선 요원을 가린다.
	_next = [line, secs, urgent, 0.17 if _hush > 0.0 else 0.0]
	_hush = secs + 0.6
	_saying = [key, _t]
	host.subtitles.hush()

# 요원이 쓰러졌다. 하던 말은 지난 일이니 거둔다. 막 꺼내서 읽지 못했을 말과 기다리던 말은 다음 기회에 다시 한다.
# 쓰러지는 동안 새로 생긴 말(방금 왜 맞았는지)은 요원이 다시 선 다음에 나온다.
func _hold_tongue() -> void:
	for q: Array in _later:
		_told.erase(q[0])
	if not _saying.is_empty() and _t - float(_saying[1]) < 1.0:
		_told.erase(_saying[0])
	_later.clear()
	_next = []
	_hush = 0.0
	host.subtitles.hush()

func _speak(delta: float) -> void:
	if falling:
		return
	_hush = maxf(0.0, _hush - delta)
	if not _next.is_empty():
		_next[3] = float(_next[3]) - delta
		if float(_next[3]) <= 0.0:
			host.subtitles._show_veil_subtitle(str(_next[0]), float(_next[1]), false, bool(_next[2]))
			_next = []
	while _hush <= 0.0 and not _later.is_empty():
		var q: Array = _later.pop_front()
		_told.erase(q[0])
		if _t <= float(q[3]):
			_say(str(q[0]), str(q[1]), float(q[2]))
	# 짚어 준 함정의 요령은 급한 말이 끝나고 조용해지면 말한다. 꺾쇠가 둘러 있는 동안은 늦어도 되고, 같은 함정은 한 번만 말한다.
	for i in traps.size():
		if _hush <= 0.0 and traps[i].hint > 0.0 and not traps[i].spent:
			_say("hint%d" % i, _trick(traps[i]), 5.0 if traps[i].kind == DecoyTrap.Kind.WIRE else 3.4)
	if part == Part.DARK and boss.act != DecoyBoss.Act.STUCK and boss.hp > 0:
		_quiet += delta
		if _quiet > LATE:
			_point_out(true)
