class_name StageNight
extends StageModule

# 어두운 방의 진행(docs/design/dark_rooms.md, dark_trial.md). 규칙과 숫자는 scripts/night/NightRules.gd 에 있다.
# 맵 자료에 "night" 가 있는 방에서만 일한다. 밝은 방에서는 아래 함수들이 맨 앞에서 그냥 돌아간다.
#
#   "night": {
#     "acts":   [{"x": 여기를 지나면 그 만남이 시작된다, "start": 쓰러지면 다시 서는 자리}],
#     "lamps":  [{"act", "pos", "reach": 바닥에 고인 빛의 반너비, "foot": 빛이 닿는 바닥, "bare": 구운 그림에 없는 등이라 직접 그린다,
#                 "screen": 등이 아니라 벽을 덮은 화면이다. "top" 과 "aim" 은 NightScreen 에 적혀 있다}],
#     "guards": [{"act", "pos", "face", "post", "range",
#                 "unlit": 손전등을 끄고 있다. 적지 않으면 켜고 다닌다, "unseen": VEIL 이 못 본다(손전등도 끄고 있다), "forged": 남이 그려 넣은 거짓 윤곽,
#                 "late": 처음에는 없다가 등 뒤에서 들어온다(NightRail),
#                 "of": 그 거짓이 누구의 윤곽인가. 주인들의 순서를 적는다(NightStolen),
#                 "kind": "bomber" 면 소리를 쫓는 자폭병, "shield" 면 방패병(NightBlasts). 적지 않으면 순찰병이다}],
#     "jammer": {"act", "pos"},     VEIL 을 끊는 방해 장치. 없어도 된다
#               [{"act", "pos", "reach"}, ...],  여럿이면 배열로 적는다. 저마다 끊는 거리도 정한다(NightJam)
#     "crew":   [첫 만남에서 들켰을 때 달려오는 증원의 수, 둘째 만남, ...]     적지 않으면 NightRules.CREW 다
#     "tough":  마주 보고 쏠 때 방탄조끼가 버티는 몫. 적지 않으면 3 이다. 사격 강화는 한 발에 둘을 깎는다
#     "from":   "lever" 면 밝게 시작해서 요원이 차단기를 내린 다음부터 어두운 방이 된다. 적은 밝은 방처럼 "enemies" 에 적는다(NightBreaker)
#     "lure":   그때 경비들이 살피러 오는 자리
#     "shafts": [천장의 창살로 떨어지는, 총으로 끌 수 없는 빛줄기. 적는 것은 NightShafts 에 있다. 없어도 된다],
#     "blind":  VEIL 이 눈을 잃었다. 경비가 모두 "unseen" 이고, 빛은 "night_rail" 의 탐조등이 맡는다(NightRail)
#   }
#
# 요원이 쓰러지면 사망 화면으로 가지 않는다. 1초 안에 그 만남의 처음에 다시 서고, 앞의 만남에서 한 일은 그대로 남는다(fall).
# 시험판(NightRules.trial)은 그때마다, 그리고 만남을 넘을 때마다 체력을 가득 채운다. 본편은 만남을 시작할 때의 체력으로 되돌린다(_give_back).

const ZOOM: float = 1.4
const LEAD: float = 88.0             # 바라보는 쪽을 이만큼 더 보여 준다
const FLOOR_SHOWN: float = 118.0     # 바닥 윗면에서 화면 아래 끝까지
const FLOOR_TOUCH: float = 158.0     # 폰에서는 엄지 밑의 단추가 요원을 가리지 않게 더 올린다
const TALL: float = 56.0              # 요원의 키
const NEAR_EDGE: float = 170.0       # 층층이 내려가는 방에서 단의 끝에 이만큼 다가서면 아래 바닥을 보여 준다
const HEAD_KEPT: float = 40.0        # 높이 뛰어도 요원의 머리 위로 이만큼은 보인다. 화면은 그만큼만 따라 올라간다(_view_y)
const WAVE: float = 1250.0           # VEIL 이 방을 훑는 빠르기(px/초)
const DARK_GUARD: float = 0.16       # 어둠 속 경비의 밝기
const CALM_TILT: float = 0.10        # 아무것도 모르는 경비는 손전등을 조금 숙여 발 앞을 비춘다
const TORCHES: int = 6               # 방의 셰이더가 받는 손전등의 수(baked.gdshader 의 torch_at)
const DARK_BODY: float = 0.07        # 쓰러진 경비의 밝기
const STUMBLE: float = 74.0          # 어둠 속에 누운 몸은 이만큼 가까워야 보인다
const SPOT: float = 120.0            # 제 손전등이 비춘 몸은 이만큼에서 알아본다
const DARK_UNSEEN: float = 0.02      # VEIL 이 못 보는 경비의 밝기. 빛에 들어오기 전에는 요원의 눈에도 거의 안 보인다
# 음악. 숨어 있으면 물러나 발소리가 들리고, 경비가 찾아다니면 조금 다가오고, 들켜서 싸우는 동안에는 제 크기로 울린다.
const MUSIC_HUSH: float = -11.0
const MUSIC_HUNT: float = -5.0
const MUSIC_START: float = -34.0
const TEAR: float = 0.75             # 거짓 윤곽이 찢겨 사라지는 시간
const WASH: Color = Color(0.30, 0.35, 0.44)     # 구운 그림이 없는 방의 배경에 곱하는 색. 인물과 VEIL 의 줄에는 곱하지 않는다

var lamps: Array[NightLamp] = []
var shafts: NightShafts = null       # 천장의 창살로 떨어지는 빛줄기. 없는 방이 많다
var alarm: NightAlarm = NightAlarm.new(self)
var skills: NightSkills = NightSkills.new(self)
var jams: NightJam = NightJam.new(self)      # 방해 장치가 여럿인 방에서만 일한다
var aim: VeilAim = null
var torch: NightTorch = null         # 요원의 손전등
var marks: NightMarks = null
var stolen: NightStolen = null       # 주인이 따로 있는 거짓 윤곽
var rail: NightRail = null           # 레일을 오가는 탐조등. VEIL 이 눈을 잃은 방에만 있다
var blasts: NightBlasts = null       # 자폭병이나 방패병이 있는 방에서만
var _glance: float = 0.0             # 보는 쪽으로 화면을 옮겨 둔 거리
var breaker: NightBreaker = null     # 차단기를 내린 다음부터 어두워지는 방에서만
var cord: Node2D = null              # 조명을 움직이는 케이블(CutLamps). 접속함이 있는 방에만 있다
var unlit: bool = false              # VEIL 이 조명을 쥐고 있다. 들켜도 불이 켜지지 않고 매달린 등도 꺼져 있다
var lead: float = LEAD
var now: int = 0                     # 지금 만남
var falls: int = 0                   # 쓰러진 횟수
var clock: float = 0.0               # 방에 들어와 지난 시간. 끝 화면에 적는다
var owed: int = 0                    # 아직 고르지 않은 스킬의 수
var hushing: bool = false            # 소리 없이 쓰러뜨리는 중. 파편이 튀지 않는다(StageWaves)
var reach: float = NightRules.DARK_SEE    # VEIL 이 그리는 부채꼴의 지금 길이
var door: float = 0.0                # VEIL 이 문을 연 정도(0~1)
var jam: float = 0.0                 # VEIL 이 끊긴 정도(0~1)

