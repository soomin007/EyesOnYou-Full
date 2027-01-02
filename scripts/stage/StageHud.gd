class_name StageHud
extends StageModule
# 전투 화면의 정보. 왼쪽 위에는 급한 것(체력, 경험치, 기술의 재사용 시간), 오른쪽 위에는 덜 급한 것(방 이름, 스테이지, 점수, VEIL).
# 보유 스킬 목록, 경험치 숫자, 조작 안내는 일시정지 화면(PauseHelper)이 맡는다. 조작 안내는 첫 방에서만 여기에도 띄운다.
# 밝은 방 위에서도 읽히도록 글자와 도형은 모두 어두운 바탕(UiKit.shade) 위에 얹는다. 번쩍이거나 크기가 변하는 것은 두지 않는다.
# 위 가운데 띠(strip)에는 싸움이 띄우는 것(보스 체력, 자폭까지 남은 시간, 경고, 웨이브)이 위에서부터 차례로 놓인다. 자리를 따로 잡지 않으므로 서로 겹치지 않는다.
# _build_hud 는 맵을 세울 때 한 번(Stage._ready, ??? 방은 StageHiddenArchive), _refresh_hud 는 Stage._process 가 매 프레임 부른다.
# 값은 매번 GameState 와 요원에게서 새로 읽는다. 여기에 따로 쌓아 두는 상태는 없다.

const EDGE_GAP: float = 16.0          # 화면 끝에서 판까지
const FACE: float = 68.0              # VEIL 의 얼굴이 앉은 창의 한 변
const NAME_MAX: float = 236.0         # 방의 이름을 점 글씨로 적는 한도
const CINEMA_TOP: float = 78.0        # 컷씬의 검은 띠(64px) 아래

var canvas: CanvasLayer
var strip: VBoxContainer
var _corners: Array[Control] = []        # 구석의 칸들. 화면 끝 표시가 여기를 비켜 선다(VeilFace.plates)
var hp_hearts: HeartRow = null
var xp_bar: XpBar
var level_label: Label
var risk_mark: UiMark
var map_label: Label
var score_label: Label
var trust_mark: UiMark
var face: VeilFace = null                # VEIL 의 얼굴
var slots: Dictionary = {}            # 스킬 라인 -> HudSlot
var told: Array = []                  # 칸을 세우지 않는 스킬. 폰의 단추가 대신 알려 준다(slim)

func _build_hud() -> void:
	canvas = CanvasLayer.new()
	canvas.layer = 19   # 암전(12, 17)과 비네트(18) 위. 불이 꺼져도 체력은 보인다. 자막(20)보다는 아래다
	host.add_child(canvas)
	_build_vitals()
	_build_place()
	_build_strip()
	_refresh_hud()
	host.rival_marks._maybe_rival_talk()
	_build_keys()

# 화면 모서리에 붙는 어두운 판. 안의 글이 길어지면 화면 안쪽으로만 늘어난다.
func _corner(preset: int, pad: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.shade(pad.x, pad.y))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_anchors_preset(preset)
	canvas.add_child(p)
	_corners.append(p)
	return p

func _build_vitals() -> void:
	var p := _corner(Control.PRESET_TOP_LEFT, Vector2(12.0, 9.0))
	p.name = "Vitals"
	p.position = Vector2(EDGE_GAP, EDGE_GAP)
	var v := UiKit.column(5)
	p.add_child(v)
	hp_hearts = HeartRow.new()
	hp_hearts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var life := UiKit.row(6)
	v.add_child(life)
	life.add_child(hp_hearts)
	life.add_child(HealShardPips.new())
	var grow_row := UiKit.row(8)
	v.add_child(grow_row)
	grow_row.visible = not GameState.leaving()      # 나가는 길에는 경험치도 레벨도 없다
	xp_bar = XpBar.new()
	xp_bar.custom_minimum_size = Vector2(108.0, 14.0)
	xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grow_row.add_child(xp_bar)
	level_label = UiKit.label("", UiKit.SAID, UiKit.TEXT, UiKit.SAY)
	grow_row.add_child(level_label)
	# 고리의 색은 그 동작이 게임에서 내는 색이다(탄은 노랑, 대시는 하늘색, 폭발은 주황).
	var r := UiKit.row(6)
	v.add_child(r)
	for e in [["fire_boost", Color(1.0, 0.88, 0.45)], ["dash", Color(0.55, 0.90, 1.0)], ["explosive", Color(1.0, 0.66, 0.34)],
			["barrier", Color(0.52, 0.92, 1.0)], ["shield", Color(0.58, 0.92, 0.68)]]:
		var line: String = str((e as Array)[0])
		var s := HudSlot.of(line, (e as Array)[1])
		s.calm = line == "fire_boost"
		r.add_child(s)
		slots[line] = s

