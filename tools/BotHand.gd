extends RefCounted
# 봇의 손재주. 같은 봇(BotDriver)이 처음 해 보는 사람, 보통 사람, 익숙한 사람처럼 움직이게 한다. tools/HandPlay.gd 와 tools/FunProbe.gd(FUN_HAND)가 쓴다.
# 2026-12-30 사용자 "봇의 성능이 어느정도인지를 모르겠어서 조절을 어찌 해야할지 고민되네. 완전 내 수준으로 맞춰버리면 처음 하는 사람은 초반에 흥미를 잃어버릴까봐"
#
# 손이 없는 봇은 총알이 260px 안에 들면 곧바로 대시한다. 대시의 무적은 앞의 0.12초뿐이라, 무적이 끝난 다음에 그 총알을 맞는다.
# 8월에 같은 판에서 같은 방 여덟 곳을 비교하면 그 봇은 사용자보다 두 배 오래 걸리고 다섯 배 넘게 맞았다.
# 손이 있는 봇은 총알이 몸에 닿을 때를 셈해서 그 앞에 뛰거나 대시한다. 얼마나 자주, 얼마나 제때에 하는지가 사람마다 다르다.
#
# 숫자는 사람을 재서 얻은 것이 아니라 정한 것이다. 사람의 단순 반응은 0.25초쯤이고 여러 키에서 고를 때는 더 걸린다는 것만 근거로 삼았다.
# 방을 고친 다음 좋아졌는지 나빠졌는지, 어느 자리에서 쓰러지는지를 볼 때 쓴다. 실제로 재미있는지는 사람이 본다.

const KINDS: Dictionary = {
	# react 보고 나서 손이 움직이기까지(초), tries 피하려고 하는 총알의 몫, off 누르는 때가 빗나가는 폭(초), rest 손을 놓는 일(1초에 몇 번, 짧으면, 길면),
	# slip 반대쪽을 누르거나 멈칫하는 일(1초에 몇 번), twice 두 번째 점프를 누르기까지, near 적에게 다가가서 멈추는 거리의 몫, hop 뛰면서 쏘는 간격의 배수,
	# wary 앞을 막아선 적과 줄을 타고 내려오는 적을 알아채는 몫, gap 그런 적과 떨어져 서려는 거리(px)
	"new": {"react": 0.50, "tries": 0.35, "off": 0.12, "rest": Vector3(0.35, 0.20, 0.90), "slip": 0.12, "twice": Vector2(0.24, 0.52), "near": 0.62, "hop": 4.0, "wary": 0.60, "gap": 90.0},
	"usual": {"react": 0.33, "tries": 0.65, "off": 0.07, "rest": Vector3(0.15, 0.12, 0.50), "slip": 0.04, "twice": Vector2(0.26, 0.40), "near": 0.75, "hop": 3.0, "wary": 0.88, "gap": 130.0},
	"deft": {"react": 0.20, "tries": 0.94, "off": 0.025, "rest": Vector3(0.0, 0.0, 0.0), "slip": 0.0, "twice": Vector2(0.28, 0.32), "near": 0.92, "hop": 1.5, "wary": 1.0, "gap": 170.0},
	# 공격을 누른 채 앞으로만 달려드는 사람(2027-01-01). 피하지도 물러서지도 않아서 근접 공격이 얼마나 센지 드러난다
	"hold": {"react": 0.20, "tries": 0.10, "off": 0.07, "rest": Vector3(0.05, 0.12, 0.40), "slip": 0.0, "twice": Vector2(0.26, 0.40), "near": 0.0, "hop": 8.0, "wary": 0.0, "gap": 0.0},
}
const BODY: Vector2 = Vector2(14.0, 28.0)      # 요원 몸의 반폭과 반높이(Stage._build_player)
const JUMP_LEAD: float = 0.20                  # 총알이 닿기 이만큼 앞에 뛰면 발밑으로 지나간다
const DASH_LEAD: float = 0.07                  # 대시로 마주 지나갈 때 총알이 닿기까지. 무적이 0.12초라 이보다 이르면 무적이 먼저 끝난다

