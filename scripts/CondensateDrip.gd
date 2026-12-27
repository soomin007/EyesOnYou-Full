class_name CondensateDrip
extends Node2D

# 응축기 구역 시그니처 해저드 · 응축수 낙수(map_identity_rework §8, 2026-08-17).
# 천장 배관의 응축수가 맺혀서 떨어진다. 냉각 시설(바닥에서 솟는 증기)과 축 반전:
# 위에서 떨어지는 고온 응축수 · 사이클: 맺힘 0.9s(방울이 커진다 + 바닥 착점 마커) →
# 낙하 → 튐. 회피 = 맺히는 방울/바닥 마커 보고 비키기. dmg 1 · 즉사 없음.
# 광과민: 점멸 없음 · 마커는 램프로 진해진다.
#
# 사용: MapData "drips" = [{x, src_y?, interval?, phase?, dmg?}]. Stage가 ground_y 전달.
#
# 접속함에 묶인 관(corded, CutDrip)은 제 박자로 떨어지지 않고 시킬 때만 물을 낸다. 옛 VEIL 은 form 으로 한 덩이를 떨어뜨리고,
# 이어받은 VEIL 은 pour 로 물줄기를 쏟는다. VEIL 의 물은 요원을 다치게 하지 않는다. 적에게 닿는 일은 CutDrip 이 본다.

signal landed                          # 물이 바닥에 닿았다

enum S { IDLE, FORM, FALL, SPLASH, POUR }

const FORM_DUR: float = 0.9
const FALL_SPEED: float = 820.0
const SPLASH_DUR: float = 0.35
const POUR_SPEED: float = 1500.0       # 쏟아지는 물은 빠르다. 밑을 지나던 적이 벗어나기 전에 닿는다
const POUR_DUR: float = 0.55

var src_y: float = 210.0
var interval: float = 2.6
var damage: int = 1
var ground_y: float = 600.0

var _state: int = S.IDLE
var _t: float = 0.0
var _drop_y: float = 0.0
var _hit_done: bool = false
var _life: float = 0.0                 # 김이 피어오르는 박자. 판정과는 상관이 없다
var _since: float = 9.0                # 물이 바닥을 때린 뒤로 지난 시간
var corded: bool = false
var ours: bool = false                 # VEIL 이 이어받았는가
var _lamps: Node2D = null              # 관에 달린 등. 묶인 관에만 있다

func setup(cfg: Dictionary, g_y: float) -> void:
	position = Vector2(float(cfg.get("x", 0.0)), 0.0)
	src_y = float(cfg.get("src_y", 210.0))
	interval = float(cfg.get("interval", 2.6))
	damage = int(cfg.get("dmg", 1))
	ground_y = g_y
	z_index = 1
	material = Fx.material()
	if DeviceArt.baked_in("drip"):
		pass                           # 방 그림에 관이 들어 있다
	elif BakedDevice.here("hazard"):
		DeviceBaked.drip(self, Vector2(0.0, src_y), -2)
	else:
		var stub := Node2D.new()       # 배관 끝(상시 실물)은 보통 재질로 캐릭터 뒤에 그린다
		stub.z_index = -2
		stub.draw.connect(_draw_stub.bind(stub))
		add_child(stub)
	add_to_group("condensate_drip")
	_t = fmod(float(cfg.get("phase", 0.0)), 1.0) * interval
	_life = fmod(absf(position.x) * 0.0137, 10.0)      # 관마다 김이 제 박자로 오른다

# 접속함에 묶인다. 관의 끝 위에 등이 달리고, 스스로 떨어지는 일을 그만둔다.
func cord() -> void:
	corded = true
	_state = S.IDLE
	_glow(VIOLET)

# 옛 VEIL 이 시켰다. 물이 맺혔다가 떨어진다.
func form() -> void:
	if _state == S.IDLE:
		_state = S.FORM
		_t = 0.0
		_hit_done = false

# 케이블이 끊겼다. 맺히던 물은 그대로 마르고 등이 꺼진다. 이미 떨어지는 물은 마저 떨어진다.
func hush() -> void:
	if _state == S.FORM:
		_state = S.IDLE
	_glow(DEAD)

func take() -> void:
	ours = true
	_glow(CYAN)

# VEIL 이 물줄기를 쏟는다.
func pour() -> void:
	_state = S.POUR
	_t = 0.0
	_drop_y = src_y + 8.0

func pouring() -> bool:
	return _state == S.POUR

# 떨어지는 물의 머리. 떨어지고 있지 않으면 -INF 이다.
func front() -> float:
	return _drop_y if _state == S.FALL or _state == S.POUR else -INF

