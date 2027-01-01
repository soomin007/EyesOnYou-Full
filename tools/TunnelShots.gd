extends Node

# 코어로 가는 복도를 정해진 자리마다 멈춰 놓고 찍는다. 걷는 시간을 기다리지 않는다.
# 실행: python tools/hidden_desktop.py --timeout 60 --env SHOT_OUT=<폴더> -- --path . --audio-driver Dummy
#       --windowed --resolution 1280x720 tools/tunnel_shots.tscn
# 걸어온 거리, 켜진 전등 수, 받침 앞에 멈춘 뒤로 지난 시간(초)

const SPOTS: Array = [[0.0, 1, 0.0], [420.0, 3, 0.0], [1500.0, 5, 0.0], [2480.0, 6, 0.0], [3040.0, 6, 0.0], [3260.0, 6, 0.0], [3380.0, 6, 0.3], [3380.0, 6, 0.7], [3380.0, 6, 1.2], [3380.0, 6, 2.2], [3380.0, 6, 3.3]]

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	_run.call_deferred()

func _run() -> void:
	var out: String = OS.get_environment("SHOT_OUT")
	DirAccess.make_dir_recursive_absolute(out)
	GameState.start_main_game()
	GameState.core_tunnel_live = false
	var s: Node = (load("res://scenes/core_tunnel.tscn") as PackedScene).instantiate()
	add_child(s)
	await get_tree().process_frame
	s.set_process(false)
	s.set("_fade_alpha", 0.0)
	s.set("_elapsed", 20.0)
	for k in SPOTS.size():
		var e: Array = SPOTS[k]
		s.set("player_z", float(e[0]))
		var st: Array = s.get("_light_states")
		for i in st.size():
			st[i] = {"on": i < int(e[1]), "t": 5.0}
		s.set("_phase", "witness" if float(e[2]) > 0.0 else "walk")
		s.set("_witness_t", float(e[2]))
		s.set("_end_on", float(e[2]) >= CoreTunnel.END_LAMP_AT)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/tunnel_%d.png" % [out, k])
	# 복도 한 장을 그리는 데 걸리는 시간(그래픽 카드). 복도는 따로 둔 작은 화면에 그린다.
	var view: TunnelView = s.get("_view")
	var rid: RID = (view.get("_port") as SubViewport).get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var sum: float = 0.0
	for i in 40:
		await get_tree().process_frame
		if i >= 10:
			sum += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	print("[SHOTS] DONE gpu %.2f ms, level %d" % [sum / 30.0, view.level])
	get_tree().quit()