var _plan: Dictionary = {}
var _guards: Array = []              # 자료의 순서대로. 쓰러졌으면 null
var _torches: Dictionary = {}        # 경비 -> NightTorch
var _glow: Dictionary = {}           # 경비 -> 지금 밝기
var _downed: Array[bool] = []
var _bodies: Dictionary = {}         # 자료의 순서 -> 바닥에 남은 몸(ActorRig)
var _found: Dictionary = {}          # 다른 경비가 이미 찾아낸 몸. 한 번 찾은 몸에는 다시 놀라지 않는다
var _crew_bodies: Array = []         # 증원이 남긴 몸. 다시 시작하면 치운다
var _jammer: Enemy = null
var _lines: MeshInstance2D = null
var _old: Array = []                 # 구운 그림이 없는 방의 배경(예전 그림의 노드)
var _spot: Array = []                # 이번에 처음 들킨 자리 [경비의 눈, 요원의 가슴]
var _falling: bool = false
var _stood: float = 0.0              # 쓰러졌다가 다시 선 뒤 숨을 돌리는 남은 시간. 그동안은 스킬을 고르라고 하지 않는다
var _t: float = 0.0
var _music: float = MUSIC_START             # 지금 음악에서 깎는 크기(dB)
var _paid: Dictionary = {}           # 구슬과 점수를 주는 적 -> 이미 주었는가(_stand)
var _kept: Array = [0, false, 0.0]   # 이 만남을 시작할 때의 몸 [체력, 방어막이 찼는가, 방어막이 차오른 시간]
var _hp_was: int = 0
var _told: Dictionary = {}
var _tries: Dictionary = {}          # 말 -> 띄운 횟수
var _saying: Array = []              # 떠 있는 말 [열쇠, 뜬 때, 초, 가리키는 경비]. 그 경비가 쓰러지면 말을 거둔다
var _next: Array = []                # 앞의 말이 사라지기를 기다리는 급한 말 [열쇠, 말, 초, 남은 시간, 가리키는 경비]
var _later: Array = []               # 앞말이 끝나기를 기다리는 말 [열쇠, 말, 초, 늦어도 이때까지]
var _hush: float = 0.0               # 다음 말까지 비워 둘 시간

# ─── 방을 여는 일 ───

func ready_room() -> void:
	if not host._map_data.has("night"):
		return
	_plan = host._map_data["night"]
	breaker = NightBreaker.give(self, _plan)
	if breaker == null:
		_darken()

# 이 방에 어두운 방의 규칙을 켠다.
func _darken() -> void:
	NightRules.begin(self)
	NightRules.tough = int(_plan.get("tough", NightRules.TOUGH))
	NightRules.blind = bool(_plan.get("blind", false))
	NightSound.open(get_tree())
	# 이야기만 보는 모드에서는 VEIL 의 시야가 무너지기 시작하는 구역이 어두운 방이다. 여기는 VEIL 이 그려 주는 선에 기대어 다니는 곳이므로 다음 구역으로 미룬다.
	if GameState.story_mode and GameState.veil_reversal_pending:
		GameState.veil_degraded = false
		GameState.veil_reversal_pending = false
	if not NightRules.trial:
		for key in LESSONS:
			if GameState.knows("dark_" + key):
				_told[key] = true
	shafts = NightShafts.hang(host, _plan.get("shafts", []))
	for d in _plan.get("lamps", []):
		lamps.append(NightScreen.hang_wide(host, d) if d.has("screen") else NightLamp.hang(host, d))
	if breaker != null:
		return                       # 바닥의 줄과 어둠은 불이 꺼질 때 StageDark 가 이미 만들었다
	_lines = host.dark._build_lines()
	host.add_child(_lines)
	rail = NightRail.hang(self, host._map_data.get("night_rail", {}))
	if BakedRoom.live != null:
		_paint("lit_box", Vector4(host._goal_pos.x, host.GROUND_Y - 74.0, 44.0, 74.0))

# 황금도 엘리트도 없는 방인가. 곧 어두워질 방도 그렇다(StageWaves).
func plain() -> bool:
	return NightRules.on or breaker != null

# 요원과 카메라와 화면 표시가 다 선 뒤에 부른다. 시험판의 방이면 참을 준다.
func open_room() -> bool:
	if breaker != null:
		breaker.learn()
	if not NightRules.on or NightRules.stage != self:       # 치워지는 중인 옆 방이 어두운 방일 수 있다
		return false
	if BakedRoom.live == null:
		_old = host.get_children().filter(func(n: Node) -> bool: return n is CanvasItem and str(n.name).begins_with("Art"))
	var cam: Camera2D = host.camera
	cam.zoom = Vector2(ZOOM, ZOOM)
	cam.limit_bottom = int(host.GROUND_Y + (FLOOR_TOUCH if OrientationGuard.is_touch_device() else FLOOR_SHOWN))
	# 요원에게 매달지 않고 자리를 바로 정한다. 매달면 요원이 뛸 때마다 그만큼을 되돌려야 해서, 느린 기기일수록 화면이 출렁인다.
	cam.top_level = true
	_lead_camera(host.player as Player, 0.0)
	_man()
	return NightRules.trial

# 요원에게 손전등과 조준을 주고 경비를 세운다.
func _man() -> void:
	torch = NightTorch.give(host.player, host, true)
	aim = VeilAim.give(host.player as Player, host)
	marks = NightMarks.new()
	host.add_child(marks)
	if NightRules.blind:
		marks.ears = NightRail.EARS
		aim.modulate = Color(1.90, 1.08, 0.98)      # 눈을 잃은 VEIL 은 겨눠 주지 못한다. 요원이 제 눈으로 겨누는 점이라 희다
	if NightBlasts.needed(_plan):
		blasts = NightBlasts.give(host, self)
	var over := CanvasLayer.new()
	over.layer = 19
	host.add_child(over)
	over.add_child(NightAlarm.Clock.new(alarm))
	var all: Array = _plan.get("guards", [])
	_guards.resize(all.size())
	_downed.resize(all.size())
	_downed.fill(false)
	for i in all.size():
		if breaker == null or not breaker.keeps(i):
			_post(i)
	stolen = NightStolen.lay(self, all)
	_plant()
	skills.reset(host.player as Player)
	_keep(host.player as Player)
	if NightRules.trial:
		_trim_hud()
		if Trial.live != null:
			_told = Trial.live.heard.duplicate()
	elif breaker == null and not NightRules.blind:
		_say("dark", VeilDialogue.DARK_ROOM, 3.6)      # 방에 들어서며 하는 첫 말(greet)에서 이미 했으면 되풀이하지 않는다
	_music = MUSIC_START
	BgmPlayer.set_extra_attenuation_db(_music)
	ActorRig.stay = true
	tick(0.0)

func _exit_tree() -> void:
	if not NightRules.on or NightRules.stage != self:
		return
	var trial: bool = NightRules.trial
	NightRules.end()
	ActorRig.stay = false
	Engine.time_scale = 1.0
	if trial:
		return
	for q in _later + ([_next] if not _next.is_empty() else []):
		_unlearn(str(q[0]))          # 꺼내지 못한 말이다
	# 소리를 접고, 비켜서 있던 동안 불린 막의 곡을 돌려준다. 갈림길 지도와 브리핑은 곡을 부르지 않고 앞의 곡을 이어받는다.
	if NightSound.live != null:
		var song: String = BgmPlayer.asked
		NightSound.close()
		if song != "":
			BgmPlayer.play(song)
	BgmPlayer.set_extra_attenuation_db(0.0)

