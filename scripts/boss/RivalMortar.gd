class_name RivalMortar
extends Node2D

# 14-1 P2 벽 포탄 포탑(rival_v3_spec §11.4·§11.5 · 2026-09-11 3차 리워크).
# 구 BulletTrap 지면 사선의 교체물이다. 사선은 점프 한 번으로 공짜였고 코어가 선 발판에는
# 아무 비용도 매기지 못했다. 포탄은 코어 옆 발판 위에 떨어져 "거기 서 있는 값"을 만든다.
#
# 한 사이클: 대기 → 착탄 마크 0.7s(발판 윗면에 보라 타원 + 비행 호 점선 · 낙하 잔해 예고와
# 같은 어휘) → 발사 → 폭탄 1.1s 비행 → 착탄 반경 70 피해 1 + 그 자리에 불 150×36(FirePatch
# 2.2s · 0.5s마다 1). 비행을 1.1s로 잡은 이유는 0.9s면 먼 끝을 조준할 때 포물선이 발판 앞
# 모서리를 스쳐 마크와 다른 자리에서 터지기 때문이다(§11.4).
#
# 조준: 요원 발이 그 발판 근처(rect ±60)면 요원 x, 아니면 발판 중앙. 마지막에 발판 양끝
# 75px 안으로 클램프한다 → 불 폭 150이 발판 230을 절대 덮지 못해 항상 80px 틈이 남는다.
# "설 자리는 있고, 다만 옮겨야 한다"가 이 포탑이 만드는 결정이다.
#
# 전원 관계는 BulletTrap과 동형이다: 같은 쪽 제어 코어가 격파되면 디렉터가 powered_off 메타를
# 붙이고 stop()으로 멈춘다. 그래서 구동은 _physics_process가 아니라 _process다.

const MORTAR_PERIOD: float = 2.6        # 마크 시작 간격
const MORTAR_TELE: float = 0.7          # 마크(예고) 길이 · BulletTrap·데크 방전 예고와 같은 값
const MORTAR_FLIGHT: float = 1.1        # 발사 → 착탄 비행 시간(속도 역산의 기준)
const MORTAR_AIM_BAND: float = 60.0     # 요원을 조준할 판정 · 발판 rect를 이만큼 넓힌 범위
const MORTAR_CLAMP_IN: float = 75.0     # 발판 양끝에서 들여놓는 거리 = 불 반폭(FirePatch.W * 0.5)
const MORTAR_DAMAGE: int = 1
const MARK_R: float = 26.0
# 폭탄이 발판에 닿는 순간의 중심 높이 = 윗면 − 폭탄 반지름. 속도를 윗면(surface_y) 기준으로
# 풀면 그만큼 일찍 터져 마크보다 앞에 떨어진다(좌 포탑 3px · 클램프 끝에서 발판 밖으로 삐짐).
const SHELL_LAND_DY: float = 7.0

const COL_BODY: Color = Color(0.17, 0.13, 0.22)
const COL_EDGE: Color = Color(0.55, 0.40, 0.75)
const COL_HOT: Color = Color(0.86, 0.58, 1.0)

# 계측 계약(rival_v3_harness_spec §3) · RivalAudit·RuleSmoke가 읽는다.
signal shell_marked(x: float)           # 착탄 마크가 선 순간 · x = 조준점(클램프 적용 뒤)
signal shell_fired                      # 폭탄이 실제로 떠난 순간
signal patch_ignited(pos: Vector2)      # 착탄 자리에 불이 깔린 순간(Bomb.fire_cb 중계)

# 장착면 방향 · RivalPowerLink 배선이 -direction 쪽 벽면을 잡는다(구 BulletTrap.direction 호환).
var direction: Vector2 = Vector2.RIGHT
var plat_x0: float = 235.0              # 조준 대상 발판 좌단
var plat_x1: float = 465.0              # 조준 대상 발판 우단
var surface_y: float = 1040.0           # 그 발판 윗면 · 불도 이 높이에 깔린다
var damage: int = MORTAR_DAMAGE

var _t: float = 0.0                     # 사이클 타이머
var _tele_t: float = -1.0               # >= 0이면 마크 중(남은 시간)
var _mark_x: float = 0.0

