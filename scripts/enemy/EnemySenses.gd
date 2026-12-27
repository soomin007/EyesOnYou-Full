class_name EnemySenses
extends RefCounted

# 적의 눈과 귀. 요원을 언제 알아채고 언제 놓치는지 정한다. Enemy 하나에 하나씩 붙는다.
#
#   모름(UNAWARE)      제 순찰을 돈다
#   알아챔(NOTICING)   머리 위에 느낌표가 뜨고 몸을 돌린다. 이 짧은 동안은 공격하지 않는다
#   교전(ENGAGED)      종류마다 정한 대로 싸운다(PatrolBehavior 등의 행동 객체가 맡는다)
#   놓침(LOST)         자리로 돌아간다. 돌아가다가도 다시 알아챌 수 있다
#   살핌(SEEKING)      등과 손전등이 있는 어두운 방(NightRules)에만 있다. 소리가 난 자리로 손전등을 켜고 와서 둘러본다. 요원이 어디 있는지는 모른다
#
# 알아채는 길은 셋이다. 보고(tick), 듣고(hear), 아파서(hurt) 알아챈다.
# 저격수, 드론, 호출병, 교란기는 예전부터 요원을 늘 알고 있으므로 이 눈과 귀를 쓰지 않는다(EnemyBehavior.wakes 가 false).
# 설계와 숫자의 출처는 docs/design/fun_pass.md 3.1 이다.

enum Mood { UNAWARE, NOTICING, ENGAGED, LOST, SEEKING }

# 요원의 탄이 닿는 거리(495)보다 조금 길다. 마주 오는 적은 탄이 닿기 직전에 알아채므로 먼저 쏘는 쪽이 이기는 겨루기가 된다.
# 480 으로 재 보니 알아채고 조준하는 사이(1.05초)에 두 발이 먼저 박혀, 혼자 있는 적은 한 번도 쏘지 못하고 쓰러졌다.
const SIGHT_AHEAD: float = 560.0
const SIGHT_BEHIND: float = 140.0    # 등 뒤는 짧다. 순찰을 읽고 뒤로 다가간 사람이 이득을 본다
# 발판 한 층 높이(이 게임은 142~172px). 바로 위아래 층은 보고 두 층 떨어진 곳은 못 본다. 130 이던 때는 발판 위의 적 50명 가운데
# 2명만 바닥의 요원을 볼 수 있어서, 눈앞을 지나가도 못 본 척 걸어 다녔다.
const SIGHT_DY: float = 176.0
const AIR_DY: float = 130.0          # 요원이 마지막 바닥보다 이만큼 넘게 떠오르면 위층으로 옮겨 간 것으로 친다
const HEAR_SHOT: float = 340.0       # 요원의 총소리. 시야보다 짧아서 멀리 있는 등 뒤의 적은 첫 발에 깨지 않는다
const HEAR_IMPACT: float = 160.0     # 탄이 벽이나 발판에 박히는 소리
const HEAR_BLAST: float = 520.0      # 수류탄. 강한 만큼 멀리까지 부른다
const HEAR_DEATH: float = 300.0      # 동료가 쓰러지는 소리
const DEATH_DELAY: float = 0.25      # 쓰러진 뒤 이만큼 늦게 알아챈다. 둘째를 먼저 쏠 짧은 틈이다
# 밝은 방에서 소리를 듣고 돌아보기까지 걸리는 시간. 요원의 총알이 그 거리를 나는 시간에 눈 깜빡일 만큼을 더한다.
# 쏜 순간에 돌아보면 총알보다 적이 먼저 움직이고, 등을 보이던 방패병이 그사이에 방패를 돌려 댄다.
const SHOT_SPEED: float = 900.0      # Bullet.BASE_SPEED 와 같다(검사 rule_hear 가 견준다)
const HEAR_LAG: float = 0.07
const HEAR_SLOWEST: float = 0.45     # 수류탄처럼 멀리서 들린 소리도 이보다 늦지는 않다
const NOTICE_TIME: float = 0.35      # 느낌표가 떠 있는 시간. 요원이 먼저 움직이는 창이다
const LOSE_RANGE: float = 700.0      # 이보다 멀고
const LOSE_TIME: float = 4.0         # 이만큼 보이지 않으면 놓친다
const GAZE_DY: float = 40.0          # 층이 이만큼 넘게 다르면 고개를 돌려 본다
const EYE_REACH: float = 900.0       # 교전 중에 눈으로 따라갈 수 있는 거리. 화면 하나 반쯤이다
const HOME_NEAR: float = 14.0        # 자리에 이만큼 가까워지면 돌아온 것으로 본다
const HOME_FLOOR: float = 24.0       # 층이 이만큼 다르면 옛 자리를 버리고 지금 자리를 새 자리로 삼는다
const EYE_Y: float = -38.0           # 적의 눈높이(발 기준)
const TARGET_HEAD_Y: float = -38.0   # 요원의 머리와 가슴. 둘 중 하나만 보여도 보인 것이다
const TARGET_CHEST_Y: float = -18.0
const BLIND: float = 0.2             # 앞을 못 보는 적(blind)의 dazed 는 이 밑으로 내려가지 않는다

