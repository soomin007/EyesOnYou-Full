extends Control

# 맵 선택. 이번에 갈 수 있는 방의 진짜 모습을 가운데에 나란히 걸고, 하나를 고른다.
#   그림 밑에     이름, 받는 것, 위험. 그것만 적는다(PlaceCard)
#   그 아래       고른 방을 두고 VEIL 이 하는 말 한마디. 정체 모를 목소리가 권하는 방이면 그 말이 뒤따른다
#   그림 위에     몇 번째 스테이지인지와 지금 체력. 회복이 얼마나 급한지 그림을 보면서 알 수 있다
#   바탕          고른 방의 그림을 아주 어둡게 깔아, 고르는 대로 화면의 빛깔이 바뀐다
# 막이 바뀐 첫 지도에서는 시설의 단면과 들어오는 열차를 잠깐 먼저 보여 준다(ZoneArrival). 화면 크기가 바뀌면 _layout 이 전부 다시 놓는다.

var pool: Array = []
var recommended_id: String = ""
var recommended_reason: String = ""
# §4 상충 추천(rival_veil_concept, 막4 "두 목소리"). 가짜 목소리가 다른 맵을 권한다.
var rival_rec_id: String = ""
var rival_rec_line: String = ""

# 유인 멘트, 말투 A(결이 어긋난 정중함) 플레이스홀더. 감언과 실제(최고위험 맵)의 어긋남이 본체.
const _RIVAL_LURES: Array = [
	"이쪽은 조용합니다. 방금 확인했습니다.",
	"이 길은 비워 두었습니다. 믿으셔도 됩니다.",
	"여기가 빠릅니다. 경비는 다른 곳으로 보냈습니다.",
]

# 막4+(라이벌 노골화)에서 후보가 둘 이상이면, 라이벌이 내 VEIL과 **다른** 맵을 권한다(§4 상충).
# 유인 대상 = 추천 제외 후보 중 최고위험(감언 뒤에 실제 위험, 화자 "?"와 어긋난 정중함이 tell).
# 선택은 §9 축적(간파율)의 기초 데이터로 카운트(rival_lure_shown/followed).
func _setup_rival_lure() -> void:
	rival_rec_id = ""
	rival_rec_line = ""
	if GameState.story_mode or GameState.act_for_stage(GameState.current_stage) < 3:
		return
	var best_risk: int = -1
	for r in pool:
		var route: Dictionary = r
		var rid: String = str(route.get("id", ""))
		if rid == "" or rid == recommended_id:
			continue
		if bool(route.get("hidden", false)) or bool(route.get("challenge", false)):
			continue
		var risk: int = int(route.get("risk", 1))
		if risk > best_risk:
			best_risk = risk
			rival_rec_id = rid
	if rival_rec_id != "":
		rival_rec_line = str(_RIVAL_LURES[randi() % _RIVAL_LURES.size()])
		# 라이벌 기억(축 C), 여러 회차에 걸쳐 계속 간파당했으면(누적 노출 6+, 수용 1/3 미만)
		# 감언을 접고 역수를 던진다. 그조차 신뢰할 수 없다는 게 본체(tell, 최고위험 유인은 유지).
		if GameState.rival_lure_shown_total >= 6 \
				and GameState.rival_lure_followed_total * 3 <= GameState.rival_lure_shown_total:
			rival_rec_line = "이번에는 거짓말이 아닙니다."
