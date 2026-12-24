class_name TexLook

# 3D 로 구운 그림으로 볼지 정하는 스위치. 아무것도 적지 않으면 BY_DEFAULT 를 따른다.
# 환경 변수 EOY_TEX 나 웹 주소 끝의 ?tex= 에 1 을 적으면 켜지고 0 을 적으면 꺼진다. 같은 빌드로 두 그림을 견주어 볼 때 쓴다.
# ?tex=room 이나 ?tex=sewers_1 처럼 적으면 견본(TexSample)이 그 방에서 시작한다.
const BY_DEFAULT: bool = false

static var flip: int = -1      # 견본에서 글쇠로 바꾼 값. -1 이면 아직 손대지 않았다

static func on() -> bool:
	if flip < 0:
		var said: String = _asked()
		if said == "":
			said = OS.get_environment("EOY_TEX")
		if said == "":
			flip = 1 if BY_DEFAULT or OS.has_feature("tex_sample") else 0
		else:
			flip = 0 if said == "0" else 1
	return flip == 1

# 방에 바로 세우는 견본(TexSample)으로 시작하는가.
static func sample() -> bool:
	return OS.has_feature("tex_sample") or not _asked() in ["", "0", "1"]

# 견본이 처음 설 방. 주소에 방의 이름을 적지 않았으면 준 것을 돌려준다.
static func room(otherwise: String) -> String:
	var a: String = _asked()
	return otherwise if a in ["", "0", "1", "room"] else a

static func _asked() -> String:
	return str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('tex') || ''", true)) if OS.has_feature("web") else ""
