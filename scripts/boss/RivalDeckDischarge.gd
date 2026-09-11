class_name RivalDeckDischarge
extends Node2D
# 14-1 P1 · 관측 데크 방전(3차 리워크 §11.4·§11.5 · 2026-09-11). 켜진 안테나가 자기 발밑 데크를
# 주기로 방전한다. 덮개(피해 상한 + 닫힘 2.4s) 폐지의 대체물: 목표물은 켜져 있으면 항상 맞고,
# 길이는 "데크 위에 서 있는 값"에서 온다(무적 0 · 위협 밀도).
#
# 사이클: 대기(첫 2.4 · 이후 3.7 = 5.5 − 0.7 − 1.1) → 예고 0.7(데크 윗면을 따라 차오르는 불꽃선 +
# 마스트 리브 발광 + 충전음) → 방전 1.1(가로 아크 6줄 · 판정 300×300 · 0/0.55s 두 틱).
# 앵커(§11.4 DISCHARGE_ANCHOR): 요원 발이 데크 윗면에 처음 접지하면 대기를 끊고 즉시 예고한다
# (안테나당 1회 · 직전 방전 종료 ≥ 1.0s). 17픽 4볼리째 0.882s > 예고 0.7이라 가장 빠른 격파도
# 방전 시작을 반드시 한 번 본다 = "1 맞고 마무리 vs 내려와서 2.5s 뒤"가 P1의 첫 결정.
#
# 판정 높이 300: 삼단 점프 280 + 활강까지 전부 rect 안(210이면 공중 통과 구멍). 그린 영역 = 판정
# 영역(가로 폭 RECT_W · 윗 경계 점선 = rect 위끝).
# 세로 기둥·등간격 수직 스트라이프 금지(메모리 no-vertical-stripe) · 아크는 전부 가로 ·
# 점멸 없이 연속 sin 알파(광과민 기준).

const DISCHARGE_FIRST: float = 2.4      # 켜진 뒤 첫 예고까지(앵커가 먼저 오면 앵커 우선)
const DISCHARGE_PERIOD: float = 5.5     # 예고 시작 간격
const DISCHARGE_TELE: float = 0.7       # 예고 · BulletTrap 예고와 같은 값
const DISCHARGE_DUR: float = 1.1        # 방전 지속
const DISCHARGE_TICK: float = 0.55      # 피해 틱(0 · 0.55 · 피격 무적 1.0이라 실효 1)
const DISCHARGE_DAMAGE: int = 1
const DISCHARGE_ANCHOR: bool = true
const RECT_W: float = 300.0             # 판정 가로 = 마스트 ±150(데크 폭과 같다)
const RECT_H: float = 300.0             # 판정 세로 · 데크 윗면 아래 FOOT_MARGIN부터 위로
const FOOT_MARGIN: float = 4.0          # 윗면에 선 발을 확실히 포함시키는 아래 여유
const ANCHOR_FOOT_DY: float = 6.0       # 접지 판정 · 발 y와 데크 윗면 차
const ANCHOR_REST_MIN: float = 1.0      # 직전 방전 종료 뒤 이만큼 지나야 앵커가 산다
const ARC_ROWS: int = 6                 # 가로 아크 줄 수

# 계측 계약(harness_spec §3) · RivalAudit·RuleSmoke가 읽는다.
signal discharge_telegraphed(idx: int)
signal discharge_started(idx: int)
signal discharge_ended(idx: int)
signal discharge_hit(idx: int)          # take_hit 직전 invuln <= 0이었을 때만
signal anchor_fired(idx: int)

var idx: int = 0                        # 안테나 인덱스(0 = 좌)
var mast_x: float = 0.0
var deck_top: float = 724.0
var state: String = "rest"              # rest · tele · burst · off
var t: float = 0.0
var rest_dur: float = DISCHARGE_FIRST
var _tick_next: float = 0.0
var _anchor_used: bool = false
var _vt: float = 0.0                    # 시각용 누적 시간(연속 알파)

func setup(p_mast_x: float, p_deck_top: float, p_idx: int = 0) -> void:
	mast_x = p_mast_x
	deck_top = p_deck_top
	idx = p_idx
	position = Vector2(mast_x, deck_top)

func _ready() -> void:
	z_index = 3                         # 예고·방전 = 캐릭터 위(ElectricArc와 같은 층)
	add_to_group("rival_discharge")

# 안테나가 무너지면 즉시 멎는다(꺼진 장치는 아무것도 하지 않는다).
func stop() -> void:
	if state == "off":
		return
	if state == "burst":
		emit_signal("discharge_ended", idx)
	state = "off"
	set_physics_process(false)
	queue_redraw()

# 판정 사각 · 그린 영역과 같은 값(하니스 geometry_eq).
func get_rect() -> Rect2:
	return Rect2(Vector2(mast_x - RECT_W * 0.5, deck_top + FOOT_MARGIN - RECT_H), Vector2(RECT_W, RECT_H))

func _player() -> Node2D:
	var tree := get_tree()
	if tree == null:
		return null
	return tree.get_first_node_in_group("player") as Node2D

