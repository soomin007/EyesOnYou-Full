class_name SentinelSteam
extends CutSteam

# 막 3의 보스가 매달린 격납고의 증기. 방의 양끝에 하나씩 있고, 배전함 하나가 구멍 하나를 맡는다. 끊고 잇는 모습은 막 2의 증기와 같다(CutSteam).
# 이어받은 구멍은 하늘빛 기둥을 세우고 보스를 기다린다. 보스가 그 위를 지나가면 VEIL 이 뿜어 떨어뜨리고, 떨어진 몸에 눌린 구멍은 못 쓰게 된다.
# 기둥이 서 있으면 쓸 수 있고 없으면 쓸 수 없다. 여기서는 요원을 밀어 올리지 않는다. 요원이 뛸 때마다 뿜으면 정작 보스가 왔을 때 비어 있다.
#
# 앞선 막의 끝에서 요원이 끊기로 한 증기이면(CutStage.sworn) VEIL 은 손대지 않는다. 배전함을 세 번 맞히면 뜯기는 대신 합선되어 구멍이 한 번 크게 뿜는다.
# 그때 보스가 위에 있으면 떨어진다. 비어 있었으면 옛 VEIL 이 차단기를 도로 올려 배전함이 다시 닫힌다. 함을 뜯어 버리면 때를 한 번 놓친 요원에게
# 남는 것이 없고, 새 함이 어디선가 나타나는 것도 이상하다. 그래서 이 방의 함은 이 판에서만 뜯기지 않는다.

const EVERY: float = 3.2                 # 옛 VEIL 이 다시 뿜기까지. 방에 있던 분출구와 같은 박자다
const COLUMN: float = 32.0               # 기둥의 반 너비. 보스의 그려진 몸이나 망치가 여기에 닿으면 맞는다(BossSentinel.reaches)
const REACH_UP: float = 850.0            # 기둥이 닿는 높이
const SEEN_FROM: float = 620.0           # 보스가 이만큼 다가오면 기둥이 진해지기 시작한다
const CHARGE: float = 0.8                # 이어받은 다음 기둥이 다 설 때까지
const REFIT: float = 3.5                 # 때를 놓친 배전함이 다시 닫힐 때까지
const IDLE: float = 12.0                 # 싸움이 시작되고 이만큼 지나도록 배전함을 하나도 뜯지 않았으면 VEIL 이 쏘라고 한 번 말한다

var x: float = 0.0
var used: bool = false                   # 보스를 떨어뜨렸다
var crushed: bool = false                # 떨어진 몸에 눌려 못 쓰게 되었다
var charge: float = 0.0                  # 기둥이 선 정도(0~1)
var near: float = 0.0                    # 보스가 다가온 정도(0~1)
var tripped: bool = false                # 합선된 배전함이 다시 닫히기를 기다린다
var wanted: bool = false                 # VEIL 이 쏘아 달라고 한 배전함이다. 화면 밖에 있어도 표시가 붙는다
var _late: float = 0.0
var _burst_t: float = 0.0                # 보스를 맞힌 김이 솟는 동안
var _idle: float = 0.0

static func place(s: CutStage, one: Dictionary) -> CutSteam:
	var at := Vector2(float((one["vents"] as Array)[0]), s.host.GROUND_Y)
	var v := SteamVent.new()
	v.position = at
	v.height = 220.0
	v.corded = true
	s.host.add_child(v)
	if roundi(at.x) in GameState.boss_holes:
		_crush(v)
		return null
	if GameState.story_mode and one.get("story") != true:      # 스토리 모드에서는 하나만 쓴다
		v.quench()
		return null
	var g := SentinelSteam.new()
	g.stage = s
	g.x = at.x
	g.ground = at.y
	g._late = float(one.get("late", 0.0))
	g._t = -g._late
	var box_at: Vector2 = one["box"]
	g._wire(box_at, at.y + 17.0, at.y, box_at.y - 52.0, 29.0, [v] as Array[Node2D])
	if s.sworn("steam"):                     # 끊기로 한 판에서는 VEIL 이 들어가지 않는다. 쏘아서 합선시키면 한 번 크게 뿜는다
		g.box.hands = false
		g.box.mend = 0.0                     # 두 발을 먼저 맞혀 두고 때를 기다릴 수 있다
	else:                                    # 부서지면 보스를 떨어뜨릴 길이 없다. 총알은 지나가고, 손을 대야 열린다
		g.box.guard(true)
	return g

func vent() -> SteamVent:
	return _ends[0] as SteamVent

func prey() -> BossSentinel:
	var d: Node = stage.host.sentinel_director
	var b: Variant = d.get("boss") if d != null else null
	return b as BossSentinel if is_instance_valid(b) and not (b as BossSentinel).dead else null

