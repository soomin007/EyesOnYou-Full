extends Node

# 본편의 14-1 최종 보스전을 사람처럼 해 보는 하니스(tools/final_play.py 가 부른다).
# 판을 새로 시작해 막 5의 둘째 스테이지에 선 것처럼 차리고(FinalRun.arm) 본편의 스테이지를 그대로 연다. 쓰러지면 사망 화면이 하는 일을 대신 하고,
# 이기면 오른쪽 터널로 걸어 나가 다음 장면(CoreTunnel)이 뜨는 것까지 본다.
#
# 환경 변수
#   FINAL_MODE   rules    규칙을 하나씩 떼어 본다
#                reads    실을 읽는 사람. 장치를 피할 층으로 가서 매듭을 쏜다
#                shoots   보이는 대로 쏘고 비키기만 하는 사람. 매듭은 겨누지 않는다
#                still    가만히 서서 쏘기만 하는 사람
#                cards    첫 화면(Main)에서 시작 카드와 끝 카드를 지나가 본다. EOY_TRY=final 과 함께 준다
#                seams    본편의 화면을 그대로 지나간다. 브리핑과 지도를 거쳐 방이 열리고, 둘째 장에서 쓰러져 사망 화면을 지나고, 이기고 걸어 나가 터널이 뜬다. 가운데의 싸움은 건너뛴다
#   FINAL_ROOM   이 장부터 한다(0부터). FINAL_ONLY 가 1 이면 그 장만 한다
#   FINAL_BUILD  weak(기본 총), usual(본편에서 여기까지 온 보통의 판), strong(기술을 다 키운 판). 비우면 usual
#   FINAL_HELD   막 1의 끝에서 포탑과 열차를 1 맡겼다, 2 끊었다. 비우면 정하지 않았다
#   FINAL_SEED   봇이 망설이는 정도와 보스의 차례를 바꾸는 씨앗
#   FINAL_REACT  봇의 반응이 늦은 정도(초). 비우면 0.26. 0 으로 두면 피할 길이 아예 없는 것만 맞는다(tools/FinalBot.gd)
#   FINAL_OUT    그림을 둘 폴더. 비우면 그림 없이 돈다
#   FINAL_EARS   1 이면 난 소리를 모두 적는다(tools/Ears.gd)
#   EOY_CAPTIONS 1 이면 소리 자막을 켠다(CutPlay.gd 도 같다)
#   FINAL_CUE    보스가 이 차례부터 하게 한다. "train,weight" 처럼 쓰면 둘을 함께 부린다(scripts/final/FinalBoss.gd 의 낱말)
#   FINAL_FILM   처음,끝,간격(프레임). 그 사이를 일정한 간격으로 찍는다. "cut-30,cut+90,6" 처럼 쓰면 첫 매듭이 끊긴 순간부터 센다
#   SHOT_TOUCH   1 이면 폰에서 보이는 대로
#   FLASH_WATCH  1 이면 그림을 찍을 때 한두 장만 다르게 나오는 장면을 찾는다(tools/FlashWatch.gd)

const LIMIT: float = 420.0
const LONG: float = 640.0                # 총만 쏘는 봇은 두어 번 쓰러지고 다시 해도 끝까지 가는지를 본다. 걸린 시간은 재지 않는다
const BUILDS: Dictionary = {
	"weak": {},
	"usual": FinalTrial.BUILD,
	"strong": {"fire_boost": 3, "multishot": 3, "explosive": 3, "glide": 3, "dash_boost": 3, "hp": 3, "shield": 3, "barrier": 3},
}

var _t: float = 0.0
var _frame: int = 0
var _out: String = OS.get_environment("FINAL_OUT")
var _film: PackedStringArray = OS.get_environment("FINAL_FILM").split(",", false)
var _talk: bool = OS.get_environment("FINAL_TALK") == "1"
var _stage: Stage = null
var _flash: Node = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _bad: int = 0
var _hp_was: int = 0
var _hits: int = 0
var _sunk: bool = false                  # 단단한 것에 눌려 바닥 밑으로 밀려 들어갔다
var _why: Dictionary = {}                # 무엇에 맞았는가
var _marks: Dictionary = {}              # 이름 → 프레임. FINAL_FILM 이 읽는다
var _heard: Dictionary = {}
var _ears: Node = null                   # 난 소리를 모두 적는 귀
var _was: Dictionary = {}
var _think_t: float = 0.0
var _goal: Vector2 = Vector2.INF
var _leap: Vector2 = Vector2.INF         # 뛰는 동안 내려설 발판
var _held: Dictionary = {}
var _how: int = int(OS.get_environment("FINAL_HELD"))      # 장치 다섯을 1 맡겼다, 2 끊었다
var _bot: RefCounted = preload("res://tools/FinalBot.gd").new()
var _twice: float = 0.0                   # 두 번째 점프를 누를 때까지
var _spent: Dictionary = {}              # 장마다 [걸린 시간, 맞은 수, 쓰러진 수, 끊은 매듭]
var _cue: String = OS.get_environment("FINAL_CUE")
var _through: Dictionary = {}            # 서로 뚫고 지나간 단단한 것들 → [틱의 수, 처음 본 때]
var _torn: Dictionary = {}               # 떨어진 팔의 이음매 → [틱의 수, 가장 벌어진 거리, 처음 본 때]
var _spots: Dictionary = {}              # 팔마다 지난 틱에 있던 자리
var _fronts: int = 0                     # 집게가 요원의 줄에 나와 있던 틱의 수
var _lull: Array = [0.0, 0.0, ""]        # 두 팔도 장치도 하던 일이 그대로인 시간. 지금, 가장 길었던 것, 그때 하던 일
var _joints: int = 0                     # 이음매를 잰 틱의 수
var _lit: Dictionary = {}                # 팔마다 [등이 주황으로 켜져 있은 시간, 이번 일에서 이미 맞혔는가]
var _blows: int = 0                      # 팔이 맞힌 횟수
var _unsaid: PackedStringArray = []      # 그 가운데 등을 켜자마자 맞힌 것
var _robbed: Dictionary = {}             # 장치를 빼앗긴 팔마다 [끊긴 때, 앞줄에 멈춰 있은 시간, 가장 길게 멈춘 시간, 지난 자리]
var _paid: Array = [0, 0.0, 0.0, "", 0.0]      # 빼앗긴 장치에 맞은 횟수, 끊기고 맞기까지 가장 오래 걸린 시간, 그동안 앞줄에 가장 길게 멈춘 시간, 그 장치와 때, 멈춘 채로 맞은 것 가운데 가장 긴 시간

func _ready() -> void:
	GameState.persist_blocked = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().current_scene = null
	if OS.get_environment("SHOT_TOUCH") == "1":
		OrientationGuard.set("_touch_cached", 1)
	_rng.seed = 9000 + int(OS.get_environment("FINAL_SEED"))
	_bot.rng = _rng
	if OS.get_environment("FINAL_REACT") != "":
		_bot.react = float(OS.get_environment("FINAL_REACT"))
		_bot.sway = minf(_bot.sway, _bot.react * 0.15)
	(get_node("/root/DebugOverlay").get("_layer") as CanvasLayer).visible = false
	if OS.get_environment("FLASH_WATCH") == "1" and _out != "":
		_flash = (load("res://tools/FlashWatch.gd") as GDScript).call("attach", self, _out)
	if OS.get_environment("EOY_CAPTIONS") == "1":
		GameState.sfx_captions = true      # 소리 자막을 켠 채로 본다
	if OS.get_environment("FINAL_EARS") == "1":
		_ears = (load("res://tools/Ears.gd") as GDScript).new()
		add_child(_ears)
	var mode: String = OS.get_environment("FINAL_MODE")
	match mode:
		"rules":
			_rules.call_deferred()
		"cards":
			_cards.call_deferred()
		"seams":
			_seams.call_deferred()
		_:
			_play.call_deferred(mode)

func _p() -> Player:
	return get_tree().get_first_node_in_group("player") as Player

func _s() -> FinalStage:
	return _stage.hall as FinalStage if is_instance_valid(_stage) else null

func _note(what: String) -> void:
	var p := _p()
	print("[FINAL] %6.2f x=%4d y=%4d %s" % [_t, int(p.global_position.x) if p != null else -1, int(p.global_position.y) if p != null else -1, what])
	if _ears != null:
		_ears.note(what)

func _expect(what: String, ok: bool, extra: String = "") -> void:
	_bad += 0 if ok else 1
	print("[FINAL] %s %s %s" % ["PASS" if ok else "FAIL", what, extra])

func _shoot(tag: String) -> void:
	if _out == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, tag])

