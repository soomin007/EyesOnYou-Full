class_name DecoyTrap
extends Node2D

# 보스를 꾀어 떨어뜨리는 자리. 하나에 한 번만 쓸 수 있고, 저마다 꾀는 요령이 다르다.
#   VENT   바닥의 증기 분출구. 그 위에 서 있다가 비키거나, 쏘고 비킨다
#   DECK   높은 데크의 고압 전선. 보스가 닿으면 데크 전체에 전기가 흐르므로 위에서 쏘고 뛰어내린다. 좌우의 데크가 한 줄이라 한 번이면 둘 다 나간다
#   WIRE   바닥에 늘 켜져 있는 고압 전선. 요원은 거기에 설 수 없다. 보스가 버릇을 짚고 스스로 뛰어들게 해야 한다
# 그림은 본편의 장치(SteamVent, ElectricArc)를 그대로 쓰되 스스로 도는 것을 멈추고 여기서 몬다. 전기가 흐르는 곳에 선 요원은 다친다.
#
#   기다리는 동안   입구에서 김이 조금씩 새거나 기둥 끝에서 전기가 조금씩 튄다. 불이 꺼져도 이 빛은 보인다
#   고리가 놓이면   본편에서 터지기 직전의 모습이 된다(warm)
#   보스가 치면     보스가 박혀 있는 동안 내내 뿜는다(fire)
#   쓰고 나면       등이 꺼지고 다시는 움직이지 않는다

enum Kind { VENT, DECK, WIRE }

const VENT_HALF: float = 86.0        # 붉은 고리의 가운데가 이만큼 어긋나도 걸린다
const WIRE_HALF: float = 80.0
const LOW: float = 26.0              # 발이 이보다 높이 뜨면 전기에 닿지 않는다. 한 번 뛰어 넉넉히 넘는 높이다
const PUSH: Vector2 = Vector2(250.0, -190.0)     # 전기에 닿은 요원이 튕겨 나가는 빠르기
const PLUME: float = 330.0
const LOOP: float = 1.0 / 1.45       # 김 덩이가 한 바퀴 도는 시간. 이만큼 되감으면 이어져 보인다

var kind: int = Kind.VENT
var half: float = VENT_HALF
var side: int = -1                   # 방의 왼쪽이면 -1, 오른쪽이면 1
var spent: bool = false
var dead: bool = false               # 끝 장면에서 모두 꺼졌다
var warm: float = 0.0                # 붉은 고리가 이 위에 놓인 정도(0~1)
var hint: float = 0.0                # VEIL 이 여기를 짚어 주는 정도(0~1)
var who: Node2D = null               # 요원
var _prey: Node2D = null             # 처박힌 보스
var _left: float = 0.0               # 뿜는 시간이 이만큼 남았다
var _t: float = 0.0
var _vent: SteamVent = null
var _arc: ElectricArc = null

static func vent(host: Node2D, at: Vector2) -> DecoyTrap:
	var t := DecoyTrap.new()
	t.position = at
	host.add_child(t)
	var v := SteamVent.new()
	v.height = PLUME
	v.position = at
	host.add_child(v)
	v.set_process(false)
	t._vent = v
	t._rest()
	return t

static func deck(host: Node2D, x1: float, x2: float, y: float) -> DecoyTrap:
	return _wired(host, x1, x2, y, Kind.DECK, (x2 - x1) * 0.5 + 10.0)

static func wire(host: Node2D, x1: float, x2: float, y: float) -> DecoyTrap:
	var t: DecoyTrap = _wired(host, x1, x2, y, Kind.WIRE, WIRE_HALF)
	# 데크의 기둥은 방의 그림에 들어 있지만 여기 것은 없다. 세워 준다.
	if BakedDevice.here("hazard"):
		DeviceBaked.arc(t._arc, t._arc.half, -2)
	return t

static func _wired(host: Node2D, x1: float, x2: float, y: float, what: int, reach: float) -> DecoyTrap:
	var t := DecoyTrap.new()
	t.kind = what
	t.position = Vector2((x1 + x2) * 0.5, y)
	t.half = reach
	host.add_child(t)
	var a := ElectricArc.new()
	host.add_child(a)
	a.setup(x1, x2, y)
	a.set_physics_process(false)
	t._arc = a
	t._rest()
	return t

func _ready() -> void:
	add_to_group("decoy_trap")
	z_index = 1
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	material = Fx.material()