var hovered_idx: int = 0
var buttons: Array = []              # 방 카드(PlaceCard). pool 과 차례가 같다
var page: Control = null
var talk: Control = null             # VEIL 과 정체 모를 목소리의 말
var hearts: HeartRow = null          # 다음 방에 들어설 때의 하트
var count: Label = null              # 몇 번째 스테이지인가
var go: Button = null                # 손가락으로 할 때만 있는, 켜진 방으로 들어가는 단추
var arrival: ZoneArrival = null      # 막이 바뀔 때의 단면. 걷히면 비운다
var _backs: Array[TextureRect] = []  # 바탕에 어둡게 깐 그림 둘. 번갈아 쓰며 겹쳐 바꾼다
var _back_tw: Tween = null
var _talk_at: Rect2 = Rect2()
var _talk_px: int = 0
var _hint: UiHint = null
var _hint_tw: Tween = null
var _settle: SceneTreeTimer = null   # 고를 것이 뜬 뒤의 1초. 그동안에는 키로도 패드로도 고르지 않는다
# ESC 일시정지 메뉴, Stage와 동일 패턴(계속/스킬트리/설정/처음으로).
var pause_overlay: CanvasLayer = null
var settings_overlay: Control = null
var _lit_at: int = -1               # 지금 떠 있는 설명으로 바뀐 프레임
var _down_at: int = -1              # 손가락이 닿은 프레임. 손가락으로 누르는 동안에만 0 이상이다
var _leaving: bool = false          # 길을 골랐다. 장면이 바뀌기 전에 한 번 더 눌러도 두 번 적지 않는다

func _ready() -> void:
	# 안전망: 이전 scene에서 paused가 carry되어 메뉴가 freeze되는 패턴 차단.
	get_tree().paused = false
	# 자체 일시정지(ESC) 중에도 입력을 받아 ESC로 열고 닫기가 모두 되게, RouteMap엔
	# _process 게임로직이 없어 ALWAYS여도 안전(PAUSABLE이면 paused 중 ESC를 못 받아 못 닫힘).
	process_mode = Node.PROCESS_MODE_ALWAYS
	# 자동저장, 스테이지 사이(다음 루트 선택 직전)의 깨끗한 스냅샷. 웹에서 닫아도 "이어하기"로 복귀.
	# (이 시점 불변식: route_history.size() == current_stage)
	GameState.save_run()
	# 팔림프세스트, 막 경계(막 시작 스테이지)면 재진입용 스냅샷도 같은 시점에 기록.
	# 가드(스토리/연습장/막 경계 아님)는 함수 안에서. 완주(record_ending) 시 확정 승격.
	GameState.save_act_snapshot()
	pool = RouteData.get_route_pool_for_stage(GameState.current_stage, GameState.route_history)
	var rec: Dictionary = RouteData.choose_veil_recommendation_with_reason(pool, MapData.first_dark(pool, GameState.route_history))
	recommended_id = str(rec.get("id", ""))
	recommended_reason = str(rec.get("reason", ""))
	_setup_rival_lure()
	var reveal: bool = not GameState.story_mode and GameState.current_stage >= GameState.stages_through_act3() and not GameState.map_extension_seen
	if reveal:                       # 막 4 첫 진입, 숨어 있던 단계의 첫 공개(런당 한 번, run.cfg 에 적어 재개할 때 되풀이하지 않는다)
		GameState.map_extension_seen = true
		GameState.save_run()
	for k in 2:
		var back := TextureRect.new()
		back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.modulate = Color(BACK, 0.0)
		add_child(back)
		_backs.append(back)
	resized.connect(_layout)
	_layout()
	_settle = get_tree().create_timer(GameState.INPUT_LOCKOUT_DURATION)
	GameState.input_kind_changed.connect(_on_input_kind_changed)
	var line: String = _device_line()
	if reveal or _by_train() or line != "":
		page.visible = false
		var art := RouteMapArt.new(_zone(), _exit_id(), _guest_id())
		arrival = ZoneArrival.of(art, line, Vector2i(GameState.stages_through_act3(), GameState.displayed_total_stages()) if reveal else Vector2i.ZERO)
		_light_rooms(art)
		add_child(arrival)
		arrival.over.connect(_open)
	else:
		_open()

# 고를 것을 띄운다. 뜨고 1초 동안은 앞 화면을 넘기던 손에 골라지지 않게 막는다.
func _open() -> void:
	arrival = null
	page.visible = true
	if buttons.size() > 0:
		GameState.arm_focus_with_delay(self, buttons[0])
	_settle = get_tree().create_timer(GameState.INPUT_LOCKOUT_DURATION)
	UiKit.hold_clicks(self, GameState.INPUT_LOCKOUT_DURATION)
	UiKit.enter(page, 0.06)

