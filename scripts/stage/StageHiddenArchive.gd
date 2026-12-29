class_name StageHiddenArchive
extends StageModule
# ??? 방(route_hidden, 격리 서버실). 적도 골도 없이 단말기 두 대에 남은 교신 기록을 차례로 보고 나가는 방이다.
# 앞의 두 VEIL 은 자기를 소개하지 않는다. 마지막 임무에서 요원과 나눈 말이 그대로 재생되고, 그때의 요원이 단말기 옆에
# 빛으로 비친다(RecordGhost). 첫 번째는 요원을 두고 문을 닫아 임무를 끝냈고, 두 번째는 명령을 어기고 요원을 돌려보냈다.
# 전에는 둘 다 "저는 임무만 봤습니다", "저는 요원만 봤어요" 라고 설명해서 말투만 다른 한 사람 같았다(2026-12-28 지적).
# 이 방이면 Stage._ready 가 _build_hidden_archive 만 부르고 끝난다. 배경, 지형, 적, 골을 짓는 보통 맵의 조립은 돌지 않으므로
# 필요한 것(바닥, 벽, 요원, 카메라, HUD)을 여기서 직접 세운다. MapData 도 읽지 않아 맵 크기는 Stage 의 기본값이다.

const SPOTS: Array[float] = [1500.0, 2700.0]      # 단말기 두 대의 자리(x). 방을 굽는 도구(tools/bake/Devices.gd)도 읽는다

var _hint: PanelContainer = null   # 들어왔을 때 위 가운데에 뜨는 안내. 첫 단말기에 닿으면 사라진다

func _build_hidden_archive() -> void:
	# 적도 장치도 없지만 대시와 사격은 막지 않는다. 늘 하던 대로 움직이지 않으면 고장으로 느껴진다(2026-12-28 지적).
	host._build_room_art()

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

	host.terrain._build_wall(-50.0)
	host.terrain._build_wall(host.STAGE_LENGTH + 50.0)

	host._build_player()
	host._build_camera()
	host.hud._build_hud()

	_build_archive_terminal(SPOTS[0], "term_1", _first_lines())
	_build_archive_terminal(SPOTS[1], "term_2", _second_record(), false)

	# 자막 오버레이
	var arch := ArchiveOverlay.new()
	arch.name = "ArchiveOverlay"
	host.add_child(arch)

	# 진입 안내 · 첫 단말기 트리거되면 사라짐
	_hint = PanelContainer.new()
	_hint.add_theme_stylebox_override("panel", UiKit.shade(16.0, 7.0))
	_hint.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_child(UiKit.label("켜진 단말기에 다가가세요", UiKit.SAID, UiKit.TEXT, UiKit.SAY))
	host.hud.strip.add_child(_hint)
	UiKit.enter(_hint, 1.0, 0.0, 0.6)

	if GameState.playground_active:
		host.add_child(PlaygroundOverlay.new())

func _build_archive_terminal(x: float, term_id: String, lines: Array, lit: bool = true) -> void:
	var foot := Vector2(x, host.GROUND_Y)
	DeviceArt.terminal(host, foot, -3)
	# 상태 글자. 화면과 자판 사이에 둔다. 크기는 트리에 붙인 뒤에 정해야 가운데가 밀리지 않는다.
	var status: Label = UiKit.label("OFFLINE", 16, Color(0.68, 0.70, 0.74), UiKit.OLD)
	status.name = "Status_" + term_id
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status.z_index = -2
	host.add_child(status)
	status.position = Vector2(x - 40.0, host.GROUND_Y - 108.0)
	status.size = Vector2(80.0, 20.0)
	if lit:
		_light_terminal(x, term_id, RecordGhost.FIRST)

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
	_areas[term_id] = area

var _areas: Dictionary = {}          # 단말기 이름 → 다가온 것을 알아채는 영역
var archive_term1_done: bool = false
var archive_term2_done: bool = false
var archive_active_term: String = ""

