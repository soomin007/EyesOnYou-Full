class_name CutLight
extends Node2D

# 케이블로 조종되는 탐조등. 옛 VEIL 이 쥐고 있는 동안에는 빛을 훑으며 요원을 찾는다(Searchlight 그대로). 배전함이 뜯기면 등이 꺼져
# 고개를 떨구고, VEIL 의 빛이 케이블을 타고 등까지 가면 하늘빛으로 켜져 저격수의 얼굴을 비춘다. 빛을 받은 저격수는 팔로 눈을 가리고 겨누지 못한다.
# 등 하나가 한 번에 한 명만 비춘다. 누구를 먼저 비추는지는 _rank 가 정한다. 요원이 자리를 옮기면 빛도 옮겨 간다.
#
# 등은 "searchlights" 가 이미 세워 두었다. 이 스크립트는 그 등에 배전함과 케이블을 달고, 이어받은 다음 등을 돌리는 일만 한다.

enum S { HUNT, LIMP, OURS }

const REACH: float = 1500.0              # 이보다 먼 얼굴에는 빛이 닿지 않는다
const FACE: float = 42.0                 # 선 사람의 얼굴 높이
const FACE_LOW: float = 30.0             # 엎드려 겨누는 저격수의 얼굴 높이
const WIDE: float = 46.0                 # 얼굴에 닿은 빛의 반 너비. 가까우면 넓게 퍼지고 멀면 가는 기둥이 된다
const TURN: float = 5.0                  # 고개를 돌리는 빠르기의 한도(라디안/초)
const AFTER: float = 1.6                 # 빛이 떠난 뒤에도 앞을 보지 못하는 시간
const KEEP: float = 90.0                 # 같은 급한 정도라면 이만큼은 더 가까워져야 빛을 옮긴다
const HOLD: float = 0.7                  # 한 번 비추면 이만큼은 머문다. 그사이에는 겨누기 시작한 저격수만 빛을 데려간다
const VOW: float = 2.6                   # 이어받고 이만큼은 저격수만 비춘다. VEIL 이 그렇게 말했다
const WATCH: float = 750.0               # 요원과 이보다 먼 저격수는 비추지 않는다. 저격수의 사거리(600)에 들기 조금 전부터다
const CLOSE: Vector2 = Vector2(560.0, 200.0)      # 요원과 이만큼 가까운 경비만 비춘다. 경비가 앞을 알아보는 거리(EnemySenses.SIGHT_AHEAD)이고, 위아래로는 한 층이다
const KINDS: Array[String] = ["sniper", "patrol", "shield"]      # 눈을 가리는 몸짓이 있는 적
const BRIGHT: float = 1.4                # 이어받은 빛의 세기. 켜진 순간에는 이보다 훨씬 밝다
const GLOW: Color = Color(0.72, 0.95, 1.0)      # 얼굴에 닿은 빛

var stage: CutStage = null
var box: CutBox = null
var cable: CutCable = null
var lamp: Searchlight = null
var ours: bool = false
var st: int = S.HUNT
var t: float = 0.0
var hum: float = 0.0                     # 이어받은 순간의 빛(0~1)
var foe: Enemy = null                    # 지금 비추는 이
var lit: bool = false                    # 그 얼굴에 빛이 닿아 있는가
var _on: float = 0.0                     # 그이를 비추기 시작한 뒤 지난 시간
var _rest: float = 0.0                   # 할 일이 없을 때 보는 쪽
var _grate: Array[RID] = []              # 빛이 지나가는 둥지의 바닥

