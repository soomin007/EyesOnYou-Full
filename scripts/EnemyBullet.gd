class_name EnemyBullet
extends Area2D

# 적이 발사하는 프로젝타일. 벽/플레이어와 충돌하면 사라짐.
# 플레이어 Bullet과 분리한 이유: collision mask, 색상, 속도, 데미지 규칙이 달라
# 한 클래스에 분기를 넣기보다 별도 클래스가 깔끔.

# 속도. 360은 회피가 거의 불가능하다는 피드백(2026-05-16)으로 240까지 낮췄는데, 240은 요원의 걸음과 같아
# 뒤로 걷기만 해도 맞지 않았다(2026-12-23). 330은 걸어서는 못 벗어나고 점프나 대시로는 피하는 속도다.
# 그때는 260px 안에서 쐈고 지금은 순찰병이 240~460px 에서 쏘므로 보고 뛸 시간은 그때보다 길다.
const BASE_SPEED: float = 330.0
# 빠르기는 쏜 사람을 따르고 막이 바뀌어도 그대로다(2026-12-29 사용자 "똑같이 생겼는데 총알 속도까지 달라진다면 불합리하다").
# 그날 낮에는 막마다 빨라지게 했다가(380~620) 저녁에 걷어 냈다. 뒤로 갈수록 어려워지는 것은 조준병이 늘어나는 것(StageWaves.ACE_SHARE)이 맡는다.
const PLAIN_SPEED: float = 420.0     # 정찰병
const ACE_SPEED: float = 620.0       # 조준병. 탄이 1.6배 길고 꼬리도 길어서 날아오는 것만 보고도 가를 수 있다
const REACH: float = 480.0                             # 요원의 탄(495)과 맞먹는 사거리
const BASE_LIFETIME: float = REACH / BASE_SPEED

var velocity: Vector2 = Vector2.ZERO
var damage: int = 1
var lifetime: float = BASE_LIFETIME
var from: String = "정찰병"       # 누가 쏘았는가. 쓰러진 화면에 적힌다(Player.take_hit)
var by_enemy: bool = true        # 포탑의 탄이면 false. 박자가 정해져 있어 대시로 흘려보내도 회복 조각을 주지 않는다
var muzzle_flash: bool = true    # 쏘는 쪽의 몸 그림이 제 총구에 불꽃을 그리면 false (정찰병)
var ace: bool = false            # 조준병의 탄
var swift: bool = false          # 어두운 방의 총알. 빨라서 지나온 길을 훑어 맞힌다(Bullet.sweep)
const TAIL: float = 36.0         # 꼬리 길이(px). 셰이더(K_EBOLT)의 숫자와 같다
const ACE_TAIL: float = 54.0
const OVER: int = 6              # 그리는 층. 요원(2)과 이펙트(4)와 겨누는 줄(5)보다 위라서 불꽃이나 사람에게 가리지 않는다
var _flown: float = 0.0          # 날아온 거리. 꼬리는 이만큼까지만 자라서 쏜 적의 몸을 뚫고 나오지 않는다
# 정찰병의 탄은 몸 가까이, 발에서 18px 위에서 태어난다. 그림만 보이는 총구에서 나와 MERGE 를 나아가는 동안 판정의 선으로 모인다.
const MERGE: float = 90.0
var muzzle: Callable = Callable()    # 보이는 총구의 자리를 묻는 곳(GuardRig.muzzle_at)
var _lead: float = 0.0           # 태어난 자리에서 보이는 총구까지. 가는 쪽으로 잰다
var _lift: Vector2 = Vector2.ZERO    # 보이는 총구가 판정의 선에서 벗어난 만큼

# 경비가 쏘는 총알의 빠르기
static func pace(aimer: bool) -> float:
	return BASE_SPEED if GameState.story_mode else (ACE_SPEED if aimer else PLAIN_SPEED)

func _tail() -> float:
	return ACE_TAIL if ace else TAIL

