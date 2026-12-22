class_name P3ErasedPlatform
extends Node2D
# 14-1 P3 2장 · 지워진 발판(3차 리워크 §11.4 R9 · 2026-09-11). 거짓 발판(밟으면 찢어지는 가짜)을
# 폐지하고, 대신 **진짜 발판 하나를 실제로 지운다**. 방이 닳고 경로가 정말 바뀐다는 것이 2장의 압박이며,
# 거짓 발판처럼 "밟을 이유 없는 다리"가 아니라 원래 쓰던 길이 사라지므로 결정이 실제로 바뀐다.
#
# 구현: 맵 발판(그룹 platform · StaticBody2D는 원점 · 자식 CollisionShape2D.position이 좌표)을 찾아
# 그 모양만 끈다(set_deferred · 물리 콜백 안전). 몸통·그림은 Stage의 정적 비주얼이라 그대로 남으므로,
# 이 노드가 그 자리에 와이어 윤곽(P3Wire 문법)을 0.35s 전이로 덮어 "그려진 흔적만 남았다"를 만든다.
# 복원(restore)으로 3장 진입 때 원래대로 돌아간다 · 누적은 항상 1개(디렉터가 보장).
# 낙하 피해 없음 · 계단·발밑·눈이 앉은 자리는 제외(경로 연결성 · §11.13 리스크 9).

const FADE_DUR: float = 0.35        # 와이어 전이
const MARK_DUR: float = 0.22        # 시안 취소선 긋는 시간
const THICK: float = 24.0           # 발판 두께(맵 공통)

var plat_idx: int = -1              # host._debris_mark_platforms() 인덱스(계측용)
var plat_w: float = 0.0
var marked: bool = false
var erased: bool = false
var _t: float = 0.0
var _mark_t: float = 0.0
var _body: StaticBody2D = null
var _shape: CollisionShape2D = null

func _ready() -> void:
	z_index = 1
	add_to_group("p3_erased")

# plat = {"x", "y", "w"} · y = 콜리전 중심(윗면은 y − 12). 성공하면 true.
func erase(plat: Dictionary) -> bool:
	var px: float = float(plat.get("x", 0.0))
	var py: float = float(plat.get("y", 0.0))
	plat_w = float(plat.get("w", 0.0))
	var tree := get_tree()
	if tree == null:
		return false
	for n in tree.get_nodes_in_group("platform"):
		var body := n as StaticBody2D
		if body == null:
			continue
		for c in body.get_children():
			var cs := c as CollisionShape2D
			if cs == null:
				continue
			if absf(cs.position.x - px) > 1.0 or absf(cs.position.y - py) > 1.0:
				continue
			_body = body
			_shape = cs
			break
		if _shape != null:
			break
	if _shape == null:
		return false
	if plat_w <= 0.0:
		var rs := _shape.shape as RectangleShape2D
		if rs != null:
			plat_w = rs.size.x
	_shape.set_deferred("disabled", true)
	erased = true
	_t = 0.0
	global_position = Vector2(px, py)
	SfxPlayer.play_at("drop_platform_descend", global_position, -8.0, 1.0, "platform_gone")
	queue_redraw()
	return true

# 내 VEIL의 지각 보조(warm/thaw) · 시안 취소선 1줄. "저 발판은 더 이상 발판이 아니다".
func mark_by_veil() -> void:
	if marked:
		return
	marked = true
	_mark_t = 0.0

# 원래대로 · 3장 진입·페이즈 종료·다음 자리에서 디렉터가 부른다.
func restore() -> void:
	if _shape != null and is_instance_valid(_shape):
		_shape.set_deferred("disabled", false)
	erased = false
	queue_free()

func _process(delta: float) -> void:
	_t += delta
	if marked:
		_mark_t += delta
	if _t < FADE_DUR + 0.05 or marked:
		queue_redraw()

func _draw() -> void:
	if not erased:
		return
	var k: float = clampf(_t / FADE_DUR, 0.0, 1.0)
	var hw: float = plat_w * 0.5
	var top: float = -THICK * 0.5
	# 원래 발판 자리를 덮는 어두운 판 · 남아 있는 정적 그림 위로 "지워짐"을 깔아 준다.
	draw_rect(Rect2(Vector2(-hw, top), Vector2(plat_w, THICK)), Color(0.05, 0.04, 0.07, 0.86 * k), true)
	# 와이어 윤곽 + 대각 2줄(P3Wire와 같은 어휘 = 같은 손이 벗긴 것).
	var wc := Color(0.85, 0.62, 1.0, 0.55 * k)
	draw_rect(Rect2(Vector2(-hw, top), Vector2(plat_w, THICK)), wc, false, 1.5)
	draw_line(Vector2(-hw, top), Vector2(hw, top + THICK), Color(wc.r, wc.g, wc.b, wc.a * 0.6), 1.0)
	draw_line(Vector2(-hw, top + THICK), Vector2(hw, top), Color(wc.r, wc.g, wc.b, wc.a * 0.6), 1.0)
	# 끊긴 양끝 · 윗면이 이어지지 않는다는 표시(여기서 발이 빠진다).
	for sx in [-hw, hw]:
		draw_line(Vector2(float(sx), top - 5.0), Vector2(float(sx), top + 5.0), Color(0.95, 0.85, 1.0, 0.7 * k), 2.0)
	if marked:
		var mk: float = clampf(_mark_t / MARK_DUR, 0.0, 1.0)
		draw_line(Vector2(-hw - 6.0, top + THICK * 0.5), Vector2(lerpf(-hw - 6.0, hw + 6.0, mk), top + THICK * 0.5),
			Color(0.45, 0.90, 1.0, 0.9), 2.5)
