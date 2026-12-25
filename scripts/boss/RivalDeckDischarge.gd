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
	material = Fx.material()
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
	SfxPlayer.play_at("enemy_sniper_charge", global_position, 0.0, 1.0, "boss_windup")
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
	p.call("take_hit", DISCHARGE_DAMAGE, true)
	if inv <= 0.0:
		emit_signal("discharge_hit", idx)
		SfxPlayer.play_at("spike_hit", p.global_position, 0.0, 1.0, "arc_hit")

func _draw() -> void:
	match state:
		"tele":
			_draw_tele()
		"burst":
			_draw_burst()

# 예고: 데크 윗면을 따라 마스트에서 양끝으로 전기가 차오르고, 마스트 리브가 달아오른다.
func _draw_tele() -> void:
	var k: float = clampf(t / DISCHARGE_TELE, 0.0, 1.0)
	var half: float = RECT_W * 0.5 * k
	var step: int = int(_vt * 10.0)
	Fx.shape(self, FxRecipes.K_GLOW, Vector2(0.0, -4.0), Vector2(half + 16.0, 18.0), Color(VIOLET.r, VIOLET.g, VIOLET.b, 0.35 + 0.45 * k))
	draw_line(Vector2(-half, -2.0), Vector2(half, -2.0), Color(VIOLET.r, VIOLET.g, VIOLET.b, 0.55 + 0.45 * k), 2.5)
	# 차오른 구간 위를 기는 짧은 전기. 세로로 서지 않게 옆으로만 잇는다.
	var n: int = maxi(1, int(ceilf(half * 2.0 / 78.0)))
	var span: float = half * 2.0 / float(n)
	if span > 12.0:
		for i in n:
			Fx.bolt(self, Vector2(-half + span * float(i), -5.0), Vector2(-half + span * float(i + 1), -5.0), 6.0 + 9.0 * k, Color(PALE.r, PALE.g, PALE.b, 0.35 + 0.45 * k), step + i * 7)
	for sx in [-half, half]:
		Fx.shape(self, FxRecipes.K_CORE, Vector2(float(sx), -4.0), Vector2.ONE * (3.0 + 3.0 * k), Color(PALE.r, PALE.g, PALE.b, 0.9))
	# 안테나 타워의 리브(y = -78, -128, -178)가 충전되는 것이 읽히게 아래에서부터 차례로 밝아진다.
	for i in 3:
		var ry: float = -78.0 - 50.0 * float(i)
		var ra: float = clampf(k * 2.4 - float(i) * 0.6, 0.0, 1.0)
		Fx.shape(self, FxRecipes.K_GLOW, Vector2(0.0, ry + 3.0), Vector2(44.0, 17.0), Color(VIOLET.r, VIOLET.g, VIOLET.b, 0.80 * ra))
		draw_line(Vector2(-22.0, ry + 3.0), Vector2(22.0, ry + 3.0), Color(PALE.r, PALE.g, PALE.b, 0.75 * ra), 3.0)

const VIOLET: Color = Color(0.72, 0.42, 1.0)
const PALE: Color = Color(0.86, 0.66, 1.0)

# 방전: 가로 전기 여섯 줄이 데크 위 300px를 채운다(그린 곳이 곧 판정 사각). 밝기는 흔들리지 않고 꺾인 모양만 바뀐다.
func _draw_burst() -> void:
	var half: float = RECT_W * 0.5
	var top: float = FOOT_MARGIN - RECT_H
	var on: float = smoothstep(0.0, 0.05, t) * (1.0 - 0.75 * smoothstep(DISCHARGE_DUR - 0.10, DISCHARGE_DUR, t))
	draw_polygon(PackedVector2Array([Vector2(-half, top), Vector2(half, top), Vector2(half, 0.0), Vector2(-half, 0.0)]),
		PackedColorArray([Color(VIOLET.r, VIOLET.g, VIOLET.b, 0.05 * on), Color(VIOLET.r, VIOLET.g, VIOLET.b, 0.05 * on),
			Color(VIOLET.r, VIOLET.g, VIOLET.b, 0.20 * on), Color(VIOLET.r, VIOLET.g, VIOLET.b, 0.20 * on)]))
	for r in ARC_ROWS:
		var ly: float = FOOT_MARGIN - RECT_H * (float(r) + 0.5) / float(ARC_ROWS)
		var form: int = int(_vt * (8.0 + float(r % 3))) + r * 17
		var parts: int = 2 + r % 2
		var span: float = RECT_W / float(parts)
		for i in parts:
			Fx.bolt(self, Vector2(-half + span * float(i), ly + 5.0 * sin(float(r * 3 + i) * 2.1) * float(mini(i, 1))),
				Vector2(-half + span * float(i + 1), ly + 5.0 * sin(float(r * 3 + i + 1) * 2.1) * float(1 if i + 1 < parts else 0)),
				17.0, Color(PALE.r, PALE.g, PALE.b, (0.95 - 0.07 * float(r)) * on), form + i * 7)
	# 마스트에서 줄마다 전기가 뻗어 나오는 뿌리.
	for r in ARC_ROWS:
		var ly2: float = FOOT_MARGIN - RECT_H * (float(r) + 0.5) / float(ARC_ROWS)
		Fx.shape(self, FxRecipes.K_GLOW, Vector2(0.0, ly2), Vector2(42.0, 26.0), Color(VIOLET.r, VIOLET.g, VIOLET.b, 0.55 * on))
	# 윗 경계는 얇은 점선이다. 여기까지가 위험하다는 선이라 솔리드 띠로 보이면 안 된다.
	var dash := PackedVector2Array()
	var dx: float = -half
	while dx < half:
		dash.append(Vector2(dx, top))
		dash.append(Vector2(minf(dx + 12.0, half), top))
		dx += 22.0
	draw_multiline(dash, Color(PALE.r, PALE.g, PALE.b, 0.60 * on), 1.5)
	# 데크 윗면 접지선. 전기가 바닥에서 난다는 근거다.
	Fx.shape(self, FxRecipes.K_GLOW, Vector2(0.0, -2.0), Vector2(half * 1.12, 26.0), Color(VIOLET.r, VIOLET.g, VIOLET.b, 0.85 * on))
	draw_line(Vector2(-half, -1.5), Vector2(half, -1.5), Color(0.97, 0.88, 1.0, 0.90 * on), 3.0)
