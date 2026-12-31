class_name FinalWire
extends Node2D

# 배선 고리의 소켓에서 장치의 쇠고리까지 늘어진 제어 케이블 하나. 장치마다 양쪽에 하나씩, 모두 열이다.
# 쉬는 동안에는 빛이 없는 검은 줄이다. 정비 팔의 집게가 쥐고 잡아채면 보랏빛이 집게에서 장치로 흐르고, 그동안 플러그를 쏘면 뽑힌다.
# 뽑힌 플러그는 장치의 발치에 떨어져 눕는다(LYING). 팔이 도로 꽂으려고 집어 드는데(CARRIED), 그때 VEIL 이 이어받은 장치가 팔을 친다.
# 놓친 케이블은 고리로 감겨 올라가 짧게 매달려 있다가, 보스가 그 장치를 다시 부릴 때 날아와 꽂힌다.
# 요원이 끊기로 한 장치(FinalWork.kept)는 다르다. 플러그가 뽑혀도 집게가 케이블을 놓지 않고(HUNG), 그 케이블을 전기가 거슬러 오른다(surge).

enum St { PLUGGED, HELD, HUNG, LOOSE, REELED, FALLEN, LYING, CARRIED }
enum Cap { NONE, DARK, LIT, BARE }       # 플러그의 그림. 꺼진 것, 빛이 닿은 것, 뽑혀서 핀이 드러난 것

const PAGE: String = "link"
const NEAR: int = 9                      # 고리에서 집게까지를 나누는 수
const FAR: int = 15                      # 집게에서 장치까지
const WIDE: float = 0.84                 # 배전함에 꽂히는 케이블보다 조금 가늘다. 방의 뒤쪽에서 오기 때문이다
const CORE: Dictionary = {"own": Color(0.05, 0.05, 0.06), "wide": WIDE}
const BLOOM: float = 15.0
const LINKS: int = 12
const NECK: float = 24.0                 # 플러그의 앞면에서 케이블이 물리는 목까지
const BARE: float = 33.0                 # 뽑힌 플러그의 목에서 핀 끝까지
const TAIL: float = 92.0                 # 감긴 다음 매달려 있는 길이
const THROW_T: float = 0.30              # 감겨 있던 플러그가 날아와 꽂히는 시간
const GRAB_T: float = 0.20               # 꽂혀 있던 케이블을 집게가 쥐는 시간
const WAKE_T: float = 0.26               # 집게가 집은 플러그까지 보랏빛이 다시 흘러오는 시간
const LIE: float = FinalStage.FLOOR + 4.0      # 떨어진 케이블이 눕는 높이
const FAT: float = 8.0                   # 누운 플러그의 가운데가 바닥에서 떠 있는 높이
const FALLS: float = 1500.0
const REST_Z: int = -14                  # 기둥(-15)의 앞이고 발판(-6)의 뒤
const REAR_Z: Array[int] = [-19, -20]    # 고리에서 집게까지. 왼팔(-18)과 오른팔(-20, 나무에서 더 뒤)의 바로 뒤로 들어간다
const PLUG_Z: int = -4                   # 포탑(-5)의 앞
const LIFTED: int = 6                    # 집게가 집은 동안에는 이만큼 앞에 그린다. 플러그가 집게(1)의 앞으로 온다
const LOW_Z: int = -13                   # 열차(-12)의 뒤. 증기의 밸브는 선로 너머의 벽에 있어서, 열차가 지나갈 때 케이블의 끝도 함께 가려져야 한다
const DARK: Color = Color(0.050, 0.053, 0.064)
const EDGE: Color = Color(0.21, 0.225, 0.262)

var stage: FinalStage = null
var which: int = 0                       # 고리의 몇 번째 소켓인가
var side: int = -1
var tip: Vector2 = Vector2.ZERO          # 쇠고리의 자리
var st: int = St.PLUGGED
var hand: FinalHand = null
var _rear_z: int = REAR_Z[0]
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
var surge: float = -1.0                  # 전기가 케이블의 끝에서 집게까지 거슬러 오른 정도(0~1). 음수면 오르지 않는다. FinalSurge 가 정한다
var _hot: bool = false                   # 케이블 속의 빛이 거슬러 오르는 전기의 색이다
var _work: FinalWork = null              # 플러그가 뽑힌 장치. 플러그가 누울 자리를 정한다
var _drop: float = 0.0                   # 뽑힌 플러그가 떨어지는 빠르기
var _lie: float = 0.0                    # 플러그 밑에 있는 바닥의 높이
var _turn: float = 0.0                   # 누웠거나 집힌 플러그의 핀이 향한 각
var _spit: float = 0.0                   # 집힌 플러그의 핀에서 다음 불똥이 튀기까지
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

