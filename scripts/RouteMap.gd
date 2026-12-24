extends Control

# 경로 지도. 시설을 옆에서 자른 단면 위에 이번에 고를 수 있는 방만 불이 켜진다.
#   방(MapPieces.Spot)  원 테두리 색 = 위험도, 원 안의 도형 = 보상 종류, 이름 옆 별 = VEIL 추천, 물음표 = 정체를 숨긴 추천
#   오른쪽 판            지금 가리키는 방의 설명, 위험과 보상, 적, 권장 스킬, VEIL 의 말
#   아래 줄(Strip)       지나온 단계와 남은 단계
# 그림은 RouteMapArt 와 MapRooms 가 맡는다. 화면 크기가 바뀌면 _layout 이 전부 다시 놓는다.

const PANEL_W: float = 360.0
const SPOT_R: float = 24.0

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
var buttons: Array = []
var art: RouteMapArt = null
var page: Control = null
var lines: MapPieces.Lines = null
var strip: MapPieces.Strip = null
var detail: VBoxContainer = null
var panel: PanelContainer = null
var _pad: Vector2 = Vector2.ZERO     # 설명 판의 안쪽 여백
var _hint: UiHint = null
var _hint_tw: Tween = null
var _legend: Control = null          # 안내 왼쪽의 기호 설명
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
	var rec: Dictionary = RouteData.choose_veil_recommendation_with_reason(pool)
	recommended_id = str(rec.get("id", ""))
	recommended_reason = str(rec.get("reason", ""))
	_setup_rival_lure()
	art = RouteMapArt.new(_zone(), _exit_id(), _guest_id())
	add_child(art)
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
	return size.y < 600.0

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
	var pw: float = PANEL_W if not _tight() else 316.0
	var room: float = size.x - pw - 16.0
	art.fit_width(room / art.zoom())
	_build_header(room)
	_build_map()
	_build_foot(room)
	_build_panel(pw)
	_refresh()
	if had_focus:
		UiKit.focus_soon(buttons[hovered_idx] as Button)

func _build_header(room: float) -> void:
	var tight: bool = _tight()
	var v: VBoxContainer = UiKit.column(UiKit.S1)
	v.position = Vector2(28.0 if not tight else 18.0, 16.0 if not tight else 8.0)
	page.add_child(v)
	var top: HBoxContainer = UiKit.row(UiKit.S4)
	v.add_child(top)
	var title: Label = UiKit.label("루트 선택", UiKit.DISPLAY if not tight else UiKit.HEAD, UiKit.TEXT, 1)
	top.add_child(title)
	# 표시용 총계(displayed_total_stages), 막1~3 동안 "9"로 보여 막4/5 확장을 숨긴다(반전 공개).
	var stage: Label = UiKit.label("STAGE %d / %d" % [GameState.current_stage + 1, GameState.displayed_total_stages()], UiKit.BODY if not tight else UiKit.NOTE, UiKit.SOFT, 1)
	stage.size_flags_vertical = Control.SIZE_SHRINK_END
	stage.custom_minimum_size.y = 31.0 if not tight else 23.0
	top.add_child(stage)
	# 게이지 = 추천 수용률(엔딩 신뢰 축과 동일 지표, 2026-08-14 통일)이라 문구도 오르내림을 그대로 말한다.
	var trust: HBoxContainer = UiKit.row(UiKit.S2 + 2)
	v.add_child(trust)
	var tone: Color = GameState.veil_tone_color()
	var fs: int = UiKit.read_size(tight)
	trust.add_child(UiKit.label("VEIL 신뢰", fs, tone, 1))
	trust.add_child(UiMark.gauge("trust", GameState.veil_trust_gauge_dots().count("●"), 5, fs - 2.0, tone))
	var note: Label = UiKit.label("추천한 길로 가면 오르고, 다른 길로 가면 내려갑니다. 결말도 달라집니다.", fs, UiKit.SOFT)
	trust.add_child(note)
	UiKit.fit(trust, room - 40.0)

