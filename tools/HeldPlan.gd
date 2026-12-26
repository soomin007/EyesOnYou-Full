class_name HeldPlan

# 앞선 막에서 맡긴 장치와 끊은 장치를 시험하는 판에 미리 정해 준다. 환경 변수 HELD 가 1 이면 맡긴 판, 2 이면 끊은 판이고, 적지 않으면 아직 정하지 않은 판이다.
# 막 2의 방에서는 막 1의 끝에서 고르는 포탑과 열차만 정해져 있고, 막 3부터는 다섯이 모두 정해져 있다.
# 일부만 정하려면 이름을 적는다: HELD=1 HELD_KEYS=gun,train

static func from_env(stage: int) -> void:
	var how: int = int(OS.get_environment("HELD"))
	var only: String = OS.get_environment("HELD_KEYS")
	var keys: Array = ["gun", "train"] if GameState.act_for_stage(stage) < 2 else GameState.DEVICES
	GameState.hold(Array(only.split(",", false)) if only != "" else keys, how)