# 집게가 이 케이블을 쥐었다. 뽑혀 있었으면 날아와 꽂힌다. 이미 쥐고 있던 집게가 도로 던져 꽂을 때에도 부른다.
func grab(h: FinalHand) -> void:
	_from_reel = st in [St.REELED, St.LOOSE, St.HUNG]
	if _from_reel:
		SfxPlayer.play_at("plug_in", tip)      # 날아오는 0.30초(THROW_T)와 꽂히는 순간이 이 소리에 들어 있다
	_morph()
	hand = h
	_rear_z = REAR_Z[0 if h.way < 0 else 1]
	st = St.HELD
	light = 0.0
	_gone = -1.0
	surge = -1.0
	_low = 34.0
	_low_v = 0.0
	_slip = 0.0
	_slip_to = 0.0

# 팔이 놓았다. 플러그는 꽂힌 채로 늘어진다. 뽑혀 있던 것은 고리로 감겨 올라간다.
func let_go() -> void:
	if st in [St.LYING, St.CARRIED, St.HUNG]:
		reel(0.0)
	if st != St.HELD:
		return
	_morph()
	hand = null
	st = St.PLUGGED

# 플러그가 맞았다. 조금 뽑혀 나온다.
func jolt() -> void:
	_slip_to += 4.0
	_slip_v += 130.0

# 플러그가 뽑혔다. 튀어나와 장치의 발치로 떨어진다. push 는 총알이 밀어낸 쪽이다.
func cut(push: float, w: FinalWork) -> void:
	_turn = (_pts[_pts.size() - 1] - _pts[_pts.size() - 2]).angle()
	light = 0.0
	_work = w
	if w.kept:                                # 집게가 놓지 않는다. 집게에서 플러그까지만 늘어져 흔들린다
		_loosen(push * 9.0, _pulled().slice(_knee))
		st = St.HUNG
		_slip = 0.0
		_slip_to = 0.0
		_gone = 0.0
		return
	_loosen(push * 9.0, _pulled())
	hand = null
	st = St.LYING
	_drop = -210.0
	_gone = 0.0
	_t = 0.0

# 떨어진 플러그가 다 굴러가 멎었는가.
func lies() -> bool:
	return st != St.LYING or _t > 5.0 or (_t > 0.4 and absf(_drop) < 1.0 and _lie >= _work.lies_at().y - 1.0)

# 집게가 떨어진 플러그를 집었다.
func pick(h: FinalHand) -> void:
	if st == St.LYING:
		hand = h
		st = St.CARRIED
		z_index = LIFTED
		light = 0.0
		_gone = -1.0

# 집게가 놓쳤거나 싸움이 멎었다. 고리로 감겨 올라간다. kick 은 튕겨 나가는 빠르기다.
func reel(kick: float) -> void:
	if st in [St.HUNG, St.HELD]:
		_loosen(0.0, _pts if st == St.HUNG else _pulled())
	for i in range(1, _rope.size()):
		_rope_was[i] = _rope[i] - Vector2(kick, -4.0) * pow(float(i) / float(LINKS), 2.0)
	hand = null
	st = St.LOOSE
	z_index = 0
	_t = 0.0
	if light > 0.0 or surge >= 0.0:
		light = 0.0
		surge = -1.0
		_gone = 0.0

# 케이블의 끝에서 집게까지를 k(0~1) 만큼 거슬러 오른 자리
func surge_at(k: float) -> Vector2:
	var d: float = _length(_drawn.slice(_knee)) * k
	for i in range(_drawn.size() - 1, _knee, -1):
		var one: float = _drawn[i].distance_to(_drawn[i - 1])
		if d <= one:
			return _drawn[i].move_toward(_drawn[i - 1], d)
		d -= one
	return _drawn[_knee]

# 고리가 떨어지며 케이블도 함께 떨어진다.
func fall() -> void:
	_loosen(0.0, _pulled())
	hand = null
	z_index = 0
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

# 플러그가 뽑혔을 때 남는 줄. 소켓에서 플러그의 목까지를 뺀 것이다.
func _pulled() -> PackedVector2Array:
	return _short(_pts, NECK + _slip)

# 이 줄이 이제 제 무게로 흔들린다.
func _loosen(kick: float, pts: PackedVector2Array) -> void:
	_rope = _even(pts, LINKS)
	_rope_was = _rope.duplicate()
	for i in range(1, _rope.size()):
		var u: float = float(i) / float(LINKS)
		_rope_was[i] -= Vector2(kick, -4.0) * u * u
	_link = 0.0
	for i in range(1, _rope.size()):
		_link += _rope[i].distance_to(_rope[i - 1]) / float(LINKS)
	_still = false

