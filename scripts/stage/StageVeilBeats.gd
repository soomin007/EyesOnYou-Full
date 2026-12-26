class_name StageVeilBeats
extends StageModule
# 맵을 지나며 나오는 VEIL 의 말과 VEIL 의 시야: 진입 멘트, 첫 드론, 격리 병동 복선, 시야 붕괴, 위협 표식(VeilSight)과 전파 간섭,
# 맵 데이터의 진행 자막(route_lines), 함정과 둥지 저격수 경고. 자막을 그리는 일은 StageSubtitles 가 한다.
# 셋업은 Stage._ready 와 _build_world 가, 두 경고(_tick_trap_warning, _tick_avoid_warning)는 Stage._process 가 부른다.

# 전파 간섭 펄스(중계소 시그니처) · MapData "interference" 키가 있으면 생성.
# blackout은 VeilSight 자체가 없어(_setup_veil_sight early-return) 자동 무효.
func _build_interference() -> void:
	var cfg: Dictionary = host._map_data.get("interference", {})
	if cfg.is_empty() or _veil_sight == null or not is_instance_valid(_veil_sight):
		return
	var node := Interference.new()
	host.add_child(node)
	node.setup(cfg, _veil_sight)

# ─── VEIL 실수 스크립트 ─────────────────────────────────────
# 의도된 작은 균열 · VEIL이 한 번 틀리고 짧게 인정한다.
# Stage 0과 Stage 2에서 각 한 번씩 (1회 플래그).

var act3_vision_triggered: bool = false
var _veil_sight: VeilSight = null

func _setup_veil_mistakes() -> void:
	if GameState.playground_active:
		return
	# 격리 병동 통과 시 ??? 맵 복선 (stage 3 또는 4).
	# x=900 · 진입 직후 분기 결정 전에 분위기 깔리도록 일찍 트리거.
	if GameState.current_route_id == "route_ward":
		# 한 줄에 합쳐 큐 부담 최소화 · 이전 3줄(...,오래됐어요,봉인했는지 몰라요)이
		# 이스터에그 paused 동안 쌓였다가 풀린 뒤 줄줄이 표시되어 겹친 듯 보이던 문제.
		_say_at(900.0, VeilDialogue.banded("이 근처에 전기를 쓰는 층이 하나 더 있습니다. 그런데 가는 길이 안 보입니다.", "전기를 쓰는 층이 하나 더 있어요. 그런데 가는 길이 안 보이네요. 신경 쓰이게."), 3.6)
	# 튜토리얼을 마친 사람은 브리핑에서 첫인사를 듣지 않았다. 첫 경비를 지나 다음 경비를 만나기 전에 나머지를 말한다.
	if GameState.current_route_id == SceneRouter.FIRST_ROUTE and GameState.current_segment == 0 and GameState.current_stage == 0 \
			and GameState.death_count == 0 and VeilDialogue.met_in_training():
		_say_at(860.0, VeilDialogue.INTRO_RADIO, 6.0)
	# 진입 직후 한 줄 안내 · 모든 루트가 RouteData.entry_comment를 가짐.
	# "어디로 가야 하나" "이 맵의 위협이 뭔가"를 단숨에 통보. 사용자: 맵 진입 멘트 리뉴얼.
	# 시야 역전 onset 맵은 "진입부터 붕괴" · 일반 entry_comment 대신 역전 멘트 한 줄만 진입에 띄워 자막
	# 겹침 없이 깔끔하게(VeilSight는 이미 degraded로 시작). 그 외 맵은 평소대로 entry_comment.
	if GameState.veil_reversal_pending:
		host.subtitles._show_veil_subtitle(_act3_vision_line(GameState.current_stage), 4.4, false, true)
	elif GameState.current_segment == 0 and host.hall.greets():
		# 방 체인 중간 방(세그먼트 1+)은 진입 멘트 반복 안 함 · 첫 방에서 이미 들었다.
		var entry: String = ""
		var entry_rep: String = ""
		for r in RouteData.ALL_ROUTES:
			if r.get("id", "") == GameState.current_route_id:
				# 어투 밴드 스윕(2026-08-21): 기본 = 중립 보고체, warm 밴드는 _warm 변형(없으면 기본).
				var way: String = "entry_comment_high" if RouteData.from_high() and r.has("entry_comment_high") else "entry_comment"
				entry = VeilDialogue.banded(str(r.get(way, "")), str(r.get(way + "_warm", "")))
				entry_rep = str(r.get("entry_comment_replay", ""))
				break
		# 다회차(완주 1회+/리플레이)면 그 맵의 진입 멘트 변형을 우선(있을 때만). 없으면 1회차 멘트.
		if GameState.is_replay_run() and entry_rep != "":
			entry = entry_rep
		if entry != "":
			# 맵 진입 첫 멘트 · 빠른 fade-in(0.12s) + 긴 표시(4.5s)로 진입 직후 바로/오래 인지되게.
			host.subtitles._show_veil_subtitle(host.night.greet(entry), StageNight.HELLO, false, true)
			host.subtitles.seek(RouteData.entry_about(GameState.current_route_id), StageNight.HELLO)
	# 막1→막2 문턱(B-4) · 런 첫 드론 맵 진입 시 VEIL 1회 반응(진입 멘트 뒤 지연).
	_arm_drone_intro()
	# ACT3 시야 역전 · onset은 위 진입 멘트로 소비(아래는 veil_degraded 가드로 early-return되는 fallback).
	_arm_act3_vision_subtitle()

