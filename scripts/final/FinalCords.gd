class_name FinalCords
extends Node2D

# 셋째 장의 케이블. 팔을 잃은 보스는 케이블을 타고 다닌다.
#   매달린 줄   천장에서 정수리로 내려온다. 보랏빛이 이 줄을 타고 두건으로 흐른다
#   덮칠 길     보스가 요원 쪽으로 케이블을 던져 걸고, 팽팽해지면 그 줄을 타고 미끄러져 온다. 줄이 곧 지나갈 길이라 피할 것의 색(주황)이다
#   건 줄       두 층에 하나씩 팽팽히 걸린 다음 탄다(FinalStrand)

const ROOF: float = -30.0
const FLOW: Dictionary = {"kind": BakedDevice.Kind.FLOW, "start": 0.0, "way": 1.0}

var bare: FinalBare = null
var stage: FinalStage = null
var _at: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])     # 정수리의 자리. 지난 틱과 이번 틱
var _top: float = 640.0                  # 줄이 천장에서 나오는 자리
var _bend: Vector2 = Vector2.ZERO        # 줄 가운데가 뒤처진 만큼
var _bend_v: Vector2 = Vector2.ZERO
var _run: float = 0.0
var _hang: MeshInstance2D = null
var _hang_glow: MeshInstance2D = null
var _hang_flow: ShaderMaterial = null
var _way: MeshInstance2D = null
var _way_glow: MeshInstance2D = null
var _way_flow: ShaderMaterial = null
var _thrown: float = 0.0                 # 던진 줄이 뻗은 정도(0~1)
var _rail: PackedVector2Array = PackedVector2Array()
var _lanes: Array[FinalStrand] = []

static func of(b: FinalBare) -> FinalCords:
	var c := FinalCords.new()
	c.bare = b
	c.stage = b.stage
	return c

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if BakedDevice.here(FinalWire.PAGE):
		_way = BakedDevice.blank(self, 0, "Way")
		_way_glow = BakedDevice.blank(self, 0, "WayGlow")
		_hang = BakedDevice.blank(self, 0, "Hang")
		_hang_glow = BakedDevice.blank(self, 0, "HangGlow")
	for i in 2:
		_lanes.append(FinalStrand.hang(self, 0, 4))
	_at.fill(bare.crown())
	_top = bare.anchor.x

func _physics_process(delta: float) -> void:
	if not is_instance_valid(bare):
		queue_free()
		return
	_at[0] = _at[1]
	_at[1] = bare.crown()
	_run += CutCable.PACE * 1.7 * delta
	var free: bool = bare.act in [FinalBare.Act.DRIFT, FinalBare.Act.SWOOP]
	_top = lerpf(_top, bare.anchor.x if free else bare.global_position.x, 1.0 - exp(-7.0 * delta))
	var pull: Vector2 = (_at[1] - _at[0]) / delta * -0.035      # 움직이는 쪽의 반대로 처진다
	_bend_v += ((pull - _bend) * 130.0 - _bend_v * 9.0) * delta
	_bend += _bend_v * delta
	_thrown = move_toward(_thrown, 1.0, delta / 0.22) if bare.path.size() == 3 else 0.0

