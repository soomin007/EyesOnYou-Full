class_name NightBlasts
extends Node2D

# 어두운 방에서 터지는 것(docs/design/dark_rooms.md 의 격리 병동). 방의 자료에 자폭병이나 방패병("kind")이 있을 때만 StageNight 가 하나 만든다.
#   자료를 읽어 그 종류의 적을 세우고, 어두운 방의 행동(NightBomber, NightShield)으로 갈아 끼운다
#   소리를 쫓는 자폭병이 어디에서 언제 터지는지 바닥에 그린다. 반원은 휩쓸리는 범위 그대로이고, 바닥의 띠가 다 차면 터진다
#   터지면 둘레에 선 경비를 방탄조끼와 방패에 상관없이 쓰러뜨린다. 요원도 휩쓸린다
#   VEIL 의 조준에 보탠다. 자폭병이 들을 등은 경비보다 먼저 겨누고, 제 발로 경비에게 달려가는 자폭병은 겨누지 않는다

const KINDS: Dictionary = {"bomber": 3, "shield": 4, "sniper": 1, "drone": 2}      # 자료의 "kind" -> Enemy.EnemyType. 적지 않으면 순찰병이다
const RADIUS: float = BomberBehavior.BLAST_RADIUS         # 경비가 휩쓸리는 거리
const HURT: float = 86.0             # 요원이 다치는 거리. 반원에 걸치기만 한 것은 봐준다. 한 번 뛴 높이(104)가 이보다 높아서 터지는 자리를 뛰어넘을 수 있다
const APART: float = RADIUS + 20.0   # 요원이 이만큼 떨어져 있어야 그 등을 먼저 겨눈다
const FLING: Vector2 = Vector2(300.0, 400.0)      # 휩쓸린 몸이 날아가는 속도. 멀수록 덜 난다
const DOOMED: float = 1.5             # 터지기까지 이만큼 남았으면 그 자리의 경비는 겨누지 않는다
const HUSH: float = 0.10             # 휩쓸린 경비가 있을 때 화면이 멎는 시간
const RED: Color = Color(1.0, 0.27, 0.11)
const HOT: Color = Color(1.0, 0.62, 0.26)

var night: Node = null               # StageNight. 이름으로 부르면 스테이지와 함께 읽히는 묶음이 커진다(tools/load_order.py)
var felled: int = 0                  # 이 방에서 폭발에 쓰러진 경비의 수
var most: int = 0                    # 한 번에 가장 많이 쓰러진 수
var _bait: float = 0.0               # 깨면 자폭병이 올 등을 겨누고 있는 정도(0~1)
var _bait_at: Vector2 = Vector2.ZERO
var _bait_from: Vector2 = Vector2.ZERO

static func needed(plan: Dictionary) -> bool:
	return (plan.get("guards", []) as Array).any(func(d: Dictionary) -> bool: return ["bomber", "shield"].has(d.get("kind", "")))

static func give(host: Node, of: Node) -> NightBlasts:
	var b := NightBlasts.new()
	b.name = "NightBlasts"
	b.night = of
	host.add_child(b)
	return b

func _ready() -> void:
	z_index = 2
	material = Fx.material()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

# ─── 세우기 ───

static func type_of(d: Dictionary) -> int:
	return int(KINDS.get(str(d.get("kind", "")), 0))

static func kind_of(e: Enemy) -> String:
	var found: Variant = KINDS.find_key(e.enemy_type)
	return "patrol" if found == null else str(found)

# 갓 세운 적의 행동을 어두운 방의 것으로 바꾼다. 종류를 처음 만났을 때 멈추고 뜨는 도감 카드는 여기서는 띄우지 않는다. 뛰어오는 동안 화면이 멎으면 안 된다.
static func recast(e: Enemy) -> void:
	var old: EnemyBehavior = e.behavior
	var b: EnemyBehavior = null
	match e.enemy_type:
		Enemy.EnemyType.BOMBER: b = NightBomber.new()
		Enemy.EnemyType.SHIELD: b = NightShield.new()
		Enemy.EnemyType.SNIPER: b = NightSniper.new()
		Enemy.EnemyType.DRONE: b = NightDrone.new()
		_: return
	b.e = e
	e.behavior = b
	e.hp = NightRules.tough if b is NightShield else 1
	e.encountered = true
	if b is NightSniper:
		(b as NightSniper).take(old as SniperBehavior)
	elif b is NightDrone:
		(b as NightDrone).take(old as DroneBehavior)
	if not b.wakes:
		e.senses.blind = true            # 눈과 귀를 쓰지 않는 종류다. 쓰러진 경비를 찾아내지도, 등 밑을 지켜보지도 않는다
	if e.visual is ActorRig:
		(e.visual as ActorRig).mind = b

static func is_bomber(e: Enemy) -> bool:
	return e != null and e.behavior is NightBomber

