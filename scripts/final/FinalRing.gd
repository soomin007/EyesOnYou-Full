class_name FinalRing
extends Node2D

# 머리 뒤에 걸린 배선 고리. 시설의 케이블이 여기서 한데 묶였다가 장치로 갈라진다. 소켓은 한쪽에 다섯, 모두 열이고 소켓마다 등이 하나씩 있다.
# 흐린 보랏빛은 다음 차례라는 뜻이고, 밝은 보랏빛은 지금 부린다는 뜻이고, 하늘빛은 VEIL 이 그 장치를 이어받았다는 뜻이다.
# 둘째 장의 끝에 떨어져 가운데 발판을 부순다.

signal struck                            # 가운데 발판에 부딪혔다

const SEAT: Vector2 = Vector2(640.0, 188.0)
const EYE: Vector2 = Vector2(640.0, 170.0)      # 이 방을 보는 눈
const DEEP: float = 200.0
const R: float = 150.0                   # 케이블이 꽂히는 둘레
const THICK: float = 42.0
const TURN: Array[float] = [205.0, 187.0, 169.0, 151.0, 131.0]      # 왼쪽 소켓의 각(도). 오른쪽은 좌우로 뒤집는다
const ORDER: Array[String] = ["gun", "spark", "train", "steam", "weight"]
const SNAP_T: float = 0.32               # 한쪽 쇠줄이 끊겨 기우뚱하는 시간
const G: float = 1500.0

var stage: FinalStage = null
var back: float = DEEP
var _violet: Array[float] = []           # 소켓마다 켜진 정도. 앞의 다섯이 왼쪽이다
var _cyan: Array[float] = []
var _t: float = -1.0                     # 떨어지기 시작한 뒤로 흐른 시간
var _hit: bool = false
var _art: RingArt = null                 # 구운 그림. 없으면 _draw 가 단순한 고리를 그린다

func _ready() -> void:
	z_index = -24
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	position = SEAT
	for i in 10:
		_violet.append(0.0)
		_cyan.append(0.0)
	if RingArt.able():
		_art = RingArt.of(self)
		add_child(_art)

# 소켓의 등 하나가 켜진 정도. x 는 보랏빛이고 y 는 하늘빛이다. 앞의 다섯이 왼쪽이다
func lit(i: int) -> Vector2:
	return Vector2(_violet[i], _cyan[i])

# 소켓의 자리. 깊이를 따지지 않은 값이고, 화면에 보이는 자리는 socket 이 준다.
func _hole(i: int, side: int) -> Vector2:
	var a: float = deg_to_rad(TURN[i])
	return Vector2(cos(a) * R * (1.0 if side < 0 else -1.0), sin(a) * R).rotated(rotation)

func socket(i: int, side: int) -> Vector2:
	return Depth.seen(position + _hole(i, side), back, EYE)

func falling() -> bool:
	return _t >= 0.0

func drop() -> void:
	_t = 0.0
	SfxPlayer.play("ring_snap")              # 한쪽이 끊기고 0.32초(SNAP_T) 뒤에 남은 쪽이 끊기는 것까지 이 소리에 들어 있다

func _physics_process(delta: float) -> void:
	for i in ORDER.size():
		var w: FinalWork = stage.work_of(ORDER[i])
		for n in 2:
			var here: bool = w != null and w.side == (-1 if n == 0 else 1)
			var on: float = 0.0
			var ours: float = 0.0
			if w != null and here and w.st in [FinalWork.S.TAKEN, FinalWork.S.STRIKE]:
				ours = 1.0
			elif w != null and here and w.st != FinalWork.S.REST:
				on = 1.0
			elif not stage.scene and ORDER[i] in stage.boss.next():
				on = 0.32
			var k: int = i + n * 5
			_violet[k] = move_toward(_violet[k], on, delta * 5.0)
			_cyan[k] = move_toward(_cyan[k], ours, delta * 5.0)
	if _t < 0.0:
		return
	_t += delta
	rotation = 0.16 * sin(minf(_t / SNAP_T, 1.0) * PI * 0.5) + 0.5 * maxf(_t - SNAP_T, 0.0)
	var u: float = maxf(_t - SNAP_T, 0.0)
	back = DEEP * (1.0 - clampf(u / 0.34, 0.0, 1.0))
	position.y = SEAT.y + 10.0 * minf(_t / SNAP_T, 1.0) + 0.5 * G * u * u
	var low: float = position.y + (R + THICK * 0.5) * (1.0 - Depth.pull(back))
	if not _hit and low >= FinalDeck.AT.z:
		_hit = true
		struck.emit()
	if low >= FinalStage.FLOOR:
		_break()

func _break() -> void:
	var at := Vector2(position.x, FinalStage.FLOOR)
	for x: float in [-110.0, 0.0, 110.0]:
		Fx.shards(stage.host, at + Vector2(x, -30.0), Color(0.42, 0.46, 0.53), 1.7, 30.0)
	Fx.rubble(stage.host, at, 2.2)
	if _art != null:
		RingArt.shatter(stage.host, position, rotation, FinalStage.FLOOR)
	SfxPlayer.play("ring_land")
	stage.quake(16.0, 0.5)
	queue_free()

func _process(_delta: float) -> void:
	if _art == null:
		queue_redraw()

# ─── 그림 ───

func _draw() -> void:
	if _art != null:
		return
	var k: float = 1.0 - Depth.pull(back)
	draw_set_transform_matrix(get_transform().affine_inverse() * Transform2D(rotation, Vector2(k, k), 0.0, Depth.seen(position, back, EYE)))
	draw_arc(Vector2.ZERO, R, 0.0, TAU, 72, Color(0.12, 0.125, 0.145), THICK, true)
	draw_arc(Vector2.ZERO, R + THICK * 0.5 - 1.5, 0.0, TAU, 72, Color(0.34, 0.36, 0.41), 2.0, true)
	draw_arc(Vector2.ZERO, R - THICK * 0.5 + 1.5, 0.0, TAU, 72, Color(0.05, 0.05, 0.06), 3.0, true)
	for n in 2:
		for i in ORDER.size():
			var at: Vector2 = _hole(i, -1 if n == 0 else 1).rotated(-rotation)
			draw_circle(at, 11.0, Color(0.06, 0.062, 0.075))
			var lamp: Vector2 = at * (1.0 + 16.0 / R)
			var j: int = i + n * 5
			var col: Color = Color(0.10, 0.09, 0.13).lerp(FinalWork.VIOLET, _violet[j]).lerp(FinalWork.CYAN, _cyan[j])
			draw_circle(lamp, 4.5, col)