func _build_place() -> void:
	var p := _corner(Control.PRESET_TOP_RIGHT, Vector2(12.0, 7.0))
	p.name = "Place"
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.offset_right = -EDGE_GAP
	p.offset_left = -EDGE_GAP
	p.offset_top = EDGE_GAP
	var h := UiKit.row(12)
	p.add_child(h)
	var v := UiKit.column(1)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	map_label = UiKit.label("", UiKit.SAID, UiKit.TEXT, UiKit.SAY)
	map_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(map_label)
	# 몇 번째 스테이지인지는 적지 않는다. 방에 들어오기 전의 지도와 일시정지 화면에 있다.
	var r := UiKit.row(12)
	r.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(r)
	risk_mark = UiMark.gauge("risk", 3, 3, 14.0, UiKit.RISK[3])      # 지도에서 본 위험 표시
	risk_mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(risk_mark)
	score_label = UiKit.label("", UiKit.SAID, UiKit.SOFT, UiKit.SAY)
	r.add_child(score_label)
	# VEIL 의 얼굴과 장치 다섯의 눈금
	var w := UiKit.column(3)
	h.add_child(w)
	face = VeilFace.small(FACE)
	w.add_child(face)
	trust_mark = UiMark.devices(10.0, UiKit.VEIL)
	trust_mark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	w.add_child(trust_mark)

func _build_strip() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 24
	host.add_child(layer)
	strip = UiKit.column(10)
	strip.name = "Strip"
	strip.set_anchors_preset(Control.PRESET_CENTER_TOP)
	strip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	strip.offset_top = EDGE_GAP
	strip.offset_bottom = EDGE_GAP
	layer.add_child(strip)

# 컷씬 동안 체력과 방 이름을 거둔다. 위 가운데의 말은 검은 띠 아래로 내린다.
# 세계가 멈춘 동안에도 불리므로 트윈은 멈춤과 상관없이 돈다.
func cinema(on: bool) -> void:
	strip.offset_top = CINEMA_TOP if on else EDGE_GAP
	strip.offset_bottom = strip.offset_top
	for c in strip.get_children():
		if c is BossBar:
			(c as BossBar).visible = not on
	for c in canvas.get_children():
		var tw: Tween = c.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(c, "modulate:a", 0.0 if on else 1.0, 0.25)

# 싸움의 정보를 모두 이만큼만 보이게 한다. 0 이면 사라진다. 자막과 터치 버튼은 그대로다.
func fade(a: float) -> void:
	for c in canvas.get_children() + strip.get_children():
		(c as CanvasItem).modulate.a = a

# 옛 VEIL 이 VEIL 의 자리로 옮겨 오는 동안(FinalClose) 화면의 표시가 하나씩 보랏빛으로 물든다. k 는 옮겨 온 정도다. VEIL 의 얼굴이 가장 늦게까지 버틴다.
const DYED: Color = Color(1.12, 0.62, 1.12)
func dye(k: float) -> void:
	var all: Array = strip.get_children() + canvas.get_children()
	for i in all.size():
		var from: float = 0.08 + 0.50 * float(i) / float(maxi(all.size() - 1, 1))
		(all[i] as CanvasItem).modulate = Color.WHITE.lerp(DYED, smoothstep(from, from + 0.18, k))
	face.turn(smoothstep(0.45, 1.0, k))

