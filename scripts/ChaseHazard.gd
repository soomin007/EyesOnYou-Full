class_name ChaseHazard
extends Node2D

# 강제 전진 기믹 · 전진하는 붕괴 킬존. 멈추면 따라잡혀 죽는다.
# 축 2종(map_identity_rework §2 방향 붕괴):
#   axis "x"    · 뒤(왼쪽)에서 오른쪽으로 전진하는 벽(수평 질주). 붕괴 갱도.
#   axis "y_up" · 아래에서 위로 차오르는 붕괴(수직 상승 탈출). 붕괴 회랑 승강 샤프트.
# 삼킨 영역 + 선두 톱니 경계 + 전방 먼지 경고대. 선두를 GRACE 넘어 들어가면 큰 피해.
#
# 속도는 플레이어 이동(달리기 240 / 등반 체감 ~100)보다 약간 느리고, max_gap 캡 추격이
# 상시 위협을 유지한다. stop(구조물 끝)에 닿으면 전진 종료 · 붕괴는 구조 안까지만
# (2026-08-16 사용자 지적). 클리어/세그먼트 전환 시 Stage가 halt() 호출.
#
# 사용: MapData "chase_hazard" = {start_x, speed, max_gap?, stop_x?, axis?, catchup?}.
#   (start_x·stop_x는 axis "y_up"에선 y 좌표를 담는다 · 키 이름은 호환 유지.)

const DUST_W: float = 72.0        # 선두 앞 먼지 경고대 폭
const GRACE: float = 26.0         # 선두를 이만큼 넘어 들어가야 치명(가장자리 스침은 안 죽음)
const DMG: int = 20               # 접촉 = 사실상 치명
const V_TOP: float = -420.0       # 수평 축 · 벽의 세로 범위
const V_BOT: float = 820.0
const H_LEFT: float = -400.0      # 수직 축 · 붕괴의 가로 범위(VERTICAL 폭 1280 + 여유)
const H_RIGHT: float = 1700.0

var axis: String = "x"
var speed: float = 210.0
var max_gap: float = 700.0
# 캡 추격 속도 상한 · 이전엔 max_gap 초과 시 벽을 플레이어 뒤로 *즉시 스냅*해서, 대시 순간 벽이
# 플레이어 속도를 그대로 미러링하는 게 들켰다(사용자 체감 2026-08-10 "대시 쓰니 같이 빨리 옴").
# 상한 속도로만 따라붙는다. 수평 기본 340(달리기 240 대비), 수직은 cfg로 낮춰 잡는다(등반은 느리므로).
var catchup: float = 340.0
# 구조물 끝 좌표 · 선두가 여기 닿으면 전진 종료: 붕괴는 구조물 안까지만(사용자 2026-08-16).
# is_finite일 때만 활성(수평=x 상한, 수직=y 하한).
var stop_edge: float = INF
var _stop_active: bool = false
# 클리어/세그먼트 전환 시 Stage가 halt() 호출: 전진·피해 전부 정지(엔딩 연출 중 사망 차단).
var _halted: bool = false
var _edge: float = -300.0         # 선두(치명) edge의 월드 좌표(axis에 따라 x 또는 y)
var _dmg_cd: float = 0.0
# y_up 시각 · 낙하 잔해(시각 전용, 피해 없음) · "위에서 떨어져 아래에 쌓인다"를 만든다
# (2026-08-18 사용자 "가시가 올라오는 이상한 느낌" · 톱니 경계 폐지의 짝).
var _debris: Array = []           # {x, y, vy, w, h}
var _debris_t: float = 0.0
var _puffs: Array = []            # {x, t} · 착탄 분진
# y_up 맥동 · 붕괴는 일정한 속도로 올라오지 않는다. 위층이 버티다 한 번에 내려앉는다
# (사용자 2026-08-19: "등속으로 쭉 올라오니 무너진 게 차오르는 느낌이 전혀 안 난다").
# 버팀(거의 정지) → 붕락(굉음·흔들림과 함께 훅) 반복 · 한 주기 평균 속도는 speed 그대로라
# 밸런스(등반 여유·max_gap)는 건드리지 않고 체감만 바꾼다.
const SURGE_DWELL: float = 1.5    # 버티는 구간(초)
const SURGE_RISE: float = 0.75    # 내려앉는 구간(초)
const SURGE_DWELL_MUL: float = 0.3
var _surge_t: float = SURGE_DWELL
var _surging: bool = false

