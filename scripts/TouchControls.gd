class_name TouchControls
extends CanvasLayer

# 모바일 터치 조작 오버레이 · 인게임(Stage)에 얹는 가상 버튼 패드.
#
# 동작 원리: 이 게임의 인게임 입력은 전부 폴링(Input.get_axis / is_action_pressed /
# is_action_just_pressed)이라, 가상 버튼이 Input.action_press/release만 호출하면 Player.gd를
# 고치지 않고 그대로 먹는다. (이 게임은 마우스 조준이 아니라 facing 방향 횡사격이라 조준 스틱이
# 불필요 · mobile_feasibility.md 참조.)
#
# 예외: pause는 Stage가 _unhandled_input의 *이벤트*(event.is_action_pressed("pause"))로 토글하므로
# action_press로는 안 잡힌다 → InputEventAction을 parse_input_event로 주입한다.
#
# 멀티터치: 손가락(index)별로 어떤 버튼을 누르는지 추적해 "이동하면서 점프+사격 동시"를 지원한다.
# 게이팅: DisplayServer.is_touchscreen_available()인 기기에서만 Stage가 생성한다(데스크톱 무영향).

# 바탕은 어두운 색이다. 밝은 창이나 천창 위에서도 흰 그림이 읽힌다.
const BG_COL: Color = Color(0.043, 0.055, 0.075, 0.46)
const EDGE_COL: Color = Color(0.82, 0.90, 1.0, 0.50)
const ICON_COL: Color = Color(0.94, 0.96, 1.0, 0.94)

# 동작마다 쓰는 그림과 색. 색은 HUD 의 기술 칸(StageHud)과 같다. 훈련 구역의 표지(KeySign)도 이것을 쓴다.
const LOOK: Dictionary = {
	"move_left": ["left", ICON_COL], "move_right": ["right", ICON_COL], "move_down": ["down", ICON_COL], "move_up": ["up", ICON_COL], "jump": ["jump", ICON_COL],
	"attack": ["shot", Color(1.0, 0.88, 0.45)], "dash": ["dash", Color(0.55, 0.90, 1.0)], "skill": ["burst", Color(1.0, 0.66, 0.34)],
	"pause": ["pause", ICON_COL],
}

# 버튼 상태 흐림 계수(알파 배율). 미보유=더 흐리게(비활성), 쿨다운=중간(눌러도 무시되지만 곧 준비됨).
const DIM_UNOWNED: float = 0.22
const DIM_COOLDOWN: float = 0.40
const PEEK: float = 10.0         # 적이 단추에 이만큼 가까우면 뒤에 있는 것으로 보고 그림을 옅게 한다
const PEEK_TIME: float = 0.18    # 옅어지고 돌아오는 데 걸리는 시간
const PAUSE_AT: Vector2 = Vector2(56.0, 160.0)      # HUD 오른쪽 위 판(y 16~109) 바로 아래

var hide_unowned: bool = false   # 아직 받지 않은 스킬의 버튼을 그리지 않는다. 훈련 구역에서는 스킬을 받는 순간에 나타난다
var pause_at: Vector2 = PAUSE_AT # 일시정지 단추의 자리. 화면의 오른쪽 위 모서리에서 잰다. 그 밑에 중요한 것이 놓이는 방은 put_pause 로 옮긴다

var _pad: Control = null
# 버튼 목록 · 각 항목 {action,label,center:Vector2,radius:float,slack:float}. 그림과 색은 LOOK, 이름은 그림 밑에 작게 적는다.
# slack 은 그림 바깥으로 얼마나 더 눌리는지이다. 그림은 자리를 알려 주는 표시일 뿐이라 엄지가 빗나가도 눌려야 한다.
# 좌우 단추는 그 사이에 엄지를 올려 두고 쉬는 자리가 있어야 해서 좁게 둔다.
var _buttons: Array = []
var _finger: Dictionary = {}   # 터치 index -> 누르고 있는 버튼 인덱스
var _down: Dictionary = {}     # 버튼 인덱스 -> true (시각 하이라이트용)
var _was_paused: bool = false
var _state_sig: String = ""   # 버튼 상태(vis/en/dim) 서명 · 바뀔 때만 재그리기
var _wings: Array[_Wing] = []  # 게임 그림의 왼쪽과 오른쪽에 남는 자리에 그리는 판

