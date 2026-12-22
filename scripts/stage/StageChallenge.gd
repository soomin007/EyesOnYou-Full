class_name StageChallenge
extends StageModule
# 도전 방(교신 차단): 입구의 문과 발판, 암전과 비상등, 제한 시간, 실패.
# Stage._ready 가 _setup_challenge_mode 를 부르고, 요원이 발판을 밟으면 _start_challenge_run 으로 시작한다.
# 시간은 Stage._process 가 _tick_challenge 로 돌리고, 피격 페널티는 Stage._on_player_damaged 가 부른다.

const CHALLENGE_HIT_PENALTY: float = 5.0   # 도전 방 피격당 시간 차감(초)

# 도전 피격 페널티 · 타이머 -5s + 라벨 옆 "-5" 팝. 체력 감소·플래시는 일반 피격 경로가 처리.
func _challenge_hit_penalty() -> void:
	challenge_time_remaining = maxf(0.0, challenge_time_remaining - CHALLENGE_HIT_PENALTY)
	if challenge_timer_label == null or not is_instance_valid(challenge_timer_label):
		return
	var pop := Label.new()
	pop.text = "-%d" % int(CHALLENGE_HIT_PENALTY)
	pop.add_theme_font_size_override("font_size", 22)
	pop.add_theme_color_override("font_color", Color(1.0, 0.30, 0.30))
	pop.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	pop.add_theme_constant_override("outline_size", 4)
	pop.position = challenge_timer_label.position + Vector2(206.0, 0.0)
	challenge_timer_label.get_parent().add_child(pop)
	var tw := pop.create_tween()
	tw.tween_property(pop, "position:y", pop.position.y - 26.0, 0.7)
	tw.parallel().tween_property(pop, "modulate:a", 0.0, 0.5).set_delay(0.25)
	tw.tween_callback(pop.queue_free)

# 도전 실패 = 완수 보너스만 잃는다 · 방은 끝까지 정상 진행(1피격 강제 종료·즉시 다음 구역 폐지,
# 2026-08-29). 교신 복구 연출: 암전이 걷히고 타이머가 꺼진다. 골 도달은 평소 클리어와 같다.
func _challenge_fail(_reason: String) -> void:
	if challenge_failed:
		return
	challenge_failed = true
	GameState.challenge_failed_this_stage = true
	SfxPlayer.play("challenge_fail")
	host.get_tree().paused = false
	GameState.restrict_combat_input = false
	if challenge_dark_root != null and is_instance_valid(challenge_dark_root):
		if _challenge_dark_tween != null and _challenge_dark_tween.is_valid():
			_challenge_dark_tween.kill()
		var tw_d := challenge_dark_root.create_tween()
		tw_d.tween_property(challenge_dark_root, "modulate:a", 0.0, 0.9)
	if challenge_timer_label != null and is_instance_valid(challenge_timer_label):
		challenge_timer_label.text = "TIME  0.0"
		challenge_timer_label.add_theme_color_override("font_color", Color(0.55, 0.55, 0.55))
	host.subtitles._show_veil_subtitle(VeilDialogue.banded("시간 초과입니다. 통신 복구, 조명 켭니다. 출구까지 그대로 가십시오.", "시간이 다 됐어요. 통신 돌아왔고 불도 켰으니, 출구까지 그대로 가세요."), 3.4)

# ─── 도전 방(블랙아웃 런) · world_layout §3.2 ───
# 30s 타이머 + 1 hit 실패 + 좁은 시야. 실패해도 stage는 그냥 스킵 (페널티 없음).
var challenge_active: bool = false      # 실제 도전 진행 중(타이머·블랙아웃·1hit fail 모두 적용)
var challenge_pending: bool = false      # 입구 발판 대기 중(맵은 깔렸으나 도전 미시작)
var challenge_time_remaining: float = 30.0
var challenge_failed: bool = false
var challenge_xp_on_clear: int = 5
var challenge_timer_label: Label = null
var challenge_dark_layer: CanvasLayer = null
var challenge_gate_door: StaticBody2D = null
var challenge_gate_visual: Node2D = null
var challenge_plate: PressurePlate = null
var challenge_curtain: Node2D = null   # 입구 너머 전체를 가리는 차폐막 (world-space)

