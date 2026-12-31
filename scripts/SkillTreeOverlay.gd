class_name SkillTreeOverlay
extends CanvasLayer

# 전체 스킬 트리 열람 오버레이(독립).
# 목적: 레벨업 픽 3장만으론 안 보이는 "라인 점증(T2, T3에 뭐가 오는지)"을 한눈에.
# 일시정지 메뉴 / 레벨업 화면에서 버튼으로 열고, Esc/취소로 닫는다.
# paused 상태는 건드리지 않는다. 밑에 깔린 pause/levelup 오버레이가 계속 paused를 원함.
#
# 바닥에서 올라온 전선 다발이 요원 뒤에서 계열 셋으로 갈라지고, 라인마다 가지 하나가 T1, T2, T3 마디를 달고 자란다.
# 마디마다 그 단계의 이름을 적어, 눌러 보지 않아도 다음에 무엇이 오는지 보인다.
# 가지 하나가 버튼 하나다. 초점이 오면 그 가지에 테두리가 서고 오른쪽 판에 세 단계의 설명이 모두 적힌다.

# 계열 색은 단일 소스(SkillTreeData)에서. 트리 텍스트와 아이콘이 같은 색으로 보이게.
const FAMILY_COLORS: Dictionary = SkillTreeData.FAMILY_COLORS

var _prev_focus: Control = null
var _root: Control = null
var _page: Control = null
var _wires: Wires = null
var _detail: VBoxContainer = null
var _panel: PanelContainer = null
var _foot: float = 0.0                          # 오른쪽 판이 내려올 수 있는 끝. 그 아래는 "닫기"의 자리다
var _pad: Vector2 = Vector2.ZERO         # 오른쪽 판의 안쪽 여백
var _limbs: Array = []                   # 가지 버튼. 왼쪽부터
var _picked: String = ""

# host(보통 pause/levelup CanvasLayer) 위에 얹어 띄운다.
static func open(host: Node) -> SkillTreeOverlay:
	var o := SkillTreeOverlay.new()
	host.add_child(o)
	return o

func _init() -> void:
	layer = 60  # pause(50), levelup(46)보다 위
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	_prev_focus = get_viewport().gui_get_focus_owner()
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = UiKit.INK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)
	_layout()
	get_viewport().size_changed.connect(_layout)
	UiKit.enter(_page, 0.0)
	# 트리거 입력(메뉴 버튼 Enter)이 첫 라인에 carry돼 바로 눌리는 사고 방지. 짧은 지연 후 포커스.
	if _limbs.size() > 0:
		GameState.arm_focus_with_delay(self, _limbs[0] as Button, 0.25)

