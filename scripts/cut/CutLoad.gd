class_name CutLoad
extends AnimatableBody2D

# 천장의 레일에 쇠줄로 매달린 화물 추 하나. 누가 쥐고 있는지(who)에 따라 움직임이 다르다. 접속함이 있는 추(CutWeight)와 혼자 선 추가 같은 몸을 쓴다.
#
#   NONE  등이 꺼진 채 멎어 있다. 몸은 그대로 단단해서 딛고 있던 요원이 떨어지거나 끼지 않는다.
#   OLD   높이 매달려 있다가, 요원이 밑으로 들어오면 덜컹거린 다음 떨어진다. 바닥에 잠깐 있다가 도로 올라간다. 경비를 보고는 떨어지지 않고,
#         경비는 덜컹거리는 추의 밑에서 비켜선다(Peril).
#   OURS  낮게 매달려 있다가 밑을 지나는 적 위로 떨어진다. 요원이 딛고 서면 위로 올려 주고, 요원이 밑에 있거나 타고 있으면 떨어지지 않는다.
#
# 요원이 끊기로 한 추(burnt)는 접속함을 쏘면 합선으로 쇠줄이 끊어진다. 한 번 떨어져 밑에 있던 적을 깔고, 그 자리에 디딤돌로 남는다.
#
# 몸의 가운데가 노드의 자리다. 그림의 앞면과 판정이 같은 크기이고, 떨어지는 동안 몸이 쓸고 지나간 자리에 있던 것이 깔린다.

const PAGE: String = "weight"
const BODY := Vector2(104.0, 56.0)
const DEEP: float = 44.0
const RAIL: float = 488.0                # 레일의 가운데가 바닥에서 이만큼 위에 있다. 방의 화면 맨 위에 걸린다
const CART: float = RAIL - 9.0           # 대차가 매달린 레일의 밑면
const HIGH: float = 366.0                # 옛 VEIL 이 들고 있을 때 밑면의 높이(바닥에서)
const LOW: float = 95.0                  # 우리 VEIL 이 들고 있을 때. 밑으로 걸어 지나갈 수 있고, 두 번 뛰면 올라선다
const LIFT: float = 240.0                # 요원을 태우고 올라가는 높이를 적지 않았을 때 윗면의 높이
const NOTICE: float = 34.0               # 옛 VEIL 은 추의 옆면에서 이만큼 밖까지 본다
const EARLY: float = 290.0               # 앞질러 떨어지는 추는 달려오는 요원이 이만큼 앞에 왔을 때 알아챈다
const TRIP: float = 48.0                 # 적이 추의 가운데에서 이만큼 안에 들어오면 떨어뜨린다
const REACH: float = 62.0                # 우리 VEIL 은 이만큼까지 본다. 추의 옆면에 걸친 적도 놓치지 않는다
const FLAT: float = 48.0                 # 요원은 가운데에서 이만큼 안에 있을 때만 다친다. 그 밖에서는 옆으로 밀려나기만 한다
const WAVE: float = 96.0                 # 이어받는 순간에는 여기까지 온 적도 친다. 바닥을 때린 충격이 닿는 거리와 같다
const WARN: float = 0.6
const DROP: float = 0.2                  # 높은 데서 바닥까지 떨어지는 시간. 낮은 데서는 그만큼 짧다
const STAY: float = 0.8
const AGAIN: float = 1.8                 # 우리 VEIL 이 감아올린 다음 다시 떨어뜨리기까지. 그사이에 다른 적은 지나간다
const CLEAR: float = 22.0                # 경비가 추의 옆면에서 이만큼 떨어져 선다. 몸의 반 너비다
const REEL_V: float = 420.0              # 감아올리는 빠르기
const RIDE_V: float = 230.0
const PULL: float = 1500.0
const ROLL_V: float = 330.0              # 레일을 따라 구르는 빠르기
const HURT: int = 2                      # 정예와 방패병이 다치는 정도. 나머지는 쓰러진다
const SHOOK: float = 1.5                 # 깔리고도 쓰러지지 않은 적이 정신을 못 차리는 시간. 방패도 내려가 있다
const JOLT: float = 0.8                  # 곁에서 충격을 받은 적이 비틀거리는 시간
const EDGE: float = 14.0                 # 요원의 반 너비
const HEELS: float = 20.0                # 내내 달린 요원은 추가 떨어질 때 적어도 이만큼은 벗어나 있다
const ROPED: float = 78.0                # 구르는 추가 줄을 타고 내려오는 적에게서 비켜 서는 거리
const LINK: float = 48.0                 # 쇠줄 그림 한 토막의 길이

