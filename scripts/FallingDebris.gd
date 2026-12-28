class_name FallingDebris
extends Node2D

# 철거구역 시그니처 해저드 · 낙하 잔해(map_identity_rework §5 확산, 2026-08-17).
# 구간(x_min~x_max) 안 임의 지점에 주기적으로 콘크리트 덩이가 떨어진다.
# 사이클: 대기 → 예고 0.9s(바닥 그림자 마커 + 천장 먼지) → 낙하(고속) → 잔해 페이드.
# "위를 조심한다"는 수직 위협 · 회피 = 그림자 마커 피하기. 즉사 없음(dmg 1).
# 광과민: 점멸 없음 · 마커는 램프로 진해진다.
#
# 2026-08-20 확장(사용자 "기믹 활용 없음"):
#  - 적도 맞는다(ENEMY_DAMAGE 3) · 유인 처치 전술 성립. 환경 처치 규약(env_killed = XP·점수
#    없음)은 열차(TrainHazard)와 동형.
#  - 발판 착지(2026-08-23 개정 · "관통이 맞아?" 반려): 덩이는 낙하선 위 최상단 발판에서
#    부서진다(관통 폐지). 발판 위 캠퍼는 여전히 위협, 발판 아래는 엄폐처. 마커도 착지면에만.
#    Stage가 맵 platforms에서 자동 파생해 넘긴다(mark_platforms = 착지면 후보).
#
# 사용: MapData "debris_zones" = [{x_min, x_max, interval?, phase?, dmg?}].

enum S { IDLE, TELE, FALL, IMPACT }

const TELE_DUR: float = 0.9
const FALL_SPEED: float = 1050.0
const IMPACT_DUR: float = 0.5
const CHUNK_R: float = 20.0
const BESIDE: float = 62.0           # 덩이와 줄에 매달린 경비가 이만큼은 떨어진다
const ENEMY_DAMAGE: int = 3   # 무거운 덩이 · 정찰/자폭/저격 즉사, 방패병도 크게

var x_min: float = 400.0
var x_max: float = 1200.0
var interval: float = 5.5
var damage: int = 1
var hold: bool = false               # 켜 두면 새로 떨어뜨리지 않는다. 이미 예고한 것은 그대로 떨어진다
var ground_y: float = 600.0
var top_y: float = -40.0
# 낙하선이 지나는 발판들 [{x_min, x_max, y}] · 예고 그림자를 그 표면에도 그린다.
# y 는 발판 두께의 한가운데다. 돌이 닿는 윗면은 거기서 두께의 절반만큼 위다(StageTerrain._build_platform).
const DECK_HALF: float = 12.0
var mark_platforms: Array = []

var _state: int = S.IDLE
var _t: float = 0.0
var _drop_x: float = 0.0
var _chunk_y: float = 0.0
var _land_y: float = 600.0          # 이번 낙하의 착지면 · 낙하선 위 최상단 발판 or 지면
var _hit_done: bool = false
var _hit_enemies: Dictionary = {}   # 이번 낙하에 이미 맞은 적(instance_id) · 중복 타격 방지
var _one_shot: bool = false         # trigger_once · IMPACT 뒤 자기 정리

func setup(cfg: Dictionary, g_y: float, plats: Array = []) -> void:
	x_min = float(cfg.get("x_min", x_min))
	x_max = float(cfg.get("x_max", x_max))
	interval = float(cfg.get("interval", interval))
	damage = int(cfg.get("dmg", 1))
	ground_y = g_y
	_base_y = g_y
	belts = cfg.get("belts", [])
	mark_platforms = plats
	z_index = 2
	add_to_group("falling_debris")
	# 첫 낙하는 이르게(기믹 조기 노출 · 열차·수위·돌풍과 동형).
	# "first"(초)를 주면 그 값이 첫 예고까지의 시간이 된다(phase·2.2 어림을 덮는다 · 14-1 3장은
	# 창이 1.2s라 기존 4.3s 첫 착지로는 기믹이 한 번도 안 나왔다 · 3차 리워크 §11.4).
	if cfg.has("first"):
		_t = interval - float(cfg["first"])
	else:
		_t = interval - float(cfg.get("phase", 0.0)) * interval - 2.2

