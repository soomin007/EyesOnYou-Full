class_name NightStolen
extends Node2D

# 남이 빼앗아 간 윤곽(통제실 복도의 첫 방). 어두운 방의 거짓 윤곽(NightForged)에 주인을 붙인 것이다.
#
#   누군가 VEIL 이 경비에게 그어 준 윤곽을 떼어다 아무도 없는 자리에 세워 두었다. 그래서 몸 없는 윤곽과 윤곽 없는 몸이 짝을 이룬다.
#   요원은 총알이나 손전등이나 제 몸으로 거짓을 찢는다. 그러면 윤곽이 실처럼 풀려 제 주인에게 돌아가 감긴다.
#   되찾은 윤곽은 VEIL 이 놓치지 않으므로, 그 경비는 그때부터 앞에서 쏘아도 한 발에 쓰러지고("marked", NightRules.fells)
#   총알이 닿는 데까지 멀리서도 겨눠 준다("sure_to", VeilAim).
#   총으로 찢으면 주인들은 총소리가 난 자리로 달려온다("haste", EnemyBehavior). 손전등이나 몸으로 찢으면 소리가 없으므로 그 자리에 그대로 있다.
#
# 맵 자료에서는 거짓 윤곽("forged")에 "of": [주인인 경비의 순서, ...] 를 적는다. 하나도 없으면 이 노드도 없다(StageNight.open_room).
# 찢기는 것을 알아채고 그리는 일을 모두 여기서 하고, 사라진 거짓을 치우는 일만 StageNight._tear 에 맡긴다.

const REACH: Vector2 = Vector2(22.0, 34.0)      # 총알이 거짓의 가운데에서 이만큼 안을 지나면 찢긴다(StageNight._tear 와 같다)
const BURST: float = 44.0            # 요원이 몸으로 뚫는 거리
const SURE: float = 465.0            # 되찾은 윤곽을 겨눠 주는 거리. 총알은 495 까지 간다
const HASTE: float = 2.0             # 총으로 찢으면 그 주인이 총소리가 난 자리로 달려온다. 살피러 걷는 빠르기의 배수
const MID: Vector2 = Vector2(0.0, -27.0)
const FLY: float = 0.17              # 실의 한 점이 주인에게 가 닿는 시간
const UNWIND: float = 0.10           # 실의 앞끝이 떠난 뒤 뒤끝이 떠나기까지
const WRAP: float = 0.26             # 감긴 실이 진짜 윤곽에 자리를 내주고 사라지는 시간
const POP: float = 0.07              # 찢기는 순간 거짓의 속이 하얗게 차는 시간
const SHRED: float = 0.52            # 찢긴 조각이 떨어져 사라지는 시간
const FALL: float = 520.0
const PIECE: int = 4                 # 조각 하나가 가진 윤곽의 점
const IN_VIEW: float = 520.0         # 바라보는 쪽으로 화면에 들어오는 거리

# 서 있는 경비의 윤곽. 오른쪽을 본다. 자리는 발밑에서 잰다. 게임 화면에 그어진 줄의 한가운데를 고르게 뽑았다.
const SHAPE: Array[Vector2] = [
	Vector2(4.2, -53.0), Vector2(6.5, -51.1), Vector2(8.2, -48.7), Vector2(9.2, -46.0), Vector2(8.0, -43.3), Vector2(7.7, -40.3), Vector2(9.7, -38.2),
	Vector2(10.2, -35.4), Vector2(10.6, -32.4), Vector2(11.0, -29.4), Vector2(12.7, -27.0), Vector2(15.0, -25.2), Vector2(17.9, -24.5),
	Vector2(19.5, -22.4), Vector2(19.2, -19.7), Vector2(16.7, -19.0), Vector2(14.1, -20.2), Vector2(11.3, -20.2), Vector2(8.8, -18.9),
	Vector2(7.7, -16.2), Vector2(8.1, -13.3), Vector2(8.5, -10.3), Vector2(8.5, -7.2), Vector2(10.0, -4.7), Vector2(12.2, -2.9), Vector2(13.1, -0.2),
	Vector2(10.8, 1.2), Vector2(7.8, 1.6), Vector2(5.0, 1.6), Vector2(2.0, 1.2), Vector2(-0.9, 1.6), Vector2(-3.9, 1.2), Vector2(-6.9, 1.6),
	Vector2(-9.6, 0.7), Vector2(-9.8, -2.1), Vector2(-9.0, -4.9), Vector2(-7.3, -7.3), Vector2(-6.4, -10.0), Vector2(-4.8, -12.5), Vector2(-4.4, -15.4),
	Vector2(-6.3, -17.8), Vector2(-7.6, -20.3), Vector2(-8.3, -23.1), Vector2(-8.7, -26.1), Vector2(-10.7, -27.9), Vector2(-11.2, -30.9),
	Vector2(-10.8, -33.8), Vector2(-10.6, -36.9), Vector2(-9.4, -39.5), Vector2(-9.4, -42.6), Vector2(-9.4, -45.7), Vector2(-9.0, -48.4),
	Vector2(-6.0, -48.6), Vector2(-4.0, -50.7), Vector2(-1.9, -52.7), Vector2(1.1, -53.0)
]

