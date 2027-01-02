class_name MapsFacility
extends RefCounted

# 시설과 데이터 계열 맵의 배치 자료. 데이터 센터, 핵심부(SENTINEL 보스), ??? 방, 서버 복도, 통제실 복도.
# 게임은 이 파일을 직접 부르지 않고 MapData.get_layout 으로 읽는다. 사전의 키 뜻과 맵을 새로 넣는 순서는
# scripts/MapData.gd 머리말에 있다.

# ─── 8. 데이터 센터 (ARENA, 웨이브) ───────────────────────────
# 지면 → step → mid(서버 랙) → step → 상층(드론) 단계화로 도달성 보장.
# waves 필드가 있으면 StageWaves._spawn_enemies가 웨이브 모드로 동작 (enemies는 폴백용).
#
# 묻는 것: 어느 문부터 막을까(docs/design/act345_spine.md 3절). 경비는 양쪽 벽의 문으로 들어오고, 문마다 배전함 하나가 그 문과 그 위의 랙을 함께 지킨다.
# 이어받은 쪽은 VEIL 이 맡으므로, 요원은 남은 쪽과 가운데와 위층을 맡는다. 요원은 두 문의 한가운데에서 시작한다.
#   왼쪽   바닥의 전기와 포탑. 배전함은 랙의 왼쪽 끝에서 손이 닿는다. 왼쪽 문 앞에는 랙과 디딤판이 있어 추가 오르내릴 자리가 없다.
#   오른쪽 화물 추와 포탑. 옛 VEIL 의 추는 요원만 노리므로, 그대로 둔 문으로는 모두 걸어 들어온다. 배전함은 그 문 바로 앞의 바닥에서 뛰어야 닿는다.
#          추가 떨어져 서 있는 자리에서 적이 나오면 바닥에 박힌다. 오른쪽 문의 적은 추(1762)의 오른쪽 끝보다 바깥(1836 부터)에서 나온다.
# 포탑은 제 축보다 위를 겨누지 못한다. 위층과 드론은 끝까지 요원의 몫이다.
static func _datacenter() -> Dictionary:
	return {
		"world_type":   "ARENA",
		"world_size":   Vector2(1920.0, 900.0),
		"player_start": Vector2(900.0, 760.0),
		"goal_type":    "ENEMY_CLEAR",
		"goal_pos":     Vector2.ZERO,
		"camera_mode":  "FIXED",
		"ground_y":     820.0,
		"devices": ["link", "hazard", "weight"],
		# 물결로 이어지는 방이라 crowd 를 적지 않는다. 줄을 타고 내려온 적은 남은 수에 들지 않아서, 쓰러지면 방이 일찍 끝난다.
		"boxes": [
			{"what": "spark", "box": Vector2(28, 490), "zones": [{"x": 330.0, "w": 180.0, "y": 820.0}],
				"with": [{"what": "gun", "at": Vector2(28, 325), "stand": 820.0, "look": 0.35, "pace": 1.25}]},
			{"what": "weight", "box": Vector2(1892, 640), "weights": [1762], "roof": -60.0,
				"with": [{"what": "gun", "at": Vector2(1892, 372), "stand": 820.0, "look": PI - 0.35, "pace": 1.25}]},
		],
		"held": [{"what": "spark", "at": Vector2(900, 820), "wake": 560.0}],      # 막 2의 끝에서 맡긴 전기. 문이 아니라 한가운데를 지킨다
		"platforms": [
			# Step 발판 (지면 820 → mid 580 도약용, gap 100)
			{"pos": Vector2(150, 720),  "w": 100.0},
			{"pos": Vector2(450, 720),  "w": 100.0},
			{"pos": Vector2(750, 720),  "w": 100.0},
			{"pos": Vector2(1050, 720), "w": 100.0},
			{"pos": Vector2(1350, 720), "w": 100.0},
			{"pos": Vector2(1650, 720), "w": 100.0},
			# 서버 랙 (mid, y=580 · sniper 자리)
			{"pos": Vector2(200, 580),  "w": 280.0},
			{"pos": Vector2(600, 580),  "w": 280.0},
			{"pos": Vector2(1000, 580), "w": 280.0},
			{"pos": Vector2(1400, 580), "w": 280.0},
			# Step (mid → top, gap 120)
			{"pos": Vector2(400, 460),  "w": 100.0},
			{"pos": Vector2(800, 460),  "w": 100.0},
			{"pos": Vector2(1200, 460), "w": 100.0},
			# 상층 (drone 영역, gap 120)
			{"pos": Vector2(400, 340),  "w": 140.0},
			{"pos": Vector2(800, 340),  "w": 140.0},
			{"pos": Vector2(1200, 340), "w": 140.0},
		],
		# waves: 트리거 조건과 함께 웨이브 단위 spawn. 땅의 경비는 두 문(왼쪽 60~150, 오른쪽 1836~1880)에서 들어온다.
		# 소프트락 규칙: 드론만 나오는 웨이브는 두지 않는다. "견습 요원"에는 드론이 없어서 웨이브가 비고 다음이 오지 않는다.
		# 방패 근처(300px) 정찰병은 스폰 직후 그 방패의 호위가 된다(StageWaves._assign_wave_escorts).
		"waves": [
			{
				# 두 문을 하나씩 지키고 서 있다. 어느 쪽이든 배전함을 끊으면 그 앞의 경비가 쓰러진다. 요원이 한가운데에서 시작하므로 양쪽에서 겨누는 수를 줄였다.
				"trigger": "immediate",
				"banner":  "WAVE 1",
				"enemies": {
					"patrol": [
						{"pos": Vector2(285, 790), "face": 1, "post": true, "range": 30.0, "ace": false},
						{"pos": Vector2(1806, 790), "face": -1, "post": true, "range": 20.0, "ace": false},
					],
				},
			},
			{
				# 랙 위의 둘은 포탑의 눈앞이다. 끊어 두었으면 나오자마자 쓰러진다.
				"trigger": "prev_half",
				"banner":  "WAVE 2",
				"enemies": {
					"sniper": [Vector2(200, 550.0), Vector2(1480, 550.0)],
				},
			},
			{
				# 오른쪽 문으로 방패와 호위 하나와 자폭병이 들어온다. 왼쪽 배전함은 문의 바로 위라, 거기에 방패병을 들이면 배전함을 뜯는 요원이 문과 방패 사이에 끼인다.
				"trigger": "prev_clear",
				"banner":  "WAVE 3",
				"enemies": {
					"shield": [Vector2(1780, 790.0)],
					"patrol": [{"pos": Vector2(1822, 790.0), "ace": false}],
					"bomber": [Vector2(1860, 790.0)],
				},
			},
			{
				# 위에는 드론 하나. 바닥 한가운데의 호출병은 살려 두면 계속 부른다. 문 옆에 세우면 배전함을 뜯는 요원이 불려 나온 적과 몸이 부딪친다. 부른 것은 문과 전기 구역에서 나오므로, 끊어 두었으면 전기가 맡는다.
				"trigger": "prev_half",
				"banner":  "WAVE 4",
				"enemies": {
					"drone":  [Vector2(1320, 200.0)],
					"caller": [Vector2(1200, 790.0)],
				},
			},
			{
				# 오른쪽 문으로 둘이 나란히, 왼쪽 문으로 자폭병. 오른쪽 랙의 유탄병은 한자리에 머무는 요원에게 던진다.
				"trigger": "prev_clear",
				"banner":  "WAVE 5",
				"enemies": {
					"patrol": [{"pos": Vector2(1838, 790.0), "ace": true, "arms": "mg"}, {"pos": Vector2(1878, 790.0), "ace": false}],
					"grenadier": [Vector2(1400, 550.0)],
					"bomber": [Vector2(80, 790.0)],
				},
			},
			{
				# 두 문으로 한꺼번에 들어온다. 오른쪽에 떨어진 방해 장치가 그쪽의 추와 포탑을 멎게 한다. 끊지 않은 문이 있으면 여기에서 앞뒤로 몰린다.
				"trigger": "prev_clear",
				"banner":  "FINAL WAVE",
				"enemies": {
					# 방패병은 세우지 않는다. 방해 장치가 추를 멎게 한 자리라 등 뒤로 돌아가는 수밖에 없는데 그럴 바닥이 좁다. 익숙한 봇이 이 방에서 쓰러진 열두 번 가운데 다섯 번이 방패병이었다(2026-12-31).
					"patrol": [{"pos": Vector2(100, 790.0), "ace": false}, {"pos": Vector2(1790, 790.0), "ace": false}, {"pos": Vector2(1840, 790.0), "ace": true}],
					# 부숴야만 끝나는 우선 표적. 이 막에서는 맵에 하나만 놓는다.
					"jammer": [{"pos": Vector2(1570, 790.0), "reach": 540.0}],
				},
			},
		],
		# 폴백 enemies (waves 미인식 환경에서도 비슷한 도전이 되도록 합집합 유지)
		"enemies": {
			"patrol": [Vector2(285, 790.0), Vector2(1806, 790.0)],
			"sniper": [Vector2(200, 550.0), Vector2(1480, 550.0)],
			"drone":  [Vector2(1320, 200.0)],
			"bomber": [Vector2(80, 790.0), Vector2(1860, 790.0)],
			"grenadier": [Vector2(1400, 550.0)],
			"shield": [Vector2(960, 790.0)],
			"jammer": [Vector2(1570, 790.0)],
			"caller": [Vector2(1200, 790.0)],
		},
		"rewards": {"xp_orbs": [], "hp_pickups": [Vector2(960, 310.0), Vector2(1000, 550.0), Vector2(600, 550.0), Vector2(200, 550.0), Vector2(1400, 550.0), Vector2(1100, 790.0)]},   # 위층의 가운데, 랙마다 하나, 바닥
		# 떼는 두 문이 아니라 왼쪽에서 둘째 랙(600) 위에 줄지어 내려온다. 셋째 랙은 요원이 시작하는 자리(900)와 가까워 내려오지 못하고, 넷째 랙은 저격수와 유탄병의 자리이다.
		# 한꺼번에 내리면 꿰뚫는 총알 한 발에 모두 쓰러지므로 처음 두 웨이브에는 셋만 오고, 셋째부터는 셋이 먼저 온 다음 나머지가 뒤따른다. 넷째 랙으로 나누어 내려 보니, 두 문을 얻기 전에 양쪽에서 몰려 처음 하는 봇이 여섯 판에 스물일곱 번 쓰러졌다(2026-12-31). 문에서는 물결의 적이 들어오고, 배전함을 끊는 요원이 거기에 있다.
		"rush": [
			{"wave": 0, "after": 6.0, "men": [490.0, 540.0, 590.0]},
			{"wave": 1, "after": 6.0, "men": [490.0, 540.0, 590.0]},
			{"wave": 2, "after": 8.0, "men": [490.0, 540.0, 590.0]},
			{"wave": 2, "after": 11.0, "men": [640.0, 690.0], "next": true},
			{"wave": 3, "after": 6.0, "men": [490.0, 540.0, 590.0]},
			{"wave": 3, "after": 9.0, "men": [640.0, 690.0], "next": true},
			{"wave": 4, "after": 8.0, "men": [490.0, 540.0, 590.0]},
			{"wave": 4, "after": 11.0, "men": [590.0, 640.0, 690.0], "next": true},
		],
		"spikes": [],
		"arena_clear_xp": 5,   # 웨이브 3→6 확장 상향(2026-08-19)
	}

