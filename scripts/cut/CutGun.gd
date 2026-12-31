class_name CutGun
extends Node2D

# 천장에서 내려온 기둥에 매달린 포탑. 옛 VEIL 이 움직이는 동안에는 요원을 겨누고, 요원이 배전함에 손을 대면 VEIL 이 이어받아 적을 겨눈다. 쏘아 부수면 멎기만 한다.
# 겨누는 줄이 먼저 보이고, 줄이 멈춘 다음 세 발이 나간다. 총알은 발판을 뚫지 못한다.

enum S { WATCH, AIM, FIRE, REST, LIMP }

const AIM: float = 0.62                  # 겨누는 시간
const LOCK: float = 0.18                 # 그 끝에 총구가 멈추는 시간
const SHOTS: int = 3
const EVERY: float = 0.085
const REST: float = 1.05
const OUR_AIM: float = 0.18              # 요원을 겨누는 적을 보았을 때와 몰아 쏠 때(spree)에 겨누는 시간과 쉬는 시간
const OUR_REST: float = 0.30
# 이어받은 다음에는 처음부터 끝까지 같은 빠르기로 한 발씩 쏜다. 요원을 겨누는 적을 먼저 쏜다. 하나 뺏으면 요원이 총을 쏠 일이 없다는
# 지적을 받고 늦췄고(2026-12-28), 한 발만 맞으면 쓰러질 적을 요원에게 남겨 두던 규칙은 뺐다. 화면의 적이 모두 그렇게 되면 포탑이 고장 난 것처럼 멈췄다(12-29).
# 누가 요원을 겨누면 바로 돌아가 쏜다. 경비가 겨누는 0.7초가 끝나기 전에 맞으므로 그 총은 나오지 않는다. 아무도 겨누지 않으면 잠깐 기다렸다가
# 가까운 적을 쏜다.
const COVER_AIM: float = 0.42
const COVER_REST: float = 1.05           # 엄호할 때는 한 발씩 천천히 쏜다. 세 발을 몰아 쏘고 한참 쉬었더니 멈춘 것처럼 보였다
const COVER_WAIT: float = 0.25           # 요원을 겨누는 적이 없으면 이만큼만 기다렸다가 가까운 적을 쏜다
const KEEP: float = 1.6                  # 적이 사라진 다음 이만큼은 겨누던 쪽을 보고 있다
const LIMP: float = 0.30                 # 케이블이 끊겨 축 늘어진 시간
const REACH: float = 680.0
const FAST: float = 660.0
const LONG: float = 38.0                 # 축에서 총구까지
const FOOT: float = 25.0                 # 축에서 받침의 밑변까지. 케이블이 여기에 꽂힌다
const BLAST: float = 150.0               # 끊기로 한 포탑이 떨어져 터질 때 닿는 거리
const WEAK: int = 3                      # 그때 정예와 방패병이 다치는 정도. 나머지는 쓰러진다