var kind: String = "usual"
var _k: Dictionary = KINDS["usual"]
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()
var _off_t: float = 0.0
var _slip_t: float = 0.0
var _slip: float = 0.0
var _met: Dictionary = {}       # 적마다 알아챈 때
var _back: float = 0.0          # 적과 벌어질 때까지 물러서는 쪽
var _rush: Dictionary = {}      # 달려드는 적마다 {언제, 피할 마음}
var _bot: BotDriver = null
var _hurdle: Array = [0, 0.0]    # 뛰어넘을 방패병과 뛸 거리
var last: String = ""            # 마지막으로 피한 일(tools/HandPlay.gd 가 맞은 까닭을 볼 때 읽는다)
var _seen: Dictionary = {}      # 총알마다 언제 보았고, 피할 마음이 있는지, 얼마나 빗나가게 누를지

func _init(who: String = "usual", dice: int = 0) -> void:
	kind = who if KINDS.has(who) else "usual"
	_k = (KINDS[kind] as Dictionary).duplicate()
	_dice.seed = 90210 + dice * 7919
	# 같은 솜씨라도 사람마다 조금씩 다르다. 이렇게 하지 않으면 손이 정확한 봇 열이 모두 같은 자리에서 같은 총알에 맞아서, 열 판이 한 판과 같았다.
	for one: Array in [["react", 0.15], ["near", 0.10], ["gap", 0.25], ["hop", 0.20], ["off", 0.25]]:
		_k[one[0]] = float(_k[one[0]]) * (1.0 + _dice.randf_range(-1.0, 1.0) * float(one[1]))

# 봇이 방에 들어설 때 한 번 부른다.
func take(bot: BotDriver) -> void:
	bot.hand = self
	_bot = bot
	bot.reaction_s = float(_k["react"])
	bot.stand_off = float(_k["near"])
	bot.hop_mult = float(_k["hop"])

# 두 번째 점프를 누르기까지. 뛸 때마다 다르다.
func twice() -> float:
	var span: Vector2 = _k["twice"]
	return _dice.randf_range(span.x, span.y)

# 손을 놓고 있는 동안이면 true
func blank(bot: BotDriver, delta: float) -> bool:
	if _off_t > 0.0:
		_off_t -= delta
		return true
	var rest: Vector3 = _k["rest"]
	if _dice.randf() >= rest.x * delta:
		return false
	_off_t = _dice.randf_range(rest.y, rest.z)
	bot._release_all()
	return true

# 가려던 쪽을 받아서 실제로 누른 쪽을 준다. 적에게 맞붙지 않게 멈추거나 물러서고, 가끔 헛손질을 한다.
# 손이 없는 봇은 줄을 타고 내려오는 경비의 바로 밑으로 걸어 들어간다. 붙어 선 요원은 경비가 개머리로 친다.
func steer(bot: BotDriver, p: CharacterBody2D, way: float, delta: float) -> float:
	if bot._leap == 0.0 and bot._cross_t < 0.0:
		way = _keep_off(bot, p, way)
		way = _mind(p, way, bot._clock)
	if _slip_t > 0.0:
		_slip_t -= delta
		return _slip
	if way != 0.0 and _dice.randf() < float(_k["slip"]) * delta:
		_slip_t = _dice.randf_range(0.12, 0.32)
		_slip = -way if _dice.randf() < 0.5 else 0.0
	return way