func _layout() -> void:
	if not is_inside_tree():
		return
	var view: Vector2 = get_viewport().get_visible_rect().size
	if view.x < 8.0:
		return
	var redo: bool = _page != null
	if redo:
		_root.remove_child(_page)
		_page.queue_free()
	_page = Control.new()
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_page)
	var tight: bool = view.y < 600.0
	var pw: float = 372.0 if view.x > 1100.0 else 286.0       # 폰도 방에서 열 때는 배율이 작아(1.1) 넓은 판을 쓴다. 좁은 판의 작은 글은 읽기 어렵다
	var m: float = 14.0 if not tight else 8.0

	_build_tree(Vector2(view.x - pw - m * 2.0, view.y), tight)

	var head: VBoxContainer = UiKit.column(UiKit.S2 if not tight else UiKit.S1)
	head.position = Vector2(28.0 if not tight else 18.0, 16.0 if not tight else 8.0)
	_page.add_child(head)
	head.add_child(UiKit.label("스킬 트리", UiKit.SIGN if not tight else UiKit.SAID, UiKit.TEXT, UiKit.SAY))
	var legend: HBoxContainer = UiKit.row(UiKit.S5 - 4)
	for e in [["own", "익힘"], ["next", "다음에 나올 수 있음"], ["lock", "잠김"]]:
		var r: HBoxContainer = UiKit.row(7)
		var kn := Knob.new()
		kn.state = str(e[0])
		kn.hue = Color(0.80, 0.85, 0.91)
		kn.custom_minimum_size = Vector2(20.0, 20.0) if not tight else Vector2(16.0, 16.0)
		kn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(kn)
		r.add_child(UiKit.label(str(e[1]), UiKit.NOTE if tight else UiKit.BODY, UiKit.TEXT if str(e[0]) != "lock" else UiKit.SOFT))
		legend.add_child(r)
	head.add_child(legend)
	# 나무만 보면 아무 마디나 고를 수 있는 것으로 읽힌다. 카드가 어떻게 나오는지 이름 옆에 적는다(2026-12-29 지적).
	var from: float = head.position.x + UiKit.text_width("스킬 트리", UiKit.SIGN if not tight else UiKit.SAID, UiKit.SAY) + 26.0
	var span: float = _panel_left(view, pw, m) - from - 20.0
	var how: String = UiKit.plain(Loc.t("레벨이 오를 때마다 전투, 이동, 생존 카드가 한 장씩 나옵니다."))
	var hs: int = UiKit.BODY if not tight and UiKit.text_width(how, UiKit.BODY) <= span else UiKit.NOTE
	var rule: Label = UiKit.label(TextUtil.keep_all(UiKit.by_sentence(how, hs, span)), hs, UiKit.TEXT)
	rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rule.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	rule.position = Vector2(from, head.position.y - 4.0)
	rule.custom_minimum_size = Vector2(span, 44.0 if not tight else 30.0)
	_page.add_child(rule)

	_pad = UiKit.inset(22.0, 20.0) if not tight else UiKit.inset(14.0, 12.0)
	_panel = UiKit.panel(_pad.x, _pad.y)
	_panel.position = Vector2(view.x - pw - m, m)
	_panel.custom_minimum_size = Vector2(pw, 0.0)
	_foot = view.y - (m + UiKit.touch() + 4.0 if OrientationGuard.is_touch_device() else 46.0)
	_page.add_child(_panel)
	if redo and _picked != "":
		var keep: String = _picked
		_picked = ""
		for b in _limbs:
			if str((b as Button).get_meta("sid")) == keep:
				UiKit.focus_soon(b as Button)
	else:
		_fresh_panel()
		_detail.add_child(_say("스킬을 고르면 세 단계의 효과가 여기에 보입니다.", UiKit.SOFT))
	# 닫는 길은 언제나 오른쪽 아래에 둔다. 폰에는 Esc 가 없어 단추를 준다.
	if OrientationGuard.is_touch_device():
		var x: Button = UiKit.button("닫기", UiKit.NORMAL, UiKit.BODY, pw)
		x.pressed.connect(_close)
		x.position = Vector2(_panel.position.x, view.y - m - UiKit.touch())
		_page.add_child(x)
	else:
		var hint: UiHint = UiHint.two("←/→/↑/↓ : 둘러보기   ESC : 닫기", "D-Pad/스틱 : 둘러보기   B : 닫기", 0.0, UiKit.NOTE)
		hint.position = Vector2(_panel.position.x + 2.0, view.y - 40.0)
		hint.size.x = pw
		_page.add_child(hint)
	if redo and _picked == "" and _limbs.size() > 0 and get_viewport().gui_get_focus_owner() == null:
		GameState.arm_focus_with_delay(self, _limbs[0] as Button, 0.25)

func _panel_left(view: Vector2, pw: float, m: float) -> float:
	return view.x - pw - m

# ── 나무 ──────────────────────────────────────────────────