# 방을 연다. from 이 0 이상이면 그 장부터 새로 시작하고, 아니면 쓰러진 판을 이어 그 장을 다시 연다.
# calm 이면 들어서며 주고받는 말을 건너뛴다. 규칙을 하나씩 떼어 볼 때 쓴다.
func _boot(from: int = -1, calm: bool = false) -> void:
	_free_hands()
	if is_instance_valid(_stage) and _stage._death_beat_active:      # 쓰러지는 장면은 늦춘 속도와 상관없이 0.9초쯤 이어진다. 그것이 끝나야 방을 치울 수 있다
		for i in 70:
			await get_tree().process_frame
	if is_instance_valid(_stage):
		_stage.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	Engine.time_scale = 1.0
	GameState.bot_headless = true
	seed(20261225 + int(OS.get_environment("FINAL_SEED")) + 97 * FinalRun.falls)      # 다시 할 때마다 보스의 차례가 달라야 같은 자리에서 맴돌지 않는다
	if from >= 0:
		FinalRun.arm(from, BUILDS.get(OS.get_environment("FINAL_BUILD"), BUILDS["usual"]), _how)
		FinalRun.tries = 1 if calm else 0
	else:
		FinalRun.want = ""
		GameState.player_hp = GameState.effective_max_hp()      # Death._restart_stage 와 같다
	_stage = (load("res://scenes/stage.tscn") as PackedScene).instantiate()
	_stage.death_transition_enabled = false                # 사망 화면은 띄우지 않는다. 그 화면이 하는 일은 _boot 가 한다
	_stage.process_mode = Node.PROCESS_MODE_PAUSABLE       # 이 도구는 세계가 멈춰도 돈다. 물려받게 두면 멈춘 세계가 계속 움직인다
	add_child(_stage)
	if _flash != null:
		_flash.call("cut", "final%d" % FinalRun.chapter)
		_flash.call("hold", _stage)
	if _ears != null:
		_ears.set("host", _stage)
	await get_tree().physics_frame
	_hp_was = GameState.player_hp
	_was.clear()

func _due() -> bool:
	if _film.size() != 3 or _out == "":
		return false
	var a: int = _mark(_film[0])
	var b: int = _mark(_film[1])
	return a >= 0 and _frame >= a and _frame <= b and (_frame - a) % maxi(int(_film[2]), 1) == 0

func _mark(s: String) -> int:
	for name: String in ["cut", "shake", "fall", "chapter", "bite", "scene", "ring", "duo", "last", "snap", "open", "tunnel"]:
		if s.begins_with(name):
			return int(_marks[name]) + int(s.substr(name.length())) if _marks.has(name) else -1
	return int(s)

# 한 물리 프레임 나아가며 달라진 것을 적는다.
func _tick() -> void:
	await get_tree().physics_frame
	_t += 1.0 / 60.0
	_frame += 1
	var s: FinalStage = _s()
	if s == null or s.boss == null:
		if _due():                               # 앞뒤의 화면(브리핑, 지도, 터널)도 찍는다
			await _shoot("f%05d" % _frame)
		return
	if not _sunk and _p() != null and _p().global_position.y > FinalStage.FLOOR + 5.0:
		_sunk = true
		_expect("요원이 바닥 밑으로 들어가지 않는다", false, "(y %.0f, %.2f초)" % [_p().global_position.y, _t])
	if GameState.player_hp < _hp_was:
		_hits += 1
		var by: String = _blame(s)
		_why[by] = int(_why.get(by, 0)) + 1
		_note("맞음: %s (남은 체력 %d)" % [by, GameState.player_hp])
	_hp_was = GameState.player_hp
	if s.scene and FinalRun.secs > 4.0 and not _marks.has("scene"):      # 장의 끝에 이어지는 장면이 시작됐다
		_marks["scene"] = _frame
	if is_instance_valid(s.close):               # 끝 장면이 열렸다. snap 은 마지막 케이블이 끊긴 때다
		for m: Array in [["last", true], ["snap", s.close.done]]:
			if m[1] and not _marks.has(m[0]):
				_marks[m[0]] = _frame
	if is_instance_valid(s.ring) and s.ring.falling() and not _marks.has("ring"):
		_marks["ring"] = _frame
	if _cue != "" and not s.boss.calm:
		s.boss._cues.push_front(Array(_cue.split(",")))
		_cue = ""
	_pierced(s)
	_jointed(s)
	_warned(s)
	_loiter(s)
	_stalled(s)
	if _talk and s.train.running != bool(_was.get("train", false)):
		_was["train"] = s.train.running
		if s.train.running:
			_note("열차가 들어온다(%s)" % ("VEIL" if s.train.ours else "보스"))
	for w in s.works:
		_watch(w, "st", FinalWork.S.keys()[w.st], (w.get_script() as Script).get_global_name(), s)
	for h in s.boss.hands:
		_watch(h, "act", FinalHand.Act.keys()[h.act], "왼손" if h.way < 0 else "오른손", s)
	if s.train.running and s.weight.st == FinalWork.S.ACT and not _marks.has("duo"):      # 열차와 추가 함께 움직인다
		_marks["duo"] = _frame
	_watch(s.boss.head, "act", FinalHead.Act.keys()[s.boss.head.act], "머리", s)
	if is_instance_valid(s.bare):
		_watch(s.bare, "act", FinalBare.Act.keys()[s.bare.act], "맨얼굴", s)
	if _talk and is_instance_valid(_stage.subtitles._talk):
		for c in _stage.subtitles._talk.get_children():
			if c is TalkLine and not _heard.has(c.get_instance_id()):
				_heard[c.get_instance_id()] = true
				_note("말: %s" % str(c.get("_raw")))
	if _due():
		await _shoot("f%05d" % _frame)

# 단단한 것끼리는 서로 뚫고 지나가지 않아야 한다. 열차와 추와 발판과, 그것과 같은 깊이까지 나온 집게를 매 틱 견준다. 발판의 뒤로 물러난 집게는 세지 않는다.
# VEIL 이 되찾은 장치로 그 팔을 칠 때만 닿는다.
func _pierced(s: FinalStage) -> void:
	var things: Array = []                   # [이름, 네모]
	if s.train.running:
		things.append(["열차", s.train.hull().grow(-3.0)])
	for r in s.pads():
		things.append(["추" if r.size == FinalWeight.BODY else "발판", r.grow(-3.0)])
	var solid: int = things.size()
	for h in s.boss.hands:
		if h.visible and h.act != FinalHand.Act.DROP:
			things.append(["왼팔" if h.way < 0 else "오른팔", h.hull().grow(-3.0), h])
			if h.fore():
				_fronts += 1
	for i in things.size():
		for j in range(i + 1, things.size()):
			var a: Array = things[i]
			var b: Array = things[j]
			var h: FinalHand = b[2] if b.size() > 2 else null
			var ra: Rect2 = a[1]
			var rb: Rect2 = b[1]
			if i >= solid and (a[2] as FinalHand).fore() and h.fore():      # 앞줄에 함께 나온 두 집게는 높이가 달라도 가로로 겹치지 않는다
				ra.position.y = rb.position.y
			if (h == null and str(b[0]) == "발판") or not ra.intersects(rb):
				continue
			if h != null and i < solid:
				if not h.fore() or (str(a[0]) != "발판" and (h.act == FinalHand.Act.STRUCK or (h.act == FinalHand.Act.AWAY and h.broken))):      # 장치에 맞아 튕겨 나가는 중이다. 그 한 방에 장이 끝나면 곧바로 물러난다
					continue
				if h.work != null and h.work.st == FinalWork.S.STRIKE and str(a[0]) == ("열차" if h.work == s.train else "추"):
					continue
			elif h != null and absf((a[2] as FinalHand).back - h.back) >= FinalHand.THICK:      # 두 집게의 깊이가 다르다
				continue
			var key: String = "%s와 %s" % [a[0], b[0]] if h == null else "%s와 %s(%s)" % [a[0], b[0], FinalHand.Act.keys()[h.act]]
			if h != null and i >= solid:
				key = "왼팔(%s)과 오른팔(%s)" % [FinalHand.Act.keys()[(a[2] as FinalHand).act], FinalHand.Act.keys()[h.act]]
			if not _through.has(key):
				_through[key] = [0.0, _t]
			var n: float = float(_through[key][0])
			_through[key][0] = n + Engine.time_scale      # 맞는 순간 시간이 느려지는 동안에는 한 틱에 조금씩만 움직인다
			if _talk and n <= 2.0 and n + Engine.time_scale > 2.0:
				_note("뚫고 지나감: %s  %s %s 깊이 %s 요원 %s" % [key, a[1], b[1], str(s.boss.hands.map(func(o: FinalHand) -> int: return int(o.back))), s.feet()])

# 팔의 이음매를 매 틱 잰다. 어깨는 기둥의 끝에, 팔뚝의 끝은 집게의 손목에 붙어 있어야 한다.
# 집게와 대차가 한 틱에 옮겨 간 거리도 본다. 치거나 맞을 때가 아니면 무거운 기계답게 움직여야 한다.
func _jointed(s: FinalStage) -> void:
	for h in s.boss.hands:
		var who: String = "왼팔" if h.way < 0 else "오른팔"
		var was: Array = _spots.get(h.way, [])
		_spots[h.way] = [h.get_instance_id(), h.global_position, h.cart.x]
		if not was.is_empty() and int(was[0]) == h.get_instance_id() and not h.act in [FinalHand.Act.LOCK, FinalHand.Act.PLANT, FinalHand.Act.LIFT, FinalHand.Act.SWEEP, FinalHand.Act.STRUCK, FinalHand.Act.DROP]:
			if h.work != s.weight or s.weight.st != FinalWork.S.STRIKE:      # 떨어지는 추에 눌린 집게는 추의 빠르기로 내려간다
				_apart("%s의 집게가 한 틱에 간 거리(%s)" % [who, FinalHand.Act.keys()[h.act]], h.global_position.distance_to(was[1]), 20.0)
			_apart("%s의 대차가 한 틱에 간 거리(%s)" % [who, FinalHand.Act.keys()[h.act]], absf(h.cart.x - float(was[2])), 27.0)
		if h.arm == null or not h.arm.visible:
			continue
		_joints += 1
		var tube: CraneArm.Part = h.arm.parts["tube2"]
		var fore: CraneArm.Part = h.arm.parts["fore"]
		var palm: CraneArm.Part = h.arm.parts["palm"]
		var yoke: CraneArm.Part = h.arm.parts["yoke"]
		_apart("%s의 어깨와 기둥의 끝(%s)" % [who, FinalHand.Act.keys()[h.act]], yoke.at.distance_to(tube.at + tube.turn * Vector3(0.0, CraneArm.HANG, 0.0)), 2.0)
		_apart("%s의 팔뚝과 손목(%s)" % [who, FinalHand.Act.keys()[h.act]], (fore.at + fore.turn * Vector3(0.0, CraneArm.FORE, 0.0)).distance_to(palm.at + palm.turn * Vector3(0.0, CraneArm.WRIST, -28.0)), 3.0)

