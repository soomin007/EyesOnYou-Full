class_name SweepBeam
extends Node2D

# 감시 스위프(리듬) 기믹 · 수직 스캔 빔이 통로를 왼→오로 주기적으로 훑는다. 빔이 지날 때 차폐
# 사각(cover niche) 안에 있으면 스캔을 피하고, 노출되면 피해. rest(빔 없음) → telegraph(왼쪽 경고)
# → sweep(훑기) → rest 를 반복 = 예측 가능한 리듬.
#
# 손맛: 빔이 오면 가까운 니치로 대피(멈춤), 빔이 지나가면 다음 니치로 달린다(이동). stop-and-go.
# ChaseHazard(멈추면 죽음, 계속 달려)와 정반대의 절제 리듬.
#
# 세이프 판정: 니치 x밴드 안이면 스캔 사각. 추가로 피해는 빔의 y구간 안에서만 · 빔이 그려지는
# 범위 밖(레일 위·구덩이 아래)까지 맞는 유령 판정 금지(화면=판정 일치, 2026-08-22).
# 피해는 Player.take_hit이 invuln(연타 묶기)·hit 카운트를 자체 처리하므로 호출만 한다(+짧은 자체 cd).
#
# 실물 출처(2026-08-22 사용자 "스캔 빔은 뭔데"): 천장 레일 + 이동식 스캐너 헤드를 함께 그린다 ·
# 빔은 레일에 매달린 수색등이 쏘는 광선이고, 레일 길이가 곧 수색 구간(어디까지 오는지 보인다).
#
# 사용: MapData 맵 "sweep_beam" = {x_start, x_end, y_top, y_bot, speed, rest, telegraph, beam_half,
#       arm_x?(이 x를 지나면 불이 켜지고 움직인다. 서사 비트용. 없으면 곧바로 움직인다),
#       near?(true면 방 전체가 아니라 요원의 화면 둘레만 훑는다),
#       gate_open?([x0, x1] 빔이 지나는 동안만 열리는 관문의 구간. 훑기가 그 안에서 멈추지 않는다)}
#       + "cover_niches" = [x, ...](세이프 밴드 중심), "niche_half"(선택).

const DMG: int = 2                                 # 노출 피해(즉사 아님 · 리듬 학습 여지)
const COL_BEAM: Color = Color(0.98, 0.32, 0.26)    # 위험 적색 스캔 광선
const COL_WARN: Color = Color(0.98, 0.58, 0.25)    # telegraph 경고 주황
# near: 화면 왼쪽 끝에서 LEAD만큼 밖에서 켜지고, 오른쪽 끝을 TRAIL만큼 지나면 꺼진다. 예고의 주황 기운(90px)과
# 광선의 번짐(46px)이 화면에 걸치지 않는 가장 짧은 거리다. 멀리서 켤수록 앞으로 걷는 요원을 따라잡는 데 오래 걸려 만나는 횟수가 준다.
# 소리가 나고 요원에게 닿기까지 서 있을 때 2.6초가 있다.
const LEAD: float = 100.0
const TRAIL: float = 60.0

var x_start: float = 0.0
var x_end: float = 4000.0
var y_top: float = -120.0
var y_bot: float = 640.0
var speed: float = 380.0
var rest_dur: float = 1.8
var tele_dur: float = 0.7
var beam_half: float = 24.0
var safe_bands: Array = []          # 니치 중심 x들(세이프 밴드)
var safe_half: float = 90.0

var _phase: String = "rest"         # rest | telegraph | sweep
var _t: float = 0.0
var _beam_x: float = 0.0
var _dmg_cd: float = 0.0
var _pulse: float = 0.0
var _rail: Node2D = null
var _armed: bool = true             # false = 아직 점등 전(arm_x 대기) · 레일만 어둡게 보인다
var _lit: int = -1                  # 구운 레일과 스캐너의 밝기를 마지막으로 맞춘 상태. 아직이면 -1
var arm_x: float = 0.0
var near: bool = false
var gate_open: Array = []
var _from: float = 0.0              # 이번 훑기가 시작하는 자리
var _stop: float = 0.0              # 지난 훑기가 멈춘 자리

