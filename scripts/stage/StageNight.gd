class_name StageNight
extends StageModule

# 어두운 방 시험판의 진행(docs/design/dark_trial.md). 규칙과 숫자는 scripts/night/NightRules.gd 에 있다.
# 맵 자료에 "night" 가 있는 방에서만 일한다. 본편에는 그런 방이 없으므로 아래 함수들은 맨 앞에서 그냥 돌아간다.
#
#   "night": {
#     "acts":   [{"x": 여기를 지나면 그 만남이 시작된다, "start": 쓰러지면 다시 서는 자리}],
#     "lamps":  [{"act", "pos", "reach": 바닥에 고인 빛의 반너비, "foot": 빛이 닿는 바닥}],
#     "guards": [{"act", "pos", "face", "post", "range",
#                 "lantern": 손전등을 늘 켜고 다닌다, "unseen": VEIL 이 못 본다, "forged": 남이 그려 넣은 거짓 윤곽}],
#     "jammer": {"act", "pos"}      VEIL 을 끊는 방해 장치. 없어도 된다
#   }
#
# 요원이 쓰러지면 사망 화면으로 가지 않는다. 1초 안에 그 만남의 처음에 다시 서고, 앞의 만남에서 한 일은 그대로 남는다(fall).

const ZOOM: float = 1.4
const LEAD: float = 88.0             # 바라보는 쪽을 이만큼 더 보여 준다
const FLOOR_SHOWN: float = 118.0     # 바닥 윗면에서 화면 아래 끝까지
const FLOOR_TOUCH: float = 158.0     # 폰에서는 엄지 밑의 단추가 요원을 가리지 않게 더 올린다
const WAVE: float = 1250.0           # VEIL 이 방을 훑는 빠르기(px/초)
const DARK_GUARD: float = 0.16       # 어둠 속 경비의 밝기
const DARK_BODY: float = 0.07        # 쓰러진 경비의 밝기
const STUMBLE: float = 74.0          # 어둠 속에 누운 몸은 이만큼 가까워야 보인다
const DARK_UNSEEN: float = 0.02      # VEIL 이 못 보는 경비의 밝기. 빛에 들어오기 전에는 요원의 눈에도 거의 안 보인다
# 음악. 숨어 있으면 물러나 발소리가 들리고, 경비가 찾아다니면 조금 다가오고, 들켜서 싸우는 동안에는 제 크기로 울린다.
const MUSIC_HUSH: float = -11.0
const MUSIC_HUNT: float = -5.0
const MUSIC_START: float = -34.0
const TEAR: float = 0.75             # 거짓 윤곽이 찢겨 사라지는 시간
const WASH: Color = Color(0.30, 0.35, 0.44)     # 구운 그림이 없는 방을 어둡게 덮는 색

var lamps: Array[NightLamp] = []
var alarm: NightAlarm = NightAlarm.new(self)
var skills: NightSkills = NightSkills.new(self)
var aim: VeilAim = null
var torch: NightTorch = null         # 요원의 손전등
var marks: NightMarks = null
var now: int = 0                     # 지금 만남
var falls: int = 0                   # 쓰러진 횟수
var clock: float = 0.0               # 방에 들어와 지난 시간. 끝 화면에 적는다
var owed: int = 0                    # 아직 고르지 않은 스킬의 수
var hushing: bool = false            # 소리 없이 쓰러뜨리는 중. 파편이 튀지 않는다(StageWaves)
var reach: float = NightRules.DARK_SEE    # VEIL 이 그리는 부채꼴의 지금 길이
var door: float = 0.0                # VEIL 이 문을 연 정도(0~1)
var jam: float = 0.0                 # VEIL 이 끊긴 정도(0~1)

