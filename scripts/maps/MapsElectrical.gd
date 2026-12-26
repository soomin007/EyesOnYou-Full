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

# 방1 · 인입 개폐소. 아크 2기 엇갈림 · "불꽃 튀면 비켜선다"를 배우는 곳.
static func _substation_switchyard() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(2600.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(2480.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"platforms": [
			{"pos": Vector2(700, 460),  "w": 200.0},
			{"pos": Vector2(1350, 450), "w": 180.0},
			{"pos": Vector2(2000, 460), "w": 200.0},
		],
		"arc_zones": [
			{"x1": 950.0,  "x2": 1150.0, "phase": 0.0},
			{"x1": 1650.0, "x2": 1850.0, "phase": 0.5},
		],
		# 묻는 것: 저쪽은 방전 위에 서 있다. 내려갈 것인가. 경비와 방패병이 방전 구간을 밟고 서서 기다린다(절연 몸체라 멀쩡하다).
		# 아크2(1650~1850)에서 방전의 박자, 저격수의 사선, 방패병이 겹친다(압력 파일럿 2026-08-21 구도 유지).
		# 저격수는 발판의 왼쪽 끝에 세운다. 가운데(2000)에 있으면 방패병을 멀리서 상대하는 자리(1360)에 사거리(600)가 닿지 않는다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(700, 438), "face": 1},
				{"pos": Vector2(1050, 600), "face": -1, "post": true},   # 아크1 위
				{"pos": Vector2(1350, 428), "face": -1},
				{"pos": Vector2(2250, 600), "face": -1},
			],
			"sniper": [Vector2(1920, 428)],
			"shield": [{"pos": Vector2(1750, 600), "face": -1}],          # 아크2 위
		},
		"rewards": {
			"xp_orbs":    [Vector2(1410, 420.0)],   # 발판 위 경비의 등 뒤
			"hp_pickups": [],
		},
		"spikes": [],
		"no_spike_fallback": true,
		"route_lines": [
			{"x": 320.0, "about": "arc", "who": "veil", "text": "불꽃이 튀면 곧 바닥으로 전기가 흐릅니다. 그때는 발판 위로 올라가십시오.", "dur": 3.8, "topic": "arc"},
		],
	}

# 방2 · 변압기 마당(원형 계승). 아크 + 저격 + 드론 · 이 맵의 본 손맛.
static func _substation_yard() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3600.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3480.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"platforms": [
			# 변압기 뱅크 + 아크 상공 우회 2층(레벨 디자인 수칙 3·6 · 등간격 해체, 2026-08-17).
			{"pos": Vector2(620, 460),  "w": 200.0},   # 기
			{"pos": Vector2(1000, 450), "w": 150.0},
			{"pos": Vector2(1300, 340), "w": 140.0},   # 아크1 상공 우회(리스크: 드론 사선)
			{"pos": Vector2(1520, 460), "w": 200.0},
			{"pos": Vector2(2080, 440), "w": 160.0},
			{"pos": Vector2(2280, 330), "w": 130.0},   # 아크2 상공(전 · 세트피스)
			{"pos": Vector2(2520, 460), "w": 200.0},
			{"pos": Vector2(3020, 470), "w": 200.0},   # 결
		],
		# 묻는 것: 조준선과 방전 사이 어디에서 멈출 것인가. 교전 구역은 셋이다.
		#   아크1(1210~1400): 방전 위의 경비, 상공 우회 발판 위의 드론, 저격수 1520의 사선이 한 구간에 겹친다.
		#   아크2(2160~2400): 변압기 위 유탄병이 선 자리를 흔들고, 드론과 저격수 2520이 상공 발판을 노린다.
		#   골 앞: 저격수 3020 아래를 방패병이 막는다(후반이 비어 쉽다는 피드백 2026-08-10).
		"enemies": {
			"patrol": [
				{"pos": Vector2(880, 600), "face": 1},
				{"pos": Vector2(1300, 600), "range": 80.0},
				Vector2(2280, 600), Vector2(2800, 600),
			],
			"sniper": [Vector2(1520, 428), Vector2(2520, 428), Vector2(3020, 438)],
			"drone":  [Vector2(1300, 230), Vector2(2280, 235)],
			"grenadier": [{"pos": Vector2(2080, 418), "face": -1, "post": true}],
			"shield": [{"pos": Vector2(3250, 600), "face": -1}],
		},
		"rewards": {
			# 리스크-리워드 · 아크 상공 우회 발판 위(수칙 4).
			"xp_orbs":    [Vector2(1300, 310.0), Vector2(2280, 300.0)],
			"hp_pickups": [Vector2(1520, 430.0)],
		},
		"spikes": [],
		# 시그니처 · 감전 아크(§5 확산 4호, 2026-08-17): 노출 지면 구간이 주기 통전.
		# 회피 = 변압기 발판 위(수평 위협이라 위가 답 · 증기와 역방향). 순찰병이 방전 위를
		# 태연히 걷는 게 절연 캐논의 실연(환경 내성 = 방수와 같은 결).
		"arc_zones": [
			{"x1": 1210.0, "x2": 1400.0, "phase": 0.0},
			{"x1": 2160.0, "x2": 2400.0, "phase": 0.5},
		],
		"route_lines": [
		],
	}