enum Who { NONE, OLD, OURS }
enum S { HANG, SHAKE, FALL, DOWN }

static var _ropes: Array[ArrayMesh] = []                 # 길이가 다른 쇠줄. 추가 오르내리면 갈아 끼운다

var stage: CutStage = null
var who: int = Who.NONE
var st: int = S.HANG
var ground: float = 600.0                # 레일의 높이를 재는 바닥
var high: float = HIGH                   # 높이 매달려 있을 때 밑면의 높이. 그 밑에서 높이 뛰는 방에서는 더 올려 둔다
var lift: float = 0.0                    # 요원을 태우고 올라가 멈추는 윗면의 y
var early: bool = false                  # 앞질러 떨어지는 추인가
var _rest: float = 0.0                   # 다시 떨어뜨릴 수 있을 때까지
var burnt: bool = false                  # 합선으로 쇠줄이 끊어졌다
var span := Vector2.ZERO                 # 이어받은 다음 레일을 따라 구르는 범위. 비어 있으면 제자리에 있다
var lead: float = 0.0                    # 요원의 앞에서 이만큼 떨어진 자리를 지킨다
var berth := Vector2.ZERO                # 칠 적이 없을 때 머무는 범위. 추마다 조금씩 어긋나서 레일 끝에 한데 몰리지 않는다
var heat: float = 0.0                    # 등의 세기(0~1)
var _t: float = 0.0
var _v: float = 0.0                      # 오르내리는 빠르기
var _roll: float = 0.0
var _from: float = 0.0
var _land: float = 600.0                 # 이번에 내려앉을 바닥
var _wide: bool = false                  # 이어받는 순간의 한 번인가
var _rode: float = 9.0                   # 요원이 마지막으로 딛고 선 뒤 흐른 시간
var _done: Array = []                    # 이번에 떨어지며 이미 친 적의 번호들
var _home: float = 0.0
var _body: MeshInstance2D = null
var _rope: MeshInstance2D = null
var _cart: MeshInstance2D = null
var _shade: MeshInstance2D = null
var _light: Node2D = null
var _shown := Vector2i(-1, -1)

static func of(s: CutStage, x: float, floor_y: float, top: float = INF, up: float = HIGH) -> CutLoad:
	var w := CutLoad.new()
	w.stage = s
	w.high = up
	w.ground = floor_y
	w._land = floor_y
	w._home = x
	w.lift = minf(top, floor_y - LIFT) if is_finite(top) else floor_y - LIFT
	w.position = Vector2(x, floor_y - up - BODY.y * 0.5)
	w.sync_to_physics = false
	w.collision_layer = 1
	w.collision_mask = 0
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = BODY
	c.shape = r
	w.add_child(c)
	return w

func _ready() -> void:
	add_to_group("cut_load")                # VEIL 의 말이 가리킬 때 찾는 이름(StageSubtitles.KINDS)
	z_index = -1
	if BakedDevice.here(PAGE):
		_rope = BakedDevice.blank(self, -2, "Rope")
		_body = BakedDevice.blank(self, 0, "Body")
		_cart = BakedDevice.blank(get_parent(), -2, "Cart")
		_cart.position = Vector2(position.x, ground - CART)
		tree_exiting.connect(_cart.queue_free)
	if BakedDevice.here("common"):
		var b := BakedDevice.new()
		b.shade(Vector2.ZERO, BODY.x * 0.60, 9.0, 0.78, 1.0)
		_shade = b.commit(get_parent(), -1, "Shade")
		tree_exiting.connect(_shade.queue_free)
	_light = Fx.canvas(self, _paint, 1)
	_dress()

