class_name CutArc
extends Node2D

# 전기가 흐르는 바닥 한 구역. 두 전극 사이의 바닥을 딛고 선 것만 맞고, 발이 떠 있으면 맞지 않는다.
# 언제 흐르고 누가 다치는지는 CutSpark 이 정한다. 여기에는 구역의 자리와 박자와 그림만 있다.
#
#   옛 VEIL 의 전기는 주황이다. 바닥이 달아오르며 잔불꽃이 튀고(WARM), 그다음에 바닥을 덮는다(FLOW).
#   VEIL 의 전기는 하늘빛이다. 바닥에 얇게 깔려 있다가 요원이 밟으면 발을 따라오기만 하고, 적에게는 위로 튄다.
#
# 구역에 쇠 받침(legs)을 물리면 VEIL 의 전기는 받침을 타고 발판까지 올라간다. 발판에 선 적도 함께 맞는다.

enum { NONE, OLD, VEIL }

const WARM: float = 0.7
const FLOW: float = 0.9
const SNAP: float = 0.5                  # VEIL 의 전기가 적에게 튀는 동안
const CLIMB: float = 0.3                 # 받침을 타고 발판까지 오르는 시간
const LEVEL: float = 10.0                # 발이 그 면에서 이만큼 안에 있어야 딛고 선 것이다
const TIP: float = ElectricArc.TIP_Y
const HOT := Color(1.0, 0.62, 0.22)
const HOT_CORE := Color(1.0, 0.80, 0.52)
const PAGE: String = "hazard"            # 전극과 바닥 전선의 구운 그림이 든 판

var half: float = 100.0
var who: int = OLD                       # 누가 쥐고 있는가
var side: float = -1.0                   # 전기가 들어오는 쪽. 배전함에 가까운 전극이다
var tint: Color = CutCable.CYAN          # VEIL 이 흘리는 빛. 합선이면 하얗다
var agent: Player = null                 # 발을 따라오는 빛을 그릴 요원. 딛고 있지 않으면 비운다
var bit: Array = []                      # 이번에 흐르는 동안 이미 맞은 것들의 번호
var legs: Array[Vector4] = []            # 받침 [x, 발판의 윗면, 발판의 왼쪽 끝, 오른쪽 끝]. 모두 방의 좌표다
var _ups: PackedFloat32Array = PackedFloat32Array()      # 받침마다 전기가 오른 정도(0~1)
var _beat: float = 100.0                 # 부른 뒤 흐른 시간
var _snap: float = 100.0                 # VEIL 이 흘린 뒤 흐른 시간
var _more: float = 0.0                   # 그때 전극 밖으로 번진 거리
var _prey: PackedVector2Array = PackedVector2Array()      # 그때 맞은 적의 발(구역에서 잰 자리)
var _took: float = 100.0                 # 이어받은 뒤 흐른 시간
var _t: float = 0.0

# 이미 전극이 서 있는 구역. 방 자료의 "arc_zones" 에 적힌 것이다. 제 박자로 튀던 것을 멎게 하고 그 자리를 맡는다.
static func over(host: Node, arc: ElectricArc) -> CutArc:
	arc.cut()
	return _at(host, arc.position, arc.half)

# 아무것도 없는 바닥에 전극부터 세운다. 방을 다시 굽지 않고 어디에나 놓는다.
static func bare(host: Node, at: Vector2, w: float) -> CutArc:
	var z: CutArc = _at(host, at, w * 0.5)
	if BakedDevice.here(PAGE):
		DeviceBaked.arc(z, z.half, -2)
	else:
		var posts := ElectricArc.new()
		host.add_child(posts)
		posts.setup(at.x - z.half, at.x + z.half, at.y)
		posts.cut()
	return z

static func _at(host: Node, at: Vector2, h: float) -> CutArc:
	var z := CutArc.new()
	z.add_to_group("cut_arc")            # VEIL 의 말이 가리킬 때 찾는 이름(StageSubtitles.KINDS)
	z.position = at
	z.half = h
	z.z_index = 1
	z.material = Fx.material()
	host.add_child(z)
	return z

