class_name StageSubtitles
extends StageModule
# 화면에 뜨는 말: VEIL 과 라이벌의 자막, 세계를 멈추는 대화 창(StoryDialogue), 보스 경보, 웨이브 배너.
# 문구는 부르는 쪽이나 VeilDialogue 에 있고, 여기는 보여 주는 방법(자리, 차례, 머무는 시간)만 맡는다.
# 모양은 TalkLine(자막 한 덩이), TalkBox(자막이 놓이는 자리), AlertPlate(위 가운데의 큰 말)가 그린다.
#
# - 화면 층은 자막 20, 위 가운데 띠 24. 클리어 페이드(38)보다 아래라 페이드가 시작된 뒤의 자막은 가려진다.
#   그때 보여야 하는 말은 StageClear 의 정산 배너(39)에 얹는다.

const TOP_Y: float = 104.0

var low: bool = false              # 한 화면에 담기는 방이어도 바닥 밑이 넉넉하면 아래에 둔다. 위쪽에 큰 보스가 있는 방이 쓴다. 첫 말보다 먼저 정한다
# 0 이상이면 VEIL 의 글씨도 이름처럼 하늘색으로 적고, 그 몫만큼의 글자가 하나씩 보라색으로 넘어간다. 옛 VEIL 이 VEIL 의 자리로 옮겨 오는 장면(FinalClose)이 쓴다.
# 보통 때의 흰 글씨에는 보랏빛이 조금만 섞여도 처음부터 옛 VEIL 의 말처럼 보였다(2026-12-31 지적).
var taken: float = -1.0
var _talk_layer: CanvasLayer = null
var _talk: TalkBox = null

# ─── 차례를 기다리는 말 ───
# VEIL 이 하려는 말은 tell 에 맡긴다. 네 가지를 지킨다. 전에는 말이 시계와 자리에만 묶여 있어서, 드론이 없는 화면에서 드론을 설명하고
# 이미 부서진 장치를 부수라고 했다(2026-12-26, 처음 보는 눈의 검토 네 편이 모두 첫째로 꼽았다).
#  - 가리키는 것이 화면에 들어온 다음에 말한다. 그 전에 사라지면 말하지 않는다.
#  - 앞의 말을 읽을 시간이 지난 다음에 말한다. 가리키는 것이 없는 말은 너무 오래 기다리면 버린다.
#  - 말하는 동안 VEIL 의 실이 그것에 닿는다. 실은 다음 말이 나오면 거둔다.
#  - 그것이 사라지면 말도 걷는다. 막 뜬 말은 읽을 만큼은 보인 뒤에 걷는다.
# 지금 당장 해야 하는 말(보스전의 콜, 들켰다는 말)만 _show_veil_subtitle 로 바로 한다.
const PATIENCE: float = 8.0        # 가리키는 것이 없는 말이 차례를 기다리는 한도(초)
const HURRY: float = 0.75
const SLACK: float = 1.2           # 먼저 할 말도 앞의 말을 읽을 틈을 기다리므로, 그만큼은 늦어도 버리지 않는다
const SETTLE: float = 0.7          # 방에 들어서고 이만큼은 둘러볼 틈을 준다. 무엇을 가리키는 말은 그 뒤에 한다
const EDGE: float = 34.0           # 화면 끝에서 이만큼 안쪽에 들어와야 보이는 것으로 친다
const KINDS: Dictionary = {        # 말이 가리키는 장치의 이름과 그 장치들이 든 그룹
	"turret": "bullet_trap", "wire": "laser_tripwire", "steam": "steam_vent", "drip": "condensate_drip", "belt": "conveyor_belt",
	"jet": "discharge_jet", "arc": "electric_arc", "light": "searchlight", "signal": "train_hazard", "lift": "moving_platform", "lever": "lever", "weight": "cut_load",
	"box": "cut_box", "floor": "cut_arc",
}
var _waiting: Array[Dictionary] = []
var _told: Dictionary = {}         # 지금 떠 있는 말. line 은 자막 한 덩이, who 는 가리키는 것
var _seek: Dictionary = {}         # 이미 하고 있는 말이 가리킬 것이 화면에 들어오면 그때 실을 뻗는다(방에 들어서며 하는 첫 말)
var _clock: float = 0.0

