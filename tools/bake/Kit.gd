extends RefCounted

# 방을 짓는 부품 상자. 도형, 빛, 얼룩을 모아 굽는 셰이더가 읽는 꼴로 싸고, 무엇을 몇 장의 그림으로 나누어 구울지도 정한다.
# 좌표는 게임과 같다(x 오른쪽, y 아래, 1 = 게임 1px). z 는 보는 사람 쪽이 + 이고 z = 0 이 게임 면이다.
#
# 카메라가 움직여도 원근이 맞게 하는 방법은 이렇다.
#   앞면은 깊이마다 한 장씩 굽는다. 저마다 바로 앞에서 본 그림이라 옆면이 들어가지 않고, 게임에서는 제 깊이만큼 밀리기만 하면 된다.
#   덩어리(mass)의 옆면과 윗면과 아랫면은 따로 한 장씩 굽는다. 게임은 그 네모의 꼭짓점마다 제 깊이의 시차를 준다. 평면은 눈이 옮겨 가도
#   늘고 기울기만 하므로(아핀 변환) 이렇게 놓은 면은 어느 자리에서 보아도 진짜 원근과 똑같다.
#   화면과 나란하지 않은 얇은 것(기둥 옆의 엇살, 벽에서 벽으로 늘어진 전선)은 fold 로 같은 방법을 쓴다.
#   한 장에 모은 것들은 깊이가 조금씩 다르다. 그 차이에 (지금 눈의 자리 - 구울 때 눈의 자리)를 곱한 만큼 어긋나므로, 굽는 눈은 게임의 카메라가
#   그것을 볼 때의 자리에 가까워야 한다. 카메라가 멀리 다니는 쪽으로는 화면 가운데에서 본 듯이 나란히 보고, 다니지 않는 쪽으로는 그 자리에서 본다(_aim).
# 짓는 쪽은 zone 을 고르고, 굵은 것은 mass 로 감싸고, 여러 도형이 한 물건이면 card 로 깊이를 묶으면 된다. 나머지는 pack 이 나눈다.
# 요원의 키 56px 를 1.75 m 로 보면 1 m 는 32px 이다. 난간은 35, 문은 70, 사다리 단은 10 이 알맞다.
# 색은 선형 반사율로 적는다. 콘크리트 0.3, 어두운 칠 0.05~0.1, 눈 0.8 이 기준이다.

enum S { BOX = 0, CYL = 1, BALL = 2, HBEAM = 8, CHANNEL = 9, ANGLE = 10, TUBE = 11, WAVE = 12, GRATE = 13, LADDER = 14, RAILING = 15, TRUSS = 16,
	CONES = 17, CABLE = 18, CHAIN = 19, SHEAVE = 20, ROCK = 21, BOLTS = 22, ELBOW = 23, PLATES = 24, PIPE = 25, PERF = 26, CLOTH = 27, MESHWIRE = 28, STAIR = 29,
	ARCH = 40, HOLED, TAPER, CONE, VOLUTE, HEAP, BLADES, BUSH, COIL, BARBED, HELIX, CAR, NET, SLATS, RAGGED, TREAD, PRISM, RINGS, FAN, BREACH }      # 야외와 지하(gl/shape_street.comp)
enum M { CONCRETE = 1, FLOOR, PAINT, STEEL, GALV, RUST, RUBBER, ROPE, LAMP, GLOW, WOOD, TARP, PLAIN, SPIKE,
	BRICK = 20, TILE, ASPHALT, GRAVEL, WATER, TIN, IRON, BOARD, LEAF, PANE, FAR, SKY, CAR }      # 야외와 지하(gl/matter_street.comp)
enum K { RUN = 0, SOOT, CRACK, STRIPE, HAZARD, GLYPH, POOL, SCUFF, OIL, DAMP, SPLASH, TYRE, PATCH, BLEACH,
	WET = 20, MOSS, SALT, TIDE, POSTER, SPRAY, MOSAIC, FOAM, STREAM }      # 야외와 지하(gl/matter_street.comp)
enum F { WALL = 0, TOP = 1, SIDE = 2 }     # 얼룩이 붙는 면: 보는 쪽을 향한 면, 위를 보는 면, 옆을 보는 면

const SEE: int = 1              # 이번 그림에서 첫 광선이 보는 것. Bake.gd 가 그림마다 고쳐 적는다
const CUT: Dictionary = {"l": 2, "r": 4, "t": 8, "b": 16}      # 따로 굽는 면. 앞면 그림에서는 뺀다(gl/trace.comp 의 mine)
const OWNED: int = 256          # 덩어리에 든 것. 앞면에서 BEHIND 넘게 들어간 데는 앞면 그림에 담지 않는다
const BEHIND: float = 24.0
const SOLID: int = 1 << 16      # 빛을 막고 되비추는 것
const LENS: int = 1 << 17       # 등의 유리. 그림자를 만들지 않고 거울 같은 면에만 비친다
const MOVER: int = 1 << 18      # 움직이는 것. 붙박이 그림에는 그림자를 남기지 않는다
const STREET: int = 20          # 재질과 얼룩은 이 번호부터, 도형은 이 두 배부터 야외와 지하의 셰이더가 맡는다
const TAKES: Array[int] = [M.CONCRETE, M.FLOOR, M.PLAIN, M.BRICK, M.TILE, M.ASPHALT, M.GRAVEL, M.TIN, M.IRON]      # 따로 적지 않아도 얼룩을 받는 재질

const EYE_D: float = 1300.0     # 눈이 게임 면에서 떨어진 거리
const EYE_UP: float = 190.0     # 눈이 화면 가운데보다 높은 만큼
const REST := Vector2(640.0, 250.0)      # 앞면 그림의 좌표를 재는 눈자리. 어디로 잡아도 같은 그림이 나온다
const HALF := Vector2(640.0, 360.0)      # 배율이 1일 때 화면의 반
const SLACK: float = 24.0       # 화면이 흔들릴 때 드러나는 몫
const TOGETHER: float = 0.0030  # 배율이 이만큼 안에서 다르면 한 장에 담는다. 화면 끝에서 1px 남짓 어긋나는 폭이다. 흐린 먼 자리는 방 파일이 더 넓게 잡는다
const ROUND: Array = [1, 2, 11, 18, 19, 20, 23, 25, 43, 45, 47, 48, 49, 50, 56]      # 둥근 것은 앞 끝이 아니라 가운데의 깊이로 친다. 테두리가 거기에 있다
const UNSEEN: int = 1 << 30      # 어느 그림에도 담지 않는 것(unseen)
const APART: float = 160.0      # 깊이가 같아도 이만큼 떨어져 있으면 따로 굽는다. 사이의 빈 데를 굽지 않는다
const TALL: float = 400.0       # 카메라가 위아래로 이보다 멀리 다니면 눈높이 하나(rest.y)로 굽지 않는다

# 카메라 가운데가 움직이는 범위: 왼쪽, 오른쪽, 위, 아래. 화면을 넓게 잡는 싸움터는 그 뒤에 배율이 더 붙는다(view_of).
var view: Array = [640.0, 1960.0, 160.0, 440.0]
var path: Array = []            # 단을 오르내리는 가로 방에서 카메라가 지나는 자리들(path_of). 비어 있으면 view 의 네모를 다 다닌다
var seats: Array = []           # 카메라 가운데가 다니는 네모들 [왼쪽, 오른쪽, 위, 아래, 배율]. _aim 이 view 와 path 에서 만든다
var rest: Vector2 = REST        # 앞면 그림을 재는 눈자리. 낮은 방에서는 바닥에 서 있을 때의 눈높이이고, 카메라가 꼼짝하지 않는 방에서는 바로 그 눈의 자리다
var half: Vector2 = HALF        # 가장 넓게 잡을 때 화면의 반
var level: bool = false         # 카메라가 옆으로 다니지 않는가. 그러면 앞면도 그 한 자리에서 본 원근으로 굽는다
var lift: Array = []            # 비어 있지 않으면 그림의 줄마다 눈높이를 따로 잡는다(eye_at). 위아래로 멀리 다니는 방에서 쓴다
var loose: Dictionary = {}      # 자리 → 한 장에 모으는 깊이의 너비. 없으면 TOGETHER
var away: Dictionary = {}       # 움직이는 것의 이름 → 제자리에서 떼어 놓고 지은 거리(Vector2). 눈도 그만큼 옮겨서 보므로 제자리에서 본 모습이 담긴다. 서로 겹치는 것을 한 줄로 늘어놓고 구울 때 쓴다
var dots: Dictionary = {}       # 자리 → 게임 면에서 1px 당 화소. 먼 덩어리의 앞면과 옆면을 얼마나 겹칠지 정할 때 쓴다(_lap)
var zone: String = "near"       # 지금 짓는 자리. 해상도와 초점과 현상 방법이 자리마다 다르다(방 파일의 zones)
var sprite: String = ""         # 움직이는 것의 이름. 비어 있으면 붙박이다
var kind: int = SOLID
var shown: bool = true          # 거짓이면 그늘만 드리우고 그려지지 않는다. 장치를 한 장으로 찍을 때만 뜻이 있다(DeviceBake.gd)
var masses: Array = []
var folds: Array = []
var _depth: Array = []          # card 로 정한 깊이의 더미
var _own: int = -1              # 열려 있는 덩어리
var _fold: int = -1             # 열려 있는 접힌 면
var _p: Array = []
var _l: Array = []
var _k: Array = []
var glyphs: Image = null
var _glyph_at: Dictionary = {}
# 하늘의 색. 먼 풍경과 하늘 재질이 읽는다. parts/Night.gd 가 채운다(gl/matter_street.comp 의 SKY_ 참고).
var sky: Array[Vector4] = [Vector4(0.0033, 0.0056, 0.0091, 0.55), Vector4(0.0104, 0.0156, 0.0220, 470.0), Vector4(0.0172, 0.0084, 0.0029, 95.0), Vector4.ZERO]

