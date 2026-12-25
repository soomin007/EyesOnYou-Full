class_name FinalBare
extends AnimatableBody2D

# 셋째 장의 보스. 가면도 손도 잃은 머리가 실을 타고 불 꺼진 방을 날아다닌다. 요원의 줄에 나와 있으므로 언제나 맞는다.
#   DRIFT 실에 매달려 다음 자리로 건너간다      LOOK 타는 눈으로 방을 비춘다. 빛에 오래 들면 쏜다
#   MARK → SWOOP 날아올 길을 흐리게 긋고, 길이 요원을 따라다니다 굳으면 그 길로 덮친다      STRING 두 층에 실을 건다
# 요원이 HITS 번 맞힐 때마다 VEIL 이 빼앗은 장치로 그 자리를 친다.

enum Act { COME, DRIFT, LOOK, MARK, SWOOP, STRING, REEL, FALL, AWAY }

const R: float = 62.0                    # 맞는 몸의 반지름
const PERCHES: Array[Vector2] = [Vector2(190, 200), Vector2(420, 236), Vector2(640, 178), Vector2(860, 236), Vector2(1090, 200)]
const HITS: int = 4
const BLAST: int = 12                    # 장치에 맞았을 때
const DRIFT_T: Array[float] = [0.75, 0.55]        # 앞 절반과 뒤 절반. 뒤 절반에서는 덮치기도 두 번 잇달아 한다
const LOOK_T: float = 2.0
const BEAM: float = 620.0                # 빛이 닿는 거리
const HALF: float = 0.20                 # 빛의 반각(라디안)
const TURN: float = 1.7                  # 눈을 돌리는 빠르기(라디안/초)
const SEEN: float = 0.40                 # 이만큼 빛 속에 있으면 쏜다
const MARK_T: Array[float] = [0.80, 0.66]
const FIX: float = 0.25                  # 덮치기 전에 길이 굳어 있는 시간
const FAST: float = 940.0
const SHOT: float = 560.0                # 눈에서 쏘는 탄의 빠르기
const ROUND: Array[int] = [Act.LOOK, Act.MARK, Act.STRING, Act.MARK]

var stage: FinalStage = null
var boss: FinalBoss = null
var act: int = Act.COME
var t: float = 0.0
var eye_a: float = PI * 0.5              # 눈이 비추는 쪽
var beam: float = 0.0                    # 빛의 세기(0~1)
var lit: float = 0.0                     # 요원이 빛 속에 있은 시간
var hits: int = 0                        # 이번에 모은 맞은 횟수
var flash: float = 0.0
var lines: Array[Vector3] = []
var anchor: Vector2 = Vector2(640.0, -20.0)      # 매달린 실의 위쪽 끝
var path: Array[Vector2] = []            # 덮칠 길의 세 점
var _from: Vector2 = Vector2.ZERO
var _to_at: Vector2 = Vector2.ZERO
var _perch: int = 2
var _step: int = 0
var _aim: FinalAim = null
var _struck: bool = false
var _span: float = 1.0
var _shots: int = 0
var _shot_t: float = 0.0
var _shot_at: Vector2 = Vector2.ZERO
var _shot_v: Vector2 = Vector2.ZERO      # 쏘기로 한 순간 요원이 걷던 빠르기. 뒤의 탄일수록 걷는 앞쪽을 겨눈다
var _blast_t: float = -1.0
var _last: FinalWork = null
var _live: bool = false
var _locked: bool = false
var _more: int = 0                       # 이어서 더 덮칠 횟수
var _bump: float = 0.0

func _ready() -> void:
	sync_to_physics = false
	collision_layer = 0
	collision_mask = 0
	var c := CollisionShape2D.new()
	var s := CircleShape2D.new()
	s.radius = R
	c.shape = s
	add_child(c)
	z_index = 1
	global_position = Vector2(640.0, 170.0)

# 두 눈이 보이는 자리. 가짜 클리어 화면의 두 줄이 여기로 와서 눈이 된다.
func eyes() -> Array[Vector2]:
	return [global_position + Vector2(-18.0, 4.0), global_position + Vector2(18.0, 4.0)]

func come(again: bool) -> void:
	act = Act.COME
	t = 0.0
	if again:
		t = 10.0
	_aim = FinalAim.new()
	_aim.player = stage.agent()
	_aim.target = self
	stage.host.add_child(_aim)

func fight() -> void:
	_live = true
	collision_layer = 4
	add_to_group("boss_hittable")
	_go_drift()

func _exit_tree() -> void:
	if is_instance_valid(_aim):
		_aim.queue_free()

# 다 깎였다. 실이 끊겨 바닥으로 떨어진다.
func fall_down() -> void:
	_live = false
	collision_layer = 0
	remove_from_group("boss_hittable")
	lines.clear()
	path.clear()
	act = Act.FALL
	t = 0.0
	_from = global_position
	if is_instance_valid(_aim):
		_aim.queue_free()

