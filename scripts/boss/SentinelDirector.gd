class_name SentinelDirector
extends Node

# 막 3의 보스 SENTINEL 의 싸움을 방에 잇는다. 보스를 세우고, 체력 막대와 등장 장면과 자폭의 카운트다운을 보이고, VEIL 이 할 말을 하고, 쓰러진 다음의 목소리로 넘긴다.
# 보스의 몸과 공격은 scripts/BossSentinel.gd, 보스를 떨어뜨리는 증기는 scripts/boss/SentinelSteam.gd 가 맡는다.
# 방 자료에 "boss" 가 있으면 StageWaves 가 세운다. 보스와 그 공격은 모두 host(Stage)의 자식이다.

var host: Node = null   # Stage

var boss: Node = null
var boss_bar: BossBar = null
var boss_self_destruct_layer: CanvasLayer = null
var boss_self_destruct_plate: CountPlate = null
var boss_clear_dialogue_played: bool = false
var _calls: Dictionary = {}                 # 짧게 부른 횟수와, 그때 남아 있던 체력 [횟수, 체력]
var _sentinel_reveal_done: bool = false     # 쓰러뜨린 다음의 말이 끝났다. StageClear 가 기다린다

func _init() -> void:
	add_to_group("boss_fight")   # 이 방의 졸병은 한 번에 하나만 겨눈다(EnemyTurns)

func _spawn_boss(boss_meta: Dictionary) -> void:
	if str(boss_meta.get("type", "sentinel")) != "sentinel":
		return
	boss = BossSentinel.new()
	boss.global_position = boss_meta.get("spawn", Vector2(960.0, 280.0))
	host.add_child(boss)
	boss.killed.connect(_on_boss_killed)
	boss.phase_changed.connect(_on_boss_phase_changed)
	boss.self_destruct_started.connect(_on_boss_self_destruct_started)
	boss.detonated.connect(_on_boss_detonated)
	boss.lunge_slam.connect(_on_boss_lunge_slam)
	boss.fell.connect(_on_boss_fell)
	boss.rose.connect(_on_boss_rose)
	boss.sweep_telegraphed.connect(_on_boss_sweep_telegraphed)
	_build_boss_hp_bar()
	boss.toughen(GameState.offense_factor())
	var eye := SentinelEye.new()
	eye.boss = boss
	host.add_child(eye)
	if SentinelLeash.able():                 # 등에 꽂힌 옛 VEIL 의 케이블. 몸 뒤에 그린다
		var leash := SentinelLeash.new()
		leash.boss = boss
		boss.add_child(leash)
		boss.move_child(leash, 0)
	# 쓰러졌다가 다시 온 요원은 닿았던 페이즈에서 시작한다. 이미 쓴 구멍은 망가진 채로 있다(SentinelSteam).
	if not GameState.story_mode and GameState.boss_phase_reached >= 2:
		boss.restore_phase(GameState.boss_phase_reached, GameState.boss_holes.size())
		_refresh_boss_hp_bar()
		boss_bar.start_at(boss_bar.fill.size.x / BossBar.W)
	# 스토리 모드에는 등장 장면이 없으므로 빨간불의 뜻을 여기서 말한다.
	if GameState.story_mode:
		host._show_boss_alert("적 몸통 양쪽에 빨간불이 켜지면 곧 공격이 옵니다. 먼저 피하고, 그다음에 쏘십시오.", Color(0.95, 0.55, 0.55), 4.0)
	_play_boss_intro()

# ─── 체력 막대 ───

func _build_boss_hp_bar() -> void:
	boss_bar = BossBar.of("SENTINEL", Color(1.0, 0.62, 0.58), Color(0.95, 0.30, 0.30),
		[] if GameState.story_mode else [BossSentinel.HP_PHASE2_RATIO, BossSentinel.HP_PHASE3_RATIO])
	host.hud.strip.add_child(boss_bar)
	host.hud.strip.move_child(boss_bar, 0)

func _refresh_boss_hp_bar() -> void:
	if boss == null or not is_instance_valid(boss) or boss_bar == null or not is_instance_valid(boss_bar):
		return
	boss_bar.fill.size.x = BossBar.W * clampf(float(boss.get("hp")) / maxf(float(boss.get("max_hp")), 1.0), 0.0, 1.0)
	if int(boss.get("down")) == 2:           # 누워 있다. 쏠 때다
		boss_bar.fill.color = Color(0.98, 0.82, 0.30)
	else:
		boss_bar.fill.color = [Color(0.95, 0.30, 0.30), Color(0.95, 0.55, 0.20), Color(1.0, 0.18, 0.18)][clampi(int(boss.get("phase")), 1, 3) - 1]