func _init() -> void:
	glyphs = Image.create(1024, 512, false, Image.FORMAT_R8)

# ── 바탕 ──────────────────────────────────────────────────

# 도형 하나. o 에 적을 수 있는 것: rot(도, Vector3), r(모서리 둥글기), a와 b(치수, Vector4), tint(Color), wear(0~1), seed, takes(얼룩을 받는가)
# seed 를 적지 않으면 자리와 크기에서 나온다. 다른 물건을 더하거나 빼도 결과 얼룩의 무늬가 그대로 남는다
func put(shape: int, at: Vector3, half: Vector3, mat: int, o: Dictionary = {}) -> int:
	var q := Quaternion.IDENTITY
	if o.has("rot"):
		var e: Vector3 = o["rot"]
		q = Quaternion.from_euler(Vector3(deg_to_rad(e.x), deg_to_rad(e.y), deg_to_rad(e.z)))
	if o.has("quat"):
		q = o["quat"]
	# 사슬은 고리 간격(a.x)이 0 이면 셰이더가 끝나지 않는 셈을 해서 그래픽 카드가 멈춘다.
	_p.append({
		"s": shape, "at": at, "h": half, "q": q, "r": float(o.get("r", 0.7)), "a": o.get("a", Vector4(4.0, 0.5, 1.0, 0.0) if shape == S.CHAIN else Vector4.ZERO), "b": o.get("b", Vector4.ZERO),
		"tint": o.get("tint", Color(0.3, 0.3, 0.3)), "wear": float(o.get("wear", 0.4)), "seed": int(o.get("seed", (hash(at) ^ (hash(half) * 31)) & 1023)),
		"m": mat, "bits": kind, "shown": shown, "takes": bool(o.get("takes", TAKES.has(mat))),
		"zone": zone, "sprite": sprite, "own": _own, "fold": _fold, "z": float(_depth.back()) if not _depth.is_empty() else (float((masses[_own]["hi"] as Vector3).z) if _own >= 0 else NAN),
	})
	return _p.size() - 1

# ── 깊이를 나누는 방법 ─────────────────────────────────────

# 여기부터 짓는 것은 모두 깊이 z 의 그림에 담는다. 등이나 배전함처럼 여러 도형이 한 물건일 때 쓴다.
func card(z: float) -> void:
	_depth.append(z)

func uncard() -> void:
	_depth.pop_back()

# 덩어리를 연다. 앞면은 hi.z 의 그림에 담기고 옆면과 윗면과 아랫면은 보일 때가 있으면 따로 굽는다. 닫을 때까지 짓는 도형이 모두 이 덩어리에 든다.
# o 에 적을 수 있는 것:
#   cut    앞 모서리를 비스듬히 깎은 너비
#   tol    면에서 이만큼 안에 있는 굴곡까지 그 면으로 친다. 골이 진 옆면이나 주름진 천은 6~8 이 알맞다
#   sides  따로 구울 면. 기본은 "lrtb" 이고, 보일 때가 없는 면은 알아서 빠진다
#   drop   굽지도 그리지도 않을 면. 다른 것이 그 자리를 그린다
#   hollow 참이면 둘레 상자 속이 차 있지 않다. 다른 덩어리의 면이 이 속에 있어도 가려졌다고 치지 않는다
#   with   같은 평면으로 이어지는 덩어리. 면을 구울 때 그 덩어리도 함께 보이게 해서 이음매에 틈이 서지 않는다
#   past   면을 구울 때 앞에 함께 세울 도형들의 번호(PackedInt32Array). 굽은 천장에 파묻힌 데처럼 다른 도형이 비스듬히 가리는 몫은 그 도형 모양대로 뚫린다
#   look   현상할 때 쓸 이름(look.json 의 layers)
func mass(lo: Vector3, hi: Vector3, o: Dictionary = {}) -> int:
	masses.append({"lo": lo, "hi": hi, "cut": float(o.get("cut", 0.0)), "tol": float(o.get("tol", 3.0)), "sides": str(o.get("sides", "lrtb")), "drop": str(o.get("drop", "")),
		"hollow": bool(o.get("hollow", false)), "with": int(o.get("with", -1)), "past": o.get("past", PackedInt32Array()), "of": int(o.get("of", -1)), "lip": bool(o.get("lip", true)), "look": str(o.get("look", "")), "zone": zone, "sprite": sprite})
	_own = masses.size() - 1
	return _own

# 이미 지은 덩어리의 한 면을 따로 굽는다. 바닥에 낸 홈의 옆벽처럼 둘레 상자의 면이 아닌 자리에 쓴다. 옆면(l, r)은 앞 끝에 폭 3px 의 테를 두르는데, 둥근 몸이면 "lip": false 로 뺀다.
func face(of: int, side: String, lo: Vector3, hi: Vector3, o: Dictionary = {}) -> void:
	var keep: int = _own
	var opt: Dictionary = o.duplicate()
	opt.merge({"sides": side, "of": of, "hollow": true}, true)
	mass(lo, hi, opt)
	_own = keep

func close() -> void:
	_own = -1

# 닫은 덩어리에 더 붙일 것이 있을 때 다시 연다.
func reopen(m: int) -> void:
	_own = m

# 상자 하나로 된 덩어리
func solid(lo: Vector3, hi: Vector3, mat: int, o: Dictionary = {}, how: Dictionary = {}) -> int:
	mass(lo, hi, how)
	var i: int = block(lo, hi, mat, o)
	close()
	return i

# 화면과 나란하지 않은 얇은 것을 연다. 위에서 내려다본 두 끝 a 와 b 를 (x, z) 로 적는다. y0 과 y1 은 위아래 끝이다.
# eye 는 구울 때 눈이 있는 x 이다. 적지 않으면 가장 넓게 보이는 쪽에서 굽는다.
# way 에 1 이나 -1 을 적으면 오른쪽이나 왼쪽을 보는 면이 되어, 등을 돌린 자리에서는 그려지지 않는다. 양옆을 따로 담는 차체 같은 것에 쓴다.
func fold(a: Vector2, b: Vector2, y0: float, y1: float, eye: float = NAN, way: float = 0.0) -> int:
	folds.append({"a": a, "b": b, "y0": y0, "y1": y1, "eye": eye, "way": way, "zone": zone, "sprite": sprite})
	_fold = folds.size() - 1
	return _fold

# 누운 둥근 통을 연다. 배와 테두리의 깊이가 달라서 앞면 한 장으로 구우면, 통이 벽에 닿는 끝과 둘레의 테가 옆에서 볼 때도 곧게 잘린 판처럼 보인다.
# 앞쪽 반 바퀴를 일곱 면으로 나누어 면마다 제 깊이로 움직이게 한다. y 와 z 는 가운데 줄의 높이와 깊이, r 은 반지름, x0 과 x1 은 두 끝이다. unfold 로 닫는다.
func barrel(x0: float, x1: float, y: float, z: float, r: float) -> int:
	var knots: Array = []
	var sees: Array = []
	for i in 8:
		var a: float = PI * float(i) / 7.0
		knots.append([y - r * cos(a), z + r * sin(a)])
		if i > 0:
			var m: float = PI * (float(i) - 0.5) / 7.0
			var at := Vector2(y - r * cos(m), z + r * sin(m))
			sees.append([0.0, -cos(m), sin(m) * (EYE_D - at.y) + cos(m) * at.x])      # 면이 눈 쪽을 보고 있을 때만 그린다
	folds.append({"a": Vector2.ZERO, "b": Vector2.ZERO, "y0": x0, "y1": x1, "eye": NAN, "knots": knots, "sees": sees, "zone": zone, "sprite": sprite})
	_fold = folds.size() - 1
	return _fold

