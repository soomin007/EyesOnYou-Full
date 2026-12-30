class_name BotDriver
extends Node

# 밸런스 계측용 휴리스틱 플레이 봇(2026-08-17 사용자 요청 "사람 같은 플레이로 테스트").
# v2(2026-08-18 사용자 "봇을 좀 더 나같이"): 일반인 근사에서 **이 사용자 근사**로.
# GameState.get_playstyle()(실플레이 실측 프로필, user://playstyle.cfg)을 읽어 습관을 맞춘다:
#   사냥 성향(hunt_ratio) → 골 직행 대신 근처 적 소탕(사용자 실측: 런당 처치 133 ≈ 전멸)
#   대시(dash_pm) → 이동 중 리듬 대시 + 날아오는 탄 회피 대시
#   공중 사격(air_shot_ratio) → 교전 중 점프 사격 리듬
#   교전 거리(avg_fire_dist) → 사격 개시 거리
# 학습 모델이 아니라 Input 액션을 실제로 눌러 Player의 진짜 코드 경로로 조작하는 근사이며,
# 결과 지표(시간·피탄·처치)와 습관 빈도를 맞출 뿐 판단의 뉘앙스까지는 못 담는다.
# 데드락 가드(known_issues): 사격 표적 6s 교착 포기 · 사냥 목적지 7s 교착 포기 ·
# 허공 갈기기 8s 무진전 중단. 킬이 나면 전부 리셋(진전 중엔 포기하지 않는다).

var reaction_s: float = 0.25        # 표적 인지 → 사격 개시 지연(사람 근사)
var engage_range: float = 520.0     # 교전 개시 거리(프로필 avg_fire_dist로 보정)
var same_level_dy: float = 90.0     # 이 높이 차 이내만 조준(수평 사격 근사)
var hunt: bool = true               # 전멸 성향(프로필 hunt_ratio ≥ 0.6)
var hunt_range: float = 760.0       # 사냥 탐지 반경(통과형 맵에서 우회 한도)
var style: String = ""             # "" 평소 / "runner" 싸우지 않고 달리기 / "camper" 멀리 서서 쏘기(tools/FunProbe.gd)
var hunt_dy: float = 280.0          # 사냥 목적지 높이 한도(등반 불가 지형 제외)
var cuts: bool = OS.get_environment("BOT_CUTS") != "0"      # 시설의 배전함이 보이면 뜯는다. 0 이면 못 본 체하고 지나간다
var severs: bool = false            # VEIL 의 회선이 지나는 배전함까지 끊는다
var lost: bool = false              # 길을 막은 배전함도 알아보지 못한다(tools/CutPlay.gd)
var luck: int = 1                   # 지붕에서 날아오는 총알을 가끔 못 피하는 우연의 씨앗
var hand: Object = null             # 있으면 그 손재주로 피하고 머뭇거린다(tools/BotHand.gd). 배포판에는 없는 파일이라 이름으로 부른다
var stand_off: float = 0.75         # 쏠 수 있는 거리의 이만큼까지 다가가서 멈춘다
var hop_mult: float = 3.0           # 뛰면서 쏘는 간격의 배수

var _stage: Node = null
var _player: Node2D = null
var _stuck_t: float = 0.0
var _react_t: float = 0.0
var _vault: float = 0.0             # 배전함으로 건너뛸 쪽. 0 이면 밑에 가서 뛴다
var _jump_pulse: int = 0            # >0이면 이번 틱 jump 유지 후 해제
var _dash_pulse: int = 0
var _drop_pulse: int = 0            # 발판을 뚫고 내려가는 아래 키
var _drop_t: float = 0.0
var _ducking: bool = false          # 대피 칸에 숨어 있는 중
# 포기하고 지나가기(사람 습관) · 같은 표적을 6s 쏴도 못 잡으면(방패병 정면 등) 10s 무시.
var _tgt_id: int = 0
var _tgt_t: float = 0.0
var _nav_id: int = 0                # 사냥 목적지 교착 가드(공중 적 밑 대치 등)
var _nav_t: float = 0.0
var _ignore: Dictionary = {}        # instance_id → 무시 해제 시각(_clock)
var _giveup: Dictionary = {}        # instance_id → 포기 횟수 · 2회면 영구 무시(사람도 두 번 막히면 버린다)
var _clock: float = 0.0
var _hop_t: float = 0.0             # 교전 중 점프 사격 리듬
var _hop_period: float = 1.2        # air_shot_ratio에서 유도(작을수록 자주 뛴다)
var _climb_t: float = 0.0           # 머리 위 목적지 등반 리듬
var _twice: float = 0.3             # 두 번째 점프를 누르기까지
var _climb_seq: int = 0             # 0 대기 → 1 점프 직후(더블점프 예약) → 2 휴지
var _step: Vector2 = Vector2.INF    # 다음에 밟을 발판(어느 x 에서, 윗면 y). 바로 닿으면 INF
var _step_from: Rect2 = Rect2()     # 지금 선 발판(왼쪽 끝, 윗면, 폭). 뛰기 전에는 이 끝을 넘어 걷지 않는다
var _step_wait: int = 0             # 발판을 다시 고르기까지 남은 틱
var _spikes: Array[Area2D] = []     # 눈에 보이는 가시의 판정. 발을 들이기 전에 뛴다
var _spikes_read: bool = false
var _leap: float = 0.0              # 가시를 뛰어넘는 중인 쪽. 땅에 닿을 때까지 멈추지 않는다
var _leap_age: int = 0
var _leap_once: bool = false        # 배전함으로 건너뛸 때에는 한 번만 뛴다
var _dash_travel_t: float = 0.0     # 이동 대시 리듬
var _dash_period: float = 15.0      # dash_pm에서 유도
var _dodge_cd: float = 0.0          # 회피 대시 재시도 쿨
var _blind_t: float = 0.0           # 허공 갈기기 무진전 시간
var _blind_cd: float = 0.0          # 무진전 시 억제 해제 시각(_clock)
var _gren_hold: float = -1.0        # ≥0이면 수류탄 차징 중(홀드 시간)
var _gren_cd: float = 0.0
var _use_grenade: bool = false
var _kills_seen: int = 0
var _pull_pulse: int = 0            # 레버 당기기(공격 키 just_pressed 펄스)
var _pull_t: float = 0.0
# 사용자 기법 이식(2026-08-18 직접 설명): 방패병 크로스 · 대공 점프샷.
var _cross_t: float = -1.0          # ≥0이면 방패병 뛰어넘기 진행 중
var _cross_dir: float = 0.0
var _cross_id: int = 0
var _aa_id: int = 0                 # 대공 표적(드론) 교착 추적
var _aa_t: float = 0.0
var _perch: Node2D = null           # 배전함을 쏠 자리. 사냥 목적지처럼 찾아간다
var _cross_count: Dictionary = {}   # 방패병당 크로스 시도 횟수(2회 제한 · 초과 시 포기 경로)
var _rail: BotRail = BotRail.new()  # 달리는 열차가 있는 방에서 할 일. 승강대로 구덩이를 건너는 방이면 BotFerry
var _hands: RandomNumberGenerator = null      # 있으면 가끔 손을 놓는다(falter)
var _off_t: float = 0.0             # 손을 놓고 있는 남은 시간
var _box_id: int = 0                # 지금 노리는 배전함

func setup(stage: Node) -> void:
	_stage = stage
	if BotFerry.wanted(stage.get("_map_data")):
		_rail = BotFerry.new()
	var prof: Dictionary = GameState.get_playstyle()
	hunt = float(prof.get("hunt_ratio", 0.9)) >= 0.6
	engage_range = clampf(float(prof.get("avg_fire_dist", 420.0)) * 1.25, 320.0, 700.0)
	_dash_period = 60.0 / maxf(float(prof.get("dash_pm", 4.0)), 0.5)
	_hop_period = lerpf(2.2, 0.7, clampf(float(prof.get("air_shot_ratio", 0.5)), 0.0, 1.0))
	_use_grenade = GameState.get_skill_tier("explosive") > 0
	_kills_seen = GameState.kills_total
	if style != "":
		hunt = false
		_use_grenade = false
		engage_range = 480.0
		_dash_period = 0.75 if style == "runner" else 1e9

