class_name CutPole
extends Node2D

# 천장에서 내려온 신호기의 기둥. 아래 끝에 접속함이 달려 있다. 함이 뜯기면 그것을 붙들고 있던 아래 토막도 함께 떨어져서,
# 열차의 지붕에 탄 요원이 지나갈 자리가 빈다.

const HALF: float = 6.0
const KEEP: float = 44.0                 # 함의 자리에서 이만큼 위까지는 남는다

var box: CutBox = null
var cable: CutCable = null
var lamp: float = 0.0                    # 등. 0 꺼짐, 1 보라(옛 VEIL 이 부른다), 2 하늘빛(VEIL 이 부른다)
var _light: Node2D = null

# x 는 기둥의 자리, box_y 는 접속함의 가운데, ceiling 은 케이블이 지나는 높이, far 는 케이블이 오는 쪽의 끝이다.
static func of(s: CutStage, x: float, box_y: float, ceiling: float, far: float) -> CutPole:
	var p := CutPole.new()
	p.position = Vector2(x, 0.0)
	p.z_index = -1
	p.cable = CutCable.of([Vector2(far, ceiling), Vector2(x + 30.0, ceiling), Vector2(x + 13.0, ceiling + 16.0), Vector2(x + 13.0, box_y - 70.0), Vector2(x + 4.0, box_y - CutBox.SIZE.y * 0.5)], 3)
	p.cable.z_index = -2
	s.host.add_child(p.cable)
	p.box = CutBox.of(Vector2(x, box_y))
	s.host.add_child(p.box)
	s.add_box(p.box)
	s.host.add_child(p)
	p.box.cut.connect(p.queue_redraw)
	return p

func _ready() -> void:
	_light = Fx.canvas(self, _draw_light, 1)

func _process(_delta: float) -> void:
	_light.queue_redraw()

func _draw() -> void:
	var low: float = box.home.y - (KEEP if box.done else 0.0)
	draw_rect(Rect2(-HALF, -140.0, HALF * 2.0, low + 140.0), Color(0.13, 0.14, 0.165))
	draw_rect(Rect2(-HALF, -140.0, 2.0, low + 140.0), Color(0.30, 0.32, 0.37))
	draw_rect(Rect2(-17.0, box.home.y - 118.0, 34.0, 52.0), Color(0.17, 0.18, 0.21))
	draw_rect(Rect2(-17.0, box.home.y - 118.0, 34.0, 52.0), Color(0.34, 0.36, 0.41), false, 2.0)

func _draw_light(ci: Node2D) -> void:
	if lamp <= 0.0:
		return
	var c: Color = CutCable.CYAN if lamp > 1.5 else CutCable.VIOLET
	var at := Vector2(0.0, box.home.y - 92.0)
	Fx.shape(ci, FxRecipes.K_GLOW, at, Vector2(58.0, 58.0), Color(c.r, c.g, c.b, 0.8))
	Fx.shape(ci, FxRecipes.K_CORE, at, Vector2(11.0, 11.0), Color(c.r, c.g, c.b, 1.0))
