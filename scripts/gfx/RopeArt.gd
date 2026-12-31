class_name RopeArt
extends RefCounted

# 꼬인 쇠줄과 그 끝의 고리. 천장에서 사람이 타고 내려오는 줄(CutWire)과 높은 발판에 거는 줄(EnemyWire)이 함께 쓴다.
# 두 줄 모두 매 프레임 자리가 바뀌고 한 번에 여럿이 나오므로 메시를 짓지 않는다. 작은 무늬 하나를 줄을 따라 되풀이해 그린다.
# 예전에는 어두운 선 위에 밝은 선 하나를 겹쳐 그었다. 크게 보면 줄이 아니라 자로 그은 선으로 보였다(2026-12-31 사용자 지적).
# 무늬는 처음 쓸 때 한 번 계산해서 만든다. 방에 배전함의 판이 없어도 쓸 수 있어야 해서 구운 그림에 넣지 않았다.

const HALF: float = 1.7                  # 줄의 반 굵기
const LONG: float = 15.0                 # 무늬가 되풀이되는 길이
const DOTS: int = 5                      # 무늬의 1px 에 담는 점의 수. 크게 보는 화면(2.6배)에서도 번지지 않는다
const STRANDS: int = 3
const RING := Vector2(9.0, 9.0)          # 고리 그림의 크기
const SUN := Vector3(-0.42, -0.74, 0.52)      # 빛이 오는 쪽. 방의 등은 거의 위에 있다

static var _rope: ImageTexture = null
static var _claw: ImageTexture = null
static var _snap: ImageTexture = null

# 이 노드에 줄을 그릴 준비를 한다. 무늬가 줄을 따라 되풀이되어야 한다.
static func prepare(ci: CanvasItem) -> void:
	ci.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	ci.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

# 점들을 잇는 줄. from 은 무늬가 시작하는 자리(px)다. 감기는 줄은 이것을 늘려 무늬도 함께 흐르게 한다.
static func line(ci: CanvasItem, pts: PackedVector2Array, from: float = 0.0) -> void:
	if _rope == null:
		_rope = _weave()
	for i in range(1, pts.size()):
		var way: Vector2 = pts[i] - pts[i - 1]
		var long: float = way.length()
		if long < 0.05:
			continue
		var turn: float = way.angle()
		var on: float = 0.25 if i > 1 else 0.0                       # 굽은 줄의 이음매에 틈이 서지 않게 조금 겹친다
		ci.draw_set_transform(pts[i - 1], turn)
		ci.draw_texture_rect_region(_rope, Rect2(-on, -HALF, long + on, HALF * 2.0),
			Rect2((from - on) * float(DOTS), 0.0, (long + on) * float(DOTS), HALF * 2.0 * float(DOTS)))
		from += long
	ci.draw_set_transform(Vector2.ZERO)

# 발판에 거는 갈고리. at 은 갈고리의 뿌리이고 way 는 나아가는 쪽이다.
static func claw(ci: CanvasItem, at: Vector2, way: Vector2) -> void:
	if _claw == null:
		_claw = _forge(_claw_far)
	_put(ci, _claw, at, way)

# 줄 끝에 달린 쇠고리. 사람의 벨트에 걸린다.
static func snap(ci: CanvasItem, at: Vector2, way: Vector2) -> void:
	if _snap == null:
		_snap = _forge(_snap_far)
	_put(ci, _snap, at, way)

static func _put(ci: CanvasItem, tex: ImageTexture, at: Vector2, way: Vector2) -> void:
	ci.draw_set_transform(at, way.angle())
	ci.draw_texture_rect(tex, Rect2(-2.0, -RING.y * 0.5, RING.x, RING.y), false)
	ci.draw_set_transform(Vector2.ZERO)

