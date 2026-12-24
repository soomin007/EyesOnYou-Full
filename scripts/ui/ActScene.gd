class_name ActScene
extends UiBackdrop

# 막마다 한 장씩 있는 장소 그림. 막 카드와 브리핑, 기록 재진입의 층, 사망 화면이 함께 쓴다.
#   0 침투    담장 앞 골목. 가로등 하나
#   1 잠입    환풍기 뒤에서 새어 나오는 빛
#   2 핵심부  저장고를 꿰뚫는 빛기둥과 다리
#   3 추적    뒤에서 탐조등이 쫓아오는 갱도
#   4 대면    등 하나만 켜진 방과 건너편의 눈
# 3D 로 구운 그림(BakedSheet)이 있으면 그것을 얹고, 없으면 여기 있는 붓으로 그린다. 구도와 그늘은 같다.
# 볼거리는 모두 오른쪽 절반에 있고 왼쪽은 글이 앉도록 어둡게 비워 둔다. 색은 art_direction.md 1.4절을 따른다.

const LIGHT: Array = [Color(1.0, 0.72, 0.40), Color(0.86, 0.94, 0.87), Color(0.81, 0.85, 0.96), Color(0.95, 0.94, 0.90), Color(0.91, 0.925, 1.0)]

var act: int = 0
var people: bool = true                  # 인물을 세울지. 층 그림처럼 작게 쓸 때는 뺀다
var far: Node2D = Node2D.new()
var near: Node2D = Node2D.new()
var _shade: MeshInstance2D = null
var _baked: BakedSheet = null
var _t: float = 0.0

func _init(act_index: int, with_people: bool = true) -> void:
	super(51 + act_index)
	act = clampi(act_index, 0, 4)
	people = with_people
	root.add_child(far)
	root.add_child(near)

func _ready() -> void:
	super()
	_baked = BakedSheet.new("acts/act%d" % act, far, near, people)
	add_child(_baked)
	_baked.came.connect(_appear)
	_baked.lost.connect(func() -> void:
		_draw_old()
		_appear())
	if not _baked.open():
		_draw_old()
	elif _baked.waiting():
		root.modulate = Color(0.0, 0.0, 0.0)
	_shade = _curtain()

# 붓으로 그리는 예전 그림
func _draw_old() -> void:
	match act:
		0: _wall_street()
		1: _fan_room()
		2: _light_well()
		3: _tunnel()
		_: _face_off()

# 늦게 온 그림을 어둠 속에서 떠오르게 한다
func _appear() -> void:
	root.modulate = Color(0.0, 0.0, 0.0)
	create_tween().tween_property(root, "modulate", Color.WHITE, 0.4)

# 글이 앉을 왼쪽과 아래를 누르는 그늘. dim 이 켜고 끈다
func _curtain() -> MeshInstance2D:
	var p: MeshPainter = layer()
	UiBackdrop.shade(p, -20.0, -20.0, 460.0, 760.0, 0.93, 0.88)
	UiBackdrop.shade(p, 440.0, -20.0, 520.0, 760.0, 0.88, 0.0)
	var k: Color = UiKit.INK
	if _baked != null and _baked.laid:      # 구운 그림의 젖은 길은 붓으로 그린 것보다 밝아 도움말이 앉는 줄을 더 누른다
		p.rect_v(-20.0, 560.0, 1320.0, 96.0, Color(k.r, k.g, k.b, 0.0), Color(k.r, k.g, k.b, 0.84))
		p.rect_v(-20.0, 656.0, 1320.0, 84.0, Color(k.r, k.g, k.b, 0.84), Color(k.r, k.g, k.b, 0.92))
	else:
		p.rect_v(-20.0, 560.0, 1320.0, 180.0, Color(k.r, k.g, k.b, 0.0), Color(k.r, k.g, k.b, 0.92))
	var out: MeshInstance2D = p.commit(root, 0, "Shade")
	out.modulate.a = 0.0
	return out