var _plan: Dictionary = {}
var _guards: Array = []              # 자료의 순서대로. 쓰러졌으면 null
var _torches: Dictionary = {}        # 경비 -> NightTorch
var _glow: Dictionary = {}           # 경비 -> 지금 밝기
var _downed: Array[bool] = []
var _bodies: Dictionary = {}         # 자료의 순서 -> 바닥에 남은 몸(ActorRig)
var _found: Dictionary = {}          # 다른 경비가 이미 찾아낸 몸. 한 번 찾은 몸에는 다시 놀라지 않는다
var _crew_bodies: Array = []         # 증원이 남긴 몸. 다시 시작하면 치운다
var _jammer: Enemy = null
var _lines: MeshInstance2D = null
var _wash: CanvasModulate = null
var _spot: Array = []                # 이번에 처음 들킨 자리 [경비의 눈, 요원의 가슴]
var _falling: bool = false
var _stood: float = 0.0              # 쓰러졌다가 다시 선 뒤 숨을 돌리는 남은 시간. 그동안은 스킬을 고르라고 하지 않는다
var _t: float = 0.0
var _music: float = MUSIC_START             # 지금 음악에서 깎는 크기(dB)
var _told: Dictionary = {}
var _later: Array = []               # 앞말이 끝나기를 기다리는 말 [열쇠, 말, 초, 늦어도 이때까지]
var _hush: float = 0.0               # 다음 말까지 비워 둘 시간
var _about: Enemy = null             # 지금 하는 말이 가리키는 경비. 쓰러지면 그 말을 거둔다

# ─── 방을 여는 일 ───

func ready_room() -> void:
	if not host._map_data.has("night"):
		return
	_plan = host._map_data["night"]
	NightRules.begin(self)
	NightSound.open(get_tree())
	for d in _plan.get("lamps", []):
		lamps.append(NightLamp.hang(host, d))
	_lines = host.dark._build_lines()
	host.add_child(_lines)
	if BakedRoom.live == null:
		_wash = CanvasModulate.new()
		_wash.color = WASH
		host.add_child(_wash)
	else:
		_paint("lit_box", Vector4(host._goal_pos.x, host.GROUND_Y - 74.0, 44.0, 74.0))

# 요원과 카메라와 화면 표시가 다 선 뒤에 부른다. 어두운 방이 아니면 거짓을 준다.
func open_room() -> bool:
	if not NightRules.on:
		return false
	var cam: Camera2D = host.camera
	cam.zoom = Vector2(ZOOM, ZOOM)
	cam.limit_bottom = int(host.GROUND_Y + (FLOOR_TOUCH if OrientationGuard.is_touch_device() else FLOOR_SHOWN))
	torch = NightTorch.give(host.player, host, true)
	aim = VeilAim.give(host.player as Player, host)
	marks = NightMarks.new()
	host.add_child(marks)
	var over := CanvasLayer.new()
	over.layer = 19
	host.add_child(over)
	over.add_child(NightAlarm.Clock.new(alarm))
	var all: Array = _plan.get("guards", [])
	_guards.resize(all.size())
	_downed.resize(all.size())
	_downed.fill(false)
	for i in all.size():
		_post(i)
	_plant()
	_trim_hud()
	skills.reset(host.player as Player)
	if Trial.live != null:
		_told = Trial.live.heard.duplicate()
	_music = MUSIC_START
	BgmPlayer.set_extra_attenuation_db(_music)
	ActorRig.stay = true
	tick(0.0)
	return true

func _exit_tree() -> void:
	if NightRules.on and NightRules.stage == self:
		NightRules.end()
		ActorRig.stay = false
		Engine.time_scale = 1.0

# 체력과 VEIL 의 얼굴만 남긴다. 경험치와 점수와 스테이지 번호는 이 방에 없다.
func _trim_hud() -> void:
	var h: StageHud = host.hud
	for c: Control in [h.xp_bar.get_parent(), (h.slots["fire_boost"] as Control).get_parent(), h.stage_label.get_parent(), h.score_label, h.trust_mark]:
		c.visible = false
	for c in h.hp_hearts.get_parent().get_children():
		(c as Control).visible = c == h.hp_hearts

# ─── 경비 ───

func _post(i: int) -> void:
	var d: Dictionary = _plan["guards"][i]
	var old := _guards[i] as Enemy if is_instance_valid(_guards[i]) else null
	if old != null:
		_forget(old)
		old.queue_free()
	var e := host.waves._spawn_enemy(0, d["pos"], -1, -1, false, true,
		{"face": int(d.get("face", 0)), "post": bool(d.get("post", false)), "range": float(d.get("range", 90.0))}) as Enemy
	e.roused = false
	e.hp = NightRules.TOUGH
	e.reset_physics_interpolation()
	_guards[i] = e
	_downed[i] = false
	if is_instance_valid(_bodies.get(i)):
		(_bodies[i] as Node).queue_free()
	_bodies.erase(i)
	_found.erase(i)
	if bool(d.get("forged", false)):
		NightForged.make(e, host)
		return
	if bool(d.get("unseen", false)):
		e.set_meta("no_marker", true)
	e.set_meta("lamp_bearer", bool(d.get("lantern", false)))
	enlist(e, i)

