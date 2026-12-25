extends RefCounted

# 최종 보스전 시험판의 봇이 피하는 법(tools/FinalPlay.gd 가 쓴다).
# 지금 보이는 위험을 AHEAD 초 앞까지 그려 보고, 하려던 대로 움직이면 맞는지 본다. 맞으면 걷기, 뛰기, 대시, 내려가기를 섞어 맞지 않는 움직임을 고른다.
# 위험은 화면에 드러난 다음 react 초가 지나야 안다. 사람의 반응이 늦은 만큼이다. 뛰는 때도 sway 초쯤 어긋난다.
# react 를 0 으로 두면 피할 길이 아예 없는 겹침만 맞는다. 규칙이 공정한지를 그것으로 잰다.

const STEP: float = 1.0 / 30.0
const AHEAD: float = 1.3                 # 두 번 뛰어 내려앉기까지보다 길어야 한다
const HALF: float = 14.0                 # 요원 몸의 반 너비와 키
const TALL: float = 56.0
const WAITS: Array[float] = [0.0, 0.1, 0.2, 0.3, 0.45, 0.6]

# 위험 하나. hits 는 (지금부터의 시간, 요원의 네모, 딛고 선 높이) 를 받아 맞는지 답한다. 공중이면 높이는 0 이다.
class Threat:
	var key: String = ""
	var label: String = ""
	var hits: Callable

var s: FinalStage = null
var p: Player = null
var react: float = 0.26
var sway: float = 0.035
var rng: RandomNumberGenerator = null
var plan: Dictionary = {}                # 고른 움직임 {dir, hold, verb, wait, t}
var stuck: int = 0                       # 피할 길을 찾지 못한 횟수
var _born: Dictionary = {}               # 위험의 이름 → 처음 본 때
var _late: Dictionary = {}               # 위험의 이름 → 알아차리는 데 걸리는 시간
var _solids: Array[Rect2] = []
var _until: Array[float] = []            # 그 단단한 것이 사라지기까지의 시간. 짚은 손은 곧 올라간다
var _pads: Array[Rect2] = []

func bind(stage: FinalStage, player: Player) -> void:
	if s != stage:
		s = stage
		p = player
		plan = {}
		_born.clear()
		_late.clear()

# ─── 보이는 위험 ───

func _add(out: Array[Threat], now: float, key: String, label: String, hits: Callable) -> void:
	if not _born.has(key):
		_born[key] = now
		_late[key] = maxf(0.0, react + rng.randfn(0.0, react * 0.18))
	if now - float(_born[key]) < float(_late[key]):
		return
	var one := Threat.new()
	one.key = key
	one.label = label
	one.hits = hits
	out.append(one)

func look(now: float) -> Array[Threat]:
	var out: Array[Threat] = []
	for h in s.boss.hands:
		_look_hand(out, now, h)
	_look_head(out, now)
	_look_works(out, now)
	if is_instance_valid(s.bare):
		_look_bare(out, now, s.bare)
	for n in s.host.get_tree().get_nodes_in_group("enemy_bullet"):
		var b := n as EnemyBullet
		if b == null or b.is_queued_for_deletion():
			continue
		var at: Vector2 = b.global_position
		var v: Vector2 = b.velocity
		var far: float = _reach(at, v.normalized(), v.length() * AHEAD)
		_add(out, now, "b%d" % b.get_instance_id(), "총알", func(t: float, r: Rect2, _st: float) -> bool:
			return v.length() * t <= far and r.grow(5.0).has_point(at + v * t))
	for k: String in _born.keys():           # 오래된 것은 잊는다
		if now - float(_born[k]) > 8.0:
			_born.erase(k)
			_late.erase(k)
	return out

# 총알이 발판이나 벽에 막히기까지의 거리.
func _reach(from: Vector2, dir: Vector2, most: float) -> float:
	var q := PhysicsRayQueryParameters2D.create(from, from + dir * most, 1)
	var hit: Dictionary = s.host.get_world_2d().direct_space_state.intersect_ray(q)
	return most if hit.is_empty() else from.distance_to(hit["position"])

