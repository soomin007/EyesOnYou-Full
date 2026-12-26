class_name AimRooms
extends RefCounted

# 총구를 겨눠 주는 시험판의 방 셋. 본편의 밝은 방을 그림 그대로 쓰고 적과 보상만 새로 놓는다.
# 적을 적는 법은 본편의 맵 자료와 같다(MapData.enemy_pos, enemy_traits). "ambushes" 는 요원이 x 를 지나면 들어오는 무리이고,
# 본편과 달리 한 방에 여럿이다. 들이는 일은 AimStage 가 맡는다.
#
# 자리를 고르는 셈: 바닥에 선 요원의 총구는 바닥에서 31 위에 있다. 발판 끝에서 안으로 d 만큼 들어선 적은 올려다보는 각이
# atan(27 / d) 보다 작을 때만 맞는다. 끝에 선 적은 달리면서도 맞고, 안쪽에 선 적은 뛰어올라야 맞는다. 둘을 섞는다.
#
# 발판 위의 순찰병은 수평으로만 쏘아서 바닥의 요원을 다치게 하지 못한다. 요원의 발을 재촉하는 것은 유탄병(선 자리로 던진다)과
# 자폭병(서 있으면 따라잡는다)이다. 유탄병은 VEIL 이 겨누는 거리(430)보다 먼 540 에서 던지므로, 멀찍이 서서 쏘는 자리가 없다.

const FLOOR: float = 600.0

# route, seg 는 본편의 방, stage 는 그 방이 나오는 스테이지(막이 정해지고, 막에 따라 함께 겨누는 순찰병의 수가 정해진다)
const ROOMS: Array = [
	{
		# 위아래의 적을 달리면서 맞힌다. 발판 끝마다 하나씩 서 있고, 몇은 요원을 보면 바닥으로 내려온다. 바닥에서도 오고 등 뒤로도 들어온다.
		"route": "route_demolition_zone", "seg": 0, "stage": 1,
		"enemies": {
			"patrol": [
				{"pos": Vector2(484, 448), "face": -1, "post": true},
				{"pos": Vector2(790, 508), "face": -1},
				{"pos": Vector2(976, 428), "face": -1, "post": true},
				{"pos": Vector2(1100, 428), "face": -1, "post": true},
				{"pos": Vector2(1160, 600), "face": -1},
				{"pos": Vector2(1300, 498), "face": -1, "post": true},
				{"pos": Vector2(1720, 600), "face": -1},
				{"pos": Vector2(2014, 428), "face": -1, "post": true},
				{"pos": Vector2(2140, 428), "face": -1},
				{"pos": Vector2(2240, 358), "face": -1, "post": true},
				{"pos": Vector2(2474, 428), "face": -1, "post": true},
				{"pos": Vector2(2570, 428), "face": -1, "post": true},
				{"pos": Vector2(2806, 478), "face": -1, "post": true},
				{"pos": Vector2(2990, 600), "face": -1},
			],
			"drone": [Vector2(1560, 380)],
		},
		"ambushes": [
			{"x": 1320.0, "enemies": {"bomber": [Vector2(900, 600), Vector2(1760, 600)]}},
			{"x": 1980.0, "enemies": {"patrol": [Vector2(1660, 600)], "bomber": [Vector2(1560, 600), Vector2(2420, 600)]}},
		],
		"orbs": [Vector2(1040, 408), Vector2(1300, 470), Vector2(2280, 330), Vector2(2520, 408), Vector2(2860, 458)],
	},
	{
		# 방패병을 뛰어넘으며 위에서 쏜다. 셋 다 머리 위가 트인 자리에 있다. 자폭병은 방패병 앞에서 망설이는 요원의 등을 민다.
		"route": "route_substation", "seg": 1, "stage": 4,
		"enemies": {
			"shield": [
				{"pos": Vector2(860, 600), "face": -1},
				{"pos": Vector2(1800, 600), "face": -1},
				{"pos": Vector2(2820, 600), "face": -1},
			],
			"patrol": [
				{"pos": Vector2(544, 438), "face": -1, "post": true},
				{"pos": Vector2(690, 438), "face": -1, "post": true},
				{"pos": Vector2(950, 428), "face": -1, "post": true},
				{"pos": Vector2(1250, 318), "face": -1, "post": true},
				{"pos": Vector2(1444, 438), "face": -1, "post": true},
				{"pos": Vector2(1590, 438), "face": -1, "post": true},
				{"pos": Vector2(2024, 418), "face": -1, "post": true},
				{"pos": Vector2(2136, 418), "face": -1, "post": true},
				{"pos": Vector2(2444, 438), "face": -1, "post": true},
				{"pos": Vector2(2590, 438), "face": -1, "post": true},
			],
			"drone": [Vector2(1420, 380)],
			"grenadier": [{"pos": Vector2(2236, 308), "face": -1, "post": true}, {"pos": Vector2(2960, 448), "face": -1, "post": true}],
		},
		"ambushes": [
			{"x": 1240.0, "enemies": {"bomber": [Vector2(780, 600), Vector2(1680, 600)]}},
			{"x": 2260.0, "enemies": {"bomber": [Vector2(1800, 600), Vector2(1700, 600)]}},
			{"x": 2900.0, "enemies": {"bomber": [Vector2(3340, 600)], "patrol": [Vector2(3420, 600)]}},
		],
		"orbs": [Vector2(1000, 408), Vector2(1300, 300), Vector2(2280, 290), Vector2(2520, 418), Vector2(3060, 428)],
	},
	{
		# 앞뒤에서 쉬지 않고 몰려온다. 그 사이를 대시와 점프로 빠져나가며 쏜다. 등 뒤의 자폭병은 달리는 요원에게는 닿지 않고, 서 있는 요원만 잡는다.
		"route": "route_warehouse", "seg": 1, "stage": 4,
		"enemies": {
			"patrol": [
				{"pos": Vector2(474, 438), "face": -1, "post": true},
				{"pos": Vector2(640, 438), "face": -1, "post": true},
				{"pos": Vector2(1014, 418), "face": -1, "post": true},
				{"pos": Vector2(1454, 428), "face": -1, "post": true},
				{"pos": Vector2(1546, 428), "face": -1, "post": true},
				{"pos": Vector2(1994, 418), "face": -1, "post": true},
				{"pos": Vector2(2126, 418), "face": -1, "post": true},
				{"pos": Vector2(2474, 438), "face": -1, "post": true},
				{"pos": Vector2(2640, 438), "face": -1, "post": true},
				{"pos": Vector2(2914, 428), "face": -1, "post": true},
				{"pos": Vector2(3684, 438), "face": -1, "post": true},
				{"pos": Vector2(4124, 428), "face": -1, "post": true},
				{"pos": Vector2(4236, 428), "face": -1, "post": true},
			],
			"drone": [Vector2(3560, 380)],
			"grenadier": [{"pos": Vector2(1144, 308), "face": -1, "post": true}, {"pos": Vector2(1826, 308), "face": -1, "post": true}, {"pos": Vector2(3264, 308), "face": -1, "post": true}],
		},
		"ambushes": [
			{"x": 620.0, "enemies": {"bomber": [Vector2(1080, 600), Vector2(1240, 600)], "patrol": [Vector2(280, 600)]}},
			{"x": 1160.0, "enemies": {"bomber": [Vector2(720, 600), Vector2(1600, 600)], "patrol": [Vector2(1700, 600)]}},
			{"x": 1700.0, "enemies": {"bomber": [Vector2(1260, 600)], "shield": [Vector2(2200, 600)]}},
			{"x": 2240.0, "enemies": {"bomber": [Vector2(2680, 600), Vector2(2800, 600)], "patrol": [Vector2(1800, 600)]}},
			{"x": 2780.0, "enemies": {"bomber": [Vector2(2340, 600)], "patrol": [Vector2(3240, 600), Vector2(3040, 428)]}},
			{"x": 3320.0, "enemies": {"bomber": [Vector2(3760, 600), Vector2(2880, 600)], "shield": [Vector2(3880, 600)], "patrol": [Vector2(3840, 438)]}},
			{"x": 3860.0, "enemies": {"bomber": [Vector2(3420, 600), Vector2(4300, 600)], "patrol": [Vector2(4400, 600)]}},
		],
		"orbs": [Vector2(1080, 408), Vector2(2560, 418), Vector2(3760, 418)],
	},
]