func setup(start: float, spd: float, gap: float = 700.0, stop: float = INF, ax: String = "x", catchup_spd: float = 340.0) -> void:
	add_to_group("chase_hazard")
	axis = ax
	_edge = start
	speed = maxf(spd, 20.0)
	max_gap = maxf(gap, 200.0)
	catchup = maxf(catchup_spd, speed)
	stop_edge = stop
	_stop_active = is_finite(stop)
	z_index = 4                    # 플레이어(0) 위 · 삼켜지면 붕괴가 플레이어를 덮는다
	position = Vector2(_edge, 0.0) if axis == "x" else Vector2(0.0, _edge)
	_from = start
	if _build_baked():
		return
	_build_body()
	_front = Fx.canvas(self, _draw_front)

# 선두가 지금 와 있는 자리. 방의 대본(scripts/cut/CutMine.gd)이 읽고, 도중에서 다시 시작할 때 옮긴다.
func front() -> float:
	return _edge

func start_at(edge: float) -> void:
	_edge = edge

# 전진·피해 완전 정지(클리어 시퀀스/세그먼트 전환 진입 시 Stage가 호출). 시각은 그대로 남는다.
func halt() -> void:
	_halted = true

func _physics_process(delta: float) -> void:
	if not is_inside_tree():
		return
	if _halted:
		return
	var p: Node = get_tree().get_first_node_in_group("player")
	if axis == "x":
		_edge += speed * delta
		if p != null and p is Node2D:
			var px: float = (p as Node2D).global_position.x
			if px - _edge > max_gap:
				_edge = minf(_edge + (catchup - speed) * delta, px - max_gap)
			if _stop_active:
				_edge = minf(_edge, stop_edge)
			_dmg_cd -= delta
			if px < _edge - GRACE and _dmg_cd <= 0.0:
				_hit(p)
		if _stop_active:
			_edge = minf(_edge, stop_edge)
		position.x = _edge
		_tick_debris_x(delta)
	else:
		# y_up · edge가 위로(y 감소) 전진. 선두 아래(py > edge)가 삼켜진 영역.
		_edge -= speed * _surge_factor(delta) * delta
		if p != null and p is Node2D:
			var py: float = (p as Node2D).global_position.y
			if _edge - py > max_gap:
				_edge = maxf(_edge - (catchup - speed) * delta, py + max_gap)
			if _stop_active:
				_edge = maxf(_edge, stop_edge)
			_dmg_cd -= delta
			if py > _edge + GRACE and _dmg_cd <= 0.0:
				_hit(p)
		if _stop_active:
			_edge = maxf(_edge, stop_edge)
		position.y = _edge
		_tick_debris(delta)

# 맥동 배수 · 버팀 구간과 붕락 구간을 오가며, 한 주기 평균이 1.0이 되게 붕락 배수를 역산한다.
func _surge_factor(delta: float) -> float:
	_surge_t -= delta
	if _surge_t <= 0.0:
		_surging = not _surging
		_surge_t = SURGE_RISE if _surging else SURGE_DWELL
		if _surging:
			_on_surge_start()
	if not _surging:
		return SURGE_DWELL_MUL
	return (SURGE_DWELL + SURGE_RISE - SURGE_DWELL * SURGE_DWELL_MUL) / SURGE_RISE

