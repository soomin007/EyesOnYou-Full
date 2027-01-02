class_name MapsHazard
extends RefCounted

# 위험 시설 계열 맵의 배치 자료. 실험 구역, 중앙 배선실(최종 보스), 함정 통로, 무너지는 터널, 반응로 제어실, 감시 복도, 저지선.
# 게임은 이 파일을 직접 부르지 않고 MapData.get_layout 으로 읽는다. 사전의 키 뜻과 맵을 새로 넣는 순서는
# scripts/MapData.gd 머리말에 있다.

# ─── 16. 실험 구역 (HORIZONTAL, 막2) · 봉인 실험 베이. 혼합 적 + 하향 포탑 함정 ──
# 자폭병(상성=fire_boost)·방패병 혼합 + 관측 발판 밑면 하향 포탑(subway 포탑 패턴). 화력·기동 복합.
static func _testing_grounds() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(5500.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(5380.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"devices": ["link", "weight"],
		# 시험용 누름틀이 천장에 줄지어 매달려 있다. 앞의 배전함이 다섯을, 6번 시험실 앞의 배전함이 셋을 거느린다
		"boxes": [
			{"what": "weight", "box": Vector2(1325, 512), "weights": [Vector2(795, 438), Vector2(1170, 330), Vector2(1660, 330), Vector2(2130, 438), Vector2(2685, 330)],
				"won": ["cut_weight", "프레스 내려놨습니다. 위에 서시면 올려 드릴게요.", 3.0]},
			# 5번의 끝에 선 방해 장치가 이 배전함까지 막는다. 그것을 지나쳐 왔으면 손을 대도 아무 일이 없다.
			# 이어받는 순간 추 밑에 선 셋이 깔리고, 그다음 떼는 둘째 추의 건너편에 내려와 요원에게 걸어오다가 차례로 깔린다.
			{"what": "weight", "box": Vector2(3840, 512), "weights": [Vector2(4030, 438), Vector2(4300, 330), Vector2(4570, 330)],
				"crowd": [["patrol", Vector2(4440, 600), {"face": -1}, 1.8], ["patrol", Vector2(4690, 600), {"face": -1}, 3.8]]},
		],
		"held": [{"what": "gun", "at": Vector2(2240, 290), "wake": 1680.0}],      # 막 1 의 끝에서 맡긴 포탑
		"platforms": [
			# 실험 베이 칸막이/관측 발판.
			{"pos": Vector2(560, 470),  "w": 200.0},
			{"pos": Vector2(1020, 450), "w": 180.0},
			{"pos": Vector2(1480, 470), "w": 200.0},
			{"pos": Vector2(1980, 450), "w": 180.0},
			{"pos": Vector2(2460, 470), "w": 200.0},
			{"pos": Vector2(2900, 520), "w": 120.0},      # 5번 앞의 두 단. 위로 오르면 방패병과 방해 장치의 뒤로 내려설 수 있다
			{"pos": Vector2(3110, 440), "w": 200.0},
			{"pos": Vector2(4960, 470), "w": 180.0},      # 문이 뜯긴 7번의 앞
		],
		# 묻는 것: 신호가 막힌 장치를 어떻게 살릴 것인가. 방해 장치를 처음 배우는 방이다(CutRoom 의 재머 절).
		# 배전함(1325)은 멀리서도 쏠 수 있지만 VEIL 이 들어가지 못한다. 막고 있는 기계는 경비의 등 뒤에 있다.
		# 부수는 순간 추가 모두 살아나, 곁에 서 있던 폭탄병이 셋째 추에 깔린다.
		"enemies": {
			"patrol": [
				# 조준병은 적은 차례로 정해진다(StageWaves._ace_next). 이 차례면 추 밑에 선 4060 과 4300 이 조준병이다. 바꾸면 다른 자리의 경비가 조준병이 된다
				{"pos": Vector2(900, 600), "face": 1},                       # 등을 보이고 섰다
				{"pos": Vector2(4060, 600), "face": -1, "post": true},       # 추 밑에 선 둘. 배전함에 손을 대는 순간 깔린다
				{"pos": Vector2(1430, 600), "face": -1, "post": true},       # 첫 방해 장치의 앞
				{"pos": Vector2(2330, 600), "face": -1, "post": true},       # 맡긴 포탑이 유탄병과 함께 노린다. 제자리 경비라야 옆 발판의 가장자리로 올라가 길을 막지 않는다
				{"pos": Vector2(4300, 600), "face": -1, "post": true},
				{"pos": Vector2(5120, 600), "face": -1},
			],
			# 자폭병 · 붙기 전에 화력으로(상성=fire_boost).
			"bomber": [{"pos": Vector2(1718, 600), "face": 1, "post": true}, {"pos": Vector2(4570, 600), "face": 1, "post": true}],
			# 방패병은 정면을 막는다(상성=폭발물). 첫 방해 장치에서 부수는 법을 배우고, 둘째에서 방패병을 넘는다.
			# 등 뒤의 기계를 지키느라 멀리 쫓아오지 않는다. 둘 사이에는 160px 를 비운다. 한 번 뛰면 185px 를 가므로, 좁으면 넘어간 요원이 끼어 부딪힌다.
			"shield": [
				{"pos": Vector2(3300, 600), "face": 1, "post": true, "range": 40.0},      # 기계를 보고 섰다. 돌아서기 전에 등을 먼저 쏠 수 있다
			],
			"jammer": [Vector2(1606, 600), {"pos": Vector2(3500, 600), "reach": 430.0}],
			"grenadier": [
				{"pos": Vector2(2500, 448), "face": -1, "post": true},   # 떼와 싸우느라 멈춰 선 자리로 던진다
				{"pos": Vector2(5000, 448), "face": -1, "post": true},
			],
		},
		"rewards": {
			"gate_orbs":  [Vector2(2480, 194.0), Vector2(2520, 194.0)],   # 삼단 점프로만 닿는 높이(StageRewards.GATE_UP)
			"xp_orbs":    [Vector2(1020, 420.0), Vector2(1240, 180.0), Vector2(2035, 420.0), Vector2(2755, 180.0), Vector2(3150, 408.0), Vector2(4370, 180.0), Vector2(4640, 180.0)],   # 높이 뜬 넷은 추를 타고 올라가 뛰면 쉽게 닿는다
			# 첫 떼를 치운 자리, 셋째 추의 위, 방해 장치를 지난 자리, 유탄병을 지난 골목, 5번을 지난 골목, 마지막 싸움의 앞
			"hp_pickups": [Vector2(1735, 180.0), Vector2(2740, 570.0), Vector2(4830, 570.0)],
		},
		# 방패병과 방해 장치와 싸우는 동안(1325~1700)에는 떼를 부르지 않는다. 발판 위로 내려오지도 않게 한다. 가장자리에 서면 요원이 오르다가 되풀이해서 부딪힌다.
		# 떼는 싸움이 끝난 다음에 오고, 회복은 그다음의 쉬는 자리에 하나씩 있다. 5번 앞에도 떼를 부르지 않는다. 떼와 싸우는 동안 방패병이 밀고 들어온다. 골목(3560~3800)도 떼를 치우고 나면 쉬는 자리다.
		"rush": [
			{"x": 560.0, "men": [950.0, 1000.0, 1050.0]},
			{"x": 2160.0, "men": [1765.0, 1810.0]},      # 뒤에서 온다. 추 둘의 사이라 쫓아오다가 깔리기도 한다
			{"x": 3440.0, "men": [{"x": 3700.0, "ace": true, "arms": "mg"}, 3760.0]},
			{"x": 4775.0, "men": [5170.0, 5215.0, {"x": 5260.0, "ace": true}, {"kind": "bomber", "x": 5320.0}]},
		],
		"spikes": [],
		"no_spike_fallback": true,   # 짜 놓은 조우 사이에 자동 가시가 끼지 않게
	}

# ─── 24. 중앙 배선실 (ARENA, 막5 s13), 14-1 최종 보스전 ──
# 시설의 모든 케이블이 내려오는 갱이다. 카메라가 움직이지 않는 한 화면이라 요원과 보스와 장치가 늘 함께 보인다(docs/design/final_boss.md).
# 여기에는 방에 붙박인 발판만 적는다. 싸움 가운데 부서지는 가운데 발판(500~780, 윗면 404)과 매단 디딤판 둘(376~452, 828~904, 윗면 452),
# 보스와 장치와 나가는 길은 대본(scripts/final/FinalStage.gd)이 세운다. 층과 층 사이를 96px 로 두어 이중 점프가 없어도 한 번 뛰어 오른다.
# 싸움에서 이기고 오른쪽 터널로 걸어 나가면 14-2 터널로 이어진다(StageClear._transition_after_clear).
static func _core_recovery() -> Dictionary:
	return {
		"world_type":   "ARENA",
		"world_size":   Vector2(1280.0, 720.0),
		"player_start": Vector2(220.0, 566.0),
		"goal_type":    "ENEMY_CLEAR",
		"goal_pos":     Vector2.ZERO,
		"camera_mode":  "FIXED",
		"ground_y":     596.0,
		"arena_clear_xp": 4,
		"no_spike_fallback": true,
		"hall": "res://scripts/final/FinalStage.gd",
		"sounds": ["day_thread", "day_line"],               # 이 방에서만 나는 소리. 웹에서는 길을 고르는 동안 미리 받는다(RouteMap)
		"platforms": [
			_deck(96.0, 320.0, 500.0),
			_deck(960.0, 1184.0, 500.0),
			_deck(40.0, 170.0, 404.0),
			_deck(1110.0, 1240.0, 404.0),
			_deck(230.0, 380.0, 308.0),
			_deck(900.0, 1050.0, 308.0),
		],
		"enemies": {},
		"rewards": {"xp_orbs": [], "hp_pickups": []},
		"spikes": [],
		"devices": ["link", "crane", "ring"],             # 케이블과 배전함, 보스가 빼앗은 정비 팔, 배선 고리(BakedDevice.needs)
	}

# 왼쪽 끝과 오른쪽 끝과 윗면의 높이로 적는 발판
static func _deck(x0: float, x1: float, top: float) -> Dictionary:
	return {"pos": Vector2((x0 + x1) * 0.5, top + 12.0), "w": x1 - x0}

# ─── 25. 함정 통로 (HORIZONTAL, 막2) · 함정 내비게이션(적 적음, 포탑 다수) ──
# 방 셋이 이어진다(2026-08-21 배치 4). 적보다 함정이 많은 방이라는 성격은 그대로 두고, 함정을 천장의 추로 바꾸었다(2026-12-26).
# 배전함을 쏘려고 멈춰 서기 쉬운 자리(400에서 460 앞)에는 추를 두지 않는다. 멈춰 서서 쏘는 자리가 늘 추 밑이면 끊지 말라는 말이 된다.
# 추는 달리는 요원의 발뒤꿈치에 차례로 떨어지고, 몇 개는 앞질러 떨어져서 뛰어넘거나 딛고 가게 한다. 멈추지 않으면 다치지 않는다.
# 배전함을 뜯으면 둘째와 셋째 칸의 추는 레일을 굴러 요원의 앞을 따라가며 적을 친다.
static func _gauntlet() -> Dictionary:
	return {"segments": [_gauntlet_entry(), _gauntlet_main(), _gauntlet_grid()]}

# 방1 · 진입 회랑. 차례로 떨어지는 추 사이를 달리는 것을 배운다. 앞질러 떨어지는 추는 맨 끝에 하나뿐이다.
static func _gauntlet_entry() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(2600.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(2480.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"no_spike_fallback": true,
		"devices": ["link", "weight"],
		"boxes": [
			{"what": "weight", "box": Vector2(1430, 512), "weights": [785, 908, Vector2(1097, 438), Vector2(1610, 448), Vector2(2070, 448), 2220], "early": [2220],
				"won": ["cut_weight", "프레스 내려놨습니다. 위에 서시면 올려 드릴게요.", 3.0],
				"crowd": [["patrol", Vector2(2145, 600), {"face": -1, "ace": false}, 1.4], ["patrol", Vector2(2320, 600), {"face": -1, "ace": false}, 2.6]]},
		],
		"platforms": [
			{"pos": Vector2(620, 460),  "w": 190.0},
			{"pos": Vector2(1250, 450), "w": 180.0},
			{"pos": Vector2(1900, 460), "w": 190.0},
		],
		"route_lines": [
		],
		# 묻는 것: 떨어지는 추 사이를 멈추지 않고 달릴 것인가, 배전함부터 뜯을 것인가. 넷째 추의 양옆에 선 둘은 케이블이 끊기는 순간 함께 깔린다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(1660, 600), "face": 1, "post": true, "ace": false},
				{"pos": Vector2(1900, 438), "face": -1, "post": true, "ace": false},
			],
			"bomber": [{"pos": Vector2(1565, 600), "face": 1, "post": true}],
			"shield": [{"pos": Vector2(2330, 600), "face": -1}],         # 요원을 따라 추 둘의 밑을 지나온다
		},
		"rewards": {
			"xp_orbs":    [Vector2(1250, 420.0)],
			"hp_pickups": [Vector2(1790, 570.0)],   # 방패병의 앞
		},
		"rush": [
			{"x": 830.0, "men": [{"x": 1250.0, "ace": true, "arms": "mg"}, 1300.0, 1370.0]},      # 추를 피해 뛰어 나오는 자리(1190)에는 내리지 않는다
			{"x": 1360.0, "men": [1710.0, 1760.0, 1820.0]},
		],
		"spikes": [],
	}

