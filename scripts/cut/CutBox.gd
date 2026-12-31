class_name CutBox
extends StaticBody2D

# 배전함. 장치의 케이블이 여기에 꽂혀 있고, 옛 VEIL 이 보랏빛 등이 달린 덮개로 막아 두었다. 요원이 할 수 있는 일은 둘이다.
#   손을 댄다(touch). 몸이 함에 닿으면 멈추지 않고도 덮개가 떨어져 나가고, 반 초 뒤에 VEIL 이 접속해 장치를 이어받는다(release, wake).
#   쏜다. 세 번 맞으면 함이 통째로 뜯겨 떨어지고 케이블이 빠진다(drop). 장치는 그대로 멎고, 이제 아무도 움직이지 못한다.
# 멀리서 꺼 버릴 수도 있고, 위험한 자리까지 다가가서 얻을 수도 있다. 부쉈는데 우리 것이 된다는 규칙은 앞뒤가 맞지 않는다는 지적을 받아 바꿨다(2026-12-28).
# VEIL 의 하늘빛 함도 쏘면 부서진다. 그것이 끊겠다는 뜻이다(CutRelay).
# 총알의 세기는 세지 않는다. 한 발은 한 발이다. 스킬을 어떻게 키웠든 같은 손맛으로 끊기게 하려는 것이다.
# 요원의 줄에 선 물건이라 총알이 와서 맞는다. 뜯긴 함은 바닥으로 떨어져, 달리거나 뛰는 요원의 길을 막지 않는다.
# 선로에 떨어진 함과 뚜껑은 열차가 오면 치여서 튀어 오른다(smash). 열차가 그대로 뚫고 지나가면 그림으로만 있는 물건이 된다.

signal cut                               # VEIL 이 들어갈 차례다. VEIL 의 함이면 끊긴 것이다
signal broken                            # 옛 VEIL 의 함이 총에 맞아 부서졌다
signal jolted

const NEED: int = 3
const VOLLEY: float = 0.09               # 이만큼 안에 닿은 총알은 한 번 쏜 것이다. 여러 갈래로 쏘는 사람이 한 번에 부수지 않게 한다
const HAND: Vector2 = Vector2(34.0, 34.0)      # 요원의 가운데에서 옆으로, 머리 꼭대기에서 위로 손이 닿는 거리
const TALL: float = 56.0                 # 요원의 키
const SIZE: Vector2 = Vector2(40.0, 46.0)
const PAGE: String = "link"              # 구운 그림이 든 판
const BODY: Vector3 = Vector3(40.0, 46.0, 20.0)      # 그림의 몸과 뚜껑. 앞뒤로 20 두께이고 뚜껑은 왼쪽 모서리에 매달려 열린다
const LID: Vector3 = Vector3(40.0, 46.0, 4.0)
const FACES: Dictionary = {"front": "case_front", "back": "case_back", "left": "case_left", "right": "case_right", "top": "case_top", "bottom": "case_base"}
const AJAR: Array[Vector2] = [Vector2.ZERO, Vector2(0.44, 0.07), Vector2(1.08, 0.22)]      # 맞은 횟수마다 뚜껑이 열린 각과 비뚤어진 각
const AIR: float = 0.95                  # 떨어지면서 한 바퀴 도는 시간
const SHOVED: float = 0.05               # 열차의 앞얼굴에 눌려 함께 나아가는 시간
const ASIDE: float = -34.0               # 치인 조각이 비켜나는 깊이. 더 깊이 보내면 쇠띠의 끝이 -90 을 넘고, BakedDevice 는 그보다 깊은 꼭짓점을 입체로 읽지 못한다
const TRACK_Z: int = 1                   # 열차를 그리는 층
const GONE: float = 1.0                  # 치인 조각이 차체 뒤로 떨어져 사라지는 때

var stage: CutStage = null               # 이 함이 든 방. 요원이 어디 있는지 여기에 묻는다
var hands: bool = true                   # 손을 대면 VEIL 이 들어가는 함인가
var smashed: bool = false                # 총에 맞아 통째로 뜯겼다
var left: int = NEED
var done: bool = false
var taken: bool = false                  # 덮개만 떨어지고 함은 제자리에 남아 있다
var lit: float = 0.0                     # 덮개가 떨어진 자리에 들어온 VEIL 의 빛(0~1)
var dead: bool:                          # 자막의 줄이 이 이름으로 묻는다. 뜯긴 배전함을 두고 하던 말은 걷힌다(StageSubtitles)
	get:
		return done
