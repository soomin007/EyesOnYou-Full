class_name MapsEscape
extends RefCounted

# 탈출 계열 맵의 배치 자료. 비상 탈출로, 봉쇄 게이트(반출), 붕괴 회랑(파기), 정비 통로(은닉), 무인 회랑(잔류).
# 게임은 이 파일을 직접 부르지 않고 MapData.get_layout 으로 읽는다. 사전의 키 뜻과 맵을 새로 넣는 순서는
# scripts/MapData.gd 머리말에 있다.

# ─── 9. 비상 탈출로 (HORIZONTAL, 짧음) ─────────────────────────
static func _escape() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		# 사용자: 터널 바깥(=_TUNNEL_END_X 1600 이후) 구간 좀 더 길게. 3000 → 3800.
		"world_size":   Vector2(3800.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3680.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"platforms": [
			# 터널 안
			{"pos": Vector2(400, 520),  "w": 240.0},
			{"pos": Vector2(800, 480),  "w": 240.0},
			{"pos": Vector2(1200, 520), "w": 240.0},
			# 터널 출구 ~ 야경 구간
			{"pos": Vector2(1600, 480), "w": 240.0},
			{"pos": Vector2(2000, 520), "w": 240.0},
			{"pos": Vector2(2400, 480), "w": 240.0},
			{"pos": Vector2(2800, 520), "w": 240.0},
			{"pos": Vector2(3200, 480), "w": 240.0},
			{"pos": Vector2(3500, 520), "w": 200.0},
		],
		"enemies": {
			# 사용자: 패트롤 2마리만, 모두 터널 안(_TUNNEL_END_X = 1600 이내)에서.
			# 터널 빠져나오면 적 없는 야경 · "숨 고르기" 톤 강화.
			"patrol": [
				{"pos": Vector2(600, 600), "face": 1},
				{"pos": Vector2(1100, 600), "face": -1},
			],
		},
		"rewards": {"xp_orbs": [], "hp_pickups": []},
		"spikes": [],
	}

# ─── 9-b. 처리별 탈출 4종(replay_support_plan §3.2) ───
# 룰과 톤을 처리 선택이 정한다. s14 배타, RouteData disposal 키로 1종만 풀 진입.
# 네 길은 모두 이번 판에 지나온 자리를 다시 지나고, 고른 것이 그 자리를 어떻게 바꾸었는지를 보여 준다(2026-12-28, docs/design/escapes.md).
#   반출   지나온 방 둘을 거꾸로 뛰고, 타고 온 열차로 되돌아 나가, 밖으로 나가는 셔터 다섯을 뚫는다.
#   파기   지나온 방이 터지고, 복도가 내려앉고, 승강로에 불이 올라오고, 터널을 나오면 야경이다.
#   은닉   불 꺼진 갱도로 내려가, 올 때 넘은 담을 거꾸로 넘어 숲으로 걸어 들어간다.
#   잔류   문이 다 열려 있다. 열차를 천천히 타고, 맨 처음의 방(외곽 진입로)을 거꾸로 걸어 나가다가 연결이 끊긴다.

# 반출 = 봉쇄 돌파. 드라이브가 신호를 내므로 남은 경비가 모두 몰려온다. 온 길을 거꾸로 뛰고, 이번 판에 빼앗은 장치들이 앞을 쓸어 준다(MapsHome).
# 방1 막 4에서 지난 방 → 방2 막 3에서 지난 방 → 방3 타고 들어온 열차의 지붕 → 방4 밖으로 나가는 봉쇄 셔터 다섯.
static func _escape_extract() -> Dictionary:
	var way: Array[String] = MapsHome.passed()
	return {"segments": [_extract_first(way[0]), _extract_second(way[1]), _extract_rails(), _extract_gates()]}

