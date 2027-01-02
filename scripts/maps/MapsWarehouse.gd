class_name MapsWarehouse
extends RefCounted

# 물류 계열 맵의 배치 자료. 물류 창고, 화물 리프트.
# 게임은 이 파일을 직접 부르지 않고 MapData.get_layout 으로 읽는다. 사전의 키 뜻과 맵을 새로 넣는 순서는
# scripts/MapData.gd 머리말에 있다.

# ─── 20. 물류 창고 (HORIZONTAL, 막2) · 적재함 엄폐 + 혼합 근접(방패/폭격) ──
# 물류 창고 · 방 체인 3방(2026-08-18 방 체인 전면 확산 1호 · room_chain_expansion.md):
# 물류 동선 그대로 하역 → 보관 → 출하. 시그니처(컨베이어)는 방마다 쓰임이 다르다:
# 방1 = 벨트 학습(순방향 1개) / 방2 = 순·역 벨트 전투(원 창고 계승) / 방3 = 역벨트 위
# 출하 검수 관문(국소 전멸). 목표 합산 90~120s(막2~3 밴드).
static func _warehouse() -> Dictionary:
	return {"segments": [_warehouse_dock(), _warehouse_racks(), _warehouse_shipping()]}

# 방1 · 하역 도크. 트럭 베이 셔터 아래 벨트가 시작되는 곳 · 순방향 벨트로 "타면 빠르다"를
# 몸으로 배우고 가볍게 싸운다(온보딩 · 수칙 2 저단차).
static func _warehouse_dock() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3000.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(2880.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"devices": ["link", "weight"],
		"boxes": [
			{"what": "weight", "box": Vector2(1400, 512), "weights": [880, Vector2(1610, 238), 2498],
				"won": ["cut_weight", "프레스 내려놨습니다. 위에 서시면 올려 드릴게요.", 3.0],
				"crowd": [["patrol", Vector2(490, 600), {"face": 1, "ace": false}, 1.4], ["patrol", Vector2(760, 600), {"face": 1, "ace": false}, 2.6]]},
		],
		"held": [{"what": "gun", "at": Vector2(1500, 290), "wake": 930.0}],      # 막 1 의 끝에서 맡긴 포탑
		"platforms": [
			{"pos": Vector2(620, 470),  "w": 200.0},   # 하역 단
			{"pos": Vector2(1240, 450), "w": 180.0},
			{"pos": Vector2(1780, 470), "w": 180.0},
			{"pos": Vector2(2350, 450), "w": 180.0},
			{"pos": Vector2(1800, 250), "w": 200.0},   # 둘째 추를 타야 닿는 위층. 아래 발판에서는 두 번 뛰어도 닿지 않는다
		],
		# 묻는 것: 벨트에 실려 누구 앞으로 가는가. 벨트의 끝마다 앞을 막는 적이 서 있고, 둘째 벨트는 유탄병이 위에서 내려다본다.
		# 예전 배치는 "별거 없이 쉽게 지나왔어"(사용자 2026-08-18)라는 말을 들어 수를 늘렸다. 2026-12-29 에 적의 체력을 올린 다음에는 보통 봇이 32번 들어가 31번 쓰러져서, 발판의 경비를 빼고 벨트 끝의 방패병을 경비로 바꿨다(2026-12-31).
		"enemies": {
			"patrol": [
				{"pos": Vector2(700, 600), "face": 1, "ace": false},
				{"pos": Vector2(1665, 600), "face": 1, "post": true, "ace": false},
				{"pos": Vector2(1310, 600), "face": -1, "post": true, "ace": false},      # 첫 벨트의 끝을 막고 선다
				{"pos": Vector2(2660, 600), "face": -1},
			],
			"bomber": [{"pos": Vector2(1560, 600), "face": 1, "post": true}, Vector2(2600, 600)],
			"grenadier": [{"pos": Vector2(2350, 428), "face": -1, "post": true}],
		},
		"rewards": {
			"xp_orbs":    [Vector2(1295, 420.0), Vector2(2405, 420.0), Vector2(1760, 208.0)],
			"hp_pickups": [Vector2(1720, 570.0), Vector2(1850, 208.0)],
		},
		# 첫 벨트(460~1180) 위로는 내리지 않는다. 실려 가다가 그대로 부딪힌다
		"rush": [
			{"x": 400.0, "men": [650.0, 700.0, {"kind": "bomber", "x": 750.0}]},
			{"x": 1600.0, "men": [{"x": 1930.0, "ace": true, "arms": "mg"}, 1980.0, 2030.0]},
		],
		"spikes": [],
		"no_spike_fallback": true,   # 벨트 리듬이 시그니처 · 가시 소음 금지(지하철 동형)
		"conveyors": [
			{"x1": 460.0,  "x2": 1180.0, "dir": 1, "speed": 120.0},
			{"x1": 1750.0, "x2": 2450.0, "dir": 1, "speed": 120.0},
		],
		"route_lines": [
		],
	}

