extends Node

# 시작 화면 그림(assets/splash.png)을 뽑는다. 타이틀의 벽과 제목을 크게 당겨 찍고 가장자리를 어둡게 눌러,
# 웹 로딩 화면의 진행 막대가 그림 위에 얹혀도 읽히게 한다. 타이틀 그림을 고치면 다시 뽑는다.
# 실행: python tools/hidden_desktop.py --timeout 40 --env SHOT_OUT=<저장할 파일> -- --path . --audio-driver Dummy
#       --windowed --resolution 1280x720 tools/splash_shot.tscn
# 웹 로딩 화면의 벽(assets/web/wall.webp)은 --env SHOT_EYE=0 을 더해 눈을 끄고 찍어 WebP(품질 80)로 저장한다. 눈은 load.js 가 그린다.
# 찍은 그림은 256색으로 줄여서 넣는다. 첫 화면보다 먼저 내려받는 파일이라 669KB 를 239KB 로 줄인 것이고, 눈으로는 구별되지 않는다.
# from PIL import Image; m = Image.open(찍은 그림).convert("RGB")
# m.quantize(256, palette=m.quantize(256, method=Image.Quantize.MAXCOVERAGE), dither=3).save("assets/splash.png", optimize=True)

const ZOOM: float = 2.0
const LOOK: Vector2 = Vector2(236.0, 168.0)      # 화면 가운데에 놓을 벽의 자리(제목의 한가운데)

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	_run.call_deferred()

func _run() -> void:
	GameState.debug_unlocked = false
	var art := TitleArt.new()
	add_child(art)
	await get_tree().process_frame
	art.root.scale = Vector2(ZOOM, ZOOM)
	art.root.position = Vector2(640.0, 316.0) - LOOK * ZOOM
	var eye: Vector2 = Vector2(99.0, 220.4)          # 제목의 왼쪽 눈(TitleBaked.EYES)
	art.look_at_ui(art.root.position + eye * ZOOM)   # 정면을 본다. 웹 로딩 화면이 같은 자리에서 눈을 움직이기 시작한다
	if OS.get_environment("SHOT_EYE") == "0":
		((art.find_child("Lens0", true, false) as Sprite2D).material as ShaderMaterial).set_shader_parameter("on", 0.0)
	var edge := ColorRect.new()
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
void fragment() {
	vec2 d = (UV - vec2(0.5, 0.44)) * vec2(1.0, 0.92);
	float a = smoothstep(0.30, 0.62, length(d));
	a = max(a, smoothstep(0.80, 1.0, UV.y) * 0.9);
	a = max(a, smoothstep(0.80, 0.88, UV.x));
	a = max(a, 1.0 - smoothstep(0.0, 0.10, UV.x));
	COLOR = vec4(0.031, 0.039, 0.051, a);
}"""
	m.shader = sh
	edge.material = m
	add_child(edge)
	for i in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var out: String = OS.get_environment("SHOT_OUT")
	print("[SHOTS] DONE ", get_viewport().get_texture().get_image().save_png(out))
	get_tree().quit()
