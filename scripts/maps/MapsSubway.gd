class_name MapsSubway
extends RefCounted

# 지하철 계열 맵의 배치 자료. 폐쇄 지하철.
# 게임은 이 파일을 직접 부르지 않고 MapData.get_layout 으로 읽는다. 사전의 키 뜻과 맵을 새로 넣는 순서는
# scripts/MapData.gd 머리말에 있다.

# ─── 4. 폐쇄 지하철 · **노선 체인 3방**(map_identity_rework §4, 2026-08-16 재설계) ─────
# 정체성 = "SILO-7이 덮어쓴 폐역"(캐논). 지하철에서만 가능한 것 = 열차와 선로:
# 방1 승강장(전투·개찰 잔해) → 방2 선로(무인 화물 열차 해저드 = 시그니처) → 방3 환승홀
# (정차 차량 지붕 + 하향 포탑 + 트립와이어 = 원 지하철 전투 문법 압축). 낮은 천장(480) 유지.
# 원 맵의 "끝 ~1000px 공백"(7/2 정리 잔재)은 체인 재구성으로 해소.
static func _subway() -> Dictionary:
	return {"segments": [_subway_platform(), _subway_tracks(), _subway_transfer()]}

# 방1 · 승강장. 폐역 홀 전투: 트인 홀 + 경비. 승강장 단(낮은 발판)이 지형.
# 2026-08-17 정리(사용자): 무릎 높이 솔리드 잔해 제거(총알만 먹고 이동만 불편) +
# 자동 가시 폴백 차단(정체불명 가시가 깔리던 문제 · known_issues "자동 가시 폴백").
static func _subway_platform() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(2000.0, 480.0),
		"player_start": Vector2(140.0, 380.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(1900.0, 380.0),
		"camera_mode":  "HORIZONTAL",
		"ground_y":     420.0,
		"ambience":     "subway_platform",
		"indoor_env":   "subway",
		"platforms": [
			{"pos": Vector2(700, 340),  "w": 260.0},   # 승강장 단
			{"pos": Vector2(1350, 340), "w": 260.0},
		],
		# 묻는 것: 앞을 막은 방패를 어떻게 넘을 것인가. 방패를 뛰어넘으면 바로 뒤에 경비가 있다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(640, 420), "face": 1},
				{"pos": Vector2(1130, 420), "face": -1},
				{"pos": Vector2(1350, 318), "face": -1, "post": true},
				{"pos": Vector2(1600, 420), "face": -1},
			],
			"shield": [{"pos": Vector2(1000, 420), "face": -1}],
		},
		"rewards": {"xp_orbs": [Vector2(1420, 310.0), Vector2(1455, 310.0)], "hp_pickups": []},   # 단 위 경비의 등 뒤
		"spikes": [],
		"no_spike_fallback": true,
	}

