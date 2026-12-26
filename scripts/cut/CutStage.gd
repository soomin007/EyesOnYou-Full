class_name CutStage
extends TrialHall

# 끊고 잇는 방의 규칙. 시설의 장치는 옛 VEIL 이 케이블로 움직인다. 요원이 접속함을 쏘아 끊으면 VEIL 이 이어받고,
# 그 장치는 방이 끝날 때까지 우리 편이 되어 적을 친다(docs/design/new_spine.md 3절).
# 여기에는 규칙만 둔다. 방 자료를 읽어 장치를 세우고 본편의 흐름을 따르는 일은 CutRoom, 열차가 달리는 선로는 CutLine 이 맡는다.

static var live: CutStage = null

var boxes: Array[CutBox] = []
var idle_t: float = 0.0                  # 접속함을 하나도 끊지 못하고 흐른 시간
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

# 선로가 끝나거나 막힌 자리. 전조등의 빛이 거기에서 끊긴다.
func line_end() -> float:
	return INF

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

# 접속함이 뜯긴 순간. 케이블에 흐르던 빛이 터지고 케이블이 빠진다.
func on_cut(b: CutBox, line: CutCable) -> void:
	idle_t = 0.0
	cuts += 1
	var push: float = signf(b.home.x - agent().global_position.x)
	line.snap(push)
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

# VEIL 이 요원의 등에서 at 까지 빛을 뻗는다. 닿을 때까지 기다린다.
func reach(at: Vector2) -> void:
	if not await rest(0.20):
		return
	var r := CutReach.new()
	r.to = at
	r.from = func() -> Vector2:
		var p: Player = agent()
		return p.global_position + Vector2(-7.0 * float(p.facing), -41.0)
	host.add_child(r)
	SfxPlayer.play("veil_take")              # 빛이 뻗는 0.2초와 닿는 순간이 이 소리에 들어 있다. 어느 장치에서나 같다
	await r.there
	FxLight.flash(at, CutCable.CYAN, 2.6, 380.0, 0.5, 70.0, 5.0)
	Fx.shockwave(host, at, 90.0, CutCable.CYAN)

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
	if e.dead:
		return
	if not ours:
		e.env_killed = true
	e.take_damage(n, dir)
	if not ours and not e.dead:
		e.env_killed = false

func foes() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for n in host.get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e != null and not e.dead:
			out.append(e)
	return out
