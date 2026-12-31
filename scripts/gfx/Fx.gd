class_name Fx
extends Object

# 전투와 환경 이펙트 모음. 어디서든 Fx.explosion(부모, 자리, 반경)처럼 한 줄로 부른다.
# 전부 그림이다. 피해, 판정, 보상, 소리는 부르는 쪽 몫이고 여기서는 아무것도 바꾸지 않는다.
#
# 두 갈래로 나뉜다.
#   1) 터지고 끝나는 이펙트: impact, explosion, enemy_death, land_dust 등. 부모(보통 스테이지)에 붙은
#      FxLayer 하나가 자리를 돌려쓰며 그린다. 같은 종류는 몇 개가 떠도 그리기 호출이 한 번이다.
#   2) 노드에 붙어 다니는 그림: 탄, 총구 불빛, 픽업, 김처럼 제 _draw에서 Fx.shape()로 그린다.
#      그 노드의 material에 Fx.material()을 걸어야 한다. 사각형이라 이웃한 것끼리 저절로 묶여 그려진다.
# 갈래마다 재질이 하나씩이고(fx.gdshader, fx_burst.gdshader) 모양을 그리는 셈은 fx_shapes.gdshaderinc를 같이 쓴다.
# 새 모양이 필요하면 거기에 종류를 하나 더하고, 터지는 이펙트라면 FxRecipes에 조립법을 적는다.
# FIRE, RING, STAR는 1)에서만, BOLT, EBOLT, DISC, ORB, MISSILE, CROSS, ROCK, DROP, FLAME, JET, BUBBLE은 2)에서만 그려진다.
#
# 화면 효과를 끈 사람(GameState.screen_fx_enabled)에게는 번쩍이는 빛만 옅어지고 모양과 반경은 그대로 보인다.

const STEEL: Color = Color(0.42, 0.45, 0.52)
const ENEMY_ACCENT: Color = Color(0.85, 0.38, 0.34)   # 경비 유닛 적갈 계열
const ELITE_ACCENT: Color = Color(0.72, 0.42, 1.0)    # 엘리트 바이올렛
const ROBOT_ACCENT: Color = Color(0.46, 0.47, 0.52)    # 로봇의 잿빛 강판. 사람의 붉은 방호복 조각이 튀면 안 된다
const SPARK_HOT: Color = Color(1.0, 0.85, 0.45)
const PLAYER_HURT: Color = Color(1.0, 0.45, 0.40)
const DUST: Color = Color(0.60, 0.60, 0.62, 0.42)
const PLAYER_SHOT: Color = Color(1.0, 0.86, 0.40)     # 요원 탄 노랑
const ENEMY_SHOT: Color = Color(1.0, 0.12, 0.66)      # 적 탄 진한 분홍. 경비의 옷과도 옛 VEIL 의 보라와도 비슷한 만큼 멀다(EnemyBullet.paint)
const ENEMY_FLASH: Color = Color(1.0, 0.56, 0.20)     # 적 총구 불빛 주황(탄의 분홍과 갈라 둔다)
const DASH_SKY: Color = Color(0.44, 0.85, 1.0)
const AIR: Color = Color(0.78, 0.90, 1.0)
const WAKE: Color = Color(0.68, 0.74, 0.80)          # 대시가 끌고 가는 공기와 먼지
const XP_GREEN: Color = Color(0.40, 0.95, 0.60)
const SHIELD_STEEL: Color = Color(0.74, 0.88, 1.0)
const ARC_BLUE: Color = Color(0.66, 0.80, 1.0)      # 전기의 청백. 대시 하늘색과 갈라 둔다

# 맞은 자리의 재질. 벽은 돌가루와 불티, 금속은 불티만, 살은 짙은 조각, 방패는 튕겨 낸 막이 보인다.
enum Mat { WALL, METAL, FLESH, SHIELD }

const _SHADER: Shader = preload("res://assets/shaders/fx.gdshader")
const _SHADER_BURST: Shader = preload("res://assets/shaders/fx_burst.gdshader")
const _NOISE: Texture2D = preload("res://assets/fx/fx_noise.png")