func bombers() -> Array[NightBomber]:
	var out: Array[NightBomber] = []
	for e: Enemy in night.living():
		if e.behavior is NightBomber:
			out.append(e.behavior)
	return out

# ─── 터지는 일 ───

func burst(from: Enemy) -> void:
	var at: Vector2 = from.global_position
	SfxPlayer.play_at("enemy_bomber_explode", at)
	var down: int = 0
	for e: Enemy in night.living():
		if e == from or e.global_position.distance_to(at) > RADIUS:
			continue
		var rig := e.visual as ActorRig
		var way: float = 1.0 if e.global_position.x >= at.x else -1.0
		var near: float = 1.0 - e.global_position.distance_to(at) / RADIUS
		var looked: float = float(e.dir)
		e.take_damage(99, 0)
		if e.dead:
			down += 1
			if is_instance_valid(rig):
				rig._fall_v = Vector2(way * FLING.x, -FLING.y) * lerpf(0.72, 1.0, near)
				rig._fell_forward = way * looked > 0.0
	var p: Node2D = night.host.player
	if p.global_position.distance_to(at) <= HURT:
		p.take_hit(BomberBehavior.BLAST_DAMAGE, true, "자폭병")
	Fx.explosion(night.host, at, RADIUS)
	night.host._camera_shake(7.0 if down == 0 else 11.0, 0.30)
	night.marks.ring(at + Vector2(0.0, -20.0), EnemySenses.HEAR_BLAST)
	EnemySenses.make_noise(night.host, at, EnemySenses.HEAR_BLAST)
	felled += down
	most = maxi(most, down)
	if down > 0:
		_stall()
		VeilFace.feel("glad", 1.8)

# 화면이 잠깐 멎는다. Fx.kill_hitstop 보다 길다. 여럿이 한꺼번에 날아가는 것을 눈이 따라가야 한다.
func _stall() -> void:
	if Engine.time_scale < 0.9:
		return
	Engine.time_scale = 0.10
	get_tree().create_timer(HUSH, true, false, true).timeout.connect(func() -> void:
		if absf(Engine.time_scale - 0.10) < 0.01:
			Engine.time_scale = 1.0)

# 방패에 총알이 튕겼다. 그 소리에 달려올 자폭병이 있으면 true 를 준다.
func clang(e: Enemy) -> bool:
	var at: Vector2 = e.global_position + Vector2(0.0, -20.0)
	var heard: bool = caller_for(at, NightShield.CLANG) != null
	night.marks.ring(at, NightShield.CLANG)
	EnemySenses.make_noise(e, at, NightShield.CLANG)
	if heard:
		night._say("clang", "방패에 맞는 소리도 큽니다. 자폭병이 듣고 그리로 달려갑니다.", 2.8, true, e)
	return heard

# ─── VEIL 의 조준 ───

# 이 자리에서 난 소리(reach)를 듣고 달려올 자폭병. 여럿이면 가장 가까운 것이다.
func caller_for(at: Vector2, reach: float) -> NightBomber:
	var best: NightBomber = null
	var gap: float = reach
	for b in bombers():
		var far: float = b.e.global_position.distance_to(at)
		if b.e.senses.blind and not b.running() and far <= gap:
			best = b
			gap = far
	return best

# 이 등을 깨면 자폭병이 그 밑으로 달려오는가. 요원이 그 밑에 서 있으면 겨누지 않는다.
func baited(l: NightLamp) -> bool:
	return l.lit and absf(night.host.player.global_position.x - l.global_position.x) > APART \
		and caller_for(Vector2(l.global_position.x, l.foot - 20.0), NightRules.HEAR_LAMP) != null

# 적을 고를 때 더하는 값. 요원에게 달려오는 자폭병은 먼저 겨누고, 다른 데로 달려가는 자폭병과 곧 함께 터질 경비는 그대로 둔다(INF).
# 겨눌 것이 없으면 쏘던 손도 멈춘다. 다 된 일에 한 발 더 쏘아 봐야 요원이 어디 있는지만 알려 준다.
func bias(e: Enemy) -> float:
	var b := e.behavior as NightBomber
	if b != null and b.running():
		return -float(night.aim.FOE_FIRST) if menaces(b) else INF
	return INF if doomed(e) else 0.0

# 이 경비가 선 자리에서 곧 자폭병이 터지는가. 그 경비가 무전을 쳐도 VEIL 은 끊으라고 말하지 않는다(NightAlarm). 말이 다 뜨기도 전에 쓰러진다.
func doomed(e: Enemy) -> bool:
	return bombers().any(func(b: NightBomber) -> bool:
		return b.running() and b.e != e and not menaces(b) and b._left() < DOOMED and e.global_position.distance_to(b.spot) <= RADIUS)

# 소리를 쫓아 달리는 자폭병이 있는가. 그동안 VEIL 은 살피러 가는 경비를 두고 비키라고 말하지 않는다.
func busy() -> bool:
	return bombers().any(func(b: NightBomber) -> bool: return b.running())

