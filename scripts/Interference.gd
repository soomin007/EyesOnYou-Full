class_name Interference
extends Node

# 통신 중계소 시그니처 · 전파 간섭 펄스(무해) · 주기적으로 VEIL 마커·위협 콜이 흐려진다.
# 재머(국소·상시·파괴 가능)의 시간판: 전역이지만 지나간다. 시각은 VeilSight 마커 알파에만
# 작용(광과민: 점멸 없음, 0.6s 램프로 흐려졌다 돌아온다). 정찰 보상(recon)은 관통(VeilSight).
# 사용: MapData "interference" = {"period": 평시 s, "blur": 간섭 유지 s, "lever_stops": bool}.
# lever_stops는 StageMidGate._open_mid_gate가 읽어 halt()를 부른다(송신 차단기 서사).
#
# 까닭이 방에 보인다. 신호가 나가기 LEAD 초 전부터 안테나의 등이 밝아지고(구운 그림의 켜고 끄는 등, BakedRoom.bulbs), 나가는 동안
# 옅은 물결이 안테나에서 퍼진다(Waves). 차단기를 내리면 물결이 그치고 등이 식듯이 꺼진다.

const RAMP: float = 0.6
const LEAD: float = 1.0            # 안테나의 등이 신호보다 먼저 밝아지기 시작하는 시간
const COOL: float = 4.5            # 차단기를 내린 뒤 등이 꺼지는 빠르기

var period: float = 10.0
var blur: float = 2.4
var sight: Node = null      # VeilSight · Stage가 주입
var _t: float = 0.0
var _halted: bool = false
var _pulsing: bool = false  # 펄스 시작 블립 1회용
var _lamp: float = -1.0     # 방에 마지막으로 일러 준 안테나 등의 밝기
var _waves: Waves = null

func setup(cfg: Dictionary, sight_ref: Node) -> void:
	period = maxf(float(cfg.get("period", 10.0)), 3.0)
	blur = maxf(float(cfg.get("blur", 2.4)), 0.8)
	sight = sight_ref
	add_to_group("interference")
	_t = period * 0.55   # 첫 펄스를 이르게 · 방에 들어와서 곧 규칙을 배운다
	if BakedRoom.live != null and not (BakedRoom.live.antennas()[0] as Array).is_empty():
		_waves = Waves.new()
		_waves.from = BakedRoom.live.antennas()[0]
		_waves.hides = BakedRoom.live.antennas()[1]
		add_child(_waves)

# 레버(송신 차단기)로 간섭 종료 · 이후 이 방에서 다시 오지 않는다.
func halt() -> void:
	_halted = true
	_apply(0.0)

func halted() -> bool:
	return _halted

func _physics_process(delta: float) -> void:
	if _halted or sight == null or not is_instance_valid(sight):
		_show(false, maxf(_lamp, 0.0) * exp(-COOL * delta) if _lamp > 0.004 else 0.0, delta)
		return
	_t += delta
	var cycle: float = period + RAMP + blur + RAMP
	var ph: float = fmod(_t, cycle)
	var k: float = 0.0
	if ph <= period:
		_pulsing = false
	else:
		var u: float = ph - period
		if not _pulsing:
			_pulsing = true
			SfxPlayer.play("veil_subtitle_in", -14.0)   # 펄스 시작 저음 블립(예고)
		if u < RAMP:
			k = u / RAMP
		elif u < RAMP + blur:
			k = 1.0
		else:
			k = 1.0 - (u - RAMP - blur) / RAMP
	_apply(clampf(k, 0.0, 1.0))
	var warm: float = maxf(clampf(k, 0.0, 1.0), 0.45 * smoothstep(period - LEAD, period, ph)) if ph <= period + RAMP else clampf(k, 0.0, 1.0)
	_show(ph > period and ph < period + RAMP + blur, lerpf(BakedRoom.live.bulb_rest(), 1.0, warm) if BakedRoom.live != null else 0.0, delta)

func _apply(v: float) -> void:
	if sight != null and is_instance_valid(sight):
		sight.set("interference", v)

# 방에 보이는 것. sending 은 물결을 내보내는 중인가, lamp 는 안테나의 등이 켜진 정도(0~1)다.
func _show(sending: bool, lamp: float, delta: float) -> void:
	if BakedRoom.live != null and absf(lamp - _lamp) > 0.002:
		_lamp = lamp
		BakedRoom.live.bulbs(PackedFloat32Array([lamp]))
	if _waves != null:
		_waves.step(sending, delta)

