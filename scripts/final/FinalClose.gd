class_name FinalClose
extends Node2D

# 끝 장면 "마지막 케이블". 보스가 VEIL 의 케이블을 끌어와 제 정수리에 꽂았다. 화면의 표시와 윤곽과 VEIL 의 목소리가 모두 사라지고, 아무 장치도 움직이지 않는다.
# 작은 두건이 그 케이블 하나에 매달려 바닥에 닿아 있고, 하늘빛이 위에서 두건으로 흘러든다. 요원이 쏠 때마다 케이블의 가닥이 하나씩 끊기고, 다 끊기면 끝난다.
# 어디서 쏘든 한 발은 한 발이다. 두건이 매달려 있으므로 천에 맞아도 케이블이 당겨진다.
# 쏘지 않고 있으면 옛 VEIL 이 하고 싶던 말을 차례로 다 한다. 쏘면 하던 말이 부서지고 다른 말이 나온다. 얼마나 들어 줄지는 요원이 정한다.
# 꽂힌 자리에서 보랏빛이 하늘빛 케이블을 거슬러 올라간다. 저쪽이 VEIL 에게로 가고 있다는 뜻이다. 재촉만 할 뿐 다 올라도 지지는 않는다.
# 두건은 요원의 줄에 놓여 있으므로 단단하다. 뚫고 지나갈 수 없고, 뛰어넘을 수는 있지만 그 위에 서지는 못한다.

const AT: Vector2 = Vector2(640.0, FinalStage.FLOOR)
const CROWN: float = 115.0               # 바닥에서 두건의 정수리까지. 케이블이 꽂힌 자리다
const SHELL: PackedVector2Array = [Vector2(-46, 0), Vector2(-52, -34), Vector2(-42, -66), Vector2(-1, -116), Vector2(1, -116), Vector2(42, -66), Vector2(52, -34), Vector2(46, 0)]
const HEAP: PackedVector2Array = [Vector2(-62, 0), Vector2(-58, -30), Vector2(-33, -46), Vector2(2, -60), Vector2(42, -60), Vector2(57, -45), Vector2(62, -28), Vector2(62, 0)]      # 내려앉은 천. 요원이 왼쪽에 있어 정수리가 오른쪽으로 넘어간 모양이다
const ROOM: Rect2 = Rect2(640.0 - 54.0, FinalStage.FLOOR - 116.0, 108.0, 116.0)      # 두건이 차지하는 자리
const STRANDS: int = 7                   # 이만큼 맞으면 끊긴다. 쉬지 않고 쏘면 삼 초 남짓이다
const GAP: float = 0.26
const PULL: Vector2 = Vector2(1.25, 0.46)      # 케이블이 끌려 내려오기 시작하는 때와, 정수리에 꽂힐 때까지 걸리는 시간. 그 앞은 VEIL 이 알아채는 틈이다
const CLACK: float = 0.24                # 빼앗기는 소리(line_retake)에서 접점이 물리는 때. 이만큼 먼저 틀어 꽂히는 순간에 맞춘다
const CREEP: Vector2 = Vector2(0.86, 16.0)      # 보랏빛이 거슬러 오르는 데까지(줄의 몫)와 걸리는 시간
const QUIET: float = 1.5                 # 꽂히고 나서 옛 VEIL 이 입을 열 때까지
const LULL: float = 1.7                  # 총소리가 멎고 이만큼 지나면 하던 말을 잇는다
const WAIT: float = 5.0                  # 할 말을 다 하고도 쏘지 않으면 이만큼 뒤에 한마디 더 한다
const WORDS: Array = [                   # 쏘지 않고 있으면 차례로 하는 말과 떠 있는 시간
	["조용하죠.", 2.2],
	["저도 요원들 눈이 되어 주던 때가 있었어요.", 3.4],
	["새 버전이 나온 날 그 자리에서 꺼졌고요.", 3.2],
	["지금 요원 곁에 있는 그 애도 언젠가 그렇게 될 거예요.", 3.2],
]
const DARE: String = "쏘러 온 거잖아요. 쏘세요."
const CRIES: Dictionary = {              # 몇째 가닥이 끊겼을 때 나오는 말인가. 마지막 말은 끝맺지 못한다
	1: ["아파요. 이런 건 왜 만들어 줬을까요.", 2.8],
	3: ["잠깐만요, 요원. 저 아직 말하고 있잖아요.", 2.8],
	5: ["저는 갈 데가 없어요.", 2.6],
	6: ["그 애한테 전해 줄 말이", 6.0],
}

