class_name FinalMarks
extends Node2D

# 싸움 위에 얹는 표시와, 두 팔이 맞당겨 거는 케이블을 그린다. 장치로 가는 케이블은 FinalWire 가 그린다.
# 표시는 지하철에서 배운 것과 같다. 네 모서리의 꺾쇠가 쏠 자리이고, 그 밑의 짧은 줄이 남은 발 수다.

const EACH: float = 0.30                 # 처음에 케이블을 보여 줄 때 한 쌍과 다음 쌍 사이
const RUN: float = 0.55                  # 빛 한 줄기가 장치까지 가는 시간
const REVEAL: float = 3.0
const SIGHT: Rect2 = Rect2(5.0, 5.0, 1270.0, 710.0)

var stage: FinalStage = null
var _show: float = -1.0                  # 고리에서 모든 장치로 빛이 뻗는 것을 처음 보여 주는 동안 흐른 시간
var _k: Dictionary = {}                  # 장치마다 표시가 뜬 정도(0~1)
var _strand: FinalStrand = null          # 두 팔이 맞당긴 케이블
var _light: Node2D = null

func _ready() -> void:
	z_index = 4
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_strand = FinalStrand.hang(self, -4, 0)
	_light = Fx.canvas(self, _paint)

# 고리에서 장치 다섯으로 빛이 차례로 뻗는다. 싸움이 시작되기 전에 무엇이 무엇에 이어져 있는지를 그림으로 먼저 보여 주는 것이다.
func reveal() -> void:
	_show = 0.0

func _process(delta: float) -> void:
	if _show >= 0.0:
		_reveal(delta)
	for w in stage.works:
		var on: bool = w.knot != null and w.knot.open
		_k[w] = move_toward(float(_k.get(w, 0.0)), 1.0 if on else 0.0, delta * (7.0 if on else 11.0))
	_lay_strand()
	_light.queue_redraw()

func _reveal(delta: float) -> void:
	var was: int = int(_show / EACH)
	_show += delta
	var now: int = int(_show / EACH)
	if now != was and now <= stage.works.size():
		SfxPlayer.play("letter_pluck", 0.0, pow(1.122, float(now - 1)))
	var fade: float = 1.0 - smoothstep(REVEAL - 0.5, REVEAL, _show)
	for i in FinalRing.ORDER.size():
		var u: float = clampf((_show - EACH * float(i + 1)) / RUN, 0.0, 1.0)
		for wire in stage.work_of(FinalRing.ORDER[i]).wires:
			wire.shown(smoothstep(0.0, 1.0, u) * fade)
	if _show >= REVEAL:
		_show = -1.0

# ─── 두 팔이 맞당긴 케이블 ───

func _puller() -> FinalHand:
	for h in stage.boss.hands:
		if h.leads and h.string_k().x > 0.0:
			return h
	return null

func _lay_strand() -> void:
	var h: FinalHand = _puller()
	_strand.clock = stage.clock()
	if h == null:
		_strand.lay(Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	else:
		_strand.lay(Vector2(h.line.x, h.line.z), Vector2(h.line.y, h.line.z), h.string_k())

# ─── 빛 ───

func _paint(ci: Node2D) -> void:
	if FinalRun.chapter >= 2:
		return
	for w in stage.works:
		var k: float = float(_k.get(w, 0.0))
		if k > 0.01 and w.knot != null:
			_bracket(ci, w.knot, w.seen_at(), k)
		if w.taken():
			var at: Vector2 = w.ring_of(w.side) + w.seen_at() - w.knot.global_position
			var c: Color = FinalWork.CYAN
			Fx.shape(ci, FxRecipes.K_GLOW, at, Vector2(40.0, 40.0), Color(c.r, c.g, c.b, 0.8))
			Fx.shape(ci, FxRecipes.K_CORE, at, Vector2(9.0, 9.0), Color(c.r, c.g, c.b, 0.9))

func _bracket(ci: Node2D, knot: FinalKnot, mid: Vector2, k: float) -> void:
	var c: Color = FinalWork.CYAN
	var out: float = 7.0 * (1.0 + (1.0 - k) * 1.8 + knot.glow * 0.8)
	var r: Rect2 = Rect2(mid - knot.size() * 0.5, knot.size()).grow(out).intersection(SIGHT)      # 벽에 붙은 장치의 표시가 화면 밖으로 나가지 않게 한다
	var at: Vector2 = r.get_center()
	var half: Vector2 = r.size * 0.5
	var col := Color(c.r, c.g, c.b, 0.9 * k)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var corner: Vector2 = at + Vector2(half.x * sx, half.y * sy)
			Fx.thread(ci, corner, corner - Vector2(12.0 * sx, 0.0), 3.0, col, 1.3)
			Fx.thread(ci, corner, corner - Vector2(0.0, 12.0 * sy), 3.0, col, 1.3)
	for i in knot.need if knot.need <= 6 else 0:
		var x: float = at.x + (float(i) - float(knot.need - 1) * 0.5) * 12.0
		var on: bool = i < knot.left
		Fx.thread(ci, Vector2(x - 3.5, at.y + half.y + 9.0), Vector2(x + 3.5, at.y + half.y + 9.0), 3.0, Color(c.r, c.g, c.b, (0.95 if on else 0.18) * k), 1.6)