static var _mat: ShaderMaterial = null
static var _mat_burst: ShaderMaterial = null
static var _dot: ImageTexture = null
static var _layer_ref: WeakRef = null
static var _layer_host: int = 0
# 탄이 닿은 자리(세계 좌표). Bullet이 피해를 넣기 직전에 적어 두면 hit_sparks가 몸 한가운데가 아니라
# 실제로 닿은 높이에서 불꽃을 튀긴다. INF면 모르는 상태다.
static var contact: Vector2 = Vector2.INF
# hit_sparks가 불릴 때마다 늘어난다. Bullet이 "맞은 쪽이 스스로 불꽃을 그렸는지"를 이 값으로 안다.
static var hit_serial: int = 0
# 이번 틱에 솟은 불덩이들(xy 자리, z 닿는 거리). 쓰러진 몸이 불에 휩싸였는지를 in_fire로 묻는다.
static var _fires: Array[Vector3] = []
static var _fires_at: int = -1

# ── 바탕 ─────────────────────────────────────────────────────

static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = _SHADER
		_mat.set_shader_parameter("noise_tex", _NOISE)
	return _mat

# FxLayer의 MultiMesh만 쓰는 재질.
static func burst_material() -> ShaderMaterial:
	if _mat_burst == null:
		_mat_burst = ShaderMaterial.new()
		_mat_burst.shader = _SHADER_BURST
		_mat_burst.set_shader_parameter("noise_tex", _NOISE)
	return _mat_burst

# 부모에 붙은 이펙트 층. 없으면 만든다. 부모가 화면에 없으면 null.
static func layer(parent: Node) -> FxLayer:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return null
	if _layer_ref != null and _layer_host == parent.get_instance_id():
		var cached: FxLayer = _layer_ref.get_ref() as FxLayer
		if cached != null and cached.is_inside_tree():
			return cached
	var l: FxLayer = parent.get_node_or_null(^"FxLayer") as FxLayer
	if l == null:
		l = FxLayer.new()
		parent.add_child(l)
	_layer_ref = weakref(l)
	_layer_host = parent.get_instance_id()
	return l

# 스테이지에 들어설 때 한 번 불러 이펙트 층을 미리 만들어 둔다. 셰이더 컴파일은 ShaderWarm이 게임이 뜰 때 끝낸다.
static func warm(parent: Node) -> void:
	layer(parent)

# 보통 그리기와 빛 그리기를 한 노드에서 섞을 수 없어서(재질이 노드마다 하나다) 빛만 그릴 자식을 하나 단다.
# paint는 그 자식을 받아 Fx.shape(자식, ...)로 그리는 함수다. 부모가 다시 그릴 때 자식의 queue_redraw도 함께 부른다.
static func canvas(host: Node2D, paint: Callable, z: int = 0) -> Node2D:
	var n := Node2D.new()
	n.name = "FxCanvas"
	n.material = material()
	n.z_index = z
	n.draw.connect(paint.bind(n))
	host.add_child(n)
	return n

# 제 _draw에서 부르는 그리기. half는 반너비와 반높이(px), u는 진행도 0~1, seed_q는 0~63의 무늬 번호다.
# cut은 위(x)와 아래(y)에서 그리지 않을 몫(0~1)이다. 관에서 나오거나 바닥에 닿아 잘리는 물처럼 모양을 줄이지 않고 끊을 때 쓴다.
static func shape(ci: CanvasItem, kind: int, center: Vector2, half: Vector2, col: Color, u: float = 0.0, seed_q: int = 0, cut: Vector2 = Vector2.ZERO) -> void:
	assert(kind != FxRecipes.K_FIRE and kind != FxRecipes.K_RING and kind != FxRecipes.K_STAR, "이 종류는 FxLayer 이펙트에서만 그려진다")
	var px: int = clampi(int(maxf(half.x, half.y) * 0.5), 0, 63)
	var pack: int = clampi(int(u * 63.0), 0, 63) + 64 * (seed_q & 63) + 4096 * px
	if _dot == null:
		_dot = ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8))
	# 좌표에 값을 실어 보내는 것이 목적이라 1px 그림을 깐다. 여기에 잡음 그림을 그대로 깔면 엔진이 그 그림의
	# "되풀이" 설정을 꺼 버려서, 셰이더가 읽는 잡음까지 가장자리 한 값으로 굳는다(GLES3는 설정이 그림마다 하나다).
	var keep: float = 1.0 - cut.x - cut.y
	if keep <= 0.0:
		return
	var src := Rect2(Vector2(float(kind) * 4.0 - 1.0, float(pack) * 4.0 - 1.0 + 2.0 * cut.x), Vector2(2.0, 2.0 * keep))
	ci.draw_texture_rect_region(_dot, Rect2(center - half + Vector2(0.0, half.y * 2.0 * cut.x), Vector2(half.x * 2.0, half.y * 2.0 * keep)), src, col, false, false)