# ─── 싸움의 고비 ───

func _on_boss_phase_changed(new_phase: int) -> void:
	GameState.boss_phase_reached = maxi(GameState.boss_phase_reached, new_phase)
	host._screen_flash(Color(1.0, 0.20, 0.22, 0.40), 0.06, 0.45)
	host._camera_shake(8.0 if new_phase == 2 else 14.0, 0.45)

# 처음 겪는 공격은 한 번만 설명한다. 다시 도전하거나 다음 판에 와도 되풀이하지 않는다(GameState.explained).
func _teach(topic: String, line: String, secs: float) -> bool:
	if GameState.knows(topic):
		return false
	GameState.learn(topic)
	host._show_veil_subtitle(line, secs)
	return true

# 아는 공격은 짧게만 부른다. 한 싸움에서 처음 두 번 부르고, 그 뒤로는 지난번에 부른 다음 맞은 적이 있을 때만 다시 부른다.
func _call_out(what: String, line: String) -> void:
	var was: Array = _calls.get(what, [0, GameState.player_hp])
	var n: int = was[0]
	var hurt: bool = GameState.player_hp < int(was[1])
	_calls[what] = [n + 1, GameState.player_hp]
	if n < 2 or hurt:
		host._show_veil_subtitle(line, 1.4)

# 붉은 경로선이 처음 뜰 때. EN: "It charges along the red line. Get above or below it."
func _on_boss_sweep_telegraphed() -> void:
	if not _teach("sentinel_charge", VeilDialogue.banded("붉은 선 높이로 돌진합니다. 다른 높이로 피하십시오.", "붉은 선 높이로 돌진해요. 다른 높이로 피하세요."), 2.8):
		_call_out("charge", VeilDialogue.banded("높이를 바꾸십시오.", "높이를 바꾸세요."))

# 증기에 맞은 몸이 바닥에 닿았을 때. EN: "It's down. Shoot now."
func _on_boss_fell(_at: Vector2) -> void:
	host._camera_shake(11.0, 0.4)
	boss_bar.knock()
	_teach("sentinel_down", VeilDialogue.banded("바닥에 떨어졌습니다. 지금 쏘십시오.", "바닥에 떨어졌어요. 지금 쏘세요."), 2.4)

# 다시 떠올랐다. 깔고 누웠던 구멍은 망가졌고 반대쪽에 하나가 남았다. EN: "That vent's done for. Get to the one on the other side."
func _on_boss_rose() -> void:
	if GameState.boss_holes.size() == 1 and not GameState.story_mode:
		_teach("sentinel_other", VeilDialogue.banded("이 구멍은 이제 못 씁니다. 반대쪽 구멍으로 가십시오.", "이 구멍은 이제 못 써요. 반대쪽 구멍으로 가세요."), 3.0)

func _on_boss_lunge_slam(_pos: Vector2) -> void:
	host._camera_shake(10.0, 0.3)

func _on_boss_detonated(_pos: Vector2) -> void:
	if GameState.screen_fx_enabled:
		host._screen_flash(Color(1.0, 0.55, 0.25, 0.35), 0.08, 0.5)
	host._camera_shake(18.0, 0.6)
	SfxPlayer.play("bomb_explode", 0.0)
	SfxPlayer.play("hatch_open", -4.0, 1.0, "blast_layer")   # 폭발에 겹치는 쇳소리. 소리 자막은 "폭발" 하나면 된다
	_stop_countdown()

# ─── 등장 장면 ───
# 음악이 달아오르는 동안(처음 25초) 보스가 깨어난다. 요원은 움직이지 못하고 보스도 기다린다. 뛰기나 쏘기로 건너뛰면 음악도 그 자리로 건너뛴다.
const BOSS_INTRO_MUSIC_KICK: float = 25.0
# 건너뛰기는 Stage._input 이 넘기는 입력으로 받는다. 코루틴에서 is_action_just_pressed 를 물으면 한 프레임짜리 입력을 놓칠 때가 있다.
var _boss_intro_active: bool = false
var _boss_intro_skip: bool = false

