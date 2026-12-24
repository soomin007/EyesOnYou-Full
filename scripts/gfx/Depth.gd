class_name Depth
extends RefCounted

# 게임 면에서 뒤로 물러난 것을 구운 방과 같은 눈으로 본다. 방의 그림은 눈이 게임 면에서 EYE_D 떨어져 있고 화면 가운데보다 EYE_UP 위에
# 있다고 보고 구웠다(assets/shaders/baked.gdshader). 문 안이나 대피 칸에 들어간 몸도 같은 식으로 줄이고 눈 쪽으로 당겨야 발이 그 바닥에 놓인다.

const EYE_D: float = 1300.0
const EYE_UP: float = 190.0

# 눈이 있는 자리(월드). of 는 그 방에 있는 아무 노드다.
static func eye(of: CanvasItem) -> Vector2:
	var vp: Viewport = of.get_viewport()
	var mid: Vector2 = vp.get_canvas_transform().affine_inverse() * (vp.get_visible_rect().size * 0.5)
	var lift: Variant = of.get_parent().get("view_lift")        # 폰에서 멈춘 방을 내려 보여 주는 만큼. 눈은 내리지 않는다(Stage._show_lift)
	return mid - Vector2(0.0, EYE_UP + (float(lift) if lift != null else 0.0))

# back 만큼 뒤에 있는 것이 눈 쪽으로 당겨지는 정도. 크기는 1 에서 이만큼 줄어든다.
static func pull(back: float) -> float:
	return back / (EYE_D + back)

# back 만큼 뒤에 있는 점이 화면에서 보이는 자리
static func seen(at: Vector2, back: float, from: Vector2) -> Vector2:
	return at + (from - at) * pull(back)

# 벽에 뚫린 구멍으로 그 뒤를 볼 때 가로로 보이는 자리. x0 과 x1 은 구멍의 두 옆이고, front 와 rear 는 옆벽의 앞뒤 깊이다.
# 눈이 옆에 있으면 가까운 쪽 옆벽의 안쪽 면이 보이면서 구멍이 그만큼 좁아진다.
static func gap(x0: float, x1: float, front: float, rear: float, from: Vector2) -> Vector2:
	return Vector2(maxf(lerpf(x0, from.x, pull(front)), lerpf(x0, from.x, pull(rear))), minf(lerpf(x1, from.x, pull(front)), lerpf(x1, from.x, pull(rear))))
