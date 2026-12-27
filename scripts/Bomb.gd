class_name Bomb
extends Area2D

# 드론이 투하하는 폭탄. 중력을 받아 떨어지며 벽/플랫폼/플레이어와 닿으면 폭발.
# 퓨즈 시간 내 충돌이 없으면 공중에서 자동 폭발.
# 보스 폭탄(owner_kind "boss" · leaves_fire)은 발판/지면 착탄 시 FirePatch(잔류 불)를 남긴다
# (sentinel_v2_spec §9.5(e)). 퓨즈 공중 폭발·플레이어 직격은 불 없음. 드론 폭탄은 false.

const GRAVITY: float = 900.0
const FUSE: float = 1.6
const RADIUS: float = 70.0
const DAMAGE: int = 1
const LAMP: Color = Color(1.0, 0.34, 0.16)

# 피해 출처를 나누어 재는 시그널. hit_player = 폭발 반경 안에 요원이 있었는가.
# 이름이 `exploded`가 아닌 이유: 같은 이름의 상태 변수(아래)가 이미 있고 GDScript는 시그널·변수
# 동명을 금지한다. 변수 쪽은 SentinelAudit이 읽으므로 건드리지 않았다.
signal bomb_exploded(pos: Vector2, owner_kind_s: String, hit_player: bool)

var velocity: Vector2 = Vector2.ZERO
var fuse: float = FUSE
var exploded: bool = false
var leaves_fire: bool = false          # 보스 폭탄만 true · 착탄 자리에 FirePatch
var fire_cb: Callable = Callable()     # FirePatch 생성 시 (pos) 콜백 · 보스가 fire_patch_ignited로 중계
var owner_kind: String = "drone"       # "boss" / "drone". 재는 도구가 출처를 나눌 때 쓴다
var _shell: Node2D = null              # 보스 폭탄의 구운 몸. 드론의 것은 작은 쇠구슬이라 _draw 가 그린다
var _lamp: MeshInstance2D = null

const WALL_DROP: float = 96.0         # 벽의 옆면에 부딪힌 보스 폭탄의 불이 떨어져 붙을 수 있는 높이

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 2  # 벽/플랫폼 + 플레이어
	body_entered.connect(_on_body_entered)
	z_index = 2
	add_to_group("bomb")

	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 7.0
	col.shape = shape
	add_child(col)

	material = Fx.material()
	if owner_kind == "boss" and FallArt.on():
		_shell = Node2D.new()
		add_child(_shell)
		FallArt.put(_shell, "shell")
		_lamp = FallArt.put(_shell, "shell", 1.0, true)
		_turn_shell()
	# 투척 SFX는 spawner에서 호출 · 드론은 enemy_drone_drop, 보스는 bomb_throw.
	# 자동 재생하면 두 사운드가 겹치고 보스/드론 구분이 안 됨.

# 머리가 떨어지는 쪽을 향한다
func _turn_shell() -> void:
	_shell.rotation = velocity.angle() + 0.10 * sin((FUSE - fuse) * 11.0)

# 외형: 요원 수류탄과 같은 쇠구슬이지만 불빛이 붉고 떨어질수록 빠르게 뛴다.
func _draw() -> void:
	var speed: float = velocity.length()
	if speed > 80.0:
		draw_set_transform(Vector2.ZERO, velocity.angle(), Vector2.ONE)
		var reach: float = clampf(speed * 0.040, 9.0, 30.0)
		Fx.shape(self, FxRecipes.K_STREAK, Vector2(-reach, 0.0), Vector2(reach, 5.0), Color(LAMP, 0.45))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var burnt: float = FUSE - fuse
	var beat: float = 0.5 + 0.5 * sin(burnt * (10.0 + 2.5 * burnt))   # 터지기 직전에도 초당 2.9회를 넘지 않는다
	if _shell == null:
		Fx.shape(self, FxRecipes.K_ORB, Vector2.ZERO, Vector2(20.0, 20.0), LAMP, beat)
		return
	# 코끝의 신관이 달아올라 숨 쉬고, 제 몸과 둘레를 물들인다. 자식이 이 그림 위에 놓이므로 빛무리만 몸 뒤에 깔린다
	_lamp.modulate = DeviceArt.lit(LAMP, 0.55 + 0.75 * beat)
	Fx.shape(self, FxRecipes.K_GLOW, velocity.normalized() * 9.0, Vector2(34.0, 34.0), Color(LAMP, 0.35 + 0.45 * beat))

func _process(delta: float) -> void:
	if exploded:
		return
	velocity.y += GRAVITY * delta
	position += velocity * delta
	if _shell != null:
		_turn_shell()
	queue_redraw()
	fuse -= delta
	if fuse <= 0.0:
		_explode()

func _on_body_entered(body: Node) -> void:
	if exploded:
		return
	# 보스 폭탄이면 잔류 불. 발판/지면 착탄은 착탄 자리에, 플레이어 직격은 그 플레이어가 발판 위에 서 있을 때만
	# 발 높이(= 발판 윗면)에 남긴다(수정 1회차 · 데크 2단 정지 사수는 첫 폭탄에 직격되고 둘째(+90px · 불 반폭 75)
	# 불이 발밑을 비켜 "서 있던 자리"를 못 쓰게 하는 설계가 빈 자리였다). 공중 직격·퓨즈 공중 폭발은 불 없음.
	# 물리 콜백 안이라 노드 추가는 부모에 deferred(known_issues "flushing 중 동기 스폰 금지"). FirePatch는 콜리전 없음.
	# 발판이나 지면에 떨어졌으면 파고든 만큼 윗면으로 올려놓고 터뜨린다.
	var way: Vector2 = velocity.normalized()
	var hit_player: bool = body.is_in_group("player")
	var top: float = NAN if hit_player else Fx.floor_near(get_parent(), global_position, velocity)
	if is_finite(top):
		global_position.y = top
	if leaves_fire:
		var fire_pos: Vector2 = global_position
		var leave: bool = true
		if hit_player:
			leave = body is CharacterBody2D and (body as CharacterBody2D).is_on_floor()
			if leave:
				fire_pos.y = (body as Node2D).global_position.y
		elif not is_finite(top):
			# 벽의 옆면에 부딪혔다. 불은 허공에 붙지 못하므로 벽 앞으로 물러나 바로 밑의 바닥으로 떨어뜨리고, 바닥이 멀면 남기지 않는다.
			fire_pos -= way * 16.0
			var drop: float = Fx.ground_below(get_parent(), fire_pos, WALL_DROP)
			leave = drop <= WALL_DROP
			fire_pos.y += drop
		var parent: Node = get_parent()
		if leave and parent != null:
			var fp := FirePatch.new()
			fp.setup(fire_pos, FirePatch.W)
			parent.add_child.call_deferred(fp)
			if fire_cb.is_valid():
				fire_cb.call_deferred(fire_pos)
	_explode()

func _explode() -> void:
	exploded = true
	SfxPlayer.play_at("bomb_explode", global_position)
	var covered: bool = false
	for n in get_tree().get_nodes_in_group("player"):
		if not (n is Node2D):
			continue
		var p := n as Node2D
		if p.global_position.distance_to(global_position) <= RADIUS:
			covered = true
			if p.has_method("take_hit"):
				p.take_hit(DAMAGE, true, "보스의 폭탄" if owner_kind == "boss" else "드론")
	emit_signal("bomb_exploded", global_position, owner_kind, covered)
	Fx.explosion(get_parent(), global_position, RADIUS)
	queue_free()
