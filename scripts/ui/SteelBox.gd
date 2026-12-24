class_name SteelBox
extends StyleBox

# 구운 강철판과 누름쇠를 입힌 바탕. 그림은 tools/bake/ui.py 가 3D 로 지어 굽고, 자리표는 SteelSheet.gd 에 있다.
# 아홉 조각으로 나누어 귀퉁이와 볼트는 제 크기로 두고 변과 가운데는 되풀이해 늘인다. 그늘과 등의 번짐은 네모 바깥으로 넘쳐 그린다.
# 그림에는 화면의 한 픽셀이 점 두 개로 담겨 있다. 엔진에 그림의 크기를 반으로 알려 주어 귀퉁이가 제 크기로 놓이게 한다.

const SHEET: String = "res://assets/ui/steel.webp"
const FLAT: Dictionary = {"plate": 14.0, "slab": 9.0}     # 가장자리에서 이만큼 들어가면 평평한 면이다

static var _sheet: ImageTexture = null

var piece: String = "plate"
var tint: Color = Color.WHITE
var bleed: float = 0.0                   # 양옆으로 넘쳐 그리는 폭. 자리의 크기는 바뀌지 않는다
var wash: Color = Color.TRANSPARENT      # 바로 위에 등이 있는 자리라면 그 빛. 판의 윗변에만 닿고 글이 놓이는 데까지는 내려오지 않는다

# sink 는 누름쇠가 들어간 만큼 글도 함께 내려가는 거리다.
static func of(name_: String, pad_x: float = 0.0, pad_y: float = 0.0, sink: float = 0.0) -> SteelBox:
	var b := SteelBox.new()
	b.piece = name_
	b.content_margin_left = pad_x
	b.content_margin_right = pad_x
	b.content_margin_top = pad_y + sink
	b.content_margin_bottom = pad_y - sink
	return b

# 크기가 정해진 조각(손잡이, 등, 마우스)을 가운데 맞춰 찍는다. flip 의 값이 음수인 쪽은 뒤집는다.
static func stamp(ci: CanvasItem, name_: String, mid: Vector2, tone: Color = Color.WHITE, k: float = 1.0, flip: Vector2 = Vector2.ONE) -> void:
	var src: Rect2 = SteelSheet.AT[name_][0]
	var s: Vector2 = src.size / SteelSheet.DOTS * k
	ci.draw_texture_rect_region(sheet(), Rect2(mid - s * 0.5, s * flip), Rect2(src.position / SteelSheet.DOTS, src.size / SteelSheet.DOTS), tone)

# 막대의 손잡이처럼 그림을 통째로 받는 자리에 준다.
static func icon(name_: String) -> Texture2D:
	var src: Rect2 = SteelSheet.AT[name_][0]
	var t := AtlasTexture.new()
	t.atlas = sheet()
	t.region = Rect2(src.position / SteelSheet.DOTS, src.size / SteelSheet.DOTS)
	return t

static func sheet() -> ImageTexture:
	if _sheet == null:
		var img: Image = load(SHEET) as Image
		_sheet = ImageTexture.create_from_image(img)
		_sheet.set_size_override(Vector2i(Vector2(img.get_size()) / SteelSheet.DOTS))
	return _sheet

func _draw(to: RID, at: Rect2) -> void:
	var rect: Rect2 = at.grow_individual(bleed, 0.0, bleed, 0.0)
	var e: Array = SteelSheet.AT[piece]
	var src: Rect2 = e[0]
	var out: float = e[1]
	var edge := Vector2.ONE * (out + float(e[2]))
	RenderingServer.canvas_item_add_nine_patch(to, rect.grow(out), Rect2(src.position / SteelSheet.DOTS, src.size / SteelSheet.DOTS), sheet().get_rid(),
		edge, edge, RenderingServer.NINE_PATCH_TILE_FIT, RenderingServer.NINE_PATCH_TILE_FIT, true, tint)
	if not FLAT.has(piece):
		return
	if wash.a > 0.0:
		var top := Rect2(rect.position + Vector2(3.0, -2.0), Vector2(rect.size.x - 6.0, 22.0))
		RenderingServer.canvas_item_add_polygon(to, PackedVector2Array([top.position, Vector2(top.end.x, top.position.y), top.end, Vector2(top.position.x, top.end.y)]),
			PackedColorArray([wash, wash, Color(wash, 0.0), Color(wash, 0.0)]))
	# 왼쪽 위의 등에서 멀어질수록 판이 조금씩 어두워진다. 큰 판이 단색으로 칠한 네모로 보이지 않게 하는 것이고, 밝기 차이는 L 1.2 안이다
	var r: Rect2 = rect.grow(-float(FLAT[piece]))
	RenderingServer.canvas_item_add_polygon(to, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([Color(1, 1, 1, 0.009), Color(1, 1, 1, 0.0), Color(0, 0, 0, 0.030), Color(0, 0, 0, 0.004)]))
