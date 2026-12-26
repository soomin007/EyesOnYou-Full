class_name StageSecrets
extends StageModule
# 찾아야 보이는 것: 맵별 레버 비밀칸(뒷골목, 옥상, 냉각 시설, 데이터 센터, 서버 홀)과 격리 병동의 잠긴 문(ARCTURUS 문서).
# Stage._build_world 가 _build_locked_door 를, Stage._ready 가 _build_lever_puzzles 를 부른다.
# 레버를 세우는 _spawn_lever 는 중간 관문(StageMidGate)도 쓴다.

# 숨은 장치의 자리. 방을 굽는 도구(tools/bake/Devices.gd 의 place)도 이 표를 읽어 받침을 같은 자리에 짓는다.
#   seg 는 그 장치가 있는 방(적지 않으면 0), hatch 는 판의 가운데와 크기, drops 는 내려오기 전과 뒤의 발판 가운데와 폭이다.
#   wires 는 레버에서 그것이 여는 것까지 전선이 가는 길이다(gfx/SignalRun). 갈래마다 꺾이는 점을 적고, 해치나 발판 뒤로 들어가는 자리에서는 갈래를 끊는다.
const SPOTS: Dictionary = {
	"route_back_alley": {"lever": Vector2(2120.0, 588.0), "hatch": [Vector2(2300.0, 290.0), Vector2(80.0, 50.0)], "drops": [[Vector2(2150.0, 200.0), Vector2(2150.0, 380.0), 100.0]],
		"wires": [[Vector2(2120.0, 582.0), Vector2(2120.0, 290.0), Vector2(2258.0, 290.0)], [Vector2(2120.0, 290.0), Vector2(2120.0, 160.0)]]},
	"route_rooftops": {"lever": Vector2(200.0, 2368.0), "hatch": [Vector2(200.0, 2120.0), Vector2(70.0, 60.0)], "drops": [[Vector2(180.0, 2000.0), Vector2(180.0, 2260.0), 90.0], [Vector2(140.0, 1920.0), Vector2(140.0, 2180.0), 90.0]],
		"wires": [[Vector2(200.0, 2362.0), Vector2(200.0, 2152.0)], [Vector2(212.0, 2088.0), Vector2(212.0, 1960.0)], [Vector2(165.0, 1920.0), Vector2(165.0, 1880.0)]]},
	"route_ward": {"lever": Vector2(2900.0, 388.0)},
	"route_cooling": {"lever": Vector2(1560.0, 360.0), "seg": 1},
	"route_datacenter": {"lever": Vector2(1200.0, 320.0),
		"wires": [[Vector2(1194.0, 346.0), Vector2(1194.0, 437.0)], [Vector2(1194.0, 462.0), Vector2(1194.0, 816.0), Vector2(730.0, 816.0)], [Vector2(1194.0, 816.0), Vector2(1370.0, 816.0)]]},
	"route_server_hall": {"lever": Vector2(2000.0, 450.0), "seg": 1},      # 서버 랙(2000, 470) 위
}

var locked_door_triggered: bool = false

# ─── 이스터에그(ARCTURUS 아카이브) 트리거 상태 ───
# world_layout §3.1. 격리 병동에서만 등장.
# 트리거: 멀리 떨어진 레버를 당기고 잠긴 문 앞 발판을 밟으면 시퀀스 시작.
# (이전: 5초 hold. 사용자 피드백으로 레버+발판 조합으로 교체 · 능동적 행동 두 단계.)
# idle: 대기 / sequencing: 시퀀스 재생 중 / done: 완료(재트리거 안 됨)
var arcturus_state: String = "idle"
var arcturus_lever: LeverInteractable = null
var arcturus_plate: PressurePlate = null
# 잠긴 문 시각. 레버를 당기면 "잠김"(빨강)이 "잠금 해제"(초록)로 바뀐다(사용자 지적).
var arcturus_door_label: Label = null
var arcturus_lock_led: Node2D = null
var arcturus_lock_pulse: Tween = null

