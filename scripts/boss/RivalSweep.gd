class_name RivalSweep
extends Node2D

# 14-1 P2 스윕 · 원래 Stage.gd 내부 클래스(_RivalSweep) · 2026-09-11 분리, 같은 날 3차
# 리워크(rival_v3_spec §11.4·§11.5)로 재작성.
#
# 보라빛 벽이 방을 가로질러 훑는다. 훑는 높이 = 경고가 시작된 순간 요원이 서 있던 층
# (target_player_band) · 지나간 자리에 320px이 잠깐 남고, 0.45s 뒤 두 번째 벽이 같은 층을
# 다시 지난다.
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
					SfxPlayer.play("enemy_sniper_charge", -9.0)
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
	SfxPlayer.play("enemy_sniper_charge", -4.0)
	# 첫 경고에만 한 번 · 말은 화면에 보이는 것(보랏빛 · 요원이 선 높이 · 지나간 자리)만 가리킨다.
	if host != null and is_instance_valid(host) and not bool(host.get("_p2_sweep_spoken")):
		host.set("_p2_sweep_spoken", true)
		if stage != null and is_instance_valid(stage):
			stage.call("_show_veil_subtitle", VeilDialogue.banded(
				"보랏빛이 요원이 선 높이를 훑습니다. 지나간 자리에도 잠깐 남습니다. 다른 높이로 피하십시오.",
				"보랏빛이 요원이 선 높이를 훑어요. 지나간 자리에도 잠깐 남습니다. 다른 높이로 피하십시오."), 3.6)

func _begin_pass() -> void:
	phase = "sweep"
	t = 0.0
	wall_x = -80.0 if from_left else W + 80.0
	_second_t = SECOND_WALL_DELAY
	_second_x = NAN
	_hit_done = false
	emit_signal("sweep_pass_started", false)
	SfxPlayer.play("drop_platform_descend", -4.0)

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
		p.call("take_hit", 1)

# 잔류 구간 · 하니스가 그린 폭과 판정 폭을 대조한다(size.x == TRAIL_LEN).
func get_trail_rect() -> Rect2:
	var dirn: float = 1.0 if from_left else -1.0
	var far: float = wall_x - dirn * TRAIL_LEN
	var bt: float = _band_top()
	return Rect2(Vector2(minf(far, wall_x), bt), Vector2(TRAIL_LEN, _band_bot() - bt))

func _draw() -> void:
	var bt: float = _band_top()
	var bb: float = _band_bot()
	if phase == "warn":
		# 진입 방향 가장자리 광 + 이번에 훑을 층의 위·아래 경계선(어느 높이가 위험한지 먼저 읽힌다).
		var wx: float = 40.0 if from_left else W - 120.0
		var wa: float = 0.25 + 0.12 * sin(t * 9.0)
		draw_rect(Rect2(Vector2(wx - 40.0, bt), Vector2(80.0, bb - bt)), Color(0.72, 0.42, 1.0, wa), true)
		draw_rect(Rect2(Vector2(0.0, bt), Vector2(W, 3.0)), Color(0.72, 0.42, 1.0, 0.35), true)
		draw_rect(Rect2(Vector2(0.0, bb - 3.0), Vector2(W, 3.0)), Color(0.72, 0.42, 1.0, 0.35), true)
		return
	if phase != "sweep":
		return
	var dirn: float = 1.0 if from_left else -1.0
	var tail: float = wall_x - dirn * TRAIL_LEN
	var lead: float = wall_x + dirn * EDGE_HW
	# 층 경계선은 패스 중에도 옅게 남긴다(위험한 높이가 계속 보이게).
	draw_rect(Rect2(Vector2(0.0, bt), Vector2(W, 2.0)), Color(0.72, 0.42, 1.0, 0.20), true)
	draw_rect(Rect2(Vector2(0.0, bb - 2.0), Vector2(W, 2.0)), Color(0.72, 0.42, 1.0, 0.20), true)
	# 잔류 · 전연에서 멀어질수록 옅어지지만 끝선까지가 전부 판정이다(그림 = 판정).
	draw_polygon(
		PackedVector2Array([Vector2(tail, bt), Vector2(lead, bt), Vector2(lead, bb), Vector2(tail, bb)]),
		PackedColorArray([
			Color(0.70, 0.42, 1.0, 0.10), Color(0.78, 0.50, 1.0, 0.34),
			Color(0.78, 0.50, 1.0, 0.34), Color(0.70, 0.42, 1.0, 0.10)]))
	draw_rect(Rect2(Vector2(tail - 1.0, bt), Vector2(2.0, bb - bt)), Color(0.72, 0.46, 1.0, 0.24), true)
	# 전연 · 밝은 심 한 줄(연속 이동이라 점멸 아님 · 광과민 기준).
	draw_rect(Rect2(Vector2(wall_x - EDGE_HW, bt), Vector2(EDGE_HW * 2.0, bb - bt)), Color(0.84, 0.56, 1.0, 0.26), true)
	draw_rect(Rect2(Vector2(wall_x - 2.0, bt), Vector2(4.0, bb - bt)), Color(0.98, 0.88, 1.0, 0.85), true)
	# 두 번째 벽 · 꼬리 없이 얇게. 첫 벽을 피한 자리를 0.45s 뒤에 한 번 더 지난다.
	if not is_nan(_second_x):
		draw_rect(Rect2(Vector2(_second_x - EDGE_HW, bt), Vector2(EDGE_HW * 2.0, bb - bt)), Color(0.76, 0.48, 1.0, 0.20), true)
		draw_rect(Rect2(Vector2(_second_x - 1.5, bt), Vector2(3.0, bb - bt)), Color(0.94, 0.80, 1.0, 0.70), true)
