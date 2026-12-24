class_name SkillScene
extends Control

# 스킬 하나가 하는 일을 작은 무대에서 보여 준다. 레벨업 카드와 스킬 트리의 그림 자리에 쓰고, SkillArt.view 가 만든다.
# 서 있는 것은 싸울 때의 그 요원(AgentRig)이고 총알과 폭발과 방어막도 싸울 때와 같은 그림(Fx)이다. 그 스킬을 익히면 달라지는 장비도 입는다.
# 벽과 과녁과 하트는 조작반과 같은 재질로 구운 조각이다(tools/bake/ui.py 의 stage, target, heart).
#
# 평소에는 그 스킬이 한눈에 보이는 순간에 멈춰 있다. play(true) 면 거기서부터 천천히 움직이고, play(false) 면 하던 동작을 마저 하다가
# 같은 순간에 다시 와서 멈춘다. 한 화면에서 움직이는 것은 고른 카드 하나뿐이다.
# 카드가 뜬 동안에는 게임이 멈춰 있으므로 시간을 스스로 센다. 방의 벽과 판정과 전역 난수에는 닿지 않는다.

const TALL: float = 158.0           # 무대 그림의 높이(화면 픽셀). 그림 자리가 낮으면 통째로 줄인다
const FLOOR: float = 22.0           # 그림의 아래 끝에서 바닥까지
const RATE: float = 0.55            # 싸울 때보다 천천히 움직인다
const WAIT: float = 4.0             # 웹에서 요원의 그림을 이만큼까지 기다린다(초)
const FALL: float = 1000.0          # 떨어지는 빠르기. 그림의 높이에 맞춰 게임(1400)보다 조금 가볍다
const FOE: float = 330.0            # 적의 총알. 게임과 같다
const MID: Vector2 = Vector2(0.0, -28.0)      # 발에서 몸 가운데까지
const HEART: float = 47.0           # 하트와 하트 사이(화면 픽셀)

# 스킬 -> 단계마다의 무대. 단계가 모자라면 마지막 것을 쓴다.
# [장면, 한 바퀴의 길이(초), 멈춰 있는 순간, 키우는 배율, 요원이 서는 자리]. 자리는 가운데에서 잰 게임의 거리이고, 없으면 사람 없이 물건만 놓는다.
const PLAN: Dictionary = {
	"fire_boost": [["fire", 2.00, 0.575, 1.70, -60.0], ["fire", 2.30, 0.936, 1.70, -60.0], ["fire", 2.30, 0.530, 1.70, -64.0]],
	"multishot": [["fan", 1.90, 0.405, 1.70, -64.0], ["fan", 1.90, 0.405, 1.70, -64.0], ["fan", 2.00, 0.585, 1.25, -92.0]],
	"explosive": [["throw", 1.75, 0.645, 1.50, -66.0], ["throw", 1.75, 0.645, 1.50, -66.0], ["throw", 1.95, 0.625, 1.50, -68.0]],
	"glide": [["glide", 4.60, 0.860, 1.35, -50.0], ["hop", 3.40, 0.745, 0.98, -46.0], ["seek", 2.60, 0.800, 1.35, -72.0]],
	"double_jump": [["hop", 2.80, 0.500, 1.15, -34.0]],
	"dash": [["dash", 3.00, 0.550, 1.55, -62.0]],
	"dash_boost": [["dash", 3.00, 0.550, 1.55, -62.0], ["dash", 3.00, 0.550, 1.55, -80.0], ["dash", 3.00, 0.540, 1.55, -80.0]],
	"shield": [["revive", 3.40, 1.180, 1.70, -22.0]],
	"barrier": [["barrier", 3.20, 0.935, 1.70, -26.0], ["barrier", 3.50, 1.790, 1.70, -26.0], ["barrier", 3.40, 1.085, 1.70, -26.0]],
	"hp": [["hearts", 3.60, 1.500, 1.0], ["hearts", 3.60, 1.500, 1.0], ["slow", 2.40, 0.556, 1.70, -48.0]],
	"": [["gem", 3.60, 0.900, 1.0]],
}
const TINT: Dictionary = {
	SkillTreeData.FAMILY_COMBAT: Color(1.05, 0.93, 0.88),
	SkillTreeData.FAMILY_MOBILITY: Color(0.86, 0.96, 1.10),
	SkillTreeData.FAMILY_SURVIVAL: Color(0.88, 1.03, 0.94),
}
const LIFE: Color = Color(0.42, 1.0, 0.64)    # 켜진 하트와 같은 빛

# 요원의 몸 그림은 주인의 속도와 상태를 이름으로 읽는다. 무대에서는 이것이 주인이다.
class Body extends Node2D:
	var velocity: Vector2 = Vector2.ZERO
	var ground: bool = true
	var hp: int = 3
	var attack_cd: float = 0.0
	var dash_timer: float = 0.0
	var jumps_used: int = 0
	var gliding: bool = false
	var _charging: bool = false
	var _hide_k: float = 0.0

	func is_on_floor() -> bool:
		return ground

