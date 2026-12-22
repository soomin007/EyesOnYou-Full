class_name TunnelView
extends TextureRect

# 14-2 코어로 가는 복도의 그림. CoreTunnel 의 상태(걸어온 거리, 전등, 코어, 흔들림)를 셰이더에 넘기기만 한다.
# 진행과 소리는 CoreTunnel 이 맡고 이 노드는 읽기만 한다. 그림은 assets/shaders/tunnel.gdshader 에 있다.
#
# 픽셀마다 빛을 계산하므로 창 크기만큼 그리면 약한 기기에서 느려진다. 그래서 따로 둔 작은 화면에 그려 늘려 붙이고,
# 프레임이 밀리면 화질을 한 단계씩 낮춘다. 다시 올리지는 않는다(왔다 갔다 하면 눈에 띈다).

const SHADER: Shader = preload("res://assets/shaders/tunnel.gdshader")
const LEVELS: Array = [[1.5, 2], [1.0, 2], [1.0, 1], [0.75, 1], [0.5, 1]]   # 해상도 배율, 픽셀마다 쏘는 광선 수
const SLOW: float = 0.021        # 이보다 오래 걸리는 프레임이 이어지면 낮춘다
const WATCH: int = 24            # 몇 프레임을 보고 판단하는가

var t: Node = null               # CoreTunnel. 서로를 참조하는 형을 만들지 않으려고 Node 로 둔다
var level: int = 1
var _mat: ShaderMaterial = null
var _port: SubViewport = null
var _pane: ColorRect = null
var _took: float = 0.0
var _seen: int = -30             # 장면이 막 떴을 때의 느린 프레임은 세지 않는다

static func of(tunnel: Node) -> TunnelView:
	var v := TunnelView.new()
	v.t = tunnel
	return v

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("grain_tex", load(MeshPainter.GRAIN_PATH))
	_mat.set_shader_parameter("cloud_tex", load(MeshPainter.CLOUD_PATH))
	_port = SubViewport.new()
	_port.disable_3d = true
	_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_port)
	_pane = ColorRect.new()
	_pane.material = _mat
	_port.add_child(_pane)
	texture = _port.get_texture()
	if OrientationGuard.is_touch_device():
		level = 3
	elif get_window().size.y >= 1000:
		level = 0
	resized.connect(_fit)
	_fit()

func _fit() -> void:
	var k: float = float(LEVELS[level][0])
	var px := Vector2i(maxi(2, roundi(size.x * k)), maxi(2, roundi(size.y * k)))
	_port.size = px
	_pane.size = Vector2(px)
	_mat.set_shader_parameter("samples", int(LEVELS[level][1]))
	_push()

func _process(delta: float) -> void:
	_push()
	_seen += 1
	if _seen <= 0:
		return
	_took += delta
	if _seen >= WATCH:
		if _took / float(_seen) > SLOW and level < LEVELS.size() - 1:
			level += 1
			_fit()
		_took = 0.0
		_seen = 0

func _push() -> void:
	if t == null or size.x < 2.0:
		return
	var bob: Vector2 = t.get("view_bob")
	var lamps := PackedFloat32Array()
	for i in CoreTunnel.LIGHT_ZS.size():
		lamps.append(float(t.call("lamp_intensity", i)))
	_mat.set_shader_parameter("size", size)
	_mat.set_shader_parameter("center", Vector2(size.x * 0.5, size.y * 0.52) + bob)
	_mat.set_shader_parameter("focal", float(t.call("current_focal")))
	_mat.set_shader_parameter("cam_z", float(t.get("player_z")))
	_mat.set_shader_parameter("lamps", lamps)
	_mat.set_shader_parameter("core", float(t.call("core_vis")))
	_mat.set_shader_parameter("look", float(t.call("witness_progress")))
	_mat.set_shader_parameter("fade", float(t.call("fade_alpha")))
	_mat.set_shader_parameter("clock", float(t.get("_elapsed")))