# 방해 장치를 놓는다. 이미 서 있으면 새것으로 바꾼다.
func _plant() -> void:
	if not _plan.has("jammer"):
		return
	if is_instance_valid(_jammer):
		_jammer.queue_free()
	_jammer = host.waves._spawn_enemy(5, _plan["jammer"]["pos"], -1, -1, false, true) as Enemy
	_jammer.reset_physics_interpolation()
	_jammer.killed.connect(func(at: Vector2) -> void:
		Fx.death_burst(host, at, false, false)
		_back())

# 장치가 부서져 VEIL 이 돌아왔다. 요원의 자리에서부터 방을 다시 훑는다.
func _back() -> void:
	jam = 0.0
	LightsOut.wave_r = 0.0
	VeilFace.feel("spot", 1.8)
	_say("back", "다시 연결됐습니다. 이제 보입니다.", 2.4, true)

# 요원이 방해 장치에 얼마나 가까운가. 가장자리에서 옅어지기 시작해 조금만 더 들어가면 다 끊긴다(VeilSight 와 같은 값이다).
func _cut_off(p: Player) -> void:
	jam = 0.0
	if is_instance_valid(_jammer) and not _jammer.dead:
		var far: float = _jammer.global_position.distance_to(p.global_position)
		jam = clampf((NightRules.JAM - far) / (NightRules.JAM * 0.35), 0.0, 1.0)
		if far < NightRules.JAM + 110.0 and jam <= 0.0:
			_say("jam", "저 앞에 방해 장치가 있습니다. 가까이 가면 저와 연결이 끊깁니다. 장치부터 부수십시오.", 3.8, true)
	(_lines.material as ShaderMaterial).set_shader_parameter("shown", 1.0 - jam)

# 이 방의 경비로 받아들인다. 손전등을 쥐여 주고, 쓰러지면 몸을 남긴다. key 는 자료의 순서이고 증원이면 비운다.
func enlist(e: Enemy, key: int = -1) -> void:
	_torches[e] = NightTorch.give(e, host, false)
	_glow[e] = DARK_GUARD
	e.killed.connect(func(_at: Vector2) -> void:
		if key >= 0:
			_downed[key] = true
			_bodies[key] = e.visual
		else:
			_crew_bodies.append(e.visual)
		_forget(e)
		if _hush > 0.0 and _about == e:
			host.subtitles.hush()
			_hush = 0.3
		if not _falling:
			skills.felled())

func _forget(e: Enemy) -> void:
	if _torches.has(e) and is_instance_valid(_torches[e]):
		(_torches[e] as NightTorch).queue_free()
	_torches.erase(e)
	_glow.erase(e)

func living() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for n in _guards + alarm.crew:
		if n != null and is_instance_valid(n) and not (n as Enemy).dead and not (n as Enemy).harmless and not (n as Enemy).is_queued_for_deletion():
			out.append(n)
	return out

# 이 경비의 손전등이 이 자리를 비추는가.
func beams(e: Enemy, at: Vector2) -> bool:
	var t: NightTorch = _torches.get(e)
	return t != null and is_instance_valid(t) and t.light_at(at) >= 0.5

# 요원을 알아챈 경비가 있는가.
func fighting() -> bool:
	return living().any(func(e: Enemy) -> bool: return e.senses.engaged() or e.senses.noticing())

# ─── 매 프레임 ───

func tick(delta: float) -> void:
	if not NightRules.on or host.player == null or not is_instance_valid(host.player):
		return
	var p := host.player as Player
	_t += delta
	_stood = maxf(0.0, _stood - delta)
	if not host.goal_reached:
		clock += delta
	LightsOut.flash_t = maxf(0.0, LightsOut.flash_t - delta)
	_spread_wave(p, delta)
	_cut_off(p)
	if not _falling:
		alarm.tick(delta, p)
		skills.tick(delta, p)
	if _wash != null:
		_wash.color = WASH.lerp(Color.WHITE, alarm.glow)
	_expose(p, delta)
	_carry(p, delta)
	_light_bodies(p, delta)
	_find_bodies(p)
	_tear(p, delta)
	_lead_camera(p, delta)
	_score(delta)
	_tell_shader()
	if not _falling:
		_step_acts(p)
		_open_door(p, delta)
		_speak(p, delta)

