class_name DefenseCore
extends Node2D

# 아레나 방어 기믹 · 지켜야 할 코어(반응로/데이터 코어). 코어를 둘러싼 침입 구역(dome) 안에 적이
# 머물면 코어 HP가 깎이고, 0이 되면 방어 실패(스테이지 실패)다.
#
# 핵심: 적 AI를 건드리지 않는다. 잡몹은 원래 "플레이어를 쫓는" AI 그대로다. 플레이어가 코어 곁(아레나
# 중앙)에 서면 적이 자연히 dome 안으로 몰려든다 → 플레이어는 자리를 비우지 못하고 양 측면을 막아야 한다.
# 이것이 "자리를 지키는" 손맛 = datacenter처럼 자유롭게 사냥하는 kill-all ARENA와 정반대의 정체성이다.
#
# 침입 판정(2026-08-12 재설계 · 사용자: "반경에 들어오기만 해도 깎이는 것보다 애들이 코어를
# 공격하는 게 낫다"): dome(수평 반경 + 지면 밴드) 안의 "enemy"는 각자 와인드업 게이지를 채우고,
# hit_interval마다 코어를 **직접 타격**한다(1피해 + 스파크 + 타격음 + 코어 흔들림). 진입 즉시는
# 무피해 · 와인드업 예고(적 머리 위 게이지)를 보고 요격할 시간이 있고, 밀어내면(kite/이탈)
# 와인드업이 리셋돼 "쫓아내기"가 유효한 수비가 된다. 인과가 보이는 이산 타격 = 오라 드레인 대체.
# 높은 발판의 저격/드론은 지면 밴드 밖이라 코어를 못 때리고 "플레이어만 견제" → 근접 = 코어 위협,
# 원거리 = 플레이어 압박으로 역할이 갈린다.
#
# 클리어는 웨이브 전멸(ENEMY_CLEAR)이 담당하고, 이 코어는 "실패 조건"만 얹는다.
#
# 사용: MapData 맵의 "defense_core" = {pos(지면 접점=하단 중앙), hp?, radius?, interval?}.

signal breached                        # 코어 HP 0 · 방어 실패
signal engaged_changed(active: bool)   # dome 안에 적이 생김/사라짐 (Stage 경보 연출용)

const COL_SAFE: Color = Color(0.40, 0.85, 0.95)    # 시안 · 정상
const COL_ALERT: Color = Color(0.98, 0.35, 0.30)   # 적색 · 침입 중
const BAND_UP: float = 150.0           # dome 지면 밴드: 코어 원점(지면) 위로 이만큼까지가 "지면 적"
const BAND_DOWN: float = 50.0          # 원점 아래 여유(적 콜리전 중심 편차)
# 한꺼번에 코어를 때릴 수 있는 적의 수. 나머지는 자리가 날 때까지 요원만 노린다. 경비가 떼로 내려오는 방이라서,
# 이것이 없으면 열 명이 붙는 순간 코어가 2초 만에 무너져 손쓸 틈이 없다. 셋이면 내버려 두어도 7초를 버틴다.
const HANDS: int = 3
const LIGHT: float = 0.5               # 줄을 타고 내려온 경비 한 명이 한 번에 깎는 양. 한 발에 쓰러지는 대신 때리는 힘도 절반이다

var max_hp: float = 14.0
var _hp: float = 14.0
var breach_radius: float = 360.0       # dome 수평 반경
var hit_interval: float = 1.5          # 적 1기의 타격 주기(진입 후 첫 타격까지 = 와인드업)

var _dead: bool = false                # 함락 또는 확보(secured) · 더는 처리 안 함
var _engaged: bool = false             # 현재 dome 안에 적이 있는가
var _pulse_t: float = 0.0
var _tag: Label = null
var _windup: Dictionary = {}           # enemy instance_id → 와인드업 누적(밴드 안에서만 증가)
var _attackers: Array = []             # [{rel: Vector2, prog: float}] · 예고 게이지 렌더용
var _hits: Array = []                  # [{side: float, t: float}] · 타격 스파크(짧게 페이드)
var _shake_t: float = 0.0              # 피격 흔들림 잔여 시간

