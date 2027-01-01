class_name PausePage
extends Control

# 일시정지 화면의 알맹이. 왼쪽에는 할 일이 세로로 서고, 오른쪽 판에는 지금까지의 상태가 적힌다.
# 전투 화면에서 뺀 것(스킬 이름과 단계, 경험치 숫자, 조작 안내)을 여기서 본다.
# 뒤의 게임은 멈춘 채 어둡게 비친다. 흐리게 하지 않는다.

const HOLD: float = 0.2            # 멈추자마자 눌리는 사고를 막는 시간

var acts: Array = []               # [{text, cb}]. level 이 참인 줄에는 지금 난이도를 함께 적는다
var scene_kind: String = ""        # stage, map, tutorial, trial. 무엇을 적을지 정한다
var layer: CanvasLayer = null
var _page: Control = null
var _buttons: Array = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	# 경로 지도 위에서는 글과 판이 많아 더 어둡게 덮는다. 뒤의 제목이 "일시정지"와 겹쳐 읽히지 않는다.
	dim.color = Color(UiKit.INK.r, UiKit.INK.g, UiKit.INK.b, 0.84 if scene_kind != "map" else 0.93)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_layout()
	UiKit.enter(_page, 0.0, 0.0, 0.14)
	get_viewport().size_changed.connect(_layout)