# 방3 · 배전 제어실. 아크 3구간 밀집을 뚫고 차단기 레버를 내려야 격벽이 열린다(절정).
# 레버 y = 발판 top(440) - 22 · 상공 드론 초기 배치 금지(레버 소프트락 규칙).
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
				{"pos": Vector2(1440, 600), "face": -1, "post": true},   # 아크2 위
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
			# 40px 씩 벌려 세우면 앞만 보고 쏘는 요원이 사격 강화가 있을 때도 한 칸쯤 잃는다. 60px 이면 하나씩 나와서 반 칸도 잃지 않는다
			"guards": [
				{"act": 1, "pos": Vector2(2490, 600), "face": -1, "post": true, "lantern": true},
				{"act": 1, "pos": Vector2(2530, 600), "face": -1, "post": true},
				{"act": 1, "pos": Vector2(2570, 600), "face": -1, "post": true},
			],
			"crew": [2, 1],
			"tough": 3,
		},
		"rewards": {
			"xp_orbs":    [Vector2(1150, 398.0), Vector2(2140, 410.0)],
			"hp_pickups": [Vector2(1440, 570.0)],   # 방전이 흐르는 바닥 한가운데, 경비의 발밑
		},
		"spikes": [],
		"no_spike_fallback": true,
		"route_lines": [
			{"x": 760.0, "about": "lever", "who": "veil", "text": "배전실 문이 닫혀 있습니다. 위 발판의 차단기를 내리면 열립니다.", "dur": 3.4, "hint": 5.0},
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
		# 마당 가운데의 기둥에 선 포탑. 왼쪽과 오른쪽의 저격수를 다 겨눈다. 이어받은 다음에도 안테나가 신호를 보내는 동안에는 VEIL 이 놓친다.
		"boxes": [
			{"what": "gun", "at": Vector2(1450, 336), "box": Vector2(1450, 556), "stand": 600.0, "look": PI,
				"feed": [Vector2(3260, 617), Vector2(1481, 617), Vector2(1481, 512)], "low": true, "grips": [1, 2],
				"crowd": [["patrol", Vector2(1240, 600), {"face": 1}, 1.0], ["patrol", Vector2(1770, 600), {"face": -1}, 1.5]]},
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
			"patrol": [
				{"pos": Vector2(640, 438), "face": 1},
				{"pos": Vector2(850, 600), "face": -1},
				{"pos": Vector2(2350, 600), "face": -1},
			],
			"sniper": [Vector2(1050, 498.0), Vector2(1900, 438.0)],
			"drone":  [Vector2(1330, 215.0)],
			"grenadier": [{"pos": Vector2(2600, 448), "face": -1, "post": true}],
		},
		"rewards": {
			"xp_orbs":    [Vector2(1050, 490.0), Vector2(2600, 440.0)],
			"hp_pickups": [],
		},
		"spikes": [],
		"no_spike_fallback": true,
		"route_lines": [
			{"x": 300.0, "who": "veil", "text": "안테나가 신호를 보낼 때마다 제 표시가 흐려집니다. 그때는 표시 말고 눈으로 보십시오.", "dur": 4.0, "topic": "antenna"},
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
				{"act": 1, "pos": Vector2(1705.0, 600.0), "face": -1, "post": true, "lantern": true},
				{"act": 1, "pos": Vector2(2100.0, 418.0), "face": 1, "post": true},
				# ③ 등불 밑에 선 하나는 빛 덕분에 보인다. 장치 너머의 셋은 장치가 가려서, 부수기 전에는 안 보인다.
				{"act": 2, "pos": Vector2(2622.0, 600.0), "face": -1, "post": true},
				{"act": 2, "pos": Vector2(3130.0, 600.0), "face": -1, "post": true},
				{"act": 2, "pos": Vector2(3186.0, 418.0), "face": -1, "post": true},
				{"act": 2, "pos": Vector2(3210.0, 600.0), "face": -1, "post": true},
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
		# 송신탑이 켜져 있는 동안에는 접속함을 끊어도 VEIL 의 빛이 닿지 않아 포탑이 멎기만 한다. 차단기를 내리면 끊어 둔 포탑이 모두 VEIL 의 것이 된다.
		# 둘째 포탑은 잠긴 문 앞에서 차단기의 발판까지 지킨다. 문이 열리는 순간 증원이 문 너머와 등 뒤로 줄을 타고 내려오고, 하늘빛이 된 포탑이 길을 연다.
		"boxes": [
			{"what": "gun", "at": Vector2(1160, 336), "box": Vector2(1160, 556), "stand": 600.0, "look": PI,
				"feed": [Vector2(3260, 617), Vector2(1191, 617), Vector2(1191, 512)], "low": true, "grips": [1, 2]},
			{"what": "gun", "at": Vector2(2520, 336), "box": Vector2(2520, 556), "stand": 600.0, "look": PI, "crowd": [
				["patrol", Vector2(2790, 600), {"face": -1, "post": true}, 0.1], ["patrol", Vector2(2150, 600), {"face": 1, "hunt": true}, 0.4],
				["shield", Vector2(2960, 600), {"face": -1}, 0.7], ["patrol", Vector2(2060, 600), {"face": 1, "hunt": true}, 1.1]],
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
				{"pos": Vector2(900, 600), "face": -1},
				{"pos": Vector2(1700, 600), "face": -1},
				{"pos": Vector2(2480, 600), "face": -1},
			],
			"sniper": [Vector2(1500, 428.0)],
			"drone":  [Vector2(700, 240.0)],
			"bomber": [{"pos": Vector2(2100, 600), "face": -1}],
		},
		# 비틀기: 폭탄병과 문 앞의 경비를 보는 동안 등 뒤에서 둘이 들어온다. 레버 발판으로 뛰면 높이와 표시를 함께 얻는다.
		"ambushes": [{"x": 1960.0, "enemies": {"patrol": [Vector2(1660, 600), Vector2(1580, 600)]}}],
		"rewards": {
			"xp_orbs":    [Vector2(1500, 410.0)],
			"hp_pickups": [],
		},
		"spikes": [],
		"no_spike_fallback": true,
		"route_lines": [
			{"x": 1250.0, "about": "lever", "who": "veil", "text": "앞에 있는 차단기를 내리면 송신이 멎고, 잠긴 문도 같이 열립니다.", "dur": 3.8, "hint": 5.0},
		],
	}