# 방2 · 보관 랙(원 창고 계승). 순·역 벨트 2개 + 적재탑 · 역벨트를 거스르며 자폭병·방패병을
# 상대하는 이 맵의 본 손맛.
static func _warehouse_racks() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(4600.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(4480.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"devices": ["link", "weight"],
		"boxes": [
			{"what": "weight", "box": Vector2(1390, 512), "weights": [Vector2(890, 318), Vector2(1700, 238)]},
			{"what": "weight", "box": Vector2(2400, 512), "weights": [Vector2(2780, 238), Vector2(3430, 318), Vector2(3970, 238)],
				"crowd": [["patrol", Vector2(3120, 600), {"face": -1, "ace": false}, 1.8]]},
		],
		"platforms": [
			# 적재함 + 적재탑 3개(수칙 3·5) · 벨트와 결합: 순방향(700~1350) 탄력으로 탑 A,
			# 역방향(1650~2350) 상공은 탑 B가 전투 배점, 후반 순방향(2600~3350) 위 탑 C(저격).
			{"pos": Vector2(560, 460),  "w": 220.0},
			{"pos": Vector2(1080, 440), "w": 180.0},
			{"pos": Vector2(1180, 330), "w": 120.0},   # 적재탑 A(XP)
			{"pos": Vector2(1500, 450), "w": 140.0},
			{"pos": Vector2(1860, 330), "w": 110.0},   # 적재탑 B(역벨트 상공 배점)
			{"pos": Vector2(2060, 440), "w": 180.0},
			{"pos": Vector2(2560, 460), "w": 220.0},
			{"pos": Vector2(2980, 450), "w": 180.0},
			{"pos": Vector2(3300, 330), "w": 120.0},   # 적재탑 C(저격 배점)
			{"pos": Vector2(3250, 548), "w": 120.0},
			{"pos": Vector2(3760, 460), "w": 200.0},
			{"pos": Vector2(4180, 450), "w": 160.0},
			# 추를 타야 닿는 위층 셋. 아래 발판에서는 두 번 뛰어도 닿지 않는다
			{"pos": Vector2(1515, 250), "w": 190.0},
			{"pos": Vector2(2960, 250), "w": 200.0},
			{"pos": Vector2(4180, 250), "w": 170.0},
		],
		# 묻는 것: 벨트가 어느 추 밑으로 누구를 실어 오는가. 배전함 둘이 추를 다섯 거느리고, 추는 모두 벨트의 끝이나 탑의 곁에 있다.
		# 폭탄병 셋 가운데 둘은 추의 바로 곁에 등을 보이고 서 있다. 케이블을 끊는 순간 깔려서 곁의 경비까지 함께 터진다.
		# 거꾸로 흐르는 마지막 벨트(3600~4300)는 폭탄병을 추 밑으로 싣고 온다. 저항을 몰아 둔 자리다(사용자 2026-08-18).
		"enemies": {
			"patrol": [
				{"pos": Vector2(780, 600), "face": 1, "ace": false},
				{"pos": Vector2(1755, 600), "face": 1, "post": true, "ace": false},     # 첫 배전함의 추 곁
				{"pos": Vector2(1860, 308), "face": -1, "post": true, "ace": false},   # 적재탑 B
				{"pos": Vector2(2726, 600), "face": 1, "post": true, "ace": true},     # 둘째 배전함의 추 곁. 이 방의 조준병은 이 하나다
				{"pos": Vector2(3300, 308), "face": -1, "post": true},   # 적재탑 C
			],
			"sniper": [Vector2(4235, 428)],                              # 마지막 벨트의 정면. 건너편 발판과 추 위에서 총이 닿는다
			"bomber": [
				{"pos": Vector2(1646, 600), "face": 1, "post": true},
				{"pos": Vector2(2834, 600), "face": 1, "post": true},
				{"pos": Vector2(4300, 600), "face": -1},
			],
			"shield": [{"pos": Vector2(2560, 600), "face": -1, "post": true, "range": 40.0}],      # 벨트의 바깥. 벨트(1700~2350)에 세우면 요원이 추에서 내려서는 자리(1650)까지 실려 간다
		},
		"rewards": {
			"gate_orbs":  [Vector2(3720, 184.0), Vector2(3760, 184.0)],   # 삼단 점프로만 닿는 높이(StageRewards.GATE_UP)
			"xp_orbs":    [Vector2(1180, 300.0), Vector2(1515, 208.0), Vector2(2060, 410.0), Vector2(3335, 300.0), Vector2(4150, 208.0)],
			"hp_pickups": [Vector2(1895, 300.0), Vector2(2480, 570.0), Vector2(2960, 208.0), Vector2(4215, 208.0)],   # 바닥에는 가운데의 하나뿐이고 나머지는 적재탑 B와 위층에 있다
		},
		"rush": [
			{"x": 800.0, "men": [1050.0, 1100.0, 1280.0, {"x": 1320.0, "ace": true}]},
			{"x": 1880.0, "men": [2170.0, 2220.0, 2270.0, {"kind": "bomber", "x": 2320.0}]},
			{"x": 2700.0, "men": [{"x": 3090.0, "ace": true, "arms": "mg"}, 3140.0]},
			{"x": 3480.0, "men": [3720.0, 3770.0, 3820.0, {"kind": "grenadier", "x": 3880.0}]},      # 저격수(4235)의 사거리에 들기 앞
		],
		"spikes": [],
		# 시그니처 · 컨베이어 바닥(§8 확산 6호, 2026-08-17): 지면 구간이 흐른다.
		# 벨트 A = 순방향(타면 빠름) / 벨트 B = 역방향(거스르며 자폭병·방패병 상대 = 이 맵 손맛) /
		# 벨트 C = 순방향(탑 C 저격 아래 질주) / 벨트 D = 역방향(막판 저항).
		"conveyors": [
			{"x1": 700.0,  "x2": 1350.0, "dir": 1,  "speed": 120.0},
			{"x1": 1700.0, "x2": 2350.0, "dir": -1, "speed": 140.0},
			{"x1": 2840.0, "x2": 3420.0, "dir": 1,  "speed": 130.0},
			{"x1": 3600.0, "x2": 4300.0, "dir": -1, "speed": 140.0},
		],
		"route_lines": [
		],
	}

# 방3 · 출하 게이트. 역벨트가 출구까지 이어지고, 게이트 앞 검수 구역을 정리해야 문이 열린다
# (mid_gate clear = 관문 문법 §6 · 검문소 ⓑ 재사용). 체인의 절정.
static func _warehouse_shipping() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3200.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3080.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"devices": ["link", "weight"],
		"boxes": [
			{"what": "weight", "box": Vector2(1600, 512), "weights": [Vector2(1060, 428), Vector2(1752, 438), Vector2(2290, 428), Vector2(2800, 448)],
				"crowd": [["patrol", Vector2(1752, 600), {"face": -1, "ace": false}, 1.4]]},      # 둘째 추의 밑
		],
		"mid_gate": {"x": 2950.0, "mode": "clear", "zone": [2300.0, 2900.0], "own_hint": true},
		"platforms": [
			{"pos": Vector2(700, 460),  "w": 200.0},
			{"pos": Vector2(1300, 440), "w": 160.0},
			{"pos": Vector2(1900, 450), "w": 170.0},
			{"pos": Vector2(2640, 460), "w": 180.0},   # 검수 구역 상단(저격 배점)
		],
		# 묻는 것: 누구부터 끊어야 문이 열리는가. 노란 선 안쪽에 역할이 다른 넷을 두었다(관문 저항은 사용자 2026-08-18 요청).
		# 방패병은 두지 않는다. 구역(2300~) 안에 넣으면 정면 교착에서 문이 안 열리고(봇 실측 90초 초과), 벨트(600~1500)에 세우면 내려놓은 추의 뒤로 실려 가 길을 막는다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(900, 600), "ace": false},
				{"pos": Vector2(1658, 600), "face": 1, "post": true, "ace": false},      # 둘째 추에 폭탄병이 깔리면 함께 쓰러진다
				{"pos": Vector2(2540, 600), "face": -1, "ace": false},      # 둘째 벨트(1800~2500)의 바깥. 벨트에 세우면 왼쪽 끝으로 실려 가 뛰어오르는 자리에 쌓인다
				{"pos": Vector2(2620, 600), "face": -1},
			],
			"bomber": [{"pos": Vector2(1700, 600), "face": 1, "post": true}],
			"sniper": [Vector2(2705, 428)],      # 발판의 오른쪽 끝. 배전함과 방해 장치를 다루는 자리까지는 조준선이 닿지 않는다
			"jammer": [Vector2(1915, 428)],      # 뛰어오르는 왼쪽 끝을 비운다. 선반 위에 있어 바닥에서는 맞지 않는다. 높이가 같은 앞의 발판(1300)에서 쏘거나 올라가야 한다
			"grenadier": [{"pos": Vector2(2744, 600), "face": -1, "post": true}],   # 마지막 추의 바로 곁. 배전함을 끊어 두면 VEIL 이 맡는다
		},
		"rewards": {
			"xp_orbs":    [Vector2(1300, 410.0), Vector2(1955, 420.0)],
			"hp_pickups": [Vector2(1560, 570.0), Vector2(2695, 430.0)],   # 마지막 것은 구역 안, 저격수의 자리
		},
		"rush": [
			{"x": 500.0, "men": [780.0, 830.0, {"x": 950.0, "ace": true}]},
			{"x": 1080.0, "men": [1360.0, 1420.0, 1470.0, {"x": 1520.0, "ace": true}]},
			{"x": 1800.0, "men": [2090.0, 2140.0, {"kind": "bomber", "x": 2190.0}]},
		],
		"spikes": [],
		"no_spike_fallback": true,
		"conveyors": [
			{"x1": 600.0,  "x2": 1500.0, "dir": -1, "speed": 120.0},
			{"x1": 1800.0, "x2": 2500.0, "dir": -1, "speed": 100.0},
		],
		"route_lines": [
			# own_hint로 공통 게이트 힌트를 껐으므로, 거기에만 있던 "노란 선" 시각 안내를 이 줄이 흡수.
			# "검수 인원" → "경비": 구역 라벨("남은 경비 N")과 호칭 통일(무맥락 검수 FAIL① 수정, 2026-08-24).
			{"x": 1250.0, "about": "line", "who": "veil", "text": "경비가 문 앞에 몰려 있어요. 노란 선 안에 있는 경비만 잡으면 열립니다.", "dur": 3.6, "hint": 5.0},
		],
	}

