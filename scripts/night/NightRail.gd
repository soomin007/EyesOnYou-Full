class_name NightRail
extends Node2D

# 눈을 잃은 VEIL 과 지나는 방(정비 갱도, docs/design/dark_rooms.md). 윤곽도 바닥의 줄도 조준도 없다.
# 천장의 레일을 오가는 탐조등이 이 방에 하나뿐인 빛이고, 적이 켠 그 빛이 스친 것만 보인다. 그래서 빛을 피해 숨지 않고 빛의 바로 뒤를 따라간다.
#
#   빛이 스친 경비는 모습이 드러나고, 눈이 부셔서 잠깐 앞을 못 본다(EnemySenses.dazed. 방의 불이 갑자기 꺼졌을 때와 같다).
#   앞서가는 빛은 요원과의 거리로 빠르기를 정한다. 바싹 붙으면 서두르고 뒤처지면 늦춘다. 그래서 서서 기다릴 일이 없다.
#   구간의 끝에서는 되돌아온다. 대피 칸에 숨거나, 경비가 알아채는 데 걸리는 시간(NightRules.REACT)보다 먼저 대시로 뚫고 나간다.
#   빛에 걸리면 등이 멈춰서 요원을 따라오며 무전을 친다. 경비의 무전과 같은 시간(NightRules.CALL)이고, 빛에서 벗어나면 끊긴다.
#   마지막에는 따라가던 그 빛이 수색대를 데리고 등 뒤에서 온다. 앞에는 빛이 없고, VEIL 이 출구에서 내는 소리가 닿는 순간에만 길과 경비가 보인다.
#
# 방의 자료는 "night" 와 나란히 "night_rail" 에 적는다. 레일은 구운 기계(gear)라 웹에서 미리 받아야 하므로 맨 위에 둔다(RoomPages.GEAR).
#   "from", "to"    레일의 두 끝            "y"  레일의 높이            "foot"  빛이 닿는 바닥
#   "lights"        [{"from", "to": 훑는 구간의 두 끝, "wake": 요원이 여기를 지나면 켜진다. 적지 않으면 처음부터 켜져 있다}]
#   "hunt"          {"act": 이 만남부터, "light": 이 등이, "to": 여기까지 등 뒤에서 따라온다}. night 의 경비 가운데 "late" 인 것이 함께 온다
#   "call"          {"act": 이 만남부터, "pos": VEIL 이 소리를 내는 자리}

enum Way { OFF, WAIT, GO, TURN, BACK, HOLD }

const DROP: float = 18.0             # 레일에서 등의 유리까지
const HALF: float = 90.0             # 바닥에 고인 빛의 반너비. 대피 칸의 너비와 같다
const BRIGHT: float = 2.2            # 방의 그림이 본래 어두워서, 구운 그대로 되돌리기만 해서는 빛이 든 티가 나지 않는다
const SLACK: float = 7.5             # 눈에 보이는 가장자리에서 이만큼 들어와야 걸린다
const PULL: float = 1100.0           # 빨라지고 느려지는 정도(px/초²)
# 앞서가는 빛
const MEET: float = 260.0            # 요원이 이만큼 가까이 오면 앞서기 시작한다
const LEAD: float = 230.0            # 이만큼 벌어져 있으면 요원의 걸음과 같은 빠르기로 간다
const KEEN: float = 2.0
const SLOW: float = 110.0
const FAST: float = 430.0
const CREEP: float = 205.0           # 요원이 구간에 남아 있으면 뒤에서 다시 훑고 온다. 걷는 요원을 따라잡지는 못한다
const LINGER: float = 0.9
const TURN: float = 0.15             # 끝에서 멈춰 있는 시간. 늦추고 다시 빨라지는 시간까지 더하면 0.6초쯤이다
const SAID: float = 260.0            # 끝에 이만큼 가까워지면 VEIL 이 미리 알려 준다. 되돌아온 빛이 요원에게 닿기까지 2초쯤 남는다
const BACK: float = 280.0            # 걸어서 뚫으면 0.3초가 넘게 걸려 들키고, 대시로는 0.17초면 지난다
# 빛에 걸렸을 때
const CHASE: float = 240.0           # 요원의 걸음과 같다. 걸어서는 떼어 내지 못하고 대시 한 번이면 벗어난다
const LOST: float = 0.22
const REST: float = 2.6              # VEIL 이 방의 불을 끈 뒤 등이 다시 켜지기까지
const SOON: float = 0.8              # 등 뒤에서 오는 빛은 이만큼 뒤에 온다. 화면 밖에서 켜지므로 갑작스럽지 않다
# 등 뒤에서 오는 빛
const FETCH: float = 230.0           # 요원의 뒤로 이만큼 물러나서 수색대를 만나 되돌아온다
const TAIL: float = 280.0            # 달아나는 요원의 뒤에서 이만큼 떨어져 온다. 화면 왼쪽 끝에 빛이 다 들어온다
const RUSH: float = 470.0
const ESCORT: float = 160.0          # 요원을 지나친 뒤 수색대와 함께 가는 빠르기
const BEHIND: Array[float] = [106.0, 154.0, 202.0]       # 수색대가 빛의 가운데에서 이만큼 뒤를 걷는다
const JOG: float = 380.0
const UNSEEN: float = 520.0          # 화면 밖에서는 빛도 수색대도 이만큼 서두른다. 숨어서 기다리는 시간이 짧아진다
# 보이는 것
const DAZZLE: float = 0.95           # 빛이 스친 경비가 앞을 못 보는 시간. 230px 뒤를 걷는 요원이 코앞에 닿고도 조금 남는다
const GHOST: float = 0.90            # 빛이 지나간 뒤 모습이 눈에 남는 시간
const NEAR: float = 90.0             # 어둠 속에서도 이만큼 가까우면 그대로 보이고
const FAR: float = 190.0             # 이보다 멀면 안 보인다. 경비가 어둠 속의 요원을 보는 거리와 같다
const EARS: float = 640.0            # 이 방의 VEIL 은 귀에 기댄다. 발소리를 더 멀리서 듣는다(NightMarks.EARS 는 520)
# VEIL 이 출구에서 내는 소리
const SPREAD: float = 1250.0         # 소리가 퍼지는 빠르기. 앞의 방들에서 VEIL 이 방을 훑던 빠르기와 같다
const ECHO: float = 0.75             # 소리가 닿은 경비의 윤곽이 남는 시간
const SLOWEST: float = 1.55          # 멀리 있을 때 소리와 소리의 사이
const QUICKEST: float = 0.80         # 출구 바로 앞에서

