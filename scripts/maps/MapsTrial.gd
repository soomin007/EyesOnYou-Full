class_name MapsTrial
extends RefCounted

# 어두운 방 시험판의 배치 자료(docs/design/dark_trial.md). 본편에는 나오지 않고 Trial 만 연다.
# 바닥 윗면은 600, 위층 윗면은 440 이다. 발판의 윗면은 pos.y 에서 12 를 뺀 높이다.
# 사전의 "night" 뜻은 scripts/stage/StageNight.gd 머리말에 있다.

const GROUND: float = 600.0
const UPPER: float = 440.0

static func _deck(x0: float, x1: float, top: float) -> Dictionary:
	return {"pos": Vector2((x0 + x1) * 0.5, top + 12.0), "w": x1 - x0}

# 본편의 첫 방(외곽 진입로)에 같은 규칙을 입힌 것. 발판과 출구와 그림은 본편의 것을 그대로 쓰고(RoomMark.WORN), 경비와 등만 새로 놓았다.
# 본편의 경비 다섯을 그대로 세워 보니 셋이 등을 돌리고 있어서, 걸어가며 쏘기만 해도 아무도 요원을 못 보고 12초 만에 끝났다.
# 그래서 경비가 오는 쪽을 보게 돌려세우고, 지붕을 타고 넘어가 등 뒤로 떨어지는 길을 빠른 길로 삼았다.
# 등은 본편의 그림에서 이미 빛이 고여 있는 자리(셔터 밑, 열린 문, 가게 앞)에 맞췄다.
static func _dark_alley() -> Dictionary:
	var d: Dictionary = MapsOutskirts._back_alley()
	d.erase("boxes")
	d.erase("devices")
	d["player_start"] = Vector2(140.0, GROUND)
	d["elite_chance"] = 0.0
	d["no_spike_fallback"] = true
	d["enemies"] = {}
	d["rewards"] = {"xp_orbs": [], "hp_pickups": []}
	d["night"] = {
		"acts": [
			{"x": 0.0, "start": Vector2(140.0, GROUND)},
			{"x": 1010.0, "start": Vector2(1030.0, GROUND)},
			{"x": 1810.0, "start": Vector2(1815.0, GROUND)},
		],
		"lamps": [
			{"act": 0, "pos": Vector2(552.0, 452.0), "reach": 78.0, "foot": GROUND, "bare": true},
			{"act": 1, "pos": Vector2(1670.0, 470.0), "reach": 125.0, "foot": GROUND, "bare": true},
			{"act": 2, "pos": Vector2(2060.0, 420.0), "reach": 95.0, "foot": GROUND, "bare": true},
		],
		# 둘씩 짝을 지어 세웠다. 하나는 이쪽을 보고 서 있고 하나는 그 뒤를 오간다. 앞에서 덤비면 한쪽이 무전을 치는 동안 다른 쪽이 쏘고,
		# 오가는 경비가 돌아선 사이에 발판을 타고 넘어가면 둘을 잇달아 소리 없이 쓰러뜨릴 수 있다.
		# 다시 서는 자리(acts 의 start)는 앞 만남에서 지나친 경비의 눈이 닿지 않는 곳이어야 한다.
		"guards": [
			{"act": 0, "pos": Vector2(660.0, GROUND), "face": -1, "post": true},
			{"act": 0, "pos": Vector2(770.0, GROUND), "face": 1, "range": 50.0},
			# 함석 창고 지붕에서 내려다보는 경비와 그 앞을 도는 순찰병, 가게 불빛 아래의 경비와 그 위를 오가는 경비
			{"act": 1, "pos": Vector2(1110.0, 508.0), "face": -1, "post": true},
			{"act": 1, "pos": Vector2(1360.0, GROUND), "face": 1, "range": 90.0},
			{"act": 1, "pos": Vector2(1660.0, GROUND), "face": -1, "post": true},
			{"act": 1, "pos": Vector2(1500.0, 448.0), "face": 1, "range": 56.0},
			# 비계 위를 오가는 경비와 손전등을 든 순찰병, 그리고 출구 앞을 도는 경비
			{"act": 2, "pos": Vector2(1900.0, 508.0), "face": 1, "range": 60.0},
			{"act": 2, "pos": Vector2(2275.0, GROUND), "face": 1, "range": 80.0, "lantern": true},
			{"act": 2, "pos": Vector2(2525.0, GROUND), "face": -1, "range": 75.0},
		],
	}
	return d

