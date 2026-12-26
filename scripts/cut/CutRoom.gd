class_name CutRoom
extends CutStage

# 본편의 방에 놓인 접속함과 장치. 방 자료의 "boxes" 를 읽어 세운다. 끊고 잇는 규칙은 CutStage 의 것 그대로이고, 판의 흐름은 본편을 따른다.
# 적과 보상은 방 자료대로 서고, 쓰러지면 본편의 사망 화면으로 가고, 출구에 닿으면 본편의 클리어로 이어진다.
#
# "boxes" 의 한 항목:
#   what   장치의 종류. 지금은 "gun"(포탑) 하나다
#   at     장치의 자리. 포탑이면 총이 도는 축
#   box    접속함의 자리
#   feed   케이블이 시설 쪽에서 접속함까지 지나는 점들
#   look   할 일이 없을 때 총구가 보는 쪽(라디안). 반 바퀴는 왼쪽이다
#   rods   케이블을 매단 자리의 x. 케이블 받침이 방의 그림에 들어 있으면 적지 않는다
#   hint   접속함이 처음 화면에 들어왔을 때 VEIL 이 하는 말 [이름, 합쇼체, 해요체, 초]
#   won    이어받았을 때 하는 말. 꼴은 hint 와 같다
#   crowd  이어받은 다음 뛰어오는 적 [[종류, 자리, 특징], …]

var guns: Array[CutGun] = []
var _what: Dictionary = {}               # 장치 → 방 자료의 항목
var _until: float = 0.0                  # 지금 하는 말이 끝나는 때

func furnish() -> void:
	for one: Dictionary in MapData.get_layout(GameState.current_route_id).get("boxes", []):
		match str(one["what"]):
			"gun":
				var g: CutGun = CutGun.of(self, one["at"], one["box"], one["feed"], float(one.get("look", PI)), one.get("rods", []))
				guns.append(g)
				add_box(g.box)
				_what[g] = one
				_tell(one.get("hint", []), g.box)

# ─── 본편의 흐름 ───

func open_room() -> bool:
	live = self
	furnish()
	var m := CutMark.new()
	m.stage = self
	host.add_child(m)
	SfxPlayer.bring("day_cut")
	host.add_child(CutSound.of(self))
	return false

func place() -> bool:
	return false

func fall() -> bool:
	return false

func finish() -> bool:
	return false

func quiet() -> bool:
	return host.goal_reached or host._death_beat_active

func tick(delta: float) -> void:
	if live != self:
		return
	_t += delta
	if not quiet():
		idle_t += delta
		run(delta)

func freeze(secs: float, slow: float = 1.0, long: float = 0.0) -> void:
	if not host._death_beat_active:
		super(secs, slow, long)

# 본편의 적은 경험치를 남긴다.
func put(kind: String, at: Vector2, traits: Dictionary = {}) -> Enemy:
	return host.waves._spawn_enemy(int(StageWaves.KIND_IDS[kind]), at, -1, -1, false, false, traits) as Enemy

func on_taken(what: Node2D) -> void:
	var one: Dictionary = _what.get(what, {})
	_tell(one.get("won", []), null)
	for c: Array in one.get("crowd", []):
		put(str(c[0]), c[1], c[2])

# ─── 말 ───
# 본편에서는 다른 말과 한 줄에 서서 차례를 기다린다(StageSubtitles). 장치의 규칙은 한 번 들으면 다음 판에서도 되풀이하지 않는다.

func _tell(words: Array, about: Variant) -> void:
	if words.size() < 4:
		return
	var key: String = str(words[0])
	var secs: float = float(words[3])
	host.subtitles.tell(VeilDialogue.banded(str(words[1]), str(words[2])), secs, about, {"key": key, "topic": key, "then": func() -> void:
		_saying = key
		_until = _t + secs})

func speaking() -> bool:
	return host.subtitles.wait_left(false) > 0.0

func saying(key: String) -> bool:
	return _saying == key and _t < _until

func points_at(b: CutBox) -> bool:
	for g: CutGun in guns:
		if g.box == b and not (_what[g] as Dictionary).get("hint", []).is_empty():
			return saying(str(_what[g]["hint"][0]))
	return false
