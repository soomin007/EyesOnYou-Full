class_name EndingArt
extends UiBackdrop

# 결말마다 한 장씩 있는 그림. 처리(반출, 파기, 은닉, 잔류)가 장소를 정하고 신뢰가 그 장면의 온도를 정한다.
#   extract  새벽 도로의 인계. 전조등 앞에 멈춰 섬 / 떠나는 차와 홀로 남은 요원
#   destroy  담장 뒤 드럼통의 불 / 꺼진 재와 연기
#   conceal  새벽으로 난 길 / 불 하나 켜진 정류장
#   leave    불 켜진 복도로 문이 열린 방에 남은 드라이브 / 닫힌 방에 남은 드라이브. 요원은 이미 떠났다
#   truth    올이 끊어진 거대한 장막, 곧 VEIL 앞에 선 요원
# 글은 왼쪽 위와 아래쪽에 앉는다. 볼거리는 가운데와 오른쪽, 발밑은 y 490 언저리에 둔다.
#
# 3D 로 지어 구운 그림(BakedSheet, 굽는 도구는 tools/bake/story.py)을 얹는다. 그것이 없거나 스위치(TexLook)가 꺼져 있으면
# 아래의 붓 그림을 그린다. 구도와 그늘과 층의 흔들림은 같다.

const G: float = 490.0
const CYAN: Color = Color(0.36, 0.90, 1.0)

var ending: String = ""
var far: Node2D = Node2D.new()
var near: Node2D = Node2D.new()
var _shade: MeshInstance2D = null
var _baked: BakedSheet = null
var _t: float = 0.0

func _init(ending_id: String) -> void:
	super(90 + absi(ending_id.hash()) % 60)
	ending = ending_id
	root.add_child(far)
	root.add_child(near)

# 드라이브의 처리를 고르면 이어질 수 있는 결말 셋을 미리 받아 둔다. 탈출하러 가는 길에 부른다(웹).
static func ahead(disposal: String) -> void:
	BakedSheet.ahead(["story/end_%s_hi" % disposal, "story/end_%s_lo" % disposal, "story/end_truth"])

func _ready() -> void:
	super()
	if ending == EndingResolver.ENDING_SWAP:
		_taken_face()
		_curtain()
		return
	_baked = BakedSheet.new("story/end_" + ending, far, near)
	add_child(_baked)
	_baked.came.connect(_appear)
	_baked.lost.connect(func() -> void:
		_draw_old()
		_appear())
	if not _baked.open():
		_draw_old()
	elif _baked.waiting():
		root.modulate = Color(0.0, 0.0, 0.0)
	_curtain()

# 늦게 온 그림을 어둠 속에서 떠오르게 한다
func _appear() -> void:
	root.modulate = Color(0.0, 0.0, 0.0)
	create_tween().tween_property(root, "modulate", Color.WHITE, 0.4)

# 이야기가 나아간 만큼 그림도 나아간다(Ending 의 art). 잔류의 두 장면이 쓴다. 무엇이 켜지고 꺼지는지는 그림의 자리표에 적혀 있다(BakedSheet 의 on, 굽는 도구는 story.py).
var _at: float = 0.0
var _going: Tween = null
func go(p: float, secs: float = 1.2) -> void:
	if _baked == null or is_equal_approx(p, _at):
		return
	if _going != null:
		_going.kill()
	_going = create_tween()
	_going.tween_method(func(v: float) -> void:
		_at = v
		_baked.to(v), _at, p, secs)

# 해가 바뀐다. 그림이 잠깐 어두워졌다가 같은 자리가 다시 밝아진다.
func dip() -> void:
	var tw: Tween = create_tween()
	tw.tween_property(root, "modulate", Color.BLACK, 0.8)
	tw.tween_interval(0.5)
	tw.tween_property(root, "modulate", Color.WHITE, 1.2)

# 옛 VEIL 이 자리를 차지했다. 얼굴은 VEIL 의 것이고 빛깔만 다르다.
func _taken_face() -> void:
	var p: MeshPainter = layer()
	p.rect_v(-40.0, -20.0, 1360.0, 760.0, Color(0.050, 0.030, 0.085), Color(0.014, 0.010, 0.026))
	p.commit(far, 0, "Back")
	var look := VeilFace.bust(500.0)
	look.pose = Vector2.ZERO
	look.take()
	look.size = Vector2(500.0, 500.0)
	look.position = Vector2(500.0, -20.0)
	near.add_child(look)

# 붓으로 그리는 예전 그림
func _draw_old() -> void:
	match ending:
		"extract_hi": _road(true)
		"extract_lo": _road(false)
		"destroy_hi": _ashes(true)
		"destroy_lo": _ashes(false)
		"conceal_hi": _way_out()
		"conceal_lo": _bus_stop()
		"leave_hi": _vault(true)
		"leave_lo": _vault(false)
		_: _the_veil()

