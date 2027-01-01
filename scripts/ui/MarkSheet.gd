class_name MarkSheet
extends RefCounted

# tools/bake/ui.py 가 적는다. 손으로 고치지 않는다.
# 이름 -> [그림판에서의 네모(점), 바깥 여백(화면 픽셀)]
const DOTS: float = 2.0
const AT: Dictionary = {
	"stage": [Rect2(0, 0, 840, 316), 0.0],
	"target": [Rect2(0, 320, 96, 216), 8.0],
	"veil": [Rect2(236, 320, 52, 52), 2.0],
	"prior": [Rect2(292, 320, 52, 52), 2.0],
	"bracket": [Rect2(100, 320, 64, 64), 8.0],
	"bracket_cut": [Rect2(168, 320, 64, 64), 8.0],
}
