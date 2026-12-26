class_name StageClear
extends StageModule
# 골과 클리어: 출구, 전멸형 맵의 클리어 판정, 방 체인의 다음 방, 클리어 연출과 정산 배너, 회수 문서와 에필로그, 다음 장면.
# Stage._ready 가 _build_goal 을 부른다. 출구에 닿거나(_on_goal_reached) 적이 다 쓰러지면(StageWaves 가 _on_arena_cleared 를 부른다)
# _trigger_stage_clear, _begin_clear_sequence, _transition_after_clear 순서로 이어진다.
#
# - 클리어 연출 동안 게임은 멈추지 않는다. 스스로 다가오는 위협을 새로 만들면 _trigger_stage_clear 에서 함께 멈춘다.

# 클리어 정산 · 클리어 페이드(레이어 38) 위(39)의 검은 화면에 수행 보너스와 보상을 적는다(ClearBoard).
# 암전된 화면 위의 정산 비트로 읽히는 게 의도(5차 피드백 "보너스 있었는지도 못 느꼈음" 해소).
# pause(레벨업 카드)에도 살아야 하므로 ALWAYS. 씬 전환 시 Stage와 함께 정리.
func _show_clear_banner(lines: Array, veil_line: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 39
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(layer)
	var holder := CenterContainer.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(holder)
	holder.add_child(ClearBoard.of(lines, veil_line, GameState.score))
	# 사운드 · 수행 보너스가 있을 때만 짧은 클리어 스팅(도배 방지: 종류 보상 단독은 무음).
	for ln in lines:
		if bool((ln as Dictionary).get("perf", false)):
			SfxPlayer.play("challenge_clear", -8.0)
			break
	# 수명 · 홀드 뒤 페이드 아웃(씬 전환이 먼저 오면 Stage와 함께 정리되고, 암전 위라 잘림이 안 보인다).
	var out := holder.create_tween()
	out.tween_interval(2.6)
	out.tween_property(holder, "modulate:a", 0.0, 0.4)
	out.tween_callback(layer.queue_free)

func _build_goal() -> void:
	match host._goal_type:
		"POSITION":
			_build_goal_position()
		"ENEMY_CLEAR":
			_setup_arena_clear_tracking()
			_bolt(true)
			if bool(host._map_data.get("rival_boss", false)):
				host.rival_director = RivalBossDirector.new()
				host.rival_director.name = "RivalBossDirector"
				host.rival_director.host = host
				host.add_child(host.rival_director)
				host.rival_director._init_rival_boss()
		"SEQUENCE":
			pass  # ??? 등 · 자체 종료 로직
		_:
			_build_goal_position()

# 출구 그림의 하단(골 자리에서 잰 높이). 방을 굽는 도구(tools/bake/Devices.gd 의 place)도 이것으로 문을 놓는다.
# 판정 하단(+100)이 *받침면* 아래로 박히는 만큼 줄인다(최소 높이 보장).
# 받침면 = 지면(단이 있으면 그 윗면) 또는 골 바로 아래 발판 top(발판 위 출구가 발판을 뚫고 내려와 보이던
# 붕괴 샤프트 출구 데크 사건, 2026-08-20 사용자). 골 x를 덮는 발판 중 골 중심 아래 최상단.
static func door_foot(map: Dictionary, pos: Vector2) -> float:
	var floor_y: float = MapData.floor_top(map, pos.x)
	var support_y: float = floor_y
	for p_entry in map.get("platforms", []):
		var pd: Dictionary = p_entry
		var pp: Vector2 = pd.get("pos", Vector2.ZERO)
		var pw: float = float(pd.get("w", 0.0))
		if absf(pp.x - pos.x) <= pw * 0.5 and pp.y >= pos.y:
			support_y = minf(support_y, pp.y)
	var vbot: float = clampf(100.0 - maxf(0.0, (pos.y + 100.0) - support_y), 30.0, 100.0)
	# 발판 위 출구는 판정 하단이 발판 윗면보다 조금 떠 있다. 문턱이 허공에 뜨지 않게 그림만 윗면까지 내린다.
	var sill: float = (support_y - (0.0 if support_y >= floor_y else 12.0)) - pos.y
	return sill if sill > vbot and sill - vbot < 40.0 else vbot

# 적을 다 정리해야 열리는 방의 문을 잠그고 푼다. 문이 그려진 방(BakedRoom.bolt)에서만 하고, 그림과 소리뿐이라 판정은 없다.
func _bolt(shut: bool) -> void:
	if BakedRoom.live != null and BakedRoom.live.bolt(shut):
		SfxPlayer.play("shutter" if shut else "gate_unlock", -10.0, 1.0, "room_shut" if shut else "room_free")      # 그림이 내는 소리라 제 주사위로 고른다(SfxPlayer.BY_PICTURE)

# 요원이 출구의 문 안으로 걸어 들어간다. 문에 닿아서 끝난 방에서만 한다.
func _walk_out() -> ExitWalk:
	if _door == Vector2.ZERO or host.player == null or not is_instance_valid(host.player):
		return null
	return ExitWalk.lead(host.player as Player, _door)

# 문턱을 넘는 것을 보여 주고 나서 화면을 어둡게 한다. dark 는 어두워지는 데 드는 시간이다.
func _leave(dark: float) -> bool:
	var walk: ExitWalk = _walk_out()
	if walk != null and not await walk.until_inside(host):
		return false
	_do_clear_fade(dark)
	return await rest(dark + 0.05)

var _door: Vector2 = Vector2.ZERO          # 출구의 문턱 가운데

func _build_goal_position() -> void:
	var goal := Area2D.new()
	goal.collision_layer = 0
	goal.collision_mask = 2
	# MapData에서 명시한 goal_pos 사용 (없으면 우측 끝 폴백)
	var pos: Vector2 = host._goal_pos
	if pos == Vector2.ZERO:
		pos = Vector2(host.STAGE_LENGTH - 80.0, host.GROUND_Y - 60.0)
	goal.position = pos
	host.add_child(goal)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(60.0, 200.0)
	col.shape = shape
	goal.add_child(col)
	# 출구 그림은 StageProps.exit_door(2026-12-22). 빛이 쏟아지는 열린 문과 불 켜진 표지다.
	# 그림 = 판정의 부분집합(사용자 2026-08-18 "그림이랑 판정 위치 같게 · 그림을 줄여라"):
	# 예전엔 지면 박힘을 비주얼 *이동*으로 보정해 그림과 판정이 어긋났다. 이제 이동 없이
	# 문 하단을 지면에 클램프해 *축소*하고, 빛기둥·글로우 폭도 판정 폭(60)에 맞춘다.
	var vis := Node2D.new()
	goal.add_child(vis)
	var foot: float = door_foot(host._map_data, pos)
	_door = pos + Vector2(0.0, foot)
	StageProps.exit_door(vis, foot)
	goal.body_entered.connect(_on_goal_reached)

# 요원이 쓰러지는 사이(StageDeath)에는 출구에 닿거나 마지막 적이 쓰러져도 깬 것이 아니다. 쓰러진 순간 막의 처음으로
# 되돌려 적었으므로, 여기서 깬 것으로 치면 사망 화면 뒤에서 다음 스테이지로 넘어가고 경로 기록이 스테이지 수와 어긋난다.
func _on_goal_reached(body: Node) -> void:
	if host.goal_reached or host._death_beat_active:
		return
	if not (body is CharacterBody2D and body == host.player):
		return
	# 도전 방: 실패 상태에선 골 도달해도 보너스 없음 (이미 fail 분기로 처리됨)
	if host.challenge.challenge_active and not host.challenge.challenge_failed:
		GameState.add_xp(host.challenge.challenge_xp_on_clear, false)
		host.subtitles._show_veil_subtitle(VeilDialogue.banded("통신 돌아왔습니다. 혼자서 빠져나오셨네요.", "통신 돌아왔어요. 저 없이도 잘하시네요. 그래도 저는 계속 말할 거예요."), 2.5)
	host.goal_reached = true
	VeilFace.feel("glad", 2.4)
	if NightRules.trial:
		host.night.finish()
		return
	if host.hall.finish():
		return
	GameState.profile_stage_end(_profile_alive_enemies())
	# 연습장 · 출구 도달 = 세계 정지(설정 조작 중 수위·열차 등 해저드에 죽는 것 방지,
	# 사용자 2026-08-17). 패널(PROCESS_MODE_ALWAYS)은 계속 조작 가능 · F1 여닫기나 패널의
	# 맵/스테이지 변경(reload가 paused 해제)으로 재개.
	if GameState.playground_active:
		if TexSample.tour != null:
			_tour_on(0.0)
			return
		host.get_tree().paused = true
		var note: AlertPlate = AlertPlate.of("출구에 닿았습니다. F1 패널에서 계속할 수 있습니다.", Color(1.0, 0.84, 0.44), "연습장", Color(1.0, 0.84, 0.44))
		note.process_mode = Node.PROCESS_MODE_ALWAYS
		host.hud.strip.add_child(note)
		note.run(9999.0)
		return
	# 방 체인 · 마지막 방이 아니면 스테이지 클리어가 아니라 다음 방으로 문 전환.
	if int(host._map_data.get("segment_count", 1)) > int(host._map_data.get("segment_index", 0)) + 1:
		_begin_segment_transition()
		return
	_trigger_stage_clear()

# 방을 차례로 둘러보는 중(TexSample)에는 연습장처럼 세우지 않는다. 요원이 문으로 걸어 나가는 것까지 보여 주고 다음 방으로 간다.
func _tour_on(wait: float) -> void:
	GameState.restrict_combat_input = true
	if host.gimmicks._chase_hazard != null and is_instance_valid(host.gimmicks._chase_hazard):
		host.gimmicks._chase_hazard.halt()
	if host.player != null and is_instance_valid(host.player):
		host.player.set("clear_protect", true)
	if wait > 0.0 and not await rest(wait):
		return
	SfxPlayer.play("hatch_open")
	if not await _leave(0.55) or not await until_calm():
		return
	TexSample.tour.next_room()

# 방 체인 전환(map_identity_rework §2) · RouteMap/Briefing 없이 짧은 문 전환으로 다음 방 로드.
# XP·HP·성장은 GameState 소유라 유지되고, 스테이지 타이머는 record_route_choice 기준이라 체인
# 합산이 자동이다([RUN] 로그·정산도 한 스테이지로 잡힘). 클리어 챔·발광·토스트·on_stage_clear는
# 마지막 방에서만 · 중간 방은 "지나간다"로 읽혀야 한다. 사망은 register_death가 세그먼트를
# 0으로 되돌려 체인 첫 방부터 재개.
func _begin_segment_transition() -> void:
	GameState.restrict_combat_input = true
	# 전환 연출 중 잔여 위협 무력화 · 클리어 시퀀스와 같은 함정(known_issues 2026-08-16) 예방.
	if host.gimmicks._chase_hazard != null and is_instance_valid(host.gimmicks._chase_hazard):
		host.gimmicks._chase_hazard.halt()
	if host.player != null and is_instance_valid(host.player):
		host.player.set("clear_protect", true)
	# 처치 드롭 회수 · 클리어 시퀀스와 동일한 자연 흡수 + 전환 직전 낙오분 수집(placed 제외).
	if host.player != null and is_instance_valid(host.player):
		for orb in host.get_tree().get_nodes_in_group("exp_orb"):
			if orb is Node2D and not orb.is_queued_for_deletion() and not (orb as Node2D).get("placed"):
				(orb as Node2D).set("spawn_anim_t", 1.0)
				(orb as Node2D).set("attract_range", 999999.0)
	SfxPlayer.play("hatch_open")
	RoomPages.open(RoomPages.ahead())      # 화면이 어두워지는 동안 다음 방의 그림을 푼다
	if not await _leave(0.55):
		return
	for orb in host.get_tree().get_nodes_in_group("exp_orb"):
		if orb is Node2D and not orb.is_queued_for_deletion() and not (orb as Node2D).get("placed"):
			(orb as Node2D).call("_collect")
	# 중간 방에서 레벨업 오브를 먹었을 수 있다 · 오버레이 정리 전 전환 금지(빈 화면 freeze 함정).
	if not await until_calm():
		return
	GameState.note_segment_split()   # 방별 타이머(상세 런 로그)
	if GameState.dock_due() and str(GameState.room_ahead()[0]) == GameState.DOCK:
		GameState.enter_dock()
	else:
		GameState.current_segment += 1
	# 봇 계측(BotRunner) 중엔 씬 전환이 러너 씬을 파괴한다 · 러너가 다음 방을 직접 띄운다.
	if GameState.bot_headless:
		return
	SceneRouter.go(host.get_tree(), SceneRouter.STAGE)

func _setup_arena_clear_tracking() -> void:
	# ARENA · _spawn_enemies가 끝난 시점이라 group에 등록된 적 수가 곧 카운트.
	host._enemies_remaining = host.get_tree().get_nodes_in_group("enemy").size()
	if host._enemies_remaining <= 0:
		# 적 없는 ARENA (이상 케이스) · 즉시 클리어
		call_deferred("_on_arena_cleared")

# 플레이 습관 프로필 · 클리어 시점 생존 적 수(전멸 성향 hunt_ratio 분모).
func _profile_alive_enemies() -> int:
	var n: int = 0
	for e in host.get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and e is Node2D and not bool((e as Node2D).get("dead")) \
				and not bool((e as Node2D).get("harmless")):
			n += 1
	return n

func _on_arena_cleared() -> void:
	if host.goal_reached or host._death_beat_active:
		return
	host.goal_reached = true
	_bolt(false)
	GameState.profile_stage_end(_profile_alive_enemies())
	# 방어 맵 · 코어를 "확보" 상태로 굳혀 잔여 드레인/경보 정지.
	if host.gimmicks._defense_core != null and is_instance_valid(host.gimmicks._defense_core):
		host.gimmicks._defense_core.set_secured()
	# ARENA 클리어 보너스 XP · MapData arena_clear_xp
	var data: Dictionary = MapData.get_layout(GameState.current_route_id)
	var bonus_xp: int = int(data.get("arena_clear_xp", 0))
	if bonus_xp > 0:
		GameState.add_xp(bonus_xp, false)
	_trigger_stage_clear()

# 스테이지의 마지막 문으로 나간다. 걸린 시간을 돌려주고, 그사이에 방이 없어졌으면 음수다.
# 발판 밑에서 닿은 것처럼 문까지 갈 수 없는 자리였으면 그 자리에서 빛나며 사라진다.
func _go_out() -> float:
	var walk: ExitWalk = _walk_out()
	if walk == null:
		_play_clear_player_fx()
		return 0.0
	if not await walk.until_inside(host):
		return -1.0
	if not walk.inside:
		_play_clear_player_fx()
	return walk.spent

# 클리어 시 캐릭터 백색 발광 → 떠오르며 소멸 + 확장 링(출구로 빠져나가는 임팩트).
func _play_clear_player_fx() -> void:
	if host.player == null or not is_instance_valid(host.player):
		return
	var ppos: Vector2 = host.player.global_position
	# 캐릭터 과노출 백색 발광 → 알파 소멸
	var tw := host.player.create_tween()
	tw.tween_property(host.player, "modulate", Color(2.6, 2.6, 3.0, 1.0), 0.15)
	tw.tween_property(host.player, "modulate:a", 0.0, 0.7)
	Fx.shockwave(host, ppos, 144.0, Color(0.9, 0.95, 1.0))

# 평화주의 이스터에그 판정 · 통과형(POSITION) 맵에 적이 있었는데 한 발도 안 쐈고, 런당 첫 인정일 때.
# ENEMY_CLEAR/보스는 안 쏘고 클리어가 불가/무의미해 제외. 서사용 맵(탈출로·??? 방)도 제외.
func _check_pacifist_clear() -> bool:
	if GameState.pacifist_line_shown or GameState.playground_active:
		return false
	if host._goal_type != "POSITION" or not host.waves._had_enemies or host.challenge.challenge_active:
		return false
	if GameState.current_route_id == "route_hidden" or GameState.current_route_id.begins_with("route_escape"):
		return false
	if host.player == null or not is_instance_valid(host.player):
		return false
	return int(host.player.get("shots_fired")) == 0

func _trigger_stage_clear() -> void:
	# 추격 벽 정지: 클리어 연출(입력 락 + 페이드 + 엔딩 멘트) 동안 게임이 pause되지 않아
	# 벽이 계속 전진해 연출 중 사망 판정이 떴다(사용자 2026-08-16, 붕괴 회랑 엔딩 중 사망).
	if host.gimmicks._chase_hazard != null and is_instance_valid(host.gimmicks._chase_hazard):
		host.gimmicks._chase_hazard.halt()
	if GameState.playground_active:
		if TexSample.tour != null:
			_tour_on(2.0)
			return
		# 연습장에선 자동 진행 안 함 · 패널에서 직접 다음 stage/route 선택
		_show_playground_clear_msg()
		return
	if GameState.dock_due():             # 막 2를 마치면 승강장으로 이어진다. 스테이지는 거기에서 열차를 타야 끝난다
		_begin_segment_transition()
		return
	# 클리어 시 즉시 씬 전환 대신 짧은 연출 · XP orb 자동 흡수 + 페이드.
	# 보스/도전방에선 VEIL 대사도 들을 수 있게 더 긴 딜레이.
	_begin_clear_sequence()

# 클리어 시퀀스 · 입력 락 + XP orb 흡수 + 페이드 + delay 후 다음 단계.
# 사용자 피드백: "도전방에서 마지막 적 처치 시 XP 못 먹고 바로 맵 선택으로"
# 보스/ARENA · 2.6s, 일반 골 · 1.0s.
func _begin_clear_sequence() -> void:
	# 도전방은 별도 챔, 일반 stage clear는 stage_clear_chime.
	if host.challenge.challenge_active and not host.challenge.challenge_failed:
		SfxPlayer.play("challenge_clear")
	elif GameState.current_route_id == "route_lab":
		pass   # §7 SENTINEL reveal · 승리 챔 억제(한 박자 정적). 보스 죽는 소리만 여운으로 남긴다.
	else:
		SfxPlayer.play("stage_clear_chime")
	GameState.restrict_combat_input = true
	# 클리어 연출 보호: 연출 동안 pause가 없어 잔여 위협(추격 벽·탄·빔·증기)이 플레이어를
	# 죽일 수 있다(사용자 2026-08-16, 붕괴 회랑 엔딩 멘트 중 사망). 씬 전환까지 피격 무시.
	if host.player != null and is_instance_valid(host.player):
		host.player.set("clear_protect", true)
	# 클리어 시각 임팩트 · 일반 골(출구 도달) 클리어에서 캐릭터가 백색 발광하며 소멸(피드백: 클리어
	# 피드백이 소리뿐이라 약함). 보스(lab, 회수 연출)·ARENA는 후속 비트가 있어 제외.
	var _is_arena_fx: bool = host.challenge.challenge_active or host._goal_type == "ENEMY_CLEAR"
	var by_door: bool = host._goal_type == "POSITION" and not _is_arena_fx and GameState.current_route_id != "route_lab"
	# 남은 "처치 드롭" XP orb 회수 · 마지막 처치가 곧 클리어인 맵(ENEMY_CLEAR)에서 그 드롭이
	# 씬 전환으로 버려지지 않게. 종전의 "곁 순간이동 + 금빛 궤적 라인"은 시체와 캐릭터를 잇는
	# 노란 선으로 읽히는 노이즈였다(2026-08-15 지적 2회 → 라인 폐지). 대신 **자연 흡수**:
	# 흡인 반경을 전역으로 풀어 오브가 스스로 날아와 먹힌다(가속 흡인, 최대 1500/s). 클리어 딜레이
	# 안에 못 닿을 원거리 미수집 오브만 소리 없이 곁으로 옮긴다. 배치형(placed)은 종전대로 제외
	# (게이트 오브 등 유인 설계 보호, 2026-08-11).
	if host.player != null and is_instance_valid(host.player):
		for orb in host.get_tree().get_nodes_in_group("exp_orb"):
			if not (orb is Node2D) or orb.is_queued_for_deletion():
				continue
			var o := orb as Node2D
			if o.get("placed"):
				continue
			o.set("spawn_anim_t", 1.0)
			if o.global_position.distance_to(host.player.global_position) > 380.0:
				o.global_position = host.player.global_position + Vector2(randf_range(-60.0, 60.0), -90.0)
			o.set("attract_range", 999999.0)
	var is_arena: bool = host.challenge.challenge_active or host._goal_type == "ENEMY_CLEAR"
	var delay: float = 2.6 if is_arena else 1.0
	# 이스터에그(평화주의) · 적이 있던 통과형 맵을 한 발도 안 쏘고 클리어. 런당 1회 VEIL 인정.
	if _check_pacifist_clear():
		GameState.pacifist_line_shown = true
		delay = maxf(delay, 3.2)   # 대사 읽을 여유
		host.subtitles._show_veil_subtitle(VeilDialogue.banded("한 발도 안 쏘고 지나오셨습니다. 탄약 기록이 깨끗합니다.", "한 발도 안 쏘고 지나왔네요. 보고서에 쓸 게 없어졌어요."), 3.0)
	# 회수 문서 연출(ArcturusDocumentOverlay, layer 25)이 클리어 후 화면을 덮는 맵은 클리어 페이드
	# (layer 38)가 문서를 가린다 → 페이드 생략(문서 자체 배경으로 어두워짐). ④ 이후 종이 문서는
	# 스토리 lab 경로에만 남고, core_recovery는 터널 씬으로 전환이라 페이드가 자연스러운 이음새
	# (터널이 검은 화면에서 페이드 인).
	var doc_next: bool = GameState.current_route_id == "route_lab"
	if by_door:
		var spent: float = await _go_out()
		if spent < 0.0:
			return
		delay = maxf(delay - spent, 0.75)        # 문턱을 넘은 뒤에 화면이 어두워져야 들어가는 것이 보인다
	if not await host.hall.last_words():
		return
	if not doc_next:
		_do_clear_fade(delay)
	if not await rest(delay):
		return
	# 흡수 낙오분 안전망 · 딜레이 안에 못 날아온 처치 드롭은 전환 직전 즉시 수집(XP 유실 방지).
	for orb in host.get_tree().get_nodes_in_group("exp_orb"):
		if orb is Node2D and not orb.is_queued_for_deletion() and not (orb as Node2D).get("placed"):
			(orb as Node2D).call("_collect")
	# 보스 처치 직후 보스가 떨군 orb로 mid-stage 레벨업이 떠있을 수 있다. 그 사이에
	# _on_arena_cleared(deferred)가 진행되어 transition이 먼저 일어나면 LevelUpOverlay
	# 가 사라진 채 paused만 남아 다음 씬(Briefing)이 freeze된다(사용자 보고: 스토리
	# 모드 보스 후 stage 5/5만 뜨는 빈 화면). 따라서 mid-stage 레벨업이 정리될 때까지
	# 여기서 대기.
	if not await until_calm():
		return
	# §7 SENTINEL reveal · 라이벌 첫 발화 시퀀스가 끝나야 회수(recovery/처리선택)로 넘어간다.
	# (lab 전용. 다른 맵은 _sentinel_reveal_done을 안 봐 영향 없음.) guard = 소프트락 방지 상한.
	if GameState.current_route_id == "route_lab":
		var reveal_guard: float = 0.0
		while (host.sentinel_director == null or not host.sentinel_director._sentinel_reveal_done) and reveal_guard < 14.0:
			await host.get_tree().process_frame
			if not host.is_inside_tree():
				return
			# 컷씬(StoryDialogue)이나 멈춤 메뉴가 떠 있는 동안은 상한을 세지 않는다 · 천천히 읽는 플레이어에게
			# 14s가 차서 회수 단계가 컷씬 밑으로 진행되는 사고 방지(process_frame은 pause 무시).
			if not host.get_tree().paused:
				reveal_guard += host.get_process_delta_time()
	GameState.restrict_combat_input = false
	var leveled: bool = GameState.on_stage_clear()
	# 클리어 정산 배너(2026-08-25 5차 피드백 "있었는지도 못 느꼈음") · 종전의 월드 토스트·자막(20)은
	# 클리어 페이드(레이어 38) 밑에 깔린 채 직후 씬 전환에 잘려 사실상 안 보였다. 페이드 위
	# 레이어(39)의 화면 배너로 올리고, 배너가 있으면 전환을 잠깐 잡아 읽을 시간을 만든다.
	# ("단일 기록" 토스트는 2026-08-23 통일로 폐지 · 솜씨 축은 무피격/전원 처치가 담당.)
	var banner_lines: Array = []
	if GameState.last_clear_challenge:
		banner_lines.append({"text": "도전 완수\n보상 추가", "perf": false})
	elif GameState.last_clear_reward_note != "":
		# 종류 보상(기록·정찰)은 지급 순간이 안 보이면 없는 것과 같다 · 위 카드가 없을 때 표시.
		banner_lines.append({"text": GameState.last_clear_reward_note, "perf": false})
	# 수행 보너스(2026-08-23 사용자) · 무피격 / 전원 처치는 위 카드와 별개로 위에 쌓인다.
	if GameState.last_clear_nohit:
		banner_lines.append({"text": "한 번도 맞지 않음  +150", "perf": true})
	if GameState.last_clear_allkill:
		banner_lines.append({"text": "경비 모두 처치  +150", "perf": true})
	# VEIL 수행 멘트 · 매 스테이지 도배 방지(3스테이지 간격). 자막 스택(레이어 20)은 페이드에
	# 가려지므로 배너의 부속 줄로 함께 올린다.
	var veil_line: String = ""
	if (GameState.last_clear_nohit or GameState.last_clear_allkill) \
			and GameState.current_stage - GameState.bonus_line_last_stage >= 3:
		GameState.bonus_line_last_stage = GameState.current_stage
		if GameState.last_clear_nohit:
			# EN: "You didn't take a single hit in that sector."
			veil_line = VeilDialogue.banded("이번 구역에서 한 대도 안 맞으셨습니다.", "한 대도 안 맞았네요. 제가 할 말이 없는데요.")
		else:
			# EN: "Every guard in the sector's down. Nobody left behind us."
			veil_line = VeilDialogue.banded("구역 경비를 전부 정리했습니다. 뒤에 남은 적은 없습니다.", "경비를 전부 정리했네요. 뒤는 안 봐도 되겠어요.")
	if not banner_lines.is_empty():
		var any_perf0: bool = GameState.last_clear_nohit or GameState.last_clear_allkill
		_show_clear_banner(banner_lines, veil_line)
		# 읽을 시간 · 수행 보너스는 정산 비트로 길게, 종류 보상 단독은 짧게.
		if not await rest(1.6 if any_perf0 else 1.0):
			return
	# 보스(route_lab) 또는 최종 스테이지 클리어 후엔 위협 없는 마무리라 스킬 선택이 무의미 ·
	# 카드를 건너뛰고 보스 처치 대사/엔딩(서사 비트)이 보상을 대신한다(사용자 피드백 "1+3").
	var skip_card: bool = GameState.current_route_id == "route_lab" or GameState.current_route_id == "route_core_recovery" or GameState.is_final_stage_done()
	if leveled and not skip_card:
		host.pending_levelup = true
		host.get_tree().paused = true
		var advice: Dictionary = VeilDialogue.get_levelup_advice(GameState.skills, GameState.current_route_tags, GameState.current_route_id)
		host.levelup_overlay = LevelUpOverlay.show(host, advice, _on_clear_levelup_picked)
	else:
		_transition_after_clear()

# 화면 전체 검은색 페이드 · duration의 후반 60% 시간 동안 0 → 0.85로 진행.
# 다음 씬 전환 전에 정리되지 않으니 자연스럽게 검은 화면 → BRIEFING/STAGE 전환.
func _do_clear_fade(duration: float) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 38
	host.add_child(layer)
	var rect := ColorRect.new()
	rect.color = Color(0, 0, 0, 0.0)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)
	var tw := rect.create_tween()
	tw.tween_interval(duration * 0.4)
	tw.tween_property(rect, "color:a", 0.85, duration * 0.6)

