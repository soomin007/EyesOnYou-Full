extends Node

# 규칙 스모크(2026-08-29 신설) · 실플레이 규칙 3종을 실제 Stage 인스턴스에서 단언한다.
#   ① 저격 조준 고정: 고정 뒤 위로 비키면 빗나감 / 제자리면 명중 · 사거리 600 · 거치대 하향 사각
#   ② 도전방: 피격 = 시간 -5(강제 종료 아님) · 비상등 8개 · 시간 초과 = 실패 플래그 + 암전 걷힘 +
#      방 계속 + 완수 프리미엄 없음
#   ③ 방류구: 판정 시작 = 플랜지 입구(기단·급수관 위 무피격) · 하우징/절연 포스트 z = 캐릭터 뒤
#   ④ 이동 발판 탑승: 수평 리프트 위 정지 플레이어의 상대 위치 한 주기 흔들림 0(엔진 1스텝 지연 보정) ·
#      수직 리프트는 접지 유지(floor lost 0) + 윗면 오차 ≤ 3.5px
#   ⑥ 사망 한 박자: 죽는 순간 time_scale이 내려갔다가 실시간 ~0.9s 뒤 1.0 복원(오버레이는 하니스가 차단)
#      + 오버레이 확장(09-03): _open_death_overlay = tree pause + death.tscn overlay_mode 자식
#      + 탄과 몸이 부딪히는 물리 프레임에서 쓰러져도 0.9초를 채우고, 방향키를 누르고 있어도 첫 0.25초는 건너뛰지 않는다(12-23).
#      쓰러지는 사이에 출구에 밀려 들어가거나 마지막 적이나 첫 보스가 쓰러져도 깬 것이 아니고, 그때 뜬 레벨업 카드를 골라도
#      사망 화면 뒤의 세계는 멈춘 채다.
#   ⑦ 보스전에서 쓰러지면 그때의 단계에서 다시 한다: 14-1 의 단계와 제자리, SENTINEL 의 둘째와 셋째 페이즈(체력, 망가진 구멍)
#   ⑧ 문서 서식: 종이와 콘솔 두 양식이 행마다 컨테이너·타이핑 라벨을 1:1로 갖고, 실측 높이가 0보다 크며
#      종이 높이 = 행 합 · 종이 문서엔 장(section) 3개 · 글자 없는 행(괘선·장 경계)은 정적 판정
#   ⑨ 설정 디버그 탭 "문서 열람": 잠금 해제 상태의 설정에 문서 버튼 2개 · 각 버튼이 해당 양식 오버레이를 열고
#      (행 > 0 · pause · layer 60) 닫으면 pause 해제 + 노드 제거 · 타이틀 메인 메뉴엔 문서 버튼 없음 ·
#      Stage 래퍼와 VeilDialogue 단일 소스가 같은 행 수
#   ⑪ 타이틀 pause 안전망(09-10): pause·time_scale이 넘어온 상태로 타이틀 진입 → _ready가 복원 ·
#      버튼 can_process · 뒤늦게 pause가 걸려도 타이틀 버튼은 can_process(PROCESS_MODE_ALWAYS)
#   ⑫ 탈출로의 음악: 터널 안에서는 제 음량이고, 터널을 나서면 골까지 서서히 잦아든다. 다음 방은 다시 제 음량이다.
#   ⑬ 회복 조각(12-23): 200px 안에서 잡으면 하나, 멀리서 잡으면 없음 · 네 개 = 체력 한 칸 · 가득하면 네 개까지 모아 두었다가
#      맞은 뒤의 무적이 끝날 때 쓴다 · 저장과 막 되감기 · 대시로 적의 공격을 흘려보내면 0.25초 느려지고 하나(1.5초에 한 번) ·
#      장치의 피해와 맞은 뒤의 무적은 세지 않는다 · "견습 요원"에는 없다
#   ⑭ 호출병이 증원을 부르고 0.6초 안에 죽어도 증원은 온다(12-23)
#   ⑮ 매복(12-23): 선을 넘기 전에는 없고, 넘으면 예고가 먼저 뜬 뒤 0.85초에 요원을 보며 나온다. 한 번 터진 매복은
#      되돌아와도 다시 터지지 않고, "견습 요원"에서는 걸리지 않는다.
#   ⑯ 부서지는 엄폐물(12-23): 한 번의 사격은 몇 발이든 한 번만 깎는다. 방벽은 곁에서 쏜 요원의 탄을 틈으로 내보내고,
#      멀리서 쏜 탄과 적의 탄은 막는다. 차는 요원의 탄을 내보내지 않는다.
#   ⑰ 웨이브의 적은 위험도와 상관없이 자료에 적힌 수만큼, 적힌 자리에 나온다(12-23).
#   ⑱ 하던 판 내려놓기(12-23): 방에서 멈추고 디버그 탭의 연습장, 검증 직행, 14-2, 결말 미리보기에 다녀온다. 타이틀은 깨끗하고
#      저장 파일은 한 글자도 바뀌지 않으며, "이어하기"를 누르면 멈춘 방에서 레벨과 체력과 스킬이 그대로다. 게임을 껐다 켜면
#      저장 파일로 이어지고, 새 판을 시작하면 내려놓은 판도 함께 사라진다.
#   ⑲ 결말 기록(12-23): 디버그 탭의 결말 미리보기 아홉은 결말을 보여 주기만 하고 도감, 완주 횟수, 저장 파일에 남기지 않는다.
#      진짜로 끝까지 간 판의 결말은 도감에 적히고, 완주 횟수가 늘고, 이어하기가 지워진다.
#   ⑳ 느려지는 연출(12-23): 시간을 늦추는 일곱 가지를 둘씩 겹쳐도 속도는 제때 돌아온다. 방금 맞거나 아슬아슬하게 피해서
#      느려진 참이라도, 보스의 팔이 부러지거나 한 장이 끝나는 박자와 체력을 잠그는 박자는 제 길이를 다 채운다. 체력을 잠그는 사이에 쓰러지면
#      컷씬이 사망 화면을 덮지 않고, 요원이 먼저 쓰러졌으면 보스의 장이 넘어가지 않으며, 장이 먼저 끝나면 날아오던 탄에 다치지 않는다.
#   ㉑ 판의 시작(12-23): 튜토리얼을 마치거나 건너뛰거나 크레딧에서 다시 시작해도, 첫 막에서 쓰러지면 그 막에서 고른 기록과
#      점수가 모두 되감긴다.
#   ㉒ 막 뜬 화면(12-23): 레벨업 카드, 드라이브 처리, 처음 만난 적, 갈림길 지도가 뜨고 1초 안에 날아온 클릭은 아무것도 고르지 않는다.
#      그 뒤의 클릭은 제대로 고른다.
#   ㉓ 멈춤(12-23): 방, 훈련장, 갈림길 지도에서 ESC 와 P 와 패드 START 는 멈춤 메뉴를 열고, 한 번 더 누르면 닫는다. 설정이 떠 있으면
#      P 를 눌러도 메뉴가 통째로 닫히지 않는다.
#   ㉔ 갈림길 지도의 손(12-23): 뜨고 1초 안에 눌린 키는 길을 고르지 않는다. 멈췄다 돌아와도 고르던 길에 초점이 남고, 첫 1초 안에
#      멈춤 메뉴를 열어도 초점이 메뉴에 남아 Enter 가 밑의 길을 고르지 않는다. 초점을 잃어도 방향키를 누르면 돌아온다.
#   ㉕ 두 번 누르기(12-23): 화면이 멈칫해 클릭 두 번이 한 프레임에 들어와도 길, 스킬, 드라이브 처리는 한 번만 골라진다.
#   ㉖ 기록 재진입(12-23): 타이틀의 버튼을 두 번 누르거나 Enter 를 두 번 눌러도 막이 골라지지 않아 하던 판이 남는다. 1초 뒤에는 고를 수 있고,
#      그때 하던 판이 지워진다.
#   ㉗ 멈춘 동안(12-23): 출구에 닿은 뒤, 보스의 등장, 보스가 쓰러진 뒤의 대화, ??? 방의 마지막 말에서 멈추면 아무것도 저절로 흘러가지
#      않고, 계속하면 이어진다. 방에서 쓰는 타이머는 모두 멈추면 서는 것(create_timer 의 둘째 값 false)이다.
#   ㉘ 대화 넘기기(12-23, 12-31): 쏘던 손을 떼지 않은 채 대화가 열려도 저절로 넘어가지 않는다. 한 번 뗐다가 누르고 있으면 줄이 하나씩 빠르게 지나간다.
#   ㉙ 첫 완주의 기록 화면(12-23): 크레딧이 끝까지 올라가면 기록 화면이 6초 넘게 보이고, 그다음에 메뉴가 뜬다.
#   ㉚ 코어 터널의 패드(12-23): 안내가 보여 주는 대로 스틱이나 십자 단추를 위로 밀면 나아가고, 아래로 밀면 물러난다.
#   ㉛ 세로로 든 폰(12-23): 터치 기기를 세로로 들면 "기기를 가로로 돌려 주세요"가 뜨고 방이 멈추며, 밑에 가린 버튼은 눌리지 않는다. 가로로
#      돌리면 이어진다. 컴퓨터의 세로로 긴 창에서는 뜨지 않는다.
#   ㉜ 조작법 탭(12-23): 패드로 칸을 열어도 패드의 아무 단추로 빠져나온다. 폰에서 칸을 연 뒤 화면을 두드려도 그 칸에 마우스가 들어가지 않는다.
#      기본값으로 되돌려도 P 가 일시정지로 남는다.
#   ㉝ 패드의 번호(12-23): 첫째가 아닌 번호로 잡힌 패드도 메뉴와 방에서 모두 듣는다. 저장한 키 배열을 다시 읽은 뒤와 기본값으로 되돌린
#      뒤에도 같다.
#   ㉞ 웹에서 받는 중인 곡(12-23): 다음 곡을 받는 사이에 앞 곡을 쓰는 화면으로 돌아오면 받던 곡은 잊는다.
#   ㉟ 멈춘 동안의 음악(12-23): 곡이 막 바뀐 때 멈춰도 먹먹해지고, 곧바로 계속해도 제 음량으로 돌아온다.
#   ㊱ 반만 적힌 저장(12-23): 저장 파일이 어디서 잘려도 바로 앞의 저장으로 이어 간다. 지운 기록은 여벌에서 되살아나지 않는다.
#   ㊲ 6월 데모의 저장(12-23): 데모의 결말을 아홉 가지에 섞어 세지 않는다. 도감과 볼륨은 이어받고, 하던 판은 이어받지 않는다.
#   ㊳ 전체 화면 스위치(12-23): 저장된 값이 아니라 지금 화면을 따른다. 웹에서는 F11 과 같은 길로 켜고 끈다.
#   ㊴ 폰의 전체 화면(12-23): 손가락을 뗄 때 청한다. 브라우저는 댈 때의 청을 거절한다.
#   ㊵ 라이벌이 체력을 잠그는 장면(12-23): 첫 방을 달려서 지나가도 다음 방에서 나온다. 한 판에 한 번이다.
#   ㊶ 최종 보스전의 가짜 클리어(12-23): 그동안에는 남은 불에 쓰러지지 않는다. 쓰러지는 중에는 시작하지 않는다.
#   ㊷ 터치 화면이 달린 노트북(12-23): 폰이 아니라 컴퓨터로 친다. 화면 단추가 뜨지 않고 글쇠 안내와 마우스 사격이 남는다.
#   ㊸ 조작 안내(12-23): 요원을 화살표로 움직이면 안내에 왼손 쪽 키(Z X C V)가 적히고, A 와 D 로 움직이면 되돌아온다. 메뉴에서 누른
#      화살표는 세지 않고, 설정에서 지운 키는 적지 않는다. 갈림길 지도에서는 어느 점프 키로도 고를 수 없고, 누르면 ENTER 안내가 밝아진다.
#      첫 지도는 늘 VEIL 이 권하는 길이 골라진 채로 열린다.
#   소리 자막(12-24): 판이 멈추면 그 전에 난 소리의 자막은 감추고 시간도 멈춘다. 이어서 하면 남은 만큼 다시 보인다.
#   갈림길의 후보(12-24): 다른 방이 남아 있으면 셋의 위험과 보상이 모두 같게 나오지 않는다. 보장된 방은 빠지지 않는다.
#   신뢰 눈금(12-24): 추천을 무시하거나 라이벌을 따르면 늘지 않고, 추천을 따르면 줄지 않는다.
#   권하는 까닭(12-24): VEIL 은 카드에 적힌 위험과 보상, 지도에 보이는 체력과 어긋나는 까닭을 대지 않는다.
#   지도의 하트(12-24): 갈림길 지도에 보이는 체력은 그 길로 들어선 방의 체력과 같다. 라이벌이 곧 잠글 칸은 미리 보이지 않는다.
#   본편의 어두운 방(12-25): 쓰러지면 그 만남의 처음에 다시 서고, 체력은 만남을 시작할 때의 것이며(하나였으면 둘), 비상 부활은 쓰이지 않고 남는다.
#      한 번 값을 준 경비와 달려온 증원은 아무것도 주지 않는다. 방을 나가면 규칙과 음악과 효과음이 제자리로 돌아온다.
#      어떤 스킬을 익혀도 앞에서 쏘는 것이 등 뒤에서 쏘는 것보다 쉽지 않다. 스킬 단추는 짧게 누르면 손전등이고 길게 누르면 폭발물이다.
#      VEIL 이 한 번 가르친 것은 다른 어두운 방에서 되풀이하지 않고, 이어하기로 다시 와도 그렇다.
#   레일의 탐조등(12-25): 빛은 걷는 요원과 달리는 요원 모두의 앞을 지키고, 되돌아올 때 걸어서 뚫으면 걸리고 대시로 뚫거나 칸에 숨으면 걸리지 않는다.
#      걸린 뒤 빛에서 벗어나면 무전이 끊긴다. 눈을 잃은 VEIL 은 빛이 스친 경비만 겨눌 수 있고, 마지막 수색대는 등 뒤의 어둠에서 들어온다.
#   증기로 싸우는 첫 보스(12-27): 배전함에 손을 대 VEIL 이 이어받은 구멍 위로 보스가 오면 떨어지고, 돌진하며 지나가도 떨어진다. 쓴 구멍은 하나씩
#      망가지고, 옛 VEIL 이 쥔 동안에는 요원만 다친다. 총만 써도 페이즈를 하나씩 지나 끝나며 자폭은 한 번이다. 증기를 끊기로 한 판에서는
#      배전함에 손을 댄 순간 한 번 터지고, 때를 놓치면 배전함이 다시 닫힌다.
#   ??? 방(12-31): 처음 보는 기록은 건너뛸 수 없고, 다시 볼 때와 예전 판에서 본 것은 건너뛴다. 다시 보기는 그 기록을 처음부터 튼다.
#      문은 두 기록과 VEIL 의 말이 끝날 때 열리고, 들어가면 진실을 본 것으로 한 번만 센다. 문 앞에 서 있던 사람을 저절로 끌고 가지 않는다.
#   새 효과음(12-25): 켜지 않으면 예전 소리 그대로다. 켜도 게임의 주사위와 소리 자막은 예전과 같고, 문 소리를 물줄기로 빌려 쓰는 자리는 바뀌지 않는다.
# 실행: godot --headless --path . --audio-driver Dummy tools/rule_smoke.tscn (종료 코드 0 = 전부 PASS)
# 일부만: 환경 변수 SMOKE_ONLY=sniper,outage (이름은 아래 CASES).
const STAGE_SCENE: String = "res://scenes/stage.tscn"
const CASES: Array = ["discharge", "sniper", "outage", "platform", "death_beat",
	"boss_phases", "sentinel_steam", "sentinel_beside", "sentinel_bump", "sentinel_nudge", "sentinel_guns", "sentinel_burn", "doc_format", "settings_docs", "title_pause", "escape_music",
	"heal_shards", "caller_summon", "drone_wait", "drone_shot", "ambush", "sweep_beam",
	"cover", "wave_count", "side_trip", "ending_record", "last_run", "death_cause", "death_fit", "golden", "gate_orbs", "ace", "practice", "slow_time", "run_start", "early_click", "pause_keys",
	"map_hands", "double_pick", "title_press", "full_stops", "lobby_order", "lobby_langs", "ending_langs", "parting", "hush", "voice_langs", "say_pace", "talk_low", "reentry_hands", "drive_door", "drive_pull", "pause_holds", "held_skip", "stinger", "tunnel_pad",
	"portrait", "key_capture", "any_pad", "bgm_wait", "bgm_duck", "new_sfx", "broken_save", "demo_save", "fullscreen_switch",
	"tap_fullscreen", "rival_scene", "fake_clear", "touch_laptop", "key_guide", "map_finger", "pad_place", "two_keys", "veil_call", "speech", "lights_out",
	"caption_halt", "route_mix", "trust_dots", "veil_reason", "map_hearts", "levels", "level_pick", "legend", "gold_gear", "fire_floor", "dark_fall", "dark_shots", "dark_words", "dark_call", "dark_rail", "cable_room", "box_broke", "close_hit", "lob_back", "fallen_gun", "bay_cover", "lane", "rush_men", "crowd_lead", "door_rush", "last_crowd", "growth", "gun_cover", "jam_box", "truce", "way_out", "cable_light", "cable_yard", "cable_lamps", "phone_words", "held_gun", "dock", "pad_words", "map_back", "cable_steam", "cable_drip", "taken_back", "out_of_reach", "cable_weight", "cable_spark", "cable_scan", "cable_wait", "cable_core", "cable_pair", "mine", "cave", "archive_room"]
var fails: int = 0
var _rushed: bool = false

func _check(label: String, ok: bool, detail: String = "") -> void:
	print("[RULE] %s %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		fails += 1

func _boot(route_id: String, stage_idx: int, pre: Callable = Callable(), seg: int = 0) -> Node:
	GameState.start_main_game()
	GameState.current_stage = stage_idx
	# 막 4와 막 5의 첫 방에서 하트가 잠기는 장면이 재는 도중에 게임을 멈추지 않게 한다. 그 장면을 보는 규칙(lock_scene, cable_wait)은 pre 에서 되돌린다.
	GameState.rival_talk4_shown = true
	GameState.rival_talk5_shown = true
	if pre.is_valid():
		pre.call()
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.player_level = 99
	var route: Dictionary = {"id": route_id}      # 갈림길에 나오지 않는 방도 이름으로 연다
	for r in RouteData.ALL_ROUTES:
		var rd: Dictionary = r
		if str(rd.get("id", "")) == route_id:
			route = rd
	GameState.record_route_choice(route, "")
	GameState.current_segment = seg
	var stage: Node = (load(STAGE_SCENE) as PackedScene).instantiate()
	add_child(stage)
	if not _rushed:                  # 떼로 몰려오는 경비는 그 규칙(rush_men)에서만 부른다. 다른 규칙을 재는 도중에 끼어들지 않는다
		(stage as Stage).rush._lines.clear()
	for i in 40:
		await get_tree().process_frame
	return stage

# 앞의 규칙이 남긴 것을 치운다. 폰을 시험한 규칙이 1.4배를 남기면 뒤의 규칙에서는 화면이 좁아져서, 화면에 든 것만 말하는 VEIL 이 입을 다문다.
# 방을 닫지 않고 끝난 규칙의 다음에는 요원 둘이 같은 입력으로 움직인다(2027-01-02).
func _tidy() -> void:
	get_window().size = Vector2i(1280, 720)
	get_window().content_scale_factor = 1.0
	for n in get_tree().root.get_children() + get_children():
		if n != self and not _home.has(n) and (n.scene_file_path != "" or n.get_parent() == self):
			n.queue_free()
	await get_tree().process_frame

var _home: Array[Node] = []          # 처음부터 있던 노드(오토로드)

func _ready() -> void:
	_home = get_tree().root.get_children() + get_children()
	GameState.persist_blocked = true
	GameState.title_passed = true      # 타이틀을 거치는 항목은 메뉴부터 시작한다. 제목은 title_press 가 따로 본다
	# 감시견. 어떤 이유로든 150s 안에 못 끝나면 종료(멈춤 방지). 엔진을 여덟 배로 돌리는 항목도 있고 느려지는 연출을 되풀이하는 항목도 있어서, 게임의 시간이 아니라 시계로 잰다.
	var began: int = Time.get_ticks_msec()
	get_tree().process_frame.connect(func() -> void:
		if Time.get_ticks_msec() - began > 150000:
			print("[RULE] WATCHDOG timeout")
			get_tree().quit(2))
	# SMOKE_ONLY=sniper,boss_phases 처럼 고르면 그 항목만 돈다(tools/qa.py 가 나눠서 동시에 돌린다).
	var only: String = OS.get_environment("SMOKE_ONLY")
	for id in CASES:
		if only != "" and not only.split(",").has(str(id)):
			continue
		await _tidy()
		await call("_%s_case" % str(id))
	print("[RULE] %s" % ("ALL PASS" if fails == 0 else "%d FAIL" % fails))
	get_tree().quit(0 if fails == 0 else 1)

# 막 3의 보스를 맡은 SentinelDirector.
func _sd(stage: Node) -> Node:
	return stage.get("sentinel_director") as Node

func _find_first_button(root: Node) -> Button:
	if root is Button:
		return root as Button
	for c in root.get_children():
		var b: Button = _find_first_button(c)
		if b != null:
			return b
	return null

# ⑪ 타이틀 pause 안전망(2026-09-10 · 14-1 검증 직행 뒤 타이틀 먹통 보고).
func _title_pause_case() -> void:
	get_tree().paused = true
	Engine.time_scale = 0.02
	var title: Node = (load("res://scenes/title.tscn") as PackedScene).instantiate()
	add_child(title)
	await get_tree().process_frame
	await get_tree().process_frame
	_check("타이틀 진입 = pause 해제 + time_scale 1.0", not get_tree().paused and is_equal_approx(Engine.time_scale, 1.0),
		"paused=%s ts=%.2f" % [str(get_tree().paused), Engine.time_scale])
	var btn: Button = _find_first_button(title)
	_check("타이틀 버튼 can_process", btn != null and btn.can_process())
	get_tree().paused = true
	_check("뒤늦은 pause 중에도 타이틀 버튼 can_process(ALWAYS)", btn != null and btn.can_process())
	get_tree().paused = false
	title.queue_free()
	await get_tree().process_frame

func _sniper_case() -> void:
	var stage: Node = await _boot("route_pump_station", 1)
	var p: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var sniper: Node = null
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e):
			continue
		if int(e.get("enemy_type")) == 1 and sniper == null and absf((e as Node2D).global_position.x - 1500.0) < 5.0:
			sniper = e
		else:
			e.set("harmless", true)
	_check("저격수 확보(1500)", sniper != null)
	if sniper == null:
		stage.queue_free()
		return
	var brain: SniperBehavior = (sniper as Enemy).behavior as SniperBehavior
	# 방류구(880 → 910..1390 물길)는 체력 계측을 오염시키니 제거. 거치대 저격의 바로 밑은 사각이라
	# 250px 떨어진 지상(1250 · 하향 46° = 사각 50° 밖)에 세운다. 1050은 스텝 발판(1150)에 가려진다.
	for j in get_tree().get_nodes_in_group("discharge_jet"):
		j.queue_free()
	await get_tree().process_frame
	p.global_position = Vector2(1250.0, 600.0)
	p.set("velocity", Vector2.ZERO)
	var hp0: int = GameState.player_hp
	# 케이스 1 · 고정 순간 위로 비킨다 → 빗나가야 한다.
	var locked: bool = false
	var t0: float = 0.0
	while t0 < 6.0:
		await get_tree().physics_frame
		t0 += get_physics_process_delta_time()
		p.global_position.x = 1250.0
		if brain.aim_lock_point != Vector2.INF:
			locked = true
			break
	_check("조준 고정 발생(6s 내)", locked, "t=%.2f" % t0)
	if locked:
		var charge: AudioStreamPlayer2D = _voice_of(brain._charge)
		_check("겨누는 동안 겨누는 소리가 난다", charge != null and charge.playing)
		p.global_position = Vector2(1250.0, 380.0)
		p.set("velocity", Vector2(0.0, -300.0))
		var fired: bool = false
		var t1: float = 0.0
		while t1 < 1.0:
			await get_tree().physics_frame
			t1 += get_physics_process_delta_time()
			if brain.aim_line == null:
				fired = true
				break
		_check("고정 뒤 발사됨", fired)
		_check("쏘고 나면 겨누는 소리가 멎는다", charge != null and not charge.playing and brain._charge == 0)
		_check("비킨 뒤 빗나감(hp 유지)", GameState.player_hp == hp0, "hp %d→%d" % [hp0, GameState.player_hp])
	# 케이스 2 · 제자리 → 명중.
	await get_tree().create_timer(0.8).timeout
	p.global_position = Vector2(1250.0, 600.0)
	var hp1: int = GameState.player_hp
	var t2: float = 0.0
	while t2 < 7.0 and GameState.player_hp == hp1:
		await get_tree().physics_frame
		t2 += get_physics_process_delta_time()
		p.global_position = Vector2(1250.0, 600.0)
	_check("제자리면 명중(hp -1)", GameState.player_hp == hp1 - 1, "hp %d→%d t=%.2f" % [hp1, GameState.player_hp, t2])
	# 케이스 3. 겨누는 도중에 맞으면 소리도 멎는다. 남아 있으면 아직 겨누는 줄 안다.
	var t3: float = 0.0
	while t3 < 4.0 and brain.aim_line == null:
		await get_tree().physics_frame
		t3 += get_physics_process_delta_time()
		p.global_position = Vector2(1250.0, 600.0)
	var cut: AudioStreamPlayer2D = _voice_of(brain._charge)
	var rang: bool = cut != null and cut.playing
	brain.on_damaged()
	_check("맞아서 겨눔이 깨지면 겨누는 소리도 멎는다", rang and not cut.playing)
	_check("사거리 상수 600", SniperBehavior.RANGE == 600.0 and SniperBehavior.NEST_RANGE == 600.0)
	stage.queue_free()
	await get_tree().process_frame

# SfxPlayer.play_at 이 돌려준 번호의 소리를 내고 있는 재생기
func _voice_of(slip: int) -> AudioStreamPlayer2D:
	var i: int = SfxPlayer._slips.find(slip) if slip > 0 else -1
	return SfxPlayer._players2d[i] if i >= 0 else null

# 통신 두절 구역. 불이 나가면 VEIL 의 말과 표시가 사라지고, 배전함에 손을 댈 때마다 한 가지씩 돌아온다.
func _outage_case() -> void:
	_rushed = true                    # 나가는 문은 그 앞에 내려오는 떼까지 센다
	var stage: Node = await _boot(StageOutage.ROOM, 4)
	_rushed = false
	var gone: StageOutage = stage.get("outage") as StageOutage
	var hall: CutRoom = stage.get("hall") as CutRoom
	var sight: VeilSight = stage.get("veil_beats").get("_veil_sight") as VeilSight
	var p: Player = get_tree().get_first_node_in_group("player") as Player
	for e in get_tree().get_nodes_in_group("enemy"):
		e.set("harmless", true)
	_check("들어설 때는 환하고 VEIL 이 곁에 있다", not gone.out and sight.visible and gone.bulbs[0] == 1.0)
	p.global_position.x = float(StageOutage.SHAKY[0][0]) + 10.0
	await get_tree().create_timer(0.14).timeout
	_check("먼저 등이 한 번 깜빡인다", not gone.out and gone.bulbs[0] < 0.9 and gone.bulbs[1] == 1.0, str(gone.bulbs))
	await get_tree().create_timer(0.6).timeout
	_check("깜빡인 등이 돌아온다", gone.bulbs[0] == 1.0, str(gone.bulbs))
	p.global_position.x = StageOutage.EDGE + 10.0
	await get_tree().create_timer(StageOutage.HEARD + 0.8).timeout
	_check("첫 등 밑을 지나면 불이 모두 꺼진다", gone.out and Array(gone.bulbs).max() == 0.0, str(gone.bulbs))
	_check("VEIL 의 말과 표시가 사라진다", gone.cut_off() and gone.unseen() and not sight.visible)
	(stage.get("subtitles") as StageSubtitles)._show_veil_subtitle("들리세요, 요원? 다시 연결됐습니다.", 2.0)
	_check("끊긴 동안의 말은 뜨지 않는다", (stage.get("subtitles") as StageSubtitles)._talk == null or (stage.get("subtitles") as StageSubtitles)._talk.get_children().all(func(c: Node) -> bool: return not c is TalkLine or (c as TalkLine).gone))
	var boxes: Array = hall.boxes
	_check("배전함은 셋이다", boxes.size() == 3, str(boxes.size()))
	(boxes[0] as CutBox).touch()
	await get_tree().create_timer(3.0).timeout
	_check("첫 배전함: 앞 구역만 밝아지고 목소리가 돌아온다", gone.bulbs[0] == 1.0 and gone.bulbs[1] == 1.0 and gone.bulbs[2] == 0.0 and not gone.cut_off() and not sight.visible, "%s 되찾은 수 %d" % [gone.bulbs, gone.found])
	(boxes[1] as CutBox).touch()
	await get_tree().create_timer(3.0).timeout
	_check("둘째 배전함: 표시가 돌아온다", gone.bulbs[3] == 1.0 and gone.bulbs[4] == 0.0 and sight.visible and not gone.unseen(), "%s 되찾은 수 %d" % [gone.bulbs, gone.found])
	var door: StageMidGate = stage.get("mid_gate") as StageMidGate
	_check("전기가 없으면 나가는 문은 죽어 있다", not door.powered() and not door.opened())
	p.invuln = 9999.0
	p.global_position.x = 4420.0      # 어둠 속의 떼를 지나온 다음에 배전함에 닿는다
	await get_tree().create_timer(2.0).timeout
	(boxes[2] as CutBox).touch()
	await get_tree().create_timer(3.0).timeout
	var guns: Array = hall.devices.filter(func(d: Node2D) -> bool: return d is CutGun)
	_check("전기가 돌아오면 문이 살아나고, 싸움이 끝나기 전에는 열리지 않는다", door.powered() and not door.opened())
	_check("셋째 배전함: 다 밝아지고 포탑이 VEIL 의 것이 된다", Array(gone.bulbs).min() == 1.0 and guns.size() == 1 and (guns[0] as CutGun).ours and gone.found == 3, str(gone.bulbs))
	for i in 40:
		for e: Enemy in get_tree().get_nodes_in_group("enemy"):
			if not e.spent():
				e.take_damage(99, 1)
		await get_tree().create_timer(0.4).timeout
		if door.opened():
			break
	_check("문 앞의 적을 모두 쓰러뜨리면 열린다", door.opened(), "기다리는 떼 %s 오는 사람 %d 남은 %s" % [door._mid_gate_waits, door._mid_gate_coming, door._mid_gate_guards.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not (e as Enemy).spent())])
	stage.queue_free()
	await get_tree().process_frame
	# 배전함을 부숴도 불이 켜지고 VEIL 이 돌아온다. 앞을 쏘다가 저절로 부수는 사람이 많다
	stage = await _boot(StageOutage.ROOM, 4)
	gone = stage.get("outage") as StageOutage
	hall = stage.get("hall") as CutRoom
	for e in get_tree().get_nodes_in_group("enemy"):
		e.set("harmless", true)
	GameState.learn("ace")            # 조준병을 처음 보고 하는 말이 뒤의 말을 밀어낸다
	gone.cut()
	await get_tree().create_timer(0.8).timeout
	var b: CutBox = hall.boxes[0]
	for i in CutBox.NEED:
		b.take_damage(1, 1)
		await get_tree().create_timer(0.6).timeout
	await get_tree().create_timer(1.0).timeout
	_check("부순 배전함: 불이 켜지고 목소리도 돌아온다", b.smashed and gone.bulbs[0] == 1.0 and gone.found == 1 and not gone.cut_off(), "부서짐 %s 등 %s" % [b.smashed, gone.bulbs])
	# 셋째까지 부수면 배전함의 설명이 아니라 돌아왔다는 말을 듣는다. 설명이 먼저 나오면 출구가 가까워서 그 말을 듣지 못한다
	await get_tree().create_timer(3.0).timeout
	for box: CutBox in [hall.boxes[1], hall.boxes[2]]:
		for i in CutBox.NEED:
			box.take_damage(1, 1)
			await get_tree().create_timer(0.3).timeout
		await get_tree().create_timer(3.4 if box == hall.boxes[1] else 1.6).timeout      # 마지막 말은 아직 떠 있을 때 본다
	var last: TalkLine = (stage.get("subtitles") as StageSubtitles)._talk.newest()
	_check("셋째까지 부순 다음의 말", last != null and last._raw.begins_with("연결이 완전히"), "없음" if last == null else last._raw)
	stage.queue_free()
	await get_tree().process_frame

func _discharge_case() -> void:
	var dj := DischargeJet.new()
	add_child(dj)
	dj.setup({"x": 500.0, "dir": 1, "len": 480.0, "phase": 0.0}, 600.0)
	var fp := FakePlayer.new()
	fp.add_to_group("player")
	add_child(fp)
	await get_tree().process_frame
	var cases: Array = [
		["기단 위(along 10)", Vector2(510, 600), 0],
		["급수관 뒤(along -5)", Vector2(495, 600), 0],
		["플랜지 입구(along 30)", Vector2(530, 600), 1],
		["물길 중간(along 200)", Vector2(700, 600), 1],
		["물길 끝(along 510)", Vector2(1010, 600), 1],
		["물길 끝 너머(along 520)", Vector2(1020, 600), 0],
		["거치대 위(along 200, y-130)", Vector2(700, 470), 0],
	]
	for c in cases:
		var cs: Array = c
		dj._state = DischargeJet.S.JET
		dj._t = 0.65   # reach = 전장
		dj._hit_this_jet = false
		fp.hits = 0
		fp.global_position = cs[1]
		dj._check_hit()
		_check("방류구 %s" % cs[0], fp.hits == int(cs[2]), "hits=%d expect=%d" % [fp.hits, int(cs[2])])
	_check("방류구 하우징 z = 캐릭터 뒤", dj.z_index == 1 and dj._housing.z_index + dj.z_index == -1)
	var arc := ElectricArc.new()
	add_child(arc)
	arc.setup(200.0, 400.0, 600.0)
	_check("절연 포스트 z = 캐릭터 뒤", arc.z_index == 1 and arc._posts.z_index + arc.z_index == -1)
	fp.queue_free()
	dj.queue_free()
	arc.queue_free()
	await get_tree().process_frame

class FakePlayer extends Node2D:
	var hits: int = 0
	var clear_protect: bool = false
	func take_hit(d: int, _attack: bool = false, _by: String = "") -> void:
		hits += d

# ⑫ 회복 조각과 아슬아슬하게 피하기(docs/design/fun_pass.md 3.4).
func _heal_shards_case() -> void:
	var stage: Node = await _boot("route_back_alley", 1)
	var p: Player = get_tree().get_first_node_in_group("player") as Player
	_clear_enemies()
	GameState.player_hp = 3
	# 처치
	await _kill_at(stage, p, 150.0)
	_check("가까이(150px)에서 잡으면 조각 하나", GameState.heal_shards == 1, "n=%d" % GameState.heal_shards)
	await _kill_at(stage, p, 300.0)
	_check("멀리(300px)에서 잡으면 조각 없음", GameState.heal_shards == 1, "n=%d" % GameState.heal_shards)
	GameState.player_hp = 1
	for i in 3:
		await _kill_at(stage, p, 120.0)
	_check("네 개 = 체력 한 칸", GameState.player_hp == 2 and GameState.heal_shards == 0, "hp=%d n=%d" % [GameState.player_hp, GameState.heal_shards])
	GameState.player_hp = 3
	GameState.heal_shards = 4
	await _kill_at(stage, p, 120.0)
	_check("체력이 가득하면 네 개까지만 모아 둔다", GameState.player_hp == 3 and GameState.heal_shards == 4 and get_tree().get_nodes_in_group("heal_shard").is_empty())
	p.take_hit(1, true)
	await get_tree().create_timer(0.7).timeout
	_check("맞은 직후에는 아직 빈 칸이 보인다", GameState.player_hp == 2 and GameState.heal_shards == 4)
	await get_tree().create_timer(0.7).timeout
	_check("무적이 끝나면 모아 둔 네 개로 채운다", GameState.player_hp == 3 and GameState.heal_shards == 0, "hp=%d n=%d" % [GameState.player_hp, GameState.heal_shards])
	GameState.heal_shards = 0
	p.invuln = 1.0
	var bomber: Enemy = (stage.get("waves") as StageWaves)._spawn_enemy(3, p.global_position + Vector2(70.0, 0.0)) as Enemy
	await get_tree().physics_frame
	bomber.behavior.call("_explode")
	await get_tree().create_timer(0.9).timeout
	_check("스스로 터진 자폭병은 조각을 내지 않는다", GameState.heal_shards == 0, "n=%d" % GameState.heal_shards)
	# 쏘아 터뜨린 자폭병은 요원이 잡은 것이고, 그 폭발에 쓰러진 적도 그렇다. 열차 같은 장치가 불을 붙였으면 둘 다 아니다.
	for mine: bool in [true, false]:
		p.invuln = 3.0
		GameState.heal_shards = 0
		var score: int = GameState.score
		var pair: Array = []
		for k in 2:
			pair.append((stage.get("waves") as StageWaves)._spawn_enemy(3 if k == 0 else 0, p.global_position + Vector2(130.0 + 60.0 * k, 0.0)))
			(pair[k] as Enemy).set("post", true)
		await get_tree().physics_frame
		(pair[1] as Enemy).set_physics_process(false)
		(pair[0] as Enemy).env_killed = not mine
		(pair[0] as Enemy).take_damage(1, 1)
		await get_tree().create_timer(1.5).timeout
		var gone: bool = pair.all(func(e: Variant) -> bool: return not is_instance_valid(e) or (e as Enemy).dead)
		if mine:
			_check("쏘아 터뜨린 자폭병과 그 폭발에 쓰러진 적은 점수와 조각을 준다", gone and GameState.score > score and GameState.heal_shards >= 1, "점수 %d, 조각 %d, 쓰러짐 %s" % [GameState.score - score, GameState.heal_shards, gone])
		else:
			_check("장치가 불을 붙인 자폭병과 그 폭발에 쓰러진 적은 요원의 몫이 아니다", gone and GameState.score == score and GameState.heal_shards == 0, "점수 %d, 조각 %d, 쓰러짐 %s" % [GameState.score - score, GameState.heal_shards, gone])
	p.invuln = 0.0
	# 저장과 되감기
	GameState.heal_shards = 2
	var cf := ConfigFile.new()
	RunStore.store_run_state(cf, "run")
	GameState.heal_shards = 0
	RunStore.restore_run_state(cf, "run")
	_check("이어하기에 조각 수가 남는다", GameState.heal_shards == 2)
	GameState.capture_act_checkpoint()
	GameState.heal_shards = 4
	GameState.register_death()
	_check("쓰러지면 막을 시작할 때의 수로 돌아간다", GameState.heal_shards == 2)
	# 아슬아슬하게 피하기
	GameState.heal_shards = 0
	GameState.player_hp = 3
	_dash_through(p, true)
	_check("대시로 공격을 흘려보내면 조각 하나 · 느려짐", GameState.heal_shards == 1 and GameState.player_hp == 3 and Engine.time_scale < 0.5, "n=%d ts=%.2f" % [GameState.heal_shards, Engine.time_scale])
	await get_tree().create_timer(0.4, true, false, true).timeout
	_check("느려짐은 0.25초 뒤에 풀린다", is_equal_approx(Engine.time_scale, 1.0), "ts=%.2f" % Engine.time_scale)
	await get_tree().create_timer(0.6).timeout
	_dash_through(p, true)
	_check("1.5초 안의 두 번째는 세지 않는다", GameState.heal_shards == 1, "n=%d" % GameState.heal_shards)
	await get_tree().create_timer(1.2).timeout
	_dash_through(p, false)
	_check("장치의 피해를 대시로 지나가도 조각 없음", GameState.heal_shards == 1 and GameState.player_hp == 3, "n=%d" % GameState.heal_shards)
	await get_tree().create_timer(0.5).timeout
	p.take_hit(1, true)
	_dash_through(p, true)
	_check("맞은 뒤의 무적으로는 조각 없음", GameState.heal_shards == 1 and GameState.player_hp == 2, "n=%d hp=%d" % [GameState.heal_shards, GameState.player_hp])
	await get_tree().create_timer(1.0).timeout
	_dash_through(p, true)
	_check("무적이 끝난 뒤에는 다시 센다", GameState.heal_shards == 2, "n=%d" % GameState.heal_shards)
	await get_tree().create_timer(0.4, true, false, true).timeout
	# "견습 요원"
	GameState.level = Difficulty.STORY
	GameState.heal_shards = 0
	await _kill_at(stage, p, 120.0)
	_check("\"이야기\"에는 조각이 없다", GameState.heal_shards == 0)
	GameState.level = Difficulty.FIELD
	stage.queue_free()
	await get_tree().process_frame

func _clear_enemies() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e):
			(e as Node).queue_free()

# 요원에게서 dx 떨어진 곳에 순찰병을 세우고 바로 쓰러뜨린다. 조각이 날아올 시간을 준다.
func _kill_at(stage: Node, p: Node2D, dx: float) -> void:
	var e: Node = (stage.get("waves") as StageWaves)._spawn_enemy(0, p.global_position + Vector2(dx, 0.0))
	e.set("harmless", true)
	await get_tree().physics_frame
	e.call("take_damage", 99, 1)
	await get_tree().create_timer(0.9).timeout

# 나가는 길에서는 적을 멀리서 잡아도 회복 조각이 나오고, 경험치와 레벨은 오르지 않는다.
func _way_out_case() -> void:
	var stage: Node = await _boot("route_escape_extract", 14)
	var p: Player = get_tree().get_first_node_in_group("player") as Player
	_clear_enemies()
	p.set_physics_process(false)
	GameState.player_hp = 1
	GameState.heal_shards = 0
	var was: Array = [GameState.player_xp, GameState.player_level]
	await _kill_at(stage, p, 420.0)
	_check("멀리서 잡아도 회복 조각이 날아온다", GameState.heal_shards == 1, "조각 %d" % GameState.heal_shards)
	_check("경험치 구슬은 떨어지지 않는다", get_tree().get_nodes_in_group("exp_orb").is_empty())
	p.set_physics_process(true)
	for i in 3:
		await _kill_at(stage, p, 420.0)
	await _ticks(60)
	_check("넷을 잡으면 체력이 한 칸 찬다", GameState.player_hp == 2 and GameState.heal_shards == 0, "체력 %d, 조각 %d" % [GameState.player_hp, GameState.heal_shards])
	GameState.add_xp(500)
	_check("경험치도 레벨도 오르지 않는다", [GameState.player_xp, GameState.player_level] == was, "%d, %d" % [GameState.player_xp, GameState.player_level])
	_check("화면에서 경험치 막대를 감춘다", not (stage.get("hud") as StageHud).xp_bar.is_visible_in_tree())

# 요원이 문으로 나가면 방에서 이어지던 소리가 화면과 함께 잦아들고, 방이 바뀌면 제 크기로 돌아온다.
# 전에는 문 가까이에 드론이 있으면 날개 소리가 엔딩 화면이 나올 때까지 검은 화면 위에 남았다(2027-01-01 사용자).
func _hush_case() -> void:
	var stage: Stage = await _boot("route_escape_extract", 14, Callable(), 3) as Stage
	var p: Player = stage.player as Player
	var wings: AudioStreamPlayer2D = null
	for n in get_tree().get_nodes_in_group("enemy"):
		if (n as Enemy).enemy_type == Enemy.EnemyType.DRONE:
			for c in n.get_children():
				if c is AudioStreamPlayer2D:
					wings = c
	_check("드론의 날개 소리가 난다", wings != null and wings.volume_db > -40.0, "%.1f dB" % (wings.volume_db if wings != null else -99.0))
	var was: float = wings.volume_db
	p.global_position = stage._goal_pos
	stage.stage_clear._on_goal_reached(p)
	await _ticks(24)
	_check("문으로 들어가면 줄어들기 시작한다", wings.volume_db < was - 10.0 and wings.volume_db > -80.0, "%.1f dB" % wings.volume_db)
	await _ticks(28)
	_check("화면이 어두워지기 전에 들리지 않는다", wings.volume_db <= -80.0, "%.1f dB" % wings.volume_db)
	await _shut(stage)
	await _ticks(3)
	_check("방이 바뀌면 소리가 제 크기로 돌아온다", SfxPlayer.room_db() == 0.0, "%.1f dB" % SfxPlayer.room_db())

# 대시를 시작하자마자 한 대 맞는다.
func _dash_through(p: Player, attack: bool) -> void:
	p.dash_cd = 0.0
	p.call("_try_dash")
	p.take_hit(1, attack)

# ⑬ 호출병이 부르고 바로 죽어도 불러 둔 증원은 온다.
func _caller_summon_case() -> void:
	var stage: Node = await _boot("route_back_alley", 1)
	var p: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	_clear_enemies()
	await get_tree().process_frame
	var waves := stage.get("waves") as StageWaves
	var c: Node2D = waves._spawn_enemy(6, p.global_position + Vector2(260.0, 0.0))
	c.set("harmless", true)
	await get_tree().physics_frame
	waves.request_caller_summon(c)
	await get_tree().create_timer(0.2).timeout
	c.call("take_damage", 99, 1)
	await get_tree().create_timer(0.8).timeout
	var came: int = 0
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and not (e as Node).is_queued_for_deletion() and not bool((e as Node).get("dead")):
			came += 1
	var want: int = (StageWaves.CALLER_SUMMON_KINDS[0] as Array).size()
	_check("호출병이 0.2초 만에 죽어도 증원이 온다", came == want, "%d/%d" % [came, want])
	stage.queue_free()
	await get_tree().process_frame

# 맵에 처음부터 놓인 드론만 요원을 기다린다. 웨이브와 증원으로 온 드론은 나오자마자 쫓아온다.
func _drone_wait_case() -> void:
	# 막 1에는 드론이 없다. 첫 방에 드론이 놓인 중계소를 막 4의 둘째 스테이지로 띄운다(막 진입 컷씬을 피한다).
	var stage: Node = await _boot("route_relay_station", 10)
	var p: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var waves := stage.get("waves") as StageWaves
	var placed: Array = []
	for n in get_tree().get_nodes_in_group("enemy"):
		if int((n as Node).get("enemy_type")) == 2:
			placed.append(n)
	_check("드론이 놓인 맵이다", not placed.is_empty(), "%d기" % placed.size())
	var spots: Array = placed.map(func(d: Node2D) -> Vector2: return d.global_position)
	var far: Vector2 = p.global_position + Vector2(1500.0, -300.0)
	var late: Node2D = waves._spawn_enemy(2, far)
	waves.set("_placing", true)
	var first_wave: Node2D = waves._spawn_enemy(2, far + Vector2(200.0, 0.0), 0)
	waves.set("_placing", false)
	for i in 30:
		await get_tree().physics_frame
	var still: int = 0
	for i in placed.size():
		var d := placed[i] as Node2D
		if d.get("parked") == true and d.global_position.is_equal_approx(spots[i] as Vector2):
			still += 1
	_check("멀리 놓인 드론은 제자리에서 기다린다", still == placed.size(), "%d/%d" % [still, placed.size()])
	_check("증원으로 온 드론은 바로 쫓아온다", late.global_position.x < far.x - 20.0, "%.0fpx" % (far.x - late.global_position.x))
	_check("첫 웨이브의 드론은 바로 쫓아온다", first_wave.global_position.x < far.x + 180.0, "%.0fpx" % (far.x + 200.0 - first_wave.global_position.x))
	p.global_position.x = (spots[0] as Vector2).x - DroneBehavior.WAKE_DX + 20.0
	p.reset_physics_interpolation()
	for i in 10:
		await get_tree().physics_frame
	_check("요원이 700px 안에 들어오면 깨어난다", (placed[0] as Node).get("parked") == false)
	stage.queue_free()
	await get_tree().process_frame

# 진짜 요원이 평지에서 옆으로 비껴 서서 두 번 뛰어 쏘면 드론이 맞는다. 점프 높이와 총구, 드론이 뜨는 높이 가운데 하나만 바뀌어도 어긋난다.
func _drone_shot_case() -> void:
	var stage: Node = await _boot("route_back_alley", 1)
	var p := get_tree().get_first_node_in_group("player") as Player
	_clear_enemies()
	await get_tree().process_frame
	GameState.skills["double_jump"] = 1
	var d := (stage.get("waves") as StageWaves)._spawn_enemy(2, p.global_position + Vector2(130.0, -220.0)) as Enemy
	d.hover_side = 1.0
	d.hover_gap = 130.0
	d.behavior.set("bomb_cd", 99.0)
	for i in 60:
		await get_tree().physics_frame
	var ground: float = p.global_position.y
	_check("요원의 바닥에서 220px 위에 뜬다", absf(ground - d.global_position.y - 220.0) <= 8.0, "%.0fpx" % (ground - d.global_position.y))
	p.facing = 1
	for jump in 2:
		Input.action_press("jump")
		for i in 3:
			await get_tree().physics_frame
		Input.action_release("jump")
		while p.velocity.y < 0.0:
			await get_tree().physics_frame
	var muzzle: float = ground - p.global_position.y - Player.ATTACK_MUZZLE_Y
	var gap: float = ground - d.global_position.y - muzzle if is_instance_valid(d) else INF
	Input.action_press("attack")
	for i in 3:
		await get_tree().physics_frame
	Input.action_release("attack")
	await get_tree().create_timer(0.4).timeout
	_check("평지에서 두 번 뛰어 쏘면 드론이 맞는다", not is_instance_valid(d) or d.dead, "총구 %.0fpx, 드론까지 %.0fpx" % [muzzle, gap])
	stage.queue_free()
	await get_tree().process_frame

# 노란 경험치는 두 번 뛰어서는 닿지 않고 세 번 뛰면 닿는다. 자리는 방마다 셈으로 보고, 뛰는 것은 한 방에서 해 본다.
func _gate_orbs_case() -> void:
	var bad: Array = []
	var rooms: int = 0
	var rules: GDScript = load("res://tools/PlacementRules.gd")
	for r: Dictionary in RouteData.ALL_ROUTES:
		for seg in MapData.segment_count(str(r["id"])):
			var room: Dictionary = MapData.room(str(r["id"]), seg)
			var orbs: Array = (room.get("rewards", {}) as Dictionary).get("gate_orbs", [])
			if orbs.is_empty():
				continue
			rooms += 1
			if GameState.act_for_stage(int(r.get("max_stage", 0))) == 0:
				bad.append("%s 는 삼단 점프가 열리지 않는 막 1의 방이다" % r["id"])
			for at: Vector2 in orbs:
				var under: float = INF
				var near: float = INF         # 발판 한 장 너비 남짓한 둘레에서 가장 높은 자리
				for s: Dictionary in rules.call("_surfaces", room):
					var away: float = maxf(maxf(float(s["left"]) - at.x, at.x - float(s["right"])), 0.0)
					var top: float = float(s["top"])
					if away == 0.0 and top > at.y:
						under = minf(under, top)
					if away < 330.0:
						near = minf(near, top)
				for m: Dictionary in room.get("moving_platforms", []):      # 오가는 발판은 지나는 길 어디에서나 뛸 수 있다
					var a: Vector2 = m["from"]
					var b: Vector2 = m["to"]
					var half: float = float(m.get("w", 170.0)) * 0.5
					if maxf(maxf(minf(a.x, b.x) - half - at.x, at.x - maxf(a.x, b.x) - half), 0.0) < 330.0:
						near = minf(near, minf(a.y, b.y) - 12.0)
				if under - at.y < 60.0:
					continue                  # 높은 선반 위에 얹은 것. 선반에 올라서는 것부터 삼단 점프가 든다
				if absf(under - at.y - StageRewards.GATE_UP) > 24.0 or near - at.y < 238.0:
					bad.append("%s:%d (%d,%d) 발밑까지 %.0f, 곁의 높은 자리까지 %.0f" % [r["id"], seg, int(at.x), int(at.y), under - at.y, near - at.y])
	_check("노란 경험치는 모두 삼단 점프로만 닿는 높이에 있다", bad.is_empty() and rooms >= 12, "방 %d곳 %s" % [rooms, str(bad)])
	var stage: Node = await _boot("route_warehouse", 4, Callable(), 1)
	var p := get_tree().get_first_node_in_group("player") as Player
	_clear_enemies()
	await get_tree().process_frame
	GameState.skills["double_jump"] = 1
	var got: Array = []
	for tier in [0, 2]:
		GameState.skills["glide"] = tier
		p.global_position = Vector2(3740.0, 440.0)
		p.velocity = Vector2.ZERO
		for i in 40:
			await get_tree().physics_frame
		for jump in 3:
			Input.action_press("jump")
			for i in 3:
				await get_tree().physics_frame
			Input.action_release("jump")
			for i in 60:
				if p.velocity.y >= 0.0:
					break
				await get_tree().physics_frame
		for i in 20:
			await get_tree().physics_frame
		got.append(get_tree().get_nodes_in_group("exp_orb").filter(func(o: Node) -> bool: return o.get("is_gate") == true and o.get("collected") != true).size())
	_check("두 번 뛰어서는 그대로 있고 세 번 뛰면 가진다", int(got[0]) == 2 and int(got[1]) < 2, "남은 개수 %s, 발 %s" % [str(got), str(p.global_position)])
	GameState.skills.erase("glide")
	stage.queue_free()
	await get_tree().process_frame

# 같은 모습의 적은 어느 막에서나 똑같다. 조준병은 막 1에 없고, 다시 들어가도 같은 자리에 선다.
func _ace_case() -> void:
	var stood: Array = []
	for one: Array in [["route_back_alley", 0, 0], ["route_warehouse", 4, 1], ["route_warehouse", 4, 1], ["route_car_cover", 12, 0]]:
		var stage: Node = await _boot(str(one[0]), int(one[1]), Callable(), int(one[2]))
		var row: Array = []
		for n in get_tree().get_nodes_in_group("enemy"):
			var e := n as Enemy
			if e == null or e.dead or e.elite:
				continue
			if e.behavior.id == "patrol":
				row.append([int(e.home.x), e.ace])
				var want: int = 5 if e.ace else 3
				_check("경비는 세 발, 조준병은 다섯 발을 버틴다", e.hp == want, "%s 체력 %d" % [one[0], e.hp])
			elif e.behavior.id == "shield":
				_check("방패병의 체력은 언제나 4다", e.hp == 4, "%s 체력 %d" % [one[0], e.hp])
		stood.append(row)
		stage.queue_free()
		await get_tree().process_frame
	_check("막 1에는 조준병이 없다", stood[0].size() > 0 and stood[0].all(func(w: Array) -> bool: return not w[1]), str(stood[0]))
	# 시험 주소(?tex=)와 연습장으로 연 방에도 본편과 같은 적이 선다. 거기서 해 보고 남긴 말이 본편에도 맞아야 한다.
	for one: Array in [["route_back_alley", 0, 0, 0], ["route_warehouse", 4, 1, 1], ["route_car_cover", 12, 0, 3]]:
		var yard: Node = await _boot(str(one[0]), int(one[1]), func() -> void: GameState.playground_active = true, int(one[2]))
		var same: Array = get_tree().get_nodes_in_group("enemy").filter(func(n: Node) -> bool: return n is Enemy and not (n as Enemy).dead and not (n as Enemy).elite and (n as Enemy).behavior.id == "patrol").map(func(n: Node) -> Array: return [int((n as Enemy).home.x), (n as Enemy).ace])
		_check("연습장에도 본편과 같은 적이 선다", str(same) == str(stood[int(one[3])]), "%s 본편 %s 연습장 %s" % [one[0], stood[int(one[3])], same])
		yard.queue_free()
		await get_tree().process_frame
	GameState.playground_active = false
	_check("막 2에는 정찰병과 조준병이 섞이고, 다시 들어가도 같다", str(stood[1]) == str(stood[2]) and stood[1].any(func(w: Array) -> bool: return w[1]) and stood[1].any(func(w: Array) -> bool: return not w[1]), str(stood[1]))
	# 체력을 올린 것은 "견습 요원"이 아닐 때뿐이다. "견습 요원"의 경비는 전처럼 두 발에 쓰러진다.
	var easy: Node = await _boot("route_back_alley", 0, func() -> void: GameState.level = Difficulty.STORY, 0)
	var soft: Array = get_tree().get_nodes_in_group("enemy").filter(func(n: Node) -> bool: return n is Enemy and (n as Enemy).behavior.id == "patrol").map(func(n: Node) -> int: return (n as Enemy).hp)
	_check("\"이야기\"의 경비는 두 발에 쓰러진다", not soft.is_empty() and soft.all(func(h: int) -> bool: return h == 2), str(soft))
	GameState.level = Difficulty.FIELD
	easy.queue_free()
	await get_tree().process_frame
	_check("조준병의 총알이 정찰병의 것보다 빠르다", EnemyBullet.pace(true) > EnemyBullet.pace(false) * 1.3, "%.0f, %.0f" % [EnemyBullet.pace(true), EnemyBullet.pace(false)])

# 폭발물을 겨누는 동안 떨어질 자리는 끝까지 멀어졌다가 다시 가까워진다. 아래쪽 글쇠는 던지지 않고 그만두며, 그 글쇠가 화면에 적혀 있다(2027-01-02).
func _lob_back_case() -> void:
	var stage: Stage = await _boot("route_back_alley", 0) as Stage
	_clear_enemies()
	var p := stage.player as Player
	p.invuln = 9999.0
	GameState.skills = {"explosive": 1}
	p._refresh_skill_charges()
	var board: Node2D = null              # 아래로 내려갈 수 있는 발판. 취소하는 글쇠가 내려가는 글쇠이기도 하다
	for n in get_tree().get_nodes_in_group("platform"):
		if board == null and n is Node2D and (n as Node2D).global_position.y < stage.GROUND_Y - 60.0:
			board = n
	p.global_position = (board.find_children("*", "CollisionShape2D", true, false)[0] as Node2D).global_position + Vector2(0.0, -40.0)
	p.velocity = Vector2.ZERO
	await _ticks(60)
	var stood: float = p.global_position.y
	_check("발판 위에 섰다", p.is_on_floor() and stood < stage.GROUND_Y - 60.0, "%.0f" % stood)
	Input.action_press("skill")
	await _ticks(8)
	_check("바로 던질 때는 취소 안내가 뜨지 않는다", p._charging and not p._grenade_sign.visible)
	var far: Array[float] = []            # 떨어질 자리까지의 거리를 따르는 값(빠르기의 제곱)
	var spot: Callable = func() -> float: return p._grenade_launch_velocity().length_squared()
	for i in int((Player.GRENADE_CHARGE_TIME * 1.5 + Player.GRENADE_STAY) * 60.0) - 8:
		await _ticks(1)
		far.append(spot.call())
	var top: float = Player.GRENADE_MAX_SPEED * Player.GRENADE_MAX_SPEED
	_check("누르고 있으면 끝까지 멀어진다", is_equal_approx(far.max(), top))
	_check("끝까지 가면 다시 가까워진다", far[-1] < top * 0.75 and far[-1] < far[-10], "%.2f" % (far[-1] / top))
	var steps: Array[float] = []
	for i in range(1, 40):
		steps.append(far[i] - far[i - 1])
	_check("떨어질 자리는 고른 빠르기로 멀어진다", steps.max() - steps.min() < steps.max() * 0.02)
	_check("취소하는 글쇠를 알려 준다", p._grenade_sign.visible and p._grenade_sign.position.x + p._grenade_sign.size.x <= -30.0, str(p._grenade_sign.position))
	# 그림이 물리보다 먼저 도는 화면에서는 안내가 글쇠를 먼저 받는다. 그래도 발판을 내려가면 안 된다.
	p._grenade_sign._press()
	Input.action_press("move_down")
	await _ticks(20)
	_check("아래쪽 글쇠를 누르면 던지지 않는다", not p._charging and p.skill_charges == p.skill_max_charges and not p._grenade_sign.visible)
	_check("취소하면서 발판을 내려가지 않는다", absf(p.global_position.y - stood) < 2.0, "%.0f" % p.global_position.y)
	Input.action_release("move_down")
	Input.action_release("skill")
	await _ticks(4)
	_check("취소한 다음에 손을 떼도 던지지 않는다", p.skill_charges == p.skill_max_charges)
	Input.action_press("skill")
	await _ticks(30)
	Input.action_press("move_down")
	await _ticks(2)
	_check("물리가 먼저 돌아도 취소된다", not p._charging and p.skill_charges == p.skill_max_charges)
	Input.action_release("move_down")
	Input.action_release("skill")
	await _ticks(4)
	Input.action_press("skill")
	await _ticks(20)
	Input.action_release("skill")
	await _ticks(2)
	_check("떼면 던진다", not p._charging and p.skill_charges == p.skill_max_charges - 1 and not p._grenade_sign.visible)
	GameState.skills = {}
	stage.queue_free()
	await _frames(3)

# 저격수는 누구나 저격총을, 기관총을 든 로봇은 기관총을 떨어뜨린다. 탄이 남은 총은 이어지는 방으로 들고 가고, 스테이지가 끝나거나 다음이 어두운 방이면 버린다(2027-01-02).
func _fallen_gun_case() -> void:
	var guns: Callable = func() -> Array: return get_tree().get_nodes_in_group("fallen_arm").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	var stage: Stage = await _boot("route_pump_station", 1) as Stage
	var p := stage.player as Player
	p.invuln = 9999.0
	p.global_position = Vector2(1240.0, stage.GROUND_Y - 1.0)
	var sniper: Enemy = null
	for e: Enemy in get_tree().get_nodes_in_group("enemy"):
		if e.behavior.id == "sniper" and absf(e.global_position.x - 1500.0) < 30.0:
			sniper = e
	var high: float = sniper.global_position.y
	_clear_enemies.call_deferred()
	sniper.remove_from_group("enemy")
	await _ticks(20)
	sniper.take_damage(9)
	await _ticks(110)
	var found: Array = guns.call()
	_check("발판 위의 저격수가 쓰러지면 저격총이 요원이 있는 바닥까지 떨어진다", found.size() == 1 and (found[0] as FallenArm).kind == Arms.RIFLE and (found[0] as FallenArm)._rest
			and (found[0] as FallenArm).global_position.y > high + 200.0 and (found[0] as FallenArm).global_position.x < 1500.0, str(found.map(func(f: FallenArm) -> Vector2: return f.global_position)))
	HealShardPips.pop_over(p)                        # 가까이에서 쓰러뜨리면 조각을 얻자마자 총을 집는다
	if found.size() == 1:
		p.global_position = Vector2((found[0] as FallenArm).global_position.x, stage.GROUND_Y - 1.0)
	await _ticks(4)
	var pips := p.get_node("HealPop") as Node2D
	_check("떠 있던 회복 조각 표시가 남은 탄 표시 위로 비켜난다", pips.position.y + 15.0 < RoundsMark.AT.y - 8.0, str(pips.position))
	HealShardPips.pop_over(p)
	_check("총을 든 채로 얻은 조각의 표시도 남은 탄 표시를 가리지 않는다", pips.position.y + 15.0 < RoundsMark.AT.y - 8.0, str(pips.position))
	_check("그 위로 지나가면 줍는다", p.arm is HeldArm and (p.arm as HeldArm).kind == Arms.RIFLE and (p.arm as HeldArm).left == Arms.full(Arms.RIFLE))
	HeldArm.carry(p, GameState.room_ahead())
	await _ticks(30)
	_check("스테이지의 마지막 방에서는 나가면서 버린다", GameState.room_ahead().is_empty() and p.arm == null and GameState.carried_arm.is_empty())
	stage.queue_free()
	await _frames(3)
	# 이어지는 방. 게임이 방을 옮기는 길 그대로 간다
	stage = await _boot("route_server_hall", 6) as Stage
	p = stage.player as Player
	p.invuln = 9999.0
	HeldArm.give(p, Arms.MG, 20)
	GameState.bot_headless = true
	stage.stage_clear._begin_segment_transition()
	for i in 300:
		await _ticks(1)
		if GameState.current_segment == 1:
			break
	GameState.bot_headless = false
	_check("들고 있던 총은 다음 방으로 가져간다", GameState.carried_arm == [Arms.MG, 20, "route_server_hall", 1], str(GameState.carried_arm))
	stage.queue_free()
	await _frames(3)
	var had: Array = GameState.carried_arm.duplicate()
	for seg: int in [1, 0]:
		stage = await _boot("route_server_hall", 6, func() -> void: GameState.carried_arm = had.duplicate(), seg) as Stage
		p = stage.player as Player
		if seg == 1:
			_check("다음 방에 남은 탄 그대로 들고 선다", p.arm is HeldArm and (p.arm as HeldArm).kind == Arms.MG and (p.arm as HeldArm).left == 20)
		else:
			_check("쓰러져서 첫 방부터 다시 할 때는 들고 있지 않다", p.arm == null)
		stage.queue_free()
		await _frames(3)
	# 다음이 어두운 방이면 버리고, 어두운 방의 저격수는 떨어뜨리지 않는다
	stage = await _boot("route_substation", 4, Callable(), 1) as Stage
	p = stage.player as Player
	HeldArm.give(p, Arms.MG, 20)
	HeldArm.carry(p, GameState.room_ahead())
	await _ticks(30)
	_check("다음이 어두운 방이면 버리고 간다", p.arm == null and GameState.carried_arm.is_empty())
	stage.queue_free()
	await _frames(3)
	stage = await _boot("route_substation", 4, Callable(), 2) as Stage
	for e: Enemy in get_tree().get_nodes_in_group("enemy"):
		if e.behavior.id == "sniper":
			e.take_damage(99)
	await _ticks(20)
	_check("어두운 방의 저격수는 총을 떨어뜨리지 않는다", (guns.call() as Array).is_empty())
	stage.queue_free()
	await _frames(3)
	# 어느 난이도에서나 기관총을 든 로봇이 온다
	for level: int in [Difficulty.STORY, Difficulty.ROOKIE, Difficulty.LEGEND]:
		_rushed = true
		stage = await _boot("route_cooling", 3, func() -> void: GameState.level = level) as Stage
		_rushed = false
		(stage.player as Player).invuln = 9999.0
		(stage.player as Player).global_position = Vector2(1380.0, stage.GROUND_Y - 1.0)
		var robot: Enemy = null
		for i in 400:
			await _ticks(1)
			for e: Enemy in get_tree().get_nodes_in_group("enemy"):
				if e.arms == Arms.MG:
					robot = e
			if robot != null:
				break
		_check("%s: 기관총을 든 로봇이 온다" % Difficulty.NAMES[level], robot != null and robot.robot and not robot.elite)
		if robot != null:
			robot.take_damage(99)
			await _ticks(10)
			_check("%s: 쓰러지면 기관총을 떨어뜨린다" % Difficulty.NAMES[level], (guns.call() as Array).any(func(f: FallenArm) -> bool: return f.kind == Arms.MG))
		stage.queue_free()
		await _frames(3)
	GameState.level = Difficulty.FIELD

# 몸이 겹친 적은 총알이 지나쳐 버리므로 개머리로 친다(CloseHit). 맞은 적은 밀려나고, 요원이 먼저 쳤으면 다치지 않는다.
func _close_hit_case() -> void:
	var stage: Stage = await _boot("route_back_alley", 0) as Stage
	stage.death_transition_enabled = false
	var p := stage.player as Player
	var waves: StageWaves = stage.waves
	# [이름, 적의 종류, 요원에게서 떨어진 거리, 적이 보는 쪽(요원을 보면 -1), 달려드는 중인가]
	for one: Array in [["앞에 겹친 경비", 0, 14.0, -1, false], ["등 쪽에 겹친 경비", 0, -20.0, 1, false], ["몸이 닿은 경비", 0, 36.0, -1, false],
			["돌진하는 경비", 0, 40.0, -1, true], ["붙어 있는 로봇", 0, 30.0, -1, false], ["방패병의 앞", 4, 34.0, -1, false], ["방패병의 등", 4, 34.0, 1, false], ["떨어져 있는 경비", 0, 90.0, -1, false]]:
		_clear_foes()
		get_tree().call_group("player_bullet", "queue_free")
		p.global_position = Vector2(760.0, stage.GROUND_Y - 1.0)
		p.velocity = Vector2.ZERO
		p.facing = 1
		p.invuln = 9999.0
		p.attack_cd = 0.0
		await _ticks(30)
		var metal: Dictionary = {"ace": true} if str(one[0]) == "붙어 있는 로봇" else {}
		var e := waves._spawn_enemy(int(one[1]), Vector2(p.global_position.x + float(one[2]), p.global_position.y), -1, -1, false, false, metal) as Enemy
		await _ticks(2)
		e.dir = int(one[3])
		e.global_position.x = p.global_position.x + float(one[2])
		if one[4]:
			(e.behavior as PatrolBehavior).state = PatrolBehavior.State.CHARGING
			(e.behavior as PatrolBehavior).state_timer = 0.5
		var hp: int = e.hp
		var hearts: int = GameState.player_hp
		var at: float = e.global_position.x
		var shots: int = p.shots_fired
		p.invuln = 0.0
		p.attack_cd = 0.3 if str(one[0]) == "몸이 닿은 경비" else 0.0      # 막 쏜 다음이어도 바로 친다
		Input.action_press("attack")
		await _ticks(2)
		var flew: int = get_tree().get_nodes_in_group("player_bullet").size()
		Input.action_release("attack")
		var way: int = p.facing
		_check("%s: 로봇이나 방패를 쳤을 때만 총이 튕긴다" % one[0], p.bounced == (str(one[0]) in ["붙어 있는 로봇", "방패병의 앞"]))
		await _ticks(24 if metal.is_empty() else 70)      # 로봇은 하던 대로 총을 들었다가 내리친다
		var lost: int = hp - e.hp if is_instance_valid(e) else hp
		var moved: float = e.global_position.x - at if is_instance_valid(e) else 0.0
		var said: String = "깎인 체력 %d, 밀려난 거리 %.0f, 총알 %d, 요원이 잃은 하트 %d, 보는 쪽 %d" % [lost, moved, flew, hearts - GameState.player_hp, way]
		match str(one[0]):
			"떨어져 있는 경비":
				_check("%s: 쏜다" % one[0], flew == 1 and p.jab_t <= 0.0, said)
			"돌진하는 경비":
				_check("%s: 맞기는 하지만 밀리지 않고 하던 대로 요원을 친다" % one[0], lost == 1 and flew == 0 and moved < 5.0 and GameState.player_hp == hearts - 1, said)
			"붙어 있는 로봇":
				_check("%s: 다치지도 밀리지도 않고, 하던 공격도 끊기지 않아서 요원을 친다" % one[0], e.robot and lost == 0 and flew == 0 and absf(moved) < 12.0 and GameState.player_hp == hearts - 1, said)
			"방패병의 앞":
				_check("%s: 다치지 않고 방패째로 조금 밀리며, 요원도 다치지 않는다" % one[0], lost == 0 and flew == 0 and moved > 15.0 and GameState.player_hp == hearts, said)
			"등 쪽에 겹친 경비":
				_check("%s: 돌아서서 치고 그쪽으로 밀어낸다" % one[0], lost == 1 and flew == 0 and moved < -40.0 and way == -1 and GameState.player_hp == hearts, said)
			_:
				_check("%s: 총알만큼 깎고 밀어내며, 요원은 다치지 않는다" % one[0], lost == 1 and flew == 0 and moved > 40.0 and GameState.player_hp == hearts, said)
		_check("%s: 공격한 것으로 센다" % one[0], p.shots_fired == shots + 1)
		p.invuln = 9999.0
	stage.queue_free()
	await get_tree().process_frame

# 서 있는 적의 그림은 요원이 다가온다고 움직이지 않는다. 가까이 오면 뒤로 물러나게 그렸더니 밀리는 것처럼 보인다는 말을 두 번 들었다(2026-12-27, 31).
func _lane_case() -> void:
	var stage: Stage = await _boot("route_back_alley", 0) as Stage
	stage.death_transition_enabled = false
	var p := stage.player as Player
	for one: Array in [["경비", 0], ["저격수", 1], ["방패병", 4], ["재머", 5], ["호출병", 6], ["유탄병", 7]]:
		_clear_foes()
		p.invuln = 9999.0
		p.global_position = Vector2(500.0, stage.GROUND_Y - 1.0)
		var e := stage.waves._spawn_enemy(int(one[1]), Vector2(760.0, stage.GROUND_Y - 1.0)) as Enemy
		e.harmless = true
		await _ticks(20)
		var deep: Array = []
		for far: float in [220.0, 90.0, 60.0, 30.0, 0.0, -30.0, -90.0]:
			p.invuln = 9999.0
			p.global_position = Vector2(e.global_position.x - far, stage.GROUND_Y - 1.0)
			await _ticks(8)
			deep.append((e.visual as ActorRig).aside)
		_check("%s: 요원이 앞을 지나가도 그림이 앞뒤로 움직이지 않는다" % one[0], float(deep.max()) - float(deep.min()) < 0.5 and float(deep.min()) > 5.0, str(deep))
	stage.queue_free()
	await get_tree().process_frame

# 연습장의 방 고르기에는 본편의 방이 모두 있다. 지도에 나오지 않는 지하 승강장이 빠져 있던 적이 있다(2026-12-29).
func _practice_case() -> void:
	var o := PlaygroundOverlay.new()
	var box: Control = o._build_route_section()
	var names: Array = box.find_children("*", "Button", true, false).map(func(b: Node) -> String: return (b as Button).text)
	var missing: Array = []
	for r: Dictionary in RouteData.every_place():
		if not (r.has("disposal") or bool(r.get("story_only", false)) or str(r["id"]) == "route_core_recovery" or names.has(str(r["name"]))):
			missing.append(r["name"])
	_check("연습장에서 본편의 모든 방을 고를 수 있다", names.size() > 20 and missing.is_empty() and names.has("지하 승강장"), "%d곳, 빠진 곳 %s" % [names.size(), str(missing)])
	box.free()
	o.free()

func _platform_case() -> void:
	# 막4 2번째 스테이지로 부팅(막 진입 잠금 컷씬의 시간 감속·pause 회피).
	var stage: Node = await _boot("route_freight_lift", 10)
	var p: CharacterBody2D = get_tree().get_first_node_in_group("player") as CharacterBody2D
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e):
			e.set("harmless", true)
	var hp: Node2D = null
	var vp: Node2D = null
	for m in get_tree().get_nodes_in_group("moving_platform"):
		var fx: float = float(m.get("_from").x)
		if absf(fx - 800.0) < 1.0:
			hp = m
		elif absf(fx - 1330.0) < 1.0:
			vp = m
	_check("이동 발판 확보(수평 800 · 수직 1330)", hp != null and vp != null)
	if hp == null or vp == null:
		stage.queue_free()
		return
	# 수평 리프트 · 한 주기(5s) 상대 x 흔들림.
	p.global_position = hp.global_position + Vector2(0.0, -14.0)
	p.velocity = Vector2.ZERO
	await get_tree().create_timer(0.5).timeout
	var off0: float = p.global_position.x - hp.global_position.x
	var worst: float = 0.0
	var t: float = 0.0
	while t < 5.2:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		worst = maxf(worst, absf(p.global_position.x - hp.global_position.x - off0))
	_check("수평 리프트 탑승 흔들림 ≤ 0.05px", worst <= 0.05, "worst=%.2f" % worst)
	# 수직 리프트 · 접지 유지 + 윗면 오차.
	p.global_position = vp.global_position + Vector2(0.0, -14.0)
	p.velocity = Vector2.ZERO
	await get_tree().create_timer(0.5).timeout
	var lost: int = 0
	var worst_y: float = 0.0
	var t2: float = 0.0
	while t2 < 4.6:
		await get_tree().physics_frame
		t2 += get_physics_process_delta_time()
		if not p.is_on_floor():
			lost += 1
		worst_y = maxf(worst_y, absf(p.global_position.y - (vp.global_position.y - 12.0)))
	_check("수직 리프트 접지 유지 · 윗면 오차 ≤ 3.5px", lost == 0 and worst_y <= 3.5, "lost=%d worst_y=%.2f" % [lost, worst_y])
	stage.queue_free()
	await get_tree().process_frame

func _ambush_case() -> void:
	var stage: Node = await _boot("route_back_alley", 1)
	var p: CharacterBody2D = get_tree().get_first_node_in_group("player") as CharacterBody2D
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e):
			e.set("harmless", true)
	var waves: StageWaves = stage.get("waves") as StageWaves
	stage._map_data["ambushes"] = [{"x": 900.0, "enemies": {"patrol": [{"pos": Vector2(620.0, 600.0), "post": true}]}}]
	waves._arm_ambushes()
	var count := func() -> int:
		return get_tree().get_nodes_in_group("enemy").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size()
	var before: int = count.call()
	var stand := func(x: float, sec: float) -> void:
		var t: float = 0.0
		while t < sec:
			p.global_position = Vector2(x, 600.0)
			p.velocity = Vector2.ZERO
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
	await stand.call(880.0, 1.2)
	_check("선을 넘기 전에는 나오지 않는다", count.call() == before and waves._ambushes.size() == 1)
	await stand.call(930.0, 0.4)
	_check("선을 넘으면 예고가 먼저 뜬다", waves._wave_pending_spawns == 1 and count.call() == before, "pending=%d" % waves._wave_pending_spawns)
	await stand.call(930.0, 0.6)
	var born: Node2D = null
	for e in get_tree().get_nodes_in_group("enemy"):
		if absf((e as Node2D).global_position.x - 620.0) < 60.0 and not bool(e.get("harmless")):
			born = e
	_check("0.85초 뒤에 요원을 보며 나온다", count.call() == before + 1 and born != null and int(born.get("dir")) == 1 and waves._wave_pending_spawns == 0)
	if born != null:
		born.set("harmless", true)
	await stand.call(700.0, 0.2)
	await stand.call(960.0, 1.2)
	_check("한 번 터진 매복은 다시 터지지 않는다", count.call() == before + 1 and waves._ambushes.is_empty())
	GameState.level_here = Difficulty.STORY
	waves._arm_ambushes()
	_check("\"이야기\"에서는 걸리지 않는다", waves._ambushes.is_empty())
	GameState.level_here = Difficulty.FIELD
	stage.queue_free()
	await get_tree().process_frame

# 저지선의 요원은 다섯 발씩 쏘고 총구가 방벽보다 낮다. 그래서 안내대로 방벽 뒤에서 쏘면 몇 초 만에 제 방벽이 다 부서졌다.
func _cover_case() -> void:
	var stage: Node = await _boot("route_back_alley", 1)
	_clear_enemies()
	await get_tree().process_frame
	const Y: float = -900.0   # 방의 발판과 벽이 없는 높은 곳에 세워 두고 본다
	var put := func(x: float, style: String) -> DestructibleCover:
		var c := DestructibleCover.new()
		stage.add_child(c)
		c.position = Vector2(x, Y)
		c.setup(90.0, 90.0, 9, style)
		return c
	# 엄폐물의 왼쪽 옆면에서 gap 만큼 떨어져 다섯 발을 부채꼴로 쏘고, 반대쪽까지 나간 탄의 수를 센다.
	var volley := func(c: DestructibleCover, gap: float) -> int:
		var shots: Array = []
		for deg in [-20.0, -10.0, 0.0, 10.0, 20.0]:
			var b := Bullet.new()
			b.angle = deg_to_rad(float(deg))
			b.position = c.position + Vector2(-45.0 - gap, -45.0)
			stage.add_child(b)
			shots.append(b)
		var out: int = 0
		for i in 26:
			await get_tree().physics_frame
			for s in shots:
				if is_instance_valid(s) and not (s as Node).is_queued_for_deletion() and (s as Bullet).global_position.x > c.position.x + 60.0:
					out += 1
			shots = shots.filter(func(s: Variant) -> bool: return is_instance_valid(s) and (s as Bullet).global_position.x <= c.position.x + 60.0)
		return out
	var car: DestructibleCover = put.call(1000.0, "car")
	await get_tree().physics_frame
	var passed: int = await volley.call(car, 90.0)
	_check("차는 요원의 탄을 막고, 다섯 발의 사격에 한 번만 깎인다", passed == 0 and car._hp == 8, "나간 탄 %d, 내구 %d" % [passed, car._hp])
	await volley.call(car, 90.0)
	_check("다음 사격은 따로 센다", car._hp == 7, "내구 %d" % car._hp)
	var wall: DestructibleCover = put.call(1600.0, "barricade")
	await get_tree().physics_frame
	passed = await volley.call(wall, 90.0)
	_check("방벽 곁에서 쏜 탄은 틈으로 다 나간다", passed == 5 and wall._hp == 9, "나간 탄 %d, 내구 %d" % [passed, wall._hp])
	passed = await volley.call(wall, 260.0)
	_check("멀리서 쏜 탄은 방벽에 막히고 방벽을 깎는다", wall._hp == 8, "내구 %d" % wall._hp)
	var hot := EnemyBullet.new()
	hot.velocity = Vector2(330.0, 0.0)
	hot.position = wall.position + Vector2(-125.0, -45.0)
	stage.add_child(hot)
	await get_tree().create_timer(0.6).timeout
	_check("적의 탄은 곁에서 쏴도 막힌다", not is_instance_valid(hot) and wall._hp == 7, "내구 %d" % wall._hp)
	stage.queue_free()
	await get_tree().process_frame

func _wave_count_case() -> void:
	var stage: Node = await _boot("route_holdout", 11)
	var waves: StageWaves = stage.get("waves") as StageWaves
	var wave: Dictionary = waves._waves_data[3]   # 저격수가 발판 위에 서는 웨이브
	_clear_enemies()
	await get_tree().process_frame
	var told: Array = []
	for kind in (wave["enemies"] as Dictionary).values():
		for entry in kind:
			told.append(MapData.enemy_pos(entry).x)
	waves._do_spawn_wave(3)
	var born: Array = []
	for e in get_tree().get_nodes_in_group("enemy"):
		if not e.is_queued_for_deletion():
			born.append((e as Node2D).global_position.x)
	told.sort()
	born.sort()
	_check("위험도 3인 웨이브도 적힌 수만큼 적힌 자리에 나온다", GameState.current_route_risk == 3 and told == born, "적힌 %s, 나온 %s" % [told, born])
	stage.queue_free()
	await get_tree().process_frame

# 감시 복도의 빔은 요원의 화면 둘레만 훑는다. 화면 안에서 켜지거나 꺼지지 않아야 하고, 관문 앞에 서 있으면 문이 제때 열려야 한다.
# 폰은 화면이 1600px까지 넓어지므로 두 폭에서 본다. 정비 통로는 화면과 상관없이 굴 전체를 훑는다.
func _sweep_beam_case() -> void:
	var win: Window = get_window()
	for wide in [1280, 1600]:
		win.content_scale_size = Vector2i(int(wide), 720)
		var stage: Node = await _boot("route_scanner_sweep", 10)
		_clear_enemies()
		var got: Dictionary = {"cues": 0}
		var hear := func(id: String) -> void:
			if id == "beam_near":
				got["cues"] = int(got["cues"]) + 1
		SfxPlayer.sfx_played.connect(hear)
		# 출발점에서 기다리기, 앞으로 걷기, 관문 앞에서 기다리기, 물러났다가 돌아오기, 관문을 지나 끝까지 걷기
		await _watch_beam(stage, got, 180.0, 180.0, 4.5)
		_check("%d: 출발점에 서 있으면 빔에 닿지 않는다" % wide, int(got["touch"]) == 0)
		await _watch_beam(stage, got, 180.0, 3520.0, 14.0)
		var seen: String = str(got["popped"])
		await _watch_beam(stage, got, 3520.0, 3520.0, 14.0)
		_check("%d: 관문 앞에 서 있으면 문이 다시 열린다" % wide, int(got["opens"]) >= 2 and float(got["shut"]) <= 5.5 and float(got["open"]) >= 2.2,
			"열림 %d번, 닫힌 채 가장 길게 %.1f초, 열린 시간 %.1f초" % [int(got["opens"]), float(got["shut"]), float(got["open"])])
		_check("%d: 소리가 빔보다 먼저 온다" % wide, float(got["warn"]) >= 2.4 and float(got["cycle"]) >= 5.0, "닿기 %.1f초 전, 간격 %.1f초" % [float(got["warn"]), float(got["cycle"])])
		seen += str(got["popped"])
		await _watch_beam(stage, got, 3520.0, 2300.0, 3.0)
		await _watch_beam(stage, got, 2300.0, 3560.0, 3.0)
		await _watch_beam(stage, got, 3560.0, 3560.0, 7.0)
		_check("%d: 물러났다가 돌아와도 문이 열린다" % wide, int(got["opens"]) >= 1 and float(got["open"]) >= 2.2, "열림 %d번, %.1f초" % [int(got["opens"]), float(got["open"])])
		seen += str(got["popped"])
		await _watch_beam(stage, got, 3760.0, 6480.0, 8.0)
		seen += str(got["popped"])
		_check("%d: 빔이 화면 안에서 켜지거나 꺼지지 않는다" % wide, seen == "", seen)
		SfxPlayer.sfx_played.disconnect(hear)
		stage.queue_free()
		await get_tree().process_frame
	win.content_scale_size = Vector2i(1280, 720)

# 요원을 x0에서 x1까지 sec초 동안 옮기면서 빔을 지켜본다. 켜진 자리와 꺼진 자리가 화면 안이면 popped에 적는다(레일의 양 끝은 빼고).
func _watch_beam(stage: Node, got: Dictionary, x0: float, x1: float, sec: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as CharacterBody2D
	var cam: Camera2D = stage.get("camera")
	var gate: Object = stage.get("mid_gate") as Object
	var beam: SweepBeam = (stage.get("gimmicks") as StageGimmicks)._sweep_beam_node
	var dt: float = 1.0 / 60.0
	var feet: float = float(stage.get("GROUND_Y")) - 1.0
	got.merge({"touch": 0, "opens": 0, "shut": 0.0, "open": 0.0, "warn": 99.0, "cycle": 99.0, "popped": "", "from": 0.0, "to": 0.0}, true)
	var phase: String = beam._phase
	var was_open: bool = bool(gate.get("_mid_gate_pass_open"))
	var held: float = -1.0
	var lit: float = -1.0
	var n: int = roundi(sec / dt)
	p.set("clear_protect", true)
	for i in n:
		p.global_position = Vector2(lerpf(x0, x1, float(i) / float(n)), feet)
		p.velocity = Vector2.ZERO
		await get_tree().physics_frame
		var t: float = float(i) * dt
		var half: float = p.get_viewport_rect().size.x * 0.5
		var mid: float = cam.get_screen_center_position().x
		if beam._phase != phase:
			var at: float = beam._from if beam._phase == "telegraph" else (beam._stop if beam._phase == "rest" else INF)
			if at < beam.x_end and at > beam.x_start and absf(at - mid) < half + 46.0:
				got["popped"] = str(got["popped"]) + "%s %.0f(화면 %.0f~%.0f) " % [beam._phase, at, mid - half, mid + half]
			if beam._phase == "telegraph":
				got["from"] = at
				if lit >= 0.0:
					got["cycle"] = minf(float(got["cycle"]), t - lit)
				lit = t
			elif beam._phase == "rest":
				got["to"] = beam._stop
			phase = beam._phase
		if phase == "sweep" and absf(p.global_position.x - beam._beam_x) <= beam.beam_half:
			got["touch"] = int(got["touch"]) + 1
			if lit >= 0.0:
				got["warn"] = minf(float(got["warn"]), t - lit)
		var open_now: bool = bool(gate.get("_mid_gate_pass_open"))
		if open_now != was_open:
			if held >= 0.0:
				got["open" if was_open else "shut"] = maxf(float(got["open" if was_open else "shut"]), t - held)
			got["opens"] = int(got["opens"]) + (1 if open_now else 0)
			held = t
			was_open = open_now

# 이 처리는 한때 배경을 그리는 코드에만 있어서, 배경을 새로 그리면서 조용히 사라졌다(2026-12-23).
func _escape_music_case() -> void:
	for rid in ["route_escape", "route_escape_extract", "route_escape_destroy", "route_escape_conceal", "route_escape_leave"]:
		var stage: Node = await _boot(rid, 14, Callable(), MapData.segment_count(rid) - 1)
		var p: Node2D = get_tree().get_first_node_in_group("player")
		for e in get_tree().get_nodes_in_group("enemy"):
			e.set("harmless", true)
		var back: StageBackdrop = stage.get("backdrop")
		var way: float = signf(back.fade_to - back.fade_from)
		var got: Array = []
		for x in [back.fade_from - 700.0 * way, back.fade_from + 5.0 * way, (back.fade_from + back.fade_to) * 0.5, back.fade_to - 30.0 * way]:
			p.global_position.x = float(x)
			back.tick(0.0)
			got.append(float(BgmPlayer.get("_extra_db")))
		_check("%s 음악이 길의 뒤 절반에서만 잦아든다" % rid,
			is_zero_approx(got[0]) and float(got[1]) > -1.0 and absf(float(got[2]) + 30.0) < 1.0 and float(got[3]) < -55.0, str(got))
		stage.queue_free()
		await get_tree().process_frame
	var next: Node = await _boot("route_back_alley", 0)
	_check("다음 방에서 음량이 돌아온다", is_zero_approx(float(BgmPlayer.get("_extra_db"))))
	next.queue_free()
	await get_tree().process_frame

func _death_beat_case() -> void:
	var stage: Node = await _boot("route_back_alley", 1)
	stage.set("death_transition_enabled", false)
	var p: Node = get_tree().get_first_node_in_group("player")
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e):
			e.set("harmless", true)
	GameState.player_hp = 1
	p.set("invuln", 0.0)
	p.call("take_hit", 1)
	await get_tree().create_timer(0.15, true, false, true).timeout   # 실시간 0.15s
	_check("사망 순간 슬로모 진입(time_scale < 0.3)", Engine.time_scale < 0.3 and bool(stage.get("_death_beat_active")), "ts=%.2f" % Engine.time_scale)
	await get_tree().create_timer(1.4, true, false, true).timeout    # 실시간 1.4s · 박자 종료 후
	_check("박자 종료 후 time_scale 1.0 복원", is_equal_approx(Engine.time_scale, 1.0), "ts=%.2f" % Engine.time_scale)
	Engine.time_scale = 1.0
	# 오버레이 확장(09-03) · 박자 끝 = 씬 전환이 아니라 pause + 죽은 화면 위 death.tscn.
	stage.call("_open_death_overlay")
	await get_tree().process_frame
	var death_n: Node = null
	for c in stage.get_children():
		if c is CanvasLayer:
			for cc in (c as Node).get_children():
				if (cc as Node).get("overlay_mode") != null:
					death_n = cc
	_check("사망 오버레이 · pause + death 노드 존재", get_tree().paused and death_n != null)
	_check("사망 오버레이 · overlay_mode 켜짐", death_n != null and bool(death_n.get("overlay_mode")))
	# 09-11 재현: Death가 ESC로 pause를 푼 직후 같은 ESC가 Stage._unhandled_input에 닿는 순서. 사망 중엔 일시정지
	# 메뉴가 열리면 안 된다(열리면 트리가 다시 pause된 채 타이틀로 넘어가 메뉴가 안 눌린다).
	get_tree().paused = false
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	stage.call("_unhandled_input", esc)
	_check("사망 중 ESC → 일시정지 메뉴 안 열림 · pause 안 걸림", stage.get("pause_overlay") == null and not get_tree().paused)
	get_tree().paused = false
	stage.queue_free()
	await get_tree().process_frame
	var full: float = await _beat_length(false)
	var held: float = await _beat_length(true)
	_check("물리 프레임에서 쓰러져도 박자가 0.9초를 채운다", absf(full - 0.9) < 0.06, "%.2f초" % full)
	_check("방향키를 누른 채 쓰러져도 첫 0.25초는 보여 준다", held >= 0.25 and held < 0.36, "%.2f초" % held)
	for how in ["출구", "마지막 적", "첫 보스"]:
		var clear: bool = await _clear_while(how, false)
		var dying: bool = await _clear_while(how, true)
		_check("쓰러지는 사이에는 깬 것이 아니다: %s" % how, clear and not dying, "살아서=%s 쓰러지면서=%s" % [clear, dying])
	# 쓰러지는 사이에 조각을 먹어 레벨이 오른다
	var last: Node = await _boot("route_back_alley", 1)
	_clear_enemies()
	_die_now()
	last.call("_on_xp_collected", true)
	await get_tree().create_timer(1.1, true, false, true).timeout
	LevelUpOverlay._finish(last.get("levelup_overlay"), "", Callable(last, "_on_levelup_picked"))
	for i in 3:
		await get_tree().process_frame               # 카드가 정말로 걷힌 다음에 본다. 걷히면서 세계를 푼 적이 있다
	_check("쓰러지는 사이에 뜬 레벨업 카드를 골라도 세계는 멈춘 채다", get_tree().paused and (last.get("death") as StageDeath).screen != null)
	get_tree().paused = false
	last.queue_free()
	await get_tree().process_frame

# 물리 프레임에서 쓰러진 요원의 박자가 실시간으로 몇 초인가. held 면 방향키를 누른 채다.
func _beat_length(held: bool) -> float:
	var stage: Node = await _boot("route_back_alley", 1)
	stage.set("death_transition_enabled", false)
	await get_tree().physics_frame
	if held:
		Input.action_press("move_right")
	var clock: SceneTreeTimer = get_tree().create_timer(3.0, true, false, true)
	_die_now()
	while not is_equal_approx(Engine.time_scale, 1.0) and clock.time_left > 0.0:
		await get_tree().process_frame
	Input.action_release("move_right")
	stage.queue_free()
	await get_tree().process_frame
	return 3.0 - clock.time_left

# 방을 깰 일이 벌어졌을 때 깬 것으로 쳤는가. dying 이면 요원이 쓰러지는 사이에 벌어진다.
func _clear_while(how: String, dying: bool) -> bool:
	var route: Array = {"출구": ["route_back_alley", 1], "마지막 적": ["route_datacenter", 7], "첫 보스": ["route_lab", 8]}[how]
	var stage: Node = await _boot(str(route[0]), int(route[1]), func() -> void: GameState.boss_phase_reached = 3 if how == "첫 보스" else 0)
	stage.set("death_transition_enabled", false)
	var p: Player = get_tree().get_first_node_in_group("player") as Player
	var last: Node = null
	if how != "첫 보스":
		_clear_enemies()
		await get_tree().process_frame
	if how == "마지막 적":
		var waves: StageWaves = stage.get("waves") as StageWaves
		waves._wave_spawned.fill(true)
		last = waves._spawn_enemy(0, p.global_position + Vector2(300.0, 0.0))
		stage.set("_enemies_remaining", 1)
	await get_tree().physics_frame
	if dying:
		_die_now()
	match how:
		"출구":
			p.global_position = Vector2((stage.get("_goal_pos") as Vector2).x, p.global_position.y)
		"마지막 적":
			last.call("take_damage", 99, 1)
		"첫 보스":
			get_tree().get_first_node_in_group("boss").set("dead", true)
			(stage.get("sentinel_director") as Object).call("_on_boss_killed", p.global_position)
	await get_tree().create_timer(0.7, true, false, true).timeout
	var won: bool = GameState.boss_phase_reached == 0 if how == "첫 보스" else bool(stage.get("goal_reached"))
	StoryDialogue.active = null
	get_tree().paused = false
	Engine.time_scale = 1.0
	GameState.restrict_combat_input = false
	stage.queue_free()
	await get_tree().process_frame
	return won

# ⑦ 보스전에서 쓰러지면 막의 처음이 아니라 그때의 단계에서 다시 한다. 14-1 의 장마다 다시 여는 것은 tools/FinalPlay.gd 가 끝까지 해 본다.
func _boss_phases_case() -> void:
	GameState.start_main_game()
	GameState.current_stage = 13
	for r in RouteData.ALL_ROUTES:
		var rd: Dictionary = r
		if str(rd.get("id", "")) == "route_core_recovery":
			GameState.record_route_choice(rd, "")
	GameState.rival_phase_reached = 2
	GameState.register_death()
	_check("14-1 에서 쓰러지면 그 단계의 처음에서 다시 한다", GameState.rival_phase_reached == 2 and GameState.death_restart_in_place and GameState.current_stage == 13)
	# SENTINEL 은 닿았던 페이즈의 체력으로 서고, 이미 쓴 구멍은 망가진 채로 있다.
	for one: Array in [[2, [480], 1], [3, [480, 1720], 0]]:
		var lab: Node = await _sentinel(one[0], one[1])
		var b: BossSentinel = _sd(lab).boss
		var live: Array = _steams(lab)
		_check("SENTINEL 에게 쓰러지면 페이즈 %d에서 다시 한다" % one[0], b.phase == one[0] and b.falls == (one[1] as Array).size() and b.hp == (b.p3_threshold if one[0] == 3 else b.p2_threshold),
			"페이즈 %d, 떨어진 횟수 %d, 체력 %d/%d" % [b.phase, b.falls, b.hp, b.max_hp])
		_check("이미 쓴 구멍은 망가진 채로 있고 남은 구멍은 %d개이다" % one[2], live.size() == one[2] and live.all(func(g: SentinelSteam) -> bool: return g.x == 1720.0)
			and get_tree().get_nodes_in_group("steam_vent").filter(func(v: SteamVent) -> bool: return v.dark).size() == (one[1] as Array).size())
		await _leave(lab)

# ─── 증기로 싸우는 첫 보스 ───

# 싸움이 시작된 격납고. held 는 증기를 맡겼는지(1) 끊었는지(2)이다.
func _sentinel(phase: int = 0, holes: Array = [], held: int = 1) -> Node:
	var lab: Node = await _boot("route_lab", 8, func() -> void:
		GameState.held["steam"] = held
		GameState.boss_phase_reached = phase
		GameState.boss_holes = holes.duplicate()
		GameState.boss_intro_seen_run = true
		GameState.playground_active = true)
	lab.set("death_transition_enabled", false)
	(get_tree().get_first_node_in_group("player") as Player).clear_protect = true
	return lab

func _leave(lab: Node) -> void:
	GameState.boss_phase_reached = 0
	GameState.boss_holes = []
	GameState.playground_active = false
	get_tree().paused = false
	Engine.time_scale = 1.0
	lab.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame

func _steams(lab: Node) -> Array:
	return (lab.get("hall") as CutRoom).devices.filter(func(d: Node2D) -> bool: return d is SentinelSteam)

# 배전함은 쏘면 부서지고, 그 장치는 아무의 것도 아니게 된다. 장치의 종류마다 하나씩 본다. 몸이 닿으면 멈추지 않고도 VEIL 이 들어간다.
func _shut(stage: Node) -> void:
	stage.queue_free()
	await _ticks(4)

# 이 적이 쓰는 그림의 이름
func _sheet_of(e: Node) -> String:
	for c in e.find_children("*", "Node2D", true, false):
		if c is ActorRig:
			return (c as ActorRig)._sheet()
	return ""

# 떼로 몰려오는 경비(StageRush). 선을 지나면 표에 적힌 수만큼 줄을 타고 내려오고, 한 발에 쓰러지고, 경험치는 무리에서 하나만 남긴다.
# 화면에 적이 많으면 자리가 날 때까지 기다리고, 이야기 모드에서는 둘만 온다. 자리마다의 검사는 tools/RushSweep.gd 가 한다.
func _rush_men_case() -> void:
	_rushed = true
	for easy: bool in [false, true]:
		var stage: Stage = await _boot("route_testing_grounds", 8, func() -> void: GameState.level = Difficulty.STORY if easy else Difficulty.FIELD) as Stage
		var row: Dictionary = (stage._map_data.get("rush", [{"x": 0.0, "men": []}]) as Array)[0]
		var p: Player = stage.player as Player
		p.set_physics_process(false)
		p.invuln = 9999.0
		for e: Enemy in get_tree().get_nodes_in_group("enemy"):
			e.remove_from_group("enemy")
			e.queue_free()
		await _ticks(30)
		var came := func() -> Array:
			return get_tree().get_nodes_in_group("enemy").filter(func(e: Node) -> bool: return e.has_meta("rush") and not (e as Enemy).dead)
		_check("선을 지나기 전에는 오지 않는다", (came.call() as Array).is_empty())
		var crowd: Array = []
		for i in 6:                                   # 화면을 먼저 채워 둔다
			crowd.append(stage.waves._spawn_enemy(int(StageWaves.KIND_IDS["patrol"]), Vector2(float(row["x"]) - 260.0 + 40.0 * i, stage.GROUND_Y), -1, -1))
		p.global_position = Vector2(float(row["x"]) + 6.0, stage.GROUND_Y)
		await _ticks(90)
		_check("화면에 적이 많으면 기다린다", (came.call() as Array).is_empty())
		for e: Enemy in crowd:
			e.queue_free()
		await _ticks(200)
		var men: Array = came.call()
		_check("자리가 나면 %s" % ("둘만 온다" if easy else "표에 적힌 수만큼 온다"), men.size() == (Difficulty.STORY_MEN if easy else (row["men"] as Array).size()), str(men.size()))
		_check("모두 땅에 내려선다", men.all(func(e: Enemy) -> bool: return e.is_on_floor()))
		# 몇 발에 쓰러지는지가 그림에서 보여야 한다. 한 발은 복면, 세 발은 붉은 투구, 다섯 발은 경비 로봇, 아홉 발은 대형 로봇이다
		_check("한 발에 쓰러지는 사람은 복면을 쓴 그림이다", men.all(func(e: Enemy) -> bool: return _sheet_of(e) == ("robo" if e.robot else ("swarm" if e.swarm else "guard"))),
			str(men.map(_sheet_of)))
		for key: String in MapsRush.ROWS:
			var need: Array = RoomPages.needs(key.get_slice(":", 0), int(key.get_slice(":", 1)))
			if not need.is_empty() and not need.has("actors/swarm"):
				_check("떼가 오는 방은 그 그림을 미리 받는다", false, key)
		var gems: int = get_tree().get_nodes_in_group("xp_orb").size()
		for e: Enemy in men:
			if e.swarm:
				e.take_damage(1, 1)
		await _ticks(4)
		_check("한 발이면 쓰러진다", men.all(func(e: Variant) -> bool: return not is_instance_valid(e) or (e as Enemy).dead or not (e as Enemy).swarm))
		_check("경험치는 하나만 남긴다", get_tree().get_nodes_in_group("xp_orb").size() - gems <= 1, str(get_tree().get_nodes_in_group("xp_orb").size() - gems))
		GameState.level = Difficulty.FIELD
		await _shut(stage)
	_rushed = false

# 떼의 앞장. 막 2의 방에는 경비 로봇이, 막 4의 방에는 대형 로봇이 무리에 하나 섞여 내려온다. "견습 요원"에는 기관총을 든 로봇만 온다.
func _crowd_lead_case() -> void:
	_rushed = true
	for one: Array in [["route_testing_grounds", 4, "ace", 5], ["route_freight_lift", 9, "elite", 9]]:
		var key: String = one[2]
		for easy: bool in [false, true]:
			var stage: Stage = await _boot(str(one[0]), int(one[1]), func() -> void: GameState.level = Difficulty.STORY if easy else Difficulty.FIELD) as Stage
			var rows: Array = (stage._map_data.get("rush", []) as Array).filter(func(r: Dictionary) -> bool:
				return (r["men"] as Array).any(func(m: Variant) -> bool: return m is Dictionary and (m as Dictionary).get(key) == true))
			_check("앞장이 선 무리가 적혀 있다", not rows.is_empty(), str(one[0]))
			if rows.is_empty():
				await _shut(stage)
				continue
			var row: Dictionary = rows[0]
			var p: Player = stage.player as Player
			p.set_physics_process(false)
			p.invuln = 9999.0
			for e: Enemy in get_tree().get_nodes_in_group("enemy"):
				e.remove_from_group("enemy")
				e.queue_free()
			p.global_position = Vector2(float(row["x"]) + 6.0, stage.GROUND_Y)
			await _ticks(260)
			var men: Array = get_tree().get_nodes_in_group("enemy").filter(func(e: Node) -> bool: return e.has_meta("rush") and not (e as Enemy).dead)
			var leads: Array = men.filter(func(e: Enemy) -> bool: return e.get(key) == true)
			var armed := func(m: Variant) -> bool: return m is Dictionary and (m as Dictionary).has("arms")
			var come: int = 1 if not easy or (row["men"] as Array).any(armed) else 0
			_check("%s 앞장이 %s" % [key, "하나 온다" if come == 1 else "오지 않는다"], leads.size() == come, "%d/%d" % [leads.size(), men.size()])
			_check("앞장은 한 발에 쓰러지지 않는다", leads.all(func(e: Enemy) -> bool: return not e.swarm and e.hp == (2 if easy else int(one[3]))), str(leads.map(func(e: Enemy) -> int: return e.hp)))
			# 앞의 선을 건너뛰어 왔으므로 앞줄의 떼도 함께 내려온다. 떼마다 앞장은 하나까지다
			var led: int = (stage._map_data.get("rush", []) as Array).filter(func(r: Dictionary) -> bool:
				return float(r.get("x", INF)) <= float(row["x"]) and (r["men"] as Array).any(func(m: Variant) -> bool: return m is Dictionary and (armed.call(m) or not easy and ((m as Dictionary).has("ace") or (m as Dictionary).has("elite"))))).size()
			var heavy: Array = men.filter(func(e: Enemy) -> bool: return not e.swarm and e.behavior.id == "patrol")
			_check("나머지는 한 발에 쓰러지는 떼다", not men.is_empty() and heavy.size() <= led, "%d/%d" % [heavy.size(), led])
			GameState.level = Difficulty.FIELD
			await _shut(stage)
	_rushed = false

# 레버로 여는 문 너머에 서 있는 무리(통신 중계소의 마지막 방). 문이 닫혀 있는 동안에는 가만히 서 있고, 열리면 앞장부터 걸어 나온다.
# 줄을 타고 내려오게 했을 때는 내려서기도 전에 요원이 출구로 나가 버렸다(2026-12-31). 싸우지 않고 달리기만 하는 요원도 나가기 전에 공격을 받는지 네 난이도에서 본다.
func _door_rush_case() -> void:
	_rushed = true
	for level: int in Difficulty.NAMES.size():
		var stage: Stage = await _boot("route_relay_station", 9, func() -> void: GameState.level = level, 2) as Stage
		var name: String = Difficulty.NAMES[level]
		var row: Dictionary = (stage._map_data.get("rush", []) as Array).filter(func(r: Dictionary) -> bool: return r.has("door"))[0]
		var gate_x: float = float(row["x"])
		var p: Player = stage.player as Player
		p.set_physics_process(false)
		p.invuln = 9999.0
		var men: Array = stage.rush.behind_door.duplicate()
		_check("%s: 문 너머에 난이도만큼 서 있다" % name, men.size() == Difficulty.crew(row["men"]).size(), str(men.size()))
		_check("%s: 로봇은 %s" % [name, "없다" if level == Difficulty.STORY else "맨 앞에 선다"],
			men.all(func(e: Enemy) -> bool: return not e.elite) if level == Difficulty.STORY else ((men[0] as Enemy).elite and men.all(func(e: Enemy) -> bool: return e.global_position.x >= (men[0] as Enemy).global_position.x)))
		p.global_position = (stage._map_data["mid_gate"] as Dictionary)["lever"]
		var stood: Array = men.map(func(e: Enemy) -> float: return e.global_position.x)
		await _ticks(90)
		_check("%s: 문이 닫혀 있는 동안 요원을 모른 채 서 있다" % name, range(men.size()).all(func(i: int) -> bool:
			return not (men[i] as Enemy).senses.engaged() and absf((men[i] as Enemy).global_position.x - float(stood[i])) < 4.0))
		stage.mid_gate._open_mid_gate()
		var hit_at: float = INF            # 요원이 처음 공격을 받는 x
		var foes: Dictionary = {}
		p.global_position.y = stage.GROUND_Y
		while p.global_position.x < stage._goal_pos.x:
			p.global_position.x += 4.0          # 멈추지 않고 달린다. 1초에 240px 이다
			await get_tree().physics_frame
			for e: Enemy in get_tree().get_nodes_in_group("enemy"):
				var how: PatrolBehavior = e.behavior as PatrolBehavior
				if how != null and how.state in [PatrolBehavior.State.FIRING, PatrolBehavior.State.STRIKING, PatrolBehavior.State.CHARGING]:
					foes[e.get_instance_id()] = true
					hit_at = minf(hit_at, p.global_position.x)
		_check("%s: 달려서 나가도 출구에 닿기 전에 둘 이상과 싸운다" % name, foes.size() >= 2 and hit_at < stage._goal_pos.x - 200.0, "%d명, 처음 x%d" % [foes.size(), int(minf(hit_at, 9999.0))])
		await _shut(stage)
		stage = await _boot("route_relay_station", 9, func() -> void: GameState.level = level, 2) as Stage
		p = stage.player as Player
		p.set_physics_process(false)
		p.invuln = 9999.0
		p.global_position = (stage._map_data["mid_gate"] as Dictionary)["lever"]
		men = stage.rush.behind_door.duplicate()
		await _ticks(20)
		stage.mid_gate._open_mid_gate()
		p.global_position.y = stage.GROUND_Y      # 차단기를 내린 요원은 발판에서 바닥으로 내려선다
		await _ticks(110)
		_check("%s: 문이 열리면 앞장이 문 밖으로 나온다" % name, (men[0] as Enemy).global_position.x < gate_x - 24.0, str(int((men[0] as Enemy).global_position.x)))
		_check("%s: 모두 요원을 알고 있다" % name, men.all(func(e: Variant) -> bool: return not is_instance_valid(e) or (e as Enemy).dead or (e as Enemy).senses.engaged()))
		GameState.level = Difficulty.FIELD
		await _shut(stage)
	_rushed = false

# 경비를 모두 잡아야 열리는 문은 문 앞에 마지막으로 내려오는 떼까지 센다. 처음에 선 경비만 잡아도 열리면 떼는 지나쳐도 되는 적이 되어 방의 마무리가 싱겁다.
func _last_crowd_case() -> void:
	_rushed = true
	for easy: bool in [false, true]:
		var stage: Stage = await _boot("route_back_alley", 0, func() -> void: GameState.level = Difficulty.STORY if easy else Difficulty.FIELD) as Stage
		var rows: Array = (stage._map_data.get("rush", []) as Array).filter(func(r: Dictionary) -> bool: return bool(r.get("gate", false)))
		_check("문 앞에 마지막 떼가 하나 적혀 있다", rows.size() == 1)
		if rows.is_empty():
			await _shut(stage)
			continue
		var row: Dictionary = rows[0]
		var p: Player = stage.player as Player
		p.set_physics_process(false)
		p.invuln = 9999.0
		await _ticks(10)
		for e: Enemy in get_tree().get_nodes_in_group("enemy"):
			e.take_damage(99, 1)
		await _ticks(30)
		_check("처음에 선 경비만 잡아서는 열리지 않는다", not stage.mid_gate.opened())
		p.global_position = Vector2(float(row["x"]) + 6.0, stage.GROUND_Y)
		await _ticks(260)
		var men: Array = get_tree().get_nodes_in_group("enemy").filter(func(e: Node) -> bool: return e.has_meta("rush") and not (e as Enemy).dead and (e as Enemy).global_position.x > float(row["x"]))
		var want: int = Difficulty.STORY_MEN if easy else (row["men"] as Array).size()
		_check("문 앞의 떼가 온다", men.size() == want, str(men.size()))
		for i in range(1, men.size()):
			(men[i] as Enemy).take_damage(99, 1)
		await _ticks(6)
		_check("한 사람이 남아 있으면 닫혀 있다", not stage.mid_gate.opened())
		if not men.is_empty():
			(men[0] as Enemy).take_damage(99, 1)
		await _ticks(6)
		_check("마지막 사람까지 쓰러지면 열린다", stage.mid_gate.opened())
		GameState.level = Difficulty.FIELD
		await _shut(stage)
	_rushed = false

# 이어받은 포탑은 싸움을 거들 뿐 대신하지 않는다. 처음 잠깐만 잇달아 쏘고 그다음부터는 드문드문 쏘며, 요원을 겨누는 적을 먼저 노린다.


# 재머가 신호를 막는 자리의 배전함은 손을 대도 VEIL 이 못 들어간다. 재머를 부수면 그때 들어간다.
func _jam_box_case() -> void:
	var stage: Stage = await _boot("route_testing_grounds", 8) as Stage
	var room: CutRoom = stage.hall as CutRoom
	var p: Player = stage.player as Player
	var jams: Array = []
	for n in get_tree().get_nodes_in_group("enemy"):
		if n.is_in_group("jammer"):
			jams.append(n)
		else:
			n.queue_free()
	await _ticks(4)
	var shut: Array = room.boxes.filter(func(o: CutBox) -> bool: return room.jammed(o.home))
	_check("재머마다 신호가 막힌 배전함이 하나씩 있다", not shut.is_empty() and jams.size() == shut.size(), "%d %d" % [jams.size(), shut.size()])
	for b: CutBox in shut:
		var jam: Enemy = null            # 이 배전함을 막는 것. 가장 가까이 있다
		for n: Variant in jams:
			if is_instance_valid(n) and not (n as Enemy).dead and (jam == null or absf((n as Enemy).global_position.x - b.home.x) < absf(jam.global_position.x - b.home.x)):
				jam = n
		if jam == null:
			break
		var mine: Array = room.devices.filter(func(d: Node2D) -> bool: return is_same(d.get("box"), b))
		p.global_position = Vector2(b.home.x, 599.0)
		await _ticks(90)
		_check("재머가 서 있으면 손을 대도 VEIL 이 못 들어간다", b.done and mine.all(func(d: Node2D) -> bool: return d.get("ours") != true), "%.0f" % b.home.x)
		jam.take_damage(99, 1)
		await _ticks(120)
		_check("재머를 부수면 기다리던 VEIL 이 들어간다", mine.all(func(d: Node2D) -> bool: return d.get("ours") == true), "%.0f" % b.home.x)
	await _shut(stage)

# 드라이브를 두고 나가는 복도. 경비들은 총을 내리고 보내 주지만, 요원이 먼저 쏘면 모두 싸운다.
func _truce_case() -> void:      # 아래 _way_out_case 와 함께 드라이브를 고른 뒤의 길을 본다
	var stage: Stage = await _boot("route_escape_leave", 14) as Stage
	var p: Player = stage.player as Player
	var men: Array = get_tree().get_nodes_in_group("enemy")
	_check("경비 다섯이 총을 내리고 있다", men.size() == 5 and men.all(func(e: Node) -> bool: return (e as Enemy).truce), str(men.size()))
	var hp: int = GameState.player_hp
	var shots: int = 0
	p.global_position = Vector2(780.0, 631.0)
	Input.action_press("move_right")
	for i in 420:
		await _ticks(1)
		shots += 1 if not get_tree().get_nodes_in_group("enemy_bullet").is_empty() else 0
	Input.action_release("move_right")
	_check("곁을 지나가도 아무도 쏘지 않는다", GameState.player_hp == hp and shots == 0 and p.global_position.x > 2000.0, "%.0f" % p.global_position.x)
	if men.is_empty():
		await _shut(stage)
		return
	(men[0] as Enemy).take_damage(1, 1)
	await _ticks(2)
	_check("요원이 먼저 쏘면 모두 싸운다", men.all(func(e: Variant) -> bool: return not is_instance_valid(e) or not (e as Enemy).truce))
	await _shut(stage)

# 드라이브를 두고 나온 판의 마지막 골목(CutParting). 걸어 나갈수록 화면의 표시가 하나씩 꺼지고 되돌아가면 켜진다.
# 마지막 말이 떠 있는 채로 연결이 끊기고, 그 뒤로는 엔딩이 끝날 때까지 VEIL 이 요원에게 말하지 않는다.
func _parting_case() -> void:
	for kept: bool in [true, false]:
		var stage: Stage = await _alley(kept, not kept)
		var p: Player = stage.player as Player
		var room: CutParting = stage.hall as CutParting
		var hud: StageHud = stage.hud
		var signs: Callable = func() -> Array:      # 방의 이름, 스킬, 체력, 장치의 눈금, 얼굴이 켜져 있는가
			return [hud.map_label.get_parent(), (hud.slots["dash"] as Control).get_parent(), hud.hp_hearts.get_parent(), hud.trust_mark, hud.face].map(func(c: CanvasItem) -> bool: return c.modulate.a > 0.5)
		_check("처음에는 표시가 모두 켜져 있다", signs.call() == [true, true, true, true, true], str(signs.call()))
		var shown: Array = []      # 떴던 말
		var heard: float = 0.0
		for i in 2400:
			if room.part == CutParting.CUT:
				break
			await _walk_on(p)
			_hear(stage, shown)
			heard += 1.0 / 60.0 if not shown.is_empty() and shown.back() == "들리세요, 요원?" else 0.0
		# 이 방으로 들어왔던 사람에게만 "처음에 이 길로 들어오셨죠"라고 한다
		var said: Array = [CutParting.MET if kept else CutParting.ELSEWHERE, CutParting.STAY if kept else CutParting.BLANK, CutParting.CALLING]
		if not kept:               # 숨은 기록실을 본 판으로 걷게 했다
			said.insert(1, CutParting.RECORD)
		_check("골목에서 하는 말의 차례", shown == said.map(func(w: Array) -> String: return Loc.bare(str(w[0])).replace("\n", " ")), str(shown))
		_check("마지막 말은 읽을 만큼 떠 있다가 끊긴다", heard >= CutParting.HEARD and heard < float(CutParting.CALLING[1]), "%.1f초, x %.0f" % [heard, p.global_position.x])
		await _ticks(20)
		_check("음악이 사라진 골목에서는 발소리가 커진다", p.tread > 4.5, "%.1f dB" % p.tread)
		_check("끊기면 표시가 하나도 남지 않고 말도 걷힌다", not signs.call().has(true) and stage.subtitles._talk.newest() == null, str(signs.call()))
		if kept:                   # 되돌아오면 다시 연결된다. 멀어진 만큼만 보고 정하므로 표시도 자리마다 정해져 있다
			Input.action_release("move_left")
			shown.clear()
			p.global_position.x = 1700.0
			await _ticks(60)
			_hear(stage, shown)
			_check("되돌아오면 다시 연결된다", room.part == CutParting.LINKED and shown == [Loc.bare(str(CutParting.RETURNED[0])).replace("\n", " ")], str(shown))
			for at: Array in [[3300.0, [false, true, true, true, true]], [2600.0, [false, false, true, true, true]], [1900.0, [false, false, false, true, true]], [1300.0, [false, false, false, false, true]], [4900.0, [true, true, true, true, true]]]:
				p.global_position.x = float(at[0])
				await _ticks(4)
				_check("%.0f 에서 켜져 있는 표시" % float(at[0]), signs.call() == at[1], str(signs.call()))
			p.global_position.x = 1200.0
			for i in 600:
				if room.part == CutParting.CUT:
					break
				await _walk_on(p)
				_hear(stage, shown)
			_check("다시 나가도 마지막으로 듣는 말은 같다", room.part == CutParting.CUT and shown.back() == "들리세요, 요원?", str(shown))
			await _ticks(20)
		shown.clear()
		for i in 400:
			if stage.goal_reached:
				break
			await _walk_on(p)
			_hear(stage, shown)
		Input.action_release("move_left")
		for i in 120:
			await _ticks(1)
			_hear(stage, shown)
		_check("끊긴 뒤에는 골목을 다 나갈 때까지 아무 말도 하지 않는다", shown.is_empty() and stage.goal_reached, str(shown))
		_check("검은 화면에도 말이 없다", EndingResolver.get_epilogue_lines("leave_hi" if kept else EndingResolver.ENDING_TRUTH).is_empty())
		await _shut(stage)
	# 말을 다 듣기 전에 뛰어나간 사람도 마지막 말과 끊기는 순간은 본다.
	var late: Stage = await _alley(true, false)
	(late.player as Player).global_position.x = 160.0
	for i in 60:
		await _walk_on(late.player as Player)
	Input.action_release("move_left")
	_check("뛰어나가도 연결되어 있는 동안에는 화면이 닫히지 않는다", late.goal_reached and (late.hall as CutParting).part == CutParting.LINKED)
	var over: Array = [false]
	_watch_last(late, over)
	for i in 900:
		if over[0]:
			break
		await _ticks(1)
	_check("마지막 말을 하고 끊긴 다음에 닫힌다", (late.hall as CutParting).part == CutParting.CUT and over[0])
	await _shut(late)
	GameState.truth_seen = true
	GameState.disposal_choice = GameState.DISPOSAL_LEAVE
	_check("숨은 기록실을 본 판에서도 끊긴 다음에는 말하지 않는다", EndingResolver.get_ending_lines(EndingResolver.ENDING_TRUTH).all(func(l: Dictionary) -> bool: return l["speaker"] == "SUB"))
	GameState.disposal_choice = GameState.DISPOSAL_DESTROY
	_check("다른 선택에서는 그대로 말한다", EndingResolver.get_ending_lines(EndingResolver.ENDING_TRUTH).any(func(l: Dictionary) -> bool: return l["speaker"] == "VEIL"))
	GameState.start_main_game()

func _alley(kept: bool, truth: bool) -> Stage:
	return await _boot("route_escape_leave", 14, func() -> void:
		GameState.disposal_choice = GameState.DISPOSAL_LEAVE
		GameState.truth_seen = truth
		GameState.route_history = ["route_back_alley" if kept else "route_rooftops"]      # 처음에 들어온 길
		GameState.held = {"train": 1 if kept else 2, "steam": 1 if kept else 2}, 2) as Stage

# 왼쪽으로 한 틱 걷는다. 걸리면 뛰어넘는다.
func _walk_on(p: Player) -> void:
	Input.action_press("move_left")
	if p.is_on_floor() and p.is_on_wall():
		Input.action_press("jump")
	elif p.velocity.y > 0.0:
		Input.action_release("jump")
	await _ticks(1)

func _hear(stage: Stage, shown: Array) -> void:
	var top: TalkLine = stage.subtitles._talk.newest() if is_instance_valid(stage.subtitles._talk) else null
	if top == null or top.gone:
		return
	var line: String = top._raw.replace("\n", " ")
	if shown.is_empty() or shown.back() != line:
		shown.append(line)

func _watch_last(stage: Stage, over: Array) -> void:
	over[0] = await stage.hall.last_words()

func _gun_cover_case() -> void:
	var stage: Stage = await _boot("route_back_alley", 0) as Stage
	var room: CutRoom = stage.hall as CutRoom
	var gun: CutGun = room.devices[0] as CutGun
	(stage.player as Player).set_physics_process(false)
	(stage.player as Player).invuln = 9999.0
	for e: Enemy in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	stage.player.global_position = Vector2(gun.box.home.x - 40.0, stage.GROUND_Y)
	await _ticks(20)
	gun.box.touch()
	await _ticks(180)
	_check("배전함에 손을 대면 포탑이 VEIL 의 것이 된다", gun.ours)
	# 포탑에게 보이는 바닥은 배전함의 오른쪽 240px 과 왼쪽 360px 너머다. 그 사이는 짐 더미에 가린다. 경비는 이제 요원을 지나쳐 달리지 않으므로 보이는 쪽에 세운다
	var men: Array = []
	for dx: float in [160.0, 220.0]:
		var e: Enemy = stage.waves._spawn_enemy(int(StageWaves.KIND_IDS["patrol"]), Vector2(gun.global_position.x + dx, stage.GROUND_Y), -1, -1) as Enemy
		e.hp = 90
		men.append(e)
	var seen: Dictionary = {}
	var aimed: Array = [0, 0, 0]              # 겨누는 적을 고른 횟수, 겨누는 적이 없어 가까운 적을 고른 횟수, 겨누는 적이 있는데 다른 적을 고른 횟수
	var was: int = gun.st
	for i in 900:
		await _ticks(1)
		for n in stage.find_children("*", "Node2D", true, false):
			if n is CutShot and (n as CutShot).ours:
				seen[n.get_instance_id()] = true
		if gun.st == CutGun.S.AIM and was != CutGun.S.AIM and gun._foe != null:      # 막 겨누기 시작한 순간
			var other: bool = men.any(func(e: Enemy) -> bool: return e != gun._foe and e.behavior.is_telegraphing() and gun._sees(e))
			aimed[0 if gun._foe.behavior.is_telegraphing() else 2 if other else 1] += 1
		was = gun.st
	_check("십오 초 동안 한 발씩 여덟 발에서 열네 발쯤 거든다", seen.size() >= 8 and seen.size() <= 14, "%d발" % seen.size())
	_check("요원을 겨누는 적이 있으면 그쪽을 노린다", int(aimed[0]) > 0 and int(aimed[2]) == 0, str(aimed))
	# 화면의 적이 모두 한 발이면 쓰러질 만큼 다친 때. 전에는 요원에게 남겨 두느라 포탑이 고장 난 것처럼 멈췄다(2026-12-29).
	for e: Enemy in men:
		e.hp = 1
	var quiet: int = 0                        # 적이 보이는데 쏘지 않고 있는 시간. 줄을 타고 내려온 다른 경비도 센다
	var longest: int = 0
	for i in 480:
		await _ticks(1)
		if men.all(func(n: Variant) -> bool: return not is_instance_valid(n) or (n as Enemy).spent()):
			break
		quiet = 0 if gun.st == CutGun.S.FIRE or not room.foes().any(func(n: Enemy) -> bool: return gun._sees(n)) else quiet + 1
		longest = maxi(longest, quiet)
	_check("한 발이면 쓰러질 적도 남겨 두지 않고 쏜다", men.all(func(n: Variant) -> bool: return not is_instance_valid(n) or (n as Enemy).spent() or not gun._sees(n)))
	_check("보이는 적이 있으면 이 초 반 넘게 쉬지 않는다", longest < 150, "%.1f초" % (float(longest) / 60.0))
	await _shut(stage)

func _box_broke_case() -> void:
	for one: Array in [["route_back_alley", 0], ["route_perimeter", 2], ["route_cooling", 3], ["route_condenser", 4], ["route_testing_grounds", 4], ["route_blackout", 3], ["route_server_hall", 6], ["route_parking_lot", 1], ["route_scanner_sweep", 10]]:
		var stage: Stage = await _boot(str(one[0]), int(one[1])) as Stage
		var room: CutRoom = stage.hall as CutRoom
		if room == null or room.boxes.is_empty():
			_check("%s 에 배전함이 있다" % one[0], false)
			await _shut(stage)
			continue
		var b: CutBox = room.boxes[0]
		var mine: Array = room.devices.filter(func(d: Node2D) -> bool: return is_same(d.get("box"), b))
		for i in CutBox.NEED:
			b.take_damage(1, 1)
			b.take_damage(1, 1)              # 여러 갈래로 쏜 총알이 함께 맞았다. 한 번으로 센다
			_check("한 번에 맞은 총알은 한 발로 센다", b.left == CutBox.NEED - 1 - i)
			await _ticks(8)
		await _ticks(90)
		_check("%s: 세 번 맞으면 함이 부서지고 장치는 아무의 것도 아니다" % one[0], b.done and b.smashed and not b.taken and mine.all(func(d: Node2D) -> bool: return d.get("ours") != true), str(mine.map(func(d: Node2D) -> Variant: return d.get("ours"))))
		await _shut(stage)
	var stage: Stage = await _boot("route_cooling", 3) as Stage
	var room: CutRoom = stage.hall as CutRoom
	var p: Player = stage.player as Player
	var b: CutBox = room.boxes[0]
	p.global_position = Vector2(b.home.x - 140.0, 599.0)
	await _ticks(6)
	_check("떨어져 있으면 열리지 않는다", not b.done)
	b.take_damage(1, 1)
	await _ticks(8)
	b.take_damage(1, 1)
	await _ticks(int(b.mend * 60.0) + 12)
	_check("그만 쏘면 뚜껑이 도로 닫힌다", b.left == CutBox.NEED)
	Input.action_press("move_right")
	var t: int = 0
	while t < 60 and not b.done:
		t += 1
		await _ticks(1)
	_check("지나가며 닿기만 해도 열린다", b.done and b.taken and not b.smashed)
	var from: float = p.global_position.x
	await _ticks(20)
	_check("그동안 요원은 멈추지 않는다", p.global_position.x > from + 40.0, "%.0f" % (p.global_position.x - from))
	Input.action_release("move_right")
	await _ticks(60)
	_check("곧 VEIL 의 것이 된다", room.devices[0].get("ours") == true)
	await _shut(stage)

func _crack(g: SentinelSteam, shots: int = CutBox.NEED) -> void:
	if g.box.hands:
		g.box.touch()
		return
	for i in shots:
		g.box._since = 9.0           # 따로따로 쏜 것으로 친다
		g.box.take_damage(1, -1)

# 보스를 at 에 붙들어 둔 채 secs 를 보낸다. 다른 공격은 하지 않는다.
func _pin(b: BossSentinel, at: Vector2, secs: float) -> void:
	for i in int(secs * 60.0):
		b.bomb_cd = 9.0
		b._sweep_cd = 9.0
		b._lunge_cd = 9.0
		if at.is_finite() and b.down == 0:
			b.global_position = at
			b._last_at = at
		await get_tree().physics_frame

# until 이 참이 될 때까지 기다린다. 걸린 시간을 돌려주고, secs 안에 되지 않으면 -1 이다.
func _till(until: Callable, secs: float) -> float:
	for i in int(secs * 60.0):
		if until.call():
			return float(i) / 60.0
		await get_tree().physics_frame
	return -1.0

func _sentinel_steam_case() -> void:
	var lab: Node = await _sentinel()
	var b: BossSentinel = _sd(lab).boss
	var p := get_tree().get_first_node_in_group("player") as Player
	var g: SentinelSteam = _steams(lab)[0]
	var far: SentinelSteam = _steams(lab)[1]
	_check("방의 양끝에 증기가 하나씩 서 있고 옛 VEIL 이 쥐고 있다", _steams(lab).size() == 2 and not g.ours and not far.ours and g.x == 480.0 and far.x == 1720.0)
	p.global_position = Vector2(1100.0, 1219.0)
	await _pin(b, Vector2(g.x, 700.0), 4.0)
	_check("옛 VEIL 이 쥔 증기는 보스를 떨어뜨리지 않는다", b.down == 0 and b.hp == b.max_hp)
	await _pin(b, Vector2(1100.0, 700.0), 0.2)
	_crack(g)
	_check("이어받으면 보스를 기다린다", await _till(func() -> bool: return g.ready_now(), 4.0) >= 0.0 and b.down == 0)
	_check("보스가 없으면 뿜지 않는다", not g.vent().is_bursting())
	# 따라오다가 구멍 위를 지난다
	p.global_position = Vector2(370.0, 1219.0)
	b.global_position = Vector2(760.0, 700.0)
	var hp: int = b.hp
	var took: float = await _till(func() -> bool: return b.down == 2, 8.0)
	_check("따라온 보스가 구멍 위에서 떨어진다", took >= 0.0 and absf(b.global_position.x - g.x) < 40.0, "%.1f초, x %.0f" % [took, b.global_position.x])
	var lost: float = float(hp - b.hp) / float(b.max_hp)
	_check("떨어지면 체력의 4분의 1이 빠진다", absf(lost - BossSentinel.FALL_BITE) < 0.03, "%.2f" % lost)
	hp = b.hp
	b.take_damage(2)
	_check("누운 동안 총알도 그대로 맞는다", b.hp == hp - 2)
	_check("깔린 구멍은 망가지고 반대쪽은 그대로다", g.crushed and g.vent().dark and far.alive() and GameState.boss_holes == [480])
	_check("일어난다", await _till(func() -> bool: return b.down == 0, 6.0) >= 0.0)
	_check("한 번 떨어지면 페이즈 2가 된다", await _till(func() -> bool: return b.phase == 2, 2.0) >= 0.0)
	# 돌진하며 지나가도 떨어진다. 이어받을 때까지는 보스를 가운데에 붙들어 둔다. 제 차례의 돌진이 먼저 구멍을 지나가면 이 검사가 헛돈다
	b._cancel_sweep()
	b.phase_freeze_t = 0.0
	_crack(far)
	await _pin(b, Vector2(1240.0, 800.0), 2.5)
	_check("반대쪽 구멍도 이어받는다", far.ready_now() and b.down == 0)
	p.global_position = Vector2(1960.0, 1083.0)
	b.global_position = Vector2(1240.0, 800.0)
	b._last_at = b.global_position
	b._begin_sweep()
	var dashed: Array = [false]
	b.scalded.connect(func() -> void: dashed[0] = b.phase == 2)
	took = await _till(func() -> bool: return b.down == 2, 6.0)
	_check("돌진하며 지나가도 떨어진다", took >= 0.0 and dashed[0] and absf(b.global_position.x - far.x) < 60.0 and b._sweep_state == 0, "%.1f초, x %.0f" % [took, b.global_position.x])
	_check("구멍 둘이 모두 망가졌다", far.crushed and GameState.boss_holes == [480, 1720])
	_check("두 번 떨어지면 페이즈 3이 된다", await _till(func() -> bool: return b.phase == 3, 8.0) >= 0.0)
	_check("체력은 조금만 남는다", b.hp > b.last_hp() and float(b.hp) / float(b.max_hp) <= 0.5, "%d/%d" % [b.hp, b.max_hp])
	await _leave(lab)

# 몸에 닿는 것만으로는 다치지 않고 옆으로 밀려난다. 다치는 것은 붉은 선을 보이고 달려올 때와 내리꽂을 때뿐이다(2026-12-31).
func _sentinel_bump_case() -> void:
	var lab: Node = await _sentinel()
	var b: BossSentinel = _sd(lab).boss
	var p := get_tree().get_first_node_in_group("player") as Player
	p.clear_protect = false
	GameState.debug_invincible = false
	for one: Array in [["떠 있는 보스", 0, ""], ["돌진을 준비하는 보스", 1, ""], ["돌아서는 보스", 3, ""], ["박혀 있는 보스", 7, ""],
			["돌진하는 보스", 2, "보스의 돌진"], ["되돌아 돌진하는 보스", 4, "보스의 돌진"], ["내리꽂는 보스", 6, "보스의 내리찍기"]]:
		GameState.player_hp = 3
		GameState.hurt_by = ""
		p.invuln = 0.0
		p.barrier_ready = false
		p.velocity = Vector2.ZERO
		p._knockback_t = 0.0
		p.global_position = Vector2(1100.0, 1219.0)
		b.global_position = Vector2(1080.0, 1190.0)
		b._sweep_state = int(one[1])
		b.touch_cd = 0.0
		b._nudge_cd = 0.0
		b._check_touch_player()
		var said: String = "하트 %d, 원인 %s, 밀리는 시간 %.2f" % [GameState.player_hp, GameState.hurt_by, p._knockback_t]
		if str(one[2]) == "":
			_check("%s에 닿으면 다치지 않고 밀려난다" % one[0], GameState.player_hp == 3 and p._knockback_t > 0.0 and p._knockback_v.x > 0.0, said)
		else:
			_check("%s에 닿으면 다친다" % one[0], GameState.player_hp == 2 and GameState.hurt_by == str(one[2]), said)
	b._sweep_state = 0
	GameState.player_hp = 3
	p.invuln = 0.0
	p.global_position = Vector2(1100.0, 1219.0)
	var most: float = 0.0
	for i in 90:
		b.bomb_cd = 9.0
		b._sweep_cd = 9.0
		b.velocity = Vector2.ZERO
		b.global_position = Vector2(1080.0, 1190.0)
		await get_tree().physics_frame
		most = maxf(most, p.global_position.x - 1100.0)
	_check("가만히 떠 있는 보스에 1.5초 동안 붙어 있어도 밀려나기만 한다", GameState.player_hp == 3 and most > 30.0, "하트 %d, 밀려난 거리 %.0f" % [GameState.player_hp, most])
	# 방 끝에 몰려도 보스의 밑으로 빠져나갈 수 있어야 한다. 닿을 때마다 밀면 갇힌 채로 폭탄만 맞는다
	p.global_position = Vector2(1100.0, 1219.0)
	p._knockback_t = 0.0
	b._nudge_cd = 0.0
	b.global_position = Vector2(1080.0, 1190.0)
	b._check_touch_player()
	var once: bool = p._knockback_t > 0.0
	p._knockback_t = 0.0
	p.global_position = Vector2(1070.0, 1219.0)
	b._check_touch_player()
	_check("한 번 밀린 다음에는 보스의 몸을 지나갈 수 있다", once and p._knockback_t <= 0.0)
	await _leave(lab)

# 요원이 구멍 앞에서 멈춰 서도, 따라온 보스의 그려진 몸이나 망치가 기둥에 닿으면 떨어진다. 닿지 않았는데 떨어지지는 않는다.
func _sentinel_beside_case() -> void:
	for off: float in [-90.0, -60.0, -30.0, 30.0, 60.0, 90.0]:
		var lab: Node = await _sentinel()
		var b: BossSentinel = _sd(lab).boss
		var p := get_tree().get_first_node_in_group("player") as Player
		var g: SentinelSteam = _steams(lab)[0]
		_crack(g)
		b.global_position = Vector2(1500.0, 700.0)
		await _till(func() -> bool: return g.ready_now(), 4.0)
		p.global_position = Vector2(g.x + off, 1219.0)
		b.global_position = Vector2(g.x + signf(off) * 260.0, 800.0)      # 구멍을 지나오지 않는 쪽에서 온다
		b._last_at = b.global_position
		var gap: Array = [INF]
		b.scalded.connect(func() -> void: gap[0] = _steam_gap(b, g))
		var t: float = 0.0
		var close: float = INF
		while t < 6.0 and b.down == 0:
			p.velocity.x = 0.0
			b.bomb_cd = 9.0
			b._sweep_cd = 9.0
			await get_tree().physics_frame
			t += 1.0 / 60.0
			if b.down == 0:
				close = minf(close, _steam_gap(b, g))
		_check("구멍에서 %.0f 떨어진 자리에 서 있어도 떨어진다" % off, b.down > 0, "%.1f초, 가장 가까운 틈 %.0f" % [t, close])
		_check("기둥에 닿은 다음에 떨어진다", b.down == 0 or float(gap[0]) <= 4.0, "틈 %.0f" % float(gap[0]))
		await _leave(lab)

# 보스의 그려진 몸이나 망치와 기둥 사이의 틈. 겹쳤으면 0보다 작다.
func _steam_gap(b: BossSentinel, g: SentinelSteam) -> float:
	var l: float = -47.0
	var r: float = 47.0
	for c in b._arms:
		var half: Vector2 = (c.shape as RectangleShape2D).size * 0.5
		for k: Vector2 in [half, -half, Vector2(half.x, -half.y), Vector2(-half.x, half.y)]:
			var x: float = (c.transform * k).x
			l = minf(l, x)
			r = maxf(r, x)
	return maxf(b.global_position.x + l - (g.x + 32.0), g.x - 32.0 - (b.global_position.x + r))

# 증기를 한 번도 쓰지 않는다. 센 총이라도 페이즈를 건너뛰지 않고, 총알을 막는 때는 터지기 직전뿐이다.
# 배전함에 손을 대지 않고 버티면 가까운 쪽을 한 번 알려 준다. 이미 손을 대 본 요원에게는 말하지 않는다.
func _sentinel_nudge_case() -> void:
	for how in ["그냥 버틴 요원", "먼저 쏜 요원", "증기를 끊은 요원"]:
		var lab: Node = await _sentinel(0, [], 2 if how == "증기를 끊은 요원" else 1)
		var b: BossSentinel = _sd(lab).boss
		var p := get_tree().get_first_node_in_group("player") as Player
		var subs: StageSubtitles = lab.get("subtitles")
		p.global_position = Vector2(1500.0, 1219.0)
		if how == "먼저 쏜 요원":
			_crack(_steams(lab)[0])
		var heard: Array = []
		for i in int((SentinelSteam.IDLE + 2.0) * 60.0):
			b.bomb_cd = 9.0
			b._sweep_cd = 9.0
			b.global_position = Vector2(1100.0, 700.0)
			b._last_at = b.global_position
			var line: TalkLine = subs._talk.newest() if subs._talk != null else null
			var now: String = line._raw if line != null else ""
			if now.begins_with("증기 구멍 옆 배전함에") and heard.is_empty():
				heard = [float(i) / 60.0, _steams(lab).map(func(g: SentinelSteam) -> bool: return g.box.sought)]
			await get_tree().physics_frame
		if how == "그냥 버틴 요원":
			_check("배전함을 쏘지 않고 버티면 한 번 알려 준다", heard.size() == 2 and absf(float(heard[0]) - SentinelSteam.IDLE) < 1.5, str(heard))
			_check("요원에게 가까운 배전함 하나만 가리킨다", heard.size() == 2 and heard[1] == [false, true], str(heard))
		else:
			_check("%s에게는 말하지 않는다" % how, heard.is_empty(), str(heard))
		await _leave(lab)

func _sentinel_guns_case() -> void:
	for strong in [false, true]:
		var lab: Node = await _sentinel()
		var b: BossSentinel = _sd(lab).boss
		var p := get_tree().get_first_node_in_group("player") as Player
		p.global_position = Vector2(1100.0, 1219.0)
		b.killed.disconnect(Callable(_sd(lab), "_on_boss_killed"))
		if strong:
			b.toughen(2.9)             # 속사와 다섯 갈래와 사격 강화까지. 막 3에서 만날 수 있는 가장 센 총이다(GameState.offense_factor)
		var gap: float = 0.35 if strong else 0.42
		var seen: Array = [b.phase]
		var booms: Array = []
		var arms: Array = []
		var gone: Array = [false]
		b.phase_changed.connect(func(n: int) -> void: seen.append(n))
		b.self_destruct_started.connect(func() -> void: arms.append(b.hp))
		b.detonated.connect(func(_at: Vector2) -> void: booms.append(1))
		b.killed.connect(func(_at: Vector2) -> void: gone[0] = true)
		var blocked: int = 0
		var t: float = 0.0
		var acc: float = 0.0
		while t < 90.0 and not gone[0]:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			acc += 1.0 / 60.0
			if acc >= gap and not gone[0]:
				acc = 0.0
				var was: int = b.hp
				b.take_damage(2 if strong else 1)
				if b.hp == was and not b.self_destruct_active and was > b.last_hp():
					blocked += 1
		var who: String = "센 총" if strong else "맨 처음 총"
		_check("%s만으로도 끝난다" % who, gone[0], "%.1f초" % t)
		_check("%s: 페이즈를 하나씩 지난다" % who, seen == [1, 2, 3], str(seen))
		_check("%s: 터지기 전에는 총알을 막지 않는다" % who, blocked == 0, "%d발" % blocked)
		_check("%s: 자폭은 한 번이다" % who, arms.size() == 1 and booms.size() == 1)
		await _leave(lab)

# 막 2의 끝에서 증기를 끊기로 한 판. VEIL 은 손대지 않고 요원이 때를 맞춘다.
func _sentinel_burn_case() -> void:
	var lab: Node = await _sentinel(0, [], 2)
	var b: BossSentinel = _sd(lab).boss
	var p := get_tree().get_first_node_in_group("player") as Player
	var g: SentinelSteam = _steams(lab)[0]
	p.global_position = Vector2(1100.0, 1219.0)
	await _pin(b, Vector2(1100.0, 700.0), 0.2)
	_crack(g)
	await _pin(b, Vector2(1100.0, 700.0), 0.4)
	_check("쏜 순간 한 번 크게 터진다", g.vent().is_bursting() and g.box.done)
	_check("VEIL 은 이어받지 않는다", not (g.ours and g.ready_now()))
	await _pin(b, Vector2(1100.0, 700.0), 1.4)
	b.global_position = Vector2(g.x, 700.0)
	b._last_at = b.global_position
	await _pin(b, Vector2(g.x, 700.0), 0.5)
	_check("다 터진 다음에 오면 떨어지지 않는다", b.down == 0 and g.alive())
	await _pin(b, Vector2(1100.0, 700.0), SentinelSteam.REFIT + 0.6)
	_check("때를 놓치면 배전함이 다시 닫힌다", not g.box.done and g.box.left == CutBox.NEED and not g.spent)
	# 이번에는 보스가 온 다음에 쏜다
	_crack(g, CutBox.NEED - 1)
	await _pin(b, Vector2(g.x, 700.0), 0.1)
	_crack(g, 1)
	_check("때를 맞추면 떨어진다", await _till(func() -> bool: return b.down == 2, 3.0) >= 0.0)
	_check("쓴 구멍은 망가지고 배전함도 멎는다", g.crushed and g.box.done and GameState.boss_holes == [480])
	await _leave(lab)

# ⑧ 문서 서식 · 2양식을 실제 Stage 위에서 열어 행 배치 정합을 단언한다(타이핑은 기다리지 않는다).
func _doc_format_case() -> void:
	var stage: Node = await _boot("route_back_alley", 1)
	var specs: Array = [
		{"style": "paper", "fn": "_arcturus_document_lines", "sections": 3},
		{"style": "terminal", "fn": "_server_log_doc_lines", "sections": 0},
	]
	for sp_raw in specs:
		var sp: Dictionary = sp_raw
		var style: String = str(sp["style"])
		var doc := ArcturusDocumentOverlay.new()
		doc.style = style
		stage.add_child(doc)
		doc.show_doc(stage.call(str(sp["fn"])))
		await get_tree().process_frame
		var rows: Array = doc.get("rows")
		var labels: Array = doc.get("labels")
		var ld: Array = doc.get("lines_data")
		_check("%s · 행/라벨/데이터 1:1" % style, rows.size() == ld.size() and labels.size() == ld.size(),
			"rows=%d labels=%d lines=%d" % [rows.size(), labels.size(), ld.size()])
		var sum_h: float = 0.0
		var all_pos: bool = true
		var sections: int = 0
		var statics: int = 0
		var typed: int = 0
		for i in rows.size():
			var r: Control = rows[i]
			var d: Dictionary = ld[i]
			if r.size.y <= 0.0 or labels[i] == null:
				all_pos = false
			# 행은 위에서부터 빈틈 없이 쌓인다.
			if absf(r.position.y - sum_h) > 0.5:
				all_pos = false
			sum_h += r.size.y
			if str(d.get("kind", "")) == "section":
				sections += 1
			if bool(doc.call("_is_static_row", i)):
				statics += 1
			else:
				typed += 1
		_check("%s · 행 높이 > 0 · 빈틈 없이 쌓임" % style, all_pos)
		var paper: Control = doc.get("paper")
		_check("%s · 종이 높이 = 행 합(또는 화면 하한)" % style, absf(paper.size.y - maxf(sum_h, 720.0 - 64.0 * 2.0)) < 1.0,
			"paper=%.0f sum=%.0f" % [paper.size.y, sum_h])
		_check("%s · 장(section) 수 %d" % [style, int(sp["sections"])], sections == int(sp["sections"]), "got %d" % sections)
		# 글자 없는 행(blank·rule·sheet·bar·redacted 제외)은 정적, 문구 행은 타이핑 대상.
		var expect_static: int = 0
		for d2_raw in ld:
			var d2: Dictionary = d2_raw
			var k: String = str(d2.get("kind", "body"))
			if k == "blank" or k == "rule" or k == "sheet":
				expect_static += 1
		_check("%s · 정적 행 = 글자 없는 행(%d)" % [style, expect_static], statics == expect_static, "statics=%d typed=%d" % [statics, typed])
		doc.call("_start_finalize")
		doc.queue_free()
		await get_tree().process_frame
	get_tree().paused = false
	stage.queue_free()
	await get_tree().process_frame

# ⑨ 설정 디버그 탭 문서 열람 · Stage 없이 VeilDialogue 단일 소스로 두 양식이 열린다. 타이틀 메인 메뉴에는
# 문서 버튼이 없어야 한다(메뉴 버튼으로 냈다가 회수 · 2026-08-30 사용자 지정 자리 = 디버그 탭).
func _settings_docs_case() -> void:
	var title: Node = (load("res://scenes/title.tscn") as PackedScene).instantiate()
	add_child(title)
	for i in 10:
		await get_tree().process_frame
	var menu_btns: Array = []
	_collect_buttons(title.get("buttons_box"), menu_btns, "")
	var has_doc_btn: bool = false
	for b in menu_btns:
		if (b as Button).text == "문서 열람":
			has_doc_btn = true
	_check("타이틀 메인 메뉴에 '문서 열람' 버튼 없음(버튼 %d개)" % menu_btns.size(), not has_doc_btn)
	title.queue_free()
	await get_tree().process_frame
	GameState.debug_unlocked = true
	var settings: Node = (load(SceneRouter.SETTINGS) as PackedScene).instantiate()
	add_child(settings)
	for i in 10:
		await get_tree().process_frame
	var doc_btns: Array = []
	_collect_buttons(settings, doc_btns, "doc_style")
	_check("설정 디버그 탭 문서 버튼 2개", doc_btns.size() == 2, str(doc_btns.size()))
	var styles: Array = ["paper", "terminal"]
	for i in 2:
		if i >= doc_btns.size():
			break
		(doc_btns[i] as Button).pressed.emit()
		await get_tree().process_frame
		var doc: Node = settings.get_node_or_null("DebugDoc")
		var ok: bool = doc != null and str(doc.get("style")) == str(styles[i]) and (doc.get("rows") as Array).size() > 0 and get_tree().paused
		var lay: CanvasLayer = null if doc == null else (doc.get("layer") as CanvasLayer)
		ok = ok and lay != null and lay.layer == 60
		_check("문서 열람 %s · 오버레이 열림(행 %s · pause · layer %s)" % [styles[i], "-" if doc == null else str((doc.get("rows") as Array).size()), "-" if lay == null else str(lay.layer)], ok)
		if doc != null:
			doc.call("_start_finalize")   # 실제 닫기 경로 · 1.4s 홀드 + 0.9s 페이드 뒤 finished
			var tc: float = 0.0
			while tc < 4.0 and settings.get_node_or_null("DebugDoc") != null:
				await get_tree().create_timer(0.1, true).timeout
				tc += 0.1
		_check("문서 열람 %s · 닫힘 후 pause 해제 + 노드 제거(재열람 가능)" % styles[i], not get_tree().paused and settings.get_node_or_null("DebugDoc") == null)
	settings.queue_free()
	await get_tree().process_frame
	# 단일 소스 정합 · Stage 래퍼와 같은 행 수.
	_check("아카이브 단일 소스 34행", VeilDialogue.get_arcturus_archive_lines().size() == 34, str(VeilDialogue.get_arcturus_archive_lines().size()))
	_check("서버 로그 단일 소스 11행", VeilDialogue.get_server_log_lines().size() == 11, str(VeilDialogue.get_server_log_lines().size()))
	get_tree().paused = false

# ⑱ 하던 판 내려놓기. 진짜 저장 파일은 persist_blocked 가 막은 채로 두고, 시험용 파일에 실제로 쓰고 읽는다.
const SMOKE_RUN: String = "user://smoke_run.cfg"

func _side_trip_case() -> void:
	RunStore.path = SMOKE_RUN
	get_tree().current_scene = null   # 장면을 바꿀 때 이 검사 장면까지 지워지지 않게 한다
	GameState.debug_unlocked = true
	GameState.start_main_game()
	GameState.seen_enemies = ["patrol"]
	GameState.current_stage = 3       # 막의 첫 방이라, 새로 들어가면 체력이 가득 찬다
	GameState.route_history = ["route_back_alley", "route_perimeter", "route_subway"]
	GameState.player_level = 5
	GameState.replaying = true        # 크레딧에서 "다시 플레이하기"로 시작한 판. 결말 미리보기를 나올 때 꺼진다
	for id in ["dash", "fire_boost", "fire_boost"]:
		GameState.add_skill(id)
	SceneRouter.go(get_tree(), SceneRouter.ROUTE_MAP)
	var map: Node = await _arrive(SceneRouter.ROUTE_MAP)
	var saved: PackedByteArray = FileAccess.get_file_as_bytes(SMOKE_RUN)
	_check("갈림길 지도에 들어서면 저장된다", not saved.is_empty(), "%d바이트" % saved.size())
	map.call("_on_button_pressed", 0)
	var stage: Node = await _arrive(SceneRouter.STAGE)
	# 싸우다 멈춘 자리. 저장 파일과는 레벨도 체력도 스킬도 다르다.
	GameState.player_level = 7
	GameState.player_xp = 3
	GameState.player_max_hp = 5
	GameState.player_hp = 2
	GameState.kills_total = 21
	GameState.add_skill("dash")
	var labels: Array = ["연습장으로 가기", "최종 보스전 셋째 단계부터", "보스전 뒤 터널", "(extract_hi)"]
	for i in labels.size():
		GameState.current_segment = i % 2   # 방 체인의 첫 방과 둘째 방에서 번갈아 멈춘다
		var was: String = _run_text()
		var ruler: StageMetrics = GameState._metrics
		await _side_trip(stage, str(labels[i]), saved)
		_press(get_tree().current_scene, "이어하기")
		stage = await _arrive(SceneRouter.STAGE)
		var now: String = _run_text()
		_check("%s, 이어하기 뒤에 멈춘 때 그대로" % labels[i], now == was and GameState._metrics == ruler,
			"레벨 %d, 체력 %d/%d" % [GameState.player_level, GameState.player_hp, GameState.player_max_hp] + _first_diff(was, now))
	# 게임을 껐다 켜면 담아 둔 것은 사라지고 저장 파일로 이어진다.
	await _side_trip(stage, "연습장으로 가기", saved)
	RunStore._held = {}
	_press(get_tree().current_scene, "이어하기")
	map = await _arrive(SceneRouter.ROUTE_MAP)
	_check("껐다 켠 뒤의 이어하기, 갈림길 지도에서 저장된 레벨로", GameState.player_level == 5 and GameState.route_history.size() == 3,
		"레벨 %d" % GameState.player_level)
	# 내려놓은 판이 있어도 새 판을 시작하면 이어하기는 없어진다.
	map.call("_on_button_pressed", 0)
	stage = await _arrive(SceneRouter.STAGE)
	await _side_trip(stage, "연습장으로 가기", FileAccess.get_file_as_bytes(SMOKE_RUN))
	get_tree().current_scene.call("_start", false)
	await _arrive(SceneRouter.BRIEFING)
	_check("새 판을 시작하면 이어하기가 없다", not GameState.has_run() and not FileAccess.file_exists(SMOKE_RUN))
	get_tree().current_scene.queue_free()
	GameState.debug_unlocked = false
	GameState.replaying = false
	RunStore.path = RunStore.RUN_PATH
	await get_tree().process_frame

# ⑲ 결말 기록. ⑱ 과 같은 시험용 파일을 쓴다.
func _ending_record_case() -> void:
	RunStore.path = SMOKE_RUN
	get_tree().current_scene = null
	GameState.debug_unlocked = true
	GameState.start_main_game()
	GameState.endings_seen = ["leave_lo"]
	GameState.playthrough_count = 1
	GameState.observer_stinger_seen = false
	GameState.visited_arcturus = false
	GameState.save_run()
	var saved: PackedByteArray = FileAccess.get_file_as_bytes(SMOKE_RUN)
	var record: String = _record_text()
	SceneRouter.go(get_tree(), SceneRouter.TITLE)
	var page: Node = await _arrive(SceneRouter.TITLE)
	for eid in ["extract_hi", "destroy_hi", "conceal_hi", "leave_hi", "extract_lo", "destroy_lo", "conceal_lo", "leave_lo", EndingResolver.ENDING_TRUTH]:
		page.call("_on_settings_pressed")
		await get_tree().process_frame
		_press(page, "(%s)" % eid)
		page = await _arrive(SceneRouter.ENDING)
		_check("미리보기 %s, 그 결말이 나온다" % eid, str(page.get("ending_id")) == eid, str(page.get("ending_id")))
		page.call("_goto_credits")
		page = await _arrive(SceneRouter.CREDITS)
		page.call("_show_end_menu")
		_check("미리보기 %s, 첫 완주의 기록 화면을 쓰지 않는다" % eid, bool(page.get("_menu_shown")) and not bool(page.get("_stinger_active")))
		page.call("_on_replay_pressed")
		page = await _arrive("")
		_check("미리보기 %s, 다시 플레이하기는 타이틀로 간다" % eid, page.scene_file_path == SceneRouter.TITLE, page.scene_file_path.get_file())
		_check("미리보기 %s, 아무것도 남지 않는다" % eid, _record_text() == record and FileAccess.get_file_as_bytes(SMOKE_RUN) == saved,
			_first_diff(record, _record_text()))
	# 진짜로 끝까지 간 판.
	GameState.start_main_game()
	GameState.current_stage = GameState.TOTAL_STAGES
	GameState.disposal_choice = "extract"
	GameState.rec_count = 4
	GameState.followed_count = 4
	SceneRouter.go(get_tree(), SceneRouter.ENDING)
	page = await _arrive(SceneRouter.ENDING)
	_check("진짜 결말은 도감에 적힌다", GameState.endings_seen == ["leave_lo", "extract_hi"], str(GameState.endings_seen))
	_check("진짜 결말은 완주로 세고 이어하기를 지운다", GameState.playthrough_count == 2 and not GameState.has_run())
	page.call("_goto_credits")
	page = await _arrive(SceneRouter.CREDITS)
	page.call("_show_end_menu")
	_check("진짜 완주 뒤에는 기록 화면이 먼저 나온다", bool(page.get("_stinger_active")))
	page.call("_on_replay_pressed")
	page = await _arrive("")
	_check("진짜 완주 뒤의 다시 플레이하기는 새 판을 연다", page.scene_file_path == SceneRouter.BRIEFING and GameState.replaying)
	page.queue_free()
	GameState.debug_unlocked = false
	GameState.replaying = false
	RunStore.path = RunStore.RUN_PATH
	await get_tree().process_frame

# 쓰러진 화면은 아래에서 위로 쌓인다. VEIL 의 말이 가장 긴 때에도 제목이 화면 위로 넘어가지 않고, 고를 것은 셋까지이며 모두 글 기둥에 들어간다.
func _death_fit_case() -> void:
	var win: Window = get_window()
	var was: float = win.content_scale_factor
	var finger: int = OrientationGuard._touch_cached
	var tongue: String = Loc.lang
	var says: Array = []
	for pool: Array in [VeilDialogue.DEATH_FIRST, VeilDialogue.DEATH_FOLLOWED, VeilDialogue.DEATH_OWN, VeilDialogue.DEATH_SKILLED, VeilDialogue.DEATH_STRUGGLE]:
		says.append_array(pool)
	says.append_array(VeilDialogue.DEATH_TIP.values())
	GameState.death_count = 1
	GameState.hurt_by = "보스의 내리찍기"
	GameState.current_stage = 13
	for phone in [false, true]:
		OrientationGuard._touch_cached = 1 if phone else 0
		win.content_scale_factor = OrientationGuard.MENU_UI_SCALE if phone else 1.0
		var least: float = INF
		var worst: String = ""
		var over: Array = [0.0, ""]        # 글 기둥보다 넓은 줄이 넘친 폭과 그 말
		var talk: Array = [0, ""]          # 우리말로 가장 여러 줄로 접히는 대사
		var spare: PackedStringArray = []  # 제목과 대사 말고 따로 적힌 글
		for tongues: Array in Loc.ready_langs():
			var code: String = str(tongues[0])
			Loc.use(code)
			var scr: Control = (load(SceneRouter.DEATH) as PackedScene).instantiate()
			add_child(scr)
			await _frames(2)
			for line: String in says:
				scr.full_text = Loc.t(line)
				scr._layout()
				await _frames(1)
				for n in scr.find_children("*", "Label", true, false):
					if (n as Label).text == "MISSION FAILED":
						if (n as Label).global_position.y < least:
							least = (n as Label).global_position.y
							worst = "%s %s" % [code, line]
					elif n != scr._text:
						spare.append("%s %s" % [code, (n as Label).text])
				if code == "ko" and scr._text.get_line_count() > int(talk[0]):
					talk = [scr._text.get_line_count(), line]
			_check("%s: 고를 것은 셋이고 첫 줄에 초점이 있다(%s)" % ["폰" if phone else "컴퓨터", code], scr._rows.size() == 3 and (scr._rows[0] as Button).has_focus())
			for row: Button in scr._rows:
				var out: float = row.get_combined_minimum_size().x - scr._wide
				if out > float(over[0]):
					over = [out, "%s %s" % [code, row.text]]
			scr.queue_free()
			await _frames(2)
		_check("%s: 고르는 줄이 글 기둥보다 넓지 않다" % ("폰" if phone else "컴퓨터"), float(over[0]) <= 1.0, "%.0f 넘침, %s" % over)
		_check("%s: 글은 제목과 VEIL 의 말뿐이다" % ("폰" if phone else "컴퓨터"), spare.is_empty(), ", ".join(spare))
		_check("%s: 우리말 대사는 두 줄을 넘지 않는다" % ("폰" if phone else "컴퓨터"), int(talk[0]) <= 2, "%d줄, %s" % talk)
		_check("%s: 제목이 화면 위로 넘어가지 않는다" % ("폰" if phone else "컴퓨터"), least >= 4.0, "가장 높은 때 %.0f, %s" % [least, worst])
	Loc.use(tongue)
	OrientationGuard._touch_cached = finger
	win.content_scale_factor = was
	GameState.hurt_by = ""
	GameState.current_stage = 0
	await _frames(1)

# 마지막으로 맞은 것을 적어 두었다가, 쓰러진 화면에서 VEIL 이 그것을 피하는 법을 말한다. 지키던 코어를 잃었을 때는 늘 그것을 말한다.
func _death_cause_case() -> void:
	var stage: Stage = await _boot("route_back_alley", 0) as Stage
	stage.death_transition_enabled = false
	_clear_foes()
	var p: Player = stage.player as Player
	var got: Array = []
	for who: String in ["", "포탑"]:
		var b := EnemyBullet.new()
		if who != "":
			b.from = who
		stage.add_child(b)
		GameState.player_hp = 3
		GameState.core_lost = true
		p.invuln = 0.0
		b._on_body_entered(p)
		got.append(GameState.hurt_by)
	for kind: String in ["drone", "boss"]:
		var bomb := Bomb.new()
		bomb.owner_kind = kind
		bomb.global_position = p.global_position
		stage.add_child(bomb)
		GameState.player_hp = 3
		p.invuln = 0.0
		bomb._explode()
		got.append(GameState.hurt_by)
	_check("누구의 총알과 폭탄인지 적어 둔다", got == ["정찰병", "포탑", "드론", "보스의 폭탄"] and not GameState.core_lost, str(got))
	stage.queue_free()
	await _frames(3)
	GameState.death_count = 2
	GameState.unlearn("fell:가시")
	GameState.playground_active = false
	# 마지막 칸은 말이 다 나오기 전에 넘겼는지이다. 넘긴 것은 다음에 다시 말한다
	for row: Array in [["처음 당하면", "가시", false, "가시", true], ["다 듣지 않고 넘겼으면 다시", "가시", false, "가시", false], ["들은 것이면 다른 말을", "가시", false, "", false],
			["모르는 것이면 다른 말을", "", false, "", false], ["코어를 잃으면", "가시", true, "코어", false], ["코어를 또 잃어도", "가시", true, "코어", false]]:
		GameState.hurt_by = str(row[1])
		GameState.core_lost = bool(row[2])
		var scr: Node = (load(SceneRouter.DEATH) as PackedScene).instantiate()
		add_child(scr)
		await _frames(3)
		var said: String = str(scr.get("full_text"))
		var fits: bool = said == Loc.t(str(VeilDialogue.DEATH_TIP[row[3]])) if str(row[3]) != "" else said != "" and not VeilDialogue.DEATH_TIP.values().any(func(s: String) -> bool: return Loc.t(s) == said)
		_check("쓰러진 화면에서 VEIL 이 피하는 법을 말한다: %s" % row[0], fits, said)
		if not bool(row[4]):
			scr.call("_finish_text")
		scr.call("_heard")
		scr.queue_free()
		await _frames(3)
	GameState.hurt_by = ""
	GameState.core_lost = false
	# 처음 당한 것은 피하는 법을 한 번 일러 주고, 다시 당하면 그 말을 되풀이하지 않는다(2026-12-27)
	GameState.unlearn("fell:드론")
	var first: String = VeilDialogue.death_tip("드론")
	_check("처음 당한 것은 피하는 법을 한 번만 일러 준다", first != "" and VeilDialogue.death_tip("드론") == "" and VeilDialogue.death_tip("모르는 것") == "", first)
	for id: String in ["patrol", "sniper", "drone", "bomber", "shield", "grenadier"]:
		_check("그 적에게 쓰러졌을 때 할 말이 있다: %s" % id, VeilDialogue.DEATH_TIP.has(BestiaryData.title(id)))

# 황금색 적은 한 판에 한 번만 나오고 경험치만 준다. 요원의 모습은 저절로 바뀌지 않고, 처음 본 적을 두고 게임을 멈추지 않는다(2026-12-27).
func _golden_case() -> void:
	var stage: Stage = await _boot("route_back_alley", 0) as Stage
	_clear_foes()
	(stage.player as Player).clear_protect = true
	GameState.player_level = 1
	GameState.gears = []
	GameState.gear = ""
	GameState.unlearn("shiny")
	stage.subtitles._purge_subtitles()
	await _frames(3)
	var gold := Enemy.new()
	gold.enemy_type = 0
	gold.shiny = true
	gold.position = (stage.player as Player).global_position + Vector2(260.0, 0.0)
	_check("아직 만나지 않았으면 이 판에서 나올 수 있다", not GameState.shiny_met)
	stage.add_child(gold)
	for i in 90:
		await get_tree().physics_frame
	_check("만나면 이 판에는 다시 나오지 않는다", GameState.shiny_met)
	_check("처음 보는 적이 나와도 게임이 멈추지 않는다", not get_tree().paused)
	_check("처음 보는 적은 VEIL이 한 문장으로 말한다", GameState.knows("shiny"))
	var at: Vector2 = gold.global_position
	gold.queue_free()
	stage.rewards._reward_shiny_kill(at)
	await _frames(3)
	var orbs: Array = get_tree().get_nodes_in_group("exp_orb").filter(func(o: Node) -> bool: return int(o.get("value")) == StageRewards.SHINY_ORB_VALUE)
	_check("황금색 적은 경험치 구슬 하나를 남긴다", orbs.size() == 1, str(orbs.size()))
	_check("요원의 모습이 저절로 바뀌지 않는다", GameState.gears.is_empty() and GameState.gear == "")
	RunStore.path = "user://zz_golden.cfg"
	GameState.shiny_met = false
	GameState.start_main_game()
	_check("새 판에서는 다시 나올 수 있다", not GameState.shiny_met)
	RunStore.path = RunStore.RUN_PATH
	stage.queue_free()
	await _frames(3)

# 끝까지 간 판의 드라이브 처리와 장치가 다음 판의 의뢰서와 배전함에 남는다.
func _last_run_case() -> void:
	RunStore.path = SMOKE_RUN
	var was: Dictionary = {"gun": 1, "steam": 1, "train": 2, "spark": 2, "weight": 2}
	GameState.start_main_game()
	GameState.disposal_choice = "destroy"
	for d: String in was:
		GameState.hold([d], int(was[d]))
	GameState.record_ending("destroy_lo")
	var cf := ConfigFile.new()
	RivalMemory.save_to(cf)
	RivalMemory.clear()
	RivalMemory.load_from(cf)
	_check("끝까지 간 판의 처리와 장치를 적어 두었다가 다시 읽는다", GameState.rival_last_held == was and GameState.rival_last_disposal == "destroy", str(GameState.rival_last_held))
	GameState.start_main_game()
	var page: String = VeilDialogue.get_intro_records()[1]
	_check("다음 판의 의뢰서 뒷장에 그것이 적혀 있다", "처리: 파기" in page and "맡긴 장치: 포탑, 증기" in page and "끊은 장치: 열차, 전기, 프레스" in page, page.replace("\n", " / "))
	for how: String in ["맡겼던 장치", "말을 듣는 동안 만난, 맡겼던 장치", "끊었던 장치", "이번 판에서 이미 본 장치"]:
		var stage: Stage = await _boot("route_back_alley", 0, func() -> void:
			GameState.rival_last_held = {"gun": 2 if how == "끊었던 장치" else 1}
			if how == "이번 판에서 이미 본 장치":
				GameState.said_this_run = ["echo_gun"]) as Stage
		var gun := (stage.hall as CutRoom).devices[0] as CutGun
		_clear_foes()
		var p: Player = stage.player as Player
		p.set_physics_process(false)
		p.global_position = Vector2(1500.0, stage.GROUND_Y)
		if how.begins_with("말을 듣는"):
			stage.subtitles._show_veil_subtitle("오래 이어지는 말", 14.0)
		var lit: int = 0
		var on: bool = false
		for i in 900:
			await get_tree().physics_frame
			var now: bool = gun.box.tint.g > 0.8 and gun.cable.tint.g > 0.8
			lit += 1 if now and not on else 0
			on = now
		var due: bool = how.ends_with("맡겼던 장치")
		_check("%s: 배전함과 케이블이 %s" % [how, "하늘빛으로 한 번 깜박인다" if due else "깜박이지 않는다"], lit == (1 if due else 0), "%d번" % lit)
		_check("%s: VEIL 이 %s" % [how, "그 일을 한 번 말한다" if due else "그 일을 말하지 않는다"], GameState.said_this_run.has("echo") == due)
		_check("%s: 배전함은 여전히 옛 VEIL 의 것이다" % how, gun.box.tint == CutCable.VIOLET and gun.cable.tint == CutCable.VIOLET and not gun.ours and not gun.box.veils)
		stage.queue_free()
		await get_tree().process_frame
	# 장치마다 모습이 달라도 빠지는 것이 없다. 열차의 배전함은 지하철의 둘째 방에 있고, 그 방의 스크립트가 따로 거느린다.
	for one: Array in [["route_subway", 2, "train"], ["route_condenser", 3, "steam"], ["route_cooling", 3, "steam"], ["route_substation", 3, "spark"], ["route_warehouse", 3, "weight"]]:
		var stage: Stage = await _boot(str(one[0]), int(one[1]), func() -> void:
			GameState.rival_last_held = {str(one[2]): 1}
			GameState.held = {} if int(one[1]) < 3 else {"gun": 1, "train": 1}, 1 if str(one[2]) == "train" else 0) as Stage
		_clear_foes()
		var hall := stage.hall as CutRoom
		var box: CutBox = (hall as CutLine).call_pole.box if hall is CutLine else hall.devices.filter(func(d: Node2D) -> bool: return d.get("box") != null)[0].get("box")
		var p: Player = stage.player as Player
		p.set_physics_process(false)
		p.global_position = Vector2(box.home.x - 300.0, stage.GROUND_Y)
		stage.camera.reset_smoothing()
		var seen: bool = false
		for i in 480:
			await get_tree().physics_frame
			seen = seen or box.tint.g > 0.8
		_check("지난 판에 맡긴 장치가 깜박인다: %s의 %s" % [RouteData.name_for_id(str(one[0])), RouteData.DEVICE_LABELS[str(one[2])]], seen and GameState.said_this_run.has("echo_" + str(one[2])))
		stage.queue_free()
		await get_tree().process_frame
	RivalMemory.clear()
	RunStore.path = RunStore.RUN_PATH

# 방에서 일시정지 메뉴, 설정, 디버그 탭의 단추를 차례로 눌러 다른 판에 갔다가 타이틀로 나온다.
func _side_trip(stage: Node, label: String, saved: PackedByteArray) -> void:
	var record: String = _record_text()
	stage.call("_show_pause")
	stage.call("_on_pause_settings")
	await get_tree().process_frame
	_press(stage.get("settings_overlay"), label)
	var side: Node = await _arrive("")
	_check("%s, 저장하지 않는 판으로 표시됨" % label, GameState.is_side_trip(), side.scene_file_path.get_file())
	# 그 판에서 할 수 있는 일을 한다. 하던 판의 저장도, 회차를 넘는 기록도 그대로여야 한다.
	GameState.mark_enemy_seen("drone")
	if side.scene_file_path == SceneRouter.STAGE and GameState.current_route_id == "route_core_recovery":
		(side.get("hall") as FinalStage).over()      # 보스를 이긴 것까지 적어 본다
	elif side.scene_file_path == SceneRouter.STAGE:
		side.get("secrets").call("_on_arcturus_lines_done")
		var panel: PlaygroundOverlay = null
		for c in side.get_children():
			if c is PlaygroundOverlay:
				panel = c
		panel.call("_set_skill_tier", "dash", 0)   # 스킬 사전에서 바로 지운다. 담아 둔 것과 같은 사전이면 함께 지워진다
		panel.call("_on_route_pressed", "route_hidden")
		side = await _arrive(SceneRouter.STAGE)
		side.get("archive").call("_finish_hidden_archive")
		for i in 10:
			await get_tree().process_frame
		_check("연습장의 ??? 방, 끝까지 읽어도 연습장에 남는다", get_tree().current_scene == side and GameState.is_side_trip())
	GameState.save_run()
	GameState.clear_run()
	match side.scene_file_path:
		SceneRouter.STAGE:
			side.call("_on_pause_to_title")
		SceneRouter.CORE_TUNNEL:
			side.call("_exit_to_title")
		SceneRouter.ENDING:
			side.call("_goto_credits")
			side = await _arrive(SceneRouter.CREDITS)
			side.call("_on_exit_pressed")
	await _arrive(SceneRouter.TITLE)
	_check("%s, 타이틀은 깨끗하다" % label, not GameState.is_side_trip() and GameState.player_level == 1 and GameState.has_run())
	_check("%s, 저장 파일이 그대로다" % label, FileAccess.get_file_as_bytes(SMOKE_RUN) == saved)
	_check("%s, 회차를 넘는 기록이 그대로다" % label, _record_text() == record, _first_diff(record, _record_text()))

var _last_scene: int = 0

# 장면이 바뀌어 새 장면이 설 때까지 기다린다. path 가 비어 있으면 어느 장면이든 좋다.
func _arrive(path: String) -> Node:
	for i in 900:
		await get_tree().process_frame
		var now: Node = get_tree().current_scene
		if now != null and now.get_instance_id() != _last_scene and (path == "" or now.scene_file_path == path):
			_last_scene = now.get_instance_id()
			await get_tree().process_frame
			return now
	_check("장면이 바뀌지 않는다", false, path)
	return get_tree().current_scene

func _press(root: Node, text_part: String) -> void:
	var all: Array = []
	_collect_buttons(root, all, "")
	for b in all:
		if (b as Button).text.contains(text_part):
			(b as Button).pressed.emit()
			return
	_check("단추가 없다", false, text_part)

# 판의 값을 글로 옮긴 것. 저장 파일에 적는 값 전부와, 파일에는 없지만 방 안에서 이어지는 값이다.
func _run_text() -> String:
	var cf := ConfigFile.new()
	RunStore.store_run_state(cf, "run")
	for k in ["current_segment", "_xp_risk_frac", "last_clear_reward_note", "bonus_line_last_stage"]:
		cf.set_value("run", k, GameState.get(k))
	return cf.encode_to_text()

# 회차를 넘어 settings.cfg 에 남는 기록.
func _record_text() -> String:
	var cf := ConfigFile.new()
	RivalMemory.save_to(cf)
	for k in ["seen_enemies", "hidden_visit_count", "visited_arcturus", "found_server_log",
			"endings_seen", "playthrough_count", "observer_stinger_seen"]:
		cf.set_value("flags", k, GameState.get(k))
	return cf.encode_to_text()

func _first_diff(a: String, b: String) -> String:
	var la: PackedStringArray = a.split("\n")
	var lb: PackedStringArray = b.split("\n")
	for i in mini(la.size(), lb.size()):
		if la[i] != lb[i]:
			return " | 달라진 값: %s → %s" % [la[i], lb[i]]
	return ""

# 서브트리의 Button을 모은다 · meta_key가 비어 있지 않으면 그 메타가 있는 버튼만.
func _collect_buttons(n: Node, out: Array, meta_key: String) -> void:
	if n == null:
		return
	if n is Button and (meta_key == "" or n.has_meta(meta_key)):
		out.append(n)
	for c in n.get_children():
		_collect_buttons(c, out, meta_key)

# 시간을 늦추는 일곱 가지와 그 길이(실시간 초). 저마다 제 타이머로 속도를 되돌린다. 새 연출을 더하면 여기에도 넣는다.
const SLOW: Dictionary = {"맞음": 0.35, "아슬아슬하게 피함": 0.25, "무거운 처치": 0.05, "보스의 팔이 부러짐": 0.59, "보스의 한 장이 끝남": 0.92, "체력 잠금": 1.05, "사망": 0.9}

func _slow_time_case() -> void:
	var stage: Node = await _boot_final(2)
	(get_tree().get_first_node_in_group("player") as Player).clear_protect = true
	var pairs: int = 0
	var wrong: PackedStringArray = PackedStringArray()
	var cut: PackedStringArray = PackedStringArray()
	for a in SLOW:
		for b in SLOW:
			for gap in [0, 4, 14, 30]:
				if float(gap) > float(SLOW[a]) * 60.0:
					continue
				pairs += 1
				var back: int = await _overlap_slow(stage, str(a), str(b), int(gap))
				var told: String = "%s 뒤 %d프레임에 %s: %d" % [a, gap, b, back]
				var until_b: float = float(gap) + float(SLOW[b]) * 60.0
				if back < 0 or float(back) > maxf(float(SLOW[a]) * 60.0, until_b) + 4.0:
					wrong.append(told)
				if b in ["보스의 팔이 부러짐", "보스의 한 장이 끝남", "체력 잠금"] and a in ["맞음", "아슬아슬하게 피함"] and float(back) < until_b - 2.0:
					cut.append(told)
	_check("느려지는 연출이 겹쳐도 속도가 제때 돌아온다(%d가지)" % pairs, wrong.is_empty(), " / ".join(wrong))
	_check("방금 걸린 느려짐이 큰 박자를 도중에 끊지 않는다", cut.is_empty(), " / ".join(cut))
	stage.queue_free()
	await get_tree().process_frame
	# 체력을 잠그는 사이에 쓰러진다
	var pump: Node = await _boot("route_pump_station", 9)
	_clear_enemies()
	(pump.get("rival_marks") as StageRivalMarks)._play_rival_talk(4, 0)
	await get_tree().create_timer(0.3, true, false, true).timeout
	_die_now()
	await get_tree().create_timer(1.6, true, false, true).timeout
	_check("체력을 잠그는 사이에 쓰러지면 컷씬이 사망 화면을 덮지 않는다", StoryDialogue.active == null and get_tree().paused,
		"컷씬=%s 멈춤=%s" % [str(StoryDialogue.active != null), str(get_tree().paused)])
	get_tree().paused = false
	pump.queue_free()
	await get_tree().process_frame
	# 요원과 보스가 거의 함께 쓰러진다
	for first in ["요원", "보스"]:
		var room: Node = await _boot_final(2)
		var fight := room.get("hall") as FinalStage
		if first == "요원":
			_die_now()
			fight.boss.hurt(9999, Vector2(640.0, 300.0), true)
			_check("요원이 먼저 쓰러지면 그 장에서 되살아난다", GameState.rival_phase_reached == 2, "단계 %d" % GameState.rival_phase_reached)
		else:
			fight.boss.hurt(9999, Vector2(640.0, 300.0), true)
			_die_now()
			_check("보스의 장이 먼저 끝나면 날아오던 탄에 다치지 않는다", GameState.rival_phase_reached == 3 and GameState.player_hp == 1 and not bool(room.get("_death_beat_active")),
				"단계 %d, 체력 %d" % [GameState.rival_phase_reached, GameState.player_hp])
		await get_tree().create_timer(1.1, true, false, true).timeout
		get_tree().paused = false
		room.queue_free()
		await get_tree().process_frame

# 체력이 한 칸 남은 요원이 탄에 맞는다.
func _die_now() -> void:
	var p: Player = get_tree().get_first_node_in_group("player") as Player
	GameState.player_hp = 1
	p.invuln = 0.0
	p.take_hit(1, true)

# a 를 걸고 gap 프레임 뒤에 b 를 건다. 속도가 1.0 으로 돌아와 끝까지 머문 첫 프레임을 돌려준다. 돌아오지 않으면 -1.
func _overlap_slow(stage: Node, a: String, b: String, gap: int) -> int:
	var cam: Camera2D = stage.get("camera")
	var zoom: Vector2 = cam.zoom
	Engine.time_scale = 1.0
	stage.set("_death_beat_active", false)
	(stage.get("hall") as FinalStage).falling = false
	_slow_by(stage, a)
	var back: int = -1
	for f in int(maxf(float(SLOW[a]), float(gap) / 60.0 + float(SLOW[b])) * 60.0) + 12:
		if f == gap:
			_slow_by(stage, b)
		if not is_equal_approx(Engine.time_scale, 1.0):
			back = -1
		elif back < 0:
			back = f
		await get_tree().process_frame
	cam.zoom = zoom
	return back

func _slow_by(stage: Node, kind: String) -> void:
	var p: Player = get_tree().get_first_node_in_group("player") as Player
	stage.set("goal_reached", false)
	match kind:
		"맞음":
			p._trigger_hit_slowmo()
		"아슬아슬하게 피함":
			p._near_dodge_cd = 0.0
			p._near_dodge()
		"무거운 처치":
			Fx.kill_hitstop(get_tree())
		"보스의 팔이 부러짐":
			(stage.get("hall") as FinalStage).freeze(0.07, 0.4, 0.22)
		"보스의 한 장이 끝남":
			(stage.get("hall") as FinalStage).freeze(0.12, 0.35, 0.5)
		"체력 잠금":
			(stage.get("rival_marks") as StageRivalMarks)._play_rival_talk(4, 0)
		"사망":
			(stage.get("death") as StageDeath)._on_player_died()
	stage.set("goal_reached", true)   # 박자 뒤에 오는 컷씬은 열지 않는다

# ㉑ 판을 시작하는 세 갈래. 어느 쪽이든 첫 막에서 쓰러지면 그 막에서 고른 것이 두 번 세어지지 않는다.
func _run_start_case() -> void:
	RunStore.path = SMOKE_RUN
	get_tree().current_scene = null
	for how in ["튜토리얼을 마친 판", "튜토리얼을 건너뛴 판", "크레딧에서 다시 시작한 판"]:
		GameState.reset()
		match how:
			"튜토리얼을 마친 판":
				SceneRouter.go(get_tree(), SceneRouter.TUTORIAL)
				(await _arrive(SceneRouter.TUTORIAL)).call("_finish_tutorial")
			"튜토리얼을 건너뛴 판":
				SceneRouter.go(get_tree(), SceneRouter.TITLE)
				(await _arrive(SceneRouter.TITLE)).call("_start", false)
			_:
				SceneRouter.go(get_tree(), SceneRouter.CREDITS)
				(await _arrive(SceneRouter.CREDITS)).call("_on_replay_pressed")
		await _arrive(SceneRouter.BRIEFING)
		for route in RouteData.ALL_ROUTES.slice(0, 2):
			GameState.record_route_choice(route, str((route as Dictionary)["id"]))
			GameState.current_stage += 1
			GameState.score += 500
		GameState.register_death()
		var left: Array = [GameState.current_stage, GameState.route_history.size(), GameState.rec_count, GameState.followed_count,
			GameState.aggression_score, GameState.score]
		_check("%s, 첫 막에서 쓰러지면 처음으로 되감긴다" % how, left == [0, 0, 0, 0, 0, 0], "스테이지, 기록, 추천, 따름, 공격성, 점수 = %s" % [left])
	get_tree().current_scene.queue_free()
	GameState.replaying = false
	RunStore.path = RunStore.RUN_PATH
	await get_tree().process_frame

# ㉒ 막 뜬 화면에 날아온 클릭. 마우스로 쏘거나 대사를 넘기던 손은 화면이 바뀐 줄 모르고 한 번 더 누른다.
func _early_click_case() -> void:
	get_window().size = Vector2i(1280, 720)   # 헤드리스의 창은 64칸이라 클릭한 자리가 어긋난다
	get_tree().current_scene = null
	var stage: Node = await _boot("route_back_alley", 0)
	var got: Array = []
	for kind in ["레벨업 카드", "드라이브 처리"]:
		for wait in [0.15, 1.2]:
			got.clear()
			var layer: CanvasLayer = null
			match kind:
				"레벨업 카드":
					layer = LevelUpOverlay.show(stage, "", func(id: String) -> void: got.append(id))
				_:
					layer = DisposalChoiceOverlay.show(stage, func(id: String) -> void: got.append(id))
			await get_tree().create_timer(float(wait)).timeout
			var all: Array = []
			_collect_buttons(layer, all, "")
			var spot: Vector2 = (all[0] as Button).get_global_rect().get_center()
			if kind == "드라이브 처리":      # 누르고 있어야 정해지는 화면이다
				await _hold(spot, SURE)
			else:
				await _click(spot)
			_check("%s, 뜨고 %.2f초 뒤의 클릭은 %s" % [kind, wait, "고르지 않는다" if wait < 1.0 else "고른다"], got.size() == (0 if wait < 1.0 else 1), str(got))
			if is_instance_valid(layer):
				layer.queue_free()
			await get_tree().process_frame
	stage.queue_free()
	RunStore.path = SMOKE_RUN
	for wait in [0.15, 1.2]:
		GameState.start_main_game()
		SceneRouter.go(get_tree(), SceneRouter.ROUTE_MAP)
		var map: Node = await _arrive(SceneRouter.ROUTE_MAP)
		await get_tree().create_timer(float(wait)).timeout
		await _click(((map.get("buttons") as Array)[0] as Button).get_global_rect().get_center())
		_check("갈림길 지도, 뜨고 %.2f초 뒤의 클릭은 %s" % [wait, "고르지 않는다" if wait < 1.0 else "고른다"],
			GameState.route_history.size() == (0 if wait < 1.0 else 1), str(GameState.route_history))
	RunStore.path = RunStore.RUN_PATH
	get_tree().current_scene.queue_free()
	await get_tree().process_frame

# 화면의 한 자리를 마우스 왼쪽 단추로 누른다. times 가 2면 두 번이 한 프레임에 들어간다.
func _click(at: Vector2, times: int = 1) -> void:
	for i in times * 2:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = i % 2 == 0
		Input.parse_input_event(e)
	for i in 4:
		await get_tree().process_frame

# 한 자리를 secs 초 동안 누르고 있다가 뗀다. SURE 는 드라이브를 처리하는 화면이 다 차고 어두워져 넘어가기까지 넉넉한 시간이다.
const SURE: float = DisposalChoiceOverlay.HOLD + DisposalChoiceOverlay.DUSK + 1.0

func _hold(at: Vector2, secs: float) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = bool(down)
		Input.parse_input_event(e)
		await get_tree().create_timer(secs if down else 0.05).timeout

# ㉓ 멈춤 메뉴를 여닫는 키. 멈춘 동안에는 방이 입력을 받지 못하므로 닫는 쪽이 빠지기 쉽다.
func _pause_keys_case() -> void:
	RunStore.path = SMOKE_RUN
	get_tree().current_scene = null
	_bind_like_main()
	for path in [SceneRouter.STAGE, SceneRouter.TUTORIAL, SceneRouter.ROUTE_MAP]:
		GameState.start_main_game()
		if path == SceneRouter.STAGE:
			GameState.seen_enemies = BestiaryData.all_ids()
			GameState.record_route_choice(RouteData.ALL_ROUTES[0], "")
		SceneRouter.go(get_tree(), path)
		var room: Node = await _arrive(path)
		var keys: Array = [_key(KEY_P), _pad(JOY_BUTTON_START)]
		if path != SceneRouter.ROUTE_MAP:           # 지도에서는 Escape 가 메인 메뉴로 돌아가는 키다(_map_back_case)
			keys.push_front(_key(KEY_ESCAPE))
		for key in keys:
			await _tap(key)
			var opened: bool = get_tree().paused and room.get("pause_overlay") != null
			await _tap(key)
			_check("%s, %s 로 열고 닫는다" % [path.get_file(), (key as InputEvent).as_text()], opened and not get_tree().paused and room.get("pause_overlay") == null,
				"열림=%s 멈춤=%s" % [opened, get_tree().paused])
		await _tap(_key(KEY_P))
		room.call("_on_pause_settings")
		await get_tree().process_frame
		await _tap(_key(KEY_P))
		_check("%s, 설정이 떠 있으면 P 로 닫히지 않는다" % path.get_file(), is_instance_valid(room.get("settings_overlay")) and room.get("pause_overlay") != null)
		get_tree().paused = false
	get_tree().current_scene.queue_free()
	RunStore.path = RunStore.RUN_PATH
	await get_tree().process_frame

# 마우스, WASD, 패드의 확인 단추, P 처럼 게임에서는 Main 이 더하는 키를 넣는다.
func _bind_like_main() -> void:
	var m: Node = (load("res://scripts/Main.gd") as GDScript).new()
	for part in ["_bind_default_mouse_inputs", "_bind_wasd_to_ui", "_bind_pause_fallback"]:
		m.call(part)
	m.free()

func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	return e

func _pad(code: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = code
	return e

# 한 번 눌렀다 뗀다.
func _tap(e: InputEvent) -> void:
	for down in [true, false]:
		var now: InputEvent = e.duplicate()
		now.set("pressed", down)
		Input.parse_input_event(now)
		await get_tree().process_frame
	await get_tree().process_frame

# ㉔ 갈림길 지도에서 키로 고르기.
func _map_hands_case() -> void:
	RunStore.path = SMOKE_RUN
	get_tree().current_scene = null
	_bind_like_main()
	for code in [KEY_W, KEY_UP, KEY_ENTER, KEY_Z]:
		var fresh: Node = await _open_map()
		await get_tree().create_timer(0.15).timeout
		await _tap(_key(code))
		_check("뜨자마자 누른 %s 는 길을 고르지 않는다" % OS.get_keycode_string(code), GameState.route_history.is_empty() and is_instance_valid(fresh), str(GameState.route_history))
	var map: Node = await _open_map()
	await get_tree().create_timer(1.2).timeout
	await _tap(_key(KEY_RIGHT))
	var at: int = int(map.get("hovered_idx"))
	var spot: Button = (map.get("buttons") as Array)[at]
	_check("1초 뒤에는 방향키로 옮겨 다닌다", at != 0 and spot.has_focus(), "자리 %d" % at)
	await _tap(_key(KEY_P))
	await get_tree().create_timer(0.4).timeout
	await _tap(_key(KEY_ESCAPE))
	_check("멈췄다 돌아오면 고르던 길에 초점이 있다", spot.has_focus() and int(map.get("hovered_idx")) == at)
	spot.release_focus()
	await _tap(_key(KEY_LEFT))
	_check("초점을 잃어도 방향키로 되찾는다", spot.has_focus())
	await _tap(_key(KEY_ENTER))
	_check("Enter 로 고른다", GameState.route_history.size() == 1, str(GameState.route_history))
	map = await _open_map()
	await get_tree().create_timer(0.3).timeout
	await _tap(_key(KEY_P))
	await get_tree().create_timer(1.0).timeout
	await _tap(_key(KEY_ENTER))
	_check("첫 1초 안에 연 멈춤 메뉴에서 Enter 는 계속하기다", GameState.route_history.is_empty() and not get_tree().paused and is_instance_valid(map), str(GameState.route_history))
	InputMap.load_from_project_settings()
	get_tree().paused = false
	get_tree().current_scene.queue_free()
	RunStore.path = RunStore.RUN_PATH
	await get_tree().process_frame

# 지도에서 뒤로 가기. 이어하기를 잘못 눌러도 메인 메뉴로 돌아가고, 다시 이어 하면 같은 자리다(2026-12-28 사용자 지적).
func _map_back_case() -> void:
	RunStore.path = SMOKE_RUN
	get_tree().current_scene = null
	_bind_like_main()
	for hand in ["ESC", "컨트롤러의 B"]:
		var back: InputEvent = _key(KEY_ESCAPE) if hand == "ESC" else _pad(JOY_BUTTON_B)
		GameState.start_main_game()
		GameState.record_route_choice(RouteData.ALL_ROUTES[0], "")
		GameState.current_stage = 1
		SceneRouter.go(get_tree(), SceneRouter.ROUTE_MAP)
		var map: Node = await _arrive(SceneRouter.ROUTE_MAP)
		await get_tree().create_timer(0.3).timeout
		await _tap(back)
		_check("%s: 지도가 막 떴을 때는 넘어가지 않는다" % hand, get_tree().current_scene == map and not get_tree().paused)
		await get_tree().create_timer(1.0).timeout
		await _tap(back)
		var title: Node = await _arrive(SceneRouter.TITLE)
		_check("%s: 메인 메뉴로 돌아간다" % hand, title.scene_file_path == SceneRouter.TITLE and int(title.get("state")) == 1 and not get_tree().paused)
		await get_tree().create_timer(1.2).timeout
		var on: Button = get_viewport().gui_get_focus_owner() as Button
		_check("%s: 이어하기가 골라져 있다" % hand, on != null and on.text == Loc.t("이어하기"), on.text if on != null else "없음")
		_check("%s: 다시 이어 하면 그 지도다" % hand, GameState.continue_run() == SceneRouter.ROUTE_MAP and GameState.current_stage == 1, "방 %d" % GameState.current_stage)
	InputMap.load_from_project_settings()
	get_tree().current_scene.queue_free()
	RunStore.path = RunStore.RUN_PATH
	await get_tree().process_frame

# 조작 안내는 지금 쥔 것을 따른다. 화면이 먼저 먹는 입력(제목의 첫 버튼)까지 듣고, 컨트롤러를 쥔 동안 마우스가 조금 밀린 것에는 바뀌지 않는다.
func _pad_words_case() -> void:
	get_window().size = Vector2i(1280, 720)
	get_tree().current_scene = null
	RunStore.path = SMOKE_RUN
	SaveFile.erase(SMOKE_RUN)
	GameState.start_main_game()
	GameState.title_passed = false
	GameState.last_input_kind = "kb"
	SceneRouter.go(get_tree(), SceneRouter.TITLE)
	var title: Node = await _arrive(SceneRouter.TITLE)
	await get_tree().create_timer(0.2).timeout
	await _tap(_pad(JOY_BUTTON_A))
	_check("제목에서 컨트롤러를 누르면 메뉴의 안내가 컨트롤러다", GameState.title_passed and GameState.is_pad_mode())
	await get_tree().create_timer(0.9).timeout
	var line: UiHint = title.get("_hint")
	_check("엔터도 F11 도 적혀 있지 않다", not line.text.contains("ENTER") and not line.text.contains("F11") and line.on_pad, line.text)
	var slip := InputEventMouseMotion.new()
	slip.relative = Vector2(6.0, 2.0)
	for i in 3:
		Input.parse_input_event(slip)
		await get_tree().process_frame
	await get_tree().create_timer(0.4).timeout
	_check("마우스가 조금 밀린 것에는 그대로다", GameState.is_pad_mode())
	slip.relative = Vector2(20.0, 4.0)
	for i in 5:
		Input.parse_input_event(slip.duplicate())
		await get_tree().process_frame
	_check("마우스를 잡아 움직이면 키보드로 바뀐다", not GameState.is_pad_mode() and line.text.contains("ENTER") and not line.on_pad, line.text)
	var push: InputEventJoypadMotion = _stick(JOY_AXIS_LEFT_Y, 1.0)
	Input.parse_input_event(push)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.parse_input_event(_stick(JOY_AXIS_LEFT_Y, 0.0))
	await get_tree().process_frame
	_check("스틱만 밀어도 컨트롤러로 바뀐다", GameState.is_pad_mode() and line.on_pad, line.text)
	await _tap(_key(KEY_DOWN))
	_check("글쇠를 누르면 키보드로 바뀐다", not GameState.is_pad_mode() and not line.on_pad)
	# 화면마다 적는 컨트롤러 버튼은 모두 그림이 있어야 한다. 없으면 글쇠 모양으로 그려진다
	var bare: PackedStringArray = []
	for t in ["왼쪽 스틱", "스틱", "D-Pad", "A", "B", "X", "Y", "LB", "RB", "RT", "START", "↓", "←", "→", "↑"]:
		if not PadMark.knows(t):
			bare.append(t)
	_check("컨트롤러의 버튼은 모두 그림이 있다", bare.is_empty(), ", ".join(bare))
	GameState.last_input_kind = "kb"
	title.queue_free()
	RunStore.path = RunStore.RUN_PATH
	await get_tree().process_frame

# 폰의 지도. 처음 누르면 그 방이 켜지기만 하고, 한 번 더 누르거나 밑의 단추를 누르면 들어간다. 카드와 말과 단추가
# 어느 방에서도 어느 말에서도 제 칸과 화면을 넘지 않는지 함께 잰다.
func _map_finger_case() -> void:
	RunStore.path = SMOKE_RUN
	get_tree().current_scene = null
	var was: int = OrientationGuard.get("_touch_cached")
	OrientationGuard.set("_touch_cached", 1)
	get_window().size = Vector2i(1280, 720)
	var map: Node = await _open_map(1)
	await get_tree().create_timer(1.2).timeout
	var spots: Array = map.get("buttons")
	var other: int = (int(map.get("hovered_idx")) + 1) % spots.size()
	await _finger((spots[other] as Control).get_global_rect().get_center())
	_check("처음 누르면 그 방이 켜지기만 한다", GameState.route_history.is_empty() and int(map.get("hovered_idx")) == other and (spots[other] as PlaceCard).on)
	await _finger((spots[other] as Control).get_global_rect().get_center())
	_check("한 번 더 누르면 그 방으로 들어간다", GameState.route_history.size() == 1, str(GameState.route_history))
	map = await _open_map(1)
	await get_tree().create_timer(1.2).timeout
	var go: Button = map.get("go") as Button
	_check("맨 아래에 들어가는 단추가 있다", go != null and (map as Control).get_global_rect().encloses(go.get_global_rect()))
	await _finger(go.get_global_rect().get_center())
	_check("그 단추로도 들어간다", GameState.route_history.size() == 1, str(GameState.route_history))
	for hand in [1, 0]:
		OrientationGuard.set("_touch_cached", hand)
		get_window().content_scale_factor = OrientationGuard.MENU_UI_SCALE if hand == 1 else 1.0      # 폰의 배율은 저절로 풀리지 않는다
		map = await _open_map(1)
		var page: Rect2 = (map as Control).get_global_rect()
		var over: Array = []
		var small: float = INF
		for row in Loc.ready_langs():
			var code: String = str((row as Array)[0])
			Loc.use(code)
			var why: String = ""       # VEIL 이 대는 까닭 가운데 이 말에서 가장 긴 것
			for lines in RouteData.REC_REASON.values():
				for line in lines:
					why = str(line) if Loc.t(str(line)).length() > Loc.t(why).length() else why
			map.set("recommended_reason", why)
			for k in range(0, RouteData.ALL_ROUTES.size(), 3):
				var three: Array = RouteData.ALL_ROUTES.slice(k, k + 3)
				map.set("pool", three)
				map.set("hovered_idx", 0)
				map.set("recommended_id", str((three[0] as Dictionary).get("id", "")))
				map.set("rival_rec_id", str((three[-1] as Dictionary).get("id", "")))
				map.set("rival_rec_line", "이번에는 정말입니다. 이쪽이 안전합니다.")
				map.call("_layout")
				for i in three.size():
					map.set("hovered_idx", i)
					map.call("_refresh", 0.0)
					var card: PlaceCard = (map.get("buttons") as Array)[i]
					var talk: Control = map.get("talk") as Control
					var seat: Rect2 = map.get("_talk_at")
					var need: Vector2 = talk.get_combined_minimum_size()
					small = minf(small, card.size.y - PlaceCard.caption(hand == 1))
					var foot: float = seat.end.y + (8.0 + (map.get("go") as Control).size.y if hand == 1 else 24.0)
					if card.spill() > 0.5 or need.y > seat.size.y + 0.5 or need.x > seat.size.x + 0.5 or foot > page.end.y or card.position.y < 0.0:
						over.append("%s %s 카드 %d 말 %+d %+d 밑 %d" % [code, (three[i] as Dictionary).get("id", ""), int(card.spill()), int(need.x - seat.size.x), int(need.y - seat.size.y), int(foot)])
		Loc.use("ko")
		_check("카드와 말이 어느 말에서도 넘치지 않는다(%s)" % ("폰" if hand == 1 else "컴퓨터"), over.is_empty() and small >= 150.0, "화면 %s, 그림 높이 %d, %d곳 %s" % [str(page.size.round()), int(small), over.size(), str(over.slice(0, 6))])
	OrientationGuard.set("_touch_cached", was)
	get_tree().current_scene.queue_free()
	RunStore.path = RunStore.RUN_PATH
	await get_tree().process_frame

# 폰의 단추 자리. 옆으로 긴 방에서 바닥에 선 적을 가리지 않는지, 서로 겹치거나 화면 밖으로 나가지 않는지, 엄지가
# 조금 빗나가도 눌리는지, 그리고 뒤에 적이 선 단추만 옅어지는지 본다.
func _pad_place_case() -> void:
	var was: int = OrientationGuard.get("_touch_cached")
	OrientationGuard.set("_touch_cached", 1)
	get_window().size = Vector2i(1280, 720)
	var stage: Node = await _boot("route_back_alley", 0)
	var pad: TouchControls = null
	for c in stage.get_children():
		if c is TouchControls:
			pad = c
	var pl: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	await get_tree().create_timer(1.0).timeout
	var feet: float = pl.get_global_transform_with_canvas().origin.y
	for way: Array in [[Vector2(1280.0, 720.0), 0.0], [Vector2(1280.0, 720.0), 138.0], [Vector2(1280.0, 720.0), 200.0], [Vector2(1280.0, 960.0), 0.0]]:      # 뒤의 수는 그림 양옆에 남는 자리의 너비
		var size: Vector2 = way[0]
		var side: float = way[1]
		pad.call("_layout", size, side)
		var bad: Array = []
		var all: Array = pad._buttons
		for i in all.size():
			var b: Dictionary = all[i]
			var at: Vector2 = b["center"]
			var r: float = b["radius"]
			if not Rect2(Vector2(-side, 0.0), size + Vector2(side * 2.0, 0.0)).encloses(Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0)):
				bad.append("%s 화면 밖" % b["action"])
			if str(b["action"]) != "pause" and at.y - r < size.y - 720.0 + feet - 12.0:
				bad.append("%s 바닥보다 %d 위" % [b["action"], int(size.y - 720.0 + feet - at.y + r)])
			if int(pad.call("_button_at", at)) != i and bool(b.get("en", true)):
				bad.append("%s 가 안 눌림" % b["action"])
			for k in range(i + 1, all.size()):
				var o: Dictionary = all[k]
				if at.distance_to(o["center"]) < r + float(o["radius"]) + 6.0:
					bad.append("%s 와 %s 가 겹침" % [b["action"], o["action"]])
		_check("단추 자리가 바르다(%d x %d, 양옆 %d)" % [int(size.x), int(size.y), int(side)], bad.is_empty(), ", ".join(bad))
	pad.call("_layout", Vector2(1280.0, 720.0), 0.0)
	var shot: int = 3
	var by: Vector2 = (pad._buttons[shot] as Dictionary)["center"] + Vector2(0.0, float((pad._buttons[shot] as Dictionary)["radius"]) + 24.0)
	_check("엄지가 24 빗나가도 사격이 눌린다", int(pad.call("_button_at", by)) == shot)
	_check("좌우 단추 사이는 쉬는 자리다", int(pad.call("_button_at", ((pad._buttons[0] as Dictionary)["center"] + (pad._buttons[1] as Dictionary)["center"]) * 0.5)) == -1)
	var foe := Node2D.new()
	foe.add_to_group("enemy")
	stage.add_child(foe)
	foe.global_position = get_viewport().get_canvas_transform().affine_inverse() * ((pad._buttons[shot] as Dictionary)["center"] as Vector2)
	for i in 30:
		pad.call("_peek", 0.02)
	_check("뒤에 적이 선 단추만 옅어진다", is_equal_approx(float((pad._buttons[shot] as Dictionary)["thin"]), 1.0) and is_zero_approx(float((pad._buttons[0] as Dictionary)["thin"])))
	stage.queue_free()
	await get_tree().process_frame
	for rid in ["route_datacenter", "route_holdout", "route_core_defense"]:
		await _still_room(rid)
	OrientationGuard.set("_touch_cached", was)
	await get_tree().process_frame

# 멈춘 방을 폰으로 볼 때. 바닥이 단추 위로 올라와 있는지, 높이 뜬 적이 잘리지 않는지, 가장 높은 발판에서 두 번 뛰어도 머리가 보이는지 본다.
func _still_room(rid: String) -> void:
	var stage: Node = await _boot(rid, 0)
	await get_tree().create_timer(0.6).timeout
	var pl: CharacterBody2D = get_tree().get_first_node_in_group("player") as CharacterBody2D
	var seen: Vector2 = get_viewport().get_visible_rect().size
	var map: Dictionary = stage.get("_map_data")
	var gy: float = float(map["ground_y"])
	var bad: Array = []
	var to_screen: Transform2D = get_viewport().get_canvas_transform()
	var up: float = seen.y - (to_screen * Vector2(960.0, gy)).y
	if up < 210.0:
		bad.append("바닥이 화면 아래에서 %d 위" % int(up))
	var cam: Camera2D = stage.get("camera")
	if absf(cam.get_screen_center_position().y - (float((map["world_size"] as Vector2).y) * 0.5 + float(stage.get("view_lift")))) > 1.0:
		bad.append("카메라가 내린 만큼 내려가지 않음 %.1f" % cam.get_screen_center_position().y)
	var high: float = gy
	for w in map.get("waves", []):
		for kind in w["enemies"]:
			for e in w["enemies"][kind]:
				var at: Vector2 = e if e is Vector2 else e["pos"]
				high = minf(high, at.y)
	if (to_screen * Vector2(0.0, high - 20.0)).y < 0.0:
		bad.append("%d 에 뜬 적이 잘림" % int(high))
	var top: float = gy
	var top_x: float = 960.0
	for f in map.get("platforms", []):
		var p: Vector2 = f["pos"]
		if p.y < top:
			top = p.y
			top_x = p.x
	pl.global_position = Vector2(top_x, top - 60.0)
	pl.velocity = Vector2.ZERO
	var tall: float = 0.0
	for i in 240:
		await get_tree().physics_frame
		if pl.is_on_floor():
			tall = top - pl.global_position.y
	to_screen = get_viewport().get_canvas_transform()
	if not pl.is_on_floor() or absf(pl.global_position.y + tall - top) > 2.0:
		bad.append("발판 위에 서지 못함 %s" % pl.global_position)
	elif (to_screen * Vector2(0.0, top - 250.0)).y < 0.0:
		bad.append("%d 발판에서 뛰면 머리가 잘림(내린 만큼 %d)" % [int(top), int(stage.get("view_lift"))])
	_check("%s 가 폰 화면에 알맞게 담긴다" % rid, bad.is_empty(), "바닥은 화면 아래에서 %d 위 %s" % [int(up), ", ".join(bad)])
	stage.queue_free()
	await get_tree().process_frame

# 손가락으로 한 번 두드린다. 엔진이 마우스 누름을 함께 만들어 보낸다.
func _finger(at: Vector2) -> void:
	for down in [true, false]:
		var f := InputEventScreenTouch.new()
		f.position = get_viewport().get_final_transform() * at
		f.pressed = down
		Input.parse_input_event(f)
		await get_tree().process_frame
		await get_tree().process_frame

func _open_map(stage_idx: int = 0) -> Node:
	GameState.start_main_game()
	GameState.current_stage = stage_idx
	SceneRouter.go(get_tree(), SceneRouter.ROUTE_MAP)
	return await _arrive(SceneRouter.ROUTE_MAP)

# ㉕ 한 프레임에 들어온 두 번의 클릭. 웹에서 화면이 잠깐 멈추면 빠른 더블 클릭이 이렇게 들어온다.
func _double_pick_case() -> void:
	get_window().size = Vector2i(1280, 720)
	get_tree().current_scene = null
	RunStore.path = SMOKE_RUN
	var map: Node = await _open_map()
	await get_tree().create_timer(1.2).timeout
	await _click(((map.get("buttons") as Array)[0] as Button).get_global_rect().get_center(), 2)
	_check("갈림길 지도, 두 번 눌러도 길은 하나", GameState.route_history.size() == 1 and GameState.rec_count <= 1,
		"기록 %s 추천 %d" % [str(GameState.route_history), GameState.rec_count])
	await _arrive(SceneRouter.STAGE)
	get_tree().current_scene.queue_free()
	get_tree().current_scene = null
	await get_tree().process_frame
	var stage: Node = await _boot("route_back_alley", 0)
	var had: int = _skill_steps()
	stage.call("_show_levelup")
	await get_tree().create_timer(1.2).timeout
	await _click(_first_button(stage.get("levelup_overlay")).get_global_rect().get_center(), 2)
	_check("레벨업 카드, 두 번 눌러도 스킬은 하나", _skill_steps() == had + 1 and not get_tree().paused, "%d → %d" % [had, _skill_steps()])
	var got: Array = []
	var ask: CanvasLayer = DisposalChoiceOverlay.show(stage, func(id: String) -> void: got.append(id))
	await get_tree().create_timer(1.2).timeout
	var page: DisposalChoiceOverlay.Page = ask.get_child(0) as DisposalChoiceOverlay.Page
	var first: Vector2 = _first_button(ask).get_global_rect().get_center()
	await _click(first, 2)
	_check("드라이브 처리, 짧게 두 번 누르면 정해지지 않는다", got.is_empty() and is_instance_valid(ask), str(got))
	await _hold(first, DisposalChoiceOverlay.HOLD * 0.6)
	var some: float = float(page.get("_p"))
	await get_tree().create_timer(DisposalChoiceOverlay.HOLD).timeout
	_check("드라이브 처리, 누르다 떼면 되돌아간다", got.is_empty() and some > 0.4 and float(page.get("_p")) == 0.0, "떼었을 때 %.2f, 그 뒤 %.2f, 고른 것 %s" % [some, float(page.get("_p")), got])
	# 자판과 패드로. 둘째 이름으로 옮겨 가서 누르고 있는다. 패드의 단추는 게임이 켜질 때 Main 이 이어 준다
	_bind_like_main()
	for way in ["자판으로", "패드로"]:
		var hands: Array = [_key(KEY_RIGHT), _key(KEY_ENTER)] if way == "자판으로" else [_pad(JOY_BUTTON_DPAD_RIGHT), _pad(JOY_BUTTON_A)]
		if way == "패드로":
			got.clear()
			DisposalChoiceOverlay.show(stage, func(id: String) -> void: got.append(id))
			await get_tree().create_timer(1.2).timeout
		for i in 2:
			for down in [true, false]:
				var e: InputEvent = (hands[i] as InputEvent).duplicate()
				e.set("pressed", bool(down))
				Input.parse_input_event(e)
				await get_tree().create_timer(SURE if bool(down) and i == 1 else 0.1).timeout
		_check("드라이브 처리, %s 누르고 있으면 초점이 온 것으로 한 번만 정해진다" % way, got == [GameState.DISPOSAL_DESTROY] and not get_tree().paused, str(got))
	stage.queue_free()
	RunStore.path = RunStore.RUN_PATH
	await get_tree().process_frame

func _first_button(root: Node) -> Button:
	var all: Array = []
	_collect_buttons(root, all, "")
	return all[0]

func _skill_steps() -> int:
	var n: int = 0
	for k in GameState.skills:
		n += int(GameState.skills[k])
	return n

# 제목에서는 무엇이든 누르면 메뉴로 간다. 그 한 번의 입력이 메뉴의 단추까지 누르면 안 되고, 게임에서 돌아왔을 때는 메뉴부터 보여야 한다.
func _title_press_case() -> void:
	get_window().size = Vector2i(1280, 720)
	get_tree().current_scene = null
	RunStore.path = SMOKE_RUN
	SaveFile.erase(SMOKE_RUN)
	GameState.start_main_game()
	for how in ["Enter", "글자", "패드", "마우스", "손가락"]:
		GameState.title_passed = false
		SceneRouter.go(get_tree(), SceneRouter.TITLE)
		var title: Node = await _arrive(SceneRouter.TITLE)
		await get_tree().create_timer(0.2).timeout
		var all: Array = []
		_collect_buttons(title.get("buttons_box"), all, "")
		_check("%s: 제목에는 고를 단추가 없다" % how, all.is_empty() and title.get("_prompt") != null)
		await _tap(_key(KEY_SHIFT))
		_check("%s: 글자가 아닌 글쇠로는 넘어가지 않는다" % how, not GameState.title_passed)
		var mid := Vector2(640.0, 360.0)
		match how:
			"Enter":
				await _tap(_key(KEY_ENTER))
			"글자":
				await _tap(_key(KEY_J))
			"패드":
				var e := InputEventJoypadButton.new()
				e.button_index = JOY_BUTTON_A
				await _tap(e)
			"마우스":
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.position = mid
				await _tap(e)
			"손가락":
				# 엔진은 손가락 입력 뒤에 마우스 입력을 흉내 내어 한 번 더 보낸다
				var e := InputEventScreenTouch.new()
				e.position = mid
				await _tap(e)
				var m := InputEventMouseButton.new()
				m.button_index = MOUSE_BUTTON_LEFT
				m.position = mid
				await _tap(m)
		await get_tree().create_timer(0.9).timeout
		var on: Button = get_viewport().gui_get_focus_owner() as Button
		_check("%s: 메뉴로 넘어가고 첫 줄이 골라져 있다" % how, GameState.title_passed and get_tree().current_scene == title and int(title.get("state")) == 1 and on != null and on.text == "게임 시작", "" if on == null else on.text)
	SceneRouter.go(get_tree(), SceneRouter.TITLE)
	var again: Node = await _arrive(SceneRouter.TITLE)
	_check("돌아왔을 때는 메뉴부터 보인다", int(again.get("state")) == 1)
	get_tree().current_scene.queue_free()
	RunStore.path = RunStore.RUN_PATH

# 한국어, 일본어, 중국어의 화면 글에는 마침표를 찍지 않는다. 문장마다 줄이 바뀌고 말줄임표는 남는다. 다른 말은 그대로다.
func _full_stops_case() -> void:
	var stop := RegEx.create_from_string("。|(?<![.])[.](?![.0-9A-Za-z])")
	var pair: String = "프레스 내려놨습니다. 위에 서시면 올려 드릴게요."
	for code in ["ko", "ja", "zh_CN", "en"]:
		Loc.use(code)
		var left: Array = []
		for key in Loc._page("ko"):
			for row in Loc.t(key).split("\n"):
				if stop.search(row) != null:
					left.append(row)
		_check("%s: 마침표가 %s" % [code, "남아 있다" if code == "en" else "하나도 없다"], left.size() > 300 if code == "en" else left.is_empty(), "%d %s" % [left.size(), str(left.slice(0, 3))])
		if code == "en":
			continue
		var wide: String = UiKit.fold(pair, 24, 1200.0, 4, UiKit.SAY)
		_check("%s: 자리가 넉넉해도 문장마다 줄을 바꾼다" % code, wide.count("\n") == 1 and stop.search(wide) == null, wide.replace("\n", " | "))
		var tight: String = UiKit.fold(pair, 24, 1200.0, 1, UiKit.SAY)
		_check("%s: 한 줄에 둘 수밖에 없으면 사이를 넓게 띄운다" % code, tight.count("\n") == 0 and tight.contains("  "), tight)
	Loc.use("ko")
	_check("말줄임표와 소수점과 따옴표는 그대로 둔다", Loc.bare("아... 3.4초.") == "아... 3.4초" and Loc.bare("\"가.\" 나.") == "\"가\"\n나" and Loc.bare("가\n나.") == "가\n나")

# 첫 화면. 아래 방향키를 누르면 눈에 보이는 차례대로 한 줄씩 내려가고, 맨 아래의 작은 줄에서는 좌우로 옮겨 간다.
# 2026-12-27에 게임 시작에서 아래로 누르면 설정을 건너뛰고 맨 아래 줄의 오른쪽 칸으로 갔다.
func _lobby_order_case() -> void:
	get_window().size = Vector2i(1280, 720)
	get_tree().current_scene = null
	RunStore.path = SMOKE_RUN
	for how in ["처음 온 사람", "하던 판이 있는 사람", "끝까지 가 본 사람"]:
		GameState.start_main_game()
		GameState.playthrough_count = 1 if how == "끝까지 가 본 사람" else 0
		GameState.endings_seen = ["liberation"] if how == "끝까지 가 본 사람" else []
		SaveFile.erase(SMOKE_RUN)
		if how != "처음 온 사람":
			GameState.save_run()
		SceneRouter.go(get_tree(), SceneRouter.TITLE)
		var title: Node = await _arrive(SceneRouter.TITLE)
		await get_tree().create_timer(0.3).timeout
		var seen: Array = [get_viewport().gui_get_focus_owner()]
		while seen.size() < 12:
			await _tap(_key(KEY_DOWN))
			var now: Control = get_viewport().gui_get_focus_owner()
			if now == seen[0]:
				break
			seen.append(now)
		var words: Array = seen.map(func(b: Button) -> String: return b.text)
		var all: Array = []
		_collect_buttons(title, all, "")
		var ys: Dictionary = {}
		for b: Button in all:
			ys[roundi(b.global_position.y)] = true
		var falls: bool = true
		for i in range(1, seen.size()):
			falls = falls and (seen[i] as Button).global_position.y > (seen[i - 1] as Button).global_position.y
		_check("%s: 아래로 누르면 줄마다 한 번씩 차례로 내려간다" % how, falls and seen.size() == ys.size(), ", ".join(words))
		_check("%s: 작은 줄 바로 위에 설정이 있다" % how, "설정" in words and words.find("설정") < words.find("피드백 보내기"))
		(seen[-1] as Button).grab_focus()
		await _tap(_key(KEY_RIGHT))
		_check("%s: 작은 줄에서는 오른쪽 칸으로 옮겨 간다" % how, (get_viewport().gui_get_focus_owner() as Button).text == "언어 (Language)")
	get_tree().current_scene.queue_free()
	SaveFile.erase(SMOKE_RUN)
	RunStore.path = RunStore.RUN_PATH
	GameState.playthrough_count = 0
	GameState.endings_seen = []
	await get_tree().process_frame

# 메뉴의 아래쪽은 언어마다 길이가 다르다. 어느 말에서도 글쇠 안내가 작은 글 줄과 붙지 않고, 화면을 넘지 않는다.
func _lobby_langs_case() -> void:
	get_window().size = Vector2i(1280, 720)
	get_tree().current_scene = null
	RunStore.path = SMOKE_RUN
	GameState.start_main_game()
	GameState.playthrough_count = 1
	GameState.endings_seen = ["liberation"]
	GameState.save_run()
	for l: Array in Loc.ready_langs():
		Loc.use(str(l[0]))
		SceneRouter.go(get_tree(), SceneRouter.TITLE)
		var title: Node = await _arrive(SceneRouter.TITLE)
		await get_tree().create_timer(0.3).timeout
		_take_up("pad")   # 화면을 띄운 다음에 컨트롤러를 쥐어도 넘치지 않는다
		await get_tree().create_timer(0.1).timeout
		var span: Callable = func() -> float:
			var on: Array = [title.get("_hint"), title.get("_f11_hint")].filter(func(h: Control) -> bool: return h.visible)
			return on.map(func(h: UiHint) -> float: return h.global_position.x + h.natural_width()).max() - on.map(func(h: UiHint) -> float: return h.global_position.x).min()
		var far: float = span.call()
		_take_up("kb")
		await get_tree().create_timer(0.1).timeout
		var keys: Array = [title.get("_hint"), title.get("_f11_hint")].filter(func(h: Control) -> bool: return h.visible)
		var top: float = keys.map(func(h: Control) -> float: return h.global_position.y).min()
		var right: float = span.call()
		var all: Array = []
		_collect_buttons(title, all, "")
		var foot: float = all.map(func(b: Button) -> float: return b.global_position.y).max()
		var low: float = 0.0
		var big: float = 0.0
		for b: Button in all:
			if is_equal_approx(b.global_position.y, foot):
				low = maxf(low, foot + b.size.y * 0.5 + b.get_theme_font_size("font_size") * 0.6)
			else:
				big = maxf(big, b.global_position.y + b.size.y)
		var room: float = title.get("size").x - 60.0
		_check("%s: 작은 글 줄과 글쇠 안내가 떨어져 있다" % str(l[0]), top - low >= 8.0, "%.0f" % (top - low))
		_check("%s: 컨트롤러를 쥐어도 글쇠 안내가 화면을 넘지 않는다" % str(l[0]), far <= room, "%.0f/%.0f" % [far, room])
		_check("%s: 큰 글이 작은 글 줄을 덮지 않고, 글쇠 안내가 화면을 넘지 않는다" % str(l[0]), big <= foot + 1.0 and right <= room, "%.0f/%.0f, %.0f/%.0f" % [big, foot, right, room])
	Loc.use("ko")
	get_tree().current_scene.queue_free()
	SaveFile.erase(SMOKE_RUN)
	RunStore.path = RunStore.RUN_PATH
	GameState.playthrough_count = 0
	GameState.endings_seen = []
	await get_tree().process_frame

# 결말의 말은 어느 말에서나 끝까지 드러나고, 두 줄을 넘지 않고, 화면의 좌우 여백 안에 든다.
# 2026-12-27 까지 여덟 말에서 문장이 중간에 끊겼다. 드러낼 글자의 수를 한국어 원문의 길이로 세고 있었다.
func _ending_langs_case() -> void:
	get_window().size = Vector2i(1280, 720)
	var picks: Array = ["extract", "destroy", "conceal", "leave"]
	var ids: Array = ["extract_hi", "destroy_hi", "conceal_hi", "leave_hi", "extract_lo", "destroy_lo", "conceal_lo", "leave_lo", EndingResolver.ENDING_TRUTH]
	var n: int = 0
	for l: Array in Loc.ready_langs():
		Loc.use(str(l[0]))
		GameState.start_main_game()
		GameState.disposal_choice = str(picks[n % picks.size()])
		n += 1
		var end: Node = (load(SceneRouter.ENDING) as PackedScene).instantiate()
		add_child(end)
		end.set_process(false)
		await get_tree().process_frame
		var bad: Array = _ending_faults(end)
		for eid in ids:
			end.call("_take", EndingResolver.get_ending_lines(str(eid), true))
			bad.append_array(_ending_faults(end))
		for asked in [true, false]:
			end.call("_pick_choice", asked)
			bad.append_array(_ending_faults(end))
		_check("%s: 결말의 말이 끝까지 나오고 두 줄 안에 든다" % str(l[0]), bad.is_empty(), "%d개, %s" % [bad.size(), " / ".join(bad.slice(0, 3))])
		end.queue_free()
		await get_tree().process_frame
	Loc.use("ko")
	GameState.disposal_choice = ""
	BgmPlayer.stop()

func _ending_faults(end: Node) -> Array:
	var out: Array = []
	var say: Label = end.get("text_label")
	var who: Control = end.get("_speaker")
	var room: float = get_viewport().get_visible_rect().size.x - 128.0
	for k in (end.get("lines") as Array).size():
		var line: Dictionary = end.get("lines")[k]
		if bool(line.get("silent", false)) or str(line.get("text", "")) == "":
			continue
		end.set("line_idx", k)
		end.call("_start_line")
		end.set("revealed", 100000)
		end.set("t", 1.0)
		end.call("_process", 0.0)
		var all: int = say.get_total_character_count()
		var wide: float = say.get_combined_minimum_size().x + (who.get_combined_minimum_size().x + 12.0 if who.visible else 0.0)
		if (say.visible_characters >= 0 and say.visible_characters < all) or say.get_line_count() > 2 or wide > room:
			out.append("%d/%d자 %d줄 %.0f/%.0f %s" % [say.visible_characters, all, say.get_line_count(), wide, room, say.text.left(24)])
	return out

# VEIL 과 옛 VEIL 의 글씨는 말마다 다른 글꼴을 빌린다. 빌린 뒤에도 게임에 나오는 글자가 모두 그려지고, 둘이 서로 다른 글씨다.
func _voice_langs_case() -> void:
	for l: Array in Loc.ready_langs():
		Loc.use(str(l[0]))
		var lost: String = ""
		for body in ["요원이 정해 주세요. 어느 쪽이든 따를게요.", "그 드라이브, 저한테도 꼭 필요한 물건입니다. 내려놓고 가시죠, 요원.", "빨간 선 위로 올라가세요", "미등록 인원 1명 감지.\n출입 권한 없음."]:
			for ch in Loc.t(str(body)):
				if ch != "\n" and ch != "\u200b" and not (_drawn(UiKit.font(UiKit.SAY), ch) and _drawn(UiKit.font(UiKit.OLD), ch)):
					lost += ch
		var a: Font = UiKit.font(UiKit.SAY)
		var b: Font = UiKit.font(UiKit.OLD)
		var apart: bool = a.get_font_name() != b.get_font_name() or b.get_spacing(TextServer.SPACING_GLYPH) > 0
		_check("%s: 두 목소리의 글씨가 빠진 글자 없이 서로 다르다" % str(l[0]), lost == "" and apart, "빠진 글자 %s, %s/%s" % [lost, a.get_font_name(), b.get_font_name()])
	Loc.use("ko")

# 말의 빠르기와 크기(SayPace). 짧은 외침만 커지고, 물음표 방의 줄에 적은 말투(beat)는 어느 말로 옮겨도 문장 수가 맞고, 다 나온 글은 폭에 들어간다.
func _say_pace_case() -> void:
	const ROOM: float = 700.0
	var shout: SayPace = SayPace.of("들켰어요! 5초만 버티세요. 불 끕니다!", UiKit.SAID, 820.0, 2, UiKit.SAY)
	_check("짧은 외침은 커진다", shout.swells() and shout.drop > 0.0, "내림 %.1f" % shout.drop)
	_check("외치는 말도 금방 다 나온다", shout.total < 1.2, "%.2f초" % shout.total)
	var plain: SayPace = SayPace.of("경비가 소리를 들은 것 같아요. 이쪽으로 오니까 자리를 옮기세요.", UiKit.SAID, 820.0, 2, UiKit.SAY)
	_check("보통 말은 그대로다", not plain.swells() and plain.node(Color.WHITE) is Label, "%.2f초" % plain.total)
	# 색과 떨림
	var red: PackedInt32Array = HueWords.of("빨간 레이저는 피하세요. 보라색 배전함은 VEIL-1의 것입니다.")
	_check("색을 부르는 낱말과 첫 번째 VEIL의 이름에만 색을 입힌다", red.count(0) == 2 and red.count(1) == 9 and red.count(-1) == red.size() - 11 and HueWords.of("이쪽으로 오니까 피하세요").is_empty(), str(red))
	_check("외치는 말만 떨린다", shout._shaky and not plain._shaky and shout._jolt[0] > 0.0 and shout._jolt[-1] > 0.0 and shout._jolt[8] == 0.0)
	var was: bool = GameState.camera_shake_enabled
	GameState.camera_shake_enabled = false
	_check("화면 흔들림을 끄면 글씨도 떨지 않는다", not SayPace.of("들켰어요!", UiKit.SAID, 820.0, 2, UiKit.SAY)._shaky)
	GameState.camera_shake_enabled = was
	_check("작아지는 목소리는 외쳐도 커지지 않는다", not SayPace.of("쏘세요!", UiKit.BODY, 820.0, 2, UiKit.SAY, [], false).swells())
	# 말투마다 빠르기가 달라 보이는가. 보통 말은 읽는 속도(1초에 열두 글자)보다 조금 앞서 나오고, 말을 고르는 말은 그보다 천천히 나온다.
	const ONE: String = "이쪽으로 오니까 피하세요"
	var took: Dictionary = {}
	for how: String in ["", "quick", "slow", "firm", "loud"]:
		took[how] = SayPace.of(ONE, UiKit.SAID, 1200.0, 2, UiKit.SAY, [how])
	var rate: Callable = func(how: String) -> float: return float(ONE.length()) / maxf((took[how] as SayPace).total, 0.01)
	_check("보통 말은 읽는 속도보다 조금 앞서 나온다", rate.call("") > 20.0 and rate.call("") < 45.0, "1초에 %.0f자" % rate.call(""))
	_check("급한 말은 보통 말의 두 배로, 말을 고르는 말은 읽는 속도보다 천천히 나온다", rate.call("quick") > rate.call("") * 2.0 and rate.call("slow") < 14.0,
		"급하게 %.0f자, 고르며 %.0f자" % [rate.call("quick"), rate.call("slow")])
	for how: String in ["firm", "loud"]:
		var times: Dictionary = {}
		for t in (took[how] as SayPace)._at:
			times[snappedf(t, 0.001)] = true
		_check("%s: 낱말마다 끊어서 나온다" % how, times.size() == ONE.count(" ") + 1, "%d번에 나뉘어 %.2f초" % [times.size(), (took[how] as SayPace).total])
	var hall := StageHiddenArchive.new(null)
	for l: Array in Loc.ready_langs():
		Loc.use(str(l[0]))
		var out: PackedStringArray = PackedStringArray()
		for line: Dictionary in hall._first_record() + hall._second_record():
			var p: SayPace = SayPace.of(str(line["text"]), UiKit.SAID, ROOM, 0, UiKit.OLD, line.get("beat", []), true, 0.055 / float(Loc.pace()))
			var want: int = (line.get("beat", []) as Array).size()
			if want > 0 and SayPace._parts(Loc.t(str(line["text"]))).size() != want:
				out.append("문장 수 %s" % Loc.t(str(line["text"])))
			var on: Control = p.node(Color.WHITE)
			add_child(on)
			await get_tree().process_frame
			p.put(on, p.total + 0.01)
			var seen: int = (on as RichTextLabel).visible_characters if on is RichTextLabel else (on as Label).visible_characters
			if seen != -1 or on.size.x > ROOM + 4.0 or p.total > 7.0:
				out.append("%d자 %.0f폭 %.1f초 %s" % [seen, on.size.x, p.total, p.raw])
			on.queue_free()
		_check("%s: 물음표 방의 말투가 문장마다 맞고 폭에 들어간다" % str(l[0]), out.is_empty(), " | ".join(out))
	# 이야기가 나오는 장면에서 둘째 문장이나 그 뒤의 문장에 말투를 적은 줄은, 어느 말로 옮겨도 문장 수가 같아야 한다. 어긋나면 엉뚱한 문장이 느려진다.
	var story: Array = StageRivalMarks.talk_lines(4, false) + StageRivalMarks.talk_lines(4, true) + StageRivalMarks.talk_lines(5, false) + SentinelDirector.REVEAL
	for l: Array in Loc.ready_langs():
		Loc.use(str(l[0]))
		var off: PackedStringArray = PackedStringArray()
		for line: Dictionary in story:
			var want: int = SayPace._parts(str(line["text"])).size() if (line.get("beat", []) as Array).size() > 1 else 0
			var got: int = SayPace._parts(Loc.t(str(line["text"]))).size()
			var p: SayPace = SayPace.of(str(line["text"]), UiKit.SAID, ROOM, 0, UiKit.SAY, line.get("beat", []), true, 0.045 / float(Loc.pace()))
			if (want > 0 and got != want) or p.total > 8.0:
				off.append("%d/%d문장 %.1f초 %s" % [got, want, p.total, Loc.t(str(line["text"])).replace("\n", " ")])
		_check("%s: 이야기 장면의 말투가 문장마다 맞다" % str(l[0]), off.is_empty(), " | ".join(off))
		# 최종 보스의 마지막 장면에서 옛 VEIL 이 하는 말은 정해 둔 시간이 지나면 사라진다. 그 전에 다 나오고 읽을 틈이 남아야 한다.
		var short: PackedStringArray = PackedStringArray()
		for w: Array in FinalClose.WORDS:
			var v := FinalVoice.new()
			add_child(v)
			v.pace = FinalClose.SLOWLY.y if w == FinalClose.WORDS[-1] else FinalClose.SLOWLY.x
			v.say(str(w[1]), Vector2(600.0, 392.0), 1, 500.0, float(w[2]))
			var out_at: float = 0.0
			for g in v._glyphs:
				out_at = maxf(out_at, -g.age)
			if out_at > float(w[2]) - 1.2:
				short.append("%.1f/%.1f초 %s" % [out_at, float(w[2]), Loc.t(str(w[1])).replace("\n", " ")])
			v.free()
		_check("%s: 옛 VEIL 의 말은 다 나온 다음에도 읽을 틈이 남는다" % str(l[0]), short.is_empty(), " | ".join(short))
	Loc.use("ko")
	hall.free()

# 바닥이 화면 끝에 가까운 방(중간 보스)의 자막은 바닥 선 아래에 든다. 위로 올라오면 바닥에 선 요원의 다리를 가린다.
func _talk_low_case() -> void:
	const FLOOR: float = 668.0         # 1280x720 화면에서 그 방의 바닥 선
	const LINES: Array = ["SENTINEL은 요원을 따라옵니다. 이 구멍 위로 유인해 주세요. 증기로 떨어뜨리겠습니다.",
		"저 배전함을 쏘면 구멍에서 증기가 한 번 크게 터집니다. SENTINEL이 그 위에 왔을 때 쏘세요.",
		"증기 구멍 옆 배전함에 손을 대세요. 그러면 제가 증기를 쓸 수 있습니다.",
		"몸통 양쪽에 빨간불이 켜지면 곧 공격합니다. 먼저 피하고 쏘세요.", "바닥에 떨어졌습니다! 지금 쏘세요!",
		"VEIL-1이 저 케이블로 제 자리에 들어오려고 해요. 쏴서 끊어 주세요!"]
	get_window().size = Vector2i(1280, 720)
	for l: Array in Loc.ready_langs():
		Loc.use(str(l[0]))
		var out: PackedStringArray = PackedStringArray()
		for body: String in LINES:
			var box: TalkBox = TalkBox.bottom()
			box.floor_y = func() -> float: return FLOOR
			add_child(box)
			var t: TalkLine = box.say("VEIL", Loc.t(body), 1.0)
			await get_tree().process_frame
			await get_tree().process_frame
			var r: Rect2 = t.get_global_rect()
			if r.position.y < FLOOR - 10.0 or r.end.y > 720.0 or r.position.x < 20.0 or r.end.x > 1260.0:
				out.append("%d~%d, %d~%d %s" % [r.position.y, r.end.y, r.position.x, r.end.x, Loc.t(body).left(24)])
			box.queue_free()
		_check("%s: 바닥이 낮은 방의 자막은 바닥 선 아래에 든다" % str(l[0]), out.is_empty(), " / ".join(out))
	Loc.use("ko")

func _drawn(f: Font, ch: String) -> bool:
	return f.has_char(ch.unicode_at(0)) or f.fallbacks.any(func(g: Font) -> bool: return _drawn(g, ch))

func _take_up(kind: String) -> void:
	GameState.last_input_kind = kind
	GameState.input_kind_changed.emit(kind)

# ㉖ 기록 재진입 창. 막을 고르면 하던 판이 그 자리에서 지워지므로, 창을 연 손이 막까지 고르면 안 된다.
const SMOKE_PAGES: String = "user://smoke_palimpsest.cfg"

func _reentry_hands_case() -> void:
	get_window().size = Vector2i(1280, 720)
	get_tree().current_scene = null
	RunStore.path = SMOKE_RUN
	PalimpsestStore.path = SMOKE_PAGES
	for how in ["마우스로", "Enter 로"]:
		GameState.start_main_game()
		GameState.playthrough_count = 1
		var cf := ConfigFile.new()
		cf.set_value("meta", "version", RunStore.RUN_VERSION)
		for act in GameState.ACTS.size():
			RunStore.store_run_state(cf, "act%d" % act)
		cf.save(SMOKE_PAGES)
		GameState.save_run()
		SceneRouter.go(get_tree(), SceneRouter.TITLE)
		var title: Node = await _arrive(SceneRouter.TITLE)
		await get_tree().create_timer(0.3).timeout
		var all: Array = []
		_collect_buttons(title, all, "")
		var open: Button = all.filter(func(b: Button) -> bool: return b.text == "막 선택")[0]
		open.grab_focus()
		for again in 2:
			if how == "마우스로":
				await _click(open.get_global_rect().get_center())
			else:
				await _tap(_key(KEY_ENTER))
		_check("%s 두 번 눌러도 막이 골라지지 않는다" % how, GameState.has_run() and not GameState.reentry_run, "하던 판 %s" % GameState.has_run())
		if GameState.reentry_run:
			await _arrive(SceneRouter.BRIEFING)
			continue
		var layers: Array = title.get_children().filter(func(n: Node) -> bool: return n is CanvasLayer and (n as CanvasLayer).layer == 42)
		_check("창은 하나만 열린다", layers.size() == 1, "%d개" % layers.size())
		await get_tree().create_timer(1.2).timeout
		await _tap(_key(KEY_ENTER))
		_check("1초 뒤의 Enter 는 고른다", GameState.reentry_run and not GameState.has_run())
		await _arrive(SceneRouter.BRIEFING)
	get_tree().current_scene.queue_free()
	SaveFile.erase(SMOKE_PAGES)
	PalimpsestStore.path = PalimpsestStore.PALIMPSEST_PATH
	RunStore.path = RunStore.RUN_PATH
	GameState.playthrough_count = 0
	await get_tree().process_frame

# 드라이브 앞의 기록. 마지막 싸움을 이긴 판이 끝까지 가면 남고, 그리로 들어가면 복도를 걷지 않고 처리부터 고른다. 쓰러져도 마지막 싸움으로 돌아가지 않는다.
func _drive_door_case() -> void:
	get_tree().current_scene = null
	RunStore.path = SMOKE_RUN
	PalimpsestStore.path = SMOKE_PAGES
	SaveFile.erase(SMOKE_PAGES)
	GameState.start_main_game()
	GameState.playthrough_count = 1
	GameState.current_stage = 14
	for k in 14:
		GameState.route_history.append("route_%d" % k)
	GameState.current_route_id = "route_core_recovery"
	GameState.hold(["gun", "train"], 1)
	GameState.hold(["steam", "spark", "weight"], 2)
	GameState.core_tunnel_live = true
	SceneRouter.go(get_tree(), SceneRouter.CORE_TUNNEL)
	var hall: Node = await _arrive(SceneRouter.CORE_TUNNEL)
	await get_tree().create_timer(0.5).timeout
	_check("처음 온 판은 복도를 걷는다", str(hall.get("_phase")) in ["fade_in", "walk"], str(hall.get("_phase")))
	_check("끝까지 가지 않은 판의 자리는 고를 수 없다", GameState.get_act_snapshot_summary(PalimpsestStore.DRIVE).is_empty())
	GameState.promote_act_snapshots()
	var kept: Dictionary = GameState.get_act_snapshot_summary(PalimpsestStore.DRIVE).get("held", {})
	_check("끝까지 간 판은 드라이브 앞이 남고, 맡긴 장치도 함께 남는다", kept == GameState.held, str(kept))
	GameState.start_main_game()
	var layer := CanvasLayer.new()
	add_child(layer)
	ReentryOverlay.pick(layer, PalimpsestStore.DRIVE)
	hall = await _arrive(SceneRouter.CORE_TUNNEL)
	await get_tree().create_timer(0.3, true, false, true).timeout
	var asks: Array = hall.get_children().filter(func(n: Node) -> bool: return n is CanvasLayer and (n as CanvasLayer).layer == 42)
	_check("드라이브 앞으로 들어가면 곧바로 처리를 고른다", asks.size() == 1 and GameState.current_stage == 14 and GameState.device_marks() == [1, 1, 2, 2, 2],
		"창 %d개, 단계 %d, 장치 %s" % [asks.size(), GameState.current_stage, GameState.device_marks()])
	hall.call("_on_live_choice_picked", GameState.DISPOSAL_DESTROY)
	await _arrive(SceneRouter.BRIEFING)
	_check("고른 처리로 나가는 길이 이어진다", GameState.disposal_choice == GameState.DISPOSAL_DESTROY and not GameState.core_tunnel_live)
	GameState.current_route_id = "route_escape_destroy"
	GameState.register_death()
	_check("나가다가 쓰러지면 나가는 길부터 다시 한다", GameState.death_restart_in_place and GameState.current_stage == 14, "단계 %d" % GameState.current_stage)
	GameState.save_run()
	GameState.reset()
	GameState.continue_run()
	GameState.register_death()
	_check("껐다가 이어 해도 같다", GameState.reentry_run and GameState.death_restart_in_place and GameState.current_stage == 14, "단계 %d" % GameState.current_stage)
	GameState.reentry_act = -1
	GameState.register_death()
	_check("여느 판도 나가는 길에서는 그 자리부터 다시 한다", GameState.death_restart_in_place and GameState.current_stage == 14, "단계 %d" % GameState.current_stage)
	GameState.current_route_id = "route_relay_station"
	GameState.register_death()
	_check("나가는 길이 아니면 막의 처음부터 다시 한다", not GameState.death_restart_in_place and GameState.current_stage == GameState.act_start_stage(4), "단계 %d" % GameState.current_stage)
	# 결말 표에서 본 결말을 다시 본다. 다 보면 표로 돌아오고, 하던 판과 센 것이 그대로이다.
	GameState.start_main_game()
	GameState.save_run()
	var seen: Array = GameState.endings_seen.duplicate()
	var runs: int = GameState.playthrough_count
	GameState.endings_seen.assign(["leave_lo"])
	SceneRouter.go(get_tree(), SceneRouter.TITLE)
	EndingBook.show(await _arrive(SceneRouter.TITLE))
	await get_tree().create_timer(0.6).timeout
	var cells: Array = get_tree().current_scene.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return b.has_meta("ending"))
	_check("표에는 본 결말만 누를 수 있다", cells.map(func(b: Node) -> String: return str(b.get_meta("ending"))) == ["leave_lo"], str(cells.size()))
	(cells[0] as Button).pressed.emit()
	var end: Node = await _arrive(SceneRouter.ENDING)
	_check("표에서 고르면 그 결말이 나온다", str(end.get("ending_id")) == "leave_lo", str(end.get("ending_id")))
	end.call("_on_sequence_done")
	end.call("_goto_credits")
	var home: Node = await _arrive(SceneRouter.TITLE)
	_check("다 보면 표로 돌아온다", home.get_children().any(func(n: Node) -> bool: return n is CanvasLayer and (n as CanvasLayer).layer == 43) and not EndingBook.back)
	_check("다시 본 것은 세지 않고, 하던 판도 남는다", GameState.playthrough_count == runs and GameState.endings_seen == ["leave_lo"] and GameState.has_run())
	GameState.endings_seen.assign(seen)
	GameState.clear_run()
	get_tree().current_scene.queue_free()
	SaveFile.erase(SMOKE_PAGES)
	PalimpsestStore.path = PalimpsestStore.PALIMPSEST_PATH
	RunStore.path = RunStore.RUN_PATH
	GameState.playthrough_count = 0
	await get_tree().process_frame

# ㉗ 멈춤 메뉴를 연 사이에 흘러가는 것. 엔진을 여덟 배로 돌려 실제 1초에 8초를 본다.
func _pause_holds_case() -> void:
	RunStore.path = SMOKE_RUN
	# 출구에 닿은 방. 레벨이 오를 만큼 모아 두어 카드까지 본다.
	var stage: Node = await _hold_at("route_back_alley", 0)
	GameState.player_level = 1
	GameState.player_xp = GameState.xp_to_next()
	stage.set("goal_reached", true)
	(stage.get("stage_clear") as Object).call("_trigger_stage_clear")
	await _sit(0.3)
	_check("출구에 닿고 멈추면 방이 그대로 있다", stage.get("levelup_overlay") == null and GameState.current_stage == 0, "단계 %d" % GameState.current_stage)
	await _go_on(6.0)
	_check("계속하면 레벨업 카드가 뜬다", stage.get("levelup_overlay") != null)
	get_tree().paused = false
	stage.queue_free()
	# 보스의 등장
	stage = await _hold_at("route_lab", 8)
	var sd: Object = stage.get("sentinel_director")
	await _sit(1.0, 26.0)
	_check("보스의 등장이 멈춘 자리에 있다", sd.get("_boss_intro_active"))
	var eye: Camera2D = (stage as Stage).camera
	var far: float = eye.get_screen_center_position().distance_to((sd.get("boss") as Node2D).global_position)
	_check("등장하는 동안 카메라가 보스를 비춘다", eye.top_level and far < 80.0, "보스까지 %.0f" % far)
	_check("등장하는 동안 보석을 감춘다", get_tree().get_nodes_in_group("exp_orb").all(func(n: Node) -> bool: return not (n as CanvasItem).visible))
	await _go_on(26.0)
	_check("계속하면 등장이 끝난다", not sd.get("_boss_intro_active"))
	_check("등장이 끝나면 카메라가 요원에게 돌아온다", not eye.top_level and eye.position_smoothing_enabled)
	_check("등장이 끝나면 보석이 다시 보인다", get_tree().get_nodes_in_group("exp_orb").all(func(n: Node) -> bool: return (n as CanvasItem).visible))
	_check("등장이 끝나면 자막이 제자리로 돌아온다", (stage as Stage).subtitles._talk_layer.layer == 20 and not (stage as Stage).subtitles._talk.in_band)
	# 보스가 쓰러진 뒤의 대화
	sd.call("_on_boss_killed", Vector2(900.0, 600.0))
	await _sit(0.5)
	_check("쓰러진 뒤의 대화가 멈춤 메뉴 밑에서 열리지 않는다", StoryDialogue.active == null)
	await _go_on(2.0)
	_check("계속하면 대화가 열린다", StoryDialogue.active != null)
	get_tree().paused = false
	stage.queue_free()
	# 라이벌이 체력을 잠그기 직전, 세계가 느려지는 1초
	stage = await _hold_at("route_pump_station", 9)
	Engine.time_scale = 1.0
	stage.call("_play_rival_talk", 4, 0)
	for step in ["멈춘 동안에는 체력을 잠그는 장면이 메뉴 밑에서 열리지 않는다", "메뉴를 닫으면 그 장면이 처음부터 열린다"]:
		await get_tree().create_timer(0.2, true, false, true).timeout
		await _tap(_key(KEY_ESCAPE))
		await get_tree().create_timer(1.4, true, false, true).timeout
		var menu: bool = stage.get("pause_overlay") != null
		_check(step, menu == (StoryDialogue.active == null), "메뉴 %s, 장면 %s" % [menu, StoryDialogue.active != null])
	_check("닫을 때 한 번만 눌러도 메뉴가 닫힌다", stage.get("pause_overlay") == null)
	get_tree().paused = false
	stage.queue_free()
	# ??? 방의 마지막 말
	stage = await _hold_at("route_hidden", 6)
	var room: Object = stage.get("archive")
	room.set("archive_term1_done", true)
	room.set("archive_active_term", "term_2")
	room.call("_on_archive_finished")
	await _sit(2.0)
	_check("마지막 말에서 멈추면 문이 열리지 않는다", not room.get("door_open"))
	await _go_on(16.0)
	_check("계속하면 문이 열리고, 들어가기 전에는 방이 끝나지 않는다", room.get("door_open") and not GameState.truth_seen)
	Engine.time_scale = 1.0
	stage.queue_free()
	if get_tree().current_scene != null:
		get_tree().current_scene.queue_free()
	RunStore.path = RunStore.RUN_PATH
	await get_tree().process_frame
	# 앞으로 더할 타이머까지 잡는다. 멈춰도 흘러야 하는 것은 둘째 값에 true 를 적는다.
	var loose: PackedStringArray = []
	var files: PackedStringArray = ["res://scripts/Stage.gd", "res://scripts/Tutorial.gd"]
	for dir in ["res://scripts/stage/", "res://scripts/boss/", "res://scripts/enemy/"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				files.append(dir + f)
	for f in files:
		var lines: PackedStringArray = FileAccess.get_file_as_string(f).split("\n")
		for i in lines.size():
			if lines[i].contains("create_timer(") and not lines[i].contains(", false)") and not lines[i].contains(", false, ") and not lines[i].contains(", true, "):
				loose.append("%s:%d" % [f.get_file(), i + 1])
	_check("방에서 쓰는 타이머는 멈추면 선다", files.size() > 20 and loose.is_empty(), ", ".join(loose))

# ??? 방의 기록과 문. 기록 창과 다시 보기는 진짜 글쇠로 누르고, 걸어가는 것은 자리를 옮겨서 대신한다.
func _archive_room_case() -> void:
	RunStore.path = SMOKE_RUN
	var past: int = GameState.hidden_visit_count
	GameState.hidden_visit_count = 0
	GameState.replaying = false
	# 처음 온 사람
	var stage: Stage = await _hold_at("route_hidden", 6) as Stage
	var room: StageHiddenArchive = stage.archive
	var pane: ArchiveOverlay = stage.get_node("ArchiveOverlay") as ArchiveOverlay
	var keys: Dictionary = room._keys
	await _stand(stage, StageHiddenArchive.SPOTS[0])
	await get_tree().create_timer(6.0).timeout
	while not pane.typing:
		await get_tree().process_frame
	var at: int = pane.line_idx
	var ground: float = stage.player.global_position.y
	await _tap(_key(KEY_SPACE))
	_check("스페이스를 누르면 나오던 줄이 다 나온다", pane.playing and room._record == "first" and at > 0 and pane.line_idx == at and not pane.typing and pane._next.visible)
	await _tap(_key(KEY_SPACE))
	_check("한 번 더 누르면 다음 줄로 간다", pane.playing and pane.line_idx == at + 1, "%d에서 %d" % [at, pane.line_idx])
	await get_tree().create_timer(0.4).timeout
	_check("말을 넘기는 동안 요원은 뛰지 않는다", absf(stage.player.global_position.y - ground) < 1.0 and stage.player.is_on_floor())
	_check("기록이 나오는 동안에는 다시 보기가 뜨지 않는다", not (keys["term_1"] as Control).visible)
	await _sit(0.5)
	at = pane.line_idx
	await get_tree().create_timer(6.0).timeout
	_check("멈춘 동안 기록도 서 있다", pane.playing and pane.line_idx == at)
	await _go_on(0.2)
	_check("첫 기록이 끝까지 나온다", await _record_ends(pane))
	_check("끝나면 다시 보기가 뜬다", (keys["term_1"] as Control).visible and room.archive_term1_done)
	var seat: Rect2 = (keys["term_1"] as Control).get_global_rect()
	_check("다시 보기는 단말기 바로 위에 있다", absf(seat.get_center().x - StageHiddenArchive.SPOTS[0]) < 2.0 and seat.end.y < stage.GROUND_Y - 200.0 and seat.end.y > stage.GROUND_Y - 260.0, str(seat))
	await get_tree().create_timer(0.6).timeout
	await _tap(_key(KEY_S))
	_check("다시 보기는 그 기록을 처음부터 튼다", pane.playing and pane.line_idx <= 0 and room._record == "first")
	await get_tree().create_timer(3.0).timeout
	var hint: Rect2 = pane._next.get_global_rect()
	_check("다음 안내는 기록 창을 가리지 않고 화면 안에 있다", not hint.intersects(pane.panel.get_global_rect()) and get_viewport().get_visible_rect().encloses(hint), str(hint))
	var lines: Array = await _hold_space(pane)
	_check("누르고 있으면 줄이 하나도 빠지지 않고 빠르게 지나간다", lines == range(lines[0], 10) and not pane.playing, str(lines))
	await get_tree().create_timer(1.0).timeout
	_check("다 넘기면 바로 닫히고, 누른 김에 다시 틀지 않는다", not pane.playing and not pane.panel.visible and (keys["term_1"] as Control).visible)
	_check("다시 봐도 두 번째 단말기는 한 번만 켜진다", stage.get_children().filter(func(n: Node) -> bool: return str(n.name).contains("Screen_term_2")).size() == 1)
	await _stand(stage, StageHiddenArchive.SPOTS[1])
	_check("두 번째 기록은 다가서면 나온다", pane.playing and room._record == "second" and pane._next.visible)
	await _stand(stage, StageHiddenArchive.DOOR)
	_check("기록이 끝나기 전에는 문으로 나갈 수 없다", not stage.goal_reached and not room.door_open)
	await _stand(stage, StageHiddenArchive.SPOTS[1])
	_check("두 번째 기록이 끝까지 나온다", await _record_ends(pane))
	await get_tree().create_timer(6.0).timeout
	_check("VEIL 이 말하는 동안에는 문도 다시 보기도 기다린다", room.archive_active_term == "veil_self" and not room.door_open and not (keys["term_2"] as Control).visible)
	var away: bool = false
	for i in 400:
		away = away or stage.camera.top_level
		if room.door_open and room.archive_active_term == "" and not stage.camera.top_level:
			break
		await get_tree().process_frame
	_check("마지막 줄에서 문이 열리고, 카메라가 그 문을 보여 주고 돌아온다", room.door_open and away and not stage.camera.top_level and stage.camera.position_smoothing_enabled)
	_check("문이 열려도 방은 저절로 끝나지 않는다", not stage.goal_reached and not GameState.truth_seen)
	await get_tree().create_timer(0.6).timeout
	await _tap(_key(KEY_S))
	_check("문이 열린 다음에도 두 번째 기록을 다시 본다", pane.playing and room._record == "second" and pane._next.visible)
	await _sit(2.0, 3.0)
	await _go_on(0.6)
	await _hold_space(pane)
	await get_tree().create_timer(4.0).timeout
	_check("다시 본 뒤에 VEIL 이 같은 말을 되풀이하지 않는다", not pane.playing and room.archive_active_term == "")
	var step: int = GameState.current_stage
	await _tap(_key(KEY_S))
	await _stand(stage, StageHiddenArchive.DOOR)
	_check("문으로 들어가면 나오던 기록이 닫힌다", stage.goal_reached and not pane.playing and not pane.panel.visible)
	await get_tree().create_timer(8.0).timeout
	_check("문으로 들어가면 진실을 본 것으로 한 번만 센다", GameState.truth_seen and GameState.hidden_visit_count == 1 and GameState.current_stage == step + 1, "횟수 %d, 단계 %d" % [GameState.hidden_visit_count, GameState.current_stage])
	await _leave_archive(stage)
	# 다시 온 사람. 첫 단말기가 편지를 먼저 보여 주고, 다시 볼 때마다 첫 기록과 번갈아 나온다
	stage = await _hold_at("route_hidden", 6) as Stage
	room = stage.archive
	pane = stage.get_node("ArchiveOverlay") as ArchiveOverlay
	await _stand(stage, StageHiddenArchive.SPOTS[0])
	_check("두 번째로 온 사람은 편지를 처음 본다", room._record == "letter")
	_check("편지가 끝까지 나온다", await _record_ends(pane))
	var turns: Array = []
	for i in 3:
		await get_tree().create_timer(0.6).timeout
		await _tap(_key(KEY_S))
		turns.append(room._record if pane.playing else "")
		await _hold_space(pane)
	_check("다시 볼 때마다 첫 기록과 편지가 번갈아 나온다", turns == ["first", "letter", "first"], str(turns))
	await _stand(stage, StageHiddenArchive.SPOTS[1])
	await _hold_space(pane)
	_check("빨리 넘겨도 다 본 것과 똑같이 이어진다", room.archive_active_term == "veil_self")
	await get_tree().create_timer(2.2).timeout
	hint = pane._next.get_global_rect()
	_check("VEIL 이 말하는 동안에도 넘기는 안내가 화면 안에 있다", pane._next.visible and get_viewport().get_visible_rect().encloses(hint), str(hint))
	var told: TalkLine = stage.subtitles._told.get("line") as TalkLine
	await _tap(_key(KEY_SPACE))
	await _tap(_key(KEY_SPACE))
	await get_tree().create_timer(0.3).timeout
	_check("VEIL 의 말도 스페이스로 넘긴다", stage.subtitles._told.get("line") != told)
	await _stand(stage, StageHiddenArchive.DOOR)
	await get_tree().create_timer(20.0).timeout
	_check("문 앞에 서 있던 사람을 저절로 끌고 가지 않는다", room.door_open and not stage.goal_reached)
	Input.action_press("move_right")
	await get_tree().create_timer(0.5).timeout
	Input.action_release("move_right")
	_check("걸으려고 하면 들어간다", stage.goal_reached)
	await get_tree().create_timer(8.0).timeout
	_check("두 번째로 온 것도 한 번만 센다", GameState.hidden_visit_count == 2, "횟수 %d" % GameState.hidden_visit_count)
	await _leave_archive(stage)
	GameState.hidden_visit_count = past
	RunStore.path = RunStore.RUN_PATH

func _stand(stage: Stage, x: float) -> void:
	stage.player.global_position.x = x
	stage.player.reset_physics_interpolation()
	await get_tree().create_timer(0.5).timeout

# 기록이 끝날 때까지 스페이스를 누르고 있는다. 그동안 지나간 줄의 차례를 준다.
func _hold_space(pane: ArchiveOverlay) -> Array:
	var down: InputEventKey = _key(KEY_SPACE)
	down.pressed = true
	Input.parse_input_event(down)
	var seen: Array = []
	for i in 900:
		await get_tree().process_frame
		if not pane.playing:
			break
		if pane.line_idx >= 0 and not seen.has(pane.line_idx):
			seen.append(pane.line_idx)
	var up: InputEventKey = _key(KEY_SPACE)
	up.pressed = false
	Input.parse_input_event(up)
	await get_tree().process_frame
	return seen

func _record_ends(pane: ArchiveOverlay) -> bool:
	for i in 1200:
		if not pane.playing:
			return true
		await get_tree().process_frame
	return false

func _leave_archive(stage: Stage) -> void:
	Engine.time_scale = 1.0
	stage.queue_free()
	if get_tree().current_scene != null:
		get_tree().current_scene.queue_free()
	await get_tree().process_frame

func _hold_at(route_id: String, stage_idx: int) -> Node:
	Engine.time_scale = 1.0
	get_tree().current_scene = null
	var stage: Node = await _boot(route_id, stage_idx)
	Engine.time_scale = 8.0
	return stage

# 조금 지난 뒤 ESC 로 멈추고 오래 기다린다.
func _sit(before: float, secs: float = 12.0) -> void:
	await get_tree().create_timer(before).timeout
	await _tap(_key(KEY_ESCAPE))
	_check("ESC 로 멈췄다", get_tree().paused)
	await get_tree().create_timer(secs).timeout

# ESC 로 다시 이어 간다.
func _go_on(secs: float) -> void:
	await _tap(_key(KEY_ESCAPE))
	await get_tree().create_timer(secs).timeout

# ㉘ 장면 대화의 길게 누르기. 전투 도중에 열리는 대화가 많아 사격 키가 눌린 채일 때가 흔하다.
func _held_skip_case() -> void:
	var stage: Node = await _boot("route_back_alley", 0)
	for key in [_key(KEY_J), _key(KEY_SPACE)]:
		var down: InputEventKey = (key as InputEventKey).duplicate()
		down.pressed = true
		Input.parse_input_event(down)
		await get_tree().create_timer(0.3).timeout
		(stage.get("subtitles") as Object).call("_play_story_dialogue", [{"who": "rival", "text": "첫째 줄."}, {"who": "veil", "text": "둘째 줄."}, {"who": "rival", "text": "셋째 줄."}, {"who": "veil", "text": "넷째 줄."}])
		await get_tree().create_timer(2.0).timeout
		_check("%s 를 누른 채 열린 대화가 남아 있다" % (key as InputEventKey).as_text(), StoryDialogue.active != null)
		await _tap(key)
		_check("다시 누르면 다음으로 넘어간다", StoryDialogue.active != null and int(StoryDialogue.active.get("_idx")) == 1)
		Input.parse_input_event(down)
		var seen: Array = []
		for i in 180:
			await get_tree().process_frame
			if StoryDialogue.active == null:
				break
			if not seen.has(int(StoryDialogue.active.get("_idx"))):
				seen.append(int(StoryDialogue.active.get("_idx")))
		_check("뗐다가 누르고 있으면 줄이 하나씩 빠르게 지나가고 끝난다", seen == [1, 2, 3] and StoryDialogue.active == null and not get_tree().paused, str(seen))
		await _tap(key)
	stage.queue_free()
	await get_tree().process_frame

# ㉙ 첫 완주에만 나오는 기록 화면. 크레딧을 끝까지 본 사람에게 보여야 한다.
func _stinger_case() -> void:
	RunStore.path = SMOKE_RUN
	get_tree().current_scene = null
	GameState.start_main_game()
	GameState.playthrough_count = 1
	GameState.observer_stinger_seen = false
	SceneRouter.go(get_tree(), SceneRouter.CREDITS)
	var page: Node = await _arrive(SceneRouter.CREDITS)
	await get_tree().process_frame
	page.set("_scroll_y", float(page.get("_content_height")) + 200.0)
	Engine.time_scale = 8.0
	var shown: float = 0.0
	var clock: SceneTreeTimer = get_tree().create_timer(16.0)
	while clock.time_left > 0.0 and not page.get("_menu_shown"):
		await get_tree().process_frame
		if page.get("_stinger_label") != null:
			shown += get_process_delta_time()
	Engine.time_scale = 1.0
	_check("기록 화면을 읽을 시간이 있다", shown > 6.0, "%.2f초" % shown)
	_check("그다음에 메뉴가 뜬다", page.get("_menu_shown") and GameState.observer_stinger_seen)
	page.queue_free()
	GameState.playthrough_count = 0
	GameState.observer_stinger_seen = false
	RunStore.path = RunStore.RUN_PATH
	await get_tree().process_frame

# 드라이브를 뽑는 장면(DriveReveal). 드라이브에 VEIL 이 들었다는 것을 글이 아니라 손으로 겪는다. 새로 눌러야 뽑히고, 떼면 되돌아가고,
# 뽑히는 순간 VEIL 이 말을 하다 꺼진다. 드라이브의 빛이 먼저 돌아오고, 한 번 누를 때마다 말이 한 줄씩 넘어가 고르는 화면에 닿는다.
func _drive_pull_case() -> void:
	GameState.start_main_game()
	GameState.core_tunnel_live = true
	var press := func(code: Key, down: bool) -> void:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
	var key := func(down: bool) -> void: press.call(KEY_SPACE, down)
	var wait := func(ok: Callable, most: float) -> bool:
		var t: float = 0.0
		while not ok.call() and t < most:
			await get_tree().process_frame
			t += get_process_delta_time()
		return ok.call()
	var hall: CoreTunnel = null
	var show: DriveReveal = null
	# W 로 걸어오면서 스페이스를 미리 누른 사람과, 위쪽 화살표로 걸어와 그대로 누르고 있는 사람. 앞의 손은 세고 뒤의 손은 세지 않는다.
	# 안내대로 누르고 있는데 아무 일도 없으면 고장 난 것으로 보인다(2027-01-01 웹에서 해 보고 알았다)
	for early: bool in [true, false]:
		hall = (load(SceneRouter.CORE_TUNNEL) as PackedScene).instantiate()
		add_child(hall)
		await get_tree().process_frame
		show = hall._reveal
		hall.player_z = CoreTunnel.WITNESS_Z - 1.0
		hall._phase = "walk"
		press.call(KEY_W if early else KEY_UP, true)
		if early:
			key.call(true)
		var came: bool = await wait.call(func() -> bool: return show.part != "", 8.0)
		_check("받침 앞에 서면 드라이브를 찾았다고 말한다", came and await wait.call(func() -> bool: return show.part in ["ask", "pull"], 8.0), show.part)
		await get_tree().create_timer(1.1).timeout
		if early:
			_check("미리 누르고 있던 스페이스는 안내가 뜨면 그대로 뽑는다", show._p > 0.1, "%.2f" % show._p)
			key.call(false)
			press.call(KEY_W, false)
			hall.queue_free()
			await get_tree().process_frame
		else:
			_check("걷느라 누르고 있던 키로는 뽑히지 않는다", show._p <= 0.0, "%.2f" % show._p)
			press.call(KEY_UP, false)
	await get_tree().create_timer(0.1).timeout
	# 글을 넘기려고 짧게 누른 손은 아무것도 움직이지 않는다
	key.call(true)
	await get_tree().create_timer(0.2).timeout
	key.call(false)
	await get_tree().create_timer(0.5).timeout
	_check("짧게 누르면 손도 말도 나오지 않는다", show.end.grab <= 0.0 and show.end.up <= 0.0 and show._cut_line == null and show.part != "pull", "손 %.2f, %s" % [show.end.grab, show.part])
	# 손이 나온 다음에 바로 떼어도 되돌아가지 않고 끝까지 간다(2027-01-02 사용자 "중간에 떼버렸을 때 연출이 확 깨버리는 문제")
	key.call(true)
	await wait.call(func() -> bool: return show.end.grab > 0.25, 3.0)
	key.call(false)
	var least: float = 0.0
	var back: float = 0.0
	var spoke: bool = false
	var ran: float = 0.0
	while show.part != "dark" and ran < 4.0:
		var now: float = show.end.grab + show.end.up + show._heard
		back = maxf(back, least - now)
		least = maxf(least, now)
		spoke = spoke or (show._cut_line != null and show._heard > 0.0)
		await get_tree().process_frame
		ran += get_process_delta_time()
	_check("손을 떼도 손과 드라이브와 말이 되돌아가지 않는다", back <= 0.001 and least > 0.0, "되돌아간 만큼 %.3f" % back)
	_check("당기는 동안 VEIL 이 말을 하고 있다", spoke)
	_check("손을 떼도 끝까지 뽑힌다", show.part == "dark", show.part)
	await get_tree().create_timer(0.3).timeout
	_check("뽑히면 드라이브의 빛과 바이저와 말이 모두 꺼진다", show.end.live <= 0.0 and show._visor.modulate.a <= 0.0 and show._talk.get_child_count() == 0,
		"빛 %.2f, 바이저 %.2f, 말 %d" % [show.end.live, show._visor.modulate.a, show._talk.get_child_count()])
	await wait.call(func() -> bool: return show.end.live > 0.3, 6.0)
	_check("드라이브의 빛이 VEIL 보다 먼저 돌아온다", show.end.live > 0.3 and show._visor.modulate.a < 0.5, "빛 %.2f, 바이저 %.2f" % [show.end.live, show._visor.modulate.a])
	await wait.call(func() -> bool: return show.part == "talk", 4.0)
	var steps: Array = []
	for i in 40:
		if show.part != "talk":
			break
		var was: int = show._at
		key.call(true)
		await get_tree().process_frame
		await get_tree().process_frame
		key.call(false)
		steps.append(show._at - was)
		await get_tree().create_timer(0.12).timeout
	_check("한 번 누를 때 말은 많아야 한 줄 넘어간다", steps.max() == 1 and steps.size() >= VeilDialogue.DRIVE_BACK.size(), str(steps))
	_check("VEIL 이 드라이브를 제 이름으로 짚는다", show._locked and is_instance_valid(show._tag))
	var asked := func() -> bool: return not hall.get_children().filter(func(n: Node) -> bool: return n is CanvasLayer and (n as CanvasLayer).layer == 42).is_empty()
	_check("말이 끝나면 드라이브를 어떻게 할지 고른다", await wait.call(asked, 3.0))
	hall.queue_free()
	GameState.core_tunnel_live = false
	await get_tree().process_frame

# ㉚ 코어 앞 복도. 이 장면에서 할 수 있는 것은 걷는 것뿐이라, 안내대로 눌러도 걷지 않으면 게임이 멈춘 것으로 보인다.
func _tunnel_pad_case() -> void:
	GameState.start_main_game()
	GameState.core_tunnel_live = true
	var walk: Node = (load(SceneRouter.CORE_TUNNEL) as PackedScene).instantiate()
	add_child(walk)
	while str(walk.get("_phase")) == "fade_in":
		await get_tree().process_frame
	var at: float = 0.0
	for way in [["스틱을 위로", _stick(JOY_AXIS_LEFT_Y, -1.0), 1.0], ["십자 단추 위", _pad(JOY_BUTTON_DPAD_UP), 1.0],
			["스틱을 아래로", _stick(JOY_AXIS_LEFT_Y, 1.0), -1.0], ["십자 단추 아래", _pad(JOY_BUTTON_DPAD_DOWN), -1.0]]:
		var push: InputEvent = way[1]
		if push is InputEventJoypadButton:
			(push as InputEventJoypadButton).pressed = true
		Input.parse_input_event(push)
		await get_tree().create_timer(1.0).timeout
		var now: float = float(walk.get("player_z"))
		_check("%s 밀면 그쪽으로 걷는다" % way[0], (now - at) * float(way[2]) > 40.0, "%.0f → %.0f" % [at, now])
		var let_go: InputEvent = push.duplicate()
		if let_go is InputEventJoypadButton:
			(let_go as InputEventJoypadButton).pressed = false
		else:
			(let_go as InputEventJoypadMotion).axis_value = 0.0
		Input.parse_input_event(let_go)
		await get_tree().create_timer(0.8).timeout
		at = float(walk.get("player_z"))
	walk.queue_free()
	GameState.core_tunnel_live = false
	await get_tree().process_frame

func _stick(axis: JoyAxis, to: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = to
	return e

# ㉛ 세로로 든 폰. 화면 배율이 16:9 를 지키므로 보이는 크기로는 세로인지 알 수 없다.
func _portrait_case() -> void:
	var card: Control = OrientationGuard.get("_card")
	var was: int = OrientationGuard.get("_touch_cached")
	var tall := Vector2i(390, 844)
	var wide := Vector2i(844, 390)
	OrientationGuard.set("_touch_cached", 0)
	await _turn(tall)
	_check("컴퓨터의 세로로 긴 창에서는 뜨지 않는다", not card.visible)
	OrientationGuard.set("_touch_cached", 1)
	await _turn(wide)
	_check("가로로 들면 뜨지 않는다", not card.visible)
	RunStore.path = SMOKE_RUN
	var stage: Node = await _boot("route_back_alley", 0)
	await _turn(tall)
	_check("방에서 세로로 돌리면 안내가 뜨고 멈춘다", card.visible and get_tree().paused, "안내 %s, 멈춤 %s" % [card.visible, get_tree().paused])
	await _turn(wide)
	_check("가로로 돌리면 이어진다", not card.visible and not get_tree().paused, "안내 %s, 멈춤 %s" % [card.visible, get_tree().paused])
	stage.queue_free()
	await get_tree().process_frame
	var hit: Array = [0]
	var b: Button = UiKit.button("밑에 있는 버튼")
	b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.pressed.connect(func() -> void: hit[0] += 1)
	add_child(b)
	await _turn(tall)
	await _click(Vector2(tall) * 0.5)
	_check("안내에 가린 버튼은 눌리지 않는다", hit[0] == 0)
	await _turn(wide)
	await _click(Vector2(wide) * 0.5)
	_check("안내가 걷히면 눌린다", hit[0] == 1, "%d번" % hit[0])
	b.queue_free()
	OrientationGuard.set("_touch_cached", was)
	get_window().content_scale_factor = 1.0
	RunStore.path = RunStore.RUN_PATH
	await get_tree().process_frame

func _turn(to: Vector2i) -> void:
	get_window().size = to
	for i in 6:
		await get_tree().process_frame

# ㉜ 새 키를 받는 칸. 받는 동안에는 설정 창이 닫기 키까지 이 칸에 넘기므로, 빠져나올 길이 없으면 게임을 꺼야 한다.
func _key_capture_case() -> void:
	var before: Dictionary = {}
	for act in SettingsKeybindTab.ACTIONS:
		var id: String = str((act as Dictionary)["id"])
		before[id] = InputMap.action_get_events(id)
	_bind_like_main()
	var win: Control = (load("res://scripts/Settings.gd") as GDScript).new()
	add_child(win)
	await get_tree().create_timer(1.2).timeout
	var tab: Node = win.get("keybind_tab")
	var slot: Button = ((tab.get("key_buttons") as Dictionary)["move_left"] as Array)[0]
	slot.grab_focus()
	await _tap(_pad(JOY_BUTTON_A))
	_check("패드 A 로 칸을 열면 새 키를 기다린다", tab.call("is_capturing"))
	await _tap(_pad(JOY_BUTTON_B))
	_check("패드 B 로 빠져나온다", not tab.call("is_capturing") and is_instance_valid(win) and not win.is_queued_for_deletion() and slot.has_focus())
	slot.pressed.emit()
	var touch := InputEventMouseButton.new()
	touch.device = InputEvent.DEVICE_ID_EMULATION
	touch.button_index = MOUSE_BUTTON_LEFT
	await _tap(touch)
	_check("화면을 두드려도 칸에 마우스가 들어가지 않는다", not tab.call("is_capturing")
		and not InputMap.action_get_events("move_left").any(func(e: InputEvent) -> bool: return e is InputEventMouseButton), tab.call("_event_label", InputMap.action_get_events("move_left")[0]))
	slot.pressed.emit()
	await _tap(_key(KEY_H))
	_check("키보드로는 바뀐다", slot.text == KeyNames.of(KEY_H), slot.text)
	tab.call("_apply_default_keybindings")
	_check("기본값으로 되돌려도 P 로 멈춘다", _key(KEY_P).is_action("pause"))
	win.queue_free()
	for id in before:
		InputMap.action_erase_events(id)
		for e in before[id]:
			InputMap.action_add_event(id, e)
	await get_tree().process_frame

# ㉝ 둘째 번호로 잡힌 패드. 다른 장치가 먼저 잡히면 하나뿐인 패드도 1번이 된다.
func _any_pad_case() -> void:
	SettingsStore.path = "user://smoke_settings.cfg"
	_bind_like_main()
	for when in ["처음 켰을 때", "저장을 다시 읽은 뒤", "기본값으로 되돌린 뒤"]:
		if when == "저장을 다시 읽은 뒤":
			SettingsStore.save_settings()
			SettingsStore.load_settings()
		elif when == "기본값으로 되돌린 뒤":
			var tab := SettingsKeybindTab.new()
			tab.call("_apply_default_keybindings")
			tab.free()
		var dead: PackedStringArray = []
		for pair in [[JOY_BUTTON_A, "ui_accept"], [JOY_BUTTON_B, "ui_cancel"], [JOY_BUTTON_A, "jump"], [JOY_BUTTON_X, "attack"],
				[JOY_BUTTON_B, "dash"], [JOY_BUTTON_Y, "skill"], [JOY_BUTTON_START, "pause"], [JOY_BUTTON_DPAD_LEFT, "move_left"]]:
			var e: InputEventJoypadButton = _pad(pair[0])
			e.device = 1
			if not e.is_action(pair[1]):
				dead.append(str(pair[1]))
		var push: InputEventJoypadMotion = _stick(JOY_AXIS_LEFT_X, 1.0)
		push.device = 1
		if not push.is_action("move_right"):
			dead.append("스틱 move_right")
		_check("%s, 1번 패드가 모두 듣는다" % when, dead.is_empty(), ", ".join(dead))
	SaveFile.erase(SettingsStore.path)
	SettingsStore.path = SettingsStore.SETTINGS_PATH
	InputMap.load_from_project_settings()
	await get_tree().process_frame

# ㉞ 웹에서는 곡을 쓸 때 받는다. 다 받기 전에 방을 나가 타이틀로 돌아오는 일이 흔하다.
func _bgm_wait_case() -> void:
	BgmPlayer.play("main_theme")
	await get_tree().process_frame
	BgmPlayer.set("_web", true)
	BgmPlayer.play("pursuit")
	_check("아직 받지 못한 곡은 기다린다", BgmPlayer.get("_waiting") == "pursuit" and BgmPlayer.is_processing())
	BgmPlayer.play("main_theme")
	_check("앞 곡을 쓰는 화면으로 돌아오면 잊는다", BgmPlayer.get("_waiting") == "" and not BgmPlayer.is_processing(), "'%s'" % BgmPlayer.get("_waiting"))
	BgmPlayer.set("_web", false)
	# 막 5 에서는 막의 곡이 흐르고, 마지막 보스전과 쫓기는 봉쇄 게이트만 제 곡을 쓴다.
	var room: Node = (load("res://scripts/Stage.gd") as GDScript).new()
	var got: Array = []
	for rid: String in ["route_core_defense", "route_core_recovery", "route_escape_extract", "route_escape_destroy"]:
		GameState.current_stage = GameState.TOTAL_STAGES - 1
		GameState.current_route_id = rid
		room.call("_apply_bgm_for_current_route")
		got.append(str(BgmPlayer.get("_current_track")))
	room.free()
	_check("막 5 의 방마다 제 곡이 흐른다", got == ["confront", "boss", "pursuit", "confront"], str(got))

# ㉟ 곡은 방에 들어설 때 바뀌므로, 들어서자마자 멈추면 커지는 중인 곡을 먹먹하게 해야 한다.
func _bgm_duck_case() -> void:
	BgmPlayer.set_ducked(false)
	BgmPlayer.play("main_theme")
	await get_tree().create_timer(1.5).timeout
	BgmPlayer.play("early")
	for down in [true, false]:
		await get_tree().create_timer(0.3).timeout
		BgmPlayer.set_ducked(down)
		if down:
			await get_tree().create_timer(1.5).timeout
			_loud("막 바뀐 곡을 멈추면 먹먹해진다")
			BgmPlayer.play("mid_late")
	await get_tree().create_timer(1.5).timeout
	_loud("먹먹한 채 바뀐 곡도 계속하면 제 음량이다")

func _loud(label: String) -> void:
	var on: Node = (BgmPlayer.get("_players") as Array)[BgmPlayer.get("_active_idx")]
	var want: float = BgmPlayer.call("_target_db")
	_check(label, absf(float(on.get("volume_db")) - want) < 0.5, "%.1f, 맞는 음량 %.1f" % [on.get("volume_db"), want])

# 효과음을 갈아 끼우는 일은 들리는 소리만 바꿔야 한다. 게임의 주사위를 한 번이라도 더 굴리면 그 뒤에 나올 적과 보상이 모두 달라진다.
func _new_sfx_case() -> void:
	_check("따로 끄지 않으면 새 효과음으로 난다", SfxPlayer.swap.is_valid())
	var day: DaySound = SfxPlayer.swap.get_object()
	day.get_parent().remove_child(day)
	_check("떼어 내면 예전 소리로 돌아온다", not SfxPlayer.swap.is_valid())
	var before: Array = _play_all()
	SfxPlayer.add_child(day)
	var after: Array = _play_all()
	_check("예전 소리와 새 소리가 게임의 주사위와 소리 자막을 똑같이 쓴다", before[0] == after[0] and before[1] == after[1])
	var whole: Array = []
	for pack: String in DayCues.PACK:
		whole += (DayCues.PACK[pack] as Dictionary).keys().filter(func(id: String) -> bool: return not DayCues.LIKE.has(id))
	var stray: Array = whole.filter(func(id: String) -> bool: return not id in SfxPlayer.KNOWN_SFX and not DayCues.STAND.has(id))
	_check("새 효과음은 모두 게임이 부르는 이름이다", stray.is_empty(), str(stray))
	var same: Array = whole.filter(func(id: String) -> bool: return before[2].get(id) == after[2].get(id))
	_check("새 효과음이 있는 것은 모두 새 소리로 난다", same.is_empty(), str(same))
	var mute: Array = DayCues.STAND.keys().filter(func(id: String) -> bool: return DayCues.STAND[id][0] != "" and not before[2].get(id) in SfxPlayer._streams.get(DayCues.STAND[id][0], []))
	_check("예전 소리에 없는 소리는 비슷한 예전 소리로 대신 난다", mute.is_empty(), str(mute))
	var loud: Array = DayCues.STAND.keys().filter(func(id: String) -> bool: return DayCues.STAND[id][0] == "" and before[2].get(id) != null)
	_check("예전에 소리가 없던 자리는 새 묶음을 받기 전까지 조용하다", loud.is_empty(), str(loud))
	var torn: Array = []
	for pack: String in DayCues.LOOP:
		var loops: Dictionary = DayCues.LOOP[pack]
		for id: String in loops:
			var one: Array = SfxPlayer.loop(id)
			if one.is_empty() or (one[0] as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_FORWARD or (one[0] as AudioStreamWAV).data.size() != int(loops[id][1]):
				torn.append(id)
	_check("되풀이되는 소리는 이음매 없이 이어지는 것으로 나온다", torn.is_empty() and SfxPlayer.loop("없는 소리").is_empty(), str(torn))
	var lent: Array = DayCues.LIKE.keys().filter(func(cue: String) -> bool: return day._key(str(DayCues.LIKE[cue]), cue) != cue or not SfxPlayer._streams.has(str(DayCues.LIKE[cue])))
	_check("남의 소리를 빌려 쓰던 자리에서는 제 소리가 난다", lent.is_empty(), str(lent))
	_check("같은 자리 이름이라도 다른 소리를 빌린 곳은 바꾸지 않는다", day._key("boss_sweep", "boss_windup") == "boss_sweep" and day._key("hatch_open", "guards_in") == "hatch_open")
	var slip: int = SfxPlayer.play_at("enemy_sniper_charge", Vector2.ZERO)
	var voice: AudioStreamPlayer2D = _voice_of(slip)
	SfxPlayer.hush(slip)
	_check("번호로 부르면 그 소리가 멎는다", slip > 0 and not voice.playing)
	for i in SfxPlayer.POOL2D_SIZE:
		SfxPlayer.play_at("enemy_sniper_charge", Vector2.ZERO)
	SfxPlayer.hush(slip)
	_check("재생기를 다른 소리가 가져간 뒤에는 멎게 하지 않는다", voice.playing)
	day._rung_at = -1000
	var rungs: Array = range(7).map(func(_i: int) -> int: return day._climb(4))
	_check("경험치를 이어서 주우면 음이 올라갔다 내려온다", rungs == [0, 1, 2, 3, 2, 1, 0], str(rungs))

# 효과음을 하나씩 모두 낸다. [그다음에 나온 주사위, 자막에 넘어간 이름들, 이름마다 튼 소리]
func _play_all() -> Array:
	var told: Array = []
	var used: Dictionary = {}
	var hear := func(id: String) -> void: told.append(id)
	SfxPlayer.sfx_played.connect(hear)
	seed(77)
	for id: String in SfxPlayer.KNOWN_SFX + DayCues.STAND.keys():
		for p in SfxPlayer._players:
			p.stream = null
		SfxPlayer._clock += 10.0           # 앞의 소리들이 모두 끝난 뒤로 친다
		SfxPlayer.play(id)
		used[id] = SfxPlayer._players[posmod(SfxPlayer._next_idx - 1, SfxPlayer.POOL_SIZE)].stream      # 아무 소리도 내지 않으면 비어 있다
		SfxPlayer.play_at(id, Vector2.ZERO)
	SfxPlayer.sfx_played.disconnect(hear)
	return [randi(), told, used]

# ㊱ 저장하는 도중에 게임이나 컴퓨터가 꺼지면 파일은 앞부분만 남는다. 타이틀이 뜨면서 곧바로 다시 저장하므로,
# 그때 못 읽으면 결말 기록이 영영 사라진다. 줄 끝에서 잘린 파일은 멀쩡해 보여서 스킬만 빠진 채 이어졌다.
func _broken_save_case() -> void:
	RunStore.path = SMOKE_RUN
	PalimpsestStore.path = SMOKE_PAGES
	SettingsStore.path = "user://smoke_settings.cfg"
	GameState.start_main_game()
	GameState.skills["fire_boost"] = 1
	GameState.endings_seen = ["truth", "leave_hi"]
	GameState.save_act_snapshot()
	GameState.promote_act_snapshots()
	for n in 2:
		GameState.save_run()
		GameState.save_act_snapshot()
		GameState.save_settings()
	var holds: Array = [
		["이어하기", RunStore.path, func() -> bool:
			return GameState.continue_run() != "" and GameState.skills.has("dash") and GameState.skills.has("fire_boost")],
		["막 기록", PalimpsestStore.path, func() -> bool:
			GameState.save_act_snapshot()
			return int(GameState.get_act_snapshot_summary(0).get("skill_count", 0)) == GameState.STARTING_SKILLS.size() + 1],
		["엔딩", SettingsStore.path, func() -> bool:
			GameState.endings_seen = []
			for n in 2:      # 켤 때마다 읽고 곧바로 다시 적는다
				GameState.load_settings()
				GameState.save_settings()
			return GameState.endings_seen.size() == 2]]
	for row in holds:
		var file: String = row[1]
		var whole: PackedByteArray = FileAccess.get_file_as_bytes(file)
		var spare: PackedByteArray = FileAccess.get_file_as_bytes(file + ".bak")
		var cuts: int = 0
		var lost: Array = []
		for n in whole.size():
			if n % 40 != 0 and whole[n - 1] != 10:
				continue
			cuts += 1
			_put(file, whole.slice(0, n))
			_put(file + ".bak", spare)
			if not (row[2] as Callable).call():
				lost.append(n)
		_check("어디서 잘려도 %s 기록이 남는다" % row[0], cuts > 20 and lost.is_empty(), "%d곳 가운데 %d곳에서 잃음" % [cuts, lost.size()])
		_put(file, whole)
	# 6월 데모와 그 뒤의 시험판은 표시 없이 적었다.
	var old := ConfigFile.new()
	old.set_value("flags", "endings_seen", ["truth"])
	old.save(SettingsStore.path)
	GameState.load_settings()
	_check("표시가 없는 옛 파일도 읽는다", GameState.endings_seen == ["truth"], str(GameState.endings_seen))
	# 지운 다음 새로 적은 파일이 깨져도 지운 기록이 돌아오면 안 된다.
	GameState.endings_seen = ["truth", "leave_hi"]
	GameState.save_settings()
	GameState.save_settings()
	get_tree().current_scene = null
	var tab := SettingsDataTab.new()
	add_child(tab)
	for n in 2:
		tab.call("_on_data_reset_pressed")
	_put(SettingsStore.path, PackedByteArray())
	GameState.load_settings()
	_check("지운 기록은 되살아나지 않는다", GameState.endings_seen.is_empty() and not GameState.has_run() and not GameState.has_any_confirmed_snapshot(),
		"결말 %s, 이어하기 %s, 막 기록 %s" % [GameState.endings_seen, GameState.has_run(), GameState.has_any_confirmed_snapshot()])
	await _arrive(SceneRouter.TITLE)
	get_tree().current_scene.queue_free()
	tab.queue_free()
	SettingsStore.forget()
	SettingsStore.path = SettingsStore.SETTINGS_PATH
	PalimpsestStore.path = PalimpsestStore.PALIMPSEST_PATH
	RunStore.path = RunStore.RUN_PATH
	await get_tree().process_frame

func _put(file: String, raw: PackedByteArray) -> void:
	var fa: FileAccess = FileAccess.open(file, FileAccess.WRITE)
	fa.store_buffer(raw)
	fa.close()

# ㊲ 데모와 본편은 게임 이름이 같아서 저장 폴더를 함께 쓴다. 데모를 하던 사람이 본편을 켜면 이 파일부터 읽는다.
func _demo_save_case() -> void:
	RunStore.path = SMOKE_RUN
	SettingsStore.path = "user://smoke_settings.cfg"
	var cf := ConfigFile.new()
	cf.set_value("meta", "version", 3)
	cf.set_value("flags", "tutorial_done", true)
	cf.set_value("flags", "seen_enemies", ["patrol", "sniper", "drone", "bomber", "shield"])
	cf.set_value("flags", "endings_seen", ["A", "C", "D"])
	cf.set_value("flags", "playthrough_count", 3)
	cf.set_value("display", "window_size_index", 0)
	cf.set_value("audio", "bgm", 0.4)
	cf.set_value("input", "attack", [{"type": "key", "code": KEY_Q}])
	cf.save(SettingsStore.path)
	var run := ConfigFile.new()
	run.set_value("meta", "version", 1)
	run.set_value("run", "current_stage", 4)
	run.save(SMOKE_RUN)
	GameState.load_settings()
	_check("도감과 볼륨을 이어받고, 옛 조작법과 하던 판은 이어받지 않는다", GameState.tutorial_done and GameState.seen_enemies.size() == 5
		and is_equal_approx(GameState.bgm_volume, 0.4) and not _key(KEY_Q).is_action("attack") and not GameState.has_run())
	_check("데모의 결말은 세지 않는다", GameState.endings_seen.is_empty(), "%d/9" % GameState.endings_seen.size())
	var told: Array = []
	for id in ["extract_hi", "extract_lo", "destroy_hi", "destroy_lo", "conceal_hi", "conceal_lo", "leave_hi", "leave_lo", "truth"]:
		GameState.record_ending(id)
		if "아홉 가지" in "".join(VeilDialogue.get_intro_veil_lines()):
			told.append(GameState.endings_seen.size())
	_check("VEIL 은 아홉 가지를 다 본 다음에만 다 봤다고 말한다", told == [9], str(told))
	SettingsStore.forget()
	GameState.forget_run()
	GameState.reset_meta_memory()
	SettingsStore.path = SettingsStore.SETTINGS_PATH
	RunStore.path = RunStore.RUN_PATH
	await get_tree().process_frame

# ㊳ 전체 화면은 F11 과 브라우저의 Esc 로도 바뀐다. 이 하니스에는 창이 없어서 언제나 전체 화면이 아니다.
func _fullscreen_switch_case() -> void:
	GameState.fullscreen = true      # 브라우저는 다음에 열 때 늘 창으로 연다
	var tab := SettingsAvTab.new()
	add_child(tab)
	var all: Array = []
	_collect_buttons(tab, all, "")
	var sw: UiSwitch = all.filter(func(b: Button) -> bool: return b is UiSwitch)[0]
	_check("전체 화면이 아니면 꺼짐으로 보인다", not sw.button_pressed)
	sw.set_pressed_no_signal(true)
	get_window().size = Vector2i(1200, 700)      # 지금과 다른 크기여야 바뀌었다는 신호가 나간다. 규칙은 모두 1280x720 에서 시작한다(_tidy)
	await get_tree().process_frame
	await get_tree().process_frame
	_check("스위치를 거치지 않고 화면이 바뀌면 따라간다", not sw.button_pressed)
	_check("상태를 적은 글도 함께 바뀐다", str((sw.get("_state") as Label).text) == SettingsWidgets.on_off(false), str((sw.get("_state") as Label).text))
	tab.queue_free()
	# 엔진의 window_set_mode 는 canvas 를 전체 화면으로 만든다. F11 이 문서를 전체 화면으로 만든 위에 겹치면 끌 수 없다.
	var src: String = (load("res://scripts/GameState.gd") as GDScript).source_code
	src = src.substr(src.find("func apply_display_settings"), 900)
	var web: int = src.find("set_web_fullscreen(fullscreen)")
	_check("웹에서는 엔진의 창 모드를 쓰지 않는다", web > 0 and web < src.find("window_set_mode("))
	GameState.fullscreen = false
	await get_tree().process_frame

# ㊴ 브라우저는 손가락을 떼는 순간(touchend)에야 사용자가 눌렀다고 인정한다. 댈 때 청하면 첫 두드림에는 아무 일도 없다.
func _tap_fullscreen_case() -> void:
	var asks: Callable = func(e: InputEvent) -> bool: return OrientationGuard.call("_is_gesture", e)
	var finger := InputEventScreenTouch.new()
	finger.pressed = true
	_check("손가락을 댈 때는 청하지 않는다", not asks.call(finger))
	finger.pressed = false
	_check("뗄 때 청한다", asks.call(finger))
	var twin := InputEventMouseButton.new()
	twin.device = InputEvent.DEVICE_ID_EMULATION
	twin.pressed = true
	_check("손가락이 만든 가짜 클릭으로는 청하지 않는다", not asks.call(twin))
	twin.device = 0
	_check("진짜 마우스와 키보드는 누를 때 청한다", asks.call(twin) and asks.call(_pressed(KEY_ENTER)))
	await get_tree().process_frame

func _pressed(code: Key) -> InputEventKey:
	var e: InputEventKey = _key(code)
	e.pressed = true
	return e

# ㊵ 하트가 왜 잠겼는지 말해 주는 장면은 이것뿐이다. 첫 방에서 못 봤으면 다음 방에서 나와야 한다.
func _rival_scene_case() -> void:
	RunStore.path = SMOKE_RUN
	for pair in [["route_freight_lift", 9, 3, "rival_talk4_shown"], ["route_relay_station", 12, 5, "rival_talk5_shown"]]:
		var flag: String = pair[3]
		get_tree().current_scene = null
		var stage: Node = await _boot(str(pair[0]), int(pair[1]), func() -> void:
			GameState.set(flag, false)
			GameState.player_max_hp = int(pair[2]))
		for room in 3:
			await get_tree().create_timer(2.0 if room == 0 else 6.0).timeout
			var open: bool = StoryDialogue.active != null
			_check("%s 방%d: %s" % [pair[0], room + 1, ["2초 만에 지나가면 장면이 아직이다", "못 본 장면이 나온다", "두 번 나오지 않는다"][room]],
				open == (room == 1) and bool(GameState.get(flag)) == (room > 0), "장면 %s, 본 것으로 %s" % [open, GameState.get(flag)])
			while StoryDialogue.active != null:
				await _tap(_key(KEY_ENTER))
				await get_tree().create_timer(0.3).timeout
			if room < 2:
				(stage.get("stage_clear") as Object).call("_on_goal_reached", stage.get("player"))
				var old: Node = stage
				stage = await _arrive(SceneRouter.STAGE)
				if is_instance_valid(old) and old != stage:
					old.queue_free()
		stage.queue_free()
		await get_tree().process_frame
	RunStore.path = RunStore.RUN_PATH

# ㊶ 최종 보스전의 둘째 장이 끝나면 가짜 STAGE CLEAR 가 화면을 덮는다. 그 밑에서 쓰러지면 사망 화면이 "STAGE CLEAR" 밑에 깔린다.
func _fake_clear_case() -> void:
	for dying in [false, true]:
		var room: Node = await _boot_final(1)
		var fight := room.get("hall") as FinalStage
		var pl: Node2D = room.get("player")
		if dying:
			_die_now()
		fight.boss.hurt(9999, Vector2(640.0, 300.0), true)
		var title: Node = null
		for i in 300:
			await get_tree().physics_frame
			for c in room.get_children():
				if c is FinalTitle:
					title = c
			if title != null:
				break
		if dying:
			_check("쓰러지는 중에 보스의 체력이 다 깎여도 클리어 화면이 뜨지 않는다", title == null and GameState.rival_phase_reached == 1, "단계 %d" % GameState.rival_phase_reached)
		else:
			_check("둘째 장이 끝나면 가짜 클리어가 뜬다", title != null and GameState.rival_phase_reached == 2)
			GameState.player_hp = 1
			var fire := FirePatch.new()
			room.add_child(fire)
			fire.setup(pl.global_position)
			for i in 90:
				pl.global_position = fire.global_position
				await get_tree().physics_frame
			_check("그동안 불 속에 서 있어도 쓰러지지 않는다", GameState.player_hp == 1 and not bool(room.get("_death_beat_active")), "체력 %d" % GameState.player_hp)
			if is_instance_valid(fire):
				fire.queue_free()
			for i in 420:
				if not bool(pl.get("clear_protect")):
					break
				await get_tree().physics_frame
			_check("끝나면 다시 맞는다", not bool(pl.get("clear_protect")) and not is_instance_valid(title) or (title as FinalTitle)._black.color.a < 0.05)
		await get_tree().create_timer(1.1, true, false, true).timeout
		Engine.time_scale = 1.0
		get_tree().paused = false
		room.queue_free()
		await get_tree().process_frame

# 최종 보스전의 이 장을 열고, 싸움이 시작될 때까지 기다린다. 쓰러져도 사망 화면은 띄우지 않는다.
func _boot_final(chapter: int) -> Node:
	var room: Node = await _boot(FinalRun.ROOM, FinalRun.STAGE, func() -> void: GameState.rival_phase_reached = chapter)
	room.set("death_transition_enabled", false)
	for i in 900:
		if not (room.get("hall") as FinalStage).scene:
			break
		await get_tree().physics_frame
	return room

# ㊷ 브라우저는 터치 화면이 달린 노트북에서도 손가락을 셀 수 있다고 답한다. 기기마다 브라우저가 실제로 답하는 말로 가른다.
func _touch_laptop_case() -> void:
	for row in [
		["터치 노트북", true, true, "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36", false],
		["터치 크롬북", true, true, "Mozilla/5.0 (X11; CrOS x86_64 14541.0.0) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36", false],
		["자판을 뗀 윈도우 태블릿", true, false, "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36", true],
		["안드로이드 폰", true, false, "Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36", true],
		["펜이 달린 안드로이드 폰", true, true, "Mozilla/5.0 (Linux; Android 14; SM-S928B) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36", true],
		["아이폰", true, false, "Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1", true],
		["맥이라고 답하는 아이패드", true, false, "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Safari/605.1.15", true],
		["터치가 없는 컴퓨터", false, true, "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36", false],
	]:
		var r: Array = row
		var said: bool = OrientationGuard.is_handheld(bool(r[1]), bool(r[2]), str(r[3]))
		_check("%s: %s 배치로 켠다" % [r[0], "터치" if bool(r[4]) else "컴퓨터"], said == bool(r[4]))
	# 노트북의 화면을 손가락으로 눌러도 대화는 한 번에 한 줄만 넘어간다.
	_bind_like_main()
	get_window().size = Vector2i(1280, 720)
	var stage: Node = await _boot("route_back_alley", 0)
	(stage.get("subtitles") as Object).call("_play_story_dialogue", [{"who": "rival", "text": "첫째 줄입니다."}, {"who": "veil", "text": "둘째 줄입니다."}, {"who": "veil", "text": "셋째 줄입니다."}])
	await get_tree().create_timer(2.5).timeout
	var talk: Object = StoryDialogue.active
	_check("첫 줄이 다 나왔다", talk != null and int(talk.get("_idx")) == 0 and not bool(talk.get("_typing")))
	for down in [true, false]:
		var finger := InputEventScreenTouch.new()
		finger.position = Vector2(640.0, 300.0)
		finger.pressed = down
		Input.parse_input_event(finger)
		await get_tree().process_frame
		await get_tree().process_frame
	_check("손가락으로 한 번 누르면 둘째 줄이 나오고, 그 줄을 끝까지 찍는다", int(talk.get("_idx")) == 1 and bool(talk.get("_typing")), "%s번째 줄, 찍는 중 %s" % [talk.get("_idx"), talk.get("_typing")])
	talk.call("_skip_all")
	stage.queue_free()
	await get_tree().process_frame

# ㊸ 조작 안내.
func _key_guide_case() -> void:
	var stage: Node = await _boot("route_back_alley", 0)
	await _tap_key(KEY_RIGHT)
	var said: String = GameState.controls_hint_line()
	_check("화살표로 움직이면 왼손 쪽 키", said.begins_with("←/→ : 이동   Z : 점프   ↓ : 내려가기   X : 사격   C : 대시   V : 스킬"), said)
	var kept: Array = InputMap.action_get_events("attack")
	for e in kept:
		if e is InputEventKey and (e as InputEventKey).physical_keycode == KEY_X:
			InputMap.action_erase_event("attack", e)
	_check("지운 키는 적지 않는다", GameState.action_label("attack") == "J", GameState.action_label("attack"))
	InputMap.action_erase_events("attack")
	for e in kept:
		InputMap.action_add_event("attack", e)
	await _tap_key(KEY_D)
	said = GameState.controls_hint_line()
	_check("A 와 D 로 움직이면 되돌아온다", said.begins_with("A/D : 이동   Space : 점프   S : 내려가기   J : 사격   K : 대시   L : 스킬"), said)
	stage.queue_free()
	await get_tree().process_frame
	await _tap_key(KEY_LEFT)
	_check("메뉴에서 누른 화살표는 세지 않는다", not GameState.arrow_hand)
	# 갈림길 지도. 뜨자마자와 초점이 온 뒤에 점프 키를 하나씩 눌러 본다.
	get_tree().current_scene = null   # 장면을 바꿀 때 이 검사 장면까지 지워지지 않게 한다
	GameState.start_main_game()
	SceneRouter.go(get_tree(), SceneRouter.ROUTE_MAP)
	var map: Node = await _arrive(SceneRouter.ROUTE_MAP)
	var first: Dictionary = {}
	for i in 40:
		first[str((RouteData.get_route_pool_for_stage(0)[0] as Dictionary).get("id", ""))] = true
	_check("첫 지도에서는 VEIL 이 권하는 길이 골라져 있다", first.keys() == [str(map.get("recommended_id"))], str(first.keys()))
	for when in ["지도가 뜨자마자", "지도에 초점이 온 뒤에"]:
		for code in [KEY_SPACE, KEY_Z, KEY_UP]:
			await get_tree().create_timer(0.02).timeout
			await _tap_key(code)
			var lit: bool = is_instance_valid(map) and (map.get("_hint") as Control).scale.x > 1.01
			_check("%s %s" % [when, OS.get_keycode_string(code)], GameState.route_history.is_empty() and lit,
				"고른 길 %d, 안내가 밝아짐 %s" % [GameState.route_history.size(), str(lit)])
		await get_tree().create_timer(1.6).timeout
	await _tap_key(KEY_ENTER)
	_check("ENTER 로는 들어간다", GameState.route_history.size() == 1, str(GameState.route_history))
	if GameState.route_history.size() == 1:
		(await _arrive(SceneRouter.STAGE)).queue_free()
	await get_tree().process_frame

func _tap_key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame

# 본편의 방에 놓인 배전함(CutRoom). 첫 방의 포탑은 처음 한 번을 빗나가게 쏘고, 배전함을 세 번 맞히면 우리 편이 된다. 적을 쏘면 요원의 몫이다.
func _cable_room_case() -> void:
	var stage: Stage = await _boot("route_back_alley", 0, func() -> void: GameState.explained.erase("cut_gun")) as Stage
	var room := stage.hall as CutRoom
	_check("배전함이 있는 방은 CutRoom 이 맡는다", room != null and room.devices.size() == 2 and room.boxes.size() == 2)
	if room == null:
		stage.queue_free()
		return
	var gun := room.devices[0] as CutGun
	var p: Player = stage.player as Player
	GameState.player_hp = 3
	stage.subtitles._show_veil_subtitle("앞의 말입니다.", 60.0)
	stage.subtitles._talk.newest().due = 60.0      # 배전함을 알려 주는 말을 뒤로 밀어 둔다
	var asks: Callable = func() -> bool: return stage.subtitles._waiting.any(func(w: Dictionary) -> bool: return w["key"] == "cut_gun")
	for e in get_tree().get_nodes_in_group("enemy"):
		if (e as Enemy).global_position.x < 1900.0:
			(e as Enemy).queue_free()
	p.set_physics_process(false)
	p.global_position = Vector2(1460.0, stage.GROUND_Y)
	await _ticks(100)
	_check("요원이 다가오기 전에는 포탑이 움직이지 않는다", gun.st == CutGun.S.WATCH and gun.miss > 0.0)
	p.global_position = Vector2(1620.0, stage.GROUND_Y)
	await _ticks(170)
	_check("포탑은 처음 한 번을 빗나가게 쏜다", gun.miss == 0.0 and GameState.player_hp == 3, "빗나감 %.0f, 체력 %d" % [gun.miss, GameState.player_hp])
	p.global_position = Vector2(1900.0, 508.0)
	var kills: int = GameState.kills_total
	for e in get_tree().get_nodes_in_group("enemy"):       # 배전함 너머를 지키는 경비를 포탑의 앞으로 데려온다. 제자리에서는 2300 발판이 포탑의 총을 막는다
		if absf((e as Enemy).global_position.x - 2420.0) < 160.0 and (e as Enemy).global_position.y > 560.0:
			(e as Enemy).global_position.x = 2180.0
	_check("배전함을 알려 주는 말은 앞의 말이 끝나기를 기다린다", asks.call())
	get_tree().call_group("cut_box", "touch")
	await _ticks(4)
	_check("손을 대면 덮개가 떨어지고 포탑이 늘어진다", gun.box.done and gun.box.taken and gun.st == CutGun.S.LIMP and not gun.ours)
	await _ticks(70)
	_check("VEIL이 포탑을 이어받는다", gun.ours)
	_check("이미 끊은 배전함은 쏘라고 하지 않는다", not asks.call() and not GameState.knows("cut_gun"))
	p.global_position = Vector2(1620.0, stage.GROUND_Y)
	await _ticks(340)                              # 한 발씩 쏘므로 체력이 셋인 경비를 쓰러뜨리는 데 5초쯤 걸린다
	_check("이어받은 포탑이 경비를 쏘고, 쓰러진 경비는 요원의 몫이다", GameState.kills_total > kills, str(GameState.kills_total - kills))
	_check("쓰러짐과 클리어는 본편의 흐름을 따른다", not room.fall() and not room.finish())
	stage.queue_free()
	await _frames(3)
	_check("케이블이 없는 방은 아무도 맡지 않는다", StageHall.keeper(MapData.get_layout("route_escape_leave")) == "")

# 막 1의 끝에서 고른 것이 막 2의 방에 남아 있다. 맡긴 포탑은 요원이 다가오면 깨어나 함께 싸우고, 끊은 포탑은 매달려만 있다. 까닭은 한 판에 한 번만 말한다.
func _held_gun_case() -> void:
	GameState.start_main_game()
	GameState.route_history = ["route_back_alley", "route_parking_lot", "route_subway", "route_warehouse"]
	var told: Array = []
	for how: int in [1, 2, 0]:
		GameState.hold(["gun", "train"], how)
		told.append(VeilDialogue.get_briefing(3))
	_check("역에서 고른 것에 따라 다음 브리핑의 말이 다르다", "잡음" in str(told[0]) and "열차를 뺏어" in str(told[1]) and not told[2] in ["", told[0], told[1]], str(told))
	GameState.hold(["gun", "train"], 1)
	_check("그 말은 바로 다음 브리핑에서만 한다", not "잡음" in VeilDialogue.get_briefing(4))
	for how: int in [1, 2, 0]:
		var stage: Stage = await _boot("route_warehouse", 3, func() -> void: GameState.hold(["gun", "train"], how)) as Stage
		var room := stage.hall as CutRoom
		var what: String = ["정하지 않은 판", "맡긴 판", "끊은 판"][how]
		var gun: CutGun = null
		for n in stage.get_children():
			if n is CutGun:
				gun = n
		_check("%s: 포탑이 방에 있고 그 포탑에는 배전함이 없다" % what, room != null and gun != null and gun.box == null)      # 방에 있는 배전함은 화물 추의 것이다
		if room == null or gun == null:
			stage.queue_free()
			continue
		var p: Player = stage.player as Player
		p.set_physics_process(false)
		p.clear_protect = true
		await _ticks(60)
		_check("%s: 다가가기 전에는 멎어 있다" % what, gun != null and gun.st == CutGun.S.LIMP and not gun.ours)
		var kills: int = GameState.kills_total
		var mark: Enemy = null                      # 포탑의 바로 앞, 첫 벨트의 끝을 막고 선 경비
		for e: Enemy in get_tree().get_nodes_in_group("enemy"):
			if e.global_position.distance_to(Vector2(1310.0, stage.GROUND_Y)) < 60.0:
				mark = e
		p.global_position = Vector2(1000.0, stage.GROUND_Y)
		await _ticks(560)
		var said: bool = GameState.said_this_run.has(["", "held_gun", "held_gun_cut"][how])
		if how == 1:
			_check("맡긴 판: 깨어나서 경비를 쏘고, 쓰러진 경비는 요원의 몫이다", gun.ours and GameState.kills_total > kills, "우리 편 %s, 쓰러진 적 %d" % [gun.ours, GameState.kills_total - kills])
			_check("맡긴 판: 이유를 한 번 말한다", said, str(GameState.said_this_run))
		else:
			_check("%s: 다가가도 움직이지 않는다" % what, not gun.ours and gun.st == CutGun.S.LIMP and is_instance_valid(mark) and not mark.dead)
			_check("%s" % ("끊은 판: 이유를 한 번 말한다" if how == 2 else "정하지 않은 판: 아무 말도 하지 않는다"), said == (how == 2), str(GameState.said_this_run))
		stage.queue_free()
		await _frames(3)

# 감시탑의 탐조등. 배전함을 끊은 등은 요원을 찾지 않고 저격수의 눈을 가린다. 끊지 않은 등과 빛이 닿지 않는 저격수는 예전 그대로다.
func _cable_light_case() -> void:
	var stage: Stage = await _boot("route_watchtower", 2) as Stage
	var room := stage.hall as CutRoom
	_check("탐조등 셋 가운데 둘에 배전함이 달려 있다", room != null and room.devices.size() == 2 and get_tree().get_nodes_in_group("searchlight").size() == 3)
	if room == null:
		stage.queue_free()
		return
	var light := room.devices[0] as CutLight
	var p: Player = stage.player as Player
	var near: Enemy = _sniper_at(Vector2(1150.0, 1872.0))
	var left: Enemy = _sniper_at(Vector2(120.0, 1442.0))
	p.set_physics_process(false)
	for e in get_tree().get_nodes_in_group("enemy"):
		if (e as Enemy).behavior.id == "patrol":
			GameState.player_hp = 3
			p.global_position = (e as Enemy).global_position
			for i in 40:
				(e as Enemy).dazzle(0.1, 0.0)
				await _ticks(1)
			_check("눈을 가린 경비는 곁에 붙은 요원을 치지 못한다", GameState.player_hp == 3, str(GameState.player_hp))
			var lifted: bool = false
			for i in 200:
				p.global_position = (e as Enemy).global_position + Vector2(-34.0, 0.0)
				await _ticks(1)
				lifted = lifted or ((e as Enemy).behavior as PatrolBehavior).winding
				if GameState.player_hp < 3:
					break
			_check("눈을 뜬 경비는 총을 들었다가 친다", lifted and GameState.player_hp == 2, "들었는가 %s, 하트 %d" % [lifted, GameState.player_hp])
			break
	for e in get_tree().get_nodes_in_group("enemy"):
		if (e as Enemy).behavior.id != "sniper":
			(e as Enemy).queue_free()
	p.global_position = Vector2(620.0, 1983.0)
	GameState.player_hp = 3
	var aimed: bool = false
	for i in 300:
		await _ticks(1)
		if near.behavior.is_telegraphing():
			aimed = true
			break
	_check("끊기 전에는 저격수가 요원을 겨눈다", aimed and not light.ours)
	light.box.touch()
	await _ticks(4)
	_check("손을 대면 등이 꺼진다", light.box.done and light.lamp.held and not light.ours)
	await _ticks(100)
	_check("VEIL이 탐조등을 이어받아 저격수의 눈을 비춘다", light.ours and light.foe == near and light.lit and near.reels)
	_check("이어받은 등은 피해야 할 빛이 아니다", get_tree().get_nodes_in_group("searchlight").size() == 2)
	var shots: int = near.behavior.shots
	aimed = false
	for i in 420:
		await _ticks(1)
		aimed = aimed or near.behavior.is_telegraphing()
	_check("빛을 받는 저격수는 겨누지도 쏘지도 못한다", not aimed and near.behavior.shots == shots)
	p.global_position = Vector2(1195.0, 1830.0)
	await _ticks(90)
	_check("이어받은 빛에 들어가도 들키지 않는다", int(stage.gimmicks._searchlight_reinforced) == 0)
	p.global_position = Vector2(560.0, 1543.0)
	shots = left.behavior.shots
	await _ticks(420)
	_check("빛이 닿지 않는 저격수는 그대로 쏜다", left.behavior.shots > shots, str(left.behavior.shots - shots))
	p.global_position = Vector2(620.0, 403.0)
	for i in 3:
		GameState.player_hp = 99
		await _ticks(480)
		for e in get_tree().get_nodes_in_group("enemy"):
			if (e as Enemy).behavior.id == "shield":
				(e as Enemy).queue_free()
	_check("끊지 않은 등은 요원을 찾고, 등을 이어받은 방에는 경비가 하나까지만 온다", int(stage.gimmicks._searchlight_reinforced) == 1, str(stage.gimmicks._searchlight_reinforced))
	stage.queue_free()
	await _frames(3)

# 외곽 순찰로의 경계등 넷 가운데 앞의 둘. 멀리 지나온 저격수는 비추지 않고, 그럴 때는 저격수를 비추겠다고 말하지도 않는다. 가까이 덤비는 경비는 어느 등이든 눈을 가린다.
func _cable_yard_case() -> void:
	GameState.explained = []
	var stage: Stage = await _boot("route_perimeter", 2) as Stage
	var room := stage.hall as CutRoom
	_check("경계등 넷에 모두 배전함이 달려 있다", room != null and room.devices.size() == 4)
	if room == null or room.devices.size() < 4:
		stage.queue_free()
		return
	var near := room.devices[0] as CutLight
	var far := room.devices[1] as CutLight
	var p: Player = stage.player as Player
	var sniper: Enemy = _sniper_at(Vector2(1680.0, 448.0))
	for e in get_tree().get_nodes_in_group("enemy"):
		var at: float = (e as Enemy).global_position.x
		if at > 2900.0 or absf(at - 2470.0) < 60.0:      # 둘째 등에 닿는 적을 치운다
			(e as Enemy).queue_free()
	p.set_physics_process(false)
	GameState.player_hp = 99
	p.global_position = Vector2(2780.0, 467.0)
	await _real(5.0)                    # 들어서며 하는 말이 끝나기를 기다린다
	far.box.touch()
	await _ticks(4)
	await _ticks(100)
	_check("멀리 지나온 저격수는 비추지 않고, 비추겠다고 말하지도 않는다", far.ours and far.foe != sniper and not GameState.knows("cut_blind"))
	p.global_position = Vector2(2860.0, 599.0)
	# 두 발판 사이로 빛이 드는 자리에 경비 한 명만 세운다. 요원과 높이가 같을 때 세워야 쏠 자리를 찾아 다른 데로 옮겨 가지 않는다.
	for e in get_tree().get_nodes_in_group("enemy"):
		if (e as Enemy).global_position.x > 2200.0:
			(e as Enemy).queue_free()
	var guard: Enemy = room.put("patrol", Vector2(3090.0, 599.0), {"face": -1, "post": true})
	await _ticks(90)
	_check("등 가까이의 경비가 눈을 가린다", guard != null and far.foe == guard and guard.reels)
	p.global_position = Vector2(1120.0, 457.0)
	await _ticks(200)
	_check("이 방에서 스스로 끊어 본 사람에게는 다음 배전함 앞에서 쏘라고 하지 않는다", near.cue() and not GameState.knows("cut_light"))
	near.box.touch()
	await _ticks(4)
	await _ticks(160)
	_check("가까이 온 망루의 저격수는 눈을 가리고, VEIL이 그렇게 말한다", sniper.reels and GameState.knows("cut_blind"))
	_check("두 등은 한 얼굴에 모이지 않는다", near.foe != null and far.foe != null and near.foe != far.foe and sniper in [near.foe, far.foe])
	stage.queue_free()
	await _frames(3)

# 지하 주차장의 조명. 배전함을 뜯으면 켜져 있던 불이 꺼지고, 그 뒤로는 무전을 끝까지 쳐도 불도 증원도 없다. 쓰러졌다가 다시 서도 그대로다.
func _cable_lamps_case() -> void:
	GameState.explained = []
	var stage: Stage = await _dark_room()
	var p: Player = stage.player as Player
	var room: StageNight = stage.night
	var g := room.cord as CutLamps
	_check("어두운 방에 조명의 배전함이 하나 있다", g != null and (stage.hall as CutRoom).devices.size() == 1 and _hung(room) > 0)
	if g == null:
		stage.queue_free()
		return
	var acts: Array = stage._map_data["night"]["acts"]
	var by_box: int = 0                 # 배전함이 서 있는 만남에서 잰다. 멀리 있으면 그것을 두고 말하지 않는다
	while by_box + 1 < acts.size() and float(acts[by_box + 1]["x"]) <= g.box.global_position.x:
		by_box += 1
	await _dark_act(p, acts, by_box)
	p.global_position.y = 600.0
	await _real(0.8)
	_check("들키기 전에는 배전함을 쏘라고 하지 않는다", not GameState.knows("cut_lamps") and g.cable.rush == 0.0)
	room.alarm._raise(p)
	await _real(0.6)
	_check("불이 켜지면 케이블에 빛이 몰리고, 배전함을 쏘라고 한다", room.alarm.on and g.cable.rush > 0.9 and GameState.knows("cut_lamps"), "%.2f" % g.cable.rush)
	g.box.touch()
	await _ticks(4)
	_check("덮개만 떨어져서는 아직 불이 켜져 있다", g.box.done and room.alarm.on and not g.ours)
	for i in 200:
		await _ticks(1)
		if g.ours:
			break
	var near: Array = room.living().filter(func(e: Enemy) -> bool: return e.on_screen(-40.0))
	_check("VEIL이 조명을 이어받으면 켜져 있던 불과 매달린 등이 모두 꺼진다", room.unlit and not room.alarm.on and _hung(room) == 0 and room.alarm._due.is_empty(), "켜진 등 %d" % _hung(room))
	_check("그 순간 눈앞의 경비는 모두 눈을 가린다", not near.is_empty() and near.all(func(e: Enemy) -> bool: return e.reels), "경비 %d" % near.size())
	p.global_position.x -= 900.0      # 그 자리에 서 있으면 눈을 뜬 경비가 곧바로 다시 본다
	for i in 300:                       # 불이 나간 때부터 눈을 뜨기까지는 경비마다 다르다. 시계가 아니라 게임의 시간으로 기다린다
		await _ticks(1)
		if not room.living().any(func(e: Enemy) -> bool: return e.reels):
			break
	_check("눈을 뜬 경비는 요원을 놓쳤다", room.living().all(func(e: Enemy) -> bool: return not e.reels) and not room.living().any(func(e: Enemy) -> bool: return e.senses.engaged()),
		str(room.living().filter(func(e: Enemy) -> bool: return e.reels or e.senses.engaged()).map(func(e: Enemy) -> String: return "%s %d,%d dir %d" % [e.behavior.id, int(e.global_position.x), int(e.global_position.y), e.dir])))
	var rang: int = room.alarm.times
	var had: int = room.living().size()
	room.alarm._raise(p)
	await _real(2.2)
	_check("다음 무전은 헛일이다. 불도 켜지지 않고 증원도 오지 않는다", not room.alarm.on and room.alarm.times == rang and room.living().size() <= had, "경비 %d → %d" % [had, room.living().size()])
	_die_now()
	await _real(1.2)
	_check("쓰러졌다가 다시 서도 조명은 VEIL의 것이다", room.unlit and g.ours and _hung(room) == 0)
	stage.queue_free()
	await _frames(3)

# 아직 켜져 있는 매달린 등의 수
func _hung(room: StageNight) -> int:
	return room.lamps.filter(func(l: NightLamp) -> bool: return l.lit).size()

# 냉각 시설의 증기. 옛 VEIL 이 쥔 동안에는 경비도 데고, 배전함을 뜯으면 증기가 솟아 구멍 둘레의 적을 띄우고, 그 뒤로는 요원을 위층까지 밀어 올린다.
func _cable_steam_case() -> void:
	var stage: Stage = await _boot("route_cooling", 3) as Stage
	var room := stage.hall as CutRoom
	_check("냉각 시설의 첫 칸은 배전함 하나가 분출구 셋을 거느린다", room != null and room.devices.size() == 1 and (room.devices[0] as CutSteam)._ends.size() == 3)
	if room == null or room.devices.is_empty():
		stage.queue_free()
		return
	var g := room.devices[0] as CutSteam
	var p: Player = stage.player as Player
	var mid := g._ends[1] as SteamVent
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Enemy).queue_free()
	p.set_physics_process(false)
	GameState.player_hp = 3
	p.global_position = Vector2(700.0, 599.0)
	await _ticks(2)
	var guard: Enemy = room.put("patrol", Vector2(1050.0, 599.0), {"face": 1, "post": true})
	var score: int = GameState.score
	var hurt: bool = false
	var stood: bool = false
	var whole: int = guard.hp
	for i in 400:
		await _ticks(1)
		hurt = hurt or not is_instance_valid(guard) or guard.dead or guard.hp < whole
		stood = stood or not hurt and mid.is_bursting() and absf(guard.global_position.x - mid.global_position.x) < SteamVent.WIDTH * 0.5
	_check("옛 VEIL의 증기가 뿜기 전에 구멍 위의 경비가 비켜선다", not hurt and not stood, "다침 %s, 뿜을 때 서 있음 %s" % [hurt, stood])
	if is_instance_valid(guard):
		guard.queue_free()
	var three: Array = [room.put("patrol", Vector2(1000.0, 599.0), {"face": -1, "post": true}), room.put("patrol", Vector2(1100.0, 599.0), {"face": -1, "post": true}), room.put("shield", Vector2(1060.0, 599.0), {"face": -1})]
	await _ticks(3)
	var shield: Enemy = three[2]
	var full: int = shield.hp
	var top: float = 600.0
	g.box.touch()
	await _ticks(3)
	for i in 160:
		await _ticks(1)
		if is_instance_valid(three[0]):
			top = minf(top, (three[0] as Enemy).global_position.y)
	_check("이어받는 순간 구멍 둘레의 적이 떠오른다", g.ours and top < 500.0, "가장 높이 y %d" % int(top))
	_check("떨어진 경비는 쓰러지고, 방패병은 크게 다친다", [three[0], three[1]].all(func(e: Variant) -> bool: return not is_instance_valid(e) or (e as Enemy).dead) and (not is_instance_valid(shield) or shield.hp <= full - 2))
	_check("쓰러진 적은 요원의 몫이다", GameState.score > score)
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Enemy).queue_free()
	await _ticks(150)
	GameState.player_hp = 3
	_check("적이 없으면 VEIL의 증기는 뿜지 않는다", not mid.is_bursting())
	var peaks: Array = []
	for x: float in [900.0, 1050.0]:
		p.global_position = Vector2(x, 599.0)
		p.velocity = Vector2.ZERO
		p.set_physics_process(true)
		await _ticks(8)
		Input.action_press("jump")
		var high: float = 600.0
		for i in 90:
			await _ticks(1)
			high = minf(high, p.global_position.y)
		Input.action_release("jump")
		await _ticks(40)
		p.set_physics_process(false)
		peaks.append(high)
	_check("맨땅에서는 위층에 닿지 않고, 하늘빛 구멍에서 뛰면 닿는다", float(peaks[0]) > 480.0 and float(peaks[1]) < 210.0, str(peaks))
	_check("VEIL의 증기는 요원을 다치게 하지 않는다", GameState.player_hp == 3, str(GameState.player_hp))
	# 맡긴 장치로 세울 때. 방의 분출구와 상관없이 혼자 서고, 깨우면 이어받은 구멍과 똑같이 움직인다
	var lone: CutSteam = CutSteam.asleep(room, Vector2(2300.0, 600.0))
	var hole := lone._ends[0] as SteamVent
	p.global_position = Vector2(2000.0, 599.0)
	await _ticks(60)
	var by: Enemy = room.put("patrol", Vector2(2300.0, 599.0), {"face": 1, "post": true})
	await _ticks(60)
	var still: bool = hole.dark and not hole.is_bursting() and not by.reels
	lone.wake()
	await _ticks(20)
	_check("맡긴 증기는 깨우기 전에는 멎어 있고, 깨우면 구멍에 선 적을 띄운다", still and hole.ours and hole.is_bursting() and by.reels)
	await _ticks(150)
	lone.sleep()
	await _ticks(3)
	by = room.put("patrol", Vector2(2300.0, 599.0), {"face": 1, "post": true})
	await _ticks(90)
	_check("맡긴 증기를 멎게 하면 적이 밟아도 솟지 않는다", hole.dark and not hole.is_bursting() and not by.reels)
	stage.queue_free()
	await _frames(3)

# 막 4. 앞에서 맡긴 장치는 옛 VEIL 이 요원의 눈앞에서 도로 가져가고, 끊기로 한 장치는 배전함이 뜯기면 한 번 크게 터지고 멎는다.
func _taken_back_case() -> void:
	CutRoom.seen_for = 1000.0      # 다 살펴볼 때까지 되빼앗지 않게 한다
	var stage: Stage = await _boot("route_car_cover", 10, func() -> void: GameState.hold(GameState.DEVICES, 1), 1) as Stage
	var room := stage.hall as CutRoom
	_check("맡긴 판의 정비 야드에는 배전함 둘에 포탑 셋과 증기 둘이 달려 있다", room != null and room.boxes.size() == 2 and room.devices.size() == 5)
	if room == null or room.devices.size() < 5:
		stage.queue_free()
		return
	var p: Player = stage.player as Player
	p.set_physics_process(false)
	p.clear_protect = true
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Enemy).queue_free()
	var gun := room.devices[0] as CutGun
	var pipes := room.devices[1] as CutSteam
	var box: CutBox = room.boxes[0]
	var far := room.devices[2] as CutGun
	p.global_position = Vector2(-200.0, stage.GROUND_Y)
	var all: Callable = func(on: bool) -> bool: return room.devices.slice(0, 2).all(func(d: Node2D) -> bool: return bool(d.get("ours")) == on)
	_check("맡긴 장치가 하늘빛으로 서 있다", all.call(true) and box.veils)
	_check("뒤의 배전함은 처음부터 옛 VEIL의 것이다", not far.ours and not (room.boxes[1] as CutBox).veils)
	_check("그 배전함은 쏘아도 끊기지 않는다", box.collision_layer == 0 and not box.is_in_group("boss_hittable"))
	CutRoom.seen_for = 0.6
	p.global_position = Vector2(600.0, stage.GROUND_Y)
	await _ticks(150)
	_check("화면에 들어오면 옛 VEIL이 도로 가져간다", all.call(false) and not box.veils and box.collision_layer == 4 and box.is_in_group("boss_hittable"))
	_check("옛 VEIL이 까닭을 말한다", GameState.said_this_run.has("take_back") and not GameState.said_this_run.has("take_none"), str(GameState.said_this_run))
	var burst: bool = false
	for i in 200:
		await _ticks(1)
		burst = burst or (pipes._ends[0] as SteamVent).is_bursting()
	_check("가져간 증기는 다시 번갈아 뿜고 포탑은 다시 고개를 든다", burst and gun.st != CutGun.S.LIMP)
	box.touch()
	await _ticks(3)
	await _ticks(300)
	_check("하나를 끊으면 VEIL이 거기 달린 것만 다 되찾는다", all.call(true) and not far.ours and not pipes.spent and GameState.said_this_run.has("take_ours"), str(GameState.said_this_run))
	_check("배전함 하나는 한 번만 센다", room.cuts == 1, str(room.cuts))
	stage.queue_free()
	await _frames(3)

	stage = await _boot("route_car_cover", 10, func() -> void: GameState.hold(GameState.DEVICES, 2), 1) as Stage
	room = stage.hall as CutRoom
	p = stage.player as Player
	p.set_physics_process(false)
	p.clear_protect = true
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Enemy).queue_free()
	GameState.learn("patrol")        # 막 1에서 들은 말이다. 여기서 처음 나오면 뒤의 말을 밀어낸다
	var cold: Array = get_tree().get_nodes_in_group("steam_vent")
	_check("끊은 판에는 앞의 두 포탑만 움직이고, 문 앞의 포탑과 증기는 꺼져 있다", room.devices.size() == 2 and room.boxes.size() == 2 and cold.size() == 2 and cold.all(func(v: SteamVent) -> bool: return v.dark))
	gun = room.devices[0] as CutGun
	p.global_position = Vector2(500.0, stage.GROUND_Y)
	await _ticks(10)
	var by: Enemy = room.put("patrol", Vector2(gun.global_position.x + 40.0, stage.GROUND_Y), {"face": 1, "post": true})
	var off: Enemy = room.put("patrol", Vector2(gun.global_position.x + 260.0, stage.GROUND_Y), {"face": 1, "post": true})
	var score: int = GameState.score
	gun.box.touch()
	await _ticks(3)
	await _ticks(300)                # VEIL 은 옛 VEIL 의 말을 읽을 틈을 준 다음에 말한다
	_check("끊기로 한 포탑은 이어받지 않는다", not gun.ours and not gun.is_processing())
	_check("떨어져 터지면서 밑에 선 적만 쓰러지고, 그것은 요원의 몫이다", (not is_instance_valid(by) or by.dead) and is_instance_valid(off) and not off.dead and GameState.score > score)
	_check("VEIL이 약속을 지켰다고 말한다", GameState.said_this_run.has("kept_word") and not GameState.said_this_run.has("take_ours"), str(GameState.said_this_run))
	_check("모두 끊은 요원에게는 옛 VEIL이 다른 말을 한다", GameState.said_this_run.has("take_none") and not GameState.said_this_run.has("take_back"))
	stage.queue_free()
	await _frames(3)

	# 끊기로 한 증기는 구멍마다 한 번씩 솟고 꺼진다
	stage = await _boot("route_cooling", 3, func() -> void: GameState.hold(["steam"], 2)) as Stage
	room = stage.hall as CutRoom
	p = stage.player as Player
	p.set_physics_process(false)
	p.clear_protect = true
	p.global_position = Vector2(700.0, 599.0)
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Enemy).queue_free()
	await _ticks(3)
	pipes = room.devices[0] as CutSteam
	by = room.put("patrol", Vector2(1050.0, 599.0), {"face": 1, "post": true})
	pipes.box.touch()
	await _ticks(3)
	await _ticks(260)
	_check("끊기로 한 증기는 한 번 솟아 적을 쓰러뜨리고 꺼진다", (not is_instance_valid(by) or by.dead) and not pipes.ours and pipes._ends.all(func(v: SteamVent) -> bool: return v.dark and not v.is_bursting()))
	stage.queue_free()
	await _frames(3)

# 차량 엄폐 통로의 포탑은 숨은 요원을 못 맞히는 대신 숨은 차를 깎고, 통신 중계소에서는 송신탑을 끌 때까지 VEIL 의 빛이 배전함에 닿지 않는다.
func _out_of_reach_case() -> void:
	var stage: Stage = await _boot("route_car_cover", 10) as Stage
	var room := stage.hall as CutRoom
	var p: Player = stage.player as Player
	var gun := room.devices[0] as CutGun
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Enemy).queue_free()
	p.set_physics_process(false)
	GameState.player_hp = 3
	var car: DestructibleCover = null
	for n in stage.find_children("*", "StaticBody2D", true, false):
		if n is DestructibleCover and absf((n as Node2D).global_position.x - 2290.0) < 60.0:
			car = n
	_check("포탑과 요원 사이에 차가 있다", car != null)
	if car != null:
		stage._map_data["rush"] = []
		stage.rush.arm()        # 이 자리에 서면 지나온 떼들이 한꺼번에 내려온다. 포탑만 보려고 부르지 않는다
		p.global_position = Vector2(car.global_position.x - 98.0, stage.GROUND_Y)
		var had: int = car._hp
		await _ticks(5)
		var whole: int = GameState.player_hp        # 발밑의 회복을 주운 뒤의 체력
		await _ticks(225)
		_check("숨은 요원은 다치지 않고 차가 깎인다", GameState.player_hp == whole and is_instance_valid(car) and car._hp < had and car._hp > 0, "체력 %d, 차 %d에서 %d" % [GameState.player_hp, had, car._hp if is_instance_valid(car) else 0])
	stage.queue_free()
	await _frames(3)

	stage = await _boot("route_relay_station", 10, func() -> void: GameState.hold(GameState.DEVICES, 1), 2) as Stage
	room = stage.hall as CutRoom
	p = stage.player as Player
	p.set_physics_process(false)
	p.clear_protect = true
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Enemy).queue_free()
	p.global_position = Vector2(2000.0, stage.GROUND_Y)
	await _ticks(150)
	var foes: int = get_tree().get_nodes_in_group("enemy").size()
	for d in room.devices:
		(d as CutGun).box.touch()
		await _ticks(3)
	await _ticks(260)
	_check("송신탑이 켜져 있으면 끊어도 멎기만 한다", room.devices.all(func(d: CutGun) -> bool: return d.box.done and not d.ours and d.st == CutGun.S.LIMP) and not room.linked())
	_check("그동안에는 증원이 오지 않는다", get_tree().get_nodes_in_group("enemy").size() <= foes)
	stage.mid_gate._open_mid_gate()
	await _ticks(240)
	_check("차단기를 내리면 끊어 둔 포탑이 모두 VEIL의 것이 된다", room.devices.all(func(d: CutGun) -> bool: return d.ours) and GameState.said_this_run.has("link_back"), str(GameState.said_this_run))
	_check("그 순간에 증원이 내려온다", get_tree().get_nodes_in_group("enemy").size() > foes)
	stage.queue_free()
	await _frames(3)

# 변전소의 전기. 옛 VEIL 이 쥔 동안에는 경비도 감전되고, 배전함을 뜯으면 구역에 선 적이 한꺼번에 감전되고, 그 뒤로는 요원은 밟아도 되고 적만 맞는다.
func _cable_scan_case() -> void:
	var stage: Stage = await _boot("route_scanner_sweep", 9) as Stage
	var room := stage.hall as CutRoom
	var beam: SweepBeam = stage.gimmicks._sweep_beam_node
	_check("감시 복도의 배전함은 스캔 빔을 거느린다", room != null and room.devices.size() == 1 and room.devices[0] is CutScan and beam != null)
	if room == null or beam == null or room.devices.is_empty():
		stage.queue_free()
		return
	var g := room.devices[0] as CutScan
	var p: Player = stage.player as Player
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Enemy).queue_free()
	p.set_physics_process(false)
	p.global_position = Vector2(3700.0 - 120.0, 599.0)
	GameState.player_hp = 3
	p.clear_protect = true                     # 끊기 전에는 붉은 빔이 치지 않게 한다
	await _ticks(3)
	var shut: bool = stage.mid_gate._mid_gate_col != null and not stage.mid_gate._mid_gate_col.disabled
	g.box.touch()
	await _ticks(3)
	var dark: bool = beam._phase == "dark"
	for i in 200:
		if beam.ours:
			break
		await _ticks(1)
	_check("끊으면 빛이 꺼지고, VEIL의 빛이 레일을 따라 닿으면 하늘빛으로 켜진다", dark and beam.ours and beam.hue == CutCable.CYAN, "꺼짐 %s, 이어받음 %s" % [dark, beam.ours])
	await _ticks(3)
	_check("닫혀 있던 관문이 열린 채로 남는다", shut and stage.mid_gate._mid_gate_opened and stage.mid_gate._mid_gate_col.disabled, "처음에 닫힘 %s" % shut)
	await _ticks(260)                          # 줄을 타고 내려오는 셋까지 다 온 다음에 치운다
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Enemy).queue_free()
	p.clear_protect = false
	p.invuln = 0.0
	p.global_position = Vector2(3900.0, 599.0)
	p.velocity = Vector2.ZERO
	p.set_physics_process(true)
	await _ticks(20)
	stage.camera.reset_smoothing()             # 빛은 화면의 폭만큼 훑는다. 컴퓨터가 바쁘면 카메라가 늦게 따라와서 빛이 경비에 못 미친다
	await _frames(3)
	var guard: Enemy = room.put("patrol", Vector2(4250.0, 599.0), {"face": -1, "post": true})
	var shield: Enemy = room.put("shield", Vector2(4400.0, 599.0), {"face": -1, "post": true})
	var dazed: Array[bool] = [false, false]
	var open: bool = false
	var behind: bool = false
	for i in 300:
		await _ticks(1)
		dazed[0] = dazed[0] or guard.senses.dazed > 0.0
		dazed[1] = dazed[1] or shield.senses.dazed > 0.0
		open = open or not shield.behavior.shut(-1)
		behind = behind or (beam._phase == "sweep" and beam._beam_x < p.global_position.x)
	_check("하늘빛은 요원의 앞을 훑으며 경비와 방패병의 눈을 부시게 하고 방패를 내리게 한다", dazed == [true, true] and open and not behind, "눈부심 %s, 방패 내림 %s, 뒤를 훑음 %s, 빛 %s %d, 멈춤 %s" % [dazed, open, behind, beam._phase, int(beam._beam_x), get_tree().paused])
	_check("요원은 하늘빛에 다치지 않는다", GameState.player_hp == 3 or not guard.senses.dazed > 0.0, "체력 %d" % GameState.player_hp)
	stage.queue_free()
	await get_tree().process_frame

# 막 5의 반응로 제어실. 맡긴 장치는 웨이브가 시작될 때마다 하나씩 깨어나고, 끊은 장치는 끝까지 멎어 있다. 증기의 배전함은 어느 판에나 있다.
func _cable_core_case() -> void:
	for how: int in [1, 2]:
		var stage: Stage = await _boot("route_core_defense", 12, func() -> void:
			for d: String in GameState.DEVICES:
				GameState.held[d] = how) as Stage
		var room := stage.hall as CutRoom
		var p: Player = stage.player as Player
		p.set_physics_process(false)
		p.clear_protect = true
		await _ticks(3)
		var up: Array[int] = [room.devices.size() - 1]      # 처음부터 서 있는 증기는 뺀다
		for i in [1, 2]:
			stage.waves._wave_spawned[i] = true
			await _ticks(3)
			up.append(room.devices.size() - 1)
		var steam := room.devices[0] as CutSteam
		if how == 1:
			_check("맡긴 장치는 웨이브마다 하나씩 깨어난다", up == [1, 2, 3] and room._asleep.is_empty(), str(up))
			_check("깨어난 장치는 모두 VEIL의 것이다", room.devices.slice(1).all(func(d: Node2D) -> bool: return d.get("ours") == true))
		else:
			_check("끊은 장치는 웨이브가 시작되어도 깨어나지 않는다", up == [0, 0, 0] and room._asleep.is_empty(), str(up))
		steam.box.touch()
		await _ticks(3)
		await _ticks(240)
		var vents: Array = steam._ends
		_check(["", "맡긴 판에서는 증기를 VEIL이 이어받는다", "끊은 판에서는 증기가 한 번 솟고 꺼진다"][how],
			vents.all(func(v: Node2D) -> bool: return (v as SteamVent).ours == (how == 1) and (v as SteamVent).dark == (how == 2)), "솟은 뒤 꺼짐 %s" % steam.spent)
		stage.queue_free()
		await get_tree().process_frame

# 때를 기다리는 것 둘. 저지선의 오른쪽 포탑은 넷째 웨이브부터 겨누고, 하트가 잠기는 장면은 요원이 땅을 딛고 말이 끝난 다음에 열린다.
func _cable_wait_case() -> void:
	var stage: Stage = await _boot("route_holdout", 11) as Stage
	var guns: Array = (stage.hall as CutRoom).devices.filter(func(d: Node2D) -> bool: return d is CutGun)
	_check("저지선에는 포탑이 둘이고 배전함도 따로이다", guns.size() == 2 and (guns[0] as CutGun).box != (guns[1] as CutGun).box)
	var p: Player = stage.player as Player
	p.set_physics_process(false)
	p.clear_protect = true
	var seen: Array = []
	for n: int in [1, 4]:
		for i in stage.waves._wave_spawned.size():
			stage.waves._wave_spawned[i] = i < n
		for g: CutGun in guns:
			p.global_position = Vector2(g.box.home.x, 819.0)      # 배전함 밑. 계단 발판이 총이 지나는 길을 가리지 않는다
			await _ticks(2)
			seen.append(g._target() != Vector2.INF)
	_check("오른쪽 포탑은 넷째 웨이브가 시작된 다음에야 겨눈다", seen == [true, false, true, true], str(seen))
	stage.queue_free()
	await get_tree().process_frame
	stage = await _boot("route_freight_lift", 9, func() -> void:
		GameState.rival_talk4_shown = false
		GameState.player_max_hp = 3) as Stage
	p = stage.player as Player
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Enemy).queue_free()
	p.set_physics_process(false)
	var late: bool = true
	for i in 420:                              # 4.2초 뒤에 열릴 차례가 온다. 일곱 초 동안 떠 있는다
		p.global_position = Vector2(300.0, 420.0)
		p.velocity = Vector2(0.0, 10.0)
		p.move_and_slide()
		await _ticks(1)
		late = late and StoryDialogue.active == null
	_check("요원이 떠 있는 동안에는 하트가 잠기는 장면이 열리지 않는다", late)
	p.set_physics_process(true)
	for i in 240:
		if StoryDialogue.active != null:
			break
		await _ticks(1)
	_check("땅을 딛으면 열린다", StoryDialogue.active != null)
	for i in 8:
		if StoryDialogue.active == null:
			break
		await _tap(_key(KEY_ENTER))
		await get_tree().create_timer(0.3, true, false, true).timeout
	stage.queue_free()
	await get_tree().process_frame

func _cable_spark_case() -> void:
	var stage: Stage = await _boot("route_substation", 3) as Stage
	var room := stage.hall as CutRoom
	_check("변전소의 첫 칸은 배전함 하나가 전기 구역 둘을 거느린다", room != null and room.devices.size() == 1 and (room.devices[0] as CutSpark)._ends.size() == 2)
	if room == null or room.devices.is_empty():
		stage.queue_free()
		return
	var g := room.devices[0] as CutSpark
	var p: Player = stage.player as Player
	var first := g._ends[0] as CutArc
	var clear := func() -> void:
		for e in get_tree().get_nodes_in_group("enemy"):
			(e as Enemy).queue_free()
	clear.call()
	p.set_physics_process(false)
	GameState.player_hp = 3
	p.global_position = Vector2(700.0, 599.0)
	await _ticks(2)
	var guard: Enemy = room.put("patrol", Vector2(1050.0, 599.0), {"face": 1, "post": true})
	var score: int = GameState.score
	var whole: int = guard.hp
	await _ticks(420)
	_check("옛 VEIL의 전기가 흐르기 전에 경비가 구역에서 비켜선다", is_instance_valid(guard) and not guard.dead and guard.hp == whole)
	guard.queue_free()                         # 막 2부터 경비는 떠 있는 요원도 겨눈다. 전기에 맞았는지만 보려면 비켜야 한다
	var stung: Array = []
	for high: float in [0.0, 60.0]:            # 딛고 섰을 때와 떠 있을 때
		p.global_position = Vector2(1000.0, 599.0 - high)
		p.set_physics_process(high == 0.0)
		GameState.player_hp = 3
		p.invuln = 0.0
		for i in 230:
			await _ticks(1)
			if high > 0.0:
				p.global_position = Vector2(1000.0, 599.0 - high)
				p.velocity = Vector2.ZERO
				p.move_and_slide()
			if GameState.player_hp < 3:
				break
		stung.append(GameState.player_hp < 3)
	_check("바닥을 딛고 서면 맞고, 떠 있으면 맞지 않는다", stung == [true, false], str(stung))
	p.set_physics_process(false)
	clear.call()
	p.global_position = Vector2(700.0, 599.0)
	await _ticks(3)
	var three: Array = [room.put("patrol", Vector2(1000.0, 599.0), {"face": -1, "post": true}), room.put("patrol", Vector2(1190.0, 599.0), {"face": -1, "post": true}), room.put("shield", Vector2(1080.0, 599.0), {"face": -1})]
	await _ticks(3)
	var shield: Enemy = three[2]
	score = GameState.score
	g.box.touch()
	await _ticks(3)
	var open: bool = false
	for i in 120:
		await _ticks(1)
		open = open or (is_instance_valid(shield) and (shield.behavior as ShieldBehavior).state == ShieldBehavior.State.OPEN)
	_check("이어받는 순간 구역에 선 경비가 한꺼번에 쓰러지고 방패병은 방패를 내린다", g.ours and open and [three[0], three[1]].all(func(e: Variant) -> bool: return not is_instance_valid(e) or (e as Enemy).dead))
	_check("쓰러진 적은 요원의 몫이다", GameState.score > score)
	await _ticks(200)                          # 뒤이어 줄을 타고 내려오는 둘까지 다 온 다음에 치운다
	clear.call()
	await _ticks(5)
	GameState.player_hp = 3
	p.global_position = Vector2(1050.0, 599.0)
	p.velocity = Vector2.ZERO
	p._knockback_t = 0.0                       # 서 있는 동안 방패에 밀린 것이 남아 있으면 구역 밖으로 미끄러진다
	p.set_physics_process(true)
	await _ticks(200)
	_check("하늘빛 전기는 밟고 서도 다치지 않고, 적이 없으면 크게 흐르지 않는다", GameState.player_hp == 3 and first.agent == p and first._snap > 2.0, "체력 %d, 딛고 섬 %s, 흐른 지 %.1f초" % [GameState.player_hp, first.agent == p, first._snap])
	guard = room.put("patrol", Vector2(1100.0, 599.0), {"face": 1, "post": true})
	await _ticks(20)
	_check("적이 들어서면 흘러서, 총알 하나면 끝날 만큼 다치고 굳는다", is_instance_valid(guard) and not guard.dead and guard.hp == 1 and guard.reels)
	p.set_physics_process(false)
	# 맡긴 장치로 세울 때. 방의 전기 구역과 상관없이 혼자 서고, 깨우면 이어받은 구역과 똑같이 움직인다
	var lone: CutSpark = CutSpark.asleep(room, Vector2(2300.0, 600.0))
	p.global_position = Vector2(2000.0, 599.0)
	await _ticks(60)
	var by: Enemy = room.put("patrol", Vector2(2300.0, 599.0), {"face": 1, "post": true})
	await _ticks(60)
	var still: bool = is_instance_valid(by) and not by.dead and not by.reels
	lone.wake()
	await _ticks(10)
	_check("맡긴 전기는 깨우기 전에는 멎어 있고, 깨우면 밟은 적을 친다", still and (not is_instance_valid(by) or by.dead or by.hp == 1 and by.reels))
	await _ticks(150)
	lone.sleep()
	await _ticks(3)
	by = room.put("patrol", Vector2(2300.0, 599.0), {"face": 1, "post": true})
	await _ticks(90)
	_check("맡긴 전기를 멎게 하면 적이 밟아도 흐르지 않는다", is_instance_valid(by) and not by.dead)
	stage.queue_free()
	await _frames(3)

	# 끊기로 한 전기는 합선으로 한 번 크게 흐른 다음 멎는다
	stage = await _boot("route_substation", 3, func() -> void: GameState.hold(["spark"], 2)) as Stage
	room = stage.hall as CutRoom
	g = room.devices[0] as CutSpark
	p = stage.player as Player
	p.set_physics_process(false)
	p.clear_protect = true
	p.global_position = Vector2(700.0, 599.0)
	_clear_foes()
	guard = room.put("patrol", Vector2(1080.0, 599.0), {"face": -1, "post": true})
	await _ticks(3)
	score = GameState.score
	g.box.touch()
	await _ticks(3)
	await _ticks(200)
	_check("끊기로 한 전기는 구역에 선 적을 한 번 치고 멎는다", not g.ours and g._ends.all(func(a: Node2D) -> bool: return (a as CutArc).who == CutArc.NONE) and (not is_instance_valid(guard) or guard.dead) and GameState.score > score)
	_clear_foes()
	guard = room.put("patrol", Vector2(1080.0, 599.0), {"face": -1, "post": true})
	await _ticks(90)
	_check("그다음부터는 적이 밟아도 흐르지 않는다", is_instance_valid(guard) and not guard.dead)
	stage.queue_free()
	await _frames(3)

# 막 3의 짝지은 배전함. 하나를 끊으면 장치 둘이 함께 넘어와 이어서 친다. 막 2의 끝에서 끊기로 한 장치는 짝 가운데 그것만 터지고 멎는다.
func _cable_pair_case() -> void:
	var cut := func(b: CutBox) -> void:
		b.touch()
		await _ticks(3)
	var gone := func(e: Variant) -> bool: return not is_instance_valid(e) or (e as Enemy).dead
	# 서버 복도의 첫 칸. 바닥의 전기와 포탑
	var stage: Stage = await _boot("route_server_hall", 6) as Stage
	var room := stage.hall as CutRoom
	var ones: Array = [] if room == null or room.devices.is_empty() else room.devices.filter(func(e: Node2D) -> bool: return is_same(e.get("box"), room.devices[0].box))      # 뒤쪽의 둘째 배전함에 달린 것은 세지 않는다
	_check("서버 복도의 첫 배전함은 하나로 전기와 포탑을 함께 거느린다", ones.size() == 2 and ones[0] is CutSpark and ones[1] is CutGun)
	if ones.size() != 2:
		stage.queue_free()
		return
	var p: Player = stage.player as Player
	p.set_physics_process(false)
	p.clear_protect = true
	p.global_position = Vector2(560.0, 458.0)
	await _ticks(40)
	var near: Array = get_tree().get_nodes_in_group("enemy").filter(func(e: Enemy) -> bool: return e.global_position.x < 1340.0)
	_check("배전함이 붙어 있는 동안에는 둘 다 옛 VEIL의 것이고, 구역 속의 경비 셋은 쓰러지지 않는다", not room.devices[0].ours and not room.devices[1].ours and near.size() == 4 and not near.any(gone), "%s" % str(near.map(func(e: Enemy) -> Array: return [e.behavior.id, int(e.global_position.x), int(e.global_position.y), e.hp, e.dead])))
	await cut.call(room.devices[0].box)
	await _ticks(330)
	_check("끊으면 둘이 함께 넘어온다", room.devices[0].ours and room.devices[1].ours)
	_check("바닥의 셋은 감전되어 쓰러지고, 발판 위의 하나는 포탑이 쏘고 있다", near.filter(gone).size() >= 3, "남은 적 %d" % near.filter(func(e: Variant) -> bool: return not gone.call(e)).size())
	stage.queue_free()
	await _frames(3)

	# 전기를 끊기로 한 판
	stage = await _boot("route_server_hall", 6, func() -> void: GameState.hold(["spark"], 2)) as Stage
	room = stage.hall as CutRoom
	p = stage.player as Player
	p.set_physics_process(false)
	p.clear_protect = true
	p.global_position = Vector2(560.0, 458.0)
	await _ticks(40)
	near = get_tree().get_nodes_in_group("enemy").filter(func(e: Enemy) -> bool: return e.global_position.x < 1340.0)
	await cut.call(room.devices[0].box)
	await _ticks(330)
	_check("끊기로 한 전기는 한 번 터지고 멎고, 짝인 포탑만 넘어온다", not room.devices[0].ours and room.devices[1].ours and near.filter(gone).size() >= 3)
	stage.queue_free()
	await _frames(3)

	# 통제실 복도의 둘째 칸. 바닥의 증기와 천장의 화물 추. 가운데 무리의 위에는 맡긴 포탑이 있다
	for how: int in [1, 2]:
		var what: String = ["", "맡긴 판", "끊은 판"][how]
		stage = await _boot("route_control_corridor", 6, func() -> void: GameState.hold(["gun"], how), 1) as Stage
		room = stage.hall as CutRoom
		p = stage.player as Player
		p.set_physics_process(false)
		p.clear_protect = true
		p.global_position = Vector2(1560.0, 458.0)
		var gun: CutGun = null
		for n in stage.get_children():
			if n is CutGun:
				gun = n
		for e: Enemy in get_tree().get_nodes_in_group("enemy"):
			if e.behavior.id in ["sniper", "drone"]:
				e.queue_free()
		await _ticks(40)
		var pair: Array = get_tree().get_nodes_in_group("enemy").filter(func(e: Enemy) -> bool: return e.global_position.x > 1700.0 and e.global_position.x < 1900.0 and e.behavior.id == "patrol")
		var load_: CutLoad = (room.devices[1] as CutWeight).load_of()
		await _ticks(100)
		if how == 1:
			_check("옛 VEIL의 추는 제 경비 위로 떨어지지 않는다", pair.size() == 2 and load_.who == CutLoad.Who.OLD and load_.st == CutLoad.S.HANG and not pair.any(gone))
			await cut.call(room.devices[0].box)
			await _ticks(130)
			_check("하나는 김에 뜨고 하나는 추에 깔려 함께 쓰러진다", room.devices[0].ours and room.devices[1].ours and pair.all(gone), "남은 적 %d" % pair.filter(func(e: Variant) -> bool: return not gone.call(e)).size())
			var crew: Array = []
			for i in 40:
				await _ticks(10)
				for e: Enemy in get_tree().get_nodes_in_group("enemy"):
					if e.swarm and not crew.has(e) and not pair.has(e) and e.global_position.x > 1900.0 and e.global_position.x < 2400.0:
						crew.append(e)
			_check("뒤이어 가벼운 차림의 경비 셋이 장치의 뒤로 내려온다", crew.size() == 3, "내려온 적 %d" % crew.size())
		_check("%s: 다가가기 전에는 가운데의 포탑이 멎어 있다" % what, gun != null and gun.box == null and not gun.ours and gun.st == CutGun.S.LIMP)
		p.global_position = Vector2(2050.0, 458.0)
		await _ticks(90)
		_check("%s: 다가가면 %s" % [what, "깨어난다" if how == 1 else "멎은 채로 있다"], gun != null and gun.ours == (how == 1))
		stage.queue_free()
		await _frames(3)

# 냉각 배관 구역의 뜨거운 물. 옛 VEIL 이 쥔 동안에는 경비도 데고, 배전함을 뜯으면 관마다 물을 쏟아 밑의 적을 쓰러뜨리고, 그 뒤로는 김으로 저격수의 눈을 가린다.
func _cable_drip_case() -> void:
	var stage: Stage = await _boot("route_condenser", 3) as Stage
	var room := stage.hall as CutRoom
	_check("냉각 배관 구역의 첫 칸은 배전함 하나가 관 셋을 거느린다", room != null and room.devices.size() == 1 and (room.devices[0] as CutDrip)._ends.size() == 3)
	if room == null or room.devices.is_empty():
		stage.queue_free()
		return
	var g := room.devices[0] as CutDrip
	var p: Player = stage.player as Player
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Enemy).queue_free()
	p.set_physics_process(false)
	GameState.player_hp = 3
	p.global_position = Vector2(700.0, 599.0)
	await _ticks(2)
	var guard: Enemy = room.put("patrol", Vector2(900.0, 599.0), {"face": 1, "post": true})
	var score: int = GameState.score
	var hurt: bool = false
	var whole: int = guard.hp
	for i in 400:
		await _ticks(1)
		hurt = hurt or not is_instance_valid(guard) or guard.dead or guard.hp < whole
	_check("옛 VEIL의 물이 떨어지기 전에 관 밑의 경비가 비켜선다", not hurt)
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Enemy).queue_free()
	var three: Array = [room.put("patrol", Vector2(860.0, 599.0), {"face": 1, "post": true}), room.put("patrol", Vector2(950.0, 599.0), {"face": 1, "post": true}), room.put("shield", Vector2(900.0, 599.0), {"face": 1, "post": true})]
	await _ticks(3)
	var full: int = (three[2] as Enemy).hp
	g.box.touch()
	await _ticks(3)
	for i in 100:
		await _ticks(1)
		for k in 3:
			if is_instance_valid(three[k]) and i < 66:
				(three[k] as Enemy).global_position.x = [860.0, 950.0, 900.0][k]
	var down: bool = [three[0], three[1]].all(func(e: Variant) -> bool: return not is_instance_valid(e) or (e as Enemy).dead)
	_check("이어받는 순간 관 밑의 경비가 쓰러지고 방패병은 크게 다친다", g.ours and down and (not is_instance_valid(three[2]) or (three[2] as Enemy).dead or (three[2] as Enemy).hp < full),
			str(three.map(func(e: Variant) -> Variant: return (e as Enemy).hp if is_instance_valid(e) else 0)))
	_check("쓰러진 적은 요원의 몫이다", GameState.score > score)
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Enemy).queue_free()
	await _ticks(260)
	var mid := g._ends[1] as CondensateDrip
	p.global_position = Vector2(1500.0, 599.0)
	_clear_foes()                              # 뒤이어 내려온 적까지 치운다
	await _ticks(60)
	_check("적이 없으면 VEIL의 물은 쏟아지지 않는다", mid.front() == -INF)
	GameState.player_hp = 3
	mid.pour()
	await _ticks(40)
	_check("VEIL의 물은 요원을 다치게 하지 않는다", GameState.player_hp == 3, str(GameState.player_hp))
	await _ticks(220)
	# 저격수가 겨누면 요원과의 사이에 김이 일고, 겨누던 선이 사라진다
	p.global_position = Vector2(1430.0, 599.0)
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Enemy).queue_free()
	await _ticks(2)
	var far: Enemy = room.put("sniper", Vector2(1890.0, 599.0), {"face": -1, "post": true})
	var aimed: bool = false
	var veiled: bool = false
	for i in 330:
		await _ticks(1)
		aimed = aimed or far.behavior.is_telegraphing()
		if aimed and SteamCloud.hides(far.global_position + Vector2(0.0, -20.0), p.global_position + Vector2(0.0, -28.0)):
			veiled = veiled or not far.behavior.is_telegraphing()
		if veiled:
			break
	_check("저격수가 겨누면 VEIL이 김을 쳐서 겨누던 선을 지운다", aimed and veiled and GameState.player_hp == 3, "겨눔 %s, 가림 %s, 체력 %d" % [aimed, veiled, GameState.player_hp])
	stage.queue_free()
	await _frames(3)

# 화물 추. 옛 VEIL 이 쥔 동안에는 밑에 멈춰 선 것만 깔리고, 내내 달리면 벗어난다. 배전함을 뜯으면 밑의 적을 깔고, 그 뒤로는 요원을 위층까지 태워 올린다.
func _cable_weight_case() -> void:
	var stage: Stage = await _boot("route_warehouse", 3) as Stage
	var room := stage.hall as CutRoom
	_check("물류 창고의 첫 칸은 배전함 하나가 추 셋을 거느린다", room != null and room.devices.size() == 1 and (room.devices[0] as CutWeight)._ends.size() == 3)
	if room == null or room.devices.is_empty():
		stage.queue_free()
		return
	var g := room.devices[0] as CutWeight
	var p: Player = stage.player as Player
	var first: CutLoad = g.load_of(0)
	var second: CutLoad = g.load_of(1)
	_clear_foes()
	GameState.player_hp = 3
	p.global_position = Vector2(560.0, 599.0)
	p.velocity = Vector2.ZERO
	await _ticks(20)
	Input.action_press("move_right")
	var fell: bool = false
	for i in 200:
		await _ticks(1)
		fell = fell or first.st == CutLoad.S.DOWN
		if p.global_position.x > 1180.0:
			break
	Input.action_release("move_right")
	_check("추 밑을 내내 달려 지나가면 추가 떨어져도 다치지 않는다", fell and GameState.player_hp == 3, "떨어짐 %s, 체력 %d" % [fell, GameState.player_hp])
	p.set_physics_process(false)
	p.velocity = Vector2.ZERO
	p.global_position = Vector2(1180.0, 599.0)
	await _ticks(140)
	p.global_position = Vector2(second.position.x + 20.0, 599.0)      # 첫 추의 밑은 벨트라 가만히 있어도 실려 나간다
	p.set_physics_process(true)
	var near: Enemy = room.put("patrol", Vector2(second.position.x - 34.0, 599.0), {"face": -1, "post": true})      # 요원에게 등을 보이고 섰다
	var spry: int = near.hp
	for i in 80:
		await _ticks(1)
		if second.st == CutLoad.S.DOWN:
			break
	_check("요원을 노린 추가 덜컹거리면 곁의 경비는 비켜선다", is_instance_valid(near) and not near.dead and near.hp == spry)
	_clear_foes()
	var out: float = absf(p.global_position.x - second.position.x)
	_check("추 밑에 멈춰 서 있으면 한 칸을 잃고 옆으로 밀려난다", GameState.player_hp == 2 and out >= CutLoad.BODY.x * 0.5 + 13.0 and p.global_position.y < 602.0, "체력 %d, 떨어진 거리 %d, y %d" % [GameState.player_hp, int(out), int(p.global_position.y)])
	p.set_physics_process(false)
	p.global_position = Vector2(1180.0, 599.0)
	await _ticks(140)
	var guard: Enemy = room.put("patrol", Vector2(1610.0, 599.0), {"face": 1, "post": true})
	var score: int = GameState.score
	await _ticks(70)
	_check("옛 VEIL의 추는 경비를 보고 떨어지지 않는다", is_instance_valid(guard) and not guard.dead and second.st == CutLoad.S.HANG)
	_clear_foes()
	await _ticks(140)
	# 폭탄병은 추의 바로 곁, 순찰병 하나는 추에서 벗어난 자리에 세운다. 깔린 폭탄병이 터지며 함께 쓰러져야 한다
	var set_up: Array = [room.put("bomber", Vector2(1560.0, 599.0), {"face": 1, "post": true}), room.put("patrol", Vector2(1665.0, 599.0), {"face": 1, "post": true}), room.put("patrol", Vector2(1484.0, 599.0), {"face": 1, "post": true})]
	for e: Enemy in set_up:
		e.set_physics_process(false)      # 제 발로 자리를 벗어나지 않게 세워 둔다
	g.box.touch()
	await _ticks(3)
	await _ticks(100)
	_check("이어받는 순간 추가 떨어져 곁의 적이 쓰러지고, 깔린 폭탄병이 터져 둘레까지 쓰러진다", g.ours and set_up.all(func(e: Variant) -> bool: return not is_instance_valid(e) or (e as Enemy).dead),
			str(set_up.map(func(e: Variant) -> Variant: return [(e as Enemy).hp, int((e as Enemy).global_position.x)] if is_instance_valid(e) else 0)))
	_check("쓰러진 적은 요원의 몫이다", GameState.score > score)
	_clear_foes()
	GameState.player_hp = 3
	p.global_position = Vector2(1200.0, 599.0)
	await _ticks(200)
	_check("이어받은 추는 낮게 매달려 남는다", second.st == CutLoad.S.HANG and absf(second.bottom() - (600.0 - CutLoad.LOW)) < 2.0, "밑면 %d" % int(second.bottom()))
	p.global_position = Vector2(second.position.x, 599.0)
	await _ticks(3)
	guard = room.put("patrol", Vector2(second.position.x + 34.0, 599.0), {"face": 1, "post": true})
	await _ticks(30)
	_check("요원이 밑에 있으면 적이 있어도 추를 떨어뜨리지 않는다", second.st == CutLoad.S.HANG and is_instance_valid(guard) and not guard.dead)
	p.global_position = Vector2(1200.0, 599.0)
	await _ticks(60)
	_check("요원이 비켜서면 적 위로 떨어진다", not is_instance_valid(guard) or guard.dead)
	await _ticks(200)
	GameState.player_hp = 3
	var ride: Array = await _ride_load(p, second, 238.0)
	_check("추를 딛고 서면 위층 발판의 높이까지 올라가고, 요원이 끼거나 떨어지지 않는다", absf(second.top() - 238.0) < 2.0 and bool(ride[0]) and GameState.player_hp == 3, "윗면 %d, 내내 딛고 섬 %s" % [int(second.top()), ride[0]])
	p.global_position = Vector2(1800.0, 237.0)
	await _ticks(200)
	_check("요원이 내리면 도로 낮게 내려온다", absf(second.bottom() - (600.0 - CutLoad.LOW)) < 2.0, "밑면 %d" % int(second.bottom()))
	# 배전함 없이 혼자 선 추(승강장). 깨우기 전에는 멎어 있고, 깨우면 이어받은 추와 똑같이 움직인다
	_clear_foes()
	var lone: CutWeight = CutWeight.asleep(room, Vector2(340.0, 600.0))
	var it: CutLoad = lone.load_of()
	var was: float = it.position.y
	p.global_position = Vector2(170.0, 599.0)
	await _ticks(20)
	guard = room.put("patrol", Vector2(340.0, 599.0), {"face": 1, "post": true})
	guard.set_physics_process(false)
	await _ticks(90)
	var still: bool = it.position.y == was and is_instance_valid(guard) and not guard.dead
	lone.wake()
	await _ticks(150)
	_check("맡긴 추는 깨우기 전에는 멎어 있고, 깨우면 내려와 적 위로 떨어진다", still and (not is_instance_valid(guard) or guard.dead), "멎어 있음 %s" % still)
	_clear_foes()
	GameState.player_hp = 3
	await _ticks(200)
	ride = await _ride_load(p, it, 600.0 - CutLoad.LIFT)
	lone.sleep()
	await _ticks(60)
	var at: float = it.position.y
	await _ticks(30)
	_check("요원이 탄 채로 맡긴 추를 멎게 해도 그 자리에 서 있을 뿐 떨어지거나 끼지 않는다", it.position.y == at and p.is_on_floor() and absf(p.global_position.y - it.top()) < 4.0, "윗면 %d, 요원 %d" % [int(it.top()), int(p.global_position.y)])
	stage.queue_free()
	await _frames(3)

	# 끊기로 한 추는 쇠줄이 끊어져 한 번 떨어지고, 그 자리에 디딤돌로 남는다
	stage = await _boot("route_warehouse", 3, func() -> void: GameState.hold(["weight"], 2)) as Stage
	room = stage.hall as CutRoom
	g = room.devices[0] as CutWeight
	p = stage.player as Player
	p.set_physics_process(false)
	p.clear_protect = true
	p.global_position = Vector2(1180.0, 599.0)
	_clear_foes()
	second = g.load_of(1)
	guard = room.put("patrol", Vector2(second.position.x + 10.0, 599.0), {"face": 1, "post": true})
	guard.set_physics_process(false)
	score = GameState.score
	g.box.touch()
	await _ticks(3)
	await _ticks(240)
	var lies: Callable = func(w: Node2D) -> bool: return (w as CutLoad).st == CutLoad.S.DOWN and absf((w as CutLoad).bottom() - 600.0) < 1.0
	_check("끊기로 한 추는 떨어져 적을 깔고 그 자리에 누워 있다", not g.ours and g._ends.all(lies) and (not is_instance_valid(guard) or guard.dead) and GameState.score > score)
	guard = room.put("patrol", Vector2(second.position.x + 200.0, 599.0), {"face": -1})
	await _ticks(120)
	_check("다시는 움직이지 않고, VEIL이 약속을 지켰다고 말한다", g._ends.all(lies) and GameState.said_this_run.has("kept_word"), str(GameState.said_this_run))
	stage.queue_free()
	await _frames(3)

func _clear_foes() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Enemy).queue_free()

# 추에 올라타 윗면이 to 에 닿거나 5초가 지날 때까지 기다린다. [내내 딛고 섰는가]
func _ride_load(p: Player, w: CutLoad, to: float) -> Array:
	p.velocity = Vector2.ZERO
	p.global_position = Vector2(w.position.x, w.top() - 4.0)
	p.set_physics_process(true)
	await _ticks(6)
	var on: bool = true
	for i in 300:
		await _ticks(1)
		on = on and absf(p.global_position.y - w.top()) < 5.0
		if absf(w.top() - to) < 1.0:
			break
	return [on]

func _sniper_at(at: Vector2) -> Enemy:
	for e in get_tree().get_nodes_in_group("enemy"):
		if (e as Enemy).behavior.id == "sniper" and (e as Enemy).global_position.distance_to(at) < 40.0:
			return e as Enemy
	return null

# 점프에는 키가 여럿 묶여 있다. 하나를 누르고 있는 채로 다른 키를 눌러도 뛰어야 한다. 전에는 W 를 누른 채 누른 Space 가 먹지 않았다(2026-12-26 사용자).
func _two_keys_case() -> void:
	var stage: Node = await _boot("route_subway_old", 2, Callable(), 0)
	var p: Player = get_tree().get_first_node_in_group("player") as Player
	p.clear_protect = true
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Node).queue_free()
	await get_tree().create_timer(0.6).timeout
	var hold: InputEventKey = _key(KEY_UP)
	hold.pressed = true
	Input.parse_input_event(hold)
	await get_tree().create_timer(0.1).timeout
	_check("위 방향키로 뛴다", p.velocity.y < 0.0, str(p.velocity.y))
	await get_tree().create_timer(1.2).timeout
	_check("누르고 있어도 저절로 다시 뛰지 않는다", p.is_on_floor())
	await _press_once(KEY_SPACE)
	_check("위 방향키를 누른 채 Space 를 눌러도 뛴다", not p.is_on_floor() and p.velocity.y < 0.0, str(p.velocity.y))
	_check("한 번 누르면 한 번만 뛴다", p.jumps_used == 1, str(p.jumps_used))
	var up: InputEventKey = _key(KEY_UP)
	up.pressed = false
	Input.parse_input_event(up)
	await get_tree().create_timer(1.4).timeout
	await _press_once(KEY_W)
	_check("W 는 점프가 아니다", p.is_on_floor(), str(p.velocity.y))
	# W 를 뺀 것은 저장된 파일에도 미친다. 스스로 고친 배정은 그대로 둔다.
	var path_was: String = SettingsStore.path
	SettingsStore.path = "user://smoke_keys.cfg"
	for was in [[KEY_W, KEY_SPACE, KEY_Z, KEY_UP], [KEY_W, KEY_X], [KEY_E, KEY_W, KEY_Z], [KEY_W]]:
		var cf := ConfigFile.new()
		cf.set_value("meta", "version", 4)
		cf.set_value("input", "jump", (was as Array).map(func(c: int) -> Dictionary: return {"type": "key", "code": c}))
		SaveFile.write(cf, SettingsStore.path)
		SettingsStore.load_settings()
		var w: InputEventKey = _key(KEY_W)
		var stays: bool = (was as Array)[0] != KEY_W or (was as Array).size() == 1
		_check("저장된 배정 %s 에서 W 는 %s" % [str((was as Array).map(OS.get_keycode_string)), "남는다" if stays else "빠진다"],
			InputMap.event_is_action(w, "jump") == stays and InputMap.action_get_events("jump").size() == (was as Array).size() - (0 if stays else 1))
	SaveFile.erase(SettingsStore.path)
	SettingsStore.path = path_was
	InputMap.load_from_project_settings()
	stage.queue_free()
	await get_tree().process_frame

func _press_once(code: Key) -> void:
	for down in [true, false]:
		var e: InputEventKey = _key(code)
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().physics_frame
		await get_tree().physics_frame
		await get_tree().physics_frame

# ㊻ VEIL 이 말로 알리는 방향. 8월 15일부터 12월 24일까지 거리 조건 둘이 어긋나 한 번도 나오지 않았는데, 나오는지 세는 검사가 없어 아무도 몰랐다.
# 앞에서 오는 적은 곧 눈에 들어오니 말하지 않고, 등 뒤와 위아래의 적만 한 번씩 말한다.
func _veil_call_case() -> void:
	var stage: Node = await _boot("route_subway_old", 2, Callable(), 0)      # 열차도 배전함도 없는 방에서 본다. 세워 둔 적이 열차에 치이거나 VEIL 의 포탑에 맞지 않는다
	var sight: VeilSight = (stage.get("veil_beats") as Object).get("_veil_sight") as VeilSight
	var p: CharacterBody2D = get_tree().get_first_node_in_group("player") as CharacterBody2D
	p.set("clear_protect", true)
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Node).queue_free()
	GameState.learn("marks")
	var heard: Array = []
	sight.veil_calls_threat.connect(func(line: String, _who: Node2D) -> void: heard.append(line))
	Engine.time_scale = 8.0
	await get_tree().create_timer(VeilSight.MIN_CALL_TIME + 1.0).timeout
	var seen: Rect2 = get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	var foe: CharacterBody2D = _stand_still(stage, Vector2(seen.end.x + 120.0, p.global_position.y))
	await get_tree().create_timer(4.0).timeout
	_check("앞에서 오는 적은 말하지 않는다", int(p.get("facing")) == 1 and heard.is_empty(), str(heard))
	foe.global_position.x = seen.position.x - 120.0
	await get_tree().create_timer(4.0).timeout
	_check("등 뒤의 적은 말로 알린다", heard.size() == 1 and str(heard[0]).contains(Loc.t("왼쪽")), str(heard))
	await get_tree().create_timer(VeilSight.CALL_COOLDOWN + 4.0).timeout
	_check("같은 적을 되풀이해 말하지 않는다", heard.size() == 1, str(heard))
	_stand_still(stage, Vector2(p.global_position.x, seen.position.y - 120.0))
	await get_tree().create_timer(4.0).timeout
	_check("한 방에서는 한 번만 말로 짚는다", heard.size() == VeilSight.CALLS, str(heard))
	sight._called = 0
	await get_tree().create_timer(4.0).timeout
	_check("머리 위의 적은 말로 알린다", heard.size() == 2 and str(heard[-1]).contains(Loc.t("위쪽")), str(heard))
	Engine.time_scale = 1.0
	stage.queue_free()
	await get_tree().process_frame

# 폰의 자막은 한 줄이 스무 글자쯤이다(배율 1.1, 양옆에 단추). 방에 들어서자마자 뜨는 말도 그 폭에 맞춰 접히고, 붙어 다니는 낱말은 갈라지지 않는다.
func _phone_words_case() -> void:
	const LINES: Array = ["문이 잠겼어요. 경비가 들어오는 문마다 배전함이 하나씩 있네요.", "경비가 차단기를 보러 옵니다. 지나가게 두고 뒤에서 쏘세요. 조준은 제가 합니다.",
		"심장부입니다. 드라이브 옆에 신호가 하나 더 있어요. 먼저 와 있었네요.", "저격수가 있어도 저한테는 안 보여요. 높은 데를 봐 주세요.",
		"총소리가 나면 경비가 모여들어요. 굳이 안 쏴도 되는 데서는 그냥 지나가세요.", "빔이 지나갈 때만 열리는 문입니다. 빔 바로 뒤에 붙어 가세요.",
		"드라이브가 여기 없어요. 더 안쪽이에요. 제가 위치를 잘못 알았습니다. ...죄송합니다."]
	const TIED: Array = ["지나갈|수", "안|쏘고", "하나|더", "안|보입니다.", "지나가게|두고", "봐|주세요.", "지나갈|때만", "바로|뒤에"]
	var win: Window = get_window()
	var was: float = win.content_scale_factor
	var finger: int = OrientationGuard._touch_cached
	OrientationGuard._touch_cached = 1
	win.content_scale_factor = OrientationGuard.MENU_UI_SCALE
	OrientationGuard.fit(true)
	var box: TalkBox = TalkBox.bottom()
	add_child(box)
	var room: float = box._room()
	_check("방으로 들어가기 앞에서 화면의 배율이 방의 것으로 바뀐다", is_equal_approx(win.content_scale_factor, OrientationGuard.PLAY_UI_SCALE) and room > 340.0, "배율 %.2f, 한 줄 %.0fpx" % [win.content_scale_factor, room])
	# 앞 장면은 떨어졌고 새 장면은 아직 붙지 않은 때
	var here: Node = get_tree().current_scene
	get_tree().current_scene = null
	OrientationGuard._process(0.0)
	get_tree().current_scene = here
	_check("장면이 바뀌는 사이에 메뉴의 배율로 되돌아가지 않는다", is_equal_approx(win.content_scale_factor, OrientationGuard.PLAY_UI_SCALE), "배율 %.2f" % win.content_scale_factor)
	var wide: Array = []
	var torn: Array = []
	var lost: Array = []
	for body: String in LINES:
		var rows: PackedStringArray = UiKit.fold(body, UiKit.BODY, room, TalkLine.most()).split("\n")
		for k in rows.size():
			if UiKit.text_width(rows[k], UiKit.BODY) > room:
				wide.append(rows[k])
			if k > 0 and "%s|%s" % [rows[k - 1].get_slice(" ", rows[k - 1].get_slice_count(" ") - 1), rows[k].get_slice(" ", 0)] in TIED:
				torn.append("%s / %s" % [rows[k - 1], rows[k]])
		if " ".join(rows).replace(".", "").replace("  ", " ") != body.replace(".", "") or rows.size() > 3:      # 마침표는 빠진다(Loc.bare)
			lost.append(" / ".join(rows))
	_check("폰의 자막은 모든 줄이 폭에 들어간다", wide.is_empty(), str(wide))
	_check("붙어 다니는 낱말은 줄이 갈라지지 않는다", torn.is_empty(), str(torn))
	_check("접어도 글은 그대로이고 세 줄을 넘지 않는다", lost.is_empty(), str(lost))
	# 미리 적어 둔 줄바꿈은 접을 때에도 지킨다. 폭에 들어가면 손대지 않는다.
	var two: String = "저 배전함을 그대로 두시면 포탑하고 열차는 앞으로 제가 맡겠습니다.\n쏘셔도 됩니다. 그러면 저도 못 씁니다."      # 두 줄에 넘치게 지어낸 말
	var kept: String = UiKit.fold(two, UiKit.BODY, room, TalkLine.most())
	_check("적어 둔 줄바꿈을 지나쳐 두 문장을 잇지 않는다", kept.ends_with("맡겠습니다\n쏘셔도 됩니다  그러면 저도 못 씁니다") and kept.count("\n") == 2, kept)
	_check("폭에 들어가는 글은 적어 둔 대로 둔다", UiKit.fold(two, UiKit.BODY, 900.0) == Loc.bare(two))
	box.queue_free()
	OrientationGuard._touch_cached = finger
	win.content_scale_factor = was
	await get_tree().process_frame

# VEIL 의 말은 화면에 있는 것에 매인다(StageSubtitles.tell). 전에는 시계와 자리에만 매여, 화면에 없는 드론을 설명하고 이미 부순 장치를 부수라고 했다.
func _speech_case() -> void:
	var stage: Stage = await _boot("route_subway_old", 2, Callable(), 0) as Stage
	var sight: VeilSight = stage.veil_beats._veil_sight
	var p: Player = stage.player as Player
	p.clear_protect = true
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Node).queue_free()
	var subs: StageSubtitles = stage.subtitles
	subs._purge_subtitles()
	await get_tree().create_timer(1.0).timeout
	var now_up: Callable = func() -> String:
		var top: TalkLine = subs._talk.newest() if is_instance_valid(subs._talk) else null
		return top._raw if top != null else ""
	var seen: Rect2 = get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	var foe: CharacterBody2D = _stand_still(stage, Vector2(seen.end.x + 300.0, p.global_position.y))
	subs.tell("저 경비를 보십시오.", 3.0, foe)
	await get_tree().create_timer(1.0).timeout
	_check("화면 밖에 있는 것을 두고는 말하지 않는다", now_up.call() == "", str(now_up.call()))
	foe.global_position.x = p.global_position.x + 300.0
	await get_tree().create_timer(0.4).timeout
	_check("화면에 들어오면 말하고 실이 그것에 닿는다", now_up.call() == "저 경비를 보십시오" and sight._held == foe, str(now_up.call()))
	subs.tell("다음 말입니다.", 3.0)
	await get_tree().create_timer(0.3).timeout
	_check("앞의 말을 읽는 동안에는 다음 말이 기다린다", now_up.call() == "저 경비를 보십시오", str(now_up.call()))
	await get_tree().create_timer(2.2).timeout
	_check("다 읽을 때가 되면 다음 말이 나오고 실은 거둔다", now_up.call() == "다음 말입니다" and (sight._held_at < 0.0 or sight._t - sight._held_at >= sight._held_for), str(now_up.call()))
	var gone: CharacterBody2D = _stand_still(stage, Vector2(seen.end.x + 300.0, p.global_position.y))
	subs.tell("저 경비는 이미 쓰러졌습니다.", 3.0, gone)
	await get_tree().process_frame
	gone.queue_free()
	await get_tree().create_timer(2.0).timeout
	_check("가리키던 것이 사라지면 말하지 않는다", subs._waiting.is_empty() and now_up.call() != "저 경비는 이미 쓰러졌습니다", str(now_up.call()))
	# 되도록 말하지 않는다(2026-12-26). 거드는 말은 막혀 있을 때에만, 설명은 평생 한 번만 한다.
	subs._purge_subtitles()
	await get_tree().create_timer(0.6).timeout
	var solved: Array = [false]
	subs.tell("거드는 말입니다.", 2.0, foe, {"hint": 1.5, "topic": "smoke", "over": func() -> bool: return solved[0]})
	await get_tree().create_timer(1.0).timeout
	_check("거드는 말은 바로 하지 않는다", now_up.call() == "", str(now_up.call()))
	await get_tree().create_timer(1.0).timeout
	_check("보고도 풀지 못하고 있으면 거든다", now_up.call() == "거드는 말입니다" and GameState.knows("smoke"), str(now_up.call()))
	subs._purge_subtitles()
	await get_tree().create_timer(0.6).timeout
	subs.tell("거드는 말입니다.", 2.0, null, {"topic": "smoke"})
	subs.tell("그새 풀었습니다.", 2.0, foe, {"hint": 1.0, "over": func() -> bool: return solved[0]})
	await get_tree().create_timer(0.5).timeout
	solved[0] = true
	await get_tree().create_timer(1.5).timeout
	_check("이미 들은 설명과 스스로 푼 일은 말하지 않는다", now_up.call() == "" and subs._waiting.is_empty(), str(now_up.call()))
	stage.queue_free()
	await get_tree().process_frame

# 판이 멈추면 그 전에 난 소리의 자막은 감추고 시간도 멈춘다. 메뉴에서 켜 보는 예시는 그대로 보인다.
func _caption_halt_case() -> void:
	var was: bool = GameState.sfx_captions
	GameState.sfx_captions = true
	Accessibility.call("_on_sfx_played", "gate_unlock")
	await get_tree().create_timer(0.3).timeout
	var list: Array = Accessibility.get("_captions")
	var line: Dictionary = list[list.size() - 1]
	var box: CanvasItem = line["box"]
	_check("판이 움직일 때는 소리 자막이 보인다", box.visible)
	get_tree().paused = true
	await get_tree().create_timer(3.0).timeout
	_check("일시정지 창 위에는 소리 자막이 남지 않는다", is_instance_valid(box) and not box.visible)
	Accessibility.preview_caption()
	await get_tree().create_timer(0.2).timeout
	list = Accessibility.get("_captions")
	var last: Dictionary = list[list.size() - 1]
	var sample: CanvasItem = last["box"]
	_check("메뉴에서 켜 보는 예시는 보인다", sample != box and sample.visible)
	get_tree().paused = false
	await get_tree().create_timer(0.2).timeout
	_check("이어서 하면 남은 시간만큼 다시 보인다", is_instance_valid(box) and box.visible)
	GameState.sfx_captions = was

# 불이 꺼진 방. 차단기를 내리면 방전이 멎고 문이 열린다. 적은 부채꼴 밖의 요원을 못 보고, 총구의 불빛은 본다.
func _lights_out_case() -> void:
	var stage: Stage = await _boot("route_substation", 4, Callable(), 2) as Stage
	var p: CharacterBody2D = get_tree().get_first_node_in_group("player") as CharacterBody2D
	p.set("clear_protect", true)
	p.set_physics_process(false)
	p.global_position = Vector2(1240.0, stage.GROUND_Y)
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Node).queue_free()
	await get_tree().process_frame
	var foe: Enemy = _stand_still(stage, Vector2(1640.0, stage.GROUND_Y)) as Enemy
	foe.dir = -1
	_check("불이 켜져 있으면 400px 앞을 본다", _looks(foe, p, 0.2) == EnemySenses.Mood.NOTICING, "")
	_looks(foe, p, 1.0)
	stage.mid_gate._open_mid_gate()
	await get_tree().process_frame
	_check("차단기를 내리면 불이 꺼진다", LightsOut.on and stage._mid_gate_opened, "")
	_check("싸우던 적이 요원을 놓친다", foe.senses.mood == EnemySenses.Mood.LOST and foe.has_node("NoticeMark"), str(foe.senses.mood))
	var sparks: int = 0
	for a in get_tree().get_nodes_in_group("electric_arc"):
		sparks += int((a as ElectricArc).is_physics_processing())
	_check("방전이 모두 멎는다", sparks == 0, str(sparks))
	foe.dir = -1
	_check("어둠 속에서는 400px 앞을 못 본다", _looks(foe, p, 1.0) == EnemySenses.Mood.LOST, "")
	LightsOut.flash()
	_check("총구의 불빛은 본다", _looks(foe, p, 0.1) == EnemySenses.Mood.NOTICING and LightsOut.caught, "")
	LightsOut.flash_t = 0.0
	_check("자리를 옮긴 요원을 놓친다", _looks(foe, p, EnemySenses.NOTICE_TIME + LightsOut.LOSE + 0.2) == EnemySenses.Mood.LOST, "")
	p.global_position.x = foe.global_position.x + 180.0
	_check("등 뒤로 지나가면 모른다", _looks(foe, p, 1.0) == EnemySenses.Mood.LOST, "")
	p.global_position.x = foe.global_position.x - 180.0
	_check("부채꼴에 들어가면 들킨다", _looks(foe, p, 0.1) == EnemySenses.Mood.NOTICING, "")
	Engine.time_scale = 6.0
	await get_tree().create_timer(8.0).timeout
	Engine.time_scale = 1.0
	_check("VEIL 이 방을 끝까지 그린다", LightsOut.wave_r == INF and LightsOut.dark > 0.99, "%.0f %.2f" % [LightsOut.wave_r, LightsOut.dark])
	_check("VEIL 이 말한 뒤로는 어두운 방의 규칙이 이 방을 맡고, 서 있던 적이 경비가 된다", NightRules.on and stage.night.breaker.taken and foe in stage.night.living(), "")
	stage.night.alarm._raise(p as Player)
	await _frames(30)
	_check("무전이 끝나도 불은 켜지지 않는다", stage.night.alarm.times == 1 and not stage.night.alarm.on and stage.night.alarm.glow == 0.0 and LightsOut.dark > 0.99, "%.2f" % LightsOut.dark)
	stage.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	_check("방을 떠나면 불이 다시 켜져 있고 어두운 방의 규칙도 남지 않는다", not LightsOut.on and LightsOut.dark == 0.0 and not NightRules.on, "")

# 이 적의 눈을 secs 초 동안 돌려 보고, 그 뒤의 마음을 돌려준다.
func _looks(foe: Enemy, p: Node2D, secs: float) -> int:
	for i in int(secs * 60.0):
		foe.senses.tick(1.0 / 60.0, p)
	return foe.senses.mood

func _stand_still(stage: Node, at: Vector2) -> CharacterBody2D:
	var foe: CharacterBody2D = stage.call("_spawn_enemy", 0, at) as CharacterBody2D
	foe.set_physics_process(false)
	foe.set_process(false)
	foe.global_position = at
	return foe

# ─── 본편의 어두운 방(StageNight) ───
# 어느 방으로 보아도 같으므로 첫 방에서 본다. 요원은 놓아둔 자리에 그대로 서 있는다.
const DARK_ROOM: String = "route_parking_lot"

func _dark_room(pre: Callable = Callable()) -> Stage:
	var stage: Stage = await _boot(DARK_ROOM, 1, pre) as Stage
	stage.player.set_physics_process(false)
	return stage

func _real(secs: float) -> void:
	await get_tree().create_timer(secs, true, false, true).timeout

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _orbs() -> int:
	return get_tree().get_nodes_in_group("exp_orb").size()

func _dark_fall_case() -> void:
	var stage: Stage = await _dark_room(func() -> void: GameState.skills["shield"] = 1)
	var p: Player = stage.player as Player
	var room: StageNight = stage.night
	var acts: Array = stage._map_data["night"]["acts"]
	_check("본편의 어두운 방에는 경험치와 점수가 그대로 보인다", NightRules.on and not NightRules.trial and stage.hud.xp_bar.is_visible_in_tree() and stage.hud.score_label.is_visible_in_tree())
	var born: int = GameState.stage_enemies_spawned
	var orbs: int = _orbs()
	var kills: int = GameState.kills_total
	var full: int = GameState.player_hp
	room.silence(room._guards[0])
	await _frames(3)
	_check("경비를 처음 쓰러뜨리면 다른 방의 적처럼 구슬과 점수를 준다", _orbs() == orbs + 1 and GameState.kills_total == kills + 1, "구슬 %d, 처치 %d" % [_orbs() - orbs, GameState.kills_total - kills])
	_die_now()
	stage._on_xp_collected(true)
	await _frames(4)
	_check("쓰러지는 사이에는 레벨업 화면이 뜨지 않는다", room.down() and stage.levelup_overlay == null and not get_tree().paused)
	await _real(1.0)
	_check("쓰러지면 그 만남의 처음에 다시 선다", p.global_position.distance_to(acts[0]["start"]) < 4.0 and stage.death.screen == null and GameState.death_count == 0,
		"%s, 사망 화면 %s, 쓰러진 기록 %d" % [str(p.global_position), str(stage.death.screen), GameState.death_count])
	_check("체력은 만남을 시작할 때의 것이다", GameState.player_hp == full, "%d / %d" % [GameState.player_hp, full])
	_check("비상 부활은 쓰이지 않고 남는다", GameState.has_skill("shield") and not p.shield_spent)
	await _real(1.0)
	_check("다시 서서 숨을 돌린 뒤에 레벨업 화면이 뜬다", stage.levelup_overlay != null and get_tree().paused)
	if stage.levelup_overlay != null:
		LevelUpOverlay._finish(stage.levelup_overlay, "", stage._on_levelup_picked)
	await _frames(2)
	room.silence(room._guards[0])
	await _frames(3)
	_check("한 번 준 경비는 다시 잡아도 주지 않고, 떨어진 구슬은 그대로 있다", _orbs() == orbs + 1 and GameState.kills_total == kills + 1,
		"구슬 %d, 처치 %d" % [_orbs() - orbs, GameState.kills_total - kills])
	room.silence(room._guards[1])
	await _frames(3)
	_check("아직 주지 않은 경비는 다시 선 뒤에도 준다", _orbs() == orbs + 2 and GameState.kills_total == kills + 2, "구슬 %d, 처치 %d" % [_orbs() - orbs, GameState.kills_total - kills])
	_check("다시 선 경비를 이 방의 적의 수에 또 넣지 않는다", GameState.stage_enemies_spawned == born, "%d → %d" % [born, GameState.stage_enemies_spawned])
	GameState.player_hp = 1
	await _dark_act(p, acts, 1)
	_die_now()
	await _real(1.2)
	_check("체력 하나로 시작한 만남에서 쓰러지면 둘로 선다", room.now == 1 and GameState.player_hp == 2, "만남 %d, 체력 %d" % [room.now, GameState.player_hp])
	await _dark_act(p, acts, 2)
	GameState.player_hp = 3
	await _frames(2)
	_die_now()
	await _real(1.2)
	_check("만남의 도중에 채운 체력은 쓰러져도 남는다", room.now == 2 and GameState.player_hp == 3, "만남 %d, 체력 %d" % [room.now, GameState.player_hp])
	kills = GameState.kills_total
	orbs = _orbs()
	room.alarm._raise(p)
	Engine.time_scale = 4.0
	await get_tree().create_timer(3.0).timeout
	Engine.time_scale = 1.0
	var came: int = room.alarm.crew.size()
	for e in room.alarm.crew.duplicate():
		(e as Enemy).take_damage(99, 0)
	await _frames(3)
	_check("달려온 증원은 아무것도 주지 않는다", came > 0 and GameState.kills_total == kills and _orbs() == orbs and GameState.stage_enemies_spawned == born, "증원 %d" % came)
	var song: String = BgmPlayer.asked
	stage.queue_free()
	await _frames(4)
	_check("방을 나가면 규칙이 꺼진다", not NightRules.on and NightRules.stage == null and not LightsOut.on and not ActorRig.stay and Engine.time_scale == 1.0)
	_check("방을 나가면 음악과 효과음이 제자리로 돌아온다", not BgmPlayer.aside and BgmPlayer._extra_db == 0.0 and not SfxPlayer.tap.is_valid() and NightSound.live == null
		and song != "" and BgmPlayer._current_track == song, "곡 %s, 크기 %.1f" % [BgmPlayer._current_track, BgmPlayer._extra_db])

# 요원을 만남 i 로 옮기고, 그 만남에서 쓰러졌다가 다시 선 것처럼 세운다. 앞선 만남의 경비는 살아 있다. 체력은 그대로 둔다.
func _dark_act(p: Player, acts: Array, i: int) -> void:
	var room: StageNight = (get_tree().get_first_node_in_group("stage") as Stage).night
	while room.now < i:                      # 만남은 걸어서 차례로 지난다
		p.global_position = Vector2(float(acts[room.now + 1]["x"]) + 10.0, (acts[room.now + 1]["start"] as Vector2).y)
		await _frames(2)
	var hp: int = GameState.player_hp
	room._restart()
	GameState.player_hp = hp
	room._keep(p)
	await _frames(3)

func _dark_shots_case() -> void:
	var stage: Stage = await _dark_room()
	var p: Player = stage.player as Player
	var room: StageNight = stage.night
	for e in room.living():
		room._forget(e)
		e.queue_free()
	await _frames(2)
	for kit: Array in [["아무 스킬도 없으면", {}, 3], ["속사", {"fire_boost": 1}, 2], ["여러 갈래", {"multishot": 2}, 3], ["다 익혀도", {"fire_boost": 3, "multishot": 3, "glide": 3}, 2]]:
		GameState.skills = kit[1]
		var front: int = await _shots_to_fell(room, p, -1)
		var back: int = await _shots_to_fell(room, p, 1)
		_check("어두운 방, %s 앞에서 %d발, 등 뒤에서 1발" % [kit[0], kit[2]], front == int(kit[2]) and back == 1, "앞 %d, 뒤 %d" % [front, back])
	NightRules.tough = 5
	GameState.skills = {"fire_boost": 1}
	var thick: int = await _shots_to_fell(room, p, -1)
	var thin: int = await _shots_to_fell(room, p, 1)
	_check("조끼가 두꺼운 방에서는 속사를 익혀도 앞에서 3발, 등 뒤에서 1발", thick == 3 and thin == 1, "앞 %d, 뒤 %d" % [thick, thin])
	NightRules.tough = NightRules.TOUGH
	var foe: Enemy = _frozen_guard(room, -1)
	foe.take_damage(2, 0)
	_check("폭발물은 방탄조끼와 상관없이 쓰러뜨린다", foe.dead)
	p.set_physics_process(true)
	GameState.skills = {"explosive": 1}
	p._refresh_skill_charges()
	await _hold_skill(4)
	_check("스킬 단추를 짧게 누르면 손전등이 켜진다", p.torch_on and not p._charging and p.skill_charges == p.skill_max_charges)
	Input.action_press("skill")
	await _ticks(20)
	_check("길게 누르면 손전등은 그대로 두고 폭발물을 겨눈다", p.torch_on and p._charging)
	Input.action_release("skill")
	await _ticks(2)
	_check("떼면 폭발물을 던진다", p.torch_on and not p._charging and p.skill_charges == p.skill_max_charges - 1)
	GameState.skills = {}
	Input.action_press("skill")
	await _ticks(2)
	_check("폭발물이 없으면 누르는 순간 손전등이 꺼진다", not p.torch_on)
	Input.action_release("skill")
	stage.queue_free()
	await _frames(3)

# 스킬이 강해지는 속도. 첫 카드 한 장으로 끝까지 모든 경비가 한 발에 쓰러지던 것(2026-12-29)이 되돌아오지 않는지 본다.
func _growth_case() -> void:
	var stage: Node = await _boot("route_back_alley", 0)
	var p: Player = get_tree().get_first_node_in_group("player") as Player
	_clear_enemies()
	var top: Array = [0, 0, 0, 0, 0]          # 막마다 카드에 나온 가장 높은 단계
	var least: int = 9
	for pair: Array in [[0, 0], [3, 1], [6, 2], [9, 3], [12, 4]]:
		GameState.current_stage = pair[0]
		for i in 60:
			var have: Dictionary = {}
			for c: Dictionary in SkillTreeData.LINES:         # 앞의 세 줄은 열린 단계를 남겨 둔다. 셋도 남지 않으면 닫힌 단계를 앞당겨 채운다
				have[c["id"]] = randi_range(0, mini(1 if have.size() < 3 else 2, int(pair[1])))
			for c: Dictionary in SkillSystem.roll_choices(have, 3, ""):
				top[pair[1]] = maxi(int(top[pair[1]]), int(c["tier"]))
	GameState.current_stage = 0
	var mixed: bool = true
	for i in 40:
		var kinds: Array = SkillSystem.roll_choices({}, 3, "").map(func(c: Dictionary) -> String: return str(c["family"]))
		mixed = mixed and kinds == [SkillTreeData.FAMILY_COMBAT, SkillTreeData.FAMILY_MOBILITY, SkillTreeData.FAMILY_SURVIVAL]
	_check("카드는 전투, 이동, 생존에서 한 장씩 나온다", mixed)
	_check("막 1에는 첫 단계만, 막 2와 3에는 둘째 단계까지, 막 4부터 셋째 단계가 나온다", top == [1, 2, 2, 3, 3], str(top))
	GameState.current_stage = 8
	var full: Dictionary = {}
	for c: Dictionary in SkillTreeData.LINES:
		full[c["id"]] = 2
		least = mini(least, SkillSystem.roll_choices(full, 3, "").size())
	_check("열린 단계를 거의 다 익혀도 카드는 세 장이다", least == 3, "%d장" % least)
	# 보통 경비(체력 3)가 몇 발에 쓰러지는가. 코앞에서 쏜다. 막 1에서 세워야 조준병이 섞이지 않는다.
	GameState.current_stage = 0
	for kit: Array in [["아무것도 없으면", {}, 3], ["속사", {"fire_boost": 1}, 3], ["속사와 다섯 갈래", {"fire_boost": 1, "multishot": 2}, 3], ["관통", {"fire_boost": 2}, 3], ["사격 강화", {"fire_boost": 3}, 2]]:
		GameState.skills = kit[1]
		var row: Array = await _row_of_guards(stage, p, 3)
		var shots: int = 0
		while shots < 6 and is_instance_valid(row[0]) and not (row[0] as Enemy).spent():
			await _pull(p)
			shots += 1
		_check("%s 보통 경비는 %d발" % [kit[0], kit[2]], shots == int(kit[2]), "%d발" % shots)
		if str(kit[0]) == "관통":
			var hurt: Array = row.map(func(n: Variant) -> int: return 3 if not is_instance_valid(n) or (n as Enemy).spent() else 3 - (n as Enemy).hp)
			_check("관통은 바로 뒤의 한 명까지만 맞힌다", hurt == [3, 3, 0], str(hurt))
		_clear_enemies()
		await _frames(3)
	stage.queue_free()
	await _frames(3)

# 요원의 앞에 보통 경비 n 명을 한 줄로 세우고 꼼짝 못 하게 한다.
func _row_of_guards(stage: Node, p: Player, n: int) -> Array:
	var out: Array = []
	for i in n:
		var e := (stage.get("waves") as StageWaves)._spawn_enemy(0, p.global_position + Vector2(90.0 + 60.0 * float(i), 0.0)) as Enemy
		e.set_physics_process(false)
		out.append(e)
	p.facing = 1
	await _frames(4)
	return out

func _pull(p: Player) -> void:
	p.attack_cd = 0.0
	p._try_attack()
	await _ticks(34)

# 첫 경비를 다시 세우고 꼼짝 못 하게 한다.
func _frozen_guard(room: StageNight, dir: int) -> Enemy:
	room._post(0)
	var e := room._guards[0] as Enemy
	e.set_physics_process(false)
	e.dir = dir
	return e

# 코앞의 경비가 쓰러질 때까지 방아쇠를 몇 번 당기는가. dir 이 -1 이면 요원을 마주 보고 있다.
# 소리 없이 쓰러뜨리는 거리보다 조금 멀고, 여러 갈래로 쏜 총알이 한 몸에 다 닿을 만큼 가깝다.
func _shots_to_fell(room: StageNight, p: Player, dir: int) -> int:
	var foe: Enemy = _frozen_guard(room, dir)
	p.global_position = foe.global_position - Vector2(NightRules.CLOSE + 12.0, 0.0)
	p.facing = 1
	await _ticks(4)
	for shot in range(1, 9):
		p.attack_cd = 0.0
		p._try_attack()
		await _ticks(20)
		if not is_instance_valid(foe) or foe.dead:
			return shot
	return 99

func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _hold_skill(n: int) -> void:
	Input.action_press("skill")
	await _ticks(n)
	Input.action_release("skill")
	await _ticks(2)

func _dark_words_case() -> void:
	GameState.explained = []
	var stage: Stage = await _dark_room()
	_check("첫 어두운 방에서는 이 방이 어떤 곳인지 들어서며 말한다", GameState.knows("dark_dark"), str(GameState.explained))
	_check("한 번 말했으면 첫 말에 다시 붙이지 않는다", stage.night.greet("가") == "가")
	stage.queue_free()
	await _frames(3)
	GameState.start_main_game()
	_check("새 판에서도 배운 것을 안다", GameState.knows("dark_dark"), str(GameState.explained))
	stage = await _dark_room()
	_check("다음 판의 어두운 방에서는 이미 배운 것을 말하지 않는다", stage.night._told.has("dark") and stage.night.greet("가") == "가" and GameState.explained.count("dark_dark") == 1, str(GameState.explained))
	stage.queue_free()
	await _frames(3)

# 무전을 치는 경비는 언제나 화면에 보여야 한다. 지나쳐 온 경비가 화면 밖에서 요원을 알아채고 무전을 치면, 누가 치는지 모르는 채로 불이 켜진다.
func _dark_call_case() -> void:
	var stage: Stage = await _dark_room()
	var room: StageNight = stage.night
	await _dark_act(stage.player as Player, stage._map_data["night"]["acts"], 1)
	await _real(0.8)
	var out: Array = room.living().filter(func(e: Enemy) -> bool: return not e.on_screen())
	var shown: Array = room.living().filter(func(e: Enemy) -> bool: return e.on_screen())
	_check("화면 안팎에 경비가 하나씩은 있다", not out.is_empty() and not shown.is_empty(), "밖 %d, 안 %d" % [out.size(), shown.size()])
	if not out.is_empty() and not shown.is_empty():
		_check("화면 밖의 경비는 무전을 치지 않는다", not room.alarm.calls(out[0]) and not room.alarm.calling)
		_check("화면에 보이는 경비는 무전을 친다", room.alarm.calls(shown[0]) and room.alarm.caller == shown[0])
	stage.queue_free()
	await _frames(3)

# 눈을 잃은 VEIL 과 지나는 방(NightRail). 등은 요원의 걸음에 맞춰 움직이므로, 화면을 세워 둔 채 요원을 정한 빠르기로 옮기며 규칙만 빨리 돌린다.
func _dark_rail_case() -> void:
	var stage: Stage = await _boot("route_escape_conceal", 14) as Stage
	var p: Player = stage.player as Player
	var room: StageNight = stage.night
	var rail: NightRail = room.rail
	var one: NightRail.Light = rail.lights[0]
	var foot: float = one.foot
	p.set_physics_process(false)
	stage.set_process(false)
	_check("이 방의 VEIL 은 바닥도 경비도 그려 주지 못한다", NightRules.blind and is_inf(LightsOut.wave_r)
		and room.living().all(func(e: Enemy) -> bool: return e.has_meta("no_marker")), "경비 %d" % room.living().size())
	p.global_position = Vector2(600.0, 850.0)
	_ride(stage, 0.0, 2.0)
	_check("요원이 다가오기 전에는 등이 꺼져 있다", not one.lit and one.glow <= 0.0)
	p.global_position = Vector2(820.0, 1090.0)
	_ride(stage, 0.0, 0.5)
	_check("요원이 다가오면 등이 켜져서 기다린다", one.lit and one.way == NightRail.Way.WAIT and one.position.x == one.span.x)

	# 걷는 사람과 대시를 섞어 달리는 사람. 어느 쪽이든 빛은 앞에 있고, 서서 기다리게 하지 않는다.
	for fast: float in [Player.SPEED, 330.0]:
		rail.calm()
		p.global_position = Vector2(1070.0, foot)
		var near: float = INF
		var far: float = 0.0
		for i in 400:
			_ride(stage, fast, 1.0 / 60.0)
			if one.way == NightRail.Way.TURN:
				break
			if one.way == NightRail.Way.GO:
				near = minf(near, one.position.x - p.global_position.x)
				far = maxf(far, one.position.x - p.global_position.x)
		_check("빛은 %d 로 가는 요원의 앞을 지킨다" % int(fast), one.way == NightRail.Way.TURN and near > NightRail.HALF + 20.0 and far < 340.0, "%.0f~%.0fpx" % [near, far])

	_meet(rail, p, 1700.0, 1880.0)
	_ride(stage, Player.SPEED, 0.6)
	_check("되돌아오는 빛을 걸어서 뚫으면 걸린다", one.way == NightRail.Way.HOLD, "차오른 정도 %.2f" % one.eye)
	_meet(rail, p, 1700.0, 1880.0)
	var most: float = 0.0
	for i in 11:                       # 대시 한 번(0.18초)
		_ride(stage, Player.DASH_SPEED, 1.0 / 60.0)
		most = maxf(most, one.eye)
	_ride(stage, Player.SPEED, 0.4)
	_check("대시로 뚫으면 걸리지 않는다", one.way == NightRail.Way.BACK and not one.inside, "가장 많이 차오른 정도 %.2f" % most)
	_meet(rail, p, 1770.0, 1930.0)
	p.hiding = true
	_ride(stage, 0.0, 1.0)
	_check("대피 칸에 숨으면 빛이 지나가도 걸리지 않는다", one.way == NightRail.Way.BACK and one.position.x < p.global_position.x - NightRail.HALF)
	p.hiding = false

	_meet(rail, p, 1700.0, 1880.0)
	_ride(stage, 0.0, 0.7)
	_check("걸리면 등이 그 자리에 멈춘다", one.way == NightRail.Way.HOLD and one.call_t > 0.0)
	_ride(stage, Player.DASH_SPEED, 0.18)
	_ride(stage, 300.0, 0.5)
	_check("빛에서 벗어나면 등이 치던 무전이 끊긴다", one.way != NightRail.Way.HOLD and one.call_t == 0.0 and not room.alarm.on)
	_meet(rail, p, 1700.0, 1880.0)
	_ride(stage, 0.0, 0.5 + NightRules.CALL + 0.2)
	_check("무전이 끝나면 경보가 울리고 등은 꺼진다", room.alarm.on and not one.lit)
	room.alarm.reset()
	LightsOut.show(1.0)

	var e: Enemy = room.living()[0]
	rail.calm()
	e.senses.dazed = 0.0               # 앞의 시험에서 빛이 스쳤다. 규칙만 돌렸으므로 경비의 시간은 흐르지 않았다
	p.global_position = Vector2(1200.0, foot)
	_ride(stage, 0.0, 0.1)
	_check("어둠 속의 경비는 겨눌 수 없다", not rail.shows(e) and e.senses.dazed <= 0.0)
	_meet(rail, p, 1200.0, e.global_position.x + 40.0)
	_ride(stage, 0.0, 0.1)
	_check("빛이 스친 경비는 드러나고 눈이 부시다", rail.shows(e) and e.senses.dazed > 0.5, "눈부심 %.2f초" % e.senses.dazed)
	stage.set_process(true)

	var acts: Array = stage._map_data["night"]["acts"]
	var late: Array = range((stage._map_data["night"]["guards"] as Array).size()).filter(func(i: int) -> bool: return bool((stage._map_data["night"]["guards"][i] as Dictionary).get("late", false)))
	_check("수색대는 처음에는 없다", late.all(func(i: int) -> bool: return room._guards[i] == null), "%d명" % late.size())
	p.hiding = true
	await _dark_act(p, acts, 2)
	for i in 300:
		if rail.hunting == 2:
			break
		await get_tree().process_frame
	var gaps: Array = late.map(func(i: int) -> float: return p.global_position.x - (room._guards[i] as Enemy).global_position.x if is_instance_valid(room._guards[i]) else -1.0)
	_check("마지막 만남에서 수색대가 등 뒤의 보이지 않는 어둠에서 들어온다", rail.hunting == 2 and gaps.all(func(gap: float) -> bool: return gap > NightRail.FAR), str(gaps.map(func(gap: float) -> int: return int(gap))))
	stage.queue_free()
	await _frames(3)
	_check("방을 나가면 눈을 잃은 규칙도 꺼진다", not NightRules.blind)

# 요원을 speed 의 빠르기로 secs 초 동안 옮기며 등의 규칙만 돌린다.
func _ride(stage: Stage, speed: float, secs: float) -> void:
	var p := stage.player as Player
	p.dash_timer = 0.1 if speed >= Player.DASH_SPEED else 0.0
	for i in maxi(1, roundi(secs * 60.0)):
		p.global_position.x += speed / 60.0
		stage.night.rail.tick(1.0 / 60.0, p)
	p.dash_timer = 0.0

# 첫 등이 되돌아오는 길이고 요원은 그 앞에 서 있다.
func _meet(rail: NightRail, p: Player, me: float, at: float) -> void:
	rail.calm()
	p.global_position = Vector2(me, rail.lights[0].foot)
	var l: NightRail.Light = rail.lights[0]
	l.woken = true
	l.lit = true
	l.glow = 1.0
	l.way = NightRail.Way.BACK
	l.v = -NightRail.BACK
	l.position.x = at

# 갈림길의 후보. 셋의 위험과 보상이 모두 같으면 고를 까닭이 없으므로, 바꿀 방이 남아 있는데도 셋이 같게 나오는 일이 없어야 한다.
# 후보 가운데 아무 길이나 골라 끝까지 걷는 판을 여럿 돌려 보고, 스테이지마다 셋이 같았던 비율을 함께 적는다.
func _route_mix_case() -> void:
	const RUNS: int = 2000
	var same: Dictionary = {}          # 스테이지 -> 셋이 같았던 횟수
	var missed: Dictionary = {}        # 그 가운데 다른 방이 남아 있던 횟수
	var broken: Array = []
	var dark: Array = []
	var train: Array = []              # 막 1 은 누구나 폐쇄 지하철로 끝난다
	var gear: Array = []               # 막 2 는 누구나 장치 셋을 하나씩 만난다
	GameState.start_main_game()
	for run in RUNS:
		seed(run)
		GameState.route_history = []
		GameState.current_route_id = ""
		var shown: bool = false
		for s in GameState.TOTAL_STAGES:
			GameState.current_stage = s
			var pool: Array = RouteData.get_route_pool_for_stage(s, GameState.route_history)
			var ids: Array = pool.map(func(r: Dictionary) -> String: return str(r["id"]))
			for q in RouteData.ALL_ROUTES:
				var room: Dictionary = q
				var id: String = str(room["id"])
				var due: bool = s in (room.get("guaranteed_in_stages", []) as Array)
				var apart: bool = RouteData._elev_jump(RouteData._route_elev(GameState.current_route_id), RouteData._route_elev_of(room))
				var had: bool = s in [3, 4, 5] and GameState.route_history.slice(3).any(func(past: Variant) -> bool: return RouteData.device_of(str(past)) == str(room.get("device", "")))
				if due and not apart and not had and not id in GameState.route_history and not id in ids:
					broken.append("STAGE %d 보장된 %s 빠짐" % [s + 1, id])
				if ids.count(id) > 1:
					broken.append("STAGE %d %s 두 번" % [s + 1, id])
			var unlit: Array = ids.filter(func(id: String) -> bool: return MapData.is_dark(id))
			shown = shown or (GameState.act_for_stage(s) == 0 and not unlit.is_empty())
			if s == 3 and not shown and str(GameState.route_history[0]) == "route_back_alley":
				dark.append("%d번째 판의 막 1에 어두운 길이 없음" % run)
			if (s == 2) != ids.has("route_subway") or (s == 2 and ids.size() != 1):
				train.append("%d번째 판의 STAGE %d %s" % [run, s + 1, ids])
			if s == 1 and ids.size() != 3:
				train.append("%d번째 판의 STAGE 2 후보가 %d곳" % [run, ids.size()])
			if not unlit.is_empty() and unlit.size() == ids.size():
				dark.append("STAGE %d 어두운 길만 있음" % [s + 1])
			if s in [3, 4, 5]:
				var here: Dictionary = {}
				for r in pool:
					here[str((r as Dictionary)["device"])] = true
				var before: Array = GameState.route_history.slice(3).map(func(past: Variant) -> String: return RouteData.device_of(str(past)))
				if here.size() != 6 - s or here.keys().any(func(k: String) -> bool: return k in before) or pool.size() < 2 or (s < 5 and pool.size() != 3):
					gear.append("%d번째 판의 STAGE %d %s 앞서 %s" % [run, s + 1, ids, before])
			var next: String = str(ids[randi() % ids.size()])
			if pool.size() == 3 and pool.all(func(r: Dictionary) -> bool: return _worth(r) == _worth(pool[0])):
				same[s] = int(same.get(s, 0)) + 1
				for again in 40:       # 같은 자리에서 여러 번 뽑아, 나올 수 있는 방을 모두 본다
					if RouteData.get_route_pool_for_stage(s, GameState.route_history).any(func(r: Dictionary) -> bool: return _worth(r) != _worth(pool[0])):
						missed[s] = int(missed.get(s, 0)) + 1
						break
			GameState.route_history.append(next)
			GameState.current_route_id = next
	randomize()
	var rates: PackedStringArray = PackedStringArray()
	for s in GameState.TOTAL_STAGES:
		if same.has(s):
			rates.append("STAGE %d %.1f%%" % [s + 1, 100.0 * float(same[s]) / float(RUNS)])
	_check("다른 방이 남아 있으면 후보 셋의 위험과 보상이 모두 같지 않다", missed.is_empty(), "셋이 같았던 비율: %s" % (", ".join(rates) if not rates.is_empty() else "없음"))
	_check("보장된 방은 빠지지 않고 같은 방이 두 번 나오지 않는다", broken.is_empty(), str(broken.slice(0, 6)))
	_check("골목에서 시작하면 막 1에서 어두운 길을 한 번은 보고, 어두운 길의 곁에는 밝은 길이 있다", dark.is_empty(), str(dark.slice(0, 6)))
	_check("막 1의 둘째에는 곁길 셋이 나오고, 셋째는 누구에게나 폐쇄 지하철이다", train.is_empty(), str(train.slice(0, 6)))
	_check("막 2의 세 스테이지에서 증기와 전기와 화물 추를 하나씩 만난다", gear.is_empty(), str(gear.slice(0, 6)))
	# 카드는 거기에서 빼앗을 장치를 적는다. 방에 놓인 배전함과 다르면 거짓말이 된다. 냉각 배관 구역의 뜨거운 물은 카드에서 증기로 친다.
	# 격리 병동에서 끊는 것은 등이지만 카드에서는 전기로 친다(act2_spine 2절, "어두운 방에서는 전기가 곧 등이다"). 등을 조명이라고 적는 막 1의 방과 갈리므로 그 방 하나만 따로 적는다.
	var kin: Dictionary = {"drip": "steam", "steam_boss": "steam"}
	var kin_here: Dictionary = {"route_ward": {"lamps": "spark"}}
	var lied: Array = []
	for q in RouteData.ALL_ROUTES:
		var rid: String = str((q as Dictionary)["id"])
		var gear_of: String = str((q as Dictionary).get("device", ""))
		if (q as Dictionary).get("lent", false) == true:      # 맡긴 판에서만 배전함이 있는 방. 끊었거나 정하지 않은 판의 카드에는 장치를 적지 않는다
			for how in [0, 2]:
				GameState.held = {gear_of: how}
				if RouteData.device_label(q) != "":
					lied.append("%s 맡기지 않은 %s" % [rid, gear_of])
			GameState.held = {gear_of: 1}
		var kinds: Array = []
		var as_card: Dictionary = kin.merged(kin_here.get(rid, {}))
		for seg in MapData.segment_count(rid):
			var here: Dictionary = MapData.room(rid, seg)
			kinds.append_array((here.get("boxes", []) as Array).map(func(b: Dictionary) -> String: return str(as_card.get(b["what"], b["what"]))))
			if str(here.get("hall", "")).get_file() in ["CutLine.gd", "CutMine.gd"]:
				kinds.append("train")
		var told: String = RouteData.device_label(q)
		GameState.held = {}
		if (told == "") != kinds.is_empty() or (told != "" and not gear_of in kinds):
			lied.append("%s %s %s" % [rid, told, kinds])
	_check("지도의 카드에 적힌 장치가 그 방의 배전함과 같다", lied.is_empty(), str(lied))
	GameState.start_main_game()

# 막 2의 끝에 붙는 지하 승강장. 언제 이어지는지, 멈췄다가 돌아와도 그 자리인지, 막의 처음부터 다시 할 때 빼앗은 장치를 도로 잃는지 본다.
# 방에서 하는 일은 tools/cut_play.py 가 봇으로 해 본다.
func _dock_case() -> void:
	GameState.start_main_game()
	var when: Array = range(GameState.TOTAL_STAGES).filter(func(s: int) -> bool:
		GameState.current_stage = s
		return GameState.dock_due())
	_check("승강장은 막 2의 마지막 스테이지에만 붙는다", when == [5], str(when))
	GameState.current_stage = 5
	var lost: Array = []
	for q in RouteData.ALL_ROUTES:
		if not RouteData._stage_in_range(q, 5):
			continue
		GameState.record_route_choice(q, "")
		var last: int = MapData.segment_count(GameState.current_route_id) - 1
		for seg in last + 1:
			GameState.current_segment = seg
			if (str(GameState.room_ahead()[0]) == GameState.DOCK) != (seg == last):
				lost.append("%s:%d" % [GameState.current_route_id, seg])
	_check("어느 장소든 마지막 방의 문이 승강장으로 이어진다", lost.is_empty(), str(lost))
	GameState.current_stage = 3
	GameState.capture_act_checkpoint()
	GameState.current_stage = 5
	GameState.take("steam")
	GameState.take("weight")
	GameState.take("steam")
	_check("빼앗은 장치는 한 번씩만 적힌다", GameState.taken == ["steam", "weight"], str(GameState.taken))
	GameState.enter_dock()
	_check("승강장에 서 있는 동안에는 문 너머에 이어지는 방이 없다", GameState.current_route_id == GameState.DOCK and GameState.room_ahead().is_empty() and not GameState.dock_due())
	_check("승강장의 이름을 안다", RouteData.place_name(GameState.current_route_id) != "" and RouteData.place_name("route_cooling") != "", RouteData.place_name(GameState.current_route_id))
	# 껐다 켜면 갈림길부터 다시 하지만, 빼앗아 둔 장치는 남아 있다.
	var cf := ConfigFile.new()
	RunStore.store_run_state(cf, "run")
	var from: String = GameState.dock_from
	GameState.leave_dock()
	_check("열차를 타면 스테이지는 지나온 장소의 것으로 셈한다", GameState.current_route_id == from and from != GameState.DOCK, GameState.current_route_id)
	_check("같은 스테이지에서 승강장이 두 번 이어지지 않는다", not GameState.dock_due())
	GameState.reset()
	_check("새 판에는 빼앗은 장치가 없다", GameState.taken.is_empty() and GameState.dock_from == "")
	RunStore.restore_run_state(cf, "run")
	_check("저장한 판을 이으면 빼앗은 장치가 그대로다", GameState.taken == ["steam", "weight"], str(GameState.taken))
	# 막 3의 첫 브리핑은 승강장에서 정한 것을 두고 말한다. 정한 것이 없으면 여느 브리핑이다.
	var said: Dictionary = {}
	for rail in [1, 2]:
		for dock in [0, 1, 2]:
			GameState.start_main_game()
			GameState.hold(["gun", "train"], rail)
			GameState.hold(["steam", "weight"], dock)
			GameState.current_stage = 6
			var usual: Array = VeilDialogue.BRIEFINGS[6]
			var line: String = VeilDialogue.get_briefing(6)
			said["%d%d" % [rail, dock]] = "" if usual.has(line) else line
			if dock > 0 and VeilDialogue.get_briefing(7) == line:
				said["7"] = line
	_check("막 3의 첫 브리핑이 맡긴 것과 끊은 것에 따라 다르다", said["10"] == "" and said["20"] == "" and said["11"] != "" and said["12"] != "" \
		and said["11"] != said["12"] and said["21"] != said["11"] and said["21"] != said["12"] and said["12"] == said["22"] and not said.has("7"), str(said))
	GameState.start_main_game()

# 무너지는 터널. 막 1에서 열차를 맡겼으면 신호기의 배전함을 끊어서, 아니면 레버를 당겨서 열차를 타고 간다. 벽에 삼켜진 칸은 없어지고, 낭떠러지에 떨어지면 건너편 턱에 올라온다.
func _mine_case() -> void:
	for kept: bool in [true, false]:
		var how: String = "맡긴 판" if kept else "끊은 판"
		var stage: Stage = await _boot("route_collapse", 11, func() -> void: GameState.hold(["gun", "train"], 1 if kept else 2)) as Stage
		var mine := stage.hall as CutMine
		_check(how + ": 갱도의 대본이 선다", mine != null and mine.ours == kept and (mine.lever == null) == kept)
		if mine == null:
			stage.queue_free()
			return
		_check(how + ": 배치에 적은 구덩이가 대본이 비우는 바닥과 같다", MapData.room("route_collapse", 0).get("pits", []) == [Vector2(CutMine.BRINK, CutMine.LAND)])
		stage.set("death_transition_enabled", false)
		var p: Player = stage.player as Player
		var t: CutTrain = mine.train
		p.set_physics_process(false)
		p.clear_protect = true
		GameState.player_max_hp = 9
		GameState.player_hp = 9
		if kept:
			p.global_position = Vector2(935.0, 439.0)
			for i in 400:
				await _ticks(1)
				if t.phase() == "AWAY" and mine._buried > 0:
					break
			_check("옛 VEIL의 열차가 선로의 잔해를 부수고 뒤의 벽에 처박힌다", mine._buried >= 4 and mine.heaps[0].st == CutMine.Heap.GONE, "묻힌 칸 %d" % mine._buried)
			p.global_position = Vector2(5760.0, 439.0)
			mine.chase.start_at(CutMine.LAST_HOLD)      # 요원을 한 번에 옮겼으므로 무너짐도 버티는 자리까지 옮긴다
			await _ticks(5)
			mine.pole.box.touch()
			await _ticks(3)
		else:
			_check("끊은 판에는 달려드는 열차가 없고 불 꺼진 열차가 서 있다", t.phase() == "DONE" and absf(t.x - CutMine.STOP) < 1.0)
			p.global_position = CutMine.LEVER
			mine.chase.start_at(CutMine.LAST_HOLD)
			await _ticks(5)
			mine.lever.try_pull()
		for i in 1500:
			await _ticks(1)
			if t.phase() == "WAIT":
				break
		_check(how + ": 열차가 요원 앞에 선다", t.phase() == "WAIT" and absf(t.x - CutMine.STOP) < 30.0 and ("train" in GameState.taken) == kept, "%s %d" % [t.phase(), int(t.x)])
		p.global_position = Vector2(t.front() - 90.0, t.roof() - 2.0)
		p.set_physics_process(true)
		for i in 1200:
			await _ticks(1)
			if t.phase() == "RIDE" and t.x > 9700.0:
				break
		_check(how + ": 올라타면 떠나고, 무너지는 벽이 맨 뒤 칸부터 삼킨다", t.x > 9700.0 and t.left < 5 and t.left >= 2 and t.aboard, "남은 칸 %d" % t.left)
		var space := p.get_world_2d().direct_space_state
		var over := func(x: float) -> bool: return not space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x, t.roof() - 20.0), Vector2(x, t.roof() + 12.0), 1)).is_empty()
		_check(how + ": 없어진 칸의 지붕은 딛지 못한다", over.call(t.front() - 60.0) and not over.call(t.tail() - 60.0))
		for i in 1200:
			await _ticks(1)
			p.global_position.x = maxf(p.global_position.x, minf(t.front() - 90.0, CutMine.BRINK - 100.0)) if t.phase() == "RIDE" else p.global_position.x
			if t.phase() == "FALL":
				break
		_check(how + ": 선로가 끊긴 데서 열차가 떨어진다", t.phase() == "FALL")
		p.clear_protect = false
		p.invuln = 0.0
		GameState.player_hp = 5
		p.global_position = Vector2((CutMine.BRINK + CutMine.LAND) * 0.5, 720.0)
		p.velocity = Vector2.ZERO
		await _ticks(2)
		var hp: int = GameState.player_hp
		await _ticks(30)
		_check(how + ": 구덩이에 떨어지면 한 번 다치고 건너편 턱에 선다", GameState.player_hp == hp - 1 and p.global_position.x > CutMine.LAND and absf(p.global_position.y - 600.0) < 3.0, "체력 %d, %s" % [GameState.player_hp, str(p.global_position.round())])
		await _ticks(150)
		_check(how + ": 떨어진 열차는 없어진다", t.phase() == "AWAY" and not t.visible)
		mine.part = CutMine.LEAP                 # 뛰어내린 기세로 땅을 딛지 않고 문에 닿은 것과 같다
		p.global_position = stage.get("_goal_pos")
		for i in 20:
			await _ticks(1)
			if bool(stage.get("goal_reached")):
				break
		_check(how + ": 턱의 문이 출구고, 뜬 채로 닿아도 끝난다", bool(stage.get("goal_reached")) and not p.is_on_floor() and not mine.busy(), "딛고 있음 %s, 바쁨 %s" % [str(p.is_on_floor()), str(mine.busy())])
		stage.queue_free()
		await _frames(3)
	GameState.start_main_game()

# 무너지는 터널의 무너지는 천장. 노란 띠를 두른 동발은 한 발에 부러져 밑의 경비를 묻고, 떨어지는 덩어리에 맞은 사람만 깔리고, 쌓인 더미는 닿아도 다치지 않는다.
# 열차에서 떨어지면 열차는 가 버리고, 요원은 남은 길을 제 발로 뛰어 끝까지 갈 수 있다.
func _cave_case() -> void:
	var stage: Stage = await _boot("route_collapse", 11, func() -> void: GameState.hold(["gun", "train"], 2)) as Stage
	var mine := stage.hall as CutMine
	stage.set("death_transition_enabled", false)
	var p: Player = stage.player as Player
	p.set_physics_process(false)
	GameState.player_max_hp = 30
	GameState.player_hp = 30
	var prop: CutProp = mine.props[0]
	var held: CutMine.Heap = null
	for h in mine.heaps:
		if h.held and absf(h.position.x - prop.position.x) < 1.0:
			held = h
	p.clear_protect = true
	p.global_position = Vector2(prop.position.x - 120.0, 600.0)
	mine.chase.max_gap = INF
	await _ticks(60)
	_check("동발이 받치는 천장은 요원이 다가가도 떨어지지 않는다", held != null and held.st == CutMine.Heap.HANG and not prop.broken)
	for e: Enemy in mine.foes().filter(func(n: Enemy) -> bool: return absf(n.global_position.x - prop.position.x) < 200.0):
		e.global_position = Vector2(prop.position.x + 20.0, 599.0)      # 요원에게 달려드는 중이면 동발 곁에 없다. 기둥 옆에 세워 두고 잰다
		e.set_physics_process(false)
	prop.take_damage(1, 1)
	await _ticks(60)
	var near: Array = mine.foes().filter(func(e: Enemy) -> bool: return absf(e.global_position.x - prop.position.x) < 90.0 and e.global_position.y > 500.0)
	_check("노란 띠를 두른 동발은 한 발에 부러지고 그 옆의 경비가 묻힌다", prop.broken and held.st == CutMine.Heap.LIE and near.is_empty(), "남은 경비 %d" % near.size())
	# 떨어지는 칸의 밑과 바로 앞. 경비와 바위에 다치는 것은 여기서 재지 않는다
	for e in mine.foes():
		e.queue_free()
	mine._rain = 99
	p.clear_protect = false
	var cave: CaveIn = mine.chase
	var heard: Array = []
	SfxPlayer.tap = func(id: String, at: Vector2, _cue: String) -> bool:
		if id.begins_with("cave_"):
			heard.append([id, Engine.get_physics_frames(), at.x])
		return false
	for under: bool in [false, true]:
		var bay: CaveIn.Bay = null
		for i in 600:
			await _ticks(1)
			p.global_position = Vector2(cave.line() + 420.0, 440.0)
			for one in cave._live:
				if one.st == CaveIn.DROP and one.t < 0.05:
					bay = one
			if bay != null:
				break
		var hp: int = GameState.player_hp
		var at: float = bay.b - 100.0 if under else bay.b + 66.0
		for i in 60:
			p.global_position = Vector2(at, 600.0) if cave.crushed == 0 else p.global_position
			p.invuln = 0.0
			await _ticks(1)
			if bay.st == CaveIn.DOWN:
				break
		if under:
			_check("떨어지는 덩어리 밑에 선 요원은 깔린다", cave.crushed == 1 and GameState.player_hp <= hp - CaveIn.CRUSH, "체력 %d에서 %d" % [hp, GameState.player_hp])
		else:
			_check("떨어진 덩어리의 바로 앞에 선 요원은 다치지 않는다", cave.crushed == 0 and GameState.player_hp == hp and bay.st == CaveIn.DOWN)
			p.set_physics_process(true)
			p.velocity = Vector2.ZERO
			Input.action_press("move_left")
			await _ticks(20)
			Input.action_release("move_left")
			var early: float = INF           # 내려앉은 칸마다 버팀목이 운 때부터 떨어진 때까지
			for f: Array in heard.filter(func(h: Array) -> bool: return h[0] == "cave_fall"):
				for c: Array in heard:
					if c[0] == "cave_creak" and absf(float(f[2]) - float(c[2]) - CaveIn.LONG * 0.25) < CaveIn.LONG * 0.26:
						early = minf(early, float(int(f[1]) - int(c[1])) / 60.0)
			_check("천장이 내려앉기 전에 버팀목이 운다", early >= 0.7 and early < 9.0, "가장 짧은 사이 %.2f초" % early)
			var ears: Array = stage.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is CutMineSound)
			_check("무너지는 앞머리의 울림이 이어진다", ears.size() == 1 and (ears[0] as CutMineSound)._on.has("cave_rumble"), "귀 %d" % ears.size())
			_check("쌓인 더미는 막아 서기만 하고 다치게 하지 않는다", GameState.player_hp == hp and p.global_position.x > cave.line() - 20.0, "요원 %d, 더미의 끝 %d" % [int(p.global_position.x), int(cave.line())])
			p.set_physics_process(false)
	SfxPlayer.tap = Callable()
	# 열차에서 떨어진 다음
	var t: CutTrain = mine.train
	p.clear_protect = true
	GameState.player_hp = 30
	p.global_position = CutMine.LEVER
	await _ticks(5)
	mine.lever.try_pull()
	for i in 1500:
		await _ticks(1)
		if t.phase() == "WAIT":
			break
	p.global_position = Vector2(t.front() - 90.0, t.roof() - 2.0)
	p.set_physics_process(true)
	for i in 900:
		await _ticks(1)
		if t.phase() == "RIDE" and t.x > 7500.0:
			break
	p.set_physics_process(false)
	p.clear_protect = false
	p.global_position = Vector2(t.tail() - 90.0, 600.0)
	var was: int = cave.crushed
	var slow: float = INF
	var tight: float = INF
	var gone: bool = false
	for i in 2400:
		await _ticks(1)
		if i == 2:
			p.set_physics_process(true)
			Input.action_press("move_right")
		if t.phase() == "RIDE":
			slow = minf(slow, t.v)
		gone = gone or t.phase() == "FALL"
		if p.is_on_wall() and p.is_on_floor():       # 돌무더기를 만나면 뛰어넘는다
			Input.action_press("jump")
		elif not p.is_on_floor():
			Input.action_release("jump")
		p.invuln = 0.5 if p.global_position.x < CutMine.BRINK - 60.0 else p.invuln      # 바위와 경비에 다치는 것은 여기서 재지 않는다
		tight = minf(tight, p.global_position.x - cave.line()) if mine.part == CutMine.FOOT and i > 60 else tight
		if p.global_position.x > CutMine.BRINK - 40.0:
			break
	Input.action_release("move_right")
	Input.action_release("jump")
	_check("열차에서 떨어지면 열차는 기다리지 않고 가 버린다", gone and slow > 300.0 and mine.part == CutMine.FOOT, "가장 느린 때 %d" % int(slow))
	_check("꼬리 바로 뒤로 떨어져도 한 번 튕겨 나올 뿐 깔려 죽지 않는다", cave.crushed - was <= 1 and GameState.player_hp >= 30 - CaveIn.GRAZE, "튕긴 횟수 %d, 체력 %d" % [cave.crushed - was, GameState.player_hp])
	_check("제 발로 뛰어도 무너지는 천장에 따라잡히지 않고 낭떠러지까지 간다", p.global_position.x > CutMine.BRINK - 60.0 and tight > 40.0, "요원 %d, 가장 가까웠던 거리 %d" % [int(p.global_position.x), int(tight)])
	stage.queue_free()
	await _frames(3)
	GameState.start_main_game()

# 카드에 적히는 값어치. 숨은 방은 물음표로 적히므로 다른 방과 같을 수 없다.
func _worth(r: Dictionary) -> String:
	return "???" if bool(r.get("hidden", false)) else "%d %s" % [int(r.get("risk", 0)), str(r.get("reward_type", ""))]

# 결말은 맡긴 장치와 끊은 장치의 수를 보고, 화면의 눈금도 같은 것을 그린다. 정한 것이 없거나 수가 같으면 추천을 따른 비율로 가른다.
func _trust_dots_case() -> void:
	var apart: Array = []
	GameState.start_main_game()
	GameState.rec_count = 8
	for first in 3:                    # 지하철역에서: 정하지 않았다, 맡겼다, 끊었다
		for second in 3:                 # 지하 승강장에서
			for way: Array in [[0, 0], [3, 0], [4, 0], [4, 1], [8, 0]]:
				GameState.held = {}
				if first > 0:
					GameState.hold(["gun", "train"], first)
				if second > 0:
					GameState.hold(["steam", "spark", "weight"], second)
				GameState.followed_count = way[0]
				GameState.rival_lure_followed = way[1]
				var want: bool = second == 1 if second > 0 else (first == 1 if first > 0 else int(way[0]) - int(way[1]) >= 4)
				var marks: Array = GameState.device_marks()
				if GameState.facility_kept() != want:
					apart.append("%d%d %s 결말 %s" % [first, second, way, GameState.facility_kept()])
				if marks.count(1) != marks.count(2) and (marks.count(1) > marks.count(2)) != want:
					apart.append("%d%d 눈금 %s" % [first, second, marks])
	_check("맡긴 장치가 더 많으면 시설이 남고, 정한 것이 없으면 추천을 따른 비율로 가르며, 눈금도 그와 같다", apart.is_empty(), str(apart.slice(0, 5)))
	GameState.held = {"gun": 1, "train": 1}
	var two: Array = GameState.device_marks()
	var whole: Array = GameState.device_marks({"gun": 2, "train": 2, "steam": 1})      # 지난 판의 기록을 보여 줄 때
	_check("눈금은 늘 다섯을 다 그린다", two == [1, 1, 0, 0, 0] and whole == [2, 2, 1, 0, 0], "%s %s" % [two, whole])
	GameState.start_main_game()
	GameState.trust_score = 14
	GameState.shared_hardship = 3
	var tones: Array = []
	for way: Dictionary in [{}, {"gun": 1, "train": 1}, {"gun": 2, "train": 2}, {"gun": 2, "train": 2, "steam": 1, "spark": 1, "weight": 1}, {"gun": 1, "train": 1, "steam": 2, "spark": 2, "weight": 2}]:
		GameState.held = way.duplicate()
		tones.append(GameState.veil_register_band())
	_check("장치를 더 많이 끊은 요원에게는 점수가 쌓여도 가까운 사이로 치지 않는다", tones == ["warm", "warm", "thaw", "warm", "thaw"], str(tones))
	# 말투는 누구에게나 같다. 가까운 사이에는 막의 첫머리에 한마디가 더 붙을 뿐이다.
	var firsts: Array = []
	for way: Dictionary in [{}, {"gun": 2, "train": 2}]:
		GameState.held = way
		firsts.append(range(15).map(func(st: int) -> String: return VeilDialogue.get_act_entry_line(st)).filter(func(l: String) -> bool: return l != ""))
	var near: Array = firsts[0]
	var far: Array = firsts[1]
	_check("가까운 사이에는 막의 첫머리에 한마디를 더하고, 앞의 말은 누구에게나 같다", near.size() == 4 and far.size() == 4 \
		and range(4).all(func(k: int) -> bool: return str(near[k]).begins_with(str(far[k]))) \
		and range(4).filter(func(k: int) -> bool: return near[k] != far[k]).size() == VeilDialogue.CLOSER.size(), str(firsts))
	GameState.start_main_game()

# VEIL 이 권하는 까닭. 솜씨와 체력을 바꿔 가며 판을 여럿 걸어 보고, 그 말이 카드에 적힌 것과 맞는 자리에서만 나오는지 본다.
func _veil_reason_case() -> void:
	const RUNS: int = 200
	var bad: Dictionary = {}
	var heard: Dictionary = {}
	var greedy: int = 0
	var gains: Dictionary = _clear_gains()
	GameState.start_main_game()
	for round in 2:
		for hits in [0, 2, 5]:                    # 앞의 세 방에서 맞은 횟수. 능숙, 무난, 고전
			for run in RUNS:
				seed(run)
				GameState.route_history = []
				GameState.current_route_id = ""
				for s in GameState.TOTAL_STAGES:
					GameState.current_stage = s
					GameState.recent_stage_hits = [] if s == 0 else [hits, hits, hits]
					GameState.player_hp = 1 + randi() % 3
					var pool: Array = RouteData.get_route_pool_for_stage(s, GameState.route_history)
					var mark: int = randi()
					seed(mark)
					var dark: String = MapData.first_dark(pool, GameState.route_history)
					var rec: Dictionary = RouteData.choose_veil_recommendation_with_reason(pool, dark)
					var after: int = randi()
					seed(mark)
					if pool.size() > 1:
						randi()
					greedy += 0 if randi() == after else 1
					var said: String = str(rec["reason"])
					heard[said] = true
					if not _reason_holds(said, str(rec["id"]), pool, gains, dark):
						bad["STAGE %d %s [%s]" % [s + 1, said, ", ".join(pool.map(_worth))]] = true
					GameState.route_history.append(str((pool[randi() % pool.size()] as Dictionary)["id"]))
					GameState.current_route_id = str(GameState.route_history[-1])
	randomize()
	var silent: Array = []
	for lines in RouteData.REC_REASON.values():
		silent.append_array((lines as Array).filter(func(line: String) -> bool: return not heard.has(line)))
	_check("VEIL 이 권하는 까닭은 카드와 체력에 맞는다", bad.is_empty(), "%d가지 %s" % [bad.size(), " / ".join(bad.keys().slice(0, 6))])
	_check("적어 둔 까닭은 모두 나온다", silent.is_empty(), str(silent))
	_check("까닭을 고를 때 난수를 한 번만 쓴다", greedy == 0, "%d번" % greedy)
	GameState.start_main_game()

# 폭탄이 남기는 불. 폭탄은 한 프레임에 몇십 픽셀을 움직여 발판 속으로 파고든 다음에야 부딪힌 줄 안다.
# 파고든 자리에 불을 두면 발판 밑에 깔린다(2026-12-25 사용자 지적). 느린 것부터 빠른 것까지, 가운데와 끝과 벽에 떨어뜨려 본다.
func _fire_floor_case() -> void:
	get_tree().current_scene = null
	var yard := Node2D.new()
	add_child(yard)
	const TOP: float = 300.0
	for one in [[Rect2(0.0, TOP, 240.0, 16.0), true], [Rect2(-400.0, 700.0, 1200.0, 60.0), false], [Rect2(420.0, 620.0, 60.0, 80.0), false]]:
		var spec: Array = one
		var r: Rect2 = spec[0]
		var body := StaticBody2D.new()
		body.collision_layer = 1
		var col := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = r.size
		col.shape = box
		col.one_way_collision = bool(spec[1])
		body.add_child(col)
		body.position = r.get_center()
		yard.add_child(body)
	await get_tree().physics_frame
	await get_tree().physics_frame
	# 이름, 떨어뜨릴 자리, 속도, 불이 깔려야 하는 높이(NAN 이면 남지 않는다), 불의 왼쪽 끝과 오른쪽 끝
	for row in [
		["천천히", Vector2(120.0, 260.0), Vector2(0.0, 60.0), TOP, 45.0, 195.0],
		["빠르게", Vector2(120.0, 100.0), Vector2(0.0, 900.0), TOP, 45.0, 195.0],
		["비스듬히 빠르게", Vector2(40.0, 120.0), Vector2(420.0, 700.0), TOP, NAN, NAN],
		["왼쪽 끝", Vector2(12.0, 200.0), Vector2(0.0, 600.0), TOP, 0.0, 87.0],
		["모서리만 스침", Vector2(244.0, 200.0), Vector2(0.0, 500.0), TOP, 169.0, 240.0],
		["벽의 옆면", Vector2(380.0, 660.0), Vector2(600.0, -60.0), 700.0, NAN, 420.0],
	]:
		var c: Array = row
		var bomb := Bomb.new()
		bomb.owner_kind = "boss"
		bomb.leaves_fire = true
		var burst: Array = []
		bomb.bomb_exploded.connect(func(at: Vector2, _who: String, _hit: bool) -> void: burst.append(at))
		yard.add_child(bomb)
		bomb.global_position = c[1]
		bomb.velocity = c[2]
		var fire: FirePatch = null
		for i in 90:
			await get_tree().process_frame
			for n in get_tree().get_nodes_in_group("fire_patch"):
				if n.get_parent() == yard and not n.is_queued_for_deletion():
					fire = n as FirePatch
			if fire != null:
				break
		if fire == null:
			_check("폭탄의 불, %s: 불이 남는다" % c[0], false, "남지 않았다")
			continue
		await get_tree().process_frame
		await get_tree().process_frame
		_check("폭탄의 불, %s: 발판 윗면에 깔린다" % c[0], absf(fire.surface_y - float(c[3])) <= 1.0, "%.1f, 윗면 %.1f" % [fire.surface_y, float(c[3])])
		if is_finite(float(c[3])) and float(c[3]) == TOP and not burst.is_empty():
			_check("폭탄의 불, %s: 폭발도 윗면에서 난다" % c[0], absf((burst[0] as Vector2).y - TOP) <= 1.0, str(burst[0]))
		var l: float = fire.global_position.x - fire.left
		var r2: float = fire.global_position.x + fire.right
		_check("폭탄의 불, %s: 발판 밖 허공에 뜨지 않는다" % c[0], fire.surface_y > TOP + 1.0 or (l >= -1.5 and r2 <= 241.5), "%.1f~%.1f" % [l, r2])
		if is_finite(float(c[4])):
			_check("폭탄의 불, %s: 왼쪽 끝" % c[0], absf(l - float(c[4])) <= 2.0, "%.1f" % l)
		if is_finite(float(c[5])):
			_check("폭탄의 불, %s: 오른쪽 끝" % c[0], absf(r2 - float(c[5])) <= 2.0, "%.1f" % r2)
		fire.queue_free()
		await get_tree().process_frame
	# 미사일과 수류탄의 폭발 그림도 파고든 자리가 아니라 겉면에 놓인다.
	for row in [
		["위에서", Vector2(120.0, TOP + 14.0), Vector2(0.0, 840.0), Vector2(120.0, TOP)],
		["벽의 왼쪽에서", Vector2(432.0, 660.0), Vector2(720.0, 0.0), Vector2(420.0, 660.0)],
	]:
		var c: Array = row
		var got: Vector2 = Fx.touch_point(yard, c[1], c[2])
		_check("폭발의 자리, %s: 겉면으로 되돌린다" % c[0], got.distance_to(c[3]) <= 1.0, str(got))
	yard.queue_free()
	await get_tree().process_frame

# 대피 칸에 숨으면 빛줄기만이 아니라 총알도, 저격도, 개머리판도 닿지 않는다. 그 대신 숨은 채로는 쏘지 못한다.
func _bay_cover_case() -> void:
	var stage: Stage = await _boot("route_scanner_sweep", 9) as Stage
	_clear_foes()
	var p := stage.player as Player
	p.global_position = Vector2(900.0, stage.GROUND_Y - 1.0)
	p.facing = 1
	for hid: bool in [false, true]:
		if hid:
			Input.action_press("move_down")
		await _ticks(40)
		var what: String = "숨었을 때" if hid else "서 있을 때"
		_check("%s, 숨은 것으로 친다" % what if hid else "%s, 숨은 것이 아니다" % what, p.hiding == hid)
		var lost: Array[int] = []
		var shot := EnemyBullet.new()
		shot.velocity = Vector2(-620.0, 0.0)
		shot.position = p.global_position + Vector2(150.0, -30.0)
		stage.add_child(shot)
		p.invuln = 0.0
		GameState.player_hp = 3
		await _ticks(24)
		lost.append(3 - GameState.player_hp)
		var flew: bool = is_instance_valid(shot) and shot.global_position.x < p.global_position.x - 40.0
		if is_instance_valid(shot):
			shot.queue_free()
		for kind: int in [1, 0]:                       # 저격수, 경비
			var foe: Enemy = stage.waves._spawn_enemy(kind, p.global_position + Vector2(300.0 if kind == 1 else 40.0, 0.0), 0, -1, false, true, {"post": true})
			foe.set_physics_process(false)
			p.invuln = 0.0
			GameState.player_hp = 3
			if kind == 1:
				var sniper := foe.behavior as SniperBehavior
				sniper.aim_lock_point = p.global_position + Vector2(0.0, -28.0)
				await _ticks(2)
				sniper._fire()
			else:
				foe.dir = -1
				lost.append(0 if (foe.behavior as PatrolBehavior).strike.meets(p) else -1)
			if kind == 1:
				lost.append(3 - GameState.player_hp)
			foe.queue_free()
			await _ticks(2)
		_check("%s, 총알과 저격" % what, lost[0] == (0 if hid else 1) and lost[1] == (0 if hid else 1) and flew == hid, str(lost))
		_check("%s, 바로 앞의 경비가 개머리판을 %s" % [what, "휘두르지 않는다" if hid else "휘두른다"], lost[2] == (-1 if hid else 0), str(lost))
		p.attack_cd = 0.0
		var mine: int = get_tree().get_nodes_in_group("player_bullet").size()
		Input.action_press("attack")
		await _ticks(6)
		Input.action_release("attack")
		_check("%s, 총을 %s" % [what, "쏘지 못한다" if hid else "쏜다"], (get_tree().get_nodes_in_group("player_bullet").size() > mine) != hid)
	Input.action_release("move_down")
	stage.queue_free()

# 지도의 하트. 고른 길로 들어가 게임 화면의 하트와 견준다. 막 안에서는 깎인 채로, 막이 바뀌는 지도에서는 가득 찬 채로 보여야 한다.
# 체력의 칸은 어느 막에서나 그대로다. 하트가 가장 많고 갈 방이 하나뿐이어도 스테이지 번호와 겹치지 않는지도 잰다.
func _map_hearts_case() -> void:
	RunStore.path = SMOKE_RUN
	get_tree().current_scene = null
	# 이름, 스테이지, 지금 칸, 카드로 늘린 최대 칸, 난이도 / 지도와 방에 보일 하트(찬 칸, 최대 칸, 그 가운데 난이도가 더 준 하늘색 칸)
	for row in [
		["막 안", 1, 1, 3, Difficulty.FIELD, Vector3i(1, 3, 0), Vector3i(1, 3, 0)],
		["막2의 첫 지도", 3, 1, 3, Difficulty.FIELD, Vector3i(3, 3, 0), Vector3i(3, 3, 0)],
		["막4의 첫 지도", 9, 1, 4, Difficulty.FIELD, Vector3i(4, 4, 0), Vector3i(4, 4, 0)],
		["막4 안", 10, 2, 4, Difficulty.FIELD, Vector3i(2, 4, 0), Vector3i(2, 4, 0)],
		["막5의 첫 지도", 12, 1, 5, Difficulty.FIELD, Vector3i(5, 5, 0), Vector3i(5, 5, 0)],
		["신입 요원의 막 안", 1, 4, 3, Difficulty.ROOKIE, Vector3i(4, 5, 2), Vector3i(4, 5, 2)],
		["신입 요원의 막5 첫 지도", 12, 1, 5, Difficulty.ROOKIE, Vector3i(7, 7, 2), Vector3i(7, 7, 2)],
		["베테랑 요원의 막2 첫 지도", 3, 1, 3, Difficulty.VETERAN, Vector3i(3, 3, 0), Vector3i(3, 3, 0)],
		["견습 요원의 막 안", 1, 3, 3, Difficulty.STORY, Vector3i(3, 3, 0), Vector3i(3, 3, 0)],
	]:
		var c: Array = row
		GameState.start_main_game()
		GameState.current_stage = int(c[1])
		GameState.player_max_hp = int(c[3])
		GameState.player_hp = int(c[2])
		GameState.level = int(c[4])
		GameState.rival_talk4_shown = int(c[1]) > 9
		SceneRouter.go(get_tree(), SceneRouter.ROUTE_MAP)
		var map: Node = await _arrive(SceneRouter.ROUTE_MAP)
		var on_map: Vector3i = _hearts_of(map.get("hearts"))
		for i in (map.get("pool") as Array).size():
			if not bool(((map.get("pool") as Array)[i] as Dictionary).get("hidden", false)):
				map.call("_on_button_pressed", i)
				break
		var stage: Node = await _arrive(SceneRouter.STAGE)
		for i in 6:
			await get_tree().process_frame
		var in_room: Vector3i = _hearts_of((stage.get("hud") as StageHud).hp_hearts)
		_check("%s, 지도의 하트와 들어간 방의 하트" % c[0], on_map == c[5] and in_room == c[6], "지도 %s 방 %s" % [str(on_map), str(in_room)])
	GameState.level = Difficulty.FIELD
	var was: int = OrientationGuard.get("_touch_cached")
	get_window().size = Vector2i(1280, 720)
	for hand in [1, 0]:
		OrientationGuard.set("_touch_cached", hand)
		get_window().content_scale_factor = OrientationGuard.MENU_UI_SCALE if hand == 1 else 1.0
		var map: Node = await _open_map(14)
		GameState.player_max_hp = 7
		GameState.player_hp = 3
		GameState.level = Difficulty.ROOKIE      # 카드로 늘릴 수 있는 만큼 늘린 신입 요원의 판. 하트가 가장 많다
		var over: Array = []
		var least: float = INF
		for row in Loc.ready_langs():
			Loc.use(str((row as Array)[0]))
			map.call("_layout")
			var box: Rect2 = (map.get("hearts") as Control).get_global_rect()
			least = minf(least, box.size.x / 9.0)
			if box.position.x < (map.get("count") as Control).get_global_rect().end.x + 12.0 or box.end.x > (map as Control).size.x:
				over.append("%s %d" % [str((row as Array)[0]), int(box.position.x)])
		Loc.use("ko")
		_check("하트 아홉 칸도 스테이지 번호와 겹치지 않는다(%s)" % ("폰" if hand == 1 else "컴퓨터"), over.is_empty() and _hearts_of(map.get("hearts")) == Vector3i(3, 9, 2),
			"화면 %s, 넘친 말 %s, 가장 작은 하트 %.0fpx" % [str((map as Control).size.round()), str(over), least])
	OrientationGuard.set("_touch_cached", was)
	get_tree().current_scene.queue_free()
	RunStore.path = RunStore.RUN_PATH
	GameState.start_main_game()
	await get_tree().process_frame

# 난이도(scripts/state/Difficulty.gd). 고른 것은 끝까지 그대로이고, 도중에 바꾸어도 잃거나 거저 얻는 것이 없다. 전설 요원만의 규칙은 legend 가 본다.
func _levels_case() -> void:
	RunStore.path = SMOKE_RUN
	PalimpsestStore.path = SMOKE_PAGES
	get_tree().current_scene = null
	var names: Array = Difficulty.NAMES
	# 난이도마다 하트의 수와, 쓰러졌을 때 다시 시작하는 자리
	var got: Array = []
	for k in Difficulty.LEGEND:
		GameState.start_main_game()
		GameState.level = k
		GameState.player_hp = GameState.effective_max_hp()
		for i in 2:
			GameState.record_route_choice(RouteData.ALL_ROUTES[i], "")
			GameState.current_stage += 1
		GameState.record_route_choice(RouteData.ALL_ROUTES[2], "")
		GameState.player_hp = 0
		GameState.register_death()
		got.append([GameState.player_hp, GameState.effective_max_hp(), GameState.current_stage])
	_check("난이도마다 하트의 수와 다시 시작하는 자리", got == [[3, 3, 2], [5, 5, 2], [3, 3, 0], [3, 3, 0]], str(got))
	# 여러 번 쓰러져도 하트는 늘지도 줄지도 않는다. 막이 바뀌어도 같다
	got = []
	for k in Difficulty.LEGEND:
		GameState.start_main_game()
		GameState.level = k
		for i in 4:
			GameState.register_death()
		got.append(GameState.effective_max_hp())
		GameState.current_stage = 3
		got.append(GameState.effective_max_hp())
	_check("쓰러진 횟수와 막이 하트의 수를 바꾸지 않는다", got == [3, 3, 5, 5, 3, 3, 3, 3], str(got))
	# 도중에 바꾸기. 늘어난 칸은 찬 채로 오고, 줄어들 때도 하나는 남으며, 왔다 갔다 해도 하트를 벌 수 없다
	GameState.start_main_game()
	GameState.player_hp = 1
	GameState.change_level(Difficulty.ROOKIE)
	var up: Array = [GameState.player_hp, GameState.effective_max_hp()]
	GameState.change_level(Difficulty.FIELD)
	var down: Array = [GameState.player_hp, GameState.effective_max_hp()]
	_check("쉬운 쪽으로 바꾸면 하트 둘이 더 오고, 되돌리면 도로 나간다", up == [3, 5] and down == [1, 3], "%s %s" % [up, down])
	GameState.change_level(Difficulty.ROOKIE)
	GameState.player_hp = 1
	GameState.change_level(Difficulty.VETERAN)
	var low: int = GameState.player_hp
	for i in 3:
		GameState.change_level(Difficulty.ROOKIE)
		GameState.change_level(Difficulty.FIELD)
	_check("하트가 하나 남았을 때 바꾸어도 쓰러지지 않고, 왔다 갔다 해도 늘지 않는다", low == 1 and GameState.player_hp == 1, "%d %d" % [low, GameState.player_hp])
	# 점수는 얻는 순간의 난이도로 곱한다. 이미 얻은 것은 바뀌지 않는다
	got = []
	for k in names.size():
		GameState.start_main_game()
		GameState.level = k
		GameState.earn(10)
		got.append(GameState.score)
	_check("점수의 배율", got == Difficulty.SCORE.map(func(m: int) -> int: return m * 10), str(got))
	GameState.start_main_game()
	GameState.level = Difficulty.FIELD
	GameState.earn(10)
	GameState.change_level(Difficulty.STORY)
	var kept: int = GameState.score
	GameState.earn(10)
	_check("바꾸어도 이미 얻은 점수는 그대로이다", kept == 30 and GameState.score == 40, "%d %d" % [kept, GameState.score])
	# 같은 스테이지를 다시 할 때는 그 스테이지에 들어설 때의 값으로 돌아간다
	GameState.start_main_game()
	GameState.level = Difficulty.ROOKIE
	GameState.record_route_choice(RouteData.ALL_ROUTES[0], "")
	GameState.earn(10)
	GameState.current_stage = 1
	GameState.record_route_choice(RouteData.ALL_ROUTES[1], str((RouteData.ALL_ROUTES[1] as Dictionary)["id"]))
	var had: Array = [GameState.score, GameState.route_history.size(), GameState.rec_count, GameState.held.size()]
	GameState.earn(50)
	GameState.hold(["gun"], 1)
	GameState.register_death()
	var again: Array = [GameState.score, GameState.route_history.size(), GameState.rec_count, GameState.held.size()]
	_check("다시 하는 스테이지에서 점수를 두 번 얻지 않는다", had == again and GameState.current_stage == 1, "%s %s" % [had, again])
	GameState.reset()
	GameState.continue_run()
	_check("쓰러지고 나서 껐다가 이어 하면, 같은 난이도로 그 스테이지를 고르는 지도에 선다",
		GameState.level == Difficulty.ROOKIE and GameState.current_stage == 1 and GameState.route_history.size() == 1 and GameState.rec_count == 0 and GameState.player_hp == 5,
		"난이도 %d, 스테이지 %d, 지나온 길 %d, 따른 횟수 %d, 하트 %d" % [GameState.level, GameState.current_stage, GameState.route_history.size(), GameState.rec_count, GameState.player_hp])
	# 방에서 바꾼 것도 저장된다. 저장 파일은 그 방을 고르기 전의 것이다
	GameState.start_main_game()
	GameState.save_run()
	GameState.record_route_choice(RouteData.ALL_ROUTES[0], "")
	GameState.change_level(Difficulty.ROOKIE)
	GameState.reset()
	GameState.continue_run()
	_check("방에서 바꾼 난이도로 이어 한다", GameState.level == Difficulty.ROOKIE and GameState.route_history.is_empty() and GameState.player_hp == 5, "난이도 %d, 지나온 길 %d, 하트 %d" % [GameState.level, GameState.route_history.size(), GameState.player_hp])
	# 예전 판의 저장에는 난이도가 없다
	for easy: bool in [false, true]:
		GameState.start_main_game()
		for i in 4:
			GameState.record_route_choice(RouteData.ALL_ROUTES[i], "")
			GameState.current_stage += 1
		GameState.save_run()
		var cf := ConfigFile.new()
		cf.load(SMOKE_RUN)
		cf.erase_section_key("run", "level")
		cf.set_value("run", "story_mode", easy)
		cf.save(SMOKE_RUN)
		GameState.reset()
		RunStore._held = {}
		GameState.continue_run()
		var want: Array = [Difficulty.STORY, 1, 1] if easy else [Difficulty.FIELD, 4, 4]
		var now: Array = [GameState.level, GameState.current_stage, GameState.route_history.size()]
		_check("예전의 %s 저장을 이어 한다" % ("스토리 모드" if easy else "일반 모드"), now == want, str(now))
	# 적. 이야기에서는 떼가 둘까지, 베테랑 요원에서는 한 번에 겨누는 적과 강한 적의 비율이 늘어난다
	const FIVE: Array = [600, 700, 800, 900, 1000]
	GameState.start_main_game()
	GameState.current_stage = 6
	got = []
	for k in names.size():
		GameState.level = k
		GameState.level_here = k
		got.append([Difficulty.crew(FIVE).size(), Difficulty.aimers(2), snappedf(Difficulty.aces(0.5), 0.01), snappedf(Difficulty.apart(), 0.01)])
	_check("난이도마다 적의 수와 겨누는 수, 강한 적의 비율이 다르다",
		got.map(func(g: Array) -> int: return int(g[0])) == [Difficulty.STORY_MEN, 4, 5, 5 + (Difficulty.EXTRA[2] as Array).size(), 5 + (Difficulty.EXTRA[2] as Array).size()] and int(got[1][1]) < int(got[2][1]) and int(got[2][1]) < int(got[3][1])
		and got[4] == got[3]
		and float(got[1][2]) < float(got[2][2]) and float(got[2][2]) < float(got[3][2]) and float(got[3][3]) < float(got[2][3]), str(got))
	# 방에 들어선 다음에 바꾸면 그 방의 적은 그대로이고 다음 방부터 바뀐다
	GameState.level = Difficulty.FIELD
	var stage: Stage = await _boot("route_parking_lot", 1) as Stage
	GameState.change_level(Difficulty.STORY)
	_check("방에 들어선 뒤에 바꾸면 적의 수는 다음 방부터 바뀐다", GameState.level_here == Difficulty.FIELD and Difficulty.crew(FIVE).size() == 5, "%d" % GameState.level_here)
	stage.queue_free()
	await get_tree().process_frame
	# 연습장과 시험판은 고른 난이도를 바꾸지 않는다
	GameState.start_main_game()
	GameState.level_last = Difficulty.VETERAN
	GameState.playground_active = true
	GameState.change_level(Difficulty.STORY)
	_check("연습장에서 바꾼 것은 다음 판에 남지 않는다", GameState.level_last == Difficulty.VETERAN)
	GameState.playground_active = false
	# 막 4가 있다는 것은 거기 닿기 전에 알리지 않는다
	_check("스킬 트리가 막 4를 미리 말하지 않는다", SkillTreeOverlay.opens(2).contains("2") and not SkillTreeOverlay.opens(3).contains("4"), "%s %s" % [SkillTreeOverlay.opens(2), SkillTreeOverlay.opens(3)])
	RunStore.path = RunStore.RUN_PATH
	PalimpsestStore.path = PalimpsestStore.PALIMPSEST_PATH
	GameState.level_last = Difficulty.FIELD
	GameState.level = Difficulty.FIELD
	GameState.start_main_game()
	await get_tree().process_frame

# 금색 스킨. 전설 요원으로 엔딩을 보면 얻고, 설정에서 고른 사람만 입는다(2027-01-02 사용자 제안. 고르지 않은 보상으로 모습을 바꾸지 않는다).
func _gold_gear_case() -> void:
	RunStore.path = SMOKE_RUN
	PalimpsestStore.path = SMOKE_PAGES
	SettingsStore.path = "user://smoke_settings.cfg"
	get_window().size = Vector2i(1280, 720)
	var seen: Array = GameState.endings_seen.duplicate()
	var finished: int = GameState.playthrough_count
	var got: Array = []
	for k in Difficulty.NAMES.size():
		GameState.start_main_game()
		GameState.gears = []
		GameState.gear = ""
		GameState.level = k
		GameState.record_ending("extract_hi")
		got.append(GameState.gears.has("gold"))
	_check("전설 요원으로 엔딩을 봐야 금색 스킨을 얻는다", got == [false, false, false, false, true], str(got))
	_check("얻었다고 저절로 입지는 않는다", GameState.gear == "" and AgentRig.suit() == Difficulty.LEGEND)
	got = []
	# 저장한 파일, 하늘색만 있던 때의 파일, 얻지 않은 색이 적힌 파일
	for with: Dictionary in [{}, {"gears": null, "gear": null, "alt_skin_unlocked": true, "alt_skin_on": true}, {"gears": ["sky"], "gear": "gold"}]:
		GameState.gears = ["gold"]
		GameState.gear = "gold"
		GameState.save_settings()
		var cf := ConfigFile.new()
		cf.load(SettingsStore.path)
		for key: String in with:
			cf.set_value("flags", key, with[key])
		cf.save(SettingsStore.path)
		GameState.gears = []
		GameState.gear = ""
		GameState.load_settings()
		got.append([GameState.gears.duplicate(), GameState.gear])
	_check("껐다 켜도 남고, 옛 파일의 하늘색을 잇고, 얻지 않은 색은 입히지 않는다", got == [[["gold"], "gold"], [["sky"], "sky"], [["sky"], ""]], str(got))
	# 방 안의 요원과 설정 화면
	GameState.gears = ["gold"]
	GameState.gear = ""
	var stage: Stage = await _boot("route_back_alley", 0) as Stage
	_clear_foes()
	GameState.level = Difficulty.LEGEND
	var rig := (stage.player as Player).visual as AgentRig
	got = []
	var page: Node = load("res://scenes/settings.tscn").instantiate()
	stage.add_child(page)
	page.call("_go_tab", 1)
	await _ticks(10)
	var chips: Dictionary = {}
	for b in page.find_children("*", "Button", true, false):
		if b.has_meta("gear"):
			chips[str(b.get_meta("gear"))] = b
	_check("설정에는 얻은 색만 나온다", chips.keys() == ["", "gold"], str(chips.keys()))
	for id: String in ["gold", ""]:
		for b in page.find_children("*", "Button", true, false):
			if b.has_meta("gear") and str(b.get_meta("gear")) == id:
				(b as Button).pressed.emit()
				break
		await _ticks(6)
		got.append([GameState.gear, float(rig.mat.get_shader_parameter("dye_gold")), float(rig.mat.get_shader_parameter("dye_rim")) > 0.0])
	_check("고르면 그 자리에서 갈아입고, 기본을 고르면 난이도의 옷으로 돌아온다", got == [["gold", 1.0, false], ["", 0.0, true]], str(got))
	page.queue_free()
	GameState.gears = []
	GameState.gear = ""
	GameState.gold_told = false
	GameState.endings_seen.assign(seen)
	GameState.playthrough_count = finished
	GameState.legend_open = false
	GameState.legend_told = false
	GameState.level = Difficulty.FIELD
	GameState.level_last = Difficulty.FIELD
	GameState.save_settings()

# 전설 요원. 현장 요원이나 그 위로 엔딩을 보면 열리고, 새로 시작할 때만 고른다. 어디에서든 한 번 쓰러지면 저장이 지워지고 게임의 처음으로 간다.
# 하는 도중에는 어디에서도 난이도를 바꿀 수 없다(2027-01-01 사용자 지시, 할로우 나이트의 강철 영혼 모드처럼).
func _legend_case() -> void:
	RunStore.path = SMOKE_RUN
	PalimpsestStore.path = SMOKE_PAGES
	get_window().size = Vector2i(1280, 720)
	get_tree().current_scene = null
	SettingsStore.path = "user://smoke_settings.cfg"
	var seen: Array = GameState.endings_seen.duplicate()
	var finished: int = GameState.playthrough_count
	# 여는 때
	var got: Array = []
	for k in Difficulty.LEGEND:
		GameState.start_main_game()
		GameState.legend_open = false
		GameState.level = k
		GameState.record_ending("extract_hi")
		got.append(GameState.legend_open)
	_check("현장 요원과 베테랑 요원으로 엔딩을 봐야 열린다", got == [false, false, true, true], str(got))
	GameState.legend_told = true
	GameState.save_settings()
	GameState.legend_open = false
	GameState.legend_told = false
	GameState.load_settings()
	_check("열린 것은 게임을 껐다 켜도 남는다", GameState.legend_open and GameState.legend_told)
	got = []
	for old: Array in [["extract_hi"], []]:                 # 이 난이도가 생기기 전의 설정 파일
		GameState.endings_seen.assign(old)
		GameState.save_settings()
		var cf := ConfigFile.new()
		cf.load(SettingsStore.path)
		cf.erase_section_key("flags", "legend_open")
		cf.save(SettingsStore.path)
		GameState.load_settings()
		got.append(GameState.legend_open)
	_check("전에 엔딩을 본 사람에게는 처음부터 열려 있다", got == [true, false], str(got))
	# 가려 둔 줄
	GameState.reset()
	GameState.clear_run()
	GameState.legend_open = false
	GameState.level_last = Difficulty.FIELD
	GameState.tutorial_done = true
	for open: bool in [false, true]:
		GameState.legend_open = open
		GameState.legend_told = true
		SceneRouter.go(get_tree(), SceneRouter.TITLE)
		var title: Node = await _arrive(SceneRouter.TITLE)
		title.call("_set_state", title.get("STATE_LEVEL"))
		await _ticks(40)
		var row: Button = null
		for b in title.get("buttons_box").find_children("*", "Button", true, false):
			if (b as Button).text.contains(Loc.t("전설 요원")):
				row = b
		_check("난이도 화면의 맨 아래에 다섯째 줄이 있다", row != null)
		if row == null:
			continue
		row.grab_focus()
		await _ticks(6)
		var wall: TitleBaked = (title.get("art") as TitleArt)._pic
		var shut: Control = title.get("_level_shut")
		var masked: bool = title.get("_level_mask") != null and row.get_theme_color("font_color").a == 0.0 and row.get_theme_color("font_focus_color").a == 0.0
		if open:
			_check("열리면 이름과 규칙이 보인다", not masked and shut == null and (title.get("_level_table") as Control).visible and (wall == null or wall.level_now == Difficulty.LEGEND))
			row.pressed.emit()
			await _ticks(40)
			_check("고르면 어디에서 시작할지 묻는다", int(title.get("state")) == int(title.get("STATE_DOORS")))
			title.call("_start", false)
		else:
			_check("열리기 전에는 이름을 가리고, 표 대신 여는 방법을 적고, 벽의 불을 끈다", masked and shut != null and shut.visible and not (title.get("_level_table") as Control).visible
				and (wall == null or wall.level_now == TitleBaked.DARK))
			row.pressed.emit()
			await _ticks(20)
			_check("열리기 전에는 눌러도 시작하지 않는다", int(title.get("state")) == int(title.get("STATE_LEVEL")))
	await _arrive(SceneRouter.BRIEFING)
	_check("전설 요원으로 시작한다", GameState.level == Difficulty.LEGEND and Difficulty.one_life() and GameState.effective_max_hp() == 3)
	# 평범한 방에서 쓰러지기
	SceneRouter.go(get_tree(), SceneRouter.ROUTE_MAP)
	var map: Node = await _arrive(SceneRouter.ROUTE_MAP)
	_check("이어하기는 다른 난이도와 같다", GameState.has_run())
	map.call("_on_button_pressed", 0)
	var stage: Stage = await _arrive(SceneRouter.STAGE) as Stage
	await _ticks(20)
	# 일시정지 화면에는 난이도가 적혀 있기만 하고 고를 수 없다
	stage.call("_show_pause")
	for i in 20:
		await get_tree().process_frame
	var picks: Array = (stage.get("pause_overlay") as Node).find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return (b as Button).text.contains(Loc.t("난이도")))
	var reads: Array = (stage.get("pause_overlay") as Node).find_children("*", "Label", true, false).filter(func(l: Node) -> bool: return (l as Label).text.contains(Loc.t("전설 요원")))
	_check("일시정지 화면에서 난이도를 고를 수 없고, 전설 요원이라고 적혀 있다", picks.is_empty() and reads.size() == 1, "%d %d" % [picks.size(), reads.size()])
	stage.call("_on_pause_resume")
	for i in 10:
		await get_tree().process_frame
	for to in Difficulty.NAMES.size():
		GameState.change_level(to)
	_check("전설 요원으로 하는 판은 어떤 난이도로도 바뀌지 않는다", GameState.level == Difficulty.LEGEND and GameState.player_hp == 3, "난이도 %d, 하트 %d" % [GameState.level, GameState.player_hp])
	GameState.earn(10)
	GameState.current_stage = 2
	_die_now()
	await _ticks(4)
	_check("쓰러지는 순간 저장이 지워진다", GameState.run_over and not GameState.has_run() and not GameState.death_restart_in_place)
	await _real(1.6)
	_check("쓰러진 화면이 뜬다", stage.death.screen != null)
	if stage.death.screen != null:
		var fell: Node = stage.death.screen.get_child(0)
		fell.call("_finish_text")
		await _real(0.4)
		var offers: Array = (fell.get("_rows") as Array).map(func(b: Button) -> String: return b.text)
		_check("쓰러진 화면에는 처음부터 다시 하기와 메인 메뉴뿐이다", offers == ["게임 처음부터 다시 시작", "메인 메뉴로"], str(offers))
		fell.call("_restart_stage")
		await _arrive(SceneRouter.BRIEFING)
		_check("같은 난이도로 게임의 처음에 선다", GameState.level == Difficulty.LEGEND and not GameState.run_over and GameState.current_stage == 0 and GameState.score == 0
			and GameState.death_count == 0 and GameState.route_history.is_empty() and GameState.player_hp == 3 and not get_tree().paused,
			"난이도 %d, 스테이지 %d, 점수 %d, 하트 %d" % [GameState.level, GameState.current_stage, GameState.score, GameState.player_hp])
	# 어두운 방에서도 그 자리에서 다시 서지 않는다
	stage = await _dark_room(func() -> void: GameState.level = Difficulty.LEGEND)
	_die_now()
	await _real(1.6)
	_check("어두운 방에서도 판이 끝난다", GameState.run_over and stage.death.screen != null and not stage.night.down())
	get_tree().paused = false
	stage.queue_free()
	await get_tree().process_frame
	stage = await _dark_room(func() -> void:
		GameState.level = Difficulty.LEGEND
		GameState.playground_active = true)
	_die_now()
	await _real(1.0)
	_check("연습장의 어두운 방에서는 그 자리에서 다시 선다", not GameState.run_over and stage.death.screen == null)
	GameState.playground_active = false
	stage.queue_free()
	await get_tree().process_frame
	# 보스전과 탈출에서도 같고, 쓰러진 다음에도 바꿀 수 없다
	got = []
	for at: Array in [["route_lab", 8, 2], ["route_core_recovery", 13, 0], ["route_escape_destroy", 14, 0]]:
		GameState.start_main_game()
		GameState.level = Difficulty.LEGEND
		for i in int(at[1]):
			GameState.record_route_choice(RouteData.ALL_ROUTES[i % RouteData.ALL_ROUTES.size()], "")
			GameState.current_stage += 1
		GameState.current_route_id = str(at[0])
		GameState.boss_phase_reached = int(at[2])
		GameState.save_run()
		GameState.register_death()
		GameState.change_level(Difficulty.STORY)
		GameState.change_level(Difficulty.VETERAN)
		GameState.settle_fall()
		got.append([GameState.run_over, GameState.has_run(), GameState.death_restart_in_place, GameState.level])
	_check("보스전과 탈출에서 쓰러져도 판이 끝나고, 쓰러진 다음에도 난이도는 그대로이다", got.all(func(g: Array) -> bool: return g == [true, false, false, Difficulty.LEGEND]), str(got))
	# 난이도 창의 줄. 전설 요원은 도중에 고를 수 없으므로 줄이 없다. 폰에서도 네 줄과 단추가 화면에 다 들어간다
	GameState.start_main_game()
	got = []
	var over_edge: Array = []
	var touch: Variant = OrientationGuard.get("_touch_cached")
	for how: Array in [[Vector2i(1280, 720), false, Difficulty.STORY], [Vector2i(1280, 720), false, Difficulty.FIELD], [Vector2i(1600, 740), true, Difficulty.VETERAN]]:
		GameState.level = int(how[2])
		OrientationGuard.set("_touch_cached", 1 if bool(how[1]) else 0)
		get_window().size = how[0]
		await _ticks(4)
		var list: LevelList = LevelList.open(get_tree().root, "체력은 바로, 적의 수는 다음 방부터 바뀝니다. 이미 얻은 점수는 그대로입니다.", Callable())
		await _ticks(6)
		got.append(list._rows.size() - 1)
		var room: Rect2 = get_viewport().get_visible_rect()
		var box: Rect2 = (list._page.get_child(0) as Control).get_global_rect()
		if not room.encloses(box):
			over_edge.append([how[0], box])
		list.queue_free()
		await get_tree().process_frame
	OrientationGuard.set("_touch_cached", touch)
	get_window().size = Vector2i(1280, 720)
	_check("도중에 여는 난이도 창에는 전설 요원이 없다", got == [4, 4, 4], str(got))
	_check("난이도 창이 화면을 벗어나지 않는다", over_edge.is_empty(), str(over_edge))
	# 기록에서 잇는 판은 도중에서 시작하므로 전설 요원이 아니다
	GameState.start_main_game()
	GameState.level = Difficulty.LEGEND
	GameState.level_last = Difficulty.LEGEND
	GameState.save_act_snapshot()
	GameState.record_ending("extract_hi")
	_check("막 선택으로 이을 때는 베테랑 요원이 된다", PalimpsestStore.start_reentry(0) and GameState.level == Difficulty.VETERAN, "%d" % GameState.level)
	GameState.endings_seen.assign(seen)
	GameState.playthrough_count = finished
	GameState.legend_open = false
	GameState.legend_told = false
	GameState.level_last = Difficulty.FIELD
	GameState.level = Difficulty.FIELD
	GameState.reentry_run = false
	GameState.save_settings()
	SettingsStore.path = SettingsStore.SETTINGS_PATH
	RunStore.path = RunStore.RUN_PATH
	PalimpsestStore.path = PalimpsestStore.PALIMPSEST_PATH
	GameState.start_main_game()
	await get_tree().process_frame

# 난이도를 고르는 세 곳. 시작할 때의 첫 화면, 일시정지 화면, 쓰러진 화면이다.
func _level_pick_case() -> void:
	RunStore.path = SMOKE_RUN
	PalimpsestStore.path = SMOKE_PAGES
	get_window().size = Vector2i(1280, 720)
	get_tree().current_scene = null
	GameState.reset()
	GameState.clear_run()
	GameState.level_last = Difficulty.FIELD
	GameState.tutorial_done = true
	SceneRouter.go(get_tree(), SceneRouter.TITLE)
	var title: Node = await _arrive(SceneRouter.TITLE)
	title.call("_set_state", title.get("STATE_LEVEL"))
	await _ticks(40)
	var says: Array = title.get("_level_says")
	var read: Callable = func(k: int) -> String: return (says[k] as Label).text.replace("\u2060", "")      # 낱말이 갈라지지 않게 끼운 글자를 뺀다
	var first: Control = get_viewport().gui_get_focus_owner()
	_check("처음에는 현장 요원이 골라져 있고, 그 규칙이 적혀 있다", first is Button and (first as Button).text.contains(Loc.t("현장 요원")) and str(read.call(0)).contains("3칸"),
		"%s / %s" % [(first as Button).text if first is Button else "없음", read.call(0)])
	var seen: Array = []
	var worth: Array = []
	var wall: TitleBaked = (title.get("art") as TitleArt)._pic
	for b in title.get("buttons_box").find_children("*", "Button", true, false):
		for k in Difficulty.LEGEND:
			if (b as Button).text.contains(Loc.t(Difficulty.NAMES[k])):
				(b as Button).grab_focus()
				await get_tree().process_frame
				var all: PackedStringArray = PackedStringArray()
				for i in says.size():
					all.append(str(read.call(i)))
				seen.append(" ".join(all))
				worth.append(all[-1].contains("%d배" % Difficulty.SCORE[k]))
				GameState.level = k
				if k != Difficulty.STORY:
					worth.append(all[0].contains("%d칸" % GameState.effective_max_hp()))
				worth.append(wall == null or wall.level_now == k)
	GameState.level = Difficulty.FIELD
	_check("넷을 옮겨 다니면 표와 벽의 그림자가 따라 바뀌고, 표의 체력과 점수가 규칙과 같다", says.size() == Difficulty.RULES.size() and seen.size() == 4 and seen[0] != seen[1] and seen[1] != seen[2] and seen[2] != seen[3] and worth.all(func(w: bool) -> bool: return w), "%s %s" % [seen, worth])
	title.call("_on_level_picked", Difficulty.ROOKIE)
	await _ticks(40)
	_check("고르면 어디에서 시작할지 묻는다", int(title.get("state")) == int(title.get("STATE_DOORS")))
	title.call("_on_back_pressed")
	await _ticks(10)
	_check("뒤로 가면 난이도로 돌아온다", int(title.get("state")) == int(title.get("STATE_LEVEL")) and int(title.get("_level")) == Difficulty.ROOKIE)
	title.call("_start", false)
	await _arrive(SceneRouter.BRIEFING)
	_check("고른 난이도로 시작하고, 다음에도 그것이 먼저 골라져 있다", GameState.level == Difficulty.ROOKIE and GameState.level_last == Difficulty.ROOKIE and GameState.effective_max_hp() == 5 and GameState.player_hp == 5,
		"%d %d 하트 %d/%d" % [GameState.level, GameState.level_last, GameState.player_hp, GameState.effective_max_hp()])
	# 일시정지
	SceneRouter.go(get_tree(), SceneRouter.ROUTE_MAP)
	var map: Node = await _arrive(SceneRouter.ROUTE_MAP)
	map.call("_on_button_pressed", 0)
	var stage: Node = await _arrive(SceneRouter.STAGE)
	(stage.get("player") as Player).invuln = 9999.0
	await _ticks(20)
	stage.call("_show_pause")
	for i in 30:
		await get_tree().process_frame
	_press(stage.get("pause_overlay") as Node, "난이도")
	for i in 30:
		await get_tree().process_frame
	var lists: Array = get_tree().root.find_children("*", "LevelList", true, false)
	_check("일시정지에서 난이도 창이 열린다", lists.size() == 1)
	if lists.size() == 1:
		var rows: Array = (lists[0] as LevelList)._rows
		_check("지금 난이도에 초점이 있다", (rows[Difficulty.ROOKIE] as Button).has_focus())
		(rows[Difficulty.VETERAN] as Button).pressed.emit()
	for i in 10:
		await get_tree().process_frame
	var hud_row: Vector3i = _hearts_of((stage.get("hud") as StageHud).hp_hearts)
	_check("바꾸면 창이 닫히고 하트가 바로 바뀐다", GameState.level == Difficulty.VETERAN and get_tree().root.find_children("*", "LevelList", true, false).is_empty() and get_tree().paused,
		"%d" % GameState.level)
	stage.call("_on_pause_resume")
	for i in 10:
		await get_tree().process_frame
	hud_row = _hearts_of((stage.get("hud") as StageHud).hp_hearts)
	_check("방의 하트도 셋이 된다", hud_row == Vector3i(3, 3, 0), str(hud_row))
	# 쓰러진 화면
	GameState.register_death()
	SceneRouter.go(get_tree(), SceneRouter.DEATH)
	var fell: Node = await _arrive(SceneRouter.DEATH)
	_bind_like_main()
	await _tap(_key(KEY_ENTER))
	await _tap(_pad(JOY_BUTTON_A))
	await _ticks(10)
	_check("쓰러지기 전부터 두드리던 키가 첫 줄을 고르지 않는다", get_tree().current_scene == fell and is_instance_valid(fell))
	await _ticks(70)
	var was: String = str(fell.get("resume_text"))
	_check("쓰러진 화면의 첫 줄에 초점이 있고, 다시 시작할 자리가 적혀 있다", (fell.get("_rows") as Array).size() == 3 and ((fell.get("_rows") as Array)[0] as Button).has_focus()
		and ((fell.get("_rows") as Array)[0] as Button).text == Loc.t(was), was)
	await _tap(_key(KEY_DOWN))
	await _tap(_key(KEY_ENTER))
	await _ticks(20)
	lists = get_tree().root.find_children("*", "LevelList", true, false)
	_check("쓰러진 화면의 둘째 줄을 누르면 난이도 창이 열린다", lists.size() == 1)
	if lists.size() == 1:
		((lists[0] as LevelList)._rows[Difficulty.ROOKIE] as Button).pressed.emit()
	await _ticks(10)
	_check("쉬운 쪽으로 바꾸면 다시 시작할 자리가 그 스테이지로 바뀌고 화면에 적힌다", GameState.level == Difficulty.ROOKIE and str(fell.get("resume_text")) != was and GameState.death_restart_in_place and GameState.player_hp == 5,
		"%s 에서 %s, 하트 %d" % [was, fell.get("resume_text"), GameState.player_hp])
	fell.call("_restart_stage")
	stage = await _arrive(SceneRouter.STAGE)
	_check("그 스테이지로 다시 들어간다", GameState.current_stage == 0 and GameState.route_history.size() == 1, "%d %d" % [GameState.current_stage, GameState.route_history.size()])
	get_tree().current_scene.queue_free()
	RunStore.path = RunStore.RUN_PATH
	PalimpsestStore.path = PalimpsestStore.PALIMPSEST_PATH
	GameState.level_last = Difficulty.FIELD
	GameState.level = Difficulty.FIELD
	GameState.tutorial_done = false
	GameState.start_main_game()
	await get_tree().process_frame

func _hearts_of(row: Object) -> Vector3i:
	return Vector3i(int(row.get("hp")), int(row.get("max_hp")), int(row.get("extra")))

# 방마다 깨고 나서 받는 경험치의 가장 적은 값(x)과 가장 많은 값(y). 게임이 클리어를 처리하는 함수를 그대로 부른다.
# 회복 방은 체력이 가득할 때, 도전 방은 제때 나왔을 때 더 준다.
func _clear_gains() -> Dictionary:
	var gains: Dictionary = {}
	for r in RouteData.ALL_ROUTES:
		var route: Dictionary = r
		var got: Vector2i = Vector2i.ZERO
		for well in 2:
			GameState.start_main_game()
			GameState.current_stage = 1
			GameState.record_route_choice(route, "")
			GameState.player_hp = GameState.effective_max_hp() if well == 1 else 1
			GameState.on_stage_clear()
			got[well] = GameState.player_xp
		gains[str(route["id"])] = got
	return gains

# 그 까닭이 이 카드들 앞에서 맞는 말인가. 고를 것이 없으면 까닭도 없어야 한다.
func _reason_holds(said: String, id: String, pool: Array, gains: Dictionary, dark: String) -> bool:
	if said == "" or pool.size() == 1:
		return said == "" and pool.size() == 1
	var risks: Array = []                         # 카드에 적힌 위험. 숨은 방은 물음표다
	var risk: int = int(RouteData.get_route_by_id(id)["risk"])
	var gain: String = str(RouteData.get_route_by_id(id)["reward_type"])
	var pays: bool = true                         # 더 쉬운 방보다 경험치를 더 주고, 더 많이 주는 카드가 따로 없는가
	for r in pool:
		var route: Dictionary = r
		if bool(route.get("hidden", false)):
			continue
		risks.append(int(route["risk"]))
		if str(route["id"]) != id:
			var spare: int = (gains[id] as Vector2i).x - (gains[str(route["id"])] as Vector2i).y
			pays = pays and spare >= (1 if int(route["risk"]) < risk else 0)
	var differ: bool = risks.min() != risks.max()
	var hurt: bool = GameState.player_hp < GameState.effective_max_hp() and not GameState.is_act_start(GameState.current_stage)      # 막이 바뀌면 가득 찬 채로 들어간다
	var fits: Dictionary = {
		"first": differ and risk == risks.min(),
		"struggling": differ and risk == risks.min(),
		"skilled": differ and risk == risks.max() and pays,      # 이 까닭은 모두 쉬운 길보다 경험치를 더 받는다고 말한다
		"steady": differ and risk == 2,
		"record": hurt and gain == "record",
		"dark": id == dark and MapData.is_dark(id) and not GameState.route_history.any(func(past: Variant) -> bool: return MapData.is_dark(str(past))),
		"pay_" + gain: true,
	}
	if dark != "" and not said in RouteData.REC_REASON["dark"]:
		return false                              # 처음 만나는 불 꺼진 방이 있으면 그 길을 그 까닭으로 권한다
	for key: String in RouteData.REC_REASON:
		if said in RouteData.REC_REASON[key] and bool(fits.get(key, false)):
			return true
	return false