func setup(cfg: Dictionary, niches: Array, s_half: float) -> void:
	x_start = float(cfg.get("x_start", 0.0))
	x_end = float(cfg.get("x_end", 4000.0))
	y_top = float(cfg.get("y_top", -120.0))
	y_bot = float(cfg.get("y_bot", 640.0))
	speed = maxf(float(cfg.get("speed", 380.0)), 40.0)
	rest_dur = maxf(float(cfg.get("rest", 1.8)), 0.2)
	tele_dur = maxf(float(cfg.get("telegraph", 0.7)), 0.1)
	beam_half = maxf(float(cfg.get("beam_half", 24.0)), 6.0)
	_armed = not cfg.has("arm_x")
	arm_x = float(cfg.get("arm_x", 0.0))
	near = bool(cfg.get("near", false))
	gate_open = cfg.get("gate_open", [])
	_from = x_start
	_stop = x_start
	safe_bands = niches.duplicate()
	safe_half = maxf(s_half, 20.0)
	_beam_x = x_start
	z_index = 3                     # 플레이어(0) 위 · 위협 가시(반투명 글로우 + 얇은 코어)
	position = Vector2.ZERO         # 로컬=월드(빔 x는 _draw에서 직접 그림, DefenseCore 방식)
	material = Fx.material()        # 광선은 빛이라 더하기 재질로 그린다. 레일과 헤드는 보통 재질의 자식이 맡는다
	_rail = Node2D.new()
	_rail.show_behind_parent = true
	_rail.draw.connect(_draw_rail.bind(_rail))
	add_child(_rail)
	_dress()

const SPAN: float = 560.0            # 구운 레일 한 벌의 길이. 긴 레일은 여러 벌로 나눠 저마다 제자리의 빛을 받는다
var _cart: BakedProp = null          # 3D 로 구운 스캐너(TexLook). 없으면 _draw_rail 이 예전 그림을 그린다
var _track: Array[BakedProp] = []

# 구운 레일과 스캐너. 레일은 140px 도막을 덧판으로 이었고 280px 마다 천장에 걸린다.
func _dress() -> void:
	var run: float = x_end - x_start
	var x: float = 0.0
	while x < run:
		var n: int = mini(int(SPAN / 140.0), ceili((run - x) / 140.0))
		var first: bool = x == 0.0
		var last: bool = x + SPAN >= run
		var left: float = run - x                                  # 이 벌의 시작에서 레일 끝까지
		var part: BakedProp = BakedProp.make("gear", "rail %d %s %d" % [n, first, roundi(left) if last else 0], func(p: MachinePainter) -> void:
			for i in n:
				var at: float = minf(70.0 + 140.0 * float(i), left - 70.0)          # 마지막 도막은 레일 끝에 맞춰 앞 도막에 겹친다
				p.put("rail", 0, Vector2(at, 0.0), -4.0 - 0.1 * float(i))
			for i in n + (1 if last else 0):
				var at: float = minf(140.0 * float(i), left)
				if at < left - 24.0 or left - at < 1.0:
					p.put("hanger" if i % 2 == 0 else "splice", 0, Vector2(at, 0.0), -3.0)
			if first:
				p.put("stop", 0, Vector2.ZERO, 0.0)
			if last:
				p.put("stop", 0, Vector2(left, 0.0), 0.0), 30.0, Rect2(-16.0, -36.0, SPAN + 32.0, 60.0))
		if part == null:
			return
		part.middle = 0.0
		part.position = Vector2(x_start + x, y_top)
		part.show_behind_parent = true
		add_child(part)
		_track.append(part)
		x += SPAN
	_cart = BakedProp.make("gear", "trolley", func(p: MachinePainter) -> void: p.put("trolley", 0, Vector2.ZERO, 2.0, 0.0, true), 30.0, Rect2(-24.0, -14.0, 48.0, 44.0))
	_cart.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF         # 광선은 물리 걸음마다 그려지므로 몸도 같이 움직인다
	_cart.show_behind_parent = true
	add_child(_cart)
	_rail.visible = false
	_redraw()