# 그리기 전용 자식 Control · CanvasLayer 자신은 CanvasItem이 아니라 _draw가 없어서,
# Control 하나를 두고 그 _draw에서 host._render(self)를 호출하게 한다.
class _Pad extends Control:
	var host: Object = null
	func _draw() -> void:
		if host != null and host.has_method("_render"):
			host.call("_render", self)

# 폰은 대개 16:9 보다 길어서 게임 그림의 양옆이 검게 남는다. 단추를 그림의 모서리에 맞추면 그만큼 손에서 멀어진다(2026-12-29 폰에서 직접 해 본 말).
# 그래서 남는 자리에도 단추를 그린다. 엔진은 16:9 로 맞춘 자리만 그리므로, 방에 있는 동안만 그림판을 창 크기로 넓히고 게임의 그림을 가운데로 밀어 놓는다.
# 노드가 아는 화면 크기는 1280x720 그대로라서 HUD 와 카메라는 달라지지 않는다. 그림 밖으로 비어져 나온 방은 검은 판이 덮고, 단추는 그 위에 그린다.
class _Wing extends Control:
	var pad: _Pad = null

	func _init(host: Object) -> void:
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		pad = _Pad.new()
		pad.host = host
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(pad)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)

	func lay(area: Rect2) -> void:
		position = area.position
		size = area.size
		pad.position = -area.position
		pad.size = area.size
		queue_redraw()

func _ready() -> void:
	# paused(레벨업·일시정지) 중에도 _process로 가시성을 끄려면 ALWAYS여야 한다. 대신 _input은
	# paused/portrait면 직접 가드해 게임에 입력이 새지 않게 한다.
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 19   # 암전(12, 17)과 비네트(18) 위. 시야가 좁아진 방에서 단추까지 어두워지면 어디를 누를지 알 수 없다
	_pad = _Pad.new()
	_pad.host = self
	_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE  # gui_input을 가로채지 않게 · 입력은 _input에서 직접 처리
	add_child(_pad)
	_build_buttons()
	_fit()
	# CanvasLayer 자식 Control은 anchor로 화면 크기를 못 받는다(known_issues) → 직접 맞추고
	# 해상도/방향 변경 시 재배치.
	get_viewport().size_changed.connect(_fit)

func _build_buttons() -> void:
	_buttons = [
		{"action": "move_left",  "label": "",   "radius": 58.0, "slack": 10.0, "center": Vector2.ZERO},
		{"action": "move_right", "label": "",   "radius": 58.0, "slack": 10.0, "center": Vector2.ZERO},
		{"action": "move_down",  "label": "",   "radius": 44.0, "slack": 8.0, "center": Vector2.ZERO},
		{"action": "attack",     "label": "사격", "radius": 62.0, "slack": 30.0, "center": Vector2.ZERO},
		{"action": "jump",       "label": "점프", "radius": 56.0, "slack": 30.0, "center": Vector2.ZERO},
		{"action": "dash",       "label": "대시", "radius": 45.0, "slack": 30.0, "center": Vector2.ZERO},
		{"action": "skill",      "label": "스킬", "radius": 45.0, "slack": 30.0, "center": Vector2.ZERO},
		{"action": "pause",      "label": "",   "radius": 40.0, "slack": 12.0, "center": Vector2.ZERO},
	]

func _fit() -> void:
	if not is_inside_tree():
		return   # 장면이 바뀌는 순간에는 화면 배율이 먼저 달라지고, 그때 이 패드는 이미 트리에서 떨어져 있다
	var vs: Vector2 = get_viewport().get_visible_rect().size
	if _pad != null:
		_pad.position = Vector2.ZERO
		_pad.size = vs
	var side: float = _spread(vs)
	_layout(vs, side)
	_redraw()

