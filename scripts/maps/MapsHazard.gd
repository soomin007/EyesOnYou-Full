class_name MapsHazard
extends RefCounted

# 위험 시설 계열 맵의 배치 자료. 실험 구역, 핵심 회수(라이벌 보스), 함정 통로, 붕괴 갱도, 반응로 제어실, 감시 회랑, 저지선.
# 게임은 이 파일을 직접 부르지 않고 MapData.get_layout 으로 읽는다. 사전의 키 뜻과 맵을 새로 넣는 순서는
# scripts/MapData.gd 머리말에 있다.

# ─── 16. 실험 구역 (HORIZONTAL, 막2) · 봉인 실험 베이. 혼합 적 + 하향 포탑 함정 ──
# 자폭병(상성=fire_boost)·방패병 혼합 + 관측 발판 밑면 하향 포탑(subway 포탑 패턴). 화력·기동 복합.
static func _testing_grounds() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3400.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3280.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"devices": ["link", "weight"],
		# 시험용 누름틀이 천장에 줄지어 매달려 있다. 하나뿐인 접속함이 다섯을 모두 거느린다
		"boxes": [
			{"what": "weight", "box": Vector2(1325, 560), "weights": [Vector2(795, 438), Vector2(1170, 330), Vector2(1660, 330), Vector2(2130, 438), Vector2(2685, 330)],
				"won": ["cut_weight", "추를 낮게 내려 두겠습니다. 딛고 서시면 위로 올려 드리겠습니다.", "추를 낮게 내려 둘게요. 딛고 서시면 위로 올려 드릴게요.", 3.0],
				"crowd": [["patrol", Vector2(1840, 600), {"face": -1}, 1.8], ["patrol", Vector2(2316, 600), {"face": -1}, 3.4]]},
		],
		"held": [{"what": "gun", "at": Vector2(2240, 290), "wake": 1680.0}],      # 막 1 의 끝에서 맡긴 포탑
		"platforms": [
			# 실험 베이 칸막이/관측 발판.
			{"pos": Vector2(560, 470),  "w": 200.0},
			{"pos": Vector2(1020, 450), "w": 180.0},
			{"pos": Vector2(1480, 470), "w": 200.0},
			{"pos": Vector2(1980, 450), "w": 180.0},
			{"pos": Vector2(2460, 470), "w": 200.0},
			{"pos": Vector2(2900, 470), "w": 180.0},
		],
		# 묻는 것: 표시가 가려진 그늘에서 무엇을 보고 움직일 것인가. 방해 장치가 표시를 지워도, 떨어질 추의 빛과 그림자는 바닥에 그대로 그려진다.
		# 방해 장치와 폭탄병은 둘째 추의 양옆에 붙어 서 있다. 케이블을 끊으면 한꺼번에 깔리고 표시가 돌아온다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(900, 600), "face": -1},
				{"pos": Vector2(1980, 428), "face": -1, "post": true},
				{"pos": Vector2(2900, 448), "face": -1, "post": true},       # 마지막 추를 타고 오르면 내려다보인다
			],
			# 자폭병 · 붙기 전에 화력으로(상성=fire_boost).
			"bomber": [{"pos": Vector2(1718, 600), "face": 1, "post": true}],
			# 방패병 · 정면 차단(상성=폭발물).
			"shield": [
				{"pos": Vector2(1420, 600), "face": -1},
				{"pos": Vector2(2460, 600), "face": -1},
			],
			# 재머 · "부재로 가르치기"(인지 강화 ③, 2026-08-14): 중반 재밍 그늘에서 마커가 꺼지는
			# 대비를 초반부(s3~5)에 한 번 겪게 한다. 봉인 실험 베이의 관측 차단 장치라는 설정과도 맞물린다.
			"jammer": [Vector2(1606, 600)],
			"grenadier": [{"pos": Vector2(2500, 448), "face": -1, "post": true}],   # 방패병 앞에 멈춰 선 자리로 던진다
		},
		"rewards": {
			"xp_orbs":    [Vector2(1020, 420.0), Vector2(1240, 180.0), Vector2(2035, 420.0), Vector2(2755, 180.0)],   # 높이 뜬 둘은 추를 타고 올라가 뛰면 쉽게 닿는다
			"hp_pickups": [Vector2(1735, 180.0), Vector2(2430, 440.0)],   # 셋째 추의 위, 그리고 유탄병의 곁
		},
		"spikes": [],
		"no_spike_fallback": true,   # 짜 놓은 조우 사이에 자동 가시가 끼지 않게
	}

