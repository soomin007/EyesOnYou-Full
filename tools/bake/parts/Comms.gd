extends "res://tools/bake/parts/Cool.gd"

# 막 2 봉쇄 구역의 부품. 통신 장비가 들어찬 높은 홀과, 창 너머로 보이는 불 켜진 옆 건물이다. 이 홀의 장비와 등은 모두 꺼져 있다.
#     const CommsParts: GDScript = preload("res://tools/bake/parts/Comms.gd")      # 옛 그림의 방(scripts/gfx/rooms/Relay.gd)이 비슷한 이름을 쓰고 있어서 다르게 부른다
#     var w: RefCounted = CommsParts.new(kit)
#
# 치수의 근거: 장비 랙은 키 7피트(68px)에 너비 600 mm(19px)이고, 밑받침 4px 를 더하면 72px 로 이 방의 가장 낮은 발판과 키가 같다.
# 케이블 선반은 랙의 머리 위를 지나며 짧은 기둥으로 랙에 물린다. 들어 올린 바닥은 콘크리트에서 한 뼘 남짓 떠 있고 그 밑으로 케이블이 지난다.
# 승강기 카에는 전기가 끊겨도 한 시간쯤 버티는 비상등이 있다. 층과 층 사이에 멈춘 카의 바닥은 승강장의 바닥과 어긋난다.
# 장비는 어둡고 조용하게 둔다. 이 방은 어둠이 한 겹 더 덮이므로, 앞의 물건은 검은 덩어리로 서고 그 뒤가 조금 밝아야 읽힌다.

const CASE: Color = Color(0.056, 0.067, 0.062)         # 장비 랙의 칠
const UNIT: Color = Color(0.060, 0.071, 0.066)         # 랙에 꽂힌 장비의 앞판
const DOORS: Color = Color(0.300, 0.330, 0.315)        # 승강기 문의 무광 강판
const FASCIA: Color = Color(0.098, 0.116, 0.107)       # 들어 올린 바닥의 앞을 막는 판
const LANDING := Color(1.0, 0.72, 0.39)             # 나가는 문 뒤 계단참의 등과 같은 빛

# ── 장비 랙 ────────────────────────────────────────────────

# 장비 랙 한 줄. xs 는 랙과 랙의 경계이고 양 끝도 넣는다. kinds 는 랙마다 한 글자씩 적는다.
# m 은 문이 닫힌 랙, o 는 문이 없어 장비가 보이는 랙, e 는 장비를 빼 간 랙이다. top 은 랙의 머리, foot 은 바닥, z1 과 z0 은 앞면과 뒷면이다.
# o: lit(켜진 표시등의 밝기. 적지 않으면 모두 꺼져 있다), top(참이면 머리도 굽는다. 케이블 선반처럼 위가 트인 것을 얹을 때 적는다)
func racks(xs: Array, top: float, foot: float, kinds: String, z1: float = -10.0, z0: float = -46.0, o: Dictionary = {}) -> void:
	var a0: float = float(xs[0])
	var b0: float = float(xs[-1])
	var d: RandomNumberGenerator = dice(Vector3(a0, top, z1))
	var frame: Dictionary = {"tint": CASE, "wear": 0.12, "r": 0.4, "b": Vector4(0.6, 0.0, 0.0, 0.0)}
	k.mass(Vector3(a0, top, z0), Vector3(b0, foot, z1), {"sides": "lrt" if bool(o.get("top", false)) else "lr", "tol": 5.0})
	k.block(Vector3(a0, top, z0), Vector3(b0, foot - 4.0, z1 - 10.0), Kit.M.PAINT, {"tint": CASE * 0.42, "wear": 0.1, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 0.8)})
	k.block(Vector3(a0 + 1.0, foot - 4.6, z0), Vector3(b0 - 1.0, foot + 0.4, z1 - 3.0), Kit.M.PAINT, {"tint": DEEP * 0.8, "wear": 0.3})
	for i in xs.size() - 1:
		var a: float = float(xs[i]) + 0.4
		var b: float = float(xs[i + 1]) - 0.4
		for q in [a, b - 1.7]:
			k.block(Vector3(float(q), top, z1 - 10.0), Vector3(float(q) + 1.7, foot - 4.6, z1 - 0.8), Kit.M.PAINT, frame)
		for q in [top, foot - 7.4]:
			k.block(Vector3(a, float(q), z1 - 10.0), Vector3(b, float(q) + 2.8, z1 - 0.8), Kit.M.PAINT, frame)
		match kinds[i]:
			"m":
				k.block(Vector3(a + 1.0, top + 1.4, z1 - 1.6), Vector3(b - 1.0, foot - 6.0, z1), Kit.M.PLAIN, {"tint": CASE * d.randf_range(0.62, 0.86), "r": 0.5, "b": Vector4(0.0, 0.5, 0.0, 0.0), "takes": false})
				k.block(Vector3(b - 4.6, foot - 40.0, z1 - 0.4), Vector3(b - 3.2, foot - 32.0, z1 + 0.9), Kit.M.PAINT, {"tint": CASE * 2.2, "wear": 0.2, "r": 0.3})
			"o":
				var y: float = top + 4.0
				while y < foot - 12.0:
					var h: float = [2.8, 4.3, 5.7, 8.5][d.randi() % 4]
					h = minf(h, foot - 8.0 - y)
					if d.randf() > 0.16:
						k.block(Vector3(a + 2.0, y, z1 - 12.0), Vector3(b - 2.0, y + h - 0.7, z1 - d.randf_range(2.4, 5.0)), Kit.M.PLAIN, {"tint": UNIT * d.randf_range(0.7, 1.9), "r": 0.3, "takes": false})
					y += h
			"e":
				for q in [a + 2.6, b - 3.6]:
					k.block(Vector3(float(q), top + 3.0, z1 - 9.0), Vector3(float(q) + 1.0, foot - 7.0, z1 - 4.0), Kit.M.PAINT, {"tint": CASE * 1.5, "wear": 0.2})
		if o.has("lit") and kinds[i] != "e":
			for q in 1 + int(d.randi() % 2):
				k.put(Kit.S.BOX, Vector3(a + 4.2 + 2.6 * float(q), foot - 56.0 + 7.0 * float(d.randi() % 3), z1 + 0.5), Vector3(0.7, 0.7, 0.4), Kit.M.GLOW, {"tint": TUBE, "b": Vector4(float(o["lit"]) * d.randf_range(0.7, 1.2), 0.0, 0.0, 0.0), "takes": false})
	k.close()

