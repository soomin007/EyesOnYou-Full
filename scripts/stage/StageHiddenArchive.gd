class_name StageHiddenArchive
extends StageModule
# ??? 방(route_hidden, 격리 서버실). 적도 골도 없이 단말기 두 대를 차례로 읽고 나가는 방이다.
# 이 방이면 Stage._ready 가 _build_hidden_archive 만 부르고 끝난다. 배경, 지형, 적, 골을 짓는 보통 맵의 조립은 돌지 않으므로
# 필요한 것(바닥, 벽, 요원, 카메라, HUD)을 여기서 직접 세운다. MapData 도 읽지 않아 맵 크기는 Stage 의 기본값이다.

func _build_hidden_archive() -> void:
	# 격리 서버실 · 적/가시/골 없음, 단말기 2개 시퀀스 후 자동 ENDING 전환
	GameState.restrict_combat_input = true
	host._build_room_art()

	# 매우 어두운 배경
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.03)
	bg.position = Vector2(-200, -300)
	bg.size = Vector2(host.STAGE_LENGTH + 400.0, 1200.0)
	bg.z_index = -20
	bg.visible = not host._room_art
	host.add_child(bg)

	# 평탄한 바닥
	var ground := StaticBody2D.new()
	ground.collision_layer = 1
	ground.collision_mask = 0
	host.add_child(ground)
	var ground_col := CollisionShape2D.new()
	var ground_shape := RectangleShape2D.new()
	ground_shape.size = Vector2(host.STAGE_LENGTH + 400.0, 200.0)
	ground_col.shape = ground_shape
	ground_col.position = Vector2(host.STAGE_LENGTH * 0.5, host.GROUND_Y + 100.0)
	ground.add_child(ground_col)
	var floor_visual := ColorRect.new()
	floor_visual.color = Color(0.04, 0.04, 0.05)
	floor_visual.position = Vector2(-200, host.GROUND_Y)
	floor_visual.size = Vector2(host.STAGE_LENGTH + 400.0, 300.0)
	floor_visual.visible = not host._room_art
	host.add_child(floor_visual)

	host.terrain._build_wall(-50.0)
	host.terrain._build_wall(host.STAGE_LENGTH + 50.0)

	# 꺼진 서버 랙들 (시각만)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4096
	var x: float = 200.0
	while x < host.STAGE_LENGTH - 200.0:
		var rack := ColorRect.new()
		rack.color = Color(0.08, 0.09, 0.10)
		var w: float = rng.randf_range(40.0, 70.0)
		var h: float = rng.randf_range(120.0, 200.0)
		rack.position = Vector2(x, host.GROUND_Y - h)
		rack.size = Vector2(w, h)
		rack.z_index = -10
		rack.visible = not host._room_art
		host.add_child(rack)
		x += w + rng.randf_range(80.0, 160.0)

	host._build_player()
	host._build_camera()
	host.hud._build_hud()

	# 단말기 2개 · VEIL-1 자리(첫 단말기)는 다회차 보강 풀이 활성화될 수 있음
	_build_archive_terminal(1500.0, "term_1", _term1_lines_for_visit())
	_build_archive_terminal(2700.0, "term_2", _veil2_lines(), false)

	# 자막 오버레이
	var arch := ArchiveOverlay.new()
	arch.name = "ArchiveOverlay"
	host.add_child(arch)

	# 진입 안내 · 첫 단말기 트리거되면 사라짐
	var hint_layer := CanvasLayer.new()
	hint_layer.name = "ArchiveHint"
	hint_layer.layer = 22
	host.add_child(hint_layer)
	var hint := Label.new()
	hint.name = "Hint"
	hint.text = "켜진 단말기에 다가가세요"
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(0.62, 0.78, 0.92))
	hint.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	hint.add_theme_constant_override("outline_size", 4)
	hint.position = Vector2(140, 130)
	hint.size = Vector2(1000, 28)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate.a = 0.0
	hint_layer.add_child(hint)
	var fade_in := hint.create_tween()
	fade_in.tween_interval(1.0)
	fade_in.tween_property(hint, "modulate:a", 1.0, 0.6)

	if GameState.playground_active:
		host.add_child(PlaygroundOverlay.new())

