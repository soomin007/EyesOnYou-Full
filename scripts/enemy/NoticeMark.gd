class_name NoticeMark
extends Node2D

# 적이 요원을 알아챈 순간 머리 위에 잠깐 뜨는 느낌표. 떠 있는 시간은 알아챔 상태의 길이와 같다(EnemySenses.NOTICE_TIME).
# 이 표시가 사라져야 적이 공격할 수 있으므로, 요원은 표시를 보고 먼저 움직인다.
# 색은 위험을 뜻하는 주황이고 정예는 보라다. 한 번 뜨고 사라질 뿐 깜빡이지 않는다.

const POP_TIME: float = 0.07         # 이만큼 만에 튀어나와서
const SETTLE_TIME: float = 0.13      # 이때까지 제 크기로 돌아온다
const FADE_TIME: float = 0.08        # 끝에서 흐려지는 시간
const HEAD_GAP: float = 9.0          # 머리에서 띄우는 거리
const CREST_GAP: float = 17.0        # 정예는 계급장이 있어 더 띄운다
const ORANGE := Color(1.0, 0.58, 0.20)
const VIOLET := Color(0.80, 0.55, 1.0)
const EDGE := Color(0.05, 0.04, 0.07, 0.92)

var t: float = 0.0
var col: Color = ORANGE
var puzzled: bool = false            # 물음표. 불이 꺼져 요원을 놓친 적에게 뜬다

static func show_on(e: Enemy, lost: bool = false) -> void:
	if not e.is_inside_tree():
		return
	var old: Node = e.get_node_or_null("NoticeMark")
	if old != null:
		old.name = "NoticeMarkOld"
		old.queue_free()
	var m := NoticeMark.new()
	m.name = "NoticeMark"
	m.puzzled = lost
	m.col = Color(0.86, 0.90, 0.94) if lost else (VIOLET if e.elite else ORANGE)
	var rig := e.visual as ActorRig
	var top: float = rig.head_top * rig.bulk if rig != null else -52.0
	m.position = Vector2(0.0, top - (CREST_GAP if e.elite else HEAD_GAP))
	m.z_index = 6
	e.add_child(m)
	if not lost:
		SfxPlayer.play_at("enemy_notice", e.global_position)

func _process(delta: float) -> void:
	t += delta
	if t >= _life():
		queue_free()
		return
	queue_redraw()

func _life() -> float:
	return 1.3 if puzzled else EnemySenses.NOTICE_TIME

func _draw() -> void:
	var size: float = 1.0
	if t < POP_TIME:
		size = lerpf(0.35, 1.28, t / POP_TIME)
	elif t < SETTLE_TIME:
		size = lerpf(1.28, 1.0, (t - POP_TIME) / (SETTLE_TIME - POP_TIME))
	var left: float = _life() - t
	var a: float = clampf(left / FADE_TIME, 0.0, 1.0)
	draw_set_transform(Vector2(0.0, -4.0 * minf(t / SETTLE_TIME, 1.0)), 0.0, Vector2(size, size))
	# 위가 넓고 아래가 좁은 막대와 점. 어두운 테를 먼저 깔아 밝은 배경에서도 보이게 한다.
	_bar(1.7, Color(EDGE.r, EDGE.g, EDGE.b, EDGE.a * a))
	_bar(0.0, Color(col.r, col.g, col.b, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _bar(grow: float, c: Color) -> void:
	if puzzled:
		var hook := PackedVector2Array()
		for i in 9:
			hook.append(Vector2(0.0, -16.6) + Vector2.from_angle(lerpf(-PI, PI * 0.42, i / 8.0)) * 4.6)
		hook.append(Vector2(0.0, -9.6))
		hook.append(Vector2(0.0, -7.2))
		draw_polyline(hook, c, 2.9 + grow * 2.0, true)
		draw_circle(Vector2(0.0, -2.4), 2.1 + grow, c)
		return
	draw_colored_polygon(PackedVector2Array([
		Vector2(-3.4 - grow, -21.0 - grow), Vector2(3.4 + grow, -21.0 - grow),
		Vector2(1.7 + grow, -7.0 + grow), Vector2(-1.7 - grow, -7.0 + grow)]), c)
	draw_circle(Vector2(0.0, -2.4), 2.5 + grow, c)
