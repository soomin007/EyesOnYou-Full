extends Node2D

# 배경 소품 목록 그림. 이름과 함께 한 장씩 그려 저장한다. 방 그림을 맡은 사람이 무엇이 있는지 눈으로 보고 고르게 한다.
# 실행: python tools/hidden_desktop.py --env SHEET_OUT=<폴더> -- --path . --audio-driver Dummy --windowed --resolution 1280x720 tools/gfx_sheet.tscn

const STEEL: Color = Color(0.24, 0.29, 0.33)
const RUST: Color = Color(0.42, 0.24, 0.15)
const CONC: Color = Color(0.19, 0.21, 0.23)
const WARM: Color = Color(1.0, 0.74, 0.42)
const CYAN: Color = Color(0.45, 0.86, 1.0)

var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	GameState.persist_blocked = true
	var out: String = OS.get_environment("SHEET_OUT")
	for page in 5:
		_rng.seed = 7 + page
		var root := Node2D.new()
		add_child(root)
		var p := MeshPainter.new()
		p.rect_v(0, 0, 1280, 720, Color(0.085, 0.105, 0.125), Color(0.045, 0.055, 0.068))
		p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.12)
		match page:
			0: _pipes(p)
			1: _walls(p)
			2: _lamps(p)
			3: _machines(p)
			4: _things(p)
		p.commit(root, 0)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/props_%d.png" % [out, page])
		root.queue_free()
	print("[SHEET] DONE")
	get_tree().quit()

func _cap(p: MeshPainter, x: float, y: float, s: String) -> void:
	var keep: float = p.grain
	p.grain = 0.0
	p.text(Vector2(x, y), s, 13.0, Color(0.80, 0.86, 0.90))
	p.grain = keep

func _pipes(p: MeshPainter) -> void:
	BackdropProps.tube_h(p, 40, 60, 220, 14, STEEL); _cap(p, 40, 82, "tube_h, flange_h")
	BackdropProps.flange_h(p, 150, 60, 14, STEEL)
	BackdropProps.tube_v(p, 330, 30, 130, 12, RUST); _cap(p, 310, 166, "tube_v, flange_v")
	BackdropProps.flange_v(p, 330, 90, 12, RUST)
	BackdropProps.elbow(p, Vector2(440, 60), 12, 34, 1.0, 1.0, STEEL); _cap(p, 420, 166, "elbow")
	BackdropProps.valve(p, 560, 130, 22, Color(0.55, 0.20, 0.15)); _cap(p, 540, 166, "valve")
	BackdropProps.duct_h(p, 640, 40, 280, 54, STEEL); _cap(p, 640, 130, "duct_h")
	BackdropProps.cable_tray(p, 960, 60, 280, STEEL, _rng); _cap(p, 960, 130, "cable_tray")
	BackdropProps.beam_v(p, 60, 210, 34, 190, STEEL); _cap(p, 40, 410, "beam_v")
	BackdropProps.beam_h(p, 140, 230, 200, 22, STEEL); _cap(p, 140, 262, "beam_h")
	BackdropProps.truss_h(p, 380, 220, 260, 46, 52, 8, STEEL); _cap(p, 380, 282, "truss_h")
	BackdropProps.railing(p, 700, 300, 230, 46, STEEL); _cap(p, 700, 310, "railing")
	BackdropProps.ladder(p, 980, 210, 180, 30, STEEL); _cap(p, 966, 410, "ladder")
	BackdropProps.fence(p, 1060, 400, 190, 130, STEEL, 90.0); _cap(p, 1060, 410, "fence")
	MachineProps.catwalk(p, 140, 380, 300, STEEL, 90.0); _cap(p, 140, 400, "MachineProps.catwalk")
	MachineProps.stairs(p, 500, 430, 160, 110, STEEL); _cap(p, 500, 440, "MachineProps.stairs")
	MachineProps.gantry(p, 40, 480, 360, STEEL, 0.6, 60.0); _cap(p, 40, 660, "MachineProps.gantry")
	MachineProps.lattice_tower(p, 480, 680, 60, 24, 210, STEEL); _cap(p, 440, 690, "lattice_tower")
	MachineProps.dish(p, Vector2(620, 560), 50, -0.6, Color(0.42, 0.46, 0.48)); _cap(p, 590, 690, "dish")
	BackdropProps.scaffold(p, 720, 520, 160, 680, STEEL); _cap(p, 720, 690, "scaffold")
	MachineProps.big_fan(p, Vector2(1040, 570), 78, STEEL, 0.5); _cap(p, 960, 690, "MachineProps.big_fan")
	MachineProps.steam(p, 1210, 680, 60, 200, Color(0.7, 0.8, 0.85, 0.5)); _cap(p, 1170, 690, "steam")

