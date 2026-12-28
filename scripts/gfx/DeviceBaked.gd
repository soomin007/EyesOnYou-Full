class_name DeviceBaked
extends RefCounted

# 구운 장치 조각(BakedDevice)으로 DeviceArt 와 StageProps 의 장치를 그린다. TexLook 이 켜져 있을 때 DeviceArt 의 함수가 첫머리에서 부른다.
# 함수의 이름과 인자와 돌려주는 노드는 DeviceArt 와 같다. 부르는 쪽은 어느 그림인지 몰라도 되고, 움직임과 색은 그대로 노드에 준다.
#
# 붙박이를 방과 함께 구웠으면(DeviceArt.baked_in) 방 그림에 이미 들어 있으므로 DeviceArt 가 빈 노드로 대신한다. 그 밖에는 붙박이도 여기서 그린다.

const WARM: Color = Color(1.0, 0.80, 0.54)          # 나가는 문의 불빛
const COOL: Color = Color(0.34, 0.78, 1.0)          # 대피 칸의 안전등

# 바닥과 발판은 요원의 줄보다 앞까지 나와 있다(tools/bake/Sill.gd). 길을 막는 것과 밟는 것도 그만큼 앞으로 내놓아야 줄에 걸쳐 놓인 것으로 보인다.
# 음수는 위아래로만 옮긴다는 뜻이다(BakedDevice 의 ahead). 판정과 좌우가 맞아야 하는 것은 모두 음수로 적는다.
const ASTRIDE_COVER: float = -19.0
const ASTRIDE_DOOR: float = -16.0
const ASTRIDE_DECK: float = -14.0
const ASTRIDE_PLATE: float = -8.0
const BRINK: float = 26.0            # 바닥의 앞면에 붙는 것. 구운 바닥과 똑같이 밀린다
const ASTRIDE_CURTAIN: float = -35.0 # 방을 통째로 가리는 벽. 바닥의 앞 모서리에 맞추어 선다

static func _roof(y: float) -> Dictionary:
	return {"roof": y} if y > -100000.0 else {}

# ── 상태등 ────────────────────────────────────────────────

const LAMPS: Array[Vector2] = [Vector2(14.0, 8.0), Vector2(20.0, 6.0), Vector2(8.0, 8.0)]      # 그림이 있는 크기

# 테를 두른 등 하나와 그 둘레의 빛. 흰색으로 두고 노드의 modulate 로 물들인다.
static func lamp(host: Node, at: Vector2, w: float, h: float, col: Color, z: int, reach: float, roof: float) -> Node2D:
	var b := BakedDevice.new()
	var o: Dictionary = _roof(roof)
	b.halo(Vector2.ZERO, w * 0.5 + reach, h * 0.5 + reach, Color(1.0, 1.0, 1.0, 0.36), 1.8, o)
	var best: Vector2 = LAMPS[0]
	for e in LAMPS:
		if absf(e.x - w) + absf(e.y - h) < absf(best.x - w) + absf(best.y - h):
			best = e
	o["grow"] = Vector2(w + 6.0, h + 6.0) / (best + Vector2(6.0, 6.0))
	b.part("lamp%dx%d" % [int(best.x), int(best.y)], Vector2.ZERO, o)
	var n: Node2D = b.commit(host, z, "Lamp")
	n.position = at
	n.modulate = col
	return n

# ── 관문 ──────────────────────────────────────────────────

static func gate_frame(host: Node, at: Vector2, h: float, z: int) -> Node2D:
	var b := BakedDevice.new()
	b.shade(Vector2(0.0, 22.0), 84.0, 46.0, 0.36, 1.2)
	for s in [-1.0, 1.0]:
		var o: Dictionary = {"flip": float(s) < 0.0}
		b.column("gate_post", Vector2(33.0 * float(s), 5.0), h - 3.0, 0.0, 0.0, o)
		b.part("gate_shoe", Vector2(33.0 * float(s), h + 3.0), o)
	b.part("gate_sill", Vector2(0.0, h))
	b.part("gate_head", Vector2.ZERO)
	var n: Node2D = b.commit(host, z, "GateFrame")
	n.position = at
	return n

# 문짝. roof 는 문이 들어가 숨는 구동부의 아랫변(월드 y)이다.
static func gate_door(host: Node, h: float, roof: float) -> Node2D:
	var b := BakedDevice.new()
	var o: Dictionary = _roof(roof)
	o["ahead"] = ASTRIDE_DOOR
	b.column("slab", Vector2.ZERO, h - 192.0, 0.0, 0.0, o)
	b.part("slab_foot", Vector2(0.0, h - 192.0), o)
	return b.commit(host, 0, "GateDoor")

static func gate_emitters(host: Node, at: Vector2, h: float, z: int) -> Node2D:
	var b := BakedDevice.new()
	b.shade(Vector2(0.0, 12.0), 54.0, 26.0, 0.30, 1.2)
	for s in [-1.0, 1.0]:
		b.column("emitter_post", Vector2(32.0 * float(s), 2.0), h - 10.0)
	b.part("emitter_foot", Vector2(0.0, h))
	b.part("emitter_top", Vector2.ZERO)
	var n: Node2D = b.commit(host, z, "GateEmitters")
	n.position = at
	return n