const COLD: Color = Color(0.80, 0.91, 1.0)
const SNAP: float = 0.42             # 끊긴 눈길이 사라지는 시간

# 레일에 매달린 등 하나.
class Light:
	extends Node2D

	var span: Vector2 = Vector2.ZERO # 자료에 적힌 구간
	var from: float = 0.0            # 지금 오가는 구간. 등 뒤에서 올 때는 넓어진다
	var to: float = 0.0
	var wake: float = -INF
	var foot: float = 0.0
	var woken: bool = false
	var hunts: bool = false          # 등 뒤에서 온다
	var way: int = Way.OFF
	var was: int = Way.GO            # 요원에게 걸리기 전에 가던 쪽
	var v: float = 0.0
	var t: float = 0.0               # 지금 하는 일을 시작한 뒤 지난 시간
	var rest: float = 0.0            # 꺼졌다가 다시 켜지기까지 남은 시간
	var lit: bool = false
	var glow: float = 0.0            # 눈에 보이는 밝기(0~1)
	var eye: float = 0.0             # 요원을 알아채 가는 정도(0~1)
	var call_t: float = 0.0          # 무전을 친 시간
	var out: float = 0.0             # 요원이 빛에서 벗어나 있는 시간
	var inside: bool = false
	var side: float = 0.0            # 요원이 어느 쪽에서 들어왔는가
	var slowed: bool = false
	var paid: bool = false           # 들키지 않고 건넌 값을 이미 주었는가
	var shaft: MeshInstance2D = null
	var cart: BakedProp = null
	var glass: Node2D = null
	var hum: AudioStreamPlayer2D = null
	var _tone: Color = Color.BLACK

	func _ready() -> void:
		z_index = 1
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var tall: float = foot - position.y - DROP
		var slope: float = (HALF - NightLamp.TOP_HALF) / tall
		shaft = MeshInstance2D.new()
		shaft.name = "Shaft"
		shaft.position = Vector2(0.0, DROP)
		var w0: float = NightLamp.TOP_HALF + 16.0
		var w1: float = HALF + 16.0
		shaft.mesh = NightBeam._sheet(PackedVector2Array([Vector2(-w0, 0.0), Vector2(w0, 0.0), Vector2(w1, tall), Vector2(-w1, tall)]), PackedInt32Array([0, 1, 2, 0, 2, 3]))
		var m: ShaderMaterial = NightBeam._mat(atan(slope), tall * 1.5, NightLamp.TOP_HALF / slope, COLD, 0.34)
		m.set_shader_parameter("axis", Vector2(0.0, 1.0))
		shaft.material = m
		add_child(shaft)
		cart = BakedProp.make("gear", "trolley", func(p: MachinePainter) -> void: p.put("trolley", 0, Vector2.ZERO, 2.0, 0.0, true), 30.0, Rect2(-24.0, -14.0, 48.0, 44.0))
		if cart != null:
			cart.mat.set_shader_parameter("night_lit", 0.42)
			add_child(cart)
		glass = Node2D.new()
		glass.material = Fx.material()
		glass.draw.connect(_draw_glass)
		add_child(glass)

	# 이 자리에 빛이 드는 정도(0~1). 0.5 가 경계다.
	func light_at(at: Vector2) -> float:
		var top: float = position.y + DROP
		if glow < 0.5 or at.y < top or at.y > foot + 6.0:
			return 0.0
		return smoothstep(6.0, -6.0, absf(at.x - position.x) - lerpf(NightLamp.TOP_HALF, HALF, (at.y - top) / (foot - top)) + SLACK)

	# 요원을 알아채 갈수록 주황으로, 걸리면 붉게 물든다.
	func paint(delta: float) -> void:
		glow = move_toward(glow, 1.0 if lit else 0.0, delta / 0.22)
		var tone: Color = COLD.lerp(NightMarks.PAST, eye).lerp(NightMarks.THREAT, clampf(call_t / NightRules.CALL, 0.0, 1.0) * 0.8)
		shaft.visible = glow > 0.0
		shaft.modulate.a = glow
		if tone != _tone:
			_tone = tone
			(shaft.material as ShaderMaterial).set_shader_parameter("tone", Vector3(tone.r, tone.g, tone.b))
		glass.visible = glow > 0.0
		glass.queue_redraw()

	func _draw_glass() -> void:
		Fx.shape(glass, FxRecipes.K_GLOW, Vector2(0.0, DROP), Vector2(44.0, 34.0), Color(_tone, 0.75 * glow))
		Fx.shape(glass, FxRecipes.K_CORE, Vector2(0.0, DROP), Vector2(9.0, 6.0), Color(_tone.lerp(Color.WHITE, 0.5), glow))

	func _draw() -> void:
		if cart == null:
			draw_colored_polygon(PackedVector2Array([Vector2(-17.0, 2.0), Vector2(17.0, 2.0), Vector2(13.0, 15.0), Vector2(-13.0, 15.0)]), Color(0.24, 0.27, 0.32))

