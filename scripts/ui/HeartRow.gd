class_name HeartRow
extends Control

# 체력 하트 줄. 채움, 빈 칸, 잠긴 칸을 같은 윤곽과 크기로 그린다.
# 잠금 컷씬의 큰 하트도 같은 클래스를 draw_scale 만 키워 쓴다(화면의 하트와 같은 물건으로 보이게).
# 경로 지도와 일시정지 화면도 쓰므로 StageHud 에서 떼어 두었다. 거기 두면 그 화면들이 스테이지의 스크립트를 모두 읽는다.
#
# 규칙이 크게 다른 두 난이도는 하트의 모양부터 다르다(2027-01-01 사용자 제안). Minecraft 의 하드코어 세계가 하트를 다르게 그리고
# Hollow Knight 의 강철 영혼 모드가 영혼 그릇의 테두리를 다르게 그리듯이, 지금 어떤 규칙으로 하는지가 늘 보이는 자리에서 보인다.
#   견습 요원  연두색 하트를 테가 감싼다. 맞아도 줄지 않고, 맞는 순간 테가 번쩍인다
#   전설 요원  쇠를 깎은 하트. 한 번 쓰러지면 끝이다

const LOCK_COL: Color = Color(0.72, 0.42, 1.0)
const FULL_COL: Color = UiKit.TEXT
const EMPTY_COL: Color = Color(0.60, 0.64, 0.70, 0.75)
const BASE_STEP: float = 34.0
const BASE_SCALE: float = 0.92
const LOSS_SEC: float = 0.35       # 잃은 칸의 붉은빛이 가시는 시간
const SAFE_COL: Color = Color(0.66, 0.93, 0.44)      # 견습 요원의 하트. 경험치의 초록보다 노란 쪽이다
const SAFE_IN: float = 0.62        # 테 속의 하트의 크기
const STEEL: Color = Color(0.90, 0.945, 1.0)         # 쇠 하트의 가장 밝은 면
# 쇠 하트의 바깥 꼭짓점과, 가운데의 평평한 면이 그보다 작은 정도. 둘 사이의 비스듬한 면마다 밝기가 다르다
const CUT: Array[Vector2] = [Vector2(0.0, -6.2), Vector2(4.8, -11.6), Vector2(11.0, -11.6), Vector2(15.8, -6.4), Vector2(15.8, -1.0), Vector2(0.0, 13.2),
	Vector2(-15.8, -1.0), Vector2(-15.8, -6.4), Vector2(-11.0, -11.6), Vector2(-4.8, -11.6)]
const TABLE: float = 0.54
const ROOMY: int = 7               # 이보다 많으면 줄의 폭은 그대로 두고 하트를 작게 그린다. 가운데의 자막과 겹치지 않는 폭이다

var hp: int = 0
var max_hp: int = 0
var locks: int = 0
var draw_scale: float = BASE_SCALE
var pulse_locks: bool = false   # 잠금 컷씬, 잠긴 하트가 맥동해 새로 뺏긴 칸을 가리킨다
var _pulse_t: float = 0.0
var _loss_t: float = 0.0
var _loss_from: int = 0
var _hits: int = GameState.hits_taken      # 지금까지 맞은 횟수. 견습 요원은 체력이 그대로라 이것으로 맞은 순간을 안다
var _guard_t: float = 0.0          # 테가 번쩍이고 남은 시간

func set_state(p_hp: int, p_max: int, p_locks: int) -> void:
	var was: int = hp
	if maxi(0, p_hp) == hp and maxi(0, p_max) == max_hp and maxi(0, p_locks) == locks and custom_minimum_size.y > 0.0:
		return
	hp = maxi(0, p_hp)
	max_hp = maxi(0, p_max)
	locks = maxi(0, p_locks)
	if hp < was and custom_minimum_size.y > 0.0:
		_loss_from = was
		_loss_t = LOSS_SEC
	custom_minimum_size = Vector2(BASE_STEP * _fit() * float(max_hp + locks), 28.0 * draw_scale / BASE_SCALE)
	queue_redraw()

# 하트 하나를 기본 크기의 몇 배로 그리는가.
func _fit() -> float:
	return draw_scale / BASE_SCALE * minf(1.0, float(ROOMY) / float(maxi(1, max_hp + locks)))

func _process(delta: float) -> void:
	if _hits != GameState.hits_taken:
		_hits = GameState.hits_taken
		_guard_t = LOSS_SEC
	if _guard_t > 0.0 and GameState.level == Difficulty.STORY:
		_guard_t = maxf(0.0, _guard_t - delta)
		queue_redraw()
	if pulse_locks:
		_pulse_t += delta
		queue_redraw()
	elif _loss_t > 0.0:
		_loss_t = maxf(0.0, _loss_t - delta)
		queue_redraw()

