class_name NightAlarm
extends RefCounted

# 들켰을 때의 차례(docs/design/dark_trial.md). 들키면 끝나는 것이 아니라 게임의 빠르기가 바뀐다.
#
#   요원을 알아챈 경비는 먼저 무전을 친다. 그동안은 쏘지 않으므로, 끝나기 전에 쓰러뜨리면 아무 일도 생기지 않는다.
#   무전이 끝나면 방에 불이 들어오고 증원이 달려온다. 밝은 곳에서는 VEIL 이 방탄조끼의 틈을 보므로 앞에서 쏘아도 한 발이다.
#   VEIL 이 불을 다시 끄는 데 NightRules.ALARM 초가 걸린다. 몰려온 경비를 모두 쓰러뜨리면 곧바로 꺼진다.
#   경보는 방의 조명 케이블을 타고 간다. VEIL 이 그 케이블을 쥐고 있으면(CutLamps, StageNight.unlit) 무전을 끝까지 쳐도 불은 켜지지 않고 증원도 오지 않는다.

const BREATH: float = 1.7            # 무전을 치던 경비가 쓰러지면, 남은 경비는 이만큼은 무전기 대신 총을 든다. 차례로 서서 맞아 주지 않는다
const DONE: float = 0.9              # 모두 쓰러뜨린 뒤 불이 꺼지기까지
const FIRST: float = 0.9             # 불이 켜지고 첫 증원이 나타나기까지
const EVERY: float = 2.4             # 그 뒤로 이만큼마다 한 무리씩
const WAVE: Array[int] = [1, 1, -1]  # 한 무리. 요원이 보는 쪽에서 둘, 등 뒤에서 하나가 온다. 둘째를 쏘는 사이에 셋째가 겨눈다
const STEP: float = 0.3              # 같은 무리의 앞사람과 벌어지는 시간
const APART: float = 380.0           # 증원은 요원에게서 이만큼 떨어진 화면 밖에서 온다
const CROWD: int = 5                 # 한꺼번에 이만큼까지만 와 있다. 나머지는 자리가 나면 온다
const SPURNED: float = 10.0          # VEIL 이 조명을 쥔 방에서 무전이 헛일로 끝난 뒤, 다시 무전을 칠 때까지

var night: StageNight = null
var caller: Enemy = null             # 무전을 치는 경비
var calling: bool = false            # 무전이 이어지고 있는가. 경비가 쓰러져 사라지면 caller 는 빈 것과 구별되지 않는다
var call_t: float = 0.0
var busy: float = 0.0                # 아무도 무전을 치지 못하는 남은 시간(BREATH)
var on: bool = false                 # 불이 들어와 있는가
var left: float = 0.0                # 불이 꺼질 때까지 남은 시간
var glow: float = 0.0                # 방이 밝은 정도(0~1)
var crew: Array = []                 # 달려온 증원
var times: int = 0                   # 이 방에서 경보가 울린 횟수
var _due: Array = []                 # [남은 시간, 오는 쪽]
var _shown: float = -1.0

func _init(owner: StageNight) -> void:
	night = owner

# 이 경비가 지금 무전을 치는가. 치는 사람이 없으면 이 경비가 맡는다. 요원을 알아챈 경비가 움직이기 전에 묻는다(PatrolBehavior).
# 화면 밖의 경비는 맡지 않고 걸어 들어온다. 다른 공격도 화면 밖에서는 시작하지 않는다. 누가 치는지 보여야 끊을 수 있다. 시험판은 처음 지은 그대로 둔다.
func calls(e: Enemy) -> bool:
	if calling and not _calling():
		_cut_short()
	if on or e.harmless or busy > 0.0:
		return false
	if not calling:
		if not NightRules.trial and not e.on_screen():
			return false
		calling = true
		caller = e
		call_t = 0.0
		e.calling = true
		SfxPlayer.play_at("torch_click", e.global_position, -1.0, 1.32)
		if not night.unlit and (night.blasts == null or not night.blasts.doomed(e)):
			night._say("call", "저 경비가 무전을 쳐요. 끝나기 전에 쏘세요. 안 그러면 더 와요.", 3.4, true, e)
	return e == caller

# 들켜서 쫓기는 동안인가. 음악이 이것을 듣는다(NightSound).
func loud() -> bool:
	return on

