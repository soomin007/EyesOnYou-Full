extends Node

# 불변식 스윕(2026-08-25 신설) · 런 상태 기계의 규칙을 헤드리스에서 전수 단언하는 QA 도구.
# 배경: 사망 후퇴가 route_history를 안 잘라 맵 풀이 말라붙던 진행 불가 버그(2026-08-25
# 사용자 보고)는 "상태 불변식 위반"인데 어떤 하니스도 감시하지 않았다. 이 도구가 그 감시자.
# 실행: godot --headless --path . tools/invariant_sweep.tscn
# 전 항목 PASS면 [SWEEP] ALL PASS + 종료 코드 0, 위반 시 항목별 FAIL + 종료 코드 1.
# 검사 항목:
#   A. 전 스테이지 사망 불변식 · 어느 스테이지에서 죽어도 (stage = 막 시작) ∧
#      (route_history.size == stage) ∧ (그 자리 풀 ≥ 1) ∧ (hp = 실효 최대).
#   B. 전 스테이지 풀 하한 · 처리 4종 각각의 그리디 완주에서 s0~s13 풀이 비지 않는다.
#   C. 잠금·HP 하한 · 어떤 최대 HP(3~6)·막에서도 실효 최대 ≥ 2, 잠금 수 정합.
#   D. 런 직렬화 왕복 · _store/_restore가 핵심 필드를 보존한다(인메모리 · 디스크 무접촉).
#   E. 오버레이 pause 복원 · 컷씬/문서가 닫힌 뒤 pause=false, time_scale=1.
#   F. 적 배치 · 보스방과 웨이브 방을 뺀 모든 방에서 적과 매복의 자리가 배치 규칙을 지킨다(tools/PlacementRules.gd).
#   G. 구운 방의 배치 · 그림을 구운 뒤에 발판이나 장치의 자리가 바뀐 방이 없다(scripts/gfx/RoomMark.gd).
#   I. 어두운 방의 수 · 막마다 둘까지다. 놓는 자리의 규칙은 F 가 함께 본다.
# 새 상태 규칙이 생기면 여기에 단언을 추가한다(known_issues 재발 방지의 실행형).

const PlacementRules := preload("res://tools/PlacementRules.gd")

var fails: int = 0

