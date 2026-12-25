class_name NightJam
extends RefCounted

# 방해 장치가 여럿인 어두운 방(통신 중계소의 둘째 칸, docs/design/dark_rooms.md).
# 장치 가까이에서 VEIL 이 끊기고 부수면 돌아오는 일은 장치가 하나인 시험판과 같고, StageNight 와 VeilSight 가 맡는다.
# 자료의 "jammer" 가 배열이면 이 파일이 나서서 셋을 더한다. 하나만 적은 방(시험판)에서는 아무 일도 하지 않는다.
#
#   "jammer": [{"act": 만남, "pos": 자리, "reach": VEIL 이 끊기기 시작하는 거리}, ...]
#
#   가장 가까운 장치     StageNight 의 _jammer 를 그때그때 바꿔 준다. 하나일 때의 코드가 그대로 돈다
#   장치가 가리는 경비   살아 있는 장치의 둘레에 선 경비는 요원이 밖에 있어도 VEIL 이 그리지도 겨누지도 못한다. 몸도 어둠에 묻혀, 바로 앞에 가거나 손전등을 비춰야 보인다
#   끊기는 순간         VEIL 이 하던 말도 끊긴다. 장치를 알리는 말만 읽을 수 있게 남긴다
#   돌아오는 순간       장치가 터지며 둘레의 경비는 잠깐 아무것도 못 보고 손전등도 꺼진다. 싸우던 경비는 요원을 놓친다(방의 불이 꺼질 때와 같다)
#                       붙어서 조용히 부쉈으면, 다음 한 발은 VEIL 이 드러난 경비를 셋까지 한꺼번에 겨눈다. 쓰지 않고 다음 장치에 들어서면 사라진다
#   상자 뒤에 숨는 동안   들켜서 달려온 증원은 상자 너머를 쏘지 못한다. 그대로 두면 10초를 거저 버티므로, 하나가 반대쪽에서 더 온다

const NEAR: float = 90.0             # 이만큼 다가가면 장치가 가린 경비의 몸이 그대로 보인다
const FAR: float = 190.0             # 이보다 멀면 안 보인다. 경비가 어둠 속의 요원을 보는 거리와 같다
const OWN_LIGHT: float = 0.5           # 손전등을 켠 경비가 제 빛에 드러나는 정도
const HIDING: float = 2.2            # 들킨 요원이 이만큼 아무에게도 보이지 않으면 하나가 반대쪽에서 온다
const TOO_LATE: float = 3.0          # 불이 꺼지기까지 이보다 적게 남았으면 보내지 않는다

var night: StageNight = null
var boxes: Array = []                # 장치(Enemy). 자료의 순서대로다
var _broken: Array[bool] = []
var _cut: bool = false               # VEIL 이 끊겨 있다
var _unseen: float = 0.0             # 불이 켜진 방에서 아무도 요원을 보지 못한 시간
var _sent: int = 0                   # 반대쪽에서 올 하나를 이미 보낸 경보(NightAlarm.times). 경보마다 한 번만 보낸다

func _init(owner: StageNight) -> void:
	night = owner

# 장치들을 놓는다. 다시 시작하면 지금 만남부터 뒤의 것을 새로 세우고, 앞에서 부순 것은 부서진 채로 둔다. 자료가 배열이 아니면 거짓을 준다.
func plant() -> bool:
	if not night._plan.get("jammer") is Array:
		return false
	var all: Array = night._plan["jammer"]
	boxes.resize(all.size())
	_broken.resize(all.size())
	for i in all.size():
		var d: Dictionary = all[i]
		if _broken[i] and int(d.get("act", 0)) < night.now:
			continue
		if is_instance_valid(boxes[i]):
			(boxes[i] as Node).queue_free()
		var e: Enemy = night._stand(5, "jammer%d" % i, d["pos"], false)
		e.set_meta("jam_reach", float(d.get("reach", NightRules.JAM)))
		e.killed.connect(_smashed.bind(e, i))
		boxes[i] = e
		_broken[i] = false
	return true

func standing(i: int) -> bool:
	return i < boxes.size() and is_instance_valid(boxes[i]) and not (boxes[i] as Enemy).dead and not (boxes[i] as Enemy).is_queued_for_deletion()

