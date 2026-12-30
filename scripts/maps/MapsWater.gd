class_name MapsWater
extends RefCounted

# 물 계열 맵의 배치 자료. 옛 배수로, 냉각 시설, 배수 펌프장, 냉각 배관 구역.
# 게임은 이 파일을 직접 부르지 않고 MapData.get_layout 으로 읽는다. 사전의 키 뜻과 맵을 새로 넣는 순서는
# scripts/MapData.gd 머리말에 있다.

# ─── 3. 옛 배수로 ───────────────────────────
# 방1 유입 수로는 어두운 방이다. 천장의 창살로 떨어지는 빛 두 줄기를 대시로 건넌다(2026-12-25, docs/design/dark_rooms.md).
# 방2 침수 정션은 위에서 아래로 내려가며, 아래쪽에서 물이 차올랐다 빠진다. 물은 여기서 처음 만난다.
static func _sewers() -> Dictionary:
	return {"segments": [_sewers_inflow(), _sewers_junction()]}

# 방1 · 유입 수로. 본편의 둘째 어두운 방이다.
static func _sewers_inflow() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3900.0, 720.0),
		"player_start": Vector2(140.0, 560.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3780.0, 560.0),
		"camera_mode":  "HORIZONTAL",
		# 물은 차오르지 않는다(StageGimmicks._build_water_level). 구운 그림이 젖은 자국과 물길을 이 값으로 지었으므로 지우지 않는다
		"water_level": {"low_y": 700.0, "high_y": 530.0, "rise": 2.0, "hold_high": 3.2, "fall": 1.6, "hold_low": 4.5},
		"platforms": [
			{"pos": Vector2(520, 470),  "w": 180.0},
			{"pos": Vector2(1050, 460), "w": 200.0},
			{"pos": Vector2(1580, 470), "w": 180.0},
			{"pos": Vector2(3675, 480), "w": 110.0},      # 나가는 문(3746~3814) 앞에서 끊는다. 문을 가로지르면 막힌 문으로 보인다
			# 수리 중인 굴. 비계를 딛고 한 번씩 뛰어 작업등 위로 넘어간다
			{"pos": Vector2(2200, 470), "w": 180.0},
			{"pos": Vector2(2420, 380), "w": 180.0},
			{"pos": Vector2(2640, 470), "w": 180.0},
			# 막은 벽 앞의 마지막 비계
			{"pos": Vector2(3200, 470), "w": 180.0},
			{"pos": Vector2(3400, 380), "w": 180.0},
		],
		"enemies": {},
		"night": {
			"acts": [
				{"x": 0.0,    "start": Vector2(140.0, 600.0)},
				{"x": 556.0,  "start": Vector2(560.0, 458.0)},
				{"x": 1430.0, "start": Vector2(1440.0, 600.0)},
				{"x": 2060.0, "start": Vector2(2070.0, 600.0)},      # 수리 중인 굴
				{"x": 2960.0, "start": Vector2(2970.0, 600.0)},      # 막은 벽 앞
			],
			"crew": [2, 3, 3, 3, 3],
			# 앞의 두 빛은 끌 수 없고, 수리하는 사람들이 걸어 둔 작업등 둘은 깰 수 있다. 등은 실행 중에 그리고, 매단 줄은 그림에 있다
			"lamps": [
				{"act": 3, "pos": Vector2(2420.0, 440.0), "reach": 110.0, "foot": 600.0, "bare": true},
				{"act": 4, "pos": Vector2(3240.0, 513.0), "reach": 110.0, "foot": 600.0, "bare": true},
			],
			"shafts": [
				{"x": 1036.0, "half": 50.0, "lean": 0.35, "hole": Vector2(813.0, 78.0), "fall": 0.34, "wide": 59.0, "lift": Vector2(2.2, 1.6), "gain": 0.30},
				{"x": 1833.0, "half": 43.0, "lean": 0.34, "hole": Vector2(1650.0, 78.0), "fall": 0.34, "wide": 51.0, "lift": Vector2(2.6, 2.4), "gain": 0.30},
			],
			"guards": [
				# 첫 만남은 빛을 먼저 구경시킨다. 등을 돌린 경비 다음에, 빛 속을 오가는 순찰이 환하게 드러났다가 어둠에 잠긴다
				{"act": 0, "pos": Vector2(620.0, 600.0), "face": 1, "post": true},
				{"act": 0, "pos": Vector2(970.0, 600.0), "face": -1, "range": 130.0},
				# 둘째 만남은 빛 바로 뒤에 등을 돌린 경비를 두어, 대시로 빛을 뚫고 나가면 곧바로 쏠 수 있게 한다. 빛을 지켜보는 눈은 그 뒤의 하나다.
				# 발판 위의 경비는 공중에서 빛을 가르고 넘어온 요원의 몫이다
				{"act": 1, "pos": Vector2(1110.0, 448.0), "face": 1, "post": true},
				{"act": 1, "pos": Vector2(1168.0, 600.0), "face": 1, "post": true},
				{"act": 1, "pos": Vector2(1385.0, 600.0), "face": -1, "post": true},
				# 셋째 만남은 같은 일을 뒤집는다. 빛 바로 뒤의 경비가 이쪽을 본다. 발판 밑의 경비가 없으면 속사를 익힌 요원은
				# 앞에서 쏘기만 해도 절반은 다치지 않고 지나간다
				{"act": 2, "pos": Vector2(1580.0, 458.0), "face": -1, "range": 50.0},
				{"act": 2, "pos": Vector2(1560.0, 600.0), "face": 1, "post": true},
				{"act": 2, "pos": Vector2(1703.0, 600.0), "face": -1, "range": 45.0},
				{"act": 2, "pos": Vector2(1930.0, 600.0), "face": -1, "post": true},
				# 넷째 만남은 깰 수 있는 등이다. 등을 깨면 소리를 듣고 건너편의 둘이 온다. 비계 위로 넘으면 등 위의 경비를 뒤에서 잡고, 등불 건너의 둘 사이로 내려선다
				{"act": 3, "pos": Vector2(2420.0, 368.0), "face": 1, "post": true},
				{"act": 3, "pos": Vector2(2660.0, 600.0), "face": -1, "post": true},
				{"act": 3, "pos": Vector2(2760.0, 600.0), "face": 1, "post": true},
				# 마지막 만남은 비계 위의 둘이 등을 돌리고 있다. 위로 가면 하나씩 뒤에서 잡고 땅의 경비 뒤로 내려서고, 아래로 가면 등을 깨야 한다
				{"act": 4, "pos": Vector2(3230.0, 458.0), "face": 1, "post": true},
				{"act": 4, "pos": Vector2(3400.0, 368.0), "face": 1, "post": true},
				{"act": 4, "pos": Vector2(3440.0, 600.0), "face": -1, "post": true},
				{"act": 4, "pos": Vector2(3690.0, 600.0), "face": -1, "post": true},
				{"act": 4, "pos": Vector2(3675.0, 468.0), "face": -1, "range": 35.0},
			],
		},
		"rewards": {
			"xp_orbs":    [Vector2(1026, 570.0), Vector2(1820, 570.0), Vector2(2455, 350.0), Vector2(2480, 350.0), Vector2(3440, 350.0)],
			"hp_pickups": [Vector2(2010, 570.0), Vector2(2890, 570.0)],      # 빛을 둘 건넌 다음과 수리 구간을 나선 자리. 만남과 만남 사이에서 채운다
		},
		"spikes": [],
		"no_spike_fallback": true,
	}

