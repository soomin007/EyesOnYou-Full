extends "res://tools/bake/parts/Rail.gd"

# 요원이 걷는 선로를 달리는 열차. 방을 구울 때 함께 짓지만 방에 세워 두지 않고, 게임이 이름으로 꺼내 선로 위를 달리게 한다(scripts/gfx/TrainArt.gd).
# 차 한 량이 그림 하나이다. 눈이 지나가는 동안 앞얼굴과 옆구리와 뒷면이 차례로 보여야 하므로 량마다 여섯 면이 저마다 제 깊이를 갖는다.
#
#	var tr: RefCounted = Train.new(kit)
#	tr.y = GROUND        침목의 윗면. 요원이 딛는 바닥이다
#	tr.z = TRACK_Z       두 레일의 가운데. 요원의 줄(깊이 0)이 두 레일 사이에 들어야 치이는 것이 말이 된다
#	tr.high = 130.0      바닥에서 지붕까지. 치이는 높이와 같아야 한다. 요원의 원점이 발이므로 지붕에 닿지 않게 뛴 발이 그대로 지붕 위에 그려진다
#	k.sprite = "train_a"
#	tr.wagon(x - 80.0, x + 80.0, {"load": "box", "tint": tr.NAVY})
#
# 방 파일이 해야 할 일은 docs/design/gfx_guide.md 의 "선로를 달리는 열차" 에 적었다.

const WIDE: float = 42.0         # 차체의 반 폭. 요원의 줄을 앞뒤로 덮는다
const WHEEL: float = 12.5
const LINK: float = 10.0         # 량과 량 사이
const LAMP_LOW: float = 64.0     # 지붕에서 전조등까지. 지붕이 130 인 열차에서 잰 값이다
const LAMP_OFF: float = 25.0     # 선로 가운데에서 전조등까지

const NAVY: Color = Color(0.052, 0.088, 0.124)
const BRICK: Color = Color(0.178, 0.070, 0.042)
const SLATE: Color = Color(0.104, 0.122, 0.146)
const MASK: Color = Color(0.250, 0.268, 0.284)       # 앞얼굴
const FRAME: Color = Color(0.036, 0.040, 0.047)
const BELT: Color = Color(0.420, 0.230, 0.022)       # 앞얼굴 아래의 주의띠. 안전 노랑보다 바랜 색이다
const MARKER: Color = Color(1.0, 0.52, 0.15)
const LAMP: Color = Color(1.0, 0.86, 0.60)

var y: float = 420.0
var z: float = 6.0
var high: float = 130.0

# 게임(scripts/gfx/TrainArt.gd)에 넘기는 선로의 값. 방 파일의 rig()["track"] 에 넣는다. cars 는 [그림 이름, 짓는 자리, 길이] 의 배열이다.
static func rails_of(z_: float, roof: float, cars: Array) -> Dictionary:
	var long: Dictionary = {}
	for e in cars:
		long[str(e[0])] = float(e[2])
	return {"z": z_, "half": WIDE, "roof": roof, "link": LINK, "long": long, "lamps": [[roof - LAMP_LOW * fit(roof), z_ - LAMP_OFF], [roof - LAMP_LOW * fit(roof), z_ + LAMP_OFF]]}

# 앞머리의 창과 전조등과 통풍구는 지붕이 130 인 열차의 자리로 적었다. 지붕이 낮으면 이만큼 줄여서 앞얼굴 속에 다 들어가게 한다.
static func fit(roof: float) -> float:
	return clampf((roof - 27.0) / 103.0, 0.45, 1.3)

# ── 짐차 ──────────────────────────────────────────────────

