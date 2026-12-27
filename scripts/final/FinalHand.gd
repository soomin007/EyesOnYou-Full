class_name FinalHand
extends AnimatableBody2D

# 옛 VEIL 의 손 하나. 원점은 손바닥 아래의 한가운데라, 바닥을 짚었을 때 원점의 y 가 그 바닥의 높이다.
# back 은 요원의 줄에서 뒤로 물러난 깊이다. 뒤에 있는 손은 총알이 지나가고, 줄에 나온 손은 언제나 맞는다.
# 바닥을 짚은 손은 단단하다. 손등에 올라설 수 있고, 손이 올라갈 때 함께 올라간다.
#
#   내려치기  CHASE 따라다닌다 → LOCK 멈췄다가 떨어진다 → PLANT 짚고 있다 → LIFT 올라간다
#   쓸기     WIND 한쪽 끝에서 모은다 → SWEEP 바닥을 가로지른다
#   실 튕기기  SPAN 흐린 줄을 건다 → 탄다
#   장치     TUG 실을 당긴다 → HOLD 쥐고 있다. 매듭이 끊기면 REACH 되찾으러 뻗는다 → GRIP 쥔다 → STRUCK 장치에 맞는다 → BROKEN
#            포탑의 매듭이 끊기면 FLEE 달아나다가 맞는다. 요원이 앞에서 끊은 장치이면 FLING 쥔 케이블을 휘둘러 플러그를 도로 던져 꽂고, 그 케이블을 타고 온 전기에 탄다

#   몸짓      OPEN 손바닥을 펴 보인다, 첫인사다      COVER 금이 간 얼굴을 가린다

enum Act { HOVER, TUG, HOLD, CHASE, LOCK, PLANT, LIFT, WIND, SWEEP, SPAN, REACH, GRIP, STRUCK, BROKEN, MEND, AWAY, OPEN, COVER, DROP, FLEE, FLING }

const WIDE: float = 110.0
const TALL: float = 64.0
const DEEP: float = 150.0                # 물러난 팔이 있는 깊이의 어림. 팔마다 다른 깊이는 LANE 이 정한다
const HOME: Vector2 = Vector2(250.0, 318.0)      # 방의 가운데에서 벌어진 만큼, 높이
const LIMP: Vector2 = Vector2(232.0, 268.0)      # 부러져 매달린 자리. 집게는 여기서 CraneArm.LIMP 만큼 아래로 늘어진다

const TUG_T: float = 0.5
const CHASE_T: float = 0.6
const LOCK_T: Array[float] = [0.60, 0.50]        # 장마다 멈춘 손이 바닥에 닿기까지. 사람이 보고 비킬 수 있는 시간이다(반응 0.26초에 걸어서 0.2초)
const FALL_T: float = 0.14               # 그 끝에 실제로 떨어지는 시간
const OVER: float = 230.0                # 내려치기 전에 떠 있는 높이
const LIFT_T: float = 0.35
const PATIENT: float = 1.8               # 이만큼 더 따라다녀도 치지 못하면 그만둔다
const STALL: float = 4.0                 # 예고를 시작할 자리에 이만큼 가지 못하면 하던 일을 그만둔다
const STANDOFF: float = 5.0              # 플러그를 집으러 가는 팔이 다른 팔이 비키기를 기다리는 가장 긴 시간. 서로 기다리다가 싸움이 멎는 일이 없게 한다
const WIND_T: float = 0.7
const RUN: float = 900.0
const SWEEP_TALL: float = 70.0
const DIM_T: float = 0.65                # 실이 흐리게 보이는 시간
const BURN_T: float = 0.3
const SETTLE_T: float = 0.35             # 실을 걸 자리로 가는 시간
const MEND_T: float = 0.8
const FLING_T: float = 1.15              # 뽑힌 플러그를 뒤로 끌어 올렸다가 도로 던지기까지

# 무거운 기계라 빠르기와, 빠르기가 붙고 줄어드는 정도에 한계가 있다. 대차가 레일을 먼저 미끄러지고 집게는 그 밑에서 끌려간다.
const HAUL: float = 860.0                # 집게가 옮겨 가는 빠르기의 한계
const PUSH: float = 4200.0
const CART: float = 1120.0               # 대차의 한계. 집게보다 빨라서 늘 앞서 간다
const CART_PUSH: float = 5600.0
const SLACK_T: float = 0.15              # 새 일을 시작할 때 집게가 대차보다 늦게 끌려 나오는 시간
const COAST: float = 0.08                # 멈추라는 말을 들은 집게가 구르던 힘으로 더 가는 시간
const HIGHEST: float = 150.0             # 집게의 밑면은 이보다 높이 올라가지 않는다. 더 오르면 손목이 레일보다 높아진다
const SPREAD: float = 262.0              # 어깨에서 손목까지 벌어질 수 있는 거리. 팔을 다 편 길이(CraneArm.FAR)보다 조금 짧게 잡는다

# 깊이의 길. 오갈 때는 발판의 뒤로 물러나 다니고, 일할 자리의 앞이 비어 있을 때만 요원의 줄로 나온다.
const SHELF: float = 66.0                # 이보다 물러나 있으면 집게가 발판과 기둥의 뒤에 있다. 그림의 앞뒤 차례도 여기서 바뀐다
const LANE: Array[float] = [92.0, 166.0] # 왼팔과 오른팔이 오가는 깊이. 집게의 두께보다 멀리 떨어져 있어 두 팔이 엇갈려 지나간다
const NEAR: float = 130.0                # 갈 자리에 이만큼 가까워지면 앞으로 나오기 시작한다
const GAP: float = 14.0                  # 앞줄에 함께 나온 두 집게 사이의 틈
const THICK: float = 65.0                # 집게의 두께
const JUMP: float = 19.0                 # 옮겨 가던 힘에 몸짓이 겹쳐도 한 틱에 이보다 멀리 가지 않는다
const PLUG: Vector2 = Vector2(36.0, -20.0)      # 집은 플러그의 목. 가로는 바깥이 양수다
const PICK_T: float = 0.14               # 갈고리가 플러그를 물기까지
const LINTEL: float = 265.0              # 발판의 뒤로 다닐 때 집게의 밑면은 이보다 낮다. 더 높으면 팔을 다 접어야 해서 어깨에 걸린다
const TUNNEL: float = FinalStage.LOW + TALL      # 집게의 밑면이 이보다 낮아야 양 끝의 터널에 들어간다. 그 위는 벽이다

