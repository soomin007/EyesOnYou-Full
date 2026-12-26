class_name FinalWork
extends Node2D

# 보스가 케이블로 부리는 장치의 바탕. 장치 다섯(FinalSteam, FinalGun, FinalTrain, FinalSpark, FinalWeight)이 물려받는다.
# 정비 팔이 케이블을 잡아채면 빛이 장치로 흐르고(PULSE), 장치가 움직이고(ACT), 잦아든다(EASE). 그동안 꽂힌 플러그(FinalKnot)가 총알에 맞는다.
# 플러그가 뽑히면 VEIL 이 장치를 이어받는다(TAKEN). 되찾으려고 뻗은 집게가 장치를 쥐면 그 장치가 집게를 친다(STRIKE).
# 돌릴 수 있는 포탑은 집게가 오기를 기다리지 않는다. 달아나는 팔을 찾아 겨누어 친다.
# 요원이 막 1과 막 2의 끝에서 끊기로 한 장치(kept)에는 VEIL 이 손대지 않는다. 집게가 뽑힌 플러그를 도로 던져 꽂으면 끊긴 장치에서 합선이 나고,
# 전기가 케이블을 거슬러 올라가 그것을 쥔 집게를 태운다(FinalSurge). 포탑은 꽂히기를 기다리지 않고 뽑히는 순간에 합선이 난다. 때와 피해는 맡긴 판과 같다.
#
# 층마다 장치가 하나다. 장치를 피해 간 층에서 곧장 쏘면 그 장치의 플러그가 맞는다.
#   증기  바닥의 기둥 사이, 벽의 밸브         열차  아래 발코니, 벽 앞의 신호함
#   방전  위 발코니, 벽의 변압기             포탑  맨 위 발판, 벽의 포탑
#   추    바닥, 내려온 추의 옆면

enum S { REST, PULSE, ACT, EASE, TAKEN, STRIKE }

const FLOW: float = 0.55                 # 잡아챈 집게에서 플러그까지 빛이 흐르는 시간. 이때부터 플러그가 맞는다
const LEAP: float = 660.0                # 끊긴 소켓에서 전기가 튀는 거리. 방의 한가운데까지 닿는다
const SHOWN: float = 0.70                # 집게가 플러그를 집은 뒤 장치에 맞기까지의 가장 짧은 시간
const VIOLET: Color = Color(0.72, 0.42, 1.0)
const CYAN: Color = Color(0.40, 0.88, 1.0)

var stage: FinalStage = null
var side: int = -1                       # 이번에 부리는 쪽. -1 은 왼쪽, 1 은 오른쪽
var st: int = S.REST
var t: float = 0.0                       # 지금 하는 일에 들어선 뒤로 흐른 시간
var id: String = ""                      # FinalRing.ORDER 의 이름
var hand: FinalHand = null               # 케이블을 쥔 팔
var knot: FinalKnot = null               # 총알에 맞는 자리
var wires: Array[FinalWire] = []         # 왼쪽과 오른쪽의 케이블. 셋째 장부터는 없다
var wire: FinalWire = null               # 이번에 부리는 케이블
var hits_to_cut: int = 2
var lead: float = 1.2                    # 당긴 뒤 장치가 움직이기까지
var span: float = 1.8                    # 움직이는 시간
var tail: float = 0.8                    # 잦아드는 시간. 매듭은 아직 열려 있다
var bite: float = 0.35                   # 손이 장치를 쥔 뒤 장치가 치기까지
var after: float = 0.55                  # 친 다음 장치가 쉬기까지
var kept: bool = false                   # 요원이 끊기로 한 장치인가. 승강장에서 VEIL 이 손대지 않겠다고 약속했다
var short_t: float = 1.5                 # 그런 장치에 플러그를 도로 던진 다음 전기가 집게에 닿기까지
var _shorted: bool = false               # 도로 꽂힌 플러그에서 합선이 났다
var aims: bool = false                   # 팔이 어디에 있든 겨누어 칠 수 있는가. 그러면 팔은 이리로 오지 않고 달아난다
var _bitten: bool = false

