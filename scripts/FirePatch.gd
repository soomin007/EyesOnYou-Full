class_name FirePatch
extends Node2D

# SENTINEL 보스 폭탄의 잔류 불(sentinel_v2_spec §9.5(e) · 2026-09-11). 폭탄이 발판/지면에 착탄한 자리에
# 폭 150 · 높이 36의 불 띠가 2.2s 남아 "서 있던 자리"를 못 쓰게 한다(잔류 2.2s > 대시 0.18s).
# 수동 _check_hit 노드 · 콜리전 없음 · 플레이어만 맞는다(적 무피해). clear_protect·invuln 게이트는
# Player.take_hit이 처리. 상수는 BossSentinel.FIRE_* 와 같은 값이어야 한다(하니스 geometry_eq 대조).
# 동시 존재 상한(2차 리워크 후속): 전체 MAX_TOTAL · 같은 발판 MAX_SAME_SURFACE · 초과분은 남은 수명이 짧은 것부터
# 즉시 소멸(_enforce_cap · 트리 진입 시). 한 쌍 = 불 2라 "새 쌍이 옛 쌍을 밀어내는" 규칙 · 약한 빌드가 P1에 오래 머물 때
# 불이 쌓여 설 자리가 없어지는 것을 막고 17픽 밀도(쌍 + 2.2s)는 그대로 둔다.

const W: float = 150.0
const H: float = 36.0
const DURATION: float = 2.2
const TICK: float = 0.5
const DAMAGE: int = 1
const MAX_TOTAL: int = 4            # = BossSentinel.FIRE_MAX_TOTAL
const MAX_SAME_SURFACE: int = 2     # = BossSentinel.FIRE_MAX_SAME_SURFACE
const SAME_SURFACE_DY: float = 8.0  # 같은 발판 판정 · 표면 높이 차
const SAME_SURFACE_DX: float = 400.0  # 같은 발판 판정 · 중심 거리(데크 2단 폭 320 · 연결 플레이트 (700)/(1500)는 별개)

var width: float = W
var surface_y: float = 0.0
var life: float = DURATION
var _tick_t: float = 0.0
var _seed: float = 0.0

func setup(pos: Vector2, w: float = W) -> void:
	global_position = pos
	surface_y = pos.y
	width = w
	life = DURATION
	_tick_t = 0.0
	_seed = randf() * 10.0
	z_index = 3
	add_to_group("fire_patch")

func _ready() -> void:
	material = Fx.material()
	_enforce_cap()

# 상한 적용 · 자신을 뺀 기존 불 중 같은 발판 것부터 MAX_SAME_SURFACE-1개만 남기고, 이어 전체를 MAX_TOTAL-1개만 남긴다.
# 소멸 순서는 남은 수명이 짧은 것부터(가장 오래된 것).
func _enforce_cap() -> void:
	var others: Array = []
	var same: Array = []
	for n in get_tree().get_nodes_in_group("fire_patch"):
		if n == self or not (n is FirePatch) or (n as Node).is_queued_for_deletion():
			continue
		var fp: FirePatch = n as FirePatch
		others.append(fp)
		if absf(fp.surface_y - surface_y) <= SAME_SURFACE_DY \
				and absf(fp.global_position.x - global_position.x) <= SAME_SURFACE_DX:
			same.append(fp)
	_evict_oldest(same, MAX_SAME_SURFACE - 1)
	_evict_oldest(others, MAX_TOTAL - 1)

func _evict_oldest(list: Array, keep: int) -> void:
	var alive: Array = []
	for fp in list:
		if not (fp as Node).is_queued_for_deletion():
			alive.append(fp)
	alive.sort_custom(func(a: FirePatch, b: FirePatch) -> bool: return a.life < b.life)
	var excess: int = alive.size() - maxi(0, keep)
	for i in range(excess):
		(alive[i] as Node).queue_free()

func _process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	_tick_t -= delta
	if _tick_t <= 0.0:
		_tick_t = TICK
		_check_hit()
	queue_redraw()

# 판정 = 그린 영역 · 발 x가 폭 안이고 발 y가 [표면-H, 표면+8] 안.
func _check_hit() -> void:
	var p: Node = get_tree().get_first_node_in_group("player")
	if p == null or not (p is Node2D):
		return
	var pos: Vector2 = (p as Node2D).global_position
	if absf(pos.x - global_position.x) > width * 0.5:
		return
	if pos.y < surface_y - H or pos.y > surface_y + 8.0:
		return
	if p.has_method("take_hit"):
		p.call("take_hit", DAMAGE)
		SfxPlayer.play_at("spike_hit", pos, -6.0)

func _draw() -> void:
	# 그린 폭과 높이가 판정(폭 W, 높이 H)이다. 불은 남아 있는 내내 해롭기 때문에 서서히 옅어지지 않고,
	# 확 붙었다가 마지막 0.35초에만 낮게 사그라든다.
	var age: float = DURATION - life
	var k: float = clampf(age / 0.10, 0.0, 1.0) * clampf(life / 0.35, 0.0, 1.0)
	var t: float = age + _seed
	var hw: float = width * 0.5
	var tall: float = H * (0.45 + 0.55 * k)
	Fx.shape(self, FxRecipes.K_GLOW, Vector2(0.0, -6.0), Vector2(hw * 1.18, 40.0), Color(1.0, 0.42, 0.12, 0.60 * k))
	Fx.shape(self, FxRecipes.K_FLAME, Vector2(0.0, -tall * 0.5), Vector2(hw, tall * 0.5), Color(1.0, 0.52, 0.16, k), fposmod(t * 0.80, 1.0), int(_seed * 6.0))
	for i in 5:
		var run: float = t * 0.85 + float(i) * 0.2
		var f: float = fposmod(run, 1.0)
		var x: float = hw * 0.88 * sin(float(i) * 2.4 + floorf(run) * 1.7) + sin(t * 4.0 + float(i)) * 3.0
		Fx.shape(self, FxRecipes.K_CORE, Vector2(x, -H * (0.25 + 0.75 * f)), Vector2.ONE * (2.3 - 1.4 * f), Color(1.0, 0.62, 0.22, k * (1.0 - f * 0.6)))