# ── 막이 바뀔 때의 단면 ───────────────────────────────────

# 지금 보여 줄 구역. 후보가 놓인 곳을 따르고, 두 구역이 섞이면(스토리 모드) 더 깊은 쪽을 보여 준다.
func _zone() -> int:
	var z: int = -1
	for r in pool:
		z = maxi(z, MapRooms.zone_of(str((r as Dictionary).get("id", ""))))
	return z if z >= 0 else mini(3, GameState.act_for_stage(GameState.current_stage))

func _guest_id() -> String:
	var z: int = _zone()
	for r in pool:
		var id: String = str((r as Dictionary).get("id", ""))
		if MapRooms.zone_of(id) != z:
			return id
	return ""

func _exit_id() -> String:
	for r in pool:
		var id: String = str((r as Dictionary).get("id", ""))
		if id.begins_with("route_escape"):
			return id
	return "route_escape_extract"

# 열차를 타고 이 구역에 막 들어왔는가. 이 구역에서 지나온 방이 아직 없을 때이다.
func _by_train() -> bool:
	var z: int = _zone()
	return RouteMapArt.came_by_train(z) and not GameState.route_history.is_empty() and MapRooms.zone_of(str(GameState.route_history.back())) < z

func _light_rooms(art: RouteMapArt) -> void:
	for id in GameState.route_history:
		if MapRooms.zone_of(str(id)) == art.zone:
			art.light(str(id), "past", 0.0)
	if art.has_train():
		art.light(RouteMapArt.ARRIVE[art.zone], "open", 0.0)
	for r in pool:
		art.light(str((r as Dictionary).get("id", "")), "open", 0.0)

# 막 끝에서 장치를 맡기거나 끊은 바로 다음에만, 그것이 어디에 쓰이는지 적는다.
func _device_line() -> String:
	if GameState.held.is_empty() or not GameState.current_stage in ([2] if GameState.story_mode else [GameState.act_start_stage(1), GameState.act_start_stage(2)]):
		return ""
	return "VEIL에게 맡긴 장치와 끊은 장치 중 어느 쪽이 많은지에 따라 엔딩이 달라집니다"

# ── 배치 ──────────────────────────────────────────────────

const BACK: Color = Color(0.17, 0.18, 0.21)      # 바탕에 깐 그림의 밝기
const MIN_PIC: float = 150.0

func _tight() -> bool:
	return size.y < 600.0 or size.x < 1100.0

func _layout() -> void:
	if size.x < 8.0:
		return
	var had_focus: bool = buttons.any(func(b: Variant) -> bool: return is_instance_valid(b) and (b as Button).has_focus())
	var shown: bool = page == null or page.visible
	if page != null:
		remove_child(page)
		page.queue_free()
	page = Control.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.visible = shown
	add_child(page)
	if arrival != null and is_instance_valid(arrival):
		move_child(page, arrival.get_index())
	talk = null
	var tight: bool = _tight()
	var hand: bool = OrientationGuard.is_touch_device()
	var n: int = maxi(1, pool.size())
	var gap: float = 24.0 if not tight else 14.0
	var pad: float = 52.0 if not tight else 18.0
	var w: float = minf((size.x - pad * 2.0 - gap * float(n - 1)) / float(n), [600.0, 480.0, 400.0][mini(n, 3) - 1])
	var cap: float = PlaceCard.caption(tight)
	_talk_px = _voice_size(size.x - pad * 2.0, tight)
	var says: float = _talk_height(size.x - pad * 2.0, tight)
	# 위에서부터 단계와 체력, 그림, 말, 안내. 남는 높이는 그림이 갖고, 그래도 남으면 위아래로 똑같이 비운다.
	var bar: float = 28.0 if not tight else 22.0
	var foot: float = maxf(44.0, UiKit.touch()) if hand else 22.0
	var gaps: Array = [12.0, 22.0, 18.0] if not tight else [6.0, 10.0, 8.0]
	var rest: float = bar + float(gaps[0]) + cap + float(gaps[1]) + says + float(gaps[2]) + foot
	var margin: float = 34.0 if not tight else 10.0
	var pic: float = clampf(size.y - rest - margin * 2.0, MIN_PIC, w * 0.80)
	var y: float = roundf((size.y - rest - pic) * 0.5)
	var row: float = w * float(n) + gap * float(n - 1)
	var x: float = roundf((size.x - row) * 0.5)
	_build_status(Rect2(x, y, row, bar), tight)
	y += bar + float(gaps[0])
	_build_cards(Vector2(x, y), Vector2(w, pic + cap), gap, tight)
	y += pic + cap + float(gaps[1])
	_talk_at = Rect2(pad, y, size.x - pad * 2.0, says)
	y += says + float(gaps[2])
	_build_foot(Rect2(pad, y, size.x - pad * 2.0, foot), hand)
	_refresh(0.0)
	if had_focus:
		UiKit.focus_soon(buttons[hovered_idx] as Button)

