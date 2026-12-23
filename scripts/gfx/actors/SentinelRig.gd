class_name SentinelRig
extends MachineRig

# 격납고의 파수 기계 SENTINEL. 맞는 몸은 가운데 장갑 눈(가로 95, 세로 68)이고, 격납 요람에서 떼어 온 고리 네 조각이
# 그 둘레를 돈다. 고리는 판정이 없는 틀이라 몸보다 뒤에 가늘게 그린다.
#
# 고리가 곧 상태다. 몸에 붙어 닫히면 맞지 않는 때, 벌어질수록 열이 찬 때, 활짝 벌어지면 식히느라 멈춘 때(때릴 때)다.
# 돌진하기 전에는 고리가 뒤로 쏠리고 등 쪽 분사구가 켜져서 어느 쪽으로 올지 보인다.
# 페이즈가 바뀌면 눈빛이 흰색, 호박색, 빨강으로 변하고 갑옷이 깨져 간다.

const HULL := Color(0.41, 0.46, 0.66)
const HULL_DEEP := Color(0.265, 0.30, 0.46)
const PLATE := Color(0.63, 0.68, 0.83)
const FRAME := Color(0.29, 0.315, 0.415)
const ARMOR := Color(0.72, 0.75, 0.83)
const GUARD := Color(0.475, 0.515, 0.645)      # 고리 장갑. 맞는 몸보다 어두워야 눈이 몸으로 간다
const DARK := Color(0.115, 0.125, 0.175)
const CAUTION := Color(0.95, 0.66, 0.22)
const HOT := Color(1.0, 0.47, 0.14)
const ALARM := Color(1.0, 0.36, 0.20)
const LENS: Array = [Color(0.84, 0.92, 1.0), Color(1.0, 0.70, 0.26), Color(1.0, 0.30, 0.22)]

const SHELL_T: int = 0
const SHELL_B: int = 1
const EYE: int = 2
const LID_T: int = 3
const LID_B: int = 4
const SEG: int = 5              # 5~8 고리 조각. 오른쪽 위부터 시계 방향
const SLEEVE: int = 9           # 9~12 조각을 미는 유압 통
const POD_L: int = 13
const POD_R: int = 14
const CREST: int = 15
const JET: int = 16
const LAMP_L: int = 17
const LAMP_R: int = 18
const LAMP_BAY: int = 19
const HEAT: int = 20
const CORE: int = 21
const IRIS: int = 22

const RING_IN: float = 51.0
const RING_OUT: float = 64.0
const TRAVEL: float = 17.0      # 고리가 닫힌 자리에서 활짝 벌어질 때까지 움직이는 거리

var _tier: int = 0
var _open: float = 0.0
var _ring: float = 0.0          # 고리 전체가 돌아간 각도
var _ring_to: float = 0.0
var _sag: float = 0.0
var _lid: float = 0.6
var _eye: float = 0.0
var _heat: float = 0.0
var _jet: float = 0.0
var _jet_a: float = 0.0
var _pod: float = 0.0
var _bay: float = 0.0
var _lean: float = 0.0
var _back: Vector2 = Vector2.ZERO
var _look: Vector2 = Vector2(0.0, 0.3)
var _beat: float = 0.0
var _boom: float = 0.0
var _freeze_was: bool = false
var _quiet: bool = false

func _init() -> void:
	head_top = -70.0
	middle = 0.0
	bounds = Rect2(-190.0, -190.0, 380.0, 380.0)

# 페이즈마다 깨진 정도가 다른 메시 세 장을 미리 만든다. 싸우는 도중에 만들면 그 순간 화면이 멈칫한다.
func mount(parent: Node2D, key: String) -> ActorRig:
	super.mount(parent, key + "0")
	for i in [1, 2, 0]:
		_tier = int(i)
		repaint("%s%d" % [key, _tier])
	_key = key
	return self

func _leaves_body() -> bool:
	return false

func _paint_aura(_p: ActorPainter) -> void:
	pass

func _paint_mark(_p: ActorPainter) -> void:
	pass

func _place_marks() -> void:
	pass

# 주인이 얹던 네모 신호(폭탄 점, 날개 막대, 원 두 개짜리 열기)는 이 그림의 등과 틈새 빛이 대신한다.
func _watch_marks() -> void:
	if _quiet:
		return
	for n in ["bomb_dot", "wing_l", "wing_r", "_heat_glow"]:
		var c: CanvasItem = host.get(n) as CanvasItem
		if c != null:
			c.visible = false
			_quiet = str(n) == "_heat_glow"

# ── 그리기 ────────────────────────────────────────────────

func _arc(r0: float, r1: float, a0: float, a1: float, cut: float = 0.0, seg: int = 12) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in seg + 1:
		var a: float = lerpf(a0 + cut, a1 - cut, float(i) / float(seg)) - PI * 0.5
		out.append(Vector2(cos(a), sin(a)) * r1)
	for i in seg + 1:
		var a: float = lerpf(a1, a0, float(i) / float(seg)) - PI * 0.5
		out.append(Vector2(cos(a), sin(a)) * r0)
	return out

func _on_ring(a: float, r: float) -> Vector2:
	return Vector2(sin(a), -cos(a)) * r

