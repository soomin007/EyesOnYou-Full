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
var _mid_gate_body: StaticBody2D = null
var _mid_gate_col: CollisionShape2D = null
var _mid_gate_visual: Node2D = null
var _mid_gate_lamp: ColorRect = null
var _mid_gate_mode: String = ""
var _mid_gate_x: float = 0.0
var _mid_gate_guards: Array = []
var _mid_gate_inited: bool = false
var _mid_gate_opened: bool = false
var _mid_gate_pass_open: bool = false   # beam 모드 현재 개방창 상태
var _mid_gate_hint_shown: bool = false
# clear 모드 구역 시각 · "어디까지가 검증 구역인지"를 화면에 그린다(사용자 2026-08-19:
# 존 밖 방패병을 안 잡았는데 문이 열려 버그로 읽힘). 데이터상 존재하는 판정 경계는
# 화면에 없으면 없는 것과 같다([[repeated-report-recheck-onscreen]] 동형).
var _mid_gate_zone_visual: Node2D = null
var _mid_gate_zone_label: Label = null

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
	var gate_h: float = 480.0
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
	# 시각 · 격벽 패널 + 위험 스트라이프 + 상태 램프. 점멸 없음(광과민 기준: 색 전환만).
	_mid_gate_visual = Node2D.new()
	_mid_gate_visual.position = Vector2(_mid_gate_x, top_y)
	_mid_gate_visual.z_index = 3
	host.add_child(_mid_gate_visual)
	var panel := ColorRect.new()
	panel.color = Color(0.16, 0.17, 0.21)
	panel.position = Vector2(-24.0, 0.0)
	panel.size = Vector2(48.0, gate_h)
	_mid_gate_visual.add_child(panel)
	var edge := ColorRect.new()
	edge.color = Color(0.30, 0.32, 0.38)
	edge.position = Vector2(-24.0, 0.0)
	edge.size = Vector2(6.0, gate_h)
	_mid_gate_visual.add_child(edge)
	for i in 5:
		var stripe := ColorRect.new()
		stripe.color = Color(0.85, 0.65, 0.20, 0.5)
		stripe.position = Vector2(-18.0, 44.0 + float(i) * 92.0)
		stripe.size = Vector2(36.0, 14.0)
		_mid_gate_visual.add_child(stripe)
	_mid_gate_lamp = ColorRect.new()
	_mid_gate_lamp.color = Color(0.95, 0.30, 0.25)
	_mid_gate_lamp.position = Vector2(-8.0, 14.0)
	_mid_gate_lamp.size = Vector2(16.0, 16.0)
	_mid_gate_visual.add_child(_mid_gate_lamp)
	if _mid_gate_mode == "lever":
		var lv: Vector2 = g.get("lever", Vector2(_mid_gate_x - 480.0, host.GROUND_Y - 32.0))
		var lever := host.secrets._spawn_lever(lv, "mid_gate_power")
		lever.hint_color = Color(0.95, 0.75, 0.35)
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
	_mid_gate_zone_visual.z_index = -6
	host.add_child(_mid_gate_zone_visual)
	# 바닥 도료 · 지면에 붙여 낮게만 깔고, 위로는 알파를 급히 떨어뜨린다. 높이 있는 워시는
	# 윗변이 직선으로 보여 발판·유리벽처럼 읽힌다(첫 시안 스크린샷에서 확인).
	var bands: Array = [
		{"h": 7.0, "y": 7.0, "a": 0.34},
		{"h": 9.0, "y": 16.0, "a": 0.13},
		{"h": 14.0, "y": 30.0, "a": 0.05},
	]
	for b0 in bands:
		var b: Dictionary = b0
		var band := ColorRect.new()
		band.color = Color(0.92, 0.70, 0.26, float(b["a"]))
		band.position = Vector2(z0, host.GROUND_Y - float(b["y"]))
		band.size = Vector2(z1 - z0, float(b["h"]))
		_mid_gate_zone_visual.add_child(band)
	# 양 끝 경계 · 바닥에 칠한 굵은 모서리 마크(높이 34, 무릎 아래 · 비솔리드).
	for ex in [z0, z1]:
		var mark := ColorRect.new()
		mark.color = Color(0.95, 0.74, 0.30, 0.55)
		mark.position = Vector2(float(ex) - 5.0, host.GROUND_Y - 34.0)
		mark.size = Vector2(10.0, 34.0)
		_mid_gate_zone_visual.add_child(mark)
	# 남은 경비 수 · 구역 위 표기. 숫자가 줄면 문이 언제 열릴지 예측 가능해진다.
	_mid_gate_zone_label = Label.new()
	_mid_gate_zone_label.add_theme_font_size_override("font_size", 15)
	_mid_gate_zone_label.add_theme_color_override("font_color", Color(0.95, 0.78, 0.38, 0.9))
	_mid_gate_zone_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_mid_gate_zone_label.add_theme_constant_override("outline_size", 4)
	# 캐릭터·발판 위로 띄운다(부모 z -6 기준 상대값) · 교전 중에 가려지면 셈이 안 읽힌다.
	_mid_gate_zone_label.z_index = 14
	_mid_gate_zone_label.position = Vector2((z0 + z1) * 0.5 - 110.0, host.GROUND_Y - 258.0)
	_mid_gate_zone_label.size = Vector2(220.0, 26.0)
	_mid_gate_zone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mid_gate_zone_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mid_gate_zone_label.text = "검증 구역"
	_mid_gate_zone_visual.add_child(_mid_gate_zone_label)