# 물이 맺혔거나 떨어지는 중인가. 경비가 비켜설 때이다.
func falling() -> bool:
	return _state == S.FORM or _state == S.FALL

func _glow(c: Color) -> void:
	if not BakedDevice.here("common"):
		return
	if _lamps != null:
		_lamps.queue_free()
	var b := BakedDevice.new()
	if c != DEAD:
		b.halo(Vector2(0.0, src_y - LAMP), 26.0, 20.0, Color(c.r, c.g, c.b, 0.5), 1.9)
	_lamps = b.part("lamp14x8", Vector2(0.0, src_y - LAMP), {"own": c}).commit(self, 0, "Lamp")

func _physics_process(delta: float) -> void:
	if not is_inside_tree():
		return
	_t += delta
	_life += delta
	_since += delta
	match _state:
		S.IDLE:
			if _t >= interval and not corded:
				_state = S.FORM
				_t = 0.0
				_hit_done = false
		S.FORM:
			if _t >= FORM_DUR:
				_state = S.FALL
				_t = 0.0
				_drop_y = src_y + 8.0
		S.FALL:
			_drop_y += FALL_SPEED * delta
			_check_hit()
			if _drop_y >= ground_y - 4.0:
				_state = S.SPLASH
				_t = 0.0
				_since = 0.0
				SfxPlayer.play_at("spike_hit", Vector2(global_position.x, ground_y), -14.0, 1.0, "drip_hit")
				Fx.splash(get_parent(), Vector2(global_position.x, ground_y), 1.45, WATER)
				landed.emit()
		S.POUR:
			var above: bool = _drop_y < ground_y
			_drop_y = minf(ground_y, _drop_y + POUR_SPEED * delta)
			if above and _drop_y >= ground_y:
				Fx.splash(get_parent(), Vector2(global_position.x, ground_y), 2.6, WATER)
				landed.emit()
			if _tail() >= ground_y:
				_state = S.IDLE
				_t = 0.0
				_since = 0.0
		S.SPLASH:
			if _t >= SPLASH_DUR:
				_state = S.IDLE
				_t = 0.0
	queue_redraw()

# 관이 잠긴 다음 떨어지는 물줄기의 꼬리.
func _tail() -> float:
	return src_y + MOUTH + maxf(0.0, _t - POUR_DUR) * POUR_SPEED

func _check_hit() -> void:
	if _hit_done:
		return
	var p: Node = get_tree().get_first_node_in_group("player")
	if p == null or not (p is Node2D) or bool(p.get("clear_protect")):
		return
	var pos: Vector2 = (p as Node2D).global_position
	if absf(pos.x - global_position.x) <= 16.0 and pos.y > _drop_y - 10.0 and pos.y < _drop_y + 66.0:
		_hit_done = true
		if p.has_method("take_hit"):
			p.call("take_hit", damage, false, "배관의 뜨거운 물")
			SfxPlayer.play_at("spike_hit", pos, 0.0, 1.0, "drip_hit")

const WATER: Color = Color(0.90, 0.92, 0.90)       # 끓는 물은 김을 머금어 뿌옇다. 하늘색은 VEIL 의 색이라 쓰지 않는다
const POURED: Color = Color(0.80, 0.95, 1.0)       # VEIL 이 쏟는 물. 관의 등과 같은 쪽으로 조금 물든다
const STEAM: Color = Color(0.92, 0.94, 0.93)
const WARN: Color = Color(1.0, 0.60, 0.25)         # 떨어질 자리. 비켜야 한다
const SLUG := Vector2(24.0, 62.0)                  # 떨어지는 물덩이의 그림. 머리의 가운데는 그림의 가운데에서 46 아래다(fx_shapes 의 K_DROP 씨앗 2)
const MOUTH: float = 5.0                           # 관의 구멍은 src_y 에서 이만큼 아래에 있다
const AFTER: float = 1.35                          # 바닥에서 김이 오르는 시간
const LAMP: float = 40.0                           # 묶인 관의 등은 관의 끝에서 이만큼 위에 있다
const VIOLET: Color = Color(0.66, 0.34, 1.0)    # 옛 VEIL 이 쥔 관의 등(CutCable.VIOLET 과 같다)
const CYAN: Color = Color(0.42, 0.90, 1.0)      # VEIL 이 쥔 관의 등(CutCable.CYAN 과 같다)
const DEAD: Color = Color(0.05, 0.05, 0.06)

