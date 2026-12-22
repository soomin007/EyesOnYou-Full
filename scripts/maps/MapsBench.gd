class_name MapsBench
extends RefCounted

# 계측용 계열 맵의 배치 자료. 봇 벤치 두 종. 게임에는 나오지 않는다.
# 게임은 이 파일을 직접 부르지 않고 MapData.get_layout 으로 읽는다. 사전의 키 뜻과 맵을 새로 넣는 순서는
# scripts/MapData.gd 머리말에 있다.

# ─── 저지선 (ARENA, 웨이브 6) · 부서지는 엄폐 농성(pop-and-shoot) · 막4~5 s11~12 ─────────
# 정체성: 부서지는 바리케이드(DestructibleCover) 뒤에서 몸을 내밀어 쏘고 숨으며(pop-and-shoot) 밀려오는
#   웨이브를 저지한다. 좌우 벽 포탑(traps, LoS 무관)이 바리케이드를 지속 사격해 갉아 → 엄폐는 유한 자원.
#   엄폐가 부서질수록 노출이 커져 후반 긴장이 고조된다. 부서지기 전에 다 정리하는 게 목표.
# 손맛 차별: datacenter(자유 사냥 이동)·reactor(코어 방어)와 달리 "엄폐에 의존해 한 자리를 버티는" 농성.
#   근접(patrol/bomber/shield)=엄폐 사이 갭으로 접근 / 원거리(발판 sniper)=엄폐 위 각으로 pop 타이밍 압박.
# 클리어=웨이브 3 전멸(ENEMY_CLEAR). 램프: risk3(막2 고조).
# ── 봇 계측 전용 벤치 맵 (게임 미노출 · RouteData 미등록이라 선택지에 안 뜬다) ──
# 표준 조우(순찰 2+폭탄병 1)를 3웨이브 반복: 빌드별 처치 시간의 순수 비교가 목적.
# 평지 단일 구성인 이유: 수직 지형은 봇의 등반 한계가 측정을 오염시킨다(datacenter 교훈).
# 방패병 제외 이유: 상성 카운터(폭발물)를 요구하는 특수 케이스라 화력 비교엔 잡음.
static func _bot_bench() -> Dictionary:
	return {
		"world_type":   "ARENA",
		# 엘리트 롤 잠금 · 후반 스테이지 계측(막5 벤치)에서 확률 승격이 분산을 오염시키지 않게.
		# 막 진행 강화(HP·사격 빈도)는 결정적이라 그대로 측정된다.
		"elite_chance": 0.0,
		"world_size":   Vector2(1600.0, 760.0),
		"player_start": Vector2(200.0, 620.0),
		"goal_type":    "ENEMY_CLEAR",
		"goal_pos":     Vector2.ZERO,
		"camera_mode":  "FIXED",
		"ground_y":     680.0,
		"platforms":    [],
		"waves": [
			{"trigger": "immediate",  "banner": "WAVE 1", "enemies": {
				"patrol": [Vector2(1000.0, 650.0), Vector2(1350.0, 650.0)],
				"bomber": [Vector2(1200.0, 650.0)]}},
			{"trigger": "prev_clear", "banner": "WAVE 2", "enemies": {
				"patrol": [Vector2(1000.0, 650.0), Vector2(1350.0, 650.0)],
				"bomber": [Vector2(1200.0, 650.0)]}},
			{"trigger": "prev_clear", "banner": "WAVE 3", "enemies": {
				"patrol": [Vector2(1000.0, 650.0), Vector2(1350.0, 650.0)],
				"bomber": [Vector2(1200.0, 650.0)]}},
		],
		"enemies": {
			"patrol": [Vector2(1000.0, 650.0), Vector2(1350.0, 650.0)],
			"bomber": [Vector2(1200.0, 650.0)],
		},
		"rewards": {"xp_orbs": [], "hp_pickups": []},
	}

# 막5 벤치(봇 계측 전용 · 게임 미노출) · 후반 표준 조우의 실전형 구성. 순찰만으론 만렙 빌드가
# 첫 공격 사이클 전에 전멸시켜 피탄이 안 잡힌다(2026-08-18 실측) · 실제 막5 조우처럼 원거리
# 위협(저격 협공)을 섞어야 "만렙이 공짜로 이기는가"가 측정된다. 방패병(정면 교착)과 드론
# (공중 · 유도 없는 빌드는 못 잡아 90s 타임아웃 실측)은 봇이 해소 못 해 데드락 · 제외
# (datacenter 교훈과 동형: 봇이 못 푸는 조우를 스위트에 넣지 않는다).
static func _bot_bench_late() -> Dictionary:
	return {
		"world_type":   "ARENA",
		"elite_chance": 0.0,
		"world_size":   Vector2(1600.0, 760.0),
		"player_start": Vector2(200.0, 620.0),
		"goal_type":    "ENEMY_CLEAR",
		"goal_pos":     Vector2.ZERO,
		"camera_mode":  "FIXED",
		"ground_y":     680.0,
		"platforms":    [],
		"waves": [
			{"trigger": "immediate",  "banner": "WAVE 1", "enemies": {
				"patrol": [Vector2(1000.0, 650.0), Vector2(1350.0, 650.0)],
				"sniper": [Vector2(1480.0, 650.0)]}},
			{"trigger": "prev_clear", "banner": "WAVE 2", "enemies": {
				"patrol": [Vector2(1000.0, 650.0), Vector2(1350.0, 650.0)],
				"sniper": [Vector2(1480.0, 650.0)],
				"bomber": [Vector2(1200.0, 650.0)]}},
			{"trigger": "prev_clear", "banner": "WAVE 3", "enemies": {
				"patrol": [Vector2(1000.0, 650.0), Vector2(1350.0, 650.0)],
				"sniper": [Vector2(1480.0, 650.0), Vector2(120.0, 650.0)]}},
		],
		"enemies": {
			"patrol": [Vector2(1000.0, 650.0), Vector2(1350.0, 650.0)],
			"sniper": [Vector2(1480.0, 650.0)],
		},
		"rewards": {"xp_orbs": [], "hp_pickups": []},
	}
