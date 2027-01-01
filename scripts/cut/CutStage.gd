class_name CutStage
extends TrialHall

# 끊고 잇는 방의 규칙. 시설의 장치는 옛 VEIL 이 케이블로 움직인다. 요원이 배전함에 손을 대면 VEIL 이 들어가 이어받고,
# 그 장치는 방이 끝날 때까지 우리 편이 되어 적을 친다. 배전함을 쏘아 부수면 장치는 그대로 멎는다(docs/design/new_spine.md 3절).
# 여기에는 규칙만 둔다. 방 자료를 읽어 장치를 세우고 본편의 흐름을 따르는 일은 CutRoom, 열차가 달리는 선로는 CutLine 이 맡는다.

const HOT: Color = Color(0.96, 0.92, 1.0)      # 합선으로 몰려가는 전기
const SHY: Vector2 = Vector2(260.0, 300.0)      # 배전함에서 불꽃이 튈 때 놀라는 적의 거리
const SHY_FOR: float = 1.0

static var live: CutStage = null

var boxes: Array[CutBox] = []
var idle_t: float = 0.0                  # 배전함을 하나도 끊지 못하고 흐른 시간
var _far_off: Array[CutBox] = []         # 덮개는 떨어졌는데 VEIL 의 신호가 막혀 이어받기를 기다리는 배전함
var _opened: Dictionary = {}             # 이미 뜯어 떨어뜨린 배전함. 함 하나를 장치 여럿이 함께 쓰면 저마다 on_cut 을 부른다
var _nearing: Dictionary = {}            # VEIL 의 빛이 지금 가고 있는 배전함의 자리(x)
var cuts: int = 0                        # 이 방에서 끊은 배전함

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

# VEIL 이 지금 말로 이 배전함을 가리키고 있는가. 그러면 멀리 있어도 표시를 띄운다(CutMark).
func points_at(_b: CutBox) -> bool:
	return false

# 장치를 이어받았다. what 은 CutGun 같은 장치다.
func on_taken(_what: Node2D) -> void:
	pass

# 배전함이 총에 맞아 부서져서 장치가 멎었다. 이제 아무의 것도 아니다.
func on_broken(_what: Node2D) -> void:
	pass

# 앞선 막의 끝에서 요원이 끊기로 한 장치인가. VEIL 은 그 장치에 손대지 않겠다고 했으므로, 배전함이 뜯겨도 이어받지 않는다.
# 대신 갈 데를 잃은 전기가 장치로 몰려가 한 번 크게 터지고 멎는다. 끊기로 한 판에서도 배전함을 쏜 보람은 있어야 한다.
func sworn(kind: String) -> bool:
	return int(GameState.held.get(kind, 0)) == 2

# 그렇게 터졌다.
func on_burnt(_what: Node2D) -> void:
	pass

# VEIL 의 신호가 at 까지 닿는가. 거짓이면 배전함의 등이 켜지려다 꺼지고, 참이 될 때까지 장치는 멎은 채로 기다린다.
# 송신탑이 방 전체를 막고 있거나(통신 중계소) 재머가 주변을 막고 있을 때 거짓이다(CutRoom).
func linked(_at: Vector2 = Vector2.INF) -> bool:
	return true

# 신호가 막혀서 이 배전함을 이어받지 못했다.
func on_blocked(_b: CutBox) -> void:
	pass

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

# 달리던 열차가 요원이 떨어져도 그대로 가 버리는 방인가. 거짓이면 열차가 서서 기다린다.
func leaves() -> bool:
	return false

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
	b.stage = self
	boxes.append(b)

# 방 자료의 한 항목(one)이 쓸 배전함. 다른 장치와 함께 쓰는 것이면 그것을 그대로 준다(CutRoom 의 "with"). 아직 나무에 없으면 부른 쪽이 넣는다.
func box_of(one: Dictionary) -> CutBox:
	return one["share"] if one.has("share") else CutBox.of(one["box"])

# 배전함이 열린 순간. 요원이 손을 댔으면 덮개만 떨어지고 케이블의 보랏빛이 물러난다. 총에 맞았으면 함이 통째로 뜯기고 케이블이 빠져 매달린다.
func on_cut(b: CutBox, line: CutCable) -> void:
	var push: float = signf(b.home.x - agent().global_position.x)
	unplug(b, line)
	if _opened.has(b):
		return
	_opened[b] = true
	idle_t = 0.0
	cuts += 1
	var at: Vector2 = b.home
	var low: float = ground_under(at)
	_startle(at)
	if not b.smashed:
		b.release(push, low)
		Fx.spark_shower(host, at, 0.8, b.tint)
		FxLight.flash(at, b.tint, 1.8, 260.0, 0.3, 60.0, 5.0)
		SfxPlayer.play_at("box_loose", at)
		return
	b.drop(push, low)
	Fx.spark_shower(host, at, 2.0, b.tint)
	Fx.shards(host, at, Color(0.46, 0.48, 0.54), 1.1, low - at.y)
	Fx.electric_arc(host, at, at + Vector2(push * 46.0, -58.0), b.tint)
	Fx.shockwave(host, at, 120.0, b.tint)
	FxLight.flash(at, b.tint, 3.4, 460.0, 0.45, 70.0, 5.0)
	SfxPlayer.play_at("veil_cut" if b.veils else "line_cut", at)
	quake(6.0, 0.22)
	freeze(0.07, 0.45, 0.16)

