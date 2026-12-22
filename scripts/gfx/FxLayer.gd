class_name FxLayer
extends Node2D

# 스테이지 하나에 하나씩 붙는 이펙트 층. Fx의 함수들이 알아서 만들고 찾으므로 직접 만들 일은 없다.
#
# 이펙트 종류마다 MultiMesh 하나를 두고 자리(인스턴스)를 돌려쓴다. 폭발이 하나든 열이든 그리기 호출은 한 번이고,
# 여기서 매 프레임 하는 일은 살아 있는 이펙트의 나이를 넘기는 것뿐이다. 조각의 움직임은 셰이더가 계산한다.
# 변환 행렬은 변환이 아니라 그릇이다: x축 = (나이, 크기), y축 = (방향, 씨앗), 원점 = 자리.
#
# 시간은 _process의 delta로 흐른다. 일시정지에 멈추고 슬로모와 처치 멈춤에 맞춰 느려진다.
# 난수는 자기 것만 쓴다. 전역 난수를 건드리면 봇 궤적 비교가 깨진다.

const CAP: int = 40           # 종류마다 동시에 살아 있을 수 있는 수. 넘치면 가장 오래된 것을 거둔다
const NO_GROUND: float = 9999.0
const Z_BACK: int = 1         # 적(0)과 바닥(0) 위, 요원(2) 뒤
const Z_FRONT: int = 4
const EVERYWHERE: Rect2 = Rect2(-1.0e6, -1.0e6, 2.0e6, 2.0e6)

static var _meshes: Dictionary = {}

class _Channel extends RefCounted:
	var mm: MultiMesh
	var node: MultiMeshInstance2D
	var life: float = 0.5
	var n: int = 0
	var age := PackedFloat32Array()
	var scl := PackedFloat32Array()
	var ang := PackedFloat32Array()
	var sid := PackedFloat32Array()
	var pos := PackedVector2Array()
	var col := PackedColorArray()
	var ext := PackedColorArray()
	var host: Array = []         # 따라다닐 노드(없으면 null). pos는 그 노드 기준 자리가 된다

	func write(i: int, origin: Vector2) -> void:
		var at: Vector2 = pos[i] - origin
		var h: Variant = host[i]
		if h != null and is_instance_valid(h):
			at += (h as Node2D).global_position
		mm.set_instance_transform_2d(i, Transform2D(Vector2(age[i], scl[i]), Vector2(ang[i], sid[i]), at))

	func write_look(i: int) -> void:
		mm.set_instance_color(i, col[i])
		mm.set_instance_custom_data(i, ext[i])

	func drop(i: int) -> void:
		var last: int = n - 1
		if i != last:
			age[i] = age[last]
			scl[i] = scl[last]
			ang[i] = ang[last]
			sid[i] = sid[last]
			pos[i] = pos[last]
			col[i] = col[last]
			ext[i] = ext[last]
			host[i] = host[last]
			write_look(i)
		host[last] = null
		n = last

var _ch: Dictionary = {}
var _live: Array = []            # 지금 살아 있는 이펙트가 있는 채널
var _rng := RandomNumberGenerator.new()
var _warm: int = 3

func _init() -> void:
	name = "FxLayer"
	_rng.seed = 20261222

func _ready() -> void:
	# 행렬에 나이가 실려 있어서 보간하면 그림이 뭉개진다.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	material = Fx.material()
	# 첫 폭발에서 셰이더를 만드느라 멈칫하지 않도록, 두 가지 그리기 방식을 보이지 않게 한 번씩 미리 돌린다.
	var c: _Channel = _channel(FxRecipes.R.SPARKS)
	c.mm.set_instance_transform_2d(0, Transform2D(Vector2(-1.0, 1.0), Vector2.ZERO, Vector2.ZERO))
	c.mm.set_instance_color(0, Color(0.0, 0.0, 0.0, 0.0))
	c.mm.set_instance_custom_data(0, Color(NO_GROUND, 0.0, 0.0, 1.0))
	c.mm.visible_instance_count = 1
	c.node.visible = true
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, EVERYWHERE)

