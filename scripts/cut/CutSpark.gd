class_name CutSpark
extends CutPipes

# 케이블로 조종되는 바닥의 전기. 배전함 하나가 전기 구역(CutArc) 둘이나 셋을 거느린다.
# 옛 VEIL 이 쥔 동안에는 번갈아 흐르고, 그 바닥을 딛고 선 것은 경비라도 감전된다. 뛰어 있으면 맞지 않는다.
# 배전함이 뜯기면 하늘빛이 케이블을 따라 나아가며, 닿은 구역마다 한 번 크게 흘러 서 있던 적을 친다. 쇠 받침이 있으면 발판 위의 적까지 친다.
# 그다음부터는 적이 구역에 들어설 때마다 흐른다. 요원은 그 위를 달려도 된다.
#
# 전기는 끝까지 죽이지 않는다. 한 번에 두 칸을 깎고, 남은 적은 굳어 선다. 방패병은 방패를 떨어뜨려 한동안 앞이 열린다. 마무리는 요원의 몫이다.

const WAVE: float = 70.0                 # 이어받는 순간에는 전극 밖으로 이만큼 더 번진다
const REST: float = 3.4                  # 한 구역이 다시 흐르기까지. 그사이에 다른 적은 지나간다
const CLEAR: float = 14.0                # 경비가 전극에서 이만큼 더 떨어져 선다(Peril)
const HURT: int = 2                      # 정예와 방패병이 다치는 정도. 나머지는 쓰러진다
const NUMB: float = 1.2                  # 쓰러지지 않은 적이 굳어 있는 시간
const HELD: float = 1.8                  # 어두운 방에서 굳어 있는 시간
const SLACK: float = 4.0                 # 방패병이 방패를 다시 들기까지
const BUZZ: float = 0.7                  # 옛 VEIL 의 전기에 경비가 굳는 시간
const AGAIN: float = 4.5                 # 한 번 맞은 적이 다시 맞기까지. 구역을 건너는 동안 한 번만 맞는다
const EDGE: float = 50.0                 # 화면 가장자리에서 이만큼 들어와야 보인 것으로 친다
const LONE: float = 120.0                # 맡긴 구역의 너비
const CLOSE: float = 60.0                # 기둥에서 이만큼도 떨어지지 않은 전극에는 케이블을 물리지 않는다

var ground: float = 600.0
var _cool: Dictionary = {}               # 구역 → 다시 흐를 수 있을 때까지
var _struck: Dictionary = {}             # VEIL 의 전기에 맞은 적의 번호와 그때부터 흐른 시간
var _owed: Dictionary = {}               # 이어받은 뒤 아직 끝까지 보이지 않은 구역. 값은 그동안 이미 맞은 적의 번호들이다

# 본편의 방 자료 한 항목으로 세운다(항목의 뜻은 CutRoom 의 머리말).
static func place(s: CutStage, one: Dictionary) -> CutSpark:
	var g := CutSpark.new()
	g.stage = s
	g.ground = s.host.GROUND_Y
	g._t = g.beat - 0.4
	var at: Vector2 = one["box"]
	var ends: Array[Node2D] = []
	for z in one["zones"]:
		ends.append(g._lay(z, at.x))
	for l: Array in one.get("legs", []):
		for deck: Dictionary in s.host._map_data.get("platforms", []):
			if (deck["pos"] as Vector2).is_equal_approx(l[2]):
				(ends[int(l[0])] as CutArc).leg(float(l[1]), deck)
	if one.has("share"):
		g.box = one["share"]
		g.guest = true
	g._wire(at, g.ground + (27.0 if g.guest else 17.0), g.ground, at.y - 52.0, 20.0 if g.guest else 29.0, ends)
	return g

# z 가 수이면 방 자료의 "arc_zones" 에 있는 구역이고, 사전이면 그 자리에 새로 세운다.
func _lay(z: Variant, from: float) -> CutArc:
	var a: CutArc = null
	if z is Dictionary:
		a = CutArc.bare(stage.host, Vector2(float(z["x"]), float(z.get("y", ground))), float(z["w"]))
	else:
		var d: Dictionary = (stage.host._map_data["arc_zones"] as Array)[int(z)]
		for n in stage.host.get_tree().get_nodes_in_group("electric_arc"):
			if absf((n as Node2D).global_position.x - (float(d["x1"]) + float(d["x2"])) * 0.5) < 2.0:
				a = CutArc.over(stage.host, n as ElectricArc)
	a.side = 1.0 if a.position.x < from else -1.0
	return a

# 케이블은 배전함에 가까운 전극에 물린다. 그 전극이 케이블이 내려온 자리의 바로 옆이면 먼 쪽 전극까지 간다. 내려오자마자 되돌아 올라가면 케이블이 접힌다.
func _tap(end: Node2D) -> float:
	var a := end as CutArc
	var near: float = a.global_position.x + a.half * a.side
	return near if absf(near - position.x) > CLOSE else a.global_position.x - a.half * a.side