static func curve(a: Vector2, mid: Vector2, b: Vector2, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var u: float = float(i) / float(n)
		out.append(a.lerp(mid, u).lerp(mid.lerp(b, u), u))
	return out

# 덮칠 길을 따라 놓은 줄. 길의 끝에서 천장까지 이어져 매여 있다.
func _rail_of() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 33:
		out.append(bare.on_path(float(i) / 32.0))
	var end: Vector2 = bare.path[2]
	var d: Vector2 = (end - bare.path[1]).normalized()
	var up: Vector2 = end + d * ((end.y - ROOF) / maxf(-d.y, 0.35))
	for i in range(1, 7):
		out.append(end.lerp(up, float(i) / 6.0))
	return out

func _process(_delta: float) -> void:
	if not is_instance_valid(bare):
		return
	var crown: Vector2 = _at[0].lerp(_at[1], Engine.get_physics_interpolation_fraction())
	if bare.hood != null:                      # 틱마다 잰 자리는 고개가 빠르게 돌 때 소켓에서 벗어난다. 지금 그려진 자리에 꽂는다
		crown = bare.hood.tip()
	_lay_hang(crown)
	_lay_way()
	var k: Vector2 = bare.string_k()
	for i in _lanes.size():
		_lanes[i].clock = stage.clock()
		if i < bare.lines.size():
			var l: Vector3 = bare.lines[i]
			_lanes[i].lay(Vector2(l.x, l.z), Vector2(l.y, l.z), k)
		else:
			_lanes[i].lay(Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
	if _hang == null:
		queue_redraw()

func _lay_hang(crown: Vector2) -> void:
	if _hang == null:
		return
	var on: bool = bare.act != FinalBare.Act.FALL
	_hang.visible = on
	_hang_glow.visible = on
	if not on:
		return
	var top := Vector2(_top, ROOF)
	var pts: PackedVector2Array = curve(top, (top + crown) * 0.5 + _bend, crown, 16)
	BakedDevice.new().ribbon("cable", pts, 0.0, FinalWire.CORE).into(_hang)
	BakedDevice.new().aura(pts, CutCable.BLOOM, 0.0, 1.0).ribbon("cable", pts, 0.0, FLOW).into(_hang_glow)
	if _hang_flow == null:
		_hang_flow = own(_hang_glow, FinalWork.VIOLET)
	_hang_flow.set_shader_parameter("flow", Vector4(fmod(_run, CutCable.GAP), 0.8, 1.0, 0.0))
	_hang_flow.set_shader_parameter("flow_span", Vector2(-1000000.0, 1000000.0))

# 이 줄에만 흐르는 빛. 줄마다 빛의 자리와 색이 달라서 재질을 따로 갖는다.
static func own(n: MeshInstance2D, col: Color) -> ShaderMaterial:
	var m: ShaderMaterial = n.material.duplicate()
	m.set_shader_parameter("flow_col", CutCable._linear(col, 0.42))
	n.material = m
	return m

func _lay_way() -> void:
	var on: bool = bare.path.size() == 3 and _thrown > 0.0
	if _way == null:
		return
	_way.visible = on
	_way_glow.visible = on
	if not on:
		return
	_rail = _rail_of()
	var all: float = CutCable._length(_rail)
	var ahead: float = 0.0
	if bare.act == FinalBare.Act.SWOOP:        # 지나온 쪽부터 어두워진다
		ahead = CutCable._length(_rail.slice(0, 33)) * clampf(bare.t / bare._span, 0.0, 1.0)
	var out: PackedVector2Array = FinalWire._short(_rail, all * (1.0 - _thrown))
	BakedDevice.new().ribbon("cable", out, 0.0, FinalWire.CORE).into(_way)
	BakedDevice.new().aura(out, CutCable.BLOOM, 0.0, 1.0).ribbon("cable", out, 0.0, FLOW).into(_way_glow)
	if _way_flow == null:
		_way_flow = own(_way_glow, FinalStrand.HOT)
	var hot: bool = bare.fixed()
	_way_flow.set_shader_parameter("flow", Vector4(fmod(_run * 1.4, CutCable.GAP), 1.0, 1.0 if hot else 0.34, 0.0))
	_way_flow.set_shader_parameter("flow_span", Vector2(ahead, all))

func _draw() -> void:
	if _hang != null or not is_instance_valid(bare):
		return
	if bare.act != FinalBare.Act.FALL:
		draw_line(Vector2(_top, ROOF), bare.crown(), Color(FinalWork.VIOLET, 0.8), 2.0)
	if bare.path.size() == 3:
		draw_polyline(_rail_of(), Color(FinalStrand.HOT, 0.95 if bare.fixed() else 0.35), 5.0 if bare.fixed() else 2.0, true)
