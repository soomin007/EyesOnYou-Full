class_name MapsGarage
extends RefCounted

# 차고와 검문 계열 맵의 배치 자료. 지하 주차장, 보안 검문소, 차량 엄폐 통로.
# 게임은 이 파일을 직접 부르지 않고 MapData.get_layout 으로 읽는다. 사전의 키 뜻과 맵을 새로 넣는 순서는
# scripts/MapData.gd 머리말에 있다.

# ─── 14. 지하 주차장 (HORIZONTAL, 막1) · 본편의 첫 어두운 방 ──
# 불이 꺼져 있고 VEIL 이 길과 경비를 선으로 그려 준다. 규칙은 scripts/stage/StageNight.gd, 이 방을 지은 까닭은 docs/design/dark_rooms.md 의 "지하 주차장"에 있다.
# 만남 셋이 하나씩 가르친다. 뒤에 붙어서 쏘기, 등을 끄고 넘어가기, 들켜서 불이 켜져도 버티기.
# 방에 불을 켜는 것은 케이블이다. 둘째 셔터의 기둥에 달린 접속함을 쏘면 VEIL 이 조명을 이어받는다(scripts/cut/CutLamps.gd).
# 발판과 크기와 출구는 밝던 때 구운 그림 그대로다. 옮기면 그림을 다시 구워야 한다.
static func _parking_lot() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3000.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(2880.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"platforms": [
			# 주차 차량의 지붕과 2층 주차 데크. 데크는 둘째 셔터(1750) 앞에서 끝나고, 올라간 문짝이 위쪽을 막아서 모두 문 밑으로 지난다.
			{"pos": Vector2(520, 470),  "w": 180.0},
			{"pos": Vector2(980, 470),  "w": 180.0},
			{"pos": Vector2(1200, 350), "w": 220.0},   # 상부 데크(XP)
			{"pos": Vector2(1460, 350), "w": 220.0},
			{"pos": Vector2(1480, 470), "w": 200.0},
			{"pos": Vector2(2000, 470), "w": 180.0},
			{"pos": Vector2(2460, 470), "w": 180.0},
			# 콘크리트 기둥 사이 낮은 엄폐
			{"pos": Vector2(1240, 548), "w": 110.0},
			{"pos": Vector2(2230, 548), "w": 110.0},
		],
		"enemies": {},
		"night": {
			"acts": [
				{"x": 0.0,    "start": Vector2(140.0, 600.0)},
				{"x": 1230.0, "start": Vector2(1240.0, 600.0)},
				{"x": 1910.0, "start": Vector2(1947.0, 600.0)},      # 뒤에 남은 경비의 눈과 앞의 손전등이 모두 닿지 않는 자리
			],
			"crew": [2, 3, 4],
			# 그림 속의 형광등은 멀리 있어서 카메라를 따라 밀린다. 발판 밑과 출구 앞에 등을 따로 단다.
			"lamps": [
				{"act": 1, "pos": Vector2(1460.0, 513.0), "reach": 110.0, "foot": 600.0, "bare": true},
				{"act": 2, "pos": Vector2(2690.0, 440.0), "reach": 110.0, "foot": 600.0, "bare": true},
			],
			"guards": [
				# ① 등을 보인 둘. 하나는 서 있고 하나는 조금씩 오간다.
				{"act": 0, "pos": Vector2(820.0, 600.0), "face": 1, "post": true},
				{"act": 0, "pos": Vector2(1000.0, 600.0), "face": 1, "range": 40.0},
				# ② 등불 건너에서 이쪽을 보는 둘. 승합차 지붕에서 등을 깨면 등 밑으로 살피러 온다. 그 위의 발판으로 건너가면 둘의 등 뒤에 내려선다.
				# 승합차에서 430px 안으로 당기면 등을 쏜 총구의 불빛에 곧바로 들킨다.
				{"act": 1, "pos": Vector2(1715.0, 600.0), "face": -1, "range": 30.0},
				{"act": 1, "pos": Vector2(1800.0, 600.0), "face": -1, "post": true},
				# 위층 데크에서 구슬 둘을 지킨다.
				{"act": 1, "pos": Vector2(1450.0, 338.0), "face": -1, "range": 60.0},
				# ③ 손전등을 든 순찰병, 그 빛에 드러난 요원을 초소 지붕에서 보고 무전을 치는 경비, 출구 앞의 둘. 앞에서 덤비면 불이 켜진다.
				{"act": 2, "pos": Vector2(2400.0, 600.0), "face": -1, "range": 80.0, "lantern": true},
				{"act": 2, "pos": Vector2(2440.0, 458.0), "face": -1, "post": true},
				{"act": 2, "pos": Vector2(2660.0, 600.0), "face": 1, "range": 60.0},
				{"act": 2, "pos": Vector2(2800.0, 600.0), "face": -1, "post": true},
			],
		},
		# 접속함은 둘째 셔터의 두 레일에 걸쳐 있고, 케이블은 오른쪽 레일과 구동함의 옆면을 물고 천장으로 올라간다. 벽은 카메라를 따라 밀리므로 벽에는 묶지 않는다.
		# 양옆의 발판(470)에 서면 총구와 높이가 같고, 바닥에서는 VEIL 이 총구를 들어 준다. 바닥을 따라 나는 총알은 그 밑으로 지나가서, 셔터 밑의 경비를 쏘다가 잘못 맞히지 않는다.
		"devices": ["link"],
		"boxes": [
			{"what": "lamps", "at": Vector2(1808, 216), "box": Vector2(1750, 427),
				"feed": [Vector2(1808, 150), Vector2(1808, 319), Vector2(1808, 372), Vector2(1769, 372)], "grips": [1],
				"hint": ["cut_lamps", "저 접속함을 쏘면 제가 불을 다시 끌 수 있습니다.", "저 접속함을 쏘면 제가 불을 다시 끌 수 있어요.", 2.8],
				"won": ["cut_dark", "불을 끄겠습니다.", "불을 끌게요.", 1.4]},
		],
		"rewards": {
			"xp_orbs":    [Vector2(1510, 320.0), Vector2(1545, 320.0)],   # 상부 데크 경비의 등 뒤
			"hp_pickups": [],
		},
		"spikes": [],
		# 셔터 둘은 올라간 채로 둔다. 때맞춰 여닫히면 숨은 요원을 문 앞에 세워 기다리게 할 뿐이고, 들켰을 때 닫으면 달려서 뚫는 길이 막힌다.
		"shutters": [{"x": 760.0, "open": 1.0e9, "closed": 1.0}, {"x": 1750.0, "open": 1.0e9, "closed": 1.0}],
	}