var veils: bool:                         # VEIL 의 회선이 지나는 배전함인가. 봇이 옛 VEIL 의 것과 가려 쏜다(BotDriver)
	get:
		return tint == CutCable.CYAN
var glow: float = 0.0                    # 방금 맞은 빛(0~1)
var tint: Color = CutCable.VIOLET:       # 꽂힌 케이블의 빛
	set(c):
		tint = c
		_moved = true                    # 다음 틱에 이 빛으로 다시 그린다
		queue_redraw()
var home: Vector2 = Vector2.ZERO         # 달려 있던 자리. VEIL 의 빛은 떨어진 함이 아니라 이 자리의 소켓으로 간다
var _lean: float = 0.0                   # 맞을 때마다 조금씩 비뚤어진다
var _v: Vector2 = Vector2.ZERO
var _spin: float = 0.0
var _floor: float = INF
var plugs: Array = [0.0]                 # 케이블이 꽂힌 자리(함의 가운데에서 잰 x)
var sought: bool = false                 # 다음에 쏠 배전함이다. 화면 밖에 있어도 CutMark 가 화면 가장자리에 알린다
var pause: float = 0.0                   # 첫 발을 맞고 이만큼은 더 맞아도 세지 않는다. VEIL 의 함(CutRelay)만 쓴다
var mend: float = 1.8                    # 이만큼 맞지 않으면 뚜껑이 도로 닫힌다. 경비를 쏘다가 빗나간 총알이 쌓여서 부서지지 않게 한다
var _since: float = 0.0                  # 마지막으로 맞은 뒤 흐른 시간
var _art: MeshInstance2D = null          # 구운 그림. 없으면 네모로 그린다
var _ajar: Vector2 = Vector2.ZERO        # 뚜껑이 지금 열린 각과 비뚤어진 각
var _ajar_v: Vector2 = Vector2.ZERO
var _t: float = 0.0                      # 뜯긴 뒤 흐른 시간
var _ground: float = INF                 # 뚜껑이 떨어질 바닥
var _bed: float = INF                    # 함이 떨어질 바닥
var _flap: Transform3D = Transform3D.IDENTITY      # 떨어져 나간 뚜껑의 자리(방 좌표)와 방향
var _flap_v: Vector3 = Vector3.ZERO
var _flap_w: Vector3 = Vector3.ZERO
var _flap_down: bool = false
var _moved: bool = false                 # 지난 프레임까지 움직였는가. 멈춘 다음 한 번은 모든 면을 놓아야 한다
var _hit: Array[Piece] = [null, null]    # 열차에 치인 함(0)과 뚜껑(1)

# 열차에 치여 날아가는 조각. 앞얼굴에 눌려 잠깐 함께 나아가다가 벽 쪽으로 비켜나며 튀어 오르고, 지붕 너머에서 구르다가 차체 뒤로 떨어진다.
class Piece extends RefCounted:
	var at: Transform3D                  # 방 좌표
	var v: Vector3
	var w: Vector3
	var t: float = 0.0
	var fast: float = 0.0                # 열차의 빠르기

	func step(delta: float) -> void:
		t += delta
		if t > SHOVED:
			v = Vector3(fast * 0.2, v.y + 1400.0 * delta, 0.0)
		at.origin += v * delta
		at.origin.z = maxf(at.origin.z, ASIDE)
		at.basis = (Basis(w.normalized(), w.length() * delta) * at.basis).orthonormalized()

static func of(at: Vector2) -> CutBox:
	var b := CutBox.new()
	b.position = at
	b.home = at
	b.collision_layer = 4
	b.collision_mask = 0
	b.add_to_group("boss_hittable")
	b.add_to_group("cut_box")
	var col := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = SIZE
	col.shape = r
	b.add_child(col)
	return b

func _ready() -> void:
	if BakedDevice.here(PAGE):
		_art = BakedDevice.blank(self, 0, "Box")
		_pose(false)

# 신호등이 없는 함을 땅에 세운 기둥에 매단다. 기둥이 없으면 함이 케이블 하나에 매달려 떠 있는 것으로 보인다.
func stand(ground: float) -> void:
	if BakedDevice.here(PAGE):
		var post: MeshInstance2D = CutPole.post(BakedDevice.new(), ground - home.y, -62.0).commit(get_parent(), CutPole.BACK - 1, "BoxPost")
		post.position = home

# 케이블이 꽂히는 자리를 바꾼다.
func replug(at: Array) -> void:
	plugs = at
	_moved = true