func _paint(p: ActorPainter) -> void:
	var lens: Color = LENS[_tier]
	_paint_fire(p)
	for i in 4:
		_paint_segment(p, i, lens)
	_paint_core(p, lens)
	_paint_pods(p)
	_paint_crest(p)
	_paint_shell_bottom(p, lens)
	_paint_shell_top(p)
	_paint_signals(p)

# 몸 뒤에 깔리는 열기와 분사 불길. 구운 몸도 그대로 쓴다.
func _paint_fire(p: ActorPainter) -> void:
	# 열기
	p.bone = HEAT
	p.outline = false
	p.chan = 2
	p.glow(Vector2.ZERO, 96.0, 84.0, Color(HOT.r, HOT.g, HOT.b, 0.34), 1.7, 28, 6)
	p.chan = 0
	# 분사 불길
	p.bone = JET
	p.flare([Vector2(-2.0, -5.0), Vector2(12.0, -8.0), Vector2(30.0, -4.6), Vector2(62.0, 0.0), Vector2(30.0, 4.6), Vector2(12.0, 8.0), Vector2(-2.0, 5.0)],
			Vector2(8.0, 0.0), Color(1.0, 0.88, 0.62, 0.95), Color(1.0, 0.45, 0.12, 0.0))
	p.glow(Vector2(10.0, 0.0), 44.0, 26.0, Color(1.0, 0.50, 0.18, 0.40), 2.0, 20)
	p.outline = true

func _paint_segment(p: ActorPainter, i: int, lens: Color) -> void:
	# 몸통에 박힌 유압 통
	p.bone = SLEEVE + i
	p.sep = 0.0
	p.plate(1.4)
	p.shape(p.box(-3.6, -46.0, 3.6, -24.0, 1.0), FRAME.darkened(0.25))
	p.outline = false
	p.shape(p.box(-4.2, -46.6, 4.2, -43.4, 0.6), FRAME)
	p.outline = true
	p.bone = SEG + i
	p.plate(0.8)
	p.shape(p.box(-1.7, -56.0, 1.7, -30.0, 0.4), ARMOR.darkened(0.28))
	# 세 번째 페이즈에서는 오른쪽 위 조각이 반쯤 부서져 있다.
	var broken: bool = _tier >= 2 and i == 0
	var a1: float = 0.10 if broken else 0.725
	p.sep = 0.5
	p.plate(1.8)
	var base: PackedVector2Array = _arc(RING_IN, RING_OUT - 3.0, -0.725, a1, 0.04)
	if broken:
		base.insert(13, _on_ring(0.02, 57.0))
		base.insert(14, _on_ring(0.13, 54.5))
	p.shape(base, FRAME)
	# 바깥 장갑판
	p.dome = 0.35
	p.plate(1.7)
	p.shape(_arc(RING_IN + 4.4, RING_OUT + 1.6, -0.655, -0.075, 0.035, 9), GUARD)
	if not broken:
		p.shape(_arc(RING_IN + 4.4, RING_OUT + 1.6, 0.075, 0.655, 0.035, 9), GUARD)
	p.sep = 0.0
	p.outline = false
	# 가운데 이음매의 주의 표시와 볼트
	p.plate(0.5)
	p.shape(_arc(RING_IN + 5.4, RING_OUT - 2.4, -0.055, 0.055, 0.0, 3), CAUTION)
	p.stroke([_on_ring(-0.012, RING_IN + 6.0), _on_ring(0.030, RING_OUT - 3.0)], 1.3, DARK)
	for a in [-0.56, -0.17, 0.17, 0.56]:
		if broken and float(a) > 0.0:
			continue
		p.disc(_on_ring(float(a), RING_IN + 9.4), 1.0, 1.0, FRAME.darkened(0.3), 0.0, 8)
	p.stroke([_on_ring(-0.61, RING_IN + 6.4), _on_ring(-0.36, RING_IN + 6.4), _on_ring(-0.12, RING_IN + 6.4)], 0.8, GUARD.darkened(0.45))
	p.stroke([_on_ring(-0.37, RING_IN + 6.4), _on_ring(-0.365, RING_OUT + 1.0)], 0.7, GUARD.darkened(0.45))
	if not broken:
		p.stroke([_on_ring(0.61, RING_IN + 6.4), _on_ring(0.36, RING_IN + 6.4), _on_ring(0.12, RING_IN + 6.4)], 0.8, GUARD.darkened(0.45))
		p.stroke([_on_ring(0.37, RING_IN + 6.4), _on_ring(0.365, RING_OUT + 1.0)], 0.7, GUARD.darkened(0.45))
	if _tier >= 1 and i != 2:
		p.stroke([_on_ring(-0.40, RING_OUT + 1.0), _on_ring(-0.34, RING_OUT - 3.0), _on_ring(-0.38, RING_OUT - 5.4), _on_ring(-0.31, RING_IN + 5.0)], 0.9, DARK)
	# 양 끝 표시등. 고리가 벌어진 만큼 밝다.
	p.chan = 3
	for a in [-0.695, 0.695]:
		if broken and float(a) > 0.0:
			continue
		p.lamp(_on_ring(float(a), RING_IN + 5.0), 1.5, lens, 5.0, 0.55)
	if broken:
		p.lamp(_on_ring(0.09, 55.5), 1.7, HOT, 7.0, 0.7)
	p.chan = 0
	p.outline = true

