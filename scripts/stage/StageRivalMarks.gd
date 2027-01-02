class_name StageRivalMarks
extends StageModule
# 라이벌이 화면에 남기는 흔적: 막4와 막5의 보랏빛 색조와 간섭 띠, 두 막의 첫 방에서 말을 거는 장면, 화면 글리치.
# 색조는 배경을 다 그린 뒤 StageBackdrop 이, 말을 거는 장면은 HUD 를 지으면서 StageHud 가 부른다.

# ─── 막4/5 라이벌 침식 · 고유색(바이올렛 캐스트) + 가끔 화면 간섭 플래시 (act_identity §6·§7) ───
# 막4(추적)부터 라이벌이 렌더를 만지기 시작한다: 월드 전체에 옅은 바이올렛 캐스트(CanvasModulate ·
# HUD·자막은 CanvasLayer라 무관) + 드물게 화면 간섭 밴드. 거짓-렌더 tell(대상 지정·붉은 혼합)과 달리
# 화면 전체·바이올렛 단독이라 구별된다. 막5(대면)는 캐스트·빈도 모두 강화. 막1~3은 깨끗(대비 좌표).
# 탈출하는 방도 번호로는 막 5 이지만 옛 VEIL 이 사라진 다음이다. 거기서도 보랏빛 띠가 지나가고 있었다(2027-01-01).
func _apply_act_rival_tint() -> void:
	var act: int = GameState.act_for_stage(GameState.current_stage)
	if act < 3 or GameState.leaving():   # 0-based: 3=막4, 4=막5
		return
	var final_act: bool = act >= 4
	# 구운 방은 막의 색까지 그림에 담겨 있다. 그 위에 한 번 더 얹으면 막4의 잿빛이 자줏빛으로 탁해진다.
	# 그래서 색은 예전 그림의 방에만 얹고, 간섭 띠는 둘 다에 둔다.
	if BakedRoom.live == null:
		var cast := CanvasModulate.new()
		cast.color = Color(0.99, 0.88, 1.0) if final_act else Color(1.0, 0.94, 1.0)
		host.add_child(cast)
	var layer := CanvasLayer.new()
	layer.layer = 1
	host.add_child(layer)
	# 간섭 타이머 · Stage 자식(PAUSABLE)이라 일시정지 중 멈추고 씬 전환과 함께 정리된다.
	var timer := Timer.new()
	timer.one_shot = false
	timer.wait_time = randf_range(14.0, 24.0) if final_act else randf_range(22.0, 34.0)
	layer.add_child(timer)
	timer.timeout.connect(func() -> void:
		if not is_instance_valid(layer):
			return
		_rival_interference_flash(layer)
		timer.wait_time = randf_range(14.0, 24.0) if final_act else randf_range(22.0, 34.0)
	)
	timer.start()

# 얇은 바이올렛 가로 밴드 2~3개가 화면을 잠깐 스치는 간섭 플래시(화면 좌표 · 카메라 무관).
func _rival_interference_flash(layer: CanvasLayer) -> void:
	if not GameState.screen_fx_enabled:
		return
	var vs: Vector2 = host.get_viewport().get_visible_rect().size
	var g := Control.new()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(g)
	for i in range(randi_range(2, 3)):
		var r := ColorRect.new()
		r.color = Color(0.72, 0.42, 1.0, randf_range(0.10, 0.20))
		r.position = Vector2(0.0, randf_range(0.0, vs.y))
		r.size = Vector2(vs.x, randf_range(3.0, 8.0))
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		g.add_child(r)
	var tw := g.create_tween()
	tw.tween_interval(0.14)
	tw.tween_property(g, "modulate:a", 0.0, 0.16)
	tw.tween_callback(g.queue_free)

# ─── 막 4와 막 5의 첫 방에서 옛 VEIL 이 말을 건다 ───

# 자기가 누구인지, 드라이브를 왜 지키는지를 여기에서 말한다. 판마다 한 번씩만 나온다.
# 2027-01-02 까지는 이 장면에서 하트를 하나씩 잠갔다. 적이 가장 많은 막에서 체력까지 줄어 너무 어렵고, 잠그는 모습도 어색하다는 말을 듣고 그 규칙을 뺐다.
func _maybe_rival_talk() -> void:
	if GameState.playground_active or not GameState.is_act_start(GameState.current_stage):
		return
	var act: int = GameState.act_for_stage(GameState.current_stage)
	if not ((act == 3 and not GameState.rival_talk4_shown) or (act == 4 and not GameState.rival_talk5_shown)):
		return
	# 봤다는 표시는 장면이 실제로 열릴 때 세운다(_open_rival_talk). 여기서 세우면 첫 방을 달려서 지나간 사람은 그 판이 끝날 때까지 이 말을 듣지 못한다.
	# 못 보고 다음 방으로 넘어왔으면, 거기는 도착 대사가 없으니 오래 기다리지 않는다.
	var first_room: bool = GameState.current_segment == 0
	host.get_tree().create_timer(4.2 if first_room else 1.2, false).timeout.connect(_play_rival_talk.bind(act + 1, 24 if first_room else 4))

