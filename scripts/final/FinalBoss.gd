class_name FinalBoss
extends Node2D

# 옛 VEIL. 체력과 지휘를 맡는다. 첫째 장과 둘째 장에서는 두건(FinalHead)과 정비 팔 둘(FinalHand)로 싸우고, 셋째 장은 FinalBare 가 이어받는다.
#
# 지휘는 차례표를 읽는 일이다. 차례표의 낱말은 이렇다.
#   slam 한 팔로 내려친다. 머리 위가 막힌 바닥이면 대신 쓴다      pair 두 팔이 잇달아 내려친다
#   sweep 바닥을 쓴다. 요원이 바닥에 없으면 대신 내려친다           line 요원이 선 층에 케이블을 건다     twice 층을 바꿔 두 번 건다
#   steam, gun, train, spark, weight 장치를 부린다. 둘을 함께 적으면 두 팔이 하나씩 부린다
# 한 바퀴를 돌면 장치의 차례를 섞어 다시 돈다. 같은 장치가 잇달아 나오지 않는다. 포탑이 요원을 찾는 동안에는 남은 팔이 계속 친다.

const BITE: int = 28                     # 빼앗긴 장치에 맞았을 때
# 총이 세진 만큼을 그대로 받지 않는다. 기술을 다 키운 총은 기본 총보다 열네 배까지 세다. 그대로 받으면 플러그를 하나도 뽑지 않고 총만으로 장이
# 넘어가고, 똑같아지게 깎으면 키운 보람이 없다. 세진 배율에 이 지수를 얹은 만큼만 세게 받는다.
const PUNCH: float = 0.2
const GRAZE: float = 1.90                # 기본 총의 한 발이 깎는 체력
const CUTS: Array[int] = [2, 3]          # 장마다 플러그를 뽑는 데 드는 총알
const PLANT: Array[float] = [1.05, 0.8]  # 장마다 손이 바닥을 짚고 있는 시간
const MERCY: float = 0.9                 # 요원이 맞은 다음 새 일을 시작하지 않는 시간. 날아가는 동안 잇달아 맞지 않게 한다
const BRISK: float = 1.2                 # 팔이 발판의 뒤로 돌아서 다니는 만큼 일과 일 사이를 당겨, 싸움의 박자를 지킨다
const OWED: float = 4.0                  # 장치를 빼앗긴 팔이 맞기를 이보다 오래 기다리지는 않는다
const BEAT: float = 0.5                  # 그 팔이 부러진 다음 새 일을 시작하기까지. 부러지는 것을 볼 틈이다
const PUT_OFF: int = 2                   # 요원이 포탑에서 보이지 않는 자리에 있으면 다른 일을 이만큼까지 먼저 한다
const PERCH: float = 0.9                 # 둘째 장에서 장치가 도는 동안 가운데 발판에 이만큼 머물면 남는 손이 내려친다

const OPENING: Array = [
	[["slam"], ["slam"], ["steam"], ["slam"], ["sweep"], ["gun"], ["line"], ["slam"], ["train"]],
	[["pair"], ["spark"], ["twice"], ["weight"], ["pair"], ["gun", "train"]],
]
const BAG: Array = [
	[["steam"], ["gun"], ["train"]],
	[["gun", "spark"], ["train", "weight"], ["steam", "weight"], ["gun", "train"], ["spark"]],
]
const GUN: Array = ["gun"]
const BLOWS: Array = [
	[["slam", "slam"], ["sweep", "slam"], ["line", "slam"]],
	[["pair", "twice"], ["pair", "sweep"], ["twice", "slam"], ["pair", "line"]],
]

var stage: FinalStage = null
var hp: int = FinalRun.TOUGH
var hands: Array[FinalHand] = []
var head: FinalHead = null
var calm: bool = true                    # 장이 바뀌는 장면이거나 아직 시작하지 않았다
var hot: float = 0.0                     # 방금 맞은 빛(0~1)
var _cues: Array = []
var _wait: float = 0.0
var _last: Array = []                    # 방금 부린 장치
var _second: float = -1.0                # 잇달아 내려칠 두 번째 손까지 남은 시간
var _again: float = -1.0                 # 층을 바꿔 다시 걸 실까지 남은 시간
var _put_off: int = 0                    # 포탑의 차례를 미룬 횟수
var _blind: bool = false                 # 포탑의 차례를 미뤄 두었다
var _camp: float = 0.0                   # 장치가 도는 동안 가운데 발판에 머문 시간
var _crumb: float = 0.0                  # 총에 맞은 것 가운데 아직 1이 되지 못한 몫
var dice := RandomNumberGenerator.new()

