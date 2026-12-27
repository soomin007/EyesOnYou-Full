class_name CutStage
extends TrialHall

# 끊고 잇는 방의 규칙. 시설의 장치는 옛 VEIL 이 케이블로 움직인다. 요원이 접속함을 쏘아 끊으면 VEIL 이 이어받고,
# 그 장치는 방이 끝날 때까지 우리 편이 되어 적을 친다(docs/design/new_spine.md 3절).
# 여기에는 규칙만 둔다. 방 자료를 읽어 장치를 세우고 본편의 흐름을 따르는 일은 CutRoom, 열차가 달리는 선로는 CutLine 이 맡는다.

const HOT: Color = Color(0.96, 0.92, 1.0)      # 합선으로 몰려가는 전기

static var live: CutStage = null

var boxes: Array[CutBox] = []
var idle_t: float = 0.0                  # 접속함을 하나도 끊지 못하고 흐른 시간
var _far_off: Array[Vector2] = []        # VEIL 의 빛이 닿지 못해 이어받기를 기다리는 접속함의 자리
var _opened: Dictionary = {}             # 이미 뜯어 떨어뜨린 접속함. 함 하나를 장치 여럿이 함께 쓰면 저마다 on_cut 을 부른다
var _nearing: Dictionary = {}            # VEIL 의 빛이 지금 가고 있는 접속함의 자리(x)
var cuts: int = 0                        # 이 방에서 끊은 접속함

# ─── 방마다 다른 것 ───

func furnish() -> void:
	pass

func run(_delta: float) -> void:
	pass

# 요원이 출구에 닿은 뒤 화면이 어두워질 때까지 run 대신 부른다.
func run_out(_delta: float) -> void:
	pass

# 지금은 장치가 요원을 건드리지 않는가. 장면이 흐르는 동안이다.
func quiet() -> bool:
	return falling or host.goal_reached

# VEIL 의 회선까지 끊겨 누구도 장치를 움직이지 못하는가. 케이블의 울림도 남지 않는다(CutSound).
func hushed() -> bool:
	return false

# VEIL 이 지금 말로 이 접속함을 가리키고 있는가. 그러면 멀리 있어도 표시를 띄운다(CutMark).
func points_at(_b: CutBox) -> bool:
	return false

# 장치를 이어받았다. what 은 CutGun 같은 장치다.
func on_taken(_what: Node2D) -> void:
	pass

# 앞선 막의 끝에서 요원이 끊기로 한 장치인가. VEIL 은 그 장치에 손대지 않겠다고 했으므로, 접속함이 뜯겨도 이어받지 않는다.
# 대신 갈 데를 잃은 전기가 장치로 몰려가 한 번 크게 터지고 멎는다. 끊기로 한 판에서도 접속함을 쏜 보람은 있어야 한다.
func sworn(kind: String) -> bool:
	return int(GameState.held.get(kind, 0)) == 2

# 그렇게 터졌다.
func on_burnt(_what: Node2D) -> void:
	pass

# VEIL 의 빛이 접속함까지 닿는 방인가. 거짓이면 뻗은 빛이 가다가 흩어지고, 참이 될 때까지 장치는 멎은 채로 기다린다.
func linked() -> bool:
	return true

# ─── 열차가 있는 방에서 ───

# 열차(CutTrain)가 알리는 일. 지나가 버렸다, 섰다, 요원을 태우고 떠난다, 다 왔다.
func on_passed() -> void:
	pass

func on_stopped() -> void:
	pass

func on_depart() -> void:
	pass

func on_arrived() -> void:
	pass

# 끊긴 선로에서 떨어진 열차가 다 사라졌다.
func on_fallen() -> void:
	pass

# 선로가 끝나거나 막힌 자리. 전조등의 빛이 거기에서 끊긴다.
func line_end() -> float:
	return INF

# 왼쪽에서 선로가 막힌 자리. 지나가던 열차가 거기에 다 묻히면 없어진다.
func line_from() -> float:
	return -INF

# 옛 VEIL 의 열차가 나오는 선로의 문과, 그 문이 열린 정도. 문이 없으면 열차는 오른쪽 화면 밖에서 나온다.
func mouth() -> float:
	return INF

func mouth_open() -> float:
	return 1.0

func agent() -> Player:
	return host.player as Player

func _exit_tree() -> void:
	if live == self:
		live = null
		Engine.time_scale = 1.0
		BgmPlayer.set_extra_attenuation_db(0.0)

# ─── 끊고 잇기 ───

func add_box(b: CutBox) -> void:
	boxes.append(b)

# 방 자료의 한 항목(one)이 쓸 접속함. 다른 장치와 함께 쓰는 것이면 그것을 그대로 준다(CutRoom 의 "with"). 아직 나무에 없으면 부른 쪽이 넣는다.
func box_of(one: Dictionary) -> CutBox:
	return one["share"] if one.has("share") else CutBox.of(one["box"])

