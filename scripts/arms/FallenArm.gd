class_name FallenArm
extends Node2D

# 바닥에 떨어진 총. 들고 있던 적이 쓰러진 자리에서 튀어 올랐다가 바닥에 한 번 튀고 눕는다.
# 시설의 총이라 옛 VEIL 이 걸어 둔 잠금이 있다. 잠금 불이 보라색이었다가, VEIL 이 풀면 하늘색이 되고 가장자리에 윤곽이 생긴다. 그때부터 주울 수 있다.
# 요원이 그 위를 지나가면 줍는다. 다른 총을 들고 있으면 저절로 바뀌지 않고, 그 위에서 아래쪽 글쇠를 누르면 들고 있던 총과 바꾼다.

const GRAVITY: float = 1300.0
const POP := Vector2(26.0, -330.0)                # 튀어 오르는 빠르기. 요원 쪽으로 조금 온다
const LEAN: float = 0.05                          # 누운 총이 기운 각
const UNLOCK: float = 0.45                        # 잠금이 풀리기까지
const NEAR := Vector2(44.0, 70.0)                 # 요원의 발이 이 안에 들어오면 줍는다
const SIGN: float = -172.0                        # 바꾸라는 안내가 뜨는 높이. 요원의 머리 위에 뜬 탄 표시보다 위다
const READ: float = 300.0                         # 이만큼 가까이 오면 이름이 뜬다
const LAMP := Vector2(-1.0, -2.6)                 # 총에서 잠금 불의 자리
const BIG: float = 1.15                           # 손에 든 총보다 조금 크게 그린다. 로봇이 든 총의 크기다
const AIR: float = 0.58                           # 튀어 오른 총이 발판의 높이로 다시 내려오기까지

signal taken(kind: String)

var kind: String = ""
var rounds: int = 0
var _v: Vector2 = Vector2.ZERO
var _spin: float = 0.0
var _rest: bool = false
var _bounced: bool = false
var _t: float = 0.0
var _life: float = -1.0                           # 버린 총이면 사라지기까지 남은 시간
var _way: float = 1.0
var _art: BakedProp = null
var _name: Label = null
var _key: RecordKey = null
var _seen: float = 0.0

# 적이 떨어뜨린 총. at 은 적의 발밑이다.
static func drop(world: Node, which: String, at: Vector2, way: float, rounds_left: int = -1) -> FallenArm:
	var f := FallenArm.new()
	f.kind = which
	f.rounds = Arms.full(which) if rounds_left < 0 else rounds_left
	f._way = way
	f._v = Vector2(POP.x * way, POP.y)
	f._spin = -10.0 * way
	f.position = at + Vector2(0.0, -34.0)
	world.add_child(f)
	return f

# 발판 밖으로 떨어지게 옆으로 더 멀리 튀어 나간다(StageWaves._leave_arm). far 는 발판의 높이로 다시 내려올 때까지 갈 거리다.
func fling(far: float) -> void:
	_v.x = far / AIR * _way

# 다 쓴 총을 등 뒤로 던진다. 주울 수 없고 곧 사라진다.
static func toss(world: Node, which: String, at: Vector2, facing: int) -> FallenArm:
	var f := FallenArm.new()
	f.kind = which
	f._way = float(facing)
	f._v = Vector2(-130.0 * float(facing), -250.0)
	f._spin = -11.0 * float(facing)
	f._life = 1.5
	f.position = at
	world.add_child(f)
	return f

func _ready() -> void:
	z_index = 1
	material = Fx.material()
	if _life < 0.0:
		add_to_group("fallen_arm")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # 화면 프레임마다 직접 옮긴다
	_art = BakedProp.piece("agent", str(Arms.KINDS[kind]["part"]))
	if _art != null:
		_art.scale = Vector2(BIG * _way, BIG)
		add_child(_art)
	if _life >= 0.0:
		return
	_name = UiKit.ground(UiKit.label(Arms.tag(kind, rounds), UiKit.SAID, UiKit.VEIL, UiKit.SAY), 8, 0.85)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.size = Vector2(320.0, 30.0)
	_name.position = Vector2(-160.0, -74.0)
	_name.modulate.a = 0.0
	add_child(_name)
	_key = RecordKey.of(Arms.swap(kind, rounds))
	_key.z_index = 8
	_key.pressed.connect(_swap)
	add_child(_key)

func _process(delta: float) -> void:
	if _life < 0.0 and _t < UNLOCK and _t + delta >= UNLOCK:
		_tell("총의 잠금은 제가 풀었습니다. 지나가면서 주우세요.", 3.6, "arms", self)
	_t += delta
	if not _rest:
		_fly(delta)
	if _life >= 0.0:
		_life -= delta
		modulate.a = clampf(_life / 0.4, 0.0, 1.0)
		if _life <= 0.0:
			queue_free()
		return
	_look()
	_offer(delta)
	queue_redraw()

