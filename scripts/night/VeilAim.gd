class_name VeilAim
extends Node2D

# VEIL 의 조준. 요원은 설 자리와 쏠 때를 고르고, 총구를 어디로 기울일지는 VEIL 이 정한다.
# 바라보는 쪽에서 고르며, 싸우는 적이 먼저이고 그다음이 가까운 적이다. 겨눌 적이 없고 싸우는 중도 아니면 등을 겨눈다.
# 깨지는 소리에 자폭병이 달려올 등은 아직 모르는 경비보다 먼저 겨눈다(NightBlasts.baited).
# 조명의 배전함(CutLamps)은 어두울 때는 등과 같다. 들켜서 불이 켜져 있으면 덤비는 경비와 나란히 두고 가까운 쪽을 먼저 겨누며, 등은 겨누지 않는다.
# VEIL 의 눈으로 고르므로 VEIL 이 못 보는 적은 겨누지 못하고, 남이 그려 넣은 거짓 윤곽은 진짜로 믿고 겨눈다.
# 거짓이 섞인 것을 안 뒤로는 거짓을 겨누지 않는다("known", NightStolen). 그때부터는 요원이 알아보고 쏜다.

const TINT: Color = Color(0.50, 0.90, 1.0)
const WORD: int = 17                 # "제압"의 크기. 화면이 1.0배일 때의 값이다
const BACK: Color = Color(0.01, 0.04, 0.07)
const BODY: Vector2 = Vector2(0.0, -27.0)      # 적의 발밑에서 겨누는 자리까지
const FOE_FIRST: float = 240.0                 # 이미 싸우는 적은 이만큼 멀어도 먼저 겨눈다
const BAIT_FIRST: float = 1000.0               # 자폭병을 부를 등은 이만큼 멀어도 먼저 겨눈다
const KEEP: float = 30.0                       # 겨누던 것은 이만큼 멀어져도 놓지 않는다
const SLUG: float = 6.0                        # 총알의 반 굵기에 여유를 더한 값

var player: Player = null
var target: Node2D = null:                     # 총알에 쓰러져 사라진 적이면 null 을 준다
	get: return target if is_instance_valid(target) else null
var angle: float = 0.0                         # 총구를 기울일 각(라디안, 아래가 양수). 표적이 없으면 0
var also: Array[Enemy] = []                    # 이번에 쏘면 함께 맞힐 경비(NightSkills 의 연속 조준)
var _ask: PhysicsRayQueryParameters2D = null
var _show: float = 0.0                         # 조준점이 뜬 정도(0~1)
var _near: float = 0.0                         # 소리 없이 쓰러뜨릴 만큼 붙은 정도(0~1)
var _left: int = 1                             # 표적을 쓰러뜨리는 데 드는 총알. 고리를 이만큼 나누어 그린다
var _dot: Vector2 = Vector2.ZERO               # 그려진 조준점. 표적을 옮기면 미끄러져 간다
var _step: Vector2 = Vector2.ZERO              # 지난 물리 프레임 동안 요원이 움직인 만큼. 화면의 몸은 그 사이 어딘가에 그려진다
var _last: Vector2 = Vector2.INF

static func give(who: Player, host: Node) -> VeilAim:
	var a := VeilAim.new()
	a.name = "VeilAim"
	a.player = who
	host.add_child(a)
	return a

func _ready() -> void:
	z_index = 5
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ask = PhysicsRayQueryParameters2D.new()
	_ask.collision_mask = 1

# 총이 도는 축. 겨눈 총알은 여기서 표적까지의 곧은 줄 위로 난다.
func muzzle() -> Vector2:
	return player.aim_pivot()

