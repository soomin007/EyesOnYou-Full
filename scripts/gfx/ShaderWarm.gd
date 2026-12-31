extends Node

# 셰이더를 게임이 뜰 때 한꺼번에 컴파일해 둔다(오토로드).
#
# 엔진은 셰이더를 처음 그리는 순간에, 그것도 그리기 방식(사각형, 메시, 메시 묶음, 선)마다 따로 컴파일한다.
# 윈도우의 크롬은 셰이더를 D3D로 옮겨 컴파일하느라 하나에 0.02초에서 0.35초가 걸린다. 그냥 두면 첫 탐지선에서 0.67초,
# 첫 스테이지에 들어설 때 0.94초를 멈춘다(웹 빌드에서 잰 값).
# 그래서 첫 화면이 나오기 전에, 화면 밖 작은 그림판에 한 번씩 그려서 그 시간을 로딩 화면 뒤로 숨긴다.
# 여기 적힌 것을 다 합쳐 처음 접속은 1.1초쯤이고, 브라우저가 결과를 저장하므로 두 번째 접속부터는 0.1초쯤이다.

enum Mode { RECT, MESH, MULTI, LINE }

# 셰이더마다 게임에서 실제로 쓰는 그리기 방식. MESH는 MeshInstance2D와 다각형과 삼각형 묶음, MULTI는 MultiMesh,
# RECT는 사각형과 그림과 글자다. 셰이더를 새로 만들거나 다른 방식으로 그리기 시작하면 여기에도 적는다. 없는 파일은 건너뛰고,
# 빠뜨린 파일은 에디터로 돌릴 때 경고로 알려 준다(데스크톱에서는 멈춤이 짧아 눈으로 알아채기 어렵다).
const LIST: Array = [
	["fx", [Mode.RECT, Mode.MESH, Mode.LINE]],
	["fx_burst", [Mode.MULTI]],
	["backdrop", [Mode.MESH]],
	["baked", [Mode.MESH]],
	["wall_text", [Mode.RECT]],
	["actor", [Mode.MESH]],
	["actor_baked", [Mode.MESH]],
	["device_baked", [Mode.MESH]],
	["flood", [Mode.MESH]],
	["title_pic", [Mode.RECT]],
	["title_light", [Mode.RECT]],
	["title_level", [Mode.RECT]],
	["title_lens", [Mode.RECT]],
	["film_pic", [Mode.RECT]],
	["flame_film", [Mode.RECT]],
	["fire_wall", [Mode.RECT]],
	["fire", [Mode.RECT]],
	["glitch", [Mode.RECT]],
	["veil_vignette", [Mode.RECT]],
	["veil_cloth", [Mode.MESH]],
	["veil_eyes", [Mode.RECT]],
	["old_veil", [Mode.MESH]],
	["veil_ground", [Mode.MESH]],
	["smear", [Mode.RECT]],
	["body_tear", [Mode.RECT]],
	["night_beam", [Mode.MESH]],
	["night_shaft", [Mode.MESH]],
	["night_hollow", [Mode.MESH]],
	["desaturate", [Mode.RECT]],
	["portrait_glitch", [Mode.RECT]],
	["tunnel", [Mode.RECT]],
	["blackout", [Mode.RECT]],
	["tunnel_vignette", [Mode.RECT]],
	["static_noise", [Mode.RECT]],
	["old_voice", [Mode.RECT]],
	["lamps", [Mode.RECT]],
]

# 시험판에서만 쓰는 것. 본편을 하는 사람이 기다리지 않도록 게임이 뜰 때는 그리지 않고, 그 시험판을 열 때 warm_trial 이 그려 둔다.
const TRIAL: Array = [
	["decoy_husk", [Mode.MESH]],
	["big_hood", [Mode.MESH]],
]

# 구운 그림에만 쓰는 것. 스위치(TexLook)가 꺼져 있으면 만들지 않는다.
const BAKED: Array[String] = ["actor_baked", "night_hollow", "device_baked", "flood", "title_pic", "title_light", "title_level", "title_lens", "film_pic", "flame_film", "fire", "smear", "body_tear", "decoy_husk", "big_hood"]

# 셰이더를 놓아주면 컴파일한 것도 함께 사라진다. 게임이 끝날 때까지 붙잡아 둔다.
var _kept: Array[Shader] = []

func _ready() -> void:
	if OS.has_feature("editor"):
		_check_list()
	if DisplayServer.get_name() != "headless":
		_run(LIST)

func warm_trial() -> void:
	if DisplayServer.get_name() != "headless":
		_run(TRIAL)

func _check_list() -> void:
	var known: Array[String] = []
	for e in LIST + TRIAL:
		var row: Array = e
		known.append(str(row[0]))
	for f in DirAccess.get_files_at("res://assets/shaders"):
		if f.ends_with(".gdshader") and not known.has(f.get_basename()):
			push_warning("ShaderWarm 목록에 없는 셰이더: %s. 웹에서 처음 그릴 때 멈춘다." % f)

func _run(list: Array) -> void:
	var view: RID = RenderingServer.viewport_create()
	var canvas: RID = RenderingServer.canvas_create()
	RenderingServer.viewport_set_size(view, 32, 32)
	RenderingServer.viewport_set_disable_3d(view, true)
	RenderingServer.viewport_attach_canvas(view, canvas)
	RenderingServer.viewport_set_update_mode(view, RenderingServer.VIEWPORT_UPDATE_ALWAYS)
	RenderingServer.viewport_set_active(view, true)
	var items: Array[RID] = []
	var held: Array[Resource] = []       # 다 그릴 때까지 놓지 않을 재질과 메시
	for e in list:
		var row: Array = e
		var path: String = "res://assets/shaders/%s.gdshader" % str(row[0])
		if not ResourceLoader.exists(path) or (str(row[0]) in BAKED and not TexLook.on()):
			continue
		var sh: Shader = load(path) as Shader
		var mat := ShaderMaterial.new()
		mat.shader = sh
		_kept.append(sh)
		held.append(mat)
		var ci: RID = RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(ci, canvas)
		RenderingServer.canvas_item_set_material(ci, mat.get_rid())
		RenderingServer.canvas_item_set_custom_rect(ci, true, Rect2(0.0, 0.0, 32.0, 32.0))
		items.append(ci)
		for m in row[1]:
			match int(m):
				Mode.RECT:
					RenderingServer.canvas_item_add_rect(ci, Rect2(4.0, 4.0, 8.0, 8.0), Color.WHITE)
				Mode.MESH:
					RenderingServer.canvas_item_add_triangle_array(ci, PackedInt32Array([0, 1, 2]),
						PackedVector2Array([Vector2(4.0, 4.0), Vector2(12.0, 4.0), Vector2(8.0, 12.0)]),
						PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE]))
				Mode.LINE:
					RenderingServer.canvas_item_add_line(ci, Vector2(4.0, 4.0), Vector2(12.0, 12.0), Color.WHITE, 2.0)
				Mode.MULTI:
					var mm := MultiMesh.new()
					mm.transform_format = MultiMesh.TRANSFORM_2D
					mm.use_colors = true
					mm.use_custom_data = true
					mm.mesh = FxRecipes.build(FxRecipes.R.SPARKS)
					mm.instance_count = 1
					held.append(mm)
					RenderingServer.canvas_item_add_multimesh(ci, mm.get_rid())
	RenderingServer.force_draw(false)
	for ci in items:
		RenderingServer.free_rid(ci)
	RenderingServer.free_rid(view)
	RenderingServer.free_rid(canvas)