# 세로로 선 둥근 통의 반 바퀴를 연다. front 면 이쪽으로 불룩한 앞 반 바퀴이고, 아니면 안쪽이 들여다보이는 뒤 반 바퀴다. unfold 로 닫는다.
# 나선 경사로나 둥근 우리처럼 앞줄 사이로 뒷줄이 보이는 것을 둘로 나눠 담으면, 카메라가 지나갈 때 앞줄과 뒷줄이 서로 다르게 움직인다.
func ring(x: float, z: float, r: float, y0: float, y1: float, front: bool) -> int:
	var d: float = 1.0 if front else -1.0
	var knots: Array = []
	var sees: Array = []
	for i in 8:
		var a: float = PI * (1.0 - float(i) / 7.0)
		knots.append([x + r * cos(a), z + r * sin(a) * d])
		if i > 0:
			var m: float = PI * (1.0 - (float(i) - 0.5) / 7.0)
			sees.append([cos(m) * d, 0.0, sin(m) * (EYE_D - z - r * sin(m) * d) - cos(m) * d * (x + r * cos(m))])
	folds.append({"a": Vector2.ZERO, "b": Vector2.ZERO, "y0": y0, "y1": y1, "eye": NAN, "axis": 0, "knots": knots, "sees": sees, "zone": zone, "sprite": sprite})
	_fold = folds.size() - 1
	return _fold

# 앞뒤로 기운 면을 연다. line 은 위에서 아래로 적은 [y, z] 의 배열이고, 그 꺾은 선을 가로로 x0 에서 x1 까지 밀어낸 것이 면이다. unfold 로 닫는다.
# 눈앞으로 내려오는 경사로, 뒤로 물러나며 높아지는 지붕이나 제방에 쓴다. 면에서 몇 px 안에 있는 것만 함께 담는다.
func slope(x0: float, x1: float, line: Array) -> int:
	var sees: Array = []
	for i in line.size() - 1:
		var y0: float = float(line[i][0])
		var z0: float = float(line[i][1])
		var n := Vector2(z0 - float(line[i + 1][1]), float(line[i + 1][0]) - y0).normalized()      # 눈 쪽을 보는 방향(y, z)
		sees.append([0.0, n.x, n.y * (EYE_D - z0) - n.x * y0])
	folds.append({"a": Vector2.ZERO, "b": Vector2.ZERO, "y0": x0, "y1": x1, "eye": NAN, "knots": line, "sees": sees, "zone": zone, "sprite": sprite})
	_fold = folds.size() - 1
	return _fold

func unfold() -> void:
	_fold = -1

# 이미 연 접힌 면(of)에 지은 것을 가로띠 여럿에 나눠 담는다. 접시 안테나처럼 좌우와 위아래로 함께 기운 둥근 면은 한 장에 담으면 카메라가 비켜설 때 위와 아래가 어긋난다.
# 띠마다 제 높이에서 잰 깊이를 따로 가지므로 함께 맞는다. 도형은 한 번만 짓고 모든 띠가 같이 쓴다. 첫 띠는 of 의 자리를 대신한다.
# eye 는 구울 때 눈이 있는 x 이고 모든 띠가 같은 자리에서 본다. x0 과 x1 은 그림의 양 끝, rows 는 위에서부터 [위 끝, 아래 끝, [[x, z], ...]] 이다.
# 그림의 양 끝과 띠의 위아래 끝은 그 눈에서 본 화면의 자리이고(spot), [x, z] 는 띠의 가운데 높이에서 잰 면의 자리다. 왼쪽에서 오른쪽으로 여덟까지 적는다.
func bands(of: int, eye: float, x0: float, x1: float, rows: Array) -> void:
	for i in rows.size():
		var y0: float = float(rows[i][0])
		var y1: float = float(rows[i][1])
		var knots: Array = rows[i][2]
		var sees: Array = []
		for j in knots.size() - 1:
			sees.append([0.0, 0.0, 1.0])
		var g: Dictionary = {"a": Vector2.ZERO, "b": Vector2.ZERO, "y0": y0, "y1": y1, "eye": eye, "axis": 0, "knots": knots, "sees": sees,
			"of": of, "box": Rect2(x0, y0, x1 - x0, y1 - y0), "zone": folds[of]["zone"], "sprite": folds[of]["sprite"]}
		if i == 0:
			folds[of] = g
		else:
			folds.append(g)

# 그려지지 않고 빛에만 있는 것을 연다. 물과 젖은 길에 비치기만 하는 하늘이나, 화면 밖에서 그늘만 드리우는 것에 쓴다. unfold 로 닫는다.
func unseen() -> void:
	_fold = UNSEEN

# 두 모서리로 적는 상자
func block(lo: Vector3, hi: Vector3, mat: int, o: Dictionary = {}) -> int:
	return put(int(o.get("shape", S.BOX)), (lo + hi) * 0.5, (hi - lo).abs() * 0.5, mat, o)

# 두 점을 잇는 긴 재료. half 의 y 는 길이로 채운다. roll 은 길이 축 둘레로 돌리는 각도(도)다.
func bar(shape: int, a: Vector3, b: Vector3, w: float, d: float, mat: int, o: Dictionary = {}, roll: float = 0.0) -> int:
	var dir: Vector3 = (b - a).normalized()
	var q := Quaternion(Vector3.UP, dir) if dir.dot(Vector3.UP) > -0.9999 else Quaternion(Vector3.RIGHT, PI)
	q = q * Quaternion(Vector3.UP, deg_to_rad(roll))
	var opt: Dictionary = o.duplicate()
	opt["quat"] = q
	return put(shape, (a + b) * 0.5, Vector3(w, (b - a).length() * 0.5, d), mat, opt)

# 네모난 등. u 와 v 는 반 크기 벡터이고, 빛은 dir 쪽으로 나간다. inner 와 outer 는 빛이 퍼지는 각도(도)다.
func rect_light(at: Vector3, u: Vector3, v: Vector3, dir: Vector3, col: Color, power: float, inner: float, outer: float, group: int = 1) -> void:
	_l.append([at, 0.0, u, cos(deg_to_rad(inner)), v, cos(deg_to_rad(outer)), dir.normalized(), float(group), col, power, 0.0])

func ball_light(at: Vector3, radius: float, col: Color, power: float, group: int = 1) -> void:
	_l.append([at, 1.0, Vector3.ZERO, 0.0, Vector3.ZERO, 0.0, Vector3.DOWN, float(group), col, power, radius])

# 얼룩이나 칠. plane 은 F, k 는 종류마다 다른 치수(gl/matter.comp 의 marks 참고).
func mark(kind_: int, at: Vector3, half: Vector2, plane: int, col: Color, power: float, k: Vector4 = Vector4.ZERO, angle: float = 0.0) -> void:
	_k.append({"kind": kind_, "at": at, "half": half, "plane": plane, "col": col, "power": power, "k": k, "angle": deg_to_rad(angle), "zone": zone, "sprite": sprite})

# 벽에 칠한 글자. 그림은 bake.py 가 만들어 넘긴 판에서 읽는다.
func letters(word: String, at: Vector3, height: float, plane: int, col: Color, left: float) -> void:
	if not _glyph_at.has(word):
		return
	var r: Rect2 = _glyph_at[word]
	var w: float = height * r.size.x / r.size.y
	mark(K.GLYPH, at, Vector2(w * 0.5, height * 0.5), plane, col, left, Vector4(r.position.x / 1024.0, r.position.y / 512.0, r.end.x / 1024.0, r.end.y / 512.0))

func load_glyphs(png: String, table: Dictionary) -> void:
	var im: Image = Image.load_from_file(png)
	if im != null:
		im.convert(Image.FORMAT_R8)
		glyphs = im
	for key in table:
		var a: Array = table[key]
		_glyph_at[str(key)] = Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3]))

# 야외와 지하의 재질이나 도형이나 얼룩을 하나라도 썼는가. 쓰지 않은 방은 셰이더에 그 조각을 끼우지 않아 예전과 같은 속도로 굽는다.
func street() -> bool:
	for e in _p:
		if int(e["m"]) >= STREET or int(e["s"]) >= STREET * 2:
			return true
	for e in _k:
		if int(e["kind"]) >= STREET:
			return true
	return false

# ── 싸기 ──────────────────────────────────────────────────

func _bounds(e: Dictionary) -> AABB:
	var b := Basis(e["q"] as Quaternion)
	var h: Vector3 = e["h"]
	var r := Vector3(absf(b.x.x) * h.x + absf(b.y.x) * h.y + absf(b.z.x) * h.z, absf(b.x.y) * h.x + absf(b.y.y) * h.y + absf(b.z.y) * h.z,
		absf(b.x.z) * h.x + absf(b.y.z) * h.y + absf(b.z.z) * h.z) + Vector3(0.05, 0.05, 0.05)
	return AABB((e["at"] as Vector3) - r, r * 2.0)

static func par(z: float) -> float:
	return 1.0 - EYE_D / (EYE_D - z)

# 눈이 eye 에 있을 때 그 점이 그림에 찍히는 자리
static func spot(v: Vector3, eye: Vector2) -> Vector2:
	var q: float = par(v.z)
	return Vector2(v.x, v.y) * (1.0 - q) + eye * q

