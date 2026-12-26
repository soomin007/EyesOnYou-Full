extends Node

# 부팅 스윕(2026-08-25 신설) · 전 라우트 × 전 방을 실제 Stage로 인스턴스화해 맵 구성
# 붕괴(스폰 크래시·플레이어 미생성·빌더 에러)를 잡는다. 자주 안 가는 맵의 회귀 감시자.
# 방에 막 들어선 요원이 압력판, 레버, 가시, 단말기, 골의 판정 안에 이미 서 있지 않은지도 본다. 밟기도 전에 켜지는
# 장치를 잡는다(어둠 구역의 시작 발판이 출발점과 겹쳐 제한 시간이 먼저 흐른 일, 2026-12-23).
# 레버마다 바로 밑에 디딜 곳이 있는지도 본다. 코드에 좌표를 적어 둔 비밀 레버는 맵을 줄이거나 옮길 때 따라오지 않는다
# (옥상의 비밀 레버가 맵을 줄인 뒤 땅속 680px 아래에 남아 여섯 달 동안 아무도 못 당긴 일, 2026-12-23).
# 실행: godot --headless --path . tools/boot_sweep.tscn
# 실패 시 [BOOT] FAIL 줄 + 종료 코드 1. 스크립트 에러 자체는 콘솔의 SCRIPT ERROR로 드러난다.
# 맵을 띄우기 전에 scripts/ 의 모든 파일을 한 번씩 읽는다. --import 는 다른 화면에서만 쓰는 파일의 오류를 놓친다.
# BOOT_SCRIPTS=1 이면 파일만 읽고 끝낸다(2초).
# 새 그림이 켜져 있으면(EOY_TEX=0 이 아니면) 그 방에서 불러 쓴 구운 그림이 모두 미리 받을 목록(RoomPages.needs)에 있는지도 본다. 웹에서는 빠진 것이 예전 그림으로 나온다.

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그
	await get_tree().process_frame
	var fails: int = _read_scripts("res://scripts")
	if OS.get_environment("BOOT_SCRIPTS") == "1":
		print("[BOOT] scripts fails=", fails)
		get_tree().quit(1 if fails > 0 else 0)
		return
	var booted: int = 0
	for r in RouteData.every_place():
		var route: Dictionary = r
		var rid: String = str(route.get("id", ""))
		# 라우트가 유효한 첫 스테이지 인덱스를 찾는다(없으면 1 폴백).
		var stage_idx: int = 1
		for s in 15:
			if RouteData._stage_in_range(route, s):
				stage_idx = s
				break
		var seg_total: int = MapData.segment_count(rid)
		for seg in seg_total:
			GameState.start_main_game()
			GameState.player_level = 99   # 레벨업 오버레이 pause 차단(하니스 표준 가드)
			GameState.seen_enemies = BestiaryData.all_ids()
			GameState.current_stage = stage_idx
			GameState.record_route_choice(route, "")
			GameState.current_segment = seg
			var stage: Node = (load("res://scenes/stage.tscn") as PackedScene).instantiate()
			add_child(stage)
			for i in 25:
				await get_tree().process_frame
			var p: Node = get_tree().get_first_node_in_group("player")
			if p == null or not is_instance_valid(stage) or not stage.is_inside_tree():
				fails += 1
				print("[BOOT] FAIL ", rid, " seg", seg, " (player=", p != null, ")")
			elif not bool(stage.get("_room_art")):
				fails += 1
				print("[BOOT] FAIL ", rid, " seg", seg, " 방 그림이 없다(scripts/gfx/RoomArt.gd 에 맡은 곳이 없음)")
			else:
				booted += 1
				for area in _touching(stage, p as Node2D):
					fails += 1
					print("[BOOT] FAIL ", rid, " seg", seg, " 출발점이 ", area, " 판정 안이다")
				for lever in _unreachable_levers(stage):
					fails += 1
					print("[BOOT] FAIL ", rid, " seg", seg, " 레버", lever, " 밑에 디딜 곳이 없다")
				for off in _off_floor(stage as Node2D):
					fails += 1
					print("[BOOT] FAIL ", rid, " seg", seg, " ", off, " 이 딛는 면에 붙어 있지 않다")
				for id in RoomPages.unlisted(rid, seg):
					fails += 1
					print("[BOOT] FAIL ", rid, " seg", seg, " 구운 그림 ", id, " 이 RoomPages.needs 에 없다")
			# 잔여 상태 청소 · 다음 맵 부팅이 이전 맵의 pause/time_scale에 안 끌려가게.
			get_tree().paused = false
			Engine.time_scale = 1.0
			GameState.restrict_combat_input = false
			stage.queue_free()
			await get_tree().process_frame
			await get_tree().process_frame
	print("[BOOT] done maps=", booted, " fails=", fails)
	get_tree().quit(1 if fails > 0 else 0)

