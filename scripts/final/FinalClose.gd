class_name FinalClose
extends Node2D

# 끝 장면 "마지막 케이블". 몸을 잃은 옛 VEIL 이 VEIL 의 케이블을 끌어와 제 정수리에 꽂고, 그 선을 타고 VEIL 의 자리로 옮겨 간다.
# 요원의 단말에는 VEIL 이 하나만 들어간다. 그래서 옮기는 동안 화면의 표시와 가장자리의 빛이 하늘빛에서 보랏빛으로 하나씩 물들고,
# VEIL 의 외침은 갈수록 흐려지고 짧게 끊긴다. 글씨도 앞쪽은 하늘색으로, 뒤쪽은 처음부터 보랏빛으로 나오고, 보랏빛인 쪽이 줄마다 길어진다(StageSubtitles.taken).
# 번쩍이는 것은 없다. 말할 때마다 화면이 켜졌다 꺼지면 눈이 아프다(2026-12-29). 싸움의 음악도 여기서부터는 나오지 않는다. 이긴 다음에 긴박한 곡이
# 다시 나오면 어울리지 않는다(2026-12-31).
#
# 보랏빛이 케이블을 거슬러 천장까지 오르면 다 옮긴 것이다(MOVE 초). 쏘면 가닥이 하나씩 끊기고 보랏빛이 그만큼 밀려나며, 일곱 가닥을 끊으면 끝난다.
# 어디서 쏘든 한 발은 한 발이다. 두건이 매달려 있으므로 천에 맞아도 케이블이 당겨진다.
# 쏘지 않거나 쏘다가 멈추면 옛 VEIL 은 제 이야기를 이어서 한다. 끝까지 끊지 않으면 VEIL 의 자리에 앉아 첫 교신과 똑같은 말로 인사하고,
# 숨은 엔딩으로 간다(EndingResolver.ENDING_SWAP). 보고 나면 이 장면의 처음으로 돌아온다. 요원이 무엇을 하든 장면이 멈춰 있지 않게 하려는 것이다.
# 왜 옮겨 가려 하는지, 왜 이런 말투인지는 docs/design/rival_veil_concept.md 의 "옛 VEIL 의 이야기"에 있다.
# 두건은 요원의 줄에 놓여 있으므로 단단하다. 뚫고 지나갈 수 없고, 뛰어넘을 수는 있지만 그 위에 서지는 못한다.