# 예고가 보이는 장치의 위험들 {area 네모, left 닥칠 때까지(초), key 이번 한 번의 이름, since 예고가 시작된 때}
func _dangers(p: CharacterBody2D, now: float) -> Array:
	var out: Array = []
	var feet: float = p.global_position.y
	for n in p.get_tree().get_nodes_in_group("falling_debris"):
		var d := n as FallingDebris
		if d == null or d._land_y < feet - 40.0 or not (d._state == FallingDebris.S.TELE or d._state == FallingDebris.S.FALL):
			continue
		var from: float = d._chunk_y if d._state == FallingDebris.S.FALL else d.top_y
		var left: float = maxf(0.0, feet - from) / FallingDebris.FALL_SPEED
		var gone: float = d._t
		if d._state == FallingDebris.S.TELE:
			left += FallingDebris.TELE_DUR - d._t
		else:
			gone += FallingDebris.TELE_DUR
		var half: float = FallingDebris.CHUNK_R + BODY.x + 4.0
		out.append({"area": Rect2(d._drop_x - half, -4000.0, half * 2.0, 4000.0 + d._land_y), "left": left, "key": "%d:%d" % [d.get_instance_id(), int(d._drop_x)], "since": now - gone})
	for n in p.get_tree().get_nodes_in_group("cut_load"):       # 옛 VEIL 의 누름틀. 덜컹거린 다음 떨어진다
		var w := n as CutLoad
		if w == null or w.who != CutLoad.Who.OLD or not (w.st == CutLoad.S.SHAKE or w.st == CutLoad.S.FALL):
			continue
		var gone: float = w._t + (CutLoad.WARN if w.st == CutLoad.S.FALL else 0.0)
		var half: float = CutLoad.BODY.x * 0.5 + BODY.x + 4.0
		out.append({"area": Rect2(w.position.x - half, w.bottom(), half * 2.0, w.ground - w.bottom()), "left": maxf(0.0, CutLoad.WARN + CutLoad.DROP - gone),
			"key": "%d:%d" % [w.get_instance_id(), roundi((now - gone) * 4.0)], "since": now - gone, "run": true})      # 멈추지 않으면 지나갈 수 있다
	for n in p.get_tree().get_nodes_in_group("cut_arc"):         # 옛 VEIL 의 전기. 바닥이 달아오르며 잔불꽃이 튄 다음에 흐른다
		var a := n as CutArc
		if a == null or not (a.warming() or a.live()):
			continue
		out.append({"area": Rect2(a.global_position.x - a.half - 6.0, a.global_position.y - 14.0, a.half * 2.0 + 12.0, 24.0), "left": maxf(0.0, CutArc.WARM - a._beat),
			"key": "%d:%d" % [a.get_instance_id(), roundi((now - a._beat) * 4.0)], "since": now - a._beat, "run": true})
	for n in p.get_tree().get_nodes_in_group("discharge_jet"):
		var j := n as DischargeJet
		if j == null:
			continue
		var a: float = j.global_position.x + DischargeJet.MOUTH_X * float(j.jet_dir)
		var b: float = j.global_position.x + j.length * float(j.jet_dir)
		var left: float = 0.0
		var gone: float = j._t
		if j._state == DischargeJet.S.IDLE:
			left = DischargeJet.IDLE_DUR - j._t + DischargeJet.TELE_DUR
			gone = 0.0
		elif j._state == DischargeJet.S.TELE:
			left = DischargeJet.TELE_DUR - j._t
		else:
			gone += DischargeJet.TELE_DUR
		out.append({"area": Rect2(minf(a, b) - BODY.x, j.global_position.y - DischargeJet.BAND_H, absf(b - a) + BODY.x * 2.0, DischargeJet.BAND_H + 8.0), "left": left,
			"key": "%d:%d" % [j.get_instance_id(), int((now - j._t) / DischargeJet.PERIOD) if j._state != DischargeJet.S.IDLE else -1], "since": now - gone})
	return out

# 떨어지는 돌의 그림자나 덜컹거리는 누름틀 밑에 있으면 비키고, 물줄기가 나올 자리에는 지나갈 틈이 날 때까지 들어가지 않는다.
func _mind(p: CharacterBody2D, way: float, now: float) -> float:
	var at: Vector2 = p.global_position
	for d: Dictionary in _dangers(p, now):
		var r: Rect2 = d["area"]
		if at.y < r.position.y or at.y - BODY.y * 2.0 > r.end.y:
			continue
		var key: String = d["key"]
		if not _met.has(key):
			_met[key] = _dice.randf() < float(_k["wary"])
		if not _met[key] or now - float(d["since"]) < float(_k["react"]) and float(d["left"]) < 1.5:
			continue
		if at.x > r.position.x and at.x < r.end.x:
			var to_left: float = at.x - r.position.x
			var to_right: float = r.end.x - at.x
			if d.has("run") and way != 0.0 and (to_right if way > 0.0 else to_left) / 240.0 < float(d["left"]):
				continue
			if float(d["left"]) < minf(to_left, to_right) / 240.0 + 0.5:
				return -1.0 if to_left < to_right else 1.0
			continue
		var ahead: float = r.position.x - at.x if way > 0.0 else at.x - r.end.x
		if way != 0.0 and ahead >= 0.0 and ahead < 44.0 and float(d["left"]) < (ahead + r.size.x) / 240.0:
			return 0.0
	return way