# ─── 자리 ───

func top() -> float:
	return position.y - BODY.y * 0.5

func bottom() -> float:
	return position.y + BODY.y * 0.5

# 이 x 에서 추가 내려앉을 바닥. 제자리에 있는 추의 밑에는 발판이 없다. 구르는 추는 발판 위에 온전히 올라앉거나 온전히 비켜 선 자리에서만 떨어진다.
func floor_at(x: float) -> float:
	if span == Vector2.ZERO:
		return ground
	var best: float = ground
	for one: Dictionary in MapData.get_layout(GameState.current_route_id).get("platforms", []):
		var at: Vector2 = one["pos"]
		var half: float = float(one["w"]) * 0.5
		if absf(at.x - x) <= half - BODY.x * 0.5 + 6.0:
			best = minf(best, at.y - 12.0)
		elif absf(at.x - x) < half + BODY.x * 0.5 + 4.0:
			return INF
	return best

func _agent() -> Player:
	return stage.agent()

# 요원이 추를 딛고 있는가.
func ridden() -> bool:
	return _rode < 0.35

func _aboard(p: Player) -> bool:
	return p.is_on_floor() and absf(p.global_position.y - top()) < 12.0 and absf(p.global_position.x - position.x) < BODY.x * 0.5 + EDGE

# 적이 추의 밑에 있는가. later 를 주면 그만큼 뒤에 와 있을 자리로 본다. 벨트에 실려 오는 적도 맞는다.
func _under(e: Enemy, half: float, low: float, later: float = 0.0) -> bool:
	var x: float = e.global_position.x
	if later > 0.0 and absf(x - position.x) < 400.0:
		x += (e.velocity.x + (ConveyorBelt.flow_at(get_tree(), x) if absf(e.global_position.y - ground) < 12.0 else 0.0)) * later
	return absf(x - position.x) <= half and e.global_position.y > bottom() - 8.0 and e.global_position.y <= low + 24.0

func _fits(e: Enemy) -> bool:
	return not e.harmless and not e.has_meta("avoid_only") and e.on_screen()

# 요원이 추의 밑이나 바로 곁에 있는가. 그러면 우리 VEIL 은 떨어뜨리지 않는다. 달려 들어오는 중이면 떨어지는 동안 올 자리까지 본다.
func _spares(p: Player) -> bool:
	if p.global_position.y < top() + 24.0:
		return false
	var room: float = BODY.x * 0.5 + EDGE + 12.0
	return absf(p.global_position.x - position.x) < room or absf(p.global_position.x + p.velocity.x * 0.22 - position.x) < room

# 이어받으면 맡을 적인가(CutRoom.covers).
func covers(e: Enemy) -> bool:
	if span != Vector2.ZERO:
		return e.global_position.x > span.x - 40.0 and e.global_position.x < span.y + 40.0 and not e.behavior.flies
	return _under(e, WAVE, ground)

# ─── 매 틱 ───

func belong(to: int) -> void:
	who = to
	if who != Who.OLD and st == S.SHAKE:
		st = S.HANG

# 합선이 케이블을 타고 대차까지 왔다. 잠깐 덜컹거린 다음 쇠줄이 끊어진다. 떨어지는 중이거나 바닥에 있던 추는 거기에 그대로 눕는다.
func snap_off() -> void:
	burnt = true
	if st != S.HANG:
		return
	_wide = true
	_land = ground
	_shake()

# 이어받는 순간. 밑에 적이 있으면 그 자리에서 떨어진다.
func greet() -> void:
	belong(Who.OURS)
	heat = 1.0
	_land = floor_at(position.x)
	if st == S.HANG and is_finite(_land) and not _spares(_agent()) and stage.foes().any(func(e: Enemy) -> bool: return _fits(e) and _under(e, WAVE, _land)):
		_wide = true
		_fall()

