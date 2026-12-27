class_name StageDark
extends StageModule

# 방의 불이 꺼지는 장면. 맵 자료에 "lights": "lever" 가 있으면 관문의 레버를 당기는 순간 전기가 끊긴다.
#
#   0.0초   등과 방전이 함께 죽는다. 싸우던 적은 요원을 놓친다. 음악이 물러난다
#   0.9초   VEIL 이 요원의 자리에서부터 방을 훑어 나가며 바닥과 발판의 끝, 적의 윤곽을 긋는다
#   1.7초   VEIL 이 말한다
#
# 불은 한 번 꺼지고 그 방에서는 다시 켜지지 않는다. 깜빡이지 않는다(광과민).
# 새 그림이 있는 방은 셰이더가 lights_out 을 읽어 어두워지고, 옛 그림으로 나오는 방은 화면을 통째로 물들인다.

const FALL: float = 0.14
const REST: float = 0.90
const SAY: float = 1.70
const WAVE: float = 1250.0           # VEIL 이 훑어 나가는 빠르기(px/초)
const HUSH_DB: float = -16.0         # 꺼진 직후의 음악
const AFTER_DB: float = -4.0         # 그 뒤 어둠 속의 음악
const LINE_DARK: String = "불이 나갔습니다. 어두워서 경비도 멀리는 못 봅니다. 길은 제가 그리겠습니다."
# 레버로 문을 열 때(by_lever). 문이 화면 밖에 있어서, 문이 열렸다는 말이 없으면 잘못 당긴 줄 안다
const LINE_DOOR: String = "문은 열렸는데 불이 나갔습니다. 어두워서 경비도 멀리는 못 봅니다. 길은 제가 그리겠습니다."
const LINE_SECS: float = 4.4
const HIDDEN_LIT: float = 0.42       # 어둠에 숨은 요원의 밝기. 드러나면 1 이 된다. 요원의 몸이 곧 숨었는지를 알려 준다
const HIDDEN_DEEP: float = 0.26      # 어두운 방(NightRules)에서는 더 어둡다. 대신 VEIL 이 요원의 윤곽을 옅게 그어 준다
const OUTLINE: Color = Color(0.56, 0.90, 1.0, 0.62)
const LINE: Shader = preload("res://assets/shaders/veil_ground.gdshader")

var _t: float = -1.0
var _lines: MeshInstance2D = null
var _wash: CanvasModulate = null
var _lit: float = 1.0
var _said: bool = false
var _warned: bool = false

func ready_room() -> void:
	LightsOut.reset()

func _exit_tree() -> void:
	LightsOut.reset()

# 레버를 당기면 불이 꺼지는 방인가.
func by_lever() -> bool:
	return str(host._map_data.get("lights", "")) == "lever"

func cut() -> void:
	if LightsOut.on:
		return
	_t = 0.0
	LightsOut.on = true
	LightsOut.wave_r = 0.0
	SfxPlayer.play("power_cut")
	host._camera_shake(4.0, 0.22)
	for a in host.get_tree().get_nodes_in_group("electric_arc"):
		(a as ElectricArc).cut()
	for n in host.get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e != null and not e.dead and e.senses != null:
			e.senses.go_blind()
	if BakedRoom.live == null:
		_wash = CanvasModulate.new()
		host.add_child(_wash)
	else:
		# 출구의 등은 비상 전원으로 켜져 있다. 멀리서 보이는 그 빛이 갈 곳을 알려 준다
		for m in BakedRoom.live._skins.values():
			(m as ShaderMaterial).set_shader_parameter("lit_box", Vector4(host._goal_pos.x, host.GROUND_Y - 74.0, 44.0, 74.0))
	_lines = _build_lines()
	host.add_child(_lines)

func tick(delta: float) -> void:
	if _t < 0.0:
		return
	_t += delta
	LightsOut.flash_t = maxf(0.0, LightsOut.flash_t - delta)
	LightsOut.show(0.84 * smoothstep(0.0, FALL, _t) + 0.16 * smoothstep(FALL, 1.0, _t))
	if _wash != null:
		_wash.color = Color.WHITE.lerp(Color(0.34, 0.39, 0.48), LightsOut.dark)
	BgmPlayer.set_extra_attenuation_db(HUSH_DB * smoothstep(0.0, FALL, _t) if _t < SAY else lerpf(HUSH_DB, AFTER_DB, smoothstep(SAY, SAY + 2.5, _t)))
	var p: Node2D = host.player
	if p == null or not is_instance_valid(p):
		return
	if _t < REST:
		LightsOut.wave_at = p.global_position + Vector2(0.0, -30.0)
	elif is_finite(LightsOut.wave_r):
		if LightsOut.wave_r == 0.0:
			VeilFace.feel("spot", 1.6)
		LightsOut.wave_r = (_t - REST) * WAVE
		if LightsOut.wave_r > host._world_size.length():
			LightsOut.wave_r = INF
	var m: ShaderMaterial = _lines.material
	m.set_shader_parameter("me", p.global_position)
	m.set_shader_parameter("wave_at", LightsOut.wave_at)
	m.set_shader_parameter("wave_r", minf(LightsOut.wave_r, 100000.0))
	_light_agent(p, delta)
	_speak()
	if _t >= SAY and host.night.breaker != null:
		pass_on()

# 말까지 마쳤다. 여기서부터는 어두운 방의 규칙이 이 방을 맡는다(NightBreaker).
func pass_on() -> void:
	_t = -1.0
	host.night.breaker.take_over()

