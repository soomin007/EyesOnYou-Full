class_name CutRoom
extends CutStage

# 방에 놓인 배전함과 장치. 방 자료의 "boxes" 를 읽어 세운다. 끊고 잇는 규칙은 CutStage 에 있고, 판의 흐름은 다른 방과 같다.
# 적과 보상은 방 자료대로 서고, 쓰러지면 사망 화면으로 가고, 출구에 닿으면 클리어로 이어진다.
#
# "boxes" 의 한 항목. 어느 장치에나 있는 것:
#   what   장치의 종류. makers 의 이름
#   at     장치의 자리. 포탑이면 총이 도는 축, 탐조등이면 "searchlights" 에 적힌 등의 자리, 방의 조명이면 케이블이 닿는 천장의 등
#   box    배전함의 자리
#   feed   케이블이 시설 쪽에서 배전함까지 지나는 점들. 탐조등과 조명은 등에서 시작하고, 빛은 배전함에서 등으로 흐른다
#   grips  케이블을 기둥에 고리로 붙든 자리. feed 의 몇 번째 점인가(0 부터). 꺾이지 않는 곳에 둔다
#   side   배전함의 윗면이 아니라 옆(1 오른쪽, -1 왼쪽)에 케이블을 꽂는다. 지붕 밑에 바짝 매달려 위에 커넥터가 들어갈 자리가 없는 함에 적는다
#   post   신호등이 없는 조명(lamps)의 배전함을 땅에 세운 기둥에 매단다. 탐조등(beam)에서는 기둥이 서는 높이를 stand 에 적는다
#   root   feed 의 첫 점이 방 안에 있을 때 적는다. "plate" 는 보나 벽에 박은 받침을 그 자리에 그리고, "art" 는 방의 그림에 든 함에서 나온다는 뜻이다
#   rods   케이블을 매단 자리의 x. 케이블 받침이 방의 그림에 들어 있으면 적지 않는다
#   hint   배전함이 처음 화면에 들어왔을 때 VEIL 이 하는 말 [이름, 말, 초]. 이름이 같은 말은 한 번만 한다
#   won    이어받았을 때 하는 말. 꼴은 hint 와 같다. 눈으로 보면 아는 것은 적지 않는다
#   crowd  이어받은 다음 줄을 타고 내려오는 적 [[종류, 발이 닿을 자리, 특징, 이어받고 나서 몇 초 뒤], …]. 그 자리의 위에 발판이 있으면 거기에 걸린다
#   gate   이 배전함이 전기로 움직이는 문(방 자료의 mid_gate 에 "power" 를 적은 문)을 살린다. 문은 crowd 의 적까지 센다
# 포탑에만 있는 것:
#   look   할 일이 없을 때 총구가 보는 쪽(라디안). 반 바퀴는 왼쪽이다
#   roof   기둥이 박힌 천장의 높이. 발판의 밑면에 매달 때 적는다
#   stand  땅의 높이. 적으면 매다는 대신 그 땅에 기둥을 세우고 꼭대기에 앉힌다
#   hang   배전함이 포탑의 기둥에서 떨어져 있을 때, 그 배전함을 매단 짧은 기둥이 박힌 높이. 발판의 밑면이나 천장이다
#   miss   처음 한 번은 요원의 발에서 이만큼 위를 쏘아 머리 위로 빗나간다. 적지 않으면 84 이다
#   wake   요원이 이 x 를 지나야 움직인다. 위로 오르는 방에서는 wake_y 를 적는다. 발이 그 높이보다 올라와야 한다.
#          아래로 내려가는 방에서는 적지 않아도 된다. 포탑은 축보다 위에 있는 요원을 겨누지 않는다
#   pace   겨누고 쉬는 시간에 곱하는 수. 1 보다 크면 느리다
#   lag    이어받은 다음 VEIL 이 겨누고 쉬는 시간에 곱하는 수. 문이 잠긴 방에서 포탑 혼자 무리를 다 정리하지 않게 한다
#   after  이만큼의 웨이브가 시작된 다음에야 요원을 겨눈다. 그 전에 끊어 둘 수도 있다
#   first  이어받으면 맨 먼저 쏠 적의 종류. 그 적이 이미 쓰러졌으면 won 의 말도 하지 않는다
#   floor  배전함이 포탑에서 멀리 떨어진 땅에 서 있고, 케이블이 바닥판의 앞면을 따라 둘을 잇는다. stand 를 함께 적고 feed 는 적지 않는다
#   low    시설에서 오는 케이블이 바닥판의 앞면을 지난다. 매달 천장이 없는 바깥에서 쓴다
#   siege  부서지는 엄폐물 뒤에 숨은 요원에게도 한 발씩 쏘아 엄폐물을 깎는다
#
#   with   이 배전함이 함께 거느리는 다른 장치들. 항목의 모양은 같고 box 만 적지 않는다. 하나를 끊으면 모두 넘어온다. crowd 와 말은 앞의 항목에만 적는다
#          포탑을 배전함과 같은 x 에 적고 stand 를 함께 적으면, 배전함의 기둥 꼭대기에 앉고 케이블도 그 기둥을 타고 오른다(막 3의 짝)
#
# 막 4에서(되빼앗긴다, docs/design/act345_spine.md 4절):
#   back   앞선 막의 끝에서 맡긴 장치일 때만 옛 VEIL 이 움직인다. 끊은 장치이면 배전함도 없이 꺼진 채로 있다
#
# 방의 조명(lamps)은 어두운 방에만 놓고, 한 방에 하나다. 따로 적을 것은 없다.
#
# 바닥의 증기(steam)에는 at 과 feed 를 적지 않는다. 배전함은 땅에 세운 기둥에 달리고, 케이블은 바닥판의 앞면을 따라 분출구마다 이어진다.
#   vents  거느린 분출구의 x 들. "steam_vents" 에 있으면 그 구멍을 쓰고, 없으면 바닥에 새로 낸다. 왼쪽부터 번갈아 두 패로 나뉘어 뿜는다
# 천장의 뜨거운 물(drip)도 같다. 케이블은 천장의 관들 위를 지난다.
#   drips  거느린 관의 x 들. "drips" 에 있는 자리여야 한다
# 레일에 매달린 화물 추(weight)도 같다. 추는 방 자료에 따로 있지 않고 여기에만 적으므로, 자리를 옮겨도 방을 다시 굽지 않는다. "devices" 에 "link" 와 "weight" 를 적는다.
#   weights 거느린 추들. x 만 적거나, 이어받은 다음 요원을 태우고 올라갈 높이까지 Vector2(x, 윗면의 y) 로 적는다. 추 밑에는 발판을 두지 않는다
#   early   달려오는 요원을 멀리서 보고 앞질러 떨어지는 추의 x 들. 나머지는 밑에 들어왔을 때 떨어진다
#   roof    레일을 매단 봉이 박힌 천장. 레일이 화면의 한가운데에 걸리는 높은 방에서만 적는다
#   high    높이 매달려 있을 때 밑면의 높이(바닥에서). 승강대에서 뛰는 사람의 머리가 닿는 방에서만 더 높이 적는다(CutLoad.HIGH)
#   roam    이어받은 다음 추들이 레일을 따라 요원의 앞을 지키며 구르는 범위 Vector2(왼쪽, 오른쪽). 이때는 높이 매달려 있고 요원이 타지 않는다
# 레일을 따라 훑는 스캔 빔(scan)은 "sweep_beam" 이 있는 방에 하나만 놓는다. box 만 적는다. 케이블은 레일을 따라간다.
# 바닥의 전기(spark)도 땅에 세운 기둥과 바닥판의 앞면을 지나는 케이블을 쓴다. 전극이 없는 방이면 "devices" 에 "hazard" 도 적는다
#   zones  거느린 구역들. 수이면 "arc_zones" 의 몇 번째인가이고, {"x", "w"} 이면 가운데와 너비를 적은 그 자리에 전극부터 세운다(다시 굽지 않는다)
#   legs   구역에서 발판으로 올라가는 쇠 받침 [[zones 의 몇 번째, 받침의 x, 발판의 "pos"], …]. 이어받은 전기는 이것을 타고 발판 위의 적도 친다
#
# "held" 의 한 항목. 앞선 막의 끝에서 VEIL 에게 맡겼는지 끊었는지(GameState.held)에 따라 달라지는 장치이다. 배전함이 없다.
#   what   장치의 종류. GameState.held 의 열쇠와 같다
#   at     장치의 자리
#   wake   맡겼으면 요원이 이 x 를 지날 때 깨어나 함께 싸운다. 끊었으면 매달린 채 움직이지 않는다
#   wave   wake 대신 적는다. 이만큼의 웨이브가 시작되면 깨어난다. 문이 잠긴 방에서 쓴다
#   lag    포탑에만 적는다. 뜻은 "boxes" 와 같다
#   look   깨어난 다음 할 일이 없을 때 총구가 보는 쪽
#
# 새 장치는 파일 하나에 만들고 makers 에 한 줄을 더한다. 그 스크립트에는 static func place(stage, 항목) 과 box(제 배전함)가 있어야 하고,
# 이어받은 순간에 stage.on_taken(self) 을 부른다. 보기는 CutGun 이다. 다음은 있으면 쓴다.
#   covers(적) 이어받으면 이 장치가 맡을 적인가, keeps_word() won 의 말을 지킬 수 있는가, cue() 지금 hint 를 꺼내도 되는가. 거짓이면 기다린다
#   slip(켬) 전파 간섭이 지나가는 동안 손을 놓친다, lend() 와 lose() 맡긴 장치로 서 있다가 눈앞에서 되빼앗긴다, static cold(stage, 항목) 끊은 장치로 세운다
# 앞선 막의 끝에서 요원이 끊기로 한 장치(stage.sworn)이면, 배전함이 뜯겼을 때 이어받지 않고 한 번 크게 터뜨린 다음 stage.on_burnt(self) 를 부른다.

