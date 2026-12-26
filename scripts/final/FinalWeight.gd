class_name FinalWeight
extends FinalWork

# 매단 디딤판 둘. 천장의 권양기에서 쇠줄로 내려온 쇳덩이 추라서, 요원은 평소에 그 위를 딛고 다닌다. 막 1 하역장에서 배운 것이다.
# 보스가 케이블을 당기면 추가 높이 들렸다가 바닥을 찍는다. 찍은 자리에서 충격이 바닥을 타고 양쪽으로 퍼지므로 뛰어넘는다.
# 총알에 맞는 자리는 추의 몸 전체다. 바닥에 내려와 있는 동안 바닥에서 곧장 쏘면 옆면에 맞는다.

const XS: Array[float] = [440.0, 840.0]
const BODY: Vector2 = Vector2(76.0, 52.0)
const HANG: float = FinalStage.STEP      # 평소의 윗면
const HIGH_AT: float = 250.0             # 들렸을 때의 윗면
const LOW_AT: float = FinalStage.FLOOR - 52.0
const LIFT: float = 0.5                  # 케이블이 당겨지고 추가 들리기 시작하기까지
const HOLD: float = 0.22
const FALL: float = 0.20
const STAY: float = 1.15
const WAVE: float = 560.0                # 바닥을 타고 퍼지는 충격의 빠르기
const WAVE_FAR: float = 400.0
const WAVE_TALL: float = 26.0
const RINGS: Array[float] = [485.0, 795.0]      # 케이블이 꽂히는 안쪽 옆구리의 쇠고리
const WINCH: float = 24.0                # 쇠줄이 내려오는 도르래의 높이
const SHEAVES: Array[float] = [418.0, 862.0]
const CHIPS: Array[Vector2] = [Vector2(-25.0, 26.0), Vector2(24.0, 26.0), Vector2(-1.0, 13.0), Vector2(-2.0, 39.0)]

var tops: Array[float] = [HANG, HANG]
var _was: Array[float] = [HANG, HANG]    # 지난 틱의 윗면
var gone: bool = false                   # 둘째 장의 끝에 줄이 끊겨 떨어졌다
var waves: Array[Vector3] = []           # 바닥의 충격. 자리, 방향, 남은 거리
var _blocks: Array[FinalKnot] = []
var _down: bool = false
var _loose: bool = false                 # 매달려 있던 추가 떨어지기 시작했다
var _own: int = -1                       # VEIL 이 셋째 장에서 떨어뜨리는 추
var _own_t: float = 0.0
var _body: Array[Node2D] = []            # 구운 그림. 추, 쇠줄, 도르래, 바닥의 그늘
var _rope: Array[Node2D] = []
var _sheave: Array[Node2D] = []
var _shade: Array[Node2D] = []
var _light: Node2D = null

func build() -> void:
	lead = 1.3
	span = HOLD + FALL + STAY
	tail = 0.9
	bite = 0.62
	after = 0.8
	short_t = 0.95
	for i in 2:
		var k := FinalKnot.of(BODY, true)
		k.position = Vector2(XS[i], HANG + BODY.y * 0.5)
		add_child(k)
		_blocks.append(k)
	_light = Fx.canvas(self, _paint, 1)
	_furnish()

func _furnish() -> void:
	for i in 2:
		var end: String = ["_l", "_r"][i]
		var rope: Node2D = bit("rope", Vector2(XS[i], WINCH), -10)
		if rope == null:
			return
		_rope.append(rope)
		_body.append(bit("weight" + end, Vector2(XS[i], HANG), -10))
		_sheave.append(bit("sheave" + end, Vector2(SHEAVES[i], WINCH), -29))
		if BakedDevice.here("common"):
			var b := BakedDevice.new()
			b.shade(Vector2.ZERO, BODY.x * 0.62, 9.0, 0.75, 1.0)
			var s: MeshInstance2D = b.commit(self, -11, "Shade")
			s.position = Vector2(XS[i], FinalStage.FLOOR + 1.0)
			_shade.append(s)

func _i() -> int:
	return 0 if side < 0 else 1

func knot_of(which: int) -> FinalKnot:
	return _blocks[0 if which < 0 else 1]

func ring_of(which: int) -> Vector2:
	var i: int = 0 if which < 0 else 1
	return Vector2(RINGS[i], tops[i] + 17.0)

func on_pull() -> void:
	SfxPlayer.play_at("weight_hoist", _blocks[_i()].position)

func warn(k: float, _delta: float) -> void:
	_raise(_i(), lerpf(HANG, HIGH_AT, smoothstep(0.0, 1.0, clampf((k * lead - LIFT) / (lead - LIFT), 0.0, 1.0))))

