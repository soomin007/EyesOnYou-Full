class_name FinalWire
extends Node2D

# 배선 고리의 소켓에서 장치의 쇠고리까지 늘어진 제어 케이블 하나. 장치마다 양쪽에 하나씩, 모두 열이다.
# 쉬는 동안에는 빛이 없는 검은 줄이다. 정비 팔의 집게가 쥐고 잡아채면 보랏빛이 집게에서 장치로 흐르고, 그동안 플러그를 쏘면 뽑힌다.
# 뽑힌 케이블은 고리로 감겨 올라가 짧게 매달려 있다가, 보스가 그 장치를 다시 부릴 때 날아와 꽂힌다.

enum St { PLUGGED, HELD, LOOSE, REELED, FALLEN }
enum Cap { NONE, DARK, LIT, BARE }       # 플러그의 그림. 꺼진 것, 빛이 닿은 것, 뽑혀서 핀이 드러난 것

const PAGE: String = "link"
const NEAR: int = 9                      # 고리에서 집게까지를 나누는 수
const FAR: int = 15                      # 집게에서 장치까지
const WIDE: float = 0.84                 # 접속함에 꽂히는 케이블보다 조금 가늘다. 방의 뒤쪽에서 오기 때문이다
const CORE: Dictionary = {"own": Color(0.05, 0.05, 0.06), "wide": WIDE}
const BLOOM: float = 15.0
const LINKS: int = 12
const NECK: float = 24.0                 # 플러그의 앞면에서 케이블이 물리는 목까지
const BARE: float = 33.0                 # 뽑힌 플러그의 목에서 핀 끝까지
const TAIL: float = 92.0                 # 감긴 다음 매달려 있는 길이
const THROW_T: float = 0.30              # 감겨 있던 플러그가 날아와 꽂히는 시간
const GRAB_T: float = 0.20               # 꽂혀 있던 케이블을 집게가 쥐는 시간
const LIE: float = FinalStage.FLOOR + 4.0      # 떨어진 케이블이 눕는 높이
const REST_Z: int = -14                  # 기둥(-15)의 앞이고 발판(-6)의 뒤
const REAR_Z: int = -19                  # 고리에서 집게까지. 팔(-18)의 뒤로 들어간다
const PLUG_Z: int = -4                   # 포탑(-5)의 앞
const LOW_Z: int = -13                   # 열차(-12)의 뒤. 증기의 밸브는 선로 너머의 벽에 있어서, 열차가 지나갈 때 케이블의 끝도 함께 가려져야 한다
const DARK: Color = Color(0.050, 0.053, 0.064)
const EDGE: Color = Color(0.21, 0.225, 0.262)

var stage: FinalStage = null
var which: int = 0                       # 고리의 몇 번째 소켓인가
var side: int = -1
var tip: Vector2 = Vector2.ZERO          # 쇠고리의 자리
var st: int = St.PLUGGED
var hand: FinalHand = null
var light: float = 0.0                   # 빛이 장치까지 닿은 정도(0~1)
var _pts: PackedVector2Array = PackedVector2Array()
var _last: PackedVector2Array = PackedVector2Array()      # 지난 틱의 줄. 팔과 추가 두 틱 사이를 이어 그려지므로 케이블도 그렇게 그린다
var _drawn: PackedVector2Array = PackedVector2Array()     # 화면에 그리는 줄
var _knee: int = 0                       # 집게가 쥔 점. 0 이면 쥔 팔이 없다
var _was: PackedVector2Array = PackedVector2Array()      # 모양이 바뀌기 시작한 때의 줄
var _t: float = 9.0                      # 모양이 바뀌기 시작한 뒤로 흐른 시간
var _from_reel: bool = false
var _low: float = 30.0                   # 집게와 장치 사이가 처진 깊이. 잡아채면 팽팽해졌다가 출렁인다
var _low_v: float = 0.0
var _slip: float = 0.0                   # 맞을 때마다 플러그가 조금씩 뽑힌다
var _slip_v: float = 0.0
var _slip_to: float = 0.0
var _run: float = 0.0
var _gone: float = -1.0                  # 뽑힌 뒤 빛이 물러난 거리. 음수면 물러나지 않는다
var _rope: PackedVector2Array = PackedVector2Array()
var _rope_was: PackedVector2Array = PackedVector2Array()
var _link: float = 0.0
var _still: bool = false                 # 모양이 멎었다. 다시 그리지 않는다
var _settled: bool = false               # 멎은 모양을 그려 놓았다
var _art: bool = false
var _fore: MeshInstance2D = null
var _rear: MeshInstance2D = null
var _glow: MeshInstance2D = null
var _flow: ShaderMaterial = null
var _plug: MeshInstance2D = null
var _cap: int = Cap.NONE