# 한 방에서만 쓰는 장치는 경로로 적는다. 이름을 적으면 그 스크립트가 부르는 것까지 배전함이 있는 모든 방에서 함께 읽힌다.
static var makers: Dictionary = {"gun": CutGun, "beam": CutLight, "lamps": CutLamps, "steam": CutSteam, "drip": CutDrip, "weight": CutWeight, "spark": CutSpark, "scan": CutScan, "relight": CutRelight,
	"steam_boss": "res://scripts/boss/SentinelSteam.gd"}
# 다른 이름으로 세어야 하는 장치. 뜨거운 물과 보스 방의 증기는 지도의 카드에도, 맡기거나 끊을 때도 증기다.
const COUNTS_AS: Dictionary = {"drip": "steam", "steam_boss": "steam"}

# 맡긴 장치와 끊은 장치를 다음 막에서 처음 만났을 때 하는 말. 고른 것이 여기까지 왔다는 것을 한 판에 한 번만 알린다.
# 포탑은 지하철역에서, 증기와 전기와 화물 추는 지하 승강장에서 한꺼번에 골랐다. 셋 가운데 먼저 깨어난 것에 한 번만 말한다.
const HELD_SAY: Dictionary = {
	"gun": [["held_gun", "저 포탑은 제가 씁니다. 역에서 맡겨 주신 거예요.", 3.6],
		["held_gun_cut", "저 포탑은 안 움직여요. 역에서 끊으신 회선에 연결돼 있거든요.", 3.6]],
	"dock": [["held_dock", "승강장에서 맡기신 장치가 여기도 있네요. 경비가 오면 쓰겠습니다.", 4.0], []],
}
# 막 5에서는 맡긴 장치들이 한 방에서 함께 싸운다. 앞에서 한 말을 되풀이하지 않고 이 말을 한 번만 한다.
const LAST_SAY: Array = ["held_all", "맡기신 장치는 제가 다 쓰겠습니다. 요원은 코어부터 지키세요.", 3.0]

