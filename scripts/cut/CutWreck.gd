class_name CutWreck
extends Node2D

# 합선으로 기둥에서 뜯겨 떨어지는 포탑의 총몸. 요원이 앞선 막의 끝에서 끊기로 한 포탑의 배전함을 쏘면 VEIL 이 이어받는 대신 이렇게 된다.
# 바닥에 부딪혀 한 번 터지고, 그을린 채 거기에 누워 있다. 요원의 길은 막지 않는다.

signal landed(at: Vector2)

const WEIGHT: float = 1500.0
const HOP: Vector2 = Vector2(26.0, -150.0)      # 뜯기는 순간 튀는 빠르기
const RISE: float = 11.0                 # 누웠을 때 총몸의 가운데가 바닥에서 뜬 높이
const SMOKE: float = 2.6                 # 연기가 나는 시간

var stage: CutStage = null
var _v: Vector2 = HOP
var _spin: float = 0.0
var _floor: float = INF
var _t: float = 0.0
var _down: float = -1.0                  # 바닥에 닿은 뒤 흐른 시간. 음수면 아직 떨어지는 중이다
var _puff: float = 0.0
var _bare: bool = true                   # 구운 그림이 없어 네모로 그린다
var _lean: float = 0.0

# parts 는 포탑이 넘겨주는 총열과 총몸의 그림이다.
static func of(s: CutStage, at: Vector2, lean: float, parts: Array) -> CutWreck:
	var w := CutWreck.new()
	w.stage = s
	w.position = at
	w.z_index = -1
	w._lean = lean
	var side: float = 1.0 if cos(lean) >= 0.0 else -1.0
	w._v.x *= side
	w._spin = 2.6 * side
	w._floor = s.ground_under(at + Vector2(0.0, 30.0)) - RISE
	s.host.add_child(w)
	for p in parts:
		if p != null:
			w._bare = false
			(p as Node2D).reparent(w)
	Fx.spark_shower(s.host, at, 1.8, CutStage.HOT)
	Fx.smoke_pop(s.host, at, 0.8)
	FxLight.flash(at, CutStage.HOT, 2.8, 380.0, 0.4, 70.0, 5.0)
	SfxPlayer.play_at("cover_break", at, 0.0, 1.15)
	return w

func _physics_process(delta: float) -> void:
	_t += delta
	if _down >= 0.0:
		_down += delta
		_puff -= delta
		if _down < SMOKE and _puff <= 0.0:
			_puff = 0.24
			Fx.smoke_pop(stage.host, global_position + Vector2(8.0 * sin(_t * 9.0), -10.0), 0.42 * (1.0 - _down / SMOKE) + 0.16)
		return
	_v.y += WEIGHT * delta
	_floor = maxf(_floor, stage.ground_under(position) - RISE)      # 발판을 벗어났으면 그 아래까지 떨어진다
	position += _v * delta
	rotation += _spin * delta
	if position.y < _floor:
		return
	position.y = _floor
	_down = 0.0
	rotation = _flat()
	Fx.explosion(stage.host, global_position, 96.0, Color(1.0, 0.86, 0.62))
	SfxPlayer.play_at("bomb_explode", global_position)
	landed.emit(global_position)

# 총열이 바닥을 따라 눕는 각도. 향하던 쪽으로 눕고 총구가 조금 내려간다.
func _flat() -> float:
	var a: float = wrapf(_lean + rotation, -PI, PI)
	return rotation + wrapf((0.08 if absf(a) < PI * 0.5 else PI - 0.08) - a, -PI, PI)

func _draw() -> void:
	if not _bare:
		return
	draw_circle(Vector2.ZERO, 11.0, Color(0.20, 0.21, 0.24))
	draw_line(Vector2.ZERO, Vector2.from_angle(_lean) * CutGun.LONG, Color(0.26, 0.28, 0.33), 11.0)
