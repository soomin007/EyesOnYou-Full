extends Node

# 견본 실행 파일의 진행자(TexSample)가 도는지 본다. 그림과 방을 바꿔 가며 SHOT_OUT 폴더에 찍는다.
func _ready() -> void:
	GameState.persist_blocked = true
	_run.call_deferred()

func _press(code: Key) -> void:
	var k := InputEventKey.new()
	k.keycode = code
	k.pressed = true
	Input.parse_input_event(k)

func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("SHOT_OUT"), tag])

func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _run() -> void:
	get_tree().current_scene = null      # 장면이 바뀌어도 함께 사라지지 않게 한다
	TexSample.begin(get_tree())
	await _wait(90)
	var who: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	print("[WALK] 시작 ", who.global_position, " 새 그림=", TexLook.on(), " 체력 ", GameState.player_hp, " 레벨 ", GameState.player_level, " 스테이지 ", GameState.current_stage)
	who.global_position = Vector2(700.0, who.global_position.y)
	await _wait(20)
	await _shot("1")
	for i in 5:
		_press([KEY_F2, KEY_F2, KEY_F3, KEY_F2, KEY_F3][i])
		await _wait(60)
		who = get_tree().get_first_node_in_group("player") as Node2D
		print("[WALK] ", i, " ", GameState.current_route_id, " ", who.global_position, " 새 그림=", TexLook.on())
		await _shot(str(i + 2))
	# 출구로 나가면 연습장처럼 멈추지 않고 다음 방으로 이어진다.
	var stage := get_tree().current_scene as Stage
	var here: String = "%s:%d" % [GameState.current_route_id, GameState.current_segment]
	who = get_tree().get_first_node_in_group("player") as Node2D
	who.global_position = stage._goal_pos + Vector2(-150.0, 40.0)
	who.reset_physics_interpolation()
	Input.action_press("move_right")
	var t: int = 0
	while "%s:%d" % [GameState.current_route_id, GameState.current_segment] == here and t < 600:
		t += 1
		await get_tree().physics_frame
	Input.action_release("move_right")
	await _wait(60)
	var there: String = "%s:%d" % [GameState.current_route_id, GameState.current_segment]
	# 맞으면 체력이 줄고, 쓰러지면 같은 방에서 다시 시작한다. 무적을 켜면 줄지 않는다.
	who = get_tree().get_first_node_in_group("player") as Node2D
	var full: int = GameState.player_hp
	who.call("take_hit", 1)
	print("[WALK] %s 맞으면 체력이 준다 %d -> %d" % ["PASS" if GameState.player_hp == full - 1 else "FAIL", full, GameState.player_hp])
	_press(KEY_F4)
	await _wait(60)
	who.call("take_hit", 1)
	print("[WALK] %s 무적을 켜면 줄지 않는다 %d" % ["PASS" if GameState.player_hp == full - 1 else "FAIL", GameState.player_hp])
	_press(KEY_F4)
	await _wait(60)
	who.call("take_hit", 99)
	for i in 240:
		await get_tree().process_frame
	var back: String = "%s:%d" % [GameState.current_route_id, GameState.current_segment]
	print("[WALK] %s 쓰러지면 그 방을 다시 연다 %s, 체력 %d" % ["PASS" if back == there and GameState.player_hp == full else "FAIL", back, GameState.player_hp])
	print("[WALK] %s 출구 %s -> %s, %.1f초 뒤" % ["PASS" if there != here else "FAIL", here, there, t / 60.0])
	await _shot("exit")
	print("[WALK] DONE")
	get_tree().quit()