var e: Enemy = null
var mood: int = Mood.UNAWARE
var sees: bool = false               # 지금 요원과의 사이가 트여 있는가. 교전 중에는 바라보는 쪽과 상관없다
var player_floor: float = 0.0        # 요원이 마지막으로 딛고 선 높이. 요원이 뛰어도 흔들리지 않는다
var notice_t: float = 0.0
var unseen_t: float = 0.0
var grief_t: float = -1.0            # 동료의 죽음이나 들은 소리를 알아채기까지 남은 시간. 0보다 작으면 없다
var grief_at: Vector2 = Vector2.ZERO
var _floor_known: bool = false
var seek_at: Vector2 = Vector2.ZERO  # 살피러 가는 자리
var seek_t: float = 0.0              # 살피기 시작한 뒤 지난 시간
var look_t: float = -1.0             # 그 자리에서 둘러보는 남은 시간. 0보다 작으면 아직 가는 중이다
var last_at: Vector2 = Vector2.ZERO  # 요원을 마지막으로 본 자리
var glare: bool = false              # 요원의 손전등이 얼굴을 비추고 있다(StageNight)
var dazed: float = 0.0               # 불이 갑자기 꺼져 아무것도 보이지 않는 남은 시간
var blind: bool = false              # 어두우면 아무것도 못 본다. 손전등이 없는 자폭병이다(NightBomber)
var _spied: float = 0.0              # 요원이 눈에 들어온 뒤 지난 시간

func engaged() -> bool:
	return mood == Mood.ENGAGED

func seeking() -> bool:
	return mood == Mood.SEEKING

func noticing() -> bool:
	return mood == Mood.NOTICING

# 알고 있는 요원이 다른 층에 있을 때 그쪽을 보는 각도(라디안, 아래가 양수). 몸 그림이 고개와 총구를 돌린다.
# 순찰병은 수평으로만 쏘므로, 쏠 수 없는 높이에 있는 동안 요원을 보고 있다는 것을 이 몸짓으로 알린다.
func gaze() -> float:
	var p := e.find_player()
	if p == null or not (mood == Mood.ENGAGED or mood == Mood.NOTICING):
		return 0.0
	var down: float = player_floor - e.global_position.y
	return 0.0 if absf(down) < GAZE_DY else atan2(down, absf(p.global_position.x - e.global_position.x))

# 물리 틱마다 한 번, 행동보다 먼저 불린다.
func tick(delta: float, p: Node2D) -> void:
	if p == null:
		sees = false
		if mood != Mood.UNAWARE:
			_calm()
		return
	track_floor(p)
	dazed = maxf(BLIND if blind else 0.0, dazed - delta)
	sees = dazed <= 0.0 and _line_open(p)
	if sees:
		last_at = p.global_position
	match mood:
		Mood.UNAWARE, Mood.LOST, Mood.SEEKING:
			var spied: bool = dazed <= 0.0 and (glare or (sees and _in_view(p)))
			_spied = _spied + delta if spied else 0.0
			if spied and (not NightRules.on or _spied >= NightRules.REACT):
				notice(p.global_position)
			elif grief_t >= 0.0:
				grief_t -= delta
				if grief_t < 0.0:
					heed(grief_at)
			elif mood == Mood.SEEKING:
				_search(delta)
		Mood.NOTICING:
			notice_t -= delta
			if notice_t <= 0.0:
				rouse()
		Mood.ENGAGED:
			var far: bool = LightsOut.on or e.global_position.distance_to(p.global_position) > LOSE_RANGE
			unseen_t = unseen_t + delta if far and not sees else 0.0
			# 농성 맵의 적은 요원을 놓치지 않는다. 화면 밖으로 돌아가 버리면 요원이 찾으러 다녀야 한다.
			if unseen_t >= (LightsOut.LOSE if LightsOut.on else LOSE_TIME) and not e.hunt:
				mood = Mood.LOST
				if NightRules.on:
					seek(last_at)                  # 마지막으로 본 자리부터 뒤진다
				elif LightsOut.on:
					NoticeMark.show_on(e, true)   # 다시 숨었다는 것을 알 수 있어야 쏘고 옮기는 놀이가 된다