func setup(hp: float, radius: float, interval: float) -> void:
	max_hp = maxf(hp, 3.0)
	_hp = max_hp
	breach_radius = maxf(radius, 80.0)
	hit_interval = maxf(interval, 0.5)
	_build_art()
	add_to_group("veil_lamp")   # VEIL 의 시야가 좁아진 막에서도 코어의 빛이 닿는 데까지는 어둠이 옅다(VeilSight)
	z_index = -1   # 배우(플레이어/적, z=0) 뒤 · 적이 코어 앞에 겹쳐 보이게. 배경(-12..-20)보다는 앞.
	_build_tag()

func _build_tag() -> void:
	# 코어 상단 라벨 · 프로젝트 기본 테마 폰트(한글 지원) 상속.
	_tag = UiKit.ground(UiKit.label("코어", UiKit.BODY, COL_SAFE, 1), 6, 0.86)
	add_child(_tag)
	_tag.position = Vector2(-UiKit.text_width(_tag.text, UiKit.BODY, 1) * 0.5, -180.0)

func _hp_ratio() -> float:
	return clampf(_hp / max_hp, 0.0, 1.0)

# ─── 침입 판정 + 타격 ──────────────────────────────────────────
func _physics_process(delta: float) -> void:
	if _dead or not is_inside_tree():
		return
	var tree := get_tree()
	if tree == null:
		return
	var near: Array = []       # 돔에 들어온 적. 이미 때리던 적이 먼저, 그다음은 코어에 가까운 순서
	var seen: Dictionary = {}
	_attackers.clear()
	for e in tree.get_nodes_in_group("enemy"):
		if e == null or not (e is Node2D):
			continue
		if e.get("harmless"):   # 속성 없으면 null(=falsy) → bool(null) 크래시 회피(null-safe truthiness)
			continue   # 스폰 직후 무해 상태 등 · 위협 없으면 타격도 없음
		var ep: Vector2 = (e as Node2D).global_position
		var dx: float = absf(ep.x - global_position.x)
		var dy: float = ep.y - global_position.y   # 코어 원점=지면. 지면 적은 dy≈-20..-40, 높은 발판 적은 큰 음수
		if dx <= breach_radius and dy >= -BAND_UP and dy <= BAND_DOWN:
			var id: int = (e as Node).get_instance_id()
			near.append([dx - (breach_radius if _windup.has(id) else 0.0), id, ep, LIGHT if e.get("swarm") == true else 1.0])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for n: Array in near.slice(0, HANDS):
		var eid: int = n[1]
		var at: Vector2 = n[2]
		var acc: float = float(_windup.get(eid, 0.0)) + delta
		if acc >= hit_interval:
			acc -= hit_interval
			_strike(at, n[3])
		seen[eid] = true
		_windup[eid] = acc
		_attackers.append({"rel": at - global_position, "prog": acc / hit_interval})
	# 이탈/사망한 적의 와인드업 리셋 · 밀어내면 처음부터. keys()는 복사본이라 순회 중 erase 안전.
	for k in _windup.keys():
		if not seen.has(k):
			_windup.erase(k)
	var now_engaged: bool = not near.is_empty()
	if now_engaged != _engaged:
		_engaged = now_engaged
		engaged_changed.emit(_engaged)
	# 타격 이펙트 페이드/흔들림 감쇠.
	_shake_t = maxf(0.0, _shake_t - delta)
	var i: int = _hits.size() - 1
	while i >= 0:
		var h: Dictionary = _hits[i]
		h["t"] = float(h.get("t", 0.0)) + delta
		if float(h["t"]) > 0.35:
			_hits.remove_at(i)
		i -= 1
	_pulse_t += delta
	_update_tag_color()
	_refresh()

# 한 대 · 인과가 보이는 이산 피해(스파크 + 타격음 + 흔들림). breach는 여기서만 발생.
func _strike(attacker_pos: Vector2, blow: float = 1.0) -> void:
	if _dead:
		return
	_hp -= blow
	_shake_t = 0.22
	var side: float = 1.0 if attacker_pos.x >= global_position.x else -1.0
	_hits.append({"side": side, "t": 0.0})
	Fx.impact(get_parent(), global_position + Vector2(34.0 * side, -62.0), Vector2(side, -0.35).normalized(), Fx.Mat.METAL, Color(1.0, 0.72, 0.35), 1.5)
	SfxPlayer.play_at("bullet_impact_wall", global_position, 0.0)
	if _hp <= 0.0:
		_hp = 0.0
		_dead = true
		breached.emit()