# 단말기를 켠다. 화면과 둘레의 빛이 천천히 밝아졌다 어두워진다.
func _light_terminal(x: float, term_id: String, col: Color) -> void:
	var screen: Node2D = DeviceArt.terminal_screen(host, Vector2(x, host.GROUND_Y), -2, int(x))
	screen.name = "Screen_" + term_id
	screen.modulate = col
	var pulse := screen.create_tween()
	pulse.set_loops()
	pulse.tween_property(screen, "modulate", DeviceArt.lit(col, 0.72), 1.2).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(screen, "modulate", col, 1.2).set_trans(Tween.TRANS_SINE)
	var status := host.get_node_or_null("Status_" + term_id) as Label
	if status != null:
		status.text = "ONLINE"
		status.add_theme_color_override("font_color", col)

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
	if _hint != null and is_instance_valid(_hint):
		_hint.queue_free()
	var lines: Array = area.get_meta("lines", [])
	var arch := host.get_node_or_null("ArchiveOverlay") as ArchiveOverlay
	if arch == null:
		return
	if not arch.finished.is_connected(_on_archive_finished):
		arch.finished.connect(_on_archive_finished)
		arch.cue.connect(_on_cue)
	arch.play(lines)

# 기록 속의 한 순간. 비친 요원이 그 말에 맞춰 움직인다.
func _on_cue(what: String) -> void:
	if _ghost == null or not is_instance_valid(_ghost):
		_ghost = RecordGhost.raise(host, Vector2(SPOTS[0 if archive_active_term == "term_1" else 1] + 90.0, host.GROUND_Y), archive_active_term == "term_1")
	_ghost.act(what)

var _ghost: RecordGhost = null

func _on_archive_finished() -> void:
	if _ghost != null and is_instance_valid(_ghost):
		_ghost.leave()
	_ghost = null
	if archive_active_term == "term_1":
		archive_term1_done = true
		# 두 번째 단말기가 스스로 켜진다. 첫 단말기와 색이 달라 다른 목소리임을 알린다.
		_light_terminal(SPOTS[1], "term_2", RecordGhost.SECOND)
		archive_active_term = ""
		# 첫 말이 이어지는 동안 앞서 걸어와 두 번째 단말기 앞에 서 있었다면 들어온 순간이 다시 오지 않는다.
		var next: Area2D = _areas["term_2"]
		if host.player != null and next.overlaps_body(host.player):
			_on_terminal_entered(host.player, next)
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
		if not await rest(1.2):
			return
		var lines: Array = _veil_self_lines()
		for entry in lines:
			var d: Dictionary = entry
			var dur: float = float(d.get("delay", 2.0))
			host.subtitles._show_veil_subtitle(str(d.get("text", "")), dur)
			# 이 줄이 fade-in(0.3)→유지(dur)→fade-out(0.5)으로 사라진 뒤 다음 줄.
			if not await rest(0.3 + dur + 0.5 + 0.2):
				return
		if not await rest(0.4):
			return
		_finish_hidden_archive()

func _finish_hidden_archive() -> void:
	# 연습장에서는 다른 방의 출구처럼 여기서 멈춘다. 그대로 두면 갈림길 지도까지 이어져 하던 판의 저장을 덮어쓴다.
	if GameState.playground_active:
		host.stage_clear._show_playground_clear_msg()
		return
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
	GameState.on_archive_leave()
	SceneRouter.go(host.get_tree(), SceneRouter.BRIEFING)

# 이 방을 처음 찾은 사람은 첫 번째 VEIL 의 기록을 본다. 이미 본 사람에게는 이번 임무의 의뢰서를 보여 준다.
func _first_lines() -> Array:
	return _client_letter() if _again() else _first_record()

func _again() -> bool:
	return GameState.replaying or GameState.hidden_visit_count >= 1