var stage: CutStage = null
var box: CutBox = null                   # 이 포탑의 배전함. 회선을 따로 받는 포탑(asleep)에는 없다
var cable: CutCable = null
var ours: bool = false
var st: int = S.WATCH
var t: float = 0.0
var lean: float = PI * 0.5               # 총구의 방향(라디안). 0 은 오른쪽, 반 바퀴의 반은 아래, 반 바퀴는 왼쪽
var idle: float = PI * 0.5               # 할 일이 없을 때 보는 쪽
var line_k: float = 0.0                  # 겨눔 줄의 세기(0~1)
var hum: float = 0.0                     # 이어받은 순간의 빛(0~1)
var kick: float = 0.0                    # 쏜 반동(0~1)
var _shot: int = 0
var _aim: int = 0                        # 겨누는 소리의 번호. 겨눔이 깨지면 그 소리도 멎는다
var _foe: Enemy = null
var _sudden: bool = false                # 지금 겨눈 적이 요원을 겨누고 있던 적인가
var miss: float = 0.0                    # 처음 한 번은 요원의 발에서 이만큼 위를 쏘아 머리 위로 빗나간다. 어디서 쏘는지 다치기 전에 안다
var wake_x: float = -INF                 # 요원이 여기를 지나기 전에는 움직이지 않는다
var wake_y: float = INF                  # 위아래로 난 방에서는 요원의 발이 이 높이보다 올라와야 움직인다
var first: String = ""                   # 이어받으면 이 종류부터 겨눈다. VEIL 이 말로 먼저 알린 적이다
var pace: float = 1.0                    # 겨누고 쉬는 시간에 곱한다. 처음 만나는 포탑은 1 보다 크게 두어 느리게 움직인다
var lag: float = 1.0                     # VEIL 이 이어받은 다음 쉬는 시간에 곱한다. 문이 잠긴 방에서는 크게 두어, 포탑 혼자 무리를 다 정리하지 않는다
var _held_t: float = 0.0                 # VEIL 이 쥔 다음 흐른 시간
var owed: bool = false                   # 말로 먼저 알린 적(first)을 겨누는 중인가. 그 적은 한 발에 쓰러뜨린다(CutShot)
var spree: bool = false                  # 켜져 있는 동안에는 몇이든 쓰러뜨린다. 하역장에서 맡긴 포탑이 문 뒤를 쓰는 장면이 그렇다(CutLine)
var after: int = 0                       # 이만큼의 웨이브가 시작된 다음에야 요원을 겨눈다
var _cued: bool = false                  # 이번에 겨누는 소리를 냈는가
var roof: float = CutPole.ROOF           # 기둥이 박힌 천장. 발판의 밑면에 매단 포탑은 그 높이를 적는다
var stand: float = INF                   # 땅에 세운 기둥이면 그 땅의 높이. 포탑은 기둥의 꼭대기에 앉는다
var siege: bool = false                  # 부서지는 엄폐물 뒤에 숨은 요원도 겨눈다. 그때는 한 발씩만 쏘아 엄폐물을 깎는다
var far: bool = false                    # 배전함이 케이블로 멀리 이어져 있다. VEIL 의 빛도 그 케이블을 타고 온다
var perched: bool = false                # 다른 장치의 배전함이 달린 기둥의 꼭대기에 앉아 있다. 그 아래의 기둥과 신호등은 그 장치가 세운다
var _carving: bool = false               # 지금 엄폐물을 겨누고 있다
var _light: Node2D = null
var _tube: MeshInstance2D = null         # 구운 총열과 총몸. 없으면 네모와 원으로 그린다
var _body: MeshInstance2D = null
var _eye: int = -1                       # 눈의 빛. 0 꺼짐, 1 보라, 2 하늘색

# at 은 총이 도는 축, plug 은 배전함의 자리, feed 는 시설 쪽에서 기둥 꼭대기까지 오는 케이블의 점들이다.
# rods 는 케이블을 천장에 매단 자리의 x 다. 케이블 받침이 방의 그림에 들어 있으면 비워 둔다.
# line 을 주면 케이블을 새로 만들지 않고 그것을 쓴다. 배전함에서 포탑으로 나가는 케이블(CutCable.out)이다.
static func of(s: CutStage, at: Vector2, plug: Vector2, feed: Array, look: float, rods: Array = [], top: float = CutPole.ROOF, ground: float = INF, line: CutCable = null, one: Dictionary = {}) -> CutGun:
	var g := CutGun.new()
	g.stage = s
	g.perched = line != null and not one.has("floor")
	g.roof = top
	g.stand = ground
	g.position = at
	g.idle = look
	g.lean = look
	g.z_index = -2 if g.perched else -1
	if line != null:
		g.cable = line
		g.far = true
	else:
		var pts: Array = feed.duplicate()
		pts.append(CutCable.plug(one.merged({"box": plug})))
		g.cable = CutCable.of(pts, pts.size() - 2)
		g.cable.enter(one)
		g.cable.z_index = 0 if one.has("low") else -2
		g.cable.rods = rods
		g.cable.poles = [] if one.has("hang") else [plug.x]               # 떨어진 배전함의 기둥은 바로 위의 발판에서 내려온다. 케이블은 그보다 위에서 온다
		g.cable.grips = one.get("grips", [])
		g.cable.root = str(one.get("root", "")) == "plate"
	s.host.add_child(g.cable)
	g.box = s.box_of(one) if one.has("share") else CutBox.of(plug)
	if one.has("side"):
		g.box.plugs = []
	if not g.box.is_inside_tree():
		s.host.add_child(g.box)
	g.box.cut.connect(g._on_cut)
	g.box.broken.connect(g._on_broken)
	s.host.add_child(g)
	return g

