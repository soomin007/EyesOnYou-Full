class_name StageMidGate
extends StageModule
# 중간 관문: 통과형 맵의 길목을 막는 문과, 그 문을 여는 세 가지 조건(레버, 구역 경비, 스캔 빔).
# Stage._build_world 가 _build_mid_gate 를, Stage._process 가 _tick_mid_gate 를 부른다.

# ─── 중간 관문(페이싱 확장 §1) · MapData "mid_gate" 구동 ──────────────────
# {"x", "mode": "lever"|"clear"|"beam", "lever": Vector2(lever 모드), "zone": [x0,x1](clear 모드)}
# 통과형 맵의 체류 비트: 열릴 때까지 삼단점프로도 못 넘는 솔리드 격벽(높이 480).
#   lever = 동력 레버(수직·우회 동선) · clear = 관문 구역 경비만 전멸(국소 · 맵 전체 아님,
#   "모든 적과 싸울 필요 없다" 정체성 보존) · beam = 스캔 빔이 게이트를 지나는 동안만 개방
#   (빔을 피하는 대신 꽁무니를 쫓아 통과하는 리듬 역전, scanner 전용).
# 구성 중복 금지(2026-08-16 사용자): 파일럿 4맵이 서로 다른 모드/텍스처를 쓴다.
# "power" 를 적은 문은 전기가 끊겨 있는 동안 죽어 있다. 등도 노란 선도 없다. 전기가 돌아오면(power) 그때부터 clear 관문이 된다(통신 두절 구역).
const STUCK: float = 5.0                # 문 앞에서 이만큼 막혀 있으면 VEIL 이 거든다. 스스로 여는 사람에게는 말하지 않는다
var _mid_gate_body: StaticBody2D = null
var _mid_gate_col: CollisionShape2D = null
var _mid_gate_waits: bool = false       # 문 앞으로 떼가 내려올 차례가 남아 있다. 그 전에는 문이 열리지 않는다(StageRush 의 "gate")
var _mid_gate_coming: int = 0           # 부른 떼 가운데 아직 내려오지 않은 사람 수
var _mid_gate_called: bool = false      # 그 떼를 이미 불렀다
var _mid_gate_dead: bool = false        # 전기가 끊겨 움직이지 않는다
var _mid_gate_visual: Node2D = null
var _mid_gate_lamp: Node2D = null       # 문의 상태등. beam 관문에서는 차단막 전체
var _mid_gate_wire: Node2D = null       # 레버에서 문까지 이어진 전선의 등(lever 관문)
var _mid_gate_run: SignalRun = null     # 레버를 당기면 그 전선을 달려가는 빛
var _mid_gate_mode: String = ""
var _mid_gate_x: float = 0.0
var _mid_gate_guards: Array = []
var _mid_gate_inited: bool = false
var _mid_gate_opened: bool = false
var _mid_gate_pass_open: bool = false   # beam 모드 현재 개방창 상태
var _mid_gate_hint_shown: bool = false
var _mid_gate_far_told: bool = false
# clear 모드 구역 시각 · "어디까지가 검증 구역인지"를 화면에 그린다(사용자 2026-08-19:
# 존 밖 방패병을 안 잡았는데 문이 열려 버그로 읽힘). 데이터상 존재하는 판정 경계는
# 화면에 없으면 없는 것과 같다([[repeated-report-recheck-onscreen]] 동형).
var _mid_gate_zone_visual: Node2D = null
var _mid_gate_zone_label: Label = null   # 구역 이름 옆의 남은 수

# 관문의 높이. 방을 굽는 도구(tools/bake/Devices.gd 의 place)도 같은 값과 같은 전선 자리를 쓴다.
const GATE_H: float = 480.0

# 레버에서 문까지 벽을 따라가는 전선의 꺾이는 점들
static func wire(lever: Vector2, gate_x: float, ground: float) -> PackedVector2Array:
	var rise: float = minf(lever.y - 46.0, ground - 210.0)
	return PackedVector2Array([lever + Vector2(0.0, -6.0), Vector2(lever.x, rise), Vector2(gate_x - 40.0, rise)])

# 그 관문의 전선. 레버가 문에서 먼 방은 맵 자료의 "wire" 에 전기가 들어오는 자리부터 적는다.
static func wire_of(g: Dictionary, ground: float) -> PackedVector2Array:
	if g.has("wire"):
		return PackedVector2Array(g["wire"])
	var x: float = float(g.get("x", 0.0))
	return wire(g.get("lever", Vector2(x - 480.0, ground - 32.0)), x, ground)