var night: StageNight = null
var lights: Array[Light] = []
var hunting: int = 0                 # 0 아직, 1 빛이 화면 밖으로 물러난다, 2 수색대와 함께 등 뒤에서 온다
var _plan: Dictionary = {}
var _squad: Array[int] = []          # 늦게 들어오는 경비의 순서(night 의 guards)
var _left: Dictionary = {}           # 경비 -> 빛이 스친 모습이 눈에 남아 있는 정도(0~1)
var _heard: Dictionary = {}          # 경비 -> VEIL 의 소리가 닿은 뒤 윤곽이 남아 있는 정도(0~1)
var _shown: Dictionary = {}          # 경비 -> 겨눌 수 있을 만큼 드러난 정도(0~1)
var _cut: Array = []                 # 끊긴 눈길 [등의 유리, 끝, 지난 시간]
var _me: Vector2 = Vector2.ZERO      # 요원의 가슴
var _ring: float = -1.0              # 퍼지고 있는 소리의 반지름. 0보다 작으면 없다
var _rang: bool = false              # 이번 소리가 요원에게 닿았는가
var _next: float = 0.4               # 다음 소리까지
var _soles: Array = []               # 요원이 디딘 자리 [자리, 지난 시간]
var _beat: int = 0
var _since: float = 0.0              # 마지막 만남이 시작된 뒤 지난 시간

static func hang(owner: StageNight, d: Dictionary) -> NightRail:
	if d.is_empty():
		return null
	var out := NightRail.new()
	out.name = "NightRail"
	out.night = owner
	out._plan = d
	out.z_index = 4
	out.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# 레일과 두 끝의 멈춤쇠는 밝은 방의 수색 빔과 같은 물건이다. 움직이지 않게 세워 두고 레일만 빌린다.
	var rail := SweepBeam.new()
	rail.name = "Rail"
	owner.host.add_child(rail)
	rail.setup({"x_start": d["from"], "x_end": d["to"], "y_top": d["y"], "arm_x": INF}, [], 90.0)
	rail.set_physics_process(false)
	if rail._cart != null:
		rail._cart.visible = false
	owner.host.add_child(out)
	owner.host.terrain._hide_hint_shown = true      # 칸에 숨는 법은 빛이 되돌아올 때 말한다(_teach)
	for one: Dictionary in d["lights"]:
		var l := Light.new()
		l.name = "Light"
		l.span = Vector2(float(one["from"]), float(one["to"]))
		l.wake = float(one.get("wake", -INF))
		l.foot = float(d["foot"])
		l.position = Vector2(l.span.x, float(d["y"]))
		out.lights.append(l)
		out.add_child(l)
	var all: Array = owner._plan.get("guards", [])
	for i in all.size():
		if bool((all[i] as Dictionary).get("late", false)):
			out._squad.append(i)
	out.calm()
	return out