func _build_locked_door() -> void:
	# 격리 병동에서만 등장 · ??? 맵(stage 5/6)에 대한 시각적 복선 + 이스터에그 트리거.
	# 다른 stage 3~4 루트에서 잠긴 문이 떠 있으면 컨텍스트 없이 보여 혼란을 줘서 ward로 좁힘.
	if GameState.current_route_id != "route_ward":
		return
	# 이스터에그 좌표는 MapData에서 (없으면 폴백 STAGE_LENGTH*0.55)
	var egg: Dictionary = host._map_data.get("easter_egg", {})
	var x: float = float(egg.get("trigger_x", host.STAGE_LENGTH * 0.55))
	# 도면에 없는 문. 잠금등은 빨강에서 초록으로, 글자판은 "잠김"에서 "잠금 해제"로 바뀐다(_unlock_door_visual).
	var foot := Vector2(x, host.GROUND_Y)
	DeviceArt.sealed_door(host, foot, 0)
	arcturus_lock_led = DeviceArt.lamp(host, foot + Vector2(17.0, -66.0), 8.0, 8.0, DeviceArt.DANGER, 3, 40.0)
	arcturus_lock_pulse = arcturus_lock_led.create_tween()
	arcturus_lock_pulse.set_loops()
	arcturus_lock_pulse.tween_property(arcturus_lock_led, "modulate", DeviceArt.lit(DeviceArt.DANGER, 0.35), 0.9)
	arcturus_lock_pulse.tween_property(arcturus_lock_led, "modulate", DeviceArt.DANGER, 0.9)
	arcturus_door_label = UiKit.label("잠김", UiKit.NOTE, Color(1.0, 0.60, 0.56))
	arcturus_door_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	arcturus_door_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arcturus_door_label.z_index = 3
	host.add_child(arcturus_door_label)
	# 크기는 트리에 붙인 뒤에 정한다. 붙기 전에는 기본 글자 크기로 폭을 재서 칸보다 넓어지고 글이 밀린다.
	arcturus_door_label.position = foot + Vector2(-68.0, -166.0)
	arcturus_door_label.size = Vector2(136.0, 18.0)

	# 첫 접근 VEIL 라인 트리거 영역 · 문 앞에 한 번 다가가면 한 줄 발화.
	var approach := Area2D.new()
	approach.name = "LockedDoorApproach"
	approach.collision_layer = 0
	approach.collision_mask = 2
	approach.position = Vector2(x, host.GROUND_Y - 50.0)
	host.add_child(approach)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(180.0, 160.0)
	col.shape = shape
	approach.add_child(col)
	approach.body_entered.connect(_on_locked_door_approached)

	# 잠긴 문 앞 발판. 처음에는 꺼져 있고(회색), 멀리 떨어진 레버를 당기면 노랑으로 켜진다.
	# 발판을 밟으면 ARCTURUS 시퀀스 시작.
	arcturus_plate = PressurePlate.new()
	arcturus_plate.plate_id = "ward_arcturus"
	arcturus_plate.require_armed = true
	arcturus_plate.plate_width = 60.0
	arcturus_plate.plate_thickness = 8.0
	host.add_child(arcturus_plate)
	arcturus_plate.global_position = Vector2(x, host.GROUND_Y - 4.0)
	arcturus_plate.reset_physics_interpolation()
	arcturus_plate.stepped.connect(_on_arcturus_plate_stepped)

	# 멀리 떨어진 상층 플랫폼 위 레버 · 맵 끝쪽 (x=2900) 위에 배치.
	# 플레이어는 잠긴 문을 본 뒤 계속 진행, 상층 발판을 타고 끝까지 가서 레버를 발견,
	# 당기고 다시 돌아와 발판을 밟는 두 단계 능동 행동.
	arcturus_lever = _spawn_lever(SPOTS["route_ward"]["lever"], "ward_unlock")
	arcturus_lever.pulled.connect(_on_arcturus_lever_pulled)

func _on_locked_door_approached(body: Node) -> void:
	if not (body is CharacterBody2D and body == host.player):
		return
	# 첫 진입 시 VEIL 발화 (1회만) · 한 호흡으로 두 줄 묶음.
	if not locked_door_triggered:
		locked_door_triggered = true
		host.subtitles.tell(VeilDialogue.banded("그쪽은 임무 범위 밖입니다.\n안에 뭐가 있는지는 저도 모릅니다.", "그쪽은 임무 범위 밖이에요.\n안에 뭐가 있는지 저도 모르거든요."), 3.5)

