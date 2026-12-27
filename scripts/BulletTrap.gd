class_name BulletTrap
extends Node2D

# 발사 포탑 · 표면에 장착되어 정해진 방향으로 빠른 총알을 쏜다. 파괴 불가, 회피해야 함.
# 모드:
#   "periodic"  : 텔레그래프(구경 충전) 후 주기 발사.
#   "triggered" : 평소 대기. 같은 trigger_id의 LaserTripwire가 발동하면 텔레그래프 후 버스트 발사.
# 총알은 EnemyBullet 재사용하되 속도를 높임(트랩은 더 위협적). SFX는 기존 enemy_patrol_fire.
# 하우징이 장착면(-direction)에 붙어 부유 안 함. ⚠ 표식 + Stage가 근접 시 VEIL "파괴 불가" 1회 안내.
#
# 그림(tools/bake/machines/gear.gdshaderinc)은 총의 얼개를 그대로 드러낸다. 총열이 몸보다 길고 가늘어서 멀리서도 어디를 쏘는지 보인다.
# 예전의 짧은 주황 상자는 처음 보는 사람 넷에게 경광등이나 공사장 고깔로 보였다. 평소의 총구는 식은 쇠이고, 쏘기 전에만 달아오른다.

const BULLET_SPEED: float = 460.0   # 적 일반탄(330)보다 빠름
const BULLET_LIFETIME: float = 1.6  # 날아가는 시간. 순찰병의 탄과 따로 정한다
# 조준선 길이 = 실제 총알 사거리(속도 × 수명 = 736px)와 일치시킴. 예전에는 선을 460만 그려
# 끝 너머에서도 맞던 불일치가 있었다. 이제 그려지는 위협 라인이 진짜 사거리를 정직하게 보여준다.
# 사용자 피드백 2026-06-13.
const LINE_LEN: float = BULLET_SPEED * BULLET_LIFETIME
const STUCK: float = 24.0           # 총구에서 이만큼 안에 있는 것은 포탑이 붙은 면이다. 조준선을 막는 것으로 치지 않는다
const TIP: float = 34.0             # 구운 총열의 끝. 탄은 예전대로 14px 앞에서 나온다
const COOL: float = 1.7             # 쏜 뒤 총구가 식는 빠르기(1초에)
const COL_PORT: Color = Color(0.16, 0.12, 0.10, 1.0)
const COL_EDGE: Color = Color(0.58, 0.42, 0.32, 1.0)
const COL_HOT: Color = Color(1.0, 0.55, 0.28)

var direction: Vector2 = Vector2.DOWN
var mode: String = "periodic"
var interval: float = 1.6
var telegraph: float = 0.5
var damage: int = 1
var burst: int = 3
var trigger_id: String = ""
var _t: float = 0.0
var _fire_t: float = -1.0       # 충전 카운트다운(>=0이면 충전 중)
var _burst_left: int = 0
var _burst_t: float = 0.0
var _reach: float = LINE_LEN     # 총알이 실제로 닿는 거리. 사이에 바닥이나 발판이 있으면 거기까지다

func setup(dir: Vector2, intv: float, phase: float, tel: float = 0.5, p_mode: String = "periodic", tid: String = "") -> void:
	direction = dir.normalized()
	interval = maxf(0.4, intv)
	telegraph = clampf(tel, 0.1, interval)
	_t = fposmod(phase, interval)
	mode = p_mode
	trigger_id = tid

func _ready() -> void:
	add_to_group("bullet_trap")
	z_index = 2
	_light = Fx.canvas(self, _draw_light)
	_dress.call_deferred()          # 방향은 _ready 다음에 정해지기도 한다(StageTerrain 은 붙인 뒤에 setup 을 부른다)