func light_at(at: Vector2) -> float:
	var out: float = 0.0
	for l in lights:
		out = maxf(out, l.light_at(at))
	return out

# 이 경비에게 총구를 맞출 수 있는가. 탐조등이나 손전등에 드러난 경비만 그렇다(VeilAim).
func shows(e: Enemy) -> bool:
	return float(_shown.get(e, 0.0)) >= 0.5

# 만남을 처음부터 다시 한다.
func calm() -> void:
	hunting = 0
	_since = 0.0
	_ring = -1.0
	_next = 0.4
	_left = {}
	_heard = {}
	_shown = {}
	_cut = []
	for l in lights:
		l.from = l.span.x
		l.to = l.span.y
		l.hunts = false
		l.woken = false
		l.lit = false
		l.way = Way.OFF
		l.v = 0.0
		l.t = 0.0
		l.rest = 0.0
		l.eye = 0.0
		l.call_t = 0.0
		l.inside = false
		l.position.x = l.from

# StageNight 가 요원의 드러남을 잰 다음에 부른다.
func tick(delta: float, p: Player) -> void:
	_me = p.global_position + Vector2(0.0, -30.0)
	for l in lights:
		_power(l, delta, p)
		if l.lit:
			_drive(l, delta, p)
			_watch(l, delta, p)
		l.paint(delta)
		_sound(l)
	_hunt(delta, p)
	_ping(delta, p)
	_reveal(delta, p)
	_tread(delta, p)
	for c in _cut:
		c[2] += delta
	_cut = _cut.filter(func(c: Array) -> bool: return c[2] < SNAP)
	_teach(p)
	queue_redraw()

# ─── 등이 움직이는 일 ───

# 켜고 끄기. 경보가 울려 방이 밝은 동안에는 꺼져 있고, VEIL 이 방의 불을 끄면 조금 뒤에 구간의 처음에서 다시 켜진다.
func _power(l: Light, delta: float, p: Player) -> void:
	if night.alarm.on:
		if l.lit:
			_drop_call(l)
			l.lit = false
			l.way = Way.OFF
		l.rest = SOON if l.hunts else REST
		return
	if l.lit or (not l.woken and (p.global_position.x < l.wake or not p.is_on_floor())):
		return
	l.rest -= delta
	if l.rest > 0.0:
		return
	if not l.woken and is_finite(l.wake):
		SfxPlayer.play_at("beam_near", l.global_position, -3.0)
		night._say("follow", "수색등 켜지는 소리입니다. 누가 우리 위치를 알렸습니다. 불빛 바로 뒤를 따라가십시오.", 3.8, true)
	l.woken = true
	l.lit = true
	l.way = Way.GO if l.hunts else Way.WAIT
	l.t = LINGER
	l.v = 0.0
	l.position.x = maxf(_edge(p) - HALF, l.from) if l.hunts else l.from

# 요원의 뒤쪽 화면 밖에서 사람 하나가 서 있을 만한 자리.
func _edge(p: Player) -> float:
	var cam: Camera2D = night.host.camera
	var half: float = night.host.get_viewport().get_visible_rect().size.x * 0.5 / cam.zoom.x
	return minf(cam.get_screen_center_position().x - half, p.global_position.x - 340.0) - 34.0

# 지금 가려는 빠르기. 양수면 오른쪽이다.
func _pace(l: Light, p: Player) -> float:
	var gap: float = l.position.x - p.global_position.x       # 양수면 빛이 요원의 앞에 있다
	match l.way:
		Way.GO:
			if l.hunts:
				if l.position.x < _edge(p):
					return UNSEEN
				if gap > 0.0 or p.hiding:
					return clampf(RUSH - 1.2 * (gap - 60.0), ESCORT, RUSH)      # 수색대까지 요원을 지나친 다음에 늦춘다
				return clampf(Player.SPEED + 1.2 * (-gap - TAIL), 125.0, RUSH)
			return clampf(Player.SPEED + KEEN * (LEAD - gap), SLOW, FAST) if gap > 0.0 else CREEP
		Way.BACK:
			return -BACK
		Way.HOLD:
			return clampf(-gap * 6.0, -CHASE, CHASE)
	return 0.0

