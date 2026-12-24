class_name DecoyBoss
extends BossSentinel

# 보스를 꾀는 시험판의 SENTINEL. 겉모습과 소리는 본편의 것을 그대로 쓰고, 움직임과 판정만 여기서 따로 정한다.
# 방의 진행(불을 끄는 때, 실루엣, 함정, VEIL 의 말)은 scripts/decoy/DecoyStage.gd 가 맡는다.
#
# 규칙은 하나다. 보스는 요원이 있다고 믿는 자리를 친다. 달라지는 것은 믿음뿐이다.
#   있는 자리   불이 켜져 있으면 방 어디에 있어도 보인다
#   있던 자리   불이 꺼지면 등불이 닿은 자리와 총구의 불빛이 난 자리만 안다
#   갈 자리     피하는 것을 두 번 보면 버릇을 안다. 있던 자리를 치고 곧바로 갈 자리까지 뛰어가 친다
#
# 한 번 치는 차례는 늘 같다.
#   SEEK    칠 자리의 위로 날아간다. 아는 자리가 없으면 등불을 켜고 요원 쪽으로 미끄러져 온다
#   TRACK   붉은 고리가 요원이나 실루엣을 따라간다
#   LOCK    고리가 멈춘다. 다 좁혀지는 순간이 떨어지는 순간이다. 피할 시간은 0.7초이고, 환할 때 몰아치는 동안만 조금 짧다
#   HOP     버릇을 짚었을 때만 있다. 갈 자리로 건너뛴다. 어디로 올지는 고리가 처음 뜰 때부터 점선으로 보인다
#   DWELL   바닥에 박혀 눈을 활짝 연다. 가장 쏘기 좋은 때다. 버릇을 잘못 짚었으면 더 오래 박혀 있다
#   STUCK   함정 위를 쳐서 그 자리에 처박혔다
#
# 체력이 다해도 그 자리에서 멈추지 않는다. 요원이 있다고 믿는 자리를 끌어안고 터진다.
#   LAST    달아오른 몸으로 그 자리에 날아온다. 이때 쏘면 쏜 자리로 온다
#   HUG     큰 고리가 멈춘다. 실루엣을 끌어안고, 고리가 다 좁혀지면 터진다

signal crashed(trap: DecoyTrap)

enum Act { SEEK, TRACK, LOCK, HOP, DWELL, STUCK, DAZE, LAST, HUG }

const TOUGH: int = 200               # 사격 강화 한 단계를 가진 요원의 탄이 한 발에 2를 깎는다
const TRACK_T: float = 0.35
const LOCK_T: float = 0.70
const DIVE_T: float = 0.22           # LOCK 의 끝에 떨어지는 시간. 고리가 닫히는 순간에 바닥에 닿는다
const HOP_T: float = 0.47            # 있던 자리를 친 뒤 갈 자리에 떨어질 때까지
const HOP_H: float = 130.0
const DWELL_T: float = 0.80
const FOOL_T: float = 1.20
const HASTE: float = 0.70            # 체력이 절반 밑이면 바닥에 박혀 있는 시간이 이만큼으로 준다
const OPEN_MUL: int = 3              # 처박혀 있는 동안에는 등판이 열려 총알이 세 배로 박힌다
const STUCK_T: float = 2.4
const DAZE_T: float = 0.55
const RING: float = 130.0            # 충격이 닿는 반지름. 붉은 고리의 크기와 같다
const HULL: float = 64.0             # 떨어지는 몸에 부딪히는 거리
const SINK: float = 42.0             # 바닥에 박혔을 때 가운데가 바닥에서 떠 있는 높이
const HANG: float = 26.0             # 데크는 뚫고 내려가 배를 드러낸 채 걸린다. 데크의 줄보다 이만큼 낮다
const ABOVE: float = 300.0           # 칠 자리 위로 떠 있는 높이
const LOWEST: float = 180.0          # 발판에 막혀도 이보다 낮게 내려오지는 않는다
const FLY: float = 900.0
const HUNT_V: float = 420.0          # 아는 자리가 없을 때 요원에게 다가오는 빠르기
const HUNT_T: float = 1.2            # 이만큼 찾아도 없으면 발소리를 듣고 안다. 숨어서 기다리는 싸움이 되지 않게 한다
const NEAR: Vector2 = Vector2(150.0, 130.0)     # 이만큼 다가오면 고리를 그린다
const LOSS: float = 0.10             # 함정에 처박혔을 때 깎이는 체력의 몫. 나머지는 요원이 쏘아서 깎는다
const BELLY: float = 36.0            # 등불이 달린 자리(몸 가운데에서 아래로)

