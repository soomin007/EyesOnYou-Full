class_name NightShafts
extends Node2D

# 천장의 창살로 떨어지는 빛줄기. 바깥에서 드는 빛이라 총으로 끌 수 없다(등은 NightLamp).
# 걸어서 지나면 경비가 보지만, 대시로 가로지르면 경비가 알아채는 데 걸리는 시간(NightRules.REACT)보다 먼저 어둠에 닿는다.
# 새로 정한 규칙은 없다. 빛 속에서는 멀리서도 보인다는 것과 사람은 한 박자 늦게 알아챈다는 것이 여기서 만날 뿐이다.
#
# 방의 자료 "night" 의 "shafts" 에 적는다.
#   "x"      바닥에 닿은 빛의 가운데          "foot"  그 바닥의 높이
#   "half"   눈에 보이는 빛의 반너비           "lean"  한 칸 내려갈 때마다 오른쪽으로 가는 만큼
#   "hole"   구운 그림에서 빛이 드는 구멍의 가운데와 높이(3D). 비우면 뒤의 벽은 따로 밝히지 않는다
#   "lift"   빛이 닿은 데를 구운 그림보다 얼마나 밝히는가. x 는 걷는 면, y 는 그 뒤의 벽
#   "gain"   걷는 면의 공기에 비치는 빛의 세기
#
# 벽과 바닥이 밝아지는 것은 방의 셰이더(night_shaft.gdshaderinc)가 맡고, 걷는 면의 공기에 비치는 빛은 여기서 그린다.
# 지켜보는 경비가 있으면 바닥에 닿은 빛의 둘레가 주황이 된다. 요원이 그 빛에 들어서면 경비의 눈에서 요원에게로 눈길이 뻗고,
# 다 닿기 전에 어둠에 들면 끊긴다. 알아채기까지 얼마나 남았는지를 이렇게 보여 주는 것은 Shadow Tactics 를 따랐다.

const LOOK: Shader = preload("res://assets/shaders/night_shaft.gdshader")
const TOP: float = 60.0              # 빛줄기를 여기서부터 그린다. 화면에 들어오는 가장 높은 자리보다 위다
const SLACK: float = 7.5             # 눈에 보이는 가장자리에서 이만큼 들어와야 드러난다. 옷깃이 스친 것까지 들킨 것으로 치면 억울하다
const RIM: float = 1.35              # 가장자리가 부드럽게 끊기도록 그림을 이만큼 넓게 편다
const AIR: float = 0.34              # 구운 그림의 뿌연 빛줄기가 어둠 속에 남는 몫
const SNAP: float = 0.42             # 끊긴 눈길이 사라지는 시간
const WASH: float = 0.9              # 요원이 지나간 빛이 가라앉는 시간
const FRESH: float = 0.20            # 눈길이 끊긴 지 이만큼 안에 어둠에 들어야 들키지 않고 건넌 것으로 친다
const HELD: float = 0.28             # 빛을 뚫으며 누른 공격을 이만큼까지 참아 준다
const LATE: float = 0.20             # 대시가 끝나고 이만큼 지날 때까지 누른 공격도 참아 준다
const SHORT: float = 60.0            # 코앞까지 이만큼 모자라도 참아 준다. 걸어서 0.25초 거리다
const LUNGE: float = 30.0            # 대시로 빛을 뚫고 나온 직후에는 이만큼 더 먼 경비까지 코앞으로 친다
const WARNED: float = 340.0          # 빛까지 이만큼 남았으면 VEIL 이 그 빛을 지켜보는 경비를 말한다