# ─── 장치마다 다른 것 ───

func build() -> void:
	pass

func knot_of(_which: int) -> FinalKnot:
	return null

# 플러그가 꽂히는 쇠고리의 자리.
func ring_of(which: int) -> Vector2:
	return knot_of(which).position

# 손이 당겼다.
func on_pull() -> void:
	pass

# 예고. k 는 0 에서 1 로 간다.
func warn(_k: float, _delta: float) -> void:
	pass

func go() -> void:
	pass

func act(_delta: float) -> void:
	pass

# 움직임을 멈춘다. 때가 되어 멈출 때도, 매듭이 끊겨 멈출 때도 부른다.
func halt() -> void:
	pass

func wane(_delta: float) -> void:
	pass

# 쉬는 동안. 싸움이 갑자기 멎어도 뿜던 김과 흐르던 전기는 여기서 마저 잦아든다.
func settle(_delta: float) -> void:
	pass

# 뽑힌 플러그를 집으려는 집게가 내려설 자리.
func grab() -> Vector2:
	return Vector2(640.0, FinalStage.FLOOR)

# 뽑힌 플러그가 떨어져 눕는 자리. 집게가 grab 에 내려서면 바깥쪽 갈고리에 닿는다.
func lies_at() -> Vector2:
	return grab() + Vector2(FinalHand.PLUG.x * float(side), 0.0)

# 집은 플러그를 도로 꽂으려고 집게가 나르는 끝자리. 여기에 다 닿는 때에 장치가 친다.
func mend_at() -> Vector2:
	return grab()

# 집은 플러그를 소켓 쪽으로 나른 정도(0~1). 1 이 되는 때가 장치에 맞는 때라서, 팔이 멈춰 서서 맞기를 기다리는 일이 없다.
func carried() -> float:
	var whole: float = maxf(SHOWN, bite) - FinalHand.PICK_T
	var left: float = bite - t if st == S.STRIKE else bite + maxf(SHOWN - bite - hand.t, 0.0)
	return clampf(1.0 - left / whole, 0.0, 1.0)

# from 에서 플러그를 집은 집게가 지금 있을 자리. 갈수록 서두른다.
func carry(from: Vector2) -> Vector2:
	return from.lerp(mend_at(), pow(carried(), 1.25))

# 이어받은 장치가 손을 치기 시작한다. bite 초 뒤에 land 가 불린다.
func turn_on_hand(_h: FinalHand) -> void:
	pass

func land(_h: FinalHand) -> void:
	pass

# 손이 부러진 다음에 할 일.
func after_bite() -> void:
	pass

# VEIL 이 셋째 장에서 이 장치로 at 을 친다. 칠 수 없는 자리면 false 를 준다.
func fire_at(_at: Vector2) -> bool:
	return false

# 요원이 끊은 장치의 플러그가 뽑혔다.
func backfire() -> void:
	pass

# ─── 거슬러 오르는 전기 ───

# 집게가 뽑힌 플러그를 도로 던져 꽂는다. 끊긴 장치라서 꽂히는 순간 합선이 난다.
func _replug() -> void:
	_shorted = false
	if wire != null:
		wire.grab(hand)

# 셋째 장에는 케이블이 없다. 끊긴 장치의 소켓에 남은 전기가 at 으로 튄다. VEIL 이 시킨 일이 아니라서 하늘빛은 없다.
func leap(at: Vector2) -> bool:
	var from: Vector2 = ring_of(-1 if at.x < 640.0 else 1)
	if from.distance_to(at) > LEAP:
		return false
	for i in 4:
		Fx.electric_arc(stage.host, from + Vector2(0.0, -9.0 + 6.0 * float(i)), at + Vector2(-20.0 + 13.0 * float(i), 6.0 * float(i) - 9.0), VIOLET if i % 2 == 0 else FinalSurge.HOT)
	Fx.spark_shower(stage.host, from, 1.4, FinalSurge.HOT)
	FxLight.flash(from, FinalSurge.HOT, 2.6, 380.0, 0.4, 60.0, 5.0)
	SfxPlayer.play_at("spike_hit", at, 5.0, 0.9, "arc_hit")
	return true