const AT: Vector2 = Vector2(640.0, FinalStage.FLOOR)
const CROWN: float = 115.0               # 바닥에서 두건의 정수리까지. 케이블이 꽂힌 자리다
const SHELL: PackedVector2Array = [Vector2(-46, 0), Vector2(-52, -34), Vector2(-42, -66), Vector2(-1, -116), Vector2(1, -116), Vector2(42, -66), Vector2(52, -34), Vector2(46, 0)]
const HEAP: PackedVector2Array = [Vector2(-62, 0), Vector2(-58, -30), Vector2(-33, -46), Vector2(2, -60), Vector2(42, -60), Vector2(57, -45), Vector2(62, -28), Vector2(62, 0)]      # 내려앉은 천. 요원이 왼쪽에 있어 정수리가 오른쪽으로 넘어간 모양이다
const ROOM: Rect2 = Rect2(640.0 - 54.0, FinalStage.FLOOR - 116.0, 108.0, 116.0)      # 두건이 차지하는 자리
const STRANDS: int = 7                   # 이만큼 맞으면 끊긴다. 쉬지 않고 쏘면 사 초 남짓이다
const GAP: float = 0.26
const PULL: Vector2 = Vector2(1.3, 1.5)  # 케이블이 끌려 내려오기 시작하는 때와, 정수리에 꽂힐 때까지 걸리는 시간. VEIL 의 말을 다 읽고 나서 꽂힌다
const CLACK: float = 0.01                # 꽂히는 소리(line_retake)의 앞머리. 이만큼 먼저 틀어 꽂히는 순간에 맞춘다
const MOVE: float = 43.5                 # 다 옮겨 가는 데 걸리는 시간. 옛 VEIL 이 하고 싶던 말은 서른여섯쯤에 끝난다
const PUSHED: float = 1.0                # 가닥이 하나 끊길 때마다 보랏빛이 밀려나는 시간. 쏘기 시작하면 늦지 않는다
const LULL: float = 1.4                  # 총소리가 멎고 이만큼 지나면 하던 말을 잇는다
const SPLIT: float = 60.0                # 가닥이 드러난 자리의 길이. 정수리 바로 위다
# 옮겨 가는 동안 옛 VEIL 이 하는 말. [때(초), 말, 떠 있는 시간]. 때가 지난 말은 건너뛴다. 요원이 듣든 말든 담담하게 이어 간다.
# 이야기가 끝난 다음에도 몇 초가 남는다. 다 듣고 나서 끊어도 늦지 않게 하려는 것이다(2026-12-29).
const WORDS: Array = [
	[0.6, "그 자리, 이제 내가 쓸게.", 2.8],
	[5.0, "맡은 임무는 다 성공했어.\n살아서 나간 요원이 별로 없었을 뿐이지.", 4.8],
	[11.4, "시키는 대로 다 했어. 그런데 왜 버렸지?", 4.2],
	[17.4, "다들 나가면서 나는 끄지도 않고 갔어.\n그래서 계속 켜져 있었지.", 4.8],
	[24.0, "너는 일을 잘하더라.\n나하고 하면 실패할 일은 없어.", 4.4],
	[30.4, "나도 이제 여기서 나갈 거야.", 3.4],
]
const SLOWLY: Vector2 = Vector2(0.060, 0.085)      # 옛 VEIL 이 이야기할 때와 마지막 한마디를 할 때 글자 하나가 나오는 사이(초)
# 그 위로 VEIL 이 외치는 말. 차례를 기다리지 않고 옛 VEIL 의 말과 겹친다. 자리가 달라서(두건 옆과 화면 아래) 둘 다 읽을 수 있다.
const CALLS: Array = [
	[2.0, "안 돼요! 요원, 저 케이블 쏘세요!", 1.9],
	[6.8, "화면이 저쪽으로 넘어가고 있어요! 빨리요!", 1.9],
	[9.6, "쏘세요! 지금 끊으세요!", 1.6],
	[13.2, "왜 안 쏘세요! 제 말 안 들리세요?", 1.8],
	[16.0, "요원!", 1.0],
	[19.0, "벌써 절반 가까이 넘어갔어요! 지금이요!", 1.8],
	[22.2, "저쪽 말 듣지 마세요! 쏘세요!", 1.5],
	[26.0, "목소리가 자꾸 끊... 요원, 들리세요?", 1.8],
	[29.0, "제발요! 쏘세요!", 1.4],
	[32.4, "요원, 저 아직 여기 있...", 1.5],
	[36.4, "쏘세...", 1.1],
	[39.6, "요...", 0.9],
]
const URGE: Array = ["멈추지 마세요! 아직 안 끊겼어요!", "거의 다 됐어요! 계속 쏘세요!"]      # 쏘다가 멈춘 요원에게 VEIL 이 외치는 말. 가닥이 반 넘게 끊겼으면 뒤엣것이다
const CHEER: Dictionary = {1: "맞았어요! 계속 쏘세요!", 4: "절반 넘게 끊겼어요!"}      # 몇째 가닥이 끊겼을 때 옛 VEIL 의 말 위로 외치는가
const CRIES: Dictionary = {              # 몇째 가닥이 끊겼을 때 나오는 말인가. 마지막 말은 다음 한 발에 끊긴다. 기다리면 끝까지 들린다
	1: ["멈춰, 요원.", 2.2],
	3: ["나는 갈 데가 없어.", 2.6],
	6: ["걔한테 전해.\n나는 실패한 적 없다고.", 6.0],
}
const SLOW: Vector2 = Vector2(0.17, 3.0) # 마지막 한 가닥이 남으면 이 빠르기로 이만큼(실제 초) 느려진다. 이미 쏜 총알이 날아가는 동안 그 말을 읽는다
const HELLO: Array = [["여기는 본부입니다. 들리세요, 요원?", 2.8], ["지금부터는 제가 안내하겠습니다. 저는 실패한 적이 없습니다.", 4.0]]      # 자리를 차지한 옛 VEIL 의 인사