# 그림 양옆에 남는 폭을 게임의 눈금으로 돌려주고, 쓸 만큼 남으면 그 자리에 판을 편다.
const WING_MIN: float = 40.0
var _bars: CanvasLayer = null        # 검은 판과 그 위의 단추. 방의 어떤 그림보다도 위다
var _win: Vector2i = Vector2i.ZERO   # 마지막으로 맞춘 창의 크기
var _wide: bool = false              # 그림판을 넓혀 두었는가

func _spread(vs: Vector2) -> float:
	_win = get_window().size
	var k: float = minf(float(_win.x) / vs.x, float(_win.y) / vs.y)
	var side: float = (float(_win.x) - vs.x * k) * 0.5 / maxf(k, 0.001)
	if side < WING_MIN or not OrientationGuard.is_touch_device():
		for w in _wings:
			w.visible = false
		_widen.call_deferred(false)
		return 0.0
	if _wings.is_empty():
		_bars = CanvasLayer.new()
		_bars.layer = 126
		add_child(_bars)
		for i in 2:
			var w := _Wing.new(self)
			w.pad.visible = _pad.visible
			_wings.append(w)
			_bars.add_child(w)
	# 화소에 맞지 않는 가장자리로 방이 한 줄 비치지 않게 바깥으로 조금 더 편다
	_wings[0].lay(Rect2(-side - 2.0, 0.0, side + 2.0, vs.y))
	_wings[1].lay(Rect2(vs.x, 0.0, side + 2.0, vs.y))
	for w in _wings:
		w.visible = true
	_widen.call_deferred(true)      # 엔진이 이번 크기 변경을 다 마친 다음에 덮어쓴다
	return side

func _widen(on: bool) -> void:
	var root: Window = get_tree().root if is_inside_tree() else null
	if root == null or (not on and not _wide):
		return
	_wide = on
	var fit: Transform2D = root.get_final_transform()                  # 엔진이 16:9 로 맞춘 배율과, 옆에 남긴 폭(화소)
	var area: Vector2 = root.get_visible_rect().size * Vector2(fit.x.x, fit.y.y)
	var full: Rect2 = Rect2(Vector2.ZERO, Vector2(root.size)) if on else Rect2(fit.origin, area.round())
	var id: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_size(id, int(full.size.x), int(full.size.y))
	RenderingServer.viewport_attach_to_screen(id, full)
	RenderingServer.viewport_set_global_canvas_transform(id, Transform2D(fit.x, fit.y, fit.origin if on else Vector2.ZERO))

func _redraw() -> void:
	if _pad != null:
		_pad.queue_redraw()
	for w in _wings:
		w.pad.queue_redraw()

# 코너 기준 배치 · 화면 폭/높이에 맞춰 매 _fit마다 다시 계산(폰 비율이 1280x720보다 넓어도 코너에 붙음).
# side 는 그림 옆에 남는 폭이다. 단추는 그림이 아니라 화면의 끝에서 잰다.
func _layout(vs: Vector2, side: float) -> void:
	var w: float = vs.x + side
	var l: float = -side
	var h: float = vs.y
	# 좌하단 = 이동 D-pad(왼손). 좌우 나란히 + '아래'(▼)는 그 밑 중앙 · 아이콘 방향과 위치를 일치시켜
	# "아래인데 위에 있어 어색"을 해소. 손가락 기본 위치(버튼 사이 빈 공간)에 맞게 안쪽으로 모음.
	_set_center("move_left",  Vector2(l + 140.0, h - 128.0))
	_set_center("move_right", Vector2(l + 296.0, h - 128.0))
	_set_center("move_down",  Vector2(l + 218.0, h - 52.0))
	# 우하단 = 액션(오른손). 옆으로 긴 방은 바닥이 화면 아래에서 216 위에 있다. 단추가 그 선보다 높으면 오른쪽에서
	# 다가오는 적이 단추 뒤로 들어가 보이지 않는다. 그래서 네 단추를 모두 그 선 아래에 두 줄로 모은다.
	_set_center("attack", Vector2(w - 112.0, h - 98.0))
	_set_center("jump",   Vector2(w - 252.0, h - 80.0))
	_set_center("dash",   Vector2(w - 198.0, h - 180.0))
	_set_center("skill",  Vector2(w - 316.0, h - 176.0))
	# 옆이 넉넉히 남으면 일시정지도 그림 밖으로 뺀다. 그 자리에는 가릴 것이 없으므로 방마다 옮기지 않는다.
	_set_center("pause", Vector2(vs.x + side * 0.5, 62.0) if side > 96.0 else Vector2(vs.x - pause_at.x, pause_at.y))