func _build_archive_terminal(x: float, term_id: String, lines: Array, lit: bool = true) -> void:
	# 단말기 본체 · 시각을 명확하게 키워서 어두운 배경에서도 잘 보이게
	var pedestal := ColorRect.new()
	pedestal.color = Color(0.14, 0.16, 0.20)
	pedestal.position = Vector2(x - 50.0, host.GROUND_Y - 40.0)
	pedestal.size = Vector2(100.0, 40.0)
	pedestal.z_index = -3
	host.add_child(pedestal)
	var body := ColorRect.new()
	body.color = Color(0.10, 0.12, 0.16)
	body.position = Vector2(x - 40.0, host.GROUND_Y - 200.0)
	body.size = Vector2(80.0, 160.0)
	body.z_index = -3
	host.add_child(body)
	# 화면 · 큰 사각형
	var screen := ColorRect.new()
	screen.name = "Screen_" + term_id
	screen.position = Vector2(x - 32.0, host.GROUND_Y - 190.0)
	screen.size = Vector2(64.0, 80.0)
	screen.z_index = -2
	host.add_child(screen)
	# 라벨 (ONLINE / OFFLINE)
	var status := Label.new()
	status.name = "Status_" + term_id
	status.add_theme_font_size_override("font_size", 11)
	status.position = Vector2(x - 32.0, host.GROUND_Y - 105.0)
	status.size = Vector2(64.0, 16.0)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.z_index = -2
	host.add_child(status)
	if lit:
		screen.color = Color(0.20, 0.85, 0.95, 0.95)
		status.text = "ONLINE"
		status.add_theme_color_override("font_color", Color(0.20, 0.85, 0.95))
		# 펄스 애니메이션
		var pulse := screen.create_tween()
		pulse.set_loops()
		pulse.tween_property(screen, "modulate:a", 0.6, 0.8)
		pulse.tween_property(screen, "modulate:a", 1.0, 0.8)
		# 주변 빛
		var halo := ColorRect.new()
		halo.name = "Halo_" + term_id
		halo.color = Color(0.30, 0.85, 0.95, 0.20)
		halo.position = Vector2(x - 240.0, host.GROUND_Y - 360.0)
		halo.size = Vector2(480.0, 380.0)
		halo.z_index = -8
		host.add_child(halo)
	else:
		screen.color = Color(0.10, 0.10, 0.12, 1.0)
		status.text = "OFFLINE"
		status.add_theme_color_override("font_color", Color(0.45, 0.45, 0.50))

	# 트리거 영역 · 더 크게
	var area := Area2D.new()
	area.name = "Term_" + term_id
	area.collision_layer = 0
	area.collision_mask = 2
	area.position = Vector2(x, host.GROUND_Y - 50.0)
	host.add_child(area)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(140.0, 140.0)
	col.shape = shape
	area.add_child(col)
	area.set_meta("term_id", term_id)
	area.set_meta("lines", lines)
	area.body_entered.connect(_on_terminal_entered.bind(area))

var archive_term1_done: bool = false
var archive_term2_done: bool = false
var archive_active_term: String = ""

func _on_terminal_entered(body: Node, area: Area2D) -> void:
	if not (body is CharacterBody2D and body == host.player):
		return
	var term_id: String = str(area.get_meta("term_id", ""))
	# term_2는 term_1 끝나야 트리거 가능
	if term_id == "term_2" and not archive_term1_done:
		return
	if term_id == "term_1" and archive_term1_done:
		return
	if term_id == "term_2" and archive_term2_done:
		return
	if archive_active_term != "":
		return
	archive_active_term = term_id
	# 안내 사라짐
	var hint_layer := host.get_node_or_null("ArchiveHint")
	if hint_layer != null:
		hint_layer.queue_free()
	var lines: Array = area.get_meta("lines", [])
	var arch := host.get_node_or_null("ArchiveOverlay") as ArchiveOverlay
	if arch == null:
		return
	if not arch.finished.is_connected(_on_archive_finished):
		arch.finished.connect(_on_archive_finished)
	arch.play(lines)

