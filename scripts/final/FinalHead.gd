class_name FinalHead
extends AnimatableBody2D

# 옛 VEIL 의 머리. 첫째 장과 둘째 장의 것이다. 원점은 두건의 가운데다.
# 평소에는 무대 뒤에서 요원을 내려다보고 있어 총알이 닿지 않는다. 두 손이 다 부러지면 가운데 발판으로 떨어져 단단한 몸이 되고, 그때 맞는다.
# 떨어지는 것은 공격이 아니라 요원이 얻어 낸 때다. 매단 다발 셋이 하나씩 끊어지며 머리가 한쪽으로 기울고, 떨어질 자리에 그늘이 짙어진 다음에 떨어진다.
# 그 밑에 남아 있던 요원은 다치지 않고 옆으로 밀려난다.

enum Act { HOVER, SHAKE, FALL, DOWN, RISE, AWAY }

const R: float = 100.0
const SEAT: Vector2 = Vector2(640.0, 188.0)
const DEEP: float = 170.0
const LIE: Vector2 = Vector2(640.0, FinalDeck.AT.z - 96.0)
const SNAPS: Array[float] = [0.45, 0.95, 1.50]      # 매단 다발 셋이 끊어지는 때. 팔이 부러지는 폭발이 가라앉은 다음에 시작한다
const SHAKE_T: float = 1.50              # 마지막 다발이 끊기면 떨어진다
const LEANS: Array[float] = [0.0, 0.13, 0.29]      # 다발이 끊긴 수마다 기우는 각과 내려앉는 거리
const SAGS: Array[float] = [0.0, 14.0, 40.0]
const NAPE: float = 104.0                # 머리의 가운데에서 다발이 모인 정수리까지. 기울 때 이 점이 제자리에 남는다
const FALL_T: float = 0.40
const BRUSH: float = 0.30                # 떨어지는 동안의 이 몫부터 밑에 있는 요원을 밀어낸다
const DOWN_T: float = 5.0
const RISE_T: float = 0.9
const HOOK_T: float = 0.80               # 올라가기 이만큼 앞에 새 다발이 내려온다
const HOOK_FLY: float = 0.33             # 내려와 정수리에 꽂히기까지. 0.9 로 낮춘 plug_in 에서 고리가 물리는 때다
const SNAP_PITCH: float = 0.64           # 배선 고리의 쇠줄이 0.32초 사이에 두 번 끊어지는 소리를 이만큼 낮추면 두 번째가 0.5초 뒤에 온다

var stage: FinalStage = null
var boss: FinalBoss = null
var act: int = Act.HOVER
var t: float = 0.0
var back: float = DEEP
var look: Vector2 = Vector2.ZERO         # 바라보는 점. 요원보다 조금 늦게 따라온다
var lean: float = 0.0                    # 기운 각
var flash: float = 0.0
var worn: int = 0                        # 가면. 0 은 온전하고 눈을 감았다. 1 은 금이 가고 한쪽 눈이 탄다
var dozing: bool = false                 # 찢겼지만 눈은 아직 켜지지 않았다. 가린 팔이 비킨 다음에 켠다
var _from: Vector2 = Vector2.ZERO
var _deep_from: float = 0.0
var side: int = 1                        # 먼저 끊어지는 쪽. 나중에 부러진 팔의 쪽이다
var snapped: int = 0                     # 끊어진 다발의 수
var torn: Array[bool] = [false, false, false]      # 왼쪽, 오른쪽, 가운데 다발이 끊겨 있는가
var hook: float = -1.0                   # 새 다발이 내려오기 시작한 뒤로 흐른 시간. 음수면 아직이다
var _swing: Vector2 = Vector2.ZERO       # 매달려 기운 각과 빠르기
var _sag: Vector2 = Vector2.ZERO         # 내려앉은 거리와 빠르기
var _lean_from: float = 0.0
var _brushed: bool = false
var _shade: Node2D = null                # 떨어질 자리의 그늘과, 먼저 떨어지는 케이블 토막
var _bits: Array[Bit] = []
var _dice := RandomNumberGenerator.new()
var _glance_at: Vector2 = Vector2.ZERO   # 요원 말고 잠깐 바라보는 곳
var _glance_t: float = 0.0
var _tilt: float = 0.0                   # 고개를 갸웃한 정도(0~1)
var hood: BigHood = null                 # 그림. 큰 두건이 머리의 자리를 따라온다. 그림이 오지 않았으면 동그라미로 그린다

