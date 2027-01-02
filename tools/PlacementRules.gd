extends RefCounted

# 적과 매복의 자리가 지켜야 할 규칙. tools/InvariantSweep.gd 가 모든 방에 대고 돌린다.
# 각 규칙이 왜 있는지는 docs/design/encounters.md 의 "배치 규칙"에 있다. 숫자를 바꾸면 그 문서도 함께 고친다.
#
# check(라우트, 막, 방 자료) 는 어긴 것을 한 줄씩 적어 돌려준다. 빈 배열이면 통과다.
# 화면에 그려지는 것이 아니라 자료만 보므로, 배경에 묻히는지는 tools/map_shots.py 로 따로 본다.

const FLYING: Array = ["drone"]
const ACT1_KINDS: Array = ["patrol", "sniper", "shield"]   # 막 1은 사람 경비만 나온다(docs/design/act_identity.md)
const BODY_HALF_W: float = 20.0
const BODY_H: float = 54.0
const SNAP_UP: float = 20.0       # Enemy._snap_to_floor 가 발밑을 찾는 범위
const SNAP_DOWN: float = 240.0
const MAX_DROP: float = 60.0      # 이보다 높이 뜬 자리는 적이 눈앞에서 뚝 떨어진다
const LIP: float = 14.0           # 바닥에 깔린 턱. 이만큼은 발에 걸리지도 몸을 가리지도 않는다
const START_CLEAR: float = 420.0  # 방에 들어서자마자 맞지 않을 거리. 등을 보인 적과 방패병(앞을 420px 본다)과 드론은 이만큼이면 된다
const START_CLEAR_FACING: float = 580.0   # 출발점을 바라보는 적은 앞을 560px 본다(EnemySenses.SIGHT_AHEAD)
const START_CLEAR_SNIPER: float = 620.0   # 저격수의 사거리는 600이다
const VIEW_HALF_W: float = 640.0
const VIEW_HALF_H: float = 360.0
const AMBUSH_NEAR: float = 220.0  # 예고 0.85초 동안 요원이 물러설 거리
const AMBUSH_FAR_BEHIND: float = 560.0
const AMBUSH_FAR_AHEAD: float = 500.0     # 카메라가 뒤따라오는 만큼 앞쪽은 좁게 본다
const AMBUSH_MAX: int = 3
const AMBUSH_HOLD: float = 700.0          # 매복 선에서 이 안에 요원을 붙잡는 것이 있어야 한다
const CROWD_WINDOW: float = 900.0
const CROWD_MAX: Array[int] = [5, 6, 7, 7, 8]      # 막마다. 뒤로 갈수록 많다(StageRush 의 머리말)
const GRENADIER_GAP: float = 700.0
const THROW_NEAR: float = 200.0   # 유탄병이 던지는 거리(GrenadierBehavior.NEAR, FAR)
const THROW_FAR: float = 540.0
const THROW_HAND: float = 47.0    # 발밑에서 손까지
const THROW_SHARE: float = 0.35   # 요원이 다가오는 바닥 가운데 유탄이 닿아야 하는 몫
const GEM: float = 11.0           # 구슬과 회복 십자의 반너비
const START_APART: float = 60.0   # 출발점과 기믹 사이. 요원 몸의 반폭 14에 한 걸음을 더했다
# 바닥에 선 요원의 탄은 34~28px, 순찰병의 탄은 21~15px 높이로 난다. 발판의 두께가 요원의 탄만 가리는 높이가 있다.
const SHOT_HIGH: float = 34.0
const SHOT_LOW: float = 21.0
const REPLAY_APART: float = 200.0 # 다회차의 거짓은 첫 판의 자리에서 이만큼은 떨어져야 외운 것이 틀린다
const NIGHT_LAMPS: int = 6        # 방의 셰이더가 받는 등의 수(StageNight._tell_shader)
const NIGHT_VEST: int = 5         # 방탄조끼(tough)의 상한. 이보다 두꺼우면 사격 강화를 익히지 않은 요원은 앞에서 쏠 까닭이 없다
const NIGHT_SEEN: float = 215.0   # 경비의 손전등이 닿는 거리(NightRules.BEAM_CALM)에 한 걸음을 더했다. 손전등을 끈 경비는 이보다 가까이만 본다

const CUT_BOX: Vector2 = Vector2(40.0, 46.0)      # 배전함의 크기(CutBox.SIZE)
const SHOT_HALF: float = 8.0         # 요원의 총알이 지나는 줄의 반폭
const START_OFF: float = 260.0       # 배전함은 출발 자리에서 이만큼은 떨어져 있다. 요원이 1초쯤 달리는 거리다
const HAND_SIDE: float = 50.0        # 배전함에서 옆으로 이만큼 떨어져 서도 손이 닿는다
const HAND_TOP: float = 84.0         # 발에서 뻗은 손끝까지(CutBox.TALL 과 HAND.y 에서 조금 뺐다)
const LOAD_HALF: float = 52.0        # 화물 추의 반 너비(CutLoad.BODY)
const LOAD_TOP: float = 178.0        # 가장 높이 올라간 추의 윗면(CutLoad.HIGH). 더 높이 매단 추(high)는 이보다 위에 있다
const LOAD_AIR: float = 5.0          # 오르내리는 추와 발판 사이의 틈
const CUT_FAR: float = 470.0      # 요원의 총알이 닿는 거리(495)에서 한 걸음을 뺐다
const CUT_NEAR: float = 30.0
const MUZZLE: float = 31.0        # 발에서 총구까지
const SNIPER_H: float = 40.0      # 무릎을 꿇은 저격수의 키(StageWaves._spawn_enemy 의 판정)
const BULLET_HALF: float = 3.0    # 요원의 총알의 반높이(Bullet)
const OVER_MOST: float = 40.0     # 이보다 많이 높으면 층이 다르다는 것이 눈에 보인다
const PLATE_HALF: float = 12.0    # 발판의 가운데에서 윗면까지
const HOP: float = 100.0          # 한 번 뛰어 오르는 높이(104)에서 조금 뺐다
const TWICE: float = 172.0        # 두 번 뛰어 오르는 높이. 꼭대기에 닿아야만 되는 자리는 치지 않는다

# seg 는 그 방의 차례다. 적지 않으면 총을 든 적의 자리는 보지 않는다(다음 방을 알아야 잴 수 있다).
static func check(rid: String, act: int, layout: Dictionary, seg: int = -1) -> Array:
	var bad: Array = _check_room(rid, act, layout)
	if seg >= 0 and not layout.is_empty() and not layout.has("boss"):
		bad.append_array(_check_arms(layout, act, _foes_next(rid, seg)))
	# 완주한 횟수가 홀수인 판에는 거짓 표시가 다른 자리에 선다(StageWaves._deceit_slots). 그 배치도 같은 규칙을 지켜야 한다.
	var again: Dictionary = _replay_layout(layout)
	if again.is_empty():
		return bad
	for line in _check_room(rid, act, again):
		if not bad.has(line):
			bad.append("다회차: %s" % line)
	bad.append_array(_check_moved(layout))
	return bad

# 다회차의 거짓을 첫 판의 이름으로 옮겨 적은 방 자료. 옮기는 것이 없는 방이면 빈 사전이다.
static func _replay_layout(layout: Dictionary) -> Dictionary:
	if not (layout.has("deceits_alt") or layout.has("feigns_alt")):
		return {}
	var again: Dictionary = layout.duplicate()
	for key in ["deceits", "feigns"]:
		again[key] = layout.get(key + "_alt", layout.get(key, []))
	return again

static func _check_moved(layout: Dictionary) -> Array:
	var bad: Array = []
	for key in ["deceits", "feigns"]:
		for a in layout.get(key + "_alt", []):
			for b in layout.get("deceits", []) + layout.get("feigns", []):
				var now: Vector2 = (a as Dictionary).get("pos", Vector2.ZERO)
				var was: Vector2 = (b as Dictionary).get("pos", Vector2.ZERO)
				if now.distance_to(was) < REPLAY_APART:
					bad.append("다회차: 거짓(%d,%d)이 첫 판의 자리(%d,%d)와 %dpx 밖에 떨어지지 않았다" % [int(now.x), int(now.y), int(was.x), int(was.y), int(now.distance_to(was))])
	return bad

static func _check_room(rid: String, act: int, layout: Dictionary) -> Array:
	var bad: Array = []
	if layout.is_empty() or layout.has("boss"):
		return bad
	bad.append_array(_check_boxes(layout))
	bad.append_array(_check_held(layout))
	bad.append_array(_check_ferries(layout))
	var waves: Array = layout.get("waves", [])
	if not waves.is_empty():
		# 한자리에서 막는 방. 적이 나오는 순간의 요원 자리를 모르므로, 딛고 설 곳이 있는지와 유탄병의 수만 본다.
		for i in waves.size():
			for u in _entries((waves[i] as Dictionary).get("enemies", {})):
				for line in _check_spot(layout, u):
					bad.append("웨이브 %d의 %s" % [i + 1, line])
			for line in _check_kinds(rid, act, _entries((waves[i] as Dictionary).get("enemies", {}))):
				bad.append("웨이브 %d의 %s" % [i + 1, line])
		bad.append_array(_check_rush(layout, []))
		bad.append_array(_check_swept(layout, act))
		return bad
	var standing: Array = _standing(layout)
	for u in standing:
		bad.append_array(_check_spot(layout, u))
		bad.append_array(_check_start(layout, u))
		bad.append_array(_check_goal(layout, u))
		bad.append_array(_check_throw(layout, u))
		bad.append_array(_check_overhead(layout, u))
	bad.append_array(_check_start_ground(layout))
	bad.append_array(_check_low_platforms(layout))
	bad.append_array(_check_gems(layout))
	bad.append_array(_check_tripwires(layout))
	bad.append_array(_check_kinds(rid, act, standing))
	bad.append_array(_check_crowd(layout, standing, act))
	bad.append_array(_check_gate(layout, standing))
	bad.append_array(_check_ambushes(layout, act, rid))
	bad.append_array(_check_rush(layout, standing))
	bad.append_array(_check_swept(layout, act))
	bad.append_array(_check_late(layout))
	bad.append_array(_check_leads(layout, act))
	bad.append_array(_check_night(layout))
	return bad