func _physics_process(delta: float) -> void:
	if state == "off":
		return
	t += delta
	_vt += delta
	match state:
		"rest":
			if DISCHARGE_ANCHOR and not _anchor_used and t >= ANCHOR_REST_MIN and _player_anchored():
				_anchor_used = true
				emit_signal("anchor_fired", idx)
				_begin_tele()
			elif t >= rest_dur:
				_begin_tele()
		"tele":
			if t >= DISCHARGE_TELE:
				state = "burst"
				t = 0.0
				_tick_next = 0.0
				emit_signal("discharge_started", idx)
		"burst":
			# 종료가 틱보다 먼저 걸린다 · 틱은 0과 0.55 두 번만(1.1은 끝나는 프레임이라 판정 없음).
			if t >= DISCHARGE_DUR:
				state = "rest"
				t = 0.0
				rest_dur = DISCHARGE_PERIOD - DISCHARGE_TELE - DISCHARGE_DUR
				emit_signal("discharge_ended", idx)
			elif t >= _tick_next:
				_tick_next += DISCHARGE_TICK
				_check_hit()
	queue_redraw()

func _begin_tele() -> void:
	state = "tele"
	t = 0.0
	SfxPlayer.play_at("enemy_sniper_charge", global_position)
	emit_signal("discharge_telegraphed", idx)

# 요원 발이 데크 윗면(마스트 ±150)에 접지해 있는가.
func _player_anchored() -> bool:
	var p := _player()
	if p == null:
		return false
	if absf(p.global_position.x - mast_x) > RECT_W * 0.5:
		return false
	if absf(p.global_position.y - deck_top) > ANCHOR_FOOT_DY:
		return false
	if p.has_method("is_on_floor") and not bool(p.call("is_on_floor")):
		return false
	return true

func _check_hit() -> void:
	var p := _player()
	if p == null or bool(p.get("clear_protect")):
		return
	if not get_rect().has_point(p.global_position):
		return
	var inv: float = float(p.get("invuln"))
	if not p.has_method("take_hit"):
		return
	p.call("take_hit", DISCHARGE_DAMAGE)
	if inv <= 0.0:
		emit_signal("discharge_hit", idx)
		SfxPlayer.play_at("spike_hit", p.global_position)

func _draw() -> void:
	match state:
		"tele":
			_draw_tele()
		"burst":
			_draw_burst()

# 예고 · 데크 윗면을 따라 마스트에서 양끝으로 차오르는 보라 불꽃선 + 마스트 리브 발광.
func _draw_tele() -> void:
	var k: float = clampf(t / DISCHARGE_TELE, 0.0, 1.0)
	var half: float = RECT_W * 0.5 * k
	var col := Color(0.72, 0.42, 1.0, 0.45 + 0.25 * k)
	draw_rect(Rect2(Vector2(-half, -3.0), Vector2(half * 2.0, 3.0)), col, true)
	# 불꽃 혀 · 차오른 구간에만, 높이가 k에 비례(세로 기둥이 아니라 윗면의 거스러미).
	var step: float = 24.0
	var x: float = -half
	while x <= half:
		var fh: float = 5.0 + 9.0 * k * (0.6 + 0.4 * sin(_vt * 11.0 + x * 0.05))
		draw_line(Vector2(x, -2.0), Vector2(x + 5.0, -2.0 - fh), Color(0.92, 0.74, 1.0, 0.55 * k), 2.0)
		x += step
	# 마스트 리브 발광 · 안테나 타워(리브 y = -78 / -128 / -178)가 충전되는 것이 읽히게.
	for ry in [-78.0, -128.0, -178.0]:
		var ra: float = (0.35 + 0.35 * k) * (0.75 + 0.25 * sin(_vt * 9.0 + ry))
		draw_rect(Rect2(Vector2(-22.0, ry), Vector2(44.0, 6.0)), Color(0.85, 0.60, 1.0, ra), true)

# 방전 · 가로 아크 6줄이 데크 위 300px를 채운다(= 판정 사각 그대로) + 윗 경계 점선.
func _draw_burst() -> void:
	var half: float = RECT_W * 0.5
	var top: float = FOOT_MARGIN - RECT_H
	var base_a: float = 0.58 + 0.12 * sin(_vt * 7.0)
	for r in ARC_ROWS:
		var ly: float = FOOT_MARGIN - RECT_H * (float(r) + 0.5) / float(ARC_ROWS)
		var amp: float = 5.0 + 3.0 * float(r % 2)
		var pts := PackedVector2Array()
		var segs: int = 14
		for i in segs + 1:
			var px: float = -half + RECT_W * float(i) / float(segs)
			var py: float = ly + sin(_vt * 13.0 + float(i) * 1.7 + float(r) * 0.9) * amp
			pts.append(Vector2(px, py))
		var row_a: float = base_a * (0.82 + 0.18 * sin(_vt * 5.0 + float(r)))
		draw_polyline(pts, Color(0.80, 0.52, 1.0, row_a), 3.0, true)
		draw_polyline(pts, Color(0.98, 0.90, 1.0, row_a * 0.55), 1.0, true)
	# 윗 경계 · 얇은 점선(여기까지가 위험 구간이라는 선 · 솔리드 띠로 읽히지 않게).
	var dx: float = -half
	while dx < half:
		draw_line(Vector2(dx, top), Vector2(dx + 12.0, top), Color(0.88, 0.66, 1.0, 0.50), 1.5)
		dx += 22.0
	# 데크 윗면 접지선 · 아크가 바닥에서 난다는 근거.
	draw_rect(Rect2(Vector2(-half, -3.0), Vector2(RECT_W, 4.0)), Color(0.95, 0.80, 1.0, base_a * 0.8), true)