# 요원에게 가장 가까운 장치를 골라 두고, 장치와 경비가 어둠 속에서 보이는 정도를 맞춘다.
func tick(p: Player) -> void:
	if boxes.is_empty():
		return
	var off: bool = NightRules.cut_off()
	if off:
		night.skills.armed = false
		if not _cut and not night._saying.is_empty() and not str(night._saying[0]) in ["jam", "blind"]:
			night._take_back()
	_cut = off
	_flank(p)
	var near: float = INF
	for i in boxes.size():
		if not standing(i):
			continue
		var e := boxes[i] as Enemy
		var far: float = e.global_position.distance_to(p.global_position)
		if far < near:
			near = far
			night._jammer = e
			if i > 0 and far > e.jam_radius() and far < e.jam_radius() + 130.0 and not GameState.veilsight_recon_active:
				night._say("blind", "저 장치 둘레의 경비는 저도 못 봅니다. 장치를 부수면 보입니다.", 3.0)
		_shade(e, "night_lit", maxf(maxf(StageNight.DARK_GUARD, night.alarm.glow), night.lit_at(e.global_position + Vector2(0.0, -22.0))))
	for e in night.living():
		if hides(e):
			e.set_meta("jam_hid", true)
		elif e.has_meta("jam_hid") and LightsOut.drawn(e.global_position):
			e.remove_meta("jam_hid")         # VEIL 이 다시 훑고 지나갔다
		_shade(e, "fade", _shown(e, p) if e.has_meta("jam_hid") else 1.0)

# 장치를 가리는 상자는 총알도 막는다. 증원은 요원을 놓치지 않는 대신 상자 너머에 서서 나오기를 기다리므로, 숨은 쪽으로 하나를 더 보낸다.
func _flank(p: Player) -> void:
	var a: NightAlarm = night.alarm
	var here: Array[Enemy] = night.living()
	var came: Array = here.filter(func(e: Enemy) -> bool: return a.crew.has(e))
	if not a.on or night._falling or a.left <= TOO_LATE or _sent == a.times or came.is_empty() \
			or here.any(func(e: Enemy) -> bool: return e.senses.engaged() and e.senses.sees):
		_unseen = 0.0
		return
	_unseen += night.host.get_physics_process_delta_time()
	if _unseen >= HIDING:
		_sent = a.times
		a._send(1 if (came[0] as Enemy).global_position.x < p.global_position.x else -1, p)
		((a.crew.back() as Enemy).behavior as PatrolBehavior).gap_slot = 0       # 화면은 요원의 앞쪽을 더 보여 준다. 가까이 와야 화면에 들어와 쏠 수 있다

# 장치를 알리는 말을 끊기기 얼마 전에 하는가. 하던 말을 읽을 새가 있었고 장치가 화면에 들어와 있으면 곧바로 한다.
# 장치가 하나인 방에서는 예전 그대로 110px 앞에서 한다.
func ahead() -> float:
	if boxes.is_empty() or not night._read():
		return 110.0
	var at: Vector2 = night._jammer.get_global_transform_with_canvas().origin
	return INF if at.x > 30.0 and at.x < night.host.get_viewport_rect().size.x - 30.0 else 110.0

func _shade(e: Enemy, key: String, value: float) -> void:
	var rig := e.visual as ActorRig
	if rig != null and rig.mat != null:
		rig.mat.set_shader_parameter(key, value)

# 장치가 가린 경비의 몸이 보이는 정도(0~1). 가까이 가거나, 빛이 닿거나, 방에 불이 켜지면 보인다.
# 손전등을 켠 경비는 제 빛에 손과 가슴이 어렴풋이 드러난다. 이것이 없으면 빛줄기만 허공에서 시작해 고장처럼 보인다.
func _shown(e: Enemy, p: Player) -> float:
	var close: float = 1.0 - smoothstep(NEAR, FAR, e.global_position.distance_to(p.global_position))
	var own: NightTorch = night._torches.get(e)
	var hand: float = OWN_LIGHT * own.glow if own != null and is_instance_valid(own) else 0.0
	return maxf(maxf(maxf(close, hand), night.alarm.glow), night.lit_at(e.global_position + Vector2(0.0, -28.0), e))

# 이 경비가 살아 있는 장치의 둘레에 있어 VEIL 이 못 보는가. 미리 정찰해 둔 요원에게는 보인다(VeilSight 와 같다).
func hides(e: Enemy) -> bool:
	if boxes.is_empty() or GameState.veilsight_recon_active:
		return false
	for i in boxes.size():
		if standing(i) and (boxes[i] as Enemy).global_position.distance_to(e.global_position) <= (boxes[i] as Enemy).jam_radius():
			return true
	return false

# 장치가 부서졌다. 처음으로 조용히 부쉈을 때는 "이제 보입니다" 대신 지금 쏘면 무슨 일이 일어나는지를 말한다.
func _smashed(at: Vector2, e: Enemy, i: int) -> void:
	_broken[i] = true
	Fx.death_burst(night.host, at, false, false)
	for g in night.living():
		if g.global_position.distance_to(at) <= e.jam_radius():
			g.senses.lose(NightRules.DAZED)
	for told: String in ["jam", "blind"]:      # 장치를 부수라는 말은 이제 지나간 일이다
		night.drop(told)
	var quiet: bool = e.has_meta("hushed")
	if quiet:
		night._learn("back")
	night._back()
	if quiet:
		night.skills.armed = true
		night._say("volley", "다시 연결됐습니다. 지금 쏘면 경비를 셋까지 한꺼번에 맞힙니다.", 3.0, true)