func setup(dir: Vector2, x0: float, x1: float, surf_y: float, phase: float = 0.0) -> void:
	direction = dir.normalized()
	plat_x0 = minf(x0, x1)
	plat_x1 = maxf(x0, x1)
	surface_y = surf_y
	# phase 0 = 가동하는 즉시 첫 마크. 값이 클수록 첫 마크가 늦는다(좌우 포탑 엇박).
	_t = MORTAR_PERIOD - fposmod(phase, MORTAR_PERIOD)

func _ready() -> void:
	add_to_group("rival_mortar")
	z_index = 2
	_light = Fx.canvas(self, _draw_light)      # 표시와 불빛은 더하기 재질의 자식이, 몸체는 이 노드가 그린다
	_dress.call_deferred()                     # 쏘는 쪽은 디렉터가 방에 넣은 다음 setup 으로 정한다

# 같은 쪽 제어 코어가 무너지면 디렉터가 부른다(RivalDeckDischarge.stop()과 같은 꼴).
# 진행 중이던 착탄 마크를 먼저 지운다: set_process(false)만 걸면 _tele_t가 0.7~0.0 사이 값으로
# 얼어붙고 queue_redraw가 끊겨, 마지막으로 그린 마크(발판 윗면 타원 + 불 폭 눈금 + 비행 호)가
# 발판에 영구히 남는다 = 안전해진 자리에 "여기로 떨어진다"는 거짓 예고(2026-09-11 검토).
# queue_redraw는 _process와 무관하게 프레임 끝에 한 번 그려지므로 정지 전에 불러도 반영된다.
func stop() -> void:
	_tele_t = -1.0
	_t = 0.0
	queue_redraw()
	set_process(false)
	if _kit != null:
		_kit.pose(1, Vector2.ZERO, _tilt())
		_kit.mat.set_shader_parameter("chan", Vector4(0.0, 0.0, 0.0, 0.0))

# 조준이 들어올 수 있는 x 구간 · 하니스가 마크 위치를 대조한다.
func aim_clamp_range() -> Vector2:
	var lo: float = plat_x0 + MORTAR_CLAMP_IN
	var hi: float = plat_x1 - MORTAR_CLAMP_IN
	return Vector2(minf(lo, hi), maxf(lo, hi))

var _light: Node2D = null

func _process(delta: float) -> void:
	if _tele_t >= 0.0:
		_tele_t -= delta
		if _tele_t <= 0.0:
			_tele_t = -1.0
			_fire_shell()
	_t += delta
	if _t >= MORTAR_PERIOD:
		_t -= MORTAR_PERIOD
		_begin_mark()
	if _kit != null:
		# 쏠 때가 다가올수록 코일이 달아오르고, 쏘면 포신이 물러났다가 돌아온다.
		_kick = maxf(0.0, _kick - delta * 4.0)
		var g: float = clampf(1.0 - _tele_t / MORTAR_TELE, 0.0, 1.0) if _tele_t >= 0.0 else 0.0
		_kit.pose(1, Vector2.LEFT.rotated(_tilt()) * 5.0 * _kick * _kick, _tilt())
		_kit.mat.set_shader_parameter("chan", Vector4(maxf(0.66 + 0.34 * g, _kick), 0.0, 0.0, 0.0))
	queue_redraw()
	_light.queue_redraw()

func _begin_mark() -> void:
	_mark_x = _aim_x()
	_tele_t = MORTAR_TELE
	emit_signal("shell_marked", _mark_x)
	SfxPlayer.play_at("enemy_sniper_charge", global_position, -6.0, 1.0, "boss_windup")

# 요원이 그 발판에 서 있으면 그 자리를, 아니면 발판 중앙을 노린다. 어느 쪽이든 양끝 75px 안.
func _aim_x() -> float:
	var tx: float = (plat_x0 + plat_x1) * 0.5
	if is_inside_tree():
		var p: Node = get_tree().get_first_node_in_group("player")
		if p is Node2D:
			var pp: Vector2 = (p as Node2D).global_position
			if pp.x >= plat_x0 - MORTAR_AIM_BAND and pp.x <= plat_x1 + MORTAR_AIM_BAND \
					and absf(pp.y - surface_y) <= MORTAR_AIM_BAND:
				tx = pp.x
	var rng: Vector2 = aim_clamp_range()
	return clampf(tx, rng.x, rng.y)