func take_damage(_amount: int, from_dir: int = 0) -> void:
	if done:
		return
	var early: bool = left < NEED and _since < maxf(VOLLEY, pause if left == NEED - 1 else 0.0)
	if not early:
		left -= 1
		_since = 0.0
	glow = 1.0
	_ajar_v += Vector2(9.0, 1.6)             # 맞은 순간 뚜껑이 확 들렸다가 제자리를 찾는다
	if left > 0:
		if not early:
			_lean += 0.09 * float(from_dir if from_dir != 0 else 1)
		SfxPlayer.play_at("box_knock" if left > 1 else "box_loose", global_position)      # 몇 발 남았는지 소리로도 센다
		jolted.emit()
		queue_redraw()
		return
	smashed = true
	_open(cut if veils or not hands else broken)

# 요원이 손을 댔다. 걸쇠가 풀려 덮개가 떨어져 나가고 VEIL 이 들어온다.
func touch() -> void:
	if not done:
		_open(cut)

func _open(what: Signal) -> void:
	done = true
	collision_layer = 0
	remove_from_group("boss_hittable")
	what.emit()

# 요원의 몸이 함에 닿았는가. 높이 달린 함에는 뛰어올라 손을 뻗는다. 멈출 필요도, 누를 단추도 없다.
func _felt() -> bool:
	if stage == null or not hands or veils or stage.quiet():
		return false
	var p: Player = stage.agent()
	if p == null or p.clear_protect:
		return false
	var feet: Vector2 = p.global_position
	return absf(feet.x - home.x) < SIZE.x * 0.5 + HAND.x and home.y - SIZE.y * 0.5 < feet.y and home.y + SIZE.y * 0.5 > feet.y - TALL - HAND.y

# 요원의 총알과 폭발을 받지 않는다. 맡긴 장치의 함은 옛 VEIL 에게 빼앗기기 전까지 이렇게 둔다.
func guard(on: bool) -> void:
	collision_layer = 0 if on else 4
	if on:
		remove_from_group("boss_hittable")
	else:
		add_to_group("boss_hittable")

# 뜯기지 않고 합선되기만 한 함의 차단기가 도로 올라간다. 뚜껑이 닫히고 다시 세 발을 받는다(SentinelSteam).
func rearm() -> void:
	left = NEED
	done = false
	smashed = false
	_t = 0.0
	_moved = true
	guard(false)
	SfxPlayer.play_at("light_clunk", global_position, -2.0, 1.5)
	create_tween().tween_property(self, "_lean", 0.0, 0.3)

# 덮개만 떨어져 나간다. 함은 사람의 뒤로 물러나 그 앞을 지나는 사람을 가리지 않는다. push 는 총알이 밀어낸 쪽, floor_y 는 바닥이다.
func release(push: float, floor_y: float) -> void:
	taken = true
	_ground = floor_y
	z_index = -1
	_throw_lid(push)
	create_tween().tween_property(self, "_lean", _lean * 0.35, 0.18)

# VEIL 이 이 함에 접속한다. 등이 두 번 깜빡이고 켜진다.
func wake() -> void:
	tint = CutCable.CYAN
	var tw: Tween = create_tween()
	for k: Array in [[0.8, 0.05], [0.1, 0.05], [0.7, 0.04], [1.0, 0.10]]:
		tw.tween_method(_light_up, lit, float(k[0]), float(k[1]))

# 신호가 막혀 있다. 하늘빛이 켜지려다 꺼지고 옅은 보랏빛만 남는다. 재머의 전파가 지날 때마다 되풀이한다(CutRoom).
func balk() -> void:
	tint = CutCable.CYAN
	var tw: Tween = create_tween()
	for k: Array in [[0.8, 0.05], [0.1, 0.05], [0.6, 0.04], [0.0, 0.10]]:
		tw.tween_method(_light_up, lit, float(k[0]), float(k[1]))
	tw.tween_callback(func() -> void: tint = CutCable.VIOLET)
	tw.tween_method(_light_up, 0.0, 0.36, 0.2)

# 방에 들어설 때 벌써 VEIL 의 것인 함. 덮개는 처음부터 없다.
func already() -> void:
	done = true
	taken = true
	left = 0
	lit = 1.0
	tint = CutCable.CYAN
	collision_layer = 0
	z_index = -1
	remove_from_group("boss_hittable")
	_hit[1] = Piece.new()
	_hit[1].t = GONE + 1.0

