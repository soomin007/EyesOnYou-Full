class_name DeviceArt
extends RefCounted

# 플레이에 쓰이는 장치의 겉모습(관문, 엄폐물, 레버, 셔터, 대피 칸, 가시, 잔해, 이동 발판, 압력판, 컨베이어).
# 판정과 동작은 장치 스크립트가 맡고 여기서는 그림만 그린다. 좌표는 모두 장치 노드 기준이다.
#
# 약속
# - 상태를 알리는 색은 넷뿐이다. 호박색 = 만질 수 있거나 밟을 수 있음, 하늘색 = 안전, 빨강 = 막힘이나 위험, 초록 = 열림.
# - 상태등은 흰색으로 그려 두고 modulate 로 물들인다(lamp, set_lamp).
# - 배경 메시는 알파를 미리 곱해 그린다. 서서히 지울 때 modulate.a 만 내리면 오히려 밝아지므로 fade 를 쓴다.

const AMBER: Color = Color(0.96, 0.70, 0.25)
const SAFE: Color = Color(0.40, 0.86, 0.97)
const DANGER: Color = Color(1.0, 0.30, 0.25)
const GO: Color = Color(0.42, 0.96, 0.66)
const STEEL: Color = Color(0.250, 0.268, 0.296)
const INK: Color = Color(0.035, 0.040, 0.048)

static func _a(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)

# 이 붙박이를 방과 함께 구웠는가. 방을 짓는 사람이 tools/bake/Devices.gd 의 place 로 놓은 것은 방의 자리표(rig 의 devices)에 이름이 적혀 있다.
# 적혀 있지 않으면 구운 방에서도 게임이 그 위에 그리고 방의 빛으로 비춘다(DeviceBaked).
static func baked_in(what: String) -> bool:
	if BakedRoom.live == null:
		return false
	return (BakedRoom.live._rig.get("devices", []) as Array).has(what)

# 방과 함께 구운 장치의 자리. 부르는 쪽이 자식 수를 세기도 하므로 빈 노드를 하나 붙인다.
static func _blank(host: Node) -> Node2D:
	var n := Node2D.new()
	host.add_child(n)
	return n

static func _metal(p: MeshPainter, k: float = 0.13) -> void:
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, k)

# 알파를 미리 곱한 그림을 제대로 흐리게 한다. k = 1 이면 그대로, 0 이면 사라짐.
static func fade(k: float) -> Color:
	return Color(k, k, k, k)

# 색을 유지한 채 밝기만 낮춘 modulate 값. 등을 천천히 밝혔다 어둡힐 때 쓴다.
static func lit(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k, k)

# ── 상태등 ────────────────────────────────────────────────

# 네모난 등 하나. 둘레로 빛이 번진다. 색은 set_lamp 로 바꾼다. roof 를 적으면 그 높이(월드 y) 위로는 그리지 않는다(구운 그림만).
static func lamp(host: Node, at: Vector2, w: float, h: float, col: Color, z: int = 0, reach: float = 26.0, roof: float = -INF) -> Node2D:
	if BakedDevice.here("common"):
		return DeviceBaked.lamp(host, at, w, h, col, z, reach, roof)
	var p := MeshPainter.new()
	p.rect(-w * 0.5 - 1.5, -h * 0.5 - 1.5, w + 3.0, h + 3.0, Color(0, 0, 0, 0.85))
	p.rect_v(-w * 0.5, -h * 0.5, w, h, Color(1.0, 1.0, 1.0), Color(0.78, 0.78, 0.78))
	p.begin_light(MeshPainter.STEADY)
	p.glow(Vector2.ZERO, w * 0.5 + reach, h * 0.5 + reach, Color(1, 1, 1, 0.42), 1.8)
	p.end_light()
	var n: Node2D = p.commit(host, z, "Lamp")
	n.position = at
	n.modulate = col
	return n

static func set_lamp(n: Node2D, col: Color) -> void:
	if n != null and is_instance_valid(n):
		n.modulate = col

# ── 관문 ──────────────────────────────────────────────────

# 관문의 틀. 문이 올라간 뒤에도 남아 "여기가 문이었다"를 보여 준다. 원점은 문 위쪽 가운데.
static func gate_frame(host: Node, at: Vector2, h: float, z: int) -> Node2D:
	if baked_in("gate"):
		return _blank(host)
	if BakedDevice.here("still"):
		return DeviceBaked.gate_frame(host, at, h, z)
	var p := MeshPainter.new()
	_metal(p)
	var s: Color = STEEL
	for side in [-1.0, 1.0]:
		var rx: float = 32.0 * float(side)
		p.rect_h(rx - 8.0, 0.0, 16.0, h, s.darkened(0.18), s.darkened(0.58))
		p.rect(rx - 8.0, 0.0, 1.5, h, s.lightened(0.16))
		var y: float = 34.0
		while y < h - 20.0:
			p.rect(rx - 4.0, y, 8.0, 3.0, s.darkened(0.70))
			p.disc(Vector2(rx, y + 14.0), 1.8, s.lightened(0.20))
			y += 74.0
	# 위쪽 구동부. 문이 여기로 감겨 들어간다.
	p.rect_v(-58.0, -30.0, 116.0, 36.0, s.lightened(0.10), s.darkened(0.46))
	p.rect(-58.0, -30.0, 116.0, 2.0, s.lightened(0.36))
	p.rect(-58.0, 4.0, 116.0, 2.0, Color(0, 0, 0, 0.6))
	for k in 5:
		p.rect(-46.0 + float(k) * 8.0, -20.0, 4.0, 14.0, Color(0, 0, 0, 0.42))
	p.disc(Vector2(34.0, -13.0), 10.0, s.darkened(0.50))
	p.disc(Vector2(34.0, -13.0), 7.0, s.lightened(0.08))
	p.disc(Vector2(34.0, -13.0), 2.4, s.darkened(0.70))
	p.grain = 0.0
	# 문턱. 바닥에 박힌 레일과 닳은 경고 칠.
	p.rect_v(-46.0, h - 3.0, 92.0, 3.0, s.lightened(0.24), s.darkened(0.30))
	BackdropProps.hazard_band(p, -46.0, h, 92.0, 7.0, AMBER.darkened(0.30), INK, 13.0)
	BackdropProps.shade_below(p, -60.0, 6.0, 120.0, 46.0, 0.5)
	var n: Node2D = p.commit(host, z, "GateFrame")
	n.position = at
	return n

# 철문. 두께 48 의 판이 위로 올라간다. 원점은 위쪽 가운데. 구운 그림은 roof(월드 y)보다 위를 그리지 않아 구동부 속으로 들어가 보인다.
static func gate_door(host: Node, h: float, roof: float = -INF) -> Node2D:
	if BakedDevice.here("common"):
		return DeviceBaked.gate_door(host, h, roof)
	var p := MeshPainter.new()
	_metal(p, 0.16)
	var s: Color = STEEL.lightened(0.05)
	p.rect_h(-24.0, 0.0, 48.0, h, s.lightened(0.06), s.darkened(0.36))
	p.rect_h(-24.0, 0.0, 5.0, h, s.lightened(0.34), s.lightened(0.05))
	p.rect_h(17.0, 0.0, 7.0, h, s.darkened(0.40), s.darkened(0.66))
	var n: int = int(h / 96.0)
	for i in n:
		var y: float = float(i) * h / float(n)
		var hh: float = h / float(n)
		p.rect(-24.0, y, 48.0, 1.6, s.lightened(0.30))
		p.rect(-24.0, y + hh - 2.4, 48.0, 2.4, Color(0, 0, 0, 0.62))
		# 눌러 찍은 판
		p.rect_v(-14.0, y + 14.0, 28.0, hh - 30.0, s.darkened(0.44), s.darkened(0.14))
		p.rect(-14.0, y + hh - 17.0, 28.0, 1.4, s.lightened(0.24))
		for bx in [-19.5, 19.0]:
			for by in [y + 8.0, y + hh - 10.0]:
				p.disc(Vector2(float(bx), float(by)), 1.9, s.lightened(0.26))
				p.disc(Vector2(float(bx) + 0.5, float(by) + 0.7), 1.2, s.darkened(0.36))
	p.grain = 0.0
	# 사람 눈높이의 경고 띠와 아래 고무
	BackdropProps.hazard_band(p, -24.0, h - 58.0, 48.0, 15.0, AMBER, INK.lightened(0.04), 15.0)
	p.rect(-24.0, h - 58.0, 48.0, 1.2, Color(1, 1, 1, 0.20))
	p.rect(-24.0, h - 44.0, 48.0, 1.5, Color(0, 0, 0, 0.55))
	p.rect_v(-22.0, h - 7.0, 44.0, 7.0, INK.lightened(0.10), INK)
	# 잠금 장치. 등이 들어갈 자리를 비워 둔다.
	p.rect_v(-17.0, h - 148.0, 34.0, 46.0, s.darkened(0.55), s.darkened(0.72))
	p.rect(-17.0, h - 148.0, 34.0, 1.6, s.lightened(0.34))
	p.rect_v(-13.0, h - 144.0, 26.0, 13.0, INK, INK.lightened(0.05))
	p.rect_v(-11.0, h - 126.0, 22.0, 18.0, s.darkened(0.20), s.darkened(0.44))
	p.disc(Vector2(0.0, h - 119.0), 4.6, INK)
	p.rect(-1.2, h - 119.0, 2.4, 8.0, INK)
	return p.commit(host, 0, "GateDoor")

