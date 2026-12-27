extends Node

# 방마다 플레이어가 읽는 말을 코드에서 모아 한 줄의 JSON 으로 낸다. tools/dialogue_doc.py 가 불러 대사집의 표를 다시 쓴다.

const CARD: Array[String] = ["name", "veil_comment", "entry_comment", "entry_comment_replay", "entry_comment_high"]

func _ready() -> void:
	var out: Dictionary = {}
	for r: Dictionary in RouteData.every_place():
		var id: String = str(r["id"])
		var row: Dictionary = {"rooms": []}
		for k: String in CARD:
			if str(r.get(k, "")) != "":
				row[k] = str(r[k])
		for seg in MapData.segment_count(id):
			var m: Dictionary = MapData.room(id, seg)
			var lines: Array = []
			for one: Dictionary in m.get("route_lines", []):
				lines.append([str(one.get("who", "veil")), str(one.get("text", ""))])
			var boxes: Array = []
			for one: Dictionary in m.get("boxes", []):
				boxes.append([str(one["what"]), _word(one.get("hint", [])), _word(one.get("won", []))])
			(row["rooms"] as Array).append({"lines": lines, "boxes": boxes})
		out[id] = row
	print("[DIALOGUE] " + JSON.stringify(out))
	get_tree().quit()

# [이름, 말, 초] 에서 말만 남긴다.
func _word(d: Array) -> String:
	return str(d[1]) if d.size() == 3 else ""
