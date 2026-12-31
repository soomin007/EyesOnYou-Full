class_name LevelUpOverlay
extends RefCounted

# 레벨업 시 호출. 스킬 3장 중 1장 선택 → on_picked.call(picked_id) 실행 후 오버레이 자동 정리.
# Stage / Tutorial 양쪽에서 동일하게 사용.

# 만렙(모든 라인 T3) 오버플로 보상 카드의 특수 id, _finish가 add_skill 대신 grant_overflow_reward.
const OVERFLOW_PICK_ID: String = "__overflow"

static func show(host: Node, advice: Variant, on_picked: Callable, forced_picks: Array = []) -> CanvasLayer:
	# advice: Dictionary {"line": String, "family": String} 권장.
	# 호환성: String을 받으면 line만 있는 dict로 처리 (튜토리얼 등 family 없음).
	# forced_picks: 비어있지 않으면 roll_choices 대신 이 카드 배열 사용 (튜토리얼 강제 픽).
	var advice_line: String = ""
	var advice_family: String = ""
	var advice_skill_id: String = ""
	if advice is Dictionary:
		advice_line = str((advice as Dictionary).get("line", ""))
		advice_family = str((advice as Dictionary).get("family", ""))
		advice_skill_id = str((advice as Dictionary).get("skill_id", ""))
	elif advice is String:
		advice_line = advice as String
	# 픽 산출을 UI보다 먼저, 만렙(모든 라인 T3)이면 스킬 카드가 0장이라 조용히 닫혔고, 레벨업이
	# 무보상으로 보였다(사용자 보고 2026-08-10). 오버플로 보상 카드 1장으로 대체한다.
	var overflow_mode: bool = false
	var picks: Array
	if forced_picks.size() > 0:
		picks = forced_picks
	else:
		picks = SkillSystem.roll_choices(GameState.skills, 3, GameState.current_route_id)
		if picks.size() == 0:
			overflow_mode = true
			# 카드 종류는 GameState.grant_overflow_reward 우선순위와 동일하게 산출: 최대 체력 →
			# 응급 처치(회복 여지) → 점수 폴백(가득일 때만, 점수가 빈 보상으로 읽힌 피드백 2026-08-11).
			if GameState.has_overflow_hp_room():
				picks = [{"id": OVERFLOW_PICK_ID, "name": "예비 체력", "family": "", "tier": 0,
					"desc": "스킬을 모두 익혔습니다. 대신 체력 칸이 하나 늘어납니다."}]
			elif GameState.player_hp < GameState.effective_max_hp():
				picks = [{"id": OVERFLOW_PICK_ID, "name": "응급 처치", "family": "", "tier": 0,
					"desc": Loc.t("스킬을 모두 익혔습니다. 대신 체력을 %d칸 회복합니다.") % GameState.OVERFLOW_HEAL_AMOUNT}]
			else:
				picks = [{"id": OVERFLOW_PICK_ID, "name": "추가 점수", "family": "", "tier": 0,
					"desc": Loc.t("스킬을 모두 익혔습니다. 대신 점수를 %d점 받습니다.") % GameState.worth(GameState.OVERFLOW_SCORE_BONUS)}]
	if overflow_mode:
		# 만렙 상태에선 추천 멘트가 가리킬 스킬 카드가 없다, 혼란 방지로 멘트/추천 생략.
		advice_line = ""
		advice_family = ""
		advice_skill_id = ""
	SfxPlayer.play("levelup")
	var layer := CanvasLayer.new()
	# 46 = 가짜 클리어(44)보다 위. 40이었을 땐 14-1 가짜 클리어 검은 막 아래 숨어
	# "pause만 걸리고 카드는 안 보이는" 정지 화면이 됐다(2026-08-14).
	layer.layer = 46
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	# 안전판: 고르지 않은 채 사라지면(scene 전환, host free 등) 멈춘 세계를 풀어 준다. host(Stage)가 켠 멈춤이 다음 씬까지 따라가지 않게 한다.
	# 고른 다음에는 부른 쪽이 정한다. 여기서도 풀면, 사망 화면이 멈춰 둔 세계가 카드 한 장을 고르는 사이에 다시 움직인다.
	layer.tree_exited.connect(func() -> void:
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null and not layer.has_meta("picked"):
			tree.paused = false
	)

	_hide_hud(host, layer)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(root)
	host.add_child(layer)
	if picks.size() == 0:
		# 안전판. forced_picks가 비는 등 예외 경로(일반 만렙은 위에서 오버플로 카드로 대체됨).
		_finish(layer, "", on_picked)
		return layer
	# 폰은 전투 중과 메뉴의 배율이 달라 폭도 달라진다. 카드 폭은 그때그때 화면 폭에서 정한다.
	var view: Vector2 = root.get_viewport_rect().size
	var tight: bool = view.y < 600.0
	var pad: float = 64.0 if view.x > 1200.0 else 30.0
	var gap: float = 24.0 if view.x > 1200.0 else 14.0
	var card_w: float = minf(368.0, floorf((view.x - pad * 2.0 - gap * 2.0) / 3.0))

	var band: PanelContainer = _band(root, tight, pad)
	var v: VBoxContainer = band.get_child(0)

	var head: HBoxContainer = UiKit.row(UiKit.S4)
	v.add_child(head)
	head.add_child(UiKit.label("LEVEL UP", UiKit.SIGN if not tight else UiKit.SAID, UiKit.TEXT, UiKit.SAY))
	var sub: Label = UiKit.label("보상을 받으세요" if overflow_mode else "스킬을 고르세요", UiKit.SAID if not tight else UiKit.BODY, UiKit.SOFT, UiKit.SAY)
	sub.size_flags_vertical = Control.SIZE_SHRINK_END
	sub.custom_minimum_size.y = 37.0 if not tight else 25.0
	head.add_child(sub)
	var push: Control = UiKit.gap(0.0)
	push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(push)
	var tone: Color = GameState.veil_tone_color()
	if not GameState.held.is_empty():
		head.add_child(UiKit.label("맡긴 장치", UiKit.read_size(tight), UiKit.VEIL, 1))
		head.add_child(UiMark.devices(16.0 if not tight else 13.0, UiKit.VEIL))

	if advice_line != "":
		# 신뢰도는 글자 색(veil_tone_color)으로 표현한다. 실력 lead-in을 위협 문장 앞에 붙이면
		# "필요하면, 저격수가 노려요"처럼 어색해 폐지했다(플레이테스트 피드백).
		var say: HBoxContainer = UiKit.row(UiKit.S3)
		var face: float = 64.0 if not tight else 44.0
		say.add_child(UiKit.face("veil", face))
		var fs: int = UiKit.SAID if not tight else UiKit.BODY
		say.add_child(UiKit.label("VEIL", fs, tone, UiKit.SAY))
		# 말이 긴 언어에서는 두 줄로 접힌다. 얼굴의 높이가 두 줄과 비슷해서 판의 크기는 그대로다.
		var room: float = view.x - pad * 2.0 - 30.0 - face - float(UiKit.S3) * 2.0 - UiKit.text_width("VEIL", fs, UiKit.SAY)
		var line: String = UiKit.by_sentence(UiKit.plain(advice_line), fs, room, UiKit.SAY)
		var words: Label = UiKit.label(TextUtil.keep_all(line), fs, tone.lerp(UiKit.TEXT, 0.35), UiKit.SAY)
		words.add_theme_constant_override("line_spacing", 4)
		say.add_child(words)
		if UiKit.steel():
			# VEIL 의 말은 조작반에 적힌 글이 아니라 요원의 바이저에 뜬 말이다.
			var pane: VisorPane = VisorPane.small(tone, 14.0, 2.0)
			pane.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			say.add_child(UiKit.gap(0.0, 10.0))
			pane.body.add_child(say)
			v.add_child(pane)
		else:
			v.add_child(say)

	var hb: HBoxContainer = UiKit.row(int(gap))
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(hb)

	# VEIL 추천. 멘트가 가리키는 family를 그대로 따라 표시한다. 멘트와 별이 어긋나지
	# 않게 단일 source(advice.family)로 통일. family가 없으면(generic 멘트) 추천 없음.
	for q in picks:
		var skill: Dictionary = q
		var sid: String = str(skill.get("id", ""))
		var family: String = str(skill.get("family", ""))
		# 상성 추천(skill_id 지정)이면 그 스킬만, family 폴백이면 해당 계열 전체에 별을 단다.
		var starred: bool = sid == advice_skill_id if advice_skill_id != "" else family != "" and family == advice_family
		var b: Button = _card(skill, starred, tight, card_w, picks.size() == 1)
		b.pressed.connect(func() -> void: _finish(layer, sid, on_picked))
		b.focus_entered.connect(SfxPlayer.play.bind("ui_focus", 0.0))
		UiKit.hover_focus(b, GameState.INPUT_LOCKOUT_DURATION)
		hb.add_child(b)
	UiKit.ring_focus(hb.get_children(), false)

	# 전체 스킬 트리 보기. 픽 3장만으론 안 보이는 라인 점증(T2, T3)을 확인하고 결정한다.
	# 자체 완결 오버레이를 layer 위에 얹고 스스로 닫힘. paused 유지.
	var tree_btn: Button = UiKit.button("스킬 트리 보기", UiKit.NORMAL, UiKit.read_size(tight))
	tree_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tree_btn.pressed.connect(func() -> void: SkillTreeOverlay.open(layer))
	v.add_child(tree_btn)
	for c in hb.get_children():
		(c as Control).focus_neighbor_bottom = (c as Control).get_path_to(tree_btn)
	tree_btn.focus_neighbor_top = tree_btn.get_path_to(hb.get_child(0))
	UiKit.enter(band)
	UiKit.hold_clicks(root, GameState.INPUT_LOCKOUT_DURATION)

	# 카드 버튼은 ui_confirm + skill_pick 중복 방지를 위해 wire_sfx=false.
	# focus_entered만 별도로 ui_focus에 연결됨 (위 loop 안).
	GameState.arm_focus_with_delay(layer, hb.get_child(0) as Button, GameState.INPUT_LOCKOUT_DURATION, false)
	return layer

