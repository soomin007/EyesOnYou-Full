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

# ─── 9-b. 처리별 탈출 4종(replay_support_plan §3.2) · _escape() 뼈대(터널→야경 3800) 공유,
# 룰과 톤을 처리 선택이 정한다. s14 배타, RouteData disposal 키로 1종만 풀 진입. ───

# 반출 = 총력 저지. 드라이브가 신호를 뿜어 위치가 상시 노출 · 시설 전 유닛이 길목에 몰린다.
# 정면 돌파, 최고 밀도. 재머 1기(§4.1 맵당 1) + 혼성 배치. 엘리트는 스테이지 램프대로(만렙 대응).
static func _escape_extract() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3800.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3680.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"platforms": [
			# 클러스터-휴지 리듬 재배치(수칙 1·2, 2026-08-17): 기(진입 엄폐) → 재머 구간 →
			# 휴지(1500~1800) → 승 클러스터 → 드론 구간 → 게이트 앞 최종 저지.
			{"pos": Vector2(420, 510),  "w": 220.0},
			{"pos": Vector2(760, 470),  "w": 200.0},
			{"pos": Vector2(1150, 520), "w": 240.0},
			{"pos": Vector2(1420, 470), "w": 160.0},
			{"pos": Vector2(1950, 510), "w": 200.0},
			{"pos": Vector2(2200, 460), "w": 140.0},
			{"pos": Vector2(2450, 500), "w": 220.0},
			{"pos": Vector2(2850, 470), "w": 240.0},
			{"pos": Vector2(3150, 520), "w": 160.0},
			{"pos": Vector2(3400, 470), "w": 180.0},
		],
		# 묻는 것: 총력으로 막을 때 어디를 먼저 뚫을 것인가. 드라이브가 위치를 흘리므로 모두 이쪽을 보고 기다린다.
		# 가장 붐비는 방이라 한 화면의 적 수 한도를 여기만 하나 올린다.
		"crowd_max": 6,
		"enemies": {
			"patrol": [
				{"pos": Vector2(730, 600), "face": -1},
				{"pos": Vector2(810, 448), "face": -1, "post": true},
				{"pos": Vector2(1150, 600), "face": -1},
				{"pos": Vector2(1430, 448), "face": -1, "post": true},   # 방패병 머리 위의 사수
				{"pos": Vector2(2480, 478), "face": -1, "post": true},
				{"pos": Vector2(2650, 600), "face": -1},
				{"pos": Vector2(3150, 600), "face": -1},
			],
			"drone":  [Vector2(2350, 300.0), Vector2(3050, 300.0)],
			"bomber": [{"pos": Vector2(1780, 600), "face": -1}, {"pos": Vector2(3300, 600), "face": -1}],
			"shield": [{"pos": Vector2(1470, 600), "face": -1}, {"pos": Vector2(2900, 600), "face": -1}],
			"grenadier": [
				{"pos": Vector2(1970, 488), "face": -1, "post": true},
				{"pos": Vector2(3420, 448), "face": -1, "post": true},
			],
			# 재머는 터널 안(_TUNNEL_END_X 1600 이내)으로 · 야경 노상에 설비가 놓인 게
			# 부자연스럽다는 피드백(2026-08-14). 진입 밀집 구간의 마커를 지워 초반 압박 담당.
			"jammer": [Vector2(1250, 600.0)],
		},
		# 비틀기: 앞만 막는 것이 아니다. 지나온 길에서도 따라온다.
		"ambushes": [{"x": 2760.0, "enemies": {"patrol": [Vector2(2320, 600)], "bomber": [Vector2(2240, 600)]}}],
		# 서사 재작성(사용자 2026-08-17 "무의미하고 이해 안 가는 스토리 · 멘트도 늦다"):
		# 반출 = 드라이브가 위치를 흘려 경비가 미리 아는 길. 초입에 이유를 말하고,
		# 중반 라이벌 비트(드라이브 = 그의 탈출 티켓 캐논), 게이트 앞 마무리.
		"route_lines": [
			{"x": 320.0,  "who": "veil",  "text": "드라이브가 신호를 계속 흘립니다. 앞 구간 경비가 우리 위치를 미리 알고 기다립니다. 먼저 쏘면서 뚫으십시오.", "dur": 4.2},
			{"x": 2150.0, "who": "rival", "text": "그 드라이브, 저한테도 꼭 필요한 물건입니다. 내려놓고 가시죠, 요원.", "dur": 3.4},
			{"x": 3150.0, "who": "veil",  "text": "봉쇄 게이트가 마지막입니다. 뚫으면 끝입니다.", "dur": 3.0},
		],
		"rewards": {"xp_orbs": [], "hp_pickups": [Vector2(2200, 460.0)]},
		"spikes": [],
	}