func _build_tree(room: Vector2, tight: bool) -> void:
	_limbs.clear()
	var k: float = room.y / 720.0
	var side: float = 22.0 if not tight else 6.0
	var gap: float = 16.0 if not tight else 8.0
	var pitch: float = (room.x - side * 2.0 - gap * 2.0) / 8.0
	var cx: float = side + pitch * 4.0 + gap                    # 이동 계열 두 가지의 한가운데
	var ground: float = room.y - 22.0 * k
	_draw_room(room, cx, ground, k)

	_wires = Wires.new()
	_wires.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wires.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wires.k = k
	_page.add_child(_wires)

	_add_floors(room, side, side + pitch * 3.0 + gap * 0.5, cx, tight, k)

	var fams: Array = [SkillTreeData.FAMILY_COMBAT, SkillTreeData.FAMILY_MOBILITY, SkillTreeData.FAMILY_SURVIVAL]
	var x: float = side + pitch * 0.5
	for f in 3:
		var fam: String = str(fams[f])
		var hue: Color = FAMILY_COLORS.get(fam, Color.WHITE)
		var ids: Array = []
		for l in SkillTreeData.LINES:
			if str((l as Dictionary).get("family", "")) == fam:
				ids.append(str((l as Dictionary).get("id", "")))
		var mid: float = x + pitch * (ids.size() - 1) * 0.5
		# 갈림 상자. 계열 이름이 이 상자에 적힌다.
		var fork: Vector2 = Vector2(mid, (550.0 if f != 1 else 524.0) * k)
		for i in ids.size():
			var u: float = (x - cx) / (room.x * 0.5)
			var drop: float = u * u * 34.0 * k                  # 바깥 가지일수록 낮아 나무 갓이 둥글다
			var pts: Array = []
			for t in 3:
				pts.append(Vector2(x + u * (7.0 if not tight else 1.5) * t * k, [386.0, 264.0, 146.0][t] * k + drop))
			var out: Vector2 = fork + Vector2((i - (ids.size() - 1) * 0.5) * 16.0 * k, -15.0 * k)
			_add_limb(str(ids[i]), hue, out, pts, pitch, tight, k)
			x += pitch
		x += gap
		_wires.trunks.append({"root": Vector2(cx + (f - 1) * 19.0 * k, ground), "split": 622.0 * k, "to": fork + Vector2(0.0, 15.0 * k), "hue": hue})
		var box: PanelContainer = UiKit.panel(12.0 * k, 0.0, 1.0)
		if UiKit.steel():
			# 전선이 모이는 낮은 쇠상자. 글쇠보다 어두워 누르는 것으로 보이지 않는다
			var tin: SteelBox = SteelBox.of("cap", 12.0 * k, 0.0)
			tin.tint = Color(0.62, 0.62, 0.64)
			box.add_theme_stylebox_override("panel", tin)
		else:
			box.add_theme_stylebox_override("panel", UiKit.plate("normal", 12.0 * k, 0.0, hue.darkened(0.35)))
		var fl: Label = UiKit.label(fam, UiKit.BODY if not tight else UiKit.NOTE, hue, 1)
		fl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		box.add_child(fl)
		box.custom_minimum_size = Vector2(76.0, 30.0) * k
		box.position = fork - box.custom_minimum_size * 0.5
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_page.add_child(box)

	# 이동 계열에는 처음부터 가진 두 가지(대시, 더블 점프)도 함께 둔다. 줄기 아래쪽에서 갈라진 짧은 마디다.
	# 이름이 긴 말에서는 글이 가운데 선 요원을 가리지 않게 두 마디를 똑같이 바깥으로 민다.
	var reach: float = 112.0 * k
	for bid in ["dash", "double_jump"]:
		reach = maxf(reach, _span(_bud_name(str(bid)), 1) * 0.5 + 30.0 * k)
	var way: float = -1.0
	for bid in ["dash", "double_jump"]:
		_add_bud(str(bid), Vector2(cx + way * reach, 646.0 * k), Vector2(cx + way * 6.0 * k, 652.0 * k), k)
		way = 1.0

	# 나무 앞에 등을 보이고 선 요원
	var p := MeshPainter.new()
	p.push(Vector2(cx, ground), Vector2(1.30, 1.30) * k)
	var who: Sprite2D = TitleBaked.back()
	if who == null:
		TitleArt.agent(p, Color(0.66, 0.78, 0.92, 0.95), Color(0.66, 0.78, 0.92, 0.95))
	else:
		p.glow(Vector2(2.0, 0.6), 24.0, 2.6, Color(0, 0, 0, 0.85), 1.1)
	p.pop()
	p.commit(_page, 0, "Agent")
	if who != null:
		var stand := Node2D.new()
		stand.position = Vector2(cx, ground)
		stand.scale = Vector2(1.30, 1.30) * k
		stand.add_child(who)
		_page.add_child(stand)
	_wire_focus()

# 둘째 단계와 셋째 단계가 몇 막부터 나오는지 나무에 층으로 긋는다. 이미 열린 층은 긋지 않으므로 막이 올라가면 줄이 하나씩 사라진다.
func _add_floors(room: Vector2, side: float, at: float, cx: float, tight: bool, k: float) -> void:
	var act: int = GameState.act_for_stage(GameState.current_stage)
	for t: int in [2, 3]:
		if SkillTreeData.is_open(t, act):
			continue
		var line := Floor.new()
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.from = side
		line.to = room.x - side
		line.mid = cx
		line.half = room.x * 0.5
		line.top = (346.0 if t == 2 else 226.0) * k
		line.drop = 34.0 * k
		_page.add_child(line)
		var tag: Label = UiKit.label(opens(t), UiKit.NOTE if not tight else 12, UiKit.TEXT)
		tag.text = tag.text.lstrip("(（").rstrip(")）")
		UiKit.ground(tag, 5, 0.94)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_page.add_child(tag)
		var wide: Vector2 = tag.get_combined_minimum_size()
		tag.position = Vector2(at, line.y_at(at)) - wide * 0.5
		tag.z_index = 1
		line.hole = Vector2(at - wide.x * 0.5 - 9.0, at + wide.x * 0.5 + 9.0)