static func _dark_trial() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(3600.0, 720.0),
		"player_start": Vector2(120.0, GROUND),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(3530.0, 540.0),
		"camera_mode":  "HORIZONTAL",
		"ground_y":     GROUND,
		"elite_chance": 0.0,
		"no_spike_fallback": true,
		"platforms": [
			# ① 뒤에서, 그리고 등
			_deck(640.0, 1330.0, UPPER),
			# ② 뚫린 홀
			_deck(1540.0, 1860.0, UPPER), _deck(2010.0, 2370.0, UPPER),
			# ③ 빼앗긴 눈
			_deck(2680.0, 2900.0, UPPER),
		],
		# 위층으로 오르는 계단 셋(scripts/stage/Flight.gd). 저마다 회랑의 왼쪽 끝에 닿는다.
		"flights": [[408.0, GROUND, 640.0, UPPER], [1308.0, GROUND, 1540.0, UPPER], [2448.0, GROUND, 2680.0, UPPER]],
		# 어깨보다 높은 상자. 손전등과 총알과 눈길을 막아 주므로 뒤에 숨을 수 있고, 뛰어서 넘는다.
		"hurdles": [{"x": 704.0, "w": 56.0, "h": 64.0}, {"x": 1600.0, "w": 64.0, "h": 64.0}, {"x": 2752.0, "w": 64.0, "h": 64.0}],
		# 출구 앞의 문은 VEIL 이 연다. 요원이 그 앞을 잠깐 지켜야 하므로, 뒤를 정리하지 않고 달려온 요원은 여기서 총에 맞는다.
		"mid_gate": {"x": 3440.0, "mode": "veil", "own_hint": true},
		"enemies": {},
		"rewards": {"xp_orbs": [], "hp_pickups": []},
		"night": {
			"acts": [
				{"x": 0.0, "start": Vector2(120.0, GROUND)},
				{"x": 1410.0, "start": Vector2(1286.0, GROUND)},
				{"x": 2500.0, "start": Vector2(2400.0, GROUND)},
			],
			"lamps": [
				{"act": 0, "pos": Vector2(900.0, 480.0), "reach": 120.0, "foot": GROUND},
				{"act": 1, "pos": Vector2(1935.0, 330.0), "reach": 125.0, "foot": GROUND},
				{"act": 2, "pos": Vector2(2995.0, 340.0), "reach": 125.0, "foot": GROUND},
			],
			"guards": [
				# 등을 보이고 선 경비. 붙어서 쏘기를 배운다.
				{"act": 0, "pos": Vector2(440.0, GROUND), "face": 1, "post": true},
				# 등불 건너에서 이쪽을 지켜보는 경비
				{"act": 0, "pos": Vector2(1200.0, GROUND), "face": -1, "post": true},
				# 아래층을 도는 순찰병과 위층을 오가며 내려다보는 경비
				{"act": 1, "pos": Vector2(1890.0, GROUND), "face": -1, "range": 165.0, "lantern": true},
				{"act": 1, "pos": Vector2(2160.0, UPPER), "face": -1, "range": 120.0},
				# 등불 밑의 거짓 윤곽, VEIL 이 못 보는 진짜, 출구를 지키는 경비
				{"act": 2, "pos": Vector2(2995.0, GROUND), "face": -1, "forged": true},
				{"act": 2, "pos": Vector2(2980.0, GROUND), "face": 1, "range": 160.0, "unseen": true},
				{"act": 2, "pos": Vector2(3240.0, GROUND), "face": -1, "post": true},
				# 순찰병의 뒤를 봐 주는 경비. 앞에서 덤비면 한쪽이 무전을 치는 동안 다른 쪽이 쏜다.
				{"act": 1, "pos": Vector2(2130.0, GROUND), "face": -1, "post": true},
			],
			# VEIL 을 끊는 방해 장치. 출구를 지키는 경비의 뒤에 있다.
			"jammer": {"act": 2, "pos": Vector2(3330.0, GROUND)},
		},
	}