func _walls(p: MeshPainter) -> void:
	BackdropProps.panel_wall(p, 30, 30, 390, 250, STEEL, _rng); _cap(p, 30, 288, "panel_wall")
	BackdropProps.concrete_wall(p, 445, 30, 390, 250, CONC, _rng); _cap(p, 445, 288, "concrete_wall")
	BackdropProps.tile_wall(p, 860, 30, 390, 250, 26, 26, Color(0.30, 0.36, 0.36), _rng); _cap(p, 860, 288, "tile_wall")
	BackdropProps.brick_patch(p, 30, 340, 9, 7, Color(0.30, 0.19, 0.16), _rng); _cap(p, 30, 470, "brick_patch")
	BackdropProps.window_lit(p, 280, 340, 130, 80, WARM, STEEL); _cap(p, 280, 440, "window_lit")
	BackdropProps.window_dark(p, 460, 340, 130, 80, Color(0.10, 0.16, 0.24), STEEL); _cap(p, 460, 440, "window_dark")
	BackdropProps.shutter(p, 640, 660, 200, 250, STEEL, 40.0); _cap(p, 640, 670, "shutter")
	BackdropProps.door_steel(p, 900, 660, 76, 138, STEEL, WARM); _cap(p, 890, 670, "door_steel")
	BackdropProps.sign_plate(p, 1040, 360, 190, 70, Color(0.70, 0.52, 0.22), [["B2", 26.0, Color(0.10, 0.07, 0.03)], ["CARGO", 13.0, Color(0.10, 0.07, 0.03)]]); _cap(p, 1040, 440, "sign_plate")
	BackdropProps.hazard_band(p, 1040, 500, 190, 16, Color(0.72, 0.56, 0.16), Color(0.08, 0.08, 0.08)); _cap(p, 1040, 524, "hazard_band")
	BackdropProps.wall_end(p, 1150, 560, 660, 40, STEEL, 1.0); _cap(p, 1120, 670, "wall_end")
	BackdropProps.rubble(p, 40, 660, 260, 90, CONC, _rng); _cap(p, 40, 670, "rubble")
	BackdropProps.weeds(p, 340, 660, 200, 30, Color(0.10, 0.15, 0.13), _rng); _cap(p, 340, 670, "weeds")

func _lamps(p: MeshPainter) -> void:
	BackdropProps.tube_lamp(p, 60, 60, 120, Color(0.80, 0.92, 1.0), STEEL, 330.0); _cap(p, 60, 345, "tube_lamp")
	BackdropProps.pendant_lamp(p, 370, 10, 60, WARM, STEEL, 330.0); _cap(p, 340, 345, "pendant_lamp")
	BackdropProps.street_lamp(p, 620, 330, 230, 1.0, WARM, STEEL); _cap(p, 600, 345, "street_lamp")
	MachineProps.floodlight(p, 920, 60, 2.2, Color(0.86, 0.94, 1.0), STEEL, 330.0); _cap(p, 860, 345, "MachineProps.floodlight")
	BackdropProps.beacon(p, 1100, 200, Color(1.0, 0.30, 0.20), STEEL); _cap(p, 1070, 345, "beacon")
	BackdropProps.window_beam(p, 1160, 60, 60, 240, -60, WARM, 1.6); _cap(p, 1150, 345, "window_beam")
	p.begin_light(MeshPainter.ROTATE, 0.0); p.glow(Vector2(120, 520), 90, 90, Color(1.0, 0.5, 0.2, 0.8)); p.end_light(); _cap(p, 60, 620, "light ROTATE")
	p.begin_light(MeshPainter.SPARK, 0.3); p.glow(Vector2(330, 520), 60, 60, Color(0.7, 0.9, 1.0, 0.9)); p.end_light(); _cap(p, 290, 620, "light SPARK")
	p.wisp(Vector2(560, 520), 130, 90, Color(0.70, 0.78, 0.82, 0.6), 0.2); _cap(p, 500, 620, "wisp")
	p.begin_light(); p.wisp(Vector2(840, 520), 130, 90, Color(0.40, 0.80, 0.95, 0.6), 0.7); p.end_light(); _cap(p, 780, 620, "wisp in light")
	p.fan(Vector2(1100, 520), 74, Color(0.3, 0.36, 0.40), 0.5); _cap(p, 1060, 620, "fan")