# 총알의 그림이 보이는 총구에서 판정의 선으로 모이는 길. off 는 총구가 그 선에서 벗어난 만큼, u 는 모이는 구간을 지나온 비율이다.
static func merge(off: Vector2, u: float) -> Vector2:
	return off * (1.0 - smoothstep(0.0, 1.0, u))

# 두 점을 잇는 꺾인 전기 한 가닥을 제 _draw에서 그린다. sway는 옆으로 벗어나는 폭(px)이고, form이 바뀌면 모양이 바뀐다.
# 밝기는 부르는 쪽이 준 그대로 흔들리지 않는다. 모양은 초당 열 번쯤 바꿔도 되지만 밝기 변화는 초당 3회를 넘기지 않는다.
static func bolt(ci: CanvasItem, a: Vector2, b: Vector2, sway: float, col: Color, form: int) -> void:
	ci.draw_set_transform((a + b) * 0.5, (b - a).angle(), Vector2.ONE)
	shape(ci, FxRecipes.K_ARC, Vector2.ZERO, Vector2(a.distance_to(b) * 0.5, sway), col, float(posmod(form * 5, 64)) / 63.0, posmod(form * 13, 64))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# 두 점을 잇는 광선 한 줄(하얀 심지 3px, 번짐 12px)을 제 _draw에서 그린다. u가 커지면 가늘어지며 꺼진다.
static func beam(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, u: float = 0.0) -> void:
	ci.draw_set_transform((a + b) * 0.5, (b - a).angle(), Vector2.ONE)
	shape(ci, FxRecipes.K_BEAM, Vector2.ZERO, Vector2(a.distance_to(b) * 0.5, 12.0), col, u)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# 가운데가 밝고 양옆으로 half px만큼 번지는 가는 빛줄기를 제 _draw에서 그린다. 켜져 있기만 한 탐지선처럼 광선(beam)보다 약한 빛에 쓴다.
static func thread(ci: CanvasItem, a: Vector2, b: Vector2, half: float, col: Color, core: float = 1.2) -> void:
	var n: Vector2 = (b - a).normalized().orthogonal() * half
	var mid := Color(col.r, col.g, col.b, col.a * 0.45)
	var gone := Color(col.r, col.g, col.b, 0.0)
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), PackedInt32Array([0, 1, 2, 1, 3, 2, 2, 3, 4, 3, 5, 4]),
		PackedVector2Array([a - n, b - n, a, b, a + n, b + n]), PackedColorArray([gone, gone, mid, mid, gone, gone]))
	ci.draw_line(a, b, Color(minf(1.0, col.r + 0.25), minf(1.0, col.g + 0.25), minf(1.0, col.b + 0.25), col.a), core + 1.25, true)

# 한쪽 끝만 밝고 반대쪽으로 스러지는 둥근 띠를 제 _draw에서 그린다. r_edge가 밝은 쪽 반지름이라 판정 반경을 정확히 보여 줄 때 쓴다.
static func band(ci: CanvasItem, at: Vector2, r_edge: float, r_fade: float, col: Color, seg: int = 48) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var gone := Color(col.r, col.g, col.b, 0.0)
	for i in seg + 1:
		var v := Vector2.from_angle(TAU * float(i) / float(seg))
		pts.append(at + v * r_edge)
		pts.append(at + v * r_fade)
		cols.append(col)
		cols.append(gone)
		if i < seg:
			var k: int = i * 2
			idx.append_array(PackedInt32Array([k, k + 1, k + 2, k + 1, k + 3, k + 2]))
	# draw_polygon은 구멍 뚫린 고리를 삼각형으로 나누지 못해 아무것도 그리지 않는다. 나눈 삼각형을 그대로 넘긴다.
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, cols)