# 시험판에서는 체력과 VEIL 의 얼굴만 남긴다. 경험치와 점수와 스테이지 번호가 시험판에는 없다.
func _trim_hud() -> void:
	var h: StageHud = host.hud
	for c: Control in [h.xp_bar.get_parent(), (h.slots["fire_boost"] as Control).get_parent(), h.stage_label.get_parent(), h.score_label, h.trust_mark]:
		c.visible = false
	for c in h.hp_hearts.get_parent().get_children():
		(c as Control).visible = c == h.hp_hearts

# ─── 경비 ───

# 적 하나를 세운다. 본편에서는 다른 방의 적과 똑같이 구슬과 점수를 주되, 한 번 준 것은 다시 세워도 주지 않는다.
# 그러지 않으면 일부러 쓰러져서 모을 수 있다. 다시 세운 것은 이 방의 적의 수(전원 처치 보너스의 분모)에 또 넣지도 않는다.
func _stand(kind: int, key: String, at: Vector2, free: bool, traits: Dictionary = {}) -> Enemy:
	free = free or NightRules.trial or bool(_paid.get(key, false))
	if not free:
		if _paid.has(key):
			GameState.stage_enemies_spawned -= 1
		_paid[key] = false
	var e := host.waves._spawn_enemy(kind, at, -1, -1, false, free, traits) as Enemy
	if not free:
		e.killed.connect(func(_at: Vector2) -> void: _paid[key] = true)
	e.reset_physics_interpolation()
	return e

# 늦게 들어오는 경비("late")는 올 때가 되어 now_ 를 줄 때까지 세우지 않는다.
func _post(i: int, now_: bool = false) -> void:
	var d: Dictionary = _plan["guards"][i]
	var old := _guards[i] as Enemy if is_instance_valid(_guards[i]) else null
	if old != null:
		_forget(old)
		old.queue_free()
	if bool(d.get("late", false)) and not now_:
		_guards[i] = null
		_downed[i] = false
		return
	# 등 뒤에 살려 두고 온 경비는 요원이 온 쪽을 본다. 손전등을 이쪽으로 켜고 있으면 다시 서자마자 들킨다.
	var passed: bool = int(d.get("act", 0)) < now and (d["pos"] as Vector2).x < ((_plan["acts"] as Array)[now]["start"] as Vector2).x
	var e: Enemy = _stand(NightBlasts.type_of(d), str(i), d["pos"], bool(d.get("forged", false)),
		{"face": -1 if passed else int(d.get("face", 0)), "post": passed or bool(d.get("post", false)), "range": float(d.get("range", 90.0))})
	e.roused = false
	e.hp = NightRules.tough
	NightBlasts.recast(e)
	_guards[i] = e
	_downed[i] = false
	if is_instance_valid(_bodies.get(i)):
		(_bodies[i] as Node).queue_free()
	_bodies.erase(i)
	_found.erase(i)
	if bool(d.get("forged", false)):
		NightForged.make(e, host)
		return
	if bool(d.get("unseen", false)) or NightRules.blind:
		e.set_meta("no_marker", true)
	e.set_meta("unlit", bool(d.get("unlit", d.get("unseen", false))) or NightRules.blind or _tricked())
	enlist(e, i)

# 거짓 윤곽이 섞인 방인가. 진짜들은 손전등을 끄고 숨어 있다. 켜고 있으면 어느 것이 거짓인지 한눈에 보인다.
func _tricked() -> bool:
	return (_plan["guards"] as Array).any(func(d: Dictionary) -> bool: return d.has("of"))

# 방해 장치를 놓는다. 이미 서 있으면 새것으로 바꾼다.
func _plant() -> void:
	if jams.plant() or not _plan.has("jammer"):
		return
	if is_instance_valid(_jammer):
		_jammer.queue_free()
	_jammer = _stand(5, "jammer", _plan["jammer"]["pos"], false)
	_jammer.killed.connect(func(at: Vector2) -> void:
		Fx.death_burst(host, at, false, false)
		_back())

# 장치가 부서져 VEIL 이 돌아왔다. 요원의 자리에서부터 방을 다시 훑는다.
func _back() -> void:
	jam = 0.0
	LightsOut.wave_r = 0.0
	VeilFace.feel("spot", 1.8)
	_say("back", "다시 연결됐습니다. 이제 보입니다.", 2.4, true)

# 요원이 방해 장치에 얼마나 가까운가. 가장자리에서 옅어지기 시작해 조금만 더 들어가면 다 끊긴다(VeilSight 와 같은 값이다).
func _cut_off(p: Player) -> void:
	jams.tick(p)
	jam = 0.0
	if is_instance_valid(_jammer) and not _jammer.dead:
		var far: float = _jammer.global_position.distance_to(p.global_position)
		var edge: float = _jammer.jam_radius()
		jam = clampf((edge - far) / (edge * 0.35), 0.0, 1.0)
		if far < edge + jams.ahead() and jam <= 0.0:
			_say("jam", "앞에 방해 장치가 있습니다. 가까이 가면 저하고 연결이 끊기니까, 그것부터 부수세요.", 3.8, true)
	(_lines.material as ShaderMaterial).set_shader_parameter("shown", 1.0 - jam)

# 이 방의 경비로 받아들인다. 손전등을 쥐여 주고, 쓰러지면 몸을 남긴다. key 는 자료의 순서이고 증원이면 비운다.
func enlist(e: Enemy, key: int = -1) -> void:
	if e.behavior.wakes and not NightBlasts.is_bomber(e):      # 자폭병과 저격수와 드론은 손전등이 없다
		_torches[e] = NightTorch.give(e, host, false)
	_glow[e] = DARK_GUARD
	e.killed.connect(func(_at: Vector2) -> void:
		if key >= 0:
			_downed[key] = true
			_bodies[key] = e.visual
		else:
			_crew_bodies.append(e.visual)
		_forget(e)
		if (not _saying.is_empty() and _saying[3] == e) or (not _next.is_empty() and _next[4] == e):
			_take_back(true)
			_hush = 0.3
		if not _falling:
			skills.felled())

# 지금 만남에서 들키면 달려올 증원의 수
func crew_size() -> int:
	var all: Array = _plan.get("crew", NightRules.CREW)
	return int(all[mini(now, all.size() - 1)])

# VEIL 이 방의 조명을 이어받았다(CutLamps). 켜져 있던 불을 끄고 매달린 등도 모두 끈다. 눈앞에서 꺼진 것이 있으면 참을 준다.
# 한 번 이어받은 조명은 쓰러졌다가 다시 서도 VEIL 의 것이고, 들켜도 다시 켜지지 않는다(NightAlarm._raise).
func take_lights() -> bool:
	var seen: bool = alarm.on or lamps.any(func(l: NightLamp) -> bool: return l.lit and host.subtitles._in_view(l.global_position))
	unlit = true
	drop("alarm")
	if alarm.on:
		alarm.douse()
	for l in lamps:
		l.douse()
	return seen

func _forget(e: Enemy) -> void:
	if _torches.has(e) and is_instance_valid(_torches[e]):
		(_torches[e] as NightTorch).queue_free()
	_torches.erase(e)
	_glow.erase(e)

func living() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for n in _guards + alarm.crew:
		if n != null and is_instance_valid(n) and not (n as Enemy).dead and not (n as Enemy).harmless and not (n as Enemy).is_queued_for_deletion():
			out.append(n)
	return out

# 이 경비의 손전등이 이 자리를 비추는가.
func beams(e: Enemy, at: Vector2) -> bool:
	var t: NightTorch = _torches.get(e)
	return t != null and is_instance_valid(t) and t.light_at(at) >= 0.5

# 요원을 알아챈 경비가 있는가.
func fighting() -> bool:
	return living().any(func(e: Enemy) -> bool: return e.senses.engaged() or e.senses.noticing())