func _check(check_name: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("[SWEEP] PASS ", check_name)
	else:
		fails += 1
		print("[SWEEP] FAIL ", check_name, "  ", detail)

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그 · user:// 오염 금지
	await get_tree().process_frame
	_sweep_death_invariant()
	_sweep_pool_floor()
	_sweep_hp_locks()
	_sweep_run_roundtrip()
	_sweep_placement()
	_sweep_exits()
	_sweep_book()
	_sweep_marks()
	_sweep_dark()
	await _sweep_overlay_pause()
	print("[SWEEP] ", "ALL PASS" if fails == 0 else "%d FAIL" % fails)
	get_tree().quit(1 if fails > 0 else 0)

# 그리디 진행 · stage까지 풀 첫 후보를 실제 선택 경로(record_route_choice)로 고르며
# 진행한다. 실런과 같은 파생 집계·막 경계 검문이 함께 굴러간다. 풀이 빈 스테이지는 -1 반환.
func _greedy_to(stage: int) -> int:
	GameState.route_history = []
	GameState.current_route_id = ""
	for s in stage:
		GameState.current_stage = s
		var pool: Array = RouteData.get_route_pool_for_stage(s, GameState.route_history)
		if pool.is_empty():
			return s
		GameState.record_route_choice(pool[0], "")
		GameState.current_stage = s + 1
		if GameState.is_act_start(s + 1):
			GameState.capture_act_checkpoint()
	GameState.current_stage = stage
	return -1

# A. 전 스테이지 사망 불변식 · 위치·기록·풀·HP에 더해 파생 집계(공격성)와 직전 맵 표지가
# 막 시작 시점으로 함께 되감기는지(감사 A-1/A-2)까지 단언한다.
func _sweep_death_invariant() -> void:
	var bad: Array = []
	for s in 14:
		GameState.start_main_game()
		GameState.disposal_choice = "extract"
		var act_s: int = GameState.act_start_stage(GameState.act_for_stage(s))
		var exp_aggr: int = 0
		var boot_fail: bool = false
		# 스테이지 s의 맵 선택까지 실제 경로로 진행한 뒤(현실의 사망 시점) 그 안에서 죽는다.
		for t in s + 1:
			GameState.current_stage = t
			var pool0: Array = RouteData.get_route_pool_for_stage(t, GameState.route_history)
			if pool0.is_empty():
				boot_fail = true
				break
			GameState.record_route_choice(pool0[0], "")
			if t < s:
				GameState.current_stage = t + 1
				if GameState.is_act_start(t + 1):
					GameState.capture_act_checkpoint()
					# 기대값 = 검문 시점 값(막 시작 맵 "선택 전") · 복원의 정답과 동일 시점.
					exp_aggr = GameState.aggression_score
		if boot_fail:
			bad.append("s%d 풀 소진(그리디)" % s)
			continue
		GameState.current_stage = s
		var died_in: String = GameState.current_route_id
		GameState.register_death()
		# 보스방(lab·14-1)은 제자리 재시작 · 그 외는 막 시작 되감기 + 파생 상태 복원.
		if died_in == "route_lab" or died_in == "route_core_recovery":
			if GameState.current_stage != s:
				bad.append("s%d(보스방) 제자리 아님 stage=%d" % [s, GameState.current_stage])
			elif not GameState.death_restart_in_place:
				bad.append("s%d(보스방) 제자리 플래그 꺼짐" % s)
			continue
		# 보스방 밖 사망은 절대 제자리 플래그가 켜지면 안 된다 · 되감기 후 직전 맵이 lab인
		# 막4 사망이 SENTINEL로 끌려간 실사고(2026-08-29) 회귀 감시.
		if GameState.death_restart_in_place:
			bad.append("s%d 제자리 플래그 켜짐(rid=%s · 보스전 오인)" % [s, GameState.current_route_id])
		var pool: Array = RouteData.get_route_pool_for_stage(GameState.current_stage, GameState.route_history)
		var exp_rid: String = str(GameState.route_history.back()) if not GameState.route_history.is_empty() else ""
		if GameState.current_stage != act_s:
			bad.append("s%d stage %d != 막시작 %d" % [s, GameState.current_stage, act_s])
		elif GameState.route_history.size() != GameState.current_stage:
			bad.append("s%d hist %d != stage %d" % [s, GameState.route_history.size(), GameState.current_stage])
		elif pool.is_empty():
			bad.append("s%d 사망 후 풀 0" % s)
		elif GameState.player_hp != GameState.effective_max_hp():
			bad.append("s%d hp %d != 실효 %d" % [s, GameState.player_hp, GameState.effective_max_hp()])
		elif GameState.current_route_id != exp_rid:
			bad.append("s%d rid '%s' != 기록 끝 '%s'" % [s, GameState.current_route_id, exp_rid])
		elif GameState.aggression_score != exp_aggr:
			bad.append("s%d 공격성 %d != 막시작 %d(이중 집계)" % [s, GameState.aggression_score, exp_aggr])
	_check("A. 전 스테이지 사망 불변식(s0~13 · 파생 집계·보스방 제자리 포함)", bad.is_empty(), str(bad))
	# 방 전체가 한 장면인 방(지하철의 선로)도 쓰러진 자리에서 다시 한다. 닿은 자리와 방의 차례가 그대로 남고, 방을 떠나면 함께 지워진다.
	bad = []
	GameState.start_main_game()
	_greedy_to(1)
	GameState.current_stage = 2
	GameState.record_route_choice(RouteData.get_route_by_id("route_subway"), "")
	var before: Array = GameState.route_history.duplicate()
	GameState.current_segment = 1
	GameState.hall_place = 2
	GameState.register_death()
	if not GameState.death_restart_in_place or GameState.current_stage != 2 or GameState.current_segment != 1 or GameState.hall_place != 2 or GameState.route_history != before:
		bad.append("제자리 아님 stage=%d seg=%d place=%d" % [GameState.current_stage, GameState.current_segment, GameState.hall_place])
	if GameState.player_hp != GameState.effective_max_hp():
		bad.append("hp %d != 실효 %d" % [GameState.player_hp, GameState.effective_max_hp()])
	GameState.record_route_choice(RouteData.get_route_by_id("route_cooling"), "")
	if GameState.hall_place != 0 or GameState.hall_falls != 0 or not GameState.hall_foes.is_empty():
		bad.append("다음 방으로 넘어왔는데 닿은 자리가 남았다")
	GameState.register_death()
	if GameState.death_restart_in_place:
		bad.append("다음 방에서도 제자리에서 다시 한다")
	_check("A. 선로의 방은 닿은 자리에서 다시 하고, 다른 방으로 이어지지 않는다", bad.is_empty(), str(bad))
	# 14-1 예외 · 보스전 사망은 제자리(리셋은 페이즈만).
	GameState.start_main_game()
	_greedy_to(13)
	GameState.current_stage = 14
	GameState.route_history.append("route_core_recovery")
	GameState.current_route_id = "route_core_recovery"
	GameState.rival_phase_reached = 2
	GameState.register_death()
	_check("A2. 14-1 사망 = 제자리", GameState.current_stage == 14,
		"stage=%d" % GameState.current_stage)

# B. 처리 4종 그리디 완주 풀 하한.
func _sweep_pool_floor() -> void:
	for disposal in ["extract", "destroy", "conceal", "leave"]:
		GameState.start_main_game()
		GameState.disposal_choice = disposal
		var empty_at: int = _greedy_to(14)
		_check("B. 그리디 완주 풀 하한(%s)" % disposal, empty_at < 0,
			"stage %d 풀 0" % empty_at)

# C. 잠금·HP 하한.
func _sweep_hp_locks() -> void:
	GameState.start_main_game()
	var bad: Array = []
	for max_hp in [3, 4, 5, 6]:
		GameState.player_max_hp = max_hp
		GameState.rival_locks_broken = 0
		for act in 5:
			GameState.current_stage = GameState.act_start_stage(act)
			var eff: int = GameState.effective_max_hp()
			var locks: int = GameState.rival_locks_active()
			if eff < 2:
				bad.append("max%d act%d 실효 %d" % [max_hp, act + 1, eff])
			if eff + locks != max_hp and locks < (1 if act >= 3 else 0):
				bad.append("max%d act%d 잠금 정합 locks=%d" % [max_hp, act + 1, locks])
	_check("C. 실효 최대 HP ≥ 2 (max 3~6 × 전 막)", bad.is_empty(), str(bad))

# D. 런 직렬화 왕복(인메모리).
func _sweep_run_roundtrip() -> void:
	GameState.start_main_game()
	GameState.current_stage = 7
	GameState.route_history = []
	for i in 7:
		GameState.route_history.append("r%d" % i)
	GameState.score = 1234
	GameState.skills["fire_boost"] = 2
	GameState.player_max_hp = 4
	GameState.player_hp = 2
	GameState.disposal_choice = "conceal"
	var cf := ConfigFile.new()
	GameState._store_run_state(cf, "run")
	GameState.start_main_game()   # 상태 오염(리셋)
	GameState._restore_run_state(cf, "run")
	var ok: bool = GameState.current_stage == 7 \
		and GameState.route_history.size() == 7 \
		and GameState.score == 1234 \
		and int(GameState.skills.get("fire_boost", 0)) == 2 \
		and GameState.player_max_hp == 4 and GameState.player_hp == 2 \
		and GameState.disposal_choice == "conceal"
	_check("D. 런 직렬화 왕복", ok,
		"stage=%d hist=%d score=%d" % [GameState.current_stage, GameState.route_history.size(), GameState.score])

# E. 오버레이 pause/time_scale 복원.
func _sweep_overlay_pause() -> void:
	GameState.start_main_game()
	# 컷씬 · 열고 전체 건너뛰기 → pause 복원.
	var sd := StoryDialogue.new()
	sd.open([{"who": "veil", "text": "점검용 문장입니다."}])
	add_child(sd)
	await get_tree().process_frame
	var paused_mid: bool = get_tree().paused
	sd.call("_skip_all")
	await get_tree().create_timer(0.5).timeout
	_check("E1. 컷씬 pause 복원", paused_mid and not get_tree().paused,
		"mid=%s after=%s" % [paused_mid, get_tree().paused])
	# 문서 오버레이 · 열고 닫기 → pause 복원(_start_finalize 내부 1.4s 대기 포함 여유).
	var doc := ArcturusDocumentOverlay.new()
	add_child(doc)
	doc.show_doc([{"text": "점검", "kind": "title"}])
	await get_tree().create_timer(0.5).timeout
	var paused_doc: bool = get_tree().paused
	doc.call("_start_finalize")
	await get_tree().create_timer(2.9).timeout
	_check("E2. 문서 pause 복원", paused_doc and not get_tree().paused,
		"mid=%s after=%s" % [paused_doc, get_tree().paused])
	_check("E3. time_scale 복원", is_equal_approx(Engine.time_scale, 1.0),
		"time_scale=%f" % Engine.time_scale)

# F. 적 배치. 어긴 방만 한 줄씩 찍는다.
func _sweep_placement() -> void:
	var rooms: int = 0
	var broken: Array = []
	for r in RouteData.every_place():
		var route: Dictionary = r
		var rid: String = str(route.get("id", ""))
		var act: int = GameState.act_for_stage(int(route.get("min_stage", (route.get("available_stages", [0]) as Array)[0])))
		var raw: Dictionary = MapData._layout_raw(rid)
		var segs: Array = raw.get("segments", [raw])
		for i in segs.size():
			rooms += 1
			var bad: Array = PlacementRules.check(rid, act, MapData.room(rid, i), i)
			if not bad.is_empty():
				broken.append("%s:%d" % [rid, i])
				for line in bad:
					print("[SWEEP]   %s:%d %s" % [rid, i, line])
	_check("F. 적 배치 규칙(%d방)" % rooms, broken.is_empty(), str(broken))
	# 되짚어 나가는 길은 이번 판에 지난 방으로 짓는다. 어느 방을 지나왔어도 차나 상자 속에 사람이 서지 않아야 한다.
	broken.clear()
	var pairs: int = 0
	for late: String in MapsHome.LATE:
		for other: String in MapsHome.MID.keys() + MapsHome.LATE.keys():
			if other == late:
				continue
			pairs += 1
			GameState.route_history.assign([other, late])
			for rid: String in ["route_escape_extract", "route_escape_destroy"]:
				var segs: Array = MapData._layout_raw(rid)["segments"]
				for i in segs.size():
					for line in PlacementRules.check(rid, 4, segs[i]):
						broken.append("%s %s, %s:%d %s" % [other, late, rid, i, line])
	GameState.route_history.clear()
	_check("F2. 지나온 방이 달라도 되짚는 길의 배치가 규칙을 지킨다(%d쌍)" % pairs, broken.is_empty(), "\n[SWEEP]   ".join(PackedStringArray(broken)))

# 나가는 문 앞을 발판이 가로지르지 않는다. 새 그림에서 문은 사람이 지나갈 크기로 뚫려 있어, 그 앞에 널이 걸쳐 있으면 들어갈 수 없는 문으로 보인다.
func _sweep_exits() -> void:
	var broken: Array = []
	for r in RouteData.ALL_ROUTES:
		var rid: String = str((r as Dictionary).get("id", ""))
		var raw: Dictionary = MapData._layout_raw(rid)
		var segs: Array = raw.get("segments", [raw])
		for i in segs.size():
			var map: Dictionary = segs[i]
			if ["ENEMY_CLEAR", "SEQUENCE"].has(str(map.get("goal_type", "POSITION"))):
				continue
			var at: Vector2 = map.get("goal_pos", Vector2.ZERO)
			if at == Vector2.ZERO:
				at = Vector2((map["world_size"] as Vector2).x - 80.0, MapData.ground_y(map) - 60.0)
			var foot: float = at.y + StageClear.door_foot(map, at)
			var hole := Rect2(at.x - 34.0, foot - 162.0, 68.0, 150.0)
			for e in map.get("platforms", []):
				var pos: Vector2 = (e as Dictionary)["pos"]
				var wide: float = float((e as Dictionary)["w"])
				if hole.intersects(Rect2(pos.x - wide * 0.5, pos.y, wide, 10.0)):
					broken.append("%s:%d" % [rid, i])
					print("[SWEEP]   %s:%d 문 x %.0f~%.0f, 발판 x %.0f~%.0f 높이 %.0f" % [rid, i, hole.position.x, hole.end.x, pos.x - wide * 0.5, pos.x + wide * 0.5, foot - pos.y])
	_check("H. 나가는 문 앞이 비어 있음", broken.is_empty(), str(broken))

# 게임이 읽는 번역 묶음(locale/book.bin)이 .po 와 같은 말을 돌려주는지 모든 문장으로 견준다.
# 묶음은 원문과 번역을 차례로만 맞추므로, 한 칸이라도 밀리면 화면의 모든 글이 엉뚱한 번역으로 바뀐다.
func _sweep_book() -> void:
	var seen: int = 0
	var bad: Array = []
	for l in Loc.LANGS:
		var code: String = str((l as Array)[0])
		if code == "ko":
			continue
		if not Loc.has(code) or not Loc._index.has(code):
			bad.append("%s 가 묶음에 없음" % code)
			continue
		var from_po: Translation = load(Loc.path_of(code)) as Translation
		var from_book: Translation = Loc._open(code)
		if from_po.get_message_count() != from_book.get_message_count():
			bad.append("%s 문장 수 %d 와 %d" % [code, from_po.get_message_count(), from_book.get_message_count()])
		for key in from_po.get_message_list():
			seen += 1
			if from_po.get_message(key) != from_book.get_message(key):
				bad.append("%s %s" % [code, str(key).left(24)])
	_check("번역 묶음이 .po 와 같음(%d문장)" % seen, bad.is_empty() and seen > 8000, ", ".join(PackedStringArray(bad.slice(0, 6))))

# G. 구운 그림과 지금 배치 · 다르면 그 방은 게임에서 예전 그림으로 나온다. 다시 굽거나(bake.py shoot, pack), 그림이 그대로 맞으면
# python tools/bake/roomfile.py mark <방> 으로 지문만 새로 적는다.
func _sweep_marks() -> void:
	var seen: int = 0
	var bad: Array = []
	for id: String in RoomList.FILES:
		if not id.begins_with("rooms/"):
			continue
		var home: Array = RoomMark.room_of(id.trim_prefix("rooms/"))
		if home.is_empty():                               # 훈련장은 맵 자료에 없다
			continue
		seen += 1
		if not RoomList.LAID.has(id.trim_prefix("rooms/")):
			bad.append("%s 에 지문이 없음" % id)
		elif not RoomMark.fresh(str(home[0]), int(home[1])):
			bad.append("%s 의 배치가 바뀜" % id)
	_check("구운 방의 그림이 지금 배치와 맞음(방 %d개)" % seen, bad.is_empty() and seen > 40, ", ".join(PackedStringArray(bad)))

# I. 어두운 방의 수 · 나머지는 밝고 빠른 방으로 둔다(2026-12-25 사용자 확정). 더 넣으려면 그 막의 다른 어두운 방을 밝힌다.
func _sweep_dark() -> void:
	var by_act: Dictionary = {}
	for r in RouteData.ALL_ROUTES:
		var route: Dictionary = r
		var rid: String = str(route.get("id", ""))
		if not MapData.is_dark(rid):
			continue
		var act: int = GameState.act_for_stage(int(route.get("min_stage", (route.get("available_stages", [0]) as Array)[0])))
		by_act[act] = by_act.get(act, []) + [rid]
	_check("I. 어두운 방은 막마다 둘까지", by_act.values().all(func(ids: Array) -> bool: return ids.size() <= 2), str(by_act))
