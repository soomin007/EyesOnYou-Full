class_name Searchlight
extends Node2D

# 감시탑 시그니처 해저드 · 탐조등(map_identity_rework §5 "감시탑 = 탐조등 노출", 2026-08-17).
# 빛 원뿔이 탑 내부를 천천히 훑는다. 빛 자체는 피해가 없고, 잡힌 채 0.45s를 넘기면 경보:
# 등이 붉게 물들고 경비 증원이 붙는다(잠입 문법 · 스캐너 빔의 "즉시 피해"와 다른 리듬).
# 회피 = 팬 타이밍 읽기 / 발판 아래 그림자(LoS 차단 = 세이프). 광과민 준수: 팬은 연속
# 이동, 경보는 점멸 없이 색 전환 유지.
#
# 사용: MapData "searchlights" = [{x, y, from_deg, to_deg, period?, len?}]. 각도는 도 단위
# (0=오른쪽, 90=아래). Stage가 alerted를 받아 증원을 처리한다(막1 = 인간 경비만 계약).
#
# 케이블로 조종되는 등은 접속함이 뜯기면 VEIL 이 이어받는다(scripts/cut/CutLight.gd). 그때부터는 잡은 쪽이 held 묶음을 매 틱 적고,
# 등은 스스로 훑지도 요원을 찾지도 않는다. 아무도 잡지 않은 등은 처음 그대로 움직인다.

signal alerted(player_pos: Vector2)

const HALF_ANGLE: float = 0.15
const EXPOSE_NEED: float = 0.45
const ALERT_DUR: float = 2.4
const COOLDOWN: float = 8.0
const WARM: Color = Color(1.0, 0.93, 0.72)

var from_ang: float = PI - 0.4
var to_ang: float = PI + 0.4
var period: float = 7.0
var length: float = 950.0
var pole_h: float = 0.0   # >0이면 하우징 아래 지주를 그린다(지상 경계등 · 외곽 순찰로)

var held: bool = false                   # 다른 쪽이 잡고 있는가
var lean: float = 0.0                    # 그동안 등이 보는 쪽
var tint: Color = WARM                   # 빛의 색
var spread: float = HALF_ANGLE           # 빛살이 퍼지는 반각
var power: float = 1.0                   # 빛의 세기. 0 이면 꺼져 있다
var thru: Array[RID] = []                # 빛이 막히지 않고 지나가는 바닥(쇠창살로 된 둥지)

var _t: float = 0.0
var _exposure: float = 0.0
var _alert_t: float = 0.0
var _cd: float = 0.0
# 차폐 팬 · 각도 샘플마다 레이캐스트로 벽/발판에 잘린 실제 도달 거리(사용자 2026-08-17
# "가려진 곳 뒤편으로는 안 보이게" · 판정은 원래 LoS였고 그림만 통짜 원뿔이던 불일치 해소).
const FAN_RAYS: int = 36
var _fan_r: PackedFloat32Array = PackedFloat32Array()
var _fan_top: PackedByteArray = PackedByteArray()      # 그 광선이 닿은 면이 디디는 윗면이면 1

func setup(cfg: Dictionary) -> void:
	position = Vector2(float(cfg.get("x", 0.0)), float(cfg.get("y", 0.0)))
	from_ang = deg_to_rad(float(cfg.get("from_deg", 160.0)))
	to_ang = deg_to_rad(float(cfg.get("to_deg", 200.0)))
	period = float(cfg.get("period", 7.0))
	length = float(cfg.get("len", 950.0))
	pole_h = float(cfg.get("pole_h", 0.0))
	z_index = -2   # 배우 뒤 · 배경 위(빛은 공간에 깔린다)
	_dress()
	_light = Fx.canvas(self, _draw_beam)
	add_to_group("searchlight")

# 요원을 거의 다 찾았는가(0~1). 이만큼 케이블에 빛이 몰린다.
func heat() -> float:
	return 1.0 if _alert_t > 0.0 else clampf(_exposure / EXPOSE_NEED, 0.0, 1.0)