# 포구 위치 · 포신이 위로 기울어 있어 포탄이 벽에서 조금 떨어진 높은 점에서 출발한다.
func _muzzle() -> Vector2:
	return global_position + Vector2(direction.x * 12.0, -16.0)

# 비행 시간을 고정하고 속도를 역산한다(중력은 Bomb.GRAVITY) · 도착점은 접촉 높이.
func _shell_velocity(from: Vector2, to_x: float) -> Vector2:
	var t: float = MORTAR_FLIGHT
	var to_y: float = surface_y - SHELL_LAND_DY
	return Vector2((to_x - from.x) / t, (to_y - from.y - 0.5 * Bomb.GRAVITY * t * t) / t)

func _fire_shell() -> void:
	var parent: Node = get_parent()
	if parent == null or not is_inside_tree():
		return
	var from: Vector2 = _muzzle()
	var b := Bomb.new()
	b.leaves_fire = true
	b.owner_kind = "mortar"
	b.fire_surface_y = surface_y
	b.fire_cb = Callable(self, "_on_patch_ignited")
	b.modulate = Color(0.80, 0.60, 1.0)   # 보라 틴트 · 드론 폭탄(주황)과 출처가 구분된다
	parent.add_child(b)
	b.global_position = from
	b.velocity = _shell_velocity(from, _mark_x)
	b.reset_physics_interpolation()
	Fx.muzzle(parent, from, b.velocity.normalized(), COL_HOT, 1.6)
	Fx.smoke_pop(parent, from, 0.45, Color(0.30, 0.27, 0.34))
	_kick = 1.0
	emit_signal("shell_fired")
	SfxPlayer.play_at("bomb_throw", global_position, -2.0, 1.0, "boss_shell")

func _on_patch_ignited(pos: Vector2) -> void:
	emit_signal("patch_ignited", pos)

var _kit: BakedProp = null           # 3D 로 구운 몸(TexLook). 없으면 _draw 가 예전 그림을 그린다
var _kick: float = 0.0               # 쏜 반동으로 포신이 물러난 정도
const FOOT: float = 38.0             # 포신의 축에서 바닥까지. 받침의 키가 이만큼이다

# 포신이 기운 각도. 예전 그림의 포신과 같은 쪽을 본다.
func _tilt() -> float:
	return Vector2(direction.x, -1.0).angle()

# 구운 몸. 바닥에 박은 받침에 포신을 얹고, 제어 코어에서 온 전원이 뒤의 함으로 들어간다. 예전 그림은 뒤판만 있어 공중에 떠 보였다.
func _dress() -> void:
	var side: float = signf(direction.x)
	_kit = BakedProp.make("rival_socket", "mortar %d" % int(side), func(p: MachinePainter) -> void:
		p.chan = 1
		p.put("mort_in_r" if side > 0.0 else "mort_in_l", 0, Vector2(-side * 18.0, FOOT), -3.0)
		p.put("mort_base", 0, Vector2(0.0, FOOT), -2.0, 0.0, true)
		p.put("mort_tube", 1, Vector2.ZERO, 0.0, 0.0, true)
		p.put("mort_cheek", 0, Vector2.ZERO, 2.0, 0.0, true)
		p.chan = 0, 60.0, Rect2(-60.0, -60.0, 120.0, 110.0), Vector3(0.95, 0.74, 1.30))
	if _kit == null:
		return
	_kit.middle = 0.0
	_kit.pose(1, Vector2.ZERO, _tilt())
	_kit.mat.set_shader_parameter("calm", 0.5)
	_kit.mat.set_shader_parameter("chan", Vector4(0.66, 0.0, 0.0, 0.0))
	_kit.show_behind_parent = true
	add_child(_kit)
	queue_redraw()

