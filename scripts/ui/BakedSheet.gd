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
#   shiver 가늘게 떤다(깊이, 빠르기). 소각로 속에 놓인 드라이브의 빛이다
#   haze   뜨거운 공기 너머처럼 아른거린다(폭 px, 흔들리지 않는 높이, 다 흔들리는 높이, 오르는 빠르기)
# 갈래가 fire 인 것은 그림이 없고 불꽃(fire.gdshader)을 그 자리에 태운다. 셰이더에 줄 값이 burn 에 적혀 있다.
# 갈래가 flame 인 것은 흐름을 풀어 만든 불길의 판을 스스로 돌린다(flame_film.gdshader). fps 는 초당 장수, lag 는 몇 장 어긋나게 시작하는가,
# how 는 셰이더에 줄 값이다. src 가 적혀 있으면 그 이름의 판을 함께 쓴다.
#
# 누르고 있는 동안 나아가는 그림(드라이브를 처리하는 화면)도 있다. to(p) 가 0 이면 아직, 1 이면 다 누른 것이다. 목록 사이는 곧은 선으로
# 잇는다. 굽는 도구의 표(story.py 의 still)도 같은 셈으로 그림을 겹치므로 한쪽을 고치면 다른 쪽도 고친다.
#   on     [[p, 세기], ...]          그림은 짙기가, 빛은 밝기가 따른다
#   go     [[p, 옮긴 x, y], ...]      자리를 옮긴다
#   rise   [[p, 타오른 정도], ...]    갈래가 flame 인 불길의 높이. 0 이면 불이 없다
#   reel   [[p, 몇째 장], ...]        갈래가 film 인 그림의 장을 넘긴다. film 은 [열, 행, 장수]이다. 이웃한 두 장을 섞고, snap 이 적혀 있으면 한 장씩 넘긴다
# 굽는 도구는 tools/bake/acts.py 와 tools/bake/story.py 다.

signal came
signal lost

const INNER: Dictionary = {"acts/act0": "res://assets/title/act0.room", "story/drive": "res://assets/title/drive.room", "story/core_end": "res://assets/title/core_end.room"}
const MAGIC: int = 0x52594f45      # "EOYR"
const WAIT: float = 6.0            # 이만큼 기다려도 오지 않으면 예전 그림을 그린다(초)
const PIC: Shader = preload("res://assets/shaders/title_pic.gdshader")
const LIGHT: Shader = preload("res://assets/shaders/title_light.gdshader")
const FILM: Shader = preload("res://assets/shaders/film_pic.gdshader")
const FIRE: String = "res://assets/shaders/fire.gdshader"
const FLAME: String = "res://assets/shaders/flame_film.gdshader"

var id: String = ""
var far: Node2D = null
var near: Node2D = null
var also: Dictionary = {}          # 층의 이름 → Node2D. 그림의 일부만 따로 움직여야 해서 층이 둘로 모자랄 때 쓴다(CoreEnd)
var people: bool = true
var laid: bool = false             # 구운 그림을 얹었거나 곧 얹는다
var _wait: float = 0.0
var _t: float = 0.0
var _moves: Array = []             # [Sprite2D, 움직임의 갈래, 값]
var _fires: Array[ShaderMaterial] = []
var _flames: Array = []            # [Sprite2D, 자리표의 한 줄] 스스로 도는 불길
var _steps: Array = []             # [Sprite2D, 자리표의 한 줄] 누르고 있는 동안 나아가는 것
var _p: float = 0.0                # 누르고 있는 정도
var _on: Dictionary = {}           # Sprite2D → 그 정도에 따른 세기
var _beat: Dictionary = {}         # Sprite2D → 숨과 깜박임에 따른 밝기. 둘을 곱해 보인다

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
		var head: Dictionary = read(str(INNER[id]))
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
	for e in _flames:
		var fl: Sprite2D = e[0]
		if fl.visible:
			var how: Dictionary = e[1]
			var many: float = float(how["film"][2])
			var f: float = fposmod(_t * float(how["fps"]) + float(how["lag"]), many)
			(fl.material as ShaderMaterial).set_shader_parameter("pick", Vector3(floorf(f), fposmod(floorf(f) + 1.0, many), f - floorf(f)))
	for e in _moves:
		var n: Sprite2D = e[0]
		var v: Array = e[2]
		match str(e[1]):
			"spin":
				n.rotation = fposmod(_t * float(v[2]), TAU)
			"wave":
				_beat[n] = float(v[0]) + float(v[1]) * sin(_t * float(v[2]) + float(v[3]))
				_tint(n)
			"blink":
				var beat: float = _t * float(v[0]) + float(v[1])
				var low: bool = fposmod(sin(floor(beat) * 12.9898 + float(v[1]) * 78.233) * 43758.5453, 1.0) < 0.36
				_beat[n] = 0.22 if low else 1.0
				_tint(n)
			"shiver":
				var s: float = _t * float(v[1])
				_beat[n] = 1.0 - float(v[0]) * (0.5 + 0.25 * sin(s) + 0.15 * sin(s * 1.73 + 1.1) + 0.10 * sin(s * 2.61 + 2.3))
				_tint(n)

