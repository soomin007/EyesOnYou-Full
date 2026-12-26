class_name FinalHead
extends AnimatableBody2D

# 옛 VEIL 의 머리. 첫째 장과 둘째 장의 것이다. 원점은 두건의 가운데다.
# 평소에는 무대 뒤에서 요원을 내려다보고 있어 총알이 닿지 않는다. 두 손이 다 부러지면 가운데 발판으로 떨어져 단단한 몸이 되고, 그때 맞는다.

enum Act { HOVER, SHAKE, FALL, DOWN, RISE, AWAY }

const R: float = 100.0
const SEAT: Vector2 = Vector2(640.0, 188.0)
const DEEP: float = 170.0
const LIE: Vector2 = Vector2(640.0, FinalDeck.AT.z - 96.0)
const SHAKE_T: float = 0.55
const FALL_T: float = 0.34
const DOWN_T: float = 5.0
const RISE_T: float = 0.9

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
var _struck: bool = false
var _glance_at: Vector2 = Vector2.ZERO   # 요원 말고 잠깐 바라보는 곳
var _glance_t: float = 0.0
var _tilt: float = 0.0                   # 고개를 갸웃한 정도(0~1)
var hood: BigHood = null                 # 그림. 큰 두건이 머리의 자리를 따라온다. 그림이 오지 않았으면 동그라미로 그린다

static func of(s: FinalStage, b: FinalBoss) -> FinalHead:
	var h := FinalHead.new()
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
	_struck = false

func body() -> Rect2:
	return Rect2(global_position - Vector2(R, 96.0), Vector2(R * 2.0, 192.0))

func fall() -> void:
	_to(Act.SHAKE)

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
	boss.hurt(amount * 2, global_position, true)

func _physics_process(delta: float) -> void:
	if stage.falling:
		return
	t += delta
	flash = maxf(0.0, flash - delta * 6.0)
	_glance_t = maxf(0.0, _glance_t - delta)
	_tilt = maxf(0.0, _tilt - delta / 0.9)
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
			global_position = _from + Vector2(7.0 * sin(t * 62.0), 9.0 * (t / SHAKE_T))
			if t >= SHAKE_T:
				_to(Act.FALL)
				SfxPlayer.play("shutter", 0.0, 0.8)
		Act.FALL:
			var u: float = clampf(t / FALL_T, 0.0, 1.0)
			global_position = _from.lerp(LIE, u * u)
			back = lerpf(_deep_from, 0.0, minf(u * 1.5, 1.0))
			lean = lerpf(lean, 0.16, u)
			if u > 0.55 and not _struck and stage.frame().intersects(body().grow(-8.0)):
				_struck = stage.strike(Vector2(380.0 * signf(stage.feet().x - LIE.x + 0.01), -240.0), 0.25, true)
			if u >= 1.0:
				_land()
		Act.DOWN:
			if collision_layer == 0 and not stage.frame().grow(1.0).intersects(body()):
				_open(true)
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
			global_position = global_position.lerp(SEAT + Vector2(0.0, -40.0), 1.0 - exp(-3.0 * delta))
			back = move_toward(back, DEEP + 60.0, delta * 260.0)

func _ready() -> void:
	if BigHood.able():
		hood = BigHood.of(self)
		stage.host.add_child(hood)

func _process(_delta: float) -> void:
	if hood == null:
		queue_redraw()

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
	Fx.shockwave(stage.host, Vector2(LIE.x, FinalDeck.AT.z), 170.0, Color(0.85, 0.75, 1.0))
	Fx.rubble(stage.host, Vector2(LIE.x, FinalDeck.AT.z), 2.0)
	stage.quake(14.0, 0.45)