# ─── 24. 핵심 회수 (ARENA, 막5 s13) · 14-1 라이벌 보스전 ──
# 5막 엔드게임 진입. 클리어(ENEMY_CLEAR, 페이즈 완주)하면 14-2 터널로 잇는다.
# **2026-08-16 리워크(final_boss_rework §2.1, 사용자 확정)**: 1920×900 단층 → 2400×1300
# **수직 복층 코어 관제홀**(지상층 + 중층 발판 링 + 상층 관측 데크). 카메라 FIXED → 완만 추적.
# 시그니처 배경 = HazardBackdrop._ambience_core_arena(거대 코어 링 + 회전 관측 링 + 데이터 폭포).
# P1 = 목표형 전투: 상층 데크의 **관측 안테나** 2기(재머 격상 · 잡몹은 끝없는 소규모 투입).
# P2(Stage._start_rival_p2) = 소등 + 벽 포탑 4기(하/중층) + 위장 함정 + 중계 안테나 2기 +
# 층별 교대 스윕. P3 = 거짓 VEIL + 가짜 눈 동반(변주 3단).
# 점프 등급(known_issues 도달 보장, 더블점프 245): 지상 1220→중층 1040(Δ180)→계단 880(Δ160)
# →데크 720(Δ160) / 중앙 1000→860(Δ140).
static func _core_recovery() -> Dictionary:
	return {
		"world_type":   "ARENA",
		"world_size":   Vector2(2400.0, 1300.0),
		"player_start": Vector2(1200.0, 1150.0),
		"goal_type":    "ENEMY_CLEAR",
		"goal_pos":     Vector2.ZERO,
		"camera_mode":  "ARENA_FOLLOW",
		"ground_y":     1220.0,
		"rival_boss":   true,
		"waves_hunt":   true,
		"elite_chance": 1.0,
		"arena_clear_xp": 4,
		"platforms": [
			# 중층 링
			{"pos": Vector2(350, 1052),  "w": 230.0},
			{"pos": Vector2(1200, 1000), "w": 280.0},
			{"pos": Vector2(2050, 1052), "w": 230.0},
			# 중앙 상단(회복 지점 · P1 소모 보전)
			{"pos": Vector2(1200, 860),  "w": 220.0},
			# 상층 연결 계단
			{"pos": Vector2(700, 892),   "w": 160.0},
			{"pos": Vector2(1700, 892),  "w": 160.0},
			# 상층 관측 데크(안테나 자리)
			{"pos": Vector2(450, 736),   "w": 300.0},
			{"pos": Vector2(1950, 736),  "w": 300.0},
		],
		# P1 목표형 전투: 초기 스폰 = 상층 데크의 관측 안테나(jammer 로직 재사용) 2기뿐.
		# 잡몹은 Stage가 끝없이 소규모 투입(_p1_trickle_tick · 전멸 불가). 출구 = 안테나 파괴뿐.
		# 안테나의 재밍 그늘이 좌우 절반의 마커를 지운다(§7.2 "재밍 그늘").
		"enemies": {
			"patrol": [], "sniper": [], "drone": [], "bomber": [], "shield": [],
			"jammer": [Vector2(450, 706.0), Vector2(1950, 706.0)],
		},
		"rewards": {"xp_orbs": [], "hp_pickups": [Vector2(1200, 830.0)]},
		"spikes": [],
	}

# ─── 25. 함정 통로 (HORIZONTAL, 막2) · 함정 내비게이션(적 적음, 포탑 다수) ──
# 방 체인 3방(2026-08-21 배치 4 · "밀도 램프 3방"): 진입 회랑(학습: 하향 포탑 + 감지선
# 1회) → 본 통로(원형 계승) → 격자 사로(절정: 포탑열 안 동력 레버 관문). 적은 끝까지 최소 ·
# "적보다 함정" 정체성 유지, 압박 램프는 포탑 밀도·위상으로만 올린다.
static func _gauntlet() -> Dictionary:
	return {"segments": [_gauntlet_entry(), _gauntlet_main(), _gauntlet_grid()]}

# 방1 · 진입 회랑. 하향 포탑 2(간격 여유) + 감지선-상향 연동 1조 학습.
static func _gauntlet_entry() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(2600.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(2480.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"no_spike_fallback": true,
		"platforms": [
			{"pos": Vector2(620, 460),  "w": 190.0},
			{"pos": Vector2(1250, 450), "w": 180.0},
			{"pos": Vector2(1900, 460), "w": 190.0},
		],
		"traps": [
			{"x": 1250, "y": 468.0, "dir": "down", "interval": 2.0, "phase": 0.0},
			{"x": 1900, "y": 478.0, "dir": "down", "interval": 2.0, "phase": 0.5},
			{"x": 2250, "y": 588.0, "dir": "up", "mode": "triggered", "trigger_id": "ge1", "burst": 3},
		],
		"tripwires": [
			{"x": 2110, "y": 606.0, "dir": "up", "len": 80.0, "trigger_id": "ge1", "cooldown": 2.6},
		],
		"route_lines": [
		],
		# 묻는 것: 포탑의 박자에 적을 끼워 넣을 수 있는가. 적보다 함정이 많은 방이라 둘만 둔다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(1400, 600), "face": -1},
				{"pos": Vector2(1900, 438), "face": -1, "post": true},   # 둘째 포탑이 달린 발판 위
			],
		},
		"rewards": {
			"xp_orbs":    [Vector2(1250, 420.0)],
			"hp_pickups": [],
		},
		"spikes": [],
	}