# 사람은 판마다 다른 때에 머뭇거린다. 봇은 늘 똑같이 움직이고 게임의 우연도 싸움을 거의 바꾸지 않아서, 씨앗만 바꾼 여러 판이 한 판과 같았다(2026-12-26).
# 이것을 부르면 다섯 초에 한 번쯤 0.12~0.6초 동안 손을 놓는다. 적과 장치를 만나는 때가 씨앗마다 달라진다.
func falter(dice: int) -> void:
	_hands = RandomNumberGenerator.new()
	_hands.seed = 5200 + dice * 7919

func _hands_off(delta: float) -> bool:
	if _off_t > 0.0:
		_off_t -= delta
		return true
	if _hands.randf() >= 0.2 * delta:
		return false
	_off_t = _hands.randf_range(0.12, 0.60)
	_release_all()
	return true

func _physics_process(delta: float) -> void:
	if _stage == null or not is_instance_valid(_stage):
		_release_all()
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return
	if bool(_stage.get("goal_reached")):
		_release_all()
		return
	_clock += delta
	if not _rail.aloft() and (_hands != null and _hands_off(delta) or hand != null and hand.call("blank", self, delta)):
		return
	# 진전(킬)이 나면 교착 타이머 전부 리셋 · 포기는 무진전일 때만.
	if GameState.kills_total != _kills_seen:
		_kills_seen = GameState.kills_total
		_tgt_t = 0.0
		_nav_t = 0.0
		_blind_t = 0.0
	# 펄스 해제(just_pressed 판정을 위해 1틱만 누른다).
	if _jump_pulse > 0:
		_jump_pulse -= 1
		if _jump_pulse == 0:
			Input.action_release("jump")
	if _dash_pulse > 0:
		_dash_pulse -= 1
		if _dash_pulse == 0:
			Input.action_release("dash")
	if _drop_pulse > 0:
		_drop_pulse -= 1
		if _drop_pulse == 0:
			Input.action_release("move_down")
	if _pull_pulse > 0:
		_pull_pulse -= 1
		if _pull_pulse == 0:
			Input.action_release("attack")
	if _rail.drive(self, _player as CharacterBody2D, delta):
		return
	# 대피 칸 안이면 모든 키를 놓고 아래 키만 누른다. 빔이나 열차가 지나가면 다시 움직인다.
	var cover: float = _cover_dir() if style == "" else NAN
	if cover == 0.0 and (_player as CharacterBody2D).is_on_floor():
		if not _ducking:
			_release_all()
			_ducking = true
		Input.action_press("move_down")
		return
	if _ducking:
		_ducking = false
		Input.action_release("move_down")
	var arena: bool = str(_stage.get("_goal_type")) == "ENEMY_CLEAR"
	var goal: Vector2 = _stage.get("_goal_pos")
	if arena:
		# 전멸해야 끝나는 방에는 골이 없다. 싸울 상대가 없으면 가운데로 돌아와, 포기했던 적을 처음부터 다시 노린다.
		# 자리표만 보고 왼쪽 벽 끝에 서 있다가 시간이 다 가던 것을 고쳤다.
		goal.x = _player.get_viewport_rect().size.x * 0.5
		var room: Variant = _stage.get("_map_data")
		if room is Dictionary:
			goal.x = ((room as Dictionary).get("world_size", Vector2(goal.x * 2.0, 0.0)) as Vector2).x * 0.5
		if absf(goal.x - _player.global_position.x) < 60.0:
			_ignore.clear()
			_giveup.clear()
	var goal_dir: float = signf(goal.x - _player.global_position.x)
	if goal_dir == 0.0:
		goal_dir = 1.0
	# 사냥 목적지 · 아레나(전멸형)는 맵 전체에서, 통과형은 hunt 성향일 때 반경/높이 한도 안에서
	# 가장 가까운 적을 목적지로(사용자의 "다 잡고 지나간다" 습관). 없으면 골 방향.
	var nav: Node2D = null
	var nav_dx: float = 1e9
	# 위로 오르는 방에서는 지나온 아래층의 적을 잡으러 도로 내려가지 않는다. 바닥을 단으로 쌓아 올린 방은 꼭대기까지 그렇다.
	var climbing: bool = not arena and (goal.y < _player.global_position.y - 300.0 or _on_stairs(goal))
	# 둥지의 저격수는 올라설 자리가 없어 피하는 적이다. 잡으러 가지 않는다.
	var room_data: Variant = _stage.get("_map_data")
	var nests: bool = room_data is Dictionary and bool((room_data as Dictionary).get("nest_snipers", false))
	# 위아래로 난 방에는 앞뒤가 없다. 지나가기만 하는 봇도 양옆에서 겨누는 적을 본다.
	var upright: bool = room_data is Dictionary and str((room_data as Dictionary).get("world_type", "")).begins_with("VERTICAL")
	# 표적 고정(대공과 동형 · 2026-08-19) · 적 무리가 겹쳐 다니면 "최근접"이 프레임마다
	# 스왑되어 교착 타이머가 리셋 → 포기가 안 온다. 기존 목적지가 유효하면 유지.
	if _nav_id != 0 and (arena or hunt):
		var heldn: Node2D = instance_from_id(_nav_id) as Node2D
		if heldn != null and heldn != _perch and is_instance_valid(heldn) and not _gone(heldn) \
				and not (heldn.get("harmless") == true) \
				and not (_ignore.has(_nav_id) and _clock < float(_ignore[_nav_id])):
			var reln: Vector2 = heldn.global_position - _player.global_position
			var etn: Variant = heldn.get("enemy_type")
			if (etn == null or int(etn) != 2) and not (climbing and reln.y > 120.0) \
					and (arena or (absf(reln.x) <= hunt_range and absf(reln.y) <= hunt_dy)):
				nav = heldn
				nav_dx = absf(reln.x)
	# 닫힌 전멸 관문 앞에서는 남은 경비를 먼저 찾아간다. 발판 위의 저격수를 두고는 문이 열리지 않는다.
	# 두 번 포기한 경비만 남았으면 다시 찾아간다. 포기한 채로 두면 닫힌 문에 붙어 뛰기만 하다가 위에서 쏘는 총에 쓰러졌다.
	if nav == null and _gate_wants_kills():
		for again: bool in [false, true]:
			for g in (_stage.get("mid_gate") as Object).get("_mid_gate_guards"):
				if not is_instance_valid(g) or _gone(g):
					continue
				var gid: int = g.get_instance_id()
				if _ignore.has(gid) and _clock < float(_ignore[gid]):
					if not again:
						continue
					_ignore.erase(gid)
					_giveup.erase(gid)
				var gx: float = absf((g as Node2D).global_position.x - _player.global_position.x)
				if gx < nav_dx:
					nav_dx = gx
					nav = g
			if nav != null:
				break
	if nav == null and (arena or hunt):
		for e0 in get_tree().get_nodes_in_group("enemy"):
			if not is_instance_valid(e0) or not (e0 is Node2D):
				continue
			# 보스와 14-1 목표물에는 harmless 가 없어 get 이 null 을 준다 · bool(null)은 오류라 == true 로 본다.
			if _gone(e0) or (e0 as Node2D).get("harmless") == true:
				continue
			if _ignore.has(e0.get_instance_id()) and _clock < float(_ignore[e0.get_instance_id()]):
				continue
			# 드론(공중 추적 유닛)은 사냥 목적지에서 제외 · 따라오는 적이라 찾아갈 필요가 없고,
			# 밑에서 등반 점프만 반복하며 시간·피해를 낭비한다(2026-08-18 냉각 TIMEOUT 실측).
			var et0: Variant = (e0 as Node2D).get("enemy_type")
			if et0 != null and (int(et0) == 2 or (nests and int(et0) == 1)):
				continue
			var rel0: Vector2 = (e0 as Node2D).global_position - _player.global_position
			if not arena and (absf(rel0.x) > hunt_range or absf(rel0.y) > hunt_dy or (climbing and rel0.y > 120.0)):
				continue
			if absf(rel0.x) < nav_dx:
				nav_dx = absf(rel0.x)
				nav = e0
	# 배전함은 총구가 같은 높이에 오는 발판에 올라서서 쏜다. 그런 발판이 없으면 밑에서 뛰어오르며 쏜다.
	var key_box: bool = _rail.here() and not lost         # 열차를 불러야 지나가는 방에서는 싸우지 않는 봇도 배전함을 뜯는다
	var box: Node2D = _box_ahead() if key_box or (cuts and style != "runner") else null
	var box_dx: float = 1e9
	if box != null:
		_perch.global_position = _box_stand(box)
		nav = _perch
		nav_dx = absf(_perch.global_position.x - _player.global_position.x)
		box_dx = absf(box.global_position.x - _player.global_position.x)
	if nav != null:
		goal_dir = signf(nav.global_position.x - _player.global_position.x)
		if goal_dir == 0.0:
			goal_dir = 1.0
		# 목적지 교착(공중 적 밑 대치 · 못 오르는 단차 등) 7s → 12s 무시하고 지나간다.
		if nav.get_instance_id() == _nav_id:
			_nav_t += delta
			if _nav_t > (12.0 if box != null else 7.0) and not (box != null and key_box):
				_mark_giveup(box.get_instance_id() if box != null else nav.get_instance_id())
				_nav_t = 0.0
				nav = null
		else:
			_nav_id = nav.get_instance_id()
			_nav_t = 0.0
	# 교전 표적 · 같은 높이 근사만(사람의 수평 사격 습관). 사냥/아레나는 전방향, 통과형 직행은 전방만.
	var target: Node2D = null
	var best: float = engage_range if box == null else minf(engage_range, 300.0)      # 배전함을 끊으러 가는 길에는 가까운 적만 상대한다
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or not (e is Node2D):
			continue
		if _gone(e) or ((e as Node2D).get("harmless") == true):
			continue
		if _ignore.has(e.get_instance_id()) and _clock < float(_ignore[e.get_instance_id()]):
			continue
		var rel: Vector2 = (e as Node2D).global_position - _player.global_position
		if not (arena or hunt or upright) and rel.x * goal_dir <= 0.0:
			continue
		# 위로 오르는 방에서는 한 층 위(90px)의 적을 밑에서 겨누지 않고, 그 층에 올라서서 쏜다.
		if absf(rel.y) > (40.0 if climbing else same_level_dy):
			continue
		if absf(rel.x) < best and not _rail.shut_away(_player, e):
			best = absf(rel.x)
			target = e
	if style == "runner" and not arena and not _gate_wants_kills() and not (key_box and box != null):      # 길을 여는 배전함 앞을 막아선 적은 쏜다
		target = null
	# 배전함이 총구와 같은 높이에 왔고 더 가까이에 적이 없으면 배전함을 쏜다.
	if box != null and not _by_hand(box) and box_dx < 470.0 and (target == null or best > minf(box_dx, 300.0)) and absf(_player.global_position.y - _perch.global_position.y) < 18.0:
		target = box
		best = maxf(box_dx, 60.0)
	# 같은 표적 6s 교착 = 포기(방패병 정면 등 · 사람도 지나친다). 10s 뒤 재고려 ·
	# 2회 포기면 영구(hunt 성향이 못 잡는 적에게 무한 회귀하던 TIMEOUT 차단).
	if target != null:
		if target.get_instance_id() == _tgt_id:
			_tgt_t += delta
			if _tgt_t > 6.0 and not (target == box and key_box):
				_mark_giveup(target.get_instance_id())
				_tgt_t = 0.0
				target = null
		else:
			_tgt_id = target.get_instance_id()
			_tgt_t = 0.0
	# 중간 관문(레버 모드) · 격벽이 닫혔고 근처까지 왔으면 레버가 목적지(사람의 우회 동선).
	# 교전 중엔 전투 우선 · 레버 근처 허공 갈기기는 끈다(공격 키 홀드가 당기기 입력을 막는다).
	var lever_pos: Vector2 = Vector2.INF
	if str(_stage.get("_mid_gate_mode")) == "lever" and not bool(_stage.get("_mid_gate_opened")):
		var md: Variant = _stage.get("_map_data")
		if md is Dictionary:
			var mg: Dictionary = (md as Dictionary).get("mid_gate", {})
			var lp: Variant = mg.get("lever")
			# 레버가 문에서 먼 방(불이 꺼지는 변전소)도 있다. 레버가 눈앞에 보이면 문이 멀어도 당기러 간다.
			if lp is Vector2 and (absf(_player.global_position.x - float(mg.get("x", 0.0))) < 1100.0 or absf(_player.global_position.x - (lp as Vector2).x) < 420.0):
				lever_pos = lp
	var lever_dx: float = (lever_pos.x - _player.global_position.x) if lever_pos != Vector2.INF else 1e9
	# 방패병 크로스(사용자 기법: "뛰어넘어 등을 갈긴다" · 방패는 정면만 막는다).
	# 정면 교착 1.2s면 그쪽으로 점프해 넘어가고, 반대편 착지 후 표적 창을 새로 연다(등 노출).
	if _cross_t >= 0.0:
		_cross_t += delta
		var ct: Node2D = instance_from_id(_cross_id) as Node2D
		if ct == null or not is_instance_valid(ct) or _gone(ct) or _cross_t > (1.6 if hand == null else 2.4):
			_cross_t = -1.0
		else:
			var cdx: float = ct.global_position.x - _player.global_position.x
			if signf(cdx) == -_cross_dir and absf(cdx) > 60.0:
				_cross_t = -1.0   # 반대편 착지 완료 · 이제 등이 이쪽
	elif target != null and _tgt_t > 1.2 and best < 300.0:
		var et_t: Variant = target.get("enemy_type")
		# 크로스는 방패당 2회까지 · 그래도 못 잡으면 기존 6s 스톨 → 포기 경로로(영구 씨름 방지).
		if et_t != null and int(et_t) == 4 and int(_cross_count.get(target.get_instance_id(), 0)) < 2:
			_cross_dir = signf(target.global_position.x - _player.global_position.x)
			if _cross_dir == 0.0:
				_cross_dir = 1.0
			_cross_id = target.get_instance_id()
			_cross_count[_cross_id] = int(_cross_count.get(_cross_id, 0)) + 1
			_cross_t = 0.0
			_tgt_t = 0.0
			if _jump_pulse == 0 and hand == null:      # 손이 있으면 뛸 자리까지 걸어가서 뛴다
				Input.action_press("jump")
				_jump_pulse = 2
	# 대공 표적(사용자 기법: "옆에 비껴 서서 점프샷") · 지상 사냥감(nav)이 다 떨어졌을 때만.
	# 지상 적보다 우선하면 봇이 드론과 씨름하느라 전진·사냥이 전부 멈춘다(2026-08-18 실측).
	var aa: Node2D = null
	# 표적 고정 · 드론 무리가 겹쳐 다니면 "최근접"이 프레임마다 스왑되어 교착 타이머가
	# 계속 리셋 → 포기가 영원히 안 오는 무한 교착(2026-08-19 실측). 죽거나 포기할 때까지 유지.
	if _aa_id != 0 and (arena or hunt) and target == null and _cross_t < 0.0 and lever_pos == Vector2.INF:
		var held: Node2D = instance_from_id(_aa_id) as Node2D
		if held != null and is_instance_valid(held) and not _gone(held) \
				and not (_ignore.has(_aa_id) and _clock < float(_ignore[_aa_id])):
			var relh: Vector2 = held.global_position - _player.global_position
			if relh.y < -60.0 and absf(relh.x) < 460.0:
				aa = held
	if aa == null and (arena or hunt) and target == null and nav == null and _cross_t < 0.0 and lever_pos == Vector2.INF:
		var aa_best: float = 360.0
		for e3 in get_tree().get_nodes_in_group("enemy"):
			if not is_instance_valid(e3) or not (e3 is Node2D):
				continue
			if _gone(e3) or ((e3 as Node2D).get("harmless") == true):
				continue
			var et3: Variant = (e3 as Node2D).get("enemy_type")
			if et3 == null or int(et3) != 2:
				continue
			if _ignore.has(e3.get_instance_id()) and _clock < float(_ignore[e3.get_instance_id()]):
				continue
			var rel3: Vector2 = (e3 as Node2D).global_position - _player.global_position
			if rel3.y > -80.0:
				continue
			if absf(rel3.x) < aa_best:
				aa_best = absf(rel3.x)
				aa = e3
	# 대공 교착 · 같은 드론 5s 무진전이면 포기(2회면 영구 · 킬 시 _kills_seen 리셋이 풀어준다).
	if aa != null:
		if aa.get_instance_id() == _aa_id:
			_aa_t += delta
			if _aa_t > 5.0:
				_mark_giveup(aa.get_instance_id())
				_aa_t = 0.0
				aa = null
		else:
			_aa_id = aa.get_instance_id()
			_aa_t = 0.0
	var aa_dx: float = (aa.global_position.x - _player.global_position.x) if aa != null else 1e9
	var aa_fire: bool = false
	# 이동 · 우선순위: 크로스 기동 > 레버 > 교전 정지 > 대공 자리잡기 > 사냥 목적지 > 골.
	var move_dir: float = goal_dir
	if _cross_t >= 0.0:
		move_dir = _cross_dir
	elif lever_pos != Vector2.INF and target == null:
		# 레버가 알아보는 폭은 40px(반폭 20)이다. 멈추는 문턱이 넓으면 그 밖에 서서 헛손질한다.
		move_dir = signf(lever_dx) if absf(lever_dx) > 14.0 else 0.0
	elif target != null and best < engage_range * (1.0 if style == "camper" else stand_off):
		move_dir = 0.0
		# 배전함에 붙어 서면 총구가 함을 지나친다. 쏠 자리까지 걸어간다. 전에는 바로 밑에 서서 여섯 초를 헛쏘며 그 위의 포탑에 맞았다(화물 리프트 둘째 방).
		if target == box and box_dx < 70.0 and nav_dx > 40.0:
			move_dir = goal_dir
		# 몸이 겹치면 총구가 적을 지나쳐 맞지 않는다. 한 걸음 떨어져서 다시 겨눈다. 벽에 몰려 있으면 적을 지나 반대쪽으로 나간다.
		# 멀리서 쏘는 봇도 움직이지 않는 저격수의 몸 위에 내려앉았으면 떨어진다.
		elif best < 44.0 and (style == "" or int(target.get("enemy_type")) == 1):
			var away: float = -1.0 if target.global_position.x > _player.global_position.x else 1.0
			var walled: bool = (_player as CharacterBody2D).is_on_wall() and (_player as CharacterBody2D).get_wall_normal().x * away < 0.0
			move_dir = -away if walled else away
		# 배전함을 겨눈 채 벨트에 실려 물러나면 닿는 끝에서 겨눴다 놓았다 하며 한 발도 쏘지 못한다. 사람처럼 벨트를 거슬러 걸으며 쏜다.
		elif target == box and best > 200.0 and float(_player.get("floor_push_x")) * (box.global_position.x - _player.global_position.x) < 0.0:
			move_dir = signf(box.global_position.x - _player.global_position.x)
	elif aa != null:
		# 수평탄이라 바로 밑에선 못 맞힌다 · 옆 80~190px 밴드에 서서 정점 사격.
		if absf(aa_dx) < 70.0:
			move_dir = -signf(aa_dx) if signf(aa_dx) != 0.0 else 1.0
		elif absf(aa_dx) > 190.0:
			move_dir = signf(aa_dx)
		else:
			move_dir = 0.0
			aa_fire = true
	elif nav != null and nav_dx < (12.0 if nav == _perch else 90.0):      # 배전함을 쏠 자리에는 바짝 가서 선다. 몇 걸음 모자라면 총알이 닿지 않는다
		# 목적지 바로 아래 도착 · dx 부호 진동으로 좌우 떨림 방지(서서 싸운다).
		move_dir = 0.0
	# 이단 점프로 닿지 않는 높이에 볼일이 있으면 중간 발판부터 밟는다. 물이 차오르면 마른 발판이 먼저다.
	var dry: Vector2 = _dry_spot() if style == "" and target == null and _cross_t < 0.0 else Vector2.INF
	var hold_dry: bool = dry == _player.global_position
	if hold_dry:
		move_dir = 0.0
		_step = Vector2.INF
	elif target == null and _cross_t < 0.0:
		_step_wait -= 1
		if _step_wait <= 0 and (_player as CharacterBody2D).is_on_floor():
			_step_wait = 8
			if dry != Vector2.INF:
				_step = _next_step(dry)
			elif lever_pos != Vector2.INF:
				_step = _next_step(lever_pos)
			else:
				_step = _next_step(nav.global_position if nav != null else goal) if nav != null or not arena else Vector2.INF
	elif (_player as CharacterBody2D).is_on_floor():
		# 뛰어오른 몸이 적과 같은 높이가 되는 순간 멈춰 서서 도로 떨어지지 않게, 내려설 때까지는 그대로 간다.
		_step = Vector2.INF
	if _step != Vector2.INF:
		var step_dx: float = _step.x - _player.global_position.x
		if (_player as CharacterBody2D).is_on_floor():
			step_dx = clampf(_step.x, _step_from.position.x + 4.0, _step_from.end.x - 4.0) - _player.global_position.x
		move_dir = signf(step_dx) if absf(step_dx) > 12.0 else 0.0
	if style == "":
		var aside: float = _step_off_mark()
		if aside == 0.0 and (_player as CharacterBody2D).is_on_floor():
			aside = _off_spikes()
		if aside != 0.0:
			move_dir = aside
		if not is_nan(cover) and cover != 0.0:
			move_dir = cover
	if _leap == 0.0 and not (_player as CharacterBody2D).is_on_floor():
		var clear: float = _fall_clear()
		if clear != 0.0:
			move_dir = clear
	if _leap_once and box == null:       # 손이 닿았다. 이제 가고 싶은 데로 간다
		_leap = 0.0
		_leap_once = false
	if _leap != 0.0:
		_leap_age += 1
		if _leap_age > 4 and (_player as CharacterBody2D).is_on_floor():
			_leap = 0.0
		else:
			move_dir = _leap
			# 한 번 뛰면 155px 를 간다. 넓은 가시(106px)까지 넘도록 꼭대기에서 한 번 더 뛴다.
			if _leap_age == 16 and _jump_pulse == 0 and not _leap_once:
				Input.action_press("jump")
				_jump_pulse = 2
	# 높이 달린 배전함의 밑에 왔으면 뛰어올라 손을 댄다. 한 번에 닿지 않으면 꼭대기에서 한 번 더 뛴다.
	if box != null and _by_hand(box) and _vault != 0.0:
		if _leap == 0.0 and nav_dx < 16.0 and absf(_player.global_position.y - _perch.global_position.y) < 6.0 and (_player as CharacterBody2D).is_on_floor():
			_leap = _vault
			_leap_age = 0
			_leap_once = true
			move_dir = _vault
			Input.action_press("jump")
			_jump_pulse = 14
	elif box != null and _by_hand(box) and _jump_pulse == 0 and box_dx < 70.0:
		var up: float = _player.global_position.y - 90.0 - (box.global_position.y + 23.0)
		if up > 0.0 and ((_player as CharacterBody2D).is_on_floor() or absf((_player as CharacterBody2D).velocity.y) < 40.0):
			Input.action_press("jump")
			_jump_pulse = 14
	if hand != null:
		move_dir = hand.call("steer", self, _player, move_dir, delta)
	if move_dir > 0.0:
		Input.action_release("move_left")
		Input.action_press("move_right")
	elif move_dir < 0.0:
		Input.action_release("move_right")
		Input.action_press("move_left")
	else:
		Input.action_release("move_right")
		Input.action_release("move_left")
		# 표적을 향해 몸 돌리기(사격 방향 = facing).
		var face: Node2D = target if target != null else (aa if aa != null else nav)
		var tdir: float = 0.0
		if face != null:
			tdir = signf(face.global_position.x - _player.global_position.x)
		# 한 틱 동안 눌러 둔다. 같은 틱에 눌렀다 떼면 Player 가 읽지 못해, 등 뒤의 적에게 등을 돌린 채 쏘고 있었다.
		if tdir != 0.0 and int(_player.get("facing")) != int(tdir):
			Input.action_press("move_right" if tdir > 0.0 else "move_left")
	# 사격 · 반응 지연 후 꾹(꾹 누르면 쿨다운마다 자동 연발 = 게임 규칙 그대로).
	# 같은 높이 표적이 없어도 근처에 적이 남았으면(공중 드론 등) "유도 믿고 갈기기" ·
	# 유도 없는 빌드는 빗나간다(= 측정하려는 조준 비용 면제 그 자체). 단 8s 무진전이면
	# 억제(사람도 안 맞는 갈기기는 관둔다 · 데드락 가드).
	# 레버 "바로 앞"에서만 허공 갈기기 금지(공격 홀드가 당기기 입력을 막는다) · 접근 중엔 허용
	# (유도 빌드가 레버 상공 드론을 지울 수 있어야 한다 · 2026-08-18 냉각 max TIMEOUT 실측).
	var at_lever: bool = lever_pos != Vector2.INF and absf(lever_dx) < 120.0
	var blind_fire: bool = false
	if (arena or hunt) and target == null and _clock >= _blind_cd and not at_lever:
		for e2 in get_tree().get_nodes_in_group("enemy"):
			if is_instance_valid(e2) and e2 is Node2D and not _gone(e2) \
					and not ((e2 as Node2D).get("harmless") == true) \
					and absf((e2 as Node2D).global_position.x - _player.global_position.x) < 620.0:
				blind_fire = true
				break
	if blind_fire:
		_blind_t += delta
		if _blind_t > 8.0:
			_blind_cd = _clock + 12.0
			_blind_t = 0.0
			blind_fire = false
	else:
		_blind_t = 0.0
	if _cross_t >= 0.0:
		# 크로스 기동 중엔 사격 중지(정면 방패에 낭비 방지 · 착지 후 등을 노린다).
		Input.action_release("attack")
		_react_t = 0.0
	elif target != null or blind_fire or aa_fire:
		_react_t += delta
		if _react_t >= reaction_s:
			Input.action_press("attack")
	else:
		_react_t = 0.0
		if _pull_pulse == 0:   # 레버 당기기 펄스 중엔 해제하지 않는다(당기기 입력 보호)
			Input.action_release("attack")
	# 점프 사격 리듬(프로필 air_shot_ratio) · 유도 빌드(glide T3)는 풀 리듬("뛰면서 갈기기"),
	# 그 외는 1/3 빈도(유도 없이 지상 표적 상대로 뛰면 수평탄이 넘어가 손해 · 사람도 덜 뛴다).
	# 허공 갈기기 중엔 항상 풀 리듬(점프 궤적에서 같은 높이 필터가 공중 적을 잡아 준다).
	var hop_period: float = _hop_period
	if GameState.get_skill_tier("glide") < 3 and not blind_fire:
		hop_period = _hop_period * hop_mult
	# 발판을 오르는 중에는 뛰면서 쏘지 않는다. 이단 점프를 헛되이 써서 한 층을 열 번씩 시도했다.
	if target != null or (blind_fire and _step == Vector2.INF):
		_hop_t += delta
		if _hop_t > hop_period and _jump_pulse == 0:
			Input.action_press("jump")
			_jump_pulse = 2
			_hop_t = 0.0
	else:
		_hop_t = 0.0
	# 머리 위 목적지(발판 위의 저격수와 레버). 밑에서 뛰어오르고 공중에서 한 번 더 뛴다.
	var climb_up: float = 0.0
	if hold_dry:
		pass
	elif _step != Vector2.INF:
		# 발판 끝까지 걸어왔거나 내려설 자리 가까이 왔으면 뛴다.
		if move_dir == 0.0 or absf(_step.x - _player.global_position.x) < STEP_GAP:
			climb_up = _player.global_position.y - _step.y
	elif lever_pos != Vector2.INF and target == null and absf(lever_dx) < 260.0:
		climb_up = _player.global_position.y - lever_pos.y
	elif aa_fire:
		# 대공 점프샷 · 더블점프 정점(~190)이 드론 고도(-220) 언저리의 조준 밴드에 든다.
		climb_up = _player.global_position.y - aa.global_position.y
	elif nav != null and nav_dx < 220.0:
		climb_up = _player.global_position.y - nav.global_position.y
	# 사람의 등반 = 점프 직후 더블점프(합산 ~190px). 단발 점프 반복으로는 높은 발판(Δ>104)에
	# 못 올라 레버·저격 둥지 접근이 실패한다(2026-08-18 냉각 레버 TIMEOUT 실측).
	# 시퀀스 진행 중엔 climb_up 게이트를 무시 · 1단 상승 중 높이 차가 좁혀지며 게이트가 꺼져
	# 더블점프 입력이 영영 안 나가는 자가 리셋이 있었다(y 진동 무한 반복의 원인).
	# 레버 목표일 땐 게이트 60px · 계단 마지막 단(Δ~100)에서 player 중심 기준 climb_up이
	# 100 밑으로 내려와 점프가 영영 안 나가고 걸어서 떨어지는 루프가 있었다(2026-08-21 펌프장 실측).
	var climb_gate: float = 60.0 if (lever_pos != Vector2.INF and target == null) else (20.0 if _step != Vector2.INF else (40.0 if climbing else 100.0))
	if climb_up > climb_gate or _climb_seq != 0:
		_climb_t += delta
		if _climb_seq == 0 and climb_up > climb_gate and _climb_t > 0.4 and _jump_pulse == 0:
			Input.action_press("jump")
			_jump_pulse = 2
			_climb_seq = 1
			_climb_t = 0.0
			if hand != null:
				_twice = hand.call("twice")
		elif _climb_seq == 1 and _climb_t > _twice and _jump_pulse == 0:
			Input.action_press("jump")   # 공중 재입력 = 더블점프
			_jump_pulse = 2
			_climb_seq = 2
			_climb_t = 0.0
		elif _climb_seq == 2 and _climb_t > 0.9:
			_climb_seq = 0
			_climb_t = 0.0
	else:
		_climb_seq = 0
		_climb_t = 0.0
	# 발밑의 적은 위에서 맞힐 수 없다(탄은 옆으로만 난다). 발판 위에 서 있으면 아래 키로 뚫고 내려가 같은 높이에서 싸운다.
	var under: Node2D = target if target != null else nav
	var below: bool = under != null and under.global_position.y - _player.global_position.y > 50.0 \
			and absf(under.global_position.x - _player.global_position.x) < 260.0
	# 아래로 내려가는 방에서는 싸울 상대가 없으면 골 쪽으로 한 층씩 뚫고 내려간다.
	if under == null and room_data is Dictionary and str((room_data as Dictionary).get("world_type", "")) == "VERTICAL_DOWN":
		below = goal.y - _player.global_position.y > 60.0
	if below and not hold_dry and (_player as CharacterBody2D).is_on_floor():
		_drop_t += delta
		if _drop_t > 0.4 and _drop_pulse == 0:
			Input.action_press("move_down")
			_drop_pulse = 2
			_drop_t = 0.0
	else:
		_drop_t = 0.0
	# 레버 앞 도착 · 당기기(공격 키 = 상호작용 · just_pressed 필요라 펄스로 누른다). 0.6s 재시도.
	if at_lever and target == null and not blind_fire \
			and absf(lever_dx) < 46.0 and absf(_player.global_position.y - lever_pos.y) < 96.0:
		_pull_t += delta
		if _pull_t > 0.6 and _pull_pulse == 0:
			Input.action_press("attack")
			_pull_pulse = 2
			_pull_t = 0.0
	else:
		_pull_t = 0.6   # 도착 즉시 첫 시도가 나가게
	# 대시 ① 회피 · 날아오는 적탄이 가까우면 대시(무적 프레임 · 사람의 "보고 피하기").
	_dodge_cd = maxf(_dodge_cd - delta, 0.0)
	if hand != null:
		var act: String = hand.call("dodge", _player, _clock)
		if act == "jump" and _jump_pulse == 0:
			Input.action_press("jump")
			_jump_pulse = 2
		elif act == "dash" and _dash_pulse == 0 and not (box != null and _brink()):
			Input.action_press("dash")
			_dash_pulse = 2
	elif _dodge_cd <= 0.0 and _dash_pulse == 0 and style == "" and not (box != null and _brink()):
		for b in get_tree().get_nodes_in_group("enemy_bullet"):
			if not is_instance_valid(b) or not (b is Node2D):
				continue
			var bv: Variant = b.get("velocity")
			if not (bv is Vector2):
				continue   # 존재 불확실 속성 방어(known_issues: null 생성자 크래시)
			var to_me: Vector2 = _player.global_position - (b as Node2D).global_position
			if to_me.length() < 260.0 and (bv as Vector2).dot(to_me) > 0.0:
				Input.action_press("dash")
				_dash_pulse = 2
				_dodge_cd = 0.5
				break
	# 대시 ② 이동 리듬(프로필 dash_pm) · 전진 중 주기 대시(사람의 이동 습관).
	# 목표(사냥 적·레버)가 가까우면 억제 · 사람의 대시는 긴 전진 구간에서 몰아 쓰는 것이고,
	# 기계적 주기 대시는 관성 오버슈트로 정밀 접근을 망친다(2026-08-18 src=user 첫 계측에서
	# dash_pm 29.9가 그대로 이식되자 검수 존 왕복 TIMEOUT 실측).
	var dash_ok: bool = true
	if nav != null and nav_dx < 420.0:
		dash_ok = false
	if lever_pos != Vector2.INF and absf(lever_dx) < 420.0:
		dash_ok = false
	if target != null:
		dash_ok = false
	if move_dir != 0.0 and dash_ok and _dash_pulse == 0:
		_dash_travel_t += delta
		if _dash_travel_t > _dash_period:
			Input.action_press("dash")
			_dash_pulse = 2
			_dash_travel_t = 0.0
	# 수류탄(explosive 보유 시) · 표적 교착 1.2s(방패병 정면 등)면 차징 투척(엄폐 너머 타격).
	_gren_cd = maxf(_gren_cd - delta, 0.0)
	if _gren_hold >= 0.0:
		_gren_hold += delta
		Input.action_press("skill")
		if _gren_hold >= 0.5:
			Input.action_release("skill")
			_gren_hold = -1.0
			_gren_cd = 4.0
	elif _use_grenade and _gren_cd <= 0.0 and target != null and _tgt_t > 1.2 and best < 600.0:
		_gren_hold = 0.0
	# 가시 앞에서 뛴다. 눈에 보이는 가시를 그냥 밟고 지나가면 방의 숫자가 가시로 채워진다.
	if move_dir != 0.0 and _jump_pulse == 0 and (_player as CharacterBody2D).is_on_floor() and (_spike_ahead(move_dir) or _spike_under(move_dir)):
		Input.action_press("jump")
		_jump_pulse = 2
		_leap = move_dir
		_leap_age = 0
		_leap_once = false
	# 막힘 감지 → 점프(허들·게이트·단차). 오래 막히면 이단 점프.
	if move_dir != 0.0 and absf(float(_player.velocity.x)) < 18.0:
		_stuck_t += delta
		if _stuck_t > 0.35 and _jump_pulse == 0:
			Input.action_press("jump")
			_jump_pulse = 2
			if _stuck_t > 1.0:
				_stuck_t = 0.45   # 다음 펄스(이단 점프) 예약
	else:
		_stuck_t = 0.0