static func heart_points(c: Vector2, s: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 41:
		var t: float = TAU * float(k) / 40.0
		var hx: float = 16.0 * pow(sin(t), 3.0)
		var hy: float = -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		# 수학 하트 곡선은 아래 꼬리(+17)가 로브(-11)의 1.5배로 길고 뾰족하다, 아래쪽만
		# tanh 소프트 클램프로 압축해 짧고 둥근 게임 하트로(갤러리 지적 2026-08-25).
		if hy > 0.0:
			hy = 11.5 * tanh(hy / 11.5)
		pts.append(c + Vector2(hx, hy) * s)
	return pts

# 지금 난이도의 하트의 바깥 윤곽. 빈 칸과 잠긴 칸이 이것을 두른다.
static func outline(c: Vector2, s: float) -> PackedVector2Array:
	if GameState.level != Difficulty.LEGEND:
		return heart_points(c, s)
	var pts := PackedVector2Array()
	for p in CUT:
		pts.append(c + p * s)
	pts.append(pts[0])
	return pts

# 채운 하트 하나. hue 는 보통 난이도의 색이고(마지막 한 칸은 붉다), lit 은 켜진 정도, guard 는 견습 요원의 테가 번쩍이는 정도다.
static func fill(ci: CanvasItem, c: Vector2, s: float, hue: Color, lit: float = 1.0, guard: float = 0.0) -> void:
	match GameState.level:
		Difficulty.STORY:
			var heart: PackedVector2Array = heart_points(c, s * SAFE_IN)
			var col := Color(SAFE_COL, lit)
			ci.draw_colored_polygon(heart, col)
			ci.draw_polyline(heart, col, 2.0, true)
			ci.draw_polyline(heart_points(c, s * (0.97 + 0.10 * guard)), col.lerp(Color(1.0, 1.0, 1.0, lit), guard), (1.5 + 1.3 * guard) * s + 0.9, true)
		Difficulty.LEGEND:
			var hot: bool = hue.g < 0.8                 # 마지막 한 칸
			var steel: Color = (hue if hot else STEEL) * Color(1.0, 1.0, 1.0, lit)
			var out: PackedVector2Array = outline(c, s)
			var flat := PackedVector2Array()
			for p in CUT:
				flat.append(c + (p * TABLE + Vector2(0.0, -0.8)) * s)
			for i in CUT.size():
				var j: int = (i + 1) % CUT.size()
				var way: Vector2 = (CUT[j] - CUT[i]).orthogonal().normalized()       # 이 면이 기울어진 쪽
				var tone: float = 0.66 + 0.34 * way.dot(Vector2(-0.55, -0.835))
				ci.draw_colored_polygon(PackedVector2Array([out[i], out[j], flat[j], flat[i]]), Color(steel.r * tone, steel.g * tone, steel.b * tone, steel.a))
			ci.draw_colored_polygon(flat, Color(steel.r * 0.80, steel.g * 0.80, steel.b * 0.80, steel.a))
			ci.draw_polyline(out, Color(steel.r * 0.72, steel.g * 0.72, steel.b * 0.72, steel.a), 1.0 + 0.5 * s, true)
		_:
			var pts: PackedVector2Array = heart_points(c, s)
			ci.draw_colored_polygon(pts, Color(hue, hue.a * lit))
			ci.draw_polyline(pts, Color(hue, hue.a * lit), 2.25, true)

func _draw() -> void:
	var k: float = _fit()
	var big: float = BASE_SCALE * k
	var step: float = BASE_STEP * k
	var cy: float = size.y * 0.5
	# 마지막 한 칸은 붉게 바뀐 채 가만히 있는다. 깜빡이지 않는다.
	var full: Color = FULL_COL if hp > 1 or max_hp <= 1 or pulse_locks else UiKit.HURT
	for i in max_hp + locks:
		var c := Vector2(step * (float(i) + 0.5), cy)
		if i < max_hp:
			if i < hp:
				fill(self, c, big, full, 1.0, _guard_t / LOSS_SEC)
				continue
			if i < _loss_from and _loss_t > 0.0:
				draw_colored_polygon(outline(c, big).slice(0, -1), Color(UiKit.HURT, _loss_t / LOSS_SEC))
			draw_polyline(outline(c, big * 0.94), EMPTY_COL, 1.8 * k + 1.25, true)
			continue
		# 잠긴 하트, 같은 윤곽에 보라 선과 자물쇠
		var lock_col: Color = LOCK_COL
		if pulse_locks:
			lock_col.a = 0.62 + 0.38 * (0.5 + 0.5 * sin(_pulse_t * 5.2))
		draw_polyline(outline(c, big * 0.94), lock_col, 1.8 * k + 1.25, true)
		var lc := c + Vector2(0.0, 1.0 * k)
		var bright := Color(0.88, 0.76, 1.0, lock_col.a)
		var bow := PackedVector2Array([lc + Vector2(-3.4, -2.0) * k])
		for q in 11:
			bow.append(lc + Vector2(0.0, -4.4) * k + Vector2.from_angle(PI + PI * float(q) / 10.0) * 3.4 * k)
		bow.append(lc + Vector2(3.4, -2.0) * k)
		draw_polyline(bow, bright, 1.9 * k + 1.25, true)
		draw_rect(Rect2(lc + Vector2(-5.4, -2.6) * k, Vector2(10.8, 8.0) * k), bright, true)