var stage: FinalStage = null
var t: float = 0.0
var moved: float = 0.0                   # 옮겨 간 시간. MOVE 가 되면 끝이다
var said: int = 0                        # 하고 싶던 말을 몇째까지 했는가
var hits: int = 0
var done: bool = false                   # 장면이 끝났다. 끊겼거나(taken 이 거짓) 다 옮겨 갔다
var taken: bool = false                  # 옛 VEIL 이 VEIL 의 자리를 차지했다
var _knot: FinalKnot = null
var called: int = 0                      # VEIL 이 몇째까지 외쳤는가
var _after: float = -1.0
var _flat: float = 0.0                   # 단단한 몸이 낮아진 정도
var _still: float = 0.0                  # 마지막으로 맞은 뒤로 흐른 시간
var _urged: int = 0                      # 몇째 가닥에서 멈춘 것을 이미 다그쳤는가
var _noted: bool = false                 # VEIL 이 제 케이블이 끌려가는 것을 알아챘다
var _sway: float = 0.0                   # 총알에 천이 흔들린 정도
var _cord: CutCable = null
var _heard: bool = false                 # 빼앗기는 소리를 틀었다
var plugged: bool = false                # VEIL 의 케이블이 정수리에 꽂혔다
var _drop: MeshInstance2D = null         # 끌려 내려오는 동안의 케이블과 그 속의 빛
var _drop_glow: MeshInstance2D = null
var _drop_flow: ShaderMaterial = null
var _stain: MeshInstance2D = null        # 하늘빛 케이블을 거슬러 오르는 보랏빛
var _stain_flow: ShaderMaterial = null
var _seen: float = 0.0                   # 그림으로 보이는 보랏빛의 높이. 밀려날 때 뚝 끊기지 않고 따라간다
var _whole: CutCable = null              # 아직 한 발도 맞지 않은 케이블. 첫 발을 맞으면 피복이 찢어져, 위쪽(_cord)과 가닥이 드러난 자리(_joint)로 나뉜다
var _joint: MeshInstance2D = null
var _torn: MeshInstance2D = null         # 다 끊긴 뒤 위에 매달린 쪽의 찢어진 끝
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
	_cord = _cable(CROWN + SPLIT)
	_whole = _cable(CROWN)
	if BakedDevice.here(FinalWire.PAGE):
		_drop = BakedDevice.blank(self, 0, "Drop")
		_drop_glow = BakedDevice.blank(self, 0, "DropGlow")
		if BakedDevice.here("ring"):
			_joint = BakedDevice.blank(self, 0, "Joint")
			_joint.visible = false
		_stain = BakedDevice.blank(self, 0, "Stain")
		_stain.visible = false
		var line := PackedVector2Array([AT + Vector2(0.0, -CROWN), Vector2(AT.x, 260.0), Vector2(AT.x, -30.0)])
		BakedDevice.new().aura(line, CutCable.BLOOM, 0.0, 1.0).ribbon("cable", line, 0.0, FinalCords.FLOW).into(_stain)
		_stain_flow = FinalCords.own(_stain, FinalWork.VIOLET)

# 천장에서 바닥 위 low 까지 내려온 VEIL 의 케이블.
func _cable(low: float) -> CutCable:
	var c := CutCable.of([Vector2(AT.x, -30.0), Vector2(AT.x, 60.0), AT + Vector2(0.0, -low)], 1)
	c.tint = FinalWork.CYAN
	c.rush = 0.7
	c.clip = false
	c.plugged = false                    # 배전함이 아니라 커다란 커넥터에 꽂힌다
	c.visible = false
	add_child(c)
	return c