# 배전함을 쏘려고 발판에 올라서 있는데, 대시하면 그 끝을 넘어가는가.
func _brink() -> bool:
	if not (_player as CharacterBody2D).is_on_floor():
		return true
	var at: Vector2 = _player.global_position + Vector2(150.0 * float(int(_player.get("facing"))), -8.0)
	return _player.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(at, at + Vector2(0.0, 40.0), 1)).is_empty()

# 지금 선 높이에서 below 만큼 아래까지 놓인, 눈에 보이는 가시. 가운데 x 와 반폭을 준다.
func _spikes_here(below: float = 40.0) -> Array[Vector2]:
	if not _spikes_read:
		_spikes_read = true
		for n in _stage.find_children("*", "Area2D", true, false):
			if n.has_meta("damage"):
				_spikes.append(n as Area2D)
	var out: Array[Vector2] = []
	for z in _spikes:
		if not is_instance_valid(z) or z.global_position.y - _player.global_position.y < -40.0 or z.global_position.y - _player.global_position.y > below:
			continue
		var col := z.get_child(0) as CollisionShape2D
		if col == null or col.disabled:
			continue
		# 위장 가시는 정체가 드러나기 전까지 사람 눈에도 바닥으로 보인다.
		if z.has_meta("disguised_ref") and not (z.get_meta("disguised_ref") as DisguisedSpike)._revealed:
			continue
		out.append(Vector2(z.global_position.x, (col.shape as RectangleShape2D).size.x * 0.5))
	return out