# 붕락 시작 · 굉음 + 화면 흔들림 + 잔해 한 무더기. "위에서 무너져 내려 쌓였다"는 인과를
# 소리와 진동으로 먼저 알리고, 그 결과로 표면이 올라온다.
func _on_surge_start() -> void:
	# 폭탄 소스 재활용이지만 낮고 느리게(pitch 0.68) · 플레이어 폭탄과 소리로 구분
	# (2026-08-21 사용자 "낙석 소리가 내 폭탄 소리랑 똑같아 위화감").
	SfxPlayer.play("bomb_explode", -9.0, 0.68, "collapse")
	var st: Node = get_tree().get_first_node_in_group("stage")
	if st != null and st.has_method("_camera_shake"):
		st.call("_camera_shake", 5.0, 0.3)
	for i in 5:
		_spawn_debris()

func _spawn_debris() -> void:
	_debris.append({
		"x": randf_range(80.0, 1200.0),
		"y": _edge - randf_range(560.0, 860.0),
		"vy": randf_range(260.0, 420.0),
		"w": randf_range(10.0, 30.0),
		"h": randf_range(8.0, 22.0),
	})

# ── x축(수평 · 붕괴 갱도) 시각(2026-08-21 사용자 "가시 벽이랑 '붕괴 갱도'가 무슨 상관") ──
# 톱니 경계가 "쫓아오는 가시 벽"으로 읽혔다 → y_up(붕괴 회랑)에서 검증된 문법 이식:
# 잔해 더미 실루엣 + 천장 낙하 잔해 + 주기 굉음·흔들림. 속도·판정은 불변(시각 전용).
var _rumble_t: float = 1.4

func _tick_debris_x(delta: float) -> void:
	_rumble_t -= delta
	if _rumble_t <= 0.0:
		_rumble_t = randf_range(1.8, 3.0)
		SfxPlayer.play("bomb_explode", -12.0, 0.66, "rumble")   # 배경으로 울리는 소리라 소리 자막은 두지 않는다
		var st: Node = get_tree().get_first_node_in_group("stage")
		if st != null and st.has_method("_camera_shake"):
			st.call("_camera_shake", 3.5, 0.22)
		for i in 3:
			_spawn_debris_x()
	_debris_t -= delta
	if _debris_t <= 0.0:
		_debris_t = randf_range(0.35, 0.8)
		_spawn_debris_x()
	var keep: Array = []
	for d0 in _debris:
		var d: Dictionary = d0
		d["vy"] = float(d["vy"]) + 760.0 * delta
		d["y"] = float(d["y"]) + float(d["vy"]) * delta
		if float(d["y"]) >= float(d.get("gy", 610.0)):
			_puffs.append({"x": float(d["x"]), "t": 0.0, "y": float(d.get("gy", 610.0))})
		else:
			keep.append(d)
	_debris = keep
	var keep_p: Array = []
	for q0 in _puffs:
		var q: Dictionary = q0
		q["t"] = float(q["t"]) + delta
		if float(q["t"]) < 0.5:
			keep_p.append(q)
	_puffs = keep_p

func _spawn_debris_x() -> void:
	# 선두 언저리(-30~+190)의 천장에서 떨어져 바닥에 박힌다 · "무너지며 전진"의 인과.
	_debris.append({
		"x": _edge + randf_range(-30.0, 190.0),
		"y": randf_range(-380.0, -160.0),
		"vy": randf_range(180.0, 340.0),
		"w": randf_range(8.0, 26.0),
		"h": randf_range(7.0, 18.0),
		"gy": randf_range(580.0, 625.0),
	})

