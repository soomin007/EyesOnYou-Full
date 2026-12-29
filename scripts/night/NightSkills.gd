class_name NightSkills
extends RefCounted

# 어두운 방 시험판에서 고르는 스킬(docs/design/dark_trial.md 의 스킬 절).
# 예전 스킬 트리의 세 계열을 그대로 쓰되, 숫자를 키우는 대신 한 번 누르는 일이 해내는 일을 바꾼다. 멈춰서 살피게 하는 스킬은 두지 않는다.
# 만남 하나를 지날 때마다 셋 가운데 하나를 고른다(Trial.offer). 방어막만 본편의 것을 그대로 쓰고, 나머지는 여기서만 센다.
# 본편의 어두운 방에서는 이 여섯이 켜지지 않고(has), 요원이 익힌 본편의 스킬이 그대로 돈다.
#
#   EOY_NIGHT_SKILLS=mark,sweep 처럼 적으면 처음부터 갖고 시작한다. 도구(tools/night_play.py)가 쓴다.

# 한 번에 보여 주는 셋. 다시 하면 두 묶음의 차례가 바뀐다. 앞의 것과 뒤의 것이 서로 맞물리게 짝을 지었다.
const SETS: Array = [
	[
		{"id": "mark", "art": "multishot", "tier": 1, "family": SkillTreeData.FAMILY_COMBAT, "name": "연속 조준",
			"desc": "경비 한 명을 소리 없이 쓰러뜨리면, 다음 사격 때 VEIL이 앞에 있는 경비를 셋까지 한꺼번에 겨눠 줍니다."},
		{"id": "chain", "art": "dash_boost", "tier": 2, "family": SkillTreeData.FAMILY_MOBILITY, "name": "가속",
			"desc": "경비를 쓰러뜨리면 3초 동안 더 빨리 달립니다. 대시도 바로 찹니다."},
		{"id": "barrier", "art": "barrier", "tier": 1, "family": SkillTreeData.FAMILY_SURVIVAL, "name": "방어막",
			"desc": "10초마다 방어막이 찹니다. 공격을 한 번 막아 줍니다."},
	],
	[
		{"id": "pierce", "art": "fire_boost", "tier": 3, "family": SkillTreeData.FAMILY_COMBAT, "name": "관통탄",
			"desc": "총알이 경비를 뚫고 뒤에 선 경비까지 맞힙니다. 마주 본 경비는 세 발 대신 두 발에 쓰러집니다."},
		{"id": "sweep", "art": "dash", "tier": 1, "family": SkillTreeData.FAMILY_MOBILITY, "name": "대시 제압",
			"desc": "대시로 스치고 지나간 경비가 소리 없이 쓰러집니다."},
		{"id": "dark", "art": "veil", "tier": 1, "family": SkillTreeData.FAMILY_SURVIVAL, "name": "빠른 소등",
			"desc": "들켜서 켜진 불을 VEIL이 5초 만에 끕니다. 원래는 10초가 걸립니다."},
	],
]
const MARKS: int = 3                 # 연속 조준이 한꺼번에 겨누는 수
const BEAT: float = 0.075            # 그 사이의 박자. 셋을 다 맞힐 때까지 경비가 움직이는 데 걸리는 시간(NightRules.REACT)보다 짧다
const RUSH: float = 3.0              # 가속이 이어지는 시간
const HASTE: float = 1.35
const SOON: float = 5.0              # 빠른 소등
const BRUSH: Vector2 = Vector2(30.0, 44.0)      # 대시로 스치는 거리

static var owned: Dictionary = {}
static var turn: int = 0             # 이번 판에서 먼저 보여 줄 묶음

var night: StageNight = null
var armed: bool = false              # 다음에 쏠 때 셋까지 한꺼번에 맞힌다
var rush_t: float = 0.0
var _salvo: Array = []               # 이어서 쏠 것 [남은 시간, 경비]
var _marked: Array = []              # 겨눠 둔 경비. 이들에게는 앞에서 쏘아도 한 발이다
var _mark_t: float = 0.0
var _wisp: float = 0.0

func _init(owner: StageNight) -> void:
	night = owner

# ─── 고르기 ───

static func has(id: String) -> bool:
	return NightRules.trial and owned.has(id)

# 시험판을 처음부터 다시 한다.
static func forget() -> void:
	owned = {}
	for id in OS.get_environment("EOY_NIGHT_SKILLS").split(",", false):
		learn(id)