# 처음 뛰는 방. 셋이 길을 막고, 가운데를 지나면 뒤에서도 내려온다.
static func _extract_first(rid: String) -> Dictionary:
	var room: Dictionary = MapsHome.back(rid, {})
	var at := Vector2((room["player_start"] as Vector2).x, (room["goal_pos"] as Vector2).x)
	return MapsHome.back(rid, {
		"enemies": MapsHome.guards(room, {
			"patrol": [[0.25], [0.29], [0.55], [0.58], [0.61]],
			"shield": [[0.51]],
			"bomber": [[0.40], [0.72]],
			"drone": [[0.45, 250.0], [0.80, 240.0]],
		}),
		"ambushes": [{"x": lerpf(at.x, at.y, 0.62), "enemies": {"patrol": [Vector2(MapsHome.spot(room, 0.50), 600.0), Vector2(MapsHome.spot(room, 0.47), 600.0)]}}],
		"crowd_max": 7,
		"route_lines": [
			{"x_left": lerpf(at.x, at.y, 0.16), "ours": true, "who": "veil", "text": "아까 뺏어 둔 장치들, 아직 제 거예요. 앞은 저도 같이 쏠게요.", "dur": 3.6},
			{"x_left": lerpf(at.x, at.y, 0.72), "who": "veil", "text": "뒤에서도 옵니다. 계속 뛰세요!", "dur": 2.4},
		],
		"alarm": true,
		"rewards": {"xp_orbs": [], "hp_pickups": [Vector2(MapsHome.spot(room, 0.90), 570.0)]},
	})

# 두 번째 방. 짧고 빽빽하다. 방패병과 그 뒤의 유탄병을 뚫으면 선로로 내려가는 문이다.
static func _extract_second(rid: String) -> Dictionary:
	var room: Dictionary = MapsHome.back(rid, {})
	var at := Vector2((room["player_start"] as Vector2).x, (room["goal_pos"] as Vector2).x)
	return MapsHome.back(rid, {
		"enemies": MapsHome.guards(room, {
			"grenadier": [[MapsHome.lob(rid)]],
			"shield": [[0.70]],
			"patrol": [[0.32], [0.36], [0.40], [0.81], [0.85]],
			"bomber": [[0.55]],
		}),
		"crowd_max": 7,
		"route_lines": [
			{"x_left": lerpf(at.x, at.y, 0.45), "who": "veil", "text": "이 밑이 선로입니다. 올 때 탔던 열차를 불러 놨어요.", "dur": 3.4},
		],
		"alarm": true,
	})

# 타고 들어온 열차로 되돌아 나간다(scripts/cut/CutHome.gd). 선로를 막은 무리는 열차가 쓸고, 다리 위의 경비는 지붕으로 뛰어내린다.
static func _extract_rails() -> Dictionary:
	return MapsHome.turn("route_subway", 1, 170.0, 0.0, {
		"hall": "res://scripts/cut/CutHome.gd",
		"devices": ["link", "barrier", "still"],
		"crowd_max": 8,
		"ours": [{"what": "gun", "at": Vector2(12820.0, 150.0)}],
		"enemies": {
			"patrol": [
				{"pos": Vector2(12390, 420), "face": 1}, {"pos": Vector2(12330, 420), "face": 1}, {"pos": Vector2(12050, 420), "face": 1},
				{"pos": Vector2(9240, 150), "face": 1, "post": true, "lead": 150.0},
				{"pos": Vector2(6120, 150), "face": 1, "post": true, "lead": 210.0},
				{"pos": Vector2(4840, 150), "face": 1, "post": true, "lead": 190.0}, {"pos": Vector2(4640, 150), "face": 1, "post": true, "lead": 230.0},
				# 열차가 쓸고 가는 무리
				{"pos": Vector2(9700, 420), "face": 1, "post": true}, {"pos": Vector2(9620, 420), "face": 1, "post": true}, {"pos": Vector2(9540, 420), "face": 1, "post": true},
				{"pos": Vector2(7000, 420), "face": 1, "post": true}, {"pos": Vector2(6930, 420), "face": 1, "post": true},
				{"pos": Vector2(5300, 420), "face": 1, "post": true}, {"pos": Vector2(5220, 420), "face": 1, "post": true}, {"pos": Vector2(5140, 420), "face": 1, "post": true},
				{"pos": Vector2(1020, 420), "face": 1}, {"pos": Vector2(780, 420), "face": 1}, {"pos": Vector2(930, 258), "face": 1, "post": true},
				{"pos": Vector2(3080, 420), "face": 1, "post": true}, {"pos": Vector2(3010, 420), "face": 1, "post": true}, {"pos": Vector2(2940, 420), "face": 1, "post": true},
			],
			"shield": [{"pos": Vector2(5940, 150), "face": 1, "post": true, "lead": 230.0}, {"pos": Vector2(3150, 420), "face": 1, "post": true}],
		},
		"ride_lines": [
			[12700.0, "veil", "열차 지붕에 올라타세요. 이번에는 거꾸로 달립니다.", 3.0],
			[11000.0, "veil", "왼쪽에 노란 철골입니다. 점프하세요!", 2.0],
			# 선로의 첫 무리(9700)와 다리에서 뛰어내릴 첫 경비(9240)가 함께 보일 때 말한다. 전에는 둘 다 지나간 8200 에서 "위에서 내려옵니다"라고 해서,
			# 그 말을 듣고 보면 경비는 선로에 서 있다가 열차에 치이고 있었다(2027-01-01 사용자).
			[10300.0, "veil", "선로에 있는 경비는 열차가 치고 갑니다. 지붕으로 뛰어내리는 경비만 쏘세요.", 3.8],
			[3300.0, "veil", "도착했습니다. 문은 지나가시는 대로 제가 닫을게요.", 2.8],
		],
		"rewards": {"xp_orbs": [], "hp_pickups": [Vector2(11800.0, 308.0)]},
	})

