class_name OldVeilRig
extends Node2D

# 최종 보스의 몸. 버려진 옛 VEIL 이다. FalseVeil 의 상태를 읽기만 하고 판정은 건드리지 않는다.
# 얼굴이 열린 어두운 자리가 맞는 원(반지름 34)이고, 두건과 늘어진 천은 그보다 훨씬 크다. 커도 놀이를 가리지 않도록 발판과 요원과 적의 뒤에 걸린다.
#
# 상태마다 눈과 천이 하는 말은 이렇다.
#   잠복, 도망 자리   그려 낸 그림이다. 가로줄로 성기고 뒤가 비치며 고리가 없다. 총알이 지나가면 그 자리가 찢긴다
#   겨눔              그림이 메워지며 눈이 가늘어진다
#   드러남            천이 또렷해지고 얼굴의 단이 고리로 켜진다. 이때만 맞는다
#   자리 옮김         입고 있던 두건의 눈이 꺼지고, 빛이 그 타래를 타고 올라가 다른 두건으로 내려온 뒤 그 눈이 켜진다
#   쓰러짐            눈이 천천히 감기고 천이 어두워져, 방에 걸린 꺼진 두건 가운데 하나가 된다

const SHEET: String = "actors/old_veil"
const LIFT: float = -12.0                 # 얼굴의 한가운데를 맞는 원에 맞춘다. 눈은 원의 한가운데보다 조금 위에 있어 발판에 가리지 않는다
const CLOTH: float = 0.80                 # 방의 빛을 받은 천의 밝기
const LAYER: int = -1
const LEAVE: float = 0.45                 # 벗어 두고 간 두건이 꺼지는 시간
const RISE: float = 1500.0                # 빛이 타래를 타고 가는 거리(px)

# FalseVeil.State 와 같은 순서
enum { PHASED, TELE, SOLID, FLEE, WARP, DYING }

var host: Node2D = null
var clock: float = 0.0
var hood: OldVeil = null
var left: OldVeil = null                  # 벗어 두고 간 두건
var room: OldVeilRoom = null
var _left_t: float = 99.0
var _since: float = 99.0                  # 새 두건으로 옮겨 온 지 지난 시간
var _worn: int = -1
var _was: Vector2 = Vector2.ZERO
var _mid: Vector2 = Vector2.ZERO          # 늘어진 천의 가운데와 끝이 끌려오는 거리와 그 빠르기
var _mid_v: Vector2 = Vector2.ZERO
var _tip: Vector2 = Vector2.ZERO
var _tip_v: Vector2 = Vector2.ZERO
var _hurt: float = 0.0
var _look_t: float = 0.0
var _sheet: RoomPages.Room = null

func mount(parent: Node2D) -> OldVeilRig:
	name = "Visual"
	host = parent
	z_as_relative = false
	z_index = LAYER
	_sheet = RoomPages.now(SHEET)
	hood = _hood()
	hood.position.y = LIFT
	hood.picture = 1.0
	add_child(hood)
	left = _hood()
	left.top_level = true
	left.z_as_relative = false
	left.z_index = LAYER - 2
	left.visible = false
	add_child(left)
	parent.add_child(self)
	_was = global_position
	advance(0.0)
	return self

# 웹에서 방의 그림이 끝내 오지 않았으면 늘 들어 있는 대화의 얼굴을 빌려 입는다. 방에 걸린 두건은 없다
func _hood() -> OldVeil:
	return OldVeil.bust(true) if _sheet == null else OldVeil.make(_sheet.tex["a"] as Texture2D, _sheet.plan, SHEET)

func _f(prop: StringName, fallback: float = 0.0) -> float:
	var v: Variant = host.get(prop)
	return fallback if v == null else float(v)

func _process(delta: float) -> void:
	if host != null:
		advance(delta)

static func _to(now: float, want: float, rate: float, dt: float) -> float:
	return lerpf(now, want, 1.0 - exp(-rate * dt)) if dt > 0.0 else want

# 방에 매달린 두건과 천. 보스가 쓰러져도 남아야 하므로 보스의 옆에 둔다
func _hang_room() -> void:
	var anchors: Variant = host.get(&"_anchors")
	if _sheet == null or room != null or anchors == null or (anchors as Array).is_empty() or host.get_parent() == null:
		return
	room = OldVeilRoom.make(_sheet.tex["a"] as Texture2D, _sheet.plan, SHEET, (anchors as Array).duplicate(), host)
	host.get_parent().add_child(room)

