extends Node
# itch.io 표지(630 x 500)를 타이틀 그림의 재료로 그린다. 두 배로 찍어 COVER_OUT 에 저장한다.
# 실행: python tools/hidden_desktop.py --env COVER_OUT=<파일.png> -- --path . --audio-driver Dummy tools/cover_shot.tscn

const SIZE: Vector2i = Vector2i(1260, 1000)

class Cover:
	extends TitleArt

	func _init(open_second_eye: bool = false) -> void:
		super(open_second_eye)
		baked = false      # 표지는 도형으로 그린 그림을 고쳐 쓴다

	# 벽을 걷어 내고 하늘에 제목을 바로 얹는다. 요원은 크게, 오른쪽 아래에 세운다.
	func _draw_near() -> void:
		var p: MeshPainter = layer()
		p.rect_v(-200.0, -120.0, 1700.0, 420.0, Color(0.010, 0.016, 0.030, 0.90), Color(0.010, 0.016, 0.030, 0.0))
		p.push(Vector2(-40.0, -40.0), Vector2(1.52, 1.52))
		_logo(p)
		p.pop()
		p.commit(near, 0, "Logo")
		_eyes()
		var q: MeshPainter = layer()
		q.grain = MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.26)
		q.rect_v(-60.0, 676.0, 1100.0, 200.0, Color(0.058, 0.071, 0.086), Color(0.022, 0.029, 0.038))
		q.rect_v(-60.0, 664.0, 1100.0, 17.0, Color(0.190, 0.220, 0.252), Color(0.074, 0.090, 0.108))
		q.grain = 0.0
		q.rect(-60.0, 664.0, 1100.0, 2.0, Color(0.44, 0.53, 0.62))
		q.push(Vector2(716.0, 666.0), Vector2(3.55, 3.55))
		TitleArt.agent(q)
		q.pop()
		q.commit(near, 0, "Agent")

	# 벽이 없으니 벗겨진 칠 조각은 빼고 글자만 그린다.
	func _logo(p: MeshPainter) -> void:
		p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.20)
		var top_u: float = LOGO_CAP * 1.60
		var at: Vector2 = LOGO_AT
		for ch in ["E", "Y", "E", "S"]:
			at.x += _glyph(p, str(ch), at, top_u) + top_u * 0.15
		at = LOGO_AT + Vector2(0.0, top_u + LOGO_CAP * 0.30)
		for ch in ["O", "N", " ", "Y", "O", "U"]:
			at.x += _glyph(p, str(ch), at, LOGO_CAP) + (LOGO_CAP * 0.15 if str(ch) != " " else 0.0)
		p.grain = 0.0

	# 눈은 글자와 같은 비율로 키운다. 두 번째 눈은 한 번 끝낸 뒤에야 뜨므로 표지에서는 감겨 있다.
	func _iris(c: Vector2, r: float, tone: Color, on: bool) -> void:
		super(c * 1.52 + Vector2(-40.0, -40.0), r * 1.52, tone, on)

	func _fit() -> void:
		root.scale = Vector2.ONE * (float(SIZE.y) / H)
		root.position = Vector2.ZERO
		mid.scale = Vector2(0.86, 0.86)
		mid.position = Vector2(-206.0, 242.0)
		far.position = Vector2(-330.0, 20.0)

func _ready() -> void:
	GameState.persist_blocked = true
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var art := Cover.new(false)
	vp.add_child(art)
	art.look_at_ui(Vector2(980.0, 620.0))
	for k in 90:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(OS.get_environment("COVER_OUT"))
	print("[COVER] DONE")
	get_tree().quit()