# ─── 10. 핵심부 (ARENA, 보스의 방) ────────────────────────────
# 보스 SENTINEL 과만 싸우는 격납고다. 발판은 바닥에서 꼭대기까지 124~156px 씩 오르는 사다리로 놓였다.
# 방의 양끝(x 480, 1720)에 증기가 나오는 구멍이 하나씩 있고, 그 안쪽(x 720, 1480)에 저마다 배전함이 있다(SentinelSteam).
# 요원은 구멍을 지나가 배전함에 손을 대고, 다시 구멍 너머로 돌아와 보스를 부른다. 함이 출발 자리 옆에 있으면 아무것도 하지 않아도 열린다. 떨어진 보스를 바닥에서 쏘는 줄이 막히지 않도록
# 두 구멍의 둘레 바닥은 비워 두고, 기둥이 서는 자리(가운데에서 32)를 어떤 발판도 가로막지 않는다.
static func _lab() -> Dictionary:
	return {
		"world_type":   "ARENA",
		"world_size":   Vector2(2200.0, 1300.0),
		"player_start": Vector2(240.0, 1160.0),
		"goal_type":    "ENEMY_CLEAR",
		"goal_pos":     Vector2.ZERO,
		"camera_mode":  "ARENA_FOLLOW",
		"ground_y":     1220.0,
		"platforms": [
			# 스텝 (지면 → 중층 도약)
			{"pos": Vector2(160, 1096),  "w": 110.0},
			{"pos": Vector2(620, 1096),  "w": 110.0},
			{"pos": Vector2(1100, 1096), "w": 120.0},
			{"pos": Vector2(1580, 1096), "w": 110.0},
			{"pos": Vector2(2040, 1096), "w": 110.0},
			# 중층
			{"pos": Vector2(340, 952),  "w": 210.0},
			{"pos": Vector2(820, 940),  "w": 180.0},
			{"pos": Vector2(1290, 960), "w": 220.0},
			{"pos": Vector2(1870, 952), "w": 210.0},
			# 상층
			{"pos": Vector2(600, 812),  "w": 160.0},
			{"pos": Vector2(1100, 800), "w": 210.0},
			{"pos": Vector2(1600, 812), "w": 160.0},
			# 정비 데크와 그 사이의 연결 판
			{"pos": Vector2(300, 668),  "w": 280.0},
			{"pos": Vector2(1900, 668), "w": 280.0},
			{"pos": Vector2(700, 600),  "w": 120.0},
			{"pos": Vector2(1500, 600), "w": 120.0},
			# 꼭대기
			{"pos": Vector2(1100, 528), "w": 320.0},
			# 바닥의 해치
			{"pos": Vector2(1100, 1220), "w": 130.0},
		],
		"enemies": {
			"patrol": [], "shield": [], "sniper": [], "drone": [], "bomber": [],
		},
		"rewards": {
			"xp_orbs":    [Vector2(1080, 496.0), Vector2(1120, 496.0)],
			"hp_pickups": [],
		},
		"spikes": [],
		"arena_clear_xp": 6,
		"is_boss_room":   true,
		"boss": {
			"type":  "sentinel",
			"spawn": Vector2(1100.0, 520.0),
		},
		"devices": ["link", "hazard"],
		# won 의 이름이 같아서 어느 쪽을 먼저 이어받든 한 번만 말한다. EN: "Bring it over this vent and I'll hit it with the steam."
		# hint 는 앞선 막에서 증기를 끊기로 한 요원에게만 한다(SentinelSteam.cue). EN: "Shoot that box and the steam blows once, hard. Do it when the enemy's right over it."
		"boxes": [
			{"what": "steam_boss", "box": Vector2(720.0, 1174.0), "vents": [480.0],
				"won": ["sentinel_lure", "SENTINEL은 요원을 따라옵니다. 이 구멍 위로 유인해 주세요. 증기로 떨어뜨리겠습니다.", 4.0],
				"hint": ["sentinel_burn", "저 배전함을 쏘면 구멍에서 증기가 한 번 크게 터집니다. SENTINEL이 그 위에 왔을 때 쏘세요.", 4.4]},
			{"what": "steam_boss", "box": Vector2(1480.0, 1174.0), "vents": [1720.0], "late": 1.6,
				"won": ["sentinel_lure", "SENTINEL은 요원을 따라옵니다. 이 구멍 위로 유인해 주세요. 증기로 떨어뜨리겠습니다.", 4.0],
				"hint": ["sentinel_burn", "저 배전함을 쏘면 구멍에서 증기가 한 번 크게 터집니다. SENTINEL이 그 위에 왔을 때 쏘세요.", 4.4]},
		],
	}