func _build_map() -> void:
	lines = MapPieces.Lines.new()
	lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(lines)
	var tight: bool = _tight()
	var fs: int = UiKit.BODY if not tight else UiKit.NOTE
	var r: float = SPOT_R * art.zoom()
	# 지나온 방에는 이름만 남긴다.
	var last: Vector2 = Vector2.ZERO
	var walked: PackedVector2Array = PackedVector2Array()
	var tags: Array = []
	for id in GameState.route_history:
		var rid: String = str(id)
		if MapRooms.zone_of(rid) != art.zone or not MapRooms.PLACES.has(rid):
			continue
		var box: Rect2 = art.rect_on_screen(rid)
		art.light(rid, "past", 0.0)
		last = Vector2(box.position.x + r + 10.0, box.end.y - r - 10.0)
		walked.append(last)
		var l: Label = UiKit.ground(UiKit.label(UiKit.plain(RouteData.name_for_id(rid)), UiKit.NOTE, UiKit.SOFT), 6, 0.9)
		page.add_child(l)
		l.reset_size()
		tags.append([l, last])
	var start: Vector2 = art.at([Vector2(-6.0, 226.0), Vector2(-4.0, 226.0), Vector2(0.0, 176.0), Vector2(197.0, 2.0)][art.zone])
	if walked.is_empty():
		last = start
	else:
		walked.insert(0, start)
	lines.past = walked
	lines.here = last
	lines.tone = GameState.veil_tone_color()
	buttons.clear()
	for i in pool.size():
		var route: Dictionary = pool[i]
		var id: String = str(route.get("id", ""))
		var b := MapPieces.Spot.new()
		var box: Rect2 = art.rect_on_screen(id)
		b.position = box.position.round()
		b.size = box.size.round()
		var hidden: bool = bool(route.get("hidden", false))
		var marks: Array = []
		# ★는 진짜 추천(사유 있음)일 때만, 단일 후보(배타) 스테이지의 유일한 카드에 ★가 붙으면
		# "고를 게 없는데 추천"이라는 모순(수용률 집계 제외와 같은 기준, 2026-08-14).
		if id == recommended_id and recommended_reason != "":
			marks.append(["star", UiKit.VEIL])
		if id == rival_rec_id and rival_rec_id != "":
			marks.append(["unknown", UiKit.RIVAL])   # §4 상충 추천, 정체 불명의 별도 표
		b.setup(UiKit.plain(str(route.get("name", "?"))), 0 if hidden else int(route.get("risk", 0)),
			"unknown" if hidden else _reward_mark(str(route.get("reward_type", ""))), fs, r, marks,
			"도전" if bool(route.get("challenge", false)) else "")
		b.pressed.connect(_on_button_pressed.bind(i))
		b.focus_entered.connect(_on_focus.bind(i))
		b.mouse_entered.connect(_on_focus.bind(i))
		UiKit.hover_focus(b, GameState.INPUT_LOCKOUT_DURATION)
		page.add_child(b)
		buttons.append(b)
		art.light(id, "open", 0.0)
	_draw_ways(last)
	for t in tags:
		_seat_tag(t[0], t[1])
	_wire_focus()

# 지나온 방의 이름은 길과 겹치지 않는 쪽에 앉힌다.
func _seat_tag(l: Label, at: Vector2) -> void:
	var best: Vector2 = at
	var best_hits: int = 9999
	for off in [Vector2(12.0, -l.size.y - 4.0), Vector2(12.0, 4.0), Vector2(14.0, -l.size.y * 0.5), Vector2(-l.size.x * 0.5, -l.size.y - 12.0), Vector2(-l.size.x * 0.5, 12.0)]:
		var pos: Vector2 = at + (off as Vector2)
		var box: Rect2 = Rect2(pos, l.size).grow(2.0)
		var hits: int = 0 if pos.x > 4.0 else 40
		for w in lines.ways:
			for q in (w["pts"] as PackedVector2Array):
				hits += 1 if box.has_point(q) else 0
		for k in range(0, lines.past.size() - 1):
			for j in 25:
				hits += 1 if box.has_point(lines.past[k].lerp(lines.past[k + 1], j / 24.0)) else 0
		if hits < best_hits:
			best_hits = hits
			best = pos
	l.position = best.round()

