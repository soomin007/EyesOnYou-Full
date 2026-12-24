class_name MapsTrial
extends RefCounted

# 어두운 방 시험판의 배치 자료(docs/design/dark_trial.md). 본편에는 나오지 않고 Trial 만 연다.
# 바닥 윗면은 600, 위층 윗면은 440 이다. 발판의 윗면은 pos.y 에서 12 를 뺀 높이다.
# 사전의 "night" 뜻은 scripts/stage/StageNight.gd 머리말에 있다.

const GROUND: float = 600.0
const UPPER: float = 440.0

static func _deck(x0: float, x1: float, top: float) -> Dictionary:
	return {"pos": Vector2((x0 + x1) * 0.5, top + 12.0), "w": x1 - x0}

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
