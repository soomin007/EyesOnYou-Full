extends "res://tools/bake/Carve.gd"

# 위에서 떨어지는 것들. 천장에서 떨어지는 콘크리트 덩이와 그것이 깨진 조각, SENTINEL 이 떨어뜨리는 폭탄과 쏘는 미사일을 한 조각씩 찍는다. Devices.gd 의 fall 이 부른다.
# 게임에서는 scripts/FallingDebris.gd, Bomb.gd, BossMissile.gd 가 쓴다.
#
# 덩이는 구르며 떨어지므로 앞으로 넘어가는 모습을 한 바퀴의 반만큼(STEPS 장) 찍는다. 나머지 반 바퀴는 그림을 위아래로 뒤집어 쓴다. 앞으로 180도 돈 덩이의 윤곽은
# 처음 윤곽을 위아래로 뒤집은 것과 같아서 이어진다. 화면 안에서 도는 것은 게임이 노드를 돌려서 보탠다.
# 위아래의 넓은 면은 거푸집에 닿았던 매끈한 바닥판이고 둘레는 쪼개진 자리다. 쪼개진 면에는 자갈이 박혀 있고 철근이 끊겨 나와 있다.

const CHUNK: int = 51                               # device_shape.comp
const STEPS: int = 8
const RAW := Color(0.360, 0.345, 0.318)             # 막 깨진 콘크리트. 때가 타지 않아 벽보다 밝고 조금 누렇다
const STUB := Color(0.250, 0.150, 0.090)            # 끊긴 철근의 녹
# 덩이의 반 크기(가로, 두께, 앞뒤). 판정의 반지름(FallingDebris.CHUNK_R) 20 과 눈에 같아 보이게 맞춘다
const SIZES: Array[Vector3] = [Vector3(21.0, 11.5, 18.0), Vector3(18.5, 14.5, 16.5), Vector3(22.5, 9.0, 16.0)]
# 덩이마다 철근 [둘레를 도는 각도, 두께 방향의 높이, 밖으로 나온 길이, 끝이 휜 정도]
const BARS: Array = [
	[[14.0, -2.0, 8.0, 5.0], [38.0, -2.5, 5.0, -3.0], [196.0, -2.0, 7.0, 4.0], [282.0, 1.5, 6.0, -5.0]],
	[[-22.0, 3.0, 7.0, -6.0], [160.0, 3.0, 9.0, 6.0], [88.0, -1.0, 5.0, 3.0]],
	[[4.0, 0.0, 10.0, 7.0], [28.0, 0.4, 6.0, 2.0], [176.0, 0.0, 9.0, -6.0], [208.0, 0.6, 5.0, 4.0], [96.0, -0.8, 6.0, 5.0]],
]
const BITS: Array[Vector3] = [Vector3(8.2, 4.6, 6.4), Vector3(6.6, 3.4, 5.4), Vector3(5.2, 4.0, 4.6), Vector3(7.2, 2.6, 5.6), Vector3(4.0, 2.4, 3.6), Vector3(3.0, 2.2, 2.8)]
const IRON_D := Color(0.060, 0.062, 0.068)
const BAND := Color(0.330, 0.040, 0.022)            # 폭약에 두른 붉은 띠

func chunk(kind: int, step: int) -> void:
	org = HERE
	var lean := Basis(Vector3(0.0, 0.0, 1.0), deg_to_rad([-7.0, 9.0, -4.0][kind]))
	turn = Basis(Vector3(1.0, 0.0, 0.0), PI * float(step) / float(STEPS) + deg_to_rad(12.0)) * lean
	_lump(SIZES[kind], 3 + kind * 7, 1.5)
	for e in BARS[kind]:
		_stub(SIZES[kind], float(e[0]), float(e[1]), float(e[2]), float(e[3]), 1.25)

func bit(kind: int) -> void:
	org = HERE
	turn = Basis.from_euler(Vector3(deg_to_rad(24.0 + 31.0 * float(kind)), deg_to_rad(47.0 * float(kind)), deg_to_rad(13.0 * float(kind))))
	_lump(BITS[kind], 40 + kind * 5, 0.8)
	if kind == 0 or kind == 3:
		_stub(BITS[kind], 20.0, 0.0, 5.0, 3.0, 0.9)

func _lump(half: Vector3, key: int, rough: float) -> void:
	_put(CHUNK, Vector3.ZERO, half, Kit.M.CONCRETE, {"tint": RAW, "wear": 0.9, "b": Vector4(0.0, 0.0, 0.35, 0.2), "r": 0.6, "a": Vector4(rough, 3.2, 0.0, 0.0), "seed": key, "takes": true})

# 쪼개진 면에서 나온 철근 한 토막. 끝이 휘어 있다
func _stub(half: Vector3, deg: float, y: float, out: float, bend: float, r: float) -> void:
	var dirv := Vector3(cos(deg_to_rad(deg)), 0.0, sin(deg_to_rad(deg)))
	var edge: float = 0.72 * (Vector3(dirv.x * half.x, 0.0, dirv.z * half.z)).length()
	var a := dirv * edge * 0.5 + Vector3(0.0, y, 0.0)
	var b := dirv * (edge + out * 0.55) + Vector3(0.0, y + bend * 0.15, 0.0)
	var c := dirv * (edge + out) + Vector3(0.0, y + bend, 0.0)
	_rod(a, b, r, STUB, Kit.M.RUST)
	_put(Kit.S.BALL, b, Vector3(r, r, r), Kit.M.RUST, {"tint": STUB})
	_rod(b, c, r, STUB * 1.2, Kit.M.RUST)