static func learn(id: String) -> void:
	owned[id] = true
	if id == "barrier":
		GameState.add_skill(id)

# 몇 번째(0 부터) 고르는 셋. 이미 익힌 것은 빼고 보여 준다.
static func cards(time: int) -> Array:
	return (SETS[(time + turn) % SETS.size()] as Array).filter(func(c: Dictionary) -> bool: return not owned.has(c["id"]))

static func names() -> String:
	var out: PackedStringArray = []
	for s: Array in SETS:
		for c: Dictionary in s:
			if owned.has(c["id"]):
				out.append(str(c["name"]))
	return ", ".join(out)

# 방금 골랐다.
func learned(id: String) -> void:
	if id == "barrier":
		(night.host.player as Player).barrier_ready = true

# ─── 규칙에 끼치는 일 ───

# 총알 하나가 방탄조끼를 깎는 몫. 조끼는 셋을 버티고, 방의 자료에 따라 다섯까지 버틴다(NightRules.tough).
# 관통탄이 조끼를 한 발에 뚫던 때에는 뒤로 돌아갈 까닭이 사라져서, 앞만 보고 쏘는 사람도 한 번도 쓰러지지 않고 끝까지 갔다.
# 본편에서는 사격 계열의 첫 단계(속사)가 같은 몫을 한다. 밝은 방의 스킬을 고쳐도 어두운 방이 어려워지지 않게 그대로 둔 것이다. 단계가 더 올라도 두 발 밑으로는 내려가지 않는다.
static func bite() -> int:
	return 2 if has("pierce") or (not NightRules.trial and GameState.get_skill_tier("fire_boost") >= 1) else 1

static func alarm_secs() -> float:
	return SOON if has("dark") else NightRules.ALARM

# 소리 없이 한 명을 쓰러뜨렸다.
func quiet() -> void:
	if has("mark") and not armed:
		armed = true
		VeilFace.feel("spot", 1.4)
		night._say("armed", "다음은 셋까지 한 번에 겨누겠습니다.", 2.6)

func felled() -> void:
	if has("chain"):
		(night.host.player as Player).dash_cd = 0.0
		rush_t = RUSH

# 요원이 쏘았다. 첫 발은 늘 하던 대로 나가고, 나머지는 박자를 두고 이어서 나간다.
func shot(aim: VeilAim) -> void:
	if not armed or not aim.target is Enemy:
		return
	armed = false
	_unmark()
	_mark_t = 0.5
	_marked = [aim.target]
	_marked.append_array(aim.also)
	for i in _marked.size():
		(_marked[i] as Enemy).set_meta("marked", true)
		if i > 0:
			_salvo.append([BEAT * float(i), _marked[i]])

func tick(delta: float, p: Player) -> void:
	_mark_t = maxf(0.0, _mark_t - delta)
	if _mark_t <= 0.0 and not _marked.is_empty():
		_unmark()
	for s in _salvo:
		s[0] -= delta
	while not _salvo.is_empty() and float(_salvo[0][0]) <= 0.0:
		var e: Variant = _salvo.pop_front()[1]
		if is_instance_valid(e) and not (e as Enemy).dead and not GameState.is_dead():
			night.aim.snap(e)
			p.fire_again()
	if has("sweep") and p.dash_timer > 0.0:
		p.invuln = maxf(p.invuln, 0.05)
		for e in night.near(BRUSH):
			night.silence(e)
	rush_t = maxf(0.0, rush_t - delta)
	p.haste = HASTE if rush_t > 0.0 else 1.0
	_wisp -= delta
	if rush_t > 0.0 and _wisp <= 0.0 and p.is_on_floor() and absf(p.velocity.x) > Player.SPEED:
		_wisp = 0.14
		Fx.dash_trail(night.host, p.global_position, p.facing, true)

func _unmark() -> void:
	for e in _marked:
		if is_instance_valid(e):
			(e as Enemy).remove_meta("marked")
	_marked = []
	_salvo = []

# 만남을 처음부터 다시 한다. 시험판의 방어막은 찬 채로 시작한다. 본편의 방어막은 StageNight 가 만남을 시작할 때의 것으로 되돌린다.
func reset(p: Player) -> void:
	_unmark()
	armed = false
	rush_t = 0.0
	p.haste = 1.0
	if NightRules.trial:
		p.barrier_ready = has("barrier")
		p.barrier_charge_t = 0.0
