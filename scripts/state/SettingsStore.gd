class_name SettingsStore
extends RefCounted

# 환경 설정과 본 적의 목록, 완주 기록을 user://settings.cfg 에 읽고 쓴다. 값은 모두 GameState 에 있고 여기에는 파일의 모양만 있다.
# 바깥에서는 GameState.load_settings() 와 GameState.save_settings() 로 부른다.
# 새 설정을 넣는 순서: GameState 에 변수를 두고, load_settings 와 save_settings 에 같은 키로 한 줄씩 넣는다.
# rival 절은 RivalMemory 가 맡는다.

const SETTINGS_PATH: String = "user://settings.cfg"
# 지금 읽고 쓰는 자리. 까닭은 RunStore.path 와 같다.
static var path: String = SETTINGS_PATH
# 어느 패드의 단추든 받는다는 장치 번호. 적지 않으면 0 이라 첫째로 잡힌 패드만 듣는다. 다른 장치가 먼저 잡히면 하나뿐인 패드도 둘째가 된다.
const ANY_PAD: int = -1
const KEYBIND_ACTIONS: Array[String] = ["move_left", "move_right", "jump", "attack", "dash", "skill", "pause"]
# 구 cfg(2026-08-25 이전)의 window_size_index가 가리키던 3종 · 로드 시 새 배열로 이전.
const _LEGACY_WINDOW_SIZES: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
]

# --- 설정 영속화 ---
# v1: input.<action> = [physical_keycode, ...]  · 키보드 전용
# v2: input.<action> = [{type, code/button}, ...]  · 키보드+마우스
# v3 (현): v2 + joy_button/joy_motion 타입 · 게임패드 매핑 보존
# 구 버전 cfg 로드 시 input 섹션은 무시 (project.godot 기본값 유지), 다음 저장에서 v3로 전환

const SETTINGS_VERSION: int = 5
const KEYS_SINCE: int = 4          # 이보다 앞선 파일의 키 배정은 버린다. 4 에서 기본 배열을 새로 짰다(JKL, ZXC, 화살표)
const NO_W_SINCE: int = 5          # 여기서부터 점프의 기본 키에 W 가 없다. 앞선 파일에서도 한 번 뺀다