# 누르고 있는 정도. 1 을 넘겨 부르면 다 누른 뒤에도 불길처럼 이어지는 것이 멈추지 않는다.
func to(p: float) -> void:
	_p = p
	for e in _steps:
		var n: Sprite2D = e[0]
		var how: Dictionary = e[1]
		if how.has("go"):
			var by: Array = _at(how["go"], p)
			n.position = Vector2(float(how["at"][0]) + float(by[0]), float(how["at"][1]) + float(by[1]))
		if how.has("on"):
			_on[n] = float(_at(how["on"], p)[0])
			n.visible = float(_on[n]) > 0.0
			_tint(n)
		if how.has("rise"):
			var up: float = float(_at(how["rise"], p)[0])
			n.visible = up > 0.0
			(n.material as ShaderMaterial).set_shader_parameter("rise", up)
		if how.has("reel") and n.visible:
			var f: float = minf(float(_at(how["reel"], p)[0]), float(how["film"][2]) - 1.0)
			if bool(how.get("snap", false)):
				f = roundf(f)
			(n.material as ShaderMaterial).set_shader_parameter("pick", Vector3(floorf(f), minf(floorf(f) + 1.0, float(how["film"][2]) - 1.0), f - floorf(f)))

# 목록을 곧은 선으로 이어 p 에서의 값들을 얻는다. 끝을 넘으면 마지막 값이다.
static func _at(keys: Array, p: float) -> Array:
	var was: Array = keys[0]
	for key in keys:
		var e: Array = key
		if float(e[0]) >= p:
			var u: float = 0.0 if float(e[0]) <= float(was[0]) else (p - float(was[0])) / (float(e[0]) - float(was[0]))
			var out: Array = []
			for i in range(1, e.size()):
				out.append(lerpf(float(was[i]), float(e[i]), u))
			return out
		was = e
	return was.slice(1)

# 더하는 빛은 색으로, 덮는 그림은 투명도로 세기를 따른다. 화면에 담기는 값은 1 을 넘지 못해서, 빛의 세기를 투명도에 실으면 1 에서 잘린다.
func _tint(n: Sprite2D) -> void:
	var on: float = float(_on.get(n, 1.0))
	var k: float = float(_beat.get(n, 1.0))
	n.modulate = Color(k * on, k * on, k * on, 1.0) if (n.material as ShaderMaterial).shader == LIGHT else Color(k, k, k, on)

func _lay(plan: Dictionary, tex: Dictionary) -> void:
	var pics: Dictionary = plan["pics"]
	for what in plan["order"]:
		var e: Dictionary = pics[what]
		if bool(e.get("who", false)) and not people:
			continue
		if str(e["kind"]) == "fire":
			_burn(e)
			continue
		var t: Texture2D = tex.get(str(e.get("src", what)))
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
		var film: bool = str(e["kind"]) == "film" or e.has("haze")
		var flame: bool = str(e["kind"]) == "flame"
		m.shader = load(FLAME) if flame else (FILM if film else (PIC if str(e["kind"]) == "pic" else LIGHT))
		m.set_shader_parameter("size", size)
		if flame:
			var give: Dictionary = e["how"]
			for k in give:
				m.set_shader_parameter(str(k), float(give[k]))
			_flames.append([n, e])
		if e.has("film"):
			m.set_shader_parameter("cells", Vector2(float(e["film"][0]), float(e["film"][1])))
		if e.has("haze"):
			m.set_shader_parameter("haze", Vector4(float(e["haze"][0]), float(e["haze"][1]), float(e["haze"][2]), float(e["haze"][3])))
		n.material = m
		for how in ["spin", "wave", "blink", "shiver"]:
			if e.has(how):
				_moves.append([n, how, e[how]])
		if e.has("on") or e.has("go") or e.has("reel") or e.has("rise"):
			_steps.append([n, e])
		_layer(e).add_child(n)
	to(_p)
	set_process(not (_moves.is_empty() and _fires.is_empty() and _flames.is_empty()))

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
	_layer(e).add_child(n)

func _layer(e: Dictionary) -> Node2D:
	return also.get(str(e["layer"]), far if str(e["layer"]) == "far" else near)

# pck 에 든 묶음 하나를 읽어 그림까지 푼다. {"plan", "tex"}
static func read(path: String) -> Dictionary:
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
		if head.has("mips"):
			img.generate_mipmaps()
		tex[what] = ImageTexture.create_from_image(img)
	return {"plan": head["plan"], "tex": tex}