# 그 자리에 내려서면 가시를 밟는가.
func _over_spikes(x: float) -> bool:
	return _spikes_here(280.0).any(func(s: Vector2) -> bool: return absf(s.x - x) < s.y + 14.0)

# 걷는 쪽으로 한 걸음 앞에 가시가 있는가.
func _spike_ahead(way: float) -> bool:
	for s in _spikes_here():
		var near: float = (s.x - _player.global_position.x) * way - s.y
		if near > 0.0 and near < 44.0:
			return true
	return false

# 발판의 끝에 왔는데 내려설 바닥에 가시가 있는가. 그냥 걸어 나가면 _fall_clear 가 도로 발판 위로 끌어당겨, 끝에서 끝없이 서성였다(서버 복도의 둘째 방).
func _spike_under(way: float) -> bool:
	var feet: Vector2 = _player.global_position
	if _ledge_at(feet.x + way * 24.0):
		return false
	for s in _spikes_here(280.0):
		var near: float = (s.x - feet.x) * way - s.y
		if s.y < 120.0 and near > -24.0 and near < 120.0:
			return true
	return false

# 떨어지는 발밑에 가시가 있으면 가까운 쪽으로 몸을 옮긴다. 사람은 내려설 자리를 보고 떨어진다. 한 번에 비킬 수 없는 넓은 구덩이는 보지 않는다.
func _fall_clear() -> float:
	if float(_player.velocity.y) < 0.0:
		return 0.0
	for s in _spikes_here(280.0):
		var off: float = _player.global_position.x - s.x
		if s.y < 120.0 and absf(off) < s.y + 30.0:
			return 1.0 if off >= 0.0 else -1.0
	return 0.0

