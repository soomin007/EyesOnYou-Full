class_name CutRooms
extends RefCounted

# 끊고 잇기 시험판의 자리들. 환승홀은 본편의 방(폐쇄 지하철의 셋째 토막)을 그림 그대로 쓰고 적과 장치만 새로 놓는다.
# 선로는 열차가 달리고 요원이 올라타야 해서 방을 새로 지었다(scripts/maps/MapsTrial.gd 의 _cut_line).
const ROOMS: Array = [
	{"route": "route_subway", "seg": 2, "play": "res://scripts/cut/CutHall.gd"},
	{"route": "route_cut", "seg": 0, "play": "res://scripts/cut/CutLine.gd"},      # 처음
	{"route": "route_cut", "seg": 0, "play": "res://scripts/cut/CutLine.gd"},      # 열차에 올라탄 자리
	{"route": "route_cut", "seg": 0, "play": "res://scripts/cut/CutLine.gd"},      # 하역장
]

# 본편의 방 자료에서 적과 함정을 바꾼다(MapData.dress). 방 그림은 배치의 지문으로 찾으므로 지문에 들지 않는 것만 바꾼다(RoomMark.UNSEEN).
static func dress(rid: String, seg: int, data: Dictionary) -> Dictionary:
	if rid == "route_cut":
		return data.merged({"devices": ["link", "barrier"]})
	if rid != "route_subway" or seg != 2:
		return data
	var out: Dictionary = data.duplicate()
	out["devices"] = ["link"]            # 이 방에서 쓰는 장치의 판(BakedDevice.needs)
	out["enemies"] = {}                  # 적은 CutHall.place 가 세운다
	out["rewards"] = {"xp_orbs": [], "hp_pickups": []}
	out["traps"] = []
	out["tripwires"] = []
	out["route_lines"] = []
	out["elite_chance"] = 0.0
	if out.has("segment_index"):
		out["segment_index"] = 0
		out["segment_count"] = 1
	return out
