class_name RivalCoreSocket
extends Node2D
# 원래 Stage.gd 내부 클래스(_P2CoreSocket) · 2026-09-11 분리.
# P2 제어 코어 · 낮은 돔 소켓(수평 실루엣). P1 관측 안테나(수직 마스트)와 실루엣 어휘를
# 일부러 바꾼다(known_issues "수직 기둥" 규칙 · "P2가 P1과 별 차이 없다" 사용자 2026-08-17).

var _t: float = 0.0
var _collapsed: bool = false
var _col_t: float = 0.0
var _jolt_t: float = 0.0   # 피격 흔들림(타격감)

func collapse() -> void:
	if not _collapsed:
		var at: Vector2 = global_position + Vector2(0.0, -20.0)
		Fx.shockwave(get_parent(), at, 136.0, Color(0.85, 0.60, 1.0))
		Fx.spark_shower(get_parent(), at, 1.2, Color(1.0, 0.80, 0.55))
		Fx.smoke_pop(get_parent(), at, 1.0, Color(0.24, 0.22, 0.28), 20.0)
		Fx.shards(get_parent(), at, Color(0.30, 0.27, 0.38), 1.2, 20.0)
	_collapsed = true

func jolt() -> void:
	_jolt_t = 0.22

func _ready() -> void:
	z_index = -1   # 노드(장치) 뒤에 깔리는 소켓
	_light = Fx.canvas(self, _draw_light)

func _process(delta: float) -> void:
	_t += delta
	_jolt_t = maxf(0.0, _jolt_t - delta)
	if _collapsed:
		_col_t += delta
	queue_redraw()
	_light.queue_redraw()

func _draw() -> void:
	if _jolt_t > 0.0:
		draw_set_transform(Vector2(sin(_t * 70.0) * 3.0 * (_jolt_t / 0.22), 0.0), 0.0, Vector2.ONE)
	var alive: float = 0.0 if _collapsed else 1.0
	# 바닥 소켓 플레이트 + 좌우 수평 핀 · 발판에 박힌 낮은 구조.
	var plate := Color(0.15, 0.12, 0.20) if not _collapsed else Color(0.10, 0.09, 0.13)
	draw_rect(Rect2(Vector2(-46.0, -10.0), Vector2(92.0, 10.0)), plate)
	draw_rect(Rect2(Vector2(-46.0, -10.0), Vector2(92.0, 10.0)), Color(0.45, 0.32, 0.62, 0.35 + 0.35 * alive), false, 2.0)
	for sx in [-64.0, 50.0]:
		draw_rect(Rect2(Vector2(float(sx), -7.0), Vector2(14.0, 5.0)), plate.lightened(0.08))
	# 낮은 돔 쉘 · 붕괴 시 주저앉으며 사라진다.
	var shell_a: float = 1.0 if not _collapsed else maxf(0.0, 1.0 - _col_t / 1.1)
	var squash: float = 1.0
	if _collapsed:
		squash = 1.0 - (minf(_col_t, 0.8) / 0.8) * 0.55
	draw_set_transform(Vector2(0.0, -10.0), 0.0, Vector2(1.0, squash))
	draw_arc(Vector2.ZERO, 34.0, PI, TAU, 22, Color(0.22, 0.17, 0.30, shell_a), 5.0, true)
	draw_arc(Vector2.ZERO, 24.0, PI, TAU, 18, Color(0.45, 0.32, 0.62, (0.5 + 0.2 * alive) * shell_a), 2.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

var _light: Node2D = null

# 핵의 빛. 아주 완만하게 숨 쉰다(위아래로 5% 안팎이라 광과민 기준에 든다).
func _draw_light(ci: Node2D) -> void:
	if _collapsed:
		return
	var off: float = sin(_t * 70.0) * 3.0 * (_jolt_t / 0.22) if _jolt_t > 0.0 else 0.0
	var pulse: float = 0.90 + 0.05 * sin(_t * 2.0)
	var at := Vector2(off, -22.0)
	Fx.shape(ci, FxRecipes.K_GLOW, at, Vector2(64.0, 44.0), Color(0.72, 0.42, 1.0, 0.75 * pulse))
	Fx.shape(ci, FxRecipes.K_CORE, at, Vector2(9.0, 9.0), Color(0.78, 0.50, 1.0, pulse))
	Fx.shape(ci, FxRecipes.K_GLOW, Vector2(0.0, -2.0), Vector2(84.0, 12.0), Color(0.72, 0.42, 1.0, 0.60 * pulse))
	ci.draw_line(Vector2(-44.0 + off, -9.0), Vector2(44.0 + off, -9.0), Color(0.80, 0.54, 1.0, 0.55 * pulse), 1.5)