func _drive(l: Light, delta: float, p: Player) -> void:
	l.t += delta
	var want: float = _pace(l, p)
	var room: float = INF
	if l.way == Way.GO or l.way == Way.BACK:
		room = l.to - l.position.x if want > 0.0 else l.position.x - l.from
		if room <= l.v * l.v / (2.0 * PULL) + 1.0:
			want = 0.0                   # 끝이 가까우면 미리 늦춘다
	l.v = move_toward(l.v, want, PULL * delta)
	l.position.x = clampf(l.position.x + l.v * delta, float(_plan["from"]), float(_plan["to"]))
	match l.way:
		Way.WAIT:
			if _called(l, p):
				_turn(l, Way.GO)
		Way.GO:
			if want == 0.0 and l.t > 0.1 and l.v < 30.0:
				_turn(l, Way.TURN)
				SfxPlayer.play_at("beam_near", l.global_position, -6.0)
		Way.TURN:
			if l.t >= TURN:
				_turn(l, Way.BACK)
		Way.BACK:
			if hunting == 2 and l.hunts and l.position.x <= p.global_position.x - FETCH:
				_turn(l, Way.GO)             # 요원의 등 뒤로 돌아오면 다시 훑는다
			elif want == 0.0 and absf(l.v) < 30.0:
				_turn(l, Way.WAIT)

func _turn(l: Light, way: int) -> void:
	l.way = way
	l.t = 0.0

# 기다리던 빛이 떠날 때가 되었는가. 요원이 왼쪽에서 다가오거나, 구간 가운데에 남아 있을 때다.
func _called(l: Light, p: Player) -> bool:
	var gap: float = l.position.x - p.global_position.x
	if absf(p.global_position.y - l.foot) > 150.0:
		return false
	return gap <= MEET if gap > 0.0 else (l.t >= LINGER and p.global_position.x < l.to)

# ─── 빛에 걸리는 일 ───

# 발끝에서 머리까지 어디든 빛에 들었는가. StageNight._expose 가 재는 높이와 같다.
func _touches(l: Light, p: Player) -> bool:
	if p.hiding or GameState.is_dead():
		return false
	for y: float in [-6.0, -28.0, -48.0]:
		if l.light_at(p.global_position + Vector2(0.0, y)) >= 0.5:
			return true
	return false

func _watch(l: Light, delta: float, p: Player) -> void:
	var inside: bool = _touches(l, p)
	if l.way == Way.HOLD:
		l.out = 0.0 if inside else l.out + delta
		if inside:
			l.call_t += delta
		if l.call_t >= NightRules.CALL:
			night.alarm._raise(p)
		elif l.out >= LOST:
			_cut.append([_glass(l), _glass(l).lerp(_me, 0.7), 0.0])
			_drop_call(l)
			_turn(l, l.was)
		return
	if inside:
		if not l.inside:
			l.side = signf(p.global_position.x - l.position.x)
			l.slowed = false
		l.eye = minf(1.0, l.eye + delta / NightRules.REACT)
		if not l.slowed and p.dash_timer > 0.0:
			l.slowed = true
			p._slow_down(Player.NEAR_DODGE_RATE, Player.NEAR_DODGE_SLOW)
		if l.eye >= 1.0:
			l.was = l.way if l.way == Way.GO or l.way == Way.BACK else Way.GO
			_turn(l, Way.HOLD)
			l.v = 0.0
			l.out = 0.0
			SfxPlayer.play_at("torch_click", l.global_position, 0.0, 1.32)
			VeilFace.feel("worry", 1.6)
			night._say("caught", "불빛이 요원을 쫓고 있습니다. 대시로 벗어나십시오.", 2.4, true)
	elif l.inside:
		_cut.append([_glass(l), _glass(l).lerp(_me, l.eye), 0.0])
		if signf(p.global_position.x - l.position.x) == -l.side and not p.hiding and not night.fighting():
			_slip(p, l)
		l.eye = 0.0
	l.inside = inside

func _drop_call(l: Light) -> void:
	l.eye = 0.0
	l.call_t = 0.0
	l.out = 0.0
	l.inside = false
	night.drop("caught")

func _glass(l: Light) -> Vector2:
	return l.global_position + Vector2(0.0, DROP)

# 들키지 않고 빛을 가로질렀다. 대시로 총알을 흘려보냈을 때와 같은 손맛이고, 회복 조각은 등마다 한 번만 준다.
func _slip(p: Player, l: Light) -> void:
	SfxPlayer.play("near_dodge")
	Fx.shockwave(p.get_parent(), p.global_position + Player.CHEST, 78.0, Fx.DASH_SKY)
	var rig := p.visual as AgentRig
	if rig != null:
		rig.leave_ghost(p.get_parent(), Color(Fx.DASH_SKY.r, Fx.DASH_SKY.g, Fx.DASH_SKY.b, 0.85), 0.30)
	if not l.paid:
		l.paid = true
		GameState.gain_heal_shard()
		HealShardPips.pop_over(p)