func setup(s: FinalStage) -> void:
	stage = s
	hp = FinalRun.hp_in()
	dice.seed = randi()
	head = FinalHead.of(s, self)
	s.host.add_child(head)
	for w: int in [-1, 1]:
		var h := FinalHand.of(s, self, w)
		s.host.add_child(h)
		hands.append(h)

func begin() -> void:
	calm = false
	_wait = 0.7
	_cues = (OPENING[FinalRun.chapter] as Array).duplicate()

# 싸움을 멎게 한다. 장치도 손도 하던 일을 놓는다.
func hold_still() -> void:
	calm = true
	_second = -1.0
	_again = -1.0
	for w in stage.works:
		w.drop()
	for h in hands:
		h.away()

# ─── 체력 ───

# n 만큼 깎인다. big 은 크게 맞은 것이다. 장의 끝보다 아래로는 내려가지 않고, 닿으면 장이 끝난다.
func hurt(n: int, at: Vector2, big: bool) -> void:
	if calm or stage.falling:
		return
	hot = 1.0
	var floor_hp: int = FinalRun.hp_out()
	hp = maxi(hp - n, floor_hp)
	SfxPlayer.play_at("boss_hurt", at, 0.0, 1.0, "boss_weak" if big else "")
	if hp <= floor_hp:
		stage.chapter_over()

# 요원의 총에 맞았다. 총알이 가진 피해 n 을 이 싸움의 크기로 바꾸어 깎고, 깎은 몫을 돌려준다.
func shot(n: int, at: Vector2, big: bool) -> float:
	var worth: float = float(n) * GRAZE * pow(GameState.offense_factor(), PUNCH - 1.0) / Difficulty.boss_share()
	_crumb += worth
	var whole: int = int(_crumb)
	_crumb -= float(whole)
	var was: int = hp
	hurt(whole, at, big)
	FinalRun.by_gun += was - hp
	return worth

# 빼앗긴 장치가 손을 쳤다.
func bitten(h: FinalHand, w: FinalWork) -> void:
	h.wreck()
	w.after_bite()
	var at: Vector2 = h.seen()
	Fx.explosion(stage.host, at, 84.0, FinalSurge.HOT if w.kept else Color(0.75, 0.95, 1.0))
	Fx.shards(stage.host, at, Color(0.90, 0.90, 0.94), 1.7, FinalStage.FLOOR - at.y)
	SfxPlayer.play_at("hand_break", at, 0.0, 1.0, "boss_break")
	stage.quake(12.0, 0.4)
	stage.freeze(0.07, 0.4, 0.22)
	hurt(BITE, at, true)
	stage.on_bitten(w)
	_wait = maxf(_wait, BEAT)
	if not calm and hands[0].broken and hands[1].broken:
		for other in stage.works:
			if other != w:
				other.drop()
		head.fall(h.way)

# 머리가 제자리로 돌아왔다. 부러진 손을 다시 이어 붙인다.
func head_back() -> void:
	if calm:
		return
	for h in hands:
		h.mend()
	SfxPlayer.play("plate_step_active", 0.0, 0.7)
	_wait = FinalHand.MEND_T + 0.5

# 요원이 맞았다. 일어설 틈을 준다. 이미 시작한 일은 그대로 이어진다.
func breathe() -> void:
	head.wonder()
	_wait = maxf(_wait, MERCY)
	if _second >= 0.0:
		_second = maxf(_second, MERCY)
	if _again >= 0.0:
		_again = maxf(_again, MERCY)

# ─── 지휘 ───

func _physics_process(delta: float) -> void:
	hot = maxf(0.0, hot - delta * 5.0)
	if calm or stage.falling or FinalRun.chapter >= BAG.size():      # 셋째 장부터는 FinalBare 가 스스로 움직인다
		return
	var late: bool = hands[0].late or hands[1].late      # 멀리서 오는 팔이 예고를 시작할 때까지 싸움의 박자도 기다린다
	_follow_up(0.0 if late else delta)
	_rouse(delta)
	if late:
		return
	_wait -= delta * BRISK
	if _wait > _early() or head.act != FinalHead.Act.HOVER or GameState.is_dead():
		return
	if _cues.is_empty():
		_deal()
	if _occupied():
		return
	if stage.train.running and stage.on_ground():      # 바닥의 선로에 VEIL 이 부른 열차가 달린다. 그 위의 요원을 노리는 팔은 다 지나간 다음에 움직인다
		return
	_defer()
	if _play(_cues[0]):
		var blow: bool = _is_blow(_cues.pop_front())
		if blow and _cues.size() > 1 and _is_blow(_cues[0]) and (hands[0].broken or hands[1].broken):      # 한 팔로는 둘을 잇달아 치는 데 두 배가 걸린다. 하나만 치고 장치를 부린다
			_cues.pop_front()