# 배관 끝. 물이 떨어지는 자리가 늘 보인다(위치 학습).
func _draw_stub(ci: CanvasItem) -> void:
	var dark := Color(0.095, 0.125, 0.14)
	var lit := Color(0.33, 0.42, 0.45)
	ci.draw_polygon(PackedVector2Array([Vector2(-6.0, src_y - 26.0), Vector2(-2.0, src_y - 26.0), Vector2(-2.0, src_y - 6.0), Vector2(-6.0, src_y - 6.0)]),
		PackedColorArray([dark, lit, lit, dark]))
	ci.draw_polygon(PackedVector2Array([Vector2(-2.0, src_y - 26.0), Vector2(6.0, src_y - 26.0), Vector2(6.0, src_y - 6.0), Vector2(-2.0, src_y - 6.0)]),
		PackedColorArray([lit, dark, dark, lit]))
	ci.draw_rect(Rect2(Vector2(-10.0, src_y - 10.0), Vector2(20.0, 6.0)), Color(0.17, 0.22, 0.24))
	ci.draw_rect(Rect2(Vector2(-10.0, src_y - 10.0), Vector2(20.0, 1.2)), Color(0.44, 0.54, 0.57))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-7.0, src_y - 4.0), Vector2(7.0, src_y - 4.0), Vector2(4.0, src_y + 5.0), Vector2(-4.0, src_y + 5.0)]), Color(0.135, 0.18, 0.20))

# 끓는 물의 한 바퀴. 관의 끝에서는 늘 김이 새고, 물이 부풀며 맺히는 동안 김이 짙어지고, 굵은 물덩이가 김을 끌며 떨어져 튀고, 바닥에서 김이 오른다.
# 전에는 몇 픽셀짜리 하늘색 점이라 위험해 보이지 않았고, 하늘색이라 VEIL 의 것으로 읽혔다(2026-12-26).
func _draw() -> void:
	var k: float = 0.0                 # 물이 맺힌 정도
	match _state:
		S.FORM:
			k = clampf(_t / FORM_DUR, 0.0, 1.0)
		S.FALL:
			k = 1.0
		S.SPLASH:
			k = clampf(1.0 - _t / SPLASH_DUR, 0.0, 1.0)
	_draw_mouth(k)
	if _since < AFTER:
		_draw_after(_since / AFTER)
	match _state:
		S.FORM:
			# 물이 관의 끝에 매달려 출렁이며 부푼다. 떨어질 자리의 표시도 함께 진해진다(회피 정보).
			Fx.shape(self, FxRecipes.K_DROP, Vector2(0.0, src_y + MOUTH + 20.0), Vector2(20.0, 22.0), WATER, k, 3)
			_draw_mark(0.30 + 0.55 * k, k)
		S.FALL:
			_draw_slug(maxf(_drop_y, src_y + MOUTH + 17.0))      # 첫 틱에는 매달려 있던 자리에서 이어진다
			_draw_mark(0.90, 1.0)
		S.SPLASH:
			if _t < 0.11:
				_draw_slug(ground_y - 4.0 + FALL_SPEED * _t)     # 머리를 뒤따르던 물이 마저 튄다
		S.POUR:
			_draw_pour()