var stage: FinalStage = null
var boss: FinalBoss = null
var way: int = -1                        # -1 은 왼손, 1 은 오른손
var act: int = Act.HOVER
var t: float = 0.0
var back: float = DEEP
var broken: bool = false
var flinch: float = 0.0                  # 맞은 떨림(0~1)
var work: FinalWork = null               # 실로 쥐고 있는 장치
var spot: Vector2 = Vector2.ZERO         # 내려칠 자리
var stay: float = 1.0                    # 짚고 있는 시간
var line: Vector3 = Vector3.ZERO         # 실로 칠 줄. 왼쪽 끝, 오른쪽 끝, 높이
var run: int = 1                         # 쓸 때 가로지르는 쪽
var leads: bool = false                  # 두 손이 함께 실을 걸 때 줄을 맡은 쪽
var burnt: bool = false
var rang: bool = false                   # 케이블을 당기는 소리를 이미 냈는가
var _from: Vector2 = Vector2.ZERO
var _struck: bool = false
var _aim: Vector2 = Vector2.ZERO         # 내려치기 전에 떠 있으려는 자리
var _sunk: float = 1.0                   # 되찾으려는 집게가 기다리는 높이(0)에서 플러그(1)까지 내려간 정도
var _box: CollisionShape2D = null
var _vel: Vector2 = Vector2.ZERO
var goal: Vector2 = Vector2.ZERO         # 집게가 가려는 자리. 대차가 이것을 읽고 먼저 간다
var cart: Vector2 = Vector2.ZERO         # 대차가 레일에 있는 자리와 빠르기
var bend: float = -1.0                   # 팔꿈치가 향하는 쪽
var order: int = 0                       # 몇 번째로 받은 일인가. 재는 봇이 같은 일을 알아본다
var late: bool = false                   # 멀리서 오느라 예고를 아직 시작하지 못했다. 그동안 예고의 시계도 싸움의 박자도 멈춰 있다
var _stall: float = 0.0                  # 그렇게 늦어진 시간
var _seat: Vector2 = Vector2.ZERO        # 몸짓을 뺀 집게의 자리
var _off: Vector2 = Vector2.ZERO         # 잡아채기나 떨림처럼 그 자리에 더하는 몸짓
var _pace: Vector2 = Vector2.ZERO        # 집게가 옮겨 가는 빠르기
var _rush: float = 1.0                   # 서두르는 정도
var _there: bool = false                 # 제자리에 닿았다
var _turn_no: int = 0                    # 두 팔 가운데 누가 먼저 일을 받았는가
static var _turns: int = 0
var arm: CraneArm = null                 # 그림. 정비 팔이 집게의 자리를 따라온다. 그림이 오지 않았으면 네모로 그린다

static func of(s: FinalStage, b: FinalBoss, which: int) -> FinalHand:
	var h := FinalHand.new()
	h.stage = s
	h.boss = b
	h.way = which
	h.sync_to_physics = false
	h.collision_layer = 0
	h.collision_mask = 0
	h._box = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(WIDE, TALL)
	h._box.shape = r
	h._box.position = Vector2(0.0, -TALL * 0.5)
	h.add_child(h._box)
	h.back = h.lane()
	h.global_position = h.home()
	h.z_index = 1
	return h

# 쉬는 자리. 요원이 있는 쪽으로 조금 기울고, 다른 팔이 곁에서 일하면 비켜 준다.
func home() -> Vector2:
	var u: float = stage.clock() * 1.1 + float(way)
	return Vector2(_aside(640.0 + HOME.x * float(way) + clampf((stage.feet().x - 640.0) * 0.3, -110.0, 110.0)) + 14.0 * sin(u), HOME.y + 10.0 * sin(u * 1.7))

func other() -> FinalHand:
	return boss.hands[0 if way > 0 else 1] if boss.hands.size() > 1 else self

func lane() -> float:
	return LANE[0 if way < 0 else 1]

# 집게가 발판보다 앞으로, 요원의 줄에 나와 있는가.
func fore() -> bool:
	return visible and back < SHELF

# 앞줄에 나와 있거나, 나보다 먼저 일을 받고 나오는 중인 팔인가.
func _ahead_of(h: FinalHand) -> bool:
	return self != h and (fore() or (act in [Act.CHASE, Act.SPAN, Act.WIND, Act.REACH] and _turn_no < h._turn_no))

# 앞으로 나오느라 제 깊이를 벗어났는가.
func _leaning() -> bool:
	return visible and back < lane() - 4.0

# 집게가 mid 에 있을 때 다른 집게가 그 왼쪽이나 오른쪽에 설 수 있는 가장 가까운 자리. 팔꿈치가 나온 쪽은 더 멀다.
func _taken(mid: float) -> Vector2:
	return Vector2(mid - (150.0 if bend < 0.0 else 134.0), mid + (150.0 if bend > 0.0 else 134.0))

# 쉬는 팔은 앞줄에서 일하거나 일하러 가는 다른 팔의 폭에서 비켜선다.
func _aside(x: float) -> float:
	var o: FinalHand = other()
	if o == self or o.act in [Act.WIND, Act.SWEEP] or not (o._leaning() or o.act in [Act.CHASE, Act.SPAN, Act.REACH]):
		return x
	return _beyond(x, o._taken(o.global_position.x if o._leaning() else o.goal.x))

# x 로 가려는 집게가 r 의 폭에 들어서지 않으려면 설 자리. 지금 선 쪽에 머물고 건너가지 않는다. 벽과 그 팔 사이에 설 자리가 없을 때만 반대쪽으로 나간다.
func _beyond(x: float, r: Vector2) -> float:
	var mid: float = (r.x + r.y) * 0.5
	var far: float = WIDE + GAP + 8.0         # r 의 가운데는 팔꿈치 때문에 집게의 자리와 8px 다르다. 그만큼 모자란 자리에 서면 두 팔이 서로 비키기를 기다린다
	var left: bool = _seat.x < mid
	if absf(_seat.x - mid) < far:
		left = (left or mid + far > 1184.0) and mid - far >= 96.0
	return minf(x, maxf(r.x, minf(_seat.x, 96.0))) if left else maxf(x, minf(r.y, maxf(_seat.x, 1184.0)))

