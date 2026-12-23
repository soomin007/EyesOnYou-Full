class_name SaveFile
extends RefCounted

# 저장 파일 하나를 쓰고, 읽고, 지운다. 쓰는 도중에 게임이 꺼지거나 전원이 나가도 기록을 통째로 잃지 않게 한다.
# - .new 에 다 쓴 다음 이름을 바꾼다. 바로 앞의 저장은 .bak 으로 남는다.
# - 첫 줄과 끝 줄에 표시를 둔다. 첫 표시만 있으면 반만 적힌 파일이므로 .bak 을 읽는다. 파일이 줄 끝에서 잘리면
#   ConfigFile 은 잘린 줄도 모르고 읽어서, 빠진 값이 기본값으로 채워진다.
# - 표시가 없는 파일은 2026-12-23 전의 게임이 쓴 것이라 그대로 읽는다. ; 로 시작하는 줄은 ConfigFile 이 건너뛴다.

const HEAD: String = "; save begin\n"
const TAIL: String = "\n; save end\n"

static func write(cf: ConfigFile, path: String) -> void:
	var fa: FileAccess = FileAccess.open(path + ".new", FileAccess.WRITE)
	var whole: bool = fa != null and fa.store_string(HEAD + cf.encode_to_text() + TAIL)
	if fa != null:
		fa.close()
	if whole and _open(path) != null:   # 깨진 파일로 멀쩡한 .bak 을 덮지 않는다
		DirAccess.rename_absolute(path, path + ".bak")
	if not whole or DirAccess.rename_absolute(path + ".new", path) != OK:
		cf.save(path)                    # 다른 프로그램이 파일을 붙들고 있으면 예전처럼 바로 쓴다

# 파일이 없거나 여벌까지 못 쓰게 됐으면 null.
static func read(path: String) -> ConfigFile:
	var cf: ConfigFile = _open(path)
	return cf if cf != null else _open(path + ".bak")

# 여벌까지 지운다. 하나라도 남기면 지운 기록이 되살아난다.
static func erase(path: String) -> void:
	for p in [path, path + ".bak", path + ".new"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)

static func _open(path: String) -> ConfigFile:
	if not FileAccess.file_exists(path):
		return null
	var text: String = FileAccess.get_file_as_string(path)
	if text.begins_with(HEAD) and not text.ends_with(TAIL):
		return null
	var cf := ConfigFile.new()
	return cf if cf.parse(text) == OK and not cf.get_sections().is_empty() else null