func _calling() -> bool:
	return is_instance_valid(caller) and not caller.dead and caller.senses.engaged()

func tick(delta: float, p: Player) -> void:
	busy = maxf(0.0, busy - delta)
	if on:
		_hold(delta, p)
	elif _calling():
		call_t += delta
		if call_t >= NightRules.CALL:
			_raise(p)
	elif calling:
		_cut_short()
	glow = move_toward(glow, 1.0 if on else 0.0, delta * (3.4 if on else 2.2))
	if not is_equal_approx(glow, _shown):
		_shown = glow
		LightsOut.show(1.0 - glow)
	for n in crew:
		# 살피기를 마치고 돌아가는 증원은 화면 밖으로 나가면 사라진다.
		var e := n as Enemy if is_instance_valid(n) else null
		if on or e == null or e.dead or e.on_screen(-60.0):
			continue
		if e.senses.mood == EnemySenses.Mood.UNAWARE or e.senses.mood == EnemySenses.Mood.LOST:
			night._forget(e)
			e.queue_free()
	crew = crew.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not (e as Enemy).is_queued_for_deletion())

# 무전이 끝나기 전에 끊겼다. 경비가 쓰러졌거나 요원을 놓쳤다.
func _cut_short() -> void:
	busy = BREATH
	_hang_up()

func _hang_up() -> void:
	if is_instance_valid(caller):
		caller.calling = false
	calling = false
	caller = null
	call_t = 0.0
	night.drop("call")

func _raise(p: Player) -> void:
	_hang_up()
	if night.unlit:
		busy = SPURNED
		SfxPlayer.play("light_clunk", -2.0)      # 스위치를 올렸지만 불은 켜지지 않는다
		VeilFace.feel("glad", 1.6)
		night.cord.call("spurn")
		return
	on = true
	times += 1
	left = NightSkills.alarm_secs()
	_due = []
	for i in night.crew_size():
		var seat: int = i % WAVE.size()
		_due.append([FIRST + EVERY * float(i / WAVE.size()) + STEP * float(seat), WAVE[seat]])
	for e in night.living():
		if not e.senses.engaged() and absf(e.global_position.x - p.global_position.x) < NightRules.HEAR_SHOT:
			e.senses.seek(p.global_position)
	SfxPlayer.play("light_clunk")
	SfxPlayer.play("siren_flash", -4.0)
	VeilFace.feel("worry", 2.4)
	if night.cord != null and night.cord.call("speaks"):
		return                       # 눈앞의 배전함에 손을 대 달라는 말을 대신 한다(CutLamps). 둘을 이어서 하면 뒤의 말이 싸움이 끝날 때쯤 나온다
	night._say("alarm", "들켰어요! 5초만 버티세요. 불 끕니다!" if NightSkills.has("dark")
		else "들켰어요! 10초만 버티세요. 불 끕니다!", 3.4, true)

# 불이 켜져 있는 동안. 증원을 들여보내고, VEIL 이 불을 끌 때까지 센다.
func _hold(delta: float, p: Player) -> void:
	left = maxf(0.0, left - delta)
	for d in _due:
		d[0] -= delta
	while not _due.is_empty() and float(_due[0][0]) <= 0.0 and crew.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not (e as Enemy).dead).size() < CROWD:
		_send(int(_due.pop_front()[1]) * p.facing, p)
	if _due.is_empty() and not night.living().any(func(e: Enemy) -> bool: return crew.has(e) or e.senses.engaged() or e.senses.noticing()):
		left = minf(left, DONE)
	if left <= 0.0:
		_cut()

# 증원 하나를 화면 밖에 세운다. hunt 면 요원을 놓치지 않는다.
func _bring(way: int, p: Player, hunt: bool) -> Enemy:
	var at := Vector2(_way_in(way, p), night.host.GROUND_Y)
	var e := night.host.waves._spawn_enemy(0, at, -1, -1, false, true, {"face": 1 if p.global_position.x > at.x else -1, "hunt": hunt}) as Enemy
	e.hp = NightRules.tough
	e.reset_physics_interpolation()
	night.enlist(e)
	return e

