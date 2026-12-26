class_name NightScreen
extends NightLamp

# 벽을 덮은 감시 화면 한 벌. 어두운 방의 등과 같은 규칙으로 산다. 그 앞에 서면 드러나고, 한 발 맞으면 꺼진다.
# 그림은 방과 함께 구워져 있으므로 여기서는 어디가 켜져 있는지만 방의 셰이더에 알린다(night_panels.gdshaderinc).
# 맞으면 그 자리에서 가까운 화면부터 하나씩 꺼져 어두운 유리로 남는다. 화면 하나하나의 자리는 방 그림이 안다(BakedRoom.screens).
# 맵 자료의 "lamps" 에 "screen": true 를 적으면 등 대신 이것이 걸린다. "pos" 는 화면의 한가운데, "reach" 는 화면의 반너비,
# "top" 은 윗변이다. "aim" 은 총을 겨누는 자리이고, 적지 않으면 "pos" 다. 가운데가 발판에 가려 겨눌 수 없는 화면에만 적는다.

const DYING: float = 0.34            # 맞은 자리에서부터 맞은편 끝까지 다 꺼지는 시간
const BLINK: float = 0.28            # 그 가운데 화면 하나가 꺼지는 데 걸리는 몫

static var _hung: Array[NightScreen] = []

var top: float = 142.0
var mid: float = 0.0                 # 화면의 한가운데
var _shine: float = 1.0              # 눈에 보이는 밝기(0~1). glow 는 등의 것이라 늘 0 으로 둔다(StageNight._tell_shader)

static func hang_wide(host: Node, d: Dictionary) -> NightScreen:
	var s := NightScreen.new()
	s.name = "NightScreen"
	s.cue = "screen_break"
	s.reach = float(d["reach"])
	s.foot = float(d.get("foot", 600.0))
	s.top = float(d.get("top", 142.0))
	s.mid = (d["pos"] as Vector2).x
	s.position = d.get("aim", d["pos"])
	host.add_child(s)
	s.reset_physics_interpolation()
	_tell()                          # 방이 열린 첫 장면부터 켜져 있게 한다. _process 는 그 장면이 그려진 다음에야 돈다
	return s

func _ready() -> void:
	super()
	glow = 0.0
	_shaft.queue_free()
	_shaft = null
	_hung.append(self)

func _exit_tree() -> void:
	_hung.erase(self)

func _process(delta: float) -> void:
	_shine = move_toward(_shine, 1.0 if lit else 0.0, delta / DYING)
	if _hung[0] == self:
		_tell()

# 빛은 화면의 너비 그대로 앞으로 나온다. 바닥에 놓인 빛의 끝이 곧 드러나고 숨는 경계다.
func light_at(at: Vector2) -> float:
	if not lit or at.y < top or at.y > foot + 6.0:
		return 0.0
	return smoothstep(6.0, -6.0, absf(at.x - mid) - reach)

func half_at(_y: float) -> float:
	return reach

func mend(whole: bool) -> void:
	lit = whole
	_shine = 1.0 if whole else 0.0
	collision_layer = 4 if whole else 0

func _draw() -> void:
	pass

# 화면 하나가 아직 켜져 있는 정도(0~1). 맞은 자리에서 멀수록 늦게 꺼진다.
func _left(glass: Vector2) -> float:
	var late: float = clampf(glass.distance_to(position) / (reach * 2.0 + 60.0), 0.0, 1.0) * (1.0 - BLINK)
	return 1.0 - clampf((1.0 - _shine - late) / BLINK, 0.0, 1.0)

# 방의 셰이더에 켜진 화면을 모두 알린다. 맨 앞의 한 벌이 대표로 한다.
static func _tell() -> void:
	if BakedRoom.live == null:
		return
	var at := PackedVector4Array()
	for s in _hung:
		if s._shine > 0.0 and at.size() < 6:
			at.append(Vector4(s.mid - s.reach, s.mid + s.reach, s.top, s.foot))
	var glass := PackedVector4Array()
	var on := PackedFloat32Array()
	for e in BakedRoom.live.screens():      # 어느 벌에도 들지 않는 화면은 이 방에 불이 없는 동안 늘 꺼져 있다
		var box := Vector4(float(e[0]), float(e[1]), float(e[2]), float(e[3]))
		var c := Vector2((box.x + box.z) * 0.5, (box.y + box.w) * 0.5)
		var left: float = 0.0
		for s in _hung:
			if absf(c.x - s.mid) < s.reach:
				left = maxf(left, s._left(c))
		glass.append(box)
		on.append(left)
	for m: ShaderMaterial in BakedRoom.live._skins.values():
		m.set_shader_parameter("panel_n", at.size())
		if not at.is_empty():
			m.set_shader_parameter("panel_at", at)
		m.set_shader_parameter("glass_n", glass.size())
		if not glass.is_empty():
			m.set_shader_parameter("glass_at", glass)
			m.set_shader_parameter("glass_on", on)
