class_name CutHome
extends CutRoom

# 탈출하는 길의 선로. 막 1에서 타고 들어온 열차로 되돌아 나간다(scripts/maps/MapsEscape.gd 의 "hall"). 배치와 그림은 폐쇄 지하철의 둘째 방 그대로이고
# 방향만 거꾸로다. 하역장에서 지붕에 오르면 열차가 뒤로 달리고, 선로의 문을 지나 처음에 열차를 불렀던 자리에 선다.
# 막 1의 역에서 열차를 맡기지 않은 판에서는 요원이 올라타면 옆줄의 빛 없이 달린다. 열차를 움직이는 것은 요원이 당긴 레버다.
#
# 방 자료에 "calm" 이 있으면 드라이브를 두고 나가는 판이다. 막는 사람도 철골도 없고 천천히 간다.
# 여기서 쓰러지면 이 방의 처음부터 다시 한다(GameState.register_death).

const BOARD: float = CutLine.STOP_IN      # 열차가 기다리는 자리. 막 1에서 셔터를 뚫고 선 그 자리다
const STOP: float = CutLine.STOP
const BRAKE_AT: float = STOP + 450.0
const BEAMS: Array[float] = [10350.0, 8900.0, 6450.0, 3500.0]
const SLOW: float = 430.0                 # 아무도 막지 않는 판의 빠르기
const LEAD: float = 230.0
const SHUT: float = 420.0                 # 열차가 이만큼 지나간 다음 선로의 문이 닫힌다

enum { WALK, RODE, THERE }

var train: CutTrain = null
var portal: CutGate = null
var part: int = WALK
var calm: bool = false
var _drops: Array = []                    # 다리에서 지붕으로 뛰어내릴 경비 [적, 요원보다 이만큼 앞에 내려선다]
var _lead: float = 0.0
var _words: Array = []                    # 달리는 동안 할 말 [요원이 이 x 를 지나면, 누가, 말, 초, 시설이 VEIL 의 손에 남은 판에서만 하는가(적지 않으면 늘 한다)]

func place() -> bool:
	calm = host._map_data.has("calm")
	var foes_in: Dictionary = host._map_data.get("enemies", {})
	for kind: String in foes_in:
		for one: Dictionary in foes_in[kind]:
			var e: Enemy = put(kind, one["pos"], one)
			if one.has("lead"):
				_drops.append([e, float(one["lead"])])
	return true

func furnish() -> void:
	super()
	train = CutTrain.new()
	host.add_child(train)
	train.setup(self, BOARD)
	train.pace = -(SLOW if calm else CutTrain.RIDE_V)
	train.by_hand = sworn("train")
	var shutter := CutShutter.new()
	host.add_child(shutter)
	shutter.setup(self, CutLine.DOOR, true)          # 막 1에서 뚫고 들어온 그대로다
	portal = _open_gate(CutLine.PORTAL)
	_open_gate(CutLine.GATE)
	host.veil_beats._veil_sight._called = VeilSight.CALLS
	if not calm:
		for x in BEAMS:
			var b := CutBeam.new()
			b.stage = self
			b.train = train
			b.position = Vector2(x, 0.0)
			b.z_index = 3
			host.add_child(b)
	_words = (host._map_data.get("ride_lines", []) as Array).filter(func(w: Array) -> bool: return w.size() < 5 or bool(w[4]) == GameState.facility_kept())

func _open_gate(x: float) -> CutGate:
	var g := CutGate.new()
	host.add_child(g)
	g.setup(self, x)
	g.stand_open()
	return g

func _ears() -> CutSound:
	var ears := CutTrainSound.new()
	ears.stage = self
	return ears

func busy() -> bool:
	return part == RODE and not falling

# 열차가 칠 무리를 두고는 피해 가라고 따로 말하지 않는다.
func covers(e: Enemy) -> bool:
	return e.global_position.y > train.roof() + 20.0 and e.global_position.x < CutLine.DOOR

func on_depart() -> void:
	part = RODE
	SfxPlayer.play("train_go")
	quake(4.0, 0.4)

func on_arrived() -> void:
	part = THERE

func run(delta: float) -> void:
	super(delta)
	var p: Player = agent()
	if part == RODE:
		train.let_drop(_drops, p)
		if train.st == CutTrain.S.RIDE and train.x < BRAKE_AT:
			train.halt(STOP)
	if part >= RODE and train.front() < portal.position.x - SHUT:
		portal.shut()
	while not _words.is_empty() and p.global_position.x < float(_words[0][0]):
		var w: Array = _words.pop_front()
		host.subtitles.tell(str(w[2]), float(w[3]), null, {"who": w[1], "calm": calm, "wait": 8.0})
	_lead = lerpf(_lead, -LEAD * clampf(-train.v / CutTrain.RIDE_V, 0.0, 1.0) if train.st in [CutTrain.S.RIDE, CutTrain.S.HALT] else 0.0, 1.0 - exp(-2.2 * delta))
	host.camera.position.x = _lead