# 막 4에서 옛 VEIL 이 하는 말. 맡긴 장치를 되가져갈 때와, 아무것도 맡기지 않은 요원을 만났을 때다. 한 판에 한 번만 한다.
const BACK_SAY: Array = ["take_back", "그동안 잘 썼지? 그 장치들, 원래 다 내 거야. 이제 돌려받을게.", 3.6]
const NONE_SAY: Array = ["take_none", "너는 아무것도 안 맡겼네. 여기 사람들은 나한테 다 맡겼는데.", 4.4]
const OURS_SAY: Array = ["take_ours", "되찾았습니다. 또 뺏기지는 않을 거예요.", 3.0]
const LINK_SAY: Array = ["link_back", "다시 연결됐습니다. 열어 주신 배전함으로 들어왔어요.", 3.4]
const BROKE_SAY: Array = ["box_broke", "멈췄네요. 부서진 배전함에는 저도 못 들어갑니다. 다음에는 손을 대 보세요.", 3.4]
# 끊기로 한 장치의 배전함을 쏘았을 때. 이름이 같아서 어느 장치이든 한 판에 한 번이다. 마지막 보스전에서도 같은 말을 한다(FinalStage).
static var seen_for: float = 0.6            # 맡긴 장치가 화면에 들어오고 이만큼 뒤에 되빼앗긴다

# 지난 판에 맡긴 장치의 배전함은 이번 판에서 처음 만났을 때 하늘빛으로 한 번 깜박인다. 기록은 덮어썼지만 VEIL 의 자국이 남았다(docs/design/new_spine.md 8절).
# 장치마다 한 판에 한 번이고, VEIL 은 맨 처음 것에만 한마디 한다.
const ECHO_SAY: Array = ["echo", "방금 저 배전함이 하늘색으로 깜빡였어요. 제가 한 게 아닌데요.", 4.0]
const ECHO_LONG: float = 0.65            # 깜박이는 시간
const ECHO_LATE: float = 1.2             # 누가 말하는 동안에는 배전함이 이만큼 보인 뒤에 깜박인다