# 글이 앉을 왼쪽 위와 아래를 누르는 그늘
func _curtain() -> void:
	var p: MeshPainter = layer()
	var k: Color = UiKit.INK
	p.rect_v(-20.0, 440.0, 1320.0, 110.0, Color(k.r, k.g, k.b, 0.0), Color(k.r, k.g, k.b, 0.90))
	p.rect(-20.0, 550.0, 1320.0, 190.0, Color(k.r, k.g, k.b, 0.90))
	# 제목이 앉는 왼쪽 위
	p.quad(Vector2(-20.0, -20.0), Vector2(520.0, -20.0), Vector2(-20.0, 330.0), Vector2(-20.0, 330.0), Color(k.r, k.g, k.b, 0.90), Color(k.r, k.g, k.b, 0.0), Color(k.r, k.g, k.b, 0.0), Color(k.r, k.g, k.b, 0.0))
	_shade = p.commit(root, 0, "Shade")

func _process(delta: float) -> void:
	_t += delta
	far.position.x = sin(_t * 0.17) * 4.0
	near.position.x = sin(_t * 0.17) * 11.0

# 드라이브. 손에 쥘 만한 납작한 쇠 카트리지이고, 가운데의 좁고 긴 틈에서 빛이 샌다.
func _drive(p: MeshPainter, at: Vector2, s: float, power: float = 1.0, kind: int = MeshPainter.STEADY) -> void:
	p.begin_light(kind, 0.4)
	p.glow(at, 74.0 * s, 58.0 * s, Color(CYAN.r, CYAN.g, CYAN.b, 0.46 * power), 1.9)
	p.end_light()
	p.box(at.x - 11.5 * s, at.y - 7.0 * s, 23.0 * s, 14.0 * s, Color(0.052, 0.058, 0.070), 1.2 * s)
	p.box(at.x - 10.2 * s, at.y - 5.9 * s, 20.4 * s, 10.6 * s, Color(0.215, 0.232, 0.258), 0.8 * s)
	p.rect(at.x - 7.4 * s, at.y - 1.5 * s, 14.8 * s, 2.2 * s, CYAN.lerp(Color(0.10, 0.20, 0.24), 1.0 - power))
	p.rect(at.x - 6.4 * s, at.y + 5.5 * s, 9.6 * s, 1.1 * s, Color(0.42, 0.33, 0.17))

func _agent_back(p: MeshPainter, at: Vector2, s: float, rim: Color, face_right: bool = false) -> void:
	p.push(at, Vector2(-s if face_right else s, s))
	TitleArt.agent(p, rim, Color(rim.r, rim.g, rim.b, rim.a * 0.7))
	p.pop()