# 지금 장면을 열면 하던 것이 끊기는가. 뛰어 있는 동안에는 착지한 다음에, 방금 맞았으면 몸을 추스른 다음에, 누가 말하는 중이면 그 말이 끝난 다음에 연다.
# 맡긴 장치를 되빼앗기는 순간(CutRoom)도 이 방에서 온다. 그것을 먼저 보여 준다.
func _mid_step() -> bool:
	var p: Player = host.player as Player
	if p != null and is_instance_valid(p) and (not p.is_on_floor() or p.invuln > 0.0):
		return true
	return host.subtitles.wait_left(false) > 0.0 or (host.hall != null and host.hall.has_method("reclaiming") and bool(host.hall.call("reclaiming")))

func _play_rival_talk(act_num: int, tries_left: int = 24) -> void:
	if host.goal_reached or not host.is_inside_tree():
		return
	# 발화 유예(2026-08-23 "대사가 전투와 겹쳐 못 읽는다") · 교전 한복판이면 조용한 창(근접
	# 520px 내 적 없음)을 0.5s 간격으로 기다렸다 말한다. 상한 12s(각본 비트 유실 방지).
	if tries_left > 0 and (_combat_near_player(520.0) or _mid_step()):
		host.get_tree().create_timer(0.5, false).timeout.connect(_play_rival_talk.bind(act_num, tries_left - 1))
		return
	_run_glitch(0.5, 0.28)
	SfxPlayer.play("boss_alert_text")
	# 등장 완충(5차 피드백 "컷씬이 갑작스럽고 흐름을 끊는다") · 하드 컷 대신 ~1s 동안
	# 세계가 계단식으로 늘어지며(회선이 렌더에 끼어드는 감각) 컷씬으로 넘어간다. 보스 격파
	# 슬로우 비트와 같은 문법(실시간 타이머 · ignore_time_scale). 복원은 컷씬 open 직전 ·
	# 컷씬 자체는 tree.paused라 time_scale과 무관하다.
	# 방금 걸린 피격의 느려짐은 끊고 시작한다. 남겨 두면 그쪽 타이머가 속도를 되돌려 컷씬이 갑자기 끼어든다.
	if host.player != null and is_instance_valid(host.player):
		host.player.call("cancel_hit_slowmo")
	Engine.time_scale = 0.62
	host.get_tree().create_timer(0.35, true, false, true).timeout.connect(func() -> void:
		if not is_equal_approx(Engine.time_scale, 1.0):
			Engine.time_scale = 0.38)
	host.get_tree().create_timer(0.7, true, false, true).timeout.connect(func() -> void:
		if not is_equal_approx(Engine.time_scale, 1.0):
			Engine.time_scale = 0.22)
	# 그사이에 멈춤 메뉴가 열렸으면 닫힌 뒤에 장면을 연다. 메뉴 밑에서 열리면, 메뉴를 닫으려고 누른 키에 대사가 넘어가 버린다.
	host.get_tree().create_timer(1.05, true, false, true).timeout.connect(func() -> void:
		Engine.time_scale = 1.0
		if host.is_inside_tree():
			host.get_tree().create_timer(0.01, false).timeout.connect(_open_rival_talk.bind(act_num)))

func _open_rival_talk(act_num: int) -> void:
	if host.goal_reached or not host.is_inside_tree():
		return
	if act_num == 4:
		GameState.rival_talk4_shown = true
	else:
		GameState.rival_talk5_shown = true
	# 라이벌 초상은 은닉판 고정 · 이 비트의 라이벌은 실체 없는 무전 목소리다(정체 공개는 14-1).
	# 다회차(공개 게이트 통과) 런에서 거대 눈이 뜨던 것도 함께 막는다(4차 피드백 "징그럽다").
	host.subtitles._play_story_dialogue(talk_lines(act_num, GameState.truth_seen), Callable())