# 전선관은 벽에 붙박이고 등은 상태에 따라 색이 바뀐다. 돌려주는 노드는 등만 모은 것이다.
static func signal_line(host: Node, pts: PackedVector2Array, z: int, col: Color) -> Node2D:
	if not DeviceArt.baked_in("line"):
		var b := BakedDevice.new()
		for i in pts.size() - 1:
			var d: Vector2 = pts[i + 1] - pts[i]
			var turn: float = d.angle()
			b.strip("pipe", pts[i] + Vector2(0.0, 2.2).rotated(turn), d.length(), 0.0, {"turn": turn})
		for i in range(1, pts.size() - 1):
			b.part("pipe_box", pts[i] + Vector2(0.0, 2.2))
		b.commit(host, z, "SignalPipe")
	var q := BakedDevice.new()
	var spots := PackedVector2Array()
	var left: float = 14.0
	for i in pts.size() - 1:
		var d2: Vector2 = pts[i + 1] - pts[i]
		var t: float = left
		while t < d2.length() - 3.0:
			spots.append(pts[i] + d2.normalized() * t)
			t += 24.0
		left = t - d2.length()
	for c in spots:
		q.halo(c, 11.0, 11.0, Color(1.0, 1.0, 1.0, 0.42), 1.8)
	for c in spots:
		q.part("pip", c)
	var n: Node2D = q.commit(host, z, "SignalLamps")
	n.modulate = col
	return n

# ── 대피 칸 ───────────────────────────────────────────────

static func niche(host: Node, at: Vector2, half: float, h: float, z: int) -> void:
	var b := BakedDevice.new()
	var tall: float = h / 210.0      # 부르는 쪽이 적는 210 은 예전 그림의 높이다. 지금의 칸은 문틀까지 154 이고, 210 일 때 구운 크기 그대로 놓인다
	b.part("niche", Vector2.ZERO, {"own": COOL, "grow": Vector2(half / 90.0, tall)})
	b.halo(Vector2(0.0, -132.0 * tall), half * 0.62, 26.0, Color(0.78, 0.92, 1.0, 0.20), 1.7)      # 칸 속의 등
	b.halo(Vector2(0.0, -160.0 * tall), 42.0, 15.0, Color(0.62, 0.88, 1.0, 0.18), 1.6)             # 문틀 위의 등
	b.halo(Vector2(0.0, -4.0), half * 1.10, 18.0, Color(0.40, 0.86, 0.97, 0.22), 1.3)
	var n: Node2D = b.commit(host, z, "Niche")
	n.position = at

# ── 바닥에 묻은 가시 ───────────────────────────────────────

# 홈이 난 철판이 바닥에 묻혀 있고 가시는 그 홈에서 솟는다. 들어가 있을 때도 판은 남으므로 어디에서 솟는지 늘 보인다.
# 조각을 굽는 tools/bake/Spikes.gd 가 이 값들을 읽는다.
const SPIKE_PITCH: float = 24.0
const SPIKE_CELLS: int = 5                          # 구운 판 한 장에 든 칸
const SPIKE_BED := Vector2(136.0, 64.0)             # 판의 가로와 앞뒤
const SPIKE_ROWS := Vector2(16.0, -18.0)            # 판의 가운데에서 본 앞줄과 뒷줄의 자리. 뒷줄은 반 칸 어긋난다
const SPIKE_DEEP: float = -2.0                      # 판의 가운데가 요원의 줄에서 물러난 깊이. 앞 끝이 바닥의 하얀 턱 바로 뒤에 온다
const SPIKE_TALL: float = 29.0                      # 다 솟은 높이. 판정의 윗끝과 같다
const SPIKE_FOOT: float = 9.0                       # 노드의 원점에서 바닥까지

# w 는 배치 자료의 너비다. 가시는 판정(w - 14)에 드는 자리에만 선다. 돌려주는 노드의 가시를 raise_spikes 로 넣고 뺀다.
static func spikes(host: Node, at: Vector2, w: float) -> MeshInstance2D:
	var n: MeshInstance2D = BakedDevice.blank(host, 0, "Spikes")
	n.position = at
	n.set_meta("spikes", maxi(2, int((w - 14.0) / SPIKE_PITCH) + 1))
	raise_spikes(n, 1.0)
	return n

# rise 는 솟은 몫이다. 0 이면 홈이 난 판만 남는다.
static func raise_spikes(n: MeshInstance2D, rise: float) -> void:
	var b := BakedDevice.new()
	var cells: int = int(n.get_meta("spikes"))
	var half: float = SPIKE_BED.x * 0.5
	var edge: float = half - SPIKE_PITCH * float(SPIKE_CELLS) * 0.5      # 첫 칸의 바깥에 남는 테
	var flat := Basis(Vector3.RIGHT, Vector3(0.0, 0.0, 1.0), Vector3.UP)
	# 판. 구운 한 장과 칸의 수가 다르면 양 끝을 떼어 놓고 그 사이를 가운데 칸으로 채운다. 하나가 구운 판에서 쓸 자리의 두 끝이다
	var runs: Array[Vector2] = [Vector2(-half, half)]
	if cells != SPIKE_CELLS:
		var a: int = mini(SPIKE_CELLS - 1, (cells + 1) / 2)
		var c: int = mini(SPIKE_CELLS - 1, cells - a)
		runs = [Vector2(-half, -half + edge + SPIKE_PITCH * float(a))]
		var rest: int = cells - a - c
		while rest > 0:
			var some: int = mini(rest, SPIKE_CELLS - 2)
			runs.append(Vector2(-half + edge + SPIKE_PITCH, -half + edge + SPIKE_PITCH * float(1 + some)))
			rest -= some
		runs.append(Vector2(half - edge - SPIKE_PITCH * float(c), half))
	var x: float = -SPIKE_PITCH * float(cells) * 0.5 - edge
	for r in runs:
		b.plane("spike_bed", Transform3D(flat, Vector3(x - r.x, SPIKE_FOOT, SPIKE_DEEP)), {"crop": Rect2(r.x, -SPIKE_BED.y * 0.5, r.y - r.x, SPIKE_BED.y), "cut": Vector2i(2, 1)})
		x += r.y - r.x
	if rise > 0.01:
		for p in spike_spots(cells):
			var up: float = SPIKE_TALL * rise
			b.plane("spike", Transform3D(Basis.IDENTITY, Vector3(p.x, SPIKE_FOOT + SPIKE_TALL - up, p.z)), {"crop": Rect2(-6.0, -SPIKE_TALL - 1.0, 12.0, up + 1.0)})
	b.into(n)