func _set_mid_gate_zone_count(alive: int) -> void:
	if _mid_gate_zone_label == null or not is_instance_valid(_mid_gate_zone_label):
		return
	if alive > 0:
		_mid_gate_zone_label.text = "검증 구역 · 남은 경비 %d" % alive
	else:
		_mid_gate_zone_label.text = "검증 구역 · 정리 완료"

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
		if ex >= float(zone[0]) and ex <= minf(float(zone[1]), _mid_gate_x - 40.0):
			_mid_gate_guards.append(e)
			(e as Node).connect("killed", func(_p: Vector2) -> void:
				_on_mid_gate_guard_down())
	if _mid_gate_guards.is_empty():
		_open_mid_gate()
	else:
		_set_mid_gate_zone_count(_mid_gate_guards.size())

func _on_mid_gate_guard_down() -> void:
	if _mid_gate_opened:
		return
	var alive: int = 0
	for e in _mid_gate_guards:
		# freed 참조에 is를 먼저 대면 "previously freed instance" 에러 · 유효성 검사가 항상 앞.
		if is_instance_valid(e) and e is Node2D and not (e as Node2D).is_queued_for_deletion() \
				and not bool((e as Node2D).get("dead")) \
				and (e as Node2D).global_position.x < _mid_gate_x - 20.0:
			alive += 1
	_set_mid_gate_zone_count(alive)
	if alive <= 0:
		_open_mid_gate()

