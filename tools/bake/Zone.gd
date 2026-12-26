extends "res://tools/bake/Carve.gd"

# 바닥에 그은 노란 선. 지켜야 하는 구역을 두른다(DeviceBaked.zone_paint). 위에서 본 면만 찍고, 게임이 그 면을 제 깊이의 바닥에 눕힌다.
# 노랑과 검정의 빗금은 움직이는 문과 바닥의 표시라 쓰지 않는다. 색도 그쪽(SAFETY)보다 바랜 길바닥 칠이다.

const LINE := Color(0.72, 0.47, 0.085)

# 길이로 되풀이되는 한 토막. 양 끝은 이어지는 자리라 몸을 조각 밖까지 짓는다
func line(at: Vector3) -> void:
	org = at
	turn = facing("top")
	var h: Vector2 = DeviceBaked.ZONE_LINE * 0.5
	_put(Kit.S.BOX, Vector3(0.0, 1.0, 0.0), Vector3(h.x + 30.0, 1.0, h.y), Kit.M.PAINT, {"tint": LINE, "wear": 0.34, "r": 0.5, "b": Vector4(0.9, 0.0, 0.30, 0.0), "seed": 1050, "takes": true})
	# 발길과 바퀴에 닳은 자리
	for e in [[-41.0, 1.6, 15.0, 2.2, 0.42], [-8.0, -2.6, 11.0, 1.7, 0.34], [26.0, 2.2, 19.0, 2.4, 0.46], [48.0, -1.4, 8.0, 1.6, 0.30]]:
		k.mark(Kit.K.SCUFF, _to(Vector3(float(e[0]), 0.0, float(e[1]))), Vector2(float(e[2]), float(e[3])), Kit.F.WALL, DARK, float(e[4]))

static func rows() -> Array:
	return [face("plant", "zone_line", "line", [HERE], DeviceBaked.ZONE_LINE.x, DeviceBaked.ZONE_LINE.y, {"make": "zone", "dots": 2.0, "dark": 1.0})]
