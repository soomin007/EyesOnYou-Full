class_name CutPole
extends Node2D

# 천장에서 내려온 신호기의 기둥. 아래 끝에 배전함이 달려 있다. 덮개가 떨어진 함은 사람의 뒤로 물러나므로 열차의 지붕에 탄 요원이 그 앞을 지나간다.

const HALF: float = 6.0
const KEEP: float = 44.0                 # 함의 자리에서 이만큼 위까지는 남는다
const ROOF: float = -120.0               # 그림의 기둥이 박힌 천장. 천장이 다른 자리에서는 of 에 적어 준다
const HEAD: float = -92.0                # 배전함의 가운데에서 신호등까지. 땅에서 올라온 기둥은 신호등의 뒤에서 끝난다. 그 아래에서 끝나면 신호등이 허공에 뜬다
const BACK: int = -2                     # 기둥은 장치(층 -1)의 이만큼 뒤에 그린다. 케이블(-2)과 덮개가 열린 배전함(-1)이 기둥 앞에 온다.
                                         # 같은 층에 두었을 때는 나중에 세운 기둥이 열린 배전함의 앞을 가로질렀다(2026-12-31 사용자 지적)

var box: CutBox = null
var cable: CutCable = null
var lamp: float = 0.0                    # 등. 0 꺼짐, 1 보라(옛 VEIL 이 부른다), 2 하늘빛(VEIL 이 부른다)
var roof: float = ROOF
var _light: Node2D = null
var _head: MeshInstance2D = null         # 구운 신호 머리. 없으면 네모로 그린다
var _head_lit: int = -1

# x 는 기둥의 자리, box_y 는 배전함의 가운데, ceiling 은 케이블이 지나는 높이, far 는 케이블이 오는 쪽의 끝이다. top 은 기둥이 박힌 천장이다.
static func of(s: CutStage, x: float, box_y: float, ceiling: float, far: float, top: float = ROOF) -> CutPole:
	var p := CutPole.new()
	p.roof = top
	p.position = Vector2(x, 0.0)
	p.z_index = -1
	p.cable = CutCable.of([Vector2(far, ceiling), Vector2(x + 30.0, ceiling), Vector2(x + 13.0, ceiling + 16.0), Vector2(x + 13.0, box_y - 70.0), Vector2(x + 4.0, box_y - CutBox.SIZE.y * 0.5)], 3)
	p.cable.z_index = -2
	p.cable.poles = [x]
	s.host.add_child(p.cable)
	p.box = CutBox.of(Vector2(x, box_y))
	p.box.plugs = [4.0]
	s.host.add_child(p.box)
	s.add_box(p.box)
	s.host.add_child(p)
	p.box.cut.connect(p.queue_redraw)
	return p

# 지난 일이 이미 끝난 신호기로 둔다. taken 이면 VEIL 이 이어받아 하늘빛이 켜져 있고, 아니면 함과 케이블이 걷힌 채 꺼져 있다.
func quit(taken: bool) -> void:
	if taken:
		box.already()
		cable.paint(CutCable.CYAN)
		lamp = 2.0
		return
	box.done = true
	box.collision_layer = 0
	box.visible = false
	cable.free()

func _ready() -> void:
	if BakedDevice.here(CutBox.PAGE):
		post(BakedDevice.new(), box.home.y - KEEP, roof).commit(self, BACK, "Post")
		_head = BakedDevice.blank(self, 0, "Head")
	_light = Fx.canvas(self, _draw_light, 1)

# 천장(top)에서 low 까지 내려온 기둥과 두 끝의 받침. 기둥이 노드의 x 에 있다. 포탑과 VEIL 의 배전함도 같은 기둥을 쓴다.
static func post(b: BakedDevice, low: float, top: float = ROOF, x: float = 0.0) -> BakedDevice:
	if low - top < 16.0:                                             # 천장에 바짝 붙은 함. 함을 붙든 쇠띠가 천장의 받침에 바로 닿는다
		return b.part("pole_end", Vector2(x, top), {"turn": PI})
	var edge: float = 10.0 if low - top > 44.0 else 3.0              # 짧은 기둥은 두 받침이 가까워 그 사이가 들여다보인다
	return b.column("pole", Vector2(x, top + edge), low - top - edge * 2.0).part("pole_end", Vector2(x, low)).part("pole_end", Vector2(x, top), {"turn": PI})

func _process(_delta: float) -> void:
	_light.queue_redraw()
	var lit: int = 0 if lamp <= 0.0 else (2 if lamp > 1.5 else 1)
	if _head != null and lit != _head_lit:
		_head_lit = lit
		var own: Color = [Color(0.05, 0.05, 0.06), CutCable.VIOLET, CutCable.CYAN][lit]
		BakedDevice.new().part("head", Vector2(0.0, box.home.y - 92.0), {"own": own}).into(_head)

func _draw() -> void:
	if _head != null:
		return
	var low: float = box.home.y - (KEEP if box.done and not box.taken else 0.0)
	draw_rect(Rect2(-HALF, -140.0, HALF * 2.0, low + 140.0), Color(0.13, 0.14, 0.165))
	draw_rect(Rect2(-HALF, -140.0, 2.0, low + 140.0), Color(0.30, 0.32, 0.37))
	draw_rect(Rect2(-17.0, box.home.y - 118.0, 34.0, 52.0), Color(0.17, 0.18, 0.21))
	draw_rect(Rect2(-17.0, box.home.y - 118.0, 34.0, 52.0), Color(0.34, 0.36, 0.41), false, 2.0)

func _draw_light(ci: Node2D) -> void:
	if lamp <= 0.0:
		return
	var c: Color = CutCable.CYAN if lamp > 1.5 else CutCable.VIOLET
	var at := Vector2(0.0, box.home.y - 92.0)
	Fx.shape(ci, FxRecipes.K_GLOW, at, Vector2(58.0, 58.0), Color(c.r, c.g, c.b, 0.8 if _head == null else 0.55))
	if _head == null:
		Fx.shape(ci, FxRecipes.K_CORE, at, Vector2(11.0, 11.0), Color(c.r, c.g, c.b, 1.0))