# 방2, 침수 정션. 기존 수직 하강 레이아웃 + 하부 침수 사이클(합류부 y2520 아래가 잠긴다).
# 물이 빠졌을 때 하강, 차오르면 합류부(y2440) 위에서 대기, 잠긴 채 강행도 선택(피해 감수).
static func _sewers_junction() -> Dictionary:
	return {
		"world_type":   "VERTICAL_DOWN",
		"world_size":   Vector2(1280.0, 3400.0),
		"player_start": Vector2(640.0, 160.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(640.0, 3250.0),
		"camera_mode":  "VERTICAL",
		"water_level": {"low_y": 3500.0, "high_y": 2520.0, "rise": 2.6, "hold_high": 5.0,
			"fall": 2.2, "hold_low": 9.0, "start_delay": 4.5},
		"route_lines": [
			{"y_down": 200.0, "who": "veil", "text": "출구는 맨 밑이에요. 내려가시면 됩니다.", "dur": 3.4, "topic": "down"},
			# 세 갈래가 끝나고 합류 발판에 내려서는 때다. 물은 가장 높이 차도 이 발판보다 80px 아래에 머문다.
			{"y_down": 1900.0, "who": "veil", "text": "물이 찼다가 빠졌다가 합니다. 차오르면 위로 올라가세요.", "dur": 4.0, "topic": "water"},
		],
		"platforms": [
			# 진입 → 상층 (낙하)
			{"pos": Vector2(560, 292), "w": 200.0},
			{"pos": Vector2(560, 460), "w": 160.0},
			{"pos": Vector2(480, 640), "w": 240.0},  # 분기점
			# 덧댄 콘크리트가 끝나고 나오는 옛 수문 구간. 2026-12-30에 높이를 2400에서 3400으로 늘리며 넣었다(docs/design/room_growth.md).
			# 넓은 발판의 양 끝으로 떨어져 왼쪽이나 오른쪽 턱을 딛고 다음 넓은 발판에 모인다
			{"pos": Vector2(700, 770),  "w": 200.0},
			{"pos": Vector2(640, 900),  "w": 560.0},
			{"pos": Vector2(300, 1030), "w": 200.0},
			{"pos": Vector2(330, 1160), "w": 180.0},
			{"pos": Vector2(980, 1030), "w": 200.0},
			{"pos": Vector2(890, 1130), "w": 180.0},      # 밑면에 포탑과 배전함을 매단다
			{"pos": Vector2(640, 1290), "w": 560.0},
			{"pos": Vector2(640, 1480), "w": 200.0},
			{"pos": Vector2(640, 1670), "w": 160.0},      # 옛 갈림길 위의 쉬는 칸
			# 좌측 · 넓은 통로 (적 + XP)
			{"pos": Vector2(280, 1800),  "w": 220.0},
			{"pos": Vector2(200, 1960),  "w": 220.0},
			{"pos": Vector2(260, 2120), "w": 220.0},
			{"pos": Vector2(200, 2280), "w": 240.0},
			# 우측, 좁은 파이프(폭 80). 내려가는 동안은 발판이 조준선을 가려 주고, 끝에서 저격수의 등 뒤에 내려선다.
			{"pos": Vector2(960, 1800),  "w": 80.0},
			{"pos": Vector2(960, 1960),  "w": 80.0},
			{"pos": Vector2(960, 2120), "w": 80.0},
			{"pos": Vector2(960, 2280), "w": 120.0},  # 끝. 안쪽 끝에 저격수가 서고 바깥쪽은 내려설 자리로 비운다
			# 중앙 낙하 캐치 · 분기 사이(좌 x170~390 / 우 x920~1000)의 빈 중앙으로 떨어져도
			# 맨 밑까지 추락하지 않게(사용자 보고). 한 번에 ~3칸 이상 못 떨어지도록 보강.
			# 세 갈래의 끝(y2280)은 높이가 같다. 가운데에서 쏜 탄이 오른쪽 저격수에게 닿고, 합류 발판에서 다시 올라와 옆 갈래로 건너갈 수 있다.
			{"pos": Vector2(640, 2000), "w": 160.0},
			{"pos": Vector2(640, 2280), "w": 160.0},
			# 합류
			{"pos": Vector2(580, 2440), "w": 240.0},
			{"pos": Vector2(480, 2620), "w": 220.0},
			{"pos": Vector2(580, 2800), "w": 240.0},  # 하층, 쉬는 칸
			# 하층 → 바닥
			{"pos": Vector2(480, 2980), "w": 220.0},
			{"pos": Vector2(520, 3160), "w": 160.0},  # 골 직전. 나가는 문의 초소(570부터) 옆에서 끊는다
		],
		# 묻는 것: 세 갈래 가운데 어디로 내려가 어디에서 물을 기다릴 것인가. 왼쪽 벽의 포탑과 오른쪽 저격수 가운데 먼저 만나는 쪽이 갈래마다 다르다.
		# 왼쪽은 배전함 바로 옆에 내려선다. 가운데는 빠르지만 양쪽의 눈앞에 선다(640,2280). 오른쪽은 저격수를 등 뒤에서 잡고 그가 지키던 보상을
		# 얻지만 배전함에서 멀다. 물이 차면 기다릴 합류 발판(580,2440)은 포탑의 눈앞이고 저격수의 조준선에도 든다. 포탑을 빼앗으면 그 자리가 조용해진다.
		"enemies": {
			"patrol": [
				# 첫 넓은 발판의 양 끝에는 가벼운 차림의 경비가 하나씩 등을 보인다. 경비는 위의 발판에 선 요원을 보면 내려서는 자리로 달려온다.
				# 여느 경비를 세우면 처음 하는 봇이 닿자마자 부딪혀 쓰러졌고, 한 발에 쓰러지는 경비는 달려오는 동안 잡을 수 있다(2026-12-30)
				{"pos": Vector2(420, 870), "face": -1, "post": true, "swarm": true},
				{"pos": Vector2(870, 870), "face": 1, "post": true, "swarm": true},
				# 둘째 넓은 발판. 왼쪽 턱으로 내려서면 둘의 등 뒤이고, 오른쪽 턱으로 내려서면 둘과 마주 보지만 포탑의 바로 밑이다
				{"pos": Vector2(560, 1260), "face": 1, "post": true, "swarm": true},
				{"pos": Vector2(680, 1260), "face": 1, "post": true},
				{"pos": Vector2(230, 1770), "face": -1},
				{"pos": Vector2(285, 2250), "face": -1, "post": true},
			],
			"sniper": [{"pos": Vector2(925, 2250), "face": -1}],
		},
		"devices": ["link"],
		# 왼쪽 계단의 발판 밑에 매단 포탑. 축보다 위는 겨누지 못하고 저격수의 조준선은 발판에 막힌다. 그래서 한 층 위(640,2000)에 선 요원은 아무도 겨누지 않아,
		# 포탑과 배전함과 적을 한눈에 읽고 내려온다. 배전함은 세 갈래가 끝나는 2280 층에서 왼쪽 경비에게 가는 길에 걸려 있어서,
		# 그쪽으로 뛰면 손이 닿는다. 이어받은 포탑은 저격수를 먼저 쏘고, 왼쪽 경비를 맡는다.
		# 줄을 타고 내려오는 적은 위의 발판에 걸리므로 두지 않는다.
		"boxes": [
			# 위의 포탑. 오른쪽 턱의 밑면에 매달려 둘째 넓은 발판을 왼쪽으로 훑는다. 축보다 위는 겨누지 못하므로 첫 넓은 발판과 양쪽 턱에서는 안전하고,
			# 배전함은 포탑의 등 뒤에 있어서 오른쪽 턱에서 바로 밑으로 내려서면 손이 닿는다.
			{"what": "gun", "at": Vector2(832, 1190), "box": Vector2(888, 1210), "roof": 1142.0, "hang": 1142.0, "look": 2.64, "pace": 1.45,
				"feed": [Vector2(1290, 1092), Vector2(1004, 1092), Vector2(986, 1110), Vector2(986, 1130), Vector2(966, 1150), Vector2(902, 1150)],
				"hint": ["cut_gun", "포탑 밑에 배전함이 있습니다. 쏘면 포탑이 멈추고, 손을 대면 제가 쓸 수 있어요.", 3.8]},
			{"what": "gun", "at": Vector2(356, 2180), "box": Vector2(300, 2200), "roof": 2132.0, "hang": 2132.0, "look": 0.5, "pace": 1.45, "first": "sniper",
				"feed": [Vector2(300, 1690), Vector2(402, 1690), Vector2(402, 2120), Vector2(384, 2140), Vector2(314, 2140)],
				"hint": ["cut_gun", "포탑 밑에 배전함이 있습니다. 쏘면 포탑이 멈추고, 손을 대면 제가 쓸 수 있어요.", 3.8]},
		],
		"rewards": {
			# 좌측(경비 통로) XP 2개. 경비를 잡으면 경험치가 더 붙는다.
			"xp_orbs": [
				Vector2(300, 990.0), Vector2(1010, 990.0),
				Vector2(200, 2240.0), Vector2(240, 2240.0),
				# 우측 통로 끝 XP 3개와 HP. 저격수가 지킨다.
				Vector2(960, 2240.0), Vector2(1000, 2240.0), Vector2(1020, 2240.0),
			],
			"hp_pickups": [Vector2(980, 2240.0), Vector2(640, 1630.0), Vector2(640, 2400.0)],
		},
		# 가시 · 사용자 피드백 "누가 가시를 매달아놓냐"로 mid-air 배치 폐지.
		# 모든 가시는 발판 위(base_y = platform.y - 12)에 일부 폭만 차지.
		# 안전 착지 영역과 가시 영역이 좌우로 나뉘어 정밀 점프 요구.
		"spikes": [
			# 분기점 발판(480, 640, w=240) 좌측 절반 · 분기 결정 전 위협.
			{"x": 400.0, "y": 628.0, "w": 60.0},
			# 좌측 끝 발판(200, 2280, w=240) 좌측, patrol 통로 끝 위협. 우측 안전.
			{"x": 140.0, "y": 2268.0, "w": 60.0},
			# 합류부(580, 2440, w=240) 좌측, 양 분기 끝에서 들어올 때의 위협. 가운데 발판에서 총알을 피해 왼쪽으로 물러서면 떨어지는 자리라,
			# 저격수의 탄에 이어 닿아도 체력 세 칸이 한 번에 사라지지 않게 피해를 1로 둔다.
			{"x": 500.0, "y": 2428.0, "w": 60.0},
			# 하층 발판(580, 2800, w=240) 좌측. dmg 2.
			{"x": 500.0, "y": 2788.0, "w": 60.0, "dmg": 2},
			# 골 직전 발판(520, 3160, w=160)의 왼쪽 절반. 마지막 함정이다. dmg 2.
			{"x": 480.0, "y": 3148.0, "w": 80.0, "dmg": 2},
		],
	}

# ─── 5. 냉각 시설 (VERTICAL_UP, 지그재그 파이프 + 비밀 스팟) ──
# 냉각 시설 (HORIZONTAL) · 전면 리뉴얼(2026-06-14). 서사 훅: SILO-7이 서버(=VEIL의 하드웨어)를
# 식히는 냉각 플랜트. 시그니처 해저드 = **증기 분출구(SteamVent)**: 바닥에서 주기적으로 수직 증기가
# 뿜어져 타이밍 보고 지나간다. 드론이 주력(상성=글라이드) → 떠서 증기 넘고 드론 잡는 글라이드 학습 맵.
# 글라이드 게이트는 새 레이아웃이라 *진짜로* 고립(삼단점프=글라이드 T2로만 닿는 알코브).
# 냉각 시설 · 방 체인 3방(2026-08-18 방 체인 전면 확산 1호): 공기 흐름 그대로
# 흡기 → 열교환 → 배기. 시그니처(증기 분출구)는 방마다 밀도·역할이 다르다:
# 방1 = 증기 학습(낮은 밀도) / 방2 = 증기+드론 본 손맛(원 냉각 계승, 글라이드 게이트 유지) /
# 방3 = 증기 최밀 + 배기 밸브 레버 관문(펌프장 ⓐ 재사용). 목표 합산 90~120s.
static func _cooling() -> Dictionary:
	return {"segments": [_cooling_intake(), _cooling_core(), _cooling_exhaust()]}

# 방1, 흡기 회랑. 증기 셋을 배전함 하나가 거느린다. 케이블을 끊으면 증기가 우리 편이 된다는 것을 여기서 배운다.
# 앞의 반은 증기가 일하고, 뒤의 반은 막 1 의 끝에서 맡긴 포탑이 돕는다. 두 장치가 한 싸움에 겹치지 않는다.
static func _cooling_intake() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(2800.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(2680.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"devices": ["link"],
		"boxes": [
			{"what": "steam", "box": Vector2(860, 512), "vents": [520, 1050, 1600],
				"won": ["cut_steam", "김 나오는 구멍을 밟고 뛰세요. 제가 띄워 드릴게요.", 3.0],
				"crowd": [["patrol", Vector2(1540, 600), {"face": -1}, 1.4], ["patrol", Vector2(1680, 600), {"face": -1}, 2.0]]},
		],
		"held": [{"what": "gun", "at": Vector2(2150, 290), "wake": 1640.0}],      # 막 1 의 끝에서 맡긴 포탑
		"platforms": [
			{"pos": Vector2(700, 470),  "w": 180.0},
			{"pos": Vector2(1050, 240), "w": 240.0},      # 둘째 구멍의 바로 위. 두 번 뛰어서는 닿지 않고, 이어받은 김을 타면 닿는다
			{"pos": Vector2(1350, 460), "w": 180.0},
			{"pos": Vector2(1980, 470), "w": 180.0},
		],
		"steam_vents": [
			{"x": 520,  "h": 260.0},
			{"x": 1050, "h": 300.0},
			{"x": 1600, "h": 260.0},
		],
		# 묻는 것: 경비 셋이 버티는 구멍을 뚫고 지나갈 것인가, 그 구멍을 빼앗을 것인가.
		"enemies": {
			"patrol": [
				{"pos": Vector2(1000, 600), "face": -1, "post": true},
				{"pos": Vector2(1110, 600), "face": -1, "post": true},
				{"pos": Vector2(1390, 438), "face": -1, "post": true},
				{"pos": Vector2(1980, 448), "face": -1},
				{"pos": Vector2(2470, 600), "face": -1},
			],
			"shield": [
				{"pos": Vector2(1190, 600), "face": -1},
				{"pos": Vector2(2290, 600), "face": -1},
			],
		},
		"rewards": {
			"xp_orbs":    [Vector2(990, 200.0), Vector2(1425, 430.0), Vector2(2050, 440.0)],
			"hp_pickups": [Vector2(1110, 200.0)],
		},
		"spikes": [],
		"no_spike_fallback": true,   # 증기 리듬이 시그니처 · 가시 소음 금지
	}

# 방2, 열교환 홀. 배전함 둘이 증기 아홉을 나누어 거느린다. 이어받은 김을 타면 교환기 위의 점검 통로로 올라, 아래층의 싸움을 건너뛰고 구슬과 회복 조각을 얻는다.
# 위층은 모두 윗면이 168이다. 가장 높은 아래층 발판(레버가 있는 368)에서도 200이라 두 번 뛰어서는 닿지 않는다.
static func _cooling_core() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(4600.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(4480.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"devices": ["link"],
		"boxes": [
			{"what": "steam", "box": Vector2(780, 512), "vents": [380, 900, 1380, 1760],
				"crowd": [["patrol", Vector2(1365, 600), {"face": -1}, 1.6], ["patrol", Vector2(1450, 600), {"face": -1}, 2.2]]},
			{"what": "steam", "box": Vector2(2480, 512), "vents": [2360, 2820, 3250, 3700, 4100],
				"crowd": [["patrol", Vector2(3290, 600), {"face": -1}, 1.4]]},
		],
		"platforms": [
			# 파이프 발판 · 증기 분출구를 넘거나 드론을 피하는 위치.
			{"pos": Vector2(620, 460),  "w": 180.0},
			{"pos": Vector2(1180, 440), "w": 200.0},
			{"pos": Vector2(1560, 380), "w": 160.0},
			{"pos": Vector2(1900, 460), "w": 180.0},
			{"pos": Vector2(2120, 420), "w": 160.0},  # 알코브의 아래
			{"pos": Vector2(2120, 180), "w": 120.0},  # 알코브(XP 3). 삼단점프로 바로 오르거나, 김을 타고 위층으로 온다
			{"pos": Vector2(2600, 440), "w": 180.0},
			{"pos": Vector2(2980, 470), "w": 200.0},
			# 후반 연장(2026-08-18 방 체인 증량) · 열교환 2열째.
			{"pos": Vector2(3400, 460), "w": 180.0},
			{"pos": Vector2(3850, 440), "w": 180.0},
			{"pos": Vector2(4250, 460), "w": 180.0},  # 골 직전
			# 교환기 위의 점검 통로 셋. 구멍 900, 1760, 2360 의 위에서 시작한다.
			{"pos": Vector2(1090, 180), "w": 460.0},
			{"pos": Vector2(1865, 180), "w": 290.0},
			{"pos": Vector2(2535, 180), "w": 390.0},
		],
		"steam_vents": [
			{"x": 380,  "h": 300.0},
			{"x": 900,  "h": 320.0},
			{"x": 1380, "h": 320.0},
			{"x": 1760, "h": 320.0},
			{"x": 2360, "h": 320.0},
			{"x": 2820, "h": 260.0},
			{"x": 3250, "h": 300.0},
			{"x": 3700, "h": 260.0},
			{"x": 4100, "h": 300.0},
		],
		# 묻는 것: 발밑과 머리 위 가운데 어디를 먼저 볼 것인가. 발밑은 증기, 머리 위는 드론이 맡는다. 증기를 빼앗으면 드론도 김에 걸린다.
		# 유탄병은 비밀 레버가 있는 높은 파이프(1560,380)를 사정거리에 두고, 가만히 서서 드론만 쏘지 못하게 한다.
		# 레버 발판 자체는 비워 둔다(사용자 2026-06-19, 레버는 안전한 자리에).
		"enemies": {
			"patrol": [
				{"pos": Vector2(860, 600), "face": 1, "post": true},      # 등을 보이고 있다. 배전함부터 쏠 틈이 난다
				{"pos": Vector2(960, 600), "face": 1, "post": true},
				{"pos": Vector2(2750, 600), "face": -1, "post": true},
				{"pos": Vector2(2860, 600), "face": -1, "post": true},
				{"pos": Vector2(2570, 418), "face": -1, "post": true},     # 케이블이 끊기는 느린 순간에 발판을 뚫고 내려서면 몸이 발판에 낀 채로 보인다
				{"pos": Vector2(4220, 438), "face": -1},
			],
			"drone":  [Vector2(1180, 320), Vector2(3850, 250)],
			"grenadier": [{"pos": Vector2(1900, 438), "face": -1, "post": true}],
			"shield": [{"pos": Vector2(2900, 600), "face": -1}, {"pos": Vector2(3800, 600), "face": -1}],
		},
		# 비틀기: 다 지났다고 믿은 출구 쪽에서 폭탄병이 뛰어온다. 방패병(3560)을 그냥 넘어왔다면 앞뒤로 끼인다.
		"ambushes": [{"x": 3900.0, "enemies": {"bomber": [Vector2(4360, 600)]}}],
		"rewards": {
			"xp_orbs":    [Vector2(1250, 140.0), Vector2(1950, 430.0), Vector2(2640, 140.0), Vector2(3850, 410.0)],
			# 알코브(2120,180), 흡인 반경 축소(직접 도달 필요). XP 3.
			"gate_orbs":  [Vector2(2095, 148.0), Vector2(2120, 148.0), Vector2(2145, 148.0)],
			"hp_pickups": [Vector2(1900, 140.0), Vector2(2655, 410.0)],   # 위층 통로의 가운데, 발판 위 경비의 등 뒤
		},
		"spikes": [],
		"no_spike_fallback": true,   # 증기와 짜 놓은 조우 사이에 자동 가시가 끼지 않게
	}

# 방3, 배기 스택. 배기 밸브 레버(상단 배관)를 당겨야 격벽이 열린다(mid_gate lever, 펌프장과 같은 것). 배전함 하나가 방의 증기를 모두 거느린다.
# 배전함은 빛이 떨어지는 스택의 가운데에, 레버는 1080px 떨어진 밸브실에 있어 한 화면에 함께 오래 보이지 않는다. 앞에서 이어받아 두면 문 앞의 싸움을 증기가 돕는다.
static func _cooling_exhaust() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3200.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3080.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"devices": ["link"],
		# 기둥에 달려 있고, 땅에서 뛰면 손이 닿는다.
		"boxes": [
			{"what": "steam", "box": Vector2(1480, 500), "vents": [420, 820, 1300, 1660, 2060, 2700, 2960]},
		],
		# 레버 y = 발판 top(440) - 22(레버 받침 바닥 오프셋) · 공중 부양 금지(사용자 2026-08-18).
		"mid_gate": {"x": 2840.0, "mode": "lever", "lever": Vector2(2560.0, 418.0), "own_hint": true},
		"platforms": [
			{"pos": Vector2(620, 460),  "w": 180.0},
			{"pos": Vector2(1150, 440), "w": 180.0},
			{"pos": Vector2(1800, 460), "w": 160.0},
			{"pos": Vector2(2360, 450), "w": 150.0},
			# 배기 밸브 레버 자리 · 지면에서 더블점프 직행 가능 높이(Δ160 · 190 한계 안).
			# y 380(Δ220)이었을 땐 밑에서 수직 점프로 물리적으로 못 올라 관문 소프트락(봇 실측 3빌드 전부).
			{"pos": Vector2(2560, 440), "w": 140.0},
		],
		"steam_vents": [
			{"x": 420,  "h": 280.0},
			{"x": 820,  "h": 320.0},
			{"x": 1300, "h": 280.0},
			{"x": 1660, "h": 300.0},
			{"x": 2060, "h": 260.0},
			{"x": 2700, "h": 300.0},
			{"x": 2960, "h": 260.0},
		],
		# 묻는 것: 레버를 당기기 전에 뒤를 비웠는가. 레버로 오르는 순간 뒤에서 폭탄병이 달려온다. 증기를 빼앗아 두었으면 폭탄병은 구멍(2060)을 넘다가 김에 걸린다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(900, 600), "face": 1},
				{"pos": Vector2(1360, 600), "face": -1, "post": true},
				{"pos": Vector2(1600, 600), "face": -1, "post": true},
				{"pos": Vector2(2640, 600), "face": -1},
				{"pos": Vector2(2770, 600), "face": -1},
			],
			"shield": [{"pos": Vector2(1725, 600), "face": -1}, {"pos": Vector2(3000, 600), "face": -1}],
			# 드론은 레버(2560) 상공 초기 점유 금지 · 호버 고도가 레버 발판과 겹쳐 당기기
			# 소프트락 위험(봇 실측 · 유도 없는 실플레이어도 동형).
			"drone":  [Vector2(1860, 240)],
			"grenadier": [{"pos": Vector2(1800, 438), "face": -1, "post": true}],
			"jammer": [{"pos": Vector2(1790, 600), "reach": 400.0}],      # 방패병의 등 뒤. 높이 달린 배전함까지 막는다
		},
		"ambushes": [{"x": 2480.0, "enemies": {"bomber": [Vector2(1980, 600)]}}],
		"rewards": {
			"xp_orbs":    [Vector2(1150, 410.0), Vector2(1300, 210.0), Vector2(2560, 350.0)],      # 가운데 것은 하늘빛 김을 타야 닿는다
			"hp_pickups": [Vector2(1855, 430.0)],   # 유탄병의 자리
		},
		"spikes": [],
		"no_spike_fallback": true,
		"route_lines": [
			{"x": 1350.0, "about": "lever", "who": "veil", "text": "문을 여는 레버가 위쪽 배관 옆에 있습니다.", "dur": 3.5, "hint": 5.0},
		],
	}