func _update_tag_color() -> void:
	if _tag == null:
		return
	_tag.add_theme_color_override("font_color", COL_ALERT if _engaged else COL_SAFE)

# 클리어(웨이브 전멸) 시 Stage가 호출 · 드레인 정지 + 확보 상태로 굳힘.
func set_secured() -> void:
	_dead = true
	_engaged = false
	if _tag != null:
		_tag.add_theme_color_override("font_color", COL_SAFE)
	_refresh()

# ─── 렌더 ──────────────────────────────────────────────────────
# 받침과 기둥은 메시 한 장, 돔과 핵의 빛은 이펙트 재질의 자식 둘(뒤와 앞), 남은 체력 막대는 이 노드가 그린다.
var _body: Node2D = null
var _baked: BakedProp = null           # 3D 로 구운 몸. 있으면 _body 와 같은 것이다
var _dome: Node2D = null
var _light: Node2D = null

func _refresh() -> void:
	queue_redraw()
	if _light == null:
		return
	_dome.queue_redraw()
	_light.queue_redraw()
	# 맞을 때는 밝기를 깜빡이지 않고 몸이 옆으로 떤다(광과민 기준).
	var off: float = sin(_pulse_t * 70.0) * 4.0 * (_shake_t / 0.22)
	_body.position.x = off
	_light.position.x = off
	if _baked != null:
		# 핵의 빛이 고리와 팔과 받침을 물들인다. 체력이 줄면 함께 어두워진다.
		var col: Color = _tint()
		var k: float = 0.48 * lerpf(0.35, 1.0, _hp_ratio())
		_baked.mat.set_shader_parameter("worn_c", PackedVector4Array([Vector4(col.r * k, col.g * k, col.b * k, 54.0)]))

func _draw() -> void:
	_draw_hp_bar()

func _tint() -> Color:
	return COL_ALERT if _engaged else COL_SAFE

# 코어의 빛이 화면의 어둠을 걷어 내는 정도와 닿는 거리(화면 높이의 몫). 코어를 둘러싼 돔은 0.33 이고, 거기까지 걸어 들어온 적은 또렷해야 한다.
func lamp_now() -> float:
	return 0.9 * lerpf(0.35, 1.0, _hp_ratio())

func lamp_reach() -> float:
	return 0.98

func _build_art() -> void:
	_dome = Fx.canvas(self, _draw_dome)
	_dome.show_behind_parent = true
	_baked = BakedProp.make("defense_core", "defense_core", _couple, 136.0, Rect2(-90.0, -170.0, 180.0, 190.0))
	if _baked != null:
		_body = _baked.dim(0.44)                                                    # 요원이 바로 앞에 서므로 몸을 어둡게 둔다
		_baked.mat.set_shader_parameter("worn_p", PackedVector4Array([Vector4(0.0, 0.0, -88.0, 26.0)]))
		add_child(_baked)
		_light = Fx.canvas(self, _draw_light)
		return
	var p := MeshPainter.new()
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.28)
	var steel := Color(0.165, 0.185, 0.225)
	var dark := Color(0.055, 0.060, 0.075)
	var edge := Color(0.42, 0.47, 0.55)
	# 바닥판과 계단진 받침
	p.rect_v(-62.0, -8.0, 124.0, 8.0, steel.lightened(0.06), dark)
	p.rect(-62.0, -8.0, 124.0, 1.6, edge)
	p.poly_v(PackedVector2Array([Vector2(-52.0, -8.0), Vector2(-44.0, -34.0), Vector2(44.0, -34.0), Vector2(52.0, -8.0)]), -34.0, steel.lightened(0.05), -8.0, steel.darkened(0.52), 1.0)
	p.rect(-44.0, -34.0, 88.0, 2.0, edge)
	for bx in [-36.0, -12.0, 12.0, 36.0]:
		p.disc(Vector2(float(bx), -15.0), 2.4, Color(0.30, 0.33, 0.39))
		p.disc(Vector2(float(bx), -14.4), 1.5, dark)
	for i in 3:
		p.rect(-20.0, -29.0 + 4.6 * float(i), 40.0, 2.2, dark)
	# 뒤 기둥과 옆 팔. 가운데가 비어 핵이 들어앉는다.
	p.rect_h(-14.0, -128.0, 28.0, 94.0, Color(0.075, 0.083, 0.102), Color(0.040, 0.044, 0.055))
	for side in [-1.0, 1.0]:
		var s: float = side
		p.poly_v(PackedVector2Array([Vector2(18.0 * s, -34.0), Vector2(40.0 * s, -34.0), Vector2(44.0 * s, -88.0), Vector2(34.0 * s, -124.0), Vector2(22.0 * s, -124.0), Vector2(31.0 * s, -88.0)]),
			-124.0, steel.lightened(0.16 if s < 0.0 else 0.04), -34.0, steel.darkened(0.45), 1.0)
		p.path(PackedVector2Array([Vector2(40.0 * s, -34.0), Vector2(44.0 * s, -88.0), Vector2(34.0 * s, -124.0)]), 1.6, edge if s < 0.0 else edge.darkened(0.45))
		p.rect(30.0 * s - (0.0 if s > 0.0 else 14.0), -92.0, 14.0, 8.0, Color(0.26, 0.29, 0.34))
	# 윗덮개
	p.poly_v(PackedVector2Array([Vector2(-38.0, -122.0), Vector2(-30.0, -136.0), Vector2(30.0, -136.0), Vector2(38.0, -122.0)]), -136.0, steel.lightened(0.18), -122.0, steel.darkened(0.30), 1.0)
	p.rect(-30.0, -136.0, 60.0, 2.0, edge)
	# 핵을 무는 고리
	p.ring(Vector2(0.0, -88.0), 24.0, 29.0, Color(0.20, 0.225, 0.27), 36)
	p.ring(Vector2(0.0, -88.0), 28.0, 29.6, Color(0.40, 0.45, 0.53), 36)
	p.disc(Vector2(0.0, -88.0), 24.0, Color(0.018, 0.022, 0.030))
	_body = p.commit(self, 0, "Body")
	_light = Fx.canvas(self, _draw_light)