func _fly(delta: float) -> void:
	_v.y += GRAVITY * delta
	var step: Vector2 = _v * delta
	var low: float = float(Arms.KINDS[kind]["low"]) * BIG
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	if absf(step.x) > 0.01 and not space.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(signf(step.x) * 26.0, 0.0), 1)).is_empty():
		_v.x = 0.0
		step.x = 0.0
	global_position.x += step.x
	if _v.y > 0.0:
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters2D.create(global_position + Vector2(0.0, -4.0), global_position + Vector2(0.0, low + step.y), 1))
		if not hit.is_empty():
			global_position.y = (hit["position"] as Vector2).y - low
			if _bounced:
				_rest = true
				_v = Vector2.ZERO
			else:
				_bounced = true
				_v = Vector2(_v.x * 0.5, -_v.y * 0.30)
				SfxPlayer.play_at("arms_drop", global_position)
				Fx.skid_dust(get_parent(), global_position + Vector2(0.0, low), int(_way))
			return
	global_position.y += step.y
	if _art != null:
		_art.rotation = lerp_angle(_art.rotation, LEAN * _way, 1.0 - exp(-delta * 22.0)) if _bounced else _art.rotation + _spin * delta

# 총에 대한 설명은 둘뿐이고, 한 번 들은 사람에게는 다시 하지 않는다. 스테이지가 아닌 데에서는 하지 않는다.
func _tell(line: String, secs: float, topic: String, about: Variant) -> void:
	if get_parent().has_method("_tell"):
		get_parent().call("_tell", line, secs, about, {"topic": topic, "reply": true})

# 잠금 불과 윤곽.
func _look() -> void:
	if _art == null:
		return
	var open: float = clampf((_t - UNLOCK) / 0.18, 0.0, 1.0)
	var c: Color = UiKit.VEIL
	_art.mat.set_shader_parameter("veil", Vector4(c.r, c.g, c.b, 0.95 * open))
	_art.mat.set_shader_parameter("veil_how", Vector4(1.0, 0.0, 1.5, 0.0))

func _hero() -> Player:
	return get_tree().get_first_node_in_group("player") as Player

# 나란히 떨어진 총들은 이름이 겹친다. 요원에게 가장 가까운 총의 이름만 띄운다.
func _nearest(p: Player) -> bool:
	var mine: float = p.global_position.distance_squared_to(global_position)
	return not get_tree().get_nodes_in_group("fallen_arm").any(func(f: Node2D) -> bool:
		return f != self and p.global_position.distance_squared_to(f.global_position) < mine)

# 요원이 다른 총을 들고 있는가. 그러면 지나가도 줍지 않는다.
func _blocked() -> bool:
	var p: Player = _hero()
	return p != null and p.arm != null and not (p.arm as HeldArm).can_take(kind)

# 들고 있던 총을 내려놓고 이것을 든다. 내려놓은 총은 남은 탄 그대로 바닥에 남는다.
func _swap() -> void:
	var p: Player = _hero()
	var now := p.arm as HeldArm if p != null else null
	if now == null or now.left <= 0 or GameState.is_dead():
		return
	var was: String = now.kind
	var left: int = now.left
	_take(p)
	FallenArm.drop(get_parent(), was, p.global_position, -float(p.facing), left)._t = UNLOCK

func _take(p: Player) -> void:
	HeldArm.give(p, kind, rounds)
	if kind == Arms.RIFLE:
		_tell("저격총은 방패도 뚫고 뒤에 있는 적까지 맞힙니다. 적이 한 줄로 섰을 때 쏘세요.", 4.4, "arms_rifle", null)
	SfxPlayer.play("arms_pick")
	Fx.pickup(get_parent(), global_position + Vector2(0.0, -8.0), UiKit.VEIL)
	taken.emit(kind)
	queue_free()

func _offer(delta: float) -> void:
	var p: Player = _hero()
	if p == null:
		return
	var gap: Vector2 = (p.global_position - global_position).abs()
	_seen = move_toward(_seen, 1.0 if _bounced and gap.x < READ and gap.y < 220.0 and _nearest(p) else 0.0, delta * 6.0)
	var here: bool = _t >= UNLOCK and _bounced and gap.x <= NEAR.x and gap.y <= NEAR.y and not GameState.is_dead()
	var swap: bool = here and _blocked() and _nearest(p) and (p.arm as HeldArm).left > 0
	_key.offer(swap)
	_key.position = Vector2(_key.size.x * -0.5, SIGN)
	_name.modulate.a = 0.0 if swap else _seen
	if swap:
		p.down_taken = Engine.get_physics_frames() + 2
	elif here and not _blocked():
		_take(p)

# 잠금 불이 번지는 빛과 바닥에 깔리는 옅은 빛. 어수선한 바닥에서도 총이 있는 자리가 보여야 한다.
func _draw() -> void:
	if _life >= 0.0:
		return
	var open: float = clampf((_t - UNLOCK) / 0.18, 0.0, 1.0)
	var c: Color = UiKit.RIVAL.lerp(UiKit.VEIL, open)
	if _rest or _bounced:
		var low: float = float(Arms.KINDS[kind]["low"]) * BIG
		Fx.shape(self, FxRecipes.K_GLOW, Vector2(0.0, low), Vector2(62.0, 12.0), Color(c, 0.42))
	Fx.shape(self, FxRecipes.K_GLOW, LAMP * Vector2(BIG * _way, BIG), Vector2(10.0, 10.0), Color(c, 0.9))