class Shaft:
	var x: float = 0.0
	var foot: float = 600.0
	var half: float = 50.0
	var lean: float = 0.0
	var air: MeshInstance2D = null
	var watched: float = 0.0         # 이 빛을 지켜보는 경비가 있는 정도(0~1)
	var flare: float = 0.0           # 요원이 지나며 흩뜨린 정도(0~1)
	var paid: bool = false           # 들키지 않고 건넌 값을 이미 주었는가. 쓰러졌다 다시 서도 또 주지 않는다
	var brow: float = 0.0            # 바닥의 앞 모서리가 요원의 줄보다 화면에서 얼마나 아래에 있는가. 빛은 그 모서리까지 닿는다

	func mid(y: float) -> float:
		return x + lean * (y - foot)

	func light_at(at: Vector2) -> float:
		return 0.0 if at.y > foot + 6.0 else smoothstep(6.0, -6.0, absf(at.x - mid(at.y)) - half + SLACK)

var all: Array[Shaft] = []
var inside: Shaft = null             # 요원이 지금 들어 있는 빛
var _worst: float = 0.0              # 이번에 들어온 뒤 눈길이 가장 가까이 닿은 정도(0~1)
var _since: float = INF              # 마지막으로 눈길이 뻗어 있던 뒤 지난 시간
var _slowed: bool = false
var _wish: float = 0.0               # 참고 있는 공격이 살아 있는 남은 시간
var _letting: bool = false           # 참았던 공격을 지금 내보내는 중이다
var _gaze: Dictionary = {}           # 경비 -> 눈길이 뻗은 정도(0~1)
var _cut: Array = []                 # 끊긴 눈길 [경비의 눈, 끝, 지난 시간]
var _me: Vector2 = Vector2.ZERO      # 요원의 가슴

static func hang(host: Node, list: Array) -> NightShafts:
	if list.is_empty():
		return null
	var out := NightShafts.new()
	out.name = "NightShafts"
	out.z_index = 4
	out.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for d: Dictionary in list:
		out._add(d)
	host.add_child(out)
	out._tell(list)
	return out

func _add(d: Dictionary) -> void:
	var s := Shaft.new()
	s.x = float(d["x"])
	s.foot = float(d.get("foot", 600.0))
	s.half = float(d.get("half", 50.0))
	s.lean = float(d.get("lean", 0.0))
	all.append(s)
	var m := ShaderMaterial.new()
	m.shader = LOOK
	m.set_shader_parameter("cloud_tex", load(NightBeam.CLOUD))
	m.set_shader_parameter("foot", s.foot)
	m.set_shader_parameter("gain", float(d.get("gain", 0.30)))
	var w: float = s.half * RIM
	var up: float = s.mid(TOP)
	var arr: Array = NightBeam._arrays(PackedVector2Array([Vector2(up - w, TOP), Vector2(up + w, TOP), Vector2(s.x + w, s.foot), Vector2(s.x - w, s.foot)]), PackedInt32Array([0, 1, 2, 0, 2, 3]))
	arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(-RIM, 0.0), Vector2(RIM, 0.0), Vector2(RIM, 1.0), Vector2(-RIM, 1.0)])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	s.air = MeshInstance2D.new()
	s.air.name = "Air"
	s.air.z_index = -3               # 인물보다 앞이고 표시보다 뒤다. 등의 빛줄기와 같은 높이다
	s.air.mesh = mesh
	s.air.material = m
	add_child(s.air)

# 방의 셰이더에 빛의 자리를 알려 준다. 빛은 움직이지 않으므로 한 번이면 된다.
func _tell(list: Array) -> void:
	if BakedRoom.live == null:
		return
	var at := PackedVector4Array()
	var sky := PackedVector4Array()
	var lift := PackedVector2Array()
	for i in all.size():
		var s: Shaft = all[i]
		var d: Dictionary = list[i]
		var hole: Vector2 = d.get("hole", Vector2(-9000.0, 0.0))
		at.append(Vector4(s.x, s.foot, s.lean, s.half))
		sky.append(Vector4(hole.x, hole.y, float(d.get("fall", s.lean)), float(d.get("wide", s.half))))
		lift.append(d.get("lift", Vector2(2.0, 2.0)))
	var tell := {"shaft_at": at, "shaft_sky": sky, "shaft_lift": lift, "shaft_n": all.size(), "shaft_air": AIR}
	for m in BakedRoom.live._skins.values():
		for key: String in tell:
			(m as ShaderMaterial).set_shader_parameter(key, tell[key])

