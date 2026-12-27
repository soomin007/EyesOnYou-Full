extends Control

# 경로 지도. 이번에 갈 수 있는 길을 카드로 나란히 세우고, 그 위에 시설을 옆에서 자른 단면을 놓는다.
#   늘 보이는 것        후보마다 이름과 위험과 보상, 누가 권하는 길인지. 카드(MapPieces.choice)에 낱말로 적는다
#                     지금 체력은 머리글의 단계 눈금 옆에 한 번만 놓는다. 회복이 얼마나 급한지 카드를 보면서 알 수 있다
#   가리킬 때 보이는 것   그 방의 설명과 적, VEIL 의 말, 고르면 신뢰가 오르는지 내리는지. 오른쪽에 한 방의 것만 적는다
#   단면               후보의 방에만 불이 켜지고, 가리킨 방까지 가는 길 하나만 그린다. 갈 수 없는 방은 윤곽만 남는다
# 카드의 차례는 방이 단면에 놓인 왼쪽부터의 차례다. 카드 대신 단면의 방을 눌러도 된다.
# 그림은 RouteMapArt 와 MapRooms 가 맡는다. 화면 크기가 바뀌면 _layout 이 전부 다시 놓는다.


var pool: Array = []
var recommended_id: String = ""
var recommended_reason: String = ""
# §4 상충 추천(rival_veil_concept, 막4 "두 목소리"). 가짜 목소리가 다른 맵을 권한다.
var rival_rec_id: String = ""
var rival_rec_line: String = ""

