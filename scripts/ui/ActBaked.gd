class_name ActBaked
extends Node

# 3D 로 지어 구운 막의 첫 그림. 스위치(TexLook)가 켜져 있으면 ActScene 이 예전 그림 대신 이것을 far 와 near 두 층에 얹는다.
# 구도와 층의 흔들림은 예전 그림과 같으므로 쓰는 쪽(브리핑, 사망, 재진입, 크레딧)은 어느 그림인지 몰라도 된다.
#
# 1막의 그림은 처음 켠 사람이 곧 보므로 pck 에 넣었다(assets/title/act0.room). 나머지는 방의 그림처럼 따로 두고(assets/baked/acts/)
# 한 막 앞서 받아 둔다(ahead). 웹에서 아직 오지 않았으면 잠시 어둡게 두고 기다리고, 끝내 오지 않으면 예전 그림을 그린다.
#
# 그림마다 갈래가 있다. pic 은 덮는 그림, light 는 더하는 빛이다. who 가 적힌 것은 사람을 세울 때만 얹는다.
#   spin   그 자리를 축으로 돈다(가운데 x, y, 초당 라디안). 환풍기의 날개다
#   wave   밝기가 오르내린다(가운데 값, 폭, 빠르기, 어긋난 몫). 날개 사이로 새는 빛줄기다
#   blink  켜졌다 꺼진다(빠르기, 어긋난 몫). 서버의 표시등이다
# 굽는 도구는 tools/bake/acts.py 다.

const HOME: String = "res://assets/title/act0.room"
const MAGIC: int = 0x52594f45      # "EOYR"
const WAIT: float = 6.0            # 이만큼 기다려도 오지 않으면 예전 그림을 그린다(초)
const PIC: Shader = preload("res://assets/shaders/title_pic.gdshader")
const LIGHT: Shader = preload("res://assets/shaders/title_light.gdshader")

var scene: ActScene = null
var laid: bool = false             # 구운 그림을 얹었거나 곧 얹는다
var _wait: float = 0.0
var _t: float = 0.0
var _moves: Array = []             # [Sprite2D, 움직임의 갈래, 값]

func _init(of: ActScene) -> void:
	scene = of
	name = "Baked"
	set_process(false)

static func id_of(act: int) -> String:
	return "acts/act%d" % act

# 다음 막의 그림을 미리 받아 둔다. 웹이 아니면 할 일이 없다.
static func ahead(act: int) -> void:
	if act >= 1 and act <= 4 and RoomPages.known(id_of(act)):
		RoomPages.want([id_of(act)] as Array[String])

# 그림을 얹는다. 얹었거나 곧 얹을 것이면 참이고, 쓸 그림이 없으면 거짓이다.
func open() -> bool:
	laid = _open()
	return laid

func _open() -> bool:
	if not TexLook.on():
		return false
	if scene.act == 0:
		var head: Dictionary = _read(HOME)
		if head.is_empty():
			return false
		_lay(head["plan"], head["tex"])
		return true
	var id: String = id_of(scene.act)
	if not RoomPages.known(id):
		return false
	var r: RoomPages.Room = RoomPages.now(id)
	if r != null:
		_lay(r.plan, r.tex)
		return true
	if not RoomPages.late(id):
		return false
	_wait = WAIT
	set_process(true)
	return true

# 그림이 오기를 기다리는 중인가
func waiting() -> bool:
	return _wait > 0.0

func _process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		var r: RoomPages.Room = RoomPages.now(id_of(scene.act))
		if r != null:
			_wait = 0.0
			_lay(r.plan, r.tex)
			scene.appear()
		elif _wait <= 0.0 or not RoomPages.late(id_of(scene.act)):
			_wait = 0.0
			set_process(false)
			scene.draw_old()
			scene.appear()
		return
	_t += delta
	for e in _moves:
		var n: Sprite2D = e[0]
		var v: Array = e[2]
		match str(e[1]):
			"spin":
				n.rotation = fposmod(_t * float(v[2]), TAU)
			"wave":
				var on: float = float(v[0]) + float(v[1]) * sin(_t * float(v[2]) + float(v[3]))
				n.modulate = Color(on, on, on, 1.0)
			"blink":
				var beat: float = _t * float(v[0]) + float(v[1])
				var low: bool = fposmod(sin(floor(beat) * 12.9898 + float(v[1]) * 78.233) * 43758.5453, 1.0) < 0.36
				var k: float = 0.22 if low else 1.0
				n.modulate = Color(k, k, k, 1.0)

func _lay(plan: Dictionary, tex: Dictionary) -> void:
	var pics: Dictionary = plan["pics"]
	for id in plan["order"]:
		var e: Dictionary = pics[id]
		if bool(e.get("who", false)) and not scene.people:
			continue
		var t: Texture2D = tex.get(id)
		if t == null:
			continue
		var n := Sprite2D.new()
		n.name = str(id).capitalize()
		n.texture = t
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var size := Vector2(float(e["size"][0]), float(e["size"][1]))
		n.scale = size / t.get_size()
		n.position = Vector2(float(e["at"][0]), float(e["at"][1]))
		n.centered = e.has("spin")
		if n.centered:
			n.position = Vector2(float(e["spin"][0]), float(e["spin"][1]))
		var m := ShaderMaterial.new()
		m.shader = PIC if str(e["kind"]) == "pic" else LIGHT
		m.set_shader_parameter("size", size)
		n.material = m
		for what in ["spin", "wave", "blink"]:
			if e.has(what):
				_moves.append([n, what, e[what]])
		(scene.far if str(e["layer"]) == "far" else scene.near).add_child(n)
	set_process(not _moves.is_empty())

# pck 에 든 묶음 하나를 읽어 그림까지 푼다. {"plan", "tex"}
static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var all: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if all.size() < 8 or all.decode_u32(0) != MAGIC:
		push_warning("[acts] 읽지 못했다: " + path)
		return {}
	var from: int = 8 + all.decode_u32(4)
	var head: Dictionary = JSON.parse_string(all.slice(8, from).get_string_from_utf8())
	var tex: Dictionary = {}
	for id in head["files"]:
		var at: Array = head["files"][id]
		var img := Image.new()
		if img.load_webp_from_buffer(all.slice(from + int(at[0]), from + int(at[0]) + int(at[1]))) != OK:
			push_warning("[acts] 풀지 못했다: %s %s" % [path, id])
			return {}
		if OS.has_feature("web_android") or OS.has_feature("web_ios"):      # 폰은 방의 그림처럼 반 크기로 쓴다
			img.shrink_x2()
		tex[id] = ImageTexture.create_from_image(img)
	return {"plan": head["plan"], "tex": tex}
