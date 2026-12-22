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
	return SniperRig.new().mount(parent, "sniper")

static func build_drone(parent: Node2D) -> Node2D:
	return DroneRig.new().mount(parent, "drone")

static func build_sentinel(parent: Node2D) -> Node2D:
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
	return BomberRig.new().mount(parent, "bomber")

static func build_shield(parent: Node2D) -> Node2D:
	return ShieldRig.new().mount(parent, "shield")

static func build_jammer(parent: Node2D) -> Node2D:
	return JammerRig.new().mount(parent, "jammer")

static func build_caller(parent: Node2D) -> Node2D:
	return CallerRig.new().mount(parent, "caller")

static func build_tutorial_dummy(parent: Node2D) -> Node2D:
	var rig := DummyRig.new()
	rig.plated = bool(parent.get("skill_only"))
	return rig.mount(parent, "dummy_plated" if rig.plated else "dummy")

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
