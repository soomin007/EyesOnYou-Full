class_name CutLamps
extends Node2D

# 방의 조명을 움직이는 케이블. 어두운 방(StageNight)에만 놓는다. 들켰을 때 방에 불이 켜지고 증원이 몰려오는 것이 이 케이블의 일이다.
# 경비가 무전을 치는 동안 보랏빛이 배전함에서 천장의 등으로 몰려가고, 무전이 끝나면 불이 켜진다. 요원이 손을 대면 VEIL 의 빛이
# 배전함으로 들어가 등까지 가고, 그때부터 조명은 VEIL 의 것이다.
#
#   켜져 있던 등은 한꺼번에 번쩍이고 꺼진다. 밑에 있던 경비는 눈을 가리고 섰다가, 요원을 마지막으로 본 자리를 뒤지러 간다.
#   방의 자료에 "glare" 가 있으면, 불이 켜져 있지 않을 때 손을 대도 눈앞에 매달린 등이 하나하나 번쩍이고 꺼져 그 밑의 경비가 눈을 가린다(_glare).
#   그 뒤로 방이 끝날 때까지, 요원에게 덤비는 경비가 있으면 그 머리 위의 등이 한 번 번쩍여 눈을 가린다(_guard).
#   다시 들켜도 불은 켜지지 않고 증원도 오지 않는다. 총소리와 총구의 불빛은 그대로 경비를 부른다.
#
# 불을 켜고 끄는 셈은 어두운 방의 규칙이 그대로 한다(NightAlarm, StageNight.take_lights). 여기서는 그것을 케이블의 빛으로 보이고,
# 손을 댄 다음 조명을 넘기는 일만 한다. 배전함을 쏘아 부수면 불만 꺼진다. 배전함을 그냥 두어도 VEIL 은 10초 뒤에 불을 끄고, 그때는 다시 들키면 또 켜진다.

const CALLED: float = 0.75               # 무전이 끝나기 직전에 보랏빛이 몰린 정도. 불이 켜지면 1 이다
const BLIND: float = 1.7                 # 등이 번쩍이고 꺼진 다음 경비가 눈을 가리고 서 있는 시간
const APART: float = 300.0               # 한꺼번에 번쩍이는 천장의 등 사이
const BURST: Color = Color(0.80, 0.96, 1.0)
const GLARE_SIDE: float = 30.0           # 매달린 등이 번쩍일 때 빛의 가장자리 밖으로 이만큼까지 눈이 부시다
const GUARD_NEAR: float = 420.0          # 요원에게서 이만큼 안에 들어와 덤비는 경비의 머리 위에서 번쩍인다
const GUARD_STUN: float = 1.5
const GUARD_REST: float = 3.0            # 한 번 번쩍인 등이 다시 달아오르기까지. 늘 눈을 가려 주면 숨을 까닭이 없다

var stage: CutStage = null
var night: StageNight = null
var box: CutBox = null
var cable: CutCable = null
var ours: bool = false
var hum: float = 0.0                     # VEIL 의 빛이 몰려 흐르는 정도(0~1)
var _seen: bool = false                  # 이어받는 순간 눈앞에서 꺼진 등이 있었는가
var _glares: bool = false
var _lesson: String = ""                 # 배전함을 쏘라는 말의 이름
var _rest: float = 0.0

# 본편의 방 자료 한 항목으로 세운다(항목의 뜻은 CutRoom 의 머리말). at 은 케이블이 닿는 등의 자리다.
static func place(s: CutStage, one: Dictionary) -> CutLamps:
	var g := CutLamps.new()
	g.stage = s
	g.night = s.host.night
	g.position = one["at"]
	g._lesson = str((one.get("hint", [""]) as Array)[0])
	g._glares = bool(one.get("glare", false))
	g.cable = CutCable.out(one)
	s.host.add_child(g.cable)
	g.box = CutBox.of(one["box"])
	s.host.add_child(g.box)
	g.box.cut.connect(g._on_cut)
	g.box.broken.connect(g._on_broken)
	s.host.add_child(g)
	if one.has("post"):
		g.box.stand(s.host.GROUND_Y)
	g.night.cord = g
	return g

# ─── 말할 때 ───

# 불이 켜졌고 배전함이 눈앞에 있을 때에만 쏘라고 말한다. 어두울 때 말하면 숨어 있는 요원에게 총소리를 내라는 말이 된다.
func cue() -> bool:
	return not box.done and night.alarm.on and stage.host.subtitles._in_view(box.global_position)

# 막 들켰을 때, VEIL 이 10초를 버티라는 말 대신 배전함을 쏘라고 말할 참인가(NightAlarm). 이미 배운 사람에게는 다시 말하지 않는다.
func speaks() -> bool:
	return cue() and not GameState.knows(_lesson)