func _send(way: int, p: Player) -> void:
	var e: Enemy = _bring(way, p, true)
	e.senses.last_at = p.global_position
	e.senses.rouse()
	crew.append(e)
	if crew.size() == 2:
		# 불이 켜졌는데도 조준이 이어지는 것이 맞느냐는 질문을 받았다(2026-12-31). 조준은 VEIL 과 끊겼을 때만 사라진다. 가장 바쁜 순간에 조작이 바뀌면 안 된다.
		night._say("gap", "밝아도 조준은 제가 할게요. 방탄조끼 틈이 보여서 앞에서 쏴도 한 발이면 됩니다.", 3.8)

# 증원이 들어오는 자리. 화면 밖이고 요원에게서 떨어진 쪽이다.
func _way_in(way: int, p: Player) -> float:
	var cam: Camera2D = night.host.camera
	var half: float = night.host.get_viewport().get_visible_rect().size.x * 0.5 / cam.zoom.x + 60.0
	var mid: float = cam.get_screen_center_position().x
	var last: float = night.host._world_size.x - 50.0
	var gate: StageMidGate = night.host.mid_gate
	if gate._mid_gate_mode != "" and not gate._mid_gate_opened:
		last = gate._mid_gate_x - 60.0
	var at: float = clampf(mid + float(way) * half, 50.0, last)
	if absf(at - p.global_position.x) < APART:
		at = clampf(mid - float(way) * half, 50.0, last)
	return at

func _cut() -> void:
	douse()
	night._say("cut", "불 껐습니다. 지금 자리를 옮기세요.", 3.0, true)

# VEIL 이 불을 껐다. 오던 증원은 더 오지 않고, 싸우던 경비는 요원을 놓치고 마지막으로 본 자리부터 뒤진다.
func douse() -> void:
	on = false
	_due = []
	night.drop("gap")                 # 밝을 때에만 맞는 말이다
	SfxPlayer.play("power_cut")
	VeilFace.feel("calm", 1.2)
	var me: float = night.host.player.global_position.x
	var late: float = NightRules.DAZED
	for e in night.living():
		if crew.has(e):
			e.hunt = false
			e.home.x += 1500.0 * signf(e.home.x - me)      # 못 찾으면 왔던 쪽으로 돌아간다. 화면 밖으로 나가면 사라진다(tick)
		e.senses.lose(late)
		late += 0.13                  # 손전등은 한꺼번에가 아니라 하나씩 켜진다

# 만남을 처음부터 다시 한다. 방은 어둡고 증원은 없다.
func reset() -> void:
	_hang_up()
	busy = 0.0
	on = false
	left = 0.0
	glow = 0.0
	_due = []
	for e in crew:
		if is_instance_valid(e):
			night._forget(e)
			(e as Enemy).queue_free()
	crew = []

# ─── 화면 위의 시계 ───

# VEIL 이 불을 끌 때까지 얼마나 남았는지. 불이 켜져 있는 동안만 보인다.
class Clock:
	extends PanelContainer

	const WIDE: float = 260.0

	var alarm: NightAlarm = null
	var _bar: ColorRect = null
	var _a: float = 0.0

	func _init(of: NightAlarm) -> void:
		alarm = of
		name = "NightClock"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_stylebox_override("panel", UiKit.shade(UiKit.S4, UiKit.S2, 0.78))
		set_anchors_preset(Control.PRESET_CENTER_TOP)
		grow_horizontal = Control.GROW_DIRECTION_BOTH
		position.y = 22.0
		modulate.a = 0.0
		var col: VBoxContainer = UiKit.column(UiKit.S1)
		var l: Label = UiKit.label("VEIL이 불을 끄는 중", UiKit.BODY)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
		var rail := ColorRect.new()
		rail.color = Color(1.0, 1.0, 1.0, 0.16)
		rail.custom_minimum_size = Vector2(WIDE, 6.0)
		rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bar = ColorRect.new()
		_bar.color = VeilAim.TINT
		_bar.size = Vector2(0.0, 6.0)
		_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rail.add_child(_bar)
		col.add_child(rail)
		add_child(col)

	func _process(delta: float) -> void:
		_a = move_toward(_a, 1.0 if alarm.on else 0.0, delta * 6.0) if alarm.on or alarm.glow > 0.0 else 0.0
		modulate.a = _a
		if alarm.on:
			_bar.size.x = WIDE * (1.0 - clampf(alarm.left / NightSkills.alarm_secs(), 0.0, 1.0))