func _physics_process(_delta: float) -> void:
	if is_instance_valid(player):
		_step = player.global_position - _last if _last != Vector2.INF else Vector2.ZERO
		_last = player.global_position
	var was: Node2D = target
	target = null
	angle = 0.0
	also = []
	if not is_instance_valid(player) or GameState.is_dead() or NightRules.cut_off():
		return                                   # VEIL 이 끊겼으면 총구를 돌려 줄 사람이 없다. 총알은 똑바로 나간다
	var best: float = INF
	var rest: Array = []                         # 겨눌 수 있는 경비 모두 [값, 경비]
	var traps: NightBlasts = NightRules.stage.blasts if NightRules.on else null
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e == null or not _seen(e):
			continue
		var cost: float = _cost(_point(e), e.velocity, NightRules.SIDE, float(e.get_meta("sure_to", 0.0)))
		if not is_finite(cost):
			continue
		cost -= (FOE_FIRST if e.senses != null and e.senses.engaged() else 0.0) + (KEEP if e == was else 0.0)
		cost += traps.bias(e) if traps != null else 0.0
		if not is_finite(cost):
			continue
		rest.append([cost, e])
		if cost < best:
			best = cost
			target = e
	var man: bool = target is Enemy
	var foe: bool = (man and traps == null) or _foe_ahead() or (NightRules.on and NightRules.stage.stolen != null and NightRules.stage.stolen.ahead(player))
	var ablaze: bool = NightRules.bright()
	for n in get_tree().get_nodes_in_group("cut_box"):
		var b := n as Node2D
		if b.get("done") == true or not LightsOut.drawn(b.global_position) or (not ablaze and (man or foe)):
			continue
		var cost: float = _cost(_point(b), Vector2.ZERO, NightRules.SIDE_LAMP) - (FOE_FIRST if ablaze else 0.0) - (KEEP if b == was else 0.0)
		if cost < best:
			best = cost
			target = b
	foe = foe or (ablaze and target != null)
	for n in get_tree().get_nodes_in_group("night_lamp"):
		var l := n as NightLamp
		if foe or l == null or not l.lit or not LightsOut.drawn(l.global_position):
			continue
		var bait: bool = traps != null and traps.baited(l)
		if man and not bait:
			continue
		var cost: float = _cost(l.global_position + Vector2(0.0, 3.0), Vector2.ZERO, NightRules.SIDE_LAMP) - (BAIT_FIRST if bait else 0.0)
		if cost < best:
			best = cost
			target = l
	var close: Enemy = NightRules.stage.prey() if NightRules.on else null
	if close != null and _seen(close):
		target = close                           # 붙었으면 그 경비다. 빗나갈 일이 없으므로 다른 것을 겨누지 않는다
	if target != null:
		angle = _lean(_point(target), _speed(target))
	if NightRules.on and NightRules.stage.skills.armed and target is Enemy and close == null:
		rest.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for r in rest:
			if r[1] != target and also.size() < NightSkills.MARKS - 1:
				also.append(r[1])

# 조명의 배전함을 겨누고 있는가.
func at_box() -> bool:
	return target != null and target.is_in_group("cut_box")

# 이 경비에게로 총구를 돌린다. 이어서 나가는 총알이 쓴다.
func snap(e: Enemy) -> void:
	angle = _lean(_point(e), _speed(e))

# 앞에서 싸우는 경비가 있는가. 코앞에서 총을 쏘는데 총구가 머리 위의 등을 따라가면 안 된다.
# 그 경비를 VEIL 이 못 보는 동안에는 총을 수평으로 둔다. 뒤나 먼 데서 쫓아오는 경비라면 등을 깨고 숨을 수 있다.
func _foe_ahead() -> bool:
	for e in NightRules.stage.living():
		var d: Vector2 = e.global_position - player.global_position
		if (e.senses.engaged() or e.senses.noticing()) and d.x * float(player.facing) > 0.0 and d.length() < NightRules.aim_reach() + 60.0:
			return true
	return false

# VEIL 이 보고 있는 적인가.
func _seen(e: Enemy) -> bool:
	if NightRules.blind:
		return not e.dead and NightRules.stage.rail.shows(e)      # VEIL 이 눈을 잃은 방. 빛에 드러난 경비만 요원이 제 눈으로 겨눈다
	if e.dead or e.has_meta("no_marker") or e.is_in_group("jammer") or not LightsOut.drawn(e.global_position) or NightRules.stage.jams.hides(e):
		return false
	return not e.harmless or (float(e.get_meta("forged", 1.0)) <= 0.0 and not e.has_meta("known"))

func _speed(n: Node2D) -> Vector2:
	return (n as Enemy).velocity if n is Enemy else Vector2.ZERO

func _point(n: Node2D) -> Vector2:
	if n is Enemy:
		return n.global_position + (Vector2.ZERO if (n as Enemy).behavior.flies else BODY)      # 드론의 자리는 발밑이 아니라 몸 가운데다
	return n.global_position + Vector2(0.0, 3.0)

# 총알이 가 닿을 때 표적이 있을 자리로 기울인 각.
func _lean(to: Vector2, speed: Vector2) -> float:
	var from: Vector2 = muzzle()
	var d: Vector2 = to + speed * (from.distance_to(to) / NightRules.BOLT) - from
	return atan2(d.y, maxf(d.x * float(player.facing), 1.0))

# 겨눌 수 있으면 거리를, 없으면 INF 를 준다. sure 는 이 표적만 더 멀리서도 겨눌 때 그 거리다(NightStolen).
func _cost(to: Vector2, speed: Vector2, side: float, sure: float = 0.0) -> float:
	var from: Vector2 = muzzle()
	var d: Vector2 = to - from
	if d.x * float(player.facing) < 8.0 or d.length() > maxf(NightRules.aim_reach(), sure) or absf(_lean(to, speed)) > side:
		return INF
	# 총알은 굵기가 있어서, 줄 하나만 재면 발판의 모서리에 걸릴 자리를 맞힐 수 있다고 믿는다.
	var wide: Vector2 = d.normalized().orthogonal() * SLUG
	for k: float in [-1.0, 1.0]:
		_ask.from = from + wide * k
		_ask.to = to + wide * k
		if not get_world_2d().direct_space_state.intersect_ray(_ask).is_empty():
			return INF
	return d.length()

