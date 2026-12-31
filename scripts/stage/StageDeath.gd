class_name StageDeath
extends StageModule
# 요원이 쓰러진 뒤: 한 박자의 슬로모와 줌인, 사망 화면 오버레이, 방어 코어가 뚫렸을 때의 실패.
# 박자가 도는 중인지(host._death_beat_active)와 사망 화면을 띄울지(host.death_transition_enabled)는 Stage 에 있다.
# 일시정지 입력과 하니스(RuleSmoke)가 Stage 의 이름으로 읽고 쓰기 때문이다.

var screen: CanvasLayer = null   # 떠 있는 사망 화면. 없으면 null

func _on_player_died() -> void:
	# 어두운 방에서는 사망 화면 없이 그 자리에서 다시 선다. 한 번 쓰러지면 끝나는 난이도에서는 어두운 방에서도 끝난다.
	if host._death_beat_active or (not Difficulty.one_life() and host.night.fall()) or host.hall.fall():
		return
	host._death_beat_active = true
	GameState.register_death()
	_play_death_beat()

# ─── 사망 한 박자(2026-08-30 사용자 안 · 종전엔 죽는 순간 바로 사망 화면으로 잘려 장면이 없었다) ───
# 실시간 DEATH_BEAT_DUR: 히트스톱(0.05배) → 0.25배 슬로모가 완전 정지 직전(0.02배)까지 감속,
# 카메라 1.08배 줌인 + 채도 감쇠 램프 + 음악 덕킹. 아무 키로 스킵(첫 0.25s는 잠금 · 죽게 만든
# 입력이 그대로 스킵되지 않게). 점멸 없음. 반복 사망이 잦은 게임이라 1초를 넘기지 않는다.
# 확장(2026-08-31 안 · 09-03 승인): 박자 끝 = 씬 전환이 아니라 tree pause(진짜 정지) + 사망
# 화면을 죽은 플레이 화면 위 오버레이로 얹는다. time_scale은 pause 전에 1.0 복원
# (known_issues · 전환/정지 뒤 배속이 남는 함정).
const DEATH_BEAT_DUR: float = 0.9
const DEATH_BEAT_STOP: float = 0.08
const DEATH_BEAT_SCALE: float = 0.25
const DEATH_BEAT_FLOOR: float = 0.02   # 감속 종점 · 0이면 delta도 0이 되어 루프가 못 끝난다

func _play_death_beat() -> void:
	if host.player != null and is_instance_valid(host.player) and host.player.has_method("cancel_hit_slowmo"):
		host.player.call("cancel_hit_slowmo")
	BgmPlayer.set_ducked(true)
	var layer := CanvasLayer.new()
	layer.layer = 36
	host.add_child(layer)
	var desat := ColorRect.new()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/desaturate.gdshader")
	mat.set_shader_parameter("amount", 0.0)
	desat.material = mat
	desat.set_anchors_preset(Control.PRESET_FULL_RECT)
	desat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(desat)
	var cam: Camera2D = host.camera
	var z0: Vector2 = cam.zoom if (cam != null and is_instance_valid(cam)) else Vector2.ONE
	Engine.time_scale = 0.05
	# 실시간은 늦춘 속도를 따르지 않는 타이머로 잰다. 프레임 시간을 time_scale 로 나누면, 속도를 낮춘 바로 그 프레임의
	# 시간은 아직 늦춰지기 전 값이라 한 번에 0.33초를 건너뛴다. 키를 누른 채 쓰러지면 박자가 통째로 사라졌다.
	var clock: SceneTreeTimer = host.get_tree().create_timer(DEATH_BEAT_DUR, true, false, true)
	var t: float = 0.0
	while t < DEATH_BEAT_DUR and host.is_inside_tree():
		await host.get_tree().process_frame
		if not host.is_inside_tree():
			break
		t = DEATH_BEAT_DUR - clock.time_left
		if t >= DEATH_BEAT_STOP:
			# 슬로모 → 정지 직전까지 계단 없이 감속(ease-in · 뒤로 갈수록 가파르게 느려진다).
			var k2: float = clampf((t - DEATH_BEAT_STOP) / (DEATH_BEAT_DUR - DEATH_BEAT_STOP), 0.0, 1.0)
			Engine.time_scale = lerpf(DEATH_BEAT_SCALE, DEATH_BEAT_FLOOR, k2 * k2)
		var k: float = clampf(t / DEATH_BEAT_DUR, 0.0, 1.0)
		var e: float = 1.0 - (1.0 - k) * (1.0 - k)
		if cam != null and is_instance_valid(cam):
			cam.zoom = z0 * (1.0 + 0.08 * e)
		mat.set_shader_parameter("amount", 0.75 * e)
		if t > 0.25 and Input.is_anything_pressed():
			break
	Engine.time_scale = 1.0
	if not host.death_transition_enabled:
		return
	if TexSample.tour != null:            # 방을 차례로 둘러보는 중이면 사망 화면 대신 그 방을 처음부터 다시 연다
		TexSample.tour.again()
		return
	_open_death_overlay()

# 사망 화면 오버레이 · 세계를 pause로 얼리고(desat·줌 유지) 그 위에 death.tscn을 얹는다.
# pause 해제는 Death가 씬을 떠나기 직전에 직접 한다(재시도/타이틀 공통).
func _open_death_overlay() -> void:
	host.get_tree().paused = true
	var layer := CanvasLayer.new()
	layer.layer = 37
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(layer)
	screen = layer
	var death := (load(SceneRouter.DEATH) as PackedScene).instantiate()
	death.set("overlay_mode", true)
	layer.add_child(death)

# 코어 함락 = 방어 실패. 플레이어 사망과 동일 경로(재시도)로 처리한다.
# breached는 DefenseCore._physics_process 안에서 emit되므로 씬 전환은 call_deferred로 한 프레임 미룬다.
func _on_core_breached() -> void:
	if host.goal_reached or host._death_beat_active:
		return
	GameState.hurt_by = ""
	GameState.core_lost = true
	GameState.register_death()
	# 짧은 붉은 화면 플래시 · 즉시 전환하면 "함락"이 안 읽혀서.
	host._screen_flash(Color(1.0, 0.2, 0.24, 0.7), 0.08, 0.5)
	SfxPlayer.play("challenge_fail")
	SceneRouter.go(host.get_tree(), SceneRouter.DEATH)