# 방2 · 본 통로(원형 계승). 하향 2 + 감지선-상향 2 연동 · 본 손맛.
static func _gauntlet_main() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3400.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3280.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"devices": ["link"],
		"held": [{"what": "gun", "at": Vector2(2300, 290), "wake": 1720.0}],      # 막 1 의 끝에서 맡긴 포탑
		"no_spike_fallback": true,
		"platforms": [
			{"pos": Vector2(560, 460),  "w": 200.0},
			{"pos": Vector2(1060, 440), "w": 180.0},
			{"pos": Vector2(1560, 460), "w": 200.0},
			{"pos": Vector2(2060, 440), "w": 180.0},
			{"pos": Vector2(2560, 460), "w": 200.0},
		],
		# 묻는 것: 포탑이 쉬기를 기다릴 자리가 남아 있는가. 감지선을 넘은 뒤 포탑의 박자를 기다리면 마지막 발판의 유탄병이 그 자리로 던진다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(900, 600), "face": 1},
				{"pos": Vector2(1510, 438), "face": -1, "post": true},   # 감지선(1660) 바로 앞의 발판
				{"pos": Vector2(2300, 600), "face": -1},
			],
			"grenadier": [{"pos": Vector2(2540, 438), "face": -1, "post": true}],
		},
		"rewards": {
			"xp_orbs":    [Vector2(1060, 410.0), Vector2(2060, 410.0)],
			"hp_pickups": [Vector2(2610, 430.0)],   # 유탄병의 등 뒤
		},
		"spikes": [],
		# 상·하향 주기 포탑 + 트립와이어 연동 일제 발사. 통로 체류·점프 경로 견제.
		"traps": [
			{"x": 1060, "y": 458.0, "dir": "down", "interval": 1.7, "phase": 0.0},
			{"x": 2060, "y": 458.0, "dir": "down", "interval": 1.7, "phase": 0.5},
			# 상향 쌍(gt1)은 발판 2060(스팬 1970~2150)을 좌우에서 포위 · 구 2000은 발판 정하방이라
			# 탄이 122px 만에 슬래브에 먹혔다(트랩 스윕 2026-08-24, 발판이 탄 먹는 배치 금지).
			{"x": 1820, "y": 588.0, "dir": "up", "mode": "triggered", "trigger_id": "gt1", "burst": 3},
			{"x": 2180, "y": 588.0, "dir": "up", "mode": "triggered", "trigger_id": "gt1", "burst": 3},
		],
		"tripwires": [
			{"x": 1660, "y": 606.0, "dir": "up", "len": 80.0, "trigger_id": "gt1", "cooldown": 2.6},
		],
	}

# 방3 · 격자 사로(절정). 하향 3(위상 1/3 엇갈림) + 감지선-상향 2조 + 포탑열 안 동력 레버 관문 ·
# 레버 당기기가 포탑 리듬 읽기의 최종 시험.
static func _gauntlet_grid() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3000.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(2880.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"no_spike_fallback": true,
		# 레버 y = 발판 top(440) - 22 · Δ160 · 상공 드론 없음(규칙 준수).
		"mid_gate": {"x": 2600.0, "mode": "lever", "lever": Vector2(2300.0, 418.0), "own_hint": true},
		"platforms": [
			{"pos": Vector2(560, 460),  "w": 180.0},
			{"pos": Vector2(1150, 440), "w": 170.0},
			{"pos": Vector2(1750, 460), "w": 180.0},
			{"pos": Vector2(2300, 440), "w": 150.0},   # 동력 레버 발판(하향 포탑 아래)
		],
		"traps": [
			{"x": 1150, "y": 458.0, "dir": "down", "interval": 1.6, "phase": 0.0},
			{"x": 1750, "y": 478.0, "dir": "down", "interval": 1.6, "phase": 0.33},
			# 레버 발판 위 하향 포탑 · 당기기 = 발사 틈 읽기(절정). telegraph 기본 0.5 유지.
			{"x": 2300, "y": 458.0, "dir": "down", "interval": 1.7, "phase": 0.66},
			# 상향 쌍(gg1)은 발판 1150(스팬 1065~1235)을 좌우에서 포위 · 구 1150은 발판 정하방이라
			# 탄이 122px 만에 슬래브에 먹혔다(트랩 스윕 2026-08-24, 발판이 탄 먹는 배치 금지).
			{"x": 1000, "y": 588.0, "dir": "up", "mode": "triggered", "trigger_id": "gg1", "burst": 3},
			{"x": 1300, "y": 588.0, "dir": "up", "mode": "triggered", "trigger_id": "gg1", "burst": 3},
			{"x": 2050, "y": 588.0, "dir": "up", "mode": "triggered", "trigger_id": "gg2", "burst": 3},
			{"x": 2200, "y": 588.0, "dir": "up", "mode": "triggered", "trigger_id": "gg2", "burst": 3},
		],
		"tripwires": [
			{"x": 850.0,  "y": 606.0, "dir": "up", "len": 80.0, "trigger_id": "gg1", "cooldown": 2.6},
			{"x": 1900.0, "y": 606.0, "dir": "up", "len": 80.0, "trigger_id": "gg2", "cooldown": 2.6},
		],
		"route_lines": [
			{"x": 2000.0, "about": "lever", "who": "veil", "text": "문을 여는 레버는 저 발판 위에 있습니다. 올라가서 당기십시오.", "dur": 3.6, "hint": 6.0},
		],
		# 묻는 것: 감지선의 어느 쪽에서 방패병을 맞을 것인가. 선을 넘어가면 저격수의 조준선 안이고, 물러나 기다리면 방패병이 따라온다.
		# 저격수만 있으면 겨누기 전에 멀리서 쏘아 끝난다. 앞의 방패병이 총알을 막아 주어야 조준선이 살아 있다.
		# 레버 발판에 올라서면 발판이 저격수의 조준선을 가려 준다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(700, 600), "face": 1},
				{"pos": Vector2(1750, 438), "face": -1},
			],
			"sniper": [Vector2(2490, 600)],   # 닫힌 문 앞. 레버로 가는 바닥을 훑는다
			"shield": [{"pos": Vector2(2140, 600), "face": -1}],
		},
		"rewards": {
			"xp_orbs":    [Vector2(1150, 410.0)],
			"hp_pickups": [Vector2(1805, 430.0)],   # 둘째 포탑이 달린 발판, 경비의 등 뒤
		},
		"spikes": [],
	}