# 조준선은 총알이 멈추는 데서 끝난다. 바닥을 뚫고 그으면 바닥 밑에서도 맞는 것으로 보인다. 움직이는 발판이 가로막기도 하므로 틱마다 잰다.
func _physics_process(_delta: float) -> void:
	var from: Vector2 = global_position + direction * STUCK
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, global_position + direction * LINE_LEN, 1))
	_reach = LINE_LEN if hit.is_empty() else global_position.distance_to(hit["position"] as Vector2)

func _process(delta: float) -> void:
	if mode == "periodic":
		_t += delta
		if _t >= interval:
			_t -= interval
			_fire_one()
	else:
		_advance_burst(delta)
	if _kit != null:
		if _kick > 0.0:
			_kick = maxf(0.0, _kick - delta * 6.0)
			_kit.pose(1, -direction * 4.0 * _kick)
		var was: float = _hot
		_hot = maxf(sqrt(_glow()), _hot - delta * COOL)
		if _hot != was:
			_burn()
	_light.queue_redraw()

# LaserTripwire가 호출 · 대기 중인 triggered 포탑을 발사시킴.
func trigger_fire() -> void:
	if mode != "triggered":
		return
	if _fire_t >= 0.0 or _burst_left > 0:
		return  # 이미 동작 중
	_fire_t = telegraph

func _advance_burst(delta: float) -> void:
	if _fire_t >= 0.0:
		_fire_t -= delta
		if _fire_t <= 0.0:
			_fire_t = -1.0
			_burst_left = burst
			_burst_t = 0.0
		return
	if _burst_left > 0:
		_burst_t -= delta
		if _burst_t <= 0.0:
			_fire_one()
			_burst_left -= 1
			_burst_t = 0.08

func _fire_one() -> void:
	var host: Node = get_parent()
	if host == null:
		return
	var b := EnemyBullet.new()
	b.velocity = direction * BULLET_SPEED
	b.lifetime = BULLET_LIFETIME
	b.damage = damage
	b.by_enemy = false
	b.from = "자동 포탑"
	b.muzzle_flash = false                   # 불꽃은 포탑이 총열의 끝에서 낸다
	if _kit != null:
		b.muzzle = func() -> Vector2: return global_position + direction * TIP      # 총열을 지나는 동안에는 탄을 그리지 않는다
	host.add_child(b)
	b.global_position = global_position + direction * 14.0
	b.reset_physics_interpolation()
	Fx.muzzle(host, global_position + direction * _tip(), direction, Fx.ENEMY_FLASH, 1.1)
	_kick = 1.0
	_hot = 1.0
	SfxPlayer.play_at("enemy_patrol_fire", global_position, 0.0, 1.0, "turret_fire")

# 충전/경고 강도 0~1.
func _glow() -> float:
	if mode == "triggered":
		if _fire_t >= 0.0:
			return clampf(1.0 - _fire_t / telegraph, 0.0, 1.0)
		return 1.0 if _burst_left > 0 else 0.0
	var remaining: float = interval - _t
	if remaining > telegraph:
		return 0.0
	return clampf(1.0 - remaining / telegraph, 0.0, 1.0)

var _light: Node2D = null
var _kit: BakedProp = null           # 3D 로 구운 몸(TexLook). 없으면 _draw 가 예전 그림을 그린다
var _kick: float = 0.0               # 쏜 반동으로 총열이 물러난 정도
var _hot: float = 0.0                # 총구가 달아오른 정도. 차오르면서 밝아지고, 쏜 뒤에는 서서히 식는다

# 총구의 쇠를 _hot 만큼 달군다. 덜 달았을 때는 검붉고 다 달면 주황이다. 색을 여기서 넣어야 식은 총구가 갈색이 아니라 그을린 쇠로 보인다.
func _burn() -> void:
	_kit.mat.set_shader_parameter("chan", Vector4(_hot, 0.0, 0.0, 0.0))
	_kit.mat.set_shader_parameter("lamp_tint", Vector4(1.0, lerpf(0.12, 0.40, _hot), lerpf(0.02, 0.09, _hot), smoothstep(0.0, 0.30, _hot)))

