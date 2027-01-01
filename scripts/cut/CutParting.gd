class_name CutParting
extends CutAway

# 드라이브를 두고 나온 판의 마지막 방. 맨 처음의 방인 외곽 진입로를 거꾸로 걸어 나간다(scripts/maps/MapsEscape.gd 의 _leave_alley).
# VEIL 은 드라이브와 함께 시설에 남고, 신호는 이 골목까지만 닿는다. 멀어질수록 바이저에 띄운 표시가 하나씩 꺼지고, 되돌아가면 거꾸로 켜진다(StageHud.weaken).
# 마지막 말은 게임에서 맨 처음에 들은 말이다. 그 말이 떠 있는 채로 연결이 끊기고, 그다음부터 엔딩이 끝날 때까지 VEIL 은 요원에게 말하지 않는다.
# 연결을 끊는 것은 시간이 아니라 요원의 걸음이다. 서 있으면 아무 일도 일어나지 않는다.
# 전에는 열차와 골목과 검은 화면과 엔딩 화면에서 네 번 인사했다. 끊긴다던 연결이 계속 이어져서 이상하다는 지적을 받고 여기 한 번으로 모았다(2027-01-01).

const STRONG: float = 4300.0      # 여기까지는 신호가 또렷하다
const CALL: float = 1060.0        # 여기를 지나면 마지막으로 부른다
const LOST: float = 640.0         # 여기를 지나면 끊긴다. 맨 처음 화면의 가운데라서 카메라도 여기에서 요원을 따라가지 않고 멈춘다
const HEARD: float = 1.5          # 마지막 말은 적어도 이만큼 떠 있다가 끊긴다
const AGAIN: float = 1500.0       # 여기까지 되돌아오면 신호가 다시 잡힌다
const EMPTY: float = 1.8          # 요원이 나간 뒤에 아무도 없는 골목을 보여 주는 시간
const QUIET: Vector2 = Vector2(3400.0, 900.0)      # 음악이 잦아들기 시작하는 자리와 다 사라지는 자리

const MET: Array = ["처음에 이 길로 들어오셨죠. 제 신호는 저 끝까지만 닿아요.", 3.6]
const ELSEWHERE: Array = ["이 길만 지나면 바깥이에요. 제 신호는 저 끝까지만 닿아요.", 3.6]      # 처음에 외곽 옥상으로 들어온 판. 이 방을 처음 보는 사람이다
const STAY: Array = ["저는 정리할 게 좀 남아서요. 먼저 들어가세요, 요원.", 3.6]                 # 시설이 VEIL 의 손에 남은 판
const BLANK: Array = ["이유 적는 칸은 비워 뒀습니다. 조심히 들어가세요, 요원.", 3.8]            # 장치를 더 많이 끊은 판. 열차에서 물은 것에 이어진다
const RECORD: Array = ["저도 기록을 남겼어요. 결과, 요원 생존.", 3.4]                           # 기록실에서 앞의 두 VEIL 이 남긴 기록을 본 판에서 인사에 앞서 한다
const CALLING: Array = ["들리세요, 요원?", 4.5]
const RETURNED: Array = ["연결됐습니다. ...두고 가신 거 있으세요?", 3.6]

enum { LINKED, CUT }

var part: int = LINKED
var _lines: Array = []            # 앞으로 할 말 [요원이 이 x 보다 왼쪽으로 가면, 말, 초]
var _called: float = -1.0         # 마지막 말이 뜨고 흐른 시간. 뜨기 전에는 음수다
var _lit: float = 1.0             # VEIL 의 얼굴의 밝기. 끊기면 꺼지고 되돌아가면 켜진다

func open_room() -> bool:
	var out: bool = super()
	var came: bool = not GameState.route_history.is_empty() and str(GameState.route_history[0]) == "route_back_alley"
	_lines = [[4700.0] + (MET if came else ELSEWHERE), [2500.0] + (STAY if GameState.facility_kept() else BLANK), [CALL] + CALLING]
	if GameState.truth_seen:
		_lines.insert(1, [3600.0] + RECORD)
	host.backdrop.fade_from = QUIET.x
	host.backdrop.fade_to = QUIET.y
	return out

func run(delta: float) -> void:
	super(delta)
	_go_on(delta)
	if _called >= 0.0 and agent().global_position.x > AGAIN:
		_back()

func run_out(delta: float) -> void:
	_go_on(delta)

func _go_on(delta: float) -> void:
	var x: float = agent().global_position.x
	while not _lines.is_empty() and x < float(_lines[0][0]):
		var one: Array = _lines.pop_front()
		var how: Dictionary = {"wait": 30.0}
		if _lines.is_empty():
			how["then"] = func() -> void: _called = 0.0
		host.subtitles.tell(str(one[1]), float(one[2]), null, how)
	if _called >= 0.0:
		_called += delta
	if part == LINKED and x < LOST and _called >= HEARD:
		_cut()
	_lit = move_toward(_lit, 1.0 if part == LINKED else 0.0, delta / (0.5 if part == LINKED else 0.18))
	var far: float = clampf((STRONG - x) / (STRONG - LOST), 0.0, 1.0)
	host.hud.weaken(far, _lit)
	var sight: VeilSight = host.veil_beats._veil_sight
	sight.rim = (1.0 - smoothstep(0.0, 0.92, far)) * _lit
	sight.away = 0.6 * smoothstep(0.62, 1.0, far) * _lit
	agent().tread = 5.0 * smoothstep(0.3, 1.0, far)      # 음악이 잦아드는 만큼 발소리가 앞으로 나온다

# 말이 끝나기 전에 끊긴다. 말이 뜰 때마다 나던 소리를 낮게 한 번 더 내고, 그 뒤로는 발소리뿐이다.
func _cut() -> void:
	part = CUT
	host.subtitles.hush()
	SfxPlayer.play("veil_subtitle_in", -5.0, 0.62)

# 되돌아오면 신호가 다시 잡힌다. 끊겼다가 돌아온 사람에게는 한 번 묻는다. 몇 번을 오가든 골목을 나갈 때 마지막으로 듣는 말은 같다.
func _back() -> void:
	if part == CUT:
		part = LINKED
		host.subtitles.tell(str(RETURNED[0]), float(RETURNED[1]), null, {"once": "parting_back"})
	_called = -1.0
	_lines = [[CALL] + CALLING]

# 말을 다 듣기 전에 골목을 뛰어나간 사람도 마지막 말과 끊기는 순간은 본다. 그다음 아무도 없는 골목을 잠시 보여 준다.
func last_words() -> bool:
	var left: float = EMPTY
	var most: float = 16.0
	while left > 0.0 and most > 0.0:
		await host.get_tree().physics_frame
		if not host.is_inside_tree():
			return false
		var dt: float = host.get_physics_process_delta_time()
		most -= dt
		left -= dt if part == CUT else 0.0
	return true
