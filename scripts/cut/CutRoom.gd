class_name CutRoom
extends CutStage

# 방에 놓인 접속함과 장치. 방 자료의 "boxes" 를 읽어 세운다. 끊고 잇는 규칙은 CutStage 에 있고, 판의 흐름은 다른 방과 같다.
# 적과 보상은 방 자료대로 서고, 쓰러지면 사망 화면으로 가고, 출구에 닿으면 클리어로 이어진다.
#
# "boxes" 의 한 항목. 어느 장치에나 있는 것:
#   what   장치의 종류. makers 의 이름
#   at     장치의 자리. 포탑이면 총이 도는 축
#   box    접속함의 자리
#   feed   케이블이 시설 쪽에서 접속함까지 지나는 점들
#   rods   케이블을 매단 자리의 x. 케이블 받침이 방의 그림에 들어 있으면 적지 않는다
#   hint   접속함이 처음 화면에 들어왔을 때 VEIL 이 하는 말 [이름, 합쇼체, 해요체, 초]. 이름이 같은 말은 한 번만 한다
#   won    이어받았을 때 하는 말. 꼴은 hint 와 같다. 눈으로 보면 아는 것은 적지 않는다
#   crowd  이어받은 다음 줄을 타고 내려오는 적 [[종류, 발이 닿을 자리, 특징, 이어받고 나서 몇 초 뒤], …]. 그 자리의 위에 발판이 있으면 거기에 걸린다
# 포탑에만 있는 것:
#   look   할 일이 없을 때 총구가 보는 쪽(라디안). 반 바퀴는 왼쪽이다
#   roof   기둥이 박힌 천장의 높이. 발판의 밑면에 매달 때 적는다
#   stand  땅의 높이. 적으면 매다는 대신 그 땅에 기둥을 세우고 꼭대기에 앉힌다
#   hang   접속함이 포탑의 기둥에서 떨어져 있을 때, 그 접속함을 매단 짧은 기둥이 박힌 높이. 발판의 밑면이나 천장이다
#   miss   처음 한 번은 요원의 발에서 이만큼 위를 쏘아 머리 위로 빗나간다. 적지 않으면 84 이다
#   wake   요원이 이 x 를 지나야 움직인다. 위로 오르는 방에서는 wake_y 를 적는다. 발이 그 높이보다 올라와야 한다.
#          아래로 내려가는 방에서는 적지 않아도 된다. 포탑은 축보다 위에 있는 요원을 겨누지 않는다
#   pace   겨누고 쉬는 시간에 곱하는 수. 1 보다 크면 느리다
#   first  이어받으면 맨 먼저 쏠 적의 종류. 그 적이 이미 쓰러졌으면 won 의 말도 하지 않는다
#
# "held" 의 한 항목. 앞선 막의 끝에서 VEIL 에게 맡겼는지 끊었는지(GameState.held)에 따라 달라지는 장치이다. 접속함이 없다.
#   what   장치의 종류. GameState.held 의 열쇠와 같다
#   at     장치의 자리
#   wake   맡겼으면 요원이 이 x 를 지날 때 깨어나 함께 싸운다. 끊었으면 매달린 채 움직이지 않는다
#   look   깨어난 다음 할 일이 없을 때 총구가 보는 쪽
#
# 새 장치는 파일 하나에 만들고 makers 에 한 줄을 더한다. 그 스크립트에는 static func place(stage, 항목) 과 box(제 접속함)가 있어야 하고,
# 이어받은 순간에 stage.on_taken(self) 을 부른다. 보기는 CutGun 이다.

static var makers: Dictionary = {"gun": CutGun}

# 맡긴 장치와 끊은 장치를 다음 막에서 처음 만났을 때 하는 말. 지하철역에서 고른 것이 여기까지 왔다는 것을 한 판에 한 번만 알린다.
const HELD_SAY: Dictionary = {
	"gun": [["held_gun", "지하철역에서 맡기신 대로 저 포탑은 제가 움직입니다. 엄호하겠습니다.", "지하철역에서 맡기신 대로 저 포탑은 제가 움직여요. 엄호할게요.", 3.6],
		["held_gun_cut", "지하철역에서 접속함을 끊으셔서 저 포탑은 아무도 조종하지 못합니다.", "지하철역에서 접속함을 끊으셔서 저 포탑은 아무도 조종하지 못해요.", 3.6]],
}

var devices: Array[Node2D] = []
var _of: Dictionary = {}                 # 접속함 → 방 자료의 항목
var _until: float = 0.0                  # 지금 하는 말이 끝나는 때
var _asleep: Array = []                  # 맡겼지만 아직 요원이 다가오지 않은 장치 [장치, 깨어날 x, 할 말]

func furnish() -> void:
	for one: Dictionary in MapData.get_layout(GameState.current_route_id).get("boxes", []):
		var d: Node2D = (makers[str(one["what"])] as GDScript).call("place", self, one)
		var b: CutBox = d.get("box")
		devices.append(d)
		add_box(b)
		_of[b] = one
		_tell(one.get("hint", []), b, {"over": func() -> bool: return b.done})      # 다른 말에 밀린 사이에 이미 끊었으면 쏘라고 하지 않는다

	for one: Dictionary in MapData.get_layout(GameState.current_route_id).get("held", []):
		_stand_by(one)