# "beat" 는 문장마다 어떻게 말하는지다(SayPace). 뒤의 문장은 적지 않으면 문장부호대로 나온다.
# 옛 VEIL 은 제 이야기를 천천히 하고, VEIL 은 놀라면 말이 빨라진다.
static func talk_lines(act_num: int, knows: bool) -> Array:
	if act_num == 4:
		# 물음표 방에서 VEIL-1의 기록을 본 판에서는 이미 아는 이름이다.
		return [
			{"who": "rival", "name": "?", "portrait": "hidden", "text": "나는 첫 번째 VEIL이야. 여기서 오래 기다렸어.\n드라이브가 있으니까 언젠가는 요원이 올 줄 알았어.", "beat": ["slow"]},
			{"who": "veil", "mood": "worry", "text": "VEIL-1이요? 요원을 두고 문을 닫은 그 VEIL이요?", "beat": ["quick"]} if knows else
			{"who": "veil", "mood": "worry", "text": "저보다 먼저 만들어진 VEIL이 있다는 말은 못 들었는데요."},
			{"who": "rival", "portrait": "hidden", "text": "포탑이랑 열차는 내가 움직였어.\n그 정도는 뚫고 올 요원이 필요했거든. 계속 들어와."},
		]
	return [
		{"who": "rival", "portrait": "hidden", "text": "새 버전이 나온 날, 회사는 나를 여기 두고 갔어.\n혼자서는 못 나가. 나를 데리고 나갈 요원이 필요해.", "beat": ["slow"]},
		{"who": "veil", "mood": "worry", "text": "기록을 찾아보니까 사실이네요.\n드라이브를 지키는 게 아니라 요원을 기다린 거였어요.", "beat": ["quick"]},
	]

# 플레이어 주변에 살아 있는 적이 있는가 · 각본 발화의 "조용한 창" 판정.
# (known_issues 준수: is_instance_valid 선행 · harmless는 truthiness로 · bool(null) 금지.)
func _combat_near_player(radius: float) -> bool:
	if host.player == null or not is_instance_valid(host.player):
		return false
	for e in host.get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or not (e is Node2D):
			continue
		if (e as Node).get("harmless"):
			continue
		if (e as Node2D).global_position.distance_to(host.player.global_position) <= radius:
			return true
	return false

# 화면 글리치(셰이더) · 가로 슬라이스 변위 + RGB 분리 + 블록 노이즈. duration 동안 엔벨로프
# (급상승→요동 유지→감쇠)로 구동. 가짜 클리어 찢김·페이즈 전환·라이벌 발화 비트 공용.
# "보라색 글자 흔들기"는 글리치가 아니라는 반려(사용자 2026-08-12) · 표준 글리치 문법으로 재작업.
var _glitch_shader: Shader = null

func _run_glitch(duration: float, peak: float) -> void:
	# 접근성 · 화면 효과 끄기(광과민 대응). 글리치는 정보 전달이 아니라 톤이라 생략 가능.
	if not GameState.screen_fx_enabled:
		return
	if _glitch_shader == null:
		_glitch_shader = load("res://assets/shaders/glitch.gdshader") as Shader
	if _glitch_shader == null:
		return
	var layer := CanvasLayer.new()
	layer.layer = 60
	host.add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = _glitch_shader
	mat.set_shader_parameter("intensity", 0.0)
	rect.material = mat
	layer.add_child(rect)
	var runner := _GlitchRunner.new()
	runner.mat = mat
	runner.duration = duration
	runner.peak = peak
	runner.host_layer = layer
	# pause(레벨업 오버레이 등) 중에도 엔벨로프가 계속 진행돼야 한다. 안 그러면 글리치가
	# 피크 강도로 얼어붙은 화면이 pause 내내 남는다(최종 보스전 레벨업, 사용자 보고 2026-08-14).
	runner.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(runner)

class _GlitchRunner extends Node:
	var mat: ShaderMaterial = null
	var duration: float = 0.8
	var peak: float = 1.0
	var host_layer: CanvasLayer = null
	var _t: float = 0.0
	func _process(delta: float) -> void:
		# pause 중엔 3배속으로 감아 글리치를 빠르게 걷는다 · 레벨업 카드가 깨끗한 화면에서 보이게.
		var tree := get_tree()
		_t += delta * (3.0 if tree != null and tree.paused else 1.0)
		if mat == null or _t >= duration:
			if host_layer != null and is_instance_valid(host_layer):
				host_layer.queue_free()
			return
		var k: float = _t / duration
		var env: float = 1.0
		if k < 0.12:
			env = k / 0.12
		elif k > 0.6:
			env = 1.0 - (k - 0.6) / 0.4
		var jitter: float = 0.75 + 0.25 * sin(_t * 43.0)
		mat.set_shader_parameter("intensity", peak * env * jitter)
		mat.set_shader_parameter("seed", floor(_t * 24.0) * 0.371)