func _look_hand(out: Array[Threat], now: float, h: FinalHand) -> void:
	var id: String = "%d_%d" % [h.way, h.order]
	var far: float = 0.0 if h._there else maxf(h._seat.distance_to(h.goal) / FinalHand.HAUL, h.back / 330.0)      # 예고를 시작할 자리까지 더 올 시간
	match h.act:
		FinalHand.Act.LOCK:
			var tb: float = FinalHand.lock_t() - FinalHand.FALL_T - h.t
			var from := Vector2(h.spot.x, h._from.y - 24.0)
			var to: float = h.spot.y
			_add(out, now, "slam" + id, "내려치기", func(t: float, r: Rect2, _st: float) -> bool:
				if t < tb or t > tb + FinalHand.FALL_T + STEP:
					return false
				var u: float = clampf((t - tb) / FinalHand.FALL_T, 0.0, 1.0)
				return r.intersects(Rect2(from.x - FinalHand.WIDE * 0.5, lerpf(from.y, to, u * u) - FinalHand.TALL, FinalHand.WIDE, FinalHand.TALL)))
		FinalHand.Act.WIND, FinalHand.Act.SWEEP:
			var tb: float = FinalHand.WIND_T - h.t + maxf(far - maxf(FinalHand.WIND_T * 0.62 - h.t, 0.0), 0.0) if h.act == FinalHand.Act.WIND else 0.0
			var x0: float = h.global_position.x if h.act == FinalHand.Act.SWEEP else ((52.0 if h.run > 0 else 1228.0) - 26.0 * float(h.run))
			var v: float = FinalHand.RUN * float(h.run)
			_add(out, now, "sweep" + id, "쓸기", func(t: float, r: Rect2, _st: float) -> bool:
				return t >= tb and r.intersects(Rect2(x0 + v * (t - tb) - FinalHand.WIDE * 0.5 + 8.0, FinalStage.FLOOR - FinalHand.SWEEP_TALL + 14.0, FinalHand.WIDE - 16.0, FinalHand.SWEEP_TALL - 14.0)))
		FinalHand.Act.SPAN:
			if h.leads:
				var a: float = FinalHand.SETTLE_T + FinalHand.DIM_T - h.t + maxf(far - maxf(FinalHand.SETTLE_T - h.t, 0.0), 0.0)
				_line(out, now, "span" + id, [h.line], a, a + FinalHand.BURN_T)

func _line(out: Array[Threat], now: float, key: String, lines: Array[Vector3], a: float, b: float) -> void:
	var all: Array[Vector3] = lines.duplicate()
	_add(out, now, key, "실", func(t: float, r: Rect2, _st: float) -> bool:
		if t < a - 0.02 or t > b + 0.03:
			return false
		for l in all:
			if l.z > r.position.y + 2.0 and l.z < r.end.y and r.end.x > l.x and r.position.x < l.y:
				return true
		return false)

func _look_head(out: Array[Threat], now: float) -> void:
	var h: FinalHead = s.boss.head
	if not (h.act in [FinalHead.Act.SHAKE, FinalHead.Act.FALL]):
		return
	var land: float = FinalHead.FALL_T - h.t if h.act == FinalHead.Act.FALL else FinalHead.SHAKE_T - h.t + FinalHead.FALL_T
	var box := Rect2(FinalHead.LIE - Vector2(FinalHead.R - 6.0, 96.0), Vector2(FinalHead.R * 2.0 - 12.0, 190.0))
	_add(out, now, "head%d" % int(s.clock() - h.t), "머리", func(t: float, r: Rect2, _st: float) -> bool:
		return t > land - FinalHead.FALL_T * 0.5 and t < land + 0.05 and r.intersects(box))