func _ready() -> void:
	add_to_group("enemy_bullet")   # BotDriver 회피 감지용(사람의 "날아오는 탄 보고 피하기" 근사)
	collision_layer = 0
	collision_mask = 1 | 2  # 벽/플랫폼 + 플레이어
	monitoring = not swift
	body_entered.connect(_on_body_entered)
	z_index = OVER

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(10.0, 5.0)
	col.shape = shape
	add_child(col)

	# 진행 방향으로 회전 · 아래/위/대각 발사에서도 총알이 나아가는 쪽을 향하게(좌우 전용 그림 버그 수정).
	if velocity != Vector2.ZERO:
		rotation = velocity.angle()

	material = Fx.material()
	# 쏘는 쪽이 자리를 정하는 순서가 제각각이라(붙이기 전, 붙인 뒤) 총구 불빛은 이번 프레임 끝에 띄운다.
	if muzzle_flash:
		_show_muzzle.call_deferred()

# 적의 탄은 하얀 심에 진한 분홍 껍질과 어두운 테를 두른 둥근 알이다. 심의 굵기가 판정(10x5)과 같아서, 심이 몸에 닿으면 맞고 껍질만 스치면 맞지 않는다.
# 조준병의 심은 판정보다 앞뒤로 4px 길다. 한 프레임에 10px 을 나아가는 탄이라 길이로는 차이가 나지 않는다.
# 분홍은 경비의 옷과 예고(빨강, 주황), 요원의 탄(노랑), VEIL(하늘빛), 옛 VEIL(보라)이 쓰지 않는 색이다. 포탑과 최종 보스의 탄도 같은 그림이다.
# ci 의 로컬 +x 가 나아가는 쪽이다. grown 은 꼬리가 자란 정도(0~1), long 은 조준병의 탄이다.
static func paint(ci: CanvasItem, col: Color, grown: float, long: bool = false) -> void:
	Fx.shape(ci, FxRecipes.K_EBOLT, Vector2(-24.0 if long else -12.0, 0.0), Vector2(40.0 if long else 28.0, 12.0), col, grown, 1 if long else 0)

func _draw() -> void:
	var past: float = _flown - _lead
	if past < 0.0 or muzzle.is_valid():      # 보이는 총구를 아직 묻지 않은 첫 프레임. 그리면 쏘는 쪽의 몸 한가운데에 붉은 점이 한 번 박힌다
		return
	draw_set_transform(Fx.merge(_lift, past / MERGE).rotated(-rotation))
	paint(self, Fx.ENEMY_SHOT, minf(1.0, (past + 4.0) / _tail()), ace)

func _show_muzzle() -> void:
	if is_inside_tree() and velocity != Vector2.ZERO:
		Fx.muzzle(get_parent(), global_position, velocity.normalized(), Fx.ENEMY_FLASH, 0.9)

func _process(delta: float) -> void:
	if muzzle.is_valid():
		var way: Vector2 = velocity.normalized()
		var to: Vector2 = (muzzle.call() as Vector2) - global_position
		_lead = clampf(to.dot(way), 0.0, 40.0)
		_lift = (to - way * to.dot(way)).limit_length(14.0)
	muzzle = Callable()
	if swift:
		Bullet.sweep(self, velocity * delta)
		if is_queued_for_deletion():
			return
	else:
		position += velocity * delta
	if _flown < _tail() + _lead + MERGE:
		_flown += velocity.length() * delta
		queue_redraw()
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		if body.get("hiding") == true:      # 대피 칸에 숨은 요원의 앞으로 지나간다
			return
		if body.has_method("take_hit"):
			body.take_hit(damage, by_enemy, from)
		queue_free()
	elif body is StaticBody2D:
		# 부서지는 엄폐물(DestructibleCover)은 피격마다 데미지를 받는다. 일반 벽/발판은 그냥 소멸.
		if body.has_method("hit_by_bullet"):
			body.hit_by_bullet()
		if not body.is_in_group("boundary_wall"):
			Fx.impact(get_parent(), global_position, -velocity.normalized(), Fx.Mat.METAL, Color(1.0, 0.62, 0.50), 0.85)
		queue_free()