# 무대에 붙는 이펙트 층. 방의 이펙트 층과 달리 자리를 무대의 좌표로 세고, 시간은 무대가 흘려보낸다. 방의 벽을 비추는 빛도 내지 않는다.
# 이펙트의 셰이더는 행렬의 칸에서 나이와 각도를 꺼내 읽는다. 무대가 커진 만큼 그 칸도 곱해지므로 미리 나누어 적는다.
class Sparks extends FxLayer:
	var big: float = 1.0

	func _ready() -> void:
		super._ready()
		set_process(false)

	func _exit_tree() -> void:
		pass

	func _channel(id: int) -> FxLayer._Channel:
		var c: FxLayer._Channel = super._channel(id)
		c.node.z_index = 0           # 앞뒤는 나무의 순서로 정한다. 층을 올리면 창틀과 위에 뜬 다른 화면까지 뚫고 나온다
		return c

	func spawn(what: int, at: Vector2, scl: float = 1.0, ang: float = 0.0, col: Color = Color.WHITE,
			ground: float = NO_GROUND, follow: Node2D = null, delay: float = 0.0) -> void:
		super.spawn(what, at, scl, ang, col, ground if ground == NO_GROUND else ground * big, follow, delay)

	func tick(dt: float) -> void:
		for li in range(_live.size() - 1, -1, -1):
			var c: FxLayer._Channel = _live[li]
			for i in range(c.n - 1, -1, -1):
				c.age[i] += dt
				if c.age[i] >= c.life:
					c.drop(i)
			for i in c.n:
				c.mm.set_instance_transform_2d(i, Transform2D(Vector2(c.age[i] / big, c.scl[i]), Vector2(c.ang[i] / big, c.sid[i] / big), c.pos[i]))
			c.mm.visible_instance_count = c.n
			if c.n == 0:
				c.node.visible = false
				_live.remove_at(li)

# 총알과 방어막과 폭발물. 사각형뿐이라 한 번에 그려진다.
class Air extends Node2D:
	var owner_scene: SkillScene = null

	func _ready() -> void:
		material = Fx.material()

	func _draw() -> void:
		owner_scene._draw_air(self)

class Bolt extends RefCounted:
	var at: Vector2 = Vector2.ZERO
	var angle: float = 0.0
	var gone: float = 0.0
	var speed: float = 360.0
	var foe: bool = false
	var hits: Array = []           # 닿을 자리의 x 와 과녁의 번호. 가까운 것부터
	var stop: bool = true          # 마지막 자리에 닿으면 사라지는가
	var dead: float = -1.0         # 닿은 뒤 지난 시간. 꼬리가 마저 들어올 때까지만 남는다
	var goal: Vector2 = Vector2.INF
	var path: PackedVector2Array = PackedVector2Array()

static var _built_on: int = -1      # 마지막으로 무대를 지은 프레임. 한 프레임에 하나씩만 지어 화면이 멈칫하지 않게 한다

var id: String = ""
var tier: int = 1
var tint: Color = Color.WHITE

var _kind: String = ""
var _plan: Array = []
var _world: Node2D = null
var _body: Body = null
var _rig: AgentRig = null
var _behind: Sparks = null
var _before: Sparks = null
var _trail: Node2D = null
var _air: Air = null
var _bolts: Array = []
var _ghosts: Array = []             # [잔상, 지난 시간]
var _k: float = 1.0                 # 게임의 거리 하나가 화면에서 몇 픽셀인가
var _half: float = 100.0            # 무대의 반너비(게임의 거리)
var _long: float = 1.0
var _still: float = 0.0
var _t: float = 0.0
var _from: float = 0.0
var _on: bool = false
var _waited: float = 0.0
var _fire: Array = []               # 이번 걸음에 쏠 총알의 각도
var _struck: Array = [9.0, 9.0]     # 과녁이 맞은 뒤 지난 시간
var _pop: float = 9.0               # 막이 터진 뒤 지난 시간
var _wisp: float = 0.0
var _vy: float = 0.0
var _way: int = 1

static func of(id_: String, family: String, tier_: int, s: Vector2) -> SkillScene:
	var c := SkillScene.new()
	c.id = id_ if PLAN.has(id_) else ""
	c.tier = clampi(tier_, 1, SkillTreeData.TIER_MAX)
	var steps: Array = PLAN[c.id]
	c._plan = steps[mini(c.tier, steps.size()) - 1]
	c._kind = str(c._plan[0])
	c.tint = TINT.get(family, Color.WHITE)
	c.custom_minimum_size = s
	c.size = s
	c.clip_contents = true
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