# 장치를 부리지 않고 팔로 치는 일인가.
func _is_blow(cue: Array) -> bool:
	return stage.work_of(str(cue[0])) == null

# 다음에 부릴 장치. 배선 고리의 등이 미리 흐리게 켜진다. 한 팔만 남았으면 짝 가운데 하나만 부리므로 그 등만 켠다.
func next() -> Array:
	for cue: Array in _cues:
		if _is_blow(cue) or (_blind and cue == GUN):
			continue
		if cue.size() > 1 and (hands[0].broken or hands[1].broken):
			return [cue[1] if cue[0] == GUN[0] else cue[0]]
		return cue
	return []

# 요원과 같은 쪽에 있는 팔의 번호
func _near() -> int:
	return 0 if stage.feet().x < 640.0 else 1

# 아직 움직이는 장치가 있어 다음 일을 시작할 수 없는가. 열차가 비키기를 기다리는 추처럼, 제때보다 늦게 끝나는 장치가 있다.
# 포탑은 요원이 발판 뒤에 숨으면 쏘지 못한다. 그래서 포탑이 켜져 있는 동안에는 남은 팔이 숨은 자리를 쳐서 나오게 한다.
# 장치를 빼앗긴 팔이 맞을 때까지도 기다린다. 남은 팔이 앞을 막으면 갚아 주는 때가 늦어지고, 요원은 피하느라 그것을 보지 못한다.
func _occupied() -> bool:
	for w in stage.works:
		if w.st in [FinalWork.S.PULSE, FinalWork.S.ACT] and not (w.aims and _is_blow(_cues[0])) or w.owed() and w.t < OWED:
			return true
	return false

# 포탑은 두 팔이 다 성할 때에 요원과 같은 쪽의 것만 부린다. 숨은 자리를 쳐 줄 팔이 없으면 포탑은 할 일이 없고, 먼 쪽의 포탑에서는 거의 아무 데도 보이지 않는다.
# 그쪽 팔이 바쁘거나 요원이 발판 뒤에 있으면 다음 차례를 먼저 한다.
func _defer() -> void:
	if _cues[0] != GUN:
		return
	var h: FinalHand = hands[_near()]
	var able: bool = h.idle() and not h.other().broken
	_blind = not able or (_put_off < PUT_OFF and not (stage.agent().is_on_floor() and stage.gun.can_see(h.way)))
	if able:
		_put_off = _put_off + 1 if _blind else 0
	if _blind:
		if _cues.size() < 2:
			_deal()
		_cues.insert(1, _cues.pop_front())

# 다음 바퀴를 짠다. 장치 사이마다 손으로 치는 일을 둘씩 끼운다.
func _deal() -> void:
	var c: int = FinalRun.chapter
	var works: Array = (BAG[c] as Array).duplicate()
	for i in range(works.size() - 1, 0, -1):
		var j: int = dice.randi_range(0, i)
		var one: Variant = works[i]
		works[i] = works[j]
		works[j] = one
	if works[0] == _last:
		works.push_back(works.pop_front())
	for w: Array in works:
		if w == GUN and _cues.has(GUN):       # 지난 바퀴에 미뤄 둔 포탑이 아직 기다린다
			continue
		var blows: Array = (BLOWS[c] as Array)[dice.randi_range(0, (BLOWS[c] as Array).size() - 1)]
		for b: String in blows:
			_cues.append([b])
		_cues.append(w)
	_last = works[-1]

# 요원과 같은 쪽의 팔이 먼저 맡고, 그 팔이 일하고 있으면 다른 팔이 맡는다. 두 팔이 한가운데에서 엇갈리지 않고, 부리는 장치의 매듭도 닿는 거리에 있다.
func _hand() -> FinalHand:
	var near: int = _near()
	if hands[near].idle():
		return hands[near]
	return hands[1 - near] if hands[1 - near].idle() else null

# 다음 일을 맡을 팔이 먼 데 있으면 그만큼 일찍 떠나보낸다. 치는 박자가 팔이 오는 길이만큼 늘어지지 않는다.
func _early() -> float:
	var h: FinalHand = null if _cues.is_empty() else _hand()
	return h.lag(str((_cues[0] as Array)[0])) if h != null and stage.work_of(str((_cues[0] as Array)[0])) == null else 0.0