# ─── 11. ??? (HORIZONTAL, hidden archive 유지) ────────────────
static func _hidden() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(4400.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "SEQUENCE",
		"goal_pos":     Vector2.ZERO,
		"camera_mode":  "HORIZONTAL",
		# hidden archive는 _build_hidden_archive가 별도로 처리. platforms/enemies 무시됨.
		"platforms": [],
		"enemies": {"patrol": [], "sniper": [], "drone": [], "bomber": [], "shield": []},
		"rewards": {"xp_orbs": [], "hp_pickups": []},
		"spikes": [],
	}

# ─── 12. 서버 복도 (HORIZONTAL, 막3 전투 · 핵심부 직전) ────────────────
# A2 신규 맵. datacenter(ARENA 웨이브)와 달리 긴 통과형 복도 · 드론·저격을 랙(발판)으로
# 엄폐하며 빠져나간다. (5막: 막3=핵심부. 시야붕괴 onset은 이제 막5 is_late_act · 여기선 재머+거짓렌더 담당.)
# 서버 홀 · 방 체인 3방(2026-08-18 배치 2): 코어 접근 동선 그대로
# 랙 열람실(가볍게) → 서버 홀 본실(원형 계승 · 재머+위장 함정+로어) → 코어 스위치룸
# (재밍 어둠 속 혼성 전투 절정 · 관문 없음 = 재머 파괴가 사실상의 문). 목표 합산 90~120s.
# 재머는 방당 1기(화면당 1기 유지 · §4.1 남발 금지의 정신).
#
# 이 길의 배전함은 바닥의 전기와 포탑을 함께 거느린다(docs/design/act345_spine.md 3절). 바닥이 달아오르면 뛰거나 랙에 올라야 하고, 그 높이를 포탑이 지켜본다.
# 이어받으면 전기가 방패를 떨어뜨리고 포탑이 그 앞을 쏜다. 배전함은 모두 랙과 같은 높이에 있다. 랙에 올라서면 바닥에 선 경비의 머리 너머로 맞는다.
static func _server_hall() -> Dictionary:
	return {"segments": [_server_stacks(), _server_main(), _server_switchroom()]}

# 방1 · 랙 열람실. 랙 위 발판 리듬 학습 + 가벼운 경비.
static func _server_stacks() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3700.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3580.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"devices": ["link", "hazard"],
		"crowd_max":    6,            # 셋은 배전함 하나에 함께 쓰러진다
		# 첫 랙에서 끊으면 두 구역에 선 셋이 한꺼번에 감전되고, 포탑이 건너편 랙의 경비를 쏜다. 저격수와 유탄병이 있는 뒤쪽은 요원의 몫이다.
		# 둘째 배전함은 이어받은 전기를 써 보는 자리다. 방패병은 구역을 건너오다 방패를 떨어뜨리고, 뒤이어 내려온 떼는 건너오다 쓰러진다.
		"boxes": [
			{"what": "spark", "box": Vector2(820, 460), "zones": [{"x": 960.0, "w": 180.0}, {"x": 1240.0, "w": 180.0}],
				"with": [{"what": "gun", "at": Vector2(820, 266), "stand": 600.0, "look": PI - 0.4, "pace": 1.8, "wake": 700.0}]},
			{"what": "spark", "box": Vector2(1700, 460), "zones": [{"x": 1960.0, "w": 180.0}, {"x": 2230.0, "w": 180.0}]},
		],
		"platforms": [
			{"pos": Vector2(650, 470),  "w": 200.0},
			{"pos": Vector2(1250, 470), "w": 200.0},
			{"pos": Vector2(1840, 470), "w": 180.0},
			{"pos": Vector2(2110, 380), "w": 160.0},      # 여기로 넘어가면 방패병의 머리 위를 지난다
			{"pos": Vector2(2860, 470), "w": 160.0},      # 저격수와 같은 높이
			{"pos": Vector2(3150, 470), "w": 200.0},
		],
		# 묻는 것: 위에서 볼 것인가 아래로 지나갈 것인가. 서버 위는 유리하지만, 마지막 서버 밑의 유탄병이 위에 머무는 요원을 노린다.
		# 저격수는 서버의 왼쪽 끝에 세운다. 가운데(3150)에서는 유탄병을 멀리서 쏘고 밑으로 걸어가면 겨누기만 하다 끝났다.
		"enemies": {
			"patrol": [      # 적은 차례대로 첫째, 셋째, 다섯째가 조준병이 된다. 맨 앞의 경비는 둘째에 적어 앞으로만 쏘게 한다
				{"pos": Vector2(1285, 448.0), "face": -1},
				{"pos": Vector2(1000, 600.0), "face": -1, "post": true, "range": 30.0},
				# 전기가 켜지면 경비는 가까운 쪽 끝으로 비켜선다. 둘째 구역의 둘을 가운데(1240)보다 왼쪽에 세워야 함께 왼쪽으로 비켜서고, 끊었을 때 함께 감전된다
				{"pos": Vector2(1170, 600.0), "face": -1, "post": true, "range": 30.0},
				{"pos": Vector2(1225, 600.0), "face": -1, "post": true, "range": 30.0},
				{"pos": Vector2(2110, 358.0), "face": -1},
			],
			"shield": [
				{"pos": Vector2(2130, 600.0), "face": -1},
			],
			"sniper": [Vector2(3080, 438.0)],
			"grenadier": [{"pos": Vector2(3040, 600.0), "face": -1, "post": true}],
		},
		"rewards": {
			"xp_orbs":    [Vector2(1310, 440.0), Vector2(2150, 350.0), Vector2(2900, 440.0)],   # 서버 위 경비의 등 뒤
			"hp_pickups": [Vector2(1100, 570.0), Vector2(1600, 570.0), Vector2(2620, 570.0)],
		},
		"rush": [
			{"x": 940.0, "men": [1400.0, 1450.0, 1500.0]},      # 배전함을 지나면 내려온다. 이어받은 전기를 건너오다 쓰러진다. 포탑이 겨누는 앞쪽에는 떼를 두지 않는다
			{"x": 1990.0, "men": [2385.0, 2435.0, 2485.0, 1610.0]},      # 저격수의 눈이 닿지 않는 데서 끝난다
			{"x": 2975.0, "men": [{"x": 3400.0, "ace": true}, 3445.0, 3490.0]},      # 출구에서 600px 앞이다. 이보다 늦으면 내려서기 전에 요원이 나간다
		],
		"spikes": [],
		"no_spike_fallback": true,
		"route_lines": [
			{"x": 1540.0, "about": "sniper", "who": "veil", "text": "밑에서는 저격수를 못 맞혀요. 같은 높이까지 올라가세요.", "dur": 3.4, "topic": "sniper_level", "hint": 4.0},
		],
	}

