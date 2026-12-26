class_name FinalSpark
extends FinalWork

# 방전. 벽의 변압기에서 흘러나온 전기가 바닥과 아래 발코니를 덮는다. 막 2 변전소에서 배운 것이다.
# 딛고 선 요원만 감전된다. 위 발코니로 올라가 벽의 변압기를 쏘면 플러그가 뽑힌다.

const COIL: Vector2 = Vector2(58.0, FinalStage.HIGH - FinalStage.GUN)

var live: float = 0.0                    # 바닥에 흐르는 세기(0~1)
var creep: float = 0.0                   # 예고. 벽에서 퍼져 나간 정도(0~1)
var _coils: Array[FinalKnot] = []
var _arc_t: float = 0.0
var _n: int = 0
var _shock: float = 0.0
var _stung: bool = false                 # 한 번 흐르는 동안 한 번만 감전된다
var _run: float = 0.0
var _light: Node2D = null

const HOT: Color = Color(1.0, 0.62, 0.22)
const RAIL: float = 607.0                # 전기가 타고 오는 구리 레일. 요원의 발보다 조금 앞에 깔려 있다
const LEDGES: Array[Vector2] = [Vector2(92.0, 320.0), Vector2(960.0, 1188.0)]      # 아래 발코니

func build() -> void:
	lead = 1.65                              # 바닥에서 두 층을 올라가야 피할 수 있어 가장 길게 알린다
	span = 1.6
	tail = 0.8
	bite = 0.3
	short_t = 1.1
	for s: float in [-1.0, 1.0]:
		var k := FinalKnot.of(Vector2(40.0, 56.0))
		k.position = COIL if s < 0.0 else Vector2(1280.0 - COIL.x, COIL.y)
		add_child(k)
		_coils.append(k)
	_light = Fx.canvas(self, _paint, 1)

func knot_of(which: int) -> FinalKnot:
	return _coils[0 if which < 0 else 1]

func on_pull() -> void:
	SfxPlayer.play("power_cut", -4.0, 1.5)

func warn(k: float, _delta: float) -> void:
	creep = clampf((k * lead - FLOW) / (lead - FLOW), 0.0, 1.0)

func go() -> void:
	_stung = false
	SfxPlayer.play("spike_hit", 5.0, 0.8, "arc_hit")
	stage.quake(4.0, 0.2)

func act(delta: float) -> void:
	live = move_toward(live, 1.0, delta * 10.0)
	creep = 1.0
	_crackle(delta, 0.05)
	var p: Player = stage.agent()
	if live > 0.6 and not _stung and p.is_on_floor() and stage.under(p.global_position) >= FinalStage.LOW - 2.0:
		_stung = stage.strike(Vector2(0.0, -520.0), 0.1, false, "전기")

func _crackle(delta: float, every: float) -> void:
	_arc_t -= delta
	if _arc_t > 0.0:
		return
	_arc_t = every
	_n += 1
	var x: float = fposmod(float(_n) * 397.0, 1200.0) + 20.0
	Fx.electric_arc(stage.host, Vector2(x, FinalStage.FLOOR - 3.0), Vector2(x + 90.0, FinalStage.FLOOR - 4.0), ElectricArc.LIVE)
	var y: float = FinalStage.LOW - 3.0
	var side_x: float = 100.0 + fposmod(float(_n) * 211.0, 150.0) + (864.0 if _n % 2 == 0 else 0.0)
	Fx.electric_arc(stage.host, Vector2(side_x, y), Vector2(side_x + 64.0, y), ElectricArc.LIVE)

func halt() -> void:
	pass

func wane(delta: float) -> void:
	live = move_toward(live, 0.0, delta * 8.0)
	creep = move_toward(creep, 0.0, delta * 3.0)
	_shock = move_toward(_shock, 0.0, delta * 1.6)

func settle(delta: float) -> void:
	wane(delta)

func grab() -> Vector2:
	return Vector2(640.0 + 408.0 * float(side), FinalStage.LOW)

# 변압기의 높이까지 들어 올린다. 위 발코니의 끝에 막혀 그 옆으로는 더 가지 못한다.
func mend_at() -> Vector2:
	return Vector2(640.0 + 408.0 * float(side), FinalStage.HIGH + 2.0)

func turn_on_hand(h: FinalHand) -> void:
	SfxPlayer.play_at("spike_hit", h.palm(), 6.0, 1.0, "arc_hit")

func land(h: FinalHand) -> void:
	_shock = 1.0
	var from: Vector2 = knot.global_position
	var c: Color = HOT if kept else CYAN          # 끊기로 한 장치는 VEIL 이 쏘는 것이 아니라 제풀에 터진다
	for i in 5:
		Fx.electric_arc(stage.host, from + Vector2(0.0, 8.0 * float(i)), h.palm() + Vector2(-24.0 + 12.0 * float(i), -10.0), c)
	FxLight.flash(h.palm(), c, 3.4, 620.0, 0.6, 60.0, 4.0)