# 요원의 자리에서부터 퍼져 나가며 바닥과 발판의 끝, 적의 윤곽을 긋는다.
func _spread_wave(p: Player, delta: float) -> void:
	if is_finite(LightsOut.wave_r):
		if LightsOut.wave_r <= 0.0:
			LightsOut.wave_at = p.global_position + Vector2(0.0, -30.0)
		LightsOut.wave_r += WAVE * delta
		if LightsOut.wave_r > host._world_size.length():
			LightsOut.wave_r = INF
	var m: ShaderMaterial = _lines.material
	m.set_shader_parameter("me", p.global_position)
	m.set_shader_parameter("wave_at", LightsOut.wave_at)
	m.set_shader_parameter("wave_r", minf(LightsOut.wave_r, 100000.0))

# 이 자리에 드는 빛(0~1). 등과 켜진 손전등 가운데 가장 밝은 것이다.
func lit_at(at: Vector2, skip: Node2D = null) -> float:
	var out: float = 0.0
	for l in lamps:
		out = maxf(out, l.light_at(at))
	for e in _torches:
		if e != skip and is_instance_valid(_torches[e]):
			out = maxf(out, (_torches[e] as NightTorch).light_at(at))
	if torch != null and is_instance_valid(torch) and skip != host.player:
		out = maxf(out, torch.light_at(at))
	return out

# 요원이 드러났는가. 바닥에 고인 빛은 발로, 손전등의 빛줄기는 온몸으로 잰다.
func _expose(p: Player, delta: float) -> void:
	LightsOut.lit = p.torch_on or alarm.on
	for y: float in [-6.0, -28.0, -48.0]:
		LightsOut.lit = LightsOut.lit or lit_at(p.global_position + Vector2(0.0, y), p) >= 0.5
	var goal: float = NightRules.DARK_SEE if LightsOut.hides() else NightRules.LIT_SEE
	reach = move_toward(reach, goal, delta * (2400.0 if goal > reach else 620.0))

# 누가 손전등을 켜고 어디를 비추는가.
func _carry(p: Player, delta: float) -> void:
	for e in living():
		var t: NightTorch = _torches.get(e)
		if t == null or not is_instance_valid(t):
			continue
		var s: EnemySenses = e.senses
		var lit: bool = not alarm.on and s.dazed <= 0.0 and (s.seeking() or s.engaged() or bool(e.get_meta("lamp_bearer", false)))
		if lit != t.on and _t > 0.5:
			SfxPlayer.play_at("torch_click", e.global_position, -2.0 if lit else -6.0, 0.92 if lit else 0.80)
		t.on = lit
		var goal: float = 0.05
		var mind := e.behavior as PatrolBehavior
		if mind != null and mind.state == PatrolBehavior.State.FIRING:
			goal = mind.slant
		elif s.engaged():
			goal = _slant(e, p.global_position + Vector2(0.0, -28.0) if s.sees else s.last_at + Vector2(0.0, -28.0))
		elif s.seeking():
			goal = _slant(e, s.seek_at + Vector2(0.0, -20.0)) if s.look_t < 0.0 else 0.20 * sin(s.look_t * 4.2)
		t.tilt = move_toward(t.tilt, goal, delta * (9.0 if s.engaged() else 2.4))
		e.lantern = t.on
		e.lantern_tilt = t.tilt
	torch.on = p.torch_on and not GameState.is_dead()
	torch.tilt = p.aim_tilt
	var still: bool = p.is_on_floor() and absf(p.velocity.x) < 20.0
	p.aim_up = p.torch_on or (aim.target != null and still)
	p.aim_tilt = move_toward(p.aim_tilt, aim.angle, delta * 9.0)
	for e in living():
		e.senses.glare = torch.on and torch.light_at(e.global_position + Vector2(0.0, -28.0)) >= 0.5
		if e.senses.glare and e.has_meta("no_marker"):
			e.remove_meta("no_marker")       # 요원이 비춰 준 것은 VEIL 도 본다
			VeilFace.feel("spot", 1.6)
			_say("shown", "보입니다. 이제 겨눌 수 있습니다.", 2.6)