# 막1→막2 문턱(B-4) · 막1은 인간 경비만(드론 0)이라, 런에서 드론이 처음 깔린 맵(막2+)에 들어서면
# "기계가 깨어났다"를 VEIL이 1회 짚어준다. 진입 멘트(4.5s)와 안 겹치게 지연. 플래그는 *발동 시* 세워
# 발동 전 사망/재시도엔 다시 armed → 살아남으면 그때 1회 발동(한 번 떴으면 런 내내 재발동 없음).
func _arm_drone_intro() -> void:
	if GameState.story_mode or GameState.playground_active:
		return
	if GameState.knows("drone"):
		return
	if GameState.act_for_stage(GameState.current_stage) < 1:
		return  # 막1(드론 없음) 안전 가드
	var enemies: Dictionary = host._map_data.get("enemies", {})
	var drones: Array = enemies.get("drone", [])
	if drones.is_empty():
		return
	# 드론이 화면에 들어왔을 때 말한다. 불이 막 꺼졌으면 그 이야기만 하고, 드론 이야기는 드론이 있는 다음 방에서 한다.
	host.subtitles.tell(_drone_intro_line(), 4.0, "drone", {"first": true, "topic": "drone", "over": func() -> bool: return LightsOut.on})

# 재작성(2026-08-22 사용자: "떨어뜨려요"의 목적어 누락 + "위도 같이 봐요"는 요원에게 할 말이
# 아님) · 전 밴드 보고체 정합: 떨어뜨리는 것 = 폭탄을 명시, 지시는 "확인하십시오/챙기세요".
func _drone_intro_line() -> String:
	match GameState.veil_register_band():
		"cold":
			# EN: "That's a drone. Run, and it bombs ahead of you. Stand still, and it bombs you. Watch for the drop
			#      and move."
			# ("부유 유닛" = 내부 용어 지적 · 무맥락 검수 1차, 2026-08-23)
			return "드론입니다. 달리면 가는 쪽 앞에, 서 있으면 그 자리에 폭탄을 떨어뜨립니다. 떨어지는 걸 보고 비키십시오."
		"warm":
			# EN: "That's a drone. Run, and it bombs ahead of you. Stand still, and it bombs you. Watch for the drop,
			#      then move."
			return "드론이에요. 달리면 가는 쪽 앞에, 서 있으면 그 자리에 폭탄을 떨어뜨려요. 떨어지는 걸 보고 비키세요."
		_:
			# EN: "That's a drone. It aims its bombs by the way you move. If it were me, I'd change direction the
			#      second I saw one drop."
			return "드론입니다. 요원이 움직이는 걸 보고 폭탄 떨어뜨릴 자리를 정합니다. 저라면 폭탄이 보이는 순간 방향부터 바꾸겠습니다."