# 마지막 관문. 막는 쪽이 위에 있는 다섯 단을 밀고 올라간다. 단은 갈수록 짧아져 다음 셔터가 점점 빨리 다가온다.
# 단 하나의 높이 90 은 한 번 뛰어 오르는 높이(104)보다 낮고, 적이 뛰어오르는 높이(EnemyFooting)에도 든다.
# 단의 앞면은 탄을 막고, 곧게 나간 탄은 수평으로만 난다. 밑에서는 뛰어야 위를 맞히고 위에서도 턱 밑은 맞히지 못하므로,
# 단을 하나씩 빼앗으며 싸우게 된다.
static func _extract_gates() -> Dictionary:
	const GY: float = 1050.0
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3800.0, 1170.0),
		"ground_y":     GY,
		"player_start": Vector2(140.0, 990.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3680.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"camera_steps": true,
		# 단마다 셔터가 하나씩 있다(왼쪽부터 5, 4, 3, 2, 1). 그 자리는 Escapes.lockdown 이 이 자료에서 읽는다.
		# 단의 길이는 760, 720, 650, 560 으로 줄어든다.
		"hurdles": [
			MapData.terrace(600.0, 1360.0, 960.0, GY),
			MapData.terrace(1360.0, 2080.0, 870.0, GY),
			MapData.terrace(2080.0, 2730.0, 780.0, GY),
			MapData.terrace(2730.0, 3290.0, 690.0, GY),
			MapData.terrace(3290.0, 3900.0, 600.0, GY),
		],
		# 발판의 윗면은 모두 다음 단의 바닥과 높이가 같다. 올라서면 위 단의 적과 눈높이가 맞아 서로 쏠 수 있다.
		# 30px 만 높아도 요원의 탄은 적의 머리 위로 지나가고, 30px 낮으면 턱에 박힌다. 방패병의 머리 위로 지나가는 윗길이기도 하다.
		"platforms": [
			{"pos": Vector2(1120, 882), "w": 240.0},
			{"pos": Vector2(1580, 792), "w": 180.0},
			{"pos": Vector2(1900, 792), "w": 140.0},
			{"pos": Vector2(2290, 702), "w": 140.0},
			{"pos": Vector2(2400, 612), "w": 120.0},   # 드론이 뜬 자리의 회복
			{"pos": Vector2(2540, 702), "w": 220.0},
			{"pos": Vector2(2960, 612), "w": 200.0},   # 마지막 유탄병과 눈높이가 맞는다
		],
		# 묻는 것: 총력으로 막을 때 어디를 먼저 뚫을 것인가. 드라이브가 위치를 흘리므로 모두 이쪽을 보고 기다린다.
		# 가장 붐비는 방이라 한 화면의 적 수 한도를 여기만 하나 올린다.
		"crowd_max": 6,
		"enemies": {
			"patrol": [
				{"pos": Vector2(900, 960), "face": -1},
				{"pos": Vector2(1190, 860), "face": -1, "post": true},
				{"pos": Vector2(1220, 960), "face": -1},
				{"pos": Vector2(1630, 770), "face": -1, "post": true},   # 방패병 머리 위의 사수
				{"pos": Vector2(2600, 680), "face": -1, "post": true},
				{"pos": Vector2(2650, 780), "face": -1},
				{"pos": Vector2(3180, 690), "face": -1},
			],
			"drone":  [Vector2(2400, 480.0), Vector2(3100, 390.0)],
			"bomber": [{"pos": Vector2(1950, 870), "face": -1}, {"pos": Vector2(3420, 600), "face": -1}],
			# 방패병은 턱에서 210 뒤까지만 나온다. 밀치기(150)가 턱 끝에 닿으면 올라설 자리가 없다.
			"shield": [
				{"pos": Vector2(1630, 870), "face": -1, "post": true, "range": 60.0},
				{"pos": Vector2(3000, 690), "face": -1, "post": true, "range": 60.0},
			],
			"grenadier": [
				{"pos": Vector2(2170, 780), "face": -1, "post": true},
				{"pos": Vector2(3510, 600), "face": -1, "post": true},
			],
		},
		# 비틀기: 앞만 막는 것이 아니다. 셋째 단의 가운데에 서면, 방금 올라온 턱으로 뒤에서도 따라 올라온다.
		"ambushes": [{"x": 2540.0, "enemies": {"patrol": [Vector2(2230, 780)], "bomber": [Vector2(2150, 780)]}}],
		# 드라이브가 위치를 흘려 경비가 미리 아는 길이다. 들어서면서 그 이유를 말하고, 마지막 문 앞에서 마무리한다.
		# 옛 VEIL 은 최종 보스전에서 끝났으므로 탈출하는 네 길 어디에서도 말하지 않는다(2026-12-28 지적).
		"route_lines": [
			{"x": 320.0,  "who": "veil",  "text": "드라이브가 신호를 내보내서 경비들이 우리 위치를 알아요. 숨지 말고 먼저 쏘세요.", "dur": 4.2},
			{"x": 3150.0, "who": "veil",  "text": "마지막 셔터입니다. 뛰세요!", "dur": 3.0},
		],
		"rewards": {"xp_orbs": [], "hp_pickups": [Vector2(2400, 580.0)]},
		"spikes": [],
	}