# 소켓에서 합선이 나고, 전기가 secs 초 만에 케이블을 거슬러 올라가 집게에 닿는다. VEIL 이 이어받는 소리는 나지 않는다.
func short_out(secs: float) -> void:
	var at: Vector2 = ring_of(side)
	stage.host.add_child(FinalSurge.of(self, secs))
	SfxPlayer.play_at("spike_hit", at, 5.0, 0.9, "arc_hit")
	SfxPlayer.play_at("thread_burn", at, 0.0, 0.72)
	Fx.spark_shower(stage.host, at, 1.8, FinalSurge.HOT)
	FxLight.flash(at, FinalSurge.HOT, 3.0, 440.0, 0.5, 60.0, 5.0)

# 집게에 닿았다.
func _scorch(h: FinalHand) -> void:
	var at: Vector2 = h.seen()
	SfxPlayer.play_at("spike_hit", at, 6.0, 0.8, "arc_hit")
	for i in 6:
		var out := Vector2.from_angle(TAU * float(i) / 6.0 + 0.4)
		Fx.electric_arc(stage.host, at + out * 16.0, at + out * 78.0, VIOLET if i % 2 == 0 else FinalSurge.HOT)
	Fx.spark_shower(stage.host, at, 2.2, VIOLET)
	FxLight.flash(at, FinalSurge.HOT, 3.4, 620.0, 0.6, 60.0, 4.0)
	h.drag(Vector2(-90.0 * float(side), 330.0))      # 맞은 쪽으로 조금 밀리며 늘어진다

# ─── 차례 ───

# 총알에 맞는 자리가 지금 화면에 보이는 가운데. 오르내리는 추는 두 틱 사이를 이어 그려지므로 따로 센다.
func seen_at() -> Vector2:
	return knot.global_position

func setup(s: FinalStage) -> void:
	stage = s
	kept = int(GameState.held.get(id, 0)) == 2
	build()
	if kept and not aims:
		bite = short_t
	if stage.ring == null:
		return
	for which: int in [-1, 1]:
		var w: FinalWire = FinalWire.of(s, FinalRing.ORDER.find(id), which, ring_of(which))
		s.host.add_child(w)
		wires.append(w)

# 구운 방에 들어 있는 부품 하나를 꺼내 이 장치의 밑에 놓는다. 구운 그림을 쓰지 않으면 null 이고, 그때는 _draw 가 네모로 그린다.
func bit(who: String, at: Vector2, z: int) -> Node2D:
	return part_of(self, who, at, z)

static func part_of(under: Node, who: String, at: Vector2, z: int) -> Node2D:
	var n: Node2D = BakedRoom.live.loose(who) if BakedRoom.live != null else null
	if n != null:
		n.position = at
		n.z_index = z
		under.add_child(n)
	return n

# 장치를 VEIL 이 쥐고 있는가.
func taken() -> bool:
	return st in [S.TAKEN, S.STRIKE]

func busy() -> bool:
	return st != S.REST

# 플러그가 뽑혔고 아직 팔을 치지 않았는가.
func owed() -> bool:
	return taken() and not _bitten

# 케이블의 빛이 장치에 닿은 정도(0~1). 케이블을 그리는 쪽이 읽는다.
func flow() -> float:
	match st:
		S.PULSE:
			return clampf(t / FLOW, 0.0, 1.0)
		S.ACT, S.TAKEN, S.STRIKE:
			return 1.0
		S.EASE:
			return 1.0 - clampf(t / tail, 0.0, 1.0)
	return 0.0

# 플러그를 뽑을 수 있는 시간이 얼마나 남았는가. 쏠 자리의 표시가 읽는다.
func left_t() -> float:
	match st:
		S.PULSE:
			return lead - t + span + tail
		S.ACT:
			return span - t + tail
		S.EASE:
			return tail - t
	return 0.0

