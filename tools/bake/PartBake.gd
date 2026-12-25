extends Node

# 인물 부품을 한 장씩 찍는다. 부품 모양은 *_parts.gdshaderinc 에 거리 함수로 적혀 있고, 무엇을 몇 장 찍을지는
# tools/bake/actors.py 가 BAKE_JOBS(JSON 파일 경로)로 넘긴다. 이 장면을 직접 띄울 일은 없다. actors.py 만 부른다.
# 부품마다 셰이더를 따로 만든다. 한 셰이더에 다 넣으면 컴파일이 오래 걸리고 한 점을 그릴 때마다 모든 부품을 지나간다.

const PASSES: Array = ["col", "nrm", "mat", "cut"]
const CUT_FINE: int = 4      # 윤곽은 네 배 촘촘하게 찍어 거리를 잰다

var _view: SubViewport = null
var _rect: ColorRect = null

func _ready() -> void:
	GameState.persist_blocked = true
	_view = SubViewport.new()
	_view.disable_3d = true
	_view.transparent_bg = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_rect = ColorRect.new()
	_view.add_child(_rect)
	var jobs: Array = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("BAKE_JOBS")))
	var out: String = OS.get_environment("BAKE_OUT")
	var t0: int = Time.get_ticks_msec()
	for j in jobs:
		var job: Dictionary = j
		await _bake(job, out)
	print("[BAKE] DONE %.1f초" % (float(Time.get_ticks_msec() - t0) / 1000.0))
	get_tree().quit()

# 불러올 파일의 글을 그 자리에 펼쳐 놓는다. Godot 은 한 셰이더에서 같은 파일을 두 번 불러오면 두 번째를 비워 두는데,
# 뒤에서 본 부품(agent_back_parts)은 요원의 부품 파일을 부품마다 한 번씩 불러온다.
func _spread(path: String) -> String:
	var out: String = ""
	for row in FileAccess.get_file_as_string(path).replace("\r", "").split("\n"):
		out += _spread(row.get_slice("\"", 1)) if row.begins_with("#include \"") else row + "\n"
	return out

func _bake(job: Dictionary, out: String) -> void:
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nrender_mode unshaded, blend_disabled;\n#define %s\n%s%s%s" % [job["part"], _spread("res://tools/bake/sdf.gdshaderinc"), _spread("res://tools/bake/" + str(job["file"])), _spread("res://tools/bake/bake_main.gdshaderinc")]
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_rect.material = mat
	var frame: Array = job["rect"]
	var dots: Array = job["dots"]
	mat.set_shader_parameter("frame_rect", Vector4(frame[0], frame[1], frame[2], frame[3]))
	mat.set_shader_parameter("rays", int(job.get("rays", 28)))
	var opt: Array = job.get("opt", [0, 0, 0, 0])
	mat.set_shader_parameter("opt", Vector4(opt[0], opt[1], opt[2], opt[3]))
	var bends: Array = job["bends"]
	for k in bends.size():
		mat.set_shader_parameter("bend", float(bends[k]))
		for i in PASSES.size():
			var size := Vector2i(int(dots[0]), int(dots[1])) * (CUT_FINE if i == 3 else 1)
			_view.size = size
			_rect.size = Vector2(size)
			mat.set_shader_parameter("pass_id", i)
			mat.set_shader_parameter("fine", 1 if i == 3 else int(job.get("fine", 4)))
			mat.set_shader_parameter("dots", Vector2(size))
			_view.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			var img: Image = _view.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8 if i == 0 else (Image.FORMAT_L8 if i == 3 else Image.FORMAT_RGB8))
			img.save_png("%s/%s_%02d_%s.png" % [out, job["name"], k, PASSES[i]])
