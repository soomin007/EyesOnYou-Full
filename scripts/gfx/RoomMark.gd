class_name RoomMark

# 방 배치의 지문. 구운 그림은 그 배치에 맞춰 지은 것이라 발판 하나만 옮겨도 그림과 판정이 어긋난다.
# 굽는 도구(tools/bake/Bake.gd)가 그때의 지문을 적어 두고(RoomList.LAID), 지금 배치의 지문이 그것과 다르면 그 방은 예전 그림으로 나온다.
# 기계마다 값이 달라지면 안 되므로 정수로만 셈한다.

# 그림과 상관없는 항목. 적과 대사와 보상, 그리고 장치가 움직이는 때와 세기이다. 여기에 없는 새 항목이 생기면 지문이 달라져 검사(tools/InvariantSweep.gd)가 알려 준다.
const UNSEEN: Array[String] = [
	"enemies", "waves", "waves_hunt", "ambushes", "crowd_max", "elite_chance", "boss", "is_boss_room", "nest_snipers", "no_spike_fallback",
	"boxes", "held", "hall", "sounds", "belts", "deceits", "deceits_alt", "deceit_spikes", "deceit_spikes_alt", "feigns", "feigns_alt", "fake_watchers", "interference", "chase_hazard", "defense_core", "destructible_covers",
	"rewards", "arena_clear_xp", "challenge", "challenge_time", "challenge_xp_clear", "route_lines", "arrival_beat", "player_start", "wind", "traps", "tripwires", "lights",
	"acts", "devices", "guards", "jammer", "crew", "tough", "hunt", "call", "own_hint", "hint", "phase", "interval", "speed", "period", "rest", "telegraph", "cycle", "closed", "open", "rise", "fall", "hold_high", "hold_low", "dmg", "hp", "triggers",
]

# 어두운 방의 "night" 는 등까지 함께 구운 방에서만 센다. 이미 구운 방에 나중에 어둠을 입혔으면 등마다 "bare" 를 적는다.
# 참이면 그림에 없는 등이라 게임이 그리고(NightLamp), 거짓이면 그림 속의 등 자리에 맞춘 것이다. 어느 쪽이든 그림은 그대로다.

# 그림의 이름은 "<라우트>_<토막>" 이고, 방은 제 이름의 그림을 쓴다. 그렇지 않은 방만 여기에 적는다.
# 다시 굽지 않고 차례를 바꾸거나 다른 곳으로 옮긴 방(방 → 그림). 지하철은 2026-12-26 에 환승홀과 선로 두 토막으로 바뀌었고, 예전의 승강장과 선로는 route_subway_old 에 두었다. 핵심 회수는 같은 날 중앙 배선실이 되었다.
const MOVED: Dictionary = {"subway_0": "subway_2", "subway_1": "cut_0", "subway_old_0": "subway_0", "subway_old_1": "subway_1", "core_recovery_0": "wiring_0",
	"escape_extract_3": "escape_extract_0", "escape_destroy_2": "escape_destroy_0", "escape_destroy_3": "escape_destroy_2"}
# 배치는 같고 규칙만 다른 방이 빌려 쓰는 그림. 어두운 방 시험판이 본편의 첫 방을 그대로 쓴다(scripts/maps/MapsTrial.gd).
const LENT: Dictionary = {"dark_alley_0": "back_alley_0"}

static var _same: Dictionary = {}      # 그림의 이름 → 구울 때와 배치가 같은가

# 이 방에 까는 그림의 이름.
static func look(rid: String, seg: int) -> String:
	var lent: String = str(MapData.room(rid, seg).get("look", ""))      # 지나온 방을 되짚는 탈출로는 그 방의 그림을 빌린다(scripts/maps/MapsHome.gd)
	return lent if lent != "" else name_of(rid, seg)

# 빌리지 않은 제 그림의 이름.
static func name_of(rid: String, seg: int) -> String:
	var own: String = "%s_%d" % [rid.trim_prefix("route_"), seg]
	return str(MOVED.get(own, LENT.get(own, own)))

# 이 그림의 배치를 정하는 방 [라우트, 토막]. 빌려 쓰는 방은 치지 않는다. 맵 자료에 그런 방이 없으면(훈련장) 빈 배열이다.
static func room_of(picture: String) -> Array:
	var own: Variant = MOVED.find_key(picture)
	var at: PackedStringArray = (picture if own == null else str(own)).rsplit("_", true, 1)
	var rid: String = "route_" + at[0]
	return [] if MapData.room(rid, int(at[1])).is_empty() else [rid, int(at[1])]

static func fresh(rid: String, seg: int) -> bool:
	var id: String = look(rid, seg)
	if not _same.has(id):
		var home: Array = room_of(id)
		_same[id] = home.is_empty() or not RoomList.LAID.has(id) or int(RoomList.LAID[id]) == of(MapData.room(str(home[0]), int(home[1])))
	return bool(_same[id])

static func of(room: Dictionary) -> int:
	return _fold(room, 17)

static func _fold(v: Variant, h: int) -> int:
	match typeof(v):
		TYPE_BOOL, TYPE_INT, TYPE_FLOAT:
			return _mix(h, roundi(float(v) * 8.0))
		TYPE_VECTOR2:
			return _mix(_mix(h, roundi((v as Vector2).x * 8.0)), roundi((v as Vector2).y * 8.0))
		TYPE_STRING:
			var s: String = v
			if s.is_valid_ascii_identifier():      # "lever" 같은 이름만 센다. 화면에 뜨는 글이 바뀌어도 그림은 그대로다
				for i in s.length():
					h = _mix(h, s.unicode_at(i))
			return h
		TYPE_ARRAY:
			h = _mix(h, (v as Array).size())
			for e in v:
				h = _fold(e, h)
			return h
		TYPE_DICTIONARY:
			var keys: Array = (v as Dictionary).keys()
			keys.sort()
			for k in keys:
				if not UNSEEN.has(str(k)) and not (str(k) == "night" and _put_on((v as Dictionary)[k])):
					h = _fold((v as Dictionary)[k], _fold(str(k), h))
			return h
	return h

# 이미 구운 방에 나중에 입힌 어둠인가.
static func _put_on(night: Dictionary) -> bool:
	return (night.get("lamps", []) as Array).all(func(l: Dictionary) -> bool: return l.has("bare"))

static func _mix(h: int, n: int) -> int:
	return (h * 1000003 + n + 1) & 0x7fffffff