# 지금 보스가 지나가면 떨어뜨릴 수 있는가.
func ready_now() -> bool:
	return ours and not used and not spent and charge >= 1.0

# 아직 쓸 수 있는 구멍인가.
func alive() -> bool:
	return not used and not crushed

# 끊기로 한 판에서만 배전함을 두고 말한다. 다른 판의 요원은 막 1부터 배전함을 쏘아 왔다.
func cue() -> bool:
	var b: BossSentinel = prey()
	return stage.sworn("steam") and not GameState.story_mode and not box.done and b != null and not b.intro_hold

# ─── 옛 VEIL ───

# 제 보스가 구멍 위에 있는 동안에는 뿜지 않는다.
func _beat(delta: float) -> void:
	var b: BossSentinel = prey()
	var on: bool = b != null and not b.intro_hold and not b.self_destruct_active
	if on:
		_t += delta
		if _t >= EVERY:
			_t -= EVERY
			if not b.reaches(x, COLUMN + 60.0):
				_call(vent())
	for c in lines:
		c.rush = move_toward(c.rush, 1.0 if on and _t >= 0.0 and _t < call_k else 0.0, delta * 6.0)

# ─── VEIL ───

# 하늘빛이 구멍에 닿았다. 뿜지 않고 김을 모은다.
func _greet(end: Node2D) -> void:
	(end as SteamVent).take()
	_sigh_at(end.global_position, -2.0)
	FxLight.flash(end.global_position + Vector2(0.0, -40.0), CutCable.CYAN, 2.0, 260.0, 0.6, 60.0, 5.0)

func _sigh_at(at: Vector2, db: float) -> void:
	SfxPlayer.play_at("hatch_open", at, db, 1.2, "boss_steam")
	Fx.steam_puff(stage.host, at + Vector2(0.0, -8.0), Vector2.UP, 1.5, _mist())

func _work(delta: float) -> void:
	_burst_t = maxf(0.0, _burst_t - delta)
	var b: BossSentinel = prey()
	_remind(delta, b)
	if box != null:
		box.sought = alive() and not ours and (wanted or not GameState.boss_holes.is_empty()) and b != null
	if ours and not used and b != null and taken(vent()):
		charge = minf(1.0, charge + delta / CHARGE)
	else:
		charge = move_toward(charge, 0.0, delta * 6.0)
	near = 0.0
	if b == null or not alive():
		return
	near = 1.0 - clampf((absf(b.global_position.x - x) - COLUMN - BossSentinel.BODY_HALF) / SEEN_FROM, 0.0, 1.0)
	if (ready_now() or (tripped and vent().is_bursting())) and b.reaches(x, COLUMN) and b.scald(x):
		_strike(b)

# 총으로만 버티는 요원에게 한 번 알려 준다. 두 구멍이 함께 세다가 요원에게 가까운 쪽을 가리킨다. 끊기로 한 판에는 그 판의 말이 따로 있다(cue).
func _remind(delta: float, b: BossSentinel) -> void:
	if _idle >= IDLE or b == null or b.intro_hold or stage.sworn("steam") or not GameState.boss_holes.is_empty():
		return
	_idle += delta
	if _idle < IDLE:
		return
	var p: Player = stage.agent()
	var pick: SentinelSteam = null
	for d in stage.get("devices"):
		var g := d as SentinelSteam
		if g == null:
			continue
		g._idle = IDLE
		if g.ours:
			return                       # 하나라도 이어받았으면 할 줄 아는 요원이다
		if p != null and (pick == null or absf(g.x - p.global_position.x) < absf(pick.x - p.global_position.x)):
			pick = g
	if pick != null:
		pick.wanted = true
		stage.host._show_veil_subtitle("구멍 옆 배전함에 손을 대 주세요. 저 증기, 쓸 수 있을 것 같은데요.", 3.4)

# 보스를 맞혔다. 김이 보스의 높이까지 솟는다.
func _strike(b: BossSentinel) -> void:
	used = true
	charge = 0.0
	_burst_t = SteamVent.BURST
	var v: SteamVent = vent()
	v.plume_height = maxf(0.0, ground - b.global_position.y - v.height + 60.0)
	v.blow()
	var at := Vector2(x, ground)
	SfxPlayer.play_at("spike_hit", at, 0.0, 0.8, "steam_hit")
	for i in 5:
		Fx.steam_puff(stage.host, at.lerp(b.global_position, float(i) / 4.0), Vector2.UP, 2.4, _mist())
	Fx.shockwave(stage.host, b.global_position, 170.0, _mist())
	FxLight.flash(b.global_position + Vector2(0.0, 60.0), CutStage.HOT if spent else CutCable.CYAN, 3.4, 460.0, 0.5, 70.0, 5.0)
	stage.quake(9.0, 0.3)
	stage.freeze(0.06, 0.4, 0.14)
	b.fell.connect(_on_fell, CONNECT_ONE_SHOT)

