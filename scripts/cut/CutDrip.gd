class_name CutDrip
extends CutPipes

# 케이블로 조종되는 천장의 뜨거운 물. 배전함 하나가 관 여럿을 거느린다. 옛 VEIL 이 쥔 동안에는 두 패로 번갈아 한 덩이씩 떨어지고, 밑에 선 것은 경비라도 덴다.
# 배전함이 뜯기면 하늘빛이 천장의 케이블을 타고 나아가며 가까운 관부터 차례로 쏟아진다. 밑에 선 적은 쓰러지고, 바닥에서 인 김이 둘레를 가린다.
# 그다음부터는 적이 관 밑을 지날 때 쏟아지고, 저격수가 요원을 겨누면 그 사이에 있는 관에서 물을 쏟아 김으로 가린다.
# 증기(CutSteam)처럼 요원을 밀어 올리지는 않는다.
#
# 관은 "drips" 가 이미 세워 두었다(CondensateDrip). 이 스크립트는 그것을 언제 쏟을지 정하고, 떨어지는 물에 닿은 적을 친다.

const RUN: float = 86.0                  # 케이블은 관의 끝에서 이만큼 위를 지난다
const SPAN: float = 260.0                # 케이블을 천장에 매단 봉과 봉 사이는 이보다 좁다
const TRIP: float = 42.0                 # 적이 관의 바로 밑에서 이만큼 안에 오면 쏟아진다
const WIDE: float = 58.0                 # 그 물에 맞는 둘레
const WAVE: float = 92.0                 # 이어받는 순간에는 바닥에서 튄 물이 여기까지 닿는다
const DROP: float = 22.0                 # 옛 VEIL 이 떨어뜨린 한 덩이에 맞는 반 너비
const REST: float = 3.4                  # 한 관이 다시 쏟기까지. 그사이에 다른 적은 지나간다
const CLEAR: float = 14.0                # 경비가 물이 떨어질 자리에서 이만큼 더 떨어져 선다(Peril)
const HURT: int = 2                      # 정예와 방패병이 다치는 정도. 나머지는 쓰러진다
const SHOOK: float = 1.5                 # 물을 맞고도 쓰러지지 않은 적이 정신을 못 차리는 시간. 방패도 내려가 있다
const LEAD: float = 0.5                  # 저격수의 선이 굳기까지 걸리는 시간(SniperBehavior 의 AIM_TIME - LOCK_TIME)
const BLIND: float = 1.8                 # 김에 휩싸인 적이 요원을 놓치고 있는 시간

var ground: float = 600.0
var _cool: Dictionary = {}               # 관 → 다시 쏟을 수 있을 때까지
var _wet: Dictionary = {}                # 관 → 이번 물에 이미 맞은 적의 번호들
var _reach: Dictionary = {}              # 관 → 이번 물이 맞히는 반 너비

# 본편의 방 자료 한 항목으로 세운다(항목의 뜻은 CutRoom 의 머리말).
static func place(s: CutStage, one: Dictionary) -> CutDrip:
	var g := CutDrip.new()
	g.stage = s
	g.ground = s.host.GROUND_Y
	g._t = g.beat - 0.4
	var ends: Array[Node2D] = []
	var run: float = INF
	for n in s.host.get_tree().get_nodes_in_group("condensate_drip"):
		var v := n as CondensateDrip
		for x in one["drips"]:
			if absf(float(x) - v.global_position.x) < 2.0:
				v.cord()
				v.landed.connect(g._on_landed.bind(v))
				run = minf(run, v.src_y - RUN)
				ends.append(v)
	var at: Vector2 = one["box"]
	g._wire(at, run, run, at.y - 52.0, 29.0, ends)
	return g

func _ready() -> void:
	super()
	var up: float = lines[0].path[0].y - 24.0 - position.y      # 기둥은 케이블이 지나는 높이까지 선다
	for c in lines:
		_string(c)
	if BakedDevice.here(CutBox.PAGE):
		CutPole.post(BakedDevice.new(), ground - position.y, up).commit(self, CutPole.BACK, "Post")
		_crown(Vector2(0.0, -92.0))