func _draw() -> void:
	if _warm > 0:
		Fx.shape(self, FxRecipes.K_GLOW, Vector2.ZERO, Vector2.ONE, Color(0.0, 0.0, 0.0, 0.0))

func _channel(id: int) -> _Channel:
	if _ch.has(id):
		return _ch[id]
	if not _meshes.has(id):
		_meshes[id] = FxRecipes.build(id)
	var c := _Channel.new()
	c.life = float(FxRecipes.LIFE[id])
	c.mm = MultiMesh.new()
	c.mm.transform_format = MultiMesh.TRANSFORM_2D
	c.mm.use_colors = true
	c.mm.use_custom_data = true
	c.mm.mesh = _meshes[id]
	c.mm.instance_count = CAP
	c.mm.visible_instance_count = 0
	c.age.resize(CAP)
	c.scl.resize(CAP)
	c.ang.resize(CAP)
	c.sid.resize(CAP)
	c.pos.resize(CAP)
	c.col.resize(CAP)
	c.ext.resize(CAP)
	c.host.resize(CAP)
	c.node = MultiMeshInstance2D.new()
	c.node.multimesh = c.mm
	c.node.use_parent_material = true
	c.node.z_index = Z_BACK if id <= FxRecipes.BACK_LAST else Z_FRONT
	c.node.visible = false
	add_child(c.node)
	# 층이 같으면 종류 번호 순서로 그린다(연기 위에 불, 불 위에 불티).
	var at: int = 0
	for k in _ch:
		if int(k) < id:
			at += 1
	move_child(c.node, at)
	RenderingServer.canvas_item_set_custom_rect(c.node.get_canvas_item(), true, EVERYWHERE)
	_ch[id] = c
	return c

# 이펙트 하나를 띄운다. ground는 바닥까지의 거리(px)로, 파편이 튀고 연기가 퍼질 자리를 정한다.
# delay를 주면 그만큼 뒤에 시작한다(나이가 음수인 동안 셰이더가 숨긴다).
func spawn(id: int, at: Vector2, scl: float = 1.0, ang: float = 0.0, col: Color = Color.WHITE,
		ground: float = NO_GROUND, follow: Node2D = null, delay: float = 0.0) -> void:
	var c: _Channel = _channel(id)
	var i: int = c.n
	if i >= CAP:
		i = 0
		for k in CAP:
			if c.age[k] > c.age[i]:
				i = k
	else:
		c.n += 1
	c.age[i] = -delay
	c.scl[i] = maxf(0.001, scl)
	c.ang[i] = ang
	c.sid[i] = _rng.randf_range(1.0, 40.0)
	c.pos[i] = at
	c.col[i] = col
	c.ext[i] = Color(ground, 1.0 if GameState.screen_fx_enabled else 0.28, 0.0, 1.0)
	c.host[i] = follow
	c.write(i, global_position)
	c.write_look(i)
	c.mm.visible_instance_count = c.n
	c.node.visible = true
	if not _live.has(c):
		_live.append(c)

func active_count() -> int:
	var s: int = 0
	for c in _live:
		s += (c as _Channel).n
	return s

func rng() -> RandomNumberGenerator:
	return _rng

func _process(delta: float) -> void:
	if _warm > 0:
		_warm -= 1
		if _warm == 0:
			queue_redraw()
			var w: _Channel = _ch[FxRecipes.R.SPARKS]
			if w.n == 0:
				w.mm.visible_instance_count = 0
				w.node.visible = false
	var origin: Vector2 = global_position
	var li: int = _live.size() - 1
	while li >= 0:
		var c: _Channel = _live[li]
		var i: int = c.n - 1
		while i >= 0:
			c.age[i] += delta
			if c.age[i] >= c.life:
				c.drop(i)
			i -= 1
		for k in c.n:
			c.write(k, origin)
		c.mm.visible_instance_count = c.n
		if c.n == 0:
			c.node.visible = false
			_live.remove_at(li)
		li -= 1