# 1회성 낙하(sentinel_v2 §9.8 자폭 두 번째 박자 · 2026-09-11) · setup 없이 지정 x·착지면에 바로
# 예고(0.9s) → 낙하 → 충돌 뒤 queue_free. 부모에 add_child한 뒤 부른다(물리 콜백 밖에서).
# plats(발판 목록 · setup의 mark_platforms와 같은 형식)를 주면 낙하선 위 최상단 발판으로 착지면을 올린다:
# 지정 착지면 위에 다른 발판이 있을 때 덩이가 그 발판을 마커 없이 관통해 때리는 것을 막는다(표시 = 판정).
func trigger_once(x: float, land_y: float, plats: Array = []) -> void:
	_one_shot = true
	z_index = 2
	if not is_in_group("falling_debris"):
		add_to_group("falling_debris")
	_state = S.TELE
	_t = 0.0
	_hit_done = false
	_hit_enemies.clear()
	_drop_x = x
	mark_platforms = plats
	_land_y = land_y
	for pe in plats:
		var pd: Dictionary = pe
		if _drop_x >= float(pd.get("x_min", 0.0)) and _drop_x <= float(pd.get("x_max", 0.0)):
			_land_y = minf(_land_y, float(pd.get("y", land_y)) - DECK_HALF)
	ground_y = _land_y
	_base_y = land_y
	SfxPlayer.play_at("debris_near", Vector2(_drop_x, _land_y))

func _ready() -> void:
	material = Fx.material()

func _physics_process(delta: float) -> void:
	if not is_inside_tree():
		return
	_t += delta
	match _state:
		S.IDLE:
			if _t >= interval and not hold:
				_state = S.TELE
				_t = 0.0
				_hit_done = false
				_hit_enemies.clear()
				# 낙하점 · 구간 안 임의 + 플레이어가 구간 안이면 근처로 살짝 유도(위협 체감).
				# 줄을 타고 내려오는 경비의 머리 위는 고르지 않는다. 매달린 적은 비킬 수 없어서, 싸워 보기도 전에 죽는다.
				_drop_x = _pick()
				for i in 6:
					if not _roped(_drop_x):
						break
					_drop_x = _pick()
				# 착지면 = 낙하선 위 최상단 발판(없으면 지면) · 발판 관통 폐지(2026-08-23 사용자
				# "관통이 맞아?"). 덩이는 첫 표면에서 부서진다: 발판 위 = 여전히 위협(캠핑 대책
				# 유지), 발판 아래 = 엄폐처("발판은 짧은 회피 고지" 맵 설계와 정합).
				_land_y = ground_y
				for pe in mark_platforms:
					var pd: Dictionary = pe
					if _drop_x >= float(pd.get("x_min", 0.0)) and _drop_x <= float(pd.get("x_max", 0.0)):
						_land_y = minf(_land_y, float(pd.get("y", ground_y)) - DECK_HALF)
				SfxPlayer.play_at("debris_near", Vector2(_drop_x, _land_y))
		S.TELE:
			Peril.mark(self, _drop_x - CHUNK_R - 26.0, _drop_x + CHUNK_R + 26.0, _land_y)
			if _t >= TELE_DUR:
				_state = S.FALL
				_t = 0.0
				_chunk_y = top_y
		S.FALL:
			Peril.mark(self, _drop_x - CHUNK_R - 26.0, _drop_x + CHUNK_R + 26.0, _land_y)
			_chunk_y += FALL_SPEED * delta
			_check_hit()
			_check_enemy_hits()
			if _chunk_y >= _land_y - 8.0:
				_state = S.IMPACT
				_t = 0.0
				SfxPlayer.play_at("bullet_impact_wall", Vector2(_drop_x, _land_y), -2.0)
				Fx.crumble(get_parent(), Vector2(_drop_x, _land_y), 1.0, FallArt.floors(mark_platforms, _base_y))
		S.IMPACT:
			if _t >= IMPACT_DUR:
				if _one_shot:
					queue_free()
					return
				_state = S.IDLE
				_t = 0.0
	_show_rock()
	queue_redraw()

func _pick() -> float:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p != null and p.global_position.x > x_min and p.global_position.x < x_max and randf() < 0.5:
		return clampf(p.global_position.x + randf_range(-90.0, 90.0), x_min, x_max)
	return randf_range(x_min, x_max)

func _roped(x: float) -> bool:
	return get_tree().get_nodes_in_group("enemy").any(func(n: Node) -> bool:
		var e := n as Enemy
		return e != null and not e.dead and not e.behavior.flies and not e.is_on_floor() and absf(e.global_position.x - x) < BESIDE)

