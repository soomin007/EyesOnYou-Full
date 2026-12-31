class_name CutSteam
extends CutPipes

# 케이블로 조종되는 바닥의 증기. 배전함 하나가 분출구 여럿을 거느린다. 옛 VEIL 이 쥔 동안에는 두 패로 번갈아 뿜고, 밑에 선 것은 경비라도 덴다.
# 배전함이 뜯기면 하늘빛이 바닥을 따라 나아가며 가까운 구멍부터 차례로 솟고, 둘레에 선 적이 떠올랐다가 떨어지며 쓰러진다.
# 그다음부터는 적이 구멍 위에 올 때마다 솟는다. 요원이 구멍에서 뛰면 김이 밀어 올려, 두 번 뛰어서는 닿지 않는 데까지 오른다.
#
# 분출구는 "steam_vents" 가 이미 세워 두었다(SteamVent). 이 스크립트는 그것을 언제 뿜을지 정하고, 뿜는 김에 닿은 적과 요원을 옮긴다.

const TRIP: float = 34.0                 # 적이 구멍의 가운데에서 이만큼 안에 오면 솟는다. 뿜는 구멍의 반 너비(32)와 같은 크기다
const WIDE: float = 60.0                 # 그때 함께 떠오르는 둘레
const WAVE: float = 92.0                 # 이어받는 순간에는 구멍의 가장자리에서 60 밖까지 닿는다
const REST: float = 3.4                  # 한 구멍이 다시 솟기까지. 그사이에 다른 적은 지나간다. 요원을 밀어 올리는 일에는 쉬는 시간이 없다
const TOSS: float = 620.0                # 적이 떠오르는 빠르기. 137px 까지 오르고 0.9초 뒤에 떨어진다
const HEAD: float = 56.0                 # 발에서 머리끝까지
const LIFT: float = 700.0                # 요원을 밀어 올리는 빠르기. 기둥을 벗어난 다음에도 175px 을 더 오른다
const PUSH: float = 4200.0
const RIDE: float = 40.0                 # 요원이 김을 타는 반 너비
const HURT: int = 2                      # 정예와 방패병이 다치는 정도. 나머지는 쓰러진다
const SHOOK: float = 1.5                 # 떨어진 다음에도 쓰러지지 않은 적이 정신을 못 차리는 시간. 방패도 내려가 있다

const CLEAR: float = 12.0                # 경비가 구멍의 가장자리에서 이만큼 더 떨어져 선다(Peril)
const TALL: float = 300.0                # 맡긴 분출구의 기둥 높이. 방에 있던 구멍은 방 자료의 높이를 따른다

var ground: float = 600.0
var _cool: Dictionary = {}               # 분출구 → 다시 솟을 수 있을 때까지
var _burnt: Dictionary = {}              # 분출구 → 이번에 뿜은 김에 이미 덴 적의 번호들
var _aloft: Array = []                   # 떠오른 적 [적, 흐른 시간, 구멍의 x]

# 본편의 방 자료 한 항목으로 세운다(항목의 뜻은 CutRoom 의 머리말).
static func place(s: CutStage, one: Dictionary) -> CutSteam:
	var g := CutSteam.new()
	g.stage = s
	g.ground = s.host.GROUND_Y
	g._t = g.beat - 0.4
	var ends: Array[Node2D] = []
	for x in one["vents"]:
		var v: SteamVent = null
		for n in s.host.get_tree().get_nodes_in_group("steam_vent"):
			if absf(float(x) - (n as Node2D).global_position.x) < 2.0:
				v = n as SteamVent
		if v == null:                    # 방에 구워 둔 분출구가 없으면 스스로 바닥에 낸다. 막 3부터는 이렇게 놓는다
			v = SteamVent.new()
			v.position = Vector2(float(x), g.ground)
			v.height = TALL
			s.host.add_child(v)
		v.corded = true
		ends.append(v)
	var at: Vector2 = one["box"]
	if one.has("share"):
		g.box = one["share"]
		g.guest = true
	g._wire(at, g.ground + (27.0 if g.guest else 17.0), g.ground, at.y - 52.0, 20.0 if g.guest else 29.0, ends)
	return g

func _ready() -> void:
	super()
	if box != null and not guest and BakedDevice.here(CutBox.PAGE):
		CutPole.post(BakedDevice.new(), ground - box.home.y, CutPole.HEAD).commit(self, CutPole.BACK, "Post")
		_crown(Vector2(0.0, -92.0))

# 배전함도 케이블도 없이 바닥에 혼자 있는 분출구. 빛이 꺼져 있고 뿜지 않는다. 요원이 맡긴 증기를 다른 방에 세울 때와, 케이블을 끊어 멎게 할 때 쓴다.
# VEIL 이 wake 로 깨우면 이어받은 구멍과 똑같이 움직이고, sleep 으로 멎는다. 방의 "steam_vents" 는 읽지 않는다.
static func asleep(s: CutStage, at: Vector2) -> CutSteam:
	var g := CutSteam.new()
	g.stage = s
	g.position = at
	g.ground = at.y
	var v := SteamVent.new()
	v.position = at
	v.height = TALL
	s.host.add_child(v)
	v.quench()
	g._ends = [v]
	g._due = PackedByteArray([1])
	s.host.add_child(g)
	return g

