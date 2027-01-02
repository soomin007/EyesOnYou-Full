class_name MapsElectrical
extends RefCounted

# 전기와 통신 계열 맵의 배치 자료. 변전소, 통신 중계소.
# 게임은 이 파일을 직접 부르지 않고 MapData.get_layout 으로 읽는다. 사전의 키 뜻과 맵을 새로 넣는 순서는
# scripts/MapData.gd 머리말에 있다.

# ─── 15. 변전소 (HORIZONTAL, 막2) · 옥외 변전 설비. 저격 노출 + 드론 압박 ──
# server_hall 계열(드론+저격 통과형)의 막2 변형. 변압기 뱅크 위에 저격 거치, 머리 위 드론.
# 엄폐(변압기 발판)로 사선 끊으며 빠지는 노출 전투 맵.
# 변전소 · 방 체인 3방(2026-08-18 배치 2 · 막2~3 미확산 우선): 전력 흐름 그대로
# 인입 개폐소(아크 학습) → 변압기 마당(원형 계승 · 본 손맛) → 배전 제어실(아크 밀집 +
# 차단기 레버 관문 = 절정). 목표 합산 90~120s.
static func _substation() -> Dictionary:
	return {"segments": [_substation_switchyard(), _substation_yard(), _substation_control()]}

# 방1, 인입 개폐소. 배전함 하나가 전기 구역 둘을 거느린다. 배전함에 손을 대면 바닥의 전기가 우리 편이 된다는 것을 여기서 배운다.
static func _substation_switchyard() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(2600.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(2480.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"devices": ["link"],
		# 끊고 나면 하나는 하늘빛 구역 위로, 하나는 그 너머로 줄을 타고 내려온다. 적이 밟으면 흐른다는 것을 이때 본다.
		"boxes": [
			{"what": "spark", "box": Vector2(840, 512), "zones": [0, 1],
				"won": ["cut_spark", "하늘색 바닥은 밟고 지나가세요. 전기는 경비한테만 흘릴게요.", 2.6],
				"crowd": [["patrol", Vector2(1110, 600), {"face": -1, "ace": false}, 1.2], ["patrol", Vector2(1230, 600), {"face": -1, "ace": false}, 1.9]]},
		],
		"platforms": [
			{"pos": Vector2(700, 460),  "w": 200.0},
			{"pos": Vector2(1350, 450), "w": 180.0},
			{"pos": Vector2(2000, 460), "w": 200.0},
		],
		"arc_zones": [
			{"x1": 950.0,  "x2": 1150.0, "phase": 0.0},
			{"x1": 1650.0, "x2": 1850.0, "phase": 0.5},
		],
		# 묻는 것: 전기가 흐르는 바닥을 뛰어넘을 것인가, 빼앗아서 쓸 것인가. 경비는 저마다 구역의 가장자리에 서 있다. 옛 VEIL 의 전기에는 저희도 감전되므로 한가운데에는 서지 않는다.
		# 둘째 구역의 방패병은 앞에서 쏘아도 막지만, 전기에 닿으면 방패를 떨어뜨린다.
		# 저격수는 발판의 오른쪽 끝에 세운다. 사거리(600)가 1460 까지라 둘째 구역을 건널 때부터 겨눈다. 왼쪽 끝(1920)에 세우면 방패병과 경비를 상대하는 내내 조준선 안에 있게 된다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(925, 600), "face": 1, "post": true, "ace": false},
				{"pos": Vector2(1180, 600), "face": -1, "post": true, "ace": false},
				{"pos": Vector2(1615, 600), "face": -1, "post": true, "ace": false},
				{"pos": Vector2(2250, 600), "face": -1, "ace": false},      # 조준병이면 앞의 저격수, 방패병과 함께 겨눈다
			],
			"sniper": [Vector2(2060, 428)],
			"shield": [{"pos": Vector2(1885, 600), "face": -1}],
		},
		"rewards": {
			"xp_orbs":    [Vector2(1410, 420.0)],
			"hp_pickups": [Vector2(1270, 570.0)],   # 저격수의 사거리(1460~)에 들기 앞
		},
		# 배전함 앞의 싸움(925~1230)과 저격수의 사거리(1460~2060)에는 떼를 부르지 않는다
		"rush": [
			{"x": 400.0, "men": [{"x": 640.0, "ace": true, "arms": "mg"}, 690.0, 740.0]},
			{"x": 1875.0, "men": [2330.0, 2380.0, {"x": 2430.0, "ace": true}]},      # 출구에서 600px 앞이다. 이보다 늦으면 내려서기 전에 요원이 나간다
		],
		"spikes": [],
		"no_spike_fallback": true,
	}

