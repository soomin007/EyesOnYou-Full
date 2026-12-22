class_name UiBackdrop
extends Control

# 화면 뒤 그림의 틀. 그림은 1280x720 설계 좌표로 그리고, 화면 크기가 달라지면 틀이 통째로 늘이거나 줄여 덮는다.
# 폰에서는 메뉴 글씨만 1.4배로 커지므로(OrientationGuard) 그림은 그대로 두고 그 위 배치만 다시 잡으면 된다.
#
#   var bd := UiBackdrop.new()        # 화면 스크립트의 _ready 첫머리에서 add_child
#   var p := bd.layer()               # 설계 좌표로 그리는 MeshPainter
#   p.commit(bd.root, 0)
#   bd.refit.connect(_layout)         # 크기가 바뀔 때마다 배치를 다시 잡는다
#   버튼.position = bd.to_ui(Vector2(420, 300))

signal refit

const W: float = 1280.0
const H: float = 720.0

var root: Node2D = Node2D.new()
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _init(seed_value: int = 7) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	rng.seed = seed_value
	root.name = "Art"
	root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(root)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_fit)
	_fit()

func _fit() -> void:
	var s: float = zoom()
	root.scale = Vector2(s, s)
	root.position = (size - Vector2(W, H) * s) * 0.5
	refit.emit()

func zoom() -> float:
	return maxf(size.x / W, size.y / H) if size.x > 1.0 else 1.0

# 설계 좌표를 화면 배치 좌표로
func to_ui(p: Vector2) -> Vector2:
	return root.position + p * root.scale.x

func layer() -> MeshPainter:
	var p := MeshPainter.new()
	p.anchor = Vector2(W, H) * 0.5
	return p

# SkyKit 은 RoomCtx 를 받는다. 화면 한 장짜리 문맥을 만들어 준다.
func ctx() -> RoomCtx:
	var c := RoomCtx.new()
	c.w = W
	c.h = H
	c.gy = H
	c.rng = rng
	return c

# 글 뒤를 어둡게 누르는 그늘. 바탕 그림의 명암이 글에 섞이지 않게 한다. a 는 가운데 짙기.
static func shade(p: MeshPainter, x: float, y: float, w: float, h: float, left: float, right: float) -> void:
	p.rect_h(x, y, w, h, Color(UiKit.INK.r, UiKit.INK.g, UiKit.INK.b, left), Color(UiKit.INK.r, UiKit.INK.g, UiKit.INK.b, right))
