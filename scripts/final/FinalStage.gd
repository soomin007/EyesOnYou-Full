class_name FinalStage
extends TrialHall

# 최종 보스전의 방, 중앙 배선실(route_core_recovery). 설계는 docs/design/final_boss.md 에 있다.
# 여기는 무대와 장의 차례만 맡는다. 보스의 지휘는 FinalBoss, 셋째 장의 보스는 FinalBare, 끝 장면은 FinalClose, 나가는 길은 FinalExit 가 맡는다.
# 쓰러지면 본편의 사망 화면을 거쳐 이 방이 다시 열리고, 그 장의 처음부터 다시 한다(FinalRun).

const FLOOR: float = 596.0               # 밟는 윗면의 높이. 바닥, 아래 발코니, 매단 디딤판, 위 발코니와 가운데 발판, 맨 위 발판
const LOW: float = 500.0
const STEP: float = 452.0
const HIGH: float = 404.0
const TOP: float = 308.0
const GUN: float = 31.0                  # 발에서 총구까지
const WALL: float = 40.0                 # 양쪽 벽의 두께. 아래 발코니보다 낮은 곳은 터널이라 뚫려 있다
const THICK: float = 24.0                # 발판의 두께
const REACH: float = FinalHand.WIDE * 0.5 + 2.0      # 내려오는 집게의 반 너비
const LIP: float = 22.0                  # 발판의 앞 모서리가 요원의 줄에서 나와 있는 깊이. 구운 방(tools/bake/parts/Loom.gd)과 같다
const RAIL: float = 56.0                 # 두 팔이 매달린 레일의 밑면. 요원의 머리가 여기에 닿는다

const PATIENCE: float = 20.0             # 이만큼 케이블을 하나도 끊지 못하면 VEIL 이 방법을 짚어 준다
const FALLS: int = 2                     # 같은 장에서 이만큼 쓰러져도 짚어 준다
# 싸우는 방법을 알려 주는 말. 한 번 들으면 판이 바뀌어도 다시 하지 않는다. 나머지 말은 한 판에 한 번씩 한다.
const LESSONS: Array[String] = ["tug", "cut", "down", "gaze", "blocked", "draw"]

static var live: FinalStage = null

var boss: FinalBoss = null
var bare: FinalBare = null
var close: FinalClose = null
var deck: FinalDeck = null
var ring: FinalRing = null               # 배선 고리. 셋째 장부터는 없다
var steam: FinalSteam = null
var gun: FinalGun = null
var train: FinalTrain = null
var spark: FinalSpark = null
var weight: FinalWeight = null
var works: Array[FinalWork] = []
var marks: FinalMarks = null
var scene: bool = true                   # 장이 넘어가는 장면. 그동안에는 다치지 않는다
var bar: BossBar = null
var way_out: FinalExit = null            # 오른쪽 터널로 나가는 길
var _pads: Array[Rect2] = []             # 맵 자료의 발판. 윗면이 position.y 다
var _dry: float = 0.0                    # 케이블을 끊지 못하고 흐른 시간
var _wasted: int = 0                     # 셋째 장에서 발판에 막힌 탄
var voice: FinalVoice = null             # 옛 VEIL 의 말. 큰 글씨로 방에 떠오른다
var voice_at: Array = [Vector2(640.0, 412.0), 0, 760.0]      # 그 말의 자리, 맞추는 쪽(FinalVoice.say), 폭
var _said: Dictionary = {}               # 이 방을 연 뒤로 하려고 꺼낸 말. 방을 다시 열어도 남는 것은 spoke 가 적는다

func told() -> Dictionary:
	return _said

# 화면 가장자리의 빛. VEIL 이 끊기면 꺼지고, 돌아오면 다시 켜진다.
func rim(a: float, tone: Color = VeilSight.CALM) -> void:
	var sight: VeilSight = host.veil_beats._veil_sight
	if sight != null:
		sight.rim = a
		sight.tone = tone

func speaker() -> FinalVoice:
	if voice == null:
		voice = FinalVoice.new()
		host.add_child(voice)
	return voice

func _other_says(line: String, secs: float) -> void:
	SfxPlayer.play("veil_subtitle_in", 0.0, 0.72)
	speaker().say(line, voice_at[0], int(voice_at[1]), float(voice_at[2]), secs)