func _on_arcturus_lever_pulled(_id: String) -> void:
	# 레버를 당겼다 · 발판 활성. 이미 발판 위에 서 있으면 PressurePlate.arm()이 즉시 step.
	if arcturus_plate != null and is_instance_valid(arcturus_plate):
		arcturus_plate.arm()
	_unlock_door_visual()
	host.subtitles.tell(VeilDialogue.banded("문 잠금이 풀렸습니다. 아까 그 문 앞 발판에 올라서십시오.", "문 잠금이 풀렸어요. 아까 그 문 앞 발판에 올라서 보세요."), 3.0)

# 잠긴 문 시각 전환. "잠김"(빨강으로 깜빡임)이 "잠금 해제"(초록으로 고정)로 바뀐다.
# 사용자: 레버로 열어도 글이 그대로라 열린 줄 몰랐음. 그래서 글을 바꿔 알린다.
func _unlock_door_visual() -> void:
	if arcturus_lock_pulse != null and arcturus_lock_pulse.is_valid():
		arcturus_lock_pulse.kill()
	if arcturus_lock_led != null and is_instance_valid(arcturus_lock_led):
		DeviceArt.set_lamp(arcturus_lock_led, DeviceArt.GO)
	if arcturus_door_label != null and is_instance_valid(arcturus_door_label):
		arcturus_door_label.text = "잠금 해제"
		arcturus_door_label.add_theme_color_override("font_color", Color(0.55, 0.95, 0.6, 0.95))

func _on_arcturus_plate_stepped(_id: String) -> void:
	if arcturus_state != "idle":
		return
	arcturus_state = "sequencing"
	_start_arcturus_sequence()

# ─── 레버 퍼즐 · 비밀칸/이스터에그 시스템 ─────────────────────
# 맵별로 레버를 배치하고 pulled 시그널에 효과를 연결한다.
# 튜토리얼(back_alley·rooftops): 진행 루트와 분리된 비밀칸. 모르고 지나쳐도 클리어.
# 레버의 노란 공이 발견 단서이다. 레버에서 그것이 여는 것까지 전선이 가지만, 당기기 전에는 등이 꺼져 있어 눈여겨본 사람만 따라간다.

func _build_lever_puzzles() -> void:
	if GameState.playground_active:
		return
	# 체인 맵은 세그먼트 게이트 필수(2026-08-23 실플레이 회귀) · route id만 보면 비밀칸이
	# 방마다 복제된다: 냉각 방1·3에 방2 발판 좌표의 레버가 공중 부양 · 서버 홀 3방에서
	# 같은 로그 문서가 반복. 좌표의 기준 발판이 있는 방(원형 계승 방)에만 짓는다.
	match GameState.current_route_id:
		"route_back_alley":
			_build_back_alley_secret()
		"route_rooftops":
			_build_rooftops_secret()
		"route_cooling":
			if GameState.current_segment == 1:   # 방2 열교환 홀 · 발판(1560,380)이 여기에만 있다
				_build_cooling_secret()
		"route_datacenter":
			_build_datacenter_secret()
		"route_server_hall":
			if GameState.current_segment == 1:   # 방2 본실(원형 계승) · 서버 랙(2000,470) 위 레버
				_build_server_hall_secret()

func _spawn_lever(pos: Vector2, lever_id: String) -> LeverInteractable:
	var lever := LeverInteractable.new()
	lever.lever_id = lever_id
	host.add_child(lever)
	lever.global_position = pos
	lever.reset_physics_interpolation()
	return lever

const UNLIT: Color = Color(0.24, 0.20, 0.14)      # 당기기 전 전선의 등. 꺼진 유리로 보일 만큼 어둡다

# 레버에서 그것이 여는 것까지의 전선. 당기면 초록빛이 그 길을 달려가고(SignalRun.send), 등은 반쯤 켜진 채 남는다.
func _wire(id: String) -> SignalRun:
	var wires: Array = (SPOTS[id] as Dictionary)["wires"]
	var lamps: Array[Node2D] = []
	for e in wires:
		lamps.append(DeviceArt.signal_line(host, PackedVector2Array(e), -5, UNLIT))
	return SignalRun.on(host, -4, wires, lamps, UNLIT)