# 버릇. 옆으로 ASIDE 만큼은 빠져야 피한 쪽을 본 것으로 친다. 갈 자리까지의 거리는 마지막으로 빠져나간 거리다.
const ASIDE: float = 70.0
const FAR: Vector2 = Vector2(150.0, 420.0)

# 환할 때 몰아치는 박자
const FAST_TRACK_T: float = 0.12
const FAST_LOCK_T: float = 0.54
const FAST_DWELL_T: float = 0.20
const FAST_ABOVE: float = 210.0

# 끝
const LAST_T: float = 1.05           # 비틀거린 뒤 큰 고리가 멈출 때까지
const REEL_T: float = 0.32           # 그 가운데 제자리에서 비틀거리는 시간
const HUG_T: float = 1.0             # 큰 고리가 멈춘 뒤 터질 때까지
const BLAST: float = 250.0           # 터지는 반지름. 큰 고리의 크기와 같다

var stage: DecoyStage = null
var act: int = Act.SEEK
var act_t: float = 0.0               # 지금 하는 일이 끝날 때까지 남은 시간
var blind: bool = false              # 불이 꺼져 있는가
var caught: bool = false             # 요원이 등불에 걸려 있는가
var knows: bool = false              # 칠 자리를 아는가
var known: Vector2 = Vector2.ZERO    # 요원이 있다고 믿는 자리(발밑)
var spot: Vector2 = Vector2.ZERO     # 붉은 고리가 놓인 자리(바닥 위)
var reads: bool = false              # 버릇을 읽는가. DecoyStage 가 켠다
var ways: Array[int] = []            # 요원이 피한 쪽(-1 이나 1). 새것이 뒤에 온다. 둘을 보면 다음을 짚는다
var far: float = 200.0               # 마지막으로 빠져나간 거리
var guess: Vector2 = Vector2.INF     # 버릇으로 짚은 갈 자리(바닥 위)
var quick: int = 0                   # 환할 때 몰아칠 남은 횟수
var lamp: float = 0.0                # 등불의 밝기(0~1)
var lamp_floor: float = 0.0          # 등불이 닿는 바닥
var lamp_half: float = 60.0          # 그 바닥에서 등불의 반너비
var _fresh: bool = false             # 고리가 멈춘 뒤에 새로 알게 된 자리가 있는가
var _hunt: float = 0.0
var _from: Vector2 = Vector2.ZERO    # 떨어지기 시작한 자리
var _shots: int = 0
var _span: float = LOCK_T            # 이번에 고리가 멈춰 있는 시간
var _fooled: bool = false
var _rushed: bool = false            # 몰아치기를 마쳤다
var _ring: _LungeMarker = null
var _mark: DecoyMark = null          # 갈 자리의 점선 고리이거나, 끝의 큰 고리
var _struck: bool = false            # 이번에 떨어지는 몸에 이미 맞았는가
var _ray: PhysicsRayQueryParameters2D = null
var _was: Vector2 = Vector2.INF      # 지난 물리 프레임의 자리
var _pads: Array[Vector3] = []       # 방의 발판. 왼쪽 끝, 오른쪽 끝, 윗면. 낮은 것부터

func _ready() -> void:
	super()
	max_hp = TOUGH
	hp = TOUGH
	# 눈이 진짜 요원이 아니라 믿는 자리를 보게 겉모습을 바꾼다.
	visual.free()
	visual = Looker.new().mount(self, "sentinel")
	_ray = PhysicsRayQueryParameters2D.new()
	_ray.collision_mask = 1

