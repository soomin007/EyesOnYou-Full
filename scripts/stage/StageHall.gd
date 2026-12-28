class_name StageHall
extends StageModule

# 방을 맡는 대본이 Stage 에 끼어드는 자리. 보통 방에서는 아무 일도 하지 않는다. 맡는 방은 넷이다.
#   시험판의 방(on)              play 에 적힌 대본이 맡는다. 시험판마다 제 것으로 바꾸고, 나갈 때 돌려놓는다
#   방 전체가 한 장면인 본편의 방    방 자료의 "hall" 에 대본의 경로를 적는다
#   배전함이 있는 본편의 방        방 자료의 "boxes" 에 배전함과 장치를 적는다. ROOM 이 그것을 세운다
#   맡긴 장치가 돕는 방            방 자료의 "held" 에 장치의 자리를 적는다. 이것도 ROOM 이 세운다
# 대본을 이름으로 부르지 않는다. 부르면 그 스크립트가 모두 Stage 와 한 묶음이 되어, 스테이지에 처음 들어갈 때마다
# 함께 읽히느라 화면이 더 멈춘다(tools/load_order.py).

const PLAY: String = "res://scripts/decoy/DecoyStage.gd"
const ROOM: String = "res://scripts/cut/CutRoom.gd"

static var on: bool = false          # 시험판의 방인가
static var play: String = PLAY       # 어느 시험판이 방을 맡는가
static var song: String = ""         # 방을 옮겨도 이어지는 곡(BgmPlayer 의 이름). 비어 있으면 방마다 제 곡을 쓴다

static func of(stage: Stage) -> StageHall:
	var who: String = play if on else keeper(MapData.get_layout(GameState.current_route_id))
	return StageHall.new(stage) if who == "" else (load(who) as GDScript).new(stage)

# 본편의 방을 맡을 대본. 없으면 빈 글자다.
static func keeper(room: Dictionary) -> String:
	if room.has("hall"):
		return str(room["hall"])
	return ROOM if room.has("boxes") or room.has("held") or room.has("ours") else ""

# 보스를 세운다(StageWaves). 이 방을 맡았으면 참을 준다. 아래도 같다.
func place() -> bool:
	return false

# 요원과 카메라와 화면 표시가 다 선 뒤에 부른다(Stage._ready).
func open_room() -> bool:
	return false

func tick(_delta: float) -> void:
	pass

# 방에 들어서며 하는 말(RouteData 의 entry_comment)을 지금 해도 되는가. 쓰러졌다가 그 자리에서 다시 할 때는 하지 않는다(StageVeilBeats).
func greets() -> bool:
	return true

# 지금은 손을 멈출 수 없는 때인가. 달리는 열차 위 같은 자리이다. 그동안은 레벨이 올라도 고르는 창을 띄우지 않는다(Stage).
func busy() -> bool:
	return false

# 이 적은 방의 장치가 맡을 수 있는가. 그러면 VEIL 이 피해 가라고 말하지 않는다(StageVeilBeats).
func covers(_e: Enemy) -> bool:
	return false

# 요원이 쓰러졌다(StageDeath).
func fall() -> bool:
	return false

# 요원이 출구에 닿았다(StageClear). 참이면 본편의 클리어로 이어지지 않는다.
func finish() -> bool:
	return false

# 문이 아닌 데로 나가는 방에서 요원을 걸려 보내는 것(StageClear). 없으면 출구의 문으로 들어간다.
func walk_out() -> ExitWalk:
	return null

# 요원이 문으로 들어간 다음, 화면이 어두워지기 전에 마저 들려줄 말이 있으면 여기에서 기다린다. 그사이에 방이 없어졌으면 거짓을 준다.
func last_words() -> bool:
	return true