func _ready() -> void:
	super()
	if box != null and not guest and BakedDevice.here(CutBox.PAGE):
		CutPole.post(BakedDevice.new(), ground - box.home.y, CutPole.HEAD).commit(self, CutPole.BACK, "Post")
		_crown(Vector2(0.0, -92.0))

# 배전함도 케이블도 없이 바닥에 혼자 있는 구역. 빛이 꺼져 있고 흐르지 않는다. 요원이 맡긴 전기를 다른 방에 세울 때와, 케이블을 끊어 멎게 할 때 쓴다.
# VEIL 이 wake 로 깨우면 이어받은 구역과 똑같이 움직이고, sleep 으로 멎는다. 방의 "arc_zones" 는 읽지 않는다.
static func asleep(s: CutStage, at: Vector2) -> CutSpark:
	var g := CutSpark.new()
	g.stage = s
	g.position = at
	g.ground = at.y
	var a: CutArc = CutArc.bare(s.host, at, LONE)
	a.own(CutArc.NONE)
	g._ends = [a]
	g._due = PackedByteArray([1])
	s.host.add_child(g)
	return g

# 막 4에서 요원이 끊기로 한 전기. 전극만 서 있고 바닥은 흐르지 않는다(CutRoom 의 "back").
static func cold(s: CutStage, one: Dictionary) -> void:
	var g := CutSpark.new()
	g.stage = s
	g.ground = s.host.GROUND_Y
	for z in one["zones"]:
		g._lay(z, 0.0).own(CutArc.NONE)
	g.free()

func _kind() -> String:
	return "spark"

func _quench(end: Node2D) -> void:
	_owed.erase(end)
	(end as CutArc).own(CutArc.NONE)

func _dye(end: Node2D, on: bool) -> void:
	(end as CutArc).own(CutArc.VEIL if on else CutArc.OLD)

func wake() -> void:
	ours = true
	hum = 1.0
	_due[0] = 0
	(_ends[0] as CutArc).own(CutArc.VEIL)
	_crack(_ends[0], -6.0)

func sleep() -> void:
	ours = false
	_due[0] = 1
	(_ends[0] as CutArc).own(CutArc.NONE)
	_crack(_ends[0], -10.0)

func _crack(end: Node2D, db: float) -> void:
	if _near(end.global_position.x):
		SfxPlayer.play_at("spike_hit", end.global_position, db, 1.0, "arc_hit")

# 이어받으면 이 전기가 맡을 적인가(CutRoom.covers).
func covers(e: Enemy) -> bool:
	return _ends.any(func(a: Node2D) -> bool: return (a as CutArc).stands(e, WAVE) or (a as CutArc).perched(e))

# ─── 옛 VEIL ───

func _call(end: Node2D) -> void:
	if not LightsOut.on:
		(end as CutArc).warm()

func _halt(end: Node2D) -> void:
	(end as CutArc).hush()

# 옛 VEIL 의 전기는 딛고 선 것을 가리지 않는다. 한 번 흐르는 동안 한 번만 감전된다. 제 경비를 쓰러뜨리지는 않는다. 요원이 오기 전에 방이 비면 안 된다.
func _sting(a: CutArc) -> void:
	var p: Player = stage.agent()
	if a.bit.is_empty():
		a.bit.append(0)
		_crack(a, -9.0)
	if not stage.quiet() and not p.clear_protect and a.stands(p) and not a.bit.has(p.get_instance_id()):
		a.bit.append(p.get_instance_id())
		p.take_hit(1, false, "전기")
		SfxPlayer.play_at("spike_hit", p.global_position, 0.0, 1.0, "arc_hit")
	for e in stage.foes():
		if _fits(e) and a.stands(e) and not a.bit.has(e.get_instance_id()):
			a.bit.append(e.get_instance_id())
			if e.hp > 1:
				CutStage.strike(e, 1, e.dir if e.elite else 0, false)
			_numb(e, BUZZ, BUZZ)

# ─── 매 틱 ───

func _fits(e: Enemy) -> bool:
	return not e.harmless and not e.has_meta("avoid_only") and not e.behavior.flies and e.on_screen()

# 이미 굳어 섰거나 방금 맞은 적에게는 다시 흐르지 않는다.
# 차단기가 내려간 어두운 방에서는 한 사람을 한 번만 친다(_shock).
func _spared(e: Enemy) -> bool:
	if e.reels or (e.behavior is ShieldBehavior and (e.behavior as ShieldBehavior).state == ShieldBehavior.State.OPEN):
		return true
	var ago: float = float(_struck.get(e.get_instance_id(), INF))
	return ago < (INF if LightsOut.on else AGAIN)