func palm() -> Vector2:
	return global_position + Vector2(0.0, -TALL * 0.5)

# 손바닥이 화면에 보이는 자리. 물러난 팔은 제자리보다 방의 가운데로 모여 보인다.
func seen() -> Vector2:
	return Depth.seen(palm(), back, FinalRing.EYE)

# 바깥쪽 갈고리에 문 플러그의 목이 있는 자리
func plug() -> Vector2:
	return global_position + Vector2(PLUG.x * float(way), PLUG.y)

func body() -> Rect2:
	var tall: float = SWEEP_TALL if act in [Act.WIND, Act.SWEEP] else TALL
	return Rect2(global_position.x - WIDE * 0.5, global_position.y - tall, WIDE, tall)

# 새 일을 시킬 수 있는가. 바닥을 쓸고 방의 저편까지 간 집게는 제자리 가까이 돌아온 다음에 새 일을 받는다.
func idle() -> bool:
	return act == Act.HOVER and not broken and not fore() and absf(global_position.x - home().x) < 330.0

# 예고를 시작할 자리에 닿기까지 남은 시간의 어림. 재는 봇이 읽는다.
func coming() -> float:
	return 0.0 if _there else maxf(_seat.distance_to(goal) / HAUL, back / 480.0)

# 차례표의 낱말 what 을 지금 시키면 예고의 시계보다 얼마나 늦게 제자리에 닿을지의 어림
func lag(what: String) -> float:
	var to: float = 640.0 + 560.0 * float(way)      # 줄을 걸거나 바닥을 쓸 때는 방의 끝까지 간다
	var secs: float = SETTLE_T
	if what in ["slam", "pair"] and stage.can_drop():
		to = stage.feet().x
		secs = CHASE_T
	return clampf(_takes(absf(to - _seat.x)) + 0.1 - secs, 0.0, 1.0)

func resting() -> bool:
	return act in [Act.HOVER, Act.BROKEN, Act.AWAY]

func _to(next: int) -> void:
	act = next
	t = 0.0
	_from = global_position
	_struck = false
	_there = false
	_seat = global_position
	_off = Vector2.ZERO
	if next in [Act.LOCK, Act.PLANT, Act.LIFT, Act.GRIP]:
		goal = global_position
		_pace = Vector2.ZERO

# 이 집게에 닿으면 다치는 정도(0~1). 예고하는 동안 짙어지고 떨어지거나 달리는 동안 1 이다. 바닥을 짚고 있는 동안은 0 이라 그 위에 올라서도 된다.
# 그림이 이 값을 읽어 집게의 등과 떨어질 자리의 빛을 켠다.
func threat() -> float:
	match act:
		Act.CHASE:
			return 0.35 * clampf(t / CHASE_T, 0.0, 1.0)
		Act.LOCK:
			return lerpf(0.35, 1.0, clampf(t / (lock_t() - FALL_T), 0.0, 1.0))
		Act.WIND:
			return clampf(t / WIND_T, 0.0, 1.0)
		Act.SWEEP:
			return 1.0
		Act.SPAN:
			var k: Vector2 = string_k()
			if burnt:
				return k.y
			return 0.25 * clampf(t / SETTLE_T, 0.0, 1.0) + 0.45 * k.x * clampf((t - SETTLE_T) / DIM_T, 0.0, 1.0)
	return 0.0

# 집게가 선로에 내려와 있거나 곧 내려오는가.
func low() -> bool:
	if act == Act.LOCK:
		return spot.y > FinalTrain.ROOF
	return fore() and global_position.y > FinalTrain.ROOF + 2.0

# ─── 시키는 일 ───

func slam(plant: float) -> void:
	stay = plant
	_take_turn()
	_to(Act.CHASE)
	_aim.x = clampf(stage.feet().x, 96.0, 1184.0)
	_aim.y = maxf(stage.hover_over(_aim.x), HIGHEST)
	goal = _aim
	SfxPlayer.play_at("arm_run", global_position, 0.0, _pitch(_aim, CHASE_T), "boss_windup")      # 팔이 멎는 0.6초(CHASE_T)에 이 소리도 멎고 걸쇠가 물린다

# 바닥을 쓴다. going 은 가로지르는 쪽이다. 요원에게서 먼 끝에서 시작해야 보고 뛸 틈이 있다.
func sweep(going: int) -> void:
	run = going
	_take_turn()
	_to(Act.WIND)
	goal = _end()
	SfxPlayer.play_at("arm_run", global_position, 0.0, 0.88 * _pitch(goal, WIND_T), "boss_windup")     # 방의 끝까지 달린다

func span(to: Vector3, first: bool) -> void:
	line = to
	leads = first
	burnt = false
	rang = false
	_take_turn()
	_to(Act.SPAN)

func _take_turn() -> void:
	order += 1
	_turns += 1
	_turn_no = _turns

func tug(w: FinalWork, hits: int) -> void:
	work = w
	_to(Act.TUG)
	w.pull(self, way, hits)
	SfxPlayer.play_at("thread_tug", global_position, 0.0, 1.0, "boss_windup")

# 장치를 놓았다.
func slack() -> void:
	work = null
	if act in [Act.TUG, Act.HOLD]:
		_to(Act.HOVER)

# 매듭이 끊겼다. 실이 튕겨 돌아오고, 장치를 되찾으러 뻗는다. 포탑이면 겨누어지기 전에 달아난다.
func recoil() -> void:
	_take_turn()
	_to(Act.FLEE if work.aims else (Act.FLING if work.kept else Act.REACH))
	_sunk = 0.0

# 장치에 맞아 부러졌다.
func wreck() -> void:
	broken = true
	work = null
	_to(Act.STRUCK)
	_open(false, false)

func drag(v: Vector2) -> void:
	_vel = v

func mend() -> void:
	broken = false
	_to(Act.MEND)

# 싸움이 멎었다. 하던 일을 놓고 뒤로 물러난다.
func away() -> void:
	work = null
	_open(false, false)
	_to(Act.AWAY)

func back_to_work() -> void:
	broken = false
	_to(Act.HOVER)

# 두 손바닥을 펴 보인다. 첫마디와 함께 하는 인사이고, 이어서 손끝마다 실이 뻗는다.
func welcome() -> void:
	_to(Act.OPEN)