# 랙의 머리를 덮은 케이블 통. 뚜껑이 곧 밟는 판이다. x0~x1 은 판의 양 끝, y 는 밟는 윗면, low 는 통의 밑면이다.
func trough(x0: float, x1: float, y: float, low: float, z0: float = -50.0, z1: float = 6.4) -> void:
	_deck(x0, x1, y, z0, z1, {"solid": true})
	k.solid(Vector3(x0 + 3.0, y + 5.0, z0 + 2.0), Vector3(x1 - 3.0, low, z1 - 5.0), Kit.M.PAINT, {"tint": CASE * 0.62, "wear": 0.1, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 0.6)}, {"sides": "lr"})

# 랙의 머리 위에 짧은 기둥으로 얹은 케이블 선반. 판 밑으로 케이블 다발이 지나고, 다발은 at 의 x 에서 랙으로 내려간다. head 는 랙의 머리다.
func runway(x0: float, x1: float, y: float, head: float, at: Array, z0: float = -50.0, z1: float = 6.4) -> void:
	var was: int = k._p.size()
	_deck(x0, x1, y, z0, z1, {"solid": true})
	settle(was)
	var d: RandomNumberGenerator = dice(Vector3(x0, y, z0))
	k.card(-14.0)
	for z in [z0 + 6.0, -8.0]:
		p.plate(Vector3(x0 + 4.0, y + 6.0, float(z) - 1.2), Vector3(x1 - 4.0, y + 11.6, float(z) + 1.2), CASE * 1.1, 0.2)
	for i in 5:
		var r: float = d.randf_range(1.1, 1.9)
		var z: float = -14.0 - 6.4 * float(i)
		rod(Vector3(x0 + d.randf_range(5.0, 12.0), y + 12.6 - r + d.randf_range(0.0, 1.6), z), Vector3(x1 - d.randf_range(5.0, 12.0), y + 12.6 - r + d.randf_range(0.0, 1.6), z), r, Color(0.036, 0.041, 0.039) * d.randf_range(0.7, 1.5), Kit.M.RUBBER)
	for e in at:
		for i in 3:
			var q: float = float(e) + 2.6 * (float(i) - 1.0)
			rod(Vector3(q, y + 11.0, -15.0 - 5.0 * float(i)), Vector3(q + d.randf_range(-1.2, 1.2), head + 2.0, -18.0 - 3.0 * float(i)), 1.1, Color(0.036, 0.041, 0.039) * d.randf_range(0.8, 1.5), Kit.M.RUBBER)
	for q in [x0 + 12.0, (x0 + x1) * 0.5, x1 - 12.0]:
		p.plate(Vector3(float(q) - 1.6, y + 9.0, -13.0), Vector3(float(q) + 1.6, head + 1.0, -9.6), CASE * 1.3, 0.2)
	k.uncard()

# 항온항습기. 아래 함이 공기를 빨아들여 식히고 위의 함이 앞으로 내보낸다. 지금은 멈춰 있다. x0~x1 은 몸통이고 deck 은 그 위에 얹힌 판의 [왼쪽, 오른쪽] 이다.
func cooler(x0: float, x1: float, y: float, foot: float, deck: Array, z1: float = -10.0, z0: float = -52.0) -> void:
	var skin_: Dictionary = {"tint": CASE * 1.5, "wear": 0.12, "r": 1.4, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true}
	var waist: float = foot - 74.0
	trough(float(deck[0]), float(deck[1]), y, y + 8.0)
	k.mass(Vector3(x0, waist, z0), Vector3(x1, foot, z1), {"sides": "lrt", "tol": 5.0})
	k.block(Vector3(x0, waist, z0), Vector3(x1, foot - 4.0, z1 - 1.4), Kit.M.PAINT, skin_)
	k.block(Vector3(x0 + 2.0, foot - 4.6, z0), Vector3(x1 - 2.0, foot + 0.4, z1 - 5.0), Kit.M.PAINT, {"tint": DEEP * 0.8, "wear": 0.3})
	_slats(x0 + 6.0, x1 - 6.0, foot - 34.0, foot - 10.0, z1, 4.0)
	p.plate(Vector3(x1 - 17.0, foot - 58.0, z1 - 2.0), Vector3(x1 - 6.0, foot - 50.0, z1), DEEP, 0.1)      # 꺼진 표시창
	k.close()
	k.mass(Vector3(x0 + 3.0, y + 7.0, z0 + 4.0), Vector3(x1 - 3.0, waist + 0.4, z1 - 5.0), {"sides": "lr", "tol": 5.0})
	k.block(Vector3(x0 + 3.0, y + 7.0, z0 + 4.0), Vector3(x1 - 3.0, waist + 0.4, z1 - 6.4), Kit.M.PAINT, skin_.merged({"tint": CASE * 1.25}, true))
	_slats(x0 + 9.0, x1 - 9.0, y + 15.0, waist - 8.0, z1 - 5.0, 4.6)
	k.close()