# 자막은 바닥 선 아래 가운데에 둔다. 요원을 보는 눈 가까이라 놓치지 않고, 발밑의 띠라 움직임을 가리지 않는다.
# 맵 전체가 한 화면에 담기는 방(카메라 고정)은 바닥의 함정까지 봐야 해서 위쪽에 둔다(2026-08-15 보고).
# 폰에서는 고정된 방도 바닥을 단추 위로 올려 보여 주므로(Stage.view_lift) 다른 방처럼 아래에 둔다.
func _ensure_talk() -> void:
	if _talk != null and is_instance_valid(_talk):
		return
	_talk_layer = CanvasLayer.new()
	_talk_layer.layer = 20
	host.add_child(_talk_layer)
	var whole: bool = host._camera_mode == "FIXED" and not low and not OrientationGuard.is_touch_device()
	if whole:
		_talk = TalkBox.top(TOP_Y)
	else:
		_talk = TalkBox.bottom()
		_talk.floor_y = _floor_on_screen
		_talk.lift = 40.0 if host.hud.keys_shown() else 0.0
	_talk_layer.add_child(_talk)

# 위아래에 검은 띠가 걸리는 장면(보스의 등장)에서는 자막을 띠보다 앞에, 아래 띠 속에 놓는다. 그대로 두면 띠에 반쯤 가린다.
func band(on: bool) -> void:
	_ensure_talk()
	_talk_layer.layer = 31 if on else 20
	_talk.in_band = on
	_talk._place()

func _floor_on_screen() -> float:
	var x: float = host.player.global_position.x if is_instance_valid(host.player) else 0.0
	return (host.get_viewport().get_canvas_transform() * Vector2(0.0, MapData.floor_top(host._map_data, x))).y

# 자막창을 흔들거나 지직거리게 하지 않는다(2026-08-14 2차: 잠깐의 떨림조차 "글씨를 읽을 수 없다" 반려).
func _show_veil_subtitle(message: String, duration: float, _plain_prefix: bool = false, fast_in: bool = false, most_px: int = 0) -> void:
	if not host.is_inside_tree() or host.outage.cut_off():
		return   # 방을 떠난 뒤에 도착한 말이거나, 교신이 끊긴 방이다
	host.veil_beats.let_go()
	_told = {}
	_seek = {}
	SfxPlayer.play("veil_subtitle_in")
	_ensure_talk()
	VeilFace.blink()
	var t: TalkLine = _talk.say("VEIL", message, duration, 0.12 if fast_in else 0.3, false, most_px)
	if taken >= 0.0:
		t.turn(UiKit.VEIL, UiKit.RIVAL, taken)
	_told = {"line": t}

# VEIL 이 다른 말과 겹쳐 외친다. 떠 있던 다른 자막은 바로 거둔다(FinalClose).
func shout(line: String, secs: float, most_px: int = 0) -> TalkLine:
	_show_veil_subtitle(line, secs, false, true, most_px)
	return _told.get("line", null) as TalkLine

# 옛 VEIL 의 자막. 지금의 VEIL(하늘색)과 색과 테두리로 가르고, 이름표는 정체를 밝히기 전까지 "?" 다. as_name 을 주면 그 이름으로 뜬다.
# 말할 때마다 화면을 번쩍이지 않는다(사용자 2026-08-14 2차). 글리치는 구조 비트(P2 진입, 가짜 클리어 찢김)에만 쓴다.
func _show_rival_subtitle(message: String, duration: float, as_name: String = "") -> void:
	if not host.is_inside_tree():
		return
	SfxPlayer.play("veil_subtitle_in")
	_ensure_talk()
	host.veil_beats.let_go()
	_told = {}
	_seek = {}
	_talk.say(UiKit.prior_name() if as_name == "" else as_name, message, duration, 0.35)

