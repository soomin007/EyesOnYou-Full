class_name TitleBaked
extends Node

# 3D 로 지어 구운 타이틀. 스위치(TexLook)가 켜져 있으면 TitleArt 가 예전 그림 대신 이것을 far, mid, near 세 층에 얹는다.
# 자리(HOME, MENU_AT, DOORS_AT)와 문의 위치는 예전 그림과 같으므로 Title.gd 는 어느 그림인지 몰라도 된다.
#
# 그림은 assets/title/title.room 한 파일에 모여 있고 pck 에 들어간다. 방의 그림과 달리 웹에서도 따로 받아 오지 않는다. 켜자마자 보이는 화면이라서다.
# 제목 자리의 그림은 바로 풀고, 문과 그 사이의 벽은 그다음 프레임부터 하나씩 푼다. 그 전에 카메라가 떠나면 남은 것을 그 자리에서 푼다.
# 등의 빛은 빛만 따로 구운 장이다. 바탕 그림에 더하면 그 등을 켜고 구운 것과 같아진다.
# 굽는 도구는 tools/bake/title.py 다.

const FILE: String = "res://assets/title/title.room"
const MAGIC: int = 0x52594f45      # "EOYR"
const PIC: Shader = preload("res://assets/shaders/title_pic.gdshader")
const LIGHT: Shader = preload("res://assets/shaders/title_light.gdshader")
const LEVEL: Shader = preload("res://assets/shaders/title_level.gdshader")

var art: TitleArt = null
var _all: PackedByteArray = PackedByteArray()
var _files: Dictionary = {}
var _from: int = 0
var _seat: Dictionary = {}        # 이름 → 쓰는 자리
var _node: Dictionary = {}        # 이름 → Sprite2D
var _wait: Array[String] = []     # 아직 풀지 않은 그림

func _init(owner_art: TitleArt) -> void:
	art = owner_art

# 그림을 얹는다. 파일이 없거나 틀렸으면 거짓을 돌려주고, 그러면 예전 그림을 그린다.
func open() -> bool:
	var head: Dictionary = _read(FILE)
	if head.is_empty():
		return false
	var plan: Dictionary = head["plan"]
	var pics: Dictionary = plan["pics"]
	var lamp: Array = [Node2D.new(), Node2D.new()]
	for id in plan["order"]:
		var e: Dictionary = pics[id]
		if str(e["kind"]) == "cast":
			_seat[id] = str(e["seat"])
			_wait.append(str(id))
		if str(e["layer"]) == "":
			continue
		var n := Sprite2D.new()
		n.name = str(id).capitalize()
		n.centered = false
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		n.position = Vector2(float(e["at"][0]), float(e["at"][1]))
		n.visible = false
		var m := ShaderMaterial.new()
		m.shader = PIC if str(e["kind"]) == "pic" else LIGHT
		var size := Vector2(float(e["size"][0]), float(e["size"][1]))
		m.set_shader_parameter("size", size)
		m.set_shader_parameter("soft", Vector4(float(e["soft"][0]), float(e["soft"][1]), float(e["soft"][2]), float(e["soft"][3])))
		n.material = m
		n.set_meta("size", size)
		_node[id] = n
		_seat[id] = str(e["seat"])
		_wait.append(str(id))
		var home: Node2D = {"far": art.far, "mid": art.mid, "near": art.near}[str(e["layer"])]
		match str(id):
			"door0", "core0", "door1", "core1":
				# 넓고 성긴 빛과 문만 담은 촘촘한 빛을 한 마디에 묶어 함께 켜고 끈다
				var l: Node2D = lamp[int(str(id).right(1))]
				if l.get_parent() == null:
					home.add_child(l)
					art._lamps.append(l)
				l.add_child(n)
				continue
			"open0", "open1":
				art._doors.append(n)
			"sweep":
				m.set_shader_parameter("at", n.position)
				# 빛줄기의 방향은 다음 프레임부터 안다. 꺼 두지 않으면 첫 장면에서 줄기가 훑을 자리가 통째로 환하게 나온다
				for b: String in ["beam_a", "beam_b"]:
					m.set_shader_parameter(b, Vector4(0.0, 0.0, 0.0, 0.0001))
			"torch", "beam":
				m.set_shader_parameter("at", n.position)
				n.modulate = Color.BLACK
			"level":
				m.shader = LEVEL
				var c: Dictionary = pics["cast0"]
				m.set_shader_parameter("box", Vector4(float(c["at"][0]) - n.position.x, float(c["at"][1]) - n.position.y, float(c["size"][0]), float(c["size"][1])))
				m.set_shader_parameter("tint", LEVEL_TINT)
			"beam2":
				m.set_shader_parameter("at", n.position)
				n.modulate = Color.BLACK
			"agent":
				m.set_shader_parameter("breath", Vector4(1.1, 70.0, 142.0, 1.5))
		home.add_child(n)
	ready_for("home")
	return true