# 이 구역에서 발판으로 올라가는 쇠 받침 하나. x 는 받침의 자리이고 deck 은 발판의 자료다.
func leg(x: float, deck: Dictionary) -> void:
	var c: Vector2 = deck["pos"]
	var w: float = float(deck.get("w", 220.0)) * 0.5
	legs.append(Vector4(x, c.y - 12.0, c.x - w, c.x + w))
	_ups.append(0.0)
	var foot: float = x - position.x
	var post: float = half * signf(foot)
	if BakedDevice.here(PAGE):
		BakedDevice.new().strip("arc_cable", Vector2(minf(post, foot), 0.0), absf(foot - post), 0.0).commit(self, -2, "Lead")
	if BakedDevice.here(CutBox.PAGE):
		CutPole.post(BakedDevice.new(), -2.0, c.y + 12.0 - position.y, foot).commit(self, -2, "Leg")

# ─── 시키는 일 ───

# 옛 VEIL 이 부른다. 잔불꽃이 튀고 나서 흐른다.
func warm() -> void:
	_beat = 0.0
	bit.clear()

func hush() -> void:
	_beat = 100.0

func own(by: int) -> void:
	who = by
	hush()
	if by == VEIL:
		_took = 0.0
	else:
		_ups.fill(0.0)

# VEIL 이 한 번 흘린다. feet 은 맞는 적의 발이 있는 자리들이고 more 는 전극 밖으로 번지는 거리다.
func snap(feet: PackedVector2Array, more: float) -> void:
	_snap = 0.0
	_more = more
	_prey = feet

func warming() -> bool:
	return who == OLD and _beat < WARM

func live() -> bool:
	return who == OLD and _beat >= WARM and _beat < WARM + FLOW

# 이 구역의 바닥을 딛고 섰는가. more 는 전극 밖으로 더 재는 거리다.
func stands(body: CharacterBody2D, more: float = 0.0) -> bool:
	var to: Vector2 = body.global_position - global_position
	return body.is_on_floor() and absf(to.y) <= LEVEL and absf(to.x) <= half + more

# 전기가 오른 발판에 섰는가.
func perched(body: CharacterBody2D) -> bool:
	for i in legs.size():
		if _ups[i] >= 1.0 and on_deck(i, body):
			return true
	return false

func on_deck(i: int, body: CharacterBody2D) -> bool:
	var at: Vector2 = body.global_position
	return body.is_on_floor() and absf(at.y - legs[i].y) <= LEVEL and at.x >= legs[i].z and at.x <= legs[i].w

# i 번째 받침을 타고 전기가 오른다. 이번에 발판에 닿았으면 참이다.
func climb(i: int, delta: float) -> bool:
	if _ups[i] >= 1.0:
		return false
	_ups[i] = minf(_ups[i] + delta / CLIMB, 1.0)
	return _ups[i] >= 1.0

func _physics_process(delta: float) -> void:
	_beat += delta
	_snap += delta
	_took += delta

func _process(delta: float) -> void:
	_t += delta
	if absf(global_position.x - Depth.eye(self).x) < 1000.0 + half:
		queue_redraw()

# ─── 그림 ───
# 밝기는 완만하게만 바뀌고, 빠르게 바뀌는 것은 꺾인 모양뿐이다(광과민).

func _draw() -> void:
	match who:
		OLD:
			if warming():
				_draw_warm(_beat / WARM)
			elif live():
				_draw_flow((_beat - WARM) / FLOW)
			else:
				_tips(CutCable.VIOLET, 0.34, 13.0)
		VEIL:
			_draw_ours()

# 두 전극의 머리에 맺힌 빛
func _tips(c: Color, k: float, r: float) -> void:
	for s: float in [-half, half]:
		Fx.shape(self, FxRecipes.K_GLOW, Vector2(s, TIP), Vector2(r, r), Color(c.r, c.g, c.b, k))
		Fx.shape(self, FxRecipes.K_CORE, Vector2(s, TIP), Vector2(r, r) * 0.24, Color(c.r, c.g, c.b, minf(k * 1.6, 1.0)))

# 바닥을 따라 a 에서 b 까지 기는 전기 한 줄. 요원의 무릎보다 낮다. 넘어 뛸 수 있는 높이로 보여야 한다.
func _creep(a: float, b: float, y: float, sway: float, c: Color, k: float, form: int) -> void:
	var n: int = maxi(1, roundi((b - a) / 96.0))
	var one: float = (b - a) / float(n)
	for i in n:
		Fx.bolt(self, Vector2(a + one * float(i), y), Vector2(a + one * float(i + 1), y), sway, Color(c.r, c.g, c.b, k), form + i * 7)