# 끝 장면에서는 두 VEIL 의 말이 겹친다. 켜 두면 한쪽이 말을 꺼내도 다른 쪽의 말은 그대로 남는다(FinalClose).
var apart: bool = false

func _clear_words() -> void:
	if not apart:
		super()
	if voice != null:
		voice.leave()

func say(key: String, line: String, secs: float, urgent: bool = false, who: String = "veil") -> void:
	if not GameState.knows("final_" + key) and not ("final_" + key) in GameState.said_this_run:
		super(key, line, secs, urgent, who)

func spoke(key: String) -> void:
	if key in LESSONS:
		GameState.learn("final_" + key)
	else:
		GameState.said_this_run.append("final_" + key)

# ─── 방을 여는 일 ───

# 적이 없는 방이라, 그대로 두면 본편이 들어서자마자 다 쓰러뜨린 것으로 친다. 끝은 여기서 낸다(over).
func place() -> bool:
	host._goal_type = "SEQUENCE"
	host.subtitles.low = true                    # 위쪽 가운데에는 보스의 얼굴이 있다. 들어서며 하는 말보다 먼저 정한다
	return true

func greets() -> bool:
	return FinalRun.chapter == 0 and FinalRun.tries == 0

# 싸우는 동안에는 기술을 고르는 창을 띄우지 않는다.
func busy() -> bool:
	return way_out == null or not way_out.open

func open_room() -> bool:
	live = self
	for pack in host._map_data.get("sounds", []):
		SfxPlayer.bring(str(pack))
	if host.veil_beats._veil_sight != null:
		host.veil_beats._veil_sight.clear_up()
	for d: Dictionary in host._map_data.get("platforms", []):
		var at: Vector2 = d["pos"]
		_pads.append(Rect2(at.x - float(d["w"]) * 0.5, at.y - THICK * 0.5, float(d["w"]), THICK))
	for x: float in [WALL * 0.5, 1280.0 - WALL * 0.5]:
		_block(Rect2(x - WALL * 0.5, -400.0, WALL, LOW + 400.0))
	for x: float in [-60.0, 1280.0]:              # 터널 속으로는 화면 밖까지 들어가지 못한다
		_block(Rect2(x, LOW, 60.0, 200.0))
	_block(Rect2(WALL, RAIL - 40.0, 1280.0 - WALL * 2.0, 40.0))      # 팔의 등을 딛고 뛰면 머리가 화면 밖으로 나갔다
	if FinalRun.chapter < 2:
		deck = FinalDeck.of()
		deck.dents = FinalRun.chapter
		host.add_child(deck)
		ring = FinalRing.new()
		ring.stage = self
		host.add_child(ring)
	steam = _put(FinalSteam.new(), "steam")
	gun = _put(FinalGun.new(), "gun")
	train = _put(FinalTrain.new(), "train")
	spark = _put(FinalSpark.new(), "spark")
	weight = _put(FinalWeight.new(), "weight")
	if FinalRun.chapter >= 2:
		weight.snap_off(true)
	boss = FinalBoss.new()
	host.add_child(boss)
	boss.setup(self)
	marks = FinalMarks.new()
	marks.stage = self
	host.add_child(marks)
	var steps: Array = []
	for i in 3:
		steps.append(float(FinalRun.ENDS[i]) / float(FinalRun.TOUGH))
	bar = BossBar.of("VEIL-1", Color(0.82, 0.66, 1.0), Color(0.66, 0.36, 1.0), steps)
	host.hud.strip.add_child(bar)
	host.hud.strip.move_child(bar, 0)
	bar.start_at(float(boss.hp) / float(FinalRun.TOUGH))
	way_out = FinalExit.new()
	way_out.stage = self
	host.add_child(way_out)
	if OrientationGuard.is_touch_device():      # 폰은 단추가 바닥을 가리지 않게 방을 위로 밀어 그린다. 높이 뜬 보스가 화면 위의 두 칸 뒤로 들어가므로 칸을 줄인다
		host.hud.slim()
	_clear_corner(FinalRun.chapter < 2)
	var p: Player = agent()
	p.damaged.connect(func() -> void:
		FinalRun.hurt += 1
		boss.breathe()
		quake(7.0, 0.26))
	dawn()
	_begin(FinalRun.tries > 0)
	return FinalRun.done.is_valid()           # 디버그의 연습장으로 열었으면 연습장의 판이 뜨게 둔다

