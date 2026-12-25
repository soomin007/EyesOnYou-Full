class_name FinalSpark
extends FinalWork

# 방전. 벽의 변압기에서 흘러나온 전기가 바닥과 아래 발코니를 덮는다. 막 2 변전소에서 배운 것이다.
# 딛고 선 요원만 감전된다. 위 발코니로 올라가 벽의 변압기를 쏘면 매듭이 끊긴다.

const COIL: Vector2 = Vector2(58.0, FinalStage.HIGH - FinalStage.GUN)

var live: float = 0.0                    # 바닥에 흐르는 세기(0~1)
var creep: float = 0.0                   # 예고. 벽에서 퍼져 나간 정도(0~1)
var _coils: Array[FinalKnot] = []
var _arc_t: float = 0.0
var _n: int = 0
var _shock: float = 0.0

func build() -> void:
	lead = 1.65                              # 바닥에서 두 층을 올라가야 피할 수 있어 가장 길게 알린다
	span = 1.6
	tail = 0.8
	bite = 0.3
	for s: float in [-1.0, 1.0]:
		var k := FinalKnot.of(Vector2(40.0, 56.0))
		k.position = COIL if s < 0.0 else Vector2(1280.0 - COIL.x, COIL.y)
		add_child(k)
		_coils.append(k)

func knot_of(which: int) -> FinalKnot:
	return _coils[0 if which < 0 else 1]

func on_pull() -> void:
	SfxPlayer.play("power_cut", -4.0, 1.5)

func warn(k: float, _delta: float) -> void:
	creep = clampf((k * lead - FLOW) / (lead - FLOW), 0.0, 1.0)

func go() -> void:
	SfxPlayer.play("spike_hit", 5.0, 0.8, "arc_hit")
	stage.quake(4.0, 0.2)

func act(delta: float) -> void:
	live = move_toward(live, 1.0, delta * 10.0)
	creep = 1.0
	_crackle(delta, 0.05)
	var p: Player = stage.agent()
	if live > 0.6 and p.is_on_floor() and stage.under(p.global_position) >= FinalStage.LOW - 2.0:
		stage.strike(Vector2(0.0, -520.0), 0.1, false)

func _crackle(delta: float, every: float) -> void:
	_arc_t -= delta
	if _arc_t > 0.0:
		return
	_arc_t = every
	_n += 1
	var x: float = fposmod(float(_n) * 397.0, 1200.0) + 20.0
	Fx.electric_arc(stage.host, Vector2(x, FinalStage.FLOOR - 3.0), Vector2(x + 90.0, FinalStage.FLOOR - 4.0))
	var y: float = FinalStage.LOW - 3.0
	var side_x: float = 100.0 + fposmod(float(_n) * 211.0, 150.0) + (864.0 if _n % 2 == 0 else 0.0)
	Fx.electric_arc(stage.host, Vector2(side_x, y), Vector2(side_x + 64.0, y))

func halt() -> void:
	pass

func wane(delta: float) -> void:
	live = move_toward(live, 0.0, delta * 8.0)
	creep = move_toward(creep, 0.0, delta * 3.0)
	_shock = move_toward(_shock, 0.0, delta * 1.6)

func settle(delta: float) -> void:
	wane(delta)

func grab() -> Vector2:
	return Vector2(640.0 + 432.0 * float(side), FinalStage.LOW)

func turn_on_hand(h: FinalHand) -> void:
	SfxPlayer.play_at("spike_hit", h.palm(), 6.0, 1.0, "arc_hit")

func land(h: FinalHand) -> void:
	_shock = 1.0
	var from: Vector2 = knot.global_position
	for i in 5:
		Fx.electric_arc(stage.host, from + Vector2(0.0, 8.0 * float(i)), h.palm() + Vector2(-24.0 + 12.0 * float(i), -10.0))
	FxLight.flash(h.palm(), Fx.ARC_BLUE, 3.4, 620.0, 0.6, 60.0, 4.0)

func fire_at(at: Vector2) -> bool:
	var from: Vector2 = COIL if at.x < 640.0 else Vector2(1280.0 - COIL.x, COIL.y)
	if absf(from.x - at.x) > 560.0:
		return false
	for i in 4:
		Fx.electric_arc(stage.host, from + Vector2(0.0, -12.0 + 8.0 * float(i)), at + Vector2(-20.0 + 13.0 * float(i), 6.0 * float(i) - 9.0))
	SfxPlayer.play_at("spike_hit", at, 5.0, 1.0, "arc_hit")
	return true

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	for k in _coils:
		draw_rect(Rect2(k.position - Vector2(18.0, 28.0), Vector2(36.0, 56.0)), Color(0.42, 0.34, 0.26))
	var glow: float = maxf(live, creep * 0.35)
	if glow <= 0.01:
		return
	var col := Color(0.55, 0.80, 1.0, 0.75 * glow)
	var from: float = 0.0 if side < 0 else 1280.0
	var to: float = lerpf(from, 1280.0 - from, creep)
	draw_line(Vector2(from, FinalStage.FLOOR - 2.0), Vector2(to, FinalStage.FLOOR - 2.0), col, 5.0)
	for d: Vector2 in [Vector2(96.0, 320.0), Vector2(960.0, 1184.0)]:
		var a: float = clampf(minf(from, to), d.x, d.y)
		var b: float = clampf(maxf(from, to), d.x, d.y)
		if b > a:
			draw_line(Vector2(a, FinalStage.LOW - 2.0), Vector2(b, FinalStage.LOW - 2.0), col, 5.0)