# 요원이 이 자리를 처음 지날 때 한 번 말한다.
func _say_at(trigger_x: float, line: String, seconds: float) -> void:
	var area := Area2D.new()
	area.name = "VeilLine"
	area.collision_layer = 0
	area.collision_mask = 2
	area.position = Vector2(trigger_x, host.GROUND_Y - 50.0)
	host.add_child(area)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(120.0, 200.0)
	col.shape = shape
	area.add_child(col)
	area.body_entered.connect(func(body: Node) -> void:
		if body != host.player or area.is_queued_for_deletion():
			return
		area.queue_free()
		host.subtitles.tell(line, seconds))

# ─── ACT3 인게임 시야 역전 자막 (v3 §4 ★) ─────────────────────
# 최고조 비트("이제 요원이 VEIL 대신 본다")를 *플레이 중* 한 번 띄운다. 브리핑(ENTER로 스킵 가능)에만
# 싣지 않고 플레이필드 자막으로 한 번 더 박아 스킵 불가하게 · §1-2(단일 채널 의존) 해결.
# POSITION 골 맵은 진행 ~62% 지점을 가로지르는 트리거 밴드로, 트래버스가 없는 ARENA(보스/datacenter)는
# 진입 멘트가 가신 뒤 지연 자막으로. ACT3에서만(일반 stage5+/스토리 s3), 회당 1회.
func _arm_act3_vision_subtitle() -> void:
	var stage: int = GameState.current_stage
	# 비상 탈출로는 "탈출" 비트 · 시야 붕괴 아크에서 제외(스토리 stage4는 아래 조건으로 이미 빠지지만,
	# 일반 모드 stage6은 stage>=5에 걸려 여기서 재발동되므로 route로 명시 차단). 사용자: 탈출 맵은 붕괴 꺼져야 함.
	if GameState.current_route_id.begins_with("route_escape"):
		return
	# 시야 역전(reversal)은 딱 한 번만 발동 · 이미 붕괴된 뒤 후속 맵은 _arm_degraded_hazard_warning이
	# "여기 잘 못 봐요" 경고를 맡는다. 여기서 또 reversal 자막+begin_degradation을 내면 중복이라 가드.
	if GameState.veil_degraded:
		return
	# 일반 모드: 보스(lab=ARENA, 잡몹 없어 마커 무의미)·탈출 직전의 *잡몹 전투 맵*(데이터센터 등, index 4)에서
	# 역전을 실연한다. 기존 stage>=5는 보스/탈출에서만 떠 시각이 전투 맵에 안 내려앉고 대사 아크(stage4~)와
	# 어긋났음(사용자 보고). → 막3(마지막 막) 첫 후보 전투 맵에서 1회 발동(위 veil_degraded 가드로 중복 없음).
	# 스토리 ACT3 = 보스 직전(ward/testing_grounds, stage 2)에서 먼저 · 보스(stage 3, ARENA)는 마커 무의미라 제외.
	# 막 경계 판정은 GameState.is_late_act로 통일(스토리 s2~3 / 본편 마지막 막).
	var is_act3: bool = GameState.is_late_act(stage)
	if not is_act3 or (GameState.story_mode and NightRules.on):      # 어두운 방이라 다음 구역으로 미뤘다(StageNight.ready_room)
		return
	var line: String = _act3_vision_line(stage)
	if line == "":
		return
	# 트래버스가 없는 ARENA(FIXED 카메라) · 위치 트리거가 무의미하니 진입 멘트 뒤 지연 자막으로.
	# 사용자: "안 보인다 시점이 너무 늦다" → 4.8→3.0s로 앞당김.
	if host._goal_type != "POSITION":
		var tw := host.create_tween()
		tw.tween_interval(3.0)
		tw.tween_callback(_fire_act3_vision.bind(line))
		return
	# 진행 방향(시작 → 골)의 ~48% 지점에 진행 축을 가로지르는 트리거 밴드(사용자: 역전이 너무 늦음 → 62%→48%).
	# 세로 맵은 폭 전체를, 가로 맵은 높이 전체를 덮어 어느 발판/높이로 지나도 통과하게.
	var approach: Vector2 = host.PLAYER_START.lerp(host._goal_pos, 0.48)
	var box: Vector2
	if host._world_size.y > host._world_size.x:
		box = Vector2(host._world_size.x, 260.0)
		approach.x = host._world_size.x * 0.5
	else:
		box = Vector2(220.0, host._world_size.y)
		approach.y = host._world_size.y * 0.5
	var area := Area2D.new()
	area.name = "Act3VisionTrigger"
	area.collision_layer = 0
	area.collision_mask = 2
	area.position = approach
	area.set_meta("line", line)
	host.add_child(area)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = box
	col.shape = shape
	area.add_child(col)
	area.body_entered.connect(_on_act3_vision_zone.bind(area))