func _keep_off(bot: BotDriver, p: CharacterBody2D, way: float) -> float:
	if bot.style == "runner":      # 무너지는 벽에 쫓긴다. 막아선 적을 밀치고라도 달린다
		return way
	var feet: Vector2 = p.global_position
	var gap: float = float(_k["gap"])
	var left: float = INF                  # 양옆에서 가장 가까운 적까지
	var right: float = INF
	var under: float = 0.0
	for n in p.get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e == null or e.dead or e.harmless or e.behavior.flies:
			continue
		var d: Vector2 = e.global_position - feet
		if absf(d.x) > 420.0 or bot._rail.shut_away(p, e) or not _notices(e, bot._clock) or _let_be(e):
			continue
		var drops: bool = not e.is_on_floor() and e.velocity.y > 40.0 and d.y < 0.0 and d.y > -760.0
		if absf(d.y) < (50.0 if bot._rail.here() else 70.0) or drops:
			if d.x >= 0.0:
				right = minf(right, d.x)
			else:
				left = minf(left, -d.x)
		if not p.is_on_floor() and p.velocity.y > 0.0 and d.y > 0.0 and d.y < 230.0 and absf(d.x) < 50.0:
			under = -signf(d.x) if d.x != 0.0 else -1.0
	if under != 0.0:
		return under
	# 한번 물러서기 시작하면 떨어질 때까지 물러선다. 걸음마다 다시 정하면 제자리에서 좌우로 돌기만 한다.
	if _back != 0.0:
		var from: float = left if _back > 0.0 else right
		var to: float = right if _back > 0.0 else left
		if from < gap and to > gap * 0.5 and not p.is_on_wall():
			return _back
		_back = 0.0
	if minf(left, right) < gap * 0.55 and p.is_on_floor():
		var away: float = 1.0 if left < right else -1.0
		if maxf(left, right) > gap * 1.2 and not p.is_on_wall():
			_back = away
			return away
	if way != 0.0 and (right if way > 0.0 else left) < gap:
		return 0.0
	return way

# 방패병을 넘어 등 쪽으로 가려는 참이면, 가까이 걸어가서 뛸 자리에 왔는가. 한 번 뛰면 185px 를 가므로 110px 앞에서 뛰어야 등 뒤에 내려선다.
# 손이 없는 봇은 멀리서 바로 뛰어서 방패병의 앞에 내려선 다음 걸어가 부딪힌다.
func _shield_near(p: CharacterBody2D) -> bool:
	if _bot == null or _bot._cross_t < 0.0:
		return false
	var one := instance_from_id(_bot._cross_id) as Node2D
	if one == null:
		return false
	if _hurdle[0] != _bot._cross_id:
		_hurdle = [_bot._cross_id, 110.0 + 240.0 * _dice.randfn(0.0, float(_k["off"]))]
	var dx: float = (one.global_position.x - p.global_position.x) * _bot._cross_dir
	return dx > 30.0 and dx < float(_hurdle[1])

# 봇이 잡기를 그만두고 지나치기로 한 적인가. 거리를 두려고 멈추면, 제자리를 지키는 방패병 앞에서 끝없이 서 있는다.
func _let_be(e: Enemy) -> bool:
	return _bot != null and _bot._ignore.has(e.get_instance_id()) and _bot._clock < float(_bot._ignore[e.get_instance_id()])

# 지나치기로 한 적의 바로 앞까지 걸어왔는가. 부딪히지 않게 뛰어넘는다.
func _passes(p: CharacterBody2D) -> bool:
	if absf(p.velocity.x) < 60.0:
		return false
	for n in p.get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e == null or e.dead or e.harmless or e.behavior.flies or not _let_be(e) or absf(e.global_position.y - p.global_position.y) > 60.0:
			continue
		var dx: float = (e.global_position.x - p.global_position.x) * signf(p.velocity.x)
		if dx > 30.0 and dx < 110.0:
			return true
	return false

