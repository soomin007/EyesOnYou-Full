class_name CutFire
extends Node2D

# 파기한 판의 불. 두 가지를 그린다. 폭발이 난 자리의 바닥에 남아 타는 불(add)과, 승강로를 아래에서부터 채우며 올라오는 불(rise)이다.
# 그림뿐이다. 요원이 데는 것은 방의 대본(CutBlaze, CutShaft)이 정한다.

const HOT: Color = Color(1.0, 0.54, 0.17)
const COAL: Color = Color(0.115, 0.030, 0.014)     # 불의 밑동을 덮은 숯과 연기

var rise: float = INF                    # 이 높이까지 불이 찼다. 없으면 INF
var span: Vector2 = Vector2(0.0, 1280.0)
var _spots: Array = []                   # [자리, 반너비, 높이, 나이, 남아 있을 시간, 무늬]
var _t: float = 0.0
var _coal: Node2D = null                 # 불 앞의 숯과 연기. 빛이 아니라서 따로 그린다
var _ash: Node2D = null                  # 그 위에서 일렁이는 빛

static func of(host: Node2D, z: int) -> CutFire:
	var f := CutFire.new()
	f.material = Fx.material()
	f.z_index = z
	host.add_child(f)
	f._coal = Node2D.new()
	f._coal.draw.connect(f._draw_coal)
	f.add_child(f._coal)
	f._ash = Fx.canvas(f, f._draw_ash)
	return f

func add(at: Vector2, half: float, tall: float, secs: float) -> void:
	_spots.append([at, half, tall, 0.0, secs, randi() % 60])
	if _spots.size() > 12:
		_spots.pop_front()

func _process(delta: float) -> void:
	_t += delta
	for i in range(_spots.size() - 1, -1, -1):
		_spots[i][3] = float(_spots[i][3]) + delta
		if float(_spots[i][3]) > float(_spots[i][4]):
			_spots.remove_at(i)
	var wave: float = 0.5 + 0.5 * sin(_t * 8.0) * sin(_t * 3.1)      # 불빛이 벽에서 일렁인다
	if is_finite(rise):
		FxLight.hold(Vector2(lerpf(span.x, span.y, 0.22 + 0.10 * wave), rise + 20.0), HOT, 0.80 + 0.30 * wave, 640.0, 80.0)
		FxLight.hold(Vector2(lerpf(span.x, span.y, 0.80 - 0.08 * wave), rise + 10.0), HOT, 1.05 - 0.25 * wave, 640.0, 80.0)
	for s: Array in _spots:
		if float(s[1]) > 50.0:
			FxLight.hold((s[0] as Vector2) + Vector2(0.0, -46.0), HOT, (0.85 + 0.35 * wave) * _k(s), 460.0, 60.0)
	queue_redraw()
	if is_finite(rise):
		_coal.queue_redraw()
		_ash.queue_redraw()

func _k(s: Array) -> float:
	return clampf(float(s[3]) / 0.25, 0.0, 1.0) * clampf((float(s[4]) - float(s[3])) / 1.2, 0.0, 1.0)

func _draw() -> void:
	for s: Array in _spots:
		var k: float = _k(s)
		var at: Vector2 = s[0]
		var half: float = s[1]
		var tall: float = float(s[2]) * (0.55 + 0.45 * k)
		Fx.shape(self, FxRecipes.K_GLOW, at + Vector2(0.0, -tall * 0.45), Vector2(half * 1.9, tall * 1.25), Color(1.0, 0.40, 0.10, 0.42 * k))
		for i in 3:
			var off: float = (float(i) - 1.0) * half * 0.62
			var h: float = tall * [0.72, 1.0, 0.62][i] * (0.92 + 0.08 * sin(_t * 7.0 + float(i) * 2.0))
			Fx.shape(self, FxRecipes.K_FLAME, at + Vector2(off, -h * 0.5), Vector2(half * 0.58, h * 0.5), Color(HOT.r, HOT.g + 0.08 * float(i % 2), HOT.b, k), fposmod(_t * (0.75 + 0.1 * float(i)) + float(i) * 0.37, 1.0), int(s[5]) + i)
		_embers(at.x - half, at.x + half, at.y - tall * 0.5, 5, 170.0, k, int(s[5]))
	if is_finite(rise):
		_draw_rise()

