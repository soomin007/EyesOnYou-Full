class_name StageOutage
extends StageModule
# 통신 두절 구역(route_blackout). 환한 방에 들어서면 VEIL 의 말이 끊기고 불이 모두 꺼진다. 요원은 표시도 목소리도 없이
# 보랏빛만 보고 배전함을 찾아간다. 배전함을 하나 풀 때마다 그 구역의 불이 켜지고 VEIL 이 한 가지씩 돌아온다.
# 처음에는 목소리, 다음에는 적을 짚어 주는 표시, 마지막에는 나머지 모두이다. 곁에 있던 것을 빼앗았다가 되찾게 해서
# VEIL 이 무엇을 해 주고 있었는지 알게 하는 방이다.
# 손을 대든 쏘아 부수든 불과 VEIL 은 돌아온다. 손을 대면 그 함에 매인 장치(바닥의 전기, 포탑)까지 VEIL 의 것이 된다. 다른 방과 같은 규칙이다.
# 처음에는 부수면 VEIL 이 돌아오지 않게 했는데, 앞의 경비를 쏘는 총알에 배전함이 저절로 부서져서 이유를 알 수 없는 벌이 되었다.
# 앞의 두 배전함은 지나쳐도 되지만 나가는 문은 전기로 움직이므로 마지막 것은 켜야 한다(StageMidGate 의 "power").
#
# 불은 갑자기 나가지 않는다. 등이 두 번 깜빡이고 VEIL 의 얼굴에 잡음이 낀 다음에 나간다. 들어서자마자 꺼져서 당황스럽다는 말을 들었다(2026-12-29 지적).
#
# 전에는 38초 안에 어둠 속의 가시를 건너 나가는 도전 방이었다. 적을 쓸어 담고 장치를 이어받는 지금의 게임과 맞지 않았다(2026-12-28 지적).

const ROOM: String = "route_blackout"
const EDGE: float = 640.0                # 요원이 여기를 지나면 불이 나간다
const HEARD: float = 2.6                 # 달려가는 사람도 VEIL 의 말을 이만큼은 읽는다
const LATE: float = 5.6                  # 머뭇거려도 이때는 나간다
const SHAKY: Array = [[240.0, 1.9, 1, 0.0], [430.0, 3.8, 3, 0.55]]      # 그 전에 등이 깜빡이는 때. 요원의 자리, 머뭇거려도 이때(초), 몇 묶음, 얼굴에 끼는 잡음
const DROOP: float = 0.16                # 깜빡일 때 남는 밝기
const FALL: float = 0.09                 # 등 하나가 꺼지는 시간
const RISE: float = 0.16
const STEP: float = 0.26                 # 등이 차례로 켜지는 사이
const DIM: float = 300.0                 # 꺼진 구역의 경비가 요원을 알아보는 거리. 요원에게 경비가 보이는 거리와 같다. 보이지 않는 적이 먼저 쏘지 않는다
const BLIND: float = 1.6                 # 불이 켜지면 어둠에 익은 경비가 눈을 가리는 시간
const LOST: Array[float] = [1.0, 0.42]      # 앞이 보이지 않는 동안 VEIL 의 얼굴에 낀 잡음. 목소리가 돌아오기 전과 뒤다

# 되찾은 것마다 한마디
const BACK: Array = [
	["요원? 아, 다행이다. 이제 들리시죠? 그런데 저는 아직 앞이 안 보여요.", 3.6],
	["보여요! 경비 위치 다시 표시합니다.", 3.0],
	["연결이 완전히 돌아왔습니다. 저는 기다리기만 했네요. 포탑은 이제 제가 씁니다.", 3.6],
]
const NO_GUN: Array = ["연결이 완전히 돌아왔습니다. 저는 기다리기만 했네요.", 3.0]      # 마지막에 포탑을 이어받지 않았을 때