func _current_angle() -> float:
	if held:
		return lean
	# 사인 핑퐁 · 양 끝에서 자연 감속(타이밍 읽기 쉬움).
	var k: float = 0.5 - 0.5 * cos(TAU * fmod(_t / period, 1.0))
	return lerpf(from_ang, to_ang, k)

func _physics_process(delta: float) -> void:
	if not is_inside_tree():
		return
	_t += delta
	_alert_t = maxf(0.0, _alert_t - delta)
	_cd = maxf(0.0, _cd - delta)
	var p: Node = get_tree().get_first_node_in_group("player")
	var caught: bool = false
	if held:
		_alert_t = 0.0
	elif p is Node2D and not bool(p.get("clear_protect")):
		var rel: Vector2 = (p as Node2D).global_position + Vector2(0.0, -24.0) - global_position
		if rel.length() < length and absf(angle_difference(rel.angle(), _current_angle())) < HALF_ANGLE:
			# 발판/바닥이 사이에 있으면 그림자 = 세이프(원웨이 발판도 레이엔 걸린다).
			var world := get_world_2d()
			if world != null:
				var query := PhysicsRayQueryParameters2D.create(global_position,
					(p as Node2D).global_position + Vector2(0.0, -24.0), 1)
				caught = world.direct_space_state.intersect_ray(query).is_empty()
	if caught:
		_exposure += delta
		if _exposure >= EXPOSE_NEED and _cd <= 0.0:
			_alert_t = ALERT_DUR
			_cd = COOLDOWN
			_exposure = 0.0
			if p is Node2D:
				emit_signal("alerted", (p as Node2D).global_position)
	else:
		_exposure = maxf(0.0, _exposure - delta * 2.0)
	_update_fan()
	if _kit != null:
		_kit.pose(1, Vector2.ZERO, _current_angle())
	else:
		queue_redraw()
	_light.queue_redraw()

# 각도 샘플별 도달 거리 갱신 · 빛이 실제로 닿는 곳까지만 그려진다(물리 차폐).
func _update_fan() -> void:
	var world := get_world_2d()
	if world == null or power <= 0.0:
		return
	var space := world.direct_space_state
	var ang: float = _current_angle()
	_fan_r.resize(FAN_RAYS + 1)
	_fan_top.resize(FAN_RAYS + 1)
	for i in FAN_RAYS + 1:
		var a: float = lerpf(ang - spread, ang + spread, float(i) / float(FAN_RAYS))
		var to: Vector2 = global_position + Vector2.from_angle(a) * length
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, to, 1, thru))
		_fan_r[i] = length if hit.is_empty() else (Vector2(hit.get("position", to)) - global_position).length()
		_fan_top[i] = 1 if not hit.is_empty() and Vector2(hit.get("normal", Vector2.ZERO)).y < -0.5 else 0

var _light: Node2D = null

func _tint() -> Color:
	return Color(1.0, 0.40, 0.28) if _alert_t > 0.0 else tint

var _kit: BakedProp = null           # 3D 로 구운 몸(TexLook). 없으면 _draw 가 예전 그림을 그린다

# 구운 몸. 등은 뒤의 함에 옆으로 물려 고개를 돌린다. 지상의 등은 지주에, 탑의 등은 벽에서 뻗은 까치발에 함이 붙는다.
func _dress() -> void:
	var back: float = -1.0 if cos((from_ang + to_ang) * 0.5) > 0.0 else 1.0           # 빛의 반대쪽이 벽이다
	_kit = BakedProp.make("gear", "lamp %d %d" % [roundi(pole_h), roundi(back)], func(p: MachinePainter) -> void:
		if pole_h > 0.0:
			var foot: float = pole_h + 8.0
			var n: int = maxi(1, ceili((foot - 16.0) / 92.0))
			for i in n:
				p.put("pole", 0, Vector2(0.0, foot - 4.0 - 92.0 * float(n - i)), -9.0)
			p.put("foot", 0, Vector2(0.0, foot), -8.0)
		else:
			p.put("arm", 0, Vector2(back * 7.0, 0.0), -9.0, 0.0 if back > 0.0 else PI)
		p.put("hub", 0, Vector2.ZERO, -4.0, 0.0, true)
		p.put("lamp", 1, Vector2.ZERO, 1.0, 0.0, true), 60.0, Rect2(-60.0, -40.0, 120.0, 60.0 + pole_h))
	if _kit == null:
		return
	_kit.pose(1, Vector2.ZERO, _current_angle())
	add_child(_kit)