# 요원의 밝기. 총구의 불빛에 드러나 있으면 환해지고, 다시 숨으면 어두워진다.
func _light_agent(p: Node2D, delta: float) -> void:
	var goal: float = (HIDDEN_DEEP if NightRules.on else HIDDEN_LIT) if LightsOut.hides() else 1.0
	_lit = move_toward(_lit, goal, delta * (12.0 if goal > _lit else 2.6))
	var rig := p.get("visual") as ActorRig
	if rig != null and rig.mat != null:
		rig.mat.set_shader_parameter("night_lit", _lit)
		if NightRules.on:
			# 숨어 있을 때만 긋는다. 방해 장치 곁에서는 VEIL 이 못 보므로 이 줄도 끊긴다
			var line: Color = OUTLINE
			line.a *= clampf((1.0 - _lit) / (1.0 - HIDDEN_DEEP), 0.0, 1.0) * (1.0 - NightRules.stage.jam) * (0.0 if NightRules.blind else 1.0)
			rig.veil_line(line, 1.0, 0.0, 1.25)

func _speak() -> void:
	if not _said and _t >= SAY:
		_said = true
		host.subtitles.tell(LINE_DOOR if by_lever() else LINE_DARK, LINE_SECS, null, {"first": true, "once": "lights"})
	elif _said and not _warned and LightsOut.caught and _t >= SAY + 5.0:
		_warned = true
		host.subtitles.tell("총구 불빛에 들켰습니다. 자리만 옮기면 경비가 놓칠 겁니다.", 3.0, null, {"first": true, "topic": "flash"})

# ─── 발 디딜 자리의 줄 ───

# 바닥과 발판의 윗면을 따라 긋는 줄. 양 끝에는 짧은 획을 내려 어디서 끊기는지 보이게 한다.
# 구운 방에서는 줄이 앞 모서리에 앉도록 그 깊이를 함께 적는다. 요원은 줄보다 뒤의 윗면을 딛는다.
func _build_lines() -> MeshInstance2D:
	var v := PackedVector2Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var fronts: Array[float] = []
	var tops: Array[Vector3] = _tops(fronts)
	for i in tops.size():
		var top: Vector3 = tops[i]
		var deep: float = fronts[i]
		var a := Vector2(top.x, top.z)
		var b := Vector2(top.y, top.z)
		# 계단으로 이어지는 끝에는 끝 표시를 하지 않고, 계단의 비탈까지 줄을 잇는다.
		var fa: Flight = Flight.meets(a)
		var fb: Flight = Flight.meets(b)
		a = fa.high if fa != null else a
		b = fb.high if fb != null else b
		_strip(v, uv, c, idx, a, b, 1.0, 1.0, deep)
		if top.y - top.x < 1200.0:
			if fa == null:
				_strip(v, uv, c, idx, a, a + Vector2(0.0, 15.0), 0.9, 0.0, deep)
			if fb == null:
				_strip(v, uv, c, idx, b, b + Vector2(0.0, 15.0), 0.9, 0.0, deep)
	for f in Flight.live:
		_strip(v, uv, c, idx, f.low, f.high, 1.0, 1.0, BakedRoom.brink())
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	if not v.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var out := MeshInstance2D.new()
	out.name = "VeilGround"
	out.mesh = mesh
	out.z_index = 4                      # 앞 모서리의 줄이므로 발판을 뚫고 지나는 몸보다도, 그때 몸을 가리는 발판의 앞면(BakedRoom._pierce)보다도 앞이다
	var m := ShaderMaterial.new()
	m.shader = LINE
	out.material = m
	return out

# 딛고 설 수 있는 윗면들. x 는 왼쪽 끝, y 는 오른쪽 끝, z 는 높이다. fronts 에는 그 앞 모서리의 깊이가 같은 차례로 담긴다.
func _tops(fronts: Array[float] = []) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var brink: float = BakedRoom.brink()
	for body in host.get_children():
		if not (body is StaticBody2D) or ((body as StaticBody2D).collision_layer & 1) == 0:
			continue
		for n in body.get_children():
			var s := n as CollisionShape2D
			if s == null or s.disabled or not (s.shape is RectangleShape2D):
				continue
			var half: Vector2 = (s.shape as RectangleShape2D).size * 0.5
			var at: Vector2 = s.global_position
			if half.x >= 30.0 and at.y - half.y > 60.0:
				out.append(Vector3(at.x - half.x, at.x + half.x, at.y - half.y))
				fronts.append(maxf(0.0, brink - float(body.get_meta("set_back", 0.0))))
	return out

const FAT: float = 5.0               # 줄과 번짐을 담는 띠의 반너비

func _strip(v: PackedVector2Array, uv: PackedVector2Array, c: PackedColorArray, idx: PackedInt32Array, a: Vector2, b: Vector2, from: float, to: float, deep: float) -> void:
	var side: Vector2 = (b - a).normalized().orthogonal() * FAT
	var at: int = v.size()
	v.append_array([a + side, a - side, b - side, b + side])
	uv.append_array([Vector2(deep, 1.0), Vector2(deep, -1.0), Vector2(deep, -1.0), Vector2(deep, 1.0)])
	c.append_array([Color(1, 1, 1, from), Color(1, 1, 1, from), Color(1, 1, 1, to), Color(1, 1, 1, to)])
	idx.append_array([at, at + 1, at + 2, at, at + 2, at + 3])