func _slant(e: Enemy, to: Vector2) -> float:
	var d: Vector2 = to - (e.global_position + Vector2(15.0 * float(e.dir), -31.0))
	return clampf(atan2(d.y, maxf(absf(d.x), 40.0)), -NightRules.SIDE, NightRules.SIDE)

func _light_bodies(p: Player, delta: float) -> void:
	host.dark._light_agent(p, delta)
	for e in living():
		var rig := e.visual as ActorRig
		if rig == null or rig.mat == null:
			continue
		var goal: float = maxf(maxf(DARK_UNSEEN if e.has_meta("no_marker") else DARK_GUARD, alarm.glow), lit_at(e.global_position + Vector2(0.0, -28.0), e))
		_glow[e] = move_toward(float(_glow.get(e, DARK_GUARD)), goal, delta * 6.0)
		rig.mat.set_shader_parameter("night_lit", _glow[e])
	if is_instance_valid(_jammer) and _jammer.visual is ActorRig and (_jammer.visual as ActorRig).mat != null:
		(_jammer.visual as ActorRig).mat.set_shader_parameter("night_lit", maxf(maxf(DARK_GUARD, alarm.glow), lit_at(_jammer.global_position + Vector2(0.0, -22.0))))
	for n in _bodies.values() + _crew_bodies:
		var fallen := n as ActorRig if is_instance_valid(n) else null
		if fallen != null and fallen.mat != null:
			fallen.mat.set_shader_parameter("night_lit", maxf(maxf(DARK_BODY, alarm.glow), lit_at(fallen.global_position + Vector2(0.0, -7.0))))
	for l in lamps:
		var seen: bool = false
		for e in living():
			if l.lit and e.senses.sees_spot(Vector2(l.global_position.x, l.foot - 18.0)):
				seen = true
		l.watched = move_toward(l.watched, 1.0 if seen else 0.0, delta * 4.0)

# 쓰러진 경비를 다른 경비가 찾아낸다. 빛 속에 누워 있으면 멀리서도 보이고, 어둠 속이면 발에 걸릴 만큼 가까워야 보인다.
# 찾아낸 경비는 손전등을 켜고 그 자리로 가서 둘러본다. 그래서 어디에서 쓰러뜨리느냐가 다음 경비를 바꾼다.
func _find_bodies(p: Player) -> void:
	for i in _bodies:
		if _found.has(i) or not is_instance_valid(_bodies[i]):
			continue
		var at: Vector2 = (_bodies[i] as Node2D).global_position + Vector2(0.0, -7.0)
		var bright: bool = lit_at(at, p) >= 0.5
		for e in living():
			if e.senses.engaged() or e.senses.noticing() or not e.senses.sees_spot(at):
				continue
			if not bright and absf(at.x - e.global_position.x) > STUMBLE:
				continue
			if not e.is_clear(e.global_position + Vector2(0.0, EnemySenses.EYE_Y), at):
				continue
			_found[i] = true
			e.senses.heed(at)
			_say("body", "다른 경비가 쓰러진 경비를 발견했습니다. 곧 그 주변을 뒤질 겁니다.", 3.4)
			break

# 거짓 윤곽은 총알이 지나가거나 손전등이 닿거나 요원이 바로 앞까지 가면 찢긴다.
func _tear(p: Player, delta: float) -> void:
	for i in _guards.size():
		var e := _guards[i] as Enemy if is_instance_valid(_guards[i]) else null
		if e == null or not e.has_meta("forged"):
			continue
		var torn: float = e.get_meta("forged")
		var mid: Vector2 = e.global_position + Vector2(0.0, -28.0)
		if torn <= 0.0:
			var hit: bool = p.global_position.distance_to(e.global_position) < 44.0 or (torch.on and torch.light_at(mid) >= 0.5)
			for b in host.get_tree().get_nodes_in_group("player_bullet"):
				var shot := b as Bullet
				var at: Vector2 = Geometry2D.get_closest_point_to_segment(mid, shot.was, shot.global_position) - mid if shot != null else Vector2.INF
				hit = hit or (absf(at.x) < 22.0 and absf(at.y) < 34.0)
			if not hit:
				continue
			SfxPlayer.play_at("bestiary_first_seen", mid)
			VeilFace.feel("worry", 2.4)
			_say("torn", "저 윤곽은 제가 그린 것이 아닙니다.", 3.0)
		torn += maxf(delta, 0.001) / TEAR
		e.set_meta("forged", minf(torn, 1.0))
		if torn >= 1.0:
			_downed[i] = true
			_guards[i] = null
			e.queue_free()

