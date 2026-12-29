class_name NightRadio
extends NightAlarm

# 차단기가 내려간 방의 무전(변전소 셋째 칸). 무전이 끝나도 켤 전기가 없으므로 방은 어두운 채로 남는다.
# 대신 증원이 손전등을 켜고 들어와 요원이 들킨 자리를 뒤진다. 그 자리를 벗어나면 못 찾고 돌아간다.

const AGAIN: float = 10.0            # 한 번 부르고 나면 이만큼은 다시 부르지 않는다
const APACE: float = 0.7             # 앞사람과 벌어지는 시간

var _where: Vector2 = Vector2.ZERO   # 요원이 들킨 자리

func loud() -> bool:
	return not _due.is_empty() or crew.any(func(e: Enemy) -> bool: return e.senses.engaged() or e.senses.noticing() or e.senses.seeking())

func tick(delta: float, p: Player) -> void:
	super(delta, p)
	for d in _due:
		d[0] -= delta
	while not _due.is_empty() and float(_due[0][0]) <= 0.0 and crew.size() < CROWD:
		_due.pop_front()
		_send(1, p)
	for e: Enemy in crew:
		if e.senses.mood == EnemySenses.Mood.LOST and not e.has_meta("leaving"):
			e.set_meta("leaving", true)
			e.home.x += 1500.0         # 못 찾으면 왔던 쪽으로 돌아간다. 화면 밖으로 나가면 사라진다(NightAlarm.tick)

func _raise(p: Player) -> void:
	_hang_up()
	times += 1
	busy = AGAIN
	_where = p.global_position
	for i in night.crew_size():
		_due.append([FIRST + APACE * float(i), 1])
	for e in night.living():
		if not e.senses.engaged() and absf(e.global_position.x - _where.x) < NightRules.HEAR_SHOT:
			e.senses.seek(_where)
	SfxPlayer.play("light_clunk", -2.0)      # 누가 스위치를 올렸다. 그래도 불은 켜지지 않는다
	VeilFace.feel("glad", 1.6)
	night._say("no_power", "차단기를 내리셨으니까 경비들이 불을 못 켜요. 대신 더 몰려올 거예요. 자리부터 옮기세요.", 3.8, true)

func _send(way: int, p: Player) -> void:
	var e: Enemy = _bring(way, p, false)
	e.roused = false
	e.senses.seek(_where)
	crew.append(e)
