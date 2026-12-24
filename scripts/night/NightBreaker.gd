class_name NightBreaker
extends RefCounted

# 요원이 차단기를 내려서 어두워지는 방(변전소 셋째 칸, docs/design/dark_rooms.md). 방의 자료에 "from": "lever" 가 있으면 StageNight 가 하나 만든다.
# 방은 밝게 시작하고, 적도 다른 밝은 방처럼 "enemies" 에 적은 대로 선다. 차단기를 내리면 StageDark 가 예전 그대로 불을 끄고, 방을 훑고, 말을 한다.
# 그 말이 뜨는 순간부터 이 방은 어두운 방이다(take_over).
#   그때까지 살아 있던 적이 그대로 이 방의 경비가 된다. 저격수와 드론은 어둠에 숨은 요원을 못 본다(NightSniper, NightDrone)
#   경비가 하나씩 손전등을 켜고 차단기("lure")를 살피러 온다. 요원은 그 위에 있거나 이미 지나갔다
#   들켜도 불은 켜지지 않는다. 켤 전기가 없다. 대신 증원이 손전등을 들고 온다(NightRadio)
#   쓰러지면 이미 내린 차단기 앞에 다시 선다. 내리기 전에 쓰러뜨린 적은 다시 서지 않는다

const FIRST: float = 0.5             # 넘겨받고 나서 첫 경비가 움직이기까지
const EVERY: float = 0.9             # 다음 경비가 움직이기까지. 손전등이 하나씩 켜진다
const ABREAST: float = 130.0         # 맨 뒤의 둘은 나란히 온다. 먼 쪽이 이만큼 다가오면 기다리던 쪽도 따라나선다

var night: StageNight = null
var taken: bool = false              # 어두운 방의 규칙으로 넘어왔는가
var _seats: Array = []               # 밝을 때부터 서 있던 적 [적, 그 자리와 성질, 받아들였는가]
var _due: Array = []                 # 차단기를 살피러 갈 경비 [남은 시간, 적]
var _pair: Array = []                # 나란히 올 둘 [기다리는 쪽, 먼 쪽]
var _held: Array = []                # 미리 읽어 둔 소리. 불이 꺼지는 순간에 읽으면 화면이 멈칫한다

static func give(of: StageNight, plan: Dictionary) -> NightBreaker:
	if str(plan.get("from", "")) != "lever":
		return null
	var b := NightBreaker.new()
	b.night = of
	return b

# 밝은 방에 선 적과 그 자리를 적어 두고, 어두울 때 쓸 소리를 미리 읽는다.
func learn() -> void:
	_note_seats()
	for id: String in NightSound.NAMES + ["fx"]:
		if ResourceLoader.exists(NightSound._path(id)):
			_held.append(load(NightSound._path(id)))
		WebMusic.fetch("night_" + id)    # 웹에서는 소리가 따로 있다. 지금 받아 두면 불이 꺼졌을 때 브라우저가 들고 있던 것을 바로 쓴다

func _note_seats() -> void:
	for n in night.host.get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e == null or e.dead or e.harmless or e.is_queued_for_deletion() or _seats.any(func(s: Array) -> bool: return is_same(s[0], e)):
			continue
		_seats.append([e, {"kind": NightBlasts.kind_of(e), "pos": e.global_position, "face": e.face, "post": e.post, "range": e.patrol_range}, false])

# 불이 꺼지고 VEIL 이 말했다. 여기서부터 어두운 방이다. 훑고 있던 줄과 요원의 밝기는 그대로 이어받는다.
func take_over() -> void:
	if taken:
		return
	taken = true
	_note_seats()                    # 밝은 동안 새로 나온 적은 지금 선 자리를 제자리로 삼는다
	var swept: float = LightsOut.wave_r
	night._plan = night._plan.merged({"guards": _seats.map(func(s: Array) -> Dictionary: return s[1]) + night._plan.get("guards", [])}, true)
	night._lines = night.host.dark._lines
	night._wash = night.host.dark._wash
	night.alarm = NightRadio.new(night)
	night.lead = 0.0                 # 화면은 밝을 때의 크기와 자리 그대로다
	night._darken()
	LightsOut.wave_r = swept
	night.reach = LightsOut.SEE      # 그려져 있던 부채꼴에서부터 줄어든다
	if night.host.dark._said:        # 불이 꺼졌다는 말이 막 떴다. 다 읽을 때까지 다른 말을 겹치지 않는다
		night._saying = ["breaker", night._t, StageDark.LINE_SECS, null]
		night._hush = StageDark.LINE_SECS + 0.3
	night._man()
	_lure()

# 불이 꺼지는 사이에 쓰러졌다. 서둘러 넘겨받아야 차단기 앞에서 다시 선다. 넘겨받았거나 곧 넘겨받으면 참이다.
# 총알에 맞는 순간은 물리 계산의 한가운데라 적과 빛을 그 자리에서 새로 세울 수 없다. 이 프레임의 끝으로 미룬다.
func hurry() -> bool:
	if not taken and LightsOut.on:
		night.host.dark.pass_on.call_deferred()
	return taken or LightsOut.on