# VEIL 은 덮치려는 적의 윤곽을 주황으로 긋는다(VeilSight).
func veil_is_telegraphing() -> bool:
	return act == Act.LOCK

# 화면에 그려지는 자리. 엔진은 지난 두 물리 프레임 사이 어딘가에 몸을 그리므로, 몸에 붙는 빛과 조준점도 여기에 맞춘다.
func shown_at() -> Vector2:
	return _was.lerp(global_position, Engine.get_physics_interpolation_fraction()) if _was != Vector2.INF else global_position

func _physics_process(delta: float) -> void:
	var p := _find_player() as Player
	_was = global_position
	if dead or p == null:
		return
	_sense(p)
	act_t -= delta
	stall_t = maxf(act_t, 0.0) if act == Act.STUCK else 0.0
	match act:
		Act.SEEK:
			_seek(p, delta)
		Act.TRACK:
			_track(delta)
		Act.LOCK:
			_lock(p, delta)
		Act.HOP:
			_hop(p, delta)
		Act.LAST:
			_last(delta)
		Act.HUG:
			_hug(p)
		_:
			velocity = Vector2.ZERO
			if act_t <= 0.0:
				_let_go()
	_point_ahead()
	_shine(delta)

# ─── 아는 것 ───

func _sense(p: Player) -> void:
	var fired: bool = p.shots_fired != _shots
	_shots = p.shots_fired
	if GameState.is_dead():
		return
	var at: Vector2 = p.global_position
	var was: bool = caught
	caught = blind and lamp > 0.5 and _covers(at + Vector2(0.0, -34.0))
	if not blind or caught:
		_learn(at)
		if caught and not was:
			stage.on_caught()
	elif fired:
		_learn(at)
		stage.on_shot()
	elif was:
		stage.on_slipped()

func _learn(at: Vector2) -> void:
	known = at
	knows = true
	_fresh = true
	_hunt = 0.0

# ─── 버릇 ───

# 다음에 빠질 쪽. 지지난번과 같은 쪽이라고 본다. 같은 쪽으로 두 번 피했으면 그쪽이고, 번갈아 피했으면 다시 그 반대쪽이다.
func lean() -> int:
	return ways[0] if blind and reads and ways.size() == 2 else 0

# 갈 자리를 짚고 점선 고리를 놓는다. 고리가 멈추면 짚은 자리도 멈춘다.
func _point_ahead() -> void:
	if act == Act.SEEK or act == Act.TRACK:
		guess = Vector2.INF
		if knows and lean() != 0:
			var x: float = clampf(known.x + float(lean()) * far, 60.0, stage.host._world_size.x - 60.0)
			if absf(x - known.x) >= RING:
				guess = Vector2(x, floor_under(Vector2(x, known.y)))
	if act == Act.LAST or act == Act.HUG:
		return
	var shown: bool = guess != Vector2.INF and (act == Act.TRACK or act == Act.LOCK)
	if shown and not is_instance_valid(_mark):
		_mark = DecoyMark.new()
		_mark.r = RING
		_mark.lift = HOP_H
		get_parent().add_child(_mark)
	elif not shown and is_instance_valid(_mark):
		_mark.queue_free()
		_mark = null
	if shown:
		_mark.position = guess
		_mark.from = spot

# 있던 자리를 친 순간에 요원이 어느 쪽으로 빠졌는지 본다. 짚은 쪽과 다르면 버릇을 잊고 처음부터 다시 본다.
func _watch_way(p: Player) -> void:
	var gone: float = p.global_position.x - spot.x
	var way: int = 0 if absf(gone) < ASIDE else (1 if gone > 0.0 else -1)
	if way != 0:
		far = clampf(absf(gone), FAR.x, FAR.y)
	if guess == Vector2.INF:
		if way != 0:
			ways.append(way)
			if ways.size() > 2:
				ways.pop_front()
		return
	_fooled = way != ways[0]
	ways.pop_back()
	if _fooled:
		ways.clear()
		stage.on_misread()