func step(delta: float) -> void:
	_t += delta
	var p: Player = _agent()
	_rode = 0.0 if _aboard(p) else _rode + delta
	_rest = maxf(0.0, _rest - delta)
	if who == Who.OLD and st != S.HANG and not burnt:
		Peril.mark(self, position.x - BODY.x * 0.5 - CLEAR, position.x + BODY.x * 0.5 + CLEAR, ground)
	match st:
		S.HANG:
			_hang(p, delta)
		S.SHAKE:
			if _t >= WARN:
				_fall()
		S.FALL:
			_come_down(p)
		S.DOWN:
			_v = 0.0
			_push_off(delta)
			if _t >= STAY and who != Who.NONE and not _loaded():
				st = S.HANG
				_rest = AGAIN
				if _near():
					SfxPlayer.play_at("weight_hoist", global_position, -4.0)
	var lit: bool = who != Who.NONE or (burnt and st in [S.SHAKE, S.FALL])
	heat = move_toward(heat, {S.HANG: 0.35, S.SHAKE: 1.0, S.FALL: 1.0, S.DOWN: 0.7}[st], delta * 4.0) if lit else 0.0
	_dress()

func _hang(p: Player, delta: float) -> void:
	var to: float = position.y
	var fast: float = REEL_V
	if who == Who.OLD:
		to = ground - high - BODY.y * 0.5
	elif who == Who.OURS and ridden():
		to = lift + BODY.y * 0.5
		fast = RIDE_V
	elif who == Who.OURS:
		to = ground - (LOW if span == Vector2.ZERO else high) - BODY.y * 0.5
	_v = move_toward(_v, clampf((to - position.y) * 7.0, -fast, fast), PULL * delta)
	if absf(to - position.y) < 0.4 and absf(_v) < 8.0:
		position.y = to
		_v = 0.0
	else:
		position.y += _v * delta
		_clear_path(p)
	_push_off(delta)
	if who == Who.OURS and span != Vector2.ZERO:
		if position.y < to + 30.0:
			_follow(p, delta)
		else:                            # 낮은 데서 구르면 발판의 옆구리를 뚫고 지나간다. 다 감아올린 다음에 구른다
			_roll = 0.0
	if stage.quiet() or who == Who.NONE or (who == Who.OLD and position.y > to + 24.0):
		return
	if who == Who.OLD:
		if _seen(p):
			_shake()
		return
	if ridden() or _spares(p) or _rest > 0.0:
		return
	_land = floor_at(position.x)
	if not is_finite(_land) or bottom() > _land - 60.0:
		return
	for e in stage.foes():
		if _fits(e) and not e.reels and _under(e, REACH, _land, DROP * 0.5) and not (_volatile(e) and p.global_position.distance_to(e.global_position) < _blast_of(e) + 30.0):
			_fall()
			return
	if span == Vector2.ZERO:
		Peril.mark(self, position.x - REACH - CLEAR, position.x + REACH + CLEAR, _land, true)

# 옛 VEIL 이 요원을 보았는가. 앞질러 떨어지는 추는 달려오는 요원을 멀리서부터 본다.
# 멈추지 않고 달리는 요원은 추가 떨어질 때 이미 벗어나 있어야 한다. 그래서 벨트를 거슬러 느리게 지나가는 요원에게는 그만큼 늦게 떨어진다. 늘 발뒤꿈치에 떨어진다.
func _seen(p: Player) -> bool:
	if p.global_position.y < bottom() or p.global_position.y > ground + 24.0:
		return false
	var dx: float = position.x - p.global_position.x
	var fast: float = absf(p.velocity.x)
	if early and absf(dx) < EARLY and dx * p.velocity.x > 0.0 and absf(dx) - fast * (WARN + DROP) > BODY.x * 0.5 + EDGE:
		return true
	if fast < 50.0:
		return absf(dx) < BODY.x * 0.5 + EDGE
	return absf(dx) < BODY.x * 0.5 + NOTICE and fast * (WARN + DROP) - dx * signf(p.velocity.x) > BODY.x * 0.5 + EDGE + HEELS