func _score(delta: float) -> void:
	var goal: float = 0.0 if alarm.on else MUSIC_HUSH
	for e in living():
		if e.senses.engaged() or e.senses.noticing():
			goal = 0.0
		elif e.senses.seeking():
			goal = maxf(goal, MUSIC_HUNT)
	_music = move_toward(_music, goal, delta * (24.0 if goal > _music else 3.5))
	BgmPlayer.set_extra_attenuation_db(_music)

# 출구 앞의 문. 요원이 곁에 서 있는 동안 VEIL 이 연다.
func _open_door(p: Player, delta: float) -> void:
	var gate: StageMidGate = host.mid_gate
	if gate._mid_gate_mode != "veil" or gate._mid_gate_opened:
		return
	var at_door: bool = absf(p.global_position.x - gate._mid_gate_x) <= NightRules.DOOR_NEAR and p.is_on_floor() and jam < 0.5
	if at_door:
		VeilFace.glance(host.get_viewport().get_canvas_transform() * Vector2(gate._mid_gate_x, p.global_position.y - 60.0), 0.3)
		_say("door", "문은 제가 열겠습니다. 열리는 동안 주변을 경계해 주십시오.", 2.6)
	door = minf(1.0, door + delta / NightRules.DOOR_TIME) if at_door else maxf(0.0, door - delta * 1.6)
	DeviceArt.set_lamp(gate._mid_gate_lamp, DeviceArt.DANGER.lerp(DeviceArt.AMBER, minf(door * 3.0, 1.0)))
	if door >= 1.0:
		gate._open_mid_gate()

func _lead_camera(p: Player, delta: float) -> void:
	var cam: Camera2D = host.camera
	cam.position.x = lerpf(cam.position.x, LEAD * float(p.facing), 1.0 - exp(-delta * 2.2))

# 방의 셰이더에 등과 손전등을 알려 준다. 그림이 구워진 방에서만 쓴다.
func _tell_shader() -> void:
	if BakedRoom.live == null:
		return
	var hung := PackedVector4Array()
	var bright := PackedFloat32Array()
	for l in lamps:
		if l.glow > 0.0 and hung.size() < 6:
			hung.append(Vector4(l.global_position.x, l.global_position.y, l.reach, l.foot))
			bright.append(l.glow)
	var eyes := PackedVector4Array()
	var near := PackedVector4Array()
	var far := PackedVector4Array()
	var beam := PackedFloat32Array()
	var held: Array = [torch]
	held.append_array(_torches.values())
	# 넷까지만 넘긴다. 화면 밖의 손전등이 자리를 차지하면 눈앞의 빛줄기가 벽을 비추지 못한다.
	var cam: Camera2D = host.camera
	var view: float = cam.get_screen_center_position().x
	var half: float = host.get_viewport().get_visible_rect().size.x * 0.5 / cam.zoom.x
	for n in held:
		var t := n as NightTorch if is_instance_valid(n) else null
		if t != null and absf(t.global_position.x + float(t.way) * NightRules.BEAM * 0.5 - view) > half + NightRules.BEAM * 0.5:
			continue
		if t != null and t.glow > 0.0 and eyes.size() < 4:
			eyes.append(Vector4(t.global_position.x, t.global_position.y, t.tilt, float(t.way)))
			near.append(Vector4(t.ends[0], t.ends[1], t.ends[2], t.ends[3]))
			far.append(Vector4(t.ends[4], t.ends[5], t.ends[6], t.ends[7]))
			beam.append(t.glow)
	_paint("lamp_n", hung.size())
	_paint("torch_n", eyes.size())
	if not hung.is_empty():
		_paint("lamp_at", hung)
		_paint("lamp_on", bright)
	if not eyes.is_empty():
		_paint("torch_at", eyes)
		_paint("torch_near", near)
		_paint("torch_far", far)
		_paint("torch_on", beam)

func _paint(key: String, value: Variant) -> void:
	for m in BakedRoom.live._skins.values():
		(m as ShaderMaterial).set_shader_parameter(key, value)

# ─── 요원이 한 일 ───