var devices: Array[Node2D] = []
var _of: Dictionary = {}                 # 배전함과 장치 → 방 자료의 항목
var _cued: Dictionary = {}               # 때를 가려 말하는 장치 → 지금 말할 때인가
var _tried: Dictionary = {}              # 이 방에서 끊어 본 배전함의 hint 이름
var _until: float = 0.0                  # 지금 하는 말이 끝나는 때
var _asleep: Array = []                  # 맡겼지만 아직 깨어날 때가 되지 않은 장치 [장치, 방 자료의 항목, 할 말]
var _lent: Array[Node2D] = []            # 막 4의 첫 방에서 하늘빛으로 서 있다가 곧 되빼앗길 장치. 배전함 하나에 달린 것은 함께 빼앗긴다
var _lent_t: float = 0.0                 # 그 장치가 화면에 보인 시간
var _slipped: Dictionary = {}            # 신호가 막혀 VEIL 이 놓치고 있는 장치. 전파 간섭이 지나가는 동안과 재머의 범위 안에서 그렇다
var _jams: Array[Enemy] = []             # 이 방에 서 있는 재머
var _tower: Interference = null          # 이 방의 송신탑. 레버로 끄기 전에는 VEIL 의 빛이 배전함까지 닿지 않는다
var _hooked: bool = true                 # 지난 틱에 VEIL 의 빛이 닿았는가
var _echoes: Array = []                  # 깜박일 배전함 [장치 이름, 배전함, 케이블들, 화면에 보인 시간]

func furnish() -> void:
	for one: Dictionary in MapData.get_layout(GameState.current_route_id).get("boxes", []):
		var d: Node2D = _place(one)
		if d == null:
			continue
		var b: CutBox = d.get("box")
		add_box(b)
		_of[b] = one
		echo(_counted(one), b, d.get("lines") if d.get("lines") != null else [d.get("cable")])
		for more: Dictionary in one.get("with", []):
			var next: Dictionary = more.duplicate()
			next["box"] = one["box"]
			next["share"] = b
			_place(next)
		CutCable.spread(b)
		# 끊기로 한 장치만 달린 함에는 VEIL 이 들어가지 않는다. 손을 대도 그대로이고, 쏘면 갈 데를 잃은 전기가 장치로 몰려가 한 번 크게 터진다.
		if ([one] + (one.get("with", []) as Array)).all(func(o: Dictionary) -> bool: return sworn(_counted(o))):
			b.hands = false
		if d.has_method("cue"):
			_cued[d] = false
		else:
			_hint(d, b)
	for one: Dictionary in MapData.get_layout(GameState.current_route_id).get("held", []):
		_stand_by(one)
	_stay_ours()
	if host._map_data.has("alarm"):
		CutAlarm.of(host, signf(host._goal_pos.x - host.PLAYER_START.x))
	if GameState.act_for_stage(GameState.current_stage) == 3:
		_claim()

static func _maker(kind: String) -> GDScript:
	return load(makers[kind]) if makers[kind] is String else makers[kind]

# 맡기거나 끊을 때 세는 이름.
func _counted(one: Dictionary) -> String:
	var kind: String = str(one.get("what", ""))
	return str(COUNTS_AS.get(kind, kind))

# 방 자료의 한 항목을 세운다. 끊은 장치라 옛 VEIL 이 쓰지 않거나(back) 이미 망가진 것이면(SentinelSteam) 꺼진 것을 세우고 null 을 준다.
func _place(one: Dictionary) -> Node2D:
	var maker: GDScript = _maker(str(one["what"]))
	if one.has("back") and int(GameState.held.get(str(one["what"]), 0)) != 1:
		maker.call("cold", self, one)
		return null
	var d: Node2D = maker.call("place", self, one)
	if d == null:
		return null
	devices.append(d)
	_of[d] = one
	return d

# 막 4에 들어섰다. 앞에서 맡긴 장치 가운데 요원이 맨 처음 볼 하나를 하늘빛으로 세워 두었다가 눈앞에서 빼앗기게 한다. 한 판에 한 번이다.
# 하나도 맡기지 않은 판이면 옛 VEIL 이 다른 말을 한다.
func _claim() -> void:
	if GameState.said_this_run.has(BACK_SAY[0]) or GameState.said_this_run.has(NONE_SAY[0]):
		return
	var from: float = agent().global_position.x
	var near: Node2D = null
	for d in devices:
		# 배전함 하나에 맡기지 않은 장치가 함께 달려 있으면 고르지 않는다. 반은 하늘빛이고 반은 보랏빛인 배전함은 누구의 것인지 읽히지 않는다
		if devices.all(func(o: Node2D) -> bool: return not is_same(o.get("box"), d.get("box")) or int(GameState.held.get(str((_of[o] as Dictionary)["what"]), 0)) == 1):
			if near == null or absf(d.global_position.x - from) < absf(near.global_position.x - from):
				near = d
	if near != null:
		_lent = devices.filter(func(d: Node2D) -> bool: return d.has_method("lend") and is_same(d.get("box"), near.get("box")))
		for d in _lent:
			d.call("lend")
	elif not GameState.held.is_empty() and not GameState.held.values().has(1):
		_tell(NONE_SAY, null, {"once": true, "who": "rival", "calm": true, "wait": 30.0})