# 들판 너머의 산등성이. 봉우리 높이와 간격을 저마다 다르게 준다.
func _ridge(p: MeshPainter, base: float, h: float, col: Color, lit: Color, seed_v: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var pts: PackedVector2Array = PackedVector2Array([Vector2(-60.0, base + 4.0)])
	var x: float = -60.0
	while x < 1340.0:
		pts.append(Vector2(x, base - h * r.randf_range(0.25, 1.0)))
		x += r.randf_range(70.0, 190.0)
	pts.append(Vector2(1340.0, base + 4.0))
	p.poly_v(pts, base - h, lit, base, col, 1.0)

# ── 반출. 새벽 도로의 인계 ────────────────────────────────

func _road(warm: bool) -> void:
	var p: MeshPainter = layer()
	p.sky(-60.0, -20.0, 1400.0, 470.0, [[0.0, Color(0.020, 0.030, 0.054)], [0.45, Color(0.050, 0.072, 0.108)], [0.80, Color(0.150, 0.172, 0.204)], [1.0, Color(0.36, 0.31, 0.29) if warm else Color(0.20, 0.215, 0.235)]])
	SkyKit.stars(p, Rect2(0.0, 0.0, 1280.0, 210.0), 70, Color(0.82, 0.89, 1.0, 0.7), rng)
	SkyKit.clouds(p, Rect2(300.0, 90.0, 1040.0, 200.0), 8, Color(0.050, 0.068, 0.096, 0.65), Color(0.58, 0.44, 0.36, 0.20) if warm else Color(0.34, 0.37, 0.41, 0.14), rng)
	p.begin_light()
	p.glow(Vector2(1010.0, 440.0), 620.0, 130.0, Color(0.95, 0.62, 0.38, 0.34) if warm else Color(0.52, 0.60, 0.70, 0.20), 1.7)
	p.end_light()
	SkyKit.city(p, 560.0, 1330.0, 446.0, 14.0, 74.0, Color(0.105, 0.120, 0.142), Color(1.0, 0.82, 0.56, 0.6), rng, 0.12, 0.42)
	SkyKit.silo(p, Vector2(330.0, 446.0), 0.44, Color(0.090, 0.112, 0.138), Color(1.0, 0.78, 0.48), rng)
	p.commit(far, 0, "Sky")

	p = layer()
	p.rect_v(-60.0, 444.0, 1400.0, 40.0, Color(0.058, 0.068, 0.076), Color(0.040, 0.048, 0.055))
	BackdropProps.weeds(p, -40.0, 452.0, 520.0, 13.0, Color(0.040, 0.050, 0.054), rng)
	BackdropProps.weeds(p, 900.0, 452.0, 420.0, 11.0, Color(0.040, 0.050, 0.054), rng)
	p.rect_v(-60.0, 466.0, 1400.0, 290.0, Color(0.088, 0.097, 0.110), Color(0.026, 0.031, 0.038))
	p.rect(-60.0, 465.0, 1400.0, 2.0, Color(0.20, 0.21, 0.225))
	# 젖은 노면의 옅은 결
	for k in 9:
		var lx: float = rng.randf_range(80.0, 1180.0)
		p.oval(Vector2(lx, rng.randf_range(478.0, 540.0)), rng.randf_range(50.0, 130.0), 1.4, Color(0.17, 0.185, 0.205, 0.5))
	# 가드레일. 도로를 따라 끊긴 자리가 있다.
	for e in [[-40.0, 392.0], [470.0, 250.0], [1090.0, 260.0]]:
		p.rect_v(float(e[0]), 438.0, float(e[1]), 9.0, Color(0.235, 0.255, 0.275), Color(0.105, 0.118, 0.132))
		var gx: float = float(e[0]) + 18.0
		while gx < float(e[0]) + float(e[1]) - 6.0:
			p.rect(gx, 440.0, 4.0, 26.0, Color(0.090, 0.102, 0.116))
			gx += 61.0
	var beam: Color = Color(1.0, 0.93, 0.80)
	if warm:
		p.push(Vector2(842.0, G + 4.0), Vector2(1.34, 1.34))
		MachineProps.vehicle(p, 0.0, 0.0, 1, Color(0.098, 0.115, 0.136), -1.0, beam)
		p.pop()
		p.begin_light()
		p.glow(Vector2(640.0, G + 4.0), 330.0, 15.0, Color(beam.r, beam.g, beam.b, 0.42), 1.4)
		p.end_light()
		# 차 앞에서 기다리는 의뢰인. 긴 외투에 얼굴은 역광으로 가려진다.
		_client(p, Vector2(808.0, G + 2.0), 1.56, beam)
		SkillArt.figure(p, "carry", Vector2(560.0, G + 4.0), 1.58, Color(1.0, 0.92, 0.78))
		_drive(p, Vector2(560.0 + 31.0 * 1.58, G + 4.0 - 62.0 * 1.58), 1.0)
	else:
		p.push(Vector2(1010.0, G - 8.0), Vector2(0.86, 0.86))
		MachineProps.vehicle(p, 0.0, 0.0, 1, Color(0.082, 0.096, 0.114), 1.0, beam)
		p.pop()
		p.begin_light()
		p.glow(Vector2(1012.0, G - 42.0), 74.0, 48.0, Color(1.0, 0.20, 0.13, 0.55), 1.6)
		p.glow(Vector2(964.0, G - 4.0), 130.0, 9.0, Color(1.0, 0.24, 0.16, 0.40), 1.3)
		p.end_light()
		# 바퀴 자국 둘과 그 끝에 선 요원
		p.rect_h(620.0, G + 3.0, 390.0, 2.4, Color(0.030, 0.034, 0.040, 0.0), Color(0.030, 0.034, 0.040, 0.9))
		p.rect_h(660.0, G + 14.0, 380.0, 2.8, Color(0.030, 0.034, 0.040, 0.0), Color(0.030, 0.034, 0.040, 0.9))
		SkillArt.figure(p, "stand", Vector2(560.0, G + 6.0), 1.62, Color(0.55, 0.62, 0.70))
	p.commit(near, 0, "Road")

func _client(p: MeshPainter, at: Vector2, s: float, light: Color) -> void:
	p.glow(at, 34.0 * s, 4.0 * s, Color(0, 0, 0, 0.8), 1.2)
	p.push(at, Vector2(-s, s))
	var coat: Array = [[-9, -80], [-14, -72], [-15, -46], [-18, -13], [-6, -10], [3, -11], [15, -14], [13, -44], [13, -71], [8, -80]]
	for pass_k in 2:
		var o: Vector2 = Vector2(-1.6, -1.0) if pass_k == 0 else Vector2.ZERO
		var col: Color = Color(light.r, light.g, light.b, 0.80) if pass_k == 0 else Color(0.024, 0.028, 0.036)
		var pts: PackedVector2Array = PackedVector2Array()
		for e in coat:
			pts.append(Vector2(float(e[0]), float(e[1])) + o)
		p.poly(UiInk.curve(pts), col, 0.6)
		p.oval(Vector2(0.0, -89.0) + o, 7.6, 9.6, col)
		for fx in [-7.0, 5.0]:
			p.rect(fx + o.x, -14.0 + o.y, 6.0, 14.0, col)
	p.pop()

# ── 파기. 담장 뒤의 불 ────────────────────────────────────

func _ashes(warm: bool) -> void:
	var fire: Color = Color(1.0, 0.56, 0.22)
	var at: Vector2 = Vector2(760.0, G + 2.0)
	var p: MeshPainter = layer()
	p.sky(-60.0, -20.0, 1400.0, 330.0, [[0.0, Color(0.016, 0.022, 0.034)], [1.0, Color(0.060, 0.070, 0.086) if warm else Color(0.130, 0.142, 0.158)]])
	if not warm:
		SkyKit.clouds(p, Rect2(80.0, 40.0, 1200.0, 150.0), 8, Color(0.080, 0.090, 0.104, 0.6), Color(0.40, 0.42, 0.45, 0.16), rng)
	SkyKit.silo(p, Vector2(1080.0, 330.0), 0.72, Color(0.050, 0.060, 0.074) if warm else Color(0.092, 0.102, 0.116), Color(1.0, 0.78, 0.48), rng)
	p.commit(far, 0, "Sky")

	p = layer()
	BackdropProps.concrete_wall(p, -60.0, 262.0, 1400.0, 206.0, Color(0.112, 0.114, 0.120) if warm else Color(0.140, 0.146, 0.156), rng)
	p.rect_v(-60.0, 252.0, 1400.0, 12.0, Color(0.160, 0.164, 0.172), Color(0.092, 0.095, 0.102))
	p.rect_v(-60.0, 466.0, 1400.0, 290.0, Color(0.066, 0.068, 0.074), Color(0.022, 0.024, 0.028))
	p.rect(-60.0, 465.0, 1400.0, 2.0, Color(0.150, 0.152, 0.160))
	BackdropProps.shutter(p, 1006.0, 468.0, 168.0, 158.0, Color(0.128, 0.132, 0.142))
	BackdropProps.crate(p, 420.0, 470.0, 74.0, 52.0, Color(0.104, 0.102, 0.098))
	BackdropProps.crate(p, 446.0, 418.0, 46.0, 36.0, Color(0.116, 0.112, 0.106))
	BackdropProps.tube_v(p, 902.0, 262.0, 206.0, 7.0, Color(0.120, 0.124, 0.132))
	BackdropProps.weeds(p, 120.0, 470.0, 210.0, 16.0, Color(0.052, 0.058, 0.056), rng)
	if warm:
		p.begin_light()
		p.glow(at + Vector2(0.0, -110.0), 430.0, 300.0, Color(fire.r, fire.g, fire.b, 0.46), 1.8)
		p.glow(at + Vector2(0.0, 6.0), 350.0, 26.0, Color(fire.r, fire.g, fire.b, 0.55), 1.4)
		p.end_light()
	p.commit(near, 0, "Yard")

	if warm:
		var f := Flames.new()
		f.position = at + Vector2(0.0, -80.0)
		near.add_child(f)
	p = layer()
	BackdropProps.barrel(p, at.x - 28.0, at.y, Color(0.150, 0.118, 0.096) if warm else Color(0.118, 0.120, 0.126), 1.9)
	if warm:
		# 드럼통 옆구리의 바람구멍으로 비치는 불
		for e in [[-15.0, -46.0], [-2.0, -50.0], [11.0, -45.0], [-8.0, -28.0], [6.0, -27.0]]:
			p.oval(at + Vector2(float(e[0]), float(e[1])), 3.6, 4.6, Color(1.0, 0.72, 0.34))
		_drive(p, at + Vector2(3.0, -92.0), 0.62, 0.95)
		SkillArt.figure(p, "stand", Vector2(606.0, G + 6.0), 1.62, Color(1.0, 0.66, 0.34))
	else:
		p.begin_light()
		p.glow(at + Vector2(0.0, -76.0), 40.0, 13.0, Color(1.0, 0.36, 0.14, 0.60), 1.5)
		p.end_light()
		for e in [[-10.0, -78.0, 3.0], [4.0, -80.0, 2.2], [13.0, -77.0, 2.6]]:
			p.oval(at + Vector2(float(e[0]), float(e[1])), float(e[2]), float(e[2]) * 0.7, Color(1.0, 0.42, 0.18))
		for k in 5:
			p.wisp(at + Vector2(6.0 + k * 13.0, -130.0 - k * 58.0), 34.0 + k * 21.0, 56.0 + k * 16.0, Color(0.52, 0.55, 0.60, 0.30 - k * 0.035), k * 0.23)
		_agent_back(p, Vector2(1090.0, G - 8.0), 1.36, Color(0.58, 0.63, 0.70, 0.8), true)
	p.commit(near, 0, "Drum")

# ── 은닉. 새벽으로 난 길 ──────────────────────────────────

func _way_out() -> void:
	var v: Vector2 = Vector2(850.0, 398.0)
	var p: MeshPainter = layer()
	p.sky(-60.0, -20.0, 1400.0, 430.0, [[0.0, Color(0.014, 0.022, 0.048)], [0.40, Color(0.034, 0.056, 0.100)], [0.74, Color(0.110, 0.150, 0.205)], [0.93, Color(0.36, 0.38, 0.40)], [1.0, Color(0.66, 0.55, 0.44)]])
	SkyKit.stars(p, Rect2(0.0, 0.0, 1280.0, 280.0), 210, Color(0.86, 0.92, 1.0, 0.95), rng)
	p.begin_light()
	p.glow(v, 640.0, 120.0, Color(1.0, 0.74, 0.46, 0.55), 1.8)
	p.glow(v, 220.0, 46.0, Color(1.0, 0.88, 0.68, 0.55), 1.5)
	p.end_light()
	SkyKit.clouds(p, Rect2(420.0, 250.0, 900.0, 90.0), 6, Color(0.100, 0.124, 0.160, 0.5), Color(1.0, 0.72, 0.48, 0.30), rng)
	_ridge(p, 408.0, 74.0, Color(0.150, 0.172, 0.205), Color(0.120, 0.145, 0.182), 4)
	_ridge(p, 412.0, 38.0, Color(0.088, 0.104, 0.128), Color(0.078, 0.096, 0.122), 9)
	p.commit(far, 0, "Dawn")

	p = layer()
	p.rect_v(-60.0, 408.0, 1400.0, 340.0, Color(0.072, 0.082, 0.092), Color(0.018, 0.022, 0.028))
	# 지평선까지 곧게 뻗은 길
	p.poly_v(PackedVector2Array([v + Vector2(-5.0, 10.0), v + Vector2(5.0, 10.0), Vector2(1210.0, 760.0), Vector2(300.0, 760.0)]), 408.0, Color(0.47, 0.41, 0.35), 620.0, Color(0.060, 0.066, 0.076), 1.0)
	for k in 9:
		var d0: float = pow(float(k) / 9.0, 2.4)
		var d1: float = pow((float(k) + 0.46) / 9.0, 2.4)
		var y0: float = lerpf(410.0, 700.0, d0)
		var y1: float = lerpf(410.0, 700.0, d1)
		var x0: float = lerpf(v.x, 760.0, d0)
		var x1: float = lerpf(v.x, 760.0, d1)
		p.poly(PackedVector2Array([Vector2(x0 - 0.5 - d0 * 7.0, y0), Vector2(x0 + 0.5 + d0 * 7.0, y0), Vector2(x1 + 0.5 + d1 * 7.0, y1), Vector2(x1 - 0.5 - d1 * 7.0, y1)]), Color(0.56, 0.52, 0.46, 0.85), 0.6)
	# 길을 따라 멀어지는 전봇대와 늘어진 전선
	var tops: Array = []
	for d in [1.0, 0.56, 0.33, 0.20, 0.125, 0.08]:
		var px: float = lerpf(v.x + 6.0, 1206.0, float(d))
		var py: float = lerpf(409.0, 520.0, float(d))
		var ph: float = 390.0 * float(d)
		var pc: Color = Color(0.030, 0.036, 0.046).lerp(Color(0.24, 0.235, 0.23), pow(1.0 - float(d), 3.0))
		p.rect(px - 3.6 * float(d), py - ph, 7.2 * float(d) + 0.8, ph, pc)
		p.rect(px - 44.0 * float(d), py - ph * 0.92, 88.0 * float(d), 4.6 * float(d) + 0.6, pc)
		tops.append([Vector2(px - 40.0 * float(d), py - ph * 0.92), Vector2(px + 40.0 * float(d), py - ph * 0.92), pc, float(d)])
	for k in tops.size() - 1:
		for side in 2:
			p.cable(tops[k][side], tops[k + 1][side], 46.0 * float(tops[k][3]), 1.0 + 0.8 * float(tops[k][3]), tops[k][2])
	BackdropProps.weeds(p, 60.0, 500.0, 300.0, 22.0, Color(0.036, 0.044, 0.050), rng)
	BackdropProps.weeds(p, 1010.0, 512.0, 260.0, 26.0, Color(0.036, 0.044, 0.050), rng)
	# 나란히 이쪽으로 늘어진 그림자 둘. 하나는 사람, 하나는 작은 불빛의 것이다.
	p.poly_v(PackedVector2Array([Vector2(752.0, G), Vector2(784.0, G), Vector2(742.0, 650.0), Vector2(650.0, 650.0)]), G, Color(0.0, 0.0, 0.0, 0.60), 650.0, Color(0.0, 0.0, 0.0, 0.0), 3.0)
	_agent_back(p, Vector2(768.0, G + 2.0), 1.38, Color(1.0, 0.84, 0.62, 1.0))
	_drive(p, Vector2(806.0, G - 58.0), 0.80)
	p.commit(near, 0, "Road")

# ── 은닉. 불 하나 켜진 정류장 ─────────────────────────────

func _bus_stop() -> void:
	var lamp: Color = Color(0.88, 0.95, 0.98)
	var p: MeshPainter = layer()
	p.sky(-60.0, -20.0, 1400.0, 490.0, [[0.0, Color(0.014, 0.019, 0.030)], [0.7, Color(0.040, 0.051, 0.070)], [1.0, Color(0.082, 0.094, 0.112)]])
	SkyKit.city(p, -40.0, 1330.0, 452.0, 90.0, 300.0, Color(0.046, 0.056, 0.074), Color(1.0, 0.82, 0.56, 0.45), rng, 0.06, 0.9)
	SkyKit.city(p, -40.0, 1330.0, 452.0, 40.0, 150.0, Color(0.030, 0.038, 0.052), Color(1.0, 0.82, 0.56, 0.6), rng, 0.07, 0.9)
	p.commit(far, 0, "City")

	p = layer()
	p.rect_v(-60.0, 450.0, 1400.0, 300.0, Color(0.058, 0.066, 0.078), Color(0.020, 0.024, 0.030))
	p.rect_v(-60.0, 484.0, 1400.0, 12.0, Color(0.145, 0.158, 0.172), Color(0.070, 0.078, 0.088))
	# 정류장. 뒤가 유리로 막힌 지붕 하나와 긴 의자
	var x: float = 610.0
	p.begin_light()
	p.glow(Vector2(x + 180.0, 330.0), 330.0, 230.0, Color(lamp.r, lamp.g, lamp.b, 0.30), 1.8)
	p.end_light()
	for e in [[0.0, 118.0], [124.0, 118.0], [248.0, 112.0]]:
		p.rect_v(x + float(e[0]) + 4.0, 250.0, float(e[1]), 206.0, Color(0.30, 0.36, 0.40, 0.42), Color(0.16, 0.20, 0.23, 0.36))
		p.poly(PackedVector2Array([Vector2(x + float(e[0]) + 20.0, 250.0), Vector2(x + float(e[0]) + 44.0, 250.0), Vector2(x + float(e[0]) + 14.0, 456.0), Vector2(x + float(e[0]) + 4.0, 456.0), Vector2(x + float(e[0]) + 4.0, 360.0)]), Color(0.62, 0.72, 0.78, 0.12), 1.0)
	for px in [0.0, 122.0, 246.0, 364.0]:
		p.rect_h(x + px, 236.0, 6.0, 252.0, Color(0.20, 0.225, 0.25), Color(0.080, 0.092, 0.106))
	p.rect_v(x - 34.0, 220.0, 440.0, 16.0, Color(0.215, 0.240, 0.265), Color(0.085, 0.098, 0.112))
	BackdropProps.tube_lamp(p, x + 92.0, 238.0, 190.0, lamp, Color(0.150, 0.168, 0.186), 486.0, 0.95)
	p.rect_v(x + 40.0, 436.0, 290.0, 8.0, Color(0.225, 0.245, 0.265), Color(0.105, 0.118, 0.132))
	for lx in [58.0, 306.0]:
		p.rect(x + lx, 444.0, 5.0, 44.0, Color(0.100, 0.112, 0.126))
	# 글씨가 지워진 노선 기둥
	p.rect_h(1052.0, 262.0, 6.0, 226.0, Color(0.150, 0.166, 0.184), Color(0.070, 0.080, 0.092))
	p.disc(Vector2(1055.0, 250.0), 27.0, Color(0.130, 0.146, 0.164))
	p.ring(Vector2(1055.0, 250.0), 22.0, 25.0, Color(0.270, 0.292, 0.318), 30)
	BackdropProps.wet_glint(p, 790.0, 512.0, 260.0, lamp, 0.8)
	SkillArt.figure(p, "sit", Vector2(x + 146.0, G - 2.0), 1.50, Color(0.90, 0.96, 1.0))
	# 주머니에서 새어 나오는 빛
	var pocket: Vector2 = Vector2(x + 146.0 + 6.0, G - 2.0 - 45.0 * 1.5)
	p.begin_light(MeshPainter.PULSE, 0.2)
	p.glow(pocket, 46.0, 36.0, Color(CYAN.r, CYAN.g, CYAN.b, 0.62), 1.8)
	p.end_light()
	p.oval(pocket, 5.0, 2.2, CYAN)
	p.commit(near, 0, "Stop")

# ── 잔류. 드라이브가 놓인 방 ──────────────────────────────

func _vault(open: bool) -> void:
	var sun: Color = Color(1.0, 0.93, 0.82)
	var p: MeshPainter = layer()
	p.rect_v(-60.0, -20.0, 1400.0, 500.0, Color(0.018, 0.021, 0.030), Color(0.040, 0.046, 0.060))
	BackdropProps.panel_wall(p, -60.0, 70.0, 1400.0, 396.0, Color(0.060, 0.067, 0.084) if open else Color(0.040, 0.045, 0.058), rng, 2)
	BackdropProps.duct_h(p, -60.0, 22.0, 1400.0, 46.0, Color(0.066, 0.074, 0.092), 190.0)
	p.rect_v(-60.0, 464.0, 1400.0, 290.0, Color(0.080, 0.088, 0.106) if open else Color(0.052, 0.058, 0.072), Color(0.016, 0.018, 0.025))
	p.rect(-60.0, 463.0, 1400.0, 2.0, Color(0.150, 0.162, 0.190))
	p.commit(far, 0, "Room")

	p = layer()
	var dx: float = 880.0
	var dw: float = 176.0
	var top: float = 168.0
	p.rect_v(dx - 22.0, top - 22.0, dw + 44.0, 464.0 - top + 24.0, Color(0.150, 0.166, 0.196), Color(0.074, 0.083, 0.102))
	p.rect(dx - 5.0, top - 5.0, dw + 10.0, 464.0 - top + 7.0, Color(0.014, 0.017, 0.024))
	if open:
		# 문 너머의 아침. 바닥으로 길게 들어온다.
		p.begin_light()
		p.glow(Vector2(dx + dw * 0.5, 320.0), 430.0, 330.0, Color(sun.r, sun.g, sun.b, 0.46), 1.9)
		p.end_light()
		p.sky(dx, top, dw, 466.0 - top, [[0.0, Color(0.50, 0.60, 0.70)], [0.52, Color(0.82, 0.83, 0.82)], [0.80, Color(0.99, 0.92, 0.78)], [1.0, Color(0.96, 0.85, 0.68)]])
		# 문밖으로 보이는 먼 산과 담장 너머의 들
		p.poly_v(PackedVector2Array([Vector2(dx, 408.0), Vector2(dx + 34.0, 396.0), Vector2(dx + 78.0, 402.0), Vector2(dx + 122.0, 388.0), Vector2(dx + dw, 400.0), Vector2(dx + dw, 430.0), Vector2(dx, 430.0)]), 388.0, Color(0.66, 0.66, 0.66), 430.0, Color(0.80, 0.74, 0.66), 1.0)
		p.rect_v(dx, 424.0, dw, 42.0, Color(0.62, 0.57, 0.49), Color(0.46, 0.42, 0.37))
		p.poly_v(PackedVector2Array([Vector2(dx, 466.0), Vector2(dx + dw, 466.0), Vector2(dx + dw - 130.0, 640.0), Vector2(dx - 420.0, 640.0)]), 466.0, Color(1.0, 0.93, 0.80, 0.80), 640.0, Color(1.0, 0.90, 0.74, 0.10), 4.0)
		p.poly_v(PackedVector2Array([Vector2(dx + dw * 0.40, 480.0), Vector2(dx + dw * 0.66, 480.0), Vector2(dx + dw * 0.18, 640.0), Vector2(dx - 90.0, 640.0)]), 480.0, Color(0.02, 0.022, 0.03, 0.75), 640.0, Color(0.02, 0.022, 0.03, 0.05), 3.0)
		_agent_back(p, Vector2(dx + dw * 0.54, 480.0), 1.42, Color(1.0, 0.95, 0.86, 1.0))
		# 문 쪽으로 고개를 돌린 카메라. 표시등이 시안이다.
		MachineProps.cctv(p, 700.0, 176.0, 1.0, Color(0.150, 0.166, 0.196), false)
		p.begin_light(MeshPainter.PULSE, 0.0)
		p.glint(Vector2(745.0, 198.0), 15.0, Color(CYAN.r, CYAN.g, CYAN.b, 0.95))
		p.end_light()
	else:
		p.rect_h(dx, top, dw * 0.5, 466.0 - top, Color(0.080, 0.090, 0.110), Color(0.064, 0.072, 0.088))
		p.rect_h(dx + dw * 0.5, top, dw * 0.5, 466.0 - top, Color(0.060, 0.067, 0.083), Color(0.076, 0.085, 0.104))
		p.rect(dx + dw * 0.5 - 1.5, top, 3.0, 466.0 - top, Color(0.010, 0.012, 0.018))
		p.begin_light()
		p.glow(Vector2(dx + dw * 0.5, 468.0), 130.0, 8.0, Color(0.70, 0.76, 0.86, 0.45), 1.3)
		p.end_light()
		p.rect(dx + 4.0, 464.0, dw - 8.0, 1.6, Color(0.62, 0.68, 0.76))
		MachineProps.cctv(p, 700.0, 176.0, -1.0, Color(0.086, 0.096, 0.116), false)
	# 받침대 위의 드라이브
	var c: Vector2 = Vector2(486.0, G + 2.0)
	p.glow(c, 92.0, 8.0, Color(0, 0, 0, 0.8), 1.2)
	p.poly_v(PackedVector2Array([c + Vector2(-48.0, 0.0), c + Vector2(-34.0, -92.0), c + Vector2(34.0, -92.0), c + Vector2(48.0, 0.0)]), c.y - 92.0, Color(0.170, 0.188, 0.222), c.y, Color(0.058, 0.066, 0.082), 1.0)
	p.rect_v(c.x - 46.0, c.y - 102.0, 92.0, 11.0, Color(0.235, 0.258, 0.300), Color(0.120, 0.134, 0.160))
	if open:
		p.poly_v(PackedVector2Array([c + Vector2(26.0, -91.0), c + Vector2(34.0, -91.0), c + Vector2(48.0, 0.0), c + Vector2(38.0, 0.0)]), c.y - 92.0, Color(0.72, 0.68, 0.60, 0.8), c.y, Color(0.30, 0.28, 0.25, 0.4), 1.0)
	_drive(p, c + Vector2(0.0, -110.0), 1.25, 1.0 if open else 0.75, MeshPainter.STEADY if open else MeshPainter.PULSE)
	for k in 3:
		BackdropProps.tube_h(p, -60.0, G - 8.0 + k * 7.0, 478.0 + k * 14.0, 2.6, Color(0.066, 0.074, 0.092))
	p.commit(near, 0, "Door")

# ── 진실. VEIL 앞에 서다 ──────────────────────────────────
# 천장의 사방에서 내려온 광섬유가 두건 하나로 모인다. 바깥의 가닥은 끊어져 끝만 빛난다.

func _the_veil() -> void:
	var c: Vector2 = Vector2(720.0, 268.0)
	var p: MeshPainter = layer()
	p.rect_v(-60.0, -20.0, 1400.0, 500.0, Color(0.010, 0.014, 0.022), Color(0.022, 0.032, 0.046))
	p.begin_light()
	p.glow(c, 620.0, 420.0, Color(CYAN.r * 0.5, CYAN.g * 0.62, CYAN.b * 0.80, 0.34), 1.8)
	p.end_light()
	for k in 150:
		var u: float = rng.randf_range(-1.0, 1.0)
		var top := Vector2(c.x + signf(u) * pow(absf(u), 0.8) * 900.0, -24.0)
		var to := c + Vector2(u * 92.0, -196.0 + absf(u) * 62.0)
		var bend := Vector2(lerpf(top.x, to.x, 0.72), lerpf(top.y, to.y, 0.45) + absf(u) * 96.0)
		var cut: float = rng.randf_range(0.24, 0.80) if rng.randf() < absf(u) * 0.85 else 1.0
		var lit: float = rng.randf_range(0.10, 0.34) * (1.0 - 0.45 * absf(u))
		var from: Vector2 = top
		for i in range(1, 15):
			var t: float = minf(i / 14.0, cut)
			var at: Vector2 = top.lerp(bend, t).lerp(bend.lerp(to, t), t)
			p.line(from, at, 1.2, Color(CYAN.r * 0.8, CYAN.g, CYAN.b, lit * (0.35 + 0.65 * t)))
			from = at
			if t >= cut:
				break
		if cut < 1.0 and not (from.x < 480.0 and from.y < 200.0):
			p.line(from, from + Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(16.0, 42.0)), 1.2, Color(CYAN.r * 0.8, CYAN.g, CYAN.b, lit))
	p.commit(far, 0, "Threads")

	var face := VeilFace.new()
	face.framed = false
	face.watch = false
	face.own = false
	face.pose = Vector2(0.0, 0.62)
	face.threads = 210
	face.scale_to = 0.245
	face.size = Vector2(620.0, 620.0)
	face.lift = 0.42
	face.position = c - Vector2(310.0, 620.0 * 0.42)
	far.add_child(face)

	p = layer()
	# 바닥에 비친 눈빛과 그 앞의 요원
	p.rect_v(-60.0, 462.0, 1400.0, 290.0, Color(0.038, 0.052, 0.068), Color(0.010, 0.013, 0.018))
	p.rect(-60.0, 461.0, 1400.0, 1.6, Color(0.11, 0.16, 0.19))
	p.begin_light()
	p.glow(Vector2(c.x, 474.0), 420.0, 24.0, Color(CYAN.r, CYAN.g, CYAN.b, 0.42), 1.5)
	p.end_light()
	p.poly_v(PackedVector2Array([Vector2(c.x - 24.0, G), Vector2(c.x + 24.0, G), Vector2(c.x + 92.0, 660.0), Vector2(c.x - 92.0, 660.0)]), G, Color(0.0, 0.0, 0.0, 0.80), 660.0, Color(0.0, 0.0, 0.0, 0.0), 4.0)
	_agent_back(p, Vector2(c.x, G + 2.0), 1.34, Color(0.56, 0.96, 1.0, 1.0))
	p.commit(near, 0, "Core")