# 해로운 구역을 옅게 채우는 네모 빛을 제 _draw에서 그린다. 가장자리 soft 만큼은 스르르 사라져 네모가 비치지 않는다.
# from 이 짙은 쪽 변의 가운데이고 to 가 옅은 쪽 변의 가운데다. half 는 그 변의 반길이다.
static func haze(ci: CanvasItem, from: Vector2, to: Vector2, half: float, near: Color, far: Color, soft: float) -> void:
	var dirv: Vector2 = from.direction_to(to)
	var side := Vector2(-dirv.y, dirv.x)
	var far_len: float = from.distance_to(to)
	var along: Array[float] = [0.0, minf(soft, far_len * 0.45), maxf(far_len - soft, far_len * 0.55), far_len]
	var across: Array[float] = [-half, -maxf(half - soft, half * 0.3), maxf(half - soft, half * 0.3), half]
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in 4:
		for j in 4:
			var col: Color = near.lerp(far, along[i] / maxf(far_len, 0.001))
			if i == 0 or i == 3 or j == 0 or j == 3:
				col.a = 0.0
			pts.append(from + dirv * along[i] + side * across[j])
			cols.append(col)
			if i < 3 and j < 3:
				var k: int = i * 4 + j
				idx.append_array(PackedInt32Array([k, k + 1, k + 4, k + 1, k + 5, k + 4]))
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, cols)

# 자리 아래에 있는 바닥까지의 거리. 읽기만 하므로 물리에 영향이 없다. 없으면 NO_GROUND.
static func ground_below(parent: Node, at: Vector2, reach: float) -> float:
	var ci := parent as CanvasItem
	if ci == null or not ci.is_inside_tree():
		return FxLayer.NO_GROUND
	var space: PhysicsDirectSpaceState2D = ci.get_world_2d().direct_space_state
	if space == null:
		return FxLayer.NO_GROUND
	var q := PhysicsRayQueryParameters2D.create(at + Vector2(0.0, -3.0), at + Vector2(0.0, reach), 1)
	var hit: Dictionary = space.intersect_ray(q)
	if hit.is_empty():
		return FxLayer.NO_GROUND
	return maxf(0.0, (hit["position"] as Vector2).y - at.y)

# 빠르게 나는 것은 한 프레임에 몇십 픽셀을 움직인다. 그래서 부딪힌 줄 알았을 때는 이미 벽이나 발판 속에 들어가 있다.
# 그 자리에 불이나 연기를 두면 발판 밑에 깔린다. 아래 둘은 파고든 자리에서 겉면을 되찾는다.

# 딛는 면(윗면)의 높이. 떨어진 것이 발판의 모서리만 스쳐도 찾도록 양옆도 본다. 없으면 NAN 이다.
static func floor_near(parent: Node, at: Vector2, vel: Vector2, side: float = 7.0) -> float:
	var ci := parent as CanvasItem
	if ci == null or not ci.is_inside_tree():
		return NAN
	var space: PhysicsDirectSpaceState2D = ci.get_world_2d().direct_space_state
	if space == null:
		return NAN
	var up: float = clampf(vel.length() * 0.06, 16.0, 60.0)
	for dx in [0.0, -side, side]:
		var x: float = at.x + float(dx)
		var q := PhysicsRayQueryParameters2D.create(Vector2(x, at.y - up), Vector2(x, at.y + 16.0), 1)
		var hit: Dictionary = space.intersect_ray(q)
		if not hit.is_empty() and (hit["normal"] as Vector2).y < -0.7:
			return (hit["position"] as Vector2).y
	return NAN

# 날아온 길을 되짚어 처음 닿은 겉면의 자리. 찾지 못하면 있던 자리 그대로다.
static func touch_point(parent: Node, at: Vector2, vel: Vector2) -> Vector2:
	var ci := parent as CanvasItem
	if ci == null or not ci.is_inside_tree() or vel.length_squared() < 1.0:
		return at
	var space: PhysicsDirectSpaceState2D = ci.get_world_2d().direct_space_state
	if space == null:
		return at
	var way: Vector2 = vel.normalized()
	var q := PhysicsRayQueryParameters2D.create(at - way * clampf(vel.length() * 0.06, 16.0, 60.0), at + way * 12.0, 1)
	var hit: Dictionary = space.intersect_ray(q)
	return at if hit.is_empty() else hit["position"] as Vector2