# 금이 간 얼굴을 가린다. 놓으면 back_to_work 로 돌아온다.
func cover() -> void:
	broken = false
	_to(Act.COVER)

# 매달고 있던 실이 끊겨 바닥으로 떨어져 깨진다. 둘째 장의 끝이고, 그 뒤로는 손이 없다.
func let_drop() -> void:
	work = null
	_open(false, false)
	_to(Act.DROP)

# ─── 맞고 딛는 몸 ───

func _open(hit: bool, solid: bool) -> void:
	var want: int = (4 if hit else 0) | (1 if solid else 0)
	if collision_layer != want:
		collision_layer = want
	if hit and not is_in_group("boss_hittable"):
		add_to_group("boss_hittable")
	elif not hit and is_in_group("boss_hittable"):
		remove_from_group("boss_hittable")

func take_damage(amount: int, _from_dir: int = 0) -> void:
	flinch = 1.0
	boss.shot(amount, palm(), false)

# ─── 매 프레임 ───

func _physics_process(delta: float) -> void:
	if stage.falling:
		return
	if global_position.distance_squared_to(_seat + _off) > 1.0:      # 장면이나 재는 도구가 집게를 다른 자리에 놓았다
		_set_down()
	t += delta
	flinch = maxf(0.0, flinch - delta * 6.0)
	late = false
	var was: float = cart.x
	_slide(delta)
	_work(delta)
	_tether(was, delta)
	_stall = _stall + delta if late else 0.0
	if _stall > STALL:                        # 가야 할 자리가 끝내 비지 않는다
		_open(false, false)
		_to(Act.HOVER)

# 대차는 팔이 닿는 데까지만 앞서 가고, 거기서부터는 집게와 함께 간다. was 는 대차가 이번 틱에 움직이기 전의 자리다.
func _tether(was: float, delta: float) -> void:
	var wide: float = reach(global_position.y, back)
	var under: float = wide
	if not act in [Act.SWEEP, Act.WIND]:      # 높이 들린 집게는 덜 처지고, 팔꿈치의 반대쪽으로는 더 덜 처진다. 그쪽으로 많이 처지면 팔꿈치가 집게보다 아래로 내려간다
		var tall: float = global_position.y + CraneArm.WRIST - CraneArm.HIGH
		wide = minf(wide, maxf(70.0, tall * 1.5))
		under = minf(wide, maxf(50.0, tall * 0.45))
	var side: float = bend * 0.5 + 0.5        # 팔꿈치가 왼쪽이면 0, 오른쪽이면 1
	var gap: float = global_position.x - cart.x
	var most: float = lerpf(under, wide, side)
	var least: float = -lerpf(wide, under, side)
	if gap > most or gap < least:
		cart.x = global_position.x - clampf(gap, least, most)
		cart.y = (cart.x - was) / delta

func _work(delta: float) -> void:
	match act:
		Act.HOVER:
			_go(home(), delta, false)
		Act.TUG:
			_tug(delta)
		Act.HOLD:
			_go(home() + Vector2(26.0 * float(way), 22.0), delta, false, Vector2(0.0, 3.0 * sin(t * 31.0)))
		Act.CHASE:
			_chase(delta)
		Act.LOCK:
			_lock()
		Act.PLANT:
			_open(true, _clear())
			if t >= stay:
				_to(Act.LIFT)
		Act.LIFT:
			_lift()
		Act.WIND:
			_wind(delta)
		Act.SWEEP:
			_run_over(delta)
		Act.SPAN:
			_string(delta)
		Act.REACH:
			_reach(delta)
		Act.FLEE:                                 # 포탑에서 멀어지는 쪽 위로 끌어올린다. VEIL 의 총구가 뒤를 쫓는다. 머리의 앞은 가리지 않는다
			if not _flung(delta):
				_go(Vector2(640.0 + 168.0 * float(way), HIGHEST + 6.0), delta, false, Vector2.ZERO, 1.25)
		Act.FLING:                                # 발판에 가리지 않는 높은 자리에서 한다
			if not _flung(delta):
				_go(Vector2(640.0 + 196.0 * float(way), 336.0), delta, false, _cast())
		Act.GRIP:                                 # 물고 나서 소켓 쪽으로 나른다
			_open(true, false)
			goal = work.mend_at()
			_put(work.carry(_from))
		Act.STRUCK:                               # 맞은 힘에 발판의 뒤로 밀려나면서 날아간다
			_vel = _vel.lerp(Vector2.ZERO, 1.0 - exp(-7.0 * delta))
			_sink(lane(), 1100.0, delta)
			for step: Vector2 in [Vector2(_vel.x * delta, 0.0), Vector2(0.0, _vel.y * delta)]:
				if not _stuck(_seat + step):
					_put(_seat + step)
			goal = global_position
			if t >= 0.45:
				_vel = Vector2.ZERO
				_to(Act.BROKEN)
		Act.BROKEN:
			var u: float = stage.clock() * 1.6 + float(way)
			_go(Vector2(_aside(640.0 + LIMP.x * float(way)) + 16.0 * sin(u), LIMP.y + 60.0 * exp(-t * 2.0)), delta, false, Vector2.ZERO, 0.6)
		Act.MEND:
			_go(home(), delta, false)
			if t >= MEND_T:
				_to(Act.HOVER)
		Act.AWAY:
			_go(Vector2(640.0 + 300.0 * float(way), 240.0), delta, false, Vector2.ZERO, 2.0 if _run_down() else 1.0)
		Act.OPEN:
			_go(Vector2(640.0 + 205.0 * float(way), 330.0 + 6.0 * sin(stage.clock() * 1.3 + float(way))), delta, false, Vector2.ZERO, 1.0, 90.0)
		Act.COVER:
			_go(boss.head.global_position + Vector2(34.0 * float(way), 38.0), delta, false, Vector2.ZERO, 2.0 if _run_down() else 1.3, boss.head.back - 40.0)
		Act.DROP:
			if visible:
				_plunge()