func _paint_core(p: ActorPainter, lens: Color) -> void:
	# 껍질 속. 열이 차면 위아래 껍질이 벌어져 이 틈이 달아오른다.
	p.bone = CORE
	p.plate(1.0)
	p.shape(p.rounded([Vector2(-44.0, -7.0), Vector2(-30.0, -24.0), Vector2(30.0, -24.0), Vector2(44.0, -7.0), Vector2(44.0, 7.0), Vector2(30.0, 24.0),
			Vector2(-30.0, 24.0), Vector2(-44.0, 7.0)], 3.0), DARK)
	p.outline = false
	p.lit(1.0, 2)
	p.shape(p.box(-43.0, -3.4, -19.0, 3.4), HOT)
	p.shape(p.box(19.0, -3.4, 43.0, 3.4), HOT)
	p.chan = 0
	# 눈
	p.plate(0.6)
	p.dome = 0.0
	p.disc(Vector2.ZERO, 20.6, 20.6, Color(0.035, 0.04, 0.065), 0.0, 30)
	p.bone = IRIS
	p.plate(1.0)
	p.disc(Vector2.ZERO, 14.6, 14.6, FRAME.darkened(0.30), 0.0, 28)
	p.disc(Vector2.ZERO, 11.8, 11.8, Color(0.05, 0.055, 0.09), 0.0, 24)
	for i in 8:
		var a: float = TAU * float(i) / 8.0
		p.stroke([Vector2(cos(a), sin(a)) * 11.8, Vector2(cos(a), sin(a)) * 14.2], 1.1, DARK)
	p.bone = EYE
	p.lit(1.0, 1)
	p.disc(Vector2.ZERO, 9.4, 9.4, lens, 0.0, 24)
	p.disc(Vector2.ZERO, 6.4, 6.4, lens.lerp(Color.WHITE, 0.55), 0.0, 20)
	p.lit()
	p.disc(Vector2.ZERO, 3.7, 3.7, Color(0.06, 0.07, 0.12), 0.0, 16)
	p.chan = 1
	p.disc(Vector2(-2.6, -2.9), 1.7, 1.7, Color(1.0, 1.0, 1.0, 0.9), 0.0, 10)
	p.glow(Vector2.ZERO, 40.0, 40.0, Color(lens.r, lens.g, lens.b, 0.42), 2.2, 24, 5)
	p.chan = 0
	# 눈꺼풀. 다 열려도 위아래를 조금 가려 노려보는 눈이 된다.
	p.sep = 0.4
	for bone_id in [LID_T, LID_B]:
		var s: float = -1.0 if int(bone_id) == LID_T else 1.0
		p.bone = int(bone_id)
		p.plate(1.6)
		p.dome = 0.6
		# 맞물리는 선이 가운데가 처진 V 자라 반쯤 감기면 노려보는 눈이 된다.
		var half: Array = [Vector2(-20.0, -6.0)]
		var from: float = 0.42 if s < 0.0 else 0.0      # 위 꺼풀은 V 자 끝보다 위에서 시작해야 선이 꼬이지 않는다
		for k in 11:
			var a: float = lerpf(PI - from, from, float(k) / 10.0)
			half.append(Vector2(cos(a) * 20.4, sin(a) * 19.0 * s))
		half.append(Vector2(20.0, -6.0))
		half.append(Vector2(0.0, 3.4))
		p.shape(PackedVector2Array(half), FRAME if s < 0.0 else FRAME.darkened(0.18))
		p.stroke([Vector2(-19.0, -5.4 + 0.9 * s), Vector2(0.0, 3.4 + 0.9 * s), Vector2(19.0, -5.4 + 0.9 * s)], 1.4, PLATE if s < 0.0 else FRAME.lightened(0.18))
	p.sep = 0.0
	p.outline = true

func _paint_pods(p: ActorPainter) -> void:
	for bone_id in [POD_L, POD_R]:
		var s: float = -1.0 if int(bone_id) == POD_L else 1.0
		p.bone = int(bone_id)
		p.sep = 0.4
		p.plate(1.4)
		p.shape(p.rounded([Vector2(-10.0 * s, -10.0), Vector2(6.0 * s, -8.4), Vector2(8.4 * s, -5.6), Vector2(8.4 * s, 6.2), Vector2(6.0 * s, 9.0), Vector2(-10.0 * s, 10.6)], 1.4), FRAME)
		p.sep = 0.0
		p.outline = false
		for i in 3:
			p.disc(Vector2(5.8 * s, -4.6 + 4.7 * float(i)), 1.7, 1.9, DARK.darkened(0.35), 0.0, 10)
		p.outline = true

func _paint_crest(p: ActorPainter) -> void:
	# 등 위 방열판. 열이 찰수록 솟는다.
	p.bone = CREST
	p.outline = false
	p.lit(1.0, 2)
	p.shape(p.box(-14.0, -36.0, 14.0, -28.0), HOT)
	p.outline = true
	p.plate(0.9)
	for i in 5:
		var x: float = -12.8 + 6.4 * float(i)
		var h: float = 41.0 - absf(float(i) - 2.0) * 1.7
		p.shape(p.rounded([Vector2(x - 2.0, -h), Vector2(x + 2.0, -h), Vector2(x + 2.2, -27.0), Vector2(x - 2.2, -27.0)], 0.7), FRAME)

