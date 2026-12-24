class_name XpBar
extends Control

# 경험치 막대. 얻은 만큼 부드럽게 차오른다.
# 경로 지도와 일시정지 화면도 쓰므로 StageHud 에서 떼어 두었다. 거기 두면 그 화면들이 스테이지의 스크립트를 모두 읽는다.

var to: float = 0.0
var now: float = 0.0

func aim(v: float) -> void:
	v = clampf(v, 0.0, 1.0)
	if is_equal_approx(v, to):
		return
	to = v
	if to < now:
		now = 0.0   # 레벨이 올라 처음부터 다시 찬다
	set_process(true)

func _process(delta: float) -> void:
	now = lerpf(now, to, 1.0 - exp(-delta * 7.0))
	if absf(to - now) < 0.004:
		now = to
		set_process(false)
	queue_redraw()

func _draw() -> void:
	var r := Rect2(0.0, (size.y - 4.0) * 0.5, size.x, 4.0)
	draw_rect(r, Color(UiKit.SOFT.r, UiKit.SOFT.g, UiKit.SOFT.b, 0.28))
	if now > 0.0:
		draw_rect(Rect2(r.position, Vector2(r.size.x * now, r.size.y)), UiKit.XP)