func _plunge() -> void:
	var u: float = clampf(t / 0.42, 0.0, 1.0)
	_put(Vector2(_from.x, lerpf(_from.y, FinalStage.FLOOR, u * u)))
	if u < 1.0:
		return
	visible = false
	var at: Vector2 = Depth.seen(palm(), back, Vector2(640.0, 170.0))
	Fx.shards(stage.host, at, Color(0.90, 0.90, 0.94) if arm == null else Color(0.36, 0.38, 0.41), 1.9, 24.0)
	Fx.land_dust(stage.host, Vector2(at.x, FinalStage.FLOOR), 1.0)
	SfxPlayer.play_at("hand_break", at, -6.0, 0.9)      # 바로 뒤에 배선 고리가 끊긴다. 크면 그 소리를 덮는다
	stage.quake(8.0, 0.25)

# ─── 옮겨 가기 ───

# 집게가 at 에 있을 때 차지하는 네모
static func _box_at(at: Vector2) -> Rect2:
	return Rect2(at.x - WIDE * 0.5, at.y - TALL, WIDE, TALL)

# 지금 자리에서 to 까지 앞줄로 곧장 가면 발판에 걸리지 않는가.
func _over_pads(to: Vector2) -> bool:
	return _bare(_box_at(_seat).merge(_box_at(to)))

func _bare(r: Rect2) -> bool:
	for p in stage.pads():
		if p.intersects(r.grow(-1.0)):
			return false
	return true

# 지금의 빠르기로 나아간다. 앞줄에 나온 집게가 멎지 못하고 발판에 들어서려 하면 그 모서리에 부딪혀 선다.
func _glide(delta: float) -> void:
	for step: Vector2 in [Vector2(_pace.x * delta, 0.0), Vector2(0.0, _pace.y * delta)]:
		if back < SHELF and _bare(_box_at(_seat)) and not _bare(_box_at(_seat + step)):
			_pace -= step / delta
		else:
			_seat += step

# 지금 자리에서 to 까지 가는 폭에 다른 팔이 없는가. 나보다 뒤에 있는 팔은 세지 않는다. 팔은 위에서부터 내려오므로 높이가 달라도 겹친 것이다.
func _past_other(to: Vector2) -> bool:
	var o: FinalHand = other()
	if o == self or not o.visible or o.back >= back + THICK or (act == Act.REACH and t > STANDOFF):
		return true
	var lo: float = minf(o.global_position.x, 1184.0) - WIDE - GAP + 1.0      # 터널까지 쓸고 나간 집게는 곧 방으로 돌아온다
	var hi: float = maxf(o.global_position.x, 96.0) + WIDE + GAP - 1.0
	if not o.fore():                          # 뒤에서 옮겨 다니는 집게는 곧 가 있을 자리까지 본다
		lo += minf(o._pace.x * 0.25, 0.0)
		hi += maxf(o._pace.x * 0.25, 0.0)
	return maxf(_seat.x, to.x) <= lo or minf(_seat.x, to.x) >= hi

# 지금 깊이에서는 to 쪽으로 움직일 수 없는가. 발판이 막고 있으면 발판의 뒤까지, 다른 팔이 막고 있으면 그 팔의 뒤까지 먼저 물러난다.
func _stuck(to: Vector2) -> bool:
	return (back < SHELF and not _over_pads(to)) or (back < other().back + THICK and not _past_other(to))

# 지금 집게가 차지한 네모. 부러져 늘어진 집게는 제자리보다 아래에 있다.
func hull() -> Rect2:
	return _box_at(global_position + Vector2(0.0, CraneArm.LIMP * arm.sag.x if arm != null else 0.0))

# at 의 앞줄로 지금 나와도 되는가. 다른 팔이 바닥을 쓸고 있으면 그 팔이 지나간 다음에, 낮은 자리면 열차가 다 지나간 다음에 나온다.
# 쓰는 팔의 기둥은 위에서부터 방을 가로지르므로 높이 떠 있는 집게도 기다린다.
func _passed(at: Vector2) -> bool:
	if at.y > FinalTrain.ROOF + 2.0 and stage.train.due(at.x, WIDE * 0.5 + 10.0):
		return false
	var o: FinalHand = other()
	if o == self or not o.act in [Act.WIND, Act.SWEEP]:
		return true
	if o.act == Act.WIND:
		return not o.fore() and _turn_no < o._turn_no
	return (o.global_position.x - at.x) * float(o.run) > 200.0

# 집게를 to 로 옮긴다. out 이면 요원의 줄까지 나오고, 아니면 발판의 뒤로 물러난다. 다 와서 멎었으면 참을 준다.
# 앞줄에서 갈 길이 막혀 있으면 먼저 발판의 뒤로 물러난 다음에 움직이고, 갈 자리의 앞이 비어 있을 때만 다시 나온다.
func _go(to: Vector2, delta: float, out: bool, off: Vector2 = Vector2.ZERO, fast: float = 1.0, deep: float = -1.0) -> bool:
	var o: FinalHand = other()
	var want: Vector2 = to
	if way < 0 and o != self and o._leaning() and o.act != Act.SWEEP:      # 뒤쪽 레일의 팔은 앞으로 뻗을 때 이 팔이 다니는 깊이를 가로지른다. 그 팔이 물러날 때까지 비켜 있는다
		to.x = _beyond(to.x, o._taken(o.global_position.x))
	var coming_out: bool = out and _over_pads(to) and _past_other(to) and (back < SHELF or (absf(to.x - _seat.x) < NEAR and _passed(to)))
	if coming_out:
		_sink(0.0, lane() / 0.22, delta)
	elif way > 0 and back < LANE[0] - THICK and absf(o.global_position.x - _seat.x) < WIDE + GAP - 1.0 and not _run_down():      # 바로 뒤로 앞쪽 레일의 팔이 지나간다. 비킬 때까지 앞에서 기다린다
		_sink(maxf(LANE[0] - THICK - 3.0, 0.0), 560.0, delta)
	else:
		_sink(lane() if deep < 0.0 else deep, 2400.0 if _run_down() else 560.0, delta)
	if _stuck(to):                            # 다 물러날 때까지 그 자리에서 멈춘다
		_rush = fast
		goal = to
		_pace = _pace.move_toward(Vector2.ZERO, PUSH * 1.2 * delta)
		_glide(delta)
		_pose(off)
		return false
	var by: Vector2 = to
	if out and not coming_out:
		by.y = maxf(by.y, LINTEL)
	if (_seat.x < 95.0 or _seat.x > 1185.0) and to.y < TUNNEL:        # 터널에 들어간 집게는 방으로 나온 다음에 올라간다
		by = Vector2(minf(to.x, 156.0) if _seat.x < 640.0 else maxf(to.x, 1124.0), maxf(_seat.y, TUNNEL))
	elif _seat.y < TUNNEL:                    # 터널로 들어갈 집게는 바닥까지 내려온 다음에 들어간다
		by.x = clampf(by.x, 96.0, 1184.0)
	var done: bool = _haul(by, delta, off, fast)
	goal = to
	return done and by == want and (back <= 0.0 or not out)

