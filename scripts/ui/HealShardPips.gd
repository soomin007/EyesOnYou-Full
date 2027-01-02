class_name HealShardPips
extends Control

# 회복 조각이 몇 개 모였는지 보여 주는 작은 하트. 네 조각으로 갈라져 있고, 얻을 때마다 왼쪽 위부터 시계 방향으로 찬다.
# 값은 GameState.heal_shards 에서 스스로 읽으므로 아무 데나 붙이면 된다. 조각이 없는 "견습 요원"에서는 보이지 않는다.
# 조각을 얻는 순간에는 요원의 머리 위에도 같은 그림이 잠깐 뜬다(pop_over). 싸우는 동안 눈은 화면 모서리에 없다.

const DRAW_K: float = 0.70            # 체력 하트(0.92)보다 작다. 체력 한 칸으로 읽히면 안 된다
const GAP: float = 3.4                # 조각 사이의 틈(하트의 단위 길이. 그릴 때 DRAW_K 를 곱한다). 몇 개인지 셀 수 있어야 한다
const FRESH_SEC: float = 0.35         # 새로 찬 조각의 흰빛이 제 색으로 가라앉는 시간
const EMPTY_COL: Color = Color(0.60, 0.64, 0.70, 0.30)

static var _cells: Array[PackedVector2Array] = []

var _count: int = 0
var _was: int = 0
var _t: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(24.0, 28.0)
	visible = not GameState.story_mode
	_count = GameState.heal_shards
	_was = _count

func _process(delta: float) -> void:
	if GameState.heal_shards != _count:
		_was = _count
		_count = GameState.heal_shards
		_t = FRESH_SEC
		queue_redraw()
	elif _t > 0.0:
		_t = maxf(0.0, _t - delta)
		queue_redraw()

func _draw() -> void:
	paint(self, size * 0.5, DRAW_K, _count, _was, _t / FRESH_SEC)

# 갈라진 하트 하나. was 에서 count 로 바뀐 조각은 fresh(1 이 막 바뀐 순간, 0 이 다 가라앉음)만큼 희다.
static func paint(ci: CanvasItem, at: Vector2, k: float, count: int, was: int, fresh: float) -> void:
	if _cells.is_empty():
		_cut()
	ci.draw_set_transform(at, 0.0, Vector2(k, k))
	for i in _cells.size():
		var col: Color = EMPTY_COL
		if i < count:
			col = UiKit.HEAL.lerp(Color.WHITE, fresh if i >= was else 0.0)
		elif i < was:
			col = EMPTY_COL.lerp(Color.WHITE, fresh)
		var line: PackedVector2Array = _cells[i].duplicate()
		line.append(line[0])
		ci.draw_colored_polygon(_cells[i], col)
		ci.draw_polyline(line, col, 2.25, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# 체력 하트와 같은 윤곽을 세로와 가로로 갈라 네 조각을 만든다.
static func _cut() -> void:
	var heart: PackedVector2Array = HeartRow.outline(Vector2.ZERO, 1.0)
	heart.remove_at(heart.size() - 1)          # 끝점이 시작점과 겹쳐 있으면 자르기가 실패한다
	var g: float = GAP * 0.5
	for q in [Rect2(-20.0, -20.0, 20.0 - g, 19.0 - g), Rect2(g, -20.0, 20.0 - g, 19.0 - g),
			Rect2(g, -1.0 + g, 20.0 - g, 20.0), Rect2(-20.0, -1.0 + g, 20.0 - g, 20.0)]:
		var r: Rect2 = q
		var box := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		_cells.append(Geometry2D.intersect_polygons(heart, box)[0])

# 요원의 머리 위에 지금 몇 조각인지 잠깐 띄운다. 이미 떠 있으면 시간을 처음부터 다시 센다.
static func pop_over(who: Node2D) -> void:
	if GameState.story_mode:
		return
	var p := who.get_node_or_null("HealPop") as Pop
	if p == null:
		p = Pop.new()
		p.name = "HealPop"
		who.add_child(p)
	p.restart()

class Pop extends Node2D:
	const HIGH: float = -80.0
	const LIFE: float = 0.9
	const FADE: float = 0.25
	var _left: float = LIFE
	var _n: int = 0       # 얻은 순간의 개수. 네 개째는 곧 체력으로 바뀌지만 여기서는 가득 찬 채로 사라진다
	func _ready() -> void:
		z_index = 12
	func restart() -> void:
		_left = LIFE
		_n = GameState.heal_shards
		position = Vector2(0.0, _spot())
		queue_redraw()
	# 주운 총에 남은 탄이 같은 자리에 떠 있으면 그 위다. 조각을 얻자마자 총을 집기도 하므로 떠 있는 동안 계속 본다.
	func _spot() -> float:
		var arm: Variant = get_parent().get("arm")
		return float(arm.call("top")) - 18.0 if arm is Node and is_instance_valid(arm) else HIGH
	func _process(delta: float) -> void:
		_left -= delta
		if _left <= 0.0:
			queue_free()
			return
		position.y = minf(position.y, _spot())
		modulate.a = minf(1.0, _left / FADE)
		queue_redraw()
	func _draw() -> void:
		draw_colored_polygon(HeartRow.outline(Vector2(0.0, 0.2), DRAW_K * 1.32).slice(0, -1), Color(0.03, 0.04, 0.06, 0.78))
		HealShardPips.paint(self, Vector2.ZERO, DRAW_K, _n, _n - 1, clampf(1.0 - (LIFE - _left) / FRESH_SEC, 0.0, 1.0))