# 세 가닥을 꼰 무늬. 둥근 줄의 겉을 비스듬히 감고 도는 가닥마다 제 배와 골이 있다.
static func _weave() -> ImageTexture:
	var w: int = int(LONG) * DOTS
	var h: int = int(HALF * 2.0 * float(DOTS))
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var v: float = (float(y) + 0.5) / float(h) * 2.0 - 1.0
		var arc: float = asin(clampf(v, -1.0, 1.0))
		for x in w:
			var u: float = (float(x) + 0.5) / float(w)
			var turn: float = fposmod(u * float(STRANDS) + arc / TAU * float(STRANDS), 1.0) * 2.0 - 1.0      # 가닥 하나 속의 자리(-1~1)
			var bump: float = sqrt(maxf(0.0, 1.0 - turn * turn))
			var n := Vector3(turn * 0.62, sin(arc) + turn * 0.30, cos(arc) * 0.9 + 0.1).normalized()
			im.set_pixel(x, y, _steel(n, 0.30 + 0.70 * bump, smoothstep(1.0, 0.72, absf(v))))
	return ImageTexture.create_from_image(im)

# 고리의 모양(가장자리까지의 거리)을 받아, 둥근 쇠를 구부린 것처럼 칠한다.
static func _forge(far: Callable) -> ImageTexture:
	var many: int = DOTS + 1
	var w: int = int(RING.x) * many
	var h: int = int(RING.y) * many
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var p := Vector2(float(x) + 0.5, float(y) + 0.5) / float(many) - Vector2(2.0, RING.y * 0.5)
			var d: float = far.call(p)
			if d > 0.2:
				im.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
				continue
			var e: float = 0.12
			var lean := Vector2(far.call(p + Vector2(e, 0.0)) - far.call(p - Vector2(e, 0.0)), far.call(p + Vector2(0.0, e)) - far.call(p - Vector2(0.0, e))) / (2.0 * e)
			var k: float = clampf(1.0 + d / 0.75, 0.0, 1.0)              # 가장자리 1, 가운데 0
			var n := Vector3(lean.x * k, lean.y * k, sqrt(maxf(0.05, 1.0 - k * k))).normalized()
			im.set_pixel(x, y, _steel(n, 1.0 - 0.45 * k * k, smoothstep(0.2, -0.05, d)))
	return ImageTexture.create_from_image(im)

# 닳은 쇠의 색. 방의 빛을 받지 않으므로 어두운 방에서도 밝은 방에서도 튀지 않을 만큼 눌러 둔다.
static func _steel(n: Vector3, open: float, alpha: float) -> Color:
	var lit: float = maxf(n.dot(SUN.normalized()), 0.0)
	var c: float = (0.045 + 0.40 * lit + 0.75 * pow(lit, 14.0)) * open
	return Color(c * 0.96, c * 0.99, c * 1.05, clampf(alpha, 0.0, 1.0))

static func _rod(p: Vector2, a: Vector2, b: Vector2, r: float) -> float:
	var u: float = clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
	return p.distance_to(a.lerp(b, u)) - r

# 갈고리. 짧은 자루에서 발톱 셋이 앞으로 나갔다가 뒤로 굽는다. 가운데 발톱은 정면을 보고 있어 짧다.
static func _claw_far(p: Vector2) -> float:
	var d: float = minf(_rod(p, Vector2(-1.6, 0.0), Vector2(3.0, 0.0), 0.85), p.distance_to(Vector2(3.0, 0.0)) - 1.25)
	for s: float in [-1.0, 1.0]:
		d = minf(d, _rod(p, Vector2(3.0, 0.0), Vector2(5.0, 2.3 * s), 0.62))
		d = minf(d, _rod(p, Vector2(5.0, 2.3 * s), Vector2(3.6, 3.9 * s), 0.50))
	return minf(d, _rod(p, Vector2(3.0, 0.0), Vector2(5.6, 0.0), 0.60))

# 쇠고리. 줄을 문 짧은 통 아래에 둥근 고리가 달려 있고 한쪽은 여닫는 문이다.
static func _snap_far(p: Vector2) -> float:
	var ring: float = absf(((p - Vector2(4.1, 0.0)) * Vector2(0.86, 1.0)).length() - 2.0) - 0.62
	return minf(ring, _rod(p, Vector2(-1.4, 0.0), Vector2(1.4, 0.0), 1.15))