# 팔은 등을 주황으로 켜고 0.45초가 지난 다음에만 요원을 맞힌다.
func _warned(s: FinalStage) -> void:
	for h in s.boss.hands:
		var was: Array = _lit.get(h.way, [0.0, false])
		var on: float = float(was[0]) + Engine.time_scale / 60.0 if h.threat() > 0.2 else 0.0
		if h._struck and not bool(was[1]):
			_blows += 1
			if float(was[0]) < 0.45:
				_unsaid.append("%s %.2f초(%.1f초)" % [FinalHand.Act.keys()[h.act], float(was[0]), _t])
		_lit[h.way] = [on, h._struck]

# 장치를 빼앗긴 팔이 맞으려고 앞줄에 멈춰 서 있으면, 요원이 해낸 일이 보스의 실수로 보인다. 플러그를 집은 다음부터 맞을 때까지를 잰다.
func _loiter(s: FinalStage) -> void:
	for h in s.boss.hands:
		if h.work != null and h.work.taken():
			var at := Vector3(h.global_position.x, h.global_position.y, h.back)      # 발판의 뒤에서 앞줄로 나오는 것도 움직이는 것이다
			var row: Array = _robbed.get(h.way, [_t, 0.0, 0.0, at, ""])
			var slow: bool = h.fore() and (h.act == FinalHand.Act.GRIP or h._sunk >= 1.0) and at.distance_to(row[3]) < 40.0 / 60.0 * Engine.time_scale
			var now: float = float(row[1]) + Engine.time_scale / 60.0 if slow else 0.0
			_robbed[h.way] = [row[0], now, maxf(float(row[2]), now), at, h.work.id]
		elif _robbed.has(h.way):
			var row: Array = _robbed[h.way]
			_robbed.erase(h.way)
			if h.act != FinalHand.Act.STRUCK:
				continue
			_paid[0] = int(_paid[0]) + 1
			_paid[1] = maxf(float(_paid[1]), _t - float(row[0]))
			_paid[4] = maxf(float(_paid[4]), float(row[1]))
			if float(row[2]) > float(_paid[2]):
				_paid[2] = row[2]
				_paid[3] = "%s %.1f초" % [row[4], _t]

# 플러그를 물기까지는 0.2초쯤 멈춘다. 그보다 오래 멈춰 있거나, 멈춘 채로 맞으면 맞아 주러 온 것으로 보인다.
func _unposed() -> bool:
	return float(_paid[2]) < 0.35 and float(_paid[4]) < 0.12

# 두 팔이 서로 비키기를 기다리면 싸움이 영영 멎는다.
func _stalled(s: FinalStage) -> void:
	var now: String = " ".join(s.boss.hands.map(func(h: FinalHand) -> String: return FinalHand.Act.keys()[h.act]) + s.works.map(func(w: FinalWork) -> String: return FinalWork.S.keys()[w.st]))
	if s.boss.calm or s.scene or FinalRun.chapter >= 2 or s.boss.head.act != FinalHead.Act.HOVER or str(_was.get("lull", "")) != now:
		_lull[0] = 0.0
	_was["lull"] = now
	_lull[0] = float(_lull[0]) + Engine.time_scale / 60.0
	if float(_lull[0]) > float(_lull[1]):
		_lull[1] = _lull[0]
		_lull[2] = "%s, %.1f초" % [now, _t]

func _apart(what: String, far: float, most: float) -> void:
	if far <= most:
		return
	var row: Array = _torn.get(what, [0, 0.0, _t])
	_torn[what] = [int(row[0]) + 1, maxf(float(row[1]), far), row[2]]
	if _talk:
		for h in _s().boss.hands:
			_note("%s %.0fpx: %s 집게 %s 깊이 %.0f 대차 %.0f 어깨 %s 손목 %s 늘어짐 %.2f 흔들림 %.3f" % [what, far, FinalHand.Act.keys()[h.act], h.global_position, h.back, h.cart.x,
				h.arm.shoulder if h.arm != null else Vector3.ZERO, h.arm.wrist if h.arm != null else Vector3.ZERO, h.arm.sag.x if h.arm != null else 0.0, h.arm.swing.x if h.arm != null else 0.0])

func _tell_joints() -> void:
	var bad: PackedStringArray = []
	for k: String in _torn:
		bad.append("%s %d틱(가장 멀 때 %.0fpx, %.1f초부터)" % [k, int(_torn[k][0]), float(_torn[k][1]), float(_torn[k][2])])
	_expect("팔의 이음매가 떨어지지 않고 집게가 순간 이동하지 않는다", bad.is_empty(), ", ".join(bad) if not bad.is_empty() else "(%d틱)" % _joints)
	_expect("팔은 등을 주황으로 켠 다음에만 맞힌다", _unsaid.is_empty(), "맞힌 횟수 %d %s" % [_blows, ", ".join(_unsaid)])
	_expect("팔이 장치에 맞으려고 앞줄에 멈춰 서 있지 않는다", _unposed(), "(%d번 맞음, 가장 길게 멈춘 것 %.2f초 %s, 멈춘 채로 맞은 것 %.2f초, 끊기고 맞기까지 가장 오래 걸린 것 %.1f초)" % [_paid[0], _paid[2], _paid[3], _paid[4], _paid[1]])
	_expect("싸움이 멎지 않는다", float(_lull[1]) < 8.0, "(가장 오래 그대로인 때 %.1f초, %s)" % [float(_lull[1]), str(_lull[2])])

# 두 틱까지는 스친 것으로 본다.
func _tell_pierced() -> void:
	var bad: PackedStringArray = []
	for k: String in _through:
		if float(_through[k][0]) > 2.01:
			bad.append("%s %.0f틱(%.1f초부터)" % [k, float(_through[k][0]), float(_through[k][1])])
	_expect("단단한 것끼리 서로 뚫고 지나가지 않는다", bad.is_empty(), ", ".join(bad) if not bad.is_empty() else "(집게가 앞줄에 나온 %d틱)" % _fronts)

func _watch(n: Object, _key: String, now: String, who: String, s: FinalStage) -> void:
	var id: int = n.get_instance_id()
	if str(_was.get(id, "")) == now:
		return
	_was[id] = now
	if now == "TAKEN" and not _marks.has("cut"):
		_marks["cut"] = _frame
	if now == "BROKEN" and not _marks.has("bite"):
		_marks["bite"] = _frame
	if now == "SHAKE" and not _marks.has("shake"):      # 두 팔이 다 부러져 머리를 매단 다발이 끊어지기 시작한다
		_marks["shake"] = _frame
	if now == "FALL" and not _marks.has("fall"):
		_marks["fall"] = _frame
	if _talk:
		_note("%s: %s  (보스 %d)" % [who, now, s.boss.hp])

# 방금 무엇에 맞았는가. 요원 둘레에서 움직이는 것으로 짐작한다.
func _blame(s: FinalStage) -> String:
	var f: Rect2 = s.frame()
	for h in s.boss.hands:
		if h.act in [FinalHand.Act.LOCK, FinalHand.Act.PLANT] and h.body().grow(30.0).intersects(f):
			return "내려치기"
		if h.act == FinalHand.Act.SWEEP and h.body().grow(40.0).intersects(f):
			return "쓸기"
		if h.act == FinalHand.Act.SPAN and h.string_k().y > 0.0:
			return "실"
	if s.train.running and s.train.hull().grow(30.0).intersects(f):
		return "열차"
	if s.spark.live > 0.5 and s.spark.st == FinalWork.S.ACT:
		return "방전"
	for i in 5:
		if s.steam.force[i] > 0.4 and s.steam.column(i).grow(10.0).intersects(f):
			return "증기"
	if s.weight.st == FinalWork.S.ACT or not s.weight.waves.is_empty():
		return "추"
	if is_instance_valid(s.bare):
		if s.bare.act == FinalBare.Act.SWOOP:
			return "덮치기"
		if s.bare.string_k().y > 0.0:
			return "실"
		if s.bare.global_position.distance_to(f.get_center()) < 110.0:
			return "부딪힘"
	if s.boss.head.act in [FinalHead.Act.FALL, FinalHead.Act.DOWN]:
		return "머리"
	return "총알"

func _wait(secs: float) -> void:
	for i in int(round(secs * 60.0)):
		_ease_hands()
		await _tick()

func _until(ok: Callable, most: float) -> bool:
	for i in int(round(most * 60.0)):
		if ok.call():
			return true
		_ease_hands()
		await _tick()
	return ok.call()

# ─── 손 ───

func _press(action: String, down: bool) -> void:
	if down and not Input.is_action_pressed(action):
		Input.action_press(action)
	elif not down and Input.is_action_pressed(action):
		Input.action_release(action)

func _walk(way: int) -> void:
	_press("move_left", way < 0)
	_press("move_right", way > 0)

func _free_hands() -> void:
	_held.clear()
	for a: String in ["move_left", "move_right", "move_down", "jump", "attack", "dash"]:
		_press(a, false)