# 아래에서 차오르는 불. 윗변은 곧지 않다. 혀마다 높이와 때가 다르고, 뒤의 줄은 높고 어둡고 앞의 줄은 낮고 밝다.
# 혀의 몸통이 rise 에 오도록 밑동을 내려 두었다. 가는 끝만 그 위로 나온다. 데는 자리(CutShaft)와 보이는 것이 같아야 한다.
# 밑동은 숯과 연기가 덮는다. 눈부신 노란색이 화면의 절반을 채우지 않고, 불이 어디에 붙어 있는지도 보인다.
func _draw_rise() -> void:
	var y: float = rise
	var wide: float = span.y - span.x
	for i in 3:
		Fx.shape(self, FxRecipes.K_GLOW, Vector2(span.x + wide * (0.18 + 0.32 * float(i)), y + 70.0), Vector2(420.0, 230.0), Color(1.0, 0.36, 0.09, 0.40 + 0.08 * sin(_t * 5.0 + float(i) * 2.0)))
	for row in 3:
		var n: int = 7 + row
		for i in n:
			var x: float = span.x + wide * (float(i) + 0.5 + 0.28 * sin(float(i * 3 + row) * 1.7)) / float(n)
			var beat: float = 0.5 + 0.5 * sin(_t * (2.1 + 0.4 * float(row)) + float(i) * 2.3 + float(row))
			var h: float = [330.0, 250.0, 190.0][row] * (0.62 + 0.38 * beat)
			var foot: float = y + [226.0, 206.0, 178.0][row]
			Fx.shape(self, FxRecipes.K_FLAME, Vector2(x, foot - h * 0.5), Vector2([92.0, 80.0, 72.0][row], h * 0.5),
				Color([0.92, 1.0, 1.0][row], [0.32, 0.46, 0.60][row], [0.08, 0.13, 0.22][row], [0.80, 0.92, 1.0][row]),
				fposmod(_t * (0.62 + 0.12 * float(row)) + float(i) * 0.31, 1.0), i * 5 + row)
	_embers(span.x, span.y, y, 26, 520.0, 1.0, 3)

func _draw_coal() -> void:
	if not is_finite(rise):
		return
	var n: int = 24
	var top := PackedVector2Array()
	var mid := PackedVector2Array()
	for i in n + 1:
		var x: float = lerpf(span.x, span.y, float(i) / float(n))
		var bump: float = 20.0 * sin(float(i) * 1.9) + 12.0 * sin(float(i) * 4.3 + 1.0) + 5.0 * sin(_t * 1.7 + float(i))
		top.append(Vector2(x, rise + 74.0 + bump))
		mid.append(Vector2(x, rise + 178.0 + bump * 0.5))
	for i in n:
		_coal.draw_polygon(PackedVector2Array([top[i], top[i + 1], mid[i + 1], mid[i]]), PackedColorArray([Color(COAL, 0.0), Color(COAL, 0.0), COAL, COAL]))
		var deep: float = rise + 1700.0
		_coal.draw_polygon(PackedVector2Array([mid[i], mid[i + 1], Vector2(mid[i + 1].x, deep), Vector2(mid[i].x, deep)]),
			PackedColorArray([COAL, COAL, COAL.darkened(0.6), COAL.darkened(0.6)]))

# 숯 속에서 천천히 밝아졌다 어두워지는 불씨
func _draw_ash(ci: Node2D) -> void:
	if not is_finite(rise):
		return
	for i in 14:
		var x: float = lerpf(span.x, span.y, fposmod(float(i) * 0.381 + 0.07, 1.0))
		var y: float = rise + 190.0 + 46.0 * float(i % 5) + 18.0 * sin(float(i) * 2.1)
		var k: float = 0.5 + 0.5 * sin(_t * (0.9 + 0.13 * float(i % 4)) + float(i) * 1.9)
		Fx.shape(ci, FxRecipes.K_GLOW, Vector2(x, y), Vector2(120.0, 42.0), Color(1.0, 0.30, 0.07, 0.10 + 0.22 * k))

func _embers(x0: float, x1: float, y: float, n: int, high: float, k: float, key: int) -> void:
	for i in n:
		var run: float = _t * (0.34 + 0.05 * float(i % 4)) + float(i) * 0.137
		var f: float = fposmod(run, 1.0)
		var x: float = lerpf(x0, x1, fposmod(sin(float(i * 7 + key) + floorf(run) * 3.1) * 43.7, 1.0)) + sin(_t * 2.6 + float(i)) * 14.0
		Fx.shape(self, FxRecipes.K_CORE, Vector2(x, y - high * f), Vector2.ONE * (3.2 - 1.8 * f), Color(1.0, 0.66, 0.28, k * (1.0 - f)))
