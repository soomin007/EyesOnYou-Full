class_name MachinePainter
extends BakedPainter

# 구운 기계의 붓. BakedPainter 와 같은 일을 하되 자리표가 따로(BakedMachines)이고 기계마다 촘촘함이 다르다.
# 기계의 부품은 뼈 하나에 통째로 붙는다. 마디가 접히는 부품이 없으므로 네모 하나로 끝난다.
#
#   var p := MachinePainter.new("train")
#   p.put("bogie", 0, Vector2(-206.0, 0.0), 1.0)      # 부품, 뼈, 뼈에서 떨어진 자리, 깊이(보는 쪽이 양수)

var _dots: float = 4.0

func _init(machine: String) -> void:
	super("agent")                         # 위 붓은 인물 표만 안다. 표를 곧바로 기계 것으로 바꾼다
	_sheet = BakedMachines.PARTS[machine]
	_size = BakedMachines.SIZE[machine]
	_dots = BakedMachines.DOTS[machine]

func part(id: String, a: int, _b: int = -1, _pivot: float = 0.0, z: float = 0.0, _blend: float = 0.0, under: bool = false, rim: bool = true) -> void:
	put(id, a, Vector2.ZERO, z, 0.0, under, rim)

# 부품을 뼈에서 off 만큼 떨어진 자리에 ang 만큼 돌려 놓는다. under 면 바로 밑의 부품에 그늘을 깐다.
# 돌린 각도는 셰이더가 굴곡의 방향까지 함께 돌리도록 첫 굽힘 칸(CUSTOM1.x, 반만 돌아간다)에 적는다.
func put(id: String, a: int, off: Vector2 = Vector2.ZERO, z: float = 0.0, ang: float = 0.0, under: bool = false, rim: bool = true) -> void:
	var row: Array = _sheet[id]
	var cell := Vector2(row[2], row[3])
	var uv0 := Vector2(row[0], row[1])
	var at := Vector2(row[6], row[7])
	var from: Vector2 = at + off.rotated(-ang)
	for kind in ([RIM, UNDER, BODY] if under else [RIM, BODY]):
		if kind == RIM and not rim:
			continue
		var first: int = _v.size()
		for k in 4:
			var c := Vector2(float(k & 1), float(k >> 1))
			_v.append(from + c * cell / _dots)
			_uv.append((uv0 + c * cell) / _size)
			_c0.append_array(PackedFloat32Array([float(a + 32 * a + 1024 + 32768), 0.0, 0.0, z]))
			_c1.append_array(PackedFloat32Array([ang * 2.0, 0.0, cell.x + 4096.0 * cell.y, float(kind)]))
		var into := PackedInt32Array([first, first + 1, first + 3, first, first + 3, first + 2])
		if kind == RIM:
			_halo.append_array(into)
		else:
			_i.append_array(into)