# 폭탄. 앞이 +x 다. 뭉툭한 쇠 머리와 붉은 띠, 네 갈래 꼬리날개. 띠 앞의 유리가 신관의 등이다
func shell(_n: int) -> void:
	org = HERE
	turn = Basis(Vector3(1.0, 0.0, 0.0), deg_to_rad(38.0)) * Basis(Vector3(0.0, 1.0, 0.0), deg_to_rad(14.0))
	_put(Kit.S.BALL, Vector3(4.6, 0.0, 0.0), Vector3(8.4, 7.4, 7.4), Kit.M.PAINT, {"tint": IRON_D * 1.5, "wear": 0.24, "b": Vector4(0.6, 0.0, 0.0, 0.0), "takes": true, "seed": 201})
	_roll(Vector3(-0.6, 0.0, 0.0), 7.5, 5.4, Kit.M.PAINT, {"tint": IRON_D * 1.5, "wear": 0.24, "r": 1.2, "seed": 202})
	_roll(Vector3(2.4, 0.0, 0.0), 7.9, 1.3, Kit.M.PAINT, {"tint": BAND, "wear": 0.20, "r": 0.4})
	_roll(Vector3(-7.4, 0.0, 0.0), 4.8, 3.4, Kit.M.PAINT, {"tint": IRON_D * 1.2, "wear": 0.3, "r": 1.2})
	_roll(Vector3(-11.8, 0.0, 0.0), 2.9, 3.4, Kit.M.STEEL, {"tint": Color(0.16, 0.16, 0.165)})
	for i in 4:
		var way := Basis(Vector3(1.0, 0.0, 0.0), PI * 0.5 * float(i))
		_put(Kit.S.BOX, way * Vector3(-11.8, 5.0, 0.0), Vector3(3.6, 3.4, 0.5), Kit.M.PAINT, {"tint": IRON_D * 2.0, "wear": 0.34, "r": 0.3}, Vector3(90.0 * float(i), 0.0, 0.0))
	_roll(Vector3(-13.4, 0.0, 0.0), 8.6, 1.3, Kit.M.PAINT, {"tint": IRON_D * 1.8, "wear": 0.34, "r": 0.4, "a": Vector4(7.6, 0.0, 0.0, 0.0)})
	_put(Kit.S.BALL, Vector3(12.8, 0.0, 0.0), Vector3(2.2, 2.6, 2.6), Kit.M.GLOW, {"tint": Color.WHITE, "b": Vector4(1.5, 0.0, 0.0, 0.0)})

# 미사일. 앞이 +x 다. 판정(20x8)과 몸통이 겹친다
func rocket(_n: int) -> void:
	org = HERE
	turn = Basis(Vector3(1.0, 0.0, 0.0), deg_to_rad(32.0)) * Basis(Vector3(0.0, 1.0, 0.0), deg_to_rad(9.0))
	_roll(Vector3(-2.0, 0.0, 0.0), 4.4, 10.0, Kit.M.PAINT, {"tint": Color(0.190, 0.195, 0.200), "wear": 0.26, "r": 0.8, "takes": true, "seed": 211})
	_put(Kit.S.BALL, Vector3(8.0, 0.0, 0.0), Vector3(8.6, 4.3, 4.3), Kit.M.PAINT, {"tint": BAND * 1.3, "wear": 0.16, "b": Vector4(0.7, 0.0, 0.0, 0.0), "seed": 212})
	_roll(Vector3(1.8, 0.0, 0.0), 4.75, 0.9, Kit.M.PAINT, {"tint": BAND, "wear": 0.2, "r": 0.3})
	_roll(Vector3(-8.2, 0.0, 0.0), 4.7, 0.7, Kit.M.PAINT, {"tint": IRON_D, "wear": 0.2, "r": 0.3})
	_roll(Vector3(-13.4, 0.0, 0.0), 3.2, 2.0, Kit.M.STEEL, {"tint": Color(0.10, 0.095, 0.09), "r": 0.5})
	for i in 4:
		var way := Basis(Vector3(1.0, 0.0, 0.0), PI * 0.5 * float(i))
		_put(Kit.S.BOX, way * Vector3(-10.2, 5.8, 0.0), Vector3(3.0, 3.2, 0.45), Kit.M.PAINT, {"tint": IRON_D * 1.8, "wear": 0.3, "r": 0.3}, Vector3(90.0 * float(i), 0.0, 0.0))
		_put(Kit.S.BOX, way * Vector3(3.4, 5.0, 0.0), Vector3(1.4, 1.9, 0.4), Kit.M.PAINT, {"tint": IRON_D * 1.8, "wear": 0.3, "r": 0.3}, Vector3(90.0 * float(i), 0.0, 0.0))

static func rows() -> Array:
	var out: Array = []
	for k in SIZES.size():
		for s in STEPS:
			out.append(part("fall", "chunk%d_%d" % [k, s], "chunk", [k, s], Rect2(-34.0, -30.0, 68.0, 60.0), {"dots": 2.0}))
	for k in BITS.size():
		out.append(part("fall", "bit%d" % k, "bit", [k], Rect2(-15.0, -12.0, 30.0, 24.0), {"dots": 2.0}))
	out.append(part("fall", "shell", "shell", [0], Rect2(-18.0, -12.0, 36.0, 24.0), {"dots": 3.0, "peak": 2.4}))
	out.append(part("fall", "rocket", "rocket", [0], Rect2(-18.0, -12.0, 38.0, 24.0), {"dots": 3.0}))
	return out