# 방2, 변압기 마당. 배전함 둘이 구역을 둘씩 거느리고, 구역마다 저격수의 둥지로 올라가는 쇠 받침이 하나씩 물려 있다.
static func _substation_yard() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3600.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3480.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"devices": ["link"],
		# 배전함은 둘 다 변압기 발판과 같은 높이에 있다. 발판에 올라서거나 두 번 뛰어서 쏜다. 그 자리는 저격수가 보는 자리이기도 하다.
		# 이어받은 전기가 받침을 타고 올라 그 저격수를 친다. 마지막 저격수(3020)에게는 받침이 없다. 그와 방패병은 요원의 몫이다.
		"boxes": [
			{"what": "spark", "box": Vector2(1130, 372), "zones": [{"x": 850.0, "w": 150.0}, 0], "legs": [[1, 1436.0, Vector2(1520, 460)]],
				"crowd": [["patrol", Vector2(1395, 600), {"face": -1, "ace": false}, 1.6]]},
			{"what": "spark", "box": Vector2(1860, 460), "zones": [1, {"x": 2770.0, "w": 170.0}], "legs": [[0, 2436.0, Vector2(2520, 460)]],
				"crowd": [["patrol", Vector2(2188, 600), {"face": -1, "ace": false}, 1.8]]},
		],
		"platforms": [
			# 변압기 뱅크 + 아크 상공 우회 2층(레벨 디자인 수칙 3·6 · 등간격 해체, 2026-08-17).
			{"pos": Vector2(620, 460),  "w": 200.0},   # 기
			{"pos": Vector2(1000, 450), "w": 150.0},
			{"pos": Vector2(1300, 340), "w": 140.0},   # 아크1 상공 우회(리스크: 드론 사선)
			{"pos": Vector2(1520, 460), "w": 200.0},
			{"pos": Vector2(2080, 456), "w": 160.0},   # 건너편 저격수(2520)의 발판과 높이를 맞춘다. 20px 높았을 때는 요원의 총알이 저격수의 머리 위로 지나갔다
			{"pos": Vector2(2280, 330), "w": 130.0},   # 아크2 상공(전 · 세트피스)
			{"pos": Vector2(2520, 460), "w": 200.0},
			{"pos": Vector2(3020, 470), "w": 200.0},   # 결
		],
		# 묻는 것: 저격수의 조준선 속으로 올라가 배전함을 쏠 것인가. 구역은 넷이고 경비는 저마다 그 가장자리에 서 있다.
		#   앞의 배전함(1130): 첫 구역 너머의 경비, 아크1 양쪽의 경비 둘, 둥지의 저격수 1520. 위의 발판(1300)으로 올라가면 저격수와 높이가 어긋난다.
		#   뒤의 배전함(1860): 변압기 위의 유탄병이 쏠 자리를 흔든다. 아크2 너머의 경비와 저격수 2520, 그다음 구역의 경비.
		#   골 앞: 저격수 3020 아래를 방패병이 막는다. 물러서면 방패병이 마지막 구역(2685~2855)을 밟고 따라온다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(965, 600), "face": -1, "post": true, "ace": false},
				{"pos": Vector2(1180, 600), "face": -1, "post": true, "ace": false},
				{"pos": Vector2(1440, 600), "face": -1, "post": true},
				{"pos": Vector2(2440, 600), "face": -1, "post": true},
				{"pos": Vector2(2890, 600), "face": -1, "post": true},
			],
			"sniper": [Vector2(1520, 428), Vector2(2520, 428), Vector2(3020, 438)],      # 저격수가 셋인 방이라 드론은 두지 않는다. 드론을 보느라 발판(2080)에 선 채 저격수에게 맞는 일이 가장 많았다
			"grenadier": [{"pos": Vector2(2020, 434), "face": -1, "post": true}],
			"shield": [{"pos": Vector2(3250, 600), "face": -1}],
		},
		"rewards": {
			# 리스크-리워드 · 아크 상공 우회 발판 위(수칙 4).
			"gate_orbs":  [Vector2(3000, 194.0), Vector2(3040, 194.0)],   # 삼단 점프로만 닿는 높이(StageRewards.GATE_UP)
			"xp_orbs":    [Vector2(1300, 310.0), Vector2(2280, 300.0)],
			"hp_pickups": [Vector2(1520, 430.0), Vector2(2080, 424.0), Vector2(2630, 570.0)],      # 둘째는 저격수와 마주 서는 발판의 위
		},
		"rush": [
			{"x": 380.0, "men": [625.0, 675.0]},                 # 첫 저격수의 사거리(920~)에 들기 앞
			{"x": 1500.0, "men": [1720.0, 1760.0, {"x": 1800.0, "ace": true}]},      # 첫 저격수의 발밑에 들어선 다음에 부른다
		],
		"spikes": [],
		"arc_zones": [
			{"x1": 1210.0, "x2": 1400.0, "phase": 0.0},
			{"x1": 2160.0, "x2": 2400.0, "phase": 0.5},
		],
	}