# 줄을 한 틱 흔든다. pinned 이면 고리에 매여 있고, tied 이면 끝의 플러그도 누워 있거나 집혀 있어서 줄에 끌려가지 않는다. 집게가 쥐고 있으면 top 이 그 자리다.
func _swing(delta: float, pinned: bool, tied: bool = false, top: Vector2 = Vector2.INF) -> void:
	for i in range(1 if pinned else 0, _rope.size() - (1 if tied else 0)):
		var p: Vector2 = _rope[i]
		_rope[i] += (p - _rope_was[i]) * 0.985 + Vector2(0.0, FALLS) * delta * delta
		_rope_was[i] = p
		var low: float = _lie + 3.0 if tied and absf(_rope[i].x - _rope[LINKS].x) < 60.0 else LIE      # 플러그 가까이의 줄은 플러그가 누운 발판에 함께 눕는다
		if (tied or not pinned) and _rope[i].y > low:
			_rope[i] = Vector2(lerpf(p.x, _rope[i].x, 0.4), low)
	if pinned:
		_rope[0] = top if top.is_finite() else root()
	for n in 5:
		for i in range(1, _rope.size()):
			var d: Vector2 = _rope[i] - _rope[i - 1]
			var off: Vector2 = d.normalized() * (d.length() - _link)
			if i == 1 and pinned:
				_rope[i] -= off
			elif i == LINKS and tied:
				_rope[i - 1] += off
			else:
				_rope[i] -= off * 0.5
				_rope[i - 1] += off * 0.5
	if pinned and not tied:                   # 감겨 올라가는 줄은 고리의 바깥쪽에서만 흔들린다. 안쪽에는 보스의 얼굴이 있어서 플러그가 눈에 꽂힌 것처럼 보인다
		var edge: float = _rope[0].x * float(side) - 5.0
		for i in range(1, _rope.size()):
			if _rope[i].x * float(side) < edge:
				_rope[i].x = edge * float(side)
				_rope_was[i].x = _rope[i].x
	_pts = _soft(_rope)