# 낙하 잔해 갱신(y_up 전용 · 시각만, 판정 없음). 더미 표면(edge)에 닿으면 분진 퍼프.
func _tick_debris(delta: float) -> void:
	_debris_t -= delta
	if _debris_t <= 0.0:
		_debris_t = randf_range(0.45, 1.0)
		_spawn_debris()
	var keep: Array = []
	for d0 in _debris:
		var d: Dictionary = d0
		d["vy"] = float(d["vy"]) + 760.0 * delta
		d["y"] = float(d["y"]) + float(d["vy"]) * delta
		if float(d["y"]) >= _edge - 4.0:
			_puffs.append({"x": float(d["x"]), "t": 0.0})
			if randf() < 0.3:
				SfxPlayer.play_at("bullet_impact_wall", Vector2(float(d["x"]), _edge))
		else:
			keep.append(d)
	_debris = keep
	var keep_p: Array = []
	for q0 in _puffs:
		var q: Dictionary = q0
		q["t"] = float(q["t"]) + delta
		if float(q["t"]) < 0.5:
			keep_p.append(q)
	_puffs = keep_p

func _hit(p: Node) -> void:
	if p.has_method("take_hit"):
		p.call("take_hit", DMG, false, "붕괴에 휩쓸림")
	_dmg_cd = 0.3

# ─── 그림 ──────────────────────────────────────────────────
# 삼켜진 자리와 부러진 구조재는 메시 한 장(_build_body), 구르는 돌과 먼지와 떨어지는 잔해는 이펙트 재질의 자식(_draw_front)이 그린다.
# 등간격 톱니는 "쫓아오는 가시"로 읽혀 두 번 반려됐다. 돌의 크기와 자리를 흩고, 앞쪽을 흙먼지로 덮어 무너지는 더미로 보이게 한다.
const ROCK: Color = Color(0.34, 0.31, 0.29)
const SOIL: Color = Color(0.50, 0.44, 0.39)
const EMBER: Color = Color(1.0, 0.46, 0.16)
var _front: Node2D = null
var _dust: Node2D = null               # 구운 더미에서만 쓴다. 먼지가 구르는 돌 뒤에 깔리도록 따로 그린다
var _clock: float = 0.0

func _process(delta: float) -> void:
	_clock += delta
	if _heap != null:
		_dust.queue_redraw()
		_roll_rocks()
	if _front != null:
		_front.queue_redraw()

# 선두를 따라가는 자리(along)와 선두 앞으로 나간 거리(out)를 이 노드의 좌표로 바꾼다. 두 축이 같은 그림을 쓴다.
func _put(along: float, out: float) -> Vector2:
	return Vector2(out, along) if axis == "x" else Vector2(along, -out)

static func _h(n: float) -> float:
	return fposmod(sin(n * 12.9898 + 4.137) * 43758.5453, 1.0)

# ── 3D 로 구운 더미 ─────────────────────────────────────────
# 깨진 콘크리트가 쌓인 토막 셋을 겹쳐 이어 붙이고, 덩이들이 그 뒤에서 솟았다가 다시 묻힌다. 토막은 겉이 위를 보게 구웠으므로
# 옆에서 밀려올 때는 눕힌다. 구운 그림을 쓰지 않거나 웹에서 아직 오지 않았으면 아래의 예전 그림을 쓴다.
const TILE: float = 128.0
const BIG: int = 27                    # 더미 메시의 뼈 1 부터. 뼈 0 은 붙박이다
const SMALL: int = 18                  # 앞에서 구르는 작은 돌. 남은 뼈는 떨어지는 잔해가 쓴다
const FALLING: int = 10
var _heap: BakedProp = null
var _small: BakedProp = null
var _from: float = 0.0
var _rolling: Array[PackedFloat32Array] = []   # 돌마다 [반지름, 처음 자리, 한 바퀴 거리, 선두를 따라간 자리, 도는 쪽]
var _falls: int = 0

# 메시의 원점. 더미가 모두 원점보다 위에 있어야 위아래로 밝기가 갈리지 않는다(셰이더의 tall).
func _mid() -> Vector2:
	return Vector2(0.0, V_BOT + 40.0) if axis == "x" else Vector2(640.0, 180.0)