func menaces(b: NightBomber) -> bool:
	return b.running() and b.spot.distance_to(night.host.player.global_position) <= RADIUS + 60.0

# 마주 보고 쏠 때 드는 총알의 수를 이 방의 규칙으로 고친다. 방패에 막히면 총알로는 못 쓰러뜨리므로 0 이고, 그 소리를 들을 자폭병이 있으면 한 발이다. 고칠 것이 없으면 -1 이다.
func need(e: Enemy, way: int) -> int:
	var s := e.behavior as NightShield
	if s == null or not s.covers(way):
		return -1
	return 1 if caller_for(e.global_position + Vector2(0.0, -20.0), NightShield.CLANG) != null else 0

# ─── VEIL 의 말 ───

# 등을 돌린 경비를 두고 하는 말이 먼저다. 그 말을 아직 못 했으면 VEIL 이 등을 겨눌 때까지 기다린다.
func speak() -> void:
	var clear: bool = night._next.is_empty() and night._read() and (night._told.has("first") or night.aim.target is NightLamp)
	for b in bombers():
		if menaces(b):
			night._say("bomb_me", "자폭병이 요원 쪽으로 달려옵니다. 붉은 표시 밖으로 나가십시오.", 2.6, true, b.e)
			return
		if clear and b.state == BomberBehavior.State.ROAMING and b.e.senses.blind and b.e.on_screen(40.0) and LightsOut.drawn(b.e.global_position):
			night._say("bomb", "자폭병은 소리가 난 곳으로 달려가 터집니다. 거기 누가 있든 가리지 않습니다.", 4.0, true, b.e)
			return

# ─── 그리기 ───

func _process(delta: float) -> void:
	var l := night.aim.target as NightLamp if night.aim != null else null
	var on: bool = l != null and baited(l)
	if on:
		_bait_at = Vector2(l.global_position.x, l.foot)
		var b: NightBomber = caller_for(_bait_at + Vector2(0.0, -20.0), NightRules.HEAR_LAMP)
		_bait_from = b.e.global_position
	_bait = move_toward(_bait, 1.0 if on else 0.0, delta * (6.0 if on else 10.0))
	queue_redraw()

func _draw() -> void:
	if _bait > 0.0 and night.jam < 0.5:
		_draw_bait()
	for b in bombers():
		if b.running():
			_draw_zone(b.spot, b.nearing())

# 터질 자리. 유탄이 떨어질 자리(LandingMark)와 같은 말이다. 바닥의 띠가 가운데에서 양 끝으로 차오르고, 다 찬 순간 터진다.
func _draw_zone(at: Vector2, u: float) -> void:
	Fx.shape(self, FxRecipes.K_GLOW, at + Vector2(0.0, -6.0), Vector2(RADIUS * 1.2, 30.0), Color(RED, 0.22 + 0.40 * u))
	_dome(at, RADIUS, Color(RED, 0.10 + 0.24 * u))
	draw_arc(at, RADIUS, PI, TAU, 48, Color(HOT, 0.45 + 0.45 * u), 2.0, true)
	draw_line(at + Vector2(-RADIUS, -1.5), at + Vector2(RADIUS, -1.5), Color(HOT, 0.34), 2.6, true)
	draw_line(at + Vector2(-RADIUS * u, -2.0), at + Vector2(RADIUS * u, -2.0), Color(1.0, 0.80, 0.48), 4.6, true)

# VEIL 이 미리 그려 보이는 것. 이 등을 깨면 저 자폭병이 이리로 와서 이만큼 휩쓴다. 아직 일어나지 않은 일이라 VEIL 의 색으로 끊어서 긋는다.
func _draw_bait() -> void:
	var tint: Color = night.aim.TINT
	var c := Color(tint, 0.62 * _bait)
	for i in 14:
		var a: float = PI + PI * (float(i) + 0.18) / 14.0
		draw_arc(_bait_at, RADIUS, a, a + PI * 0.64 / 14.0, 6, c, 1.5, true)
	var way: float = signf(_bait_at.x - _bait_from.x)
	var x: float = _bait_from.x + way * 26.0
	while (_bait_at.x - way * RADIUS - x) * way > 8.0:
		var k := Vector2(x, _bait_at.y - 7.0)
		draw_polyline(PackedVector2Array([k + Vector2(-way * 4.0, -4.5), k, k + Vector2(-way * 4.0, 4.5)]), Color(tint, 0.42 * _bait), 1.5, true)
		x += way * 22.0

# 가장자리가 밝고 안쪽으로 스러지는 반원
func _dome(at: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in 29:
		var v := Vector2.from_angle(PI + PI * float(i) / 28.0)
		pts.append_array(PackedVector2Array([at + v * r, at + v * r * 0.45]))
		cols.append_array(PackedColorArray([col, Color(col, 0.0)]))
		if i < 28:
			var k: int = i * 2
			idx.append_array(PackedInt32Array([k, k + 1, k + 2, k + 1, k + 3, k + 2]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols)
