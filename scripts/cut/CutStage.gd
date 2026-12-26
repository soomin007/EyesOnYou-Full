class_name CutStage
extends TrialHall

# 끊고 잇기 시험판의 방. 규칙은 하나다. 시설의 장치는 옛 VEIL 이 케이블로 움직인다. 요원이 접속함을 쏘아 끊으면
# VEIL 이 이어받고, 그 장치는 방이 끝날 때까지 우리 편이 되어 적을 친다(docs/design/new_spine.md 3절).
# 여기에는 두 방에 함께 쓰는 것만 둔다. 방마다 다른 것은 CutHall 과 CutLine 에 있다.

static var live: CutStage = null

var boxes: Array[CutBox] = []
var idle_t: float = 0.0                  # 접속함을 하나도 끊지 못하고 흐른 시간
var cuts: int = 0                        # 이 방에서 끊은 접속함
var parting: String = ""                 # 요원이 문으로 들어가는 동안에도 거두지 않을 말의 이름
var _light: Node2D = null

# ─── 방마다 다른 것 ───

func furnish() -> void:
	pass

func run(_delta: float) -> void:
	pass

# 요원이 출구에 닿은 뒤 화면이 어두워질 때까지 run 대신 부른다.
func run_out(_delta: float) -> void:
	pass

# 요원이 문으로 들어간 다음, 화면을 어둡게 하기 전에 마저 들려줄 말이 있으면 여기서 기다린다. 그사이에 방이 없어졌으면 거짓을 준다.
func last_words() -> bool:
	return true

# 지금은 장치가 요원을 건드리지 않는가. 장면이 흐르는 동안이다.
func quiet() -> bool:
	return falling or host.goal_reached

# VEIL 이 지금 말로 이 접속함을 가리키고 있는가. 그러면 멀리 있어도 표시를 띄운다(CutMark).
func points_at(_b: CutBox) -> bool:
	return false

# 장치를 이어받았다. what 은 CutGun 이나 CutTrain 이다.
func on_taken(_what: Node2D) -> void:
	pass

# ─── 방을 여는 일 ───

func told() -> Dictionary:
	return CutRun.told

func reopen() -> void:
	CutRun.falls += 1
	CutRun.tries += 1
	go("again")

func agent() -> Player:
	return host.player as Player

func open_room() -> bool:
	live = self
	trim_hud()
	var p: Player = agent()
	p.damaged.connect(func() -> void:
		CutRun.hurt += 1
		quake(6.0, 0.24))
	if CutRun.at + 1 < CutRooms.ROOMS.size():
		var r: Dictionary = CutRooms.ROOMS[CutRun.at + 1]
		RoomPages.want(RoomPages.needs(str(r["route"]), int(r["seg"])))      # 웹에서는 노는 동안 다음 방의 그림을 받아 둔다
	furnish()
	var m := CutMark.new()
	m.stage = self
	host.add_child(m)
	for pack: String in ["day_line", "day_cut"]:
		SfxPlayer.bring(pack)            # 이 시험판에서만 나는 소리
	host.add_child(CutSound.of(self))
	# 본편에서는 VEIL 이 등 뒤의 적을 말로도 알린다. 이 시험판에서는 장치를 두고 하는 말만 남긴다. 화면 끝의 화살표는 그대로 뜬다.
	var sight: VeilSight = host.veil_beats._veil_sight
	if sight != null:
		for c: Dictionary in sight.veil_calls_threat.get_connections():
			sight.veil_calls_threat.disconnect(c["callable"])
	dawn()
	return true

func _exit_tree() -> void:
	if live == self:
		live = null
		Engine.time_scale = 1.0
		BgmPlayer.set_extra_attenuation_db(0.0)

func fall() -> bool:
	collapse()
	return true

func finish() -> bool:
	if parting == "" or not saying(parting):
		silence()
	GameState.restrict_combat_input = true
	agent().clear_protect = true
	SfxPlayer.play("hatch_open")
	_walk_on()
	return true

func _walk_on() -> void:
	var last: bool = CutRun.at >= 1
	if not last:
		var r: Dictionary = CutRooms.ROOMS[CutRun.at + 1]
		RoomPages.open(RoomPages.needs(str(r["route"]), int(r["seg"])))
	var walk: ExitWalk = host.stage_clear._walk_out()
	if walk != null and not await walk.until_inside(host):
		return
	if not await last_words():
		return
	host.stage_clear._do_clear_fade(0.45)
	if not await rest(0.50):
		return
	if last:
		go("end")
	else:
		CutRun.enter(CutRun.at + 1)
		go("next")

# 재는 도구는 다음 방을 스스로 연다. 여기서 장면을 바꾸면 도구가 함께 사라진다.
func go(what: String) -> void:
	CutRun.want = what
	if what == "again":
		CutRun.open()
		CutRun.want = what
	if GameState.bot_headless:
		return
	if what == "end":
		(Trial.live as CutTrial).over()
	else:
		SceneRouter.go(host.get_tree(), SceneRouter.STAGE)

func tick(delta: float) -> void:
	if live != self:
		return
	pass_time(delta)
	if falling:
		return
	if not host.goal_reached:
		CutRun.secs += delta
		idle_t += delta
		run(delta)
	else:
		run_out(delta)

# 적을 세운다. 시험판에는 경험치가 없다. 주우면 스킬을 고르는 창이 떠서 싸움이 끊긴다.
# 쓰러지며 회복 조각을 남기는 것은 본편과 같다. 옛 VEIL 의 장치에 쓰러진 적은 남기지 않는다.
func put(kind: String, at: Vector2, traits: Dictionary = {}) -> Enemy:
	var e := host.waves._spawn_enemy(int(StageWaves.KIND_IDS[kind]), at, -1, -1, false, true, traits) as Enemy
	e.killed.connect(func(where: Vector2) -> void:
		if not e.env_killed:
			HealShard.drop(host, where, host.player))
	return e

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
	if e.dead:
		if ours:
			CutRun.swept += 1
			if live != null:
				live.on_swept()
	elif not ours:
		e.env_killed = false

func on_swept() -> void:
	pass

func foes() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for n in host.get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e != null and not e.dead:
			out.append(e)
	return out
