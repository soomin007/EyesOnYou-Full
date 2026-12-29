class_name CutFire
extends Node2D

# 파기한 판의 불. 두 가지를 그린다. 폭발이 난 자리의 바닥에 남아 타는 불(add)과, 승강로를 아래에서부터 채우며 올라오는 불(rise)이다.
# 그림뿐이다. 요원이 데는 것은 방의 대본(CutBlaze, CutShaft)이 정한다.

const HOT: Color = Color(1.0, 0.54, 0.17)
const WALL: String = "res://assets/shaders/fire_wall.gdshader"
const OVER: float = 480.0                # 불의 윗변보다 이만큼 위까지 그린다. 높은 혀와 연기가 들어간다
const UNDER: float = 1700.0

var rise: float = INF                    # 이 높이까지 불이 찼다. 없으면 INF
var span: Vector2 = Vector2(0.0, 1280.0)
var _spots: Array = []                   # [자리, 반너비, 높이, 나이, 남아 있을 시간, 무늬, 그림]
var _t: float = 0.0
var _wall: ColorRect = null               # 차오르는 불의 그림. rise 가 정해지면 만든다

static func of(host: Node2D, z: int) -> CutFire:
	var f := CutFire.new()
	f.material = Fx.material()
	f.z_index = z
	host.add_child(f)
	return f

func add(at: Vector2, half: float, tall: float, secs: float) -> void:
	var key: int = randi() % 60
	var pic: ColorRect = _flames(Vector2(half * 2.6, tall * 1.7), tall * 1.7, Vector2(tall * 0.45, tall * 1.15), 260.0, 1.0, float(key) * 0.37)
	pic.position = at - Vector2(half * 1.3, tall * 1.7)
	_spots.append([at, half, tall, 0.0, secs, key, pic])
	if _spots.size() > 12:
		(_spots.pop_front()[6] as Node).queue_free()

# 불 한 장. 위왼쪽 끝이 자리다.
func _flames(size: Vector2, front: float, tongue: Vector2, grain: float, on_floor: float, key: float) -> ColorRect:
	var m := ShaderMaterial.new()
	m.shader = load(WALL)
	for one: Array in [["noise_tex", Fx._NOISE], ["size", size], ["front", front], ["tongue", tongue], ["grain", grain], ["patch", on_floor], ["key", key]]:
		m.set_shader_parameter(str(one[0]), one[1])
	var s := ColorRect.new()             # 무늬 그림을 여기에도 붙이면 안 된다. 그 그림의 반복이 꺼져서 결이 줄무늬로 늘어난다
	s.size = size
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.material = m
	s.show_behind_parent = true          # 불티와 불빛은 불 위에 그린다
	add_child(s)
	return s

func _process(delta: float) -> void:
	_t += delta
	for i in range(_spots.size() - 1, -1, -1):
		_spots[i][3] = float(_spots[i][3]) + delta
		if float(_spots[i][3]) > float(_spots[i][4]):
			(_spots[i][6] as Node).queue_free()
			_spots.remove_at(i)
	var wave: float = 0.5 + 0.5 * sin(_t * 8.0) * sin(_t * 3.1)      # 불빛이 벽에서 일렁인다
	if is_finite(rise):
		FxLight.hold(Vector2(lerpf(span.x, span.y, 0.22 + 0.10 * wave), rise + 20.0), HOT, 0.80 + 0.30 * wave, 640.0, 80.0)
		FxLight.hold(Vector2(lerpf(span.x, span.y, 0.80 - 0.08 * wave), rise + 10.0), HOT, 1.05 - 0.25 * wave, 640.0, 80.0)
	for s: Array in _spots:
		_burn(s[6], _k(s))
		if float(s[1]) > 50.0:
			FxLight.hold((s[0] as Vector2) + Vector2(0.0, -46.0), HOT, (0.85 + 0.35 * wave) * _k(s), 460.0, 60.0)
	queue_redraw()
	if is_finite(rise):
		if _wall == null:
			_wall = _flames(Vector2(span.y - span.x, OVER + UNDER), OVER, Vector2(50.0, 190.0), 520.0, 0.0, 0.0)
		_wall.position = Vector2(span.x, rise - OVER)
		_burn(_wall, 1.0)

func _burn(pic: ColorRect, k: float) -> void:
	(pic.material as ShaderMaterial).set_shader_parameter("t", _t)
	(pic.material as ShaderMaterial).set_shader_parameter("lit", k)

func _k(s: Array) -> float:
	return clampf(float(s[3]) / 0.25, 0.0, 1.0) * clampf((float(s[4]) - float(s[3])) / 1.2, 0.0, 1.0)

func _draw() -> void:
	for s: Array in _spots:
		var k: float = _k(s)
		var at: Vector2 = s[0]
		var half: float = s[1]
		var tall: float = s[2]
		Fx.shape(self, FxRecipes.K_GLOW, at + Vector2(0.0, -tall * 0.45), Vector2(half * 1.9, tall * 1.25), Color(1.0, 0.40, 0.10, 0.30 * k))
		_embers(at.x - half, at.x + half, at.y - tall * 0.5, 5, 170.0, k, int(s[5]))
	if is_finite(rise):
		var wide: float = span.y - span.x
		for i in 3:
			Fx.shape(self, FxRecipes.K_GLOW, Vector2(span.x + wide * (0.18 + 0.32 * float(i)), rise - 60.0), Vector2(420.0, 300.0), Color(1.0, 0.36, 0.09, 0.20 + 0.05 * sin(_t * 5.0 + float(i) * 2.0)))
		_embers(span.x, span.y, rise, 26, 520.0, 1.0, 3)

func _embers(x0: float, x1: float, y: float, n: int, high: float, k: float, key: int) -> void:
	for i in n:
		var run: float = _t * (0.34 + 0.05 * float(i % 4)) + float(i) * 0.137
		var f: float = fposmod(run, 1.0)
		var x: float = lerpf(x0, x1, fposmod(sin(float(i * 7 + key) + floorf(run) * 3.1) * 43.7, 1.0)) + sin(_t * 2.6 + float(i)) * 14.0
		Fx.shape(self, FxRecipes.K_CORE, Vector2(x, y - high * f), Vector2.ONE * (3.2 - 1.8 * f), Color(1.0, 0.66, 0.28, k * (1.0 - f)))