static func load_settings() -> void:
	var cf: ConfigFile = SaveFile.read(path)
	if cf == null:
		return
	var version: int = int(cf.get_value("meta", "version", 1))
	GameState.tutorial_done = bool(cf.get_value("flags", "tutorial_done", false))
	# audio.bgm로 마이그레이션. 구 audio.master 키는 fallback으로 한 번 더 읽음.
	GameState.bgm_volume = float(cf.get_value("audio", "bgm", cf.get_value("audio", "master", 1.0)))
	GameState.sfx_volume = float(cf.get_value("audio", "sfx", 1.0))
	GameState.seen_enemies = []
	for v in cf.get_value("flags", "seen_enemies", []):
		GameState.seen_enemies.append(str(v))
	GameState.explained = []
	for v in cf.get_value("flags", "explained", []):
		GameState.explained.append(str(v))
	GameState.hidden_visit_count = int(cf.get_value("flags", "hidden_visit_count", 0))
	GameState.visited_arcturus = bool(cf.get_value("flags", "visited_arcturus", false))
	GameState.endings_seen = []
	for ev in cf.get_value("flags", "endings_seen", []):
		# 6월 데모의 결말 A, B, C, D 는 지금의 아홉 가지에 들지 않는다. 함께 세면 "11/9" 가 된다.
		if EndingResolver.get_ending_title(str(ev)) != "":
			GameState.endings_seen.append(str(ev))
	GameState.playthrough_count = int(cf.get_value("flags", "playthrough_count", 0))
	GameState.best_score = int(cf.get_value("flags", "best_score", 0))
	# 이 줄이 없는 파일은 전설 요원이 생기기 전의 것이다. 난이도가 없던 때의 판은 지금의 현장 요원과 같으므로, 그때 본 엔딩으로도 열린다.
	GameState.legend_open = bool(cf.get_value("flags", "legend_open", EndingResolver.counted(GameState.endings_seen) > 0))
	GameState.legend_told = bool(cf.get_value("flags", "legend_told", false))
	GameState.level_last = clampi(int(cf.get_value("flags", "level_last", Difficulty.FIELD)), Difficulty.STORY, Difficulty.LEGEND if GameState.legend_open else Difficulty.VETERAN)
	GameState.gears = []
	for g: String in ["sky", "gold"]:
		if g in cf.get_value("flags", "gears", []) or g == "sky" and bool(cf.get_value("flags", "alt_skin_unlocked", false)):      # 뒤의 것은 2027년 1월 2일 전의 파일이다
			GameState.gears.append(g)
	GameState.gear = str(cf.get_value("flags", "gear", "sky" if bool(cf.get_value("flags", "alt_skin_on", false)) else ""))
	if not GameState.gears.has(GameState.gear):
		GameState.gear = ""
	GameState.gold_told = bool(cf.get_value("flags", "gold_told", false))
	GameState.found_server_log = bool(cf.get_value("flags", "found_server_log", false))
	GameState.observer_stinger_seen = bool(cf.get_value("flags", "observer_stinger_seen", false))
	RivalMemory.load_from(cf)
	GameState.language = str(cf.get_value("access", "language", ""))
	GameState.screen_brightness = clampf(float(cf.get_value("access", "brightness", 1.0)), 0.5, 1.5)
	GameState.sfx_captions = bool(cf.get_value("access", "sfx_captions", false))
	GameState.camera_shake_enabled = bool(cf.get_value("access", "camera_shake", true))
	GameState.screen_fx_enabled = bool(cf.get_value("access", "screen_fx", true))
	GameState.backdrop = clampf(float(cf.get_value("access", "backdrop", 1.0)), 0.5, 1.5)
	GameState.fullscreen = bool(cf.get_value("display", "fullscreen", false))
	GameState.auto_fullscreen = bool(cf.get_value("display", "auto_fullscreen", true))
	# 창 크기 · 신형 "가로x세로" 문자열 우선. 구형 인덱스 cfg는 legacy 3종 표를 거쳐
	# 새 배열 인덱스로 이전(배열 확장·재정렬에도 저장된 크기가 보존되게, 2026-08-25).
	var wsz_str: String = str(cf.get_value("display", "window_size", ""))
	if wsz_str != "":
		GameState.window_size_index = _window_size_index_from_string(wsz_str)
	else:
		var legacy_i: int = int(cf.get_value("display", "window_size_index", -1))
		if legacy_i >= 0 and legacy_i < _LEGACY_WINDOW_SIZES.size():
			GameState.window_size_index = maxi(GameState.WINDOW_SIZES.find(_LEGACY_WINDOW_SIZES[legacy_i]), 1)
	if version < KEYS_SINCE:
		# 구 스키마 · 키바인드 폐기, project.godot + Main.gd 기본값 유지
		return
	for action in KEYBIND_ACTIONS:
		if not InputMap.has_action(action):
			continue
		var stored: Array = cf.get_value("input", action, [])
		if stored.size() == 0:
			continue
		if version < NO_W_SINCE and action == "jump":
			stored = _without_w(stored)
		InputMap.action_erase_events(action)
		for entry in stored:
			if not (entry is Dictionary):
				continue
			var d: Dictionary = entry
			var t: String = str(d.get("type", ""))
			if t == "key":
				var ev := InputEventKey.new()
				ev.physical_keycode = int(d.get("code", 0))
				InputMap.action_add_event(action, ev)
			elif t == "mouse":
				var ev2 := InputEventMouseButton.new()
				ev2.button_index = int(d.get("button", 0))
				InputMap.action_add_event(action, ev2)
			elif t == "joy_button":
				var ev3 := InputEventJoypadButton.new()
				ev3.device = ANY_PAD
				ev3.button_index = int(d.get("button", 0))
				InputMap.action_add_event(action, ev3)
			elif t == "joy_motion":
				var ev4 := InputEventJoypadMotion.new()
				ev4.device = ANY_PAD
				ev4.axis = int(d.get("axis", 0))
				ev4.axis_value = float(d.get("value", 1.0))
				InputMap.action_add_event(action, ev4)