# 관과 관 사이의 케이블을 천장에 매단다. 관이 붙들고 있는 자리에는 봉을 더하지 않는다.
func _string(c: CutCable) -> void:
	var xs: Array = []
	var rods: Array = []
	for p in c.path:
		if is_equal_approx(p.y, c.path[0].y):
			xs.append(p.x)
	for i in range(1, xs.size()):
		var n: int = int(ceilf(absf(float(xs[i]) - float(xs[i - 1])) / SPAN))
		for k in range(1, n):
			rods.append(lerpf(float(xs[i - 1]), float(xs[i]), float(k) / float(n)))
	c.string_up(rods)

# 이어받으면 이 물이 맡을 적인가(CutRoom.covers).
func covers(e: Enemy) -> bool:
	return _ends.any(func(v: Node2D) -> bool: return _under(v, e, WAVE))

# ─── 옛 VEIL ───

func _call(end: Node2D) -> void:
	(end as CondensateDrip).form()
	_wet.erase(end)
	_reach[end] = DROP

func _halt(end: Node2D) -> void:
	(end as CondensateDrip).hush()

# ─── 매 틱 ───

# 이 관의 밑에 있는가. 관보다 낮고, 물이 떨어질 바닥보다 높다.
func _under(v: Node2D, e: Enemy, half: float) -> bool:
	var d := v as CondensateDrip
	return absf(e.global_position.x - d.global_position.x) <= half and e.global_position.y > d.src_y and e.global_position.y <= d.ground_y + 24.0

func _fits(e: Enemy) -> bool:
	return not e.harmless and not e.has_meta("avoid_only") and e.on_screen()

func _work(delta: float) -> void:
	var foes: Array[Enemy] = stage.foes()
	for end in _ends:
		var v := end as CondensateDrip
		if v.front() > -INF:
			_soak(v, foes)
		var x: float = v.global_position.x
		if not ours and v.falling():
			Peril.mark(v, x - DROP - CLEAR, x + DROP + CLEAR, v.ground_y)
		if not ours or not taken(v):
			continue
		_cool[v] = maxf(0.0, float(_cool.get(v, 0.0)) - delta)
		if float(_cool[v]) <= 0.0 and foes.any(func(e: Enemy) -> bool: return _fits(e) and not e.reels and _under(v, e, TRIP)):
			_pour(v, WIDE)
		elif float(_cool[v]) <= 0.0:
			Peril.mark(v, x - TRIP - CLEAR, x + TRIP + CLEAR, v.ground_y, true)
	if ours:
		_shade(foes)

# 떨어지는 물의 머리가 지나간 적을 친다. 옛 VEIL 의 물에는 비켜서지 못한 경비만 맞고, 요원의 몫은 아니다. 요원을 다치게 하는 일은 관이 스스로 한다(CondensateDrip._check_hit).
func _soak(v: CondensateDrip, foes: Array[Enemy]) -> void:
	var hit: Array = _wet.get_or_add(v, [])
	for e in foes:
		if not is_instance_valid(e) or e.dead or hit.has(e.get_instance_id()) or not _fits(e) or not _under(v, e, float(_reach.get(v, WIDE))):
			continue
		if v.front() < e.global_position.y - (0.0 if e.behavior.flies else 46.0) or (e.behavior.flies and not v.pouring()):
			continue
		hit.append(e.get_instance_id())
		if not v.pouring():
			CutStage.strike(e, 1, 0, false)
			if not e.spent() and not e.behavior.flies:
				e.dazzle(0.6, e.global_position.x + float(e.dir))
			continue
		Fx.splash(stage.host, e.global_position + Vector2(0.0, -40.0), 1.2, CondensateDrip.POURED)
		var tough: bool = e.elite or e.behavior.id == "shield" or e.behavior.flies
		CutStage.wound(e, HURT if tough else maxi(e.hp, HURT), e.dir if e.elite else 0, float(_reach.get(v, WIDE)) >= WAVE)
		if not e.spent() and not e.behavior.flies:
			e.dazzle(SHOOK, e.global_position.x + float(e.dir))