# 방3, 배전 제어실. 전기 구역 셋을 지나 차단기의 레버를 내려야 문이 열린다(절정).
# 레버의 y 는 발판의 윗면에서 22 위이고, 그 위에는 드론을 처음부터 두지 않는다(레버 소프트락 규칙).
static func _substation_control() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(2800.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(2680.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		# 레버가 곧 이 방의 전기다. 당기면 방전이 멎고 불이 모두 꺼지면서, 전기로 잠겨 있던 문이 열린다(scripts/stage/StageDark.gd).
		# 문의 전선은 레버가 아니라 천장에서 내려온 케이블 묶음에서 갈라져 나온다.
		"devices": ["link"],
		# 케이블을 끊어 두었으면 차단기를 내린 뒤에도 구역 셋은 VEIL 의 것이라 하늘빛으로 남는다. 차단기를 살피러 오는 경비가 둘째 구역을 건너다 감전된다.
		# 끊지 않았으면 차단기를 내리는 순간 전기도 함께 죽는다.
		"boxes": [{"what": "spark", "box": Vector2(840, 512), "zones": [0, 1, 2],
			"crowd": [["patrol", Vector2(740, 600), {"face": -1, "ace": false}, 1.4], ["patrol", Vector2(1010, 600), {"face": -1, "ace": false}, 2.2]]}],
		"mid_gate": {"x": 2440.0, "mode": "lever", "lever": Vector2(1150.0, 428.0), "own_hint": true, "wire": [Vector2(2296.0, 372.0), Vector2(2400.0, 372.0)]},
		"lights": "lever",
		"platforms": [
			{"pos": Vector2(620, 460),  "w": 180.0},
			{"pos": Vector2(1150, 450), "w": 170.0},   # 차단기 레버 자리(두 번 뛰면 바로 오른다)
			{"pos": Vector2(1700, 460), "w": 170.0},
			{"pos": Vector2(2140, 440), "w": 150.0},
		],
		"arc_zones": [
			{"x1": 480.0,  "x2": 700.0,  "phase": 0.0},
			{"x1": 1320.0, "x2": 1560.0, "phase": 0.4},
			{"x1": 1880.0, "x2": 2080.0, "phase": 0.8},
		],
		# 묻는 것: 어둠을 어떻게 쓸 것인가. 차단기까지는 저격수 1700의 사선이 레버 발판을 덮는다(거리 550, 발판의 왼쪽 끝만 사거리 밖이다).
		# 차단기를 내리면 적은 코앞만 보고 요원은 VEIL 이 그린 윤곽으로 본다. 여기부터 셋을 차례로 묻는다. 혼자 살피러 온 하나, 나란히 오는 둘, 자리를 지키는 셋.
		# 레버 위에 드론을 처음부터 두지 않는다(소프트락 규칙).
		"enemies": {
			"patrol": [
				Vector2(950, 600),
				{"pos": Vector2(1590, 600), "face": -1, "post": true},   # 둘째 구역의 가장자리. 차단기를 살피러 올 때 그 구역을 건넌다
				{"pos": Vector2(1960, 600), "face": 1},
				{"pos": Vector2(2250, 600), "face": -1},
			],
			"sniper": [Vector2(1700, 428)],
			"drone":  [Vector2(900, 240)],
		},
		# 차단기를 내린 다음부터는 어두운 방이다(NightBreaker). 그때까지 살아 있던 적이 그대로 이 방의 경비가 되고, 하나씩 손전등을 켜고 차단기를 살피러 온다.
		"night": {
			"from": "lever",
			"lure": Vector2(1150, 600),
			"acts": [
				{"x": 0.0, "start": Vector2(1150, 438)},           # 쓰러지면 이미 내린 차단기 앞에 다시 선다
				{"x": 2060.0, "start": Vector2(2140, 428)},        # 열린 문 앞. 그 앞의 발판 위에 다시 선다
			],
			# 배전실에서 나온 셋. 차단기를 살피러 가지 않고 열린 문을 지킨다. 소리로 불러내거나 그 위로 뛰어넘는다.
			# 40px 씩 벌려 세우면 앞만 보고 쏘는 요원이 속사를 익혔을 때도 한 칸쯤 잃는다. 60px 이면 하나씩 나와서 반 칸도 잃지 않는다
			"guards": [
				{"act": 1, "pos": Vector2(2490, 600), "face": -1, "post": true},
				{"act": 1, "pos": Vector2(2530, 600), "face": -1, "post": true},
				{"act": 1, "pos": Vector2(2570, 600), "face": -1, "post": true},
			],
			"crew": [2, 1],
			"tough": 3,
		},
		"rewards": {
			"xp_orbs":    [Vector2(1150, 398.0), Vector2(2140, 410.0)],
			"hp_pickups": [Vector2(1180, 570.0), Vector2(1440, 570.0)],   # 차단기 밑과, 방전이 흐르는 바닥 한가운데
		},
		"spikes": [],
		"no_spike_fallback": true,
		"route_lines": [
			{"x": 760.0, "about": "lever", "who": "veil", "text": "위쪽에 있는 차단기를 내려야 문이 열립니다.", "dur": 3.4, "hint": 5.0},
		],
	}

# ─── 19. 통신 중계소 (HORIZONTAL, 막4 s10~12) · 간섭 펄스 + 저격·드론 복합 ──
# 방 체인 3방(2026-08-19 배치 3 · room_chain_expansion §3). 시그니처 = 전파 간섭 펄스
# (Interference · 무해): 주기적으로 VEIL 마커·위협 콜이 잠깐 흐려진다. 재머(국소·상시·파괴
# 가능)의 시간판 · 전역이지만 지나간다. map_identity_rework §8 △ 보강을 막4 맥락으로 재정의
# (문서의 "막2 무해 펄스" 스케치는 현 배치 s10~12에 맞춰 승격). 정찰 보상(recon)은 관통.
# 리듬: 방1 학습(12s 주기) → 방2 불이 꺼진 중계 홀(방해 장치 셋, 펄스 없음) → 방3 절정(7s + 송신 차단기
# 레버 = 간섭 종료 페이오프).
static func _relay_station() -> Dictionary:
	return {"segments": [_relay_yard(), _relay_hall(), _relay_mast()]}

# 방1 · 안테나 마당(옥외). 간섭 펄스 학습 · 12s 주기, VEIL이 첫 줄로 규칙을 알려준다.
# 기단 2개(랜드마크) + 저단차 정비 단 + 후반 포켓(수칙: 등간격 메트로놈 해체).
static func _relay_yard() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3200.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3080.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"interference": {"period": 12.0, "blur": 2.2},
		"devices": ["link"],
		# 마당 가운데의 기둥에 선 포탑. 왼쪽 기단에 올라선 요원과 오른쪽의 저격수를 다 겨눈다. 이어받은 다음에도 안테나가 신호를 보내는 동안에는 VEIL 이 놓친다.
		"boxes": [
			{"what": "gun", "at": Vector2(1450, 336), "box": Vector2(1450, 522), "stand": 600.0, "look": PI,
				"feed": [Vector2(3260, 617), Vector2(1481, 617), Vector2(1481, 512)], "low": true, "grips": [1, 2],
				"crowd": [["patrol", Vector2(1240, 600), {"face": 1, "ace": false}, 1.0], ["patrol", Vector2(1770, 600), {"face": -1, "ace": false}, 1.5]]},
		],
		"platforms": [
			{"pos": Vector2(620, 460),  "w": 220.0},   # 안테나 기단 A(랜드마크·저격)
			{"pos": Vector2(1050, 520), "w": 150.0},   # 저단차 정비 단
			{"pos": Vector2(1650, 530), "w": 110.0},   # 발디딤
			{"pos": Vector2(1900, 450), "w": 200.0},   # 안테나 기단 B(저격)
			{"pos": Vector2(2600, 470), "w": 180.0},   # 후반 포켓
		],
		# 묻는 것: 표시가 흐려지는 동안 무엇을 기억할 것인가. 간섭이 오기 전에 누가 어디 있는지 보아 두어야 한다.
		"enemies": {
			"patrol": [],
			"drone":  [Vector2(1400, 215.0)],      # 요원이 700에 오면 깬다. 앞의 떼 두 줄을 치운 다음이고, 포탑이 닿기(850) 전이다
			"sniper": [Vector2(1980, 438.0)],      # 발판의 먼 쪽 끝. 이 방에 처음부터 서 있는 적은 이 하나와 앞의 드론이고, 나머지는 줄을 타고 내려온다. 막 4에서는 하트 하나가 잠겨 있어 두 번만 맞아도 쓰러진다
		},
		"rewards": {
			"gate_orbs":  [Vector2(1920, 174.0), Vector2(1960, 174.0)],   # 삼단 점프로만 닿는 높이(StageRewards.GATE_UP)
			"xp_orbs":    [Vector2(1050, 490.0), Vector2(2600, 440.0)],
			"hp_pickups": [Vector2(960, 570.0), Vector2(2130, 570.0)],
		},
		# 떼는 드론이 깨기 전의 앞쪽 바닥과, 저격수(1380~2580)를 지난 뒤쪽 바닥에 내려온다. 드론과 떼가 겹치면 하트 둘로는 버티지 못한다.
		# 둘째 줄부터는 로봇이 맨 앞에서 총알을 받고, 나머지는 로봇의 뒤와 발판 위와 요원의 등 뒤로 나뉜다. 마지막 줄은 요원이 달려 나가기 전에 내려서도록 출구에서 680px 앞에서 부른다.
		"rush": [
			{"x": 170.0, "men": [600.0, 765.0, 808.0]},
			{"x": 420.0, "men": [{"x": 850.0, "elite": true}, 895.0, 190.0]},
			{"x": 2080.0, "men": [{"x": 2305.0, "elite": true}, 2350.0, 2395.0, 1860.0, 1820.0]},
			{"x": 2250.0, "men": [{"x": 2800.0, "ace": true, "arms": "mg"}, 2845.0, 2600.0, 2545.0, 1910.0]},
			{"x": 2400.0, "men": [{"x": 2820.0, "elite": true}, 2865.0, 2910.0, 2175.0]},
		],
		"spikes": [],
		"no_spike_fallback": true,
		"route_lines": [
			{"x": 300.0, "who": "veil", "text": "안테나가 신호를 보낼 때마다 제 표시가 흐려져요. 그때는 직접 보고 움직이세요.", "dur": 4.0, "topic": "antenna"},
		],
	}