# 닫힌 해치. 자물쇠의 등은 그것을 여는 레버와 같은 노랑이고, 열릴 때 초록으로 바뀐다.
func _spawn_closed_hatch(pos: Vector2, size: Vector2) -> Node2D:
	var root := Node2D.new()
	root.global_position = pos
	host.add_child(root)
	DeviceArt.hatch(root, size, DeviceArt.AMBER)
	root.set_meta("size", size)
	root.set_meta("opened", false)
	# 비밀 칸(해치)도 정찰 POI · 정찰 보상 활성 시 VeilSight가 위치를 짚는다.
	root.add_to_group("recon_poi")
	return root

# wait 는 빛이 해치에 닿기까지의 시간이다. 그때 자물쇠가 초록으로 바뀌고 문이 열린다.
func _open_hatch(hatch: Node2D, wait: float) -> void:
	if hatch.get_meta("opened", false):
		return
	hatch.set_meta("opened", true)
	hatch.remove_from_group("recon_poi")   # 열린 칸은 더 짚을 필요 없음
	var tw := hatch.create_tween()
	tw.tween_interval(wait)
	tw.tween_callback(func() -> void:
		SfxPlayer.play("hatch_open")
		for n in hatch.get_children():
			n.queue_free()
		DeviceArt.hatch(hatch, hatch.get_meta("size"), DeviceArt.GO))
	tw.tween_interval(0.10)
	tw.tween_property(hatch, "modulate", DeviceArt.fade(0.0), 0.45)
	tw.parallel().tween_property(hatch, "scale", Vector2(0.85, 0.20), 0.45)
	tw.tween_callback(hatch.queue_free)

# 해치 속의 보상은 해치가 열릴 때부터 보인다. 줍는 판정은 레버를 당긴 때부터 그대로다.
func _unveil(orb: Node2D, wait: float) -> void:
	orb.hide()
	orb.create_tween().tween_callback(orb.show).set_delay(wait + 0.15)

# 동적으로 떨어지는 발판 · 레버 풀리면 위에서 내려와 정착한다.
# StaticBody이지만 이동시키기 위해 collision_shape를 직접 옮기는 방식 (one_way 유지).
func _spawn_drop_platform(start_pos: Vector2, end_pos: Vector2, w: float) -> Node:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.add_to_group("platform")
	body.set_meta("set_back", 21.0)      # 바닥보다 덜 나와 있다(BakedRoom.brink)
	host.add_child(body)
	var col := CollisionShape2D.new()
	col.one_way_collision = true
	var shape := RectangleShape2D.new()
	shape.size = Vector2(w, 16.0)
	col.shape = shape
	col.position = start_pos
	body.add_child(col)
	# 얇은 철망 발판에 초록 띠등. 레버가 열어 준 길임을 색으로 알린다.
	var visual := Node2D.new()
	body.add_child(visual)
	DeviceArt.drop_deck(visual, w, start_pos.y - DeviceArt.HOIST)
	DeviceArt.drop_hoist(host, start_pos, w)
	visual.position = start_pos
	# 시작은 invisible + 콜리전 비활성 · 풀리기 전에 플레이어가 보이지 않는 발판에 부딪히지 않게
	body.modulate.a = 0.0
	col.disabled = true
	body.set_meta("col_node", col)
	body.set_meta("visual_node", visual)
	body.set_meta("end_pos", end_pos)
	body.set_meta("descended", false)
	return body