# 방2 · 서버 홀 본실(원형 계승). 재머 + 위장 함정 + 드론·저격 · 본 손맛.
static func _server_main() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(4800.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(4680.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"devices": ["link", "hazard"],
		"crowd_max":    6,            # 뒤의 둘은 배전함 하나에 함께 쓰러진다
		# 앞뒤의 배전함이 저마다 랙 밑의 둘과 그 뒤의 방패병을 맡는다. 가운데(1900~3100)는 장치가 닿지 않는 요원의 몫이다.
		# 한 자리에서 묻는 것은 하나로 한다. 포탑(680px)과 저격수(600px)와 떼가 한꺼번에 닿던 자리에서 보통 사람이 거의 다 쓰러졌다.
		"boxes": [
			{"what": "spark", "box": Vector2(830, 460), "zones": [{"x": 1040.0, "w": 180.0}, {"x": 1720.0, "w": 220.0}],
				"with": [{"what": "gun", "at": Vector2(830, 266), "stand": 600.0, "look": PI - 0.4, "pace": 2.0}]},
			{"what": "spark", "box": Vector2(3205, 460), "zones": [{"x": 3500.0, "w": 180.0}, {"x": 4220.0, "w": 200.0}],
				"with": [{"what": "gun", "at": Vector2(3205, 266), "stand": 600.0, "look": PI - 0.4, "pace": 2.6, "wake": 2640.0, "first": "grenadier"}]},      # 방해 장치부터 부숴야 하므로 앞의 포탑보다 느리다
		],
		"held": [{"what": "steam", "at": Vector2(2855, 600), "wake": 2400.0}],      # 막 2의 끝에서 맡긴 증기
		"platforms": [
			# 서버 랙 열. 랙 위(발판)로 드론·저격을 피하거나 유리고지 확보. 지면(540)에서 단순점프로 닿음.
			{"pos": Vector2(600, 470),  "w": 220.0},
			{"pos": Vector2(1050, 470), "w": 200.0},
			{"pos": Vector2(1500, 470), "w": 220.0},
			{"pos": Vector2(2000, 470), "w": 200.0},
			{"pos": Vector2(2500, 470), "w": 220.0},
			{"pos": Vector2(3000, 470), "w": 200.0},
			{"pos": Vector2(3500, 470), "w": 220.0},
			{"pos": Vector2(4050, 470), "w": 220.0},
			# 지면 칸막이(낮은 엄폐)
			{"pos": Vector2(1300, 548), "w": 120.0},
			{"pos": Vector2(2750, 548), "w": 120.0},
		],
		# 묻는 것: 발밑, 머리 위, 서버 위 세 높이 가운데 어디가 비는가. 구간마다 비는 높이가 다르다.
		# 비밀 레버가 있는 서버(2000,470)와 위장 가시 두 자리(2150, 2450)에는 아무도 세우지 않는다.
		"enemies": {
			"patrol": [
				# 전기 구역의 둘은 가운데(1040, 3500)보다 왼쪽에 세운다. 켜지면 가까운 쪽 끝으로 비켜서므로, 오른쪽에 세우면 끊어도 감전되지 않는다
				{"pos": Vector2(975, 600), "face": -1, "post": true, "range": 30.0, "ace": false},
				{"pos": Vector2(1025, 600), "face": -1, "post": true, "range": 30.0, "ace": false},
				{"pos": Vector2(2870, 600), "face": -1, "post": true, "range": 30.0, "ace": false},      # 이 둘은 맡긴 증기의 자리에 선다
				{"pos": Vector2(2930, 600), "face": -1, "post": true, "range": 30.0, "ace": false},
				{"pos": Vector2(3435, 600), "face": -1, "post": true, "range": 30.0, "ace": false},
				{"pos": Vector2(3485, 600), "face": -1, "post": true, "range": 30.0, "ace": false},
			],
			"sniper": [Vector2(1590, 438), Vector2(4140, 438)],      # 앞의 것은 첫 떼를 부르는 선(940)에서, 뒤의 것은 유탄병의 발판에 오르기 전에는 닿지 않는다
			"drone":  [Vector2(4400, 180)],      # 잡지 않으면 끝까지 따라온다. 앞에 두면 방해 장치가 화면을 어둡게 하는 자리까지 따라와 포탑과 겹쳤다
			"shield": [
				{"pos": Vector2(1760, 600), "face": -1},
				{"pos": Vector2(4250, 600), "face": -1},
			],
			"grenadier": [{"pos": Vector2(3540, 448), "face": -1, "post": true}],
			"jammer": [Vector2(3300, 600)],      # 둘째 배전함(3205)을 막는다. 앞의 배전함으로 배운 것을 여기서는 제힘으로 살려야 한다
		},
		# §4 거짓 렌더 2번째 타입 · 위장 함정(가시를 안전한 바닥으로 렌더 강탈). rack@2000 직후 개활
		# 지면. 앞뒤로 내려오는 떼(1800의 선)와 앞의 경비 둘(2870)을 보느라 바닥을 방심하는 지점이다.
		# 항상 붉은 지직거림 tell(원거리 가독) + 근접/신뢰 warm 시 리빌 + 밟으면 실제 dmg2(하드 페널티).
		# server_hall의 deception은 이 1개(재머는 §3 정직-블랙아웃이라 거짓 아님) → 맵당 ≤1(§4.1 드물게).
		"deceit_spikes": [
			{"x": 2150, "w": 120, "dmg": 2},
		],
		# 축 C 재배열 · 완주 홀수 회차 대체 슬롯. 같은 개활 지면(rack 2000 이후) 내 이동이라 공정
		# 조건(주 동선 교차·시선 분산 지점) 유지. "외운 자리(2150)엔 없다."
		"deceit_spikes_alt": [
			{"x": 2450, "w": 120, "dmg": 2},
		],
		"rewards": {
			"gate_orbs":  [Vector2(1980, 194.0), Vector2(2020, 194.0)],   # 삼단 점프로만 닿는 높이(StageRewards.GATE_UP)
			"xp_orbs":    [Vector2(2000, 440), Vector2(3055, 440), Vector2(3555, 438)],
			"hp_pickups": [Vector2(1890, 570), Vector2(2970, 570), Vector2(3720, 570)],      # 싸움마다 그 다음의 쉬는 자리
		},
		"rush": [
			{"x": 940.0, "men": [1262.0, 1302.0, 1342.0, 1410.0]},      # 낮은 칸막이 위에 내려와 이어받은 전기를 건너온다
			{"x": 1800.0, "men": [{"x": 2030.0, "ace": true, "arms": "mg"}, 2075.0, 1500.0, 1545.0]},      # 방패병을 지나면 앞뒤로 내려온다. 뒤의 둘은 이어받은 전기를 건너온다
			{"x": 2320.0, "men": [2590.0, 2660.0, 2710.0, {"kind": "bomber", "x": 2760.0}]},
			{"x": 3680.0, "men": [3920.0, 3970.0, 4020.0, 4070.0]},
			{"x": 4075.0, "men": [{"x": 4400.0, "ace": true}, 4445.0, 4490.0]},      # 출구에서 600px 앞이다. 이보다 늦으면 내려서기 전에 요원이 나간다
		],
		"spikes": [],
	}

# 방3 · 코어 스위치룸. 재머의 어둠 안에서 혼성 조우(방패·드론) · 마커 없이 싸우는 절정.
# 재머를 부수면 시야가 돌아온다(재머 파괴 = 사실상의 문). mid_gate 없음.
static func _server_switchroom() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3900.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3780.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"devices": ["link", "hazard", "weight"],
		# 둘째 배전함은 방해 장치가 막는다. 경비의 등 뒤에 있는 그 장치를 부수면 앞의 전기와 추가 한꺼번에 켜진다.
		# 마지막 구역(2920~3120)은 뒤에서 덮치는 경비가 나오는 자리이다. 끊어 두었으면 나오자마자 감전된다.
		"boxes": [
			{"what": "spark", "box": Vector2(860, 460), "zones": [{"x": 1010.0, "w": 180.0}],
				"with": [{"what": "gun", "at": Vector2(860, 266), "stand": 600.0, "look": PI - 0.4, "pace": 1.3, "wake": 600.0}]},
			{"what": "spark", "box": Vector2(1915, 460), "zones": [{"x": 2420.0, "w": 180.0}, {"x": 3020.0, "w": 200.0}],
				"with": [{"what": "weight", "weights": [2660]}]},
		],
		"held": [{"what": "weight", "at": Vector2(3510, 600), "wake": 3040.0}],      # 막 2의 끝에서 맡긴 프레스
		"platforms": [
			{"pos": Vector2(700, 470),  "w": 200.0},
			{"pos": Vector2(1350, 460), "w": 180.0},
			{"pos": Vector2(1760, 470), "w": 180.0},
			{"pos": Vector2(2060, 380), "w": 180.0},      # 오른쪽 끝에서 뛰어내리면 방해 장치의 앞이다
			{"pos": Vector2(2400, 470), "w": 180.0},
			{"pos": Vector2(2950, 470), "w": 160.0},
			{"pos": Vector2(3300, 470), "w": 180.0},
		],
		# 묻는 것: 표시가 지워진 방에서 무엇을 먼저 부술 것인가. 경비가 방해 장치 앞을 막고, 위의 발판으로 넘어가면 드론이 있다.
		# 방해 장치 앞에는 방패병을 두지 않는다. 전기가 막힌 자리라 방패를 떨어뜨릴 길이 없어서 모두 몸으로 부딪혔다.
		# 비틀기: 앞에서 폭탄병이 뛰어와 걸음을 멈추게 하고, 뒤에서 경비가 쏜다. 방해 장치를 남겨 두고 지나왔다면 그 경비의 표시는 지워져 있다.
		"enemies": {
			"patrol": [
				# 적은 차례대로 첫째와 셋째가 조준병이 된다. 맨 앞의 경비와 유탄병 바로 뒤의 경비는 앞으로만 쏘게 둘째와 넷째에 적는다
				{"pos": Vector2(2130, 600.0), "face": -1, "post": true, "range": 30.0},
				{"pos": Vector2(1010, 600.0), "face": -1, "post": true, "range": 30.0},
				{"pos": Vector2(3640, 600.0), "face": -1, "elite": true},      # 나가는 길을 막는 정예병 하나. 막 4에서 떼를 이끌기 앞서 혼자 만난다
				{"pos": Vector2(3460, 600.0), "face": -1},
			],
			"jammer": [Vector2(2210, 600)],
			"sniper": [],
			"drone":  [Vector2(2060, 240.0)],
			"bomber": [],
			"shield": [{"pos": Vector2(1230, 600.0), "face": -1}],
			"grenadier": [{"pos": Vector2(3290, 448.0), "face": -1, "post": true}],
		},
		"ambushes": [{"x": 3180.0, "enemies": {"patrol": [Vector2(2960, 600)], "bomber": [Vector2(3640, 600)]}}],
		"rewards": {
			"xp_orbs":    [Vector2(1350, 430.0), Vector2(2130, 350.0), Vector2(3235, 440.0)],
			"hp_pickups": [Vector2(1580, 570.0), Vector2(2950, 440.0), Vector2(3360, 440.0)],   # 셋째는 유탄병의 등 뒤
		},
		"rush": [
			{"x": 980.0, "men": [1310.0, 1360.0, 1410.0]},      # 배전함을 지나면 건너편 발판에 내려와 이어받은 전기를 건너온다
			{"x": 1480.0, "men": [{"x": 1720.0, "ace": true, "arms": "mg"}, 1770.0, 1820.0]},
			{"x": 2280.0, "men": [2760.0, 2805.0, {"x": 2850.0, "ace": true}, 1750.0]},      # 방해 장치를 부수고 나면 추와 전기 너머로 내려온다
		],
		"spikes": [],
		"no_spike_fallback": true,
		"route_lines": [
			{"x": 320.0, "who": "veil", "text": "케이블이 다 한쪽으로 가네요. 우리가 가는 쪽이에요.", "dur": 4.0},
		],
	}