func _machines(p: MeshPainter) -> void:
	MachineProps.pump_motor(p, 40, 250, 1.2, STEEL, Color(0.16, 0.34, 0.38)); _cap(p, 40, 260, "pump_motor")
	MachineProps.transformer(p, 330, 250, 190, 150, Color(0.27, 0.31, 0.30), Color(0.44, 0.26, 0.20)); _cap(p, 330, 260, "transformer")
	MachineProps.insulator(p, 580, 130, 14, 14, Color(0.46, 0.28, 0.22)); _cap(p, 555, 260, "insulator")
	MachineProps.switchgear(p, 640, 250, 5, 56, 170, Color(0.26, 0.31, 0.32), [Color(0.4, 0.95, 0.6), Color(1.0, 0.66, 0.26), Color(0.95, 0.3, 0.25)], _rng); _cap(p, 640, 260, "switchgear")
	BackdropProps.tank(p, 980, 250, 110, 170, STEEL); _cap(p, 980, 260, "tank")
	BackdropProps.server_rack(p, 1130, 250, 90, 190, Color(0.11, 0.14, 0.17), [CYAN, Color(0.4, 0.95, 0.6)], _rng); _cap(p, 1130, 260, "server_rack")
	MachineProps.monitor_wall(p, 50, 320, 380, 150, CYAN, STEEL, _rng); _cap(p, 40, 486, "monitor_wall")
	MachineProps.console(p, 50, 600, 380, Color(0.22, 0.26, 0.29), CYAN, _rng); _cap(p, 50, 610, "console")
	BackdropProps.monitor(p, 500, 340, 110, 70, CYAN, STEEL, _rng); _cap(p, 500, 424, "monitor")
	MachineProps.cctv(p, 680, 350, 1.0, STEEL); _cap(p, 660, 424, "cctv")
	MachineProps.speaker(p, 790, 360, 1.0, STEEL); _cap(p, 770, 424, "speaker")
	MachineProps.gas_bottles(p, 500, 600, 5, [Color(0.18, 0.30, 0.34), Color(0.42, 0.18, 0.15), Color(0.32, 0.32, 0.30)], STEEL); _cap(p, 500, 610, "gas_bottles")
	MachineProps.lockers(p, 650, 600, 5, Color(0.20, 0.29, 0.31), _rng); _cap(p, 650, 610, "lockers")
	BackdropProps.shelf_rack(p, 870, 600, 200, 210, 3, STEEL, [Color(0.30, 0.25, 0.20), Color(0.22, 0.26, 0.28)], _rng); _cap(p, 870, 610, "shelf_rack")

func _things(p: MeshPainter) -> void:
	MachineProps.vehicle(p, 40, 230, 0, Color(0.20, 0.25, 0.30)); _cap(p, 40, 246, "vehicle 0")
	MachineProps.vehicle(p, 300, 230, 1, Color(0.30, 0.31, 0.30)); _cap(p, 300, 246, "vehicle 1")
	MachineProps.vehicle(p, 580, 230, 2, Color(0.24, 0.29, 0.28), 1.0, Color(1.0, 0.92, 0.72)); _cap(p, 580, 246, "vehicle 2 (lights)")
	BackdropProps.container(p, 40, 460, 300, 130, Color(0.36, 0.20, 0.16)); _cap(p, 40, 470, "container")
	BackdropProps.crate(p, 400, 460, 74, 62, Color(0.32, 0.25, 0.18)); _cap(p, 400, 470, "crate")
	BackdropProps.barrel(p, 520, 460, Color(0.17, 0.34, 0.40)); _cap(p, 510, 470, "barrel")
	MachineProps.pallet_load(p, 610, 460, 110, 96, Color(0.30, 0.30, 0.28), _rng); _cap(p, 610, 470, "pallet_load")
	var t: TerrainSkin = TerrainSkin.of(Color(0.62, 0.72, 0.78), Color(0.17, 0.20, 0.22), Color(0.55, 0.65, 0.70), 0.12)
	t.deck(p, 850, 400, 200); _cap(p, 760, 470, "TerrainSkin.deck")
	t.slab(p, 1100, 400, 220, _rng); _cap(p, 1000, 470, "TerrainSkin.slab")
	t.hall_floor(p, 0, 1280, 580, _rng); _cap(p, 40, 540, "TerrainSkin.hall_floor, underfloor")