# 가시 구덩이 위를 오가는 승강대. 왼쪽 땅에서 승강대를 차례로 갈아타고 건너편 땅까지, 두 번 뛰는 것만으로 건널 때가 자주 와야 한다.
# 뛰는 동안에도 승강대는 움직인다. 가장 가까이 설 때의 틈만 보고 놓으면, 끝에서 뛰어도 내려설 때에는 승강대가 저만치 가 있다.
const FERRY_WAIT: float = 7.0        # 건널 때가 이만큼 기다리기 전에 다시 온다
const FERRY_OPEN: float = 0.35       # 한 번 온 때가 이만큼은 이어진다. 사람이 보고 뛸 틈이다

static func _check_ferries(layout: Dictionary) -> Array:
	var bad: Array = []
	if not BotFerry.wanted(layout):
		return bad
	var ground: float = MapData.ground_y(layout)
	for s: Dictionary in layout.get("spikes", []):
		var pit := Vector2(float(s["x"]) - float(s["w"]) * 0.5, float(s["x"]) + float(s["w"]) * 0.5)
		var row: Array = layout.get("moving_platforms", []).filter(func(m: Dictionary) -> bool:
			return absf((m["from"] as Vector2).y - (m["to"] as Vector2).y) < 4.0 and BotFerry._over(layout, m["from"], m["to"]) == pit)
		if row.is_empty():
			continue
		row.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["from"] as Vector2).x < (b["from"] as Vector2).x)
		var boats: Array = []
		for m: Dictionary in row:
			var boat := MovingPlatform.new()
			boat.setup(m["from"], m["to"], float(m["w"]), float(m["cycle"]), float(m.get("phase", 0.0)))
			boats.append(boat)
		for i in boats.size() + 1:
			var from: MovingPlatform = boats[i - 1] if i > 0 else null
			var to: MovingPlatform = boats[i] if i < boats.size() else null
			var up: float = (from._from.y - 12.0 if from != null else ground) - (to._from.y - 12.0 if to != null else ground)
			var secs: float = BotFerry._airtime(up)
			var open: float = 0.0                # 지금 이어지고 있는 때의 길이
			var last: float = 0.0                # 마지막으로 건널 수 있던 때
			var worst: float = 0.0
			var least: float = INF
			for f in 60 * 30:
				var t: float = float(f) / 30.0
				var brim: float = from._pos_at(t).x + from._w * 0.5 - BotFerry.TOE if from != null else pit.x - BotFerry.TOE
				var gap: float = maxf(0.0, (to._pos_at(t + secs).x - to._w * 0.5 if to != null else pit.y) + BotFerry.TOE - brim)
				least = minf(least, gap - BotFerry._span(up))
				open = open + 1.0 / 30.0 if gap <= BotFerry._span(up) else 0.0
				if open >= FERRY_OPEN:
					last = t
				worst = maxf(worst, t - last)
			if worst > FERRY_WAIT:
				bad.append("구덩이(%d~%d)의 %s에서 %s로 건널 때가 %d초 동안 오지 않는다%s" % [int(pit.x), int(pit.y), "승강대 %d" % i if from != null else "땅", "승강대 %d" % (i + 1) if to != null else "땅", int(worst),
					". 가장 좋은 때에도 %dpx 가 모자란다" % int(least) if least > 0.0 else ""])
		for b: MovingPlatform in boats:
			b.free()
	return bad

# ─── 한 명의 자리 ───

static func _entries(by_kind: Dictionary) -> Array:
	var out: Array = []
	for kind in by_kind:
		for entry in by_kind[kind]:
			out.append(_unit(str(kind), entry))
	return out

static func _unit(kind: String, entry: Variant) -> Dictionary:
	return {"kind": kind, "at": MapData.enemy_pos(entry), "traits": MapData.enemy_traits(entry)}

static func _name(u: Dictionary) -> String:
	var at: Vector2 = u["at"]
	return "%s(%d,%d)" % [u["kind"], int(at.x), int(at.y)]

# 적의 발밑. Enemy._snap_to_floor 처럼 위에서 아래로 훑어 처음 닿는 면을 고른다. 없으면 빈 사전이다.
static func _footing(layout: Dictionary, at: Vector2) -> Dictionary:
	var best: Dictionary = {}
	for s in _surfaces(layout):
		var top: float = float(s["top"])
		if at.x < float(s["left"]) or at.x > float(s["right"]):
			continue
		if top < at.y - SNAP_UP or top > at.y + SNAP_DOWN:
			continue
		if best.is_empty() or top < float(best["top"]):
			best = s
	return best

static func _surfaces(layout: Dictionary) -> Array:
	var world: Vector2 = layout.get("world_size", Vector2(4400.0, 720.0))
	var gy: float = MapData.ground_y(layout)
	var out: Array = [{"top": gy, "left": 0.0, "right": world.x, "bottom": INF, "what": "지면"}]
	for p in layout.get("platforms", []):
		var d: Dictionary = p
		var c: Vector2 = d.get("pos", Vector2.ZERO)
		var half: float = float(d.get("w", 220.0)) * 0.5
		out.append({"top": c.y - 12.0, "left": c.x - half, "right": c.x + half, "bottom": c.y + 12.0, "what": "발판"})
	for b in layout.get("destructible_covers", []):
		var d2: Dictionary = b
		var foot: Vector2 = d2.get("pos", Vector2.ZERO)
		var hw: float = float(d2.get("w", 96.0)) * 0.5
		out.append({"top": foot.y - float(d2.get("h", 72.0)), "left": foot.x - hw, "right": foot.x + hw, "bottom": foot.y, "what": "엄폐물"})
	for h in layout.get("hurdles", []):
		var d3: Dictionary = h
		var hx: float = float(d3.get("x", 0.0))
		var hhw: float = float(d3.get("w", 50.0)) * 0.5
		out.append({"top": gy - float(d3.get("h", 100.0)), "left": hx - hhw, "right": hx + hhw, "bottom": gy, "what": "단" if d3.get("floor", false) else "잔해"})
	return out

# 시설의 배전함(CutRoom). 발판에 박히지 않고, 요원의 총알이 닿는 자리에서 쏠 수 있고, 이어받은 다음 내려오는 적은 딛고 설 곳이 있다.
static func _check_boxes(layout: Dictionary) -> Array:
	var bad: Array = []
	var world: Vector2 = layout.get("world_size", Vector2(4400.0, 720.0))
	var led: Array = []                  # 이미 다른 배전함이 거느린 분출구나 낙수
	for one: Dictionary in layout.get("boxes", []):
		var at: Vector2 = one["box"]
		var name: String = "배전함(%d,%d)" % [int(at.x), int(at.y)]
		var body := Rect2(at - CUT_BOX * 0.5, CUT_BOX)
		for s in _surfaces(layout):
			if at.x + CUT_BOX.x * 0.5 > float(s["left"]) and at.x - CUT_BOX.x * 0.5 < float(s["right"]) and body.end.y > float(s["top"]) and body.position.y < float(s["bottom"]):
				bad.append("%s이 %s(윗면 %d)에 박혔다" % [name, s["what"], int(float(s["top"]))])
		var door: Vector2 = layout.get("player_start", Vector2(-9999.0, 0.0))
		if absf(at.x - door.x) < START_OFF and absf(at.y - door.y) < 200.0:      # 손만 대면 열리므로, 출발한 자리 곁에 있으면 저절로 열린다
			bad.append("%s이 출발 자리에서 %d 떨어져 있다" % [name, int(absf(at.x - door.x))])
		var how: Array = box_stands(layout, at)
		if how.is_empty():
			bad.append("%s을 쏠 자리가 없다" % name)
		if str(one["what"]) != "steam_boss":      # 그 함에는 총알이 맞지 않는다(SentinelSteam)
			for top: float in box_lines(layout, at):
				if not top in one.get("calm", []):      # 그 줄의 너머에 쏠 적이 없으면 방 자료에 적어 둔다
					bad.append("%s이 윗면 %d 에서 쏘는 총알의 줄에 걸린다" % [name, int(top)])
		var hand: Array = box_reach(layout, at)
		if hand.is_empty():
			bad.append("%s에 손이 닿는 자리가 없다" % name)
		elif int(hand[0][3]) > 1:
			bad.append("%s에 두 번 뛰어야 손이 닿는다(%s 윗면 %d)" % [name, hand[0][0], int(hand[0][1])])
		if str(one["what"]) == "gun" and not one.has("floor") and (one.get("feed", []) as Array).size() < 2:
			bad.append("%s에 닿는 케이블(feed)이 없다" % name)
		for part: Dictionary in [one] + (one.get("with", []) as Array):
			var line: Array = part.get("feed", [])
			if line.is_empty() or str(part.get("what", "")) == "beam" or part.has("root"):      # 탐조등의 케이블은 등에서 나온다
				continue
			var from: Vector2 = line[0]
			if from.x > 0.0 and from.x < world.x and from.y > 10.0:
				bad.append("%s의 케이블이 허공(%d,%d)에서 시작한다. 받침(root)을 적는다" % [name, int(from.x), int(from.y)])
		for pair: Array in [["vents", "steam_vents"], ["drips", "drips"]]:
			for x in one.get("with", []).reduce(func(all: Array, w: Dictionary) -> Array: return all + w.get(pair[0], []), one.get(pair[0], [])):
				var key: String = "%s %d" % [pair[1], int(x)]
				if led.has(key):
					bad.append("%s의 %s 을 다른 배전함도 거느린다" % [name, key])
				led.append(key)
				if layout.has(pair[1]) and not layout.get(pair[1], []).any(func(g: Dictionary) -> bool: return absf(float(g.get("x", 0.0)) - float(x)) < 2.0):
					bad.append("%s이 거느리는 %s 이 방에 없다" % [name, key])
		for part: Dictionary in [one] + (one.get("with", []) as Array):
			if part.has("weights"):
				bad.append_array(_check_loads(layout, part, name, at))
		var arcs: Array = layout.get("arc_zones", [])
		for z in one.get("with", []).reduce(func(all: Array, w: Dictionary) -> Array: return all + w.get("zones", []), one.get("zones", [])):
			var key: String = "전기 구역 %s" % str(z)
			if led.has(key):
				bad.append("%s의 %s 을 다른 배전함도 거느린다" % [name, key])
			led.append(key)
			if z is Dictionary:
				var from: float = float(z["x"]) - float(z["w"]) * 0.5
				var to: float = from + float(z["w"])
				if _footing(layout, Vector2(float(z["x"]), float(z.get("y", layout.get("ground_y", 600.0))))).is_empty() or from < 0.0 or to > world.x:
					bad.append("%s의 %s 에 바닥이 없다" % [name, key])
				if arcs.any(func(g: Dictionary) -> bool: return from < float(g["x2"]) and to > float(g["x1"])):
					bad.append("%s의 %s 이 방의 전기 구역과 겹친다" % [name, key])
			elif int(z) >= arcs.size():
				bad.append("%s이 거느리는 %s 이 방에 없다" % [name, key])
		for l: Array in one.get("legs", []):
			var decks: Array = layout.get("platforms", []).filter(func(g: Dictionary) -> bool: return (g["pos"] as Vector2).is_equal_approx(l[2]))
			if int(l[0]) >= (one.get("zones", []) as Array).size() or decks.is_empty() or absf(float(l[1]) - (l[2] as Vector2).x) > float(decks[0].get("w", 220.0)) * 0.5:
				bad.append("%s의 쇠 받침(%d)이 발판에 닿지 않는다" % [name, int(l[1])])
		for c: Array in one.get("crowd", []):
			var foot: Vector2 = c[1]
			var under: Dictionary = _footing(layout, foot)
			if under.is_empty() or absf(float(under["top"]) - foot.y) > SNAP_UP or foot.x < BODY_HALF_W or foot.x > world.x - BODY_HALF_W:
				bad.append("%s을 끊으면 내려오는 적(%d,%d)이 디딜 곳이 없다" % [name, int(foot.x), int(foot.y)])
			# 자리가 차 있으면 옆으로 44px 비켜 내려온다. 그래도 문의 꼭대기에 걸리지 않아야 한다
			if absf(foot.x - float((layout.get("mid_gate", {}) as Dictionary).get("x", -INF))) < 24.0 + BODY_HALF_W + 44.0:
				bad.append("%s을 끊으면 내려오는 적(%d)이 문의 꼭대기에 걸린다" % [name, int(foot.x)])
		for key: String in ["hint", "won"]:
			var words: Array = one.get(key, [])
			if not words.is_empty() and words.size() != 3:
				bad.append("%s의 %s 는 [이름, 말, 초] 셋이어야 한다" % [name, key])
	return bad