# 바람구멍. 비스듬한 살이 층층이 놓여 있고 살과 살 사이는 검다.
func _slats(x0: float, x1: float, y0: float, y1: float, z: float, pitch: float) -> void:
	k.block(Vector3(x0, y0, z - 2.4), Vector3(x1, y1, z - 0.9), Kit.M.PLAIN, HOLE)
	var n: int = int((y1 - y0) / pitch)
	for i in n:
		k.block(Vector3(x0, y0 + pitch * float(i) + pitch * 0.42, z - 1.4), Vector3(x1, y0 + pitch * float(i) + pitch * 0.92, z), Kit.M.PLAIN, {"tint": CASE * 1.2, "r": 0.4, "takes": false})
	for e in [[x0 - 1.8, x0], [x1, x1 + 1.8]]:
		k.block(Vector3(float(e[0]), y0 - 1.8, z - 2.0), Vector3(float(e[1]), y1 + 1.8, z + 0.5), Kit.M.PAINT, {"tint": CASE * 1.1, "wear": 0.1})
	for e in [[y0 - 1.8, y0], [y1, y1 + 1.8]]:
		k.block(Vector3(x0, float(e[0]), z - 2.0), Vector3(x1, float(e[1]), z + 0.5), Kit.M.PAINT, {"tint": CASE * 1.1, "wear": 0.1})

# 축전지 함. 문이 넓고 위아래에 바람구멍이 있다. 전기가 끊기면 장비를 잠시 살려 두는 것인데 지금은 비었다. xs 는 문과 문의 경계다.
func battery(xs: Array, top: float, foot: float, z1: float = -10.0, z0: float = -50.0) -> void:
	var a0: float = float(xs[0])
	var b0: float = float(xs[-1])
	k.mass(Vector3(a0, top, z0), Vector3(b0, foot, z1), {"sides": "lr", "tol": 5.0})
	k.block(Vector3(a0, top, z0), Vector3(b0, foot - 4.0, z1 - 1.6), Kit.M.PAINT, {"tint": CASE * 0.6, "wear": 0.1, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 0.8)})
	k.block(Vector3(a0 + 1.0, foot - 4.6, z0), Vector3(b0 - 1.0, foot + 0.4, z1 - 4.0), Kit.M.PAINT, {"tint": DEEP * 0.8, "wear": 0.3})
	for i in xs.size() - 1:
		var a: float = float(xs[i]) + 0.7
		var b: float = float(xs[i + 1]) - 0.7
		k.block(Vector3(a, top + 1.0, z1 - 1.7), Vector3(b, foot - 5.0, z1), Kit.M.PAINT, {"tint": CASE * [1.36, 1.50, 1.28][i % 3], "wear": 0.12, "r": 0.8, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true})
		for q in [top + 6.0, foot - 21.0]:
			_slats(a + 7.0, b - 7.0, float(q), float(q) + 11.0, z1 + 0.6, 3.6)
		k.block(Vector3(b - 6.0, foot - 44.0, z1 - 0.2), Vector3(b - 4.4, foot - 34.0, z1 + 1.4), Kit.M.PAINT, {"tint": CASE * 2.4, "wear": 0.2, "r": 0.3})
	k.close()

# 바퀴 달린 높은 작업대. 벽의 상황판을 고치다 만 자리에 그대로 서 있다. 뒷면에 가새가 지나고 왼쪽 옆면이 사다리다.
func work_stand(x0: float, x1: float, y: float, foot: float, z0: float = -62.0, z1: float = 6.4) -> void:
	var was: int = k._p.size()
	var iron: Color = CASE * 1.5
	var front: float = z1 - 10.0
	var back: float = z0 + 5.0
	_deck(x0, x1, y, z0, z1, {})
	for x in [x0 + 6.0, x1 - 6.0]:
		for z in [back, front]:
			post(float(x), y + 5.0, foot - 6.0, float(z), 1.8, iron)
			disc(Vector3(float(x), foot - 3.6, float(z)), 3.6, 1.5, Kit.M.RUBBER, {"tint": Parts.BLACK})
		for q in [foot - 12.0, foot - 74.0]:
			rod(Vector3(float(x), float(q), back), Vector3(float(x), float(q), front), 1.2, iron)
	for z in [back, front]:
		rod(Vector3(x0 + 6.0, foot - 12.0, float(z)), Vector3(x1 - 6.0, foot - 12.0, float(z)), 1.3, iron)
		rod(Vector3(x0 + 6.0, y + 12.0, float(z)), Vector3(x1 - 6.0, y + 12.0, float(z)), 1.3, iron)
	rod(Vector3(x0 + 6.0, foot - 14.0, back), Vector3(x1 - 6.0, foot - 74.0, back), 0.9, iron * 0.8)
	rod(Vector3(x0 + 6.0, foot - 74.0, back), Vector3(x1 - 6.0, y + 14.0, back), 0.9, iron * 0.8)
	rod(Vector3(x0 + 6.0, foot - 74.0, back), Vector3(x1 - 6.0, foot - 74.0, back), 1.2, iron)
	var h: float = foot - 24.0
	while h > y + 12.0:
		rod(Vector3(x0 + 6.0, h, back), Vector3(x0 + 6.0, h, front), 0.8, iron)
		h -= 11.0
	p.railing(x0 + 1.0, x1 - 1.0, y, z0 + 4.0, 33.0, 40.0, Color(0.028, 0.030, 0.029), 1.2, true)
	settle(was)

# ── 승강기 ─────────────────────────────────────────────────