func _on_clear_levelup_picked(_picked_id: String) -> void:
	host.levelup_overlay = null
	host.pending_levelup = false
	host.get_tree().paused = false
	_transition_after_clear()

func _transition_after_clear() -> void:
	# 5막 엔드게임(§7.1 · 2026-08-12 ④ 배선): 14-1 보스 클리어는 14-2 코어 대면 터널로 직결
	# (맵 선택 없음). 회수 리드아웃·고백·처리 선택은 터널의 목격 비트로 이주(CoreTunnel).
	# 스토리 모드는 5스테이지 골격이라 예전대로 보스(lab) 직후 종이 문서 경로 유지.
	var is_recovery_stage: bool = GameState.current_route_id == "route_core_recovery"
	var story_boss: bool = GameState.story_mode and GameState.current_route_id == "route_lab"
	if story_boss:
		_play_lab_recovery_and_disposal()
		return
	if is_recovery_stage:
		GameState.core_tunnel_live = true
		SceneRouter.go(host.get_tree(), SceneRouter.CORE_TUNNEL)
		return
	# 메인 SENTINEL(route_lab, 막3): §7 reveal은 처치 시 재생됨 → 처리선택 없이 다음 막(추적)으로 계속.
	if GameState.is_final_stage_done():
		# 최종 스테이지 = 탈출(escape, 양 모드 공통). 엔딩별 에필로그 1챕터를 거쳐 엔딩으로 잇는다.
		_play_final_epilogue()
	else:
		SceneRouter.go(host.get_tree(), SceneRouter.BRIEFING)

