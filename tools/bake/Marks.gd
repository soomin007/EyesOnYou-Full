extends Node

# 구운 방마다 지금 배치의 지문(scripts/gfx/RoomMark.gd)을 적어 낸다. python tools/bake/roomfile.py mark 가 돌린다.

func _ready() -> void:
	for id: String in RoomList.FILES:
		if not id.begins_with("rooms/"):
			continue
		var picture: String = id.trim_prefix("rooms/")
		var home: Array = RoomMark.room_of(picture)
		if not home.is_empty():                              # 훈련장은 맵 자료에 없다
			print("[MARK] %s %d" % [picture, RoomMark.of(MapData.room(str(home[0]), int(home[1])))])
	get_tree().quit()