func wake() -> void:
	ours = true
	hum = 1.0
	_due[0] = 0
	(_ends[0] as SteamVent).take()
	_sigh(-4.0)

func sleep() -> void:
	ours = false
	_due[0] = 1
	(_ends[0] as SteamVent).quench()
	_sigh(-7.0)

# 막 4에서 요원이 끊기로 한 증기. 배전함도 없이 식은 분출구만 남아 있다(CutRoom 의 "back").
static func cold(s: CutStage, one: Dictionary) -> void:
	for x in one["vents"]:
		asleep(s, Vector2(float(x), s.host.GROUND_Y))

func _kind() -> String:
	return "steam"

func _quench(end: Node2D) -> void:
	(end as SteamVent).quench()

func _dye(end: Node2D, on: bool) -> void:
	if on:
		(end as SteamVent).take()
	else:
		(end as SteamVent).give_back()

# 김의 빛. 합선으로 터질 때는 하늘빛이 아니다.
func _mist() -> Color:
	return Color(0.93, 0.91, 0.97) if spent else Color(0.72, 0.94, 1.0)

# 뿜지는 않고 김이 한 번 새어 나온다.
func _sigh(db: float) -> void:
	SfxPlayer.play_at("hatch_open", global_position, db, 1.2, "boss_steam")
	Fx.steam_puff(stage.host, global_position + Vector2(0.0, -8.0), Vector2.UP, 1.3, Color(0.72, 0.94, 1.0))

# 이어받으면 이 증기가 맡을 적인가(CutRoom.covers).
func covers(e: Enemy) -> bool:
	return _ends.any(func(v: Node2D) -> bool: return _over(v, e, WAVE))

# ─── 옛 VEIL ───

func _call(end: Node2D) -> void:
	(end as SteamVent).warm()
	_burnt.erase(end)
	if _near(end.global_position.x):
		get_tree().create_timer(SteamVent.TELEGRAPH, false).timeout.connect(_roar.bind(end))

func _roar(end: Node2D) -> void:
	if is_instance_valid(end) and (end as SteamVent).is_bursting() and not ours:
		SfxPlayer.play_at("hatch_open", end.global_position, -5.0, 1.2, "boss_steam")

func _halt(end: Node2D) -> void:
	(end as SteamVent).hush()

# ─── 매 틱 ───

func _over(v: Node2D, e: Enemy, half: float) -> bool:
	var up: float = v.global_position.y - e.global_position.y
	return absf(e.global_position.x - v.global_position.x) <= half and up >= -24.0 and up <= (v as SteamVent).height + 20.0

func _fits(e: Enemy) -> bool:
	return not e.harmless and not e.has_meta("avoid_only") and e.on_screen()

func _work(delta: float) -> void:
	for end in _ends:
		var v := end as SteamVent
		var x: float = v.global_position.x
		if not ours:
			if v.is_hot():
				Peril.mark(v, x - SteamVent.WIDTH * 0.5 - CLEAR, x + SteamVent.WIDTH * 0.5 + CLEAR, v.global_position.y)
			if v.is_bursting():
				_scald(v)
			continue
		if not taken(v):
			continue
		_cool[v] = maxf(0.0, float(_cool.get(v, 0.0)) - delta)
		if float(_cool[v]) <= 0.0 and stage.foes().any(func(e: Enemy) -> bool: return _fits(e) and _over(v, e, TRIP) and not _flying(e)):
			_erupt(v, WIDE)
		elif float(_cool[v]) <= 0.0:
			Peril.mark(v, x - TRIP - CLEAR, x + TRIP + CLEAR, v.global_position.y, true)
	if ours:
		_ride(delta)
	_drop(delta)

# 옛 VEIL 이 뿜은 김에 뛰어든 경비가 덴다. 비켜서지 못하고 달려들던 적뿐이고, 요원의 몫은 아니다. 요원을 다치게 하는 일은 분출구가 스스로 한다(SteamVent._check_hit).
func _scald(v: SteamVent) -> void:
	var seen: Array = _burnt.get_or_add(v, [])
	for e in stage.foes():
		if _fits(e) and not e.behavior.flies and _over(v, e, SteamVent.WIDTH * 0.5) and not seen.has(e.get_instance_id()):
			seen.append(e.get_instance_id())
			CutStage.strike(e, 1, 0, false)
			if not e.spent() and not e.behavior.flies:
				_fling(e, 0.62)

# ─── VEIL ───

# 하늘빛이 막 닿은 구멍. 둘레까지 크게 솟는다.
func _greet(end: Node2D) -> void:
	(end as SteamVent).take(CutStage.HOT if spent else SteamVent.OURS)
	_erupt(end as SteamVent, WAVE)
	if _near(end.global_position.x):
		stage.quake(5.0, 0.18)
		for side: float in [-1.0, 1.0]:
			for i in 3:
				Fx.steam_puff(stage.host, end.global_position + Vector2(side * (34.0 + 22.0 * float(i)), -6.0), Vector2(side, -0.35).normalized(), 1.5 - 0.3 * float(i), _mist())