func _setup_challenge_mode() -> void:
	if not bool(host._map_data.get("challenge", false)):
		return
	# 즉시 활성화하지 않음 · 입구 발판을 밟아야 시작. 사용자: "도전이 그런 거라는 걸
	# 알려주기 위해 연출이 필요". 사이렌/암전/클리어 조건 안내가 시작과 함께 나오게.
	challenge_pending = true
	challenge_time_remaining = float(host._map_data.get("challenge_time", 30.0))
	challenge_xp_on_clear = int(host._map_data.get("challenge_xp_clear", 5))
	_build_challenge_gate()

# 도전 입구 · 통제선 느낌의 어두운 문 + 경고 라벨 + 발판. 문은 fade 전까지 충돌 차단.
# 플레이어가 발판에 발을 디디는 행동 자체가 "들어가겠다는 의사"가 됨.
func _build_challenge_gate() -> void:
	# 문 위치 · x=240 (플레이어 시작 140 우측). 문 너머는 입구 통로(첫 발판 680/첫 위협 760+)라
	# 들어서도 살펴볼 여유가 있다. 통로 구간엔 가시·적 없음.
	var gate_x: float = 240.0
	var gate_w: float = 50.0
	var gate_h: float = 720.0
	# 차폐막 · 도전방 내부 전체를 world-space로 가린다. 플랫폼/적/가시 모두 시각적으로
	# 묻혀서 입장 전에는 무엇이 있는지 알 수 없다. 발판 step 시 fade 후 free.
	# (사용자 요구: "들어가기 전에는 안이 어떻게 생겼는지, 뭐가 나올지 전혀 몰라야 해")
	challenge_curtain = Node2D.new()
	challenge_curtain.z_index = 9
	host.add_child(challenge_curtain)
	var curtain_x: float = gate_x + gate_w * 0.5  # 문 우측 경계부터 시작
	var curtain_w: float = host.STAGE_LENGTH - curtain_x + 200.0  # 끝 벽 너머까지 여유
	# 본체 · 짙은 보라-검정. 위협적 톤.
	var c_body := ColorRect.new()
	c_body.color = Color(0.04, 0.03, 0.06, 1.0)
	c_body.position = Vector2(curtain_x, -200.0)
	c_body.size = Vector2(curtain_w, 1200.0)
	challenge_curtain.add_child(c_body)
	# 수직 grain · 가는 선 패턴(입자 같은 정적). 50px 간격.
	var grain_count: int = int(curtain_w / 50.0)
	for i in grain_count:
		var line := ColorRect.new()
		line.color = Color(0.10, 0.08, 0.12, 0.55)
		line.position = Vector2(curtain_x + 5.0 + float(i) * 50.0, -200.0)
		line.size = Vector2(1.0, 1200.0)
		challenge_curtain.add_child(line)
	# 좌측 진한 비네트 · 문 쪽으로 더 어둡게.
	var fade_l := ColorRect.new()
	fade_l.color = Color(0, 0, 0, 0.65)
	fade_l.position = Vector2(curtain_x, -200.0)
	fade_l.size = Vector2(80.0, 1200.0)
	challenge_curtain.add_child(fade_l)
	# 분류 미상 라벨 · 차폐막 위 큰 글자. 화면 가운데쯤(스크롤되어 보임)에 위치.
	var unknown := Label.new()
	unknown.text = "[ DARK ZONE ]\n\n분류 미상"
	unknown.add_theme_font_size_override("font_size", 24)
	unknown.add_theme_color_override("font_color", Color(0.65, 0.30, 0.32, 0.85))
	unknown.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	unknown.add_theme_constant_override("outline_size", 3)
	unknown.position = Vector2(curtain_x + 220.0, 280.0)
	unknown.size = Vector2(380.0, 140.0)
	unknown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	challenge_curtain.add_child(unknown)
	# 시각 · Node2D wrapper에 패널 + 사선 줄무늬 + 경고 라벨.
	challenge_gate_visual = Node2D.new()
	# 게이트는 차폐막 위에 그려져야 함 (커튼 z=9, 게이트 z>=10).
	host.add_child(challenge_gate_visual)
	var panel := ColorRect.new()
	panel.color = Color(0.10, 0.05, 0.06, 0.95)
	panel.position = Vector2(gate_x - gate_w * 0.5, 0.0)
	panel.size = Vector2(gate_w, gate_h)
	panel.z_index = 10
	challenge_gate_visual.add_child(panel)
	# 사선 줄무늬 (폴리스 라인) · 빨강/노랑 사선 줄 4개
	for i in 5:
		var stripe := Polygon2D.new()
		stripe.color = Color(0.95, 0.78, 0.30) if i % 2 == 0 else Color(0.85, 0.30, 0.30)
		var y0: float = 80.0 + float(i) * 130.0
		stripe.polygon = PackedVector2Array([
			Vector2(gate_x - gate_w * 0.5, y0),
			Vector2(gate_x + gate_w * 0.5, y0 + 30.0),
			Vector2(gate_x + gate_w * 0.5, y0 + 50.0),
			Vector2(gate_x - gate_w * 0.5, y0 + 20.0),
		])
		stripe.z_index = 11
		challenge_gate_visual.add_child(stripe)
	# 경고 라벨 · 큼지막한 빨강 한 줄
	var warn := Label.new()
	warn.text = "출입 통제\nDARK ZONE"
	warn.add_theme_font_size_override("font_size", 14)
	warn.add_theme_color_override("font_color", Color(0.95, 0.55, 0.55))
	warn.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	warn.add_theme_constant_override("outline_size", 3)
	warn.position = Vector2(gate_x - 120.0, 380.0)
	warn.size = Vector2(240.0, 60.0)
	warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warn.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	warn.z_index = 12
	challenge_gate_visual.add_child(warn)
	# 충돌 · StaticBody. 발판 step 후 disabled.
	challenge_gate_door = StaticBody2D.new()
	challenge_gate_door.collision_layer = 1
	host.add_child(challenge_gate_door)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(gate_w, gate_h)
	col.shape = shape
	col.position = Vector2(gate_x, gate_h * 0.5)
	challenge_gate_door.add_child(col)
	# 발판 · 문 바로 앞 지면. 밟으면 도전 시작.
	challenge_plate = PressurePlate.new()
	challenge_plate.plate_id = "blackout_enter"
	challenge_plate.plate_width = 70.0
	challenge_plate.plate_thickness = 10.0
	challenge_plate.hint_color = Color(0.95, 0.55, 0.30)  # 도전 톤 · 주황 경고
	host.add_child(challenge_plate)
	challenge_plate.global_position = Vector2(gate_x - 70.0, host.GROUND_Y - 5.0)
	challenge_plate.reset_physics_interpolation()
	challenge_plate.stepped.connect(_on_challenge_plate_stepped)
	# VEIL 사전 경고 · 발판이 뭔지 알려주기.
	host.subtitles._show_veil_subtitle("이 안은 통신이 끊깁니다. 발판을 밟으면 시간을 잽니다.\n맞으면 남은 시간이 깎입니다.", 4.0)