# 파기 = 시설이 무너진다. 드라이브가 지하에서 탔으므로 무너지는 것이 아래에서 위로 번진다.
# 방1 이번 판에 지난 방(장치가 터진다) → 방2 정비 복도(천장이 따라 내려앉는다) → 방3 승강로(불이 층층이 올라온다) → 방4 지상 터널과 야경.
# 쫓기는 동안에는 강화된 적을 두지 않는다. 말은 위험을 알릴 때만 하고, VEIL 의 마무리는 바깥에서 나온다.
static func _escape_destroy() -> Dictionary:
	return {"segments": [_escape_destroy_first(MapsHome.passed()[0]), _escape_destroy_mezz(), _escape_destroy_shaft(), _escape_destroy_surface()]}

# 방1 · 이번 판에 지난 방. 드라이브가 타자마자 시설의 제어가 풀려 장치가 터지고 천장이 떨어진다(scripts/cut/CutBlaze.gd). 경비도 달아나는 중이다.
static func _escape_destroy_first(rid: String) -> Dictionary:
	var room: Dictionary = MapsHome.back(rid, {})
	var at := Vector2((room["player_start"] as Vector2).x, (room["goal_pos"] as Vector2).x)
	return MapsHome.back(rid, {
		"hall": "res://scripts/cut/CutBlaze.gd",
		"blown": room["ours"],
		"ours": [],
		"enemies": MapsHome.guards(room, {"patrol": [[0.34], [0.62], [0.66]]}),
		"route_lines": [
			{"x_left": lerpf(at.x, at.y, 0.30), "who": "veil", "text": "드라이브에 묶여 있던 장치가 다 풀렸습니다. 이제 제 말도 안 들어요.", "dur": 3.6},
		],
	})