# 배치 자료에서 카메라 가운데가 움직이는 범위(왼쪽, 오른쪽, 위, 아래)를 읽는다. Stage.gd 의 _build_camera 와 같은 셈이다. 방 파일의 setting() 이 view 에 적는다.
# 화면을 넓게 잡는 싸움터(FIXED, ARENA_FOLLOW)는 다섯째부터 배율을 적는다. 첫 배율이 평소의 것이고, 범위도 그 배율에서 잰 것이다. 보스가 있는 방은 싸우는 동안
# 카메라가 더 물러나므로(scripts/boss/SentinelDirector.gd 의 FRAME_FAR) 그 배율을 뒤에 덧붙인다.
static func view_of(map: Dictionary) -> Array:
	var size: Vector2 = map["world_size"]
	var ground: float = float(map.get("ground_y", size.y - 120.0))
	match str(map.get("camera_mode", "HORIZONTAL")):
		"FIXED":
			# 방이 화면에 다 들어오게 물러나 방의 한가운데에 서 있다. 화면이 방보다 크면 엔진이 카메라를 한계의 한가운데로 옮기므로 남는 자리는 위아래로 똑같이 보인다
			return [size.x * 0.5, size.x * 0.5, size.y * 0.5, size.y * 0.5, minf(HALF.x * 2.0 / size.x, HALF.y * 2.0 / size.y)]
		"ARENA_FOLLOW":
			var h: Vector2 = HALF / 0.85
			var out: Array = [h.x, size.x - h.x, h.y, size.y - h.y, 0.85]
			if map.has("boss"):
				out.append(0.76)
			return out
		"VERTICAL":
			return [HALF.x, size.x - HALF.x, HALF.y - 200.0, ground + 120.0 - HALF.y]
	return [HALF.x, size.x - HALF.x, HALF.y - 200.0, ground + 200.0 - HALF.y]

# 단을 오르내리는 가로 방에서 카메라가 지나는 자리를 [왼쪽, 오른쪽, 위, 아래]로 STRIDE 마다 적는다. 다른 방은 빈 배열이다.
# 방 전체를 네모 하나로 보면 단의 속이나 높은 하늘처럼 화면에 들 일이 없는 데까지 굽고 내려받게 된다. 넉넉하게 잡되, 요원이 갈 수 없는 자리는 뺀다.
const STRIDE: float = 80.0
const AHEAD: float = 260.0      # 카메라가 요원보다 뒤처지거나 앞서는 거리. 대시와 넉백까지 친다
const JUMP: float = 245.0       # 이단 점프로 오르는 높이
const GLIDE: float = 0.25       # 대시를 섞어 활공할 때 옆으로 1px 가는 동안 내려앉는 몫
const OVER: float = 620.0       # 점프한 뒤 한 단 높은 데를 딛지 않고 활공으로 지나갈 수 있는 거리. 그동안 단을 따르는 카메라는 뛰어오른 단에 머문다
static func path_of(map: Dictionary) -> Array:
	var out: Array = []
	if map.is_empty():      # 배치 자료에 없는 방. 부품을 세워 보는 진열용 방이 그렇다
		return out
	var v: Array = view_of(map)
	if str(map.get("camera_mode", "HORIZONTAL")) != "HORIZONTAL" or float(v[3]) - float(v[2]) <= TALL:
		return out
	var wide: float = (map["world_size"] as Vector2).x
	var steps: bool = bool(map.get("camera_steps", false))
	var stands: Array = []                    # 딛는 데마다 [왼쪽, 오른쪽, 윗면]
	var at: float = 0.0
	while at < wide:
		stands.append([at, at + 20.0, minf(MapData.floor_top(map, at), MapData.floor_top(map, at + 20.0))])
		at += 20.0
	for e in map.get("platforms", []):
		var c: Vector2 = e["pos"]
		var h: float = float(e.get("w", 220.0)) * 0.5
		stands.append([c.x - h, c.x + h, c.y - 12.0])
	var x: float = float(v[0])
	while x < float(v[1]):
		var to: float = minf(x + STRIDE, float(v[1]))
		var a: float = 0.0 if x - AHEAD <= HALF.x else x - AHEAD
		var b: float = wide if to + AHEAD >= wide - HALF.x else to + AHEAD
		# 어디에서든 뛰어올라 활공으로 여기까지 올 때의 가장 높은 자리
		var high: float = 1e9
		for e in stands:
			high = minf(high, float(e[2]) - 28.0 - JUMP - 40.0 + GLIDE * maxf(0.0, maxf(a - float(e[1]), float(e[0]) - b)))
		for e in map.get("ceilings", []):     # 천장 밑으로 깊이 들어온 자리에서는 천장보다 높이 있을 수 없다
			if float(e["x0"]) <= a and float(e["x1"]) >= b:
				high = maxf(high, float(e["y"]) - 40.0)
		var low: float = -1e9                 # 가장 낮은 바닥
		var past: float = -1e9                # 활공으로 지나온 데까지 친 가장 낮은 바닥
		var u: float = a - OVER
		while u <= b + OVER:
			var top: float = MapData.floor_top(map, clampf(u, 0.0, wide))
			past = maxf(past, top)
			if u >= a and u <= b:
				low = maxf(low, top)
			u += 20.0
		out.append([x, to, clampf(high, float(v[2]), float(v[3])), clampf(minf(past - 160.0, low - 28.0) if steps else low, float(v[2]), float(v[3]))])
		x = to
	return out

# 카메라가 다니는 모양에 맞춰 눈을 어디에 둘지 정한다. 카메라가 다니지 않는 쪽으로는 그 자리에서 본 진짜 원근으로 굽고, 다니는 쪽으로는 그것이 화면에 드는
# 동안의 눈 가운데 한가운데에서 본다. 위아래로 조금만 다니는 방은 눈높이 하나로 넉넉하다.
func _aim() -> void:
	seats = []
	for e in path:
		seats.append([e[0], e[1], e[2], e[3], 1.0])
	if seats.is_empty():
		var first: float = float(view[4]) if view.size() > 4 else 1.0
		for i in range(4, maxi(5, view.size())):
			# 더 물러난 화면은 방의 끝에 먼저 닿으므로 다니는 범위가 그만큼 좁다
			var zoom: float = float(view[i]) if i < view.size() else 1.0
			var d: Vector2 = HALF / zoom - HALF / first
			seats.append([float(view[0]) + d.x, float(view[1]) - d.x, float(view[2]) + d.y, float(view[3]) - d.y, zoom])
	half = Vector2.ZERO
	for e in seats:
		half = half.max(HALF / float(e[4]))
	level = float(view[1]) - float(view[0]) < 1.0
	var deep: float = float(view[3]) - float(view[2])
	lift = [float(view[2]) - EYE_UP, float(view[3]) - EYE_UP, half.y + EYE_UP, half.y - EYE_UP] if deep > TALL else []
	# 낮은 방은 요원이 바닥에 서 있을 때, 곧 카메라가 가장 낮을 때의 눈에서 굽는다. 바닥이 600 이면 250(REST.y)이고 420 인 지하철은 70 이다
	rest = Vector2(float(view[0]) if level else REST.x, REST.y if deep > TALL else float(view[3]) - EYE_UP)

# 카메라가 다니는 동안 화면에 들어올 수 있는 그림 좌표의 네모. eye 는 그 그림을 구운 눈자리, q0 과 q1 은 그림에 든 시차의 범위다.
func reach(eye: Vector2, q0: float, q1: float) -> Rect2:
	var out := Rect2()
	for i in seats.size():
		var w: Rect2 = _window(seats[i], eye, q0, q1)
		out = w if i == 0 else out.merge(w)
	return out

# 그림 좌표의 네모 r 에서 화면에 들어올 때가 있는 만큼. 없으면 넓이가 0 이다.
func seen(r: Rect2, eye: Vector2, q0: float, q1: float) -> Rect2:
	var out := Rect2()
	for s in seats:
		var w: Rect2 = r.intersection(_window(s, eye, q0, q1))
		if w.has_area():
			out = out.merge(w) if out.has_area() else w
	return out

func _window(s: Array, eye: Vector2, q0: float, q1: float) -> Rect2:
	var h: Vector2 = HALF / float(s[4]) + Vector2(SLACK, SLACK)
	var out := Rect2()
	var first: bool = true
	for cx in [s[0], s[1]]:
		for cy in [s[2], s[3]]:
			var cam := Vector2(float(cx), float(cy))
			for q in [q0, q1]:
				var at: Vector2 = cam - (cam - Vector2(0.0, EYE_UP) - eye) * float(q)
				var r := Rect2(at - h, h * 2.0)
				out = r if first else out.merge(r)
				first = false
	return out