# 양 끝이 rim 만큼 여려지는 줄
func _fade_line(lo: float, hi: float, y: float, c: Color, w: float, rim: float) -> void:
	var none := Color(c.r, c.g, c.b, 0.0)
	draw_polyline_colors(PackedVector2Array([Vector2(lo, y), Vector2(lo + rim, y), Vector2(hi - rim, y), Vector2(hi, y)]), PackedColorArray([none, c, c, none]), w)

func _draw_warm(k: float) -> void:
	var on: float = smoothstep(0.0, 0.5, k)                      # 가까운 전극에서 먼 전극까지 번진다
	var a: float = half * side
	var b: float = lerpf(a, -a, on)
	var lo: float = minf(a, b)
	var hi: float = maxf(a, b)
	Fx.shape(self, FxRecipes.K_GLOW, Vector2((lo + hi) * 0.5, -3.0), Vector2((hi - lo) * 0.55 + 8.0, 15.0), Color(HOT.r, HOT.g, HOT.b, 0.25 + 0.45 * k))
	draw_line(Vector2(lo, -2.0), Vector2(hi, -2.0), Color(HOT.r, HOT.g, HOT.b, 0.30 + 0.60 * k), 2.0)
	_tips(HOT, 0.40 + 0.40 * k, 15.0 + 9.0 * k)
	var step: int = int(_t * 9.0)
	for i in 4 + int(k * 6.0):                                   # 잔불꽃. 자리마다 짧게 꺾인 불꽃이 튀었다가 다른 자리로 옮겨 간다
		var at: float = fposmod(float(i) * 0.618 + float(step) * 0.37, 1.0)
		var x: float = lerpf(-half, half, at)
		if x < lo or x > hi:
			continue
		var lean: float = 7.0 - 14.0 * fposmod(at * 7.0, 1.0)
		var tall: float = 8.0 + 12.0 * k * fposmod(at * 11.0, 1.0)
		draw_polyline(PackedVector2Array([Vector2(x, -1.0), Vector2(x + lean, -tall * 0.45), Vector2(x + lean * 0.2, -tall * 0.6), Vector2(x + lean * 1.3, -tall)]), Color(HOT_CORE.r, HOT_CORE.g, HOT_CORE.b, 0.95), 1.6, true)
		Fx.shape(self, FxRecipes.K_GLOW, Vector2(x, -tall * 0.4), Vector2(9.0, tall * 0.8), Color(HOT.r, HOT.g, HOT.b, 0.75))

func _draw_flow(k: float) -> void:
	var on: float = smoothstep(0.0, 0.05, k) * (1.0 - 0.80 * smoothstep(0.92, 1.0, k))
	var step: int = int(_t * 10.0)
	Fx.shape(self, FxRecipes.K_GLOW, Vector2(0.0, -5.0), Vector2(half * 1.06, 24.0), Color(HOT.r, HOT.g, HOT.b, 0.85 * on))
	draw_line(Vector2(-half, -1.5), Vector2(half, -1.5), Color(HOT_CORE.r, HOT_CORE.g, HOT_CORE.b, 0.90 * on), 3.0)
	_creep(-half, half, -6.0, 13.0, HOT_CORE, on, step)
	_creep(-half + 30.0, half - 30.0, -9.0, 16.0, HOT, 0.85 * on, int(_t * 7.0) + 29)
	_tips(HOT, 0.90 * on, 30.0)
	for s: float in [-1.0, 1.0]:
		Fx.bolt(self, Vector2(half * s, TIP), Vector2((half - 20.0) * s, -3.0), 8.0, Color(HOT_CORE.r, HOT_CORE.g, HOT_CORE.b, on), step + (3 if s > 0.0 else 0))

