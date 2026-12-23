class_name TexLook

# 구운 질감으로 볼지 정하는 스위치. 환경 변수 EOY_TEX=1 이나 견본 실행 파일에서만 켜진다(새 그림을 같은 빌드로 견주어 보기 위해서다).
static var flip: int = -1      # 견본에서 글쇠로 바꾼 값. -1 이면 아직 손대지 않았다

static func on() -> bool:
	if flip < 0:
		flip = 1 if OS.get_environment("EOY_TEX") == "1" or sample() or _asked() != "" else 0
	return flip == 1

# 방에 바로 세우는 견본(TexSample)으로 시작하는가.
static func sample() -> bool:
	return OS.has_feature("tex_sample") or _asked() == "room"

# 웹에서는 주소 끝에 ?tex=1 을 붙이면 새 그림으로 켜지고, ?tex=room 이면 견본 방에서 시작한다. 폰에서 견주어 볼 때 쓴다.
static func _asked() -> String:
	return str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('tex') || ''", true)) if OS.has_feature("web") else ""
