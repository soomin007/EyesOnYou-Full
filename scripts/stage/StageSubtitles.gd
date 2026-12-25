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
var _talk_layer: CanvasLayer = null
var _talk: TalkBox = null

# 자막은 바닥 선 아래 가운데에 둔다. 요원을 보는 눈 가까이라 놓치지 않고, 발밑의 띠라 움직임을 가리지 않는다.
# 맵 전체가 한 화면에 담기는 방(카메라 고정)과 도전 방은 바닥의 함정까지 봐야 해서 위쪽에 둔다(2026-08-15 보고).
# 폰에서는 고정된 방도 바닥을 단추 위로 올려 보여 주므로(Stage.view_lift) 다른 방처럼 아래에 둔다.
func _ensure_talk() -> void:
	if _talk != null and is_instance_valid(_talk):
		return
	_talk_layer = CanvasLayer.new()
	_talk_layer.layer = 20
	host.add_child(_talk_layer)
	var whole: bool = host._camera_mode == "FIXED" and not low and not OrientationGuard.is_touch_device()
	if whole or host.challenge.challenge_active or GameState.current_route_challenge:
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
func _show_veil_subtitle(message: String, duration: float, _plain_prefix: bool = false, fast_in: bool = false) -> void:
	if not host.is_inside_tree():
		return   # 방을 떠난 뒤에 도착한 말
	SfxPlayer.play("veil_subtitle_in")
	_ensure_talk()
	# 14-1 가짜 클리어 이후(라이벌이 렌더를 쥔 구간) · 내 VEIL 의 말은 치는 도중에 끊긴다.
	# 온전한 문장은 보라색(라이벌)만 나온다(사용자 2026-08-14). 정보 전달은 시각 tell이 담당.
	VeilFace.blink()
	var choked: bool = host.rival_director != null and host.rival_director._rival_phase >= 2 and not host.goal_reached
	_talk.say("VEIL", message, minf(duration, 1.4) if choked else duration, 0.12 if fast_in else 0.3, choked)

# §7 라이벌 VEIL 자막 · 내 VEIL(시안)과 색과 테두리로 가른다. 아직 정체를 모르므로 이름은 "?" 다.
# 말할 때마다 화면을 번쩍이지 않는다(사용자 2026-08-14 2차). 글리치는 구조 비트(P2 진입, 가짜 클리어 찢김)에만 쓴다.
func _show_rival_subtitle(message: String, duration: float) -> void:
	if not host.is_inside_tree():
		return
	SfxPlayer.play("veil_subtitle_in")
	_ensure_talk()
	_talk.say("?", message, duration, 0.35)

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
