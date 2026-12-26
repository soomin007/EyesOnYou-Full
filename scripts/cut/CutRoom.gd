class_name CutRoom
extends CutStage

# 방에 놓인 접속함과 장치. 방 자료의 "boxes" 를 읽어 세운다. 끊고 잇는 규칙은 CutStage 에 있고, 판의 흐름은 다른 방과 같다.
# 적과 보상은 방 자료대로 서고, 쓰러지면 사망 화면으로 가고, 출구에 닿으면 클리어로 이어진다.
#
# "boxes" 의 한 항목. 어느 장치에나 있는 것:
#   what   장치의 종류. makers 의 이름
#   at     장치의 자리. 포탑이면 총이 도는 축, 탐조등이면 "searchlights" 에 적힌 등의 자리, 방의 조명이면 케이블이 닿는 천장의 등
#   box    접속함의 자리
#   feed   케이블이 시설 쪽에서 접속함까지 지나는 점들. 탐조등과 조명은 등에서 시작하고, 빛은 접속함에서 등으로 흐른다
#   grips  케이블을 기둥에 고리로 붙든 자리. feed 의 몇 번째 점인가(0 부터). 꺾이지 않는 곳에 둔다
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
# 방의 조명(lamps)은 어두운 방에만 놓고, 한 방에 하나다. 따로 적을 것은 없다.
#
# 바닥의 증기(steam)에는 at 과 feed 를 적지 않는다. 접속함은 땅에 세운 기둥에 달리고, 케이블은 바닥판의 앞면을 따라 분출구마다 이어진다.
#   vents  거느린 분출구의 x 들. "steam_vents" 에 있는 자리여야 한다. 왼쪽부터 번갈아 두 패로 나뉘어 뿜는다
# 천장의 뜨거운 물(drip)도 같다. 케이블은 천장의 관들 위를 지난다.
#   drips  거느린 관의 x 들. "drips" 에 있는 자리여야 한다
# 레일에 매달린 화물 추(weight)도 같다. 추는 방 자료에 따로 있지 않고 여기에만 적으므로, 자리를 옮겨도 방을 다시 굽지 않는다. "devices" 에 "link" 와 "weight" 를 적는다.
#   weights 거느린 추들. x 만 적거나, 이어받은 다음 요원을 태우고 올라갈 높이까지 Vector2(x, 윗면의 y) 로 적는다. 추 밑에는 발판을 두지 않는다
#   early   달려오는 요원을 멀리서 보고 앞질러 떨어지는 추의 x 들. 나머지는 밑에 들어왔을 때 떨어진다
#   roam    이어받은 다음 추들이 레일을 따라 요원의 앞을 지키며 구르는 범위 Vector2(왼쪽, 오른쪽). 이때는 높이 매달려 있고 요원이 타지 않는다
#
# "held" 의 한 항목. 앞선 막의 끝에서 VEIL 에게 맡겼는지 끊었는지(GameState.held)에 따라 달라지는 장치이다. 접속함이 없다.
#   what   장치의 종류. GameState.held 의 열쇠와 같다
#   at     장치의 자리
#   wake   맡겼으면 요원이 이 x 를 지날 때 깨어나 함께 싸운다. 끊었으면 매달린 채 움직이지 않는다
#   look   깨어난 다음 할 일이 없을 때 총구가 보는 쪽
#
# 새 장치는 파일 하나에 만들고 makers 에 한 줄을 더한다. 그 스크립트에는 static func place(stage, 항목) 과 box(제 접속함)가 있어야 하고,
# 이어받은 순간에 stage.on_taken(self) 을 부른다. 보기는 CutGun 이다. 다음 셋은 있으면 쓴다.
#   covers(적) 이어받으면 이 장치가 맡을 적인가, keeps_word() won 의 말을 지킬 수 있는가, cue() 지금 hint 를 꺼내도 되는가. 거짓이면 기다린다

static var makers: Dictionary = {"gun": CutGun, "beam": CutLight, "lamps": CutLamps, "steam": CutSteam, "drip": CutDrip, "weight": CutWeight}

# 맡긴 장치와 끊은 장치를 다음 막에서 처음 만났을 때 하는 말. 지하철역에서 고른 것이 여기까지 왔다는 것을 한 판에 한 번만 알린다.
const HELD_SAY: Dictionary = {
	"gun": [["held_gun", "지하철역에서 맡기신 대로 저 포탑은 제가 움직입니다. 엄호하겠습니다.", "지하철역에서 맡기신 대로 저 포탑은 제가 움직여요. 엄호할게요.", 3.6],
		["held_gun_cut", "지하철역에서 접속함을 끊으셔서 저 포탑은 아무도 조종하지 못합니다.", "지하철역에서 접속함을 끊으셔서 저 포탑은 아무도 조종하지 못해요.", 3.6]],
}

var devices: Array[Node2D] = []
var _of: Dictionary = {}                 # 접속함 → 방 자료의 항목
var _cued: Dictionary = {}               # 때를 가려 말하는 장치 → 지금 말할 때인가
var _tried: Dictionary = {}              # 이 방에서 끊어 본 접속함의 hint 이름
var _until: float = 0.0                  # 지금 하는 말이 끝나는 때
var _asleep: Array = []                  # 맡겼지만 아직 요원이 다가오지 않은 장치 [장치, 깨어날 x, 할 말]