# 짓기가 끝나면 부른다. 도형을 셰이더가 읽는 꼴로 싸고, 구울 그림의 목록(jobs)을 함께 돌려준다.
# split 이 거짓이면 그림을 나누지 않고 shown 인 것을 모두 한 장에 담는다. 방이 아니라 장치 하나를 찍을 때 쓴다.
func pack(split: bool = true) -> Dictionary:
	var n: int = _p.size()
	var lo := PackedVector3Array()
	var hi := PackedVector3Array()
	for e in _p:
		var box: AABB = _bounds(e)
		lo.append(box.position)
		hi.append(box.end)
	var jobs: Array = []
	if split:
		_aim()
		jobs = _faces()
		jobs.append_array(_thin())
		jobs.append_array(_cards(lo, hi))
	var tree: Dictionary = _tree(lo, hi)
	var order: PackedInt32Array = tree["order"]
	var slot := PackedInt32Array()
	slot.resize(n)
	for i in n:
		slot[order[i]] = i
	var prims := PackedByteArray()
	prims.resize(n * 112)
	var marks := PackedFloat32Array()
	var many: int = 0
	for i in n:
		var e: Dictionary = _p[order[i]]
		var from: int = many
		if bool(e["takes"]):
			for k in _k:
				if _touches(k, e, lo[order[i]], hi[order[i]]):
					var at: Vector3 = k["at"]
					var h: Vector2 = k["half"]
					var c: Color = k["col"]
					var q: Vector4 = k["k"]
					marks.append_array([at.x, at.y, at.z, float(k["kind"]), float(k["plane"]), float(k["angle"]), h.x, h.y, c.r, c.g, c.b, float(k["power"]), q.x, q.y, q.z, q.w])
					many += 1
		var o: int = i * 112
		var f := PackedFloat32Array()
		var p: Vector3 = e["at"]
		var qt: Quaternion = e["q"]
		var hf: Vector3 = e["h"]
		var a: Vector4 = e["a"]
		var b: Vector4 = e["b"]
		var t: Color = e["tint"]
		f.append_array([p.x, p.y, p.z, float(e["s"]), qt.x, qt.y, qt.z, qt.w, hf.x, hf.y, hf.z, float(e["r"]), a.x, a.y, a.z, a.w, b.x, b.y, b.z, b.w, t.r, t.g, t.b, float(e["wear"])])
		var fb: PackedByteArray = f.to_byte_array()
		for j in 96:
			prims[o + j] = fb[j]
		prims.encode_u32(o + 96, int(e["m"]))
		prims.encode_u32(o + 100, (int(e["bits"]) & ~SEE) | (SEE if not split and bool(e["shown"]) else 0))
		prims.encode_u32(o + 104, int(e["seed"]) | (int(e.get("job", 0)) << 10))
		prims.encode_u32(o + 108, (from << 8) | mini(many - from, 255))
	var lamps := PackedFloat32Array()
	for e in _l:
		var c: Color = e[8]
		var w: float = float(e[9])
		lamps.append_array([e[0].x, e[0].y, e[0].z, e[1], e[2].x, e[2].y, e[2].z, e[3], e[4].x, e[4].y, e[4].z, e[5], e[6].x, e[6].y, e[6].z, e[7], c.r * w, c.g * w, c.b * w, e[10]])
	for e in jobs:
		var j: Dictionary = e
		var seen := PackedInt32Array()
		for i in j["prims"]:
			seen.append(slot[int(i)])
		j["see"] = seen
	return {"prims": prims, "nodes": tree["nodes"], "lamps": lamps.to_byte_array(), "marks": marks.to_byte_array(), "n_lamp": _l.size(), "n": n, "n_mark": many, "jobs": jobs, "slot": slot}

# 붙박이인 것과 움직이는 것의 자리 번호(첫 광선이 볼 것). 정답 그림과 빛줄기를 구울 때 쓴다.
func still() -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in _p.size():
		if str(_p[i]["sprite"]) == "" and int(_p[i]["fold"]) != UNSEEN:
			out.append(i)
	return out

# 깊이마다의 앞면. 자리와 물건이 같고 깊이가 비슷한 것끼리 한 장에 모은다.
func _cards(lo: PackedVector3Array, hi: PackedVector3Array) -> Array:
	var bag: Dictionary = {}
	for i in _p.size():
		var e: Dictionary = _p[i]
		if int(e["fold"]) >= 0:
			continue
		var z: float = float(e["z"])
		if is_nan(z):
			z = (e["at"] as Vector3).z if ROUND.has(int(e["s"])) else hi[i].z
		var key: String = "%s|%s" % [e["zone"], e["sprite"]]
		if not bag.has(key):
			bag[key] = []
		var area: float = (hi[i].x - lo[i].x) * (hi[i].y - lo[i].y)
		(bag[key] as Array).append([z, i, area * (1000.0 if int(e["own"]) >= 0 else 1.0)])
	var out: Array = []
	for key in bag:
		var list: Array = bag[key]
		var at_zone: String = str(key).get_slice("|", 0)
		list.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		var at: int = 0
		while at < list.size():
			var to: int = at
			var w: float = 0.0
			var zw: float = 0.0
			var wide: float = float(loose[at_zone]) if loose.has(at_zone) else _together(par(float(list[at][0])))
			while to < list.size() and par(float(list[at][0])) - par(float(list[to][0])) <= wide:
				w += float(list[to][2])
				zw += float(list[to][2]) * float(list[to][0])
				to += 1
			var z: float = snappedf(zw / w, 0.25)
			var q: float = par(z)
			var free: bool = str(key).ends_with("|")
			var seat: Vector2 = rest + (away.get(str(key).get_slice("|", 1), Vector2.ZERO) as Vector2)
			var all: Rect2 = reach(rest, q, q)
			var deep: float = BEHIND              # 먼 자리에서는 한 장에 모은 덩어리들의 앞면이 서로 이보다 멀 수 있다
			for j in range(at, to):
				if int(_p[int(list[j][1])]["own"]) >= 0:
					deep = maxf(deep, z - float(list[j][0]) + 2.0)
			var ids: Array = []
			var rects: Array = []
			var box := Rect2()
			for j in range(at, to):
				var i: int = int(list[j][1])
				var r: Rect2 = _shade(lo[i], hi[i], q, not free, seat)
				if free and not r.intersects(all):
					continue
				if free and seats.size() > 1:
					r = seen(r, rest, q, q)
					if not r.has_area():
						continue
				ids.append(i)
				rects.append(r)
			at = to
			var part: PackedStringArray = str(key).split("|")
			var turn: Array = range(ids.size())
			turn.sort_custom(func(a: int, b: int) -> bool: return (rects[a] as Rect2).position.x < (rects[b] as Rect2).position.x)
			var from: int = 0
			while from < turn.size():
				box = rects[turn[from]]
				var till: int = from + 1
				while till < turn.size() and (rects[turn[till]] as Rect2).position.x < box.end.x + APART:
					box = box.merge(rects[turn[till]])
					till += 1
				var mine := PackedInt32Array()
				var where: Array = []
				var solids: Array = []             # 옆면과 앞뒤를 가릴 때 쓴다(bake.py 의 lay)
				for j in range(from, till):
					var i: int = ids[turn[j]]
					mine.append(i)
					where.append(rects[turn[j]])
					_p[i]["job"] = out.size() + 1
					solids.append([snappedf(lo[i].x, 0.1), snappedf(lo[i].y, 0.1), snappedf(lo[i].z, 0.1), snappedf(hi[i].x, 0.1), snappedf(hi[i].y, 0.1), snappedf(hi[i].z, 0.1), int(_p[i]["own"])])
				from = till
				out.append(_eyed({"kind": "card", "zone": part[0], "sprite": part[1], "z": z, "eye": seat, "tol": deep, "prims": mine, "rects": where, "solids": solids, "box": box.grow(2.0).intersection(all) if free else box.grow(2.0)}))
	return out

# 시차가 q 인 자리에서 한 장에 모아도 되는 배율의 폭. 한 장에 모은 것은 눈이 구운 자리에서 멀어진 만큼 어긋난다. 높은 방의 먼 것은 눈이
# 1000px 가까이 오르내리는 동안 내내 화면에 들어 있으므로 그만큼 잘게 나눈다.
func _together(q: float) -> float:
	if lift.is_empty():
		return TOGETHER
	return TOGETHER * minf(1.0, 420.0 / minf((float(lift[1]) - float(lift[0])) * 0.5, half.y / (1.0 - q)))

# 그 그림을 어느 눈으로 볼지 적는다. 적지 않으면 옆으로는 나란히, 위아래로는 eye 의 높이에서 본다(Bake.gd 의 _options).
func _eyed(j: Dictionary) -> Dictionary:
	if level:
		j["one"] = true
	if not ["t", "b"].has(str(j.get("side", ""))) and int(j.get("axis", 0)) != 1:      # 누운 면은 그 면의 높이가 하나라서 눈높이도 하나면 된다
		j["lift"] = _rise(str(j["sprite"]) != "")
	return j