# 요원을 알아채는 영역 가운데 지금 요원과 겹친 것의 이름.
func _touching(stage: Node, p: Node2D) -> Array:
	var out: Array = []
	for n in stage.find_children("*", "Area2D", true, false):
		var a: Area2D = n as Area2D
		if a.collision_mask & 2 != 0 and a.monitoring and a.overlaps_body(p):
			var owner_script: Script = a.get_script()
			out.append("%s(x%d)" % [owner_script.resource_path.get_file() if owner_script != null else str(a.get_parent().name) + "/" + str(a.name), int(a.global_position.x)])
	return out

# 바로 밑 40px 안에 바닥이나 발판이 없는 레버의 자리.
func _unreachable_levers(stage: Node) -> Array:
	var out: Array = []
	for n in get_tree().get_nodes_in_group("lever"):
		var at: Vector2 = (n as Node2D).global_position
		var ray := PhysicsRayQueryParameters2D.create(at, at + Vector2(0.0, 40.0), 1)
		if stage.is_ancestor_of(n) and (stage as Node2D).get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
			out.append("(%d,%d)" % [int(at.x), int(at.y)])
	return out

# 바닥에 붙는 장치와 거기서 나는 효과가 정말 딛는 면 위에 있는지 잰다(증기, 방전, 물줄기, 떨어지는 물과 잔해, 벨트).
# 그림은 발판에 붙어 보여야 하는데 자리는 코드가 따로 적어 두어서, 발판을 옮기면 허공에 남는다(2026-12-25 사용자 지적).
func _off_floor(stage: Node2D) -> Array:
	var spots: Array = []                     # [이름, 자리]
	for n in stage.find_children("*", "Node2D", true, false):
		if n is SteamVent:
			spots.append(["증기 분출구", (n as Node2D).global_position])
		elif n is ElectricArc:
			var arc := n as ElectricArc
			for k in [-0.96, -0.5, 0.0, 0.5, 0.96]:
				spots.append(["방전 구간", arc.global_position + Vector2(arc.half * float(k), 0.0)])
		elif n is DischargeJet:
			var jet := n as DischargeJet
			for k in [0.0, 0.5, 0.96]:
				spots.append(["물줄기", jet.global_position + Vector2(float(jet.jet_dir) * jet.length * float(k), 0.0)])
		elif n is CondensateDrip:
			var drip := n as CondensateDrip
			spots.append(["떨어지는 물", Vector2(drip.global_position.x, drip.ground_y)])
		elif n is FallingDebris:
			var fall := n as FallingDebris
			for k in 9:
				var x: float = lerpf(fall.x_min, fall.x_max, float(k) / 8.0)
				var y: float = fall.ground_y
				for m in fall.mark_platforms:
					var plat: Dictionary = m
					if x >= float(plat["x_min"]) and x <= float(plat["x_max"]):
						y = minf(y, float(plat["y"]) - FallingDebris.DECK_HALF)
				spots.append(["떨어지는 잔해", Vector2(x, y)])
		elif n is ConveyorBelt:
			var belt := n as ConveyorBelt
			for k in [0.04, 0.5, 0.96]:
				spots.append(["벨트", Vector2(lerpf(belt.x1, belt.x2, float(k)), belt.ground_y)])
	var out: Array = []
	for s in spots:
		var one: Array = s
		var at: Vector2 = one[1]
		var ray := PhysicsRayQueryParameters2D.create(at + Vector2(0.0, -10.0), at + Vector2(0.0, 10.0), 1)
		var hit: Dictionary = stage.get_world_2d().direct_space_state.intersect_ray(ray)
		if hit.is_empty() or absf((hit["position"] as Vector2).y - at.y) > 1.5:
			out.append("%s(%d,%d)%s" % [one[0], int(at.x), int(at.y), "" if hit.is_empty() else " 면은 %d" % int((hit["position"] as Vector2).y)])
	return out

func _read_scripts(dir: String) -> int:
	var bad: int = 0
	for d in DirAccess.get_directories_at(dir):
		bad += _read_scripts(dir + "/" + d)
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".gd"):
			continue
		var s: GDScript = load(dir + "/" + f) as GDScript
		if s == null or not s.can_instantiate():
			bad += 1
			print("[BOOT] FAIL script ", dir, "/", f)
	return bad