# 멈춘 전투는 위아래로 비쳐 보이고, 가운데를 가로지르는 띠 위에서 고른다. 띠의 첫 자식이 카드를 늘어놓을 세로줄이다.
# 어두운 방 시험판(Trial)도 이 띠에서 고른다.
static func _band(root: Control, tight: bool, pad: float) -> PanelContainer:
	var dim := ColorRect.new()
	dim.color = Color(UiKit.INK.r, UiKit.INK.g, UiKit.INK.b, 0.66)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var band := PanelContainer.new()
	# 폰에서는 띠가 화면을 거의 채운다. 위아래로 남는 가는 틈에 잘린 HUD 가 비치지 않게 끝까지 덮는다.
	var fill: bool = tight or OrientationGuard.is_touch_device()
	band.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE if not fill else Control.PRESET_FULL_RECT)
	band.grow_vertical = Control.GROW_DIRECTION_BOTH
	if UiKit.steel():
		# 조작반의 판. PC 에서는 네 귀퉁이의 볼트까지 보이게 양옆을 띄운다.
		var side: float = 0.0 if fill else pad - 36.0
		band.offset_left = side
		band.offset_right = -side
		band.add_theme_stylebox_override("panel", UiKit.console(pad - side, 30.0 if not tight else 18.0))
	else:
		var ground: StyleBoxFlat = UiKit.plate("normal", pad, 26.0 if not tight else 14.0)
		ground.bg_color = Color(UiKit.INK.r, UiKit.INK.g, UiKit.INK.b, 0.96)
		ground.set_corner_radius_all(0)
		ground.border_width_left = 0
		ground.border_width_right = 0
		if fill:
			ground.border_width_top = 0
			ground.border_width_bottom = 0
		band.add_theme_stylebox_override("panel", ground)
	root.add_child(band)
	var v: VBoxContainer = UiKit.column(UiKit.S5 - 4 if not tight else UiKit.S3)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	band.add_child(v)
	return band