# 말 한 줄을 맡긴다. about 은 가리키는 것이다. 노드를 주거나, 장치의 이름(KINDS, 적의 종류, "gate", "line", "bay")을 주면 가까운 것을 찾는다.
# how: first 눈앞의 위험을 알리는 말이라 먼저 한다, reply 요원이 방금 한 일에 답하는 말이라 앞의 말이 끝나기를 기다리지 않는다, who "rival" 이면 옛 VEIL 의 말, off 실이 닿을 자리의 어긋남, wait 기다리는 한도, over 할 까닭이 없어졌는지 묻는 함수,
#      calm 둘레에 적이 없을 때만 한다, blind 앞이 보이지 않는 VEIL 도 하는 말(StageOutage), key 같은 이름의 말이 이미 줄에 있으면 더하지 않는다, then 말하는 순간에 부르는 함수
# VEIL 은 되도록 말하지 않는다(2026-12-26 "너무 열심히 알려주고, 쓸데없는 대사도 많아서"). 그래서 말마다 다음 셋 가운데 하나를 적는다.
#      topic 설명의 이름. 한 번 들은 설명은 판이 바뀌어도 다시 하지 않는다, once 한 판에 한 번만 하는 말의 이름,
#      hint 거드는 말. 가리키는 것이 화면에 든 채로 이만큼(초) 지나도 풀지 못했을 때에만 한다. 스스로 알아낸 사람은 듣지 않는다
func tell(line: String, secs: float, about: Variant = null, how: Dictionary = {}) -> void:
	var topic: String = str(how.get("topic", ""))
	var once: String = str(how.get("once", ""))
	if line == "" or GameState.knows(topic) or once in GameState.said_this_run:
		return
	if host.outage.unseen() and how.get("blind") != true:
		return   # VEIL 의 눈이 아직 돌아오지 않았다. 보고 하는 말은 하지 않는다(StageOutage)
	var key: String = str(how.get("key", topic + once))
	if key != "":
		for w in _waiting:
			if w["key"] == key:
				return
	var one: Dictionary = {"line": line, "secs": secs, "about": about, "how": how, "key": key, "at": _clock, "seen": false, "stuck": 0.0}
	var i: int = _waiting.size()
	if how.get("first") == true:            # 눈앞의 위험을 알리는 말은 다른 말보다 먼저 한다
		i = 0
		while i < _waiting.size() and (_waiting[i]["how"] as Dictionary).get("first") == true:
			i += 1
	_waiting.insert(i, one)

# 하고 있는 말이 가리킬 것을 알려 준다. 지금 화면에 있으면 바로, 말하는 동안 들어오면 그때 실을 뻗는다.
func seek(about: Variant, secs: float) -> void:
	_seek = {"about": about, "until": _clock + secs, "end": _clock + secs}

func tick(delta: float) -> void:
	_clock += delta
	if host.outage.cut_off():
		_waiting.clear()
		_seek = {}
		return
	if not _seek.is_empty():
		var at: Array = _spot(_seek["about"])
		if _clock > float(_seek["until"]):
			_seek = {}
		elif not at.is_empty() and VeilFace.seat != Vector2.INF:
			host.veil_beats._point_at(at[0], clampf(float(_seek["end"]) - _clock, 1.6, 2.8), at[1])
			_seek = {}
	_fold()
	if _waiting.is_empty():
		return
	for i in range(_waiting.size() - 1, -1, -1):
		var one: Dictionary = _waiting[i]
		if _too_late(one):
			_waiting.remove_at(i)
		elif (one["how"] as Dictionary).has("hint") and (one["about"] == null or not _spot(one["about"]).is_empty()):
			one["stuck"] = float(one["stuck"]) + delta
	for i in _waiting.size():
		var w: Dictionary = _waiting[i]
		var how: Dictionary = w["how"]
		if w["about"] != null and _clock < SETTLE:
			continue
		if wait_left(how.get("first") == true, how.get("reply") == true) > 0.0:
			continue
		if float(w["stuck"]) < float(how.get("hint", 0.0)) or (how.get("calm") == true and not _calm()):
			continue
		var spot: Array = []
		if w["about"] != null:
			spot = _spot(w["about"])
			if spot.is_empty():
				continue
		_waiting.remove_at(i)
		GameState.learn(str(how.get("topic", "")))
		if how.has("once"):
			GameState.said_this_run.append(str(how["once"]))
		if how.get("who") == "rival":
			_show_rival_subtitle(w["line"], w["secs"])
		else:
			_show_veil_subtitle(w["line"], w["secs"])
			if not spot.is_empty():
				_told["who"] = spot[0]
				host.veil_beats._point_at(spot[0], clampf(float(w["secs"]) * 0.7, 1.6, 2.8), spot[1] + (how.get("off", Vector2.ZERO) as Vector2))
			_told["over"] = how.get("over", Callable())
		if how.has("then"):
			(how["then"] as Callable).call()
		return