func _shake() -> void:
	st = S.SHAKE
	_t = 0.0
	if _near():
		SfxPlayer.play_at("weight_hoist", global_position, -2.0, 1.5)
		Fx.spark_shower(stage.host, Vector2(position.x - 18.0, ground - CART + 20.0), 0.5)

func _fall() -> void:
	st = S.FALL
	_t = 0.0
	_v = 0.0
	_from = position.y
	_done.clear()
	if who == Who.OLD:
		_land = ground
	if burnt:
		if _rope != null:
			_rope.visible = false
		SfxPlayer.play_at("weight_hoist", global_position, 0.0, 1.9)
		Fx.spark_shower(stage.host, Vector2(position.x, ground - CART + 14.0), 1.6, CutStage.HOT)

func _come_down(p: Player) -> void:
	var to: float = _land - BODY.y * 0.5
	var long: float = DROP * sqrt(clampf((to - _from) / HIGH, 0.1, 1.0))
	var u: float = clampf(_t / long, 0.0, 1.0)
	position.y = lerpf(_from, to, u * u)
	_crush(p)
	if u < 1.0:
		return
	st = S.DOWN
	_t = 0.0
	_thud()
	_wide = false

# 몸이 쓸고 지나간 자리에 있던 것을 친다. 그린 앞면과 같은 너비이고, 윗면에 선 것은 깔리지 않는다.
func _crush(p: Player) -> void:
	var r := Rect2(position.x - BODY.x * 0.5, top() + 24.0, BODY.x, BODY.y - 24.0)
	var from: float = minf(_from + BODY.y * 0.5, r.position.y)
	r = r.merge(Rect2(r.position.x, from, BODY.x, 1.0))
	for e in stage.foes():
		if _done.has(e.get_instance_id()) or not _fits(e) or (who == Who.OLD and e.behavior.flies):
			continue
		var tall: float = 30.0 if e.behavior.flies else 54.0
		var low: float = e.global_position.y + (15.0 if e.behavior.flies else 0.0)
		if low < r.position.y or not Rect2(e.global_position.x - 16.0, low - tall, 32.0, tall).intersects(r):
			continue
		_done.append(e.get_instance_id())
		_hit(e)
	var feet: Vector2 = p.global_position
	if stage.quiet() or feet.y < top() + 24.0 or not Rect2(feet.x - EDGE, feet.y - 56.0, EDGE * 2.0, 56.0).intersects(r):
		return
	var hurt: bool = who == Who.OLD and absf(feet.x - position.x) < FLAT
	var way: float = aside(p, EDGE, 56.0, _solid())
	if hurt:
		p.take_hit(1, false, "화물 추")
	p.apply_knockback(Vector2(320.0 * way, -160.0), 0.2)

func _solid() -> Rect2:
	return Rect2(position.x - BODY.x * 0.5, top(), BODY.x, BODY.y)

func _hit(e: Enemy) -> void:
	var mine: bool = who == Who.OURS or burnt
	var at: Vector2 = e.global_position
	var blast: float = _blast_of(e) if _volatile(e) else 0.0
	var tough: bool = e.elite or e.behavior.id == "shield"
	CutStage.strike(e, HURT if tough else maxi(e.hp, HURT), 0, mine)
	if not e.dead:
		aside(e, 18.0, 54.0, Rect2(position.x - BODY.x * 0.5, top(), BODY.x, _land - top()))
		e.dazzle(SHOOK, e.global_position.x + float(e.dir))
	elif blast > 0.0:
		_blow(at, blast)

# 폭탄병은 깔리면 제 폭탄이 터진다. 그 곁에 있던 적도 함께 쓰러진다. 옛 VEIL 이 떨어뜨린 것이면 요원도 다친다.
func _volatile(e: Enemy) -> bool:
	return e.behavior.id == "bomber"

func _blast_of(e: Enemy) -> float:
	return BomberBehavior.ELITE_BLAST_RADIUS if e.elite else BomberBehavior.BLAST_RADIUS