# 고른 카드만 움직인다. 멈추라고 하면 하던 동작을 마저 하고 멈춘다.
func play(on: bool) -> void:
	_on = on
	if on:
		set_process(true)

func _ready() -> void:
	_raise()

func _process(delta: float) -> void:
	if _world == null:
		_waited += delta
		_raise()
		return
	_tick(minf(delta, 0.05) * RATE * _pace())
	if not _on and _now(_still):
		set_process(false)

# ── 짓기 ──────────────────────────────────────────────────

func _raise() -> void:
	var person: bool = _plan.size() > 4
	if person and _waited < WAIT and RoomPages.late("actors/agent"):
		return          # 웹에서 그림을 받는 중이다. 무대만 비워 두었다가 오면 세운다
	if _built_on == Engine.get_process_frames():
		return
	_built_on = Engine.get_process_frames()
	var s: float = size.y / TALL
	_long = float(_plan[1])
	_still = float(_plan[2])
	_k = s * float(_plan[3])
	_half = size.x * 0.5 / _k
	_world = Node2D.new()
	_world.position = Vector2(size.x * 0.5, size.y - FLOOR * s)
	_world.scale = Vector2(_k, _k)
	add_child(_world)
	if person:
		_behind = Sparks.new()
		_world.add_child(_behind)
		_trail = Node2D.new()
		_world.add_child(_trail)
		_body = Body.new()
		_body.position.x = float(_plan[4])
		_world.add_child(_body)
		_rig = CharacterArt.build_player(_body) as AgentRig
		_rig.set_process(false)
		_rig.sit_for_card()
		_rig.wear({id: tier})
		# 총구 앞이 막혔는지 방의 벽에 물어보지 않게 한다. 카드의 자리는 방의 자리와 상관이 없다.
		_rig._feel = PhysicsRayQueryParameters2D.new()
		_rig._feel.collision_mask = 0
	_air = Air.new()
	_air.owner_scene = self
	_world.add_child(_air)
	_before = Sparks.new()
	_world.add_child(_before)
	_before.big = _world.get_global_transform().get_scale().x
	if _behind != null:
		_behind.big = _before.big
	# 멈춰 있을 순간까지 미리 돌린다. 앞은 성기게, 끝은 촘촘하게 세어 총구의 불빛처럼 짧은 것도 제 모습으로 남긴다.
	_t = maxf(0.0, _still - 1.4)
	while _still - _t > 0.0005:
		var left: float = _still - _t
		_tick(minf(0.05 if left > 0.30 else 0.0167, left))
	set_process(_on)

# ── 시간 ──────────────────────────────────────────────────

# 슬로모션 스킬은 맞은 뒤의 잠깐을 정말로 느리게 보여 준다.
func _pace() -> float:
	return 0.32 if _kind == "slow" and _t > 0.50 and _t < 0.92 else 1.0

func _tick(dt: float) -> void:
	_from = _t
	_t += dt
	if _t >= _long:
		_t -= _long
		_from -= _long
	for i in _struck.size():
		_struck[i] = float(_struck[i]) + dt
	_pop += dt
	match _kind:
		"fire":
			_do_fire()
		"fan":
			_do_fan()
		"throw":
			_do_throw()
		"glide":
			_do_glide(dt)
		"hop":
			_do_hop(dt)
		"seek":
			_do_seek(dt)
		"dash":
			_do_dash(dt)
		"revive":
			_do_revive()
		"barrier":
			_do_barrier()
		"slow":
			_do_slow()
		"hearts":
			if _now(0.5):
				_before.spawn(FxRecipes.R.PICKUP, _heart_at(_hearts() - 1), 1.0, 0.0, LIFE)
	if _rig != null:
		_body.attack_cd = maxf(0.0, _body.attack_cd - dt)
		_body.dash_timer = maxf(0.0, _body.dash_timer - dt)
		var flash: FxSprite = _rig._shot
		if flash != null and flash.visible:
			flash._process(dt)
		_rig.advance(dt)
		if _rig._shot != null:
			_rig._shot.life = 0.14           # 천천히 보여 주므로 불꽃도 조금 오래 남긴다
			_rig._shot.set_process(false)    # 시간은 무대가 흘려보낸다
		# 발밑의 바람은 요원보다 느리게 흐른다. 멈춘 그림에도 어디서 뛰었는지가 남는다
		_behind.tick(dt * (0.5 if _kind == "hop" else 1.0))
	_fly(dt)
	_fade_ghosts(dt)
	_before.tick(dt)
	_air.queue_redraw()
	queue_redraw()

# 이번 걸음에 그 순간을 지났는가
func _now(at: float) -> bool:
	return (_from < at and at <= _t) or (_from < at - _long and at - _long <= _t)

