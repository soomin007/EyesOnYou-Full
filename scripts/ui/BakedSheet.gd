class_name BakedSheet
extends Node

# 3D 로 지어 구운 그림 한 벌을 캔버스의 두 층(far, near)에 얹고 움직인다. 스위치(TexLook)가 켜져 있을 때만 쓴다.
# 막의 첫 그림(ActScene), 목표 카드(Briefing), 드라이브를 처리하는 화면(DisposalArt), 결말(EndingArt)이 쓴다. 구도와 층의 흔들림은 예전 그림과 같다.
#
#   var b := BakedSheet.new("acts/act1", far, near)
#   add_child(b)
#   if not b.open():        # 쓸 그림이 없다. 붓으로 그린 예전 그림을 그린다
#   if b.waiting():         # 웹에서 아직 받는 중이다. 얹으면 came, 끝내 오지 않으면 lost 를 알린다
#
# 처음 켠 사람이 곧 보는 그림은 pck 에 넣었다(INNER). 나머지는 방의 그림처럼 따로 두고(assets/baked/) 쓰기 전에 미리 받아 둔다(ahead).
#
# 그림마다 갈래가 있다. pic 은 덮는 그림, light 는 더하는 빛이다. who 가 적힌 것은 사람을 세울 때만 얹는다.
#   spin   그 자리를 축으로 돈다(가운데 x, y, 초당 라디안). 환풍기의 날개다
#   wave   밝기가 오르내린다(가운데 값, 폭, 빠르기, 어긋난 몫). 날개 사이로 새는 빛줄기다
#   blink  켜졌다 꺼진다(빠르기, 어긋난 몫). 서버의 표시등이다
# 갈래가 fire 인 것은 그림이 없고 불꽃(fire.gdshader)을 그 자리에 태운다. 셰이더에 줄 값이 burn 에 적혀 있다.
# 굽는 도구는 tools/bake/acts.py 와 tools/bake/story.py 다.

signal came
signal lost

const INNER: Dictionary = {"acts/act0": "res://assets/title/act0.room", "story/drive": "res://assets/title/drive.room"}
const MAGIC: int = 0x52594f45      # "EOYR"
const WAIT: float = 6.0            # 이만큼 기다려도 오지 않으면 예전 그림을 그린다(초)
const PIC: Shader = preload("res://assets/shaders/title_pic.gdshader")
const LIGHT: Shader = preload("res://assets/shaders/title_light.gdshader")
const FIRE: String = "res://assets/shaders/fire.gdshader"

var id: String = ""
var far: Node2D = null
var near: Node2D = null
var people: bool = true
var laid: bool = false             # 구운 그림을 얹었거나 곧 얹는다
var _wait: float = 0.0
var _t: float = 0.0
var _moves: Array = []             # [Sprite2D, 움직임의 갈래, 값]
var _fires: Array[ShaderMaterial] = []

func _init(what: String, far_layer: Node2D, near_layer: Node2D, with_people: bool = true) -> void:
	id = what
	far = far_layer
	near = near_layer
	people = with_people
	name = "Baked"
	set_process(false)

# 곧 쓸 그림을 미리 받아 둔다. 웹이 아니면 할 일이 없다.
static func ahead(ids: Array) -> void:
	var there: Array[String] = []
	for what in ids:
		if RoomPages.known(str(what)):
			there.append(str(what))
	RoomPages.want(there)

# 그림을 얹는다. 얹었거나 곧 얹을 것이면 참이고, 쓸 그림이 없으면 거짓이다.
func open() -> bool:
	laid = _open()
	return laid

func _open() -> bool:
	if not TexLook.on():
		return false
	if INNER.has(id):
		var head: Dictionary = _read(str(INNER[id]))
		if head.is_empty():
			return false
		_lay(head["plan"], head["tex"])
		return true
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
		var r: RoomPages.Room = RoomPages.now(id)
		if r != null:
			_wait = 0.0
			_lay(r.plan, r.tex)
			came.emit()
		elif _wait <= 0.0 or not RoomPages.late(id):
			_wait = 0.0
			laid = false
			set_process(false)
			lost.emit()
		return
	_t += delta
	for m in _fires:
		m.set_shader_parameter("t", _t)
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
	for what in plan["order"]:
		var e: Dictionary = pics[what]
		if bool(e.get("who", false)) and not people:
			continue
		if str(e["kind"]) == "fire":
			_burn(e)
			continue
		var t: Texture2D = tex.get(what)
		if t == null:
			continue
		var n := Sprite2D.new()
		n.name = str(what).capitalize()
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
		for how in ["spin", "wave", "blink"]:
			if e.has(how):
				_moves.append([n, how, e[how]])
		(far if str(e["layer"]) == "far" else near).add_child(n)
	set_process(not (_moves.is_empty() and _fires.is_empty()))

func _burn(e: Dictionary) -> void:
	var size := Vector2(float(e["size"][0]), float(e["size"][1]))
	var m := ShaderMaterial.new()
	m.shader = load(FIRE)
	m.set_shader_parameter("size", size)
	var how: Dictionary = e.get("burn", {})
	for k in how:
		m.set_shader_parameter(str(k), float(how[k]))
	var n := ColorRect.new()
	n.name = "Fire"
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.position = Vector2(float(e["at"][0]), float(e["at"][1]))
	n.size = size
	n.material = m
	_fires.append(m)
	(far if str(e["layer"]) == "far" else near).add_child(n)

# pck 에 든 묶음 하나를 읽어 그림까지 푼다. {"plan", "tex"}
static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var all: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if all.size() < 8 or all.decode_u32(0) != MAGIC:
		push_warning("[baked] 읽지 못했다: " + path)
		return {}
	var from: int = 8 + all.decode_u32(4)
	var head: Dictionary = JSON.parse_string(all.slice(8, from).get_string_from_utf8())
	var tex: Dictionary = {}
	for what in head["files"]:
		var at: Array = head["files"][what]
		var img := Image.new()
		if img.load_webp_from_buffer(all.slice(from + int(at[0]), from + int(at[0]) + int(at[1]))) != OK:
			push_warning("[baked] 풀지 못했다: %s %s" % [path, what])
			return {}
		if OS.has_feature("web_android") or OS.has_feature("web_ios"):      # 폰은 방의 그림처럼 반 크기로 쓴다
			img.shrink_x2()
		tex[what] = ImageTexture.create_from_image(img)
	return {"plan": head["plan"], "tex": tex}