var night: StageNight = null
var known: bool = false              # VEIL 이 거짓이 섞인 것을 아는가. 하나가 찢긴 뒤로는 거짓을 겨누지 않으므로 요원이 알아보고 쏜다
var _of: Dictionary = {}             # 거짓의 순서 -> 주인들의 순서
var _under: Dictionary = {}          # 주인의 순서 -> 가려 둔 경비. 쓰러졌다가 다시 시작하면 새로 세운 몸이므로 다시 가린다
var _runs: Dictionary = {}           # 주인의 순서 -> 총소리를 듣고 달려오는 경비
var _shot_at: Vector2 = Vector2.ZERO # 요원이 마지막으로 쏜 자리
var _threads: Array = []             # 돌아가는 실 [거짓의 발밑, 거짓이 보던 쪽, 주인의 순서, 주인, 지난 시간, 가 닿았는가, 마지막 자리, 마지막 쪽]
var _bits: Array = []                # 찢긴 조각 [자리, 점들, 빠르기, 도는 빠르기, 각, 지난 시간]
var _pops: Array = []                # 방금 찢긴 거짓 [발밑, 보던 쪽, 지난 시간, 총알이 지나간 높이]
var _torn: float = -INF              # 마지막으로 찢은 때
var _calm: float = 0.0               # 다음에 화면을 멈칫할 수 있기까지. 셋을 이어 찢을 때 뚝뚝 끊기지 않게 한다
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()

# 주인이 있는 거짓이 하나라도 있으면 세운다.
static func lay(owner_: StageNight, guards: Array) -> NightStolen:
	var out: NightStolen = null
	for i in guards.size():
		var d: Dictionary = guards[i]
		if d.has("of"):
			if out == null:
				out = NightStolen.new()
				out.night = owner_
			out._of[i] = d["of"]
	if out != null:
		owner_.host.add_child(out)
	return out

func _ready() -> void:
	name = "NightStolen"
	z_index = 6
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = glow
	_dice.seed = 7

func _at(i: int) -> Enemy:
	var e: Enemy = night._guards[i] as Enemy if is_instance_valid(night._guards[i]) else null
	return null if e == null or e.dead else e

