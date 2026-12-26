class_name CutWeight
extends CutPipes

# 케이블로 조종되는 화물 추. 접속함 하나가 천장의 레일에 매달린 추 여럿을 거느린다. 옛 VEIL 이 쥔 동안에는 밑으로 들어온 것이 요원이든 경비든 그 위로 떨어진다.
# 접속함이 뜯기면 하늘빛이 레일의 케이블을 타고 나아가며, 밑에 적이 있는 추가 한 박자씩 어긋나게 떨어진다.
# 그다음부터는 낮게 매달려 있다가 적이 밑을 지나면 떨어지고, 요원이 딛고 서면 위층까지 올려 준다. 추 하나의 움직임은 CutLoad 에 있다.
#
# 박자가 아니라 밑에 들어온 것을 보고 움직이므로 CutPipes 의 박자(_beat)만 바꾸고, 케이블과 이어받는 물결과 신호등은 그대로 쓴다.

const GAP: float = 0.12                  # 이어받는 순간 추와 추 사이의 한 박자
const BERTH: float = 190.0               # 구르는 추들이 레일 끝에서 벌려 서는 사이
const OVER: float = 92.0                 # 레일은 맨 끝의 추에서 이만큼 더 나간다
const RODS: Array[float] = [236.0, 166.0, 253.0, 183.0, 258.0, 194.0]      # 레일을 매단 봉과 봉 사이. 되풀이되는 무늬로 보이지 않게 고르지 않다

var ground: float = 600.0
var roof: float = INF                    # 레일을 매단 봉이 박힌 천장. 적지 않으면 화면 위로 이어진다(CutPole.ROOF)
var rail := Vector2.ZERO                 # 레일의 왼쪽 끝과 오른쪽 끝
var _next: Array[CutLoad] = []           # 하늘빛이 닿아 떨어질 차례를 기다리는 추
var _wait: float = 0.0

# 본편의 방 자료 한 항목으로 세운다(항목의 뜻은 CutRoom 의 머리말).
static func place(s: CutStage, one: Dictionary) -> CutWeight:
	var g := CutWeight.new()
	g.stage = s
	g.ground = s.host.GROUND_Y
	g.roof = float(one.get("roof", INF))
	var ends: Array[Node2D] = []
	var roam: Vector2 = one.get("roam", Vector2.ZERO)
	for e in one["weights"]:
		var at: Vector2 = e if e is Vector2 else Vector2(float(e), INF)
		var w: CutLoad = CutLoad.of(s, at.x, g.ground, at.y, float(one.get("high", CutLoad.HIGH)))
		w.who = CutLoad.Who.OLD
		w.early = (one.get("early", []) as Array).any(func(x: Variant) -> bool: return absf(float(x) - at.x) < 2.0)
		w.lets = one.has("lets")
		w.span = roam
		w.lead = 230.0 + 150.0 * float(ends.size())
		w.berth = Vector2(roam.x + BERTH * float(ends.size()), roam.y - BERTH * float((one["weights"] as Array).size() - 1 - ends.size()))
		s.host.add_child(w)
		ends.append(w)
	var box_at: Vector2 = one["box"]
	var run: float = g.ground - CutLoad.RAIL - 17.0
	if one.has("share"):
		g.box = one["share"]
		g.guest = true
	g._wire(box_at, run, run, box_at.y - 52.0, 20.0 if g.guest else 29.0, ends)
	var xs: Array = ends.map(func(w: Node2D) -> float: return w.global_position.x)
	g.rail = Vector2(minf(float(xs.min()), roam.x if roam != Vector2.ZERO else INF) - OVER, maxf(float(xs.max()), roam.y) + OVER)
	g._lay_rail()
	return g

func _ready() -> void:
	super()
	if box != null and BakedDevice.here(CutBox.PAGE):
		# 다른 장치의 접속함에 함께 달렸으면(with) 땅에서 접속함까지의 기둥은 이미 서 있다. 거기서 레일까지만 잇는다.
		CutPole.post(BakedDevice.new(), -62.0 if guest else ground - position.y, ground - CutLoad.RAIL - 40.0 - position.y).commit(self, -1 if guest else 0, "Post")
		if not guest:
			_crown(Vector2(0.0, -92.0))

# 레일과 그것을 천장에 매단 봉.
func _lay_rail() -> void:
	if not BakedDevice.here(CutLoad.PAGE):
		queue_redraw()
		return
	var y: float = ground - CutLoad.RAIL
	var b := BakedDevice.new()
	var at: Array[float] = []
	var x: float = rail.x + 26.0
	while x < rail.y - 20.0:
		at.append(x)
		x += RODS[(at.size() - 1) % RODS.size()]
	if rail.y - at[-1] > 120.0:              # 짧은 레일도 두 끝을 매단다. 한쪽만 매달면 기울 것처럼 보인다
		at.append(rail.y - 26.0)
	var from: float = minf(CutPole.ROOF if roof == INF else roof, y - 110.0)      # 바닥이 낮은 방(아레나)은 천장이 높다. 봉이 거기까지 올라간다
	for r: float in at:
		b.column("load_rod", Vector2(r, from) - position, y - 18.0 - from)
		b.part("load_shackle", Vector2(r, y - 13.0) - position)
	b.strip("load_rail", Vector2(rail.x, y) - position, rail.y - rail.x, 0.0)
	b.part("load_stop", Vector2(rail.x, y) - position)
	b.part("load_stop", Vector2(rail.y, y) - position, {"flip": true})
	b.commit(self, -2, "Rail")