# 오른쪽으로 한 번, 왼쪽으로 한 번 하는 장면이 그 순간을 지났는가. 지났으면 가는 쪽을 본다
func _turn(at: float) -> bool:
	for i in 2:
		if _now(at + _long * 0.5 * i):
			_way = 1 if i == 0 else -1
			_rig.scale.x = float(_way)
			_body.position = Vector2(float(_plan[4]) * _way, 0.0)
			return true
	return false

func _again(at: float) -> bool:
	return _now(at) or _now(at + _long * 0.5)

# 0 에서 1 로 넘어가는 정도
func _over(a: float, b: float) -> float:
	return smoothstep(a, b, _t)

# ── 스킬마다의 동작 ───────────────────────────────────────

func _do_fire() -> void:
	var gap: float = 0.42 * (0.70 if tier >= 2 else 1.0)
	for i in 4 if tier >= 2 else 2:
		if _now(0.30 + gap * i):
			_body.attack_cd = gap
			_fire = [0.0]

func _do_fan() -> void:
	if _now(0.30):
		_body.attack_cd = 0.42
		_fire = [-10.0, 0.0, 10.0] if tier == 1 else [-20.0, -10.0, 0.0, 10.0, 20.0]

# 던진 것이 터지는 동안 다음 것을 당겨 든다. 그래서 멈춘 그림에도 던지는 사람과 터지는 자리가 함께 보인다.
# 이중 충전은 하나가 터질 때 둘째가 날아가고 있다.
const FLY: float = 0.50             # 던져서 닿기까지
func _throws() -> Array:
	if tier >= 3:
		return [[0.0, Vector2(58.0, -7.0)], [0.26, Vector2(20.0, -7.0)]]
	return [[0.0, Vector2(52.0 if tier == 1 else 45.0, -7.0)]]

func _do_throw() -> void:
	var last: float = float((_throws()[-1] as Array)[0])
	_body._charging = (_t > last + 0.40) or (_t > 0.10 and _t < last)
	for e in _throws():
		var one: Array = e
		if _now(float(one[0]) + FLY):
			var at: Vector2 = one[1]
			var r: float = 0.62 * (1.3 if tier >= 2 else 1.0) * (0.8 if tier >= 3 else 1.0)
			_behind.spawn(FxRecipes.R.BLAST_BACK, at, r, 0.0, Color.WHITE, -at.y)
			_before.spawn(FxRecipes.R.BLAST, at, r, 0.6, Color.WHITE, -at.y)

func _nade_at(to: Vector2, t: float) -> Vector2:
	var o: Vector2 = _body.position + Vector2(9.0, -47.0)
	var v: Vector2 = (to - o - Vector2(0.0, 0.5 * 1400.0 * FLY * FLY)) / FLY
	return o + v * t + Vector2(0.0, 0.5 * 1400.0 * t * t)

func _leap(v: float) -> void:
	_vy = -v
	_body.ground = false
	_body.jumps_used += 1

# 공중에 떠 있는 동안 떨어진다. soft 가 있으면 날개를 펴고 그만큼만 빠르게 내려온다.
func _sink(dt: float, soft: float = 0.0) -> void:
	if not _body.ground:
		_vy += FALL * dt
		_body.gliding = soft > 0.0 and _vy > -20.0
		if _body.gliding:
			_vy = minf(_vy, soft)
			_wisp -= dt
			if _wisp <= 0.0:
				_wisp = 0.11
				_behind.spawn(FxRecipes.R.GLIDE, _body.position + Vector2(3.0 * _way, -26.0), 1.0, 0.0, Fx.AIR)
		_body.position.y += _vy * dt
		if _body.position.y >= 0.0 and _vy > 0.0:
			_body.position.y = 0.0
			_body.ground = true
			_body.gliding = false
			_body.jumps_used = 0
			_behind.spawn(FxRecipes.R.DUST_LAND, Vector2(_body.position.x, 0.0), 0.6 if soft > 0.0 else 1.1, 0.0, Color(Fx.DUST, 0.85), 0.0)
			_vy = 0.0
	_body.velocity.y = 110.0 if _body.gliding else _vy

func _do_glide(dt: float) -> void:
	if _turn(0.16):
		_leap(292.0)
	_sink(dt, 30.0)
	_body.velocity.x = 0.0 if _body.ground else 58.0 * _way
	_body.position.x += _body.velocity.x * dt

# 더블 점프와 삼단 점프. 옆으로 가면서 공중에서 한 번, 또는 두 번 더 뛴다.
func _do_hop(dt: float) -> void:
	var more: int = 1 if id == "double_jump" else 2
	if _turn(0.18):
		_leap(262.0)
	for i in more:
		if _again(0.42 + 0.24 * i):
			_leap(232.0 - 20.0 * i)
			_behind.spawn(FxRecipes.R.AIR_JUMP, _body.position, 1.15, 0.0, Fx.AIR)
	_sink(dt)
	_body.velocity.x = 0.0 if _body.ground else 84.0 * _way
	_body.position.x += _body.velocity.x * dt