# 끊어진 케이블의 토막. 머리보다 먼저 떨어질 자리에 떨어져 한 번 튀고 사라진다.
class Bit:
	extends RefCounted
	var at: Vector2 = Vector2.ZERO
	var v: Vector2 = Vector2.ZERO
	var turn: float = 0.0
	var spin: float = 0.0
	var long: float = 10.0
	var rest: float = -1.0               # 발판에 닿은 뒤로 흐른 시간

static func of(s: FinalStage, b: FinalBoss) -> FinalHead:
	var h := FinalHead.new()
	h._dice.seed = 17
	h.stage = s
	h.boss = b
	h.worn = mini(FinalRun.chapter, 1)
	h.sync_to_physics = false
	h.collision_layer = 0
	h.collision_mask = 0
	var c := CollisionPolygon2D.new()
	c.polygon = PackedVector2Array([Vector2(-52, -96), Vector2(52, -96), Vector2(88, -58), Vector2(98, 0), Vector2(90, 60), Vector2(66, 96),
		Vector2(-66, 96), Vector2(-90, 60), Vector2(-98, 0), Vector2(-88, -58)])
	h.add_child(c)
	h.global_position = SEAT
	h.look = Vector2(640.0, 560.0)
	h.z_index = 1
	return h

func _to(next: int) -> void:
	act = next
	t = 0.0
	_from = global_position
	_deep_from = back
	_lean_from = lean
	_brushed = false

func body() -> Rect2:
	return Rect2(global_position - Vector2(R, 96.0), Vector2(R * 2.0, 192.0))

# 매단 다발이 way 쪽부터 끊어지기 시작한다.
func fall(way: int = 1) -> void:
	side = way
	snapped = 0
	_swing = Vector2.ZERO
	_sag = Vector2.ZERO
	_to(Act.SHAKE)
	glance(Vector2(SEAT.x + 90.0 * float(way), -160.0), SNAPS[1])      # 끊어지는 쪽을 올려다본다

# 정수리가 화면에 보이는 자리.
func crown() -> Vector2:
	return Depth.seen(global_position + Vector2(NAPE * sin(lean), -NAPE * cos(lean)), back, BigHood.EYE)

# 다발 하나가 끊어진다. 먼저 끊긴 쪽으로 기울고, 가운데의 굵은 것이 뒤를 잇고, 남은 하나마저 끊기면 떨어진다.
func _snap() -> void:
	torn[([0, 2, 1] if side < 0 else [1, 2, 0])[snapped]] = true
	snapped += 1
	var at: Vector2 = crown()
	Fx.spark_shower(stage.host, at, 0.9 + 0.3 * float(snapped), Color(0.93, 0.80, 1.0))
	for i in 4:
		var b := Bit.new()
		b.at = at + Vector2(-18.0 + 12.0 * float(i), -4.0)
		b.v = Vector2(_dice.randf_range(-120.0, 120.0), _dice.randf_range(-170.0, -40.0))
		b.spin = _dice.randf_range(-11.0, 11.0)
		b.long = _dice.randf_range(7.0, 15.0)
		_bits.append(b)
	stage.quake(3.0 + 2.0 * float(snapped), 0.18)
	if snapped == 1:
		SfxPlayer.play("ring_snap", 0.0, SNAP_PITCH)
	elif snapped == SNAPS.size():
		SfxPlayer.play_at("thread_cut", at, 2.0, 0.72)
		SfxPlayer.play("shutter", 0.0, 0.8)