# 말이 가리킬 문(StageSubtitles). 이미 열렸으면 없는 것으로 친다.
func door() -> Node2D:
	return _mid_gate_body if _mid_gate_mode != "" and not _mid_gate_opened and is_instance_valid(_mid_gate_body) else null

# 노란 선이 지나는 길에 있는 컨베이어들의 왼쪽과 오른쪽 끝. from 에서 잰 거리다. 선은 그 구간에서 고무판 뒤로 돌아간다(DeviceBaked.zone_paint)
func _belts(from: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for e: Dictionary in host._map_data.get("conveyors", []):
		out.append(Vector2(float(e["x1"]) - from, float(e["x2"]) - from))
	return out

# 말이 가리킬 노란 선의 양 끝
func line_ends() -> Array:
	var zone: Array = (host._map_data.get("mid_gate", {}) as Dictionary).get("zone", [])
	if zone.size() < 2 or _mid_gate_opened or not is_instance_valid(_mid_gate_zone_visual):
		return []
	var out: Array = []
	for x: float in [float(zone[0]) + 8.0, minf(float(zone[1]), _mid_gate_x - 40.0) - 8.0]:
		var on_belt: bool = _belts(x).any(func(p: Vector2) -> bool: return p.x <= 0.0 and p.y >= 0.0)
		out.append([_mid_gate_zone_visual, Vector2(x, host.GROUND_Y - (24.0 if on_belt else 0.0))])      # 고무판 뒤의 바닥은 화면에서 그만큼 위에 있다
	return out

func opened() -> bool:
	return _mid_gate_opened

func powered() -> bool:
	return not _mid_gate_dead

func _build_mid_gate() -> void:
	var g: Dictionary = host._map_data.get("mid_gate", {})
	if g.is_empty():
		return
	_mid_gate_mode = str(g.get("mode", "lever"))
	_mid_gate_x = float(g.get("x", 0.0))
	# own_hint: 맵 전용 route_lines가 게이트 안내를 이미 하는 맵은 공통 접근 힌트를 끈다 ·
	# 같은 문을 두 문구가 연달아(호칭까지 다르게) 안내하던 중복 제거(2026-08-24 사용자 지적,
	# 관문 맵 10곳 중 7곳 해당). 공통 힌트는 전용 라인 없는 맵의 안전망으로만 남는다.
	if bool(g.get("own_hint", false)):
		_mid_gate_hint_shown = true
	var gate_h: float = GATE_H
	var top_y: float = host.GROUND_Y - gate_h
	_mid_gate_body = StaticBody2D.new()
	_mid_gate_body.collision_layer = 1
	_mid_gate_col = CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(48.0, gate_h)
	_mid_gate_col.shape = shape
	_mid_gate_body.position = Vector2(_mid_gate_x, top_y + gate_h * 0.5)
	_mid_gate_body.add_child(_mid_gate_col)
	host.add_child(_mid_gate_body)
	# 그림(DeviceArt). 틀과 구동부는 제자리에 남고 문만 움직인다. 빔으로 여는 관문은 철문 대신 빛 차단막이다.
	# 상태등은 색만 바뀌고 깜빡이지 않는다(광과민 기준).
	var top := Vector2(_mid_gate_x, top_y)
	_mid_gate_visual = Node2D.new()
	_mid_gate_visual.position = top
	_mid_gate_visual.z_index = 3
	host.add_child(_mid_gate_visual)
	if _mid_gate_mode == "beam":
		DeviceArt.gate_emitters(host, top, gate_h, 4)
		_mid_gate_lamp = DeviceArt.gate_field(_mid_gate_visual, gate_h)
		_mid_gate_lamp.modulate = DeviceArt.DANGER
	else:
		DeviceArt.gate_frame(host, top, gate_h, -2)
		DeviceArt.gate_door(_mid_gate_visual, gate_h, top_y + 6.0)
		_mid_gate_lamp = DeviceArt.lamp(_mid_gate_visual, Vector2(0.0, gate_h - 137.5), 20.0, 6.0, DeviceArt.DANGER, 0, 26.0, top_y + 6.0)
	_mid_gate_dead = bool(g.get("power", false))
	if _mid_gate_dead:
		DeviceArt.set_lamp(_mid_gate_lamp, Color(0.05, 0.05, 0.06))
		return
	if _mid_gate_mode == "lever":
		var lv: Vector2 = g.get("lever", Vector2(_mid_gate_x - 480.0, host.GROUND_Y - 32.0))
		var lever := host.secrets._spawn_lever(lv, "mid_gate_power")
		lever.hint_color = DeviceArt.AMBER
		# 레버에서 문까지 벽을 따라가는 전선. 무엇이 무엇을 여는지 눈으로 따라갈 수 있다.
		var way: PackedVector2Array = wire_of(g, host.GROUND_Y)
		_mid_gate_wire = DeviceArt.signal_line(host, way, -5, DeviceArt.AMBER)
		_mid_gate_run = SignalRun.on(host, -4, [way], [_mid_gate_wire], DeviceArt.AMBER)
		lever.pulled.connect(func(_id: String) -> void:
			_open_mid_gate())
	elif _mid_gate_mode == "clear":
		_build_mid_gate_zone(g.get("zone", []))

# 검증 구역 바닥 표시 · "여기 선 경비만 문을 잠근다"를 눈으로 읽히게 한다.
# 구역 밖 적(위장 방패병 등)을 남겨 두고 문이 열리면 판정이 고장난 것처럼 보인다
# (사용자 2026-08-19 통제 회랑 보고). 수직 기둥 금지 규칙에 따라 바닥 페인트 + 낮은
# 모서리 마크만 쓰고, 솔리드로 오독되지 않게 지면에 눕힌 도료로만 그린다.
func _build_mid_gate_zone(zone: Array) -> void:
	if zone.size() < 2:
		return
	var z0: float = float(zone[0])
	var z1: float = minf(float(zone[1]), _mid_gate_x - 40.0)
	if z1 <= z0:
		return
	_mid_gate_zone_visual = Node2D.new()
	host.add_child(_mid_gate_zone_visual)
	DeviceArt.zone_paint(_mid_gate_zone_visual, Vector2(z0, host.GROUND_Y), z1 - z0, -1, _belts(z0))
	# 남은 경비 수 · 구역 위 표기. 숫자가 줄면 문이 언제 열릴지 예측 가능해진다.
	# 인물과 발판 위로 띄운다. 교전 중에 가려지면 셈이 안 읽힌다.
	var holder := CenterContainer.new()
	holder.z_index = 8
	holder.position = Vector2((z0 + z1) * 0.5 - 300.0, host.GROUND_Y - 268.0)
	holder.size = Vector2(600.0, 40.0)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mid_gate_zone_visual.add_child(holder)
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", UiKit.shade(12.0, 5.0, 0.74))
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(plate)
	var row: HBoxContainer = UiKit.row(12)
	plate.add_child(row)
	row.add_child(UiKit.label("노란 선 안", UiKit.SAID, Color(1.0, 0.82, 0.44), UiKit.SAY))
	_mid_gate_zone_label = UiKit.label("", UiKit.SAID, UiKit.TEXT, UiKit.SAY)
	_mid_gate_zone_label.visible = false
	row.add_child(_mid_gate_zone_label)

func _set_mid_gate_zone_count(alive: int) -> void:
	if _mid_gate_zone_label == null or not is_instance_valid(_mid_gate_zone_label):
		return
	_mid_gate_zone_label.visible = true
	_mid_gate_zone_label.text = Loc.t("남은 경비 %d") % alive if alive > 0 else "모두 처치"

# clear 모드 경비 수집 · 적 스폰이 _build_world 이후라 첫 tick에서 1회 수집한다.
# 소프트락 방지(사용자 2026-08-17 검문소 보고 "벽 건너편 적을 잡을 수 없어 못 넘어감"):
# ⓐ 게이트 너머(오른쪽) 적은 수집 제외 · 닫힌 벽 뒤는 총알이 안 닿는다.
# ⓑ 수집 결과가 0이면 즉시 개방 · 지킬 경비가 없는 관문은 잠글 명분이 없다(데이터 안전판).
# ⓒ 수집된 경비가 어떤 이유로든 게이트 너머로 넘어가면 재검에서 제외(주기 재검은 _tick).
func _mid_gate_lazy_init() -> void:
	_mid_gate_inited = true
	if _mid_gate_mode != "clear":
		return
	var zone: Array = (host._map_data.get("mid_gate", {}) as Dictionary).get("zone", [])
	if zone.size() < 2:
		return
	for e in host.get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or not (e is Node2D):
			continue
		if (e as Node2D).get("harmless"):
			continue
		var ex: float = (e as Node2D).global_position.x
		if ex >= float(zone[0]) and ex <= minf(float(zone[1]), _mid_gate_x - 40.0) and not _mid_gate_guards.has(e):
			_mid_gate_guards.append(e)
			(e as Node).connect("killed", func(_p: Vector2) -> void:
				_on_mid_gate_guard_down())
	_mid_gate_waits = not _mid_gate_called and (host._map_data.get("rush", []) as Array).any(func(r: Dictionary) -> bool: return bool(r.get("gate", false)))
	if _mid_gate_guards.is_empty() and not _mid_gate_waits:
		_open_mid_gate()
	else:
		_set_mid_gate_zone_count(_mid_gate_guards.size())

func _on_mid_gate_guard_down() -> void:
	if _mid_gate_opened or _mid_gate_dead:
		return
	var alive: int = 0
	for e in _mid_gate_guards:
		# freed 참조에 is를 먼저 대면 "previously freed instance" 에러 · 유효성 검사가 항상 앞.
		if is_instance_valid(e) and e is Node2D and not (e as Node2D).is_queued_for_deletion() \
				and not bool((e as Node2D).get("dead")) \
				and (e as Node2D).global_position.x < _mid_gate_x - 20.0:
			alive += 1
	_set_mid_gate_zone_count(alive + _mid_gate_coming)
	if alive + _mid_gate_coming > 0:
		return
	if _mid_gate_waits:
		_mid_gate_zone_label.visible = false      # 곧 떼가 내려온다. 그 전에 다 잡았다고 적으면 닫힌 문과 말이 어긋난다
	else:
		_open_mid_gate()

# 문 앞으로 떼가 내려오기 시작했다. men 은 그 수다.
func reinforce(men: int) -> void:
	_mid_gate_waits = false
	_mid_gate_called = true
	_mid_gate_coming += men
	_on_mid_gate_guard_down()

# 전기가 돌아왔다. 문의 등과 노란 선이 켜진다. men 은 같은 배전함이 부른 무리의 수다. 이 사람들도 문이 센다(CutRoom).
func power(men: int) -> void:
	if not _mid_gate_dead:
		return
	_mid_gate_dead = false
	_mid_gate_coming += men
	DeviceArt.set_lamp(_mid_gate_lamp, DeviceArt.DANGER)
	_build_mid_gate_zone((host._map_data["mid_gate"] as Dictionary).get("zone", []))
	_mid_gate_lazy_init()
	_on_mid_gate_guard_down()

# 떼의 한 사람이 줄을 탔다. 이 사람도 쓰러뜨려야 문이 열린다.
func join(e: Enemy) -> void:
	_mid_gate_coming = maxi(0, _mid_gate_coming - 1)
	_mid_gate_guards.append(e)
	e.killed.connect(func(_p: Vector2) -> void:
		_on_mid_gate_guard_down())

# 영구 개방(lever/clear) · 격벽이 위로 올라가며 사라진다.
func _open_mid_gate() -> void:
	if _mid_gate_opened:
		return
	_mid_gate_opened = true
	if host.dark.by_lever():
		host.dark.cut()          # 전기로 잠긴 문이라, 전기가 끊기면 불이 꺼지면서 열린다
	else:
		VeilFace.feel("glad", 1.6)
	SfxPlayer.play("gate_unlock")
	# 간섭 종료(중계소 방3) · 문과 간섭이 같은 송신 전원에 물려 있다(레버 페이오프).
	if bool((host._map_data.get("interference", {}) as Dictionary).get("lever_stops", false)):
		for n in host.get_tree().get_nodes_in_group("interference"):
			(n as Node).call("halt")
	if _mid_gate_col != null and is_instance_valid(_mid_gate_col):
		_mid_gate_col.set_deferred("disabled", true)
	host.rush.burst()            # 문 너머에 서 있던 무리가 나온다
	if _mid_gate_lamp != null and is_instance_valid(_mid_gate_lamp):
		DeviceArt.set_lamp(_mid_gate_lamp, DeviceArt.GO)
	if host.dark.by_lever():
		DeviceArt.set_lamp(_mid_gate_wire, Color(0.05, 0.05, 0.06))
	elif _mid_gate_run != null:
		_mid_gate_run.send(DeviceArt.GO, 0.35, 1.0)
	if _mid_gate_visual != null and is_instance_valid(_mid_gate_visual):
		# 막던 것은 이 순간에 사라진다. 처음에 빨리 들려야 곧장 지나가는 요원이 닫힌 문을 뚫고 가는 것처럼 보이지 않는다.
		var tw := _mid_gate_visual.create_tween()
		tw.tween_property(_mid_gate_visual, "position:y",
			_mid_gate_visual.position.y - 440.0, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# 구역 표시는 역할이 끝나면 물러난다 · 남아 있으면 아직 할 일이 있는 것처럼 읽힌다.
	if _mid_gate_zone_visual != null and is_instance_valid(_mid_gate_zone_visual):
		_set_mid_gate_zone_count(0)
		var zt := _mid_gate_zone_visual.create_tween()
		zt.tween_property(_mid_gate_zone_visual, "modulate", DeviceArt.fade(0.0), 1.1).set_delay(0.5)

# beam 모드 개방창 토글 · 빔이 게이트를 지나 앞서가는 동안만 열림.
func _set_mid_gate_pass(open_now: bool) -> void:
	if _mid_gate_opened or _mid_gate_pass_open == open_now:
		return
	_mid_gate_pass_open = open_now
	if _mid_gate_col != null and is_instance_valid(_mid_gate_col):
		_mid_gate_col.set_deferred("disabled", open_now)
	# 열리면 막이 옅은 초록으로 가라앉는다. 지나갈 수 있는 자리임을 남겨 두려고 완전히 지우지 않는다.
	DeviceArt.set_lamp(_mid_gate_lamp, DeviceArt.GO.darkened(0.80) if open_now else DeviceArt.DANGER)
	if open_now:
		SfxPlayer.play("gate_unlock", -10.0)

# 빔을 이어받은 VEIL 이 관문을 열어 둔다(CutScan).
func keep_open() -> void:
	_set_mid_gate_pass(true)
	_mid_gate_opened = true

# 닫힌 관문이 두 자리 사이에 있는가. 총소리와 쓰러지는 소리는 닫힌 관문 너머로 가지 않는다.
# 관문 너머의 적은 어차피 넘어오지 못하므로, 소리로 깨우면 문 앞에 몰려 서기만 한다.
func blocks_sound(x0: float, x1: float) -> bool:
	if _mid_gate_mode == "" or _mid_gate_opened or _mid_gate_pass_open:
		return false
	return (x0 - _mid_gate_x) * (x1 - _mid_gate_x) < 0.0

func _tick_mid_gate(_delta: float) -> void:
	if _mid_gate_mode == "":
		return
	if _mid_gate_dead:
		if not _mid_gate_far_told and is_instance_valid(host.player) and host.player.global_position.x > _mid_gate_x - 520.0:
			_mid_gate_far_told = true
			host.subtitles.tell("전기가 끊겨서 문이 안 열려요. 근처에 배전함이 하나 더 있을 거예요.", 3.4, "gate", {"hint": STUCK, "blind": true, "over": powered})
		return
	if not _mid_gate_inited:
		_mid_gate_lazy_init()
	# 불이 꺼지는 방은 레버가 문에서 멀다. 레버를 못 보고 문 앞까지 온 요원에게 그 자리를 한 번 일러 준다.
	if not _mid_gate_far_told and not _mid_gate_opened and host.dark.by_lever() and host.player != null \
			and is_instance_valid(host.player) and host.player.global_position.x > _mid_gate_x - 460.0:
		_mid_gate_far_told = true
		host.subtitles.tell("차단기는 왼쪽 발판 위에 있습니다.", 3.0, "gate", {"hint": STUCK, "over": opened})
	# 접근 힌트(맵당 1회) · 관문의 목표를 모드별로 전달.
	if not _mid_gate_hint_shown and not _mid_gate_opened and host.player != null \
			and is_instance_valid(host.player) and absf(host.player.global_position.x - _mid_gate_x) < 520.0:
		_mid_gate_hint_shown = true
		# 문구는 화면에 보이는 것의 일상어만 · 설계 용어(격벽·동기) 노출 금지(사용자 2026-08-17).
		match _mid_gate_mode:
			"lever":
				host.subtitles.tell("문이 잠겼네요. 근처에 레버가 있을 거예요.", 3.2, "gate", {"hint": STUCK, "over": opened})
			"clear":
				host.subtitles.tell("노란 선 안에 있는 경비만 잡으면 문이 열립니다.", 3.6, "line", {"hint": STUCK, "over": opened})
			"beam":
				host.subtitles.tell("빔이 지나갈 때만 열리는 문입니다. 빔 바로 뒤에 붙어 가세요.", 3.6, "gate", {"hint": STUCK, "over": opened})
	if _mid_gate_mode == "beam" and host.gimmicks._sweep_beam_node != null and is_instance_valid(host.gimmicks._sweep_beam_node):
		var bx: float = float(host.gimmicks._sweep_beam_node.get("_beam_x"))
		_set_mid_gate_pass(bx > _mid_gate_x + 40.0 and bx < _mid_gate_x + 940.0)
	# clear 모드 주기 재검 · 경비가 죽는 순간 외에도(게이트 너머로 배회 등) 개방 조건을 놓치지
	# 않게 매 tick 재확인(경비 ≤5라 비용 무시 가능 · 소프트락 안전판 ⓒ).
	if _mid_gate_mode == "clear" and _mid_gate_inited and not _mid_gate_opened:
		_on_mid_gate_guard_down()
