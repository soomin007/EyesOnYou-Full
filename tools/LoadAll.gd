extends Node

# 프로젝트의 모든 스크립트를 한 번씩 불러 컴파일 오류를 드러낸다(2026-12-23 신설).
# --import 는 이것을 다 알려 주지 않는다. 함수의 인자 수가 바뀐 자리, 상위 클래스와 이름이 겹친 상수가 여기서야 나온다.
# 실행: godot --headless --path . --audio-driver Dummy tools/load_all.tscn (qa.py 의 load)

var _bad: int = 0
var _n: int = 0

func _ready() -> void:
	for root in ["res://scripts", "res://tools", "res://scenes", "res://autoload"]:
		_walk(root)
	print("[LOAD] 스크립트 %d개, %s" % [_n, "모두 열림" if _bad == 0 else "FAIL %d개" % _bad])
	get_tree().quit(1 if _bad > 0 else 0)

func _walk(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gd"):
			_n += 1
			var s: GDScript = load(dir + "/" + f) as GDScript
			if s == null or not s.can_instantiate() and not s.is_abstract():
				_bad += 1
				print("[LOAD] FAIL ", dir + "/" + f)
	for sub in d.get_directories():
		_walk(dir + "/" + sub)
