class_name DisposalArt
extends UiBackdrop

# 처리 선택의 그림. 드라이브 하나가 네 가지 운명 속에 놓인다.
# 네 장 모두 드라이브의 자리와 크기가 같아서, 초점을 옮기면 드라이브는 그대로 있고 둘레만 바뀐다.
#   extract  새벽빛이 드는 작업대, 드라이브 모양으로 판 완충재에 끼운 운반함      누르고 있으면 뚜껑이 닫힌다
#   destroy  소각로의 달아오른 살대 위                                      불길이 올라 드라이브를 덮는다
#   conceal  겉옷 안주머니에 반쯤 들어 있다                                  장갑 낀 손이 덮고 밀어 넣는다
#   leave    빈 전산실의 받침에 꽂혀 있다. 요원은 등을 보이며 나간다              위의 등이 꺼지고 문이 닫힌다
# 누르고 있는 정도는 to(p) 로 알린다. VEIL 의 말은 위쪽 y 110 까지, 고를 이름은 y 540 아래에 앉는다.
#
# 3D 로 지어 구운 그림(BakedSheet, 굽는 도구는 tools/bake/story.py)을 얹는다. 그것이 없거나 스위치(TexLook)가 꺼져 있으면
# 아래의 붓 그림을 그린다. 드라이브의 앞판은 어느 쪽이든 같은 자리에 같은 크기로 앉는다.

const C: Vector2 = Vector2(640.0, 304.0)
const HALF: Vector2 = Vector2(96.0, 58.0)
const CYAN: Color = Color(0.36, 0.90, 1.0)
const FATES: Array[String] = ["extract", "destroy", "conceal", "leave"]

var _sheets: Dictionary = {}
var _baked: Dictionary = {}        # id → BakedSheet. 붓 그림을 그린 것은 없다
var _now: String = ""
var _stack: Node2D = Node2D.new()

func _init() -> void:
	super(41)
	root.add_child(_stack)

# 네 장을 미리 받아 둔다. 드라이브를 회수하러 들어가는 길에 부른다(웹).
static func ahead() -> void:
	BakedSheet.ahead(FATES.map(func(id: String) -> String: return "story/disposal_" + id))

func _ready() -> void:
	super()
	if TexLook.on():      # 초점을 옮길 때마다 그림을 풀면 화면이 멈칫한다. 네 장을 뒤에서 미리 푼다
		var all: Array[String] = []
		for id in FATES:
			if RoomPages.known("story/disposal_" + id):
				all.append("story/disposal_" + id)
		RoomPages.open(all)
	# 글이 앉는 위아래를 누르는 그늘. 그림이 어두우므로 옅게 두고, 띠로 보이지 않게 길게 풀어 준다
	var k: Color = UiKit.INK
	var none: Color = Color(k.r, k.g, k.b, 0.0)
	var p: MeshPainter = layer()
	p.rect_v(-40.0, -20.0, 1360.0, 230.0, Color(k.r, k.g, k.b, 0.80), none)
	p.rect_v(-40.0, 430.0, 1360.0, 130.0, none, Color(k.r, k.g, k.b, 0.86))
	p.rect(-40.0, 560.0, 1360.0, 200.0, Color(k.r, k.g, k.b, 0.86))
	p.commit(root, 0, "Shade")

# 고른 운명으로 둘레를 바꾼다. 앞의 그림 위로 새 그림이 떠오른다.
func turn(id: String) -> void:
	if id == _now:
		return
	var old: Node2D = _sheets.get(_now) as Node2D
	_now = id
	if not _sheets.has(id):
		var made := Node2D.new()
		_stack.add_child(made)
		_sheets[id] = made
		var baked := BakedSheet.new("story/disposal_" + id, made, made)
		made.add_child(baked)
		_baked[id] = baked
		if not baked.open():
			_draw_old(made, id)
		elif baked.waiting():      # 웹에서 아직 받는 중이다. 오면 떠오르고, 끝내 오지 않으면 붓 그림이 떠오른다
			made.modulate.a = 0.0
			baked.came.connect(_rise.bind(made))
			baked.lost.connect(func() -> void:
				_draw_old(made, id)
				_rise(made))
			_stack.move_child(made, _stack.get_child_count() - 1)
			return
	var now: Node2D = _sheets[id]
	_stack.move_child(now, _stack.get_child_count() - 1)
	if old == null:
		return
	now.modulate.a = 0.0
	_rise(now)