# ── 사격과 명중 ──────────────────────────────────────────────

# 총구 불빛. dir은 쏘는 방향이다. 요원처럼 움직이는 총구에는 FxSprite를 붙여 쓴다.
static func muzzle(parent: Node, at: Vector2, dir: Vector2, col: Color = PLAYER_SHOT, scl: float = 1.0) -> void:
	var l: FxLayer = layer(parent)
	if l != null:
		l.spawn(FxRecipes.R.MUZZLE, at, scl, dir.angle(), col)

# 쏘는 순간 끝까지 닿는 총의 궤적(저격).
static func tracer(parent: Node, from: Vector2, to: Vector2, col: Color = ENEMY_SHOT) -> void:
	var l: FxLayer = layer(parent)
	if l != null and from.distance_squared_to(to) > 1.0:
		l.spawn(FxRecipes.R.BEAM, from, from.distance_to(to), (to - from).angle(), col)

# 맞은 자리. out은 튀어나오는 쪽(보통 탄이 온 쪽)이다.
static func impact(parent: Node, at: Vector2, out: Vector2, mat: int = Mat.WALL, col: Color = Color.WHITE, scl: float = 1.0) -> void:
	var l: FxLayer = layer(parent)
	if l == null:
		return
	var id: int = FxRecipes.R.HIT_WALL
	match mat:
		Mat.METAL:
			id = FxRecipes.R.HIT_METAL
		Mat.FLESH:
			id = FxRecipes.R.HIT_FLESH
		Mat.SHIELD:
			id = FxRecipes.R.HIT_SHIELD
	l.spawn(id, at, scl, out.angle(), col)

# ── 폭발 ─────────────────────────────────────────────────────

static func _note_fire(at: Vector2, reach: float) -> void:
	var now: int = Engine.get_physics_frames()
	if now != _fires_at:
		_fires.clear()
		_fires_at = now
	_fires.append(Vector3(at.x, at.y, reach))

# 방금 솟은 불덩이가 이 자리까지 닿는가.
static func in_fire(at: Vector2) -> bool:
	if Engine.get_physics_frames() - _fires_at > 1:
		return false
	for one in _fires:
		if at.distance_to(Vector2(one.x, one.y)) <= one.z:
			return true
	return false

# radius는 피해 반경이다. 충격파 고리가 정확히 이 반지름까지 펴진다.
static func explosion(parent: Node, at: Vector2, radius: float, tint: Color = Color.WHITE, delay: float = 0.0) -> void:
	var l: FxLayer = layer(parent)
	if l == null:
		return
	if delay <= 0.0:
		_note_fire(at, radius + 30.0)          # 피해는 발에서 재고 그을음은 몸 가운데에서 잰다. 그 차이만큼 넉넉히 본다
	var ground: float = ground_below(parent, at, radius * 0.75)
	var turn: float = l.rng().randf() * TAU
	l.spawn(FxRecipes.R.BLAST_BACK, at, radius / 100.0, 0.0, tint, ground, null, delay)
	l.spawn(FxRecipes.R.BLAST, at, radius / 100.0, turn, tint, ground, null, delay)

# 큰 기계가 통째로 터지는 연쇄 폭발. 가운데가 먼저 터지고 둘레 여섯 곳이 0.45초 동안 이어 터진다.
# reach는 눈에 보이는 크기일 뿐이고 피해 범위와는 상관없다. 자리는 정해져 있어 난수를 쓰지 않는다.
static func chain_blast(parent: Node, at: Vector2, reach: float = 300.0) -> void:
	# 바닥 가까이에서 터지면 불덩이를 들어 올린다. 그러지 않으면 절반이 땅속에 그려진다
	var low: float = at.y + ground_below(parent, at, reach)
	explosion(parent, Vector2(at.x, minf(at.y, low - reach * 0.26)), reach * 0.80)
	shockwave(parent, at, reach * 2.6, Color(1.0, 0.56, 0.26))
	for i in 6:
		var a: float = -0.5 + float(i) * 2.399
		var far: float = reach * (0.42 + 0.13 * float(i % 3))
		var wide: float = reach * (0.46 - 0.03 * float(i))
		var to: Vector2 = at + Vector2(cos(a), sin(a) * 0.62) * far
		explosion(parent, Vector2(to.x, minf(to.y, low - wide * 0.36)), wide, Color.WHITE, 0.07 + 0.07 * float(i))

