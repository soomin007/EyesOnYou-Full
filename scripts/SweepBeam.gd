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

var _phase: String = "rest"         # rest | telegraph | sweep | dark(케이블이 끊겨 꺼져 있다)
var _t: float = 0.0
var hue: Color = COL_BEAM            # 빛의 색과 예고의 색. VEIL 이 이어받으면 둘 다 하늘빛이다
var warn: Color = COL_WARN
var ours: bool = false              # VEIL 이 훑는다. 요원은 다치지 않고, 빛이 지나간 경비는 눈이 부셔 잠깐 움직이지 못한다(CutScan)
var wide: bool = false              # 이어받고 처음 훑는 중인가. 화면의 왼쪽 끝에서부터 훨씬 빠르게 훑는다
var _beam_x: float = 0.0
var _dmg_cd: float = 0.0
var _pulse: float = 0.0
var _rail: Node2D = null
var _armed: bool = true             # false = 아직 점등 전(arm_x 대기) · 레일만 어둡게 보인다
var _lit: int = -1                  # 구운 레일과 스캐너의 밝기를 마지막으로 맞춘 상태. 아직이면 -1
var arm_x: float = 0.0
var near: bool = false
var gate_open: Array = []
var foot: float = INF               # 방의 바닥. 빛은 여기서 끝난다. 적지 않으면 y_bot 이다(맞는 구간은 y_bot 그대로다)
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
	foot = minf(foot, y_bot)
	_cast = Fx.canvas(self, _draw_cast, -4)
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
			SfxPlayer.play_at("beam_near", Vector2(x_start, (y_top + y_bot) * 0.5), -6.0)
		_redraw()
		return
	_dmg_cd -= delta
	_t += delta
	if ours:
		_glide(delta)
		_redraw()
		return
	match _phase:
		"rest":
			_from = _reach().x
			if _t >= rest_dur:
				_t = 0.0
				_phase = "telegraph"
				_beam_x = _from
				if near:
					SfxPlayer.play_at("beam_near", Vector2(_from, (y_top + y_bot) * 0.5), -2.0)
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
	_met = move_toward(_met, 1.0 if _stands_before() else 0.0, delta * 8.0)
	_redraw()

# ─── VEIL 이 이어받은 다음 ───

const OUR_V: float = 520.0           # 요원의 앞을 훑는 빠르기. 달리는 요원(240)보다 빨라서 앞장서 간다
const WIDE_V: float = 1500.0
const OUR_REST: float = 0.55

# 케이블이 끊겼다. 빛이 꺼지고 대차가 그 자리에 선다.
func halt() -> void:
	_stop = _head_x()
	_from = _stop
	_phase = "dark"
	_t = 0.0

# VEIL 이 쥔다. 대차가 화면 왼쪽 끝으로 물러났다가 단숨에 훑고, 그다음부터는 요원의 앞을 되풀이해 훑는다.
func take(c: Color) -> void:
	ours = true
	wide = true
	hue = c
	warn = c
	_stop = _head_x()
	_from = _reach().x
	_phase = "rest"
	_t = 0.0

func _glide(delta: float) -> void:
	var ends: Vector2 = _reach()
	if _phase == "sweep":
		_beam_x += (WIDE_V if wide else OUR_V) * delta
		if _beam_x >= ends.y:
			_stop = _beam_x
			_phase = "rest"
			_t = 0.0
			wide = false
		return
	var p: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	_from = ends.x if wide or p == null else clampf(p.global_position.x + 30.0, x_start, x_end)
	if _t >= OUR_REST and ends.y > _from + 200.0:
		_phase = "sweep"
		_beam_x = _from

# 요원이 숨지 않은 채로 빛이 지나는 대피 칸의 앞에 서 있고, 빛이 곧 닿거나 닿아 있는가.
func _stands_before() -> bool:
	var p: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	return p != null and not ours and not bool(p.get("hiding")) and absf(p.global_position.x - _beam_x) <= beam_half + 64.0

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
		"dark":
			return _stop
	return lerpf(_stop, _from, smoothstep(0.0, 1.0, _t / (OUR_REST if ours else rest_dur)))

