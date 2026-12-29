class_name LookTest
extends SubViewport

# 구운 인물과 장치가 이 기기에서 정말 그려지는지 확인한다. 웹에서 첫 방에 들어서기 직전, 화면을 가리고 있는 동안에 한 번만 한다.
#
# 성능이 낮은 패드에서 방과 그림자는 보이는데 요원의 몸만 보이지 않는다는 말을 들었다(2026-12-29). 구운 몸의 셰이더는 방의 셰이더보다
# 길고 복잡해서, 오래된 그래픽 칩은 그것만 컴파일하지 못할 수 있다. 엔진은 그럴 때 콘솔에 오류를 적고 아무것도 그리지 않는다.
# 기기마다 이유가 달라 미리 알 수 없으므로, 작은 그림판에 요원과 장치를 하나씩 세우고 화소를 읽어 본다. 비어 있으면 그 종류의 구운 그림을
# 쓰지 않는다(RoomPages.blind_to). 그러면 그림을 받지 못했을 때와 똑같이 예전 그림이 나온다.
#
# RoomPages 가 부르므로 인물과 장치의 스크립트는 이름 대신 파일로 부른다. 이름을 적으면 서로를 물고 돈다(tools/load_order.py).

const SIDE: int = 80                 # 요원의 키가 56이다
const NEED: int = 60                 # 이보다 적은 점만 칠해졌으면 그려지지 않은 것으로 본다. 요원은 700점, 판자는 1500점쯤 칠한다
const LATER: int = 3                 # 그림판을 붙인 뒤 이만큼의 장면이 지나야 그려져 있다

var kinds: Array[String] = []        # 이번에 확인할 종류. "actors" 와 "devices" 가운데 그림이 와 있는 것
var failed: Array[String] = []
var done: bool = false

# 요원의 몸 그림이 이름으로 읽어 가는 값들. 서 있기만 한다.
class Stand extends Node2D:
	var velocity: Vector2 = Vector2.ZERO
	var hp: int = 3
	var attack_cd: float = 0.0
	var dash_timer: float = 0.0
	var jumps_used: int = 0
	var gliding: bool = false
	var _charging: bool = false
	var _hide_k: float = 0.0

	func is_on_floor() -> bool:
		return true

func _ready() -> void:
	size = Vector2i(SIDE * 2, SIDE)
	transparent_bg = true
	disable_3d = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if kinds.has("actors"):
		_stand()
	if kinds.has("devices"):
		_plank()
	for i in LATER:
		await get_tree().process_frame
	_read()

func _stand() -> void:
	var who := Stand.new()
	who.position = Vector2(float(SIDE) * 0.5, float(SIDE) - 8.0)
	add_child(who)
	var rig: Node2D = (load("res://scripts/CharacterArt.gd") as GDScript).call("build_player", who) as Node2D
	if rig != null:
		rig.set_process(false)
		rig.call("sit_for_card")

func _plank() -> void:
	var d: RefCounted = (load("res://scripts/gfx/BakedDevice.gd") as GDScript).new() as RefCounted
	d.call("part", "hatch70")
	var held: Node2D = Node2D.new()
	held.position = Vector2(float(SIDE) * 1.5, float(SIDE) * 0.5)
	add_child(held)
	d.call("into", (load("res://scripts/gfx/BakedDevice.gd") as GDScript).call("blank", held))

func _read() -> void:
	var seen: Image = get_texture().get_image()
	for k in kinds:
		var at: int = 0 if k == "actors" else SIDE
		var n: int = 0
		if seen != null and not seen.is_empty():
			for y in SIDE:
				for x in SIDE:
					var c: Color = seen.get_pixel(at + x, y)
					n += 1 if c.a > 0.5 and maxf(c.r, maxf(c.g, c.b)) > 0.02 else 0
		if n < NEED:
			failed.append(k)
			push_warning("[look] %s: 구운 그림이 그려지지 않는다(%d점). 예전 그림으로 바꾼다. %s" % [k, n, RenderingServer.get_video_adapter_name()])
		elif OS.has_feature("web"):
			print("[look] %s: %d점" % [k, n])
	done = true