func _paint_shell_bottom(p: ActorPainter, lens: Color) -> void:
	p.bone = SHELL_B
	# 떠 있게 하는 아래 분사구 둘
	for s in [-1.0, 1.0]:
		var x: float = 25.0 * float(s)
		p.outline = false
		p.chan = 3
		p.glow(Vector2(x, 33.0), 5.0, 13.0, Color(0.78, 0.88, 1.0, 0.85), 1.6, 16)
		p.glow(Vector2(x, 34.0), 15.0, 22.0, Color(0.55, 0.70, 1.0, 0.22), 2.0, 16)
		p.chan = 0
		p.outline = true
		p.plate(0.8)
		p.shape(p.rounded([Vector2(x - 6.6, 22.0), Vector2(x + 6.6, 22.0), Vector2(x + 5.2, 32.4), Vector2(x - 5.2, 32.4)], 0.8), DARK.lightened(0.10))
	# 폭탄 문
	p.plate(1.0)
	p.shape(p.rounded([Vector2(-11.0, 28.0), Vector2(11.0, 28.0), Vector2(8.4, 36.6), Vector2(-8.4, 36.6)], 1.0), FRAME.darkened(0.2))
	var pts: Array = [Vector2(47.0, 1.4), Vector2(43.6, 13.0), Vector2(31.0, 26.0), Vector2(14.0, 32.6), Vector2(-14.0, 32.6), Vector2(-31.0, 26.0),
			Vector2(-43.6, 13.0), Vector2(-47.0, 1.4)]
	p.sep = 0.4
	p.plate(3.4)
	p.dome = 0.75
	p.shape(_shell(pts, 1.0), HULL_DEEP)
	p.sep = 0.0
	p.outline = false
	# 옆구리 방열 틈
	for s in [-1.0, 1.0]:
		for i in 3:
			var x: float = (27.0 + 5.4 * float(i)) * float(s)
			p.plate(0.4)
			p.stroke([Vector2(x, 9.0), Vector2(x - 3.4 * float(s), 20.0 - 2.4 * float(i))], 2.7, DARK)
			p.lit(1.0, 2)
			p.stroke([Vector2(x - 0.3 * float(s), 10.0), Vector2(x - 3.0 * float(s), 19.0 - 2.4 * float(i))], 1.3, HOT)
	p.lit()
	p.emit = 0.0
	p.plate(0.6)
	p.stroke([Vector2(-12.0, 30.0), Vector2(-9.0, 23.0), Vector2(9.0, 23.0), Vector2(12.0, 30.0)], 0.8, HULL_DEEP.darkened(0.5))
	# 눈 둘레 테의 아래쪽
	p.plate(1.4)
	p.dome = 0.4
	p.shape(_rim(1.0), FRAME.darkened(0.10))
	if _tier >= 1:
		p.stroke([Vector2(-34.0, 23.4), Vector2(-28.0, 16.0), Vector2(-24.0, 17.4), Vector2(-20.6, 10.0)], 1.1, DARK)
		p.lit(1.0, 2)
		p.stroke([Vector2(-32.0, 21.4), Vector2(-28.0, 16.4), Vector2(-24.4, 17.0)], 0.6, HOT)
	p.lit()
	p.outline = true
	p.emit = 0.0
	# 아래 분사구 빛이 눈빛을 따라간다
	p.outline = false
	p.chan = 3
	p.glow(Vector2(0.0, 30.0), 22.0, 9.0, Color(lens.r, lens.g, lens.b, 0.16), 2.0)
	p.chan = 0
	p.outline = true