# 낱말 하나를 한다. 아직 할 수 없으면 false 를 주고 다음 프레임에 다시 묻는다.
func _play(cue: Array) -> bool:
	var what: String = str(cue[0])
	if stage.work_of(what) != null:
		return _pull(cue)
	var h: FinalHand = _hand()
	if h == null:
		return false
	var c: int = FinalRun.chapter
	match what:
		"slam":
			if not _strike(h):
				return false
			_wait = 1.25 if c == 0 else 1.0
		"pair":
			if not _strike(h):
				return false
			_second = 0.62
			_wait = 1.75
		"sweep":
			if not stage.on_ground():
				if not _strike(h):
					return false
				_wait = 1.25
			elif _sweep(h):
				_wait = 1.5
			else:
				return false
		"line":
			if not _string(h):
				return false
			_wait = 1.6
		"twice":
			if not _string(h):
				return false
			_again = FinalHand.SETTLE_T + FinalHand.DIM_T + FinalHand.BURN_T + 0.2
			_wait = 2.9
	return true

func _strike(h: FinalHand) -> bool:
	if stage.can_drop():
		h.slam(PLANT[FinalRun.chapter])
	elif stage.on_ground():
		return not stage.train.running and _sweep(h)
	else:
		return _string(h)
	return true

# 요원에게서 먼 쪽 끝에서 쓴다. 그쪽 손이 성하면 그 손이 맡는다. 다른 팔이 바닥을 쓸거나 케이블을 걸고 있으면 끝날 때까지 기다린다.
func _sweep(h: FinalHand) -> bool:
	var far: int = 1 if stage.feet().x < 640.0 else 0
	if hands[far].idle():
		h = hands[far]
	if h.other().act in [FinalHand.Act.WIND, FinalHand.Act.SWEEP, FinalHand.Act.SPAN]:
		return false
	h.sweep(1 if far == 0 else -1)
	return true

# 두 손이 다 성하면 양쪽에서 걸고, 한 손뿐이면 벽에 건다. 다른 팔이 바닥을 쓸러 방의 끝에 가 있으면 다 지나갈 때까지 기다린다.
# 쓰는 일과 거는 일은 모두 방의 끝에서 시작한다. 함께 시키면 두 팔이 한자리에서 서로 비키기를 기다리다가 싸움이 멎는다.
func _string(h: FinalHand) -> bool:
	if h.other().act in [FinalHand.Act.WIND, FinalHand.Act.SWEEP]:
		return false
	var at: Vector3 = stage.line_at()
	h.span(at, true)
	if h.other().idle():
		h.other().span(at, false)
	return true

func _follow_up(delta: float) -> void:
	if _second >= 0.0:
		_second -= delta
		if _second < 0.0:
			var h: FinalHand = _hand()
			if (h == null or not _strike(h)) and not (hands[0].broken and hands[1].broken):      # 노는 팔이 생길 때까지 기다린다
				_second = 0.0
	if _again >= 0.0:
		_again -= delta
		if _again < 0.0:
			var h: FinalHand = _hand()
			if (h == null or not _string(h)) and not (hands[0].broken and hands[1].broken):
				_again = 0.0

# 가운데 발판은 어느 장치도 닿지 않는 자리다. 첫째 장에서는 숨을 고르는 곳으로 두고, 둘째 장에서는 오래 머물면 남는 손이 내려친다.
func _rouse(delta: float) -> void:
	var at: Vector2 = stage.feet()
	var busy: bool = hands[0].work != null or hands[1].work != null
	if FinalRun.chapter == 1 and busy and head.act == FinalHead.Act.HOVER and absf(at.x - 640.0) < 154.0 and absf(stage.under(at) - FinalDeck.AT.z) < 2.0:
		_camp += delta
	else:
		_camp = maxf(0.0, _camp - delta * 2.0)
	if _camp >= PERCH:
		var h: FinalHand = _hand()
		if h != null and _strike(h):
			_camp = -1.4

func _pull(cue: Array) -> bool:
	var both: bool = hands[0].idle() and hands[1].idle()
	if cue.size() > 1 and not both and not hands[0].broken and not hands[1].broken:      # 두 팔이 다 성하면 함께 부린다. 치던 팔이 돌아오기를 기다린다
		return false
	var used: int = 0
	for name: String in cue:
		var w: FinalWork = stage.work_of(name)
		if w.busy():
			return used > 0
		var h: FinalHand = _hand()
		if h == null:
			if used == 0:
				return false
			break
		if w.aims and cue.size() > 1 and not both:      # 한 팔만 남았으면 포탑을 빼고 짝만 부린다
			continue
		h.tug(w, CUTS[FinalRun.chapter])
		head.glance(w.knot.global_position, 0.8)
		stage.on_tug(w)
		used += 1
		_wait = maxf(_wait, w.lead + 0.3 if w.aims else w.lead + w.span + w.tail * 0.6)
	return true