# 일시정지 화면이 떠 있는 동안 싸움의 정보를 모두 감춘다. 어두운 바탕 뒤로 비치면 글이 서로 겹쳐 보인다.
func show_all(on: bool) -> void:
	canvas.visible = on
	(strip.get_parent() as CanvasLayer).visible = on
	if host.subtitles._talk_layer != null and is_instance_valid(host.subtitles._talk_layer):
		host.subtitles._talk_layer.visible = on

# 조작 안내, 첫 방에서만. 터치 기기는 화면의 버튼이 곧 안내라 띄우지 않는다.
func _build_keys() -> void:
	if not keys_shown():
		return
	var hint := UiHint.of(GameState.controls_hint_line(), 0.5, UiKit.NOTE)
	hint.name = "KeysHint"
	hint.say_col = UiKit.TEXT
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.shade(12.0, 6.0))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.offset_bottom = -10.0
	p.offset_top = -10.0
	canvas.add_child(p)
	hint.custom_minimum_size.x = hint.natural_width()
	p.add_child(hint)
	# GameState 는 방보다 오래 산다. 방을 떠날 때 끊지 않으면 방을 지날 때마다 듣는 것이 하나씩 쌓인다.
	var follow: Callable = func(_k: String) -> void:
		if is_instance_valid(hint):
			hint.text = GameState.controls_hint_line()
			hint.custom_minimum_size.x = hint.natural_width()
	GameState.input_kind_changed.connect(follow)
	hint.tree_exiting.connect(func() -> void: GameState.input_kind_changed.disconnect(follow), CONNECT_ONE_SHOT)

func keys_shown() -> bool:
	return GameState.current_stage == 0 and GameState.current_segment == 0 and not GameState.playground_active \
		and not OrientationGuard.is_touch_device()

func _refresh_hud() -> void:
	VeilFace.plates.clear()
	for c in _corners:
		if canvas.visible and c.modulate.a > 0.1:
			VeilFace.plates.append(c.get_global_rect())
	hp_hearts.set_state(GameState.player_hp, GameState.effective_max_hp(), Difficulty.hearts())
	level_label.text = "LV %d" % GameState.player_level
	xp_bar.aim(float(GameState.player_xp) / maxf(1.0, float(GameState.xp_to_next())))
	score_label.text = "SCORE %d" % GameState.score
	risk_mark.visible = GameState.is_high_risk()
	_name_room(route_name())
	trust_mark.mark(GameState.device_marks())
	trust_mark.modulate.a = 0.0 if GameState.held.is_empty() else 1.0      # 하나도 정하지 않은 눈금은 무엇인지 알 길이 없다. 처음 맡기거나 끊는 순간에 나타난다
	_refresh_slots()
	if _weak:
		_thin_out()

# VEIL 의 신호가 멀어진 만큼 표시가 하나씩 꺼진다(CutParting). 방의 이름과 점수, 스킬, 체력, 장치의 눈금의 차례로 꺼지고, 얼굴은 끊기는 순간까지 남는다.
# 멀어진 정도(far, 0~1)만 보고 정하므로 되돌아가면 거꾸로 켜진다. lit 은 얼굴의 밝기이고, 0 이면 화면에 아무 표시도 남지 않는다.
const GOES: Array[float] = [0.14, 0.36, 0.58, 0.76]      # 차례마다 꺼지는 때. 그 앞뒤로 GOING 만큼 걸려 흐려진다
const GOING: float = 0.05
var _weak: bool = false
var _far: float = 0.0
var _lit: float = 1.0

func weaken(far: float, lit: float) -> void:
	_weak = true
	_far = far
	_lit = lit

func _thin_out() -> void:
	var left: Array = GOES.map(func(at: float) -> float: return (1.0 - smoothstep(at - GOING, at + GOING, _far)) * _lit)
	var row: Array = [map_label.get_parent(), (slots["dash"] as Control).get_parent(), hp_hearts.get_parent(), trust_mark]
	for i in row.size():
		(row[i] as CanvasItem).modulate.a = float(left[i]) * (trust_mark.modulate.a if row[i] == trust_mark else 1.0)
	_corners[0].self_modulate.a = float(left[2])      # 판은 그 위의 것이 모두 꺼질 때 함께 꺼진다
	_corners[1].self_modulate.a = float(left[0])
	face.modulate.a = _lit * lerpf(1.0, 0.62, smoothstep(0.7, 1.0, _far))

