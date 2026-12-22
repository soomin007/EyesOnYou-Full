extends Node

# 훈련장을 왼쪽 끝에서 오른쪽 끝까지 일곱 자리로 찍는다. 마지막은 차단막이 꺼진 뒤다. 단계마다 나오는 표지와 표적도 모두 켜 둔다.
# 실행: python tools/hidden_desktop.py --timeout 60 --env SHOT_OUT=<폴더> -- --path . --audio-driver Dummy --windowed --resolution 1280x720 --fixed-fps 60 --disable-vsync tools/tutorial_shots.tscn

const SPOTS: Array = [Vector2(640.0, 440.0), Vector2(1280.0, 330.0), Vector2(1880.0, 440.0), Vector2(2440.0, 440.0), Vector2(2960.0, 440.0), Vector2(3160.0, 440.0), Vector2(3160.0, 440.0)]

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()

func _run() -> void:
	var out: String = OS.get_environment("SHOT_OUT")
	DirAccess.make_dir_recursive_absolute(out)
	GameState.start_main_game()
	GameState.player_level = 99
	seed(20261222)
	var t: Node = (load("res://scenes/tutorial.tscn") as PackedScene).instantiate()
	add_child(t)
	var spare := Node2D.new()
	add_child(spare)
	spare.visible = false
	var t0: int = Time.get_ticks_usec()
	Training.build(spare, Vector2(3800.0, 720.0), 600.0, [])
	print("[SHOTS] build %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	spare.queue_free()
	for i in 95:
		await get_tree().physics_frame
	var saved: int = 0
	for k in SPOTS.size():
		# 그 자리에 갔을 때 보일 것만 켠다
		match k:
			1: t.call("_advance_to", 1)
			2: t.call("_advance_to", 2)
			3: t.call("_advance_to", 3)
			4:
				t.set("skill_picked_id", "explosive")
				t.call("_advance_to", 4)
			5: t.call("_advance_to", 5)
			6: t.call("_advance_to", 6)
		(t.get("player") as Node2D).global_position = Vector2((SPOTS[k] as Vector2).x - 260.0, 600.0)
		(t.get("player") as Node2D).reset_physics_interpolation()
		var cam := Camera2D.new()
		add_child(cam)
		cam.global_position = SPOTS[k]
		cam.make_current()
		# 앞 구간의 자막이 남지 않게 치우고, 새 자막이 다 나올 때까지 기다린다
		for i in 45:
			await get_tree().physics_frame
			await get_tree().process_frame
		var box: Node = t.get("veil_sub_box")
		if box != null:
			for n in box.get_children():
				if n.get_index() < box.get_child_count() - 1:
					n.free()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if get_viewport().get_texture().get_image().save_png("%s/tutorial_%d.png" % [out, k]) == OK:
			saved += 1
		cam.queue_free()
	print("[SHOTS] DONE saved=", saved)
	get_tree().quit()