# 지금 쏘면 소리 없이 쓰러질 경비. 아직 요원을 모르고, 바로 앞에 있어야 한다. 방해 장치도 붙어서는 조용히 부순다.
func prey() -> Enemy:
	var p := host.player as Player
	var best: Enemy = null
	var gap: float = NightRules.CLOSE
	var near: Array[Enemy] = living()
	if is_instance_valid(_jammer) and not _jammer.dead:
		near.append(_jammer)
	for e in near:
		if e != _jammer and (e.senses.engaged() or e.senses.noticing()):
			continue
		var d: Vector2 = e.global_position - p.global_position
		var ahead: float = d.x * float(p.facing)
		if ahead > -8.0 and ahead <= gap and absf(d.y) <= 40.0:
			best = e
			gap = ahead
	return best

# 붙어서 쏘았다.
func strike() -> bool:
	var e: Enemy = prey()
	if e == null:
		return false
	silence(e)
	return true

# 소리도 불빛도 없이 쓰러뜨린다.
func silence(e: Enemy) -> void:
	e.set_meta("hushed", true)
	SfxPlayer.play("hush_shot")
	hushing = true
	e.take_damage(99)
	hushing = false
	Fx.kill_hitstop(host.get_tree())
	if e != _jammer:
		skills.quiet()

# 몸이 이만큼 가까이 겹친 것들. 방해 장치도 든다.
func near(span: Vector2) -> Array[Enemy]:
	var at: Vector2 = (host.player as Node2D).global_position
	var out: Array[Enemy] = living()
	if is_instance_valid(_jammer) and not _jammer.dead:
		out.append(_jammer)
	return out.filter(func(e: Enemy) -> bool: return absf(e.global_position.x - at.x) < span.x and absf(e.global_position.y - at.y) < span.y)

func flip_torch() -> void:
	var p := host.player as Player
	p.torch_on = not p.torch_on
	SfxPlayer.play("torch_click", 0.0, 1.0 if p.torch_on else 0.86)

func on_shot() -> void:
	marks.ring(host.player.global_position + Vector2(0.0, -30.0), NightRules.HEAR_SHOT)
	skills.shot(aim)

func on_lamp_broken(l: NightLamp) -> void:
	marks.ring(Vector2(l.global_position.x, l.foot - 20.0), NightRules.HEAR_LAMP)

# 마주 보고 쏜 총알을 경비의 방탄조끼가 버텼다.
func on_held() -> void:
	_say("plate", "방탄조끼가 앞에서 쏜 총알을 막습니다. 등 뒤에서 쏘면 한 발에 쓰러집니다.", 3.4)

# 경비가 요원을 알아챘다.
func on_seen(e: Enemy) -> void:
	if _spot.is_empty():
		_spot = [e.global_position + Vector2(0.0, EnemySenses.EYE_Y), host.player.global_position + Vector2(0.0, -28.0)]

# ─── 쓰러지고 다시 서기 ───

# 요원이 쓰러졌다(StageDeath). 이 방이 맡으면 참을 준다.
func fall() -> bool:
	if not NightRules.on:
		return false
	if not _falling:
		_falling = true
		falls += 1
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
	_falling = false

# 늦춘 속도와 상관없이 secs 초를 기다린다.
func _real(secs: float) -> bool:
	await host.get_tree().create_timer(secs, false, false, true).timeout
	return host.is_inside_tree()

# 몇째 만남(0 부터)의 처음으로 건너뛴다.
func skip_to(act: int) -> void:
	now = clampi(act, 0, (_plan["acts"] as Array).size() - 1)
	owed = now
	_restart()