# 이 자리로 곧 떨어지는가. 줄을 타고 내려올 경비가 이것을 묻고 옆으로 비켜 내려온다(StageWaves.free_landing).
func falls_at(x: float) -> bool:
	return _state in [S.TELE, S.FALL] and absf(x - _drop_x) < BESIDE

func _check_hit() -> void:
	if _hit_done:
		return
	var p: Node = get_tree().get_first_node_in_group("player")
	if p == null or not (p is Node2D) or bool(p.get("clear_protect")):
		return
	var pos: Vector2 = (p as Node2D).global_position
	if absf(pos.x - _drop_x) <= CHUNK_R + 12.0 and pos.y > _chunk_y - 30.0 and pos.y < _chunk_y + 70.0:
		_hit_done = true
		if p.has_method("take_hit"):
			p.call("take_hit", damage, false, "떨어지는 잔해")
			SfxPlayer.play_at("spike_hit", pos, 0.0, 1.0, "rock_hit")

# 적 타격(2026-08-20) · 그림자 밑으로 유인해 잡는 전술. TrainHazard._check_enemy_hits와 동형:
# 환경 처치는 env_killed 표식으로 XP·점수를 주지 않는다(해저드로 얻는 것은 안전이지 경험치가
# 아니다 · 2026-08-19 사용자). 치명이 아니면 표식 즉시 해제.
func _check_enemy_hits() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or not (e is Node2D):
			continue
		var en := e as Node2D
		# 일반 Enemy만 · "enemy" 그룹에는 BossSentinel·TutorialDummy도 있다. 속성 없는 노드에
		# bool(null) 크래시(2026-08-20 lab 잔해에서 실측) + 보스가 자기 잔해에 맞는 설계 오류 차단.
		if en.get("enemy_type") == null:
			continue
		if en.get("dead") or en.get("harmless"):
			continue
		if _hit_enemies.has(en.get_instance_id()):
			continue
		var ep: Vector2 = en.global_position
		if absf(ep.x - _drop_x) <= CHUNK_R + 12.0 and ep.y > _chunk_y - 30.0 and ep.y < _chunk_y + 70.0:
			_hit_enemies[en.get_instance_id()] = true
			if en.has_method("take_damage"):
				en.set("env_killed", true)
				en.call("take_damage", ENEMY_DAMAGE, 0)
				if is_instance_valid(en) and not en.get("dead") and not en.get("fuse_lit"):
					en.set("env_killed", false)
				SfxPlayer.play_at("bullet_impact_enemy", ep, -4.0)

const STONE: Color = Color(0.50, 0.48, 0.46)
const RUBBLE_X: PackedFloat32Array = [-4.0, 12.0, -17.0, 22.0, -26.0]
const WARN: Color = Color(1.0, 0.60, 0.25)

# ── 그림 ──────────────────────────────────────────────────
# 예고는 두 곳에서 보인다. 덩이가 떨어져 나올 자리에서는 덩이가 비어져 나와 떨리며 부스러기를 흘리고, 바닥에서는 그림자가 짙어지고 주황 고리가 좁혀 든다.
# 바닥의 표시는 실제로 닿는 면(가장 위 발판이나 지면) 한 곳에만 그린다. 그 아래는 안전하다. 안쪽 고리의 반지름이 요원이 비켜야 하는 폭이다.

const MARK_R: float = 26.0
const FLAT: float = 0.26                 # 바닥에 누운 고리의 눌린 정도
const CRUMBS: int = 6

var from_y: float = NAN                  # 덩이가 떨어져 나오는 높이. 적지 않으면 top_y 다. 이보다 위에서는 덩이를 그리지 않는다
var belts: Array = []                    # 돌을 나르는 벨트의 줄 [[처음, 끝]]. Vector3 의 z 는 구운 방에서의 깊이다. 적으면 덩이가 그 벨트에서 굴러떨어진다
var _base_y: float = 600.0               # 그 방의 지면. 발판에서 굴러 나온 조각이 여기까지 떨어진다
var _rock: MeshInstance2D = null
var _bits: Array[MeshInstance2D] = []