# 총열의 끝까지의 거리. 불꽃과 달아오르는 빛이 여기서 난다.
func _tip() -> float:
	return TIP if _kit != null else 14.0

# 감지선에서 온 전선이 꽂히는 자리(LaserTripwire). 면에 박은 판의 속이다.
func plug() -> Vector2:
	return global_position - direction * 13.5

# 구운 몸을 붙인다. 천장과 바닥의 포탑은 판째로 면에 붙는다. 옆을 쏘는 포탑은 가까운 바닥에 다리를 세우고, 바닥이 멀면 뒤의 벽에서
# 까치발을 뻗어 매단다. 예전 그림은 뒤판만 있어 공중에 떠 보였다.
func _dress() -> void:
	if RoomPages.now("actors/gear") == null:
		return
	var wall: bool = false
	var floor_at: float = 0.0
	if absf(direction.x) > 0.5:
		for i in 2:
			await get_tree().physics_frame       # 갓 놓인 바닥은 물리 한 걸음 뒤에야 잡힌다
		floor_at = _surface(Vector2.DOWN, 46.0)
		wall = floor_at == 0.0
	var way: String = "right" if direction.x > 0.5 else ("left" if direction.x < -0.5 else ("up" if direction.y < 0.0 else "down"))
	_kit = BakedProp.make("gear", "gun %s %s %d" % [way, wall, roundi(floor_at)], func(p: MachinePainter) -> void:
		if wall:
			p.put("arm", 0, -direction * 14.0, -6.0, (-direction).angle())
		elif floor_at > 0.0:
			p.put("stand", 0, Vector2(-direction.x * 3.0, floor_at), -5.0)
		p.chan = 1                               # 총구의 빛나는 자리는 _hot 을 따른다
		p.put("barrel", 1, Vector2.ZERO, -1.0, direction.angle())
		p.chan = 0
		p.put("gun_" + way, 0, Vector2.ZERO, 1.0, 0.0, true), 44.0, Rect2(-64.0, -64.0, 128.0, 128.0))
	if _kit == null:
		return
	_kit.show_behind_parent = true
	_burn()
	add_child(_kit)
	queue_redraw()

# 그쪽으로 가장 가까운 면까지의 거리. 없으면 0
func _surface(way: Vector2, far: float) -> float:
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, global_position + way * far, 1))
	return 0.0 if hit.is_empty() else (Vector2(hit["position"]) - global_position).length()

# 몸체는 바뀌지 않으므로 처음 한 번만 그린다. 조준선과 구경의 불빛은 _draw_light가 그린다.
func _draw() -> void:
	if _kit != null:
		return
	var perp := Vector2(-direction.y, direction.x)
	var up: float = 1.0 if perp.y < 0.0 or (perp.y == 0.0 and perp.x < 0.0) else -1.0   # 위(또는 왼쪽)를 보는 쪽이 빛을 받는다
	# 장착 베이스(브래킷)는 -direction 쪽 표면에 붙는다.
	draw_colored_polygon(PackedVector2Array([
		perp * 16.0 - direction * 16.0, -perp * 16.0 - direction * 16.0,
		-perp * 14.0 - direction * 9.0, perp * 14.0 - direction * 9.0]), COL_PORT.darkened(0.25))
	draw_line(perp * 16.0 * up - direction * 16.0, perp * 14.0 * up - direction * 9.0, COL_EDGE.darkened(0.15), 2.75, true)
	for s in [-1.0, 1.0]:
		draw_circle(perp * 10.5 * float(s) - direction * 12.5, 1.6, COL_EDGE.darkened(0.35))
	# 포탑 하우징: 밝은 면과 어두운 면으로 나눈 깎인 통.
	var housing := PackedVector2Array([
		perp * 12.0 - direction * 9.0, -perp * 12.0 - direction * 9.0,
		-perp * 9.0 + direction * 6.0, perp * 9.0 + direction * 6.0])
	draw_colored_polygon(housing, COL_PORT)
	draw_colored_polygon(PackedVector2Array([
		perp * 12.0 * up - direction * 9.0, perp * 3.0 * up - direction * 9.0,
		perp * 2.0 * up + direction * 6.0, perp * 9.0 * up + direction * 6.0]), COL_PORT.lightened(0.16))
	draw_polyline(_closed(housing), COL_EDGE, 2.75, true)
	draw_line(perp * 11.0 - direction * 4.0, -perp * 11.0 - direction * 4.0, COL_PORT.darkened(0.5), 2.75, true)
	# 앞으로 나온 짧은 총열과 검은 구경
	draw_line(direction * 6.0, direction * 13.0, COL_PORT.lightened(0.10), 11.0)
	draw_line(direction * 11.5, direction * 13.5, COL_EDGE, 13.0)
	draw_line(direction * 12.0, direction * 14.0, Color(0.03, 0.025, 0.022), 7.0)