# 집게를 to 쪽으로 끌고 간다. 멎을 거리를 남기고 늦추므로 지나치지 않는다. 다 와서 멎었으면 참을 준다. off 는 그 위에 더하는 몸짓이다.
func _haul(to: Vector2, delta: float, off: Vector2 = Vector2.ZERO, fast: float = 1.0) -> bool:
	goal = to
	_rush = fast
	var gap: Vector2 = to - _seat
	var far: float = gap.length()
	var push: float = PUSH * fast * clampf(t / SLACK_T, 0.15, 1.0)
	_pace = _pace.move_toward(gap / maxf(far, 0.001) * _speed(far, HAUL * fast, PUSH * fast), push * delta)
	_glide(delta)
	_pose(off)
	return far < 2.5 and _pace.length() < 60.0

func _pose(off: Vector2) -> void:
	global_position = global_position.move_toward(_seat + off, JUMP)
	_off = global_position - _seat

# 남은 거리가 far 일 때 낼 빠르기
static func _speed(far: float, most: float, push: float) -> float:
	return minf(most, minf(sqrt(push * far), far * 14.0))

# 이 거리를 옮겨 가는 데 드는 시간의 어림
static func _takes(far: float) -> float:
	return SLACK_T + 3.0 * sqrt(minf(far, 1.5 * HAUL * HAUL / PUSH) / (1.5 * PUSH)) + maxf(far - 1.5 * HAUL * HAUL / PUSH, 0.0) / HAUL

# 예고(secs)보다 오래 걸리는 먼 길이면 모터의 소리도 그만큼 길고 낮아진다.
func _pitch(to: Vector2, secs: float) -> float:
	return clampf(secs / _takes(global_position.distance_to(to)), 0.62, 1.0)

# 집게를 이 자리에 바로 놓는다.
func _put(at: Vector2) -> void:
	global_position = at
	_seat = at
	_off = Vector2.ZERO

# 장면이나 도구가 집게를 옮겨 놓은 자리에서 다시 시작한다.
func _set_down() -> void:
	_put(global_position)
	_pace = Vector2.ZERO
	goal = global_position
	bend = _crook()
	cart = Vector2(_cart_to(), 0.0)

# 선로에 내려와 있는데 열차가 달려든다. 열차에 밀려 선로의 뒤로 튕겨 난다.
func _run_down() -> bool:
	return stage.train.running and fore() and global_position.y > FinalTrain.ROOF

func _sink(to: float, rate: float, delta: float) -> void:
	back = move_toward(back, to, rate * delta)

# ─── 대차 ───

# 대차는 집게가 있는 자리가 아니라 가려는 자리를 보고 먼저 간다.
func _slide(delta: float) -> void:
	bend = move_toward(bend, _crook(), 5.0 * delta)
	var gap: float = _cart_to() - cart.x
	cart.y = move_toward(cart.y, signf(gap) * _speed(absf(gap), CART * _rush, CART_PUSH * _rush), CART_PUSH * _rush * delta)
	cart.x += cart.y * delta

func _cart_to() -> float:
	var off: float = -CraneArm.BESIDE * bend
	if act in [Act.SWEEP, Act.WIND]:          # 바닥을 쓸 때는 대차가 앞장서서 끈다
		off = 84.0 * float(run)
	var wide: float = reach(goal.y, 0.0) - 12.0
	return clampf((global_position.x if act == Act.SWEEP else goal.x) + clampf(off, -wide, wide), 70.0, 1210.0)

# 팔꿈치는 바깥으로 굽고 대차는 그 반대쪽에 선다. 벽에 붙어 일할 때는 방 안쪽으로 접고, 바닥을 쓸 때는 뒤로 끌린다.
func _crook() -> float:
	if act in [Act.SWEEP, Act.WIND]:
		return -float(run)
	var out: float = goal.x + float(way) * 110.0
	if out < 40.0 or out > 1240.0:
		return -float(way)
	var o: FinalHand = other()                # 다른 팔이 바깥쪽 곁에 있으면 팔꿈치를 그 반대로 접는다
	return -float(way) if o != self and (o.goal.x - goal.x) * float(way) > 0.0 and absf(o.goal.x - goal.x) < 300.0 else float(way)

# 집게의 밑면이 y 이고 depth 만큼 물러나 있을 때 대차에서 옆으로 벌어질 수 있는 거리. 기둥이 오르내리는 만큼은 높이가 거저다.
func reach(y: float, depth: float) -> float:
	var deep: float = -depth - 28.0 - (CraneArm.GIRDER.y - CraneArm.OFF * float(way))
	var hang: float = y + CraneArm.WRIST
	var down: float = hang - clampf(hang, CraneArm.HIGH, CraneArm.DEEP)
	return sqrt(maxf(SPREAD * SPREAD - deep * deep - down * down, 900.0))

# 요원이 손의 몸과 겹쳐 있지 않은가. 겹친 채로 단단해지면 요원이 튕겨 나간다.
func _clear() -> bool:
	return collision_layer & 1 == 1 or not stage.frame().grow(1.0).intersects(body())

func _tug(delta: float) -> void:
	# 손을 들었다가 확 잡아챈다. 경고는 이 몸짓에서 시작한다.
	var u: float = clampf(t / TUG_T, 0.0, 1.0)
	var up: float = sin(minf(u / 0.45, 1.0) * PI * 0.5) - smoothstep(0.45, 0.72, u) * 1.55
	_go(home(), delta, false, Vector2(20.0 * float(way) * u, -46.0 * up), 0.5)
	if u >= 1.0:
		_to(Act.HOLD)

# ─── 내려치기 ───