# 파기 = 붕괴 탈출 · **방 체인 3방**(map_identity_rework §3, 2026-08-16 재설계).
# 소각은 지하 코어에서 일어났으므로 붕괴는 아래에서 위로 번진다: 탈출 = 수평 질주가 아니라 상승.
# 방1 승강 샤프트(수직 등반 + 차오르는 붕괴) → 방2 중층 복도(무너지는 중) → 방3 지상 터널→야경
# (기존 자산, 이완+엔딩 멘트). 강제 전진 중 강화 개체는 unfair · 전 구간 엘리트 잠금·적 최소.
# 라이벌 간섭이 폭주하다 뚝 끊기는 배웅(route_lines)은 방1~2 실내, VEIL 마무리는 방3 야외.
static func _escape_destroy() -> Dictionary:
	return {"segments": [_escape_destroy_shaft(), _escape_destroy_mezz(), _escape_destroy_surface()]}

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
		"ambience":     "collapse_shaft",
		"chase_hazard": {"start_x": 2350.0, "speed": 82.0, "max_gap": 560.0, "axis": "y_up", "catchup": 190.0},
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
			{"y": 1650.0, "who": "rival", "text": "타는 냄새가 여기까지 옵니다. 제가... 타는 냄새가.", "dur": 3.2, "glitch": true},
			{"y": 900.0,  "who": "veil",  "text": "반쯤 올라왔습니다. 이 페이스면 됩니다.", "dur": 3.0},
		],
		"rewards": {
			"xp_orbs":    [Vector2(540, 1150.0), Vector2(580, 1150.0)],
			"hp_pickups": [Vector2(900, 715.0)],
		},
		"spikes": [],
	}

# 방2 · 중층 정비 복도(HORIZONTAL 짧게). 구조가 "무너지는 중"인 숨고르기 구간:
# 잔해 허들 + 잔존 경비 소수. 추격 없음 · 붕괴는 아직 아래층이고, 여기는 금 가는 소리만.
static func _escape_destroy_mezz() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(2400.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(2280.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"elite_chance": 0.0,
		"ambience":     "collapse_mezz",
		"indoor_env":   "interior",
		"platforms": [],
		"hurdles": [
			{"x": 700.0,  "w": 46.0, "h": 90.0},
			{"x": 1250.0, "w": 54.0, "h": 110.0},
			{"x": 1800.0, "w": 46.0, "h": 90.0},
		],
		# 묻는 것: 무너지는 복도에서 남은 경비를 잡고 갈 것인가, 잔해를 넘어 지나갈 것인가.
		"enemies": {
			"patrol": [
				{"pos": Vector2(1000, 600), "face": 1},
				{"pos": Vector2(1560, 600), "face": -1},
				{"pos": Vector2(1950, 600), "face": -1},
			],
		},
		"route_lines": [
			{"x": 900.0, "who": "rival", "text": "요원. 요원, 요원, 요ㅇ", "dur": 2.4, "glitch": true},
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
			{"x": 260.0,  "who": "veil", "text": "...나왔습니다. 하늘이 보입니다. 무너지는 소리는 이제 등 뒤입니다.", "text_warm": "...나왔어요. 하늘 보여요. 무너지는 소리는 이제 등 뒤예요.", "dur": 3.4},
			{"x": 1750.0, "who": "veil", "text": "...신호가 끊겼습니다. 저것도, 시설도. 앞만 보십시오.", "text_warm": "...신호가 끊겼어요. 저것도, 시설도. 앞만 봐요.", "dur": 3.2},
		],
		"rewards": {"xp_orbs": [], "hp_pickups": []},
		"spikes": [],
	}

# 은닉 = 밀고당하는 잠입. 시설은 모르지만 라이벌은 안다 · 수색 빔(SweepBeam 검문)이 통로를 훑고,
# 니치 사이를 리듬으로 건넌다. 막1 침투 문법의 역방향(어둠·회피 중심, 적 최소).
static func _escape_conceal() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3800.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3680.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"elite_chance": 0.0,
		# 수색선 구간 제한(사용자 2026-08-17 "왜 맵 끝까지 쫓아오나 · 왜 있나 · 왜 늦나"):
		# 갱도 본 구간(420~3380)만 훑는다 · 초입은 안전 도입, 출구 앞은 이완(기승전결 결).
		# 배신 비트(2026-08-22 "아무도 모르게라면서 왜 모두가 알지"): 시작은 약속대로 조용하다
		# (수색등 꺼짐) → arm_x 340을 지나면 점등·기동 → VEIL "샜다" → 라이벌 밀고 자백.
		# "모두가 안다"가 모순이 아니라 이 루트의 사건이 되게 순서를 화면에 배열.
		"sweep_beam": {
			# y_top 120 = 카메라 시야 안(HUD 아래) · 레일·헤드가 화면에 보여야 실물 출처가 성립.
			"x_start": 420.0, "x_end": 3380.0, "y_top": 120.0, "y_bot": 640.0,
			"speed": 380.0, "rest": 2.0, "telegraph": 0.7, "beam_half": 24.0,
			"arm_x": 340.0,
		},
		"cover_niches": [460.0, 950.0, 1450.0, 1950.0, 2450.0, 2950.0, 3450.0],
		"niche_half": 90.0,
		"platforms": [],
		# 묻는 것: 빛과 수색대의 눈을 한꺼번에 피할 수 있는가. 칸에 숨으면 둘 다 피한다.
		# 수색대는 칸과 칸 사이를 넓게 오간다. 지나가기를 기다릴 수도, 등을 보일 때 끊을 수도 있다.
		"enemies": {
			"patrol": [
				{"pos": Vector2(1230, 600), "face": 1, "range": 200.0},
				{"pos": Vector2(2200, 600), "face": -1, "range": 200.0},
				{"pos": Vector2(3200, 600), "face": -1, "range": 200.0},
			],
		},
		# 비틀기: 라이벌이 부른 수색대가 지나온 쪽에서 들어온다. 앞의 칸(2950)에 숨으면 놓친다.
		"ambushes": [{"x": 2700.0, "enemies": {"patrol": [Vector2(2280, 600), Vector2(2190, 600)]}}],
		"route_lines": [
			# EN: "Searchlights, live. This was supposed to be a quiet way out... someone leaked
			#      our position. When the light comes, hide in a marked recess."
			# ("누가 흘렸습니다" 목적어 누락 + 수색등→빔 호칭 이탈 지적 · 무맥락 검수 1차, 2026-08-23)
			{"x": 380.0,  "who": "veil",  "text": "수색등이 켜졌습니다. 조용히 빠져나갈 길이었는데... 누가 우리 위치를 흘렸습니다. 불빛이 오면 파란 띠 대피 칸에 숨으십시오.", "dur": 4.4},
			# EN: "A quiet exit, was it? I made the call. They're expecting you."
			{"x": 950.0,  "who": "rival", "text": "조용히 빠져나갈 생각이셨습니까. 수색대는 제가 불렀습니다.", "dur": 3.4},
			{"x": 2450.0, "who": "rival", "text": "어디로 가시는 겁니까, 요원. 그건 제 것이기도 합니다.", "dur": 3.4},
		],
		"rewards": {"xp_orbs": [], "hp_pickups": []},
		"spikes": [],
	}