# 공중에서 쏜 총알이 아래에 있는 과녁으로 휘어 간다.
func _do_seek(dt: float) -> void:
	if _now(0.16):
		_leap(292.0)
	if _now(0.56):
		_body.attack_cd = 0.42
		_fire = [0.0]
	_sink(dt, 30.0)

# 오른쪽으로 한 번, 쉬었다가 왼쪽으로 한 번 내달린다.
func _do_dash(dt: float) -> void:
	if tier >= 3 and id == "dash_boost" and _again(0.16):
		# 대시하는 길로 총알이 온다. 몸을 그대로 지나간다
		var from: float = 1.0 if _t < _long * 0.5 else -1.0
		for i in 2:
			var b: Bolt = _shot_at(Vector2((92.0 + 44.0 * i) * from, -29.0 + 13.0 * i), PI if from > 0.0 else 0.0)
			b.foe = true
			b.speed = FOE
	if _turn(0.40):
		_body.dash_timer = 0.18
	var far: float = absf(float(_plan[4]))
	var dashing: bool = _body.dash_timer > 0.0
	_body.velocity.x = _way * far * 11.13 if dashing else move_toward(_body.velocity.x, 0.0, dt * 6000.0)
	_body.position.x = clampf(_body.position.x + _body.velocity.x * dt, -far, far)
	_wisp -= dt
	if dashing and _body.dash_timer > 0.05 and _wisp <= 0.0:
		_wisp = 0.045
		_behind.spawn(FxRecipes.R.DASH, _body.position + (Vector2.ZERO if _way > 0 else Vector2(0.0, -49.0)), 1.0, 0.0 if _way > 0 else PI, Fx.DASH_SKY)
		if id == "dash_boost":
			_leave_ghost()

# 마지막 체력을 잃고 주저앉았다가, 하트가 다시 켜지며 일어선다.
func _do_revive() -> void:
	if _now(0.06):
		_foe_shot(0.30, 6.0)
		_body.hp = 3
	if _now(0.36):
		_body.hp = 2
		_before.spawn(FxRecipes.R.SPARKS, _body.position + Vector2(4.0, -30.0), 1.0, 0.0, Fx.PLAYER_HURT)
	if _now(1.10):
		_burst_shell()
		_before.spawn(FxRecipes.R.LEVEL, _body.position, 1.0, 0.0, Fx.XP_GREEN)
	_body._hide_k = _over(0.41, 0.76) * (1.0 - _over(1.22, 1.62))

# 단계마다 막에 총알이 닿는 순간들. 가속은 막이 금세 돌아와 둘째도 막고, 무적은 막이 터진 뒤에 오는 것도 튕겨 낸다.
func _blocks() -> Array:
	return [[0.90], [0.90, 2.02], [0.90, 1.06, 1.22]][tier - 1]

func _do_barrier() -> void:
	var at: Array = _blocks()
	for i in at.size():
		var bare: bool = tier == 3 and i > 0
		var up: float = -7.0 if i == 1 and bare else 0.0
		if _now(float(at[i]) - 0.30):
			_foe_shot(0.30, 12.0 if bare else 24.0, up)
		if _now(float(at[i])):
			_before.spawn(FxRecipes.R.HIT_SHIELD, _body.position + Vector2(13.0 if bare else 22.0, -31.0 + up), 1.0, 0.0, Fx.SHIELD_STEEL)
		if not bare and _now(float(at[i]) + 0.05):
			_burst_shell()

# 막이 얼마나 서 있는가. 1 이면 다 찼고, 터진 뒤에는 0 이었다가 크게 떠올라 몸으로 조여든다
func _whole() -> float:
	var at: Array = _blocks()
	var wait: float = 0.70 if tier == 2 else 1.30
	for i in range(at.size() - 1, -1, -1):
		if tier == 3 and i > 0:
			continue
		if _t >= float(at[i]) + 0.05:
			return _over(float(at[i]) + wait - 0.08, float(at[i]) + wait + 0.26)
	return 1.0