# 맡긴 것은 요원이 다가오면 깨어나고, 끊은 것은 매달려만 있다. 아직 정하지 않은 판(디버그로 막 2부터 시작한 판)에서는 말없이 매달려만 있다.
func _stand_by(one: Dictionary) -> void:
	var kind: String = str(one["what"])
	var d: Node2D = _maker(kind).callv("asleep", [self, one["at"], one] if kind in ["gun", "weight"] else [self, one["at"]])
	d.set("idle", float(one.get("look", PI * 0.25)))
	var say: Array = [LAST_SAY, []] if GameState.act_for_stage(GameState.current_stage) == 4 else HELD_SAY["gun" if kind == "gun" else "dock"]
	match int(GameState.held.get(kind, 0)):
		1: _asleep.append([d, one, say[0]])
		2: _tell(say[1], d, {"once": true})

# 되짚어 나가는 방의 장치들(scripts/maps/MapsHome.gd 의 "ours"). 올 때 배전함을 떼어 이어받은 것이라 하늘빛인 채로 서 있다.
# 끊기로 한 종류이면 꺼져 있다.
func _stay_ours() -> void:
	for one: Dictionary in MapData.get_layout(GameState.current_route_id).get("ours", []):
		var kind: String = str(one["what"])
		var at: Vector2 = one["at"] if one.has("at") else Vector2(float(one["x"]), host.GROUND_Y)
		var d: Node2D = _maker(kind).callv("asleep", [self, at, one] if kind in ["gun", "weight"] else [self, at])
		if sworn(kind):
			continue
		d.call("wake")
		devices.append(d)

# 요원이 이 x 를 지나왔는가. 되짚어 나가는 방에서는 왼쪽으로 간다.
func _past(line: float) -> bool:
	return (agent().global_position.x - line) * signf(host._goal_pos.x - host.PLAYER_START.x) > 0.0

func run(delta: float) -> void:
	_watch_lent(delta)
	_watch_jam()
	_watch_signal()
	_watch_echo(delta)
	for d: Node2D in _cued:
		var now: bool = d.call("cue")
		if now and not bool(_cued[d]):
			_hint(d, d.get("box"))
		_cued[d] = now
	for k in range(_asleep.size() - 1, -1, -1):
		var one: Array = _asleep[k]
		var spot: Dictionary = one[1]
		if (host.waves.begun() >= int(spot["wave"]) if spot.has("wave") else _past(float(spot["wake"]))) and not jammed((one[0] as Node2D).global_position):
			_asleep.remove_at(k)
			(one[0] as Node2D).call("wake")
			devices.append(one[0])
			_tell(one[2], one[0], {"once": true, "wait": 12.0 if spot.has("wave") else 5.0})

# 이 배전함의 장치가 지난 판에 맡긴 것이면 깜박일 것으로 적어 둔다. 이번 판에서 이미 맡기거나 끊은 장치에는 하지 않는다.
func echo(kind: String, b: CutBox, lines: Array) -> void:
	if int(GameState.rival_last_held.get(kind, 0)) == 1 and not GameState.held.has(kind) and not ("echo_" + kind) in GameState.said_this_run \
			and not GameState.is_side_trip():
		_echoes.append([kind, b, lines, 0.0])

# 배전함이 화면에 들어오면 깜박인다. 들어서자마자 VEIL 이 길게 말하는 방이 있어, 요원이 쏘아 끊기 전에 보이도록 말이 끝날 때까지 기다리지는 않는다.
func _watch_echo(delta: float) -> void:
	if _echoes.is_empty():
		return
	_echoes = _echoes.filter(func(o: Array) -> bool: return is_instance_valid(o[1]) and not (o[1] as CutBox).done)
	var v: Vector2 = view_x()
	for one: Array in _echoes:
		var b: CutBox = one[1]
		one[3] = float(one[3]) + delta if b.home.x > v.x + 30.0 and b.home.x < v.y - 30.0 else 0.0
		if float(one[3]) < (ECHO_LATE if speaking() else 0.25):
			continue
		for o: Array in _echoes:
			if o[0] == one[0]:
				_blink(o[1], o[2])           # 같은 장치가 화면에 둘 있으면 함께 깜박인다
		GameState.said_this_run.append("echo_" + str(one[0]))
		_echoes = _echoes.filter(func(o: Array) -> bool: return o[0] != one[0])
		if not await rest(ECHO_LONG):
			return
		_tell(ECHO_SAY, b, {"once": true, "first": true, "wait": 2.0, "over": func() -> bool: return b.done})
		return

func _blink(b: CutBox, lines: Array) -> void:
	SfxPlayer.play_at("light_clunk", b.home, -6.0, 1.7)
	FxLight.flash(b.home, CutCable.CYAN, 1.5, 280.0, ECHO_LONG, 45.0, 6.0)
	var paint: Callable = func(k: float) -> void:
		if b.done:
			return
		var c: Color = CutCable.VIOLET.lerp(CutCable.CYAN, k)      # 다 하늘빛이 되지는 않는다. 다 되면 VEIL 의 배전함이라는 뜻이다(CutBox.veils)
		b.tint = c
		for line: CutCable in lines:
			line.paint(c)
	var tw: Tween = b.create_tween()
	tw.tween_method(paint, 0.0, 0.92, 0.08)
	tw.tween_interval(ECHO_LONG - 0.33)
	tw.tween_method(paint, 0.92, 0.0, 0.25)