func _on_fell(_at: Vector2) -> void:
	crushed = true
	ours = false
	var hole: int = roundi(x)
	if not hole in GameState.boss_holes:
		GameState.boss_holes.append(hole)
	_crush(vent())
	for c in lines:
		c.paint(Color(0.0, 0.0, 0.0))
		c.rush = 0.0
	if box != null and not box.done:         # 합선되기만 한 함. 이제 전기가 오지 않는다
		box.done = true
		box.guard(true)
	Fx.shards(stage.host, Vector2(x, ground - 6.0), Color(0.46, 0.48, 0.54), 1.4, 6.0)

# 떨어진 몸에 눌린 구멍. 등이 꺼지고 다시 뿜지 않는다.
static func _crush(v: SteamVent) -> void:
	v.plume_height = 0.0
	v.quench()

# ─── 끊기로 한 판 ───

func _on_cut() -> void:
	if stage.sworn("steam"):
		_trip()
	else:
		super()

# 함은 달린 채로 합선된다. 전기가 케이블을 타고 몰려가 구멍이 한 번 크게 뿜고, 비어 있었으면 옛 VEIL 이 차단기를 도로 올린다.
func _trip() -> void:
	spent = true
	tripped = true
	_halt(vent())
	stage.cuts += 1
	stage.idle_t = 0.0
	SfxPlayer.play_at("line_cut", box.home)
	Fx.spark_shower(stage.host, box.home, 2.0, box.tint)
	Fx.shockwave(stage.host, box.home, 120.0, box.tint)
	FxLight.flash(box.home, box.tint, 3.4, 460.0, 0.45, 70.0, 5.0)
	stage.quake(6.0, 0.22)
	for c in lines:
		c.paint(CutStage.HOT)
		c.rush = 1.0
	if not await stage.rest(0.12) or not is_inside_tree():
		return
	SfxPlayer.play_at("thread_burn", box.home, 0.0, 0.85)
	var v: SteamVent = vent()
	v.height = 300.0
	v.plume_height = REACH_UP - 300.0
	v.take(CutStage.HOT)
	v.blow()
	_blast(v)
	stage.quake(5.0, 0.18)
	if not await stage.rest(SteamVent.BURST + 0.1) or not is_inside_tree() or used:
		return
	v.quench()
	v.height = 220.0
	v.plume_height = 0.0
	for c in lines:
		c.paint(Color(0.0, 0.0, 0.0))
		c.rush = 0.0
	if not await stage.rest(REFIT) or not is_inside_tree() or prey() == null or prey().self_destruct_active:
		return
	spent = false
	tripped = false
	v.dark = false
	v.give_back()
	for c in lines:
		c.paint(CutCable.VIOLET)
		c.rush = 1.0
	_t = -0.5
	box.rearm()

# ─── 그림 ───

func _draw_light(ci: Node2D) -> void:
	super(ci)
	if charge <= 0.01:
		return
	# 구멍에서 보스의 높이까지 선 옅은 하늘빛 기둥. 보스가 다가올수록 진해진다. 자리는 배전함에서 잰다.
	var b: BossSentinel = prey()
	var foot: Vector2 = Vector2(x, ground) - position
	var tall: float = clampf(ground - b.global_position.y + 70.0, 200.0, REACH_UP) if b != null else 300.0
	tall *= smoothstep(0.0, 1.0, charge)
	var k: float = lerpf(0.34, 1.0, near * near) * charge
	var c: Color = CutCable.CYAN
	var t: float = Time.get_ticks_msec() * 0.001
	Fx.haze(ci, foot, foot + Vector2(0.0, -tall), SteamVent.WIDTH * 0.5, Color(c.r, c.g, c.b, 0.30 * k), Color(c.r, c.g, c.b, 0.10 * k), 14.0)
	for side: float in [-1.0, 1.0]:
		var edge: Vector2 = foot + Vector2(side * SteamVent.WIDTH * 0.5, -6.0)
		Fx.thread(ci, edge, edge + Vector2(0.0, 6.0 - tall), 4.0, Color(c.r, c.g, c.b, 0.34 * k), 1.0)
	var n: int = 5 + int(tall / 60.0)
	for i in n:
		var f: float = fposmod(t * (0.16 + 0.24 * near) + float(i) / float(n), 1.0)
		Fx.shape(ci, FxRecipes.K_STEAM, foot + Vector2(sin(float(i) * 2.4 + t) * 12.0, -14.0 - f * (tall - 30.0)), Vector2(15.0 + 6.0 * f, 24.0 + 8.0 * f),
			Color(0.62, 0.94, 1.0, 0.40 * k * smoothstep(1.0, 0.86, f)), 0.10 + 0.40 * f, i * 9 + 3)