# 막3 핵심부(lab) 클라이맥스 · 보스 처치 후: 회수한 드라이브를 문서로 reveal(ArcturusDocumentOverlay
# 재사용) → 처리 선택(DisposalChoiceOverlay 4지선다) → 선택 저장 후 다음 스테이지(탈출 s8)로.
# 대사 문구는 플레이스홀더(사용자 검토 대기). truth_seen(???에서 진실을 이미 본 회차)이면 reveal을
# "이미 안다"는 톤으로 변형(엔딩은 truth_seen이면 처리·신뢰 무관 '진실' 엔딩으로 수렴).
func _play_lab_recovery_and_disposal() -> void:
	GameState.restrict_combat_input = true
	var doc := ArcturusDocumentOverlay.new()
	doc.style = "drive"   # 회수 드라이브 복호화 뷰어 양식(3차 피드백: 문서별 양식 분화)
	host.add_child(doc)
	doc.finished.connect(_on_lab_recovery_doc_done)
	doc.show_doc(_lab_recovery_doc_lines())

func _on_lab_recovery_doc_done() -> void:
	# 문서(기록)가 닫힌 뒤 VEIL 고백 자막 비트 → 처리 선택. 문서 안에 해설·대사를 섞지 않는 구조
	# (사용자 지적 2026-08-10: "문서면 문서답게, 말은 컷씬처럼").
	_play_recovery_confession()