# 빛 차단막. 빔이 지날 때만 꺼지는 관문에 쓴다. 원점은 위쪽 가운데.
static func gate_field(host: Node, h: float) -> Node2D:
	var p := MeshPainter.new()
	p.begin_light(MeshPainter.PULSE, 0.2)
	p.rect_h(-24.0, 0.0, 24.0, h, Color(1, 1, 1, 0.10), Color(1, 1, 1, 0.34))
	p.rect_h(0.0, 0.0, 24.0, h, Color(1, 1, 1, 0.34), Color(1, 1, 1, 0.10))
	p.glow(Vector2(0.0, h), 90.0, 26.0, Color(1, 1, 1, 0.30), 1.6)
	p.end_light()
	p.begin_light(MeshPainter.STEADY)
	for lx in [-20.0, -7.0, 7.0, 20.0]:
		p.rect(float(lx) - 0.9, 0.0, 1.8, h, Color(1, 1, 1, 0.85))
	var y: float = 14.0
	while y < h - 8.0:
		p.rect(-22.0, y, 44.0, 1.0, Color(1, 1, 1, 0.24))
		y += 22.0
	p.end_light()
	return p.commit(host, 0, "GateField")

# 빛 차단막을 쏘는 위아래 발광기. 막이 꺼져도 남는다.
static func gate_emitters(host: Node, at: Vector2, h: float, z: int) -> Node2D:
	if baked_in("emitters"):
		return _blank(host)
	if BakedDevice.here("still"):
		return DeviceBaked.gate_emitters(host, at, h, z)
	var p := MeshPainter.new()
	_metal(p)
	var s: Color = STEEL
	for e in [[-30.0, 34.0], [h - 14.0, 14.0]]:
		var y: float = float(e[0])
		var hh: float = float(e[1])
		p.rect_v(-34.0, y, 68.0, hh, s.lightened(0.12), s.darkened(0.50))
		p.rect(-34.0, y, 68.0, 1.8, s.lightened(0.38))
		for k in 4:
			p.rect(-23.0 + float(k) * 13.0, y + hh - 5.0 if y < 0.0 else y, 6.0, 5.0, Color(0.9, 0.95, 1.0))
	p.grain = 0.0
	var n: Node2D = p.commit(host, z, "GateEmitters")
	n.position = at
	return n

# 레버에서 문까지 벽을 따라가는 전선관. 칸마다 작은 등이 있어 무엇이 무엇을 여는지 눈으로 따라갈 수 있다.
# 돌려주는 노드는 등만 모은 것이다. set_lamp 로 색을 바꾼다.
static func signal_line(host: Node, pts: PackedVector2Array, z: int, col: Color) -> Node2D:
	if BakedDevice.here("common") and BakedDevice.here("still"):
		return DeviceBaked.signal_line(host, pts, z, col)
	var p := MeshPainter.new()
	_metal(p, 0.08)
	p.path(pts, 5.0, STEEL.darkened(0.52))
	for i in pts.size() - 1:
		p.line(pts[i] + Vector2(0.0, -1.6), pts[i + 1] + Vector2(0.0, -1.6), 1.2, STEEL.lightened(0.14))
	for i in range(1, pts.size() - 1):
		p.rect_v(pts[i].x - 5.0, pts[i].y - 5.0, 10.0, 10.0, STEEL.darkened(0.12), STEEL.darkened(0.52))
	p.grain = 0.0
	p.commit(host, z, "SignalPipe")
	var q := MeshPainter.new()
	var left: float = 14.0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var d: Vector2 = pts[i + 1] - a
		var len: float = d.length()
		var dir: Vector2 = d / maxf(len, 0.001)
		var t: float = left
		while t < len - 3.0:
			var c: Vector2 = a + dir * t
			q.rect(c.x - 2.0, c.y - 2.0, 4.0, 4.0, Color(1, 1, 1))
			t += 24.0
		left = t - len
	q.begin_light(MeshPainter.STEADY)
	left = 14.0
	for i in pts.size() - 1:
		var a2: Vector2 = pts[i]
		var d2: Vector2 = pts[i + 1] - a2
		var len2: float = d2.length()
		var dir2: Vector2 = d2 / maxf(len2, 0.001)
		var t2: float = left
		while t2 < len2 - 3.0:
			q.glow(a2 + dir2 * t2, 11.0, 11.0, Color(1, 1, 1, 0.42), 1.8)
			t2 += 24.0
		left = t2 - len2
	q.end_light()
	var n: Node2D = q.commit(host, z, "SignalLamps")
	n.modulate = col
	return n

# 지켜야 하는 구역. 바닥 앞면에 칠한 사선 띠와 양 끝의 꺾쇠. 원점은 구역 왼쪽 끝의 바닥 높이.
static func zone_paint(host: Node, at: Vector2, w: float, z: int) -> Node2D:
	if BakedDevice.here("plant"):
		return DeviceBaked.zone_paint(host, at, w, z)
	var p := MeshPainter.new()
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_GRIME, 0.42)
	var x: float = 0.0
	while x < w - 4.0:
		var x2: float = minf(x + 15.0, w)
		p.poly(PackedVector2Array([Vector2(x, 13.0), Vector2(minf(x + 9.0, w), 2.0), Vector2(minf(x2 + 9.0, w), 2.0), Vector2(x2, 13.0)]), _a(AMBER, 0.62))
		x += 30.0
	p.rect(0.0, 0.0, w, 2.4, _a(AMBER, 0.95))
	p.grain = 0.0
	for side in [0.0, 1.0]:
		var ex: float = w * float(side)
		var dir: float = 1.0 if float(side) < 0.5 else -1.0
		p.rect(ex - (0.0 if dir > 0.0 else 5.0), -30.0, 5.0, 30.0, _a(AMBER, 0.80))
		p.rect(ex if dir > 0.0 else ex - 22.0, -30.0, 22.0, 5.0, _a(AMBER, 0.80))
	p.begin_light(MeshPainter.STEADY)
	p.rect_v(0.0, -34.0, w, 34.0, _a(AMBER, 0.0), _a(AMBER, 0.12))
	p.end_light()
	var n: Node2D = p.commit(host, z, "GateZone")
	n.position = at
	return n

# ── 대피 칸 ───────────────────────────────────────────────

# 벽을 파낸 대피 칸. 안쪽 벽과 천장이 보이는 깊이, 하늘색 안전등, 바닥의 파란 띠. 원점은 바닥 가운데.
static func niche(host: Node, at: Vector2, half: float, h: float, z_back: int, z_front: int) -> void:
	if baked_in("niche"):
		return
	if BakedDevice.here("still"):
		DeviceBaked.niche(host, at, half, h, z_back)
		return
	var p := MeshPainter.new()
	var s: Color = STEEL
	var x0: float = -half
	var x1: float = half
	var top: float = -h
	var dx: float = minf(26.0, half * 0.34)
	var dy: float = 22.0
	_metal(p, 0.12)
	var deep: Color = Color(0.050, 0.066, 0.082)
	# 안쪽 벽, 옆면, 천장, 바닥
	p.rect_v(x0 + dx, top + dy, (half - dx) * 2.0, h - dy - 12.0, deep.lightened(0.10), deep)
	p.quad(Vector2(x0, top), Vector2(x0 + dx, top + dy), Vector2(x0 + dx, -12.0), Vector2(x0, 0.0), s.darkened(0.55), s.darkened(0.70), s.darkened(0.82), s.darkened(0.74))
	p.quad(Vector2(x1, top), Vector2(x1 - dx, top + dy), Vector2(x1 - dx, -12.0), Vector2(x1, 0.0), s.darkened(0.42), s.darkened(0.60), s.darkened(0.78), s.darkened(0.68))
	p.quad(Vector2(x0, top), Vector2(x1, top), Vector2(x1 - dx, top + dy), Vector2(x0 + dx, top + dy), s.darkened(0.62), s.darkened(0.62), s.darkened(0.74), s.darkened(0.74))
	p.quad(Vector2(x0 + dx, -12.0), Vector2(x1 - dx, -12.0), Vector2(x1, 0.0), Vector2(x0, 0.0), s.darkened(0.70), s.darkened(0.70), s.darkened(0.48), s.darkened(0.48))
	# 안쪽 벽의 철판 이음새와 손잡이 봉
	p.rect(x0 + dx, top + h * 0.52, (half - dx) * 2.0, 1.6, Color(0, 0, 0, 0.5))
	p.rect(-0.8, top + dy, 1.6, h - dy - 12.0, Color(0, 0, 0, 0.42))
	BackdropProps.tube_h(p, x0 + dx + 8.0, -78.0, (half - dx) * 2.0 - 16.0, 2.4, s.lightened(0.10))
	p.grain = 0.0
	# 천장 안전등
	var lw: float = minf(64.0, half * 0.8)
	p.rect_v(-lw * 0.5 - 3.0, top + 9.0, lw + 6.0, 9.0, s.darkened(0.20), s.darkened(0.55))
	p.rect(-lw * 0.5, top + 14.0, lw, 3.4, Color(0.84, 0.98, 1.0))
	p.begin_light(MeshPainter.STEADY)
	p.shaft(Vector2(0.0, top + 16.0), PI * 0.5, h - 16.0, lw * 1.0, half * 1.70, _a(SAFE, 0.20), 1.5, 0.9)
	p.glow(Vector2(0.0, top + 16.0), lw * 1.05, 24.0, _a(SAFE, 0.55), 1.7)
	p.glow(Vector2(0.0, -3.0), half * 0.98, 20.0, _a(SAFE, 0.30), 1.4)
	p.end_light()
	var back: Node2D = p.commit(host, z_back, "NicheBack")
	back.position = at
	# 앞틀과 표지, 바닥 띠
	var f := MeshPainter.new()
	_metal(f)
	for side in [-1.0, 1.0]:
		var ex: float = half * float(side) - 5.0
		f.rect_h(ex, top - 4.0, 10.0, h + 4.0, s.lightened(0.16), s.darkened(0.42))
		f.rect(ex, top - 4.0, 1.5, h + 4.0, s.lightened(0.36))
		for by in [top + 26.0, top + h * 0.5, -26.0]:
			f.disc(Vector2(ex + 5.0, float(by)), 1.9, s.darkened(0.55))
	f.rect_v(x0 - 9.0, top - 12.0, half * 2.0 + 18.0, 14.0, s.lightened(0.20), s.darkened(0.44))
	f.rect(x0 - 9.0, top - 12.0, half * 2.0 + 18.0, 1.8, s.lightened(0.44))
	f.grain = 0.0
	# 표지판. 방패 뒤의 사람.
	f.rect_v(-23.0, top - 38.0, 46.0, 25.0, SAFE.darkened(0.42), SAFE.darkened(0.60))
	f.rect(-23.0, top - 38.0, 46.0, 1.4, SAFE.lightened(0.2))
	var w: Color = Color(0.93, 0.99, 1.0)
	f.disc(Vector2(-5.0, top - 31.2), 3.0, w)
	f.poly(PackedVector2Array([Vector2(-9.0, top - 16.0), Vector2(-8.4, top - 27.0), Vector2(-1.6, top - 27.0), Vector2(-1.0, top - 16.0)]), w, 0.6)
	f.poly(PackedVector2Array([Vector2(3.0, top - 33.0), Vector2(12.0, top - 33.0), Vector2(12.0, top - 22.0), Vector2(7.5, top - 16.0), Vector2(3.0, top - 22.0)]), w, 0.6)
	# 바닥의 파란 띠
	f.rect_v(x0, -7.0, half * 2.0, 7.0, _a(SAFE.darkened(0.10), 0.92), _a(SAFE.darkened(0.45), 0.92))
	f.rect(x0, -7.0, half * 2.0, 2.0, Color(0.80, 0.98, 1.0))
	f.begin_light(MeshPainter.STEADY)
	f.glow(Vector2(0.0, -4.0), half * 1.12, 17.0, _a(SAFE, 0.36), 1.2)
	f.end_light()
	var front: Node2D = f.commit(host, z_front, "NicheFront")
	front.position = at

