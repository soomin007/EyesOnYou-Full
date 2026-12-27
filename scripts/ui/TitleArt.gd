class_name TitleArt
extends UiBackdrop

# 제목 화면의 그림. SILO-7 이 올려다보이는 옥상 끝에 요원이 서 있고, 제목은 옥탑 벽에 칠해져 있다.
# 모드를 고를 때는 카메라가 벽을 타고 내려가 문 두 개 앞에 서고, 고른 문에만 등이 켜진다.
# 업데이트 내역은 벽 위쪽의 빈 자리에서 편다.
#
# 층은 셋이고 카메라가 움직일 때 다른 속도로 밀린다. far 하늘과 도시, mid 저장고 단지, near 벽과 요원.
# 제목의 동그라미 두 개는 눈이다. 왼쪽은 VEIL 의 눈이라 늘 켜져 있고, 오른쪽은 한 번 끝까지 가 본 뒤에야 뜬다.
#
# 그림은 두 벌이다. 스위치(TexLook)가 켜져 있으면 3D 로 지어 구운 그림(TitleBaked)을 같은 세 층에 얹고, 꺼져 있으면 여기서 도형으로 그린다.
# 자리와 움직임은 두 벌이 같다.

const SODIUM: Color = Color(1.0, 0.72, 0.40)
const COLD: Color = Color(0.72, 0.84, 1.0)
const EYE: Color = Color(0.42, 0.90, 1.0)
const CONCRETE: Color = Color(0.112, 0.130, 0.150)
const STEEL: Color = Color(0.205, 0.240, 0.285)
const RUST: Color = Color(0.32, 0.18, 0.125)

const HOME: Vector2 = Vector2.ZERO                  # 카메라가 서는 세 자리(벽 좌표에서 화면 왼쪽 위)
const DOORS_AT: Vector2 = Vector2(-1420.0, 500.0)
const BOARD_AT: Vector2 = Vector2(-1000.0, -820.0)
const DOOR_X: Array = [410.0, 870.0]                # 그 장면 안에서 문의 가운데
const STREET_Y: float = 396.0                       # 그 장면 안에서 바닥 높이
const DOOR_H: float = 244.0

const LOGO_AT: Vector2 = Vector2(66.0, 62.0)
const LOGO_CAP: float = 66.0                        # 아랫줄 글자 높이
const LAMP_AT: Vector2 = Vector2(246.0, 26.0)       # 제목을 비추는 등

var far: Node2D = Node2D.new()
var mid: Node2D = Node2D.new()
var near: Node2D = Node2D.new()

var _beams: Array = []
var _lamps: Array = []         # 문 등(빛만 있는 메시)
var _doors: Array = []         # 열린 문짝
var _irises: Array = []        # [{node, home, reach}]
var _gaze: Vector2 = Vector2(240.0, 420.0)
var _t: float = 0.0
var _at: Vector2 = HOME
var _pan_tw: Tween = null
var _lamp_tw: Tween = null
var second_eye: bool = false
var baked: bool = true         # 표지를 찍는 도구는 이 그림을 고쳐 쓰므로 끈다
var _pic: TitleBaked = null

func _init(open_second_eye: bool = false) -> void:
	super(11)
	second_eye = open_second_eye
	for g in [far, mid, near]:
		root.add_child(g)

func _ready() -> void:
	super()
	if baked and TexLook.on():
		_pic = TitleBaked.new(self)
		add_child(_pic)
		if _pic.open():
			_draw_beams(0.70)
			return
		_pic.queue_free()
		_pic = null
	_draw_far()
	_draw_mid()
	_draw_near()

# ── 움직임 ────────────────────────────────────────────────

func _process(delta: float) -> void:
	_t += delta
	for k in _beams.size():
		var b: Node2D = _beams[k]
		b.rotation = float(b.get_meta("rest")) + sin(_t * 0.23 + k * 2.1) * 0.34
	for e in _irises:
		var d: Dictionary = e
		var n: Node2D = d["node"]
		var home: Vector2 = d["home"]
		var to: Vector2 = _gaze - near.position - home
		var want: Vector2 = to.limit_length(1.0) * float(d["reach"]) * clampf(to.length() / 160.0, 0.0, 1.0)
		n.position = n.position.lerp(home + want, minf(1.0, delta * 7.0))

# 눈이 바라볼 곳(화면 배치 좌표).
func look_at_ui(p: Vector2) -> void:
	_gaze = (p - root.position) / maxf(0.01, root.scale.x)

# 고른 글을 비추는 손전등. r 은 글이 차지한 네모(화면 배치 좌표)이고, 넓이가 0 이면 끈다. 화면이 프레임마다 부른다.
# 꺼져 있다가 켜질 때는 그 자리에서 켜지고, 켜진 동안에는 다음 글로 미끄러져 간다.
const TORCH: float = 0.85                           # 벽이 이보다 밝으면 흰 글의 대비가 4.5:1 밑으로 떨어진다
var _torch_at: Vector2 = Vector2.ZERO
var _torch_half: Vector2 = Vector2.ONE
var _torch_on: float = 0.0

func torch_on(r: Rect2, delta: float) -> void:
	if _pic == null:
		return
	var lit: bool = r.size.x > 0.0
	if lit:
		var k: float = maxf(0.01, root.scale.x)
		var to: Vector2 = (r.get_center() - root.position) / k - near.position
		var half: Vector2 = Vector2(maxf(96.0, r.size.x * 0.5 / k + 76.0), maxf(40.0, r.size.y * 0.5 / k + 20.0))
		var move: float = 1.0 if _torch_on < 0.05 else 1.0 - exp(-delta * 17.0)
		_torch_at = _torch_at.lerp(to, move)
		_torch_half = _torch_half.lerp(half, move)
	_torch_on = move_toward(_torch_on, 1.0 if lit else 0.0, delta * 7.0)
	_pic.torch(_torch_at, _torch_half, TORCH * _torch_on)

func stand_at(at: Vector2) -> void:
	_at = at
	near.position = -at
	mid.position = -at * 0.34
	far.position = -at * 0.10

