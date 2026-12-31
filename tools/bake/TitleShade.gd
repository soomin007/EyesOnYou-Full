extends Node

# 난이도를 고르는 벽에 그림자를 드리울 경비와 로봇의 윤곽을 찍는다. 요원은 TitleScene.gd 가 따로 세운다. tools/bake/title.py 의 shade 가 숨은 데스크톱에서 띄운다. 직접 띄우지 않는다.
# 그림자는 빛을 등진 몸의 윤곽일 뿐이라 3D 로 다시 짓지 않고, 게임 속 인물의 구운 몸(ActorRig)을 크게 찍어 쓴다.
# SHADE_OUT 폴더에 몸마다 흑백 그림 한 장(<이름>.png, 몸이 흰색)이 나온다. 발밑은 FOOT 이고 게임의 1px 이 ZOOM 화소다. 자리와 크기와 번짐은 title.py 가 정한다.

const Sheet: GDScript = preload("res://tools/ActorSheet.gd")
const ZOOM: float = 10.0
const SIZE := Vector2i(1200, 960)
const FOOT := Vector2(560.0, 920.0)

# 이름 -> [몸에 켜 둘 값, 자세를 잡는 프레임 수, 그 자세를 부르는 값]
const WHO: Dictionary = {
	"guard": [{}, 40, {"alert": true}],
	"guard_up": [{}, 18, {"startled": true}],
	"giant_up": [{"ace": true, "robot": true, "elite": true}, 18, {"startled": true}],
}

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	var ok: bool = true
	for id: String in WHO:
		if not await _shoot(id):
			ok = false
	print("[BAKE] DONE" if ok else "[BAKE] FAIL")
	get_tree().quit(0 if ok else 1)

func _shoot(id: String) -> bool:
	var e: Array = WHO[id]
	var view := SubViewport.new()
	view.size = SIZE
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var hold := Node2D.new()
	hold.position = FOOT
	hold.scale = Vector2(ZOOM, ZOOM)
	view.add_child(hold)
	var who: Node2D = Sheet.Puppet.new()
	hold.add_child(who)
	who.id = "patrol"
	who.behavior = who
	for key: String in e[0]:
		who.set(key, e[0][key])
	var rig: HumanRig = CharacterArt.build_patrol(who) as HumanRig
	rig.set_process(false)
	for k in 40:
		rig.advance(Sheet.DT)
	for key: String in e[2]:
		who.set(key, e[2][key])
	for k in int(e[1]):
		rig.advance(Sheet.DT)
	for b: int in [ActorRig.SHADE, ActorRig.AURA, ActorRig.MARK]:
		rig.hide_bone(b)
	# 정예의 몸을 두르는 빛은 윤곽이 아니다
	rig.mat.set_shader_parameter("edge", 0.0)
	rig.mat.set_shader_parameter("halo", 0.0)
	rig.mat.set_shader_parameter("chan", Vector4.ZERO)
	rig.flush()
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = view.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	var data: PackedByteArray = img.get_data()
	var out: PackedByteArray = PackedByteArray()
	out.resize(SIZE.x * SIZE.y)
	for i in out.size():
		out[i] = data[i * 4 + 3]
	Image.create_from_data(SIZE.x, SIZE.y, false, Image.FORMAT_L8, out).save_png("%s/%s.png" % [OS.get_environment("SHADE_OUT"), id])
	print("[BAKE] %s" % id)
	view.queue_free()
	await get_tree().process_frame
	return true