func put_pause(at: Vector2) -> void:
	pause_at = at
	_fit()

func _set_center(action: String, c: Vector2) -> void:
	for i in _buttons.size():
		var b: Dictionary = _buttons[i]
		if b["action"] == action:
			b["center"] = c
			return

func _input(event: InputEvent) -> void:
	# 세로(조작 불가 안내 중) 또는 일시정지 중엔 터치를 게임으로 흘리지 않는다.
	if OrientationGuard.is_portrait() or get_tree().paused:
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_finger_down(t.index, t.position)
		else:
			_finger_up(t.index)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		_finger_move(d.index, d.position)

# 위치에 해당하는 버튼 인덱스(없으면 -1). 그림의 테두리에서 slack 만큼 벗어나도 누른 것으로 치고, 겹치면 테두리가 더 가까운 쪽이다.
func _button_at(pos: Vector2) -> int:
	var best: int = -1
	var best_d: float = 1.0e20
	for i in _buttons.size():
		var b: Dictionary = _buttons[i]
		# 숨김/비활성(전투차단·미보유) 버튼은 터치를 받지 않는다 · 헛눌림/유령 하이라이트 방지.
		if not bool(b.get("vis", true)) or not bool(b.get("en", true)):
			continue
		var c: Vector2 = b["center"]
		var past: float = pos.distance_to(c) - float(b["radius"])
		if past <= float(b["slack"]) and past < best_d:
			best_d = past
			best = i
	return best

func _finger_down(index: int, pos: Vector2) -> void:
	var bi: int = _button_at(pos)
	if bi < 0:
		return
	_finger[index] = bi
	_activate(bi, true)

func _finger_move(index: int, pos: Vector2) -> void:
	var cur: int = int(_finger.get(index, -1))
	var bi: int = _button_at(pos)
	if bi == cur:
		return
	# 손가락이 다른 버튼(또는 밖)으로 옮겨감 · 이전 해제 후 새 버튼 활성(좌↔우 슬라이드에 유용).
	if cur >= 0:
		_activate(cur, false)
		_finger.erase(index)
	if bi >= 0:
		_finger[index] = bi
		_activate(bi, true)

func _finger_up(index: int) -> void:
	var cur: int = int(_finger.get(index, -1))
	if cur >= 0:
		_activate(cur, false)
	_finger.erase(index)

func _activate(bi: int, on: bool) -> void:
	var b: Dictionary = _buttons[bi]
	var action: String = b["action"]
	if on:
		_down[bi] = true
	else:
		_down.erase(bi)
	if action == "pause":
		# Stage는 이벤트로 pause를 토글하므로 합성 InputEventAction을 주입.
		var ev := InputEventAction.new()
		ev.action = "pause"
		ev.pressed = on
		Input.parse_input_event(ev)
	elif on:
		Input.action_press(action)
	else:
		Input.action_release(action)
	_redraw()