# 곧 되빼앗길 장치가 요원의 눈앞에 하늘빛으로 서 있는가.
func reclaiming() -> bool:
	return not _lent.is_empty() and _lent_t > 0.0

# 하늘빛으로 서 있던 장치가 화면에 들어오면 옛 VEIL 이 도로 가져간다.
func _watch_lent(delta: float) -> void:
	if _lent.is_empty():
		return
	var v: Vector2 = view_x()
	if _lent.any(func(d: Node2D) -> bool: return d.global_position.x > v.x + 40.0 and d.global_position.x < v.y - 40.0):
		_lent_t += delta
	if _lent_t < seen_for:
		return
	_tell(BACK_SAY, null, {"once": true, "first": true, "who": "rival", "wait": 6.0})
	for d in _lent:
		d.call("lose")
	_lent.clear()

# 전파 간섭이 지나가면 이어받은 장치를 잠깐 놓치고, 그치면 다시 쥔다(통신 중계소).
func _watch_signal() -> void:
	if linked() and not _hooked and not _far_off.is_empty():
		_tell(LINK_SAY, null, {"once": true, "first": true, "wait": 2.0})
	_hooked = linked()
	var sight: VeilSight = host.veil_beats._veil_sight
	var now: bool = _tower == null and sight != null and is_instance_valid(sight) and sight.interference > 0.5
	for d in devices:
		if not d.has_method("slip") or d.get("ours") != true:
			continue
		var off: bool = now or jammed(d.global_position)
		if off != _slipped.has(d):
			if off:
				_slipped[d] = true
			else:
				_slipped.erase(d)
			d.call("slip", off)

func linked(at: Vector2 = Vector2.INF) -> bool:
	return (_tower == null or not is_instance_valid(_tower) or _tower.halted()) and not jammed(at)

# ─── 재머 ───
# 재머가 서 있는 동안 그 범위 안에서는 VEIL 이 아무 장치도 쓰지 못한다. 덮개를 떼어 낸 배전함도 이어받지 못하고, 이미 쓰던 장치도 멎는다.
# 재머가 부서지면 기다리던 것이 한꺼번에 켜진다.

func jammed(at: Vector2) -> bool:
	return _jammer_at(at) != null

func _jammer_at(at: Vector2) -> Enemy:
	for e in _jams:
		if is_instance_valid(e) and not e.dead and at.distance_to(e.global_position) <= e.jam_radius():
			return e
	return null

func _watch_jam() -> void:
	_jams.clear()
	for n in host.get_tree().get_nodes_in_group("jammer"):
		if n is Enemy and not (n as Enemy).dead:
			_jams.append(n as Enemy)
	for b in _far_off:
		var e: Enemy = _jammer_at(b.home) if is_instance_valid(b) else null
		if e != null and (e.behavior as JammerBehavior).field.passes(b.home):
			b.balk()

func on_blocked(b: CutBox) -> void:
	var e: Enemy = _jammer_at(b.home)
	if e != null:
		_tell(VeilDialogue.JAMMED, e, {"once": true, "first": true, "wait": 3.0})

# ─── 본편의 흐름 ───

func open_room() -> bool:
	live = self
	if bool((host._map_data.get("interference", {}) as Dictionary).get("lever_stops", false)):
		_tower = host.get_tree().get_first_node_in_group("interference") as Interference
	furnish()
	var m := CutMark.new()
	m.stage = self
	host.add_child(m)
	SfxPlayer.bring("day_cut")
	if (devices + _asleep.map(func(o: Array) -> Node2D: return o[0])).any(func(d: Node2D) -> bool: return d is CutWeight) or GameState.held.values().has(2):
		SfxPlayer.bring("day_thread")        # 추를 감아올리는 소리와, 전기가 케이블을 타고 가는 소리가 들어 있다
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

# 쓰러진 자리에서 다시 하는 방(GameState.hall_place)의 적. 같은 적(tag 나 종류와 자리로 가린다)에게서는 경험치와 점수를 한 번만 준다.
# 회복 조각은 그때마다 남긴다.
func put_once(kind: String, at: Vector2, traits: Dictionary = {}) -> Enemy:
	var id: String = str(traits.get("tag", "%s:%d" % [kind, int(at.x)]))
	var paid: bool = GameState.hall_foes.get(id) == true
	var e := host.waves._spawn_enemy(int(StageWaves.KIND_IDS[kind]), at, -1, -1, false, paid, traits) as Enemy
	if not paid and (GameState.hall_foes.has(id) or traits.has("lost")):
		GameState.stage_enemies_spawned -= 1      # 앞서 세웠을 때 이미 셌거나, 요원의 몫이 아니다
	GameState.hall_foes[id] = paid
	e.killed.connect(func(where: Vector2) -> void:
		if e.env_killed:
			return
		if paid:
			HealShard.drop(host, where, host.player)
		GameState.hall_foes[id] = true)
	return e

