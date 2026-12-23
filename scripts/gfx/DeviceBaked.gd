class_name DeviceBaked
extends RefCounted

# 구운 장치 조각(BakedDevice)으로 DeviceArt 와 StageProps 의 장치를 그린다. TexLook 이 켜져 있을 때 DeviceArt 의 함수가 첫머리에서 부른다.
# 함수의 이름과 인자와 돌려주는 노드는 DeviceArt 와 같다. 부르는 쪽은 어느 그림인지 몰라도 되고, 움직임과 색은 그대로 노드에 준다.
#
# 방을 3D 로 구웠으면(BakedRoom.live) 붙박이는 방 그림에 이미 들어 있으므로 DeviceArt 가 빈 노드로 대신한다.
# 여기서 붙박이까지 그리는 것은 아직 굽지 않은 방을 위해서다.

const WARM: Color = Color(1.0, 0.76, 0.36)

# ── 부서지는 엄폐물 ───────────────────────────────────────

# 그림이 있는 크기. [조각 이름, 너비, 높이, 단계 수]
const COVERS: Dictionary = {
	"car": [["van96", 96.0, 72.0, 3], ["van110", 110.0, 64.0, 4]],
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
	b.shade(Vector2(0.0, 17.0), w * 0.52, 20.0, 0.42, 1.4)
	b.part("deck%d" % best, Vector2.ZERO, {"grow": Vector2(w / float(best), 1.0)})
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
	b.halo(foot + Vector2(0.0, 2.0), 128.0, 17.0, Color(1.0, 0.62, 0.26, 0.20), 1.5)
	b.part("exit", foot, {"own": WARM})
	b.strip("exit_sign", foot + Vector2(-half, 0.0), half * 2.0, 30.0)
	b.halo(foot + Vector2(0.0, -181.0), 96.0, 50.0, Color(1.0, 0.70, 0.32, 0.20), 1.7)
	b.commit(host, 0, "ExitDoor")
	var p := MeshPainter.new()
	var y: float = bottom - 181.0
	p.text(Vector2(-half + 10.0, y - 9.4), word, 14.5, Color(0.10, 0.065, 0.02), 0.0, 0.0, 0.45)
	p.poly(PackedVector2Array([Vector2(half - 24.0, y - 4.5), Vector2(half - 10.0, y - 4.5), Vector2(half - 17.0, y + 4.5)]), Color(0.10, 0.065, 0.02), 0.7)
	p.commit(host, 0, "ExitSign")