func _process(delta: float) -> void:
	if get_window().size != _win:
		_fit()                 # 폭만 달라지면 엔진이 크기가 바뀌었다고 알리지 않는다
	var p: bool = get_tree().paused
	if p != _was_paused:
		_was_paused = p
		if p:
			_release_all()  # 일시정지 진입 시 눌린 채로 멈춘 액션이 carry되지 않게
		if _pad != null:
			_pad.visible = not p
		for w in _wings:
			w.pad.visible = not p
	# 보일 때만 버튼 상태(쿨다운/미보유/전투차단) 갱신 · 바뀌면 재그리기.
	if not p:
		_peek(delta)
		_update_states()

# 위아래로 긴 방에서는 적이 단추 뒤에 설 수 있다. 그 단추만 그림을 옅게 해서 뒤가 보이게 한다. 누르는 자리는 그대로다.
func _peek(delta: float) -> void:
	var at: Array[Vector2] = []
	for e in get_tree().get_nodes_in_group("enemy"):
		var body: Node2D = e as Node2D
		if body != null and body.is_visible_in_tree():
			at.append(body.get_global_transform_with_canvas().origin)
	for i in _buttons.size():
		var b: Dictionary = _buttons[i]
		var c: Vector2 = b["center"]
		var near: float = float(b["radius"]) + PEEK
		var hid: bool = false
		for p in at:
			hid = hid or p.distance_squared_to(c) < near * near
		b["thin"] = move_toward(float(b.get("thin", 0.0)), 1.0 if hid else 0.0, delta / PEEK_TIME)

# dash/skill 버튼의 미보유·쿨다운·전투차단(??? 방 등)을 매 프레임 반영한다.
# 상태(vis/en/dim)는 버튼 dict에 기록해 _button_at(입력)·_draw_button(그리기)이 공유한다.
func _update_states() -> void:
	var restrict: bool = GameState.restrict_combat_input
	var has_dash: bool = GameState.has_skill("dash")
	var skill_tier: int = GameState.get_skill_tier("explosive")
	var dash_cd: float = 0.0
	var skill_cd: float = 0.0
	var charges: int = 1
	var pl: Node = get_tree().get_first_node_in_group("player")
	if pl != null and is_instance_valid(pl):
		dash_cd = float(pl.get("dash_cd"))
		skill_cd = float(pl.get("skill_cd"))
		charges = int(pl.get("skill_charges"))
	var sig: String = "night|" if NightRules.on else ""      # 방 도중에 어두워지면 스킬 단추가 손전등으로 바뀐다
	for i in _buttons.size():
		var b: Dictionary = _buttons[i]
		var action: String = b["action"]
		var vis: bool = true
		var en: bool = true
		var dim: float = 1.0
		var ready_at: float = 1.0
		match action:
			"attack":
				# 전투 차단 중(??? 방·연출)엔 사격 자체가 무의미 → 숨김.
				if restrict:
					vis = false
					en = false
			"dash":
				if restrict:
					vis = false
					en = false
				elif not has_dash:
					en = false
					dim = DIM_UNOWNED
				elif dash_cd > 0.0:
					dim = DIM_COOLDOWN
					ready_at = 1.0 - dash_cd / maxf(0.01, float(pl.call("get_dash_cd_max")))
			"skill":
				if restrict:
					vis = false
					en = false
				elif NightRules.on:
					# 손전등은 언제나 켤 수 있으므로 흐려지지 않는다. 테두리는 길게 눌러 던지는 폭발물이 차는 만큼 돈다.
					if skill_tier > 0 and skill_cd > 0.0:
						ready_at = 1.0 - skill_cd / maxf(0.01, float(pl.call("get_skill_cd_max")))
				elif skill_tier == 0:
					vis = not hide_unowned
					en = false
					dim = DIM_UNOWNED
				elif skill_cd > 0.0 or charges <= 0:
					dim = DIM_COOLDOWN
					ready_at = 1.0 - skill_cd / maxf(0.01, float(pl.call("get_skill_cd_max")))
		b["vis"] = vis
		b["en"] = en
		b["dim"] = dim
		b["ready"] = clampf(ready_at, 0.0, 1.0)
		sig += "%d%d%.2f%d%d|" % [1 if vis else 0, 1 if en else 0, dim, int(ready_at * 48.0), int(float(b.get("thin", 0.0)) * 12.0)]
	if sig != _state_sig:
		_state_sig = sig
		_redraw()

