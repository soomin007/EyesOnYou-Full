class_name WaterLevel
extends Node2D

# 하수도 시그니처 해저드 · 수위 변화(map_identity_rework §5 "하수도 = 수위 변화", 2026-08-17).
# 정체성: 옛 배수로의 펌프가 아직 살아 있어 오수가 주기적으로 차오른다. 수면 아래 완전히
# 잠기면 부식 피해 틱 · 높은 발판/상층으로 대피하는 수직 stop-and-go 리듬(빔 니치의 수평
# 리듬·열차의 순간 회피와 다른 "느린 호흡" 문법).
# 공정성: 수면 상승 자체가 긴 텔레그래프(2초+ 눈에 보이는 상승) + 상승 시작 배수음.
# 잠긴 채 강행 돌파도 선택지(피해 감수 = 리스크 교환). 광과민 기준 준수(점멸 없음,
# 수면 물결은 완만한 사인 1개).
#
# 사용: MapData "water_level" = {low_y, high_y, rise?, hold_high?, fall?, hold_low?,
#   dmg?, dmg_interval?, start_delay?}. y는 월드 좌표(작을수록 높음). low_y를 바닥 아래로
#   두면 물이 완전히 빠진 상태가 존재한다.

enum S { LOW, RISING, HIGH, FALLING }

var low_y: float = 800.0
var high_y: float = 500.0
var rise_dur: float = 2.4
var hold_high: float = 4.0
var fall_dur: float = 2.0
var hold_low: float = 6.0
var dmg: int = 1
var dmg_interval: float = 1.6
var world_w: float = 2200.0
var world_h: float = 720.0
var ground_y: float = 100000.0   # 지면 y · 수면이 이 아래면 렌더 생략(배수 상태 바닥 관통 방지)

var surface_y: float = 800.0
var _state: int = S.LOW
var _t: float = 0.0
var _sub_t: float = -1.0        # 잠수 경과(-1 = 물 밖) · 유예 0.9s 후 dmg_interval마다 틱
var _wave_t: float = 0.0
var _player_pos: Vector2 = Vector2.ZERO   # 잠수 표시(게이지·거품)용 · _check_player가 갱신

func setup(cfg: Dictionary, w: float, h: float, g_y: float = 100000.0) -> void:
	ground_y = g_y
	low_y = float(cfg.get("low_y", low_y))
	high_y = float(cfg.get("high_y", high_y))
	rise_dur = float(cfg.get("rise", rise_dur))
	hold_high = float(cfg.get("hold_high", hold_high))
	fall_dur = float(cfg.get("fall", fall_dur))
	hold_low = float(cfg.get("hold_low", hold_low))
	dmg = int(cfg.get("dmg", dmg))
	dmg_interval = float(cfg.get("dmg_interval", dmg_interval))
	world_w = w
	world_h = h
	surface_y = low_y
	# 첫 상승은 이르게 · 기믹을 초반에 한 번 보여준다(열차 첫 조우와 동형).
	_t = hold_low - float(cfg.get("start_delay", 2.6))
	z_index = 5   # 반투명 수체 · 잠긴 대상이 물 너머로 보이는 게 정보(가림이 아니라 상태 표시)
	add_to_group("water_level")
	_light = Fx.canvas(self, _draw_light)

func _physics_process(delta: float) -> void:
	if not is_inside_tree():
		return
	_t += delta
	_wave_t += delta
	match _state:
		S.LOW:
			surface_y = low_y
			if _t >= hold_low:
				_state = S.RISING
				_t = 0.0
				SfxPlayer.play("drop_platform_descend", -6.0, 1.0, "water_rise")
		S.RISING:
			surface_y = lerpf(low_y, high_y, minf(1.0, _t / rise_dur))
			if _t >= rise_dur:
				_state = S.HIGH
				_t = 0.0
		S.HIGH:
			surface_y = high_y
			if _t >= hold_high:
				_state = S.FALLING
				_t = 0.0
		S.FALLING:
			surface_y = lerpf(high_y, low_y, minf(1.0, _t / fall_dur))
			if _t >= fall_dur:
				_state = S.LOW
				_t = 0.0
	_check_player(delta)
	_splash_on_cross()
	queue_redraw()
	_light.queue_redraw()