# 나무가 선 방. 바닥에 박힌 조명 한 줄이 나무 뒤 벽을 밝힌다.
func _draw_room(room: Vector2, cx: float, ground: float, k: float) -> void:
	var p := MeshPainter.new()
	p.rect_v(0.0, 0.0, room.x + 420.0, ground, Color(0.030, 0.039, 0.053), Color(0.050, 0.062, 0.081))
	for e in [[0.045, 1.0], [0.262, 0.7], [0.655, 0.9], [0.935, 0.8]]:
		var sx: float = room.x * float(e[0])
		p.rect(sx, 0.0, 2.0, ground, Color(0.016, 0.021, 0.030, 0.9 * float(e[1])))
		p.rect(sx + 2.0, 0.0, 1.0, ground, Color(0.090, 0.110, 0.140, 0.6 * float(e[1])))
	for e in [[0.0, 0.262, 0.335], [0.262, 0.655, 0.155], [0.655, 1.5, 0.47]]:
		p.rect(room.x * float(e[0]), room.y * float(e[2]), room.x * (float(e[1]) - float(e[0])), 2.0, Color(0.016, 0.021, 0.030, 0.8))
	p.rect_v(0.0, ground, room.x + 420.0, room.y - ground, Color(0.052, 0.063, 0.080), Color(0.028, 0.035, 0.046))
	p.begin_light()
	p.glow(Vector2(cx, ground - 40.0 * k), 420.0 * k, 330.0 * k, Color(0.42, 0.54, 0.70, 0.30), 1.8)
	p.glow(Vector2(cx, ground), 210.0 * k, 15.0 * k, Color(0.72, 0.82, 0.95, 0.60), 1.3)
	p.end_light()
	p.rect(cx - 82.0 * k, ground - 2.0 * k, 164.0 * k, 3.0 * k, Color(0.86, 0.92, 1.0))
	p.commit(_page, 0, "Room")

# 단계 이름을 마디 아래 폭에 맞춘다. 넘치면 띄어쓰기, 폭 없는 빈칸, 더하기 뒤 가운데 두 줄의 길이가 가장 비슷해지는 곳에서 한 번 나눈다.
func _fit(raw: String, width: float) -> String:
	var body: String = Loc.t(raw)
	var best: String = body
	var least: float = _span(body)
	if least <= width:
		return body
	for i in range(1, body.length() - 1):
		var gap: bool = body[i] == " " or body[i] == "\u200b"
		if not gap and body[i - 1] != "+":
			continue
		var a: String = body.substr(0, i)
		var z: String = body.substr(i + (1 if gap else 0))
		var wide: float = maxf(_span(a), _span(z))
		if wide < least:
			least = wide
			best = a + "\n" + z
	return best

func _span(body: String, weight: int = 0) -> float:
	return UiKit.font(weight).get_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.NOTE).x

func _bud_name(bid: String) -> String:
	return Loc.t("%s (기본)") % Loc.t(str((SkillTreeData.BASELINE.get(bid, {}) as Dictionary).get("name", bid)))

