class_name GunRooms
extends RefCounted

# 적의 총을 주워 쓰는 시험 방 넷. 본편의 방을 그림 그대로 쓰고 적만 새로 놓는다.
# 앞의 세 방은 총을 하나씩 가르친다. 총을 든 적이 먼저 혼자 나와서 그 총을 쏘아 보이고, 그 총이 잘 통하는 적이 바로 뒤에 온다.
#   1 기관총       떼가 끊이지 않고 내려온다
#   2 저격총       방패병을 앞세운 적이 바닥에 한 줄로 늘어서 있다
#   3 유탄 발사기   방패병 뒤에 경비가 셋씩 뭉쳐 서 있다
#   4 셋을 모두 섞는다. 어느 총을 주울지, 어디에 쓸지를 요원이 고른다
# 적을 적는 법은 본편의 맵 자료와 같다(MapData.enemy_pos, enemy_traits, StageRush). {"arms": "mg"} 는 그 총을 들고 있다가 떨어뜨린다.
# 발판 위에 선 적의 y 는 발판의 y 에서 22 를 뺀 값이다.

const ROOMS: Array = [
	{
		"route": "route_server_hall", "seg": 0, "stage": 6,
		"enemies": {
			"patrol": [
				{"pos": Vector2(960, 600), "face": -1, "ace": true, "arms": "mg"},
				{"pos": Vector2(2300, 600), "face": -1, "ace": true, "arms": "mg"},
			],
		},
		"rush": [
			{"x": 980.0, "men": [1420.0, 1470.0, 1520.0, 1570.0, 1620.0, 560.0]},
			{"x": 1010.0, "men": [1480.0, 1530.0, 1580.0, 1630.0, 1680.0, 620.0]},
			{"x": 1060.0, "men": [1540.0, 1590.0, 1640.0, 1690.0, 720.0]},
			{"x": 2320.0, "men": [2700.0, 2750.0, 2800.0, 2850.0, 2900.0, 1900.0]},
			{"x": 2360.0, "men": [{"x": 2740.0, "tough": true}, {"x": 2790.0, "tough": true}, 2840.0, 2890.0, 2940.0, 1960.0]},
			{"x": 2900.0, "men": [3240.0, 3290.0, 3340.0, 3390.0, 3440.0, 2480.0]},
			{"x": 2940.0, "men": [{"x": 3280.0, "tough": true}, 3330.0, 3380.0, 3430.0, 2540.0]},
		],
	},
	{
		"route": "route_warehouse", "seg": 0, "stage": 3,
		"enemies": {
			"sniper": [
				{"pos": Vector2(660, 448), "face": -1, "post": true, "arms": "rifle"},
				{"pos": Vector2(1800, 448), "face": -1, "post": true, "arms": "rifle"},
			],
			"shield": [
				{"pos": Vector2(1160, 600), "face": -1},
				{"pos": Vector2(2240, 600), "face": -1},
				{"pos": Vector2(2300, 600), "face": -1},
			],
			"patrol": [
				{"pos": Vector2(1230, 600), "face": -1, "ace": false},
				{"pos": Vector2(1290, 600), "face": -1, "ace": false},
				{"pos": Vector2(1350, 600), "face": -1, "ace": false},
				{"pos": Vector2(2360, 600), "face": -1, "ace": false},
				{"pos": Vector2(2420, 600), "face": -1, "ace": true},
			],
		},
		"rush": [
			{"x": 1240.0, "men": [{"kind": "shield", "x": 1560.0}, 1610.0, 1660.0, 860.0]},
			{"x": 2200.0, "men": [{"x": 2560.0, "ace": true}, {"kind": "shield", "x": 2610.0}, 2660.0, 2710.0, 1820.0]},
		],
	},
	{
		"route": "route_warehouse", "seg": 1, "stage": 4,
		"heal": [Vector2(2480, 570), Vector2(3540, 570)],
		"enemies": {
			"grenadier": [
				{"pos": Vector2(880, 600), "face": -1, "arms": "tube"},
				{"pos": Vector2(1900, 600), "face": -1, "arms": "tube"},
				{"pos": Vector2(2900, 600), "face": -1, "arms": "tube"},
				{"pos": Vector2(3880, 600), "face": -1, "arms": "tube"},
			],
			"shield": [
				{"pos": Vector2(1270, 600), "face": -1, "post": true},
				{"pos": Vector2(2150, 600), "face": -1, "post": true},
				{"pos": Vector2(3150, 600), "face": -1, "post": true},
			],
			"patrol": [
				{"pos": Vector2(1320, 600), "face": -1, "post": true, "ace": false},
				{"pos": Vector2(1365, 600), "face": -1, "post": true, "ace": false},
				{"pos": Vector2(1410, 600), "face": -1, "post": true, "ace": false},
				{"pos": Vector2(2200, 600), "face": -1, "post": true, "ace": false},
				{"pos": Vector2(2245, 600), "face": -1, "post": true, "ace": false},
				{"pos": Vector2(2290, 600), "face": -1, "post": true, "ace": false},
				{"pos": Vector2(3200, 600), "face": -1, "post": true, "ace": false},
				{"pos": Vector2(3245, 600), "face": -1, "post": true, "ace": false},
				{"pos": Vector2(3290, 600), "face": -1, "post": true, "ace": false},
				{"pos": Vector2(4060, 600), "face": -1, "post": true, "ace": false},
				{"pos": Vector2(4105, 600), "face": -1, "post": true, "ace": false},
				{"pos": Vector2(4150, 600), "face": -1, "post": true, "ace": true},
			],
		},
		"rush": [
			{"x": 1440.0, "men": [{"x": 1700.0, "tough": true}, 1745.0, 1790.0, 1230.0]},
			{"x": 2400.0, "men": [{"x": 2640.0, "tough": true}, {"x": 2685.0, "tough": true}, 2730.0, 2160.0]},
			{"x": 3360.0, "men": [{"kind": "shield", "x": 3640.0}, 3690.0, 3735.0, 3070.0]},
		],
	},
	{
		"route": "route_testing_grounds", "seg": 0, "stage": 5,
		"heal": [Vector2(2820, 570), Vector2(4560, 570)],
		"enemies": {
			"patrol": [
				{"pos": Vector2(900, 600), "face": -1, "ace": true, "arms": "mg"},
				{"pos": Vector2(1440, 448), "face": -1, "post": true, "ace": false},
				{"pos": Vector2(1520, 448), "face": -1, "post": true, "ace": false},
				{"pos": Vector2(3070, 418), "face": -1, "post": true, "ace": false},
				{"pos": Vector2(3160, 418), "face": -1, "post": true, "ace": false},
				{"pos": Vector2(3860, 600), "face": -1, "ace": true, "arms": "mg"},
			],
			"sniper": [{"pos": Vector2(1980, 428), "face": -1, "post": true, "arms": "rifle"}, {"pos": Vector2(4960, 448), "face": -1, "post": true, "arms": "rifle"}],
			"grenadier": [{"pos": Vector2(2560, 600), "face": -1, "arms": "tube"}],
			"shield": [{"pos": Vector2(3240, 600), "face": -1}, {"pos": Vector2(3300, 600), "face": -1}],
		},
		"rush": [
			{"x": 920.0, "men": [1300.0, 1350.0, 1400.0, 1450.0, 520.0]},
			{"x": 960.0, "men": [1360.0, 1410.0, 1460.0, 1510.0, 560.0]},
			{"x": 2020.0, "men": [{"kind": "shield", "x": 2330.0}, {"x": 2390.0, "tough": true}, {"x": 2440.0, "tough": true}, 1640.0]},
			{"x": 2960.0, "men": [{"kind": "shield", "x": 3360.0}, 3410.0, 3460.0, 2600.0]},
			{"x": 3880.0, "men": [4240.0, 4290.0, 4340.0, 4390.0, 4440.0, 3500.0]},
			{"x": 3920.0, "men": [{"x": 4290.0, "ace": true}, 4340.0, 4390.0, 4440.0, 3560.0]},
			{"x": 4700.0, "men": [{"x": 5060.0, "elite": true}, {"kind": "shield", "x": 5120.0}, 5170.0, 5220.0, 4360.0]},
		],
	},
]