func _on_challenge_plate_stepped(_id: String) -> void:
	if not challenge_pending:
		return
	challenge_pending = false
	_start_challenge_run()

# 도전 실제 시작 · 문 fade + 사이렌 플래시 + 암전 + 타이머 HUD + 클리어 조건 배너.
func _start_challenge_run() -> void:
	challenge_active = true
	SfxPlayer.play("gate_unlock")
	# 1) 문 + 차폐막 fade out + 충돌 disable.
	if challenge_gate_visual != null and is_instance_valid(challenge_gate_visual):
		var tw_v := challenge_gate_visual.create_tween()
		tw_v.tween_property(challenge_gate_visual, "modulate:a", 0.0, 0.5)
		tw_v.tween_callback(challenge_gate_visual.queue_free)
	if challenge_curtain != null and is_instance_valid(challenge_curtain):
		# 차폐막은 살짝 더 천천히 · 안이 점차 드러나는 톤. 사이렌 플래시 끝나갈 때 즈음 모두 보임.
		var tw_c := challenge_curtain.create_tween()
		tw_c.tween_interval(0.2)
		tw_c.tween_property(challenge_curtain, "modulate:a", 0.0, 0.9)
		tw_c.tween_callback(challenge_curtain.queue_free)
	if challenge_gate_door != null and is_instance_valid(challenge_gate_door):
		for c in challenge_gate_door.get_children():
			if c is CollisionShape2D:
				(c as CollisionShape2D).set_deferred("disabled", true)
	# 2) 사이렌 플래시 · 화면 빨강 두 번 깜빡.
	_play_siren_flash()
	# 3) 암전 · 0 → 정상 강도 fade in. CanvasLayer 안의 Control 노드를 트윈.
	_build_challenge_blackout()
	_build_challenge_lamps()
	if challenge_dark_root != null:
		SfxPlayer.play("blackout_fade_in")
		challenge_dark_root.modulate.a = 0.0
		_challenge_dark_tween = challenge_dark_root.create_tween()
		_challenge_dark_tween.tween_interval(0.4)
		_challenge_dark_tween.tween_property(challenge_dark_root, "modulate:a", 1.0, 0.7)
	# 4) 타이머 HUD.
	_build_challenge_timer_hud()
	# 5) 클리어 조건 배너 · 큰 글자, 화면 중앙. 페이드 인 → 2.4s 머무름 → 페이드 아웃.
	_show_challenge_briefing_banner()