# 방2 · 본 통로. 앞질러 떨어지는 추가 섞인다. 이어받은 추 다섯은 요원의 앞을 구르며 따라오고, 끝에는 케이블로 이어진 포탑이 기다린다.
static func _gauntlet_main() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3400.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3280.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"devices": ["link", "weight"],
		"boxes": [
			{"what": "weight", "box": Vector2(1242, 512), "weights": [725, 900, 1385, 1745, 1885], "early": [900, 1885], "roam": Vector2(730, 2170),
				"crowd": [["patrol", Vector2(1700, 600), {"face": -1, "ace": false}, 1.6], ["patrol", Vector2(1910, 600), {"face": -1, "ace": false}, 2.6]]},
			{"what": "gun", "at": Vector2(2930, 270), "box": Vector2(2930, 460), "look": PI - 0.4, "wake": 2620.0,
				"feed": [Vector2(3440, 34), Vector2(2956, 34), Vector2(2938, 50)], "pace": 1.45, "first": "shield"},
		],
		"held": [{"what": "gun", "at": Vector2(2300, 290), "wake": 1720.0}],      # 막 1 의 끝에서 맡긴 포탑
		"no_spike_fallback": true,
		"platforms": [
			{"pos": Vector2(560, 460),  "w": 200.0},
			{"pos": Vector2(1060, 440), "w": 180.0},
			{"pos": Vector2(1560, 460), "w": 200.0},
			{"pos": Vector2(2060, 440), "w": 180.0},
			{"pos": Vector2(2560, 460), "w": 200.0},
		],
		# 묻는 것: 앞을 막는 추를 뛰어넘을 것인가, 딛고 갈 것인가. 발판 위의 경비는 달리는 요원을 내려다보고, 유탄병은 멈춘 자리로 던진다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(1060, 600), "face": 1, "ace": false},
				{"pos": Vector2(1500, 600), "face": 1, "post": true, "ace": false},        # 셋째 추에 폭탄병이 깔리면 함께 쓰러진다
				{"pos": Vector2(2300, 600), "face": -1},
				# 나가는 문을 보고 섰다. 방패병과 싸우는 동안에는 끼어들지 않는다. 배전함에 손을 댄 다음에 내려오게 했더니, 내려서기 전에 요원이 나가 버렸다(2026-12-31)
				{"pos": Vector2(3120, 600), "face": 1, "post": true, "deaf": true, "ace": false},
			],
			"bomber": [{"pos": Vector2(1445, 600), "face": 1, "post": true}],
			"shield": [{"pos": Vector2(2820, 600), "face": -1, "post": true, "range": 40.0}],         # 배전함 밑을 지킨다. 유탄병과 싸우는 자리까지 쫓아오지 않는다. 케이블에 달린 포탑이 등을 쏘아 줄 수 있다
			"grenadier": [{"pos": Vector2(2540, 438), "face": -1, "post": true}],
		},
		"rewards": {
			"gate_orbs":  [Vector2(1020, 164.0), Vector2(1060, 164.0)],   # 삼단 점프로만 닿는 높이(StageRewards.GATE_UP)
			"xp_orbs":    [Vector2(1060, 410.0), Vector2(2060, 410.0)],
			"hp_pickups": [Vector2(1150, 570.0), Vector2(2610, 430.0)],   # 유탄병의 등 뒤
		},
		# 포탑과 방패병이 있는 끝(2330~)에는 떼를 부르지 않는다
		"rush": [
			{"x": 620.0, "men": [990.0, 1040.0, {"x": 1090.0, "ace": true}]},
			{"x": 1660.0, "men": [1990.0, 2130.0]},
			{"x": 2200.0, "men": [2440.0, 2490.0, 2590.0, 2640.0]},
		],
		"spikes": [],
		# 감지선이 부르는 바닥 포탑은 하나만 둔다. 추의 레일이 끝난 다음에 있다. 발판 밑에 두면 총알이 발판에 먹힌다(2026-08-24)
		"traps": [
			{"x": 2230, "y": 588.0, "dir": "up", "mode": "triggered", "trigger_id": "gt1", "burst": 3},
		],
		"tripwires": [
			{"x": 2060.0, "y": 606.0, "dir": "up", "len": 80.0, "trigger_id": "gt1", "cooldown": 2.6},
		],
	}