# ── 엄폐물 ────────────────────────────────────────────────

const VAN_PAINT: Array[Color] = [Color(0.36, 0.42, 0.48), Color(0.40, 0.40, 0.37), Color(0.30, 0.38, 0.36), Color(0.44, 0.36, 0.30)]

# 부서지는 엄폐물. style: car 정비차, container 적재함, barricade 방벽. dmg 는 맞은 횟수, hp 는 처음 내구.
# 원점은 바닥 가운데. 윗면이 판정과 같은 높이라 밟고 설 수 있다.
static func cover(host: Node, w: float, h: float, style: String, dmg: int, hp: int, key: int) -> Node2D:
	if BakedDevice.here("cover"):
		return DeviceBaked.cover(host, w, h, style, dmg, hp, key)
	var p := MeshPainter.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9241 + key * 131
	p.glow(Vector2(0.0, 0.0), w * 0.62, 9.0, Color(0, 0, 0, 0.72), 1.0)
	match style:
		"container":
			_cover_container(p, w, h, cover_paint(style, key))
		"barricade":
			_cover_barricade(p, w, h, cover_paint(style, key))
		_:
			_cover_van(p, w, h, cover_paint(style, key), 1.0 if key % 2 == 0 else -1.0, dmg)
	_cover_damage(p, w, h, dmg, hp, rng)
	return p.commit(host, 0, "CoverArt")

# 몸체 색. 부서질 때 흩어지는 조각도 이 색을 쓴다(DestructibleCover._break).
static func cover_paint(style: String, key: int) -> Color:
	match style:
		"container":
			return Color(0.33, 0.37, 0.41)
		"barricade":
			return Color(0.31, 0.34, 0.36)
	return VAN_PAINT[key % VAN_PAINT.size()]

static func _cover_van(p: MeshPainter, w: float, h: float, col: Color, dir: float, dmg: int) -> void:
	var x0: float = -w * 0.5
	var x1: float = w * 0.5
	var sill: float = -11.0
	var belt: float = -h * 0.50
	p.push(Vector2.ZERO, Vector2(dir, 1.0))
	_metal(p, 0.07)
	p.rect(x0 + 6.0, sill - 2.0, w - 12.0, 8.0, INK)
	p.poly_v(PackedVector2Array([Vector2(x0, sill), Vector2(x0, -h + 5.0), Vector2(x0 + 3.0, -h), Vector2(x1 - 11.0, -h), Vector2(x1 - 1.5, belt - 2.0), Vector2(x1, belt + 3.0), Vector2(x1, sill)]), -h, col.lightened(0.26), sill, col.darkened(0.46), 0.7)
	p.rect_v(x0 + 1.0, belt, w - 2.0, 3.0, col.lightened(0.30), col.darkened(0.10))
	p.grain = 0.0
	# 유리. 앞문 창과 앞유리, 뒤 짐칸은 막혀 있다.
	var gy: float = -h + 9.0
	var gh: float = belt - gy - 2.0
	var broken: bool = dmg >= 2
	var glass_t: Color = INK if broken else Color(0.24, 0.31, 0.38)
	var glass_b: Color = INK if broken else Color(0.07, 0.10, 0.13)
	p.poly_v(PackedVector2Array([Vector2(x1 - 33.0, gy), Vector2(x1 - 13.0, gy), Vector2(x1 - 6.0, gy + gh), Vector2(x1 - 33.0, gy + gh)]), gy, glass_t, gy + gh, glass_b, 0.6)
	if broken:
		for g in [[0.0, 0.0, 9.0, 0.0, 0.0, 8.0], [1.0, 1.0, -9.0, 0.0, 0.0, -9.0], [0.0, 1.0, 7.0, 0.0, 0.0, -6.0]]:
			var c0: Vector2 = Vector2(lerpf(x1 - 33.0, x1 - 8.0, float(g[0])), gy + gh * float(g[1]))
			p.poly(PackedVector2Array([c0, c0 + Vector2(float(g[2]), float(g[3])), c0 + Vector2(float(g[4]), float(g[5]))]), Color(0.42, 0.52, 0.60, 0.8))
	else:
		p.quad(Vector2(x1 - 30.0, gy + 1.0), Vector2(x1 - 23.0, gy + 1.0), Vector2(x1 - 30.0, gy + gh * 0.8), Vector2(x1 - 33.0, gy + gh * 0.8), Color(1, 1, 1, 0.20), Color(1, 1, 1, 0.20), Color(1, 1, 1, 0.02), Color(1, 1, 1, 0.02))
	p.rect(x1 - 36.0, gy - 2.0, 2.2, gh + 4.0, col.darkened(0.50))
	# 문 이음새, 손잡이, 짐칸의 세로 골
	p.rect(x1 - 35.0, belt, 1.2, sill - belt - 1.0, Color(0, 0, 0, 0.5))
	p.rect(x1 - 31.0, belt + 6.0, 7.0, 2.0, col.lightened(0.40))
	for k in 3:
		var gx: float = x0 + 10.0 + float(k) * (w - 54.0) / 3.0
		p.rect(gx, -h + 9.0, 1.4, belt + h - 11.0, Color(0, 0, 0, 0.28))
		p.rect(gx + 1.4, -h + 9.0, 1.0, belt + h - 11.0, Color(1, 1, 1, 0.10))
	p.rect(x0 + 2.0, belt + 9.0, w - 40.0, 3.4, _a(AMBER.darkened(0.20), 0.72))
	# 앞뒤 등과 범퍼
	p.rect(x1 - 5.0, belt + 7.0, 5.0, 7.0, Color(0.90, 0.92, 0.86) if dmg < 2 else INK)
	p.rect(x0, belt + 5.0, 3.0, 11.0, Color(0.62, 0.10, 0.08))
	p.rect_v(x1 - 9.0, sill - 5.0, 10.0, 6.0, STEEL.lightened(0.05), STEEL.darkened(0.5))
	p.rect_v(x0 - 1.0, sill - 5.0, 9.0, 6.0, STEEL.lightened(0.05), STEEL.darkened(0.5))
	for wx in [x0 + 20.0, x1 - 20.0]:
		var c: Vector2 = Vector2(float(wx), -10.0)
		p.disc(c + Vector2(0.0, -1.0), 13.0, Color(0, 0, 0, 0.72))
		p.disc(c, 10.0, Color(0.045, 0.048, 0.054))
		p.disc(c, 5.6, Color(0.42, 0.44, 0.46))
		p.disc(c, 4.2, Color(0.17, 0.18, 0.20))
		p.disc(c, 1.8, Color(0.50, 0.52, 0.54))
	p.pop()
	_cover_top(p, w, h)

static func _cover_container(p: MeshPainter, w: float, h: float, col: Color) -> void:
	_metal(p, 0.10)
	BackdropProps.container(p, -w * 0.5, 0.0, w, h, col)
	# 문짝 이음새와 잠금 봉
	p.rect(-1.2, -h + 8.0, 2.4, h - 16.0, Color(0, 0, 0, 0.62))
	for bx in [-13.0, 11.0]:
		BackdropProps.tube_v(p, float(bx) + 1.0, -h + 10.0, h - 20.0, 1.8, STEEL.lightened(0.26))
		p.rect(float(bx) - 3.0, -h * 0.44, 8.0, 5.0, STEEL.lightened(0.12))
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_GRIME, 0.35)
	p.rect_v(-w * 0.5 + 12.0, -h * 0.80, 22.0, 28.0, Color(0.74, 0.74, 0.70, 0.85), Color(0.60, 0.60, 0.57, 0.85))
	p.rect(-w * 0.5 + 15.0, -h * 0.80 + 5.0, 16.0, 2.0, Color(0, 0, 0, 0.55))
	p.rect(-w * 0.5 + 15.0, -h * 0.80 + 10.0, 11.0, 2.0, Color(0, 0, 0, 0.45))
	p.rect(-w * 0.5 + 15.0, -h * 0.80 + 18.0, 16.0, 5.0, Color(0, 0, 0, 0.62))
	p.grain = 0.0
	BackdropProps.hazard_band(p, -w * 0.5 + 8.0, -20.0, w - 16.0, 9.0, AMBER.darkened(0.18), INK, 12.0)
	_cover_top(p, w, h)

