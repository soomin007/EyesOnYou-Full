class_name UiStamp
extends RefCounted

# 한 장에 모아 둔 작은 그림(assets/ui/marks.webp)을 찍는다. 그림은 tools/bake/ui.py 가 만들고 자리표는 MarkSheet.gd 에 있다.
# 그림에는 화면의 한 픽셀이 점 두 개로 담겨 있다. 엔진에 그림의 크기를 반으로 알려 주어 제 크기로 놓이게 한다.

const SHEET: String = "res://assets/ui/marks.webp"

static var _sheet: ImageTexture = null

# 가운데를 mid 에 맞춰 찍는다. flip 의 값이 음수인 쪽은 뒤집는다.
static func put(ci: CanvasItem, name_: String, mid: Vector2, tone: Color = Color.WHITE, k: float = 1.0, flip: Vector2 = Vector2.ONE) -> void:
	var src: Rect2 = place(name_)
	var s: Vector2 = src.size * k
	ci.draw_texture_rect_region(sheet(), Rect2(mid - s * 0.5, s * flip), src, tone)

# 그림판에서의 자리(화면 픽셀).
static func place(name_: String) -> Rect2:
	var at: Rect2 = MarkSheet.AT[name_][0]
	return Rect2(at.position / MarkSheet.DOTS, at.size / MarkSheet.DOTS)

static func sheet() -> ImageTexture:
	if _sheet == null:
		var img: Image = load(SHEET) as Image
		_sheet = ImageTexture.create_from_image(img)
		_sheet.set_size_override(Vector2i(Vector2(img.get_size()) / MarkSheet.DOTS))
	return _sheet