# 그 자리에 쓰는 그림을 다 풀어 둔다.
func ready_for(seat: String) -> void:
	var left: Array[String] = []
	for id in _wait:
		if str(_seat[id]) == seat:
			_fill(id)
		else:
			left.append(id)
	_wait = left

# 카메라가 to 로 떠난다. 가는 길에 보이는 벽과 닿을 자리의 그림이 있어야 한다.
func leave_for(to: Vector2) -> void:
	ready_for("way")
	ready_for({TitleArt.DOORS_AT: "doors", TitleArt.MENU_AT: "menu"}.get(to, "home"))

const TORCH: Color = Color(0.42, 0.86, 1.0)      # VEIL 의 빛이다

# 고른 글을 비추는 VEIL 의 빛. at 은 벽 좌표이고 wide 는 빛이 옆으로 퍼진 만큼, tall 은 메뉴에서 빛이 덮는 높이의 반, power 0 이면 꺼진다.
func torch(at: Vector2, wide: float, tall: float, power: float) -> void:
	for e: Array in [["torch", at.x >= 0.0], ["beam", at.x < 0.0 and level_now < 0], ["beam2", at.x < 0.0 and level_now >= 0]]:
		var n: Sprite2D = _node.get(str(e[0])) as Sprite2D
		if n == null or n.texture == null:
			continue
		n.visible = bool(e[1]) and power > 0.004
		if n.visible:
			n.modulate = TORCH * power
			(n.material as ShaderMaterial).set_shader_parameter("spot", Vector4(at.x, at.y, maxf(wide, 1.0), tall))

# 난이도를 고르는 벽. 같은 벽인데 오른쪽 불빛 앞에 서 있는 몸과 빛의 색이 난이도마다 다르다. 그림자가 그 난이도를 한눈에 알려 준다.
# 견습 요원은 초록 빛에 요원 혼자이고, 신입 요원은 흰 빛에 경비 하나, 현장 요원은 노란 빛에 둘이 맞서며, 베테랑 요원은 붉은 빛에 대형 로봇이 덮쳐 온다.
# 전설 요원은 보랏빛에 옛 VEIL 이 두 팔을 내린다. 아직 열리지 않았으면 불이 꺼진다(DARK). 다섯 빛은 한눈에 달라야 한다. 견습 요원도 노랬는데
# 현장 요원과 겹쳐 보인다는 말을 듣고 바꿨다(2027-01-01).
const LEVEL_TINT: PackedVector3Array = [Vector3(0.66, 1.20, 0.72), Vector3(1.04, 1.02, 0.98), Vector3(1.10, 0.88, 0.67), Vector3(1.16, 0.56, 0.46), Vector3(1.00, 0.70, 1.42)]
const DARK: int = 99
const LEVEL_EASE: float = 9.0     # 0.35초쯤에 다 넘어간다
var level_now: int = -1           # 보이고 있는 난이도. -1 이면 메뉴의 벽이다
var _level_on: float = 0.0        # 메뉴의 벽을 덮은 정도
var _level_who: PackedFloat32Array = _only(DARK)

# now 이면 벽이 화면 밖에 있을 때라 곧바로 바꾼다.
func level(k: int, now: bool) -> void:
	level_now = k
	if k >= 0:
		ready_for("level")
		if now or _level_on <= 0.0:
			_level_who = _only(k)
	if now:
		_level_on = 1.0 if k >= 0 else 0.0
	_show_level()

static func _only(k: int) -> PackedFloat32Array:
	var v: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0, 0.0]
	if k != DARK:
		v[k] = 1.0
	return v