# 가시가 솟는 자리들. x 는 판의 가운데에서 잰 자리이고 z 는 깊이다. 뒷줄부터 적는다.
static func spike_spots(cells: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in cells - 1:
		out.append(Vector3((float(i) - float(cells - 2) * 0.5) * SPIKE_PITCH, 0.0, SPIKE_DEEP + SPIKE_ROWS.y))
	for i in cells:
		out.append(Vector3((float(i) - float(cells - 1) * 0.5) * SPIKE_PITCH, 0.0, SPIKE_DEEP + SPIKE_ROWS.x))
	return out

# ── 레버와 표지판 ─────────────────────────────────────────

static func lever_base(host: Node, z: int) -> Node2D:
	var b := BakedDevice.new()
	b.shade(Vector2(1.0, 30.0), 30.0, 7.0, 0.55, 1.0)
	b.part("lever_base")
	return b.commit(host, z, "LeverBase")

# [도는 노드, 물들일 공]
static func lever_handle(host: Node) -> Array[Node2D]:
	var root := Node2D.new()
	root.position = Vector2(0.0, 6.0)
	host.add_child(root)
	BakedDevice.new().part("lever_arm").commit(root, 0, "Rod")
	var b := BakedDevice.new()
	b.halo(Vector2(0.0, -37.0), 30.0, 30.0, Color(1.0, 1.0, 1.0, 0.46), 1.7, {"pulse": 0.76})
	b.part("lever_knob")
	b.halo(Vector2(0.0, -37.0), 11.0, 11.0, Color(1.0, 1.0, 1.0, 0.34), 1.1)      # 유리알에서 번지는 빛
	return [root, b.commit(root, 0, "Knob")]

# 줄 두 가닥에 매단 철판. 글은 부르는 쪽이 얹는다.
static func sign_board(host: Node, at: Vector2, size: Vector2, hang: float, z: int) -> Node2D:
	var b := BakedDevice.new()
	var area := Rect2(at - size * 0.5, size)
	b.shade(at + Vector2(5.0, 9.0), size.x * 0.62, size.y * 0.72, 0.34, 0.9)
	if hang > 1.0:
		for t in [0.13, 0.87]:
			b.column("rope", Vector2(area.position.x + size.x * float(t), area.position.y - hang), hang + 2.0)
	b.panel("board", area.grow(1.0), 13.0)
	return b.commit(host, z, "SignBoard")

# ── 셔터 ──────────────────────────────────────────────────

# 문짝. 원점은 문 가운데. roof 는 문이 들어가 숨는 구동함의 아랫변(월드 y)이다.
static func shutter_leaf(host: Node, w: float, h: float, roof: float) -> Node2D:
	var o: Dictionary = _roof(roof)
	o["grow"] = Vector2(w / 26.0, 1.0)
	o["ahead"] = ASTRIDE_DOOR
	return BakedDevice.new().column("leaf", Vector2(0.0, -h * 0.5), h, 0.0, 52.0, o).commit(host, 0, "ShutterLeaf")

static func shutter_case(host: Node, at: Vector2, up: float, z: int) -> Node2D:
	var b := BakedDevice.new()
	b.shade(Vector2(0.0, 6.0), 70.0, 30.0, 0.40, 1.2)
	b.column("shutter_duct", Vector2(0.0, -up), up - 40.0)
	b.part("shutter_head")
	var n: Node2D = b.commit(host, z, "ShutterCase")
	n.position = at
	return n

# 문이 타는 두 기둥과 바닥의 문턱. 원점은 바닥 가운데이고 구동함은 256 위에 있다(CycleShutter).
static func shutter_sill(host: Node, at: Vector2, z: int) -> Node2D:
	var b := BakedDevice.new()
	b.column("shutter_guide", Vector2(0.0, -262.0), 262.0)
	b.part("shutter_sill")
	var n: Node2D = b.commit(host, z, "ShutterSill")
	n.position = at
	return n

# ── 비밀 칸 ───────────────────────────────────────────────

static func hatch(host: Node, size: Vector2, col: Color) -> Node2D:
	var id: String = "hatch80" if absf(size.x - 80.0) <= absf(size.x - 70.0) else "hatch70"
	var full: Vector2 = Vector2(80.0, 50.0) if id == "hatch80" else Vector2(70.0, 60.0)
	var b := BakedDevice.new()
	b.shade(Vector2(2.0, 5.0), size.x * 0.66, size.y * 0.74, 0.34, 1.0)
	b.part(id, Vector2.ZERO, {"own": col, "grow": size / full})
	b.halo(Vector2.ZERO, 24.0, 22.0, Color(col.r, col.g, col.b, 0.40), 1.6)
	b.halo(Vector2.ZERO, size.x * 0.66, size.y * 0.95, Color(col.r, col.g, col.b, 0.10), 1.2)
	return b.commit(host, 0, "HatchArt")

# 줄에 매달려 내려오는 발판. 원점은 발판 가운데, 밟는 면은 y = -8. roof 는 감개의 아랫변(월드 y)이고 줄은 거기서 나온다.
static func drop_deck(host: Node, w: float, roof: float) -> Node2D:
	var b := BakedDevice.new()
	var o: Dictionary = _roof(roof)
	o["ahead"] = ASTRIDE_DECK
	var to: Dictionary = {"ahead": ASTRIDE_DECK}
	for s in [-1.0, 1.0]:
		b.column("rope", Vector2((w * 0.5 - 10.0) * float(s), -330.0), 316.0, 0.0, 0.0, o)
	b.shade(Vector2(0.0, 14.0), w * 0.54, 14.0, 0.34, 1.3, to)
	b.strip("drop", Vector2(-w * 0.5, 0.0) + Vector2(1.0, 0.0), w, 24.0, {"own": DeviceArt.GO, "ahead": ASTRIDE_DECK})
	b.halo(Vector2(0.0, -4.0), w * 0.5, 12.0, Color(DeviceArt.GO, 0.26), 1.3, to)
	return b.commit(host, 0, "DropDeck")

# 발판을 매단 감개. at 은 감개 아랫변의 가운데다.
static func drop_hoist(host: Node, at: Vector2, w: float) -> Node2D:
	var b := BakedDevice.new()
	b.shade(Vector2(0.0, 2.0), w * 0.68, 34.0, 0.32, 1.1)
	b.part("hoist", Vector2.ZERO, {"grow": Vector2((w + 12.0) / 112.0, 1.0)})
	var n: Node2D = b.commit(host, -1, "DropHoist")
	n.position = at
	return n

# ── 줍는 것 ───────────────────────────────────────────────

static var _pick: Dictionary = {}          # 구슬은 한꺼번에 여럿 나온다. 메시를 함께 쓴다

# 결정 하나. half 는 반높이, wink 는 반짝임이 훑는 때(0~1). 나란히 놓인 것이 한꺼번에 반짝이지 않게 자리마다 다르게 준다.
static func gem(host: Node, half: float, tint: Color, wink: float, glow: float = 0.0) -> Node2D:
	var step: int = posmod(int(wink * 8.0), 8)
	var key: String = "gem %.1f %s %d %.2f" % [half, tint.to_html(), step, glow]
	if not _pick.has(key):
		var b := BakedDevice.new()
		b.halo(Vector2.ZERO, half * 1.9, half * 1.9, Color(tint.r, tint.g, tint.b, 0.20), 1.8)
		if glow > 0.0:
			b.halo(Vector2.ZERO, half * 2.9, half * 2.9, Color(tint.r, tint.g, tint.b, glow), 1.7, {"pulse": 0.76})
		b.part("gem", Vector2.ZERO, {"tint": tint, "shine": (float(step) + 0.5) / 8.0, "grow": Vector2.ONE * (half / 15.6)})
		_pick[key] = b.mesh()
	var n: MeshInstance2D = BakedDevice.show(_pick[key], "common")
	n.name = "Gem"
	host.add_child(n)
	return n

# 회복 십자. half 는 십자의 반너비.
static func cross(host: Node, half: float, tint: Color) -> Node2D:
	var key: String = "cross %.1f %s" % [half, tint.to_html()]
	if not _pick.has(key):
		_pick[key] = BakedDevice.new().part("cross", Vector2.ZERO, {"tint": tint, "shine": 0.3, "grow": Vector2.ONE * (half / 14.6)}).mesh()
	var n: MeshInstance2D = BakedDevice.show(_pick[key], "common")
	n.name = "Cross"
	host.add_child(n)
	return n

# ── 부서지는 엄폐물 ───────────────────────────────────────

# 그림이 있는 크기. [조각 이름, 너비, 높이, 단계 수]
const COVERS: Dictionary = {
	"car": [["van168", 168.0, 72.0, 3], ["van150", 150.0, 64.0, 4]],
	"container": [["box", 90.0, 150.0, 5]],
	"barricade": [["wall92", 92.0, 92.0, 6], ["wall84", 84.0, 78.0, 6]],
}

static func cover(host: Node, w: float, h: float, style: String, dmg: int, hp: int, key: int) -> Node2D:
	var best: Array = []
	for e in COVERS.get(style, COVERS["car"]):
		var row: Array = e
		if best.is_empty() or absf(float(row[1]) - w) + absf(float(row[2]) - h) < absf(float(best[1]) - w) + absf(float(best[2]) - h):
			best = row
	var last: int = int(best[3]) - 1
	var step: int = mini(dmg, last) if hp == int(best[3]) else clampi(roundi(float(dmg) / maxf(1.0, float(hp - 1)) * float(last)), 0, last)
	var o: Dictionary = {"grow": Vector2(w / float(best[1]), h / float(best[2])), "flip": key % 2 != 0}
	o["ahead"] = ASTRIDE_COVER
	if style != "barricade":
		o["tint"] = DeviceArt.cover_paint(style, key)
	var root := Node2D.new()
	root.name = "CoverArt"
	host.add_child(root)
	BakedDevice.new().part("%s_%d" % [best[0], step], Vector2.ZERO, o).commit(root, 0, "Body")
	if hp > 1 and dmg >= hp - 1:
		# 한 발 남으면 연기가 나고 끊어진 전선에서 불티가 튄다
		var p := MeshPainter.new()
		p.wisp(Vector2(w * 0.10, -h - 22.0), 38.0, 52.0, Color(0.46, 0.46, 0.47, 0.42), 0.3)
		p.begin_light(MeshPainter.SPARK, 0.4)
		p.glow(Vector2(w * 0.18, -h * 0.40), 16.0, 16.0, Color(1.0, 0.72, 0.36, 0.95), 1.6)
		p.end_light()
		p.commit(root, 0, "Smoke")
	return root

# ── 이동 발판과 레일 ──────────────────────────────────────

const DECKS: Array[int] = [130, 170, 180]      # 게임에 있는 너비

static func moving_platform(host: Node, w: float) -> Node2D:
	var best: int = DECKS[0]
	for d in DECKS:
		if absf(float(d) - w) < absf(float(best) - w):
			best = d
	var b := BakedDevice.new()
	b.shade(Vector2(0.0, 17.0), w * 0.52, 20.0, 0.42, 1.4, {"ahead": ASTRIDE_DECK})
	b.part("deck%d" % best, Vector2.ZERO, {"grow": Vector2(w / float(best), 1.0), "ahead": ASTRIDE_DECK})
	return b.commit(host, 0, "MovingPlatformArt")

# a 와 b 는 발판 가운데가 오가는 두 점, w 는 발판의 너비다. 발판이 끝까지 가면 노란 멈춤쇠에 닿는다.
static func platform_rail(host: Node, a: Vector2, b: Vector2, z: int, w: float) -> Node2D:
	var d: Vector2 = (b - a).normalized()
	if d.x < 0.0 or (d.x == 0.0 and d.y < 0.0):
		var t: Vector2 = a
		a = b
		b = t
		d = -d
	var turn: float = d.angle()
	var reach: float = (w * 0.5 if absf(d.x) > 0.5 else 12.0) + 1.0
	# 조각은 가로로 놓고 구웠다. 레일은 발판보다 뒤에 있어 화면에서 4.6 만큼 내려오는데, 세로로 돌려도 그만큼은 아래로 내려야 한다.
	var off := Vector2(0.0, 4.6) - Vector2(-d.y, d.x) * 4.6
	var from: Vector2 = a - d * reach + off
	var to: Vector2 = b + d * reach + off
	var m := BakedDevice.new()
	var len: float = (to - from).length() + 14.0
	var n: int = maxi(1, int(roundf(len / 48.0)))
	for i in n:
		m.part("rail_rod", from - d * 7.0 + d * (len * (float(i) + 0.5) / float(n)), {"turn": turn, "grow": Vector2(len / float(n) / 48.0, 1.0)})
	var ties: int = maxi(2, int(roundf((to - from).length() / 104.0)))
	for i in ties:
		m.part("rail_tie", from.lerp(to, (float(i) + 0.5 + 0.12 * sin(float(i) * 2.4)) / float(ties)), {"turn": turn})
	m.part("rail_end", to, {"turn": turn})
	m.part("rail_end", from, {"turn": turn, "flip": true})
	return m.commit(host, z, "PlatformRail")

# ── 나가는 문 ─────────────────────────────────────────────

static func exit_door(host: Node2D, bottom: float) -> void:
	var foot := Vector2(0.0, bottom)
	var word: String = Loc.t("출구")
	var half: float = maxf(37.0, (UiKit.text_width(word, 15, 1) + 43.0) * 0.5)      # 낱말이 길면 표지가 함께 넓어진다
	var b := BakedDevice.new()
	b.halo(foot + Vector2(0.0, 2.0), 104.0, 13.0, Color(1.0, 0.76, 0.48, 0.26), 1.6)
	b.part("exit", foot, {"own": WARM})
	b.strip("exit_sign", foot + Vector2(-half, 0.0), half * 2.0, 30.0)
	b.halo(foot + Vector2(4.0, -84.0), 74.0, 104.0, Color(1.0, 0.74, 0.44, 0.10), 1.8)
	b.halo(foot + Vector2(0.0, -181.0), 88.0, 44.0, Color(1.0, 0.72, 0.40, 0.12), 1.8)
	b.commit(host, 0, "ExitDoor")
	var p := MeshPainter.new()
	var y: float = bottom - 181.0
	p.text(Vector2(-half + 10.0, y - 9.4), word, 14.5, Color(0.10, 0.065, 0.02), 0.0, 0.0, 0.45)
	p.poly(PackedVector2Array([Vector2(half - 24.0, y - 4.5), Vector2(half - 10.0, y - 4.5), Vector2(half - 17.0, y + 4.5)]), Color(0.10, 0.065, 0.02), 0.7)
	p.commit(host, 0, "ExitSign")

# ── 컨베이어 ──────────────────────────────────────────────

# 고무판과 옆날개. 구덩이 속은 구운 방에만 있다.
static func belt(host: Node, x1: float, x2: float, gy: float) -> void:
	BakedDevice.new().strip("belt_run", Vector2(x1, gy), x2 - x1, 0.0, {"ahead": BRINK}).commit(host, 2, "BeltBody")

# 양 끝의 베어링 함. 흘러 나가는 끝은 축이 노랗다. 화살표 판이 이 밑으로 들고 난다.
static func belt_caps(host: Node, x1: float, x2: float, gy: float, dir: int) -> void:
	var b := BakedDevice.new()
	b.part("belt_cap%d" % (0 if dir > 0 else 1), Vector2(x1, gy), {"flip": true, "ahead": BRINK})
	b.part("belt_cap%d" % (1 if dir > 0 else 0), Vector2(x2, gy), {"ahead": BRINK})
	b.commit(host, 2, "BeltCaps")

# 옆날개에 붙어 함께 흐르는 화살표 판
static func belt_arrows(host: Node, x1: float, x2: float, gy: float, dir: int, step: float) -> Node2D:
	var b := BakedDevice.new()
	for i in roundi((x2 - x1) / step):
		b.part("belt_arrow", Vector2(x1 + float(i) * step + (0.0 if dir > 0 else step), gy), {"flip": dir < 0, "ahead": BRINK})
	return b.commit(host, 2, "BeltArrows")

# ── 길을 막은 콘크리트와 지켜야 하는 구역 ─────────────────

const HURDLES: Array[Vector2] = [Vector2(50.0, 90.0), Vector2(50.0, 115.0), Vector2(50.0, 145.0)]      # 그림이 있는 크기

static func hurdle(host: Node, at: Vector2, w: float, h: float, z: int, key: int) -> Node2D:
	var best: Vector2 = HURDLES[0]
	for e in HURDLES:
		if absf(e.y - h) < absf(best.y - h):
			best = e
	var n: Node2D = BakedDevice.new().part("hurdle%d" % int(best.y), Vector2.ZERO, {"grow": Vector2(w / best.x, h / best.y), "flip": key % 2 != 0}).commit(host, z, "Hurdle")
	n.position = at
	return n

# 바닥에 그은 노란 선. 조각을 굽는 tools/bake/Zone.gd 가 이 크기를 읽는다.
const ZONE_LINE := Vector2(120.0, 18.0)            # 구운 한 토막의 길이와 너비
const ZONE_FRONT: float = -8.0                     # 앞줄의 깊이. 바닥의 하얀 턱과 사이를 둔다
const ZONE_SIDE: float = 60.0                      # 옆줄이 뒤로 들어간 길이
const ZONE_PIT: float = -98.0                      # 컨베이어의 구덩이(tools/bake/Parts.gd 의 WELL)를 돌아가는 줄의 깊이
const ZONE_PAD: float = 24.0                       # 구덩이의 끝에서 선의 가운데까지

# 구역의 앞과 두 옆을 두른다. 뒤에는 방의 물건들이 서 있어 긋지 않는다. pits 는 컨베이어들의 왼쪽과 오른쪽 끝(at 기준)이다.
# 도는 고무판에는 칠할 수 없으므로 그 구간에서는 선이 구덩이의 뒤로 돌아간다.
static func zone_paint(host: Node, at: Vector2, w: float, z: int, pits: Array[Vector2] = []) -> Node2D:
	var way: Array[Vector2] = [Vector2(0.0, ZONE_FRONT)]        # 선이 꺾이는 점(가로 자리, 깊이)
	for p in pits:
		var a: float = p.x - ZONE_PAD
		var c: float = p.y + ZONE_PAD
		if c <= 0.0 or a >= w:
			continue
		if a > 0.0:
			way.append_array([Vector2(a, ZONE_FRONT), Vector2(a, ZONE_PIT)] as Array[Vector2])
		else:
			way[0].y = ZONE_PIT
		if c < w:
			way.append_array([Vector2(c, ZONE_PIT), Vector2(c, ZONE_FRONT)] as Array[Vector2])
	way.append(Vector2(w, way[way.size() - 1].y))
	way.push_front(way[0] - Vector2(0.0, ZONE_SIDE))
	way.append(way[way.size() - 1] - Vector2(0.0, ZONE_SIDE))
	var b := BakedDevice.new()
	for i in range(1, way.size()):
		_floor_line(b, way[i - 1], way[i])
	var out: Node2D = b.commit(host, z, "GateZone")
	out.position = at
	return out

# 바닥에 누운 선 한 줄. 두 끝은 (가로 자리, 깊이)이고, 꺾이는 데가 메워지도록 너비의 절반씩 더 긋는다.
static func _floor_line(b: BakedDevice, from: Vector2, to: Vector2) -> void:
	var dir: Vector2 = (to - from).normalized()
	var x := Vector3(dir.x, 0.0, dir.y)
	var flat := Basis(x, x.cross(Vector3.UP), Vector3.UP)
	var half: Vector2 = ZONE_LINE * 0.5
	var long_: float = from.distance_to(to) + ZONE_LINE.y
	var d: float = 0.0
	while d < long_ - 0.1:
		var some: float = minf(ZONE_LINE.x, long_ - d)
		var c: Vector2 = from + dir * (d - half.y + half.x)
		b.plane("zone_line", Transform3D(flat, Vector3(c.x, 0.0, c.y)), {"crop": Rect2(-half.x, -half.y - 1.0, some, ZONE_LINE.y + 2.0), "cut": Vector2i(3, 1)})
		d += some

# ── 발판 단추 ─────────────────────────────────────────────

# [철판, 물들일 빛 띠]. 밟으면 부르는 쪽이 철판을 내린다.
static func plate(host: Node, w: float, t: float) -> Array[Node2D]:
	var small: bool = absf(w - 60.0) <= absf(w - 70.0)
	var full: Vector2 = Vector2(60.0, 8.0) if small else Vector2(70.0, 10.0)
	var body: Node2D = BakedDevice.new().part("plate60" if small else "plate70", Vector2.ZERO, {"grow": Vector2(w, t) / full, "ahead": ASTRIDE_PLATE}).commit(host, -1, "PlateBody")
	var q := BakedDevice.new()
	q.halo(Vector2(0.0, -t * 0.5), w * 0.62, 15.0, Color(1.0, 1.0, 1.0, 0.36), 1.3, {"ahead": ASTRIDE_PLATE})
	q.part("plate_strip", Vector2(0.0, 4.0 - t * 0.5), {"grow": Vector2((w - 8.0) / 52.0, 1.0), "ahead": ASTRIDE_PLATE})
	return [body, q.commit(host, 0, "PlateLight")]

# ── 문과 단말 ─────────────────────────────────────────────

static func sealed_door(host: Node, at: Vector2, z: int) -> Node2D:
	var b := BakedDevice.new()
	b.shade(Vector2(3.0, -72.0), 62.0, 92.0, 0.40, 0.9)
	b.part("sealed")
	var n: Node2D = b.commit(host, z, "SealedDoor")
	n.position = at
	return n

static func terminal(host: Node, at: Vector2, z: int) -> Node2D:
	var b := BakedDevice.new()
	b.shade(Vector2(0.0, -104.0), 78.0, 128.0, 0.34, 1.0)
	b.part("terminal")
	var n: Node2D = b.commit(host, z, "TerminalBody")
	n.position = at
	return n

# 켜진 화면과 그 빛. 흰색으로 두고 노드의 modulate 로 물들인다.
static func terminal_screen(host: Node, at: Vector2, z: int, key: int) -> Node2D:
	var b := BakedDevice.new()
	b.halo(Vector2(0.0, -150.0), 270.0, 220.0, Color(1.0, 1.0, 1.0, 0.13), 1.5)
	b.halo(Vector2(0.0, -150.0), 92.0, 96.0, Color(1.0, 1.0, 1.0, 0.26), 1.7)
	b.halo(Vector2(0.0, -2.0), 190.0, 22.0, Color(1.0, 1.0, 1.0, 0.20), 1.3)
	b.halo(Vector2(0.0, -76.0), 54.0, 13.0, Color(1.0, 1.0, 1.0, 0.13), 1.2)
	b.part("terminal_lit%d" % (posmod(key / 1200, 2) + 1))
	b.halo(Vector2(0.0, -148.0), 44.0, 48.0, Color(1.0, 1.0, 1.0, 0.13), 1.1)      # 유리에 번진 빛
	var n: Node2D = b.commit(host, z, "TerminalScreen")
	n.position = at
	return n

# ── 봉쇄 구역 ─────────────────────────────────────────────

# 천장부터 바닥까지 막는 철문과 왼쪽 벽의 경고판. 원점은 문의 왼쪽 위, h 는 바닥까지의 높이다. 문은 관문의 철문과 같은 판을 이어 쓴다.
static func quarantine_door(host: Node, w: float, h: float) -> Node2D:
	var root := Node2D.new()
	root.name = "QuarantineDoor"
	root.z_index = 10
	host.add_child(root)
	var mid: float = w * 0.5
	var b := BakedDevice.new()
	b.shade(Vector2(mid - 6.0, h * 0.5), w * 1.1, h * 0.74, 0.44, 0.8)
	b.column("slab", Vector2(mid, 0.0), h - 3.0, 0.0, 0.0, {"grow": Vector2(w / 48.0, 1.0), "ahead": ASTRIDE_DOOR})
	b.commit(root, 0, "Slab")
	var q := BakedDevice.new()
	for y in [h - 65.0, h - 319.0]:
		q.part("quar_band", Vector2(mid, float(y)), {"grow": Vector2(w / 50.0, 1.0), "ahead": ASTRIDE_DOOR})
	q.part("quar_foot", Vector2(mid, h), {"grow": Vector2(w / 50.0, 1.0), "ahead": ASTRIDE_DOOR})
	q.shade(Vector2(-76.0, h - 223.0), 64.0, 34.0, 0.44, 0.8)
	q.part("quar_board", Vector2(-79.0, h - 228.0))
	q.commit(root, 0, "Signs")
	return root

# 봉쇄 구역을 통째로 가리는 콘크리트 벽. 원점은 왼쪽 위, ground 는 바닥까지의 높이다. 줄마다 판을 어긋나게 놓는다.
static func quarantine_wall(host: Node, w: float, h: float, ground: float) -> Node2D:
	var root := Node2D.new()
	root.name = "QuarantineWall"
	host.add_child(root)
	var p := MeshPainter.new()
	p.rect(0.0, 0.0, w, h, Color(0.020, 0.020, 0.026))
	p.commit(root, 0, "Back")
	var b := BakedDevice.new()
	for i in int(ceilf(ground / 170.0)):
		var top: float = maxf(0.0, ground - 170.0 * float(i + 1))
		var low: float = ground - 170.0 * float(i)
		b.fill("quar_wall", Rect2(0.0, top, w, low - top), Vector2([130.0, 470.0, 250.0, 60.0][i % 4], 170.0 - (low - top)), {"ahead": ASTRIDE_CURTAIN})
	b.fill("quar_base", Rect2(0.0, ground - 8.0, w, 68.0), Vector2.ZERO, {"fade": Vector2(1.0, 0.0), "ahead": ASTRIDE_CURTAIN})
	b.commit(root, 0, "Panels")
	var q := MeshPainter.new()
	q.rect_h(0.0, 0.0, 130.0, h, Color(0, 0, 0, 0.62), Color(0, 0, 0, 0.0))
	q.commit(root, 0, "DoorShade")
	return root

# 가시 구덩이 양 끝의 붉은 등. 깜빡이지 않는다. 원점은 바닥이다.
static func pit_lamp(host: Node) -> Node2D:
	var b := BakedDevice.new()
	var c: Color = DeviceArt.DANGER
	b.halo(Vector2(0.0, -38.0), 34.0, 34.0, Color(c.r, c.g, c.b, 0.34), 1.5)
	b.halo(Vector2(0.0, -1.0), 40.0, 7.0, Color(c.r, c.g, c.b, 0.22), 1.4)
	b.part("pit_lamp", Vector2.ZERO, {"own": Color(1.0, 0.17, 0.12)})
	return b.commit(host, 0, "PitLamp")

# ── 위험 장치의 틀 ────────────────────────────────────────
# 물줄기, 김, 물방울, 번개는 장치 스크립트가 그린다. 여기서는 그것이 나오는 쇠붙이와 경고등만 그린다.
# 경고등은 주황으로 물든 노드 하나이고 DeviceArt.fade 로 밝기를 바꾼다.

const HEAT: Color = Color(1.0, 0.55, 0.20)
const HEAT_GLASS: Color = Color(1.0, 0.42, 0.11)      # 유리의 색. 셰이더가 밝은 색의 비율을 눌러 노랗게 만들므로 그만큼 붉게 준다

static func _heat(b: BakedDevice, at: Vector2, rx: float, ry: float) -> void:
	b.halo(at, rx, ry, Color(HEAT.r, HEAT.g, HEAT.b, 0.24), 1.9)

# 방류구. [몸, 입구를 덮은 철판, 경고등]. s 는 물을 뿜는 쪽이다. 철판은 도는 축에 놓여 있다.
static func outlet(host: Node, s: float, z: int) -> Array[Node2D]:
	var body: Node2D = null
	if DeviceArt.baked_in("outlet"):
		body = DeviceArt._blank(host)
		body.z_index = z
	else:
		var b := BakedDevice.new()
		b.shade(Vector2(0.0, 1.0), 48.0, 8.0, 0.5, 1.0)
		b.part("outlet", Vector2.ZERO, {"flip": s < 0.0})
		body = b.commit(host, z, "Outlet")
	var flap: Node2D = BakedDevice.new().part("outlet_flap", Vector2.ZERO, {"flip": s < 0.0}).commit(host, z, "Flap")
	flap.position = Vector2(25.4 * s, -65.0)
	var q := BakedDevice.new()
	_heat(q, Vector2(22.0 * s, -46.0), 17.0, 28.0)
	q.part("outlet_lamps", Vector2(21.0 * s, -46.0), {"own": HEAT_GLASS})
	return [body, flap, q.commit(host, z, "Lamps")]

# 증기 분출구. [철판, 경고등].
static func vent(host: Node, z: int) -> Array[Node2D]:
	var body: Node2D = null
	if DeviceArt.baked_in("vent"):
		body = DeviceArt._blank(host)
		body.z_index = z
	else:
		body = BakedDevice.new().part("vent").commit(host, z, "Vent")
	return [body, vent_lamps(host, z, HEAT_GLASS)]

# 분출구 둘레의 등. 뜨거우면 주황이고, VEIL 이 이어받으면 하늘빛이고, 아무도 쥐지 않으면 꺼져 있다.
static func vent_lamps(host: Node, z: int, glass: Color) -> Node2D:
	var q := BakedDevice.new()
	if glass == HEAT_GLASS:
		_heat(q, Vector2(0.0, -5.0), 52.0, 15.0)
	elif glass.get_luminance() > 0.1:
		q.halo(Vector2(0.0, -5.0), 52.0, 15.0, Color(glass.r, glass.g, glass.b, 0.24), 1.9)
	q.part("vent_lamps", Vector2.ZERO, {"own": glass})
	return q.commit(host, z, "Lamps")

# 응축수가 떨어지는 관의 끝. at 은 물방울이 맺히는 자리다.
static func drip(host: Node, at: Vector2, z: int) -> Node2D:
	return BakedDevice.new().part("drip", at).commit(host, z, "Pipe")

# 선로 신호등의 몸. at 은 등 아래의 바닥이다. 초록과 빨강의 빛은 TrainHazard 가 위에 그린다.
static func track_signal(host: Node, at: Vector2, z: int) -> Node2D:
	if DeviceArt.baked_in("signal"):
		return DeviceArt._blank(host)
	return BakedDevice.new().part("signal", at).commit(host, z, "SignalPost")

# 전기가 흐르는 구간의 두 기둥과 바닥의 전선. 원점은 구간의 가운데 바닥이다.
static func arc(host: Node, half: float, z: int) -> Node2D:
	var b := BakedDevice.new()
	b.strip("arc_cable", Vector2(-half, 0.0), half * 2.0, 0.0)
	var n: int = maxi(2, int(half * 2.0 / 70.0))
	for i in range(1, n):
		b.part("arc_clamp", Vector2(-half + half * 2.0 * float(i) / float(n), 0.0))
	b.part("arc_post", Vector2(-half, 0.0))
	b.part("arc_post", Vector2(half, 0.0), {"flip": true})
	return b.commit(host, z, "Posts")