# 한 발을 맞는 순간 시간이 느려지고, 그 사이에 몸을 낮춰 다음 총알을 흘려보낸다.
func _do_slow() -> void:
	if _now(0.10):
		_body.hp = 3
		for i in 3:
			var b: Bolt = _shot_at(_body.position + Vector2(6.0 + FOE * 0.40 + 58.0 * i, -31.0 if i == 0 else -46.0 + 8.0 * (i - 1)), PI)
			b.foe = true
			b.speed = FOE
			if i == 0:
				b.hits = [[_body.position.x + 6.0, -1]]
	if _now(0.50):
		_body.hp = 2
		_before.spawn(FxRecipes.R.SPARKS, _body.position + Vector2(5.0, -31.0), 1.5, 0.0, Fx.PLAYER_HURT)
		_behind.spawn(FxRecipes.R.RING, _body.position + Vector2(5.0, -31.0), 1.1, 0.0, Color(0.72, 0.92, 1.0, 0.8))
	_body._hide_k = _over(0.51, 0.66) * (1.0 - _over(1.15, 1.50))

func _burst_shell() -> void:
	_pop = 0.0
	_before.spawn(FxRecipes.R.RING, _body.position + MID, 0.80, 0.0, Color(0.72, 0.92, 1.0), -MID.y)

# secs 뒤에 요원 앞 gap 자리에 닿는 적의 총알
func _foe_shot(secs: float, gap: float, up: float = 0.0) -> void:
	var b: Bolt = _shot_at(_body.position + Vector2(gap + FOE * secs, -31.0 + up), PI)
	b.foe = true
	b.speed = FOE
	b.hits = [[_body.position.x + gap, -1]]

# ── 총알과 잔상 ───────────────────────────────────────────

func _shot_at(at: Vector2, angle: float) -> Bolt:
	var b := Bolt.new()
	b.at = at
	b.angle = angle
	_bolts.append(b)
	return b

func _fly(dt: float) -> void:
	for i in range(_bolts.size() - 1, -1, -1):
		var b: Bolt = _bolts[i]
		if b.dead >= 0.0:
			b.dead += dt
			if b.dead > 0.10:
				_bolts.remove_at(i)
			continue
		var was: float = b.at.x
		if b.goal != Vector2.INF:
			b.angle = rotate_toward(b.angle, (b.goal - b.at).angle(), 2.7 * dt)
			b.path.append(b.at)
		b.at += Vector2.from_angle(b.angle) * b.speed * dt
		b.gone += b.speed * dt
		if not b.hits.is_empty():
			var next: Array = b.hits[0]
			if (was - float(next[0])) * (b.at.x - float(next[0])) <= 0.0:
				b.hits.remove_at(0)
				var who: int = int(next[1])
				if who >= 0:
					_struck[who] = 0.0
					_before.spawn(FxRecipes.R.HIT_METAL, Vector2(float(next[0]), b.at.y), 1.5 if id == "fire_boost" and tier == 1 else 1.1, PI, Color.WHITE)
				if b.hits.is_empty() and b.stop:
					b.at.x = float(next[0])
					b.dead = 0.0
					continue
		if not b.foe and b.at.y > -2.0:
			_before.spawn(FxRecipes.R.HIT_WALL, Vector2(b.at.x, 0.0), 0.9, -PI * 0.5, Color.WHITE)
			_bolts.remove_at(i)
		elif absf(b.at.x) > _half + 150.0:
			_bolts.remove_at(i)
	if _fire.is_empty():
		return
	var mouth: Vector2 = _world.to_local(_rig.muzzle_at())
	for a in _fire:
		var b: Bolt = _shot_at(mouth, deg_to_rad(float(a)))
		match _kind:
			"fire":
				if tier == 2:
					b.speed = 215.0          # 줄지어 날아가는 것이 보이게 더 천천히 보낸다
				for n in _targets().size():
					b.hits.append([float(_targets()[n]) - 5.0, n])
			"seek":
				b.speed = 300.0
				b.goal = Vector2(float(_targets()[0]) - 4.0, -33.0)
				b.hits = [[b.goal.x, 0]]
			"fan":
				b.speed = 560.0
	_fire = []

# 대시 잔상. 지금 자세 그대로 하늘색 실루엣을 남긴다(AgentRig.leave_ghost 와 같은 그림이고, 시간만 무대의 것을 쓴다).
func _leave_ghost() -> void:
	var g := MeshInstance2D.new()
	g.mesh = _rig.body.mesh
	var m: ShaderMaterial = _rig.mat.duplicate() as ShaderMaterial
	m.set_shader_parameter("solid", Color(Fx.DASH_SKY, 0.88))
	m.set_shader_parameter("edge_col", Color(Fx.DASH_SKY, 0.0))
	g.material = m
	_trail.add_child(g)
	g.position = _body.position
	g.scale = _rig.scale
	_ghosts.append([g, 0.0])

func _fade_ghosts(dt: float) -> void:
	for i in range(_ghosts.size() - 1, -1, -1):
		var e: Array = _ghosts[i]
		e[1] = float(e[1]) + dt
		var g: MeshInstance2D = e[0]
		var left: float = 1.0 - float(e[1]) / 0.24
		if left <= 0.0:
			g.queue_free()
			_ghosts.remove_at(i)
		else:
			g.modulate.a = 0.50 * left