# ─── 18. 배수 펌프장 (HORIZONTAL, 막1) · 저격 노출 + 좁은 통로 ──
static func _pump_station() -> Dictionary:
	# 페이싱 확장 파일럿(2026-08-16, pacing_expansion §1·§3): 3000→6200 + 중간 관문 ⓐ(동력 레버).
	# 관문 텍스처 = 수직 동선: 격벽 옆 상단 파이프(2840→3060 등반)에 레버 · 펌프장의 배관 수직성.
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(6200.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(6060.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		# 레버 y = 발판 top(330) - 22 · 공중 부양 금지(냉각 레버와 동형 수정 2026-08-18).
		"mid_gate": {"x": 3210.0, "mode": "lever", "lever": Vector2(3060.0, 308.0)},
		# 정체성 실물화(2026-08-22 사용자 "'파이프 위에서 내려다본다'가 전혀 공감 안 됨"):
		# 종전 저격 고도 Δ~140으론 "내려다봄"이 성립하지 않았다. → 상부 파이프 거치대(y340 ·
		# Δ260)로 격상 + 배경에 대구경 파이프 실물(_ambience_pump_pipes). 거치대는 성기게 ·
		# 연속 데크면 저격 자신의 발판이 하향 사선을 막는다(기하 검토). 답 2개: 바로 밑·스텝
		# 뒤 = 사각(엄폐), 또는 스텝(y470)→거치대(Δ130)로 올라가 정면에서 끊기.
		"platforms": [
			# 워밍업 스텝.
			{"pos": Vector2(540, 470),  "w": 150.0},
			# 존1 · 파이프 거치대 2(저격) + 등반 스텝.
			{"pos": Vector2(1150, 470), "w": 140.0},
			{"pos": Vector2(1500, 340), "w": 120.0},
			{"pos": Vector2(1900, 470), "w": 150.0},
			{"pos": Vector2(2300, 340), "w": 120.0},
			# 관문 동선 · 상단 파이프 계단(지면→430→330, 레버 자리). Δ190(더블)·Δ100(단일).
			{"pos": Vector2(2840, 430), "w": 170.0},
			{"pos": Vector2(3060, 330), "w": 150.0},
			# 존2 · 격벽 너머 파이프 거치대 2 + 등반 스텝.
			{"pos": Vector2(3800, 470), "w": 140.0},
			{"pos": Vector2(4150, 340), "w": 120.0},
			{"pos": Vector2(4550, 470), "w": 150.0},
			{"pos": Vector2(4950, 340), "w": 120.0},
			# 골 직전 스텝.
			{"pos": Vector2(5560, 470), "w": 150.0},
		],
		# 방류 사이클(2026-08-22 사용자 "펌프장 컨셉을 모르겠다" 3회째) · "물을 퍼내는 시설"의
		# 기믹 실물(DischargeJet). 지상이 주기적으로 위험해져 상부 거치대가 회피처가 된다 =
		# 저격 고도와 수직 동선에 기믹 이유가 생김. 시설 유닛은 방수 설계라 무피해(환경 내성 캐논).
		"discharge_jets": [
			# 쓸고 가는 길이는 400 이다. 걸어서 1.7초이고 물이 멎어 있는 사이가 3.5초라, 처음 하는 사람도 멎은 것을 보고 들어서면 지나간다.
			# 방패병과 저격수와 포탑이 함께 있는 4000 둘레에는 두지 않는다. 거기에 물까지 오면 물러설 땅이 없었다(2026-12-30)
			{"x": 880.0,  "dir": 1,  "len": 400.0, "phase": 0.0},
			{"x": 2620.0, "dir": -1, "len": 400.0, "phase": 0.5},
			{"x": 5180.0, "dir": -1, "len": 320.0, "phase": 0.65},
		],
		"route_lines": [
			# (호칭 통일 "배관 입구"→"방류구" · 진입 코멘트·브리핑과 한 이름 · 무맥락 검수 1차)
			{"x": 560.0, "about": "jet", "who": "veil", "text": "배수관이 덜컹거리면 곧 물이 쏟아집니다. 위로 올라가세요.", "dur": 4.4, "topic": "jet"},
		],
		# 묻는 것: 저격수의 눈앞에 잠깐 서서 케이블을 끊을 것인가, 그 밑으로 달려 지나갈 것인가. 저격수 바로 밑은 사각이지만 방류가 그 바닥을 쓸고 가고 포탑이 본다.
		# 문을 사이에 둔 두 구역에 저격수와 포탑이 한 쌍씩 있다. 레버로 가는 길목의 하나(2560 바닥)는 요원의 총으로 상대하고, 3300~3800은 비운다.
		# 레버로 오르는 첫 발판(2840)에는 아무도 세우지 않는다. 처음 하는 사람은 그 발판에 뛰어오르자마자 서 있던 경비와 부딪쳤다(2026-12-31, 여덟 판 가운데 일곱 판).
		# 관문 뒤에서는 저격수의 사각으로 들어가는 길을 방패병 하나가 막고, 그의 등은 포탑 앞에 있다. 4550 발판은 방패를 넘을 때 디디라고 비워 둔다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(800, 600), "face": 1},
				{"pos": Vector2(1900, 448), "face": -1, "post": true},
				{"pos": Vector2(2560, 600), "face": -1, "post": true},     # 물이 쓸고 가는 자리(2190~2590)에 들어서기 전에 밖에서 쏠 수 있다
				Vector2(5350, 600),
				{"pos": Vector2(5560, 448), "face": -1, "post": true},
			],
			# 2300 거치대는 비운다. 거기 저격수가 있으면 레버로 오르는 발판(2840)에서 등 뒤로 맞는다. 방류를 피해 올라설 자리로 둔다.
			"sniper": [Vector2(1500, 312), Vector2(4150, 312), Vector2(4950, 312)],
			"shield": [{"pos": Vector2(4290, 600), "face": -1, "post": true, "range": 60.0}],     # 제자리를 지킨다. 다가오면 저격수와 포탑 앞에서 방패에 밀린다
		},
		"devices": ["link"],
		# 두 포탑 모두 저격수의 거치대 뒤에서 천장에 매달려 있다. 물을 피해 올라서는 발판(1150, 3800)에서는 그 거치대가 포탑의 눈을 가려 저격수만 상대하고,
		# 배전함은 거기에 선 요원의 총구와 같은 높이이다. 끊지 않고 바닥으로 달리면 저격수의 사각에 들어설 때 포탑이 겨눈다.
		# 첫 포탑은 저격수와 1900 발판의 하나를 잇달아 쏜다. 둘째 포탑은 저격수, 방패병의 등, 4950 의 저격수를 쏜다.
		# 둘째 배전함은 저격수의 거치대 밑에 따로 달려 있어서, 케이블을 눈으로 따라가야 어느 포탑의 것인지 안다.
		"boxes": [
			{"what": "gun", "at": Vector2(1600, 312), "box": Vector2(1600, 460), "roof": 84.0, "look": PI - 0.6, "pace": 1.4, "first": "sniper",
				"feed": [Vector2(3186, 93), Vector2(1626, 93), Vector2(1608, 109)],
				"hint": ["cut_gun", "포탑 밑에 배전함이 있습니다. 쏘면 포탑이 멈추고, 손을 대면 제가 쓸 수 있어요.", 3.8]},
			{"what": "gun", "at": Vector2(4370, 312), "box": Vector2(4150, 460), "roof": -150.0, "hang": 352.0, "look": PI - 0.5, "pace": 1.4, "first": "sniper",
				"feed": [Vector2(5236, -70), Vector2(4396, -70), Vector2(4382, -54), Vector2(4382, 344), Vector2(4346, 376), Vector2(4270, 388), Vector2(4196, 376), Vector2(4160, 360)]},
		],
		# 떼는 물도 저격수도 포탑도 없는 자리에서만 내려온다. 처음에는 여섯 번 내려왔는데, 물줄기와 저격수와 포탑이 있는 자리에 겹쳐서
		# 보통 사람도 하트 셋으로 지나갈 수 없었다(2026-12-30, 봇 셋이 예순네 번 들어가 예순네 번 쓰러졌다). 관문 뒤의 빈 바닥에서 한 번 쓸어 담는다.
		"rush": [
			{"x": 560.0, "men": [950.0, 1000.0]},
			{"x": 3270.0, "men": [3490.0, 3540.0, 3590.0]},
			{"x": 5440.0, "men": [5760.0, 5830.0]},
		],
		"rewards": {
			# 거치대 위 경험치는 올라가서 끊은 사람의 몫이다. 첫 저격수의 거치대에도 두어, 처음 만나는 답에 보상이 있게 한다.
			"xp_orbs":    [Vector2(1500, 282.0), Vector2(3060, 300.0), Vector2(4950, 282.0),
				Vector2(5300, 560.0)],
			"hp_pickups": [Vector2(1150, 438.0), Vector2(1900, 440.0), Vector2(2080, 566.0), Vector2(3400, 566.0), Vector2(4550, 438.0), Vector2(5560, 440.0)],   # 싸움마다 그 다음의 쉬는 자리에 하나씩
		},
		"spikes": [],
	}

