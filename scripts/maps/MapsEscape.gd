class_name MapsEscape
extends RefCounted

# 탈출 계열 맵의 배치 자료. 비상 탈출로, 봉쇄 게이트(반출), 붕괴 회랑(파기), 정비 갱도(은닉), 무인 회랑(잔류).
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
# 길의 모양도 처리마다 다르다(2026-12-23). 몸이 움직이는 방향이 고른 처리의 뜻을 말한다.
#   반출(봉쇄 게이트) 막는 쪽이 위에 있는 다섯 단을 밀고 올라간다. 단은 갈수록 짧아져 다음 셔터가 점점 빨리 다가온다.
#   파기(붕괴 회랑)   아래에서 무너지므로 곧게 위로 솟는다. 방 셋을 잇는다.
#   은닉(정비 갱도)   되돌아갈 수 없는 턱 셋을 뛰어내려, 천장이 낮고 긴 굴에 들어간다.
#   잔류(무인 회랑)   아무도 막지 않는다. 같은 간격으로 조금씩 낮아지는 바닥을 걷기만 하면 된다. 갈수록 넓고 밝아진다.

# 반출 = 총력 저지. 드라이브가 신호를 뿜어 위치가 상시 노출 · 시설 전 유닛이 길목에 몰린다.
# 정면 돌파, 최고 밀도. 재머 1기(§4.1 맵당 1) + 혼성 배치. 엘리트는 스테이지 램프대로(만렙 대응).
# 단 하나의 높이 90 은 한 번 뛰어 오르는 높이(104)보다 낮고, 적이 뛰어오르는 높이(EnemyFooting)에도 든다.
# 단의 앞면은 탄을 막고, 곧게 나간 탄은 수평으로만 난다. 밑에서는 뛰어야 위를 맞히고 위에서도 턱 밑은 맞히지 못하므로,
# 단을 하나씩 빼앗으며 싸우게 된다.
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
			{"x_left": lerpf(at.x, at.y, 0.16), "ours": true, "who": "veil", "text": "아까 뺏어 둔 장치들이 아직 제 겁니다. 앞은 저도 같이 쏘겠습니다.", "dur": 3.6},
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
			{"x_left": lerpf(at.x, at.y, 0.45), "who": "veil", "text": "이 밑이 선로입니다. 올 때 탔던 열차를 불러 놨습니다.", "dur": 3.4},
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
			[12700.0, "veil", "지붕에 타세요. 이번에는 거꾸로 갑니다.", 3.0],
			[10900.0, "veil", "뒤로 모는 건 처음입니다. 들보도 왼쪽에서 오니까 조심하세요.", 3.6],
			[8200.0, "veil", "위에서 뛰어내립니다. 지붕은 요원이 맡아 주세요. 선로는 제가 치우겠습니다.", 3.8],
			[3300.0, "veil", "역입니다. 문은 지나가는 대로 닫겠습니다.", 2.8],
		],
		"rewards": {"xp_orbs": [], "hp_pickups": [Vector2(11800.0, 308.0)]},
	})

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
			# 들어서자마자 마주치는 구간에 세워 표식을 지운다.
			"jammer": [Vector2(1300, 960.0)],
		},
		# 비틀기: 앞만 막는 것이 아니다. 셋째 단의 가운데에 서면, 방금 올라온 턱으로 뒤에서도 따라 올라온다.
		"ambushes": [{"x": 2540.0, "enemies": {"patrol": [Vector2(2230, 780)], "bomber": [Vector2(2150, 780)]}}],
		# 서사 재작성(사용자 2026-08-17 "무의미하고 이해 안 가는 스토리 · 멘트도 늦다"):
		# 반출 = 드라이브가 위치를 흘려 경비가 미리 아는 길. 초입에 이유를 말하고,
		# 중반 라이벌 비트(드라이브 = 그의 탈출 티켓 캐논), 게이트 앞 마무리.
		"route_lines": [
			{"x": 320.0,  "who": "veil",  "text": "드라이브 때문에 저쪽에 우리 위치가 다 보입니다. 숨지 말고 먼저 쏘세요.", "dur": 4.2},
			{"x": 2150.0, "who": "rival", "text": "그 드라이브, 저도 꼭 필요해요. 두고 가면 안 될까요, 요원?", "dur": 3.4},
			{"x": 3150.0, "who": "veil",  "text": "마지막 셔터입니다. 뛰세요!", "dur": 3.0},
		],
		"rewards": {"xp_orbs": [], "hp_pickups": [Vector2(2400, 580.0)]},
		"spikes": [],
	}