# 그림들의 위쪽. 왼쪽 끝에 몇 번째 스테이지인지, 오른쪽 끝에 다음 방에 들어설 때의 하트를 둔다.
func _build_status(at: Rect2, tight: bool) -> void:
	count = UiKit.label("STAGE %d / %d" % [GameState.current_stage + 1, GameState.displayed_total_stages()], UiKit.SAID if not tight else UiKit.BODY, UiKit.SOFT, UiKit.SAY)
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	count.position = at.position
	count.size.y = at.size.y
	page.add_child(count)
	var life: Vector3i = _life()
	hearts = HeartRow.new()
	hearts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hearts.set_state(life.x, life.y, life.z)
	hearts.size = hearts.custom_minimum_size
	hearts.scale = Vector2.ONE * minf(0.84 if not tight else 0.64, (at.size.x * 0.6) / hearts.size.x)
	hearts.position = Vector2(at.end.x - hearts.size.x * hearts.scale.x, at.position.y + (at.size.y - hearts.size.y * hearts.scale.y) * 0.5)
	page.add_child(hearts)

# 다음 방에 들어설 때의 하트. 차례대로 지금 칸, 최대 칸, 라이벌이 잠근 칸이다.
# 막4와 막5의 첫 지도에서는 라이벌이 곧 잠글 칸을 멀쩡한 하트로 둔다. 잠그는 장면은 방에 들어간 뒤에 나온다(StageRivalMarks).
func _life() -> Vector3i:
	var locks: int = GameState.rival_locks_active()
	var act: int = GameState.act_for_stage(GameState.current_stage)
	var soon: int = 0
	if GameState.is_act_start(GameState.current_stage) \
			and ((act == 3 and locks >= 1 and not GameState.rival_lock_beat4_shown) or (act == 4 and locks >= 2 and not GameState.rival_lock_beat5_shown)):
		soon = 1
	return Vector3i(RouteData.entry_hp() + soon, GameState.effective_max_hp() + soon, locks - soon)

func _build_cards(from: Vector2, box: Vector2, gap: float, tight: bool, plain: bool = false) -> void:
	var px: int = _name_size(box.x, tight)
	buttons.clear()
	for i in pool.size():
		var route: Dictionary = pool[i]
		# 별은 까닭이 있는 진짜 추천일 때만 붙인다. 갈 데가 하나뿐인데 추천이 붙으면 앞뒤가 맞지 않는다.
		var b: PlaceCard = PlaceCard.of(route, _urged(route), box, tight, px, plain)
		b.position = Vector2(from.x + (box.x + gap) * float(i), from.y).round()
		b.pressed.connect(_on_button_pressed.bind(i))
		b.focus_entered.connect(_on_focus.bind(i))
		b.mouse_entered.connect(_on_focus.bind(i))
		UiKit.hover_focus(b, GameState.INPUT_LOCKOUT_DURATION)
		page.add_child(b)
		buttons.append(b)
	if not plain and buttons.any(func(b: PlaceCard) -> bool: return b.spill() > 0.5):
		for b in buttons:
			page.remove_child(b)
			(b as PlaceCard).queue_free()
		_build_cards(from, box, gap, tight, true)
		return
	UiKit.ring_focus(buttons, false)
	UiKit.ring_focus(buttons)            # 위아래 화살표를 눌러도 옆 카드로 간다

