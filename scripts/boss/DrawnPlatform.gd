class_name DrawnPlatform
extends StaticBody2D
# 원래 Stage.gd 내부 클래스(_DrawnPlatform) · 2026-09-11 분리.
# 거짓 발판 · 2장 · 진짜 발판과 같은 3단 패널이되 바이올렛 짜임과 주기 슬립이 남는다(tell · 항상 켜짐).
# 원웨이·"platform" 그룹이라 발판 규약(아래 통과·탄 차단) 그대로. 요원이 위에 접지하면 0.12s 뒤 찢어져
# 발이 빠진다(낙하 피해 없음 · 비용 = 시간·복귀 · DisguisedSpike 문법의 발판판). 신뢰 warm/thaw면
# 내 VEIL이 시안 취소선을 긋는다(mark_by_veil).

var w: float = 140.0
var torn: bool = false
var marked: bool = false
var _t: float = 0.0
var _stood_t: float = 0.0
var _torn_t: float = 0.0
var _mark_t: float = 0.0
var _shape: CollisionShape2D = null
func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("platform")
	add_to_group("drawn_platform")
	z_index = 1
	_shape = CollisionShape2D.new()
	_shape.one_way_collision = true
	var rs := RectangleShape2D.new()
	rs.size = Vector2(w, 24.0)
	_shape.shape = rs
	add_child(_shape)
func mark_by_veil() -> void:
	marked = true
	_mark_t = 0.0
func fade_out() -> void:
	tear(false)
func tear(by_step: bool) -> void:
	if torn:
		return
	torn = true
	_torn_t = 0.0
	if _shape != null:
		_shape.set_deferred("disabled", true)
	if by_step:
		SfxPlayer.play_at("bestiary_first_seen", global_position)
func _physics_process(delta: float) -> void:
	_t += delta
	if marked:
		_mark_t += delta
	if torn:
		_torn_t += delta
		if _torn_t > 0.45:
			queue_free()
			return
		queue_redraw()
		return
	# 밟기 감지 · 직전 move_and_slide의 접지 콜라이더가 이 몸이면 밟은 것(위치 근사 대신 실제 판정).
	var tree := get_tree()
	if tree != null:
		var arr := tree.get_nodes_in_group("player")
		var standing: bool = false
		if arr.size() > 0 and arr[0] is CharacterBody2D:
			var pc := arr[0] as CharacterBody2D
			var rel: Vector2 = pc.global_position - global_position
			if absf(rel.x) <= w * 0.5 + 40.0 and absf(rel.y) < 80.0 and pc.is_on_floor():
				for i in pc.get_slide_collision_count():
					if pc.get_slide_collision(i).get_collider() == self:
						standing = true
						break
		if standing:
			_stood_t += delta
			if _stood_t >= 0.12:
				tear(true)
		else:
			_stood_t = 0.0
	queue_redraw()
func _draw() -> void:
	var appear: float = clampf(_t / 0.35, 0.0, 1.0)
	var a: float = appear
	var tear_k: float = 0.0
	if torn:
		tear_k = _torn_t / 0.45
		a = 1.0 - tear_k
	var slip: float = 3.0 if fmod(_t, 1.9) < 0.1 else 0.0
	var hw: float = w * 0.5
	var px: float = -hw + slip
	var py: float = -12.0
	# 3단 패널 · 진짜 발판 팔레트에 바이올렛을 섞는다(같은 구조물 문법 + 다른 재질).
	draw_rect(Rect2(Vector2(px, py + 4.0), Vector2(w, 16.0)), Color(0.27, 0.19, 0.38, 0.95 * a), true)
	draw_rect(Rect2(Vector2(px, py), Vector2(w, 4.0)), Color(0.66, 0.54, 0.86, a), true)
	draw_rect(Rect2(Vector2(px, py + 20.0), Vector2(w, 4.0)), Color(0.08, 0.06, 0.12, a), true)
	# 짜임 tell · 표면을 가로지르는 스캔라인 + 찢김 시 밴드가 좌우로 흩어짐.
	var y: float = py + 6.0
	while y < py + 20.0:
		var off: float = tear_k * (30.0 if fmod(y, 8.0) < 4.0 else -30.0)
		draw_rect(Rect2(Vector2(px + off, y), Vector2(w, 1.5)), Color(0.78, 0.50, 1.0, 0.60 * a), true)
		y += 4.0
	# 내 VEIL 취소선(시안) · 신뢰 warm/thaw · "이건 제 것이 아닙니다".
	if marked:
		var k: float = clampf(_mark_t / 0.22, 0.0, 1.0)
		draw_line(Vector2(-hw - 6.0, py + 10.0), Vector2(lerpf(-hw - 6.0, hw + 6.0, k), py + 10.0),
			Color(0.45, 0.90, 1.0, 0.9 * a), 2.5)