# 레일에 매달린 추(CutWeight). 오르내리는 길에 발판이나 맡긴 포탑이 없고, 배전함으로 내려오는 케이블을 가리지 않고, 추끼리 닿지 않고, 밑에 떨어질 바닥이 있다.
static func _check_loads(layout: Dictionary, one: Dictionary, name: String, box: Vector2) -> Array:
	var bad: Array = []
	var xs: Array = []
	for e in one["weights"]:
		var at: Vector2 = e if e is Vector2 else Vector2(float(e), INF)
		var what: String = "%s의 추 %d" % [name, int(at.x)]
		for s in _surfaces(layout):
			var over: bool = at.x + LOAD_HALF + LOAD_AIR > float(s["left"]) and at.x - LOAD_HALF - LOAD_AIR < float(s["right"])
			if over and float(s["bottom"]) > LOAD_TOP and float(s["top"]) < MapData.floor_top(layout, at.x) - 1.0:
				bad.append("%s이 %s(윗면 %d)에 걸린다" % [what, s["what"], int(float(s["top"]))])
		for m: Dictionary in layout.get("moving_platforms", []):      # 오가는 승강대의 길에 떨어지면 단단한 것끼리 뚫고 지나간다
			var half: float = float(m["w"]) * 0.5 + LOAD_HALF + 4.0
			if at.x > minf((m["from"] as Vector2).x, (m["to"] as Vector2).x) - half and at.x < maxf((m["from"] as Vector2).x, (m["to"] as Vector2).x) + half:
				bad.append("%s이 승강대(%d~%d)의 길에 떨어진다" % [what, int((m["from"] as Vector2).x), int((m["to"] as Vector2).x)])
		for h: Dictionary in layout.get("held", []):
			if absf((h["at"] as Vector2).x - at.x) < LOAD_HALF + 28.0:
				bad.append("%s이 맡긴 %s 와 겹친다" % [what, h["what"]])
		if absf(box.x - at.x) < LOAD_HALF + 36.0:
			bad.append("%s이 배전함의 케이블을 가린다" % what)
		if is_finite(at.y) and at.y < LOAD_TOP:
			bad.append("%s이 요원을 레일보다 높이 올린다" % what)
		for x in xs:
			if absf(float(x) - at.x) < LOAD_HALF * 2.0 + 16.0:
				bad.append("%s이 추 %d 와 닿는다" % [what, int(x)])
		xs.append(at.x)
	for x in one.get("early", []):
		if not xs.has(float(x)):
			bad.append("%s의 early 에 적은 %d 은 추의 자리가 아니다" % [name, int(x)])
	return bad

# 맡긴 장치가 돕는 자리. 깨어날 때 화면에 보이고, 처음부터 서 있는 적 가운데 둘은 닿아야 한다.
static func _check_held(layout: Dictionary) -> Array:
	var bad: Array = []
	for one: Dictionary in layout.get("held", []):
		var at: Vector2 = one["at"]
		var name: String = "맡긴 %s(%d,%d)" % [one["what"], int(at.x), int(at.y)]
		if str(one["what"]) == "weight":     # 배전함이 거느린 추와 같은 자리를 지킨다. 저 자신과는 견주지 않는다
			var rest: Dictionary = layout.duplicate()
			rest["held"] = (layout["held"] as Array).filter(func(h: Dictionary) -> bool: return h != one)
			for b: Dictionary in layout.get("boxes", [{"box": Vector2(-9999.0, 0.0)}]):
				bad.append_array(_check_loads(rest, {"weights": [at.x]}, name, b["box"]))
		if str(one["what"]) != "gun":
			bad.append_array(_check_held_floor(layout, one, name))
			continue
		for s in _surfaces(layout):
			if at.x + 20.0 > float(s["left"]) and at.x - 20.0 < float(s["right"]) and at.y + 24.0 > float(s["top"]) and at.y - 20.0 < float(s["bottom"]):
				bad.append("%s이 %s(윗면 %d)에 박혔다" % [name, s["what"], int(float(s["top"]))])
		if one.has("wave"):                  # 문이 잠긴 방에서는 웨이브에 맞추어 깨어난다. 적은 그때마다 새로 온다
			if int(one["wave"]) > (layout.get("waves", []) as Array).size():
				bad.append("%s이 깨어날 웨이브가 없다" % name)
			continue
		var ahead: float = at.x - float(one["wake"])
		if ahead < 200.0 or ahead > 620.0:
			bad.append("%s이 깨어날 때 화면에 보이지 않거나 너무 가깝다(%d)" % [name, int(ahead)])
		var seen: int = 0
		for u in _entries(layout.get("enemies", {})):
			var chest: Vector2 = (u["at"] as Vector2) + Vector2(0.0, -28.0)
			if chest.distance_to(at) < 680.0 and chest.y > at.y - 24.0 and _in_sight(layout, at, chest):
				seen += 1
		if seen < 2:
			bad.append("%s이 닿는 적이 %d뿐이다" % [name, seen])
	return bad

# 바닥에 선 맡긴 장치(증기, 전기, 추). at 은 바닥의 자리이다. 디딜 바닥에 있고, 깨어날 때 화면에 보이고, 그 바닥에 선 적 둘이 걸어서 닿을 만한 데 있다.
# 카메라가 멈춰 있는 방(ARENA)은 처음부터 모두 보이므로 깨는 자리를 묻지 않는다.
const HELD_NEAR: float = 520.0
static func _check_held_floor(layout: Dictionary, one: Dictionary, name: String) -> Array:
	var bad: Array = []
	var at: Vector2 = one["at"]
	if absf(MapData.floor_top(layout, at.x) - at.y) > 1.0:
		bad.append("%s이 바닥에 있지 않다" % name)
	var half: float = LOAD_HALF if str(one["what"]) == "weight" else 14.0
	for s in _surfaces(layout):
		if str(one["what"]) != "spark" and at.x + half + LOAD_AIR > float(s["left"]) and at.x - half - LOAD_AIR < float(s["right"]) and float(s["bottom"]) > at.y - 422.0 and float(s["top"]) < at.y - 1.0:
			bad.append("%s의 위를 %s(윗면 %d)이 막는다" % [name, s["what"], int(float(s["top"]))])
	if one.has("wave"):
		if int(one["wave"]) > (layout.get("waves", []) as Array).size():
			bad.append("%s이 깨어날 웨이브가 없다" % name)
		return bad
	var ahead: float = at.x - float(one["wake"])
	if str(layout.get("world_type", "")) != "ARENA" and (ahead < 200.0 or ahead > 620.0):
		bad.append("%s이 깨어날 때 화면에 보이지 않거나 너무 가깝다(%d)" % [name, int(ahead)])
	var walks: int = 0
	for r: Dictionary in layout.get("rush", []):      # 떼로 내려온 경비도 그 바닥을 걷는다
		for m in r.get("men", []):
			var rx: float = float((m as Dictionary)["x"]) if m is Dictionary else float(m)
			if absf(rx - at.x) < HELD_NEAR and absf(MapData.floor_top(layout, rx) - at.y) < 40.0:
				walks += 1
	for u in _entries(layout.get("enemies", {})):
		if absf((u["at"] as Vector2).y - at.y) < 40.0 and absf((u["at"] as Vector2).x - at.x) < HELD_NEAR:
			walks += 1
	if walks < 2:
		bad.append("%s에 걸어서 닿을 적이 %d뿐이다" % [name, walks])
	return bad

# 배전함을 쏠 수 있는 자리들. [면의 이름, 윗면, 가장 가까운 x, 서서(0) 한 번 뛰어(1) 두 번 뛰어(2)] 를 가까운 차례로 준다.
static func box_stands(layout: Dictionary, at: Vector2) -> Array:
	var out: Array = []
	for s in _surfaces(layout):
		var up: float = float(s["top"]) - MUZZLE - at.y      # 선 채로 총구가 함보다 얼마나 낮은가
		var how: int = 0 if absf(up) < 20.0 else (1 if up > 0.0 and up < HOP + 20.0 else (2 if up > 0.0 and up < TWICE + 20.0 else -1))
		if how < 0:
			continue
		for side: float in [-1.0, 1.0]:
			var x: float = clampf(at.x + side * 90.0, float(s["left"]) + 14.0, float(s["right"]) - 14.0)
			var d: float = absf(x - at.x)
			if d < CUT_NEAR or d > CUT_FAR or signf(x - at.x) != side or not _in_sight(layout, Vector2(x, at.y), at):
				continue
			out.append([s["what"], float(s["top"]), x, how])
	out.sort_custom(func(a: Array, b: Array) -> bool: return int(a[3]) * 1000 + absf(float(a[2]) - at.x) < int(b[3]) * 1000 + absf(float(b[2]) - at.x))
	return out

