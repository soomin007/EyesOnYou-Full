extends "res://tools/bake/parts/Cool.gd"

# 막 4(화물 리프트와 감시 회랑)의 부품. 깊은 갱과 맞은편 층들, 갱의 입에 걸친 가시 틀, 층 표시등, 갠트리 크레인, 천장 레일이다.
#     var h: RefCounted = Hoist.new(kit)
#
# 잿빛의 막이다. 비추는 빛은 투광 백 하나(FLOOD)이고, 콘크리트는 ASH, 철골은 IRON 이다. 푸른 역광도 호박색 작업등도 쓰지 않는다. 방은 빛의 자리와 재질의 밝기로 가른다.
# 치수의 근거(1 m 는 32px): 갱의 한 층은 5.5 m(176px)다. 갱은 콘크리트로 벽을 두르고, 세로로 선 안내 레일을 층마다 가로보가 잡는다. 천장 크레인은 벽을 따라 난
# 두 레일 위를 큰 거더가 구르고, 거더 위를 대차가 구르고, 운전실은 거더에 매달린다. 거더의 끝에는 완충기가 있고, 전선은 거더를 따라 늘어진 고리에 걸려 있다.

const FLOOD: Color = Color(1.0, 0.982, 0.920)          # 투광 백(#f1efe6)
const ASH: Color = Color(0.300, 0.298, 0.292)          # 갱의 콘크리트
const IRON: Color = Color(0.112, 0.112, 0.112)         # 철골의 칠

# 물건의 빛깔에서 물을 뺀다. 컨테이너와 방수포처럼 저마다 색이 있던 것을 잿빛의 막에 맞춘다
static func ash(c: Color, left: float = 0.30) -> Color:
	var g: float = c.r * 0.30 + c.g * 0.59 + c.b * 0.11
	return Color(lerpf(g, c.r, left), lerpf(g, c.g, left), lerpf(g, c.b, left))

# ── 갱의 입 ───────────────────────────────────────────────

# 바닥판 밑이 벽이 아니라 갱으로 이어지는 방에 쓴다. 판의 무게는 양옆의 기초 벽과 판 밑에 선 기둥이 받고, 그 사이로 갱의 아래층이 들여다보인다. 가로로 지나는 관은 없다.
# lamp 는 등의 빛 묶음, fill_ 은 고인 빛의 묶음이다.
# o: thick(바닥판의 두께 66), walls([왼쪽, 오른쪽]들), posts([x, 반너비]들), lamps([x, 세기]들. 기초 벽 앞에만 단다), drains(바닥의 배수구에서 곧게 내려가는 관의 x 들),
#    back(기초 벽이 갱 쪽으로 들어간 깊이 -264), dim(고인 빛의 세기 0.32)
func well(map: Dictionary, lamp: int, fill_: int, o: Dictionary = {}) -> void:
	var gy: float = MapData.ground_y(map)
	var wide: float = (map["world_size"] as Vector2).x
	var foot: float = gy + float(o.get("thick", 66.0))
	var deep: float = gy + 520.0
	var back: float = float(o.get("back", -264.0))
	var was: String = k.zone
	k.zone = "low"
	for e in o.get("walls", []):
		var w: Array = e
		k.solid(Vector3(float(w[0]), foot - 5.0, back), Vector3(float(w[1]), deep, -34.0), Kit.M.CONCRETE, {"tint": ASH * 0.36, "b": Vector4(146.0, 96.0, 1.0, 1.0), "wear": 0.6, "r": 1.2, "seed": 61}, {"sides": "lr"})
	for e in o.get("posts", []):
		var at: Array = e
		var r: float = float(at[1])
		k.solid(Vector3(float(at[0]) - r, foot - 5.0, -150.0), Vector3(float(at[0]) + r, deep, -90.0), Kit.M.CONCRETE, {"tint": ASH * 0.40, "b": Vector4(1000.0, 118.0, 0.7, 0.6), "wear": 0.7, "r": 2.4, "seed": 63}, {"sides": "lr"})
	for x in o.get("drains", []):
		p.pipe(Vector3(float(x), foot - 5.0, -25.0), Vector3(float(x), deep, -25.0), 6.0, IRON * 1.2, 118.0, 0.4)
		for y in [foot + 30.0, foot + 148.0]:
			p.plate(Vector3(float(x) - 9.0, float(y) - 1.8, -34.0), Vector3(float(x) + 9.0, float(y) + 1.8, -17.0), IRON, 0.5)
		k.mark(Kit.K.DAMP, Vector3(float(x) + 2.0, foot + 96.0, -34.0), Vector2(20.0, 90.0), Kit.F.WALL, Color.BLACK, 0.7)
	for e in o.get("lamps", []):
		var one: Array = e
		p.tube(Vector3(float(one[0]), foot + 4.6, -14.0), 17.0, float(one[1]), lamp, FLOOD)
	var dim: float = float(o.get("dim", 0.32))
	for i in int(ceilf((wide + 920.0) / 293.4)) + 1:      # 긴 등 하나로 두면 표본이 흩어져 반점이 남으므로 잘라 잇는다(Parts.under 와 같다)
		k.rect_light(Vector3(-460.0 + 293.4 * float(i), foot + 18.0, 64.0), Vector3(146.7, 0.0, 0.0), Vector3(0.0, 9.4, 3.5), Vector3(0.0, 0.35, -0.94), Color(1.0, 0.99, 0.97), dim, 46.0, 64.0, fill_)
	k.zone = was