# 영구 개방(lever/clear) · 격벽이 위로 올라가며 사라진다.
func _open_mid_gate() -> void:
	if _mid_gate_opened:
		return
	_mid_gate_opened = true
	SfxPlayer.play("gate_unlock")
	# 간섭 종료(중계소 방3) · 문과 간섭이 같은 송신 전원에 물려 있다(레버 페이오프).
	if bool((host._map_data.get("interference", {}) as Dictionary).get("lever_stops", false)):
		for n in host.get_tree().get_nodes_in_group("interference"):
			(n as Node).call("halt")
	if _mid_gate_col != null and is_instance_valid(_mid_gate_col):
		_mid_gate_col.set_deferred("disabled", true)
	if _mid_gate_lamp != null and is_instance_valid(_mid_gate_lamp):
		_mid_gate_lamp.color = Color(0.40, 0.95, 0.65)
	if _mid_gate_visual != null and is_instance_valid(_mid_gate_visual):
		var tw := _mid_gate_visual.create_tween()
		tw.tween_property(_mid_gate_visual, "position:y",
			_mid_gate_visual.position.y - 440.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	# 구역 표시는 역할이 끝나면 물러난다 · 남아 있으면 아직 할 일이 있는 것처럼 읽힌다.
	if _mid_gate_zone_visual != null and is_instance_valid(_mid_gate_zone_visual):
		_set_mid_gate_zone_count(0)
		var zt := _mid_gate_zone_visual.create_tween()
		zt.tween_property(_mid_gate_zone_visual, "modulate:a", 0.0, 1.1).set_delay(0.5)

# beam 모드 개방창 토글 · 빔이 게이트를 지나 앞서가는 동안만 열림.
func _set_mid_gate_pass(open_now: bool) -> void:
	if _mid_gate_opened or _mid_gate_pass_open == open_now:
		return
	_mid_gate_pass_open = open_now
	if _mid_gate_col != null and is_instance_valid(_mid_gate_col):
		_mid_gate_col.set_deferred("disabled", open_now)
	if _mid_gate_visual != null and is_instance_valid(_mid_gate_visual):
		_mid_gate_visual.modulate.a = 0.22 if open_now else 1.0
	if _mid_gate_lamp != null and is_instance_valid(_mid_gate_lamp):
		_mid_gate_lamp.color = Color(0.40, 0.95, 0.65) if open_now else Color(0.95, 0.30, 0.25)
	if open_now:
		SfxPlayer.play("gate_unlock", -10.0)

# 닫힌 관문이 두 자리 사이에 있는가. 총소리와 쓰러지는 소리는 닫힌 관문 너머로 가지 않는다.
# 관문 너머의 적은 어차피 넘어오지 못하므로, 소리로 깨우면 문 앞에 몰려 서기만 한다.
func blocks_sound(x0: float, x1: float) -> bool:
	if _mid_gate_mode == "" or _mid_gate_opened or _mid_gate_pass_open:
		return false
	return (x0 - _mid_gate_x) * (x1 - _mid_gate_x) < 0.0

func _tick_mid_gate(_delta: float) -> void:
	if _mid_gate_mode == "":
		return
	if not _mid_gate_inited:
		_mid_gate_lazy_init()
	# 접근 힌트(맵당 1회) · 관문의 목표를 모드별로 전달.
	if not _mid_gate_hint_shown and not _mid_gate_opened and host.player != null \
			and is_instance_valid(host.player) and absf(host.player.global_position.x - _mid_gate_x) < 520.0:
		_mid_gate_hint_shown = true
		# 문구는 화면에 보이는 것의 일상어만 · 설계 용어(격벽·동기) 노출 금지(사용자 2026-08-17).
		match _mid_gate_mode:
			"lever":
				host.subtitles._show_veil_subtitle(VeilDialogue.banded("게이트가 잠겨 있습니다. 근처 동력 레버를 찾으십시오.", "게이트가 잠겨 있어요. 근처 동력 레버를 찾으세요."), 3.2)
			"clear":
				host.subtitles._show_veil_subtitle(VeilDialogue.banded("잠긴 게이트입니다. 바닥에 노란 선으로 칠한 구역, 그 안의 경비만 정리하면 열립니다.", "잠긴 게이트예요. 바닥에 노란 선으로 칠해 둔 구역, 그 안의 경비만 정리하면 열려요."), 3.6)
			"beam":
				host.subtitles._show_veil_subtitle(VeilDialogue.banded("게이트는 스캔 빔이 지날 때만 열립니다. 빔 뒤에 붙어 통과하십시오.", "게이트는 스캔 빔이 지나갈 때만 열려요. 빔을 뒤따라 통과하세요."), 3.6)
	if _mid_gate_mode == "beam" and host.gimmicks._sweep_beam_node != null and is_instance_valid(host.gimmicks._sweep_beam_node):
		var bx: float = float(host.gimmicks._sweep_beam_node.get("_beam_x"))
		_set_mid_gate_pass(bx > _mid_gate_x + 40.0 and bx < _mid_gate_x + 940.0)
	# clear 모드 주기 재검 · 경비가 죽는 순간 외에도(게이트 너머로 배회 등) 개방 조건을 놓치지
	# 않게 매 tick 재확인(경비 ≤5라 비용 무시 가능 · 소프트락 안전판 ⓒ).
	if _mid_gate_mode == "clear" and _mid_gate_inited and not _mid_gate_opened:
		_on_mid_gate_guard_down()