# 누르고 있는 정도(0 아직, 1 다 누름)만큼 그림 속의 일이 나아간다. 붓 그림은 움직일 것이 따로 없어 천천히 어두워지기만 한다.
func to(p: float) -> void:
	var baked: BakedSheet = _baked.get(_now) as BakedSheet
	if baked == null:
		return
	if baked.laid:
		baked.to(p)
		return
	var k: float = 1.0 - 0.7 * clampf(p, 0.0, 1.0)
	var made: Node2D = _sheets[_now]
	made.modulate = Color(k, k, k, made.modulate.a)

# 그림이 앞의 그림 위로 떠오른다. 다 떠오르면 그 아래의 것들은 그리지 않는다.
func _rise(now: Node2D) -> void:
	now.visible = true
	var tw: Tween = now.create_tween()
	tw.tween_property(now, "modulate:a", 1.0, 0.34)
	tw.tween_callback(func() -> void:
		if _sheets.get(_now) != now:
			return
		for n in _stack.get_children():
			(n as Node2D).visible = n == now)

func _draw_old(made: Node2D, id: String) -> void:
	match id:
		"extract": _case(made)
		"destroy": _furnace(made)
		"conceal": _pocket(made)
		_: _pedestal(made)

# ── 드라이브 ──────────────────────────────────────────────

static func _round(x: float, y: float, w: float, h: float, r: float) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	var mid: Array = [Vector2(x + w - r, y + r), Vector2(x + w - r, y + h - r), Vector2(x + r, y + h - r), Vector2(x + r, y + r)]
	for i in 4:
		var o: Vector2 = mid[i]
		for k in 6:
			out.append(o + Vector2.from_angle(-PI * 0.5 + PI * 0.5 * (float(i) + float(k) / 5.0)) * r)
	return out

# 붓으로 그린 드라이브. 검은 틀에 깎은 쇠의 앞판을 얹었고, 가운데의 좁고 긴 틈에서 빛이 샌다. 3D 로 지은 것(tools/bake/StoryScene.gd 의 _drive)과
# 같은 물건이다. half 는 반 크기, rim 은 그 장면의 빛, from 은 빛이 오는 쪽, lit 은 틈의 밝기, led 는 상태등의 밝기.
static func cartridge(p: MeshPainter, at: Vector2, half: Vector2, rim: Color, from: Vector2, lit: float, led: float = 0.0) -> void:
	var s: float = half.x / 96.0
	var o: Vector2 = at - half
	var w: float = half.x * 2.0
	var h: float = half.y * 2.0
	p.poly(_round(o.x + from.x * 1.8 * s, o.y + from.y * 1.8 * s, w, h, 5.0 * s), rim, 1.0)
	p.poly_v(_round(o.x, o.y, w, h, 5.0 * s), o.y, Color(0.070, 0.077, 0.090), o.y + h, Color(0.030, 0.034, 0.042), 0.8)
	# 앞판. 틀과의 사이에 가는 틈이 있다
	p.poly(_round(o.x + 7.0 * s, o.y + 6.0 * s, w - 14.0 * s, 94.0 * s, 4.0 * s), Color(0.012, 0.014, 0.018), 0.8)
	p.poly_v(_round(o.x + 8.5 * s, o.y + 7.5 * s, w - 17.0 * s, 91.0 * s, 3.0 * s), o.y, Color(0.330, 0.346, 0.372), o.y + 98.0 * s, Color(0.190, 0.202, 0.224), 0.8)
	for sx in [-1.0, 1.0]:
		for y in [15.0, 91.0]:
			p.disc(Vector2(at.x + float(sx) * 79.0 * s, o.y + float(y) * s), 3.6 * s, Color(0.110, 0.119, 0.136))
	# 틈. 넓은 데가 비스듬히 파였고 그 바닥에서 빛이 난다
	var eye: Vector2 = at + Vector2(0.0, -3.0) * s
	p.poly_v(_round(eye.x - 70.0 * s, eye.y - 9.5 * s, 140.0 * s, 19.0 * s, 9.4 * s), eye.y - 9.5 * s, Color(0.090, 0.098, 0.112), eye.y + 9.5 * s, Color(0.380, 0.400, 0.430), 0.8)
	p.poly(_round(eye.x - 62.0 * s, eye.y - 5.0 * s, 124.0 * s, 10.0 * s, 4.9 * s), Color(0.008, 0.012, 0.016), 0.8)
	p.poly(_round(eye.x - 59.0 * s, eye.y - 3.2 * s, 118.0 * s, 6.4 * s, 3.1 * s), Color(0.020, 0.055, 0.066).lerp(CYAN, lit), 0.8)
	if lit > 0.0:
		p.begin_light(MeshPainter.PULSE, 0.3)
		p.glow(eye, 92.0 * s, 30.0 * s, Color(CYAN.r, CYAN.g, CYAN.b, 0.42 * lit), 1.8)
		p.end_light()
	# 금빛 단자와 상태등
	p.rect(at.x - 58.0 * s, at.y + 46.0 * s, 87.0 * s, 11.0 * s, Color(0.010, 0.012, 0.015))
	for k in 11:
		p.rect(at.x + (-56.0 + 7.6 * float(k)) * s, at.y + 48.0 * s, 5.2 * s, 9.0 * s, Color(0.52, 0.41, 0.21))
	p.disc(at + Vector2(56.0, 50.0) * s, 2.8 * s, Color(0.130, 0.076, 0.030).lerp(Color(1.0, 0.74, 0.42), led))
	if led > 0.0:
		p.begin_light(MeshPainter.PULSE, 0.0)
		p.glow(at + Vector2(56.0, 50.0) * s, 30.0 * s, 24.0 * s, Color(1.0, 0.66, 0.30, 0.55 * led), 1.6)
		p.end_light()

