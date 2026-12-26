class_name CutTrainSound
extends CutSound

# 선로에서 이어지는 소리. 케이블과 장치의 울림에 달리는 열차의 지붕과 제동하는 바퀴의 비명을 더한다.
# 열차가 없는 방까지 열차의 스크립트를 읽지 않도록 CutSound 에서 떼어 두었다.

const WIDE: float = 300.0                # 열차는 큰 물건이라 이만큼 떨어질 때까지 다 들린다

var _train: CutTrain = null

func _ready() -> void:
	super()
	for n in stage.host.get_children():
		if n is CutTrain:
			_train = n

func _hear(ear: Vector2, hush: float, delta: float) -> void:
	super(ear, hush, delta)
	_ride(ear, hush, delta)

func _loudest(ear: Vector2, tint: Color) -> Array:
	var best: Array = super(ear, tint)
	if not stage.hushed() and _train.lit > 0.5 and not _train.by_hand and _train.st >= CutTrain.S.COME and _train.ours == (tint == CutCable.CYAN):
		best = _louder(best, ear, _on_train(ear), 0.0 if _train.ours else 0.35)
	return best

func _on_train(ear: Vector2) -> Vector2:
	return Vector2(clampf(ear.x, _train.tail(), _train.front()), clampf(ear.y, _train.roof(), _train.ground()))

# 구르는 바퀴와 바람은 빠르기를 따라 커지고 높아진다. 제동하는 동안에는 바퀴가 울고, 느려질수록 그 소리가 낮아진다.
# 옛 VEIL 의 열차(RUSH)는 지나가는 소리 하나(train_pass)에 다 들어 있어서 여기서는 내지 않는다.
func _ride(ear: Vector2, hush: float, delta: float) -> void:
	var v: float = absf(_train.v) if _train.st >= CutTrain.S.COME else 0.0
	var at: Vector2 = _on_train(ear)
	var far: float = -20.0 * log(maxf(ear.distance_to(at), WIDE) / WIDE) / log(10.0)
	var pace: float = v / CutTrain.RIDE_V
	_play("train_roll", at, (22.0 * log(maxf(pace, 0.02)) / log(10.0) + far + hush) if v > 20.0 else MUTE, clampf(sqrt(pace), 0.4, 1.8), delta)
	var bites: bool = _train.st == CutTrain.S.GRAB or _train.st == CutTrain.S.HALT or _train.slowing() or (_train.st == CutTrain.S.COME and v < CutTrain.COME_V * 0.9)
	_play("train_brake", at, (lerpf(-12.0, 0.0, clampf(v / 300.0, 0.0, 1.0)) + far + hush) if bites and v > 25.0 else MUTE, lerpf(0.72, 1.06, clampf(pace, 0.0, 1.0)), delta)
