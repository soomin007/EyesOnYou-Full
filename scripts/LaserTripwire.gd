class_name LaserTripwire
extends Node2D

# 레이저 탐지선 · 플레이어가 가로지르면 같은 trigger_id의 포탑(BulletTrap, triggered 모드)을
# 일제히 발사시킨다. 자신은 총알을 쏘지 않는 순수 탐지기(침투물 분위기의 레이저 detector).
# 포탑과 분리 배치 · 탐지선을 밟으면 "다른 곳"의 포탑들이 불을 뿜는다.
#
# 다른 곳의 포탑이 쏘므로 무엇 때문에 쏘는지 보여야 한다. 발신기에서 포탑까지 바닥(천장)을 따라 전선이 깔려 있고,
# 걸리면 주황빛이 그 전선을 달려 포탑에 닿은 다음 포탑의 총구가 달아오르며 쏜다(예고 0.5초 안에 닿는다).

const COL_LASER: Color = Color(1.0, 0.28, 0.24)
const COL_ALARM: Color = Color(1.0, 0.5, 0.2)
const RUN: float = 0.28              # 걸린 뒤 빛이 가장 먼 포탑까지 달려가는 시간
const HOLD: float = 0.85             # 전선이 켜져 있는 시간. 포탑이 다 쏠 때까지다
const LEAD_REST: Color = Color(0.120, 0.060, 0.048)  # 평소 전선의 등. 꺼진 유리로 보일 만큼 어둡다. 여기가 늘 붉으면 전선이 아니라 늘어선 경고등으로 읽힌다

var direction: Vector2 = Vector2.DOWN   # 빔이 뻗는 방향
var length: float = 240.0
var trigger_id: String = ""
var cooldown: float = 2.2
var _cd: float = 0.0
var _flash: float = 0.0
var _player: Node2D = null

func setup(dir: Vector2, len: float, tid: String, cd: float = 2.2) -> void:
	direction = dir.normalized()
	length = maxf(40.0, len)
	trigger_id = tid
	cooldown = maxf(0.5, cd)

func _ready() -> void:
	add_to_group("laser_tripwire")
	z_index = 2
	material = Fx.material()
	_dress.call_deferred()          # 방향과 길이는 _ready 다음에 정해지기도 한다

var _kit: BakedProp = null           # 3D 로 구운 발신기(TexLook). 예전 그림에는 빛의 양 끝에 아무것도 없었다
var _from: float = 0.0               # 빛이 나오는 자리와 닿는 자리(발신기의 유리)
var _to: float = 0.0
var _root: Vector2 = Vector2.ZERO    # 전선이 발신기에서 나가는 자리(내 좌표)
var _leads: PackedVector2Array = PackedVector2Array()     # 포탑마다 전선이 꽂히는 자리(내 좌표)
var _far_lead: float = 1.0           # 가장 먼 포탑까지의 거리
var _lead_lamps: Array[Node2D] = []
var _lead_t: float = -1.0            # 전선에 빛이 달리기 시작한 뒤 지난 시간. 음수면 꺼져 있다

# 구운 발신기. 빛이 나오는 쪽은 면에 붙는다. 맞은편도 면이면 거기에 받는 쪽을 붙이고, 허공이면 옆에 가는 대를 세워 받친다.
func _dress() -> void:
	if RoomPages.now("actors/gear") == null:
		return
	for i in 2:
		await get_tree().physics_frame           # 갓 놓인 벽과 바닥은 물리 한 걸음 뒤에야 잡힌다
	var near: float = _surface(24.0, -30.0, 0.0)
	var far: float = _surface(length - 24.0, length + 12.0, -1.0)
	_kit = BakedProp.make("gear", "eye %d %d %d %d" % [roundi(rad_to_deg(direction.angle())), roundi(near), roundi(far), roundi(length)], func(p: MachinePainter) -> void:
		var turn: float = direction.angle()
		if far >= 0.0:
			p.put("eye", 0, direction * far, 0.0, turn + PI)
		else:
			var side: Vector2 = direction.rotated(PI * 0.5) * 7.2
			var a: float = near + 3.0
			var b: float = length - 24.0
			var n: int = ceili((b - a) / 20.0)
			for i in n + 1:
				p.put("rod", 0, side + direction * lerpf(a, b, float(i) / float(n)), -2.0, turn)
			p.put("catch", 0, direction * length, 0.0, turn)
		p.put("eye", 0, direction * near, 1.0, turn), 60.0, Rect2(-24.0, -24.0, 48.0, 48.0).expand(direction * (length + 24.0) - Vector2(24.0, 24.0)).expand(direction * (length + 24.0) + Vector2(24.0, 24.0)))
	if _kit == null:
		return
	_from = near + 12.0
	_to = far - 12.0 if far >= 0.0 else length - 3.5
	_kit.show_behind_parent = true
	_kit.middle = 0.0
	add_child(_kit)
	_lay(near)

# 발신기에서 포탑까지 전선을 깐다. 이 감지선에 묶인 포탑은 모두 발신기와 같은 면(바닥이나 천장)에 붙어 있으므로 면을 따라 곧게 간다.
# 요원과 적이 그 앞을 지나가도록 뒤에 그린다.
func _lay(near: float) -> void:
	var under := Node2D.new()
	under.z_as_relative = false
	under.z_index = -1
	add_child(under)
	var ends := Vector2.ZERO                 # 왼쪽과 오른쪽으로 가장 멀리 간 거리
	for t in get_tree().get_nodes_in_group("bullet_trap"):
		var gun := t as BulletTrap
		if gun == null or gun.trigger_id != trigger_id or gun.direction.dot(direction) < 0.9:
			continue
		var plug: Vector2 = to_local(gun.plug())
		_root = Vector2(0.0, plug.y)
		_leads.append(plug)
		_far_lead = maxf(_far_lead, absf(plug.x))
		ends = Vector2(minf(ends.x, plug.x), maxf(ends.y, plug.x))
	for x: float in [ends.x, ends.y]:
		if absf(x) > 40.0:
			_lead_lamps.append(DeviceArt.signal_line(under, PackedVector2Array([_root, Vector2(x, _root.y)]), 0, LEAD_REST))