func walk_to(at: Vector2, dur: float = 0.55) -> void:
	if _pan_tw != null:
		_pan_tw.kill()
	if _at.is_equal_approx(at):
		return
	if _pic != null:
		_pic.leave_for(at)
	_pan_tw = create_tween()
	_pan_tw.tween_method(stand_at, _at, at, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

# 문 위의 등. which 는 0 왼쪽, 1 오른쪽, -1 이면 둘 다 끈다.
func light_door(which: int) -> void:
	if _lamp_tw != null:
		_lamp_tw.kill()
	_lamp_tw = create_tween().set_parallel(true)
	for k in _lamps.size():
		var on: float = 1.0 if k == which else 0.12
		_lamp_tw.tween_property(_lamps[k] as CanvasItem, "modulate", Color(on, on, on, 1.0), 0.16 if k == which else 0.28)

func open_door(which: int) -> void:
	for k in _doors.size():
		(_doors[k] as CanvasItem).visible = k == which

# ── 하늘과 도시 ───────────────────────────────────────────

func _draw_far() -> void:
	var p: MeshPainter = layer()
	p.sky(-200.0, -120.0, 1820.0, 980.0, [
		[0.0, Color(0.012, 0.022, 0.050)], [0.34, Color(0.028, 0.052, 0.098)],
		[0.62, Color(0.070, 0.106, 0.152)], [0.80, Color(0.176, 0.176, 0.186)], [1.0, Color(0.090, 0.090, 0.100)]])
	SkyKit.stars(p, Rect2(420.0, -60.0, 1000.0, 440.0), 130, Color(0.82, 0.91, 1.0), rng)
	var moon: Vector2 = Vector2(1132.0, 118.0)
	p.disc(moon, 33.0, Color(0.440, 0.492, 0.536))
	p.oval(moon + Vector2(-10.0, -8.0), 11.0, 8.0, Color(0.390, 0.442, 0.488))
	p.oval(moon + Vector2(8.0, 4.0), 14.0, 9.0, Color(0.398, 0.450, 0.496))
	p.oval(moon + Vector2(-2.0, 18.0), 9.0, 5.0, Color(0.406, 0.458, 0.504))
	p.begin_light()
	p.glow(moon, 360.0, 290.0, Color(0.32, 0.45, 0.62, 0.32), 2.2)
	p.glow(moon, 76.0, 72.0, Color(0.42, 0.52, 0.66, 0.14), 1.4)
	p.glow(Vector2(780.0, 620.0), 980.0, 300.0, Color(0.66, 0.40, 0.18, 0.46), 1.5)
	p.end_light()
	# 달 아래쪽에만 구름을 걸친다. 가운데를 가로지르면 줄무늬 공처럼 보인다.
	p.glow(moon + Vector2(-30.0, 30.0), 210.0, 13.0, Color(0.075, 0.112, 0.162, 0.95), 1.0)
	p.glow(moon + Vector2(60.0, 44.0), 260.0, 15.0, Color(0.070, 0.106, 0.156, 0.85), 1.1)
	SkyKit.clouds(p, Rect2(480.0, 190.0, 860.0, 170.0), 8, Color(0.060, 0.092, 0.140, 0.55), Color(0.40, 0.46, 0.56, 0.13), rng)
	SkyKit.city(p, 380.0, 1480.0, 640.0, 60.0, 190.0, Color(0.112, 0.138, 0.168), Color(1.0, 0.80, 0.52, 0.62), rng, 0.20, 0.62)
	p.rect_v(300.0, 460.0, 1200.0, 200.0, Color(0.24, 0.20, 0.17, 0.0), Color(0.25, 0.205, 0.17, 0.62))
	p.commit(far, 0, "Far")

# ── 저장고 단지 ───────────────────────────────────────────

func _draw_mid() -> void:
	var p: MeshPainter = layer()
	p.fog(Color(0.115, 0.140, 0.172), 0.12)
	SkyKit.silo(p, Vector2(724.0, 664.0), 1.24, Color(0.108, 0.140, 0.172), Color(1.0, 0.78, 0.48), rng)
	p.fog(Color.BLACK, 0.0)
	# 저장고에 칠한 번호와 몸통을 타고 오르는 바닥 조명
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.30)
	p.text(Vector2(724.0, 318.0), "7", 170.0, Color(0.232, 0.268, 0.300), 0.5, 0.0, 4.0)
	p.grain = 0.0
	for y in [382.0, 436.0]:
		p.rect(676.0, float(y), 100.0, 3.0, Color(0.122, 0.152, 0.184))
	p.begin_light()
	for e in [[616.0, 0.30, -1.50], [724.0, 0.44, -1.5708], [836.0, 0.26, -1.64]]:
		p.shaft(Vector2(float(e[0]), 664.0), float(e[2]), 350.0, 40.0, 180.0, Color(SODIUM.r, SODIUM.g, SODIUM.b, float(e[1])), 1.5, 1.5)
		p.glow(Vector2(float(e[0]), 658.0), 100.0, 42.0, Color(SODIUM.r, SODIUM.g, SODIUM.b, 0.52), 1.6)
	p.glow(Vector2(724.0, 640.0), 460.0, 100.0, Color(1.0, 0.62, 0.30, 0.30), 1.6)
	for e in [[600.0, 616.0, 150.0, 46.0, 0.10], [790.0, 606.0, 190.0, 54.0, 0.46], [940.0, 628.0, 170.0, 44.0, 0.78]]:
		p.wisp(Vector2(float(e[0]), float(e[1])), float(e[2]), float(e[3]), Color(1.0, 0.70, 0.44, 0.20), float(e[4]))
	p.end_light()
	# 요원 뒤로 피어오르는 불빛 안개. 검은 윤곽이 여기서 떠오른다.
	p.glow(Vector2(1080.0, 640.0), 460.0, 330.0, Color(0.300, 0.262, 0.232, 0.86), 1.3)
	_yard(p)
	p.commit(mid, 0, "Mid")
	_draw_beams(1.0)

# 단지에서 솟는 탐조등 두 줄기. 느리게 하늘을 훑는다.
func _draw_beams(power: float) -> void:
	for e in [[Vector2(566.0, 520.0), -1.86, 0.20], [Vector2(912.0, 556.0), -1.18, 0.13]]:
		var n := Node2D.new()
		n.position = e[0]
		n.rotation = float(e[1])
		n.set_meta("rest", float(e[1]))
		mid.add_child(n)
		var q: MeshPainter = layer()
		q.begin_light()
		q.shaft(Vector2.ZERO, 0.0, 760.0, 10.0, 150.0, Color(0.74, 0.86, 1.0, float(e[2]) * power), 1.4, 1.1)
		q.glow(Vector2.ZERO, 26.0, 26.0, Color(0.86, 0.94, 1.0, 0.85), 1.5)
		q.end_light()
		q.commit(n, 0, "Beam")
		_beams.append(n)