# 본편의 방 자료 한 항목으로 세운다(항목의 뜻은 CutRoom 의 머리말). 보랏빛은 배전함에서 등으로 흐른다.
static func place(s: CutStage, one: Dictionary) -> CutLight:
	var g := CutLight.new()
	g.stage = s
	g.position = one["at"]
	for n in s.host.get_tree().get_nodes_in_group("searchlight"):
		if (n as Node2D).global_position.distance_to(g.position) < 8.0:
			g.lamp = n as Searchlight
	g._rest = lerpf(g.lamp.from_ang, g.lamp.to_ang, 0.5)
	g.process_physics_priority = -1          # 등보다 먼저 움직인다. 등이 빛의 닿는 데를 잰 다음에 고개를 돌리면, 발판에 닿은 빛의 끝이 한 틱 늦게 따라와 허공에 뜬다
	g.cable = CutCable.out(one)
	s.host.add_child(g.cable)
	g.box = CutBox.of(one["box"])
	s.host.add_child(g.box)
	if one.has("stand"):
		g.box.stand(one["stand"])
	g.box.cut.connect(g._on_cut)
	g.box.broken.connect(g._on_broken)
	s.host.add_child(g)
	return g

# ─── CutRoom 이 묻는 것 ───

# 등이 눈에 들어온 다음에 말을 꺼낸다. 배전함만 보이고 등은 화면 위에 있으면 무엇을 두고 하는 말인지 모른다. 위쪽 두 귀에는 화면의 표시가 떠 있다.
func cue() -> bool:
	var at: Vector2 = get_viewport().get_canvas_transform() * lamp.global_position
	return st == S.HUNT and get_viewport_rect().grow_individual(0.0, -112.0, 0.0, -34.0).has_point(at)

# 이 등으로 눈을 가릴 수 있는 저격수인가. 그런 저격수를 두고 VEIL 이 피해 가라고 따로 말하지 않는다.
func covers(e: Enemy) -> bool:
	return e.behavior.id == "sniper" and _fits(e) and _open_to(e)

# 저격수의 눈을 비추겠다고 한 말을 지킬 수 있는가. 닿는 저격수가 없거나 이미 멀리 지나왔으면 그 말을 하지 않는다.
func keeps_word() -> bool:
	var me: Vector2 = stage.agent().global_position
	return stage.foes().any(func(e: Enemy) -> bool: return covers(e) and _rank(e, e.global_position - me) >= 0)

# ─── 비출 얼굴 ───

func _fits(e: Enemy) -> bool:
	return KINDS.has(e.behavior.id) and not e.dead and not e.harmless

static func _face(e: Enemy) -> Vector2:
	return e.global_position - Vector2(0.0, FACE_LOW if e.behavior.id == "sniper" else FACE)

# 빛이 그 얼굴까지 가는가. 저격수의 둥지는 바닥이 쇠창살이라 빛이 지나간다. 다른 발판은 막는다.
func _open_to(e: Enemy) -> bool:
	var at: Vector2 = _face(e)
	if at.distance_to(lamp.global_position) > REACH:
		return false
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(lamp.global_position, at, 1, _grate)
	var hit: Dictionary = space.intersect_ray(q)
	if hit.is_empty():
		return true
	if not e.has_meta("avoid_only") or (hit["position"] as Vector2).distance_to(e.global_position) > 60.0:
		return false
	_grate.append(hit["rid"])
	q.exclude = _grate
	return space.intersect_ray(q).is_empty()

# 얼마나 급한가(작을수록 먼저). 겨누는 저격수, 요원과 싸우는 가까운 경비, 가만히 있는 저격수, 아직 모르는 경비의 차례다.
# 저격수는 빛이 떠난 뒤 몇 초가 지나야 다시 겨누고, 겨누기 시작하면 빛이 쏘기 전에 돌아온다. 그래서 등 하나가 저격수와 경비를 함께 붙들 수 있다.
func _rank(e: Enemy, off: Vector2) -> int:
	if e.behavior.id == "sniper":
		return -1 if off.length() > WATCH else (0 if e.behavior.is_telegraphing() else 2)
	if absf(off.x) > CLOSE.x or absf(off.y) > CLOSE.y:
		return -1
	return 1 if e.senses.engaged() and t > VOW else 3

func _pick() -> Enemy:
	var stay: bool = foe != null and _on < HOLD and _fits(foe) and _open_to(foe)
	var me: Vector2 = stage.agent().global_position
	var out: Enemy = foe if stay else null
	var best: float = INF
	for e in stage.foes():
		if not _fits(e) or _taken(e):
			continue
		var off: Vector2 = e.global_position - me
		var rank: int = _rank(e, off)
		var cost: float = float(rank) * 10000.0 + off.length() - (KEEP if e == foe else 0.0)
		if rank < 0 or (stay and rank > 0):
			continue
		if cost < best and _open_to(e):
			best = cost
			out = e
	return out