func _physics_process(delta: float) -> void:
	if not is_inside_tree():
		return
	_pulse += delta
	if not _armed:
		# 점등 대기 · 플레이어가 arm_x를 지나면 수색등 기동(은닉 "밀고" 비트가 화면에서 시작되는 순간).
		var pw: Node = get_tree().get_first_node_in_group("player")
		if pw is Node2D and (pw as Node2D).global_position.x >= arm_x:
			_armed = true
			_phase = "telegraph"
			_t = 0.0
			_beam_x = x_start
			SfxPlayer.play_at("enemy_sniper_charge", Vector2(x_start, (y_top + y_bot) * 0.5), -6.0, 1.0, "beam_near")
		_redraw()
		return
	_dmg_cd -= delta
	_t += delta
	match _phase:
		"rest":
			_from = _reach().x
			if _t >= rest_dur:
				_t = 0.0
				_phase = "telegraph"
				_beam_x = _from
				if near:
					SfxPlayer.play_at("enemy_sniper_charge", Vector2(_from, (y_top + y_bot) * 0.5), -2.0, 1.0, "beam_near")
		"telegraph":
			if _t >= tele_dur:
				_t = 0.0
				_phase = "sweep"
				_beam_x = _from
		"sweep":
			_beam_x += speed * delta
			if _beam_x >= _reach().y:
				_stop = _beam_x
				_beam_x = x_end
				_t = 0.0
				_phase = "rest"
			else:
				_check_hit()
	_redraw()

# 훑기를 시작할 자리와 끝낼 자리. 긴 방을 처음부터 끝까지 훑으면 한 바퀴에 19초가 걸려 요원은 빔을 한두 번밖에 만나지 못했다.
# near 방에서는 화면 밖에서 켜지고, 화면 밖으로 나가면 꺼진다. 화면 폭은 기기마다 달라(20:9 폰은 1600) 카메라에서 잰다.
func _reach() -> Vector2:
	var cam: Camera2D = get_viewport().get_camera_2d() if near else null
	if cam == null:
		return Vector2(x_start, x_end)
	var half: float = get_viewport_rect().size.x * 0.5 / cam.zoom.x
	var mid: float = cam.get_screen_center_position().x
	var to: float = mid + half + TRAIL
	# 관문이 열려 있을 구간 안에서 꺼지면 문이 일찍 닫힌다. 관문에 닿은 빔은 그 구간을 끝까지 지나간다.
	if gate_open.size() == 2 and to > float(gate_open[0]):
		to = maxf(to, float(gate_open[1]))
	return Vector2(clampf(mid - half - LEAD, x_start, x_end), clampf(to, x_start, x_end))

# 스캐너 헤드의 자리. 쉬는 동안에는 불을 끄고 레일을 따라 다음에 시작할 자리로 되돌아간다.
func _head_x() -> float:
	match _phase:
		"sweep":
			return _beam_x
		"telegraph":
			return _from
	return lerpf(_stop, _from, smoothstep(0.0, 1.0, _t / rest_dur))

func _redraw() -> void:
	queue_redraw()
	if _cart != null:
		_cart.position = Vector2(_head_x(), y_top)
		if _lit != int(_armed):
			_lit = int(_armed)
			for part in _track:
				part.dim(0.85 if _armed else 0.45)              # 불이 켜지기 전에는 레일과 스캐너가 어둡게 가라앉아 있다
			_cart.dim(0.80 if _armed else 0.45)
	elif _rail != null:
		_rail.queue_redraw()

func _check_hit() -> void:
	if _dmg_cd > 0.0:
		return
	var p: Node = get_tree().get_first_node_in_group("player")
	if p == null or not (p is Node2D):
		return
	var px: float = (p as Node2D).global_position.x
	if absf(px - _beam_x) > beam_half:
		return                      # 빔이 아직 플레이어를 안 덮음
	# 빔이 그려지는 y구간 밖이면 안 맞는다 · 화면과 판정 일치(레일 위·범위 밖 유령 판정 금지).
	var py: float = (p as Node2D).global_position.y
	if py < y_top - 24.0 or py > y_bot + 24.0:
		return
	# 대피 칸 세이프(2026-08-22 능동 숨기로 개정) · 칸 x밴드 안 + 숨기(▼ 홀드)여야 안 걸린다.
	# 칸 앞에 서 있기만 하면 걸린다(빛은 칸 앞을 지나간다) · "들어가서 숨는다"가 판정 그대로.
	if bool(p.get("hiding")):
		for band in safe_bands:
			if absf(px - float(band)) <= safe_half:
				return
	if p.has_method("take_hit"):
		p.call("take_hit", DMG)
	_dmg_cd = 0.35

# ─── 렌더 ──────────────────────────────────────────────────────
func _draw() -> void:
	if not _armed:
		return
	if _phase == "telegraph":
		_draw_telegraph()
	elif _phase == "sweep":
		_draw_beam()
	else:
		if _cart != null:
			Fx.shape(self, FxRecipes.K_CORE, Vector2(_head_x(), y_top + 18.5), Vector2(4.5, 4.0), Color(COL_BEAM.r, COL_BEAM.g, COL_BEAM.b, 0.85))
		Fx.shape(self, FxRecipes.K_GLOW, Vector2(_head_x(), y_top + 18.0), Vector2(12.0, 12.0), Color(COL_BEAM.r, COL_BEAM.g, COL_BEAM.b, 0.35))