# 앞의 말을 읽는 데 남은 시간. 눈앞의 위험을 알리는 말(rush)은 앞의 말을 빨리 읽는 사람이 다 읽었을 때 나온다(1초에 16글자). 앞의 말은 그때 걷힌다.
# 요원이 방금 한 일에 답하는 말(reply)은 더 기다리지 않는다. 늦으면 이미 눈으로 본 일을 말하게 된다.
func wait_left(rush: bool, reply: bool = false) -> float:
	if _talk == null or not is_instance_valid(_talk):
		return 0.0
	var top: TalkLine = _talk.newest()
	if top == null:
		return 0.0
	var due: float = top.due
	if reply:
		due = minf(due, TalkLine.MIN_SHOWN)
	elif rush:
		due = minf(due, maxf(1.8, due * HURRY))
	return maxf(0.0, due - top.age)

func _too_late(w: Dictionary) -> bool:
	var how: Dictionary = w["how"]
	if how.get("over") is Callable and (how["over"] as Callable).is_valid() and (how["over"] as Callable).call():
		return true
	var late: float = _clock - float(w["at"]) - (SLACK if how.get("first") == true else 0.0)
	if w["about"] is String:
		return how.has("wait") and late > float(how["wait"])
	if w["about"] != null:
		if _spent(w["about"]):
			return true
		if _in_view((w["about"] as Node2D).global_position):
			w["seen"] = true
		return w["seen"] and not _in_view((w["about"] as Node2D).global_position)      # 이미 지나쳤다
	return late > float(how.get("wait", PATIENCE))

# 가리키던 것이 사라졌으면 말을 걷는다.
func _fold() -> void:
	var line: TalkLine = _told.get("line") as TalkLine if is_instance_valid(_told.get("line")) else null
	if line == null or line.gone or line.receding:
		return
	var over: bool = _told.has("who") and _spent(_told["who"])
	if not over and _told.get("over") is Callable and (_told["over"] as Callable).is_valid():
		over = (_told["over"] as Callable).call()
	if over and line.age >= minf(line.due, 2.2):
		line.leave(0.35)
		host.veil_beats.let_go()

# 이미 죽었거나 부서졌거나 다 쓴 것인가.
static func _spent(who: Variant) -> bool:
	if not is_instance_valid(who) or (who as Node).is_queued_for_deletion() or who.get("dead") == true:
		return true
	return who.get("done") == true or (who is LeverInteractable and (who as LeverInteractable).active)      # done 은 이미 끊은 배전함

# 말이 가리키는 것이 화면에 있으면 [노드, 실이 닿을 자리의 어긋남] 을 준다. 없으면 빈 배열이다.
func _spot(about: Variant) -> Array:
	if about is Node2D:
		return [about, Vector2.ZERO] if not _spent(about) and _in_view((about as Node2D).global_position) else []
	if not about is String or not is_instance_valid(host.player):
		return []
	var me: Vector2 = host.player.global_position
	var best: Array = []
	var near: float = INF
	for c in _candidates(about, me):
		var at: Vector2 = (c[0] as Node2D).global_position + (c[1] as Vector2)
		if _in_view(at) and at.distance_to(me) < near:
			near = at.distance_to(me)
			best = c
	return best

func _candidates(kind: String, me: Vector2) -> Array:
	var out: Array = []
	match kind:
		"gate":
			var door: Node2D = host.mid_gate.door()
			if door != null:
				out.append([door, Vector2(0.0, 150.0)])
		"line":
			out.append_array(host.mid_gate.line_ends())
		"bay":
			for x in host.terrain._hide_niche_xs:
				out.append([host, Vector2(float(x), host.GROUND_Y - 60.0)])
		_:
			for n in host.get_tree().get_nodes_in_group(str(KINDS.get(kind, "enemy"))):
				var one := n as Node2D
				if one == null or _spent(one):
					continue
				if KINDS.has(kind):
					out.append([one, _touch(one, me)])
				elif one is Enemy and ((one as Enemy).behavior.id == kind or (kind == "fake" and (one as Enemy).is_disguised())):
					out.append([one, Vector2.ZERO])
	return out