# 자료의 i 번째 적을 세울 차례다. 밝을 때부터 서 있던 적은 그대로 받아들이고, 차단기를 내리기 전에 쓰러진 적의 자리는 비워 둔다.
# 쓰러졌다가 다시 설 때는 차단기까지 지나온 쪽(왼쪽)도 비운다. 앞과 뒤에서 함께 쏘면 싸워서 지나갈 수 없다.
# 새로 세워야 하면 false 를 준다.
func keeps(i: int) -> bool:
	if i >= _seats.size():
		return false
	var e: Enemy = _seats[i][0] if is_instance_valid(_seats[i][0]) else null
	var up: bool = e != null and not e.dead and not e.is_queued_for_deletion()
	if not bool(_seats[i][2]) and up:
		_seats[i][2] = true
		_take_in(e, i)
		return true
	if bool(_seats[i][2]) and (_seats[i][1]["pos"] as Vector2).x > (night._plan["lure"] as Vector2).x:
		return false
	night._downed[i] = true
	if up:
		night._forget(e)
		e.queue_free()
	return true

# 구슬과 점수는 밝은 방에서처럼 한 번 준다. 다시 세운 뒤에 또 주지는 않는다(StageNight._stand).
func _take_in(e: Enemy, i: int) -> void:
	var key: String = str(i)
	night._paid[key] = false
	e.killed.connect(func(_at: Vector2) -> void: night._paid[key] = true)
	e.hp = NightRules.tough
	e.hunt = false
	NightBlasts.recast(e)
	var mind := e.behavior as PatrolBehavior
	if mind != null:                 # 겨누거나 달려들던 것을 그만둔다
		mind._stand_down()
		mind.state = PatrolBehavior.State.ROAMING
		e.untint()
	e.senses.go_blind()
	night._guards[i] = e
	night.enlist(e, i)
	night._glow[e] = 0.0             # 꺼져 있던 몸에서부터 밝아진다

# ─── 살피러 오는 경비 ───

# 가까운 경비부터 하나씩 움직이고, 맨 뒤의 둘은 짝을 지어 온다. 문 너머의 경비는 자리를 지킨다.
func _lure() -> void:
	var at: Vector2 = night._plan["lure"]
	var gate: float = night.host.mid_gate._mid_gate_x
	var all: Array = night.living().filter(func(e: Enemy) -> bool: return e.behavior.wakes and e.global_position.x < gate)
	all.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.distance_to(at) < b.global_position.distance_to(at))
	_due = []
	_pair = [all[-2], all[-1]] if all.size() > 2 else []
	if not _pair.is_empty():
		all.remove_at(all.size() - 2)
	for i in all.size():
		_due.append([FIRST + EVERY * float(i), all[i]])

# 쓰러졌다가 차단기 앞에 다시 섰다.
func again() -> void:
	_lure()

func tick(delta: float) -> void:
	for d in _due:
		d[0] -= delta
	while not _due.is_empty() and float(_due[0][0]) <= 0.0:
		_send(_due.pop_front()[1])
	if not _pair.is_empty():
		var far: Enemy = _pair[1] if is_instance_valid(_pair[1]) else null
		var gone: bool = far == null or far.dead or (not called(far) and not _due.any(func(d: Array) -> bool: return is_same(d[1], far)))
		if gone or not is_instance_valid(_pair[0]) or (called(far) and absf(far.global_position.x - (_pair[0] as Enemy).global_position.x) < ABREAST):
			_send(_pair[0])
			_pair = []

func _send(who: Variant) -> void:
	var e: Enemy = who if is_instance_valid(who) else null
	if e != null and not e.dead and (e.senses.mood == EnemySenses.Mood.UNAWARE or e.senses.mood == EnemySenses.Mood.LOST):
		e.senses.seek(night._plan["lure"])

# ─── VEIL 의 말 ───

# 급한 말이 없고 요원을 찾는 경비도 없을 때 한 줄씩 한다.
func speak(p: Player) -> void:
	if night._hush > 0.0 or night.fighting() or night.alarm.loud():
		return
	if not night.host.dark._said:    # 불이 꺼지는 사이에 쓰러져서 못 들었다
		night.host.dark._said = true
		night._say("breaker", StageDark.LINE_DARK, StageDark.LINE_SECS)
		return
	var post: Enemy = null
	for i in range(_seats.size(), night._guards.size()):
		var e: Enemy = night._guards[i] if is_instance_valid(night._guards[i]) else null
		if e != null and not e.dead and e.senses.mood == EnemySenses.Mood.UNAWARE and e.on_screen(40.0):
			post = e
			break
	if post != null:
		night._say("post", "문 앞의 경비들은 자리를 지킵니다. 멀리서 한 발 쏘면 소리를 살피러 나옵니다.", 3.8, false, post)
	elif night.living().any(func(e: Enemy) -> bool: return called(e) and e.senses.look_t < 0.0 and absf(e.global_position.x - p.global_position.x) < 900.0):
		night._say("lure", "경비가 차단기를 살피러 옵니다. 지나가게 두고 뒤에서 쏘십시오. 조준은 제가 맡겠습니다.", 4.4)
		night._learn("dark")         # 줄을 그리고 겨눠 준다는 것까지 다 들었다. 다른 어두운 방에 들어설 때 또 하지 않는다

# 이 경비가 차단기를 살피러 가는 중인가.
func called(e: Enemy) -> bool:
	return e.senses.seeking() and e.senses.seek_at == night._plan["lure"]

# 이 경비가 정말로 소리를 듣고 살피는 중인가. 차단기를 살피러 가거나, 그 앞에 쓰러진 경비를 보고 둘레를 뒤지는 중이면 아니다.
func heard(e: Enemy) -> bool:
	return not called(e) and not night._bodies.values().any(func(b: Variant) -> bool: return is_instance_valid(b) and absf((b as Node2D).global_position.x - e.senses.seek_at.x) < 8.0)