func _add_limb(sid: String, hue: Color, out: Vector2, pts: Array, pitch: float, tight: bool, k: float) -> void:
	var owned: int = GameState.get_skill_tier(sid)
	var b: Button = UiKit.hotspot()
	var radii: Array = [27.0 * k, 21.0 * k, 21.0 * k]
	var line_h: float = 18.0
	var seat: Array = []                                        # 마디마다 이름이 끝나는 높이. 전선은 그 아래에 닿는다
	var names: Array = []
	for t in 3:
		# 마디가 가지 한가운데에서 비켜 선 만큼 이름의 자리도 좁아진다. 고른 가지의 테두리에 닿지 않게 한다.
		var body: String = _fit(str(SkillTreeData.find_tier(sid, t + 1).get("name", sid)), pitch - 10.0 - 2.0 * absf((pts[t] as Vector2).x - (pts[1] as Vector2).x))
		names.append(body)
		seat.append((pts[t] as Vector2).y + float(radii[t]) + (6.0 if not tight else 3.0) + line_h * (2 if body.contains("\n") else 1))
	var top: float = (pts[2] as Vector2).y - 34.0 * k
	b.position = Vector2((pts[1] as Vector2).x - pitch * 0.5, top)
	b.size = Vector2(pitch, float(seat[0]) + 9.0 * k - top)
	b.set_meta("sid", sid)
	_page.add_child(b)
	_wires.limbs.append({"sid": sid, "hue": hue, "from": out, "pts": pts, "radii": radii, "seat": seat, "owned": owned, "box": Rect2(b.position, b.size)})
	for t in 3:
		var n := Knob.new()
		n.state = "own" if t < owned else ("next" if t == owned and SkillTreeData.is_open(t + 1, GameState.act_for_stage(GameState.current_stage)) else "lock")
		n.hue = hue
		n.body = "T%d" % (t + 1) if t > 0 else ""
		var d: float = float(radii[t]) * 2.0
		n.size = Vector2(d, d)
		n.position = pts[t] - b.position - n.size * 0.5
		b.add_child(n)
		if t == 0:
			n.add_child(_icon(sid, str(SkillTreeData.find_line(sid).get("family", "")), d, owned > 0))
		# 폰의 좁은 가지에서 한 낱말이 가지보다 넓으면 글씨를 조금 줄인다. 터치 화면은 1.25배로 그리므로 12px 도 15px 로 보인다.
		var room: float = pitch - 6.0
		var wide: float = 0.0
		for one in str(names[t]).split("\n"):
			wide = maxf(wide, _span(str(one)))
		var fs: int = UiKit.NOTE if not tight or wide <= room else maxi(12, floori(UiKit.NOTE * room / wide))
		var l: Label = UiKit.label(str(names[t]), fs, UiKit.TEXT if t <= owned else UiKit.SOFT, 1 if t < owned else 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_constant_override("line_spacing", -1)
		b.add_child(l)                                          # 크기는 붙인 뒤에 정한다. 붙기 전에는 글의 폭을 기본 글씨 16px 로 잰다
		l.size = Vector2(pitch, line_h)
		l.position = Vector2((pts[t] as Vector2).x - b.position.x - pitch * 0.5, (pts[t] as Vector2).y - b.position.y + float(radii[t]) + (5.0 if not tight else 2.0))
	_hook(b, sid)

# 가진 마디는 계열 색으로 꽉 차 있으므로 그 위의 그림은 어두운 색으로 눌러 찍는다.
func _icon(sid: String, fam: String, d: float, owned: bool) -> SkillIcon:
	var ic := SkillIcon.new()
	ic.skill_id = sid
	ic.family = fam
	ic.size = Vector2(d, d) * 0.84
	ic.position = Vector2(d, d) * 0.08
	if owned:
		ic.modulate = Color(0.05, 0.07, 0.10)
	return ic

func _add_bud(bid: String, at: Vector2, from: Vector2, k: float) -> void:
	var fam: String = SkillTreeData.FAMILY_MOBILITY
	var hue: Color = FAMILY_COLORS.get(fam, Color.WHITE)
	var b: Button = UiKit.hotspot()
	b.size = Vector2(maxf(maxf(116.0 * k, 104.0), _span(_bud_name(bid), 1) + 8.0), 26.0 * k + 52.0 * k)
	b.position = Vector2(at.x - b.size.x * 0.5, at.y - 29.0 * k)
	b.set_meta("sid", bid)
	_page.add_child(b)
	_wires.buds.append({"sid": bid, "from": from, "to": at, "hue": hue, "box": Rect2(b.position, b.size)})
	var n := Knob.new()
	n.state = "own"
	n.hue = hue
	n.size = Vector2(44.0, 44.0) * k
	n.position = at - b.position - n.size * 0.5
	b.add_child(n)
	n.add_child(_icon(bid, fam, n.size.x, true))
	var l: Label = UiKit.label(_bud_name(bid), UiKit.NOTE, UiKit.TEXT, 1)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(l)
	l.position = Vector2(0.0, 53.0 * k)
	l.size = Vector2(b.size.x, 18.0)
	_hook(b, bid)

func _hook(b: Button, sid: String) -> void:
	b.focus_entered.connect(_show_line_desc.bind(sid))
	b.mouse_entered.connect(_show_line_desc.bind(sid))
	b.pressed.connect(_show_line_desc.bind(sid))
	UiKit.hover_focus(b)
	_limbs.append(b)

# 가지 여덟은 좌우로 돌고, 아래로 내려가면 기본 마디 둘로 간다.
func _wire_focus() -> void:
	var up: Array = _limbs.slice(0, _limbs.size() - 2)
	var down: Array = _limbs.slice(_limbs.size() - 2)
	UiKit.ring_focus(up, false)
	UiKit.ring_focus(down, false)
	for i in up.size():
		var b: Button = up[i]
		b.focus_neighbor_bottom = b.get_path_to(down[0 if i < up.size() / 2 else 1])
		b.focus_neighbor_top = NodePath(".")
	for i in 2:
		var d: Button = down[i]
		d.focus_neighbor_top = d.get_path_to(up[3 + i])
		d.focus_neighbor_bottom = NodePath(".")

# ── 오른쪽 판 ─────────────────────────────────────────────

func _fresh_panel() -> void:
	if _detail != null and is_instance_valid(_detail):
		if _detail.get_parent() == _panel:
			_panel.remove_child(_detail)
		_detail.queue_free()
	_detail = UiKit.column(UiKit.S4 if _panel.custom_minimum_size.x > 300.0 else UiKit.S2)
	_panel.add_child(_detail)

func _say(body: String, col: Color) -> Label:
	var wide: bool = _panel.custom_minimum_size.x > 300.0
	var fs: int = UiKit.read_size(not wide)
	var w: float = _panel.custom_minimum_size.x - _pad.x * 2.0
	var l: Label = UiKit.para(UiKit.break_sentence(UiKit.break_paren(UiKit.plain(body), fs, w), fs, w), fs, col, w)
	l.add_theme_constant_override("line_spacing", 4)
	return l

func _show_line_desc(sid: String) -> void:
	if _wires == null or _panel == null or _picked == sid:
		return
	_picked = sid
	_wires.lit = sid
	for b in _limbs:
		var on: bool = str((b as Button).get_meta("sid")) == sid
		for c in (b as Button).get_children():
			if c is Knob:
				(c as Knob).lit = on
	_fresh_panel()
	var wide: bool = _panel.custom_minimum_size.x > 300.0
	var fs: int = UiKit.read_size(not wide)
	var base: Dictionary = SkillTreeData.BASELINE.get(sid, {})
	var fam: String = str(base.get("family", "")) if not base.is_empty() else str(SkillTreeData.find_line(sid).get("family", ""))
	var hue: Color = FAMILY_COLORS.get(fam, UiKit.TEXT)
	var owned: int = GameState.get_skill_tier(sid)
	var name1: String = str(base.get("name", sid)) if not base.is_empty() else str(SkillTreeData.find_tier(sid, 1).get("name", sid))
	var top: HBoxContainer = UiKit.row(UiKit.S3)
	_detail.add_child(top)
	top.add_child(UiKit.label(name1 if not base.is_empty() else Loc.t("%s 계열") % Loc.t(name1), UiKit.SAID if wide else UiKit.BODY, hue, UiKit.SAY))
	var note: Label = UiKit.label("기본 스킬" if not base.is_empty() else Loc.t("(%d / 3단계)") % owned, fs, UiKit.SOFT)
	note.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(note)
	UiKit.fit(top, _panel.custom_minimum_size.x - _pad.x * 2.0)
	_detail.add_child(UiKit.divider())
	if not base.is_empty():
		_step("own", hue, "", "", str(base.get("desc", "")), bool(base.get("active", false)), fs)
	else:
		var act: int = GameState.act_for_stage(GameState.current_stage)
		for t in range(1, SkillTreeData.TIER_MAX + 1):
			var td: Dictionary = SkillTreeData.find_tier(sid, t)
			var shut: bool = t > owned and not SkillTreeData.is_open(t, act)
			var state: String = "own" if t <= owned else ("next" if t == owned + 1 and not shut else "lock")
			var lock: String = opens(t) if shut else "(잠김)"
			_step(state, hue, "T%d  %s" % [t, Loc.t(str(td.get("name", "")))], {"own": "", "next": "(다음에 나올 수 있음)", "lock": lock}[state], str(td.get("desc", "")), bool(td.get("active", false)), fs)
	# 그림은 글을 다 앉히고 남은 높이로 짓는다. 글이 긴 말에서도 판이 "닫기"를 덮지 않는다.
	var tall: float = (158.0 if get_viewport().get_visible_rect().size.y > 700.0 else 118.0) if wide else 96.0
	var left: float = _foot - _panel.position.y - _pad.y * 2.0 - _stack(_detail) - _detail.get_theme_constant("separation")
	var pic: Control = SkillArt.view(sid, fam, Vector2(_panel.custom_minimum_size.x - _pad.x * 2.0, clampf(floorf(left), 56.0, tall)), maxi(1, owned))
	if pic is SkillScene:
		(pic as SkillScene).play(true)
	var shown: Control = UiKit.framed(pic)
	_detail.add_child(shown)
	_detail.move_child(shown, 0)
	_panel.reset_size()

# 세로로 쌓인 것의 높이. 줄이 감기는 글은 제 폭으로 먼저 늘려 놓고 잰다. 컨테이너가 자리를 잡기 전에도 맞다.
func _stack(n: Control) -> float:
	if n is Label:
		if (n as Label).autowrap_mode != TextServer.AUTOWRAP_OFF:
			n.size.x = n.custom_minimum_size.x
		return n.get_minimum_size().y
	if not n is VBoxContainer:
		return n.get_combined_minimum_size().y
	var tall: float = float(n.get_theme_constant("separation") * maxi(0, n.get_child_count() - 1))
	for c in n.get_children():
		tall += _stack(c as Control)
	return tall

# 잠긴 단계가 언제 열리는지 적는다. 막 4가 있다는 것은 거기 닿기 전에 알리지 않는다. 지도도 그때까지는 막 3이 끝인 것처럼 보이고
# (GameState.displayed_total_stages), 셋째 단계는 막 4에서 열리므로 이 글이 그것을 미리 알려 버렸다(2026-12-31 사용자의 지적).
static func opens(t: int) -> String:
	var act: int = int(SkillTreeData.OPEN_ACT[t - 1])
	if GameState.act_start_stage(act) >= GameState.stages_through_act3():
		return Loc.t("(나중에 열림)")
	return Loc.t("(%d막부터)") % (act + 1)

# 단계 하나. 이름까지는 상태색, 설명은 중립색으로 나눠 경계가 보이게 한다.
func _step(state: String, hue: Color, title: String, after: String, desc: String, active: bool, fs: int) -> void:
	var col: Color = {"own": hue, "next": UiKit.VEIL, "lock": UiKit.SOFT}[state]
	var pair: VBoxContainer = UiKit.column(UiKit.S1)
	_detail.add_child(pair)
	if title != "" or active:
		var r: HBoxContainer = UiKit.row(UiKit.S2)
		pair.add_child(r)
		r.add_child(UiMark.of({"own": "check", "next": "right", "lock": "lock"}[state], fs, col))
		if title != "":
			r.add_child(UiKit.label(title, fs, col, 1))
		if after != "":
			r.add_child(UiKit.label(after, UiKit.NOTE, col))
		if active:
			var tag := PanelContainer.new()
			tag.add_theme_stylebox_override("panel", UiKit.plate("normal", 7.0, 1.0, UiKit.SOFT) if not UiKit.steel() else SteelBox.of("slot", 7.0, 1.0))
			tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			tag.add_child(UiKit.label("눌러서 사용", UiKit.NOTE, UiKit.TEXT))
			r.add_child(tag)
	pair.add_child(_say(desc, UiKit.TEXT if state != "lock" else UiKit.SOFT))

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		_close()
		get_viewport().set_input_as_handled()

func _close() -> void:
	SfxPlayer.play("ui_cancel")
	if _prev_focus != null and is_instance_valid(_prev_focus):
		_prev_focus.grab_focus()
	queue_free()

# ── 마디 ──────────────────────────────────────────────────
# own 은 계열 색으로 꽉 찬 원, next 는 속이 빈 시안 테두리, lock 은 가라앉은 테두리다.
# 이동 계열은 색이 시안과 가까워서 색이 아니라 채움으로 갈라야 헷갈리지 않는다. lit 이면 고른 가지다.
class Knob:
	extends Control

	var state: String = "lock"
	var hue: Color = Color.WHITE
	var body: String = ""
	var lit: bool = false:
		set(v):
			if v != lit:
				lit = v
				queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.5 - 1.0
		var ink: Color = UiKit.SOFT
		match state:
			"own":
				draw_circle(c, r, hue.darkened(0.45), true, -1.0, true)
				draw_circle(c, r * 0.90, hue if lit else hue.darkened(0.10), true, -1.0, true)
				draw_arc(c, r * 0.80, PI * 1.12, PI * 1.72, 16, Color(1, 1, 1, 0.20), maxf(1.0, r * 0.05) + 1.25, true)
				ink = Color(0.03, 0.05, 0.08)
			"next":
				draw_circle(c, r, UiKit.INK, true, -1.0, true)
				draw_circle(c, r - 1.0, UiKit.PLATE_HI if lit else UiKit.PLATE, true, -1.0, true)
				draw_arc(c, r - 1.4, 0.0, TAU, 48, UiKit.VEIL, 3.85, true)
				ink = UiKit.TEXT
			_:
				draw_circle(c, r, UiKit.INK, true, -1.0, true)
				draw_arc(c, r - 1.0, 0.0, TAU, 48, Color(0.27, 0.33, 0.40) if not lit else Color(0.40, 0.47, 0.55), 2.75, true)
		if body != "":
			var f: Font = UiKit.font(1)
			var fs: int = UiKit.NOTE
			var tw: float = f.get_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(f, Vector2(c.x - tw * 0.5, c.y + fs * 0.36), body, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)

# ── 전선 가지 ─────────────────────────────────────────────
# 아직 열리지 않은 층의 경계. 나무 갓처럼 바깥으로 갈수록 낮아지는 점선이다.
class Floor:
	extends Control

	var from: float = 0.0
	var to: float = 0.0
	var mid: float = 0.0
	var half: float = 1.0
	var top: float = 0.0
	var drop: float = 0.0
	var hole: Vector2 = Vector2.ZERO        # 글이 놓인 자리. 여기에는 긋지 않는다

	func y_at(x: float) -> float:
		var u: float = (x - mid) / half
		return top + u * u * drop

	func _draw() -> void:
		var x: float = from
		while x < to:
			if x + 7.0 < hole.x or x > hole.y:
				draw_line(Vector2(x, y_at(x)), Vector2(x + 7.0, y_at(x + 7.0)), Color(UiKit.SOFT, 0.55), 1.5, true)
			x += 13.0

class Wires:
	extends Control

	const SHADE: Color = Color(0.010, 0.013, 0.019)
	const OFF: Color = Color(0.190, 0.228, 0.276)

	var k: float = 1.0
	var trunks: Array = []               # [{root, split, to, hue}]
	var limbs: Array = []                # [{sid, hue, from, pts, radii, seat, owned, box}]
	var buds: Array = []                 # [{sid, from, to, hue, box}]
	var lit: String = "":
		set(v):
			if v != lit:
				lit = v
				queue_redraw()

	# 두 점을 세로로 부드럽게 잇는 S 자 곡선
	static func bend(a: Vector2, b: Vector2, stiff: float = 0.55) -> PackedVector2Array:
		var pts: PackedVector2Array = PackedVector2Array()
		var h: float = (b.y - a.y) * stiff
		for i in 25:
			pts.append(a.bezier_interpolate(a + Vector2(0.0, h), b - Vector2(0.0, h), b, float(i) / 24.0))
		return pts

	func _wire(pts: PackedVector2Array, w: float, col: Color) -> void:
		draw_polyline(pts, SHADE, w + 3.5 * k + 1.25, true)
		draw_polyline(pts, col.darkened(0.30), w + 1.25, true)
		var hi: PackedVector2Array = PackedVector2Array()
		for q in pts:
			hi.append(q + Vector2(-w * 0.16, -w * 0.10))
		draw_polyline(hi, col, maxf(1.0, w * 0.46) + 1.25, true)

	func _draw() -> void:
		for e in limbs + buds:
			if str(e["sid"]) == lit:
				draw_style_box(UiKit.plate("focus") if not UiKit.steel() else SteelBox.of("slot_on"), e["box"])
		for e in buds:
			var a: Vector2 = e["from"]
			var b: Vector2 = e["to"]
			var arc: PackedVector2Array = PackedVector2Array()
			for i in 17:
				var t: float = float(i) / 16.0
				arc.append(a.lerp(b, t) + Vector2(0.0, 9.0 * k * sin(PI * t)))
			_wire(arc, 5.0 * k, (e["hue"] as Color).darkened(0.18))
		# 줄기. 계열마다 전선 셋이 나란히 바닥에서 올라와 갈림 상자로 들어간다.
		for f in [1, 0, 2]:
			var e: Dictionary = trunks[f]
			var hue: Color = e["hue"]
			var root: Vector2 = e["root"]
			for j in [-1, 1, 0]:
				var side: float = float(j) * 6.0 * k
				var pts: PackedVector2Array = PackedVector2Array([root + Vector2(side, 0.0)])
				var knee: Vector2 = Vector2(root.x + side, float(e["split"]) + absf(side) * (0.0 if f == 1 else 0.6))
				pts.append_array(bend(knee, (e["to"] as Vector2) + Vector2(side * 1.5, 0.0), 0.62))
				_wire(pts, 5.0 * k, hue.darkened(0.42 - 0.10 * (1 - absi(j))))
		for e in limbs:
			var hue2: Color = e["hue"]
			var pts2: Array = e["pts"]
			var radii: Array = e["radii"]
			var seat: Array = e["seat"]
			var owned: int = int(e["owned"])
			var on: bool = str(e["sid"]) == lit
			for t in 3:
				var end: Vector2 = Vector2((pts2[t] as Vector2).x, float(seat[t]) + 3.0 * k)
				var start: Vector2 = e["from"]
				if t > 0:
					start = (pts2[t - 1] as Vector2) - Vector2(0.0, float(radii[t - 1]) - 1.0)
				var col: Color = OFF if owned <= t else hue2
				if on and owned <= t:
					col = OFF.lightened(0.25)
				_wire(bend(start, end), (6.0 - t * 1.1) * k, col)