func _couple(p: MachinePainter) -> void:
	p.put("body", 0)

func _draw_light(ci: Node2D) -> void:
	var col: Color = _tint()
	var glow: float = 0.5 + 0.5 * sin(_pulse_t * 4.0)
	var life: float = lerpf(0.35, 1.0, _hp_ratio())
	var at := Vector2(0.0, -88.0)
	# 핵: 유리알 속에서 도는 빛과 둘레의 번짐. 체력이 줄수록 어두워진다.
	Fx.shape(ci, FxRecipes.K_GLOW, at, Vector2(92.0, 92.0), Color(col.r, col.g, col.b, 0.62 * life))
	Fx.shape(ci, FxRecipes.K_CORE, at, Vector2.ONE * lerpf(14.0, 17.0, glow), Color(col.r, col.g, col.b, life))
	Fx.shape(ci, FxRecipes.K_BUBBLE, at, Vector2(24.0, 24.0), Color(col.r, col.g, col.b, 0.9 * life), fposmod(_pulse_t * 0.18, 1.0))
	for i in 2:
		ci.draw_arc(at, 20.0, _pulse_t * 0.9 + PI * float(i), _pulse_t * 0.9 + PI * float(i) + 1.1, 12, Color(col.r, col.g, col.b, 0.75 * life), 3.25, true)
	# 받침의 표시 줄과 바닥에 번진 빛
	ci.draw_line(Vector2(-30.0, -38.0), Vector2(30.0, -38.0), Color(col.r, col.g, col.b, 0.80 * life), 2.0)
	Fx.shape(ci, FxRecipes.K_GLOW, Vector2(0.0, -4.0), Vector2(120.0, 20.0), Color(col.r, col.g, col.b, 0.55 * life))
	_draw_windups(ci)

# 와인드업 예고 · 밴드 안 적 머리 위에 차오르는 게이지 아크(가득 = 타격). 요격 우선순위가 보인다.
func _draw_windups(ci: Node2D) -> void:
	for a_raw in _attackers:
		var a: Dictionary = a_raw
		var rel: Vector2 = a.get("rel", Vector2.ZERO)
		var prog: float = clampf(float(a.get("prog", 0.0)), 0.0, 1.0)
		if prog <= 0.02:
			continue
		var p: Vector2 = rel + Vector2(0.0, -74.0)
		var warn := Color(1.0, 0.46, 0.26, 0.60 + 0.40 * prog)
		ci.draw_arc(p, 11.0, 0.0, TAU, 24, Color(1.0, 0.46, 0.26, 0.22), 4.25, true)
		ci.draw_arc(p, 11.0, -PI * 0.5, -PI * 0.5 + TAU * prog, 24, warn, 4.25, true)
		Fx.shape(ci, FxRecipes.K_GLOW, p, Vector2.ONE * (18.0 + 10.0 * prog), Color(1.0, 0.40, 0.20, 0.45 * prog))
		if prog > 0.8:
			Fx.shape(ci, FxRecipes.K_CORE, p, Vector2(5.0, 5.0), warn)

