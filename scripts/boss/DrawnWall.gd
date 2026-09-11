class_name DrawnWall
extends StaticBody2D
# 원래 Stage.gd 내부 클래스(_DrawnWall) · 2026-09-11 분리.
# 그려진 벽 · 2장 · 통로를 막는 바이올렛 스캔라인 벽. 레이어 8(요원·내 탄만 막힌다 · 저쪽 탄은 제 그림을
# 통과한다 = 제 회선 관통 모순 방지). 내 탄 2회로 찢으면 뚫린다(hit_by_bullet · Bullet의 StaticBody2D
# 분기 · "잘하면 빨라진다" 손잡이). 첫 피격에 균열 선 2개 = "한 발 더면 찢긴다" 예고.
#
# 3차 리워크(2026-09-11 §11.4 R8): 2장 앞벽은 눈 앞 110px에 서서 **창을 여는 유일한 행동**이 된다.
# 찢는 순간 디렉터(CONNECT_DEFERRED · 여기는 Bullet 물리 콜백 안이다)를 거쳐 눈이 즉시 모습을
# 드러내므로, 찢김 자체가 빔 2연의 예고다.

# 계측 계약(rival_v3_harness_spec §3) · 내 탄으로 찢은 순간만(fade_out 소거는 발화하지 않는다).
signal torn_by_shot

var h: float = 150.0
var w: float = 24.0
var hits: int = 0
var torn: bool = false
var _t: float = 0.0
var _torn_t: float = 0.0
var _hit_t: float = 0.0
var _shape: CollisionShape2D = null
func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	add_to_group("drawn_wall")
	z_index = 3
	_shape = CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(w, h)
	_shape.shape = rs
	_shape.position = Vector2(0.0, -h * 0.5)
	add_child(_shape)
func hit_by_bullet() -> void:
	if torn:
		return
	hits += 1
	_hit_t = 0.3
	if hits >= 2:
		tear(true)
	else:
		SfxPlayer.play_at("bullet_impact_wall", global_position)
func fade_out() -> void:
	tear(false)
func tear(by_shot: bool) -> void:
	if torn:
		return
	torn = true
	_torn_t = 0.0
	if _shape != null:
		_shape.set_deferred("disabled", true)
	if by_shot:
		SfxPlayer.play_at("bestiary_first_seen", global_position)
		emit_signal("torn_by_shot")
func _process(delta: float) -> void:
	_t += delta
	_hit_t = maxf(0.0, _hit_t - delta)
	if torn:
		_torn_t += delta
		if _torn_t > 0.4:
			queue_free()
			return
	queue_redraw()
func _draw() -> void:
	var appear: float = clampf(_t / 0.35, 0.0, 1.0)
	var a: float = appear
	var tear_k: float = 0.0
	if torn:
		tear_k = _torn_t / 0.4
		a = 1.0 - tear_k
	var slip: float = 3.0 if fmod(_t, 1.9) < 0.1 else 0.0
	var vi := Color(0.72, 0.42, 1.0)
	var top: float = -h * appear
	var y: float = 0.0
	while y > top:
		var off: float = slip + tear_k * (26.0 if fmod(y, 8.0) < 4.0 else -26.0)
		draw_rect(Rect2(Vector2(-w * 0.5 + off, y - 2.0), Vector2(w, 2.0)),
			Color(vi.r, vi.g, vi.b, (0.45 + 0.25 * _hit_t) * a), true)
		y -= 4.0
	draw_line(Vector2(-w * 0.5 + slip, 0.0), Vector2(-w * 0.5 + slip, top), Color(0.90, 0.75, 1.0, 0.85 * a), 2.0)
	draw_line(Vector2(w * 0.5 + slip, 0.0), Vector2(w * 0.5 + slip, top), Color(0.90, 0.75, 1.0, 0.85 * a), 2.0)
	if hits >= 1 and not torn:
		for cy in [-h * 0.35, -h * 0.62]:
			draw_line(Vector2(-w * 0.5 - 4.0, float(cy)), Vector2(w * 0.5 + 4.0, float(cy) + 6.0), Color(1.0, 1.0, 1.0, 0.75 * a), 2.0)
