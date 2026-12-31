class_name BakedPainter
extends ActorPainter

# 3D 로 구운 부품(assets/baked/actors)을 뼈에 붙이는 붓. ActorPainter 와 같은 메시에 함께 담기므로 번지는 빛과 계급장은
# 예전 방식으로 그대로 그린다. 부품마다 사각형 하나이고, 두 마디 부품은 관절에서 접히도록 가로로 몇 번 나눈다.
#
#   var p := BakedPainter.new("agent")
#   p.part("leg", ActorRig.THIGH_F, ActorRig.SHIN_F, 12.4, 3.0)   # 부품, 위 마디 뼈, 아래 마디 뼈, 위 마디 길이, 깊이
#   p.part("head", ActorRig.HEAD, -1, 0.0, 1.0)                   # 뼈 하나에 붙는 부품
# 부르는 순서가 곧 그리는 순서다. 테두리와 빛무리는 모든 부품보다 먼저 깔린다.
# chan 을 켜 두고 부르면 그 부품에서 스스로 빛나는 자리가 그 빛 채널을 따라 꺼지고 켜진다. 채널은 종류의 소수 첫째 자리에 적는다.
# tone 을 1 보다 낮추면 그다음에 붙이는 부품이 그만큼 어두워진다(0.55 까지). 같은 그림을 먼 쪽 팔다리에 쓸 때 쓴다.

const BODY: int = 100
const RIM: int = 110
const UNDER: int = 120
const SIGHT: int = 130                                    # VEIL 이 긋는 윤곽. 테두리 위, 몸 밑에 깔린다. 켜지 않으면 셰이더가 접어 버린다
const BEND_ROWS: Array = [-1.0, -0.5, 0.0, 0.5, 1.0]     # 관절 둘레를 나누는 자리(blend 를 1 로 본다)

var _sheet: Dictionary = {}
var _size: Vector2 = Vector2.ONE
var _halo: PackedInt32Array = PackedInt32Array()
var _off: Vector2 = Vector2.ZERO
var _pick: float = 0.0

func _init(actor: String) -> void:
	_sheet = BakedParts.PARTS[actor]
	_size = BakedParts.SIZE[actor]

# 부품 하나를 붙인다. blend 는 관절에서 두 마디를 섞는 반너비(게임 픽셀), under 면 밑의 부품에 그늘을 깐다.
func part(id: String, a: int, b: int = -1, pivot: float = 0.0, z: float = 0.0, blend: float = 2.6, under: bool = false, rim: bool = true) -> void:
	var row: Array = _sheet[id]
	var cell := Vector2(row[2], row[3])
	var n: int = row[5]
	var cols: int = row[4]
	var bones_code: float = float(a + 32 * (b if b >= 0 else a) + 1024 * n + 32768 * cols)
	var uv0: Vector2 = Vector2(row[0], row[1])
	var at := Vector2(row[6], row[7])
	var dots: float = row[10] if row.size() > 10 else BakedParts.DOTS
	var span: Vector2 = cell / dots
	var ys: Array[float] = [at.y]
	var folds: bool = b >= 0 and _pick == 0.0
	if folds:
		for k in BEND_ROWS:
			var y: float = float(k) * blend
			if y > at.y + 0.2 and y < at.y + span.y - 0.2:
				ys.append(y)
	ys.append(at.y + span.y)
	var dim: int = clampi(roundi((1.0 - tone) * 20.0), 0, 9)
	for kind in ([RIM, UNDER, BODY] if under else [RIM, BODY]):
		if kind == RIM and not rim:
			continue
		var first: int = _v.size()
		for y in ys:
			var w: float = 0.0
			if folds:
				w = smoothstep(-blend, blend, y)
			for x in [at.x, at.x + span.x]:
				_v.append(Vector2(x, y) + _off)
				_uv.append((uv0 + (Vector2(x, y) - at) * dots) / _size)
				_c0.append_array(PackedFloat32Array([bones_code, w, pivot, z]))
				_c1.append_array(PackedFloat32Array([row[8], row[9] + _pick, cell.x + 4096.0 * cell.y, float(kind) + (float(dim) + 0.1 * float(chan) if kind == BODY else 0.0)]))
		var into: PackedInt32Array = PackedInt32Array()
		for i in ys.size() - 1:
			var k: int = first + i * 2
			into.append_array(PackedInt32Array([k, k + 1, k + 3, k, k + 3, k + 2]))
		if kind == RIM:
			_halo.append_array(into)
		else:
			_i.append_array(into)

# 뼈 하나에 붙는 부품을 뼈에서 off 만큼 떨어진 자리에 놓는다.
func part_at(id: String, a: int, off: Vector2, z: float, under: bool = false) -> void:
	_off = off
	part(id, a, -1, 0.0, z, 0.0, under)
	_off = Vector2.ZERO

# 한 마디를 각도마다 따로 구운 부품을 뼈 a 에 통째로 붙인다. 장은 뼈 a 에서 a + 1 까지 벌어진 각도로 고른다(AgentAway).
func pick(id: String, a: int, z: float, under: bool = false) -> void:
	_pick = 200.0
	part(id, a, a + 1, 0.0, z, 0.0, under)
	_pick = 0.0

# 발밑에 깔리는 그늘. 가운데가 짙고 가장자리로 사라진다. 종류 30 이라 몸이 번쩍여도 바닥은 물들지 않는다.
func shade(at: Vector2, rx: float, ry: float, alpha: float) -> void:
	var first: int = _v.size()
	const SEG: int = 20
	const RINGS: int = 4
	_raw(at, Vector2.ZERO, 0.0, Color(0.0, 0.0, 0.0, alpha), 0.0, 30)
	for r in RINGS:
		var t: float = float(r + 1) / float(RINGS)
		for k in SEG:
			var g: float = TAU * float(k) / float(SEG)
			_raw(at + Vector2(cos(g) * rx, sin(g) * ry) * t, Vector2.ZERO, 0.0, Color(0.0, 0.0, 0.0, alpha * pow(1.0 - t, 1.3)), 0.0, 30)
	for k in SEG:
		_i.append_array(PackedInt32Array([first, first + 1 + k, first + 1 + (k + 1) % SEG]))
	for r in RINGS - 1:
		var a: int = first + 1 + r * SEG
		for k in SEG:
			var j: int = (k + 1) % SEG
			_i.append_array(PackedInt32Array([a + k, a + SEG + k, a + SEG + j, a + k, a + SEG + j, a + j]))

func to_mesh(bounds: Rect2 = Rect2(-90.0, -120.0, 180.0, 180.0)) -> ArrayMesh:
	# 부품의 테두리는 계급장과 빛무리 바로 위, 모든 몸보다 밑에 깔린다. VEIL 의 윤곽은 그 위에 같은 네모를 한 번 더 깐 것이다.
	var sight := PackedInt32Array()
	var twin: Dictionary = {}
	for i in _halo:
		if not twin.has(i):
			twin[i] = _v.size()
			_v.append(_v[i])
			_uv.append(_uv[i])
			_c0.append_array(_c0.slice(i * 4, i * 4 + 4))
			_c1.append_array(_c1.slice(i * 4, i * 4 + 3))
			_c1.append(float(SIGHT))
		sight.append(int(twin[i]))
	_back.append_array(_halo)
	_back.append_array(sight)
	_halo.clear()
	return super.to_mesh(bounds)
