extends Node

# 장면마다 처음 불러오는 데 걸리는 시간을 잰다. 앞 장면이 이미 불러온 것은 빠진다.
# 실행: python tools/hidden_desktop.py --timeout 60 -- --headless --path . --audio-driver Dummy tools/load_time.tscn

const SCENES: Array = ["title", "tutorial", "briefing", "route_map", "stage", "death", "ending", "settings", "credits", "core_tunnel"]

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	var first: String = OS.get_environment("LOAD_FIRST")
	var order: Array = SCENES.duplicate()
	if first != "":
		order.erase(first)
		order.push_front(first)
	for s in order:
		var t0: int = Time.get_ticks_usec()
		var res: Resource = load("res://scenes/%s.tscn" % str(s))
		print("[LOAD] %-12s %7.1f ms %s" % [s, (Time.get_ticks_usec() - t0) / 1000.0, "" if res != null else "없음"])
	get_tree().quit()