# ── 그리기 ────────────────────────────────────────────────

# 과녁이 선 자리(게임의 거리). 관통은 둘을 나란히 세운다.
func _targets() -> Array:
	if _kind == "seek":
		return [minf(_half - 26.0, 82.0)]
	if _kind != "fire":
		return []
	return [minf(_half - 26.0, 68.0)] if tier < 3 else [10.0, minf(_half - 24.0, 72.0)]

# 하트가 모두 몇 칸인가. 마지막 하나가 새로 켜진다.
func _hearts() -> int:
	return 5 if tier >= 2 else 4

func _heart_at(i: int) -> Vector2:
	return Vector2((float(i) - (_hearts() - 1) * 0.5) * HEART, -68.0)

func _new_heart() -> float:
	return _over(0.45, 0.75) * (1.0 - _over(3.1, 3.5))

# 벽과 바닥과 놓인 물건. 모두 한 그림판에서 나와 한 번에 그려진다.
func _draw() -> void:
	var s: float = size.y / TALL
	var src: Rect2 = SteelSheet.AT["stage"][0]
	src = Rect2(src.position / SteelSheet.DOTS, src.size / SteelSheet.DOTS)
	var wide: float = minf(size.x / s, src.size.x)
	src = Rect2(src.position + Vector2((src.size.x - wide) * 0.5, 0.0), Vector2(wide, src.size.y))
	var dim: float = _over(0.50, 0.54) * (1.0 - _over(0.90, 1.05)) if _kind == "slow" else 0.0      # 시간이 느려진 동안 둘레가 푸르게 가라앉는다
	draw_texture_rect_region(SteelBox.sheet(), Rect2(Vector2.ZERO, size), src, tint.lerp(Color(0.46, 0.60, 0.86), dim * 0.7))
	if _world == null:
		return
	var ground: Vector2 = _world.position
	match _kind:
		"fire", "seek":
			# 과녁의 한가운데가 총구와 같은 높이에 온다. 맞으면 받침을 축으로 떤다
			var part: Rect2 = SteelSheet.AT["target"][0]
			var half: Vector2 = part.size / SteelSheet.DOTS
			var spots: Array = _targets()
			for n in spots.size():
				var hit: float = float(_struck[n])
				var turn: float = (0.10 if id == "fire_boost" and tier == 1 else 0.07) * sin(hit * 40.0) * exp(-hit * 6.0)
				draw_set_transform(ground + Vector2(float(spots[n]) * _k, 0.0), turn, Vector2.ONE * _k * 33.0 / 59.0)
				draw_texture_rect_region(SteelBox.sheet(), Rect2(Vector2(-21.0, -100.0), half), Rect2(part.position / SteelSheet.DOTS, half))
			draw_set_transform(Vector2.ZERO)
		"hearts":
			var tray: Vector2 = Vector2(HEART * _hearts() + 24.0, 66.0) * s
			draw_style_box(SteelBox.of("slab"), Rect2(ground + Vector2(0.0, -68.0 * s) - tray * 0.5, tray))
			for i in _hearts():
				var at: Vector2 = ground + _heart_at(i) * s
				var fresh: bool = i == _hearts() - 1
				SteelBox.stamp(self, "heart" if fresh else "heart_on", at, Color.WHITE, s)
				if fresh and _new_heart() > 0.0:
					SteelBox.stamp(self, "heart_on", at, Color(1.0, 1.0, 1.0, _new_heart()), s)
		"revive":
			# 벽에 달린 체력 표시. 마지막 한 칸이 꺼졌다가, 단계만큼 다시 켜진다
			var n: int = mini(tier, 2)
			var box: Rect2 = Rect2(ground + Vector2(34.0, -112.0) * s, Vector2(104.0, 40.0) * s)
			draw_style_box(SteelBox.of("slot"), box)
			for i in 3:
				var lit: float = (_over(1.08, 1.22) if i < n else 0.0) * (1.0 - _over(3.2, 3.38))
				if i == 0:
					lit = maxf(lit, 1.0 - _over(0.36, 0.46) + _over(3.2, 3.38))
				var at: Vector2 = box.get_center() + Vector2((i - 1) * 31.0 * s, 0.0)
				SteelBox.stamp(self, "heart", at, Color.WHITE, 0.66 * s)
				if lit > 0.0:
					SteelBox.stamp(self, "heart_on", at, Color(1.0, 1.0, 1.0, minf(1.0, lit)), 0.66 * s)
		"gem":
			var foot: Vector2 = Vector2(96.0 * s, maxf(36.0 * s, 36.0))
			draw_style_box(SteelBox.of("slab"), Rect2(ground - Vector2(foot.x * 0.5, foot.y - 4.0 * s), foot))

