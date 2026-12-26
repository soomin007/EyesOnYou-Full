class_name Grenade
extends Area2D

# 플레이어 투척 폭발물(explosive 스킬). 포물선으로 날아가 벽/바닥/엄폐물/적에 닿거나 퓨즈가 다하면 폭발.
# 폭발 = 반경 내 적을 거리순 최대 max_hits체에 데미지(몰살 방지) + 폭발 그림(Fx.explosion). 파라미터(반경/데미지/
# 최대타수)는 Player가 스킬 티어로 세팅한다. 중력은 Player와 동일해 조준 궤도 미리보기와 실제 비행이 일치.
#
# 엄폐 게임플레이의 핵심 도구: 총알은 엄폐물에 막히지만 수류탄은 포물선으로 넘겨 숨은 채 먼 적을 친다.

const GRAVITY: float = 1400.0   # Player.GRAVITY와 동일 · 미리보기 궤도와 실제 비행 일치
const FUSE: float = 2.5         # 아무것도 안 맞아도 이 시간 뒤 폭발

var velocity: Vector2 = Vector2.ZERO
var radius: float = 180.0
var damage: int = 2
var max_hits: int = 3
var _fuse: float = FUSE
var _dead: bool = false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 4  # 벽/발판/엄폐물/바닥 + 적
	body_entered.connect(_on_body_entered)
	z_index = 2
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 6.0
	col.shape = shape
	add_child(col)
	material = Fx.material()

# 외형: 어두운 쇠구슬에 요원의 탄과 같은 노란 불빛 띠. 적의 유탄(EnemyGrenade)은 붉은 주황이다. 퓨즈가 탈수록 불빛이 빨라지고, 날아온 쪽으로 옅은 꼬리가 남는다.
func _draw() -> void:
	var speed: float = velocity.length()
	if speed > 60.0:
		draw_set_transform(Vector2.ZERO, velocity.angle() - rotation, Vector2.ONE)
		var reach: float = clampf(speed * 0.045, 10.0, 34.0)
		Fx.shape(self, FxRecipes.K_STREAK, Vector2(-reach, 0.0), Vector2(reach, 4.5), Color(Fx.PLAYER_SHOT, 0.42))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var burnt: float = FUSE - _fuse
	var beat: float = 0.5 + 0.5 * sin(burnt * (8.0 + 2.0 * burnt))   # 터지기 직전에도 초당 2.9회를 넘지 않는다
	Fx.shape(self, FxRecipes.K_ORB, Vector2.ZERO, Vector2(20.0, 20.0), Fx.PLAYER_SHOT, beat)

func _physics_process(delta: float) -> void:
	if _dead:
		return
	velocity.y += GRAVITY * delta
	position += velocity * delta
	rotation += delta * 7.0
	queue_redraw()
	_fuse -= delta
	if _fuse <= 0.0:
		explode()

func _on_body_entered(_body: Node) -> void:
	if _dead:
		return
	# 벽/바닥/발판/엄폐물/적 어디든 닿으면 폭발 · 예측 궤도(raycast)와 일치시킴(발판 통과 제거).
	# (예전엔 원웨이 발판을 통과시켜 "궤도는 발판에서 끊기는데 실탄은 뚫고 감" 불일치가 있었음.)
	explode()

func explode() -> void:
	if _dead:
		return
	_dead = true
	var center: Vector2 = global_position
	SfxPlayer.play_at("bomb_explode", center)
	EnemySenses.make_noise(self, center, NightRules.HEAR_SHOT if NightRules.on else EnemySenses.HEAR_BLAST)
	if NightRules.on:
		NightRules.stage.on_blast(center)
	# 반경 내 적을 거리순 최대 max_hits체 (몰살 방지). AoE라 방패 방향 무시(1인자 take_damage).
	# "enemy" 그룹 + "boss_hittable" 그룹(14-1 거짓 VEIL 등 그룹 밖 보스체) · 폭발이 보스를
	# 아예 못 때리던 버그(사용자 보고 2026-08-12) 수정.
	var in_range: Array = []
	for n in get_tree().get_nodes_in_group("enemy") + get_tree().get_nodes_in_group("boss_hittable"):
		if not (n is Node2D):
			continue
		var e := n as Node2D
		var d: float = e.global_position.distance_to(center)
		if d <= radius and e.has_method("take_damage"):
			in_range.append({"e": e, "d": d})
	in_range.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["d"]) < float(b["d"]))
	var hits: int = 0
	for item in in_range:
		if hits >= max_hits:
			break
		var it: Dictionary = item
		var e2: Node2D = it["e"]
		e2.take_damage(damage)
		if not e2.is_in_group("night_lamp"):      # 함께 깨진 등은 세지 않는다
			hits += 1
	Fx.explosion(get_parent(), Fx.touch_point(get_parent(), center, velocity), radius)   # 판정은 그대로 두고 그림만 겉면에 놓는다
	queue_free()