# 유인 멘트, 말투 A(결이 어긋난 정중함) 플레이스홀더. 감언과 실제(최고위험 맵)의 어긋남이 본체.
const _RIVAL_LURES: Array = [
	"이쪽이 조용합니다. 방금 제가 봤습니다.",
	"이 길을 비워 뒀습니다. 저를 믿으시죠.",
	"여기가 빠릅니다. 경비도 물려 뒀고요.",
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
			rival_rec_line = "이번에는 거짓말이 아닙니다. 정말입니다."
var hovered_idx: int = 0
var buttons: Array = []              # 후보 카드. pool 과 차례가 같다
var spots: Array = []                # 단면에서 불이 켜진 방. 이것도 pool 과 차례가 같다
var art: RouteMapArt = null
var page: Control = null
var way: MapPieces.Way = null
var strip: MapPieces.Strip = null
var hearts: HeartRow = null # 지금 체력. 게임 화면 왼쪽 위의 하트와 같은 그림이다
var detail: VBoxContainer = null
var panel: PanelContainer = null
var _pad: Vector2 = Vector2.ZERO     # 설명 자리의 안쪽 여백
var _lead: Control = null            # 방의 설명과 VEIL 의 창 사이
var _loud: int = -1                 # VEIL 과 라이벌이 말하는 글씨의 크기
var _talls: Dictionary = {}          # 글자와 틈마다, 후보 가운데 가장 긴 설명의 높이
var _ways: Array = []                # 방마다 지금 자리에서 가는 길(PackedVector2Array)
var _stage_l: Label = null
var _hint: UiHint = null
var _hint_tw: Tween = null
var _settle: SceneTreeTimer = null   # 지도가 뜬 뒤의 1초. 그동안에는 키로도 패드로도 고르지 않는다
# 막4 첫 진입에서 숨어 있던 단계가 드러나는 연출을 이번에 한 번 튼다.
var _reveal: bool = false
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
	art = RouteMapArt.new(_zone(), _exit_id(), _guest_id())
	add_child(art)
	if _by_train():
		art.pull_in()
	# 막4 첫 진입, 숨어 있던 확장 구간의 첫 공개(런당 1회, run.cfg 영속로 재개 시 반복 방지).
	if not GameState.story_mode and GameState.current_stage >= GameState.stages_through_act3() and not GameState.map_extension_seen:
		GameState.map_extension_seen = true
		GameState.save_run()
		_reveal = true
	art.refit.connect(_layout)
	_layout()
	if buttons.size() > 0:
		# 메뉴 등장 직후 1초 동안 포커스 보류, 점프 연타로 자동 활성화되는 사고 방지.
		GameState.arm_focus_with_delay(self, buttons[0])
	_settle = get_tree().create_timer(GameState.INPUT_LOCKOUT_DURATION)
	UiKit.hold_clicks(self, GameState.INPUT_LOCKOUT_DURATION)
	UiKit.enter(page, 0.12)
	GameState.input_kind_changed.connect(_on_input_kind_changed)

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

func _tight() -> bool:
	return size.y < 600.0 or size.x < 1100.0

# ── 배치 ──────────────────────────────────────────────────

func _layout() -> void:
	if art == null or size.x < 8.0:
		return
	var had_focus: bool = false
	for b in buttons:
		if is_instance_valid(b) and (b as Button).has_focus():
			had_focus = true
	if page != null:
		remove_child(page)
		page.queue_free()
	page = Control.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(page)
	move_child(page, art.get_index() + 1)
	var tight: bool = _tight()
	var pad: float = 28.0 if not tight else 16.0
	var w: float = size.x - pad * 2.0
	var top: float = 74.0 if not tight else 46.0
	var gutter: float = 30.0 if not tight else 20.0
	var card: float = 122.0 if not tight else 88.0
	var row_y: float = size.y - card - (12.0 if OrientationGuard.is_touch_device() else 42.0)
	var low: float = row_y - (18.0 if not tight else 12.0)
	# 단면은 남는 높이를 다 쓰되 오른쪽에 설명을 적을 폭을 남긴다.
	var map_w: float = minf((low - top) * RouteMapArt.ZONE.x / RouteMapArt.ZONE.y, w - gutter - (400.0 if not tight else 330.0))
	art.fit_in(Rect2(pad, top, map_w, low - top))
	_build_header(Vector2(pad, 14.0 if not tight else 8.0), map_w)
	_build_map()
	_build_cards(Rect2(pad, row_y, w, card))
	_build_hint(Rect2(pad, size.y - 34.0, w, 24.0))
	var y: float = 22.0 if not tight else 10.0
	_build_panel(Rect2(pad + map_w + gutter, y, w - map_w - gutter, low - y))
	_refresh()
	if had_focus:
		UiKit.focus_soon(buttons[hovered_idx] as Button)

func _build_header(at: Vector2, room: float) -> void:
	var tight: bool = _tight()
	var top: HBoxContainer = UiKit.row(UiKit.S4)
	top.position = at
	page.add_child(top)
	top.add_child(UiKit.label("루트 선택", UiKit.DISPLAY if not tight else UiKit.HEAD, UiKit.TEXT, 1))
	_stage_l = UiKit.label("", UiKit.BODY if not tight else UiKit.NOTE, UiKit.SOFT, 1)
	_stage_l.size_flags_vertical = Control.SIZE_SHRINK_END
	_stage_l.custom_minimum_size.y = 31.0 if not tight else 23.0
	top.add_child(_stage_l)
	strip = MapPieces.Strip.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 반전 공개(사용자 제안 2026-08-10), 막1~3 동안은 총수도 눈금도 막3 끝(9단계)까지만 보인다. 막4 진입부터 확장 구간이 드러난다.
	strip.total = GameState.displayed_total_stages()
	strip.cur = GameState.current_stage
	strip.tone = GameState.veil_tone_color()
	if not GameState.story_mode:
		strip.ext_start = GameState.stages_through_act3()
	strip.custom_minimum_size = Vector2(minf(float(strip.total) * MapPieces.Strip.PITCH, room / 3.0), 14.0)
	top.add_child(_at_text(strip, 0.0, tight))
	if _reveal:
		_reveal = false
		strip.fade = 0.0
		for n in range(strip.ext_start, strip.total + 1):      # 총수가 올라가는 동안 눈금이 옆으로 튀지 않게 가장 넓은 폭을 잡아 둔다
			_stage_l.custom_minimum_size.x = maxf(_stage_l.custom_minimum_size.x, UiKit.font(1).get_string_size("STAGE %d / %d" % [strip.cur + 1, n],
				HORIZONTAL_ALIGNMENT_LEFT, -1, _stage_l.get_theme_font_size("font_size")).x)
		var tw: Tween = strip.create_tween()
		tw.tween_method(_fade_strip, 0.0, 1.0, 1.7).set_delay(0.6)
	_fade_strip(strip.fade)
	# 하트는 남은 폭에 맞춰 통째로 줄인다. draw_scale 로 줄이면 선의 굵기가 그대로라 하트끼리 붙어 보인다.
	var life: Vector3i = _life()
	hearts = HeartRow.new()
	hearts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hearts.set_state(life.x, life.y, life.z)
	hearts.size = hearts.custom_minimum_size
	var apart: float = float(UiKit.S2 if not tight else 0)
	var left: float = room - top.get_combined_minimum_size().x - float(UiKit.S4) - apart
	hearts.scale = Vector2.ONE * clampf(left / hearts.size.x, 0.55 if not tight else 0.47, 0.77 if not tight else 0.65)
	var holder: Control = UiKit.gap(hearts.size.y * hearts.scale.y, hearts.size.x * hearts.scale.x)
	holder.add_child(hearts)
	top.add_child(_at_text(holder, apart, tight))
	UiKit.fit(top, room, UiKit.NOTE)

# 그림을 머리글의 글자 가운데 높이에 맞춰 앉힌다.
func _at_text(c: Control, before: float, tight: bool) -> MarginContainer:
	var seat := MarginContainer.new()
	seat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seat.size_flags_vertical = Control.SIZE_SHRINK_END
	seat.add_theme_constant_override("margin_left", int(before))
	seat.add_theme_constant_override("margin_bottom", int(roundf((19.0 if not tight else 15.0) - c.custom_minimum_size.y * 0.5)))
	seat.add_child(c)
	return seat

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

# 숨어 있던 칸이 하나씩 튀어나오고, 단계의 총수도 그만큼씩 올라간다.
func _fade_strip(v: float) -> void:
	if strip == null or not is_instance_valid(strip):
		return
	strip.fade = v
	strip.queue_redraw()
	_stage_l.text = "STAGE %d / %d" % [GameState.current_stage + 1, strip.shown()]

func _build_map() -> void:
	var tight: bool = _tight()
	for id in GameState.route_history:
		if MapRooms.zone_of(str(id)) == art.zone:
			art.light(str(id), "past", 0.0)
	if art.has_train() or _at_stop():
		art.light(RouteMapArt.ARRIVE[art.zone], "open" if _at_stop() else "past", 0.0)
	way = MapPieces.Way.new()
	way.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	way.mouse_filter = Control.MOUSE_FILTER_IGNORE
	way.tone = GameState.veil_tone_color()
	page.add_child(way)
	var sign_at: Rect2 = _sign_here()
	if art.stops_in() > 0.0:             # 열차가 서고 나서 현재 위치와 갈 길이 뜬다
		way.modulate.a = 0.0
		var tw: Tween = way.create_tween()
		tw.tween_interval(art.stops_in())
		tw.tween_property(way, "modulate:a", 1.0, 0.18)
	spots.clear()
	_ways.clear()
	for i in pool.size():
		var route: Dictionary = pool[i]
		var id: String = str(route.get("id", ""))
		var box: Rect2 = art.rect_on_screen(id)
		var b := MapPieces.Spot.new()
		b.position = box.position.round()
		b.size = box.size.round()
		b.setup(UiKit.plain(str(route.get("name", "?"))), UiKit.read_size(tight))
		b.pressed.connect(_on_button_pressed.bind(i))
		b.mouse_entered.connect(_on_room.bind(i))
		page.add_child(b)
		spots.append(b)
		_ways.append(_way_to(id, sign_at))
		art.light(id, "open", 0.0)

# 지금 선 자리에 이름을 적고, 글이 차지한 네모(구역 좌표)를 돌려준다. 길은 그 네모를 비켜 간다. 적을 틈이 없으면 적지 않는다.
func _sign_here() -> Rect2:
	var here: Rect2 = _here()
	var l: Label = UiKit.ground(UiKit.label("현재 위치", UiKit.NOTE, UiKit.SOFT), 6, 0.9)
	way.add_child(l)
	l.reset_size()
	if here.size.x > 0.0:
		# 방 가운데의 표시에서 길은 가로나 세로로만 나가므로, 오른쪽 아래에 적으면 어느 쪽으로 가든 글과 겹치지 않는다.
		l.position = (art.at(here.get_center()) + Vector2(9.0, 5.0)).round()
		l.visible = l.position.x + l.size.x <= art.at(here.end).x + 6.0
		return Rect2()
	# 구역에 막 들어선 어귀에는 방이 없다. 옆의 틈에 적고, 틈으로 길이 지나가야 하는 구역에서는 그 길 위에 적는다.
	var by: Vector2 = Vector2(15.0, -l.size.y * 0.5) if art.zone != 2 else Vector2(4.0, -l.size.y - 5.0)
	l.position = (art.at(MapPieces.Way.DOORS[art.zone]) + by).round()
	var took := Rect2((l.position + Vector2(0.0, 3.0) - art.at(Vector2.ZERO)) / art.unit(), (l.size - Vector2(0.0, 6.0)) / art.unit())
	for r in _walls():
		if took.intersects(r as Rect2):
			l.visible = false
			return Rect2()
	return took

# 열차를 타고 이 구역에 막 들어왔는가. 이 구역에서 지나온 방이 아직 없을 때이다.
func _by_train() -> bool:
	return RouteMapArt.came_by_train(art.zone) and not GameState.route_history.is_empty() and MapRooms.zone_of(str(GameState.route_history.back())) < art.zone

# 이 구역에 막 들어와 열차가 서는 자리에 서 있는가. 막 4와 막 5의 구역에는 갱도의 끝 말고 들어서는 어귀가 없다. 열차가 없는 스토리 모드에서도 거기에서 시작한다.
func _at_stop() -> bool:
	return _by_train() or (art.zone == 3 and _room_here() == "")

# 이 구역에서 마지막으로 지나온 방의 이름. 막 들어섰으면 비어 있다.
func _room_here() -> String:
	var id: String = str(GameState.route_history.back()) if not GameState.route_history.is_empty() else ""
	return id if MapRooms.PLACES.has(id) and MapRooms.zone_of(id) == art.zone else ""

# 지금 선 자리(구역 좌표). 왼쪽 어귀로 막 들어섰으면 크기가 0 이다.
func _here() -> Rect2:
	if _at_stop():
		return MapRooms.rect_of(RouteMapArt.ARRIVE[art.zone])
	return MapRooms.rect_of(_room_here()) if _room_here() != "" else Rect2()

# 길이 지나갈 수 없는 자리. 이 구역의 방 전부와 빈 설비실이다.
func _walls() -> Array:
	var out: Array = RouteMapArt.IDLE.get(art.zone, []).duplicate()
	for q in MapRooms.PLACES:
		var rid: String = q
		if MapRooms.zone_of(rid) == art.zone and (not rid.begins_with("route_escape") or rid == _exit_id()):
			out.append(MapRooms.rect_of(rid))
	return out

func _way_to(id: String, sign_at: Rect2) -> PackedVector2Array:
	var walls: Array = _walls()
	if sign_at.size.x > 0.0:
		walls.append(sign_at)
	var goal: Rect2 = MapRooms.rect_of(id if id != _guest_id() else str(MapRooms.GUEST_SEAT[art.zone]))
	var out: PackedVector2Array = PackedVector2Array()
	for p in MapPieces.Way.find(walls, _here(), MapPieces.Way.DOORS[art.zone], goal):
		out.append(art.at(p))
	return out

# 후보 카드. 지도와 설명을 합친 폭을 똑같이 나눠 갖는다.
func _build_cards(at: Rect2) -> void:
	var tight: bool = _tight()
	var gap: float = 16.0 if not tight else 10.0
	var n: int = pool.size()
	var w: float = floorf((at.size.x - gap * float(n - 1)) / float(maxi(1, n)))
	var order: Array = range(n)
	order.sort_custom(func(a: int, b: int) -> bool:
		var p: Vector2 = (spots[a] as Control).position
		var q: Vector2 = (spots[b] as Control).position
		return p.x < q.x if absf(p.x - q.x) > 1.0 else p.y < q.y)
	buttons.clear()
	buttons.resize(n)
	var x: float = at.position.x
	var ring: Array = []
	for k in order:
		var i: int = k
		var route: Dictionary = pool[i]
		var id: String = str(route.get("id", ""))
		# ★는 진짜 추천(사유 있음)일 때만, 단일 후보(배타) 스테이지의 유일한 카드에 ★가 붙으면
		# "고를 게 없는데 추천"이라는 모순(수용률 집계 제외와 같은 기준, 2026-08-14).
		var b: Button = MapPieces.choice(route, id == recommended_id and recommended_reason != "", id == rival_rec_id and rival_rec_id != "", Vector2(w, at.size.y), tight)
		b.position = Vector2(x, at.position.y).round()
		x += w + gap
		b.pressed.connect(_on_button_pressed.bind(i))
		b.focus_entered.connect(_on_focus.bind(i))
		b.mouse_entered.connect(_on_focus.bind(i))
		UiKit.hover_focus(b, GameState.INPUT_LOCKOUT_DURATION)
		page.add_child(b)
		MapPieces.settle(b)
		buttons[i] = b
		ring.append(b)
	UiKit.ring_focus(ring, false)
	UiKit.ring_focus(ring)               # 위아래 화살표를 눌러도 옆 카드로 간다

func _build_hint(at: Rect2) -> void:
	_hint = UiHint.of("", 0.5, UiKit.NOTE)
	_hint.position = at.position
	_hint.size.x = at.size.x
	_hint.visible = not OrientationGuard.is_touch_device()
	page.add_child(_hint)
	_refresh_hint()

# ── 가리키는 방의 설명 ────────────────────────────────────

func _build_panel(at: Rect2) -> void:
	_pad = Vector2.ZERO
	panel = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.position = at.position
	panel.size = at.size
	panel.custom_minimum_size = at.size
	page.add_child(panel)
	detail = null
	_loud = -1
	_talls.clear()

func _on_input_kind_changed(_kind: String) -> void:
	_refresh_hint()

func _refresh_hint() -> void:
	if _hint == null or not is_instance_valid(_hint):
		return
	_hint.text = GameState.hint(
		"←/→ : 이동   ENTER : 선택",
		"D-Pad/스틱 : 이동   A : 선택")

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

# 단면의 방에 손이 닿으면 그 방의 카드를 고른다.
func _on_room(idx: int) -> void:
	if idx < buttons.size():
		(buttons[idx] as Button).grab_focus()

func _refresh() -> void:
	if hovered_idx < 0 or hovered_idx >= pool.size() or way == null:
		return
	for i in buttons.size():
		var on: bool = i == hovered_idx
		MapPieces.light(buttons[i] as Button, on)
		(spots[i] as MapPieces.Spot).set_lit(on)
		art.light(str((pool[i] as Dictionary).get("id", "")), "on" if on else "open")
	way.lead(_ways[hovered_idx] if hovered_idx < _ways.size() else PackedVector2Array())
	# 자리를 넘치면 글자를 줄이기 전에 글을 줄인다. 틈과 얼굴이 작아지고, 위험의 풀이가 빠지고(칸은 카드에 있다), 방의 설명이 빠진다.
	# 폰은 글자가 이미 작고 단추가 하나 더 있어서 풀이부터 뺀다. 이름과 누가 하는 말인지는 끝까지 남는다.
	# 차례대로 글자, 묶음 속의 틈, 묶음 사이의 틈, tell, shy.
	var steps: Array = [[UiKit.BODY, 8, 24, 3, 0], [UiKit.BODY, 8, 16, 3, 1], [UiKit.BODY, 7, 14, 2, 1], [UiKit.BODY, 7, 14, 1, 1], [UiKit.NOTE, 8, 22, 3, 0],
		[UiKit.NOTE, 6, 14, 3, 1], [UiKit.NOTE, 5, 10, 2, 1], [UiKit.NOTE, 4, 8, 2, 2], [UiKit.NOTE, 3, 6, 1, 2], [UiKit.NOTE, 2, 4, 0, 2]]
	if _tight():
		steps = [[UiKit.NOTE, 6, 14, 3, 0], [UiKit.NOTE, 6, 14, 2, 0], [UiKit.NOTE, 6, 14, 1, 0], [UiKit.NOTE, 5, 10, 1, 1], [UiKit.NOTE, 4, 8, 1, 2], [UiKit.NOTE, 2, 4, 0, 2]]
	if _loud < 0:
		_loud = _voice_size(steps)
	for step in steps:
		var k: Array = step
		_fill_panel(hovered_idx, k)
		if detail.get_combined_minimum_size().y <= _panel_room():
			_level(int(k[0]), int(k[1]), int(k[3]))
			break

# 점 글씨는 한 단계 크게 적어야 점이 또렷하다. 후보 가운데 하나라도 방의 설명을 빼야 들어간다면 모두 본문과 같은 크기로 적는다.
# 카드를 옮겨 갈 때 글씨가 커졌다 작아졌다 하지 않게 하려는 것이다.
func _voice_size(steps: Array) -> int:
	var base: int = int(steps[0][0])
	_loud = UiKit.SAID if base == UiKit.BODY else UiKit.BODY
	for i in pool.size():
		var fits: bool = false
		for step in steps:
			var k: Array = step
			if fits or int(k[0]) != base or int(k[3]) < 3:
				continue
			_fill_panel(i, k)
			fits = detail.get_combined_minimum_size().y <= _panel_room()
		if not fits:
			return base
	return _loud

# 글과 단추가 쓸 수 있는 높이.
func _panel_room() -> float:
	return panel.custom_minimum_size.y - _pad.y * 2.0

# 카드를 옮겨 가며 견줄 때 VEIL 의 창이 오르내리지 않게, 후보 가운데 설명이 가장 긴 방에 맞춰 창의 자리를 잡는다. 틈이 휑하게 벌어지지는 않게 한다.
func _level(fs: int, gap: int, tell: int) -> void:
	if pool.size() > 3:
		return
	var key: String = "%d %d %d" % [fs, gap, tell]
	if not _talls.has(key):
		var tall: float = 0.0
		for r in pool:
			var b: VBoxContainer = _brief_of(r, fs, gap, tell)
			panel.add_child(b)
			tall = maxf(tall, b.get_combined_minimum_size().y)
			panel.remove_child(b)
			b.queue_free()
		_talls[key] = tall
	var spare: float = _panel_room() - detail.get_combined_minimum_size().y
	_lead.custom_minimum_size.y += clampf(float(_talls[key]) - (detail.get_child(0) as Control).get_combined_minimum_size().y, 0.0, minf(spare, 56.0))

# 방, VEIL, 정체 모를 목소리의 세 묶음. 묶음 속은 가깝게, 묶음 사이는 멀게 둔다.
# tell 은 풀이를 몇이나 적는지다. 3 은 방의 설명과 위험과 보상, 2 는 위험을 빼고, 1 은 보상만, 0 은 없음.
# shy 는 얼굴이 비켜선 정도다. 0 은 제 크기, 1 은 작게, 2 는 이름만.
func _fill_panel(idx: int, step: Array) -> void:
	var fs: int = int(step[0])
	var gap: int = int(step[1])
	var apart: int = int(step[2])
	var tell: int = int(step[3])
	var shy: int = int(step[4])
	var loud: int = _loud      # 점 글씨는 더 줄이지 않는다. 자리가 모자라면 방의 풀이가 먼저 빠진다
	if detail != null:
		panel.remove_child(detail)
		detail.queue_free()
	var w: float = _panel_width()
	var route: Dictionary = pool[idx]
	detail = UiKit.column(0)
	panel.add_child(detail)
	detail.add_child(_brief_of(route, fs, gap, tell))
	_lead = UiKit.gap(float(apart))
	detail.add_child(_lead)
	_add_veil(route, fs, loud, w, shy)
	if route.get("id", "") == rival_rec_id and rival_rec_line != "":
		detail.add_child(UiKit.gap(minf(10.0, float(apart))))
		_add_rival(loud, w, shy)
	var push: Control = UiKit.gap(0.0)
	push.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_child(push)
	if OrientationGuard.is_touch_device():
		detail.add_child(UiKit.gap(float(gap) + 2.0))
		var go: Button = UiKit.button("이 길로 가기", UiKit.NORMAL, UiKit.BODY, w)
		go.focus_mode = Control.FOCUS_NONE
		go.pressed.connect(func() -> void: _on_button_pressed(hovered_idx))
		detail.add_child(go)

func _panel_width() -> float:
	return panel.custom_minimum_size.x - _pad.x * 2.0

# 그 방의 이름과 설명과 적.
func _brief_of(route: Dictionary, fs: int, gap: int, tell: int) -> VBoxContainer:
	var w: float = _panel_width()
	var hidden: bool = bool(route.get("hidden", false))
	var dare: bool = bool(route.get("challenge", false))
	var v: VBoxContainer = UiKit.column(gap)
	v.add_child(UiKit.label(UiKit.plain(str(route.get("name", "?"))), UiKit.HEAD if not _tight() else UiKit.BODY, UiKit.TEXT, 1))
	# 맵 소개(존재 이유), 이 장소가 *무엇인가*. veil_comment(전술 "어떻게")와 다른 축이라 중복 아님.
	var lore: String = UiKit.plain(str(route.get("description", "")))
	if lore != "" and tell >= 2:
		v.add_child(_say(lore, fs, UiKit.SOFT, w))
	# 위험이 세 칸이면 무엇이 달라지는지. 어느 길이나 세 칸이면 견줄 것이 없으므로 적지 않는다.
	var alike: bool = pool.all(func(r: Dictionary) -> bool: return int(r.get("risk", 0)) == int(route.get("risk", 0)))
	if int(route.get("risk", 0)) >= 3 and not alike and not hidden and not dare and tell >= 3:
		v.add_child(_say("적이 더 자주 쏘지만, 쓰러뜨리면 경험치를 더 줍니다.", fs, UiKit.TEXT, w, true))
	# 경험치 보상은 카드에 적힌 낱말로 충분하다. 낱말만으로 무엇을 받는지 모르는 것만 풀어 적는다.
	var gain: String = str({
		"record": "클리어하면 체력을 한 칸 회복합니다. 체력이 가득하면 대신 경험치를 받습니다.",
		"recon": "클리어하면 다음 스테이지에서 숨은 레버와 보급품이 표시됩니다.",
	}.get(str(route.get("reward_type", "")), "")) if not dare else "제한 시간 안에 나오면 경험치를 더 받습니다."
	if gain != "" and not hidden and tell >= 1:
		v.add_child(_say(gain, fs, UiKit.TEXT, w, true))
	# hidden(???)/challenge 맵은 적 데이터가 특수하니 생략.
	if not hidden and not dare:
		_add_enemies(v, str(route.get("id", "")), fs, w)
	return v

# apart 를 주면 다른 말에서도 문장마다 줄을 나눈다. 한국어는 언제나 뜻이 끊기는 자리에서 나눈다.
func _say(body: String, fs: int, col: Color, w: float, apart: bool = false, ink: int = 0) -> Label:
	var said: String = UiKit.by_sentence(body, fs, w - 2.0, ink) if ink != 0 else (UiKit.break_sentence(body, fs, w) if apart and Loc.lang != "ko" else MapPieces.fold(body, fs, w))
	var l: Label = UiKit.para(said, fs, col, w, ink)
	l.add_theme_constant_override("line_spacing", 3)
	return l

# 본 적(seen_enemies)은 그림, 미확인은 ?(발견 루프 존중).
func _add_enemies(into: VBoxContainer, route_id: String, fs: int, w: float) -> void:
	var kinds: Array = _route_enemy_kinds(route_id)
	if kinds.is_empty():
		return
	var row: HBoxContainer = UiKit.row(6)
	var l: Label = UiKit.label("적", fs, UiKit.SOFT)
	l.custom_minimum_size.x = UiKit.text_width("적", fs) + 6.0
	row.add_child(l)
	# 가장 많은 방(데이터센터)의 여덟 종류까지 한 줄로 들어가게 줄인다.
	var room: float = w - l.custom_minimum_size.x - 6.0 * float(kinds.size())
	var s: float = minf(44.0 if not _tight() else 30.0, floorf(room / float(kinds.size())))
	for k in kinds:
		var ic := EnemyIcon.new()
		ic.enemy_id = str(k) if str(k) in GameState.seen_enemies else ""
		ic.custom_minimum_size = Vector2(s, s)
		row.add_child(ic)
	into.add_child(row)

# VEIL 과 라이벌의 말은 화면에 적힌 글이 아니라 요원의 바이저에 뜬 말이다. 저마다 제 창을 가진다.
# 추천하는 길에서는 추천하는 까닭을, 다른 길에서는 그 방을 두고 하는 말을 VEIL 이 직접 한다. 그 길을 고르면 신뢰가 어떻게 되는지는 금을 긋고 그 밑에 적는다.
func _add_veil(route: Dictionary, fs: int, loud: int, w: float, shy: int) -> void:
	var tight: bool = _tight()
	var tone: Color = GameState.veil_tone_color()
	var picked: bool = route.get("id", "") == recommended_id and recommended_reason != ""
	var pad: Vector2 = _pane_pad()
	var into: VBoxContainer = _pane(tone, pad, false)
	into.add_theme_constant_override("separation", 9 if not tight else 5)
	var room: float = w - pad.x * 2.0
	var r: HBoxContainer = UiKit.row(UiKit.S3)
	into.add_child(r)
	var f: float = float(([80.0 if loud == UiKit.BODY else 64.0, 56.0, 0.0] if not tight else [54.0, 38.0, 0.0])[shy])      # 글씨가 크면 얼굴이 자리를 내준다
	if f > 0.0:
		r.add_child(UiKit.face("veil", f))
		room -= f + float(UiKit.S3)
	var said: VBoxContainer = UiKit.column(UiKit.S1 if not tight else 1)
	said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(said)
	var head: HBoxContainer = UiKit.row(UiKit.S2)
	head.custom_minimum_size.x = room
	said.add_child(head)
	head.add_child(UiKit.label("VEIL", loud, tone, UiKit.SAY))
	if not GameState.held.is_empty():
		var push: Control = UiKit.gap(0.0)
		push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(push)
		head.add_child(UiKit.label("맡긴 장치", UiKit.NOTE, UiKit.SOFT))
		head.add_child(UiMark.devices(13.0, UiKit.VEIL))
	# 어투 밴드 스윕(2026-08-21): 기본 = 중립 보고체, warm 밴드는 _warm 변형(없으면 기본).
	var line: String = recommended_reason if picked else VeilDialogue.banded(str(route.get("veil_comment", "")), str(route.get("veil_comment_warm", "")))
	said.add_child(_say(UiKit.plain(line), loud, tone.lerp(UiKit.TEXT, 0.25), room, false, UiKit.SAY))
	# 막 끝에서 맡기거나 끊은 바로 다음의 지도에서만, 그것이 어디에 쓰이는지 적는다.
	if not GameState.held.is_empty() and GameState.current_stage in ([2] if GameState.story_mode else [GameState.act_start_stage(1), GameState.act_start_stage(2)]):
		var seam := ColorRect.new()
		seam.color = Color(tone.r, tone.g, tone.b, 0.22)
		seam.custom_minimum_size.y = 1.0
		seam.mouse_filter = Control.MOUSE_FILTER_IGNORE
		into.add_child(seam)
		into.add_child(_say("맡긴 장치가 많은지\n끊은 장치가 많은지에 따라 결말이 달라집니다.", fs, UiKit.SOFT, w - pad.x * 2.0))

# 상충 추천, 화자 ?와 보라색이 이미 말한다. 화자 이름을 풀어 쓰지 않는다.
func _add_rival(fs: int, w: float, shy: int) -> void:
	var tight: bool = _tight()
	var pad: Vector2 = _pane_pad()
	var row: HBoxContainer = UiKit.row(UiKit.S3)
	var g: float = float(([56.0, 44.0, 26.0] if not tight else [40.0, 34.0, 22.0])[shy])
	var ask: float = roundf(g * 0.36) if shy < 2 else 18.0
	var q: UiMark = UiMark.of("unknown", ask, UiKit.RIVAL)
	if shy < 2:
		q.size = Vector2(ask, ask)
		q.position = Vector2((g - ask) * 0.5, g * 0.55 - ask * 0.5)      # 두건의 텅 빈 얼굴 속
		var hid: Control = UiKit.face("rival_hidden", g)
		hid.add_child(q)
		row.add_child(hid)
	else:
		q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(q)
		g = ask
	var say: Label = _say(UiKit.plain(rival_rec_line), fs, UiKit.RIVAL, w - pad.x * 2.0 - g - float(UiKit.S3), false, UiKit.OLD)
	say.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(say)
	_pane(UiKit.RIVAL, pad, true).add_child(row)

func _pane_pad() -> Vector2:
	return Vector2(14.0, 12.0) if not _tight() else Vector2(10.0, 7.0)

# 설명 밑에 뜨는 작은 바이저 창. 말을 담을 묶음을 돌려준다.
func _pane(tone: Color, pad: Vector2, stolen: bool) -> VBoxContainer:
	var p: VisorPane = VisorPane.small(tone, pad.x, pad.y, stolen)
	p.arm = 0.7
	detail.add_child(p)
	return p.body

# 맵에 등장하는 적 타입(중복 제거, 등장 순서). 방 체인이면 모든 방을 본다.
func _route_enemy_kinds(route_id: String) -> Array:
	return MapData.route_enemy_counts(route_id).keys()

func _input(event: InputEvent) -> void:
	# 일시정지 중엔 SPACE 소비 안 함, 일시정지 메뉴 버튼의 ui_accept(SPACE)를 막지 않게.
	if pause_overlay != null:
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
	if pause_overlay != null:
		return  # 일시정지 중엔 카드 확정 입력 무시(점프/스킵으로 뒤에서 결정되는 사고 방지). 닫는 키는 PausePage 가 받는다.
	# ESC는 최우선, 선택 화면에서도 일시정지 메뉴를 연다(이전엔 ESC가 아무 반응 없었음). P 와 패드 START 도 방에서와 같다.
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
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