# 방벽. 두꺼운 강판을 틀에 끼워 세운 것. 양쪽 어디서 와도 같은 모양이다.
static func _cover_barricade(p: MeshPainter, w: float, h: float, s: Color) -> void:
	_metal(p, 0.15)
	var x0: float = -w * 0.5
	# 버팀 다리
	for side in [-1.0, 1.0]:
		p.poly_v(PackedVector2Array([Vector2(float(side) * w * 0.30, -h * 0.55), Vector2(float(side) * w * 0.5, -5.0), Vector2(float(side) * w * 0.5, 0.0), Vector2(float(side) * w * 0.22, 0.0)]), -h * 0.55, s.darkened(0.35), 0.0, s.darkened(0.70), 0.7)
	p.rect_v(x0, -h, w, h - 6.0, s.lightened(0.16), s.darkened(0.42))
	p.rect_h(x0, -h, 6.0, h - 6.0, s.lightened(0.36), s.darkened(0.05))
	p.rect_h(x0 + w - 6.0, -h, 6.0, h - 6.0, s.darkened(0.18), s.darkened(0.55))
	# 눌러 찍은 X 자 보강
	var py: float = -h * 0.62
	var ph: float = h * 0.50
	p.rect_v(x0 + 9.0, py, w - 18.0, ph, s.darkened(0.36), s.darkened(0.16))
	p.line(Vector2(x0 + 11.0, py + 2.0), Vector2(x0 + w - 11.0, py + ph - 2.0), 6.0, s.lightened(0.02), s.darkened(0.30))
	p.line(Vector2(x0 + w - 11.0, py + 2.0), Vector2(x0 + 11.0, py + ph - 2.0), 6.0, s.lightened(0.08), s.darkened(0.26))
	p.rect(x0 + 9.0, py + ph, w - 18.0, 1.6, s.lightened(0.28))
	# 내다보는 틈
	p.rect_v(x0 + 14.0, -h + 13.0, w - 28.0, 12.0, INK, Color(0.10, 0.14, 0.17))
	p.rect(x0 + 14.0, -h + 25.0, w - 28.0, 1.6, s.lightened(0.42))
	p.rect(x0 + 18.0, -h + 15.0, (w - 28.0) * 0.4, 1.6, Color(0.55, 0.68, 0.76, 0.5))
	for bx in [x0 + 10.0, x0 + w - 10.0]:
		for by in [-h + 10.0, -h + 30.0, -14.0]:
			p.disc(Vector2(float(bx), float(by)), 2.0, s.lightened(0.34))
	p.grain = 0.0
	BackdropProps.hazard_band(p, x0, -9.0, w, 9.0, AMBER.darkened(0.16), INK, 13.0)
	_cover_top(p, w, h)

# 윗면의 호박색 테두리. 모든 엄폐물이 같은 말을 한다. 밟을 수 있고 뒤에 숨을 수 있다.
static func _cover_top(p: MeshPainter, w: float, h: float) -> void:
	p.rect_v(-w * 0.5, -h, w, 4.0, AMBER.lightened(0.18), AMBER.darkened(0.12))
	p.rect_v(-w * 0.5, -h + 4.0, w, 4.0, Color(0, 0, 0, 0.42), Color(0, 0, 0, 0.0))

# 맞은 자국. 탄흔은 자리마다 정해져 있어 맞을 때마다 늘어난다. 한 발 남으면 연기가 난다.
static func _cover_damage(p: MeshPainter, w: float, h: float, dmg: int, hp: int, rng: RandomNumberGenerator) -> void:
	var shift: float = rng.randf()
	for i in dmg * 3:
		# 황금비로 흩뿌려 한곳에 몰리지 않게 한다
		var at: Vector2 = Vector2(lerpf(-w * 0.42, w * 0.42, fmod(shift + float(i) * 0.618, 1.0)), lerpf(-h * 0.86, -h * 0.26, fmod(shift * 3.1 + float(i) * 0.755, 1.0)))
		var r: float = rng.randf_range(1.5, 2.5)
		p.glow(at, r * 4.6, r * 4.0, Color(0, 0, 0, 0.62), 1.2)
		for k in 4:
			var ang: float = rng.randf_range(0.0, TAU)
			p.line(at, at + Vector2.from_angle(ang) * r * rng.randf_range(1.6, 2.9), 1.4, Color(0.62, 0.63, 0.62, 0.85), Color(0.62, 0.63, 0.62, 0.0))
		p.disc(at, r, Color(0.010, 0.012, 0.016))
		if i % 3 == 0:
			var e: Vector2 = at + Vector2.from_angle(rng.randf_range(0.0, TAU)) * rng.randf_range(9.0, 20.0)
			p.line(at, e, 1.3, Color(0, 0, 0, 0.8), Color(0, 0, 0, 0.0))
	if hp > 1 and dmg >= hp - 1:
		p.wisp(Vector2(w * 0.10, -h - 22.0), 38.0, 52.0, Color(0.46, 0.46, 0.47, 0.42), 0.3)
		p.begin_light(MeshPainter.SPARK, 0.4)
		p.glow(Vector2(w * 0.18, -h * 0.40), 16.0, 16.0, Color(1.0, 0.72, 0.36, 0.95), 1.6)
		p.end_light()

# ── 잔해와 가시 ───────────────────────────────────────────

# 길을 막은 콘크리트 덩어리. 판정 상자를 꽉 채워 어디까지가 막힌 곳인지 헷갈리지 않는다. 원점은 바닥 가운데.
static func hurdle(host: Node, at: Vector2, w: float, h: float, z: int, key: int) -> Node2D:
	if baked_in("hurdle"):
		return _blank(host)
	if BakedDevice.here("plant"):
		return DeviceBaked.hurdle(host, at, w, h, z, key)
	var p := MeshPainter.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4177 + key * 97
	var c: Color = Color(0.36, 0.35, 0.34)
	var x0: float = -w * 0.5
	var x1: float = w * 0.5
	p.glow(Vector2.ZERO, w * 0.95, 9.0, Color(0, 0, 0, 0.75), 1.0)
	# 철근
	for k in 3:
		var rx: float = lerpf(x0 + 7.0, x1 - 7.0, float(k) / 2.0)
		var bend: float = rng.randf_range(-9.0, 9.0)
		p.path(PackedVector2Array([Vector2(rx, -h + 6.0), Vector2(rx + bend * 0.2, -h - 7.0), Vector2(rx + bend, -h - rng.randf_range(13.0, 22.0))]), 2.0, Color(0.34, 0.20, 0.13))
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.34)
	p.poly_v(PackedVector2Array([Vector2(x0, 0.0), Vector2(x0, -h + 2.0), Vector2(x0 + w * 0.30, -h), Vector2(x1, -h + 1.0), Vector2(x1, 0.0)]), -h, c.lightened(0.16), 0.0, c.darkened(0.46), 0.6)
	# 깨진 앞면. 빛 받는 면과 그늘진 면이 갈린다.
	var j: float = x0 + w * rng.randf_range(0.48, 0.64)
	p.poly_v(PackedVector2Array([Vector2(j, -h + 5.0), Vector2(x1, -h + 5.0), Vector2(x1, 0.0), Vector2(j - w * 0.16, 0.0), Vector2(j + w * 0.08, -h * 0.52)]), -h, c.darkened(0.30), 0.0, c.darkened(0.62), 0.6)
	var y: float = -h + rng.randf_range(24.0, 34.0)
	while y < -14.0:
		var sx: float = x0 if rng.randf() < 0.5 else x0 + w * 0.35
		p.path(PackedVector2Array([Vector2(sx, y), Vector2(sx + w * 0.22, y + rng.randf_range(-6.0, 6.0)), Vector2(sx + w * 0.55, y + rng.randf_range(-4.0, 9.0))]), 1.5, Color(0, 0, 0, 0.55))
		y += rng.randf_range(26.0, 40.0)
	# 발치에 흩어진 조각
	for k in 5:
		var s: float = rng.randf_range(4.0, 9.0)
		var bx: float = rng.randf_range(x0 - 12.0, x1 + 12.0)
		p.poly_v(PackedVector2Array([Vector2(bx - s, 0.0), Vector2(bx - s * 0.6, -s), Vector2(bx + s * 0.4, -s * 1.1), Vector2(bx + s, 0.0)]), -s, c.lightened(0.05), 0.0, c.darkened(0.55), 0.5)
	p.grain = 0.0
	p.rect_v(x0, -h, w, 3.5, AMBER.lightened(0.10), AMBER.darkened(0.14))
	p.rect_v(x0, -h + 3.5, w, 5.0, Color(0, 0, 0, 0.45), Color(0, 0, 0, 0.0))
	var n: Node2D = p.commit(host, z, "Hurdle")
	n.position = at
	return n

# 가시. 홈이 난 받침에서 솟은 날. 원점은 받침 윗면 가운데이고 날의 높이는 20. hot 이면 더 아픈 주황 가시.
static func spikes(host: Node, at: Vector2, w: float, hot: bool) -> Node2D:
	if baked_in("spikes"):
		return _blank(host)
	if BakedDevice.here("common"):
		return DeviceBaked.spikes(host, at, w)
	var p := MeshPainter.new()
	var tip: Color = Color(1.0, 0.56, 0.22) if hot else Color(1.0, 0.33, 0.30)
	var base: Color = Color(0.50, 0.16, 0.05) if hot else Color(0.40, 0.07, 0.09)
	var x0: float = -w * 0.5
	p.begin_light(MeshPainter.PULSE if hot else MeshPainter.STEADY, 0.0)
	p.rect_v(x0 - 4.0, -30.0, w + 8.0, 30.0, _a(tip, 0.0), _a(tip, 0.26 if hot else 0.15))
	p.end_light()
	_metal(p, 0.12)
	p.rect_v(x0 - 5.0, 0.0, w + 10.0, 13.0, STEEL.darkened(0.12), STEEL.darkened(0.66))
	p.grain = 0.0
	p.rect(x0 - 5.0, 0.0, w + 10.0, 2.0, tip.darkened(0.12))
	p.rect(x0 - 5.0, 12.0, w + 10.0, 2.0, Color(0, 0, 0, 0.8))
	for sx in range(int(floor(x0)) + 12, int(w * 0.5), 24):
		var fx: float = float(sx)
		p.rect(fx - 2.5, 2.0, 17.0, 3.0, Color(0, 0, 0, 0.7))
		p.poly_v(PackedVector2Array([Vector2(fx - 0.5, 1.5), Vector2(fx + 6.0, -21.0), Vector2(fx + 6.0, 1.5)]), -21.0, tip.lightened(0.28), 1.5, base.lightened(0.10), 0.5)
		p.poly_v(PackedVector2Array([Vector2(fx + 6.0, 1.5), Vector2(fx + 6.0, -21.0), Vector2(fx + 12.5, 1.5)]), -21.0, tip.darkened(0.20), 1.5, base.darkened(0.40), 0.5)
		p.line(Vector2(fx + 6.0, -20.0), Vector2(fx + 0.4, 0.5), 0.9, Color(1.0, 0.86, 0.80, 0.75), Color(1.0, 0.86, 0.80, 0.0))
	for ex in [x0 - 6.0, x0 + w + 2.0]:
		p.rect_v(float(ex), 1.0, 4.0, 12.0, tip.darkened(0.10), tip.darkened(0.50))
	var n: Node2D = p.commit(host, 0, "Spikes")
	n.position = at
	return n