func _look_works(out: Array[Threat], now: float) -> void:
	var w: FinalSteam = s.steam
	if w.st in [FinalWork.S.PULSE, FinalWork.S.ACT]:
		var t0: float = w.lead - w.t if w.st == FinalWork.S.PULSE else -w.t
		if w.st == FinalWork.S.ACT or w.t > 0.45:
			_vents(out, now, "steam0%d" % w._first, w, w._beat(0), t0, t0 + FinalSteam.BLOW + 0.1)
		if w.st == FinalWork.S.ACT and w.t > FinalSteam.BLOW - 0.15:
			var t1: float = t0 + FinalSteam.BLOW + FinalSteam.GAP
			_vents(out, now, "steam1%d" % w._first, w, w._beat(1), t1, t1 + FinalSteam.BLOW + 0.1)
	var tr: FinalTrain = s.train
	if tr.running or (tr.st == FinalWork.S.PULSE and tr.t > 0.5):
		var t0: float = 0.0 if tr.running else maxf(0.0, tr.lead - tr.t)      # 선로가 비기를 기다리는 열차는 언제든 들어온다
		var way: float = tr.way if tr.running else float(tr.side)
		var front: float = tr.front if tr.running else (-FinalTrain.OUT if way > 0.0 else 1280.0 + FinalTrain.OUT)
		_add(out, now, "train%d" % int(way), "열차", func(t: float, r: Rect2, _st: float) -> bool:
			if t < t0:
				return false
			var f: float = front + FinalTrain.RUN * way * (t - t0)
			var x: float = minf(f, f - FinalTrain.LONG * way)
			return r.intersects(Rect2(x - 4.0, FinalStage.FLOOR - FinalTrain.TALL, FinalTrain.LONG + 8.0, FinalTrain.TALL)))
	var sp: FinalSpark = s.spark
	if (sp.st == FinalWork.S.PULSE and sp.t > FinalWork.FLOW) or sp.st == FinalWork.S.ACT:
		var a: float = sp.lead - sp.t if sp.st == FinalWork.S.PULSE else 0.0
		var b: float = a + sp.span if sp.st == FinalWork.S.PULSE else sp.span - sp.t
		_add(out, now, "spark", "방전", func(t: float, _r: Rect2, stand: float) -> bool:
			return stand >= FinalStage.LOW - 2.0 and t > a and t < b + 0.06)
	_look_gun(out, now, s.gun)
	_look_weight(out, now, s.weight)

func _vents(out: Array[Threat], now: float, key: String, w: FinalSteam, which: Array, a: float, b: float) -> void:
	var cols: Array[Rect2] = []
	for i: int in which:
		cols.append(w.column(i))
	_add(out, now, key, "증기", func(t: float, r: Rect2, _st: float) -> bool:
		if t < a or t > b:
			return false
		for c in cols:
			if r.intersects(c):
				return true
		return false)

func _look_gun(out: Array[Threat], now: float, g: FinalGun) -> void:
	if g.st != FinalWork.S.ACT:
		return
	var one: float = FinalGun.AIM + float(FinalGun.SHOTS) * FinalGun.EVERY
	var n: int = int(g.t / one)
	var u: float = g.t - float(n) * one
	if u < FinalGun.AIM - FinalGun.LOCK:
		return
	var b: Array[Vector2] = g.barrel(g._i())
	var far: float = _reach(b[0], b[1], 1500.0)
	var left: Array[float] = []
	for i in FinalGun.SHOTS:
		var tb: float = FinalGun.AIM + float(i) * FinalGun.EVERY - u
		if tb > -0.001:
			left.append(tb)
	_add(out, now, "gun%d" % n, "포탑", func(t: float, r: Rect2, _st: float) -> bool:
		for tb in left:
			var d: float = (t - tb) * FinalGun.FAST
			if d >= 0.0 and d <= far and r.grow(6.0).has_point(b[0] + b[1] * d):
				return true
		return false)

func _look_weight(out: Array[Threat], now: float, w: FinalWeight) -> void:
	for i in w.waves.size():
		var v: Vector3 = w.waves[i]
		_add(out, now, "wave%d%d" % [int(v.y), int(s.clock())], "충격", _wave(v.x, v.y, 0.0, v.z))
	if w.st == FinalWork.S.PULSE and w.t > FinalWeight.LIFT or (w.st == FinalWork.S.ACT and not w._down):
		var tb: float = (w.lead - w.t if w.st == FinalWork.S.PULSE else -w.t) + FinalWeight.HOLD
		var x: float = FinalWeight.XS[w._i()]
		_add(out, now, "drop", "추", func(t: float, r: Rect2, _st: float) -> bool:
			if t < tb or t > tb + FinalWeight.FALL + STEP:
				return false
			var u: float = clampf((t - tb) / FinalWeight.FALL, 0.0, 1.0)
			var top: float = lerpf(FinalWeight.HIGH_AT, FinalWeight.LOW_AT, u * u)
			return r.intersects(Rect2(x - FinalWeight.BODY.x * 0.5, top, FinalWeight.BODY.x, FinalWeight.BODY.y)))
		for way: float in [-1.0, 1.0]:
			_add(out, now, "drop%d" % int(way), "충격", _wave(x + way * FinalWeight.BODY.x * 0.5, way, tb + FinalWeight.FALL, FinalWeight.WAVE_FAR))