func _reward_mark(t: String) -> String:
	return str({"xp": "xp", "record": "heal", "recon": "recon"}.get(t, "exit"))

# 지금 자리에서 방마다 길을 하나씩 긋는다. 한 점에서 나온 곧은 선은 서로 만나지 않는다.
# 다른 후보의 방을 가로지르면 옆으로 휘어 비켜 간다.
func _draw_ways(from: Vector2) -> void:
	var ways: Array = []
	for i in buttons.size():
		var to: Vector2 = (buttons[i] as MapPieces.Spot).port()
		var best: PackedVector2Array = PackedVector2Array()
		var best_cost: float = INF
		for bend in [0.0, 46.0, -46.0, 92.0, -92.0, 150.0, -150.0]:
			var pts: PackedVector2Array = _bow(from, to, float(bend) * art.unit())
			var cost: float = absf(float(bend)) * 0.02
			for k in buttons.size():
				if k == i:
					continue
				var o: Button = buttons[k]
				var box: Rect2 = Rect2(o.position, o.size).grow(4.0)
				for q in pts:
					if box.has_point(q):
						cost += 4.0
			for w in ways:
				if _crosses(pts, w["pts"]):
					cost += 40.0
			if cost < best_cost:
				best_cost = cost
				best = pts
		ways.append({"pts": best, "on": false})
	lines.ways = ways

