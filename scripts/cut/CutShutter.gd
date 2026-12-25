class_name CutShutter
extends Node2D

# 선로 끝을 막은 셔터. 시설 안으로 들어가는 길이다. 열차가 달려와 뚫는다.

const TOP: float = 120.0                 # 문틀의 아래. 지붕에서 뛰어도 머리가 닿지 않는다
const THICK: float = 30.0
const PANELS: int = 9
const FLAT: float = 9.0                  # 누운 판의 두께

var stage: CutLine = null
var gone: bool = false
var _wall: StaticBody2D = null
var _bits: Array = []                    # 날아가는 판 [자리, 빠르기, 각, 도는 빠르기, 크기]

# broken 이면 이미 뚫린 셔터다. 판들이 하역장 바닥에 누워 있다.
func setup(s: CutLine, at: float, broken: bool = false) -> void:
	stage = s
	position = Vector2(at, 0.0)
	z_index = -1
	if broken:
		gone = true
		for i in 4:
			var x: float = [612.0, 905.0, 968.0, 1090.0][i]
			_bits.append([Vector2(x, floor_at(x) - FLAT * 0.5), Vector2.ZERO, 0.0, 0.0, Vector2(96.0 - 9.0 * float(i), FLAT)])
		return
	_wall = StaticBody2D.new()
	_wall.collision_layer = 1
	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(THICK, 1400.0)
	col.shape = box
	_wall.add_child(col)
	_wall.position = Vector2(0.0, s.host.GROUND_Y - 700.0)
	add_child(_wall)

func tall() -> float:
	return stage.host.GROUND_Y - TOP

func burst(v: float) -> void:
	gone = true
	_wall.queue_free()
	z_index = 7
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var h: float = tall() / float(PANELS)
	for i in PANELS:
		var y: float = TOP + h * (float(i) + 0.5)
		_bits.append([Vector2(0.0, y), Vector2(v * rng.randf_range(1.05, 1.9), rng.randf_range(-520.0, -60.0)), 0.0, rng.randf_range(-9.0, 9.0), Vector2(rng.randf_range(70.0, 130.0), h * 0.92)])
	for y: float in [ground() - 70.0, ground() - 210.0]:
		Fx.explosion(stage.host, Vector2(global_position.x + 10.0, y), 130.0, Color(1.0, 0.86, 0.70))
	Fx.shards(stage.host, Vector2(global_position.x, ground() - 150.0), Color(0.55, 0.57, 0.62), 2.2, 150.0)
	Fx.spark_shower(stage.host, Vector2(global_position.x, ground() - 120.0), 3.0)
	Fx.smoke_pop(stage.host, Vector2(global_position.x, ground() - 40.0), 2.4, Color(0.34, 0.33, 0.34), ground())
	FxLight.flash(Vector2(global_position.x, ground() - 140.0), Color(1.0, 0.82, 0.58), 5.0, 900.0, 0.8, 90.0, 4.0)
	SfxPlayer.play("bomb_explode", 3.0, 0.8)
	SfxPlayer.play("lamp_break", 2.0, 0.6)
	stage.quake(18.0, 0.7)
	stage.freeze(0.10, 0.32, 0.50)

func ground() -> float:
	return stage.host.GROUND_Y

# 셔터에서 x 만큼 떨어진 자리의 바닥. 하역 승강장 위에서는 그 윗면이다.
func floor_at(x: float) -> float:
	var at: float = global_position.x + x
	return CutLine.DOCK_TOP if at > CutLine.DOCK and at < CutLine.DOCK_END else ground()

func _physics_process(delta: float) -> void:
	if not gone:
		return
	for b: Array in _bits:
		var vel: Vector2 = b[1]
		vel.y += 1500.0 * delta
		var at: Vector2 = b[0]
		var low: float = floor_at(at.x)
		at += vel * delta
		if floor_at(at.x) < low and at.y > floor_at(at.x) + 6.0:      # 승강장의 옆면에 부딪힌다
			at.x -= vel.x * delta
			vel.x *= -0.25
		low = floor_at(at.x) - FLAT * 0.5
		if at.y > low:
			at.y = low
			vel = Vector2(vel.x * 0.55, -absf(vel.y) * 0.28)
			b[3] = float(b[3]) * 0.4
			if absf(vel.x) < 40.0:
				vel.x = 0.0
		if at.y > low - 26.0 and absf(vel.y) < 160.0:      # 다 떨어진 판은 넘어져 눕는다. 요원이 밟고 지나갈 만큼 얇아진다
			var s: Vector2 = b[4]
			b[4] = Vector2(s.x, move_toward(s.y, FLAT, 130.0 * delta))
			b[3] = 0.0
			b[2] = lerp_angle(float(b[2]), roundf(float(b[2]) / PI) * PI, 1.0 - exp(-11.0 * delta))
		b[0] = at
		b[1] = vel
		b[2] = float(b[2]) + float(b[3]) * delta
	queue_redraw()

func _draw() -> void:
	if not gone:
		var h: float = tall() / 14.0
		for i in 14:
			draw_rect(Rect2(-THICK * 0.5, TOP + h * float(i), THICK, h - 2.0), Color(0.27, 0.285, 0.32))
			draw_rect(Rect2(-THICK * 0.5, TOP + h * float(i), THICK, 2.0), Color(0.44, 0.46, 0.52))
		return
	for b: Array in _bits:
		draw_set_transform(b[0], float(b[2]))
		var s: Vector2 = b[4]
		draw_rect(Rect2(-s * 0.5, s), Color(0.27, 0.285, 0.32))
		draw_rect(Rect2(-s * 0.5, Vector2(s.x, 2.0)), Color(0.50, 0.52, 0.58))
	draw_set_transform(Vector2.ZERO)