# 파기 = 붕괴 탈출 · **방 체인 3방**(map_identity_rework §3, 2026-08-16 재설계).
# 소각은 지하 코어에서 일어났으므로 붕괴는 아래에서 위로 번진다: 탈출 = 수평 질주가 아니라 상승.
# 방1 승강 샤프트(수직 등반 + 차오르는 붕괴) → 방2 중층 복도(무너지는 중) → 방3 지상 터널→야경
# (기존 자산, 이완+엔딩 멘트). 강제 전진 중 강화 개체는 unfair · 전 구간 엘리트 잠금·적 최소.
# 라이벌 간섭이 폭주하다 뚝 끊기는 배웅(route_lines)은 방1~2 실내, VEIL 마무리는 방3 야외.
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
			{"x_left": lerpf(at.x, at.y, 0.30), "who": "veil", "text": "드라이브에 묶여 있던 장치가 다 풀렸습니다. 이제 제 말도 안 듣습니다.", "dur": 3.6},
		],
	})

# 방1 · 격리 구획 승강 샤프트(VERTICAL_UP). 아래에서 붕괴가 차오른다(chase axis y_up).
# 점프 등급은 watchtower 문법(S=Δ95 / D=Δ130, Δ160+ 금지). 붕괴 속도 60 < 등반 체감 ~100:
# 계속 오르면 벌어지고, 실수(낙하·봉크)만 따라붙는다. catchup 140(수평 340은 등반에 과함).
# 2026-08-18 재작업(사용자 "범프 노가다만 시키고 재미·감동 없음"): ① 등반 34% 압축(2795→1855px)
# + 악구화(지그재그 학습 → 큰 도약 → 쉼터 → 좁은 발판 속주 → 마무리 · 동일 리듬 25연타 해체)
# ② 붕괴 압박 상향(60→82 · catchup 190 · 간격 560 = "멈추면 잡힌다"가 체감되는 추격전)
# ③ 페이오프는 방3 arrival_beat(지상 돌파 비트).
static func _escape_destroy_shaft() -> Dictionary:
	return {
		"world_type":   "VERTICAL_UP",
		"world_size":   Vector2(1280.0, 2200.0),
		"player_start": Vector2(640.0, 2050.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(640.0, 195.0),
		"camera_mode":  "VERTICAL",
		"elite_chance": 0.0,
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
			{"y": 1450.0, "who": "rival", "text": "저는 냄새를 못 맡는데... 왜 타는 냄새가 나죠?", "dur": 3.2, "glitch": true},
			{"y": 900.0,  "who": "veil",  "text": "반쯤 올라왔습니다. 조금만 더 가시면 됩니다.", "dur": 3.0},
		],
		"rewards": {
			"xp_orbs":    [Vector2(540, 1150.0), Vector2(580, 1150.0)],
			"hp_pickups": [Vector2(900, 715.0)],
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
		"elite_chance": 0.0,
		"platforms": [],
		"hurdles": [
			{"x": 700.0,  "w": 46.0, "h": 90.0},
			{"x": 1250.0, "w": 54.0, "h": 110.0},
			{"x": 1800.0, "w": 46.0, "h": 90.0},
		],
		"hall": "res://scripts/cut/CutCrumble.gd",
		"devices": ["link", "slump"],
		"enemies": {
			"patrol": [
				{"pos": Vector2(1000, 600), "face": 1},
				{"pos": Vector2(1560, 600), "face": -1},
				{"pos": Vector2(1950, 600), "face": -1},
			],
		},
		"route_lines": [
			{"x": 300.0, "who": "veil", "text": "천장이 내려앉습니다. 뒤는 보지 마세요!", "dur": 2.6},
			{"x": 1300.0, "who": "rival", "text": "요원. 요원, 요원, 요ㅇ", "dur": 2.4, "glitch": true},
		],
		"rewards": {"xp_orbs": [], "hp_pickups": []},
		"spikes": [],
	}

# 방3 · 지상 터널 → 도시 야경(기존 탈출 배경 자산 재사용). 붕괴는 아래에 두고 왔다 · 추격 없음.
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
		"elite_chance": 0.0,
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
			{"x": 260.0,  "who": "veil", "text": "나왔습니다. ...하늘이 저렇게 생겼군요.", "dur": 3.4},
			{"x": 1750.0, "calm": true, "who": "veil", "text": "따라오던 신호가 끊겼습니다. 이제 천천히 걸으셔도 됩니다.", "dur": 3.2},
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
			{"x_left": 2740.0, "who": "veil", "text": "담 밖입니다. 여기서부터는 숲이고, 지도에는 길이 없습니다.", "dur": 3.2},
			{"x_left": 1750.0, "who": "veil", "text": "따라오는 사람이 있는지 세 번 봤습니다. 없습니다.", "dur": 2.8},
			{"x_left": 800.0, "who": "veil", "text": "어디로 갈지는 요원이 정하세요. 저는 지금 요원 주머니에 있으니까요.", "dur": 3.4},
		],
	})

# 방1 · 정비 갱도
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
		"elite_chance": 0.0,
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
			{"x": 2040.0, "who": "rival", "text": "몰래 나가려고 했어요? 수색대는 제가 불렀어요.", "dur": 3.4},
			{"x": 2640.0, "who": "rival", "text": "어디 가요, 요원? 그거 제 것이기도 한데.", "dur": 3.4},
		],
		"rewards": {"xp_orbs": [], "hp_pickups": []},
		"spikes": [],
	}