func _on_act3_vision_zone(body: Node, area: Area2D) -> void:
	if act3_vision_triggered:
		return
	if not (body is CharacterBody2D and body == host.player):
		return
	_fire_act3_vision(str(area.get_meta("line", "")))

func _fire_act3_vision(line: String) -> void:
	if act3_vision_triggered:
		return
	act3_vision_triggered = true
	# 역전을 한 사건으로 · 자막이 뜨는 바로 그 순간 VEIL의 마커가 무너진다(B).
	if _veil_sight != null and is_instance_valid(_veil_sight):
		_veil_sight.begin_degradation()
	if line != "":
		host.subtitles._show_veil_subtitle(line, 4.0)

# 시야 역전 최고조 한 줄 (v3 §4). 스토리 s3 = 최고조(서버 접근 톤),
# 일반 모드는 첫 ACT3(stage 5) 핵심부 진입 → 최종 stage 서버 접근으로 점증.
func _act3_vision_line(stage: int) -> String:
	# 서사 비트라 밴드 이원화(어투 스윕) · 기본 = 중립 보고체, warm은 기존 부드러운 문안 유지.
	if GameState.story_mode:
		# 보스 직전(stage 2)은 역전의 시작, 보스(stage 3)는 클라이맥스로 점증.
		if stage >= 3:
			return VeilDialogue.banded("제 화면이 꺼졌습니다. 소리는 들리니, 앞은 요원이 보십시오.", "제 화면이 꺼졌어요. 소리는 들리니까, 앞은 요원한테 맡길게요.")
		return VeilDialogue.banded("여기부터는 제 표시를 너무 믿지 마십시오.", "여기부터는 제 표시를 너무 믿지 마세요.")
	if stage >= GameState.effective_total_stages() - 1:
		return VeilDialogue.banded("제 화면이 꺼졌습니다. 소리는 들리니, 앞은 요원이 보십시오.", "제 화면이 꺼졌어요. 소리는 들리니까, 앞은 요원한테 맡길게요.")
	# 본편 onset은 막5(재구조화 후) · 막3 붕괴·reveal·막4 추적을 다 겪은 뒤의 재발이라
	# "처음 알리는" 옛 문장은 시점이 안 맞았다(2026-08-15 지적). 겪어 본 현상의 귀환 톤으로.
	return VeilDialogue.banded("요원 눈에 안 보이는 쪽은 제가 보겠다고 했는데, 여기서는 못 합니다. 표시가 거의 안 잡힙니다.", "요원 눈에 안 보이는 쪽은 제가 보겠다고 했는데, 여기서는 못 하겠네요. 표시가 거의 안 잡혀요.")