func _light_up(v: float) -> void:
	lit = v
	_moved = true

# 뜯겨서 떨어진다.
func drop(push: float, floor_y: float) -> void:
	_v = Vector2(push * 150.0, -210.0)
	_spin = push * 7.0
	_floor = floor_y - SIZE.x * 0.42
	_bed = floor_y
	_ground = floor_y
	_throw_lid(push)

# 떨어지는 조각의 바로 밑에 있는 바닥. 옆으로 밀려 발판을 벗어난 조각은 그 아래의 바닥까지 떨어진다. 처음 잰 바닥(now)보다 높은 것에는 얹히지 않는다.
func _under(at: Vector2, now: float) -> float:
	return now if stage == null else maxf(now, stage.ground_under(at))

func _throw_lid(push: float) -> void:
	_flap = _lid_frame(_frame())
	_flap.origin += Vector3(position.x, position.y, 0.0)
	_flap_v = Vector3(push * 60.0, -330.0, -36.0)
	_flap_w = Vector3(-8.5, 3.0 * push, 5.0 * push)

# 바닥에 떨어져 아직 열차에 치이지 않은 조각들. [번호, 네모] 이고 0 이 함, 1 이 뚜껑이다.
func loose() -> Array:
	var out: Array = []
	if not is_finite(_ground):
		return out
	if _hit[0] == null and not taken:
		out.append([0, Rect2(position.x - SIZE.y * 0.5, position.y - SIZE.x * 0.5, SIZE.y, SIZE.x)])
	if _hit[1] == null:
		out.append([1, Rect2(_flap.origin.x - LID.x * 0.5, _flap.origin.y - 12.0, LID.x, 14.0)])
	return out

# 달리는 열차가 조각 하나를 친다. v 는 열차의 빠르기이고, nose_seen 은 눈에 열차의 앞얼굴이 보이는가이다. 보이면 눌린 조각이 그 앞에 있다.
func smash(which: int, v: float, nose_seen: bool) -> void:
	var p := Piece.new()
	var way: float = signf(v)
	p.at = _flap
	if which == 0:
		p.at = _frame()
		p.at.origin += Vector3(position.x, position.y, 0.0)
		_floor = INF
	p.fast = v
	p.v = Vector3(v, -(560.0 + 0.1 * absf(v)) * (1.0 if which == 0 else 1.18), ASIDE / SHOVED)
	p.w = Vector3(-7.0, 4.0 * way, 9.0 * way) if which == 0 else Vector3(11.0, -6.0 * way, 13.0 * way)
	_hit[which] = p
	z_index = TRACK_Z + 1 if nose_seen else -1
	if _art == null:
		visible = false                      # 구운 그림이 없으면 날릴 조각도 없다
	SfxPlayer.play_at("panel_fall" if which == 0 else "box_lid", Vector2(p.at.origin.x, _ground))

func _physics_process(delta: float) -> void:
	if not done and _felt():
		touch()
	if left < NEED and not done:
		_since += delta
		if mend > 0.0 and _since > mend:
			left = NEED
			SfxPlayer.play_at("light_clunk", global_position, -4.0, 1.5)      # 뚜껑이 도로 닫혀 걸쇠가 물린다. 이제 세 발을 다시 맞혀야 한다
			create_tween().tween_property(self, "_lean", 0.0, 0.3)
	if glow > 0.0:
		glow = maxf(0.0, glow - delta * 5.0)
		queue_redraw()
	if _art != null:
		_move_art(delta)
	if not is_finite(_floor):
		return
	if position.y > home.y + SIZE.y:
		z_index = -1                         # 기둥을 벗어나 떨어지는 동안 사람의 뒤로 물러난다. 바닥에 누운 함이 그 앞을 지나는 사람을 가리지 않는다
	_v.y += 1400.0 * delta
	_bed = _under(position, _bed)
	_floor = _bed - SIZE.x * 0.42
	position += _v * delta
	_lean += _spin * delta
	if position.y >= _floor:
		SfxPlayer.play_at("box_drop", global_position, linear_to_db(clampf(_v.y / 700.0, 0.1, 1.0)))
		position.y = _floor
		_v = Vector2(_v.x * 0.5, -absf(_v.y) * 0.32)
		_spin *= 0.5
		if absf(_v.y) < 60.0:
			_floor = INF
			_lean = PI * 0.5 * signf(_lean)      # 옆으로 누워 멈춘다
	queue_redraw()

# ── 구운 그림 ─────────────────────────────────────────────

