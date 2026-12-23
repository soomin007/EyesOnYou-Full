extends Node2D

# 장치 그림 견본판. 장치를 한 화면에 늘어놓고 두 배로 확대해 찍는다. 그림을 고칠 때 방을 띄우지 않고 바로 본다.
# 실행: python tools/hidden_desktop.py --timeout 60 --env SHEET_OUT=<폴더> -- --path . --audio-driver Dummy --windowed --resolution 1280x720 tools/device_sheet.tscn

const GY: float = 300.0

func _ready() -> void:
	GameState.persist_blocked = true
	_run.call_deferred()

func _wall(w: float) -> void:
	var p := MeshPainter.new()
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.25)
	p.rect_v(0.0, -200.0, w, 500.0, Color(0.10, 0.115, 0.13), Color(0.16, 0.18, 0.20))
	p.rect_v(0.0, GY, w, 22.0, Color(0.34, 0.37, 0.40), Color(0.20, 0.22, 0.24))
	p.rect_v(0.0, GY + 22.0, w, 120.0, Color(0.08, 0.09, 0.10), Color(0.04, 0.045, 0.05))
	p.grain = 0.0
	p.rect(0.0, GY, w, 2.5, Color(0.70, 0.74, 0.74))
	p.commit(self, -20)

func _at(x: float, y: float = GY) -> Node2D:
	var n := Node2D.new()
	n.position = Vector2(x, y)
	add_child(n)
	return n

func _run() -> void:
	_wall(2600.0)
	# 1쪽: 엄폐물의 상태
	var x: float = 70.0
	for d in [0, 1, 2]:
		DeviceArt.cover(_at(x), 96.0, 72.0, "car", int(d), 3, int(d))
		x += 118.0
	DeviceArt.cover(_at(x + 4.0), 110.0, 64.0, "car", 0, 4, 3)
	DeviceArt.cover(_at(x + 126.0), 92.0, 92.0, "barricade", 0, 6, 0)
	DeviceArt.cover(_at(70.0, 130.0), 90.0, 150.0, "container", 0, 5, 1)
	DeviceArt.cover(_at(190.0, 130.0), 90.0, 150.0, "container", 3, 5, 2)
	DeviceArt.cover(_at(310.0, 130.0), 84.0, 78.0, "barricade", 3, 4, 2)
	DeviceArt.hurdle(self, Vector2(400.0, 130.0), 46.0, 100.0, 0, 1)
	DeviceArt.hurdle(self, Vector2(480.0, 130.0), 54.0, 128.0, 0, 2)
	DeviceArt.spikes(self, Vector2(580.0, GY - 9.0), 90.0, false)
	DeviceArt.spikes(self, Vector2(580.0, 100.0), 90.0, true)
	# 2쪽: 관문, 레버, 신호선
	var gx: float = 960.0
	DeviceArt.gate_frame(self, Vector2(gx, GY - 330.0), 330.0, -2)
	var door: Node2D = DeviceArt.gate_door(_at(gx, GY - 330.0), 330.0)
	DeviceArt.lamp(door, Vector2(0.0, 330.0 - 137.5), 20.0, 6.0, DeviceArt.DANGER)
	DeviceArt.signal_line(self, PackedVector2Array([Vector2(790.0, GY - 32.0), Vector2(790.0, GY - 210.0), Vector2(928.0, GY - 210.0)]), -3, DeviceArt.AMBER)
	var lv: Node2D = _at(790.0, GY - 32.0)
	DeviceArt.lever_base(lv, 0)
	var h: Array[Node2D] = DeviceArt.lever_handle(lv)
	h[0].rotation = deg_to_rad(-24.0)
	h[1].modulate = DeviceArt.AMBER
	DeviceArt.zone_paint(self, Vector2(690.0, GY), 220.0, 0)
	var pl: Array[Node2D] = DeviceArt.plate(_at(720.0, GY - 4.0), 60.0, 8.0)
	pl[1].modulate = DeviceArt.SAFE
	DeviceArt.gate_emitters(self, Vector2(1120.0, GY - 330.0), 330.0, 1)
	var field: Node2D = DeviceArt.gate_field(_at(1120.0, GY - 330.0), 330.0)
	field.modulate = DeviceArt.DANGER
	DeviceArt.niche(self, Vector2(1230.0, GY), 60.0, 180.0, -5, -1)
	# 3쪽: 셔터, 컨베이어, 이동 발판, 대피 칸
	DeviceArt.niche(self, Vector2(1420.0, GY), 90.0, 210.0, -5, -1)
	DeviceArt.shutter_case(self, Vector2(1590.0, GY - 200.0), 200.0, 2)
	DeviceArt.shutter_leaf(_at(1590.0, GY - 145.0), 26.0, 290.0)
	DeviceArt.shutter_sill(self, Vector2(1590.0, GY), 0)
	DeviceArt.lamp(self, Vector2(1630.0, GY - 224.0), 12.0, 8.0, DeviceArt.AMBER, 3)
	DeviceArt.platform_rail(self, Vector2(1720.0, 60.0), Vector2(1860.0, 60.0), -3)
	DeviceArt.moving_platform(_at(1770.0, 60.0), 150.0)
	DeviceArt.belt(self, 1680.0, 1900.0, GY)
	DeviceArt.belt_arrows(self, 1680.0, 1900.0, GY, 1, 55.0)
	DeviceArt.belt_caps(self, 1680.0, 1900.0, GY, 1)
	# 4쪽: 잠긴 문, 옛 단말, 봉쇄 구역의 문과 등
	DeviceArt.sealed_door(self, Vector2(2000.0, GY), 0)
	DeviceArt.lamp(self, Vector2(2017.0, GY - 66.0), 8.0, 8.0, DeviceArt.DANGER, 3, 40.0)
	DeviceArt.terminal(self, Vector2(2200.0, GY), 0)
	DeviceArt.terminal_screen(self, Vector2(2200.0, GY), 1, 1500).modulate = Color(0.36, 0.90, 0.98)
	DeviceArt.quarantine_wall(self, 70.0, 430.0, GY + 100.0).position = Vector2(2530.0, -100.0)
	DeviceArt.quarantine_door(self, 50.0, GY + 100.0).position = Vector2(2480.0, -100.0)
	var big: Array[Node2D] = DeviceArt.plate(_at(2405.0, GY - 5.0), 70.0, 10.0)
	big[1].modulate = Color(0.95, 0.55, 0.30)
	for lx in [2345.0, 2464.0]:
		DeviceArt.pit_lamp(self).position = Vector2(float(lx), GY)
	var cam := Camera2D.new()
	cam.zoom = Vector2(2.0, 2.0)
	add_child(cam)
	cam.make_current()
	var out: String = OS.get_environment("SHEET_OUT")
	for k in 4:
		cam.global_position = Vector2(320.0 + 640.0 * float(k), 150.0)
		cam.reset_smoothing()
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/dev_%d.png" % [out, k])
	print("[SHEET] DONE")
	get_tree().quit()
