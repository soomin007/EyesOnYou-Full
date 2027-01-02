class_name HeldArm
extends Node2D

# 요원이 주워 든 총. 들고 있는 동안에는 공격 버튼을 이것이 받고(Player.arm), 다 쏘면 버리고 원래 총을 든다.
# 총은 한 번에 하나만 든다. 같은 총을 또 주우면 탄이 늘어난다.
#
# 버튼을 누르고 있는 동안에는 적이 맞을 자리에 있을 때만 쏜다. 이 게임은 버튼을 누른 채로 달리는 사람이 많아서, 누르는 대로 쏘게 두면
# 저격총 여섯 발이 5초 만에 허공으로 나간다. 버튼을 새로 누르면 적이 없어도 쏜다.
# 탄이 남아 있으면 이어지는 방으로 그대로 들고 간다(carry, resume). 스테이지가 끝나거나 다음이 어두운 방이면 문 앞에 버리고 들어간다.
# 저격총은 조준선이, 유탄 발사기는 날아갈 길과 터질 자리가 늘 보인다. 적이 그 위에 있으면 밝아진다. 그때 누르고 있으면 나간다는 뜻이다.

signal fired                                      # 한 발 쏘았다
signal emptied                                    # 다 쏘았다

const RAISE: float = 0.35                         # 주워서 겨눌 때까지
const EARLY: float = 0.22                         # 다음 발이 나가기 조금 전에 누른 것은 기억했다가 쏜다
const BURST: float = 0.25                         # 기관총은 한 번 누르면 적이 없어도 이만큼은 이어서 쏜다
const DROP: float = 0.32                          # 마지막 발을 쏘고 원래 총을 들 때까지
const DOT: int = 2                                # 유탄이 날아갈 길에 점을 찍는 간격(틱)

var kind: String = ""
var row: Dictionary = {}
var left: int = 0
var _p: Player = null
var _cd: float = RAISE
var _asked: float = 0.0
var _run: float = 0.0
var _gone: float = -1.0                           # 다 쏘고 버리는 중이면 지난 시간
var _hot: float = 0.0                             # 조준선이나 터질 자리가 밝아진 정도
var _count: RoundsMark = null
var _rng := RandomNumberGenerator.new()
var _spot: Array = []                             # 유탄이 터질 자리와 길의 점들(_landing)
var _spot_at: int = -1                            # 그것을 센 틱. 방향이 바뀌면 부호가 바뀐다

# 총을 쥐여 준다. 같은 총을 들고 있으면 탄만 더한다.
static func give(p: Player, which: String, rounds: int) -> HeldArm:
	var now := p.arm as HeldArm
	if now != null and now.kind == which and now._gone < 0.0:
		now.left = mini(now.left + rounds, Arms.full(which) * Arms.MOST)
		now._count.wake()
		return now
	if now != null:
		now.free()
	var h := HeldArm.new()
	h.name = "HeldArm"
	h.kind = which
	h.row = Arms.KINDS[which]
	h.left = rounds
	h._p = p
	p.arm = h
	p.add_child(h)
	return h

# 방을 나간다(StageClear). 같은 스테이지의 다음 방에서도 총을 쓸 수 있으면 들고 가고, 아니면 버린다.
# 들고 간 것은 그 방에서만 꺼낸다. 쓰러지면 막의 처음으로 돌아가므로 저절로 쓸모가 없어진다.
static func carry(p: Player, ahead: Array) -> void:
	GameState.carried_arm = []
	var held := p.arm as HeldArm
	if held == null or held._gone >= 0.0:
		return
	if ahead.size() == 2 and str(ahead[0]) == GameState.current_route_id and Arms.live(MapData.room(str(ahead[0]), int(ahead[1]))):
		GameState.carried_arm = [held.kind, held.left, ahead[0], ahead[1]]
	else:
		held.let_go()

# 방에 들어선다(Stage). 연습장에 다녀와서 같은 방을 다시 열 때도 들어올 때 들고 있던 그대로다.
static func resume(p: Player) -> void:
	var had: Array = GameState.carried_arm
	if had.size() == 4 and str(had[2]) == GameState.current_route_id and int(had[3]) == GameState.current_segment:
		give(p, str(had[0]), int(had[1]))._count.wake()

func can_take(which: String) -> bool:
	return _gone < 0.0 and which == kind

# 남은 탄 표시(RoundsMark)의 윗끝. 머리 위에 뜨는 다른 표시가 이 위로 비켜난다(HealShardPips.pop_over).
func top() -> float:
	return RoundsMark.AT.y - (27.0 if kind == Arms.MG else 8.0)