# ─── 22. 통제실 복도 (HORIZONTAL, 막3 전투 s6) · 드론+저격 통과형(server_hall 계열) ──
# 막3 전투 풀(s6)의 4번째 선택지. datacenter/server_hall과 같은 적, 핵심부 접근 복도.
# (??? 진실 분기가 항상 보이도록 RouteData에서 hidden을 s6 guaranteed로 둠.)
# 통제 회랑 · 방 체인 3방(2026-08-18 배치 2): 통제실 접근 검증 동선 그대로
# 불이 꺼진 모니터 전실(빈 윤곽) → 통제 회랑 본실(원형 계승 · 위장+시선 거짓) →
# 검증 게이트(clear 존 = "누가 진짜인지 가려내며 정리"의 절정). 목표 합산 90~120s.
static func _control_corridor() -> Dictionary:
	return {"segments": [_control_anteroom(), _control_main(), _control_checkgate()]}

# 방1 · 모니터 전실. 불이 꺼진 방이다. 누군가 VEIL 이 그은 윤곽을 떼어다 빈자리에 세워 두었다(NightStolen).
# 거짓은 첫 만남에 하나, 둘째에 셋, 셋째에 둘, 넷째에 셋 선다. 거짓을 찢으면 그 주인을 VEIL 이 겨눠 주고, 앞에서도 한 발에 쓰러진다.
# 셋째 만남에서는 거짓이 바닥에서 눈을 끄는 동안 진짜 하나가 머리 위에 서 있다. 위로 뛰어오르면 거짓을 건드리지 않고 넘어간다.
static func _control_anteroom() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3500.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3380.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"platforms": [
			{"pos": Vector2(700, 470),  "w": 200.0},
			{"pos": Vector2(1350, 460), "w": 180.0},
			{"pos": Vector2(1680, 470), "w": 140.0},
			{"pos": Vector2(1960, 460), "w": 200.0},
			{"pos": Vector2(3000, 470), "w": 180.0},
		],
		"enemies": {},
		"night": {
			"acts": [
				{"x": 0.0,    "start": Vector2(140.0, 600.0)},
				{"x": 645.0,  "start": Vector2(666.0, 600.0)},
				{"x": 1420.0, "start": Vector2(1500.0, 600.0)},
				{"x": 2420.0, "start": Vector2(2580.0, 600.0)},
			],
			"crew": [2, 3, 3, 4],
			"tough": 5,               # 거짓을 찢지 않고 앞에서 쏘면 다섯 발이다. 사격 계열을 익힌 요원도 세 발이 들어서, 찢는 쪽이 언제나 싸다
			# 벽에 구워 넣은 감시 화면. 켜진 화면의 양 끝이 곧 빛의 양 끝이고, 사이사이의 어두운 틈에는 화면이 없거나 꺼져 있다.
			"lamps": [
				{"act": 0, "pos": Vector2(438.0, 388.0), "reach": 202.0, "foot": 600.0, "bare": false, "screen": true},
				{"act": 1, "pos": Vector2(850.0, 388.0), "aim": Vector2(940.0, 400.0), "reach": 158.0, "foot": 600.0, "bare": false, "screen": true},
				{"act": 1, "pos": Vector2(1178.0, 388.0), "reach": 122.0, "foot": 600.0, "bare": false, "screen": true},
				{"act": 2, "pos": Vector2(2030.0, 388.0), "reach": 130.0, "foot": 600.0, "bare": false, "screen": true},
				{"act": 3, "pos": Vector2(2738.0, 320.0), "reach": 77.0, "foot": 600.0, "bare": false, "screen": true},
			],
			"guards": [
				# ① 몸 없는 윤곽과 윤곽 없는 몸을 한눈에 본다. 주인은 등을 돌리고 있어 안전하다.
				{"act": 0, "pos": Vector2(470.0, 600.0), "face": -1, "post": true, "forged": true, "of": [1]},
				{"act": 0, "pos": Vector2(780.0, 600.0), "face": 1, "post": true},
				# ② 화면 앞에 거짓 셋이 서 있다. 주인 둘은 빛이 끝나는 바로 뒤에 있어서, 거짓을 꿰뚫은 총알이 앞사람까지 쓰러뜨린다.
				#    발판 위의 하나는 화면 앞 밝은 바닥(895~979)에 들어선 요원을 본다. 윤곽이 없는 동안은 겨눌 수 없으므로 거짓부터 찢어야 한다.
				#    맨 뒤의 거짓이 이 사람 것이다. 앞의 거짓이면 손전등이 그쪽으로 들려서 남은 거짓을 비추지 못한다.
				{"act": 1, "pos": Vector2(1090.0, 600.0), "face": 1, "post": true, "forged": true, "of": [5]},
				{"act": 1, "pos": Vector2(1160.0, 600.0), "face": -1, "post": true, "forged": true, "of": [6]},
				{"act": 1, "pos": Vector2(1230.0, 600.0), "face": -1, "post": true, "forged": true, "of": [7]},
				{"act": 1, "pos": Vector2(1318.0, 600.0), "face": -1, "post": true},
				{"act": 1, "pos": Vector2(1376.0, 600.0), "face": -1, "post": true},
				{"act": 1, "pos": Vector2(1290.0, 448.0), "face": -1, "post": true},
				# ③ 바닥의 거짓 둘이 눈을 끄는 동안 진짜 하나는 바로 위의 발판에 서 있다. 밝은 바닥은 그 발판의 밑이라, 위로 가면 빛을 밟지 않고 넘어가 등 뒤로 내려선다.
				#    빛의 끝에서 등을 돌린 하나는 바닥으로 다가온 사람의 몫이고, 그 뒤의 하나는 발판에 가려 위를 보지 못한다.
				#    발판에 선 사람의 거짓을 줄의 맨 뒤에 둔다. 앞에 두면 손전등이 위로 들려서 남은 거짓을 비추지 못한다.
				{"act": 2, "pos": Vector2(1800.0, 600.0), "face": -1, "post": true, "forged": true, "of": [11, 12]},
				{"act": 2, "pos": Vector2(1870.0, 600.0), "face": -1, "post": true, "forged": true, "of": [10]},
				{"act": 2, "pos": Vector2(1876.0, 448.0), "face": -1, "post": true},
				{"act": 2, "pos": Vector2(2120.0, 600.0), "face": 1, "post": true},
				{"act": 2, "pos": Vector2(2200.0, 600.0), "face": -1, "post": true},
				# ④ 거짓 셋이 한 줄로 서 있고 주인 셋은 더 뒤의 어둠에 있다. 바닥의 둘은 거짓을 꿰뚫은 총알이 닿지 않는 데에 있다가 총소리를 듣고 달려온다.
				{"act": 3, "pos": Vector2(2860.0, 600.0), "face": -1, "post": true, "forged": true, "of": [16]},
				{"act": 3, "pos": Vector2(2930.0, 600.0), "face": -1, "post": true, "forged": true, "of": [17]},
				{"act": 3, "pos": Vector2(3000.0, 600.0), "face": -1, "post": true, "forged": true, "of": [18]},
				{"act": 3, "pos": Vector2(2950.0, 446.0), "face": -1, "range": 30.0},
				{"act": 3, "pos": Vector2(3155.0, 600.0), "face": -1, "post": true},
				{"act": 3, "pos": Vector2(3225.0, 600.0), "face": -1, "post": true},
			],
		},
		# 벽의 화면과 방의 불을 움직이는 케이블. 넷째 만남의 거짓 앞에 배전함이 매달려 있다. 쏘아 부수려면 총소리를 세 번 내야 하고, 어둠 속의 둘이 그 소리를 듣고 달려온다. 손을 대면 조용하지만 눈앞까지 가야 한다.
		# 손을 대면 켜져 있던 화면이 번쩍이고 꺼져 그 앞을 지나던 경비가 눈을 가린다. 그 뒤로는 들켜도 불이 켜지지 않고 증원도 오지 않는다.
		"devices": ["link"],
		"boxes": [
			{"what": "lamps", "at": Vector2(2845, 216), "box": Vector2(2845, 514), "glare": true,
				"post": true, "feed": [Vector2(2845, -60), Vector2(2845, 216)], "grips": []},
		],
		"rewards": {
			"xp_orbs":    [Vector2(1405, 430.0), Vector2(1985, 420.0), Vector2(2025, 420.0)],   # 발판 위에 선 경비의 등 뒤
			"hp_pickups": [Vector2(1470, 570.0), Vector2(2480, 570.0)],   # 셋째와 넷째 만남을 앞두고 숨을 고르는 자리
		},
		"spikes": [],
		"no_spike_fallback": true,
	}

