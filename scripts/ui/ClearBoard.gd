class_name ClearBoard
extends VBoxContainer

# 방을 마친 뒤 검은 화면에 뜨는 정산. 받은 것을 한 줄씩 적고, 점수를 얻었으면 맨 밑에 합계를 크게 둔다.
# 줄은 0.12초 간격으로 나타나고 합계는 얻은 만큼 올라간다. 게임이 멈춘 동안(레벨 업 카드)에도 움직인다.

const GOLD: Color = Color(1.0, 0.84, 0.44)
const WIDE: float = 460.0

# lines 는 [{text, gain}]. gain 은 얻은 점수이고 없어도 된다. 글은 "이름" 이거나 "이름  값" 이다.
static func of(lines: Array, veil_line: String, total: int) -> ClearBoard:
	var b := ClearBoard.new()
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_constant_override("separation", UiKit.S3)
	var gained: int = 0
	var at: float = 0.05
	for ln in lines:
		var gain: int = int((ln as Dictionary).get("gain", 0))
		var parts: PackedStringArray = _split(Loc.t(str((ln as Dictionary).get("text", ""))))
		if gain > 0:
			parts = PackedStringArray([parts[0], "+%d" % gain])
			gained += gain
		var r: HBoxContainer = UiKit.row(UiKit.S5)
		r.custom_minimum_size.x = WIDE
		var l: Label = UiKit.label(parts[0], UiKit.SAID, UiKit.TEXT, UiKit.SAY)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(l)
		if parts.size() > 1:
			var v: Label = UiKit.label(parts[1], UiKit.SAID, GOLD if gain > 0 else UiKit.SOFT, UiKit.SAY)
			v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			r.add_child(v)
		b.add_child(r)
		UiKit.enter(r, at, 0.0, 0.18)
		at += 0.12
	if gained > 0:
		b.add_child(UiKit.divider())
		var sum: HBoxContainer = UiKit.row(UiKit.S5)
		var name_l: Label = UiKit.label("SCORE", UiKit.SAID, UiKit.SOFT, UiKit.SAY)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sum.add_child(name_l)
		var num: Label = UiKit.label(str(total - gained), UiKit.LOUD, UiKit.TEXT, UiKit.SAY)
		num.add_theme_font_override("font", UiKit.digits(UiKit.SAY))
		sum.add_child(num)
		b.add_child(sum)
		UiKit.enter(sum, at, 0.0, 0.18)
		var tw: Tween = num.create_tween()
		tw.tween_interval(at + 0.15)
		tw.tween_method(func(v: float) -> void: num.text = str(int(round(v))), float(total - gained), float(total), 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	if veil_line != "":
		b.add_child(UiKit.gap(UiKit.S4))
		var say: TalkLine = TalkLine.of("VEIL", veil_line, 760.0)
		b.add_child(say)
		say.show_plain(at + 0.15)
	return b

static func _split(body: String) -> PackedStringArray:
	for sep in ["\n", "  "]:
		var k: int = body.find(str(sep))
		if k > 0:
			return PackedStringArray([body.substr(0, k), body.substr(k + str(sep).length()).strip_edges()])
	return PackedStringArray([body])