func take_damage(amount: int, _from_dir: int = 0) -> void:
	flash = 1.0
	hits += 1
	boss.hurt(amount, global_position, false)
	if hits >= HITS and _live and not stage.scene:
		_call_in()

# VEIL 이 빼앗은 장치로 친다. 같은 장치를 잇달아 쓰지 않는다.
func _call_in() -> void:
	var order: Array[FinalWork] = [stage.steam, stage.spark, stage.gun, stage.train]
	for w in order:
		if w != _last and w.fire_at(global_position):
			_last = w
			hits = 0
			_blast_t = 0.16
			return
	if _last != null and _last.fire_at(global_position):
		hits = 0
		_blast_t = 0.16

func _physics_process(delta: float) -> void:
	if stage.falling:
		return
	t += delta
	flash = maxf(0.0, flash - delta * 6.0)
	if _blast_t >= 0.0:
		_blast_t -= delta
		if _blast_t < 0.0 and _live:
			_blast()
	if act != Act.LOOK:
		beam = move_toward(beam, 0.0, delta * 5.0)
		lit = 0.0
	match act:
		Act.COME:
			var u: float = stage.clock()
			global_position = Vector2(640.0 + 10.0 * sin(u), 176.0 + 6.0 * sin(u * 1.7))
		Act.DRIFT:
			_drift()
		Act.LOOK:
			_look(delta)
		Act.MARK:
			_mark()
		Act.SWOOP:
			_swoop()
		Act.STRING:
			_string()
		Act.REEL:
			# 맞은 자리에서 위로 튕겨 올라가 실에 매달려 흔들린다. 요원의 코앞에 머물지 않는다.
			var k: float = 1.0 - pow(1.0 - clampf(t / 0.5, 0.0, 1.0), 3.0)
			global_position = _from.lerp(Vector2(_from.x, minf(_from.y, 196.0)), k) + Vector2(30.0 * sin(t * 15.0) * exp(-t * 3.4), 0.0)
			if t >= 0.9:
				_go_drift()
		Act.FALL:
			var u: float = clampf(t / 0.8, 0.0, 1.0)
			global_position = Vector2(lerpf(_from.x, 640.0, u), lerpf(_from.y, FinalStage.FLOOR - 44.0, u * u))
	_fire(delta)
	if _live and act != Act.SWOOP and _bump <= 0.0 and _touches(R - 6.0):      # 덮칠 때가 아니면 부딪혀도 다치지 않고 밀려날 뿐이다
		_bump = 0.3
		stage.toss(_push() * 0.7, 0.16)
	_bump = maxf(0.0, _bump - delta)

func _touches(r: float) -> bool:
	var f: Rect2 = stage.frame()
	var near := Vector2(clampf(global_position.x, f.position.x, f.end.x), clampf(global_position.y, f.position.y, f.end.y))
	return near.distance_to(global_position) <= r

func _push() -> Vector2:
	return Vector2(380.0 * signf(stage.feet().x - global_position.x + 0.01), -260.0)

func _blast() -> void:
	flash = 1.0
	boss.hurt(BLAST, global_position, true)
	Fx.explosion(stage.host, global_position, 90.0, Color(0.7, 0.95, 1.0))
	stage.quake(9.0, 0.3)
	stage.freeze(0.05, 0.5, 0.1)
	if stage.scene:
		return
	lines.clear()
	path.clear()
	act = Act.REEL
	t = 0.0
	_from = global_position

# ─── 건너가기 ───

# 다음 자리. 요원의 머리 바로 위는 피하고, 비스듬히 내려다볼 수 있는 자리를 고른다.
func _go_drift() -> void:
	act = Act.DRIFT
	t = 0.0
	_from = global_position
	var best: int = _perch
	var score: float = INF
	for i in PERCHES.size():
		if i == _perch:
			continue
		var s: float = absf(absf(PERCHES[i].x - stage.feet().x) - 330.0) + (140.0 if absf(PERCHES[i].x - global_position.x) > 520.0 else 0.0)
		if s < score:
			score = s
			best = i
	_perch = best
	_to_at = PERCHES[best]
	anchor = Vector2((_from.x + _to_at.x) * 0.5, -20.0)
	SfxPlayer.play_at("boss_sweep", global_position, -8.0, 1.6, "boss_drift")      # 자리를 옮길 뿐이다. 덮칠 때의 자막("보스가 돌진함")이 여기에서 뜨면 안 된다

# 남은 체력이 이 장의 절반 밑으로 내려갔는가.
func _late() -> bool:
	return boss.hp - FinalRun.hp_out() < (FinalRun.hp_in() - FinalRun.hp_out()) / 2