# ─── 매 프레임 ───

func tick(delta: float) -> void:
	if not NightRules.on or NightRules.stage != self or host.player == null or not is_instance_valid(host.player):
		return
	var p := host.player as Player
	_t += delta
	_stood = maxf(0.0, _stood - delta)
	_kept[0] += maxi(GameState.player_hp - _hp_was, 0)      # 만남 도중에 채운 체력은 쓰러져도 남는다. 그것을 내준 경비는 다시 잡아도 주지 않는다
	_hp_was = GameState.player_hp
	if not host.goal_reached:
		clock += delta
	LightsOut.flash_t = maxf(0.0, LightsOut.flash_t - delta)
	_spread_wave(p, delta)
	_cut_off(p)
	if not _falling:
		alarm.tick(delta, p)
		skills.tick(delta, p)
		if breaker != null:
			breaker.tick(delta)
	for n in _old:
		(n as CanvasItem).modulate = WASH.lerp(Color.WHITE, alarm.glow)
	_expose(p, delta)
	if shafts != null and not _falling:
		shafts.tick(delta, p)
	if rail != null:
		rail.tick(delta, p)
	_carry(p, delta)
	_light_bodies(p, delta)
	_find_bodies(p)
	if stolen != null:
		stolen.tick(delta, p)
	_tear(p, delta)
	_lead_camera(p, delta)
	_score(delta)
	_tell_shader()
	if not _falling:
		_step_acts(p)
		_open_door(p, delta)
		if stolen != null:
			stolen.speak(p)
		_speak(p, delta)

# 요원의 자리에서부터 퍼져 나가며 바닥과 발판의 끝, 적의 윤곽을 긋는다.
func _spread_wave(p: Player, delta: float) -> void:
	if NightRules.blind:
		LightsOut.wave_r = INF       # 훑지 못한다. 바닥의 줄은 소리가 닿는 순간에만 NightRail 이 긋는다
		return
	if is_finite(LightsOut.wave_r):
		if LightsOut.wave_r <= 0.0:
			LightsOut.wave_at = p.global_position + Vector2(0.0, -30.0)
		LightsOut.wave_r += WAVE * delta
		if LightsOut.wave_r > host._world_size.length():
			LightsOut.wave_r = INF
	var m: ShaderMaterial = _lines.material
	m.set_shader_parameter("me", p.global_position)
	m.set_shader_parameter("wave_at", LightsOut.wave_at)
	m.set_shader_parameter("wave_r", minf(LightsOut.wave_r, 100000.0))

# 이 자리에 드는 빛(0~1). 등과 켜진 손전등 가운데 가장 밝은 것이다.
# far 가 참이면 멀리 있는 사람의 눈에도 띄는 빛만 센다. 아무것도 모르고 걷는 경비의 짧은 빛은 그 경비의 눈이지, 요원을 모두에게 드러내지는 않는다.
func lit_at(at: Vector2, skip: Node2D = null, far: bool = false) -> float:
	var out: float = 0.0
	for l in lamps:
		out = maxf(out, l.light_at(at))
	if shafts != null:
		out = maxf(out, shafts.light_at(at))
	for e in _torches:
		if e != skip and is_instance_valid(_torches[e]) and not (far and (_torches[e] as NightTorch).goal < NightRules.BEAM):
			out = maxf(out, (_torches[e] as NightTorch).light_at(at))
	if torch != null and is_instance_valid(torch) and skip != host.player:
		out = maxf(out, torch.light_at(at))
	if rail != null and not (skip == host.player and (skip as Player).hiding):      # 대피 칸 속까지는 비치지 않는다
		out = maxf(out, rail.light_at(at))
	return out

# 요원이 드러났는가. 바닥에 고인 빛은 발로, 손전등의 빛줄기는 온몸으로 잰다.
func _expose(p: Player, delta: float) -> void:
	LightsOut.lit = p.torch_on or alarm.on
	for y: float in [-6.0, -28.0, -48.0]:
		LightsOut.lit = LightsOut.lit or lit_at(p.global_position + Vector2(0.0, y), p, true) >= 0.5
	var goal: float = NightRules.DARK_SEE if LightsOut.hides() else NightRules.LIT_SEE
	reach = move_toward(reach, goal, delta * (2400.0 if goal > reach else 620.0))

# 누가 손전등을 켜고 어디를 비추는가.
func _carry(p: Player, delta: float) -> void:
	for e in living():
		var t: NightTorch = _torches.get(e)
		if t == null or not is_instance_valid(t):
			continue
		var s: EnemySenses = e.senses
		var hot: bool = s.seeking() or s.engaged() or s.noticing()
		var lit: bool = not alarm.on and s.dazed <= 0.0 and (hot or not bool(e.get_meta("unlit", false)))
		t.goal = NightRules.BEAM if hot else NightRules.BEAM_CALM
		if lit != t.on and _t > 0.5:
			SfxPlayer.play_at("torch_click", e.global_position, -2.0 if lit else -6.0, 0.92 if lit else 0.80)
		t.on = lit
		var goal: float = CALM_TILT
		var mind := e.behavior as PatrolBehavior
		if mind != null and mind.state == PatrolBehavior.State.FIRING:
			goal = mind.slant
		elif s.engaged():
			goal = _slant(e, p.global_position + Vector2(0.0, -28.0) if s.sees else s.last_at + Vector2(0.0, -28.0))
		elif s.seeking():
			goal = _slant(e, s.seek_at + Vector2(0.0, -20.0)) if s.look_t < 0.0 else 0.20 * sin(s.look_t * 4.2)
		t.tilt = move_toward(t.tilt, goal, delta * (9.0 if s.engaged() else 2.4))
		e.lantern = t.on
		e.lantern_tilt = t.tilt
	torch.on = p.torch_on and not GameState.is_dead()
	torch.tilt = p.aim_tilt
	p.aim_up = p.torch_on or aim.target != null      # 겨눌 것이 있으면 달리는 동안에도 총을 들어 따라간다
	p.aim_tilt = move_toward(p.aim_tilt, aim.angle, delta * 11.0)
	for e in living():
		e.senses.glare = torch.on and torch.light_at(e.global_position + Vector2(0.0, -28.0)) >= 0.5
		if e.senses.glare and e.has_meta("no_marker") and not NightRules.blind:
			e.remove_meta("no_marker")       # 요원이 비춰 준 것은 VEIL 도 본다
			VeilFace.feel("spot", 1.6)
			_say("shown", "보입니다. 이제 겨누겠습니다.", 2.6)

func _slant(e: Enemy, to: Vector2) -> float:
	var d: Vector2 = to - (e.global_position + Vector2(15.0 * float(e.dir), -31.0))
	return clampf(atan2(d.y, maxf(absf(d.x), 40.0)), -NightRules.SIDE, NightRules.SIDE)