# 발판의 가시 위에 내려섰으면 디딜 곳이 남아 있는 쪽으로 비킨다. 밟고 있지 않으면 0. 바닥의 가시와 구덩이는 가던 쪽으로 뛰어 나온다.
func _off_spikes() -> float:
	var feet: Vector2 = _player.global_position
	if absf(feet.y - float(_stage.get("GROUND_Y"))) < 40.0:
		return 0.0
	for s in _spikes_here():
		if absf(feet.x - s.x) >= s.y + 24.0:   # 몸의 반폭까지 가시 밖으로
			continue
		var way: float = 1.0 if feet.x >= s.x else -1.0
		return way if _ledge_at(s.x + way * (s.y + 30.0)) else -way
	return 0.0

# 바닥이 골을 향해 단으로 높아지는 방인가. 단의 앞면은 탄을 막으므로, 위 단의 적은 밑에서 겨누지 않고 올라서서 쏜다.
func _on_stairs(goal: Vector2) -> bool:
	var room: Variant = _stage.get("_map_data")
	return room is Dictionary and MapData.floor_top(room, goal.x) < MapData.ground_y(room) - 300.0

# 지금 선 높이의 발판이 그 x 까지 이어지는가.
func _ledge_at(x: float) -> bool:
	var feet_y: float = _player.global_position.y
	var room: Variant = _stage.get("_map_data")
	if room is Dictionary and absf(MapData.floor_top(room, x) - feet_y) < 12.0:
		return true   # 솟은 바닥의 한 단
	for entry in ((room as Dictionary).get("platforms", []) if room is Dictionary else []):
		var at: Vector2 = (entry as Dictionary).get("pos", Vector2.ZERO)
		if absf(at.y - 12.0 - feet_y) < 12.0 and absf(x - at.x) < float((entry as Dictionary).get("w", 220.0)) * 0.5:
			return true
	return false