func _redraw() -> void:
	queue_redraw()
	_cast.queue_redraw()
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
		p.call("take_hit", DMG, false, "스캔 빔")
	_dmg_cd = 0.35

# ─── 렌더 ──────────────────────────────────────────────────────
func _draw() -> void:
	if not _armed or _phase == "dark":
		return
	if _phase == "telegraph":
		_draw_telegraph()
	elif _phase == "sweep":
		_draw_beam()
	else:
		if _cart != null:
			Fx.shape(self, FxRecipes.K_CORE, Vector2(_head_x(), y_top + 18.5), Vector2(4.5, 4.0), Color(hue.r, hue.g, hue.b, 0.85))
		Fx.shape(self, FxRecipes.K_GLOW, Vector2(_head_x(), y_top + 18.0), Vector2(12.0, 12.0), Color(hue.r, hue.g, hue.b, 0.35))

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
		ci.draw_rect(Rect2(Vector2(float(ex) - 5.0, y_top + 8.0), Vector2(10.0, 4.0)), Color(warn.r, warn.g, warn.b, 0.8 * a))
	var hd: float = _head_x()
	ci.draw_rect(Rect2(Vector2(hd - 11.0, y_top - 2.0), Vector2(22.0, 4.0)), Color(0.42, 0.47, 0.54))
	ci.draw_polygon(PackedVector2Array([Vector2(hd - 17.0, y_top + 2.0), Vector2(hd + 17.0, y_top + 2.0), Vector2(hd + 13.0, y_top + 15.0), Vector2(hd - 13.0, y_top + 15.0)]),
		PackedColorArray([Color(0.31, 0.35, 0.41), Color(0.24, 0.27, 0.32), Color(0.10, 0.115, 0.14), Color(0.14, 0.16, 0.19)]))
	ci.draw_line(Vector2(hd - 17.0, y_top + 2.0), Vector2(hd + 17.0, y_top + 2.0), Color(0.60, 0.66, 0.74), 1.0)
	var lens: Color = Color(0.28, 0.22, 0.22)              # 꺼진 렌즈
	if _armed:
		lens = Color(0.60, 0.28, 0.25)                     # 대기 잔광
		if _phase == "sweep":
			lens = hue
		elif _phase == "telegraph":
			lens = warn
	ci.draw_rect(Rect2(Vector2(hd - 7.0, y_top + 14.0), Vector2(14.0, 4.0)), Color(0.07, 0.08, 0.10))
	ci.draw_circle(Vector2(hd, y_top + 18.0), 5.0, lens)

func _draw_telegraph() -> void:
	# 광선이 켜질 자리를 1px 점선으로 먼저 긋는다(예고는 가늘게, 광선은 굵게). 밝기는 오르기만 하고 깜빡이지 않는다.
	# 훑고 갈 쪽으로 번지는 주황 기운은 벽과 바닥에 맺힌다(_draw_cast).
	var k: float = clampf(_t / tele_dur, 0.0, 1.0)
	var top: float = y_top + 18.0
	var dash := PackedVector2Array()
	var y: float = top + 4.0
	while y < foot:
		dash.append(Vector2(_from, y))
		dash.append(Vector2(_from, minf(y + 8.0, foot)))
		y += 14.0
	draw_multiline(dash, Color(warn.r, warn.g, warn.b, 0.50 + 0.30 * k), 1.0)
	Fx.shape(self, FxRecipes.K_GLOW, Vector2(_from, top), Vector2.ONE * (20.0 + 26.0 * k), Color(warn.r, warn.g, warn.b, 0.45 + 0.50 * k))
	Fx.shape(self, FxRecipes.K_CORE, Vector2(_from, top), Vector2.ONE * (4.0 + 3.0 * k), Color(warn.r, warn.g, warn.b, 0.9))
	for i in 3:
		_chevron(_from + 16.0 + 13.0 * float(i), y_top + SIGN, Color(warn.r, warn.g, warn.b, clampf(k * 3.0 - float(i) * 0.7, 0.0, 1.0) * 0.85))