func _drive(p: MeshPainter, rim: Color, from: Vector2, lit: float) -> void:
	cartridge(p, C, HALF, rim, from, lit)

# ── 반출 ──────────────────────────────────────────────────

func _case(sheet: Node2D) -> void:
	var sun: Color = Color(1.0, 0.92, 0.80)
	var p: MeshPainter = layer()
	p.rect_v(-60.0, -20.0, 1400.0, 760.0, Color(0.018, 0.022, 0.031), Color(0.050, 0.056, 0.070))
	BackdropProps.panel_wall(p, -60.0, 96.0, 1400.0, 316.0, Color(0.050, 0.057, 0.071), rng, 2)
	# 바깥으로 열린 문. 이 방의 빛은 여기서만 들어온다.
	p.rect(1010.0, 148.0, 168.0, 268.0, Color(0.105, 0.115, 0.136))
	p.begin_light()
	p.glow(Vector2(1094.0, 300.0), 420.0, 250.0, Color(sun.r, sun.g, sun.b, 0.42), 1.8)
	p.end_light()
	p.sky(1022.0, 160.0, 144.0, 256.0, [[0.0, Color(0.46, 0.56, 0.66)], [0.55, Color(0.80, 0.81, 0.80)], [0.86, Color(0.98, 0.90, 0.76)], [1.0, Color(0.88, 0.78, 0.62)]])
	p.poly(PackedVector2Array([Vector2(1022.0, 376.0), Vector2(1056.0, 366.0), Vector2(1100.0, 372.0), Vector2(1142.0, 360.0), Vector2(1166.0, 368.0), Vector2(1166.0, 416.0), Vector2(1022.0, 416.0)]), Color(0.54, 0.52, 0.49), 1.0)
	# 작업대. 문에서 든 빛이 위를 스친다.
	p.rect_h(-60.0, 408.0, 1400.0, 62.0, Color(0.058, 0.064, 0.078), Color(0.300, 0.290, 0.270))
	p.rect_h(-60.0, 408.0, 1400.0, 1.6, Color(0.12, 0.13, 0.15), Color(0.84, 0.78, 0.68))
	p.rect_v(-60.0, 470.0, 1400.0, 280.0, Color(0.070, 0.074, 0.086), Color(0.014, 0.017, 0.024))
	p.commit(sheet, 0, "Room")

	p = layer()
	# 상자 뚜껑과 그 안의 완충재
	var lid: PackedVector2Array = PackedVector2Array([Vector2(436.0, 174.0), Vector2(844.0, 174.0), Vector2(858.0, 352.0), Vector2(422.0, 352.0)])
	p.poly(PackedVector2Array([Vector2(437.0, 172.0), Vector2(848.0, 172.0), Vector2(863.0, 352.0), Vector2(424.0, 352.0)]), Color(sun.r, sun.g, sun.b, 0.75), 1.0)
	p.poly_v(lid, 174.0, Color(0.122, 0.132, 0.150), 352.0, Color(0.076, 0.084, 0.099), 0.8)
	p.poly_v(PackedVector2Array([Vector2(456.0, 190.0), Vector2(824.0, 190.0), Vector2(834.0, 352.0), Vector2(446.0, 352.0)]), 190.0, Color(0.030, 0.034, 0.042), 352.0, Color(0.050, 0.055, 0.066), 0.8)
	p.poly(_round(C.x - HALF.x - 9.0, C.y - HALF.y - 9.0, HALF.x * 2.0 + 18.0, HALF.y * 2.0 + 18.0, 9.0), Color(0.012, 0.014, 0.018), 0.8)
	_drive(p, Color(sun.r, sun.g, sun.b, 0.95), Vector2(1.0, -0.25), 1.0)
	p.commit(sheet, 0, "Lid")

	# 상자 몸통이 드라이브의 아랫단을 문다
	p = layer()
	p.glow(Vector2(640.0, 434.0), 300.0, 16.0, Color(0, 0, 0, 0.85), 1.2)
	p.rect_h(424.0, 344.0, 434.0, 12.0, Color(0.040, 0.045, 0.055), Color(0.120, 0.124, 0.130))
	p.poly(PackedVector2Array([Vector2(408.0, 354.0), Vector2(877.0, 354.0), Vector2(870.0, 432.0), Vector2(418.0, 432.0)]), Color(sun.r, sun.g, sun.b, 0.85), 1.0)
	p.poly_v(PackedVector2Array([Vector2(406.0, 356.0), Vector2(874.0, 356.0), Vector2(866.0, 433.0), Vector2(416.0, 433.0)]), 356.0, Color(0.180, 0.194, 0.216), 433.0, Color(0.072, 0.080, 0.096), 0.8)
	p.rect(414.0, 372.0, 452.0, 2.0, Color(0.040, 0.046, 0.057))
	for x in [486.0, 752.0]:
		p.poly_v(_round(x, 362.0, 42.0, 34.0, 4.0), 362.0, Color(0.360, 0.380, 0.410), 396.0, Color(0.150, 0.162, 0.184), 0.8)
		p.rect(x + 7.0, 384.0, 28.0, 3.0, Color(0.050, 0.056, 0.068))
	p.poly(_round(590.0, 392.0, 100.0, 20.0, 9.0), Color(0.046, 0.052, 0.064), 0.8)
	p.poly(_round(600.0, 397.0, 80.0, 10.0, 5.0), Color(0.150, 0.162, 0.184), 0.8)
	p.commit(sheet, 0, "Box")