# 방2, 중계 홀(실내). 불이 꺼진 방이다(StageNight, docs/design/dark_rooms.md 의 통신 중계소 절).
# 묻는 것: VEIL 이 끊기는 자리를 어떻게 건널 것인가. 방해 장치의 340px 안에서는 윤곽도 조준도 없고, 붙어서 부수면 곧바로 다 돌아온다.
# 장치가 가려 둔 경비는 밖에서도 보이지 않다가 그 순간 한꺼번에 드러나고, 다음 한 발은 VEIL 이 셋까지 겨눈다(NightJam).
# 다른 두 칸에 있는 간섭 펄스는 여기에 두지 않는다. 어두운 방에서는 그치기를 기다리게 할 뿐이다.
static func _relay_hall() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3400.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3280.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		# 낮은 함(윗면 508)에서 캐비닛 위(윗면 418)로 한 번씩 뛰어오른다. 바닥과 캐비닛 위가 모두 길이다.
		"platforms": [
			{"pos": Vector2(350, 520), "w": 120.0},
			{"pos": Vector2(640, 430), "w": 260.0},    # ① 끝에서 달려 내려오면 장치를 넘어 뒤에 선 경비의 등 뒤로 붙는다
			{"pos": Vector2(1070, 520), "w": 120.0},
			{"pos": Vector2(1370, 520), "w": 120.0},
			{"pos": Vector2(1610, 430), "w": 280.0},   # ② 장치를 지키는 둘의 위. 다음 캐비닛과의 틈으로 내려서면 장치의 등 뒤다
			{"pos": Vector2(2080, 430), "w": 420.0},
			{"pos": Vector2(2400, 520), "w": 120.0},   # 앞의 캐비닛 끝에서 달려 내려오면 여기를 딛는다
			{"pos": Vector2(2575, 430), "w": 190.0},   # ③ 등불 위. 끝에서 달려 내려오면 상자를 딛고 장치 앞에 선다
			{"pos": Vector2(3200, 430), "w": 60.0},    # 문 옆에 선 좁은 함. 문 위의 표지와 겹치지 않는다
		],
		# 어깨보다 높은 상자. 장치와 그 둘레의 경비를 멀리서 쏘아 치울 수 없게 가린다. 뛰어서 넘거나 딛고 넘는다.
		"hurdles": [{"x": 442.0, "w": 64.0, "h": 64.0}, {"x": 1462.0, "w": 64.0, "h": 64.0}, {"x": 2250.0, "w": 64.0, "h": 64.0}, {"x": 2782.0, "w": 64.0, "h": 64.0}],
		"enemies": {},
		"night": {
			"acts": [
				{"x": 0.0,    "start": Vector2(140.0, 600.0)},
				{"x": 1180.0, "start": Vector2(1230.0, 600.0)},
				{"x": 2310.0, "start": Vector2(2340.0, 600.0)},
			],
			"crew": [2, 2, 2],
			"tough": 5,
			"jammer": [
				{"act": 0, "pos": Vector2(820.0, 600.0), "reach": 340.0},
				{"act": 1, "pos": Vector2(1780.0, 600.0), "reach": 380.0},
				{"act": 2, "pos": Vector2(2970.0, 600.0), "reach": 340.0},
			],
			"lamps": [
				{"act": 2, "pos": Vector2(2570.0, 452.0), "reach": 110.0, "foot": 600.0},
			],
			"guards": [
				# ① 장치 앞에 등을 보인 하나, 장치 뒤에 등을 보인 둘. 부수고 나서야 둘이 보인다.
				{"act": 0, "pos": Vector2(700.0, 600.0), "face": 1, "post": true},
				{"act": 0, "pos": Vector2(965.0, 600.0), "face": 1, "post": true},
				{"act": 0, "pos": Vector2(1030.0, 508.0), "face": 1, "post": true},
				# ② 장치 옆에서 마주 보고 선 둘. 하나가 켜 둔 손전등에 다른 하나의 등이 보인다. 건너편 캐비닛에는 등을 보인 하나가 구슬을 지킨다.
				{"act": 1, "pos": Vector2(1625.0, 600.0), "face": 1, "post": true},
				{"act": 1, "pos": Vector2(1705.0, 600.0), "face": -1, "post": true},
				{"act": 1, "pos": Vector2(2100.0, 418.0), "face": 1, "post": true},
				# ③ 등불 밑에 선 하나는 빛 덕분에 보인다. 장치 너머의 셋은 장치가 가려서, 부수기 전에는 손전등의 빛만 보인다.
				#    셋의 빛은 장치에 붙어 선 요원(x 2945)에게 닿지 않는다
				{"act": 2, "pos": Vector2(2622.0, 600.0), "face": -1, "post": true},
				{"act": 2, "pos": Vector2(3200.0, 600.0), "face": -1, "post": true},
				{"act": 2, "pos": Vector2(3186.0, 418.0), "face": -1, "post": true},
				{"act": 2, "pos": Vector2(3262.0, 600.0), "face": -1, "post": true},
			],
		},
		"rewards": {
			"xp_orbs":    [Vector2(2190, 390.0), Vector2(2215, 390.0)],
			"hp_pickups": [Vector2(1835, 570.0)],
		},
		"spikes": [],
		"no_spike_fallback": true,
	}

