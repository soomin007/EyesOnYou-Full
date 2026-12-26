extends Node

# 방의 발판, 장치, 적 자리를 짧게 뽑아 준다(창 없이 돈다). 배경을 그릴 때 MapData를 읽는 대신 쓴다.
# 실행: python tools/hidden_desktop.py --env SHOT_ONLY=route_subway:1 -- --headless --path . --audio-driver Dummy tools/layout_dump.tscn
# 발판은 (가운데 x, y, 너비)이고 판정 윗면은 y - 12 다.

func _ready() -> void:
	GameState.persist_blocked = true
	var only: PackedStringArray = PackedStringArray()
	if OS.get_environment("SHOT_ONLY") != "":
		only = OS.get_environment("SHOT_ONLY").split(",")
	for r in RouteData.every_place():
		var rid: String = str((r as Dictionary).get("id", ""))
		for seg in MapData.segment_count(rid):
			if only.size() > 0 and not only.has(rid) and not only.has("%s:%d" % [rid, seg]):
				continue
			GameState.current_route_id = rid
			GameState.current_segment = seg
			var layout: Dictionary = MapData.get_layout(rid)
			if layout.is_empty():
				continue
			print("[방] %s:%d  %s" % [rid, seg, str((r as Dictionary).get("name", ""))])
			var keys: Array = layout.keys()
			keys.sort()
			for k in keys:
				var v: Variant = layout[k]
				if str(k) == "platforms":
					var parts: PackedStringArray = PackedStringArray()
					for e in v:
						var d: Dictionary = e
						var at: Vector2 = d.get("pos", Vector2.ZERO)
						var extra: String = ""
						for dk in d:
							if dk != "pos" and dk != "w":
								extra += " %s=%s" % [dk, _short(d[dk])]
						parts.append("(%d,%d,%d%s)" % [int(at.x), int(at.y), int(d.get("w", 160.0)), extra])
					print("  platforms: " + " ".join(parts))
				elif not (v is Array and (v as Array).is_empty()) and not (v is Dictionary and (v as Dictionary).is_empty()):
					print("  %s: %s" % [k, _short(v)])
	get_tree().quit()

func _short(v: Variant) -> String:
	if v is Vector2:
		return "(%d,%d)" % [int((v as Vector2).x), int((v as Vector2).y)]
	if v is float:
		return "%s" % snappedf(v, 0.01)
	if v is Array:
		var a: PackedStringArray = PackedStringArray()
		for e in v:
			a.append(_short(e))
		return "[" + " ".join(a) + "]"
	if v is Dictionary:
		var b: PackedStringArray = PackedStringArray()
		for k in v:
			b.append("%s=%s" % [k, _short(v[k])])
		return "{" + " ".join(b) + "}"
	return str(v)