func _play_siren_flash() -> void:
	SfxPlayer.play("siren_flash")
	var siren := CanvasLayer.new()
	siren.layer = 18
	host.add_child(siren)
	var rect := ColorRect.new()
	rect.color = Color(0.95, 0.20, 0.20, 0.0)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	siren.add_child(rect)
	var tw := rect.create_tween()
	tw.tween_property(rect, "color:a", 0.55, 0.10)
	tw.tween_property(rect, "color:a", 0.0, 0.18)
	tw.tween_property(rect, "color:a", 0.45, 0.10)
	tw.tween_property(rect, "color:a", 0.0, 0.20)
	tw.tween_callback(siren.queue_free)

func _show_challenge_briefing_banner() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 23
	host.add_child(layer)
	var holder := CenterContainer.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(holder)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.05, 0.07, 0.92)
	sb.border_color = Color(0.95, 0.55, 0.30, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 32
	sb.content_margin_right = 32
	sb.content_margin_top = 20
	sb.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", sb)
	holder.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var title_lbl := Label.new()
	title_lbl.text = "BLACKOUT RUN"
	title_lbl.add_theme_font_size_override("font_size", 28)
	title_lbl.add_theme_color_override("font_color", Color(0.95, 0.55, 0.30))
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title_lbl)
	var body_lbl := Label.new()
	body_lbl.text = "%d초 안에 출구 도달 / 맞으면 -%d초" % [int(ceil(challenge_time_remaining)), int(CHALLENGE_HIT_PENALTY)]
	body_lbl.add_theme_font_size_override("font_size", 18)
	body_lbl.add_theme_color_override("font_color", Color(0.95, 0.92, 0.85))
	body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(body_lbl)
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.92, 0.92)
	var tw := panel.create_tween()
	tw.set_parallel(true)
	tw.tween_property(panel, "modulate:a", 1.0, 0.30)
	tw.tween_property(panel, "scale", Vector2(1.0, 1.0), 0.30).set_trans(Tween.TRANS_BACK)
	tw.chain().tween_interval(2.4)
	tw.chain().tween_property(panel, "modulate:a", 0.0, 0.5)
	tw.chain().tween_callback(layer.queue_free)

var challenge_dark_root: Control = null
var _challenge_dark_tween: Tween = null   # 암전 페이드 인 · 실패 시 kill(같은 속성 트윈 경합 방지)