func _check_player(delta: float) -> void:
	var p: Node = get_tree().get_first_node_in_group("player")
	if p == null or not (p is Node2D):
		return
	if bool(p.get("clear_protect")):
		_sub_t = -1.0
		return
	_player_pos = (p as Node2D).global_position
	# 완전 잠수 판정 · 발 기준점이 수면보다 24px 아래(머리까지 잠김)일 때만.
	if (p as Node2D).global_position.y > surface_y + 24.0:
		if _sub_t < 0.0:
			_sub_t = 0.0
			return
		var before: float = _sub_t
		_sub_t += delta
		# 유예 0.9s 후 dmg_interval마다 1틱(스치는 입수는 무피해 · 체류가 피해).
		var k0: int = int(floor((before - 0.9) / dmg_interval))
		var k1: int = int(floor((_sub_t - 0.9) / dmg_interval))
		if _sub_t >= 0.9 and k1 > k0:
			if p.has_method("take_hit"):
				p.call("take_hit", dmg)
			SfxPlayer.play_at("spike_hit", (p as Node2D).global_position, -4.0)
	else:
		# 수면 위로 나가도 잠수 게이지는 서서히만 회복 · 한 프레임 이탈(점프 연타)로 유예가
		# 리셋되어 침수 강행이 무피해가 되던 결함(적대 검증 2026-08-17) 차단. 링도 남아
		# "아직 젖어 있음"이 보인다.
		if _sub_t >= 0.0:
			_sub_t -= delta * 1.4
			if _sub_t <= 0.0:
				_sub_t = -1.0

# ─── 그림 ──────────────────────────────────────────────────
# 물의 몸은 이 노드가 보통 섞기로, 수면의 빛과 거품은 이펙트 재질의 자식이 그린다. 물결은 5px 안쪽이라 잠김 판정(surface_y)과 어긋나 보이지 않는다.
const SURF: Color = Color(0.68, 0.90, 0.83)
var _light: Node2D = null
var _under: int = -1             # -1 모름, 0 물 밖, 1 물속

func _wave(x: float) -> float:
	return surface_y + 2.8 * sin(x * 0.017 + _wave_t * 1.5) + 1.6 * sin(x * 0.043 - _wave_t * 2.1)

# 물이 화면에 그려질 상태인가. 수면이 지면 아래면 그리지 않는다(바닥 속에 밝은 수면 선이 떠 보이던 결함, 2026-08-17).
# 구운 방에 바닥보다 낮은 물길이 있으면 거기서부터 보인다. 물이 턱을 타고 오르는 것이 먼저 보여 알아차리기가 쉽다.
func _shown() -> bool:
	var from: float = ground_y if BakedRoom.live == null else BakedRoom.live.flood_from(ground_y)
	return surface_y < world_h + 200.0 and surface_y < from - 2.0

# 물결이 흐른 시간. 구운 방이 윗면의 앞 끝을 이 선에 맞춘다(BakedRoom).
func wave_time() -> float:
	return _wave_t

# 화면에 들어오는 가로 범위만 잘게 나눈다.
func _span() -> Vector2:
	var r: Rect2 = get_canvas_transform().affine_inverse() * get_viewport_rect()
	return Vector2(maxf(-200.0, floorf((r.position.x - 96.0) / 32.0) * 32.0), minf(world_w + 200.0, r.end.x + 96.0))

func _splash_on_cross() -> void:
	if surface_y >= ground_y - 2.0 or not _shown() or _player_pos == Vector2.ZERO:
		_under = -1
		return
	var now: int = 1 if _player_pos.y > surface_y + 4.0 else 0
	if _under >= 0 and now != _under:
		Fx.splash(get_parent(), Vector2(_player_pos.x, surface_y), 1.3, SURF)
	_under = now

func _draw() -> void:
	if not _shown():
		return
	var span: Vector2 = _span()
	var depths: Array[float] = [0.0, 9.0, 150.0, 100000.0]
	var tones: Array[Color] = [Color(0.30, 0.55, 0.50, 0.46), Color(0.10, 0.27, 0.25, 0.46), Color(0.065, 0.19, 0.19, 0.50), Color(0.030, 0.095, 0.105, 0.62)]
	var bottom: float = world_h + 300.0
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var x: float = span.x
	var c: int = 0
	while x < span.y + 32.0:
		var top: float = _wave(x)
		for k in 4:
			pts.append(Vector2(x, minf(top + depths[k], bottom)))
			cols.append(tones[k])
		if c > 0:
			for k in 3:
				var o: int = (c - 1) * 4 + k
				idx.append_array(PackedInt32Array([o, o + 1, o + 4, o + 1, o + 5, o + 4]))
		x += 32.0
		c += 1
	if c >= 2:
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols)
	# 잠수 표시: 다음 피해까지 남은 시간을 머리 위 고리로 센다("언제 피해를 입는지 안 보인다"는 2026-08-17 사용자 지적).
	# 고리는 다음 틱까지 차오르며 가까울수록 붉어지고, 물 밖으로 나오면 곧 사라진다.
	if _sub_t >= 0.0:
		var interval_pt: float = 0.9 if _sub_t < 0.9 else dmg_interval
		var elapsed: float = _sub_t if _sub_t < 0.9 else fmod(_sub_t - 0.9, dmg_interval)
		var frac: float = clampf(elapsed / maxf(0.2, interval_pt), 0.0, 1.0)
		var ring_pos: Vector2 = _player_pos + Vector2(0.0, -74.0)
		var ring_col := Color(0.55, 0.90, 0.80).lerp(Color(1.0, 0.36, 0.28), frac)
		draw_arc(ring_pos, 13.0, 0.0, TAU, 28, Color(0.0, 0.0, 0.0, 0.50), 6.75, true)
		draw_arc(ring_pos, 13.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 28, ring_col, 4.75, true)