# 최종 보스전 시험판의 무대, 중앙 배선실(docs/design/final_boss.md). 카메라가 움직이지 않는 한 화면이라 요원과 보스와 장치가 늘 함께 보인다.
# 여기에는 방에 붙박인 발판만 적는다. 싸움 가운데 부서지는 가운데 발판(500~780, 윗면 404)과 매단 디딤판 둘(376~452, 828~904, 윗면 452),
# 그리고 보스와 장치는 scripts/final 이 세운다. 층과 층 사이를 96px 로 두어 이중 점프가 없어도 한 번 뛰어 오른다.
static func _wiring() -> Dictionary:
	return {
		"world_type":   "ARENA",
		"world_size":   Vector2(1280.0, 720.0),
		"player_start": Vector2(220.0, 566.0),
		"goal_type":    "ENEMY_CLEAR",
		"goal_pos":     Vector2.ZERO,
		"camera_mode":  "FIXED",
		"ground_y":     596.0,
		"elite_chance": 0.0,
		"no_spike_fallback": true,
		"platforms": [
			_deck(96.0, 320.0, 500.0),
			_deck(960.0, 1184.0, 500.0),
			_deck(40.0, 170.0, 404.0),
			_deck(1110.0, 1240.0, 404.0),
			_deck(230.0, 380.0, 308.0),
			_deck(900.0, 1050.0, 308.0),
		],
		"enemies": {},
		"rewards": {"xp_orbs": [], "hp_pickups": []},
		"spikes": [],
		"devices": ["link", "crane", "ring"],             # 케이블과 접속함, 보스가 빼앗은 정비 팔, 배선 고리(BakedDevice.needs)
	}

# 끊고 잇기 시험판의 선로(scripts/cut/CutLine.gd). 요원이 빼앗은 열차에 올라타 시설 안까지 달리는 방이다.
# 정비 통로 하나로 시작해서, 그 뒤로는 열차의 지붕이 바닥이다. 달리는 길 위에는 높은 정비 다리만 둔다. 적과 열차와 들보와 셔터는
# CutLine 이 세운다.
static func _cut_line() -> Dictionary:
	return {
		"world_type":   "HORIZONTAL",
		"world_size":   Vector2(13200.0, 480.0),
		"player_start": Vector2(140.0, 380.0),
		"goal_type":    "POSITION",
		"goal_pos":     Vector2(13040.0, 380.0),
		"camera_mode":  "HORIZONTAL",
		"ground_y":     420.0,
		"elite_chance": 0.0,
		"no_spike_fallback": true,
		"platforms": [
			_deck(420.0, 530.0, 336.0),
			_deck(580.0, 1560.0, 258.0),
			_deck(1400.0, 1500.0, 336.0),                                  # 선로의 문에서 돌아온 사람이 통로로 곧장 올라가는 디딤판
			_deck(4560.0, 4900.0, 150.0),
			_deck(5860.0, 6180.0, 150.0),
			_deck(9180.0, 9340.0, 150.0),
		],
		"hurdles": [MapData.terrace(11500.0, 11860.0, 336.0, 420.0)],      # 하역 승강장
		"enemies": {},
		"rewards": {"xp_orbs": [], "hp_pickups": []},
		"spikes": [],
	}
