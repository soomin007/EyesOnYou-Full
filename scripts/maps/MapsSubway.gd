class_name MapsSubway
extends RefCounted

# 지하철 계열 맵의 배치 자료. 폐쇄 지하철과, 그 자리에 전에 있던 두 방.
# 게임은 이 파일을 직접 부르지 않고 MapData.get_layout 으로 읽는다. 사전의 키 뜻과 맵을 새로 넣는 순서는
# scripts/MapData.gd 머리말에 있다.

# ─── 4. 폐쇄 지하철, 막 1의 끝(docs/design/act1_spine.md) ─────
# "SILO-7이 덮어쓴 폐역". 2026-12-26 에 "요원이 끊고 VEIL이 잇는다"는 규칙(docs/design/new_spine.md)으로 새로 지었다.
# 환승홀에서 포탑 둘을 빼앗고, 선로에서 열차를 빼앗아 시설 안까지 타고 들어간다.
# 그 전의 승강장과 선로(열차를 피해 숨는 두 방)는 아래의 _subway_old 에 남아 있다. 막 4의 무너지는 터널에서 다시 쓰려고 빼 둔 것이라, 지금은 갈림길에 나오지 않는다.
static func _subway() -> Dictionary:
	return {"segments": [_subway_transfer(), _subway_line()]}

# 첫째 방, 환승홀. 천장에서 내려온 기둥 둘에 포탑이 하나씩 달려 있다. 배전함은 두 지붕 사이의 빈자리에 매달려 있어서, 건너뛰면서도 손이 닿는다.
# 첫째는 앞에서 얻는다. 지붕 끝에서 뛰면 떨어지는 길에 손이 닿고, 이어받은 포탑이 바로 밑의 무리를 쓸어 버린다. 둘째는 뒤에서 얻는다. 방패병이 아랫길을 막고
# 포탑이 그 뒤에서 거드는데, 지붕 끝까지 돌아가 배전함에 손을 대면 포탑이 방패병의 등을 쏜다.
const HANGERS: Array = [1246.0, 1428.0, 1662.0, 1846.0, 2068.0, 2262.0, 2470.0, 2672.0]      # 케이블을 천장에 매단 자리. 고르게 놓지 않는다

static func _subway_transfer() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(2600.0, 480.0),
		"player_start": Vector2(140.0, 380.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(2480.0, 380.0),
		"camera_mode":  "HORIZONTAL",
		"ground_y":     420.0,
		"platforms": [
			# 정차 차량 지붕 2량 + 진입 발판 + 지면 잔해
			{"pos": Vector2(600, 220),  "w": 700.0},
			{"pos": Vector2(1700, 220), "w": 700.0},
			{"pos": Vector2(560, 320),  "w": 60.0},
			{"pos": Vector2(1660, 320), "w": 60.0},
			{"pos": Vector2(1380, 372), "w": 100.0},
		],
		"crowd_max":    8,            # 포탑 하나가 한 번에 쓸어 낼 무리를 모아 둔다
		"enemies": {
			"patrol": [
				{"pos": Vector2(560, 420), "face": 1},                       # 처음 만나는 경비. 등을 보이고 섰다
				{"pos": Vector2(820, 208), "face": -1, "post": true},        # 첫 지붕
				{"pos": Vector2(1940, 208), "face": -1, "post": true},       # 둘째 지붕
			],
			"shield": [{"pos": Vector2(1590, 420), "face": -1, "post": true, "range": 30.0}],
		},
		# 첫 포탑 밑의 무리는 줄을 타고 내려온다. 한 발에 하나씩 쓰러지므로 배전함에 손이 닿기 전에도 맞설 만하고, 빼앗고 나면 포탑이 쓸어 준다.
		# 전에는 체력이 셋인 경비 셋이 처음부터 포탑 밑에 서 있어서, 여기에서만 여러 번 쓰러졌다(2026-12-30).
		"rush": [
			{"x": 800.0, "men": [1215.0, 1262.0, 1308.0]},
			{"x": 1540.0, "men": [1870.0, 1990.0]},      # 방패병을 지난 다음에 만난다. 전에는 땅에 경비가 한 명 더 서 있어서, 방패를 뚫는 동안 그 총알을 그대로 맞았다
			# 둘째 지붕의 끝에 다가서면 포탑의 뒤쪽으로 내려온다. 배전함에 손을 대면 포탑이 기다리고 선 셋을 바로 쓸어 준다.
			# 손을 댄 다음에 부르게 했더니, 내려서기 전에 요원이 나가 버렸다(2026-12-31).
			{"x": 1900.0, "men": [{"x": 2330.0, "tough": true}, {"x": 2380.0, "tough": true}, {"x": 2425.0, "tough": true}]},
		],
		"devices": ["link"],
		# 두 케이블이 나란히 가는 자리에서 겹치지 않게 11 을 띄운다. 둘째 포탑은 첫째보다 느리게 겨눈다. 두 줄이 번갈아 와야 어느 쪽의 배전함부터 갈지를 고른다.
		"boxes": [
			{"what": "gun", "at": Vector2(1150, 112), "box": Vector2(1150, 240), "look": 0.0, "pace": 1.45,
				"feed": [Vector2(2760, -74), Vector2(1176, -74), Vector2(1158, -58)], "rods": HANGERS.slice(0),
				"hint": ["cut_gun", "포탑 밑에 배전함이 있습니다. 쏘면 포탑이 멈추고, 손을 대면 제가 쓸 수 있어요.", 3.8]},
			{"what": "gun", "at": Vector2(2092, 318), "box": Vector2(2092, 130), "look": PI, "pace": 1.6, "wake": 1700.0,
				"feed": [Vector2(2760, -85), Vector2(2118, -85), Vector2(2100, -69)], "rods": HANGERS.slice(5)},
		],
		"rewards": {
			"xp_orbs":    [Vector2(2000, 188.0), Vector2(2050, 188.0)],
			"hp_pickups": [Vector2(1380, 330), Vector2(1660, 288)],      # 무너진 보 위와 방패병 뒤의 디딤. 둘 다 싸움 다음의 쉬는 자리이다
		},
		"spikes": [],
		"no_spike_fallback": true,
	}