# 지금 선 자리에서 to 까지 발판을 이어 보고, 가장 적게 밟는 길의 첫 발판을 준다. 같은 층이거나 길이 없으면 INF.
const STEP_RISE: float = 184.0   # 이단 점프(190px)로 오르는 높이
const STEP_GAP: float = 150.0    # 발판 끝에서 다음 발판 끝까지 한 번에 건너는 폭
func _next_step(to: Vector2) -> Vector2:
	var feet: Vector2 = _player.global_position
	if feet.y - to.y < 40.0:
		return Vector2.INF
	var room: Variant = _stage.get("_map_data")
	if not (room is Dictionary):
		return Vector2.INF
	var spots: Array[Rect2] = []   # 발판마다 왼쪽 끝, 윗면, 폭
	var here: Rect2 = Rect2(-1.0e6, feet.y, 2.0e6, 0.0)
	for entry in (room as Dictionary).get("platforms", []):
		var at: Vector2 = (entry as Dictionary).get("pos", Vector2.ZERO)
		var w: float = float((entry as Dictionary).get("w", 220.0))
		var spot := Rect2(at.x - w * 0.5, at.y - 12.0, w, 0.0)
		spots.append(spot)
		if absf(spot.position.y - feet.y) < 8.0 and feet.x > spot.position.x - 14.0 and feet.x < spot.end.x + 14.0:
			here = spot
	# 바닥의 단도 디딤돌이다.
	for t in MapData.terraces(room):
		var step := Rect2(t.position, Vector2(t.size.x, 0.0))
		spots.append(step)
		if absf(step.position.y - feet.y) < 8.0 and feet.x > step.position.x - 14.0 and feet.x < step.end.x + 14.0:
			here = step
	# 목적지에서 거꾸로 이어 온다. left[i] 는 그 발판에서 목적지까지 남은 발판의 수다.
	_step_from = here
	var left: Dictionary = {}
	var edge: Array[int] = []
	for i in spots.size():
		# 목적지가 바로 그 발판 위에 서 있으면 거기가 마지막 발판이다.
		if absf(spots[i].position.y - to.y) < 24.0 and to.x > spots[i].position.x - 20.0 and to.x < spots[i].end.x + 20.0:
			left[i] = 0
			edge.append(i)
	if edge.is_empty():
		if feet.y - to.y < STEP_RISE + 10.0:
			return Vector2.INF
		for i in spots.size():
			if _can_step(spots[i], Rect2(to.x - 20.0, to.y, 40.0, 0.0)):
				left[i] = 1
				edge.append(i)
	while not edge.is_empty():
		var to_i: int = edge.pop_front()
		for j in spots.size():
			if not left.has(j) and _can_step(spots[j], spots[to_i]):
				left[j] = int(left[to_i]) + 1
				edge.append(j)
	var best: float = INF
	var pick: Vector2 = Vector2.INF
	for k in left:
		var s: Rect2 = spots[k]
		if not _can_step(here, s):
			continue
		# 그 발판의 어디에 내려설지는 적이 서 있지 않은 쪽으로 고른다. 사람도 올려다보고 뛴다.
		var x: float = maxf(s.position.x + 24.0, here.position.x - STEP_GAP - 30.0)
		while x <= minf(s.end.x - 24.0, here.end.x + STEP_GAP + 30.0):
			var cost: float = float(left[k]) * 1000.0 + absf(x - feet.x) + _crowd(Vector2(x, s.position.y), feet.x)
			if cost < best:
				best = cost
				pick = Vector2(x, s.position.y)
			x += 24.0
	return pick