func _restart() -> void:
	var p := host.player as Player
	for g: String in ["enemy_bullet", "player_bullet"]:
		for b in host.get_tree().get_nodes_in_group(g):
			b.queue_free()
	GameState.player_hp = GameState.effective_max_hp()
	p.global_position = (_plan["acts"][now] as Dictionary)["start"]
	p.velocity = Vector2.ZERO
	p.facing = 1
	p.dash_timer = 0.0
	p.dash_cd = 0.0
	p.attack_cd = 0.0
	p.fire_slow_t = 0.0
	p.invuln = 0.4
	p.torch_on = false
	p.aim_tilt = 0.0
	p.reset_physics_interpolation()
	var rig := p.visual as AgentRig
	if rig != null:
		rig.rise()
	var all: Array = _plan["guards"]
	for i in all.size():
		if int((all[i] as Dictionary).get("act", 0)) >= now or not _downed[i]:
			_post(i)
	var hung: Array = _plan.get("lamps", [])
	for i in hung.size():
		if int((hung[i] as Dictionary).get("act", 0)) >= now:
			lamps[i].mend(true)
	_plant()
	alarm.reset()
	skills.reset(p)
	host.subtitles.hush()            # "10초만 버티십시오"는 쓰러지기 전의 일이다
	_hush = 0.3
	_later.clear()
	_stood = 0.8
	for n in _crew_bodies:
		if is_instance_valid(n):
			(n as Node).queue_free()
	_crew_bodies = []
	LightsOut.flash_t = 0.0
	LightsOut.wave_r = 0.0
	reach = NightRules.DARK_SEE
	marks.recall()
	if not _spot.is_empty():
		marks.recall(_spot[0], _spot[1])
	_spot = []
	var cam: Camera2D = host.camera
	cam.position.x = LEAD
	cam.reset_smoothing()
	tick(0.0)

func _step_acts(p: Player) -> void:
	var acts: Array = _plan["acts"]
	while now + 1 < acts.size() and p.global_position.x >= float((acts[now + 1] as Dictionary)["x"]):
		now += 1
		owed += 1
		marks.recall()
		GameState.player_hp = GameState.effective_max_hp()       # 다시 시작하면 가득 차므로, 이어서 온 요원도 같은 몸으로 시작한다
	if not _spot.is_empty() and not fighting():
		_spot = []
	# 만남을 지나면 스킬을 하나 고른다. 싸우거나 뛰는 중에 화면을 멈추지 않고, 조용해지면 띄운다.
	if owed > 0 and Trial.live != null and not host.goal_reached and p.is_on_floor() and not alarm.on and not fighting() and _stood <= 0.0:
		owed -= 1
		Trial.live.offer()

# 출구에 닿았다.
func finish() -> void:
	(host.player as Player).clear_protect = true
	host.stage_clear._walk_out()
	if Trial.live != null:
		Trial.live.done(self)

# ─── VEIL 의 말 ───
# 한 방에서 같은 말을 두 번 하지 않는다. 다시 시작해도 마찬가지다.
# 말하는 중에 할 말이 또 생기면 끝나기를 기다린다. 너무 늦어 때를 놓쳤으면 하지 않고 다음 기회로 미룬다.
const STALE: float = 3.0

# now 는 때를 놓치면 소용없는 말이다. 하던 말이 끝나기를 기다리지 않는다.
func _say(key: String, line: String, secs: float, now_: bool = false, about: Enemy = null) -> void:
	if _told.has(key) or jam >= 0.5:
		return
	_told[key] = true
	if _hush > 0.0 and not now_:
		_later.append([key, line, secs, _t + STALE])
		return
	_hush = secs + 0.6
	_about = about
	host.subtitles._show_veil_subtitle(line, secs, false, now_)

func _speak(p: Player, delta: float) -> void:
	_hush = maxf(0.0, _hush - delta)
	while _hush <= 0.0 and not _later.is_empty():
		var q: Array = _later.pop_front()
		_told.erase(q[0])
		if _t <= float(q[3]):
			_say(str(q[0]), str(q[1]), float(q[2]))
	if _hush > 0.0:
		return
	var one := _guards[0] as Enemy if is_instance_valid(_guards[0]) else null
	if _t >= 0.7 and now == 0 and one != null and not one.dead and one.senses.mood == EnemySenses.Mood.UNAWARE and one.dir > 0:
		_say("first", "경비가 이쪽에 등을 돌리고 있습니다. 바짝 붙어서 쏘면 아무도 듣지 못합니다.", 3.8, false, one)
	if _hush > 0.0:
		return
	for e in living():
		if e.senses.seeking() and p.global_position.distance_to(e.global_position) < 520.0:
			_say("seek", "경비가 소리를 듣고 살피러 옵니다. 그 자리에서 비키십시오.", 3.2)
			return
	if aim.target is NightLamp:
		_say("lamp", "저 전등을 쏘면 어두워집니다. 대신 깨지는 소리가 납니다.", 3.2)
	elif now >= 2 and marks.hears_steps():
		_say("steps", "발소리는 들리는데 제 눈에는 안 보입니다. 손전등으로 비춰 주십시오.", 4.2)