func _bow(a: Vector2, b: Vector2, bend: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	var d: Vector2 = (b - a).normalized()
	var c: Vector2 = (a + b) * 0.5 + d.orthogonal() * bend * 2.0
	var end: Vector2 = b - (b - c).normalized() * (SPOT_R * art.zoom() + 3.0)
	for k in 25:
		var t: float = float(k) / 24.0
		pts.append(a.lerp(c, t).lerp(c.lerp(end, t), t))
	return pts

func _crosses(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for i in range(2, a.size() - 1):
		for j in range(2, b.size() - 1):
			if Geometry2D.segment_intersects_segment(a[i], a[i + 1], b[j], b[j + 1]) != null:
				return true
	return false

# 좌우는 화면에 놓인 차례대로 돌고, 위아래는 가장 가까운 방으로 간다.
func _wire_focus() -> void:
	var order: Array = buttons.duplicate()
	order.sort_custom(func(a: Button, b: Button) -> bool: return a.position.x + a.position.y * 0.01 < b.position.x + b.position.y * 0.01)
	UiKit.ring_focus(order, false)
	for b in buttons:
		var me: Button = b
		for up in [true, false]:
			var best: Button = null
			var best_d: float = INF
			for o in buttons:
				var other: Button = o
				var d: Vector2 = other.get_rect().get_center() - me.get_rect().get_center()
				if other == me or (d.y >= -4.0 if up else d.y <= 4.0):
					continue
				var far: float = absf(d.y) + absf(d.x) * 0.5
				if far < best_d:
					best_d = far
					best = other
			var path: NodePath = me.get_path_to(best) if best != null else NodePath(".")
			if up:
				me.focus_neighbor_top = path
			else:
				me.focus_neighbor_bottom = path

func _build_foot(room: float) -> void:
	var tight: bool = _tight()
	var x: float = 20.0 if not tight else 12.0
	strip = MapPieces.Strip.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var total: int = GameState.effective_total_stages()
	var shown: int = total
	# 반전 공개(사용자 제안 2026-08-10), 막1~3 동안은 막3 끝(9단계)까지만 그린다. 막4 진입부터 확장 구간이 드러난다.
	if not GameState.story_mode:
		strip.ext_start = GameState.stages_through_act3()
		if GameState.current_stage < strip.ext_start:
			shown = mini(strip.ext_start, total)
	for i in shown:
		if i < GameState.current_stage:
			strip.names.append(UiKit.plain(RouteData.name_for_id(str(GameState.route_history[i]))) if i < GameState.route_history.size() else "")
		else:
			strip.names.append("지금" if i == GameState.current_stage else "?")
	strip.cur = GameState.current_stage
	strip.tone = GameState.veil_tone_color()
	var zig: bool = (room - x * 2.0) / maxf(1.0, shown) < 88.0
	var h: float = 60.0 if zig else 36.0
	var legend_y: float = size.y - (31.0 if not tight else 26.0)
	strip.position = Vector2(x, legend_y - h - (6.0 if not tight else 0.0))
	strip.size = Vector2(room - x * 2.0, h)
	page.add_child(strip)
	if _reveal:
		_reveal = false
		strip.fade = 0.0
		var tw: Tween = strip.create_tween()
		tw.tween_method(_fade_strip, 0.0, 1.0, 1.1).set_delay(0.55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var leg: HBoxContainer = UiKit.row(UiKit.S4)
	leg.position = Vector2(x + 8.0, legend_y)
	page.add_child(leg)
	_legend = leg
	var a: HBoxContainer = UiKit.row(5)
	for k in [1, 2, 3]:
		a.add_child(UiMark.of("ring", 18.0, UiKit.RISK[k]))
	a.add_child(UiKit.label("위험도 (높을수록 경험치를 더 받음)", UiKit.NOTE, UiKit.SOFT))
	leg.add_child(a)
	var b: HBoxContainer = UiKit.row(5)
	for k in ["xp", "heal", "recon"]:
		b.add_child(UiMark.of(str(k), 14.0, UiKit.TEXT))
	b.add_child(UiKit.label("보상 종류", UiKit.NOTE, UiKit.SOFT))
	leg.add_child(b)
	var c: HBoxContainer = UiKit.row(5)
	c.add_child(UiMark.of("unknown", 15.0, UiKit.TEXT))
	c.add_child(UiKit.label("아직 모름", UiKit.NOTE, UiKit.SOFT))
	leg.add_child(c)
	_hint = UiHint.of("", 1.0, UiKit.NOTE)
	_hint.position = Vector2(room * 0.5, legend_y - 2.0)
	_hint.size.x = room * 0.5 - x - 4.0
	_hint.visible = not OrientationGuard.is_touch_device()
	page.add_child(_hint)
	_refresh_hint()
	UiKit.fit(leg, room - x * 2.0 - 24.0 - (_hint.natural_width() if _hint.visible else 0.0))

func _fade_strip(v: float) -> void:
	if strip != null and is_instance_valid(strip):
		strip.fade = v
		strip.queue_redraw()

# ── 오른쪽 설명 판 ────────────────────────────────────────

func _build_panel(pw: float) -> void:
	var tight: bool = _tight()
	var m: float = 14.0 if not tight else 8.0
	_pad = UiKit.inset(20.0, 18.0) if not tight else UiKit.inset(14.0, 12.0)
	panel = UiKit.panel(_pad.x, _pad.y)
	panel.position = Vector2(size.x - pw - m, m)
	panel.size = Vector2(pw, size.y - m * 2.0)
	panel.custom_minimum_size = panel.size
	page.add_child(panel)
	detail = null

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
	_hint.pivot_offset = Vector2(_hint.size.x, _hint.size.y * 0.5)
	_hint.scale = Vector2(1.5, 1.5)
	# 글이 긴 말에서는 커진 줄이 왼쪽 기호 설명을 덮는다. 줄이 제 크기로 돌아올 때까지 설명이 물러나 있는다.
	_legend.modulate.a = 0.0
	_hint_tw = _hint.create_tween()
	_hint_tw.tween_property(_hint, "scale", Vector2.ONE, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_hint_tw.parallel().tween_property(_legend, "modulate:a", 1.0, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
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
	RoomPages.want(RoomPages.needs(str((pool[idx] as Dictionary).get("id", "")), 0))   # 고를지도 모르는 방의 그림을 미리 받는다(웹)
	_refresh()

func _refresh() -> void:
	if hovered_idx < 0 or hovered_idx >= pool.size() or lines == null:
		return
	for i in buttons.size():
		(buttons[i] as MapPieces.Spot).set_lit(i == hovered_idx)
		art.light(str((pool[i] as Dictionary).get("id", "")), "on" if i == hovered_idx else "open")
		(lines.ways[i] as Dictionary)["on"] = i == hovered_idx
	# 글이 유난히 길어 판을 넘치면 글자를 한 단계 줄이고, 줄 사이를 좁히고, 말하는 이의 얼굴을 줄인다. 그래도 넘치면
	# 위험도의 풀이를 빼고(고위험이라는 말은 남는다), 얼굴을 빼고(이름은 남는다), 마지막에는 보상의 풀이와 권장 스킬의 머리말을 뺀다
	# (보상과 스킬의 이름은 남는다).
	# 폰은 단추가 하나 더 있고 VEIL 과 라이벌이 함께 말하는 길도 있어 넘치기 쉽다.
	var gap: int = UiKit.S2 + 2 if not _tight() else 6
	for way in [[UiKit.read_size(_tight()), gap, 2, 0], [UiKit.NOTE, gap, 2, 0], [UiKit.NOTE, 2, 2, 0],
			[UiKit.NOTE, 2, 2, 1], [UiKit.NOTE, 2, 1, 1], [UiKit.NOTE, 2, 1, 2], [UiKit.NOTE, 2, 0, 2]]:
		var w: Array = way
		_fill_panel(int(w[0]), int(w[1]), int(w[2]), int(w[3]))
		if detail.get_combined_minimum_size().y <= _panel_room():
			break

# 설명 판에서 글과 단추가 쓸 수 있는 높이.
func _panel_room() -> float:
	return panel.custom_minimum_size.y - _pad.y * 2.0

# tell 은 풀이를 몇이나 적는지다. 2 는 위험과 보상, 1 은 보상만, 0 은 없음.
# shy 는 얼굴이 비켜선 정도다. 0 은 제 크기, 1 은 작게, 2 는 이름만.
func _fill_panel(fs: int, gap: int, tell: int, shy: int) -> void:
	if detail != null:
		panel.remove_child(detail)
		detail.queue_free()
	var tight: bool = _tight()
	var w: float = panel.custom_minimum_size.x - _pad.x * 2.0
	var route: Dictionary = pool[hovered_idx]
	var hidden: bool = bool(route.get("hidden", false))
	detail = UiKit.column(gap)
	panel.add_child(detail)
	detail.add_child(UiKit.label(UiKit.plain(str(route.get("name", "?"))), UiKit.HEAD if not tight else UiKit.BODY, UiKit.TEXT, 1))
	# 맵 소개(존재 이유), 이 장소가 *무엇인가*. veil_comment(전술 "어떻게")와 다른 축이라 중복 아님.
	var lore: String = UiKit.plain(str(route.get("description", "")))
	if lore != "":
		detail.add_child(_say(lore, fs, UiKit.SOFT, w))
	detail.add_child(UiKit.divider())
	var risk: int = int(route.get("risk", 0))
	var r1: HBoxContainer = UiKit.row(UiKit.S3)
	r1.add_child(_head("위험", tight))
	if hidden:
		r1.add_child(UiMark.of("unknown", 18.0, UiKit.TEXT))
	else:
		r1.add_child(UiMark.gauge("risk", risk, 3, 15.0, UiKit.RISK[clampi(risk, 0, 3)]))
		if risk >= 3:
			r1.add_child(UiKit.label("고위험", UiKit.read_size(tight), UiKit.DANGER, 1))
	detail.add_child(r1)
	if risk >= 3 and not hidden and tell == 2:
		detail.add_child(_say(UiKit.break_sentence("적이 더 자주 쏩니다. 대신 경험치를 더 받습니다.", fs, w), fs, UiKit.SOFT, w))
	# 보상 축 개편(2026-08-19): 양 게이지 대신 종류 라벨과 효과 설명. 클리어 경험치는 위험도가 담당.
	# 마지막 탈출로는 보상이 없어 줄을 두지 않는다.
	var kind: String = str(route.get("reward_type", ""))
	var r2: HBoxContainer = UiKit.row(UiKit.S3)
	r2.visible = hidden or kind != ""
	r2.add_child(_head("보상", tight))
	if hidden:
		r2.add_child(UiMark.of("unknown", 18.0, UiKit.TEXT))
	else:
		r2.add_child(UiMark.of(_reward_mark(kind), 18.0, {"xp": UiKit.XP, "record": UiKit.HEAL, "recon": UiKit.RECON}.get(kind, UiKit.TEXT)))
		r2.add_child(UiKit.label(RouteData.reward_type_label(kind), UiKit.read_size(tight), UiKit.TEXT, 1))
	detail.add_child(r2)
	var gain: String = str({
		"xp": "클리어하면 경험치를 더 받습니다.",
		"record": "클리어하면 체력을 한 칸 회복합니다. 체력이 가득하면 대신 경험치를 받습니다.",
		"recon": "클리어하면 다음 스테이지에서 숨은 레버와 보급품이 표시됩니다.",
	}.get(kind, ""))
	if gain != "" and not hidden and tell >= 1:
		detail.add_child(_say(UiKit.break_sentence(gain, fs, w), fs, UiKit.SOFT, w))
	# 적 아이콘과 권장 스킬, hidden(???)/challenge 맵은 적 데이터가 특수하니 생략.
	if not hidden and not bool(route.get("challenge", false)):
		_add_enemies(str(route.get("id", "")), tight)
		_add_skill(str(route.get("id", "")), tight, tell >= 1)
	var push := Control.new()
	push.size_flags_vertical = Control.SIZE_EXPAND_FILL
	push.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail.add_child(push)
	if not UiKit.steel():
		detail.add_child(UiKit.divider())     # 바이저 창은 그 자체로 갈라져 보인다
	_add_voices(route, UiKit.read_size(tight) if fs != UiKit.NOTE else fs, w, shy)
	if OrientationGuard.is_touch_device():
		var go: Button = UiKit.button("이 길로 가기", UiKit.NORMAL, UiKit.BODY, w)
		go.focus_mode = Control.FOCUS_NONE
		go.pressed.connect(func() -> void: _on_button_pressed(hovered_idx))
		detail.add_child(go)

func _head(body: String, tight: bool) -> Label:
	var l: Label = UiKit.label(body, UiKit.read_size(tight), UiKit.TEXT, 1)
	return l

func _say(body: String, fs: int, col: Color, w: float) -> Label:
	var l: Label = UiKit.para(body, fs, col, w)
	l.add_theme_constant_override("line_spacing", 3)
	return l

# 본 적(seen_enemies)은 그림, 미확인은 ?(발견 루프 존중).
func _add_enemies(route_id: String, tight: bool) -> void:
	var kinds: Array = _route_enemy_kinds(route_id)
	if kinds.is_empty():
		return
	# 가장 많은 방(데이터센터)의 여덟 종류까지 판 너비에 한 줄로 들어가게 줄인다.
	var wide: float = minf(320.0, panel.custom_minimum_size.x - _pad.x * 2.0) if UiKit.steel() else 320.0
	var s: float = minf(38.0 if not tight else 30.0, floorf((wide - float(UiKit.S2) * float(kinds.size() - 1)) / float(kinds.size())))      # 줄은 칸마다 올려 센다
	var row: HBoxContainer = UiKit.row(UiKit.S2)
	for k in kinds:
		var ic := EnemyIcon.new()
		ic.enemy_id = str(k) if str(k) in GameState.seen_enemies else ""
		ic.custom_minimum_size = Vector2(s, s)
		row.add_child(ic)
	detail.add_child(row)

func _add_skill(route_id: String, tight: bool, headed: bool) -> void:
	var rec: Dictionary = _recommended_skill_for_route(route_id)
	if rec.is_empty():
		return
	var sid: String = str(rec.get("skill_id", ""))
	var fam: String = str(SkillTreeData.find_line(sid).get("family", ""))
	var row: HBoxContainer = UiKit.row(UiKit.S3)
	var ic := SkillIcon.new()
	ic.custom_minimum_size = Vector2(46, 46) if not tight else Vector2(36, 36)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.skill_id = sid
	ic.family = fam
	row.add_child(ic)
	var col: VBoxContainer = UiKit.column(0)
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(col)
	if headed:
		col.add_child(UiKit.label("권장 스킬", UiKit.NOTE, UiKit.SOFT))
	var fs: int = UiKit.read_size(tight)
	var what: String = Loc.t(str(_SKILL_DISPLAY.get(sid, sid)))
	var why: String = str(rec.get("enemy", ""))
	var good: String = Loc.t("%s에 강함") % Loc.t(str(_ENEMY_DISPLAY.get(why, why)))
	# 이름이 긴 언어에서는 한 줄에 다 들어가지 않아 판이 화면 밖으로 넓어진다. 그때는 두 줄로 적고, 뒤의 말이 혼자서도 넘치면
	# 글자를 한 단계 줄여 접는다.
	var room: float = panel.custom_minimum_size.x - _pad.x * 2.0 - ic.custom_minimum_size.x - float(UiKit.S3 + UiKit.S2)
	var need: float = UiKit.font(1).get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + UiKit.font(0).get_string_size(good, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var line: BoxContainer = UiKit.row(UiKit.S2) if need <= room else UiKit.column(0)
	col.add_child(line)
	line.add_child(UiKit.label(what, fs, UiKit.on_steel(SkillTreeData.FAMILY_COLORS.get(fam, UiKit.TEXT), 0.18), 1))
	if line is HBoxContainer or UiKit.font(0).get_string_size(good, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= room:
		line.add_child(UiKit.label(good, fs, UiKit.TEXT))
	else:
		line.add_child(UiKit.para(good, UiKit.NOTE, UiKit.TEXT, room))
	detail.add_child(row)

# 추천 맵: 별 + 추천 사유(VEIL이 직접 말로). 비추천 맵: 그 맵 고유 veil_comment.
func _add_voices(route: Dictionary, fs: int, w: float, shy: int) -> void:
	var tone: Color = GameState.veil_tone_color()
	var is_recommended: bool = (route.get("id", "") == recommended_id and recommended_reason != "")
	var lured: bool = route.get("id", "") == rival_rec_id and rival_rec_line != ""
	# VEIL 과 라이벌의 말은 판에 적힌 글이 아니라 요원의 바이저에 뜬 말이다. 저마다 제 창을 가진다.
	var into: VBoxContainer = detail
	var pad: Vector2 = Vector2(12.0, 11.0) if not _tight() else Vector2(10.0, 7.0 if shy < 2 else 5.0)
	if UiKit.steel():
		into = _pane(tone, pad, false)
		w -= pad.x * 2.0
	var head: HBoxContainer = UiKit.row(UiKit.S3)
	var big: bool = not _tight() and not lured
	if shy < 2:
		head.add_child(UiKit.face("veil", (120.0 if big else 56.0) if shy == 0 else (56.0 if big else 36.0)))
	var who: VBoxContainer = UiKit.column(UiKit.S1)
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(who)
	who.add_child(UiKit.label("VEIL", fs, tone, 1))
	if is_recommended:
		var star: HBoxContainer = UiKit.row(6)
		star.add_child(UiMark.of("star", 19.0, UiKit.VEIL))
		star.add_child(UiKit.label("추천하는 길", fs, UiKit.VEIL, 1))
		who.add_child(star)
	into.add_child(head)
	# 어투 밴드 스윕(2026-08-21): 기본 = 중립 보고체, warm 밴드는 _warm 변형(없으면 기본).
	var line: String = recommended_reason if is_recommended else VeilDialogue.banded(str(route.get("veil_comment", "")), str(route.get("veil_comment_warm", "")))
	into.add_child(_say(UiKit.plain(line), fs, tone.lerp(UiKit.TEXT, 0.25), w))
	# 상충 추천, 화자 ?와 보라색이 이미 말한다. 화자 이름을 풀어 쓰지 않는다.
	if lured:
		var row: HBoxContainer = UiKit.row(UiKit.S3)
		var f: float = 56.0 if shy == 0 else 36.0 if shy == 1 else 26.0
		var ask: float = 26.0 if shy != 1 else 18.0
		var q: UiMark = UiMark.of("unknown", ask, UiKit.RIVAL)
		if shy < 2:
			q.size = Vector2(ask, ask)
			q.position = Vector2(f - ask, f - ask) * 0.5
			var hid: Control = UiKit.face("rival_hidden", f)
			hid.add_child(q)
			row.add_child(hid)
		else:
			q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(q)
		var say: Label = _say(UiKit.plain(rival_rec_line), fs, UiKit.RIVAL, w - f - 12.0)
		say.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(say)
		(detail if not UiKit.steel() else _pane(UiKit.RIVAL, pad, true)).add_child(row)

# 설명 판에 얹는 작은 바이저 창. 말을 담을 묶음을 돌려준다.
func _pane(tone: Color, pad: Vector2, stolen: bool) -> VBoxContainer:
	var p: VisorPane = VisorPane.small(tone, pad.x, pad.y, stolen)
	p.arm = 0.7
	detail.add_child(p)
	return p.body

# 맵에 등장하는 적 타입(중복 제거, 등장 순서). 방 체인이면 모든 방을 본다.
func _route_enemy_kinds(route_id: String) -> Array:
	return MapData.route_enemy_counts(route_id).keys()

const _SKILL_DISPLAY: Dictionary = {"explosive": "폭발물", "barrier": "방어막", "glide": "활강", "fire_boost": "사격 강화", "multishot": "세 갈래 사격"}
const _ENEMY_DISPLAY: Dictionary = {"shield": "방패병", "sniper": "저격수", "drone": "드론", "bomber": "자폭병", "patrol": "정찰병"}

# 이 맵 적 구성에 가장 잘 듣는 상성 스킬(SkillTreeData.MATCHUP 우선순위순).
# 스포일러 방지: 아직 안 만난 적은 추천 근거로 쓰지 않는다(루트 카드의 ? 아이콘과 일관).
# → 본 적이 없으면 추천도 안 뜬다. {skill_id, enemy} 또는 빈 Dictionary.
func _recommended_skill_for_route(route_id: String) -> Dictionary:
	var kinds: Array = _route_enemy_kinds(route_id)
	if kinds.is_empty():
		return {}
	for m in SkillTreeData.MATCHUP:
		var en: String = str(m.get("enemy", ""))
		if en in kinds and en in GameState.seen_enemies:
			return {"skill_id": str(m.get("skill", "")), "enemy": en}
	return {}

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
	# 여기서 소비하면 버튼의 ui_accept도 막힌다. 다른 점프 키(Z, W, 위쪽 화살표)는 _unhandled_input 이 막는다.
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