func _draw_light(ci: Node2D) -> void:
	if not _shown():
		return
	var span: Vector2 = _span()
	var line := PackedVector2Array()
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var x: float = span.x
	var c: int = 0
	while x < span.y + 24.0:
		var top: float = _wave(x)
		line.append(Vector2(x, top))
		pts.append(Vector2(x, top - 7.0))
		pts.append(Vector2(x, top))
		pts.append(Vector2(x, top + 30.0))
		cols.append(Color(SURF.r, SURF.g, SURF.b, 0.0))
		cols.append(Color(SURF.r, SURF.g, SURF.b, 0.26))
		cols.append(Color(SURF.r, SURF.g, SURF.b, 0.0))
		if c > 0:
			for k in 2:
				var o: int = (c - 1) * 3 + k
				idx.append_array(PackedInt32Array([o, o + 1, o + 3, o + 1, o + 4, o + 3]))
		x += 24.0
		c += 1
	if c < 2:
		return
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, cols)
	ci.draw_polyline(line, Color(SURF.r, SURF.g, SURF.b, 0.58), 3.25, true)
	# 수면에 미끄러지는 빛 조각과 물속에서 일렁이는 그림자 빛. 자리는 맵에 붙어 있다.
	var i: int = int(floorf(span.x / 88.0))
	while float(i) * 88.0 < span.y:
		var h: float = fposmod(sin(float(i) * 12.9898) * 43758.5453, 1.0)
		var gx: float = float(i) * 88.0 + 70.0 * h + 16.0 * sin(_wave_t * 0.6 + float(i))
		var beat: float = 0.5 + 0.5 * sin(_wave_t * (0.8 + 0.5 * h) + float(i) * 2.4)
		Fx.shape(ci, FxRecipes.K_GLOW, Vector2(gx, _wave(gx) + 1.0), Vector2(30.0 + 34.0 * h, 3.6), Color(0.90, 1.0, 0.96, 0.70 * beat))
		Fx.shape(ci, FxRecipes.K_GLOW, Vector2(gx - 22.0, _wave(gx) + 22.0 + 40.0 * h), Vector2(58.0 + 30.0 * h, 5.0), Color(SURF.r, SURF.g, SURF.b, 0.20 * (1.0 - 0.6 * beat)))
		# 차오르거나 빠지는 동안에는 수면에 거품이 일고 물속에서 방울이 오른다.
		if _state == S.RISING or _state == S.FALLING:
			Fx.shape(ci, FxRecipes.K_STEAM, Vector2(gx + 30.0, _wave(gx) - 3.0), Vector2(40.0 + 20.0 * h, 10.0), Color(0.76, 0.90, 0.86, 0.55), 0.18 + 0.2 * beat, (i * 7) & 63)
			for j in 2:
				var f: float = fposmod(_wave_t * (0.7 + 0.4 * h) + h * 3.0 + float(j) * 0.5, 1.0)
				var r: float = 2.6 + 2.2 * h
				Fx.shape(ci, FxRecipes.K_BUBBLE, Vector2(gx + 38.0 * float(j) + 5.0 * sin(f * 9.0), surface_y + 86.0 * (1.0 - f) + 4.0), Vector2(r, r), Color(SURF.r, SURF.g, SURF.b, 1.0))
		i += 1
	# 잠긴 요원의 숨방울
	if _sub_t >= 0.0:
		for n in 5:
			var ph: float = fposmod(_sub_t * (1.1 + 0.2 * float(n % 3)) + float(n) * 0.37, 1.0)
			var at := Vector2(_player_pos.x + sin(ph * 7.0 + float(n) * 2.1) * 8.0, _player_pos.y - 26.0 - ph * 58.0)
			if at.y > surface_y + 4.0:
				var br: float = 2.4 + 0.9 * float(n % 3)
				Fx.shape(ci, FxRecipes.K_BUBBLE, at, Vector2(br, br), Color(0.86, 1.0, 0.96, 1.0 - ph * 0.5))