# 다른 등이 이미 비추고 있는가. 두 빛이 한 얼굴에 모이지 않는다.
func _taken(e: Enemy) -> bool:
	return get_tree().get_nodes_in_group("cut_light").any(func(n: Node) -> bool: return n != self and (n as CutLight).foe == e)

# ─── 매 틱 ───

func _physics_process(delta: float) -> void:
	t += delta
	hum = maxf(0.0, hum - delta * 0.9)
	match st:
		S.HUNT:
			cable.rush = move_toward(cable.rush, lamp.heat(), delta * 5.0)
		S.LIMP:
			lamp.power = maxf(0.0, lamp.power - delta * 7.0)
			lamp.lean = lerp_angle(lamp.lean, PI * 0.5 + sin(t * 12.0) * 0.28 * exp(-t * 3.5), 1.0 - exp(-9.0 * delta))
		S.OURS:
			_shine(delta)

func _shine(delta: float) -> void:
	if not is_instance_valid(foe):
		foe = null
	var was: Enemy = foe
	foe = _pick()
	_on += delta
	if foe != was:
		_on = 0.0
		if foe != null:
			SfxPlayer.play_at("turret_turn", lamp.global_position)
	var want: float = _rest + sin(t * 0.7) * 0.35
	var far: float = 700.0
	if foe != null:
		var to: Vector2 = _face(foe) - lamp.global_position
		want = to.angle()
		far = to.length()
	var soft: float = 1.0 - exp(-9.0 * delta)
	lamp.lean += clampf(angle_difference(lamp.lean, want) * soft, -TURN * delta, TURN * delta)
	lamp.spread = lerpf(lamp.spread, clampf(atan(WIDE / far), 0.04, 0.30), soft)
	lamp.length = lerpf(lamp.length, clampf(far * 1.9, 420.0, 2200.0), soft)
	lamp.power = move_toward(lamp.power, (BRIGHT if foe != null else 0.8) + 1.2 * hum, delta * 9.0)
	lit = foe != null and absf(angle_difference(lamp.lean, want)) < lamp.spread * 0.7
	if lit:
		foe.dazzle(AFTER, lamp.global_position.x)
	cable.rush = move_toward(cable.rush, 0.4 if foe != null else 0.0, delta * 2.0)

func _process(_delta: float) -> void:
	if lit and is_instance_valid(foe) and not foe.dead:
		var at: Vector2 = _face(foe)
		FxLight.hold(at + (lamp.global_position - at).limit_length(30.0), GLOW, 1.9 + 1.2 * hum, 340.0, 6.0)

func _go(to: int) -> void:
	st = to
	t = 0.0

# ─── 끊고 잇기 ───

# 배전함이 뜯겼다. 등이 꺼지고, VEIL 의 빛이 빠진 케이블 끝으로 들어가 등까지 간다.
func _drop() -> void:
	lamp.lean = lamp._current_angle()
	lamp.held = true
	_go(S.LIMP)

# 배전함이 부서졌다. 등은 꺼진 채로 멎는다.
func _on_broken() -> void:
	_drop()
	lamp.remove_from_group("searchlight")
	stage.on_cut(box, cable)
	stage.on_broken(self)

func _on_cut() -> void:
	_drop()
	if await stage.refill(box, cable):
		wake()
		stage.on_taken(self)

func wake() -> void:
	ours = true
	add_to_group("cut_light")
	hum = 1.0
	lamp.thru = _grate
	lamp.tint = CutCable.CYAN
	lamp.power = 1.0
	lamp.remove_from_group("searchlight")        # 이제 피해야 할 빛이 아니다. VEIL 이 탐조등을 조심하라며 이 등을 가리키지 않게 한다
	_go(S.OURS)
	SfxPlayer.play_at("light_clunk", lamp.global_position)
	FxLight.flash(lamp.global_position, CutCable.CYAN, 2.6, 300.0, 0.5, 60.0, 5.0)