# 방3 · 격자 사로(절정). 추 여섯이 둘씩 잇따라 떨어지는 통로의 끝에 레버로 여는 문이 있다. 이어받으면 추들이 레버까지 길을 열고, 문 앞의 저격수는 요원의 몫으로 남는다.
static func _gauntlet_grid() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3000.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(2880.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"no_spike_fallback": true,
		"devices": ["link", "weight"],
		"boxes": [
			{"what": "weight", "box": Vector2(1350, 512), "weights": [800, 1008, 1470, 1600, 1915, 2060], "early": [800, 1600, 2060], "roam": Vector2(710, 2400),
				# 폭탄병은 요원의 뒤로 내려와 등을 떠민다. 추는 앞에 있으므로 달리거나 돌아서서 쏘아야 한다
				"crowd": [["patrol", Vector2(1890, 600), {"face": -1, "ace": false}, 1.6], ["patrol", Vector2(2120, 600), {"face": -1, "ace": false}, 2.6], ["bomber", Vector2(1290, 600), {"face": 1}, 3.6]]},
		],
		# 레버 y = 발판 top(440) - 22 · Δ160 · 상공 드론 없음(규칙 준수).
		"mid_gate": {"x": 2600.0, "mode": "lever", "lever": Vector2(2300.0, 418.0), "own_hint": true},
		"platforms": [
			{"pos": Vector2(560, 460),  "w": 180.0},
			{"pos": Vector2(1150, 440), "w": 170.0},
			{"pos": Vector2(1750, 460), "w": 180.0},
			{"pos": Vector2(2300, 440), "w": 150.0},   # 동력 레버 발판(하향 포탑 아래)
		],
		"traps": [
			# 레버가 있는 발판의 밑에 달린 포탑. 올라가기 전에 쏘는 틈을 읽는다
			{"x": 2300, "y": 458.0, "dir": "down", "interval": 1.7, "phase": 0.66},
		],
		"route_lines": [
			{"x": 2000.0, "about": "lever", "who": "veil", "text": "문을 여는 레버가 저 발판 위에 있습니다.", "dur": 3.6, "hint": 6.0},
		],
		# 묻는 것: 떨어지는 추의 어느 쪽에서 방패병을 맞을 것인가. 추를 지나가면 저격수의 조준선에 들고, 물러나면 방패병이 추 밑으로 따라온다.
		# 저격수만 있으면 겨누기 전에 멀리서 쏘아 끝난다. 앞의 방패병이 총알을 막아 주어야 조준선이 살아 있다.
		# 레버 발판에 올라서면 발판이 저격수의 조준선을 가려 준다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(700, 600), "face": 1, "ace": false},
				{"pos": Vector2(1625, 600), "face": 1, "post": true},
				{"pos": Vector2(1750, 438), "face": -1, "ace": false},
			],
			"bomber": [{"pos": Vector2(1530, 600), "face": 1, "post": true}],
			"sniper": [Vector2(2490, 600)],   # 닫힌 문 앞. 레버로 가는 바닥을 훑는다
			"shield": [{"pos": Vector2(2140, 600), "face": -1}],
		},
		"rewards": {
			"xp_orbs":    [Vector2(1150, 410.0)],
			"hp_pickups": [Vector2(1230, 570.0), Vector2(1805, 430.0)],   # 가운데 것은 발판 위 경비의 등 뒤
		},
		# 발판 위(1150, 1750)로는 내리지 않는다. 추를 피해 뛰어오르다가 부딪힌다
		"rush": [
			{"x": 760.0, "men": [{"x": 1150.0, "ace": true, "arms": "mg"}, 1200.0, 1255.0, 1297.0]},
			{"x": 2160.0, "men": [{"kind": "bomber", "x": 2440.0}]},
		],
		"spikes": [],
	}