# ─── 26. 화물 리프트 (HORIZONTAL, 막2) · 이동 발판 기믹 주역 ──
# reskin 탈피 첫 "진짜 기믹 맵"(2026-06-26, act_identity 2번 레버). 정비 화물구역:
# 스파이크 구덩이(dmg2) 위를 왕복하는 화물 리프트(MovingPlatform)를 타이밍 맞춰 건넌다.
# 발판이 동선의 *주역* · 적은 최소(patrol 3). 지면은 연속이라 구덩이=스파이크 구간(한 구덩이 도보
# 횡단≈치명) → 발판이 안전 동선. 단 떨어져도 즉사 아님(dmg2 진입 1회=HP 손실)이라 완주 안전.
# 중앙 수직 리프트는 XP 보너스(선택 · 메인 동선 아님). cycle 넉넉(5~5.5s)·phase 엇갈림으로 리듬.
# 방 체인 3방(2026-08-21 배치 4 · "페리 릴레이 3방"): 하역 마당(학습: 단일 페리 + 수직
# 보너스) → 릴레이 홀(본 손맛: 공중 갈아타기 + 저격 사선) → 출하 갠트리(절정: 3연속
# 갈아타기 + 저격 크로스). 관문 없음 · 기믹 리듬 자체가 문(구성 중복 금지 원칙 유지).
static func _freight_lift() -> Dictionary:
	return {"segments": [_freight_yard(), _freight_relay(), _freight_gantry()]}