# 멈춘 화물 승강기. 승강로의 앞벽(탑)이 뒷벽에서 앞으로 나와 있고 문짝 둘이 반쯤 벌어져 있다. 카는 승강장보다 stop 만큼 높은 데서 멈춰서, 카의 바닥 밑으로 어두운 승강로가 보인다.
# 카 천장의 비상등은 문틀에 가려 보이지 않고, 그 빛만 문틈으로 새어 바닥에 눕는다.
# x 는 문의 가운데, tower 는 탑의 [왼쪽, 오른쪽], up 은 탑의 꼭대기, foot 은 바닥, z 는 탑의 앞면, wall 은 뒷벽의 앞면이다. o: half(문의 반 너비 42), head(문의 높이 84), stop(34), gap(벌어진 틈의 반 21), power, group
func lift(x: float, tower: Array, up: float, foot: float, z: float, wall: float, o: Dictionary = {}) -> void:
	var half: float = float(o.get("half", 42.0))
	var head: float = foot - float(o.get("head", 84.0))
	var stop: float = foot - float(o.get("stop", 34.0))
	var gap: float = float(o.get("gap", 21.0))
	var thick: float = z - wall      # 앞벽의 두께가 뒷벽까지 이어져 탑의 옆면이 한 장이 된다
	var hole := Rect2(x - half, head, half * 2.0, foot - head)
	var keep: String = k.zone
	var m: int = wall_with(float(tower[0]), float(tower[1]), up, foot + 8.0, z, Kit.M.CONCRETE, o.get("skin", skin(Parts.CONC_DARK * 0.9, Vector4(110.0, 96.0, 0.7, 0.5), 51)), [hole], thick)
	k.face(m, "r", Vector3(hole.position.x - 6.0, head, z - 24.0), Vector3(hole.position.x, foot, z))
	k.face(m, "l", Vector3(hole.end.x, head, z - 24.0), Vector3(hole.end.x + 6.0, foot, z))
	# 문틀과 꺼진 층 표시창, 부르는 단추
	k.card(z + 2.0)
	for e in [[x - half - 6.0, x - half], [x + half, x + half + 6.0]]:
		p.plate(Vector3(float(e[0]), head - 6.0, z - 3.0), Vector3(float(e[1]), foot, z + 3.0), CASE * 1.8, 0.1)
	p.plate(Vector3(x - half - 6.0, head - 6.0, z - 3.0), Vector3(x + half + 6.0, head, z + 3.0), CASE * 1.8, 0.1)
	p.plate(Vector3(x - 15.0, head - 24.0, z - 1.0), Vector3(x + 15.0, head - 13.0, z + 2.0), CASE * 1.3, 0.1)
	k.block(Vector3(x - 12.0, head - 21.6, z + 1.0), Vector3(x + 12.0, head - 15.4, z + 2.6), Kit.M.PANE, {"tint": Color(0.02, 0.02, 0.02), "b": Vector4(0.0, 0.0, 0.3, 1.0), "r": 0.1})
	p.plate(Vector3(x + half + 15.0, foot - 44.0, z - 1.0), Vector3(x + half + 23.0, foot - 28.0, z + 1.8), CASE * 2.2, 0.1)
	for q in [foot - 40.0, foot - 33.0]:
		disc(Vector3(x + half + 19.0, float(q), z + 2.0), 1.7, 0.5, Kit.M.PLAIN, {"tint": Color(0.012, 0.014, 0.013), "takes": false})
	k.uncard()
	# 반쯤 벌어진 문짝 둘과 문턱
	k.card(z - 7.0)
	for s in [-1.0, 1.0]:
		var a: float = x + gap * float(s)
		var b: float = x + (half + 1.0) * float(s)
		k.block(Vector3(minf(a, b), head - 2.0, z - 10.0), Vector3(maxf(a, b), foot - 1.0, z - 7.0), Kit.M.PLAIN, {"tint": DOORS * 0.42, "r": 0.5, "b": Vector4(0.15, 0.6, 0.0, 0.0), "takes": true})
		k.block(Vector3(minf(a, a + 2.2 * float(s)), head - 2.0, z - 10.4), Vector3(maxf(a, a + 2.2 * float(s)), foot - 1.0, z - 6.4), Kit.M.PAINT, {"tint": CASE * 1.4, "wear": 0.1, "r": 0.4})      # 문짝이 맞닿는 고무 모서리
	k.block(Vector3(x - half, foot - 1.4, z - 13.0), Vector3(x + half, foot + 2.0, z + 1.0), Kit.M.PAINT, {"tint": CASE * 1.8, "wear": 0.4})
	k.uncard()
	# 카. 문턱과 앞치마, 뒷벽의 손잡이가 보인다
	var rear: float = z - 100.0
	var wide: float = half + 10.0
	k.card(z - 18.0)          # 방의 옅은 빛을 받아야 카가 층보다 높이 멈춘 것이 읽힌다
	k.block(Vector3(x - wide, stop, z - 22.0), Vector3(x + wide, stop + 3.4, z - 17.0), Kit.M.PLAIN, {"tint": DOORS * 1.1, "r": 0.3, "takes": false})
	k.block(Vector3(x - wide, stop + 3.4, z - 20.0), Vector3(x + wide, stop + 21.0, z - 18.6), Kit.M.PLAIN, {"tint": DOORS * 0.42, "r": 0.3, "b": Vector4(0.1, 0.6, 0.0, 0.0), "takes": false})
	k.uncard()
	k.zone = "mid"
	k.solid(Vector3(x - wide, stop, rear), Vector3(x + wide, stop + 4.0, z - 22.0), Kit.M.PLAIN, {"tint": Color(0.100, 0.118, 0.110), "b": Vector4(0.1, 0.5, 0.0, 0.0)}, {"sides": "t"})
	k.card(rear)
	k.block(Vector3(x - wide, head - 34.0, rear - 4.0), Vector3(x + wide, stop, rear), Kit.M.PLAIN, {"tint": DOORS * 0.80, "b": Vector4(0.12, 0.6, 0.0, 0.0), "takes": true})
	for q in [x - 17.0, x + 17.0]:
		k.block(Vector3(float(q) - 0.7, head - 34.0, rear - 0.4), Vector3(float(q) + 0.7, stop, rear + 0.5), Kit.M.PLAIN, {"tint": CASE * 1.2, "takes": false})
	rod(Vector3(x - wide + 6.0, stop - 29.0, rear + 4.0), Vector3(x + wide - 6.0, stop - 29.0, rear + 4.0), 1.3, DOORS * 0.9, Kit.M.STEEL)
	k.block(Vector3(x - wide, stop - 7.0, rear - 0.4), Vector3(x + wide, stop, rear + 1.2), Kit.M.PAINT, {"tint": CASE * 1.6, "wear": 0.3})
	k.uncard()
	for s in [-1.0, 1.0]:
		var a: float = x + wide * float(s)
		k.solid(Vector3(minf(a, a + 4.0 * float(s)), head - 34.0, rear), Vector3(maxf(a, a + 4.0 * float(s)), stop, z - 22.0), Kit.M.PLAIN, {"tint": DOORS * 0.72, "b": Vector4(0.12, 0.6, 0.0, 0.0), "takes": true}, {"sides": "r" if float(s) < 0.0 else "l"})
	# 카의 바닥 밑에 드러난 승강로
	k.card(rear + 6.0)
	k.block(Vector3(x - wide - 4.0, stop + 4.0, rear), Vector3(x + wide + 4.0, foot + 30.0, rear + 4.0), Kit.M.PLAIN, HOLE)
	k.uncard()
	k.unseen()      # 빛이 승강로 밖으로 새지 않게 둘레를 막는다
	k.block(Vector3(x - wide - 12.0, head - 60.0, rear - 14.0), Vector3(x + wide + 12.0, head - 36.0, z - thick), Kit.M.PLAIN, DULL)
	for s in [-1.0, 1.0]:
		k.block(Vector3(minf(x + (wide + 5.0) * float(s), x + (wide + 14.0) * float(s)), head - 60.0, rear - 14.0), Vector3(maxf(x + (wide + 5.0) * float(s), x + (wide + 14.0) * float(s)), foot + 30.0, z - thick), Kit.M.PLAIN, DULL)
	k.block(Vector3(x - wide - 12.0, head - 60.0, rear - 20.0), Vector3(x + wide + 12.0, foot + 30.0, rear - 6.0), Kit.M.PLAIN, DULL)
	k.unfold()
	k.rect_light(Vector3(x + 8.0, head - 31.0, z - 58.0), Vector3(20.0, 0.0, 0.0), Vector3(0.0, 0.0, 12.0), Vector3(0.0, 1.0, 0.10).normalized(), WHITE, float(o.get("power", 30.0)), 66.0, 89.0, int(o.get("group", 1)))
	k.zone = keep