func _chase(delta: float) -> void:
	var p: Player = stage.agent()
	var want: float = clampf(p.global_position.x + p.velocity.x * 0.01, 96.0, 1184.0)
	var x: float = _beside(want)
	if stage.open_over(x):                    # 요원이 추나 발판 밑으로 숨으면 더 따라가지 못한다
		_aim = Vector2(x, maxf(stage.hover_over(x), HIGHEST))
	_go(_aim, delta, absf(x - want) < WIDE and absf(_beside(_aim.x) - _aim.x) < 1.0)      # 다른 팔이 자리를 차지하고 있으면 발판의 뒤에서 기다린다
	var to: float = clampf(_seat.x + _pace.x * COAST, 96.0, 1184.0)      # 지금 멈추라면 멎을 자리
	spot = Vector2(to, stage.land_under(to, _aim.y))
	_there = absf(_seat.x - _aim.x) < 28.0 and absf(_seat.y - _aim.y) < 14.0 and back <= 0.0
	late = t >= CHASE_T and not _there
	if t >= CHASE_T and _there and absf(_beside(spot.x) - spot.x) < 1.0 and not (spot.y > FinalTrain.ROOF and stage.train.due(spot.x, WIDE * 0.5 + 10.0)):      # 다른 팔이 비키고 열차가 다 지나갈 때까지 위에서 따라다닌다
		_to(Act.LOCK)
		SfxPlayer.play_at("light_clunk", spot, 0.0, 1.35, "boss_lock")
	elif t >= CHASE_T + PATIENT:              # 요원이 발판의 위아래로 옮겨 다니면 따라잡지 못한다. 그만두고 돌아간다
		_to(Act.HOVER)

# 다른 팔이 앞줄에 나와 있으면 그 옆으로 비켜 내려친다. 왼팔은 늘 그 왼쪽에, 오른팔은 그 오른쪽에 선다. 그래야 두 기둥이 엇갈리지 않는다.
func _beside(x: float) -> float:
	var o: FinalHand = other()
	if not o._ahead_of(self):
		return x
	var by: float = o.spot.x if o.act == Act.LOCK else (o.global_position.x if o.fore() else o.goal.x)
	var edge: float = by + (WIDE + GAP) * float(way)
	return maxf(minf(x, edge), 96.0) if way < 0 else minf(maxf(x, edge), 1184.0)

# 멈춘 손이 바닥에 닿기까지.
static func lock_t() -> float:
	return LOCK_T[mini(FinalRun.chapter, LOCK_T.size() - 1)]

func _lock() -> void:
	back = 0.0
	var held: float = lock_t() - FALL_T
	var up: float = minf(24.0, _headroom(spot.x))
	if t < held:
		var k: float = clampf(t / (COAST * 2.0), 0.0, 1.0)
		_put(Vector2(lerpf(_from.x, spot.x, k * (2.0 - k)), _from.y - up * sin(clampf(t / held, 0.0, 1.0) * PI * 0.5)))
		return
	var u: float = clampf((t - held) / FALL_T, 0.0, 1.0)
	_put(Vector2(spot.x, lerpf(_from.y - up, spot.y, u * u)))
	if not _struck and stage.frame().intersects(body()):
		_struck = stage.strike(Vector2(330.0 * signf(stage.feet().x - spot.x + 0.01), -210.0), 0.22, true, "보스의 팔")
	if u >= 1.0:
		_to(Act.PLANT)
		stage.shove(body())
		SfxPlayer.play_at("hand_slam", spot, 0.0, 1.0, "boss_slam")
		Fx.shockwave(stage.host, spot, 74.0, Color(1.0, 0.72, 0.55))
		Fx.land_dust(stage.host, spot, 1.0)
		stage.quake(7.0, 0.24)

# 일을 시작한 자리에서 x 의 위를 막은 발판까지 남은 높이
func _headroom(x: float) -> float:
	return maxf(_from.y - TALL - stage._roof(x, _from.y - TALL) - 6.0, 0.0)

func _lift() -> void:
	var u: float = clampf(t / LIFT_T, 0.0, 1.0)
	_put(_from + Vector2(0.0, -minf(_headroom(_from.x), 150.0) * u * u))
	if u >= 1.0:
		_open(false, false)
		_to(Act.HOVER)

# ─── 쓸기 ───

# 쓸기를 시작하는 방의 끝
func _end() -> Vector2:
	return Vector2(52.0 if run > 0 else 1228.0, FinalStage.FLOOR)

func _wind(delta: float) -> void:
	var ready: float = WIND_T * 0.62
	if not _there:
		_there = _go(_end(), delta, true)
		if not _there:
			late = t >= ready
			t = minf(t, ready)
			return
	var u: float = clampf(t / WIND_T, 0.0, 1.0)      # 끝에 닿은 다음에 뒤로 한 번 젖힌다
	_put(_end() + Vector2(-26.0 * float(run) * sin(maxf(u - 0.62, 0.0) / 0.38 * PI * 0.5), 0.0))
	if u >= 1.0 and not stage.track_blocked(self) and not other().fore():      # 내려온 추나 앞줄에 나온 다른 팔이 비킬 때까지 젖힌 채로 기다린다
		_to(Act.SWEEP)
		SfxPlayer.play_at("arm_sweep", global_position, 0.0, 1.0, "boss_dash")

func _run_over(delta: float) -> void:
	_open(true, false)
	_put(global_position + Vector2(RUN * float(run) * delta, 0.0))
	goal = global_position
	if not _struck and stage.frame().intersects(body().grow_individual(-8.0, -14.0, -8.0, 0.0)):      # 손끝을 스친 만큼은 봐준다
		_struck = stage.strike(Vector2(420.0 * float(run), -300.0), 0.25, true, "보스의 팔")
	if (run > 0 and global_position.x > 1250.0) or (run < 0 and global_position.x < 30.0):
		_open(false, false)
		_to(Act.HOVER)
		_pace = Vector2(HAUL * 0.8 * float(run), 0.0)      # 달리던 힘으로 터널 어귀까지 미끄러졌다가 돌아온다

# ─── 실 튕기기 ───

# 줄이 흐리게 보이는 정도(0~1)와 타는 정도(0~1).
func string_k() -> Vector2:
	if act != Act.SPAN or t < SETTLE_T:
		return Vector2.ZERO
	var u: float = t - SETTLE_T
	return Vector2(clampf(u / 0.15, 0.0, 1.0), 1.0 if u >= DIM_T and u < DIM_T + BURN_T else 0.0)