# 아주 느린 흔들림. 숨을 쉬는 정도로만 둔다.
func _process(delta: float) -> void:
	_t += delta
	far.position.x = sin(_t * 0.21) * 3.0
	near.position.x = sin(_t * 0.21) * 9.0

# 글이 앉을 왼쪽과 아래를 어둡게 누른다.
func dim(on: bool, dur: float = 0.45) -> void:
	if _shade == null:
		return
	if dur <= 0.0:
		_shade.modulate.a = 1.0 if on else 0.0
		return
	create_tween().tween_property(_shade, "modulate:a", 1.0 if on else 0.0, dur)

func _stand(p: MeshPainter, at: Vector2, s: float, face_right: bool, cool: Color, warm: Color, eye: Color = TitleArt.EYE) -> void:
	if not people:
		return
	p.push(at, Vector2(-s if face_right else s, s))
	TitleArt.agent(p, cool, warm, eye)
	p.pop()

# ── 1막. 담장 앞 골목 ─────────────────────────────────────

func _wall_street() -> void:
	var lamp: Color = LIGHT[0]
	var p: MeshPainter = layer()
	p.sky(-40.0, -20.0, 1360.0, 660.0, [[0.0, Color(0.018, 0.028, 0.050)], [0.42, Color(0.044, 0.064, 0.096)], [0.74, Color(0.108, 0.136, 0.168)], [1.0, Color(0.20, 0.196, 0.190)]])
	SkyKit.stars(p, Rect2(0.0, 0.0, 1280.0, 250.0), 90, Color(0.80, 0.88, 1.0, 0.8), rng)
	p.begin_light()
	p.glow(Vector2(1020.0, 520.0), 760.0, 230.0, Color(0.78, 0.50, 0.26, 0.42), 1.6)
	p.end_light()
	SkyKit.clouds(p, Rect2(240.0, 90.0, 1100.0, 190.0), 7, Color(0.050, 0.072, 0.104, 0.6), Color(0.36, 0.38, 0.42, 0.14), rng)
	SkyKit.city(p, -40.0, 1330.0, 500.0, 40.0, 150.0, Color(0.090, 0.115, 0.144), Color(1.0, 0.80, 0.52, 0.55), rng, 0.14, 0.62)
	SkyKit.silo(p, Vector2(1046.0, 500.0), 1.02, Color(0.096, 0.124, 0.154), Color(1.0, 0.78, 0.48), rng)
	p.commit(far, 0, "Far")

	p = layer()
	BackdropProps.concrete_wall(p, -60.0, 392.0, 1400.0, 226.0, Color(0.094, 0.114, 0.136), rng)
	p.rect_v(-60.0, 380.0, 1400.0, 14.0, Color(0.168, 0.200, 0.232), Color(0.092, 0.112, 0.134))
	# 담 위의 철조망. 감긴 고리의 크기와 간격이 조금씩 다르다.
	var x: float = -50.0
	while x < 1330.0:
		var r: float = rng.randf_range(11.0, 15.0)
		p.ring(Vector2(x, 380.0 - r * 0.72), r - 1.1, r, Color(0.150, 0.180, 0.210), 18, 0.7)
		x += r * rng.randf_range(0.95, 1.25)
	p.rect(-60.0, 616.0, 1400.0, 5.0, Color(0.16, 0.18, 0.20))
	p.rect_v(-60.0, 620.0, 1400.0, 130.0, Color(0.072, 0.084, 0.098), Color(0.030, 0.037, 0.046))
	# 철문과 배관, 배전함
	BackdropProps.door_steel(p, 1046.0, 618.0, 86.0, 164.0, Color(0.150, 0.176, 0.204))
	BackdropProps.tube_v(p, 1218.0, 392.0, 226.0, 8.0, Color(0.130, 0.154, 0.180))
	BackdropProps.tube_h(p, 1218.0, 452.0, 140.0, 6.0, Color(0.120, 0.142, 0.166))
	p.box(700.0, 500.0, 54.0, 74.0, Color(0.128, 0.152, 0.178), 6.0)
	p.rect(708.0, 514.0, 38.0, 3.0, Color(0.075, 0.090, 0.108))
	BackdropProps.tube_v(p, 727.0, 574.0, 44.0, 4.0, Color(0.115, 0.136, 0.158))
	BackdropProps.weeds(p, 820.0, 620.0, 150.0, 15.0, Color(0.060, 0.076, 0.080), rng)
	BackdropProps.weeds(p, 1160.0, 620.0, 120.0, 20.0, Color(0.060, 0.076, 0.080), rng)
	# 가로등이 담에 번진 빛
	p.begin_light()
	p.glow(Vector2(972.0, 470.0), 300.0, 210.0, Color(lamp.r, lamp.g, lamp.b, 0.40), 1.7)
	p.glow(Vector2(972.0, 640.0), 330.0, 44.0, Color(lamp.r, lamp.g, lamp.b, 0.34), 1.4)
	p.end_light()
	BackdropProps.street_lamp(p, 884.0, 628.0, 356.0, 1.0, lamp, Color(0.120, 0.142, 0.166), 1.15)
	BackdropProps.wet_glint(p, 960.0, 648.0, 200.0, lamp, 1.0)
	BackdropProps.wet_glint(p, 1080.0, 676.0, 130.0, lamp, 0.55)
	_stand(p, Vector2(808.0, 662.0), 2.05, true, Color(1.0, 0.74, 0.44, 0.95), Color(0.40, 0.52, 0.68, 0.75))
	p.commit(near, 0, "Street")