func _put(at: Vector2) -> void:
	var p := _p()
	p.global_position = at
	p.velocity = Vector2.ZERO
	p.reset_physics_interpolation()

func _poke(action: String, frames: int = 3) -> void:
	if not _held.has(action) and not Input.is_action_pressed(action):
		_press(action, true)
		_held[action] = frames

func _ease_hands() -> void:
	for a: String in _held.keys():
		_held[a] = int(_held[a]) - 1
		if int(_held[a]) == 0:
			_press(a, false)
		elif int(_held[a]) < -1:
			_held.erase(a)

# ─── 한 판 ───

func _play(mode: String) -> void:
	var first: int = int(OS.get_environment("FINAL_ROOM"))
	var only: bool = OS.get_environment("FINAL_ONLY") == "1"
	await _boot(first)
	var chapter: int = FinalRun.chapter
	var row: Array = [_t, _hits, FinalRun.falls, FinalRun.cuts, FinalRun.by_gun]
	var won: bool = false
	while _t < (LONG if mode == "shoots" else LIMIT):
		if FinalRun.chapter != chapter or FinalRun.want == "end":
			var whole: int = (FinalRun.TOUGH if chapter == 0 else FinalRun.ENDS[chapter - 1]) - FinalRun.ENDS[chapter]
			_spent[chapter] = [_t - float(row[0]), _hits - int(row[1]), FinalRun.falls - int(row[2]), FinalRun.cuts - int(row[3]), FinalRun.by_gun - int(row[4]), whole]
			_note("%d번째 장 끝. %.1f초, 맞은 횟수 %d, 쓰러진 횟수 %d, 끊은 매듭 %d, 총으로 깎은 것 %d/%d" % ([chapter + 1] + (_spent[chapter] as Array)))
			chapter = FinalRun.chapter
			row = [_t, _hits, FinalRun.falls, FinalRun.cuts, FinalRun.by_gun]
			_marks["chapter"] = _frame
			if FinalRun.want == "end" or only:
				won = true
				break
		if FinalRun.want == "again":
			_note("쓰러짐. %d번째 장을 다시 연다(보스 %d)" % [chapter + 1, _s().boss.hp])
			await _boot()
			continue
		_think(mode)
		_ease_hands()
		await _tick()
	_free_hands()
	var by: PackedStringArray = []
	for k: String in _why:
		by.append("%s %d" % [k, int(_why[k])])
	_tell_pierced()
	_tell_joints()
	print("[FINAL] 끝. %s, %.1f초, 맞은 횟수 %d(%s), 쓰러진 횟수 %d, 끊은 매듭 %d, 길 없음 %d, 보스 %d" % ["이김" if won else "못 이김", _t, _hits, ", ".join(by), FinalRun.falls,
		FinalRun.cuts, _bot.stuck, _s().boss.hp if _s() != null and _s().boss != null else -1])
	if won and not only:
		await _leave()
	print("[FINAL] DONE")
	get_tree().quit(0)

# 이긴 다음. 오른쪽 터널로 걸어 나가면 본편의 클리어를 지나 다음 장면이 떠야 한다.
func _leave() -> void:
	var way_out: FinalExit = _s().way_out
	_marks["open"] = _frame
	_expect("이기면 나가는 길이 열린다", way_out.open and GameState.rival_kills == 1)
	var t0: float = _t
	for i in 60 * 20:
		if not is_instance_valid(_stage) or _stage.goal_reached:
			break
		var at: Vector2 = _p().global_position
		_walk(1)
		if i % 20 == 0 and at.x > 540.0 and at.x < 700.0 and at.y > FinalStage.FLOOR - 4.0:      # 내려앉은 천은 한 번 뛰어 넘는다
			_poke("jump")
		_ease_hands()
		await _tick()
	_free_hands()
	_expect("오른쪽 터널에 들어서면 스테이지가 끝난다", is_instance_valid(_stage) and _stage.goal_reached, "(%.1f초 만에)" % (_t - t0))
	var there: bool = false
	for i in 60 * 12:
		var now: Node = get_tree().current_scene
		if now != null and now.scene_file_path == SceneRouter.CORE_TUNNEL:
			there = true
			break
		await _tick()
	_marks["tunnel"] = _frame
	_expect("다음 장면(터널)이 뜬다", there and GameState.current_stage == FinalRun.STAGE + 1 and GameState.core_tunnel_live, "(스테이지 %d)" % GameState.current_stage)
	_expect("다음에 이 방에 오면 처음부터 싸운다", GameState.rival_phase_reached == 0)

func _think(mode: String) -> void:
	var s: FinalStage = _s()
	var p := _p()
	if s == null or p == null or s.boss == null or s.falling or GameState.is_dead():
		_free_hands()
		return
	if mode == "still":
		_press("attack", true)
		return
	if FinalRun.chapter >= 3:
		_finish(p, s)
		return
	if s.scene:
		_free_hands()
		return
	_bot.bind(s, p)
	# 하려는 것. 걷는 쪽, 할 일, 멈출 x, 쏠 것인가
	var want: Array = _dark(p, s) if FinalRun.chapter == 2 else _go(p, s, _goal_now(p, s, mode == "reads"))
	var got: Array = _bot.choose(_t, 1.0 / 60.0, int(want[0]), str(want[1]), float(want[2]))
	_walk(int(got[0]))
	_do(str(got[1]))
	_press("attack", bool(want[3]) and (not bool(got[2]) or int(got[0]) == 0 or int(got[0]) == p.facing))

func _do(verb: String) -> void:
	if _twice > 0.0:
		_twice -= 1.0 / 60.0
		if _twice <= 0.0:
			_poke("jump", 8)
	match verb:
		"jump":
			_poke("jump", 9)
			_twice = 0.0
		"high":
			_poke("jump", 9)
			_twice = 0.3
		"dash":
			_poke("dash")
		"drop":
			_press("move_down", true)
			_held["move_down"] = 8

# 가려는 자리는 사람처럼 이따금 다시 정한다.
func _goal_now(p: Player, s: FinalStage, reads: bool) -> Vector2:
	_think_t -= 1.0 / 60.0
	if _think_t <= 0.0 or _goal == Vector2.INF:
		_think_t = _rng.randf_range(0.14, 0.34)
		_goal = _aim_spot(p, s, reads)
	return _goal

# 지금 서고 싶은 자리. 매듭이 열려 있고 그것을 읽는 사람이면 매듭의 높이로, 아니면 손이나 머리를 쏠 자리로 간다.
func _aim_spot(p: Player, s: FinalStage, reads: bool) -> Vector2:
	var at: Vector2 = p.global_position
	var here := Vector2(at.x, s.under(at))
	if s.boss.head.act in [FinalHead.Act.SHAKE, FinalHead.Act.FALL, FinalHead.Act.DOWN]:
		return Vector2(516.0 if at.x < 640.0 else 764.0, FinalDeck.AT.z) if absf(at.x - 640.0) < 240.0 and at.y < 450.0 else Vector2(150.0 if at.x < 640.0 else 1130.0, FinalStage.HIGH)
	for w in s.works:
		if not w.busy() or w.knot == null or w.st in [FinalWork.S.TAKEN, FinalWork.S.STRIKE]:
			continue
		var left: bool = w.side < 0
		if w == s.steam:
			return Vector2(320.0 if left else 960.0, FinalStage.FLOOR) if reads else Vector2(640.0, FinalDeck.AT.z)
		if w == s.train:
			return Vector2(200.0 if left else 1080.0, FinalStage.LOW)
		if w == s.spark:                         # 가운데 발판의 끝에서도 같은 높이라 닿는다
			var mid: bool = is_instance_valid(s.deck) and absf(at.x - 640.0) < 250.0
			return Vector2(530.0 if left else 750.0, FinalDeck.AT.z) if mid else Vector2(130.0 if left else 1150.0, FinalStage.HIGH)
		if w == s.gun:
			if reads:
				return Vector2(300.0 if left else 980.0, FinalStage.TOP)
			continue
		if w == s.weight:
			var x: float = FinalWeight.XS[0 if left else 1]
			return Vector2(x + (150.0 if left else -150.0), FinalStage.FLOOR)
	for h in s.boss.hands:
		if h.act == FinalHand.Act.PLANT:
			var way: float = 1.0 if at.x > h.global_position.x else -1.0
			return Vector2(clampf(h.global_position.x + 130.0 * way, 60.0, 1220.0), h.global_position.y)
		if h.act == FinalHand.Act.CHASE and h.t > 0.25:          # 따라다니는 손 밑에서는 걸어 두어야 떨어질 때 벗어난다
			var way: float = 1.0 if (p.velocity.x > 0.0 or (p.velocity.x == 0.0 and at.x < 640.0)) else -1.0
			if at.x < 120.0:
				way = 1.0
			elif at.x > 1160.0:
				way = -1.0
			return Vector2(at.x + 200.0 * way, here.y)
	return here