# ─── 23. 냉각 배관 구역 (HORIZONTAL, 막2) · 증기 타이밍 + 드론(cooling 자매, 게이트 없음) ──
# 시그니처 = 증기 분출구(SteamVent) 타이밍 통과 + 머리 위 드론. cooling과 같은 해저드 계열이나
# 글라이드 게이트 없는 순수 통과형(드론 처리·증기 회피 학습).
# 방 체인 3방(2026-08-21 배치 4 · room_chain_expansion §3 "낙수 3방" · 사용자 "왜 이렇게
# 작고 짧아" 대응): 인입 매니폴드(학습) → 응축기 홀(원형 계승 · 본 손맛) → 집수조(절정 ·
# 배수 밸브 lever 관문). 압력 문법(hp_survival_economy §5b) 내장 · 방마다 사선 교차 1+.
static func _condenser() -> Dictionary:
	return {"segments": [_condenser_inlet(), _condenser_hall(), _condenser_basin()]}

# 방1 · 인입 매니폴드. 낙수 3기(간격 넉넉) 학습 · 리듬 읽기를 가볍게.
static func _condenser_inlet() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(2600.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(2480.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"devices": ["link"],
		"held": [{"what": "gun", "at": Vector2(1900, 290), "wake": 1440.0}],      # 막 1 의 끝에서 맡긴 포탑. 앞쪽 반은 물의 몫이고 포탑은 뒤쪽 반을 맡는다
		"boxes": [
			{"what": "drip", "box": Vector2(1040, 512), "drips": [900, 1500, 2050],
				"won": ["cut_drip", "경비가 배관 밑으로 지나가면 뜨거운 물을 틀게요.", 2.6],
				"crowd": [["patrol", Vector2(1420, 600), {"face": -1}, 1.6], ["patrol", Vector2(1600, 600), {"face": -1}, 2.6],
					["patrol", Vector2(2160, 600), {"face": -1}, 5.5], ["patrol", Vector2(2350, 600), {"face": -1}, 6.5]]},
		],
		"no_spike_fallback": true,
		"platforms": [
			{"pos": Vector2(620, 470),  "w": 180.0},
			{"pos": Vector2(1180, 450), "w": 160.0},
			{"pos": Vector2(1750, 470), "w": 180.0},
			{"pos": Vector2(2250, 460), "w": 180.0},
		],
		"drips": [
			{"x": 900.0,  "interval": 3.2, "phase": 0.0},
			{"x": 1500.0, "interval": 3.4, "phase": 0.5},
			{"x": 2050.0, "interval": 3.0, "phase": 0.25},
		],
		"route_lines": [
		],
		# 묻는 것: 관 밑으로 누구를 끌어들일 것인가. 배전함을 뜯으면 관마다 VEIL 의 물이 기다리므로, 요원을 보고 다가오는 적은 저절로 관 밑을 지난다.
		# 뜯지 않으면 낙수를 피할 자리와 유탄이 닿지 않는 자리(유탄병의 발밑)를 골라 가며 뒤쪽의 셋과 싸운다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(920, 600), "face": 1},
				{"pos": Vector2(1180, 428), "face": -1},
				{"pos": Vector2(1465, 600), "face": -1, "post": true},
				{"pos": Vector2(1545, 600), "face": -1, "post": true},
				{"pos": Vector2(2280, 600), "face": -1},
			],
			"grenadier": [{"pos": Vector2(1750, 448), "face": -1, "post": true}],
			"shield": [{"pos": Vector2(2110, 600), "face": -1}],
		},
		"rewards": {
			"xp_orbs":    [Vector2(1225, 420.0)],   # 발판 위 경비의 등 뒤
			"hp_pickups": [],
		},
		"spikes": [],
	}