# 천장 레일 + 스캐너 헤드 · 빔의 실물 출처. 레일 길이 = 수색 구간(광선이 어디서 시작해
# 어디서 멈추는지 화면으로 보인다). 미기동(점등 전)엔 레일과 꺼진 렌즈만 어둡게.
func _draw_rail(ci: CanvasItem) -> void:
	var a: float = 0.95 if _armed else 0.5
	var run: float = x_end - x_start
	ci.draw_rect(Rect2(Vector2(x_start - 4.0, y_top - 7.0), Vector2(run + 8.0, 3.0)), Color(0.26, 0.295, 0.345, a))
	ci.draw_rect(Rect2(Vector2(x_start - 4.0, y_top - 4.0), Vector2(run + 8.0, 4.0)), Color(0.105, 0.12, 0.145, a))
	ci.draw_rect(Rect2(Vector2(x_start - 4.0, y_top), Vector2(run + 8.0, 1.5)), Color(0.52, 0.58, 0.66, a))
	# 고정 행어(레일을 천장에 거는 브래킷) · 시설물 질감.
	var hx: float = x_start
	while hx <= x_end + 1.0:
		ci.draw_rect(Rect2(Vector2(hx - 2.0, y_top - 26.0), Vector2(4.0, 20.0)), Color(0.20, 0.225, 0.265, a))
		ci.draw_rect(Rect2(Vector2(hx - 7.0, y_top - 9.0), Vector2(14.0, 4.0)), Color(0.36, 0.40, 0.46, a))
		hx += 280.0
	# 양끝 스토퍼. 수색 구간이 여기서 끝난다는 물리적 신호다.
	for ex in [x_start, x_end]:
		ci.draw_rect(Rect2(Vector2(float(ex) - 5.0, y_top - 10.0), Vector2(10.0, 22.0)), Color(0.30, 0.335, 0.39, a))
		ci.draw_rect(Rect2(Vector2(float(ex) - 5.0, y_top + 8.0), Vector2(10.0, 4.0)), Color(COL_WARN.r, COL_WARN.g, COL_WARN.b, 0.8 * a))
	var hd: float = _head_x()
	ci.draw_rect(Rect2(Vector2(hd - 11.0, y_top - 2.0), Vector2(22.0, 4.0)), Color(0.42, 0.47, 0.54))
	ci.draw_polygon(PackedVector2Array([Vector2(hd - 17.0, y_top + 2.0), Vector2(hd + 17.0, y_top + 2.0), Vector2(hd + 13.0, y_top + 15.0), Vector2(hd - 13.0, y_top + 15.0)]),
		PackedColorArray([Color(0.31, 0.35, 0.41), Color(0.24, 0.27, 0.32), Color(0.10, 0.115, 0.14), Color(0.14, 0.16, 0.19)]))
	ci.draw_line(Vector2(hd - 17.0, y_top + 2.0), Vector2(hd + 17.0, y_top + 2.0), Color(0.60, 0.66, 0.74), 1.0)
	var lens: Color = Color(0.28, 0.22, 0.22)              # 꺼진 렌즈
	if _armed:
		lens = Color(0.60, 0.28, 0.25)                     # 대기 잔광
		if _phase == "sweep":
			lens = COL_BEAM
		elif _phase == "telegraph":
			lens = COL_WARN
	ci.draw_rect(Rect2(Vector2(hd - 7.0, y_top + 14.0), Vector2(14.0, 4.0)), Color(0.07, 0.08, 0.10))
	ci.draw_circle(Vector2(hd, y_top + 18.0), 5.0, lens)