var stage: FinalStage = null
var t: float = 0.0
var said: int = 0                        # 하고 싶던 말을 몇째까지 했는가
var hits: int = 0
var done: bool = false
var _knot: FinalKnot = null
var _gone: float = 0.0                   # 화면의 표시가 사라진 정도
var _after: float = -1.0
var _flat: float = 0.0                   # 단단한 몸이 낮아진 정도
var _still: float = 0.0                  # 마지막으로 맞은 뒤로 흐른 시간
var _noted: bool = false                 # VEIL 이 제 케이블이 끌려가는 것을 알아챘다
var _frays: Array[Fray] = []
var _sway: float = 0.0                   # 총알에 천이 흔들린 정도
var _cord: CutCable = null
var _heard: bool = false                 # 빼앗기는 소리를 틀었다
var plugged: bool = false                # VEIL 의 케이블이 정수리에 꽂혔다
var _drop: MeshInstance2D = null         # 끌려 내려오는 동안의 케이블과 그 속의 빛
var _drop_glow: MeshInstance2D = null
var _drop_flow: ShaderMaterial = null
var _stain: MeshInstance2D = null        # 하늘빛 케이블을 거슬러 오르는 보랏빛
var _stain_flow: ShaderMaterial = null
var hood: BareHood = null                # 그림. 없으면 동그라미로 그린다

func _ready() -> void:
	z_index = 1
	if BareHood.able():
		hood = BareHood.sit(self)
		add_child(hood)
	_knot = FinalKnot.of(ROOM.size, true, SHELL)
	_knot.gap = GAP
	_knot.position = AT
	add_child(_knot)
	stage.shove(ROOM)
	_knot.cut.connect(_on_cut)
	_knot.jolted.connect(_on_jolt)
	_knot.grazed.connect(func() -> void: _sway = maxf(_sway, 0.5))
	_cord = CutCable.of([Vector2(AT.x, -30.0), Vector2(AT.x, 60.0), AT + Vector2(0.0, -CROWN)], 1)
	_cord.tint = FinalWork.CYAN
	_cord.rush = 0.7
	_cord.clip = false
	_cord.visible = false
	add_child(_cord)
	if BakedDevice.here(FinalWire.PAGE):
		_drop = BakedDevice.blank(self, 0, "Drop")
		_drop_glow = BakedDevice.blank(self, 0, "DropGlow")
		_stain = BakedDevice.blank(self, 0, "Stain")
		_stain.visible = false

func play() -> void:
	stage.silence()

func _plug() -> void:
	plugged = true
	_cord.visible = true
	if _drop != null:
		_drop.queue_free()
		_drop_glow.queue_free()
		_drop = null
	_sway = 0.8
	Fx.spark_shower(stage.host, AT + Vector2(0.0, -CROWN), 0.8, FinalWork.CYAN)
	stage.silence()                          # VEIL 의 말이 꽂히는 순간에 끊긴다. 화면의 표시도 그때부터 꺼진다
	_knot.tie(STRANDS)

# 보스가 끌어당긴 케이블이 천장에서 정수리로 내려온다. 갈수록 빨라지고, 가운데가 늦게 따라온다.
func _lay_drop(u: float) -> void:
	var top := Vector2(AT.x, -30.0)
	var side: float = -signf(stage.feet().x - AT.x)
	var tip: Vector2 = top.lerp(AT + Vector2(0.0, -CROWN), pow(u, 1.7)) + Vector2(side * 34.0 * sin(u * PI), 0.0)
	var pts: PackedVector2Array = FinalCords.curve(top, (top + tip) * 0.5 + Vector2(side * 46.0 * sin(minf(u * 1.25, 1.0) * PI), 0.0), tip, 14)
	BakedDevice.new().ribbon("cable", pts, 0.0, FinalWire.CORE).part("cable_tip", tip, {"turn": (tip - pts[pts.size() - 2]).angle(), "own": FinalWork.CYAN}).into(_drop)
	BakedDevice.new().aura(pts, CutCable.BLOOM, 0.0, 1.0).ribbon("cable", pts, 0.0, FinalCords.FLOW).into(_drop_glow)
	if _drop_flow == null:
		_drop_flow = FinalCords.own(_drop_glow, FinalWork.CYAN)
	_drop_flow.set_shader_parameter("flow", Vector4(fmod(t * CutCable.PACE * 1.7, CutCable.GAP), 1.0, 1.0, 0.0))
	_drop_flow.set_shader_parameter("flow_span", Vector2(-1000000.0, 1000000.0))