# 고르는 동안 HUD 와 자막을 감춘다. 띠의 가장자리에 반쯤 잘린 글이 비치지 않게 하려는 것이다.
# 닫히면 감춘 것만 되돌린다. 원래 꺼져 있던 층은 건드리지 않는다.
static func _hide_hud(host: Node, layer: CanvasLayer) -> void:
	var hid: Array = []
	for n in host.find_children("*", "CanvasLayer", true, false):
		var c: CanvasLayer = n as CanvasLayer
		if c.visible and c.layer >= 18 and c.layer <= 24:
			c.visible = false
			hid.append(c)
	layer.tree_exited.connect(func() -> void:
		for c in hid:
			if is_instance_valid(c):
				(c as CanvasLayer).visible = true)

# 스킬 한 장. 위는 그 스킬이 하는 일을 그린 장면, 아래는 이름과 계열, 단계, 설명이다.
static func _card(skill: Dictionary, starred: bool, tight: bool, w: float, alone: bool) -> Button:
	var sid: String = str(skill.get("id", ""))
	var family: String = str(skill.get("family", ""))
	var tier: int = int(skill.get("tier", 1))
	var overflow: bool = sid == OVERFLOW_PICK_ID
	var hue: Color = SkillTreeData.FAMILY_COLORS.get(family, UiKit.TEXT)
	var rim: float = UiKit.KEY_RIM + 2.0 if UiKit.steel() else 2.0
	# 등이 켜진 뚜껑은 예전 판보다 밝다. 그 위에서도 대비 4.5:1 을 지키게 작은 글을 조금 밝힌다.
	var lift: float = 0.30 if UiKit.steel() else 0.0
	var pic: Vector2 = Vector2(w - rim * 2.0, 158.0 if not tight else 94.0)
	var b: Button = UiKit.card()
	b.custom_minimum_size = Vector2(w, 306.0 if not tight else 216.0)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if alone else Control.SIZE_EXPAND_FILL
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	var key: String = str(skill.get("art", sid))
	if overflow:
		key = "hp" if str(skill.get("name", "")) != "추가 점수" else ""
	var art: Control = _portrait(pic) if key == "veil" else SkillArt.view(key, family if not overflow else SkillTreeData.FAMILY_SURVIVAL, pic, tier)
	if art is SkillScene:
		# 고른 카드의 장면만 움직인다. 나머지는 멈춰 있어 글을 읽는 눈을 끌지 않는다.
		b.focus_entered.connect((art as SkillScene).play.bind(true))
		b.focus_exited.connect((art as SkillScene).play.bind(false))
	art.position = Vector2(rim, rim)
	art.size = pic
	b.add_child(art)
	if UiKit.steel():
		b.add_child(UiKit.key_window(art))
	var pad: float = 20.0 if not tight else 14.0
	var v: VBoxContainer = UiKit.column(UiKit.S2 if not tight else 5)
	v.position = Vector2(pad, pic.y + rim - 2.0 + (16.0 if not tight else 10.0))
	v.size = Vector2(w - pad * 2.0, 0.0)
	b.add_child(v)
	var top: HBoxContainer = UiKit.row(UiKit.S3)
	v.add_child(top)
	top.add_child(UiKit.label(str(skill.get("name", "")), UiKit.SAID if not tight else UiKit.BODY, UiKit.TEXT, UiKit.SAY))
	if family != "":
		var fam: Label = UiKit.label(family, UiKit.read_size(tight), hue.lerp(UiKit.TEXT, lift * 1.3), 1)
		fam.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
		fam.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(fam)
	# 단계 눈금. 새 스킬이 아니라 레벨업임을 한눈에 보인다. 채운 칸은 이번에 도달할 단계, 빈 칸은 남은 상위 단계다.
	# 그림을 따로 정해 준 카드(NightSkills)에는 단계가 없다.
	if not overflow and not skill.has("art"):
		var steps: int = (SkillTreeData.find_line(sid).get("tiers", []) as Array).size()
		var mid: HBoxContainer = UiKit.row(7)
		mid.custom_minimum_size.y = 24.0 if not tight else 19.0
		mid.add_child(UiMark.gauge("seg", tier, maxi(steps, tier), 9.0 if not tight else 7.0, hue))
		if starred:
			var star: UiMark = UiMark.of("star", 18.0 if not tight else 15.0, UiKit.VEIL)
			star.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
			mid.add_child(star)
			mid.add_child(UiKit.label("VEIL 추천", UiKit.SAID if not tight else UiKit.BODY, UiKit.VEIL, UiKit.SAY))
		v.add_child(mid)
	var fs: int = UiKit.read_size(tight)
	var room: float = w - pad * 2.0
	var desc: Label = UiKit.para(UiKit.break_sentence(UiKit.break_paren(UiKit.plain(str(skill.get("desc", ""))), fs, room), fs, room), fs, UiKit.SOFT.lerp(UiKit.TEXT, lift), room)
	desc.add_theme_constant_override("line_spacing", 3)
	v.add_child(desc)
	# 설명이 길면 카드가 아래로 늘어난다. 나란한 세 장은 줄이 높이를 맞춰 준다.
	UiKit.hug(b, v, v.position.y + pad, b.custom_minimum_size.y)
	return b

