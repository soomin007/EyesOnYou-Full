class_name CutGhost
extends Node2D

# 끊긴 케이블에 스며 있는 옛 VEIL 의 빛. 시설을 맡겨 준 사람에게만 찾아와, 천장의 케이블을 따라 요원의 머리 위로 다가온 다음
# 한마디 하고 물러난다. 막 1의 하역장(CutLine)과 막 2의 승강장(CutDock)에서 한 번씩 온다.
# 움직이는 일은 방의 대본이 hover 를 불러 시킨다. 요원이 출구에 닿은 뒤에도 대본이 부르는 동안은 말을 마저 한다.

const STAY: float = 4.4                  # 다가와 말하고 물러나기까지
const HEARD: float = 2.0                 # 남은 시간이 이만큼이면 마지막 말을 다 읽었을 때다. 방을 나서는 중이면 여기까지 기다린다
const LEAD_IN: float = 0.35              # 빛이 먼저 오고 말이 뒤따르는 틈
const FACE_X: float = 330.0              # 화면의 오른쪽 끝에서 여기까지는 VEIL 의 얼굴이 가리므로 그 빛을 두지 않는다

var stage: CutRoom = null
var words: Array = []                    # 할 말 [이름, 합쇼체, 해요체, 초]
var left: float = 0.0                    # 천장에 머무는 남은 시간
var voiced: bool = false                 # 말을 시작했다
var _mute: float = 0.0                   # 와서 말할 차례를 기다린 시간
var _come: bool = false

# y 는 케이블의 높이다.
static func of(s: CutRoom, y: float, line: Array) -> CutGhost:
	var g := CutGhost.new()
	g.stage = s
	g.words = line
	g.position.y = y
	s.host.add_child(g)
	var ci: Node2D = Fx.canvas(g, g._paint, 0)
	g.set_meta("ci", ci)
	return g

# 온다. 한 방에 한 번이다.
func come() -> void:
	if _come:
		return
	_come = true
	left = STAY
	position.x = stage.view_x().y + 60.0
	reset_physics_interpolation()
	SfxPlayer.play("old_breath")

# 옛 VEIL 의 말이 어디에서 오는가. 자막의 실이 이 자리를 가리킨다.
func spot() -> Vector2:
	return global_position if left > 0.0 else Vector2.INF

func hover(delta: float) -> void:
	(get_meta("ci") as Node2D).queue_redraw()
	if left <= 0.0:
		return
	left = maxf(0.0, left - delta)
	if left < STAY - LEAD_IN and not voiced:     # 앞의 말이 끝나지 않았으면 빛도 머물러 기다린다
		if _mute == 0.0:
			stage.speak_for(words, func() -> void: voiced = true)
		left = STAY - LEAD_IN
		_mute += delta
		voiced = voiced or _mute > 4.5           # 끝내 차례가 오지 않으면 말없이 물러난다. 요원을 문 앞에 붙잡아 두지 않는다
	var edge: float = stage.view_x().y
	var to: float = minf(stage.agent().global_position.x + 30.0, edge - FACE_X) if left > 0.6 else edge + 500.0
	position.x = lerpf(position.x, to, 1.0 - exp(-(5.0 if left > 0.6 else 2.4) * delta))
	FxLight.hold(global_position + Vector2(0.0, 46.0), CutCable.VIOLET, 1.5 * _k(), 420.0, 60.0)

# 빛의 세기. 서서히 밝아졌다가 서서히 스러진다.
func _k() -> float:
	return smoothstep(0.0, 0.5, STAY - left) * smoothstep(0.0, 0.7, left)

# 케이블에 스며 있는 빛. 숨 쉬듯 천천히 밝아졌다 어두워진다.
func _paint(ci: Node2D) -> void:
	if left <= 0.0:
		return
	var k: float = _k() * (0.88 + 0.12 * sin(stage.clock() * 3.1))
	var c: Color = CutCable.VIOLET
	for s: float in [-1.0, 1.0]:
		var a := Vector2.ZERO
		for i in 6:
			var u: float = 1.0 - float(i) / 6.0
			var b := Vector2(s * 27.0 * float(i + 1), 0.0)
			Fx.thread(ci, a, b, 4.0 + 9.0 * u, Color(c.r, c.g, c.b, 0.9 * u * u * k), 1.8)
			a = b
	Fx.shape(ci, FxRecipes.K_GLOW, Vector2.ZERO, Vector2(150.0, 84.0), Color(c.r, c.g, c.b, 0.55 * k))
	Fx.shape(ci, FxRecipes.K_GLOW, Vector2.ZERO, Vector2(46.0, 40.0), Color(c.r, c.g, c.b, 0.95 * k))
