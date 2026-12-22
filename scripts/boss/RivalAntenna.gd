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
	_light = Fx.canvas(self, _draw_light)

func collapse() -> void:
	if _collapsed:
		return
	_collapsed = true
	_col_t = 0.0
	# 필드가 터지며 걷힌다: 고리 한 번, 꼭대기의 불티와 연기, 바닥으로 쏟아지는 조각.
	var h: float = 110.0 if small else 200.0
	var top: Vector2 = global_position + Vector2(0.0, -h)
	Fx.shockwave(get_parent(), global_position + Vector2(0.0, -h * 0.4), 190.0, Color(0.85, 0.60, 1.0))
	Fx.electric_arc(get_parent(), top, global_position + Vector2(0.0, -16.0), Color(0.86, 0.66, 1.0))
	Fx.spark_shower(get_parent(), top, 1.3, Color(1.0, 0.80, 0.55))
	Fx.smoke_pop(get_parent(), top, 1.1, Color(0.24, 0.22, 0.28))
	Fx.shards(get_parent(), top, Color(0.30, 0.27, 0.38), 1.4, h)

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
	_light.queue_redraw()

var _light: Node2D = null

func _shake() -> float:
	# 피격 흔들림. 마스트가 잠깐 떨린다(연속 감쇠라 점멸이 아니다).
	return sin(_t * 70.0) * 4.0 * (_jolt_t / 0.22) if _jolt_t > 0.0 else 0.0

func _draw() -> void:
	draw_set_transform(Vector2(_shake(), 0.0), 0.0, Vector2.ONE)
	var h: float = 110.0 if small else 200.0
	# 마스트: 두 기둥 사이를 엇댄 격자탑. 무너진 뒤에도 잔해로 남는다. 왼쪽에서 빛을 받는다.
	var lit := Color(0.33, 0.30, 0.42) if not _collapsed else Color(0.18, 0.17, 0.22)
	var mid := Color(0.19, 0.17, 0.25) if not _collapsed else Color(0.12, 0.11, 0.15)
	var dark := Color(0.10, 0.09, 0.14) if not _collapsed else Color(0.07, 0.065, 0.09)
	var n: int = 4 if small else 7
	for i in n:
		var y0: float = -h * float(i) / float(n)
		var y1: float = -h * float(i + 1) / float(n)
		var s: float = 1.0 if i % 2 == 0 else -1.0
		draw_line(Vector2(-8.0 * s, y0), Vector2(8.0 * s, y1), dark, 3.0)
		draw_line(Vector2(8.0 * s, y0), Vector2(-8.0 * s, y1), mid, 2.0)
	draw_rect(Rect2(Vector2(-10.0, -h), Vector2(4.0, h)), lit)
	draw_rect(Rect2(Vector2(6.0, -h), Vector2(4.0, h)), mid)
	for i in 3:
		var ry: float = -h * (0.30 + 0.25 * float(i))
		draw_rect(Rect2(Vector2(-22.0, ry), Vector2(44.0, 6.0)), mid)
		draw_rect(Rect2(Vector2(-22.0, ry), Vector2(44.0, 1.5)), lit)
	# 꼭대기 받침과 바닥 주춧대
	draw_rect(Rect2(Vector2(-13.0, -h - 6.0), Vector2(26.0, 7.0)), mid)
	draw_rect(Rect2(Vector2(-13.0, -h - 6.0), Vector2(26.0, 1.5)), lit)
	draw_rect(Rect2(Vector2(-24.0, -10.0), Vector2(48.0, 10.0)), dark)
	draw_rect(Rect2(Vector2(-24.0, -10.0), Vector2(48.0, 1.5)), lit)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# 빛으로 그리는 몫: 하늘로 뻗는 광선, 도는 접시, 바닥의 필드.
func _draw_light(ci: Node2D) -> void:
	var h: float = 110.0 if small else 200.0
	var pw: float = _power_k()
	var off: float = _shake()
	# 라이벌 광선: 접시에서 하늘로 뻗는다. 켜지는 동안 위로 자라고, 켜진 뒤에는 아주 천천히 숨 쉰다.
	if not _collapsed and pw > 0.0:
		var top: float = -h - 14.0 - 606.0 * pw
		var ba: float = (0.55 + 0.12 * sin(_t * 1.7)) * pw
		Fx.beam(ci, Vector2(off, -h - 14.0), Vector2(off, top), Color(0.72, 0.42, 1.0, ba))
		Fx.shape(ci, FxRecipes.K_GLOW, Vector2(off, -h - 90.0), Vector2(26.0, 150.0), Color(0.72, 0.42, 1.0, 0.35 * pw))
		# 마스트의 리브에 물든 빛과 바닥 필드
		for i in 3:
			ci.draw_line(Vector2(-20.0 + off, -h * (0.30 + 0.25 * float(i)) + 1.0), Vector2(20.0 + off, -h * (0.30 + 0.25 * float(i)) + 1.0), Color(0.80, 0.54, 1.0, 0.55 * pw), 1.5)
		var fa: float = (0.50 + 0.12 * sin(_t * 2.1)) * pw
		Fx.band(ci, Vector2(0.0, -16.0), 36.0, 20.0, Color(0.72, 0.42, 1.0, fa), 32)
		Fx.shape(ci, FxRecipes.K_GLOW, Vector2(0.0, -16.0), Vector2(70.0, 46.0), Color(0.72, 0.42, 1.0, 0.45 * pw))
	# 도는 접시: 대기 중에는 멎어 있고 어둡다. 무너지면 떨어지며 사라진다.
	if _col_t < 1.2:
		var da: float = 1.0 if not _collapsed else maxf(0.0, 1.0 - _col_t / 1.1)
		da *= 0.35 + 0.65 * pw
		var dish := Vector2(off, -h - 12.0 + (_col_t * _col_t * 320.0 if _collapsed else 0.0))
		var r: float = 18.0 if small else 26.0
		Fx.shape(ci, FxRecipes.K_GLOW, dish, Vector2(r * 2.4, r * 1.6), Color(0.72, 0.42, 1.0, 0.70 * da))
		ci.draw_set_transform(dish, _spin, Vector2(1.0, 0.45))
		ci.draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, Color(0.74, 0.45, 1.0, 0.95 * da), 3.0, true)
		ci.draw_arc(Vector2.ZERO, r * 0.58, 0.0, TAU, 20, Color(0.90, 0.72, 1.0, 0.80 * da), 2.0, true)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		Fx.shape(ci, FxRecipes.K_CORE, dish, Vector2(5.0, 5.0), Color(0.88, 0.68, 1.0, da))
