class_name RivalNodeHpPip
extends Node2D
# 원래 Stage.gd 내부 클래스(_NodeHpPip) · 2026-09-11 분리.
# 목표 노드 피격 피드백 · 미니 HP 바 + 피격 플래시·파문 + 프롭 흔들림 콜백
# (사용자 2026-08-17 "맞고 있다는 타격감이 없어 부숴야 하는지도, 부숴지고 있는지도
# 모르겠다"). hp를 폴링해 감소 순간을 잡는다(시그널 불요 · 노드 사망 시 자체 정리).

var target: Node = null
var max_hp: int = 10
var jolt_cb: Callable = Callable()
var _last_hp: int = -1
var _flash_t: float = 0.0

func _ready() -> void:
	z_index = 6

func _physics_process(delta: float) -> void:
	if target == null or not is_instance_valid(target) or bool(target.get("dead")):
		queue_free()
		return
	global_position = (target as Node2D).global_position + Vector2(0.0, -66.0)
	var hp: int = int(target.get("hp"))
	if _last_hp >= 0 and hp < _last_hp:
		_flash_t = 0.22
		if jolt_cb.is_valid():
			jolt_cb.call()
	_last_hp = hp
	_flash_t = maxf(0.0, _flash_t - delta)
	queue_redraw()

func _draw() -> void:
	if _last_hp < 0:
		return
	var w: float = 56.0
	var ratio: float = clampf(float(_last_hp) / maxf(1.0, float(max_hp)), 0.0, 1.0)
	draw_rect(Rect2(Vector2(-w * 0.5 - 1.0, -4.0), Vector2(w + 2.0, 8.0)), Color(0.0, 0.0, 0.0, 0.6))
	var fill_col := Color(1.0, 1.0, 1.0) if _flash_t > 0.0 else Color(0.85, 0.55, 1.0)
	draw_rect(Rect2(Vector2(-w * 0.5, -3.0), Vector2(w * ratio, 6.0)), fill_col)
	# 피격 파문 링 · 장치 쪽으로 퍼진다(맞았다는 즉각 신호).
	if _flash_t > 0.0:
		var k: float = 1.0 - _flash_t / 0.22
		draw_arc(Vector2(0.0, 40.0), 12.0 + 26.0 * k, 0.0, TAU, 20, Color(1.0, 0.85, 1.0, 0.7 * (1.0 - k)), 3.75, true)