# 단지 바닥. 낮은 창고, 감시탑, 울타리와 등이 검은 띠를 이룬다.
func _yard(p: MeshPainter) -> void:
	SkyKit.city(p, 430.0, 1360.0, 700.0, 22.0, 66.0, Color(0.040, 0.056, 0.074), Color(1.0, 0.78, 0.46, 0.90), rng, 0.14, 0.9)
	p.rect_v(300.0, 690.0, 1240.0, 460.0, Color(0.034, 0.046, 0.060), Color(0.010, 0.015, 0.022))
	for e in [[566.0, 176.0], [912.0, 140.0]]:
		var x: float = e[0]
		var h: float = e[1]
		var top: float = 700.0 - h
		var c: Color = Color(0.052, 0.068, 0.086)
		MachineProps.lattice_tower(p, x, 700.0, 36.0, 20.0, h - 16.0, c, 3.0)
		p.rect_v(x - 20.0, top - 6.0, 40.0, 24.0, c.lightened(0.10), c)
		p.rect(x - 24.0, top - 10.0, 48.0, 4.0, c.lightened(0.20))
		p.rect(x - 15.0, top, 30.0, 8.0, Color(1.0, 0.80, 0.50, 0.55))
	for lx in [486.0, 624.0, 684.0, 800.0, 874.0, 1004.0]:
		p.rect(float(lx), 660.0, 1.8, 44.0, Color(0.05, 0.065, 0.082))
		p.begin_light()
		p.glow(Vector2(float(lx) + 1.0, 660.0), 30.0, 22.0, Color(SODIUM.r, SODIUM.g, SODIUM.b, 0.60), 1.7)
		p.end_light()

# ── 벽, 문, 요원 ──────────────────────────────────────────

func _draw_near() -> void:
	var street: float = DOORS_AT.y + STREET_Y
	var p: MeshPainter = layer()
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.26)
	BackdropProps.concrete_wall(p, -1500.0, -900.0, 1980.0, street + 900.0, CONCRETE, rng)
	BackdropProps.wall_end(p, 480.0, -900.0, 2040.0, 34.0, CONCRETE.lightened(0.05), 1.0)
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_GRIME, 0.34)
	p.rect_v(-1500.0, -60.0, 1980.0, 240.0, Color(0.04, 0.05, 0.06, 0.40), Color(0.04, 0.05, 0.06, 0.0))
	p.rect_v(-1500.0, street - 170.0, 1980.0, 170.0, Color(0.02, 0.026, 0.034, 0.0), Color(0.016, 0.022, 0.030, 0.72))
	p.grain = 0.0
	# 등은 제목만 비춘다. 메뉴 쪽 벽은 어둡게 가라앉혀 글이 잘 읽히게 한다.
	p.rect_v(-60.0, 286.0, 540.0, 120.0, Color(0.012, 0.017, 0.024, 0.0), Color(0.012, 0.017, 0.024, 0.46))
	p.rect(-60.0, 406.0, 540.0, 400.0, Color(0.012, 0.017, 0.024, 0.46))
	p.begin_light()
	p.shaft(LAMP_AT + Vector2(0.0, 4.0), PI * 0.5, 380.0, 80.0, 700.0, Color(SODIUM.r, SODIUM.g, SODIUM.b, 0.34), 1.2, 1.1)
	p.end_light()
	_wall_fittings(p)
	_logo(p)
	p.path(PackedVector2Array([Vector2(LAMP_AT.x, -20.0), LAMP_AT + Vector2(0.0, -12.0)]), 4.0, STEEL.darkened(0.2))
	p.poly_v(PackedVector2Array([LAMP_AT + Vector2(-15.0, -14.0), LAMP_AT + Vector2(15.0, -14.0), LAMP_AT + Vector2(38.0, 4.0), LAMP_AT + Vector2(-38.0, 4.0)]), LAMP_AT.y - 14.0, STEEL.lightened(0.18), LAMP_AT.y + 4.0, STEEL.darkened(0.3), 1.0)
	p.begin_light()
	p.glow(LAMP_AT + Vector2(0.0, 5.0), 34.0, 8.0, Color(1.0, 0.92, 0.78, 0.95), 1.2)
	p.glow(LAMP_AT + Vector2(0.0, 10.0), 150.0, 70.0, Color(SODIUM.r, SODIUM.g, SODIUM.b, 0.36))
	p.end_light()
	p.commit(near, 0, "Wall")
	_eyes()
	_doors_scene(street)
	_board_scene()
	_ledge()

func _wall_fittings(p: MeshPainter) -> void:
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.18)
	BackdropProps.tube_v(p, 456.0, -900.0, 1940.0, 6.0, RUST.darkened(0.25))
	BackdropProps.tube_v(p, 440.0, -900.0, 1940.0, 3.5, STEEL.darkened(0.35))
	for y in [118.0, 372.0, 600.0]:
		BackdropProps.flange_v(p, 456.0, float(y), 6.0, RUST.darkened(0.25))
	for y in [250.0, 520.0]:
		p.rect_v(432.0, float(y), 34.0, 6.0, STEEL.lightened(0.05), STEEL.darkened(0.45))
	p.grain = 0.0

# ── 제목 글자 ─────────────────────────────────────────────

# 벽에 칠한 글자의 색. 등에 가까울수록 밝고 따뜻하다.
static func _paint(q: Vector2) -> Color:
	var d: Vector2 = (q - LAMP_AT) * Vector2(0.85, 1.0)
	var k: float = clampf(1.18 - d.length() / 330.0, 0.30, 1.0)
	return Color(0.60, 0.63, 0.65).lerp(Color(1.0, 0.95, 0.86), k)

