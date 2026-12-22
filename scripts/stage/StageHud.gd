class_name StageHud
extends StageModule
# 전투 화면의 정보. 왼쪽 위에는 급한 것(체력, 경험치, 기술의 재사용 시간), 오른쪽 위에는 덜 급한 것(방 이름, 스테이지, 점수, VEIL).
# 보유 스킬 목록, 경험치 숫자, 조작 안내는 일시정지 화면(PauseHelper)이 맡는다. 조작 안내는 첫 방에서만 여기에도 띄운다.
# 밝은 방 위에서도 읽히도록 글자와 도형은 모두 어두운 바탕(UiKit.shade) 위에 얹는다. 번쩍이거나 크기가 변하는 것은 두지 않는다.
# 위 가운데 띠(strip)에는 싸움이 띄우는 것(보스 체력, 도전 시간, 경고, 웨이브)이 위에서부터 차례로 놓인다. 자리를 따로 잡지 않으므로 서로 겹치지 않는다.
# _build_hud 는 맵을 세울 때 한 번(Stage._ready, ??? 방은 StageHiddenArchive), _refresh_hud 는 Stage._process 가 매 프레임 부른다.
# 값은 매번 GameState 와 요원에게서 새로 읽는다. 여기에 따로 쌓아 두는 상태는 없다.

const EDGE_GAP: float = 16.0          # 화면 끝에서 판까지
const EYE: float = 66.0
const CINEMA_TOP: float = 78.0        # 컷씬의 검은 띠(64px) 아래

var canvas: CanvasLayer
var strip: VBoxContainer
var hp_hearts: HeartRow = null
var xp_bar: XpBar
var level_label: Label
var stage_label: Label
var risk_label: Label
var map_label: Label
var score_label: Label
var trust_mark: UiMark
var slots: Dictionary = {}            # 스킬 라인 -> HudSlot