# ─── 붕괴 갱도 (HORIZONTAL) · 강제 전진(추격) 기믹 맵 (막4 끝~막5 첫 스테이지) ─────────
# 정체성: 뒤에서 붕괴 벽(ChaseHazard)이 전진해 멈추면 삼켜져 죽는다. 계속 달려야 산다.
#   · 벽은 210px/s(플레이어 240보다 느림)로 전진 + 최대 700px 뒤까지 캡 → 상시 위협. 시간 손실(잔해
#     점프 봉크·높은 장애물)이 나면 벽이 따라붙는다. 회복은 앞으로 전진뿐.
#   · 잔해(hurdles)=솔리드, 넘어야 함. 적은 최소(달려 지나침) · 벽이 주역.
# 램프: risk3. 붕괴는 침입 중 구조 불안정이 촉발된 비상 상황.
static func _collapse() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(4200.0, 720.0),
		"player_start": Vector2(200.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(4080.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		# 엘리트 잠금 · 강제 전진 중 "멈춰서 대처"가 불가능해 강화 개체가 unfair(재머 금지와 같은 원칙).
		"elite_chance": 0.0,
		# 강제 전진 추격 벽 · 뒤에서 전진(플레이어보다 느리되 700px 캡으로 상시 위협).
		"chase_hazard": {"start_x": -300.0, "speed": 210.0, "max_gap": 700.0},
		# 선택 상단 경로(원웨이 발판) · XP 보상, 추격 중 오르는 리스크.
		"platforms": [
			{"pos": Vector2(1600, 470), "w": 130.0},
			{"pos": Vector2(2900, 460), "w": 130.0},
		],
		# 붕괴 잔해 = 솔리드 장애물. 넘어야 하며 봉크(멈춤) 시 벽이 따라붙는다. 낮음=단순점프 / 높음=더블점프.
		"hurdles": [
			{"x": 950.0,  "w": 46.0, "h": 80.0},
			{"x": 1200.0, "w": 46.0, "h": 100.0},
			{"x": 1450.0, "w": 54.0, "h": 120.0},
			{"x": 1760.0, "w": 44.0, "h": 145.0},
			{"x": 2120.0, "w": 50.0, "h": 95.0},
			{"x": 2420.0, "w": 54.0, "h": 128.0},
			{"x": 2760.0, "w": 44.0, "h": 148.0},
			{"x": 3120.0, "w": 52.0, "h": 104.0},
			{"x": 3420.0, "w": 56.0, "h": 124.0},
			{"x": 3760.0, "w": 46.0, "h": 84.0},
		],
		# 묻는 것: 멈출 수 없을 때 앞의 적을 어떻게 지날 것인가. 벽이 주역이라 적은 길목마다 하나씩만 둔다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(700, 600), "face": 1},
				{"pos": Vector2(2270, 600), "face": -1},
				{"pos": Vector2(2920, 438), "face": 1, "post": true},   # 윗길의 보상을 지킨다. 등을 보이고 있다
				{"pos": Vector2(3590, 600), "face": -1},
			],
		},
		"rewards": {
			"xp_orbs":    [Vector2(1600, 440.0), Vector2(2050, 560.0), Vector2(2900, 430.0), Vector2(3600, 560.0)],
			"hp_pickups": [Vector2(2310, 560.0)],   # 두 번째 경비가 선 칸
		},
		"spikes": [],
	}