# ─── 21. 보안 검문소 (HORIZONTAL, 막2) · 저격 + 트립와이어 연동 포탑 ──
# subway 트립와이어 패턴 재사용: 검문선(레이저)을 가로지르면 앞쪽 포탑 일제 발사.
static func _checkpoint() -> Dictionary:
	# 페이싱 확장 파일럿(2026-08-16): 3200→6400 + 중간 관문 ⓑ(국소 전멸 = 검문 게이트).
	# 관문 텍스처 = 서사 그대로 "검문": 게이트 앞 통제 구역(2780~3330) 경비를 정리해야 개방.
	# 후반은 검문선 2차 비트(cp2) + 막2 기계 도입(드론)로 전반과 결이 달라진다.
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(6400.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(6260.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"devices": ["link"],
		"held": [{"what": "gun", "at": Vector2(1900, 290), "wake": 1320.0}],      # 막 1 의 끝에서 맡긴 포탑
		"mid_gate": {"x": 3350.0, "mode": "clear", "zone": [2780.0, 3330.0]},
		"platforms": [
			{"pos": Vector2(560, 470),  "w": 200.0},
			{"pos": Vector2(1080, 460), "w": 180.0},
			{"pos": Vector2(1640, 470), "w": 200.0},
			{"pos": Vector2(2160, 460), "w": 180.0},
			{"pos": Vector2(2680, 470), "w": 200.0},
			# 관문 통제 구역 · 경비 저격 거치대.
			{"pos": Vector2(3120, 460), "w": 180.0},
			# 후반 · 2차 검문 구간.
			{"pos": Vector2(3900, 470), "w": 200.0},
			{"pos": Vector2(4420, 460), "w": 180.0},
			{"pos": Vector2(4940, 470), "w": 200.0},
			{"pos": Vector2(5460, 460), "w": 180.0},
			{"pos": Vector2(5940, 470), "w": 200.0},
		],
		# 묻는 것: 저 선을 언제 끊을 것인가. 선을 넘으면 포탑이 쏘고, 선 앞에 서 있으면 저격수와 유탄병이 노린다.
		# 관문 구역(2780~3330)에는 경비 둘과 저격수를 둔다. 방패병은 구역 밖(1900, 5000)에만 둔다(정면 교착에서 문이 안 열린다).
		"enemies": {
			"patrol": [
				Vector2(820, 600),
				{"pos": Vector2(2160, 438), "face": -1},
				{"pos": Vector2(2900, 600), "face": -1}, {"pos": Vector2(3200, 600), "face": -1},
				{"pos": Vector2(4200, 600), "face": 1},
				{"pos": Vector2(5240, 600), "face": -1},
			],
			"sniper": [Vector2(1640, 438), Vector2(3120, 428)],
			"drone":  [Vector2(4700, 240), Vector2(5700, 230)],
			"bomber": [Vector2(5600, 600)],
			"shield": [
				{"pos": Vector2(1900, 600), "face": -1},
				{"pos": Vector2(5000, 600), "face": -1},
			],
			"grenadier": [{"pos": Vector2(2640, 448), "face": -1, "post": true}],
		},
		"rewards": {
			"xp_orbs":    [Vector2(1080, 430.0), Vector2(2215, 430.0),
				Vector2(3180, 430.0), Vector2(4420, 430.0), Vector2(5000, 560.0)],
			"hp_pickups": [Vector2(2720, 440.0), Vector2(5940, 440.0)],   # 앞의 것은 유탄병의 등 뒤
		},
		"spikes": [],
		"no_spike_fallback": true,   # 감지선과 짜 놓은 조우 사이에 자동 가시가 끼지 않게
		# 검문선(세로 레이저) 밟으면 앞쪽 triggered 포탑 일제 발사 → 달려들며 회피.
		# 전반 cp1(기존) + 후반 cp2(2차 검문 · 관문 넘은 뒤 같은 문법의 고조 반복).
		"traps": [
			{"x": 1500, "y": 588.0, "dir": "up", "mode": "triggered", "trigger_id": "cp1", "burst": 3},
			{"x": 1760, "y": 588.0, "dir": "up", "mode": "triggered", "trigger_id": "cp1", "burst": 3},
			{"x": 4820, "y": 588.0, "dir": "up", "mode": "triggered", "trigger_id": "cp2", "burst": 3},
			{"x": 5080, "y": 588.0, "dir": "up", "mode": "triggered", "trigger_id": "cp2", "burst": 3},
		],
		"tripwires": [
			{"x": 1340, "y": 606.0, "dir": "up", "len": 80.0, "trigger_id": "cp1", "cooldown": 2.4},
			{"x": 4660, "y": 606.0, "dir": "up", "len": 80.0, "trigger_id": "cp2", "cooldown": 2.4},
		],
	}

# ─── 차량 엄폐 통로 (HORIZONTAL) · 부서지는 엄폐 기믹 맵 (막4~막5 첫 스테이지) ─────────
# 정체성: 저격에 노출된 개활 통로를 "부서지는 차량"(DestructibleCover) 뒤에 붙어 전진.
#   · 차량은 솔리드 → 저격수 LoS를 막아 뒤에 붙으면 안전, 넘어갈 때만 노출(넘는 순간 조준당함).
#   · 통로 끝의 발사 함정(BulletTrap)이 LoS 무관하게 훑어 먼 쪽 차량부터 침식 → 목표 근처가 점점
#     노출된다("머물면 엄폐가 깨진다"). 목표까지 커버가 남아있는 동안 전진하는 레이스.
# 램프: risk3라 s3 금지(min_stage 4). 앞쪽 = 여유(엄폐 많음, warmup patrol) → 뒤쪽 = 저격 2 + 함정
#   침식으로 노출 최고조.
# 방 체인 2방(2026-08-21 배치 4 · "엄폐 레이스 2방+저격 램프"): 정비로(원형 계승) →
# 야적 마당(절정: 저격 4 + 양방향 침식 + 자폭병 플러시). 고가 저격은 배제 · 엄폐(h72) 위로
# 사선이 넘어가 "숨으면 안전" 문법 자체가 깨진다(설계 검토에서 기각).
static func _car_cover() -> Dictionary:
	return {"segments": [_carcover_row(), _carcover_yard()]}

# 방1 · 정비로(원형 계승). 저격 3 분산 + 우측 포탑 침식 · 엄폐 전진 학습과 본 손맛.
static func _carcover_row() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3000.0, 720.0),
		"player_start": Vector2(130.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(2960.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"devices": ["link"],
		# 길 가운데의 기둥에 선 포탑이 양쪽을 다 내려다본다. 차 뒤에 숨어도 한 발씩 쏘아 차를 깎는다. 접속함은 포탑을 지나 다음 차의 등 뒤에 있다.
		# 포탑 밑까지 갈수록 차의 그늘이 짧아진다. 거기까지 가서 끊으면 남은 저격수와 유탄병을 VEIL 이 함께 맡는다.
		"boxes": [
			{"what": "gun", "at": Vector2(1540, 372), "box": Vector2(1850, 556), "stand": 600.0, "floor": true, "siege": true, "look": PI,
				"crowd": [["patrol", Vector2(1420, 600), {"face": 1, "hunt": true}, 0.8], ["patrol", Vector2(2160, 600), {"face": -1}, 1.3]]},
		],
		"no_spike_fallback": true,
		# 엘리트 잠금 · 저격 레이스 맵이라 강화 개체가 unfair(재머 금지와 같은 원칙).
		"elite_chance": 0.0,
		"platforms": [],
		# 바닥(y=600)에 늘어선 정비 차량 = 엄폐물 행. 사이 트로프가 안전지대, 차량 넘기가 노출.
		"destructible_covers": [
			{"pos": Vector2(420, 600),  "w": 96.0, "h": 72.0, "hp": 3},
			{"pos": Vector2(720, 600),  "w": 96.0, "h": 72.0, "hp": 3},
			{"pos": Vector2(1040, 600), "w": 96.0, "h": 72.0, "hp": 3},
			{"pos": Vector2(1360, 600), "w": 96.0, "h": 72.0, "hp": 3},
			{"pos": Vector2(1720, 600), "w": 96.0, "h": 72.0, "hp": 3},
			{"pos": Vector2(2080, 600), "w": 96.0, "h": 72.0, "hp": 3},
			{"pos": Vector2(2440, 600), "w": 96.0, "h": 72.0, "hp": 3},
		],
		# 묻는 것: 숨은 자리가 무너지기 전에 어디까지 갈 것인가. 저격수 셋은 차 뒤에 숨으면 못 쏘지만,
		# 유탄병은 차 너머로 던진다. 저격수를 목표 앞에 몰아 두면 숨어서는 못 치므로 통로에 나눠 세운다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(880, 600), "face": -1},
				{"pos": Vector2(1560, 600), "face": -1},
			],
			"sniper": [Vector2(1200, 600), Vector2(1990, 600), Vector2(2600, 600)],
			"grenadier": [{"pos": Vector2(2270, 600), "face": -1}],
		},
		"rewards": {
			# 차와 차 사이, 저격수와 순찰병이 선 칸에 둔다. 회복은 마지막 차를 지나 숨을 데가 없는 자리에 있다.
			"xp_orbs":    [Vector2(1130, 560.0), Vector2(1560, 560.0), Vector2(1960, 560.0)],
			"hp_pickups": [Vector2(2720, 560.0)],
		},
		"spikes": [],
	}