# 훑는 방향을 가리키는 꺾쇠.
func _chevron(x: float, y: float, col: Color) -> void:
	draw_polyline(PackedVector2Array([Vector2(x, y - 6.0), Vector2(x + 6.0, y), Vector2(x, y + 6.0)]), col, 3.25, true)

# 게임 면을 지나는 빛. 렌즈에서 나와 바닥에서 판정 폭(beam_half)이 되도록 조금 벌어지고, 양 끝에 가는 선을 세워 어디까지 위험한지 보인다.
# 대피 칸의 구멍 앞에서는 인방 아래로 거의 사라지고 가는 줄만 남는다. 빛이 맺힐 것이 없는 빈 데를 지나기 때문이다.
# 요원이 숨지 않고 그 앞에 서 있으면 맞으므로, 그때는 빛이 바닥까지 그대로 내려온다.
func _draw_beam() -> void:
	var top: float = y_top + 18.0   # 헤드 렌즈에서 광선이 나온다(실물 출처 일치)
	var tall: float = foot - top
	var breathe: float = 0.92 + 0.08 * sin(_pulse * 6.0)      # 초당 1회의 느린 숨. 예전 깜빡임(초당 4.8회)은 한도를 넘었다
	var lintel: float = foot - HOLE
	var b := Brush.new()
	for p in _pieces(_beam_x - beam_half, _beam_x + beam_half, _beam_x):
		var l: float = p[0]
		var r: float = p[1]
		var rows: Array = [[top, 0.46], [foot, 0.30]]
		if int(p[2]) == HOLLOW:
			rows = [[top, 0.46], [lintel - 6.0, 0.35], [lintel + FADE, 0.34 * _met], [foot, 0.30 * _met]]
		b.sheet(rows.map(func(e: Array) -> Array:
			var y: float = e[0]
			var a: float = float(e[1]) * breathe
			return [Vector2(_spread(l, y), y), Vector2(_spread(r, y), y), Color(hue, a * _weight(l)), Color(hue, a * _weight(r))]))
	b.lay(self)
	for side in [-1.0, 1.0]:
		var ex: float = _beam_x + float(side) * beam_half
		var hollow: bool = _face(ex - float(side)) == HOLLOW
		var at := PackedFloat32Array([top, lintel - 160.0, lintel - 6.0, lintel + FADE, foot])
		var low: float = lerpf(FAINT, 0.55, _met) if hollow else 0.55
		var on := PackedFloat32Array([0.0, 0.55, 0.55, low, low])
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		for i in at.size():
			pts.append(Vector2(_spread(ex, at[i]), at[i]))
			cols.append(Color(hue, on[i]))
		draw_polyline_colors(pts, cols, 1.5, true)
	var shut: bool = _face(_beam_x) == HOLLOW and _met < 1.0
	Fx.beam(self, Vector2(_beam_x, top), Vector2(_beam_x, lintel if shut else foot), Color(hue, breathe))
	if shut:
		Fx.beam(self, Vector2(_beam_x, lintel - 14.0), Vector2(_beam_x, foot), Color(hue, lerpf(FAINT, 1.0, _met) * breathe))
	Fx.shape(self, FxRecipes.K_GLOW, Vector2(_beam_x, foot), Vector2(beam_half * 1.9, 11.0), Color(hue, 0.75 * breathe))      # 빛이 떨어진 바닥
	# 빛줄기 속을 떠다니는 먼지.
	for i in 9:
		var my: float = top + tall * fposmod(float(i) * 0.377 + _pulse * 0.045 * float(1 + i % 3), 1.0)
		if shut and my > lintel and _met < 0.5:
			continue
		Fx.shape(self, FxRecipes.K_GLOW, Vector2(_beam_x + sin(float(i) * 2.4 + _pulse * 1.3) * beam_half * 0.8, my), Vector2(3.0, 3.0), Color(hue.lerp(Color.WHITE, 0.55), 0.9))
	Fx.shape(self, FxRecipes.K_GLOW, Vector2(_beam_x, top), Vector2(46.0, 40.0), Color(hue.r, hue.g, hue.b, 0.95))
	Fx.shape(self, FxRecipes.K_CORE, Vector2(_beam_x, top), Vector2(8.0, 8.0), hue)
	for i in 2:
		_chevron(_beam_x + beam_half + 7.0 + 11.0 * float(i), y_top + SIGN, Color(hue.r, hue.g, hue.b, 0.90 - 0.35 * float(i)))