# 본편의 방 자료 한 항목으로 세운다(항목의 뜻은 CutRoom 의 머리말).
static func place(s: CutStage, one: Dictionary) -> CutGun:
	var line: CutCable = null
	var up: bool = one.has("share") and not one.has("feed") and absf((one["at"] as Vector2).x - (one["box"] as Vector2).x) < 1.0
	if one.has("floor"):
		line = _along(one)
	elif up:
		line = _up(s, one)
	var g: CutGun = of(s, one["at"], one["box"], one.get("feed", []), float(one.get("look", PI)), one.get("rods", []),
		float(one.get("roof", CutPole.ROOF)), float(one.get("stand", INF)), line, one)
	g.siege = one.has("siege")
	if g.perched:
		g.box.plugs.append(0.0)
	if g.far and not one.has("share") and BakedDevice.here(CutBox.PAGE):      # 땅에 세운 기둥에 달린 배전함
		var off: Vector2 = g.box.home - g.position
		CutPole.post(BakedDevice.new(), g.stand - g.position.y, off.y - 62.0, off.x).commit(g, CutPole.BACK, "BoxPost")
	g.miss = float(one.get("miss", 84.0))
	g.wake_x = float(one.get("wake", -INF))
	g.pace = float(one.get("pace", 1.0))
	g.lag = float(one.get("lag", 1.0))
	g.after = int(one.get("after", 0))
	g.wake_y = float(one.get("wake_y", INF))
	g.first = str(one.get("first", ""))
	if one.has("hang") and BakedDevice.here(CutBox.PAGE):      # 떨어진 배전함은 제 기둥에 매달린다
		var to: Vector2 = g.box.home - g.position
		CutPole.post(BakedDevice.new(), to.y - CutPole.KEEP, float(one["hang"]) - g.position.y, to.x).commit(g, CutPole.BACK, "BoxPost")
	return g

# 땅에 선 포탑과 땅에 선 배전함을 잇는 케이블. 포탑의 기둥을 내려와 바닥판의 앞면을 따라가다가 배전함의 기둥으로 올라간다(막 2의 증기와 같은 모습이다).
static func _along(one: Dictionary) -> CutCable:
	var gun: Vector2 = one["at"]
	var plug: Vector2 = one["box"]
	var side: float = signf(plug.x - gun.x)
	var ground: float = one["stand"]
	var c: CutCable = CutCable.out({"box": plug, "grips": [2, 4], "feed": [
		gun + Vector2(5.0 * side, FOOT), gun + Vector2(5.0 * side, FOOT + 30.0), gun + Vector2(13.0 * side, FOOT + 52.0), Vector2(gun.x + 13.0 * side, ground + 17.0),
		Vector2(plug.x - 29.0 * side, ground + 17.0), Vector2(plug.x - 29.0 * side, plug.y - 52.0)]})
	c.z_index = 0
	c.hum_at = plug
	c.mouth = true
	c.poles = [gun.x, plug.x]
	return c

# 배전함의 기둥 꼭대기에 앉은 포탑의 케이블. 배전함에서 그 기둥을 타고 올라가며, 가운데의 신호등은 옆으로 비켜 간다.
static func _up(s: CutStage, one: Dictionary) -> CutCable:
	var gun: Vector2 = one["at"]
	var plug: Vector2 = one["box"]
	var side: float = CutCable.lane(s.host, plug, 1.0)
	var c: CutCable = CutCable.out({"box": plug, "feed": [
		gun + Vector2(5.0 * side, FOOT), gun + Vector2(5.0 * side, FOOT + 14.0), gun + Vector2(22.0 * side, FOOT + 42.0), plug + Vector2(22.0 * side, -70.0)]})
	c.hum_at = plug
	c.mouth = true
	return c

# 배전함이 이 포탑과 같은 기둥에 달려 있는가. 떨어져 있으면 케이블을 눈으로 따라가야 어느 포탑의 것인지 안다.
func _on_post() -> bool:
	return box != null and absf(box.home.x - global_position.x) < 30.0