# 옛 기본값의 W 는 첫 칸에 있었다. 첫 칸의 W 만 빼므로, 다른 칸에 스스로 넣은 W 는 남는다. 점프할 키가 W 하나뿐이면 그대로 둔다.
static func _without_w(stored: Array) -> Array:
	var keys: Array = stored.filter(func(d: Variant) -> bool: return d is Dictionary and str((d as Dictionary).get("type", "")) == "key")
	if keys.size() < 2 or int((keys[0] as Dictionary).get("code", 0)) != KEY_W:
		return stored
	return stored.filter(func(d: Variant) -> bool: return not is_same(d, keys[0]))

static func _may_write() -> bool:
	return not GameState.persist_blocked or path != SETTINGS_PATH

static func forget() -> void:
	if _may_write():
		SaveFile.erase(path)

static func save_settings() -> void:
	if not _may_write():
		return
	var cf := ConfigFile.new()
	cf.set_value("meta", "version", SETTINGS_VERSION)
	cf.set_value("flags", "tutorial_done", GameState.tutorial_done)
	cf.set_value("flags", "seen_enemies", GameState.seen_enemies)
	cf.set_value("flags", "explained", GameState.explained)
	cf.set_value("flags", "hidden_visit_count", GameState.hidden_visit_count)
	cf.set_value("flags", "visited_arcturus", GameState.visited_arcturus)
	cf.set_value("flags", "endings_seen", GameState.endings_seen)
	cf.set_value("flags", "playthrough_count", GameState.playthrough_count)
	cf.set_value("flags", "best_score", GameState.best_score)
	cf.set_value("flags", "legend_open", GameState.legend_open)
	cf.set_value("flags", "legend_told", GameState.legend_told)
	cf.set_value("flags", "level_last", GameState.level_last)
	cf.set_value("flags", "gears", GameState.gears)
	cf.set_value("flags", "gear", GameState.gear)
	cf.set_value("flags", "gold_told", GameState.gold_told)
	cf.set_value("flags", "found_server_log", GameState.found_server_log)
	cf.set_value("flags", "observer_stinger_seen", GameState.observer_stinger_seen)
	RivalMemory.save_to(cf)
	cf.set_value("access", "language", GameState.language)
	cf.set_value("access", "brightness", GameState.screen_brightness)
	cf.set_value("access", "sfx_captions", GameState.sfx_captions)
	cf.set_value("access", "camera_shake", GameState.camera_shake_enabled)
	cf.set_value("access", "screen_fx", GameState.screen_fx_enabled)
	cf.set_value("access", "backdrop", GameState.backdrop)
	cf.set_value("display", "fullscreen", GameState.fullscreen)
	cf.set_value("display", "auto_fullscreen", GameState.auto_fullscreen)
	var wsz: Vector2i = GameState.WINDOW_SIZES[clampi(GameState.window_size_index, 0, GameState.WINDOW_SIZES.size() - 1)]
	cf.set_value("display", "window_size", "%dx%d" % [wsz.x, wsz.y])
	cf.set_value("audio", "bgm", GameState.bgm_volume)
	cf.set_value("audio", "sfx", GameState.sfx_volume)
	for action in KEYBIND_ACTIONS:
		if not InputMap.has_action(action):
			continue
		var entries: Array = []
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey:
				var k := ev as InputEventKey
				entries.append({"type": "key", "code": int(k.physical_keycode)})
			elif ev is InputEventMouseButton:
				var m := ev as InputEventMouseButton
				entries.append({"type": "mouse", "button": int(m.button_index)})
			elif ev is InputEventJoypadButton:
				var jb := ev as InputEventJoypadButton
				entries.append({"type": "joy_button", "button": int(jb.button_index)})
			elif ev is InputEventJoypadMotion:
				var jm := ev as InputEventJoypadMotion
				entries.append({"type": "joy_motion", "axis": int(jm.axis), "value": float(jm.axis_value)})
		cf.set_value("input", action, entries)
	SaveFile.write(cf, path)

# "1280x720" 형식 문자열 → WINDOW_SIZES 인덱스. 목록에 없는 값은 기본(1280×720)으로.
static func _window_size_index_from_string(s: String) -> int:
	var parts: PackedStringArray = s.split("x")
	if parts.size() == 2:
		var idx: int = GameState.WINDOW_SIZES.find(Vector2i(int(parts[0]), int(parts[1])))
		if idx >= 0:
			return idx
	return 1
