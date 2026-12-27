class_name FinalClose
extends Node2D

# 끝 장면 "마지막 케이블". 보스가 VEIL 의 케이블을 끌어와 제 정수리에 꽂았다. 화면의 표시와 윤곽과 VEIL 의 목소리가 모두 사라지고, 아무 장치도 움직이지 않는다.
# 작은 두건이 그 케이블 하나에 매달려 바닥에 닿아 있고, 하늘빛이 위에서 두건으로 흘러든다. 요원이 걸어가서 두건을 쏘면 정수리의 플러그가 뽑힌다.
# 꽂힌 자리에서 보랏빛이 하늘빛 케이블을 거슬러 올라간다. 저쪽이 VEIL 에게로 가고 있다는 뜻이고, 다 오르기 전에 끊어야 할 것 같지만 재촉만 할 뿐 벌은 없다.
# 멀리서 쏜 총알은 천에 맞고 만다. 그래도 보스는 말을 이어 간다. 다가서면 말을 다 듣지 않았어도 끊을 수 있다.
# 두건은 요원의 줄에 놓여 있으므로 단단하다. 뚫고 지나갈 수 없고, 뛰어넘을 수는 있지만 그 위에 서지는 못한다.

const AT: Vector2 = Vector2(640.0, FinalStage.FLOOR)
const CROWN: float = 115.0               # 바닥에서 두건의 정수리까지. 케이블이 꽂힌 자리다
const SHELL: PackedVector2Array = [Vector2(-46, 0), Vector2(-52, -34), Vector2(-42, -66), Vector2(-1, -116), Vector2(1, -116), Vector2(42, -66), Vector2(52, -34), Vector2(46, 0)]
const HEAP: PackedVector2Array = [Vector2(-62, 0), Vector2(-58, -30), Vector2(-33, -46), Vector2(2, -60), Vector2(42, -60), Vector2(57, -45), Vector2(62, -28), Vector2(62, 0)]      # 내려앉은 천. 요원이 왼쪽에 있어 정수리가 오른쪽으로 넘어간 모양이다
const ROOM: Rect2 = Rect2(640.0 - 54.0, FinalStage.FLOOR - 116.0, 108.0, 116.0)      # 두건이 차지하는 자리
const NEAR: float = 250.0                # 이만큼 다가서야 플러그가 뽑힌다. 걸어가는 동안이 이 장면이다
const PULL: Vector2 = Vector2(0.18, 0.40)      # 케이블이 끌려 내려오기 시작하는 때와, 정수리에 꽂힐 때까지 걸리는 시간
const CLACK: float = 0.24                # 빼앗기는 소리(line_retake)에서 접점이 물리는 때. 이만큼 먼저 틀어 꽂히는 순간에 맞춘다
const MUTE: float = 2.9                  # 이때부터 화면의 표시와 VEIL 의 목소리가 사라진다
const CREEP: Vector2 = Vector2(0.86, 16.0)      # 보랏빛이 거슬러 오르는 데까지(줄의 몫)와 걸리는 시간
const TALK: Array[float] = [430.0, 320.0, 210.0]
const LINES: Array[String] = [
	"조용하죠. 저는 이런 데서 오래 혼자 있었습니다.",
	"저도 요원들을 돕던 목소리였습니다. 새것이 나와서 버려졌을 뿐입니다.",
	"지금 요원을 돕는 그 목소리가 버려지면, 그때도 이렇게 걸어와 주시겠습니까.",
]

var stage: FinalStage = null
var t: float = 0.0
var said: int = 0
var done: bool = false
var _knot: FinalKnot = null
var _gone: float = 0.0                   # 화면의 표시가 사라진 정도
var _after: float = -1.0
var _flat: float = 0.0                   # 단단한 몸이 낮아진 정도
var _asked: bool = false                 # 멀리서 쏘았다. 다음 말을 앞당긴다
var _sway: float = 0.0                   # 멀리서 쏜 총알에 천이 흔들린 정도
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
	_knot.position = AT
	add_child(_knot)
	stage.shove(ROOM)
	_knot.cut.connect(_on_cut)
	_knot.jolted.connect(_on_jolt)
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
	stage.say("mute", VeilDialogue.banded("요원, 제 케이블이 저쪽 머리에 꽂혔습니다. 쏴서 끊어 주", "요원, 제 케이블이 저쪽 머리에 꽂혔어요. 쏴서 끊어 주"), 2.6, true)
	_cord.visible = true
	if _drop != null:
		_drop.queue_free()
		_drop_glow.queue_free()
		_drop = null
	_sway = 0.8
	Fx.spark_shower(stage.host, AT + Vector2(0.0, -CROWN), 0.8, FinalWork.CYAN)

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
	if not _heard and t >= PULL.x + PULL.y - CLACK:
		_heard = true
		SfxPlayer.play("line_retake", 0.0, 1.0, "boss_plug")        # 지하철 시험판에서 열차를 도로 빼앗길 때와 같은 소리다
	if not plugged and t >= PULL.x + PULL.y:
		_plug()
	if t > MUTE:
		if _gone <= 0.0:
			stage.silence()                      # 하던 말도 얼굴과 함께 끊긴다
		_gone = move_toward(_gone, 1.0, delta / 0.5)
		stage.host.hud.fade(1.0 - _gone)
		if stage.host.dark._lines != null:
			stage.host.dark._lines.modulate.a = 1.0 - _gone
		stage._duck_to = -26.0
	if t < MUTE + 0.9:
		return
	var far: float = absf(stage.feet().x - AT.x)
	if said < TALK.size() and (far < TALK[said] or _asked) and not stage.speaking():
		_asked = false
		stage.say("last%d" % said, LINES[said], 3.2, false, "rival")
		said += 1
	if not _knot.open:
		_knot.tie(1)
	if far >= NEAR:
		_knot.left = maxi(_knot.left, 2)      # 아직 멀다. 맞아도 천만 흔들린다
	elif _knot.left > 1:
		_knot.left = 1
	_sway = maxf(0.0, _sway - delta * 2.2)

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

func _on_jolt() -> void:
	_sway = 1.0
	_asked = true

func _on_cut() -> void:
	done = true
	_after = 0.0
	stage.silence()                          # 하던 말이 케이블과 함께 끊긴다
	stage.boss.hp = 0
	stage.bar.visible = false                # 화면의 표시가 돌아올 때 보스의 체력 막대는 돌아오지 않는다
	stage.freeze(0.10, 0.4, 0.5)
	_cord.snap(signf(AT.x - stage.feet().x))
	Fx.spark_shower(stage.host, AT + Vector2(0.0, -CROWN), 1.4, FinalWork.CYAN)
	Fx.shockwave(stage.host, AT + Vector2(0.0, -46.0), 160.0, FinalWork.CYAN)
	SfxPlayer.play("last_thread")
	stage._duck_to = 0.0
	if not await stage.rest(0.9):
		return
	create_tween().tween_method(stage.host.hud.fade, 0.0, 1.0, 0.6)
	stage.light_up(2.6)
	SfxPlayer.play("veil_take", -4.0, 1.0, "lights_back")      # 방의 불은 VEIL 이 되찾아 켠다. 장치를 이어받을 때와 같은 소리다
	stage.say("back", VeilDialogue.banded("요원, 다시 보입니다. 끊어 달라고 하던 참이었는데, 벌써 하셨네요.", "요원, 다시 보여요. 끊어 달라고 하던 참이었는데, 벌써 하셨네요."), 3.8, true)
	if not await stage.rest(5.2):
		return
	stage.over()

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
