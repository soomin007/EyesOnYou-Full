class_name FinalWeight
extends FinalWork

# 매단 디딤판 둘. 천장의 권양기에서 쇠줄로 내려온 쇳덩이 추라서, 요원은 평소에 그 위를 딛고 다닌다. 막 1 하역장에서 배운 것이다.
# 보스가 실을 당기면 추가 높이 들렸다가 바닥을 찍는다. 찍은 자리에서 충격이 바닥을 타고 양쪽으로 퍼지므로 뛰어넘는다.
# 매듭은 추 자신이다. 바닥에 내려와 있는 동안 바닥에서 곧장 쏘면 옆면에 맞는다.

const XS: Array[float] = [440.0, 840.0]
const BODY: Vector2 = Vector2(76.0, 52.0)
const HANG: float = FinalStage.STEP      # 평소의 윗면
const HIGH_AT: float = 250.0             # 들렸을 때의 윗면
const LOW_AT: float = FinalStage.FLOOR - 52.0
const LIFT: float = 0.5                  # 실이 당겨지고 추가 들리기 시작하기까지
const HOLD: float = 0.22
const FALL: float = 0.20
const STAY: float = 1.15
const WAVE: float = 560.0                # 바닥을 타고 퍼지는 충격의 빠르기
const WAVE_FAR: float = 400.0
const WAVE_TALL: float = 26.0

var tops: Array[float] = [HANG, HANG]
var gone: bool = false                   # 둘째 장의 끝에 줄이 끊겨 떨어졌다
var waves: Array[Vector3] = []           # 바닥의 충격. 자리, 방향, 남은 거리
var _blocks: Array[FinalKnot] = []
var _down: bool = false
var _own: int = -1                       # VEIL 이 셋째 장에서 떨어뜨리는 추
var _own_t: float = 0.0

func build() -> void:
	lead = 1.3
	span = HOLD + FALL + STAY
	tail = 0.9
	bite = 0.62
	after = 0.8
	for i in 2:
		var k := FinalKnot.of(BODY, true)
		k.position = Vector2(XS[i], HANG + BODY.y * 0.5)
		add_child(k)
		_blocks.append(k)

func _i() -> int:
	return 0 if side < 0 else 1

func knot_of(which: int) -> FinalKnot:
	return _blocks[0 if which < 0 else 1]

func on_pull() -> void:
	SfxPlayer.play_at("shutter", _blocks[_i()].position, -2.0, 1.2)

func warn(k: float, _delta: float) -> void:
	_raise(_i(), lerpf(HANG, HIGH_AT, smoothstep(0.0, 1.0, clampf((k * lead - LIFT) / (lead - LIFT), 0.0, 1.0))))

func go() -> void:
	_down = false

func act(_delta: float) -> void:
	if t < HOLD:
		return
	var u: float = clampf((t - HOLD) / FALL, 0.0, 1.0)
	_raise(_i(), lerpf(HIGH_AT, LOW_AT, u * u))
	if not _down:
		_crush(_i())
	if u >= 1.0 and not _down:
		_down = true
		_thud(_i(), true)

# 떨어지는 추에 깔렸다. 옆으로 밀려난다.
func _crush(i: int) -> void:
	var r := Rect2(XS[i] - BODY.x * 0.5, tops[i] + 10.0, BODY.x, BODY.y)
	if stage.frame().intersects(r) and stage.feet().y > tops[i] + 24.0:
		stage.strike(Vector2(360.0 * signf(stage.feet().x - XS[i] + 0.01), -180.0), 0.22, false)

func _thud(i: int, bad: bool) -> void:
	var at := Vector2(XS[i], FinalStage.FLOOR)
	SfxPlayer.play_at("bomb_explode", at, -4.0, 0.85, "boss_slam")
	Fx.shockwave(stage.host, at, 110.0, Color(1.0, 0.72, 0.45) if bad else CYAN)
	Fx.rubble(stage.host, at, 1.4)
	stage.quake(10.0, 0.35)
	if bad:
		waves.append(Vector3(at.x - BODY.x * 0.5, -1.0, WAVE_FAR))
		waves.append(Vector3(at.x + BODY.x * 0.5, 1.0, WAVE_FAR))

