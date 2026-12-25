class_name CondensateDrip
extends Node2D

# 응축기 구역 시그니처 해저드 · 응축수 낙수(map_identity_rework §8, 2026-08-17).
# 천장 배관의 응축수가 맺혀서 떨어진다. 냉각 시설(바닥에서 솟는 증기)과 축 반전:
# 위에서 떨어지는 고온 응축수 · 사이클: 맺힘 0.9s(방울이 커진다 + 바닥 착점 마커) →
# 낙하 → 튐. 회피 = 맺히는 방울/바닥 마커 보고 비키기. dmg 1 · 즉사 없음.
# 광과민: 점멸 없음 · 마커는 램프로 진해진다.
#
# 사용: MapData "drips" = [{x, src_y?, interval?, phase?, dmg?}]. Stage가 ground_y 전달.

enum S { IDLE, FORM, FALL, SPLASH }

const FORM_DUR: float = 0.9
const FALL_SPEED: float = 820.0
const SPLASH_DUR: float = 0.35

var src_y: float = 210.0
var interval: float = 2.6
var damage: int = 1
var ground_y: float = 600.0

var _state: int = S.IDLE
var _t: float = 0.0
var _drop_y: float = 0.0
var _hit_done: bool = false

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

func _physics_process(delta: float) -> void:
	if not is_inside_tree():
		return
	_t += delta
	match _state:
		S.IDLE:
			if _t >= interval:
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
				SfxPlayer.play_at("spike_hit", Vector2(global_position.x, ground_y), -14.0, 1.0, "drip_hit")
				Fx.splash(get_parent(), Vector2(global_position.x, ground_y), 0.85, WATER)
		S.SPLASH:
			if _t >= SPLASH_DUR:
				_state = S.IDLE
				_t = 0.0
	queue_redraw()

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
			p.call("take_hit", damage)
			SfxPlayer.play_at("spike_hit", pos, 0.0, 1.0, "drip_hit")

const WATER: Color = Color(0.58, 0.88, 1.0)
const WARN: Color = Color(1.0, 0.60, 0.25)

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

func _draw() -> void:
	match _state:
		S.FORM:
			# 맺히는 방울이 굵어지고, 떨어질 자리의 표시가 진해진다(회피 정보).
			var k: float = _t / FORM_DUR
			Fx.shape(self, FxRecipes.K_DROP, Vector2(0.0, src_y - 4.0 + 4.0 * k), Vector2(12.0, 24.0), Color(WATER.r, WATER.g, WATER.b, 0.95), k, 0)
			_draw_mark(0.30 + 0.55 * k, k)
		S.FALL:
			Fx.shape(self, FxRecipes.K_DROP, Vector2(0.0, _drop_y - 12.0), Vector2(12.0, 24.0), WATER, 0.0, 1)
			_draw_mark(0.90, 1.0)

func _draw_mark(a: float, k: float) -> void:
	Fx.shape(self, FxRecipes.K_GLOW, Vector2(0.0, ground_y - 4.0), Vector2(28.0, 15.0), Color(WARN.r, WARN.g, WARN.b, 0.45 * a))
	draw_arc(Vector2(0.0, ground_y - 3.0), 16.0, PI, TAU, 18, Color(WARN.r, WARN.g, WARN.b, a), 3.25, true)
	if k < 1.0:
		draw_arc(Vector2(0.0, ground_y - 3.0), lerpf(40.0, 17.0, k), PI, TAU, 22, Color(WARN.r, WARN.g, WARN.b, 0.40 * a), 2.25, true)