# 물이 차오르거나 차 있는 동안 갈 자리. 잠길 자리에 서 있으면 올라설 마른 발판이고, 마른 자리에 있는데 다음에 디딜 곳이 잠기면
# 지금 선 자리다. 물이 빠지면 INF. 사람도 수면을 보고 발판 위에서 기다린다.
func _dry_spot() -> Vector2:
	var water := get_tree().get_first_node_in_group("water_level") as WaterLevel
	var room: Variant = _stage.get("_map_data")
	if water == null or not (room is Dictionary) or water._state == WaterLevel.S.LOW or water._state == WaterLevel.S.FALLING:
		return Vector2.INF
	var feet: Vector2 = _player.global_position
	var line: float = water.high_y + 24.0   # 발이 이보다 낮으면 머리까지 잠긴다
	var landing: float = float(_stage.get("GROUND_Y"))
	var ledge: Vector2 = Vector2.INF
	for entry in (room as Dictionary).get("platforms", []):
		var at: Vector2 = (entry as Dictionary).get("pos", Vector2.ZERO)
		var top: float = at.y - 12.0
		if top > feet.y + 8.0 and absf(at.x - feet.x) < float((entry as Dictionary).get("w", 220.0)) * 0.5:
			landing = minf(landing, top)
		if top <= line and feet.y - top > 24.0 and feet.y - top <= STEP_RISE and absf(at.x - feet.x) < absf(ledge.x - feet.x):
			ledge = Vector2(at.x, top)
	if feet.y > line:
		return ledge
	return feet if landing > line else Vector2.INF

# 그 자리에 내려섰을 때 몸이 부딪힐 만큼 가까운 적과, 가는 길에 지나칠 적의 몫. 없으면 0.
func _crowd(at: Vector2, from_x: float) -> float:
	var sum: float = 0.0
	for e in get_tree().get_nodes_in_group("enemy"):
		var body := e as Node2D
		if body == null or _gone(body) or body.get("harmless") == true:
			continue
		var off: Vector2 = body.global_position - at
		if absf(off.y) > 70.0:
			continue
		if absf(off.x) < 130.0:
			sum += (130.0 - absf(off.x)) * 8.0
		if (body.global_position.x - from_x) * off.x < 0.0:
			sum += 500.0
	return sum

# 발판 a 에서 b 로 한 번에 오를 수 있는가.
func _can_step(a: Rect2, b: Rect2) -> bool:
	var rise: float = a.position.y - b.position.y
	return rise > 24.0 and rise <= STEP_RISE and maxf(b.position.x - a.end.x, a.position.x - b.end.x) <= STEP_GAP

# 이미 끝난 적인가. 쓰러졌거나, 총에 맞아 심지가 타는 자폭병이다.
func _gone(n: Node) -> bool:
	return n.get("dead") == true or n.get("fuse_lit") == true

# 유탄이 떨어질 자리에 서 있으면 가까운 쪽으로 걸어 나간다. 표시를 보고 움직이기까지 사람만큼 걸린다. 비킬 일이 없으면 0.
func _step_off_mark() -> float:
	for node in get_tree().get_nodes_in_group("enemy_grenade"):
		var shell := node as EnemyGrenade
		if shell == null or shell.elapsed() < reaction_s:
			continue
		var off: Vector2 = _player.global_position - shell.to
		if absf(off.x) < EnemyGrenade.RADIUS + 16.0 and absf(off.y) < EnemyGrenade.RADIUS:
			return 1.0 if off.x >= 0.0 else -1.0
	# 심지가 타는 자폭병에게서도 물러선다. 달리던 쪽으로 더 오므로 뒤로 걷는다.
	for node in get_tree().get_nodes_in_group("enemy"):
		var fuse := (node as Enemy).behavior as BomberBehavior if node is Enemy else null
		if fuse == null or not fuse.is_telegraphing() or fuse.span - fuse.state_timer < reaction_s:
			continue
		var gap: Vector2 = _player.global_position - fuse.e.global_position
		if gap.length() < fuse.reach() + 20.0:
			return 1.0 if gap.x >= 0.0 else -1.0
	return 0.0

# 수색 빔이나 열차가 오면 그보다 먼저 닿을 수 있는 가장 가까운 대피 칸의 쪽. 0이면 이미 칸 안이고, NAN이면 비킬 일이 없거나 늦었다.
func _cover_dir() -> float:
	var pos: Vector2 = _player.global_position
	var gim := _stage.get("gimmicks") as StageGimmicks
	var beam: SweepBeam = gim._sweep_beam_node if gim != null else null
	if beam != null and beam._phase == "sweep" and not beam.ours:
		# 화면에 들어온 빔을 보고 나서 움직인다.
		var gap: float = pos.x - beam._beam_x
		if gap > -beam.beam_half - 16.0 and gap < 640.0 - beam.speed * reaction_s:
			return _nearest_cover(beam.safe_bands, beam.safe_half, beam._beam_x + beam.beam_half, beam.speed, 0.0)
	for n in get_tree().get_nodes_in_group("train_hazard"):
		var train := n as TrainHazard
		if train == null or train._state == TrainHazard.S.IDLE or pos.y < train.ground_y - TrainHazard.TRAIN_H:
			continue
		var way: float = float(train._dir)
		var nose: float = TrainHazard.TRAIN_W * 0.5 * way
		if train._state == TrainHazard.S.PASS:
			if (pos.x - train._train_x) * way < -TrainHazard.TRAIN_W * 0.5 - 20.0:
				continue
			return _nearest_cover(train.niches, train.niche_half, train._train_x + nose, train.speed * way, 0.0)
		if train.telegraph - train._t > reaction_s:
			return _nearest_cover(train.niches, train.niche_half, (train.x_min if way > 0.0 else train.x_max) + nose, train.speed * way, train._t)
	return NAN