# ── 벽과 창 ────────────────────────────────────────────────

# 내려 둔 블라인드. 살이 몇 장 비틀려 있다. drop 은 아래 끝의 높이다.
func blind(x0: float, x1: float, y0: float, drop: float, z: float) -> void:
	k.put(Kit.S.PLATES, Vector3((x0 + x1) * 0.5, (y0 + drop) * 0.5, z), Vector3((x1 - x0) * 0.5, (drop - y0) * 0.5, 1.4), Kit.M.PLAIN, {"tint": CASE * 1.5, "a": Vector4(3.7, 0.34, 0.8, 0.0), "takes": false})
	k.block(Vector3(x0, drop - 1.0, z - 1.6), Vector3(x1, drop + 1.6, z + 1.6), Kit.M.PLAIN, {"tint": CASE * 1.2, "takes": false})

# 꺼진 상황판. 유리판을 cols x rows 로 이어 붙였고, 그 위에 이 시설의 회선이 선과 점으로 그려져 있다. 점은 꺼진 표시등이다. gone 은 떼어 낸 칸의 [열, 줄] 이고 그 자리에서 케이블이 늘어진다.
# lines_ 는 회선 하나의 꺾이는 점들이다. 자리는 판의 왼쪽 위를 (0, 0), 오른쪽 아래를 (1, 1) 로 적는다.
func dead_board(r: Rect2, z: float, cols: int, rows: int, gone: Array, lines_: Array = []) -> void:
	k.mass(Vector3(r.position.x, r.position.y, z - 1.0), Vector3(r.end.x, r.end.y, z + 9.0), {"sides": "lrt", "tol": 5.0})
	k.block(Vector3(r.position.x, r.position.y, z - 1.0), Vector3(r.end.x, r.end.y, z + 6.0), Kit.M.PAINT, {"tint": CASE * 0.8, "wear": 0.05, "r": 1.0})
	var cell := Vector2((r.size.x - 8.0) / float(cols), (r.size.y - 8.0) / float(rows))
	for j in rows:
		for i in cols:
			var a: Vector2 = r.position + Vector2(4.0, 4.0) + Vector2(cell.x * float(i), cell.y * float(j))
			var off: bool = false
			for e in gone:
				off = off or (int(e[0]) == i and int(e[1]) == j)
			if off:
				k.block(Vector3(a.x + 1.0, a.y + 1.0, z + 5.6), Vector3(a.x + cell.x - 1.0, a.y + cell.y - 1.0, z + 6.2), Kit.M.PLAIN, HOLE)
			else:
				k.block(Vector3(a.x + 0.9, a.y + 0.9, z + 5.0), Vector3(a.x + cell.x - 0.9, a.y + cell.y - 0.9, z + 8.4), Kit.M.PANE, {"tint": Color(0.02, 0.02, 0.02), "b": Vector4(0.0, 0.0, 0.42, 1.0), "r": 0.6, "seed": 80 + i * 7 + j * 31})
	const PAINT := Color(0.170, 0.198, 0.184)
	for e in lines_:
		var pts: Array = (e as Array).map(func(q: Vector2) -> Vector2: return r.position + Vector2(12.0, 12.0) + q * (r.size - Vector2(24.0, 24.0)))
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			k.block(Vector3(minf(a.x, b.x) - 0.8, minf(a.y, b.y) - 0.8, z + 8.2), Vector3(maxf(a.x, b.x) + 0.8, maxf(a.y, b.y) + 0.8, z + 8.9), Kit.M.PLAIN, {"tint": PAINT, "r": 0.1, "takes": false})
		for q in [pts[0], pts[-1]]:
			disc(Vector3((q as Vector2).x, (q as Vector2).y, z + 8.8), 3.4, 0.9, Kit.M.PLAIN, {"tint": PAINT * 1.5, "takes": false})
			disc(Vector3((q as Vector2).x, (q as Vector2).y, z + 9.6), 2.1, 0.5, Kit.M.PLAIN, {"tint": Color(0.016, 0.019, 0.018), "takes": false})
	k.close()
	for e in gone:
		var at := r.position + Vector2(4.0 + cell.x * (float(e[0]) + 0.5), 4.0 + cell.y * (float(e[1]) + 0.6))
		var d: RandomNumberGenerator = dice(Vector3(at.x, at.y, z))
		k.card(z + 12.0)
		for i in 4:
			var q: float = at.x + 7.0 * (float(i) - 1.5)
			var low: float = r.end.y + d.randf_range(4.0, 30.0)
			run([Vector3(q, at.y, z + 7.0), Vector3(q + d.randf_range(-5.0, 5.0), at.y + 9.0, z + 12.0), Vector3(q + d.randf_range(-7.0, 7.0), low, z + 12.0)], 0.8, {"bend": 6.0, "mat": Kit.M.RUBBER, "tint": Color(0.030, 0.034, 0.032)})
		k.uncard()