# 이 자리에 등불이 닿는가. 밝은 자리는 바닥으로 갈수록 넓어진다.
func _covers(at: Vector2) -> bool:
	var top: float = global_position.y + BELLY
	if at.y < top or at.y > lamp_floor + 6.0:
		return false
	return absf(at.x - global_position.x) <= lerpf(13.0, lamp_half, (at.y - top) / maxf(lamp_floor - top, 1.0))

func _shine(delta: float) -> void:
	var burn: bool = blind and (act == Act.SEEK or act == Act.TRACK or (act == Act.LOCK and act_t > DIVE_T))
	lamp = move_toward(lamp, 1.0 if burn else 0.0, delta / 0.18)
	lamp_floor = floor_under(global_position)
	lamp_half = clampf((lamp_floor - global_position.y - BELLY) * 0.32, 50.0, 110.0)

# ─── 움직임 ───

func _seek(p: Player, delta: float) -> void:
	_sweep_state = 0
	var goal: Vector2
	if knows:
		spot = _aim_for(known)
		goal = _perch(spot)
		_fly(goal, FLY, delta)
	else:
		_hunt += delta
		goal = _perch(Vector2(p.global_position.x, floor_under(p.global_position)))
		_fly(goal, HUNT_V, delta)
		if _hunt >= HUNT_T and not GameState.is_dead():
			_learn(p.global_position)
			stage.on_heard()
	var gap: Vector2 = (goal - global_position).abs()
	if knows and gap.x <= NEAR.x and gap.y <= NEAR.y:
		act = Act.TRACK
		act_t = TRACK_T if quick == 0 else FAST_TRACK_T
		_draw_ring()

func _track(delta: float) -> void:
	_sweep_state = 5
	spot = _aim_for(known)
	var goal: Vector2 = _perch(spot)
	_fly(goal, FLY, delta)
	_ring.global_position = spot
	if absf(goal.x - global_position.x) > NEAR.x * 1.8:
		_drop_ring()                       # 딴 데서 총구의 불빛이 났다. 그리로 간다
		act = Act.SEEK
	elif act_t <= 0.0:
		act = Act.LOCK
		_span = LOCK_T if quick == 0 else FAST_LOCK_T
		act_t = _span
		_fresh = false
		_struck = false
		SfxPlayer.play_at("enemy_sniper_charge", global_position, -4.0, 1.0, "boss_windup")
		lunge_marker.emit(spot)
		stage.on_locked(spot)

func _lock(p: Player, delta: float) -> void:
	_ring.k = clampf(1.0 - act_t / _span, 0.0, 1.0)
	_ring.modulate.a = 1.0
	if act_t > DIVE_T:
		_from = global_position
		_fly(Vector2(spot.x, _perch(spot).y), FLY, delta)
		return
	if _sweep_state != 6:
		_sweep_state = 6
		_from = global_position
		SfxPlayer.play_at("boss_missile_launch", global_position, -2.0, 1.0, "boss_dash")
	var u: float = clampf(1.0 - act_t / DIVE_T, 0.0, 1.0)
	var to: Vector2 = Vector2(spot.x, spot.y - SINK)
	var next: Vector2 = _from.lerp(to, u * u)
	velocity = (next - global_position) / maxf(delta, 0.001)
	_scrape(global_position.y + HULL, next.y + HULL)
	global_position = next
	_bump(p)
	if act_t <= 0.0:
		_slam(p)

# 있던 자리에서 갈 자리로 낮게 건너뛴다.
func _leap() -> void:
	act = Act.HOP
	act_t = HOP_T
	_from = global_position
	_struck = false
	spot = guess
	guess = Vector2.INF
	_draw_ring()
	_ring.modulate.a = 1.0
	SfxPlayer.play_at("boss_missile_launch", global_position, -2.0, 1.25, "boss_dash")