# 배전함에 손이 닿는 자리들. [면의 이름, 윗면, 가장 가까운 x, 서서(0) 한 번 뛰어(1) 두 번 뛰어(2)] 를 쉬운 차례로 준다(CutBox._felt 과 같은 치수).
static func box_reach(layout: Dictionary, at: Vector2) -> Array:
	var out: Array = []
	for s in _surfaces(layout):
		var top: float = float(s["top"])
		if top <= at.y - CUT_BOX.y * 0.5:
			continue
		var x: float = clampf(at.x, float(s["left"]), float(s["right"]))
		if absf(x - at.x) > HAND_SIDE:
			if leaps_to(top, absf(x - at.x), at.y):
				out.append([s["what"], top, x, 1])
			continue
		var up: float = maxf(0.0, top - (at.y + CUT_BOX.y * 0.5 + HAND_TOP))
		var how: int = 0 if up <= 0.0 else (1 if up < HOP else (2 if up < TWICE else -1))
		if how >= 0:
			out.append([s["what"], top, x, how])
	out.sort_custom(func(a: Array, b: Array) -> bool: return int(a[3]) < int(b[3]))
	return out

# 이 배전함이 총알의 줄에 걸리는 자리들의 윗면. 그 위에 서서 뒤의 적을 쏘면 함이 먼저 부서진다(2026-12-28).
# 함을 쏘려는 요원은 뛰어서 쏘거나 다른 발판에 올라선다.
static func box_lines(layout: Dictionary, at: Vector2) -> Array:
	var out: Array = []
	for s in _surfaces(layout):
		if absf(float(s["top"]) - MUZZLE - at.y) > CUT_BOX.y * 0.5 + SHOT_HALF:
			continue
		var x: float = clampf(at.x, float(s["left"]), float(s["right"]))
		if absf(x - at.x) < CUT_FAR and (absf(x - at.x) < 1.0 or _in_sight(layout, Vector2(x, at.y), at)):
			out.append(float(s["top"]))
	return out

# 윗면이 top 인 자리의 끝에서 달려가며 한 번 뛰면, gap 만큼 떨어진 배전함(높이 y)에 떨어지기 전에 손이 닿는가. 요원은 1초에 240 을 달리고 104 를 뛰어오른다.
static func leaps_to(top: float, gap: float, y: float) -> bool:
	for i in range(1, 60):
		var t: float = float(i) / 60.0
		var feet: float = top - 540.0 * t + 700.0 * t * t
		if gap - 240.0 * t < HAND_SIDE and y - CUT_BOX.y * 0.5 < feet and y + CUT_BOX.y * 0.5 > feet - HAND_TOP:
			return true
	return false

# 미리 놓아 둔 구슬과 회복 십자가 발판이나 바닥에 박히지 않는다. 3D 로 그린 발판은 앞면의 띠가 있어서, 조금만 낮게 놓아도 아래 반이 띠에 가린다.
static func _check_gems(layout: Dictionary) -> Array:
	var bad: Array = []
	var rewards: Dictionary = layout.get("rewards", {})
	for kind: String in ["xp_orbs", "gate_orbs", "hp_pickups"]:
		for at: Vector2 in rewards.get(kind, []):
			for s in _surfaces(layout):
				if at.x + GEM > float(s["left"]) and at.x - GEM < float(s["right"]) and at.y + GEM > float(s["top"]) and at.y - GEM < float(s["bottom"]):
					bad.append("%s(%d,%d)이 %s(윗면 %d)에 박혔다" % [kind, int(at.x), int(at.y), s["what"], int(float(s["top"]))])
	return bad

# 바닥 위의 낮은 발판이 요원의 탄만 막고 적의 탄은 밑으로 보내면, 서로 마주 보고 쏘는데 한쪽만 맞는다.
static func _check_low_platforms(layout: Dictionary) -> Array:
	var bad: Array = []
	for p in layout.get("platforms", []):
		var c: Vector2 = (p as Dictionary).get("pos", Vector2.ZERO)
		var gap: float = MapData.floor_top(layout, c.x) - (c.y + 12.0)   # 바닥과 발판 밑면 사이
		if gap < SHOT_HIGH and gap > SHOT_LOW:
			bad.append("발판(%d,%d)이 요원의 탄만 막고 적의 탄은 지나 보낸다. %dpx 올린다" % [int(c.x), int(c.y), int(ceil(SHOT_HIGH - gap))])
	return bad

static func _check_spot(layout: Dictionary, u: Dictionary) -> Array:
	var at: Vector2 = u["at"]
	var world: Vector2 = layout.get("world_size", Vector2(4400.0, 720.0))
	if at.x < 40.0 or at.x > world.x - 40.0 or at.y < 0.0 or at.y > world.y:
		return ["%s 세계 밖" % _name(u)]
	if u["kind"] in FLYING:
		return []
	var foot: Dictionary = _footing(layout, at)
	if foot.is_empty():
		return ["%s 발밑이 없다" % _name(u)]
	var bad: Array = []
	var top: float = float(foot["top"])
	if top - at.y > MAX_DROP:
		bad.append("%s 바닥에서 %dpx 떠 있다" % [_name(u), int(top - at.y)])
	if foot["what"] != "지면" and (at.x - float(foot["left"]) < 14.0 or float(foot["right"]) - at.x < 14.0):
		bad.append("%s 발판 끝에 걸쳐 있다" % _name(u))
	for s in _surfaces(layout):
		if s["what"] == "지면" or s == foot:
			continue
		var overlap_x: bool = at.x + BODY_HALF_W > float(s["left"]) and at.x - BODY_HALF_W < float(s["right"])
		if overlap_x and float(s["bottom"]) > top - BODY_H and float(s["top"]) < top - LIP:
			bad.append("%s 몸이 %s(위 y%d)에 겹친다" % [_name(u), s["what"], int(s["top"])])
	for sp in layout.get("spikes", []):
		var d: Dictionary = sp
		var sy: float = float(d.get("y", MapData.ground_y(layout) - 6.0))
		if absf(sy + 6.0 - top) < 30.0 and absf(at.x - float(d.get("x", 0.0))) < float(d.get("w", 90.0)) * 0.5 + BODY_HALF_W:
			bad.append("%s 가시(x%d) 위에 선다" % [_name(u), int(d.get("x", 0.0))])
	return bad

static func _check_start(layout: Dictionary, u: Dictionary) -> Array:
	var at: Vector2 = u["at"]
	var start: Vector2 = layout.get("player_start", Vector2(140.0, 540.0))
	if _is_vertical(layout):
		return ["%s 출발점과 너무 가깝다" % _name(u)] if at.distance_to(start) < 200.0 else []
	var gap: float = absf(at.x - start.x)
	# 방향을 적지 않은 적은 처음에 요원 쪽을 본다(Enemy._settle).
	var turned_away: bool = int((u["traits"] as Dictionary).get("face", 0)) == int(signf(at.x - start.x))
	var need: float = START_CLEAR_FACING if not turned_away and u["kind"] in ["patrol", "bomber", "grenadier"] else START_CLEAR
	if u["kind"] == "sniper":
		need = START_CLEAR_SNIPER
	return ["%s 출발점과 %dpx (필요 %d)" % [_name(u), int(gap), int(need)]] if gap < need else []

# 들어서자마자 기믹 안에 서 있지 않은가. 코드가 놓는 판정(압력판, 단말기, 골)은 자료에 없으므로 BootSweep 이 방을 띄워서 본다.
static func _check_start_ground(layout: Dictionary) -> Array:
	if _is_vertical(layout):
		return []
	var x: float = (layout.get("player_start", Vector2(140.0, 540.0)) as Vector2).x
	var bad: Array = []
	for s in _gimmick_spans(layout):
		var gap: float = maxf(float(s["left"]) - x, x - float(s["right"]))
		if gap < START_APART:
			bad.append("출발점(x%d)이 %s(x%d~%d)에 닿는다" % [int(x), s["what"], int(s["left"]), int(s["right"])])
	return bad

# 바닥을 차지하는 기믹의 좌우 폭. 판정 폭은 각 기믹 스크립트에 있는 값이다.
static func _gimmick_spans(layout: Dictionary) -> Array:
	var out: Array = []
	for rule in [["steam_vents", 32.0, "증기 분출구"], ["drips", 30.0, "낙수"], ["tripwires", 4.0, "감지선"], ["shutters", 13.0, "셔터"]]:
		for g in layout.get(rule[0], []):
			var gx: float = float((g as Dictionary).get("x", 0.0))
			out.append({"left": gx - float(rule[1]), "right": gx + float(rule[1]), "what": rule[2]})
	for rule in [["arc_zones", "x1", "x2", "방전 구간"], ["conveyors", "x1", "x2", "벨트"], ["debris_zones", "x_min", "x_max", "낙하 잔해 구간"]]:
		for g in layout.get(rule[0], []):
			out.append({"left": float((g as Dictionary).get(rule[1], 0.0)), "right": float((g as Dictionary).get(rule[2], 0.0)), "what": rule[3]})
	for rule in [["spikes", 90.0, "가시"], ["deceit_spikes", 120.0, "위장 가시"], ["deceit_spikes_alt", 120.0, "위장 가시"], ["hurdles", 50.0, "잔해"]]:
		for g in layout.get(rule[0], []):
			var d: Dictionary = g
			if bool(d.get("floor", false)):
				continue   # 딛고 서는 바닥의 한 단이다
			var half: float = float(d.get("w", rule[1])) * 0.5
			out.append({"left": float(d.get("x", 0.0)) - half, "right": float(d.get("x", 0.0)) + half, "what": rule[2]})
	for c in layout.get("destructible_covers", []):
		var at: Vector2 = (c as Dictionary).get("pos", Vector2.ZERO)
		var hw: float = float((c as Dictionary).get("w", 96.0)) * 0.5
		out.append({"left": at.x - hw, "right": at.x + hw, "what": "엄폐물"})
	for j in layout.get("discharge_jets", []):
		var jx: float = float((j as Dictionary).get("x", 0.0))
		var end: float = jx + float((j as Dictionary).get("len", 480.0)) * float((j as Dictionary).get("dir", 1))
		out.append({"left": minf(jx, end), "right": maxf(jx, end), "what": "방류"})
	var lever: Variant = (layout.get("mid_gate", {}) as Dictionary).get("lever")
	if lever is Vector2:
		out.append({"left": (lever as Vector2).x - 20.0, "right": (lever as Vector2).x + 20.0, "what": "레버"})
	return out