func _ready() -> void:
	z_index = 5
	material = Fx.material()
	_rng.seed = 7001
	_wear(row)
	_count = RoundsMark.new()
	_count.held = self
	add_child(_count)

func _wear(what: Dictionary) -> void:
	if is_instance_valid(_p) and _p.visual != null and _p.visual.has_method("take_arm"):
		_p.visual.call("take_arm", what)

func _physics_process(delta: float) -> void:
	_cd = maxf(0.0, _cd - delta)
	_asked = maxf(0.0, _asked - delta)
	_run = maxf(0.0, _run - delta)
	if _gone >= 0.0:
		_gone += delta
		if _gone >= DROP:
			_p.arm = null
			queue_free()
		return
	# 조준선이 총구에서 뻗으려면 총이 어깨에 올라가 있어야 한다. 기관총은 여느 총처럼 쏠 때만 든다.
	_p.aim_up = kind != Arms.MG
	_p.aim_tilt = -Arms.TILT if kind == Arms.TUBE else 0.0

func _process(delta: float) -> void:
	_hot = move_toward(_hot, 1.0 if _gone < 0.0 and kind != Arms.MG and _sees() else 0.0, delta * 9.0)
	queue_redraw()

func _exit_tree() -> void:
	if is_instance_valid(_p):
		_p.aim_up = false
		_p.aim_tilt = 0.0

# ─── 쏘기 ───

# 공격 버튼을 누르고 있는 동안 매 틱 불린다(Player._try_attack).
func pull() -> void:
	if Input.is_action_just_pressed("attack"):
		_asked = EARLY
	if _cd > 0.0 or _gone >= 0.0 or left <= 0:
		return
	if _asked <= 0.0 and _run <= 0.0 and not _sees():
		return
	if _asked > 0.0 and kind == Arms.MG:
		_run = BURST
	_asked = 0.0
	_shoot()

func _shoot() -> void:
	left -= 1
	_cd = float(row["gap"])
	_p.attack_cd = _cd                            # 몸 그림이 이 값이 뛰는 것을 보고 반동과 불꽃을 그린다
	_p.fire_slow_t = float(row["slow"])
	_p.shots_fired += 1
	SfxPlayer.play(str(row["sound"]))
	EnemySenses.make_noise(_p, _p.global_position, EnemySenses.HEAR_SHOT)
	match kind:
		Arms.MG: _spray()
		Arms.RIFLE: _pierce()
		Arms.TUBE: _lob()
	_count.wake()
	fired.emit()
	if left <= 0:
		_toss()

# 기관총. 원래 총과 같은 총알이 조금씩 벌어지며 나간다.
func _spray() -> void:
	var b := Bullet.new()
	b.dir = _p.facing
	b.damage = int(row["harm"])
	b.angle = deg_to_rad(_rng.randf_range(-Arms.SPREAD, Arms.SPREAD))
	b.lifetime_mult = Arms.MG_REACH
	b.global_position = _from()
	b.muzzle = Callable(_p.visual, "muzzle_at")
	_p.get_parent().add_child(b)

# 저격총. 쏘는 순간 조준선에 걸린 적이 맞는다.
func _pierce() -> void:
	var from: Vector2 = _from()
	var wall: Vector2 = _line_end(from)
	var struck: Array = _struck(from, wall)
	var to: Vector2 = _stop_at(struck, wall)
	var tip: Vector2 = _tip()
	var world: Node = _p.get_parent()
	Fx.tracer(world, tip, to, Fx.PLAYER_SHOT)
	Fx.tracer(world, tip, to, Color(1.0, 0.95, 0.78))
	if to == wall and from.distance_to(to) < Arms.LINE - 1.0:
		Fx.impact(world, to, Vector2(-float(_p.facing), 0.0), Fx.Mat.WALL)
	for hit: Array in struck:
		var body: Node2D = hit[0]
		Fx.impact(world, Vector2(body.global_position.x - 8.0 * float(_p.facing), from.y), Vector2(-float(_p.facing), 0.0), Fx.Mat.METAL)
		body.call("take_damage", int(hit[1]))
	_shake(5.0, 0.16)

# 유탄 발사기. 요원이 던지는 폭발물과 같은 것이 정해진 각으로 날아가 닿는 곳에서 터진다.
func _lob() -> void:
	var g := Grenade.new()
	g.velocity = _launch()
	g.radius = Arms.BLAST
	g.damage = int(row["harm"])
	g.max_hits = Arms.BLAST_MOST
	_p.get_parent().add_child(g)
	g.global_position = _mouth()
	g.reset_physics_interpolation()
	_shake(3.0, 0.12)