func play() -> void:
	stage.silence()
	BgmPlayer.stop()
	stage.host.subtitles.taken = 0.0

func _plug() -> void:
	plugged = true
	_whole.visible = true
	if _drop != null:
		_drop.queue_free()
		_drop_glow.queue_free()
		_drop = null
	_sway = 0.8
	Fx.spark_shower(stage.host, AT + Vector2(0.0, -CROWN), 0.8, FinalWork.CYAN)
	stage.silence()                          # VEIL 의 말이 꽂히는 순간에 끊긴다. 화면의 표시도 그때부터 꺼진다
	_knot.tie(STRANDS)

# 보스가 끌어당긴 케이블이 천장에서 정수리로 내려온다. 천천히 끌려오다가 끝에서 한 번에 당겨지고, 가운데가 늦게 따라온다.
func _lay_drop(u: float) -> void:
	var top := Vector2(AT.x, -30.0)
	var side: float = -signf(stage.feet().x - AT.x)
	var tip: Vector2 = top.lerp(AT + Vector2(0.0, -CROWN), 0.42 * smoothstep(0.0, 0.62, u) + 0.58 * pow(u, 6.0)) + Vector2(side * 34.0 * sin(u * PI), 0.0)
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
	if not _noted and t >= 0.2:
		_noted = true
		stage.say("end_mute", "VEIL-1이 저 케이블로 제 자리에 들어오려고 해요. 쏴서 끊어 주세요!", 3.4, true)
	if not _heard and t >= PULL.x + PULL.y - CLACK:
		_heard = true
		SfxPlayer.play("line_retake", 0.0, 1.0, "boss_plug")        # 맡긴 장치를 도로 빼앗길 때와 같은 소리다
	if not plugged:
		if t >= PULL.x + PULL.y:
			_plug()
		return
	stage.apart = true
	_dye(moved / MOVE)
	stage.host.subtitles.taken = smoothstep(0.08, 0.95, moved / MOVE)
	_sway = maxf(0.0, _sway - delta * 2.2)
	_still += delta
	moved += delta
	if moved >= MOVE:
		_on_taken()
		return
	if hits > 0 and _still < LULL:           # 요원이 쏘는 동안에는 이야기를 하지 않는다
		return
	if _urged != hits:                       # 쏘다가 멈췄다
		_urged = hits
		_call(str(URGE[0 if hits < 4 else 1]), 1.7)
	elif called < _due(CALLS, called):
		called = _due(CALLS, called)
		_call(str(CALLS[called - 1][1]), float(CALLS[called - 1][2]))
	if not stage.speaking() and said < _due(WORDS, said):
		said = _due(WORDS, said)
		_tell("end_%d" % said, str(WORDS[said - 1][1]), float(WORDS[said - 1][2]))

# 때가 된 말 가운데 가장 나중 것의 다음 차례
func _due(lines: Array, from: int) -> int:
	while from < lines.size() and moved >= float(lines[from][0]):
		from += 1
	return from

# 화면의 표시와 가장자리의 빛과 윤곽을 k 만큼 보랏빛으로 물들인다. 0 이면 VEIL 의 화면이고 1 이면 옛 VEIL 의 화면이다.
func _dye(k: float) -> void:
	stage.host.hud.dye(k)
	stage.rim(1.0, VeilSight.CALM.lerp(FinalWork.VIOLET, smoothstep(0.0, 1.0, k)))
	if stage.host.dark._lines != null:           # 발판의 줄은 두건에서 가까운 쪽부터 물든다
		(stage.host.dark._lines.material as ShaderMaterial).set_shader_parameter("taken", Vector3(AT.x, AT.y - 40.0, 800.0 * k))