static func shockwave(parent: Node, at: Vector2, radius: float, col: Color = Color.WHITE) -> void:
	var l: FxLayer = layer(parent)
	if l != null:
		l.spawn(FxRecipes.R.RING, at, radius / 100.0, 0.0, col, ground_below(parent, at, radius * 0.75))

# ── 움직임 ───────────────────────────────────────────────────

# 대시가 남기는 바람 줄기. at은 발 자리, dir은 +1이나 -1.
# 대시가 지나간 자리. 찢긴 공기가 길게 풀어진다. jet 은 발목 분사구를 단 대시(dash_boost)의 뜨거운 줄기다.
static func dash_trail(parent: Node, at: Vector2, dir: int, on_floor: bool, jet: bool = false) -> void:
	var l: FxLayer = layer(parent)
	if l != null:
		l.spawn(FxRecipes.R.DASH, at, 1.0, 0.0 if dir >= 0 else FxRecipes.LEFT, WAKE, 0.0 if on_floor else FxLayer.NO_GROUND)
		if jet:
			l.spawn(FxRecipes.R.DASH_JET, at, 1.0, 0.0 if dir >= 0 else FxRecipes.LEFT, Color.WHITE, 0.0)

# 대시로 박차고 나간 자리. on_floor 면 바닥의 먼지가 뒤로 밀려나고, 떠 있으면 발밑의 공기만 밀린다.
static func dash_kick(parent: Node, feet: Vector2, dir: int, on_floor: bool) -> void:
	var l: FxLayer = layer(parent)
	if l != null:
		var tone: Color = Color(DUST.r, DUST.g, DUST.b, 1.0) if on_floor else Color(AIR.r, AIR.g, AIR.b, 0.20)
		l.spawn(FxRecipes.R.DASH_KICK, feet, 1.0, 0.0 if dir >= 0 else FxRecipes.LEFT, tone, 0.0 if on_floor else FxLayer.NO_GROUND)

# 착지 먼지. strength 0~1(낙하 속도 비례).
static func land_dust(parent: Node, pos: Vector2, strength: float = 0.6) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var l: FxLayer = layer(parent)
	if l != null:
		l.spawn(FxRecipes.R.DUST_LAND, pos, 0.85 + 0.55 * strength, 0.0, Color(DUST.r, DUST.g, DUST.b, 0.75 + 0.25 * strength), 0.0)

# 급정지 먼지. dir은 달리던 방향이고 먼지는 그쪽으로 밀려 나간다.
static func skid_dust(parent: Node, pos: Vector2, dir: int) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var l: FxLayer = layer(parent)
	if l != null:
		l.spawn(FxRecipes.R.DUST_SKID, pos + Vector2(float(dir) * 4.0, 0.0), 1.0, 0.0 if dir >= 0 else PI, Color(DUST.r, DUST.g, DUST.b, 0.85), 0.0)

static func air_jump(parent: Node, feet: Vector2, col: Color = AIR) -> void:
	var l: FxLayer = layer(parent)
	if l != null:
		l.spawn(FxRecipes.R.AIR_JUMP, feet, 1.0, 0.0, col)

# 활강하는 날개 끝에서 풀리는 공기. going 은 나아가는 쪽이다.
static func glide_wisp(parent: Node, at: Vector2, going: Vector2, col: Color = AIR) -> void:
	var l: FxLayer = layer(parent)
	if l != null:
		l.spawn(FxRecipes.R.GLIDE, at, 1.0, going.angle(), col)

# ── 환경 ─────────────────────────────────────────────────────

# 끊어진 전선이나 과열된 기계에서 쏟아지는 불티.
static func spark_shower(parent: Node, at: Vector2, scl: float = 1.0, col: Color = SPARK_HOT) -> void:
	var l: FxLayer = layer(parent)
	if l != null:
		l.spawn(FxRecipes.R.SHOWER, at, scl, 0.0, col)