func _drift() -> void:
	var u: float = clampf(t / DRIFT_T[1 if _late() else 0], 0.0, 1.0)
	var k: float = smoothstep(0.0, 1.0, u)
	global_position = _from.lerp(_to_at, k) + Vector2(0.0, 78.0 * sin(k * PI))
	if u >= 1.0:
		act = ROUND[_step % ROUND.size()]
		_step += 1
		t = 0.0
		_from = global_position
		if act == Act.MARK:
			_more = 1 if _late() else 0
			_plan()
		elif act == Act.STRING:
			_plan_lines()
		elif act == Act.LOOK:
			eye_a = PI * 0.5
			lit = 0.0

func _hover() -> void:
	global_position = _from + Vector2(9.0 * sin(t * 2.4), 6.0 * sin(t * 3.7))

# ─── 비추기 ───

func _look(delta: float) -> void:
	_hover()
	beam = move_toward(beam, 1.0, delta * 4.0)
	var d: Vector2 = stage.feet() + Vector2(0.0, -28.0) - global_position
	eye_a = rotate_toward(eye_a, d.angle(), TURN * delta)
	if beam > 0.8 and sees():
		if lit <= 0.0:
			SfxPlayer.play_at("eye_gaze", global_position, 0.0, 1.0, "boss_windup")      # 눈길이 닿은 때부터 쏘기 직전까지 높아진다
		lit += delta
	else:
		lit = maxf(0.0, lit - delta * 1.5)
	if lit >= SEEN:
		lit = 0.0
		_shots = 4
		_shot_t = 0.16
		_shot_at = stage.feet() + Vector2(0.0, -28.0)
		_shot_v = Vector2(stage.agent().velocity.x, 0.0)
		SfxPlayer.play_at("light_clunk", global_position, 2.0, 1.6, "boss_lock")
	if t >= LOOK_T and _shots <= 0:
		_go_drift()

# 요원이 빛 속에 있는가. 발판에 가리면 아니다.
func sees() -> bool:
	var at: Vector2 = stage.feet() + Vector2(0.0, -28.0)
	var d: Vector2 = at - global_position
	if d.length() > BEAM or absf(angle_difference(eye_a, d.angle())) > HALF:
		return false
	var q := PhysicsRayQueryParameters2D.create(global_position, at, 1)
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()

# 남은 탄이 left 발일 때 쏘는 탄이 겨누는 점.
func aim_of(left: int) -> Vector2:
	return _shot_at + _shot_v * 0.17 * float(4 - left)

func _fire(delta: float) -> void:
	if _shots <= 0:
		return
	_shot_t -= delta
	if _shot_t > 0.0:
		return
	var b := EnemyBullet.new()
	b.velocity = global_position.direction_to(aim_of(_shots)) * SHOT
	_shots -= 1
	_shot_t = 0.13
	b.lifetime = 2.0
	b.position = global_position + b.velocity.normalized() * 40.0
	stage.host.add_child(b)
	SfxPlayer.play_at("enemy_patrol_fire", global_position, 0.0, 1.3, "drone_fire")

# ─── 덮치기 ───

func _plan() -> void:
	_locked = false
	_lay()
	SfxPlayer.play_at("plug_in", global_position, -4.0, 1.3, "boss_windup")      # 던진 케이블이 0.23초 만에 날아가 걸린다. 장치에 꽂히는 플러그와 같은 소리다

# 지금 자리에서 요원을 지나 반대쪽 위로 빠지는 길.
func _lay() -> void:
	var a: Vector2 = _from
	var hit: Vector2 = stage.feet() + Vector2(0.0, -30.0)
	hit.y = minf(hit.y, FinalStage.FLOOR - R + 14.0)
	var c := Vector2(clampf(hit.x + (hit.x - a.x) * 0.9, 110.0, 1170.0), 190.0)
	path = [a, hit * 2.0 - (a + c) * 0.5, c]
	var far: float = 0.0
	var was: Vector2 = a
	for i in 12:
		var p: Vector2 = on_path(float(i + 1) / 12.0)
		far += was.distance_to(p)
		was = p
	_span = far / FAST

func on_path(u: float) -> Vector2:
	return path[0].lerp(path[1], u).lerp(path[1].lerp(path[2], u), u)

func mark_t() -> float:
	return MARK_T[1 if _late() else 0]

# 길이 굳었는가. 굳은 다음에는 요원이 움직여도 길이 그대로다.
func fixed() -> bool:
	return act == Act.SWOOP or (act == Act.MARK and t >= mark_t() - FIX)