# 접속함이 뜯긴 순간. 케이블에 흐르던 빛이 터지고 케이블이 빠진다.
func on_cut(b: CutBox, line: CutCable) -> void:
	var push: float = signf(b.home.x - agent().global_position.x)
	line.snap(push)
	if _opened.has(b):
		return
	_opened[b] = true
	idle_t = 0.0
	cuts += 1
	var at: Vector2 = b.home
	var low: float = ground_under(at)
	b.drop(push, low)
	Fx.spark_shower(host, at, 2.0, b.tint)
	Fx.shards(host, at, Color(0.46, 0.48, 0.54), 1.1, low - at.y)
	Fx.electric_arc(host, at, at + Vector2(push * 46.0, -58.0), b.tint)
	Fx.shockwave(host, at, 120.0, b.tint)
	FxLight.flash(at, b.tint, 3.4, 460.0, 0.45, 70.0, 5.0)
	SfxPlayer.play_at("veil_cut" if b.tint == CutCable.CYAN else "line_cut", at)
	quake(6.0, 0.22)
	freeze(0.07, 0.45, 0.16)

# at 에서 떨어진 것이 닿을 바닥.
func ground_under(_at: Vector2) -> float:
	return host.GROUND_Y

# VEIL 이 요원의 등에서 at 까지 빛을 뻗는다. 닿을 때까지 기다린다. 같은 접속함에 달린 장치가 여럿이면 빛은 하나이고 모두 그것을 기다린다.
func reach(at: Vector2) -> void:
	var spot: int = roundi(at.x)
	if not _nearing.has(spot):
		_nearing[spot] = true
		await _send(at)
		_nearing.erase(spot)
		return
	while _nearing.has(spot):
		if not await rest(0.02):
			return

func _send(at: Vector2) -> void:
	if not await rest(0.20):
		return
	if not linked():
		_beam(at).lost = true
		SfxPlayer.play("veil_subtitle_in", -6.0)
		_far_off.append(at)
		while not linked():
			if not await rest(0.1):
				return
		# 기다리던 것이 여럿이면 요원에게서 가까운 것부터 차례로 켜진다
		var near: float = at.distance_to(agent().global_position)
		var turn: int = _far_off.filter(func(o: Vector2) -> bool: return o.distance_to(agent().global_position) < near).size()
		if not await rest(0.35 + 0.35 * float(turn)):
			return
		_far_off.erase(at)
	var r: CutReach = _beam(at)
	SfxPlayer.play("veil_take")              # 빛이 뻗는 0.2초와 닿는 순간이 이 소리에 들어 있다. 어느 장치에서나 같다
	await r.there
	FxLight.flash(at, CutCable.CYAN, 2.6, 380.0, 0.5, 70.0, 5.0)
	Fx.shockwave(host, at, 90.0, CutCable.CYAN)

# 요원의 등에서 at 까지 뻗는 빛 한 줄기.
func _beam(at: Vector2) -> CutReach:
	var r := CutReach.new()
	r.to = at
	r.from = func() -> Vector2:
		var p: Player = agent()
		return p.global_position + Vector2(-7.0 * float(p.facing), -41.0)
	host.add_child(r)
	return r

# 갈 데를 잃은 전기가 접속함(from)에서 장치(to)로 튄다. 닿을 때까지 기다린다.
func surge(from: Vector2, to: Vector2) -> void:
	SfxPlayer.play_at("thread_burn", from, 0.0, 0.85)
	var r := CutReach.new()
	r.to = to
	r.tint = HOT
	r.from = func() -> Vector2: return from
	host.add_child(r)
	Fx.electric_arc(host, from, to, HOT)
	await r.there

# 장치로 나가는 케이블(CutCable.out)의 접속함이 뜯겼다. VEIL 이 빠진 끝에 제 빛을 흘려 넣고, 그 빛이 장치에 닿으면 참을 준다.
# 그사이에 방이 없어졌으면 거짓이다.
func refill(b: CutBox, line: CutCable) -> bool:
	on_cut(b, line)
	await reach(b.home + Vector2(0.0, -CutBox.SIZE.y * 0.5))
	if not host.is_inside_tree():
		return false
	await line.feed(CutCable.CYAN)
	return host.is_inside_tree()

# 접속함과 장치가 떨어져 있으면, 소켓에 닿은 빛이 거기에서 장치까지 한 번 더 뻗는다.
func pass_on(from: Vector2, to: Vector2) -> void:
	var r := CutReach.new()
	r.to = to
	r.from = func() -> Vector2: return from
	host.add_child(r)
	await r.there

# 장치가 적 하나를 친다. 옛 VEIL 이 움직인 장치에 쓰러진 적은 요원의 몫이 아니다.
static func strike(e: Enemy, n: int, dir: int, ours: bool) -> void:
	if e.spent():
		return
	if not ours:
		e.env_killed = true
	e.take_damage(n, dir)
	if not ours and not e.spent():
		e.env_killed = false

# VEIL 이 이어받은 장치가 적 하나를 친다. 이어받는 순간의 한 방(kills)은 쓰러뜨리고, 그다음부터는 총알 하나면 끝날 만큼만 다치게 한다.
# 장치는 틈을 만들고 마무리는 요원이 한다. 전에는 장치가 방을 대신 비워서, 적을 왜 세워 두었는지 모르겠다는 지적을 받았다(2026-12-27).
# 나는 적은 묶어 둘 수 없으므로 그대로 떨어뜨리고, 스토리 모드에서는 무엇이든 쓰러뜨린다.
static func wound(e: Enemy, n: int, dir: int, kills: bool) -> void:
	strike(e, n if finishes(e, kills) else mini(n, e.hp - 1), dir, true)

static func finishes(e: Enemy, kills: bool) -> bool:
	return kills or GameState.story_mode or e.behavior.flies

func foes() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for n in host.get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e != null and not e.spent():
			out.append(e)
	return out