# 회선이 아직 오지 않아 늘어져 있는 포탑. VEIL 이 wake 로 깨우고, 회선이 끊기면 sleep 으로 멎는다.
# one 은 방 자료의 항목이다. 땅에 선 포탑이면 "stand" 를 읽는다.
static func asleep(s: CutStage, at: Vector2, one: Dictionary = {}) -> CutGun:
	var g := CutGun.new()
	g.stage = s
	g.position = at
	g.roof = float(one.get("roof", CutPole.ROOF))
	g.stand = float(one.get("stand", INF))
	g.lag = float(one.get("lag", 1.0))
	g.st = S.LIMP
	g.t = 9.0
	g.z_index = -1
	s.host.add_child(g)
	return g

# 막 4에서 요원이 끊기로 한 포탑. 배전함도 없이 축 늘어진 채로 있다(CutRoom 의 "back").
static func cold(s: CutStage, one: Dictionary) -> void:
	asleep(s, one["at"], one)

func wake() -> void:
	ours = true
	hum = 1.0
	_foe = null
	_go(S.WATCH)
	SfxPlayer.play_at("turret_turn", global_position)

func sleep() -> void:
	ours = false
	_go(S.LIMP)

# 맡긴 포탑이 막 4에 들어선 요원의 눈앞에서 하늘빛으로 서 있다. 곧 lose 가 온다.
func lend() -> void:
	ours = true
	box.tint = CutCable.CYAN
	box.guard(true)
	cable.paint(CutCable.CYAN)

# 옛 VEIL 이 도로 가져간다. 보랏빛이 케이블을 타고 와 포탑이 한 번 늘어졌다가, 요원을 향해 다시 든다.
func lose() -> void:
	ours = false
	_foe = null
	box.tint = CutCable.VIOLET
	box.guard(false)
	cable.paint(CutCable.VIOLET)
	cable.rush = 1.0
	_go(S.LIMP)
	SfxPlayer.play_at("line_retake", global_position)
	Fx.electric_arc(stage.host, box.home, global_position, CutCable.VIOLET)
	Fx.shockwave(stage.host, global_position, 110.0, CutCable.VIOLET)
	FxLight.flash(global_position, CutCable.VIOLET, 3.0, 420.0, 0.6, 70.0, 5.0)
	await stage.rest(0.9)
	if is_inside_tree() and st == S.LIMP and not box.done:
		_go(S.WATCH)

# 전파 간섭이 지나가는 동안에는 VEIL 의 손이 닿지 않는다. 늘어졌다가, 그치면 다시 든다.
func slip(on: bool) -> void:
	if on:
		_go(S.LIMP)
	elif ours and st == S.LIMP:
		hum = 0.6
		_go(S.WATCH)

func _ready() -> void:
	if BakedDevice.here(CutBox.PAGE):
		var b := BakedDevice.new()
		if stand < INF:
			CutPole.post(b, (box.home.y + CutPole.HEAD if perched else stand) - global_position.y, 0.0)
		else:
			var low: float = box.home.y - global_position.y - CutPole.KEEP if _on_post() else 0.0
			CutPole.post(b, low if low > 0.0 else 24.0, roof - global_position.y - (0.0 if box != null else 6.0))      # 하역장 안쪽 통로의 천장은 6 높다
		b.commit(self, CutPole.BACK + (1 if perched else 0), "Post")
		BakedDevice.new().part("gun_base").commit(self, 0, "Base")
		_tube = BakedDevice.new().part("gun_tube").commit(self, 0, "Tube")
		_body = BakedDevice.blank(self, 0, "Body")
	_light = Fx.canvas(self, _draw_light, 5)

# 총몸과 총열을 지금 겨눈 쪽으로 돌린다. 쏜 순간에는 총열만 뒤로 물러난다.
func _aim_art() -> void:
	var dir: Vector2 = Vector2.from_angle(lean)
	_tube.rotation = lean
	_tube.position = dir * (-7.0 * kick)
	_body.rotation = lean
	_body.position = dir * (-1.6 * kick)
	var lit: int = 0 if st == S.LIMP else (2 if ours else 1)
	if lit != _eye:
		_eye = lit
		BakedDevice.new().part("gun_body", Vector2.ZERO, {"own": [Color(0.05, 0.05, 0.06), CutCable.VIOLET, CutCable.CYAN][lit]}).into(_body)