# 그 자리로 가면서, 닿는 것이 앞에 있으면 쏜다. [걷는 쪽, 할 일, 멈출 x, 쏠 것인가]
func _go(p: Player, s: FinalStage, to: Vector2) -> Array:
	var at: Vector2 = p.global_position
	var target: Vector2 = _target(s, at)
	var here: float = s.under(at)
	var level: bool = absf(here - to.y) < 6.0
	var near: bool = target != Vector2.INF
	if level and absf(at.x - to.x) < (24.0 if not near else 60.0):      # 쏠 것이 보이면 자리를 더 맞추지 않는다. 맞추려고 돌아서면 등지고 쏜다
		if not near:
			return [0, "", INF, false]
		var way: int = 1 if target.x > at.x else -1
		return [way if p.facing != way else 0, "", INF, p.facing == way]
	var fire: bool = near and signf(target.x - at.x) == float(p.facing)
	var next: Vector2 = to if level else _stair(s, at, to)
	if p.is_on_floor():
		_leap = next if next.y < here - 6.0 else Vector2.INF
	elif _leap != Vector2.INF and (p.velocity.y < 0.0 or at.y < _leap.y + 4.0 or p.jumps_used < 2):      # 틈 위에서 다시 고르면 되돌아간다. 뛸 때 보아 둔 발판까지 간다
		next = _leap
	var way_x: int = 1 if next.x > at.x + 8.0 else (-1 if next.x < at.x - 8.0 else 0)
	var verb: String = ""
	if p.is_on_floor() and here - to.y > 112.0 and here - to.y < 178.0 and absf(at.x - to.x) < 130.0:      # 가운데 발판은 바닥에서 두 번 뛰어 곧장 오른다
		return [1 if to.x > at.x + 8.0 else (-1 if to.x < at.x - 8.0 else 0), "high", to.x, fire]
	if next.y < here - 6.0:
		if p.is_on_floor() and absf(next.x - at.x) < 130.0:
			verb = "jump"
		elif not p.is_on_floor() and p.velocity.y > -60.0 and at.y > next.y - 4.0 and p.jumps_used < 2:
			verb = "jump"
	elif next.y > here + 6.0 and p.is_on_floor() and absf(next.x - at.x) < 60.0 and here < FinalStage.FLOOR - 1.0:
		verb = "drop"
	return [0 if _steamy(s, at, way_x) else way_x, verb, next.x, fire]

# 가려는 쪽 바로 앞에 김이 솟거나 곧 솟을 구멍이 있는가.
func _steamy(s: FinalStage, at: Vector2, way: int) -> bool:
	if way == 0 or not s.steam.busy():
		return false
	for i in 5:
		if s.steam.force[i] < 0.2 and s.steam.leak[i] < 0.2:
			continue
		var gap: float = (FinalSteam.VENTS[i] - at.x) * float(way)
		if gap > 36.0 and gap < 84.0 and at.y > s.steam.roof(i):
			return true
	return false

# 다음에 디딜 발판. 한 번에 한 층씩 오르내린다.
func _stair(s: FinalStage, at: Vector2, to: Vector2) -> Vector2:
	var here: float = s.under(at)
	if to.y > here:
		return to if absf(at.x - to.x) < 80.0 else Vector2(to.x, here)
	var best := Vector2.INF
	var score: float = INF
	for r in s.pads():
		var top: float = r.position.y
		if top > here - 8.0 or top < here - 112.0 or top < to.y - 4.0:
			continue
		var x: float = clampf(at.x, r.position.x + 22.0, r.end.x - 22.0)
		var c: float = absf(x - at.x) + absf(x - to.x) * 0.8 + (top - to.y) * 0.4
		if c < score:
			score = c
			best = Vector2(x, top)
	return best if best != Vector2.INF else Vector2(to.x, here)

# 쏠 것. 열린 매듭, 떨어진 머리, 요원의 줄에 나온 손 가운데 높이가 맞는 가장 가까운 것이다.
func _target(s: FinalStage, at: Vector2) -> Vector2:
	var best := Vector2.INF
	var pick := func(c: Vector2, tall: float) -> void:
		if absf(c.y - (at.y - FinalStage.GUN)) < tall and absf(c.x - at.x) < 480.0 and absf(c.x - at.x) < absf(best.x - at.x):
			best = Vector2(c.x, at.y - FinalStage.GUN)
	for w in s.works:
		if w.knot != null and w.knot.open:
			var k: Vector2 = w.knot.global_position
			if absf(k.y - (at.y - FinalStage.GUN)) < w.knot.size().y * 0.5 + 3.0 and absf(k.x - at.x) < 480.0:
				return Vector2(k.x, at.y - FinalStage.GUN)
	if s.boss.head.act == FinalHead.Act.DOWN and absf(s.boss.head.global_position.y - (at.y - FinalStage.GUN)) < 96.0:
		return Vector2(s.boss.head.global_position.x, at.y - FinalStage.GUN)
	for h in s.boss.hands:
		if h.collision_layer & 4 != 0 and absf(h.palm().y - (at.y - FinalStage.GUN)) < 34.0 and absf(h.palm().x - at.x) < absf(best.x - at.x) and absf(h.palm().x - at.x) < 480.0:
			best = Vector2(h.palm().x, at.y - FinalStage.GUN)
	return best

# ─── 셋째 장과 끝 장면 ───

# 불 꺼진 셋째 장. VEIL 이 겨누므로 늘 쏘고, 알맞게 떨어져 걷는다. 빛에 들면 보스 밑으로 파고든다.
func _dark(p: Player, s: FinalStage) -> Array:
	if not is_instance_valid(s.bare):
		return [0, "", INF, false]
	var b: FinalBare = s.bare
	var at: Vector2 = p.global_position
	if b.lit > 0.12:
		return [1 if at.x < b.global_position.x else -1, "", INF, true]
	var gap: float = b.global_position.x - at.x
	if absf(gap) > 420.0:
		return [1 if gap > 0.0 else -1, "", INF, true]
	return [0, "", INF, true]

func _finish(p: Player, s: FinalStage) -> void:
	if not is_instance_valid(s.close):
		_free_hands()
		return
	var gap: float = 640.0 - p.global_position.x
	if absf(gap) > 170.0:
		_walk(1 if gap > 0.0 else -1)
		_press("attack", false)
	else:
		var way: int = 1 if gap > 0.0 else -1
		_walk(way if p.facing != way else 0)
		if s.close._knot.open and p.facing == way and s.close.moved >= OS.get_environment("LAST_WAIT").to_float():      # 얼마나 듣고 나서 쏘는가(초)
			_poke("attack")

# ─── 규칙, 카드, 장면 ───

# 장을 열고 보스가 스스로 움직이지 않게 붙들어 둔다. 장치와 손은 하나씩 시켜 본다.
func _lab(chapter: int) -> FinalStage:
	await _boot(chapter, true)
	var s: FinalStage = _s()
	await _until(func() -> bool: return not s.scene, 9.0)
	s.boss._wait = 9999.0
	s.boss._cues.clear()
	return s

func _heal() -> void:
	GameState.player_hp = GameState.effective_max_hp()
	_hp_was = GameState.player_hp
	_p().invuln = 0.0

# 장치 하나가 도는 동안 at 에 가만히 선 요원이 맞은 횟수.
func _stand(s: FinalStage, w: FinalWork, side: int, at: Vector2) -> int:
	_heal()
	_put(at)
	await _wait(0.4)
	var was: int = _hits
	s.boss.hands[0 if side < 0 else 1].tug(w, 99)
	await _until(func() -> bool:
		GameState.player_hp = GameState.effective_max_hp()      # 오래 쏘는 포탑 앞에서 쓰러지면 장이 다시 열린다
		_hp_was = GameState.player_hp
		return not w.busy() and (w != s.train or not s.train.running), 9.0)
	await _wait(0.8)
	return _hits - was