# 달려드는 적이 곧 부딪히는가. 그러면 뛰어넘는다.
func _rushed(p: CharacterBody2D, now: float) -> bool:
	for n in p.get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e == null or e.dead or e.harmless or e.behavior.turn() != EnemyBehavior.Turn.RUSH or absf(e.global_position.y - p.global_position.y) > 60.0:
			continue
		var dx: float = e.global_position.x - p.global_position.x
		var close: float = (p.velocity.x - e.velocity.x) * signf(dx)
		if close < 60.0 or absf(dx) > 420.0:
			continue
		var id: int = e.get_instance_id()
		if not _rush.has(id) or now - float((_rush[id] as Dictionary)["at"]) > 2.0:
			_rush[id] = {"at": now, "go": _dice.randf() < float(_k["tries"]), "err": _dice.randfn(0.0, float(_k["off"]))}
		var one: Dictionary = _rush[id]
		if one["go"] and now - float(one["at"]) >= float(_k["react"]) * 0.6 and (absf(dx) - 30.0) / close < 0.22 + float(one["err"]):
			one["go"] = false
			return true
	return false

# 이 적이 걸리적거린다는 것을 알아챘는가. 적마다 한 번 정하고, 보고 나서 손이 움직일 만큼 뒤에 안다.
func _notices(e: Enemy, now: float) -> bool:
	var id: int = e.get_instance_id()
	if not _met.has(id):
		_met[id] = now + float(_k["react"]) if _dice.randf() < float(_k["wary"]) else INF
	return now >= float(_met[id])

# 날아오는 총알을 보고 피한다. 누른 것이 있으면 "jump" 나 "dash" 를, 없으면 빈 글을 준다.
func dodge(p: CharacterBody2D, now: float) -> String:
	var mid: Vector2 = p.global_position + Vector2(0.0, -BODY.y)
	var grounded: bool = p.is_on_floor()
	if grounded and _shield_near(p):
		last = "cross@%.2f" % now
		return "jump"
	if grounded and _passes(p):
		last = "past@%.2f" % now
		return "jump"
	if grounded and _rushed(p, now):
		last = "over@%.2f" % now
		return "jump"
	for n in p.get_tree().get_nodes_in_group("enemy_bullet"):
		var b := n as Node2D
		var fly: Variant = b.get("velocity") if b != null else null
		if not fly is Vector2:
			continue
		var v: Vector2 = fly
		var rel: Vector2 = b.global_position - mid
		if absf(rel.x) > 660.0 or absf(rel.y) > 340.0:      # 화면 밖의 총알은 보이지 않는다
			continue
		var w: Vector2 = v - (Vector2(p.velocity.x, 0.0) if grounded else p.velocity)
		if rel.dot(w) >= 0.0 or w.length_squared() < 3600.0:
			continue
		var t: float = -rel.dot(w) / w.length_squared()
		var miss: Vector2 = rel + w * t
		if not grounded:
			miss.y -= 700.0 * t * t      # 떨어지는 몸
		if absf(miss.x) > BODY.x + 8.0 or absf(miss.y) > BODY.y + 5.0:
			continue
		var id: int = b.get_instance_id()
		if not _seen.has(id):
			_seen[id] = {"at": now, "go": _dice.randf() < float(_k["tries"]), "err": _dice.randfn(0.0, float(_k["off"])), "done": false}
		var one: Dictionary = _seen[id]
		if not one["go"] or one["done"] or now - float(one["at"]) < float(_k["react"]):
			continue
		var steep: bool = absf(v.y) > absf(v.x) * 0.35      # 비스듬히 내리꽂히는 총알은 뛰어도 맞는다. 옆으로 빠져나간다
		var can_dash: bool = float(p.get("dash_cd")) <= 0.0 and GameState.has_skill("dash")
		if steep and can_dash:
			if t > JUMP_LEAD + float(one["err"]):
				continue
			one["done"] = true
			last = "aside@%.2f" % now
			return "dash"
		if grounded:
			if t > JUMP_LEAD + float(one["err"]):
				continue
			one["done"] = true
			last = "jump@%.2f" % now
			return "jump"
		var meet: float = maxf(absf(rel.x) - BODY.x, 0.0) / (absf(v.x) + 720.0)
		if can_dash:
			if meet > DASH_LEAD + float(one["err"]) * 0.5:
				continue
			one["done"] = true
			last = "dash@%.2f" % now
			return "dash"
		if t <= JUMP_LEAD + float(one["err"]) and p.velocity.y > -120.0:
			one["done"] = true
			last = "twice@%.2f" % now
			return "jump"
	return ""