# 끝 벽의 옆구리에 난 화물 문. 조금 벌어진 틈으로 나가는 문 뒤의 계단참과 같은 빛이 바닥과 뒷벽을 타고 샌다. x 는 끝 벽의 왼쪽 옆면이고 z0 과 z1 은 문틀의 뒤와 앞이다. 틈은 뒤쪽에 있다.
func side_leak(x: float, foot: float, z0: float, z1: float, high: float, gap: float, power: float, group: int) -> void:
	k.solid(Vector3(x - 4.0, foot - high - 7.0, z0), Vector3(x, foot, z1), Kit.M.PAINT, {"tint": CASE * 1.5, "wear": 0.1, "r": 0.6}, {"sides": "l"})
	k.solid(Vector3(x - 5.4, foot - high, z0 + 5.0 + gap), Vector3(x - 4.0, foot - 1.0, z1 - 5.0), Kit.M.PAINT, {"tint": CASE * 2.4, "wear": 0.1, "r": 0.4}, {"sides": "l"})
	k.solid(Vector3(x - 4.8, foot - high, z0 + 5.0), Vector3(x - 4.0, foot - 1.0, z0 + 5.0 + gap), Kit.M.GLOW, {"tint": LANDING, "b": Vector4(1.0, 0.0, 0.0, 0.0), "takes": false}, {"sides": "l"})
	k.rect_light(Vector3(x - 6.6, foot - high * 0.5, z0 + 5.0 + gap * 0.5), Vector3(0.0, 0.0, gap * 0.5), Vector3(0.0, high * 0.5 - 2.0, 0.0), Vector3(-1.0, 0.06, 0.06).normalized(), LANDING, power, 50.0, 80.0, group)

# 벽에 걸린 전화. 수화기가 줄 끝에 늘어져 있다.
func phone(x: float, y: float, z: float) -> void:
	k.card(z + 5.0)
	k.block(Vector3(x - 5.4, y - 8.0, z), Vector3(x + 5.4, y + 8.0, z + 6.0), Kit.M.PLAIN, {"tint": Color(0.480, 0.515, 0.490), "r": 1.2, "b": Vector4(0.0, 0.5, 0.0, 0.0), "takes": false})
	k.block(Vector3(x - 3.6, y - 0.6, z + 5.6), Vector3(x + 3.6, y + 6.0, z + 6.5), Kit.M.PLAIN, {"tint": Color(0.050, 0.058, 0.054), "takes": false})
	k.block(Vector3(x - 6.4, y - 6.4, z + 5.0), Vector3(x + 6.4, y - 3.4, z + 8.0), Kit.M.PLAIN, {"tint": Color(0.080, 0.092, 0.086), "r": 0.8, "takes": false})      # 비어 있는 걸이
	run([Vector3(x - 3.0, y + 8.0, z + 3.0), Vector3(x - 4.0, y + 25.0, z + 4.0), Vector3(x + 1.0, y + 31.0, z + 5.0)], 0.7, {"bend": 5.0, "mat": Kit.M.RUBBER, "tint": Color(0.034, 0.040, 0.037)})
	k.bar(Kit.S.BOX, Vector3(x + 0.6, y + 30.0, z + 5.0), Vector3(x + 2.8, y + 44.0, z + 5.0), 1.6, 1.8, Kit.M.PLAIN, {"tint": Color(0.030, 0.034, 0.032), "r": 0.8, "takes": false})
	for q in [Vector3(x + 0.8, y + 31.4, z + 6.0), Vector3(x + 2.6, y + 42.6, z + 6.0)]:
		k.put(Kit.S.BALL, q, Vector3(2.7, 2.3, 2.4), Kit.M.PLAIN, {"tint": Color(0.030, 0.034, 0.032), "takes": false})
	k.uncard()

# 천장에서 두 줄로 매달린 형광등 갓. 꺼져 있다. droop 은 한쪽 줄이 풀려 처진 만큼이다(양수면 오른쪽이 처진다).
func dead_lamp(x: float, half: float, y: float, z: float, up: float, droop: float = 0.0) -> void:
	var a := Vector3(x - half, y - minf(0.0, droop), z)
	var b := Vector3(x + half, y + maxf(0.0, droop), z)
	k.card(z + 5.0)
	k.bar(Kit.S.BOX, a, b, 2.2, 6.4, Kit.M.PLAIN, {"tint": CASE * 1.1, "r": 0.6, "takes": false})
	k.bar(Kit.S.CYL, a + Vector3(4.0, 3.4, 0.0), b + Vector3(-4.0, 3.4, 0.0), 1.3, 1.3, Kit.M.PLAIN, {"tint": Color(0.150, 0.170, 0.160), "takes": false})
	for e in [[a.lerp(b, 0.12), droop < -0.1], [a.lerp(b, 0.88), droop > 0.1]]:
		var at: Vector3 = e[0]
		dull(Vector3(at.x, up, z), Vector3(at.x, at.y if not bool(e[1]) else at.y - absf(droop) * 0.8, z), 0.7)
	k.uncard()