func _mark() -> void:
	if not fixed():
		_lay()
	elif not _locked:
		_locked = true
		SfxPlayer.play_at("light_clunk", global_position, 0.0, 1.35, "boss_lock")
	var u: float = clampf(t / mark_t(), 0.0, 1.0)
	global_position = _from + (path[0] - path[1]).normalized() * 30.0 * sin(u * PI * 0.5)
	if u >= 1.0:
		act = Act.SWOOP
		t = 0.0
		_struck = false
		SfxPlayer.play_at("head_swoop", global_position, 0.0, 1.0, "boss_dash")

func _swoop() -> void:
	var u: float = clampf(t / _span, 0.0, 1.0)
	global_position = on_path(u)
	anchor = Vector2(on_path(0.5).x, -20.0)
	if not _struck and _touches(R - 8.0):
		_struck = true
		stage.strike(_push(), 0.25, true)
	if u >= 1.0:
		path.clear()
		if _more > 0:
			_more -= 1
			act = Act.MARK
			t = 0.0
			_from = global_position
			_plan()
			return
		_perch = 0
		for i in PERCHES.size():
			if absf(PERCHES[i].x - global_position.x) < absf(PERCHES[_perch].x - global_position.x):
				_perch = i
		_go_drift()

# ─── 두 층에 걸기 ───

# 요원이 선 층과, 거기서 두 층 떨어진 곳에 건다. 바로 위층에 걸면 뛰어서 줄을 넘는 몸이 그 줄에 닿아 피할 길이 없다.
func _plan_lines() -> void:
	var one: Vector3 = stage.line_at()
	var y2: float = one.z - 192.0 if one.z > FinalStage.HIGH else one.z + 192.0
	lines = [one, Vector3(0.0 if y2 > FinalStage.LOW else FinalStage.WALL, 1280.0 if y2 > FinalStage.LOW else 1280.0 - FinalStage.WALL, y2)]
	_struck = false
	SfxPlayer.play("thread_line", 0.0, 1.0, "boss_windup")

func string_k() -> Vector2:
	if lines.is_empty() or act != Act.STRING:
		return Vector2.ZERO
	return Vector2(clampf(t / 0.15, 0.0, 1.0), 1.0 if t >= FinalHand.DIM_T and t < FinalHand.DIM_T + FinalHand.BURN_T else 0.0)

func _string() -> void:
	_hover()
	if t >= FinalHand.DIM_T and t < FinalHand.DIM_T + FinalHand.BURN_T:
		if t - get_physics_process_delta_time() < FinalHand.DIM_T:
			SfxPlayer.play("thread_burn")
			stage.quake(3.0, 0.2)
		var r: Rect2 = stage.frame()
		for l in lines:
			if not _struck and l.z > r.position.y + 4.0 and l.z < r.end.y - 2.0:
				_struck = stage.strike(Vector2(160.0 * float(-stage.agent().facing), -300.0), 0.2, true)
	if t >= FinalHand.DIM_T + FinalHand.BURN_T + 0.25:
		lines.clear()
		_go_drift()

# ─── 네모로 그린 모습 ───

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	draw_set_transform(-global_position)
	if act != Act.FALL:
		draw_line(anchor if act in [Act.DRIFT, Act.SWOOP] else Vector2(global_position.x, -20.0), global_position, Color(FinalWork.VIOLET, 0.8), 2.0)
	if path.size() == 3 and act == Act.MARK:
		var pts := PackedVector2Array()
		for i in 25:
			pts.append(on_path(float(i) / 24.0))
		draw_polyline(pts, Color(FinalWork.VIOLET, 0.95 if fixed() else 0.35 * clampf(t / 0.2, 0.0, 1.0)), 5.0 if fixed() else 2.0, true)
	var k: Vector2 = string_k()
	for l in lines:
		if k.y > 0.0:
			draw_line(Vector2(l.x, l.z), Vector2(l.y, l.z), Color(0.95, 0.85, 1.0), 6.0)
		else:
			draw_line(Vector2(l.x, l.z), Vector2(l.y, l.z), Color(FinalWork.VIOLET, 0.6 * k.x), 1.8)
	if beam > 0.01:
		var pts := PackedVector2Array([global_position])
		var space := get_world_2d().direct_space_state
		for i in 21:
			var a: float = eye_a - HALF + 2.0 * HALF * float(i) / 20.0
			var end: Vector2 = global_position + Vector2(cos(a), sin(a)) * BEAM
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, end, 1))
			pts.append(hit["position"] if not hit.is_empty() else end)
		draw_colored_polygon(pts, Color(0.80, 0.55, 1.0, 0.24 * beam + 0.22 * clampf(lit / SEEN, 0.0, 1.0)))
	draw_circle(global_position, R + 10.0, Color(0.16, 0.12, 0.22).lerp(Color.WHITE, 0.6 * flash))
	for s: float in [-1.0, 1.0]:
		draw_circle(global_position + Vector2(18.0 * s, 4.0), 7.0, Color(0.85, 0.6, 1.0))