static func of(s: FinalStage, i: int, which_side: int, at: Vector2) -> FinalWire:
	var w := FinalWire.new()
	w.stage = s
	w.which = i
	w.side = which_side
	w.tip = at
	return w

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_art = BakedDevice.here(PAGE)
	if _art:
		_rear = BakedDevice.blank(self, REST_Z, "Rear")
		_fore = BakedDevice.blank(self, 0, "Fore")
		_glow = BakedDevice.blank(self, 0, "Glow")
		_plug = BakedDevice.blank(self, PLUG_Z, "Plug")
	_pts = _seat()
	_last = _pts
	_lay(_pts)

func root() -> Vector2:
	return stage.ring.socket(which, side) if is_instance_valid(stage.ring) else Vector2(640.0 + 60.0 * float(side), -30.0)

# 싸움이 시작되기 전에 모든 케이블을 차례로 밝혀 보여 준다. k 는 빛이 장치까지 닿은 정도(0~1)이다.
func shown(k: float) -> void:
	if st == St.PLUGGED:
		light = k
		_still = false

# 장치가 움직였다. 추처럼 오르내리는 것만 부른다.
func place(at: Vector2) -> void:
	if at.distance_squared_to(tip) > 0.01:
		tip = at
		_still = false

# ─── 시키는 일 ───

# 집게가 이 케이블을 쥐었다. 뽑혀 있었으면 날아와 꽂힌다.
func grab(h: FinalHand) -> void:
	_from_reel = st in [St.REELED, St.LOOSE]
	if _from_reel:
		SfxPlayer.play_at("plug_in", tip)      # 날아오는 0.30초(THROW_T)와 꽂히는 순간이 이 소리에 들어 있다
	_morph()
	hand = h
	st = St.HELD
	light = 0.0
	_gone = -1.0
	_low = 34.0
	_low_v = 0.0
	_slip = 0.0
	_slip_to = 0.0

# 팔이 놓았다. 플러그는 꽂힌 채로 늘어진다.
func let_go() -> void:
	if st != St.HELD:
		return
	_morph()
	hand = null
	st = St.PLUGGED

# 플러그가 맞았다. 조금 뽑혀 나온다.
func jolt() -> void:
	_slip_to += 4.0
	_slip_v += 130.0

# 플러그가 뽑혔다. push 는 총알이 밀어낸 쪽이다.
func cut(push: float) -> void:
	_loosen(push * 9.0)
	hand = null
	st = St.LOOSE
	_gone = 0.0
	_t = 0.0

# 고리가 떨어지며 케이블도 함께 떨어진다.
func fall() -> void:
	_loosen(0.0)
	hand = null
	st = St.FALLEN
	light = 0.0
	_t = 0.0

# ─── 모양 ───

func _morph() -> void:
	_was = _even(_pts, NEAR + FAR)
	_t = 0.0
	_still = false

# 줄을 n 마디로 고르게 나눈다.
static func _even(pts: PackedVector2Array, n: int) -> PackedVector2Array:
	var far: float = 0.0
	for i in range(1, pts.size()):
		far += pts[i].distance_to(pts[i - 1])
	var out := PackedVector2Array([pts[0]])
	var step: float = far / float(n)
	var need: float = step
	for i in range(1, pts.size()):
		var a: Vector2 = pts[i - 1]
		var d: float = a.distance_to(pts[i])
		while need <= d and out.size() < n:
			a = a.move_toward(pts[i], need)
			d -= need
			out.append(a)
			need = step
		need -= d
	while out.size() < n + 1:
		out.append(pts[pts.size() - 1])
	return out