# ── 창 너머 ─────────────────────────────────────────────────

# 마당 건너에 선 다른 구역의 건물. 층마다 창이 줄지어 있고 몇 군데에 불이 켜져 있다. lit 은 불 켜진 창의 묶음 [첫 창의 x, 창의 수, 밝기, 속의 모습(1 빈 방, 2 커튼, 3 블라인드, 4 선반), 층] 이고
# dark 는 꺼진 창의 묶음 [첫 창의 x, 창의 수, 층] 이다. x0~x1 은 건물의 양 끝, z 는 앞면이고 near_ 는 마당이 시작되는 z 다.
func far_wing(x0: float, x1: float, foot: float, z: float, near_: float, lit: Array, dark: Array, group: int) -> void:
	const W: float = 62.0
	const STEP: float = 78.0
	const HIGH: float = 128.0
	k.card(z)
	k.block(Vector3(x0, foot - 340.0, z - 40.0), Vector3(x1, foot, z), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.62, "b": Vector4(312.0, HIGH, 0.5, 0.4), "seed": 57})
	for j in 3:
		k.block(Vector3(x0, foot - HIGH * float(j + 1) - 3.0, z - 1.0), Vector3(x1, foot - HIGH * float(j + 1) + 3.0, z + 5.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.5})
	for e in lit + dark:
		var on: bool = (e as Array).size() > 3
		var y: float = foot - HIGH * float(e[-1])
		for i in int(e[1]):
			var x: float = float(e[0]) + STEP * float(i)
			k.block(Vector3(x - 3.0, y - 97.0, z - 1.0), Vector3(x + W + 3.0, y - 35.0, z + 2.4), Kit.M.PLAIN, {"tint": CASE * 0.9, "takes": false})
			var dim: float = float(e[2]) * [1.0, 0.86, 1.08, 0.94][(i * 3 + int(e[0])) & 3] if on else 0.0
			for q in 2:
				k.block(Vector3(x + (W * 0.5 + 1.0) * float(q), y - 94.0, z + 1.0), Vector3(x + (W * 0.5 + 1.0) * float(q) + W * 0.5 - 1.0, y - 38.0, z + 3.0), Kit.M.PANE, {"tint": TUBE if on else Color(0.02, 0.02, 0.02), "b": Vector4(dim, 0.0, 0.35, float(e[3]) if on else 1.0), "r": 0.1, "seed": 11 + int(e[0]) % 97 + i})
		if on:
			var wide: float = STEP * float(e[1]) * 0.5
			k.rect_light(Vector3(float(e[0]) + wide, y - 66.0, z + 6.0), Vector3(wide - 8.0, 0.0, 0.0), Vector3(0.0, 24.0, 0.0), Vector3(0.0, 0.50, 0.86).normalized(), WHITE, float(e[2]) * 2.6, 66.0, 88.0, group)
	k.uncard()
	k.solid(Vector3(x0, foot, z), Vector3(x1, foot + 8.0, near_), Kit.M.FLOOR, {"tint": Color(0.060, 0.070, 0.065), "b": Vector4(300.0, 0.75, 0.0, 0.0), "takes": true}, {"sides": "t"})

# ── 천장과 바닥 ─────────────────────────────────────────────

# 천장판. 판의 단면 위는 어둠으로 채운다.
func lid(x0: float, x1: float, y: float, back: float, edge: float) -> void:
	k.solid(Vector3(x0, y - 26.0, back - 30.0), Vector3(x1, y, edge), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.8, "b": Vector4(150.0, 100.0, 0.6, 0.4), "seed": 41}, {"sides": "b"})
	_core(Vector3(x0, y - 270.0, back - 30.0), Vector3(x1, y - 22.0, edge - 5.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.34, "b": Vector4(140.0, 96.0, 1.0, 1.0), "seed": 43})

# 천장 밑에 매단 사다리꼴 케이블 선반. y 는 밑면, lines 는 [왼쪽 x, 오른쪽 x, z, 굵기] 의 케이블, hang_ 은 매단 줄의 x, top 은 천장이다.
func ladder_tray(x0: float, x1: float, y: float, z1: float, z0: float, lines_: Array, hang_: Array, top: float) -> void:
	k.mass(Vector3(x0, y - 13.0, z0), Vector3(x1, y, z1), {"sides": "b", "hollow": true, "tol": 12.0})
	for z in [z0 + 1.2, z1 - 1.2]:
		k.block(Vector3(x0, y - 7.0, float(z) - 1.2), Vector3(x1, y, float(z) + 1.2), Kit.M.PAINT, {"tint": CASE * 1.2, "wear": 0.2, "r": 0.4})
	var x: float = x0 + 9.0
	while x < x1:
		k.block(Vector3(x - 1.4, y - 2.8, z0 + 2.4), Vector3(x + 1.4, y - 0.6, z1 - 2.4), Kit.M.PAINT, {"tint": CASE * 1.1, "wear": 0.2})
		x += 26.0
	var d: RandomNumberGenerator = dice(Vector3(x0, y, z1))
	for e in lines_:
		var r: float = float(e[3])
		rod(Vector3(minf(float(e[0]), float(e[1])), y - 2.8 - r, float(e[2])), Vector3(maxf(float(e[0]), float(e[1])), y - 2.8 - r, float(e[2])), r, Color(0.046, 0.052, 0.049) * d.randf_range(0.6, 1.6), Kit.M.RUBBER)
	k.close()
	for e in hang_:
		for z in [z0 - 1.0, z1 + 1.0]:
			k.card(float(z))
			dull(Vector3(float(e), top, float(z)), Vector3(float(e), y + 2.0, float(z)), 1.0)
			k.uncard()

