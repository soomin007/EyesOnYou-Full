class_name PlaceCard
extends Button

# 맵 선택 화면에 거는 한 장소. 게임에서 찍은 그 방의 그림이 거의 전부이고, 밑에 이름과 보상과 위험만 적는다.
# 고른 카드에만 불이 켜진다. 나머지는 불 꺼진 방처럼 어둡다. 그림은 tools/route_pics.py 가 찍는다.

const PICS: String = "res://assets/routes/%s.webp"
const REWARD_MARK: Dictionary = {"xp": "xp", "record": "heal", "recon": "recon"}
const REWARD_HUE: Dictionary = {"xp": UiKit.XP, "record": UiKit.HEAL, "recon": UiKit.RECON}
const SLEEP: Color = Color(0.34, 0.37, 0.43)     # 고르지 않은 그림의 밝기
const GROW: float = 1.03

var pic: TextureRect = null
var on: bool = false
var _cap: Panel = null
var _rim: Panel = null
var _words: VBoxContainer = null
var _plain: bool = false                          # 점 글씨가 카드에 들어가지 않는 말
var _tw: Tween = null

static func picture(id: String) -> Texture2D:
	var path: String = PICS % id
	return load(path) as Texture2D if ResourceLoader.exists(path) else null

# 이름과 그 밑의 한 줄이 차지하는 높이
static func caption(tight: bool) -> float:
	return 98.0 if not tight else 64.0

# urged 는 이 길을 권하는 이다. "veil", "rival", 없으면 빈 글자.
static func of(route: Dictionary, urged: String, box: Vector2, tight: bool, name_px: int, plain: bool = false) -> PlaceCard:
	var c := PlaceCard.new()
	c._plain = plain
	c.size = box
	c.custom_minimum_size = box
	c.pivot_offset = box * 0.5
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for s in ["normal", "hover", "pressed", "focus", "disabled"]:
		c.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	c._build(route, urged, box, tight, name_px)
	return c

func _build(route: Dictionary, urged: String, box: Vector2, tight: bool, name_px: int) -> void:
	var secret: bool = bool(route.get("hidden", false))
	var cap: float = caption(tight)
	var window := Control.new()
	window.clip_contents = true
	window.size = Vector2(box.x, box.y - cap)
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(window)
	pic = TextureRect.new()
	pic.texture = picture(str(route.get("id", "")))
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pic.size = window.size
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.modulate = SLEEP
	window.add_child(pic)
	if secret:                                      # 무엇이 있는지 아무도 모르는 방. 그림을 덮고 물음표만 둔다
		pic.self_modulate = Color(0.16, 0.15, 0.20)
		var ask: UiMark = UiMark.of("unknown", 96.0 if not tight else 64.0, UiKit.TEXT)
		ask.size = ask.custom_minimum_size
		ask.position = ((window.size - ask.size) * 0.5).round()
		window.add_child(ask)
	if urged != "":
		var by: Control = _badge(urged, tight)
		by.position = Vector2(10.0, 10.0) if not tight else Vector2(6.0, 6.0)
		window.add_child(by)
	if bool(route.get("challenge", false)):
		var timed: Control = _badge("timed", tight)
		window.add_child(timed)
		timed.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		timed.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		timed.offset_right = -10.0 if not tight else -6.0
		timed.offset_top = 10.0 if not tight else 6.0
	_cap = Panel.new()
	_cap.position.y = box.y - cap
	_cap.size = Vector2(box.x, cap)
	_cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cap)
	_words = UiKit.column(4 if not tight else 0)
	_words.alignment = BoxContainer.ALIGNMENT_CENTER
	_words.position = Vector2(14.0 if not tight else 8.0, 0.0)
	_words.size = Vector2(box.x - _words.position.x * 2.0, cap)
	_cap.add_child(_words)
	var title: Label = UiKit.label(UiKit.plain(str(route.get("name", "?"))), name_px, UiKit.TEXT, UiKit.SAY if name_px % 12 == 0 else 1)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.add_child(title)
	_words.add_child(_facts(route, secret, tight))
	_rim = Panel.new()
	_rim.size = box
	_rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rim)
	_paint(false)