func _source() -> float:
	if belts.is_empty():
		return top_y if is_nan(from_y) else from_y
	# 벨트는 게임 면보다 뒤에 있어서 카메라가 움직이면 밀려 보인다. 떨어지는 줄에서 지금 보이는 높이를 찾는다
	var eye: Vector2 = Depth.eye(self)
	var near: float = INF
	var y: float = top_y
	for b: Array in belts:
		var a: Vector2 = Depth.seen(Vector2(b[0].x, b[0].y), -b[0].z, eye)
		var z: Vector2 = Depth.seen(Vector2(b[1].x, b[1].y), -b[1].z, eye)
		var k: float = clampf(inverse_lerp(a.x, z.x, _drop_x), 0.0, 1.0)
		var off: float = absf(lerpf(a.x, z.x, k) - _drop_x)
		if off < near:
			near = off
			y = lerpf(a.y, z.y, k)
	return y

# 화면의 위 끝(월드 y). 덩이가 나오는 천장이 화면 밖에 있으면 부스러기가 여기서부터 흘러내린다.
func _view_top() -> float:
	var cam: Camera2D = get_viewport().get_camera_2d()
	return cam.get_screen_center_position().y - get_viewport_rect().size.y * 0.5 / maxf(cam.zoom.y, 0.01) if cam != null else -INF

func _kind() -> int:
	return int(absf(_drop_x)) % FallArt.KINDS

# 구운 덩이와 부스러기를 제자리에 놓는다. 구운 그림이 없으면 아무것도 하지 않고 _draw 가 예전 돌을 그린다.
func _show_rock() -> void:
	var up: bool = _state == S.TELE or _state == S.FALL
	if up and _rock == null and FallArt.on():
		_rock = FallArt.put(self, "chunk0_0")
		for i in CRUMBS:
			_bits.append(FallArt.put(self, "bit%d" % (i % 3 + 3), 0.55 + 0.12 * float(i % 4)))
	if _rock == null:
		return
	var src: float = _source()
	_rock.visible = false
	for n in _bits:
		n.visible = false
	if _state == S.TELE:
		var k: float = _t / TELE_DUR
		var out: float = smoothstep(0.0, 0.85, k)
		_rock.visible = src > _view_top() - 40.0
		_rock.position = Vector2(_drop_x + sin(_t * 41.0) * 0.8 * out, src - 15.0 + 16.0 * out + sin(_t * 53.0) * 0.5 * out)
		FallArt.tumble(_rock, _kind(), 0.02, 0.10 * out * (1.0 if _kind() == 1 else -1.0), 1.0, top_y if top_y > 0.0 else FallArt.NOWHERE)
		var start: float = maxf(src, _view_top() - 14.0)
		for i in CRUMBS:
			var t: float = _t - 0.05 - 0.11 * float(i)
			if t > 0.0:
				_bits[i].visible = true
				_bits[i].position = Vector2(_drop_x + sin(float(i) * 2.4 + _drop_x) * 17.0, start + 60.0 * t + 700.0 * t * t)
				_bits[i].rotation = t * (5.0 + float(i)) * (1.0 if i % 2 == 0 else -1.0)
				_bits[i].visible = _bits[i].position.y < _land_y - 3.0
	elif _state == S.FALL:
		# 떨어지는 셈은 화면 밖(top_y)에서 시작한다. 덩이는 그 높이가 제자리에 올 때까지 걸려 있다가 함께 떨어진다
		_rock.visible = src > _view_top() - 40.0 or _chunk_y > src
		_rock.position = Vector2(_drop_x, maxf(_chunk_y, src + 1.0))
		FallArt.tumble(_rock, _kind(), 0.02 + _t * 1.15, (0.10 + _t * 1.5) * (1.0 if _kind() == 1 else -1.0))

func _draw() -> void:
	if _state == S.TELE or _state == S.FALL:
		_mark(_t / TELE_DUR if _state == S.TELE else 1.0)
	if _rock != null:
		if _state == S.TELE:
			_dust_fall(_t / TELE_DUR)
		elif _state == S.FALL:
			_tail(0.42)
		return
	match _state:
		S.TELE:
			for i in 5:
				var f: float = fposmod(_t * 1.6 + float(i) * 0.21, 1.0)
				var at := Vector2(_drop_x + sin(float(i) * 2.4) * 13.0, top_y + 20.0 + 190.0 * f * f)
				if i < 2:
					Fx.shape(self, FxRecipes.K_STEAM, at, Vector2(9.0 + 8.0 * f, 16.0 + 14.0 * f), Color(0.62, 0.60, 0.58, 0.55 * _t / TELE_DUR), 0.12 + 0.75 * f, i * 9 + 4)
				else:
					Fx.shape(self, FxRecipes.K_ROCK, at, Vector2.ONE * (2.4 + 0.7 * float(i % 3)), STONE, f, i * 5)
		S.FALL:
			_tail(0.62)
			# 돌의 눈에 보이는 반지름이 판정 반지름(CHUNK_R)이다.
			Fx.shape(self, FxRecipes.K_ROCK, Vector2(_drop_x, _chunk_y), Vector2.ONE * CHUNK_R * 1.26, STONE, fposmod(_t * 0.9 + _drop_x * 0.013, 1.0), int(absf(_drop_x)) % 61)
		S.IMPACT:
			# 깨진 조각이 잠깐 남았다가 작아지며 사라진다.
			var left: float = 1.0 - smoothstep(0.45, 1.0, _t / IMPACT_DUR)
			for i in 5:
				var r: float = (11.0 - 1.6 * float(i)) * left
				if r > 0.6:
					Fx.shape(self, FxRecipes.K_ROCK, Vector2(_drop_x + RUBBLE_X[i], _land_y - r * 0.55), Vector2(r, r), STONE, 0.13 * float(i), i * 7 + 2)