# ── 파기 ──────────────────────────────────────────────────

func _furnace(sheet: Node2D) -> void:
	var fire: Color = Color(1.0, 0.52, 0.18)
	var p: MeshPainter = layer()
	p.rect_v(-60.0, -20.0, 1400.0, 760.0, Color(0.018, 0.015, 0.015), Color(0.042, 0.032, 0.028))
	BackdropProps.panel_wall(p, -60.0, 60.0, 1400.0, 420.0, Color(0.052, 0.044, 0.042), rng, 2)
	BackdropProps.tube_v(p, 250.0, -20.0, 520.0, 20.0, Color(0.076, 0.064, 0.060))
	BackdropProps.tube_v(p, 1052.0, -20.0, 520.0, 30.0, Color(0.076, 0.064, 0.060))
	BackdropProps.flange_v(p, 1052.0, 214.0, 30.0, Color(0.096, 0.080, 0.074))
	p.begin_light()
	p.glow(Vector2(640.0, 360.0), 640.0, 330.0, Color(fire.r, fire.g, fire.b, 0.34), 1.7)
	p.end_light()
	p.commit(sheet, 0, "Wall")

	# 소각로의 입. 두꺼운 문틀 안이 통째로 불이다.
	p = layer()
	var mouth: PackedVector2Array = _arch(640.0, 172.0, 446.0, 262.0)
	p.poly_v(_arch(640.0, 142.0, 462.0, 304.0), 142.0, Color(0.150, 0.118, 0.104), 452.0, Color(0.300, 0.170, 0.100), 1.0)
	p.poly_v(_arch(640.0, 148.0, 462.0, 296.0), 148.0, Color(0.092, 0.078, 0.074), 452.0, Color(0.130, 0.092, 0.074), 1.0)
	for k in 13:
		var a: float = PI + PI * float(k) / 12.0
		p.disc(Vector2(640.0, 412.0) + Vector2(cos(a) * 279.0, sin(a) * 252.0), 4.2, Color(0.220, 0.160, 0.130))
	p.poly_v(mouth, 172.0, Color(0.130, 0.036, 0.018), 446.0, Color(0.520, 0.170, 0.050), 1.0)
	p.begin_light(MeshPainter.PULSE, 0.0)
	p.glow(Vector2(640.0, 430.0), 236.0, 210.0, Color(1.0, 0.70, 0.30, 0.55), 1.5)
	p.end_light()
	p.commit(sheet, 0, "Mouth")

	var back := Fire.new()
	back.position = Vector2(640.0, 448.0)
	sheet.add_child(back)

	p = layer()
	_drive(p, Color(1.0, 0.66, 0.28, 0.95), Vector2(0.0, 1.0), 0.62)
	# 불빛을 받은 아랫단. 위쪽은 그을린다.
	p.poly_v(_round(C.x - HALF.x, C.y - HALF.y, HALF.x * 2.0, HALF.y * 2.0, 5.0), C.y - 10.0, Color(0.03, 0.01, 0.0, 0.42), C.y + HALF.y, Color(1.0, 0.44, 0.12, 0.44), 0.8)
	# 쇠살대
	p.rect_v(404.0, C.y + HALF.y + 2.0, 472.0, 9.0, Color(1.0, 0.60, 0.26), Color(0.34, 0.12, 0.05))
	for k in 15:
		p.rect_v(419.0 + k * 31.0, C.y + HALF.y + 11.0, 7.0, 64.0, Color(0.46, 0.17, 0.07), Color(0.15, 0.05, 0.03))
	p.commit(sheet, 0, "Drive")

	var front := Fire.new()
	front.near = true
	front.position = Vector2(640.0, 450.0)
	sheet.add_child(front)