# 등장 장면의 카메라. 보스는 요원보다 한참 위에 매달려 있어서, 요원을 비추는 카메라로는 머리가 위쪽 검은 띠와 글상자에 가려
# 팔만 보였다(2026-12-25). 불이 꺼진 사이에 보스 쪽으로 옮겨 조금 당겨 비추고, 싸움이 시작되기 전에 요원에게 돌아온다.
const INTRO_ZOOM: float = 1.22
const INTRO_NEAR: float = 1.42                     # 말이 오가는 동안 여기까지 천천히 다가간다
const INTRO_CREEP: float = 15.0
const INTRO_LOOK: Vector2 = Vector2(0.0, -26.0)    # 글상자가 위에 뜨므로 보스를 화면 가운데보다 조금 아래에 둔다
const INTRO_HOME: float = 1.1                      # 요원에게 돌아오는 시간
var _cam_away: bool = false
var _cam_seat: Vector2 = Vector2.ZERO
var _cam_zoom: Vector2 = Vector2.ONE              # 돌아갈 배율. 싸움의 카메라(_frame_boss)가 바라는 값이라 돌아온 뒤에 다시 움직이지 않는다
var _cam_tw: Tween = null

func _look_at_boss(sec: float) -> void:
	var cam: Camera2D = host.camera
	if cam == null or cam.top_level or _boss_intro_skip:
		return
	_cam_away = true
	_cam_seat = cam.position
	if _frame_near == 0.0:
		_frame_near = cam.zoom.x
	var from: Vector2 = cam.get_screen_center_position()
	cam.position_smoothing_enabled = false
	cam.top_level = true
	cam.global_position = from
	cam.reset_physics_interpolation()
	_cam_go(boss.global_position + INTRO_LOOK, Vector2.ONE * INTRO_ZOOM, sec)
	_cam_tw.chain().tween_property(cam, "zoom", Vector2.ONE * INTRO_NEAR, INTRO_CREEP).set_trans(Tween.TRANS_LINEAR)

func _look_home(sec: float) -> void:
	if not _cam_away:
		return
	_cam_away = false
	var cam: Camera2D = host.camera
	if not is_inside_tree() or not is_instance_valid(cam) or not is_instance_valid(host.player):
		return                             # 등장 도중에 방을 떠났다
	_cam_zoom = Vector2.ONE * _frame_want(cam)
	var half: Vector2 = host.get_viewport().get_visible_rect().size * 0.5 / _cam_zoom
	var want: Vector2 = (host.player as Node2D).global_position + _cam_seat
	want.x = clampf(want.x, float(cam.limit_left) + half.x, maxf(float(cam.limit_left) + half.x, float(cam.limit_right) - half.x))
	want.y = clampf(want.y, float(cam.limit_top) + half.y, maxf(float(cam.limit_top) + half.y, float(cam.limit_bottom) - half.y))
	_cam_go(want, _cam_zoom, sec)
	_cam_tw.chain().tween_callback(_cam_back)

# 매달린 보스의 바로 앞에 경험치 보석이 놓여 있어서, 가까이 비추면 몸에 박힌 초록 눈처럼 보인다. 등장하는 동안만 감춘다.
func _show_loot(on: bool) -> void:
	for kind in ["exp_orb", "hp_orb"]:
		for n in get_tree().get_nodes_in_group(kind):
			(n as CanvasItem).visible = on

func _cam_go(to: Vector2, zoom: Vector2, sec: float) -> void:
	if _cam_tw != null and _cam_tw.is_valid():
		_cam_tw.kill()
	_cam_tw = create_tween()
	_cam_tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_cam_tw.tween_property(host.camera, "global_position", to, sec)
	_cam_tw.tween_property(host.camera, "zoom", zoom, sec)

func _cam_back() -> void:
	var cam: Camera2D = host.camera
	cam.top_level = false
	cam.position = _cam_seat
	cam.zoom = _cam_zoom
	cam.position_smoothing_enabled = true
	cam.reset_physics_interpolation()
	cam.reset_smoothing()

# Stage._input이 매 이벤트를 그대로 넘긴다(입력 처리 순서는 Stage 자리 유지).
func _boss_intro_input(event: InputEvent) -> void:
	if _boss_intro_active and not _boss_intro_skip:
		if event.is_action_pressed("jump") or event.is_action_pressed("attack") \
				or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_skip") \
				or OrientationGuard.is_tap(event):
			_boss_intro_skip = true
			host.get_viewport().set_input_as_handled()