func _show_level() -> void:
	for id: String in ["night", "level"]:
		var n: Sprite2D = _node.get(id) as Sprite2D
		if n == null:
			continue
		n.visible = _level_on > 0.0 and n.texture != null
		n.modulate = Color(1.0, 1.0, 1.0, _level_on) if id == "night" else Color(_level_on, _level_on, _level_on)
		if id == "level":
			(n.material as ShaderMaterial).set_shader_parameter("who", Vector4(_level_who[0], _level_who[1], _level_who[2], _level_who[3]))
			(n.material as ShaderMaterial).set_shader_parameter("last", _level_who[4])

func _process(delta: float) -> void:
	if not _wait.is_empty():
		_fill(_wait.pop_front())
	if level_now >= 0 or _level_on > 0.0:
		_level_on = move_toward(_level_on, 1.0 if level_now >= 0 else 0.0, delta / 0.35)
		if level_now >= 0:
			var to: PackedFloat32Array = _only(level_now)
			for k in to.size():
				_level_who[k] = lerpf(_level_who[k], to[k], 1.0 - exp(-delta * LEVEL_EASE))
		_show_level()
	if art._beams.size() == 2 and _node.has("sweep"):
		var m: ShaderMaterial = (_node["sweep"] as Sprite2D).material
		for k in 2:
			var b: Node2D = art._beams[k]
			m.set_shader_parameter(["beam_a", "beam_b"][k], Vector4(b.position.x, b.position.y, b.rotation, 1.0))

func _fill(id: String) -> void:
	var tex: Texture2D = _picture(id)
	if tex == null:
		return
	if id.begins_with("cast"):
		if _node.has("level"):
			((_node["level"] as Sprite2D).material as ShaderMaterial).set_shader_parameter(id, tex)
		return
	var n: Sprite2D = _node[id]
	n.texture = tex
	n.scale = (n.get_meta("size") as Vector2) / tex.get_size()
	n.visible = not id in ["open0", "open1", "night", "level"]

func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	_all = FileAccess.get_file_as_bytes(path)
	if _all.size() < 8 or _all.decode_u32(0) != MAGIC:
		push_warning("[title] 읽지 못했다: " + path)
		return {}
	var n: int = _all.decode_u32(4)
	_from = 8 + n
	var head: Dictionary = JSON.parse_string(_all.slice(8, _from).get_string_from_utf8())
	_files = head["files"]
	return head

func _picture(id: String, mips: bool = false) -> Texture2D:
	var at: Array = _files[id]
	var img := Image.new()
	if img.load_webp_from_buffer(_all.slice(_from + int(at[0]), _from + int(at[0]) + int(at[1]))) != OK:
		push_warning("[title] 풀지 못했다: " + id)
		return null
	if (OS.has_feature("web_android") or OS.has_feature("web_ios")) and not id.begins_with("cast"):      # 폰은 방의 그림처럼 반 크기로 쓴다
		img.shrink_x2()
	if mips:
		img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

# 등을 보이고 선 요원 한 장(발이 원점이고 키가 100 이 되게 줄여 놓았다). 스킬 트리의 화면이 쓴다. 스위치가 꺼졌거나 파일이 없으면 null 이다.
static func back() -> Sprite2D:
	if not TexLook.on():
		return null
	var t := TitleBaked.new(null)
	var head: Dictionary = t._read(FILE)
	var tex: Texture2D = t._picture("back", true) if not head.is_empty() else null
	t.free()
	if tex == null:
		return null
	var e: Dictionary = head["plan"]["pics"]["back"]
	var size := Vector2(float(e["size"][0]), float(e["size"][1]))
	var n := Sprite2D.new()
	n.texture = tex
	n.centered = false
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS      # 반으로 줄여 그린다
	var m := ShaderMaterial.new()
	m.shader = PIC
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("breath", Vector4(1.1, 70.0, 142.0, 1.5))
	n.material = m
	var k: float = 100.0 / TALL
	n.scale = size / tex.get_size() * k
	n.position = -(FOOT - Vector2(float(e["at"][0]), float(e["at"][1]))) * k
	return n

const FOOT: Vector2 = Vector2(1044.0, 594.0)      # 구운 그림에서 요원의 발이 닿은 자리와 키(px)
const TALL: float = 246.0
