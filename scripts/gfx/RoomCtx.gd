class_name RoomCtx
extends RefCounted

# 방 하나의 그림을 그릴 때 필요한 정보. 방 그림 코드는 이것만 받아서 그린다(Stage 안쪽을 직접 읽지 않는다).

var host: Node2D = null          # Stage. 메시와 움직이는 소품을 여기에 붙인다
var rid: String = ""
var seg: int = 0
var layout: Dictionary = {}
var w: float = 2000.0            # 월드 폭
var h: float = 720.0
var gy: float = 600.0            # 바닥 높이
var mode: String = "HORIZONTAL"  # 카메라 방식
var view: Vector2 = Vector2(1280.0, 720.0)   # 카메라가 한 번에 보는 월드 크기
var cam_lo: Vector2 = Vector2(640.0, 360.0)  # 카메라 중심이 갈 수 있는 범위
var cam_hi: Vector2 = Vector2(640.0, 360.0)
var anchor: Vector2 = Vector2(640.0, 360.0)  # 시차 이동이 0 인 카메라 자리(시작 화면)
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var act: int = 0

static func make(stage: Node2D, map: Dictionary, world: Vector2, ground_y: float, camera_mode: String) -> RoomCtx:
	var c := RoomCtx.new()
	c.host = stage
	c.rid = GameState.current_route_id
	c.seg = GameState.current_segment
	c.layout = map
	c.w = world.x
	c.h = world.y
	c.gy = ground_y
	c.mode = camera_mode
	c.act = GameState.act_for_stage(GameState.current_stage)
	c.rng.seed = hash(c.rid) + c.seg * 101
	var vp: Vector2 = stage.get_viewport().get_visible_rect().size
	var top: float = -200.0
	var bottom: float = ground_y + 200.0
	match camera_mode:
		"VERTICAL":
			bottom = ground_y + 120.0
		"FIXED":
			var z: float = minf(vp.x / world.x, vp.y / world.y)
			vp /= z
			top = 0.0
			bottom = world.y
		"ARENA_FOLLOW":
			vp /= 0.85
			top = 0.0
			bottom = world.y
	c.view = vp
	c.cam_lo = Vector2(minf(vp.x * 0.5, world.x * 0.5), minf(top + vp.y * 0.5, (top + bottom) * 0.5))
	c.cam_hi = Vector2(maxf(world.x - vp.x * 0.5, world.x * 0.5), maxf(bottom - vp.y * 0.5, (top + bottom) * 0.5))
	var start: Vector2 = map.get("player_start", Vector2.ZERO)
	c.anchor = Vector2(clampf(start.x, c.cam_lo.x, c.cam_hi.x), clampf(start.y, c.cam_lo.y, c.cam_hi.y))
	if camera_mode == "HORIZONTAL":
		c.anchor.y = c.cam_hi.y
	return c

# 시차 층 하나. fog_amt 는 공기 색으로 바래는 정도.
func layer(depth: float, air: Color = Color.BLACK, fog_amt: float = 0.0) -> MeshPainter:
	var p := MeshPainter.new()
	p.depth = depth
	p.anchor = anchor
	p.fog(air, fog_amt)
	return p

# 그 시차에서 화면에 들어올 수 있는 범위. 이만큼만 그리면 된다(가장자리 여유 포함).
func span(depth: float, pad: float = 60.0) -> Rect2:
	var lo: Vector2 = cam_lo - view * 0.5 - (cam_lo - anchor) * depth
	var hi: Vector2 = cam_hi + view * 0.5 - (cam_hi - anchor) * depth
	return Rect2(lo - Vector2(pad, pad), hi - lo + Vector2(pad, pad) * 2.0)

# 시차 층에 그릴 물건을 벽의 구멍(월드 x)과 맞출 때 쓰는 자리. 시작 화면에서 그 구멍 뒤에 놓인다.
func par(depth: float, x: float) -> float:
	return x - (x - anchor.x) * depth

# 벽의 구멍 x0~x1 너머로 보일 수 있는 뒤 층의 가로 범위(x = 왼쪽 끝, y = 너비). 카메라가 갈 수 있는 곳만 센다.
# 구멍이 여럿이면 이 범위끼리 겹치지 않게 구멍 사이를 띄우거나, 겹치는 곳에는 같은 풍경을 그린다.
func behind(depth: float, x0: float, x1: float) -> Vector2:
	var lo: float = clampf(x0 - view.x * 0.5 - 20.0, cam_lo.x, cam_hi.x)
	var hi: float = clampf(x1 + view.x * 0.5 + 20.0, cam_lo.x, cam_hi.x)
	var a: float = x0 - (hi - anchor.x) * depth - 10.0
	var b: float = x1 - (lo - anchor.x) * depth + 10.0
	return Vector2(a, b - a)

func platforms() -> Array:
	return layout.get("platforms", [])
