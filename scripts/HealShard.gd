class_name HealShard
extends Node2D

# 회복 조각. 가까이에서 잡은 적에게서 튀어나와 요원에게 날아간다(docs/design/fun_pass.md 3.4).
# 멀리서 쏘면 안전하지만 조각이 없고, 붙어서 싸우면 위험하지만 체력을 되찾는다.
# 드라이브를 들고 나가는 길에서는 멀리서 잡아도 나온다. 경험치 대신이고, 달리면서 쏘는 자리라 붙어 싸울 수 없다.
# 나오는 조건과 날아가는 그림만 여기 있다. 몇 개가 한 칸인지는 GameState, 언제 쓰는지는 Player 가 정한다.
# 처음 얻었을 때 VEIL 이 하는 말은 VeilDialogue 에 있다.

const NEAR: float = 200.0            # 이 안에서 잡아야 나온다. 순찰병이 거리를 버리고 들이받는 170px 보다 조금 넓다
const POP_TIME: float = 0.18         # 튀어나와 떠 있는 시간. 어디서 나왔는지 눈에 띌 만큼만
const POP_SPEED: float = 230.0
const SPEED_START: float = 260.0
const ACCEL: float = 3000.0          # 200px 를 0.3초 안에 온다. 싸움이 끝나기 전에 손에 들어와야 한다
const SPEED_MAX: float = 1300.0
const REACH: float = 20.0
const BODY: Vector2 = Vector2(0.0, -28.0)
const TINT: Color = UiKit.HEAL       # 화면 위 하트 조각과 같은 흰빛. 적의 탄은 분홍빛이고 길쭉하다

var _t: float = 0.0
var _v: Vector2 = Vector2.ZERO
var _art: Node2D = null              # 3D 로 구운 십자. 있으면 _draw 는 꼬리와 빛만 그린다

# 적이 at(발밑이나 몸 가운데)에서 쓰러졌다. 요원이 가까이 있었으면 조각을 하나 낸다.
# 가득 차 있고 네 개를 다 모아 두었으면 더 담을 곳이 없으니 내지 않는다.
static func drop(host: Node, at: Vector2, player: Node2D) -> void:
	if GameState.story_mode or GameState.heal_shards >= GameState.HEAL_SHARDS_PER_HP:
		return
	if player == null or not is_instance_valid(player):
		return
	if player.global_position.distance_to(at) > NEAR and not GameState.leaving():
		return
	var s := HealShard.new()
	s.position = at + Vector2(0.0, -24.0)
	# 요원의 반대쪽 위로 튀었다가 돌아온다. 곧장 오면 적의 탄처럼 보인다.
	var away: float = -1.0 if player.global_position.x > at.x else 1.0
	s._v = Vector2(away * 0.55, -1.0).normalized() * POP_SPEED
	host.add_child(s)

func _ready() -> void:
	add_to_group("heal_shard")
	z_index = 5                    # 요원보다 앞, 달리는 열차(6)보다는 뒤다
	material = Fx.material()
	if BakedDevice.here("common"):
		_art = DeviceBaked.cross(self, 7.9, TINT)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _t < POP_TIME:
		_v = _v.move_toward(Vector2.ZERO, POP_SPEED / POP_TIME * 0.8 * delta)
		position += _v * delta
		return
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		queue_free()
		return
	var to: Vector2 = player.global_position + BODY - global_position
	var speed: float = minf(SPEED_START + ACCEL * (_t - POP_TIME), SPEED_MAX)
	_v = to.normalized() * speed
	if to.length() <= maxf(REACH, speed * delta):
		_arrive(player)
		return
	position += _v * delta

func _arrive(player: Node2D) -> void:
	GameState.gain_heal_shard()
	# 모인 만큼 소리가 조금씩 높아진다. 네 번째 뒤에는 체력이 차는 소리가 이어진다.
	SfxPlayer.play("heal_shard", 0.0, 1.0 + 0.09 * float(GameState.heal_shards - 1))
	Fx.pickup(get_parent(), global_position, TINT, 0.7)
	HealShardPips.pop_over(player)
	_introduce()
	queue_free()

# 처음 얻은 조각이면 VEIL 이 무엇이고 어떻게 얻는지 알려 준다. 공격을 대시로 흘려 얻은 조각은
# 쓰러진 적도 날아오는 것도 없어 이 말과 맞지 않으므로, 적에게서 나온 조각이 닿은 여기서만 부른다.
# 방해 장치가 VEIL 을 끊은 동안에는 말할 수 없으므로 다음 조각까지 미룬다.
func _introduce() -> void:
	if GameState.playground_active or NightRules.cut_off() or GameState.leaving():      # 나가는 길은 얻는 법이 달라 이 말이 맞지 않는다
		return
	var stage_node := get_tree().get_first_node_in_group("stage")
	if stage_node == null:
		return
	stage_node.call("_tell", VeilDialogue.get_heal_shard_intro(), 4.4, null, {"topic": "heal"})

func _draw() -> void:
	if _t >= POP_TIME:
		var tail: float = clampf(_v.length() * 0.024, 6.0, 26.0)
		draw_set_transform(Vector2.ZERO, _v.angle(), Vector2.ONE)
		Fx.shape(self, FxRecipes.K_STREAK, Vector2(-tail, 0.0), Vector2(tail, 4.0), Color(TINT.r, TINT.g, TINT.b, 0.8))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Fx.shape(self, FxRecipes.K_GLOW, Vector2.ZERO, Vector2(18.0, 18.0), Color(TINT.r, TINT.g, TINT.b, 0.42))
	if _art != null:
		return
	Fx.shape(self, FxRecipes.K_CROSS, Vector2.ZERO, Vector2(11.0, 11.0), TINT)