func _play_boss_intro() -> void:
	if boss == null or not is_instance_valid(boss):
		return
	if GameState.story_mode:
		return
	if GameState.boss_intro_seen_run:
		# 다시 온 요원에게는 되풀이하지 않는다. 음악이 아직 달아오르는 데면 싸움이 시작되는 데로 건너뛴다.
		if BgmPlayer.get_current_position() < BOSS_INTRO_MUSIC_KICK:
			BgmPlayer.seek_current(BOSS_INTRO_MUSIC_KICK)
		return
	GameState.boss_intro_seen_run = true
	_boss_intro_active = true
	_boss_intro_skip = false
	boss.set("intro_hold", true)
	host.subtitles.band(true)
	_show_loot.call_deferred(false)         # 보석은 보스보다 늦게 놓인다
	GameState.restrict_combat_input = true
	# 위아래 검은 띠
	var bars := CanvasLayer.new()
	bars.layer = 30
	host.add_child(bars)
	host.hud.cinema(true)
	# 띠는 화면 변에 붙여 둔다. 터치 기기는 장면이 열린 다음 프레임에 화면 배율이 바뀌므로,
	# 크기를 한 번 읽어 정하면 띠가 화면 끝까지 닿지 않는다.
	for is_top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color(0.0, 0.0, 0.0, 0.92)
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if is_top else Control.PRESET_BOTTOM_WIDE)
		bar.offset_top = 0.0 if is_top else -64.0
		bar.offset_bottom = 64.0 if is_top else 0.0
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.modulate.a = 0.0
		bars.add_child(bar)
		var tw := bar.create_tween()
		tw.tween_property(bar, "modulate:a", 1.0, 0.5)
	_run_boss_intro_beats(bars)

# 불이 꺼지고 덧문이 열리고 조명이 켜지는 데 4.3초, 말이 19초쯤이다. 건너뛰지 않으면 음악이 터지는 때(25초)에 싸움이 시작된다.
func _run_boss_intro_beats(bars: CanvasLayer) -> void:
	var skipped: bool = await _boss_intro_stagecraft(bars)
	if not skipped:
		host._show_boss_alert("미등록 인원 1명 감지. 출입 권한 없음.", Color(1.0, 0.45, 0.40), 5.0, "SENTINEL")
		skipped = await _boss_intro_wait(4.8)
	if not skipped:
		host._show_boss_alert("격리 장비 SENTINEL 기동.", Color(1.0, 0.45, 0.40), 5.0, "SENTINEL")
		boss.set("waking", 1)
		host._camera_shake(3.0, 0.5)
		skipped = await _boss_intro_wait(4.8)
	if not skipped:
		# EN: "When the red lights on its sides come on, it's about to attack. Dodge first, then shoot."
		var told: bool = _teach("sentinel_tell", VeilDialogue.banded("몸통 양쪽에 빨간불이 켜지면 곧 공격합니다. 피한 다음에 쏘십시오.", "몸통 양쪽에 빨간불이 켜지면 곧 공격해요. 피한 다음에 쏘세요."), 4.4)
		# 말하는 그 불을 실제로 켜 보인다. 이미 아는 요원에게는 말없이 짧게만 보인다
		skipped = await _boss_intro_wait(0.6 if told else 0.2)
		if not skipped:
			boss.set("waking", 3)
			skipped = await _boss_intro_wait(2.4 if told else 1.1)
		if not skipped:
			boss.set("waking", 1)
			skipped = await _boss_intro_wait(1.6 if told else 0.3)
	if not skipped:
		host._show_boss_alert("퇴거 불응. 제거 개시.", Color(1.0, 0.30, 0.28), 3.0, "SENTINEL")
		boss.set("waking", 2)
		host._camera_shake(7.0, 0.8)
		skipped = await _boss_intro_wait(3.3 - INTRO_HOME)
	if not skipped:
		_look_home(INTRO_HOME)             # 요원이 화면에 돌아온 다음에 조작을 돌려준다
		skipped = await _boss_intro_wait(INTRO_HOME + 0.1)
	_end_boss_intro(bars, skipped)