# ─── 반응로 제어실 (ARENA, 웨이브) · 아레나 방어 기믹 맵 (막5 첫 스테이지) ─────────
# 정체성: 중앙의 코어(DefenseCore)를 지킨다. 코어를 둘러싼 침입 dome 안에 적이 머물면 코어 HP가
#   깎이고 0이면 방어 실패. 적 AI는 무변경(플레이어를 쫓음) · 플레이어가 코어 곁(중앙)에 서면 적이
#   dome로 몰려든다 → 자리를 못 비우고 양 측면을 막아야 한다. datacenter(자유 사냥 kill-all)와 정반대.
# 역할 분리: 근접(patrol/bomber/shield)=지면으로 들어와 코어 위협 / 원거리(sniper 발판·drone)=플레이어 압박.
# 클리어=웨이브 3 전멸(ENEMY_CLEAR). 실패=코어 함락. 램프: risk3.
static func _core_defense() -> Dictionary:
	return {
		"world_type":   "ARENA",
		"world_size":   Vector2(1920.0, 900.0),
		"player_start": Vector2(960.0, 760.0),   # 코어 곁(베이스)에서 시작
		"goal_type":    "ENEMY_CLEAR",
		"goal_pos":     Vector2.ZERO,
		"camera_mode":  "FIXED",
		"ground_y":     820.0,
		# 지켜야 할 코어 · 중앙 지면. dome 반경 360(=x 600..1320). 적은 이 밖에서 스폰해 안으로 밀려온다.
		# 타격 기반(2026-08-12): 적 1기가 1.5s 와인드업마다 1피해. hp 14 ≈ 적 1기 방치 21초(구 드레인
		# 120/6=20초와 등가) · 예고·요격 여지만큼 실질은 관대해짐. 밸런스 실플레이 대상.
		"defense_core": {"pos": Vector2(960.0, 820.0), "hp": 14.0, "radius": 360.0, "interval": 1.5},
		"platforms": [
			# 좌우 상단 저격 발판(dome 밖, 중앙과 수평거리 700) · 플레이어만 압박, 코어는 못 깎음.
			{"pos": Vector2(260, 560),  "w": 200.0},
			{"pos": Vector2(1660, 560), "w": 200.0},
			# dome 가장자리 근처 낮은 발판 · 플레이어 발판전/사격 각. 지면 적은 안 오름(플레이어 전용).
			{"pos": Vector2(560, 690),  "w": 150.0},
			{"pos": Vector2(1360, 690), "w": 150.0},
		],
		# 사냥 모드 · 지상 적이 감지 범위(260/360px) 무시하고 코어/플레이어 쪽으로 전진.
		# 이 플래그 없이는 가장자리 스폰(220/1700)이 중앙(960)을 영영 감지 못 해 "밀려온다"가
		# 성립하지 않는다(저지선과 같은 함정 · 2026-08-11 저지선 실플레이에서 발견, 여기도 동형).
		"waves_hunt": true,
		# waves: 방어 압박이 단계적으로 고조. 모두 dome 밖(x<600 또는 x>1320)에서 스폰해 밀려온다.
		# 양쪽의 무게를 다르게 둔다. 첫 웨이브는 오른쪽이 무겁고, 마지막은 표시가 꺼진 왼쪽으로 둘이 온다.
		# 무거운 쪽으로 나가면 가벼운 쪽이 코어에 닿으므로, 어느 쪽을 비울지 웨이브마다 다시 정해야 한다.
		"waves": [
			{
				"trigger": "immediate",
				"banner":  "WAVE 1",
				"enemies": {
					"patrol": [Vector2(220, 790.0), Vector2(1700, 790.0), Vector2(1790, 790.0)],
				},
			},
			{
				"trigger": "prev_half",   # 1웨이브 절반 처치 시 · 근접 러셔 + 저격 도입
				"banner":  "WAVE 2",
				"enemies": {
					"bomber": [Vector2(200, 790.0), Vector2(1720, 790.0)],
					"sniper": [Vector2(260, 530.0)],
					"patrol": [Vector2(1800, 790.0)],   # 왼쪽 저격수를 잡으러 가면 이쪽이 코어에 닿는다
				},
			},
			{
				"trigger": "prev_clear",  # 2웨이브 전멸 시 · 최고조: 방패병 + 순찰 + 저격 + 드론
				"banner":  "FINAL WAVE",
				"enemies": {
					"shield": [Vector2(1700, 790.0)],
					# 오른쪽 순찰병은 방패 뒤에 붙어 오고, 왼쪽 둘은 방해 장치가 표시를 지운 길로 온다
					"patrol": [Vector2(130, 790.0), Vector2(220, 790.0), Vector2(1800, 790.0)],
					"sniper": [Vector2(1660, 530.0)],
					"drone":  [Vector2(960, 220.0)],
					# 막5 s12 절정(act_identity §7) · 코어 방어 최고조에서 좌측 시야가 꺼진다. dome 밖
					# (x480 < dome 좌측 600)이라 코어는 안 깎고, 좌측 진입로(스폰 220~600 구간) 마커만 소등.
					# 우측은 밝게 유지(비대칭, fair). ENEMY_CLEAR라 반드시 처치("우선 표적").
					"jammer": [Vector2(480, 790.0)],
				},
			},
		],
		# 폴백 enemies (waves 미인식 환경에서도 비슷한 도전이 되도록 합집합 유지)
		"enemies": {
			"patrol": [Vector2(220, 790.0), Vector2(1700, 790.0)],
			"sniper": [Vector2(260, 530.0), Vector2(1660, 530.0)],
			"drone":  [Vector2(960, 220.0)],
			"bomber": [Vector2(200, 790.0), Vector2(1720, 790.0)],
			"shield": [Vector2(1720, 790.0)],
			"jammer": [Vector2(480, 790.0)],
		},
		"rewards": {
			# dome 밖 발판 위 소량 보상(코어 곁을 오래 비우지 않게 dome 근처엔 안 둠).
			"xp_orbs":    [Vector2(260, 520.0), Vector2(1660, 520.0)],
			"hp_pickups": [Vector2(960, 640.0)],   # 코어 바로 뒤 위 · 방어 중 회복
		},
		"spikes": [],
		"arena_clear_xp": 4,
	}

