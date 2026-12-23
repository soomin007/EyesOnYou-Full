class_name TexLook

# 구운 질감으로 볼지 정하는 스위치. 환경 변수 EOY_TEX=1 일 때만 켜진다(새 그림의 견본을 같은 빌드로 견주어 보기 위해서다).
static func on() -> bool:
	return OS.get_environment("EOY_TEX") == "1"