func _urged(route: Dictionary) -> String:
	var id: String = str(route.get("id", ""))
	if id == recommended_id and recommended_reason != "":
		return "veil"
	return "rival" if id != "" and id == rival_rec_id else ""

# 이름은 점이 또렷한 큰 글씨로 적되, 후보 가운데 하나라도 카드를 넘으면 모두 함께 줄인다.
func _name_size(w: float, tight: bool) -> int:
	var room: float = w - (28.0 if not tight else 16.0)
	for px: int in ([36, 24, 20, 18] if not tight else [24, 20, 18, 16, 14]):      # 점 글씨는 12의 배수에서만 또렷하다. 나머지는 반듯한 글씨로 적는다(PlaceCard)
		if pool.all(func(r: Dictionary) -> bool: return UiKit.text_width(UiKit.plain(str(r.get("name", "?"))), px, UiKit.SAY if px % 12 == 0 else 1) <= room):
			return px
	return 14

func _build_foot(at: Rect2, hand: bool) -> void:
	_hint = null
	go = null
	if hand:
		go = UiKit.button("이 길로 가기", UiKit.NORMAL, UiKit.BODY, 260.0)
		go.focus_mode = Control.FOCUS_NONE
		go.pressed.connect(func() -> void: _on_button_pressed(hovered_idx))
		page.add_child(go)
		go.size = Vector2(260.0, at.size.y)
		go.position = Vector2((size.x - 260.0) * 0.5, at.position.y).round()
		var home: Button = UiKit.button("메인 메뉴", UiKit.QUIET, UiKit.BODY, 150.0)
		home.focus_mode = Control.FOCUS_NONE
		home.pressed.connect(_to_menu)
		page.add_child(home)
		home.size = Vector2(150.0, at.size.y)
		home.position = Vector2(at.position.x, at.position.y).round()
		return
	_hint = UiHint.of("", 0.5, UiKit.NOTE)
	_hint.position = at.position
	_hint.size.x = at.size.x
	page.add_child(_hint)
	_refresh_hint()

# ── 고른 방을 두고 하는 말 ────────────────────────────────

const FACE: float = 60.0

# 추천하는 길에서는 추천하는 까닭을, 다른 길에서는 그 방을 두고 하는 말을 VEIL 이 직접 한다.
func _veil_line(route: Dictionary) -> String:
	if route.get("id", "") == recommended_id and recommended_reason != "":
		return UiKit.plain(recommended_reason)
	return UiKit.plain(str(route.get("veil_comment", "")))

func _talk_room(wide: float, tight: bool) -> float:
	return minf(wide, 1000.0) - (FACE if not tight else 40.0) - 14.0

# 점 글씨는 24 라야 점이 또렷하다. 후보의 말이 모두 두 줄에 들어갈 때만 그 크기로 적고, 아니면 모두 함께 줄인다.
func _voice_size(wide: float, tight: bool) -> int:
	var room: float = _talk_room(wide, tight)
	for r in pool:
		if UiKit.fold(_veil_line(r), UiKit.SAID, room, 0, UiKit.SAY).count("\n") > 1:
			return UiKit.BODY
	return UiKit.SAID

func _said(line: String, room: float, hue: Color, voice: int) -> Label:
	var l: Label = UiKit.label(UiKit.fold(line, _talk_px, room, 0, voice), _talk_px, hue, voice)
	l.add_theme_constant_override("line_spacing", 4)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l