func _drop_bits(delta: float) -> void:
	for b in _bits:
		b.v.y += 1500.0 * delta
		b.at += b.v * delta
		b.turn += b.spin * delta
		if b.at.y > FinalDeck.AT.z - 2.0 and b.v.y > 0.0:
			b.at.y = FinalDeck.AT.z - 2.0
			if b.rest < 0.0:
				b.rest = 0.0
				Fx.land_dust(stage.host, b.at, 0.4)
			b.v = Vector2(b.v.x * 0.4, -b.v.y * 0.24 if b.v.y > 160.0 else 0.0)
			b.spin *= 0.4
		if b.rest >= 0.0:
			b.rest += delta
	_bits = _bits.filter(func(b: Bit) -> bool: return b.rest < 0.8)

# 떨어질 자리에 남아 있는 요원을 옆으로 밀어낸다. left 는 닿기까지 남은 시간이다.
func _brush(left: float) -> void:
	if _brushed or not stage.frame().intersects(Rect2(LIE - Vector2(R, 96.0), Vector2(R * 2.0, 192.0))):
		return
	_brushed = true
	var off: float = stage.feet().x - LIE.x
	var secs: float = maxf(left - 0.03, 0.12)      # 닿기 전에 다 밀려나야 한다. 늦으면 shove 가 남은 거리를 한 번에 옮긴다
	stage.toss(Vector2((R + 20.0 - absf(off)) / secs * (1.0 if off >= 0.0 else -1.0), 0.0), secs)

# 끊어진 자리에 새 다발이 내려와 꽂힌다.
func _hook_on() -> void:
	if hook < 0.0 and torn.has(true):
		hook = 0.0
		SfxPlayer.play_at("plug_in", crown(), 2.0, 0.9)

func down() -> bool:
	return act == Act.DOWN

func rise() -> void:
	_open(false)
	_to(Act.RISE)

func away() -> void:
	_open(false)
	_to(Act.AWAY)

# 부릴 장치나 빼앗긴 장치 쪽으로 잠깐 고개를 돌린다. 보스의 눈길이 곧 예고다.
func glance(at: Vector2, secs: float) -> void:
	_glance_at = at
	_glance_t = secs

# 요원이 맞았다. 비웃지 않고 고개를 갸웃한다.
func wonder() -> void:
	_tilt = 1.0

func _open(on: bool) -> void:
	collision_layer = 5 if on else 0
	if on:
		add_to_group("boss_hittable")
	elif is_in_group("boss_hittable"):
		remove_from_group("boss_hittable")

func take_damage(amount: int, _from_dir: int = 0) -> void:
	flash = 1.0
	boss.shot(amount * 2, global_position, true)