# 눌려 있던 모든 액션 해제 · 일시정지 진입/씬 이탈 시 유령 입력 방지.
func _release_all() -> void:
	for index in _finger.keys():
		var cur: int = int(_finger[index])
		if cur >= 0:
			var b: Dictionary = _buttons[cur]
			var action: String = b["action"]
			if action != "pause" and InputMap.has_action(action):
				Input.action_release(action)
	_finger.clear()
	_down.clear()
	_redraw()

func _exit_tree() -> void:
	_release_all()
	_widen(false)              # 메뉴는 16:9 로 맞춘 자리만 쓴다

# --- 그리기 (자식 _Pad의 _draw에서 호출) ---

func _render(pad: Control) -> void:
	# 세로일 때는 전역 OrientationGuard(layer 128)의 안내가 모든 화면을 덮는다.
	for i in _buttons.size():
		var b: Dictionary = _buttons[i]
		_draw_button(pad, b, _down.has(i))

func _draw_button(pad: Control, b: Dictionary, down: bool) -> void:
	if not bool(b.get("vis", true)):
		return  # 전투 차단(??? 방 등)으로 숨긴 버튼
	var c: Vector2 = b["center"]
	var r: float = b["radius"]
	var lamp: bool = NightRules.on and b["action"] == "skill"      # 어두운 방에서는 스킬 자리가 손전등이다
	var look: Array = ["torch", Color(1.0, 0.93, 0.74)] if lamp else LOOK[b["action"]]
	var kind: String = str(look[0])
	var tone: Color = look[1]
	# 미보유와 쿨다운은 흐리게. 바탕은 그대로 두어 자리를 잃지 않게 한다.
	var dim: float = float(b.get("dim", 1.0))
	var ink: Color = Color(tone.r, tone.g, tone.b, tone.a * (0.45 + 0.55 * dim if dim >= DIM_COOLDOWN else 0.34))
	var ready_at: float = float(b.get("ready", 1.0))
	var thin: float = 0.0 if down else float(b.get("thin", 0.0))
	ink.a *= 1.0 - 0.55 * thin
	var ground: Color = BG_COL.lerp(Color(tone.r, tone.g, tone.b, 0.50), 0.75 if down else 0.0)
	ground.a *= 1.0 - 0.85 * thin
	pad.draw_circle(c, r, ground, true, -1.0, true)
	var edge: Color = EDGE_COL if not down else Color(tone.r, tone.g, tone.b, 1.0)
	edge.a *= 1.0 - 0.45 * thin
	if ready_at < 1.0:
		pad.draw_arc(c, r, 0.0, TAU, 56, Color(edge.r, edge.g, edge.b, edge.a * 0.45), 3.75, true)
		pad.draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * ready_at, 56, Color(tone.r, tone.g, tone.b, 0.95), 4.75, true)
	else:
		pad.draw_arc(c, r, 0.0, TAU, 56, Color(edge.r, edge.g, edge.b, edge.a * (1.0 if dim >= DIM_COOLDOWN else 0.45)), 3.75, true)
	var label: String = Loc.t("손전등" if lamp else str(b["label"]))
	var at: Vector2 = c
	if label != "":
		var fs: int = UiKit.NOTE
		var w: float = UiKit.font(1).get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if w < r * 1.72:   # 이름이 원보다 길면 그림만 둔다
			at.y -= r * 0.17
			pad.draw_string(UiKit.font(1), c + Vector2(-w * 0.5, r * 0.62), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(ICON_COL.r, ICON_COL.g, ICON_COL.b, ink.a))
	draw_sign(pad, kind, at, r, ink)