# 연 키로 닫는다. 전투와 훈련장은 멈춘 동안 입력을 받지 못하므로 여기서 받는다. 설정이나 스킬 트리가 위에 떠 있으면 그쪽이 받는다.
func _unhandled_input(event: InputEvent) -> void:
	if (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")) and layer.get_child_count() == 1:
		get_viewport().set_input_as_handled()
		((acts[0] as Dictionary)["cb"] as Callable).call()

func _layout() -> void:
	if not is_inside_tree():
		return
	var view: Vector2 = get_viewport_rect().size
	if view.x < 8.0:
		return
	# 창 크기가 바뀌어 다시 그릴 때는 고르던 자리를 잇는다. 설정이나 스킬 트리가 위에 떠 있으면 초점을 뺏지 않는다.
	var at: int = 0 if _buttons.is_empty() else -1
	for k in _buttons.size():
		if is_instance_valid(_buttons[k]) and (_buttons[k] as Button).has_focus():
			at = k
	if _page != null:
		remove_child(_page)
		_page.queue_free()
	_page = Control.new()
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	var tight: bool = view.y < 600.0
	var m: float = 72.0 if not tight else 28.0
	var top: float = 84.0 if not tight else 24.0
	_menu(Vector2(m, top), tight)
	if scene_kind not in ["tutorial", "trial"]:
		var pw: float = minf(540.0, view.x - m * 2.0 - 340.0)
		var p: PanelContainer = _status(pw, tight)
		p.position = Vector2(view.x - m - pw, top)
		_page.add_child(p)
	if not OrientationGuard.is_touch_device() and scene_kind != "map":
		var hint: UiHint = UiHint.of(_keys(), 0.0, UiKit.NOTE)
		hint.size.x = view.x - m * 2.0
		_page.add_child(hint)
		hint.position = Vector2(m, view.y - 32.0 - hint.custom_minimum_size.y)
		# 멈춘 채 패드를 꽂거나 뽑아도 안내가 따라 바뀐다.
		var follow: Callable = func(_k: String) -> void:
			if is_instance_valid(hint):
				hint.text = _keys()
		GameState.input_kind_changed.connect(follow)
		hint.tree_exiting.connect(func() -> void: GameState.input_kind_changed.disconnect(follow), CONNECT_ONE_SHOT)
	if at >= 0:
		GameState.arm_focus_with_delay(layer, _buttons[at] as Button, HOLD)

# 난이도를 바꾼 다음. 초점은 바꾸는 창이 열리기 전에 있던 줄에 그대로 둔다.
func renew() -> void:
	_layout()

# 어두운 방에서는 스킬 단추가 손전등이다. 폭발물을 익힌 요원은 길게 눌러 던진다(Player._night_button).
func _keys() -> String:
	var line: String = GameState.controls_hint_line()
	if not NightRules.on:
		return line
	return line.replace(Loc.t("스킬"), Loc.t("손전등" if GameState.get_skill_tier("explosive") == 0 else "손전등, 길게 누르면 폭발물"))

func _menu(at: Vector2, tight: bool) -> void:
	_buttons.clear()
	var v: VBoxContainer = UiKit.column(UiKit.S1 if not OrientationGuard.is_touch_device() else UiKit.S2)
	v.position = at
	_page.add_child(v)
	var title: Label = UiKit.label("일시정지", UiKit.DISPLAY if not tight else UiKit.HEAD, UiKit.TEXT, 2)
	v.add_child(title)
	v.add_child(UiKit.gap(UiKit.S5 if not tight else UiKit.S2))
	for a in acts:
		var says: String = str((a as Dictionary)["text"])
		if (a as Dictionary).has("level"):
			says = "%s: %s" % [Loc.t(says), Loc.t(Difficulty.NAMES[GameState.level])]
			if Difficulty.one_life():
				v.add_child(_locked(says))
				continue
		var b: Button = UiKit.button(says, UiKit.NORMAL if OrientationGuard.is_touch_device() else UiKit.QUIET, UiKit.BODY, 280.0)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.process_mode = Node.PROCESS_MODE_ALWAYS
		b.pressed.connect((a as Dictionary)["cb"] as Callable)
		UiKit.hover_focus(b, HOLD)
		v.add_child(b)
		_buttons.append(b)
	UiKit.ring_focus(_buttons)

# 전설 요원으로 하는 판의 난이도 줄. 바꿀 수 없으므로 자물쇠를 붙여 적어 두기만 하고, 고르는 자리에서는 건너뛴다.
func _locked(says: String) -> Control:
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", UiKit.S4)
	pad.custom_minimum_size.y = UiKit.touch()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r: HBoxContainer = UiKit.row(UiKit.S2)
	pad.add_child(r)
	var what: Label = UiKit.label(says, UiKit.BODY, UiKit.SOFT, 1)
	what.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(what)
	var lock: UiMark = UiMark.of("lock", 16.0, UiKit.SOFT)
	lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(lock)
	return pad

func _status(pw: float, tight: bool) -> PanelContainer:
	var pad: Vector2 = UiKit.inset(24.0, 20.0) if not tight else UiKit.inset(14.0, 12.0)
	var p: PanelContainer = UiKit.panel(pad.x, pad.y)
	p.custom_minimum_size.x = pw
	var v: VBoxContainer = UiKit.column(UiKit.S4 if not tight else UiKit.S2)
	p.add_child(v)
	var room: String = RouteData.place_name(GameState.current_route_id)
	if scene_kind == "stage" and room != "":
		var where: VBoxContainer = UiKit.column(UiKit.S1)
		v.add_child(where)
		where.add_child(UiKit.label(room, UiKit.HEAD, UiKit.TEXT, 1))
		var r: HBoxContainer = UiKit.row(UiKit.S4)
		where.add_child(r)
		r.add_child(UiKit.label("STAGE %d/%d" % [GameState.current_stage + 1, GameState.displayed_total_stages()], UiKit.NOTE, UiKit.SOFT))
		if GameState.is_high_risk():
			r.add_child(UiKit.label("고위험", UiKit.NOTE, UiKit.on_steel(UiKit.RISK[3], 0.18), 1))
		r.add_child(UiKit.label("SCORE %d" % GameState.score, UiKit.NOTE, UiKit.SOFT))
		v.add_child(UiKit.divider())
	# 성장
	var grow: HBoxContainer = UiKit.row(UiKit.S3)
	v.add_child(grow)
	grow.add_child(UiKit.label("LV %d" % GameState.player_level, UiKit.BODY, UiKit.TEXT, 1))
	var bar := XpBar.new()
	bar.custom_minimum_size = Vector2(80.0, 14.0)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.to = clampf(float(GameState.player_xp) / maxf(1.0, float(GameState.xp_to_next())), 0.0, 1.0)
	bar.now = bar.to
	bar.set_process(false)
	grow.add_child(bar)
	grow.add_child(UiKit.label("XP %d/%d" % [GameState.player_xp, GameState.xp_to_next()], UiKit.NOTE, UiKit.SOFT))
	if not GameState.held.is_empty():
		var kept: HBoxContainer = UiKit.row(UiKit.S3)
		v.add_child(kept)
		kept.add_child(UiKit.label("맡긴 장치", UiKit.BODY, UiKit.VEIL, 1))
		kept.add_child(UiMark.devices(15.0, UiKit.VEIL))
	# 가진 스킬
	var own: Array = []
	for l in SkillTreeData.LINES:
		if GameState.has_skill(str((l as Dictionary).get("id", ""))):
			own.append(l)
	if own.is_empty():
		return p
	v.add_child(UiKit.divider())
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", UiKit.S4)
	g.add_theme_constant_override("v_separation", UiKit.S3 if not tight else UiKit.S1)
	v.add_child(g)
	for l in own:
		g.add_child(_skill(l as Dictionary, (pw - pad.x * 2.0 - UiKit.S4) * 0.5, tight))
	return p

func _skill(line: Dictionary, w: float, tight: bool) -> Control:
	var sid: String = str(line.get("id", ""))
	var fam: String = str(line.get("family", ""))
	var tier: int = GameState.get_skill_tier(sid)
	var r: HBoxContainer = UiKit.row(UiKit.S2)
	r.custom_minimum_size.x = w
	var s: float = 40.0 if not tight else 28.0
	var ic := SkillIcon.new()
	ic.skill_id = sid
	ic.family = fam
	ic.custom_minimum_size = Vector2(s, s)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(ic)
	var v: VBoxContainer = UiKit.column(3)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(v)
	var name_l: Label = UiKit.para(str(SkillTreeData.find_tier(sid, tier).get("name", sid)), UiKit.read_size(tight), UiKit.TEXT)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(name_l)
	v.add_child(UiMark.gauge("tier", tier, SkillTreeData.TIER_MAX, 8.0, SkillTreeData.FAMILY_COLORS.get(fam, UiKit.TEXT)))
	return r
