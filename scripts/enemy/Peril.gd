class_name Peril
extends RefCounted

# 장치가 지금 치고 있거나 곧 칠 바닥. 장치가 매 틱 그 자리를 알리고(mark), 걷는 적이 발을 내딛기 전에 묻는다(Enemy.walk).
#
# 전에는 장치가 밑에 선 경비까지 쳤고, 화물 추는 경비를 보고도 떨어졌다. 옛 VEIL 이 제 경비를 아끼지 않는다는 뜻이었는데,
# 하는 사람에게는 들어서자마자 적이 저절로 죽는 방으로만 보였다(2026-12-27). 열차도 2026-08-22 에 같은 지적을 받고
# 경비가 미리 몸을 피하게 고쳤다. 그래서 모든 장치에 같은 규칙을 둔다.
#
#   옛 VEIL 의 장치       경비는 예고를 알아듣고 비켜서고, 멎을 때까지 그 자리에 들어서지 않는다.
#   VEIL 이 이어받은 장치  경비는 빛이 바뀐 장치를 경계해 그 앞에서 멈춘다(soft). 오래는 못 참고 뛰어든다(PATIENCE).
#
# 이미 시작한 돌진은 멈추지 못하므로 요원이 꾀어 들일 수 있다. "견습 요원"의 적은 이어받은 장치를 경계하지 않는다.
# 여럿이 같은 자리 앞에서 멈추면 한 줄로 선다(ROOM). 모두 끝에 바짝 서면 두 몸이 하나로 겹쳐 보인다.

const FRESH: int = 2                 # 이만한 틱 안에 알린 자리만 남아 있는 것으로 친다. 장치가 사라지면 저절로 지워진다
const LEVEL: float = 24.0            # 바닥에서 위아래로 이만큼 안에 있는 적에게만 뜻이 있다
const PATIENCE: float = 1.8          # 이어받은 장치 앞에서 기다리는 시간. 태어난 순서대로 조금씩 다르다
const BOLD: float = 2.4              # 뛰어들기로 한 다음 망설이지 않는 시간
const HURRY: float = 175.0           # 비켜서는 걸음
const ROOM: float = 30.0             # 줄을 선 적 사이의 거리
const QUEUE: float = 110.0           # 칠 자리의 끝에서 이만큼 안에 있는 적들만 줄을 선다

static var spots: Dictionary = {}    # 장치의 번호 → [왼쪽, 오른쪽, 바닥, 이어받은 장치인가, 알린 틱]

static func mark(by: Object, lo: float, hi: float, floor_y: float, soft: bool = false) -> void:
	spots[by.get_instance_id()] = [lo, hi, floor_y, soft, Engine.get_physics_frames()]

# 이 적이 지금 신경 쓸 자리인가.
static func _counts(s: Array, e: Enemy) -> bool:
	if Engine.get_physics_frames() - int(s[4]) > FRESH or absf(e.global_position.y - float(s[2])) > LEVEL:
		return false
	return not s[3] or (e.wary >= 0.0 and not GameState.story_mode)

# 장치가 칠 자리에 들어 있으면 벗어나는 쪽(-1, 1). 아니면 0이다.
static func way_out(e: Enemy) -> int:
	for s: Array in spots.values():
		var x: float = e.global_position.x
		if x <= float(s[0]) or x >= float(s[1]) or not _counts(s, e):
			continue
		var way: int = -1 if x - float(s[0]) < float(s[1]) - x else 1
		for to: int in [way, -way]:
			if _open(e, to):
				return to
	return _give_room(e)

static func _open(e: Enemy, to: int) -> bool:
	return e.has_ground_ahead(to) and not (e.is_on_wall() and e.get_wall_normal().x * float(to) < 0.0)

# 칠 자리의 끝에 먼저 선 적과 너무 붙어 있으면 물러서는 쪽(-1, 1). 아니면 0이다.
static func _give_room(e: Enemy) -> int:
	if not e.is_on_floor():
		return 0
	for s: Array in spots.values():
		if not _counts(s, e):
			continue
		for way: int in [1, -1]:
			var gap: float = (float(s[0] if way > 0 else s[1]) - e.global_position.x) * float(way)
			if gap > -0.5 and gap < QUEUE and gap < _slot(e, gap, float(s[0] if way > 0 else s[1]), way) - 1.0 and _open(e, -way):
				return -way
	return 0

# 칠 자리의 끝(edge)에서 얼마나 떨어져 서야 하는가. e 보다 끝에 가까이 선 적들을 끝에서부터 세어 처음으로 비는 자리다.
static func _slot(e: Enemy, gap: float, edge: float, way: int) -> float:
	var before: Array[float] = []
	for node in e.get_tree().get_nodes_in_group("enemy"):
		var o := node as Enemy
		if o == null or o == e or o.dead or o.behavior.flies or absf(o.velocity.x) > 1.0 or absf(o.global_position.y - e.global_position.y) > LEVEL:
			continue
		var his: float = (edge - o.global_position.x) * float(way)
		if his > -2.0 and (his < gap - 0.5 or (his < gap + 0.5 and o.get_index() < e.get_index())):
			before.append(his)
	before.sort()
	var at: float = 0.0
	for his: float in before:
		if his < at + ROOM:
			at = his + ROOM
	return at

# way 쪽으로 far 만큼 달려들면 곧 칠 자리를 지나는가. 그러면 달려들기를 시작하지 않는다. 이어받은 장치는 여기서 보지 않으므로 꾀어 들일 수 있다.
static func bars(e: Enemy, way: int, far: float) -> bool:
	for s: Array in spots.values():
		var edge: float = float(s[0]) if way > 0 else float(s[1])
		var ahead: float = (edge - e.global_position.x) * float(way)
		if not s[3] and ahead > -2.0 and ahead < far and _counts(s, e):
			return true
	return false

# 이 빠르기로 한 틱 걸으면 칠 자리에 들어서는가. 그러면 그 앞에 세운다.
static func hold(e: Enemy, vx: float, delta: float) -> float:
	e.balked = 0
	e.wary = minf(0.0, e.wary + delta) if e.wary < 0.0 else e.wary
	if is_zero_approx(vx) or spots.is_empty():
		return vx
	var x: float = e.global_position.x
	for s: Array in spots.values():
		var edge: float = float(s[0]) if vx > 0.0 else float(s[1])
		var gap: float = (edge - x) * signf(vx)
		if gap < -0.5 or gap > QUEUE or not _counts(s, e) or gap - _slot(e, gap, edge, 1 if vx > 0.0 else -1) > absf(vx) * delta:
			continue
		e.balked = 1 if vx > 0.0 else -1
		if s[3]:
			e.wary += delta
			if e.wary > PATIENCE + 0.3 * float(e.get_index() % 4):
				e.wary = -BOLD
				return vx
		return 0.0
	return vx