# 앞면 그림에서 도형 하나가 차지하는 네모. 가로는 그림의 깊이로, 세로는 제 깊이로 줄어든다.
func _shade(lo: Vector3, hi: Vector3, q: float, moving: bool, eye: Vector2) -> Rect2:
	var x0: float = eye.x + (lo.x - eye.x) * (1.0 - q)
	var x1: float = eye.x + (hi.x - eye.x) * (1.0 - q)
	if level:
		x0 = minf(spot(lo, eye).x, spot(Vector3(lo.x, lo.y, hi.z), eye).x)
		x1 = maxf(spot(hi, eye).x, spot(Vector3(hi.x, hi.y, lo.z), eye).x)
	var y0: float = minf(spot(lo, eye).y, spot(Vector3(lo.x, lo.y, hi.z), eye).y)
	var y1: float = maxf(spot(hi, eye).y, spot(Vector3(hi.x, hi.y, lo.z), eye).y)
	if not lift.is_empty():
		var s: Array = _rise(moving)
		y0 = minf(row(lo.y, lo.z, q, rest.y, s), row(lo.y, hi.z, q, rest.y, s))
		y1 = maxf(row(hi.y, lo.z, q, rest.y, s), row(hi.y, hi.z, q, rest.y, s))
	return Rect2(x0, y0, x1 - x0, y1 - y0).grow(3.0)

# 줄마다 눈높이를 잡을 때의 네 수: 카메라가 닿는 가장 높은 눈과 가장 낮은 눈, 화면에서 눈 아래로 보이는 길이와 눈 위로 보이는 길이.
# 움직이는 것은 지은 자리가 아니라 다니는 데서 보이므로 눈의 범위를 두지 않는다.
func _rise(moving: bool) -> Array:
	return [-1e6, 1e6, lift[2], lift[3]] if moving and not lift.is_empty() else lift

# 옆면처럼 칸마다 시차가 다른 그림의 좌표를 재는 눈높이. 그 면의 가운데 높이에 맞춘다. 멀리 떨어진 눈높이에서 재면 가로줄이 가파르게 기울어 담기므로
# 그림이 길어지고 위아래 끝이 실밥처럼 갈라진다.
func abreast(y0: float, y1: float, moving: bool = false) -> float:
	if lift.is_empty():
		return rest.y
	var y: float = (y0 + y1) * 0.5 - EYE_UP
	return y if moving else clampf(y, lift[0], lift[1])

# 시차 q 의 그림에서 높이 y 의 줄을 볼 눈높이. 그 줄이 화면에 드는 동안의 눈높이 가운데 한가운데다. 가까운 것은 바로 앞에서 보게 되고, 아주 먼 것은
# 방 어디에서나 보이므로 방의 한가운데에서 보게 된다. 셰이더의 eye_up(gl/base.comp)과 bake.py 의 eye_at 이 같은 셈을 한다.
static func eye_at(y: float, q: float, s: Array) -> float:
	return (clampf(y - float(s[2]) / (1.0 - q), s[0], s[1]) + clampf(y + float(s[3]) / (1.0 - q), s[0], s[1])) * 0.5

# 높이 y 깊이 z 의 점이 그 그림에서 놓이는 줄. at 은 그림 좌표를 재는 눈높이다. 줄마다 눈이 다르므로 반씩 좁혀 가며 찾는다.
static func row(y: float, z: float, q: float, at: float, s: Array) -> float:
	var r: float = (1.0 - q) / (1.0 - par(z))      # 눈에서 그 점까지가 그림의 면까지의 몇 배인가
	var a: float = float(s[0]) + (y - float(s[0])) / r
	var b: float = float(s[1]) + (y - float(s[1])) / r
	var lo: float = minf(a, b)
	var hi: float = maxf(a, b)
	for i in 48:
		var mid: float = (lo + hi) * 0.5
		var e: float = eye_at(mid, q, s)
		if e + (mid - e) * r < y:
			lo = mid
		else:
			hi = mid
	return at + ((lo + hi) * 0.5 - at) * (1.0 - q)

# 덩어리의 면 가운데 보일 때가 있는 것. 다른 덩어리에 파묻힌 데와 카메라가 닿지 않는 데는 빼고 드러난 만큼만 굽는다.
func _faces() -> Array:
	var out: Array = []
	for m in masses.size():
		var g: Dictionary = masses[m]
		var aside: Vector2 = away.get(str(g["sprite"]), Vector2.ZERO)
		var ey0: float = float(view[2]) - EYE_UP + aside.y
		var ey1: float = float(view[3]) - EYE_UP + aside.y
		var lo: Vector3 = g["lo"]
		var hi: Vector3 = g["hi"]
		var cut: float = float(g["cut"])
		var moving: bool = str(g["sprite"]) != ""
		var from: int = int(g["of"]) if int(g["of"]) >= 0 else m
		var ids := PackedInt32Array()
		var near := PackedInt32Array()
		for i in _p.size():
			if int(_p[i]["own"]) == from:
				ids.append(i)
				near.append(i)
			elif int(g["with"]) >= 0 and int(_p[i]["own"]) == int(g["with"]):
				near.append(i)
		near.append_array(g["past"])
		var bits: int = OWNED | ((clampi(int(ceilf((float(g["tol"]) - 1.5) / 1.5)), 0, 7)) << 5)
		for side in str(g["drop"]):
			bits |= int(CUT[side])
		for side in str(g["sides"]):
			var bare: Rect2 = Rect2(0.0, 0.0, 1.0, 1.0) if moving else _bare(m, str(side))
			if bare.size == Vector2.ZERO:
				continue
			var j: Dictionary = {"kind": "fold", "zone": g["zone"], "sprite": g["sprite"], "side": str(side), "look": g["look"], "own": from, "prims": near, "tol": g["tol"], "planes": [], "sees": []}
			var knots: Array = []
			var zb: float = lerpf(hi.z, lo.z, bare.end.y)
			var df: float = par(zb) - par(hi.z)
			var eye: Vector2 = rest + aside
			if side == "l" or side == "r":
				var d: float = 1.0 if side == "r" else -1.0
				var x: float = hi.x if side == "r" else lo.x
				var far: float = half.x / (1.0 - par(zb))
				eye = Vector2(x + d * far, abreast(lo.y, hi.y, moving) + aside.y)
				if not moving:
					eye.x = clampf(eye.x, float(view[0]), float(view[1]))
				var open: float = (eye.x - x) * d
				if (open < 4.0 or open * df < 1.5) and cut <= 0.0:
					continue
				knots = [[x - d * (cut + _lap(str(g["zone"]), hi.z)), hi.z], [x - d * cut, hi.z]]
				(j["planes"] as Array).append(Vector4(0.0, 0.0, 1.0, hi.z))
				(j["sees"] as Array).append([0.0, 0.0, 1.0])
				if cut > 0.0:
					knots.append([x, hi.z - cut])
					var s: float = sqrt(0.5)
					(j["planes"] as Array).append(Vector4(d * s, 0.0, s, (d * (x - d * cut) + hi.z) * s))
					(j["sees"] as Array).append([d, 0.0, EYE_D - hi.z - d * (x - d * cut)])
				if open > 4.0 and hi.z - cut - zb > 2.0:
					knots.append([x, zb])
					(j["planes"] as Array).append(Vector4(d, 0.0, 0.0, d * x))
					(j["sees"] as Array).append([d, 0.0, -d * x])
				if not bool(g["lip"]) and knots.size() > 2:      # 차처럼 모서리가 둥근 몸은 앞 테에 먼 끝의 지붕까지 담겨 가시처럼 솟는다
					knots.remove_at(0)
					(j["planes"] as Array).remove_at(0)
					(j["sees"] as Array).remove_at(0)
				j["axis"] = 0
				j["span"] = [lerpf(lo.y, hi.y, bare.position.x), lerpf(lo.y, hi.y, bare.end.x)]
			else:
				var d: float = 1.0 if side == "b" else -1.0
				var y: float = hi.y if side == "b" else lo.y
				if hi.z - lo.z < 8.0:
					continue
				var e0: float = ey0 if not moving else minf(ey0, y - 420.0)
				var e1: float = ey1
				if not lift.is_empty():           # 그 면이 화면에 드는 동안의 눈높이만 친다
					e0 = y - (half.y + EYE_UP + SLACK) / (1.0 - par(zb))
					e1 = y + (half.y - EYE_UP + SLACK) / (1.0 - par(zb))
					if not moving:
						e0 = maxf(e0, ey0)
						e1 = minf(e1, ey1)
				if side == "t":
					if (y - e0) * df < 1.0:
						continue
					eye.y = minf(ey0 + (ey1 - ey0) * 0.75, y - 0.55 * (y - e0)) if lift.is_empty() else minf(e0 + (minf(e1, y) - e0) * 0.75, y - 0.55 * (y - e0))
				else:
					if (e1 - y) * df < 1.0:
						continue
					eye.y = e1
				eye.x = clampf((lo.x + hi.x) * 0.5, float(view[0]), float(view[1])) if not moving else (lo.x + hi.x) * 0.5
				knots = [[y - d * _lap(str(g["zone"]), hi.z), hi.z], [y, hi.z], [y, zb]]
				j["planes"] = [Vector4(0.0, 0.0, 1.0, hi.z), Vector4(0.0, d, 0.0, d * y)]
				j["sees"] = [[0.0, 0.0, 1.0], [0.0, d, -d * y]]
				j["axis"] = 1
				j["span"] = [lerpf(lo.x, hi.x, bare.position.x), lerpf(lo.x, hi.x, bare.end.x)]
			j["eye"] = eye
			j["knots"] = knots
			# 다른 덩어리와 맞닿아 잘린 끝. 그 선 너머는 상대의 속이므로 담지 않는다. 담으면 네모난 그림의 귀퉁이가 상대의 면을 덮는다
			if not lift.is_empty() and not moving:
				var more: float = 1.0 if int(j["axis"]) == 1 else 0.0      # 두 그림의 가장자리가 함께 흐려져 뒤가 비치지 않게 한쪽만 조금 넘긴다
				j["ends"] = [float(j["span"][0]) - more if bare.position.x > 0.0 else -1e6, float(j["span"][1]) + more if bare.end.x < 0.99999 else 1e6]
			j["box"] = _fold_box(j, moving)
			if (j["box"] as Rect2).size.x < 1.0 or (j["box"] as Rect2).size.y < 1.0:
				continue
			bits |= int(CUT[side])
			out.append(_eyed(j))
		for i in ids:
			# 덩어리의 끝까지 닿은 도형만 그 옆면을 내준다. 안쪽에 있는 것의 옆면은 따로 구운 면이 덮지 않는다
			var b: AABB = _bounds(_p[i])
			var give: int = bits
			var off: Dictionary = {"l": b.position.x - lo.x, "r": b.end.x - hi.x, "t": b.position.y - lo.y, "b": b.end.y - hi.y}
			for side in off:
				if absf(float(off[side])) > cut + 4.0:
					give &= ~int(CUT[side])
			_p[i]["bits"] = int(_p[i]["bits"]) | give
	return out