# ── 2막. 환기실 ───────────────────────────────────────────

func _fan_room() -> void:
	var lamp: Color = LIGHT[1]
	var c: Vector2 = Vector2(968.0, 326.0)
	var p: MeshPainter = layer()
	p.rect_v(-60.0, -20.0, 1400.0, 760.0, Color(0.050, 0.068, 0.061), Color(0.022, 0.031, 0.028))
	BackdropProps.panel_wall(p, -60.0, 40.0, 1400.0, 540.0, Color(0.074, 0.096, 0.087), rng, 3)
	p.begin_light()
	p.glow(c, 420.0, 380.0, Color(lamp.r, lamp.g, lamp.b, 0.26), 1.9)
	p.end_light()
	p.commit(far, 0, "Wall")

	p = layer()
	# 환풍기 뒤의 밝은 바깥. 날개가 그 앞에서 천천히 돈다.
	MachineProps.big_fan(p, c, 204.0, Color(0.120, 0.146, 0.136), 0.32, Color(0.60, 0.69, 0.63))
	p.begin_light()
	p.glow(c, 230.0, 220.0, Color(lamp.r, lamp.g, lamp.b, 0.34), 1.3)
	for k in 5:
		var a: float = PI * (0.56 + 0.075 * k)
		p.shaft(c + Vector2.from_angle(a) * 70.0, a, 560.0 - k * 34.0, 34.0, 96.0, Color(lamp.r, lamp.g, lamp.b, 0.13 - 0.012 * k), 1.8, 1.1)
	p.end_light()
	BackdropProps.duct_h(p, -60.0, 28.0, 1400.0, 76.0, Color(0.112, 0.138, 0.128), 150.0)
	BackdropProps.cable_tray(p, -60.0, 124.0, 1400.0, Color(0.098, 0.120, 0.112), rng, 4)
	BackdropProps.tube_v(p, 1222.0, 104.0, 520.0, 20.0, Color(0.116, 0.142, 0.132))
	BackdropProps.flange_v(p, 1222.0, 236.0, 20.0, Color(0.135, 0.162, 0.150))
	BackdropProps.flange_v(p, 1222.0, 470.0, 20.0, Color(0.135, 0.162, 0.150))
	BackdropProps.valve(p, 1176.0, 420.0, 22.0, Color(0.36, 0.20, 0.13))
	# 발판 아래의 기계실
	p.rect_v(-60.0, 588.0, 1400.0, 160.0, Color(0.018, 0.025, 0.022), Color(0.010, 0.014, 0.013))
	BackdropProps.tube_h(p, -60.0, 676.0, 1400.0, 18.0, Color(0.062, 0.078, 0.071))
	MachineProps.catwalk(p, 520.0, 584.0, 840.0, Color(0.150, 0.180, 0.168), 0.0, true)
	p.begin_light()
	p.glow(Vector2(860.0, 586.0), 330.0, 12.0, Color(lamp.r, lamp.g, lamp.b, 0.40), 1.3)
	p.end_light()
	_stand(p, Vector2(846.0, 584.0), 2.0, true, Color(0.88, 0.98, 0.90, 1.0), Color(0.36, 0.45, 0.41, 0.8))
	p.commit(near, 0, "Room")

