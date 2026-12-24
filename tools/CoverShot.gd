extends Node
# itch.io 표지(630 x 500)를 그린다. 두 배로 찍어 COVER_OUT 에 저장한다.
# 실행: python tools/hidden_desktop.py --env COVER_OUT=<파일.png> -- --path . --audio-driver Dummy tools/cover_shot.tscn
#
# 이 게임이 다른 게임과 다른 점은 VEIL 하나다. 그래서 표지의 주인공도 VEIL 이다. 천장에서 내려온 빛의 실이 두건으로 모이고,
# 그 앞에 요원이 작게 서 있다. 목록에서는 표지가 315 x 250 으로 줄어 나오므로 두 눈과 제목만은 그 크기에서도 읽혀야 한다.

const SIZE: Vector2i = Vector2i(1260, 1000)

class Cover:
	extends TitleArt

	const MID: float = 453.6             # 그림 좌표의 가운데(630 x 500 을 720 높이로 본 것)
	const FLOOR: float = 505.0
	const CAP: float = 88.0              # 제목 글자의 높이

	func _init() -> void:
		super(false)
		baked = false

	func _draw_far() -> void:
		var c := Vector2(MID, 256.0)
		var p: MeshPainter = layer()
		p.rect_v(-20.0, -20.0, 960.0, 560.0, Color(0.012, 0.018, 0.030), Color(0.024, 0.036, 0.052))
		p.begin_light()
		p.glow(c, 560.0, 430.0, Color(EYE.r * 0.40, EYE.g * 0.56, EYE.b * 0.80, 0.44), 1.7)
		p.end_light()
		for k in 190:
			var u: float = rng.randf_range(-1.0, 1.0)
			var top := Vector2(c.x + signf(u) * pow(absf(u), 0.8) * 660.0, -24.0)
			var to := c + Vector2(u * 106.0, -222.0 + absf(u) * 72.0)
			var bend := Vector2(lerpf(top.x, to.x, 0.72), lerpf(top.y, to.y, 0.45) + absf(u) * 96.0)
			var cut: float = rng.randf_range(0.30, 0.84) if rng.randf() < absf(u) * 0.80 else 1.0
			var lit: float = rng.randf_range(0.12, 0.40) * (1.0 - 0.45 * absf(u))
			var from: Vector2 = top
			for i in range(1, 15):
				var t: float = minf(i / 14.0, cut)
				var at: Vector2 = top.lerp(bend, t).lerp(bend.lerp(to, t), t)
				p.line(from, at, 1.1, Color(EYE.r * 0.8, EYE.g, EYE.b, lit * (0.35 + 0.65 * t)))
				from = at
				if t >= cut:
					break
			if cut < 1.0:
				p.line(from, from + Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(16.0, 42.0)), 1.1, Color(EYE.r * 0.8, EYE.g, EYE.b, lit))
		p.commit(far, 0, "Threads")
		var face := VeilFace.new()
		face.framed = false
		face.watch = false
		face.own = false
		face.pose = Vector2(0.0, 0.34)
		face.threads = 230
		face.scale_to = 0.245
		face.lift = 0.42
		face.size = Vector2(730.0, 730.0)
		face.position = c - Vector2(365.0, 730.0 * 0.42)
		far.add_child(face)

	func _draw_mid() -> void:
		pass

	func _draw_near() -> void:
		var p: MeshPainter = layer()
		p.rect_v(-20.0, FLOOR - 40.0, 960.0, 300.0, Color(0.020, 0.028, 0.040, 0.0), Color(0.010, 0.013, 0.020))
		p.rect_v(-20.0, FLOOR - 8.0, 960.0, 260.0, Color(0.036, 0.052, 0.070), Color(0.010, 0.013, 0.019))
		p.rect(-20.0, FLOOR - 9.0, 960.0, 1.6, Color(0.14, 0.21, 0.25))
		p.begin_light()
		p.glow(Vector2(MID, FLOOR + 6.0), 400.0, 30.0, Color(EYE.r, EYE.g, EYE.b, 0.50), 1.5)
		p.end_light()
		p.poly_v(PackedVector2Array([Vector2(MID - 26.0, FLOOR), Vector2(MID + 26.0, FLOOR), Vector2(MID + 84.0, FLOOR + 96.0), Vector2(MID - 84.0, FLOOR + 96.0)]),
			FLOOR, Color(0.0, 0.0, 0.0, 0.78), FLOOR + 96.0, Color(0.0, 0.0, 0.0, 0.0))
		p.push(Vector2(MID, FLOOR + 2.0), Vector2(1.40, 1.40))
		TitleArt.agent(p, Color(0.56, 0.96, 1.0, 1.0), Color(0.56, 0.96, 1.0, 0.8))
		p.pop()
		p.commit(near, 0, "Agent")
		var q: MeshPainter = layer()
		q.grain = MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.16)
		_words(q, "EYES ON YOU", CAP, FLOOR + 92.0)
		q.grain = 0.0
		q.commit(near, 0, "Words")

	# 한 줄로 적은 제목. 먼저 폭을 재고 가운데에 앉힌다.
	func _words(p: MeshPainter, line: String, u: float, y: float) -> void:
		var wide: float = 0.0
		for pass_no in 2:
			var x: float = MID - wide * 0.5 if pass_no == 1 else -4000.0
			var from: float = x
			for ch in line:
				x += _glyph(p, str(ch), Vector2(x, y), u) + (u * 0.15 if str(ch) != " " else 0.0)
			wide = x - from - u * 0.15

	func _fit() -> void:
		root.scale = Vector2.ONE * (float(SIZE.y) / H)
		root.position = Vector2.ZERO

func _ready() -> void:
	GameState.persist_blocked = true
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	vp.add_child(Cover.new())
	for k in 90:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(OS.get_environment("COVER_OUT"))
	print("[COVER] DONE")
	get_tree().quit()