# 가시를 넣고 뺀다. rise 는 솟은 몫이다. 구운 가시는 홈이 난 판을 남기고 들어가고, 판이 없는 예전 그림은 통째로 사라진다.
static func raise(n: Node2D, rise: float) -> void:
	if n.has_meta("spikes"):
		DeviceBaked.raise_spikes(n as MeshInstance2D, rise)
	else:
		n.visible = rise > 0.5

# ── 레버와 압력판 ─────────────────────────────────────────

# 바닥에 선 스위치 함. 원점은 레버 노드. 발치는 y = 32.
static func lever_base(host: Node, z: int) -> Node2D:
	if baked_in("lever"):
		return _blank(host)
	if BakedDevice.here("still"):
		return DeviceBaked.lever_base(host, z)
	var p := MeshPainter.new()
	p.glow(Vector2(0.0, 32.0), 26.0, 6.0, Color(0, 0, 0, 0.7), 1.0)
	_metal(p)
	var s: Color = STEEL.lightened(0.10)
	p.rect_v(-7.0, 20.0, 14.0, 12.0, s.darkened(0.30), s.darkened(0.60))
	p.rect_v(-13.0, 29.0, 26.0, 3.0, s.lightened(0.10), s.darkened(0.40))
	p.rect_v(-15.0, -4.0, 30.0, 25.0, s.lightened(0.10), s.darkened(0.42))
	p.rect(-15.0, -4.0, 30.0, 1.6, s.lightened(0.42))
	p.grain = 0.0
	p.rect_v(-3.5, -4.0, 7.0, 15.0, INK, INK.lightened(0.06))
	BackdropProps.hazard_band(p, -15.0, 15.0, 30.0, 6.0, AMBER, INK, 9.0)
	p.disc(Vector2(0.0, 6.0), 5.0, s.darkened(0.55))
	p.disc(Vector2(0.0, 6.0), 3.4, s.lightened(0.16))
	return p.commit(host, z, "LeverBase")

# 손잡이. 원점이 도는 축이다. 손잡이 끝의 공은 흰색으로 그려 상태 색으로 물들인다.
static func lever_handle(host: Node) -> Array[Node2D]:
	if BakedDevice.here("common"):
		return DeviceBaked.lever_handle(host)
	var root := Node2D.new()
	root.position = Vector2(0.0, 6.0)
	host.add_child(root)
	var p := MeshPainter.new()
	p.rect_h(-2.6, -34.0, 5.2, 34.0, Color(0.80, 0.82, 0.84), Color(0.34, 0.36, 0.39))
	p.rect(-4.0, -3.0, 8.0, 4.0, Color(0.20, 0.21, 0.24))
	p.commit(root, 0, "Rod")
	var q := MeshPainter.new()
	q.disc(Vector2(0.0, -37.0), 8.2, Color(0, 0, 0, 0.9))
	q.disc(Vector2(0.0, -37.0), 7.0, Color(0.92, 0.92, 0.92))
	q.disc(Vector2(-2.0, -39.4), 2.4, Color(1, 1, 1))
	q.begin_light(MeshPainter.PULSE, 0.0)
	q.glow(Vector2(0.0, -37.0), 30.0, 30.0, Color(1, 1, 1, 0.55), 1.7)
	q.end_light()
	var knob: Node2D = q.commit(root, 0, "Knob")
	return [root, knob]

# 압력판. 원점은 판 가운데. 양 끝이 비스듬해 밟고 지나가는 물건으로 보인다.
static func plate(host: Node, w: float, t: float) -> Array[Node2D]:
	if BakedDevice.here("sealed"):
		return DeviceBaked.plate(host, w, t)
	var x0: float = -w * 0.5
	var p := MeshPainter.new()
	_metal(p)
	p.poly_v(PackedVector2Array([Vector2(x0 - 8.0, t * 0.5), Vector2(x0, -t * 0.5), Vector2(-x0, -t * 0.5), Vector2(-x0 + 8.0, t * 0.5)]), -t * 0.5, STEEL.lightened(0.22), t * 0.5, STEEL.darkened(0.50), 0.5)
	p.grain = 0.0
	p.rect(x0, -t * 0.5, w, 1.4, STEEL.lightened(0.48))
	var gx: float = x0 + 8.0
	while gx < -x0 - 12.0:
		p.quad(Vector2(gx, 1.5), Vector2(gx + 4.0, -1.5), Vector2(gx + 7.0, -1.5), Vector2(gx + 3.0, 1.5), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.5))
		gx += 9.0
	var body: Node2D = p.commit(host, -1, "PlateBody")
	var q := MeshPainter.new()
	q.rect(x0 + 4.0, -t * 0.5 + 0.6, w - 8.0, 2.0, Color(1, 1, 1))
	q.begin_light(MeshPainter.STEADY)
	q.glow(Vector2(0.0, -t * 0.5), w * 0.62, 15.0, Color(1, 1, 1, 0.42), 1.3)
	q.end_light()
	var strip: Node2D = q.commit(host, 0, "PlateLight")
	return [body, strip]

# 조작 표지를 거는 판. at 은 판의 가운데, hang 은 위쪽 관까지 이어지는 줄의 길이.
static func sign_board(host: Node, at: Vector2, size: Vector2, hang: float, z: int = 0) -> Node2D:
	if BakedDevice.here("common"):
		return DeviceBaked.sign_board(host, at, size, hang, z)
	var p := MeshPainter.new()
	var x: float = at.x - size.x * 0.5
	var y: float = at.y - size.y * 0.5
	for k in [0.13, 0.87]:
		p.rect(x + size.x * float(k) - 1.0, y - hang, 2.0, hang, Color(0.066, 0.078, 0.096))
	p.rect(x + 5.0, y + 7.0, size.x, size.y, Color(0, 0, 0, 0.36))
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.12)
	p.rect_v(x, y, size.x, size.y, Color(0.094, 0.108, 0.134), Color(0.060, 0.070, 0.090))
	p.grain = 0.0
	for e in [[x, y, size.x, 1.6], [x, y + size.y - 1.6, size.x, 1.6], [x, y, 1.6, size.y], [x + size.x - 1.6, y, 1.6, size.y]]:
		p.rect(float(e[0]), float(e[1]), float(e[2]), float(e[3]), Color(0.250, 0.284, 0.340))
	for q in [Vector2(x + 8.0, y + 8.0), Vector2(x + size.x - 8.0, y + 8.0), Vector2(x + 8.0, y + size.y - 8.0), Vector2(x + size.x - 8.0, y + size.y - 8.0)]:
		p.disc(q, 1.9, Color(0.300, 0.340, 0.400))
	return p.commit(host, z, "SignBoard")

# 집으면 다음으로 넘어가는 표식. 경험치와 같은 초록이다. 원점은 가운데.
static func token(host: Node) -> Node2D:
	if BakedDevice.here("common"):
		return DeviceBaked.gem(host, 17.0, Color(0.45, 0.96, 0.66), 0.3, 0.42)
	var p := MeshPainter.new()
	var g: Color = Color(0.45, 0.96, 0.66)
	p.begin_light(MeshPainter.PULSE, 0.0)
	p.glow(Vector2.ZERO, 46.0, 46.0, _a(g, 0.50), 1.7)
	p.end_light()
	p.quad(Vector2(0.0, -16.0), Vector2(0.0, -16.0), Vector2(0.0, 0.0), Vector2(-13.0, 0.0), g.lightened(0.55), g.lightened(0.55), g.lightened(0.20), g.lightened(0.30))
	p.quad(Vector2(0.0, -16.0), Vector2(0.0, -16.0), Vector2(13.0, 0.0), Vector2(0.0, 0.0), g.lightened(0.30), g.lightened(0.30), g.darkened(0.12), g)
	p.quad(Vector2(-13.0, 0.0), Vector2(0.0, 0.0), Vector2(0.0, 16.0), Vector2(0.0, 16.0), g, g.darkened(0.10), g.darkened(0.42), g.darkened(0.42))
	p.quad(Vector2(0.0, 0.0), Vector2(13.0, 0.0), Vector2(0.0, 16.0), Vector2(0.0, 16.0), g.darkened(0.22), g.darkened(0.34), g.darkened(0.55), g.darkened(0.55))
	return p.commit(host, 0, "Token")

# ── 움직이는 것 ───────────────────────────────────────────