# 붉은 고리의 자리가 이 함정 위인가.
func holds(at: Vector2) -> bool:
	return not spent and absf(at.x - position.x) <= half and absf(at.y - position.y) <= 30.0

func fire(secs: float, prey: Node2D) -> void:
	spent = true
	hint = 0.0
	_left = secs
	_prey = prey

func burning() -> bool:
	return _left > 0.0

# 전기가 흐르고 있는가. 닿으면 다친다.
func live() -> bool:
	return kind != Kind.VENT and not dead and (_left > 0.0 or (kind == Kind.WIRE and not spent))

# 보스가 떨어져 나갔다. 뿜던 것이 곧 잦아든다.
func let_go() -> void:
	_left = minf(_left, 0.2)
	_prey = null

func _physics_process(_delta: float) -> void:
	var p := who as Player
	if not live() or not is_instance_valid(p) or p.invuln > 0.0 or p.clear_protect:
		return
	var rel: Vector2 = p.global_position - _arc.global_position
	if absf(rel.x) > _arc.half - 6.0 or rel.y < -LOW or rel.y > 20.0:
		return
	SfxPlayer.play_at("spike_hit", p.global_position, 0.0, 1.0, "arc_hit")
	p.take_hit(1)
	p.apply_knockback(Vector2(PUSH.x * (1.0 if rel.x > 0.0 else -1.0), PUSH.y), 0.22)

# 구간을 다시 시작할 때 제 모습으로 돌아온다.
func mend(used: bool) -> void:
	spent = used
	warm = 0.0
	_left = 0.0
	_rest()

func _process(delta: float) -> void:
	_t += delta
	if _left > 0.0:
		_left -= delta
		_burn(delta)
	else:
		_rest()
	queue_redraw()

func _rest() -> void:
	if _vent != null:
		_vent._t = SteamVent.TELEGRAPH + SteamVent.BURST + 0.1       # 아무것도 그리지 않는 때
		if _vent._lamps != null:
			_vent._lamps.modulate = DeviceArt.fade(0.0 if spent else 0.55 + 0.45 * maxf(warm, hint))
		_vent.queue_redraw()
	if _arc != null:
		_arc._t = 0.0 if spent or dead or warm <= 0.0 or live() else ElectricArc.IDLE_DUR + ElectricArc.TELE_DUR * clampf(warm, 0.0, 0.98)
		_arc.queue_redraw()

func _burn(delta: float) -> void:
	if _vent != null:
		var t: float = maxf(_vent._t, SteamVent.TELEGRAPH) + delta
		if t > SteamVent.TELEGRAPH + SteamVent.BURST:
			t = SteamVent.TELEGRAPH
		if _left > 0.16 and t > SteamVent.TELEGRAPH + 0.05 + LOOP:
			t -= LOOP
		_vent._t = t
		if _vent._lamps != null:
			_vent._lamps.modulate = DeviceArt.fade(1.0)
		_vent.queue_redraw()
	if _arc != null:
		_arc._t = 0.0
		_arc.queue_redraw()

func _draw() -> void:
	if live():
		_draw_flow()
	if _left > 0.0 and kind != Kind.VENT and is_instance_valid(_prey):
		_draw_arcs()
	if spent or dead or kind == Kind.WIRE:
		return
	var k: float = maxf(warm, hint * (0.75 + 0.25 * sin(_t * 3.0)))
	if kind == Kind.VENT:
		var hot := SteamVent.WARN
		Fx.shape(self, FxRecipes.K_GLOW, Vector2(0.0, -10.0), Vector2(58.0 + 20.0 * k, 26.0 + 34.0 * k), Color(hot.r, hot.g, hot.b, 0.30 + 0.55 * k))
		for i in 5:
			var f: float = fposmod(_t * 0.62 + float(i) / 5.0, 1.0)
			var x: float = sin(float(i) * 2.4 + 0.7) * 18.0
			Fx.shape(self, FxRecipes.K_STEAM, Vector2(x * (1.0 + 0.3 * f), -10.0 - f * (44.0 + 40.0 * k)), Vector2.ONE * (8.0 + 12.0 * f),
				Color(1.0, 0.78, 0.60, (0.26 + 0.45 * k) * sin(PI * f)), 0.08 + 0.80 * f, i * 9 + 3)
		return
	var w: float = half - 10.0
	var blue: Color = Fx.ARC_BLUE
	var step: int = int(_t * 6.0)
	Fx.shape(self, FxRecipes.K_GLOW, Vector2(0.0, -4.0), Vector2(w * 1.05, 9.0 + 8.0 * k), Color(blue.r, blue.g, blue.b, 0.16 + 0.34 * k))
	for sx: float in [-1.0, 1.0]:
		var tip := Vector2(w * sx, ElectricArc.TIP_Y)
		Fx.shape(self, FxRecipes.K_GLOW, tip, Vector2.ONE * (17.0 + 12.0 * k), Color(blue.r, blue.g, blue.b, 0.34 + 0.40 * k))
		Fx.bolt(self, tip, tip + Vector2(-sx * (15.0 + 5.0 * sin(float(step) * 1.9 + sx)), 22.0), 5.0, Color(blue.r, blue.g, blue.b, 0.30 + 0.45 * k), step + (3 if sx > 0.0 else 0))