func _hop(p: Player, delta: float) -> void:
	_sweep_state = 6
	var u: float = clampf(1.0 - act_t / HOP_T, 0.0, 1.0)
	_ring.k = u
	var next: Vector2 = _from.lerp(Vector2(spot.x, spot.y - SINK), u) + Vector2(0.0, -4.0 * u * (1.0 - u) * HOP_H)
	velocity = (next - global_position) / maxf(delta, 0.001)
	global_position = next
	if u > 0.6:
		_bump(p)
	if act_t <= 0.0:
		_slam(p)

func _bump(p: Player) -> void:
	if not _struck and (p.global_position + Vector2(0.0, -28.0)).distance_to(global_position) <= HULL:
		_struck = true
		p.take_hit(1, true)

# 믿는 자리에서 어디를 칠까. 보스도 전기가 흐르는 전선은 알아서 비켜 떨어진다. 버릇을 짚고 뛸 때(_leap)만 앞뒤를 가리지 않는다.
func _aim_for(at: Vector2) -> Vector2:
	var x: float = stage.clear_of_wire(Vector2(at.x, floor_under(at)))
	return Vector2(x, floor_under(Vector2(x, at.y)))

# 떨어지다가 발판을 뚫고 지나가면 그 자리에서 불똥이 튄다.
func _scrape(from_y: float, to_y: float) -> void:
	for s in _pads:
		if s.z > from_y and s.z <= to_y and s.z < spot.y - 4.0 and spot.x > s.x - HULL * 0.5 and spot.x < s.y + HULL * 0.5:
			Fx.spark_shower(get_parent(), Vector2(clampf(spot.x, s.x, s.y), s.z), 1.2)

func _slam(p: Player) -> void:
	var again: bool = act == Act.HOP            # 갈 자리까지 뛰어가 친 것인가
	var at: Vector2 = spot
	velocity = Vector2.ZERO
	_drop_ring()
	var hit: bool = p.global_position.distance_to(at) <= RING
	if hit and not _struck:
		p.take_hit(1, true)
	if blind and not again:
		_watch_way(p)
	knows = _fresh
	_hunt = 0.0
	if quick > 0:
		quick -= 1
		_rushed = quick == 0
	var trap: DecoyTrap = stage.trap_at(at)
	if trap != null:
		guess = Vector2.INF
		_crash(trap)
	else:
		SfxPlayer.play_at("bomb_explode", at, -3.0, 1.0 if not again else 0.9, "boss_slam")
		Fx.shockwave(get_parent(), at, RING, Color(1.0, 0.40, 0.26))
		Fx.rubble(get_parent(), at, 1.25)
		Fx.impact(get_parent(), at + Vector2(0.0, -8.0), Vector2.UP, Fx.Mat.METAL, Color.WHITE, 2.0)
		if guess != Vector2.INF:
			_leap()
		else:
			_sweep_state = 7
			act = Act.DWELL
			if quick > 0 or _rushed:
				act_t = FAST_DWELL_T
			elif again and _fooled:
				act_t = FOOL_T
			else:
				act_t = DWELL_T * (1.0 if hp * 2 > max_hp else HASTE)
	lunge_slam.emit(at)
	stage.on_slammed(at, hit or _struck, trap, again)

# 함정 위를 쳤다. 체력이 몫으로 깎이고, 한동안 그 자리에서 움직이지 못한다. 마지막 한 발은 늘 요원의 몫으로 남긴다.
func _crash(trap: DecoyTrap) -> void:
	_sweep_state = 0
	act = Act.STUCK
	act_t = STUCK_T
	stall_t = STUCK_T
	if trap.kind == DecoyTrap.Kind.DECK:
		global_position.y = trap.position.y + HANG
	trap.fire(STUCK_T, self)
	_wound(mini(int(round(float(max_hp) * LOSS)), hp - 1))
	crashed.emit(trap)

func _let_go() -> void:
	act = Act.SEEK
	_sweep_state = 0
	if _rushed:
		_rushed = false
		stage.on_rushed()

