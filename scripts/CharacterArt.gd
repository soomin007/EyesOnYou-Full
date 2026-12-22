class_name CharacterArt
extends RefCounted

# 모든 캐릭터는 body origin (0,0)이 발 중앙에 오도록 그린다.
# 시각 경계는 콜리전 박스와 정확히 일치하도록 제한한다.
#   Player: 28w × 56h  → x ∈ [-14, 14], y ∈ [-56, 0]
#   Patrol: 28w × 40h  → x ∈ [-14, 14], y ∈ [-40, 0]
#   Sniper: 28w × 40h  → x ∈ [-14, 14], y ∈ [-40, 0]
#   Drone:  32w × 24h  → x ∈ [-16, 16], y ∈ [-12, 12]
#
# 모든 함수는 parent에 자식 Node2D("Visual")을 추가하고 그 노드를 반환한다.
# 좌우 반전은 returned root의 scale.x = -1 로 처리한다.
#
# 도형 위에 어두운 외곽선(Line2D)을 얹어 픽토그램 톤을 만든다 · _filled 헬퍼.
# Player는 Torso/ArmFront 컨테이너 분리 → Player.gd가 idle bob/총 회전 적용.

# 외곽선은 형태를 잡아주는 정도로만. 너무 진하면 픽토그램이 아니라 만화책처럼 느껴짐.
const STROKE_COLOR: Color = Color(0.08, 0.10, 0.13, 0.55)
const STROKE_W: float = 0.9

# 스킬 부착물(파우치·윙 등)에 부여하는 그룹 · 갱신 시 한 번에 제거하기 위함.
const SKILL_PART_GROUP: String = "skill_part"

static func build_player(parent: Node2D) -> Node2D:
	return AgentRig.new().mount(parent, "agent")

static func build_patrol(parent: Node2D) -> Node2D:
	return GuardRig.new().mount(parent, "patrol")

static func build_sniper(parent: Node2D) -> Node2D:
	var root := Node2D.new()
	root.name = "Visual"
	parent.add_child(root)

	root.add_child(_ellipse(Vector2(0, -1), Vector2(16, 4), Color(0, 0, 0, 0.45)))

	var torso := Node2D.new()
	torso.name = "Torso"
	root.add_child(torso)

	_filled(torso, Color(0.62, 0.50, 0.18), PackedVector2Array([
		Vector2(-7, -34), Vector2(7, -34),
		Vector2(9, -16), Vector2(7, 0),
		Vector2(-7, 0), Vector2(-9, -16),
	]))

	# 등 망토 라인
	_filled(torso, Color(0.42, 0.32, 0.10), PackedVector2Array([
		Vector2(-9, -16), Vector2(9, -16), Vector2(8, -8), Vector2(-8, -8),
	]))

	# 머리
	_filled_circle(torso, Vector2(0, -36), 5.5, Color(0.92, 0.84, 0.65))

	# 스코프 (상단)
	_filled(torso, Color(0.18, 0.20, 0.25), PackedVector2Array([
		Vector2(2, -38), Vector2(11, -38), Vector2(11, -34), Vector2(2, -34),
	]))
	# 레이저 도트 (작은 빨간 원, stroke 없음)
	var dot := Polygon2D.new()
	dot.color = Color(1.0, 0.3, 0.3)
	var dpts: Array = []
	for i in 8:
		var ang: float = float(i) * TAU / 8.0
		dpts.append(Vector2(11, -36) + Vector2(cos(ang) * 1.6, sin(ang) * 1.6))
	dot.polygon = PackedVector2Array(dpts)
	torso.add_child(dot)

	# 라이플
	_filled(torso, Color(0.20, 0.22, 0.26), PackedVector2Array([
		Vector2(5, -22), Vector2(13, -22), Vector2(13, -19), Vector2(5, -19),
	]))
	return root

