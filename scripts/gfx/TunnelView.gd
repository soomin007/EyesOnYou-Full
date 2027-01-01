class_name TunnelView
extends TextureRect

# 14-2 드라이브로 가는 복도의 그림. CoreTunnel 의 상태(걸어온 거리, 전등, 흔들림)를 셰이더에 넘기기만 한다.
# 진행과 소리는 CoreTunnel 이 맡고 이 노드는 읽기만 한다. 그림은 assets/shaders/tunnel.gdshader 에 있고, 등이 켜진 끝 방은 CoreEnd 가 그 위에 얹는다.
#
# 픽셀마다 빛을 계산하므로 창 크기만큼 그리면 약한 기기에서 느려진다. 그래서 따로 둔 작은 화면에 그려 늘려 붙이고,
# 프레임이 밀리면 화질을 한 단계씩 낮춘다. 두 단계를 낮춰도 빨라지지 않으면 그림 탓이 아니므로 되돌리고 그만둔다
# (가려진 탭이나 절전 모드에서는 브라우저가 30프레임으로 묶는다).

const SHADER: Shader = preload("res://assets/shaders/tunnel.gdshader")
const LEVELS: Array = [[1.5, 2], [1.0, 2], [1.0, 1], [0.75, 1], [0.5, 1]]   # 해상도 배율, 픽셀마다 쏘는 광선 수
const SLOW: float = 0.021        # 이보다 오래 걸리는 프레임이 이어지면 낮춘다
const WATCH: int = 24            # 몇 프레임을 보고 판단하는가

var t: Node = null               # CoreTunnel. 서로를 참조하는 형을 만들지 않으려고 Node 로 둔다
var level: int = 1
var _mat: ShaderMaterial = null
var _port: SubViewport = null
var _pane: ColorRect = null
var the_end: CoreEnd = null     # 끝 방의 그림. 드라이브를 뽑는 장면(DriveReveal)이 손과 드라이브를 움직인다
var _took: float = 0.0
var _seen: int = -30             # 장면이 막 떴을 때의 느린 프레임은 세지 않는다
var _before: float = 0.0         # 화질을 낮추기 전의 프레임 시간
var _tried: int = 0              # 효과를 못 본 채 낮춘 단계 수
var _settled: bool = false

static func of(tunnel: Node) -> TunnelView:
	var v := TunnelView.new()
	v.t = tunnel
	return v

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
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
	the_end = CoreEnd.new()
	add_child(the_end)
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
	if _settled or _seen <= 0:
		return
	_took += delta
	if _seen >= WATCH:
		_judge(_took / float(_seen))
		_took = 0.0
		_seen = 0

func _judge(frame: float) -> void:
	if _tried > 0 and frame < _before * 0.85:
		_tried = 0
	if frame <= SLOW:
		_tried = 0
		return
	if _tried >= 2 or level >= LEVELS.size() - 1:
		level -= _tried
		_settled = true
		_fit()
		return
	if _tried == 0:
		_before = frame
	_tried += 1
	level += 1
	_fit()

func _push() -> void:
	if t == null or size.x < 2.0:
		return
	var eye: Vector2 = Vector2(size.x * float(t.call("eye_side")), size.y * float(t.call("eye_line"))) + (t.get("view_bob") as Vector2)
	var focal: float = float(t.call("current_focal"))
	var lamp: float = float(t.call("end_lamp"))
	var lamps := PackedFloat32Array()
	for i in CoreTunnel.LIGHT_ZS.size():
		lamps.append(float(t.call("lamp_intensity", i)))
	_mat.set_shader_parameter("size", size)
	_mat.set_shader_parameter("center", eye)
	_mat.set_shader_parameter("focal", focal)
	_mat.set_shader_parameter("cam_z", float(t.get("player_z")))
	_mat.set_shader_parameter("lamps", lamps)
	_mat.set_shader_parameter("end_lamp", lamp)
	_mat.set_shader_parameter("fade", float(t.call("fade_alpha")))
	_mat.set_shader_parameter("clock", float(t.get("_elapsed")))
	# 끝 방의 그림이 화면을 다 덮으면 그 밑의 복도는 그리지 않는다
	var over: bool = the_end.seat(eye, focal, float(t.get("player_z")), lamp)
	_port.render_target_update_mode = SubViewport.UPDATE_DISABLED if over else SubViewport.UPDATE_ALWAYS