# 불이 들어왔다. 요원이 보이니 짚을 것이 없다. times 번 몰아친다.
func see_again(times: int) -> void:
	blind = false
	quick = times
	guess = Vector2.INF
	ways.clear()

# 불이 나갔다. 보이던 요원이 사라져 잠깐 멈칫한다. 바닥에 박혀 있거나 처박혀 있으면 그대로 둔다.
func go_blind() -> void:
	blind = true
	quick = 0
	_rushed = false
	_fresh = true
	if act in [Act.DWELL, Act.STUCK, Act.LAST, Act.HUG]:
		return
	_drop_ring()
	_sweep_state = 0
	act = Act.DAZE
	act_t = DAZE_T

# 구간의 처음으로 되돌린다.
func put_back(at: Vector2, left: int, in_dark: bool) -> void:
	_drop_ring()
	global_position = at
	velocity = Vector2.ZERO
	hp = left
	_look_worn()
	blind = in_dark
	knows = false
	caught = false
	_fresh = false
	_hunt = 0.0
	lamp = 0.0
	stall_t = 0.0
	_heat = 0
	quick = 0
	_rushed = false
	guess = Vector2.INF
	ways.clear()
	_let_go()
	_was = at
	reset_physics_interpolation()

func _fly(to: Vector2, top: float, delta: float) -> void:
	var want: Vector2 = ((to - global_position) * 5.5).limit_length(top)
	velocity = velocity.lerp(want, 1.0 - exp(-8.0 * delta))
	move_and_slide()

# 칠 자리의 위에서 기다릴 곳. 발판과 겹치면 그 밑으로 내려오거나, 밑이 좁으면 그 위로 올라간다. 낮은 발판 밑을 노릴 때에도
# 늘 높이 떠서 내려다보고, 떨어질 때 발판을 뚫고 지나간다. 요원의 머리 바로 위에 붙어 있으면 고리도 요원도 몸에 가린다.
func _perch(at: Vector2) -> Vector2:
	if _pads.is_empty():
		_pads = stage.host.dark._tops()
		_pads.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z > b.z)
	var y: float = at.y - (ABOVE if quick == 0 else FAST_ABOVE)
	for s in _pads:                    # 낮은 발판부터 본다
		if s.z > at.y - 4.0 or at.x < s.x - HULL or at.x > s.y + HULL or absf(y - s.z) > HULL + 22.0:
			continue
		if at.y - s.z - HULL >= LOWEST:
			y = s.z + HULL
			break
		y = s.z - HULL - 26.0
	return Vector2(clampf(at.x, 110.0, stage.host._world_size.x - 110.0), maxf(y, 110.0))

# 발밑의 바닥. 발판의 끝에 걸쳐 서 있을 때도 그 발판을 찾게 좌우로도 잰다.
func floor_under(at: Vector2) -> float:
	var best: float = stage.host.GROUND_Y
	for dx: float in [0.0, -11.0, 11.0]:
		_ray.from = at + Vector2(dx, -10.0)
		_ray.to = Vector2(at.x + dx, stage.host.GROUND_Y + 4.0)
		var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(_ray)
		if not hit.is_empty():
			var top: Vector2 = hit["position"]
			best = minf(best, top.y)
	return best

# ─── 끝 ───

# 체력이 다했다. 비틀거리다가, 요원이 있다고 믿는 자리로 날아와 끌어안고 터진다.
func _begin_last() -> void:
	_drop_ring()
	guess = Vector2.INF
	if is_instance_valid(_mark):
		_mark.queue_free()
	act = Act.LAST
	act_t = LAST_T
	stall_t = 0.0
	_sweep_state = 0
	velocity = Vector2.ZERO
	self_destruct_active = true
	self_destruct_t = 1.2
	if not knows:
		_learn((_find_player() as Node2D).global_position)
	stage.on_last()
	_mark = DecoyMark.new()
	_mark.big = true
	_mark.r = BLAST
	_mark.position = Vector2(known.x, floor_under(known))
	get_parent().add_child(_mark)