# 앞을 가리는 발판과 바닥. 지워진 발판은 충돌이 꺼져 있으므로 빠진다
func _find_decks() -> void:
	var out := PackedVector4Array()
	var ground: float = 1.0e6
	var stage: Node = host.get_parent()
	if stage != null and stage.get("GROUND_Y") != null:
		ground = float(stage.get("GROUND_Y"))
		out.append(Vector4(-1.0e5, ground - 1.0, 1.0e5, ground + 2000.0))
	for b in get_tree().get_nodes_in_group("platform"):
		for c in (b as Node).get_children():
			var s := c as CollisionShape2D
			if s == null or s.disabled or not (s.shape is RectangleShape2D) or out.size() >= 12:
				continue
			var half: Vector2 = (s.shape as RectangleShape2D).size * 0.5
			var at: Vector2 = s.global_position
			if at.y - half.y < ground - 4.0:
				out.append(Vector4(at.x - half.x, at.y - half.y, at.x + half.x, at.y + half.y))
	hood.behind(out, ground - 5.0, 0.0)
	left.behind(out, ground - 5.0, 0.0)
	if room != null:
		room.behind(out, ground - 5.0, 0.0)

func advance(delta: float) -> void:
	clock += delta
	_look_t -= delta
	if _look_t <= 0.0 and is_inside_tree():
		_look_t = 0.25
		_hang_room()
		_find_decks()
	var s: int = int(_f(&"state"))
	var ch: int = clampi(int(_f(&"chapter", 1.0)), 1, 3)
	var t: float = _f(&"_state_t")
	var step: Vector2 = global_position - _was
	_was = global_position
	if step.length() > 90.0 and delta > 0.0:
		_leave(global_position - step)
	_since += delta
	if ch - 1 != _worn:
		_worn = ch - 1
		hood.dress(_worn)
		if room != null:
			room.turn_page(ch)
	var pic: float = 0.0
	var cloth: float = CLOTH
	var burn: float = 1.0
	var ring: float = 0.0
	var squint: float = 0.0
	match s:
		PHASED:
			pic = 1.0
			burn = 0.62
			squint = 0.30
		TELE:
			var k: float = clampf(t / 0.5, 0.0, 1.0)
			pic = 1.0 - k
			burn = 0.7 + 0.5 * k
			squint = 0.80
			ring = 0.22 * k
		SOLID:
			burn = 1.15
			ring = 1.0
			squint = 0.40 if host.get(&"_gaze_on") == true else 0.0
		FLEE:
			pic = 0.62
			burn = 0.85
			squint = 0.25
		WARP:
			pic = 0.55
			cloth = lerpf(OldVeilRoom.DEAD, CLOTH, clampf(t / 0.40, 0.0, 1.0))
		DYING:
			var d: float = _f(&"_die_t")
			burn = maxf(0.0, 1.0 - d / 1.1)
			cloth = lerpf(CLOTH, OldVeilRoom.DEAD, clampf(d / 1.2, 0.0, 1.0))
			hood.fade = 1.0 - smoothstep(1.4, 1.9, d)
	hood.picture = _to(hood.picture, pic, 14.0, delta)
	hood.cloth = _to(hood.cloth, cloth, 14.0, delta)
	hood.burn = _to(hood.burn, burn, 12.0, delta)
	hood.ember = 0.30 * hood.burn * (0.86 + 0.14 * sin(clock * 0.9))
	hood.ring = _to(hood.ring, ring, 16.0, delta)
	hood.squint = _to(hood.squint, squint, 9.0, delta)
	hood.lid = _f(&"_lid")
	var struck: float = clampf(_f(&"_hit_flash_t") / 0.25, 0.0, 1.0)
	if struck > _hurt + 0.3 and s == SOLID:
		_mid_v.x += 260.0 * _f(&"last_hit_from_dir")          # 맞은 쪽에서 밀려 천이 출렁인다
		_tip_v.x += 420.0 * _f(&"last_hit_from_dir")
	_hurt = struck
	hood.wince = struck if s == SOLID or s == DYING else 0.0
	# 그림에 총알이 지나가면 그 자리가 찢긴다. 옮겨 온 직후에도 그림이 아직 고르지 않다
	hood.tear = maxf(0.45 * clampf(_f(&"_ripple_t") / 0.35, 0.0, 1.0), 0.7 * clampf(1.0 - _since / 0.30, 0.0, 1.0)) * (1.0 if GameState.screen_fx_enabled else 0.4)
	hood.pulse = maxf(RISE * (1.0 - _since / 0.40), 0.0)
	var g: Variant = host.get(&"_gaze")
	var look: Vector2 = (g as Vector2) / 10.0 if g != null else Vector2.ZERO
	hood.gaze = look
	hood.head = hood.head.lerp(look, 1.0 - exp(-4.5 * delta))
	var lean: float = -0.09 - 0.035 * float(_worn) + 0.02 * sin(clock * 0.7)
	if s == DYING and room != null:
		lean = room.roll_at(global_position)
	hood.roll = _to(hood.roll, lean, 3.0, delta)
	var push: Variant = host.call(&"wave_now") if host.has_method(&"wave_now") else null          # 가까이 붙은 요원을 밀어내는 빛
	hood.wave = Vector4(global_position.x, global_position.y, (push as Vector2).x, (push as Vector2).y) if push != null else Vector4.ZERO
	hood.breath = 0.006 * sin(clock * 1.1)
	_drag(step if step.length() <= 90.0 else Vector2.ZERO, delta)
	hood.clock = clock
	hood.wear_look()
	_dim_left(delta)
	if s != DYING:
		FxLight.hold(global_position + Vector2(-14.0, LIFT), Color(0.62, 0.30, 1.0), 0.7 * hood.burn * (1.0 - hood.lid) * (1.0 - 0.5 * hood.picture), 260.0, 70.0)