# 방1 · 하역 마당. 단일 페리 2 + 수직 보너스 리프트 · 타이밍 학습.
static func _freight_yard() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3800.0, 720.0),
		"player_start": Vector2(140.0, 520.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3680.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		# 구덩이 건너편의 포탑이 승강대에 탄 요원을 노린다. 배전함은 이쪽 땅에서 구덩이 너머로 쏠 수 있다.
		# 프레스는 막 2에서 맡긴 판에만 보랏빛으로 깨어난다. 내리는 자리마다 하나씩 매달려 있고, 되찾으면 거기 서 있던 경비 위로 떨어진다.
		"devices": ["link", "weight"],
		"boxes": [
			{"what": "gun", "at": Vector2(1204, 336), "box": Vector2(1204, 512), "look": PI,
				"wake": 860.0, "pace": 1.8,      # 승강대에 올라탄 다음에 깨어나고, 겨누는 시간이 길어서 줄을 보고 비킬 수 있다
				"feed": [Vector2(4180, 34), Vector2(1230, 34), Vector2(1212, 50)], "rods": [1312.0, 1498.0, 1655.0, 1862.0, 2034.0, 2246.0, 2418.0, 2611.0, 2774.0, 2982.0, 3143.0, 3338.0, 3546.0, 3702.0], "with": [
				{"what": "weight", "back": true, "weights": [1462.0], "high": 384.0}]},
			# 벨트를 다 거슬러 온 다음의 추. 손을 대면 문 앞에 선 방패병 위로 떨어진다
			{"what": "weight", "back": true, "box": Vector2(3110, 512), "weights": [3490.0], "high": 384.0},
		],
		"no_spike_fallback": true,
		"platforms": [
			{"pos": Vector2(1330, 300), "w": 150.0},   # 수직 리프트 상단 보너스 알코브
			{"pos": Vector2(2680, 470), "w": 170.0},   # 벨트 위의 점검대 둘. 올라서면 벨트에 밀리지 않는다
			{"pos": Vector2(2880, 400), "w": 190.0},
		],
		"moving_platforms": [
			{"from": Vector2(800, 520), "to": Vector2(1064, 520), "w": 180.0, "cycle": 4.6, "phase": 0.0},
			# 보너스 · 중앙 수직 리프트(지면→알코브). 선택(메인 동선 아님).
			{"from": Vector2(1330, 580), "to": Vector2(1330, 340), "w": 130.0, "cycle": 4.5, "phase": 0.2},
			{"from": Vector2(1660, 480), "to": Vector2(2040, 480), "w": 180.0, "cycle": 5.5, "phase": 0.35},
		],
		# 묻는 것: 내리는 자리에 누가 서 있는가. 승강대에서는 물러설 곳이 없으니, 타기 전에 건너편을 보고 언제 뛰어내릴지 정한다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(610, 600), "face": 1},
				{"pos": Vector2(1500, 600), "face": -1},
				{"pos": Vector2(1370, 268), "face": 1, "post": true},   # 높은 칸의 보상을 지킨다
			],
			# 문 앞의 마지막 고비. 밀쳐도(약 95px 밀린다) 떨어질 구덩이가 없는 자리에 세웠다. 추를 되찾으면 바로 머리 위에 매달려 있다
			"shield": [{"pos": Vector2(3490, 600), "face": -1, "post": true, "range": 40.0}],
		},
		"rewards": {
			"gate_orbs":  [Vector2(2860, 124.0), Vector2(2900, 124.0)],   # 삼단 점프로만 닿는 높이(StageRewards.GATE_UP)
			"xp_orbs":    [Vector2(1300, 270.0), Vector2(1390, 270.0), Vector2(2650, 430.0)],
			"hp_pickups": [Vector2(2190, 570.0), Vector2(3040, 570.0)],   # 구덩이를 다 건넌 자리, 벨트를 다 거슬러 온 자리
		},
		"spikes": [
			{"x": 960.0, "w": 300.0, "dmg": 2},
			{"x": 1850.0, "w": 340.0, "dmg": 2},
		],
		# 짐을 나누는 벨트. 거꾸로 흘러서 요원을 구덩이 쪽으로 밀고, 줄을 타고 내려온 떼를 요원 앞으로 실어 온다. 벨트의 끝에서 구덩이까지는 320px 이 남는다.
		"conveyors": [{"x1": 2340.0, "x2": 2800.0, "dir": -1, "speed": 120.0}],
		# 차례: 벨트가 실어 오는 떼, 점검대에서 벨트로 뛰어내리는 떼, 문 앞의 떼와 방패병. 구덩이를 건넌 자리와 벨트를 지난 자리에 회복이 하나씩 있다. 두 구덩이 사이의 섬은 좁고 장치가 많아서 떼를 부르지 않는다.
		"rush": [
			{"x": 2230.0, "men": [{"x": 2455.0, "ace": true, "arms": "mg"}, 2505.0, 2555.0, 2610.0, 2660.0]},
			{"x": 2530.0, "men": [{"x": 3000.0, "elite": true}, 2840.0, 2890.0, 2751.0, 2305.0]},
			{"x": 3070.0, "men": [3292.0, 3334.0, {"x": 3376.0, "elite": true}]},
		],
	}