func _paint_shell_top(p: ActorPainter) -> void:
	p.bone = SHELL_T
	var pts: Array = [Vector2(-47.0, -1.4), Vector2(-44.4, -13.0), Vector2(-33.0, -26.0), Vector2(-17.0, -33.0), Vector2(17.0, -33.0), Vector2(33.0, -26.0),
			Vector2(44.4, -13.0), Vector2(47.0, -1.4)]
	p.sep = 0.4
	p.plate(3.6)
	p.dome = 0.75
	p.shape(_shell(pts, -1.0), HULL)
	p.sep = 0.3
	# 볼 위 덧댄 판. 세 번째 페이즈에서는 오른쪽 판이 떨어져 나가 속이 보인다.
	for s in [-1.0, 1.0]:
		var side: float = float(s)
		var cheek: Array = [Vector2(43.4 * side, -4.0), Vector2(41.0 * side, -13.0), Vector2(31.6 * side, -23.6), Vector2(24.0 * side, -26.4), Vector2(30.4 * side, -13.4), Vector2(32.4 * side, -4.0)]
		p.outline = false
		if _tier >= 2 and side > 0.0:
			p.plate(0.6)
			p.shape(p.rounded(cheek, 1.0), DARK)
			p.lit(1.0, 2)
			p.stroke([Vector2(34.0, -6.0), Vector2(36.4, -12.0), Vector2(32.0, -18.0)], 1.5, HOT)
			p.stroke([Vector2(36.4, -12.0), Vector2(40.0, -8.0)], 1.1, HOT)
			p.lit()
			p.emit = 0.0
			continue
		p.plate(1.8)
		p.dome = 0.5
		p.shape(p.rounded(cheek, 1.6), HULL.lightened(0.16))
	p.sep = 0.0
	# 격납고 번호 7
	p.plate(0.4)
	p.dome = 0.0
	p.stroke([Vector2(-39.6, -13.4), Vector2(-34.4, -13.4), Vector2(-37.6, -6.8)], 1.5, HULL_DEEP.darkened(0.45))
	p.stroke([Vector2(-15.0, -31.6), Vector2(-12.0, -28.0), Vector2(12.0, -28.0), Vector2(15.0, -31.6)], 0.8, HULL.darkened(0.5))
	# 눈 둘레 테의 위쪽. 눈썹처럼 도드라진다.
	p.sep = 0.5
	p.plate(1.8)
	p.dome = 0.5
	var visor: Array = [Vector2(-29.0, -2.2), Vector2(-27.0, -12.0), Vector2(-15.5, -24.6), Vector2(15.5, -24.6), Vector2(27.0, -12.0), Vector2(29.0, -2.2)]
	for k in 13:
		var a: float = lerpf(0.10, PI - 0.10, float(k) / 12.0)
		visor.append(Vector2(cos(a) * 19.0, -sin(a) * 19.0))
	p.shape(PackedVector2Array(visor), PLATE)
	p.sep = 0.0
	p.stroke([Vector2(-24.6, -10.6), Vector2(-14.2, -21.8), Vector2(14.2, -21.8), Vector2(24.6, -10.6)], 0.8, PLATE.darkened(0.45))
	for x in [-24.4, 24.4]:
		p.disc(Vector2(float(x), -5.0), 1.1, 1.1, FRAME, 0.0, 8)
	if _tier >= 1:
		p.stroke([Vector2(18.0, -32.6), Vector2(15.4, -27.6), Vector2(19.4, -24.6), Vector2(16.6, -19.6)], 1.2, DARK)
		p.lit(1.0, 2)
		p.stroke([Vector2(17.4, -31.0), Vector2(15.8, -27.6), Vector2(18.8, -24.8)], 0.6, HOT)
		p.lit()
	p.emit = 0.0
	p.outline = true

# 위나 아래 껍질. 가운데에 눈이 들어갈 반달 모양을 파낸다.
func _shell(edge_pts: Array, side: float) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for q in edge_pts:
		var v: Vector2 = q
		out.append(v)
	for k in 13:
		var a: float = PI * float(k) / 12.0
		# 껍질 바깥을 돌아온 쪽에서 이어지도록 위 껍질은 오른쪽부터, 아래 껍질은 왼쪽부터 판다.
		var x: float = cos(a) * 19.4 * (1.0 if side < 0.0 else -1.0)
		out.append(Vector2(x, side * maxf(sin(a) * 19.4, 1.4)))
	return out