func _shake(px: float, secs: float) -> void:
	var stage: Node = get_tree().get_first_node_in_group("stage")
	if stage != null and stage.has_method("_camera_shake"):
		stage.call("_camera_shake", px, secs)

# 문을 나가기 전에 내려놓는다. 탄이 남아 있어도 버린다.
func let_go() -> void:
	if _gone < 0.0:
		_toss()

# 다 쏜 총을 등 뒤로 던진다.
func _toss() -> void:
	left = 0
	_gone = 0.0
	FallenArm.toss(_p.get_parent(), kind, _tip().lerp(_p.global_position + Vector2(0.0, -34.0), 0.7), _p.facing)
	SfxPlayer.play("arms_out")
	_wear({})
	emptied.emit()

# ─── 겨눔 ───

# 총알이 태어나는 자리. 원래 총과 같다.
func _from() -> Vector2:
	return _p.global_position + Vector2(Player.ATTACK_MUZZLE_X * float(_p.facing), Player.ATTACK_MUZZLE_Y)

func _tip() -> Vector2:
	return _p.visual.call("muzzle_at") as Vector2

# 유탄이 나가는 자리. 어깨에서 겨눈 각으로 총의 길이만큼 나간 곳이다.
func _mouth() -> Vector2:
	return _p.aim_pivot() + Vector2(cos(Arms.TILT) * float(_p.facing), -sin(Arms.TILT)) * 18.0

func _launch() -> Vector2:
	return Vector2(cos(Arms.TILT) * float(_p.facing), -sin(Arms.TILT)) * Arms.LOB

# 지금 쏘면 맞는 적이 있는가.
func _sees() -> bool:
	match kind:
		Arms.TUBE:
			var at: Vector2 = _landing()[0]
			return _foes().any(func(e: Node2D) -> bool: return e.global_position.distance_to(at) <= Arms.BLAST * 0.9 or _middle(e).distance_to(at) <= Arms.BLAST * 0.7)
		Arms.RIFLE:
			var from: Vector2 = _from()
			return not _on_line(from, _line_end(from)).is_empty()
	var start: Vector2 = _from()
	var reach: float = Bullet.BASE_SPEED * Bullet.BASE_LIFETIME * Arms.MG_REACH
	return not _on_line(start, _line_end(start, reach), 20.0).is_empty()

func _foes() -> Array:
	return (get_tree().get_nodes_in_group("enemy") + get_tree().get_nodes_in_group("boss_hittable")).filter(func(n: Node) -> bool:
		return n is Node2D and n.has_method("take_damage") and not n.get("dead") == true and not n.get("harmless") == true)

func _middle(e: Node2D) -> Vector2:
	return e.global_position + Vector2(0.0, -26.0)

# 저격총 한 발에 맞을 적과 그 피해. 가까운 차례로 셋까지이고, 하나를 지날 때마다 피해가 반으로 준다.
# 방패는 막지 못한다. 한 발에 쓰러지지 않는 적과 장치에서는 멈춘다.
func _struck(from: Vector2, wall: Vector2) -> Array:
	var out: Array = []
	var harm: int = int(row["harm"])
	for body: Node2D in _on_line(from, wall):
		var e := body as Enemy
		var stays: bool = e == null or e.hp > harm
		out.append([body, harm, stays])
		if stays or out.size() >= Arms.THROUGH:
			break
		harm = maxi(1, ceili(harm * 0.5))
	return out

# 그 탄이 멈추는 자리. 조준선도 여기까지만 그려서, 어디까지 뚫는지 쏘기 전에 보인다.
func _stop_at(struck: Array, wall: Vector2) -> Vector2:
	if struck.is_empty() or not struck[-1][2] and struck.size() < Arms.THROUGH:
		return wall
	return Vector2((struck[-1][0] as Node2D).global_position.x, wall.y)

# 벽이나 발판에 막히는 데까지 뻗은 줄의 끝.
func _line_end(from: Vector2, reach: float = Arms.LINE) -> Vector2:
	var to: Vector2 = from + Vector2(reach * float(_p.facing), 0.0)
	var hit: Dictionary = _p.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, 1))
	return to if hit.is_empty() else hit["position"]