# 지금 겨누고 있는 적. 없으면 null 이다.
func foe() -> Enemy:
	return _foe if is_instance_valid(_foe) and not _foe.spent() else null

func muzzle() -> Vector2:
	return global_position + Vector2.from_angle(lean) * LONG

func _open_to(at: Vector2) -> bool:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, at, 1)).is_empty()

# 요원이 부서지는 엄폐물 뒤에 숨었는가.
func _behind_cover(at: Vector2) -> bool:
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, at, 1))
	return not hit.is_empty() and (hit["collider"] as Object).has_method("hit_by_bullet")

# 지금 겨눌 자리. 없으면 INF 다.
func _target() -> Vector2:
	if not ours:
		var p: Player = stage.agent()
		if p.global_position.x < wake_x or p.global_position.y > wake_y or (after > 0 and stage.host.waves.begun() < after):
			return Vector2.INF
		var chest: Vector2 = p.global_position + Vector2(0.0, -28.0)
		if stage.quiet() or p.hiding or chest.distance_to(global_position) > REACH or chest.y < global_position.y - 24.0:
			return Vector2.INF
		_carving = false
		if not _open_to(chest):
			_carving = siege and _behind_cover(chest)
			return chest if _carving else Vector2.INF
		return chest if miss == 0.0 else p.global_position + Vector2(0.0, -miss)
	if is_instance_valid(_foe) and not _foe.spent() and _sees(_foe) and not _shut(_foe):
		return _foe.global_position + Vector2(0.0, -28.0)
	_foe = _nearest(int(StageWaves.KIND_IDS[first])) if StageWaves.KIND_IDS.has(first) else null
	owed = _foe != null
	first = ""
	if _foe == null:
		_foe = _nearest(-1, true)
		_sudden = _foe != null
	if _foe == null and (_eager() or t > COVER_WAIT):
		_foe = _nearest(-1)
	return _foe.global_position + Vector2(0.0, -28.0) if _foe != null else Vector2.INF

# 화면에 보이고 총이 닿는 적 가운데 가장 가까운 것. kind 가 음수가 아니면 그 종류에서만, aiming 이면 지금 요원을 겨누거나 달려드는 적에서만 고른다.
func _nearest(kind: int, aiming: bool = false) -> Enemy:
	var out: Enemy = null
	var best: float = REACH
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e == null or e.spent() or e.harmless or not e.on_screen() or (kind >= 0 and int(e.enemy_type) != kind) or (aiming and not e.behavior.is_telegraphing()):
			continue
		var d: float = e.global_position.distance_to(global_position)
		if d < best and _sees(e) and not _shut(e):
			best = d
			out = e
	return out

# VEIL 의 포탑은 쉴 때도, 총이 닿지 않을 때도 화면에 보이는 가장 가까운 적을 따라 본다. 총구가 떨어지면 고장 난 것처럼 보인다.
# 볼 적이 없으면 거짓이다.
func _follow(delta: float) -> bool:
	var near: Enemy = _watched() if ours else null
	if near != null:
		_turn(near.global_position + Vector2(0.0, -28.0), 5.0, delta)
	return near != null

func _watched() -> Enemy:
	var out: Enemy = null
	var best: float = INF
	for e in stage.foes():
		var d: float = e.global_position.distance_to(global_position)
		if not e.harmless and e.on_screen() and d < best:
			best = d
			out = e
	return out

# 방패로 이쪽을 막고 있는가. VEIL 은 막힐 총을 쏘지 않고 등을 보일 때까지 다른 적을 겨눈다.
func _shut(e: Enemy) -> bool:
	return e.behavior.shut(1 if e.global_position.x > global_position.x else -1)

# 맨 먼저 쏘겠다고 말해 둔 적을 정말로 쏠 수 있는가. 이미 쓰러졌으면 그 말을 하지 않는다.
func keeps_word() -> bool:
	return first == "" or _nearest(int(StageWaves.KIND_IDS[first])) != null

# 이어받으면 이 포탑이 쏘아 쓰러뜨릴 적인가(CutRoom.covers).
func covers(e: Enemy) -> bool:
	return _sees(e)

