class_name StageDecoy
extends StageModule

# 시험판이 Stage 에 끼어드는 자리. 본편의 방에서는 아무 일도 하지 않는다. 처음에는 불 꺼진 격납고의 보스 시험판이 썼다.
# 시험판의 진행은 이것을 물려받은 scripts/decoy/DecoyStage.gd 가 맡고, 시험판을 열었을 때만 읽어 들인다.
# 그쪽을 이름으로 부르지 않는다. 부르면 시험판의 스크립트가 모두 Stage 와 한 묶음이 되어, 본편의 스테이지에 처음 들어갈 때마다
# 함께 읽히느라 화면이 더 멈춘다(tools/load_order.py).

const PLAY: String = "res://scripts/decoy/DecoyStage.gd"

static var on: bool = false          # 시험판의 방인가. DecoyTrial 이 켜고 끈다
static var play: String = PLAY       # 어느 시험판이 방을 맡는가. 다른 시험판(scripts/aim, scripts/drill)이 제 것으로 바꾸고, 나갈 때 돌려놓는다
static var song: String = ""         # 방을 옮겨도 이어지는 곡(BgmPlayer 의 이름). 비어 있으면 방마다 제 곡을 쓴다

static func of(stage: Stage) -> StageDecoy:
	return (load(play) as GDScript).new(stage) if on else StageDecoy.new(stage)

# 보스를 세운다(StageWaves). 이 방을 맡았으면 참을 준다. 아래도 같다.
func place() -> bool:
	return false

# 요원과 카메라와 화면 표시가 다 선 뒤에 부른다(Stage._ready).
func open_room() -> bool:
	return false

func tick(_delta: float) -> void:
	pass

# 요원이 쓰러졌다(StageDeath).
func fall() -> bool:
	return false

# 요원이 출구에 닿았다(StageClear). 참이면 본편의 클리어로 이어지지 않는다.
func finish() -> bool:
	return false
