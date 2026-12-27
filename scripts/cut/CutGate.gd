class_name CutGate
extends Node2D

# 위로 말려 올라가는 문. 두 곳에 있다.
# 하역장과 시설 사이의 문은 VEIL 이 열거나 문 뒤의 경비가 연다. 선로의 문은 열차가 지날 때만 열렸다가 닫힌다(CutLine._mind_portal).

const THICK: float = 26.0
const TOP: float = 150.0                 # 다 열렸을 때 문짝의 아래
const LIFT: float = 0.55                 # 다 열리는 시간
const FALL: float = 0.40                 # 다 닫히는 시간
const PAGE: String = "barrier"           # 구운 그림이 든 판
const FACES: Dictionary = {"front": "roll_front", "left": "roll_side", "right": "roll_side"}
const LEAF: Vector3 = Vector3(THICK, 270.0, 100.0)      # 그림의 문짝. 높이는 TOP 에서 바닥까지다
const MID_Z: float = -6.0                # 문짝의 가운데가 요원보다 뒤에 있는 만큼. 앞 끝은 44 앞에 있다

var stage: CutStage = null
var open_k: float = 0.0                  # 열린 정도(0~1)
var opening: bool = false
var _wall: StaticBody2D = null
var _leaf: MeshInstance2D = null         # 구운 문짝. 없으면 네모로 그린다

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
	if BakedDevice.here(PAGE):
		_leaf = BakedDevice.blank(self, 0, "Leaf")
		_hang()

func ground() -> float:
	return stage.host.GROUND_Y

# 처음부터 열려 있는 문.
func stand_open() -> void:
	opening = true
	open_k = 1.0
	_wall.position.y = ground() - 700.0 - (ground() - TOP)
	if _leaf != null:
		_hang()

func lift() -> void:
	if opening:
		return
	opening = true
	SfxPlayer.play_at("gate_up", Vector2(global_position.x, ground() - 80.0))
	Fx.land_dust(stage.host, Vector2(global_position.x, ground()), 0.8)

func shut() -> void:
	if not opening:
		return
	opening = false
	SfxPlayer.play_at("gate_down", Vector2(global_position.x, ground() - 80.0))

func _physics_process(delta: float) -> void:
	var to: float = 1.0 if opening else 0.0
	if open_k == to:
		return
	open_k = move_toward(open_k, to, delta / (LIFT if opening else FALL))
	if open_k == 0.0:                        # 바닥에 닿았다
		SfxPlayer.play_at("gate_land", Vector2(global_position.x, ground()))
		Fx.land_dust(stage.host, Vector2(global_position.x, ground()), 1.0)
	_wall.position.y = ground() - 700.0 - smoothstep(0.0, 1.0, open_k) * (ground() - TOP)
	if _leaf != null:
		_hang()
	else:
		queue_redraw()

# 문짝을 열린 만큼 올려 다시 놓는다. 상인방의 밑면(TOP)보다 위로 올라간 부분은 그리지 않는다.
func _hang() -> void:
	var up: float = smoothstep(0.0, 1.0, open_k) * (ground() - TOP)
	var mid := Vector3(0.0, ground() - LEAF.y * 0.5 - up, MID_Z)
	BakedDevice.new().block(FACES, Transform3D(Basis.IDENTITY, mid), LEAF, {"hide": up, "cut": Vector2i(3, 8)}).into(_leaf)

func _draw() -> void:
	if _leaf != null:
		return
	var up: float = smoothstep(0.0, 1.0, open_k) * (ground() - TOP)
	var h: float = 21.0
	var y: float = ground() - up - h
	while y > -120.0:
		draw_rect(Rect2(-THICK * 0.5, y, THICK, h - 2.0), Color(0.25, 0.265, 0.30))
		draw_rect(Rect2(-THICK * 0.5, y, THICK, 2.0), Color(0.42, 0.44, 0.50))
		y -= h
	draw_rect(Rect2(-THICK * 0.5, ground() - up - 5.0, THICK, 5.0), Color(0.78, 0.62, 0.22))
