class_name RivalGazeBeam
extends Node2D
# 14-1 P3 · 응시 빔(3차 리워크 §11.4·§11.5 · 2026-09-11). 눈이 모습을 드러내는 창 안에서
# "보는 것이 곧 쏘는 것"을 한 박자로 보여주는 히트스캔. 1·2장 3연 볼리(216px/s · 걷기로 회피)를
# 대체하며, 2연(+0.5s)이라 대시 한 번으로는 풀리지 않는다(무적 0.12 → 재사용 0.56 > 0.5).
#
# 박자: aim(추적 조준선 · 요원을 따라다닌다) → lock() 0.15(선이 굳는다 · 여기서부터 피할 곳이 정해짐)
#       → fire() 히트스캔 1프레임 + 잔광 0.2 → 자기 정리.
# 공정 규약(§11.13 리스크 7): ① 조준선이 최소 0.15s 먼저 굳는다 ② 발판(레이어 1)이 선을 막는다
#   (엄폐가 정직하게 통한다 · 그려진 벽 레이어 8은 막지 않는다) ③ 점멸 없음 · 알파 램프 + 잔광만.
# 판정 = 그린 선분과 요원 몸 중심의 거리 ≤ HIT_R(그린 굵기 BEAM_THICK과 같은 어림).

# 계측 계약(rival_v3_harness_spec §3) · FalseVeil이 중계하고 RivalAudit·RuleSmoke가 읽는다.
signal aimed
signal fired(hit: bool)

const BEAM_LOCK: float = 0.15       # 선이 굳은 뒤 발사까지(공정 하한)
const BEAM_THICK: float = 14.0      # 발사 선 굵기(그린 것 = 판정)
const BEAM_RANGE: float = 900.0     # 최대 사거리
const BEAM_SECOND_DELAY: float = 0.5  # 2연 간격(FalseVeil이 쓰는 값 · 여기 단일 소스)
const BEAM_DAMAGE: int = 1
const AFTERGLOW: float = 0.2        # 잔광
const HIT_R: float = 21.0           # 선분-몸 중심 거리 판정
const BODY_DY: float = -28.0        # 요원 몸 중심(콜라이더 28×56 · 발 기준 −28)

var idx: int = 0                    # 0 = 이번 창의 첫 빔 · 1 = 두 번째
var state: String = "idle"          # idle · aim · lock · glow
var t: float = 0.0
var _from_node: Node2D = null
var _target: Node2D = null
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _blocked: bool = false          # 발판이 선을 막았다(끝점이 그 자리)
var _hit: bool = false

func _ready() -> void:
	z_index = 3
	material = Fx.material()
	add_to_group("rival_beam")
	global_position = Vector2.ZERO

# 추적 조준선 시작 · from에서 target을 향해 매 프레임 끝점을 다시 잡는다.
func aim(from_node: Node2D, target_node: Node2D) -> void:
	_from_node = from_node
	_target = target_node
	state = "aim"
	t = 0.0
	_resolve_line()
	SfxPlayer.play_at("enemy_sniper_charge", _from, -8.0, 1.0, "boss_windup")
	emit_signal("aimed")

# 선 고정 · BEAM_LOCK 뒤 자동 발사.
func lock() -> void:
	if state != "aim":
		return
	_resolve_line()
	state = "lock"
	t = 0.0

func is_locked() -> bool:
	return state == "lock"

func _process(delta: float) -> void:
	t += delta
	match state:
		"aim":
			_resolve_line()
		"lock":
			if t >= BEAM_LOCK:
				fire()
		"glow":
			if t >= AFTERGLOW:
				queue_free()
				return
	queue_redraw()

# 끝점 계산 · 사거리로 자른 뒤 레이어 1(발판·벽)로 레이캐스트해 막히면 그 자리까지만.
func _resolve_line() -> void:
	if _from_node != null and is_instance_valid(_from_node):
		_from = _from_node.global_position
	if _target != null and is_instance_valid(_target):
		var want: Vector2 = _target.global_position + Vector2(0.0, BODY_DY)
		var d: Vector2 = want - _from
		if d.length() > BEAM_RANGE:
			d = d.normalized() * BEAM_RANGE
		_to = _from + d
	_blocked = false
	var world := get_world_2d()
	if world == null:
		return
	var space := world.direct_space_state
	if space == null:
		return
	var q := PhysicsRayQueryParameters2D.create(_from, _to, 1)
	var r: Dictionary = space.intersect_ray(q)
	if not r.is_empty():
		_to = r.get("position", _to)
		_blocked = true