# 본편의 적은 경험치를 남긴다.
func put(kind: String, at: Vector2, traits: Dictionary = {}) -> Enemy:
	return host.waves._spawn_enemy(int(StageWaves.KIND_IDS[kind]), at, -1, -1, false, false, traits) as Enemy

# 말하던 배전함이 뜯겼으면 가리키던 실을 거둔다. 그냥 두면 떨어지는 함을 따라 바닥까지 내려간다.
func on_cut(b: CutBox, line: CutCable) -> void:
	if points_at(b):
		host.veil_beats.let_go()
	_tried[_lesson(b)] = true
	super(b, line)

func on_taken(what: Node2D) -> void:
	var one: Dictionary = _of.get(what, {})
	if _tower == null and not host.outage.out and GameState.said_this_run.has(BACK_SAY[0]) and int(GameState.held.get(str(one.get("what", "")), 0)) == 1:      # 빼앗기는 것을 본 다음에만 되찾았다고 말한다
		_tell(OURS_SAY, null, {"once": true, "first": true, "wait": 2.0})
	var place: String = RouteData.device_of(GameState.current_route_id)       # 카드에 적힌 이름으로 센다. 한 장소에서 끊는 것의 모습은 여럿일 수 있다(증기와 뜨거운 물)
	GameState.take(place if place != "" else _counted(one))
	if not what.has_method("keeps_word") or what.call("keeps_word"):
		_tell(one.get("won", []), null, {"first": true, "reply": true, "wait": 2.0})      # 앞의 말에 밀려 늦어지면 하지 않는다. 그때는 이미 눈으로 보았다
	_call_crowd(what)

# 배전함이 열리거나 부서지면 그 자리로 경비가 내려온다. 불이 꺼진 방에서는 부르지 않는다.
# 함은 손만 닿아도 열리므로, 어둠에 숨어 지나가던 요원이 저도 모르게 경비를 부르게 된다.
func _call_crowd(what: Node2D) -> void:
	if NightRules.on:
		return
	var one: Dictionary = _of.get(what, {})
	var men: Array = one.get("crowd", [])
	if one.has("gate"):
		host.mid_gate.power(men.size())
	for c: Array in men:
		_drop(c, one.has("gate"))

# 배전함이 부서져 장치가 멎었다. 우리 편이 하나 줄었을 뿐이고, 오던 경비는 그대로 온다. 함 하나에 장치가 여럿이면 저마다 부르지만 적은 앞의 항목에만 적혀 있다.
func on_broken(what: Node2D) -> void:
	if not host.outage.out:                                                   # 그 방에서는 VEIL 이 돌아왔다는 말이 먼저다(StageOutage.relight)
		_tell(BROKE_SAY, null, {"first": true, "reply": true, "wait": 2.0})
	_call_crowd(what)

# 끊기로 한 장치가 터졌다. VEIL 이 이어받지 않은 이유를 한 판에 한 번만 말한다. 경비는 이어받았을 때와 똑같이 오고, 전기로 움직이는 문도 살아난다.
func on_burnt(what: Node2D) -> void:
	var kind: String = str((_of.get(what, {}) as Dictionary).get("what", ""))
	if VeilDialogue.KEPT.has(kind):
		_tell(["kept_word", VeilDialogue.KEPT[kind], 2.6], null, {"once": true, "first": true, "wait": 2.0})
	_call_crowd(what)

# 이어받으면 장치가 맡을 적인가. 그런 적을 두고 VEIL 이 피해 가라고 따로 말하지 않는다.
func covers(e: Enemy) -> bool:
	for d in devices:
		if d.has_method("covers") and d.call("covers", e):
			return true
	return false

# 화면 위에서 줄을 타고 내려온다. 맨땅에 갑자기 서지 않는다.
func _drop(c: Array, gate: bool = false) -> void:
	if not await rest(float(c[3])) or quiet():
		return
	var tries: int = 18
	while tries > 0 and _carried((c[1] as Vector2).x):      # 벨트에 실려 오던 적이 줄 밑을 지나간 다음에 내려온다
		tries -= 1
		if not await rest(0.1) or quiet():
			return
	var top: float = CutWire.TOP
	if host._camera_mode == "VERTICAL":
		top += (host.get_viewport().get_canvas_transform().affine_inverse() * Vector2.ZERO).y
	var man: Enemy = put(str(c[0]), host.waves.free_landing(Vector2((c[1] as Vector2).x, top), CutWire.SLOW), c[2])
	if gate:
		host.mid_gate.join(man)
	CutWire.of(host, man, top)

func _carried(x: float) -> bool:
	return host._map_data.has("conveyors") and foes().any(func(e: Enemy) -> bool: return not e.behavior.flies and absf(e.velocity.x) <= 1.0 and absf(e.global_position.x - x) < 150.0)