# 체력 하트 줄. 채움, 빈 칸, 잠긴 칸을 같은 윤곽과 크기로 그린다.
# 잠금 컷씬의 큰 하트도 같은 클래스를 draw_scale 만 키워 쓴다(화면의 하트와 같은 물건으로 보이게).
class HeartRow extends Control:
	const LOCK_COL: Color = Color(0.72, 0.42, 1.0)
	const FULL_COL: Color = UiKit.TEXT
	const EMPTY_COL: Color = Color(0.60, 0.64, 0.70, 0.75)
	const BASE_STEP: float = 34.0
	const BASE_SCALE: float = 0.92
	const LOSS_SEC: float = 0.35       # 잃은 칸의 붉은빛이 가시는 시간
	var hp: int = 0
	var max_hp: int = 0
	var locks: int = 0
	var draw_scale: float = BASE_SCALE
	var pulse_locks: bool = false   # 잠금 컷씬, 잠긴 하트가 맥동해 새로 뺏긴 칸을 가리킨다
	var _pulse_t: float = 0.0
	var _loss_t: float = 0.0
	var _loss_from: int = 0
	func set_state(p_hp: int, p_max: int, p_locks: int) -> void:
		var was: int = hp
		if maxi(0, p_hp) == hp and maxi(0, p_max) == max_hp and maxi(0, p_locks) == locks and custom_minimum_size.y > 0.0:
			return
		hp = maxi(0, p_hp)
		max_hp = maxi(0, p_max)
		locks = maxi(0, p_locks)
		if hp < was and custom_minimum_size.y > 0.0:
			_loss_from = was
			_loss_t = LOSS_SEC
		var k: float = draw_scale / BASE_SCALE
		custom_minimum_size = Vector2(BASE_STEP * k * float(max_hp + locks), 28.0 * k)
		queue_redraw()
	func _process(delta: float) -> void:
		if pulse_locks:
			_pulse_t += delta
			queue_redraw()
		elif _loss_t > 0.0:
			_loss_t = maxf(0.0, _loss_t - delta)
			queue_redraw()
	static func heart_points(c: Vector2, s: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for k in 41:
			var t: float = TAU * float(k) / 40.0
			var hx: float = 16.0 * pow(sin(t), 3.0)
			var hy: float = -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
			# 수학 하트 곡선은 아래 꼬리(+17)가 로브(-11)의 1.5배로 길고 뾰족하다, 아래쪽만
			# tanh 소프트 클램프로 압축해 짧고 둥근 게임 하트로(갤러리 지적 2026-08-25).
			if hy > 0.0:
				hy = 11.5 * tanh(hy / 11.5)
			pts.append(c + Vector2(hx, hy) * s)
		return pts
	func _draw() -> void:
		var k: float = draw_scale / BASE_SCALE
		var step: float = BASE_STEP * k
		var cy: float = size.y * 0.5
		# 마지막 한 칸은 붉게 바뀐 채 가만히 있는다. 깜빡이지 않는다.
		var full: Color = FULL_COL if hp > 1 or max_hp <= 1 or pulse_locks else UiKit.HEAL
		for i in max_hp + locks:
			var c := Vector2(step * (float(i) + 0.5), cy)
			var pts := heart_points(c, draw_scale)
			if i < max_hp:
				if i < hp:
					draw_colored_polygon(pts, full)
					draw_polyline(pts, full, 1.0, true)
					continue
				if i < _loss_from and _loss_t > 0.0:
					draw_colored_polygon(pts, Color(UiKit.HEAL.r, UiKit.HEAL.g, UiKit.HEAL.b, _loss_t / LOSS_SEC))
				draw_polyline(heart_points(c, draw_scale * 0.94), EMPTY_COL, 1.8 * k, true)
				continue
			# 잠긴 하트, 같은 윤곽에 보라 선과 자물쇠
			var lock_col: Color = LOCK_COL
			if pulse_locks:
				lock_col.a = 0.62 + 0.38 * (0.5 + 0.5 * sin(_pulse_t * 5.2))
			draw_polyline(heart_points(c, draw_scale * 0.94), lock_col, 1.8 * k, true)
			var lc := c + Vector2(0.0, 1.0 * k)
			var bright := Color(0.88, 0.76, 1.0, lock_col.a)
			var bow := PackedVector2Array([lc + Vector2(-3.4, -2.0) * k])
			for q in 11:
				bow.append(lc + Vector2(0.0, -4.4) * k + Vector2.from_angle(PI + PI * float(q) / 10.0) * 3.4 * k)
			bow.append(lc + Vector2(3.4, -2.0) * k)
			draw_polyline(bow, bright, 1.9 * k, true)
			draw_rect(Rect2(lc + Vector2(-5.4, -2.6) * k, Vector2(10.8, 8.0) * k), bright, true)

# 예전 HUD 의 눈은 VEIL 의 시야가 무너진 동안(GameState.veil_degraded) 그릴 때마다 전역 난수를 두 번 뽑았다.
# 적의 판단이 같은 난수를 이어 쓰므로, 그 횟수가 사라지면 같은 씨앗의 봇 궤적이 달라진다(Fx._burn 과 같은 까닭).
# 화면에 그리는 것은 없다. 궤적 기준을 새로 뜰 때 Fx._burn 과 함께 지우면 된다.
class OldEyeDice extends Control:
	var _t: float = 0.0
	var _weak: bool = false
	func _process(delta: float) -> void:
		_t += delta
		_weak = GameState.veil_degraded
		if _weak:
			queue_redraw()
	func _draw() -> void:
		if _weak and fmod(_t * 9.0, 1.0) >= 0.16:
			Fx._burn(0, 2)

# 경험치 막대. 얻은 만큼 부드럽게 차오른다.
class XpBar extends Control:
	var to: float = 0.0
	var now: float = 0.0
	func aim(v: float) -> void:
		v = clampf(v, 0.0, 1.0)
		if is_equal_approx(v, to):
			return
		to = v
		if to < now:
			now = 0.0   # 레벨이 올라 처음부터 다시 찬다
		set_process(true)
	func _process(delta: float) -> void:
		now = lerpf(now, to, 1.0 - exp(-delta * 7.0))
		if absf(to - now) < 0.004:
			now = to
			set_process(false)
		queue_redraw()
	func _draw() -> void:
		var r := Rect2(0.0, (size.y - 4.0) * 0.5, size.x, 4.0)
		draw_rect(r, Color(UiKit.SOFT.r, UiKit.SOFT.g, UiKit.SOFT.b, 0.28))
		if now > 0.0:
			draw_rect(Rect2(r.position, Vector2(r.size.x * now, r.size.y)), UiKit.XP)

func _build_hud() -> void:
	canvas = CanvasLayer.new()
	canvas.layer = 19   # 암전(12, 17)과 비네트(18) 위. 불이 꺼져도 체력은 보인다. 자막(20)보다는 아래다
	host.add_child(canvas)
	_build_vitals()
	_build_place()
	canvas.add_child(OldEyeDice.new())
	_build_strip()
	_refresh_hud()
	host.rival_marks._maybe_rival_lock_beat()
	_build_keys()

# 화면 모서리에 붙는 어두운 판. 안의 글이 길어지면 화면 안쪽으로만 늘어난다.
func _corner(preset: int, pad: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.shade(pad.x, pad.y))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_anchors_preset(preset)
	canvas.add_child(p)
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
	xp_bar = XpBar.new()
	xp_bar.custom_minimum_size = Vector2(108.0, 14.0)
	xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grow_row.add_child(xp_bar)
	level_label = UiKit.label("", UiKit.NOTE, UiKit.TEXT, 1)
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
	map_label = UiKit.label("", UiKit.BODY, UiKit.TEXT, 1)
	map_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(map_label)
	var r := UiKit.row(8)
	r.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(r)
	risk_label = UiKit.label("고위험", UiKit.NOTE, UiKit.RISK[3], 1)
	r.add_child(risk_label)
	stage_label = UiKit.label("", UiKit.NOTE, UiKit.TEXT)
	r.add_child(stage_label)
	score_label = UiKit.label("", UiKit.NOTE, UiKit.TEXT)
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(score_label)
	# VEIL 의 눈과 신뢰 눈금
	var w := UiKit.column(3)
	h.add_child(w)
	var eye := VeilEye.new()
	eye.custom_minimum_size = Vector2(EYE, EYE)
	w.add_child(eye)
	trust_mark = UiMark.gauge("trust", 0, 5, 10.0, UiKit.VEIL)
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
	GameState.input_kind_changed.connect(func(_k: String) -> void:
		if is_instance_valid(hint):
			hint.text = GameState.controls_hint_line()
			hint.custom_minimum_size.x = hint.natural_width())

func keys_shown() -> bool:
	return GameState.current_stage == 0 and GameState.current_segment == 0 and not GameState.playground_active \
		and not OrientationGuard.is_touch_device()

func _refresh_hud() -> void:
	# 실효 최대 체력(잠금 반영)만큼의 하트와, 잠긴 칸만큼의 보라 하트. 빼앗긴 칸은 사라지지 않고 보인다.
	hp_hearts.set_state(GameState.player_hp, GameState.effective_max_hp(), GameState.rival_locks_active())
	level_label.text = "LV %d" % GameState.player_level
	xp_bar.aim(float(GameState.player_xp) / maxf(1.0, float(GameState.xp_to_next())))
	score_label.text = "SCORE %d" % GameState.score
	risk_label.visible = GameState.is_high_risk()
	# 표시용 총계, 막1~3 동안 막4/5 확장을 숨긴다(노드맵 반전 공개와 동일 소스).
	stage_label.text = "STAGE %d/%d" % [GameState.current_stage + 1, GameState.displayed_total_stages()]
	map_label.text = route_name()
	map_label.visible = map_label.text != ""
	trust_mark.fill_to(GameState.veil_trust_gauge_dots().count("●"))
	trust_mark.recolor(GameState.veil_tone_color())
	_refresh_slots()

# 지금 방의 이름. 튜토리얼이나 연습장처럼 경로가 없으면 빈 글이다.
static func route_name() -> String:
	for r in RouteData.ALL_ROUTES:
		var route: Dictionary = r
		if route.get("id", "") == GameState.current_route_id:
			return str(route.get("name", ""))
	return ""

# 잠금 컷씬 뒤의 맥동을 멈춘다(StageRivalMarks 의 타이머가 부른다).
func _calm_hearts() -> void:
	if is_instance_valid(hp_hearts):
		hp_hearts.pulse_locks = false
		hp_hearts.queue_redraw()

func _refresh_slots() -> void:
	for line in slots:
		(slots[line] as HudSlot).visible = str(line) == "fire_boost" or GameState.has_skill(str(line))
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