# ─── 등 뒤에서 오는 빛과 수색대 ───

func _hunt(delta: float, p: Player) -> void:
	var d: Dictionary = _plan.get("hunt", {})
	if d.is_empty() or night.now < int(d["act"]) or night.host.goal_reached:
		return
	_since += delta
	var l: Light = lights[int(d["light"])]
	if hunting == 0 and l.way != Way.HOLD:       # 요원을 쫓는 중이면 떼어 낸 다음이다
		hunting = 1
		l.hunts = true
		l.woken = true
		l.from = float(_plan["from"])
		l.to = float(d["to"])
		if l.lit:
			l.position.x = maxf(l.position.x, _edge(p) - HALF)       # 화면 밖으로 멀리 가 있었으면 가까이 불러온다
			_turn(l, Way.BACK)
		else:
			l.rest = SOON                    # 다시 선 요원이 한 걸음 뗄 틈을 준다
		if night.alarm.on:
			night.alarm.left = 0.0           # 앞의 만남에서 켜진 불이 남아 있으면 VEIL 이 지금 끈다. 마지막은 늘 어둠 속에서 맞는다
	if hunting == 1 and l.lit and l.position.x <= maxf(p.global_position.x - FETCH, l.from + 2.0):
		hunting = 2
		_turn(l, Way.GO)
		for i in night._bodies:
			night._found[i] = true       # 쓰러진 경비들을 지나서 온 사람들이다. 다시 살피느라 멈추지 않는다
		for k in _squad.size():
			night._post(_squad[k], true)
			var e := night._guards[_squad[k]] as Enemy
			e.global_position.x = l.position.x - BEHIND[k % BEHIND.size()]      # 화면 안이어도 어두워서 보이지 않는다. 발소리만 먼저 들린다
			e.home = e.global_position
			e.origin_x = e.global_position.x
			e.dir = 1
			e.reset_physics_interpolation()
	if hunting == 2:
		_march(l)

# 수색대는 빛을 따라 걷는다. 소리를 들었거나 요원을 알아챈 경비는 제 할 일을 한다. 빛이 되돌아서면 그 자리를 지킨다.
func _march(l: Light) -> void:
	for k in _squad.size():
		var e := night._guards[_squad[k]] as Enemy if is_instance_valid(night._guards[_squad[k]]) else null
		if e == null or e.dead or e.senses.mood != EnemySenses.Mood.UNAWARE or l.way != Way.GO:
			if e != null and e.has_meta("pace"):
				e.remove_meta("pace")
			continue
		var short: float = l.position.x - BEHIND[k % BEHIND.size()] - e.global_position.x
		e.dir = 1
		e.origin_x = e.global_position.x + (0.0 if short > 0.0 else -200.0)
		e.set_meta("pace", clampf(l.v + short * 5.0, 90.0, JOG if e.on_screen() else UNSEEN))

# ─── VEIL 이 출구에서 내는 소리 ───

func _ping(delta: float, p: Player) -> void:
	var d: Dictionary = _plan.get("call", {})
	var at: Vector2 = d.get("pos", Vector2.ZERO)
	var m: ShaderMaterial = night._lines.material
	m.set_shader_parameter("keep", 0.0)
	m.set_shader_parameter("wave_at", at)
	m.set_shader_parameter("wave_r", maxf(_ring, 0.0) if _ring >= 0.0 else -400.0)
	if d.is_empty() or night.now < int(d["act"]) or night.host.goal_reached or night.alarm.on:
		_ring = -1.0
		return
	var far: float = at.distance_to(_me)
	_next -= delta
	if _ring < 0.0:
		if _next <= 0.0:
			_ring = 0.0
			_rang = false
			VeilFace.glance(night.host.get_viewport().get_canvas_transform() * at, 0.45)      # 소리를 내는 쪽으로 고개를 돌린다
			_next = lerpf(QUICKEST, SLOWEST, smoothstep(160.0, 900.0, far))
		return
	var was: float = _ring
	_ring += SPREAD * delta
	for e in night.living():
		var gone: float = at.distance_to(e.global_position + Vector2(0.0, -28.0))
		if gone > was and gone <= _ring:
			_heard[e] = 1.0
	if not _rang and _ring >= far:
		_rang = true
		VeilFace.blink()
		if NightSound.live != null and NightSound.live._up:
			NightSound.live._cue("link", -9.0 * smoothstep(200.0, 1000.0, far) + 3.0, at, 1.0, 0.0)
		else:
			SfxPlayer.play_at("heal_shard", at)
	if _ring > maxf(far + 420.0, 700.0):
		_ring = -1.0