# 불이 꺼지고, 덧문이 열리고, 조명이 차례로 켜지고, 방이 밝아진다. 띠와 같은 층에 올리므로 끝나면 함께 치워진다(_end_boss_intro).
func _boss_intro_stagecraft(bars: CanvasLayer) -> bool:
	var mid_x: float = 0.0
	# 방의 불이 꺼진다.
	var dark := ColorRect.new()
	dark.color = Color(0.01, 0.01, 0.03, 0.0)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars.add_child(dark)
	bars.move_child(dark, 0)   # 레터박스 바 아래
	var tw := dark.create_tween()
	tw.tween_property(dark, "color:a", 0.74, 0.5)
	_look_at_boss(1.0)
	var skipped: bool = await _boss_intro_wait(1.0)
	# 화면 위 가운데의 덧문 두 판이 양쪽으로 갈라진다.
	if not skipped:
		mid_x = host.get_viewport().get_visible_rect().size.x * 0.5   # 화면 배율이 자리 잡은 뒤에 잰다
		SfxPlayer.play("hatch_open")
		host._camera_shake(4.0, 0.3)
		for side in [-1, 1]:
			var panel := shutter_panel(int(side))
			panel.position = Vector2(mid_x, 70.0)
			bars.add_child(panel)
			var ptw := panel.create_tween()
			ptw.tween_property(panel, "position:x", panel.position.x + 280.0 * float(side), 1.0) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
			ptw.parallel().tween_property(panel, "modulate:a", 0.4, 1.0)
		skipped = await _boss_intro_wait(1.2)
	# 조명 셋이 차례로 켜져 매달린 것을 비춘다.
	if not skipped:
		for i in 3:
			SfxPlayer.play("boss_alert_text", -8.0)
			var cone := spot_cone(mid_x + float(i - 1) * 130.0)
			cone.modulate.a = 0.0
			bars.add_child(cone)
			bars.move_child(cone, 1)   # 위아래 검은 띠보다 뒤
			var ct := cone.create_tween()
			ct.tween_property(cone, "modulate:a", 1.0, 0.25)
			skipped = await _boss_intro_wait(0.45)
			if skipped:
				break
	# 방이 도로 밝아진다.
	var out := dark.create_tween()
	out.tween_property(dark, "color:a", 0.0, 0.8)
	if not skipped:
		skipped = await _boss_intro_wait(0.6)
	return skipped

# 격납 셔터 한 판(300x330). 맞물리는 자리가 x 0이고, side가 -1이면 왼쪽, 1이면 오른쪽 판이다.
# 구운 격납고에서는 그 방의 덧문을 구운 그림을 쓴다. 치수와 원점이 같아서 여닫는 연출은 그대로다.
static func shutter_panel(side: int) -> Node2D:
	if BakedRoom.live != null:
		var baked: Node2D = BakedRoom.live.loose("leaf_l" if side < 0 else "leaf_r")
		if baked != null:
			return baked
	var n := Node2D.new()
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var p := MeshPainter.new()
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.10)
	var x0: float = -300.0 if side < 0 else 0.0
	p.rect_v(x0, 0.0, 300.0, 330.0, Color(0.175, 0.195, 0.235), Color(0.085, 0.095, 0.120))
	p.rect(x0, 0.0, 300.0, 2.0, Color(0.42, 0.46, 0.54))
	# 위아래로 움푹 들어간 판 둘과 그 안의 세로 골
	var px: float = x0 + (14.0 if side < 0 else 34.0)
	for i in 2:
		var y: float = 16.0 + 168.0 * float(i)
		p.rect(px, y, 252.0, 130.0, Color(0.030, 0.034, 0.046))
		p.rect_v(px + 3.0, y + 4.0, 246.0, 123.0, Color(0.085, 0.096, 0.122), Color(0.135, 0.152, 0.188))
		for j in 6:
			p.rect_h(px + 16.0 + 40.0 * float(j), y + 10.0, 14.0, 111.0, Color(0.205, 0.228, 0.275), Color(0.090, 0.100, 0.126))
		p.rect(px, y + 130.0, 252.0, 1.5, Color(0.33, 0.37, 0.44))
	# 가운데를 가로지르는 보강 들보
	p.rect(x0, 180.0, 300.0, 5.0, Color(0.030, 0.034, 0.046))
	p.rect_v(x0, 149.0, 300.0, 31.0, Color(0.265, 0.295, 0.350), Color(0.140, 0.156, 0.192))
	p.rect(x0, 149.0, 300.0, 1.5, Color(0.47, 0.52, 0.60))
	for i in 6:
		p.disc(Vector2(px + 23.0 + 41.0 * float(i), 164.5), 3.2, Color(0.075, 0.084, 0.106))
		p.disc(Vector2(px + 22.4 + 41.0 * float(i), 163.7), 2.4, Color(0.40, 0.44, 0.51))
	# 맞물리는 날: 노랑과 검정 빗금을 두른 두꺼운 테
	var ex: float = -22.0 if side < 0 else 0.0
	p.rect(ex, 0.0, 22.0, 330.0, Color(0.055, 0.055, 0.060))
	for i in 9:
		var y2: float = 4.0 + 37.0 * float(i)
		var slant: float = 14.0 * float(side)
		p.poly(PackedVector2Array([Vector2(ex, y2 + 7.0 - slant * 0.5), Vector2(ex + 22.0, y2 + 7.0 + slant * 0.5), Vector2(ex + 22.0, y2 + 23.0 + slant * 0.5), Vector2(ex, y2 + 23.0 - slant * 0.5)]), Color(0.56, 0.42, 0.13))
	p.rect(-1.5 if side < 0 else 0.0, 0.0, 1.5, 330.0, Color(0.46, 0.50, 0.58))
	p.commit(n, 0, "Shutter")
	return n