# ─── 시야 붕괴 후 위험 미리 경고 (못 잡는 적 안내 §2) ───────────────
# 이미 시야가 붕괴(GameState.veil_degraded)한 ACT3 후속 맵에 진입하면, VEIL은 함정·매복을
# 마커로 못 짚어준다. 그래서 마커 대신 "여기는 잘 못 본다, 직접 살펴라"를 진입 직후 말로 경고.
# 이 맵 안에서 degradation이 막 시작되는 케이스(_fire_act3_vision)는 그 자막이 이미 비트를
# 잡으므로, 여기선 *처음부터* 붕괴 상태로 들어온 맵에서만 발화(중복 방지).
func _arm_degraded_hazard_warning() -> void:
	if not GameState.veil_degraded:
		return
	# 시야 역전 onset 맵은 _setup_veil_mistakes가 역전 멘트를 띄우므로 함정 경고는 생략(중복 방지).
	if GameState.veil_reversal_pending:
		return
	var traps: Array = host._map_data.get("traps", [])
	var tripwires: Array = host._map_data.get("tripwires", [])
	var has_traps: bool = not traps.is_empty() or not tripwires.is_empty()
	var has_nest: bool = bool(host._map_data.get("nest_snipers", false))
	if not (has_traps or has_nest):
		return
	var line: String = VeilDialogue.banded("여기는 함정이 있어도 제 화면에 안 잡힐 수 있습니다. 발밑과 천장을 직접 보십시오.", "여기는 함정이 있어도 제 화면에 안 잡힐 수 있어요. 발밑이랑 천장을 직접 봐 주세요.")
	if has_nest and not has_traps:
		line = VeilDialogue.banded("여기는 저격수가 있어도 제 화면에 안 잡힐 수 있습니다. 높은 곳을 직접 보십시오.", "여기는 저격수가 있어도 제 화면에 안 잡힐 수 있어요. 높은 데를 직접 봐 주세요.")
	# 진입 멘트(4.5s)가 가신 뒤 한 박자 늦게 · 겹쳐서 줄줄이 뜨지 않게.
	host.subtitles.tell(line, 3.8, null, {"wait": 14.0, "once": "blind_room"})

# ─── VEIL 시야 마킹 셋업 (시야=신뢰 파일럿) ───────────────────────
# VEIL이 원거리/공중 위협을 HUD로 짚어준다. ACT3에선 그 마킹이 흐려지고 꺼진다 = 역전을 플레이로.
func _setup_veil_sight() -> void:
	# 교신 차단 도전(blackout)은 VEIL이 못 도와주는 게 컨셉 → 마커 없음(엔트리 멘트와도 일관).
	if GameState.current_route_id == "route_blackout":
		return
	if host.player == null:
		return
	var layer := CanvasLayer.new()
	layer.name = "VeilSightLayer"
	layer.layer = 18  # 자막(20) 아래, 게임 위
	host.add_child(layer)
	var sight := VeilSight.new()
	sight.player = host.player
	sight.veil_calls_threat.connect(_on_veil_calls_threat)
	layer.add_child(sight)
	_veil_sight = sight
	# degradation은 ACT3 자막 트리거(_fire_act3_vision)에 동기화한다 · 같은 맵 안에서
	# 안정→붕괴 대비를 만들어 역전을 체감시키기 위해(B). 여기선 baseline(안정)으로만 시작.

func _on_veil_calls_threat(text: String, who: Node2D) -> void:
	# VEIL이 화면 밖 위협을 말로 짚는다 · 마커를 "레이더"가 아닌 "누군가의 봄"으로 만드는 채널(A).
	# 적을 그대로 붙잡아 두면, 적이 사라진 다음에 이 조건을 물을 때마다 엔진이 오류를 낸다. 번호로 다시 찾는다.
	var id: int = who.get_instance_id()
	var over: Callable = func() -> bool:
		var foe: Node2D = instance_from_id(id) as Node2D
		return foe == null or StageSubtitles._spent(foe) or host.subtitles._in_view(foe.global_position)
	host.subtitles.tell(text, 2.4, null, {"key": "threat", "wait": 1.6, "over": over})