# VEIL 이 쏟는 물줄기. 관의 구멍에서 바닥까지 굵은 물이 이어지고, 바닥에서 양쪽으로 갈라지며 김이 인다.
func _draw_pour() -> void:
	var top: float = maxf(src_y + MOUTH, _tail())
	var long: float = _drop_y - top
	if long < 4.0:
		return
	Fx.shape(self, FxRecipes.K_GLOW, Vector2(0.0, src_y + MOUTH), Vector2(40.0, 30.0), Color(CYAN, 0.7))
	draw_set_transform(Vector2(0.0, top + long * 0.5), PI * 0.5, Vector2.ONE)
	Fx.shape(self, FxRecipes.K_JET, Vector2.ZERO, Vector2(long * 0.5, 30.0), POURED, fposmod(_t * 2.8, 1.0), 5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if top > src_y + MOUTH:            # 관이 잠긴 다음에는 물줄기의 끝이 흩어지며 떨어진다
		Fx.shape(self, FxRecipes.K_DROP, Vector2(0.0, top - 6.0), Vector2(17.0, 34.0), POURED, 0.4, 2)
		for i in 3:
			Fx.shape(self, FxRecipes.K_STEAM, Vector2(7.0 * float(i - 1), top - 12.0 * float(i)), Vector2.ONE * 17.0, Color(STEAM, 0.6), 0.3 + 0.15 * float(i), i * 5 + 3)
	for i in 6:
		var f: float = fposmod(_t * 2.2 + float(i) / 6.0, 1.0)
		var side: float = 1.0 if i % 2 == 0 else -1.0
		Fx.shape(self, FxRecipes.K_STEAM, Vector2(side * (12.0 + 8.0 * f), top + long * (float(i) + 0.5) / 6.0), Vector2(14.0 + 10.0 * f, 20.0), Color(STEAM, 0.42 * (1.0 - f)), 0.15 + 0.6 * f, i * 7 + 2)
	if _drop_y < ground_y:
		return
	for i in 8:
		var f2: float = fposmod(_t * 3.0 + float(i) * 0.137, 1.0)
		var way: float = 1.0 if i % 2 == 0 else -1.0
		Fx.shape(self, FxRecipes.K_STEAM, Vector2(way * (10.0 + 62.0 * f2), ground_y - 10.0 - 26.0 * f2 * (0.6 + 0.4 * float(i % 3))), Vector2.ONE * (12.0 + 16.0 * f2), Color(POURED, 0.75 * (1.0 - f2)), 0.10 + 0.8 * f2, i * 9 + 5)

# 관의 끝에서 늘 새는 김. 물이 맺히면(k) 짙어진다. 끝을 주황으로 달구어 보았더니 매달린 물이 소켓에 끼운 전구로 보여, 뜨겁다는 말은 김에 맡겼다.
func _draw_mouth(k: float) -> void:
	for i in 6:
		var f: float = fposmod(_life * 0.62 + float(i) / 6.0, 1.0)
		var way: float = 1.0 if i % 2 == 0 else -1.0
		Fx.shape(self, FxRecipes.K_STEAM, Vector2(way * (6.0 + 13.0 * f) + sin(f * 5.0 + float(i)) * 2.0, src_y + MOUTH + 10.0 * k - 50.0 * f), Vector2.ONE * (7.0 + 13.0 * f), Color(POURED if ours else STEAM, 0.26 + 0.44 * k), 0.06 + 0.90 * f, i * 9 + 4)

# 떨어지는 물덩이. 굵은 머리 뒤로 관에서 쏟아진 물이 이어지다 끊어지고 김이 남는다. 판정은 머리의 자리(_drop_y)다.
func _draw_slug(y: float) -> void:
	var from: float = src_y + MOUTH
	for i in 7:
		var up: float = 26.0 + 21.0 * float(i)
		if y - up < from or y - up > ground_y - 14.0:
			continue
		var f: float = float(i) / 7.0
		var side: float = sin(float(i) * 2.3 + 0.6)
		Fx.shape(self, FxRecipes.K_STEAM, Vector2(side * (7.0 + 7.0 * f), y - up), Vector2(10.0 + 7.0 * f, 14.0 + 6.0 * f), Color(STEAM, 0.50 * (1.0 - 0.60 * f)), 0.20 + 0.45 * f, i * 7 + 1)
	# 관의 구멍보다 위와 바닥보다 아래는 그리지 않는다
	var top: float = y - 46.0 - SLUG.y
	var cut := Vector2(maxf(0.0, from - top), maxf(0.0, top + SLUG.y * 2.0 - ground_y)) / (SLUG.y * 2.0)
	Fx.shape(self, FxRecipes.K_DROP, Vector2(0.0, y - 46.0), SLUG, WATER, fposmod(_life * 2.6, 1.0), 2, cut)

# 물이 튄 자리에서 오르는 김. 다치지 않는다. 분출하는 증기(SteamVent)와 헷갈리지 않게 낮고 느리고 금세 흩어진다.
func _draw_after(u: float) -> void:
	for i in 7:
		var late: float = 0.045 * float(i)
		var f: float = clampf((u - late) / (1.0 - 0.30), 0.0, 1.0)
		if f <= 0.0 or f >= 1.0:
			continue
		var side: float = sin(float(i) * 2.4 + 0.5)
		var rise: float = 1.0 - pow(1.0 - f, 1.8)
		Fx.shape(self, FxRecipes.K_STEAM, Vector2(side * (12.0 + 16.0 * rise), ground_y - 6.0 - (34.0 + 9.0 * float(i % 4)) * rise), Vector2.ONE * (8.0 + 13.0 * rise), Color(STEAM, 0.62), 0.08 + 0.90 * f, i * 9 + 5)

func _draw_mark(a: float, k: float) -> void:
	Fx.shape(self, FxRecipes.K_GLOW, Vector2(0.0, ground_y - 4.0), Vector2(28.0, 15.0), Color(WARN.r, WARN.g, WARN.b, 0.45 * a))
	draw_arc(Vector2(0.0, ground_y - 3.0), 16.0, PI, TAU, 18, Color(WARN.r, WARN.g, WARN.b, a), 3.25, true)
	if k < 1.0:
		draw_arc(Vector2(0.0, ground_y - 3.0), lerpf(40.0, 17.0, k), PI, TAU, 22, Color(WARN.r, WARN.g, WARN.b, 0.40 * a), 2.25, true)
