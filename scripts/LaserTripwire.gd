class_name LaserTripwire
extends Node2D

# 레이저 탐지선 · 플레이어가 가로지르면 같은 trigger_id의 포탑(BulletTrap, triggered 모드)을
# 일제히 발사시킨다. 자신은 총알을 쏘지 않는 순수 탐지기(침투물 분위기의 레이저 detector).
# 포탑과 분리 배치 · 탐지선을 밟으면 "다른 곳"의 포탑들이 불을 뿜는다.

const COL_LASER: Color = Color(1.0, 0.28, 0.24)
const COL_ALARM: Color = Color(1.0, 0.5, 0.2)

var direction: Vector2 = Vector2.DOWN   # 빔이 뻗는 방향
var length: float = 240.0
var trigger_id: String = ""
var cooldown: float = 2.2
var _cd: float = 0.0
var _flash: float = 0.0
var _player: Node2D = null

func setup(dir: Vector2, len: float, tid: String, cd: float = 2.2) -> void:
	direction = dir.normalized()
	length = maxf(40.0, len)
	trigger_id = tid
	cooldown = maxf(0.5, cd)

func _ready() -> void:
	add_to_group("laser_tripwire")
	z_index = 2
	material = Fx.material()

func _get_player() -> Node2D:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	return _player

var _age: float = 0.0

func _process(delta: float) -> void:
	_age += delta
	if _flash > 0.0:
		_flash -= delta
	if _cd > 0.0:
		_cd -= delta
	elif _crossed():
		_trip()
	queue_redraw()

func _crossed() -> bool:
	var p := _get_player()
	if p == null:
		return false
	var rel: Vector2 = p.global_position - global_position
	var along: float = rel.dot(direction)
	var perp: float = absf(rel.dot(Vector2(-direction.y, direction.x)))
	return along >= 0.0 and along <= length and perp <= 16.0

func _trip() -> void:
	_cd = cooldown
	_flash = 0.45
	for t in get_tree().get_nodes_in_group("bullet_trap"):
		if t is BulletTrap and (t as BulletTrap).trigger_id == trigger_id:
			(t as BulletTrap).trigger_fire()

# 가는 빛줄기와 양 끝 발광점. 발동하면 주황으로 부풀었다가 가라앉고, 식는 동안에는 꺼진 듯 흐리다.
func _draw() -> void:
	var hot: float = clampf(_flash / 0.45, 0.0, 1.0)
	var a: float = 0.56
	if hot > 0.0:
		a = 0.56 + 0.44 * hot
	elif _cd > 0.0:
		a = 0.18
	var c: Color = COL_LASER.lerp(COL_ALARM, 1.0 if hot > 0.0 else 0.0)
	var col := Color(c.r, c.g, c.b, a)
	var endp: Vector2 = direction * length
	Fx.thread(self, Vector2.ZERO, endp, 6.0 + 9.0 * hot, col, 1.0 + 1.6 * hot)
	for at in [Vector2.ZERO, endp]:
		var p: Vector2 = at
		Fx.shape(self, FxRecipes.K_GLOW, p, Vector2.ONE * (17.0 + 16.0 * hot), Color(c.r, c.g, c.b, 0.85 * a))
		Fx.shape(self, FxRecipes.K_CORE, p, Vector2.ONE * (3.2 + 1.8 * hot), col)
	# 줄을 따라 천천히 오가는 먼지 반짝임. 켜져 있는 빛이라는 것이 멈춘 화면에서도 읽힌다.
	if _cd <= 0.0:
		for i in 2:
			var f: float = 0.5 - 0.5 * cos(_age * 0.7 + float(i) * 2.6)
			draw_set_transform(endp * f, direction.angle(), Vector2.ONE)
			Fx.shape(self, FxRecipes.K_GLOW, Vector2.ZERO, Vector2(20.0, 4.0), Color(1.0, 0.72, 0.64, 0.55))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