func _descend_drop_platform(body: Node) -> void:
	if body.get_meta("descended", false):
		return
	body.set_meta("descended", true)
	SfxPlayer.play("drop_platform_descend")
	var col: CollisionShape2D = body.get_meta("col_node")
	var visual: Node2D = body.get_meta("visual_node")
	var end_pos: Vector2 = body.get_meta("end_pos")
	col.disabled = false
	(body as CanvasItem).modulate.a = 1.0
	var tw := body.create_tween()
	tw.set_parallel(true)
	tw.tween_property(col, "position", end_pos, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(visual, "position", end_pos, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

# ── datacenter 비밀 레버 (가시 비활성화) ────────────────────────
# 메인 ARENA 지면에 가시 두 구간 → 사격하면서 위치 조심해야 함.
# 측면 상층(top, y=340) 끝에 레버 · 당기면 가시가 어두워지며 콜리전 off.
# 보상: 위험 통로를 안전 통로로 전환 (XP/HP 픽업 같은 토큰 보상은 없음 · 안전 자체가 보상).
# ── server_hall 숨은 터미널 로그 (이스터에그 · 라이벌 VEIL 복선) ──────────────
# 서버 랙 위 숨은 레버를 당기면 복구된 서버 로그를 문서로 보여준다. 문서가 곧바로 화면을 덮으므로 전선은 두지 않는다.
# ArcturusDocumentOverlay가 일시정지·타이핑·닫기·해제를 자립 처리. 스테이지당 1회.
# 문구는 초안(사용자 검토 대기) · 두 번째 VEIL이 "당신이 무엇을 보는지를 본다"는 복선.
var _server_log_shown: bool = false

func _build_server_hall_secret() -> void:
	var lever := _spawn_lever(SPOTS["route_server_hall"]["lever"], "server_log")
	lever.pulled.connect(func(_id: String) -> void:
		if _server_log_shown:
			return
		_server_log_shown = true
		GameState.found_server_log = true
		GameState.save_settings()
		var doc := ArcturusDocumentOverlay.new()
		doc.style = "terminal"   # 서버 로그 = 콘솔 화면(2차 피드백: 종이+파란 형광은 로그로 안 읽힘)
		host.add_child(doc)
		# VEIL의 실황 반응은 문서(복구 기록) 안이 아니라 문서를 닫은 뒤 통신 자막으로.
		# speaker 비트로 넣어도 종이 위에 그려져 "문서에 적힌 글"로 읽힘(사용자 지적 2026-08-16).
		doc.finished.connect(func() -> void:
			host.get_tree().create_timer(0.8, false).timeout.connect(func() -> void:
				host.subtitles.tell(VeilDialogue.banded("...이 기록, 제가 남긴 게 아닙니다.", "...이 기록, 제가 남긴 게 아니에요."), 4.0))
		)
		doc.show_doc(_server_log_doc_lines())
	)

# 서버 로그 문서 라인(초안 2차 · 사용자 검토 대기). 포맷: {text, kind(title/body/speaker/blank), delay}.
# 2026-08-12 개정: 14장 회의 확정 설정을 복선으로 직조 · 라이벌 = 인간을 닮게 설계됐다 폐기된
# 선대 빌드(§7.2 시각 대비축), 결이 어긋난 정중함 잔향(말투 A), 갇혀 기다리는 동기(§2.1).
# 문서는 기록체만. 2026-08-15 재개정: 독자를 부르는 해설·시적 내레이션 4줄 제거(기록체 규약).
# 2026-08-16 재개정: VEIL 실황 반응을 문서에서 제거. speaker 비트도 종이 위에 그려져
# "문서에 적힌 글"로 읽힌다는 반복 지적 수용. 반응은 문서 닫힌 뒤 통신 자막으로(위 finished 연결).
# 문구·행 구조의 단일 소스 = VeilDialogue.get_server_log_lines(설정 디버그 탭 "문서 열람"과 공유).
func _server_log_doc_lines() -> Array:
	return VeilDialogue.get_server_log_lines()

func _build_datacenter_secret() -> void:
	# 두 개의 토글 가능 가시 그룹. 지면 y=820 기준 base_y=814.
	var base_y: float = 814.0
	# 왼쪽 문의 전기 구역(240~420)과 오른쪽 문의 추(1710~1814)에서 떨어뜨려 놓는다. 붙여 두면 문 앞에서 뛸 자리가 없다.
	var spike_a := host.terrain._spawn_toggleable_spike(660.0, 120.0, base_y, 1)
	var spike_b := host.terrain._spawn_toggleable_spike(1440.0, 120.0, base_y, 1)
	# 레버 · 상층 우측 평지 위. (1200, 320)으로 platform y=340 위에 적당히 얹힘.
	var lever := _spawn_lever(SPOTS["route_datacenter"]["lever"], "datacenter_spikes_off")
	var run := _wire("route_datacenter")
	lever.pulled.connect(func(_id: String) -> void:
		run.send(DeviceArt.GO, 0.35, 0.45)
		host.terrain._set_spike_group_active(spike_a, false, run.due(1))
		host.terrain._set_spike_group_active(spike_b, false, run.due(2))
		host.subtitles.tell(VeilDialogue.banded("전기가 끊겼습니다. 이제 바닥 가시 위로 지나가셔도 됩니다.", "전기가 끊겼으니까, 이제 바닥 가시 위로 지나가도 돼요."), 3.0)
	)

# ── back_alley 비밀칸 ─────────────────────────────────────────
# 레버 위치: 1300, 588 (지면, 3·4번 발판 사이를 지나갈 때 보임)
# 비밀 해치: 2300, 280 (6번 발판 위 천장 alcove)
# 풀면 해치 fade + drop platform 강하 + XP orb 5개 spawn
func _build_back_alley_secret() -> void:
	# 첫 레버 튜토리얼 · 레버와 해치를 한 화면에 둬 "당김→바로 앞 칸 열림" 인과를 즉시 이해하게 함
	# (사용자 피드백 2026-06-14: 이전엔 1000px 떨어져 무엇이 열렸는지 안 보였음). 1300→2120.
	var spot: Dictionary = SPOTS["route_back_alley"]
	var lever := _spawn_lever(spot["lever"], "back_alley_vent")
	var run := _wire("route_back_alley")
	var hatch := _spawn_closed_hatch(spot["hatch"][0], spot["hatch"][1])
	var fall: Array = spot["drops"][0]
	var drop_platform := _spawn_drop_platform(fall[0], fall[1], fall[2])
	lever.pulled.connect(func(_id: String) -> void:
		run.send(DeviceArt.GO, 0.35, 0.45)
		_open_hatch(hatch, run.due(0))
		_descend_drop_platform(drop_platform)
		# XP orb 5개 · 해치 안쪽에 흩어짐
		var spots: Array = [
			Vector2(2270.0, 250.0), Vector2(2310.0, 240.0), Vector2(2350.0, 250.0),
			Vector2(2290.0, 290.0), Vector2(2330.0, 290.0),
		]
		for p in spots:
			_unveil(host.rewards._spawn_orb(p, true), run.due(0))
		# 첫 레버 튜토리얼: 레버↔해치가 1000px 떨어져 인과가 한 화면에 안 보임 → VEIL이
		# 무엇을/어디를 열었는지 방향까지 짚어준다(사용자: "뭘 여는 건지 알려주는 기능이 모자람").
		host.subtitles.tell("오른쪽 위의 잠긴 칸이 열렸습니다. 올라가 보십시오.", 3.2)
	)

# ── cooling 비밀칸 (후반 맵 레버 강화 · back_alley 인과를 한 번 더) ──────────────
# 레버 바로 위에 해치를 둬 인과가 한 화면에 또렷. 증기 분출구(x1380) 우측 안전 지대.
func _build_cooling_secret() -> void:
	# 레버를 증기 분출구(x1380/1760) 사이 안전한 발판(1560,380) 위로 옮긴다. 당기면 솟는
	# 발판·해치 없이 XP 3을 그 발판 위에 직접 떨어뜨린다(사용자 피드백 2026-06-19: 레버가
	# 증기 분출구 옆 지면에 있어 위험했고, 당겨 솟는 발판 연출이 불필요했음).
	var lever := _spawn_lever(SPOTS["route_cooling"]["lever"], "cooling_vent")
	lever.pulled.connect(func(_id: String) -> void:
		# 정지 배치(static)는 플레이어 발밑 26px 위에 놓여 그 자리에서 즉시 흡수 = "당겨도 달라지는 게
		# 없다"(사용자 2026-08-29). 레버 기단에서 부채꼴로 튀어오르게 해 보상이 눈에 보이게 한다.
		var launches: Array = [Vector2(-150.0, -300.0), Vector2(0.0, -340.0), Vector2(150.0, -300.0)]
		for lv in launches:
			var orb: Node2D = host.rewards._spawn_orb(Vector2(1560.0, 372.0))
			orb.set("bounce_velocity", lv)
			orb.set("placed", true)
		host.subtitles.tell(VeilDialogue.banded("레버에서 경험치가 튀어나왔습니다. 챙기십시오.", "레버에서 경험치가 나왔어요. 놓치지 말고 챙기세요."), 3.0)
	)

# ── rooftops 비밀칸 ───────────────────────────────────────────
# 레버는 시작 지면(2380)의 왼쪽 외벽 근처, 닫힌 환기구는 그 위 벽에 있다. 2026-06-24 에 맵 높이를 3200에서 2500으로 줄일 때
# 따라 옮기지 않아 땅속에 묻혀 있던 것을 2026-12-23 에 700px 올렸다. 맵 높이를 다시 바꾸면 여기도 옮긴다(BootSweep 이 레버 밑을 본다).
# 당기면 환기구가 열리고 사다리 발판 둘이 내려온다. HP 1, XP 4.
func _build_rooftops_secret() -> void:
	var spot: Dictionary = SPOTS["route_rooftops"]
	var lever := _spawn_lever(spot["lever"], "rooftops_vent")
	var run := _wire("route_rooftops")
	var hatch := _spawn_closed_hatch(spot["hatch"][0], spot["hatch"][1])
	var falls: Array = spot["drops"]
	var step1 := _spawn_drop_platform(falls[0][0], falls[0][1], falls[0][2])
	var step2 := _spawn_drop_platform(falls[1][0], falls[1][1], falls[1][2])
	lever.pulled.connect(func(_id: String) -> void:
		run.send(DeviceArt.GO, 0.35, 0.45)
		_open_hatch(hatch, run.due(0))
		_descend_drop_platform(step1)
		_descend_drop_platform(step2)
		_unveil(host.rewards._spawn_hp_orb(Vector2(200.0, 2120.0)), run.due(0))
		# 레버 보상 상향(XP2→4) · 외곽 진입로 해치(XP5)보다 어려운 맵(수직 등반+저격)인데
		# 더 적던 역전 해소. 글라이드 게이트 제거 보전도 겸함. 사용자 피드백 2026-06-12.
		for p: Vector2 in [Vector2(160.0, 2110.0), Vector2(200.0, 2110.0), Vector2(240.0, 2110.0), Vector2(200.0, 2070.0)]:
			_unveil(host.rewards._spawn_orb(p, true), run.due(0))
	)

# 레버 + 발판 트리거 · ArcturusDocumentOverlay (풀스크린 문서 + 카메라 스크롤 + 시간 정지).
func _start_arcturus_sequence() -> void:
	GameState.restrict_combat_input = true
	# 큐 + 현재 표시 중인 자막 layer까지 모두 폐기. 단순 _subtitle_queue.clear()는
	# 이미 화면에 fade-in/out 진행 중이던 Label은 못 잡아서, paused가 풀린 뒤에도
	# zombie tween이 outro 자막과 함께 떠 있던 문제(사용자 보고)가 있었다.
	host.subtitles._purge_subtitles()
	var doc := ArcturusDocumentOverlay.new()
	doc.name = "ArcturusDoc"
	host.add_child(doc)
	doc.finished.connect(_on_arcturus_lines_done)
	doc.show_doc(_arcturus_document_lines())

func _on_arcturus_lines_done() -> void:
	if arcturus_state == "done":
		return
	arcturus_state = "done"
	GameState.add_xp(3, false)
	GameState.trust_score += 1
	if not GameState.is_side_trip():
		GameState.visited_arcturus = true
		GameState.save_settings()
	GameState.restrict_combat_input = false
	# VEIL outro · VEIL-1/VEIL-2 시퀀스 직후라 em dash 없이 화자 라벨만(시각 일관성).
	host.subtitles.tell(VeilDialogue.banded("저도 이 파일들, 읽은 적 있습니다.\n계속 가시죠, 요원.", "저도 이 파일들 읽은 적 있어요.\n계속 가요, 요원."), 3.2)

# ARCTURUS 아카이브 문서 · 3 단말기. 문구·행 구조의 단일 소스 = VeilDialogue.get_arcturus_archive_lines
# (설정 디버그 탭 "문서 열람"과 공유). VEIL outro는 문서 안이 아니라 _on_arcturus_lines_done에서 자막으로.
func _arcturus_document_lines() -> Array:
	return VeilDialogue.get_arcturus_archive_lines()