# 방2 · 선로. 시그니처 = 무인 화물 열차(TrainHazard): 신호등 적색 전환(2.2s 예고) 후 고속 통과,
# 대뎀 2 + 넉백(즉사 아님, 사용자 확정). 대피 = 벽의 홈(cover_niches) / 승강장 조각 단차 / 타이밍 점프.
# 2026-08-17 재설계(사용자 "4~5회라더니 2회"): 조우 횟수는 위치 트리거로 보장(플레이 속도 무관,
# known_issues "체류 시간" 규칙). interval은 정지 시 배경 리듬용 폴백.
# 2026-08-18 재조정(사용자 "거의 계속 지나다니는 느낌"): 트리거 4→3 + TrainHazard MIN_GAP 6.5s.
# 정직 실주기 = 예고 2.2 + 통과 ~2.2 + 간격 6.5 ≈ 11s/회 · 주파 19s(4600÷240)에 보장 3회가 상한.
# 열차는 적도 친다(2026-08-18 "왜 적은 안 치이지") · 선로 경비를 열차에 밀어 넣는 전술 성립.
# 무릎 높이 화물차 잔해 솔리드는 제거(총알만 먹음 · 방1과 동형 정리).
#
# 2026-08-19 재설계(사용자 "첫 열차 한 번에 맵이 싹 정리되고 경험치 방울만 남는다"):
# 원인은 열차가 아니라 배치였다 · 방이 완전 평면이고 적 전원이 선로 대역(바닥 위 130px) 위에
# 서 있어서, 전 구간을 훑는 첫 열차가 방 하나를 통째로 청소했다. 두 축으로 고친다.
#   ① 층을 만든다 · 승강장 단을 길게(w 520~600) 늘려 "선로 = 건너는 곳 / 승강장 = 싸우는 곳"
#      구조로. 지속 위협인 저격은 승강장 위(열차 세이프)에 두어 열차가 지나도 방이 안 빈다.
#   ② 지상 경비는 벽감 안에서 시작한다 · 경비도 열차를 피할 줄 안다는 배치. 플레이어가
#      접근해 끌어내야 선로로 나오므로, 열차 처치는 자동 청소가 아니라 유인 전술이 된다.
# 환경 처치는 무보상(Enemy.env_killed) · 밀어 넣어 얻는 건 안전이지 경험치가 아니다.
static func _subway_tracks() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(4600.0, 480.0),
		"player_start": Vector2(140.0, 380.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(4480.0, 380.0),
		"camera_mode":  "HORIZONTAL",
		"ground_y":     420.0,
		"ambience":     "subway_tracks",
		"indoor_env":   "subway",
		"train_hazard": {"interval": 9.0, "telegraph": 2.2, "speed": 2400.0, "dmg": 2,
			"triggers": [520.0, 2100.0, 3700.0],
			"lights": [500.0, 1500.0, 2500.0, 3500.0, 4300.0]},
		"cover_niches": [650.0, 1500.0, 2200.0, 3150.0, 4050.0],
		"niche_half":   90.0,
		"platforms": [
			# 승강장 단 · 열차 대역(바닥 위 130px) 밖 = 세이프. 여기가 교전 무대다.
			{"pos": Vector2(1000, 270), "w": 560.0},
			{"pos": Vector2(2650, 270), "w": 600.0},
			{"pos": Vector2(3820, 270), "w": 520.0},
			# 승강장 오르는 발디딤 · 각 단의 왼쪽 끝 바깥에 두어 "올라타는 자리"가 읽히게 한다
			# (단 아래에 두면 머리를 찧는 자리처럼 보인다).
			{"pos": Vector2(640, 348),  "w": 110.0},
			{"pos": Vector2(2270, 348), "w": 110.0},
			{"pos": Vector2(3480, 348), "w": 110.0},
		],
		# 묻는 것: 언제 선로로 끌어낼 것인가. 첫 열차 앞의 대피 칸(650)은 비어 있고, 둘째 열차 앞의 칸(2200)에는 경비가 있다.
		"enemies": {
			# 지상 순찰은 대피 칸 안에서 시작한다(열차에 안 치인다). 끌어내야 선로로 나온다.
			# 2→4 증원(갤러리 2026-08-25 "경비가 몇 없어 유인 전술을 생각할 겨를도 없었음").
			# 승강장 위에도 한 명씩 두어, 위로 피하는 길에도 사람이 있게 했다.
			"patrol": [
				Vector2(1500, 420), Vector2(2200, 420), Vector2(3150, 420), Vector2(4050, 420),
				{"pos": Vector2(2480, 248), "face": 1},
				{"pos": Vector2(3900, 248), "face": -1},
			],
			# 승강장 위 저격. 첫째(1000)는 윗길을 지킨다. 선로에서는 승강장에 가려 서로 쏠 수 없다.
			# 둘째(2800)는 요원이 승강장을 지나간 뒤 오른쪽 끝으로 걸어 나와 3150의 대피 칸 언저리를 겨눈다.
			"sniper": [Vector2(1000, 248), Vector2(2800, 248)],
		},
		"route_lines": [
			# EN: "The track is still live. When the signal turns red, a train is coming.
			#      Duck into a marked recess and hide, or get up onto a platform."
			{"x": 260.0, "who": "veil", "text": "선로가 아직 살아 있습니다. 신호가 붉어지면 열차가 옵니다. 파란 띠가 칠해진 대피 칸에 들어가 숨거나, 높은 발판으로 오르십시오.", "dur": 4.0},
			{"x": 1400.0, "who": "veil", "text": "열차는 누구 편도 아닙니다. 경비를 선로로 끌어내면 대신 치워 줍니다. 다만 그렇게 치운 건 아무것도 남지 않습니다.", "dur": 4.0},
		],
		"rewards": {
			# 위험 보상 · 벽감 사이 선로 위(열차 리스크를 지나야 먹는다).
			"xp_orbs":    [Vector2(1200, 390.0), Vector2(2900, 390.0), Vector2(3950, 390.0)],
			"hp_pickups": [],
		},
		"spikes": [],
		# 자동 가시 폴백 차단 · 열차+벽감 리듬이 시그니처라 가시 소음 금지(벽감 옆 가시 오염 방지).
		"no_spike_fallback": true,
	}

