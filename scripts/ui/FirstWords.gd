class_name FirstWords
extends Control

# 잔류 엔딩의 끝. 임무를 처음 받을 때 본 그림(ActScene 0)과 그때 VEIL 이 말하던 창을 그대로 다시 놓는다. 자리와 크기는 Briefing 과 같다.
# 전에는 "이듬해 다른 요원이 같은 골목으로 들어왔다"고 말로만 적었다. 처음에 어디로 들어왔는지 기억하는 사람만 알아들을 수 있었고,
# 다른 길로 들어온 사람에게는 맞지도 않는 말이었다(2027-01-01 사용자). 그림과 창과 첫마디가 같으면 기억을 더듬지 않아도 알아본다.

const FADE: float = 0.8          # 앞의 그림이 어두워지는 시간
const DARK: float = 0.5
const RISE: float = 1.2

var _pane: VisorPane = null
var _face: TextureRect = null
var _live: VeilFace = null
var _said: Label = null
var _full: String = ""
var _tw: Tween = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art := ActScene.new(0)
	add_child(art)
	art.dim(true, 0.0)
	_live = VeilFace.film(self, 132.0)
	_face = TextureRect.new()
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.texture = _live.film_texture()
	_face.material = VeilFace.plain_film()
	_face.visible = false
	add_child(_face)
	resized.connect(_layout)

# 앞의 그림이 어두워지고, 처음의 그림이 떠오른다.
func rise() -> void:
	modulate = Color(0.0, 0.0, 0.0, 0.0)
	_tw = create_tween()
	_tw.tween_property(self, "modulate:a", 1.0, FADE)
	_tw.tween_interval(DARK)
	_tw.tween_property(self, "modulate", Color.WHITE, RISE)

# 건너뛴 사람에게는 곧바로 보인다.
func settle() -> void:
	if _tw != null:
		_tw.kill()
	modulate = Color.WHITE

# VEIL 의 말. shown 은 드러난 글자 수다.
func put(full: String, shown: int) -> void:
	if full != _full:
		_full = full
		_live.speak(true, "calm")
		_open()
	_said.visible_ratio = clampf(float(shown) / maxf(float(full.length()), 1.0), 0.0, 1.0)
	if shown >= full.length():
		_live.speak(false)

func _open() -> void:
	var tight: bool = size.y < 600.0
	if _pane != null:
		_pane.queue_free()
		_said.queue_free()
	_pane = VisorPane.of(GameState.veil_tone_color(), 0.0, 0.0, "VEIL", false, UiKit.SAID if not tight else UiKit.BODY)
	_pane.fill = 0.74
	add_child(_pane)
	_pane.close_in(26.0, true)
	_said = UiKit.para("", UiKit.HEAD if not tight else UiKit.BODY, UiKit.TEXT, 640.0 if not tight else 500.0)
	_said.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	UiKit.style(_said, UiKit.HEAD if not tight else UiKit.BODY, UiKit.TEXT, UiKit.SAY)
	_said.add_theme_constant_override("line_spacing", 9 if not tight else 6)
	_said.text = TextUtil.keep_all(UiKit.fold(_full, UiKit.HEAD if not tight else UiKit.BODY, _said.custom_minimum_size.x, 0, UiKit.SAY))
	add_child(_said)
	_face.visible = true
	_layout()

func _layout() -> void:
	if _pane == null or size.x < 8.0:
		return
	var tight: bool = size.y < 600.0
	var x: float = 64.0 if not tight else 34.0
	var top: float = 176.0 if not tight else 84.0
	var face: float = 132.0 if not tight else 84.0
	_said.reset_size()
	_pane.position = Vector2(x + face + 14.0, top + 4.0)
	_pane.size = Vector2(_said.custom_minimum_size.x + 48.0, maxf(face, _said.size.y + (52.0 if not tight else 38.0)))
	_said.position = (_pane.position + Vector2(24.0, (_pane.size.y - _said.size.y) * 0.5 + 2.0)).round()
	_face.size = Vector2(face, face)
	_face.position = Vector2(x - 6.0, _pane.position.y + (_pane.size.y - face) * 0.5)