# 히트스캔 1프레임 · 선분과 몸 중심의 거리로 판정(발판에 막힌 뒤의 구간은 선분에 없다).
func fire() -> void:
	if state == "glow":
		return
	state = "glow"
	t = 0.0
	_hit = false
	SfxPlayer.play_at("bullet_impact_wall", _to, -4.0)
	var p := _player()
	if p != null and not bool(p.get("clear_protect")):
		var c: Vector2 = p.global_position + Vector2(0.0, BODY_DY)
		if Geometry2D.get_closest_point_to_segment(c, _from, _to).distance_to(c) <= HIT_R:
			var inv: float = float(p.get("invuln"))
			if p.has_method("take_hit"):
				p.call("take_hit", BEAM_DAMAGE, true)
				if inv <= 0.0:
					_hit = true
	var back: Vector2 = (_from - _to).normalized()
	Fx.muzzle(get_parent(), _from, -back, VIOLET, 1.7)
	Fx.impact(get_parent(), _to, back, Fx.Mat.WALL if _blocked else Fx.Mat.SHIELD, VIOLET, 1.3)
	emit_signal("fired", _hit)
	queue_redraw()

func _player() -> Node2D:
	var tree := get_tree()
	if tree == null:
		return null
	return tree.get_first_node_in_group("player") as Node2D

const VIOLET: Color = Color(0.72, 0.42, 1.0)
const PALE: Color = Color(0.86, 0.66, 1.0)

func _draw() -> void:
	var a: Vector2 = to_local(_from)
	var b: Vector2 = to_local(_to)
	match state:
		"aim":
			# 추적 조준선: 1px 점선과 끝점의 작은 십자. 아직 쏘지 않는다는 뜻이라 가늘고 옅다.
			var gap: Vector2 = (b - a).normalized()
			var far: float = a.distance_to(b)
			var dash := PackedVector2Array()
			var s: float = fposmod(t * 60.0, 14.0)
			while s < far:
				dash.append(a + gap * s)
				dash.append(a + gap * minf(s + 7.0, far))
				s += 14.0
			if dash.size() >= 2:
				draw_multiline(dash, Color(PALE.r, PALE.g, PALE.b, 0.60), 1.0)
			Fx.shape(self, FxRecipes.K_GLOW, b, Vector2(16.0, 16.0), Color(VIOLET.r, VIOLET.g, VIOLET.b, 0.55))
			draw_multiline(PackedVector2Array([b + Vector2(-7.0, 0.0), b + Vector2(-2.0, 0.0), b + Vector2(2.0, 0.0), b + Vector2(7.0, 0.0),
				b + Vector2(0.0, -7.0), b + Vector2(0.0, -2.0), b + Vector2(0.0, 2.0), b + Vector2(0.0, 7.0)]), Color(PALE.r, PALE.g, PALE.b, 0.80), 1.5)
		"lock":
			# 굳은 선: 이어지면서 밝아지고 양끝에 고정 눈금이 선다("여기로 쏜다"). 굵기는 쏠 때의 4분의 1 아래로 둔다.
			var k: float = clampf(t / BEAM_LOCK, 0.0, 1.0)
			draw_line(a, b, Color(PALE.r, PALE.g, PALE.b, 0.65 + 0.35 * k), 1.5 + 1.0 * k + 1.25, true)
			var n: Vector2 = (b - a).normalized().orthogonal() * (6.0 + 5.0 * k)
			draw_line(b - n, b + n, Color(0.97, 0.88, 1.0, 0.90), 2.0)
			draw_line(a - n * 0.6, a + n * 0.6, Color(0.97, 0.88, 1.0, 0.70), 2.0)
			Fx.shape(self, FxRecipes.K_GLOW, a, Vector2.ONE * (20.0 + 22.0 * k), Color(VIOLET.r, VIOLET.g, VIOLET.b, 0.60 + 0.40 * k))
			Fx.shape(self, FxRecipes.K_GLOW, b, Vector2.ONE * (18.0 + 12.0 * k), Color(VIOLET.r, VIOLET.g, VIOLET.b, 0.55 + 0.40 * k))
		"glow":
			# 발사와 잔광: 판정 굵기(BEAM_THICK)를 채운 빛과 하얀 심지가 0.2초 동안 가늘어지며 꺼진다.
			var u: float = clampf(t / AFTERGLOW, 0.0, 1.0)
			var g: float = 1.0 - u
			var len: float = a.distance_to(b)
			draw_line(a, b, Color(VIOLET.r, VIOLET.g, VIOLET.b, 0.55 * g), BEAM_THICK * (0.35 + 0.65 * g) + 1.25, true)
			draw_set_transform((a + b) * 0.5, (b - a).angle(), Vector2.ONE)
			Fx.shape(self, FxRecipes.K_GLOW, Vector2.ZERO, Vector2(len * 0.56, BEAM_THICK * 2.2), Color(VIOLET.r, VIOLET.g, VIOLET.b, 0.60 * g))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_line(a, b, Color(1.0, 0.95, 1.0, g), BEAM_THICK * 0.42 * g + 0.5 + 1.25, true)
			Fx.beam(self, a, b, Color(0.90, 0.72, 1.0, 1.0), u * 0.9)