# 글자를 도형으로 그린다. 동그라미 둘은 비워 두고 _eyes 가 눈을 넣는다.
func _logo(p: MeshPainter) -> void:
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.20)
	var u: float = LOGO_CAP
	var top_u: float = u * 1.60
	var x: float = LOGO_AT.x
	var y: float = LOGO_AT.y
	for ch in ["E", "Y", "E", "S"]:
		x += _glyph(p, str(ch), Vector2(x, y), top_u) + top_u * 0.15
	x = LOGO_AT.x
	y += top_u + u * 0.30
	for ch in ["O", "N", " ", "Y", "O", "U"]:
		x += _glyph(p, str(ch), Vector2(x, y), u) + (u * 0.15 if str(ch) != " " else 0.0)
	# 벗겨진 칠. 벽 색 조각을 글자 위에 얹는다.
	var box: Rect2 = Rect2(LOGO_AT, Vector2(348.0, top_u + u * 1.30))
	for k in 30:
		var c: Vector2 = box.position + Vector2(rng.randf() * box.size.x, rng.randf() * box.size.y)
		var r: float = rng.randf_range(1.2, 4.2)
		var chip: PackedVector2Array = PackedVector2Array()
		var m: int = rng.randi_range(5, 7)
		for j in m:
			chip.append(c + Vector2.from_angle(TAU * float(j) / float(m)) * r * rng.randf_range(0.5, 1.2) * Vector2(1.5, 1.0))
		p.poly(chip, Color(CONCRETE.r * 1.5, CONCRETE.g * 1.45, CONCRETE.b * 1.4, 0.92), 0.7)
	for k in 3:
		var a: Vector2 = box.position + Vector2(rng.randf() * box.size.x, rng.randf() * box.size.y)
		p.line(a, a + Vector2(rng.randf_range(12.0, 30.0), rng.randf_range(-9.0, 9.0)), 0.9, Color(CONCRETE.r * 1.8, CONCRETE.g * 1.75, CONCRETE.b * 1.7, 0.6))
	# 거푸집 이음매가 글자 위로도 지나간다.
	p.rect(LOGO_AT.x - 4.0, 176.0, 360.0, 1.6, Color(0.05, 0.06, 0.07, 0.42))
	p.grain = 0.0

func _glyph(p: MeshPainter, ch: String, at: Vector2, u: float) -> float:
	var t: float = u * 0.205
	match ch:
		"E":
			var w: float = u * 0.62
			_shape(p, [at, at + Vector2(w, 0.0), at + Vector2(w, t), at + Vector2(t, t), at + Vector2(t, (u - t) * 0.5), at + Vector2(w * 0.90, (u - t) * 0.5),
				at + Vector2(w * 0.90, (u + t) * 0.5), at + Vector2(t, (u + t) * 0.5), at + Vector2(t, u - t), at + Vector2(w, u - t), at + Vector2(w, u), at + Vector2(0.0, u)])
			return w
		"Y":
			var w: float = u * 0.82
			var c: float = w * 0.5
			_shape(p, [at, at + Vector2(t * 1.16, 0.0), at + Vector2(c, u * 0.40), at + Vector2(w - t * 1.16, 0.0), at + Vector2(w, 0.0),
				at + Vector2(c + t * 0.5, u * 0.60), at + Vector2(c + t * 0.5, u), at + Vector2(c - t * 0.5, u), at + Vector2(c - t * 0.5, u * 0.60)])
			return w
		"N":
			var w: float = u * 0.76
			_shape(p, [at, at + Vector2(t * 1.12, 0.0), at + Vector2(w - t, u * 0.66), at + Vector2(w - t, 0.0), at + Vector2(w, 0.0), at + Vector2(w, u),
				at + Vector2(w - t * 1.12, u), at + Vector2(t, u * 0.34), at + Vector2(t, u), at + Vector2(0.0, u)])
			return w
		"U":
			var w: float = u * 0.72
			var r: float = w * 0.5
			var pts: Array = [at]
			for k in 15:
				pts.append(at + Vector2(r, u - r) + Vector2.from_angle(PI - PI * float(k) / 14.0) * r)
			pts.append(at + Vector2(w, 0.0))
			pts.append(at + Vector2(w - t, 0.0))
			for k in 15:
				pts.append(at + Vector2(r, u - r) + Vector2.from_angle(PI * float(k) / 14.0) * (r - t))
			pts.append(at + Vector2(t, 0.0))
			_shape(p, pts)
			return w
		"O":
			var c: Vector2 = at + Vector2(u, u) * 0.5
			for h in 2:
				var pts: Array = []
				for k in 21:
					pts.append(c + Vector2.from_angle(PI * h + PI * float(k) / 20.0) * u * 0.5)
				for k in 21:
					pts.append(c + Vector2.from_angle(PI * h + PI - PI * float(k) / 20.0) * (u * 0.5 - t * 0.86))
				_shape(p, pts)
			return u
		"S":
			var w: float = u * 0.64
			var r: float = (u + t) * 0.25
			var kx: float = w * 0.5 / r
			var c0: Vector2 = at + Vector2(w * 0.5, r)
			var c1: Vector2 = at + Vector2(w * 0.5, u - r)
			var pts: Array = []
			for k in 17:
				pts.append(_on(c0, r, kx, lerpf(-0.20, -1.5, float(k) / 16.0)))
			for k in 17:
				pts.append(_on(c1, r - t, kx * 0.94, lerpf(-0.5, 0.80, float(k) / 16.0)))
			for k in 17:
				pts.append(_on(c1, r, kx, lerpf(0.80, -0.5, float(k) / 16.0)))
			for k in 17:
				pts.append(_on(c0, r - t, kx * 0.94, lerpf(-1.5, -0.20, float(k) / 16.0)))
			_shape(p, pts)
			return w
	return u * 0.34

static func _on(c: Vector2, r: float, kx: float, turn: float) -> Vector2:
	var a: float = PI * turn
	return c + Vector2(cos(a) * r * kx, sin(a) * r)

func _shape(p: MeshPainter, pts: Array) -> void:
	UiInk.shaded(p, UiInk.dense(PackedVector2Array(pts), 16.0), _paint, 1.0)

# 제목 속 두 눈
func _eyes() -> void:
	var u: float = LOGO_CAP
	var y: float = LOGO_AT.y + u * 1.60 + u * 0.30 + u * 0.5
	var x0: float = LOGO_AT.x + u * 0.5
	var x1: float = LOGO_AT.x + u * (1.0 + 0.15 + 0.76 + 0.15 + 0.34 + 0.82 + 0.15) + u * 0.5
	for k in 2:
		_iris(Vector2(x0 if k == 0 else x1, y), u * 0.324, EYE if k == 0 else Color(0.80, 0.48, 1.0), k == 0 or second_eye)

