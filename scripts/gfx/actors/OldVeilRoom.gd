class_name OldVeilRoom
extends Node2D

# 최종 보스의 방에 매달린 것들. 자리마다 버려져 꺼진 두건이 하나씩 걸려 있고, 장이 바뀔 때마다 천장에서 찢긴 천이 더 내려온다.
# 최종 보스는 이 두건들을 옮겨 다닌다. 한 두건의 눈이 꺼지고 다른 두건의 눈이 켜지므로, 자리를 옮기는 것이 순간 이동이 아니라 다른 몸을 입는 것으로 읽힌다.
# 켜진 것만 진짜이고 속이는 것은 없다. 꺼진 것은 배경보다 조금 또렷한 정도로만 두고, 발판과 적의 뒤에 둔다.
# 보스보다 오래 산다. 보스가 쓰러진 뒤에도 마지막 두건이 꺼진 채 그 자리에 남는다.

const LAYER: int = -4
const DEAD: float = 0.17                  # 꺼진 두건의 밝기

# 천장에서 내려오는 천. [몇째 장에, 가로 자리, 가닥 수, 가장 짧은 길이, 가장 긴 길이]. 뭉텅이로 모으고 간격을 고르게 두지 않는다
const RAGGED: Array[Array] = [
	[1, 236.0, 4, 420.0, 660.0], [1, 912.0, 3, 380.0, 610.0], [1, 1512.0, 4, 440.0, 690.0], [1, 2148.0, 4, 400.0, 630.0],
	[2, 588.0, 5, 600.0, 860.0], [2, 1030.0, 3, 520.0, 700.0], [2, 1404.0, 4, 620.0, 880.0], [2, 1826.0, 4, 560.0, 830.0],
	[3, 176.0, 4, 820.0, 1090.0], [3, 792.0, 5, 720.0, 1010.0], [3, 1590.0, 5, 780.0, 1060.0], [3, 2062.0, 4, 700.0, 960.0], [3, 2256.0, 3, 860.0, 1120.0],
]

var host: Node2D = null                   # 최종 보스. 사라지면 두건이 모두 꺼진 채 남는다
var clock: float = 0.0
var seats: Array = []                     # 두건이 걸린 자리(월드)
var rolls: PackedFloat32Array = PackedFloat32Array()
var _level: PackedFloat32Array = PackedFloat32Array()      # 꺼진 두건이 남아 있는 정도. 보스가 입고 있는 것은 0
var _plan: Dictionary = {}
var _key: String = ""
var _husks: MultiMeshInstance2D = null
var _drop: MeshInstance2D = null
var _hm: ShaderMaterial = null
var _dm: ShaderMaterial = null
var _down: float = 0.0                    # 천장의 천이 내려온 만큼(장의 수)
var _chapter: int = 1

static func make(tex: Texture2D, plan: Dictionary, key: String, anchors: Array, boss: Node2D) -> OldVeilRoom:
	var o := OldVeilRoom.new()
	o.name = "OldVeilRoom"
	o.host = boss
	o.seats = anchors
	o._plan = plan
	o._key = key
	o.z_index = LAYER
	o.z_as_relative = false
	o._dm = OldVeil._skin(OldVeil.RAG, tex)
	o._drop = MeshInstance2D.new()
	o._drop.mesh = o._weave()
	o._drop.material = o._dm
	o.add_child(o._drop)
	o._hm = OldVeil._skin(OldVeil.RAG, tex)
	o._husks = MultiMeshInstance2D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_custom_data = true
	mm.mesh = OldVeil.rags(plan, key, 0, 2)
	mm.instance_count = anchors.size()
	for i in anchors.size():
		var at: Vector2 = anchors[i]
		mm.set_instance_transform_2d(i, Transform2D(0.0, at + Vector2(0.0, OldVeilRig.LIFT)))
		o.rolls.append((OldVeil._own(i + 7) - 0.5) * 0.30)
		o._level.append(1.0)
		mm.set_instance_custom_data(i, Color(1.0, o.rolls[i], 0.0, 0.0))
	o._husks.multimesh = mm
	o._husks.material = o._hm
	o.add_child(o._husks)
	for n in [o._drop, o._husks]:
		RenderingServer.canvas_item_set_custom_rect((n as Node2D).get_canvas_item(), true, Rect2(-600.0, -200.0, 4000.0, 2400.0))
	return o

func behind(decks: PackedVector4Array, ground: float, roof: float) -> void:
	for m in [_hm, _dm]:
		var s: ShaderMaterial = m
		s.set_shader_parameter("decks", decks)
		s.set_shader_parameter("deck_n", decks.size())
		s.set_shader_parameter("ground", ground)
		s.set_shader_parameter("roof", roof)

# 장이 바뀌면 천장에서 천이 더 내려오고, 걸려 있던 두건도 한 벌 더 해진다
func turn_page(chapter: int) -> void:
	if chapter == _chapter:
		return
	_chapter = chapter
	_husks.multimesh.mesh = OldVeil.rags(_plan, _key, chapter - 1, 2)

func roll_at(at: Vector2) -> float:
	for i in seats.size():
		if (seats[i] as Vector2).distance_to(at) < 30.0:
			return rolls[i]
	return 0.0

func _process(delta: float) -> void:
	clock += delta
	_down = move_toward(_down, float(_chapter), delta / 1.8)
	var live: bool = host != null and is_instance_valid(host)
	for i in seats.size():
		var want: float = 1.0
		if live:
			want = smoothstep(8.0, 44.0, host.global_position.distance_to(seats[i] as Vector2))
		var now: float = want if want < _level[i] else move_toward(_level[i], want, delta / 0.30)
		if now != _level[i]:
			_level[i] = now
			_husks.multimesh.set_instance_custom_data(i, Color(now, rolls[i], 0.0, 0.0))
	_hm.set_shader_parameter("lit", Vector4(DEAD, 0.0, 0.0, 1.0))
	_hm.set_shader_parameter("show", Vector4(1.0, 1.0, clock, 0.0))
	_dm.set_shader_parameter("lit", Vector4(1.0, 0.0, 0.0, 1.0))
	_dm.set_shader_parameter("show", Vector4(_down, 0.0, clock, 0.0))

func _weave() -> ArrayMesh:
	var w := OldVeil.Weaver.new(_plan)
	var n: int = 0
	for v in RAGGED:
		var e: Array = v
		var x: float = e[1]
		for j in int(e[2]):
			n += 1
			var a: float = OldVeil._own(n * 3)
			var b: float = OldVeil._own(n * 3 + 1)
			var c: float = OldVeil._own(n * 3 + 2)
			var long: float = lerpf(float(e[3]), float(e[4]), b)
			var piece: int = [0, 1, 2, 3, 5, 2, 1, 3][(n * 5 + int(a * 3.0)) % 8]
			var bead: float = 0.75 if piece == 5 else 0.0
			if c > 0.5:
				piece = -piece - 1
			x += 16.0 + 34.0 * a
			w.band(piece, Vector2(x, 0.0), long, (c - 0.5) * 0.10, 1.0 + 0.9 * b, lerpf(0.07, 0.15, a), c, 0, bead, int(e[0]), 16)
	return w.done()