# ─── VEIL ───

# 하늘빛이 막 닿은 관.
func _greet(end: Node2D) -> void:
	(end as CondensateDrip).take()
	_pour(end as CondensateDrip, WAVE)

func _pour(v: CondensateDrip, half: float) -> void:
	v.pour()
	_wet.erase(v)
	_reach[v] = half
	_cool[v] = REST
	hum = maxf(hum, 0.6)
	if _near(v.global_position.x):
		SfxPlayer.play_at("hatch_open", Vector2(v.global_position.x, v.src_y), -2.0, 1.0, "jet")
		FxLight.flash(Vector2(v.global_position.x, v.src_y + 20.0), CutCable.CYAN, 2.0, 260.0, 0.4, 70.0, 5.0)

# 물이 바닥을 때렸다. VEIL 이 쏟은 물에서는 김이 자욱하게 일고, 그 속에 남은 적은 요원을 놓친다.
func _on_landed(v: CondensateDrip) -> void:
	if not v.pouring():
		return
	var at := Vector2(v.global_position.x, v.ground_y)
	SteamCloud.rise(stage.host, at)
	if _near(at.x):
		SfxPlayer.play_at("spike_hit", at, 0.0, 1.0, "water_hit")
		stage.quake(4.0, 0.14)
	for e in stage.foes():
		if e.behavior.flies or not _fits(e) or absf(e.global_position.x - at.x) > SteamCloud.HALF.x or absf(e.global_position.y - at.y) > SteamCloud.HALF.y:
			continue
		e.senses.dazed = maxf(e.senses.dazed, BLIND)
		e.senses.go_blind()

# 저격수가 요원을 겨누기 시작하면 그 사이에 김을 친다. 겨누는 데 0.8초가 걸리고 물은 그 전에 바닥에 닿는다.
# 요원이 달리고 있으면 선이 굳을 때 있을 자리를 가리고, 그럴 관이 없으면 지금 자리를 가린다.
func _shade(foes: Array[Enemy]) -> void:
	var p: Player = stage.agent()
	var chest: Vector2 = p.global_position + Vector2(0.0, -28.0)
	for e in foes:
		if not is_instance_valid(e) or e.dead or e.behavior.id != "sniper" or not e.behavior.is_telegraphing():
			continue
		var eye: Vector2 = e.global_position + Vector2(0.0, -20.0)
		if SteamCloud.hides(eye, chest):
			continue
		var v: CondensateDrip = _between(eye, chest + Vector2(p.velocity.x * LEAD, 0.0))
		if v == null:
			v = _between(eye, chest)
		if v != null:
			_pour(v, WIDE)

# 두 자리 사이를 김으로 가릴 수 있는 관. 여럿이면 요원에게 가까운 것을 쓴다.
func _between(eye: Vector2, chest: Vector2) -> CondensateDrip:
	var best: CondensateDrip = null
	for end in _ends:
		var v := end as CondensateDrip
		if not taken(v) or float(_cool.get(v, 0.0)) > 0.0 or not SteamCloud.would_hide(Vector2(v.global_position.x, v.ground_y), eye, chest):
			continue
		if best == null or absf(v.global_position.x - chest.x) < absf(best.global_position.x - chest.x):
			best = v
	return best

# ─── 그림 ───

func _draw() -> void:
	if _head == null and box != null and not guest:
		draw_rect(Rect2(-5.0, -62.0, 10.0, ground - position.y + 62.0), Color(0.13, 0.14, 0.165))
		draw_rect(Rect2(-17.0, -118.0, 34.0, 52.0), Color(0.17, 0.18, 0.21))
