class_name RivalSweep
extends Node2D

# 14-1 P2 스윕 · 원래 Stage.gd 내부 클래스(_RivalSweep) · 2026-09-11 분리, 같은 날 3차
# 리워크(rival_v3_spec §11.4·§11.5)로 재작성.
#
# 보라빛 벽이 방을 가로질러 훑는다. 훑는 높이 = 경고가 시작된 순간 요원이 서 있던 층
# (target_player_band) · 지나간 자리에 320px이 잠깐 남고, 두 번째 벽이 같은 층을 다시 지난다.
# 두 번째 벽은 발판 쪽에서는 0.45s 뒤에 오고, 바닥에서는 1.30s 뒤에 와서 두 번 뛰어야 한다(SECOND_WALL_LOW).
#
# "서 있던 층"은 발 y 한 점이 아니라 마지막으로 발이 땅에 닿았던 층이다(2026-09-11 검토).
# 경고 순간의 발 y만 보면 그때 공중에 있는 것만으로 패스 전체(전연 + 잔류 + 0.45s 뒤 두 번째 벽
# ≈ 2.9s)가 공짜가 됐다: 지면(1220)에서 이단 점프 정점(1028)은 경계 1100 위라 상층으로 찍히고,
# 착지해 지면에 선 요원은 아무 행동도 하지 않는다. 사이클이 고정이라 "경고 직전에 뛴다"가 그대로
# 학습된다 = 사용자가 반려한 "대시로 피하면 그만"의 동형.
# 판정도 발 한 점이 아니라 몸 구간(발에서 BODY_H 위까지)이 층에 걸치는지로 본다 · 경계
# 1100~1156에서 그림과 판정이 갈리던 창도 같이 닫힌다.
#
# 폐지: 승강 격벽 4기 · 슬롯 · 바닥 소켓 · 층 교대(사용자 2026-09-11 "대시로 피하면 그만이라
# 격벽의 필요를 못 느낀다"). 격벽이 없어도 답이 하나로 남는 이유는 시간 수학이다.
#  · 한 점이 위험한 거리 = 전연 34 + 잔류 320 = 354px → 1050px/s에서 0.337s.
#    마주 대시(720 × 0.18 = 130 + 벽 속도)로 354px을 건너는 데 0.20s > 대시 무적 0.12s.
#  · 두 번째 벽은 0.45s 뒤 · 대시 재사용은 0.56s → 대시를 두 번 쓸 수 없다.
#  · 그래서 답은 "다른 높이로 옮긴다" 하나. 지면에서는 경계 위로 이단 점프(체공 0.64s >
#    위험 창 0.515s), 발판에서는 지면으로 내려간다.
# 격벽 폐지로 좌우 끝 격벽 꼭대기가 중층 발판을 관통해 겹치던 것도 함께 사라졋다.

const W: float = 2400.0
const H: float = 1300.0
const BAND_SPLIT: float = 1100.0        # 상층(<=) / 하층(>) 경계 · 지면 이단 점프 정점 1028보다 아래
const SWEEP_SPEED: float = 1050.0
const SWEEP_REST: float = 2.0           # 패스 사이 대기
const SWEEP_REST_FAST: float = 1.4      # 제어 코어 1기 격파 뒤 대기(사이클 6.1 → 5.5s)
const SWEEP_WARN: float = 1.2           # 경고 · 이 시작 시점에 훑을 층이 정해진다
const BODY_H: float = 56.0              # 요원 판정 높이(Stage._build_player RectangleShape2D 28×56)
const EDGE_HW: float = 34.0             # 벽 전연 반폭(판정 = 그린 폭)
const TRAIL_LEN: float = 320.0          # 지나간 자리 잔류 길이(판정 = 그린 영역)
const SECOND_WALL_DELAY: float = 0.45   # 두 번째 벽 지연 · SENTINEL 2차 미사일과 같은 값
# 바닥을 훑을 때의 지연(2026-12-24). 부채꼴로 쏘는 요원은 바닥에 서서도 제어 코어를 맞히는데, 바닥에서는 한 바퀴에 한 번만
# 뛰면 되어서 불이 붙은 발판에 올라갈 까닭이 없었다. 벽 둘을 한 번 뛰어서는 다 넘지 못하게 벌려, 바닥에서는 두 박자로 뛰게 한다.
# 이단 점프로 경계 위에 머무는 0.64초에 내려오는 시간과 다시 오르는 시간을 더하고, 땅을 딛고 숨 돌릴 0.2초를 남긴 값이다.
const SECOND_WALL_LOW: float = 1.30
const SECOND_WALL_CUE: float = 0.75     # 바닥의 둘째 벽이 들어오기 전에 같은 가장자리가 다시 밝아지는 시간