var out: bool = false                    # 불이 나갔다. 이 방이 아니면 늘 거짓이다
var found: int = 0                       # VEIL 이 되찾은 수. 1 목소리, 2 적을 짚는 표시, 3 모두
var bulbs: PackedFloat32Array = PackedFloat32Array()      # 묶음마다 지금의 밝기(0~1)
var _lamps: Array = []                   # 등 묶음의 가운데(방 자료의 "outage")
var _tubes: Array = []                   # 묶음마다 등이 달린 자리들
var _shaken: int = 0                     # 깜빡인 횟수
var _hiss: float = 0.0                   # 깜빡이는 동안 VEIL 의 얼굴에 잡음이 끼어 있을 시간
var _lamp_y: float = 0.0
var _want: PackedFloat32Array = PackedFloat32Array()
var _late: PackedFloat32Array = PackedFloat32Array()
var _here: bool = false
var _t: float = 0.0
var _k: float = 0.0                      # 어둠이 덮인 정도
var _layer: CanvasLayer = null
var _mat: ShaderMaterial = null
var _drawn: BakedRoom = null             # 등의 밝기를 받은 방의 그림. 웹에서는 그림이 늦게 온다

func open_room() -> void:
	var plan: Dictionary = host._map_data.get("outage", {})
	_here = not plan.is_empty()
	if not _here:
		return
	_lamps = plan["lamps"]
	_tubes = plan["tubes"]
	_lamp_y = plan["y"]
	for i in _lamps.size():
		bulbs.append(1.0)
		_want.append(1.0)
		_late.append(0.0)

# VEIL 의 말이 요원에게 닿지 않는다. 그동안에는 자막이 뜨지 않는다(StageSubtitles).
func cut_off() -> bool:
	return out and found == 0 and not host.goal_reached

# VEIL 의 눈이 되어 주던 것이 아직 돌아오지 않았다. 적을 짚는 표시와 배전함의 꺾쇠가 없다.
func unseen() -> bool:
	return out and found < 2

func tick(delta: float) -> void:
	if not _here:
		return
	_t += delta
	if not out and is_instance_valid(host.player):
		var x: float = (host.player as Node2D).global_position.x
		if _shaken < SHAKY.size() and (x >= float(SHAKY[_shaken][0]) or _t >= float(SHAKY[_shaken][1])):
			_shake(SHAKY[_shaken])
		if _t >= LATE or (_t >= HEARD and x >= EDGE):
			cut()
	_burn(delta)
	if _hiss > 0.0 and not out:
		_hiss -= delta
		VeilFace.lose(float(SHAKY[_shaken - 1][3]) if _hiss > 0.0 else 0.0)
	if _layer != null and _want.count(0.0) == 0 and bulbs == _want:      # 다 밝아졌다. 화면을 덮던 것을 걷는다
		_layer.queue_free()
		_layer = null
		_mat = null
	if unseen():
		VeilFace.lose(0.0 if host.goal_reached else LOST[found])
	if _mat != null:
		_k = move_toward(_k, 1.0, delta / 0.30)
		_aim()

# 등이 한 번 어두워졌다가 돌아온다. 앞쪽 묶음부터 차례로 옮겨 간다.
func _shake(how: Array) -> void:
	_shaken += 1
	_hiss = 0.0 if float(how[3]) == 0.0 else 0.45
	SfxPlayer.play("light_clunk", -4.0, 0.72 if _shaken == 1 else 0.60)
	for i in int(how[2]):
		_want[i] = DROOP
		_late[i] = 0.07 * float(i)
	await rest(0.16 if _shaken == 1 else 0.24)
	if out or not host.is_inside_tree():
		return
	for i in int(how[2]):
		_want[i] = 1.0
		_late[i] = 0.07 * float(i)

# 불이 나간다. 하던 말도 그 자리에서 끊긴다.
func cut() -> void:
	out = true
	for i in _lamps.size():
		_want[i] = 0.0
		_late[i] = 0.05 * float(i)
	for e: Enemy in _guards():
		e.set_meta("bright_sight", e.behavior.sight)
		e.behavior.sight = minf(e.behavior.sight, DIM)
	SfxPlayer.play("blackout_fade_in")
	host.subtitles.hush()
	_sight(false)
	_layer = CanvasLayer.new()
	_layer.name = "OutageDark"
	_layer.layer = 17
	host.add_child(_layer)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://assets/shaders/blackout.gdshader") as Shader
	var dark := ColorRect.new()
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.material = _mat
	_layer.add_child(dark)
	_aim()