# 이동 발판이 타고 다니는 레일. 어디까지 가는지 먼저 보여 준다. 좌표는 발판 가운데가 오가는 두 점(월드), w 는 발판의 너비.
static func platform_rail(host: Node, a: Vector2, b: Vector2, z: int, w: float = 0.0) -> Node2D:
	if baked_in("rail"):
		return _blank(host)
	if BakedDevice.here("still"):
		return DeviceBaked.platform_rail(host, a, b, z, w)
	var p := MeshPainter.new()
	_metal(p, 0.10)
	var d: Vector2 = (b - a).normalized()
	var nrm: Vector2 = Vector2(-d.y, d.x)
	var s: Color = STEEL.darkened(0.30)
	var from: Vector2 = a - d * 26.0
	var to: Vector2 = b + d * 26.0
	for k in [-5.0, 5.0]:
		p.line(from + nrm * float(k), to + nrm * float(k), 3.0, s.lightened(0.10))
		p.line(from + nrm * float(k) - Vector2(0.6, 1.0), to + nrm * float(k) - Vector2(0.6, 1.0), 1.0, s.lightened(0.36))
	var n: int = maxi(1, int((to - from).length() / 38.0))
	for i in n + 1:
		var c: Vector2 = from.lerp(to, float(i) / float(n))
		p.line(c - nrm * 6.0, c + nrm * 6.0, 2.4, s.darkened(0.20))
	p.grain = 0.0
	for e in [from, to]:
		var at: Vector2 = e
		p.rect_v(at.x - 9.0, at.y - 9.0, 18.0, 18.0, AMBER.darkened(0.20), AMBER.darkened(0.55))
		p.rect(at.x - 9.0, at.y - 9.0, 18.0, 1.6, AMBER.lightened(0.10))
		p.disc(at, 3.6, INK)
	return p.commit(host, z, "PlatformRail")

# 이동 발판. 원점은 발판 가운데, 밟는 면은 y = -12.
static func moving_platform(host: Node, w: float) -> Node2D:
	if BakedRoom.live != null and not (BakedRoom.live._rig.get("hosts", []) as Array).is_empty():      # 이 방의 발판은 방과 함께 구웠다
		return BakedRoom.live.mover(host as Node2D)
	if BakedDevice.here("common"):
		return DeviceBaked.moving_platform(host, w)
	var x0: float = -w * 0.5
	var p := MeshPainter.new()
	BackdropProps.shade_below(p, x0 + 6.0, 12.0, w - 12.0, 24.0, 0.40)
	_metal(p, 0.12)
	p.rect_v(x0, -12.0, w, 9.0, Color(0.46, 0.40, 0.28), Color(0.26, 0.23, 0.18))
	p.rect_v(x0, -3.0, w, 15.0, Color(0.17, 0.16, 0.15), Color(0.07, 0.07, 0.07))
	var gx: float = x0 + 22.0
	while gx < -x0 - 30.0:
		p.rect_v(gx, -1.0, 12.0, 9.0, Color(0, 0, 0, 0.62), Color(0, 0, 0, 0.30))
		gx += 20.0
	p.rect_v(x0, 8.0, w, 4.0, Color(0.25, 0.23, 0.20), Color(0.09, 0.09, 0.08))
	p.grain = 0.0
	for ex in [x0, -x0 - 16.0]:
		BackdropProps.hazard_band(p, float(ex), -9.0, 16.0, 21.0, AMBER, INK, 12.0)
	p.rect(x0, -12.0, w, 3.0, AMBER.lightened(0.22))
	# 레일을 무는 바퀴 집
	for wx in [-15.0, 15.0]:
		p.disc(Vector2(float(wx), 2.0), 8.0, Color(0.05, 0.05, 0.055))
		p.disc(Vector2(float(wx), 2.0), 6.2, STEEL.lightened(0.14))
		p.disc(Vector2(float(wx), 2.0), 2.2, INK)
	return p.commit(host, 0, "MovingPlatformArt")

# 셔터의 문짝. 원점은 문 가운데. 감기는 쇠살이 층층이 보인다. 구운 그림은 roof(월드 y)보다 위를 그리지 않아 구동함 속으로 들어가 보인다.
static func shutter_leaf(host: Node, w: float, h: float, roof: float = -INF) -> Node2D:
	if BakedDevice.here("common"):
		return DeviceBaked.shutter_leaf(host, w, h, roof)
	var p := MeshPainter.new()
	_metal(p, 0.14)
	var s: Color = Color(0.36, 0.38, 0.40)
	var x0: float = -w * 0.5
	var y: float = -h * 0.5
	while y < h * 0.5 - 24.0:
		p.rect_v(x0, y, w, 6.0, s.lightened(0.22), s)
		p.rect_v(x0, y + 6.0, w, 5.0, s, s.darkened(0.42))
		p.rect(x0, y + 11.0, w, 2.0, Color(0, 0, 0, 0.72))
		y += 13.0
	p.rect_h(x0, -h * 0.5, 4.0, h - 20.0, Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.0))
	p.rect_h(-x0 - 6.0, -h * 0.5, 6.0, h - 20.0, Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.42))
	p.grain = 0.0
	BackdropProps.hazard_band(p, x0 - 2.0, h * 0.5 - 21.0, w + 4.0, 14.0, AMBER, INK, 12.0)
	p.rect(x0 - 2.0, h * 0.5 - 21.0, w + 4.0, 1.4, Color(1, 1, 1, 0.28))
	p.rect_v(x0 - 1.0, h * 0.5 - 7.0, w + 2.0, 7.0, INK.lightened(0.10), INK)
	return p.commit(host, 0, "ShutterLeaf")

# 셔터가 나오는 상인방과 문이 접혀 들어가는 통. 열린 문을 가려 "위에서 내려온다"가 읽힌다. 원점은 상인방 아래 가운데.
static func shutter_case(host: Node, at: Vector2, up: float, z: int) -> Node2D:
	if baked_in("shutter"):
		return _blank(host)
	if BakedDevice.here("still"):
		return DeviceBaked.shutter_case(host, at, up, z)
	var p := MeshPainter.new()
	_metal(p, 0.12)
	var s: Color = STEEL
	p.rect_h(-24.0, -up, 48.0, up - 40.0, s.darkened(0.24), s.darkened(0.62))
	p.rect(-24.0, -up, 1.6, up - 40.0, s.lightened(0.14))
	var y: float = -up + 40.0
	while y < -70.0:
		p.rect(-24.0, y, 48.0, 1.8, Color(0, 0, 0, 0.5))
		p.rect(-24.0, y + 1.8, 48.0, 1.0, s.lightened(0.10))
		y += 64.0
	p.rect_v(-50.0, -44.0, 100.0, 40.0, s.lightened(0.14), s.darkened(0.42))
	p.rect(-50.0, -44.0, 100.0, 2.0, s.lightened(0.42))
	p.rect_v(-22.0, -9.0, 44.0, 9.0, INK, INK.lightened(0.04))
	for bx in [-44.0, 44.0]:
		p.disc(Vector2(float(bx), -36.0), 2.0, s.lightened(0.30))
		p.disc(Vector2(float(bx), -12.0), 2.0, s.lightened(0.18))
	p.grain = 0.0
	BackdropProps.shade_below(p, -52.0, -4.0, 104.0, 30.0, 0.45)
	var n: Node2D = p.commit(host, z, "ShutterCase")
	n.position = at
	return n

# 셔터가 닿는 바닥 자리. 여기 서면 문이 멈춘다는 것을 칠로 알린다. 원점은 바닥 가운데.
static func shutter_sill(host: Node, at: Vector2, z: int) -> Node2D:
	if baked_in("shutter"):
		return _blank(host)
	if BakedDevice.here("still"):
		return DeviceBaked.shutter_sill(host, at, z)
	var p := MeshPainter.new()
	BackdropProps.hazard_band(p, -40.0, 1.0, 80.0, 8.0, AMBER.darkened(0.18), INK, 12.0)
	p.rect_v(-15.0, -2.0, 30.0, 3.0, STEEL.lightened(0.30), STEEL.darkened(0.30))
	var n: Node2D = p.commit(host, z, "ShutterSill")
	n.position = at
	return n

# 컨베이어의 고무판과 양 끝 덮개. 좌표는 월드. 흐르는 화살표는 belt_arrows 가 그린다.
static func belt(host: Node, x1: float, x2: float, gy: float) -> void:
	if baked_in("belt"):
		return
	if BakedDevice.here("plant"):
		DeviceBaked.belt(host, x1, x2, gy)
		return
	var p := MeshPainter.new()
	p.rect_v(x1, gy, x2 - x1, 17.0, Color(0.16, 0.17, 0.185), Color(0.05, 0.055, 0.06))
	p.rect(x1, gy, x2 - x1, 2.0, Color(0.70, 0.71, 0.70))
	p.commit(host, 2, "BeltBody")

static func belt_caps(host: Node, x1: float, x2: float, gy: float, dir: int) -> void:
	if BakedDevice.here("plant"):
		DeviceBaked.belt_caps(host, x1, x2, gy, dir)
		return
	var p := MeshPainter.new()
	_metal(p)
	for e in [[x1, -1.0], [x2, 1.0]]:
		var ex: float = float(e[0])
		var side: float = float(e[1])
		var out: bool = (side > 0.0) == (dir > 0)      # 벨트가 흘러 나가는 끝
		p.rect_v(ex - 15.0, gy, 30.0, 19.0, STEEL.lightened(0.16), STEEL.darkened(0.46))
		p.rect(ex - 15.0, gy, 30.0, 1.8, STEEL.lightened(0.46))
		p.disc(Vector2(ex, gy + 8.0), 5.0, INK)
		p.disc(Vector2(ex, gy + 8.0), 3.4, AMBER if out else STEEL.lightened(0.2))
	p.grain = 0.0
	p.commit(host, 2, "BeltCaps")