# 렌즈 하나. 바깥 통은 그 자리에 있고 눈동자만 움직인다.
func _iris(c: Vector2, r: float, tone: Color, on: bool) -> void:
	var b: MeshPainter = layer()
	b.disc(c, r, Color(0.020, 0.027, 0.036))
	b.ring(c, r * 0.80, r * 0.86, Color(tone.r, tone.g, tone.b, 0.34 if on else 0.0).lerp(Color(0.10, 0.12, 0.14, 0.8), 0.0 if on else 1.0), 40, 0.8)
	b.commit(near, 0, "Lens")
	var n := Node2D.new()
	n.position = c
	near.add_child(n)
	var p: MeshPainter = layer()
	if on and tone == EYE:
		# VEIL 의 눈. 동공이 없는 둥근 빛이다
		p.begin_light()
		p.glow(Vector2.ZERO, r * 1.9, r * 1.9, Color(tone.r, tone.g, tone.b, 0.40), 1.8)
		p.end_light()
		p.oval(Vector2.ZERO, r * 0.33, r * 0.50, tone)
		p.oval(Vector2.ZERO, r * 0.21, r * 0.33, tone.lerp(Color.WHITE, 0.62))
	elif on:
		p.begin_light()
		p.glow(Vector2.ZERO, r * 1.9, r * 1.9, Color(tone.r, tone.g, tone.b, 0.40), 1.8)
		p.end_light()
		p.disc(Vector2.ZERO, r * 0.50, tone.darkened(0.30))
		p.disc(Vector2.ZERO, r * 0.42, tone.lerp(Color.WHITE, 0.18))
		p.disc(Vector2.ZERO, r * 0.20, Color(0.01, 0.03, 0.05))
		p.disc(Vector2(-r * 0.16, -r * 0.18), r * 0.09, Color(1, 1, 1, 0.92))
	else:
		p.oval(Vector2.ZERO, r * 0.50, r * 0.05, Color(0.20, 0.34, 0.40))      # 감은 눈
	p.commit(n, 0, "Iris")
	_irises.append({"node": n, "home": c, "reach": r * 0.40 if on else 0.0})

# ── 문 두 개 ──────────────────────────────────────────────

# 왼쪽은 두 짝 철문, 오른쪽은 창이 난 문이다. 가운데 벽의 눈이 고른 문을 바라본다.
func _doors_scene(street: float) -> void:
	var p: MeshPainter = layer()
	var o: Vector2 = Vector2(DOORS_AT.x, DOORS_AT.y)
	var skin: TerrainSkin = TerrainSkin.of(Color(0.33, 0.38, 0.43), Color(0.120, 0.142, 0.168), Color(0.80, 0.88, 1.0), MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.22))
	skin.street(p, o.x - 90.0, o.x + 1320.0, street, rng, 0.9)
	p.grain = 0.0
	p.rect_v(o.x - 90.0, street + 120.0, 1410.0, 170.0, Color(0.010, 0.014, 0.020, 0.0), Color(0.010, 0.014, 0.020, 1.0))
	p.rect(o.x - 90.0, street + 289.0, 1410.0, 500.0, Color(0.010, 0.014, 0.020))
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.18)
	BackdropProps.tube_h(p, o.x - 90.0, o.y + 14.0, 1330.0, 9.0, STEEL.darkened(0.24))
	BackdropProps.tube_h(p, o.x + 560.0, o.y + 33.0, 680.0, 4.5, RUST.darkened(0.10))
	for x in [150.0, 560.0, 1090.0]:
		BackdropProps.flange_h(p, o.x + float(x), o.y + 14.0, 9.0, STEEL.darkened(0.24))
	for k in 2:
		_door(p, o.x + float(DOOR_X[k]), street, k)
	# 가운데 벽에 붙은 눈
	var eye: Vector2 = o + Vector2(640.0, 168.0)
	BackdropProps.tube_v(p, eye.x, o.y + 22.0, eye.y - o.y - 48.0, 4.0, STEEL.darkened(0.15))
	p.disc(eye, 30.0, STEEL.darkened(0.45))
	p.disc(eye + Vector2(0.0, -2.0), 28.0, STEEL.lightened(0.10))
	p.disc(eye, 24.0, STEEL.darkened(0.30))
	BackdropProps.barrel(p, o.x + 96.0, street, Color(0.110, 0.140, 0.160), 1.0)
	BackdropProps.barrel(p, o.x + 131.0, street, Color(0.135, 0.150, 0.150), 1.0)
	BackdropProps.crate(p, o.x + 164.0, street, 54.0, 46.0, Color(0.150, 0.130, 0.100))
	BackdropProps.crate(p, o.x + 1086.0, street, 70.0, 60.0, Color(0.150, 0.130, 0.100))
	BackdropProps.crate(p, o.x + 1100.0, street - 60.0, 46.0, 38.0, Color(0.140, 0.122, 0.096))
	BackdropProps.barrel(p, o.x + 1184.0, street, Color(0.110, 0.140, 0.160), 1.0)
	p.commit(near, 0, "Doors")
	_iris(eye, 19.0, EYE, true)
	for k in 2:
		_door_light(o.x + float(DOOR_X[k]), street, k)