# 배전함 하나가 풀렸다(CutRelight). which 는 그 함이 맡은 등의 번호들이고, gun 은 그 함에 매인 포탑이 VEIL 의 것이 되었다는 뜻이다.
func relight(which: Array, gun: bool) -> void:
	for n in which.size():
		_want[int(which[n])] = 1.0
		_late[int(which[n])] = STEP * float(n)
	found = mini(found + 1, 3)
	if found == 2:
		_sight(true)
	var line: Array = NO_GUN if found == 3 and not gun else BACK[found - 1]
	host.subtitles.tell(str(line[0]), float(line[1]), null, {"first": true, "wait": 4.0, "blind": true})

func _burn(delta: float) -> void:
	var turned: bool = false
	for i in bulbs.size():
		if bulbs[i] == _want[i]:
			continue
		if _late[i] > 0.0:
			_late[i] -= delta
			continue
		if _want[i] > 0.0 and bulbs[i] == 0.0:
			_strike(i)
		bulbs[i] = move_toward(bulbs[i], _want[i], delta / (RISE if _want[i] > bulbs[i] else FALL))
		turned = true
	if BakedRoom.live != null and (turned or _drawn != BakedRoom.live):
		_drawn = BakedRoom.live
		_drawn.bulbs(bulbs)

# 등 한 묶음이 켜진다. 그 밑에 있던 경비는 갑자기 밝아져서 눈을 가린다.
func _strike(i: int) -> void:
	SfxPlayer.play_at("light_clunk", Vector2(_lamps[i], _lamp_y + 120.0), 0.0, 1.0 + 0.06 * float(i % 2))
	for x: float in _tubes[i]:
		FxLight.flash(Vector2(x, _lamp_y), Color(0.86, 1.0, 0.94), 2.0, 380.0, 0.35, 60.0, 5.0)
	var lo: float = -INF if i == 0 else (float(_lamps[i - 1]) + float(_lamps[i])) * 0.5
	var hi: float = INF if i == _lamps.size() - 1 else (float(_lamps[i]) + float(_lamps[i + 1])) * 0.5
	for e: Enemy in _guards():
		if e.global_position.x > lo and e.global_position.x <= hi:
			e.behavior.sight = float(e.get_meta("bright_sight", e.behavior.sight))
			if not e.behavior.flies:
				e.dazzle(BLIND, _nearest(i, e.global_position.x))

# 묶음 i 의 등 가운데 x 에 가장 가까운 것의 자리
func _nearest(i: int, x: float) -> float:
	var at: float = _tubes[i][0]
	for q: float in _tubes[i]:
		if absf(q - x) < absf(at - x):
			at = q
	return at

func _guards() -> Array:
	return host.get_tree().get_nodes_in_group("enemy").filter(func(n: Node) -> bool: return n is Enemy and not (n as Enemy).spent())

# VEIL 이 적을 짚어 주는 화면을 거두거나 돌려준다.
func _sight(on: bool) -> void:
	var sight: VeilSight = host.veil_beats._veil_sight
	if sight != null and is_instance_valid(sight):
		sight.link(on)

# 어둠이 걷히는 자리를 요원과 켜진 등에 맞춘다.
func _aim() -> void:
	if _mat == null or not is_instance_valid(host.player):
		return
	var view: Vector2 = host.get_viewport().get_visible_rect().size
	var cam: Transform2D = host.get_viewport().get_canvas_transform()
	var edges := PackedFloat32Array()
	for i in _lamps.size() - 1:
		edges.append((cam * Vector2((float(_lamps[i]) + float(_lamps[i + 1])) * 0.5, 0.0)).x / view.x)
	var glow := PackedVector3Array()
	for b: Node2D in host.hall.get("boxes"):
		var at: Vector2 = (cam * b.global_position) / view
		glow.append(Vector3(at.x, at.y, 0.0 if b.get("done") else 1.0))
	_mat.set_shader_parameter("box", glow)
	_mat.set_shader_parameter("eye", (cam * ((host.player as Node2D).global_position + Vector2(0.0, -26.0))) / view)
	_mat.set_shader_parameter("aspect", view.x / view.y)
	_mat.set_shader_parameter("edge", edges)
	_mat.set_shader_parameter("lit", bulbs)
	_mat.set_shader_parameter("k", _k)