func _rules() -> void:
	# FINAL_RULE=last,dark 처럼 고르면 그 규칙만 본다
	var pick: PackedStringArray = OS.get_environment("FINAL_RULE").split(",", false)
	for one: String in ["reach", "works", "knots", "kept", "hands", "under", "falls", "dark", "last"]:
		if pick.is_empty() or one in pick:
			await call("_rule_%s" % one)
	print("[FINAL] DONE" if _bad == 0 else "[FINAL] FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)

# 바닥 한가운데에서 두 번 뛰면 가운데 발판에 올라선다. 바닥을 덮는 전기를 피하는 가장 짧은 길이라 조금 이르거나 늦게 뛰어도 닿아야 한다.
func _rule_reach() -> void:
	var s: FinalStage = await _lab(0)
	for late: int in [14, 18, 22, 26, 30]:
		_put(Vector2(640.0, FinalStage.FLOOR))
		await _wait(0.4)
		_press("jump", true)
		for i in late:
			if i == 3:
				_press("jump", false)
			await _tick()
		_press("jump", true)
		var top: float = 9999.0
		for i in 70:
			if i == 3:
				_press("jump", false)
			await _tick()
			top = minf(top, _p().global_position.y)
		_expect("바닥에서 뛰고 %.2f초 뒤에 다시 뛰면 가운데 발판에 올라선다" % (float(late) / 60.0), _p().is_on_floor() and _p().global_position.y < FinalDeck.AT.z + 2.0, "(가장 높은 자리 %.1f, 선 자리 %.1f)" % [top, _p().global_position.y])
	s.boss._wait = 9999.0

# 장치마다 피할 자리에 서면 안 맞고, 피하지 않은 자리에 서면 맞는다.
func _rule_works() -> void:
	var s: FinalStage = await _lab(0)
	var F: float = FinalStage.FLOOR
	var rows: Array = [
		["증기", s.steam, [["기둥 사이", Vector2(320, F), false], ["분출구 위", Vector2(200, F), true], ["가운데 발판", Vector2(640, FinalDeck.AT.z), false], ["추 위", Vector2(440, FinalStage.STEP), false]]],
		["열차", s.train, [["아래 발코니", Vector2(250, FinalStage.LOW), false], ["바닥", Vector2(640, F), true]]],
		["방전", s.spark, [["위 발코니", Vector2(120, FinalStage.HIGH), false], ["추 위", Vector2(440, FinalStage.STEP), false], ["아래 발코니", Vector2(220, FinalStage.LOW), true], ["바닥", Vector2(640, F), true]]],
		["포탑", s.gun, [["맨 위 발판", Vector2(300, FinalStage.TOP), false], ["가운데 발판(위 발판에 가린다)", Vector2(560, FinalDeck.AT.z), false], ["위 발코니", Vector2(120, FinalStage.HIGH), true], ["아래 발코니의 안쪽", Vector2(290, FinalStage.LOW), true], ["추 밑의 바닥", Vector2(450, F), true]]],
		["추", s.weight, [["아래 발코니", Vector2(200, FinalStage.LOW), false], ["추 밑", Vector2(440, F), true], ["옆 바닥", Vector2(600, F), true]]],
	]
	for row: Array in rows:
		for spot: Array in row[2]:
			var n: int = await _stand(s, row[1], -1, spot[1])
			_expect("%s: %s에 서 있으면 %s" % [row[0], spot[0], "맞는다" if spot[2] else "맞지 않는다"], (n > 0) == bool(spot[2]), "(%d번)" % n)
			if s != _s() or s.falling:
				s = await _lab(0)
	for spot: Array in [["맨 위 발판", Vector2(300, FinalStage.TOP)], ["가운데 발판", Vector2(560, FinalDeck.AT.z)], ["바닥 한가운데", Vector2(600, F)], ["위 발코니의 밑", Vector2(150, FinalStage.LOW)]]:
		await _stand(s, s.gun, -1, spot[1])
		_expect("포탑: 보이지 않는 %s에는 한 발도 쏘지 않는다" % spot[0], s.gun.rounds == 0, "(%d번 갈김)" % s.gun.rounds)
	_heal()
	_put(Vector2(450, F))
	await _wait(0.4)
	s.boss.hands[0].tug(s.gun, 99)
	await _until(func() -> bool: return s.gun.eye > 0.25, 4.0)
	_put(Vector2(600, F))
	await _until(func() -> bool: return not s.gun.busy(), 9.0)
	_expect("포탑: 겨누는 동안 발판 뒤로 숨으면 쏘지 않는다", s.gun.rounds == 0, "(%d번 갈김)" % s.gun.rounds)

# side 쪽의 피할 자리에 서서 이 장치의 매듭을 쏘아 끊는다. at 은 왼쪽일 때의 자리다. 끊겼으면 참을 준다.
func _shear(s: FinalStage, w: FinalWork, side: int, at: Vector2) -> bool:
	_heal()
	_put(at if side < 0 else Vector2(1280.0 - at.x, at.y))
	_p().facing = side
	await _wait(0.3)
	s.boss.hands[0 if side < 0 else 1].tug(w, 2)
	for i in 60 * 7:
		_press("attack", w.knot.open)
		_ease_hands()
		await _tick()
		if w.st == FinalWork.S.TAKEN:
			_press("attack", false)
			return true
	_press("attack", false)
	return false

# 요원이 맡긴 장치 다섯과 끊은 장치 다섯. 끊은 것에는 VEIL 이 손대지 않는다(하늘빛도, 부른 열차도, 총알도 없다).
# 그래도 끊고 나서 팔이 부러지기까지의 때와 피해는 맡긴 판과 같고, 왜 그런지는 한 판에 한 번만 말한다.
func _rule_kept() -> void:
	var was: int = _how
	var secs: Dictionary = {}
	for how: int in [1, 2]:
		_how = how
		var s: FinalStage = await _lab(0)
		var told: Array[String] = []             # 약속을 지켰다는 말이 나왔을 때의 장치
		var on: bool = false
		for side: int in [-1, 1]:
			for row: Array in [["열차", s.train, Vector2(200.0, FinalStage.LOW)], ["포탑", s.gun, Vector2(300.0, FinalStage.TOP)],
					["증기", s.steam, Vector2(320.0, FinalStage.FLOOR)], ["방전", s.spark, Vector2(130.0, FinalStage.HIGH)], ["추", s.weight, Vector2(590.0, FinalStage.FLOOR)]]:
				var w: FinalWork = row[1]
				var h: FinalHand = s.boss.hands[0 if side < 0 else 1]
				var name_is: String = "%s %s" % ["왼쪽" if side < 0 else "오른쪽", row[0]]
				var hp: int = s.boss.hp
				if not await _shear(s, w, side, row[2]):
					_expect("%s: 끊긴다" % name_is, false)
					continue
				var t0: float = _t
				var helped: bool = false             # VEIL 이 이 장치에 손을 댔다
				var climbed: bool = false            # 전기가 케이블을 거슬러 올랐다
				var gone: float = 0.0
				while _t - t0 < 6.5 and (gone <= 0.0 or _t - t0 < gone + 3.4):
					await _tick()
					if h.broken and gone <= 0.0:
						gone = _t - t0
					var down: float = s.weight.tops[0 if side < 0 else 1]
					helped = helped or (s.train.running and s.train.ours) or s.gun._face_t > 0.0 or s.steam._jet > 0.05 or s.spark._shock > 0.0
					helped = helped or (w == s.weight and _t - t0 > 1.0 and down > FinalWeight.HANG + 30.0)
					climbed = climbed or (w.wire != null and w.wire.surge > 0.5)
					if s.saying("kept_word") and not on:
						told.append(str(row[0]))
					on = s.saying("kept_word")
				var key: String = "%s%d" % [row[0], side]
				_expect("%s: %s 판에서도 팔이 부러지고 피해가 같다" % [name_is, "맡긴" if how == 1 else "끊은"], gone > 0.0 and hp - s.boss.hp == FinalBoss.BITE, "(깎인 체력 %d)" % (hp - s.boss.hp))
				_expect("%s: %s" % [name_is, "VEIL 이 이어받아 친다" if how == 1 else "VEIL 은 손대지 않고 전기가 케이블을 거슬러 오른다"], helped == (how == 1) and climbed == (how == 2))
				if how == 1:
					secs[key] = gone
				else:
					_expect("%s: 끊고 나서 맞기까지가 맡긴 판과 같다" % name_is, absf(gone - float(secs.get(key, 0.0))) < 0.35, "(맡긴 판 %.2f초, 끊은 판 %.2f초)" % [float(secs.get(key, 0.0)), gone])
				await _until(func() -> bool: return not w.busy(), 5.0)
				s.boss.hp = hp
				h.back_to_work()
				await _wait(1.0)
		_expect("약속을 지켰다는 말은 %s" % ("끊은 판에서 한 번만 나온다" if how == 2 else "맡긴 판에서 나오지 않는다"), told.size() == how - 1, "(%s)" % ", ".join(told))
	_how = was

# 피할 자리에서 곧장 쏘면 매듭이 끊기고, 이어받은 장치가 되찾으러 온 손을 부러뜨린다. 양쪽을 다 본다.
func _rule_knots() -> void:
	for side: int in [-1, 1]:
		var s: FinalStage = await _lab(0)
		for row: Array in [["증기", s.steam, 320.0, FinalStage.FLOOR], ["열차", s.train, 200.0, FinalStage.LOW], ["방전", s.spark, 130.0, FinalStage.HIGH],
				["포탑", s.gun, 300.0, FinalStage.TOP], ["추", s.weight, 590.0, FinalStage.FLOOR]]:
			var w: FinalWork = row[1]
			var h: FinalHand = s.boss.hands[0 if side < 0 else 1]
			var hp: int = s.boss.hp
			var ok: bool = await _shear(s, w, side, Vector2(float(row[2]), float(row[3])))
			_expect("%s %s: 피할 자리에서 쏘면 매듭이 끊긴다" % ["왼쪽" if side < 0 else "오른쪽", row[0]], ok)
			if not ok:
				h.back_to_work()
				w.drop()
				continue
			var from: float = absf(h.global_position.x - w.knot.global_position.x)
			var near: float = from
			var t0: float = _t
			_paid = [0, 0.0, 0.0, "", 0.0]
			while not h.broken and _t - t0 < 6.0:
				await _tick()
				near = minf(near, absf(h.global_position.x - w.knot.global_position.x))
			_expect("%s %s: 이어받은 장치가 손을 부러뜨린다" % ["왼쪽" if side < 0 else "오른쪽", row[0]], h.broken and hp - s.boss.hp == FinalBoss.BITE, "(%.1f초 만에, 깎인 체력 %d)" % [_t - t0, hp - s.boss.hp])
			_expect("%s %s: 팔이 맞으려고 앞줄에 멈춰 서 있지 않는다" % ["왼쪽" if side < 0 else "오른쪽", row[0]], _unposed(), "(%.2f초, 맞을 때 %.2f초)" % [float(_paid[2]), float(_paid[4])])
			if w.aims:
				_expect("%s %s: 팔이 장치 쪽으로 오지 않는다" % ["왼쪽" if side < 0 else "오른쪽", row[0]], near > from - 60.0, "(%.0fpx 떨어져 있다가 가장 가까울 때 %.0fpx)" % [from, near])
			await _until(func() -> bool: return not w.busy(), 5.0)
			s.boss.hp = hp
			h.back_to_work()
			await _wait(1.0)

# 두 손이 다 부러지면 머리가 떨어져 맞고, 다시 올라가면서 손을 고친다. 짚은 손 위에는 올라설 수 있다.
func _rule_hands() -> void:
	var s: FinalStage = await _lab(0)
	_put(Vector2(150.0, FinalStage.HIGH))
	_p().facing = 1
	for h in s.boss.hands:
		h.tug(s.steam if h.way < 0 else s.spark, 2)
		h.work.st = FinalWork.S.TAKEN
		s.boss.bitten(h, h.work)
		s.steam.drop()
		s.spark.drop()
	_expect("두 손이 부러지면 머리가 떨어진다", await _until(func() -> bool: return s.boss.head.act == FinalHead.Act.DOWN, 3.0))
	var hp: int = s.boss.hp
	for i in 60 * 2:
		_press("attack", true)
		await _tick()
	_press("attack", false)
	_expect("떨어진 머리는 총에 맞는다", s.boss.hp < hp, "(깎인 체력 %d)" % (hp - s.boss.hp))
	_expect("머리가 올라가면 손이 다시 붙는다", await _until(func() -> bool: return s.boss.hands[0].idle() and s.boss.hands[1].idle() and s.boss.head.act == FinalHead.Act.HOVER, 9.0))
	s.boss._wait = 9999.0
	_heal()
	_put(Vector2(640.0, FinalDeck.AT.z))
	await _wait(0.3)
	var was: int = _hits
	s.boss.hands[0].slam(1.0)
	await _until(func() -> bool: return s.boss.hands[0].act == FinalHand.Act.PLANT, 3.0)
	_expect("가만히 서 있으면 내려치는 손에 맞는다", _hits > was)
	s.boss.hands[0].stay = 9.0
	await _wait(0.6)                         # 맞아서 밀려나는 동안을 넘긴다
	_heal()
	_put(Vector2(s.boss.hands[0].global_position.x, s.boss.hands[0].global_position.y - FinalHand.TALL - 2.0))
	await _wait(0.4)
	_expect("짚은 손의 등에 올라설 수 있다", _p().is_on_floor() and absf(_p().global_position.y - (FinalDeck.AT.z - FinalHand.TALL)) < 6.0, "(y %.0f)" % _p().global_position.y)
	s.boss.hands[0].stay = 0.0

# 떨어지는 머리의 밑에 있던 요원은 다치지 않고 옆으로 밀려난다. 떨어지기 전에는 매단 다발이 하나씩 끊어지는 동안이 있다.
func _rule_under() -> void:
	var s: FinalStage = await _lab(0)
	var h: FinalHead = s.boss.head
	var D: float = FinalDeck.AT.z
	for row: Array in [["발판의 한가운데", Vector2(640.0, D), false], ["발판의 왼쪽", Vector2(584.0, D), false], ["발판의 오른쪽", Vector2(706.0, D), false], ["발판 위의 공중", Vector2(640.0, D), true]]:
		_heal()
		_put(row[1])
		await _wait(0.4)
		var was: int = _hits
		h.fall(-1 if row[2] else 1)
		await _until(func() -> bool: return h.snapped > 0, 2.0)
		var t0: float = _t
		var x: float = _p().global_position.x
		var most: float = 0.0
		while h.act != FinalHead.Act.DOWN and _t - t0 < 4.0:
			if row[2] and h.act == FinalHead.Act.SHAKE and h.t > FinalHead.SHAKE_T - 0.12:      # 떨어지기 시작할 때 뛰어올라 있다
				_poke("jump", 9)
			_ease_hands()
			await _tick()
			most = maxf(most, absf(_p().global_position.x - x))
			x = _p().global_position.x
		var secs: float = _t - t0
		most = maxf(most, absf(_p().global_position.x - x))
		await _wait(0.5)
		_expect("머리의 밑(%s)에 있어도 다치지 않는다" % row[0], _hits == was)
		_expect("머리의 밑(%s)에서 옆으로 밀려나 발판에 남는다" % row[0], not s.frame().intersects(h.body()) and absf(_p().global_position.y - D) < 3.0 and h.collision_layer != 0 and most < 11.0,
			"(선 자리 %s, 한 틱에 가장 멀리 %.1fpx)" % [_p().global_position, most])
		_expect("첫 다발이 끊기고 1.2초가 지난 다음에 떨어진다", secs > 1.2, "(%.2f초)" % secs)
		h.rise()
		await _until(func() -> bool: return h.act == FinalHead.Act.HOVER, 3.0)
		s.boss._wait = 9999.0
		await _wait(1.2)

# 하트가 다 떨어지면 쓰러지고, 같은 장을 처음부터 다시 연다. 사망 화면도 그렇게 말한다.
func _rule_falls() -> void:
	var s: FinalStage = await _lab(1)
	s.boss.hurt(30, Vector2(640.0, 300.0), false)
	var hearts: int = GameState.effective_max_hp()
	for i in hearts:
		_p().invuln = 0.0
		s.strike(Vector2.ZERO, 0.0, false, "")
		await _wait(0.2)
	_expect("하트 수만큼 맞으면 쓰러진다", s.falling, "(하트 %d)" % hearts)
	_expect("막의 처음이 아니라 이 자리에서 다시 한다", GameState.death_restart_in_place and GameState.current_stage == FinalRun.STAGE and GameState.current_route_id == FinalRun.ROOM)
	var card: Node = (load("res://scripts/Death.gd") as GDScript).new()
	_expect("사망 화면이 그 장부터라고 말한다", str(card.call("_boss_resume_line")) == Loc.t("보스전 %d단계부터 다시 시작") % 2, str(card.call("_boss_resume_line")))
	card.free()
	_expect("쓰러지면 다시 열기를 청한다", await _until(func() -> bool: return FinalRun.want == "again", 6.0))
	await _boot()
	_expect("같은 장이 하트를 하나 더 받아 가득 찬 체력으로 다시 열린다", FinalRun.chapter == 1 and GameState.player_hp == hearts + 1 and GameState.player_hp == GameState.effective_max_hp() and _s().boss.hp == FinalRun.ENDS[0], "(체력 %d, 보스 %d)" % [GameState.player_hp, _s().boss.hp])

# 불 꺼진 장에서는 VEIL 이 총구를 맞춘다. 막힌 것이 없는 자리에서 쏘면 맞는다.
func _rule_dark() -> void:
	var s: FinalStage = await _lab(2)
	var b: FinalBare = s.bare
	var hit: int = 0
	var spots: Array[Vector2] = [Vector2(120, 596), Vector2(420, 596), Vector2(640, 596), Vector2(1000, 596), Vector2(250, 500), Vector2(1080, 500)]
	for at in spots:
		b.act = FinalBare.Act.LOOK
		b.t = -99.0
		b._from = Vector2(640.0, 178.0)
		_heal()
		_put(at)
		var hp: float = float(s.boss.hp) - s.boss._crumb      # 총알 한 발은 1이 안 되는 체력을 깎기도 한다
		for i in 90:
			b.lit = 0.0                      # 빛에 들어도 쏘지 않게 붙들어 둔다
			if i == 30:
				_poke("attack")
			_ease_hands()
			await _tick()
		var good: bool = float(s.boss.hp) - s.boss._crumb < hp - 0.01 or not b._aim.held or not b._aim.clear
		hit += 1 if good else 0
		if not good:
			_note("빗나감: %s, 각 %.2f, 보스 %s" % [at, b._aim.angle, b.global_position])
		s.boss.hp = FinalRun.hp_in()
		b.due = 0.0
	_expect("셋째 장에서 겨눈 총알은 보스에게 맞는다", hit == spots.size(), "(%d/%d)" % [hit, spots.size()])

# 끝 장면. 어디서 쏘든 한 발에 가닥이 하나씩 끊기고, 다 끊기면 끝난다. 쏘지 않거나 쏘다 멈추면 옛 VEIL 이 말을 이으며 옮겨 간다.
func _rule_last() -> void:
	await _boot(3, true)
	var s: FinalStage = _s()
	await _until(func() -> bool: return s.close != null and s.close._knot.open, 8.0)
	_put(Vector2(250.0, FinalStage.FLOOR))
	_p().facing = 1
	_expect("마지막 장면에서는 싸움의 음악이 나오지 않는다", BgmPlayer._current_track == "", "(%s)" % BgmPlayer._current_track)
	_expect("처음에는 VEIL의 글씨가 모두 하늘색이다", s.close.called == 0 and s.host.subtitles.taken == 0.0, "(%.2f)" % s.host.subtitles.taken)
	_expect("쏘지 않으면 하고 싶던 말을 한다", await _until(func() -> bool: return s.told().has("end_2"), 9.0), "(%d마디)" % s.close.said)
	var was: float = s.close.moved
	await _wait(0.6)
	_poke("attack")
	await _wait(1.0)
	_expect("멀리서 쏘아도 한 발에 한 가닥이 끊긴다", s.close.hits == 1 and not s.close.done and s.told().has("end_cry1"), "(%d)" % s.close.hits)
	_expect("맞으면 보랏빛이 밀려났다가 다시 오른다", s.close.moved < was + 1.6 and s.close.moved > was - 0.4, "(%.1f → %.1f)" % [was, s.close.moved])
	_expect("쏘다 멈추어도 말을 잇는다", await _until(func() -> bool: return s.told().has("end_4") and s.speaking(), 14.0), "(%d마디)" % s.close.said)
	_put(Vector2(520.0, FinalStage.FLOOR))
	for i in 80:
		_walk(1)
		await _tick()
	_expect("걸어서는 두건을 뚫고 지나가지 못한다", _p().global_position.x < 640.0 - 50.0, "(x %d)" % int(_p().global_position.x))
	_put(Vector2(640.0, FinalStage.FLOOR - 190.0))
	_walk(0)
	await _wait(1.4)
	_expect("두건의 꼭대기에 내려서면 미끄러져 바닥에 선다", absf(_p().global_position.y - FinalStage.FLOOR) < 2.0, "(%s)" % _p().global_position)
	_put(Vector2(500.0, FinalStage.FLOOR))
	_p().facing = 1
	await _wait(0.2)
	var shots: int = s.close.hits
	while not s.close.done and shots < 20:
		shots += 1
		_poke("attack")
		await _wait(0.5)
	_expect("돌아온 VEIL의 첫마디에는 보라색 글자가 없다", s.host.subtitles.taken == 0.0, "(%.2f)" % s.host.subtitles.taken)
	_expect("일곱 발을 맞으면 끊긴다", s.close.done and not s.close.taken and s.close.hits == FinalClose.STRANDS - 1, "(%d발)" % (s.close.hits + 1))      # 마지막 한 발은 끊는 발이라 hits 에 들지 않는다
	await _wait(1.5)
	_put(Vector2(530.0, FinalStage.FLOOR))
	_walk(1)
	await _wait(0.1)
	_poke("jump")
	await _wait(1.0)
	_walk(0)
	_expect("천이 내려앉은 다음에는 한 번 뛰어 넘어간다", _p().global_position.x > 640.0 + 62.0, "(x %d)" % int(_p().global_position.x))
	_expect("천이 다 내려앉고 불이 돌아오면 끝난다", await _until(func() -> bool: return FinalRun.want == "end", 9.0))
	_expect("이긴 다음에도 싸움의 음악은 돌아오지 않는다", BgmPlayer._current_track == "", "(%s)" % BgmPlayer._current_track)
	await _leave()
	# 끝까지 끊지 않으면 옛 VEIL 이 VEIL 의 자리를 차지하고, 방이 이 장면의 처음부터 다시 열린다.
	await _boot(3, true)
	s = _s()
	await _until(func() -> bool: return s.close != null and s.close._knot.open, 8.0)
	_put(Vector2(300.0, FinalStage.FLOOR))
	_expect("끝까지 끊지 않으면 자리를 빼앗긴다", await _until(func() -> bool: return s.close.taken, FinalClose.MOVE + 3.0), "(%.1f초)" % s.close.moved)
	_expect("그때는 VEIL의 글씨가 거의 다 보라색이다", s.host.subtitles.taken > 0.9, "(%.2f)" % s.host.subtitles.taken)
	_expect("하고 싶던 말을 끝까지 했다", s.close.said == FinalClose.WORDS.size(), "(%d/%d)" % [s.close.said, FinalClose.WORDS.size()])
	_expect("인사를 하고 넘어간다", await _until(func() -> bool: return FinalRun.want == "taken", 14.0))

func _card_up() -> bool:
	return Trial.live != null and is_instance_valid(Trial.live) and is_instance_valid(Trial.live._card)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _wait_for(ok: Callable, most: int = 900) -> bool:
	for i in most:
		if ok.call():
			return true
		await get_tree().process_frame
	return ok.call()

func _key(k: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)

# 지금 떠 있는 장면이 그것인가.
func _on(path: String) -> bool:
	var now: Node = get_tree().current_scene
	return now != null and now.scene_file_path == path

# 되었을 때까지 기다린다. 누를 것을 주면 그동안 0.4초마다 한 번씩 눌러 글을 넘긴다.
func _pass(ok: Callable, most: float, k: Key = KEY_NONE) -> bool:
	for i in int(most * 60.0):
		if ok.call():
			return true
		if k != KEY_NONE and i % 24 == 12:
			_key(k)
		await _tick()
	return ok.call()

# 떠 있던 방이 사라지고 새로 열린 방을 잡는다.
func _anew(last: int) -> bool:
	var ok: bool = await _pass(func() -> bool: return not is_instance_id_valid(last) and _on(SceneRouter.STAGE), 10.0)
	_stage = get_tree().current_scene as Stage
	_was.clear()
	_hp_was = GameState.player_hp
	return ok

# 이 장까지 넘긴 판으로 그 장을 연다.
func _open_at(chapter: int) -> void:
	GameState.rival_phase_reached = chapter
	GameState.rival_locks_broken = mini(chapter, 2)
	GameState.player_hp = GameState.effective_max_hp()
	var last: int = _stage.get_instance_id()
	SceneRouter.go(get_tree(), SceneRouter.STAGE)
	await _anew(last)

# 둘째 장에서 쓰러져 본다. 사망 화면을 지나면 막의 처음이 아니라 그 장의 처음에서 하트를 다 채우고 서야 한다.
func _fall_and_rise() -> void:
	await _open_at(1)
	await _until(func() -> bool: return _s() != null and _s().boss != null and not _s().scene, 8.0)
	await _wait(0.5)
	var deaths: int = GameState.death_count
	_p().invuln = 0.0
	_p().take_hit(99)
	var down: Stage = _stage
	var last: int = down.get_instance_id()
	_expect("쓰러지면 사망 화면이 뜬다", await _pass(func() -> bool: return down.death.screen != null, 5.0) and GameState.death_count == deaths + 1)
	var page: Node = down.death.screen.get_child(0)
	_expect("사망 화면은 그 장부터 다시 한다고 적는다", str(page.get("resume_text")) == Loc.t("보스전 %d단계부터 다시 시작") % 2, "(%s)" % str(page.get("resume_text")))
	await _wait(1.6)                         # 쓰러지던 손이 다음 화면을 넘기지 않게 1초 동안 누르는 것을 받지 않는다
	await _key(KEY_SPACE)                    # 말을 다 보인다
	await _wait(0.5)
	await _key(KEY_SPACE)                    # 다시 시작한다
	_expect("다시 시작하면 그 장의 처음에서 하트를 다 채우고 선다", await _anew(last) and FinalRun.chapter == 1 and GameState.current_stage == FinalRun.STAGE
		and GameState.player_hp == GameState.effective_max_hp() and _s() != null and _s().boss.hp == FinalRun.hp_in(),
		"(%d번째 장, 체력 %d/%d, 보스 %d)" % [FinalRun.chapter + 1, GameState.player_hp, GameState.effective_max_hp(), _s().boss.hp if _s() != null and _s().boss != null else -1])

# 본편의 화면을 그대로 지나간다. 싸움은 여는 장면만 보고, 둘째 장에서 한 번 쓰러져 본 다음 끝 장면으로 건너뛴다.
# FLASH_WATCH=1 이면 그동안 그려진 장면을 하나도 빼지 않고 앞뒤와 견준다.
func _seams() -> void:
	FinalRun.arm(0, BUILDS.get(OS.get_environment("FINAL_BUILD"), BUILDS["usual"]), _how)
	GameState.route_history.clear()              # 이 방은 지도에서 고른다. 이미 다녀온 곳은 지도에 나오지 않는다
	if _flash != null:
		_flash.call("cut", "seams")
	SceneRouter.go(get_tree(), SceneRouter.BRIEFING)
	_expect("브리핑을 다 읽으면 지도가 뜬다", await _pass(_on.bind(SceneRouter.ROUTE_MAP), 60.0, KEY_SPACE))
	await _wait(1.5)
	get_tree().current_scene.call("_on_button_pressed", 0)
	_expect("지도에서 길을 고르면 방으로 들어간다", await _pass(_on.bind(SceneRouter.STAGE), 15.0))
	_marks["scene"] = _frame
	_stage = get_tree().current_scene as Stage
	await _wait(0.1)
	_expect("그 방에서 최종 보스전이 첫째 장부터 열린다", _s() != null and _s().boss != null and FinalRun.chapter == 0 and GameState.current_stage == FinalRun.STAGE)
	_hp_was = GameState.player_hp
	for i in 60 * 12:                        # 여는 장면과 첫 장치까지 본다
		_think("reads")
		_ease_hands()
		await _tick()
	_free_hands()
	_marks["fell"] = _frame
	await _fall_and_rise()
	await _open_at(3)
	for i in 60 * 60:
		if FinalRun.want == "end":
			break
		_think("reads")
		_ease_hands()
		await _tick()
	_free_hands()
	_expect("끝 장면에서 마지막 케이블을 끊으면 이긴다", FinalRun.want == "end")
	await _leave()
	await _wait(3.0)
	if _flash != null:
		_expect("한두 장만 번쩍이는 장면이 없다", int(_flash.get("found")) == 0, "(%d곳)" % int(_flash.get("found")))
	print("[FINAL] DONE" if _bad == 0 else "[FINAL] FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)

func _cards() -> void:
	SceneRouter.go(get_tree(), "res://scenes/main.tscn")
	_expect("?try=final 로 시험판이 열린다", await _wait_for(func() -> bool: return _card_up() and FinalStage.live != null))
	await _frames(30)
	await _shoot("card_start")
	_expect("카드가 떠 있는 동안 멈춰 있다", get_tree().paused)
	await _key(KEY_ENTER)
	_expect("시작하기를 누르면 싸움이 시작된다", await _wait_for(func() -> bool: return not get_tree().paused and not _card_up()))
	await _frames(20)
	FinalRun.secs = 203.0
	(Trial.live as FinalTrial).over()
	_expect("끝 카드가 뜬다", await _wait_for(func() -> bool: return _card_up()))
	await _frames(30)
	await _shoot("card_over")
	await _key(KEY_ENTER)
	_expect("다시 하기를 누르면 처음부터 다시 연다", await _wait_for(func() -> bool: return _card_up() and FinalRun.secs == 0.0 and FinalRun.chapter == 0, 1200))
	print("[FINAL] DONE" if _bad == 0 else "[FINAL] FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)