# 계측 계약(rival_v3_harness_spec §3) · RivalAudit·RuleSmoke가 읽는다.
signal sweep_warned(low_band: bool)
signal sweep_pass_started(second: bool)
signal sweep_hit(kind: String)          # "edge" / "trail" / "second"

var host: Node = null              # RivalBossDirector · 첫 스윕 경고 1회 플래그(_p2_sweep_spoken)
var stage: Node = null             # Stage · VEIL 자막(_show_veil_subtitle)
var phase: String = "rest"
var t: float = 0.0
var wall_x: float = -100.0
var from_left: bool = true
var low_band: bool = true          # 이번 패스가 하층(지면 쪽)을 훑는가
var target_player_band: bool = true   # true = 요원이 선 층을 훑는다 / false = 층 교대(롤백 경로)
var rest_dur: float = SWEEP_REST
# 마지막으로 발이 땅에 닿았던 층 · 경고 순간 요원이 공중이면 이 값으로 훑는 층을 정한다.
# 하니스(RuleSmoke·RivalAudit)가 읽고 세우므로 공개 필드다.
var ground_low: bool = true
var ground_known: bool = false
var band_source: String = ""       # "ground"(접지 중) · "ground_last"(공중 · 마지막 접지 층) · "alt"(교대)
var _second_t: float = -1.0        # >= 0이면 두 번째 벽 대기 중(남은 시간)
var _second_x: float = NAN         # 두 번째 벽 위치 · NAN이면 아직 없음
var _hit_done: bool = false        # 패스당 피격 1(전연·잔류·두 번째 벽 합산 · 피격 무적 1.0과 정합)

func _ready() -> void:
	z_index = 3
	material = Fx.material()
	add_to_group("rival_sweep")

func _physics_process(delta: float) -> void:
	t += delta
	_sample_ground()
	match phase:
		"rest":
			if t > rest_dur:
				_begin_warn()
		"warn":
			if t > SWEEP_WARN:
				_begin_pass()
		"sweep":
			var dirn: float = 1.0 if from_left else -1.0
			wall_x += SWEEP_SPEED * delta * dirn
			if _second_t >= 0.0:
				_second_t -= delta
				if _second_t <= 0.0:
					_second_t = -1.0
					_second_x = -EDGE_HW if from_left else W + EDGE_HW
					emit_signal("sweep_pass_started", true)
					SfxPlayer.play("enemy_sniper_charge", -9.0, 1.0, "boss_windup")
			if not is_nan(_second_x):
				_second_x += SWEEP_SPEED * delta * dirn
			_check_player()
			if _pass_over():
				phase = "rest"
				t = 0.0
				_second_t = -1.0
				_second_x = NAN
	queue_redraw()

# 요원이 발을 붙이고 있으면 그 층을 기억한다 · 경고가 공중에 떴을 때 쓸 값.
func _sample_ground() -> void:
	var p: Node2D = _player()
	if p == null or not p.has_method("is_on_floor") or not bool(p.call("is_on_floor")):
		return
	ground_low = p.global_position.y > BAND_SPLIT
	ground_known = true

# 경고 시작 · 여기서 이번에 훑을 층이 정해지고 진입 방향이 바뀐다.
# 층 = 요원이 선 층. 공중이면 마지막으로 접지했던 층을 쓴다(점프 한 번으로 패스가 공짜가 되지
# 않게) · 그마저 모르면 교대로 떨어진다.
func _begin_warn() -> void:
	phase = "warn"
	t = 0.0
	from_left = not from_left
	if target_player_band:
		var p: Node2D = _player()
		var grounded: bool = p != null and p.has_method("is_on_floor") and bool(p.call("is_on_floor"))
		if grounded:
			low_band = p.global_position.y > BAND_SPLIT
			band_source = "ground"
		elif ground_known:
			low_band = ground_low
			band_source = "ground_last"
		else:
			low_band = not low_band
			band_source = "alt"
	else:
		low_band = not low_band
		band_source = "alt"
	emit_signal("sweep_warned", low_band)
	SfxPlayer.play("enemy_sniper_charge", -4.0, 1.0, "boss_windup")
	# 첫 경고에만 한 번 · 말은 화면에 보이는 것(보랏빛 · 요원이 선 높이 · 지나간 자리)만 가리킨다.
	if host != null and is_instance_valid(host) and not bool(host.get("_p2_sweep_spoken")):
		host.set("_p2_sweep_spoken", true)
		if stage != null and is_instance_valid(stage):
			stage.call("_show_veil_subtitle", VeilDialogue.banded(
				"보라색 빛이 요원 높이에 맞춰 지나갑니다. 위나 아래로 피하십시오. 지나간 자리에도 잠깐 남습니다.",
				"보라색 빛이 요원 높이에 맞춰 지나가요. 위나 아래로 피하세요. 지나간 자리에도 잠깐 남고요."), 3.6)