# ─── 빛이 맺히는 면 ─────────────────────────────────────────────
# 빛은 레일에서 뒷벽까지 세로로 선 얇은 막이다. 게임 면에서는 요원을 스쳐 지나가고, 그 뒤에서는 벽과 벽기둥과 바닥에 줄로 맺힌다.
# 대피 칸은 벽기둥에 파인 구멍이라 빛이 그 앞을 지나갈 뿐 속에는 들지 않는다. 그래서 구멍에는 아무것도 맺히지 않고 문턱에서 끊긴다.
# 수는 감시 회랑의 방 파일(tools/bake/rooms/scanner_sweep_0.gd 의 BACK, CROWN, _block, EDGE)과 같다. 빛을 켜고 다니는 방은 그곳뿐이다.
const WALL: float = 212.0            # 뒷벽의 깊이
const PIER: float = 15.0             # 대피 칸을 품은 벽기둥의 앞면
const PIER_TALL: float = 300.0       # 벽기둥의 키
const PIER_SIDE: Array[float] = [24.0, 30.0, 26.0, 34.0, 24.0, 28.0]      # 구멍 옆에 남은 벽기둥의 폭. 칸의 차례대로 돌아간다
const HOLE: float = 149.0            # 구멍의 키
const BRINK: float = 9.0             # 바닥이 게임 면보다 앞으로 나온 길이
const FADE: float = 26.0             # 구멍에 들어서며 빛이 스러지는 길이
const FAINT: float = 0.20            # 구멍 앞을 지나는 가는 줄의 밝기
const SIGN: float = 140.0            # 훑는 쪽을 가리키는 꺾쇠의 자리(레일에서). 화면 위쪽 두 구석의 정보 칸보다 아래이다. 폰에서는 칸이 더 크다
enum { BARE, PILLAR, HOLLOW }        # 빛이 닿는 것: 뒷벽, 벽기둥의 앞면, 대피 칸의 구멍

var _cast: Node2D = null             # 벽과 바닥에 맺힌 빛. 인물의 뒤에 그린다
var _met: float = 0.0                # 숨지 않은 요원에게 빛이 닿은 정도(0~1). 닿기 조금 앞에서 오르기 시작한다

# 세모를 모았다가 한 번에 그린다. 색이 다른 네모를 줄줄이 이어 붙일 때 쓴다.
class Brush:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()

	# 위에서 아래로 이어지는 띠. 한 줄은 [왼쪽 점, 오른쪽 점, 왼쪽 색, 오른쪽 색]이다.
	func sheet(rows: Array) -> void:
		for i in rows.size():
			var e: Array = rows[i]
			var k: int = pts.size()
			pts.append_array([e[0], e[1]])
			cols.append_array([e[2], e[3]])
			if i > 0:
				idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])

	func lay(ci: CanvasItem) -> void:
		if not idx.is_empty():
			RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, cols)

# 이 자리에서 빛이 무엇에 닿는가.
func _face(x: float) -> int:
	for i in safe_bands.size():
		var off: float = absf(x - float(safe_bands[i])) - safe_half - 2.0
		if off < 0.0:
			return HOLLOW
		if off < PIER_SIDE[i % PIER_SIDE.size()]:
			return PILLAR
	return BARE

# a 와 b 사이를 벽기둥과 구멍의 모서리와 mid 에서 자른다. 조각은 [왼쪽, 오른쪽, 닿는 것]이다.
func _pieces(a: float, b: float, mid: float) -> Array:
	var cuts: Array[float] = [a, b]
	if mid > a and mid < b:
		cuts.append(mid)
	for i in safe_bands.size():
		for e: float in [safe_half + 2.0, safe_half + 2.0 + PIER_SIDE[i % PIER_SIDE.size()]]:
			for s: float in [-e, e]:
				var x: float = float(safe_bands[i]) + s
				if x > a and x < b:
					cuts.append(x)
	cuts.sort()
	var out: Array = []
	for i in cuts.size() - 1:
		if cuts[i + 1] - cuts[i] > 0.01:
			out.append([cuts[i], cuts[i + 1], _face((cuts[i] + cuts[i + 1]) * 0.5)])
	return out