# 흐르는 화살표. 간격 step 만큼 옮겨도 이어지게 양 끝 덮개 밑으로 숨는다. 이 노드의 x 를 0~step 으로 민다.
static func belt_arrows(host: Node, x1: float, x2: float, gy: float, dir: int, step: float) -> Node2D:
	if BakedDevice.here("plant"):
		return DeviceBaked.belt_arrows(host, x1, x2, gy, dir, step)
	var p := MeshPainter.new()
	var n: int = roundi((x2 - x1) / step)
	var d: float = float(dir)
	var c: Color = _a(AMBER, 0.90)
	for i in n:
		var cx: float = x1 + float(i) * step + (0.0 if dir > 0 else step)
		for k in 2:
			var ox: float = cx + float(k) * 9.0 * d
			p.poly(PackedVector2Array([Vector2(ox - 5.0 * d, gy + 3.5), Vector2(ox - 1.0 * d, gy + 3.5), Vector2(ox + 4.0 * d, gy + 9.0), Vector2(ox - 1.0 * d, gy + 14.5), Vector2(ox - 5.0 * d, gy + 14.5), Vector2(ox, gy + 9.0)]), c if k == 1 else _a(AMBER, 0.48), 0.5)
		p.rect(cx - 13.0 * d - 1.0, gy, 2.0, 3.0, Color(0, 0, 0, 0.7))
	return p.commit(host, 2, "BeltArrows")

# ── 문과 단말기 ───────────────────────────────────────────

# 도면에 없는 문. 두꺼운 틀과 돌림 손잡이가 달린 강철 문. 원점은 바닥 가운데. 잠금등과 글자판은 밖에서 얹는다.
# 위로 176 이면 발판이 지나가므로 글자판까지 그 아래에 들어가게 낮춘다.
static func sealed_door(host: Node, at: Vector2, z: int) -> Node2D:
	if baked_in("sealed"):
		return _blank(host)
	if BakedDevice.here("sealed"):
		return DeviceBaked.sealed_door(host, at, z)
	var p := MeshPainter.new()
	_metal(p, 0.16)
	var s: Color = Color(0.215, 0.235, 0.265)
	BackdropProps.shade_below(p, -46.0, 0.0, 92.0, 8.0, 0.6)
	# 틀. 벽에 박힌 만큼 안쪽이 어둡다.
	p.rect_v(-40.0, -142.0, 80.0, 142.0, s.lightened(0.05), s.darkened(0.42))
	p.rect(-40.0, -142.0, 80.0, 2.0, s.lightened(0.36))
	p.rect(-40.0, -142.0, 1.6, 142.0, s.lightened(0.22))
	p.rect(-29.0, -131.0, 58.0, 131.0, Color(0.012, 0.014, 0.018))
	for side in [-1.0, 1.0]:
		for y in [-130.0, -98.0, -66.0, -34.0]:
			p.disc(Vector2(34.5 * float(side), float(y)), 2.2, s.lightened(0.26))
			p.disc(Vector2(34.5 * float(side) + 0.5, float(y) + 0.8), 1.4, s.darkened(0.30))
	# 문짝
	p.rect_h(-26.0, -128.0, 52.0, 127.0, s.lightened(0.12), s.darkened(0.34))
	p.rect(-26.0, -128.0, 52.0, 1.6, s.lightened(0.34))
	p.rect_v(-19.0, -121.0, 38.0, 30.0, s.darkened(0.46), s.darkened(0.18))
	p.rect_v(-19.0, -40.0, 38.0, 32.0, s.darkened(0.46), s.darkened(0.18))
	p.rect(-19.0, -91.0, 38.0, 1.4, s.lightened(0.24))
	p.rect(-19.0, -8.0, 38.0, 1.4, s.lightened(0.24))
	# 오래 열리지 않은 자국. 문틈의 녹과 바닥에 앉은 먼지.
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_GRIME, 0.5)
	p.rect_v(-26.0, -40.0, 52.0, 39.0, Color(0.20, 0.11, 0.06, 0.0), Color(0.20, 0.11, 0.06, 0.55))
	p.grain = 0.0
	# 돌림 손잡이
	var c: Vector2 = Vector2(-5.0, -66.0)
	p.ring(c, 11.0, 14.5, s.lightened(0.24), 24, 0.7)
	p.ring(c, 11.0, 12.2, s.darkened(0.45), 24, 0.6)
	for k in 3:
		var d: Vector2 = Vector2.from_angle(0.5 + float(k) * TAU / 3.0)
		p.line(c, c + d * 12.0, 3.0, s.lightened(0.18), s.darkened(0.10))
	p.disc(c, 4.4, s.lightened(0.30))
	p.disc(c, 2.0, s.darkened(0.50))
	# 글자판 자리. 14px 글자가 들어가는 폭이다.
	p.rect_v(-72.0, -168.0, 144.0, 21.0, s.darkened(0.30), s.darkened(0.55))
	p.rect(-72.0, -168.0, 144.0, 1.4, s.lightened(0.30))
	p.rect_v(-69.0, -165.0, 138.0, 15.0, Color(0.010, 0.013, 0.017), Color(0.030, 0.036, 0.044))
	var n: Node2D = p.commit(host, z, "SealedDoor")
	n.position = at
	return n

# 잠긴 해치. 원점은 판 가운데. 테두리의 빛이 어느 레버와 짝인지 알린다.
static func hatch(host: Node, size: Vector2, col: Color) -> Node2D:
	if BakedDevice.here("common"):
		return DeviceBaked.hatch(host, size, col)
	var p := MeshPainter.new()
	_metal(p, 0.16)
	var s: Color = Color(0.24, 0.265, 0.295)
	var h: Vector2 = size * 0.5
	p.rect_v(-h.x, -h.y, size.x, size.y, s.lightened(0.10), s.darkened(0.42))
	p.rect(-h.x, -h.y, size.x, 1.6, s.lightened(0.40))
	var m: float = minf(7.0, minf(h.x, h.y) * 0.35)
	p.rect_v(-h.x + m, -h.y + m, size.x - m * 2.0, size.y - m * 2.0, s.darkened(0.40), s.darkened(0.16))
	if size.x > size.y:
		p.rect(-1.0, -h.y, 2.0, size.y, Color(0, 0, 0, 0.7))
	else:
		p.rect(-h.x, -1.0, size.x, 2.0, Color(0, 0, 0, 0.7))
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			p.disc(Vector2((h.x - m * 0.5) * float(sx), (h.y - m * 0.5) * float(sy)), 1.7, s.lightened(0.34))
	p.grain = 0.0
	p.rect_v(-8.0, -7.0, 16.0, 14.0, INK, INK.lightened(0.08))
	p.rect(-5.0, -2.0, 10.0, 6.0, col)
	p.ring(Vector2(0.0, -2.0), 2.4, 3.8, col, 14, 0.5)
	p.begin_light(MeshPainter.STEADY)
	p.glow(Vector2.ZERO, 22.0, 20.0, _a(col, 0.42), 1.6)
	p.glow(Vector2.ZERO, h.x * 1.25, h.y * 1.9, _a(col, 0.10), 1.2)
	p.end_light()
	return p.commit(host, 0, "HatchArt")

# 위에서 내려오는 발판. 얇은 철망 바닥과 양 끝의 줄. 원점은 발판 가운데, 밟는 면은 y = -8. roof 는 줄을 푸는 감개의 아랫변(월드 y)이다.
static func drop_deck(host: Node, w: float, roof: float = -INF) -> Node2D:
	if BakedDevice.here("common"):
		return DeviceBaked.drop_deck(host, w, roof)
	var p := MeshPainter.new()
	var x0: float = -w * 0.5
	_metal(p, 0.12)
	for ex in [x0 + 10.0, -x0 - 10.0]:
		p.rect_v(float(ex) - 1.0, -330.0, 2.0, 322.0, Color(0.30, 0.33, 0.36, 0.0), Color(0.46, 0.50, 0.54, 0.95))
		p.rect_v(float(ex) - 4.0, -16.0, 8.0, 9.0, STEEL.lightened(0.24), STEEL.darkened(0.20))
	p.rect_v(x0, -8.0, w, 7.0, STEEL.lightened(0.22), STEEL.darkened(0.10))
	p.rect_v(x0, -1.0, w, 9.0, STEEL.darkened(0.42), STEEL.darkened(0.70))
	var gx: float = x0 + 10.0
	while gx < -x0 - 10.0:
		p.rect(gx, 0.5, 5.0, 5.0, Color(0, 0, 0, 0.62))
		gx += 9.0
	p.grain = 0.0
	p.rect(x0, -8.0, w, 2.2, SAFE.lightened(0.25))
	p.begin_light(MeshPainter.STEADY)
	p.glow(Vector2(0.0, -8.0), w * 0.54, 12.0, _a(SAFE, 0.30), 1.2)
	p.end_light()
	return p.commit(host, 0, "DropDeck")

# 떨어지는 발판의 줄을 푸는 감개. 발판이 처음 있는 자리보다 HOIST 만큼 위에 걸려 있다. 구운 그림에만 있다. from 은 발판의 처음 자리(월드).
const HOIST: float = 46.0

static func drop_hoist(host: Node, from: Vector2, w: float) -> void:
	if BakedDevice.here("still") and not baked_in("hoist"):
		DeviceBaked.drop_hoist(host, from - Vector2(0.0, HOIST), w)