# ─── 감시 회랑 (HORIZONTAL) · 쓸어내는 스캔 빔(리듬) 기믹 맵 (막4) ─────────
# 정체성: 수직 스캔 빔(SweepBeam)이 통로를 왼→오로 주기적으로 훑는다. 빔이 지날 때 차폐 니치(감시
#   사각) 안에 있으면 스캔을 피하고, 노출되면 피해. rest→경고→훑기 리듬 = 예측 가능.
#   · 빔은 380px/s(플레이어 240보다 빠름) · 앞지르지 못하고 니치로 대피해야. rest(빔 없음) 동안 다음
#     니치로 달린다. stop-and-go 절제 리듬(collapse의 "계속 달려"와 정반대).
#   · 세이프 판정은 x밴드(니치)만 · 니치 x구간(±90) 안이면 높이 무관 안전. 니치 사이 갭이 위험 구간.
# 램프: risk3. 적은 최소(빔이 주역). 배경=감시 스캐너 시그니처(checkpoint 스캔 확장).
static func _scanner_sweep() -> Dictionary:
	# 페이싱 확장 파일럿(2026-08-16): 3800→6600 + 중간 관문 = 빔 동기 게이트(beam 모드).
	# 관문 텍스처 = 리듬 역전: 니치(3520)에서 빔을 기다렸다가, 빔이 게이트를 지나는 순간
	# 꽁무니를 쫓아 통과한다(피하던 빔을 한 번은 따라 달리는 변주). 후반은 니치 간격이
	# 440→620으로 벌어져 같은 리듬의 고조 + 노출 구간에 patrol이 선다.
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(6600.0, 720.0),
		"player_start": Vector2(180.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(6480.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"mid_gate": {"x": 3700.0, "mode": "beam"},
		# 수직 스캔 빔. 왼쪽에서 오른쪽으로 훑고 rest 뒤에 되풀이한다. 레일은 마지막 니치(6000) 너머 6320에서 끝난다. 골 앞은 쉬는 자리다
		# (2026-08-22 "맵 밖까지 따라온다").
		# 2026-12-23: 방 전체를 다 훑으면 한 바퀴에 19초라 요원은 방을 지나는 동안 빔을 한두 번밖에 만나지 못했고, 때를 놓치면
		# 관문 앞에서 17초를 기다렸다. near 로 화면 둘레만 훑어 6~7초마다 온다. 레일은 출발점(180) 오른쪽에서 시작해,
		# 첫 빔은 요원 앞에서 켜져 멀어져 간다. 맞지 않고 서서 보고 배우는 자리다.
		"sweep_beam": {
			# y_top 120 = 카메라 시야 안(HUD 아래) · 레일·헤드가 화면에 보여야 실물 출처가 성립.
			"x_start": 300.0, "x_end": 6320.0, "y_top": 120.0, "y_bot": 640.0,
			"speed": 380.0, "rest": 1.2, "telegraph": 0.7, "beam_half": 24.0,
			"near": true, "gate_open": [3740.0, 4640.0],
		},
		# 차폐 니치(세이프 밴드 중심 x) · 빔이 지날 때 이 x구간(±niche_half)에 있으면 스캔 사각.
		# 첫 니치(480)는 시작점(180) 가까이 둬 첫 빔(rest 1.2+tele 0.7=1.9s) 전에 도달 가능.
		# 3520 = 게이트(3700) 대기 니치. 후반 4140~6000은 간격 620(전반 440)으로 고조.
		"cover_niches": [480.0, 900.0, 1340.0, 1780.0, 2220.0, 2660.0, 3100.0, 3520.0,
			4140.0, 4760.0, 5380.0, 6000.0],
		"niche_half": 90.0,
		"platforms": [],
		# 최소 · 니치 사이 갭에 배치. 빔 리듬 사이에 처리하거나 지나친다(빔이 주역).
		# 묻는 것: 대피 칸을 누가 먼저 차지하고 있는가. 칸을 지키는 경비를 빔이 오기 전에 몰아내야 내가 숨는다.
		# 관문(3700) 바로 앞뒤의 바닥은 빔을 쫓아 달리는 자리라 비워 둔다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(900, 600), "face": -1, "post": true},   # 대피 칸
				{"pos": Vector2(2440, 600), "face": -1},
				{"pos": Vector2(4450, 600), "face": 1, "range": 130.0},
				{"pos": Vector2(5380, 600), "face": 1, "post": true},   # 대피 칸
				{"pos": Vector2(6000, 600), "face": -1, "post": true},  # 마지막 대피 칸. 5690에 두면 멀리서 잡고 남은 1100px를 빈손으로 걸었다
			],
			"shield": [{"pos": Vector2(2220, 600), "face": -1}],        # 대피 칸
			"grenadier": [{"pos": Vector2(4760, 600), "face": -1}],     # 대피 칸
			"drone": [Vector2(3420, 220)],   # 관문 앞에서 빔을 기다리는 동안 온다. 기다리는 시간이 비지 않는다
			# 막4 재머 흔해짐(act_identity §6) · 후반 니치(3100) 오염: 대피처에 서면 시야가 꺼진다.
			# 빔 rest 동안 니치 안에서 부술 수 있어(HP3) fair. 대기 니치(3520)는 반경(340) 밖.
			"jammer": [Vector2(3100, 540.0)],
		},
		# 비틀기: 관문은 빔이 지나는 2.4초만 열린다. 닫힌 문 앞에서 기다리는 동안 지나온 쪽에서 경비 둘이 따라붙는다.
		# 문을 등지고 버티다가, 빔이 오면 대기 칸(3520)에 숨고, 지나가면 뒤쫓아 달린다.
		"ambushes": [{"x": 3400.0, "enemies": {"patrol": [Vector2(3000, 600), Vector2(2920, 600)]}}],
		"rewards": {
			# 모두 칸과 칸 사이(노출 구간)에 있다. 빔 리듬을 타야 줍는다.
			"xp_orbs":    [Vector2(690, 540.0), Vector2(1560, 540.0), Vector2(2000, 540.0),
				Vector2(2880, 540.0), Vector2(3300, 540.0), Vector2(4450, 540.0), Vector2(5070, 540.0)],
			"hp_pickups": [Vector2(2440, 540.0), Vector2(5690, 540.0)],
		},
		"spikes": [],
	}