# 폰의 일시정지 단추는 오른쪽 포탑을 덮는다. 포탑을 쏘아야 하는 장에서는 보스의 체력 줄 옆으로 옮겨 둔다.
func _clear_corner(on: bool) -> void:
	for c in host.get_children():
		if c is TouchControls:
			(c as TouchControls).put_pause(Vector2(186.0, 62.0) if on else TouchControls.PAUSE_AT)

func _put(w: FinalWork, id: String) -> FinalWork:
	w.id = id
	host.add_child(w)
	w.setup(self)
	w.z_index = 0
	works.append(w)
	return w

func _block(r: Rect2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_to_group("boundary_wall")
	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = r.size
	col.shape = box
	body.add_child(col)
	body.position = r.get_center()
	host.add_child(body)

func _exit_tree() -> void:
	if live == self:
		live = null
		Engine.time_scale = 1.0
		BgmPlayer.set_extra_attenuation_db(0.0)

func work_of(id: String) -> FinalWork:
	match id:
		"steam":
			return steam
		"gun":
			return gun
		"train":
			return train
		"spark":
			return spark
		"weight":
			return weight
	return null

# ─── 요원과 방의 자리 ───

func agent() -> Player:
	return host.player as Player

func feet() -> Vector2:
	return host.player.global_position

# 요원의 몸이 차지한 네모.
func frame() -> Rect2:
	var at: Vector2 = feet()
	return Rect2(at.x - 14.0, at.y - 56.0, 28.0, 56.0)

# 지금 있는 발판들. 가운데 발판은 부서지기도 하고 추는 오르내린다.
func pads() -> Array[Rect2]:
	var out: Array[Rect2] = _pads.duplicate()
	if is_instance_valid(deck) and not deck.is_queued_for_deletion():
		out.append(Rect2(FinalDeck.AT.x, FinalDeck.AT.z, FinalDeck.AT.y - FinalDeck.AT.x, THICK))
	if not weight.gone:
		for i in 2:
			out.append(Rect2(FinalWeight.XS[i] - FinalWeight.BODY.x * 0.5, weight.tops[i], FinalWeight.BODY.x, FinalWeight.BODY.y))
	return out

# at 의 발밑에 있는 바닥의 높이.
func under(at: Vector2) -> float:
	var best: float = FLOOR
	for r in pads():
		if r.position.y >= at.y - 10.0 and at.x > r.position.x - 14.5 and at.x < r.end.x + 14.5:
			best = minf(best, r.position.y)
	return best

func on_ground() -> bool:
	return under(feet()) >= FLOOR - 1.0

# 요원이 선 층을 x 에서 내려치려는 손이 떠 있을 높이.
func hover_over(x: float) -> float:
	var down: float = under(feet())
	return maxf(down - FinalHand.OVER, maxf(_roof(x, down) + FinalHand.TALL + 8.0, 84.0))

# 손이 x 에서 y 부터 곧장 떨어지면 처음 닿는 윗면.
func land_under(x: float, y: float) -> float:
	var best: float = FLOOR
	for r in pads():
		if r.position.y >= y - 1.0 and r.end.x > x - REACH and r.position.x < x + REACH:
			best = minf(best, r.position.y)
	return best

# 손의 너비 안에서 down 위를 막고 있는 가장 낮은 밑면.
func _roof(x: float, down: float) -> float:
	var low: float = -1000.0
	for r in pads():
		if r.end.y < down - 1.0 and r.end.x > x - REACH and r.position.x < x + REACH:
			low = maxf(low, r.end.y)
	return low

# 요원이 선 층의 x 위가 손이 내려칠 만큼 비어 있는가.
func open_over(x: float) -> bool:
	var down: float = under(feet())
	return down - _roof(x, down) >= 150.0

func can_drop() -> bool:
	return open_over(clampf(feet().x, 96.0, 1184.0))

# 열차가 다니고 있거나 곧 들어온다.
func track_busy() -> bool:
	return train.running or train.st == FinalWork.S.PULSE

# 팔이나 추가 선로에 내려와 있는가. own 은 세지 않는다.
func track_blocked(own: FinalHand = null) -> bool:
	if weight.low():
		return true
	for h in boss.hands:
		if h != own and h.low():
			return true
	return false

# 요원이 선 층에 실을 건다면 어디인가. 왼쪽 끝, 오른쪽 끝, 높이. 벽에서 벽까지 뻗되, 그 높이에 추나 발판이 있으면 거기에 묶는다.
func line_at() -> Vector3:
	var at: Vector2 = feet()
	var y: float = under(at) - 24.0
	for r in pads():                          # 바로 위로 발판의 윗면이 지나가면 그 위로 넘겨 건다. 추 위에 선 요원의 코앞에 집게가 오지 않는다
		if y > r.position.y - 3.0 and y < r.position.y + 10.0:
			y = r.position.y - 6.0
	var a: float = WALL if y < LOW else 0.0
	var b: float = 1280.0 - a
	for r in pads():
		if y > r.position.y - 3.0 and y < r.end.y + 3.0:
			if r.position.x > at.x:
				b = minf(b, r.position.x)
			elif r.end.x < at.x:
				a = maxf(a, r.end.x)
	return Vector3(a, b, y)

# ─── 치고 밀어내기 ───

# 요원을 한 번 때리고 push 로 날린다. 대시나 방금 맞은 무적으로 흘려보냈으면 false 다.
# parry 는 대시로 흘려보냈을 때 회복 조각을 주는 공격이라는 뜻이다. 박자가 정해진 장치는 주지 않는다.
func strike(push: Vector2, secs: float, parry: bool, by: String) -> bool:
	var p: Player = agent()
	if falling or scene or p.clear_protect or GameState.is_dead():
		return false
	var open: bool = p.invuln <= 0.0
	p.take_hit(1, parry, by)
	if open and not GameState.is_dead():
		p.apply_knockback(push, secs)
	return open

func toss(v: Vector2, secs: float) -> void:
	if not falling:
		agent().apply_knockback(v, secs)

# 단단한 것이 요원의 자리에 들어섰다. 가까운 옆으로 비켜 세운다.
func shove(r: Rect2) -> void:
	if not frame().intersects(r):
		return
	var p: Player = agent()
	var left: float = r.position.x - 15.5
	var right: float = r.end.x + 15.5
	var edge: float = WALL if p.global_position.y < LOW else 30.0
	var to: float = left if p.global_position.x < r.get_center().x else right
	if to < edge + 14.0:
		to = right
	elif to > 1280.0 - edge - 14.0:
		to = left
	p.global_position.x = to

# 곧 단단한 것이 놓일 자리에서 요원을 조금씩 밀어낸다. 한 번에 옮기는 shove 와 달리 걸어서 비켜난 것처럼 보인다.
func nudge(r: Rect2, delta: float) -> void:
	if frame().intersects(r):
		agent().global_position.x += (1.0 if feet().x >= r.get_center().x else -1.0) * 320.0 * delta

# ─── 매 프레임 ───

func tick(delta: float) -> void:
	if live != self or falling:
		return
	pass_time(delta)
	bar.fill.size.x = BossBar.W * float(boss.hp) / float(FinalRun.TOUGH)
	if scene:
		return
	FinalRun.secs += delta
	if FinalRun.chapter < 2:
		_dry += delta
		if (_dry > PATIENCE or FinalRun.tries >= FALLS) and _dry > 6.0 and _open_knot() != null:
			_dry = 0.0
			say("hint", "표시한 데를 쏘세요. 케이블이 거기 꽂혀 있어요.", 3.6)

func _open_knot() -> FinalKnot:
	for w in works:
		if w.knot != null and w.knot.open:
			return w.knot
	return null

# 요원이 쓰러졌다. 하던 것을 모두 멈추고, 쓰러지는 장면과 사망 화면은 본편에 맡긴다(StageDeath).
func fall() -> bool:
	falling = true
	FinalRun.falls += 1
	FinalRun.tries += 1
	FinalRun.want = "again"
	silence()
	if _thaw != null:
		_thaw.kill()                          # 느린 화면을 풀던 것이 쓰러지는 장면의 느린 화면까지 풀지 않게 한다
	return false

# ─── 장치와 케이블 ───

func on_tug(w: FinalWork) -> void:
	if not w.kept:
		say("tug", "표시한 플러그를 쏘면 뽑힙니다. 그다음은 제가 할게요.", 4.2, true)

func on_face_down() -> void:
	while saying("kept_word"):                   # 하던 말을 끊지 않는다. 얼굴은 5초 동안 내려와 있다
		if not await rest(0.1):
			return
	if boss.head.down():
		say("down", "머리가 내려왔습니다! 올라가기 전에 쏘세요!", 3.0, true)

# 셋째 장에서 눈이 방을 비추기 시작한다.
func on_gaze() -> void:
	say("gaze", "저 빛에 걸리면 바로 총알이 날아와요. 발판 밑에는 빛이 안 닿아요.", 3.0, true)

# 셋째 장에서 쏜 탄이 보스 앞의 발판에 막혔다.
func on_blocked() -> void:
	_wasted += 1
	if _wasted >= 4:
		say("blocked", "총알이 발판에 막힙니다. 옆으로 나와서 쏘세요.", 2.8)

func on_cut(w: FinalWork) -> void:
	FinalRun.cuts += 1
	_dry = 0.0
	w.hand.recoil()
	var at: Vector2 = w.ring_of(w.side)
	var push: float = signf(at.x - feet().x)
	boss.head.glance(at, 1.1)
	SfxPlayer.play_at("thread_cut", at)
	Fx.spark_shower(host, at, 2.0, FinalWork.VIOLET)
	Fx.electric_arc(host, at, at + Vector2(-push * 46.0, -58.0), FinalWork.VIOLET)
	Fx.shockwave(host, at, 110.0, FinalWork.VIOLET)
	FxLight.flash(at, FinalWork.VIOLET, 3.0, 420.0, 0.45, 70.0, 5.0)
	quake(5.0, 0.18)
	freeze(0.05)
	if w.kept:                                   # VEIL 은 손대지 않는다(FinalWork.backfire)
		return
	say("cut", "뽑혔습니다! 이제 이 장치로 저 팔을 치겠습니다.", 2.8, true)
	_reach(at)

# 장치가 팔을 부러뜨렸다. 요원이 끊은 장치에는 VEIL 이 손대지 않았는데도 팔이 탔다. 한 판에 한 번 그 까닭을 말한다.
func on_bitten(w: FinalWork) -> void:
	if not w.kept or not await rest(0.4) or scene:
		return
	say("kept_word", VeilDialogue.KEPT[w.id], 2.6)

# 플러그가 뽑힌 자리에 VEIL 이 접속한다. 그때부터 그 장치는 VEIL 의 것이다.
func _reach(at: Vector2) -> void:
	if not await rest(0.12):
		return
	SfxPlayer.play("veil_take")         # 켜지는 순간이 이 소리에 들어 있다. 본편의 배전함과 같은 소리다
	if not await rest(0.18):
		return
	FxLight.flash(at, FinalWork.CYAN, 2.6, 380.0, 0.5, 70.0, 5.0)
	Fx.shockwave(host, at, 80.0, FinalWork.CYAN)

# ─── 장의 차례 ───

func _begin(again: bool) -> void:
	match FinalRun.chapter:
		0, 1:
			if not again and FinalRun.chapter == 0:
				for h in boss.hands:
					h.welcome()
				while host.subtitles.wait_left(false) > 0.0:      # 방에 들어서며 VEIL 이 한 말을 읽을 틈을 준다
					if not await rest(0.1):
						return
				if not await rest(0.5):
					return
				say("hello", "기다렸어, 요원.\n걔는 두고 나를 데려가.", 3.4, false, "rival")
				if not await rest(3.5):
					return
				# 물음표 방의 기록에 나온 첫 번째 VEIL 과 이 보스가 같은 VEIL 인지 게임에서는 알 수 없었다(2026-12-29 와 31 질문). 데려가라는 말을 들은 VEIL 이 여기서 밝힌다.
				say("who", "데려가면 안 돼요. 기록에서 보셨잖아요. 요원을 두고 문을 닫은 게 저쪽이에요." if GameState.truth_seen
					else "데려가면 안 돼요. 저쪽은 예전에 요원을 안에 두고 문을 닫은 VEIL이에요.", 4.2, true)
				marks.reveal()
				if not await rest(FinalMarks.REVEAL - 0.5):
					return
				for h in boss.hands:
					h.back_to_work()
			elif not await rest(0.6):
				return
			scene = false
			boss.begin()
		2:
			_open_dark(again)
		3:
			_open_close(again)

# 보스의 체력이 이 장의 끝까지 내려갔다.
func chapter_over() -> void:
	if scene:
		return
	scene = true
	host.subtitles.hush()
	if FinalRun.chapter < 2:
		boss.hold_still()
		boss.head.away()
	freeze(0.12, 0.35, 0.5)
	quake(16.0, 0.6)
	FinalRun.chapter += 1
	FinalRun.tries = 0
	_dry = 0.0
	match FinalRun.chapter:
		1:
			_crack()
		2:
			_ring_falls()
		3:
			_grab_thread()

func _give_heart(at: Vector2) -> void:
	var orb: Node2D = StageRewards.HP_ORB.new()
	host.add_child(orb)
	orb.global_position = at
	orb.reset_physics_interpolation()

# 첫째 장이 끝났다. 두건이 찢겨 벌어지고 꺼져 있던 눈이 되살아난다.
func _crack() -> void:
	var at: Vector2 = boss.head.global_position
	Fx.explosion(host, at, 78.0, Color(0.85, 0.75, 1.0))
	Fx.shards(host, at, Color(0.94, 0.93, 0.92), 2.2, FLOOR - at.y)
	SfxPlayer.play("mask_crack")
	boss.head.dozing = true
	boss.hands[1].cover()                    # 찢긴 쪽을 팔로 가렸다가 내린다. 팔이 다 비킨 다음에 되살아난 눈이 켜진다
	if not await rest(0.8):
		return
	boss.head.worn = 1
	host._break_rival_lock(1)                # 막 4와 막 5에서 옛 VEIL 이 잠근 하트를 장이 넘어갈 때마다 하나씩 돌려받는다
	_give_heart(Vector2(640.0, FinalDeck.AT.z - 40.0))
	if not await rest(0.3):
		return
	boss.hands[1].away()
	if not await rest(0.75):
		return
	boss.head.dozing = false
	SfxPlayer.play("eye_wake")
	if not await rest(0.9):                  # 눈이 켜지는 것을 보고 난 다음에 말이 온다
		return
	say("two", "팔 하나로는 모자랐네. 두 개로 하자.", 3.0, false, "rival")
	if not await rest(1.6) or falling:
		return
	for h in boss.hands:
		h.back_to_work()
	boss.head.act = FinalHead.Act.HOVER
	scene = false
	boss.begin()

# 둘째 장이 끝났다. 두 팔이 레일에서 떨어지고, 추의 줄이 끊기고, 배선 고리가 떨어져 가운데 발판을 부수고, 불이 꺼진다. 그리고 STAGE CLEAR 가 뜬다.
func _ring_falls() -> void:
	agent().clear_protect = true
	if not await rest(0.4):
		return
	for h in boss.hands:
		h.let_drop()
		if not await rest(0.16):
			return
	weight.snap_off(false)
	if not await rest(0.25):
		return
	for w in works:
		for one in w.wires:
			one.fall()
		w.wires.clear()
	ring.struck.connect(func() -> void:
		deck.shatter()
		host._break_rival_lock(2)
		SfxPlayer.play("ring_smash", 0.0, 1.0, "collapse")
		quake(18.0, 0.7))
	ring.drop()
	if not await rest(1.6):
		return
	hush_music(-40.0, 5.0)
	var title := FinalTitle.new()
	host.add_child(title)
	title.covered.connect(_go_dark.bind(false))
	if not await title.play(self):
		return
	agent().clear_protect = false
	_open_dark(false)

# 방의 불이 꺼지고 두건만 남은 보스가 그 속에 떠 있다.
func _go_dark(again: bool) -> void:
	_clear_corner(false)
	boss.hold_still()
	boss.head.visible = false
	for h in boss.hands:
		h.visible = false
	_lights_off()
	bare = FinalBare.new()
	bare.stage = self
	bare.boss = boss
	host.add_child(bare)
	bare.come(again)

# 불을 끈다. VEIL 이 긋는 줄은 바닥판의 앞 끝에 앉는데, 이 방의 바닥판은 선로의 자갈까지 60 이나 나와 있다. 발판의 앞 모서리로 물려 둔다.
func _lights_off() -> void:
	for n in host.get_children():
		if n is StaticBody2D:
			n.set_meta("set_back", maxf(0.0, BakedRoom.brink() - LIP))
	if RingArt.able():
		RingArt.lie(host, FLOOR)              # 떨어진 고리의 토막은 불이 꺼진 뒤에도 그 자리에 있다
	host.dark._said = true
	host.dark._warned = true
	host.dark.cut()

# 셋째 장. 불이 꺼진 방에서 VEIL 이 윤곽을 긋고 총구를 맞춘다.
func _open_dark(again: bool) -> void:
	if bare == null:
		_go_dark(again)
	if not again:
		say("screen", "다들 그 화면만 보면 긴장을 풀더라.", 2.8, true, "rival")
		if not await rest(2.9):
			return
	if falling:
		return
	say("draw", "발판은 선으로 표시했습니다. 조준도 제가 할 테니까 쏘기만 하세요.", 3.2)
	if not await rest(2.4 if not again else 0.7):
		return
	scene = false
	boss.calm = false
	bare.fight()

# 셋째 장이 끝났다. 보스가 VEIL 의 케이블을 끌어와 제 정수리에 꽂는다.
func _grab_thread() -> void:
	BgmPlayer.stop()                         # 몸이 떨어지는 순간에 곡이 멎는다. 이 방에서는 다시 나오지 않는다
	bare.fall_down()
	agent().clear_protect = true
	if not await rest(1.4):
		return
	agent().clear_protect = false
	_open_close(false)

func _open_close(_again: bool) -> void:
	boss.hold_still()
	boss.head.visible = false
	for h in boss.hands:
		h.visible = false
	if not LightsOut.on:
		_lights_off()
	if bare != null:
		bare.queue_free()
		bare = null
	close = FinalClose.new()
	close.stage = self
	host.add_child(close)
	close.play()

# 보스가 끈 불이 서서히 다시 들어온다. 어둠을 맡던 StageDark 는 여기서 손을 뗀다. 불이 켜지면 VEIL 이 그어 둔 줄은 필요 없다.
func light_up(secs: float) -> void:
	host.dark._t = -1.0
	LightsOut.on = false
	var from: float = LightsOut.dark
	var rig := agent().get("visual") as ActorRig
	var was: float = host.dark._lit
	host.create_tween().tween_method(func(k: float) -> void:
		LightsOut.show(from * (1.0 - k))
		if rig != null and rig.mat != null:
			rig.mat.set_shader_parameter("night_lit", lerpf(was, 1.0, k)), 0.0, 1.0, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

# 마지막 케이블을 끊었고 방의 불도 돌아왔다. 싸움에서 이긴 것을 적고 나갈 길을 연다.
func over() -> void:
	FinalRun.want = "end"
	if FinalRun.done.is_valid():
		FinalRun.done.call()
		return
	if not GameState.is_side_trip():
		GameState.rival_kills += 1            # 판을 넘어 남는다. 다음 판부터는 옛 VEIL 의 얼굴을 가리지 않는다(StoryDialogue)
		GameState.save_settings()
	agent().clear_protect = true
	host.hud._refresh_hud()
	way_out.unlock()

# 마지막 케이블을 끝까지 끊지 않아서 옛 VEIL 이 VEIL 의 자리를 차지했다(FinalClose). 숨은 엔딩을 보고 나면 그 장면의 처음으로 돌아온다.
# 같은 말을 다시 들을 수 있게, 이 장면에서 한 말의 기록은 지운다.
func replaced() -> void:
	FinalRun.want = "taken"
	GameState.said_this_run = GameState.said_this_run.filter(func(k: Variant) -> bool: return not str(k).begins_with("final_end_"))
	if FinalRun.done.is_valid():             # 시험 주소와 재는 도구는 엔딩 화면을 거치지 않고 다시 연다
		SceneRouter.go(host.get_tree(), SceneRouter.STAGE)
		return
	GameState.swapped = true
	SceneRouter.go(host.get_tree(), SceneRouter.ENDING)

# 요원이 터널에 들어섰다. 다음에 이 방에 오면 처음부터 싸운다.
func finish() -> bool:
	GameState.rival_phase_reached = 0
	return false

func walk_out() -> ExitWalk:
	return FinalExit.Leave.by(agent(), view_x().y + 18.0)