func fire_at(at: Vector2) -> bool:
	var from: Vector2 = COIL if at.x < 640.0 else Vector2(1280.0 - COIL.x, COIL.y)
	if absf(from.x - at.x) > 590.0:           # 방의 한가운데까지 닿는다
		return false
	for i in 4:
		Fx.electric_arc(stage.host, from + Vector2(0.0, -12.0 + 8.0 * float(i)), at + Vector2(-20.0 + 13.0 * float(i), 6.0 * float(i) - 9.0), CYAN)
	SfxPlayer.play_at("spike_hit", at, 5.0, 1.0, "arc_hit")
	return true

func ring_of(which: int) -> Vector2:
	return Vector2(59.0 if which < 0 else 1221.0, COIL.y)

func _process(delta: float) -> void:
	_run += delta
	_light.queue_redraw()
	if BakedRoom.live == null:
		queue_redraw()

func _paint(ci: Node2D) -> void:
	var x: float = COIL.x + 10.0 if side < 0 else 1270.0 - COIL.x
	var hum: float = maxf(creep, live)
	if hum > 0.02 or _shock > 0.02:            # 변압기의 애자 사이에서 먼저 튄다
		var c: Color = CYAN if taken() and not kept else HOT.lerp(ElectricArc.LIVE, live)
		var k: float = maxf(hum, _shock)
		Fx.shape(ci, FxRecipes.K_GLOW, Vector2(x, 330.0), Vector2(40.0, 34.0), Color(c.r, c.g, c.b, 0.75 * k))
		Fx.bolt(ci, Vector2(x - 13.0, 328.0), Vector2(x + 13.0, 326.0), 9.0, Color(c.r, c.g, c.b, 0.9 * k), int(_run * 9.0))
	if hum <= 0.01:
		return
	var from: float = 0.0 if side < 0 else 1280.0
	var to: float = lerpf(from, 1280.0 - from, creep)
	_creep_along(ci, minf(from, to), maxf(from, to), RAIL, FinalStage.FLOOR, 0)
	for i in LEDGES.size():
		var a: float = clampf(minf(from, to), LEDGES[i].x, LEDGES[i].y)
		var b: float = clampf(maxf(from, to), LEDGES[i].x, LEDGES[i].y)
		if b - a > 4.0:
			_creep_along(ci, a, b, FinalStage.LOW + 13.0, FinalStage.LOW, 20 + i * 9)
	if live < 0.98 and creep < 0.98 and creep > 0.02:
		Fx.shape(ci, FxRecipes.K_GLOW, Vector2(to, FinalStage.FLOOR), Vector2(46.0, 26.0), Color(HOT.r, HOT.g, HOT.b, 0.9))

# 한 줄을 따라 흐르는 전기. 예고는 구리를 달구는 가는 주황 줄이고, 흐르기 시작하면 속이 흰 불꽃이 디디는 윗면을 덮는다.
# 요원을 해치는 전기는 어느 방에서나 주황이다. 하늘빛은 VEIL 이 이어받은 전기에만 쓴다.
func _creep_along(ci: Node2D, a: float, b: float, rail_y: float, top: float, form: int) -> void:
	var warn_k: float = creep * (1.0 - live)
	if warn_k > 0.01:
		ci.draw_line(Vector2(a, rail_y), Vector2(b, rail_y), Color(HOT.r, HOT.g, HOT.b, 0.35 + 0.55 * warn_k), 2.5)
		ci.draw_line(Vector2(a, top - 1.0), Vector2(b, top - 1.0), Color(HOT.r, HOT.g, HOT.b, 0.30 + 0.45 * warn_k), 2.0)
		Fx.shape(ci, FxRecipes.K_GLOW, Vector2((a + b) * 0.5, top), Vector2((b - a) * 0.54, 15.0), Color(HOT.r, HOT.g, HOT.b, 0.28 + 0.36 * warn_k))
	if live <= 0.01:
		return
	var hot: Color = ElectricArc.LIVE
	Fx.shape(ci, FxRecipes.K_GLOW, Vector2((a + b) * 0.5, top - 2.0), Vector2((b - a) * 0.54, 24.0), Color(hot.r, hot.g, hot.b, 0.60 * live))
	ci.draw_line(Vector2(a, rail_y), Vector2(b, rail_y), Color(hot.r, hot.g, hot.b, 0.85 * live), 2.5)
	var n: int = maxi(2, int(round((b - a) / 105.0)))
	var one: float = (b - a) / float(n)
	var step: int = int(_run * 10.0) + form
	for i in n:                                # 꺾인 모양만 바뀌고 밝기는 그대로다
		Fx.bolt(ci, Vector2(a + one * float(i), top - 5.0), Vector2(a + one * float(i + 1), top - 5.0), 12.0, Color(hot.r, hot.g, hot.b, 0.95 * live), step + i * 7)
	for i in maxi(1, n - 1):
		var m: float = one * (float(i) + 0.5)
		Fx.bolt(ci, Vector2(a + m, top - 9.0), Vector2(a + m + one, top - 7.0), 15.0, Color(hot.r, hot.g, hot.b, 0.55 * live), int(_run * 7.0) + form + i * 11 + 29)

func _draw() -> void:
	if BakedRoom.live != null:
		return
	for k in _coils:
		draw_rect(Rect2(k.position - Vector2(18.0, 28.0), Vector2(36.0, 56.0)), Color(0.42, 0.34, 0.26))