# 둘째 방, 선로. 걸어서는 갈 수 없다. 신호기의 배전함을 끊으면 VEIL 이 열차를 부르고, 그 지붕에 올라타 시설 안의 하역장까지 달린다.
# 방 전체가 한 장면이라 scripts/cut/CutLine.gd 가 맡는다. 열차와 문과 들보와 셔터와 하역장의 배전함은 거기에서 세운다.
# 여기에는 처음부터 서 있는 적만 적는다. 자리와 특징의 뜻:
#   x 가 2560(선로의 문)보다 작은 적은 방을 처음부터 할 때만 선다. 12600(하역장의 문)보다 큰 적은 문 뒤에 서 있다가 문이 열리면 나온다
#   "lead" 는 높은 정비 다리에 선 적이 달리는 열차의 지붕으로 뛰어내리는 때다. 요원보다 이만큼 앞에 내려선다
#   "gem": false 는 쓰러져도 경험치를 남기지 않는다. 열차가 쓸어 내는 무리는 열하나 가운데 셋만 남긴다. 손으로 싸운 적은 모두 남긴다.
#   모두 남기게 하면 이 스테이지 하나가 막 1 의 다른 두 스테이지를 합친 것보다 많이 준다
#   "lost" 는 옛 VEIL 의 열차가 치고 가는 경비다. 요원의 몫으로 세지 않는다
# 높이: 레일 420, 열차의 지붕 290, 정비 통로 258. 지붕에 선 요원의 몸은 234~290 이므로 달리는 길의 202~290 에는 아무것도 두지 않는다.
static func _subway_line() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(13200.0, 480.0),
		"player_start": Vector2(140.0, 380.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(13040.0, 380.0),
		"camera_mode":  "HORIZONTAL",
		"ground_y":     420.0,
		"no_spike_fallback": true,
		"hall":         "res://scripts/cut/CutLine.gd",
		"devices":      ["link", "barrier"],
		"platforms": [
			_deck(420.0, 530.0, 336.0),
			_deck(580.0, 1560.0, 258.0),
			_deck(1400.0, 1500.0, 336.0),                                  # 선로의 문에서 돌아온 사람이 통로로 곧장 올라가는 디딤판
			_deck(4560.0, 4900.0, 150.0),
			_deck(5860.0, 6180.0, 150.0),
			_deck(9180.0, 9340.0, 150.0),
		],
		"hurdles": [MapData.terrace(11500.0, 11860.0, 336.0, 420.0)],      # 하역 승강장
		"crowd_max":    8,
		"enemies": {
			"patrol": [
				{"pos": Vector2(1010, 420), "face": -1, "post": true, "lost": true},
				{"pos": Vector2(930, 258), "face": 1, "post": true},             # 등을 보인다. 요원이 첫 열차를 바라보는 동안 총에 맞지 않는다
				{"pos": Vector2(1330, 258), "face": -1, "post": true},
				# 열차가 쓸고 가는 무리
				{"pos": Vector2(3000, 420), "face": -1, "post": true},
				{"pos": Vector2(3070, 420), "face": -1, "post": true, "gem": false},
				{"pos": Vector2(4640, 150), "face": -1, "post": true, "lead": 230.0},
				{"pos": Vector2(4820, 150), "face": -1, "post": true, "lead": 250.0},
				{"pos": Vector2(5080, 420), "face": -1, "post": true, "gem": false},
				{"pos": Vector2(6100, 150), "face": -1, "post": true, "lead": 320.0},
				{"pos": Vector2(6250, 420), "face": -1, "post": true},
				{"pos": Vector2(6320, 420), "face": -1, "post": true, "gem": false},
				{"pos": Vector2(9480, 420), "face": -1, "post": true, "gem": false},
				{"pos": Vector2(9560, 420), "face": -1, "post": true, "gem": false},
				{"pos": Vector2(10560, 420), "face": -1, "post": true},
				{"pos": Vector2(10640, 420), "face": -1, "post": true, "gem": false},
				{"pos": Vector2(10720, 420), "face": -1, "post": true, "gem": false},
				{"pos": Vector2(10790, 420), "face": -1, "post": true, "gem": false},
				# 하역장의 문 뒤
				{"pos": Vector2(12736, 420), "face": -1, "post": true, "deaf": true},
				{"pos": Vector2(12800, 420), "face": -1, "post": true, "deaf": true},
				{"pos": Vector2(12872, 420), "face": -1, "post": true, "deaf": true},
			],
			"shield": [
				{"pos": Vector2(5940, 150), "face": -1, "post": true, "lead": 250.0},
				{"pos": Vector2(12676, 420), "face": -1, "post": true, "deaf": true},
			],
			"sniper": [{"pos": Vector2(9260, 150), "face": -1, "post": true}],
		},
		# 회복 십자 셋. 첫 방에서 다친 채로 오는 사람이 많아서 첫 디딤판에 하나를 두고, 정비 통로의 끝(열차를 기다리는 자리)과 하역장의 승강장 위에 하나씩 둔다.
		"rewards": {"xp_orbs": [], "hp_pickups": [Vector2(475, 308.0), Vector2(1470, 230.0), Vector2(11800, 308.0)]},
		"spikes": [],
	}