func _draw() -> void:
	if _kit != null:
		return
	var g: float = 0.0
	if _tele_t >= 0.0:
		g = clampf(1.0 - _tele_t / MORTAR_TELE, 0.0, 1.0)
	var perp := Vector2(-direction.y, direction.x)
	# 장착 브래킷 · -direction 쪽 벽면에 붙어 부유하지 않는다(BulletTrap과 같은 어휘).
	draw_colored_polygon(PackedVector2Array([
		perp * 16.0 - direction * 16.0, -perp * 16.0 - direction * 16.0,
		-perp * 13.0 - direction * 8.0, perp * 13.0 - direction * 8.0]), COL_BODY.darkened(0.25))
	var housing := PackedVector2Array([
		perp * 13.0 - direction * 9.0, -perp * 13.0 - direction * 9.0,
		-perp * 10.0 + direction * 4.0, perp * 10.0 + direction * 4.0])
	draw_colored_polygon(housing, COL_BODY)
	draw_polyline(_closed(housing), COL_EDGE, 2.75, true)
	# 위로 기운 포신 · 수평 사선이 아니라 호를 그려 쏜다는 시각 언어.
	var muz: Vector2 = Vector2(direction.x, -1.0).normalized() * 26.0
	draw_line(Vector2.ZERO, muz, COL_BODY.lightened(0.12), 10.25, true)
	draw_line(Vector2.ZERO, muz, COL_EDGE, 3.25, true)

# 빛으로 그리는 몫: 포구의 달아오름, 비행 호, 착탄 표시.
func _draw_light(ci: Node2D) -> void:
	var g: float = 0.0
	if _tele_t >= 0.0:
		g = clampf(1.0 - _tele_t / MORTAR_TELE, 0.0, 1.0)
	var muz: Vector2 = Vector2(direction.x, -1.0).normalized() * 26.0
	Fx.shape(ci, FxRecipes.K_GLOW, muz, Vector2.ONE * (11.0 + 16.0 * g), Color(COL_HOT.r, COL_HOT.g, COL_HOT.b, 0.35 + 0.60 * g))
	Fx.shape(ci, FxRecipes.K_CORE, muz, Vector2.ONE * (3.0 + 2.5 * g), Color(COL_HOT.r, COL_HOT.g, COL_HOT.b, 0.45 + 0.55 * g))
	if _tele_t < 0.0:
		return
	# 비행 호: 포구에서 표시까지 이어지는 1.5px 점선. 어디서 어디로 가는지 먼저 보이게 한다.
	var from_g: Vector2 = _muzzle()
	var vel: Vector2 = _shell_velocity(from_g, _mark_x)
	var dash := PackedVector2Array()
	for i in 25:
		var s: float = MORTAR_FLIGHT * float(i) / 24.0
		dash.append(ci.to_local(from_g + vel * s + Vector2(0.0, 0.5 * Bomb.GRAVITY * s * s)))
	dash.resize(24)
	ci.draw_multiline(dash, Color(0.86, 0.62, 1.0, 0.25 + 0.35 * g), 1.5)
	# 착탄 표시: 발판 윗면의 빛 번짐과 반원 고리. 바깥 고리가 남은 시간만큼 좁혀 든다.
	var m: Vector2 = ci.to_local(Vector2(_mark_x, surface_y))
	Fx.shape(ci, FxRecipes.K_GLOW, m + Vector2(0.0, -5.0), Vector2(MARK_R * 1.9, 24.0), Color(0.66, 0.36, 1.0, 0.35 + 0.50 * g))
	ci.draw_arc(m + Vector2(0.0, -4.0), MARK_R - 2.0, PI, TAU, 24, Color(0.86, 0.62, 1.0, 0.40 + 0.60 * g), 3.25, true)
	ci.draw_arc(m + Vector2(0.0, -4.0), lerpf(MARK_R * 2.6, MARK_R, g), PI, TAU, 28, Color(0.86, 0.62, 1.0, 0.10 + 0.40 * g), 2.25, true)
	# 불이 덮을 폭(150): 양 끝 눈금으로 "여기까지만 탄다, 나머지는 설 자리"를 읽히게 한다.
	var hw: float = FirePatch.W * 0.5
	ci.draw_multiline(PackedVector2Array([m + Vector2(-hw, -13.0), m + Vector2(-hw, -1.0), m + Vector2(hw, -13.0), m + Vector2(hw, -1.0),
		m + Vector2(-hw, -1.5), m + Vector2(hw, -1.5)]), Color(0.86, 0.62, 1.0, 0.30 + 0.50 * g), 2.0)

func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array(pts)
	if pts.size() > 0:
		out.append(pts[0])
	return out