func _process(delta: float) -> void:
	var live: bool = target != null
	if live:
		var to: Vector2 = _point(target)
		_dot = to if _show <= 0.0 else _dot.lerp(to, 1.0 - exp(-delta * 26.0))
		_left = _need(target)
	_show = move_toward(_show, 1.0 if live else 0.0, delta * (9.0 if live else 12.0))
	_near = move_toward(_near, 1.0 if live and NightRules.on and NightRules.stage.prey() == target else 0.0, delta * 10.0)
	queue_redraw()

# 마주 보는 경비는 방탄조끼가 버티는 만큼, 등을 보인 경비와 등불은 한 발이다. 거짓 윤곽도 진짜로 믿고 센다. 배전함은 뜯기까지 남은 만큼이다.
func _need(n: Node2D) -> int:
	if n.is_in_group("cut_box"):
		return int(n.get("left"))
	var e := n as Enemy
	var traps: NightBlasts = NightRules.stage.blasts
	if e != null and traps != null and traps.need(e, player.facing) >= 0:
		return traps.need(e, player.facing)
	return 1 if e == null or NightRules.stage.skills.armed or NightRules.fells(e, player.facing) else maxi(1, ceili(float(e.hp) / float(NightSkills.bite())))

# 총구에서 표적까지의 옅은 줄과 작은 고리. 고리는 드는 총알만큼 토막이 나 있고, 한 발이면 되는 때에는 한 바퀴로 이어진다.
# 소리 없이 쓰러뜨릴 만큼 붙으면 줄이 사라지고 고리가 꽉 찬 점으로 모인다.
func _draw() -> void:
	if _show <= 0.0 or not is_instance_valid(player):
		return
	var rig := player.visual as AgentRig
	var from: Vector2 = (rig.muzzle_at() if rig != null else muzzle()) - _step * (1.0 - Engine.get_physics_interpolation_fraction())
	var way: Vector2 = _dot - from
	if way.length() > 34.0 and _near < 1.0:
		_line(from, _dot, _show * (1.0 - _near))
	for e in also:
		if is_instance_valid(e):
			_line(from, _point(e), _show * 0.8)
			draw_circle(_point(e), 10.8, Color(BACK, 0.42 * _show), true, -1.0, true)
			draw_arc(_point(e), 9.0, 0.0, TAU, 28, Color(TINT, 0.95 * _show), 1.9, true)
			draw_circle(_point(e), 1.7, Color(TINT, 0.95 * _show), true, -1.0, true)
	var r: float = lerpf(18.0, 9.0, _show)
	var gap: float = 0.0 if _left <= 1 else 0.62
	draw_circle(_dot, r + 1.8, Color(BACK, 0.42 * _show), true, -1.0, true)      # 빛을 받은 옷 위에서도 고리가 읽히게 뒤를 어둡게 깐다
	for i in _left:
		var a: float = TAU * float(i) / float(_left) - PI * 0.5
		draw_arc(_dot, r, a + gap * 0.5, a + TAU / float(_left) - gap * 0.5, 28, Color(TINT, 0.95 * _show), 1.9 + 0.6 * _near, true)
	draw_circle(_dot, lerpf(1.7, 4.6, _near), Color(TINT.lerp(Color.WHITE, 0.6 * _near), 0.95 * _show), true, -1.0, true)
	if _near > 0.0:
		_draw_quiet(_near * _show)

# 지금 공격하면 뛰어들어 조용히 쓰러뜨린다는 표시. 몸이 그 거리에 들어선 동안에만 표적의 머리 위에 뜬다.
func _draw_quiet(k: float) -> void:
	var f: Font = UiKit.font(1)
	var word: String = Loc.t("제압")
	var wide: float = f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, WORD).x
	var at := Vector2(_dot.x - wide * 0.5, _dot.y - 40.0 - 6.0 * k)
	draw_string_outline(f, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, WORD, 6, Color(BACK, 0.85 * k))
	draw_string(f, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, WORD, Color(TINT.lerp(Color.WHITE, 0.55), k))

func _line(from: Vector2, to: Vector2, shown: float) -> void:
	var way: Vector2 = (to - from).normalized()
	var a: Vector2 = from + way * 12.0
	var b: Vector2 = to - way * 13.0
	draw_polyline_colors(PackedVector2Array([a, a.lerp(b, 0.5), b]),
		PackedColorArray([Color(TINT, 0.0), Color(TINT, 0.26 * shown), Color(TINT, 0.42 * shown)]), 1.1, true)