# 감지선은 걷는 요원의 발에 걸려야 한다. LaserTripwire 는 발의 높이만 보므로, 바닥에서 떠 있는 선은 밑으로 걸어 지나가도 켜지지 않는다.
static func _check_tripwires(layout: Dictionary) -> Array:
	var bad: Array = []
	if _is_vertical(layout):
		return bad
	for t in layout.get("tripwires", []):
		var wire: Dictionary = t
		var gy: float = MapData.floor_top(layout, float(wire.get("x", 0.0)))
		var y0: float = float(wire.get("y", 0.0))
		var y1: float = y0 + float(wire.get("len", 240.0)) * (-1.0 if str(wire.get("dir", "down")) == "up" else 1.0)
		if minf(y0, y1) > gy - 2.0 or maxf(y0, y1) < gy - 2.0:
			bad.append("감지선(%d) 바닥(%d)에 닿지 않아 걸어서는 켜지지 않는다" % [int(wire.get("x", 0.0)), int(gy)])
		var linked: Array = (layout.get("traps", []) as Array).filter(func(g: Dictionary) -> bool:
			return str(g.get("trigger_id", "")) == str(wire.get("trigger_id", "")))
		if linked.is_empty():
			bad.append("감지선(%d) 이어진 포탑이 없다" % int(wire.get("x", 0.0)))
	return bad

# 저격수와 마주 보는 발판이 조금 높으면, 저격수는 요원을 맞히는데 요원의 총알은 저격수의 머리 위로 지나간다. 높이가 비슷해 보여서 왜 맞지 않는지도 알 수 없다.
# 요원은 왼쪽에서 오므로 그쪽 발판만 본다. 정면으로 잡지 못하게 만든 둥지의 저격수(nest_snipers)와 세로 방은 뺀다.
static func _check_overhead(layout: Dictionary, u: Dictionary) -> Array:
	if u["kind"] != "sniper" or _is_vertical(layout) or bool(layout.get("nest_snipers", false)):
		return []
	var at: Vector2 = u["at"]
	var under: Dictionary = _footing(layout, at)
	if under.is_empty():
		return []
	var bad: Array = []
	for p in layout.get("platforms", []):
		var c: Vector2 = (p as Dictionary)["pos"]
		var gap: float = at.x - c.x - float((p as Dictionary).get("w", 160.0)) * 0.5
		var up: float = float(under["top"]) - (c.y - PLATE_HALF)
		if gap > 0.0 and gap < CUT_FAR and up > SNIPER_H - MUZZLE + BULLET_HALF and up < SNIPER_H - MUZZLE + OVER_MOST:
			bad.append("%s 마주 보는 발판(x%d)이 %dpx 높아서 요원의 총알이 머리 위로 지나간다" % [_name(u), int(c.x), int(up)])
	return bad

static func _check_goal(layout: Dictionary, u: Dictionary) -> Array:
	if str(layout.get("goal_type", "POSITION")) != "POSITION" or _is_vertical(layout):
		return []
	var goal: Vector2 = layout.get("goal_pos", Vector2.ZERO)
	return ["%s 골보다 뒤에 있다" % _name(u)] if ((u["at"] as Vector2).x - goal.x) * way(layout) > -40.0 else []

# 요원이 뛰는 쪽. 되짚어 나가는 방(MapsHome)은 오른쪽 문에서 왼쪽 문으로 간다.
static func way(layout: Dictionary) -> float:
	return -1.0 if (layout.get("goal_pos", Vector2.ZERO) as Vector2).x < (layout.get("player_start", Vector2(140.0, 540.0)) as Vector2).x else 1.0

# 유탄병은 떨어질 자리까지 길이 트여 있어야 팔을 든다. 요원의 머리 위나 둘 사이에 발판이 걸쳐 있으면 한 번도 던지지 못한다.
static func _check_throw(layout: Dictionary, u: Dictionary) -> Array:
	if u["kind"] != "grenadier" or _is_vertical(layout):
		return []
	var share: float = throw_share(layout, u)
	if share >= THROW_SHARE:
		return []
	return ["%s 다가오는 바닥의 %d%%에만 유탄이 닿는다(필요 %d%%)" % [_name(u), int(share * 100.0), int(THROW_SHARE * 100.0)]]

# 요원이 다가오는 쪽 바닥을 20px마다 짚어 유탄이 닿는 몫을 센다.
static func throw_share(layout: Dictionary, u: Dictionary) -> float:
	var at: Vector2 = u["at"]
	var foot: Dictionary = _footing(layout, at)
	if foot.is_empty():
		return 0.0
	var side: float = signf((layout.get("player_start", Vector2(140.0, 540.0)) as Vector2).x - at.x)
	var hand := Vector2(at.x + side * 5.0, float(foot["top"]) - THROW_HAND)
	var seen: int = 0
	var reached: int = 0
	var gap: float = THROW_NEAR
	while gap <= THROW_FAR:
		var spot := Vector2(at.x + side * gap, MapData.floor_top(layout, at.x + side * gap) - EnemyGrenade.BODY)
		gap += 20.0
		if spot.x < 40.0:
			break
		seen += 1
		if _throw_clear(layout, hand, spot):
			reached += 1
	return float(reached) / float(maxi(1, seen))

# EnemyGrenade.path_clear 를 자료 위에서 셈한다. 올라갈 때는 발판을 지나가고, 내려올 때는 무엇에도 걸리지 않아야 한다.
static func _throw_clear(layout: Dictionary, a: Vector2, b: Vector2) -> bool:
	var prev: Vector2 = a
	for i in EnemyGrenade.PATH_STEPS:
		var next: Vector2 = EnemyGrenade.point(a, b, float(i + 1) / float(EnemyGrenade.PATH_STEPS))
		for s in _surfaces(layout):
			if s["what"] == "지면" or (s["what"] == "발판" and next.y < prev.y):
				continue
			var box := Rect2(float(s["left"]), float(s["top"]), float(s["right"]) - float(s["left"]), float(s["bottom"]) - float(s["top"])).grow(EnemyGrenade.BODY - 1.0)
			if box.has_point(prev) or box.has_point(next) or box.has_point((prev + next) * 0.5):
				return false
		prev = next
	return true

static func _is_vertical(layout: Dictionary) -> bool:
	return str(layout.get("world_type", "HORIZONTAL")).begins_with("VERTICAL")

# ─── 방 전체 ───

static func _check_kinds(rid: String, act: int, units: Array) -> Array:
	var bad: Array = []
	for u in units:
		if act == 0 and not (u["kind"] in ACT1_KINDS):
			bad.append("%s 막 1에는 사람 경비만 둔다(%s)" % [_name(u), rid])
	var throwers: Array = units.filter(func(u: Dictionary) -> bool: return u["kind"] == "grenadier")
	for i in throwers.size():
		for j in range(i + 1, throwers.size()):
			if (throwers[i]["at"] as Vector2).distance_to(throwers[j]["at"]) < GRENADIER_GAP:
				bad.append("%s 와 %s 유탄병 둘이 한 조우에 있다" % [_name(throwers[i]), _name(throwers[j])])
	return bad

# 한 화면쯤 되는 폭에 몇이나 서 있는가. 늘리는 대신 구성을 바꾸라는 뜻의 상한이다.
static func _check_crowd(layout: Dictionary, units: Array, act: int) -> Array:
	var vertical: bool = _is_vertical(layout)
	var limit: int = int(layout.get("crowd_max", CROWD_MAX[clampi(act, 0, CROWD_MAX.size() - 1)]))
	for u in units:
		var from: float = (u["at"] as Vector2).y if vertical else (u["at"] as Vector2).x
		var n: int = 0
		for v in units:
			var t: float = (v["at"] as Vector2).y if vertical else (v["at"] as Vector2).x
			if t >= from and t <= from + (CROWD_WINDOW * 0.6 if vertical else CROWD_WINDOW):
				n += 1
		if n > limit:
			return ["%s 부터 한 화면에 %d명(상한 %d)" % [_name(u), n, limit]]
	return []

static func _check_gate(layout: Dictionary, units: Array) -> Array:
	var g: Dictionary = layout.get("mid_gate", {})
	if g.is_empty():
		return []
	var bad: Array = []
	var gx: float = float(g.get("x", 0.0))
	for u in units:
		if absf((u["at"] as Vector2).x - gx) < 24.0 + BODY_HALF_W + 16.0:
			bad.append("%s 관문(x%d)에 끼인다" % [_name(u), int(gx)])
	match str(g.get("mode", "lever")):
		"lever":
			var lever: Vector2 = g.get("lever", Vector2.ZERO)
			for u in units:
				if u["kind"] == "drone" and (u["at"] as Vector2).distance_to(lever) < 300.0:
					bad.append("%s 레버 위에 드론이 떠 있다" % _name(u))
		"clear":
			var zone: Array = g.get("zone", [])
			var guards: int = 0
			for u in units:
				var x: float = (u["at"] as Vector2).x
				if x < float(zone[0]) or x > minf(float(zone[1]), gx - 40.0):
					continue
				guards += 1
				if u["kind"] == "shield":
					bad.append("%s 전멸 관문 구역에 방패병을 두지 않는다" % _name(u))
			if guards == 0:
				bad.append("관문(x%d) 구역에 경비가 없다" % int(gx))
	return bad

# ─── 매복 ───

static func _check_ambushes(layout: Dictionary, act: int, rid: String) -> Array:
	var bad: Array = []
	var list: Array = layout.get("ambushes", [])
	if list.size() > 1:
		bad.append("매복이 %d번이다. 방마다 하나까지다" % list.size())
	for a0 in list:
		var a: Dictionary = a0
		var units: Array = _entries(a.get("enemies", {}))
		if units.is_empty() or units.size() > AMBUSH_MAX:
			bad.append("매복이 %d명이다(1~%d)" % [units.size(), AMBUSH_MAX])
		bad.append_array(_check_kinds(rid, act, units))
		var vertical: bool = a.has("y")
		var line: float = float(a.get("y" if vertical else "x", 0.0))
		var start: Vector2 = layout.get("player_start", Vector2(140.0, 540.0))
		var goal: Vector2 = layout.get("goal_pos", Vector2.ZERO)
		var s: float = start.y if vertical else start.x
		var e: float = goal.y if vertical else goal.x
		if (line - s) * (e - s) <= 0.0 or absf(line - s) >= absf(e - s) - 200.0:
			bad.append("매복 선 %d 이 출발점과 골 사이에 없다" % int(line))
		for u in units:
			bad.append_array(_check_spot(layout, u))
			bad.append_array(_check_goal(layout, u))
			bad.append_array(_check_ambush_view(layout, u, line, vertical))
		# 막 1(act 0)은 뒤에서도 나온다는 것을 배우는 곳이라 그냥 지나칠 수 있어도 된다. 되짚어 나가는 길에서 뒤에 내려오는 무리는 등을 떠미는 것이다.
		if act >= 1 and not layout.has("alarm") and not vertical and not _held_ahead(layout, units, line, signf(e - s)):
			bad.append("매복(선 x%d)이 뒤에서만 나오는데 앞에 요원을 붙잡는 것이 없다. 걷기만 해도 지나친다" % int(line))
	return bad