func _talk_height(wide: float, tight: bool) -> float:
	var room: float = _talk_room(wide, tight)
	var tall: float = 0.0
	for r in pool:
		var l: Label = _said(_veil_line(r), room, UiKit.VEIL, UiKit.SAY)
		add_child(l)
		tall = maxf(tall, l.get_combined_minimum_size().y)
		remove_child(l)
		l.free()
	tall = maxf(tall, FACE if not tight else 40.0)
	return tall + (0.0 if rival_rec_id == "" else (46.0 if not tight else 42.0))      # 옛 VEIL 의 글씨는 키가 3분의 1 더 크다(UiKit.PRIOR)

func _speak() -> void:
	if talk != null and is_instance_valid(talk):
		talk.queue_free()
	var tight: bool = _tight()
	var room: float = _talk_room(_talk_at.size.x, tight)
	var route: Dictionary = pool[hovered_idx]
	var tone: Color = GameState.veil_tone_color()
	# 고르는 방을 바꿔도 얼굴이 좌우로 뛰지 않게, 후보의 말 가운데 가장 넓은 것에 맞춰 자리를 잡는다.
	var wide: float = 0.0
	for r in pool:
		for row in UiKit.fold(_veil_line(r), _talk_px, room, 0, UiKit.SAY).split("\n"):
			wide = maxf(wide, UiKit.text_width(row, _talk_px, UiKit.SAY))
	var v: VBoxContainer = UiKit.column(8 if not tight else 2)
	talk = v
	page.add_child(v)
	v.position = Vector2(roundf((size.x - wide - (FACE if not tight else 40.0) - 14.0) * 0.5), _talk_at.position.y)
	var a: HBoxContainer = UiKit.row(14)
	a.add_child(UiKit.face("veil", FACE if not tight else 40.0))
	a.add_child(_said(_veil_line(route), room, tone.lerp(UiKit.TEXT, 0.35), UiKit.SAY))
	v.add_child(a)
	if _urged(route) == "rival" and rival_rec_line != "":      # 화자가 누구인지는 보랏빛과 빈 두건이 말한다
		var c: HBoxContainer = UiKit.row(14)
		var g: float = 38.0 if not tight else 26.0
		var hid: Control = UiKit.face("rival_hidden", g)
		var seat := CenterContainer.new()
		seat.custom_minimum_size.x = FACE if not tight else 40.0
		seat.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seat.add_child(hid)
		c.add_child(seat)
		c.add_child(_said(UiKit.plain(rival_rec_line), room, UiKit.RIVAL, UiKit.PRIOR))
		v.add_child(c)
		UiKit.enter(c, 0.25, 0.0, 0.2)
	UiKit.enter(a, 0.0, 0.0, 0.12)

func _on_input_kind_changed(_kind: String) -> void:
	_refresh_hint()

func _refresh_hint() -> void:
	if _hint == null or not is_instance_valid(_hint):
		return
	_hint.text = GameState.hint(
		"←/→ : 이동   ENTER : 선택   ESC : 메인 메뉴",
		"D-Pad/스틱 : 이동   A : 선택   B : 메인 메뉴")

