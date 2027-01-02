class_name SwingTrail
extends Node2D

# 휘두른 개머리가 지나간 자리. 치는 동작은 몇 프레임 만에 끝나서, 자세만으로는 눈여겨보는 사람만 알아본다
# (2026-12-31 사용자 "근접 공격 모션이 지금은 너무 디테일을 챙겨보는 사람만 겨우 알아볼 수 있는 수준"). 칼로 치는 게임들이 칼끝이 지나간 길을 잠깐 남기는 것과 같은 방법이다.
# 길은 그리는 쪽이 정하지 않는다. 실제로 그려진 손과 개머리 끝의 자리를 프레임마다 받아 그 사이를 띠로 잇는다. 그래서 동작과 어긋나지 않는다.

# 머리 위로 든 개머리가 앞에 닿기까지 걸리는 시간. 그림(GuardRig)과 판정(EnemyStrike)이 같은 값을 읽는다.
# 그림이 판정을 이름으로 부르면 서로 물고 있는 스크립트가 서른 개 넘게 늘어나므로(tools/load_order.py) 둘 다 아는 여기에 둔다.
const LAND: float = 0.10
const LIFE: float = 0.17
const FINE: int = 4                  # 두 프레임 사이를 이만큼 나누어 둥글게 잇는다

var col := Color.WHITE
var _age := PackedFloat32Array()
var _in := PackedVector2Array()
var _out := PackedVector2Array()

# 몸의 그림에 붙인다. 몸과 함께 움직이고, 몸 앞에 그려진다.
static func on(rig: Node2D, tint: Color) -> SwingTrail:
	var t := SwingTrail.new()
	t.col = tint
	t.z_index = 1
	rig.add_child(t)
	return t

# 이번 프레임의 손과 개머리 끝(그림의 좌표).
func feed(hand: Vector2, end: Vector2) -> void:
	_age.append(0.0)
	_in.append(hand.lerp(end, 0.30))
	_out.append(end + (end - hand).normalized() * 2.0)

func step(dt: float) -> void:
	if _age.is_empty():
		return
	for i in _age.size():
		_age[i] += dt
	while not _age.is_empty() and _age[0] > LIFE:
		_age.remove_at(0)
		_in.remove_at(0)
		_out.remove_at(0)
	queue_redraw()

func clear() -> void:
	_age.clear()
	_in.clear()
	_out.clear()
	queue_redraw()

func _draw() -> void:
	var n: int = _age.size()
	if n < 2:
		return
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for i in n - 1:
		for j in FINE + (1 if i == n - 2 else 0):
			var k: float = float(j) / float(FINE)
			var a: float = clampf(1.0 - lerpf(_age[i], _age[i + 1], k) / LIFE, 0.0, 1.0)
			a *= smoothstep(0.0, 0.55, (float(i) + k) / float(n - 1))      # 휘두르기 시작한 쪽은 서서히 나타난다. 그대로 두면 칼로 자른 듯한 끝이 보인다
			pts.append(_between(_in, i, k))
			pts.append(_between(_out, i, k))
			cols.append(Color(col, 0.0))
			cols.append(Color(col, col.a * a * a))
	# 삼각형을 직접 적는다. draw_polygon 은 날이 멈춘 순간의 납작한 조각을 나누지 못해 프레임마다 오류를 찍는다.
	var tris := PackedInt32Array()
	for i in pts.size() / 2 - 1:
		var q: int = i * 2
		tris.append_array([q, q + 1, q + 3, q, q + 3, q + 2])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), tris, pts, cols)

func _between(line: PackedVector2Array, i: int, k: float) -> Vector2:
	var last: int = line.size() - 1
	return line[i].cubic_interpolate(line[i + 1], line[maxi(i - 1, 0)], line[mini(i + 2, last)], k)