# ─── 떼로 몰려오는 경비 ───

const RUSH_MEN: int = 7                  # 한 무리의 상한
const RUSH_CLEAR: float = 26.0           # 장치가 떨어지거나 솟는 자리에서 비키는 거리(몸의 반폭에 더한다)

# 천장에서 x 로 내려온 경비가 설 수 있는 자리인가. 설 수 없으면 그 까닭을 준다. gate 는 문 앞의 마지막 떼이다. 그 떼만 노란 선 안에 내려선다.
static func rush_spot(layout: Dictionary, x: float, gate: bool = false) -> String:
	var foot: Dictionary = {}
	for s in _surfaces(layout):
		if x > float(s["left"]) and x < float(s["right"]) and (foot.is_empty() or float(s["top"]) < float(foot["top"])):
			foot = s
	if foot.is_empty():
		return "발밑이 없다"
	if foot["what"] in ["엄폐물", "벽"]:
		return "%s 위다" % foot["what"]
	var top: float = float(foot["top"])
	var gy: float = MapData.ground_y(layout)
	if gy - top > 260.0:
		return "너무 높은 발판이다"
	var u: Dictionary = _unit("patrol", Vector2(x, top - 2.0))
	for line: String in _check_spot(layout, u) + _check_goal(layout, u):
		return line
	for s in _surfaces(layout):                 # 옆 발판의 끝에 어깨가 걸린다
		if s != foot and float(s["top"]) < top and x + BODY_HALF_W > float(s["left"]) and x - BODY_HALF_W < float(s["right"]):
			return "내려오는 길을 발판이 막는다"
	for r: Vector2 in StageRush.perils(layout, gate):
		if x > r.x - BODY_HALF_W - RUSH_CLEAR and x < r.y + BODY_HALF_W + RUSH_CLEAR:
			return "장치의 자리다"
	for u2 in _entries(layout.get("enemies", {})):
		var o: Vector2 = u2["at"]
		if absf(o.x - x) < 44.0 and absf(o.y - top) < 40.0:
			return "먼저 서 있는 적과 겹친다"
	for one: Dictionary in layout.get("boxes", []):
		if absf((one["box"] as Vector2).x - x) < 46.0:
			return "배전함의 기둥에 걸린다"
	return ""

# 세로 방에서 벽을 타고 내려올 자리. 줄을 맨 높이(from)에서 요원이 방금 올라선 지붕까지 아무것도 없어야 하고, 요원이 올라서는 자리(at)에서 떨어져 있어야 한다.
static func rush_ledge(layout: Dictionary, one: Dictionary, x: float) -> String:
	var from: float = float(one.get("from", -INF))
	var foot: Dictionary = {}
	for s in _surfaces(layout):
		if float(s["top"]) > from and x + BODY_HALF_W > float(s["left"]) and x - BODY_HALF_W < float(s["right"]) and (foot.is_empty() or float(s["top"]) < float(foot["top"])):
			foot = s
	if foot.is_empty() or x - BODY_HALF_W < float(foot["left"]) or x + BODY_HALF_W > float(foot["right"]):
		return "발밑이 없거나 발판의 끝에 걸린다"
	var top: float = float(foot["top"])
	if absf(top - float(one["y"])) > 60.0:
		return "요원이 올라선 지붕이 아니라 y%d 에 내려선다" % int(top)
	if top - from < 180.0:
		return "줄이 %dpx 로 너무 짧다" % int(top - from)
	if absf(x - float(one["at"])) < AMBUSH_NEAR:
		return "요원이 올라서는 자리(x%d)와 너무 가깝다" % int(one["at"])
	for u in _entries(layout.get("enemies", {})):
		var o: Vector2 = u["at"]
		if absf(o.x - x) < 44.0 and absf(o.y - top) < 40.0:
			return "먼저 서 있는 적과 겹친다"
	return ""

# 무리에 적힌 한 사람의 x. 숫자 하나로 적기도 하고 성질을 붙인 사전으로 적기도 한다.
static func man_x(m: Variant) -> float:
	return float((m as Dictionary)["x"]) if m is Dictionary else float(m)

# 총알을 받아 주는 사람인가. 로봇 둘(ace, elite)과 방패병이다.
static func _takes_shots(m: Variant) -> bool:
	return m is Dictionary and ((m as Dictionary).get("ace") == true or (m as Dictionary).get("elite") == true or str((m as Dictionary).get("kind", "")) == "shield")

const DOOR_CLEAR: float = 60.0           # 문의 반폭 24에 로봇의 반폭과 틈을 더했다

# 레버로 여는 문 너머에 처음부터 서 있는 무리("door"). 줄을 타고 내려오지 않으므로 화면과 거리의 규칙이 다르다.
static func _check_door(layout: Dictionary, one: Dictionary) -> Array:
	var bad: Array = []
	var g: Dictionary = layout.get("mid_gate", {})
	if str(g.get("mode", "")) != "lever" or float(g.get("x", 0.0)) != float(one["x"]):
		return ["문 너머의 무리(x%d)가 기다릴 문이 없다. 레버로 여는 문의 자리에 적는다" % int(one["x"])]
	var gate_x: float = float(g["x"])
	var ahead: float = way(layout)
	var men: Array = one.get("men", [])
	if men.is_empty() or men.size() > RUSH_MEN:
		bad.append("문 너머의 무리가 %d명이다(1~%d)" % [men.size(), RUSH_MEN])
	var spots: Array = men.map(func(m: Variant) -> float: return man_x(m))
	if not men.is_empty() and not (_takes_shots(men[0]) and spots.all(func(x: float) -> bool: return (x - float(spots[0])) * ahead >= 0.0)):
		bad.append("문 너머의 무리는 총알을 받을 앞장이 문에서 가장 가까이 선다")
	for i in 2:                                   # 베테랑 요원에서 맨 뒤에 이어 서는 사람들
		spots.append(float(spots[-1]) + StageRush.BESIDE * ahead)
	for i in spots.size():
		var u: Dictionary = _unit("patrol", Vector2(float(spots[i]), MapData.floor_top(layout, float(spots[i])) - 2.0))
		if (float(spots[i]) - gate_x) * ahead < DOOR_CLEAR:
			bad.append("%s 문 너머에 서지 않는다" % _name(u))
		bad.append_array(_check_spot(layout, u) + _check_goal(layout, u))
		if i > 0 and absf(float(spots[i]) - float(spots[i - 1])) < StageRush.BESIDE:
			bad.append("%s 앞사람과 너무 붙어 선다" % _name(u))
		for u2 in _entries(layout.get("enemies", {})):
			if absf((u2["at"] as Vector2).x - float(spots[i])) < 44.0 and absf((u2["at"] as Vector2).y - (u["at"] as Vector2).y) < 40.0:
				bad.append("%s 먼저 서 있는 적과 겹친다" % _name(u))
	return bad

static func _check_rush(layout: Dictionary, units: Array) -> Array:
	var bad: Array = []
	var world: Vector2 = layout.get("world_size", Vector2(4400.0, 720.0))
	for one: Dictionary in layout.get("rush", []):
		if one.has("door"):
			bad.append_array(_check_door(layout, one))
			continue
		var men: Array = one.get("men", [])
		var name: String = "몰려오는 무리(%s)" % ("x%d" % int(one["x"]) if one.has("x") else ("y%d" % int(one["y"]) if one.has("y") else "웨이브 %d" % (int(one["wave"]) + 1)))
		if men.is_empty() or men.size() > RUSH_MEN:
			bad.append("%s가 %d명이다(1~%d)" % [name, men.size(), RUSH_MEN])
		var xs: Array = men.map(func(m: Variant) -> float: return float((m as Dictionary)["x"]) if m is Dictionary else float(m))
		for i in xs.size():
			var why: String = rush_ledge(layout, one, xs[i]) if one.has("y") else rush_spot(layout, xs[i], bool(one.get("gate", false)))
			if why != "":
				bad.append("%s의 %d 자리: %s" % [name, int(xs[i]), why])
			for j in range(i + 1, xs.size()):
				if absf(float(xs[i]) - float(xs[j])) < 40.0:
					bad.append("%s의 %d 와 %d 가 겹친다" % [name, int(xs[i]), int(xs[j])])
			if one.has("x"):
				var cam: float = clampf(float(one["x"]), VIEW_HALF_W, maxf(VIEW_HALF_W, world.x - VIEW_HALF_W))
				if absf(float(xs[i]) - cam) > VIEW_HALF_W - 40.0:
					bad.append("%s의 %d 자리가 화면 밖이다" % [name, int(xs[i])])
				if absf(float(xs[i]) - float(one["x"])) < AMBUSH_NEAR:
					bad.append("%s의 %d 자리가 요원과 너무 가깝다" % [name, int(xs[i])])
	var g: Dictionary = layout.get("mid_gate", {})
	if not g.is_empty():
		for one: Dictionary in layout.get("rush", []):
			for m in one.get("men", []):
				var x: float = man_x(m)
				if one.has("x") and not one.has("door") and (float(one["x"]) < float(g["x"])) != (x < float(g["x"])):
					bad.append("몰려오는 무리의 %d 자리와 선 사이를 관문이 막는다" % int(x))
	return bad

const SWEPT: int = 4                 # 총알을 받아 줄 사람 없이 이만큼이 한 줄로 서면 꿰뚫는 총알 한 발에 모두 쓰러진다
const SWEPT_ACT: int = 2             # 꿰뚫는 총알은 막 3부터 흔해진다. 앞의 두 막에서는 줄지어 선 떼를 쓸어 담게 둔다
const SHOT_FAR: float = 495.0        # 요원의 총알이 닿는 거리(Bullet)