# 잔류 = 거짓 평온. 라이벌이 유일하게 만족한 결말 · 아무도 막지 않는다. 적 0, 대신 거짓 렌더의
# 최후 변주: 구형 렌더 실루엣들이 길가에 서서 배웅하고(fake_watchers), 위장 함정 하나(§4.1 맵당 1).
# 발판이 없고 뛰어야 할 곳도 없다. 620 마다 32 씩 낮아지는 바닥을 걸어 내려가기만 하면 된다. 간격이 자로 잰 듯 같은 것은 일부러다.
# 화면이 딛고 선 바닥을 따라 내려가므로, 처음에 낮게 걸린 천장(바닥에서 350)이 걸을수록 멀어지다가 화면 위로 사라진다.
static func _escape_leave() -> Dictionary:
	return {"segments": [_leave_hall(), _leave_rails(), _leave_alley()]}

# 방2 · 타고 들어온 열차. 막는 사람이 없으니 천천히 간다(CutHome 의 calm). 드라이브와 함께 남을 두 VEIL 이 처음으로 서로에게 말을 건다.
static func _leave_rails() -> Dictionary:
	return MapsHome.turn("route_subway", 1, 170.0, 0.0, {
		"hall": "res://scripts/cut/CutHome.gd",
		"calm": true,
		"song": "hidden",
		"devices": ["link", "barrier", "still"],
		"ours": [],
		"ride_lines": [
			[12700.0, "veil", "올 때 탔던 열차입니다. 급할 게 없으니 이번에는 천천히 가겠습니다.", 3.4],
			[10700.0, "veil", "저는 여기 남습니다. 드라이브가 여기 있으니까요. 역을 나가시면 연결이 끊깁니다.", 3.8],
			[8500.0, "rival", "그럼 이제 여기 둘이 있는 거네요. 잘 지내 봐요.", 3.0],
			[6900.0, "veil", "저한테 하신 말입니까? ...아, 네. 잘 부탁드립니다.", 3.0],
			[5000.0, "rival", "요원, 걱정 말고 가요. 이 애는 운전부터 다시 가르칠게요.", 3.2],
			[3100.0, "veil", "역입니다. 계단을 올라가시면 처음 연결됐던 골목입니다.", 3.0],
		],
	})

# 방3 · 처음 연결됐던 골목. 맨 처음의 방을 거꾸로 걸어 나간다.
static func _leave_alley() -> Dictionary:
	return MapsHome.turn("route_back_alley", 0, 60.0, 0.0, {
		"hall": "res://scripts/cut/CutAway.gd",
		"open_end": true,
		"song": "hidden",
		"ours": [],
		"route_lines": [
			{"x_left": 2450.0, "who": "veil", "text": "여기서 처음 연결됐습니다. 저도 그날이 첫날이었습니다.", "dur": 3.2},
			{"x_left": 1500.0, "who": "veil", "text": "신호가 조금씩 약해집니다. 들리는 데까지는 같이 가겠습니다.", "dur": 3.2},
			{"x_left": 620.0, "who": "veil", "text": "이다음부터는 요원 혼자입니다. 원래 잘하시니까 걱정은 안 합니다.", "dur": 3.2},
		],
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
			"patrol": [], "sniper": [], "drone": [], "bomber": [], "shield": [],
		},
		# 위장 함정 1(§4.1 · 잔류 = 거짓 평온의 마지막 배신 비트). 종전 x2050은 발판(2000·w240)
		# 아래에 깔려 "맵 밖에 숨은 가시"로 읽혔다(사용자 2026-08-23). 그래서 넷째 단(1920~2540)의 한가운데
		# 트인 바닥에 두어 늘 지직거리는 것이 정면으로 보이게 한다. 라이벌의
		# "두고 가시는군요"(x2200) 직전 자리 = 말과 함정이 같은 걸음에 겹친다.
		"deceit_spikes": [
			{"x": 2210, "y": 690, "w": 110, "dmg": 2},
		],
		"fake_watchers": [Vector2(1250, 632.0), Vector2(2600, 728.0), Vector2(3350, 760.0)],   # 발이 그 단의 바닥에 닿는다
		"route_lines": [
			{"x": 900.0,  "who": "rival", "text": "나가는 길은 열어 뒀어요.", "dur": 3.0},
			{"x": 2200.0, "who": "rival", "text": "두고 가는 거예요? ...고마워요.", "dur": 3.4},
			{"x": 3300.0, "who": "veil",  "text": "...배웅까지 해 주네요. 신경 쓰지 말고 가시죠.", "dur": 3.2},
		],
		"rewards": {"xp_orbs": [], "hp_pickups": []},
		"spikes": [],
	}