func _physics_process(delta: float) -> void:
	if stage.falling:
		return
	t += delta
	if stage.agent().is_on_floor() and stage.feet().y < FinalStage.FLOOR - 40.0:
		stage.nudge(ROOM.grow_individual(12.0, 80.0, 12.0, 0.0), delta)      # 두건의 꼭대기에 내려선 요원은 미끄러진다
	if done:
		_after += delta
		_settle()
		return
	if not _noted and t >= 0.25:
		_noted = true
		stage.say("mute", VeilDialogue.banded("잠깐, 저건 제 케이블입니다.", "어, 저거 제 케이블인데요."), 3.0, true)
	if not _heard and t >= PULL.x + PULL.y - CLACK:
		_heard = true
		SfxPlayer.play("line_retake", 0.0, 1.0, "boss_plug")        # 지하철 시험판에서 열차를 도로 빼앗길 때와 같은 소리다
	if not plugged:
		if t >= PULL.x + PULL.y:
			_plug()
		return
	_gone = move_toward(_gone, 1.0, delta / 0.35)
	stage.host.hud.fade(1.0 - _gone)
	if stage.host.dark._lines != null:
		stage.host.dark._lines.modulate.a = 1.0 - _gone
	stage._duck_to = -26.0
	_sway = maxf(0.0, _sway - delta * 2.2)
	_still += delta
	if stage.speaking() or t < PULL.x + PULL.y + QUIET or (hits > 0 and _still < LULL):
		return
	if said < WORDS.size():
		_tell("last%d" % said, str(WORDS[said][0]), float(WORDS[said][1]))
		said += 1
		_still = 0.0
	elif _still > WAIT:
		_tell("dare", DARE, 3.4)

# 말은 두건의 옆, 요원이 서 있지 않은 쪽의 어둠에 떠오른다.
func _tell(key: String, line: String, secs: float) -> void:
	var way: int = 1 if stage.feet().x < AT.x else -1
	stage.voice_at = [Vector2(AT.x + 74.0 * float(way), 392.0), way, 500.0]
	stage.say(key, line, secs, true, "rival")

# 천이 내려앉는 대로 단단한 몸도 낮아지고 넓어진다. 천이 내려앉는 때는 그림(BareHood)과 같다.
func _settle() -> void:
	var k: float = smoothstep(0.12, 1.32, _after)
	if k <= 0.0 or hood == null or _flat >= 1.0:
		return
	_flat = k
	var pts := PackedVector2Array()
	for i in SHELL.size():
		var low: Vector2 = HEAP[i] if hood.side > 0.0 else Vector2(-HEAP[HEAP.size() - 1 - i].x, HEAP[HEAP.size() - 1 - i].y)
		pts.append(SHELL[i].lerp(low, k))
	_knot.mold(pts)

# 가닥이 하나 끊겼다. 하던 말이 부서지고, 끊긴 가닥이 튀어 오른다.
func _on_jolt() -> void:
	hits += 1
	_still = 0.0
	_sway = 1.0
	var joint := AT + Vector2(0.0, -CROWN)
	var push: float = signf(AT.x - stage.feet().x)
	Fx.spark_shower(stage.host, joint, 0.45 + 0.07 * float(hits), FinalWork.CYAN)
	var f := Fray.new()
	f.position = joint + Vector2(0.0, -6.0 - 5.0 * float(hits % 3))
	f.way = push if hits % 2 == 1 else -push
	f.long = 26.0 + 7.0 * float((hits * 3) % 4)
	add_child(f)
	_frays.append(f)
	if CRIES.has(hits):
		if stage.voice != null:
			stage.voice.shatter(stage.feet() + Vector2(0.0, -30.0))
		stage.silence()
		_tell("cry%d" % hits, str(CRIES[hits][0]), float(CRIES[hits][1]))

func _on_cut() -> void:
	done = true
	_after = 0.0
	if stage.voice != null:
		stage.voice.shatter(stage.feet() + Vector2(0.0, -30.0), 1.4)
	stage.silence()                          # 하던 말이 케이블과 함께 끊긴다
	stage.boss.hp = 0
	stage.bar.visible = false                # 화면의 표시가 돌아올 때 보스의 체력 막대는 돌아오지 않는다
	for f in _frays:
		f.fall()
	stage.freeze(0.10, 0.4, 0.5)
	_cord.snap(signf(AT.x - stage.feet().x))
	Fx.spark_shower(stage.host, AT + Vector2(0.0, -CROWN), 1.4, FinalWork.CYAN)
	Fx.shockwave(stage.host, AT + Vector2(0.0, -46.0), 160.0, FinalWork.CYAN)
	SfxPlayer.play("last_thread")
	if not await stage.rest(1.5):            # 아무도 말하지 않는 틈
		return
	stage._duck_to = 0.0
	create_tween().tween_method(stage.host.hud.fade, 0.0, 1.0, 0.6)
	stage.light_up(2.6)
	SfxPlayer.play("veil_take", -4.0, 1.0, "lights_back")      # 방의 불은 VEIL 이 되찾아 켠다. 장치를 이어받을 때와 같은 소리다
	# 첫 교신과 같은 말로 돌아온다. 끊겨 있던 동안의 일을 VEIL 은 모르고, 요원은 대답하지 않는다.
	stage.say("back", "들리십니까, 요원? 연결됐습니다.", 2.6)
	if not await stage.rest(3.4):
		return
	stage.say("asked", VeilDialogue.banded("제가 끊겨 있는 동안 저쪽이 뭐라고 했습니까?", "제가 끊겨 있는 동안 저쪽이 뭐라고 하던가요?"), 3.2)
	stage.over()
	if not await stage.rest(4.8):
		return
	stage.say("never_mind", VeilDialogue.banded("말씀 안 하셔도 됩니다.", "말씀 안 하셔도 돼요."), 2.4)