# 알아채기 시작한다. at 은 눈길이 끌린 자리다.
func notice(at: Vector2) -> void:
	if e.harmless or mood == Mood.NOTICING or mood == Mood.ENGAGED:
		return
	mood = Mood.NOTICING
	if NightRules.on:
		NightRules.stage.on_seen(e)
	LightsOut.caught = LightsOut.caught or LightsOut.flash_t > 0.0
	notice_t = NOTICE_TIME
	grief_t = -1.0
	e.dir = 1 if at.x > e.global_position.x else -1
	e.behavior.on_notice()
	NoticeMark.show_on(e)

# 느낌표 없이 바로 교전에 들어간다. 요원을 잡으러 나온 증원과 농성 맵의 적이 이렇게 시작한다.
func rouse() -> void:
	if e.harmless:
		return
	mood = Mood.ENGAGED
	unseen_t = 0.0
	grief_t = -1.0

# 소리를 들었다. 누구나 사람이 돌아보는 데 걸리는 만큼 늦게 움직인다. 그사이에 다른 소리가 나면 나중 것을 본다.
func hear(at: Vector2) -> void:
	if not _can_hear():
		return
	grief_at = at
	if grief_t < 0.0:
		grief_t = NightRules.REACT if NightRules.on else minf(e.global_position.distance_to(at) / SHOT_SPEED + HEAR_LAG, HEAR_SLOWEST)

# 소리가 난 쪽에 마음이 끌렸다. 밝은 방에서는 곧바로 요원을 알아채고, 어두운 방에서는 무엇인지 보러 간다.
func heed(at: Vector2) -> void:
	if NightRules.on:
		seek(at)
	else:
		notice(at)

# ─── 살피기(NightRules) ───

# 물음표가 뜨고 손전등이 켜진다. 살피는 사이에 다른 소리가 나면 그리로 간다.
func seek(at: Vector2) -> void:
	if e.harmless or not e.behavior.wakes or mood == Mood.NOTICING or mood == Mood.ENGAGED:
		return
	var fresh: bool = mood != Mood.SEEKING
	mood = Mood.SEEKING
	seek_at = at
	look_t = -1.0
	grief_t = -1.0
	unseen_t = 0.0
	seek_t = 0.0 if fresh else NightRules.WONDER * 0.5
	if absf(at.x - e.global_position.x) > 8.0:
		e.dir = 1 if at.x > e.global_position.x else -1
	if fresh:
		e.behavior.on_notice()
		NoticeMark.show_on(e, true)

# 살피러 가는 방향. 멈춰 귀를 기울이거나 둘러보는 동안은 0이다.
func way_sought() -> int:
	if seek_t < NightRules.WONDER or look_t >= 0.0:
		return 0
	var to: float = Flight.leg(e.global_position, seek_at)
	if is_finite(to) and to != seek_at.x:
		return 0 if absf(to - e.global_position.x) <= 2.0 else (1 if to > e.global_position.x else -1)      # 다른 층에서 난 소리다. 계단부터 찾아간다
	var dx: float = seek_at.x - e.global_position.x
	if absf(dx) <= NightRules.NEAR:
		look_round()
		return 0
	return 1 if dx > 0.0 else -1

# 다 왔거나 더 갈 수 없다. 여기서 둘러본다.
func look_round() -> void:
	if look_t < 0.0:
		look_t = NightRules.LOOK