# 닿을 자리의 그림자와 표시
func _mark(k: float) -> void:
	ring(self, Vector2(_drop_x, _land_y), k)

# 바닥에 누운 그림자와 좁혀 드는 고리. half 는 비켜야 하는 폭의 절반이고 a 는 진하기다.
# 머리 위에서 무엇이 떨어질 때는 모두 이 표시를 쓴다. 무너지는 터널의 바위와 돌무더기(CutMine), 뜨거운 물방울(CondensateDrip)이 그렇다.
static func ring(ci: CanvasItem, at: Vector2, k: float, half: float = MARK_R, a: float = 1.0) -> void:
	var c: Color = WARN
	ci.draw_set_transform(at + Vector2(0.0, -1.0), 0.0, Vector2(1.0, FLAT))
	Fx.band(ci, Vector2.ZERO, 0.0, half + 4.0 + 16.0 * k, Color(0.0, 0.0, 0.01, (0.45 + 0.50 * k) * a), 28)
	Fx.band(ci, Vector2.ZERO, half, half - 15.0, Color(c.r, c.g, c.b, (0.20 + 0.40 * k) * a), 36)
	Fx.band(ci, Vector2.ZERO, half, half + 3.5, Color(c.r, c.g, c.b, (0.55 + 0.45 * k) * a), 36)
	var r: float = lerpf(half + 40.0, half, k)
	if k < 1.0:
		Fx.band(ci, Vector2.ZERO, r, r - 9.0, Color(c.r, c.g, c.b, (0.10 + 0.55 * k) * a), 36)
		Fx.band(ci, Vector2.ZERO, r, r + 3.0, Color(c.r, c.g, c.b, (0.10 + 0.55 * k) * a), 36)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Fx.shape(ci, FxRecipes.K_GLOW, at + Vector2(0.0, -7.0), Vector2(half + 20.0, 26.0), Color(c.r, c.g, c.b, (0.14 + 0.30 * k) * a))

# 덩이가 비어져 나오는 틈에서 흘러내리는 먼지
func _dust_fall(k: float) -> void:
	dust(self, Vector2(_drop_x, maxf(_source(), _view_top() - 10.0)), _t, k)

static func dust(ci: CanvasItem, top: Vector2, t: float, k: float, wide: float = 11.0) -> void:
	for i in 5:
		var f: float = fposmod(t * 1.15 + float(i) * 0.2, 1.0)
		var at := top + Vector2(sin(float(i) * 2.4 + top.x) * wide, 20.0 + 170.0 * f)
		Fx.shape(ci, FxRecipes.K_STEAM, at, Vector2(6.0 + 11.0 * f, 20.0 + 22.0 * f), Color(0.62, 0.59, 0.55, 0.50 * minf(1.0, k * 2.2) * (1.0 - f * f)), 0.15 + 0.7 * f, i * 9 + 4)

# 떨어지는 덩이 뒤로 끌리는 먼지
func _tail(a: float) -> void:
	for i in 3:
		var y: float = _chunk_y - 26.0 - 24.0 * float(i)
		if y > _source():
			Fx.shape(self, FxRecipes.K_STEAM, Vector2(_drop_x + sin(float(i) * 2.1) * 5.0, y), Vector2(17.0 - 3.0 * float(i), 26.0),
				Color(0.60, 0.58, 0.56, a - 0.11 * float(i)), 0.22 + 0.16 * float(i), i * 11 + 6)