# 본편의 방 자료에 이 판의 적을 입힌다(MapData.dress). 이 판의 방이 아니면 그대로 돌려준다.
# 방 그림은 배치의 지문으로 찾으므로(RoomMark), 그림을 찾는 쪽이 받는 자료(MapData.room)에서는 지문에 드는 것을 건드리지 않는다.
# 방을 세우는 쪽이 받는 자료(MapData.get_layout)에서만 컨베이어와 배전함과 프레스를 뺀다. 배울 것을 총 하나로 두려는 것이다.
static func dress(rid: String, seg: int, data: Dictionary) -> Dictionary:
	var mine: Dictionary = {}
	for r: Dictionary in ROOMS:
		if str(r["route"]) == rid and int(r["seg"]) == seg:
			mine = r
	if mine.is_empty():
		return data
	var out: Dictionary = data.duplicate()
	out["enemies"] = mine["enemies"]
	out["rush"] = mine["rush"]
	out["ambushes"] = []
	out["rewards"] = {"xp_orbs": [], "hp_pickups": mine.get("heal", [])}
	out["traps"] = []
	out["route_lines"] = []
	out["no_spike_fallback"] = true
	if out.has("segment_index"):
		for k: String in ["debris_zones", "arc_zones", "conveyors", "boxes", "held"]:
			out.erase(k)
		out["segment_index"] = 0
		out["segment_count"] = 1
	return out