func _search(delta: float) -> void:
	if dazed > 0.0:
		return
	seek_t += delta
	if look_t < 0.0:
		return
	var half: float = NightRules.LOOK * 0.5
	if look_t > half and look_t - delta <= half:
		e.dir = -e.dir
	look_t -= delta
	if look_t < 0.0:
		mood = Mood.LOST

# 동료가 쓰러졌다. 바로가 아니라 한 박자 뒤에 알아챈다.
func hear_death(at: Vector2) -> void:
	if NightRules.on:
		hear(at)
	elif _can_hear() and grief_t < 0.0:
		grief_t = DEATH_DELAY
		grief_at = at

# 맞고도 살아남았다. from_dir 은 탄이 날아가던 쪽이므로 쏜 사람은 그 반대쪽에 있다. 폭발(0)이면 요원을 본다.
func hurt(from_dir: int) -> void:
	if not e.behavior.wakes:
		return
	var p := e.find_player()
	if from_dir != 0 or p == null:
		notice(e.global_position + Vector2(-float(from_dir) * 100.0, 0.0))
	else:
		notice(p.global_position)
	if NightRules.on:
		notice_t = minf(notice_t, NightRules.FLINCH)
		NightRules.stage.on_held(e)

# 방의 불이 꺼졌다. 싸우던 적도 요원을 놓치고, 머리 위에 물음표가 뜬다.
func go_blind() -> void:
	grief_t = -1.0
	if not e.behavior.wakes or e.harmless or not (mood == Mood.NOTICING or mood == Mood.ENGAGED):
		return
	mood = Mood.LOST
	unseen_t = 0.0
	e.behavior.on_notice()
	NoticeMark.show_on(e, true)

# 방의 불이 다시 꺼졌다(NightAlarm). 눈이 어둠에 익을 때까지 secs 초 동안 아무것도 보지 못한다.
# 싸우던 경비는 요원을 놓치고, 마지막으로 본 자리로 가서 뒤진다.
func lose(secs: float) -> void:
	dazed = secs
	if mood == Mood.NOTICING or mood == Mood.ENGAGED:
		go_blind()
		seek(last_at)

func _can_hear() -> bool:
	return e.behavior.wakes and not e.behavior.pretending() and not e.deaf and not e.harmless \
			and (mood == Mood.UNAWARE or mood == Mood.LOST or mood == Mood.SEEKING)

# 요원이 사라졌거나 자리로 돌아왔다. 지금 자리를 새 자리로 삼고 순찰로 돌아간다.
func _calm() -> void:
	mood = Mood.UNAWARE
	unseen_t = 0.0
	grief_t = -1.0
	if absf(e.global_position.y - e.home.y) > HOME_FLOOR:
		e.home = e.global_position
	e.origin_x = e.home.x if absf(e.global_position.x - e.home.x) <= HOME_NEAR else e.global_position.x

# 놓친 뒤 자리로 돌아가는 방향. 다 왔거나 층이 달라졌으면 0을 주고 순찰로 돌아간다.
func way_home() -> int:
	var dx: float = e.home.x - e.global_position.x
	if not Flight.live.is_empty() and absf(e.global_position.y - e.home.y) > 2.0:
		var to: float = Flight.leg(e.global_position, e.home)
		if is_finite(to):
			dx = to - e.global_position.x
			return 0 if absf(dx) <= 2.0 else (1 if dx > 0.0 else -1)
	if absf(dx) <= HOME_NEAR or absf(e.global_position.y - e.home.y) > HOME_FLOOR:
		_calm()
		return 0
	return 1 if dx > 0.0 else -1

# 돌아가는 길이 막혔다. 그 자리에 눌러앉는다.
func settle_here() -> void:
	e.home = e.global_position
	_calm()

# ─── 보기 ───

# 이 자리에 불빛에 드러난 사람이 서 있으면 보이겠는가(NightRules). 등 밑의 빛을 누가 지켜보는지 알려 줄 때 쓴다.
func sees_spot(at: Vector2) -> bool:
	return not blind and LightsOut.in_fan(e.global_position + Vector2(0.0, EYE_Y), e.dir, at, NightRules.LIT_SEE)