# 빛의 길 위 a 에서 b 로 가며 처음 만나는 면의 자리. 발판의 끝에 걸친 빛도 있어 양옆까지 본다. 없으면 none
func _surface(a: float, b: float, none: float) -> float:
	for off: float in [0.0, 8.0, -8.0]:
		var at: Vector2 = global_position + direction.orthogonal() * off
		var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(at + direction * a, at + direction * b, 1))
		if not hit.is_empty():
			return (Vector2(hit["position"]) - global_position).dot(direction)
	return none

func _get_player() -> Node2D:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	return _player

var _age: float = 0.0

func _process(delta: float) -> void:
	_age += delta
	if _flash > 0.0:
		_flash -= delta
	if _lead_t >= 0.0:
		_lead_t += delta
		if _lead_t > HOLD + 0.4:
			_lead_t = -1.0
		var lit: float = 0.0 if _lead_t < 0.0 else smoothstep(RUN * 0.6, RUN, _lead_t) * (1.0 - smoothstep(HOLD, HOLD + 0.4, _lead_t))
		for n in _lead_lamps:
			DeviceArt.set_lamp(n, LEAD_REST.lerp(COL_ALARM, lit))
	if _cd > 0.0:
		_cd -= delta
	elif _crossed():
		_trip()
	queue_redraw()

func _crossed() -> bool:
	var p := _get_player()
	if p == null:
		return false
	var rel: Vector2 = p.global_position - global_position
	var along: float = rel.dot(direction)
	var perp: float = absf(rel.dot(Vector2(-direction.y, direction.x)))
	return along >= 0.0 and along <= length and perp <= 16.0

func _trip() -> void:
	_cd = cooldown
	_flash = 0.45
	_lead_t = 0.0
	for t in get_tree().get_nodes_in_group("bullet_trap"):
		if t is BulletTrap and (t as BulletTrap).trigger_id == trigger_id:
			(t as BulletTrap).trigger_fire()

# 가는 빛줄기와 양 끝 발광점. 발동하면 주황으로 부풀었다가 가라앉고, 식는 동안에는 꺼진 듯 흐리다.
func _draw() -> void:
	var hot: float = clampf(_flash / 0.45, 0.0, 1.0)
	var a: float = 0.56
	if hot > 0.0:
		a = 0.56 + 0.44 * hot
	elif _cd > 0.0:
		a = 0.18
	var c: Color = COL_LASER.lerp(COL_ALARM, 1.0 if hot > 0.0 else 0.0)
	var col := Color(c.r, c.g, c.b, a)
	var start: Vector2 = direction * _from if _kit != null else Vector2.ZERO
	var endp: Vector2 = direction * (_to if _kit != null else length)
	Fx.thread(self, start, endp, 6.0 + 9.0 * hot, col, 1.0 + 1.6 * hot)
	for at in [start, endp]:
		var p: Vector2 = at
		Fx.shape(self, FxRecipes.K_GLOW, p, Vector2.ONE * (17.0 + 16.0 * hot), Color(c.r, c.g, c.b, 0.85 * a))
		Fx.shape(self, FxRecipes.K_CORE, p, Vector2.ONE * (3.2 + 1.8 * hot), col)
	_draw_leads()
	# 줄을 따라 천천히 오가는 먼지 반짝임. 켜져 있는 빛이라는 것이 멈춘 화면에서도 읽힌다.
	if _cd <= 0.0:
		for i in 2:
			var f: float = 0.5 - 0.5 * cos(_age * 0.7 + float(i) * 2.6)
			draw_set_transform(start.lerp(endp, f), direction.angle(), Vector2.ONE)
			Fx.shape(self, FxRecipes.K_GLOW, Vector2.ZERO, Vector2(20.0, 4.0), Color(1.0, 0.72, 0.64, 0.55))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# 전선을 달리는 빛. 발신기에서 떠나 포탑의 판에 닿으면 그 포탑이 다 쏠 때까지 이어져 있다가 함께 꺼진다.
func _draw_leads() -> void:
	if _lead_t < 0.0 or _leads.is_empty():
		return
	var k: float = 1.0 - smoothstep(HOLD, HOLD + 0.4, _lead_t)
	var run: float = _far_lead * _lead_t / RUN
	for p in _leads:
		var far: float = absf(p.x)
		var head := Vector2(signf(p.x) * minf(run, far), _root.y)
		Fx.thread(self, _root, head, 7.0, Color(COL_ALARM.r, COL_ALARM.g, COL_ALARM.b, 0.85 * k), 1.5)
		if run < far:
			Fx.shape(self, FxRecipes.K_GLOW, head, Vector2(26.0, 15.0), Color(1.0, 0.66, 0.36, 0.95))
			Fx.shape(self, FxRecipes.K_CORE, head, Vector2.ONE * 4.2, Color(1.0, 0.84, 0.62, 1.0))
		else:
			Fx.shape(self, FxRecipes.K_GLOW, p, Vector2(24.0, 14.0), Color(COL_ALARM.r, COL_ALARM.g, COL_ALARM.b, 0.80 * k))
	Fx.shape(self, FxRecipes.K_GLOW, _root, Vector2(22.0, 14.0), Color(COL_ALARM.r, COL_ALARM.g, COL_ALARM.b, 0.80 * k))