func _sees(e: Enemy) -> bool:
	var chest: Vector2 = e.global_position + Vector2(0.0, -28.0)
	return chest.distance_to(global_position) < REACH and chest.y > global_position.y - 24.0 and _open_to(chest)

func _turn(to: Vector2, rate: float, delta: float) -> void:
	var a: float = clampf((to - global_position).angle() if to.y > global_position.y - 60.0 else idle, -0.10, PI + 0.10)
	if (to - global_position).angle() < -PI * 0.5:
		a = PI + 0.10
	lean = lerpf(lean, a, 1.0 - exp(-rate * delta))

# VEIL 이 지금 잇달아 쏘는 때인가.
func _eager() -> bool:
	return spree

func _physics_process(delta: float) -> void:
	t += delta
	_held_t = _held_t + delta if ours else 0.0
	hum = maxf(0.0, hum - delta * 1.1)
	kick = maxf(0.0, kick - delta * 9.0)
	var at: Vector2 = Vector2.INF
	match st:
		S.WATCH:
			line_k = move_toward(line_k, 0.0, delta * 6.0)
			at = _target()
			if at != Vector2.INF:
				_cued = false
				_go(S.AIM)
			else:
				if not _follow(delta) and (not ours or t > KEEP):
					lean = lerpf(lean, idle + sin(t * 0.8) * 0.16, 1.0 - exp(-3.0 * delta))
		S.AIM:
			at = _target()
			var long: float = (OUR_AIM if _eager() or _sudden else COVER_AIM) if ours else AIM * pace
			if not ours and not _cued and t >= long - AIM:
				_cued = true
				_aim = SfxPlayer.play_at("turret_aim", global_position)      # 소리는 0.44초에 물리고 0.62초에 멎는다. 줄이 멈추는 때와 쏘는 때에 맞춘다
			line_k = move_toward(line_k, 1.0, delta * 9.0)
			if at == Vector2.INF and t < long - LOCK:
				_go(S.WATCH)
			elif at != Vector2.INF and (ours or t < long - LOCK):
				_turn(at, 26.0 if ours else 12.0, delta)
			if t >= long:
				_shot = 0
				_go(S.FIRE)
		S.FIRE:
			line_k = move_toward(line_k, 0.0, delta * 12.0)
			var most: int = 1 if (ours and not spree) or (_carving and not ours) else SHOTS
			while _shot < most and t >= float(_shot) * EVERY:
				_shot += 1
				_fire()
			if _shot >= most and t >= float(most) * EVERY:
				miss = 0.0
				_go(S.REST)
		S.REST:
			_follow(delta)
			if t >= ((OUR_REST if _eager() else COVER_REST * lag) if ours else REST * pace):
				if ours and not _eager():
					_foe = null                      # 쉬는 동안 겨누는 적이 바뀌었을 수 있다
				_go(S.WATCH)
		S.LIMP:
			line_k = 0.0
			lean = lerpf(lean, PI * 0.5 + sin(t * 17.0) * 0.30 * exp(-t * 5.0), 1.0 - exp(-14.0 * delta))
	if box != null and not box.done:
		cable.rush = move_toward(cable.rush, 1.0 if st == S.AIM or st == S.FIRE else 0.0, delta * 5.0)

func _go(to: int) -> void:
	if st == S.AIM and to != S.FIRE:
		SfxPlayer.hush(_aim)
	st = to
	t = 0.0

func _fire() -> void:
	kick = 1.0
	var dir: Vector2 = Vector2.from_angle(lean)
	if ours and is_instance_valid(_foe) and not _foe.spent():
		dir = (_foe.global_position + Vector2(0.0, -28.0) - muzzle()).normalized()
	SfxPlayer.play_at("gun_ours" if ours else "enemy_patrol_fire", muzzle(), 0.0, 1.0, "turret_fire")
	Fx.muzzle(stage.host, muzzle(), dir, CutCable.CYAN if ours else Fx.ENEMY_FLASH, 1.1)
	CutShot.fire(stage.host, muzzle(), dir * FAST, ours, self)