# 접속함도 케이블도 없이 짧은 레일에 매달린 추 하나. 등이 꺼져 있고 움직이지 않는다. 요원이 맡긴 추를 다른 방에 세울 때와, 케이블을 끊어 멎게 할 때 쓴다.
# at 은 추의 바로 밑 바닥이다. VEIL 이 wake 로 깨우면 이어받은 추와 똑같이 움직이고, sleep 으로 그 자리에 멎는다. 방의 "boxes" 는 읽지 않는다.
static func asleep(s: CutStage, at: Vector2, one: Dictionary = {}) -> CutWeight:
	var g := CutWeight.new()
	g.stage = s
	g.roof = float(one.get("roof", INF))
	g.position = at
	g.ground = at.y
	var w: CutLoad = CutLoad.of(s, at.x, at.y, INF, float(one.get("high", CutLoad.HIGH)))
	s.host.add_child(w)
	g._ends = [w]
	g._due = PackedByteArray([1])
	g.rail = Vector2(at.x - OVER, at.x + OVER)
	s.host.add_child(g)
	g._lay_rail()
	return g

# 막 4에서 요원이 끊기로 한 추. 접속함도 없이 등이 꺼진 채 매달려 있다(CutRoom 의 "back").
static func cold(s: CutStage, one: Dictionary) -> void:
	for e in one["weights"]:
		asleep(s, Vector2((e as Vector2).x if e is Vector2 else float(e), s.host.GROUND_Y), one)

func _kind() -> String:
	return "weight"

func _quench(end: Node2D) -> void:
	(end as CutLoad).belong(CutLoad.Who.NONE)

func _dye(end: Node2D, on: bool) -> void:
	(end as CutLoad).belong(CutLoad.Who.OURS if on else CutLoad.Who.OLD)

# 합선이 닿은 추. 쇠줄이 끊어져 그 자리에 떨어지고, 다시는 움직이지 않는다.
func _blast_out(end: Node2D) -> void:
	(end as CutLoad).snap_off()

func load_of(i: int = 0) -> CutLoad:
	return _ends[i] as CutLoad

func wake() -> void:
	ours = true
	hum = 1.0
	_due[0] = 0
	load_of().belong(CutLoad.Who.OURS)
	load_of().heat = 1.0
	SfxPlayer.play_at("weight_hoist", load_of().global_position, -4.0)

func sleep() -> void:
	ours = false
	_due[0] = 1
	load_of().belong(CutLoad.Who.NONE)
	SfxPlayer.play_at("light_clunk", load_of().global_position, -4.0)

# 이어받으면 이 추가 맡을 적인가(CutRoom.covers).
func covers(e: Enemy) -> bool:
	return _ends.any(func(w: Node2D) -> bool: return (w as CutLoad).covers(e))

# ─── 옛 VEIL ───

# 덜컹거리는 추가 있는 쪽의 케이블로 보랏빛이 몰려간다.
func _beat(delta: float) -> void:
	for k in lines.size():
		var hot: float = 0.0
		for i in _ends.size():
			if _of[i] == k and (_ends[i] as CutLoad).st == CutLoad.S.SHAKE:
				hot = 1.0
		lines[k].rush = move_toward(lines[k].rush, hot, delta * 6.0)

# 케이블이 끊겼다. 떨어지는 중이던 추는 마저 떨어진다.
func _halt(end: Node2D) -> void:
	(end as CutLoad).belong(CutLoad.Who.NONE)

# ─── VEIL ───

func _greet(end: Node2D) -> void:
	_next.append(end as CutLoad)

func _work(delta: float) -> void:
	_wait = maxf(0.0, _wait - delta)
	if _wait <= 0.0 and not _next.is_empty():
		(_next.pop_front() as CutLoad).greet()
		_wait = GAP
	for w in _ends:
		(w as CutLoad).step(delta)

func _draw() -> void:
	if box != null and not BakedDevice.here(CutBox.PAGE):
		draw_rect(Rect2(-5.0, ground - CutLoad.RAIL - position.y, 10.0, CutLoad.RAIL), Color(0.13, 0.14, 0.165))
		draw_rect(Rect2(-17.0, -118.0, 34.0, 52.0), Color(0.17, 0.18, 0.21))
	if rail != Vector2.ZERO and not BakedDevice.here(CutLoad.PAGE):
		draw_rect(Rect2(rail.x - position.x, ground - CutLoad.RAIL - 13.0 - position.y, rail.y - rail.x, 26.0), Color(0.16, 0.17, 0.20))