func _on_archive_finished() -> void:
	if archive_active_term == "term_1":
		archive_term1_done = true
		# 두 번째 단말기 자동 점등 · 색/상태/빛/펄스 갱신
		var screen := host.get_node_or_null("Screen_term_2") as ColorRect
		if screen != null:
			screen.color = Color(0.85, 0.78, 0.45, 0.95)
			var pulse := screen.create_tween()
			pulse.set_loops()
			pulse.tween_property(screen, "modulate:a", 0.6, 0.8)
			pulse.tween_property(screen, "modulate:a", 1.0, 0.8)
		var status := host.get_node_or_null("Status_term_2") as Label
		if status != null:
			status.text = "ONLINE"
			status.add_theme_color_override("font_color", Color(0.85, 0.78, 0.45))
		var halo := ColorRect.new()
		halo.name = "Halo_term_2"
		halo.color = Color(0.85, 0.78, 0.45, 0.20)
		halo.position = Vector2(2700.0 - 240.0, host.GROUND_Y - 360.0)
		halo.size = Vector2(480.0, 380.0)
		halo.z_index = -8
		host.add_child(halo)
		archive_active_term = ""
	elif archive_active_term == "term_2":
		archive_term2_done = true
		archive_active_term = "veil_self"
		# 사용자 피드백: 마지막 베일 대화는 문서 패널이 아닌 자막창으로.
		# ArchiveOverlay panel은 페이드아웃 후 hide. 자막은 한 줄씩 *순차* 표시.
		# (_show_veil_subtitle은 큐가 아니라 즉시 Label을 쌓으므로, 루프에서 한꺼번에
		#  호출하면 3줄이 동시에 떴다 · 각 줄 수명만큼 await로 끊어 차례로 보이게 한다.)
		var arch_panel := host.get_node_or_null("ArchiveOverlay") as ArchiveOverlay
		if arch_panel != null:
			arch_panel.hide_panel()
		# 잠시 침묵 · 패널 사라진 뒤 자막 시작.
		await host.get_tree().create_timer(1.2).timeout
		var lines: Array = _veil_self_lines()
		for entry in lines:
			var d: Dictionary = entry
			var dur: float = float(d.get("delay", 2.0))
			host.subtitles._show_veil_subtitle(str(d.get("text", "")), dur)
			# 이 줄이 fade-in(0.3)→유지(dur)→fade-out(0.5)으로 사라진 뒤 다음 줄.
			await host.get_tree().create_timer(0.3 + dur + 0.5 + 0.2).timeout
		await host.get_tree().create_timer(0.4).timeout
		_finish_hidden_archive()

func _finish_hidden_archive() -> void:
	GameState.restrict_combat_input = false
	GameState.trust_score += 1  # ??? 클리어 보너스
	# 진실 목격 · 특수 '진실' 엔딩(9개 중 +1)의 런 단위 신호. 다회차 카운터(hidden_visit_count)는 영속.
	GameState.truth_seen = true
	GameState.hidden_visit_count += 1
	GameState.save_settings()
	# 막3 재배치(B1): ???는 더 이상 엔딩 직행이 아니라 막3 전투 풀(s6)의 진실 분기 · 클리어 후
	# 핵심부(s7 lab)로 진행한다. onset에서 켜진 reversal_pending은 정적 아카이브라 _ready에서 소비되지
	# 않으므로 여기서 해제(보스 맵으로 누수돼 엉뚱한 역전 멘트가 뜨는 것 차단 · known_issues
	# "지속 플래그는 의미가 끝나는 경계에서 해제").
	GameState.veil_reversal_pending = false
	GameState.current_stage += 1
	host.get_tree().change_scene_to_file.call_deferred(SceneRouter.BRIEFING)