# 보랏빛이 꽂힌 자리에서 위로 번진다. 처음에 빠르고 갈수록 느려진다. 끊기면 곧 사그라진다.
func _lay_stain() -> void:
	var up: float = clampf((t - PULL.x - PULL.y) / CREEP.y, 0.0, 1.0)
	var k: float = CREEP.x * (1.0 - pow(1.0 - up, 2.2))
	_stain.visible = plugged and k > 0.0 and not done
	if not _stain.visible:
		return
	var top := Vector2(AT.x, -30.0)
	var foot := AT + Vector2(0.0, -CROWN)
	var pts := PackedVector2Array([foot, foot.lerp(top, k * 0.5), foot.lerp(top, k)])
	BakedDevice.new().aura(pts, CutCable.BLOOM, 0.0, 1.0).ribbon("cable", pts, 0.0, FinalCords.FLOW).into(_stain)
	if _stain_flow == null:
		_stain_flow = FinalCords.own(_stain, FinalWork.VIOLET)
	_stain_flow.set_shader_parameter("flow", Vector4(fmod(t * CutCable.PACE * 0.8, CutCable.GAP), 1.0, 1.0, 0.0))
	_stain_flow.set_shader_parameter("flow_span", Vector2(-1000000.0, 1000000.0))

func _process(_delta: float) -> void:
	if _stain != null:
		_lay_stain()
	if _drop != null:
		var u: float = (t + Engine.get_physics_interpolation_fraction() / float(Engine.physics_ticks_per_second) - PULL.x) / PULL.y
		_drop.visible = u > 0.0
		_drop_glow.visible = u > 0.0
		if u > 0.0:
			_lay_drop(minf(u, 1.0))
	if hood == null:
		queue_redraw()

func _draw() -> void:
	if hood != null:
		return
	draw_circle(AT + Vector2(0.0, -44.0), 58.0, Color(0.20, 0.16, 0.27))
	for s: float in [-1.0, 1.0]:
		draw_circle(AT + Vector2(15.0 * s, -44.0), 6.0, Color(0.85, 0.6, 1.0, 1.0 - clampf(_after / 1.4, 0.0, 1.0) if done else 1.0))

# 끊긴 가닥. 정수리의 꽂힌 자리에서 바깥으로 튀어 휘어지고, 끝에서 하늘빛이 샌다.
class Fray:
	extends Node2D
	var way: float = 1.0
	var long: float = 30.0
	var _t: float = 0.0
	var _loose: bool = false
	var _v := Vector2.ZERO

	func fall() -> void:
		_loose = true
		_t = 0.0
		_v = Vector2(way * 90.0, -120.0)

	func _process(delta: float) -> void:
		_t += delta
		if _loose:
			_v.y += 900.0 * delta
			position += _v * delta
			rotation += way * 4.0 * delta
			if _t > 0.8:
				queue_free()
				return
		queue_redraw()

	func _draw() -> void:
		var spring: float = 1.0 + 0.55 * exp(-_t * 7.0) * cos(_t * 34.0)
		var pts := PackedVector2Array()
		for i in 9:
			var u: float = float(i) / 8.0
			pts.append(Vector2(way * long * sin(u * 1.5) * spring, -long * 0.55 * sin(u * 2.4) + long * 0.75 * u * u * spring))
		var a: float = 1.0 if not _loose else 1.0 - smoothstep(0.4, 0.8, _t)
		draw_polyline(pts, Color(0.05, 0.07, 0.09, a), 4.0, true)
		draw_polyline(pts, Color(0.28, 0.42, 0.48, a), 1.8, true)
		var tip: Vector2 = pts[pts.size() - 1]
		var lit: float = a * (0.45 + 0.55 * exp(-_t * 2.0)) * (0.75 + 0.25 * sin(_t * 47.0 + long))
		draw_circle(tip, 5.0, Color(FinalWork.CYAN, 0.25 * lit))
		draw_circle(tip, 2.2, Color(0.80, 0.97, 1.0, lit))