func _build_baked() -> bool:
	var a0: float = V_TOP if axis == "x" else H_LEFT
	var a1: float = V_BOT if axis == "x" else H_RIGHT
	var area := Rect2(_put(a0, -170.0) - _mid(), Vector2.ZERO).expand(_put(a1, 170.0) - _mid())
	const EDGE := Vector3(0.52, 0.49, 0.45)
	_heap = BakedProp.make("chase", "chase_heap_" + axis, _couple_heap, 1.0, area, EDGE)
	if _heap == null:
		return false
	_small = BakedProp.make("chase", "chase_small", _couple_small, 1.0, Rect2(-900.0, -1700.0, 1800.0, 2100.0), EDGE)
	for i in BIG + SMALL:
		var small: bool = i >= BIG
		var k: float = float(i - BIG if small else i)
		var h1: float = _h(k * 1.7 + (40.0 if small else 9.0))
		var h2: float = _h(k * 6.1 + (13.0 if small else 0.0))
		var span: Vector2 = Vector2(-40.0, 760.0) if axis == "x" else Vector2(-120.0, 1400.0)
		var along: float = lerpf(span.x, span.y, (k + 0.15 + 0.7 * _h(k * 2.1 + (5.0 if small else 0.0))) / float(SMALL if small else BIG))
		_rolling.append(PackedFloat32Array([6.0 + 7.0 * h1 if small else 15.0 + 19.0 * h1 * h1, h2, 190.0 + 120.0 * h1, along, 1.0 if axis == "x" or h2 > 0.5 else -1.0]))
	# 먼지는 더미 뒤에 깔고, 더미의 속은 어둠이 덮는다.
	_dust = Fx.canvas(self, _draw_dust)
	add_child(_heap)
	var deep := Color(0.030, 0.027, 0.032)
	var clear := Color(deep.r, deep.g, deep.b, 0.0)
	var p := MeshPainter.new()
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.7)
	p.quad(_put(a0, -4600.0), _put(a1, -4600.0), _put(a1, -86.0), _put(a0, -86.0), deep, deep, deep, deep)
	p.quad(_put(a0, -86.0), _put(a1, -86.0), _put(a1, -34.0), _put(a0, -34.0), deep, deep, clear, clear)
	p.commit(self, 0, "Body")
	add_child(_small)
	for n: BakedProp in [_heap, _small]:
		n.position = _mid()
		n.middle = 400.0 - _mid().y if axis == "x" else -_mid().y
		n.dim(0.50)
	_roll_rocks()
	_front = Fx.canvas(self, _draw_debris)
	return true

func _couple_heap(p: MachinePainter) -> void:
	var a0: float = V_TOP if axis == "x" else H_LEFT
	var a1: float = V_BOT if axis == "x" else H_RIGHT
	# 부러진 구조재. 뿌리는 토막 뒤에 묻힌다.
	var n: int = int((a1 - a0) / TILE)
	for i in n:
		var at: Vector2 = _put(a0 + TILE * (float(i) + 0.15 + 0.7 * _h(float(i) * 3.3 + 1.0)), -52.0) - _mid()
		var lean: float = (_h(float(i) * 5.1 + 2.0) - 0.5) * 1.9
		var id: String = ["girder_a", "slab", "girder_b"][(i * 2 + int(3.0 * _h(float(i) * 7.7))) % 3]
		p.put(id, 0, at, -4.0, (0.0 if axis == "x" else -PI * 0.5) + lean)
	for i in BIG:
		p.put(["rock_a", "rock_b", "rock_c"][i % 3], i + 1, Vector2.ZERO, -2.0)
	var m: int = int(ceilf((a1 - a0) / TILE))
	for i in m:
		var bank: String = ["bank_a", "bank_c", "bank_b"][i % 3]
		p.put(bank, 0, _put(a0 + TILE * (float(i) + 0.5), 8.0 - 27.0 * _h(float(i) * 4.1 + 2.0)) - _mid(), 0.0, (PI * 0.5 if axis == "x" else 0.0) + 0.26 * (_h(float(i) * 9.7) - 0.5))

