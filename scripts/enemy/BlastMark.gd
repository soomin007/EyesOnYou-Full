class_name BlastMark
extends Node2D

# 자폭병이 터질 자리. 자폭병(Enemy)의 자식이라 몸을 따라다니고 함께 사라진다. 그 심지는 BomberBehavior 가 잰다.
# 유탄이 떨어질 자리(LandingMark)와 같은 말이다. 반원 밖으로 나가면 맞지 않고, 바닥의 띠가 가운데에서 양 끝으로 다 차는 순간 터진다.

const FEEL: int = 4                # 바닥이 어디까지 이어지는지 이 틱마다 다시 짚는다. 달리는 몸을 따라가므로 자리가 바뀐다

var fuse: BomberBehavior = null
var _left: float = 0.0
var _right: float = 0.0
var _t: float = 0.0
var _tick: int = 0

func _ready() -> void:
	z_index = 1
	material = Fx.material()
	fuse = (get_parent() as Enemy).behavior as BomberBehavior
	_feel()

func _physics_process(_delta: float) -> void:
	_tick += 1
	if _tick % FEEL == 0:
		_feel()

func _feel() -> void:
	_left = -LandingMark.floor_run(self, -1.0, fuse.reach())
	_right = LandingMark.floor_run(self, 1.0, fuse.reach())

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var r: float = fuse.reach() * lerpf(0.55, 1.0, ease(minf(_t / LandingMark.POP_TIME, 1.0), 0.4))
	LandingMark.paint(self, Vector2.ZERO, r, fuse.nearing(), _left, _right)