# 배전함이 통째로 뜯겼으면 꽂혀 있던 케이블이 모두 함께 빠진다. 하나라도 남기면 커넥터가 허공에 떠 있게 된다.
func unplug(b: CutBox, line: CutCable) -> void:
	if b.smashed:
		line.snap(signf(b.home.x - agent().global_position.x))
	else:
		line.quench()

# 배전함에서 불꽃이 튀면 가까이에 있던 적이 놀라 얼굴을 가린다. 그동안에는 쏘지도 치지도 못한다.
# 손을 대려고 무리 한가운데로 뛰어든 요원이 VEIL 이 들어올 때까지 버틸 틈이다.
func _startle(at: Vector2) -> void:
	if NightRules.on:
		return
	for e in foes():
		if absf(e.global_position.x - at.x) < SHY.x and absf(e.global_position.y - 28.0 - at.y) < SHY.y:
			e.dazzle(SHY_FOR, at.x)

# at 에서 떨어진 것이 닿을 바닥.
func ground_under(_at: Vector2) -> float:
	return host.GROUND_Y

# 덮개가 떨어진 배전함에 VEIL 이 접속한다. 켜질 때까지 기다린다. 같은 배전함에 달린 장치가 여럿이면 모두 그것을 기다린다.
# 전에는 요원의 등에서 배전함까지 하늘빛 줄이 뻗었는데, 보기 싫고 앞뒤도 맞지 않는다는 지적을 받았다(2026-12-27). 배전함의 등이 켜지고 그 빛이 케이블을 따라 장치로 간다.
func reach(b: CutBox) -> void:
	var spot: int = roundi(b.home.x)
	if not _nearing.has(spot):
		_nearing[spot] = true
		await _send(b)
		_nearing.erase(spot)
		return
	while _nearing.has(spot):
		if not await rest(0.02):
			return

func _send(b: CutBox) -> void:
	var at: Vector2 = b.home
	if not await rest(0.30):
		return
	if not linked(at):
		b.balk()
		SfxPlayer.play("veil_subtitle_in", -6.0)
		_far_off.append(b)
		on_blocked(b)
		while not linked(at):
			if not await rest(0.1):
				return
		# 기다리던 것이 여럿이면 요원에게서 가까운 것부터 차례로 켜진다
		var near: float = at.distance_to(agent().global_position)
		var turn: int = _far_off.filter(func(o: CutBox) -> bool: return linked(o.home) and o.home.distance_to(agent().global_position) < near).size()
		if not await rest(0.35 + 0.35 * float(turn)):
			return
		_far_off.erase(b)
	b.wake()
	SfxPlayer.play("veil_take")              # 등이 깜빡이는 0.2초와 켜지는 순간이 이 소리에 들어 있다. 어느 장치에서나 같다
	if not await rest(0.18):
		return
	FxLight.flash(at, CutCable.CYAN, 2.2, 340.0, 0.5, 70.0, 5.0)
	Fx.shockwave(host, at, 74.0, CutCable.CYAN)

# 갈 데를 잃은 전기가 배전함(from)에서 장치(to)로 튄다. 닿을 때까지 기다린다.
func surge(from: Vector2, to: Vector2) -> void:
	SfxPlayer.play_at("thread_burn", from, 0.0, 0.85)
	await _jump(from, to, HOT)

# 케이블이 이어지지 않은 짧은 틈을 전기가 건너뛴다.
func _jump(from: Vector2, to: Vector2, c: Color) -> void:
	for i in 3:
		Fx.electric_arc(host, from, to, c)
		if not await rest(0.06):
			return

# 장치로 나가는 케이블(CutCable.out)의 배전함이 열렸다. VEIL 이 거기에서 제 빛을 흘려 넣고, 그 빛이 장치에 닿으면 참을 준다.
# 그사이에 방이 없어졌으면 거짓이다.
func refill(b: CutBox, line: CutCable) -> bool:
	on_cut(b, line)
	await reach(b)
	if not host.is_inside_tree():
		return false
	await line.feed(CutCable.CYAN)
	return host.is_inside_tree()

# 배전함과 장치가 떨어져 있으면 거기에서 장치까지 전기가 한 번 더 튄다.
func pass_on(from: Vector2, to: Vector2) -> void:
	await _jump(from, to, CutCable.CYAN)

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
# 나는 적은 묶어 둘 수 없으므로 그대로 떨어뜨리고, 난이도가 "견습 요원"이면 무엇이든 쓰러뜨린다.
static func wound(e: Enemy, n: int, dir: int, kills: bool) -> void:
	strike(e, n if finishes(e, kills) else mini(n, e.hp - 1), dir, true)

static func finishes(e: Enemy, kills: bool) -> bool:
	return kills or GameState.story_mode or e.behavior.flies or e.swarm

func foes() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for n in host.get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e != null and not e.spent():
			out.append(e)
	return out