# ── 3막. 저장고 빛기둥 ────────────────────────────────────

func _light_well() -> void:
	var lamp: Color = LIGHT[2]
	var cx: float = 1010.0
	var p: MeshPainter = layer()
	p.rect_v(-60.0, -20.0, 1400.0, 760.0, Color(0.040, 0.054, 0.094), Color(0.018, 0.024, 0.044))
	# 곡면을 따라 놓인 서버 층. 기둥에서 멀수록 어둡다.
	for lv in 4:
		var by: float = 172.0 + lv * 176.0
		var x: float = -70.0 - rng.randf_range(0.0, 40.0)
		while x < 1300.0:
			var bay: int = rng.randi_range(2, 5)
			for k in bay:
				if absf(x + 32.0 - cx) >= 118.0:
					var near_k: float = clampf(1.0 - absf(x + 32.0 - cx) / 620.0, 0.0, 1.0)
					var tone: Color = Color(0.026, 0.035, 0.060).lerp(Color(0.128, 0.156, 0.224), near_k * near_k)
					BackdropProps.server_rack(p, x, by, 64.0, 138.0, tone, [Color(0.74, 0.80, 0.94)], rng, 0.18 + near_k * 0.66)
				x += 67.0
			x += rng.randf_range(26.0, 78.0)
		BackdropProps.beam_h(p, -60.0, by, 1400.0, 15.0, Color(0.090, 0.112, 0.166))
	p.commit(far, 0, "Racks")

	p = layer()
	p.begin_light()
	p.glow(Vector2(cx, 350.0), 420.0, 560.0, Color(lamp.r * 0.62, lamp.g * 0.70, lamp.b, 0.42), 1.8)
	p.end_light()
	var edge: Color = Color(0.105, 0.130, 0.196)
	p.rect_h(cx - 78.0, -20.0, 40.0, 760.0, edge.darkened(0.35), Color(0.42, 0.48, 0.66))
	p.rect_h(cx - 38.0, -20.0, 38.0, 760.0, Color(0.42, 0.48, 0.66), Color(0.86, 0.90, 1.0))
	p.rect_h(cx, -20.0, 38.0, 760.0, Color(0.86, 0.90, 1.0), Color(0.42, 0.48, 0.66))
	p.rect_h(cx + 38.0, -20.0, 40.0, 760.0, Color(0.42, 0.48, 0.66), edge.darkened(0.35))
	for e in [[58.0, 26.0], [250.0, 16.0], [426.0, 26.0], [656.0, 18.0]]:
		p.box(cx - 92.0, float(e[0]), 184.0, float(e[1]), Color(0.120, 0.146, 0.214), 7.0)
	for sx in [-1.0, 1.0]:
		p.rect_v(cx + sx * 84.0 - 5.0, -20.0, 10.0, 760.0, Color(0.112, 0.136, 0.200), Color(0.074, 0.092, 0.140))
	# 기둥을 가로지르는 다리
	BackdropProps.truss_h(p, 430.0, 560.0, 920.0, 40.0, 58.0, 4.0, Color(0.112, 0.136, 0.198))
	MachineProps.catwalk(p, 430.0, 552.0, 920.0, Color(0.160, 0.192, 0.274), 0.0, true)
	p.begin_light()
	p.glow(Vector2(cx, 552.0), 330.0, 13.0, Color(lamp.r, lamp.g, lamp.b, 0.55), 1.3)
	p.end_light()
	_stand(p, Vector2(850.0, 552.0), 1.42, true, Color(0.84, 0.90, 1.0, 1.0), Color(0.34, 0.42, 0.60, 0.8))
	p.commit(near, 0, "Well")