func pull(h: FinalHand, which: int, hits: int) -> void:
	hand = h
	side = which
	hits_to_cut = hits
	st = S.PULSE
	t = 0.0
	knot = knot_of(which)
	_bitten = false
	if not wires.is_empty():
		wire = wires[0 if which < 0 else 1]
		wire.grab(h)
	on_pull()

func _physics_process(delta: float) -> void:
	if stage == null or stage.falling:
		return
	if st == S.REST:
		settle(delta)
		return
	t += delta
	if wire != null and not taken():
		wire.light = flow()
	match st:
		S.PULSE:
			if t >= FLOW and not knot.open:
				knot.tie(hits_to_cut)
				if not knot.cut.is_connected(_on_cut):
					knot.cut.connect(_on_cut)
					knot.jolted.connect(_on_jolt)
				SfxPlayer.play_at("letter_pluck", knot.global_position, 7.0, 1.0)
			warn(clampf(t / lead, 0.0, 1.0), delta)
			if t >= lead and ready_to_go():
				st = S.ACT
				t = 0.0
				go()
		S.ACT:
			act(delta)
			if t >= span:
				halt()
				st = S.EASE
				t = 0.0
		S.EASE:
			wane(delta)
			if t >= tail:
				_let_go()
		S.TAKEN:
			wane(delta)
			if caught():
				st = S.STRIKE
				t = 0.0
				if kept and not aims:
					_replug()
				else:
					turn_on_hand(hand)
		S.STRIKE:
			wane(delta)
			if kept and not aims and not _shorted and t >= FinalWire.THROW_T:
				_shorted = true
				short_out(bite - t)
			if not _bitten and t >= bite:
				_bitten = true
				if wire != null:
					wire.reel(-7.0 * float(side))
				if kept:
					_scorch(hand)
				else:
					land(hand)
				stage.boss.bitten(hand, self)
			if t >= bite + after:
				_rest()

# 예고를 마친 장치가 움직여도 되는가. 열차는 선로가 비기를 기다린다.
func ready_to_go() -> bool:
	return true

# 플러그를 집으려는 집게가 지금 내려와도 되는가. 내려와서 기다리면 맞아 주러 온 것처럼 보인다. 바닥에서 집는 장치는 열차가 다 지나갈 때까지 발판의 뒤에서 기다린다.
func open_to(_h: FinalHand) -> bool:
	return grab().y <= FinalTrain.ROOF or not stage.track_busy()

# 손이 쥐었을 때 장치가 칠 채비가 되었는가. 플러그를 집어 장치 쪽으로 내미는 것이 보인 다음에 친다. 바닥에서 쥐는 장치는 달리는 열차가 다 지나간 다음에 친다.
func ready_to_bite() -> bool:
	return hand.t >= SHOWN - bite and (not stage.train.running or grab().y <= FinalTrain.ROOF)

# 이어받은 장치가 이제 칠 수 있는가.
func caught() -> bool:
	if kept and not aims:
		return hand.t >= FinalHand.FLING_T
	return hand.act == FinalHand.Act.GRIP and ready_to_bite()

func _on_jolt() -> void:
	if wire != null:
		wire.jolt()
	Fx.spark_shower(stage.host, ring_of(side), 0.8, VIOLET)

func _on_cut() -> void:
	if not (st in [S.PULSE, S.ACT, S.EASE]):
		return
	halt()
	st = S.TAKEN
	t = 0.0
	if wire != null:
		wire.cut(signf(ring_of(side).x - stage.feet().x), self)
	stage.on_cut(self)
	if kept:
		backfire()

# 보스가 케이블을 놓았다. 장치는 하던 일을 마치고 쉰다.
func _let_go() -> void:
	knot.loose()
	if hand != null:
		hand.slack()
	_rest()

func _rest() -> void:
	st = S.REST
	t = 0.0
	hand = null
	if wire != null:
		wire.light = 0.0
		wire.let_go()
		wire = null

# 장이 바뀌거나 보스가 쓰러져 싸움이 멎었다.
func drop() -> void:
	if st == S.REST:
		return
	halt()
	if knot != null:
		knot.loose()
	_rest()