# 방2, 응축기 홀. 배전함 둘이 관 여섯을 셋씩 거느린다. 앞의 것은 땅에서, 뒤의 것은 매달린 발판(2040,460)에 올라서면 총구와 나란하다.
static func _condenser_hall() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3400.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3280.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"devices": ["link"],
		"boxes": [
			{"what": "drip", "box": Vector2(990, 512), "drips": [420, 880, 1340],
				"crowd": [["patrol", Vector2(1780, 600), {"face": -1}, 2.0]]},
			{"what": "drip", "box": Vector2(2200, 454), "drips": [1820, 2300, 2760],
				"crowd": [["patrol", Vector2(2420, 600), {"face": -1}, 2.0], ["patrol", Vector2(2720, 600), {"face": -1}, 4.5], ["patrol", Vector2(3090, 600), {"face": -1}, 6.5]]},
		],
		"no_spike_fallback": true,
		"platforms": [
			# 상부 코일 포켓 + 저단차(수칙 3·4) · 낙수점(420~2760)과 간섭 없는 x 유지.
			{"pos": Vector2(600, 460),  "w": 190.0},
			{"pos": Vector2(1100, 432), "w": 160.0},
			{"pos": Vector2(1560, 340), "w": 140.0},   # 응축 코일 상부(리스크-리워드 포켓)
			{"pos": Vector2(2040, 460), "w": 200.0},
			{"pos": Vector2(2520, 440), "w": 160.0},
			{"pos": Vector2(2660, 530), "w": 100.0},   # 저단차 스텝
			{"pos": Vector2(2980, 470), "w": 200.0},
		],
		# 시그니처 · 응축수 낙수(§8 확산 8호, 2026-08-17): 기존 바닥 증기 6기를 낙수로 교체 ·
		# 증기를 그대로 두면 냉각 시설의 복제(§8 대장 검수에서 발견). 냉각 = 아래에서 솟는
		# 증기 / 응축기 = 위에서 떨어지는 응축수(축 반전). 낙수점은 발판 사이 지면(간섭 없음).
		"drips": [
			{"x": 420.0,  "interval": 2.6, "phase": 0.0},
			{"x": 880.0,  "interval": 3.0, "phase": 0.4},
			{"x": 1340.0, "interval": 2.4, "phase": 0.7},
			{"x": 1820.0, "interval": 2.8, "phase": 0.2},
			{"x": 2300.0, "interval": 2.6, "phase": 0.55},
			{"x": 2760.0, "interval": 3.0, "phase": 0.85},
		],
		# 묻는 것: 윗길로 갈 것인가. 코일 위(1560,340)는 드론과 가깝고 꼭대기를 경비가 지킨다. 아랫길에서는 배전함을 뜯을 때까지 물이 양쪽에서 떨어지고, 뜯은 다음에는 드론까지 그 물에 맞는다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(840, 600), "face": 1},
				{"pos": Vector2(1290, 600), "face": -1, "post": true},
				{"pos": Vector2(1385, 600), "face": -1, "post": true},
				{"pos": Vector2(1560, 318), "face": -1, "post": true},
				{"pos": Vector2(1870, 600), "face": -1, "post": true},
				{"pos": Vector2(2370, 600), "face": -1, "post": true},
				{"pos": Vector2(3000, 600), "face": -1},
			],
			"shield": [{"pos": Vector2(2280, 600), "face": -1}],
			"drone":  [Vector2(1130, 250), Vector2(2040, 240), Vector2(2800, 250)],
			"grenadier": [{"pos": Vector2(2520, 418), "face": -1, "post": true}],
		},
		"rewards": {
			"gate_orbs":  [Vector2(2000, 184.0), Vector2(2040, 184.0)],   # 삼단 점프로만 닿는 높이(StageRewards.GATE_UP)
			"xp_orbs":    [Vector2(1100, 400.0), Vector2(1605, 310.0)],
			"hp_pickups": [Vector2(3040, 440.0)],
		},
		"spikes": [],
	}

