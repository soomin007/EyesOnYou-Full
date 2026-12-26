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
const WHEEL: Vector2 = Vector2(13.8, 574.1)      # 손잡이의 축. 깊이 -30 에 있어 화면에서는 VALVE 자리에 보인다
const HOT: Color = Color(1.0, 0.55, 0.2)

var force: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]     # 구멍마다 뿜는 세기(0~1)
var leak: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]      # 뿜기 앞서 새는 김(0~1)
var _first: int = 0                      # 먼저 뿜는 박자. 부를 때마다 바뀐다
var _valves: Array[FinalKnot] = []
var _jet: float = 0.0                    # 밸브에서 손으로 뿜는 김
var _puff_t: float = 0.0
var _wheel: Array[Node2D] = []           # 구운 그림. 밸브의 손잡이
var _turn: Array[float] = [0.0, 0.0]
var _run: float = 0.0
var _light: Node2D = null
var _own: Dictionary = {}                # VEIL 이 셋째 장에서 뿜는 구멍 → 남은 시간

func build() -> void:
	lead = 1.35
	span = BLOW * 2.0 + GAP
	tail = 0.9
	bite = 0.22
	after = 0.7
	short_t = 0.95
	for s: float in [-1.0, 1.0]:
		var k := FinalKnot.of(Vector2(46.0, 48.0))
		k.position = VALVE if s < 0.0 else Vector2(1280.0 - VALVE.x, VALVE.y)
		add_child(k)
		_valves.append(k)
		var n: Node2D = bit("wheel_l" if s < 0.0 else "wheel_r", WHEEL if s < 0.0 else Vector2(1280.0 - WHEEL.x, WHEEL.y), -29)
		if n != null:
			_wheel.append(n)
	_light = Fx.canvas(self, _paint, 1)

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
			stage.strike(Vector2(240.0 * signf(stage.feet().x - VENTS[i] + 0.01), -320.0), 0.2, false, "증기")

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
	_jet = move_toward(_jet, 1.0 if st == S.STRIKE and not kept and t < bite + 0.35 else 0.0, delta * 9.0)

func settle(delta: float) -> void:
	wane(delta)

func grab() -> Vector2:
	return Vector2(640.0 + 428.0 * float(side), FinalStage.FLOOR)

func mend_at() -> Vector2:
	return Vector2(640.0 + 522.0 * float(side), FinalStage.FLOOR - 6.0)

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
	_run += delta
	for i in _wheel.size():                   # 김이 새기 시작하면 손잡이가 열리고, 잦아들면 되돌아 잠긴다
		var mine: bool = side == (-1 if i == 0 else 1) and not (kept and taken())
		var open_k: float = 1.0 if mine and st in [S.PULSE, S.ACT, S.TAKEN, S.STRIKE] and (st != S.PULSE or t > FLOW) else 0.0
		_turn[i] = move_toward(_turn[i], open_k, delta * 1.5)
		_wheel[i].rotation = smoothstep(0.0, 1.0, _turn[i]) * TAU * 1.25 * (1.0 if i == 0 else -1.0)
	_light.queue_redraw()
	if _wheel.is_empty():
		queue_redraw()

# 김 기둥. 그린 너비와 높이가 맞는 너비와 높이다. VEIL 이 뿜는 것은 하늘빛이고, 보스가 뿜는 것은 밑동이 주황이다.
func _paint(ci: Node2D) -> void:
	for i in 5:
		var foot := Vector2(VENTS[i], FinalStage.FLOOR)
		if leak[i] > 0.01 and force[i] < 0.4:
			Fx.shape(ci, FxRecipes.K_GLOW, foot + Vector2(0.0, -8.0), Vector2(HALF * 1.7, 30.0 + 24.0 * leak[i]), Color(HOT.r, HOT.g, HOT.b, 0.30 + 0.55 * leak[i]))
		if force[i] <= 0.01:
			continue
		var ours_k: bool = _own.has(i)
		var tall: float = (FinalStage.FLOOR - roof(i)) * force[i]
		var root_col: Color = CYAN if ours_k else Color(1.0, 0.76, 0.56)
		var top_col: Color = Color(0.62, 0.95, 1.0) if ours_k else Color(0.80, 0.93, 1.0)
		var k: float = smoothstep(0.0, 0.5, force[i])
		Fx.shape(ci, FxRecipes.K_GLOW, foot + Vector2(0.0, -tall * 0.46), Vector2(HALF * 1.7, tall * 0.66), Color(top_col.r, top_col.g, top_col.b, 0.22 * k))
		var n: int = maxi(4, int(tall / 27.0))
		for j in n:
			var f: float = fposmod(_run * 1.55 + float(j) / float(n), 1.0)
			var rise: float = 1.0 - pow(1.0 - f, 1.45)
			var r: float = lerpf(27.0, HALF + 7.0, rise)
			var c: Color = root_col.lerp(top_col, smoothstep(0.02, 0.26, rise))
			Fx.shape(ci, FxRecipes.K_STEAM, foot + Vector2(sin(float(j) * 2.4 + _run * 2.6 + float(i)) * lerpf(2.0, 7.0, rise), -6.0 - rise * maxf(tall - r * 0.8, 0.0)), Vector2(r, r * 1.25),
				Color(c.r, c.g, c.b, 0.58 * k), lerpf(0.12, 0.50, f), j * 7 + i * 3 + 2)
		for j in 3:
			var reach: float = minf(tall * 0.42, 50.0 + 10.0 * sin(_run * 15.0 + float(j) * 2.1))
			ci.draw_set_transform(foot + Vector2((float(j) - 1.0) * 19.0, -8.0 - reach), PI * 0.5 + (float(j) - 1.0) * 0.08, Vector2.ONE)
			Fx.shape(ci, FxRecipes.K_STREAK, Vector2.ZERO, Vector2(reach, 14.0), Color(top_col.r, top_col.g, top_col.b, 0.36 * k), 0.0, j)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		Fx.shape(ci, FxRecipes.K_GLOW, foot + Vector2(0.0, -4.0), Vector2(HALF * 1.6, 30.0), Color(root_col.r, root_col.g, root_col.b, 0.75 * k))
	if _jet > 0.01:                            # 빼앗은 밸브에서 집게로 뿜는 김
		var x: float = VALVE.x if side < 0 else 1280.0 - VALVE.x
		var way: float = -float(side)
		Fx.shape(ci, FxRecipes.K_GLOW, Vector2(x + way * 90.0, VALVE.y), Vector2(130.0, 56.0), Color(CYAN.r, CYAN.g, CYAN.b, 0.40 * _jet))
		for j in 9:
			var f: float = fposmod(_run * 2.6 + float(j) / 9.0, 1.0)
			var r: float = lerpf(13.0, 40.0, f)
			Fx.shape(ci, FxRecipes.K_STEAM, Vector2(x + way * (14.0 + 176.0 * f), VALVE.y - 6.0 * f + sin(float(j) * 2.1 + _run * 9.0) * 8.0 * f), Vector2(r * 1.25, r),
				Color(0.72, 0.95, 1.0, 0.62 * _jet * (1.0 - 0.6 * f)), lerpf(0.10, 0.55, f), j * 9 + 5)

func _draw() -> void:
	if not _wheel.is_empty():
		return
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