func _begin_pass() -> void:
	phase = "sweep"
	t = 0.0
	wall_x = -80.0 if from_left else W + 80.0
	_second_t = second_delay()
	_second_x = NAN
	_hit_done = false
	emit_signal("sweep_pass_started", false)
	SfxPlayer.play("drop_platform_descend", -4.0, 1.0, "boss_sweep")

func second_delay() -> float:
	return SECOND_WALL_LOW if low_band else SECOND_WALL_DELAY

# 패스 종료 = 두 번째 벽까지 반대쪽 끝을 지났을 때(두 번째가 항상 뒤에 온다).
func _pass_over() -> bool:
	if _second_t >= 0.0 or is_nan(_second_x):
		return false
	if from_left:
		return _second_x > W + EDGE_HW + 40.0
	return _second_x < -EDGE_HW - 40.0

func _player() -> Node2D:
	var tree := get_tree()
	if tree == null:
		return null
	var p: Node = tree.get_first_node_in_group("player")
	if p is Node2D:
		return p as Node2D
	return null

func _band_top() -> float:
	return BAND_SPLIT if low_band else 0.0

func _band_bot() -> float:
	return H if low_band else BAND_SPLIT

# 요원 몸(발에서 BODY_H 위까지)이 이번 층에 걸쳐 있는가 · 그림이 몸에 닿으면 판정도 닿는다.
func body_in_band(feet_y: float) -> bool:
	return feet_y >= _band_top() and feet_y - BODY_H <= _band_bot()

# 판정 = 그린 영역. 다른 층에 있으면 안전하다(그게 이 패턴의 유일한 답이라 정직해야 한다).
func _check_player() -> void:
	if _hit_done:
		return
	var p: Node2D = _player()
	if p == null or bool(p.get("clear_protect")):
		return
	var pos: Vector2 = p.global_position
	if not body_in_band(pos.y):
		return
	var kind: String = ""
	if absf(pos.x - wall_x) <= EDGE_HW:
		kind = "edge"
	elif not is_nan(_second_x) and absf(pos.x - _second_x) <= EDGE_HW:
		kind = "second"
	else:
		var dirn: float = 1.0 if from_left else -1.0
		var back: float = (wall_x - pos.x) * dirn   # 양수면 전연이 이미 지나간 자리
		if back > EDGE_HW and back <= TRAIL_LEN:
			kind = "trail"
	if kind == "":
		return
	_hit_done = true
	emit_signal("sweep_hit", kind)
	if p.has_method("take_hit"):
		p.call("take_hit", 1, true)

# 잔류 구간 · 하니스가 그린 폭과 판정 폭을 대조한다(size.x == TRAIL_LEN).
func get_trail_rect() -> Rect2:
	var dirn: float = 1.0 if from_left else -1.0
	var far: float = wall_x - dirn * TRAIL_LEN
	var bt: float = _band_top()
	return Rect2(Vector2(minf(far, wall_x), bt), Vector2(TRAIL_LEN, _band_bot() - bt))

const VIOLET: Color = Color(0.72, 0.42, 1.0)

