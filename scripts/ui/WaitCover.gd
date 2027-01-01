class_name WaitCover
extends CanvasLayer

# 웹에서 방의 그림을 받는 동안 보이는 화면. 곧 들어갈 방의 그림에 등이 하나씩 켜지고, 다 켜지면 방으로 들어간다. 오른쪽 아래에서는 요원이 달린다(RunMark).
# 검은 화면 가운데에 가는 막대 하나만 있던 것을 바꿨다(2026-12-29 사용자 "바 하나만 뜨는 대신 볼 거리를 넣든지 꾸미기라도").
# 금방 끝나는 기다림에는 그림을 꺼내지 않는다. 잠깐 떴다 사라지면 오히려 번쩍이는 것으로 보인다.

const AFTER: float = 0.5                 # 이보다 오래 걸릴 때만 그림을 보인다(초)
const LAMPS: Shader = preload("res://assets/shaders/lamps.gdshader")
const LESSON: String = "route_training"
const SHAPE: float = 0.47                # 창의 높이(너비를 1로 쳤을 때)

var place: String = ""
var _dark: ColorRect = null
var _page: CenterContainer = null
var _mat: ShaderMaterial = null
var _run: RunMark = null
var _k: float = 0.0
var _age: float = 0.0

static func of(rid: String) -> WaitCover:
	var c := WaitCover.new()
	c.layer = 120
	c.process_mode = Node.PROCESS_MODE_ALWAYS
	c.place = LESSON if rid == "tutorial" else rid
	c._dark = ColorRect.new()
	c._dark.color = Color(0.0, 0.0, 0.0, 0.0)
	c._dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(c._dark)
	return c

# 프레임마다 부른다. k 는 받은 만큼(0~1), far 는 아직 다 오지 않은 파일이 있는가이다.
func step(k: float, delta: float, far: bool = false) -> void:
	_age += delta
	_dark.color.a = minf(_dark.color.a + delta * 6.0, 1.0)
	if _age < AFTER:
		return
	if _page == null:
		_build()
	_page.modulate.a = minf(_page.modulate.a + delta * 4.0, 1.0)
	_run.modulate.a = _page.modulate.a
	_run.step(k, delta, far)
	_k = maxf(_k, lerpf(_k, k, 1.0 - exp(-delta * 6.0)))
	_mat.set_shader_parameter("k", _k)

# 새 방이 뒤에서 자리를 잡은 다음에 걷는다.
func leave() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if _page != null:
		var t: Tween = create_tween()
		t.tween_method(func(v: float) -> void: _mat.set_shader_parameter("k", v), _k, 1.0, 0.18)
		t.tween_property(_page, "modulate:a", 0.0, 0.22)
		t.parallel().tween_property(_run, "modulate:a", 0.0, 0.22)
		t.parallel().tween_property(_dark, "color:a", 0.0, 0.30)
		await t.finished
	queue_free()

func _build() -> void:
	var view: Vector2 = _dark.get_viewport_rect().size
	var tight: bool = view.y < 600.0
	_page = CenterContainer.new()
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.modulate.a = 0.0
	add_child(_page)
	_run = RunMark.of()
	_run.modulate.a = 0.0
	add_child(_run)
	var v: VBoxContainer = UiKit.column(UiKit.S4)
	_page.add_child(v)
	_mat = ShaderMaterial.new()
	_mat.shader = LAMPS
	var pic := TextureRect.new()
	pic.texture = PlaceCard.picture(place)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.material = _mat
	var wide: float = floorf(minf(view.x * 0.66, 860.0))
	pic.custom_minimum_size = Vector2(wide, floorf(wide * SHAPE))
	if pic.texture != null:                  # 그림에서 가운데 높이만 쓴다. 등은 창의 왼쪽 끝에서 오른쪽 끝까지 고르게 켜진다
		var cut := AtlasTexture.new()
		var whole: Vector2 = pic.texture.get_size()
		var tall: float = whole.x * SHAPE
		cut.atlas = pic.texture
		cut.region = Rect2(0.0, floorf((whole.y - tall) * 0.62), whole.x, tall)
		cut.filter_clip = true
		pic.texture = cut
		_mat.set_shader_parameter("part", Vector4(0.0, cut.region.position.y / whole.y, 1.0, tall / whole.y))
	v.add_child(pic)
	var name_l: Label = UiKit.label("훈련장" if place == LESSON else str(RouteData.get_route_by_id(place).get("name", "")), UiKit.HEAD if tight else UiKit.SIGN, UiKit.TEXT, UiKit.SAY)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(name_l)
	if OrientationGuard.is_touch_device():   # 손가락으로 하는 기기에는 이름이 적힌 단추가 화면에 있다
		return
	var word: Callable = func(keys: Array) -> String:
		var out: PackedStringArray = PackedStringArray()
		for i in 4:
			out.append("%s : %s" % [keys[i], Loc.t(["이동", "점프", "사격", "대시"][i])])
		return "   ".join(out)
	var mine: Array = ["%s/%s" % [GameState.action_label("move_left"), GameState.action_label("move_right")]]
	for act: String in ["jump", "attack", "dash"]:
		mine.append(GameState.action_label(act))
	var keys: UiHint = UiHint.two(str(word.call(mine)), str(word.call(["D-Pad", "A", "X", "B"])), 0.5, UiKit.BODY)
	keys.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(keys)