# 옆면 그림이 앞면 뒤로 겹쳐 들어가는 길이. 아주 먼 덩어리는 그림이 성겨서 두 그림의 가장자리가 저마다 화소 하나만큼 흐려진다.
# 그 폭보다 넓게 겹치지 않으면 모서리를 따라 뒤의 하늘이 가는 줄로 비친다.
func _lap(at_zone: String, z: float) -> float:
	var near: float = 1.0 - par(z)
	return 3.0 if near > 0.4 else 2.5 / (float(dots.get(at_zone, 2.0)) * maxf(0.4, near) * near)

# 접힌 그림이 차지하는 네모
func _fold_box(j: Dictionary, moving: bool) -> Rect2:
	var eye: Vector2 = j["eye"]
	var out := Rect2()
	var q0: float = 9.0
	var q1: float = -9.0
	var first: bool = true
	for e in j["knots"]:
		var u: float = float(e[0])
		var z: float = float(e[1])
		q0 = minf(q0, par(z))
		q1 = maxf(q1, par(z))
		for v in j["span"]:
			var at: Vector2 = spot(Vector3(u, float(v), z) if int(j["axis"]) == 0 else Vector3(float(v), u, z), eye)
			out = Rect2(at, Vector2.ZERO) if first else out.expand(at)
			first = false
	out = out.grow(2.5)
	return out if moving else seen(out, eye, q0, q1)

# 띠의 네모(bands). 적은 그대로 쓰되 카메라가 어디에 서도 보이지 않는 데는 뺀다.
func _band_box(j: Dictionary, box: Rect2, moving: bool) -> Rect2:
	var q0: float = 9.0
	var q1: float = -9.0
	for e in j["knots"]:
		q0 = minf(q0, par(float(e[1])))
		q1 = maxf(q1, par(float(e[1])))
	box = box.grow_individual(0.0, 2.0, 0.0, 2.0)      # 이웃한 띠와 조금 겹친다. 끝만 맞대면 그 줄에서 뒤가 비쳐 가는 선이 선다
	return box if moving else seen(box, j["eye"], q0, q1)

# 덩어리의 한 면에서 다른 덩어리 밖으로 드러난 데. 돌려주는 네모의 x 는 면의 길이 방향, y 는 앞(0)에서 뒤(1)로 간 비율이다.
func _bare(m: int, side: String) -> Rect2:
	var lo: Vector3 = masses[m]["lo"]
	var hi: Vector3 = masses[m]["hi"]
	const N: int = 24
	var u0: int = N
	var u1: int = -1
	var w1: int = -1
	var by: Array = _by(m, side)
	if not lift.is_empty():
		return _open(lo, hi, side == "l" or side == "r", by)
	for i in N:
		for j in N:
			var u: float = (float(i) + 0.5) / float(N)
			var w: float = (float(j) + 0.5) / float(N)
			var at := Vector3(0.0, 0.0, lerpf(hi.z, lo.z, w))
			match side:
				"l":
					at = Vector3(lo.x - 1.0, lerpf(lo.y, hi.y, u), at.z)
				"r":
					at = Vector3(hi.x + 1.0, lerpf(lo.y, hi.y, u), at.z)
				"t":
					at = Vector3(lerpf(lo.x, hi.x, u), lo.y - 1.0, at.z)
				"b":
					at = Vector3(lerpf(lo.x, hi.x, u), hi.y + 1.0, at.z)
			var open: bool = true
			for b in by:
				if (b as AABB).has_point(at):
					open = false
					break
			if open:
				u0 = mini(u0, i)
				u1 = maxi(u1, i)
				w1 = maxi(w1, j)
	if u1 < 0:
		return Rect2()
	var a: float = maxf(0.0, float(u0) - 0.5) / float(N)
	var b: float = minf(float(N), float(u1) + 1.5) / float(N)
	return Rect2(a if u0 > 0 else 0.0, 0.0, (b if u1 < N - 1 else 1.0) - (a if u0 > 0 else 0.0), 1.0 if w1 == N - 1 else (float(w1) + 1.5) / float(N))

# _bare 를 막는 상자의 모서리에서 잘라 정확히 셈한다. 높은 방의 벽은 길어서 스물넷으로 나눈 한 칸이 70px 을 넘고, 그만큼 턱 속으로 내려간 옆면이
# 턱의 윗면을 덮는다. 낮은 방은 이미 구운 방과 같은 그림이 나와야 하므로 예전 셈을 쓴다.
func _open(lo: Vector3, hi: Vector3, wall: bool, by: Array) -> Rect2:
	var from: float = lo.y if wall else lo.x
	var to: float = hi.y if wall else hi.x
	var us: Array = [from, to]
	var zs: Array = [lo.z, hi.z]
	for e in by:
		var b: AABB = e
		us.append_array([clampf(b.position.y if wall else b.position.x, from, to), clampf(b.end.y if wall else b.end.x, from, to)])
		zs.append_array([clampf(b.position.z, lo.z, hi.z), clampf(b.end.z, lo.z, hi.z)])
	us.sort()
	zs.sort()
	var u0: float = 1e9
	var u1: float = -1e9
	var z0: float = 1e9
	for i in us.size() - 1:
		for j in zs.size() - 1:
			if float(us[i + 1]) - float(us[i]) < 0.5 or float(zs[j + 1]) - float(zs[j]) < 0.5:
				continue
			var u: float = (float(us[i]) + float(us[i + 1])) * 0.5
			var z: float = (float(zs[j]) + float(zs[j + 1])) * 0.5
			var open: bool = true
			for e in by:
				var b: AABB = e
				if z > b.position.z and z < b.end.z and u > (b.position.y if wall else b.position.x) and u < (b.end.y if wall else b.end.x):
					open = false
					break
			if open:
				u0 = minf(u0, float(us[i]))
				u1 = maxf(u1, float(us[i + 1]))
				z0 = minf(z0, float(zs[j]))
	if u1 < u0:
		return Rect2()
	return Rect2((u0 - from) / (to - from), 0.0, (u1 - u0) / (to - from), (hi.z - z0) / (hi.z - lo.z))

# 덩어리의 한 면 바로 앞을 막을 수 있는 다른 덩어리들의 상자
func _by(m: int, side: String) -> Array:
	var lo: Vector3 = masses[m]["lo"]
	var hi: Vector3 = masses[m]["hi"]
	match side:
		"l":
			hi.x = lo.x - 0.9
			lo.x -= 1.1
		"r":
			lo.x = hi.x + 0.9
			hi.x += 1.1
		"t":
			hi.y = lo.y - 0.9
			lo.y -= 1.1
		"b":
			lo.y = hi.y + 0.9
			hi.y += 1.1
	var here := AABB(lo, hi - lo)
	var out: Array = []
	if not lift.is_empty():      # 높은 방에서는 덩어리로 묶지 않은 벽과 판도 막는 것으로 친다. 그늘만 드리우고 보이지 않는 것은 뺀다
		for e in _p:
			if int(e["own"]) >= 0 or int(e["fold"]) >= 0 or int(e["s"]) != S.BOX or str(e["sprite"]) != "" or not bool(e["shown"]):
				continue
			if not (e["q"] as Quaternion).is_equal_approx(Quaternion.IDENTITY):
				continue
			var b := AABB((e["at"] as Vector3) - (e["h"] as Vector3), (e["h"] as Vector3) * 2.0)
			if b.intersects(here):
				out.append(b)
	for i in masses.size():
		if i == m or i == int(masses[m]["of"]) or bool(masses[i]["hollow"]) or str(masses[i]["sprite"]) != "":
			continue
		var b := AABB(masses[i]["lo"], (masses[i]["hi"] as Vector3) - (masses[i]["lo"] as Vector3))
		if b.intersects(here):
			out.append(b)
	return out