# 이름이 긴 말에서는 보통 글씨로 적는다. 점 글씨로는 화면의 귀퉁이를 너무 많이 차지한다.
func _name_room(body: String) -> void:
	if map_label.text == body and body != "":
		return
	map_label.text = body
	map_label.visible = body != ""
	var long_: bool = UiKit.text_width(Loc.t(body), UiKit.SAID, UiKit.SAY) > NAME_MAX
	UiKit.style(map_label, UiKit.BODY if long_ else UiKit.SAID, UiKit.TEXT, 1 if long_ else UiKit.SAY)

# 지금 방의 이름. 튜토리얼이나 연습장처럼 경로가 없으면 빈 글이다. 매 프레임 불리므로 방이 바뀔 때만 목록에서 찾는다.
static var _named: PackedStringArray = PackedStringArray(["", ""])   # 마지막으로 찾은 경로와 그 이름

static func route_name() -> String:
	# 승강장에서 열차가 떠나면 스테이지는 지나온 장소의 것으로 셈하지만, 화면이 어두워질 때까지 보이는 곳은 승강장이다.
	var rid: String = GameState.DOCK if GameState.dock_from != "" else GameState.current_route_id
	if _named[0] != rid:
		_named = PackedStringArray([rid, RouteData.place_name(rid)])
	return _named[1]

# 난이도가 더 주는 칸(신입 요원)은 줄의 끝에 있어서 맨 먼저 깎인다. 그것이 처음 꺼지는 순간에 무엇인지 말한다. 요원이 하트를 보고 있을 때다.
func tell_gift() -> void:
	if Difficulty.hearts() > 0 and GameState.player_hp == GameState.effective_max_hp() - 1 and not NightRules.on:
		host.subtitles.tell("하늘색 하트 두 칸은 제가 드린 거예요. 빨간 하트보다 먼저 깎입니다.", 3.6, null, {"topic": "gift_heart", "wait": 6.0})

# 폰에서 화면 위의 두 칸을 줄인다. 중요한 것이 그 뒤에 놓이는 방에서 부른다. 체력과 VEIL 의 얼굴은 남고, 단추가 이미 알려 주는 스킬과
# 경험치와 방의 이름은 거둔다. 방의 이름과 번호는 일시정지 화면에도 있다.
func slim() -> void:
	told = ["fire_boost", "dash", "explosive"]
	_refresh_slots()
	(map_label.get_parent() as Control).visible = false
	(xp_bar.get_parent() as Control).visible = false
	((slots["fire_boost"] as Control).get_parent() as Control).visible = slots.values().any(func(s: HudSlot) -> bool: return s.visible)

func _refresh_slots() -> void:
	for line in slots:
		(slots[line] as HudSlot).visible = not line in told and (str(line) == "fire_boost" or GameState.has_skill(str(line)))
	var p: Player = host.player as Player
	if p == null or not is_instance_valid(p):
		return
	# 티어에 따라 전체 시간이 달라지므로 요원에게 묻는다.
	(slots["fire_boost"] as HudSlot).cooldown(p.attack_cd, p.get_attack_cd_max())
	(slots["dash"] as HudSlot).cooldown(p.dash_cd, p.get_dash_cd_max())
	var bomb: HudSlot = slots["explosive"]
	bomb.cooldown(p.skill_cd, p.get_skill_cd_max())
	bomb.hold(p.skill_charges, p.skill_max_charges)
	var wall: HudSlot = slots["barrier"]
	if wall.visible:
		var full: float = Player.BARRIER_CHARGE_T2 if GameState.get_skill_tier("barrier") >= 2 else Player.BARRIER_CHARGE_T1
		wall.cooldown(0.0 if p.barrier_ready else full - p.barrier_charge_t, full, true)
	var rev: HudSlot = slots["shield"]
	if rev.visible:
		rev.cooldown(p.shield_recharge_t if p.shield_spent else 0.0, Player.SHIELD_RECHARGE_TIME, true)
