class_name DrillPoles
extends Node2D

# 바닥에 선 전극 한 쌍. 불이 꺼지면 그 전기가 이리로 와서 푸른 불꽃이 튄다(wake). 보스가 그 사이에 내려앉으면 몸이 두 극을 이어 전기가 흐른다.
# 한 번 타면 못 쓴다.
# 기둥은 구운 방 그림에 들어 있고, 여기서는 살아 있는 전극의 불꽃과 흐르는 전기를 그린다. 원점은 두 기둥 가운데의 바닥이다.
# 전기의 꺾인 모양은 1초에 열 번 바뀌지만 밝기는 깜빡이지 않는다(광과민 기준).

const TIP: float = ElectricArc.TIP_Y
const EDGE: float = 16.0                 # 기둥에서 이만큼 안쪽에 내려앉아야 몸이 두 극에 걸린다

var half: float = 100.0
var live: bool = false
var spent: bool = false
var _boss: DrillBoss = null              # 지금 두 극을 잇고 있는 보스
var _t: float = 0.0
var _puff: float = 0.0
var _art: Node2D = null

func setup(x1: float, x2: float, ground: float) -> void:
	position = Vector2((x1 + x2) * 0.5, ground)
	half = absf(x2 - x1) * 0.5
	z_index = 1
	_art = Fx.canvas(self, _paint, 1)

func holds(at: Vector2) -> bool:
	return live and not spent and absf(at.x - position.x) < half - EDGE and absf(at.y - position.y) < 8.0

func wake() -> void:
	live = true
	for side: float in [-1.0, 1.0]:
		Fx.spark_shower(get_parent(), position + Vector2(half * side, TIP), 1.0, Fx.ARC_BLUE)

func burn(boss: DrillBoss) -> void:
	spent = true
	_boss = boss

func rest() -> void:
	_boss = null

func _process(delta: float) -> void:
	_t += delta
	_art.queue_redraw()
	if _boss != null:
		FxLight.hold(position + Vector2(0.0, -60.0), Fx.ARC_BLUE, 4.2, 620.0, 60.0)
	if spent:
		_puff -= delta
		if _puff <= 0.0:
			_puff = 0.10 if _boss != null else 0.55
			var side: float = -1.0 if fmod(_t * 1.7, 2.0) < 1.0 else 1.0
			if _boss != null:
				Fx.spark_shower(get_parent(), position + Vector2(half * side, TIP), 0.9, Fx.ARC_BLUE)
			elif _t < 60.0:
				Fx.smoke_pop(get_parent(), position + Vector2(half * side, TIP - 4.0), 0.34)
	elif live:
		for side: float in [-1.0, 1.0]:
			FxLight.hold(position + Vector2(half * side, TIP), Fx.ARC_BLUE, 1.1, 120.0, 14.0)

func _paint(ci: Node2D) -> void:
	var blue: Color = Fx.ARC_BLUE
	var form: int = int(_t * 10.0)
	if _boss != null:
		var body: Vector2 = _boss.shown_at() - position
		for side: float in [-1.0, 1.0]:
			var tip := Vector2(half * side, TIP)
			for i in 3:
				var to: Vector2 = body + Vector2(DrillBoss.BODY.x * 0.42 * side, (float(i) - 1.0) * DrillBoss.BODY.y * 0.40)
				Fx.bolt(ci, tip, to, 15.0, Color(blue.r, blue.g, blue.b, 1.0 - 0.2 * float(i)), form + i * 7 + (3 if side > 0.0 else 0))
			Fx.shape(ci, FxRecipes.K_GLOW, tip, Vector2(46.0, 46.0), Color(blue.r, blue.g, blue.b, 0.9))
			Fx.shape(ci, FxRecipes.K_CORE, tip, Vector2(10.0, 10.0), Color(1.0, 1.0, 1.0, 1.0))
		for i in 4:
			var a: float = float(i) * PI * 0.5 + float(form % 5)
			Fx.bolt(ci, body, body + Vector2(cos(a), sin(a)) * Vector2(DrillBoss.BODY.x * 0.62, DrillBoss.BODY.y * 0.9), 11.0, Color(blue.r, blue.g, blue.b, 0.8), form + i * 11)
		Fx.shape(ci, FxRecipes.K_GLOW, body, Vector2(150.0, 110.0), Color(blue.r, blue.g, blue.b, 0.55))
		return
	if spent or not live:
		return
	for side: float in [-1.0, 1.0]:
		var tip := Vector2(half * side, TIP)
		Fx.shape(ci, FxRecipes.K_GLOW, tip, Vector2(24.0, 24.0), Color(blue.r, blue.g, blue.b, 0.55))
		Fx.shape(ci, FxRecipes.K_CORE, tip, Vector2(4.5, 4.5), Color(blue.r, blue.g, blue.b, 0.95))
		Fx.bolt(ci, tip, tip + Vector2(-side * (24.0 + 8.0 * float(form % 3)), 22.0 - 6.0 * float((form / 2) % 3)), 6.0, Color(blue.r, blue.g, blue.b, 0.75), form + (5 if side > 0.0 else 0))