# ─── 어둠 속에서 보이는 것 ───

func _reveal(delta: float, p: Player) -> void:
	var held: NightTorch = night.torch
	for e in night.living():
		if not e.has_meta("no_marker"):
			e.set_meta("no_marker", true)      # 경보에 달려온 증원도 VEIL 은 보지 못한다
		var mid: Vector2 = e.global_position + Vector2(0.0, -28.0)
		var lit: float = light_at(mid)
		if lit >= 0.5:
			_left[e] = 1.0
			if not e.senses.engaged() and not e.senses.noticing():
				e.senses.dazed = maxf(e.senses.dazed, DAZZLE)
				e.glared = true
		else:
			_left[e] = maxf(0.0, float(_left.get(e, 0.0)) - delta / GHOST)
		if e.senses.dazed <= 0.0:
			e.glared = false
		_heard[e] = maxf(0.0, float(_heard.get(e, 0.0)) - delta / ECHO)
		var beam: float = held.light_at(mid) if held != null and is_instance_valid(held) else 0.0
		var clear: float = maxf(maxf(lit, beam), maxf(night.alarm.glow, float(_left[e])))
		_shown[e] = clear
		var close: float = 1.0 - smoothstep(NEAR, FAR, e.global_position.distance_to(p.global_position))
		var own: float = 0.7 if e.lantern else 0.0             # 손전등을 켠 경비는 제 불빛에 비친다
		var echo: float = smoothstep(0.0, 0.7, float(_heard[e]))
		var rig := e.visual as ActorRig
		if rig == null or rig.mat == null:
			continue
		rig.mat.set_shader_parameter("fade", maxf(maxf(clear, close), maxf(own, echo)))
		if echo > 0.0:
			e.set_meta("heard", true)
			rig.veil_line(Color(VeilSight.CALM, 0.95 * echo))
		elif e.has_meta("heard"):
			e.remove_meta("heard")
	for all: Dictionary in [_left, _heard, _shown]:
		for e in all.keys():
			if not is_instance_valid(e) or (e as Enemy).dead:
				all.erase(e)
	for n in night._bodies.values() + night._crew_bodies:
		var fallen := n as ActorRig if is_instance_valid(n) else null
		if fallen != null and fallen.mat != null:
			fallen.mat.set_shader_parameter("fade", 1.0)

# 요원의 발소리도 VEIL 에게 들린다. 발밑에 옅은 물결이 인다.
func _tread(delta: float, p: Player) -> void:
	for s in _soles:
		s[1] += delta
	_soles = _soles.filter(func(s: Array) -> bool: return s[1] < NightMarks.STEP_T)
	var rig := p.visual as HumanRig
	if rig == null:
		return
	var beat: int = int(rig.phase * 2.0)
	if beat != _beat and p.leaving == null and p.is_on_floor() and absf(p.velocity.x) > 30.0:
		_soles.append([p.global_position, 0.0])
	_beat = beat

func _sound(l: Light) -> void:
	if NightSound.live == null or not NightSound.live._up:
		return
	if l.hum == null or not is_instance_valid(l.hum):
		l.hum = NightSound.live._hum("buzz")
	var gap: float = absf(l.global_position.x - _me.x)
	l.hum.global_position = NightSound.live._beside(l.global_position)
	l.hum.pitch_scale = 0.84 + 0.30 * absf(l.v) / BACK
	l.hum.volume_db = SfxPlayer._target_db() + NightSound.live._duck + float(NightSound.live._pack["buzz"][0][1]) + 2.0 - 26.0 * smoothstep(60.0, 520.0, gap) if l.lit and gap < 520.0 else -80.0

func _exit_tree() -> void:
	for l in lights:
		if is_instance_valid(l.hum):
			l.hum.queue_free()

# ─── VEIL 의 말 ───

func _teach(p: Player) -> void:
	if night.alarm.on:
		return
	var first: Light = lights[0]
	var ends: bool = first.way == Way.TURN or (first.way == Way.GO and first.to - first.position.x < SAID and night._read())
	if first.lit and ends and p.global_position.x < first.position.x:
		night._say("turn", "불빛이 곧 되돌아옵니다. 파란 띠가 있는 칸에서 아래 키를 누르고 숨거나, 대시로 뚫고 나가십시오.", 4.0, true)
	if hunting == 2 and _since > 0.6 and not night.fighting() and night._read():
		night._say("call_out", "등 뒤에서 발소리가 다가옵니다. 출구에서 신호음을 울리겠습니다. 신호음 쪽으로 가십시오.", 4.0, true)