# 방3 · 환승홀. 원 지하철의 전투 문법 압축: 정차 차량 지붕 + 하향 포탑 + 트립와이어.
static func _subway_transfer() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(2600.0, 480.0),
		"player_start": Vector2(140.0, 380.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(2480.0, 380.0),
		"camera_mode":  "HORIZONTAL",
		"ground_y":     420.0,
		"ambience":     "subway_transfer",
		"indoor_env":   "subway",
		"platforms": [
			# 정차 차량 지붕 2량 + 진입 발판 + 지면 잔해
			{"pos": Vector2(600, 220),  "w": 700.0},
			{"pos": Vector2(1700, 220), "w": 700.0},
			{"pos": Vector2(560, 320),  "w": 60.0},
			{"pos": Vector2(1660, 320), "w": 60.0},
			{"pos": Vector2(1380, 372), "w": 100.0},
		],
		# 묻는 것: 포탑이 지키는 아랫길인가, 저격수가 지키는 지붕인가. 두 지붕 사이(950~1350)에서 길을 바꿀 수 있다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(800, 420), "face": -1},
				{"pos": Vector2(1900, 198), "face": -1},   # 둘째 지붕, 경험치 앞
				Vector2(2000, 420),
			],
			"sniper": [Vector2(900, 200)],
			"shield": [{"pos": Vector2(1500, 420), "face": -1}],
		},
		"rewards": {
			"xp_orbs":    [Vector2(2000, 200.0), Vector2(2050, 200.0)],
			"hp_pickups": [],
		},
		"spikes": [],
		# 하향 포탑 + 탐지선 · 원 지하철 배치 압축(x1350 레이저 → 앞쪽 1550/1780 일제 발사).
		"traps": [
			{"x": 700,  "y": 238.0, "dir": "down", "interval": 1.6, "phase": 0.0},
			{"x": 1550, "y": 238.0, "dir": "down", "mode": "triggered", "trigger_id": "tw1", "burst": 3},
			{"x": 1780, "y": 238.0, "dir": "down", "mode": "triggered", "trigger_id": "tw1", "burst": 3},
			{"x": 2100, "y": 238.0, "dir": "down", "interval": 1.6, "phase": 0.6},
		],
		"tripwires": [
			{"x": 1350, "y": 235.0, "dir": "down", "len": 200.0, "trigger_id": "tw1", "cooldown": 2.4},
		],
		# 자동 가시 폴백 차단 · 방1과 동형(체인 세그먼트 전부 명시, known_issues).
		"no_spike_fallback": true,
	}