# from 에 있는 위험이 delay 초 뒤부터 speed 로 온다. 그 전에 걸어 들어갈 수 있는 칸만 고른다.
func _nearest_cover(bands: Array, half: float, from: float, speed: float, delay: float) -> float:
	var px: float = _player.global_position.x
	var best: float = INF
	var go: float = NAN
	for b in bands:
		var dx: float = float(b) - px
		var walk: float = maxf(absf(dx) - half + 20.0, 0.0)
		if walk == 0.0:
			return 0.0
		if walk < best and walk / 240.0 + 0.15 < delay + (px + signf(dx) * walk - from) / speed:
			best = walk
			go = signf(dx)
	return go

# 닫힌 관문이 경비 처치를 요구하는가. 달리기만 하는 봇도 이때만은 싸운다.
func _gate_wants_kills() -> bool:
	if str(_stage.get("_mid_gate_mode")) != "clear" or bool(_stage.get("_mid_gate_opened")):
		return false
	var md: Variant = _stage.get("_map_data")
	var gate: Dictionary = (md as Dictionary).get("mid_gate", {}) if md is Dictionary else {}
	return absf(_player.global_position.x - float(gate.get("x", 0.0))) < 1000.0

# 포기 등록 · 1회차는 10~12s 무시 후 재고려, 2회차부터 영구 무시(못 잡는 적 무한 회귀 차단).
# 화면에 들어와 있고 아직 뜯지 않은 배전함 가운데 가장 가까운 것.
func _box_ahead() -> Node2D:
	var best: float = INF
	var pick: Node2D = null
	for n in get_tree().get_nodes_in_group("cut_box"):
		var b := n as Node2D
		if b == null or b.get("done") == true or (_ignore.has(b.get_instance_id()) and _clock < float(_ignore[b.get_instance_id()])) \
				or (b.get("veils") == true and not severs):
			continue
		var d: Vector2 = b.global_position - _player.global_position
		var far: float = 620.0
		if _rail.here() and d.x < 0.0:
			far = 1700.0                     # 모르고 지나쳐 문에 막혔으면 되돌아간다
		elif b.get_instance_id() == _box_id:
			far = 950.0                      # 한번 노린 것은 올라갈 발판을 찾아 물러서는 동안에도 잊지 않는다. 보이는 끝에서 갔다 왔다 하던 것을 고쳤다
		if absf(d.x) < minf(best, far) and absf(d.y) < 330.0:
			best = absf(d.x)
			pick = b
	_box_id = pick.get_instance_id() if pick != null else 0
	if pick != null and _perch == null:
		_perch = Node2D.new()
		add_child(_perch)
	return pick

# 손을 대면 VEIL 이 들어가는 배전함인가. VEIL 의 함이거나 끊기로 한 함이면 쏜다.
func _by_hand(b: Node2D) -> bool:
	return b.get("hands") == true and b.get("veils") != true

# 배전함에 손이 닿는 자리. 거기에서 뛰면 닿는다. 옆으로 떨어진 발판이면 그 끝에서 건너뛰고, 그쪽을 _vault 에 적는다.
func _hand_stand(b: Node2D) -> Vector2:
	var at: Vector2 = b.global_position
	var feet: Vector2 = _player.global_position
	var room: Variant = _stage.get("_map_data")
	var low: float = MapData.floor_top(room, at.x) if room is Dictionary else feet.y
	var spots: Array = [[at.x, low, 0.0]]
	for entry in ((room as Dictionary).get("platforms", []) if room is Dictionary else []):
		var p: Vector2 = (entry as Dictionary).get("pos", Vector2.ZERO)
		var half: float = float((entry as Dictionary).get("w", 220.0)) * 0.5 - 10.0
		spots.append([clampf(at.x, p.x - half, p.x + half), p.y - 12.0, 0.0])
	var best: float = INF
	var pick := Vector2(at.x, low)
	_vault = 0.0
	for one: Array in spots:
		var x: float = one[0]
		var top: float = one[1]
		var up: float = top - at.y - 107.0
		var gap: float = absf(x - at.x)
		if top < at.y - 20.0 or up > 180.0 or gap > 240.0:
			continue
		var far: bool = gap > 46.0
		if far and not _vaults(top, gap, at.y):
			continue
		var cost: float = absf(x - feet.x) + absf(top - feet.y) * 1.5 + (0.0 if far or up < 96.0 else 500.0)      # 두 번 뛰어야 닿는 자리는 다른 자리가 없을 때 쓴다
		if cost < best:
			best = cost
			pick = Vector2(x, top)
			_vault = signf(at.x - x) if far else 0.0
	return pick

# 윗면이 top 인 자리의 끝에서 달려가며 한 번 뛰면 gap 만큼 떨어진 배전함에 손이 닿는가.
static func _vaults(top: float, gap: float, y: float) -> bool:
	for i in range(1, 60):
		var t: float = float(i) / 60.0
		var feet: float = top - 540.0 * t + 700.0 * t * t
		if gap - 240.0 * t < 50.0 and y - 23.0 < feet and y + 107.0 > feet:
			return true
	return false

# 배전함을 쏠 때 발을 디딜 자리. 총구는 발에서 31 위에 있다.
func _box_stand(b: Node2D) -> Vector2:
	if _by_hand(b):
		return _hand_stand(b)
	var room: Variant = _stage.get("_map_data")
	var feet: Vector2 = _player.global_position
	var side: float = 170.0 if feet.x > b.global_position.x else -170.0
	if _over_spikes(b.global_position.x + side) and not _over_spikes(b.global_position.x - side):
		side = -side                     # 그쪽 바닥이 가시면 건너가서 쏜다. 가지도 못하고 배전함의 바로 밑에 서서 여섯 초를 뛰기만 했다(화물 리프트 둘째 방)
	var pick := Vector2(b.global_position.x + side, feet.y)
	if room is Dictionary:
		var low: float = MapData.floor_top(room, pick.x)
		pick.y = low if absf(low - 31.0 - b.global_position.y) < 30.0 else minf(pick.y, low)      # 바닥에서 맞는 배전함은 내려가서 쏘고, 단 위에 매달려 있으면 그 단에 올라선다
	var best: float = INF
	for entry in ((room as Dictionary).get("platforms", []) if room is Dictionary else []):
		var at: Vector2 = (entry as Dictionary).get("pos", Vector2.ZERO)
		var half: float = float((entry as Dictionary).get("w", 220.0)) * 0.5 - 20.0
		if absf(at.y - 12.0 - 31.0 - b.global_position.y) > 20.0:
			continue
		# 그 발판에서 총알이 닿는 데까지만 자리로 친다. 지금 선 자리로 가리면 닿는 끝에 서 있을 때 갈 곳이 틱마다 바뀌어 제자리에 묶인다.
		var from: float = maxf(at.x - half, b.global_position.x - 430.0)
		var to: float = minf(at.x + half, b.global_position.x + 430.0)
		var x: float = clampf(feet.x, from, to)
		if from <= to and absf(x - feet.x) < best:
			best = absf(x - feet.x)
			pick = Vector2(x, at.y - 12.0)
	return pick

func _mark_giveup(id: int) -> void:
	_giveup[id] = int(_giveup.get(id, 0)) + 1
	_ignore[id] = _clock + (999999.0 if int(_giveup[id]) >= 2 else 11.0)

func stop() -> void:
	_release_all()

func _release_all() -> void:
	for act in ["move_left", "move_right", "move_down", "jump", "attack", "dash", "skill"]:
		Input.action_release(act)
	_gren_hold = -1.0

func _exit_tree() -> void:
	_release_all()