# 위에서 내리쬐는 조명 하나. 등 쪽이 밝고 아래와 양옆으로 스러진다.
static func spot_cone(cx: float) -> Node2D:
	var n := Node2D.new()
	n.position = Vector2(cx, -10.0)
	var paint: Callable = func(ci: Node2D) -> void:
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		var idx := PackedInt32Array()
		var rows: Array[float] = [0.0, 0.3, 0.65, 1.0]
		var fall: Array[float] = [0.42, 0.24, 0.10, 0.0]
		for r in 4:
			for c in 5:
				var u: float = float(c) * 0.5 - 1.0
				pts.append(Vector2(u * lerpf(28.0, 132.0, rows[r]), 350.0 * rows[r]))
				cols.append(Color(0.80, 0.90, 1.0, fall[r] * (1.0 - absf(u))))
				if r > 0 and c > 0:
					var o: int = (r - 1) * 5 + c - 1
					idx.append_array(PackedInt32Array([o, o + 1, o + 5, o + 1, o + 6, o + 5]))
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, cols)
		Fx.shape(ci, FxRecipes.K_GLOW, Vector2(0.0, 6.0), Vector2(74.0, 34.0), Color(0.86, 0.94, 1.0, 0.8))
	Fx.canvas(n, paint)
	return n

# sec 동안 기다린다. 요원이 건너뛰었으면 참을 준다.
# (씬 전환/보스 소멸 시에도 안전 종료.)
func _boss_intro_wait(sec: float) -> bool:
	var t: float = 0.0
	while t < sec:
		await get_tree().process_frame
		if not is_inside_tree() or boss == null or not is_instance_valid(boss):
			return true
		if not get_tree().paused:
			t += get_process_delta_time()
		if _boss_intro_skip:
			return true
	return false

func _end_boss_intro(bars: CanvasLayer, skipped: bool) -> void:
	_boss_intro_active = false
	_look_home(0.22)                       # 장면을 건너뛴 때만 남아 있다
	host.subtitles.band(false)
	_show_loot(true)
	host.hud.cinema(false)
	GameState.restrict_combat_input = false
	if boss != null and is_instance_valid(boss):
		boss.set("intro_hold", false)
	if skipped:
		BgmPlayer.seek_current(BOSS_INTRO_MUSIC_KICK)
	if bars != null and is_instance_valid(bars):
		for c in bars.get_children():
			if c is CanvasItem:
				var tw := (c as CanvasItem).create_tween()
				tw.tween_property(c, "modulate:a", 0.0, 0.4)
		var cleanup := bars.create_tween()
		cleanup.tween_interval(0.5)
		cleanup.tween_callback(bars.queue_free)