# 화면과 나란하지 않은 얇은 것
func _thin() -> Array:
	var out: Array = []
	for m in folds.size():
		var g: Dictionary = folds[m]
		var a: Vector2 = g["a"]
		var b: Vector2 = g["b"]
		if a.y < b.y:                     # 앞쪽 끝부터 적는다
			a = g["b"]
			b = g["a"]
		var ids := PackedInt32Array()
		var of: int = int(g.get("of", m))      # 띠는 다른 면에 지은 도형을 함께 쓴다(bands)
		for i in _p.size():
			if int(_p[i]["fold"]) == of:
				ids.append(i)
		var moving: bool = str(g["sprite"]) != ""
		var aside: float = (away.get(str(g["sprite"]), Vector2.ZERO) as Vector2).y
		if g.has("knots"):                 # 누운 통이나 앞뒤로 기운 면. 가로로는 나란히, 위아래로는 그 높이에서 가장 가까운 눈높이에서 본다
			var ks: Array = g["knots"]
			var way: Dictionary = {"kind": "fold", "zone": g["zone"], "sprite": g["sprite"], "side": "x", "look": "", "prims": ids, "tol": 0.0, "planes": [], "sees": g["sees"],
				"axis": int(g.get("axis", 1)), "span": [g["y0"], g["y1"]], "knots": ks,
				"eye": Vector2(clampf((float(g["y0"]) + float(g["y1"])) * 0.5, float(view[0]), float(view[1])), abreast(float(ks[0][0]), float(ks[ks.size() - 1][0]), moving) + aside)}
			if int(way["axis"]) == 0:      # 세로로 선 통은 바로 앞에서 본다
				way["eye"] = Vector2(clampf((float(ks[0][0]) + float(ks[ks.size() - 1][0])) * 0.5, float(view[0]), float(view[1])), abreast(float(g["y0"]), float(g["y1"]), moving) + aside)
			if g.has("box"):                   # 그림의 네모와 눈자리를 직접 적은 띠(bands)
				way["eye"] = Vector2(float(g["eye"]), (way["eye"] as Vector2).y)
			way["box"] = _fold_box(way, moving) if not g.has("box") else _band_box(way, g["box"], moving)
			if (way["box"] as Rect2).size.x >= 1.0 and (way["box"] as Rect2).size.y >= 1.0:
				out.append(_eyed(way))
			continue
		var eye := Vector2(float(g["eye"]), abreast(float(g["y0"]), float(g["y1"]), moving) + aside)
		if is_nan(eye.x):
			var x: float = (a.x + b.x) * 0.5
			var far: float = half.x - 20.0
			eye.x = clampf(x + far, float(view[0]), float(view[1])) if not moving else x + far
			if absf(eye.x - x) < 300.0:
				eye.x = clampf(x - far, float(view[0]), float(view[1]))
			if absf(a.x - b.x) > absf(a.y - b.y):      # 화면과 나란한 데 가까운 것은 바로 앞에서 본다
				eye.x = clampf(x, float(view[0]), float(view[1]))
		var n := Vector2(a.y - b.y, b.x - a.x).normalized()      # 면이 보는 쪽(x, z)
		if n.x * float(g["way"]) < 0.0:
			n = -n
		var sees: Array = [0.0, 0.0, 1.0] if float(g["way"]) == 0.0 else [n.x, 0.0, n.y * (EYE_D - a.y) - n.x * a.x]
		var j: Dictionary = {"kind": "fold", "zone": g["zone"], "sprite": g["sprite"], "side": "x", "look": "", "prims": ids, "tol": 0.0, "planes": [], "sees": [sees],
			"axis": 0, "span": [g["y0"], g["y1"]], "eye": eye, "knots": [[a.x, a.y], [b.x, b.y]]}
		j["box"] = _fold_box(j, moving)
		if (j["box"] as Rect2).size.x < 1.0 or (j["box"] as Rect2).size.y < 1.0:
			continue
		out.append(_eyed(j))
	return out

# 얼룩이 그 도형의 면에 닿는가. 같은 자리에서 지었고, 네모가 겹치고, 면의 깊이가 8px 안에 있어야 한다.
func _touches(k: Dictionary, e: Dictionary, lo: Vector3, hi: Vector3) -> bool:
	if str(k["zone"]) != str(e["zone"]) or str(k["sprite"]) != str(e["sprite"]):
		return false
	var at: Vector3 = k["at"]
	var h: Vector2 = k["half"]
	var r: float = maxf(h.x, h.y) if float(k["angle"]) != 0.0 else 0.0
	var hx: float = maxf(h.x, r)
	var hy: float = maxf(h.y, r)
	match int(k["plane"]):
		F.WALL:
			return at.x + hx > lo.x and at.x - hx < hi.x and at.y + hy > lo.y and at.y - hy < hi.y and absf(hi.z - at.z) < 8.0
		F.TOP:
			return at.x + hx > lo.x and at.x - hx < hi.x and at.z + hy > lo.z and at.z - hy < hi.z and absf(lo.y - at.y) < 8.0
	return at.z + hx > lo.z and at.z - hx < hi.z and at.y + hy > lo.y and at.y - hy < hi.y and minf(absf(hi.x - at.x), absf(lo.x - at.x)) < 8.0

# 감싸는 상자의 나무(BVH). 넓이로 견주어 가르는 자리를 고른다.
func _tree(lo: PackedVector3Array, hi: PackedVector3Array) -> Dictionary:
	var n: int = lo.size()
	var order := PackedInt32Array(range(n))
	var mid := PackedVector3Array()
	for i in n:
		mid.append((lo[i] + hi[i]) * 0.5)
	var bytes := PackedByteArray()
	bytes.resize(maxi(1, n * 2) * 32)
	var used: int = 1
	var todo: Array = [[0, 0, n]]
	const BINS: int = 12
	while not todo.is_empty():
		var job: Array = todo.pop_back()
		var at: int = job[0]
		var a: int = job[1]
		var b: int = job[2]
		var bl := Vector3(1e9, 1e9, 1e9)
		var bh := -bl
		var cl := bl
		var ch := bh
		for i in range(a, b):
			var k: int = order[i]
			bl = bl.min(lo[k])
			bh = bh.max(hi[k])
			cl = cl.min(mid[k])
			ch = ch.max(mid[k])
		var o: int = at * 32
		for j in 3:
			bytes.encode_float(o + j * 4, bl[j])
			bytes.encode_float(o + 16 + j * 4, bh[j])
		var best: float = float(b - a) * _area(bh - bl) * 1.2
		var axis: int = -1
		var cut: float = 0.0
		if b - a > 2:
			for ax in 3:
				var w: float = ch[ax] - cl[ax]
				if w < 0.01:
					continue
				var cnt := PackedInt32Array()
				cnt.resize(BINS)
				var blo: Array = []
				var bhi: Array = []
				for j in BINS:
					blo.append(Vector3(1e9, 1e9, 1e9))
					bhi.append(Vector3(-1e9, -1e9, -1e9))
				for i in range(a, b):
					var k: int = order[i]
					var j: int = mini(BINS - 1, int((mid[k][ax] - cl[ax]) / w * BINS))
					cnt[j] += 1
					blo[j] = (blo[j] as Vector3).min(lo[k])
					bhi[j] = (bhi[j] as Vector3).max(hi[k])
				var left: Array = []
				var l := Vector3(1e9, 1e9, 1e9)
				var h := -l
				var c: int = 0
				for j in BINS - 1:
					l = l.min(blo[j])
					h = h.max(bhi[j])
					c += cnt[j]
					left.append(float(c) * _area(h - l) if c > 0 else 0.0)
				l = Vector3(1e9, 1e9, 1e9)
				h = -l
				c = 0
				for j in range(BINS - 1, 0, -1):
					l = l.min(blo[j])
					h = h.max(bhi[j])
					c += cnt[j]
					if c == 0 or c == b - a:
						continue
					var cost: float = float(left[j - 1]) + float(c) * _area(h - l) + _area(bh - bl) * 0.6
					if cost < best:
						best = cost
						axis = ax
						cut = cl[ax] + w * float(j) / float(BINS)
		var m: int = a
		if axis >= 0:
			var z: int = b - 1
			while m <= z:
				if mid[order[m]][axis] < cut:
					m += 1
				else:
					var t: int = order[m]
					order[m] = order[z]
					order[z] = t
					z -= 1
		if axis < 0 or m == a or m == b:
			bytes.encode_u32(o + 12, a)
			bytes.encode_u32(o + 28, b - a)
			continue
		bytes.encode_u32(o + 12, used)
		bytes.encode_u32(o + 28, 0)
		todo.append([used, a, m])
		todo.append([used + 1, m, b])
		used += 2
	return {"nodes": bytes.slice(0, used * 32), "order": order}

func _area(d: Vector3) -> float:
	return maxf(0.0, d.x * d.y + d.y * d.z + d.z * d.x)