# 줄에서 위아래로 half 안에 걸리는 적. 가까운 차례다.
func _on_line(from: Vector2, to: Vector2, half: float = Arms.LINE_HALF) -> Array:
	if from.distance_squared_to(to) < 4.0:
		return []
	var box := RectangleShape2D.new()
	box.size = Vector2(from.distance_to(to), half * 2.0)
	var ask := PhysicsShapeQueryParameters2D.new()
	ask.shape = box
	ask.transform = Transform2D((to - from).angle(), (from + to) * 0.5)
	ask.collision_mask = 4
	var out: Array = []
	for hit: Dictionary in _p.get_world_2d().direct_space_state.intersect_shape(ask, 32):
		var n := hit["collider"] as Node2D
		if n != null and n.has_method("take_damage") and not n.get("dead") == true and not n.get("harmless") == true and not out.has(n):
			out.append(n)
	out.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.distance_squared_to(from) < b.global_position.distance_squared_to(from))
	return out

# 유탄이 터질 자리와 거기까지의 점들. 한 틱에 여러 번 묻기 때문에 한 번만 잰다.
func _landing() -> Array:
	var now: int = (Engine.get_physics_frames() + 1) * _p.facing
	if now != _spot_at:
		_spot_at = now
		_spot = _fly_out()
	return _spot

# 실제로 날아가는 것(Grenade)과 똑같이 한 틱씩 옮겨 본다.
func _fly_out() -> Array:
	var step: float = 1.0 / float(Engine.physics_ticks_per_second)
	var at: Vector2 = _mouth()
	var v: Vector2 = _launch()
	var dots: PackedVector2Array = [at]
	var space: PhysicsDirectSpaceState2D = _p.get_world_2d().direct_space_state
	for i in 150:
		v.y += Grenade.GRAVITY * step
		var next: Vector2 = at + v * step
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters2D.create(at, next, 1 | 4, [_p.get_rid()]))
		if not hit.is_empty():
			return [hit["position"], dots]
		at = next
		if i % DOT == DOT - 1:
			dots.append(at)
	return [at, dots]

# ─── 그림 ───

func _draw() -> void:
	if _gone >= 0.0 or _p.visual == null:
		return
	match kind:
		Arms.RIFLE: _draw_line()
		Arms.TUBE: _draw_arc()

# 저격총의 조준선. 요원의 탄과 같은 노랑이다. 적의 붉은 레이저와 섞이지 않는다.
func _draw_line() -> void:
	var from: Vector2 = _tip()
	var wall: Vector2 = _line_end(_from())
	var struck: Array = _struck(_from(), wall)
	var to: Vector2 = _stop_at(struck, wall)
	if (to.x - from.x) * float(_p.facing) < 4.0:
		return
	var ready_k: float = 1.0 if _cd <= 0.0 else 0.35
	var c: Color = Fx.PLAYER_SHOT
	Fx.thread(self, to_local(from), to_local(to), lerpf(1.6, 3.6, _hot), Color(c, lerpf(0.26, 0.85, _hot) * ready_k), lerpf(0.0, 0.9, _hot))
	for hit: Array in struck:
		Fx.shape(self, FxRecipes.K_GLOW, to_local(Vector2((hit[0] as Node2D).global_position.x - 10.0 * float(_p.facing), to.y)), Vector2(11.0, 11.0), Color(c, 0.75 * _hot * ready_k))

# 그 자리에서 바닥까지의 높이. 폭발이 닿는 거리보다 멀면 그 거리를 준다.
func _drop_under(spot: Vector2) -> float:
	var from: Vector2 = spot + Vector2(0.0, -4.0)
	var hit: Dictionary = _p.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, Arms.BLAST + 4.0), 1))
	return Arms.BLAST if hit.is_empty() else (hit["position"] as Vector2).y - spot.y

func _draw_arc() -> void:
	var found: Array = _landing()
	var at: Vector2 = to_local(found[0])
	var dots: PackedVector2Array = found[1]
	var ready_k: float = 1.0 if _cd <= 0.0 else 0.4
	var c: Color = Fx.PLAYER_SHOT
	for i in range(1, dots.size()):
		draw_circle(to_local(dots[i]), 2.6, Color(c, lerpf(0.34, 0.80, _hot) * ready_k))
	# 폭발이 닿는 데까지의 원. 바닥 밑은 그리지 않는다.
	var deep: float = asin(clampf(_drop_under(found[0]) / Arms.BLAST, 0.0, 1.0))
	draw_arc(at, Arms.BLAST, PI - deep, TAU + deep, 72, Color(c, lerpf(0.20, 0.62, _hot) * ready_k), lerpf(1.6, 3.0, _hot), true)
	draw_circle(at, 4.5, Color(c, lerpf(0.45, 0.90, _hot) * ready_k))
