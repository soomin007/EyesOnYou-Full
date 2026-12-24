extends "res://tools/bake/parts/Watch.gd"

# 불이 꺼진 층(어두운 방 시험판)의 부품. 벽에서 내민 콘크리트 회랑, 계단과 참, 뒤에 숨는 운반 상자, 매단 갓등, 꺼진 상황판, 압력 용기다.
#     const Unlit: GDScript = preload("res://tools/bake/parts/Unlit.gd")
#     var h: RefCounted = Unlit.new(kit)
#
# 이 방은 게임이 어둡게 그리고 등 밑과 손전등이 닿은 자리만 구운 색으로 드러낸다. 그래서 여기서는 불을 다 켠 방처럼 밝고 고르게 굽는다.
# 어둠 속에서는 밝기만 남으므로 물건은 벽보다 뚜렷이 어둡거나 밝아야 하고, 밟는 모서리와 상자의 테두리가 가장 밝아야 한다.
# 치수의 근거(1 m 는 32px): 계단의 한 단은 높이 18 cm(5.7px)에 폭 28 cm(9px), 난간은 1 m 남짓, 문은 2.1 m(68px)다.

const WARM: Color = Color(1.0, 0.93, 0.80)             # 갓등이 비추는 빛
const EVEN: Color = Color(0.97, 0.985, 1.0)            # 방에 고루 도는 빛
const LIME: Color = Color(0.360, 0.354, 0.335)         # 회벽
const CAST: Color = Color(0.255, 0.252, 0.242)         # 거푸집만 떼어 낸 콘크리트
const COAT: Color = Color(0.128, 0.131, 0.128)         # 칠한 강판
const FRAME: Color = Color(0.056, 0.057, 0.056)        # 틀과 기둥처럼 어두운 철물
const NOSE: Color = Color(0.56, 0.55, 0.52)            # 밟는 모서리의 바랜 흰 칠
const ALUM: Color = Color(0.430, 0.430, 0.420)         # 상자의 모서리 쇠
const TILED: Color = Color(0.134, 0.149, 0.136)        # 상황판의 바탕 철판. 옛 관제실의 바랜 회녹색

