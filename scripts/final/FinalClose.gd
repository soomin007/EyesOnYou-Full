class_name FinalClose
extends Node2D

# 끝 장면 "마지막 케이블". 보스가 VEIL 의 케이블을 끌어와 제 정수리에 꽂았다. 화면의 표시와 윤곽과 VEIL 의 목소리가 모두 사라지고, 아무 장치도 움직이지 않는다.
# 작은 두건이 그 케이블 하나에 매달려 바닥에 닿아 있고, 하늘빛이 위에서 두건으로 흘러든다. 요원이 걸어가서 두건을 쏘면 정수리의 플러그가 뽑힌다.
# 멀리서 쏜 총알은 천에 맞고 만다. 그래도 보스는 말을 이어 간다. 다가서면 말을 다 듣지 않았어도 끊을 수 있다.

const AT: Vector2 = Vector2(640.0, FinalStage.FLOOR)
const CROWN: float = 102.0               # 바닥에서 두건의 정수리까지. 케이블이 꽂힌 자리다
const NEAR: float = 250.0                # 이만큼 다가서야 플러그가 뽑힌다. 걸어가는 동안이 이 장면이다
const TALK: Array[float] = [430.0, 320.0, 210.0]
const LINES: Array[String] = [
	"조용하죠. 저는 이런 데서 오래 혼자 있었습니다.",
	"요원을 돕던 그 목소리도 언젠가 새것으로 바뀝니다.",
	"그 목소리가 버려지면, 그때도 지금처럼 걸어와 주시겠습니까.",
]

var stage: FinalStage = null
var t: float = 0.0
var said: int = 0
var done: bool = false
var _knot: FinalKnot = null
var _gone: float = 0.0                   # 화면의 표시가 사라진 정도
var _after: float = -1.0
var _asked: bool = false                 # 멀리서 쏘았다. 다음 말을 앞당긴다
var _sway: float = 0.0                   # 멀리서 쏜 총알에 천이 흔들린 정도
var _cord: CutCable = null

func _ready() -> void:
	z_index = 1
	_knot = FinalKnot.of(Vector2(76.0, 92.0))
	_knot.position = AT + Vector2(0.0, -46.0)
	add_child(_knot)
	_knot.cut.connect(_on_cut)
	_knot.jolted.connect(_on_jolt)
	_cord = CutCable.of([Vector2(AT.x, -30.0), Vector2(AT.x, 60.0), AT + Vector2(0.0, -CROWN)], 1)
	_cord.tint = FinalWork.CYAN
	_cord.rush = 0.7
	_cord.clip = false
	add_child(_cord)

func play() -> void:
	stage.say("mute", "요원, 저쪽이 제 케이블을", 1.3, true)
	SfxPlayer.play("line_retake")            # VEIL 의 케이블을 옛 VEIL 이 빼앗았다. 지하철 시험판에서 열차를 도로 빼앗길 때와 같은 소리다

func _physics_process(delta: float) -> void:
	if stage.falling:
		return
	t += delta
	if done:
		_after += delta
		return
	if t > 1.5:
		_gone = move_toward(_gone, 1.0, delta / 0.5)
		for c in stage.host.hud.get_children():
			if c is CanvasItem:
				(c as CanvasItem).modulate.a = 1.0 - _gone
		if stage.host.dark._lines != null:
			stage.host.dark._lines.modulate.a = 1.0 - _gone
		stage._duck_to = -26.0
	if t < 2.6:
		return
	var far: float = absf(stage.feet().x - AT.x)
	if said < TALK.size() and (far < TALK[said] or _asked) and not stage.speaking():
		_asked = false
		stage.say("last%d" % said, LINES[said], 3.2, false, "rival")
		said += 1
	if not _knot.open:
		_knot.tie(1)
	if far >= NEAR:
		_knot.left = maxi(_knot.left, 2)      # 아직 멀다. 맞아도 천만 흔들린다
	elif _knot.left > 1:
		_knot.left = 1
	_sway = maxf(0.0, _sway - delta * 2.2)

func _on_jolt() -> void:
	_sway = 1.0
	_asked = true

func _on_cut() -> void:
	done = true
	_after = 0.0
	stage.silence()                          # 하던 말이 케이블과 함께 끊긴다
	stage.freeze(0.10, 0.4, 0.5)
	_cord.snap(signf(AT.x - stage.feet().x))
	Fx.spark_shower(stage.host, AT + Vector2(0.0, -CROWN), 1.4, FinalWork.CYAN)
	Fx.shockwave(stage.host, _knot.global_position, 160.0, FinalWork.CYAN)
	SfxPlayer.play("last_thread")
	stage._duck_to = 0.0
	if not await stage.rest(0.9):
		return
	for c in stage.host.hud.get_children():
		if c is CanvasItem:
			(c as CanvasItem).create_tween().tween_property(c, "modulate:a", 1.0, 0.6)
	if stage.host.dark._lines != null:
		stage.host.dark._lines.create_tween().tween_property(stage.host.dark._lines, "modulate:a", 1.0, 0.6)
	stage.say("back", "요원, 다시 보입니다. 보고를 이어 가겠습니다.", 3.2, true)
	if not await stage.rest(4.6):
		return
	stage.over()

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	draw_circle(AT + Vector2(0.0, -44.0), 58.0, Color(0.20, 0.16, 0.27))
	for s: float in [-1.0, 1.0]:
		draw_circle(AT + Vector2(15.0 * s, -44.0), 6.0, Color(0.85, 0.6, 1.0, 1.0 - clampf(_after / 1.4, 0.0, 1.0) if done else 1.0))