func _light_bodies(p: Player, delta: float) -> void:
	host.dark._light_agent(p, delta)
	for e in living():
		var rig := e.visual as ActorRig
		if rig == null or rig.mat == null:
			continue
		var goal: float = maxf(maxf(DARK_UNSEEN if e.has_meta("no_marker") else DARK_GUARD, alarm.glow), lit_at(e.global_position + Vector2(0.0, -28.0), e))
		_glow[e] = move_toward(float(_glow.get(e, DARK_GUARD)), goal, delta * 6.0)
		rig.mat.set_shader_parameter("night_lit", _glow[e])
	if is_instance_valid(_jammer) and _jammer.visual is ActorRig and (_jammer.visual as ActorRig).mat != null:
		(_jammer.visual as ActorRig).mat.set_shader_parameter("night_lit", maxf(maxf(DARK_GUARD, alarm.glow), lit_at(_jammer.global_position + Vector2(0.0, -22.0))))
	for n in _bodies.values() + _crew_bodies:
		var fallen := n as ActorRig if is_instance_valid(n) else null
		if fallen != null and fallen.mat != null:
			fallen.mat.set_shader_parameter("night_lit", maxf(maxf(DARK_BODY, alarm.glow), lit_at(fallen.global_position + Vector2(0.0, -7.0))))
	for l in lamps:
		var seen: bool = false
		for e in living():
			if l.lit and e.senses.sees_spot(Vector2(l.global_position.x, l.foot - 18.0)):
				seen = true
		l.watched = move_toward(l.watched, 1.0 if seen else 0.0, delta * 4.0)

# 쓰러진 경비를 다른 경비가 찾아낸다. 빛 속에 누워 있으면 멀리서도 보이고, 어둠 속이면 발에 걸릴 만큼 가까워야 보인다.
# 찾아낸 경비는 손전등을 켜고 그 자리로 가서 둘러본다. 그래서 어디에서 쓰러뜨리느냐가 다음 경비를 바꾼다.
# 총소리가 난 자리로 달려오는 경비("haste", NightStolen)는 쓰러진 동료를 보아도 멈추지 않는다.
func _find_bodies(p: Player) -> void:
	for i in _bodies:
		if _found.has(i) or not is_instance_valid(_bodies[i]):
			continue
		var at: Vector2 = (_bodies[i] as Node2D).global_position + Vector2(0.0, -7.0)
		var bright: bool = lit_at(at, p, true) >= 0.5
		for e in living():
			if e.has_meta("marked"):       # 한꺼번에 겨눈 경비다. 다음 순간 쓰러지므로 발견했다고 말하지 않는다
				continue
			if e.senses.engaged() or e.senses.noticing() or e.has_meta("haste") or not e.senses.sees_spot(at):
				continue
			if not bright and absf(at.x - e.global_position.x) > (SPOT if beams(e, at) else STUMBLE):
				continue
			if not e.is_clear(e.global_position + Vector2(0.0, EnemySenses.EYE_Y), at):
				continue
			_found[i] = true
			e.senses.heed(at)
			if not NightRules.blind:
				_say("body", "경비가 쓰러진 동료를 봤습니다. 저 근처를 뒤질 겁니다.", 3.4, false, e)
			break

# 거짓 윤곽은 총알이 지나가거나 손전등이 닿거나 요원이 바로 앞까지 가면 찢긴다.
func _tear(p: Player, delta: float) -> void:
	for i in _guards.size():
		var e := _guards[i] as Enemy if is_instance_valid(_guards[i]) else null
		if e == null or not e.has_meta("forged"):
			continue
		var torn: float = e.get_meta("forged")
		var mid: Vector2 = e.global_position + Vector2(0.0, -28.0)
		if torn <= 0.0:
			var hit: bool = p.global_position.distance_to(e.global_position) < 44.0 or (torch.on and torch.light_at(mid) >= 0.5)
			for b in host.get_tree().get_nodes_in_group("player_bullet"):
				var shot := b as Bullet
				var at: Vector2 = Geometry2D.get_closest_point_to_segment(mid, shot.was, shot.global_position) - mid if shot != null else Vector2.INF
				hit = hit or (absf(at.x) < 22.0 and absf(at.y) < 34.0)
			if not hit:
				continue
			SfxPlayer.play_at("bestiary_first_seen", mid)
			VeilFace.feel("worry", 2.4)
			_say("torn", "방금 그 윤곽, 제가 그린 게 아닙니다.", 3.0)
		torn += maxf(delta, 0.001) / TEAR
		e.set_meta("forged", minf(torn, 1.0))
		if torn >= 1.0:
			_downed[i] = true
			_guards[i] = null
			e.queue_free()

func _score(delta: float) -> void:
	var goal: float = 0.0 if alarm.loud() else MUSIC_HUSH
	for e in living():
		if e.senses.engaged() or e.senses.noticing():
			goal = 0.0
		elif e.senses.seeking():
			goal = maxf(goal, MUSIC_HUNT)
	_music = move_toward(_music, goal, delta * (24.0 if goal > _music else 3.5))
	BgmPlayer.set_extra_attenuation_db(_music)

# 출구 앞의 문. 요원이 곁에 서 있는 동안 VEIL 이 연다.
func _open_door(p: Player, delta: float) -> void:
	var gate: StageMidGate = host.mid_gate
	if gate._mid_gate_mode != "veil" or gate._mid_gate_opened:
		return
	var at_door: bool = absf(p.global_position.x - gate._mid_gate_x) <= NightRules.DOOR_NEAR and p.is_on_floor() and jam < 0.5
	if at_door:
		VeilFace.glance(host.get_viewport().get_canvas_transform() * Vector2(gate._mid_gate_x, p.global_position.y - 60.0), 0.3)
		_say("door", "문은 제가 열겠습니다. 그동안 주위를 봐 주세요.", 2.6)
	door = minf(1.0, door + delta / NightRules.DOOR_TIME) if at_door else maxf(0.0, door - delta * 1.6)
	DeviceArt.set_lamp(gate._mid_gate_lamp, DeviceArt.DANGER.lerp(DeviceArt.AMBER, minf(door * 3.0, 1.0)))
	if door >= 1.0:
		gate._open_mid_gate()

func _lead_camera(p: Player, delta: float) -> void:
	if breaker != null:
		return                       # 차단기로 어두워진 방의 화면은 밝을 때의 크기와 자리 그대로다(NightBreaker)
	_glance = lerpf(_glance, lead * float(p.facing), 1.0 - exp(-delta * 2.2))
	host.camera.global_position = Vector2(p.global_position.x + _glance, _view_y(p))

# 화면의 가운데 높이. 바닥을 제자리에 두고, 요원의 머리가 화면의 위 끝에 가까워질 때만 따라 올라간다.
# 요원을 그대로 따라가면 발판 사이를 뛰는 동안 바닥이 내려와서, VEIL 의 자막이 바닥의 경비를 덮는다.
# 카메라는 늦게 따라오므로 점프의 꼭대기를 미리 내다보고 움직인다.
func _view_y(p: Player) -> float:
	var cam: Camera2D = host.camera
	var tall: float = host.get_viewport().get_visible_rect().size.y / cam.zoom.y        # 폰은 방이 열린 다음에 화면의 크기가 바뀐다
	var rise: float = minf(p.velocity.y, 0.0)
	var head: float = p.global_position.y - TALL - rise * rise / (2.0 * Player.GRAVITY)
	return minf(float(cam.limit_bottom) - _step_up(p) - tall, head - HEAD_KEPT) + tall * 0.5

# 바닥이 층층이 내려가는 방에서, 화면을 맞출 바닥이 방의 바닥보다 얼마나 높은가. 단의 끝에 다가서면 곧 내려설 바닥으로 잡아서 밑을 먼저 보여 준다.
# 보는 쪽은 따지지 않는다. 따지면 끝에 서서 돌아볼 때마다 화면이 오르내린다.
func _step_up(p: Player) -> float:
	var low: float = -INF
	for off: float in [-NEAR_EDGE, 0.0, NEAR_EDGE]:
		low = maxf(low, MapData.floor_top(host._map_data, p.global_position.x + off))
	return host.GROUND_Y - low