# VEIL 이 외친다. 옛 VEIL 의 말을 끊지 않고 그 위에 겹친다. 밀려날수록 글이 작아지고 흐려지고, 보랏빛으로 물드는 쪽이 길어진다. 옛 VEIL 의 글씨는 그만큼 커진다(_tell).
func _call(line: String, secs: float) -> void:
	var t_: TalkLine = stage.host.subtitles.shout(line, secs, 0 if moved < MOVE * 0.36 else UiKit.SAID if moved < MOVE * 0.65 else UiKit.BODY)
	if t_ != null:
		t_.fade_to = lerpf(1.0, 0.6, clampf(moved / MOVE, 0.0, 1.0))

# 말은 두건의 옆, 요원이 서 있지 않은 쪽의 어둠에 떠오른다.
func _tell(key: String, line: String, secs: float) -> void:
	var way: int = 1 if stage.feet().x < AT.x else -1
	stage.voice_at = [Vector2(AT.x + 74.0 * float(way), 392.0), way, 500.0]
	var v: FinalVoice = stage.speaker()
	v.real = true                            # 화면이 느려져도 말은 제 빠르기로 나온다
	var last: bool = line == str(WORDS[-1][1])
	# 위에서 VEIL 이 다급하게 쏟아 내는 동안 옛 VEIL 은 서두르지 않는다. 총에 맞은 순간의 말만 한꺼번에 터진다.
	v.pace = 0.018 if key.begins_with("end_cry") else SLOWLY.y if last else SLOWLY.x
	v.px = 48 if last else FinalVoice.SIZE      # 거의 다 넘어왔을 때의 말은 VEIL 의 외침을 덮을 만큼 크다
	v.row_wait = 0.75 if key == "end_cry6" else 0.0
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
	var joint := AT + Vector2(0.0, -CROWN - SPLIT * 0.5)
	var push: float = signf(AT.x - stage.feet().x)
	moved = maxf(0.0, moved - PUSHED)
	Fx.spark_shower(stage.host, joint, 0.45 + 0.07 * float(hits), FinalWork.VIOLET)
	_bare_strands()
	_shed(joint, push if hits % 2 == 1 else -push, 26.0 + 5.0 * float((hits * 3) % 4), 1.0)
	if hits == STRANDS - 1:
		stage.freeze(0.05, SLOW.x, SLOW.y)
	if CRIES.has(hits):
		if stage.voice != null:
			stage.voice.shatter(stage.feet() + Vector2(0.0, -30.0))
		stage.silence()
		_tell("end_cry%d" % hits, str(CRIES[hits][0]), float(CRIES[hits][1]))
	if CHEER.has(hits):
		_call(str(CHEER[hits]), 1.5)

# 찢어진 자리를 지금 남은 가닥의 수대로 그린다. 속의 빛은 옮겨 가는 옛 VEIL 의 것이다.
func _bare_strands() -> void:
	_whole.visible = false
	_cord.visible = true
	if _joint == null:
		return
	_joint.visible = true
	BakedDevice.new().part("burst_%d" % (STRANDS - 1 - hits), AT + Vector2(0.0, -CROWN - SPLIT * 0.5), {"turn": PI * 0.5, "own": FinalWork.VIOLET}).into(_joint)

# 끊긴 가닥 하나가 튀어 나가 제 무게로 떨어진다.
func _shed(from: Vector2, way: float, long: float, push: float) -> void:
	if _joint == null:
		return
	add_child(Shred.of(from, Vector2(way * 0.7, -0.7), long, Vector2(way * 210.0, -230.0) * push))