# 줄의 끝을 쥔 집게가 설 자리. 줄은 집게의 몸 가운데를 지난다. 그 자리에 발판이 있으면 윗면에 얹히거나 밑에 매달린다.
func _line_end() -> Vector2:
	var in_by: float = 56.0 if line.z > FinalStage.HIGH - 60.0 else 104.0      # 맨 위 층에는 벽에 포탑이 달려 있다
	var at := Vector2(line.x + in_by if way < 0 else line.y - in_by, minf(line.z + TALL * 0.5, FinalStage.FLOOR))
	for p in stage.pads():
		if p.intersects(_box_at(at).grow(-1.0)):
			at.y = p.position.y if line.z < p.position.y + 2.0 else p.end.y + TALL
	return at

func _string(delta: float) -> void:
	if not _there:
		var at: Vector2 = _line_end()
		_there = _go(at, delta, absf(at.x - stage.feet().x) > 110.0)      # 줄이 요원 곁의 발판에 묶이면 그 뒤에서 쥔다. 요원의 코앞에 집게가 오지 않는다
	var pal: FinalHand = boss.hands[0 if way > 0 else 1]
	if not _there or (pal.act == Act.SPAN and not pal._there):      # 줄은 두 집게가 모두 제자리에 닿은 다음에 걸린다
		late = t >= SETTLE_T
		t = minf(t, SETTLE_T - 0.001)
	if t < SETTLE_T:
		return
	_open(true, false)
	var u: float = t - SETTLE_T
	if leads and not rang:
		rang = true
		SfxPlayer.play("thread_line", 0.0, 1.0, "boss_windup")
	if u >= DIM_T and not burnt:
		burnt = true
		if leads:
			SfxPlayer.play("thread_burn")
			stage.quake(3.0, 0.2)
	if leads and u >= DIM_T and u < DIM_T + BURN_T and not _struck:
		var r: Rect2 = stage.frame()
		if line.z > r.position.y + 4.0 and line.z < r.end.y - 2.0 and r.end.x > line.x and r.position.x < line.y:
			_struck = stage.strike(Vector2(160.0 * float(-stage.agent().facing), -300.0), 0.2, true, "달아오른 케이블")
	if u >= DIM_T + BURN_T + 0.12:
		_open(false, false)
		_to(Act.HOVER)

# ─── 네모로 그린 모습 ───

func _ready() -> void:
	_set_down()
	if CraneArm.able():
		arm = CraneArm.of(self)
		stage.host.add_child(arm)

func _process(_delta: float) -> void:
	if arm == null:
		queue_redraw()

func _draw() -> void:
	if arm != null:
		return
	var eye := Vector2(640.0, 170.0)
	var k: float = 1.0 - Depth.pull(back)
	draw_set_transform(Depth.seen(global_position, back, eye) - global_position, (0.5 * float(way) if broken else 0.0), Vector2(k, k))
	var far: float = clampf(back / DEEP, 0.0, 1.0)
	var col: Color = Color(0.90, 0.88, 0.92).lerp(Color(0.40, 0.36, 0.50), far).lerp(Color(1.0, 1.0, 1.0), flinch * 0.7)
	draw_rect(Rect2(-WIDE * 0.42, -TALL, WIDE * 0.84, TALL * 0.62), col)
	for i in 4:
		draw_rect(Rect2(-WIDE * 0.5 + 29.0 * float(i), -TALL * 0.42, 22.0, TALL * 0.42), col.darkened(0.12 * float(i % 2)))
	draw_line(Vector2(0.0, -TALL), Vector2(0.0, -TALL - 60.0), Color(0.25, 0.20, 0.34), 14.0)

# ─── 되찾기 ───

# 끊긴 실이 손을 튕기는 동안인가.
func _flung(delta: float) -> bool:
	if t < 0.22:
		_haul(_from, delta, Vector2(34.0 * float(way), -30.0) * sin(t / 0.22 * PI))
	return t < 0.22

# 플러그를 던지는 몸짓. 뒤로 끌어 올렸다가 소켓 쪽으로 채고, 꽂힌 다음에는 다시 당긴다.
func _cast() -> Vector2:
	if t < FLING_T:
		var u: float = smoothstep(0.22, FLING_T - 0.10, t)
		return Vector2(-34.0 * float(way), -52.0) * u
	var out: float = sin(clampf((t - FLING_T) / 0.26, 0.0, 1.0) * PI)
	var pull: float = smoothstep(FLING_T + FinalWire.THROW_T, FLING_T + FinalWire.THROW_T + 0.22, t)
	return Vector2(44.0 * float(way), 26.0) * out + Vector2(-26.0 * float(way), -40.0) * pull + Vector2(0.0, 3.0 * sin(t * 31.0)) * pull

# 집은 플러그를 소켓까지 나를 길이 비어 있는가. 앞줄에 나온 다른 팔이 그 사이를 짚고 있으면 뚫고 지나가게 된다.
func _road_open() -> bool:
	var o: FinalHand = other()
	if o == self or not o.fore() or t > STANDOFF:
		return true
	var a: float = work.grab().x
	var b: float = work.mend_at().x
	return o.global_position.x < minf(a, b) - WIDE - GAP or o.global_position.x > maxf(a, b) + WIDE + GAP

func _reach(delta: float) -> void:
	if _flung(delta):
		return
	_open(back < 30.0, false)
	var to: Vector2 = work.grab()
	var low: bool = to.y > FinalTrain.ROOF
	var wait: bool = not work.open_to(self) or not _road_open() or not (work.wire == null or work.wire.lies())
	_sunk = move_toward(_sunk, 0.0 if wait else 1.0, delta / 0.16)
	to.y = lerpf(FinalTrain.ROOF - 14.0 if low else to.y - 84.0, to.y, _sunk * _sunk)
	_there = _go(to, delta, _sunk >= 1.0)      # 뽑힌 플러그가 떨어져 멎고 열차도 다 지나갈 때까지 발판의 뒤에서 내려다보며 기다린다
	if _there and _sunk >= 1.0:
		_to(Act.GRIP)
		if work.wire != null:
			work.wire.pick(self)
		SfxPlayer.play_at("plate_step_active", global_position, 0.0, 0.8)
