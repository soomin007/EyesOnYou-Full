class_name TexLook

# 3D 로 구운 새 질감을 쓸지 정한다. 환경 변수 EOY_TEX=1 일 때만 켜지고, 없으면 지금 화면과 완전히 같다.
static func on() -> bool:
	return OS.get_environment("EOY_TEX") == "1"