# VEIL 이 맡아 하는 스킬의 그림 자리. 불 꺼진 벽 앞에 VEIL 이 떠 있다.
static func _portrait(pic: Vector2) -> Control:
	var c := ColorRect.new()
	c.color = UiKit.INK
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.clip_contents = true
	var s: float = pic.y * 0.86
	var f: Control = UiKit.face("veil", s, "calm")
	f.position = Vector2((pic.x - s) * 0.5, pic.y * 0.08)
	f.size = Vector2(s, s)
	c.add_child(f)
	return c

static func _finish(layer: CanvasLayer, picked_id: String, on_picked: Callable) -> void:
	if not is_instance_valid(layer) or layer.is_queued_for_deletion():
		return   # 화면이 멈칫한 사이에 두 번 눌려도 한 장만 받는다
	if picked_id == OVERFLOW_PICK_ID:
		# 만렙 오버플로 보상, 스킬 대신 예비 체력(최대 HP +1) → 응급 처치(회복) → 점수 폴백.
		SfxPlayer.play("skill_pick")
		GameState.grant_overflow_reward()
	elif picked_id != "":
		SfxPlayer.play("skill_pick")
		GameState.add_skill(picked_id)
	layer.queue_free()
	if on_picked.is_valid():
		layer.set_meta("picked", true)
		on_picked.call(picked_id)