# 방3 · 송신탑 기단(절정). 펄스 7s 최고조 + 송신 차단기 레버 = 간섭 종료 + 문 개방
# (기믹과 관문의 서사 결합). 레버 발판 Δ160 이하 + 상공 드론 금지(배치 1 교훈).
static func _relay_mast() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3200.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3080.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"interference": {"period": 7.0, "blur": 2.8, "lever_stops": true},
		"devices": ["link"],
		# 송신탑이 켜져 있는 동안에는 배전함을 끊어도 VEIL 의 빛이 닿지 않아 포탑이 멎기만 한다. 차단기를 내리면 끊어 둔 포탑이 모두 VEIL 의 것이 된다.
		# 둘째 포탑은 잠긴 문 앞에서 차단기의 발판까지 지킨다. 문이 열리는 순간 문 너머에 서 있던 무리가 쏟아져 나오고, 등 뒤로는 둘이 줄을 타고 내려온다. 하늘빛이 된 포탑이 길을 연다.
		"boxes": [
			{"what": "gun", "at": Vector2(1160, 336), "box": Vector2(1160, 512), "stand": 600.0, "look": PI,
				"feed": [Vector2(3260, 617), Vector2(1191, 617), Vector2(1191, 512)], "low": true, "grips": [1, 2]},
			{"what": "gun", "at": Vector2(2520, 336), "box": Vector2(2520, 512), "stand": 600.0, "look": PI, "crowd": [
				["patrol", Vector2(2150, 600), {"face": 1, "hunt": true, "ace": false}, 0.1], ["patrol", Vector2(2060, 600), {"face": 1, "hunt": true, "ace": false}, 0.5]],
				"feed": [Vector2(3260, 617), Vector2(2551, 617), Vector2(2551, 512)], "low": true, "grips": [1, 2]},
		],
		"mid_gate": {"x": 2620.0, "mode": "lever", "lever": Vector2(2340.0, 418.0), "own_hint": true},
		"platforms": [
			{"pos": Vector2(600, 470),  "w": 180.0},
			{"pos": Vector2(1500, 440), "w": 200.0},
			{"pos": Vector2(1950, 520), "w": 130.0},
			{"pos": Vector2(2340, 440), "w": 160.0},   # 송신 차단기 레버 발판(Δ160)
			{"pos": Vector2(2900, 470), "w": 160.0},   # 문 뒤 출구 구간
		],
		# 묻는 것: 간섭을 먼저 끌 것인가, 적을 먼저 끊을 것인가. 레버(2340)를 당기면 표시가 돌아오지만 가는 길이 막혀 있다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(566, 600), "face": 1, "post": true, "ace": false},   # 등을 보이고 있다. 문 앞은 둘째 포탑이 혼자 지킨다
				{"pos": Vector2(2990, 600), "face": -1, "post": true, "elite": true},   # 출구 앞을 지킨다. 문 너머의 무리를 지나쳐 달려도 이 로봇과는 마주친다
			],
			"sniper": [Vector2(1580, 428.0)],      # 발판의 먼 쪽 끝
			"bomber": [{"pos": Vector2(2100, 600), "face": -1}],
		},
		# 비틀기: 폭탄병과 문 앞의 포탑을 보는 동안 등 뒤에서 둘이 들어온다. 레버 발판으로 뛰면 높이와 표시를 함께 얻는다.
		"ambushes": [{"x": 1960.0, "enemies": {"patrol": [{"pos": Vector2(1660, 600), "ace": false}, {"pos": Vector2(1580, 600), "ace": false}]}}],
		"rewards": {
			"xp_orbs":    [Vector2(1500, 410.0)],
			"hp_pickups": [Vector2(1050, 570.0), Vector2(2240, 570.0)],
		},
		# 떼의 첫 줄은 첫 포탑이 닿기 전(560)에 맞는 자리이고, 둘째 줄은 저격수의 등 뒤에 있는 트인 바닥이다. 둘 다 로봇이 맨 앞에서 총알을 받고 나머지가 뒤와 발판으로 나뉘어 온다.
		# 마지막 무리는 닫힌 문 너머에 처음부터 서 있다. 문을 나선 다음에 줄을 타고 내려오게 했더니, 내려서기도 전에 요원이 방을 나갔다(2026-12-31).
		"rush": [
			{"x": 380.0, "men": [{"x": 815.0, "elite": true, "arms": "mg"}, 860.0, 905.0, 640.0, 150.0]},
			{"x": 1440.0, "men": [{"x": 1720.0, "elite": true}, 1765.0, 1810.0, 1210.0, 1110.0]},
			{"x": 2620.0, "door": true, "men": [{"x": 2690.0, "elite": true}, 2736.0, 2782.0, {"x": 2828.0, "tough": true}]},
		],
		"spikes": [],
		"no_spike_fallback": true,
		"route_lines": [
			{"x": 1250.0, "about": "lever", "who": "veil", "text": "앞에 차단기가 있어요. 내리면 신호도 멎고 문도 열립니다.", "dur": 3.8, "hint": 5.0},
		],
	}