static func build_drone(parent: Node2D) -> Node2D:
	var root := Node2D.new()
	root.name = "Visual"
	parent.add_child(root)

	# Drone은 공중에 떠 있으므로 그림자는 별도 처리(현재 없음).
	var torso := Node2D.new()
	torso.name = "Torso"
	root.add_child(torso)

	_filled(torso, Color(0.30, 0.34, 0.55), PackedVector2Array([
		Vector2(-12, 0), Vector2(-6, -10), Vector2(6, -10),
		Vector2(12, 0), Vector2(6, 10), Vector2(-6, 10),
	]))

	# 카메라 렌즈
	_filled_circle(torso, Vector2(0, 0), 4.5, Color(0.55, 0.85, 1.0))
	var pupil := Polygon2D.new()
	pupil.color = Color(1.0, 1.0, 1.0, 0.95)
	var ppts: Array = []
	for i in 12:
		var ang: float = float(i) * TAU / 12.0
		ppts.append(Vector2(cos(ang) * 1.8, sin(ang) * 1.8))
	pupil.polygon = PackedVector2Array(ppts)
	torso.add_child(pupil)

	# 좌우 로터 · 회전 가능하도록 노드로 분리
	var rotor_l := Node2D.new()
	rotor_l.name = "RotorL"
	rotor_l.position = Vector2(-13, 0)
	torso.add_child(rotor_l)
	_filled(rotor_l, Color(0.60, 0.60, 0.70, 0.85), PackedVector2Array([
		Vector2(-3, -1), Vector2(3, -1), Vector2(3, 1), Vector2(-3, 1),
	]))
	var rotor_r := Node2D.new()
	rotor_r.name = "RotorR"
	rotor_r.position = Vector2(13, 0)
	torso.add_child(rotor_r)
	_filled(rotor_r, Color(0.60, 0.60, 0.70, 0.85), PackedVector2Array([
		Vector2(-3, -1), Vector2(3, -1), Vector2(3, 1), Vector2(-3, 1),
	]))
	return root

static func build_bomber(parent: Node2D) -> Node2D:
	var root := Node2D.new()
	root.name = "Visual"
	parent.add_child(root)

	root.add_child(_ellipse(Vector2(0, -1), Vector2(16, 4), Color(0, 0, 0, 0.45)))

	var torso := Node2D.new()
	torso.name = "Torso"
	root.add_child(torso)

	_filled(torso, Color(0.32, 0.30, 0.34), PackedVector2Array([
		Vector2(-10, -34), Vector2(10, -34),
		Vector2(12, -22), Vector2(11, -10),
		Vector2(8, 0), Vector2(-8, 0),
		Vector2(-11, -10), Vector2(-12, -22),
	]))

	# 머리
	_filled(torso, Color(0.42, 0.40, 0.45), PackedVector2Array([
		Vector2(-7, -38), Vector2(-6, -40), Vector2(6, -40), Vector2(7, -38),
		Vector2(7, -32), Vector2(-7, -32),
	]))
	# 헬멧 줄무늬
	_filled(torso, Color(0.85, 0.30, 0.30, 0.95), PackedVector2Array([
		Vector2(-7, -36), Vector2(7, -36), Vector2(7, -34), Vector2(-7, -34),
	]))

	# 가슴 폭탄
	_filled_circle(torso, Vector2(0, -22), 5.5, Color(0.85, 0.20, 0.22))
	var cross_v := Polygon2D.new()
	cross_v.color = Color(1, 1, 1, 0.95)
	cross_v.polygon = PackedVector2Array([
		Vector2(-1, -27), Vector2(1, -27), Vector2(1, -17), Vector2(-1, -17),
	])
	torso.add_child(cross_v)
	var cross_h := Polygon2D.new()
	cross_h.color = Color(1, 1, 1, 0.95)
	cross_h.polygon = PackedVector2Array([
		Vector2(-5, -23), Vector2(5, -23), Vector2(5, -21), Vector2(-5, -21),
	])
	torso.add_child(cross_h)
	return root

static func build_shield(parent: Node2D) -> Node2D:
	var root := Node2D.new()
	root.name = "Visual"
	parent.add_child(root)

	root.add_child(_ellipse(Vector2(0, -1), Vector2(20, 4), Color(0, 0, 0, 0.5)))

	var torso := Node2D.new()
	torso.name = "Torso"
	root.add_child(torso)

	_filled(torso, Color(0.30, 0.36, 0.42), PackedVector2Array([
		Vector2(-10, -34), Vector2(10, -34),
		Vector2(12, -22), Vector2(11, -10),
		Vector2(8, 0), Vector2(-8, 0),
		Vector2(-11, -10), Vector2(-12, -22),
	]))

	# 어깨 패드
	_filled(torso, Color(0.20, 0.24, 0.28), PackedVector2Array([
		Vector2(-12, -34), Vector2(-8, -34), Vector2(-8, -28), Vector2(-12, -28),
	]))
	_filled(torso, Color(0.20, 0.24, 0.28), PackedVector2Array([
		Vector2(8, -34), Vector2(12, -34), Vector2(12, -28), Vector2(8, -28),
	]))

	# 머리
	_filled_circle(torso, Vector2(0, -36), 5.5, Color(0.42, 0.46, 0.50))
	# 바이저(빨간 띠)
	_filled(torso, Color(0.85, 0.30, 0.30, 0.95), PackedVector2Array([
		Vector2(-3, -37), Vector2(3, -37), Vector2(3, -35), Vector2(-3, -35),
	]))

	# 방패 · Enemy.gd가 "Shield" 이름으로 참조
	var shield := Node2D.new()
	shield.name = "Shield"
	torso.add_child(shield)
	_filled(shield, Color(0.55, 0.60, 0.66), PackedVector2Array([
		Vector2(11, -38), Vector2(17, -38),
		Vector2(17, -4), Vector2(11, -4),
	]))
	# 보스(중앙 돌기)
	_filled(shield, Color(0.78, 0.82, 0.88), PackedVector2Array([
		Vector2(13, -24), Vector2(15, -24), Vector2(15, -18), Vector2(13, -18),
	]))
	return root

