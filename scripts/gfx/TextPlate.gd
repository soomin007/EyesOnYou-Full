class_name TextPlate
extends Node2D

# 배경 메시 사이에 끼워 넣는 글자판. 글자를 삼각형으로 만들지 않고 글꼴 그림으로 그려 작은 글씨도 획이 깨지지 않는다.
# (GL Compatibility 는 2D 다중 표본을 하지 않아서 1px 보다 가는 획을 삼각형으로 그리면 군데군데 사라진다)
# 직접 만들지 말고 MeshPainter.text() 를 쓴다.
#
# 한 줄 = [변환, 자리(기준선), 글, 크기, 색, 글꼴]
var rows: Array = []

func _draw() -> void:
	for e in rows:
		var row: Array = e
		var font: Font = row[5]
		var xf: Transform2D = row[0]
		draw_set_transform_matrix(xf)
		draw_string(font, row[1], str(row[2]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(row[3]), row[4])
