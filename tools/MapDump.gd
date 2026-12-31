extends Node

# 맵 자료 덤프(2026-12-22 신설). 모든 라우트의 모든 방 배치 자료를 라우트마다 텍스트 파일 하나로 적는다.
# 배치를 옮기기만 했거나 뜻하지 않은 맵을 건드리지 않았다는 것을 두 폴더를 비교해서 증명한다.
# 키 순서, 정수와 실수의 구분, 좌표 끝자리까지 드러난다. var_to_str 은 사전 키를 정렬해 버려서 순서를 증명하지
# 못하므로, 사전과 배열은 직접 순회하며 적고 낱값에만 쓴다.
#
# 실행(헤드리스):
#   MAP_DUMP_OUT=<절대 경로> godot --headless --path . tools/map_dump.tscn
#   python tools/map_shots.py tracediff <전 폴더> <후 폴더>      (같으면 다름 0, 종료 코드 0)
#
# 라우트 목록은 RouteData.ALL_ROUTES 와 MapData.gd 의 연결 줄("route_x": return ...)을 합친다(게임에 안 나오는 계측용
# 방 포함). 배치 자료를 바꾸는 조건은 방 번호(GameState.current_segment) 하나뿐이어야 한다. 스토리 모드와 스테이지를
# 바꿔 다시 읽었을 때 자료가 달라지면 [MAPDUMP] FAIL 을 찍고 종료 코드 1 로 끝난다.

const MAP_SOURCE: String = "res://scripts/MapData.gd"

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	var out: String = OS.get_environment("MAP_DUMP_OUT")
	if out == "":
		out = "user://map_dump"
	DirAccess.make_dir_recursive_absolute(out)
	var ids: PackedStringArray = _route_ids()
	var rooms: int = 0
	var fails: int = 0
	for rid in ids:
		_set_condition(false, 0)
		var base: String = _dump(rid)
		rooms += MapData.segment_count(rid)
		for story in [false, true]:
			for s in 15:
				_set_condition(story, s)
				if _dump(rid) != base:
					fails += 1
					print("[MAPDUMP] FAIL %s 자료가 조건을 탄다(\"이야기\" %s, 스테이지 %d)" % [rid, story, s])
		var fa: FileAccess = FileAccess.open("%s/%s.txt" % [out, rid], FileAccess.WRITE)
		if fa == null:
			fails += 1
			print("[MAPDUMP] FAIL 파일을 못 쓴다: %s/%s.txt" % [out, rid])
			continue
		fa.store_string(base)
		fa.close()
	print("[MAPDUMP] DONE routes=%d rooms=%d fails=%d -> %s" % [ids.size(), rooms, fails, out])
	get_tree().quit(1 if fails > 0 else 0)

func _set_condition(story: bool, stage_idx: int) -> void:
	GameState.level = Difficulty.STORY if story else Difficulty.FIELD
	GameState.current_stage = stage_idx

func _route_ids() -> PackedStringArray:
	var seen: Dictionary = {}
	for r in RouteData.every_place():
		var route: Dictionary = r
		seen[str(route.get("id", ""))] = true
	var rx := RegEx.new()
	rx.compile("(?m)^\\s*\"(route_[a-z0-9_]+)\":\\s*return ")
	for m in rx.search_all(FileAccess.get_file_as_string(MAP_SOURCE)):
		seen[m.get_string(1)] = true
	var ids: PackedStringArray = PackedStringArray()
	for k in seen:
		ids.append(str(k))
	ids.sort()
	return ids

# 원본 사전 전체와, 방마다 Stage 가 실제로 받는 사전. 방 번호는 범위를 벗어난 값(-1, 방 수)까지 읽어 잘림 처리도 적는다.
func _dump(rid: String) -> String:
	var n: int = MapData.segment_count(rid)
	var parts: PackedStringArray = PackedStringArray()
	parts.append("# %s 방 %d개" % [rid, n])
	parts.append("== 원본")
	parts.append(_text(MapData._layout_raw(rid), 0))
	for seg in range(-1, n + 1):
		GameState.current_segment = seg
		parts.append("== current_segment %d" % seg)
		parts.append(_text(MapData.get_layout(rid), 0))
	GameState.current_segment = 0
	return "\n".join(parts) + "\n"

# 담긴 순서 그대로 적는다. 안에 사전이나 배열이 또 들어 있을 때만 줄을 나눈다.
func _text(v: Variant, depth: int) -> String:
	var items: PackedStringArray = PackedStringArray()
	var nested: bool = false
	var ends: String = ""
	if v is Dictionary:
		var d: Dictionary = v
		ends = "{}"
		for k in d:
			nested = nested or d[k] is Dictionary or d[k] is Array
			items.append(var_to_str(k) + ": " + _text(d[k], depth + 1))
	elif v is Array:
		var a: Array = v
		ends = "[]"
		for e in a:
			nested = nested or e is Dictionary or e is Array
			items.append(_text(e, depth + 1))
	else:
		return var_to_str(v)
	if not nested:
		return ends[0] + ", ".join(items) + ends[1]
	var pad: String = "\t".repeat(depth + 1)
	return ends[0] + "\n" + pad + (",\n" + pad).join(items) + "\n" + "\t".repeat(depth) + ends[1]
