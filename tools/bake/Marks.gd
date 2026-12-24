extends Node

# 구운 방마다 지금 배치의 지문(scripts/gfx/RoomMark.gd)을 적어 낸다. python tools/bake/roomfile.py mark 가 돌린다.

func _ready() -> void:
	for id: String in RoomList.FILES:
		if not id.begins_with("rooms/"):
			continue
		var at: PackedStringArray = id.trim_prefix("rooms/").rsplit("_", true, 1)
		var rid: String = "route_" + at[0]
		if int(at[1]) < MapData.segment_count(rid):          # 훈련장은 맵 자료에 없다
			print("[MARK] %s_%s %d" % [at[0], at[1], RoomMark.of(MapData.room(rid, int(at[1])))])
	get_tree().quit()