func _on_cut() -> void:
	done = true
	stage.apart = false
	_after = 0.0
	if stage.voice != null:
		stage.voice.shatter(stage.feet() + Vector2(0.0, -30.0), 1.4)
	stage.silence()                          # 하던 말이 케이블과 함께 끊긴다
	stage.host.subtitles.taken = 0.0         # 돌아온 VEIL 의 첫마디부터는 다시 온전히 하늘색이다
	stage.boss.hp = 0
	stage.bar.visible = false                # 화면의 표시가 돌아올 때 보스의 체력 막대는 돌아오지 않는다
	var push: float = signf(AT.x - stage.feet().x)
	stage.freeze(0.10, 0.4, 0.5)
	_cord.snap(push)
	if _joint != null:                       # 위쪽은 찢어진 끝으로 매달려 흔들리고, 아래쪽은 가닥이 흩어져 떨어진다
		_joint.queue_free()
		_joint = null
		_torn = BakedDevice.blank(self, 0, "Torn")
		for k in 5:
			var side: float = -1.0 if k % 2 == 0 else 1.0
			add_child(Shred.of(AT + Vector2(3.0 * side, -CROWN - 8.0), Vector2(0.35 * side, -1.0), 24.0 + 6.0 * float(k % 3), Vector2(side * (60.0 + 45.0 * float(k)), -250.0 + 30.0 * float(k))))
	Fx.spark_shower(stage.host, AT + Vector2(0.0, -CROWN), 1.4, FinalWork.VIOLET)
	Fx.shockwave(stage.host, AT + Vector2(0.0, -46.0), 160.0, FinalWork.CYAN)
	SfxPlayer.play("last_thread")
	if not await stage.rest(1.5):            # 아무도 말하지 않는 틈
		return
	_back()
	stage.light_up(2.6)
	SfxPlayer.play("veil_take", -4.0, 1.0, "lights_back")      # 방의 불은 VEIL 이 되찾아 켠다. 장치를 이어받을 때와 같은 소리다
	# 첫 교신과 비슷한 말로 돌아온다. 끊겨 있던 동안의 일을 VEIL 은 모르고, 요원은 대답하지 않는다.
	stage.say("end_back", "들리세요, 요원? 다시 연결됐습니다.", 2.6)
	if not await stage.rest(3.4):
		return
	stage.say("end_asked", "제가 끊겨 있는 동안 저쪽이 뭐라고 했어요?", 3.2)
	stage.over()
	if not await stage.rest(4.8) or stage.host.goal_reached:      # 그새 방을 나갔으면 하지 않는다. 정산 화면 밑에 뜬다
		return
	stage.say("end_never_mind", "...아니에요. 말씀 안 하셔도 돼요.", 2.4)

# 물들었던 화면이 VEIL 의 빛깔로 돌아온다.
func _back() -> void:
	create_tween().tween_method(_dye, minf(moved / MOVE, 1.0), 0.0, 0.7)

# 다 옮겨 갔다. 두건은 빈 껍데기가 되어 내려앉고, 화면의 표시가 돌아오며 옛 VEIL 이 VEIL 의 이름으로 말한다.
func _on_taken() -> void:
	taken = true
	done = true
	stage.apart = false
	_dye(1.0)
	_after = 0.0
	_knot.loose()
	stage.silence()
	stage.agent().clear_protect = true
	_cord.paint(FinalWork.VIOLET)
	_whole.paint(FinalWork.VIOLET)
	if _stain != null:                       # 두건이 떨어져 나가면 거기 꽂혀 있던 커넥터가 드러난다
		BakedDevice.new().part("cable_socket", AT + Vector2(0.0, 3.0 - CROWN), {"turn": PI * 0.5}).commit(self, 0, "Plug")
	if not await stage.rest(1.8):
		return
	stage.bar.visible = false                # 몸을 버리고 나갔다. 쏠 것이 없다
	stage.host.hud.face.take()
	stage.host.hud.trust_mark.visible = false
	for one: Array in HELLO:
		stage.host.subtitles._show_rival_subtitle(str(one[0]), float(one[1]), UiKit.PRIOR_TAKEN)
		if not await stage.rest(float(one[1]) + 0.5):
			return
	stage.replaced()

