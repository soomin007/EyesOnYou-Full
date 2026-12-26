extends Node

# 새 배경을 만드는 데 걸리는 시간을 방마다 잰다(창 없이 돈다). 휴대폰은 데스크톱보다 대여섯 배 느리므로 이 값이 곧 방을 옮길 때 멈칫하는 시간이다.
# 실행: python tools/hidden_desktop.py --env SHOT_ONLY=route_back_alley -- --headless --path . tools/art_time.tscn
# 화면 뒤 그림은 --env SHOT_ONLY=ui 로 잰다. 제목, 막 다섯, 경로 지도 다섯, 결말 아홉, 처리 선택 넷.
# 같은 방을 세 번 만들어 가운데 값을 적는다. 처음 한 번은 글꼴과 질감을 읽는 시간이 섞인다.

func _ready() -> void:
	GameState.persist_blocked = true
	var only: PackedStringArray = PackedStringArray()
	if OS.get_environment("SHOT_ONLY") != "":
		only = OS.get_environment("SHOT_ONLY").split(",")
	if only.has("ui"):
		_ui()
		return
	var rows: Array = []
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
			var world: Vector2 = layout.get("world_size", Vector2(3000.0, 720.0))
			var times: Array[float] = []
			var verts: int = 0
			var ok: bool = false
			for k in 4:
				var host := Node2D.new()
				add_child(host)
				RoomArt.forget()
				var t0: int = Time.get_ticks_usec()
				ok = RoomArt.build(host, layout, world, float(layout.get("ground_y", 600.0)), str(layout.get("camera_mode", "HORIZONTAL")))
				times.append(float(Time.get_ticks_usec() - t0) / 1000.0)
				verts = 0
				for ch in host.find_children("*", "MeshInstance2D", true, false):
					var arr: Array = (ch as MeshInstance2D).mesh.surface_get_arrays(0)
					verts += (arr[Mesh.ARRAY_VERTEX] as PackedVector2Array).size()
				host.free()
				if not ok:
					break
			if ok:
				times.remove_at(0)
				times.sort()
				rows.append([times[times.size() / 2], rid, seg, verts])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	for row in rows:
		print("[ART] %6.1f ms  %7d verts  %s s%d" % [row[0], row[3], row[1], row[2]])
	print("[ART] DONE rooms=", rows.size())
	get_tree().quit()

func _ui() -> void:
	var jobs: Array = [["title", func() -> Control: return TitleArt.new()]]
	for k in 5:
		jobs.append(["act%d" % (k + 1), func() -> Control: return ActScene.new(k, true)])
		jobs.append(["routemap%d" % (k + 1), func() -> Control: return RouteMapArt.new(k, "")])
	for id in ["extract_hi", "extract_lo", "destroy_hi", "destroy_lo", "conceal_hi", "conceal_lo", "leave_hi", "leave_lo", "truth"]:
		jobs.append(["ending_" + str(id), func() -> Control: return EndingArt.new(str(id))])
	for id in ["extract", "destroy", "conceal", "leave"]:
		jobs.append(["disposal_" + str(id), func() -> Control:
			var d := DisposalArt.new()
			d.turn(str(id))
			return d])
	var rows: Array = []
	for j in jobs:
		var times: Array[float] = []
		var verts: int = 0
		for k in 4:
			var t0: int = Time.get_ticks_usec()
			var c: Control = (j[1] as Callable).call()
			c.size = Vector2(1280.0, 720.0)
			add_child(c)
			times.append(float(Time.get_ticks_usec() - t0) / 1000.0)
			verts = 0
			for m in c.find_children("*", "MeshInstance2D", true, false):
				verts += ((m as MeshInstance2D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector2Array).size()
			c.free()
		times.remove_at(0)
		times.sort()
		rows.append([times[times.size() / 2], str(j[0]), verts])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	for row in rows:
		print("[ART] %6.1f ms  %7d verts  %s" % [row[0], row[2], row[1]])
	print("[ART] DONE screens=", rows.size())
	get_tree().quit()