func _couple_small(p: MachinePainter) -> void:
	for i in SMALL + FALLING:
		p.put(["rock_a", "rock_b", "rock_c"][i % 3], i, Vector2.ZERO, 2.0)

# 더미가 나아간 만큼 돌이 구른다. 더미가 버티는 동안에는 돌도 멈춘다. 큰 돌은 더미 뒤에서 솟았다가 묻히고,
# 작은 돌은 앞면을 타고 굴러 내린다. 허공에 뜬 돌이 없도록 늘 제 반지름보다 가까이 둔다.
func _roll_rocks() -> void:
	var gone: float = absf(_edge - _from)
	for i in BIG + SMALL:
		var row: PackedFloat32Array = _rolling[i]
		var small: bool = i >= BIG
		var f: float = fposmod(row[1] + gone / row[2], 1.0)
		var way: float = row[4]
		var out: float = lerpf(-row[0] * 1.2 if small else -row[0] - 32.0, 4.0 + row[0] * (0.45 if small else 0.40), minf(1.0, 1.7 * sin(PI * f)))
		var slide: float = (f - 0.5) * (110.0 if small and axis == "x" else 26.0) * way
		var at: Vector2 = _put(row[3] + slide, out) - _mid()
		var turn: float = way * gone / row[0] * 0.55 + TAU * row[1]
		if small:
			_small.pose(i - BIG, at, turn, row[0] / 32.0 * smoothstep(0.0, 0.14, f) * smoothstep(1.0, 0.86, f))
		else:
			_heap.pose(i + 1, at, turn, row[0] / 32.0)
	for i in FALLING:
		_small.pose(SMALL + i, Vector2.ZERO, 0.0, 0.0)
	for d0 in _debris:
		var d: Dictionary = d0
		if not d.has("slot"):
			d["slot"] = _falls % FALLING
			_falls += 1
		_small.pose(SMALL + int(d["slot"]), _debris_at(d) - _mid(), float(d["y"]) * 0.013 * (1.0 if float(d["w"]) > 18.0 else -1.0) + float(d["w"]), _debris_r(d) / 32.0)

func _build_body() -> void:
	var a0: float = V_TOP if axis == "x" else H_LEFT
	var a1: float = V_BOT if axis == "x" else H_RIGHT
	var deep := Color(0.030, 0.027, 0.032)
	var mid := Color(0.052, 0.045, 0.046)
	var rim := Color(0.105, 0.092, 0.086)
	var p := MeshPainter.new()
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_CONCRETE, 0.7)
	p.quad(_put(a0, -4600.0), _put(a1, -4600.0), _put(a1, -300.0), _put(a0, -300.0), deep, deep, deep, deep)
	# 앞면: 들쭉날쭉한 윤곽. 안으로 들어갈수록 어두워진다.
	var a: float = a0
	var out0: float = 10.0
	var k: int = 0
	while a < a1:
		var step: float = 18.0 + 40.0 * _h(float(k) * 1.31)
		var out1: float = 2.0 + 30.0 * _h(float(k) * 2.77 + 3.0)
		p.quad(_put(a, -300.0), _put(a + step, -300.0), _put(a + step, -70.0), _put(a, -70.0), deep, deep, mid, mid)
		p.quad(_put(a, -70.0), _put(a + step, -70.0), _put(a + step, out1), _put(a, out0), mid, mid, rim, rim)
		a += step
		out0 = out1
		k += 1
	# 부러진 구조재: 더미에서 비스듬히 튀어나온 철골. 큰 모양이 있어야 돌만 쌓인 벽으로 보이지 않는다.
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.6)
	var n: int = int((a1 - a0) / 128.0)
	for i in n:
		var at: Vector2 = _put(a0 + 128.0 * (float(i) + 0.15 + 0.7 * _h(float(i) * 3.3 + 1.0)), -46.0)
		var lean: float = (_h(float(i) * 5.1 + 2.0) - 0.5) * 1.9
		var long: float = 74.0 + 66.0 * _h(float(i) * 7.7 + 5.0)
		p.push(at, Vector2.ONE, (0.0 if axis == "x" else -PI * 0.5) + lean)
		_beam(p, long, 6.0 + 3.0 * _h(float(i) * 2.3))
		p.pop()
	p.commit(self, 0, "Body")