# 배전함의 덮개가 떨어졌다. 포탑이 축 늘어지고, VEIL 이 접속해 이어받는다.
func _on_cut() -> void:
	_go(S.LIMP)
	if stage.sworn("gun"):
		stage.on_cut(box, cable)
		_blow_out()
		return
	if far:
		if not await stage.refill(box, cable):
			return
	else:
		stage.on_cut(box, cable)
		await stage.reach(box)
		cable.feed(CutCable.CYAN)
		if not _on_post():
			await stage.pass_on(box.home, global_position)
	if not is_inside_tree():
		return
	wake()
	stage.on_taken(self)

# 배전함이 부서졌다. 포탑이 축 늘어지고, 이제 아무도 움직이지 못한다.
func _on_broken() -> void:
	if stage.sworn("gun"):
		_on_cut()
		return
	_go(S.LIMP)
	stage.on_cut(box, cable)
	stage.on_broken(self)

# 끊기로 한 포탑이다. 갈 데를 잃은 전기가 총몸으로 몰려가, 총몸이 기둥에서 뜯겨 떨어지고 바닥에 부딪혀 터진다. 밑에 선 적이 쓰러진다.
func _blow_out() -> void:
	if not await stage.rest(0.12):
		return
	if far:
		await cable.feed(CutStage.HOT)
	else:
		await stage.surge(box.home, global_position)
	if not is_inside_tree():
		return
	set_process(false)
	_light.visible = false
	var w: CutWreck = CutWreck.of(stage, global_position, lean, [_tube, _body])
	w.landed.connect(_burst)

func _burst(at: Vector2) -> void:
	for e in stage.foes():
		var off: Vector2 = e.global_position + Vector2(0.0, -28.0) - at
		if e.harmless or off.length() > BLAST:
			continue
		var tough: bool = e.elite or e.behavior.id == "shield"
		CutStage.strike(e, WEAK if tough else maxi(e.hp, WEAK), 1 if off.x > 0.0 else -1, true)
	stage.quake(6.0, 0.22)
	stage.on_burnt(self)

func _process(_delta: float) -> void:
	if _tube != null:
		_aim_art()
	else:
		queue_redraw()
	_light.queue_redraw()

func _draw() -> void:
	if _tube != null:
		return
	if stand < INF:
		draw_rect(Rect2(-5.0, 0.0, 10.0, stand - global_position.y), Color(0.13, 0.14, 0.165))
	var top: float = 0.0 if stand < INF else roof - global_position.y
	draw_rect(Rect2(-5.0, top, 10.0, -top), Color(0.13, 0.14, 0.165))
	draw_rect(Rect2(-5.0, top, 2.0, -top), Color(0.30, 0.32, 0.37))
	if _on_post():
		var low: Vector2 = box.home - global_position - Vector2(0.0, CutPole.KEEP if box.done else 0.0)
		if low.y > 0.0:
			draw_rect(Rect2(-5.0, 0.0, 10.0, low.y), Color(0.13, 0.14, 0.165))
	draw_circle(Vector2.ZERO, 19.0, Color(0.20, 0.215, 0.25))
	var dir: Vector2 = Vector2.from_angle(lean)
	draw_line(dir * (4.0 - 7.0 * kick), dir * (LONG - 7.0 * kick), Color(0.36, 0.39, 0.46), 12.0)
	draw_circle(Vector2.ZERO, 11.0, Color(0.30, 0.33, 0.39))

func _draw_light(ci: Node2D) -> void:
	var eye: Color = CutCable.CYAN if ours else CutCable.VIOLET
	var dir: Vector2 = Vector2.from_angle(lean)
	if st != S.LIMP:
		Fx.shape(ci, FxRecipes.K_GLOW, dir * 8.0, Vector2(26.0, 26.0) * (1.0 + hum), Color(eye.r, eye.g, eye.b, 0.6 + 0.4 * hum))
	if line_k > 0.01:
		var from: Vector2 = dir * LONG
		var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(muzzle(), muzzle() + dir * 1200.0, 1))
		var to: Vector2 = (hit["position"] as Vector2) - global_position if not hit.is_empty() else dir * 1200.0
		var red: Color = CutCable.CYAN if ours else Color(1.0, 0.36, 0.34)
		Fx.thread(ci, from, to, 3.0, Color(red.r, red.g, red.b, 0.55 * line_k), 0.8)
