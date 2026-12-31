class_name EnemyWire
extends Node2D

# 사람인 적이 높은 발판으로 옮길 때 쏘는 줄(EnemyFooting). 장갑에서 나간 고리가 발판에 걸리고, 줄이 감기며 몸을 끌어 올린다.
# 다 오르거나 도중에 손을 놓으면 고리가 풀려 장갑으로 돌아온다. 떼가 위에서 타고 내려오는 줄(CutWire)과 같은 강철 줄이다.

const BACK: float = 1500.0               # 풀린 고리가 돌아오는 빠르기
const DARK: Color = Color(0.030, 0.032, 0.038)
const STEEL: Color = Color(0.58, 0.61, 0.66)

var who: Enemy = null
var hook: Vector2 = Vector2.ZERO         # 고리가 걸리는 자리(월드)
var out: float = 0.0                     # 고리가 날아간 정도. 1 이면 걸렸다
var free: bool = false                   # 고리가 풀렸다
var _tip: Vector2 = Vector2.ZERO
var _glove: Vector2 = Vector2.ZERO
var _was: Vector2 = Vector2.ZERO         # 지난 물리 틱과 이번 물리 틱의 발 자리. 화면에는 그 사이가 보인다
var _now: Vector2 = Vector2.ZERO
var _loose: float = 0.0

static func of(e: Enemy, at: Vector2) -> EnemyWire:
	var w := EnemyWire.new()
	w.who = e
	w.hook = at
	w._was = e.global_position
	w._now = e.global_position
	w._glove = e.global_position + Vector2(0.0, -40.0)
	w._tip = w._glove
	w.z_index = 1                        # 줄을 쥔 사람의 앞, 요원의 뒤
	w.process_physics_priority = 1       # 적이 움직인 다음에 자리를 읽는다
	w.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	e.get_parent().add_child(w)
	return w

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(who) or who.dead:
		free = true
		return
	_was = _now
	_now = who.global_position

func _process(delta: float) -> void:
	if is_instance_valid(who) and not who.dead:
		var rig: Node = who.visual
		var hand: Vector2 = rig.call("glove_at") - who.global_position if rig != null and rig.has_method("glove_at") else Vector2(0.0, -40.0)
		_glove = _was.lerp(_now, Engine.get_physics_interpolation_fraction()) + hand
	if free:
		_loose += delta
		_tip = _tip.move_toward(_glove, BACK * delta)
		if _tip.distance_to(_glove) < 4.0 or _loose > 0.5:
			queue_free()
	else:
		_tip = _glove.lerp(hook, out)
	queue_redraw()

func _draw() -> void:
	var way: Vector2 = _tip - _glove
	var long: float = way.length()
	if long < 2.0:
		return
	var side: Vector2 = way.orthogonal() / long
	var slack: float = minf(1.0, _loose * 9.0) * 7.0 if free else (1.0 - out) * 5.0      # 날아가거나 풀린 줄은 출렁이고, 걸린 줄은 곧다
	var pts := PackedVector2Array()
	for i in 13:
		var u: float = float(i) / 12.0
		pts.append(_glove + way * u + side * sin(u * 9.0 - _loose * 26.0) * slack * sin(u * PI))
	draw_polyline(pts, DARK, 3.2, true)
	draw_polyline(pts, STEEL, 1.3, true)
	# 고리. 세 갈래 발톱이 진행 방향으로 벌어져 있다
	var f: Vector2 = way / long
	for s: float in [-1.0, 0.0, 1.0]:
		var claw := PackedVector2Array([_tip - f * 3.5, _tip + f * 0.8 + side * s * 3.2, _tip + f * 3.0 + side * s * 1.6])
		draw_polyline(claw, DARK, 3.0, true)
		draw_polyline(claw, STEEL, 1.3, true)