# 침입 구역: 지면에 얹힌 반타원. 테두리 안쪽으로 옅어지는 빛이라 요원과 적을 가리지 않는다. 침입 중에는 붉어진다.
func _draw_dome(ci: Node2D) -> void:
	var col: Color = _tint()
	var rx: float = breach_radius
	var ry: float = breach_radius * 0.52
	var pulse: float = 0.5 + 0.5 * sin(_pulse_t * (6.0 if _engaged else 2.2))
	var edge_a: float = lerpf(0.26, 0.40, pulse) if _engaged else lerpf(0.16, 0.24, pulse)
	var seg: int = 44
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var arc := PackedVector2Array()
	for i in seg + 1:
		var a: float = PI * float(i) / float(seg)
		var on := Vector2(-cos(a) * rx, -sin(a) * ry)
		pts.append(on)
		arc.append(on)
		cols.append(Color(col.r, col.g, col.b, edge_a))
	for i in range(seg, -1, -1):
		var b: float = PI * float(i) / float(seg)
		pts.append(Vector2(-cos(b) * (rx - 64.0), -sin(b) * (ry - 44.0)))
		cols.append(Color(col.r, col.g, col.b, edge_a * 0.10))
	ci.draw_polygon(pts, cols)
	ci.draw_polyline(arc, Color(col.r, col.g, col.b, 0.75), 3.25, true)
	# 지면 경계선과 양 끝의 말뚝 빛
	ci.draw_line(Vector2(-rx, 1.0), Vector2(rx, 1.0), Color(col.r, col.g, col.b, 0.55), 2.0)
	for side in [-1.0, 1.0]:
		var s: float = side
		Fx.shape(ci, FxRecipes.K_GLOW, Vector2(rx * s, -6.0), Vector2(26.0, 44.0), Color(col.r, col.g, col.b, 0.60))
		# 안쪽을 가리키는 꺾쇠: 적이 여기로 들어오면 핵을 친다.
		for k in 3:
			var f: float = fposmod(_pulse_t * 0.35 + float(k) / 3.0, 1.0)
			var ox: float = s * (rx * 0.86 - 78.0 * f)
			ci.draw_polyline(PackedVector2Array([Vector2(ox, -8.0), Vector2(ox - s * 11.0, -19.0), Vector2(ox, -30.0)]), Color(col.r, col.g, col.b, 0.42 * sin(PI * f)), 4.25, true)

func _draw_hp_bar() -> void:
	var ratio: float = _hp_ratio()
	var bw: float = 150.0
	var bh: float = 12.0
	var bx: float = -bw * 0.5
	var by: float = -158.0
	# 테두리/배경
	draw_rect(Rect2(Vector2(bx - 2.0, by - 2.0), Vector2(bw + 4.0, bh + 4.0)), Color(0.0, 0.0, 0.0, 0.6))
	draw_rect(Rect2(Vector2(bx, by), Vector2(bw, bh)), Color(0.10, 0.10, 0.12))
	# 채움 · 초록→노랑→빨강
	var fill_c: Color
	if ratio > 0.5:
		fill_c = Color(0.40, 0.85, 0.55)
	elif ratio > 0.25:
		fill_c = Color(0.95, 0.80, 0.30)
	else:
		fill_c = Color(0.95, 0.35, 0.30)
	draw_rect(Rect2(Vector2(bx, by), Vector2(bw * ratio, bh)), fill_c)
	# 칸 구분선 · 이산 타격이라 1피해 = 1칸으로 읽히게(HP가 크면 10칸 폴백).
	var segs: int = int(round(max_hp)) if max_hp <= 24.0 else 10
	for i in range(1, segs):
		var sx: float = bx + bw * float(i) / float(segs)
		draw_line(Vector2(sx, by), Vector2(sx, by + bh), Color(0.0, 0.0, 0.0, 0.4), 1.0)