# 오른쪽으로 뻗은 부러진 형강 한 토막. 위쪽 날이 빛을 받는다.
func _beam(p: MeshPainter, long: float, h: float) -> void:
	var root := Color(0.05, 0.047, 0.050)
	var tip := Color(0.150, 0.140, 0.138)
	p.quad(Vector2(0.0, -h), Vector2(long - 5.0, -h), Vector2(long, h), Vector2(0.0, h), root, tip, tip.darkened(0.35), root)
	p.quad(Vector2(0.0, -h), Vector2(long - 5.0, -h), Vector2(long - 4.4, -h + 2.6), Vector2(0.0, -h + 2.6), root, Color(0.40, 0.36, 0.33), Color(0.30, 0.27, 0.25), root)
	p.quad(Vector2(0.0, h - 3.0), Vector2(long - 1.0, h - 3.0), Vector2(long, h), Vector2(0.0, h), root, Color(0.21, 0.19, 0.18), Color(0.17, 0.155, 0.15), root)
	p.quad(Vector2(long * 0.42, -h * 0.42), Vector2(long * 0.42 + 9.0, -h * 0.42), Vector2(long * 0.42 + 9.0, h * 0.42), Vector2(long * 0.42, h * 0.42), root, root, root, root)

# 앞쪽 먼지(경고대). 선두 밖으로 밀려 나오며 옅어진다. 폭은 예전 경고대(DUST_W의 1.7배)와 같다.
func _draw_dust(ci: Node2D) -> void:
	var a0: float = V_TOP if axis == "x" else H_LEFT
	var a1: float = V_BOT if axis == "x" else H_RIGHT
	var n: int = int((a1 - a0) / 74.0)
	for i in n:
		var f: float = fposmod(_clock * (0.34 + 0.16 * _h(float(i) * 1.9)) + _h(float(i) * 4.3), 1.0)
		var along: float = a0 + 74.0 * (float(i) + 0.5) + 26.0 * sin(float(i) * 2.4 + _clock * 0.5)
		var r: float = 52.0 + 44.0 * f
		Fx.shape(ci, FxRecipes.K_STEAM, _put(along, -6.0 + DUST_W * 1.30 * f), Vector2(r, r), Color(SOIL.r, SOIL.g, SOIL.b, 0.62), 0.10 + 0.78 * f, (i * 11) % 64)