func _wave(x: float, way: float, after: float, far: float) -> Callable:
	return func(t: float, r: Rect2, _st: float) -> bool:
		var d: float = (t - after) * FinalWeight.WAVE
		return d >= 0.0 and d <= far and r.end.y > FinalStage.FLOOR - FinalWeight.WAVE_TALL and absf(r.get_center().x - (x + way * d)) < 28.0

func _look_bare(out: Array[Threat], now: float, b: FinalBare) -> void:
	if b.path.size() == 3 and b.fixed():
		var tb: float = b.mark_t() - b.t if b.act == FinalBare.Act.MARK else -b.t
		var span: float = b._span
		var pts: Array[Vector2] = b.path.duplicate()
		_add(out, now, "swoop%d" % int(b.path[1].x), "덮치기", func(t: float, r: Rect2, _st: float) -> bool:
			var u: float = (t - tb) / span
			if u < 0.0 or u > 1.0:
				return false
			var c: Vector2 = pts[0].lerp(pts[1], u).lerp(pts[1].lerp(pts[2], u), u)
			return Vector2(clampf(c.x, r.position.x, r.end.x), clampf(c.y, r.position.y, r.end.y)).distance_to(c) < FinalBare.R - 4.0)
	if b.act == FinalBare.Act.STRING and not b.lines.is_empty():
		_line(out, now, "two%d" % int(b.lines[0].z), b.lines, FinalHand.DIM_T - b.t, FinalHand.DIM_T - b.t + FinalHand.BURN_T)
	if b._shots > 0:
		var at: Vector2 = b.global_position
		var first: float = b._shot_t
		var n: int = b._shots
		var dirs: Array[Vector2] = []
		for i in n:
			dirs.append(at.direction_to(b.aim_of(n - i)))
		_add(out, now, "eye%d" % int(b._shot_at.x), "총알", func(t: float, r: Rect2, _st: float) -> bool:
			for i in n:
				var d: float = (t - first - 0.13 * float(i)) * FinalBare.SHOT + 40.0
				if d >= 40.0 and r.grow(6.0).has_point(at + dirs[i] * d):
					return true
			return false)

# ─── 앞을 그려 보기 ───

func _survey() -> void:
	_pads = s._pads.duplicate()
	if is_instance_valid(s.deck) and not s.deck.is_queued_for_deletion():
		_pads.append(Rect2(FinalDeck.AT.x, FinalDeck.AT.z, FinalDeck.AT.y - FinalDeck.AT.x, FinalStage.THICK))
	_solids.clear()
	_until.clear()
	if not s.weight.gone:
		for i in 2:
			_solids.append(Rect2(FinalWeight.XS[i] - FinalWeight.BODY.x * 0.5, s.weight.tops[i], FinalWeight.BODY.x, FinalWeight.BODY.y))
	for h in s.boss.hands:
		if h.collision_layer & 1 == 1:
			_solids.append(h.body())
			_until.resize(_solids.size())
			_until[-1] = h.stay - h.t if h.act == FinalHand.Act.PLANT else 0.0
	if s.boss.head.collision_layer & 1 == 1:
		_solids.append(s.boss.head.body())
	_solids.append(Rect2(-60.0, -400.0, 60.0 + FinalStage.WALL, FinalStage.LOW + 400.0))
	_solids.append(Rect2(1280.0 - FinalStage.WALL, -400.0, 60.0 + FinalStage.WALL, FinalStage.LOW + 400.0))
	_solids.append(Rect2(-60.0, FinalStage.LOW, 60.0, 200.0))
	_solids.append(Rect2(1280.0, FinalStage.LOW, 60.0, 200.0))
	_until.resize(_solids.size())