func light_at(at: Vector2) -> float:
	var out: float = 0.0
	for s in all:
		out = maxf(out, s.light_at(at))
	return out

# 요원이 다시 섰다. 쓰러지기 전에 빛을 건너던 일은 잊는다.
func calm() -> void:
	inside = null
	_wish = 0.0
	_gaze = {}
	_cut = []

# StageNight 가 요원의 드러남을 잰 다음에 부른다.
func tick(delta: float, p: Player) -> void:
	_me = p.global_position + Vector2(0.0, -30.0)
	var was: Shaft = inside
	inside = _around(p)
	var guards: Array[Enemy] = NightRules.stage.living()
	var out: float = BakedRoom.brink()
	var eye: Vector2 = Depth.eye(self)
	for s in all:
		s.brow = Depth.seen(Vector2(eye.x, s.foot), -out, eye).y - s.foot
		(s.air.material as ShaderMaterial).set_shader_parameter("brow", Vector2(s.lean, 1.0) * s.brow)
		var seen: bool = guards.any(func(e: Enemy) -> bool: return not e.senses.engaged() and _watches(e, s))
		s.watched = move_toward(s.watched, 1.0 if seen else 0.0, delta * 4.0)
		s.flare = 1.0 if s == inside else maxf(0.0, s.flare - delta / WASH)
		s.air.modulate.a = LightsOut.dark
		(s.air.material as ShaderMaterial).set_shader_parameter("flare", s.flare)
	_follow(guards)
	_since = 0.0 if not _gaze.is_empty() else _since + delta
	if inside != null:
		if was != inside:
			_worst = 0.0
			_slowed = false
		for k: float in _gaze.values():
			_worst = maxf(_worst, k)
		if not _slowed and _worst > 0.0 and p.dash_timer > 0.0:
			_slowed = true
			p._slow_down(Player.NEAR_DODGE_RATE, Player.NEAR_DODGE_SLOW)
	elif was != null and _worst > 0.0 and _since < FRESH and LightsOut.hides() and not NightRules.stage.fighting():
		_slip(p, was)
	_loose(p, delta)
	_teach(p, guards)
	for c in _cut:
		c[2] += delta
	_cut = _cut.filter(func(c: Array) -> bool: return c[2] < SNAP)
	queue_redraw()

func _around(p: Player) -> Shaft:
	for s in all:
		for y: float in [-6.0, -28.0, -48.0]:      # StageNight._expose 가 재는 높이와 같다
			if s.light_at(p.global_position + Vector2(0.0, y)) >= 0.5:
				return s
	return null

# 이 경비의 눈에 이 빛의 바닥이 들어오는가.
func _watches(e: Enemy, s: Shaft) -> bool:
	for side: float in [-0.6, 0.6]:
		var spot := Vector2(s.mid(s.foot - 18.0) + s.half * side, s.foot - 18.0)
		if e.senses.sees_spot(spot) and e.is_clear(e.global_position + Vector2(0.0, EnemySenses.EYE_Y), spot):
			return true
	return false

# 요원을 알아채 가는 경비의 눈길. 요원이 빛에 들어온 뒤부터 센다.
func _follow(guards: Array[Enemy]) -> void:
	for e in guards:
		var k: float = 0.0 if e.senses.engaged() or e.senses.noticing() else clampf(e.senses._spied / NightRules.REACT, 0.0, 1.0)
		if k > 0.0 and (inside != null or _gaze.has(e)):
			_gaze[e] = k
		elif _gaze.has(e):
			if not e.senses.engaged() and not e.senses.noticing():
				var eye: Vector2 = e.global_position + Vector2(0.0, EnemySenses.EYE_Y)
				_cut.append([eye, eye.lerp(_me, _gaze[e]), 0.0])
			_gaze.erase(e)
	for e in _gaze.keys():
		if not is_instance_valid(e) or not guards.has(e):
			_gaze.erase(e)