# 방의 셰이더에 등과 손전등을 알려 준다. 그림이 구워진 방에서만 쓴다.
func _tell_shader() -> void:
	if BakedRoom.live == null:
		return
	var hung := PackedVector4Array()
	var bright := PackedFloat32Array()
	for l in lamps:
		if l.glow > 0.0 and hung.size() < 6:
			hung.append(Vector4(l.global_position.x, l.global_position.y, l.reach, l.foot))
			bright.append(l.glow)
	if rail != null:
		for l in rail.lights:
			if l.glow > 0.0 and hung.size() < 6:
				hung.append(Vector4(l.global_position.x, l.global_position.y + NightRail.DROP, NightRail.HALF, l.foot))
				bright.append(l.glow * NightRail.BRIGHT)
	var eyes := PackedVector4Array()
	var near := PackedVector4Array()
	var far := PackedVector4Array()
	var beam := PackedFloat32Array()
	var held: Array = [torch]
	held.append_array(_torches.values())
	# 여섯까지만 넘긴다(TORCHES). 화면 밖의 손전등이 자리를 차지하면 눈앞의 빛줄기가 벽을 비추지 못한다.
	var cam: Camera2D = host.camera
	var view: float = cam.get_screen_center_position().x
	var half: float = host.get_viewport().get_visible_rect().size.x * 0.5 / cam.zoom.x
	for n in held:
		var t := n as NightTorch if is_instance_valid(n) else null
		if t != null and absf(t.global_position.x + float(t.way) * NightRules.BEAM * 0.5 - view) > half + NightRules.BEAM * 0.5:
			continue
		if t != null and t.glow > 0.0 and eyes.size() < TORCHES:
			eyes.append(Vector4(t.global_position.x, t.global_position.y, t.tilt, float(t.way)))
			near.append(Vector4(t.ends[0], t.ends[1], t.ends[2], t.ends[3]))
			far.append(Vector4(t.ends[4], t.ends[5], t.ends[6], t.ends[7]))
			beam.append(t.glow)
	_paint("lamp_n", hung.size())
	_paint("torch_n", eyes.size())
	if not hung.is_empty():
		_paint("lamp_at", hung)
		_paint("lamp_on", bright)
	if not eyes.is_empty():
		_paint("torch_at", eyes)
		_paint("torch_near", near)
		_paint("torch_far", far)
		_paint("torch_on", beam)

func _paint(key: String, value: Variant) -> void:
	for m in BakedRoom.live._skins.values():
		(m as ShaderMaterial).set_shader_parameter(key, value)

# ─── 요원이 한 일 ───

# 지금 공격하면 제압할 경비. 아직 요원을 모르고, 앞의 가까운 데 막힌 것 없이 있어야 한다. 방해 장치도 가까이에서는 손으로 부순다.
func prey() -> Enemy:
	var p := host.player as Player
	var best: Enemy = null
	var gap: float = INF
	var near: Array[Enemy] = living()
	if is_instance_valid(_jammer) and not _jammer.dead:
		near.append(_jammer)
	for e in near:
		if e != _jammer and (e.senses.engaged() or e.senses.noticing()):
			continue
		if e.behavior is NightShield and (e.behavior as NightShield).covers(p.facing):
			continue
		var d: Vector2 = e.global_position - p.global_position
		var ahead: float = d.x * float(p.facing)
		# 다음 한 발이 셋에게 나뉘는 때에도 바짝 붙은 경비만 제압한다. 멀찍이서 누른 공격은 그 한 발을 쓰겠다는 뜻이다.
		var reach: float = NightRules.CLOSE_LIT if skills.armed or shafts != null and shafts.between(p, e.global_position.x) else NightRules.CLOSE
		if ahead > -8.0 and ahead <= minf(reach, gap) and absf(d.y) <= 40.0 \
				and e.is_clear(p.global_position + Vector2(0.0, -30.0), e.global_position + Vector2(0.0, -30.0)):
			best = e
			gap = ahead
	return best

# 공격을 눌렀다. 제압할 경비가 있으면 총을 쏘는 대신 뛰어든다.
func strike() -> bool:
	var e: Enemy = prey()
	if e == null:
		return false
	(host.player as Player).pounce = NightPounce.new(host.player as Player, e)
	return true

# 뛰어든 요원의 개머리가 닿았다.
func fell(e: Enemy) -> void:
	Fx.skid_dust(host, (host.player as Player).global_position, (host.player as Player).facing)
	silence(e)

# 지금 누른 공격을 참는가. 천장의 빛을 뚫고 나가 그 뒤의 경비에게 닿기 직전이면 그렇다(NightShafts).
func holds_fire() -> bool:
	return shafts != null and shafts.holds_fire(host.player as Player)

# 소리 없이 쓰러뜨린다.
func silence(e: Enemy) -> void:
	e.set_meta("hushed", true)
	SfxPlayer.play("takedown")
	hushing = true
	e.take_damage(99)
	hushing = false
	Fx.kill_hitstop(host.get_tree())
	if e != _jammer:
		skills.quiet()

# 몸이 이만큼 가까이 겹친 것들. 방해 장치도 든다.
func near(span: Vector2) -> Array[Enemy]:
	var at: Vector2 = (host.player as Node2D).global_position
	var out: Array[Enemy] = living()
	if is_instance_valid(_jammer) and not _jammer.dead:
		out.append(_jammer)
	return out.filter(func(e: Enemy) -> bool: return absf(e.global_position.x - at.x) < span.x and absf(e.global_position.y - at.y) < span.y)

func flip_torch() -> void:
	var p := host.player as Player
	p.torch_on = not p.torch_on
	SfxPlayer.play("torch_click", 0.0, 1.0 if p.torch_on else 0.86)

func on_shot() -> void:
	marks.ring(host.player.global_position + Vector2(0.0, -30.0), NightRules.HEAR_SHOT)
	skills.shot(aim)
	if stolen != null:
		stolen.on_shot(host.player.global_position)

# 폭발물이 터졌다(Grenade).
func on_blast(at: Vector2) -> void:
	marks.ring(at, NightRules.HEAR_SHOT)

func on_lamp_broken(l: NightLamp) -> void:
	marks.ring(Vector2(l.global_position.x, l.foot - 20.0), NightRules.HEAR_LAMP)
	if not NightRules.trial and not _saying.is_empty() and _saying[0] in ["lamp", "screen"]:
		_take_back(true)             # 말한 대로 했다. 경비가 살피러 온다는 말이 제때 나오게 자리를 비운다

# 마주 보고 쏜 총알을 경비의 방탄조끼가 버텼다. 방패병은 조끼가 아니라 방패로 막는다(NightShield).
func on_held(e: Enemy) -> void:
	if e.behavior is ShieldBehavior:
		return
	_say("plate", "앞은 방탄조끼가 막습니다. 뒤에서는 한 발이면 됩니다.", 3.4)

# 경비가 요원을 알아챘다.
func on_seen(e: Enemy) -> void:
	if _spot.is_empty():
		_spot = [e.global_position + Vector2(0.0, EnemySenses.EYE_Y), host.player.global_position + Vector2(0.0, -28.0)]

# ─── 쓰러지고 다시 서기 ───

# 요원이 쓰러졌다(StageDeath). 이 방이 맡으면 참을 준다.
func fall() -> bool:
	if not NightRules.on and (breaker == null or not breaker.hurry()):
		return false
	if not _falling:
		_falling = true
		falls += 1
		_beat()
	return true

# 쓰러졌거나 막 다시 섰는가. 그동안은 레벨업 화면을 띄우지 않는다(Stage).
func down() -> bool:
	return _falling or _stood > 0.0