func _blow(at: Vector2, far: float) -> void:
	SfxPlayer.play_at("enemy_bomber_explode", at)
	Fx.explosion(stage.host, at, far)
	for e in stage.foes():
		if e.global_position.distance_to(at) <= far and _fits(e) and not _done.has(e.get_instance_id()):
			_done.append(e.get_instance_id())
			var chain: bool = _volatile(e)
			CutStage.strike(e, HURT if e.elite or e.behavior.id == "shield" else maxi(e.hp, HURT), 0, who == Who.OURS)
			if chain and e.dead:
				_blow(e.global_position, _blast_of(e))
	var p: Player = _agent()
	if who == Who.OLD and p.global_position.distance_to(at) <= far:
		p.take_hit(BomberBehavior.BLAST_DAMAGE, false, "자폭병")

# 바닥을 때렸다. 이어받는 순간에는 충격이 옆으로도 번져 곁의 적이 비틀거린다.
func _thud() -> void:
	var at := Vector2(position.x, _land)
	for e in stage.foes():
		if _wide and _fits(e) and not e.behavior.flies and not e.reels and absf(e.global_position.x - at.x) <= WAVE and absf(e.global_position.y - at.y) < 24.0:
			e.dazzle(JOLT, e.global_position.x + float(e.dir))
	if not _near():
		return
	SfxPlayer.play_at("bomb_explode", at, -3.0 if _wide else -6.0, 0.95 if who == Who.OURS else 0.85, "boss_slam")
	Fx.shockwave(stage.host, at, WAVE if _wide else 76.0, CutCable.CYAN if who == Who.OURS else Color(1.0, 0.72, 0.45))
	Fx.rubble(stage.host, at, 0.8)
	for side: float in [-1.0, 1.0]:
		Fx.land_dust(stage.host, at + Vector2(side * BODY.x * 0.5, 0.0), 0.9)
	stage.quake(5.0 if _wide else 3.5, 0.18)

# ─── 다른 몸과 부딪히지 않게 ───

# 오르내리는 추의 길에 요원이 끼지 않게 비켜 세운다. 내려오는 추가 바닥 가까이까지 오는 일은 떨어질 때뿐이라 여기서는 머리를 누르는 일만 막는다.
func _clear_path(p: Player) -> void:
	if _v <= 0.0 or p.global_position.y < top() + 24.0:
		return
	if Rect2(p.global_position.x - EDGE, p.global_position.y - 56.0, EDGE * 2.0, 56.0).intersects(_solid()) and p.is_on_floor():
		aside(p, EDGE, 56.0, _solid())

# 바닥에 내려앉은 추에 적이 올라섰는가. 그러면 감아올리지 않고 내려설 때까지 기다린다.
func _loaded() -> bool:
	return stage.foes().any(func(e: Enemy) -> bool: return _atop(e))

func _atop(e: Enemy) -> bool:
	return not e.behavior.flies and absf(e.global_position.y - top()) < 10.0 and absf(e.global_position.x - position.x) < BODY.x * 0.5 + 18.0

# 추에 올라선 적은 가까운 쪽으로 미끄러져 내려간다. 매달려 있는 추에 뛰어오른 적도 그렇다.
# 쇠줄이 끊어져 다시는 움직이지 않는 추는 그냥 디딤돌이다. 넘어오려는 적을 밀어내면 그 모서리에서 영영 버둥거린다.
func _push_off(delta: float) -> void:
	if burnt:
		return
	for e in stage.foes():
		if _atop(e):
			e.global_position.x += (1.0 if e.global_position.x >= position.x else -1.0) * 90.0 * delta