# ─── 무너지는 터널 (HORIZONTAL) · 막 4의 마지막 장소. 갱도가 뒤에서 무너져 오고, 열차가 길을 연다 ─────────
# 천장이 뒤에서부터 한 칸씩 내려앉고(CaveIn), 떨어지는 덩어리에 깔리면 죽는다. 뛰어 달아나다가 열차를 빼앗아 타고, 선로가 끊긴 낭떠러지에서 건너편 턱으로 뛴다.
# 방 전체가 한 장면이라 scripts/cut/CutMine.gd 가 맡는다. 열차와 신호기와 레버, 선로를 막은 잔해, 떨어지는 바위, 벽의 걸음은 거기에 있다.
# 막 1의 승강장에서 열차를 맡겼으면 옛 VEIL 의 열차가 선로를 달려들고, 아니면 불 꺼진 열차가 서 있다. 배치는 두 판이 같다.
#   x 200~2114     걷는 길. 열차를 피해 오르는 턱(윗면 440)은 바로 밑으로 열차의 지붕(470)이 지나가는 높이다. 500px 마다 하나씩 있다
#   x 2114~3400    수직갱과 끊어져 떨어진 승강통. 셋째 동발 곁으로 떼가 내려온다
#   x 3400~4290    두 층으로 갈라진 길. 위로 가면(윗면 330) 넷째 동발 옆의 둘을 내려다보고, 아래로 가면 동발을 쏘아 함께 묻는다
#   x 4290~5104    암반 기둥이 남은 빈방. 다섯째 동발과 두 번에 나누어 내려오는 떼. 방을 나서면 유탄병이 잔해 너머로 던진다
#   x 5580~6690    마지막 턱과 신호기, 열차가 서는 자리
#   x 6690~11700   타고 달리는 길. 높은 다리(윗면 330)의 경비가 지붕으로 뛰어내린다("lead" 만큼 앞에 내려선다)
#   x 11700~12020  선로가 끊긴 낭떠러지. 건너편 턱에 출구가 있다
# 지붕에 선 요원의 몸은 y 414~470 이므로 달리는 길의 382~470 에는 아무것도 두지 않는다.
static func _collapse() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(12620.0, 720.0),
		"player_start": Vector2(200.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(12440.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"hall":         "res://scripts/cut/CutMine.gd",
		"devices":      ["link", "fall", "slump"],      # 갱도의 천장에서 떨어지는 돌(FallingDebris)과 칸째 내려앉는 천장(CaveIn)
		# 달아나느라 멈춰 서서 상대할 수 없는 방이다. 정예병은 무너짐이 14초를 버텨 주는 자리(4300)의 떼에 하나만 앞장선다.
		"platforms": [
			_deck(860.0, 1010.0, 440.0),
			_deck(1230.0, 1390.0, 440.0),
			_deck(1620.0, 1790.0, 440.0),
			_deck(2000.0, 2140.0, 440.0),
			_deck(2960.0, 3120.0, 440.0),      # 수직갱을 지난 자리
			_deck(3480.0, 3620.0, 440.0),      # 두 층으로 갈리는 길의 첫 디딤
			_deck(3700.0, 3980.0, 330.0),      # 위쪽 길
			_deck(4960.0, 5100.0, 440.0),      # 암반 기둥이 남은 빈방의 끝
			_deck(5580.0, 5800.0, 440.0),
			_deck(8100.0, 8380.0, 330.0),
			_deck(9760.0, 10040.0, 330.0),
		],
		"pits": [Vector2(11700.0, 12020.0)],      # 바닥이 비는 데(처음 x, 끝 x). 비우는 일은 대본(CutMine.BRINK, LAND)이 하고, 여기에는 굽는 도구가 보라고 적는다
		"enemies": {
			"patrol": [
				{"pos": Vector2(1128, 600), "face": -1, "post": true},      # 노란 띠를 두른 동발 옆(CutMine.PROPS)
				{"pos": Vector2(1330, 440), "face": -1, "post": true},
				{"pos": Vector2(1912, 600), "face": -1, "post": true},      # 둘째 동발 옆
				{"pos": Vector2(2836, 600), "face": -1, "post": true},      # 셋째 동발의 뒤
				{"pos": Vector2(4098, 600), "face": -1, "post": true},      # 넷째 동발 옆. 방패병과 함께 한 발에 묻힌다
				{"pos": Vector2(8160, 330), "face": -1, "post": true, "lead": 380.0},
				{"pos": Vector2(9980, 330), "face": -1, "post": true, "lead": 230.0},
			],
			"shield": [
				{"pos": Vector2(4132, 600), "face": -1, "post": true},
				{"pos": Vector2(9840, 330), "face": -1, "post": true, "lead": 250.0},
			],
			"grenadier": [{"pos": Vector2(5520, 600), "face": -1, "post": true}],      # 천장에서 떨어진 잔해(5440) 너머로 던진다. 떼와 싸우는 빈방까지는 닿지 않는다
		},
		# 떼는 동발 곁에 내려온다. 땅에 닿을 때를 맞춰 동발을 쏘면 한 발에 여럿이 묻힌다. 뒤에 내려온 사람은 무너지는 천장이 삼키므로 앞에만 내린다.
		"rush": [
			{"x": 2240.0, "men": [2655.0, 2700.0, 2745.0]},
			{"x": 2800.0, "men": [{"x": 3200.0, "ace": true, "arms": "mg"}, 3245.0, 3290.0, 3335.0, 3380.0]},
			{"x": 3590.0, "men": [4006.0, 4050.0, 4180.0]},
			{"x": 4300.0, "men": [{"x": 4720.0, "elite": true}, 4765.0, 4805.0, 4850.0, 4895.0]},
			{"x": 4660.0, "men": [5160.0, 5205.0, {"x": 5250.0, "ace": true}, 5030.0]},      # 한 사람은 빈방 끝의 턱 위에 내려온다
		],
		"rewards": {
			"gate_orbs":  [Vector2(5680, 176.0), Vector2(5720, 176.0)],   # 삼단 점프로만 닿는 높이(StageRewards.GATE_UP)
			"xp_orbs":    [Vector2(935, 410.0), Vector2(1705, 410.0), Vector2(3040, 410.0), Vector2(3840, 300.0), Vector2(8850, 380.0), Vector2(10425, 380.0)],   # 둘은 턱 위, 둘은 열차가 부술 잔해의 바로 위
			"hp_pickups": [Vector2(2230, 572.0), Vector2(4240, 572.0), Vector2(5630, 412.0)],   # 싸움과 싸움 사이의 길 둘과 신호기 앞의 턱
		},
		"spikes": [],
		"no_spike_fallback": true,
	}

# ─── 반응로 제어실 (첫 방은 ARENA 웨이브, 둘째 방은 HORIZONTAL), 막 5의 첫 스테이지 ─────────
# 앞에서 맡긴 장치들과 함께 코어를 지키고, 열린 문으로 달려 나가 마지막 떼를 뚫는 맵이다.
# 첫 방의 규칙: 코어를 둘러싼 원 안에 적이 머물면 코어의 체력이 깎이고, 다 깎이면 진다. 적은 코어로 오므로 요원은 자리를 오래 비울 수 없다.
#   데이터 센터는 적을 찾아다니며 쓰러뜨리는 방이고, 이 방은 그 반대이다.
# 경비와 자폭병과 방패병은 바닥으로 걸어 들어와 코어를 노리고, 저격수와 드론은 요원을 노린다.
# 웨이브 일곱을 모두 쓰러뜨리면 요원이 오른쪽으로 달려 나가고 둘째 방이 이어진다(StageClear._run_on).
static func _core_defense() -> Dictionary:
	return {"segments": [_core_defense_hall(), _core_defense_pipes()]}

static func _core_defense_hall() -> Dictionary:
	return {
		"world_type":   "ARENA",
		"world_size":   Vector2(1920.0, 900.0),
		"player_start": Vector2(960.0, 760.0),   # 코어 곁(베이스)에서 시작
		"goal_type":    "ENEMY_CLEAR",
		"goal_pos":     Vector2.ZERO,
		"camera_mode":  "FIXED",
		"ground_y":     820.0,
		# 지켜야 할 코어는 가운데 바닥에 있고, 원의 반지름은 360이다(x 600~1320). 적은 이 밖에서 나와 안으로 들어온다.
		# 원 안의 적 하나가 1.5초마다 체력을 하나씩 깎는다. 한 번에 셋까지만 깎고, 떼는 절반만 깎는다.
		# 웨이브가 넷에서 일곱으로 늘어 24에서 36으로 올렸다. 카드를 쥔 봇이 끝까지 지키면 평균 스물쯤 남는다.
		"defense_core": {"pos": Vector2(960.0, 820.0), "hp": 36.0, "radius": 360.0, "interval": 1.5},
		# 앞에서 맡긴 장치들이 함께 코어를 지키는 방. 맡긴 것은 웨이브가 시작될 때마다 하나씩 깨어나고, 끊은 것은 멎은 채로 있다.
		# 코어로 드는 길목의 증기만은 아직 옛 VEIL 이 쥐고 있다. 배전함은 왼쪽 문 앞에 있어서, 손을 대러 간 동안 오른쪽이 빈다.
		"devices": ["link", "hazard", "weight"],
		"boxes": [{"what": "steam", "box": Vector2(420, 690), "vents": [690.0, 1230.0]}],
		"held": [
			{"what": "gun", "at": Vector2(1190, 300), "wave": 1, "look": PI * 0.3, "lag": 1.25},
			{"what": "spark", "at": Vector2(560, 820), "wave": 2},
			{"what": "weight", "at": Vector2(1497, 820), "wave": 3, "roof": -55.0},
		],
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
		# 적은 모두 원의 밖에서 나온다. 떼는 앞의 두 웨이브에서 한 번에 한쪽으로만 내리고, 셋째부터는 양쪽에서 함께 내린다(tools/RushPlan.gd 의 SIEGE).
		# 무거운 쪽으로 나가면 가벼운 쪽이 코어에 닿으므로, 어느 쪽을 비울지 웨이브마다 다시 정해야 한다.
		# 떼까지 다 쓰러뜨려야 다음 웨이브가 온다("prev_gone"). 앞장선 적만 세면 웨이브 서넛이 겹쳐서, 하트 둘로 시작한 봇이 20초를 버티지 못했다.
		# 다음 웨이브는 앞 웨이브가 끝난 쪽의 반대편에서 시작한다. 막 쓰러뜨린 자리에 새 적이 바로 나타나지 않게 하려는 것이다.
		# 앞장선 경비는 웨이브마다 정해 둔다. 저절로 섞이게 두면 막 5에서는 경비 넷 가운데 셋이 조준병이 된다. 둘째 웨이브부터는 센 적이 양쪽에서 하나씩 온다.
		# 한쪽에만 두었을 때는 잘하는 봇이 1분에 한 번밖에 맞지 않았다. 카드를 쥔 요원은 한쪽을 금세 치우고 반대쪽으로 간다.
		"waves": [
			{
				"trigger": "immediate",
				"banner":  "WAVE 1",
				"enemies": {
					"patrol": [{"pos": Vector2(220, 790.0), "ace": false}, {"pos": Vector2(1700, 790.0), "ace": false}],
				},
			},
			{
				"trigger": "prev_gone",   # 왼쪽. 자폭병과 경비가 앞서고 떼가 뒤를 잇는다
				"banner":  "WAVE 2",
				"enemies": {
					"bomber": [Vector2(200, 790.0)],
					"patrol": [{"pos": Vector2(130, 790.0), "ace": true}, {"pos": Vector2(1790, 790.0), "ace": true, "arms": "mg"}],
				},
			},
			{
				"trigger": "prev_gone",   # 오른쪽에서 왼쪽으로. 유탄병은 오른쪽 뒤에서 코어 곁의 요원에게 던진다
				"banner":  "WAVE 3",
				"enemies": {
					"patrol": [{"pos": Vector2(1700, 790.0), "elite": true}],
					"grenadier": [Vector2(1790, 790.0)],
				},
			},
			{
				"trigger": "prev_gone",   # 방패병과 떼가 오른쪽에서 온다. 앞 웨이브에서 깨어난 추가 방패병이 지나는 바닥을 친다. 왼쪽에서는 정예병이 온다
				"banner":  "WAVE 4",
				"enemies": {
					"patrol": [{"pos": Vector2(130, 790.0), "elite": true}],
					"shield": [Vector2(1720, 790.0)],
				},
			},
			{
				"trigger": "prev_gone",   # 드론이 왼쪽 끝에서 날아오고 떼가 뒤를 잇는다. 오른쪽에서는 조준병과 자폭병이 온다
				"banner":  "WAVE 5",
				"enemies": {
					"patrol": [{"pos": Vector2(1700, 790.0), "ace": true, "arms": "mg"}],
					"bomber": [Vector2(1790, 790.0)],
					"drone":  [Vector2(160, 220.0)],
				},
			},
			{
				"trigger": "prev_gone",   # 왼쪽은 방해 장치가 표시와 장치를 재운다. 부수기 전에는 왼쪽을 요원 혼자 막는다
				"banner":  "WAVE 6",
				"enemies": {
					"patrol": [{"pos": Vector2(130, 790.0), "elite": true}, {"pos": Vector2(1790, 790.0), "ace": true}],
					"bomber": [Vector2(200, 790.0)],
					# 왼쪽의 배전함과 김과 전기가 한꺼번에 멎는다. 오른쪽의 포탑과 추는 그대로다. 부수면 왼쪽이 돌아온다.
					"jammer": [Vector2(462, 790.0)],      # 배전함의 기둥(420)과 발판(485부터) 사이로 떨어진다
				},
			},
			{
				"trigger": "prev_gone",   # 방해 장치를 부순 다음이라 장치가 모두 살아 있다. 가장 많은 수를 장치와 함께 막는다
				"banner":  "FINAL WAVE",
				"enemies": {
					"patrol": [{"pos": Vector2(1800, 790.0), "elite": true}, {"pos": Vector2(130, 790.0), "elite": true}],
					"sniper": [Vector2(1660, 530.0)],     # 저격수는 여기에만 세운다. 떼의 첫 무리는 저격수가 없는 왼쪽에 내린다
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
			"jammer": [Vector2(462, 790.0)],
		},
		"rewards": {
			# dome 밖 발판 위 소량 보상(코어 곁을 오래 비우지 않게 dome 근처엔 안 둠).
			"xp_orbs":    [Vector2(260, 520.0), Vector2(1660, 520.0)],
			"gate_orbs":  [Vector2(240, 284.0), Vector2(280, 284.0)],
			"hp_pickups": [Vector2(220, 520.0), Vector2(560, 650.0), Vector2(1360, 650.0), Vector2(1700, 520.0)],   # 코어 위에 두면 하트가 찬 채로 시작하자마자 집는다. 둘은 낮은 단에, 둘은 저격수가 서는 높은 단에 있다
		},
		"spikes": [],
		"arena_clear_xp": 4,
	}

# 냉각수 배관 통로. 코어를 지켜서 연 문으로 나가면 나오는 방이다. 코어를 식히는 물이 지나는 관을 따라 드라이브 보관실로 간다.
# 묻는 것: 김과 전기를 빼앗아 달려가며 쓸 것인가. 앞 방에서는 자리를 지켰으므로 여기서는 앞으로 뚫고 나간다.
# 배전함에 손을 대면 김이 방패병을 띄우고, 전기가 걸어 들어오는 떼를 굳힌다. 지나치면 요원이 김과 전기를 피하며 싸워야 한다.
# 저격수는 세우지 않는다. 떼가 다섯 번 내리는 방이라, 저격수를 섞었더니 봇이 열여섯 번 들어가 열다섯 번 쓰러졌다.
# 점검대로 건너가면 전기 위를 지나 경비의 머리 위로 내려온다. 여기서 쓰러지면 막의 첫 방부터 다시 하므로 앞 방보다 가볍게 둔다.
static func _core_defense_pipes() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3000.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(2880.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"devices": ["link", "hazard"],
		"boxes": [{"what": "steam", "box": Vector2(1010, 460), "vents": [1150.0, 1330.0], "with": [{"what": "spark", "zones": [{"x": 1960.0, "w": 180.0}]}]}],
		"platforms": [
			{"pos": Vector2(520, 470),  "w": 180.0},
			{"pos": Vector2(1860, 470), "w": 180.0},
			{"pos": Vector2(2140, 380), "w": 180.0},      # 배관 점검대
		],
		"enemies": {
			"patrol": [
				{"pos": Vector2(2350, 600), "face": -1, "post": true, "elite": true},
			],
			"shield": [{"pos": Vector2(1410, 600), "face": -1}],      # 분출구 둘을 지나 걸어온다. 앞의 떼를 치운 다음에 혼자 만난다
			"grenadier": [{"pos": Vector2(2560, 600), "face": -1}],
		},
		"rush": [
			{"x": 260.0, "men": [700.0, 750.0, 800.0]},
			{"x": 520.0, "men": [850.0, 900.0, 950.0]},
			{"x": 1340.0, "men": [{"x": 1600.0, "elite": true}, 1650.0, 1700.0, 1750.0]},      # 방패병을 지난 다음이다. 전기의 띠로 걸어 들어온다
			{"x": 1930.0, "men": [{"x": 2290.0, "ace": true, "arms": "mg"}, 2410.0, 2460.0, 2510.0]},
			{"x": 2275.0, "men": [{"x": 2630.0, "ace": true}, 2680.0, 2730.0, 1810.0]},
		],
		"rewards": {
			"xp_orbs":    [Vector2(480, 430.0), Vector2(560, 430.0), Vector2(1905, 430.0), Vector2(1935, 430.0)],
			"gate_orbs":  [Vector2(2120, 104.0), Vector2(2160, 104.0)],
			"hp_pickups": [Vector2(520, 430.0), Vector2(1795, 430.0)],
		},
		"spikes": [],
		"no_spike_fallback": true,
	}

# ─── 감시 복도 (HORIZONTAL) · 쓸어내는 스캔 빔(리듬) 기믹 맵 (막4) ─────────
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
		# 관문 앞의 대기 칸(3520) 오른쪽 벽기둥에 배전함이 있다. 칸에 숨었다가 빔이 지나간 사이에 뛰어나가 손을 대면 빔은 VEIL 의 것이 되고 관문도 열린 채로 남는다.
		# 뒤쪽 절반은 하늘빛 빔이 요원의 앞을 훑으며 경비의 눈을 부시게 하는 구간이다. 그냥 지나친 요원은 예전처럼 빔을 뒤쫓아 관문을 지나고 끝까지 피해 다닌다.
		# 막 1과 막 2에서 맡긴 포탑과 전기가 있으면 뒤쪽 절반에서 옛 VEIL 의 것으로 기다리다가, 이 배전함 하나에 함께 넘어온다.
		"devices": ["link", "hazard"],
		"boxes": [
			{"what": "scan", "box": Vector2(3636, 512), "with": [
				{"what": "gun", "back": true, "at": Vector2(5130, 372), "stand": 600.0, "floor": true, "look": PI, "pace": 1.3},
				{"what": "spark", "back": true, "zones": [{"x": 4480.0, "w": 160.0}, {"x": 5690.0, "w": 180.0}]}],
				"crowd": [["shield", Vector2(4180, 600), {"face": -1}, 1.5], ["patrol", Vector2(4290, 600), {"face": -1, "ace": false}, 1.9], ["patrol", Vector2(5060, 600), {"face": -1, "ace": false}, 2.4]]},
		],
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
				{"pos": Vector2(900, 600), "face": 1, "post": true, "ace": false},   # 대피 칸. 앞의 칸(480)에서 빔을 기다리는 요원에게 등을 보이고 있다
				{"pos": Vector2(2220, 600), "face": -1, "post": true, "ace": false},   # 대피 칸
				{"pos": Vector2(4450, 600), "face": 1, "range": 130.0, "ace": false},
				{"pos": Vector2(5380, 600), "face": 1, "post": true},   # 대피 칸
				{"pos": Vector2(6000, 600), "face": -1, "post": true},  # 마지막 대피 칸. 5690에 두면 멀리서 잡고 남은 1100px를 빈손으로 걸었다
			],
			# 관문 앞의 대기 칸을 차지하고 배전함(3636)을 막고 있다. 빛이 오기 전에 한 칸 앞(3100)에서 쏘아 부술 수 있다.
			"jammer": [Vector2(3518, 600.0)],
		},
		# 비틀기: 관문은 빔이 지나는 2.4초만 열린다. 닫힌 문 앞에서 기다리는 동안 지나온 쪽에서 경비 둘이 따라붙는다.
		# 문을 등지고 버티다가, 빔이 오면 대기 칸(3520)에 숨고, 지나가면 뒤쫓아 달린다.
		"ambushes": [{"x": 3400.0, "enemies": {"patrol": [{"pos": Vector2(3000, 600), "ace": false}, {"pos": Vector2(2920, 600), "ace": false}]}}],
		"rewards": {
			# 모두 칸과 칸 사이(노출 구간)에 있다. 빔 리듬을 타야 줍는다.
			"xp_orbs":    [Vector2(690, 540.0), Vector2(1560, 540.0), Vector2(2000, 540.0),
				Vector2(2880, 540.0), Vector2(3300, 540.0), Vector2(4450, 540.0), Vector2(5070, 540.0)],
			"hp_pickups": [Vector2(1120, 540.0), Vector2(2440, 540.0), Vector2(4300, 540.0), Vector2(5690, 540.0)],
		},
		# 떼는 대피 칸을 지키는 경비 사이의 트인 바닥에 내려온다. 이 방에는 몸을 가릴 발판이 없어, 관문까지는 셋씩 멀리 내리고, 관문을 지나면 무리가 잦고 커진다. 넷 이상인 무리는 로봇이 앞에서 총알을 받거나, 둘을 등 뒤로 돌린다. 관문까지의 줄은 대피 칸(±90)을 비켜 내린다. 칸 위에 내리면 빔을 피하러 들어간 요원과 몸이 부딪친다.
		"rush": [
			{"x": 230.0, "men": [690.0, 740.0, 790.0]},
			{"x": 1000.0, "men": [{"x": 1460.0, "elite": true, "arms": "mg"}, 1510.0, 1560.0]},
			{"x": 2900.0, "men": [3245.0, 3290.0, 3335.0, 2540.0]},
			{"x": 3700.0, "men": [4010.0, 4060.0, 4110.0]},
			{"x": 4260.0, "men": [{"x": 4640.0, "elite": true}, 4690.0, 4740.0, 4790.0, 4030.0, 3985.0]},
			{"x": 4750.0, "men": [5145.0, 5190.0, 5240.0, 4340.0, 4295.0]},
			{"x": 5080.0, "men": [{"x": 5425.0, "ace": true, "arms": "mg"}, 5467.0, 5509.0, 5551.0]},
			{"x": 5480.0, "men": [5830.0, 5875.0, 5920.0]},
			{"x": 5840.0, "men": [{"x": 6180.0, "elite": true}, 6225.0, 6270.0, 6315.0, 6360.0]},
		],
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
		# 저격 발판 밑에 매달린 포탑 둘. 바리케이드 뒤에 숨은 요원에게도 한 발씩 쏘아 바리케이드를 깎는다. 왼쪽은 처음부터, 오른쪽은 넷째 웨이브부터 쏜다.
		# 배전함은 계단 발판에 올라서면 눈앞이다. 가운데의 엄폐를 버리고 나가야 손이 닿으므로, 어느 쪽을 언제 맡을지가 이 방의 물음이다.
		# 앞에서 맡긴 증기와 전기는 왼쪽에, 프레스는 오른쪽에 딸려 온다.
		"devices": ["link", "hazard", "weight"],
		"boxes": [
			{"what": "gun", "at": Vector2(300, 592), "box": Vector2(400, 622), "roof": 544.0, "hang": 544.0, "look": 0.4, "siege": true, "pace": 2.2, "lag": 1.5,
				"feed": [Vector2(434, 8), Vector2(434, 566)], "with": [
				{"what": "spark", "back": true, "zones": [{"x": 612.0, "w": 140.0}]},
				{"what": "steam", "back": true, "vents": [860.0, 1060.0]}]},
			{"what": "gun", "at": Vector2(1620, 592), "box": Vector2(1520, 622), "roof": 544.0, "hang": 544.0, "look": PI - 0.4, "siege": true, "pace": 2.2, "lag": 1.5, "after": 4,
				"feed": [Vector2(1484, 8), Vector2(1484, 566)], "with": [
				{"what": "weight", "back": true, "weights": [960.0], "roof": 8.0}]},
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
					"patrol": [{"pos": Vector2(1690, 790.0), "ace": false}, {"pos": Vector2(1770, 790.0), "ace": false}],
				},
			},
			{
				"trigger": "prev_half",   # 1웨이브 절반 처치 시 · 자폭병 러셔 + 저격 도입
				"banner":  "WAVE 2",
				"enemies": {
					"bomber": [Vector2(1770, 790.0)],
					"sniper": [Vector2(340, 502.0)],
				},
			},
			# ── 배치 3 확장(2026-08-19): 웨이브 3 → 6(room_chain_expansion §3 · 목표 막4 100~130s).
			# 농성 아크: 개전 → 폭탄 압박과 저격수 → 왼쪽의 떼 두 번 → 양쪽 → 유탄병 → 재머 절정.
			# 엄폐(hp 4~6)는 유한 자원 - 후반일수록 노출 고조가 이 맵의 정체성.
			# ── 혼성 진형(2026-08-20 사용자): 같은 타입 뭉침을 스쿼드로 재편. 방패 근처(300px)
			# 정찰병은 스폰 직후 그 방패의 호위가 된다(StageWaves._assign_wave_escorts).
			{
				"trigger": "prev_clear",
				"banner":  "WAVE 3",
				"enemies": {
					# 오른쪽에서 하나가 오고, 왼쪽에서는 떼가 두 번 내려온다. 방패병은 세우지 않는다. 배전함 밑의 바리케이드에 기대서면
					# 요원이 계단 발판에서 내려설 자리가 없어, 봇이 이 방에서 쓰러진 것의 절반이 그 자리였다(2026-12-31).
					"patrol": [{"pos": Vector2(1785, 790.0), "ace": false}],
				},
			},
			{
				"trigger": "prev_half",   # 파도가 반쯤 남았을 때 위에서 협공 - 겹침 압박
				"banner":  "WAVE 4",
				"enemies": {
					# 오른쪽의 경비 둘. 호출병은 두지 않는다. 부른 조준병이 오른쪽 배전함을 끊으러 나온 요원의 곁에 나타나, 보통 봇이 쓰러진 것의 셋에 둘이 그 자리였다(2026-12-31).
					"patrol": [{"pos": Vector2(1740, 790.0), "ace": false}, {"pos": Vector2(1790, 790.0), "ace": false}],
				},
			},
			{
				"trigger": "prev_clear",
				"banner":  "WAVE 5",
				"enemies": {
					# 오른쪽에서 순찰병 하나가 오고, 그 뒤의 유탄병이 방벽 너머로 던진다.
					# 여기까지 방벽 뒤에서 버틴 요원이 처음으로 자리를 옮겨야 하는 웨이브다.
					# 오른쪽 배전함을 끊으러 나온 요원의 코앞에 나타나지 않게 셔터 앞에서 들어온다. 방패병은 세우지 않는다.
					# 배전함 밑의 바리케이드에 방패병이 기대서면 요원이 계단 발판에서 내려설 자리가 없어, 이 한 웨이브에서 방의 절반을 맞았다.
					"patrol": [{"pos": Vector2(1740, 790.0), "ace": false}],
					"grenadier": [Vector2(1840, 790.0)],
				},
			},
			{
				"trigger": "prev_clear",
				"banner":  "FINAL WAVE",
				"enemies": {
					# 양쪽 셔터에서 한꺼번에 들어온다. 오른쪽은 경비 둘이 나란히 오고, 왼쪽은 떼가 줄지어 내려온다.
					# 방 한가운데에는 세우지 않는다. 요원이 버티고 선 자리라 나타나자마자 몸이 부딪친다.
					"patrol": [{"pos": Vector2(1770, 790.0), "ace": false}, {"pos": Vector2(1840, 790.0), "elite": true}],
					"jammer": [{"pos": Vector2(1300, 790.0), "reach": 400.0}],   # 오른쪽 방벽(1180)의 바깥. 오른쪽 포탑과 가운데 추가 멎는다
				},
			},
		],
		# 폴백 enemies (waves 미인식 환경에서도 비슷한 도전이 되도록 합집합)
		"enemies": {
			"patrol": [Vector2(1690, 790.0), Vector2(1770, 790.0)],
			"bomber": [Vector2(1730, 790.0), Vector2(1810, 790.0)],
			"sniper": [Vector2(340, 502.0)],
			"shield": [Vector2(960, 790.0)],
			"drone":  [],
			"jammer": [Vector2(1300, 790.0)],
			"grenadier": [Vector2(1780, 790.0)],
		},
		"rewards": {
			# 안쪽 엄폐 뒤(안전) xp / 중앙 뒤 hp · 거점을 오래 비우지 않게 중앙 근처에.
			"gate_orbs":  [Vector2(340, 256.0), Vector2(1580, 256.0)],   # 삼단 점프로만 닿는 높이(StageRewards.GATE_UP). 저격 발판의 윗면에서 264px 위
			"xp_orbs":    [Vector2(740, 760.0), Vector2(1180, 760.0)],
			"hp_pickups": [Vector2(960, 700.0), Vector2(580, 670.0), Vector2(1340, 670.0)],      # 가운데의 위와 양쪽 계단 발판의 곁
		},
		# 떼는 늘 왼쪽 셔터 앞에, 물결의 적은 늘 오른쪽 셔터로 들어온다. 배전함 밑의 계단 발판 옆(480, 1390)에 내리면 배전함을 뜯는 요원과 몸이 부딪친다.
		# 저격수가 왼쪽에 서는 둘째 물결에는 떼가 없다.
		"rush": [
			{"wave": 0, "after": 6.0, "men": [80.0, 130.0, 180.0]},
			{"wave": 0, "after": 14.0, "men": [80.0, 130.0, 180.0, {"x": 230.0, "ace": true, "arms": "mg"}]},
			{"wave": 2, "after": 6.0, "men": [80.0, 130.0, 180.0, {"x": 230.0, "ace": true}]},
			{"wave": 2, "after": 16.0, "men": [80.0, 130.0, 180.0, {"x": 230.0, "elite": true}]},
			{"wave": 3, "after": 8.0, "men": [80.0, 130.0, 180.0, {"x": 230.0, "elite": true}]},
			{"wave": 4, "after": 6.0, "men": [80.0, 130.0, 180.0, {"x": 230.0, "elite": true}]},
			{"wave": 4, "after": 16.0, "men": [80.0, 130.0, {"x": 180.0, "ace": true, "arms": "mg"}]},
			{"wave": 5, "after": 8.0, "men": [80.0, 130.0, 180.0, {"x": 230.0, "elite": true}]},
		],
		"spikes": [],
		"arena_clear_xp": 6,   # 웨이브 3→6 확장 상향(2026-08-19)
	}
