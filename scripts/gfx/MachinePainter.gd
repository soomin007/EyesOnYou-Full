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
# chan 을 켜 두고 부르면 부품에서 스스로 빛나는 자리가 그 빛 채널을 따라 어두워지고 밝아진다. 채널은 종류의 소수 첫째 자리에 적는다
# (정수 자리 101~109 는 인물의 tone 이 쓴다).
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
			_c1.append_array(PackedFloat32Array([ang * 2.0, 0.0, cell.x + 4096.0 * cell.y, float(kind) + (0.1 * float(chan) if kind == BODY else 0.0)]))
		var into := PackedInt32Array([first, first + 1, first + 3, first, first + 3, first + 2])
		if kind == RIM:
			_halo.append_array(into)
		else:
			_i.append_array(into)

# 납작한 고리의 한 도막. 양 끝을 blur(라디안)만큼 흐리므로 앞쪽 반과 뒤쪽 반을 따로 그려 겹치면 이음매가 없다.
# from 에서 to 로 돌며 각도 0 은 오른쪽, PI/2 는 아래(앞쪽)다.
func arc(at: Vector2, radius: Vector2, from: float, to: float, w: float, col: Color, blur: float = 0.35, seg: int = 14) -> void:
	var base: int = _v.size()
	for i in seg + 1:
		var g: float = lerpf(from - blur * 0.5, to + blur * 0.5, float(i) / float(seg))
		var q: Vector2 = _xf * (at + Vector2(cos(g) * radius.x, sin(g) * radius.y))
		var side: Vector2 = _xf.basis_xform(Vector2(cos(g) * radius.y, sin(g) * radius.x)).normalized()
		var c: Color = col
		c.a *= clampf(minf(g - from, to - g) / maxf(blur, 0.001) + 0.5, 0.0, 1.0)
		_edge_vert(q + side * w * 0.5, side, 1.0, c, 0.0)
		_edge_vert(q + side * w * 0.5, side, -1.0, c, 1.0)
		_edge_vert(q - side * w * 0.5, -side, -1.0, c, 1.0)
		_edge_vert(q - side * w * 0.5, -side, 1.0, c, 0.0)
	for i in seg:
		var p: int = base + i * 4
		for k in 3:
			_i.append_array(PackedInt32Array([p + k, p + k + 4, p + k + 5, p + k, p + k + 5, p + k + 1]))