# 방3 · 승강로(VERTICAL_UP). 아래에서 불이 층층이 올라온다(scripts/cut/CutShaft.gd).
# 점프 등급은 watchtower 문법(S=Δ95 / D=Δ130, Δ160+ 금지). 붕괴 속도 60 < 등반 체감 ~100:
# 계속 오르면 벌어지고, 실수(낙하·봉크)만 따라붙는다. catchup 140(수평 340은 등반에 과함).
# 2026-08-18 재작업(사용자 "범프 노가다만 시키고 재미·감동 없음"): ① 등반 34% 압축(2795→1855px)
# + 악구화(지그재그 학습 → 큰 도약 → 쉼터 → 좁은 발판 속주 → 마무리 · 동일 리듬 25연타 해체)
# ② 붕괴 압박 상향(60→82 · catchup 190 · 간격 560 = "멈추면 잡힌다"가 체감되는 추격전)
# ③ 페이오프는 방4 arrival_beat(지상 돌파 비트).
static func _escape_destroy_shaft() -> Dictionary:
	return {
		"world_type":   "VERTICAL_UP",
		"world_size":   Vector2(1280.0, 2200.0),
		"player_start": Vector2(640.0, 2050.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(640.0, 195.0),
		"camera_mode":  "VERTICAL",
		"hall": "res://scripts/cut/CutShaft.gd",
		"platforms": [
			# 1악구 · 지그재그 학습(S Δ95 / D Δ130 · 폭 넉넉)
			{"pos": Vector2(560, 1955), "w": 240.0},
			{"pos": Vector2(400, 1825), "w": 220.0},
			{"pos": Vector2(560, 1730), "w": 220.0},
			{"pos": Vector2(760, 1600), "w": 220.0},
			# 2악구 · 큰 도약(Δ150~160 더블 2연 · 좌우로 크게 · 리듬 전환)
			{"pos": Vector2(420, 1450), "w": 180.0},
			{"pos": Vector2(700, 1290), "w": 160.0},
			# 쉼터(XP) · 숨 고르는 포켓, 붕괴가 등 뒤까지 차오르는 소리를 듣는 자리
			{"pos": Vector2(560, 1180), "w": 340.0},
			# 3악구 · 좁은 발판 속주(S Δ95 3연 · 폭 140 · 빠른 손)
			{"pos": Vector2(380, 1085), "w": 140.0},
			{"pos": Vector2(560, 990),  "w": 140.0},
			{"pos": Vector2(740, 895),  "w": 140.0},
			# 4악구 · 큰 도약 재현(Δ150~160)
			{"pos": Vector2(900, 745),  "w": 200.0},
			{"pos": Vector2(640, 585),  "w": 220.0},
			# 마무리 지그재그 → 출구 데크
			{"pos": Vector2(440, 490),  "w": 200.0},
			{"pos": Vector2(600, 360),  "w": 220.0},
			{"pos": Vector2(640, 255),  "w": 460.0},
		],
		"enemies": {"patrol": [], "sniper": [], "drone": [], "bomber": [], "shield": []},
		"route_lines": [
			{"y": 2100.0, "who": "veil",  "text": "불이 밑에서부터 올라옵니다. 쉬지 말고 올라가세요!", "dur": 3.0},
			{"y": 900.0,  "who": "veil",  "text": "반쯤 왔어요. 조금만 더요!", "dur": 3.0},
		],
		"rewards": {
			"xp_orbs":    [],
			"hp_pickups": [Vector2(560, 1150.0), Vector2(900, 715.0)],
		},
		"spikes": [],
	}

# 방2 · 정비 복도. 지나온 쪽에서 천장이 기둥 한 칸씩 내려앉으며 따라온다(scripts/cut/CutCrumble.gd). 바닥의 잔해를 뛰어넘으며 달리고,
# 남은 경비도 싸우지 않고 같은 쪽으로 달아난다.
static func _escape_destroy_mezz() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(2400.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(2280.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"platforms": [],
		"hurdles": [
			{"x": 700.0,  "w": 46.0, "h": 90.0},
			{"x": 1250.0, "w": 54.0, "h": 110.0},
			{"x": 1800.0, "w": 46.0, "h": 90.0},
		],
		"hall": "res://scripts/cut/CutCrumble.gd",
		"devices": ["link", "slump", "fall"],      # 칸째 내려앉는 천장(CaveIn)과 그 앞에 떨어지는 돌(FallArt)
		"enemies": {
			"patrol": [
				{"pos": Vector2(1000, 600), "face": 1},
				{"pos": Vector2(1560, 600), "face": -1},
				{"pos": Vector2(1950, 600), "face": -1},
			],
		},
		"route_lines": [
			{"x": 300.0, "who": "veil", "text": "천장이 내려앉습니다. 뒤는 보지 마세요!", "dur": 2.6},
		],
		"rewards": {"xp_orbs": [], "hp_pickups": []},
		"spikes": [],
	}

# 방4 · 지상 터널 → 도시 야경(기존 탈출 배경 자산 재사용). 무너지는 것은 아래에 두고 왔다 · 추격 없음.
# 터널 출구(_TUNNEL_END_X=1600) 밖은 BGM 감쇠·야경과 함께 이완 구간, VEIL 마무리 멘트.
# arrival_beat = 지상 돌파 비트(2026-08-18 페이오프): 화이트 인 + 정적 → 등 뒤 굉음.
# 야외(야경) 구간 1000→1640px 연장(2026-08-20 사용자 "야경 구간 살짝만 길게") · 이완이
# 한 호흡 더 가게. 적·장애물은 추가하지 않는다(결의 톤 유지).
static func _escape_destroy_surface() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3240.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3120.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"arrival_beat": "surface_breakout",
		"platforms": [],
		"hurdles": [
			{"x": 600.0,  "w": 46.0, "h": 80.0},
			{"x": 1150.0, "w": 46.0, "h": 100.0},
		],
		"enemies": {
			"patrol": [{"pos": Vector2(1300, 600), "face": -1}],
		},
		"route_lines": [
			{"x": 260.0,  "who": "veil", "text": "나왔어요. ...하늘이 저렇게 생겼네요.", "dur": 3.4},
			{"x": 1750.0, "calm": true, "who": "veil", "text": "따라오던 신호가 끊겼어요. 이제 천천히 걸으셔도 됩니다.", "dur": 3.2},
		],
		"rewards": {"xp_orbs": [], "hp_pickups": []},
		"spikes": [],
	}

# 은닉 = 밀고당하는 잠입. 시설은 모르지만 라이벌은 안다. 본편의 마지막 어두운 방이고, 눈을 잃은 VEIL 과 지난다(docs/design/dark_rooms.md).
# 천장의 레일을 오가는 탐조등이 하나뿐인 빛이다. 그 빛의 바로 뒤를 따라가며, 빛이 드러내는 경비를 쓰러뜨린다(NightRail).
# 길은 두 부분이다. 먼저 턱 셋(250, 240, 210)을 뛰어내린다. 이단 점프(192)로는 돌아 올라갈 수 없으므로 내려설 때마다 되돌릴 수 없다.
# 바닥부터는 천장이 높이 300 으로 낮은 굴이고, 숨을 곳은 벽의 대피 칸뿐이다.
static func _escape_conceal() -> Dictionary:
	return {"segments": [_conceal_dark(), _conceal_woods()]}

# 방2 · 담 밖의 숲. 폐쇄 외곽의 방을 거꾸로 걷는다. 아무도 모르게 나왔으므로 쫓는 사람도 탐조등도 없다. 문이 없고 그대로 숲으로 들어간다.
static func _conceal_woods() -> Dictionary:
	return MapsHome.turn("route_perimeter", 0, 60.0, 2900.0, {
		"hall": "res://scripts/cut/CutAway.gd",
		"open_end": true,
		"song": "hidden",
		"ours": [],
		"route_lines": [
			# 길이나 방향으로 들릴 수 있는 말은 하지 않는다. "접선 장소는 반대쪽인데요"를 듣고 반대쪽으로 가 본 사람이 있었다(2027-01-01 사용자).
			{"x_left": 2740.0, "who": "veil", "text": "담 밖입니다. 따라오는 경비도 없어요.", "dur": 3.0},
			{"x_left": 1750.0, "who": "veil", "text": "곧 접선 시간이에요. 의뢰인한테서 계속 연락이 옵니다.", "dur": 3.4},
			{"x_left": 800.0, "kept": true, "who": "veil", "text": "연락은 안 받겠습니다. 위치 신호도 껐어요.", "dur": 3.2},
			{"x_left": 800.0, "kept": false, "who": "veil", "text": "연락 안 받으실 거예요? 그럼 저도 안 받을게요.", "dur": 3.2},
		],
	})

# 방1 · 정비 통로
static func _conceal_dark() -> Dictionary:
	const GY: float = 1300.0
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(4000.0, 1420.0),
		"ground_y":     GY,
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3880.0, 1240.0),
		"camera_mode":  "HORIZONTAL",
		"hurdles": [
			MapData.terrace(-100.0, 440.0, 600.0, GY),
			MapData.terrace(440.0, 720.0, 850.0, GY),
			MapData.terrace(720.0, 1000.0, 1090.0, GY),
		],
		"ceilings": [{"x0": 1180.0, "x1": 4100.0, "y": 1000.0}],
		# 등은 굴 속(1240~3620)만 오간다. 뛰어내리는 동안과 출구 앞에는 오지 않는다(사용자 2026-08-17).
		# 시작은 약속대로 조용하고 어둡다. 셋째 턱에서 wake 를 지나면 굴 어귀에 수색등이 켜지고, VEIL 이 위치가 새어 나간 것을 알린다.
		# 레일은 굴 천장(1000)에 매달린다. 레일과 등이 화면에 보여야 빛이 어디서 나오는지 안다. 움직이는 규칙은 NightRail 에 있다.
		"night_rail": {
			"from": 1240.0, "to": 3620.0, "y": 1024.0, "foot": GY,
			"lights": [
				{"from": 1240.0, "to": 1985.0, "wake": 800.0},
				{"from": 2200.0, "to": 2965.0},
			],
			"hunt": {"act": 2, "light": 1, "to": 3620.0},
			"call": {"act": 2, "pos": Vector2(3880.0, 1160.0)},
		},
		"cover_niches": [1280.0, 1770.0, 2260.0, 2750.0, 3240.0, 3690.0],
		"niche_half": 90.0,
		"platforms": [],
		"enemies": {},
		"night": {
			"blind": true,
			"tough": 5,
			"crew": [3, 5, 9],                   # 처음 하는 사람은 둘째 만남에서 거의 언제나 경보를 울리므로 하나 줄였다
			"acts": [
				{"x": 0.0,    "start": Vector2(1070.0, GY)},
				{"x": 1990.0, "start": Vector2(2000.0, GY)},
				{"x": 2990.0, "start": Vector2(3000.0, GY)},
			],
			"guards": [
				# ① 등을 돌린 경비 하나. 앞서가는 빛이 먼저 보여 주고 지나가면, 그 뒤를 따라 걷기만 해도 등 뒤에 닿는다. 빛은 1985에서 처음 되돌아온다
				{"act": 0, "pos": Vector2(1600.0, GY), "face": 1, "post": true},
				# ② 셋 다 이쪽을 본다. 빛이 스친 눈이 부신 사이에 쓰러뜨린다. 셋째는 빛이 되돌아서는 자리(2965) 바로 앞이라 돌아오는 빛이 한 번 더 스친다. 그 빛을 대시로 뚫으면 코앞이다
				{"act": 1, "pos": Vector2(2420.0, GY), "face": -1, "post": true},
				{"act": 1, "pos": Vector2(2690.0, GY), "face": -1, "range": 40.0},
				{"act": 1, "pos": Vector2(2890.0, GY), "face": -1, "post": true},
				# ③ 따라가던 빛이 물러나 수색대 셋을 데리고 등 뒤에서 온다. 3240의 칸에 숨으면 코앞을 지나가고, 이번에는 요원이 그 뒤를 따라간다
				{"act": 2, "pos": Vector2(3500.0, GY), "face": -1, "range": 50.0},
				{"act": 2, "pos": Vector2(3680.0, GY), "face": -1, "post": true},
				{"act": 2, "pos": Vector2(2570.0, GY), "face": 1, "range": 120.0, "late": true},
				{"act": 2, "pos": Vector2(2480.0, GY), "face": 1, "range": 120.0, "late": true},
				{"act": 2, "pos": Vector2(2390.0, GY), "face": 1, "range": 120.0, "late": true},
			],
		},
		"route_lines": [
			{"x": 2040.0, "who": "veil", "text": "수색대가 들어왔습니다. 드라이브를 찾는 것 같은데요.", "dur": 3.0},
		],
		"rewards": {"xp_orbs": [], "hp_pickups": []},
		"spikes": [],
	}