# ── 지하 승강장 ──
# 막 2의 마지막 장소에 이어지는 방이다. 어느 길로 왔든 여기로 나오고, 여기에서 열차를 타고 다음 막으로 간다(GameState.enter_dock).
# 적이 없고 10여 초면 지난다. 막 2의 싸움과 막 3의 싸움 사이에 숨을 고르는 자리이고, 그동안 이 막에서 빼앗은 장치들을
# VEIL 이 어떻게 쓰는지 가까이에서 본다. 방 전체가 한 장면이라 scripts/cut/CutDock.gd 가 맡는다. 배전함과 열차와 선로의 문의 자리도 거기에 있다.
# 나가는 문이 없다. 달리는 열차에 탄 채로 스테이지가 끝난다.
static func _dock() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(5200.0, 480.0),
		"player_start": Vector2(140.0, 380.0),
		"goal_type":    "SEQUENCE",
		"goal_pos":     Vector2(2900.0, 380.0),
		"camera_mode":  "HORIZONTAL",
		"ground_y":     420.0,
		"no_spike_fallback": true,
		"hall":         "res://scripts/cut/CutDock.gd",
		"devices":      ["link", "barrier", "hazard", "weight"],
		"platforms":    [],
		# 승강장은 바닥까지 꽉 찬 단이다. 그 위에 놓인 화물 상자에 올라서면 총구가 배전함과 같은 높이에 온다
		"hurdles":      [MapData.terrace(1120.0, 1800.0, 336.0, 420.0), MapData.terrace(1185.0, 1275.0, 252.0, 420.0)],
		"enemies":      {},
		"rewards":      {"xp_orbs": [], "hp_pickups": []},
		"spikes":       [],
	}

static func _deck(x0: float, x1: float, top: float) -> Dictionary:
	return {"pos": Vector2((x0 + x1) * 0.5, top + 12.0), "w": x1 - x0}

# ─── 예전의 폐쇄 지하철 ───
# 지하철에서만 가능한 것은 열차와 선로라는 생각으로 지은 두 방이다(map_identity_rework §4, 2026-08-16). 무인 화물 열차가 지나가는 동안 벽의 대피 칸에 숨거나
# 승강장에 오른다. 중간 보스 시험판(scripts/drill/DrillRooms.gd)이 선로를 빌려 쓴다.
static func _subway_old() -> Dictionary:
	return {"segments": [_subway_platform(), _subway_tracks()]}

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
		"train_hazard": {"interval": 9.0, "telegraph": 2.2, "speed": 2400.0, "dmg": 2,
			"triggers": [520.0, 2100.0, 3700.0],
			"lights": [500.0, 1640.0, 2500.0, 3500.0, 4300.0]},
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
			# 승강장 위 저격. 첫째(1200)는 윗길을 지킨다. 승강장 깊은 곳에 붙박이로 서서 디딤판에서 올라오는 왼쪽 끝을 겨눈다.
			# 선로와는 승강장에 가려 서로 쏠 수 없다. 전에는 선로의 요원을 따라 머리 위를 걸어 다니기만 했고, 요원이 윗길로 올라올
			# 때는 코앞까지 와 있어서 쏘기도 전에 쓰러졌다. 1200보다 오른쪽에 세우면 발판 끝 너머로 선로가 보여 아랫길이 더 매워진다.
			# 둘째(2800)는 요원이 승강장을 지나간 뒤 오른쪽 끝으로 걸어 나와 3150의 대피 칸 언저리를 겨눈다.
			"sniper": [{"pos": Vector2(1200, 248), "face": -1, "post": true}, Vector2(2800, 248)],
		},
		"route_lines": [
			{"x": 260.0, "about": "signal", "who": "veil", "text": "빨간불이 켜지면 열차가 옵니다. 파란 띠가 있는 칸에 숨거나 위로 올라가세요.", "dur": 4.0, "topic": "train"},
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