# StageNight.tick 이 _tear 보다 먼저 부른다.
func tick(delta: float, p: Player) -> void:
	_calm = maxf(0.0, _calm - delta)
	_call_in()
	for i: int in _of:
		var fake: Enemy = _at(i)
		var up: bool = fake != null and float(fake.get_meta("forged", 1.0)) <= 0.0
		if up:
			fake.set_meta("sway", _sway(i))
			if known:
				fake.set_meta("known", true)
			var by: Vector2 = _touched(fake, p, delta)
			if is_finite(by.x):
				_rip(i, fake, p, by.x, by.y > 0.0)
				up = false
		for k: int in _of[i]:
			var who: Enemy = _at(k)
			if who == null or _under.get(k) == who:
				continue
			_under[k] = who
			_threads = _threads.filter(func(th: Array) -> bool: return int(th[2]) != k)
			if up:
				who.set_meta("no_marker", true)
			else:
				_mark(who)
	for th: Array in _threads:
		th[4] += delta
		var who: Enemy = th[3] if is_instance_valid(th[3]) else null
		if who != null and not who.dead:
			th[6] = who.global_position
			th[7] = who.dir
		if not th[5] and float(th[4]) >= FLY + UNWIND:
			th[5] = true
			_land(who, th[6])
	_threads = _threads.filter(func(th: Array) -> bool: return float(th[4]) < FLY + UNWIND + WRAP)
	for b: Array in _bits:
		b[5] += delta
		b[2] += Vector2(0.0, FALL * delta)
		b[0] += (b[2] as Vector2) * delta
		b[4] += float(b[3]) * delta
	_bits = _bits.filter(func(b: Array) -> bool: return float(b[5]) < SHRED)
	for q: Array in _pops:
		q[2] += delta
	_pops = _pops.filter(func(q: Array) -> bool: return float(q[2]) < POP * 2.0)
	queue_redraw()

# 요원이 쐈다(StageNight.on_shot).
func on_shot(at: Vector2) -> void:
	_shot_at = at

# 총으로 들통난 경비는 총소리가 난 자리로 달려온다. 뒤이어 나는 소리(총알이 박히는 소리, 동료가 쓰러지는 소리)에는 멈칫하지도 새지도 않는다.
func _call_in() -> void:
	for k: int in _runs:
		var who: Enemy = _at(k)
		if who == null or who != _runs[k]:
			continue
		var s: EnemySenses = who.senses
		s.grief_at = _shot_at
		if s.seeking() and s.look_t < 0.0:
			s.seek_at = _shot_at
			s.grief_t = -1.0

# 찢기지 않은 거짓이 떨리는 정도. 늘 조금 떨리다가 이따금 크게 어긋난다.
func _sway(i: int) -> float:
	var t: float = night._t * 0.83 + float(i) * 0.37
	var beat: float = fmod(t, 1.0)
	return 0.10 + (0.50 if beat < 0.10 else (0.32 if beat > 0.22 and beat < 0.27 else 0.0))

# 무엇이 이 거짓을 찢는가. (닿은 높이, 총알이면 1)을 돌려준다. 아무것도 닿지 않았으면 높이가 INF 다.
func _touched(fake: Enemy, p: Player, delta: float) -> Vector2:
	var mid: Vector2 = fake.global_position + MID
	for b in get_tree().get_nodes_in_group("player_bullet"):
		var shot := b as Bullet
		if shot == null:
			continue
		# 총알은 한 프레임에 몸 둘을 지난다. 이번에 지나갈 길까지 미리 보아야, 거짓을 뚫고 나간 총알이 주인에게 닿기 전에 주인이 드러난다.
		var next: Vector2 = shot.global_position + shot._heading() * Bullet.BASE_SPEED * shot.speed_mult * maxf(delta, 1.0 / 60.0)
		var at: Vector2 = Geometry2D.get_closest_point_to_segment(mid, shot.was, next) - mid
		if absf(at.x) < REACH.x and absf(at.y) < REACH.y:
			return Vector2(at.y + mid.y, 1.0)
	if p.global_position.distance_to(fake.global_position) < BURST or (night.torch.on and night.torch.light_at(mid) >= 0.5):
		return Vector2(mid.y, 0.0)
	return Vector2(INF, 0.0)

# 바라보는 쪽의 조준이 닿는 데에 알아본 거짓이 서 있는가. 그러면 VEIL 이 그 위의 화면으로 총구를 돌리지 않는다. 총알은 똑바로 나가 거짓을 찢는다.
# 실이 날아가는 동안에도 그렇다. 곧 드러날 경비를 겨눠야 한다.
func ahead(p: Player) -> bool:
	if _threads.any(func(th: Array) -> bool: return not th[5]):
		return true
	for i: int in _of:
		var fake: Enemy = _at(i)
		if fake == null or not fake.has_meta("known") or float(fake.get_meta("forged")) > 0.0:
			continue
		var d: Vector2 = fake.global_position - p.global_position
		if d.x * float(p.facing) > 0.0 and absf(d.x) < NightRules.aim_reach() and absf(d.y) < 40.0:
			return true
	return false

