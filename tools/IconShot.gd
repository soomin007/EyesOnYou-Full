extends Node

# 앱과 브라우저 탭의 아이콘(icon.png)을 뽑는다. 게임 속 VEIL 의 두건 얼굴이다. 16px 로 줄어도 두건을 쓴 얼굴로 읽히도록 칸에 가득 채우고 눈을 조금 키운다.
# 예전 아이콘은 동그란 눈알이었다. 눈알 모양이 거슬린다는 지적을 받고 바꿨다(2027-01-01).
#   python tools/hidden_desktop.py --timeout 40 --env ICON_OUT=<저장할 파일> -- --path . --audio-driver Dummy --windowed --resolution 512x512 tools/icon_shot.tscn
# 찍은 그림은 256px 로 줄여 icon.png 로 넣는다.

const SIZE: int = 1024

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	_run.call_deferred()

func _run() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var back := ColorRect.new()
	back.color = Color(0.052, 0.084, 0.110)
	back.size = Vector2(SIZE, SIZE)
	vp.add_child(back)
	var face := VeilFace.new()
	face.framed = false
	face.watch = false
	face.own = false
	face.pose = Vector2(0.10, 0.06)
	face.threads = 26
	face.wide_eyed = 1.35
	face.scale_to = 0.36
	face.lift = 0.52
	face.size = Vector2(SIZE, SIZE)
	vp.add_child(face)
	for s: Variant in [face._back, face._front]:
		((s as MeshInstance2D).material as ShaderMaterial).set_shader_parameter("thin", 0.30)     # 작게 줄면 실이 뭉개지므로 천을 더 채운다
	for i in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	print("[SHOTS] DONE ", vp.get_texture().get_image().save_png(OS.get_environment("ICON_OUT")))
	get_tree().quit()