# ─── 말 ───
# 다른 말과 한 줄에 서서 차례를 기다린다(StageSubtitles). words 는 [이름, 말, 초] 이다.
# 장치의 규칙은 한 번 들으면 다음 판에서도 되풀이하지 않는다. how 에 "once" 를 적으면 한 판에 한 번, "again" 을 적으면 맡길 때마다 한다.

func _tell(words: Array, about: Variant, how: Dictionary = {}) -> void:
	if words.size() < 3:
		return
	var key: String = str(words[0])
	var secs: float = float(words[2])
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
	host.subtitles.tell(str(words[1]), secs, about, rule)

# 배전함을 쏘라는 말. 다른 말에 밀린 사이에 이미 끊었거나 말할 때가 지났으면 거둔다.
# 같은 말을 단 배전함을 이 방에서 스스로 끊어 본 사람에게도 하지 않는다. 우연히 끊었을 수도 있어서 배운 것으로 적지는 않는다. 다른 방에서는 한 번 말해 준다.
func _hint(d: Node2D, b: CutBox) -> void:
	_tell((_of[b] as Dictionary).get("hint", []), b, {"over": func() -> bool:
		return b.done or _tried.has(_lesson(b)) or (_cued.has(d) and not d.call("cue"))})

# 배전함의 hint 이름. 없으면 빈 글이다.
func _lesson(b: CutBox) -> String:
	var words: Array = (_of.get(b, {}) as Dictionary).get("hint", [])
	return "" if words.is_empty() else str(words[0])

func speaking() -> bool:
	return host.subtitles.wait_left(false) > 0.0

# 옛 VEIL 이 말한다(CutGhost). 그동안 VEIL 의 얼굴은 비켜 있는다. begun 은 자막이 뜨는 순간에 부른다.
func speak_for(words: Array, begun: Callable) -> void:
	_tell(words, null, {"again": true, "first": true, "who": "rival", "wait": 4.0, "then": func() -> void:
		begun.call()
		_other = float(words[2]) + 0.5})

func saying(key: String) -> bool:
	return _saying == key and _t < _until

func points_at(b: CutBox) -> bool:
	return _lesson(b) != "" and saying(_lesson(b))

# 무너지는 방에서는 경비가 요원과 같은 쪽으로 달아난다. way 는 출구가 있는 쪽, near 는 달아나기 시작하는 거리다.
func flee(way: int, near: float) -> void:
	for e in foes():
		if e.flees:
			out_by_door(e)
		elif (e.global_position.x - agent().global_position.x) * float(way) < near:
			e.flees = true
			e.dir = way

# 달아나던 경비가 출구의 문으로 뛰어 들어간다. 옆모습 그대로 문 앞을 비스듬히 가로질러 문설주 뒤로 사라진다.
# 요원을 옆모습으로 내보낼 때와 같은 길이다(ExitWalk._run_by). 문 앞에서 그냥 지우면 눈앞에서 없어진다(2027-01-01 사용자).
func out_by_door(e: Enemy) -> void:
	var way: float = float(e.dir)
	var mid: float = host._goal_pos.x
	var by: float = (e.global_position.x - mid) * way            # 문 가운데를 지난 만큼
	if by < -ExitSteps.HALF - 34.0 or not (e.visual is ActorRig):
		return
	var back: float = BakedRoom.recess()
	var deep: float = (ExitWalk.SHALLOW + back) * smoothstep(-ExitSteps.HALF - 34.0, 0.0, by)
	var eye: Vector2 = Depth.eye(e)
	var hole: Vector2 = Depth.gap(mid - ExitSteps.HALF, mid + ExitSteps.HALF, ExitSteps.FRONT + back, ExitSteps.REAR + back, eye)
	# 문설주에 다 가려지면 없앤다. 그대로 두면 벽에 부딪힌 로봇이 뛰어오르려고 뿜는 불꽃이 문 옆으로 비친다.
	var past: float = (Depth.seen(e.global_position, deep, eye).x - (hole.y if way > 0.0 else hole.x)) * way
	if past > 20.0 or by > ExitSteps.HALF + 44.0:
		e.queue_free()
		return
	e.z_index = 1                # 되짚어 나가는 방의 문은 경비보다 나중에 그려진다. 문 앞을 지나는 몸이 문에 덮이지 않게 한다
	(e.visual as ActorRig).go_in(deep, Vector2(Player.OPEN.x, hole.y) if way > 0.0 else Vector2(hole.x, Player.OPEN.y))

# 뜯긴 함이 떨어질 바닥. 위아래로 난 방에서는 바로 밑의 발판이다.
func ground_under(at: Vector2) -> float:
	var q := PhysicsRayQueryParameters2D.create(at, at + Vector2(0.0, 1400.0), 1)
	var hit: Dictionary = host.get_world_2d().direct_space_state.intersect_ray(q)
	return host.GROUND_Y if hit.is_empty() else float((hit["position"] as Vector2).y)