func halt() -> void:
	_down = true

# 쉬는 자리로 돌아간다. VEIL 이 쥔 동안에는 VEIL 이 정한 대로 움직인다.
func wane(delta: float) -> void:
	if st == S.STRIKE:
		var up: float = bite - 0.16
		if t < up:
			_raise(_i(), lerpf(tops[_i()], 300.0, 1.0 - exp(-14.0 * delta)))
		else:
			var u: float = clampf((t - up) / 0.16, 0.0, 1.0)
			_raise(_i(), lerpf(300.0, FinalStage.FLOOR - 52.0 - 26.0, u * u))
		return
	_raise(_i(), move_toward(tops[_i()], HANG, delta * 330.0))

func settle(delta: float) -> void:
	for i in 2:
		if i != _own:
			_raise(i, move_toward(tops[i], HANG, delta * 330.0))

func grab() -> Vector2:
	return Vector2(XS[_i()], FinalStage.FLOOR)

func land(_h: FinalHand) -> void:
	_thud(_i(), false)

func fire_at(at: Vector2) -> bool:
	if gone or _own >= 0:
		return false
	for i in 2:
		if absf(XS[i] - at.x) < 84.0:
			_own = i
			_own_t = 0.0
			return true
	return false

func _raise(i: int, top: float) -> void:
	if gone:
		return
	tops[i] = top
	_blocks[i].position.y = top + BODY.y * 0.5

func _physics_process(delta: float) -> void:
	super(delta)
	if stage == null or stage.falling:
		return
	if _own >= 0:
		_own_t += delta
		var u: float = clampf(_own_t / 0.16, 0.0, 1.0)
		_raise(_own, lerpf(HANG, LOW_AT, u * u) if _own_t < 0.5 else move_toward(tops[_own], HANG, delta * 330.0))
		if _own_t >= 0.16 and _own_t - delta < 0.16:
			_thud(_own, false)
		if _own_t > 0.5 and tops[_own] <= HANG + 0.5:
			_own = -1
	for i in range(waves.size() - 1, -1, -1):
		var w: Vector3 = waves[i]
		w.x += w.y * WAVE * delta
		w.z -= WAVE * delta
		waves[i] = w
		var at: Vector2 = stage.feet()
		if at.y > FinalStage.FLOOR - WAVE_TALL and absf(at.x - w.x) < 22.0:
			stage.strike(Vector2(200.0 * w.y, -300.0), 0.18, false)
			w.z = 0.0
		if w.z <= 0.0:
			waves.remove_at(i)

# 줄이 끊겨 둘 다 바닥으로 떨어진다. 그 뒤로는 디딤판도 장치도 아니다. quiet 는 이미 떨어진 채로 방을 여는 것이다.
func snap_off(quiet: bool) -> void:
	drop()
	gone = true
	for i in 2:
		if quiet:
			_blocks[i].queue_free()
			continue
		var at := Vector2(XS[i], FinalStage.FLOOR - 20.0)
		Fx.shards(stage.host, Vector2(XS[i], tops[i]), Color(0.42, 0.46, 0.53), 1.4, FinalStage.FLOOR - tops[i])
		Fx.rubble(stage.host, at, 1.4)
		_blocks[i].queue_free()
	_blocks.clear()

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if not gone:
		for i in 2:
			draw_line(Vector2(XS[i], 0.0), Vector2(XS[i], tops[i]), Color(0.36, 0.39, 0.45), 4.0)
			draw_rect(Rect2(XS[i] - BODY.x * 0.5, tops[i], BODY.x, BODY.y), Color(0.40, 0.43, 0.50))
	for w in waves:
		draw_rect(Rect2(w.x - 10.0, FinalStage.FLOOR - WAVE_TALL, 20.0, WAVE_TALL), Color(1.0, 0.72, 0.45, 0.8))