func plain(tint: Color, o: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {"tint": tint, "r": 0.5, "takes": false, "b": Vector4(0.12, 0.0, 0.0, 0.0)}
	out.merge(o, true)
	return out

func cast_(tint: float = 1.0, seed_: int = 41, cell: Vector2 = Vector2(182.0, 118.0)) -> Dictionary:
	return {"tint": CAST * tint, "b": Vector4(cell.x, cell.y, 0.8, 0.6), "wear": 0.6, "r": 1.4, "takes": true, "seed": seed_}

# ── 위층 회랑과 계단 ─────────────────────────────────────────

# 벽에서 앞으로 내민 콘크리트 회랑. y 는 밟는 윗면, z0 은 뒤 끝이다.
# 앞 난간은 잘려 나갔다. 앞 모서리에는 난간 기둥을 자른 밑동만 남아 있다(stubs 는 그 x 들).
func gallery(x0: float, x1: float, y: float, z0: float, stubs: Array = [], seed_: int = 61) -> void:
	const THICK: float = 24.0
	_open(Vector3(x0, y, z0), Vector3(x1, y + THICK, 6.4), {"sides": "lrt"})
	k.block(Vector3(x0, y, z0), Vector3(x1, y + 5.0, 4.4), Kit.M.FLOOR, {"tint": CAST * 1.12, "b": Vector4(176.0, 0.30, 0.0, 0.0), "wear": 0.5, "r": 0.3, "seed": seed_, "takes": true})
	k.block(Vector3(x0, y + 4.0, z0), Vector3(x1, y + THICK, 4.4), Kit.M.CONCRETE, {"tint": CAST * 0.62, "b": Vector4(232.0, 400.0, 0.9, 0.9), "wear": 0.7, "r": 1.2, "seed": seed_ + 3, "takes": true})
	k.block(Vector3(x0, y + 0.4, 2.4), Vector3(x1, y + 7.0, 6.4), Kit.M.PAINT, {"tint": FRAME * 1.5, "wear": 0.45, "r": 0.6, "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	lip(x0, x1, y, 3.2, 6.9, 0.18)
	for x in stubs:
		k.block(Vector3(float(x) - 4.0, y + 8.0, 3.0), Vector3(float(x) + 4.0, y + 17.0, 6.2), Kit.M.PAINT, {"tint": FRAME * 1.2, "wear": 0.6, "r": 0.4})
	_shut()

# 회랑의 밑동을 받치는 네모 기둥. z 는 앞면이다.
func prop(x: float, y0: float, foot: float, z: float, half: float = 12.0, seed_: int = 5) -> void:
	k.solid(Vector3(x - half, y0, z - half * 2.0), Vector3(x + half, foot, z), Kit.M.CONCRETE, {"tint": CAST * 0.90, "b": Vector4(1000.0, 88.0, 0.6, 0.5), "wear": 0.5, "r": 1.4, "seed": seed_, "takes": true}, {"sides": "lr"})
	k.card(z + 0.6)
	k.block(Vector3(x - half - 1.0, foot - 11.0, z - 1.0), Vector3(x + half + 1.0, foot - SOLE, z + 0.8), Kit.M.PAINT, {"tint": FRAME, "wear": 0.4, "r": 0.3})
	k.uncard()

# 걸어서 오르내리는 쇠 계단. d 는 배치 자료의 "flights" 한 줄 [아래 x, 아래 y, 위 x, 위 y] 다. 디딤판의 자리는 판정(scripts/stage/Flight.gd)과 똑같다.
# 두 옆판은 층계를 따라 톱니 모양으로 잘려 있어서 옆에서 보아도 한 칸 한 칸이 또렷하다. 어둠 속에서 계단으로 읽히는 것은 옆판의 어두운 톱니와 그 위에 얹힌 밝은 디딤판 끝이다.
# 디딤판 사이는 어두운 판으로 막는다. 트인 것과 견주어 보니 뒤의 벽이 조각조각 비치지 않아서 한 칸 한 칸이 더 또렷하다.
# 요원은 z 0 을 걷고 방의 그림보다 늘 앞에 그려지므로 난간과 버팀 기둥은 뒤쪽에만 있다.
func stairs(d: Array, foot: float) -> void:
	const FRONT: float = 6.4
	const BACK: float = -56.4
	const REAR: float = -57.0    # 뒤 옆판과 난간의 깊이. 디딤판보다 뒤에 있어야 그 그림이 디딤판을 덮지 않는다
	const WEB: float = 14.0      # 코를 이은 선에서 옆판의 밑변까지의 높이
	var lo := Vector2(float(d[0]), float(d[1]))
	var hi := Vector2(float(d[2]), float(d[3]))
	var s: float = signf(hi.x - lo.x)
	var run_: float = absf(hi.x - lo.x) / float(Flight.STEPS)
	var rise: float = (lo.y - hi.y) / float(Flight.STEPS)
	for i in range(1, Flight.STEPS):
		var a: float = lo.x + run_ * float(i) * s
		var b: float = a + run_ * s
		var y: float = lo.y - rise * float(i)
		var old: float = sin(float(i) * 2.3 + lo.x)      # 칸마다 조금씩 다르게 바랬다
		var nose: Dictionary = plain(NOSE * (0.72 + 0.05 * old), {"r": 0.3})
		var x: float = a - s                              # 코는 1px 내민다
		_open(Vector3(minf(x, b), y, BACK), Vector3(maxf(x, b), y + 2.2, FRONT), {"sides": "t"})
		k.block(Vector3(minf(x, b), y, BACK), Vector3(maxf(x, b), y + 1.8, FRONT - 0.6), Kit.M.PLAIN, plain(COAT * (1.55 - 0.10 * old), {"r": 0.2, "takes": true}))
		k.block(Vector3(minf(x, a + s), y - 0.05, BACK), Vector3(maxf(x, a + s), y + 2.0, FRONT), Kit.M.PLAIN, nose)
		k.block(Vector3(minf(x, b - 0.3 * s), y - 0.05, FRONT - 1.6), Vector3(maxf(x, b - 0.3 * s), y + 2.2, FRONT), Kit.M.PLAIN, nose)
		_shut()
		# 디딤판 사이를 막은 판과 코의 앞면. 오르는 쪽에서만 보이므로 그쪽 눈으로 굽는다. 덩어리의 옆면으로 구우면 앞 테에 디딤판의 윗면까지 담겨, 반대쪽에서 볼 때 가시처럼 솟는다
		k.fold(Vector2(x, FRONT), Vector2(x, BACK), y, y + rise, clampf(x - 437.0 * s, float(k.view[0]), float(k.view[1])), -s)
		k.block(Vector3(minf(x - 0.05 * s, x + 0.5 * s), y, BACK), Vector3(maxf(x - 0.05 * s, x + 0.5 * s), y + 2.0, FRONT), Kit.M.PLAIN, nose)
		k.block(Vector3(minf(a, a + 1.2 * s), y + 1.6, BACK), Vector3(maxf(a, a + 1.2 * s), y + rise, FRONT - 1.0), Kit.M.PLAIN, plain(COAT * 0.6, {"r": 0.0}))
		k.unfold()
	# 옆판 둘. 밑변은 바닥에 닿는 데서 시작해 회랑의 옆면에서 끝난다
	var dir: Vector2 = (hi - lo).normalized()
	var up := Vector3(-absf(dir.y) * s, -absf(dir.x), 0.0)      # 옆판에 곧은 위쪽
	var deep: float = (WEB - rise + 0.5) * absf(dir.x)            # 톱니의 뿌리에서 밑변까지
	for z in [FRONT - 0.4, REAR]:
		var body: Dictionary = {"tint": FRAME * 0.80, "wear": 0.20, "r": 0.0, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": false}
		var from := Vector3(lo.x + (WEB / rise * run_) * s, lo.y, float(z) - 0.7)
		var to := Vector3(hi.x, hi.y + WEB, float(z) - 0.7)
		k.card(FRONT if float(z) > 0.0 else REAR)
		k.bar(Kit.S.BOX, from + up * deep * 0.5, to + up * deep * 0.5, deep * 0.5, 0.7, Kit.M.PAINT, body)
		for i in range(1, Flight.STEPS):
			var a: float = lo.x + run_ * float(i) * s
			var b: float = a + run_ * s
			var y: float = lo.y - rise * float(i)
			k.block(Vector3(minf(a, b), y + 1.6, float(z) - 1.4), Vector3(maxf(a, b), minf(y + rise + 0.1, foot), float(z)), Kit.M.PAINT, body)
		var toe: float = lo.x + run_ * 2.0 * s
		k.block(Vector3(minf(toe, from.x + 0.6 * s), foot - 4.0, float(z) - 1.4), Vector3(maxf(toe, from.x + 0.6 * s), foot, float(z)), Kit.M.PAINT, body)
		k.block(Vector3(minf(hi.x - 7.0 * s, hi.x), hi.y + rise + 1.6, float(z) - 1.4), Vector3(maxf(hi.x - 7.0 * s, hi.x), hi.y + 23.6, float(z)), Kit.M.PAINT, body)      # 회랑의 옆면을 무는 이음판
		if float(z) > 0.0:      # 밑변을 따라 접은 날개
			k.bar(Kit.S.BOX, from + up * 0.6, to + up * 0.6, 0.6, 1.1, Kit.M.PLAIN, plain(FRAME * 2.4, {"r": 0.2}))
		k.uncard()
	# 뒤쪽 난간. 첫 디딤판에서 시작해, 위 끝에서는 회랑 위의 짧은 기둥으로 끝난다
	var steel: Dictionary = {"takes": false}
	var tilt: float = (hi.y - lo.y) / (hi.x - lo.x)
	var x_low: float = lo.x + run_ * 1.6 * s
	var x_top: float = hi.x + 13.0 * s
	k.card(REAR)
	for i in [1, 6, 10, 15, 19]:
		var x: float = lo.x + run_ * (float(i) + 0.6) * s
		rod(Vector3(x, lo.y + tilt * (x - lo.x) - 34.0, REAR), Vector3(x, lo.y - rise * float(i), REAR), 1.2, FRAME * 1.25, Kit.M.PLAIN, steel)
	rod(Vector3(x_top, hi.y - 34.0, REAR), Vector3(x_top, hi.y, REAR), 1.2, FRAME * 1.25, Kit.M.PLAIN, steel)
	for e in [[34.0, 1.45], [18.0, 0.9]]:
		var h: float = float(e[0])
		rod(Vector3(x_low, lo.y + tilt * (x_low - lo.x) - h, REAR), Vector3(hi.x, hi.y - h, REAR), float(e[1]), FRAME * 1.35, Kit.M.PLAIN, steel)
		rod(Vector3(hi.x - 0.4 * s, hi.y - h, REAR), Vector3(x_top, hi.y - h, REAR), float(e[1]), FRAME * 1.35, Kit.M.PLAIN, steel)
	k.uncard()
	# 버팀 기둥 하나. 두 옆판을 받치는 가로보를 뒤에서 떠받친다
	var px: float = lerpf(lo.x, hi.x, 0.66)
	var py: float = lerpf(lo.y, hi.y, 0.66) + WEB
	k.solid(Vector3(px - 3.4, py - 1.0, BACK + 2.0), Vector3(px + 3.4, py + 6.0, FRONT - 3.4), Kit.M.PLAIN, plain(FRAME * 1.1, {"r": 0.2}), {"sides": "lr"})
	k.solid(Vector3(px - 3.4, py + 5.0, -51.0), Vector3(px + 3.4, foot, -44.0), Kit.M.PLAIN, plain(FRAME * 1.2, {"r": 0.3}), {"sides": "lr"})
	k.solid(Vector3(px - 8.0, foot - 2.0, -55.0), Vector3(px + 8.0, foot, -40.0), Kit.M.PLAIN, plain(FRAME * 1.1), {"sides": "t"})

# 뒤쪽 난간. 회랑의 뒤 끝에 선다.
func rail(x0: float, x1: float, y: float, z: float) -> void:
	p.railing(x0, x1, y, z, 34.0, 44.0, FRAME * 1.25, 1.35, true)

# ── 뒤에 숨는 운반 상자 ───────────────────────────────────────

# 어깨보다 높은 장비 상자. 판정과 크기가 같다. kind 0 골이 진 군용 상자, 1 모서리에 알루미늄을 두른 장비 상자, 2 쇠띠를 두른 나무 상자, 3 바람구멍이 난 철제 함.
# 바닥에는 받침이 있고 앞에 손잡이가 있다. 어둠 속에서도 덩어리로 읽히게 모서리 쇠를 몸보다 밝게 둔다.
func crate(x: float, foot: float, w: float, h: float, kind: int) -> void:
	const FAR: float = -44.0
	var a: float = x - w * 0.5
	var b: float = x + w * 0.5
	var top: float = foot - h
	var trim: Dictionary = {"tint": ALUM, "r": 0.8, "b": CLEAN, "wear": 0.1, "takes": false}
	var body: Color = [Color(0.112, 0.118, 0.098), Color(0.070, 0.072, 0.075), Color(0.225, 0.196, 0.152), Color(0.196, 0.202, 0.196)][kind]
	_open(Vector3(a, top, FAR), Vector3(b, foot, 0.0), {"sides": "lrt", "tol": 5.0})
	var low: float = foot - [5.0, 7.0, 6.0, 5.0][kind]
	match kind:
		0:
			k.block(Vector3(a + 1.6, top + 0.6, FAR + 1.6), Vector3(b - 1.6, low, -2.4), Kit.M.PLAIN, plain(body, {"takes": true, "r": 1.2}))
			for i in 6:
				var q: float = a + 6.0 + (w - 12.0) * float(i) / 5.0
				k.block(Vector3(q - 2.3, top + 5.0, -3.0), Vector3(q + 2.3, low - 2.0, -0.9), Kit.M.PLAIN, plain(body * 1.45, {"r": 0.9}))
			k.block(Vector3(a + 1.0, top + 19.4, -3.0), Vector3(b - 1.0, top + 21.4, -0.4), Kit.M.PLAIN, plain(body * 0.22))
			k.block(Vector3(a + 0.6, top + 16.4, -3.0), Vector3(b - 0.6, top + 19.4, -0.2), Kit.M.PLAIN, plain(body * 1.7))
			for q in [a + 13.0, b - 13.0]:
				k.block(Vector3(float(q) - 3.4, top + 13.0, -1.0), Vector3(float(q) + 3.4, top + 27.0, 0.0), Kit.M.GALV, trim)
			k.block(Vector3(x - 9.0, top + 35.0, -1.4), Vector3(x + 9.0, top + 44.0, -0.6), Kit.M.PLAIN, plain(body * 0.2))
			rod(Vector3(x - 8.0, top + 38.0, -0.9), Vector3(x + 8.0, top + 38.0, -0.9), 1.2, ALUM * 0.7, Kit.M.PLAIN, {"takes": false})
		1:
			k.block(Vector3(a + 1.4, top + 0.6, FAR + 1.4), Vector3(b - 1.4, low, -2.0), Kit.M.PLAIN, plain(body, {"takes": true}))
			for y in [top, top + 21.0, low - 3.4]:
				k.block(Vector3(a, float(y), -2.6), Vector3(b, float(y) + 3.4, -0.4), Kit.M.GALV, trim)
			for q in [a, b - 3.4]:
				k.block(Vector3(float(q), top, -2.6), Vector3(float(q) + 3.4, low, -0.3), Kit.M.GALV, trim)
				k.block(Vector3(float(q), top, FAR), Vector3(float(q) + 3.4, top + 3.0, 0.0), Kit.M.GALV, trim)
			for c in [Vector2(a + 3.4, top + 3.4), Vector2(b - 3.4, top + 3.4), Vector2(a + 3.4, low - 3.4), Vector2(b - 3.4, low - 3.4)]:
				k.put(Kit.S.BALL, Vector3((c as Vector2).x, (c as Vector2).y, -2.6), Vector3(4.2, 4.2, 2.6), Kit.M.GALV, trim.merged({"tint": ALUM * 0.8}, true))
			for q in [x - 17.0, x + 17.0]:      # 나비 걸쇠
				k.block(Vector3(float(q) - 5.0, top + 16.0, -1.0), Vector3(float(q) + 5.0, top + 29.0, -0.1), Kit.M.GALV, trim.merged({"tint": ALUM * 0.62}, true))
				k.block(Vector3(float(q) - 1.0, top + 18.0, -0.6), Vector3(float(q) + 1.0, top + 27.0, 0.3), Kit.M.PLAIN, plain(FRAME * 0.6))
			k.block(Vector3(x - 10.0, top + 37.0, -1.8), Vector3(x + 10.0, top + 47.0, -0.8), Kit.M.PLAIN, plain(ALUM * 0.42))
			rod(Vector3(x - 8.0, top + 40.5, -0.9), Vector3(x + 8.0, top + 40.5, -0.9), 1.3, FRAME * 0.8, Kit.M.PLAIN, {"takes": false})
		2:
			for i in 5:
				var t: float = lerpf(top + 0.4, low, float(i) / 5.0)
				k.block(Vector3(a + 0.8, t, FAR + 0.8), Vector3(b - 0.8, t + (low - top) / 5.0 - 0.9, -2.0), Kit.M.WOOD, {"tint": body * (1.0 + 0.12 * sin(float(i) * 2.4)), "r": 0.4, "seed": 40 + i})
			k.block(Vector3(a + 2.0, top + 1.0, FAR + 2.0), Vector3(b - 2.0, low - 0.6, -3.2), Kit.M.PLAIN, plain(body * 0.18))
			for q in [a, b - 8.4]:
				k.block(Vector3(float(q), top, -2.4), Vector3(float(q) + 8.4, low, -0.6), Kit.M.WOOD, {"tint": body * 1.16, "r": 0.4, "seed": 47})
			for q in [x - 11.0, x + 13.0]:      # 쇠띠
				k.block(Vector3(float(q) - 1.7, top - 0.2, FAR), Vector3(float(q) + 1.7, low, -0.1), Kit.M.PLAIN, plain(FRAME * 0.9))
			for i in 3:
				k.block(Vector3(a, top - 0.2, FAR + 15.0 * float(i)), Vector3(b, top + 1.4, FAR + 13.6 + 15.0 * float(i)), Kit.M.WOOD, {"tint": body * 1.1, "r": 0.4, "seed": 50 + i})
		3:
			k.block(Vector3(a, top, FAR), Vector3(b, low, -1.2), Kit.M.PAINT, {"tint": body, "wear": 0.34, "r": 1.6, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true})
			k.block(Vector3(a + 5.0, top + 6.0, -2.0), Vector3(x + 5.0, low - 7.0, -0.5), Kit.M.PAINT, {"tint": body * 1.18, "wear": 0.3, "r": 0.8, "b": Vector4(0.4, 0.0, 0.0, 0.0)})
			for i in 7:
				k.block(Vector3(a + 10.0, top + 12.0 + 5.0 * float(i), -1.0), Vector3(x, top + 14.6 + 5.0 * float(i), -0.2), Kit.M.PLAIN, plain(body * 0.20))
			k.block(Vector3(x + 9.0, top + 6.0, -2.0), Vector3(b - 4.0, low - 7.0, -0.5), Kit.M.PAINT, {"tint": body * 0.86, "wear": 0.4, "r": 0.8, "b": Vector4(0.5, 0.0, 0.0, 0.0)})
			rod(Vector3(b - 9.0, top + 22.0, -0.2), Vector3(b - 9.0, top + 36.0, -0.2), 1.2, ALUM * 0.8, Kit.M.PLAIN, {"takes": false})
			for q in [a + 4.0, b - 4.0]:
				disc(Vector3(float(q), top + 3.4, -0.6), 1.3, 0.5, Kit.M.PLAIN, plain(ALUM * 0.6))
	# 받침. 지게차의 발이 드나드는 자리가 검게 비어 있다
	k.block(Vector3(a + 1.0, low, FAR + 2.0), Vector3(b - 1.0, foot - SOLE, -5.0), Kit.M.PLAIN, plain(FRAME * 0.20))
	for q in [a + 1.0, x - 5.0, b - 11.0]:
		k.block(Vector3(float(q), low, FAR + 1.0), Vector3(float(q) + 10.0, foot - SOLE, -1.0), Kit.M.PLAIN, plain(FRAME * 0.9))
	lip(a, b, top, 2.2, 0.5, 0.12)
	_shut()

# ── 등 ────────────────────────────────────────────────────

# 매단 갓등. 게임이 갓의 입에서 y+1 부터 y+5 까지를 켜진 빛으로 덧그리므로 여기에는 갓과 줄만 둔다. at 은 등의 자리, top 은 매단 곳의 높이다.
func hang_lamp(at: Vector2, top: float) -> void:
	k.card(0.0)
	k.put(Kit.S.CONE, Vector3(at.x, at.y - 5.0, 0.0), Vector3(17.0, 7.0, 17.0), Kit.M.PLAIN, plain(FRAME * 0.9, {"a": Vector4(5.4, 17.0, 0.8, 0.0)}))
	k.put(Kit.S.TUBE, Vector3(at.x, at.y + 1.4, 0.0), Vector3(17.2, 0.8, 17.2), Kit.M.PLAIN, plain(FRAME * 2.6, {"a": Vector4(1.0, 0.0, 0.0, 0.0)}))
	k.put(Kit.S.CYL, Vector3(at.x, at.y - 14.0, 0.0), Vector3(4.2, 2.6, 4.2), Kit.M.PLAIN, plain(FRAME * 1.2))
	if at.y - top < 40.0:
		k.put(Kit.S.CYL, Vector3(at.x, (at.y - 16.0 + top) * 0.5, 0.0), Vector3(1.8, maxf(0.6, (at.y - 16.0 - top) * 0.5 + 0.6), 1.8), Kit.M.PLAIN, plain(FRAME * 1.4))
	else:
		k.put(Kit.S.CYL, Vector3(at.x, at.y - 19.0, 0.0), Vector3(1.9, 3.4, 1.9), Kit.M.PLAIN, plain(FRAME * 1.6))
		k.bar(Kit.S.CYL, Vector3(at.x, top, 0.0), Vector3(at.x, at.y - 21.0, 0.0), 1.05, 1.05, Kit.M.PLAIN, plain(FRAME * 0.9))
	k.uncard()

# 그 등이 비추는 빛. half 는 바닥에 고이는 빛의 반너비, full 은 바닥 한가운데가 받는 세기다.
func shine(at: Vector2, foot: float, half: float, full: float, group: int) -> void:
	var d: float = foot - at.y - 4.0
	var a: float = rad_to_deg(atan(half / d))
	k.rect_light(Vector3(at.x, at.y + 4.0, 0.0), Vector3(10.0, 0.0, 0.0), Vector3(0.0, 0.0, 10.0), Vector3(0.0, 1.0, 0.0), WARM, full * d * d / 400.0, a * 0.94, minf(a * 1.5, 84.0), group)

# ── 꺼진 상황판 ─────────────────────────────────────────────

# 벽을 통째로 차지한 계통 상황판. 손바닥만 한 조각을 끼워 만든 판에 굵은 선과 기호로 시설의 계통이 그려져 있고, 자리마다 작은 등이 박혀 있다. 모두 꺼졌다.
# r 은 판의 네모, z 는 앞면이다. holes 는 조각이 떨어져 나간 칸 [가로 몇째, 세로 몇째] 들이다.
const CELL: float = 40.0
func mimic(r: Rect2, z: float, holes: Array) -> void:
	var a: Vector2 = r.position
	var b: Vector2 = r.end
	k.solid(Vector3(a.x - 13.0, a.y - 13.0, z - 26.0), Vector3(b.x + 13.0, b.y + 13.0, z - 2.0), Kit.M.PLAIN, plain(FRAME * 0.8), {"sides": "lrt"})
	k.card(z)
	k.block(Vector3(a.x, a.y, z - 3.0), Vector3(b.x, b.y, z), Kit.M.TILE, {"tint": TILED, "b": Vector4(CELL, CELL, 0.18, -0.7), "r": 0.0, "takes": true, "seed": 83})
	for e in [[a.x - 13.0, a.y - 13.0, b.x + 13.0, a.y], [a.x - 13.0, b.y, b.x + 13.0, b.y + 13.0], [a.x - 13.0, a.y, a.x, b.y], [b.x, a.y, b.x + 13.0, b.y]]:
		k.block(Vector3(float(e[0]), float(e[1]), z - 4.0), Vector3(float(e[2]), float(e[3]), z + 3.0), Kit.M.PLAIN, plain(FRAME * 1.5))
	for e in holes:
		var at: Vector2 = a + Vector2(float(e[0]), float(e[1])) * CELL
		k.block(Vector3(at.x + 1.0, at.y + 1.0, z - 1.0), Vector3(at.x + CELL - 1.0, at.y + CELL - 1.0, z + 0.6), Kit.M.PLAIN, plain(FRAME * 0.16))
		for i in 3:
			var q: float = at.x + 9.0 + 10.0 * float(i)
			k.bar(Kit.S.CYL, Vector3(q, at.y + 6.0, z + 1.2), Vector3(q + 4.0 * sin(float(i) * 2.0 + at.x), at.y + 24.0 + 8.0 * float(i % 2), z + 2.0), 0.7, 0.7, Kit.M.PLAIN, plain(FRAME * 1.6))
	k.uncard()

# 상황판에 붙인 선. pts 는 판의 왼쪽 위에서 잰 칸의 자리(CELL 의 배수)다.
func trace(r: Rect2, z: float, pts: Array, tint: Color, w: float = 2.6) -> void:
	k.card(z + 0.9)
	for i in pts.size() - 1:
		var p0: Vector2 = r.position + (pts[i] as Vector2) * CELL
		var p1: Vector2 = r.position + (pts[i + 1] as Vector2) * CELL
		if absf(p0.x - p1.x) > 1.0 and absf(p0.y - p1.y) > 1.0:
			k.bar(Kit.S.BOX, Vector3(p0.x, p0.y, z + 0.2), Vector3(p1.x, p1.y, z + 0.2), w, 0.6, Kit.M.PLAIN, plain(tint, {"r": 0.2}))
			continue
		k.block(Vector3(minf(p0.x, p1.x) - w, minf(p0.y, p1.y) - w, z - 0.4), Vector3(maxf(p0.x, p1.x) + w, maxf(p0.y, p1.y) + w, z + 0.9), Kit.M.PLAIN, plain(tint, {"r": 0.2}))
	k.uncard()

# 상황판의 기호. kind 0 이름표처럼 빈 네모, 1 속이 찬 네모(차단기), 2 꺼진 등, 3 둥근 계기
func symbol(r: Rect2, z: float, at: Vector2, kind: int, s: float, tint: Color) -> void:
	var c: Vector2 = r.position + at * CELL
	k.card(z + 1.6)
	match kind:
		0:
			k.block(Vector3(c.x - s, c.y - s * 0.62, z), Vector3(c.x + s, c.y + s * 0.62, z + 1.2), Kit.M.PLAIN, plain(tint, {"r": 0.2}))
			k.block(Vector3(c.x - s + 2.8, c.y - s * 0.62 + 2.8, z), Vector3(c.x + s - 2.8, c.y + s * 0.62 - 2.8, z + 1.6), Kit.M.PLAIN, plain(TILED * 0.92, {"r": 0.2}))
		1:
			k.block(Vector3(c.x - s, c.y - s, z), Vector3(c.x + s, c.y + s, z + 1.8), Kit.M.PLAIN, plain(tint, {"r": 0.4}))
			_dead(Vector3(c.x, c.y, z + 2.0), s * 0.42)
		2:
			disc(Vector3(c.x, c.y, z + 0.6), s, 0.9, Kit.M.PLAIN, plain(tint, {"r": 0.2}))
			_dead(Vector3(c.x, c.y, z + 1.6), s * 0.66)
		3:
			disc(Vector3(c.x, c.y, z + 1.2), s, 1.6, Kit.M.PLAIN, plain(FRAME * 0.8, {"r": 0.4}))
			disc(Vector3(c.x, c.y, z + 1.6), s - 2.0, 1.6, Kit.M.PLAIN, plain(NOSE * 0.8, {"r": 0.2}))
			var turn: float = -0.9 + 1.7 * absf(sin(c.x * 0.7 + c.y))
			k.bar(Kit.S.BOX, Vector3(c.x, c.y + 2.0, z + 3.4), Vector3(c.x + sin(turn) * s * 0.7, c.y - cos(turn) * s * 0.7, z + 3.4), 0.7, 0.4, Kit.M.PLAIN, plain(FRAME * 0.3))
	k.uncard()

# 꺼진 표시등
func _dead(at: Vector3, r: float) -> void:
	k.put(Kit.S.BALL, at, Vector3(r, r, r * 0.6), Kit.M.PLAIN, plain(FRAME * 0.55, {"r": 0.1}))

# ── 벽에 난 것 ─────────────────────────────────────────────

# 사무실의 철문 한 짝. 문틀과 손잡이, 발로 차는 데의 쇠판, 작은 유리가 있다. open 이면 문이 조금 열려 속이 검게 보인다.
func office_door(x: float, foot: float, z: float, tint: Color, open: bool = false) -> void:
	const W: float = 17.0
	const H: float = 68.0
	k.card(z + 1.6)
	k.block(Vector3(x - W - 4.0, foot - H - 4.0, z - 2.0), Vector3(x + W + 4.0, foot - SOLE, z + 1.6), Kit.M.PLAIN, plain(FRAME * 1.5))
	if open:
		k.block(Vector3(x - W, foot - H, z - 1.0), Vector3(x + W, foot - SOLE, z + 1.8), Kit.M.PLAIN, plain(FRAME * 0.10))
	var a: float = x - W + (9.0 if open else 0.0)
	k.block(Vector3(a, foot - H, z - 1.0), Vector3(x + W, foot - 1.4, z + 2.4), Kit.M.PLAIN, plain(tint, {"r": 0.4, "takes": true}))
	k.block(Vector3(a + 2.0, foot - 13.0, z + 1.0), Vector3(x + W - 2.0, foot - 3.0, z + 2.9), Kit.M.GALV, {"tint": ALUM * 0.6, "b": CLEAN, "wear": 0.2, "r": 0.2, "takes": false})
	k.block(Vector3(x + 1.0, foot - H + 9.0, z + 1.0), Vector3(x + W - 5.0, foot - H + 28.0, z + 2.8), Kit.M.PLAIN, plain(FRAME * 0.5))
	k.block(Vector3(a + 3.0, foot - 36.0, z + 2.0), Vector3(a + 9.0, foot - 34.2, z + 4.4), Kit.M.PLAIN, plain(ALUM * 0.9))
	k.uncard()

# 서류함 여러 개. 서랍 네 단이고 n 개가 나란히 붙어 있다. pulled 는 서랍이 빠져나온 [몇째 함, 몇째 단] 들이다.
func files(x0: float, n: int, foot: float, z: float, tint: Color, pulled: Array = []) -> void:
	const W: float = 15.0
	const H: float = 43.0
	for i in n:
		var a: float = x0 + (W + 0.8) * float(i)
		_open(Vector3(a, foot - H, z - 22.0), Vector3(a + W, foot - SOLE, z), {"sides": "lrt", "tol": 9.0})
		k.block(Vector3(a, foot - H, z - 22.0), Vector3(a + W, foot - SOLE, z - 1.0), Kit.M.PLAIN, plain(tint * (1.0 + 0.08 * sin(float(i) * 2.7)), {"takes": true}))
		for j in 4:
			var y: float = foot - H + 1.4 + 10.3 * float(j)
			var out: float = 6.0 if pulled.has([i, j]) else 0.0
			k.block(Vector3(a + 0.9, y + 0.4, z - 2.0), Vector3(a + W - 0.9, y + 9.3, z + out), Kit.M.PLAIN, plain(tint * 1.26))
			k.block(Vector3(a + 5.0, y + 3.0, z + out - 0.4), Vector3(a + W - 5.0, y + 4.6, z + out + 0.8), Kit.M.PLAIN, plain(FRAME * 0.5))
		_shut()

# ── 기계 ──────────────────────────────────────────────────

# 세로로 선 압력 용기. 위아래가 둥글고 다리로 섰다. y0 과 y1 은 몸통의 위아래, seams_ 는 용접한 띠의 높이들이다.
func vessel(x: float, z: float, r: float, y0: float, y1: float, foot: float, tint: Color, seams_: Array = []) -> void:
	var skin_: Dictionary = {"tint": tint, "r": 0.0, "b": Vector4(0.16, 0.10, 0.0, 0.0), "takes": true, "seed": int(x) % 97}
	k.ring(x, z, r + 2.0, y0 - r * 0.6, y1 + r * 0.5, true)
	k.put(Kit.S.CYL, Vector3(x, (y0 + y1) * 0.5, z), Vector3(r, (y1 - y0) * 0.5, r), Kit.M.PLAIN, skin_)
	k.put(Kit.S.BALL, Vector3(x, y0, z), Vector3(r, r * 0.5, r), Kit.M.PLAIN, skin_)
	k.put(Kit.S.BALL, Vector3(x, y1, z), Vector3(r, r * 0.4, r), Kit.M.PLAIN, skin_)
	for y in seams_:
		k.put(Kit.S.TUBE, Vector3(x, float(y), z), Vector3(r + 1.2, 1.7, r + 1.2), Kit.M.PLAIN, plain(tint * 0.72, {"a": Vector4(1.6, 0.0, 0.0, 0.0)}))
	k.unfold()
	k.card(z)      # 높이 뛰어 위에서 내려다보면 둥근 머리의 윗면이 감아 구운 그림에서 빠진다. 같은 머리를 뒤에 한 장 더 받친다
	k.put(Kit.S.BALL, Vector3(x, y0, z), Vector3(r, r * 0.5, r), Kit.M.PLAIN, skin_)
	k.uncard()
	for q in [-0.72, 0.72]:
		k.solid(Vector3(x + r * float(q) - 5.0, y1 - 8.0, z + r * 0.42 - 8.0), Vector3(x + r * float(q) + 5.0, foot - SOLE, z + r * 0.42 + 2.0), Kit.M.PLAIN, plain(FRAME * 1.6), {"sides": "lr"})

# 용기에 단 맨홀. 볼트로 조인 둥근 뚜껑과 경첩, 드는 손잡이다. y 는 가운데, z 는 용기의 앞면이다.
func manhole(x: float, y: float, z: float, r: float, tint: Color) -> void:
	k.card(z + 3.0)
	k.put(Kit.S.CYL, Vector3(x, y, z - 1.0), Vector3(r, 5.0, r), Kit.M.PLAIN, plain(tint * 0.7, {"rot": Vector3(90.0, 0.0, 0.0)}))
	k.put(Kit.S.CYL, Vector3(x, y, z + 4.6), Vector3(r + 3.0, 1.6, r + 3.0), Kit.M.PLAIN, plain(tint * 1.12, {"rot": Vector3(90.0, 0.0, 0.0), "takes": true}))
	for i in 12:
		var t: float = TAU * (float(i) + 0.5) / 12.0
		k.put(Kit.S.CYL, Vector3(x + cos(t) * r, y + sin(t) * r, z + 6.6), Vector3(1.5, 0.9, 1.5), Kit.M.PLAIN, plain(FRAME * 1.4, {"rot": Vector3(90.0, 0.0, 0.0)}))
	k.block(Vector3(x - r - 7.0, y - 5.0, z - 2.0), Vector3(x - r + 1.0, y + 5.0, z + 5.0), Kit.M.PLAIN, plain(FRAME * 1.8))
	rod(Vector3(x - 6.0, y + r * 0.45, z + 7.4), Vector3(x + 6.0, y + r * 0.45, z + 7.4), 1.2, ALUM * 0.8, Kit.M.PLAIN, {"takes": false})
	k.uncard()

# ── 살림 ──────────────────────────────────────────────────

# 관제실의 책상. 앉은 사람의 등 뒤에서 본 모습이라 서랍과 무릎이 드는 칸, 책상 위의 꺼진 화면이 보인다. z 는 이쪽 끝이다.
# sets 는 화면 [x, 반 너비] 들, papers 는 흩어진 종이 [x, 책상 앞 끝에서 물러난 만큼, 각도] 들이다.
func desk(x0: float, x1: float, foot: float, z: float, sets: Array, papers: Array = []) -> void:
	const HIGH: float = 40.0
	const DEEP: float = 52.0
	var y: float = foot - HIGH
	var top: Color = Color(0.300, 0.298, 0.280)
	k.solid(Vector3(x0 + 2.0, y + 3.0, z - DEEP), Vector3(x1 - 2.0, foot - SOLE, z - DEEP + 3.0), Kit.M.PLAIN, plain(COAT * 0.62), {"sides": ""})
	for a in [x0 + 3.0, x1 - 35.0]:
		_open(Vector3(float(a), y + 3.0, z - DEEP + 4.0), Vector3(float(a) + 32.0, foot - SOLE, z - 3.0), {"sides": "lr"})
		k.block(Vector3(float(a), y + 3.0, z - DEEP + 4.0), Vector3(float(a) + 32.0, foot - SOLE, z - 5.0), Kit.M.PLAIN, plain(COAT * 0.8))
		for i in 3:
			var q: float = y + 5.0 + 11.4 * float(i)
			k.block(Vector3(float(a) + 1.0, q, z - 6.0), Vector3(float(a) + 31.0, q + 10.4, z - 3.4), Kit.M.PLAIN, plain(COAT * 1.9))
			k.block(Vector3(float(a) + 10.0, q + 2.6, z - 4.0), Vector3(float(a) + 22.0, q + 4.2, z - 2.8), Kit.M.PLAIN, plain(FRAME * 0.8))
		_shut()
	_open(Vector3(x0, y, z - DEEP), Vector3(x1, y + 3.4, z), {"sides": "lrt"})
	k.block(Vector3(x0, y, z - DEEP), Vector3(x1, y + 3.4, z), Kit.M.PLAIN, plain(top, {"takes": true, "r": 0.8}))
	for e in papers:
		k.put(Kit.S.BOX, Vector3(float(e[0]), y - 0.1, z - float(e[1])), Vector3(5.0, 0.3, 7.0), Kit.M.PLAIN, plain(NOSE * 1.1, {"rot": Vector3(0.0, float(e[2]), 0.0), "r": 0.1}))
	for e in sets:
		k.block(Vector3(float(e[0]) - 12.0, y - 1.4, z - 15.0), Vector3(float(e[0]) + 12.0, y + 0.4, z - 6.0), Kit.M.PLAIN, plain(COAT * 0.9))      # 자판
	_shut()
	for e in sets:
		var x: float = float(e[0])
		var w: float = float(e[1])
		var at: float = z - 25.0
		_open(Vector3(x - w, y - 4.0 - w * 1.46, at - 20.0), Vector3(x + w, y, at + 0.4), {"sides": "lr"})
		k.block(Vector3(x - 8.0, y - 4.0, at - 16.0), Vector3(x + 8.0, y, at - 2.0), Kit.M.PLAIN, plain(COAT * 0.8))
		k.block(Vector3(x - w, y - 4.0 - w * 1.46, at - 20.0), Vector3(x + w, y - 4.0, at), Kit.M.PLAIN, plain(Color(0.250, 0.246, 0.226), {"r": 2.4}))
		k.block(Vector3(x - w + 3.4, y - w * 1.46, at - 1.0), Vector3(x + w - 3.4, y - 9.0, at + 0.4), Kit.M.STEEL, {"tint": Color(0.030, 0.033, 0.034), "b": Vector4(-0.9, 0.0, 0.0, 0.0), "r": 0.3, "takes": false})
		_shut()

# 접는 쇠의자. 앉는 판과 등판, 다리 넷이다. dir 이 1 이면 오른쪽을 보고, -1 이면 왼쪽을 본다.
func folding_chair(x: float, foot: float, z: float, dir: float, tint: Color) -> void:
	k.card(z)
	for e in [-8.0, 8.0]:
		var q: float = z + float(e)
		rod(Vector3(x - 8.0 * dir, foot - 29.0, q), Vector3(x + 7.0 * dir, foot, q), 1.05, tint * 0.6, Kit.M.PLAIN, {"takes": false})
		rod(Vector3(x + 7.0 * dir, foot - 15.0, q), Vector3(x - 8.0 * dir, foot, q), 1.05, tint * 0.6, Kit.M.PLAIN, {"takes": false})
	k.put(Kit.S.BOX, Vector3(x + 0.5 * dir, foot - 15.4, z), Vector3(8.0, 1.1, 7.8), Kit.M.PLAIN, plain(tint, {"rot": Vector3(0.0, 0.0, -3.0 * dir)}))
	k.put(Kit.S.BOX, Vector3(x - 7.6 * dir, foot - 26.0, z), Vector3(1.0, 4.6, 7.8), Kit.M.PLAIN, plain(tint, {"rot": Vector3(0.0, 0.0, -27.0 * dir)}))
	k.uncard()

# 열어 둔 공구함과 그 앞에 놓인 렌치
func toolbox(x: float, foot: float, z: float) -> void:
	_open(Vector3(x - 12.0, foot - 11.0, z - 10.0), Vector3(x + 12.0, foot - SOLE, z), {"sides": "lrt"})
	k.block(Vector3(x - 12.0, foot - 11.0, z - 10.0), Vector3(x + 12.0, foot - SOLE, z), Kit.M.PLAIN, plain(COAT * 1.5))
	k.block(Vector3(x - 10.6, foot - 11.4, z - 8.6), Vector3(x + 10.6, foot - 6.0, z - 1.4), Kit.M.PLAIN, plain(FRAME * 0.3))
	for i in 3:
		k.block(Vector3(x - 9.0 + 6.0 * float(i), foot - 12.0, z - 7.0), Vector3(x - 5.6 + 6.0 * float(i), foot - 9.0, z - 2.4), Kit.M.PLAIN, plain(ALUM * (0.9 - 0.2 * float(i))))
	_shut()
	k.card(z - 11.0)
	k.block(Vector3(x - 12.0, foot - 21.0, z - 12.0), Vector3(x + 12.0, foot - 11.0, z - 10.4), Kit.M.PLAIN, plain(COAT * 1.2))
	k.uncard()

# 벽에 붙은 바람구멍. 쇠틀 속에 비스듬한 살이 늘어서 있고 속은 깜깜하다.
func vent(x0: float, x1: float, y0: float, y1: float, z: float, tint: Color) -> void:
	k.card(z + 1.4)
	k.block(Vector3(x0 - 5.0, y0 - 5.0, z - 1.0), Vector3(x1 + 5.0, y1 + 5.0, z + 1.4), Kit.M.PLAIN, plain(FRAME * 1.5))
	k.block(Vector3(x0, y0, z - 1.0), Vector3(x1, y1, z + 1.6), Kit.M.PLAIN, plain(FRAME * 0.16))
	k.put(Kit.S.SLATS, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z + 3.0), Vector3((x1 - x0) * 0.5, (y1 - y0) * 0.5, 2.4), Kit.M.PLAIN, plain(tint, {"a": Vector4(8.0, 1.1, 0.9, 0.0)}))
	k.uncard()

# 게시판. 나무틀 속에 빈 종이 몇 장이 압정으로 꽂혀 있다. sheets 는 [x, y, 너비, 높이] 들이다.
func notice(x0: float, x1: float, y0: float, y1: float, z: float, sheets: Array) -> void:
	k.card(z + 1.6)
	k.block(Vector3(x0 - 2.6, y0 - 2.6, z - 1.0), Vector3(x1 + 2.6, y1 + 2.6, z + 2.2), Kit.M.WOOD, {"tint": Color(0.150, 0.128, 0.100), "r": 0.4, "seed": 3})
	k.block(Vector3(x0, y0, z - 1.0), Vector3(x1, y1, z + 2.5), Kit.M.PLAIN, plain(Color(0.190, 0.165, 0.128)))
	for e in sheets:
		k.block(Vector3(float(e[0]), float(e[1]), z + 2.0), Vector3(float(e[0]) + float(e[2]), float(e[1]) + float(e[3]), z + 2.9), Kit.M.PLAIN, plain(NOSE * (0.8 + 0.2 * absf(sin(float(e[0])))), {"r": 0.1}))
	k.uncard()

# ── 바닥 밑 ───────────────────────────────────────────────

# 바닥판 밑의 낮은 틈. 콘크리트 갈빗대가 판을 받치고, 그 사이로 관 두 줄이 지나간다. 관은 갈빗대에 뚫은 구멍을 지난다.
func crawlway(map: Dictionary, thick: float, ribs_: Array, fill_: int) -> void:
	var gy: float = MapData.ground_y(map)
	var wide: float = (map["world_size"] as Vector2).x
	var y0: float = gy + thick
	var was: String = k.zone
	k.zone = "low"
	k.card(-150.0)
	k.block(Vector3(-460.0, y0 - 6.0, -160.0), Vector3(wide + 460.0, gy + 420.0, -150.0), Kit.M.PLAIN, plain(FRAME * 0.36))
	k.uncard()
	for x in ribs_:
		k.solid(Vector3(float(x) - 17.0, y0 - 4.0, -150.0), Vector3(float(x) + 17.0, gy + 420.0, -20.0), Kit.M.CONCRETE, cast_(0.34, 19, Vector2(400.0, 96.0)), {"sides": "lr"})
	for e in [[y0 + 26.0, 11.0, -78.0], [y0 + 58.0, 6.5, -64.0]]:
		p.pipe(Vector3(-460.0, float(e[0]), float(e[2])), Vector3(wide + 460.0, float(e[0]), float(e[2])), float(e[1]), COAT * 0.7, 212.0, 0.3)
	for i in int(ceilf((wide + 920.0) / 293.4)) + 1:
		k.rect_light(Vector3(-460.0 + 293.4 * float(i), y0 + 18.0, 64.0), Vector3(146.7, 0.0, 0.0), Vector3(0.0, 9.4, 3.5), Vector3(0.0, 0.35, -0.94), EVEN, 1.5, 46.0, 64.0, fill_)
	k.zone = was