# 잔류 = 거짓 평온. 라이벌이 유일하게 만족한 결말 · 아무도 막지 않는다. 적 0, 대신 거짓 렌더의
# 최후 변주: 구형 렌더 실루엣들이 길가에 서서 배웅하고(fake_watchers), 위장 함정 하나(§4.1 맵당 1).
static func _escape_leave() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3800.0, 720.0),
		"player_start": Vector2(140.0, 540.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3680.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"platforms": [
			{"pos": Vector2(400, 520),  "w": 240.0},
			{"pos": Vector2(800, 480),  "w": 240.0},
			{"pos": Vector2(1200, 520), "w": 240.0},
			{"pos": Vector2(1600, 480), "w": 240.0},
			{"pos": Vector2(2000, 520), "w": 240.0},
			{"pos": Vector2(2400, 480), "w": 240.0},
			{"pos": Vector2(2800, 520), "w": 240.0},
			{"pos": Vector2(3200, 480), "w": 240.0},
			{"pos": Vector2(3500, 520), "w": 200.0},
		],
		"enemies": {
			"patrol": [], "sniper": [], "drone": [], "bomber": [], "shield": [],
		},
		# 위장 함정 1(§4.1 · 잔류 = 거짓 평온의 마지막 배신 비트). 종전 x2050은 발판(2000·w240)
		# 아래에 깔려 "맵 밖에 숨은 가시"로 읽혔다(사용자 2026-08-23) · 발판 사이 열린 지상
		# (2120~2280 갭)으로 옮겨 상시 지직거림 tell이 정면으로 보이게 한다. 라이벌의
		# "두고 가시는군요"(x2200) 직전 자리 = 말과 함정이 같은 걸음에 겹친다.
		"deceit_spikes": [
			{"x": 2210, "w": 110, "dmg": 2},
		],
		"fake_watchers": [Vector2(1250, 636.0), Vector2(2600, 636.0), Vector2(3350, 636.0)],
		"route_lines": [
			{"x": 900.0,  "who": "rival", "text": "가시는 길은 열어 두었습니다.", "dur": 3.0},
			{"x": 2200.0, "who": "rival", "text": "두고 가시는군요. ...고맙다는 말은 하지 않겠습니다.", "dur": 3.4},
			{"x": 3300.0, "who": "veil",  "text": "...끝까지 배웅할 모양입니다. 신경 쓰지 말고 가십시오.", "text_warm": "...끝까지 배웅할 모양이네요. 신경 쓰지 말고 가요.", "dur": 3.2},
		],
		"rewards": {"xp_orbs": [], "hp_pickups": []},
		"spikes": [],
	}