static func steam_puff(parent: Node, at: Vector2, dir: Vector2 = Vector2.UP, scl: float = 1.0, col: Color = Color(0.86, 0.90, 0.95)) -> void:
	var l: FxLayer = layer(parent)
	if l != null:
		l.spawn(FxRecipes.R.STEAM, at, scl, dir.angle(), col)

static func smoke_pop(parent: Node, at: Vector2, scl: float = 1.0, col: Color = Color(0.30, 0.29, 0.31), ground: float = FxLayer.NO_GROUND) -> void:
	var l: FxLayer = layer(parent)
	if l != null:
		l.spawn(FxRecipes.R.SMOKE_POP, at, scl, 0.0, col, ground)

static func electric_arc(parent: Node, from: Vector2, to: Vector2, col: Color = ARC_BLUE) -> void:
	var l: FxLayer = layer(parent)
	if l != null and from.distance_squared_to(to) > 1.0:
		l.spawn(FxRecipes.R.ARC, from, from.distance_to(to), (to - from).angle(), col)

# 물이 바닥을 때린 자리. at은 바닥 위의 점이다.
static func splash(parent: Node, at: Vector2, scl: float = 1.0, col: Color = Color(0.62, 0.92, 1.0)) -> void:
	var l: FxLayer = layer(parent)
	if l != null:
		l.spawn(FxRecipes.R.SPLASH, at, scl, 0.0, col, 0.0)

# 무거운 덩이가 바닥에 부딪혀 깨지는 자리. at은 바닥 위의 점이다. 전역 난수를 쓰지 않는다.
static func rubble(parent: Node, at: Vector2, scl: float = 1.0, col: Color = Color(0.50, 0.48, 0.45)) -> void:
	var l: FxLayer = layer(parent)
	if l == null:
		return
	l.spawn(FxRecipes.R.DUST_LAND, at, 1.55 * scl, 0.0, Color(DUST.r, DUST.g, DUST.b, 1.0), 0.0)
	l.spawn(FxRecipes.R.SMOKE_POP, at + Vector2(0.0, -10.0), 0.75 * scl, 0.0, Color(0.36, 0.35, 0.35), 10.0)
	l.spawn(FxRecipes.R.SHARDS, at + Vector2(0.0, -7.0), 1.1 * scl, 0.0, col, 7.0)

# 콘크리트 덩이가 바닥에 부딪혀 깨진 자리. 구운 조각이 튀어 구르고(FallArt.scatter) 먼지가 바닥을 타고 퍼진다. 구운 그림이 없으면 rubble 과 같다.
# rides 를 주면 조각이 그 노드(달리는 열차의 지붕)를 타고 간다.
static func crumble(parent: Node, at: Vector2, scl: float = 1.0, on_what: PackedVector3Array = PackedVector3Array(), rides: Node = null) -> void:
	if not FallArt.on():
		rubble(parent, at, scl)
		return
	var l: FxLayer = layer(parent)
	if l == null:
		return
	l.spawn(FxRecipes.R.DUST_ROLL, at, 1.0 * scl, 0.0, Color(DUST.r, DUST.g, DUST.b, 1.0), 0.0)
	l.spawn(FxRecipes.R.DUST_LAND, at, 1.3 * scl, 0.0, Color(DUST.r, DUST.g, DUST.b, 0.8), 0.0)
	var bits: Node2D = FallArt.scatter(parent if rides == null else rides, at, on_what, scl)
	if bits != null and rides != null:
		(bits as FallArt.Bits).ride()

# 부서져 흩어지는 조각. ground를 주면 바닥에서 튄다.
static func shards(parent: Node, at: Vector2, col: Color = STEEL, scl: float = 1.0, ground: float = FxLayer.NO_GROUND) -> void:
	var l: FxLayer = layer(parent)
	if l != null:
		l.spawn(FxRecipes.R.SHARDS, at, scl, 0.0, col, ground)

# ── 보상 ─────────────────────────────────────────────────────

static func pickup(parent: Node, at: Vector2, col: Color = XP_GREEN, scl: float = 1.0) -> void:
	var l: FxLayer = layer(parent)
	if l != null:
		l.spawn(FxRecipes.R.PICKUP, at, scl, 0.0, col)