func _draw_light(ci: Node2D) -> void:
	var g: float = _glow()
	# 조준선: 1px 점선. 길이가 곧 실제 사거리다. 평소에는 흐리다가 쏘기 직전에 또렷해진다.
	var a: float = (0.14 if mode == "triggered" else 0.20) + 0.55 * g
	var tip: float = _tip()
	var dash := PackedVector2Array()
	var s: float = tip + 6.0
	while s < _reach:
		dash.append(direction * s)
		dash.append(direction * minf(s + 7.0, _reach))
		s += 15.0
	ci.draw_multiline(dash, Color(COL_HOT.r, COL_HOT.g, COL_HOT.b, a), 1.0)
	var perp := Vector2(-direction.y, direction.x)
	ci.draw_line(direction * _reach - perp * 5.0, direction * _reach + perp * 5.0, Color(COL_HOT.r, COL_HOT.g, COL_HOT.b, a), 2.75, true)
	if _kit != null:
		# 총구에 차오르는 불빛. 쇠가 달아오르는 것은 구운 그림이 하고 여기서는 둘레로 번지는 빛만 얹는다. 식은 총구에는 아무 빛도 없다.
		var at: Vector2 = direction * (tip - 2.0 - 4.0 * _kick)
		if _hot > 0.02:
			Fx.shape(ci, FxRecipes.K_GLOW, at, Vector2.ONE * (12.0 + 18.0 * g), Color(COL_HOT.r, COL_HOT.g, COL_HOT.b, 0.34 * _hot * _hot + 0.60 * g))
		if g > 0.0:
			Fx.shape(ci, FxRecipes.K_CORE, at + direction * 3.0, Vector2.ONE * (1.6 + 3.6 * g), Color(COL_HOT.r, COL_HOT.g, COL_HOT.b, g))
		return                               # 세모 표지는 몸통의 볼판에 구워져 있다
	# 구경에 차오르는 불빛
	Fx.shape(ci, FxRecipes.K_GLOW, direction * 14.0, Vector2.ONE * (13.0 + 19.0 * g), Color(COL_HOT.r, COL_HOT.g, COL_HOT.b, 0.45 + 0.55 * g))
	Fx.shape(ci, FxRecipes.K_CORE, direction * 14.0, Vector2.ONE * (2.2 + 3.0 * g), Color(COL_HOT.r, COL_HOT.g, COL_HOT.b, 0.50 + 0.50 * g))
	# 경고 삼각형은 하우징 뒤(장착면)에 붙는다.
	var wc: Vector2 = -direction * 22.0
	var warn := Color(1.0, 0.78, 0.2, 0.9)
	ci.draw_polyline(_closed(PackedVector2Array([wc + Vector2(0, -5), wc + Vector2(-5, 4), wc + Vector2(5, 4)])), warn, 2.75, true)
	ci.draw_line(wc + Vector2(0, -2), wc + Vector2(0, 1.5), warn, 2.75, true)

func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array(pts)
	if pts.size() > 0:
		out.append(pts[0])
	return out