func _beat() -> void:
	host._death_beat_active = true
	host.player.call("cancel_hit_slowmo")
	Engine.time_scale = 0.22
	var layer := CanvasLayer.new()
	layer.layer = 17                 # 체력과 자막은 남기고 방만 덮는다
	host.add_child(layer)
	var veil := ColorRect.new()
	veil.color = Color(0.012, 0.018, 0.028, 0.0)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(veil)
	if not await _real(0.48):
		return
	var tw: Tween = veil.create_tween().set_ignore_time_scale(true)
	tw.tween_property(veil, "color:a", 1.0, 0.14)
	if not await _real(0.18):
		return
	Engine.time_scale = 1.0
	_restart()
	tw = veil.create_tween()
	tw.tween_interval(0.05)
	tw.tween_property(veil, "color:a", 0.0, 0.18)
	tw.tween_callback(layer.queue_free)
	host._death_beat_active = false
	_falling = false

# 늦춘 속도와 상관없이 secs 초를 기다린다.
func _real(secs: float) -> bool:
	await host.get_tree().create_timer(secs, false, false, true).timeout
	return host.is_inside_tree()

# 몇째 만남(0 부터)의 처음으로 건너뛴다.
func skip_to(act: int) -> void:
	now = clampi(act, 0, (_plan["acts"] as Array).size() - 1)
	owed = now
	_restart()

func _restart() -> void:
	var p := host.player as Player
	for g: String in ["enemy_bullet", "player_bullet"]:
		for b in host.get_tree().get_nodes_in_group(g):
			b.queue_free()
	if NightRules.trial:
		GameState.player_hp = GameState.effective_max_hp()
	else:
		_give_back(p)
	if p.pounce != null:
		p.pounce.drop()
		p.pounce = null
	p.global_position = (_plan["acts"][now] as Dictionary)["start"]
	p.velocity = Vector2.ZERO
	p.facing = 1
	p.dash_timer = 0.0
	p.dash_cd = 0.0
	p.attack_cd = 0.0
	p.fire_slow_t = 0.0
	p.invuln = 0.4
	p.torch_on = false
	p.aim_tilt = 0.0
	p.reset_physics_interpolation()
	var rig := p.visual as AgentRig
	if rig != null:
		rig.rise()
	var all: Array = _plan["guards"]
	for i in all.size():
		if (int((all[i] as Dictionary).get("act", 0)) >= now or not _downed[i]) and (breaker == null or not breaker.keeps(i)):
			_post(i)
	if breaker != null:
		breaker.again()
	var hung: Array = _plan.get("lamps", [])
	for i in hung.size():
		if int((hung[i] as Dictionary).get("act", 0)) >= now:
			lamps[i].mend(not unlit)
	_plant()
	if rail != null:
		rail.calm()
	alarm.reset()
	skills.reset(p)
	if shafts != null:
		shafts.calm()
	_hold_tongue()
	_stood = 0.8
	for n in _crew_bodies:
		if is_instance_valid(n):
			(n as Node).queue_free()
	_crew_bodies = []
	LightsOut.flash_t = 0.0
	LightsOut.wave_r = 0.0
	reach = NightRules.DARK_SEE
	marks.recall()
	if not _spot.is_empty():
		marks.recall(_spot[0], _spot[1])
	_spot = []
	var cam: Camera2D = host.camera
	_glance = lead
	_lead_camera(host.player as Player, 0.0)
	cam.reset_smoothing()
	tick(0.0)

# 만남을 시작하는 몸을 적어 둔다.
func _keep(p: Player) -> void:
	_kept = [GameState.player_hp, p.barrier_ready, p.barrier_charge_t]
	_hp_was = GameState.player_hp

# 본편에서 다시 서는 몸. 이 만남을 시작할 때의 것으로 되돌린다. 체력이 하나였으면 둘로 선다. 한 번 맞을 때마다 처음으로 돌아가면 배울 틈이 없다.
func _give_back(p: Player) -> void:
	GameState.player_hp = mini(maxi(int(_kept[0]), 2), GameState.effective_max_hp())
	_hp_was = GameState.player_hp
	p.barrier_ready = bool(_kept[1])
	p.barrier_charge_t = float(_kept[2])
	p.skill_cd = 0.0
	p.skill_charges = p.skill_max_charges
	p._cancel_grenade_charge()
	p.apply_knockback(Vector2.ZERO, 0.0)

func _step_acts(p: Player) -> void:
	var acts: Array = _plan["acts"]
	while now + 1 < acts.size() and p.global_position.x >= float((acts[now + 1] as Dictionary)["x"]):
		now += 1
		owed += 1
		marks.recall()
		if NightRules.trial:
			GameState.player_hp = GameState.effective_max_hp()   # 다시 시작하면 가득 차므로, 이어서 온 요원도 같은 몸으로 시작한다
		_keep(p)
	if not _spot.is_empty() and not fighting():
		_spot = []
	# 만남을 지나면 스킬을 하나 고른다. 싸우거나 뛰는 중에 화면을 멈추지 않고, 조용해지면 띄운다.
	if owed > 0 and Trial.live != null and not host.goal_reached and p.is_on_floor() and not alarm.on and not fighting() and _stood <= 0.0:
		owed -= 1
		Trial.live.offer()

# 시험판의 출구에 닿았다. 본편은 다른 방처럼 StageClear 의 차례를 탄다.
func finish() -> void:
	(host.player as Player).clear_protect = true
	host.stage_clear._walk_out()
	if Trial.live != null:
		Trial.live.done(self)

# ─── VEIL 의 말 ───
# 한 방에서 같은 말을 두 번 하지 않는다. 다시 시작해도 마찬가지다. 본편에서는 다른 어두운 방에서 배운 것도 되풀이하지 않는다.
# 말하는 중에 할 말이 또 생기면 끝나기를 기다린다. 너무 늦어 때를 놓쳤으면 하지 않고 다음 기회로 미룬다.
# 급한 말은 기다리지 않는다. 하던 말을 거두고, 그것이 다 사라진 다음에 혼자 나온다. 줄이 쌓이면 지금 할 일이 무엇인지 알 수 없다.
# 읽을 새도 없이 거둔 말은 듣지 않은 것으로 치고 다음 기회에 다시 한다.
const STALE: float = 3.0
const FADE: float = 0.17             # 거둔 말이 사라지는 시간
const READ: float = 0.45             # 떠 있을 시간에서 이만큼을 채웠으면 읽은 것으로 친다
const TRIES: int = 3                 # 읽을 새가 없었어도 이만큼 띄웠으면 그만한다
const HELLO: float = 4.5             # 방에 들어서며 하는 첫 말이 떠 있는 시간(StageVeilBeats)
const BACK_TURNED: String = "경비가 등을 돌리고 있습니다. '제압'이 뜰 때까지 다가가서 공격하세요."
# 한 번 배우면 다른 어두운 방에서도, 다음 판에서도 그대로 쓰는 것. GameState.explained 에 "dark_" 를 붙여 적는다.
const LESSONS: Array[String] = ["dark", "first", "seek", "lamp", "screen", "steps", "plate", "body", "call", "alarm", "gap", "cut", "jam", "bomb", "bomb_me", "clang",
	"post", "lever", "blind", "volley", "armed", "follow", "turn", "call_out", "slip", "pierce", "cross", "lure"]