# 맵 데이터 구동 진행 자막 · MapData "route_lines": [{x, who("veil"/"rival"), text, dur?, glitch?}].
# 플레이어가 x를 처음 넘는 순간 1회 출력(탈출 4종의 배웅/중계 비트, replay_support_plan §3.2).
func _build_route_lines() -> void:
	var arr: Array = host._map_data.get("route_lines", [])
	if arr.is_empty() or GameState.story_mode:
		return
	var trig := _RouteLineTriggers.new()
	trig.host = host
	trig.lines = arr
	host.add_child(trig)

class _RouteLineTriggers extends Node:
	var host: Node = null
	var lines: Array = []
	var _fired: Array = []
	func _physics_process(_delta: float) -> void:
		if host == null or not is_instance_valid(host):
			return
		var tree := get_tree()
		if tree == null:
			return
		var players := tree.get_nodes_in_group("player")
		if players.is_empty():
			return
		var ppos: Vector2 = (players[0] as Node2D).global_position
		for i in lines.size():
			if i in _fired:
				continue
			var d: Dictionary = lines[i]
			# 트리거 축 · "y" = 상승 맵(그 높이 위로 오르면) / "y_down" = 하강 맵(그 깊이
			# 아래로 내려가면) / 기본 = 수평(x 통과).
			if d.has("y"):
				if ppos.y > float(d.get("y", 0.0)):
					continue
			elif d.has("y_down"):
				if ppos.y < float(d.get("y_down", 0.0)):
					continue
			elif ppos.x < float(d.get("x", 0.0)):
				continue
			_fired.append(i)
			# 어투 밴드 스윕(2026-08-21): 기본 = 중립 보고체("text"), warm 밴드는 "text_warm"(있을 때만).
			var txt: String = VeilDialogue.banded(str(d.get("text", "")), str(d.get("text_warm", "")))
			var dur: float = float(d.get("dur", 3.2))
			if bool(d.get("glitch", false)):
				host.call("_run_glitch", 0.4, 0.3)
			# about 은 말이 가리키는 장치나 적이다. 적어 두면 그것이 화면에 들어온 다음에 말하고, 실이 거기에 닿는다.
			# topic 은 한 번 배우면 다시 하지 않는 설명, hint 는 이만큼(초) 막혀 있을 때에만 하는 거드는 말이다(StageSubtitles.tell).
			var how: Dictionary = {"who": str(d.get("who", "veil")), "topic": str(d.get("topic", "")), "calm": bool(d.get("calm", false)),
				"over": Callable(host.get("mid_gate"), "opened") if str(d.get("about", "")) in ["gate", "line", "lever"] else Callable()}
			if d.has("hint"):
				how["hint"] = float(d["hint"])
			else:
				how["wait"] = 12.0
			host.call("_tell", txt, dur, d.get("about"), how)

var _trap_warned: bool = false
var _wire_warned: bool = false
var _avoid_warned: bool = false
const WIRE_LOW: float = 120.0      # 이보다 짧은 감지선은 뛰어넘을 수 있다

# 발사 함정에 처음 가까워지면 VEIL이 "파괴 불가, 회피" 1회 안내(못 잡는 함정 명시).
func _tick_trap_warning() -> void:
	if not host.terrain._traps_present or host.player == null or not is_instance_valid(host.player):
		return
	if not _trap_warned:
		for t in host.get_tree().get_nodes_in_group("bullet_trap"):
			var gun := t as BulletTrap
			# 감지선에 묶인 포탑은 건드리기 전에는 쏘지 않는다. 그 포탑 이야기는 감지선 앞에서 한다
			if gun != null and (gun.mode != "triggered" or GameState.veil_degraded) and _near(gun.global_position, 460.0):
				_warn_gun(gun)
				return
	if not _wire_warned:
		for t in host.get_tree().get_nodes_in_group("laser_tripwire"):
			var wire := t as LaserTripwire
			if wire != null and _near(wire.global_position + wire.direction * wire.length * 0.5, 360.0):
				_warn_wire(wire)
				return