# 방2 · 통제 회랑 본실(원형 계승). 위장 방패병 + 시선 거짓 + 드론·저격 · 본 손맛.
static func _control_main() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(4400.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(4280.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"devices": ["link", "hazard", "weight"],
		"crowd_max":    6,            # 앞의 둘은 배전함 하나에 함께 쓰러진다
		# 바닥의 증기와 천장의 화물 추를 배전함 하나가 함께 거느린다. 이어받으면 김이 먼저 솟아 하나를 띄우고, 추가 뒤따라 떨어져 하나를 깐다.
		# 끊으면 가벼운 차림의 경비 셋이 장치의 뒤로 내려와 달려온다. 요원이 쏘는 동안, 김과 추를 피하지 못한 적은 VEIL이 잡는다.
		# 전에는 방패병이 내려왔는데, 다른 적과 겹치면 요원이 방패에 몸으로 부딪히기만 했다.
		# 가운데의 둘(2430, 2476)과 그 뒤에 떨어져 선 하나(2920)는 요원의 몫이다. 누가 방패를 숨겼는지 가려내는 동안 장치가 끼어들지 않는다.
		"boxes": [
			{"what": "steam", "box": Vector2(1706, 460), "vents": [1915, 2205], "with": [{"what": "weight", "weights": [1815]}],
				"crowd": [["patrol", Vector2(2260, 600), {"face": -1, "swarm": true}, 1.4], ["patrol", Vector2(2260, 600), {"face": -1, "swarm": true, "gem": false}, 1.7], ["patrol", Vector2(2260, 600), {"face": -1, "swarm": true, "gem": false}, 2.0]]},
			{"what": "steam", "box": Vector2(3208, 460), "vents": [3425], "with": [{"what": "weight", "weights": [3320, 3790]}],
				"crowd": [["patrol", Vector2(4000, 600), {"face": -1, "swarm": true}, 1.6], ["patrol", Vector2(4000, 600), {"face": -1, "swarm": true, "gem": false}, 1.9], ["patrol", Vector2(4000, 600), {"face": -1, "swarm": true, "gem": false}, 2.2]]},
		],
		"held": [{"what": "gun", "at": Vector2(2400, 290), "wake": 2000.0}],      # 막 1의 끝에서 맡긴 포탑
		"platforms": [
			{"pos": Vector2(620, 470),  "w": 210.0},
			{"pos": Vector2(1080, 470), "w": 200.0},
			{"pos": Vector2(1560, 470), "w": 210.0},
			{"pos": Vector2(2060, 470), "w": 200.0},
			{"pos": Vector2(2560, 470), "w": 210.0},
			{"pos": Vector2(3060, 470), "w": 200.0},
			{"pos": Vector2(3600, 470), "w": 210.0},
			{"pos": Vector2(1320, 548), "w": 120.0},
			{"pos": Vector2(2820, 548), "w": 120.0},
		],
		# 묻는 것: 가운데에 선 경비 셋 가운데 누가 방패를 숨기고 있는가. 둘(2430, 2476)은 진짜이고, 떨어져 선 마지막(2920)이 위장이다.
		# 하트 셋으로 들어온 사람이 거의 늘 쓰러지던 방이라, 떼와 겹치던 저격수 둘과 유탄병과 드론을 뺐다. 적의 수는 줄이지 않고 떼로 채웠다.
		"enemies": {
			# 첫 patrol(900)은 feigns로 이전 · "딴 데 보는 척" 정찰병(§4 시선 거짓). 나머지는 정상.
			# 적힌 차례대로 셋에 둘이 조준병이 된다(StageWaves._ace_next). 가운데의 앞사람(2430)이 위장한 적과 똑같은 정찰병으로 보이도록 3482를 맨 앞에 적었다.
			# 그 옆(2476)은 가벼운 차림이다. 조준병을 세웠더니 처음 하는 사람을 흉내 낸 봇이 2000쯤에서 먼 데서 쏘는 총에 많이 맞았다.
			# 배전함 곁의 셋(1790, 1860, 3482)은 등을 돌리고 있고 총소리에도 돌아보지 않는다. 앞의 싸움이 끝나기 전에 끼어들지 않게 한 것이다.
			"patrol": [
				{"pos": Vector2(3482, 600.0), "face": 1, "post": true, "deaf": true, "range": 10.0},
				{"pos": Vector2(2430, 600.0), "face": -1, "post": true, "range": 20.0},
				{"pos": Vector2(2476, 600.0), "face": -1, "post": true, "swarm": true, "range": 20.0},
				{"pos": Vector2(1790, 600.0), "face": 1, "post": true, "deaf": true, "swarm": true, "range": 20.0},
				{"pos": Vector2(1860, 600.0), "face": 1, "post": true, "deaf": true, "swarm": true, "range": 20.0},
			],
			"sniper": [],
			"drone":  [],
			"bomber": [],
			"shield": [],
			"grenadier": [],
		},
		# §4 거짓 렌더 3번째 타입 · 시선 거짓(딴 데 보는 척 기습). 회랑 초입(900)의 정찰병이 각성을 숨긴 채
		# 정지·플레이어 반대로 응시(안전해 보임)하다, 접근하면(170) 홱 돌아 기습. 붉은 지직거림 tell로
		# "저 경비는 이상하다"가 원거리에 읽힘(주의하면 우회/선제). 위장 적(2920)과 2020px 이격 · 회랑 =
		# 라이벌이 적을 가지고 노는 구간(종류 거짓 + 시선 거짓 2타입). 맵당 소수(§4.1 드물게).
		# 떼는 서 있는 적과 배전함이 없는 자리에만 내려온다. 줄마다 셋에서 여섯이다.
		# 첫 두 줄은 딴청(900)과 겹치므로 넷과 셋만 둔다.
		"rush": [
			{"x": 560.0, "men": [785.0, 830.0, 875.0, {"kind": "bomber", "x": 1000.0}]},
			{"x": 900.0, "men": [1122.0, 1164.0, 1210.0]},
			# 셋이 좁은 발판(1455~1665) 하나에 내려선다. 로봇을 맨 먼저 내리면 베테랑 요원에게 더 오는 사람이 설 자리가 나지 않아 12초를 기다린다.
			{"x": 1340.0, "men": [1565.0, 1605.0, {"x": 1645.0, "ace": true, "arms": "mg"}]},
			# 나가는 길의 두 무리는 잇따라 온다. 뒤의 것은 앞의 것이 줄어들면 내려온다. 전에는 문 앞(3900)에서 불러서, 내려서기 전에 요원이 나갔다.
			{"x": 3640.0, "men": [{"x": 3910.0, "ace": true}, 3955.0, 4000.0, 4045.0, 4090.0, {"kind": "grenadier", "x": 4150.0}]},
			{"x": 3670.0, "men": [4020.0, 4065.0, {"kind": "bomber", "x": 4195.0}]},
		],
		"feigns": [
			{"pos": Vector2(900, 600.0)},
		],
		# §4 거짓 렌더(라이벌 VEIL): 정찰병으로 위장한 방패병. 진짜 둘(2430, 2476)을 지난 다음에 홀로 서 있다.
		# 멀리선 붉은 지직거림 tell로 "저건 이상하다"가 읽히고, 정찰병인 줄 알고 정면 사격하면 방패에 튕기며
		# 정체가 드러난다("적 종류 둔갑", §4). 방패병(HP3)이라 1방에 안 죽어 위장이 실제로 손해로 이어진다
		# (정면 낭비 사격 → 접근 허용). tell을 미리 보면 처음부터 측면/대시로 상대. 막3부터(§6).
		"deceits": [
			{"pos": Vector2(2920, 600.0), "true": "shield", "as": "patrol", "face": -1, "post": true, "range": 40.0},   # 앞의 둘과 싸우는 자리까지 걸어 나오지 않는다
		],
		# 완주한 횟수가 홀수인 판의 자리. 첫 판에서는 셋 가운데 마지막이 거짓이고 배전함 뒤의 경비(3482)는 믿어도 되는 사람이었다.
		# 이번에는 2920이 비어 있다. 거짓은 배전함 바로 뒤에 서서, 외운 대로 멀리서 쏘는 탄을 방패로 받는다.
		# 그 앞(2950~3200)이 비어 있어서, 방패를 알아본 사람은 그리로 물러나 끌어내 싸울 수 있다.
		"deceits_alt": [
			{"pos": Vector2(3290, 600.0), "true": "shield", "as": "patrol", "face": -1},
		],
		# 딴청은 첫머리(900)에서 가운데의 둘을 지난 자리로 옮긴다. 회복(2700)을 집으러 가는 길이라 마음을 놓기 쉽다.
		# 전에 서 있던 마지막 복도(4000)에는 이제 떼가 내려온다. 앞이 비어 있어 멀리서부터 지직거리는 것이 보이고,
		# 위의 발판(2560)이 맡긴 포탑의 총알을 가려서 요원이 오기 전에 쓰러지지 않는다.
		"feigns_alt": [
			{"pos": Vector2(2715, 600.0)},
		],
		"rewards": {
			"gate_orbs":  [Vector2(2580, 194.0), Vector2(2620, 194.0)],   # 삼단 점프로만 닿는 높이(StageRewards.GATE_UP)
			"xp_orbs":    [Vector2(1510, 440.0), Vector2(1610, 440.0), Vector2(2015, 440.0), Vector2(2115, 440.0), Vector2(2560, 440.0), Vector2(3015, 440.0), Vector2(3115, 438.0), Vector2(3560, 440.0), Vector2(3660, 440.0)],   # 발판마다 둘씩. 떼는 경험치를 무리에서 하나만 남기므로 여기서 채운다
			"hp_pickups": [Vector2(1080, 440.0), Vector2(2700, 570.0), Vector2(3700, 570.0)],   # 싸움마다 그 다음에 쉬는 자리
		},
		"spikes": [],
		# 불이 꺼진 앞방에서는 딴청을 부리는 경비가 없어졌다. 이 길에서 처음 만나는 데가 여기(900)이므로 앞방에 있던 말을 옮겨 왔다.
		"route_lines": [
			{"x": 340.0, "about": "fake", "who": "veil", "text": "빨갛게 지직거리는 경비는 조심하세요. 보이는 거랑 다를 수 있어요.", "dur": 3.4, "topic": "fake"},
		],
	}

# 방3 · 검증 게이트. 게이트 앞 검증 구역을 정리해야 개방(clear 존). 위장 방패병은 존 *앞*에
# (존 가드에 방패·위장 금지 = 정면 교착 소프트락 규칙) · "가려내며 전진"의 절정.
static func _control_checkgate() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(4000.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3880.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"mid_gate": {"x": 3760.0, "mode": "clear", "zone": [3200.0, 3700.0], "own_hint": true},
		"devices": ["link", "hazard", "weight"],
		# 첫 배전함은 구멍 둘과 추 하나로 이어받은 김이 무엇을 하는지 보여 준다. 둘째 배전함의 김은 방패병을 띄우고, 요원이 타면 높은 선반까지 올려 준다.
		# 맨 뒤의 구멍(3210)은 노란 선에 걸쳐 있다. 앞에서 끊어 두면 문 앞의 경비가 달려 나오다가 떠오르고, 두고 오면 저격수의 조준선 속에서 요원이 그 위를 지난다.
		# 거기에 추를 달면 끊은 판에서 쇠줄이 끊어진 추가 길을 막고 누워, 요원의 총알을 가리고 저격수만 살려 두었다.
		"boxes": [
			{"what": "steam", "box": Vector2(850, 460), "vents": [1060, 1250], "with": [{"what": "weight", "weights": [945]}],
				"crowd": [["patrol", Vector2(1290, 600), {"face": -1}, 1.6]]},
			{"what": "steam", "box": Vector2(1960, 460), "vents": [2120, 2300, 3210]},
		],
		"held": [{"what": "spark", "at": Vector2(3080, 600), "wake": 2700.0}],      # 막 2의 끝에서 맡긴 전기
		"platforms": [
			{"pos": Vector2(700, 470),  "w": 200.0},
			{"pos": Vector2(1560, 470), "w": 180.0},
			{"pos": Vector2(2480, 330), "w": 180.0},   # 높은 선반. 이어받은 김(2300)을 타거나 다음 발판(2600)에서 되돌아 뛰면 닿는다. 적은 없고 경험치만 있다
			{"pos": Vector2(2600, 460), "w": 180.0},
			# 접근 엄폐(2026-08-21 사용자 "대놓고 한 번 맞고 지나가라는 거냐"): 2600→3440이
			# 840px 무엄폐 평지라 존 교전 개시 = 확정 피격이었다. 낮은 발판 = 저격 LoS 차단
			# (발판이 탄·시선을 막음) + 교전 개시 거점. 밑에 붙으면 저격이 못 본다.
			# 두 발판은 높이가 같다. 저격수의 발판이 더 높으면 여기에 올라서서 쏜 총알이 저격수의 발밑에 박힌다.
			{"pos": Vector2(3040, 510), "w": 280.0},
			{"pos": Vector2(3440, 510), "w": 180.0},   # 검증 구역 상단(저격 배점)
		],
		# 가운데에서 묻는 것: 두 구멍 사이의 방패병을 김으로 띄울 것인가, 김을 타고 그 위를 넘을 것인가.
		# 문 앞에서 묻는 것: 넷을 어떤 순서로 끊을 것인가. 저격수, 가까운 경비, 먼 경비, 마지막에 달려오는 폭탄병이 한 구역에 있다.
		"enemies": {
			"patrol": [
				# 배전함 곁의 둘은 등을 돌리고 총소리에도 돌아보지 않는다. 이쪽을 보고 서 있으면 앞에서 떼와 싸우는 동안 조준병이 함께 겨눈다
				{"pos": Vector2(930, 600.0), "face": 1, "post": true, "range": 20.0, "deaf": true, "ace": false},
				{"pos": Vector2(1004, 600.0), "face": 1, "post": true, "range": 20.0, "deaf": true, "ace": false},
				{"pos": Vector2(3310, 600.0), "face": -1, "range": 40.0},
				{"pos": Vector2(3550, 600.0), "face": -1, "range": 30.0, "elite": true},      # 문을 지키는 넷 가운데 하나가 정예병이다
			],
			"sniper": [Vector2(3440, 488.0)],
			"drone":  [],
			# 자폭병은 존의 뒤쪽(3650)에 세운다. 교전 개시 순간 즉시 돌진하지 않고, 존 깊숙이
			# 밀고 들어갈 때 2파로 온다(원거리 1샷 답을 낼 시간이 생김).
			"bomber": [{"pos": Vector2(3655, 600.0), "face": -1, "range": 30.0}],
			"shield": [{"pos": Vector2(2180, 600.0), "face": -1, "range": 20.0}],
		},
		# 떼는 첫 배전함의 싸움 앞뒤에서만 내려온다. 그 싸움과 겹치게 두었더니(1120) 보통 솜씨의 봇이 열에 넷은 거기에서 쓰러졌다.
		# 두 방패병 사이에 서 있던 경비(2520)는 뺐다. 앞의 방패병과 겨루는 동안 함께 쏘아서 보통 솜씨의 봇이 둘에 하나는 쓰러졌다.
		# 그 자리에는 첫 방패병을 넘은 다음에 내려오는 가벼운 넷이 온다. 위장한 방패병(2870)은 제자리를 지키게 해서 그 싸움에 끼어들지 않는다.
		"rush": [
			{"x": 380.0, "men": [660.0, 710.0, {"kind": "bomber", "x": 760.0}]},
			{"x": 1400.0, "men": [{"x": 1625.0, "ace": true, "arms": "mg"}, 1775.0, 1820.0, 1865.0]},
			{"x": 2300.0, "men": [2605.0, 2650.0, 2715.0, {"x": 2760.0, "ace": true}]},
		],
		"deceits": [
			{"pos": Vector2(2870, 600.0), "true": "shield", "as": "patrol", "face": -1, "post": true, "range": 40.0},
		],
		# 완주한 횟수가 홀수인 판의 자리. 첫 판에서는 2870을 넘기고 나면 저격수의 조준선을 피해 3040 발판 밑으로 뛰어들었다.
		# 이번에는 그 그늘을 먼저 차지하고 있다. 2780보다 왼쪽은 저격수가 발판 끝까지 나와도 닿지 않으므로, 알아본 사람은 거기에서 방패를 넘을 때를 고를 수 있다.
		"deceits_alt": [
			{"pos": Vector2(3080, 600.0), "true": "shield", "as": "patrol", "face": -1, "post": true, "range": 40.0},
		],
		"rewards": {
			"xp_orbs":    [Vector2(2450, 290.0), Vector2(2480, 290.0), Vector2(2510, 290.0), Vector2(2600, 430.0)],
			"hp_pickups": [Vector2(1340, 570.0), Vector2(1890, 570.0), Vector2(2820, 570.0)],   # 싸움마다 그 다음에 하나. 맨 뒤의 것은 위장한 방패병의 등 뒤이고, 다회차에는 그 앞이라 집으려면 방패를 마주 본다
		},
		"spikes": [],
		"no_spike_fallback": true,
		"route_lines": [
			{"x": 2450.0, "about": "line", "who": "veil", "text": "노란 선 안에 있는 경비만 잡으면 문이 열립니다.", "dur": 3.6, "hint": 5.0},
		],
	}
