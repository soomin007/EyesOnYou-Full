class_name FirePatch
extends Node2D

# SENTINEL 보스 폭탄의 잔류 불(sentinel_v2_spec §9.5(e) · 2026-09-11). 폭탄이 발판/지면에 착탄한 자리에
# 폭 150 · 높이 36의 불 띠가 2.2s 남아 "서 있던 자리"를 못 쓰게 한다(잔류 2.2s > 대시 0.18s).
# 수동 _check_hit 노드 · 콜리전 없음 · 플레이어만 맞는다(적 무피해). clear_protect·invuln 게이트는
# Player.take_hit이 처리. 상수는 BossSentinel.FIRE_* 와 같은 값이어야 한다(하니스 geometry_eq 대조).

const W: float = 150.0
const H: float = 36.0
const DURATION: float = 2.2
const TICK: float = 0.5
const DAMAGE: int = 1

var width: float = W
var surface_y: float = 0.0
var life: float = DURATION
var _tick_t: float = 0.0
var _seed: float = 0.0

func setup(pos: Vector2, w: float = W) -> void:
	global_position = pos
	surface_y = pos.y
	width = w
	life = DURATION
	_tick_t = 0.0
	_seed = randf() * 10.0
	z_index = 3
	add_to_group("fire_patch")

func _process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	_tick_t -= delta
	if _tick_t <= 0.0:
		_tick_t = TICK
		_check_hit()
	queue_redraw()

# 판정 = 그린 영역 · 발 x가 폭 안이고 발 y가 [표면-H, 표면+8] 안.
func _check_hit() -> void:
	var p: Node = get_tree().get_first_node_in_group("player")
	if p == null or not (p is Node2D):
		return
	var pos: Vector2 = (p as Node2D).global_position
	if absf(pos.x - global_position.x) > width * 0.5:
		return
	if pos.y < surface_y - H or pos.y > surface_y + 8.0:
		return
	if p.has_method("take_hit"):
		p.call("take_hit", DAMAGE)
		SfxPlayer.play_at("spike_hit", pos, -6.0)

func _draw() -> void:
	var k: float = clampf(life / DURATION, 0.0, 1.0)
	var t: float = Time.get_ticks_msec() * 0.001 + _seed
	var hw: float = width * 0.5
	# 바닥 불 띠(판정 폭 = 그린 폭).
	draw_rect(Rect2(Vector2(-hw, -H), Vector2(width, H)), Color(1.0, 0.45, 0.12, 0.22 * k))
	draw_rect(Rect2(Vector2(-hw, -10.0), Vector2(width, 10.0)), Color(1.0, 0.62, 0.18, 0.55 * k))
	# 일렁이는 불꽃 혀 · 폭 안에서만.
	var n: int = 9
	for i in n:
		var fx: float = -hw + (float(i) + 0.5) * width / float(n)
		var fh: float = (0.55 + 0.45 * absf(sin(t * 7.0 + float(i) * 1.7))) * H * k
		var fw: float = width / float(n) * 0.45
		var pts := PackedVector2Array([
			Vector2(fx - fw, -2.0), Vector2(fx + sin(t * 11.0 + float(i)) * 4.0, -fh), Vector2(fx + fw, -2.0)])
		draw_polygon(pts, PackedColorArray([Color(1.0, 0.72 - 0.3 * k, 0.2, 0.7 * k)]))