# 이 움직임으로 언제 처음 맞는가. 맞지 않으면 AHEAD 보다 크다. 끝난 자리를 z 에 가로, w 에 세로로 준다.
#   dir 걷는 쪽, hold 그쪽으로 걷는 시간, stop 멈출 x(없으면 INF), verb 뛰기나 대시나 내려가기, wait 그때까지의 시간
func run(all: Array[Threat], dir: int, hold: float, stop: float, verb: String, wait: float) -> Vector4:
	var at: Vector2 = p.global_position
	var vy: float = p.velocity.y
	var ground: bool = p.is_on_floor()
	var jumps: int = p.jumps_used
	var dash_t: float = maxf(p.dash_timer, 0.0)
	var dash_cd: float = p.dash_cd
	var safe: float = maxf(p.invuln, 0.0)
	var knock: float = maxf(p._knockback_t, 0.0)
	var face: int = p.facing
	var slow: float = 0.7 if p.fire_slow_t > 0.0 else 1.0
	var through: float = -1.0            # 내려가는 중인 발판의 윗면
	var used: bool = verb == ""
	var again: float = -1.0
	var t: float = 0.0
	while t < AHEAD:
		t += STEP
		var go: int = dir if t <= hold else 0
		if stop != INF and absf(at.x - stop) < 10.0:
			go = 0
		if go != 0:
			face = go
		if not used and t > wait:
			match verb:
				"jump", "high":
					if ground or jumps < 2:
						vy = Player.JUMP_VELOCITY if ground else minf(vy, Player.JUMP_VELOCITY * 0.92)
						jumps = 1 if ground else jumps + 1
						ground = false
						again = t + 0.30 if verb == "high" else -1.0
					used = true
				"dash":
					if dash_cd <= 0.0:
						dash_t = Player.DASH_DURATION
						dash_cd = Player.DASH_COOLDOWN
						safe = maxf(safe, 0.12)
					used = true
				"drop":
					if ground and at.y < FinalStage.FLOOR - 2.0:
						through = at.y
						at.y += 3.0
						vy = 80.0
						ground = false
					used = true
		if again > 0.0 and t >= again and jumps < 2:
			vy = minf(vy, Player.JUMP_VELOCITY * 0.92)
			jumps += 1
			again = -1.0
		var vx: float = float(go) * Player.SPEED * (slow if t < 0.2 else 1.0)
		if knock > 0.0:
			vx = p._knockback_v.x
			knock -= STEP
		elif dash_t > 0.0:
			vx = float(face) * Player.DASH_SPEED
			dash_t -= STEP
		dash_cd -= STEP
		if not ground:
			vy = minf(vy + Player.GRAVITY * STEP, Player.MAX_FALL_SPEED)
		var x: float = clampf(at.x + vx * STEP, 14.0, 1266.0)
		var hard: Array[Rect2] = []
		for i in _solids.size():
			if _until[i] <= 0.0 or t < _until[i]:
				hard.append(_solids[i])
		for r in hard:                    # 옆이 막혔다
			if at.y > r.position.y + 3.0 and at.y - TALL < r.end.y - 1.0 and x + HALF > r.position.x and x - HALF < r.end.x:
				if at.x + HALF <= r.position.x + 2.0:
					x = r.position.x - HALF
				elif at.x - HALF >= r.end.x - 2.0:
					x = r.end.x + HALF
		at.x = x
		if ground:
			if _floor(at, through, hard) > at.y + 4.0:        # 끝에서 걸어 나갔다
				ground = false
				jumps = maxi(jumps, 1)
				vy = 0.0
		else:
			var y: float = at.y + vy * STEP
			if vy >= 0.0:
				var f: float = _floor(Vector2(at.x, at.y - 2.0), through, hard)
				if y >= f:
					y = f
					vy = 0.0
					ground = true
					jumps = 0
					through = -1.0
			else:
				for r in hard:
					if at.x + HALF > r.position.x + 1.0 and at.x - HALF < r.end.x - 1.0 and at.y - TALL >= r.end.y - 2.0 and y - TALL < r.end.y:
						y = r.end.y + TALL
						vy = 0.0
			at.y = y
		safe -= STEP
		if safe > 0.0:
			continue
		var body := Rect2(at.x - HALF, at.y - TALL, HALF * 2.0, TALL)
		var stand: float = at.y if ground else 0.0
		for one in all:
			if one.hits.call(t, body, stand):
				return Vector4(t, 0.0, at.x, at.y)
	return Vector4(AHEAD + 1.0, 0.0, at.x, at.y)