# 잔류 = 아무도 막지 않는다. 드라이브 곁에 남기로 한 VEIL 이 시설을 이어받아 문을 다 열어 주고, 경비들에게 무전으로 총을 내리라고 한다.
# 경비들은 그 목소리를 옛 VEIL 로 안다(truce). 버려진 자리를 지금의 VEIL 이 그대로 물려받는다는 것을 말하지 않고 보여 준다.
# 발판이 없고 뛰어야 할 곳도 없다. 620 마다 32 씩 낮아지는 바닥을 걸어 내려가기만 하면 된다. 간격이 자로 잰 듯 같은 것은 일부러다.
# 화면이 딛고 선 바닥을 따라 내려가므로, 처음에 낮게 걸린 천장(바닥에서 350)이 걸을수록 멀어지다가 화면 위로 사라진다.
static func _escape_leave() -> Dictionary:
	return {"segments": [_leave_hall(), _leave_rails(), _leave_alley()]}

# 방2 · 타고 들어온 열차. 막는 사람이 없으니 천천히 간다(CutHome 의 calm).
static func _leave_rails() -> Dictionary:
	return MapsHome.turn("route_subway", 1, 170.0, 0.0, {
		"hall": "res://scripts/cut/CutHome.gd",
		"calm": true,
		"song": "hidden",
		"devices": ["link", "barrier", "still"],
		"ours": [],
		"ride_lines": [
			[12700.0, "veil", "올 때 탔던 열차예요. 이번에는 급할 게 없으니까 천천히 가시죠.", 3.4],
			[10700.0, "veil", "드라이브는 보관실에 그대로 있습니다. 저도 거기 있고요.", 3.4],
			# 옛 VEIL 도 처음에는 열차 한 대만 맡았다고 막 1의 끝에서 말했다. VEIL 은 그 말을 듣지 못했다. 골목에서는 아직 정리할 게 남았다고 말한다(CutParting.STAY).
			[7400.0, "veil", "아직 멈춰 있는 장치가 많아요. 하나씩 켜 보려고요.", 3.4, true],
			# 요원은 대답하지 않는다. VEIL 은 골목에서 그 칸을 비워 두었다고 말한다(CutParting.BLANK).
			[7400.0, "veil", "보고서에 이유 적는 칸이 있어요. 왜 두고 가시는지 말씀해 주시면 적어 둘게요.", 4.0, false],
			[3100.0, "veil", "도착했습니다. 내리실 때 발밑 조심하세요.", 3.0],
		],
	})

