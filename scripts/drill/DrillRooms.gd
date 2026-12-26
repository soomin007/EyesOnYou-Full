class_name DrillRooms
extends RefCounted

# 보스가 요원을 잡는 법을 배운 훈련장의 방들. 본편의 방을 그림 그대로 쓰되 한쪽 끝만 떼어 싸움터로 삼고, 거기 있던 장치 하나로 보스를 부순다.
#
# route, seg   본편의 방
# play         방의 진행을 맡는 스크립트
# span         싸움터의 왼쪽 끝과 오른쪽 끝. 카메라와 요원이 이 밖으로 나가지 않는다
# start        요원이 서는 자리. 보스가 요원과 그 방의 장치 사이를 막아서지 않게 잡는다. 막아서면 장치 쪽으로 달아날 길이 없어 맞으면서 배운다
# plates       이 방의 장치가 떼어 내는 갑옷의 수
# stage        그 방이 본편에서 나오는 스테이지
# drop         이 방에서 스스로 돌던 장치 가운데 시험판이 따로 다루는 것. 방을 세울 때 뺀다
const ROOMS: Array = [
	{"route": "route_subway_old", "seg": 1, "stage": 1, "play": "res://scripts/drill/DrillSubway.gd",
		"span": Vector2(3246.0, 4600.0), "start": Vector2(3940.0, 380.0), "plates": 1, "drop": ["train_hazard"]},
	{"route": "route_warehouse", "seg": 2, "stage": 3, "play": "res://scripts/drill/DrillDock.gd",
		"span": Vector2(1700.0, 3190.0), "start": Vector2(2130.0, 560.0), "plates": 1, "drop": ["mid_gate"]},
	{"route": "route_substation", "seg": 2, "stage": 4, "play": "res://scripts/drill/DrillGrid.gd",
		"span": Vector2(1060.0, 2416.0), "start": Vector2(1660.0, 560.0), "plates": 2, "drop": ["mid_gate", "lights", "night"]},
	{"route": "route_lab", "seg": 0, "stage": 8, "play": "res://scripts/drill/DrillHangar.gd",
		"span": Vector2(20.0, 2180.0), "start": Vector2(240.0, 1160.0), "plates": 0, "drop": []},
]

# 본편의 방 자료에서 적과 보상과 함정을 걷어 낸다(MapData.dress). 시험판의 방이 아니면 그대로 돌려준다.
# 방 그림은 배치의 지문으로 찾으므로(RoomMark), 그림을 찾는 쪽이 받는 자료(MapData.room)에서는 지문에 들지 않는 적만 바꾼다.
# 거기에 적은 "boss" 는 세우려는 것이 아니라 웹에서 보스의 그림을 방과 함께 받게 하려는 것이다(BakedDevice.needs). 보스는 DrillStage.place 가 세운다.
static func dress(rid: String, seg: int, data: Dictionary) -> Dictionary:
	var mine: Dictionary = {}
	for r: Dictionary in ROOMS:
		if str(r["route"]) == rid and int(r["seg"]) == seg:
			mine = r
	if mine.is_empty():
		return data
	var out: Dictionary = data.duplicate()
	out["enemies"] = {}
	out["boss"] = {"type": "sentinel"}
	out["rewards"] = {"xp_orbs": [], "hp_pickups": []}
	out["traps"] = []
	out["route_lines"] = []
	out["elite_chance"] = 0.0
	out["no_spike_fallback"] = true
	# 격납고에는 방 번호를 적지 않는다. 방이 하나뿐인 경로라 본래 번호가 없고, 적으면 배치의 지문이 달라져 구운 그림 대신 예전 그림이 나온다.
	if out.has("segment_index"):
		out["player_start"] = mine["start"]
		out["segment_index"] = 0
		out["segment_count"] = 1
		for k: String in mine["drop"]:
			out.erase(k)
	return out
