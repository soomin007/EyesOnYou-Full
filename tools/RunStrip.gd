extends Node

# 게임을 받는 동안 달리는 요원의 그림을 뽑는다. 게임 속 요원(AgentRig)의 달리기 한 바퀴를 같은 간격으로 찍어 옆으로 늘어놓는다.
# 로딩 화면(assets/web/load.js)과 방을 기다리는 화면(WaitCover)이 같은 그림을 쓴다. 요원의 모습이나 걸음을 고치면 다시 뽑는다.
#   python tools/bake/load.py run
# 바탕이 투명한 PNG 한 장을 RUN_OUT 에 남긴다. 칸의 크기는 CELL * zoom 이고, 발은 위에서 FLOOR 의 자리에 닿는다.
# 웹의 첫 화면에서는 크게 나오므로 RUN_ZOOM 으로 더 촘촘하게 뽑는다. RUN_STAND=1 이면 가만히 서 있는 모습 한 칸만 뽑는다(받는 것이 멈췄을 때).
# RUN_BARE=1 이면 발밑의 그림자를 뺀다. 웹의 첫 화면에서는 크게 나와서 그림자의 옅은 단계가 나이테처럼 보이므로 load.js 가 부드럽게 그린다.
# 인물은 화면 가운데에서 멀수록 깊이만큼 안쪽으로 밀려 그려지므로, 칸마다 화면을 따로 두고 늘 같은 자리에 세운다.

const Sheet = preload("res://tools/ActorSheet.gd")
const FRAMES: int = 16
var frames: int = FRAMES
const CELL := Vector2(62.0, 62.0)          # 게임 픽셀
const FLOOR: float = 58.0
const LEFT: float = 20.0                    # 칸의 왼쪽에서 두 발 사이까지. 달리는 몸은 그보다 앞으로 나간다
const DT: float = 1.0 / 60.0
var zoom: float = 3.5                       # 게임의 1px 을 몇 px 로 담는가

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	_run.call_deferred()

func _run() -> void:
	if OS.has_environment("RUN_ZOOM"):
		zoom = float(OS.get_environment("RUN_ZOOM"))
	if OS.get_environment("RUN_STAND") == "1":
		frames = 1
	var views: Array[SubViewport] = []
	for i in frames:
		var vp := SubViewport.new()
		vp.size = Vector2i((CELL * zoom).round())
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.disable_3d = true
		add_child(vp)
		var hold := Node2D.new()
		hold.position = Vector2(LEFT, FLOOR) * zoom
		hold.scale = Vector2(zoom, zoom)
		vp.add_child(hold)
		_pose(hold, float(i) / float(frames))
		views.append(vp)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var one: Vector2i = views[0].size
	var out: Image = Image.create_empty(one.x * frames, one.y, false, Image.FORMAT_RGBA8)
	for i in frames:
		var im: Image = views[i].get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		out.blit_rect(im, Rect2i(Vector2i.ZERO, one), Vector2i(one.x * i, 0))
	print("[SHOTS] DONE ", out.save_png(OS.get_environment("RUN_OUT")))
	get_tree().quit()

# 달리는 자세가 자리 잡을 때까지 돌린 다음, 바퀴의 goal 자리에서 멈춘다(GaitSheet 와 같은 방법).
func _pose(hold: Node2D, goal: float) -> void:
	var who := Sheet.Puppet.new()
	hold.add_child(who)
	who.behavior = who
	who.velocity = Vector2(240.0, 0.0) if frames > 1 else Vector2.ZERO
	var rig: HumanRig = (load("res://scripts/CharacterArt.gd") as GDScript).call("build_player", who) as HumanRig
	rig.set_process(false)
	var gone: float = 0.0
	var last: float = rig.phase
	for i in 150:
		rig.advance(DT)
		gone += fposmod(rig.phase - last, 1.0)
		last = rig.phase
	if frames > 1:
		_to_goal(rig, goal, gone / 150.0)
	if OS.get_environment("RUN_BARE") == "1":
		rig.bones[ActorRig.SHADE] = Vector4.ZERO      # 그늘의 크기를 0 으로 줄인다
		rig.flush()

func _to_goal(rig: HumanRig, goal: float, per: float) -> void:
	for i in 400:
		var left: float = fposmod(goal - rig.phase, 1.0)
		if left < 0.0005 or left > 0.9995:
			break
		rig.advance(DT * minf(1.0, left / per))