# 거짓을 찢는다. 주인은 이 순간부터 한 발에 쓰러진다. 같은 총알이 거짓을 뚫고 뒤에 선 주인까지 맞히는 일이 있으므로 실이 가 닿기를 기다리지 않는다.
# 총으로 찢었으면 주인은 그 총소리가 난 자리로 달려온다. 손전등이나 몸으로 찢으면 소리가 없으므로 주인은 아직 모른다.
func _rip(i: int, fake: Enemy, p: Player, y: float, shot: bool) -> void:
	var feet: Vector2 = fake.global_position
	known = true
	fake.set_meta("forged", 0.55)
	fake.set_meta("sway", 0.0)
	(fake.visual as Node2D).hide()
	SfxPlayer.play_at("bestiary_first_seen", feet + MID, 3.0)
	if _calm <= 0.0:
		Fx.kill_hitstop(get_tree())
	_calm = 0.30
	_pops.append([feet, fake.dir, 0.0, y])
	_shred(feet, fake.dir, y, signf(feet.x - p.global_position.x))
	for k: int in _of[i]:
		var who: Enemy = _at(k)
		var at: Vector2 = p.global_position
		if who != null:
			_mark(who)
			if shot:
				who.set_meta("haste", HASTE)
				_runs[k] = who
			at = who.global_position
		elif is_instance_valid(night._bodies.get(k)):
			at = (night._bodies[k] as Node2D).global_position
		_threads.append([feet, fake.dir, k, who, 0.0, false, at, fake.dir])
	VeilFace.feel("worry", 1.6)
	_torn = night._t

# VEIL 이 하는 말. StageNight._speak 보다 먼저 부른다.
func speak(p: Player) -> void:
	# 주인이 모두 쓰러졌으면 빈 윤곽을 쏘라던 말은 지나간 말이다.
	if not _under.is_empty() and _under.keys().all(func(k: int) -> bool: return _at(k) == null):
		night.drop("lure")
	if night.alarm.on or night.fighting():
		return
	# 앞의 둘은 때를 놓치면 소용이 없다. 하던 말이 있으면 읽을 만큼 보여 준 뒤에 거두고 말한다.
	if night._read():
		if known and night._t - _torn < 3.5:
			night._say("stolen", "방금 찢긴 윤곽은 제가 그리지 않았습니다. 속이 빈 윤곽은 누가 그려 넣은 거짓입니다.", 3.8, true)
		if night.now == 2 and _in_line(p) >= 2:
			night._say("lure", "저 빈 윤곽을 쏘면, 숨어 있는 경비들이 총소리를 듣고 달려옵니다. 오는 대로 쏘십시오.", 4.2, true)
	if night._hush <= 0.0 and _found(p) != null:
		night._say("found", "저 경비의 윤곽을 되찾았습니다. 이제 앞에서 쏘아도 한 발에 쓰러집니다.", 3.4, false, _found(p))

# 윤곽을 되찾은 경비 가운데 요원의 앞에 보이는 하나
func _found(p: Player) -> Enemy:
	for k: int in _under:
		var who: Enemy = _at(k)
		if who != null and who.has_meta("marked") and not who.has_meta("no_marker"):
			var d: Vector2 = who.global_position - p.global_position
			if d.x * float(p.facing) > 0.0 and absf(d.x) < IN_VIEW:
				return who
	return null

# 요원의 앞에 찢기지 않은 채로 서 있는 거짓의 수
func _in_line(p: Player) -> int:
	var n: int = 0
	for i: int in _of:
		var fake: Enemy = _at(i)
		if fake != null and float(fake.get_meta("forged")) <= 0.0:
			var gap: float = (fake.global_position.x - p.global_position.x) * float(p.facing)
			n += 1 if gap > 0.0 and gap < IN_VIEW else 0
	return n

func _mark(who: Enemy) -> void:
	who.set_meta("marked", true)
	who.set_meta("sure_to", SURE)

# 실이 주인에게 닿았다. 이제 VEIL 이 이 경비를 본다.
func _land(who: Enemy, at: Vector2) -> void:
	if NightSound.live != null:
		NightSound.live._cue("link", 5.0, at + MID, 1.12)
	VeilFace.feel("spot", 1.4)
	if who == null or who.dead:
		return
	who.remove_meta("no_marker")