func _draw_air(ci: Node2D) -> void:
	for e in _bolts:
		var b: Bolt = e
		var past: float = b.gone + 4.0
		for i in range(b.path.size() - 1, -1, -3):
			Fx.shape(ci, FxRecipes.K_DISC, b.path[i], Vector2(1.7, 1.7), Color(Fx.PLAYER_SHOT, 0.60 * float(i + 1) / b.path.size()))
		ci.draw_set_transform(b.at, b.angle, Vector2.ONE)
		if b.foe:
			# 닿은 뒤에는 꼬리가 마저 따라 들어온다
			Fx.shape(ci, FxRecipes.K_EBOLT, Vector2(-12.0, 0.0), Vector2(28.0, 12.0), Color(Fx.ENEMY_SHOT, 1.0 - maxf(0.0, b.dead) * 9.0), clampf(minf(past, 36.0 - maxf(0.0, b.dead) * FOE) / 36.0, 0.0, 1.0))
		elif b.dead < 0.0:
			var boost: int = tier if id == "fire_boost" else 0
			var tail: float = [0.0, 0.20, 0.80, 1.0][boost]
			if boost > 0:
				ci.draw_set_transform(b.at, b.angle, Vector2(1.10, 1.10))
			Fx.shape(ci, FxRecipes.K_BOLT, Vector2(-20.0, 0.0), Vector2(36.0, 10.0), Color(1.0, 0.80, 0.24) if boost > 0 else Fx.PLAYER_SHOT, minf(36.0 + 16.0 * tail, past) / Bullet.TAIL_MAX, 1 if boost >= 3 else 0)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	match _kind:
		"throw":
			for e in _throws():
				_draw_nade(ci, float((e as Array)[0]), (e as Array)[1])
		"barrier":
			var whole: float = _whole()
			if whole > 0.0:
				_shell(ci, lerpf(1.9, 1.0, whole) + 0.03 * sin(_t / _long * TAU * 2.0), 0.55 * minf(1.0, whole * 1.6), Color(0.62, 0.90, 1.0, 1.5), fposmod(_t / _long * 2.0, 1.0))
		"hearts":
			if _new_heart() > 0.0:
				Fx.shape(ci, FxRecipes.K_GLOW, _heart_at(_hearts() - 1), Vector2(46.0, 40.0), Color(LIFE, 0.42 * _new_heart()))
		"gem":
			Fx.shape(ci, FxRecipes.K_GLOW, Vector2(0.0, -64.0), Vector2(58.0, 50.0), Color(Fx.XP_GREEN, 0.30))
			Fx.shape(ci, FxRecipes.K_GEM, Vector2(0.0, -64.0 + 2.0 * sin(TAU * _t / _long)), Vector2(30.0, 30.0), Fx.XP_GREEN, clampf(_t / 0.9, 0.0, 1.0))
	if _pop < 0.26:
		var u: float = _pop / 0.26
		_shell(ci, lerpf(1.05, 1.9, 1.0 - (1.0 - u) * (1.0 - u)), 0.62 * (1.0 - u), Color(0.70, 0.92, 1.0, 1.5), u)

func _shell(ci: Node2D, big: float, a: float, col: Color, flow: float) -> void:
	Fx.shape(ci, FxRecipes.K_BUBBLE, _body.position + MID + Vector2(0.0, -1.0), Vector2(25.0, 34.0) * big, Color(col.r, col.g, col.b, col.a * a * (1.0 if GameState.screen_fx_enabled else 0.5)), flow, 5)

# 날아가는 것과, 던지기 전에 보이는 길. 길의 점은 싸울 때 조준하면 나오는 것과 같다.
func _draw_nade(ci: Node2D, from: float, to: Vector2) -> void:
	var t: float = _t - from
	var seen: float = _over(_long - 0.35, _long - 0.10) if t >= FLY else 1.0
	for i in range(2, 21, 2):
		var at: float = 0.0225 * float(i)
		if t < FLY and at < t:
			continue
		Fx.shape(ci, FxRecipes.K_DISC, _nade_at(to, at), Vector2(2.6, 2.6), Color(1.0, 0.72, 0.32, 0.50 * (seen if from == 0.0 or t >= 0.0 else 0.0)))
	if t < 0.0 or t >= FLY:
		return
	var here: Vector2 = _nade_at(to, t)
	var way: Vector2 = here - _nade_at(to, t - 0.01)
	ci.draw_set_transform(here, way.angle(), Vector2.ONE)
	Fx.shape(ci, FxRecipes.K_STREAK, Vector2(-14.0, 0.0), Vector2(14.0, 4.5), Color(1.0, 0.74, 0.34, 0.42))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Fx.shape(ci, FxRecipes.K_ORB, here, Vector2(18.0, 18.0), Color(1.0, 0.72, 0.26), 0.7)