# 버튼의 그림. 글자가 아니라 도형이라 언어가 바뀌어도 그대로 쓴다.
static func draw_sign(pad: Control, kind: String, c: Vector2, r: float, ink: Color) -> void:
	match kind:
		"left", "right", "down", "up":
			var f: Vector2 = {"left": Vector2.LEFT, "right": Vector2.RIGHT, "down": Vector2.DOWN, "up": Vector2.UP}[kind]
			var o: Vector2 = f.orthogonal()
			_fill(pad, PackedVector2Array([c + f * r * 0.40, c - f * r * 0.24 + o * r * 0.38, c - f * r * 0.24 - o * r * 0.38]), ink)
		"jump":
			for k in 2:
				var y: float = r * (0.16 - 0.30 * k)
				pad.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.32, y), c + Vector2(0.0, y - r * 0.27), c + Vector2(r * 0.32, y)]), Color(ink.r, ink.g, ink.b, ink.a * (0.55 if k == 0 else 1.0)), 5.25, true)
		"dash":
			for k in 2:
				var x: float = r * (-0.10 + 0.32 * k)
				pad.draw_polyline(PackedVector2Array([c + Vector2(x - r * 0.18, -r * 0.30), c + Vector2(x + r * 0.16, 0.0), c + Vector2(x - r * 0.18, r * 0.30)]), ink, 5.25, true)
			for k in 3:
				pad.draw_line(c + Vector2(-r * 0.58, r * (-0.20 + 0.20 * k)), c + Vector2(-r * 0.38, r * (-0.20 + 0.20 * k)), Color(ink.r, ink.g, ink.b, ink.a * 0.6), 3.75, true)
		"shot":
			pad.draw_line(c + Vector2(-r * 0.46, 0.0), c + Vector2(r * 0.06, 0.0), ink, 7.25, true)
			_fill(pad, PackedVector2Array([c + Vector2(r * 0.06, -r * 0.10), c + Vector2(r * 0.28, 0.0), c + Vector2(r * 0.06, r * 0.10)]), ink)
			for a in [-0.75, 0.0, 0.75]:
				var d: Vector2 = Vector2.from_angle(float(a))
				pad.draw_line(c + Vector2(r * 0.30, 0.0) + d * r * 0.07, c + Vector2(r * 0.30, 0.0) + d * r * 0.24, ink, 3.75, true)
		"burst":
			for k in 8:
				var d: Vector2 = Vector2.from_angle(TAU * float(k) / 8.0)
				pad.draw_line(c + d * r * 0.17, c + d * r * (0.42 if k % 2 == 0 else 0.29), ink, 4.25, true)
			pad.draw_circle(c, r * 0.11, ink, true, -1.0, true)
		"torch":
			_fill(pad, PackedVector2Array([c + Vector2(-r * 0.46, -r * 0.09), c + Vector2(-r * 0.08, -r * 0.09), c + Vector2(r * 0.06, -r * 0.20),
				c + Vector2(r * 0.06, r * 0.20), c + Vector2(-r * 0.08, r * 0.09), c + Vector2(-r * 0.46, r * 0.09)]), ink)
			for a in [-0.46, 0.0, 0.46]:
				var d: Vector2 = Vector2.from_angle(float(a))
				pad.draw_line(c + Vector2(r * 0.02, 0.0) + d * r * 0.18, c + Vector2(r * 0.02, 0.0) + d * r * 0.44, ink, 3.75, true)
		"pause":
			for k in 2:
				pad.draw_rect(Rect2(c + Vector2(r * (-0.30 + 0.38 * k), -r * 0.34), Vector2(r * 0.22, r * 0.68)), ink)

static func _fill(pad: Control, pts: PackedVector2Array, ink: Color) -> void:
	pad.draw_colored_polygon(pts, ink)
	pts.append(pts[0])
	pad.draw_polyline(pts, ink, 2.25, true)