# 장치마다 자리(position)가 뜻하는 곳이 달라, 실이 그림에 닿게 고친다.
func _touch(one: Node2D, me: Vector2) -> Vector2:
	if one is ConveyorBelt:
		var belt := one as ConveyorBelt
		return Vector2(clampf(me.x + 150.0, belt.x1 + 30.0, belt.x2 - 30.0), belt.ground_y) - one.global_position
	if one is CondensateDrip:
		return Vector2(0.0, (one as CondensateDrip).src_y)
	if one is ElectricArc:
		var arc := one as ElectricArc
		return Vector2(clampf(me.x + 120.0 - arc.global_position.x, -arc.half + 20.0, arc.half - 20.0), 0.0)
	if one is LaserTripwire:
		return (one as LaserTripwire).direction * (one as LaserTripwire).length * 0.5
	if one is DischargeJet:
		return Vector2(0.0, -40.0)
	if one is TrainHazard:
		var lamp: Vector2 = (one as TrainHazard).signal_near(me.x)
		return lamp - one.global_position
	return Vector2.ZERO

func _in_view(at: Vector2) -> bool:
	var p: Vector2 = host.get_viewport().get_canvas_transform() * at
	return host.get_viewport().get_visible_rect().grow(-EDGE).has_point(p)

# 둘레에 살아 있는 적이 없는가.
func _calm() -> bool:
	for n in host.get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e != null and not e.dead and e.global_position.distance_to(host.player.global_position) < 900.0:
			return false
	return true

# 하던 말을 거둔다. 말이 가리키던 것이 사라졌을 때 쓴다.
func hush() -> void:
	if not is_instance_valid(_talk):
		return
	for c in _talk.get_children():
		if c is TalkLine and not (c as TalkLine).gone:
			(c as TalkLine).leave(0.15)

# 화면에 떠있는 모든 자막 일괄 폐기. ARCTURUS 문서 진입처럼 화면을 깨끗이 비워야
# 하는 상황에서 호출. paused 동안 멈춘 fade-out이 outro 자막 위에 잔재로 남는 문제
# 차단(사용자 보고).
func _purge_subtitles() -> void:
	_waiting.clear()
	_told = {}
	_seek = {}
	if _talk_layer != null and is_instance_valid(_talk_layer):
		_talk_layer.queue_free()
	_talk_layer = null
	_talk = null

# 컷씬 대사(2026-08-23 사용자: "스토리용 대사는 온전히 집중할 환경") · 세계 일시정지 +
# 한 줄씩 진행 + 건너뛰기. 구조/스토리 비트 전용(전투 중 콜아웃·조언은 기존 자막 유지).
# lines = [{who: "rival"/"veil", text}]. 이미 컷씬이 떠 있으면 그 뒤에 줄을 잇는다(중복 정지 방지).
# 요원이 쓰러진 뒤에는 열지 않는다. 사망 화면을 덮고, 넘기는 순간 그 뒤에서 세계가 다시 움직인다.
func _play_story_dialogue(lines: Array, on_done: Callable = Callable(), showcase: Control = null) -> void:
	if not host.is_inside_tree() or host._death_beat_active:
		if showcase != null:
			showcase.queue_free()
		return
	if StoryDialogue.active != null and is_instance_valid(StoryDialogue.active):
		StoryDialogue.active.append_lines(lines)
		if on_done.is_valid():
			StoryDialogue.active.finished.connect(on_done, CONNECT_ONE_SHOT)
		if showcase != null:
			showcase.queue_free()   # 이미 열린 컷씬에 합류 · 쇼케이스는 첫 개설자만
		return
	_purge_subtitles()   # 떠 있던 전투 자막이 컷씬 위에 겹치지 않게
	var dlg := StoryDialogue.new()
	dlg.open(lines)
	dlg.showcase = showcase
	dlg.finished.connect(host.hud.cinema.bind(false), CONNECT_ONE_SHOT)
	if on_done.is_valid():
		dlg.finished.connect(on_done, CONNECT_ONE_SHOT)
	host.add_child(dlg)
	host.hud.cinema(true)

# 보스전의 큰 말 · 자막보다 크고 위 가운데에 뜬다. color 는 위험한 정도(노랑에서 빨강)이고 테두리에 쓴다.
# 등장 컷씬의 경보 세 줄은 SENTINEL 이 하는 말이라 이름을 따로 받는다.
func _show_boss_alert(message: String, color: Color, duration: float, who: String = "VEIL") -> void:
	SfxPlayer.play("boss_alert_text")
	var p: AlertPlate = AlertPlate.of(message, color, who, UiKit.VEIL if who == "VEIL" else color)
	host.hud.strip.add_child(p)
	p.run(duration)

func _show_wave_banner(text: String) -> void:
	var p: AlertPlate = AlertPlate.of(text, UiKit.EDGE)
	host.hud.strip.add_child(p)
	p.run(1.2, 0.3)