# 두 기둥 사이를 흐르는 전기. 본편의 방전(ElectricArc)과 같은 전기를 쓰되, 위험한 높이를 채우는 네모난 빛은 뺐다.
# 여기 전선은 깜깜한 데서 싸우는 내내 켜져 있어서 그 네모가 상자처럼 눈에 띈다. 꺾인 모양만 바뀌고 밝기는 그대로다(광과민).
func _draw_flow() -> void:
	var w: float = _arc.half
	var on: float = smoothstep(0.0, 0.2, _left) if spent else 1.0
	var blue: Color = Fx.ARC_BLUE
	var warn: Color = ElectricArc.WARN
	var step: int = int(_t * 10.0)
	Fx.shape(self, FxRecipes.K_GLOW, Vector2(0.0, -4.0), Vector2(w * 1.08, 20.0), Color(warn.r, warn.g, warn.b, 0.70 * on))
	var n: int = maxi(2, roundi(w * 2.0 / 105.0))
	for i in n:
		var a := Vector2(lerpf(-w, w, float(i) / float(n)), -9.0 if i > 0 else ElectricArc.TIP_Y)
		var b := Vector2(lerpf(-w, w, float(i + 1) / float(n)), -9.0 if i < n - 1 else ElectricArc.TIP_Y)
		Fx.bolt(self, a, b, 13.0, Color(blue.r, blue.g, blue.b, on), step + i * 7)
	Fx.bolt(self, Vector2(-w, ElectricArc.TIP_Y), Vector2(w, ElectricArc.TIP_Y), 14.0, Color(blue.r, blue.g, blue.b, 0.72 * on), int(_t * 7.0) + 29)
	for sx: float in [-1.0, 1.0]:
		var tip := Vector2(w * sx, ElectricArc.TIP_Y)
		Fx.shape(self, FxRecipes.K_GLOW, tip, Vector2(34.0, 34.0), Color(blue.r, blue.g, blue.b, 0.85 * on))
		Fx.shape(self, FxRecipes.K_CORE, tip, Vector2(8.0, 8.0), Color(blue.r, blue.g, blue.b, on))

# 두 기둥에서 보스에게 몰리는 전기. 꺾인 모양만 바뀌고 밝기는 그대로다(광과민).
func _draw_arcs() -> void:
	var on: float = smoothstep(0.0, 0.25, _left)
	var at: Vector2 = _prey.global_position - global_position
	var blue: Color = Fx.ARC_BLUE
	var step: int = int(_t * 10.0)
	var close: bool = kind == Kind.WIRE              # 기둥 사이가 좁다. 그대로 겹쳐 그리면 하얗게 뭉쳐 보스가 보이지 않는다
	Fx.shape(self, FxRecipes.K_GLOW, at, Vector2(104.0, 92.0), Color(blue.r, blue.g, blue.b, (0.26 if close else 0.60) * on))
	for sx: float in [-1.0, 1.0]:
		var tip := Vector2(_arc.half * sx, ElectricArc.TIP_Y)
		for i in 1 if close else 3:
			var to: Vector2 = at + Vector2(26.0 * sx, -30.0 + 28.0 * float(i))
			Fx.bolt(self, tip, to, 16.0, Color(blue.r, blue.g, blue.b, (1.0 - 0.18 * float(i)) * on), step + i * 7 + (3 if sx > 0.0 else 0))