# 낡은 기록 단말기. 원점은 바닥 가운데. 화면은 terminal_screen 이 따로 얹는다.
static func terminal(host: Node, at: Vector2, z: int) -> Node2D:
	if baked_in("terminal"):
		return _blank(host)
	if BakedDevice.here("sealed"):
		return DeviceBaked.terminal(host, at, z)
	var p := MeshPainter.new()
	_metal(p, 0.12)
	var s: Color = Color(0.205, 0.225, 0.250)
	p.glow(Vector2.ZERO, 74.0, 9.0, Color(0, 0, 0, 0.75), 1.0)
	# 받침과 몸통
	p.poly_v(PackedVector2Array([Vector2(-52.0, 0.0), Vector2(-46.0, -40.0), Vector2(46.0, -40.0), Vector2(52.0, 0.0)]), -40.0, s.lightened(0.10), 0.0, s.darkened(0.55), 0.6)
	p.rect_v(-42.0, -204.0, 84.0, 166.0, s.lightened(0.16), s.darkened(0.36))
	p.rect(-42.0, -204.0, 84.0, 2.0, s.lightened(0.42))
	p.rect_h(-42.0, -204.0, 4.0, 166.0, s.lightened(0.30), s.lightened(0.05))
	p.rect_h(34.0, -204.0, 8.0, 166.0, s.darkened(0.10), s.darkened(0.55))
	# 화면 둘레의 움푹한 틀
	p.rect_v(-37.0, -196.0, 74.0, 92.0, s.darkened(0.66), s.darkened(0.44))
	p.rect_v(-32.0, -191.0, 64.0, 82.0, Color(0.016, 0.020, 0.025), Color(0.032, 0.040, 0.048))
	# 자판 선반
	p.poly_v(PackedVector2Array([Vector2(-44.0, -86.0), Vector2(44.0, -86.0), Vector2(52.0, -70.0), Vector2(-52.0, -70.0)]), -86.0, s.darkened(0.18), -70.0, s.lightened(0.14), 0.6)
	for row in 3:
		for k in 11:
			p.rect(-37.0 - float(row) * 1.5 + float(k) * (6.8 + float(row) * 0.25), -83.5 + float(row) * 4.4, 5.0, 2.8, s.darkened(0.55))
	p.rect_v(-52.0, -70.0, 104.0, 5.0, s.darkened(0.20), s.darkened(0.60))
	# 테이프 투입구와 통풍구
	p.rect_v(-30.0, -60.0, 34.0, 12.0, INK, INK.lightened(0.06))
	p.rect(-30.0, -48.0, 34.0, 1.2, s.lightened(0.26))
	for k in 5:
		p.rect(12.0, -61.0 + float(k) * 4.0, 20.0, 2.0, Color(0, 0, 0, 0.55))
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_GRIME, 0.45)
	p.rect_v(-46.0, -26.0, 92.0, 26.0, Color(0.10, 0.09, 0.075, 0.0), Color(0.10, 0.09, 0.075, 0.55))
	p.grain = 0.0
	# 바닥으로 나가는 굵은 전선
	p.cable(Vector2(44.0, -22.0), Vector2(118.0, -2.0), 14.0, 4.0, Color(0.05, 0.055, 0.06), 12)
	p.cable(Vector2(-44.0, -16.0), Vector2(-96.0, -2.0), 8.0, 3.0, Color(0.06, 0.06, 0.065), 10)
	var n: Node2D = p.commit(host, z, "TerminalBody")
	n.position = at
	return n

# 켜진 화면과 그 빛. 흰색으로 그려 modulate 로 물들인다.
static func terminal_screen(host: Node, at: Vector2, z: int, key: int) -> Node2D:
	if BakedDevice.here("sealed"):
		return DeviceBaked.terminal_screen(host, at, z, key)
	var p := MeshPainter.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 733 + key * 59
	p.rect_v(-32.0, -191.0, 64.0, 82.0, Color(0.20, 0.20, 0.20), Color(0.09, 0.09, 0.09))
	var y: float = -184.0
	while y < -118.0:
		if rng.randf() > 0.16:
			var x: float = -26.0
			for k in rng.randi_range(1, 3):
				var w: float = rng.randf_range(7.0, 21.0)
				if x + w > 27.0:
					break
				p.rect(x, y, w, 2.6, Color(1, 1, 1, 0.92))
				x += w + 4.0
		y += 7.0
	p.rect(-26.0, -118.0, 5.0, 5.0, Color(1, 1, 1))
	var sy: float = -191.0
	while sy < -110.0:
		p.rect(-32.0, sy, 64.0, 1.0, Color(0, 0, 0, 0.30))
		sy += 3.0
	p.begin_light(MeshPainter.STEADY)
	p.glow(Vector2(0.0, -150.0), 92.0, 96.0, Color(1, 1, 1, 0.30), 1.7)
	p.glow(Vector2(0.0, -150.0), 270.0, 220.0, Color(1, 1, 1, 0.13), 1.5)
	p.glow(Vector2(0.0, -2.0), 190.0, 22.0, Color(1, 1, 1, 0.20), 1.3)
	p.glow(Vector2(0.0, -80.0), 52.0, 12.0, Color(1, 1, 1, 0.30), 1.2)
	p.end_light()
	var n: Node2D = p.commit(host, z, "TerminalScreen")
	n.position = at
	return n

# 봉쇄 구역의 문. 천장부터 바닥까지 막는 강판에 붉은 사선 띠, 왼쪽 벽에는 경고판. 원점은 왼쪽 위, h 는 바닥까지의 높이.
static func quarantine_door(host: Node, w: float, h: float) -> Node2D:
	if BakedDevice.here("sealed") and BakedDevice.here("common"):
		return DeviceBaked.quarantine_door(host, w, h)
	var p := MeshPainter.new()
	_metal(p, 0.18)
	var s: Color = Color(0.20, 0.185, 0.19)
	p.rect_h(0.0, 0.0, w, h, s.lightened(0.14), s.darkened(0.42))
	p.rect_h(0.0, 0.0, 4.0, h, s.lightened(0.42), s.lightened(0.10))
	p.rect_h(w - 7.0, 0.0, 7.0, h, s.darkened(0.42), s.darkened(0.72))
	var y: float = 24.0
	while y < h - 30.0:
		p.rect(0.0, y, w, 2.0, Color(0, 0, 0, 0.66))
		p.rect(0.0, y + 2.0, w, 1.2, s.lightened(0.24))
		for bx in [6.0, w - 9.0]:
			p.disc(Vector2(float(bx), y + 12.0), 2.0, s.lightened(0.28))
		y += 96.0
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_GRIME, 0.45)
	BackdropProps.hazard_band(p, 0.0, h - 76.0, w, 22.0, DANGER.darkened(0.28), INK, 18.0)
	BackdropProps.hazard_band(p, 0.0, h - 330.0, w, 22.0, DANGER.darkened(0.28), INK, 18.0)
	# 경고판
	_metal(p, 0.10)
	p.rect(-129.0, h - 249.0, 104.0, 48.0, Color(0, 0, 0, 0.55))
	p.rect_v(-131.0, h - 252.0, 104.0, 48.0, Color(0.50, 0.10, 0.09), Color(0.33, 0.06, 0.06))
	p.rect(-131.0, h - 252.0, 104.0, 1.6, Color(0.78, 0.34, 0.30))
	for bx in [-126.0, -32.0]:
		p.disc(Vector2(float(bx), h - 247.0), 1.7, Color(0.72, 0.66, 0.62))
		p.disc(Vector2(float(bx), h - 209.0), 1.7, Color(0.72, 0.66, 0.62))
	p.grain = 0.0
	p.rect_v(-6.0, h - 6.0, w + 12.0, 6.0, INK.lightened(0.10), INK)
	return p.commit(host, 10, "QuarantineDoor")

# 봉쇄 구역을 통째로 가리는 벽. 안에 무엇이 있는지 보이지 않는다. 원점은 왼쪽 위.
static func quarantine_wall(host: Node, w: float, h: float, ground: float) -> Node2D:
	if BakedDevice.here("sealed"):
		return DeviceBaked.quarantine_wall(host, w, h, ground)
	var p := MeshPainter.new()
	p.rect(0.0, 0.0, w, h, Color(0.020, 0.020, 0.026))
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.34)
	p.rect_v(0.0, 0.0, w, ground, Color(0.046, 0.046, 0.056), Color(0.100, 0.096, 0.108))
	for y in [ground - 470.0, ground - 300.0, ground - 130.0]:
		p.rect(0.0, float(y), w, 3.0, Color(0, 0, 0, 0.55))
		p.rect(0.0, float(y) + 3.0, w, 1.4, Color(0.17, 0.165, 0.18))
	# 거푸집 자국. 간격이 들쭉날쭉해 기둥처럼 보이지 않는다.
	var rng := RandomNumberGenerator.new()
	rng.seed = 60221
	var x: float = 190.0
	while x < w:
		var row: int = rng.randi_range(0, 2)
		p.rect(x, ground - 470.0 + float(row) * 170.0 + 4.0, 2.0, 165.0, Color(0, 0, 0, 0.42))
		x += rng.randf_range(150.0, 330.0)
	p.grain = 0.0
	p.rect_v(0.0, ground, w, 60.0, Color(0.030, 0.030, 0.036), Color(0.012, 0.012, 0.016))
	p.rect(0.0, ground, w, 2.0, Color(0.16, 0.155, 0.17))
	p.rect_h(0.0, 0.0, 130.0, h, Color(0, 0, 0, 0.62), Color(0, 0, 0, 0.0))
	return p.commit(host, 0, "QuarantineWall")

# 가시 구덩이 양끝의 붉은 비상등. 깜빡이지 않는다. 원점은 바닥.
static func pit_lamp(host: Node) -> Node2D:
	if BakedDevice.here("sealed"):
		return DeviceBaked.pit_lamp(host)
	var p := MeshPainter.new()
	p.rect_h(-5.0, -4.0, 10.0, 4.0, STEEL.darkened(0.2), STEEL.darkened(0.55))
	p.rect_h(-1.6, -30.0, 3.2, 27.0, STEEL.lightened(0.12), STEEL.darkened(0.45))
	p.rect_h(-4.5, -33.0, 9.0, 3.5, STEEL.lightened(0.05), STEEL.darkened(0.5))
	p.glow(Vector2(0.0, -38.0), 34.0, 34.0, Color(DANGER.r, DANGER.g, DANGER.b, 0.34), 1.5)
	p.glow(Vector2(0.0, -1.0), 40.0, 7.0, Color(DANGER.r, DANGER.g, DANGER.b, 0.22), 1.4)
	p.oval(Vector2(0.0, -38.0), 4.4, 6.0, DANGER)
	p.oval(Vector2(-0.6, -39.0), 2.0, 3.0, Color(1.0, 0.82, 0.76))
	# 유리를 감싼 철망
	p.rect(-4.8, -39.0, 9.6, 0.9, Color(0.05, 0.03, 0.03, 0.8))
	p.rect(-0.5, -44.0, 1.0, 12.0, Color(0.05, 0.03, 0.03, 0.55))
	p.disc(Vector2(0.0, -44.5), 1.6, STEEL)
	return p.commit(host, 0, "PitLamp")