func _draw_telegraph() -> void:
	# 광선이 켜질 자리를 1px 점선으로 먼저 긋는다(예고는 가늘게, 광선은 굵게). 밝기는 오르기만 하고 깜빡이지 않는다.
	var k: float = clampf(_t / tele_dur, 0.0, 1.0)
	var top: float = y_top + 18.0
	var dash := PackedVector2Array()
	var y: float = top + 4.0
	while y < y_bot:
		dash.append(Vector2(_from, y))
		dash.append(Vector2(_from, minf(y + 8.0, y_bot)))
		y += 14.0
	draw_multiline(dash, Color(COL_WARN.r, COL_WARN.g, COL_WARN.b, 0.50 + 0.30 * k), 1.0)
	# 훑고 갈 쪽으로 번지는 주황 기운.
	var wide: float = 40.0 + 50.0 * k
	var warm := Color(COL_WARN.r, COL_WARN.g, COL_WARN.b, 0.10 + 0.24 * k)
	var clear := Color(COL_WARN.r, COL_WARN.g, COL_WARN.b, 0.0)
	draw_polygon(PackedVector2Array([Vector2(_from, top), Vector2(_from + wide, top), Vector2(_from + wide, y_bot), Vector2(_from, y_bot)]),
		PackedColorArray([warm, clear, clear, warm]))
	Fx.shape(self, FxRecipes.K_GLOW, Vector2(_from, top), Vector2.ONE * (20.0 + 26.0 * k), Color(COL_WARN.r, COL_WARN.g, COL_WARN.b, 0.45 + 0.50 * k))
	Fx.shape(self, FxRecipes.K_CORE, Vector2(_from, top), Vector2.ONE * (4.0 + 3.0 * k), Color(COL_WARN.r, COL_WARN.g, COL_WARN.b, 0.9))
	for i in 3:
		_chevron(_from + 16.0 + 13.0 * float(i), top + 26.0, Color(COL_WARN.r, COL_WARN.g, COL_WARN.b, clampf(k * 3.0 - float(i) * 0.7, 0.0, 1.0) * 0.85))

# 훑는 방향을 가리키는 꺾쇠.
func _chevron(x: float, y: float, col: Color) -> void:
	draw_polyline(PackedVector2Array([Vector2(x, y - 6.0), Vector2(x + 6.0, y), Vector2(x, y + 6.0)]), col, 3.25, true)

func _draw_beam() -> void:
	var top: float = y_top + 18.0   # 헤드 렌즈에서 광선이 나온다(실물 출처 일치)
	var tall: float = y_bot - top
	var breathe: float = 0.92 + 0.08 * sin(_pulse * 6.0)      # 초당 1회의 느린 숨. 예전 깜빡임(초당 4.8회)은 한도를 넘었다
	# 빛 장막의 폭이 판정 폭(beam_half)이다. 양 끝에 가는 선을 세워 어디까지 위험한지 분명히 보인다.
	var mid := Color(COL_BEAM.r, COL_BEAM.g, COL_BEAM.b, 0.38 * breathe)
	var rim := Color(COL_BEAM.r, COL_BEAM.g, COL_BEAM.b, 0.13)
	for side in [-1.0, 1.0]:
		var ex: float = _beam_x + float(side) * beam_half
		draw_polygon(PackedVector2Array([Vector2(_beam_x, top), Vector2(ex, top), Vector2(ex, y_bot), Vector2(_beam_x, y_bot)]),
			PackedColorArray([mid, rim, rim, mid]))
		draw_line(Vector2(ex, top), Vector2(ex, y_bot), Color(COL_BEAM.r, COL_BEAM.g, COL_BEAM.b, 0.55), 1.0)
	Fx.beam(self, Vector2(_beam_x, top), Vector2(_beam_x, y_bot), Color(COL_BEAM.r, COL_BEAM.g, COL_BEAM.b, breathe))
	# 빛줄기 속을 떠다니는 먼지.
	for i in 9:
		var my: float = top + tall * fposmod(float(i) * 0.377 + _pulse * 0.045 * float(1 + i % 3), 1.0)
		Fx.shape(self, FxRecipes.K_GLOW, Vector2(_beam_x + sin(float(i) * 2.4 + _pulse * 1.3) * beam_half * 0.8, my), Vector2(3.0, 3.0), Color(1.0, 0.72, 0.62, 0.9))
	Fx.shape(self, FxRecipes.K_GLOW, Vector2(_beam_x, top), Vector2(46.0, 40.0), Color(COL_BEAM.r, COL_BEAM.g, COL_BEAM.b, 0.95))
	Fx.shape(self, FxRecipes.K_CORE, Vector2(_beam_x, top), Vector2(8.0, 8.0), COL_BEAM)
	for i in 2:
		_chevron(_beam_x + beam_half + 7.0 + 11.0 * float(i), top + 26.0, Color(COL_BEAM.r, COL_BEAM.g, COL_BEAM.b, 0.90 - 0.35 * float(i)))
