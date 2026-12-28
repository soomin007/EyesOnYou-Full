class_name RecordGhost
extends Node2D

# ??? 방의 단말기가 틀어 주는 기록 속의 요원. 그때의 요원과 경비가 빛 한 가지로 비치고, 교신에 맞춰 움직인다.
# 몸은 요원과 경비의 그림을 그대로 쓰고 DecoyHusk 의 셰이더로 물들인다. 부딪히는 몸은 없다. 지나간 일이기 때문이다.

const LOOK: Shader = preload("res://assets/shaders/decoy_husk.gdshader")
const FIRST: Color = Color(0.74, 0.46, 1.0)       # 첫 번째 VEIL 의 기록. 옛 VEIL 의 보랏빛이다
const SECOND: Color = Color(0.94, 0.86, 0.52)
const FILL: float = 0.62
const PACE: float = 215.0
const REACH: float = 190.0           # 들어와서 멈추는 데까지
const DOOR_T: float = 0.32
const DOOR: Vector2 = Vector2(30.0, 168.0)

var tint: Color = FIRST
var first: bool = true
var _people: Array = []              # [딛고 선 몸, 그림]
var _to: float = 0.0                 # 요원이 갈 자리(이 노드 기준)
var _away: bool = false
var _seen: float = 0.0
var _gone: bool = false
var _door: float = -1.0              # 문이 내려온 정도. 0 보다 작으면 문이 없다
var _t: float = 0.0
var _copy: BackBufferCopy = null

static func raise(host: Node2D, at: Vector2, is_first: bool) -> RecordGhost:
	var g := RecordGhost.new()
	g.name = "RecordGhost"
	g.first = is_first
	g.tint = FIRST if is_first else SECOND
	g.position = at
	g.z_index = -1
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	host.add_child(g)
	return g

func _ready() -> void:
	_copy = BackBufferCopy.new()
	_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(_copy)
	var body := SkillScene.Body.new()
	add_child(body)
	var rig := CharacterArt.build_player(body) as AgentRig
	# 총구 앞이 막혔는지 방에 물어보지 않는다. 기록 속의 요원은 이 방에 서 있지 않다.
	rig._feel = PhysicsRayQueryParameters2D.new()
	rig._feel.collision_mask = 0
	_people.append([body, rig])

func act(what: String) -> void:
	match what:
		"run":
			_to = REACH
		"door":
			_to = minf(_to, REACH)
			_door = 0.0
			SfxPlayer.play_at("shutter", global_position + Vector2(REACH, -60.0), -8.0)
		"turn":
			_face(0, -1.0)
		"sit":
			create_tween().tween_property(_people[0][0], "_hide_k", 1.0, 0.7).set_trans(Tween.TRANS_SINE)
		"foes":
			for k in 3:
				var foe := EnemyIcon.Stand.new()
				foe.position.x = REACH + 210.0 + 62.0 * float(k)
				add_child(foe)
				_people.append([foe, CharacterArt.build_patrol(foe)])
				_face(_people.size() - 1, -1.0)
		"flee":
			_face(0, -1.0)
			_to = -520.0
			_away = true

func leave() -> void:
	_gone = true

func _face(k: int, way: float) -> void:
	var rig: Node2D = _people[k][1]
	rig.scale.x = absf(rig.scale.x) * way

func _process(delta: float) -> void:
	_t += delta
	_seen = move_toward(_seen, 0.0 if _gone else 1.0, delta / 0.6)
	if _gone and _seen <= 0.0:
		queue_free()
		return
	var body: Node2D = _people[0][0]
	var left: float = _to - body.position.x
	var pace: float = PACE * (1.15 if _away else 1.0)
	var v: float = signf(left) * pace if absf(left) > pace * delta else 0.0
	body.set("velocity", Vector2(v, 0.0))
	body.position.x += v * delta
	if _door >= 0.0:
		_door = minf(1.0, _door + delta / DOOR_T)
	# 오래된 기록이라 빛이 가끔 옅어진다. 1초에 한 번이 되지 않는다.
	var dim: float = 0.86 + 0.14 * smoothstep(0.02, 0.10, fposmod(_t * 0.31, 1.0))
	for k in _people.size():
		_dye(_people[k][1] as ActorRig, _seen * dim * (1.0 if k > 0 or not _away else clampf(1.0 + (body.position.x + 160.0) / 260.0, 0.0, 1.0)))
	queue_redraw()

func _dye(rig: ActorRig, seen: float) -> void:
	if rig == null or rig.mat == null:
		return
	if rig.baked == "":
		rig.modulate = Color(tint.r, tint.g, tint.b, seen * 0.7)
		return
	if rig.mat.shader != LOOK:
		rig.mat.shader = LOOK
		rig.mat.set_shader_parameter("fill", FILL)
		rig.mat.set_shader_parameter("dash", 0.0)
	rig.mat.set_shader_parameter("veil", Vector4(tint.r, tint.g, tint.b, 0.8 * seen))
	rig.mat.set_shader_parameter("fade", seen)

# 단말기에서 뻗은 빛과, 내려오는 문. 둘 다 테두리 없이 옅은 빛으로 그린다.
func _draw() -> void:
	var body: Node2D = _people[0][0]
	var glow: Color = Color(tint.r, tint.g, tint.b, 0.16 * _seen)
	var none: Color = Color(tint.r, tint.g, tint.b, 0.0)
	var lamp := Vector2(-90.0, -86.0)
	var x: float = clampf(body.position.x, -60.0, REACH + 10.0)
	if absf(x - lamp.x) > 40.0:
		draw_polygon(PackedVector2Array([lamp, Vector2(x, -64.0), Vector2(x, 0.0)]), PackedColorArray([glow, none.lerp(glow, 0.35), none]))
	if _door < 0.0:
		return
	var foot: float = lerpf(-DOOR.y, 0.0, _door * _door)
	var at: float = REACH + 40.0
	var top: float = foot - DOOR.y
	draw_rect(Rect2(at, top, DOOR.x, DOOR.y), Color(tint.r, tint.g, tint.b, 0.26 * _seen))
	for k in 7:
		draw_line(Vector2(at, top + 12.0 + 24.0 * float(k)), Vector2(at + DOOR.x, top + 12.0 + 24.0 * float(k)), Color(tint.r, tint.g, tint.b, 0.42 * _seen), 2.0)
	for side in [at, at + DOOR.x]:
		draw_line(Vector2(side, top), Vector2(side, foot), Color(tint.r, tint.g, tint.b, 0.62 * _seen), 2.0)