static func build_jammer(parent: Node2D) -> Node2D:
	# 라이벌 VEIL의 '손' · 고정형 방출 장치. 바이올렛/마젠타로 VEIL 시안(0.42,0.86,1.0)과 대비.
	# 발밑 origin(0,0), 대략 x∈[-20,20] y∈[-46,0] (콜리전 44×44에 맞춤).
	var root := Node2D.new()
	root.name = "Visual"
	parent.add_child(root)

	root.add_child(_ellipse(Vector2(0, -1), Vector2(20, 4), Color(0, 0, 0, 0.5)))

	var body := Node2D.new()
	body.name = "Body"
	root.add_child(body)

	# 받침대(사다리꼴)
	_filled(body, Color(0.20, 0.13, 0.28), PackedVector2Array([
		Vector2(-17, -12), Vector2(17, -12), Vector2(14, 0), Vector2(-14, 0),
	]))
	# 몸통 하우징
	_filled(body, Color(0.33, 0.20, 0.45), PackedVector2Array([
		Vector2(-13, -30), Vector2(13, -30), Vector2(16, -14), Vector2(-16, -14),
	]))
	# 측면 통풍구(어두운 슬릿)
	_filled(body, Color(0.14, 0.09, 0.20), PackedVector2Array([
		Vector2(-12, -27), Vector2(-6, -27), Vector2(-6, -17), Vector2(-12, -17),
	]))
	_filled(body, Color(0.14, 0.09, 0.20), PackedVector2Array([
		Vector2(6, -27), Vector2(12, -27), Vector2(12, -17), Vector2(6, -17),
	]))

	# 방출 코어 · 빛나는 마젠타(중앙 렌즈)
	_filled_circle(body, Vector2(0, -22), 6.5, Color(0.95, 0.30, 0.92))
	_filled_circle(body, Vector2(0, -22), 3.2, Color(1.0, 0.78, 1.0))

	# 상단 안테나 마스트
	_filled(body, Color(0.46, 0.36, 0.56), PackedVector2Array([
		Vector2(-2, -30), Vector2(2, -30), Vector2(2, -44), Vector2(-2, -44),
	]))
	# 방출 헤드(마스트 끝)
	_filled_circle(body, Vector2(0, -45), 4.0, Color(0.92, 0.42, 1.0))
	# 좌우 방출 베인(비스듬한 날개)
	_filled(body, Color(0.40, 0.26, 0.52), PackedVector2Array([
		Vector2(-13, -30), Vector2(-22, -38), Vector2(-20, -33), Vector2(-12, -27),
	]))
	_filled(body, Color(0.40, 0.26, 0.52), PackedVector2Array([
		Vector2(13, -30), Vector2(22, -38), Vector2(20, -33), Vector2(12, -27),
	]))
	return root