# 방2 · 야적 마당(절정). 고가 저격 도입(2026-08-22 사용자 "고가 저격을 만들면서도 안전해지는
# 방법을 찾아서"): 육교 위 저격 2는 낮은 차(h72) 너머를 보지만, **키 큰 컨테이너(h150)** 가
# 그 사선까지 막는다 · 지상 사선은 차량 뒤, 고가 사선은 컨테이너의 반대편 포켓이 답.
# 육교는 올라갈 수 있어(스텝/더블점프) 위험을 감수하면 정면으로 끊는 것도 답.
# + 양방향 침식(앞 좌향/뒤 우향 포탑) + 자폭병 1(엄폐 뒤 눌러앉기 플러시).
static func _carcover_yard() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(2800.0, 720.0),
		"player_start": Vector2(130.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(2760.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"devices": ["link", "hazard"],
		# 접속함 하나가 포탑 둘을 거느린다. 왼쪽 포탑의 총이 닿는 데를 다 지나야 접속함이 있고, 거기서 끊으면 앞을 막은 오른쪽 포탑까지 함께 넘어온다.
		# 증기는 막 2에서 맡긴 것이다. 두 육교 밑에서 솟고, 육교는 철망이라 김이 위에 선 저격수에게까지 닿는다.
		# 포탑과 증기를 끊은 판에는 오른쪽 포탑이 늘어져 있고 구멍은 식어 있다. 왼쪽 포탑은 접속함을 끊으면 터진다.
		"boxes": [
			{"what": "gun", "at": Vector2(820, 372), "box": Vector2(1640, 556), "stand": 600.0, "floor": true, "siege": true, "look": PI, "with": [
				{"what": "gun", "back": true, "at": Vector2(2390, 372), "stand": 600.0, "floor": true, "siege": true, "look": PI},
				{"what": "steam", "back": true, "vents": [1420.0, 2320.0]}],
				"crowd": [["patrol", Vector2(1960, 600), {"face": -1}, 0.9], ["patrol", Vector2(2260, 600), {"face": -1}, 1.4]]},
		],
		"no_spike_fallback": true,
		"elite_chance": 0.0,
		"platforms": [
			# 육교 A(고가 · 스텝 경유 Δ110+Δ110) + 육교 B(저가 · 더블점프 직행 Δ140).
			{"pos": Vector2(1090, 490), "w": 100.0},   # A 접근 스텝
			{"pos": Vector2(1420, 380), "w": 160.0},   # 육교 A(고가 저격)
			{"pos": Vector2(2320, 460), "w": 140.0},   # 육교 B(저가 저격)
		],
		"destructible_covers": [
			{"pos": Vector2(380, 600),  "w": 96.0,  "h": 72.0, "hp": 3},
			{"pos": Vector2(660, 600),  "w": 90.0,  "h": 150.0, "hp": 5, "style": "container"},
			{"pos": Vector2(950, 600),  "w": 96.0,  "h": 72.0, "hp": 3},
			{"pos": Vector2(1230, 600), "w": 110.0, "h": 64.0, "hp": 4},
			{"pos": Vector2(1560, 600), "w": 96.0,  "h": 72.0, "hp": 3},
			{"pos": Vector2(1890, 600), "w": 90.0,  "h": 150.0, "hp": 5, "style": "container"},
			{"pos": Vector2(2170, 600), "w": 110.0, "h": 64.0, "hp": 4},
			{"pos": Vector2(2450, 600), "w": 96.0,  "h": 72.0, "hp": 3},
		],
		# 묻는 것: 어느 차의 그늘이 높은 조준선까지 가리는가. 육교 위 저격수는 낮은 차 너머를 보고, 컨테이너만 못 뚫는다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(560, 600), "face": 1, "range": 40.0},
				{"pos": Vector2(2600, 600), "face": -1},
			],
			"sniper": [Vector2(1100, 600), Vector2(1790, 600),
				Vector2(1420, 348.0), Vector2(2320, 428.0)],
			"bomber": [{"pos": Vector2(1990, 600), "face": -1}],
		},
		"route_lines": [
		],
		"rewards": {
			# 육교 A 위의 경험치는 올라가 저격수를 끊은 사람의 몫이다. 회복은 컨테이너 그늘을 벗어난 칸에 있다.
			"xp_orbs":    [Vector2(780, 560.0), Vector2(1420, 350.0)],
			"hp_pickups": [Vector2(2060, 560.0)],
		},
		"spikes": [],
	}