# 몸이 r 에 걸친 b 를 가까운 옆으로 옮긴다. 그쪽이 막혔으면 반대쪽이다. 옮긴 쪽을 돌려준다.
static func aside(b: CharacterBody2D, half: float, tall: float, r: Rect2) -> float:
	var at: Vector2 = b.global_position
	var way: float = 1.0 if at.x >= r.get_center().x else -1.0
	for s: float in [way, -way]:
		var to := Vector2(r.get_center().x + s * (r.size.x * 0.5 + half + 1.5), at.y)
		var q := PhysicsShapeQueryParameters2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(half * 2.0 - 2.0, tall - 8.0)
		q.shape = shape
		q.transform = Transform2D(0.0, to + Vector2(0.0, -tall * 0.5 - 1.0))
		q.collision_mask = 1
		q.exclude = [b.get_rid()]
		if b.get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty():
			b.global_position.x = to.x
			return s
	b.global_position.x = r.get_center().x + way * (r.size.x * 0.5 + half + 1.5)
	return way

# ─── 레일을 따라 구르기 ───

# 요원의 앞을 지키며 따라간다. 떨어질 만한 적이 앞에 있으면 그 위로 간다.
func _follow(p: Player, delta: float) -> void:
	var to: float = clampf(p.global_position.x + lead, berth.x, berth.y)
	var best: float = 260.0
	for e in stage.foes():
		var far: float = absf(e.global_position.x - to)
		if far < best and _fits(e) and not e.behavior.flies and not e.reels and e.global_position.x > span.x - 30.0 and e.global_position.x < span.y + 30.0 and not _taken(e):
			best = far
			to = clampf(e.global_position.x + e.velocity.x * 0.15, span.x, span.y)
	for other: CutLoad in _mates():
		if absf(other.position.x - to) < BODY.x + 16.0 and absf(other.position.x - to) < absf(position.x - to):
			to = other.position.x + signf(position.x - other.position.x + 0.01) * (BODY.x + 16.0)
	for e in stage.foes():
		if _roping(e) and absf(e.global_position.x - to) < ROPED:
			to = clampf(e.global_position.x + signf(position.x - e.global_position.x + 0.01) * ROPED, span.x, span.y)
	_roll = move_toward(_roll, clampf((to - position.x) * 6.0, -ROLL_V, ROLL_V), 1400.0 * delta)
	var next: float = position.x + _roll * delta
	for e in stage.foes():
		var gap: float = absf(position.x - e.global_position.x)
		if _roping(e) and gap >= ROPED - 6.0 and absf(next - e.global_position.x) < ROPED - 6.0:
			_roll = 0.0
			return
	for other: CutLoad in _mates():
		if absf(next - other.position.x) < BODY.x + 8.0 and absf(next - other.position.x) < absf(position.x - other.position.x):
			_roll = 0.0
			return
	position.x = next

# 줄을 타고 추의 높이를 지나 내려오는 적인가. 추가 길을 비켜 주지 않으면 그 위에 내려앉는다.
func _roping(e: Enemy) -> bool:
	return not e.behavior.flies and not e.is_on_floor() and e.global_position.y - 56.0 < bottom()

func _mates() -> Array:
	return get_parent().get_children().filter(func(n: Node) -> bool: return n is CutLoad and n != self and (n as CutLoad).span != Vector2.ZERO)

# 다른 추가 이미 그 적의 위에 있는가.
func _taken(e: Enemy) -> bool:
	return _mates().any(func(o: CutLoad) -> bool: return absf(o.position.x - e.global_position.x) < absf(position.x - e.global_position.x))

# ─── 그림 ───

# 이 추의 소리가 요원에게 들릴 만한가.
func _near() -> bool:
	var v: Vector2 = stage.view_x()
	return position.x > v.x - 60.0 and position.x < v.y + 60.0

func tint() -> Color:
	if burnt and st in [S.SHAKE, S.FALL]:
		return CutStage.HOT
	return [Color(0.05, 0.05, 0.06), CutCable.VIOLET, CutCable.CYAN][who]