func _physics_process(delta: float) -> void:
	if stage.falling:
		return
	t += delta
	flash = maxf(0.0, flash - delta * 6.0)
	_glance_t = maxf(0.0, _glance_t - delta)
	_tilt = maxf(0.0, _tilt - delta / 0.9)
	if not _bits.is_empty():
		_drop_bits(delta)
	if hook >= 0.0:
		hook += delta
		if hook > HOOK_FLY + 0.10:
			torn.fill(false)
			hook = -1.0
	var to: Vector2 = _glance_at if _glance_t > 0.0 else stage.feet() + Vector2(0.0, -28.0)
	look = look.lerp(to, 1.0 - exp((-7.0 if _glance_t > 0.0 else -3.2) * delta))
	match act:
		Act.HOVER:
			var u: float = stage.clock() * 0.8
			global_position = global_position.lerp(SEAT + Vector2(20.0 * sin(u) + (look.x - 640.0) * 0.05, 7.0 * sin(u * 1.9)), 1.0 - exp(-3.0 * delta))
			back = move_toward(back, DEEP, delta * 260.0)
			var nod: float = 0.17 * sin(minf(_tilt * 1.6, 1.0) * PI * 0.5) * (1.0 if look.x < 640.0 else -1.0)
			lean = lerpf(lean, clampf((look.x - 640.0) / 640.0, -1.0, 1.0) * 0.10 + nod, 1.0 - exp(-(6.0 if _tilt > 0.0 else 3.0) * delta))
		Act.SHAKE:
			var n: int = mini(snapped, LEANS.size() - 1)
			var last: float = SNAPS[snapped - 1] if snapped > 0 else 0.0
			_swing.y += ((LEANS[n] * float(side) - _swing.x) * 56.0 - _swing.y * 3.4) * delta      # 남은 다발에 매달려 무거운 추처럼 흔들린다
			_swing.x += _swing.y * delta
			_sag.y += ((SAGS[n] - _sag.x) * 200.0 - _sag.y * 9.0) * delta
			_sag.x += _sag.y * delta
			lean = lerpf(_lean_from, 0.0, minf(t / SNAPS[0], 1.0)) + _swing.x
			var strain: float = clampf((t - last) / (SNAPS[mini(snapped, SNAPS.size() - 1)] - last), 0.0, 1.0)      # 끊어지기 직전일수록 더 떤다
			global_position = _from + Vector2((1.0 + 3.0 * strain) * sin(t * 62.0) - NAPE * sin(_swing.x), _sag.x)
			if t >= SNAPS[snapped]:
				_snap()
				if snapped == SNAPS.size():
					_to(Act.FALL)
		Act.FALL:
			var u: float = clampf(t / FALL_T, 0.0, 1.0)
			global_position = _from.lerp(LIE, u * u)
			back = lerpf(_deep_from, 0.0, minf(u * 1.5, 1.0))
			lean = lerpf(_lean_from, 0.16 * float(side), u)
			if u >= BRUSH:
				_brush(FALL_T - t)
			if u >= 1.0:
				_land()
		Act.DOWN:
			if collision_layer == 0 and not stage.frame().grow(1.0).intersects(body()):
				_open(true)
			if t >= DOWN_T - HOOK_T:
				_hook_on()
			if t >= DOWN_T:
				rise()
		Act.RISE:
			var u: float = clampf(t / RISE_T, 0.0, 1.0)
			var k: float = smoothstep(0.0, 1.0, u)
			global_position = _from.lerp(SEAT, k)
			back = lerpf(_deep_from, DEEP, k)
			lean = lerpf(lean, 0.0, k)
			if u >= 1.0:
				_to(Act.HOVER)
				boss.head_back()
		Act.AWAY:
			_hook_on()
			global_position = global_position.lerp(SEAT + Vector2(0.0, -40.0), 1.0 - exp(-3.0 * delta))
			back = move_toward(back, DEEP + 60.0, delta * 260.0)

func _ready() -> void:
	if BigHood.able():
		hood = BigHood.of(self)
		stage.host.add_child(hood)
	_shade = Node2D.new()
	_shade.name = "HeadShade"
	_shade.z_index = -3                      # 가운데 발판(-4)의 앞이고 요원의 뒤다
	_shade.draw.connect(_paint_shade)
	stage.host.add_child(_shade)

func _process(_delta: float) -> void:
	_shade.queue_redraw()
	if hood == null:
		queue_redraw()

# 떨어질 자리의 그늘이 짙은 정도. 첫 다발이 끊길 때 나타나 떨어질 때까지 짙어진다. 닿은 다음에는 두건의 밑에 지는 그늘(big_hood.gdshader 의 rest)이 잇는다.
func dark() -> float:
	match act:
		Act.SHAKE:
			return 0.75 * clampf((t - SNAPS[0] + 0.10) / (SHAKE_T - SNAPS[0]), 0.0, 1.0)
		Act.FALL:
			return lerpf(0.75, 1.0, clampf(t / FALL_T, 0.0, 1.0))
		Act.DOWN:
			return 1.0 - clampf(t / 0.15, 0.0, 1.0)
	return 0.0