# 본편의 방 자료에 이 판의 적과 보상을 입힌다(MapData.dress). 이 판의 방이 아니면 그대로 돌려준다.
# 방 그림은 배치의 지문으로 찾으므로(RoomMark), 그림을 찾는 쪽이 받는 자료(MapData.room)에서는 지문에 드는 것을 건드리지 않는다.
# 방을 세우는 쪽이 받는 자료(MapData.get_layout)에서만 전기와 컨베이어와 떨어지는 잔해와 접속함을 뺀다. 배울 것을 하나로 두려는 것이다.
static func dress(rid: String, seg: int, data: Dictionary) -> Dictionary:
	var mine: Dictionary = {}
	for r: Dictionary in ROOMS:
		if str(r["route"]) == rid and int(r["seg"]) == seg:
			mine = r
	if mine.is_empty():
		return data
	var out: Dictionary = data.duplicate()
	out["enemies"] = mine["enemies"]
	out["ambushes"] = mine["ambushes"]
	out["rewards"] = {"xp_orbs": mine["orbs"], "hp_pickups": []}
	out["traps"] = []
	out["route_lines"] = []
	out["elite_chance"] = 0.0
	out["no_spike_fallback"] = true
	if out.has("segment_index"):
		for k: String in ["debris_zones", "arc_zones", "conveyors", "boxes", "held"]:
			out.erase(k)
		out["segment_index"] = 0
		out["segment_count"] = 1
	return out