# 위가 둥근 아가리. w 는 반너비.
static func _arch(cx: float, top: float, bottom: float, w: float) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array([Vector2(cx - w, bottom)])
	for k in 25:
		var a: float = PI + PI * float(k) / 24.0
		out.append(Vector2(cx + cos(a) * w, top + (bottom - top) * 0.86 + sin(a) * (bottom - top) * 0.86))
	out.append(Vector2(cx + w, bottom))
	return out

# ── 은닉 ──────────────────────────────────────────────────

func _pocket(sheet: Node2D) -> void:
	var cool: Color = Color(0.56, 0.66, 0.80)
	var p: MeshPainter = layer()
	p.rect_v(-60.0, -20.0, 1400.0, 760.0, Color(0.026, 0.032, 0.044), Color(0.012, 0.015, 0.022))
	p.begin_light()
	p.glow(Vector2(330.0, 150.0), 460.0, 280.0, Color(cool.r, cool.g, cool.b, 0.20), 1.7)
	p.end_light()
	# 가슴과 어깨. 왼쪽 위에서 든 찬 빛이 윤곽만 긋는다.
	var body: Array = [[640, 92], [566, 104], [520, 128], [420, 158], [336, 204], [300, 286], [284, 420], [282, 640], [280, 980], [1000, 980], [998, 640], [996, 420], [980, 286], [944, 204], [860, 158], [760, 128], [714, 104]]
	for pass_k in 2:
		var o: Vector2 = Vector2(-3.4, -3.0) if pass_k == 0 else Vector2.ZERO
		var pts: PackedVector2Array = PackedVector2Array()
		for e in body:
			pts.append(Vector2(float(e[0]), float(e[1])) + o)
		if pass_k == 0:
			p.poly_v(UiInk.curve(pts), 92.0, Color(cool.r, cool.g, cool.b, 0.85), 430.0, Color(cool.r, cool.g, cool.b, 0.10), 1.0)
		else:
			p.poly_v(UiInk.curve(pts), 92.0, Color(0.092, 0.104, 0.127), 540.0, Color(0.040, 0.047, 0.060), 1.0)
	# 겨드랑이 그늘과 깃
	for s in [-1.0, 1.0]:
		var seam: PackedVector2Array = PackedVector2Array([Vector2(640.0 + s * 236.0, 214.0), Vector2(640.0 + s * 252.0, 270.0), Vector2(640.0 + s * 258.0, 350.0), Vector2(640.0 + s * 252.0, 560.0)])
		UiInk.stroke(p, UiInk.curve(seam, false), 8.0, Color(0.012, 0.015, 0.022, 0.75), 1.0, 2.0)
		p.poly_v(PackedVector2Array([Vector2(640.0 + s * 12.0, 118.0), Vector2(640.0 + s * 78.0, 104.0), Vector2(640.0 + s * 96.0, 142.0), Vector2(640.0 + s * 16.0, 206.0)]), 104.0, Color(0.096, 0.108, 0.130), 206.0, Color(0.050, 0.058, 0.073), 1.0)
		# 멜빵
		p.poly_v(PackedVector2Array([Vector2(640.0 + s * 168.0, 142.0), Vector2(640.0 + s * 212.0, 160.0), Vector2(640.0 + s * 196.0, 470.0), Vector2(640.0 + s * 152.0, 470.0)]), 142.0, Color(0.112, 0.124, 0.146), 470.0, Color(0.044, 0.050, 0.063), 1.0)
		for y in [214.0, 262.0]:
			p.rect_v(640.0 + s * 184.0 - 25.0, y, 50.0, 13.0, Color(0.170, 0.184, 0.210), Color(0.084, 0.094, 0.113))
	p.rect_v(637.0, 196.0, 6.0, 300.0, Color(0.120, 0.132, 0.154), Color(0.040, 0.046, 0.057))
	p.commit(sheet, 0, "Chest")

	p = layer()
	# 주머니 안쪽
	p.poly_v(_round(508.0, 258.0, 264.0, 190.0, 16.0), 258.0, Color(0.008, 0.010, 0.015), 448.0, Color(0.020, 0.024, 0.032), 1.0)
	p.begin_light(MeshPainter.PULSE, 0.3)
	p.glow(Vector2(C.x, 256.0), 270.0, 140.0, Color(CYAN.r, CYAN.g, CYAN.b, 0.30), 1.8)
	p.end_light()
	_drive(p, Color(cool.r, cool.g, cool.b, 0.75), Vector2(-0.7, -0.7), 0.90)
	p.commit(sheet, 0, "Inside")

	# 주머니 앞자락이 드라이브의 아래 절반을 덮는다. 불빛은 입구에서만 새어 나온다.
	p = layer()
	var lip: PackedVector2Array = PackedVector2Array([Vector2(500.0, 316.0), Vector2(560.0, 326.0), Vector2(640.0, 330.0), Vector2(720.0, 326.0), Vector2(780.0, 316.0), Vector2(786.0, 462.0), Vector2(494.0, 462.0)])
	p.poly_v(lip, 316.0, Color(0.128, 0.146, 0.174), 470.0, Color(0.050, 0.058, 0.073), 1.0)
	p.path(PackedVector2Array([Vector2(500.0, 317.0), Vector2(560.0, 327.0), Vector2(640.0, 331.0), Vector2(720.0, 327.0), Vector2(780.0, 317.0)]), 2.6, Color(0.44, 0.78, 0.88))
	p.path(PackedVector2Array([Vector2(506.0, 330.0), Vector2(562.0, 339.0), Vector2(640.0, 343.0), Vector2(718.0, 339.0), Vector2(774.0, 330.0)]), 1.2, Color(0.030, 0.035, 0.045))
	p.rect_v(612.0, 372.0, 56.0, 40.0, Color(0.128, 0.142, 0.168), Color(0.064, 0.073, 0.090))
	p.commit(sheet, 0, "Flap")

