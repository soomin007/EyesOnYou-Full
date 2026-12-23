class_name BakedMachines

# 구운 기계 그림의 자리표. tools/bake/machines.py 가 적으므로 손으로 고치지 않는다.
# 한 줄의 뜻은 BakedParts.gd 와 같다. 기계마다 촘촘함(DOTS)이 다르다.

const DOTS: Dictionary = {        # 게임 픽셀 하나에 그림 점 몇 개
	"dummy": 4.0,
}

const SIZE: Dictionary = {
	"dummy": Vector2(512.0, 128.0),
}

const PARTS: Dictionary = {
	"dummy": {
		"stand": [312, 48, 104, 48, 1, 1, -13.0, -8.0, 0.0, 0.0],
		"spring": [264, 0, 48, 60, 1, 1, -6.0, -12.0, 0.0, 0.0],
		"sack": [0, 0, 96, 112, 1, 1, -12.0, -24.0, 0.0, 0.0],
		"arms": [312, 0, 144, 48, 1, 1, -18.0, -6.0, 0.0, 0.0],
		"skull": [192, 0, 72, 80, 1, 1, -9.0, -15.0, 0.0, 0.0],
		"plate": [96, 0, 96, 88, 1, 1, -12.0, -21.0, 0.0, 0.0],
	},
}