# 방2 · 릴레이 홀. 페리 2대 공중 갈아타기 + 감시 저격 사선 · 본 손맛.
static func _freight_relay() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(4400.0, 720.0),
		"player_start": Vector2(140.0, 520.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(4280.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		# 포탑의 배전함은 둘째 승강대에 탄 채로 앞을 쏘면 맞는다. 이어받으면 거치대의 저격수와 내리는 자리의 경비를 VEIL 이 맡는다.
		# 추의 배전함은 막 2에서 추를 맡긴 판에만 있다. 추는 두 승강대 사이의 틈에 매달려 있어서, 되찾으면 기다리지 않고 딛고 건너는 디딤돌이 된다.
		# 땅과 가까운 틈에는 매달지 않는다. 구덩이에 빠진 사람이 뛰어 나오려다 추의 밑면에 머리를 부딪힌다.
		# 넓은 턱의 배전함은 바닥의 전기 두 줄을 쥐고 있다. 되찾으면 건너오는 방패병이 그 위에서 방패를 떨어뜨리고, 뒤따라오는 떼가 쓰러진다.
		"devices": ["link", "weight", "hazard"],
		"boxes": [
			{"what": "weight", "back": true, "box": Vector2(560, 512), "weights": [1330.0], "high": 384.0},
			{"what": "gun", "at": Vector2(2100, 200), "box": Vector2(2100, 442), "look": PI,
				"pace": 1.4,
				"feed": [Vector2(4780, 34), Vector2(2126, 34), Vector2(2108, 50)], "rods": [2214.0, 2402.0, 2560.0, 2771.0, 2935.0, 3118.0, 3296.0, 3471.0, 3667.0, 3842.0, 4020.0, 4213.0, 4349.0]},
			{"what": "spark", "box": Vector2(2840, 460), "zones": [{"x": 2990.0, "w": 140.0}, {"x": 3195.0, "w": 150.0}]},
		],
		"no_spike_fallback": true,
		"platforms": [
			# 감시 저격 거치대 · 오르면 저격 정면 처치 + HP(리스크-리워드).
			{"pos": Vector2(2200, 430), "w": 130.0},
			{"pos": Vector2(2682, 470), "w": 170.0},   # 짐을 받는 턱. 첫 떼가 여기로 내려와 뛰어내린다
			{"pos": Vector2(3560, 440), "w": 200.0},   # 감시대
		],
		"moving_platforms": [
			# 승강대 1이 오른쪽 끝에 설 때 승강대 2도 왼쪽 끝에 와 선다(위상 0.0 과 0.5, 주기는 같다).
			# 둘 사이의 틈은 130px 이다. 추(1330)가 오르내릴 만큼은 벌어져 있고, 두 번 뛰면 넉넉히 건넌다. 170px 로 벌렸을 때는
			# 뛰는 동안 두 승강대가 서로 멀어져서, 끝을 정확히 딛고 뛰어도 닿지 않았다(BotFerry 로 재서 알았다).
			# 승강대 2는 485 보다 높이지 않는다. 거기서 두 번 뛰면 매달린 추의 밑면(바닥에서 384)에 머리를 부딪혀 구덩이로 떨어진다.
			{"from": Vector2(700, 520),  "to": Vector2(1180, 520), "w": 170.0, "cycle": 5.6, "phase": 0.0},
			{"from": Vector2(1480, 485), "to": Vector2(1830, 485), "w": 170.0, "cycle": 5.6, "phase": 0.5},
			# 마무리 단일 페리.
			{"from": Vector2(3800, 520), "to": Vector2(4080, 520), "w": 170.0, "cycle": 5.0, "phase": 0.3},
		],
		"route_lines": [
		],
		# 묻는 것: 갈아타며 저격수를 먼저 끊을 것인가. 거치대의 저격수는 갈아타는 자리(700~1950)를 겨누고,
		# 마지막 승강대를 기다리는 자리에는 건너편 유탄병의 유탄이 떨어진다.
		# 그 사이의 넓은 턱에서는 땅을 딛고 싸운다. 받는 턱에서 뛰어내리는 떼, 전기 두 줄 너머의 방패병, 감시대에서 뛰어내리는 떼의 차례이다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(590, 600), "face": 1, "range": 40.0},
				{"pos": Vector2(2330, 600), "face": -1, "post": true, "range": 40.0},   # 내리는 자리를 지킨다. 다음 승강대의 밑으로는 들어가지 않는다
			],
			"sniper": [Vector2(2200, 398.0)],
			"grenadier": [{"pos": Vector2(4160, 600), "face": -1, "post": true}],
			"shield": [{"pos": Vector2(3350, 600), "face": -1, "post": true, "range": 40.0}],   # 전기 두 줄의 바로 뒤. 되찾은 전기를 건너오면 방패를 떨어뜨린다
		},
		"rewards": {
			"gate_orbs":  [Vector2(2662, 194.0), Vector2(2702, 194.0)],   # 삼단 점프로만 닿는 높이(StageRewards.GATE_UP)
			"xp_orbs":    [Vector2(1325, 430.0), Vector2(2682, 430.0)],
			"hp_pickups": [Vector2(2200, 400.0), Vector2(2796, 570.0), Vector2(3610, 400.0)],
		},
		"spikes": [
			{"x": 1350.0, "w": 1360.0, "dmg": 2},   # 릴레이 구덩이 전체(670~2030)
			{"x": 3940.0, "w": 300.0, "dmg": 2},
		],
		"rush": [
			{"x": 2470.0, "men": [2695.0, 2740.0, 2245.0, 2155.0]},      # 둘은 받는 턱에서, 둘은 등 뒤의 저격수 거치대에서 뛰어내린다
			{"x": 3290.0, "men": [{"x": 3514.0, "elite": true}, 3560.0, 3602.0, {"kind": "bomber", "x": 3644.0}]},
		],
	}