func _draw() -> void:
	var bt: float = _band_top()
	var bb: float = _band_bot()
	if phase == "warn":
		# 이번에 훑을 층의 위아래 경계선과, 벽이 들어올 쪽 가장자리의 빛. 어느 높이가 위험한지 먼저 읽힌다.
		var k: float = clampf(t / SWEEP_WARN, 0.0, 1.0)
		_draw_entry(bt, bb, k)
		_draw_bounds(bt, bb, 0.40 + 0.35 * k)
		return
	if phase != "sweep":
		return
	var dirn: float = 1.0 if from_left else -1.0
	var tail: float = wall_x - dirn * TRAIL_LEN
	var lead: float = wall_x + dirn * EDGE_HW
	# 층 경계선은 벽이 지나는 동안에도 남긴다(위험한 높이가 계속 보이게).
	_draw_bounds(bt, bb, 0.35)
	# 잔류: 전연에서 멀어질수록 옅어지지만 끝선까지가 전부 판정이다(그림 = 판정).
	draw_polygon(PackedVector2Array([Vector2(tail, bt), Vector2(lead, bt), Vector2(lead, bb), Vector2(tail, bb)]),
		PackedColorArray([Color(VIOLET.r, VIOLET.g, VIOLET.b, 0.12), Color(0.78, 0.50, 1.0, 0.42), Color(0.78, 0.50, 1.0, 0.42), Color(VIOLET.r, VIOLET.g, VIOLET.b, 0.12)]))
	draw_line(Vector2(tail, bt), Vector2(tail, bb), Color(0.80, 0.55, 1.0, 0.45), 1.5)
	# 전연 뒤로 끌리는 가로 줄기. 벽이 어느 쪽으로 가는지와 빠르기를 말해 준다.
	var tall: float = bb - bt
	var rows: int = clampi(int(tall / 34.0), 5, 22)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(dirn, 1.0))
	for i in rows:
		var ry: float = bt + tall * fposmod(float(i) * 0.6180 + 0.13, 1.0)
		var reach: float = 60.0 + 95.0 * fposmod(float(i) * 0.7548 + t * 0.7, 1.0)
		Fx.shape(self, FxRecipes.K_STREAK, Vector2(wall_x * dirn - reach + EDGE_HW * 0.5, ry), Vector2(reach, 2.5 + 1.5 * float(i % 3)), Color(0.86, 0.64, 1.0, 0.62))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_edge(wall_x, bt, bb, 1.0)
	# 두 번째 벽: 꼬리 없이 얇게. 첫 벽을 피한 자리를 조금 뒤에 한 번 더 지난다. 바닥에서는 벽 사이가 벌어지므로 들어오기 전에 가장자리로 알린다.
	if low_band and _second_t >= 0.0 and _second_t < SECOND_WALL_CUE:
		_draw_entry(bt, bb, 1.0 - _second_t / SECOND_WALL_CUE)
	if not is_nan(_second_x):
		_draw_edge(_second_x, bt, bb, 0.80)

# 벽이 들어올 쪽 가장자리의 빛. k 가 1 에 가까울수록 곧 들어온다.
func _draw_entry(bt: float, bb: float, k: float) -> void:
	var into: float = 1.0 if from_left else -1.0
	var ex: float = 0.0 if from_left else W
	var wide: float = 130.0 + 120.0 * k
	var near := Color(VIOLET.r, VIOLET.g, VIOLET.b, 0.30 + 0.28 * k)
	var gone := Color(VIOLET.r, VIOLET.g, VIOLET.b, 0.0)
	draw_polygon(PackedVector2Array([Vector2(ex, bt), Vector2(ex + into * wide, bt), Vector2(ex + into * wide, bb), Vector2(ex, bb)]),
		PackedColorArray([near, gone, gone, near]))
	# 훑는 방향을 가리키는 꺾쇠가 안쪽으로 흐른다.
	for i in 4:
		var f: float = fposmod(t * 0.9 + float(i) * 0.25, 1.0)
		var cx: float = ex + into * (30.0 + 190.0 * f)
		var cy: float = lerpf(bt, bb, 0.5)
		draw_polyline(PackedVector2Array([Vector2(cx - into * 7.0, cy - 14.0), Vector2(cx + into * 7.0, cy), Vector2(cx - into * 7.0, cy + 14.0)]),
			Color(0.90, 0.74, 1.0, 0.85 * sin(PI * f) * (0.4 + 0.6 * k)), 4.25, true)

# 벽의 앞날. 옅은 장막의 폭(EDGE_HW)이 판정이고 가운데에 하얀 심지가 선다.
func _draw_edge(x: float, bt: float, bb: float, a: float) -> void:
	for side in [-1.0, 1.0]:
		var ex: float = x + float(side) * EDGE_HW
		draw_polygon(PackedVector2Array([Vector2(x, bt), Vector2(ex, bt), Vector2(ex, bb), Vector2(x, bb)]),
			PackedColorArray([Color(0.84, 0.56, 1.0, 0.50 * a), Color(0.84, 0.56, 1.0, 0.12 * a), Color(0.84, 0.56, 1.0, 0.12 * a), Color(0.84, 0.56, 1.0, 0.50 * a)]))
		draw_line(Vector2(ex, bt), Vector2(ex, bb), Color(0.86, 0.62, 1.0, 0.50 * a), 1.0)
	Fx.beam(self, Vector2(x, bt), Vector2(x, bb), Color(0.90, 0.70, 1.0, a))
	draw_line(Vector2(x, bt), Vector2(x, bb), Color(1.0, 0.94, 1.0, 0.85 * a), 2.0)

func _draw_bounds(bt: float, bb: float, a: float) -> void:
	var dash := PackedVector2Array()
	var x: float = 0.0
	while x < W:
		dash.append(Vector2(x, bt + 1.0))
		dash.append(Vector2(minf(x + 16.0, W), bt + 1.0))
		dash.append(Vector2(x, bb - 1.0))
		dash.append(Vector2(minf(x + 16.0, W), bb - 1.0))
		x += 28.0
	draw_multiline(dash, Color(0.82, 0.58, 1.0, a), 2.0)
