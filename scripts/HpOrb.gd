extends Node2D

# HP 회복 픽업 · 분기 보상으로 맵에 미리 배치된다 (적 처치 드롭 아님).
# 플레이어가 가까이 오면 잡아당겨 흡수, HP 1 회복.

const PICKUP_RANGE: float = 110.0   # 요원의 몸 가운데까지. 짧은 까닭은 StageRewards.PLACED_ATTRACT 주석에 있다
# 흡인 가속 · ExpOrb와 동일 손맛(2026-08-20 "빨려들어왔으면").
const ATTRACT_SPEED_START: float = 300.0
const ATTRACT_ACCEL: float = 2400.0
const ATTRACT_SPEED_MAX: float = 1300.0
const HEAL_AMOUNT: int = 1

var collected: bool = false
var _attract_v: float = 0.0
var _shine: float = 0.0
const TINT: Color = Color(1.0, 0.33, 0.33)
var _art: Node2D = null      # 3D 로 구운 십자. 있으면 _draw 는 빛만 그린다

func _ready() -> void:
	add_to_group("hp_orb")
	material = Fx.material()
	if BakedDevice.here("common"):
		_art = DeviceBaked.cross(self, 11.2, TINT)

func _draw() -> void:
	var beat: float = 0.5 + 0.5 * sin(_shine * 2.6)      # 느린 숨쉬기(초당 0.4회)
	Fx.shape(self, FxRecipes.K_GLOW, Vector2.ZERO, Vector2(30.0, 30.0), Color(TINT.r, TINT.g, TINT.b, 0.26 + 0.16 * beat))
	if _art != null:
		_art.scale = Vector2.ONE * (1.0 + 0.05 * beat)
		return
	Fx.shape(self, FxRecipes.K_CROSS, Vector2.ZERO, Vector2(16.0, 16.0) * (1.0 + 0.05 * beat), TINT, clampf(fposmod(_shine, 2.4) / 0.5, 0.0, 1.0))

func _process(delta: float) -> void:
	if collected:
		return
	_shine += delta
	queue_redraw()
	var player := _find_player()
	if player == null:
		return
	var target: Vector2 = player.global_position + Vector2(0, -28)
	var to: Vector2 = target - global_position
	if to.length() < 22.0:
		_collect()
		return
	if to.length() < PICKUP_RANGE:
		_attract_v = minf(maxf(_attract_v, ATTRACT_SPEED_START) + ATTRACT_ACCEL * delta, ATTRACT_SPEED_MAX)
		position += to.normalized() * minf(_attract_v * delta, to.length())
	else:
		_attract_v = 0.0

func _find_player() -> Node2D:
	var nodes := get_tree().get_nodes_in_group("player")
	if nodes.size() == 0:
		return null
	return nodes[0] as Node2D

func _collect() -> void:
	collected = true
	SfxPlayer.play("hp_collect")
	Fx.pickup(get_parent(), global_position, TINT, 1.35)
	GameState.heal_player(HEAL_AMOUNT)
	queue_free()