# 업데이트 내역을 펴는 자리. 긴 글이 얹히므로 등 두 개와 배관 한 줄뿐인 조용한 벽이다.
func _board_scene() -> void:
	var p: MeshPainter = layer()
	var o: Vector2 = BOARD_AT
	p.rect_v(o.x - 40.0, o.y + 300.0, 1360.0, 460.0, Color(0.012, 0.017, 0.024, 0.0), Color(0.012, 0.017, 0.024, 0.55))
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.18)
	BackdropProps.tube_h(p, o.x - 60.0, o.y + 700.0, 1420.0, 9.0, STEEL.darkened(0.30))
	for x in [118.0, 610.0, 1210.0]:
		BackdropProps.flange_h(p, o.x + float(x), o.y + 700.0, 9.0, STEEL.darkened(0.30))
	p.grain = 0.0
	# 갓등 두 개. 바닥이 보이지 않는 벽이라 빛 웅덩이 없이 벽을 타고 스러진다.
	for e in [[250.0, 1.0], [890.0, 0.55]]:
		var at: Vector2 = o + Vector2(float(e[0]), 18.0)
		p.rect(at.x - 1.0, at.y - 60.0, 2.0, 54.0, STEEL.darkened(0.45))
		p.poly_v(PackedVector2Array([at + Vector2(-7.0, -8.0), at + Vector2(7.0, -8.0), at + Vector2(24.0, 8.0), at + Vector2(-24.0, 8.0)]), at.y - 8.0, STEEL.lightened(0.2), at.y + 8.0, STEEL.darkened(0.25), 1.0)
		p.begin_light()
		p.glow(at + Vector2(0.0, 9.0), 20.0, 7.0, Color(1.0, 0.90, 0.74, 0.95), 1.2)
		p.glow(at + Vector2(0.0, 10.0), 90.0, 48.0, Color(SODIUM.r, SODIUM.g, SODIUM.b, 0.36 * float(e[1])))
		p.shaft(at + Vector2(0.0, 8.0), PI * 0.5, 460.0, 40.0, 560.0, Color(SODIUM.r, SODIUM.g, SODIUM.b, 0.22 * float(e[1])), 1.5, 1.4)
		p.end_light()
	p.commit(near, 0, "Board")

func _door(p: MeshPainter, x: float, street: float, kind: int) -> void:
	var top: float = street - DOOR_H
	var h: float = DOOR_H
	var c: Color = Color(0.150, 0.172, 0.194)
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.20)
	# 문틀. 벽보다 앞으로 나와 있어 왼쪽 모서리가 빛을 받는다.
	p.rect(x - 88.0, top - 22.0, 184.0, h + 22.0, Color(0, 0, 0, 0.35))
	p.rect_v(x - 86.0, top - 24.0, 172.0, h + 24.0, c.lightened(0.10), c.darkened(0.40))
	p.rect(x - 86.0, top - 24.0, 172.0, 2.5, c.lightened(0.34))
	p.rect(x - 86.0, top - 24.0, 2.0, h + 24.0, c.lightened(0.20))
	p.rect(x - 66.0, top - 4.0, 132.0, h + 4.0, Color(0.012, 0.016, 0.022))
	# 문 위 등갓
	p.rect_v(x - 40.0, top - 62.0, 80.0, 13.0, c.lightened(0.16), c.darkened(0.3))
	p.rect(x - 34.0, top - 49.0, 68.0, 4.0, Color(0.30, 0.30, 0.30))
	if kind == 0:
		for s in 2:
			var dx: float = x - 62.0 + s * 63.0
			p.rect_v(dx, top, 61.0, h, c.lightened(0.04), c.darkened(0.34))
			p.rect(dx, top, 61.0, 1.5, c.lightened(0.24))
			p.rect(dx, top, 1.5, h, c.lightened(0.14))
			# 가로 골이 진 철판
			for e in [[16.0, 62.0], [90.0, 40.0], [142.0, 62.0]]:
				p.rect_v(dx + 9.0, top + float(e[0]), 43.0, float(e[1]), c.darkened(0.34), c.darkened(0.16))
				p.rect(dx + 9.0, top + float(e[0]) + float(e[1]), 43.0, 1.5, c.lightened(0.16))
		p.rect(x - 2.0, top, 3.0, h, Color(0, 0, 0, 0.65))
		for s in [-1.0, 1.0]:
			p.rect(x + float(s) * 12.0 - 2.5, top + 98.0, 5.0, 30.0, c.lightened(0.42))
			p.rect(x + float(s) * 12.0 + 2.5, top + 100.0, 2.0, 30.0, Color(0, 0, 0, 0.4))
		BackdropProps.hazard_band(p, x - 62.0, street - 26.0, 124.0, 16.0, Color(0.40, 0.31, 0.13), Color(0.045, 0.048, 0.050), 24.0)
	else:
		p.rect_v(x - 62.0, top, 124.0, h, c.lightened(0.07), c.darkened(0.30))
		p.rect(x - 62.0, top, 124.0, 1.5, c.lightened(0.26))
		p.rect(x - 46.0, top + 22.0, 92.0, 92.0, Color(0.02, 0.03, 0.04))
		p.grain = 0.0
		p.rect_v(x - 43.0, top + 25.0, 86.0, 86.0, Color(0.120, 0.165, 0.215), Color(0.062, 0.094, 0.130))
		p.quad(Vector2(x - 32.0, top + 111.0), Vector2(x + 4.0, top + 25.0), Vector2(x + 22.0, top + 25.0), Vector2(x - 14.0, top + 111.0), Color(1, 1, 1, 0.02), Color(1, 1, 1, 0.09), Color(1, 1, 1, 0.09), Color(1, 1, 1, 0.02))
		p.rect(x - 1.5, top + 25.0, 3.0, 86.0, c.darkened(0.2))
		p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.20)
		p.rect(x - 46.0, top + 148.0, 92.0, 6.0, c.lightened(0.40))
		p.rect(x - 46.0, top + 154.0, 92.0, 3.0, Color(0, 0, 0, 0.4))
		p.rect_v(x - 46.0, top + 186.0, 92.0, 40.0, c.darkened(0.30), c.darkened(0.12))
	p.grain = 0.0

