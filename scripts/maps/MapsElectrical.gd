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
		"ambience":     "substation_switchyard",
		"indoor_env":   "electrical",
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
			{"x": 320.0, "who": "veil", "text": "바닥 전선이 살아 있습니다. 불꽃이 튀면 곧 방전됩니다. 발판 위로 피하십시오.", "dur": 3.8},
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
		"ambience":     "substation_yard",
		"indoor_env":   "electrical",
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
			{"x": 1150.0, "who": "veil", "text": "경비 유닛은 절연 몸체입니다. 방전 위를 태연히 걷더라도, 요원은 따라 하지 마십시오.", "dur": 3.8},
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
		"ambience":     "substation_control",
		"indoor_env":   "electrical",
		"mid_gate": {"x": 2440.0, "mode": "lever", "lever": Vector2(2140.0, 418.0), "own_hint": true},
		"platforms": [
			{"pos": Vector2(620, 460),  "w": 180.0},
			{"pos": Vector2(1150, 450), "w": 170.0},
			{"pos": Vector2(1700, 460), "w": 170.0},
			{"pos": Vector2(2140, 440), "w": 150.0},   # 차단기 레버 자리(Δ160 · 더블점프 직행)
		],
		"arc_zones": [
			{"x1": 480.0,  "x2": 700.0,  "phase": 0.0},
			{"x1": 1320.0, "x2": 1560.0, "phase": 0.4},
			{"x1": 1880.0, "x2": 2080.0, "phase": 0.8},
		],
		# 묻는 것: 차단기를 내릴 박자는 언제인가. 저격수 1700의 사선이 레버 발판을 덮고(거리 440), 순찰 2250이 레버 아래를 오간다.
		# 레버 앞에서 멈칫하는 사이 뒤에서 폭탄병이 온다. 레버 상공에 드론을 처음부터 두지 않는다(소프트락 규칙).
		"enemies": {
			"patrol": [
				Vector2(950, 600),
				{"pos": Vector2(1440, 600), "face": -1, "post": true},   # 아크2 위
				{"pos": Vector2(2250, 600), "face": -1},
			],
			"sniper": [Vector2(1700, 428)],
			"drone":  [Vector2(900, 240)],
		},
		"ambushes": [{"x": 2080.0, "enemies": {"bomber": [Vector2(1780, 600)]}}],
		"rewards": {
			"xp_orbs":    [Vector2(1150, 420.0), Vector2(2140, 388.0)],
			"hp_pickups": [Vector2(1440, 570.0)],   # 방전이 흐르는 바닥 한가운데, 경비의 발밑
		},
		"spikes": [],
		"no_spike_fallback": true,
		"route_lines": [
			{"x": 1500.0, "who": "veil", "text": "배전실 문이 닫혀 있습니다. 위 발판의 차단기를 내리면 열립니다.", "dur": 3.4},
		],
	}

# ─── 19. 통신 중계소 (HORIZONTAL, 막4 s10~12) · 간섭 펄스 + 저격·드론 복합 ──
# 방 체인 3방(2026-08-19 배치 3 · room_chain_expansion §3). 시그니처 = 전파 간섭 펄스
# (Interference · 무해): 주기적으로 VEIL 마커·위협 콜이 잠깐 흐려진다. 재머(국소·상시·파괴
# 가능)의 시간판 · 전역이지만 지나간다. map_identity_rework §8 △ 보강을 막4 맥락으로 재정의
# (문서의 "막2 무해 펄스" 스케치는 현 배치 s10~12에 맞춰 승격). 정찰 보상(recon)은 관통.
# 리듬: 방1 학습(12s 주기) → 방2 본 손맛(9s + 재머 이중 간섭) → 방3 절정(7s + 송신 차단기
# 레버 = 간섭 종료 페이오프). 재머는 체인 전체 1기(방2)로 "맵당 1기" 규약 유지.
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
		"ambience":     "relay_yard",
		"indoor_env":   "electrical",
		"interference": {"period": 12.0, "blur": 2.2},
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
			{"x": 300.0, "who": "veil", "text": "전파가 고르지 않습니다. 주기적으로 제 표시가 흐려집니다. 흐려지는 동안은 요원 눈이 우선입니다.", "dur": 4.0},
		],
	}

# 방2 · 중계 홀(실내). 본 손맛 · 펄스 9s + 재머 1기(후반 클러스터 그늘): 전역(시간)과
# 국소(공간)의 이중 간섭. 랙 2층 구조로 수직 동선(수칙: 지형마다 서는 적 배치).
static func _relay_hall() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3800.0, 720.0),   # 4200→3800 · 봇 실측 방2 89.5s 과중(밴드 상한 초과) 압축
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3680.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"ambience":     "relay_hall",
		"indoor_env":   "electrical",
		"interference": {"period": 9.0, "blur": 2.6},
		"platforms": [
			{"pos": Vector2(700, 470),  "w": 200.0},
			{"pos": Vector2(1250, 380), "w": 180.0},   # 랙 상단(2층 · 저격)
			{"pos": Vector2(1700, 470), "w": 200.0},
			{"pos": Vector2(2500, 450), "w": 220.0},
			{"pos": Vector2(2950, 380), "w": 160.0},   # 랙 상단(2층 · 저격)
			{"pos": Vector2(3450, 460), "w": 200.0},
		],
		# 묻는 것: 부르는 사람부터 끊을 것인가. 호출병(2500)은 높은 자리에 있고 그 앞은 순찰병이, 뒤는 방패병이 막는다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(720, 448), "face": 1},
				{"pos": Vector2(950, 600), "face": -1},
				{"pos": Vector2(2250, 600), "face": -1},
			],
			"sniper": [Vector2(1250, 358.0), Vector2(2950, 358.0)],
			"drone":  [Vector2(1950, 240.0)],   # 후반 드론 1기 감축(방2 체류 과중)
			"caller": [Vector2(2500, 428.0)],
			"shield": [{"pos": Vector2(2720, 600), "face": -1}],
			# 뒤쪽 무리(저격수 2950)가 방해 장치 반경(340) 그늘에 든다. 앞은 밝고 뒤는 깜깜하다.
			"jammer": [Vector2(3150, 600.0)],
		},
		"rewards": {
			"xp_orbs":    [Vector2(1250, 350.0), Vector2(2500, 420.0)],
			"hp_pickups": [Vector2(1700, 440.0)],
		},
		"spikes": [],
		"no_spike_fallback": true,
		"route_lines": [
			{"x": 2350.0, "who": "veil", "text": "이 방엔 방해 장치도 있습니다. 주기 간섭과 달리 저건 부수면 걷힙니다.", "dur": 3.6},
		],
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
		"ambience":     "relay_mast",
		"indoor_env":   "electrical",
		"interference": {"period": 7.0, "blur": 2.8, "lever_stops": true},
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
			{"x": 1250.0, "who": "veil", "text": "앞쪽 송신 차단기를 내리면 간섭이 멎습니다. 문도 그 전원에 물려 있습니다.", "dur": 3.8},
		],
	}