static func _holdout() -> Dictionary:
	return {
		"world_type":   "ARENA",
		"world_size":   Vector2(1920.0, 900.0),
		"player_start": Vector2(960.0, 750.0),   # 중앙 거점
		"goal_type":    "ENEMY_CLEAR",
		"goal_pos":     Vector2.ZERO,
		"camera_mode":  "FIXED",
		"ground_y":     820.0,
		# 부서지는 바리케이드. 안쪽 둘이 주 엄폐이고 바깥 둘은 완충이다. 좌우 대칭.
		# 안쪽 두 방벽 사이에서 쏜 탄은 방벽의 틈으로 나가고 적의 탄은 막힌다(DestructibleCover.lets_out).
		# 내구는 바깥이 둘째 웨이브쯤, 안쪽이 넷째와 마지막 웨이브 사이에 무너지게 잡았다. 앞의 싸움에서는 버티고,
		# 뒤로 갈수록 자리를 잃는다. 바꾸면 fun_probe run --hits 의 (엄폐물이 부서짐) 줄에서 몇 초를 버티는지 본다.
		"destructible_covers": [
			{"pos": Vector2(740.0, 820.0),  "w": 92.0, "h": 92.0, "hp": 16},
			{"pos": Vector2(1180.0, 820.0), "w": 92.0, "h": 92.0, "hp": 16},
			{"pos": Vector2(470.0, 820.0),  "w": 84.0, "h": 78.0, "hp": 8},
			{"pos": Vector2(1450.0, 820.0), "w": 84.0, "h": 78.0, "hp": 8},
		],
		# 좌우 벽 포탑 · 안쪽으로 훑어 바리케이드를 갉는다(LoS 무관). 엄폐 몸통 높이(y782)로 발사.
		# 엄폐가 다 부서지면 이 탄이 플레이어에게 도달 → "엄폐 소모 = 노출" 압박.
		"traps": [
			{"x": 110.0,  "y": 782.0, "dir": "right", "interval": 2.2, "phase": 0.0, "telegraph": 0.7, "dmg": 1},
			{"x": 1810.0, "y": 782.0, "dir": "left",  "interval": 2.2, "phase": 1.1, "telegraph": 0.7, "dmg": 1},
		],
		"platforms": [
			# 좌우 상단 저격 발판 · 엄폐 위 각으로 플레이어만 압박(pop 타이밍을 좁힘).
			{"pos": Vector2(340, 532), "w": 170.0},
			{"pos": Vector2(1580, 532), "w": 170.0},
			# 저격 발판 도달 계단(2026-08-11) · 이 게임은 마우스 조준이 없어(수평탄) 높은 저격수는
			# 수류탄 각/엄폐 위 점프샷 말고는 못 잡는데, ENEMY_CLEAR라 처치 경로 보장이 필요.
			# 지상(820)→계단(700, 단일 풀점프)→저격 발판(520, 더블점프). 저격 압박 정체성은 유지.
			{"pos": Vector2(520, 700), "w": 110.0},
			{"pos": Vector2(1400, 700), "w": 110.0},
		],
		# 사냥 모드 · 지상 적(patrol/bomber/shield)이 감지 범위 무시하고 플레이어 쪽으로 전진 +
		# 바리케이드 타넘기. 이 플래그 없이는 좌우 스폰이 감지(260px) 밖 + 엄폐 솔리드에 막혀
		# 스폰 지점만 순찰한다("계속 왼쪽으로만 가는" 버그, 2026-08-11 실플레이).
		"waves_hunt": true,
		# waves: 근접 저지가 단계적으로 고조. 좌우 지면에서 밀려와 바리케이드를 타넘는다.
		"waves": [
			{
				"trigger": "immediate",
				"banner":  "WAVE 1",
				"enemies": {
					"patrol": [Vector2(180, 790.0), Vector2(1740, 790.0)],
				},
			},
			{
				"trigger": "prev_half",   # 1웨이브 절반 처치 시 · 자폭병 러셔 + 저격 도입
				"banner":  "WAVE 2",
				"enemies": {
					"bomber": [Vector2(150, 790.0), Vector2(1770, 790.0)],
					"sniper": [Vector2(340, 502.0)],
				},
			},
			# ── 배치 3 확장(2026-08-19): 웨이브 3 → 6(room_chain_expansion §3 · 목표 막4 100~130s).
			# 농성 아크: 개전 → 폭탄 압박 → 좌측 스쿼드 → 원거리+호출 → 우측 스쿼드 → 재머 절정.
			# 엄폐(hp 4~6)는 유한 자원 - 후반일수록 노출 고조가 이 맵의 정체성.
			# ── 혼성 진형(2026-08-20 사용자): 같은 타입 뭉침을 스쿼드로 재편. 방패 근처(300px)
			# 정찰병은 스폰 직후 그 방패의 호위가 된다(StageWaves._assign_wave_escorts).
			{
				"trigger": "prev_clear",
				"banner":  "WAVE 3",
				"enemies": {
					# 좌측 전진 스쿼드: 방패 선두 + 정찰 2 후위 - 관통 한 줄로 안 쓸린다.
					"shield": [Vector2(230, 790.0)],
					"patrol": [Vector2(150, 790.0), Vector2(90, 790.0)],
				},
			},
			{
				"trigger": "prev_half",   # 파도가 반쯤 남았을 때 위에서 협공 - 겹침 압박
				"banner":  "WAVE 4",
				"enemies": {
					# 저격 이중 사선 + 호출병: 사선에 묶여 있는 동안 증원이 계속 불려 온다.
					"sniper": [Vector2(340, 502.0), Vector2(1580, 502.0)],
					"caller": [Vector2(1700, 790.0)],
				},
			},
			{
				"trigger": "prev_clear",
				"banner":  "WAVE 5",
				"enemies": {
					# 오른쪽에서 방패병과 호위 순찰병이 오고, 그 뒤의 유탄병이 방벽 너머로 던진다.
					# 여기까지 방벽 뒤에서 버틴 요원이 처음으로 자리를 옮겨야 하는 웨이브다.
					"shield": [Vector2(1600, 790.0)],
					"patrol": [Vector2(1680, 790.0)],
					"grenadier": [Vector2(1780, 790.0)],
				},
			},
			{
				"trigger": "prev_clear",
				"banner":  "FINAL WAVE",
				"enemies": {
					# 중앙 스쿼드 + 양익 저격 + 재머 절정.
					"shield": [Vector2(960, 790.0)],
					"patrol": [Vector2(880, 790.0), Vector2(1040, 790.0)],
					"sniper": [Vector2(340, 502.0), Vector2(1580, 502.0)],
					"jammer": [Vector2(1300, 790.0)],   # 오른쪽 방벽(1180)과 겹치지 않게 그 바깥에 둔다
				},
			},
		],
		# 폴백 enemies (waves 미인식 환경에서도 비슷한 도전이 되도록 합집합)
		"enemies": {
			"patrol": [Vector2(180, 790.0), Vector2(1740, 790.0)],
			"bomber": [Vector2(150, 790.0), Vector2(1770, 790.0)],
			"sniper": [Vector2(340, 502.0), Vector2(1580, 502.0)],
			"shield": [Vector2(960, 790.0)],
			"drone":  [],
			"jammer": [Vector2(1300, 790.0)],
			"caller": [Vector2(1700, 790.0)],
			"grenadier": [Vector2(1780, 790.0)],
		},
		"rewards": {
			# 안쪽 엄폐 뒤(안전) xp / 중앙 뒤 hp · 거점을 오래 비우지 않게 중앙 근처에.
			"xp_orbs":    [Vector2(740, 760.0), Vector2(1180, 760.0)],
			"hp_pickups": [Vector2(960, 700.0)],
		},
		"spikes": [],
		"arena_clear_xp": 6,   # 웨이브 3→6 확장 상향(2026-08-19)
	}