# 입고 있던 두건을 두고 떠난다. 눈이 꺼지면서 빛이 타래를 타고 올라간다
func _leave(from: Vector2) -> void:
	left.global_position = from + Vector2(0.0, LIFT)
	left.reset_physics_interpolation()
	left.visible = true
	left.dress(maxi(_worn, 0))
	for p in [&"gaze", &"head", &"roll", &"cloth", &"burn", &"ember", &"squint", &"ring", &"picture", &"pull"]:
		left.set(p, hood.get(p))
	_left_t = 0.0
	_since = 0.0
	if room != null:
		hood.roll = room.roll_at(global_position)
	hood.head = Vector2.ZERO
	hood.cloth = OldVeilRoom.DEAD
	hood.burn = 0.0
	hood.ring = 0.0
	_mid = Vector2.ZERO
	_tip = Vector2.ZERO
	_mid_v = Vector2((from - global_position).normalized().x * 90.0, 0.0)          # 눈이 켜지며 몸서리친다
	_tip_v = _mid_v * 1.6

func _dim_left(delta: float) -> void:
	if not left.visible:
		return
	_left_t += delta
	var k: float = clampf(_left_t / LEAVE, 0.0, 1.0)
	left.clock = clock
	left.lid = clampf(k / 0.42, 0.0, 1.0)
	left.ring = _to(left.ring, 0.0, 20.0, delta)
	left.cloth = _to(left.cloth, OldVeilRoom.DEAD, 9.0, delta)
	left.pulse = maxf(RISE * _left_t / 0.40, 1.0)
	left.fade = 1.0 - smoothstep(0.55, 1.0, k)
	left.wear_look()
	left.visible = k < 1.0

# 늘어진 천은 몸이 가는 쪽의 반대로 끌리다가 천천히 따라온다. 끝일수록 늦다
func _drag(step: Vector2, delta: float) -> void:
	if delta <= 0.0:
		return
	var want: Vector2 = (-step / delta * 0.55).limit_length(90.0)
	var rest: float = minf(delta, 0.1)
	while rest > 0.0:
		var dt: float = minf(rest, 1.0 / 60.0)
		rest -= dt
		_mid_v += ((want * 0.6 - _mid) * 46.0 - _mid_v * 8.5) * dt
		_mid += _mid_v * dt
		_tip_v += ((want - _tip) * 17.0 - _tip_v * 4.6) * dt
		_tip += _tip_v * dt
	hood.pull = Vector4(_mid.x, _mid.y * 0.5, _tip.x, _tip.y * 0.5)