# 바닥에서 x 에 떨어지는 빛이 높이 y 에서 있는 자리. 렌즈의 너비에서 시작해 바닥에서 제 폭이 된다.
func _spread(x: float, y: float) -> float:
	var top: float = y_top + 18.0
	return _beam_x + (x - _beam_x) * lerpf(11.0 / beam_half, 1.0, (y - top) / (foot - top))

# 빛의 가운데가 밝고 가장자리가 옅다.
func _weight(x: float) -> float:
	return lerpf(1.0, 0.36, clampf(absf(x - _beam_x) / beam_half, 0.0, 1.0))

func _draw_cast(ci: Node2D) -> void:
	if not _armed or BakedRoom.live == null:
		return
	var from: Vector2 = Depth.eye(self)
	if _phase == "sweep":
		_throw(ci, from, _beam_x - beam_half, _beam_x + beam_half, _beam_x, hue, _weight, 0.34, _spread)
		_throw_line(ci, from)
	elif _phase == "telegraph":
		var k: float = clampf(_t / tele_dur, 0.0, 1.0)
		var wide: float = 40.0 + 50.0 * k
		var rise: float = 16.0
		_throw(ci, from, _from, _from + wide, _from + rise, warn, func(x: float) -> float: return minf((x - _from) / rise, (_from + wide - x) / (wide - rise)), 0.10 + 0.24 * k,
			func(x: float, _y: float) -> float: return x)

# 벽기둥의 윗면 너머로 보이기 시작하는 뒷벽의 높이
func _over(x: float, from: Vector2) -> float:
	return (Depth.seen(Vector2(x, foot - PIER_TALL), PIER, from).y - from.y * Depth.pull(WALL)) / (1.0 - Depth.pull(WALL))

# x 에 선 빛이 뒷벽에 맺힌 자리는 화면 가운데 쪽으로 당겨져 보인다. 그 자리가 이 가로 구간을 벗어나면 옆에 선 벽기둥에 가린다.
func _gap(x: float, from: Vector2) -> Vector2:
	var out := Vector2(-INF, INF)
	for i in safe_bands.size():
		var at: float = float(safe_bands[i])
		var side: float = safe_half + 2.0 + PIER_SIDE[i % PIER_SIDE.size()]
		if at > x:
			out.y = minf(out.y, Depth.seen(Vector2(at - side, foot), PIER, from).x)
		else:
			out.x = maxf(out.x, Depth.seen(Vector2(at + side, foot), PIER, from).x)
	return out

# a 에서 b 까지의 빛을 벽과 벽기둥과 바닥에 맺는다. on 은 자리마다의 세기, gain 은 전체의 세기, at 은 바닥에서 x 에 떨어지는 빛이 높이 y 에서 있는 자리다.
func _throw(ci: CanvasItem, from: Vector2, a: float, b: float, mid: float, col: Color, on: Callable, gain: float, at: Callable) -> void:
	var brush := Brush.new()
	var crown: float = foot - PIER_TALL
	for p in _pieces(a, b, mid):
		var l: float = p[0]
		var r: float = p[1]
		var what: int = p[2]
		var gap: Vector2 = _gap((l + r) * 0.5, from)
		var row := func(y: float, back: float, k: float, hides: bool) -> Array:
			var p0: Vector2 = Depth.seen(Vector2(at.call(l, y), y), back, from)
			var p1: Vector2 = Depth.seen(Vector2(at.call(r, y), y), back, from)
			if hides:
				p0.x = clampf(p0.x, gap.x, gap.y)
				p1.x = clampf(p1.x, gap.x, gap.y)
			return [p0, p1, Color(col, gain * k * float(on.call(l))), Color(col, gain * k * float(on.call(r)))]
		# 벽기둥 위로 보이는 뒷벽. 기둥 앞의 빛은 뒷벽에 거의 닿지 않으므로 옅게 둔다. 또렷하면 옆에 빛이 하나 더 있는 것으로 보인다
		var over: float = _over(l, from)
		var thin: float = 0.64 if what == BARE else 0.20
		var dim: float = thin * clampf((over - y_top - 34.0) / 166.0, 0.0, 1.0)
		brush.sheet([row.call(y_top + 34.0, WALL, 0.0, false), row.call(over, WALL, dim, false)])
		match what:
			BARE:
				brush.sheet([row.call(over, WALL, dim, true), row.call(maxf(over, y_top + 200.0), WALL, thin, true), row.call(foot, WALL, thin, true)])
				brush.sheet([WALL, 150.0, 90.0, 45.0, PIER].map(func(z: float) -> Array: return row.call(foot, z, lerpf(1.7, 0.9, z / WALL), true)))
				brush.sheet([row.call(foot, PIER, 1.65, false), row.call(foot, -BRINK, 1.7, false)])
			PILLAR:
				brush.sheet([row.call(crown, PIER, 1.0, false), row.call(foot, PIER, 1.0, false)])
				brush.sheet([row.call(foot, PIER, 1.7, false), row.call(foot, -BRINK, 1.7, false)])
			HOLLOW:
				brush.sheet([row.call(crown, PIER, 1.0, false), row.call(foot - HOLE, PIER, 1.0, false)])
				brush.sheet([row.call(foot, 0.0, 1.7, false), row.call(foot, -BRINK, 1.7, false)])
	brush.lay(ci)