func _rim(side: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 15:
		var a: float = lerpf(0.10, PI - 0.10, float(k) / 14.0)
		out.append(Vector2(cos(a) * 24.0, side * sin(a) * 24.0))
	for k in 15:
		var a: float = lerpf(PI - 0.12, 0.12, float(k) / 14.0)
		out.append(Vector2(cos(a) * 18.8, side * sin(a) * 18.8))
	return out

# 공격 예고등. 평소에는 뼈 크기가 0 이라 보이지 않는다.
func _paint_signals(p: ActorPainter) -> void:
	p.outline = false
	for bone_id in [LAMP_L, LAMP_R]:
		p.bone = int(bone_id)
		p.lit()
		p.disc(Vector2.ZERO, 5.0, 7.0, ALARM, 0.0, 16)
		p.disc(Vector2.ZERO, 2.6, 4.2, Color(1.0, 0.85, 0.66), 0.0, 12)
		p.glow(Vector2.ZERO, 30.0, 30.0, Color(ALARM.r, ALARM.g, ALARM.b, 0.55), 2.0, 20)
	p.bone = LAMP_BAY
	p.lit()
	p.shape(p.box(-7.0, -2.2, 7.0, 2.2, 1.4), ALARM)
	p.shape(p.box(-4.4, -1.1, 4.4, 1.1, 0.6), Color(1.0, 0.85, 0.66))
	p.glow(Vector2(0.0, 2.0), 30.0, 24.0, Color(ALARM.r, ALARM.g, ALARM.b, 0.55), 2.0, 20)
	p.emit = 0.0
	p.outline = true

# ── 3D 로 구운 몸 ─────────────────────────────────────────
# 눈과 열교환기와 고리 끝의 등은 구운 부품이 빛 채널을 따라 스스로 밝아지고, 번지는 빛과 예고등은 예전 그대로 그 위에 얹는다.

func _sheet() -> String:
	return "sentinel"

func _paint_baked(brush: BakedPainter) -> void:
	var p: MachinePainter = brush as MachinePainter
	var lens: Color = LENS[_tier]
	_paint_fire(p)
	for i in 4:
		_bake_segment(p, i, lens)
	p.chan = 2
	p.put("crest2" if _tier >= 2 else "crest0", CREST, Vector2.ZERO, -1.0)
	p.chan = 0
	p.put("pod_l", POD_L, Vector2.ZERO, -1.0)
	p.put("pod_r", POD_R, Vector2.ZERO, -1.0)
	p.chan = 2
	p.put("core", CORE, Vector2.ZERO, 0.0)
	p.chan = 0
	# 눈
	p.put("iris", IRIS, Vector2.ZERO, 0.5, 0.0, false, false)
	p.chan = 1
	p.put("eye%d" % _tier, EYE, Vector2.ZERO, 1.0, 0.0, true, false)
	p.chan = 0
	p.put("lid_b", LID_B, Vector2.ZERO, 1.6, 0.0, true, false)
	p.put("lid_t", LID_T, Vector2.ZERO, 1.8, 0.0, true, false)
	# 아래 분사구에서 내리쏘는 빛
	p.outline = false
	p.bone = SHELL_B
	p.chan = 3
	for s in [-1.0, 1.0]:
		var x: float = 25.0 * float(s)
		p.glow(Vector2(x, 38.0), 5.4, 13.0, Color(0.78, 0.88, 1.0, 0.85), 1.6, 16)
		p.glow(Vector2(x, 39.0), 15.0, 22.0, Color(0.55, 0.70, 1.0, 0.22), 2.0, 16)
	p.chan = 2
	p.put("low%d" % _tier, SHELL_B, Vector2.ZERO, 3.0, 0.0, true)
	p.put("top%d" % _tier, SHELL_T, Vector2.ZERO, 3.4, 0.0, true)
	# 눈빛은 껍질 앞으로 번진다
	p.outline = false
	p.bone = EYE
	p.chan = 1
	p.glow(Vector2.ZERO, 40.0, 40.0, Color(lens.r, lens.g, lens.b, 0.42), 2.2, 24, 5)
	p.bone = SHELL_B
	p.chan = 3
	p.glow(Vector2(0.0, 30.0), 22.0, 9.0, Color(lens.r, lens.g, lens.b, 0.16), 2.0)
	p.chan = 0
	p.outline = true
	_paint_signals(p)

func _bake_segment(p: MachinePainter, i: int, lens: Color) -> void:
	var broken: bool = _tier >= 2 and i == 0        # 세 번째 페이즈에서는 오른쪽 위 조각이 반쯤 부서져 있다
	p.put("sleeve", SLEEVE + i, Vector2.ZERO, -4.0)
	p.put("seg2" if broken else ("seg1" if _tier >= 1 and i != 2 else "seg0"), SEG + i, Vector2.ZERO, -2.0)
	p.outline = false
	p.bone = SEG + i
	p.chan = 3
	for a in [-0.690, 0.690]:
		if broken and float(a) > 0.0:
			continue
		var at: Vector2 = _on_ring(float(a), 56.2)
		p.put("lamp%d" % _tier, SEG + i, at, -1.5, 0.0, false, false)
		p.glow(at, 7.5, 7.5, Color(lens.r, lens.g, lens.b, 0.55), 2.2)
	if broken:
		p.put("lamp3", SEG + i, _on_ring(0.10, 57.0), -1.5, 0.2, false, false)
		p.glow(_on_ring(0.10, 57.0), 12.0, 12.0, Color(HOT.r, HOT.g, HOT.b, 0.70), 2.2)
	p.chan = 0
	p.outline = true

func _dress_baked() -> void:
	# 껍질이 제 뒤의 고리와 유압 통에 그늘을 떨군다
	mat.set_shader_parameter("bars", PackedVector4Array([Vector4(CORE + 100, -26.0, 26.0, 26.0), Vector4(CORE + 100, -42.0, 42.0, 9.0)]))
	mat.set_shader_parameter("bar_z", PackedVector4Array([Vector4(3.0, 3.0, 0.0, 0.0)]))
	# 과열로 멈추면 제 몸에서 방전이 튄다. 때릴 때인 그 순간에 몸이 어둠에 잠기지 않게 눈부심을 덜 탄다.
	mat.set_shader_parameter("calm", 0.15)
	_shed_light()

# 눈빛이 눈꺼풀과 눈썹 테를, 속의 열이 껍질의 안쪽 턱을 물들인다. 밝기는 그때그때의 눈과 열을 따른다.
func _shed_light() -> void:
	var lens: Color = LENS[_tier]
	mat.set_shader_parameter("worn_p", PackedVector4Array([Vector4(EYE, 0.0, 0.0, 9.0), Vector4(CORE, 0.0, 0.0, 8.0)]))
	mat.set_shader_parameter("worn_c", PackedVector4Array([Vector4(lens.r * _eye * 0.9, lens.g * _eye * 0.9, lens.b * _eye * 0.9, 27.0),
			Vector4(HOT.r * _heat * 1.5, HOT.g * _heat * 1.5, HOT.b * _heat * 1.5, 52.0)]))

# ── 움직임 ────────────────────────────────────────────────

func _pose(dt: float) -> void:
	var tier: int = clampi(int(f("phase", 1.0)) - 1, 0, 2)
	if tier != _tier and dt > 0.0:
		_tier = tier
		repaint("%s%d" % [_key, _tier])
	if b("dead"):
		_burst(dt)
		return
	var v: Vector2 = vel()
	var sweep: int = int(f("_sweep_state"))
	var heat_now: float = clampf(f("_heat") / maxf(f("heat_cap", 4.0), 1.0), 0.0, 1.0)
	var way: float = signf(f("_sweep_dir", 1.0)) if sweep != 0 else signf(v.x)
	# 평소 상태. 고리가 반쯤 벌어져 천천히 흔들린다.
	var open_to: float = 0.40 + 0.36 * heat_now
	var rate: float = 5.0
	var lid_to: float = 0.06
	var eye_to: float = 1.0
	var sag_to: float = 0.0
	var jet_to: float = 0.0
	var pod_to: float = 0.0
	var lean_to: float = clampf(v.x / 640.0, -1.0, 1.0) * 0.30
	var back_to: Vector2 = Vector2(-v.x, -v.y * 0.5) * 0.020
	var heat_to: float = heat_now * 0.85
	var tremble: float = 0.0
	if f("_blackout_t") > 0.0:
		open_to = 0.0
		sag_to = 1.0
		eye_to = 0.0
		lid_to = 1.0
		heat_to = 0.0
	elif f("_reignite_t") > 0.0:
		open_to = 1.0
		rate = 7.0
		eye_to = 1.3
		lid_to = 0.0
		heat_to = 0.9
	elif b("self_destruct_active"):
		# 터지기 전. 숨이 가빠지듯 고리가 여닫히고 점점 빨라진다. 초당 두 번 남짓을 넘기지 않는다.
		var u: float = clampf(f("self_destruct_t") / 4.2, 0.0, 1.0)
		_beat += dt * lerpf(0.9, 2.3, u)
		var pulse: float = 0.5 + 0.5 * sin(_beat * TAU)
		open_to = 0.12 + 0.62 * pulse
		rate = 16.0
		lid_to = 0.0
		eye_to = 0.75 + 0.45 * pulse
		heat_to = 0.55 + 0.45 * pulse
		tremble = 0.8 + 1.4 * u
	elif b("intro_hold"):
		open_to = 0.0
		lid_to = 0.62
		rate = 2.0
	elif f("phase_freeze_t") > 0.0 and f("_purge_t") <= 0.0:
		# 페이즈가 바뀌는 동안은 맞지 않는다. 고리가 몸에 붙어 닫힌 채 한 칸 돌아가 다시 물린다.
		open_to = 0.0
		rate = 12.0
		lid_to = 0.75 if f("phase_freeze_t") > 0.35 else 0.0
		eye_to = 0.7
	elif f("stall_t") > 0.0:
		open_to = 1.0
		sag_to = 1.0
		lid_to = 0.55
		eye_to = 0.45 + 0.15 * sin(clock * 9.0)
		heat_to = 1.0
		lean_to = 0.16 * sin(clock * 2.1)
		tremble = 1.0
	elif f("_purge_t") > 0.0:
		open_to = 1.0
		rate = 9.0
		lid_to = 0.45
		heat_to = 1.0
		tremble = 1.2
	if sweep == 1 or sweep == 3:
		# 돌진 예고. 뒤로 몸을 젖히고 등 쪽 분사구에 불을 붙인다.
		open_to = 0.22
		rate = 10.0
		jet_to = 0.34
		pod_to = 1.0
		lean_to = -0.13 * way
		back_to = Vector2(-7.0 * way, 0.0)
		lid_to = 0.30
	elif sweep in [2, 4, 8]:
		open_to = 0.0
		rate = 18.0
		jet_to = 1.0
		lean_to = 0.17 * way
		back_to = Vector2(-9.0 * way, 0.0)
		lid_to = 0.30
	elif sweep == 5:
		open_to = 0.12
		rate = 10.0
		jet_to = 0.30
		lid_to = 0.50
		eye_to = 1.25
	elif sweep == 6:
		open_to = 0.0
		rate = 18.0
		jet_to = 1.0
		back_to = -v.normalized() * 9.0
		lid_to = 0.45
	elif sweep == 7:
		open_to = 0.95
		rate = 14.0
	if f("missile_telegraph_t") > 0.0:
		pod_to = 1.0
	var freeze: bool = f("phase_freeze_t") > 0.0
	if freeze and not _freeze_was:
		_ring_to += PI * 0.5
	_freeze_was = freeze
	_open = ease_to(_open, open_to, rate, dt)
	_sag = ease_to(_sag, sag_to, 6.0, dt)
	_lid = ease_to(_lid, maxf(lid_to, hurt * 0.45), 16.0, dt)
	_eye = ease_to(_eye, eye_to, 9.0, dt)
	_heat = ease_to(_heat, heat_to, 5.0, dt)
	_jet = ease_to(_jet, jet_to, 14.0, dt)
	_pod = ease_to(_pod, pod_to, 16.0, dt)
	_bay = ease_to(_bay, 1.0 if f("bomb_telegraph_t") > 0.0 else 0.0, 16.0, dt)
	_lean = ease_to(_lean, lean_to, 7.0, dt)
	_back = _back.lerp(back_to, 1.0 - exp(-8.0 * dt))
	_ring = ease_to(_ring, _ring_to, 7.0, dt)
	_watch(dt)
	if _jet > 0.02:
		_jet_a = (-v).angle() if sweep == 6 and v.length() > 1.0 else (PI if way > 0.0 else 0.0)
	var bob := Vector2(0.0, sin(clock * 1.5) * 2.4) * (1.0 - _sag)
	var shake := Vector2(sin(clock * 47.0), sin(clock * 41.0 + 1.0)) * tremble * 0.6
	glow.x = _eye
	glow.y = _heat * (0.86 + 0.14 * sin(clock * 5.0))
	glow.z = clampf(_eye * (0.35 + 0.65 * _open + 0.06 * sin(clock * 13.0)), 0.0, 1.2)
	if baked != "":
		_shed_light()
		# 셰이더는 맞고 깜박이는 몸이 배경에 묻히지 않도록 비치는 몸을 일부러 진하게 그린다. 이 보스는 터진 척 숨으려고
		# 옅어지는 것이라 그만큼 되돌린다.
		var a: float = modulate.a
		mat.set_shader_parameter("fade", (1.0 - sqrt(1.0 - a)) / a if a > 0.01 and a < 1.0 else 1.0)
	_place(bob + shake + Vector2(0.0, hurt * 1.6), _lean + sin(clock * 0.9) * 0.018)

func _watch(dt: float) -> void:
	var to := Vector2(0.0, 0.4)
	if is_inside_tree():
		var hero: Node2D = get_tree().get_first_node_in_group("player") as Node2D
		if hero != null:
			to = (hero.global_position + Vector2(0.0, -28.0) - global_position) / 240.0
	to = to.limit_length(1.0)
	_look = _look.lerp(to, 1.0 - exp(-7.0 * dt)) if dt > 0.0 else to

func _place(at: Vector2, ang: float) -> void:
	var gap: float = 0.4 + 3.6 * _heat
	put(HEAT, at)
	put(CORE, at, ang)
	put(SHELL_T, tip(CORE, Vector2(0.0, -gap)), ang)
	put(SHELL_B, tip(CORE, Vector2(0.0, gap)), ang)
	put(IRIS, tip(CORE, _look * 2.6), clock * 0.22)
	put(EYE, tip(CORE, _look * 5.2), 0.0, 0.94 + 0.06 * _eye)
	put(LID_T, tip(CORE, Vector2(0.0, lerpf(-13.6, 0.0, _lid))), ang)
	put(LID_B, tip(CORE, Vector2(0.0, lerpf(13.6, 0.0, _lid))), ang)
	put(POD_L, tip(CORE, Vector2(-45.0, 0.0)), ang)
	put(POD_R, tip(CORE, Vector2(45.0, 0.0)), ang)
	put(CREST, tip(CORE, Vector2(0.0, 4.0 - 9.0 * _heat)), ang)
	var wave: float = sin(clock * 0.62) * 0.11
	for i in 4:
		var a: float = PI * 0.25 + PI * 0.5 * float(i) + _ring + ang * 1.3 + wave
		var out := Vector2(sin(a), -cos(a))
		put(SLEEVE + i, at, a)
		# 처질 때는 조각마다 다른 박자로 덜렁거린다.
		var droop := Vector2(0.0, _sag * (6.0 + 1.6 * sin(clock * 3.1 + float(i) * 1.9)))
		var twist: float = _sag * 0.10 * sin(clock * 2.3 + float(i) * 2.4)
		put(SEG + i, at + out * (_open * TRAVEL + _boom * (170.0 + 26.0 * float(i))) + _back + droop, a + twist + _boom * (1.2 - 0.8 * float(i)))
	_lamp(LAMP_L, tip(POD_L, Vector2(-5.6, 0.2)), _pod)
	_lamp(LAMP_R, tip(POD_R, Vector2(5.6, 0.2)), _pod)
	_lamp(LAMP_BAY, tip(SHELL_B, Vector2(0.0, 34.0)), _bay)
	if _jet > 0.03:
		var from: Vector2 = at + Vector2(cos(_jet_a), sin(_jet_a) * 0.72) * 50.0
		put(JET, from, _jet_a, _jet * (1.0 + 0.10 * sin(clock * 38.0)))
	else:
		hide_bone(JET)

func _lamp(i: int, at: Vector2, k: float) -> void:
	if k > 0.03:
		put(i, at, 0.0, k)
	else:
		hide_bone(i)

# 진짜 폭발. 고리 조각이 바깥으로 튕겨 나가고 껍질이 위아래로 갈라진다. 주인이 0.4초 동안 투명하게 지운다.
func _burst(dt: float) -> void:
	_boom = minf(1.0, _boom + dt * 2.4)
	_open = 1.0
	_lid = 0.0
	_jet = 0.0
	_pod = 0.0
	_bay = 0.0
	_heat = 1.0 + _boom * 5.0
	glow = Vector4(maxf(0.0, 1.0 - _boom * 3.0), 1.0, 0.0, 0.0)
	_place(Vector2.ZERO, _lean + _boom * 0.3)
