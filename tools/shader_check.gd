extends Node

# 셰이더를 하나씩 불러 컴파일이 되는지 본다. 창 없이 도는 검사(--headless)는 셰이더를 읽기만 하고 컴파일하지 않으므로, 틀린 셰이더가 그대로 지나간다.
# 오류는 엔진이 "SHADER ERROR" 로 적는다. tools/shader_rows.py 가 이 장면을 돌리고 그 줄을 센다.

func _ready() -> void:
	var n: int = 0
	for f in DirAccess.get_files_at("res://assets/shaders"):
		if not f.ends_with(".gdshader"):
			continue
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/" + f) as Shader
		print("[shader] ", f)
		RenderingServer.material_get_param(m.get_rid(), "none")
		n += 1
	print("[shader] %d개" % n)
	get_tree().quit()
