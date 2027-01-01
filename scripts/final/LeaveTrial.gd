class_name LeaveTrial
extends RefCounted

# 잔류 엔딩의 마지막 골목부터 해 보는 곳. 주소 끝에 ?try=leave 를 붙여 열었을 때만 Main 이 경로로 읽어 부른다(Main.TRIALS).
# 장치를 모두 VEIL 에게 맡기고 드라이브를 두고 나온 판의 마지막 방과 똑같이 열고, 골목을 나가면 엔딩으로 이어진다.
# 저장과 완주 횟수는 건드리지 않는다(debug_preview_run).

static func begin(tree: SceneTree) -> void:
	GameState.start_main_game()
	GameState.debug_preview_run = true
	GameState.hold(GameState.DEVICES, 1)
	GameState.disposal_choice = GameState.DISPOSAL_LEAVE
	GameState.current_stage = 14
	GameState.record_route_choice(RouteData.get_route_by_id("route_escape_leave"), "")
	GameState.current_segment = MapData.segment_count("route_escape_leave") - 1
	SceneRouter.go(tree, SceneRouter.STAGE)