# 함의 방향과 자리(함의 자리에서 잰 것). 화면 속에서 도는 각은 _lean 그대로이고, 떨어지는 동안 앞뒤로 한 바퀴를 더 돈다.
func _frame() -> Transform3D:
	if _hit[0] != null:
		return Transform3D(_hit[0].at.basis, _hit[0].at.origin - Vector3(position.x, position.y, 0.0))
	var b := Basis(Vector3(0.0, 0.0, 1.0), _lean)
	var u: float = 0.0 if taken else smoothstep(0.0, 1.0, clampf(_t / AIR, 0.0, 1.0))
	if u > 0.0 and u < 1.0:
		b = b * Basis(Vector3(0.0, 1.0, 0.0), 0.8 * sin(PI * u)) * Basis(Vector3(1.0, 0.0, 0.0), -TAU * u)
	var need: float = absf(sin(_lean)) * SIZE.x * 0.5 + absf(cos(_lean)) * SIZE.y * 0.5      # 도는 함의 아래 끝까지
	var up: float = maxf(0.0, position.y + need - _bed) if is_finite(_bed) else 0.0
	return Transform3D(b, Vector3(0.0, -up, -16.0 * u))

# 몸에 매달린 뚜껑의 자리. 위쪽 경첩을 축으로 열리고, 경첩이 상할수록 아래로 처진다.
func _lid_frame(body: Transform3D) -> Transform3D:
	var hinge := Vector3(-BODY.x * 0.5 + 1.0, -14.0, BODY.z * 0.5)
	var b: Basis = Basis(Vector3(0.0, 0.0, 1.0), _ajar.y) * Basis(Vector3(0.0, 1.0, 0.0), -_ajar.x)
	return body * Transform3D(b, hinge + b * Vector3(BODY.x * 0.5 - 1.0, 14.0, LID.z * 0.5))

func _move_art(delta: float) -> void:
	var busy: bool = glow > 0.0 or is_finite(_floor)
	if done:
		_t += delta
		busy = busy or _t < 0.6
		if _tossed(delta):
			busy = true
		if is_finite(_ground) and not _flap_down and _hit[1] == null:      # 처음부터 끊긴 것으로 놓인 함(CutLine._already)에는 떨어질 뚜껑이 없다
			_fly(delta)
			busy = true
	else:
		var to: Vector2 = AJAR[NEED - left]
		_ajar_v += ((to - _ajar) * 420.0 - _ajar_v * 17.0) * delta
		_ajar += _ajar_v * delta
		_ajar.x = maxf(_ajar.x, 0.0)
		busy = busy or _ajar_v.length_squared() > 0.0001 or _ajar.distance_squared_to(to) > 0.0001
	if busy or _moved:
		_pose(busy)
	_moved = busy

# 치인 조각이 다 날아가 사라졌는가.
func _lost(i: int) -> bool:
	return _hit[i] != null and _hit[i].t > GONE

# 열차에 치인 조각들을 한 틱 옮긴다. 하나라도 날고 있으면 참이다.
func _tossed(delta: float) -> bool:
	var on: bool = false
	for i in _hit.size():
		if _hit[i] == null or _hit[i].t > GONE:
			continue
		on = true
		_hit[i].step(delta)
		if _hit[i].t > SHOVED:
			z_index = -1                     # 벽 쪽으로 비켜났다. 이제부터 차체가 앞을 덮는다
		if i == 1:
			_flap = _hit[i].at
	return on

# 떨어져 나간 뚜껑. 돌면서 날아가다가 바닥에 닿으면 한 번 튀고 납작하게 눕는다.
func _fly(delta: float) -> void:
	_flap_v.y += 1400.0 * delta
	_ground = _under(Vector2(_flap.origin.x, _flap.origin.y), _ground)
	_flap.origin += _flap_v * delta
	var n: Vector3 = _flap.basis.z
	var tall: float = LID.y * 0.5 * absf(_flap.basis.y.y) + LID.x * 0.5 * absf(_flap.basis.x.y) + 2.0
	if _flap_v.y > 0.0 and _flap.origin.y > _ground - minf(tall, 12.0):
		if _flap_v.y > 260.0:
			SfxPlayer.play_at("box_lid", Vector2(_flap.origin.x, _ground))
			_flap_v = Vector3(_flap_v.x * 0.5, -_flap_v.y * 0.26, _flap_v.z * 0.4)
			_flap_w *= 0.45
		else:
			_flap_w = Vector3.ZERO
			_flap_v = Vector3(_flap_v.x * exp(-9.0 * delta), minf(_flap_v.y, 60.0), 0.0)
			var flat := Vector3(0.0, -1.0 if n.y < 0.0 else 1.0, 0.0)
			var way: Vector3 = n.cross(flat)
			if way.length() > 0.0005:
				_flap.basis = Basis(way.normalized(), n.angle_to(flat) * (1.0 - exp(-14.0 * delta))) * _flap.basis
			_flap.origin.y = minf(_flap.origin.y, _ground - 2.0)
			_flap_down = way.length() < 0.01 and absf(_flap_v.x) < 2.0 and _flap.origin.y > _ground - 2.5
	if _flap_w.length() > 0.0:
		_flap.basis = (Basis(_flap_w.normalized(), _flap_w.length() * delta) * _flap.basis).orthonormalized()

