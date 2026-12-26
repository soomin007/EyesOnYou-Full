extends "res://tools/bake/Carve.gd"

# 바닥에 묻은 가시판. 길에 묻는 차량 저지 가시처럼, 홈이 두 줄로 난 철판이 바닥과 같은 높이에 묻혀 있고 그 홈에서 가시가 솟는다.
# Devices.gd 의 spikes 가 불러 한 조각씩 찍는다. 가시의 생김새와 테두리의 칠은 방에 함께 굽는 가시 도랑(Parts.trench)과 같다.
# 게임은 판의 윗면을 바닥에 눕히고 가시를 줄마다 제 깊이에 세운다. 솟는 동안에는 판 위로 나온 만큼만 그린다(DeviceBaked.spikes).
# 판의 크기와 홈의 자리는 게임이 가시를 세우는 자리와 같아야 하므로 DeviceBaked 에 적은 값을 쓴다.

const BED: Vector2 = DeviceBaked.SPIKE_BED
const PITCH: float = DeviceBaked.SPIKE_PITCH
const COUNT: int = DeviceBaked.SPIKE_CELLS
const TALL: float = DeviceBaked.SPIKE_TALL
const SLOT := Vector2(4.6, 8.0)                     # 홈의 반. 가로와 앞뒤
const PLATE := Color(0.078, 0.080, 0.082)           # 바닥의 하얀 턱보다 훨씬 어두워야 밟는 곳으로 읽히지 않는다
const RIM := Color(0.23, 0.032, 0.015)              # 다치는 것의 붉은 칠

# 판의 윗면. 몸은 y 0 이 윗면이고 아래로 내려간다. 앞줄의 홈은 칸마다 하나이고 뒷줄은 반 칸 어긋난다
func bed(at: Vector3) -> void:
	org = at
	turn = facing("top")
	var h: Vector2 = BED * 0.5
	_black(Vector3(-h.x + 3.0, 7.0, -h.y + 3.0), Vector3(h.x - 3.0, 8.0, h.y - 3.0))      # 홈 속은 어둡다
	var z: float = -h.y + 2.0
	for i in 2:
		var row: float = float([DeviceBaked.SPIKE_ROWS.y, DeviceBaked.SPIKE_ROWS.x][i])
		var n: int = COUNT - 1 if i == 0 else COUNT
		_sheet(-h.x + 2.0, h.x - 2.0, z, row - SLOT.y)
		var x: float = -h.x + 2.0
		for j in n:
			var c: float = (float(j) - float(n - 1) * 0.5) * PITCH
			_sheet(x, c - SLOT.x, row - SLOT.y, row + SLOT.y)
			x = c + SLOT.x
			# 홈의 둘레를 접어 올린 테. 가시가 드나들며 칠이 벗겨져 쇠가 드러났다
			for s in [-1.0, 1.0]:
				_iron(Vector3(c + (SLOT.x + 0.7) * s - 0.7, -0.5, row - SLOT.y - 1.2), Vector3(c + (SLOT.x + 0.7) * s + 0.7, 1.4, row + SLOT.y + 1.2), Parts.STEEL_L, 0.34, 0.4)
				_iron(Vector3(c - SLOT.x, -0.5, row + (SLOT.y + 0.6) * s - 0.6), Vector3(c + SLOT.x, 1.4, row + (SLOT.y + 0.6) * s + 0.6), Parts.STEEL_L, 0.34, 0.4)
		_sheet(x, h.x - 2.0, row - SLOT.y, row + SLOT.y)
		z = row + SLOT.y
	_sheet(-h.x + 2.0, h.x - 2.0, z, h.y - 2.0)
	# 바닥에 박은 붉은 테와 볼트
	for s in [-1.0, 1.0]:
		_iron(Vector3((h.x - 3.0) * s - 3.0, -0.7, -h.y), Vector3((h.x - 3.0) * s + 3.0, 2.0, h.y), RIM, 0.30, 0.5, {"b": Vector4(0.8, 0.0, 0.05, 0.0)})
		_iron(Vector3(-h.x + 6.0, -0.7, (h.y - 2.6) * s - 2.6), Vector3(h.x - 6.0, 2.0, (h.y - 2.6) * s + 2.6), RIM, 0.30, 0.5, {"b": Vector4(0.8, 0.0, 0.05, 0.0)})
		for j in 3:
			_put(Kit.S.CYL, Vector3(48.0 * float(j - 1), -0.7, (h.y - 2.6) * s), Vector3(1.6, 0.9, 1.6), Kit.M.STEEL, {"tint": Parts.BARE, "r": 0.4, "b": Vector4(0.3, 0.0, 0.0, 0.0)})

func _sheet(x0: float, x1: float, z0: float, z1: float) -> void:
	if x1 - x0 > 0.2 and z1 - z0 > 0.2:
		_iron(Vector3(x0, 0.0, z0), Vector3(x1, 3.0, z1), PLATE, 0.12, 0.1, {"b": Vector4(0.9, 0.0, 0.0, 0.0), "seed": 31, "takes": true})

# 가시 하나. 원점은 다 솟았을 때 판의 윗면에 닿는 밑동이다
func tooth(at: Vector3) -> void:
	org = at
	turn = Basis.IDENTITY
	var h: float = (TALL + 9.4) * 0.5                 # 판 밑에 남는 밑동까지 도랑의 가시와 같은 길이로 지어야 굵기와 칠의 자리가 같다
	_put(Kit.S.CONES, Vector3(0.0, h - TALL, 0.0), Vector3(3.6, h, 3.6), Kit.M.SPIKE,
		{"tint": Parts.TIP, "wear": 0.8, "a": Vector4(8.0, 3.4, 1.0, 0.0), "b": Vector4(0.62, 0.62, 0.0, 0.0)}, Vector3(0.0, 45.0, 0.0))

static func rows() -> Array:
	var own: Dictionary = {"make": "spikes", "dark": 1.0}
	return [face("common", "spike_bed", "bed", [HERE], BED.x, BED.y, own),
		part("common", "spike", "tooth", [HERE], Rect2(-7.0, -TALL - 2.0, 14.0, TALL + 2.0), own.merged({"dots": 4.0}))]