func _near(at: Vector2, far: float) -> bool:
	return host.player.global_position.distance_to(at) < far and host.subtitles._in_view(at)

# 방의 말(route_lines)이 이미 그 장치를 설명하는가.
func _covered(kind: String) -> bool:
	for d in host._map_data.get("route_lines", []):
		if str((d as Dictionary).get("about", "")) == kind:
			return true
	return str(RouteData.entry_about(GameState.current_route_id)) == kind and GameState.current_segment == 0

func _warn_gun(gun: BulletTrap) -> void:
	_trap_warned = true
	if GameState.veil_degraded or _covered("turret"):      # VEIL 의 화면이 꺼진 방에서는 방에 들어설 때 이미 말했다(_arm_degraded_hazard_warning)
		return
	host.subtitles.tell(VeilDialogue.banded("저 포탑은 케이블 없이 혼자 움직입니다. 쏘고 나서 잠깐 쉴 때 지나가십시오.", "저 포탑은 케이블 없이 혼자 움직여요. 쏘고 나서 잠깐 쉴 때 지나가세요."), 3.6, gun, {"first": true, "topic": "turret"})

# 감지선은 포탑과 따로 말한다. 지하철의 포탑 둘은 붉은 빛을 건드리기 전에는 쏘지 않는데 "쏘고 나서 쉴 때 지나가십시오"라고만 해서,
# 처음 하는 사람은 쏘지 않는 포탑 앞에서 기다렸다(2026-12-26).
func _warn_wire(wire: LaserTripwire) -> void:
	_wire_warned = true
	if GameState.veil_degraded or _covered("wire"):
		return
	if wire.length < WIRE_LOW:
		# EN: "Touch that red beam and the turrets fire. Jump over it."
		host.subtitles.tell("저 붉은 빛줄기에 몸이 닿으면 포탑이 쏩니다. 뛰어넘으십시오.", 3.2, wire, {"first": true, "topic": "wire", "off": wire.direction * wire.length * 0.5})
	else:
		# EN: "Touch that red beam and the turrets fire. Set it off on purpose, let them fire, then go through."
		host.subtitles.tell("저 붉은 빛줄기에 몸이 닿으면 포탑이 쏩니다. 일부러 한 번 건드리고, 다 쏜 뒤에 지나가십시오.", 4.0, wire, {"first": true, "topic": "wire", "off": wire.direction * wire.length * 0.5})

# 뻗은 실을 거둔다. 다음 말이 나올 때마다 부른다.
func let_go() -> void:
	if _veil_sight != null and is_instance_valid(_veil_sight):
		_veil_sight.let_go()

# 말로 가리키는 것에 VEIL 의 얼굴에서 실을 뻗는다.
func _point_at(who: Node2D, secs: float, off: Vector2 = Vector2.ZERO) -> void:
	if _veil_sight != null and is_instance_valid(_veil_sight):
		_veil_sight.point(who, secs, off)

# 측면 단독 둥지 저격수(회피 전용)에 처음 가까워지면 VEIL이 1회 안내 · "정면으론 못 잡으니
# 사선 피하거나 글라이드로 덮쳐라". 못 잡는 적 명시 + 글라이드-저격 상성 학습.
func _tick_avoid_warning() -> void:
	if _avoid_warned or host.player == null or not is_instance_valid(host.player):
		return
	for e in host.get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or not (e is Node2D):
			continue
		var en: Node2D = e as Node2D
		if not en.has_meta("avoid_only") or bool(en.get("dead")):
			continue
		if host.player.global_position.distance_to(en.global_position) < 430.0 and host.subtitles._in_view(en.global_position) and not host.hall.covers(en as Enemy):
			_avoid_warned = true
			if not GameState.veil_degraded:
				host.subtitles.tell("저 저격수는 아래에서 쏴도 안 맞습니다. 조준선을 피해 지나가거나, 활강으로 위에서 덮치십시오.", 3.6, en, {"first": true, "topic": "nest"})
			return