# 마디마다 꺾인 줄의 모서리를 깎아 둥글게 만든다.
static func _soft(rope: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array([rope[0]])
	for i in range(1, rope.size()):
		if i > 1:
			out.append(rope[i - 1].lerp(rope[i], 0.25))
		if i < rope.size() - 1:
			out.append(rope[i - 1].lerp(rope[i], 0.75))
	out.append(rope[rope.size() - 1])
	return out

# 뽑힌 플러그가 장치의 발치까지 구르며 떨어진다. 선로에 떨어진 것은 열차가 지나가는 동안 지붕 위로 튕겨 올라가 긁힌다.
func _tumble(delta: float) -> void:
	var at: Vector2 = _rope[LINKS]
	var to: Vector2 = _work.lies_at()
	at.x = lerpf(at.x, to.x, 1.0 - exp(-7.0 * delta))
	_lie = FinalStage.FLOOR
	for r in stage._pads:
		if at.y + FAT <= r.position.y + 2.0 and at.x > r.position.x and at.x < r.end.x:
			_lie = minf(_lie, r.position.y)
	z_index = LIFTED if _work.hand != null and _work.hand.fore() else 0      # 집게가 앞줄로 나와 플러그를 덮으면 플러그는 갈고리 사이에 보인다
	var roof: Rect2 = stage.train.hull().grow_individual(10.0, 0.0, 10.0, 0.0)
	var riding: bool = stage.train.running and at.x > roof.position.x and at.x < roof.end.x
	if riding:
		_lie = minf(_lie, roof.position.y)
	_drop += FALLS * delta
	at.y += _drop * delta
	if at.y >= _lie - FAT:
		if at.y > _lie:                       # 달려온 열차에 받혔다
			at.y = maxf(at.y - 24.0, _lie - FAT)
			_drop = -330.0
		else:
			at.y = _lie - FAT
			if _drop > 130.0 or riding and int(_t * 60.0) % 5 == 0:
				Fx.hit_sparks(stage.host, at + Vector2(0.0, FAT), side)
			_drop = -0.34 * _drop if _drop > 130.0 else 0.0
	_rope[LINKS] = at
	_rope_was[LINKS] = at
	_turn = lerp_angle(_turn, PI if side < 0 else 0.0, 1.0 - exp(-9.0 * delta))

# 집게가 플러그를 집으면 고리에서 보랏빛이 다시 흘러온다. 핀까지 닿으면 불똥이 튀고, 소켓이 가까우면 그리로 건너뛴다. 도로 꽂으려는 것이 이 빛으로 보인다.
func _wake(delta: float) -> void:
	var was: float = light
	light = minf(light + delta / WAKE_T, 1.0)
	if light < 1.0:
		return
	var pins: Vector2 = _rope[LINKS] + Vector2.from_angle(_turn) * BARE
	if was < 1.0:
		_spit = 0.0
		SfxPlayer.play_at("letter_pluck", pins, 0.0, 0.9)
	_spit -= delta
	if _spit > 0.0:
		return
	_spit = 0.075
	Fx.hit_sparks(stage.host, pins, 0, FinalWork.VIOLET)
	var to: Vector2 = _work.ring_of(side)
	if pins.distance_to(to) < 130.0 and _work.id != "weight":      # 추의 소켓은 추와 함께 떨어지는 중이다
		Fx.electric_arc(stage.host, pins, to, FinalWork.VIOLET)

# 줄의 느슨한 만큼을 고리가 감아 들인다.
func _wind(delta: float) -> void:
	_link = move_toward(_link, maxf(_rope[0].distance_to(_rope[LINKS]) * 1.09, TAIL) / float(LINKS), 34.0 * delta)

func _physics_process(delta: float) -> void:
	_last = _pts
	_run += CutCable.PACE * 1.9 * delta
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
		St.HUNG:
			_knee = NEAR
			var grip: Vector2 = Depth.seen(hand.palm(), hand.back, FinalRing.EYE)
			_swing(delta, true, false, grip)
			_pts = _bow(root(), grip, 14.0, NEAR) + _soft(_rope).slice(1)
		St.LYING:
			_knee = 0
			_tumble(delta)
			_wind(delta)
			_swing(delta, true, true)
		St.CARRIED:
			_rope[LINKS] = Depth.seen(hand.plug(), hand.back, FinalRing.EYE)
			_rope_was[LINKS] = _rope[LINKS]
			_lie = LIE
			_turn = lerp_angle(_turn, PI if side < 0 else 0.0, 1.0 - exp(-9.0 * delta))
			_wind(delta)
			_swing(delta, true, true)
			_wake(delta)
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
	if st in [St.LOOSE, St.REELED, St.FALLEN, St.LYING, St.CARRIED, St.HUNG] or (st == St.HELD and _from_reel):
		if st == St.HELD:                      # 고리에서 날아오는 동안에는 핀을 앞세우고 온다
			run = _short(pts, BARE)
		var end: Vector2 = run[run.size() - 1]
		var ahead: Vector2 = Vector2.from_angle(_turn) if st in [St.LYING, St.CARRIED] else (end - run[run.size() - 2]).normalized()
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
		_rear.z_index = _rear_z
		var a: PackedVector2Array = run.slice(0, _knee + 1)
		BakedDevice.new().ribbon("cable", a, 0.0, CORE).into(_rear)
		BakedDevice.new().ribbon("cable", run.slice(_knee), _length(a), CORE).into(_fore)
	else:
		_rear.z_index = REST_Z
		BakedDevice.new().ribbon("cable", run, 0.0, CORE).into(_rear)
		BakedDevice.new().into(_fore)
	if light > 0.0 or surge >= 0.0 or (_gone >= 0.0 and _gone < 1400.0):
		BakedDevice.new().aura(run, BLOOM, 0.0, 1.0).ribbon("cable", run, 0.0, {"kind": BakedDevice.Kind.FLOW, "start": 0.0, "way": 1.0, "wide": WIDE}).into(_glow)
		if _flow == null:
			_flow = _glow.material.duplicate() as ShaderMaterial
			_flow.set_shader_parameter("flow_col", CutCable._linear(FinalWork.VIOLET, 0.42))
			_glow.material = _flow
		var hot: bool = surge >= 0.0 or (_hot and _gone >= 0.0)      # 다 오르고 물러나는 빛도 같은 색이다
		if hot != _hot:
			_hot = hot
			_flow.set_shader_parameter("flow_col", CutCable._linear(FinalWork.VIOLET.lerp(FinalSurge.HOT, 0.4), 0.8) if hot else CutCable._linear(FinalWork.VIOLET, 0.42))
		_glow.visible = true
	else:
		_glow.visible = false

# 무엇의 앞에 그릴지. 가만히 있는 케이블은 다시 놓지 않으므로 틀마다 따로 본다.
func _order() -> void:
	var behind: bool = tip.y > FinalTrain.ROOF and stage.train != null and stage.train.running and FinalRing.ORDER[which] == "steam"
	var front: int = LOW_Z if behind else 0
	_fore.z_index = front
	_glow.z_index = front
	_plug.z_index = LOW_Z if behind else (0 if st in [St.HELD, St.HUNG, St.LOOSE, St.FALLEN] else PLUG_Z)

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
	if surge >= 0.0:
		_flow.set_shader_parameter("flow", Vector4(CutCable.GAP - fmod(_run * 1.6, CutCable.GAP), 1.0, 1.0, 0.0))
		_flow.set_shader_parameter("flow_span", Vector2(lerpf(all, from, surge), all))
		return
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