# at 의 발밑에서 처음 만나는 바닥. through 는 방금 내려온 발판이라 세지 않는다.
func _floor(at: Vector2, through: float, hard: Array[Rect2]) -> float:
	var best: float = FinalStage.FLOOR
	for r in _pads:
		if r.position.y >= at.y and r.position.y != through and at.x + HALF > r.position.x and at.x - HALF < r.end.x:
			best = minf(best, r.position.y)
	for r in hard:
		if r.position.y >= at.y and at.x + HALF > r.position.x + 1.0 and at.x - HALF < r.end.x - 1.0:
			best = minf(best, r.position.y)
	return best

# 하려던 움직임(dir, verb, stop)을 받아 실제로 할 움직임을 준다. [걷는 쪽, 할 일, 피하는 중인가]
func choose(now: float, delta: float, dir: int, verb: String, stop: float) -> Array:
	_survey()
	var all: Array[Threat] = look(now)
	if all.is_empty():
		plan = {}
		return [dir, verb, false]
	if not plan.is_empty():
		plan["t"] = float(plan["t"]) + delta
		var e: float = plan["t"]
		var todo: String = plan["verb"]
		if e > maxf(float(plan["hold"]), float(plan["wait"]) + 0.12):
			plan = {}
		elif bool(plan["last"]) and bool(plan["air"]) and p.is_on_floor():      # 공중에서는 길이 없었어도 내려서면 내려가거나 다시 뛸 수 있다
			plan = {}
		else:
			var still: Vector4 = run(all, plan["dir"], float(plan["hold"]) - e, INF, todo, float(plan["wait"]) - e)
			if still.x > AHEAD or bool(plan["last"]):
				return _act(e)
	if run(all, dir, AHEAD, stop, verb, 0.0).x > AHEAD:
		plan = {}
		return [dir, verb, false]
	_pick(all, dir, stop)
	return _act(0.0)

func _act(e: float) -> Array:
	var d: int = plan["dir"] if e < float(plan["hold"]) else 0
	if str(plan["verb"]) != "" and e + 0.001 >= float(plan["wait"]):
		var v: String = plan["verb"]
		plan["verb"] = ""
		return [d, v, true]
	return [d, "", true]

func _pick(all: Array[Threat], want: int, stop: float) -> void:
	var best: float = -INF
	var best_t: float = 0.0
	var goal: float = stop if stop != INF else p.global_position.x + float(want) * 160.0
	for d: int in [0, 1, -1]:
		for hold: float in ([AHEAD] if d == 0 else [0.2, 0.45, AHEAD]):
			for verb: String in ["", "jump", "high", "dash", "drop"]:
				if verb == "dash" and (p.dash_cd > 0.3 or (d == 0 and p.facing != 0 and hold < AHEAD)):
					continue
				if verb == "drop" and (not p.is_on_floor() or p.global_position.y > FinalStage.FLOOR - 4.0):
					continue
				for w: float in (WAITS if verb != "" and verb != "drop" else [0.0]):
					var r: Vector4 = run(all, d, hold, INF, verb, w)
					var score: float = r.x * 1000.0 - absf(r.z - goal) * 0.5 - (30.0 if verb != "" else 0.0) - (25.0 if verb == "dash" else 0.0) - (0.0 if d == want else 12.0) - w * 10.0
					if score > best:
						best = score
						best_t = r.x
						var late: float = maxf(0.0, w + (rng.randfn(0.0, sway) if verb != "" else 0.0))
						plan = {"dir": d, "hold": hold, "verb": verb, "wait": late, "t": 0.0, "last": r.x <= AHEAD, "air": not p.is_on_floor()}
	if bool(plan["last"]):
		stuck += 1
		if react <= 0.0:
			var names: PackedStringArray = []
			for one in all:
				names.append(one.label)
			print("[FINAL] 피할 길 없음: %s  x=%d y=%d %s, 고른 것 %s %d, 그래도 %.2f초 뒤에 맞음" % [", ".join(names), int(p.global_position.x), int(p.global_position.y),
				"딛고 섬" if p.is_on_floor() else "공중(%d)" % int(p.velocity.y), str(plan["verb"]), int(plan["dir"]), best_t])