# 낮은 틀에 짐을 하나 얹은 차. x0 과 x1 은 두 끝이고, 오른쪽 끝에서 다음 량으로 이어지는 연결기가 LINK 만큼 더 나간다.
# o: load("box" 화물 상자, "bars" 묶은 강재, "crates" 나무 궤짝, "flat" 빈 차), tint(짐의 색), bed(짐을 얹는 바닥의 높이 42), link(연결기. true)
func wagon(x0: float, x1: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var bed: float = y - float(o.get("bed", 42.0))
	_frame(x0, x1, bed)
	for s in [-1.0, 1.0]:
		_truck((x0 + x1) * 0.5 + ((x1 - x0) * 0.5 - 32.0) * float(s))
	if bool(o.get("link", true)):
		_link(x1, bed)
	match str(o.get("load", "box")):
		"bars":
			_bars(x0 + 3.0, x1 - 3.0, bed, o.get("tint", RUSTY * 1.2))
		"flat":
			pass      # 빈 차. 부르는 쪽이 다른 부품으로 짐을 얹는다
		"crates":
			_crates(x0 + 3.0, x1 - 3.0, bed, o.get("tint", Color(0.150, 0.112, 0.074)))
		_:
			p.container(x0 + 2.0, x1 - 2.0, bed, high + bed - y, z - WIDE + 2.0, z + WIDE - 2.0, o.get("tint", NAVY), 0.42)
			for x in [x0 + 5.0, x1 - 5.0]:      # 상자의 네 귀를 문 잠금쇠
				k.card(z + WIDE - 2.0)
				p.plate(Vector3(float(x) - 3.4, bed - 2.6, z + WIDE - 6.0), Vector3(float(x) + 3.4, bed + 2.0, z + WIDE - 0.6), Parts.STEEL_L * 0.8, 0.6)
				k.uncard()
	settle(was)

# 짐차의 틀. 옆보에 살이 서 있고 가운데에 표시등이 하나 켜져 있다
func _frame(x0: float, x1: float, bed: float) -> void:
	var c: float = (x0 + x1) * 0.5
	k.mass(Vector3(x0, bed, z - WIDE), Vector3(x1, bed + 11.0, z + WIDE), {"sides": "lrt", "tol": 4.0, "lip": false})
	k.block(Vector3(x0, bed, z - WIDE), Vector3(x1, bed + 11.0, z + WIDE - 1.6), Kit.M.PAINT, {"tint": FRAME, "wear": 0.5, "r": 0.5, "b": Vector4(0.7, 0.4, 0.0, 0.5)})
	for h in [0.0, 9.0]:
		p.plate(Vector3(x0, bed + float(h), z + WIDE - 2.6), Vector3(x1, bed + float(h) + 2.0, z + WIDE), FRAME * 1.6, 0.6)
	var n: int = maxi(2, int((x1 - x0) / 16.0))
	for i in n + 1:
		var x: float = lerpf(x0 + 1.4, x1 - 1.4, float(i) / float(n))
		p.plate(Vector3(x - 1.2, bed + 1.0, z + WIDE - 2.6), Vector3(x + 1.2, bed + 10.0, z + WIDE - 0.4), FRAME * 1.4, 0.55)
		if i < n:      # 되비침 띠
			k.block(Vector3(x + 3.4, bed + 4.0, z + WIDE - 1.8), Vector3(lerpf(x0 + 1.4, x1 - 1.4, float(i + 1) / float(n)) - 3.4, bed + 6.6, z + WIDE - 1.2), Kit.M.PAINT, {"tint": Color(0.30, 0.27, 0.20), "wear": 0.5, "r": 0.2})
	_marker(c, bed + 5.4)
	k.close()
	p.beam(Vector3(x0 + 2.0, bed + 17.0, z), Vector3(x1 - 2.0, bed + 17.0, z), 5.0, 7.0, FRAME * 0.8)

func _marker(x: float, at: float) -> void:
	p.plate(Vector3(x - 9.0, at - 4.4, z + WIDE - 2.0), Vector3(x + 9.0, at + 4.4, z + WIDE + 0.4), FRAME * 1.5, 0.5)
	k.put(Kit.S.BOX, Vector3(x, at, z + WIDE + 0.8), Vector3(7.0, 2.6, 0.8), Kit.M.GLOW, {"tint": MARKER, "b": Vector4(2.2, 0.0, 0.0, 0.0), "r": 0.6})

# 바퀴 두 쌍이 든 대차. 눈 쪽의 바퀴와 건너편의 바퀴가 저마다 제 레일 위에 있다
func _truck(x: float) -> void:
	var at: float = y - RAIL_TOP - WHEEL
	var gauge: float = GAUGE * 0.5 + 1.1
	for s in [-1.0, 1.0]:
		var wx: float = x + 19.0 * float(s)
		k.card(z - gauge + 2.0)
		disc(Vector3(wx, at, z - gauge), WHEEL, 2.4, Kit.M.RUST, {"tint": Color(0.090, 0.074, 0.060), "r": 0.6})
		disc(Vector3(wx, at, z - gauge + 2.6), WHEEL - 3.4, 0.6, Kit.M.PAINT, {"tint": FRAME * 0.8, "wear": 0.4})
		k.uncard()
		k.card(z + gauge + 3.0)
		disc(Vector3(wx, at, z + gauge - 2.6), WHEEL + 1.5, 0.8, Kit.M.STEEL, {"tint": Parts.BARE * 0.30, "b": Vector4(0.5, 0.0, 0.0, 0.0)})
		disc(Vector3(wx, at, z + gauge), WHEEL, 2.6, Kit.M.STEEL, {"tint": Parts.BARE * 0.44, "r": 0.5, "b": Vector4(0.45, 0.0, 0.0, 0.0)})
		disc(Vector3(wx, at, z + gauge + 2.6), WHEEL - 2.6, 0.6, Kit.M.RUST, {"tint": Color(0.070, 0.056, 0.046)})
		disc(Vector3(wx, at, z + gauge + 3.4), 4.2, 0.8, Kit.M.PAINT, {"tint": FRAME * 1.5, "wear": 0.6})
		k.uncard()
	# 바퀴 바깥의 옆틀과 축 상자, 가운데의 스프링
	k.card(z + 36.0)
	for s in [-1.0, 1.0]:
		var wx: float = x + 19.0 * float(s)
		p.plate(Vector3(wx - 5.4, at - 5.0, z + 30.0), Vector3(wx + 5.4, at + 4.6, z + 36.0), FRAME * 1.5, 0.6)
		disc(Vector3(wx, at, z + 36.6), 3.2, 0.7, Kit.M.PAINT, {"tint": FRAME * 2.2, "wear": 0.6})
	bar(Vector3(x - 25.0, at - 7.0, z + 33.0), Vector3(x + 25.0, at - 7.0, z + 33.0), 2.6, 2.8, FRAME * 1.4)
	k.put(Kit.S.TAPER, Vector3(x, at - 0.6, z + 33.0), Vector3(9.0, 5.6, 2.6), Kit.M.PAINT, {"tint": FRAME * 1.3, "wear": 0.6, "a": Vector4(1.0, 0.62, 0.0, 1.0)})
	k.put(Kit.S.COIL, Vector3(x, at - 1.4, z + 36.0), Vector3(4.6, 3.4, 3.4), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": FRAME * 2.0, "a": Vector4(2.8, 0.9, 0.0, 0.0)})
	k.uncard()

# 다음 량으로 이어지는 연결기와 제동 호스
func _link(x: float, bed: float) -> void:
	k.card(z + 8.0)
	bar(Vector3(x - 2.0, bed + 16.0, z), Vector3(x + LINK + 2.0, bed + 16.0, z), 3.0, 3.4, FRAME * 1.5)
	p.plate(Vector3(x + LINK * 0.5 - 3.6, bed + 11.0, z - 5.0), Vector3(x + LINK * 0.5 + 3.6, bed + 21.6, z + 6.0), FRAME * 2.0, 0.7)
	for e in [[-6.0, 7.0], [7.0, 9.0]]:
		p.sag(Vector3(x - 1.0, bed + 8.0, z + float(e[0])), Vector3(x + LINK + 1.0, bed + 8.0, z + float(e[0])), float(e[1]), 1.2, Parts.BLACK)
	k.uncard()

# 묶은 강재. 형강을 두 겹으로 눕히고 띠쇠로 조였다. 낮은 자재 열차의 짐이다
func _bars(x0: float, x1: float, bed: float, tint: Color) -> void:
	var top: float = y - high
	k.mass(Vector3(x0, top, z - WIDE + 4.0), Vector3(x1, bed, z + WIDE - 4.0), {"tol": 8.0, "hollow": true, "lip": false})
	var rows: int = maxi(1, int(round((bed - top) / 15.0)))
	var tall: float = (bed - top) / float(rows)
	var d: RandomNumberGenerator = dice(Vector3(x0, top, z))
	for j in rows:
		for i in 5:
			var bz: float = z + (float(i) - 2.0) * 15.0
			var by: float = bed - tall * (float(j) + 0.5)
			p.beam(Vector3(x0 + d.randf_range(0.0, 7.0), by, bz), Vector3(x1 - d.randf_range(0.0, 7.0), by, bz), 7.0, tall * 0.5 - 0.4, tint * d.randf_range(0.8, 1.2), 0.75, 90.0)
	for t in [0.2, 0.5, 0.8]:
		var x: float = lerpf(x0, x1, float(t))
		p.plate(Vector3(x - 2.0, top - 0.4, z + WIDE - 5.0), Vector3(x + 2.0, bed, z + WIDE - 3.6), FRAME * 2.0, 0.5)
	k.close()

# 크기가 다른 나무 궤짝을 나란히 얹었다
func _crates(x0: float, x1: float, bed: float, tint: Color) -> void:
	var d: RandomNumberGenerator = dice(Vector3(x0, bed, z))
	var x: float = x0
	while x < x1 - 14.0:
		var to: float = minf(x + d.randf_range(38.0, 58.0), x1)
		if x1 - to < 22.0:
			to = x1
		var top: float = y - high + (0.0 if x == x0 or to == x1 else d.randf_range(0.0, 12.0))
		k.mass(Vector3(x, top, z - WIDE + 6.0), Vector3(to - 1.4, bed, z + WIDE - 5.0), {"tol": 4.0})
		k.block(Vector3(x, top, z - WIDE + 6.0), Vector3(to - 1.4, bed, z + WIDE - 6.0), Kit.M.BOARD, {"tint": tint * d.randf_range(0.8, 1.2), "r": 0.5, "wear": 0.5, "b": Vector4(9.0, 0.0, 0.0, 0.3)})
		for h in [top + 3.0, bed - 3.0]:
			k.block(Vector3(x, float(h) - 2.6, z + WIDE - 7.0), Vector3(to - 1.4, float(h) + 2.6, z + WIDE - 5.0), Kit.M.BOARD, {"tint": tint * 0.8, "r": 0.4, "wear": 0.5})
		k.close()
		x = to

# ── 꼬리의 발판 ──────────────────────────────────────────────

# 열차의 꼬리에 매단 낮은 제동차. 지붕까지 뛰어오를 수 없는 사람이 딛고 오르는 디딤이다. x1 이 앞 차의 뒷면에 닿는 쪽이고, tall 은 바닥에서 윗면까지의 높이다.
# 윗면은 판정과 같은 높이에서 평평하고, 앞 모서리에 닳은 주의띠를 둘러 밟는 자리임을 알린다.
func step(x0: float, x1: float, tall: float) -> void:
	var was: int = k._p.size()
	var top: float = y - tall
	var c: float = (x0 + x1) * 0.5
	var f: float = z + WIDE - 4.0
	var foot: float = y - 24.0
	k.mass(Vector3(x0, top, z - WIDE + 4.0), Vector3(x1, foot, f), {"tol": 4.0, "lip": false})
	k.block(Vector3(x0, top, z - WIDE + 4.0), Vector3(x1, foot, f - 1.4), Kit.M.PAINT, {"tint": SLATE * 0.72, "wear": 0.5, "r": 0.8, "b": Vector4(0.8, 0.4, 0.0, 0.4), "takes": true, "seed": 83})
	k.block(Vector3(x0 + 1.0, top - 0.2, z - WIDE + 5.0), Vector3(x1 - 1.0, top + 2.0, f - 1.0), Kit.M.PAINT, {"tint": Parts.STEEL * 0.72, "wear": 0.7, "r": 0.4, "b": Vector4(0.8, 0.2, 0.0, 0.6), "takes": true})
	k.block(Vector3(x0 - 0.2, top - 0.2, f - 4.0), Vector3(x1, top + 6.4, f), Kit.M.PAINT, {"tint": BELT, "wear": 0.55, "r": 0.5, "takes": true, "seed": 85})
	k.mark(Kit.K.HAZARD, Vector3(c, top + 3.1, f), Vector2((x1 - x0) * 0.5, 3.4), Kit.F.WALL, Parts.INK, 1.0, Vector4(10.0, 1.0, 0.0, 0.0))
	for x in [x0 + 1.6, x1 - 1.6]:
		p.plate(Vector3(float(x) - 1.6, top + 6.0, f - 2.4), Vector3(float(x) + 1.6, foot, f), FRAME * 1.6, 0.6)
	p.plate(Vector3(x0, foot - 4.0, f - 2.4), Vector3(x1, foot, f), FRAME * 1.6, 0.6)
	k.block(Vector3(c - 13.0, top + 12.0, f - 1.6), Vector3(c + 13.0, foot - 9.0, f - 0.6), Kit.M.PAINT, {"tint": SLATE * 0.95, "wear": 0.45, "r": 0.6, "b": Vector4(0.8, 0.2, 0.0, 0.0)})      # 축전지 함의 뚜껑
	_marker(x0 + 11.0, foot - 5.2)
	k.close()
	# 바퀴 한 쌍과 옆틀
	var at: float = y - RAIL_TOP - WHEEL
	var gauge: float = GAUGE * 0.5 + 1.1
	k.card(z + gauge + 3.0)
	disc(Vector3(c, at, z + gauge - 2.6), WHEEL + 1.5, 0.8, Kit.M.STEEL, {"tint": Parts.BARE * 0.30, "b": Vector4(0.5, 0.0, 0.0, 0.0)})
	disc(Vector3(c, at, z + gauge), WHEEL, 2.6, Kit.M.STEEL, {"tint": Parts.BARE * 0.44, "r": 0.5, "b": Vector4(0.45, 0.0, 0.0, 0.0)})
	disc(Vector3(c, at, z + gauge + 2.6), WHEEL - 2.6, 0.6, Kit.M.RUST, {"tint": Color(0.070, 0.056, 0.046)})
	disc(Vector3(c, at, z + gauge + 3.4), 4.2, 0.8, Kit.M.PAINT, {"tint": FRAME * 1.5, "wear": 0.6})
	k.uncard()
	k.card(z - gauge + 2.0)
	disc(Vector3(c, at, z - gauge), WHEEL, 2.4, Kit.M.RUST, {"tint": Color(0.090, 0.074, 0.060), "r": 0.6})
	k.uncard()
	k.card(z + 34.0)
	p.plate(Vector3(c - 6.0, foot - 2.0, z + 29.0), Vector3(c + 6.0, at + 4.0, z + 34.0), FRAME * 1.5, 0.6)
	disc(Vector3(c, at, z + 34.6), 3.2, 0.7, Kit.M.PAINT, {"tint": FRAME * 2.2, "wear": 0.6})
	bar(Vector3(x0 + 3.0, foot + 1.6, z + 32.0), Vector3(x1 - 2.0, foot + 1.6, z + 32.0), 2.6, 2.8, FRAME * 1.4)
	k.uncard()
	settle(was)

# ── 앞머리 ────────────────────────────────────────────────

# 사람이 타지 않는 기관차. 오른쪽이 앞이다. 앞얼굴은 곧게 선 판이라야 눈이 지나갈 때 전조등과 감지 창이 제자리에서 돌아 나간다.
func head(x0: float, x1: float, o: Dictionary = {}) -> void:
	var was: int = k._p.size()
	var top: float = y - high
	var foot: float = y - 27.0
	var tint: Color = o.get("tint", SLATE)
	var body: Dictionary = {"tint": tint, "wear": 0.36, "r": 4.0, "b": Vector4(0.8, 0.4, 0.0, 0.0), "takes": true, "seed": 71}
	k.mass(Vector3(x0, top + 3.0, z - WIDE), Vector3(x1, foot, z + WIDE), {"cut": 3.0, "tol": 7.0, "lip": false})
	k.block(Vector3(x0, top + 3.0, z - WIDE), Vector3(x1, foot, z + WIDE), Kit.M.PAINT, body)
	_flank(x0, x1, top, foot, tint)
	_face(x1, top, foot)
	# 뒷면의 문과 손잡이
	p.plate(Vector3(x0 - 1.0, top + 14.0, z - 16.0), Vector3(x0 + 1.0, foot - 6.0, z + 16.0), tint * 0.7, 0.5)
	k.close()
	# 지붕의 냉각기와 점검 뚜껑. 밟는 자리로 보이지 않게 윗면이 어둡다
	for e in [[x0 + 14.0, x0 + 74.0, -26.0, 22.0], [x0 + 92.0, x0 + 122.0, -18.0, 14.0]]:
		k.mass(Vector3(float(e[0]), top, z + float(e[2])), Vector3(float(e[1]), top + 4.0, z + float(e[3])), {"sides": "lrt", "lip": false})
		p.plate(Vector3(float(e[0]), top, z + float(e[2])), Vector3(float(e[1]), top + 4.0, z + float(e[3])), FRAME * 1.2, 0.4, 0.8)
		k.close()
	for s in [-1.0, 1.0]:
		_truck((x0 + x1) * 0.5 + ((x1 - x0) * 0.5 - 38.0) * float(s))
	# 두 대차 사이에 매단 공기통과 축전지 함
	k.card(z + 30.0)
	p.plate(Vector3((x0 + x1) * 0.5 - 30.0, foot - 1.0, z - 20.0), Vector3((x0 + x1) * 0.5 + 6.0, y - 10.0, z + 30.0), FRAME * 1.2, 0.6)
	k.put(Kit.S.CYL, Vector3((x0 + x1) * 0.5 + 21.0, y - 19.0, z + 22.0), Vector3(7.0, 12.0, 7.0), Kit.M.PAINT, {"rot": Vector3(0.0, 0.0, 90.0), "tint": FRAME * 1.8, "wear": 0.5, "r": 2.6})
	k.uncard()
	# 앞의 연결기와 배장기
	k.mass(Vector3(x1 - 2.0, y - 24.0, z - 7.0), Vector3(x1 + 9.0, y - 13.0, z + 7.0), {"lip": false})
	p.plate(Vector3(x1 - 2.0, y - 24.0, z - 7.0), Vector3(x1 + 9.0, y - 13.0, z + 7.0), FRAME * 2.0, 0.7)
	k.close()
	k.mass(Vector3(x1 - 9.0, foot - 1.0, z - WIDE + 3.0), Vector3(x1 + 1.0, y - 7.4, z + WIDE - 3.0), {"sides": "lr", "tol": 7.0, "lip": false})
	k.put(Kit.S.TAPER, Vector3(x1 - 4.0, y - 17.4, z), Vector3(4.0, 10.0, WIDE - 4.0), Kit.M.PAINT, {"tint": FRAME * 1.7, "a": Vector4(0.7, 1.0, 0.0, 1.0), "wear": 0.6})
	k.close()
	settle(was)

# 앞머리의 옆구리. 판의 이음, 통풍구, 점검문, 앞얼굴에서 돌아온 감지 창과 주의띠
func _flank(x0: float, x1: float, top: float, foot: float, tint: Color) -> void:
	var f: float = z + WIDE
	var g: float = fit(high)
	k.block(Vector3(x1 - 42.0, top + 5.0, f - 2.0), Vector3(x1 - 3.4, foot - 15.0, f + 0.5), Kit.M.PAINT, {"tint": MASK, "wear": 0.38, "r": 0.6, "b": Vector4(0.8, 0.3, 0.0, 0.0), "takes": true, "seed": 73})
	k.block(Vector3(x1 - 33.0, top + 16.0 * g, f - 1.0), Vector3(x1 - 4.6, top + 47.0 * g, f + 0.9), Kit.M.PANE, {"tint": Color(0.012, 0.013, 0.016), "b": Vector4(0.0, 0.0, 0.7, 1.0), "r": 1.6})
	for x in [x0 + 62.0, x0 + 118.0]:
		k.block(Vector3(float(x) - 0.7, top + 6.0, f - 0.8), Vector3(float(x) + 0.7, foot - 14.0, f + 0.25), Kit.M.PLAIN, HOLE)
	# 통풍구
	k.block(Vector3(x0 + 9.0, top + 20.0 * g, f - 1.0), Vector3(x0 + 54.0, top + 62.0 * g, f + 0.2), Kit.M.PLAIN, HOLE)
	k.put(Kit.S.SLATS, Vector3(x0 + 31.5, top + 41.0 * g, f + 0.8), Vector3(22.5, 21.0 * g, 1.4), Kit.M.PAINT, {"tint": tint * 0.8, "wear": 0.4, "a": Vector4(5.4, 0.9, 0.8, 0.0)})
	for s in [-1.0, 1.0]:
		p.plate(Vector3(x0 + 31.5 + 23.5 * float(s) - 1.4, top + 20.0 * g - 1.4, f - 0.5), Vector3(x0 + 31.5 + 23.5 * float(s) + 1.4, top + 62.0 * g + 1.4, f + 1.6), tint * 0.9, 0.5)
		p.plate(Vector3(x0 + 8.0, top + (41.0 + 22.0 * float(s)) * g - 1.4, f - 0.5), Vector3(x0 + 55.0, top + (41.0 + 22.0 * float(s)) * g + 1.4, f + 1.6), tint * 0.9, 0.5)
	# 점검문과 손잡이
	p.plate(Vector3(x0 + 70.0, top + 18.0 * g, f - 0.5), Vector3(x0 + 110.0, foot - 18.0, f + 0.9), tint * 1.12, 0.42)
	k.put(Kit.S.CYL, Vector3(x0 + 104.0, top + 52.0 * g, f + 2.0), Vector3(0.9, 6.0, 0.9), Kit.M.STEEL, {"tint": Parts.BARE * 0.8})
	# 아래의 주의띠와 표시등
	k.block(Vector3(x0 + 1.0, foot - 12.0, f - 2.0), Vector3(x1 - 3.0, foot - 1.0, f + 0.6), Kit.M.PAINT, {"tint": BELT, "wear": 0.55, "r": 0.4, "b": Vector4(0.6, 0.3, 0.0, 0.0), "takes": true, "seed": 75})
	k.mark(Kit.K.HAZARD, Vector3((x0 + x1) * 0.5, foot - 6.5, f + 0.6), Vector2((x1 - x0) * 0.5 - 2.0, 5.6), Kit.F.WALL, Parts.INK, 1.0, Vector4(12.0, 1.0, 0.0, 0.0))
	k.mark(Kit.K.RUN, Vector3(x0 + 34.0, top + 74.0 * g, f), Vector2(26.0, 14.0 * g), Kit.F.WALL, Color(0.050, 0.034, 0.024), 0.7, Vector4(5.0, 0.3, 0.0, 0.0))
	_marker(x0 + 90.0, foot - 21.0)

# 앞얼굴. 밝은 가면에 검은 감지 창이 가로로 있고 그 밑에 전조등이 둘 켜져 있다
func _face(x: float, top: float, foot: float) -> void:
	var lie := Vector3(0.0, 0.0, 90.0)
	var g: float = fit(high)
	var big: float = minf(0.36 + 0.64 * g, 1.0)      # 전조등은 앞얼굴만큼 줄이지 않는다. 멀리서도 등으로 보여야 한다
	k.block(Vector3(x - 2.0, top + 5.0, z - WIDE + 4.0), Vector3(x + 0.5, foot - 15.0, z + WIDE - 4.0), Kit.M.PAINT, {"tint": MASK, "wear": 0.40, "r": 0.8, "b": Vector4(0.8, 0.3, 0.0, 0.0), "takes": true, "seed": 77})
	k.block(Vector3(x - 1.0, top + 16.0 * g, z - WIDE + 5.0), Vector3(x + 1.2, top + 47.0 * g, z + WIDE - 5.0), Kit.M.PANE, {"tint": Color(0.012, 0.013, 0.016), "b": Vector4(0.0, 0.0, 0.7, 1.0), "r": 1.6})
	for s in [-1.0, 1.0]:
		var at := Vector3(x + 1.0, top + LAMP_LOW * g, z + LAMP_OFF * float(s))
		k.put(Kit.S.TUBE, at + Vector3(0.6, 0.0, 0.0), Vector3(10.4 * big, 1.8, 10.4 * big), Kit.M.PAINT, {"rot": lie, "tint": FRAME * 1.4, "wear": 0.4, "a": Vector4(2.6, 0.0, 0.0, 0.0)})
		k.put(Kit.S.CYL, at + Vector3(0.4, 0.0, 0.0), Vector3(8.0 * big, 1.2, 8.0 * big), Kit.M.GLOW, {"rot": lie, "tint": LAMP, "b": Vector4(7.0, 0.0, 0.0, 0.0), "r": 0.6})
	k.block(Vector3(x - 1.0, foot - 13.0, z - WIDE + 4.0), Vector3(x + 0.8, foot - 1.0, z + WIDE - 4.0), Kit.M.PAINT, {"tint": BELT, "wear": 0.5, "r": 0.4, "takes": true, "seed": 79})
	k.mark(Kit.K.HAZARD, Vector3(x + 0.8, foot - 7.0, z), Vector2(WIDE - 5.0, 6.0), Kit.F.SIDE, Parts.INK, 1.0, Vector4(12.0, 1.0, 0.0, 0.0))