func _work(delta: float) -> void:
	var p: Player = stage.agent()
	for id: int in _struck:
		_struck[id] += delta
	for end in _ends:
		var a := end as CutArc
		if LightsOut.on and a.who == CutArc.OLD:      # 차단기가 내려가면 옛 VEIL 의 전기는 멎는다. VEIL 이 이어받은 것만 남는다
			a.own(CutArc.NONE)
		a.agent = p if a.who == CutArc.VEIL and a.stands(p) else null
		var lo: float = a.global_position.x - a.half - CLEAR
		var hi: float = a.global_position.x + a.half + CLEAR
		if a.warming() or a.live():
			Peril.mark(a, lo, hi, a.global_position.y)
		if a.live():
			_sting(a)
		if a.who != CutArc.VEIL or not taken(a):
			continue
		if _owed.has(a):
			_surge(a)
		for i in a.legs.size():
			if _seen((a.legs[i].z + a.legs[i].w) * 0.5) and a.climb(i, delta):
				_shock(a, stage.foes().filter(func(e: Enemy) -> bool: return _fits(e) and a.on_deck(i, e)), 0.0)
		_cool[a] = maxf(0.0, float(_cool.get(a, 0.0)) - delta)
		if float(_cool[a]) > 0.0:
			continue
		var on: Array = stage.foes().filter(func(e: Enemy) -> bool: return _fits(e) and not _spared(e) and (a.stands(e) or a.perched(e)))
		if not on.is_empty():
			_shock(a, on, 0.0)
		elif not LightsOut.on:           # 어두운 방에서는 발소리로 꾀어 들이는 것이 놀이라, 경비가 알아채지 못한다
			Peril.mark(a, lo, hi, a.global_position.y, true)

# ─── VEIL ───

# 하늘빛이 막 닿은 구역. 전극 밖까지 크게 한 번 흐른다. 화면 밖에 있던 적은 요원의 눈앞에 들어올 때 맞는다.
# 보지 못한 곳에서 끝난 일은 상이 되지 않는다.
func _greet(end: Node2D) -> void:
	var a := end as CutArc
	a.tint = CutStage.HOT if spent else CutCable.CYAN      # 끊기로 한 장치면 VEIL 의 빛이 아니라 합선이 바닥을 친다
	a.own(CutArc.VEIL)
	_owed[a] = []
	_surge(a)

func _surge(a: CutArc) -> void:
	var v: Vector2 = stage.view_x()
	var lo: float = a.global_position.x - a.half - WAVE
	var hi: float = a.global_position.x + a.half + WAVE
	if hi < v.x + EDGE or lo > v.y - EDGE:
		return
	var done: Array = _owed[a]
	var on: Array = stage.foes().filter(func(e: Enemy) -> bool: return _fits(e) and _seen(e.global_position.x) and a.stands(e, WAVE) and not done.has(e.get_instance_id()) and not (LightsOut.on and _spared(e)))
	if done.is_empty() or not on.is_empty():
		done.append(0)
		for e: Enemy in on:
			done.append(e.get_instance_id())
		_shock(a, on, WAVE)
		stage.quake(4.0, 0.16)
	if lo > v.x + EDGE and hi < v.y - EDGE:
		_owed.erase(a)

func _seen(x: float) -> bool:
	var v: Vector2 = stage.view_x()
	return x > v.x + EDGE and x < v.y - EDGE

func _shock(a: CutArc, on: Array, more: float) -> void:
	_cool[a] = REST
	hum = maxf(hum, 0.6)
	var feet := PackedVector2Array()
	for e: Enemy in on:
		feet.append(e.global_position - a.global_position)
	a.snap(feet, more)
	_crack(a, 3.0)
	if _near(a.global_position.x):
		FxLight.flash(a.global_position + Vector2(0.0, -30.0), a.tint, 2.2, 320.0, 0.40, 70.0, 5.0)
	for e: Enemy in on:
		_struck[e.get_instance_id()] = 0.0
		if LightsOut.on:                                         # 어두운 방에서는 굳히기만 한다. 굳은 경비는 앞에서 쏘아도 한 발이다(NightRules.fells)
			_numb(e, HELD, SLACK)
			continue
		var tough: bool = e.elite or e.behavior.id == "shield"
		CutStage.wound(e, HURT if tough else maxi(e.hp, HURT), e.dir if e.elite else 0, more > 0.0)
		if not e.spent():
			_numb(e, NUMB, SLACK)

# 굳어 선다. 방패병은 방패가 내려가 앞이 열린다.
func _numb(e: Enemy, secs: float, slack: float) -> void:
	if e.behavior is ShieldBehavior:
		(e.behavior as ShieldBehavior).lower(slack)
	else:
		e.dazzle(secs, e.global_position.x + float(e.dir))

# ─── 그림 ───

func _draw() -> void:
	if _head == null and box != null and not guest:
		draw_rect(Rect2(-5.0, -62.0, 10.0, ground - box.home.y + 62.0), Color(0.13, 0.14, 0.165))
		draw_rect(Rect2(-17.0, -118.0, 34.0, 52.0), Color(0.17, 0.18, 0.21))