func _door_light(x: float, street: float, k: int) -> void:
	var tone: Color = SODIUM if k == 0 else COLD
	var top: float = street - DOOR_H
	var o: MeshPainter = layer()
	o.rect_v(x - 62.0, top, 124.0, DOOR_H, tone.darkened(0.66), tone.darkened(0.22))
	o.rect_v(x - 36.0, top + 16.0, 70.0, DOOR_H - 24.0, tone.darkened(0.52), tone.darkened(0.10))
	o.quad(Vector2(x - 62.0, top), Vector2(x - 36.0, top + 16.0), Vector2(x - 36.0, street - 8.0), Vector2(x - 62.0, street), Color(0.10, 0.11, 0.12), Color(0.20, 0.19, 0.17), Color(0.30, 0.27, 0.22), Color(0.12, 0.12, 0.12))
	o.rect_v(x + 34.0, top, 28.0, DOOR_H, tone.darkened(0.74), tone.darkened(0.44))
	o.begin_light()
	o.glow(Vector2(x, street - 100.0), 280.0, 240.0, Color(tone.r, tone.g, tone.b, 0.20), 1.5)
	o.quad(Vector2(x - 60.0, street), Vector2(x + 62.0, street), Vector2(x + 200.0, street + 160.0), Vector2(x - 200.0, street + 160.0), Color(tone.r, tone.g, tone.b, 0.34), Color(tone.r, tone.g, tone.b, 0.34), Color(tone.r, tone.g, tone.b, 0.0), Color(tone.r, tone.g, tone.b, 0.0))
	o.end_light()
	var om: MeshInstance2D = o.commit(near, 0, "OpenDoor%d" % k)
	om.visible = false
	_doors.append(om)
	var l: MeshPainter = layer()
	l.begin_light()
	l.rect(x - 34.0, top - 49.0, 68.0, 4.0, Color(tone.r, tone.g, tone.b, 1.0))
	l.glow(Vector2(x, top - 46.0), 60.0, 16.0, Color(1.0, 0.96, 0.90, 0.60), 1.2)
	l.glow(Vector2(x, top - 42.0), 190.0, 90.0, Color(tone.r, tone.g, tone.b, 0.50))
	l.shaft(Vector2(x, top - 46.0), PI * 0.5, 300.0, 110.0, 470.0, Color(tone.r, tone.g, tone.b, 0.50), 1.3, 0.55)
	l.glow(Vector2(x, street + 6.0), 280.0, 22.0, Color(tone.r, tone.g, tone.b, 0.62), 1.3)
	l.glow(Vector2(x, street + 70.0), 150.0, 90.0, Color(tone.r, tone.g, tone.b, 0.16), 1.4)
	l.end_light()
	_lamps.append(l.commit(near, 0, "DoorLight%d" % k))

# ── 옥상과 요원 ───────────────────────────────────────────

# 오른쪽 아래 옥상 난간과 요원. 난간 아래 어두운 면은 새 소식이 얹히는 자리다.
func _ledge() -> void:
	var p: MeshPainter = layer()
	var y: float = 610.0
	var x: float = 904.0
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.26)
	p.rect_v(x, y, 640.0, 780.0, Color(0.058, 0.071, 0.086), Color(0.022, 0.029, 0.038))
	p.rect_v(x - 14.0, y - 11.0, 660.0, 17.0, Color(0.190, 0.220, 0.252), Color(0.074, 0.090, 0.108))
	p.grain = 0.0
	p.rect(x - 14.0, y - 11.0, 660.0, 2.0, Color(0.44, 0.53, 0.62))
	BackdropProps.shade_below(p, x, y + 6.0, 640.0, 26.0, 0.55)
	p.rect_h(x, y + 6.0, 16.0, 780.0, Color(0.62, 0.42, 0.24, 0.22), Color(0.62, 0.42, 0.24, 0.0))
	# 옥상 설비. 요원보다 어둡고 낮게 둔다.
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.16)
	var c: Color = Color(0.064, 0.080, 0.098)
	BackdropProps.tube_v(p, 1226.0, y - 236.0, 226.0, 2.8, c)
	for e in [[-212.0, 36.0], [-186.0, 28.0], [-160.0, 20.0]]:
		p.rect(1226.0 - float(e[1]), y + float(e[0]), float(e[1]) * 2.0, 2.4, c)
	p.cable(Vector2(1226.0, y - 222.0), Vector2(1330.0, y - 130.0), 16.0, 1.8, c)
	p.rect_v(1168.0, y - 62.0, 78.0, 52.0, c.lightened(0.04), c.darkened(0.45))
	p.rect(1160.0, y - 69.0, 94.0, 8.0, c.lightened(0.10))
	for k in 4:
		p.rect(1178.0, y - 50.0 + k * 9.0, 58.0, 3.0, Color(0.014, 0.019, 0.026))
	p.grain = 0.0
	p.push(Vector2(1046.0, y - 10.0), Vector2(2.52, 2.52))
	agent(p)
	p.pop()
	p.commit(near, 0, "Ledge")