# ─── 그림 ───

func _draw() -> void:
	var on: float = LightsOut.dark
	for l in lights:
		if l.glow > 0.0:
			_draw_foot(l, on * l.glow)
	for l in lights:
		if l.way == Way.HOLD:
			_draw_call(l)
		elif l.eye > 0.0:
			_draw_gaze(_glass(l), _glass(l).lerp(_me, l.eye), l.eye, on)
			draw_dashed_line(_glass(l).lerp(_me, l.eye), _me, Color(NightMarks.PAST, 0.34 * on), 1.2, 6.0, true, true)
	for c in _cut:
		var gone: float = c[2] / SNAP
		_draw_gaze((c[0] as Vector2).lerp(c[1], smoothstep(0.0, 1.0, gone) * 0.55), c[1], 0.4, on * (1.0 - gone) * (1.0 - gone))
	for s in _soles:
		NightMarks.ripple(self, s[0], s[1] / NightMarks.STEP_T, 0.34 * on)
	if _ring >= 0.0:
		_draw_ring(on)

# 바닥에 고인 빛의 두 가장자리와, 빛이 막 지나간 자리. 그 자리를 밟고 가면 경비의 눈이 아직 부시다.
func _draw_foot(l: Light, a: float) -> void:
	var y: float = l.foot - 1.0
	var c: Color = l._tone
	for side: float in [-1.0, 1.0]:
		var edge := Vector2(l.position.x + HALF * side, y)
		draw_line(edge, edge + Vector2(-side * 3.0, -12.0), Color(c, 0.70 * a), 1.6, true)
	draw_line(Vector2(l.position.x - HALF, y), Vector2(l.position.x + HALF, y), Color(c, 0.55 * a), 1.6, true)
	if l.v > 40.0 and not l.hunts:
		var back: float = l.position.x - HALF
		var k: float = a * clampf((l.v - 40.0) / 120.0, 0.0, 1.0)
		draw_polyline_colors(PackedVector2Array([Vector2(back, y), Vector2(back - 90.0, y), Vector2(back - 220.0, y)]),
			PackedColorArray([Color(c, 0.46 * k), Color(c, 0.22 * k), Color(c, 0.0)]), 1.6, true)

func _draw_gaze(from: Vector2, to: Vector2, k: float, a: float) -> void:
	var c: Color = NightMarks.PAST.lerp(NightMarks.THREAT, smoothstep(0.35, 1.0, k))
	draw_polyline_colors(PackedVector2Array([from, to]), PackedColorArray([Color(c, 0.15 * a), Color(c, 0.95 * a)]), 2.4, true)
	draw_circle(to, 3.4, Color(c, a), true, -1.0, true)

# 등이 치는 무전. 경비의 머리 위에 뜨는 고리와 같다. 다 차기 전에 빛에서 벗어나면 끊긴다.
func _draw_call(l: Light) -> void:
	var at: Vector2 = _glass(l) + Vector2(0.0, 30.0)
	var k: float = clampf(l.call_t / NightRules.CALL, 0.0, 1.0)
	draw_circle(at, 13.0, Color(VeilAim.BACK, 0.55), true, -1.0, true)
	draw_arc(at, 10.0, 0.0, TAU, 40, Color(NightMarks.PAST, 0.30), 2.4, true)
	draw_arc(at, 10.0, -PI * 0.5, -PI * 0.5 + TAU * k, 40, NightMarks.PAST.lerp(NightMarks.THREAT, k), 3.2, true)

# 출구에서 퍼져 오는 소리. 굴의 천장과 바닥 사이에서 휘어진 줄 하나로 보인다.
func _draw_ring(on: float) -> void:
	var at: Vector2 = (_plan["call"] as Dictionary)["pos"]
	if _ring < 6.0:
		return
	var top: float = float(_plan["y"]) - 22.0
	var foot: float = float(_plan["foot"])
	var pts := PackedVector2Array()
	for i in 25:
		var y: float = lerpf(top, foot, float(i) / 24.0)
		var dy: float = y - at.y
		if absf(dy) < _ring:
			pts.append(Vector2(at.x - sqrt(_ring * _ring - dy * dy), y))
	var a: float = on * 0.75 * (1.0 - smoothstep(500.0, 1500.0, _ring))
	if pts.size() >= 2:
		draw_polyline(pts, Color(VeilSight.CALM, a), 1.6, true)
		for k: float in [16.0, 34.0]:
			var late := PackedVector2Array()
			for q in pts:
				late.append(q + Vector2(k, 0.0))
			draw_polyline(late, Color(VeilSight.CALM, a * (0.34 if k < 20.0 else 0.14)), 1.4, true)