# ── 잔류 ──────────────────────────────────────────────────

func _pedestal(sheet: Node2D) -> void:
	var lamp: Color = Color(0.91, 0.94, 1.0)
	var p: MeshPainter = layer()
	p.rect_v(-60.0, -20.0, 1400.0, 440.0, Color(0.014, 0.017, 0.025), Color(0.042, 0.048, 0.062))
	BackdropProps.panel_wall(p, -60.0, 84.0, 1400.0, 322.0, Color(0.046, 0.053, 0.067), rng, 2)
	p.rect_v(-60.0, 404.0, 1400.0, 350.0, Color(0.086, 0.094, 0.112), Color(0.016, 0.018, 0.025))
	p.rect(-60.0, 403.0, 1400.0, 1.6, Color(0.150, 0.162, 0.188))
	# 요원이 나가는 문
	p.rect_v(196.0, 178.0, 136.0, 228.0, Color(0.112, 0.124, 0.148), Color(0.066, 0.074, 0.090))
	p.rect_v(206.0, 188.0, 116.0, 218.0, Color(0.200, 0.226, 0.264), Color(0.300, 0.330, 0.370))
	p.poly_v(PackedVector2Array([Vector2(206.0, 406.0), Vector2(322.0, 406.0), Vector2(420.0, 480.0), Vector2(206.0, 480.0)]), 406.0, Color(0.34, 0.38, 0.43, 0.65), 480.0, Color(0.30, 0.34, 0.39, 0.05), 3.0)
	p.push(Vector2(262.0, 416.0), Vector2(-1.72, 1.72))
	TitleArt.agent(p, Color(0.80, 0.88, 1.0, 0.8), Color(0.80, 0.88, 1.0, 0.5))
	p.pop()
	p.commit(sheet, 0, "Room")

	p = layer()
	# 천장의 등 하나가 받침대만 비춘다
	p.rect_v(556.0, 134.0, 168.0, 15.0, Color(0.120, 0.132, 0.156), Color(0.200, 0.216, 0.246))
	p.begin_light()
	p.rect(566.0, 146.0, 148.0, 4.0, Color(lamp.r, lamp.g, lamp.b, 1.0))
	p.glow(Vector2(640.0, 150.0), 190.0, 40.0, Color(lamp.r, lamp.g, lamp.b, 0.45), 1.8)
	p.shaft(Vector2(640.0, 150.0), PI * 0.5, 300.0, 150.0, 400.0, Color(lamp.r, lamp.g, lamp.b, 0.20), 1.6, 0.8)
	p.glow(Vector2(640.0, 430.0), 330.0, 34.0, Color(lamp.r, lamp.g, lamp.b, 0.28), 1.5)
	p.end_light()
	# 받침대
	p.poly_v(PackedVector2Array([Vector2(526.0, 384.0), Vector2(754.0, 384.0), Vector2(780.0, 560.0), Vector2(500.0, 560.0)]), 384.0, Color(0.150, 0.166, 0.196), 500.0, Color(0.050, 0.057, 0.071), 1.0)
	p.rect_v(506.0, C.y + HALF.y, 268.0, 7.0, Color(0.560, 0.600, 0.660), Color(0.300, 0.328, 0.376))
	p.rect_v(506.0, C.y + HALF.y + 7.0, 268.0, 17.0, Color(0.220, 0.242, 0.280), Color(0.110, 0.122, 0.146))
	# 드라이브를 문 집게와 아직 꽂혀 있는 전선
	for s in [-1.0, 1.0]:
		p.cable(Vector2(640.0 + s * 92.0, C.y + 22.0), Vector2(640.0 + s * 214.0, 430.0), 26.0, 4.6, Color(0.030, 0.035, 0.045))
		p.cable(Vector2(640.0 + s * 92.0, C.y + 34.0), Vector2(640.0 + s * 176.0, 432.0), 18.0, 3.6, Color(0.050, 0.057, 0.071))
	_drive(p, Color(lamp.r, lamp.g, lamp.b, 0.95), Vector2(0.0, -1.0), 0.95)
	for s in [-1.0, 1.0]:
		p.rect_v(640.0 + s * 100.0 - 9.0, C.y + 8.0, 18.0, HALF.y - 6.0, Color(0.300, 0.328, 0.376), Color(0.120, 0.134, 0.160))
	p.commit(sheet, 0, "Stand")