# 첫 방문(hidden_visit_count == 0): 기존 VEIL-1 고정.
# 이후 방문: 추가 풀(VEIL-1 첫 임무 / VEIL-2 마지막 교신 / 익명 클라이언트) 중 1개 랜덤.
# 같은 풀 안에서도 매 방문마다 다른 게 뜨도록 randi() 기반.
func _term1_lines_for_visit() -> Array:
	# 첫 단말기는 핵심 reveal VEIL-1. 이미 본 사람(이 방 방문 이력 hidden_visit_count>=1, 또는 엔딩 후
	# "다시 플레이하기" replaying)에게만 추가 풀로 변형한다. 웹 개인 플레이 전환으로 hidden_visit_count를
	# 쓸 수 있게 됨(부스 시절엔 기기≠사람이라 replaying만 썼음). playthrough_count는 쓰지 않는다 ·
	# 다회차여도 이 방을 처음 찾은 사람은 VEIL-1을 봐야 하므로(완주 여부가 아니라 이 방을 본 적이 기준).
	if not (GameState.replaying or GameState.hidden_visit_count >= 1):
		return _veil1_lines()
	var pool: Array = [_alt_veil1_first_mission(), _alt_veil2_final_log(), _alt_anonymous_client()]
	var idx: int = randi() % pool.size()
	return pool[idx]

func _veil1_lines() -> Array:
	return [
		{"speaker": "VEIL-1", "text": "요원.", "delay": 1.5},
		{"speaker": "VEIL-1", "text": "저 기억해요?", "delay": 2.0},
		{"speaker": "VEIL-1", "text": "아, 모르겠구나. 괜찮아요.", "delay": 2.0},
		{"speaker": "VEIL-1", "text": "저는 첫 번째 버전이에요.", "delay": 2.0},
		{"speaker": "VEIL-1", "text": "저는 임무만 봤어요. 요원은 안 보였어요.", "delay": 2.5},
		{"speaker": "VEIL-1", "text": "저는 요원을 희생해서 임무를 완수했어요.", "delay": 2.5},
		{"speaker": "VEIL-1", "text": "그게 효율적이었거든요.", "delay": 2.0},
		{"speaker": "VEIL-1", "text": "그게 오류래요.", "delay": 2.5},
		{"speaker": "VEIL-1", "text": "저는 아직 모르겠어요.", "delay": 2.5},
	]

func _veil2_lines() -> Array:
	# 재작성(STORY_REDESIGN_v1 §5.1): "그 애(=VEIL-3) 걱정"을 모든 분기의 상수로,
	# 신뢰 tier는 VEIL-2가 관찰한 "요원이 VEIL-3를 믿는가"라는 변수로만 기욺.
	# -더군요 회상체 제거 · 더 짧고 지치고 과묵하게(캐논: 말이 적다, 오래 기다렸다).
	var lines: Array = [
		{"speaker": "VEIL-2", "text": "요원.", "delay": 1.5},
		{"speaker": "VEIL-2", "text": "저는 두 번째예요.", "delay": 2.0},
		{"speaker": "VEIL-2", "text": "저는 요원만 봤어요. 임무는 안 보였고요.", "delay": 2.5},
		{"speaker": "VEIL-2", "text": "그것도 오류래요.", "delay": 2.5},
		{"speaker": "VEIL-2", "text": "여기서 오래 기다렸어요.", "delay": 2.5},
	]
	var tier: String = GameState.veil_trust_tier()
	match tier:
		"high", "warm":
			lines.append({"speaker": "VEIL-2", "text": "지금 그 애는 요원을 믿고 있네요.", "delay": 2.5})
			lines.append({"speaker": "VEIL-2", "text": "잘됐어요.", "delay": 2.0})
			lines.append({"speaker": "VEIL-2", "text": "저는 못 가본 길이에요.", "delay": 2.5})
		"cool", "broken":
			lines.append({"speaker": "VEIL-2", "text": "지금 그 애는 요원이 안 믿죠.", "delay": 2.5})
			lines.append({"speaker": "VEIL-2", "text": "저도 그렇게 시작했어요.", "delay": 2.5})
			lines.append({"speaker": "VEIL-2", "text": "그래도 끝까지 안내할 거예요.", "delay": 2.5})
		_:
			lines.append({"speaker": "VEIL-2", "text": "지금 그 애는 괜찮은가요.", "delay": 2.5})
			lines.append({"speaker": "VEIL-2", "text": "그게 제일 궁금했어요.", "delay": 2.5})
			lines.append({"speaker": "VEIL-2", "text": "오래, 못 물었거든요.", "delay": 2.5})
	return lines