func _erupt(v: SteamVent, half: float) -> void:
	v.blow()
	_cool[v] = REST
	hum = maxf(hum, 0.6)
	_blast(v)
	for e in stage.foes():
		if not _fits(e) or not _over(v, e, half) or _flying(e):
			continue
		if e.behavior.flies:
			CutStage.strike(e, HURT, 0, true)
		else:
			_fling(e, 1.0)
			_aloft.append([e, 0.0, v.global_position.x, half >= WAVE])

func _blast(v: SteamVent) -> void:
	if not _near(v.global_position.x):
		return
	SfxPlayer.play_at("spike_hit", v.global_position, 0.0, 0.8, "steam_hit")
	Fx.steam_puff(stage.host, v.global_position + Vector2(0.0, -8.0), Vector2.UP, 2.4, _mist())
	FxLight.flash(v.global_position + Vector2(0.0, -70.0), CutStage.HOT if spent else CutCable.CYAN, 2.4, 300.0, 0.45, 70.0, 5.0)

# 적 하나를 띄운다. 떠 있는 동안에는 아무것도 하지 못한다.
func _fling(e: Enemy, k: float) -> void:
	e.dazzle(1.0 * k, e.global_position.x + float(e.dir))
	var up: float = TOSS * k * (0.94 + 0.12 * fposmod(e.global_position.x * 0.0618, 1.0))
	e.velocity = Vector2(0.0, -minf(up, sqrt(2.0 * Enemy.GRAVITY * _headroom(e))))
	e.move_and_slide()                   # 바닥에서 발을 뗀 것으로 만든다. 딛고 있는 몸에는 빠르기가 남지 않는다(Enemy.apply_gravity)

# 머리 위의 발판까지 남은 높이. 살아남은 적이 떠오르다가 발판을 뚫고 지나가면 종이판처럼 보인다.
func _headroom(e: Enemy) -> float:
	var room: float = 200.0
	for dx: float in [-18.0, 0.0, 18.0]:
		var top: Vector2 = e.global_position + Vector2(dx, -HEAD)
		var q := PhysicsRayQueryParameters2D.create(top, top + Vector2(0.0, -200.0), 1, [e.get_rid()])
		var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			room = minf(room, maxf(top.y - (hit["position"] as Vector2).y - 6.0, 14.0))
	return room

func _flying(e: Enemy) -> bool:
	return _aloft.any(func(a: Array) -> bool: return is_same(a[0], e))

# 떠올랐던 적이 떨어진다. 이어받는 순간에 떠오른 적은 바닥에 부딪히며 쓰러지고, 그 뒤로는 크게 다친 채 한동안 정신을 못 차린다.
func _drop(delta: float) -> void:
	for k in range(_aloft.size() - 1, -1, -1):
		var a: Array = _aloft[k]
		if not is_instance_valid(a[0]) or (a[0] as Enemy).spent():
			_aloft.remove_at(k)
			continue
		var e: Enemy = a[0]
		a[1] = float(a[1]) + delta
		if float(a[1]) < 0.2 or not e.is_on_floor():
			continue
		_aloft.remove_at(k)
		var tough: bool = e.elite or e.behavior.id == "shield"
		Fx.smoke_pop(stage.host, e.global_position + Vector2(0.0, -4.0), 0.7, Color(0.62, 0.66, 0.68))
		CutStage.wound(e, HURT if tough else maxi(e.hp, HURT), e.dir if e.elite else 0, a[3])
		if not e.spent():
			e.dazzle(SHOOK, e.global_position.x + float(e.dir))

# 요원이 구멍에서 뛰었거나 솟는 김 속에 떠 있으면 밀어 올린다. 대시하는 동안에는 건드리지 않고, 뛴 횟수도 그대로다.
func _ride(delta: float) -> void:
	var p: Player = stage.agent()
	if stage.quiet() or p.is_on_floor() or p.dash_timer > 0.0:
		return
	for end in _ends:
		var v := end as SteamVent
		var up: float = v.global_position.y - p.global_position.y
		if not taken(v) or absf(p.global_position.x - v.global_position.x) > RIDE or up < -4.0 or up > v.height:
			continue
		if not v.is_bursting():
			if p.velocity.y >= 0.0:
				continue                 # 떨어지면서 스친 것으로는 솟지 않는다
			v.blow()
			_blast(v)
			hum = maxf(hum, 0.6)
		if p.velocity.y > -LIFT:
			p.velocity.y = maxf(p.velocity.y - PUSH * delta, -LIFT)

# ─── 그림 ───

func _draw() -> void:
	if _head == null and box != null and not guest:
		draw_rect(Rect2(-5.0, -62.0, 10.0, ground - box.home.y + 62.0), Color(0.13, 0.14, 0.165))
		draw_rect(Rect2(-17.0, -118.0, 34.0, 52.0), Color(0.17, 0.18, 0.21))
