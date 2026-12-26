extends Node

# 방마다 플레이어가 읽는 말을 코드에서 모아 한 줄의 JSON 으로 낸다. tools/dialogue_doc.py 가 불러 대사집의 표를 다시 쓴다.

const CARD: Array[String] = ["name", "description", "veil_comment", "veil_comment_warm", "entry_comment", "entry_comment_warm",
	"entry_comment_replay", "entry_comment_high", "entry_comment_high_warm"]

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
				lines.append([str(one.get("who", "veil")), str(one.get("text", "")), str(one.get("text_warm", ""))])
			var boxes: Array = []
			for one: Dictionary in m.get("boxes", []):
				boxes.append([str(one["what"]), _pair(one.get("hint", [])), _pair(one.get("won", []))])
			(row["rooms"] as Array).append({"lines": lines, "boxes": boxes})
		out[id] = row
	print("[DIALOGUE] " + JSON.stringify(out))
	get_tree().quit()

# [이름, 평소의 말, 따뜻한 말, 초] 에서 말 둘만 남긴다.
func _pair(d: Array) -> Array:
	return [str(d[1]), str(d[2])] if d.size() == 4 else []
