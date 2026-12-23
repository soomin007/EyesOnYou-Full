class_name TexLook

# 구운 질감으로 볼지 정하는 스위치. 환경 변수 EOY_TEX=1 이나 견본 실행 파일에서만 켜진다(새 그림을 같은 빌드로 견주어 보기 위해서다).
static var flip: int = -1      # 견본에서 글쇠로 바꾼 값. -1 이면 아직 손대지 않았다

static func on() -> bool:
	if flip >= 0:
		return flip == 1
	return OS.get_environment("EOY_TEX") == "1" or OS.has_feature("tex_sample")
