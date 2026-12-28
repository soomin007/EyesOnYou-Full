class_name CutMineSound
extends CutTrainSound

# 무너지는 터널에서 이어지는 소리. 열차의 소리에 무너지는 앞머리의 낮은 울림을 더한다.
# 앞머리는 대개 화면 왼쪽 밖에 있다. 얼마나 따라왔는지를 돌아보지 않고도 귀로 알게 한다.

const CAVE_NEAR: float = 180.0                # 이보다 가까우면 가장 크다
const CAVE_FAR: float = 1500.0                # 이보다 멀면 들리지 않는다
const CAVE_LOW: float = -22.0                # 가장 먼 데서 들리는 크기(dB)
const CAVE_REST: float = -9.0                 # 앞머리가 멎어 있는 동안 줄이는 크기

func _hear(ear: Vector2, hush: float, delta: float) -> void:
	super(ear, hush, delta)
	var cave: CaveIn = (stage as CutMine).chase
	if cave == null or not is_instance_valid(cave):
		return
	var way: float = clampf((ear.x - cave.front() - CAVE_NEAR) / (CAVE_FAR - CAVE_NEAR), 0.0, 1.0)
	var still: float = CAVE_REST * (1.0 - clampf(cave.speed / 120.0, 0.0, 1.0))
	var at := Vector2(maxf(cave.front(), ear.x - 700.0), ear.y)      # 화면 밖 멀리 있어도 한쪽 귀에만 붙지 않는다
	_play("cave_rumble", at, (lerpf(0.0, CAVE_LOW, way) + still + hush) if way < 1.0 else MUTE, lerpf(1.06, 0.92, way), delta)