# 받는 것과 위험. 점 글씨는 24 라야 또렷하므로, 그 크기로 카드에 들어가지 않는 말에서는 반듯한 글씨로 작게 적는다.
func _facts(route: Dictionary, secret: bool, tight: bool) -> HBoxContainer:
	var px: int = (UiKit.BODY if not tight else UiKit.NOTE) if _plain else UiKit.SAID
	var ink: int = 0 if _plain else UiKit.SAY
	var dot: float = float(px) - (4.0 if not _plain else 0.0)
	var r: HBoxContainer = UiKit.row(10 if not tight else 7)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	var kind: String = str(route.get("reward_type", ""))
	if secret:
		r.add_child(UiMark.of("unknown", dot, UiKit.SOFT))
	elif REWARD_MARK.has(kind):
		r.add_child(UiMark.of(str(REWARD_MARK[kind]), dot, REWARD_HUE[kind]))
		r.add_child(UiKit.label(RouteData.reward_type_label(kind), px, UiKit.TEXT, ink))
	r.add_child(UiKit.gap(0.0, 12.0 if not tight else 4.0))
	var risk: int = clampi(int(route.get("risk", 0)), 0, 3)
	r.add_child(UiKit.label("위험", px, UiKit.SOFT, ink))
	r.add_child(UiMark.of("unknown", dot, UiKit.SOFT) if secret else UiMark.gauge("risk", risk, 3, dot - 4.0, UiKit.RISK[risk]))
	return r

# 그림의 모서리에 붙이는 짧은 말. 누가 권하는 길인지, 시간이 정해진 방인지. 정체를 모르는 목소리는 물음표로 적는다.
func _badge(who: String, tight: bool) -> PanelContainer:
	var hue: Color = {"veil": UiKit.VEIL, "rival": UiKit.RIVAL}.get(who, UiKit.DANGER)
	var says: String = {"veil": "VEIL 추천", "rival": "누군가의 추천"}.get(who, "시간 제한")
	var b := PanelContainer.new()
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := StyleBoxFlat.new()
	s.bg_color = Color(UiKit.INK, 0.86)
	s.set_corner_radius_all(4)
	s.content_margin_left = 9.0
	s.content_margin_right = 10.0
	s.content_margin_top = 2.0
	s.content_margin_bottom = 3.0
	b.add_theme_stylebox_override("panel", s)
	var r: HBoxContainer = UiKit.row(9)
	if who != "timed":
		r.add_child(UiMark.of("star" if who == "veil" else "unknown", 18.0, hue))
	r.add_child(UiKit.label(says, UiKit.SAID if not tight else UiKit.NOTE, hue, UiKit.SAY if not tight else 1))
	b.add_child(r)
	return b

# 이름이나 보상이 카드의 폭을 넘친 만큼
func spill() -> float:
	return maxf(0.0, _words.get_combined_minimum_size().x - _words.size.x)

func lit(now: bool, dur: float = 0.14) -> void:
	if now == on and dur > 0.0:
		return
	on = now
	z_index = 1 if on else 0
	_paint(on)
	if _tw != null:
		_tw.kill()
	var big: Vector2 = Vector2.ONE * (GROW if on else 1.0)
	var hue: Color = Color.WHITE if on else SLEEP
	if dur <= 0.0:
		scale = big
		pic.modulate = hue
		return
	_tw = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tw.tween_property(self, "scale", big, dur)
	_tw.tween_property(pic, "modulate", hue, dur)

func _paint(bright: bool) -> void:
	var low := StyleBoxFlat.new()
	low.bg_color = UiKit.PLATE_HI if bright else Color(UiKit.PLATE, 0.92)
	_cap.add_theme_stylebox_override("panel", low)
	_words.modulate = Color.WHITE if bright else Color(0.74, 0.78, 0.84)
	var edge := StyleBoxFlat.new()
	edge.draw_center = false
	edge.set_border_width_all(3 if bright else 1)
	edge.border_color = UiKit.VEIL if bright else UiKit.EDGE
	_rim.add_theme_stylebox_override("panel", edge)
