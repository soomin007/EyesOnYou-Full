class_name HeartRow
extends Control

# 체력 하트 줄. 채움, 빈 칸, 잠긴 칸을 같은 윤곽과 크기로 그린다.
# 잠금 컷씬의 큰 하트도 같은 클래스를 draw_scale 만 키워 쓴다(화면의 하트와 같은 물건으로 보이게).
# 경로 지도와 일시정지 화면도 쓰므로 StageHud 에서 떼어 두었다. 거기 두면 그 화면들이 스테이지의 스크립트를 모두 읽는다.

const LOCK_COL: Color = Color(0.72, 0.42, 1.0)
const FULL_COL: Color = UiKit.TEXT
const EMPTY_COL: Color = Color(0.60, 0.64, 0.70, 0.75)
const BASE_STEP: float = 34.0
const BASE_SCALE: float = 0.92
const LOSS_SEC: float = 0.35       # 잃은 칸의 붉은빛이 가시는 시간
const ROOMY: int = 7               # 이보다 많으면 줄의 폭은 그대로 두고 하트를 작게 그린다. 가운데의 자막과 겹치지 않는 폭이다

var hp: int = 0
var max_hp: int = 0
var locks: int = 0
var extra: int = 0              # max_hp 가운데 쓰러져서 더 받은 하트. 오른쪽부터 이만큼에 더하기 표시를 넣는다
var draw_scale: float = BASE_SCALE
var pulse_locks: bool = false   # 잠금 컷씬, 잠긴 하트가 맥동해 새로 뺏긴 칸을 가리킨다
var _pulse_t: float = 0.0
var _loss_t: float = 0.0
var _loss_from: int = 0

func set_state(p_hp: int, p_max: int, p_locks: int, p_extra: int = 0) -> void:
	var was: int = hp
	if maxi(0, p_hp) == hp and maxi(0, p_max) == max_hp and maxi(0, p_locks) == locks and p_extra == extra and custom_minimum_size.y > 0.0:
		return
	extra = p_extra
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

func _draw() -> void:
	var k: float = _fit()
	var big: float = BASE_SCALE * k
	var step: float = BASE_STEP * k
	var cy: float = size.y * 0.5
	# 마지막 한 칸은 붉게 바뀐 채 가만히 있는다. 깜빡이지 않는다.
	var full: Color = FULL_COL if hp > 1 or max_hp <= 1 or pulse_locks else UiKit.HURT
	for i in max_hp + locks:
		var c := Vector2(step * (float(i) + 0.5), cy)
		var pts := heart_points(c, big)
		if i < max_hp:
			if i < hp:
				draw_colored_polygon(pts, full)
				draw_polyline(pts, full, 2.25, true)
				_plus(i, c, k, UiKit.INK)
				continue
			if i < _loss_from and _loss_t > 0.0:
				draw_colored_polygon(pts, Color(UiKit.HURT, _loss_t / LOSS_SEC))
			draw_polyline(heart_points(c, big * 0.94), EMPTY_COL, 1.8 * k + 1.25, true)
			_plus(i, c, k, EMPTY_COL)
			continue
		# 잠긴 하트, 같은 윤곽에 보라 선과 자물쇠
		var lock_col: Color = LOCK_COL
		if pulse_locks:
			lock_col.a = 0.62 + 0.38 * (0.5 + 0.5 * sin(_pulse_t * 5.2))
		draw_polyline(heart_points(c, big * 0.94), lock_col, 1.8 * k + 1.25, true)
		var lc := c + Vector2(0.0, 1.0 * k)
		var bright := Color(0.88, 0.76, 1.0, lock_col.a)
		var bow := PackedVector2Array([lc + Vector2(-3.4, -2.0) * k])
		for q in 11:
			bow.append(lc + Vector2(0.0, -4.4) * k + Vector2.from_angle(PI + PI * float(q) / 10.0) * 3.4 * k)
		bow.append(lc + Vector2(3.4, -2.0) * k)
		draw_polyline(bow, bright, 1.9 * k + 1.25, true)
		draw_rect(Rect2(lc + Vector2(-5.4, -2.6) * k, Vector2(10.8, 8.0) * k), bright, true)

# 쓰러져서 더 받은 하트의 더하기 표시. 채운 하트에는 어둡게 파내고, 빈 하트에는 윤곽과 같은 색으로 얹는다.
func _plus(i: int, c: Vector2, k: float, col: Color) -> void:
	if i < max_hp - extra:
		return
	var at: Vector2 = c + Vector2(0.0, 0.6 * k)
	draw_rect(Rect2(at - Vector2(6.0, 1.5) * k, Vector2(12.0, 3.0) * k), col)
	draw_rect(Rect2(at - Vector2(1.5, 6.0) * k, Vector2(3.0, 4.5) * k), col)
	draw_rect(Rect2(at + Vector2(-1.5, 1.5) * k, Vector2(3.0, 4.5) * k), col)