# 한 무리에서 요원의 한쪽, 같은 바닥에 선 사람들을 본다. 넷 이상이면 요원에게 가장 가까운 사람이 로봇이나 방패병이어야 한다.
static func _check_swept(layout: Dictionary, act: int) -> Array:
	var bad: Array = []
	if act < SWEPT_ACT:
		return bad
	for one: Dictionary in layout.get("rush", []):
		var me: float = float(one.get("x", one.get("at", (layout.get("player_start", Vector2.ZERO) as Vector2).x)))
		var rows: Dictionary = {}                 # [어느 쪽, 바닥의 높이] → [[거리, 적힌 사람], …]
		for m: Variant in one.get("men", []):
			var x: float = man_x(m)
			var top: float = MapData.floor_top(layout, x)
			for s in _surfaces(layout):
				if x > float(s["left"]) and x < float(s["right"]):
					top = minf(top, float(s["top"]))
			var key: Array = [x > me, top]
			if not rows.has(key):
				rows[key] = []
			(rows[key] as Array).append([absf(x - me), m])
		for key: Array in rows:
			var line: Array = rows[key]
			line.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
			if line.size() >= SWEPT and not _takes_shots((line[0] as Array)[1]) and float((line[SWEPT - 1] as Array)[0]) - float((line[0] as Array)[0]) <= SHOT_FAR:
				bad.append("몰려오는 무리(%s)의 %d명이 앞장 없이 한 줄로 선다. 한 발에 모두 쓰러진다" % [str(one.get("x", one.get("y", one.get("wave")))), line.size()])
	return bad

const RUN: float = 240.0             # 요원의 달리기(Player.SPEED)
const TAKEN: float = 0.48            # 배전함에 손을 대고 VEIL 이 이어받아 무리를 부르기까지(CutStage._send)
const AIM: float = 0.7               # 땅에 선 적이 한 번 겨누는 시간(PatrolBehavior.FIRE_AIM_TIME)

# 선이나 배전함이 부른 무리가, 요원이 달려서 출구로 나가기 전에 싸움이 되는가. 무리의 반이 땅에 선 다음에 한 번 겨눌 시간이 남아야 한다.
# 출구로 가는 길에 적을 모두 잡아야 열리는 문이 있으면 달려 나갈 수 없으므로 보지 않는다.
static func _check_late(layout: Dictionary) -> Array:
	if str(layout.get("goal_type", "POSITION")) != "POSITION" or _is_vertical(layout) or layout.has("night"):
		return []
	var g: Dictionary = layout.get("mid_gate", {})
	var goal: float = (layout.get("goal_pos", Vector2.ZERO) as Vector2).x
	var calls: Array = []                         # [이름, 부르는 x, 땅에 서는 때들]
	for one: Dictionary in layout.get("rush", []):
		if one.has("x") and not one.has("door"):
			var lands: Array = []
			for m: Variant in one.get("men", []):
				lands.append(CutWire._drop_time(MapData.floor_top(layout, man_x(m)) - CutWire.TOP, StageRush.PACE) + StageRush.APART * lands.size())
			calls.append(["몰려오는 무리(x%d)" % int(one["x"]), float(one["x"]), lands])
	for one: Dictionary in layout.get("boxes", []):
		if one.has("crowd"):
			var held: bool = bool((layout.get("interference", {}) as Dictionary).get("lever_stops", false))      # 레버를 당겨야 VEIL 이 이어받는 방
			var at: Vector2 = g["lever"] if held else one["box"]
			calls.append(["배전함(x%d)이 부르는 무리" % int((one["box"] as Vector2).x), at.x, (one["crowd"] as Array).map(func(c: Array) -> float:
				return TAKEN + float(c[3]) + CutWire._drop_time(MapData.floor_top(layout, (c[1] as Vector2).x) - CutWire.TOP, CutWire.SLOW))])
	var bad: Array = []
	for one: Array in calls:
		var lands: Array = one[2]
		if lands.is_empty() or (str(g.get("mode", "")) == "clear" and (float(g["x"]) - float(one[1])) * way(layout) > 0.0):
			continue
		lands.sort()
		var out: float = (goal - float(one[1])) * way(layout) / RUN
		var half: float = float(lands[ceili(lands.size() * 0.5) - 1])
		if half + AIM > out:
			bad.append("%s: 반이 땅에 서는 데 %.2f초가 걸리는데 요원은 %.2f초 만에 나간다" % [one[0], half, out])
	return bad

# 떼의 앞장(StageRush). 조준병(경비 로봇)은 막 2부터, 정예병(대형 로봇)은 막 4부터 서고, 한 무리에 하나만 선다. 자리를 지키는 정예병도 막 4부터다.
const LEADS: Dictionary = {"ace": 1, "elite": 3}
const ELITE_ALONE: int = 2           # 떼를 이끌기 앞서 막 3에서 혼자 한 번 만난다

static func _check_leads(layout: Dictionary, act: int) -> Array:
	var bad: Array = []
	for one: Dictionary in layout.get("rush", []):
		var leads: int = 0
		for m in one.get("men", []):
			for key: String in LEADS:
				if m is Dictionary and (m as Dictionary).get(key) == true:
					leads += 1
					if act < int(LEADS[key]):
						bad.append("몰려오는 무리의 %d 자리: %s 는 막 %d부터 나온다" % [int(m["x"]), key, int(LEADS[key]) + 1])
		if leads > 1:
			bad.append("몰려오는 무리(%s) 하나에 앞장이 %d명이다" % [str(one.get("x", one.get("y", one.get("wave")))), leads])
	for u: Dictionary in _entries(layout.get("enemies", {})):
		if (u.get("traits", {}) as Dictionary).get("elite") == true and act < ELITE_ALONE:
			bad.append("%s: 혼자 서는 정예병은 막 %d부터 나온다" % [_name(u), ELITE_ALONE + 1])
	return bad

# 그 방에 처음부터 서 있는 적. 다른 모습으로 꾸민 적도 함께 적는다.
static func _standing(layout: Dictionary) -> Array:
	var out: Array = _entries(layout.get("enemies", {}))
	for d in layout.get("deceits", []):
		out.append(_unit(str((d as Dictionary).get("true", "bomber")), d))
	for f in layout.get("feigns", []):
		out.append(_unit("patrol", f))
	return out

# 주운 총을 들고 들어갈 다음 방의 적이 몇인가. 스테이지가 끝나거나 다음이 어두운 방이면 총을 버리고 가므로 없는 셈이다(HeldArm.carry).
static func _foes_next(rid: String, seg: int) -> int:
	var next: Dictionary = MapData.room(rid, seg + 1) if seg + 1 < MapData.segment_count(rid) else {}
	if next.is_empty() or not Arms.live(next):
		return 0
	var n: int = _standing(next).size()
	for one: Dictionary in next.get("rush", []):
		n += (one.get("men", []) as Array).size()
	return n

const ARMS_ACT: int = 1             # 기관총을 든 로봇은 막 2부터 나온다
const ARMS_AFTER: int = 5           # 기관총을 주운 다음에 적이 이만큼은 더 있어야 한다. 쏠 데가 없으면 주운 보람이 없다
const ARMS_APART: float = 1200.0    # 기관총 두 자루 사이

# 기관총({"arms": "mg"})을 든 로봇의 자리. 저격총은 저격수마다 떨어뜨리므로 적지 않는다.
static func _check_arms(layout: Dictionary, act: int, next: int) -> Array:
	var bad: Array = []
	var standing: Array = [] if layout.has("waves") else _standing(layout)
	var guns: Array = []                     # [x, 적힌 것]
	var foes: Array = standing.map(func(u: Dictionary) -> float: return (u["at"] as Vector2).x)
	for u: Dictionary in standing:
		if (u.get("traits", {}) as Dictionary).has("arms"):
			guns.append([(u["at"] as Vector2).x, u["traits"]])
	for one: Dictionary in layout.get("rush", []):
		for m: Variant in one.get("men", []):
			foes.append(man_x(m))
			if m is Dictionary and (m as Dictionary).has("arms"):
				guns.append([man_x(m), m])
	for w: Dictionary in layout.get("waves", []):
		for u: Dictionary in _entries(w.get("enemies", {})):
			if (u.get("traits", {}) as Dictionary).has("arms"):
				guns.append([(u["at"] as Vector2).x, u["traits"]])
	var ahead: float = way(layout)
	for i in guns.size():
		var x: float = guns[i][0]
		var who: Dictionary = guns[i][1]
		if str(who["arms"]) != Arms.MG or not (who.get("ace") == true or who.get("elite") == true):
			bad.append("총을 든 적(%d): 기관총을 든 로봇만 적는다" % int(x))
		if act < ARMS_ACT or not Arms.live(layout):
			bad.append("총을 든 적(%d): 막 1과 어두운 방에는 놓지 않는다" % int(x))
		if layout.has("waves"):
			continue
		var left: int = next + foes.filter(func(f: float) -> bool: return (f - x) * ahead > 0.0).size()
		if left < ARMS_AFTER:
			bad.append("총을 든 적(%d): 그 뒤로 적이 %d명뿐이다(%d명은 있어야 한다)" % [int(x), left, ARMS_AFTER])
		for j in range(i + 1, guns.size()):
			if absf(float(guns[j][0]) - x) < ARMS_APART:
				bad.append("총을 든 적 둘이 가깝다(%d, %d)" % [int(x), int(guns[j][0])])
	return bad

# 뒤에서 나온 적은 걸어가는 요원을 따라잡지 못한다. 적탄은 480px 를 나는 동안 요원(240)보다 130px 밖에 더 가지 못하고,
# 폭탄병은 210으로 뛴다. 그래서 앞에서도 나오거나, 닫힌 문이나 방패병이나 훑는 빔이 앞에서 요원을 붙잡아야 한다.
static func _held_ahead(layout: Dictionary, units: Array, line: float, way: float) -> bool:
	if layout.has("sweep_beam"):
		return true
	var stops: Array = []
	for u in units:
		stops.append((u["at"] as Vector2).x)
	for u in _entries(layout.get("enemies", {})):
		if u["kind"] == "shield":
			stops.append((u["at"] as Vector2).x)
	var g: Dictionary = layout.get("mid_gate", {})
	if not g.is_empty():
		stops.append(float(g.get("x", 0.0)))
	for x in stops:
		var gap: float = (float(x) - line) * way
		if gap > 0.0 and gap < AMBUSH_HOLD:
			return true
	return false