# 들키지 않고 건넜다. 대시로 총알을 흘려보냈을 때와 같은 손맛이고, 회복 조각은 빛마다 한 번만 준다.
func _slip(p: Player, s: Shaft) -> void:
	SfxPlayer.play("near_dodge")
	Fx.shockwave(p.get_parent(), p.global_position + Player.CHEST, 78.0, Fx.DASH_SKY)
	var rig := p.visual as AgentRig
	if rig != null:
		rig.leave_ghost(p.get_parent(), Color(Fx.DASH_SKY.r, Fx.DASH_SKY.g, Fx.DASH_SKY.b, 0.85), 0.30)
	if not s.paid and not NightRules.trial:
		s.paid = true
		GameState.gain_heal_shard()
		HealShardPips.pop_over(p)
	NightRules.stage._say("slip", "경비가 알아채지 못했습니다. 빛을 이만큼 빨리 지나가면 들키지 않습니다.", 3.2)

# ─── 빛을 뚫고 나가 쏘기 ───
# 빛 바로 뒤에 선 경비는 빛을 뚫고 나온 대시가 닿는 자리에 있다. 닿은 다음에야 누르라고 하면 누를 틈이 0.1초뿐이라 손이 따라가지 못한다.
# 그래서 대시 도중에 누른 공격은 코앞에 닿을 때까지 참았다가 나간다. 이미 요원을 알아챈 경비에게는 참지 않는다.
# 대시가 끝날 때 방향에서 손을 떼면 몇 걸음 모자란 데 선다. 그 직후에는 코앞을 조금 넓게 치고(lunge), 그래도 닿지 않으면 참았던 공격을 그대로 내보낸다.

func holds_fire(p: Player) -> bool:
	if _letting or _beyond(p) == null:
		return false
	_wish = HELD
	return true

func _loose(p: Player, delta: float) -> void:
	if _wish <= 0.0:
		return
	_wish -= delta
	if _wish <= 0.0 or NightRules.stage.prey() != null:
		_wish = 0.0
		_letting = true
		p._try_attack()
		_letting = false

# 코앞을 얼마나 더 멀리까지 치는가. 방금 대시로 빛을 뚫고 나왔을 때만 늘어난다(StageNight.prey).
func lunge(p: Player) -> float:
	var gone: float = _gone(p)
	return LUNGE if gone >= Player.DASH_DURATION and gone <= Player.DASH_DURATION + LATE and _lit_between(p, _from(p, gone), p.global_position.x) else 0.0

# 지금의 대시가 빛을 사이에 두고 닿으려는 경비. 없으면 null 이다.
func _beyond(p: Player) -> Enemy:
	var gone: float = _gone(p)
	if gone > Player.DASH_DURATION + LATE or NightRules.stage.prey() != null:
		return null
	for e in NightRules.stage.living():
		var d: Vector2 = e.global_position - p.global_position
		var ahead: float = d.x * float(p.facing)
		if e.senses.engaged() or e.senses.noticing() or absf(d.y) > 40.0 or ahead <= 0.0:
			continue
		if ahead <= NightRules.CLOSE + maxf(p.dash_timer, 0.0) * _fast() + SHORT and _lit_between(p, _from(p, gone), e.global_position.x):
			return e
	return null

func _fast() -> float:
	return Player.DASH_SPEED * (1.3 if GameState.get_skill_tier("dash_boost") >= 2 else 1.0)

# 대시를 시작한 뒤 지난 시간.
func _gone(p: Player) -> float:
	return p.get_dash_cd_max() - p.dash_cd if p.dash_cd > 0.0 else INF

# 대시를 시작한 자리. 대시가 끝난 뒤에는 걸어온 만큼을 더 뺀다.
func _from(p: Player, gone: float) -> float:
	return p.global_position.x - float(p.facing) * (minf(gone, Player.DASH_DURATION) * _fast() + maxf(gone - Player.DASH_DURATION, 0.0) * Player.SPEED)

