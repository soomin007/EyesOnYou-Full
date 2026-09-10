class_name RivalAntenna
extends Node2D
# 원래 Stage.gd 내부 클래스(_RivalAntenna) · 2026-09-11 분리.
# 관측 안테나(final_boss_rework §2.2) · P1 목표물의 격 상향: 44px 재머 장치 → ~200px 타워.
# 재머(enemy type 5)는 로직 코어(피격 대상·재밍 그늘)로 남고, 이 노드는 그 자리의 타워 비주얼
# + 붕괴 연출(접시 낙하 + 필드 파문 + 빔 소멸). small = P2 중계 안테나(소형 변형).

var small: bool = false
# 가동 상태(2026-09-10 순차 가동) · false = 대기(빔 없음 · 접시 정지 · 마스트 어둡게). power_on()으로
# 1.2s에 걸쳐 켜진다(빔이 자라고 접시가 돌기 시작 · "지휘가 넘어왔다"가 그림으로 읽히게).
var powered: bool = true
var _boot_t: float = 1.0
var _spin: float = 0.0
var _t: float = 0.0
var _collapsed: bool = false
var _col_t: float = 0.0
var _jolt_t: float = 0.0   # 피격 흔들림(타격감 · 사용자 2026-08-17 "맞는지 모르겠다")

func _ready() -> void:
	z_index = 1   # 재머 장치(적, z 2+)보다 뒤 · 배경 구조물

func collapse() -> void:
	if _collapsed:
		return
	_collapsed = true
	_col_t = 0.0

func power_on() -> void:
	if powered:
		return
	powered = true
	_boot_t = 0.0

func jolt() -> void:
	_jolt_t = 0.22

func _power_k() -> float:
	return (_boot_t if powered else 0.0)

func _process(delta: float) -> void:
	_t += delta
	_jolt_t = maxf(0.0, _jolt_t - delta)
	if powered and _boot_t < 1.0:
		_boot_t = minf(1.0, _boot_t + delta / 1.2)
	if _collapsed:
		_col_t += delta
		_spin += delta * 0.3 + delta * 4.0
	else:
		_spin += delta * 2.2 * _power_k()
	queue_redraw()

func _draw() -> void:
	# 피격 흔들림 · 마스트가 잠깐 떨린다(연속 감쇠 · 점멸 아님).
	if _jolt_t > 0.0:
		draw_set_transform(Vector2(sin(_t * 70.0) * 4.0 * (_jolt_t / 0.22), 0.0), 0.0, Vector2.ONE)
	var h: float = 110.0 if small else 200.0
	var pw: float = _power_k()
	var alive: float = 1.0 if not _collapsed else maxf(0.0, 1.0 - _col_t / 0.9)
	# 마스트 + 리브 · 붕괴 후에도 잔해로 남는다(전장의 흔적). 대기 중엔 윤곽이 어둡다.
	var mast := Color(0.15, 0.12, 0.20) if not _collapsed else Color(0.10, 0.09, 0.13)
	draw_rect(Rect2(Vector2(-7.0, -h), Vector2(14.0, h)), mast)
	draw_rect(Rect2(Vector2(-7.0, -h), Vector2(14.0, h)), Color(0.45, 0.32, 0.62, 0.20 + 0.50 * alive * (0.3 + 0.7 * pw)), false, 2.0)
	for i in 3:
		var ry: float = -h * (0.30 + 0.25 * float(i))
		draw_rect(Rect2(Vector2(-20.0, ry), Vector2(40.0, 5.0)), mast.lightened(0.06))
	# 라이벌 광선 · 접시에서 하늘로 뻗는 바이올렛 빔(가동 중에만, 완만 맥동 · 켜지는 동안 위로 자란다).
	if not _collapsed and pw > 0.0:
		var ba: float = (0.22 + 0.08 * sin(_t * 1.7)) * pw
		var top: float = -h - 14.0 - 606.0 * pw
		draw_line(Vector2(0.0, -h - 14.0), Vector2(0.0, top), Color(0.72, 0.42, 1.0, ba), 5.0)
		draw_line(Vector2(0.0, -h - 14.0), Vector2(0.0, top), Color(0.90, 0.72, 1.0, ba + 0.10 * pw), 2.0)
	# 회전 접시(상단) · 대기 중엔 멎어 있고 어둡다 · 붕괴 시 낙하하며 사라진다.
	if _col_t < 1.2:
		var dish_y: float = -h - 12.0 + (_col_t * _col_t * 320.0 if _collapsed else 0.0)
		var da: float = 1.0 if not _collapsed else maxf(0.0, 1.0 - _col_t / 1.1)
		da *= 0.35 + 0.65 * pw
		draw_set_transform(Vector2(0.0, dish_y), _spin, Vector2(1.0, 0.45))
		draw_arc(Vector2.ZERO, 26.0 if not small else 18.0, 0.0, TAU, 24, Color(0.72, 0.42, 1.0, 0.85 * da), 3.0, true)
		draw_arc(Vector2.ZERO, 15.0 if not small else 10.0, 0.0, TAU, 18, Color(0.88, 0.70, 1.0, 0.6 * da), 2.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 기부 필드 링 · 방출부(재머 장치) 주변 완만 맥동(가동 중에만).
	if not _collapsed and pw > 0.0:
		var fa: float = (0.30 + 0.12 * sin(_t * 2.1)) * pw
		draw_arc(Vector2(0.0, -16.0), 36.0, 0.0, TAU, 28, Color(0.72, 0.42, 1.0, fa), 2.0, true)
	# 붕괴 파문 · 필드가 터지며 걷힌다.
	if _collapsed and _col_t < 0.8:
		var k: float = _col_t / 0.8
		draw_arc(Vector2(0.0, -h * 0.4), 40.0 + 150.0 * k, 0.0, TAU, 36, Color(0.85, 0.60, 1.0, 0.55 * (1.0 - k)), 3.0, true)