# 불을 끄겠다는 말. 이어받는 순간 눈앞에서 꺼지는 등이 있을 때에만 한다.
func keeps_word() -> bool:
	return _seen

# ─── 케이블의 빛 ───

func _physics_process(delta: float) -> void:
	var a: NightAlarm = night.alarm
	hum = maxf(0.0, hum - delta * 0.9)
	var heat: float = hum
	if not ours:
		heat = 1.0 if a.on else (CALLED * clampf(a.call_t / NightRules.CALL, 0.0, 1.0) if a.calling else 0.0)
	cable.rush = move_toward(cable.rush, heat, delta * 5.0)
	if ours:
		_guard(delta)

# 덤비는 경비의 눈을 가려 준다. 요원과 가장 가까운 한 사람에게만 한다.
func _guard(delta: float) -> void:
	_rest = maxf(0.0, _rest - delta)
	if _rest > 0.0:
		return
	var at: Vector2 = stage.agent().global_position
	var who: Enemy = null
	for e: Enemy in night.living():
		if not e.senses.engaged() or e.senses.dazed > 0.0 or not e.on_screen(-20.0) or e.global_position.distance_to(at) > GUARD_NEAR:
			continue
		if who == null or e.global_position.distance_to(at) < who.global_position.distance_to(at):
			who = e
	if who == null:
		return
	_rest = GUARD_REST
	hum = 1.0
	who.dazzle(GUARD_STUN, who.global_position.x + float(who.dir))
	SfxPlayer.play_at("light_clunk", who.global_position, -3.0, 1.25)
	FxLight.flash(Vector2(who.global_position.x, who.global_position.y - 150.0), BURST, 5.0, 320.0, 0.34, 110.0, 8.0)

# 시설이 불을 켜려고 했지만 케이블은 VEIL 의 것이다. 하늘빛이 한 번 몰려 등 밑에서 번쩍이고 만다. 배전함이 부서진 방에서는 아무 일도 없다.
func spurn() -> void:
	if not ours:
		return
	hum = 1.0
	FxLight.flash(global_position, CutCable.CYAN, 1.8, 220.0, 0.5, 60.0, 5.0)

# ─── 끊고 잇기 ───

func _on_cut() -> void:
	if await stage.refill(box, cable):
		wake()
		stage.on_taken(self)

# 배전함이 부서졌다. 방의 불이 나간다. 환한 데서 달려오던 경비는 갑자기 어두워져서 잠깐 앞을 못 본다.
# 매달린 등을 하나하나 번쩍이게 하고 덤비는 경비의 눈을 계속 가려 주는 일은 VEIL 이 들어왔을 때에만 한다.
func _on_broken() -> void:
	stage.on_cut(box, cable)
	var blaze: bool = night.alarm.on
	night.take_lights()
	SfxPlayer.play_at("light_clunk", global_position)
	if blaze:
		_burst()
	stage.on_broken(self)

func wake() -> void:
	ours = true
	hum = 1.0
	var blaze: bool = night.alarm.on
	var lit: Array = night.lamps.filter(func(l: NightLamp) -> bool: return l.lit)
	_seen = night.take_lights()
	SfxPlayer.play_at("light_clunk", global_position)
	FxLight.flash(global_position, CutCable.CYAN, 2.2, 260.0, 0.4, 60.0, 5.0)
	if blaze:
		_burst()
	elif _glares:
		for l: NightLamp in lit:
			_glare(l)

# 매달린 등 하나가 번쩍이고 꺼진다. 그 밑의 경비는 눈을 가리고 서고, 방패병은 방패를 내린다. 이제 그 등은 요원을 드러내지 않는다.
func _glare(l: NightLamp) -> void:
	if not stage.host.subtitles._in_view(l.global_position):
		return
	FxLight.flash(l.global_position, BURST, 6.0, 420.0, 0.5, 130.0, 7.0)
	for e in night.living():
		if e.behavior.flies or absf(e.global_position.x - l.global_position.x) > l.reach + GLARE_SIDE or absf(e.global_position.y - l.foot) > 40.0:
			continue
		if e.behavior is ShieldBehavior:
			(e.behavior as ShieldBehavior).lower(BLIND)
		else:
			e.dazzle(BLIND, e.global_position.x + float(e.dir))

# 켜져 있던 등이 한꺼번에 번쩍이고 꺼진다. 어둠에 눈이 익은 요원과 달리, 밝은 데서 달려오던 경비는 아무것도 보지 못한다.
func _burst() -> void:
	for i: int in [-1, 0, 1]:
		FxLight.flash(Vector2(Depth.eye(self).x + APART * float(i), global_position.y + 90.0), BURST, 7.0, 700.0, 0.5, 150.0, 7.0)
	for e in night.living():
		if e.on_screen(-40.0):
			e.dazzle(BLIND, e.global_position.x + float(e.dir))      # 보던 쪽을 그대로 보고 눈을 가린다