func _draw_ours() -> void:
	var c: Color = tint
	var hot: float = 1.0 - smoothstep(SNAP * 0.55, SNAP, _snap)
	var come: float = smoothstep(0.0, 0.18, _took)               # 이어받는 순간 가까운 전극에서 번진다
	var a: float = half * side
	var b: float = lerpf(a, -a, come)
	var lo: float = minf(a, b) - _more * hot
	var hi: float = maxf(a, b) + _more * hot
	var step: int = int(_t * 10.0)
	Fx.shape(self, FxRecipes.K_GLOW, Vector2((lo + hi) * 0.5, -2.0), Vector2((hi - lo) * 0.54, 8.0 + 16.0 * hot), Color(c.r, c.g, c.b, 0.26 + 0.50 * hot))
	_fade_line(lo, hi, -1.5, Color(c.r, c.g, c.b, 0.42 + 0.50 * hot), 2.0 + hot, 40.0 * hot + 1.0)
	_tips(c, 0.45 + 0.45 * hot, 15.0 + 13.0 * hot)
	for i in legs.size():
		_draw_leg(legs[i], _ups[i], hot)
	if hot > 0.0:
		_creep(lo, hi, -4.0, 9.0, c, hot, step)
		for i in _prey.size():
			_strike(_prey[i], hot, step + i * 17)
	if agent != null:                                            # 발밑에서 얇게 튄다
		var x: float = clampf(agent.global_position.x - global_position.x, -half, half)
		Fx.shape(self, FxRecipes.K_GLOW, Vector2(x, -2.0), Vector2(46.0, 11.0), Color(c.r, c.g, c.b, 0.55))
		for s: float in [-1.0, 1.0]:
			var to: float = clampf(x + s * (30.0 + 10.0 * sin(float(step) * 1.9 + s)), -half, half)
			if absf(to - x) > 6.0:
				Fx.bolt(self, Vector2(x + s * 3.0, -2.0), Vector2(to, -2.0), 4.5, Color(c.r, c.g, c.b, 0.90), int(_t * 7.0) + (5 if s > 0.0 else 0))

# 적의 발에서 머리까지 타고 오르는 전기 세 가닥
func _strike(foot: Vector2, k: float, form: int) -> void:
	var c: Color = tint
	Fx.shape(self, FxRecipes.K_GLOW, foot + Vector2(0.0, -30.0), Vector2(44.0, 58.0), Color(c.r, c.g, c.b, 0.55 * k))
	Fx.bolt(self, foot + Vector2(-30.0, 0.0), foot + Vector2(-3.0, -38.0), 9.0, Color(c.r, c.g, c.b, k), form)
	Fx.bolt(self, foot + Vector2(28.0, 0.0), foot + Vector2(4.0, -50.0), 9.0, Color(c.r, c.g, c.b, k), form + 5)
	Fx.bolt(self, foot, foot + Vector2(0.0, -76.0), 13.0, Color(1.0, 1.0, 1.0, 0.85 * k), form + 9)

# 전극에서 받침의 밑동까지, 받침을 타고 발판의 끝에서 끝까지. 빛이 오른 데까지가 전기가 닿는 데다.
func _draw_leg(l: Vector4, up: float, hot: float) -> void:
	var c: Color = tint
	var x: float = l.x - global_position.x
	var top: float = l.y - global_position.y
	var post: float = half * signf(x)
	var k: float = 0.34 + 0.60 * hot
	var head: float = lerpf(0.0, top, up)
	draw_line(Vector2(post, -2.0), Vector2(x, -2.0), Color(c.r, c.g, c.b, k), 2.0)
	if up <= 0.0:
		return
	draw_line(Vector2(x, 0.0), Vector2(x, head), Color(c.r, c.g, c.b, k), 2.5)
	Fx.shape(self, FxRecipes.K_GLOW, Vector2(x, head * 0.5), Vector2(15.0, absf(head) * 0.56), Color(c.r, c.g, c.b, 0.22 + 0.40 * hot))
	if up < 1.0 or hot > 0.0:
		var n: int = maxi(1, roundi(absf(head) / 70.0))
		for i in n:
			Fx.bolt(self, Vector2(x, head * float(i) / float(n)), Vector2(x, head * float(i + 1) / float(n)), 10.0, Color(c.r, c.g, c.b, maxf(hot, 0.7)), int(_t * 9.0) + i * 5 + 40)
	if up < 1.0:
		Fx.shape(self, FxRecipes.K_GLOW, Vector2(x, head), Vector2(30.0, 30.0), Color(c.r, c.g, c.b, 0.9))
		return
	var lo: float = l.z - global_position.x
	var hi: float = l.w - global_position.x
	draw_line(Vector2(lo, top - 1.0), Vector2(hi, top - 1.0), Color(c.r, c.g, c.b, k), 2.0)
	Fx.shape(self, FxRecipes.K_GLOW, Vector2((lo + hi) * 0.5, top - 2.0), Vector2((hi - lo) * 0.54, 8.0 + 12.0 * hot), Color(c.r, c.g, c.b, 0.22 + 0.45 * hot))
	if hot > 0.0:
		_creep(lo, hi, top - 4.0, 8.0, c, hot, int(_t * 10.0) + 60)