# 안테나에서 퍼져 나가는 옅은 물결. 해롭지 않으므로 색을 두지 않고, 방과 같은 눈으로 보아(Depth) 접시의 테에서 떨어져 나온 고리로 보이게 한다.
#   접시는 [가운데 x, y, z, 반지름, 겨누는 쪽 x, y, z]. 고리가 겨누는 쪽으로 날아가며 넓어진다
#   탑은 [꼭대기 x, y, z, 처음 반지름, 끝 반지름]. 꼭대기를 가운데로 둥글게 퍼진다
class Waves extends Node2D:
	const GAP: float = 0.52            # 물결과 물결의 간격(초)
	const FLY: float = 1.55            # 접시의 고리 하나가 사라질 때까지
	const SPREAD: float = 2.6          # 탑의 물결 하나가 사라질 때까지
	const HUE: Color = Color(0.93, 0.91, 0.86)
	const RIM: int = 56

	var from: Array = []
	var hides: Array = []              # 물결의 앞을 막는 건물들 [왼쪽, 위, 뒤, 오른쪽, 아래, 앞]
	var _ages: PackedFloat32Array = PackedFloat32Array()
	var _next: float = 0.0

	func _init() -> void:
		name = "Waves"
		z_index = -9                   # 방의 그림보다 앞이고 장치와 사람보다 뒤다
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	func step(sending: bool, delta: float) -> void:
		if not sending and _ages.is_empty():
			return
		for i in _ages.size():
			_ages[i] += delta
		while not _ages.is_empty() and _ages[0] > SPREAD:
			_ages.remove_at(0)
		_next = _next - delta if sending else 0.0
		if sending and _next <= 0.0:
			_ages.append(0.0)
			_next += GAP
		queue_redraw()

	func _draw() -> void:
		var eye: Vector2 = Depth.eye(self)
		for v in from:
			var e: Array = v
			for age in _ages:
				if e.size() > 5:
					_ring(e, age / FLY, eye)
				else:
					_ripple(e, age / SPREAD, eye)

	func _ring(e: Array, u: float, eye: Vector2) -> void:
		if u >= 1.0:
			return
		var r: float = float(e[3])
		var n := Vector3(float(e[4]), float(e[5]), float(e[6]))
		var at: Vector3 = Vector3(float(e[0]), float(e[1]), float(e[2])) + n * r * 1.5 * u
		if absf(Depth.seen(Vector2(at.x, at.y), -at.z, eye).x - eye.x) > 700.0 + r:
			return
		var a: Vector3 = (Vector3.RIGHT - n * n.x).normalized()
		var b: Vector3 = n.cross(a)
		r *= 1.0 + 0.30 * u
		var pts := PackedVector3Array()
		for i in RIM + 1:
			var t: float = TAU * float(i) / float(RIM)
			pts.append(at + (a * cos(t) + b * sin(t)) * r)
		_line(pts, 0.42 * smoothstep(0.0, 0.10, u) * pow(1.0 - u, 1.5), clampf(r / 150.0, 0.8, 2.0), eye)

	func _ripple(e: Array, u: float, eye: Vector2) -> void:
		if u >= 1.0:
			return
		var r: float = lerpf(float(e[3]), float(e[4]), u)
		var pts := PackedVector3Array()
		for i in 73:
			var t: float = lerpf(-0.12, PI + 0.12, float(i) / 72.0)
			pts.append(Vector3(float(e[0]) + cos(t) * r, float(e[1]) + sin(t) * r, float(e[2])))
		_line(pts, 0.38 * smoothstep(0.0, 0.10, u) * pow(1.0 - u, 1.2), 1.7, eye)

	# 가는 줄 하나와 그 둘레의 번진 빛. 건물에 가린 자리는 긋지 않는다
	func _line(pts: PackedVector3Array, power: float, wide: float, eye: Vector2) -> void:
		var out := PackedVector2Array()
		var core := PackedColorArray()
		var haze := PackedColorArray()
		for p in pts:
			out.append(Depth.seen(Vector2(p.x, p.y), -p.z, eye))
			var a: float = 0.0 if _hidden(p, eye) else power
			core.append(Color(HUE, a))
			haze.append(Color(HUE, a * 0.24))
		draw_polyline_colors(out, haze, wide * 5.0, true)
		draw_polyline_colors(out, core, wide, true)

	# 눈에서 그 자리까지의 눈길이 건물을 지나는가
	func _hidden(p: Vector3, eye: Vector2) -> bool:
		var o := Vector3(eye.x, eye.y, Depth.EYE_D)
		for v in hides:
			var h: Array = v
			if AABB(Vector3(float(h[0]), float(h[1]), float(h[2])), Vector3(float(h[3]) - float(h[0]), float(h[4]) - float(h[1]), float(h[5]) - float(h[2]))).intersects_segment(o, p) != null:
				return true
		return false