func _on_boss_self_destruct_started() -> void:
	# 화면 둘레의 경고와 위 가운데의 카운트다운
	boss_self_destruct_layer = CanvasLayer.new()
	boss_self_destruct_layer.layer = 23
	host.add_child(boss_self_destruct_layer)
	# 화면의 네 귀에서 붉은빛이 스며든다. 가운데는 비워 두어 붉은 띠와 요원이 가려지지 않는다. 1초에 한 번쯤 숨 쉬듯 밝아진다
	var edge := TextureRect.new()
	var fall := Gradient.new()
	fall.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	fall.colors = PackedColorArray([Color(1.0, 0.13, 0.08, 0.0), Color(1.0, 0.13, 0.08, 0.0), Color(1.0, 0.13, 0.08, 0.62)])
	var ring := GradientTexture2D.new()
	ring.gradient = fall
	ring.width = 128
	ring.height = 72
	ring.fill = GradientTexture2D.FILL_RADIAL
	ring.fill_from = Vector2(0.5, 0.5)
	ring.fill_to = Vector2(1.06, 1.06)
	edge.texture = ring
	edge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.modulate.a = 0.0
	boss_self_destruct_layer.add_child(edge)
	var tw := edge.create_tween()
	tw.set_loops()
	tw.tween_property(edge, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(edge, "modulate:a", 0.55, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# 남은 시간과 피하는 법. 붉은 띠(y 900 밑)에 있으면 거리와 상관없이 맞는다. EN: "Get above the red band"
	boss_self_destruct_plate = CountPlate.of("SENTINEL OVERLOAD", Color(1.0, 0.85, 0.30), "붉은 띠 위로 올라가십시오")
	boss_self_destruct_plate.set_time(BossSentinel.SELF_DESTRUCT_TIME)
	host.hud.strip.add_child(boss_self_destruct_plate)

func _stop_countdown() -> void:
	if boss_self_destruct_layer != null and is_instance_valid(boss_self_destruct_layer):
		boss_self_destruct_layer.queue_free()
	boss_self_destruct_layer = null
	if boss_self_destruct_plate != null and is_instance_valid(boss_self_destruct_plate):
		boss_self_destruct_plate.queue_free()
	boss_self_destruct_plate = null

func _on_boss_killed(at_position: Vector2) -> void:
	# 요원이 먼저 쓰러졌으면 이긴 것이 아니다. 도달한 단계를 지우지 않아야 그 단계부터 다시 싸운다.
	if host._death_beat_active:
		return
	GameState.boss_phase_reached = 0
	GameState.boss_holes = []
	_stop_countdown()
	host._on_enemy_killed(at_position, -1)
	if boss_clear_dialogue_played:
		return
	boss_clear_dialogue_played = true
	# 방의 불이 위에서부터 차례로 꺼지고, 옅은 어둠이 다음에 들려올 목소리까지 남는다.
	if not GameState.story_mode:
		var off_layer := CanvasLayer.new()
		off_layer.layer = 12
		host.add_child(off_layer)
		var vs: Vector2 = host.get_viewport().get_visible_rect().size
		for i in 3:
			var band := ColorRect.new()
			band.color = Color(0.0, 0.0, 0.02, 0.0)
			band.position = Vector2(0.0, vs.y * float(i) / 3.0)
			band.size = Vector2(vs.x, vs.y / 3.0 + 1.0)
			band.mouse_filter = Control.MOUSE_FILTER_IGNORE
			off_layer.add_child(band)
			var btw := band.create_tween()
			btw.tween_interval(0.35 * float(i))
			btw.tween_property(band, "color:a", 0.26, 0.4)
	if boss_bar != null and is_instance_valid(boss_bar):
		boss_bar.leave()
	_play_sentinel_reveal()

# 이긴 순간이 이긴 것 같지 않게 끝난다. 한 박자 조용하다가 옛 VEIL 이 처음으로 말을 걸고, VEIL 이 당황한다. 끝나면 StageClear 가 이어 간다.
func _play_sentinel_reveal() -> void:
	await get_tree().create_timer(1.2, false).timeout
	if not is_inside_tree():
		return
	# EN: "Nicely done, Agent. That was just a machine I left by the door. The drive is further in. Take your time."
	host._play_story_dialogue([
		{"who": "rival", "text": "수고하셨습니다, 요원. 그건 문 앞에 세워 둔 경비 장비입니다.\n드라이브는 더 안쪽에 있습니다. 천천히 오십시오."},
		{"who": "veil", "mood": "worry", "text": "방금 그 목소리는 제 회선으로 들어왔는데, 제 목록에 없는 상대입니다.\n언제부터 듣고 있었는지도 모르겠습니다."},
	], _finish_sentinel_reveal)

func _finish_sentinel_reveal() -> void:
	_sentinel_reveal_done = true

# 매 프레임 Stage._process 가 부른다.
func _tick_boss(delta: float) -> void:
	if boss == null or not is_instance_valid(boss):
		return
	_refresh_boss_hp_bar()
	_frame_boss(delta)
	if boss_self_destruct_plate != null and is_instance_valid(boss_self_destruct_plate):
		boss_self_destruct_plate.set_time(BossSentinel.SELF_DESTRUCT_TIME - float(boss.get("self_destruct_t")))

# ─── 보스와 요원을 한 화면에 담기 ───
# 첫 단계의 보스는 높이 500 에 떠 있는데, 요원이 바닥에 서면 화면의 위 끝이 453 이라 몸이 체력 바 뒤로 들어갔다.
# 보스의 높이는 데크에서 쏜 탄이 닿는 높이라 옮길 수 없다. 그래서 가려질 때만 둘 다 보일 만큼 카메라가 천천히 물러난다.
# 여럿을 함께 담는 카메라의 흔한 해법이다(Itay Keren, "Scroll Back", GDC 2015).
const FRAME_FAR: float = 0.76          # 높이 720 화면의 한계. 이보다 더 물러나면 인물이 작아져 읽기 어렵다
const FRAME_HEAD: float = 128.0        # 보스의 가운데가 화면 위에서 이만큼 내려와 있어야 머리가 체력 바에 가리지 않는다
var _frame_near: float = 0.0           # 방이 정한 평소 배율

func _frame_boss(delta: float) -> void:
	var cam: Camera2D = host.camera
	if cam == null or not is_instance_valid(cam) or host.player == null or host._death_beat_active or cam.top_level:
		return                             # top_level 은 등장 장면이 카메라를 데려간 동안이다
	if _frame_near == 0.0:
		_frame_near = cam.zoom.x
	var z: float = lerpf(cam.zoom.x, _frame_want(cam), 1.0 - exp(-1.8 * delta))
	cam.zoom = Vector2(z, z)

func _frame_want(cam: Camera2D) -> float:
	if not is_instance_valid(boss):
		return _frame_near
	var h: float = host.get_viewport_rect().size.y
	var by: float = (boss as Node2D).global_position.y
	var py: float = host.player.global_position.y
	# 카메라는 요원을 따라가되 방의 아래 끝을 넘지 않는다. 두 경우 가운데 덜 물러나도 되는 쪽을 고른다.
	var low: float = (h - FRAME_HEAD) / maxf(1.0, float(cam.limit_bottom) - by)
	var free: float = (h * 0.5 - FRAME_HEAD) / (py - by) if py > by else INF
	# 터치 화면은 글자를 키우느라 보이는 높이가 720 보다 낮다. 화면에서 인물이 차지하는 크기가 같도록 한계도 낮춘다.
	var far: float = minf(FRAME_FAR * minf(1.0, h / 720.0), _frame_near)
	return clampf(maxf(low, free), far, _frame_near)

# 천장에서 target 으로 내리쬐는 옅은 빛. 시험판의 보스(DecoyStage)가 쓴다.
class _BossSpotlight extends Node2D:
	var target: Node = null
	var apex_dx: float = 0.0
	const APEX_Y: float = 40.0
	func _ready() -> void:
		z_index = -1   # 보스 뒤에 깔린다. 앞에 두면 빛기둥 세 겹이 몸을 뿌옇게 덮는다
	func _process(_delta: float) -> void:
		queue_redraw()
	# 빛기둥은 등 쪽이 밝고 내려올수록 옅어지며, 양옆 가장자리는 투명하게 풀린다. 또렷한 사다리꼴로 보이지 않게 한다.
	func _draw() -> void:
		if target == null or not is_instance_valid(target) or bool(target.get("dead")):
			return
		var tp: Vector2 = to_local((target as Node2D).global_position)
		var apex := Vector2(tp.x + apex_dx, APEX_Y)
		var top := Color(0.85, 0.92, 1.0, 0.17)
		var low := Color(0.85, 0.92, 1.0, 0.035)
		var none := Color(0.85, 0.92, 1.0, 0.0)
		var foot: Vector2 = tp + Vector2(0.0, 40.0)
		draw_polygon(PackedVector2Array([apex + Vector2(-5.0, 0.0), apex + Vector2(5.0, 0.0), foot + Vector2(42.0, 0.0), foot + Vector2(-42.0, 0.0)]),
				PackedColorArray([top, top, low, low]))
		for s in [-1.0, 1.0]:
			var side: float = float(s)
			draw_polygon(PackedVector2Array([apex + Vector2(5.0 * side, 0.0), apex + Vector2(16.0 * side, 0.0), foot + Vector2(94.0 * side, 0.0), foot + Vector2(42.0 * side, 0.0)]),
					PackedColorArray([top, none, none, low]))
