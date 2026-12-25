class_name CutGate
extends Node2D

# 하역장과 시설 사이의 문. 위로 말려 올라간다. VEIL 이 열거나, 문 뒤의 경비가 연다.

const THICK: float = 26.0
const TOP: float = 150.0                 # 다 열렸을 때 문짝의 아래
const LIFT: float = 0.55                 # 다 열리는 시간

var stage: CutStage = null
var open_k: float = 0.0                  # 열린 정도(0~1)
var opening: bool = false
var _wall: StaticBody2D = null

func setup(s: CutStage, at: float) -> void:
	stage = s
	position = Vector2(at, 0.0)
	z_index = -1
	_wall = StaticBody2D.new()
	_wall.collision_layer = 1
	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(THICK, 1400.0)
	col.shape = box
	_wall.add_child(col)
	_wall.position = Vector2(0.0, ground() - 700.0)
	add_child(_wall)

func ground() -> float:
	return stage.host.GROUND_Y

func lift() -> void:
	if opening:
		return
	opening = true
	SfxPlayer.play_at("hatch_open", Vector2(global_position.x, ground() - 80.0), 2.0, 0.85)
	Fx.land_dust(stage.host, Vector2(global_position.x, ground()), 0.8)

func _physics_process(delta: float) -> void:
	if not opening or open_k >= 1.0:
		return
	open_k = minf(open_k + delta / LIFT, 1.0)
	_wall.position.y = ground() - 700.0 - smoothstep(0.0, 1.0, open_k) * (ground() - TOP)
	queue_redraw()

func _draw() -> void:
	var up: float = smoothstep(0.0, 1.0, open_k) * (ground() - TOP)
	var h: float = 21.0
	var y: float = ground() - up - h
	while y > -120.0:
		draw_rect(Rect2(-THICK * 0.5, y, THICK, h - 2.0), Color(0.25, 0.265, 0.30))
		draw_rect(Rect2(-THICK * 0.5, y, THICK, 2.0), Color(0.42, 0.44, 0.50))
		y -= h
	draw_rect(Rect2(-THICK * 0.5, ground() - up - 5.0, THICK, 5.0), Color(0.78, 0.62, 0.22))