# 회수 문서 직후 VEIL의 고백 · 문서에서 빠진 해설("회수 대상 = VEIL")을 VEIL 자신의 입으로.
# 대사 단일 소스 = VeilDialogue.get_recovery_confession(14-2 터널과 공유). 끝나면 처리 선택.
func _play_recovery_confession() -> void:
	if not await rest(0.6):
		return
	for ln_raw in VeilDialogue.get_recovery_confession(GameState.truth_seen):
		var ln: Dictionary = ln_raw
		var dur: float = float(ln.get("dur", 3.8))
		host.subtitles._show_veil_subtitle(str(ln.get("text", "")), dur)
		if not await rest(dur + 0.6):
			return
	DisposalChoiceOverlay.show(host, _on_disposal_picked)

func _on_disposal_picked(choice_id: String) -> void:
	GameState.disposal_choice = choice_id
	# SceneRouter.go가 paused=false 보장 후 전환 · 탈출(s8) 브리핑으로.
	SceneRouter.go(host.get_tree(), SceneRouter.BRIEFING)

# 회수 드라이브 reveal 문서 · 단일 소스 = VeilDialogue.get_recovery_doc_lines(14-2 터널 리드아웃과
# 공유). 문서는 기록체만, 해설·대사는 고백 비트가 맡는다(사용자 지적 2026-08-10 구조 유지).
func _lab_recovery_doc_lines() -> Array:
	return VeilDialogue.get_recovery_doc_lines()