func _draw_front(ci: Node2D) -> void:
	var a0: float = V_TOP if axis == "x" else H_LEFT
	var a1: float = V_BOT if axis == "x" else H_RIGHT
	var roll: float = _edge * (0.0021 if axis == "x" else -0.0034)
	_draw_dust(ci)
	# 구르는 돌. 뒷줄은 크고 어둡고, 앞줄은 작고 밝다.
	var n: int = int((a1 - a0) / 30.0)
	for i in n:
		var h1: float = _h(float(i) * 1.7 + 9.0)
		var r1: float = 17.0 + 25.0 * h1 * h1
		var tone: float = 0.42 + 0.30 * _h(float(i) * 3.9)
		Fx.shape(ci, FxRecipes.K_ROCK, _put(a0 + 30.0 * (float(i) + _h(float(i) * 2.1)), -r1 * 0.35 + 20.0 * _h(float(i) * 6.1)), Vector2(r1, r1),
			Color(ROCK.r * tone, ROCK.g * tone, ROCK.b * tone), fposmod(h1 + roll * (30.0 / r1), 1.0), (i * 7 + 3) % 64)
	n = int((a1 - a0) / 44.0)
	for i in n:
		var h2: float = _h(float(i) * 2.9 + 21.0)
		var r2: float = 7.0 + 9.0 * h2
		Fx.shape(ci, FxRecipes.K_ROCK, _put(a0 + 44.0 * (float(i) + _h(float(i) * 5.7)), 14.0 + 24.0 * _h(float(i) * 7.3) + 3.0 * sin(_clock * 7.0 + float(i))), Vector2(r2, r2),
			ROCK, fposmod(h2 + roll * (30.0 / r2), 1.0), (i * 5 + 1) % 64)
		# 더미 틈의 잔불. 드물게 놓고 깜빡이지 않는다.
		if h2 < 0.24:
			var e: Vector2 = _put(a0 + 44.0 * (float(i) + h2 * 3.0), 2.0)
			Fx.shape(ci, FxRecipes.K_GLOW, e, Vector2(20.0, 20.0), Color(EMBER.r, EMBER.g, EMBER.b, 0.55))
			Fx.shape(ci, FxRecipes.K_CORE, e, Vector2(2.6, 2.6), Color(EMBER.r, EMBER.g, EMBER.b, 0.9))
	_draw_debris(ci)

func _debris_at(d: Dictionary) -> Vector2:
	return Vector2(float(d["x"]) - _edge, float(d["y"])) if axis == "x" else Vector2(float(d["x"]), float(d["y"]) - _edge)

func _debris_r(d: Dictionary) -> float:
	return (float(d["w"]) + float(d["h"])) * 0.36

# 떨어지는 잔해: 돌고 있는 돌과 뒤로 끌리는 흙먼지. 구운 더미에서는 돌을 뼈가 옮긴다.
func _draw_debris(ci: Node2D) -> void:
	for d0 in _debris:
		var d: Dictionary = d0
		var at: Vector2 = _debris_at(d)
		var rr: float = _debris_r(d)
		Fx.shape(ci, FxRecipes.K_STEAM, at + Vector2(0.0, -rr * 2.1), Vector2(rr * 1.3, rr * 2.4), Color(SOIL.r, SOIL.g, SOIL.b, 0.40), 0.30, int(d["w"]) % 64)
		if _heap == null:
			Fx.shape(ci, FxRecipes.K_ROCK, at, Vector2(rr, rr), ROCK, fposmod(float(d["y"]) * 0.0042 + float(d["w"]) * 0.1, 1.0), int(float(d["w"]) * 3.0) % 64)
	# 떨어진 자리의 분진: 옆으로 갈라져 피는 먼지 세 덩이와 튀는 조각.
	for q0 in _puffs:
		var q: Dictionary = q0
		var f3: float = clampf(float(q["t"]) / 0.5, 0.0, 1.0)
		var base: Vector2 = Vector2(float(q["x"]) - _edge, float(q.get("y", 610.0))) if axis == "x" else Vector2(float(q["x"]), -6.0)
		var ease: float = 1.0 - (1.0 - f3) * (1.0 - f3)
		for j in 3:
			var side: float = float(j) - 1.0
			var r3: float = 12.0 + 20.0 * ease
			Fx.shape(ci, FxRecipes.K_STEAM, base + Vector2(side * 30.0 * ease, -8.0 - (14.0 if j == 1 else 5.0) * ease), Vector2(r3, r3 * 0.85), Color(SOIL.r, SOIL.g, SOIL.b, 0.55), 0.10 + 0.88 * f3, (int(base.x) * 3 + j * 17) & 63)
		for j in 4:
			var v: Vector2 = Vector2(-54.0 + 36.0 * float(j), -46.0 - 13.0 * float(j % 2))
			Fx.shape(ci, FxRecipes.K_ROCK, base + v * f3 + Vector2(0.0, 74.0 * f3 * f3), Vector2.ONE * (3.4 * (1.0 - f3 * 0.6)), ROCK if _heap == null else SOIL, f3, j * 9)