# 몸을 감싸고 오르는 빛. who를 따라다닌다(who의 원점이 발이다).
static func level_up(parent: Node, who: Node2D, col: Color = XP_GREEN) -> void:
	var l: FxLayer = layer(parent)
	if l != null and who != null and is_instance_valid(who):
		l.spawn(FxRecipes.R.LEVEL, Vector2.ZERO, 1.0, 0.0, col, FxLayer.NO_GROUND, who)

# ── 처치 ─────────────────────────────────────────────────────

# 몸이 강판 조각으로 터져 흩어진다. 엘리트는 바이올렛 고리가, 황금은 금빛 조각이 더해진다.
static func enemy_death(parent: Node, at: Vector2, elite: bool = false, shiny: bool = false, robot: bool = false) -> void:
	var l: FxLayer = layer(parent)
	if l == null:
		return
	_note_fire(at, 60.0)
	var ground: float = ground_below(parent, at, 90.0)
	var accent: Color = ROBOT_ACCENT if robot else ENEMY_ACCENT
	if elite:
		accent = ELITE_ACCENT
	if shiny:
		accent = Color(1.0, 0.82, 0.36)
	l.spawn(FxRecipes.R.DEATH, at, 1.25 if elite else 1.0, l.rng().randf() * TAU, Color.WHITE, ground)
	l.spawn(FxRecipes.R.SHARDS, at, 1.0, 0.0, STEEL, ground)
	l.spawn(FxRecipes.R.SHARDS, at, 1.1 if elite else 0.9, 0.0, accent, ground)
	if elite:
		l.spawn(FxRecipes.R.RING, at, 0.92, 0.0, ELITE_ACCENT)
	elif shiny:
		l.spawn(FxRecipes.R.PICKUP, at, 1.8, 0.0, accent)

# ── 예전 이름 ────────────────────────────────────────────────
# Enemy와 Stage가 부르는 이름과 인자를 그대로 둔다.

# 타격 불꽃. from_dir은 탄이 날아가던 방향(+1 우, -1 좌, 0 = 폭발이나 빗나간 저격처럼 사방으로).
static func hit_sparks(parent: Node, pos: Vector2, from_dir: int = 0, col: Color = SPARK_HOT) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	hit_serial += 1
	var l: FxLayer = layer(parent)
	if l == null:
		return
	if from_dir == 0:
		l.spawn(FxRecipes.R.SPARKS, pos, 1.0, 0.0, col)
		return
	var at: Vector2 = pos + Vector2(-float(from_dir) * 8.0, 0.0)
	if contact.is_finite() and contact.distance_squared_to(pos) < 90.0 * 90.0:
		at.y = contact.y
	l.spawn(FxRecipes.R.HIT_METAL, at, 1.0, PI if from_dir > 0 else 0.0, Color.WHITE)

static func death_burst(parent: Node, pos: Vector2, elite: bool = false, shiny: bool = false, robot: bool = false) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	# 지상 적은 원점이 발이라 그대로 터뜨리면 절반이 바닥에 묻힌다. 발이 바닥에 닿아 있으면 몸 가운데로 올린다.
	var at: Vector2 = pos
	if ground_below(parent, pos + Vector2(0.0, -2.0), 12.0) < 900.0:
		at.y -= 25.0
	enemy_death(parent, at, elite, shiny, robot)

# 처치 히트스톱. 엘리트나 황금처럼 "무게 있는" 처치만 아주 짧게 시간을 문다.
# 기존 슬로모(hp T3 피격, 보스 격파 비트)와 겹치지 않게 time_scale이 정상일 때만.
static func kill_hitstop(tree: SceneTree) -> void:
	if tree == null or Engine.time_scale < 0.9:
		return
	Engine.time_scale = 0.12
	tree.create_timer(0.05, true, false, true).timeout.connect(func() -> void:
		# 복원은 "아직 히트스톱 값일 때"만 한다. 그 사이 다른 슬로모(hp T3 등)가 걸렸으면 존중.
		if absf(Engine.time_scale - 0.12) < 0.01:
			Engine.time_scale = 1.0)