# 요원의 뒷모습. 원점은 발밑이고 키는 100. 단지의 등불이 왼쪽 가장자리에, 달빛이 오른쪽 가장자리에 걸린다.
# 다른 화면에서도 부른다. 가장자리 빛의 색은 그 화면의 등에 맞춘다.
static func agent(p: MeshPainter, cool: Color = Color(0.56, 0.74, 0.92, 0.95), warm: Color = Color(0.98, 0.70, 0.42, 0.95), eye: Color = EYE) -> void:
	var lo: Color = Color(0.020, 0.027, 0.037)
	var hi: Color = Color(0.070, 0.088, 0.110)
	var mid_c: Color = Color(0.044, 0.056, 0.072)
	var f: float = 0.36
	p.glow(Vector2(2.0, 0.6), 24.0, 2.6, Color(0, 0, 0, 0.85), 1.1)
	# 다리
	for e in [
		[-13.0, -46.0, -0.6, -46.0, -1.8, -35.0, -3.6, -25.0, -4.6, -14.0, -5.0, -5.5, -4.4, -2.0, -4.4, 0.0, -4.4, 0.0, -15.6, 0.0, -15.6, 0.0, -15.2, -2.4, -11.6, -5.2, -11.8, -14.0, -12.8, -25.0, -14.0, -36.0],
		[0.2, -46.0, 12.8, -46.0, 13.8, -36.0, 12.8, -25.0, 12.2, -14.0, 11.8, -5.4, 14.6, -2.4, 14.8, 0.0, 14.8, 0.0, 3.6, 0.0, 3.6, 0.0, 4.2, -5.0, 4.2, -14.0, 3.2, -25.0, 1.6, -35.0]]:
		p.poly_v(_pts(e), -46.0, mid_c, 0.0, lo, f)
	# 무릎받이와 장화 끈
	for sx in [-12.0, 3.4]:
		p.rect_v(float(sx), -29.0, 8.6, 6.4, hi.darkened(0.15), mid_c)
		p.rect(float(sx) + 0.6, -12.0, 7.2, 1.0, hi.darkened(0.25))
		p.rect(float(sx) + 0.6, -8.6, 7.2, 1.0, hi.darkened(0.25))
	# 오른팔
	p.poly_v(_pts([11.5, -83.0, 16.4, -81.0, 19.4, -74.0, 20.6, -64.0, 20.0, -54.0, 19.4, -46.5, 18.0, -42.6, 15.4, -43.6, 14.8, -48.0, 14.8, -56.0, 14.8, -64.0, 13.0, -72.0]), -83.0, hi, -42.0, lo, f)
	# 윗옷. 왼쪽 자락이 바람에 들린다.
	p.poly_v(_pts([-5.0, -87.0, -11.6, -84.4, -16.0, -80.0, -15.6, -70.0, -12.8, -60.0, -13.0, -52.0, -15.4, -45.0, -19.6, -39.6, -19.6, -39.6, -8.0, -42.6, 2.0, -41.2, 13.6, -43.0, 13.6, -43.0, 12.4, -52.0, 12.2, -60.0, 15.0, -70.0, 15.8, -80.0, 11.8, -84.4, 5.0, -87.0]), -87.0, hi, -41.0, lo, f)
	# 허리띠와 주머니
	p.rect_v(-13.0, -54.6, 25.6, 3.2, mid_c.lightened(0.05), lo)
	for sx in [-12.6, -6.0, 7.4]:
		p.rect_v(float(sx), -53.6, 5.0, 6.4, hi.darkened(0.12), lo)
	# 배낭
	p.poly_v(_pts([-8.4, -81.0, 8.6, -81.0, 10.2, -78.0, 10.4, -62.0, 9.0, -58.0, -8.8, -58.0, -10.2, -62.0, -10.0, -78.0]), -81.0, hi.lightened(0.05), -58.0, mid_c, f)
	p.rect(-9.6, -73.4, 19.6, 1.0, lo)
	p.rect(-9.6, -66.0, 19.6, 1.0, lo)
	p.rect_v(-5.4, -72.0, 11.0, 5.0, hi.lightened(0.09), hi)
	p.rect(-1.0, -70.6, 3.2, 1.6, Color(eye.r * 0.75, eye.g * 0.75, eye.b * 0.75))
	# 왼팔과 권총
	p.poly(PackedVector2Array([Vector2(-25.2, -50.0), Vector2(-21.4, -49.2), Vector2(-25.2, -35.4), Vector2(-28.2, -36.4)]), Color(0.014, 0.018, 0.024), f)
	p.poly_v(_pts([-11.5, -83.6, -16.6, -81.2, -19.8, -75.0, -22.4, -66.0, -24.4, -55.0, -25.4, -48.6, -23.0, -45.4, -20.4, -47.0, -19.4, -54.0, -17.4, -63.0, -13.4, -72.0]), -83.0, hi, -45.0, lo.lightened(0.02), f)
	# 어깨 장갑
	p.poly_v(_pts([-9.4, -85.6, -15.4, -83.2, -19.0, -77.4, -18.6, -73.6, -13.2, -75.6, -9.0, -80.0]), -86.0, hi.lightened(0.10), -73.0, mid_c, f)
	p.poly_v(_pts([9.4, -85.6, 15.4, -83.2, 18.8, -77.4, 18.4, -73.6, 13.2, -75.6, 9.0, -80.0]), -86.0, hi.lightened(0.12), -73.0, mid_c, f)
	# 깃과 헬멧. 얼굴은 단지 쪽이라 바이저 끝만 보인다.
	p.poly_v(_pts([-7.6, -88.4, -4.0, -90.6, 5.0, -90.6, 8.4, -88.0, 8.0, -83.0, 0.0, -81.4, -8.0, -83.0]), -90.6, hi.lightened(0.04), -81.0, lo, f)
	p.poly_v(_pts([-7.4, -93.4, -6.6, -98.0, -2.6, -101.4, 2.4, -101.4, 6.4, -98.2, 7.4, -93.0, 6.4, -88.2, 2.6, -85.6, -2.8, -85.8, -6.4, -88.4]), -101.5, hi.lightened(0.12), -85.6, lo, f)
	p.poly_v(_pts([-7.7, -95.6, -4.8, -96.4, -4.2, -92.4, -5.0, -89.0, -7.0, -89.6]), -96.4, Color(eye.r * 0.07, eye.g * 0.11, eye.b * 0.13), -89.0, Color(eye.r * 0.03, eye.g * 0.033, eye.b * 0.042), 0.2)
	p.disc(Vector2(3.4, -92.0), 2.7, mid_c)
	p.disc(Vector2(3.4, -92.0), 1.9, hi.lightened(0.10))
	p.path(_pts([-1.0, -101.2, 1.6, -97.0, 2.4, -92.0], false), 0.5, lo)
	# 가장자리 빛
	for e in [
		[1.0, -101.4, 5.2, -99.4, 7.2, -94.6, 6.8, -89.4], [8.0, -85.6, 14.6, -83.2, 18.4, -77.6], [18.6, -74.0, 20.4, -65.0, 20.0, -54.0, 19.2, -46.0],
		[13.4, -45.0, 13.6, -36.0, 12.6, -25.0], [12.2, -21.0, 12.0, -13.0, 11.8, -6.0]]:
		UiInk.stroke(p, _pts(e, false), 0.80, cool, 1.0, 0.30)
	for e in [
		[-4.0, -100.6, -7.0, -97.0, -7.6, -92.4], [-9.6, -85.4, -15.2, -83.0, -18.8, -77.4], [-19.6, -75.0, -22.4, -66.0, -24.4, -55.0, -25.2, -49.0],
		[-13.2, -52.0, -15.4, -45.4, -19.4, -40.0], [-14.0, -37.0, -12.8, -25.0, -12.0, -15.0], [-11.8, -12.0, -11.8, -5.4, -15.2, -2.0]]:
		UiInk.stroke(p, _pts(e, false), 0.76, warm, 1.0, 0.30)
	p.begin_light()
	p.glow(Vector2(-7.2, -93.2), 5.0, 5.6, Color(eye.r, eye.g, eye.b, 0.62), 1.6)
	p.end_light()

# 숫자를 둘씩 묶어 부드러운 윤곽선으로 바꾼다.
static func _pts(e: Array, closed: bool = true) -> PackedVector2Array:
	var a: PackedVector2Array = PackedVector2Array()
	for k in range(0, e.size(), 2):
		a.append(Vector2(float(e[k]), float(e[k + 1])))
	return UiInk.curve(a, closed, 4)