static func build_caller(parent: Node2D) -> Node2D:
	# 호출병 · 무기 대신 등짐 무전기를 진 통신병(2026-08-20 신설). 직접 공격이 없어 실루엣부터
	# "총이 없다"가 읽히게: 양손이 비었고, 등 뒤 무전기 상자 + 비스듬한 채찍 안테나가 정체성.
	# 발밑 origin(0,0), 대략 x∈[-17,12] y∈[-56,0] (콜리전 32×48에 맞춤). 악센트 = 앰버(신호등).
	# 안테나 끝은 (0,-56) · Enemy._CallerBeacon 점멸등/신호 링과 정렬(비주얼 플립과 무관한 중심선).
	var root := Node2D.new()
	root.name = "Visual"
	parent.add_child(root)

	root.add_child(_ellipse(Vector2(0, -1), Vector2(16, 4), Color(0, 0, 0, 0.5)))

	var body := Node2D.new()
	body.name = "Body"
	root.add_child(body)

	# 다리(어두운 회록)
	_filled(body, Color(0.20, 0.22, 0.19), PackedVector2Array([
		Vector2(-9, -16), Vector2(-3, -16), Vector2(-4, 0), Vector2(-10, 0),
	]))
	_filled(body, Color(0.20, 0.22, 0.19), PackedVector2Array([
		Vector2(3, -16), Vector2(9, -16), Vector2(10, 0), Vector2(4, 0),
	]))
	# 몸통(올리브 야전복) · 앞으로 살짝 숙인 사다리꼴
	_filled(body, Color(0.33, 0.36, 0.28), PackedVector2Array([
		Vector2(-9, -36), Vector2(8, -36), Vector2(10, -14), Vector2(-11, -14),
	]))
	# 등짐 무전기(등 = -x 쪽) · 각진 상자 + 앰버 다이얼 + 어두운 스피커 슬릿
	_filled(body, Color(0.22, 0.23, 0.21), PackedVector2Array([
		Vector2(-17, -38), Vector2(-8, -38), Vector2(-8, -18), Vector2(-17, -18),
	]))
	_filled_circle(body, Vector2(-12.5, -33), 2.6, Color(1.0, 0.64, 0.22))
	_filled(body, Color(0.15, 0.16, 0.14), PackedVector2Array([
		Vector2(-16, -26), Vector2(-9, -26), Vector2(-9, -21), Vector2(-16, -21),
	]))
	# 빈손 팔 · 헤드셋을 누르는 팔(무장 없음이 한눈에 읽히게 손이 귀 쪽으로)
	_filled(body, Color(0.30, 0.33, 0.26), PackedVector2Array([
		Vector2(6, -34), Vector2(12, -32), Vector2(11, -40), Vector2(7, -41),
	]))
	# 머리 + 헤드셋 밴드 + 이어컵
	_filled_circle(body, Vector2(0, -43), 7.0, Color(0.82, 0.68, 0.58))
	_filled(body, Color(0.22, 0.23, 0.21), PackedVector2Array([
		Vector2(-7, -47), Vector2(7, -47), Vector2(7, -44), Vector2(-7, -44),
	]))
	_filled_circle(body, Vector2(6, -42), 2.2, Color(0.16, 0.17, 0.15))
	# 채찍 안테나 · 무전기 상단에서 중심선 위(0,-56)로 비스듬히
	_filled(body, Color(0.46, 0.44, 0.38), PackedVector2Array([
		Vector2(-0.9, -56), Vector2(1.0, -56), Vector2(-10.5, -38), Vector2(-13.0, -38),
	]))
	return root

static func build_tutorial_dummy(parent: Node2D) -> Node2D:
	# 사격 연습용 목제 더미. 좌표는 origin(0)이 ground level이라는 전제.
	# 받침대 바닥 = y=0(지면), 본체는 받침대 위, 머리는 본체 위.
	var root := Node2D.new()
	parent.add_child(root)
	# 받침대 · 받침대 윗면 y=-6, 바닥 y=0 (지면에 정확히 닿음).
	_filled(root, Color(0.32, 0.28, 0.25), PackedVector2Array([
		Vector2(-18, -6), Vector2(18, -6), Vector2(20, 0), Vector2(-20, 0),
	]))
	# 본체 (사다리꼴, 짚단/모래주머니 톤). 바닥 y=-6 (받침대 윗면 위), 윗면 y=-44.
	_filled(root, Color(0.72, 0.62, 0.45), PackedVector2Array([
		Vector2(-12, -44), Vector2(12, -44), Vector2(15, -6), Vector2(-15, -6),
	]))
	# 어깨 / 머리 영역 y=-58 ~ -44.
	_filled(root, Color(0.65, 0.55, 0.40), PackedVector2Array([
		Vector2(-10, -58), Vector2(10, -58), Vector2(12, -44), Vector2(-12, -44),
	]))
	# 흰색 X 봉합 자국 (직물/짚단 느낌)
	var stitch1 := Line2D.new()
	stitch1.points = PackedVector2Array([Vector2(-8, -38), Vector2(8, -14)])
	stitch1.width = 1.2
	stitch1.default_color = Color(0.92, 0.88, 0.78, 0.85)
	root.add_child(stitch1)
	var stitch2 := Line2D.new()
	stitch2.points = PackedVector2Array([Vector2(8, -38), Vector2(-8, -14)])
	stitch2.width = 1.2
	stitch2.default_color = Color(0.92, 0.88, 0.78, 0.85)
	root.add_child(stitch2)
	# 중앙 과녁 · 가슴(본체 중심) y=-26 부근.
	var bull_outer := Polygon2D.new()
	bull_outer.color = Color(0.85, 0.30, 0.30, 0.85)
	bull_outer.polygon = _circle_pts(7.0, 18, Vector2(0, -26))
	root.add_child(bull_outer)
	var bull_inner := Polygon2D.new()
	bull_inner.color = Color(0.95, 0.92, 0.45, 0.95)
	bull_inner.polygon = _circle_pts(3.0, 14, Vector2(0, -26))
	root.add_child(bull_inner)
	return root