# ── 소각로의 불 ───────────────────────────────────────────
# 혀마다 키와 빠르기가 다르고 끝으로 갈수록 스러진다. 밝기는 바꾸지 않고 모양만 움직인다.
class Fire:
	extends Node2D

	var near: bool = false          # 쇠살대 앞에서 낮게 핥는 불
	var _t: float = 0.0
	var _tongues: Array = []
	var _sparks: Array = []

	func _ready() -> void:
		var r := RandomNumberGenerator.new()
		r.seed = 58 if near else 31
		var bands: Array = [[Color(0.80, 0.25, 0.07), 236.0, 11], [Color(0.98, 0.48, 0.13), 164.0, 10], [Color(1.0, 0.76, 0.34), 96.0, 9]]
		if near:
			bands = [[Color(0.96, 0.42, 0.11), 96.0, 8], [Color(1.0, 0.72, 0.30), 52.0, 7]]
		for e in bands:
			var n: int = int(e[2])
			for k in n:
				var u: float = (float(k) + r.randf_range(0.15, 0.85)) / float(n) * 2.0 - 1.0
				var h: float = float(e[1]) * r.randf_range(0.55, 1.0) * (1.0 - 0.42 * u * u)
				_tongues.append([u * 226.0, 500.0 / float(n) * r.randf_range(1.0, 1.7), h, e[0], r.randf_range(0.0, TAU), r.randf_range(0.8, 1.25)])
		for k in (0 if near else 34):
			_sparks.append([r.randf(), r.randf_range(-190.0, 190.0), r.randf_range(0.12, 0.26), r.randf_range(0.9, 2.1), r.randf_range(0.0, TAU)])

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		for e in _tongues:
			_tongue(float(e[0]), float(e[1]), float(e[2]), e[3], float(e[4]), _t * float(e[5]))
		for s in _sparks:
			var u: float = fmod(float(s[0]) + _t * float(s[2]), 1.0)
			var at: Vector2 = Vector2(float(s[1]) + sin(_t * 1.6 + float(s[4])) * 14.0 * u, -40.0 - u * 220.0)
			draw_circle(at, float(s[3]), Color(1.0, 0.72 - u * 0.25, 0.36 - u * 0.2, 1.0 - u), true, -1.0, true)

	func _tongue(x: float, w: float, h: float, col: Color, ph: float, t: float) -> void:
		var pts: PackedVector2Array = PackedVector2Array()
		var cols: PackedColorArray = PackedColorArray()
		var tip: float = sin(t * 1.9 + ph) * w * 0.42
		var hh: float = h * (0.92 + 0.08 * sin(t * 2.6 + ph * 1.7))
		for side in [-1.0, 1.0]:
			for i in 11:
				var u: float = float(i) / 10.0 if side < 0.0 else 1.0 - float(i + 1) / 11.0
				var fat: float = w * 0.5 * pow(1.0 - u, 0.80) * (1.0 + 0.20 * sin(u * 5.2 + t * 2.4 + ph + side))
				pts.append(Vector2(x + side * fat + tip * u * u + sin(u * 4.0 + t * 1.4 + ph) * w * 0.10 * u, -hh * u))
				cols.append(Color(col.r, col.g * (1.0 - 0.45 * u), col.b * (1.0 - 0.6 * u), 0.96 * (1.0 - pow(u, 2.2))))
		draw_polygon(pts, cols)
