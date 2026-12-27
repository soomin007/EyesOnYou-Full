extends Node

# 장면마다 처음 불러오는 데 걸리는 시간을 잰다. 앞 장면이 이미 불러온 것은 빠진다.
#   python tools/hidden_desktop.py --timeout 60 -- --headless --path . --audio-driver Dummy tools/load_time.tscn
# LOAD_MODE=fonts 를 주면 말하는 글꼴이 처음 준비되는 시간과 첫 대사를 재는 시간을 적는다.
# LOAD_MODE=chunks 를 주면 스크립트를 하나씩 불러 가장 오래 멈추는 조각을 적고, 그 뒤 stage 장면에 남은 시간을 잰다.

const SCENES: Array = ["title", "tutorial", "briefing", "route_map", "stage", "death", "ending", "settings", "credits", "core_tunnel"]

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	if OS.get_environment("LOAD_MODE") in ["chunks", "fonts"]:
		if OS.get_environment("LOAD_MODE") == "fonts":
			_fonts()
		else:
			_chunks()
		get_tree().quit()
		return
	var first: String = OS.get_environment("LOAD_FIRST")
	var order: Array = SCENES.duplicate()
	if first != "":
		order.erase(first)
		order.push_front(first)
	for s in order:
		print("[LOAD] %-12s %7.1f ms" % [s, _ms("res://scenes/%s.tscn" % str(s))])
	get_tree().quit()

func _fonts() -> void:
	var t0: int = Time.get_ticks_usec()
	Loc.voice(true)
	print("[LOAD] 말하는 글꼴 %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	for w in [UiKit.SAY, UiKit.OLD]:
		t0 = Time.get_ticks_usec()
		UiKit.text_width("심장부입니다. 드라이브 옆에 신호가 하나 더 있습니다. 먼저 와 있었네요.", UiKit.SAID, w)
		print("[LOAD] 첫 대사 재기 %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))

func _ms(path: String) -> float:
	var t0: int = Time.get_ticks_usec()
	var res: Resource = load(path)
	set_meta("k%d" % get_meta_list().size(), res)      # 놓으면 다음 것이 다시 읽는다
	return (Time.get_ticks_usec() - t0) / 1000.0

func _chunks() -> void:
	print("[LOAD] title 먼저 %.1f ms" % _ms("res://scenes/title.tscn"))
	var paths: Array = StageLoader.ORDER.map(func(p: String) -> String: return "res://" + p)
	var rows: Array = []
	var total: float = 0.0
	for p in paths:
		if ResourceLoader.has_cached(str(p)):
			continue
		var ms: float = _ms(str(p))
		total += ms
		rows.append([ms, str(p)])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	for i in mini(14, rows.size()):
		print("[LOAD] %7.1f ms %s" % [float(rows[i][0]), str(rows[i][1])])
	print("[LOAD] 조각 %d개, 합 %.0f ms, 남은 stage %.1f ms" % [rows.size(), total, _ms("res://scenes/stage.tscn")])
