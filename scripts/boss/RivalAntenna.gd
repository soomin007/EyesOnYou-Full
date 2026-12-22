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
var _jolt_t: float = 0.0   # 피격 흔들림(타격감, 사용자 2026-08-17 "맞는지 모르겠다")
var _seated: bool = false

func _ready() -> void:
	z_index = -1   # 재머 장치(적, z 0)와 요원보다 뒤에 선다
	RivalAntennaRig.new().mount(self, "rival_antenna")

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

# 발판 두께는 자리마다 달라서, 세워 둔 높이 그대로면 다리가 발판에 묻힌다. 바닥을 한 번 찾아 그 위에 세운다.
func _seat() -> void:
	_seated = true
	var ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(0.0, -28.0), global_position + Vector2(0.0, 24.0), 1)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		var ground_at: Vector2 = hit["position"]
		global_position.y = ground_at.y
		reset_physics_interpolation()

func _process(delta: float) -> void:
	_t += delta
	if not _seated and _t > 0.05:
		_seat()
	_jolt_t = maxf(0.0, _jolt_t - delta)
	if powered and _boot_t < 1.0:
		_boot_t = minf(1.0, _boot_t + delta / 1.2)
	if _collapsed:
		_col_t += delta
		_spin += delta * 0.3 + delta * 4.0
	else:
		_spin += delta * 2.2 * _power_k()
	queue_redraw()

# 탑과 접시는 RivalAntennaRig 가 그린다. 여기서는 하늘로 뻗는 빛과 파문만 그린다.
func _draw() -> void:
	var h: float = 110.0 if small else 200.0
	var pw: float = _power_k()
	# 접시에서 하늘로 뻗는 보라 빛기둥. 켜져 있을 때만 있고, 켜지는 동안 위로 자란다. 위로 갈수록, 옆으로 갈수록 풀린다.
	if not _collapsed and pw > 0.0:
		var ba: float = (0.34 + 0.08 * sin(_t * 1.7)) * pw
		var y0: float = -h - 14.0
		var y1: float = y0 - 606.0 * pw
		var none := Color(0.72, 0.42, 1.0, 0.0)
		for w in [[15.0, 0.42], [4.0, 1.0]]:
			var one: Array = w
			var half: float = float(one[0])
			var col := Color(0.72, 0.42, 1.0, ba * float(one[1])) if half > 8.0 else Color(0.90, 0.74, 1.0, ba * float(one[1]))
			for s in [-1.0, 1.0]:
				var d: float = float(s)
				draw_polygon(PackedVector2Array([Vector2(0.0, y0), Vector2(half * d, y0), Vector2(half * 1.5 * d, y1), Vector2(0.0, y1)]),
						PackedColorArray([col, none, none, none]))
	# 받침 둘레의 파문. 방출부(교란 장치) 주변에서 천천히 숨 쉰다(켜져 있을 때만).
	if not _collapsed and pw > 0.0:
		var fa: float = (0.26 + 0.10 * sin(_t * 2.1)) * pw
		draw_arc(Vector2(0.0, -26.0), 40.0, 0.0, TAU, 40, Color(0.72, 0.42, 1.0, fa * 0.35), 5.0, true)
		draw_arc(Vector2(0.0, -26.0), 40.0, 0.0, TAU, 40, Color(0.80, 0.56, 1.0, fa), 1.5, true)
	# 무너질 때 퍼지는 파문
	if _collapsed and _col_t < 0.8:
		var k: float = _col_t / 0.8
		draw_arc(Vector2(0.0, -h * 0.4), 40.0 + 150.0 * k, 0.0, TAU, 48, Color(0.85, 0.60, 1.0, 0.20 * (1.0 - k)), 9.0, true)
		draw_arc(Vector2(0.0, -h * 0.4), 40.0 + 150.0 * k, 0.0, TAU, 48, Color(0.90, 0.70, 1.0, 0.55 * (1.0 - k)), 2.0, true)