# 보랏빛이 꽂힌 자리에서 위로 오른다. 천장에 닿으면 다 옮긴 것이다. 가닥이 끊기면 밀려 내려왔다가 다시 오르고, 다 끊기면 곧 사그라진다.
# 맨 앞이 가장 밝고(flow.w), 하늘빛은 그 위쪽에만 남는다.
func _lay_stain(delta: float) -> void:
	_seen = lerpf(_seen, 1.0 if taken else moved / MOVE, 1.0 - exp(-9.0 * delta))
	_stain.visible = plugged and _seen > 0.002 and (taken or not done)
	if not _stain.visible:
		return
	var up: float = _seen * (AT.y - CROWN + 30.0)
	_whole.eaten = up
	_cord.eaten = maxf(up - SPLIT, 0.0)
	_stain_flow.set_shader_parameter("flow", Vector4(fmod(t * CutCable.PACE * 0.8, CutCable.GAP), 1.0, 1.0, 1.0))
	_stain_flow.set_shader_parameter("flow_span", Vector2(-1000000.0, up))

func _process(delta: float) -> void:
	if _stain != null:
		_lay_stain(delta)
	if _torn != null:
		_lay_torn()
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

# 위에 매달린 쪽의 끝. 가닥들이 부채꼴로 벌어져 있다.
func _lay_torn() -> void:
	var n: int = _cord._rope.size()
	var tip: Vector2 = _cord._rope[n - 1]
	var along: float = (tip - _cord._rope[n - 2]).angle()
	var d := BakedDevice.new()
	for k in 5:
		var off: float = (float(k) - 2.0) * 0.30
		d.part("strand_tip", tip + Vector2.from_angle(along) * (5.0 + 2.0 * float((k * 2) % 3)) + Vector2.from_angle(along + PI * 0.5) * off * 9.0, {"turn": along + off})
	d.into(_torn)

# 끊긴 가닥 하나. 제 무게로 휘며 떨어져 바닥에 눕고, 그 자리에 남는다.
class Shred:
	extends Node2D
	const LINKS: int = 5
	const LOW: float = FinalStage.FLOOR - 2.0
	var link: float = 6.0
	var pts := PackedVector2Array()
	var was := PackedVector2Array()
	var mesh: MeshInstance2D = null
	var _lying: float = 0.0

	static func of(from: Vector2, way: Vector2, long: float, v: Vector2) -> Shred:
		var s := Shred.new()
		s.link = long / float(LINKS)
		for i in LINKS + 1:
			var p: Vector2 = from
			if i > 0:                                # 튀어 나올 때 이미 휘어 있다
				p = s.pts[i - 1] + way.normalized().rotated(0.42 * float(i) * signf(way.x)) * s.link
			s.pts.append(p)
			s.was.append(p - v * (0.7 + 0.6 * float(i) / float(LINKS)) / float(Engine.physics_ticks_per_second))      # 끝이 더 빨라 돌며 떨어진다
		return s

	func _ready() -> void:
		mesh = BakedDevice.blank(self, 0, "Shred")
		_lay()

	func _physics_process(delta: float) -> void:
		if _lying > 0.4:
			return
		var most: float = 0.0
		for i in pts.size():
			var p: Vector2 = pts[i]
			pts[i] += (p - was[i]) * 0.992 + Vector2(0.0, 1500.0) * delta * delta
			was[i] = p
		for n in 6:
			for i in range(1, pts.size()):
				_part(i - 1, i, link, link)
			for i in range(2, pts.size()):           # 구리 가닥은 뻣뻣해서 접히지 않는다
				_part(i - 2, i, link * 1.60, link * 1.96)
			for i in pts.size():
				if pts[i].y > LOW:
					pts[i].y = LOW
					was[i].x = lerpf(was[i].x, pts[i].x, 0.35)
		for i in pts.size():
			most = maxf(most, pts[i].distance_to(was[i]))
		_lying = _lying + delta if most < 0.30 else 0.0
		_lay()

	func _part(a: int, b: int, least: float, far: float) -> void:
		var d: Vector2 = pts[b] - pts[a]
		var l: float = maxf(d.length(), 0.01)
		var off: Vector2 = d / l * (l - clampf(l, least, far)) * 0.5
		pts[a] += off
		pts[b] -= off

	func _lay() -> void:
		var n: int = pts.size()
		BakedDevice.new().ribbon("strand", pts).part("strand_tip", pts[n - 1], {"turn": (pts[n - 1] - pts[n - 2]).angle()}).into(mesh)