# 무엇을 눌러야 하는지 적힌 줄을 잠깐 크고 밝게 보였다가 되돌린다.
func _point_at_hint() -> void:
	if _hint == null or not is_instance_valid(_hint) or not _hint.visible:
		return
	SfxPlayer.play("ui_focus")
	if _hint_tw != null:
		_hint_tw.kill()
	_tint_hint(UiKit.VEIL, UiKit.VEIL)
	_hint.pivot_offset = _hint.size * 0.5
	_hint.scale = Vector2(1.5, 1.5)
	_hint_tw = _hint.create_tween()
	_hint_tw.tween_property(_hint, "scale", Vector2.ONE, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_hint_tw.tween_interval(0.9)
	_hint_tw.tween_callback(_tint_hint.bind(UiKit.TEXT, UiKit.SOFT))

func _tint_hint(keys: Color, say: Color) -> void:
	_hint.key_col = keys
	_hint.say_col = say
	_hint.queue_redraw()

func _on_focus(idx: int) -> void:
	if idx != hovered_idx:
		_lit_at = Engine.get_process_frames()
	hovered_idx = idx
	var rid: String = str((pool[idx] as Dictionary).get("id", ""))
	RoomPages.want(RoomPages.needs(rid, 0))   # 고를지도 모르는 방의 그림과, 그 방에서만 나는 소리를 미리 받는다(웹)
	for pack in MapData.room(rid, 0).get("sounds", []):
		SfxPlayer.bring(str(pack))
	_refresh()

func _refresh(dur: float = 0.14) -> void:
	if hovered_idx < 0 or hovered_idx >= pool.size() or buttons.size() != pool.size():
		return
	for i in buttons.size():
		(buttons[i] as PlaceCard).lit(i == hovered_idx, dur)
	_speak()
	_wash(str((pool[hovered_idx] as Dictionary).get("id", "")), dur)

# 고른 방의 그림을 바탕에 어둡게 깐다. 앞의 그림 위에 겹쳐 바꾼다.
func _wash(id: String, dur: float) -> void:
	var tex: Texture2D = PlaceCard.picture(id)
	if _backs.size() < 2 or _backs[1].texture == tex:
		return
	if _back_tw != null:
		_back_tw.kill()
	_backs[0].texture = _backs[1].texture
	_backs[0].modulate = Color(BACK, 1.0 if _backs[0].texture != null else 0.0)
	_backs[1].texture = tex
	_backs[1].modulate = Color(BACK, 1.0 if dur <= 0.0 else 0.0)
	if dur > 0.0:
		_back_tw = create_tween()
		_back_tw.tween_property(_backs[1], "modulate:a", 1.0, 0.3)

func _input(event: InputEvent) -> void:
	# 일시정지 중엔 SPACE 소비 안 함, 일시정지 메뉴 버튼의 ui_accept(SPACE)를 막지 않게.
	if pause_overlay != null or arrival != null:
		return
	# 폰에는 갖다 대 보는 일이 없어서 누르는 순간 들어가 버리면 다른 길의 설명을 읽을 수 없다. 처음 누르면 설명만 띄우고,
	# 설명이 떠 있는 길을 다시 누르거나 판의 단추를 누르면 들어간다. 이 함수보다 먼저 설명이 바뀌기도 하므로 프레임으로 견준다.
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		if event.pressed:
			_down_at = Engine.get_process_frames()
		else:
			set_deferred("_down_at", -1)
	# 스페이스(점프 키)로는 맵 확정 금지, 플레이 중 점프 습관 탓에 맵이 뜨자마자 의도치 않게
	# 카드가 선택돼버리는 것 방지(사용자). _input은 GUI, _unhandled_input보다 먼저 처리되므로
	# 여기서 소비하면 버튼의 ui_accept도 막힌다. 다른 점프 키(Z, 위쪽 화살표)는 _unhandled_input 이 막는다.
	# 브리핑을 점프 키로 넘기고 온 사람은 여기서도 그것을 누른다. 아무 일이 없으면 멈춘 줄 아니까 눌러야 할 키를 짚어 준다.
	if event is InputEventKey and event.pressed and (event as InputEventKey).physical_keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		if not event.is_echo():
			_point_at_hint()

func _unhandled_input(event: InputEvent) -> void:
	if pause_overlay != null or arrival != null:
		return  # 일시정지 중엔 카드 확정 입력 무시(점프/스킵으로 뒤에서 결정되는 사고 방지). 닫는 키는 PausePage 가 받는다.
	# 뒤로(ESC, 패드 B)는 메인 메뉴로 돌아간다. 진행은 방과 방 사이에서 저장되어 있어 잃는 것이 없고, 메뉴에서 이어하기를 누르면 다시 이 화면이다.
	# 전에는 멈춤 메뉴가 떠서, 이어하기를 잘못 누른 사람이 뒤로를 눌러도 메뉴로 가지 못했다(2026-12-28 사용자 지적).
	# 방을 나오며 대시(패드 B)를 누르던 손에 넘어가지 않게, 지도가 뜬 뒤 1초 동안은 받지 않는다.
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _settle.time_left <= 0.0 and not event.is_echo():
			_to_menu()
		return
	# P 와 패드 START 는 방에서와 같이 멈춤 메뉴를 연다.
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_show_pause()
		return
	# 지도가 뜨고 1초 동안 눌린 키는 앞 화면을 넘기던 손이므로 고르지 않는다. 키보드의 점프 키로는 언제든 고르지 않고 안내를 짚어 준다.
	var awake: bool = _settle.time_left <= 0.0
	var on_spot: bool = buttons.any(func(b: Button) -> bool: return b.has_focus())
	var jump: bool = event.is_action_pressed("jump")
	var pick: bool = jump or event.is_action_pressed("ui_skip")
	if jump and event is InputEventKey:
		_point_at_hint()
	elif awake and on_spot and pick:
		_on_button_pressed(hovered_idx)
	if awake and not on_spot and (pick or ["ui_up", "ui_down", "ui_left", "ui_right"].any(event.is_action_pressed)):
		_refocus()   # 어떤 까닭으로든 초점을 잃었으면 한 번 눌러 되찾는다

# 고르던 길로 초점을 돌려놓는다.
func _refocus() -> void:
	if hovered_idx < buttons.size():
		UiKit.focus_soon(buttons[hovered_idx] as Button)

func _show_pause() -> void:
	get_tree().paused = true
	SfxPlayer.play("ui_pause_open")
	pause_overlay = PauseHelper.build(self, _on_pause_resume, _on_pause_settings, _on_pause_to_title)
	add_child(pause_overlay)

func _hide_pause() -> void:
	if pause_overlay != null:
		SfxPlayer.play("ui_cancel")
		pause_overlay.queue_free()
		pause_overlay = null
		_refocus()   # 멈춤 메뉴가 가져간 초점은 메뉴와 함께 사라진다
	get_tree().paused = false

func _on_pause_resume() -> void:
	_hide_pause()

func _on_pause_settings() -> void:
	if settings_overlay != null:
		return
	var packed := load(SceneRouter.SETTINGS) as PackedScene
	if packed == null:
		return
	settings_overlay = packed.instantiate()
	settings_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	if pause_overlay != null:
		pause_overlay.add_child(settings_overlay)
	else:
		add_child(settings_overlay)
	if settings_overlay.has_signal("closed"):
		settings_overlay.closed.connect(_on_settings_closed)

func _on_settings_closed() -> void:
	if settings_overlay != null:
		settings_overlay.queue_free()
		settings_overlay = null

func _to_menu() -> void:
	if _leaving:
		return
	_leaving = true
	SfxPlayer.play("ui_cancel")
	_on_pause_to_title()

func _on_pause_to_title() -> void:
	get_tree().paused = false
	GameState.reset()
	SceneRouter.go(get_tree(), SceneRouter.TITLE)

func _on_button_pressed(idx: int) -> void:
	if idx < 0 or idx >= pool.size() or _leaving or (_down_at >= 0 and _lit_at >= _down_at):
		return
	_leaving = true
	var route: Dictionary = pool[idx]
	# §9 축적(간파율 기초), 상충 추천이 떠 있던 선택에서 유인을 따랐는가.
	if rival_rec_id != "":
		GameState.rival_lure_shown += 1
		if str(route.get("id", "")) == rival_rec_id:
			GameState.rival_lure_followed += 1
	# 단일 후보(배타: s8 lab, s13 core_recovery, s14 escape) 스테이지는 수용률 집계에서 제외 ·
	# 고를 게 없는 진입을 "추천을 따랐다"로 세면 분자, 분모가 공짜로 차서 lo 엔딩 도달이
	# 비대칭으로 어려워진다(신뢰 hi/lo 점검 2026-08-14). reason == ""가 단일 후보 신호
	# (choose_veil_recommendation_with_reason). 어투 trust +2도 같이 안 붙는다(선택이 아니므로).
	var counted_rec: String = recommended_id if recommended_reason != "" else ""
	GameState.record_route_choice(route, counted_rec)
	SceneRouter.go(get_tree(), SceneRouter.STAGE)