func furnish() -> void:
	for one: Dictionary in MapData.get_layout(GameState.current_route_id).get("boxes", []):
		var d: Node2D = (makers[str(one["what"])] as GDScript).call("place", self, one)
		var b: CutBox = d.get("box")
		devices.append(d)
		add_box(b)
		_of[b] = one
		if d.has_method("cue"):
			_cued[d] = false
		else:
			_hint(d, b)
	for one: Dictionary in MapData.get_layout(GameState.current_route_id).get("held", []):
		_stand_by(one)

# 맡긴 것은 요원이 다가오면 깨어나고, 끊은 것은 매달려만 있다. 아직 정하지 않은 판(디버그로 막 2부터 시작한 판)에서는 말없이 매달려만 있다.
func _stand_by(one: Dictionary) -> void:
	var kind: String = str(one["what"])
	var d: Node2D = (makers[kind] as GDScript).call("asleep", self, one["at"])
	d.set("idle", float(one.get("look", PI * 0.25)))
	match int(GameState.held.get(kind, 0)):
		1: _asleep.append([d, float(one["wake"]), HELD_SAY.get(kind, [[], []])[0]])
		2: _tell(HELD_SAY.get(kind, [[], []])[1], d, {"once": true})

func run(_delta: float) -> void:
	for d: Node2D in _cued:
		var now: bool = d.call("cue")
		if now and not bool(_cued[d]):
			_hint(d, d.get("box"))
		_cued[d] = now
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
	var ahead: Array = GameState.room_ahead()
	if not ahead.is_empty() and MapData.room(ahead[0], ahead[1]).has("hall"):
		SfxPlayer.bring("day_line")          # 다음 방에 열차가 있다. 웹에서는 앞 방에서부터 받아 두어야 늦지 않는다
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

# 말하던 접속함이 뜯겼으면 가리키던 실을 거둔다. 그냥 두면 떨어지는 함을 따라 바닥까지 내려간다.
func on_cut(b: CutBox, line: CutCable) -> void:
	if points_at(b):
		host.veil_beats.let_go()
	_tried[_lesson(b)] = true
	super(b, line)

func on_taken(what: Node2D) -> void:
	var one: Dictionary = _of.get(what.get("box"), {})
	var place: String = RouteData.device_of(GameState.current_route_id)       # 카드에 적힌 이름으로 센다. 한 장소에서 끊는 것의 모습은 여럿일 수 있다(증기와 뜨거운 물)
	GameState.take(place if place != "" else str(one.get("what", "")))
	if not what.has_method("keeps_word") or what.call("keeps_word"):
		_tell(one.get("won", []), null, {"first": true, "wait": 2.0})      # 앞의 말에 밀려 늦어지면 하지 않는다. 그때는 이미 눈으로 보았다
	for c: Array in one.get("crowd", []):
		_drop(c)

# 이어받으면 장치가 맡을 적인가. 그런 적을 두고 VEIL 이 피해 가라고 따로 말하지 않는다.
func covers(e: Enemy) -> bool:
	for d in devices:
		if d.has_method("covers") and d.call("covers", e):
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

# 접속함을 쏘라는 말. 다른 말에 밀린 사이에 이미 끊었거나 말할 때가 지났으면 거둔다.
# 같은 말을 단 접속함을 이 방에서 스스로 끊어 본 사람에게도 하지 않는다. 우연히 끊었을 수도 있어서 배운 것으로 적지는 않는다. 다른 방에서는 한 번 말해 준다.
func _hint(d: Node2D, b: CutBox) -> void:
	_tell((_of[b] as Dictionary).get("hint", []), b, {"over": func() -> bool:
		return b.done or _tried.has(_lesson(b)) or (_cued.has(d) and not d.call("cue"))})

# 접속함의 hint 이름. 없으면 빈 글이다.
func _lesson(b: CutBox) -> String:
	var words: Array = (_of.get(b, {}) as Dictionary).get("hint", [])
	return "" if words.is_empty() else str(words[0])

func speaking() -> bool:
	return host.subtitles.wait_left(false) > 0.0

# 옛 VEIL 이 말한다(CutGhost). 그동안 VEIL 의 얼굴은 비켜 있는다. begun 은 자막이 뜨는 순간에 부른다.
func speak_for(words: Array, begun: Callable) -> void:
	_tell(words, null, {"again": true, "first": true, "who": "rival", "wait": 4.0, "then": func() -> void:
		begun.call()
		_other = float(words[3]) + 0.5})

func saying(key: String) -> bool:
	return _saying == key and _t < _until

func points_at(b: CutBox) -> bool:
	return _lesson(b) != "" and saying(_lesson(b))

# 뜯긴 함이 떨어질 바닥. 위아래로 난 방에서는 바로 밑의 발판이다.
func ground_under(at: Vector2) -> float:
	var q := PhysicsRayQueryParameters2D.create(at, at + Vector2(0.0, 1400.0), 1)
	var hit: Dictionary = host.get_world_2d().direct_space_state.intersect_ray(q)
	return host.GROUND_Y if hit.is_empty() else float((hit["position"] as Vector2).y)