func go() -> void:
	_down = false
	_loose = false

func act(_delta: float) -> void:
	if not _loose and stage.train.due(XS[_i()], BODY.x * 0.5 + 14.0):      # 밑으로 열차가 지나가는 동안에는 매달린 채로 기다린다
		t = 0.0
	if t < HOLD:
		return
	_loose = true
	var u: float = clampf((t - HOLD) / FALL, 0.0, 1.0)
	var to: float = lerpf(HIGH_AT, LOW_AT, u * u)
	if not _down:
		_crush(_i(), to)
	_raise(_i(), to)
	if u >= 1.0 and not _down:
		_down = true
		_thud(_i(), true)

# 추가 열차의 지붕보다 낮게 내려와 있거나 떨어지고 있는가.
func low() -> bool:
	if gone:
		return false
	for top in tops:
		if top + BODY.y > FinalTrain.ROOF + 2.0:
			return true
	return st == S.STRIKE or (st == S.ACT and _loose)

# 떨어지는 추에 깔렸다. 옆으로 밀려난다.
func _crush(i: int, top: float) -> void:
	var r := Rect2(XS[i] - BODY.x * 0.5, top + 10.0, BODY.x, BODY.y)
	if stage.frame().intersects(r) and stage.feet().y > top + 24.0:
		stage.strike(Vector2(360.0 * signf(stage.feet().x - XS[i] + 0.01), -180.0), 0.22, false, "화물 추")

func _thud(i: int, bad: bool) -> void:
	var at := Vector2(XS[i], FinalStage.FLOOR)
	SfxPlayer.play_at("bomb_explode", at, -1.0, 0.85, "boss_slam")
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
	if st == S.STRIKE and not kept:
		var up: float = bite - 0.16
		if t < up:
			_raise(_i(), lerpf(tops[_i()], 300.0, 1.0 - exp(-14.0 * delta)))
		else:
			var u: float = clampf((t - up) / 0.16, 0.0, 1.0)
			_raise(_i(), lerpf(300.0, FinalStage.FLOOR - 52.0 - 26.0, u * u) if t < bite + 0.1 else move_toward(tops[_i()], LOW_AT, delta * 420.0))      # 깔렸던 집게가 빠져나가면 마저 내려앉는다
		return
	_raise(_i(), move_toward(tops[_i()], HANG, delta * 330.0))

func settle(delta: float) -> void:
	for i in 2:
		if i != _own:
			_raise(i, move_toward(tops[i], HANG, delta * 330.0))

func grab() -> Vector2:
	return Vector2(XS[_i()] - 46.0 * float(side), FinalStage.FLOOR)

# 추의 밑으로 굴러 들어간다. 추가 바닥에 내려와 있는 동안에는 그 옆에 있다.
func lies_at() -> Vector2:
	return Vector2(RINGS[_i()] - 14.0 * float(side), FinalStage.FLOOR) if tops[_i()] + BODY.y > FinalStage.FLOOR - 30.0 else super()

# 추는 VEIL 이 들어 올렸고 소켓도 함께 올라갔다. 집게는 그것을 쫓아 플러그를 들어 올린다.
func mend_at() -> Vector2:
	return Vector2(XS[_i()] - 34.0 * float(side), FinalStage.FLOOR - 84.0)

# 떨어지는 추에 닿으면 그 밑에 깔린 채로 바닥까지 눌린다.
func carry(from: Vector2) -> Vector2:
	var at: Vector2 = super(from)
	at.y = minf(maxf(at.y, tops[_i()] + BODY.y + FinalHand.TALL - 26.0), FinalStage.FLOOR)
	return at

func land(_h: FinalHand) -> void:
	_thud(_i(), false)

# 바깥쪽 갈고리가 깔린 집게는 안쪽으로 빠져나온다.
func after_bite() -> void:
	if not kept:
		hand.drag(Vector2(-720.0 * float(side), 0.0))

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
	if top > tops[i] and top + BODY.y > FinalStage.FLOOR - 56.0 and stage.feet().y > top + 24.0:      # 바닥과 추 사이에 끼면 바닥 밑으로 밀려 들어간다. 먼저 옆으로 비켜 세운다
		stage.shove(Rect2(XS[i] - BODY.x * 0.5, top, BODY.x, FinalStage.FLOOR - top))
	tops[i] = top
	_blocks[i].position.y = top + BODY.y * 0.5
	if i < wires.size() and is_instance_valid(wires[i]):
		wires[i].place(ring_of(-1 if i == 0 else 1))
	if i >= _body.size():
		return
	_body[i].position.y = top
	_rope[i].scale.y = (top - 14.0 - WINCH) / 300.0
	_sheave[i].rotation = (top - HANG) / 22.0 * (1.0 if i == 0 else -1.0)
	if i < _shade.size():                      # 추가 내려올수록 바닥의 그늘이 짙어진다
		_shade[i].modulate.a = 0.25 + 0.75 * smoothstep(250.0, LOW_AT, top)