# ── 4막. 갱도 ─────────────────────────────────────────────

func _arch(c: Vector2, s: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	pts.append(c + Vector2(-560.0, 330.0) * s)
	pts.append(c + Vector2(-560.0, -60.0) * s)
	for k in range(1, 56):
		var a: float = PI + PI * float(k) / 56.0
		pts.append(c + Vector2(cos(a) * 560.0, -60.0 + sin(a) * 400.0) * s)
	pts.append(c + Vector2(560.0, -60.0) * s)
	pts.append(c + Vector2(560.0, 330.0) * s)
	return pts

func _tunnel() -> void:
	var lamp: Color = LIGHT[3]
	var c: Vector2 = Vector2(956.0, 430.0)
	var p: MeshPainter = layer()
	p.rect(-60.0, -20.0, 1400.0, 760.0, Color(0.020, 0.020, 0.022))
	var sizes: Array = [1.55, 1.12, 0.82, 0.60, 0.44, 0.33, 0.25, 0.19]
	for k in sizes.size():
		var t: float = float(k) / float(sizes.size() - 1)
		var tone: Color = Color(0.044, 0.045, 0.048).lerp(Color(0.50, 0.49, 0.46), t * t)
		p.poly_v(_arch(c, float(sizes[k])), c.y - 460.0 * float(sizes[k]), tone.lightened(0.02), c.y + 330.0 * float(sizes[k]), tone.darkened(0.30), 1.0)
	p.commit(far, 0, "Bore")

	p = layer()
	# 바닥. 빛이 온 자리에서 이쪽으로 길게 번진다.
	p.poly_v(PackedVector2Array([c + Vector2(-106.0, 63.0), c + Vector2(106.0, 63.0), Vector2(1700.0, 760.0), Vector2(180.0, 760.0)]), c.y + 63.0, Color(0.46, 0.45, 0.42), 740.0, Color(0.040, 0.041, 0.043), 0.0)
	for e in [[-0.52, 3.0], [0.52, 3.0]]:
		var sx: float = float(e[0])
		p.poly_v(PackedVector2Array([c + Vector2(sx * 106.0 - 1.4, 63.0), c + Vector2(sx * 106.0 + 1.4, 63.0), c + Vector2(sx * 760.0 + 11.0, 330.0), c + Vector2(sx * 760.0 - 11.0, 330.0)]), c.y + 63.0, Color(0.70, 0.69, 0.65), 740.0, Color(0.085, 0.087, 0.092), 0.6)
	for k in 9:
		var d: float = pow(float(k + 1) / 9.0, 2.1)
		var yy: float = c.y + 63.0 + d * 258.0
		var hw: float = lerpf(66.0, 470.0, d)
		p.rect(c.x - hw, yy, hw * 2.0, 1.2 + d * 9.0, Color(0.030, 0.030, 0.032, 0.72))
	# 갈비뼈처럼 서는 버팀쇠
	for k in 7:
		var s: float = [1.36, 0.98, 0.71, 0.52, 0.385, 0.29, 0.22][k]
		var t: float = float(k) / 6.0
		var a: PackedVector2Array = _arch(c, s)
		UiInk.stroke(p, a, 26.0 * s, Color(0.030, 0.031, 0.034).lerp(Color(0.20, 0.196, 0.184), t * t), 0.0, 1.0)
		UiInk.stroke(p, _arch(c, s * 0.985), 2.2 * s + 0.5, Color(0.10, 0.10, 0.104).lerp(Color(0.80, 0.78, 0.73), t), 0.0, 0.8)
	# 뒤쫓는 탐조등
	p.begin_light()
	p.glow(c + Vector2(0.0, -4.0), 470.0, 400.0, Color(lamp.r, lamp.g, lamp.b, 0.50), 2.3)
	p.glow(c + Vector2(0.0, 20.0), 150.0, 130.0, Color(lamp.r, lamp.g, lamp.b, 0.80), 1.4)
	for a2 in [0.16, 0.74, 1.10, 2.10, 2.62, 3.02]:
		p.shaft(c, float(a2), 620.0, 18.0, 130.0, Color(lamp.r, lamp.g, lamp.b, 0.10), 1.8, 1.3)
	p.end_light()
	p.disc(c + Vector2(-40.0, 14.0), 22.0, Color(1.0, 0.995, 0.97))
	p.disc(c + Vector2(40.0, 14.0), 22.0, Color(1.0, 0.995, 0.97))
	# 이쪽으로 달려오는 그림자
	p.poly_v(PackedVector2Array([Vector2(934.0, 640.0), Vector2(990.0, 640.0), Vector2(1100.0, 760.0), Vector2(800.0, 760.0)]), 640.0, Color(0.0, 0.0, 0.0, 0.86), 760.0, Color(0.0, 0.0, 0.0, 0.30), 6.0)
	_stand(p, Vector2(962.0, 646.0), 2.15, false, Color(1.0, 0.99, 0.94, 1.0), Color(1.0, 0.99, 0.94, 1.0))
	p.commit(near, 0, "Rail")

# ── 5막. 마주 선 방 ───────────────────────────────────────

func _face_off() -> void:
	var lamp: Color = LIGHT[4]
	var p: MeshPainter = layer()
	p.rect_v(-60.0, -20.0, 1400.0, 640.0, Color(0.016, 0.017, 0.024), Color(0.034, 0.036, 0.050))
	BackdropProps.panel_wall(p, -60.0, 120.0, 1400.0, 480.0, Color(0.044, 0.047, 0.064), rng, 2)
	p.rect_v(-60.0, 600.0, 1400.0, 150.0, Color(0.062, 0.066, 0.086), Color(0.014, 0.015, 0.021))
	p.rect(-60.0, 599.0, 1400.0, 2.0, Color(0.12, 0.126, 0.158))
	p.commit(far, 0, "Hall")

	p = layer()
	BackdropProps.pendant_lamp(p, 792.0, -20.0, 200.0, lamp, Color(0.110, 0.116, 0.146), 624.0, 1.15, 360.0)
	_stand(p, Vector2(792.0, 636.0), 2.1, true, Color(0.92, 0.94, 1.0, 1.0), Color(0.44, 0.47, 0.60, 0.9))
	# 건너편 등은 꺼져 있고, 그 아래 선 사람은 눈빛과 윤곽만 보인다.
	p.rect(1147.0, -20.0, 2.0, 200.0, Color(0.075, 0.079, 0.100))
	p.poly_v(PackedVector2Array([Vector2(1140.0, 176.0), Vector2(1156.0, 176.0), Vector2(1172.0, 192.0), Vector2(1124.0, 192.0)]), 176.0, Color(0.105, 0.110, 0.138), 192.0, Color(0.050, 0.053, 0.068), 0.8)
	p.oval(Vector2(1148.0, 193.0), 22.0, 4.0, Color(0.036, 0.038, 0.050))
	if people:
		_stand(p, Vector2(1148.0, 640.0), 2.1, false, Color(0.30, 0.31, 0.40, 0.85), Color(0.25, 0.23, 0.36, 0.8), Color(0.62, 0.34, 1.0))
		var eye: Vector2 = Vector2(1133.0, 640.0 - 93.4 * 2.1)
		p.oval(eye, 9.0, 11.0, Color(0.030, 0.026, 0.044))
		p.begin_light()
		p.glow(eye, 44.0, 34.0, Color(0.52, 0.28, 0.92, 0.50), 1.9)
		p.glow(eye, 11.0, 6.0, Color(0.74, 0.46, 1.0, 0.95), 1.1)
		p.end_light()
	p.commit(near, 0, "Lamps")