func _lit_between(p: Player, from: float, to: float) -> bool:
	var way: float = float(p.facing)
	for s in all:
		var mid: float = s.mid(p.global_position.y - 28.0)
		if (mid - from) * way > 0.0 and (to - mid) * way > 0.0:
			return true
	return false

# ─── VEIL 의 말 ───

func _teach(p: Player, guards: Array[Enemy]) -> void:
	var stage: StageNight = NightRules.stage
	if inside != null or stage.alarm.on or stage.fighting() or not GameState.has_skill("dash"):
		return
	for s in all:
		var gap: float = (s.x - p.global_position.x) * float(p.facing) - s.half
		if gap <= 0.0 or gap > WARNED:
			continue
		var eye: Enemy = null
		for e in guards:
			var past: float = (e.global_position.x - s.x) * float(p.facing)
			if past < 0.0 and (e.global_position.x - p.global_position.x) * float(p.facing) > 0.0 and absf(e.global_position.y - s.foot) < 40.0:
				return                   # 빛에 닿기 전에 먼저 만날 경비가 있다. 그 일이 끝난 다음에 말한다
			if past > 0.0 and not e.senses.engaged() and _watches(e, s):
				eye = e
		if eye == null:
			return
		if absf(eye.global_position.x - s.x) < s.half + 110.0:
			stage._say("pierce", "경비가 빛 바로 뒤에 서 있습니다. 대시로 빛을 뚫고 나가 곧장 쏘십시오.", 3.4, true, eye)
		else:
			stage._say("cross", "경비가 저 빛을 지켜보고 있습니다. 걷지 말고 대시로 가로지르십시오.", 3.2, true, eye)
		return

func _draw() -> void:
	var on: float = LightsOut.dark * (1.0 - (NightRules.stage.jam if NightRules.stage != null else 0.0))
	if on <= 0.0:
		return
	# 바닥에 닿은 빛의 둘레. 지켜보는 경비가 있으면 주황으로 또렷해진다.
	for s in all:
		var c: Color = Color(1.0, 0.93, 0.80, 0.34).lerp(Color(NightMarks.PAST, 0.95), s.watched)
		c.a *= on
		var y: float = s.foot - 1.0 + s.brow
		var mid: float = s.mid(y)
		for side: float in [-1.0, 1.0]:
			var foot := Vector2(mid + s.half * side, y)
			draw_line(foot, foot + Vector2(-s.lean, -1.0) * (12.0 + s.brow), c, 1.6, true)
		draw_line(Vector2(mid - s.half, y), Vector2(mid + s.half, y), c, 1.6, true)
	for e in _gaze:
		if is_instance_valid(e):
			var eye: Vector2 = (e as Enemy).global_position + Vector2(0.0, EnemySenses.EYE_Y)
			_draw_gaze(eye, eye.lerp(_me, _gaze[e]), _gaze[e], on)
			draw_dashed_line(eye.lerp(_me, _gaze[e]), _me, Color(NightMarks.PAST, 0.34 * on), 1.2, 6.0, true, true)
	for c in _cut:
		var gone: float = c[2] / SNAP
		_draw_gaze((c[0] as Vector2).lerp(c[1], smoothstep(0.0, 1.0, gone) * 0.55), c[1], 0.4, on * (1.0 - gone) * (1.0 - gone))

func _draw_gaze(from: Vector2, to: Vector2, k: float, a: float) -> void:
	var c: Color = NightMarks.PAST.lerp(NightMarks.THREAT, smoothstep(0.35, 1.0, k))
	draw_polyline_colors(PackedVector2Array([from, to]), PackedColorArray([Color(c, 0.15 * a), Color(c, 0.95 * a)]), 2.4, true)
	draw_circle(to, 3.4, Color(c, a), true, -1.0, true)