# 방에 들어서며 하는 첫 말. 처음 들어온 어두운 방이면 VEIL 이 여기서 무엇을 해 주는지도 이어서 말한다. 밝은 방이면 그대로 돌려준다.
func greet(line: String) -> String:
	if not NightRules.on:
		return line
	var fresh: bool = not _told.has("dark") and not NightRules.blind
	if fresh:
		_learn("dark")
		line = Loc.t(line) + " " + Loc.t(VeilDialogue.DARK_ROOM)
	_saying = ["dark" if fresh else "hello", _t, HELLO, null]
	_hush = HELLO + 0.3
	return line

func _learn(key: String) -> void:
	_told[key] = true
	if not NightRules.trial and LESSONS.has(key):
		GameState.learn("dark_" + key)

func _unlearn(key: String) -> void:
	_told.erase(key)
	if not NightRules.trial and LESSONS.has(key):
		GameState.unlearn("dark_" + key)

# now_ 는 때를 놓치면 소용없는 말이다. about 은 그 말이 가리키는 경비다.
func _say(key: String, line: String, secs: float, now_: bool = false, about: Enemy = null) -> void:
	if _told.has(key) or jam >= 0.5 or (host.goal_reached and not NightRules.trial):
		return
	_learn(key)
	var left: float = host.subtitles.wait_left(now_)          # 줄에서 기다리다 나온 말(StageSubtitles.tell)을 아직 읽는 중이면 그것도 기다린다
	if _hush <= 0.0 and left <= 0.0:
		_show(key, line, secs, now_, about)
	elif now_:
		if _hush > 0.0:
			_take_back()
			left = FADE
		_next = [key, line, secs, left, about]
		_hush = left + secs + 0.6
	else:
		_hush = maxf(_hush, left)
		_later.append([key, line, secs, _t + STALE])

func _show(key: String, line: String, secs: float, now_: bool, about: Enemy) -> void:
	_hush = secs + 0.6
	_saying = [key, _t, secs, about]
	_tries[key] = int(_tries.get(key, 0)) + 1
	host.subtitles._show_veil_subtitle(line, secs, false, now_)
	var named: Node2D = about          # 말로 가리키는 것에 VEIL 의 얼굴에서 실이 뻗는다
	if key == "lamp" or key == "screen":
		named = aim.target as Node2D
	elif key == "jam":
		named = _jammer
	if is_instance_valid(named):
		host.veil_beats._point_at(named, minf(secs * 0.7, 2.6))

# 떠 있는 말을 읽을 만큼 보여 주었는가.
func _read() -> bool:
	return _saying.is_empty() or _t - float(_saying[1]) >= float(_saying[2]) * READ

# 하던 말을 거둔다. 시킨 대로 해서 거두는 말(heeded)은 읽을 새가 없었어도 배운 것이다.
func _take_back(heeded: bool = false) -> void:
	if not _saying.is_empty():
		host.subtitles.hush()
	if not _next.is_empty() and not heeded:
		_unlearn(str(_next[0]))
	if not _saying.is_empty() and not heeded and not _read() and int(_tries.get(_saying[0], 0)) < TRIES:
		_unlearn(str(_saying[0]))
	_next = []
	_saying = []
	_hush = minf(_hush, FADE)

# 이 말이 떠 있거나 기다리고 있으면 거둔다. 무전이 끝났는데 무전을 끊으라는 말이 남아 있으면 안 된다(NightAlarm).
func drop(key: String) -> void:
	for i in range(_later.size() - 1, -1, -1):
		if _later[i][0] == key:
			_later.remove_at(i)
			_unlearn(key)
	if (not _saying.is_empty() and _saying[0] == key) or (not _next.is_empty() and _next[0] == key):
		_take_back()

# 쓰러졌다가 다시 선다. "10초만 버티십시오"는 쓰러지기 전의 일이다. 기다리던 말도 함께 거둔다.
func _hold_tongue() -> void:
	for q in _later:
		_unlearn(str(q[0]))
	_later.clear()
	_take_back()
	_hush = 0.3

# 요원의 앞에서 등을 보이고 있는 경비. 화면에 들어와 있고 같은 바닥에 서 있어야 한다.
func _turned_away(p: Player) -> Enemy:
	for e in living():
		if jams.hides(e) or skills.armed or e.has_meta("marked"):       # 지금 쏘면 셋까지 맞히는데 붙으라고 하면 안 된다
			continue
		var gap: float = (e.global_position.x - p.global_position.x) * float(p.facing)
		if gap > 0.0 and gap < 430.0 and e.dir == p.facing and absf(e.global_position.y - p.global_position.y) < 40.0 \
				and e.senses.mood == EnemySenses.Mood.UNAWARE and not e.has_meta("no_marker") and not e.senses.blind:
			return e
	return null

func _speak(p: Player, delta: float) -> void:
	_hush = maxf(0.0, _hush - delta)
	if not _next.is_empty():
		_next[3] -= delta
		if float(_next[3]) <= 0.0:
			var due: Array = _next
			_next = []
			_show(str(due[0]), str(due[1]), float(due[2]), true, due[4] if is_instance_valid(due[4]) else null)
		return
	if _hush <= 0.0:
		_saying = []
	while _hush <= 0.0 and not _later.is_empty():
		var q: Array = _later.pop_front()
		_told.erase(q[0])
		if _t <= float(q[3]):
			_say(str(q[0]), str(q[1]), float(q[2]))
		else:
			_unlearn(str(q[0]))
	if not NightRules.trial and not _saying.is_empty() and _saying[0] == "first" and is_instance_valid(_saying[3]) \
			and (_saying[3] as Enemy).senses.mood != EnemySenses.Mood.UNAWARE:
		_take_back()                 # 등을 돌리고 있다고 말한 경비가 소리를 듣고 돌아섰다
	# 본편의 요원은 안내를 읽고 시작하지 않으므로 첫 말이 떠 있는 채로 달려온다. 경비에게 닿기 전에 말해야 한다.
	if not NightRules.trial and not NightRules.blind and not _told.has("first") and _read() and not alarm.on and not fighting() and not aim.target is NightLamp:
		var back: Enemy = _turned_away(p)
		if back != null:
			_say("first", BACK_TURNED, 3.8, true, back)
	if blasts != null:
		blasts.speak()
	if breaker != null:
		breaker.speak(p)
	if _hush > 0.0:
		return
	var one := _guards[0] as Enemy if is_instance_valid(_guards[0]) else null
	if NightRules.trial and _t >= 0.7 and now == 0 and one != null and not one.dead and one.senses.mood == EnemySenses.Mood.UNAWARE and one.dir > 0:
		_say("first", BACK_TURNED, 3.8, false, one)
	if _hush > 0.0:
		return
	for e in living():
		if e.senses.seeking() and absf(e.velocity.x) > 10.0 and not e.has_meta("haste") and host.subtitles._in_view(e.global_position) and p.global_position.distance_to(e.global_position) < 520.0 and (blasts == null or not blasts.busy()) and (breaker == null or breaker.heard(e)):
			_say("seek", "경비가 소리를 들은 것 같습니다. 이쪽으로 오니까 비키세요.", 3.2, false, e)
			return
	if aim.target is NightScreen:
		_say("screen", "저 화면을 쏘면 어두워집니다. 대신 깨지는 소리가 큽니다.", 3.2)
	elif aim.target is NightLamp:
		_say("lamp", "저 전등을 쏘면 어두워집니다. 대신 깨지는 소리가 큽니다.", 3.2)
	elif (now >= 2 or not NightRules.trial) and not NightRules.blind and marks.hears_steps():
		_say("steps", "발소리는 나는데 저한테는 안 보입니다. 손전등으로 비춰 주세요.", 4.2)