# 방3 · 외곽 진입로. 맨 처음의 방을 거꾸로 걸어 나간다. VEIL 과의 연결이 여기에서 끊긴다. 말과 그 차례는 CutParting 에 있다.
static func _leave_alley() -> Dictionary:
	return MapsHome.turn("route_back_alley", 0, 60.0, 0.0, {
		"hall": "res://scripts/cut/CutParting.gd",
		"open_end": true,
		"song": "hidden",
		"ours": [],
	})

# 방1 · 문이 다 열린 통로
static func _leave_hall() -> Dictionary:
	const GY: float = 760.0
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3800.0, 880.0),
		"ground_y":     GY,
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3680.0, 700.0),
		"camera_mode":  "HORIZONTAL",
		"camera_steps": true,
		"hurdles": [
			MapData.terrace(-100.0, 680.0, 600.0, GY),
			MapData.terrace(680.0, 1300.0, 632.0, GY),
			MapData.terrace(1300.0, 1920.0, 664.0, GY),
			MapData.terrace(1920.0, 2540.0, 696.0, GY),
			MapData.terrace(2540.0, 3160.0, 728.0, GY),
		],
		"platforms": [],
		"enemies": {
			"patrol": [Vector2(960, 632.0), Vector2(1560, 664.0), Vector2(2240, 696.0), Vector2(2820, 728.0), Vector2(3400, 760.0)],
			"sniper": [], "drone": [], "bomber": [], "shield": [],
		},
		# 경비들은 VEIL 의 목소리를 VEIL-1 로 알고 총을 내린다. 요원이 먼저 쏘면 그때부터 싸운다(Enemy.truce).
		"truce": true,
		"route_lines": [
			{"x": 420.0,  "who": "veil", "text": "경비들한테 무전을 넣었습니다. 먼저 안 쏘시면 아무도 안 쏠 거예요.", "dur": 3.6},
			{"x": 1900.0, "who": "veil", "text": "다들 저를 VEIL-1인 줄 알아요. ...굳이 아니라고는 안 했습니다.", "dur": 3.8},
		],
		"rewards": {"xp_orbs": [], "hp_pickups": []},
		"spikes": [],
	}
