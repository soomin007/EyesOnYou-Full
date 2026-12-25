class_name FinalSteam
extends FinalWork

# 증기. 바닥의 분출구 다섯에서 두 박자로 기둥이 솟는다. 막 2 냉각실에서 배운 것이다.
# 기둥은 아래 발코니의 격자를 뚫고 올라간다. 기둥 사이에 서 있으면 두 박자를 다 비껴 선 채로 벽의 밸브를 쏠 수 있다.

const VENTS: Array[float] = [200.0, 440.0, 640.0, 840.0, 1080.0]
const HALF: float = 38.0                 # 기둥의 반 너비
const TALL: float = 260.0
const BEATS: Array = [[0, 2, 4], [1, 3]]
const BLOW: float = 0.95                 # 한 박자가 뿜는 시간
const GAP: float = 0.45                  # 박자 사이. 다음에 뿜을 구멍에서 김이 새어 나온다
const VALVE: Vector2 = Vector2(28.0, FinalStage.FLOOR - FinalStage.GUN)

var force: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]     # 구멍마다 뿜는 세기(0~1)
var leak: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]      # 뿜기 앞서 새는 김(0~1)
var _first: int = 0                      # 먼저 뿜는 박자. 부를 때마다 바뀐다
var _valves: Array[FinalKnot] = []
var _jet: float = 0.0                    # 밸브에서 손으로 뿜는 김
var _puff_t: float = 0.0
var _own: Dictionary = {}                # VEIL 이 셋째 장에서 뿜는 구멍 → 남은 시간

func build() -> void:
	lead = 1.35
	span = BLOW * 2.0 + GAP
	tail = 0.9
	bite = 0.22
	after = 0.7
	for s: float in [-1.0, 1.0]:
		var k := FinalKnot.of(Vector2(46.0, 48.0))
		k.position = VALVE if s < 0.0 else Vector2(1280.0 - VALVE.x, VALVE.y)
		add_child(k)
		_valves.append(k)

func knot_of(which: int) -> FinalKnot:
	return _valves[0 if which < 0 else 1]

func on_pull() -> void:
	_first = 1 - _first

func _beat(i: int) -> Array:
	return BEATS[(_first + i) % 2]

func warn(k: float, delta: float) -> void:
	for v: int in _beat(0):
		leak[v] = clampf((k * lead - 0.45) / 0.5, 0.0, 1.0)
	_hiss(delta)

func go() -> void:
	_burst(_beat(0))

func act(delta: float) -> void:
	var second: bool = t >= BLOW + GAP
	if second and t - delta < BLOW + GAP:
		_burst(_beat(1))
	for i in 5:
		var on: bool = (i in _beat(0) and t < BLOW) or (i in _beat(1) and second)
		force[i] = move_toward(force[i], 1.0 if on else 0.0, delta * (12.0 if on else 6.0))
		leak[i] = 1.0 if i in _beat(1) and t > BLOW - 0.15 and not second else 0.0
	_hiss(delta)
	for i in 5:
		if force[i] > 0.5 and stage.frame().intersects(column(i)):
			stage.strike(Vector2(240.0 * signf(stage.feet().x - VENTS[i] + 0.01), -320.0), 0.2, false)

# 김이 솟는 높이의 끝. 위에 걸린 추와 가운데 발판에는 막히고, 아래 발코니의 격자는 뚫고 올라간다.
func roof(i: int) -> float:
	var top: float = FinalStage.FLOOR - TALL
	if i == 2 and is_instance_valid(stage.deck):
		return maxf(top, FinalDeck.AT.z + 24.0)
	if i in [1, 3] and not stage.weight.gone:
		return maxf(top, stage.weight.tops[i / 2] + FinalWeight.BODY.y)
	return top

func column(i: int) -> Rect2:
	var top: float = roof(i)
	return Rect2(VENTS[i] - HALF + 9.0, top, (HALF - 9.0) * 2.0, FinalStage.FLOOR - top)

func _burst(which: Array, ours: bool = false) -> void:
	if ours:
		SfxPlayer.play("spike_hit", 4.0, 0.8, "steam_hit")
	else:
		SfxPlayer.play("hatch_open", 8.0, 1.2, "boss_steam")
	for v: int in which:
		Fx.steam_puff(stage.host, Vector2(VENTS[v], FinalStage.FLOOR - 6.0), Vector2.UP, 2.0)

func _hiss(delta: float) -> void:
	_puff_t -= delta
	if _puff_t > 0.0:
		return
	_puff_t = 0.13
	for i in 5:
		if leak[i] > 0.0:
			Fx.steam_puff(stage.host, Vector2(VENTS[i], FinalStage.FLOOR - 4.0), Vector2.UP, 0.45 + 0.35 * leak[i])

func halt() -> void:
	for i in 5:
		leak[i] = 0.0

func wane(delta: float) -> void:
	for i in 5:
		if not _own.has(i):
			force[i] = move_toward(force[i], 0.0, delta * 6.0)
	_jet = move_toward(_jet, 1.0 if st == S.STRIKE and t < bite + 0.35 else 0.0, delta * 9.0)

func settle(delta: float) -> void:
	wane(delta)

func grab() -> Vector2:
	return Vector2(640.0 + 530.0 * float(side), FinalStage.FLOOR)

func turn_on_hand(_h: FinalHand) -> void:
	SfxPlayer.play("spike_hit", 4.0, 0.8, "steam_hit")

func land(h: FinalHand) -> void:
	var at: Vector2 = h.palm()
	for i in 4:
		Fx.steam_puff(stage.host, at + Vector2(-26.0 * float(side) * float(i), 0.0), Vector2(-float(side), -0.5).normalized(), 2.4 - 0.3 * float(i))

func fire_at(at: Vector2) -> bool:
	for i in 5:
		if absf(VENTS[i] - at.x) < 96.0 and at.y > FinalStage.FLOOR - TALL - 70.0 and not _own.has(i):
			_own[i] = 0.55
			_burst([i], true)
			return true
	return false

func _process(delta: float) -> void:
	for i: int in _own.keys():
		_own[i] = float(_own[i]) - delta
		force[i] = move_toward(force[i], 1.0 if float(_own[i]) > 0.0 else 0.0, delta * 12.0)
		if float(_own[i]) <= -0.2:
			_own.erase(i)
	queue_redraw()

func _draw() -> void:
	for i in 5:
		draw_rect(Rect2(VENTS[i] - HALF, FinalStage.FLOOR, HALF * 2.0, 8.0), Color(0.20, 0.22, 0.26))
		if force[i] > 0.01:
			var col: Color = Color(0.70, 0.95, 1.0, 0.55 * force[i]) if _own.has(i) else Color(0.88, 0.90, 0.95, 0.55 * force[i])
			var tall: float = (FinalStage.FLOOR - roof(i)) * force[i]
			draw_rect(Rect2(VENTS[i] - HALF, FinalStage.FLOOR - tall, HALF * 2.0, tall), col)
	for k in _valves:
		draw_circle(k.position, 22.0, Color(0.55, 0.22, 0.18))
	if _jet > 0.0:
		var x: float = VALVE.x if side < 0 else 1280.0 - VALVE.x
		draw_rect(Rect2(minf(x, x - 190.0 * float(side)), VALVE.y - 40.0, 190.0, 80.0), Color(0.75, 0.95, 1.0, 0.5 * _jet))