# 방3, 집수조(절정). 배전함 하나가 방의 관을 모두 거느린다. 파이프 위의 저격수가 겨누면 VEIL 이 그 사이에 물을 쏟아 김으로 가리고,
# 레버가 여는 문 앞에서는 관 밑으로 들어온 적이 물을 맞는다. 배전함과 레버는 1370px 떨어져 있다.
static func _condenser_basin() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3000.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(2880.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"no_spike_fallback": true,
		"devices": ["link"],
		"boxes": [
			{"what": "drip", "box": Vector2(1010, 512), "drips": [480, 900, 1320, 1740, 2120, 2560],
				"crowd": [["patrol", Vector2(1430, 600), {"face": -1}, 2.0], ["patrol", Vector2(1560, 600), {"face": -1}, 3.2]]},
		],
		# 레버 y = 발판 top(440) - 22 · Δ160(더블점프 직행) · 상공 드론 초기 배치 금지 규칙 준수.
		"mid_gate": {"x": 2700.0, "mode": "lever", "lever": Vector2(2380.0, 418.0), "own_hint": true},
		"platforms": [
			{"pos": Vector2(600, 460),  "w": 180.0},
			{"pos": Vector2(1150, 440), "w": 160.0},
			{"pos": Vector2(1700, 460), "w": 180.0},
			{"pos": Vector2(2380, 440), "w": 150.0},   # 배수 밸브 레버 발판
		],
		# 낙수 절정 · 간격을 좁혀 리듬이 겹친다(학습 3.2s → 절정 2.0~2.4s).
		"drips": [
			{"x": 480.0,  "interval": 2.0, "phase": 0.0},
			{"x": 900.0,  "interval": 2.2, "phase": 0.5},
			{"x": 1320.0, "interval": 2.0, "phase": 0.25},
			{"x": 1740.0, "interval": 2.2, "phase": 0.75},
			{"x": 2120.0, "interval": 2.0, "phase": 0.5},
			{"x": 2560.0, "interval": 2.4, "phase": 0.0},
		],
		"route_lines": [
			{"x": 1900.0, "about": "lever", "who": "veil", "text": "문은 앞에 있는 레버로 열어요.", "dur": 3.6, "hint": 5.0},
		],
		# 묻는 것: 저격수의 사선으로 언제 나설 것인가. 이어받은 다음에는 겨누는 선이 뜰 때마다 김이 일고, 그사이에 발판 밑까지 달릴 수 있다.
		# 압력 절정은 레버 접근(1900~2380)이다. 앞에는 방패병과 문을 지키는 둘이 있고, 뒤에서는 둘이 쫓아와 관(2120) 밑을 지난다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(870, 600), "face": 1},
				{"pos": Vector2(1290, 600), "face": -1, "post": true},
				{"pos": Vector2(1365, 600), "face": -1, "post": true},
				{"pos": Vector2(2200, 600), "face": -1},
				{"pos": Vector2(2600, 600), "face": -1},
				{"pos": Vector2(2810, 600), "face": -1},
			],
			"sniper": [Vector2(1640, 428)],
			"drone":  [Vector2(1150, 240), Vector2(2000, 250)],
			"shield": [{"pos": Vector2(2060, 600), "face": -1}],
			"jammer": [{"pos": Vector2(1430, 600), "reach": 440.0}],      # 낙수 밑을 지키는 둘의 뒤. 저격수의 조준선 안에 있다
		},
		"ambushes": [{"x": 2300.0, "enemies": {"patrol": [Vector2(1960, 600), Vector2(1880, 600)]}}],
		"rewards": {
			"xp_orbs":    [Vector2(1150, 410.0)],
			"hp_pickups": [Vector2(1530, 570.0)],   # 저격수의 사선 안, 낙수 둘(1320, 1740) 사이의 바닥
		},
		"spikes": [],
	}