# 게임 면에서 뒷벽까지 펼쳐진 막과, 막의 한가운데가 벽과 바닥에 맺힌 밝은 줄.
func _throw_line(ci: CanvasItem, from: Vector2) -> void:
	var bare: bool = _face(_beam_x) == BARE
	var hi: Vector2 = Depth.seen(Vector2(_beam_x, y_top + 34.0), WALL, from)
	var turn: Vector2 = Depth.seen(Vector2(_beam_x, _over(_beam_x, from)), WALL, from)
	var haze := Brush.new()
	if not bare:      # 벽기둥 위로 넘겨다보이는 몫. 기둥의 윗면에서 네모로 잘려 보이지 않게 내려가며 스러진다
		haze.sheet([[Vector2(_beam_x, y_top + 18.0), hi, Color(hue, 0.22), Color(hue, 0.05)], [Vector2(_beam_x, turn.y), turn, Color(hue, 0.04), Color(hue, 0.0)]])
		haze.lay(ci)
		return
	var lo: Vector2 = Depth.seen(Vector2(_beam_x, foot), WALL, from)
	var gap: Vector2 = _gap(_beam_x, from)
	var shown: float = 1.0                # 막이 벽기둥에 가리기 전까지 보이는 몫. 1 이면 뒷벽까지 다 보인다
	if lo.x < gap.x or lo.x > gap.y:
		shown = clampf(((gap.x if lo.x < gap.x else gap.y) - _beam_x) / (lo.x - _beam_x), 0.0, 1.0)
	haze.sheet([[Vector2(_beam_x, y_top + 18.0), hi, Color(hue, 0.30), Color(hue, 0.06)], [Vector2(_beam_x, turn.y), turn, Color(hue, 0.28), Color(hue, 0.12)]])
	haze.sheet([[Vector2(_beam_x, turn.y), Vector2(_beam_x, turn.y).lerp(turn, shown), Color(hue, 0.28), Color(hue, lerpf(0.28, 0.12, shown))],
		[Vector2(_beam_x, foot), Vector2(_beam_x, foot).lerp(lo, shown), Color(hue, 0.26), Color(hue, lerpf(0.26, 0.17, shown))]])
	haze.lay(ci)
	ci.draw_polyline_colors(PackedVector2Array([hi, turn]), PackedColorArray([Color(hue, 0.0), Color(hue, 0.42)]), 1.6, true)
	if shown == 1.0:
		ci.draw_polyline_colors(PackedVector2Array([turn, lo]), PackedColorArray([Color(hue, 0.42), Color(hue, 0.55)]), 1.6, true)
	ci.draw_line(Vector2(_beam_x, foot).lerp(lo, shown), Depth.seen(Vector2(_beam_x, foot), -BRINK, from), Color(hue, 0.9), 2.2, true)