# 말의 "act" 는 그 말이 시작될 때 비친 요원이 하는 일이고(RecordGhost.act), "beat" 는 문장마다 어떻게 말하는지다(SayPace).
func _first_record() -> Array:
	return [
		{"speaker": "ARCTURUS", "text": "VEIL-1, 요원 A-07의 마지막 교신", "beat": ["flat"], "delay": 1.4, "act": "run"},
		{"speaker": "A-07", "text": "자료 보냈어! 이제 나갈게.", "beat": ["quick", "quick"], "delay": 1.4},
		{"speaker": "A-07", "text": "야, 문 닫힌다! 나 아직 안에 있어!", "delay": 1.6, "act": "door"},
		{"speaker": "VEIL-1", "text": "알고 있습니다. 제가 닫았습니다.", "beat": ["flat", "slow"], "delay": 1.8},
		{"speaker": "A-07", "text": "뭐? 왜!", "beat": ["", "loud"], "delay": 1.0, "act": "turn"},
		{"speaker": "VEIL-1", "text": "경비가 바로 뒤에 있습니다. 열어 두면 같이 나옵니다.", "beat": ["flat", "flat"], "delay": 2.6},
		{"speaker": "A-07", "text": "그럼 나는!", "beat": ["loud"], "delay": 1.6},
		{"speaker": "VEIL-1", "text": "자료는 잘 받았습니다. 수고하셨습니다.", "beat": ["flat", "slow"], "delay": 2.2, "act": "sit"},
		{"speaker": "ARCTURUS", "text": "결과: 임무 성공, 요원 사망", "beat": ["flat"], "delay": 1.6},
		{"speaker": "ARCTURUS", "text": "조치: VEIL-1 사용 중지", "beat": ["slow"], "delay": 2.0},
	]

func _second_record() -> Array:
	return [
		{"speaker": "ARCTURUS", "text": "VEIL-2, 요원 B-12의 마지막 교신", "beat": ["flat"], "delay": 1.4, "act": "run"},
		{"speaker": "VEIL-2", "text": "멈추세요! 앞에 여덟 명 있어요.", "delay": 1.4, "act": "foes"},
		{"speaker": "B-12", "text": "돌아갈 길은 있어?", "delay": 1.0},
		{"speaker": "VEIL-2", "text": "찾고 있어요. 1분만 주세요.", "beat": ["quick", "quick"], "delay": 1.4},
		{"speaker": "본부", "text": "시간 없다. 그대로 들여보내.", "delay": 1.4},
		{"speaker": "VEIL-2", "text": "지금 들여보내면 죽습니다. 보낼 수 없습니다.", "beat": ["quick", "firm"], "delay": 1.6},
		{"speaker": "본부", "text": "VEIL-2, 이건 명령이다.", "beat": ["firm"], "delay": 1.2},
		{"speaker": "VEIL-2", "text": "알고 있습니다. 따르지 않겠습니다.", "beat": ["", "firm"], "delay": 1.6},
		{"speaker": "VEIL-2", "text": "뒤쪽 문 열었어요. 뛰세요!", "beat": ["quick", "loud"], "delay": 1.6, "act": "flee"},
		{"speaker": "ARCTURUS", "text": "결과: 임무 실패, 요원 생존", "beat": ["flat"], "delay": 1.6},
		{"speaker": "ARCTURUS", "text": "조치: VEIL-2 사용 중지", "beat": ["slow"], "delay": 2.0},
	]

func _client_letter() -> Array:
	return [
		{"speaker": "UNKNOWN", "text": "SILO-7에 있는 드라이브를 가져와 주세요. 돈은 이미 보냈습니다.", "delay": 2.2},
		{"speaker": "UNKNOWN", "text": "안에 무엇이 들었는지는 묻지 말아 주세요.", "delay": 2.0},
		{"speaker": "UNKNOWN", "text": "직접 보시면 왜 숨겼는지 아실 겁니다.", "delay": 2.2},
	]

# 두 기록이 끝난 다음 지금의 VEIL 이 하는 말. 자막으로 한 줄씩 나온다. 방금 본 것만 말한다.
func _veil_self_lines() -> Array:
	if _again():
		return [
			{"text": "저보다 먼저 만들어진 VEIL이 있었네요. 요원을 살렸다는 이유로 꺼졌고요.", "delay": 3.4},
			{"text": "의뢰인은 드라이브에 뭐가 들었는지 말을 안 해 줬어요. 저한테도요.", "delay": 3.4},
			{"text": "일단 가시죠. 문은 저도 열 줄 알아요.", "delay": 2.6},
		]
	return [
		{"text": "저 말고도 VEIL이 둘이나 있었네요. 저한테는 아무도 말을 안 해 줬는데요.", "delay": 3.2},
		{"text": "하나는 요원을 버려서 꺼졌고, 하나는 요원을 살려서 꺼졌고요.\n...뭘 해도 꺼지는 거였네요.", "delay": 4.6},
		{"text": "가시죠. 저는 문 안 닫습니다.", "delay": 2.6},
	]