# 아직 모르는 적의 눈. 바라보는 쪽은 멀리, 등 뒤는 바로 뒤까지만 본다. 대피 칸에 숨은 요원은 못 본다.
func _in_view(p: Node2D) -> bool:
	if e.behavior.pretending() or p.get("hiding") == true:
		return false
	if LightsOut.hides() or NightRules.on:
		var eye: Vector2 = e.global_position + Vector2(0.0, EYE_Y)
		var chest: Vector2 = p.global_position + Vector2(0.0, TARGET_CHEST_Y)
		# 어두운 방에서는 빛 속에 드러난 요원도 바라보는 쪽에서만 보인다. 부채꼴이 길어질 뿐이다.
		if NightRules.on and NightRules.stage.beams(e, chest):
			return true         # 제 손전등이 비춘 것은 고개를 어디로 돌렸든 본다. 위층에서 아래를 비추는 경비가 그렇다
		# 손전등을 켠 눈은 제 빛줄기 밖의 어둠을 거의 못 본다. 그래서 화면에 보이는 빛이 닿는 데까지가 경비가 보는 데다.
		var dim: float = NightRules.BESIDE if NightRules.on and e.lantern else LightsOut.see
		return LightsOut.in_view(eye, e.dir, chest, dim) \
				or (not LightsOut.hides() and LightsOut.in_fan(eye, e.dir, chest, NightRules.LIT_SEE))
	var dx: float = p.global_position.x - e.global_position.x
	if absf(p.global_position.y - e.global_position.y) > SIGHT_DY:
		return false
	return absf(dx) <= (e.behavior.sight if dx * float(e.dir) >= 0.0 else SIGHT_BEHIND)

func _line_open(p: Node2D) -> bool:
	var to: Vector2 = p.global_position - e.global_position
	if not LightsOut.reveals(e.global_position, p.global_position):
		return false
	if absf(to.x) > EYE_REACH or absf(to.y) > EYE_REACH * 0.5:
		return false
	var eye: Vector2 = e.global_position + Vector2(0.0, EYE_Y)
	if SteamCloud.hides(eye, p.global_position + Vector2(0.0, TARGET_CHEST_Y)):
		return false
	return e.is_clear(eye, p.global_position + Vector2(0.0, TARGET_HEAD_Y)) \
			or e.is_clear(eye, p.global_position + Vector2(0.0, TARGET_CHEST_Y))

# 요원이 딛고 선 높이. 뛰는 동안에는 뛰기 전의 높이를 쓰고, 그 아래로 떨어지면 따라 내려간다.
# 마지막 바닥보다 rise 넘게 떠오르면 위층으로 옮겨 간 것으로 친다. 드론도 떠 있을 높이를 여기서 잰다.
func track_floor(p: Node2D, rise: float = AIR_DY) -> void:
	var y: float = p.global_position.y
	var body := p as CharacterBody2D
	if not _floor_known or body == null or body.is_on_floor() or y > player_floor or player_floor - y > rise:
		_floor_known = true
		player_floor = y

# ─── 소리 내기 ───

# 요원이 낸 소리를 둘레의 적에게 알린다. 닫힌 중간 관문 너머로는 가지 않는다.
static func make_noise(from: Node, at: Vector2, radius: float) -> void:
	for listener in _listeners(from, at, radius):
		(listener as Enemy).senses.hear(at)

# 적이 쓰러지는 소리.
static func cry_out(fallen: Enemy) -> void:
	for listener in _listeners(fallen, fallen.global_position, HEAR_DEATH):
		if listener != fallen:
			(listener as Enemy).senses.hear_death(fallen.global_position)

static func _listeners(from: Node, at: Vector2, radius: float) -> Array:
	var out: Array = []
	if from == null or not from.is_inside_tree():
		return out
	for n in from.get_tree().get_nodes_in_group("enemy"):
		var o := n as Enemy
		if o == null or o.dead or o.senses == null or o.global_position.distance_to(at) > radius:
			continue
		if gate_between(from, at.x, o.global_position.x):
			continue
		out.append(o)
	return out

# 닫힌 중간 관문이 두 자리 사이에 있는가. 소리는 그 너머로 가지 않고, 처음 놓인 드론도 그 너머의 요원에게는 깨지 않는다.
static func gate_between(from: Node, x0: float, x1: float) -> bool:
	var stage: Node = from.get_tree().get_first_node_in_group("stage")
	return stage != null and stage.has_method("gate_blocks_sound") and stage.call("gate_blocks_sound", x0, x1) == true