# 등의 몸: 지주, 받침 팔, 빛을 따라 고개를 돌리는 등갓.
func _draw() -> void:
	if _kit != null:
		return
	if pole_h > 0.0:
		draw_rect(Rect2(Vector2(-5.0, 8.0), Vector2(10.0, pole_h)), Color(0.11, 0.12, 0.145))
		draw_rect(Rect2(Vector2(-5.0, 8.0), Vector2(3.0, pole_h)), Color(0.27, 0.29, 0.34))
		draw_rect(Rect2(Vector2(-14.0, pole_h - 2.0), Vector2(28.0, 10.0)), Color(0.15, 0.16, 0.19))
		draw_rect(Rect2(Vector2(-14.0, pole_h - 2.0), Vector2(28.0, 1.5)), Color(0.32, 0.35, 0.40))
	draw_rect(Rect2(Vector2(-4.0, 0.0), Vector2(8.0, 16.0)), Color(0.13, 0.14, 0.17))
	draw_rect(Rect2(Vector2(-4.0, 0.0), Vector2(2.0, 16.0)), Color(0.30, 0.32, 0.38))
	var ang: float = _current_angle()
	var flip: float = -1.0 if cos(ang) < 0.0 else 1.0
	draw_set_transform(Vector2.ZERO, ang, Vector2(1.0, flip))
	draw_colored_polygon(PackedVector2Array([Vector2(-19.0, -7.0), Vector2(-13.0, -12.0), Vector2(8.0, -13.0), Vector2(8.0, 13.0), Vector2(-13.0, 12.0), Vector2(-19.0, 7.0)]), Color(0.125, 0.135, 0.165))
	draw_colored_polygon(PackedVector2Array([Vector2(-13.0, -12.0), Vector2(8.0, -13.0), Vector2(8.0, -6.0), Vector2(-15.0, -5.0)]), Color(0.245, 0.265, 0.315))
	draw_line(Vector2(-13.0, -12.0), Vector2(8.0, -13.0), Color(0.46, 0.50, 0.57), 2.75, true)
	for i in 3:
		draw_line(Vector2(-11.0 + 5.0 * float(i), -8.0), Vector2(-11.0 + 5.0 * float(i), 9.0), Color(0.07, 0.075, 0.095), 1.5)
	draw_rect(Rect2(Vector2(8.0, -15.0), Vector2(6.0, 30.0)), Color(0.18, 0.195, 0.235))
	draw_rect(Rect2(Vector2(8.0, -15.0), Vector2(6.0, 3.0)), Color(0.44, 0.48, 0.55))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# 빛 원뿔: 레이마다 실제로 닿는 곳까지만 채운다. 가장자리도 눈에 보여야 하므로(빛 속이 곧 판정이다) 옅게만 풀고 끝선을 남긴다.