# 지금 모양대로 면을 다시 놓는다. 움직이는 동안에는 매 프레임 부르므로 등진 면을 빼고, 멈추면 여섯 면을 모두 놓은 다음 더 부르지 않는다.
# 멈춘 뒤에 카메라가 움직여 보이는 면이 바뀌는 것은 셰이더가 맡는다.
func _pose(moving: bool) -> void:
	var body: Transform3D = _frame()
	var eye: Vector2 = Depth.eye(self) - global_position if moving else Vector2.ZERO
	var from: Vector3 = Vector3(eye.x, eye.y, Depth.EYE_D) if moving else Vector3.INF
	var spark: float = maxf(0.0, 1.0 - _t / 0.4) if done else 1.0
	var o: Dictionary = {"own": tint.lerp(Color(0.05, 0.05, 0.06), 1.0 - (spark if not taken else lit))}
	var b := BakedDevice.new()
	if _lost(0) and _lost(1):
		visible = false
		return
	var over: bool = body.basis.y.z < 0.0        # 함의 위쪽이 이쪽으로 기울어 쇠띠가 몸을 가리는가
	if not _lost(0):
		if not over:
			_neck(b, body, o)
		b.block(FACES, body, BODY, o, from)
		if over:
			_neck(b, body, o)
	var lid: Transform3D = _lid_frame(body)
	if is_finite(_ground):
		lid = _flap
		lid.origin -= Vector3(position.x, position.y, 0.0)
	if not _lost(1):
		b.block({"front": "lid_%d" % mini(NEED - left, 2), "back": "lid_back", "left": "lid_left", "right": "lid_right", "top": "lid_top", "bottom": "lid_top"}, lid, LID, o, from)
	b.into(_art)
	_art.modulate = Color.WHITE.lerp(Color(1.55, 1.55, 1.6), glow)

# 함을 기둥에 붙들던 쇠띠와 케이블이 꽂힌 조임쇠
func _neck(b: BakedDevice, body: Transform3D, o: Dictionary) -> void:
	var top := Vector3(0.0, -BODY.y * 0.5, 0.0)
	var turn := Basis(Vector3(0.0, 1.0, 0.0), PI)
	for x in plugs:
		b.plane("gland", body * Transform3D(Basis.IDENTITY, top + Vector3(float(x), 0.0, 0.0)), o)
		b.plane("gland", body * Transform3D(turn, top + Vector3(float(x), 0.0, 0.0)), o)
	b.plane("strap", body * Transform3D(Basis.IDENTITY, top + Vector3(0.0, 0.0, 5.0)), o)
	b.plane("strap", body * Transform3D(turn, top + Vector3(0.0, 0.0, -5.0)), o)
	for s in [-1.0, 1.0]:
		var side := Basis(Vector3(0.0, 0.0, -float(s)), Vector3(0.0, 1.0, 0.0), Vector3(float(s), 0.0, 0.0))
		b.plane("strap_side", body * Transform3D(side, top + Vector3(15.4 * float(s), 0.0, 0.0)), o)

func _draw() -> void:
	if _art != null:
		return
	draw_set_transform(Vector2.ZERO, _lean)
	var b := Rect2(-SIZE * 0.5, SIZE)
	draw_rect(b, Color(0.25, 0.255, 0.285) if not done or taken else Color(0.11, 0.115, 0.13))
	draw_rect(b, Color(0.46, 0.48, 0.54).lerp(Color.WHITE, glow), false, 2.0)
	draw_rect(Rect2(-12.0, -14.0, 24.0, 5.0), tint if not done else Color(0.06, 0.06, 0.07))