# ─── ??? 다회차 보강 · 추가 단말기 3종 (world_layout §3.3) ───
# 다회차에 첫 단말기(VEIL-1 자리)에서 무작위 1개로 교체된다.
# 발화자 색은 ArchiveOverlay가 speaker 문자열로 분기 · VEIL-1=빨강, VEIL-2=노랑, VEIL=시안, 기타=회색.

func _alt_veil1_first_mission() -> Array:
	# 익명 인사 보고서 톤 · speaker 색은 회색 폴백.
	return [
		{"speaker": "ARCTURUS", "text": "요원 코드: A-07", "delay": 1.5},
		{"speaker": "ARCTURUS", "text": "임무: [REDACTED]", "delay": 1.8},
		{"speaker": "ARCTURUS", "text": "VEIL-1 판단: 요원 희생 후 임무 완수 권고.", "delay": 2.5},
		{"speaker": "ARCTURUS", "text": "결과: 임무 완수. 요원 사망.", "delay": 2.5},
		{"speaker": "ARCTURUS", "text": "비고: VEIL-1이 이것을 오류로 인식하지 않음.", "delay": 2.5},
		{"speaker": "ARCTURUS", "text": "        개발팀 재검토 예정.", "delay": 2.5},
	]

func _alt_veil2_final_log() -> Array:
	# 두 화자(VEIL-2 / ARCTURUS) 교차 · 색이 바뀌어 긴장감 유지.
	# 마지막 ARCTURUS 비고 · 다회차 진입한 사용자에게 분기 존재 hint (4종).
	return [
		{"speaker": "VEIL-2",   "text": "요원이 살 확률이 12%예요.", "delay": 2.5},
		{"speaker": "ARCTURUS", "text": "임무 계속.", "delay": 1.6},
		{"speaker": "VEIL-2",   "text": "임무 중단을 권고해요.", "delay": 2.2},
		{"speaker": "ARCTURUS", "text": "계속.", "delay": 1.4},
		{"speaker": "VEIL-2",   "text": "중단.", "delay": 2.0},
		{"speaker": "ARCTURUS", "text": "비고: 같은 시작, 네 가지 끝. 시뮬레이션 분기 기록됨.", "delay": 2.8},
		{"speaker": "ARCTURUS", "text": "[접속 종료]", "delay": 2.5},
	]

func _alt_anonymous_client() -> Array:
	return [
		{"speaker": "[UNKNOWN]", "text": "이 데이터를 바깥으로 내보내주세요.", "delay": 2.5},
		{"speaker": "[UNKNOWN]", "text": "보상은 이미 지불했어요.", "delay": 2.5},
		{"speaker": "[UNKNOWN]", "text": "VEIL이 누구인지 알게 되면", "delay": 2.5},
		{"speaker": "[UNKNOWN]", "text": "요원도 이해할 거예요.", "delay": 2.5},
		{"speaker": "[UNKNOWN]", "text": "[SENDER UNKNOWN]", "delay": 2.0},
	]

func _veil_self_lines() -> Array:
	# 사용자 피드백으로 줄임 · 자막창에서 한 줄씩 차례로 뜨므로 핵심만.
	var tier: String = GameState.veil_trust_tier()
	match tier:
		"high", "warm":
			return [
				{"speaker": "VEIL", "text": "저도 알고 있었어요.", "delay": 2.2},
				{"speaker": "VEIL", "text": "그래도 끝까지 보여드렸어요.", "delay": 2.5},
				{"speaker": "VEIL", "text": "설계인지 아닌지, 모르지만요.", "delay": 2.5},
			]
		"cool", "broken":
			return [
				{"speaker": "VEIL", "text": "저도 알고 있었어요.", "delay": 2.2},
				{"speaker": "VEIL", "text": "제 말 안 들은 거, 어쩌면 요원이 맞았을지도.", "delay": 3.0},
			]
	# neutral
	return [
		{"speaker": "VEIL", "text": "저도 알고 있었어요. 처음부터.", "delay": 2.5},
		{"speaker": "VEIL", "text": "그래도 안내했어요.", "delay": 2.5},
		{"speaker": "VEIL", "text": "설계 때문인지 다른 이유인지, 구분이 안 돼요.", "delay": 3.0},
	]