func _draw_beam(ci: Node2D) -> void:
	if power <= 0.0:
		return
	var ang: float = _current_angle()
	var col: Color = _tint()
	var base_a: float = (0.26 + 0.16 * clampf(_exposure / EXPOSE_NEED, 0.0, 1.0)) * power
	var dim: float = minf(power, 1.0)
	if _fan_r.size() == FAN_RAYS + 1:
		var rows: Array[float] = [0.0, 0.16, 0.42, 0.72, 1.0]
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		var idx := PackedInt32Array()
		var rim := PackedVector2Array()
		var lap := PackedInt32Array()                  # 디디는 면에 닿은 광선. 이 광선과 다음 광선의 사이를 앞 모서리까지 밝힌다
		var brow: float = BakedRoom.brink()
		var eye: Vector2 = Depth.eye(self) - global_position
		for i in FAN_RAYS + 1:
			var t: float = float(i) / float(FAN_RAYS)
			var v := Vector2.from_angle(lerpf(ang - spread, ang + spread, t))
			var soft: float = 0.50 + 0.50 * (1.0 - pow(absf(t * 2.0 - 1.0), 2.2))
			for k in rows.size():
				var reach: float = _fan_r[i] * rows[k]
				pts.append(v * reach)
				cols.append(Color(col.r, col.g, col.b, base_a * soft * pow(1.0 - reach / (length * 1.04), 1.15)))
			if i < FAN_RAYS:
				var w: int = rows.size()
				for k in w - 1:
					var o: int = i * w + k
					idx.append_array(PackedInt32Array([o, o + 1, o + w, o + 1, o + w + 1, o + w]))
				# 빛이 부딪힌 면은 환하게 드러난다.
				var near: float = maxf(_fan_r[i], _fan_r[i + 1])
				# 구운 방의 발판은 판정(24px)보다 얇다. 밑과 옆에 그은 줄은 허공에 뜨므로 디디는 윗면만 밝힌다.
				var lit: bool = BakedRoom.live == null or (_fan_top[i] == 1 and _fan_top[i + 1] == 1)
				if lit and near < length - 1.0 and absf(_fan_r[i] - _fan_r[i + 1]) < 40.0:
					rim.append(v * _fan_r[i])
					rim.append(Vector2.from_angle(lerpf(ang - spread, ang + spread, float(i + 1) / float(FAN_RAYS))) * _fan_r[i + 1])
					lap.append(i)
		# 구운 방의 바닥과 발판은 요원의 줄보다 앞으로 나와 있다. 빛이 요원의 줄에서 끊기면 바닥 한가운데에 줄이 뜬다.
		if brow > 0.0:
			for k in lap.size():
				var o: int = pts.size()
				for m in 2:
					var last: int = (lap[k] + m + 1) * rows.size() - 1
					rim[k * 2 + m] = Depth.seen(rim[k * 2 + m], -brow, eye)
					pts.append_array(PackedVector2Array([pts[last], rim[k * 2 + m]]))
					cols.append_array(PackedColorArray([cols[last], cols[last]]))
				idx.append_array(PackedInt32Array([o, o + 1, o + 2, o + 1, o + 3, o + 2]))
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, cols)
		if rim.size() >= 2:
			ci.draw_multiline(rim, Color(col.r, col.g, col.b, 0.50 * dim), 2.0)
		for side in [0, FAN_RAYS]:
			var e: int = side
			var ev := Vector2.from_angle(ang - spread if e == 0 else ang + spread)
			ci.draw_line(ev * 14.0, ev * _fan_r[e], Color(col.r, col.g, col.b, 0.10 * power), 2.25, true)
		# 빛 속을 떠도는 먼지
		for i in 14:
			var far: float = fposmod(float(i) * 137.0 + _t * (9.0 + float(i % 4) * 4.0), length)
			var u: float = 0.5 + 0.46 * sin(float(i) * 1.7 + _t * 0.31)
			if far < _fan_r[int(u * float(FAN_RAYS))] - 6.0:
				Fx.shape(ci, FxRecipes.K_CORE, Vector2.from_angle(lerpf(ang - spread, ang + spread, u)) * far, Vector2.ONE * (1.1 + 0.5 * float(i % 3)),
					Color(col.r, col.g, col.b, 0.60 * dim * (1.0 - far / length)))
	# 렌즈
	var lens: Vector2 = Vector2.from_angle(ang) * 13.0
	Fx.shape(ci, FxRecipes.K_GLOW, lens + Vector2.from_angle(ang) * 16.0, Vector2(52.0, 52.0), Color(col.r, col.g, col.b, 0.42 * power))
	ci.draw_set_transform(lens, ang, Vector2.ONE)
	Fx.shape(ci, FxRecipes.K_CORE, Vector2(1.0, 0.0), Vector2(3.5, 12.0), Color(col.r, col.g, col.b, dim))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
