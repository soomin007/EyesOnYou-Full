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
var _light: Node2D = null

func _ready() -> void:
	z_index = -1   # 재머 장치(적, z 0)와 요원보다 뒤에 선다
	_light = Fx.canvas(self, _draw_light)   # 탑보다 먼저 붙여서 빛이 탑 뒤에 깔리게 한다
	RivalAntennaRig.new().mount(self, "rival_antenna")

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
	_light.queue_redraw()

# 맞은 순간 탑과 함께 광선도 잠깐 떨린다(연속 감쇠라 점멸이 아니다).
func _shake() -> float:
	return sin(_t * 70.0) * 4.0 * (_jolt_t / 0.22) if _jolt_t > 0.0 else 0.0

# 탑과 접시와 가장자리를 도는 등은 RivalAntennaRig 가 그린다. 여기서는 하늘로 뻗는 광선과 받침 둘레의 필드만 그린다.
func _draw_light(ci: Node2D) -> void:
	var pw: float = _power_k()
	if _collapsed or pw <= 0.0:
		return
	var h: float = 110.0 if small else 200.0
	var off: float = _shake()
	# 접시에서 하늘로 뻗는 광선. 켜지는 동안 위로 자라고, 켜진 뒤에는 아주 천천히 숨 쉰다.
	var top: float = -h - 14.0 - 606.0 * pw
	var ba: float = (0.55 + 0.12 * sin(_t * 1.7)) * pw
	Fx.beam(ci, Vector2(off, -h - 14.0), Vector2(off, top), Color(0.72, 0.42, 1.0, ba))
	Fx.shape(ci, FxRecipes.K_GLOW, Vector2(off, -h - 90.0), Vector2(26.0, 150.0), Color(0.72, 0.42, 1.0, 0.35 * pw))
	# 받침 둘레의 필드. 방출부(교란 장치)를 감싸고 천천히 숨 쉰다.
	var fa: float = (0.50 + 0.12 * sin(_t * 2.1)) * pw
	Fx.band(ci, Vector2(0.0, -26.0), 40.0, 22.0, Color(0.72, 0.42, 1.0, fa), 36)
	Fx.shape(ci, FxRecipes.K_GLOW, Vector2(0.0, -22.0), Vector2(76.0, 50.0), Color(0.72, 0.42, 1.0, 0.45 * pw))
