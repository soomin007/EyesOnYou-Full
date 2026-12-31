class_name GlitchWord
extends TextureRect

# 아직 열리지 않아 가려 둔 이름. 글을 한 번만 그려 그림으로 만들고, 그것을 셰이더(word_glitch.gdshader)가 토막 내어 섞는다.
# 단추(host)의 글이 놓일 자리를 그대로 덮으므로, 단추는 제 글을 투명하게 두면 된다.

const GLITCH: Shader = preload("res://assets/shaders/word_glitch.gdshader")
const FINE: float = 3.0              # 큰 화면에서도 획의 끝이 뭉개지지 않게 이만큼 크게 그려 둔다
const PACE: float = 1.3              # 토막 하나가 1초에 바뀌는 횟수
const EDGE: float = 0.4              # 글의 양옆으로 토막이 밀려 나갈 수 있는 거리(글자 크기의 배수)

var _mat: ShaderMaterial = ShaderMaterial.new()
var _t: float = 0.0
var _rush: float = 0.0               # 눌렀는데 열리지 않을 때 잠깐 빠르게 뒤섞인다
var _host: Button = null
var _rest: Color
var _lit: Color

# 단추의 글을 가리고 그 자리에 놓는다. pad 는 단추의 왼쪽 끝에서 글까지의 거리, rest 와 lit 은 고르지 않았을 때와 골랐을 때의 색이다.
static func over(host: Button, px: int, pad: float, rest: Color, lit: Color) -> GlitchWord:
	var g := GlitchWord.new()
	g._host = host
	g._rest = rest
	g._lit = lit
	var body: String = host.atr(host.text)
	for k in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		host.add_theme_color_override(k, Color.TRANSPARENT)
	var f: Font = UiKit.font(1)
	var lines: PackedStringArray = body.split("\n")
	var w: float = 0.0
	for l in lines:
		w = maxf(w, f.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	var row: float = f.get_height(px)
	var room := Vector2(ceilf(w) + px * EDGE * 2.0, ceilf(row * lines.size()) + px * 0.4)      # 토막이 밀려 나갈 여유
	var view := SubViewport.new()
	view.size = Vector2i(room * FINE)
	view.size_2d_override = Vector2i(room)
	view.size_2d_override_stretch = true
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.size = room
	view.add_child(back)
	var l: Label = UiKit.label("", px, Color.WHITE, 1)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.text = body
	l.position = Vector2(px * EDGE, (room.y - row * lines.size()) * 0.5)
	view.add_child(l)
	g.add_child(view)
	g.texture = view.get_texture()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g.size = room
	g.position = Vector2(pad - px * EDGE, (host.custom_minimum_size.y - room.y) * 0.5)
	g._mat.shader = GLITCH
	g._mat.set_shader_parameter("size", room)
	g._mat.set_shader_parameter("em", float(px))
	g.material = g._mat
	host.add_child(g)
	return g

func refuse() -> void:
	_rush = 1.0

func _process(delta: float) -> void:
	_rush = move_toward(_rush, 0.0, delta / 0.45)
	if GameState.screen_fx_enabled:
		_t += delta * PACE * (1.0 + 2.0 * _rush)      # 빨라져도 토막 하나가 1초에 네 번을 넘게 바뀌지 않는다
		_mat.set_shader_parameter("tick", _t)
	_mat.set_shader_parameter("ink", _lit if _host.has_focus() else _rest)