func _build_challenge_blackout() -> void:
	# 화면 강 dim · 짙은 검정. 더 진하게(0.72), 가장자리 비네트도 더 두껍게.
	# 시야 압박: 가시 함정 / drone 폭탄 그림자 / bomber 점멸이 잘 안 보임.
	# CanvasLayer 자체는 modulate가 없어 fade in을 위해 자식 Control 하나 두고
	# 거기에 시각 children 모두 넣음. (사용자 보고 버그: line 2914 modulate 접근 에러)
	challenge_dark_layer = CanvasLayer.new()
	challenge_dark_layer.layer = 17
	host.add_child(challenge_dark_layer)
	challenge_dark_root = Control.new()
	challenge_dark_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	challenge_dark_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	challenge_dark_layer.add_child(challenge_dark_root)
	# 풀스크린 dim
	var full_dim := ColorRect.new()
	full_dim.color = Color(0, 0, 0, 0.72)
	full_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	full_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	challenge_dark_root.add_child(full_dim)
	# 가장자리 비네트 (상/하/좌/우 각각 짙은 띠 · 화면 가장자리에 앵커, 화면비 무관)
	for side_data in [
		{"preset": Control.PRESET_TOP_WIDE, "thick": 140.0},      # 상
		{"preset": Control.PRESET_BOTTOM_WIDE, "thick": 140.0},   # 하
		{"preset": Control.PRESET_LEFT_WIDE, "thick": 220.0},     # 좌
		{"preset": Control.PRESET_RIGHT_WIDE, "thick": 220.0},    # 우
	]:
		var d: Dictionary = side_data
		var v := ColorRect.new()
		v.color = Color(0, 0, 0, 0.72)
		var preset: int = d["preset"]
		var thick: float = d["thick"]
		v.set_anchors_preset(preset)
		match preset:
			Control.PRESET_TOP_WIDE:
				v.offset_bottom = thick
			Control.PRESET_BOTTOM_WIDE:
				v.offset_top = -thick
			Control.PRESET_LEFT_WIDE:
				v.offset_right = thick
			Control.PRESET_RIGHT_WIDE:
				v.offset_left = -thick
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		challenge_dark_root.add_child(v)

# 비상등 · 가시 구덩이 양끝에 붉은 등. 암전 레이어(17) 위의 뷰포트 추종 레이어(18)에 그려
# 어둠 속에서도 함정 자리가 읽힌다(2026-08-29 사용자 "잘 보이지도 않는데 스치기만 해도").
# 점멸 없음(광과민) · 등은 상시 점등.
func _build_challenge_lamps() -> void:
	var layer := CanvasLayer.new()
	layer.name = "ChallengeLamps"
	layer.layer = 18
	layer.follow_viewport_enabled = true
	host.add_child(layer)
	for entry in host._map_data.get("spikes", []):
		var d: Dictionary = entry
		var cx: float = float(d.get("x", 0.0))
		var w: float = float(d.get("w", 90.0))
		var y: float = float(d.get("y", host.GROUND_Y - 6.0))
		for sx in [cx - w * 0.5 - 12.0, cx + w * 0.5 + 12.0]:
			var lamp := Node2D.new()
			lamp.position = Vector2(float(sx), y + 6.0)
			lamp.draw.connect(_draw_challenge_lamp.bind(lamp))
			layer.add_child(lamp)

func _draw_challenge_lamp(ci: CanvasItem) -> void:
	# 기둥 + 붉은 등 + 옅은 글로우.
	ci.draw_rect(Rect2(Vector2(-2.0, -34.0), Vector2(4.0, 34.0)), Color(0.38, 0.14, 0.12))
	ci.draw_circle(Vector2(0.0, -37.0), 11.0, Color(1.0, 0.25, 0.20, 0.20))
	ci.draw_circle(Vector2(0.0, -37.0), 4.5, Color(1.0, 0.48, 0.38, 1.0))

func _build_challenge_timer_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "ChallengeTimer"
	layer.layer = 22
	host.add_child(layer)
	challenge_timer_label = Label.new()
	challenge_timer_label.text = "TIME  30.0"
	challenge_timer_label.add_theme_font_size_override("font_size", 22)
	challenge_timer_label.add_theme_color_override("font_color", Color(0.95, 0.85, 0.30))
	challenge_timer_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	challenge_timer_label.add_theme_constant_override("outline_size", 4)
	challenge_timer_label.position = Vector2(540.0, 36.0)
	challenge_timer_label.size = Vector2(200.0, 28.0)
	challenge_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(challenge_timer_label)

func _tick_challenge(delta: float) -> void:
	if not challenge_active or challenge_failed or host.goal_reached:
		return
	challenge_time_remaining = max(0.0, challenge_time_remaining - delta)
	if challenge_timer_label != null and is_instance_valid(challenge_timer_label):
		challenge_timer_label.text = "TIME  %.1f" % challenge_time_remaining
		# 5초 이하면 빨강 점멸
		if challenge_time_remaining <= 5.0:
			challenge_timer_label.add_theme_color_override("font_color", Color(1.0, 0.30, 0.30))
	if challenge_time_remaining <= 0.0:
		_challenge_fail("타이머 초과")