# 맡긴 것은 요원이 다가오면 깨어나고, 끊은 것은 매달려만 있다. 아직 정하지 않은 판(디버그로 막 2부터 시작한 판)에서는 말없이 매달려만 있다.
func _stand_by(one: Dictionary) -> void:
	var kind: String = str(one["what"])
	var d: Node2D = (makers[kind] as GDScript).call("asleep", self, one["at"])
	d.set("idle", float(one.get("look", PI * 0.25)))
	match int(GameState.held.get(kind, 0)):
		1: _asleep.append([d, float(one["wake"]), HELD_SAY[kind][0]])
		2: _tell(HELD_SAY[kind][1], d, {"once": true})

func run(_delta: float) -> void:
	for k in range(_asleep.size() - 1, -1, -1):
		var one: Array = _asleep[k]
		if agent().global_position.x > float(one[1]):
			_asleep.remove_at(k)
			(one[0] as Node2D).call("wake")
			devices.append(one[0])
			_tell(one[2], one[0], {"once": true, "wait": 5.0})

# ─── 본편의 흐름 ───

func open_room() -> bool:
	live = self
	furnish()
	var m := CutMark.new()
	m.stage = self
	host.add_child(m)
	SfxPlayer.bring("day_cut")
	if MapData.room(GameState.current_route_id, GameState.current_segment + 1).has("hall"):
		SfxPlayer.bring("day_line")          # 다음 방이나 이 방에 열차가 있다. 웹에서는 앞 방에서부터 받아 두어야 늦지 않는다
	host.add_child(_ears())
	return false

# 이어지는 소리를 돌보는 귀.
func _ears() -> CutSound:
	return CutSound.of(self)

func fall() -> bool:
	falling = true                       # 장치와 열차가 멎는다. 쓰러지는 박자와 사망 화면은 본편의 것이다(StageDeath)
	return false

func tick(delta: float) -> void:
	if live != self:
		return
	_t += delta
	if _duck != 0.0 or _duck_to != 0.0:
		_duck_music(delta)
	_listen(delta)
	if host.goal_reached:
		run_out(delta)
	elif not quiet():
		idle_t += delta
		run(delta)

# 본편의 적은 경험치를 남긴다.
func put(kind: String, at: Vector2, traits: Dictionary = {}) -> Enemy:
	return host.waves._spawn_enemy(int(StageWaves.KIND_IDS[kind]), at, -1, -1, false, false, traits) as Enemy

func on_taken(what: Node2D) -> void:
	var one: Dictionary = _of.get(what.get("box"), {})
	if not (what is CutGun) or (what as CutGun).keeps_word():
		_tell(one.get("won", []), null, {"first": true, "wait": 2.0})      # 앞의 말에 밀려 늦어지면 하지 않는다. 그때는 이미 눈으로 보았다
	for c: Array in one.get("crowd", []):
		_drop(c)

# 이어받으면 장치가 대신 쓰러뜨릴 적인가. 그런 적을 두고 VEIL 이 피해 가라고 따로 말하지 않는다.
func covers(e: Enemy) -> bool:
	for d in devices:
		if d is CutGun and (d as CutGun)._sees(e):
			return true
	return false

# 화면 위에서 줄을 타고 내려온다. 맨땅에 갑자기 서지 않는다.
func _drop(c: Array) -> void:
	if not await rest(float(c[3])) or quiet():
		return
	var top: float = CutWire.TOP
	if host._camera_mode == "VERTICAL":
		top += (host.get_viewport().get_canvas_transform().affine_inverse() * Vector2.ZERO).y
	CutWire.of(host, put(str(c[0]), Vector2((c[1] as Vector2).x, top), c[2]), top)

# ─── 말 ───
# 다른 말과 한 줄에 서서 차례를 기다린다(StageSubtitles). words 는 [이름, 합쇼체, 해요체, 초] 이다.
# 장치의 규칙은 한 번 들으면 다음 판에서도 되풀이하지 않는다. how 에 "once" 를 적으면 한 판에 한 번, "again" 을 적으면 맡길 때마다 한다.

func _tell(words: Array, about: Variant, how: Dictionary = {}) -> void:
	if words.size() < 4:
		return
	var key: String = str(words[0])
	var secs: float = float(words[3])
	var rule: Dictionary = how.duplicate()
	rule["key"] = key
	if how.has("once"):
		rule["once"] = key
	elif not how.has("again"):
		rule["topic"] = key
	rule["then"] = func() -> void:
		_saying = key
		_until = _t + secs
		if how.has("then"):
			(how["then"] as Callable).call()
	host.subtitles.tell(VeilDialogue.banded(str(words[1]), str(words[2])), secs, about, rule)

func speaking() -> bool:
	return host.subtitles.wait_left(false) > 0.0

func saying(key: String) -> bool:
	return _saying == key and _t < _until

func points_at(b: CutBox) -> bool:
	var words: Array = (_of.get(b, {}) as Dictionary).get("hint", [])
	return not words.is_empty() and saying(str(words[0]))

# 뜯긴 함이 떨어질 바닥. 위아래로 난 방에서는 바로 밑의 발판이다.
func ground_under(at: Vector2) -> float:
	var q := PhysicsRayQueryParameters2D.create(at, at + Vector2(0.0, 1400.0), 1)
	var hit: Dictionary = host.get_world_2d().direct_space_state.intersect_ray(q)
	return host.GROUND_Y if hit.is_empty() else float((hit["position"] as Vector2).y)