# 바닥판 밑의 콘크리트. 옛 전선관 두 줄이 묻혀 있다. 거의 검게 둔다.
func cellar(x0: float, x1: float, y0: float, y1: float, edge: float) -> void:
	_core(Vector3(x0, y0, -60.0), Vector3(x1, y1, edge - 26.0), Kit.M.CONCRETE, {"tint": Parts.CONC_DARK * 0.36, "b": Vector4(236.0, 128.0, 0.8, 0.8), "seed": 45})
	for e in [[62.0, 6.0, x0, 2210.0], [84.0, 4.2, 1010.0, x1]]:
		k.card(edge - 22.0)
		p.pipe(Vector3(float(e[2]), y0 + float(e[0]), edge - 26.0), Vector3(float(e[3]), y0 + float(e[0]), edge - 26.0), float(e[1]), DEEP * 1.2, 210.0, 0.3)
		k.uncard()

# 장비실의 바닥. 네모난 판을 짧은 다리로 받쳐 띄우고 그 밑으로 케이블을 지나가게 한다. 화면 쪽에서는 판의 단면과 다리와 케이블이 보인다. 가시가 있는 도랑 둘레만 앞을 판으로 막았다.
# 돌려주는 것은 바닥의 덩어리 번호다. teeth 는 배치 자료의 가시다.
func access_floor(x0: float, x1: float, ground: float, back: float, edge: float, teeth: Array, o: Dictionary = {}) -> int:
	const PITCH: float = 38.0
	var top: Dictionary = o.get("top", {})
	var rows: Array = teeth_on(teeth, x0, x1, ground - 6.0)
	var grooves: Array = rows.map(func(e: Dictionary) -> Rect2: return _groove(e, x0, x1, back, edge))
	var m: int = _open(Vector3(x0, ground, back - 2.0), Vector3(x1, ground + 44.0, edge), {"sides": "t", "look": "floor", "hollow": true})
	for e in _notched(_around(x0, x1, back - 2.0, edge, []), grooves):
		var c: Vector4 = e
		k.block(Vector3(c.x, ground, c.z), Vector3(c.y, ground + 4.6, c.w), Kit.M.TILE, top)
		if c.z < edge - 18.0:      # 판 밑의 어두운 속. 도랑이 있는 데는 비운다
			k.block(Vector3(c.x, ground + 4.0, c.z), Vector3(c.y, ground + 23.0, minf(c.w, edge - 17.0)), Kit.M.PLAIN, HOLE)
	_lips(x0, x1, grooves, ground - 0.15, 3.0, edge + 0.3, 0.14)
	k.block(Vector3(x0, ground + 22.0, back - 2.0), Vector3(x1, ground + 44.0, edge - 1.0), Kit.M.CONCRETE, {"tint": Parts.CONC * 0.50, "b": Vector4(228.0, 400.0, 0.8, 0.6), "wear": 0.5, "r": 0.8})
	var d: RandomNumberGenerator = dice(Vector3(x0, ground, edge))
	var dry: Array = [[x0, x1]]      # 도랑과 도랑 사이
	for e in grooves:
		var h: Rect2 = e
		var last: Array = dry.pop_back()
		dry.append_array([[last[0], h.position.x - 1.0], [h.end.x + 1.0, last[1]]])
	for i in 4:      # 판 밑을 지나는 케이블
		var r: float = [2.4, 1.6, 3.0, 1.3][i]
		var a := Vector3(x0, ground + 22.0 - r - [0.0, 4.0, 0.0, 8.4][i], edge - [6.0, 7.6, 12.0, 10.0][i])
		var b := Vector3(x1, ground + 22.0 - r - [0.0, 4.6, 0.0, 7.6][i], edge - [6.0, 8.4, 12.0, 9.0][i])
		var tone: Color = Color(0.052, 0.060, 0.056) * d.randf_range(0.6, 1.3)
		for s in dry:
			rod(a.lerp(b, (float(s[0]) - x0) / (x1 - x0)), a.lerp(b, (float(s[1]) - x0) / (x1 - x0)), r, tone, Kit.M.RUBBER)
	var x: float = x0 + 20.0
	while x < x1:
		if dry.any(func(s: Array) -> bool: return x > float(s[0]) + 3.0 and x < float(s[1]) - 3.0):
			k.block(Vector3(x - 1.2, ground + 4.0, edge - 4.6), Vector3(x + 1.2, ground + 22.0, edge - 2.6), Kit.M.PAINT, {"tint": CASE * 1.1, "wear": 0.2})
		x += PITCH
	for e in grooves:
		var h: Rect2 = e
		k.block(Vector3(h.position.x, ground + GROOVE + 3.2, h.position.y), Vector3(h.end.x, ground + 22.4, edge), Kit.M.PAINT, {"tint": FASCIA * 0.8, "wear": 0.2})
		for q in [[h.position.x - 88.0, h.position.x], [h.end.x, h.end.x + 88.0]]:
			k.block(Vector3(float(q[0]), ground + 3.4, edge - 2.0), Vector3(float(q[1]), ground + 22.4, edge - 0.6), Kit.M.PAINT, {"tint": FASCIA, "wear": 0.14, "r": 0.5, "takes": true})
			k.mark(Kit.K.HAZARD, Vector3((float(q[0]) + float(q[1])) * 0.5, ground + 13.0, edge - 0.6), Vector2(41.0, 6.0), Kit.F.WALL, Color(0.34, 0.35, 0.32), 0.60, Vector4(15.0, 1.0, 0.0, 0.0))
	_shut()
	for i in rows.size():
		_teeth(rows[i], grooves[i], ground, m)
	return m