# 방3 · 출하 갠트리(절정). 3연속 갈아타기 + 저격 크로스 · 램프의 정점.
static func _freight_gantry() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(4500.0, 720.0),
		"player_start": Vector2(140.0, 520.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(4380.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		# 앞의 두 승강대를 갈아타고 넓은 섬에서 싸운 다음, 마지막 승강대로 구덩이를 하나 더 건넌다. 포탑은 마지막 승강대의 끝에서 내리는 사람을 기다리고, 배전함은 그 승강대에 탄 채로 손이 닿는다.
		"devices": ["link", "weight"],
		"boxes": [
			{"what": "weight", "back": true, "box": Vector2(400, 512), "weights": [1180.0], "high": 384.0},
			{"what": "weight", "back": true, "box": Vector2(2060, 512), "weights": [2250.0, 2760.0], "high": 384.0},      # 넓은 섬의 하역 틀에 매달린 추 둘
			{"what": "gun", "at": Vector2(4190, 250), "box": Vector2(4190, 467), "look": PI,
				"wake": 3560.0, "pace": 1.8,
				"feed": [Vector2(4880, 34), Vector2(4216, 34), Vector2(4198, 50)], "rods": [4306.0, 4448.0]},
		],
		"no_spike_fallback": true,
		"platforms": [
			# 레일 보에 매단 화물대 둘. 앞의 것에는 저격수가 서고, 뒤의 것에는 보상이 있다.
			{"pos": Vector2(1340, 380), "w": 120.0},
			{"pos": Vector2(3850, 400), "w": 120.0},
			{"pos": Vector2(2980, 450), "w": 200.0},   # 하역 틀의 난간길
		],
		"moving_platforms": [
			# 앞의 둘을 잇달아 갈아탄다. 주기가 같고 앞의 것이 오른쪽 끝에 설 때마다 다음 것이 왼쪽 끝에 와 서므로, 때를 놓치지 않으면 멈추지 않고 건넌다.
			# 주기가 서로 다르면(전에는 5.2 와 5.0) 만나는 때가 조금씩 어긋나서, 다음 승강대를 1분 넘게 기다리는 판이 나온다.
			{"from": Vector2(550, 520),  "to": Vector2(1030, 520), "w": 170.0, "cycle": 5.6, "phase": 0.0},
			{"from": Vector2(1330, 485), "to": Vector2(1780, 485), "w": 170.0, "cycle": 5.6, "phase": 0.5},
			{"from": Vector2(3580, 510), "to": Vector2(4040, 510), "w": 170.0, "cycle": 5.6, "phase": 0.0},
		],
		"route_lines": [
		],
		# 묻는 것: 조준선을 보고 언제 뛸 것인가. 첫 턱은 비워 둔다. 승강대를 기다리며 조준선이 도는 때를 재는 자리다.
		# 섬에서는 떼가 세 번 온다. 땅, 하역 틀 위, 섬의 끝이다. 컨테이너는 다섯 발에 부서지는 가림막이다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(2330, 600), "face": -1, "post": true, "range": 40.0},   # 내리는 자리에서 멀찍이 선다
				{"pos": Vector2(4330, 600), "face": -1, "post": true},   # 마지막 승강대에서 내리는 자리는 비워 둔다
			],
			"sniper": [Vector2(1340, 348.0)],
		},
		"rewards": {
			"gate_orbs":  [Vector2(2960, 174.0), Vector2(3000, 174.0)],   # 삼단 점프로만 닿는 높이(StageRewards.GATE_UP)
			"xp_orbs":    [Vector2(1600, 430.0), Vector2(2980, 410.0), Vector2(3830, 360.0), Vector2(3870, 360.0)],
			"hp_pickups": [Vector2(2690, 570.0), Vector2(3400, 570.0)],
		},
		"spikes": [
			{"x": 1200.0, "w": 1400.0, "dmg": 2},   # 갠트리 구덩이 전체(500~1900)
			{"x": 3765.0, "w": 670.0, "dmg": 2},    # 섬을 지난 다음의 구덩이(3430~4100)
		],
		"destructible_covers": [
			{"pos": Vector2(2610, 600), "w": 90.0, "h": 150.0, "hp": 5, "style": "container"},
		],
		"rush": [
			{"x": 1760.0, "men": [{"x": 2010.0, "ace": true, "arms": "mg"}, 2110.0, {"kind": "bomber", "x": 2160.0}]},
			{"x": 2200.0, "men": [2425.0, 2466.0, {"x": 2507.0, "elite": true}]},
			{"x": 2710.0, "men": [{"x": 2940.0, "ace": true}, 2985.0, 3030.0, 3120.0, 3165.0]},
			{"x": 2990.0, "men": [{"x": 3215.0, "elite": true}, 3260.0, 3305.0, 3350.0]},
		],
	}