func _last(delta: float) -> void:
	self_destruct_t += delta * 1.4
	spot = Vector2(known.x, floor_under(known))
	_mark.position = spot
	var goal := Vector2(spot.x, spot.y - 240.0)
	if act_t > LAST_T - REEL_T:
		velocity = velocity.lerp(Vector2(0.0, 40.0), 1.0 - exp(-6.0 * delta))
		move_and_slide()
		return
	_fly(goal, 760.0, delta)
	if act_t <= 0.0 and absf(goal.x - global_position.x) <= 100.0:
		act = Act.HUG
		act_t = HUG_T
		_from = global_position
		SfxPlayer.play_at("boss_self_destruct_alarm", global_position, 0.0, 1.15)
		stage.on_hug()

func _hug(p: Player) -> void:
	var u: float = clampf(1.0 - act_t / HUG_T, 0.0, 1.0)
	self_destruct_t = 3.0 + 1.2 * u
	_mark.k = u
	velocity = Vector2.ZERO
	var v: float = clampf(u / 0.32, 0.0, 1.0)
	global_position = _from.lerp(Vector2(spot.x, spot.y - SINK - 4.0), v * v)
	if act_t <= 0.0:
		_mark.queue_free()
		stage.on_burst(spot, p.global_position.distance_to(spot) <= BLAST)
		_die()

# ─── 붉은 고리 ───

func _draw_ring() -> void:
	_drop_ring()
	_ring = _LungeMarker.new()
	_ring.boss_ref = self
	_ring.modulate.a = 0.55
	_ring.z_index = 4
	_ring.position = spot
	get_parent().add_child(_ring)
	_ring.reset_physics_interpolation()

func _drop_ring() -> void:
	if is_instance_valid(_ring):
		_ring.queue_free()
	_ring = null

# ─── 체력 ───

func take_damage(amount: int, _from_dir: int = 0) -> void:
	if dead or stage.falling:
		return
	if hp <= 0:
		_flash_hit()                       # 이미 끝 장면이다. 쏜 자리로 불러들이는 데만 쓰인다
		return
	var open: bool = act == Act.STUCK
	SfxPlayer.play_at("boss_hurt", global_position, 2.0 if open else 0.0, 1.22 if open else 1.0)
	_flash_hit()
	if open:
		Fx.impact(get_parent(), global_position + Vector2(0.0, -14.0), Vector2.UP, Fx.Mat.METAL, Color(1.0, 0.82, 0.55), 2.4)
	_wound(amount * (OPEN_MUL if open else 1))

func _wound(amount: int) -> void:
	hp = maxi(0, hp - amount)
	_look_worn()
	if hp <= 0:
		_begin_last()

# 갑옷이 깨진 정도(SentinelRig 가 phase 로 고른다).
func _look_worn() -> void:
	var left: float = float(hp) / float(max_hp)
	phase = 1 if left > 0.66 else (2 if left > 0.33 else 3)

func _die() -> void:
	if dead:
		return
	dead = true
	lamp = 0.0
	velocity = Vector2.ZERO
	_drop_ring()
	SfxPlayer.play_at("boss_death", global_position)
	killed.emit(global_position)

# 눈이 믿는 자리를 따라가는 겉모습. 아는 자리가 없으면 바로 밑을 두리번거린다. 버릇을 짚었으면 갈 자리를 곁눈질한다.
class Looker extends SentinelRig:
	func _watch(dt: float) -> void:
		var b := host as DecoyBoss
		var to := Vector2(0.55 * sin(clock * 2.6), 0.75)
		if b.guess != Vector2.INF and b.act == Act.LOCK:
			to = (b.guess + Vector2(0.0, -28.0) - global_position) / 240.0
		elif b.knows:
			to = (b.known + Vector2(0.0, -28.0) - global_position) / 240.0
		to = to.limit_length(1.0)
		_look = _look.lerp(to, 1.0 - exp(-7.0 * dt)) if dt > 0.0 else to