static func _bow(a: Vector2, b: Vector2, low: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var u: float = float(i) / float(n)
		out.append(a.lerp(b, u) + Vector2(0.0, low * 4.0 * u * (1.0 - u)))
	return out

# 꽂힌 채로 늘어진 모양.
func _seat() -> PackedVector2Array:
	var a: Vector2 = root()
	return _bow(a, tip, 16.0 + 0.09 * a.distance_to(tip), NEAR + FAR)

# 집게가 쥐고 당기는 모양.
func _held() -> PackedVector2Array:
	var grip: Vector2 = Depth.seen(hand.palm(), hand.back, FinalRing.EYE)
	var out: PackedVector2Array = _bow(root(), grip, 14.0, NEAR)
	var rest: PackedVector2Array = _bow(grip, tip, _low, FAR)
	for i in range(1, rest.size()):
		out.append(rest[i])
	return out

func _mixed(to: PackedVector2Array, k: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in to.size():
		out.append(_was[i].lerp(to[i], k))
	return out

func _loosen(kick: float) -> void:
	_rope = _even(_short(_pts, NECK + _slip), LINKS)
	_rope_was = _rope.duplicate()
	for i in range(1, _rope.size()):
		var u: float = float(i) / float(LINKS)
		_rope_was[i] -= Vector2(kick, -4.0) * u * u
	_link = 0.0
	for i in range(1, _rope.size()):
		_link += _rope[i].distance_to(_rope[i - 1]) / float(LINKS)
	_still = false

func _swing(delta: float, pinned: bool) -> void:
	for i in range(1 if pinned else 0, _rope.size()):
		var p: Vector2 = _rope[i]
		_rope[i] += (p - _rope_was[i]) * 0.985 + Vector2(0.0, 1500.0) * delta * delta
		_rope_was[i] = p
		if not pinned and _rope[i].y > LIE:     # 바닥에 닿아 눕는다
			_rope[i] = Vector2(lerpf(p.x, _rope[i].x, 0.4), LIE)
	if pinned:
		_rope[0] = root()
	for n in 5:
		for i in range(1, _rope.size()):
			var d: Vector2 = _rope[i] - _rope[i - 1]
			var off: Vector2 = d.normalized() * (d.length() - _link)
			if i == 1 and pinned:
				_rope[i] -= off
			else:
				_rope[i] -= off * 0.5
				_rope[i - 1] += off * 0.5
	_pts = _rope.duplicate()

func _physics_process(delta: float) -> void:
	_last = _pts
	_run += 560.0 * 1.9 * delta
	_t += delta
	if _gone >= 0.0:
		_gone += 2600.0 * delta
	_slip_v += ((_slip_to - _slip) * 500.0 - _slip_v * 22.0) * delta
	_slip = maxf(_slip + _slip_v * delta, 0.0)
	match st:
		St.HELD:
			var slack: bool = hand.act == FinalHand.Act.TUG and hand.t < FinalHand.TUG_T * 0.5
			_low_v += (((34.0 if slack else 4.0) - _low) * 420.0 - _low_v * 15.0) * delta
			_low += _low_v * delta
			var secs: float = THROW_T if _from_reel else GRAB_T
			var u: float = clampf(_t / secs, 0.0, 1.0)
			_pts = _held() if u >= 1.0 else _mixed(_held(), u * u if _from_reel else smoothstep(0.0, 1.0, u))
			_knee = NEAR
			if _from_reel and u >= 1.0:
				_from_reel = false
				_slip_v += 60.0
				Fx.hit_sparks(stage.host, tip, side)
		St.PLUGGED:
			if _still:
				return
			_knee = 0
			_pts = _mixed(_seat(), 1.0 - exp(-4.6 * _t) * cos(13.0 * _t)) if _t < 1.3 and not _was.is_empty() else _seat()
			_still = _t >= 1.3 or _was.is_empty()
		St.LOOSE:
			_knee = 0
			_link = maxf(_link - delta * 66.0, TAIL / float(LINKS))
			_swing(delta, true)
			if _t > 3.2:
				st = St.REELED
		St.REELED:
			if _still:
				return
			_swing(delta, true)
			_still = _rope[LINKS].distance_squared_to(_rope_was[LINKS]) < 0.0009
		St.FALLEN:
			_swing(delta, false)
			modulate.a = 1.0 - smoothstep(0.9, 1.5, _t)
			if _t > 1.5:
				queue_free()

# ─── 그림 ───

# 플러그의 그림을 바꾼다. 꽂힌 것은 원점이 쇠고리에 닿는 앞면이고, 뽑힌 것은 원점이 케이블이 물리는 목이다.
func _dress(cap: int) -> void:
	if cap == _cap:
		return
	_cap = cap
	var b := BakedDevice.new()
	if cap == Cap.BARE:
		b.part("plug_bare")
	else:
		b.part("plug", Vector2.ZERO, {"own": FinalWork.VIOLET if cap == Cap.LIT else Color(0.10, 0.09, 0.13), "gain": 1.0})
	b.into(_plug)

# 끝에서 d 만큼 잘라 낸 줄.
static func _short(pts: PackedVector2Array, d: float) -> PackedVector2Array:
	var out: PackedVector2Array = pts.duplicate()
	while out.size() > 2:
		var a: Vector2 = out[out.size() - 2]
		var l: float = a.distance_to(out[out.size() - 1])
		if l > d + 0.5:
			out[out.size() - 1] = out[out.size() - 1].move_toward(a, d)
			break
		d -= l
		out.remove_at(out.size() - 1)
	return out

# 이 모양대로 다시 놓는다.
func _lay(pts: PackedVector2Array) -> void:
	_drawn = pts
	if not _art:
		queue_redraw()
		return
	var run: PackedVector2Array = pts
	if st in [St.LOOSE, St.REELED, St.FALLEN] or (st == St.HELD and _from_reel):
		if st == St.HELD:                      # 고리에서 날아오는 동안에는 핀을 앞세우고 온다
			run = _short(pts, BARE)
		var end: Vector2 = run[run.size() - 1]
		var ahead: Vector2 = (end - run[run.size() - 2]).normalized()
		_dress(Cap.BARE)
		_plug.position = end - ahead * 3.0
		_plug.rotation = ahead.angle()
	else:
		run = _short(pts, NECK + _slip)
		var end: Vector2 = pts[pts.size() - 1]
		var way: Vector2 = (run[run.size() - 1] - end).normalized()      # 케이블이 오는 쪽
		_dress(Cap.LIT if light >= 0.98 else Cap.DARK)
		_plug.position = end + way * _slip
		_plug.rotation = way.angle()
	if _knee > 0:
		_rear.z_index = REAR_Z
		var a: PackedVector2Array = run.slice(0, _knee + 1)
		BakedDevice.new().ribbon("cable", a, 0.0, CORE).into(_rear)
		BakedDevice.new().ribbon("cable", run.slice(_knee), _length(a), CORE).into(_fore)
	else:
		_rear.z_index = REST_Z
		BakedDevice.new().ribbon("cable", run, 0.0, CORE).into(_rear)
		BakedDevice.new().into(_fore)
	if light > 0.0 or (_gone >= 0.0 and _gone < 1400.0):
		BakedDevice.new().aura(run, BLOOM, 0.0, 1.0).ribbon("cable", run, 0.0, {"kind": BakedDevice.Kind.FLOW, "start": 0.0, "way": 1.0, "wide": WIDE}).into(_glow)
		if _flow == null:
			_flow = _glow.material.duplicate() as ShaderMaterial
			_flow.set_shader_parameter("flow_col", CutCable._linear(FinalWork.VIOLET, 0.42))
			_glow.material = _flow
		_glow.visible = true
	else:
		_glow.visible = false

# 무엇의 앞에 그릴지. 가만히 있는 케이블은 다시 놓지 않으므로 틀마다 따로 본다.
func _order() -> void:
	var behind: bool = tip.y > FinalTrain.ROOF and stage.train != null and stage.train.running and FinalRing.ORDER[which] == "steam"
	var front: int = LOW_Z if behind else 0
	_fore.z_index = front
	_glow.z_index = front
	_plug.z_index = LOW_Z if behind else (0 if st in [St.HELD, St.LOOSE, St.FALLEN] else PLUG_Z)

static func _length(pts: PackedVector2Array) -> float:
	var d: float = 0.0
	for i in range(1, pts.size()):
		d += pts[i].distance_to(pts[i - 1])
	return d

func _process(_delta: float) -> void:
	if not (_still and _settled):
		_settled = _still
		var pts: PackedVector2Array = _pts
		if not _still and _last.size() == _pts.size():
			var k: float = Engine.get_physics_interpolation_fraction()
			pts = PackedVector2Array()
			for i in _pts.size():
				pts.append(_last[i].lerp(_pts[i], k))
		_lay(pts)
	if _art:
		_order()
	if _flow == null or not _glow.visible:
		return
	var from: float = _length(_drawn.slice(0, _knee + 1)) if _knee > 0 else 0.0
	var all: float = _length(_drawn)
	if _gone >= 0.0:
		_flow.set_shader_parameter("flow", Vector4(fmod(_run, CutCable.GAP), 1.0, 0.0, 1.0))
		_flow.set_shader_parameter("flow_span", Vector2(-1000000.0, all - _gone))
		return
	_flow.set_shader_parameter("flow", Vector4(fmod(_run, CutCable.GAP), 1.0, 1.0, 1.0 if light < 1.0 else 0.35))
	_flow.set_shader_parameter("flow_span", Vector2(from, lerpf(from, all, light)))

func _draw() -> void:
	if _art or _drawn.size() < 2:
		return
	draw_polyline(_drawn, DARK, 6.0, true)
	draw_polyline(_drawn, EDGE, 1.1, true)
	if light > 0.0 and st == St.HELD:
		var n: int = _knee + int(ceilf(float(_drawn.size() - 1 - _knee) * light))
		if n > _knee:
			draw_polyline(_drawn.slice(_knee, n + 1), Color(FinalWork.VIOLET, 0.95), 3.0, true)