func seen_at() -> Vector2:
	var i: int = _i()
	return Vector2(XS[i], lerpf(_was[i], tops[i], Engine.get_physics_interpolation_fraction()) + BODY.y * 0.5)

func _physics_process(delta: float) -> void:
	_was.assign(tops)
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
			stage.strike(Vector2(200.0 * w.y, -300.0), 0.18, false, "화물 추")
			w.z = 0.0
		if w.z <= 0.0:
			waves.remove_at(i)

# 줄이 끊겨 둘 다 바닥으로 떨어진다. 그 뒤로는 디딤판도 장치도 아니다. quiet 는 이미 떨어진 채로 방을 여는 것이다.
func snap_off(quiet: bool) -> void:
	drop()
	gone = true
	for i in 2:
		_blocks[i].queue_free()
		if i < _body.size():
			_body[i].queue_free()
			_rope[i].scale.y = 96.0 / 300.0
			bit("rope_end", Vector2(XS[i], WINCH + 95.0), -10)
		if i < _shade.size():
			_shade[i].queue_free()
		if quiet:
			continue
		Fx.spark_shower(stage.host, Vector2(XS[i], WINCH + 100.0), 1.0)
		Fx.shards(stage.host, Vector2(XS[i], tops[i]), Color(0.42, 0.46, 0.53), 1.4, FinalStage.FLOOR - tops[i])
		Fx.rubble(stage.host, Vector2(XS[i], FinalStage.FLOOR - 20.0), 1.4)
		for j in CHIPS.size():
			FinalChip.throw(stage.host, "weight_chip_%d" % j, Vector2(XS[i], tops[i]) + CHIPS[j], Vector2(CHIPS[j].x * 2.6, 60.0 * float(j % 2)), CHIPS[j].x * 0.05,
				FinalStage.FLOOR, 13.0, -10)
	_blocks.clear()

func _process(_delta: float) -> void:
	_light.queue_redraw()
	if _body.is_empty():
		queue_redraw()

# 바닥을 타고 퍼지는 충격. 먼지가 앞장서고 부서진 자갈이 튄다. 그린 높이와 너비가 맞는 높이와 너비다.
func _paint(ci: Node2D) -> void:
	for w in waves:
		var k: float = smoothstep(0.0, 90.0, w.z)
		var at := Vector2(w.x, FinalStage.FLOOR)
		Fx.shape(ci, FxRecipes.K_GLOW, at + Vector2(0.0, -8.0), Vector2(46.0, 30.0), Color(1.0, 0.56, 0.24, 0.85 * k))
		for i in 5:
			var u: float = fposmod(w.x * 0.011 + float(i) * 0.37, 1.0)
			var lag: float = float(i) * 11.0
			var r: float = 11.0 + 5.0 * float(i % 3)
			Fx.shape(ci, FxRecipes.K_STEAM, at + Vector2(-w.y * lag, -r * 0.7 - 7.0 * u), Vector2(r * 1.25, r), Color(1.0, 0.80, 0.60, 0.55 * k * (1.0 - 0.14 * float(i))), 0.2 + 0.5 * u, i * 11 + 4)
		for i in 4:
			var u: float = fposmod(w.x * 0.017 + float(i) * 0.29, 1.0)
			var up: float = 4.0 * u * (1.0 - u) * (WAVE_TALL - 2.0)
			ci.draw_set_transform(at + Vector2(-w.y * (18.0 * u - 14.0), -up), float(i) * 1.3 + u * 6.0, Vector2.ONE)
			ci.draw_rect(Rect2(-2.6, -2.0, 5.2, 4.0), Color(1.0, 0.78, 0.52, 0.8 * k))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw() -> void:
	if not _body.is_empty():
		return
	if not gone:
		for i in 2:
			draw_line(Vector2(XS[i], 0.0), Vector2(XS[i], tops[i]), Color(0.36, 0.39, 0.45), 4.0)
			draw_rect(Rect2(XS[i] - BODY.x * 0.5, tops[i], BODY.x, BODY.y), Color(0.40, 0.43, 0.50))