# ── 드럼통의 불길 ─────────────────────────────────────────
# 혀 일곱 개가 저마다 다른 빠르기로 흔들린다. 밝기는 바꾸지 않고 모양만 움직인다.
class Flames:
	extends Node2D

	var _t: float = 0.0
	var _sparks: Array = []

	func _ready() -> void:
		var r := RandomNumberGenerator.new()
		r.seed = 31
		for k in 22:
			_sparks.append([r.randf(), r.randf_range(-24.0, 24.0), r.randf_range(0.16, 0.34), r.randf_range(0.7, 1.7), r.randf_range(0.0, TAU)])

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _tongue(x: float, w: float, h: float, col: Color, ph: float) -> void:
		var pts: PackedVector2Array = PackedVector2Array()
		var tip: float = sin(_t * 2.3 + ph) * w * 0.55
		var hh: float = h * (0.90 + 0.10 * sin(_t * 3.1 + ph * 1.7))
		for i in 9:
			var u: float = float(i) / 8.0
			pts.append(Vector2(x - w * 0.5 * pow(1.0 - u, 0.72) * (1.0 + 0.24 * sin(u * 5.0 + _t * 2.6 + ph)) + tip * u * u, -hh * u))
		for i in 8:
			var u2: float = 1.0 - float(i + 1) / 8.0
			pts.append(Vector2(x + w * 0.5 * pow(1.0 - u2, 0.72) * (1.0 + 0.24 * sin(u2 * 5.4 + _t * 2.2 + ph + 1.4)) + tip * u2 * u2, -hh * u2))
		draw_colored_polygon(pts, col)
		pts.append(pts[0])
		draw_polyline(pts, col, 2.45, true)

	func _draw() -> void:
		for e in [[-13.0, 30.0, 84.0, 0.0], [12.0, 32.0, 100.0, 2.0], [-2.0, 38.0, 124.0, 4.1]]:
			_tongue(float(e[0]), float(e[1]), float(e[2]), Color(0.90, 0.34, 0.12), float(e[3]))
		for e in [[-9.0, 20.0, 58.0, 1.0], [9.0, 22.0, 72.0, 3.0], [0.0, 24.0, 88.0, 5.0]]:
			_tongue(float(e[0]), float(e[1]), float(e[2]), Color(1.0, 0.62, 0.22), float(e[3]))
		_tongue(1.0, 17.0, 50.0, Color(1.0, 0.92, 0.66), 2.6)
		for s in _sparks:
			var u: float = fmod(float(s[0]) + _t * float(s[2]), 1.0)
			var at: Vector2 = Vector2(float(s[1]) * (1.0 + u * 2.4) + sin(_t * 1.6 + float(s[4])) * 10.0 * u, -60.0 - u * 230.0)
			draw_circle(at, float(s[3]), Color(1.0, 0.70 - u * 0.25, 0.34 - u * 0.2, 1.0 - u), true, -1.0, true)