# 선을 넘는 순간 예고가 화면 안에서 보이는가, 요원과 너무 가깝지 않은가, 관문이 둘 사이를 막지 않는가.
static func _check_ambush_view(layout: Dictionary, u: Dictionary, line: float, vertical: bool) -> Array:
	var at: Vector2 = u["at"]
	var world: Vector2 = layout.get("world_size", Vector2(4400.0, 720.0))
	var bad: Array = []
	if vertical:
		if absf(at.y - line) > VIEW_HALF_H - 50.0:
			bad.append("%s 매복 자리가 화면 밖이다(선 y%d)" % [_name(u), int(line)])
		return bad
	var ahead: bool = at.x > line
	var gap: float = absf(at.x - line)
	var cam: float = clampf(line, VIEW_HALF_W, maxf(VIEW_HALF_W, world.x - VIEW_HALF_W))
	if gap < AMBUSH_NEAR:
		bad.append("%s 매복 자리가 선(x%d)과 %dpx 로 너무 가깝다" % [_name(u), int(line), int(gap)])
	if gap > (AMBUSH_FAR_AHEAD if ahead else AMBUSH_FAR_BEHIND) or absf(at.x - cam) > VIEW_HALF_W - 40.0:
		bad.append("%s 매복 자리가 화면 밖이다(선 x%d)" % [_name(u), int(line)])
	var g: Dictionary = layout.get("mid_gate", {})
	if not g.is_empty():
		var gx: float = float(g.get("x", 0.0))
		if (line < gx) != (at.x < gx):
			bad.append("%s 매복 자리와 선 사이를 관문(x%d)이 막는다" % [_name(u), int(gx)])
		var zone: Array = g.get("zone", [])
		if str(g.get("mode", "")) == "clear" and at.x >= float(zone[0]) - 40.0 and at.x <= gx:
			bad.append("%s 전멸 관문이 세지 않는 적이 구역 안에 나온다" % _name(u))
	return bad

# ─── 어두운 방 ───
# "night" 에 적은 것이 지켜야 할 규칙. 방을 새로 어둡게 만드는 차례는 docs/design/dark_rooms.md 에 있다.

static func _check_night(layout: Dictionary) -> Array:
	var plan: Dictionary = layout.get("night", {})
	if plan.is_empty():
		return []
	var bad: Array = []
	var by_lever: bool = str(plan.get("from", "")) == "lever"      # 차단기를 내리기 전까지는 밝은 방이라 적을 enemies 에 적는다(NightBreaker)
	for key: String in ["enemies", "waves", "ambushes", "deceits", "feigns"]:
		if layout.has(key) and not layout[key].is_empty() and not (by_lever and key == "enemies"):
			bad.append("어두운 방의 적은 night 에 적는다. %s 에 적은 적은 쓰러졌다가 다시 설 때 되돌아오지 않는다" % key)
	if by_lever:
		var at: Vector2 = plan.get("lure", Vector2.ZERO)
		var floor_at: Dictionary = _footing(layout, at)
		if str(layout.get("lights", "")) != "lever":
			bad.append("차단기로 어두워지는 방인데 lights 가 lever 가 아니다")
		if floor_at.is_empty() or absf(float(floor_at["top"]) - at.y) > 2.0:
			bad.append("경비가 살피러 올 자리(%d,%d)가 바닥이나 발판의 윗면이 아니다" % [int(at.x), int(at.y)])
	var acts: Array = plan.get("acts", [])
	if acts.is_empty():
		return bad + ["어두운 방에 만남이 없다"]
	for i in acts.size():
		var act: Dictionary = acts[i]
		var from: float = float(act["x"])
		var till: float = float((acts[i + 1] as Dictionary)["x"]) if i + 1 < acts.size() else INF
		var start: Vector2 = act["start"]
		if from >= till:
			bad.append("만남 %d(x%d)이 다음 만남(x%d)보다 뒤에 있다" % [i, int(from), int(till)])
		if start.x < from or start.x >= till:
			bad.append("만남 %d의 다시 서는 자리(x%d)가 그 만남의 밖이다" % [i, int(start.x)])
		var foot: Dictionary = _footing(layout, start)
		if foot.is_empty() or absf(float(foot["top"]) - start.y) > 2.0:
			bad.append("만남 %d의 다시 서는 자리(%d,%d)가 바닥이나 발판의 윗면이 아니다" % [i, int(start.x), int(start.y)])
		bad.append_array(_check_night_start(layout, plan, i, start))
	if plan.has("crew") and (plan["crew"] as Array).size() != acts.size():
		bad.append("증원의 수(crew)는 만남마다 하나씩 적는다")
	if int(plan.get("tough", NightRules.TOUGH)) < NightRules.TOUGH or int(plan.get("tough", NightRules.TOUGH)) > NIGHT_VEST:
		bad.append("방탄조끼(tough)는 %d에서 %d까지다" % [NightRules.TOUGH, NIGHT_VEST])
	var lamps: Array = plan.get("lamps", [])
	if lamps.size() > NIGHT_LAMPS:
		bad.append("등이 %d개다(상한 %d)" % [lamps.size(), NIGHT_LAMPS])
	for d in lamps + plan.get("guards", []) + MapData.night_jammers(plan):
		if int((d as Dictionary).get("act", 0)) >= acts.size():
			bad.append("없는 만남에 놓은 것(%s)" % str((d as Dictionary)["pos"]))
	for d in lamps:
		var at: Vector2 = (d as Dictionary)["pos"]
		var floor_y: float = float((d as Dictionary)["foot"])
		if not _surfaces(layout).any(func(s: Dictionary) -> bool: return at.x >= float(s["left"]) and at.x <= float(s["right"]) and absf(float(s["top"]) - floor_y) <= 2.0):
			bad.append("등(%d,%d)의 빛이 고일 바닥(y%d)이 없다" % [int(at.x), int(at.y), int(floor_y)])
	for g in plan.get("guards", []):
		var kind: String = str((g as Dictionary).get("kind", "patrol"))
		if kind != "patrol" and not NightBlasts.KINDS.has(kind):
			bad.append("어두운 방에 세울 수 없는 종류(%s)" % kind)
		bad.append_array(_check_spot(layout, _unit(kind, g)))
	for j in MapData.night_jammers(plan):
		bad.append_array(_check_spot(layout, _unit("jammer", j)))
	return bad + _check_night_rail(layout, plan, acts)

# 레일의 탐조등(NightRail). 등은 레일 위에서만 움직이고, 늦게 들어오는 경비는 데리고 올 등이 있어야 한다.
static func _check_night_rail(layout: Dictionary, plan: Dictionary, acts: Array) -> Array:
	var rail: Dictionary = layout.get("night_rail", {})
	var late: bool = plan.get("guards", []).any(func(g: Dictionary) -> bool: return bool(g.get("late", false)))
	if rail.is_empty():
		return ["늦게 들어오는 경비(late)를 데리고 올 탐조등(night_rail)이 없다"] if late else []
	var bad: Array = []
	for d in rail["lights"]:
		var one: Dictionary = d
		if float(one["from"]) < float(rail["from"]) or float(one["to"]) > float(rail["to"]) or float(one["from"]) >= float(one["to"]):
			bad.append("탐조등의 구간(%d~%d)이 레일(%d~%d)을 벗어난다" % [int(one["from"]), int(one["to"]), int(rail["from"]), int(rail["to"])])
		for i in acts.size():
			if absf((acts[i]["start"] as Vector2).x - float(one["from"])) < NightRail.HALF + 20.0:
				bad.append("만남 %d의 다시 서는 자리가 탐조등이 켜지는 자리(x%d)와 겹친다" % [i, int(one["from"])])
	var hunt: Dictionary = rail.get("hunt", {})
	if late and hunt.is_empty():
		bad.append("늦게 들어오는 경비(late)가 있는데 등 뒤에서 오는 빛(hunt)이 없다")
	for d in [hunt, rail.get("call", {})]:
		if not (d as Dictionary).is_empty() and int((d as Dictionary)["act"]) >= acts.size():
			bad.append("탐조등이 없는 만남(%d)을 가리킨다" % int((d as Dictionary)["act"]))
	return bad

# 쓰러졌다가 다시 선 자리가 등불 속이거나 남아 있는 경비의 눈앞이면, 서자마자 또 들킨다.
static func _check_night_start(layout: Dictionary, plan: Dictionary, i: int, start: Vector2) -> Array:
	# 등 뒤에 살려 두고 온 경비는 요원이 온 쪽(왼쪽)을 보고 선다(StageNight._post).
	var bad: Array = []
	for d in plan.get("lamps", []):
		if absf(start.x - ((d as Dictionary)["pos"] as Vector2).x) < float((d as Dictionary)["reach"]) and absf(start.y - float((d as Dictionary)["foot"])) < 8.0:
			bad.append("만남 %d의 다시 서는 자리(x%d)가 등불 속이다" % [i, int(start.x)])
	for g in plan.get("guards", []):
		var guard: Dictionary = g
		if bool(guard.get("forged", false)) or bool(guard.get("late", false)) or str(guard.get("kind", "")) == "bomber":
			continue                     # 거짓 윤곽과 소리만 듣는 자폭병은 아무도 보지 못하고, 늦게 들어오는 경비는 처음에는 없다
		var at: Vector2 = guard["pos"]
		var passed: bool = int(guard.get("act", 0)) < i and at.x < start.x
		var span: float = 0.0 if passed or bool(guard.get("post", false)) else float(guard.get("range", 90.0))
		var ways: Array = [-1] if passed else [int(guard["face"])] if bool(guard.get("post", false)) and int(guard.get("face", 0)) != 0 else [-1, 1]
		var chest: Vector2 = start + Vector2(0.0, EnemySenses.TARGET_CHEST_Y)
		var x: float = at.x - span
		var seen: bool = false
		while x <= at.x + span and not seen:
			var eye := Vector2(x, at.y + EnemySenses.EYE_Y)
			for way: int in ways:
				seen = seen or (LightsOut.in_fan(eye, way, chest, NIGHT_SEEN) and _in_sight(layout, eye, chest))
			x += 20.0
		if seen:
			bad.append("만남 %d의 다시 서는 자리(x%d)를 경비(%d,%d)가 본다" % [i, int(start.x), int(at.x), int(at.y)])
	return bad

# 두 자리 사이를 발판이나 잔해가 가리지 않는가.
static func _in_sight(layout: Dictionary, a: Vector2, b: Vector2) -> bool:
	for s in _surfaces(layout):
		if s["what"] == "지면":
			continue
		var box := Rect2(float(s["left"]), float(s["top"]), float(s["right"]) - float(s["left"]), float(s["bottom"]) - float(s["top"]))
		for k in range(1, 40):
			if box.has_point(a.lerp(b, float(k) / 40.0)):
				return false
	return true