# 발판의 윗면에 눕는 타원과, 그 앞 모서리에 걸치는 띠다. 높이 있을 때는 넓게 번져 있다가, 내려올수록 두건의 너비로 모인다.
func _paint_shade() -> void:
	for b in _bits:
		var half: Vector2 = Vector2.from_angle(b.turn) * b.long * 0.5
		var a: float = 1.0 - smoothstep(0.4, 0.8, b.rest)
		_shade.draw_line(b.at - half, b.at + half, Color(0.07, 0.07, 0.09, a), 4.5)
		_shade.draw_line(b.at - half + Vector2(0.0, -1.0), b.at + half + Vector2(0.0, -1.0), Color(0.44, 0.45, 0.52, a), 1.2)
	var k: float = dark()
	if k <= 0.0 or not is_instance_valid(stage.deck):
		return
	var near: float = clampf((k - 0.75) / 0.25, 0.0, 1.0)
	var rim: float = 139.0
	var core: float = lerpf(40.0, 106.0, near)
	var pts := PackedVector2Array([Depth.seen(Vector2(LIE.x, FinalDeck.AT.z), 0.0, BigHood.EYE)])
	var cols := PackedColorArray([Color(0.0, 0.0, 0.0, 0.92 * k)])
	var idx := PackedInt32Array()
	for i in 33:
		var way: Vector2 = Vector2.from_angle(TAU * float(i) / 32.0)
		for j in 2:
			var r: float = core if j == 0 else rim
			pts.append(Depth.seen(Vector2(LIE.x + way.x * r, FinalDeck.AT.z), -way.y * (30.0 if j == 0 else 36.0), BigHood.EYE))
			cols.append(Color(0.0, 0.0, 0.0, (0.88 if j == 0 else 0.0) * k))
		if i > 0:
			var q: int = i * 2 + 1
			idx.append_array([0, q - 2, q, q - 2, q - 1, q, q - 1, q + 1, q])
	var lip: float = Depth.seen(Vector2(0.0, FinalDeck.AT.z), -36.0, BigHood.EYE).y
	var first: int = pts.size()
	for x: float in [-rim, -core, core, rim]:
		for y: float in [0.0, 27.0]:
			pts.append(Vector2(LIE.x + x, lip + y))
			cols.append(Color(0.0, 0.0, 0.0, (0.0 if absf(x) == rim else (0.80 if y == 0.0 else 0.45)) * k))
	for i in 3:
		var q: int = first + i * 2
		idx.append_array([q, q + 1, q + 2, q + 1, q + 3, q + 2])
	RenderingServer.canvas_item_add_triangle_array(_shade.get_canvas_item(), idx, pts, cols)

# 네모로 그린 모습. 얼굴은 바라보는 쪽으로 함께 옮겨 간다.
func _draw() -> void:
	if hood != null:
		return
	var eye := Vector2(640.0, 170.0)
	var k: float = 1.0 - Depth.pull(back)
	draw_set_transform(Depth.seen(global_position, back, eye) - global_position, lean, Vector2(k, k))
	var far: float = clampf(back / DEEP, 0.0, 1.0)
	draw_circle(Vector2.ZERO, R + 6.0, Color(0.20, 0.16, 0.27).lerp(Color(0.11, 0.09, 0.16), far).lerp(Color.WHITE, flash * 0.5))
	var face: Vector2 = (look - global_position).limit_length(260.0) / 260.0 * Vector2(30.0, 18.0)
	draw_set_transform(Depth.seen(global_position, back, eye) - global_position + face * k, lean, Vector2(k * 0.78, k))
	draw_circle(Vector2(0.0, 6.0), 70.0, Color(0.93, 0.92, 0.94).lerp(Color(0.62, 0.58, 0.70), far))
	for s: float in [-1.0, 1.0]:
		if worn == 0 or s < 0.0:
			draw_line(Vector2(s * 40.0, 0.0), Vector2(s * 14.0, 4.0), Color(0.2, 0.16, 0.26), 4.0)
		else:
			draw_circle(Vector2(s * 27.0, 0.0), 11.0, Color(1.0, 0.55, 0.95))

func _land() -> void:
	_to(Act.DOWN)
	stage.shove(body())
	stage.deck.take_weight()
	stage.on_face_down()
	SfxPlayer.play_at("head_fall", LIE)
	for way: float in [-1.0, 1.0]:           # 다치는 일이 아니므로 충격파를 그리지 않는다. 천 밑에서 먼지만 양옆으로 밀려 나온다
		Fx.land_dust(stage.host, Vector2(LIE.x + way * 112.0, FinalDeck.AT.z), 1.5)
		Fx.land_dust(stage.host, Vector2(LIE.x + way * 70.0, FinalDeck.AT.z), 1.1)
	stage.quake(14.0, 0.45)