# ─── 스킬 부착물 (성장 가시화) ──────────────────────────
# GameState.skills 티어를 읽어 Player의 Torso에 부품을 붙인다. 스킬 변경(skills_changed)마다
# 기존 부착물을 지우고 다시 그린다. 좌표는 Torso 좌표계(발 중앙 origin, 위=-y, 앞=+x/총 방향).
static func attach_player_skill_parts(torso: Node2D, skills: Dictionary) -> void:
	var rig: AgentRig = torso.get_parent() as AgentRig if torso != null else null
	if rig != null:
		rig.wear(skills)

static func _attach_grenade_pouch(parent: Node2D, pos: Vector2) -> void:
	var p := Node2D.new()
	p.add_to_group(SKILL_PART_GROUP)
	p.position = pos
	parent.add_child(p)
	# 파우치(사다리꼴) · 이전보다 1.4배 키움
	_filled(p, Color(0.22, 0.27, 0.17), PackedVector2Array([
		Vector2(-4, -3), Vector2(4, -3), Vector2(3, 5), Vector2(-3, 5),
	]))
	# 수류탄 머리(원) + 신관
	_filled_circle(p, Vector2(0, -4), 2.2, Color(0.52, 0.66, 0.36), 10)
	_filled(p, Color(0.30, 0.32, 0.30), PackedVector2Array([
		Vector2(-1, -6.5), Vector2(1, -6.5), Vector2(1, -5), Vector2(-1, -5),
	]))

static func _circle_pts(radius: float, n: int, center: Vector2 = Vector2.ZERO) -> PackedVector2Array:
	var pts: PackedVector2Array = []
	for i in n:
		var a: float = float(i) * TAU / float(n)
		pts.append(center + Vector2(cos(a) * radius, sin(a) * radius))
	return pts

# ─── 헬퍼 ───────────────────────────────────────────────

# 채워진 폴리곤 + 어두운 외곽선(Line2D, closed=true)을 함께 그린다.
# 외곽선은 폴리곤 위에 얹혀 시각적으로 "픽토그램" 톤을 만든다.
static func _filled(parent: Node2D, fill_color: Color, points: PackedVector2Array) -> Polygon2D:
	var fill := Polygon2D.new()
	fill.color = fill_color
	fill.polygon = points
	parent.add_child(fill)
	var line := Line2D.new()
	line.points = points
	line.closed = true
	line.width = STROKE_W
	line.default_color = STROKE_COLOR
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.antialiased = true
	parent.add_child(line)
	return fill

# 외곽선 포함 원 · 다각형으로 근사.
static func _filled_circle(parent: Node2D, center: Vector2, radius: float, color: Color, segments: int = 16) -> Polygon2D:
	var pts: Array = []
	for i in segments:
		var a: float = float(i) * TAU / float(segments)
		pts.append(center + Vector2(cos(a) * radius, sin(a) * radius))
	return _filled(parent, color, PackedVector2Array(pts))

# stroke 없는 원(그림자 등에 사용).
static func _circle(center: Vector2, radius: float, color: Color, segments: int = 16) -> Polygon2D:
	var p := Polygon2D.new()
	p.color = color
	var pts: Array = []
	for i in segments:
		var a: float = float(i) * TAU / float(segments)
		pts.append(center + Vector2(cos(a) * radius, sin(a) * radius))
	p.polygon = PackedVector2Array(pts)
	return p

static func _ellipse(center: Vector2, half_size: Vector2, color: Color, segments: int = 16) -> Polygon2D:
	var p := Polygon2D.new()
	p.color = color
	var pts: Array = []
	for i in segments:
		var a: float = float(i) * TAU / float(segments)
		pts.append(center + Vector2(cos(a) * half_size.x, sin(a) * half_size.y))
	p.polygon = PackedVector2Array(pts)
	return p