# 탈출(escape) 클리어 → 엔딩 사이의 에필로그 1챕터. 검은 화면 위 VEIL의 "빠져나온 직후" 한 호흡.
# 엔딩별로 내용이 다르다(처리 결과 반영) · EndingResolver.get_epilogue_lines. ENDING 씬과 동일한 입력
# (disposal/truth/followed/rec)으로 같은 id를 산출하므로 에필로그↔엔딩 본문이 일관된다. (문구 플레이스홀더.)
func _play_final_epilogue() -> void:
	GameState.restrict_combat_input = true
	var ep_layer := CanvasLayer.new()
	ep_layer.layer = 40
	host.add_child(ep_layer)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.03, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.modulate.a = 0.0
	ep_layer.add_child(bg)
	# 한 번에 한 줄. 화면 가운데에 넉넉한 크기로 두고, 길면 뜻이 나뉘는 곳에서 접는다.
	var label: Label = UiKit.para("", UiKit.HEAD, Color(0.86, 0.95, 1.0))
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.offset_left = 80.0
	label.offset_right = -80.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.modulate.a = 0.0
	ep_layer.add_child(label)
	# 검은 화면으로 가라앉히기
	var ft := bg.create_tween()
	ft.tween_property(bg, "modulate:a", 1.0, 1.0)
	await ft.finished
	if not await rest(0.6):
		return
	# 엔딩별 에필로그 · ENDING 씬과 같은 입력으로 resolve해 동일 id의 에필로그를 고른다.
	# effective_followed = 엔딩 화면과 같은 분자(감사 A-5 · 유인 감점 반영). followed_count를
	# 그대로 쓰면 에필로그 hi/lo와 직후 엔딩 화면 판정이 서로 모순될 수 있다.
	var eid: String = EndingResolver.resolve(GameState.disposal_choice, GameState.truth_seen, GameState.effective_followed(), GameState.trust_chances())
	var lines: Array = EndingResolver.get_epilogue_lines(eid)
	for ln in lines:
		label.text = TextUtil.keep_all(UiKit.fold(str(ln), UiKit.HEAD, minf(900.0, host.get_viewport().get_visible_rect().size.x - 160.0)))
		var lt := label.create_tween()
		lt.tween_property(label, "modulate:a", 1.0, 0.6)
		lt.tween_interval(1.9)
		lt.tween_property(label, "modulate:a", 0.0, 0.7)
		await lt.finished
		if not await rest(0.35):
			return
	if not await rest(0.6):
		return
	SceneRouter.go(host.get_tree(), SceneRouter.ENDING)

func _show_playground_clear_msg() -> void:
	var note: AlertPlate = AlertPlate.of("출구에 닿았습니다. 패널에서 다음 설정을 고르세요.", Color(1.0, 0.84, 0.44), "연습장", Color(1.0, 0.84, 0.44))
	host.hud.strip.add_child(note)
	note.run(9999.0)