func _shred(feet: Vector2, face: int, y: float, way: float) -> void:
	for k in SHAPE.size() / PIECE:
		var c := Vector2.ZERO
		var pts := PackedVector2Array()
		for j in PIECE + 1:
			var v: Vector2 = SHAPE[(k * PIECE + j) % SHAPE.size()] * Vector2(float(face), 1.0)
			pts.append(v)
			c += v / float(PIECE + 1)
		for j in pts.size():
			pts[j] -= c
		var near: float = exp(-pow((feet.y + c.y - y) / 13.0, 2.0))
		var go: Vector2 = (c - MID).normalized() * _dice.randf_range(50.0, 130.0) + Vector2(way * (70.0 + 330.0 * near), -110.0 - 60.0 * _dice.randf())
		_bits.append([feet + c, pts, go, _dice.randf_range(-11.0, 11.0), 0.0, 0.0])

# ─── 그리기 ───

func _draw() -> void:
	for q: Array in _pops:
		_draw_pop(q)
	for b: Array in _bits:
		var k: float = float(b[5]) / SHRED
		draw_set_transform(b[0], b[4], Vector2.ONE)
		draw_polyline(b[1], Color(VeilSight.RIVAL.lerp(Color.WHITE, 0.45 * maxf(0.0, 1.0 - k * 4.0)), (1.0 - k) * (1.0 - k)), 2.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for th: Array in _threads:
		_draw_thread(th)

# 찢기는 순간. 비어 있던 속이 하얗게 차고, 총알이 지나간 높이에 가로줄이 그어진다.
func _draw_pop(q: Array) -> void:
	var k: float = clampf(float(q[2]) / POP, 0.0, 1.0)
	var pts := PackedVector2Array()
	for v in SHAPE:
		pts.append((q[0] as Vector2) + v * Vector2(float(q[1]), 1.0))
	if k < 1.0:
		draw_colored_polygon(pts, Color(VeilSight.RIVAL.lerp(Color.WHITE, 0.6), 0.75 * (1.0 - k)))
	var u: float = float(q[2]) / (POP * 2.0)
	var wide: float = lerpf(26.0, 96.0, u)
	var y: float = float(q[3])
	var x: float = (q[0] as Vector2).x
	draw_line(Vector2(x - wide, y), Vector2(x + wide, y), Color(1.0, 0.92, 1.0, 0.95 * (1.0 - u)), lerpf(3.0, 0.8, u), true)

# 거짓에서 풀려나와 주인에게 감기는 실. 점마다 조금씩 늦게 떠나고, 날아가는 동안에는 한 가닥으로 모였다가 주인의 몸에서 다시 벌어진다.
func _draw_thread(th: Array) -> void:
	var a: Vector2 = th[0]
	var b: Vector2 = th[6]
	var t: float = th[4]
	var lift: float = clampf(a.distance_to(b) * 0.16, 10.0, 64.0)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var gone: float = clampf((t - FLY - UNWIND) / WRAP, 0.0, 1.0)
	var n: int = SHAPE.size()
	for k in n + 1:
		var s: float = clampf((t - UNWIND * float(k) / float(n)) / FLY, 0.0, 1.0)
		s = s * s * (3.0 - 2.0 * s)
		var bow: float = sin(PI * s)
		var c: Vector2 = (SHAPE[k % n] * Vector2(lerpf(float(th[1]), float(th[7]), s), 1.0) - MID) * (1.0 - 0.94 * bow)
		pts.append(a.lerp(b, s) + MID + c - Vector2(0.0, lift * bow))
		cols.append(Color(VeilAim.TINT.lerp(Color.WHITE, 0.30 + 0.60 * bow), 1.0 - gone))
	draw_polyline_colors(pts, _faded(cols, 0.30), 6.5, true)
	draw_polyline_colors(pts, cols, 2.3, true)

func _faded(cols: PackedColorArray, k: float) -> PackedColorArray:
	var out := PackedColorArray()
	for c in cols:
		out.append(Color(c, c.a * k))
	return out
