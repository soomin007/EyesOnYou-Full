class_name FinalMarks
extends Node2D

# 싸움 위에 얹는 표시. 손에서 장치로 이어진 실과, 열린 매듭에 VEIL 이 두른 고리를 그린다.
# 실은 장치의 상태(FinalWork.st, flow)만 읽는다.

const EACH: float = 0.28                 # 처음에 실을 보여 줄 때 한 쌍과 다음 쌍 사이
const REVEAL: float = 3.0

var stage: FinalStage = null
var _show: float = -1.0                  # 두 손이 모든 장치에 이어져 있음을 처음 보여 주는 동안 흐른 시간

func _ready() -> void:
	z_index = 4
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

# 두 손에서 장치 열로 실이 차례로 뻗는다. 싸움이 시작되기 전에 무엇이 무엇에 묶였는지를 그림으로 먼저 보여 주는 것이다.
func reveal() -> void:
	_show = 0.0

func _process(delta: float) -> void:
	if _show >= 0.0:
		var was: int = int(_show / EACH)
		_show += delta
		var now: int = int(_show / EACH)
		if now != was and now <= stage.works.size():
			SfxPlayer.play("letter_pluck", 0.0, pow(1.122, float(now - 1)))
		if _show >= REVEAL:
			_show = -1.0
	queue_redraw()

func _all() -> void:
	var k: float = 1.0 - smoothstep(REVEAL - 0.6, REVEAL, _show)
	var order: Array[FinalWork] = [stage.gun, stage.spark, stage.train, stage.steam, stage.weight]
	for i in order.size():
		var u: float = clampf((_show - EACH * float(i)) / 0.5, 0.0, 1.0)
		for h in stage.boss.hands:
			var from: Vector2 = Depth.seen(h.palm(), h.back, Vector2(640.0, 170.0))
			_line(from, order[i].knot_of(h.way).global_position, Color(FinalWork.VIOLET, 0.85 * k), 2.0, smoothstep(0.0, 1.0, u))

func _draw() -> void:
	if FinalRun.chapter >= 2:
		return
	if _show >= 0.0:
		_all()
	for w in stage.works:
		if w.st == FinalWork.S.REST or w.hand == null or w.knot == null:
			continue
		var from: Vector2 = Depth.seen(w.hand.palm(), w.hand.back, Vector2(640.0, 170.0))
		var to: Vector2 = w.knot.global_position
		var mine: bool = w.st in [FinalWork.S.TAKEN, FinalWork.S.STRIKE]
		var col: Color = FinalWork.CYAN if mine else FinalWork.VIOLET
		_line(from, to, Color(col, 0.35), 1.5, 1.0)
		_line(from, to, Color(col, 0.95), 3.0, w.flow())
		if w.knot.open:
			var r: float = 27.0 + 3.0 * sin(stage.clock() * 7.0) + 6.0 * w.knot.glow
			draw_arc(to, r, 0.0, TAU, 40, Color(FinalWork.CYAN, 0.95), 2.0, true)
			for i in w.knot.need:
				var a: float = -PI * 0.5 + (float(i) - float(w.knot.need - 1) * 0.5) * 0.42
				var c: Vector2 = to + Vector2(cos(a), sin(a)) * (r + 9.0)
				draw_circle(c, 3.4, Color(FinalWork.CYAN, 1.0 if i < w.knot.left else 0.25))
	for h in stage.boss.hands:
		if not h.leads:
			continue
		var k: Vector2 = h.string_k()
		if k.x > 0.0:
			var a := Vector2(h.line.x, h.line.z)
			var b := Vector2(h.line.y, h.line.z)
			if k.y > 0.0:
				draw_line(a, b, Color(0.95, 0.85, 1.0), 6.0)
			else:
				draw_line(a, b, Color(FinalWork.VIOLET, 0.55 * k.x), 1.6)

# 늘어진 실. upto 는 처음부터 그릴 만큼(0~1)이다.
func _line(a: Vector2, b: Vector2, col: Color, wide: float, upto: float) -> void:
	if upto <= 0.02:
		return
	var pts := PackedVector2Array()
	var n: int = 18
	for i in n + 1:
		var u: float = float(i) / float(n) * upto
		pts.append(a.lerp(b, u) + Vector2(0.0, 26.0 * sin(u * PI)))
	draw_polyline(pts, col, wide, true)