func _dress() -> void:
	if _shade != null:
		_shade.position = Vector2(position.x, floor_under() + 1.0)
		var near: float = 1.0 - clampf((_shade.position.y - bottom()) / HIGH, 0.0, 1.0)
		_shade.modulate.a = 0.30 + 0.50 * near + (0.5 * clampf(_t / WARN, 0.0, 1.0) if st == S.SHAKE else (0.4 if st == S.FALL else 0.0))
	if _body == null:
		queue_redraw()
		return
	var lit := Vector2i(who, int(roundf(heat * 8.0)))
	if lit != _shown:
		_shown = lit
		var o: Dictionary = {"own": tint(), "gain": 0.45 + 0.75 * heat}
		BakedDevice.new().block({"front": "load_front", "left": "load_left", "right": "load_right", "top": "load_top", "bottom": "load_base"},
				Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -DEEP * 0.5)), Vector3(BODY.x, BODY.y, DEEP), o).into(_body)
		BakedDevice.new().part("load_cart", Vector2.ZERO, o).into(_cart)
	_body.position.x = sin(_t * 74.0) * 1.8 * clampf(_t / 0.15, 0.0, 1.0) if st == S.SHAKE else 0.0
	_cart.position.x = position.x
	var n: int = clampi(int(ceilf((top() - 31.0 - (ground - CART + 31.0)) / LINK)), 0, 9)
	_rope.mesh = _rope_of(n)
	_rope.position.x = _body.position.x * 0.5

func floor_under() -> float:
	var y: float = floor_at(position.x)
	return y if is_finite(y) else ground

# 고리와 그 위로 n 토막을 이은 쇠줄. 맨 위 토막의 남는 데는 대차와 레일의 뒤에 가린다.
func _rope_of(n: int) -> ArrayMesh:
	if _rope.material == null:
		_ropes.clear()
		_rope.material = BakedDevice.material_of(PAGE)
	while _ropes.size() <= n:
		var b := BakedDevice.new().part("load_hook", Vector2(0.0, -BODY.y * 0.5))
		if not _ropes.is_empty():
			b.column("load_rope", Vector2(0.0, -BODY.y * 0.5 - 31.0 - LINK * float(_ropes.size())), LINK * float(_ropes.size()))
		_ropes.append(b.mesh())
	return _ropes[n]

# 등에서 번지는 빛. 덜컹거리는 동안에는 추의 밑면에서 바닥까지 떨어질 자리만큼의 빛이 내려온다.
func _paint(ci: Node2D) -> void:
	if who == Who.NONE and heat <= 0.0:
		return
	var c: Color = tint()
	Fx.shape(ci, FxRecipes.K_GLOW, Vector2(0.0, -7.0), Vector2(70.0, 34.0), Color(c.r, c.g, c.b, 0.16 + 0.34 * heat))
	if (who == Who.OLD or burnt) and (st == S.SHAKE or st == S.FALL):
		var k: float = clampf(_t / 0.2, 0.0, 1.0) if st == S.SHAKE else 1.0
		var low: float = floor_under() - position.y
		var h: float = BODY.x * 0.5
		var y: float = BODY.y * 0.5
		if low > y + 1.0:
			ci.draw_polygon(PackedVector2Array([Vector2(-h, y), Vector2(h, y), Vector2(h, low), Vector2(-h, low)]),
					PackedColorArray([Color(c.r, c.g, c.b, 0.24 * k), Color(c.r, c.g, c.b, 0.24 * k), Color(c.r, c.g, c.b, 0.05 * k), Color(c.r, c.g, c.b, 0.05 * k)]))
		Fx.shape(ci, FxRecipes.K_GLOW, Vector2(0.0, low - 2.0), Vector2(h + 10.0, 13.0), Color(c.r, c.g, c.b, 0.75 * k))

func _process(_delta: float) -> void:
	_light.queue_redraw()

func _draw() -> void:
	if _body != null:
		return
	draw_line(Vector2(0.0, ground - RAIL - position.y), Vector2(0.0, -BODY.y * 0.5), Color(0.36, 0.39, 0.45), 4.0)
	draw_rect(Rect2(-BODY * 0.5, BODY), Color(0.30, 0.32, 0.37))
	draw_rect(Rect2(-BODY.x * 0.5, -BODY.y * 0.5, BODY.x, 5.0), Color(0.72, 0.55, 0.14))
	draw_rect(Rect2(-24.0, -11.0, 48.0, 8.0), tint())
