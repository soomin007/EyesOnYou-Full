class_name FxRecipes
extends Object

# 이펙트 한 종류를 메시 한 장으로 조립한다. 조각 하나가 사각형 하나이고, 조각이 언제 태어나 어디로 날아가
# 어떤 모양으로 사라지는지는 정점 값에 실린다. 움직임은 assets/shaders/fx_burst.gdshader 가 나이만 보고 계산하므로
# 스크립트는 매 프레임 나이만 넘기면 된다(폭발 하나가 조각 60개여도 스크립트 비용은 하나 몫이다).
#
# 정점에 싣는 값
#   VERTEX  속도(px/s, 크기 1 기준)
#   UV      모서리(-1..1) + 4 * (종류, 가로세로비 5비트 + 깃발 5비트 + 조각 번호)
#   COLOR   색과 세기
#   CUSTOM0 시작 자리 x y, 공기 저항, 아래로 당기는 힘
#   CUSTOM1 태어나는 때, 수명, 크기(시작, 끝). 줄기(STREAK)는 반길이와 반두께다
#
# 색을 부르는 쪽에서 정하는 종류는 여기서 하얀색으로 두고 인스턴스 색을 곱한다.

const K_GLOW: int = 0
const K_CORE: int = 1
const K_SMOKE: int = 2
const K_FIRE: int = 3
const K_RING: int = 4
const K_STREAK: int = 5
const K_SHARD: int = 6
const K_FLARE: int = 7
const K_ARC: int = 8
const K_BEAM: int = 9
const K_BOLT: int = 10
const K_EBOLT: int = 11
const K_GEM: int = 12
const K_DISC: int = 13
const K_STEAM: int = 14
const K_SHIELD: int = 15
const K_STAR: int = 16
const K_BUBBLE: int = 17
const K_ORB: int = 18
const K_MISSILE: int = 19
const K_CROSS: int = 20
const K_ROCK: int = 21
const K_DROP: int = 22
const K_FLAME: int = 23
const K_JET: int = 24
const K_WIND: int = 25

const F_GROUND: int = 1
const F_FLASH: int = 2
const F_WORLD: int = 4
const F_STICK: int = 8
const F_EVEN: int = 16

# 이펙트 종류. 순서가 곧 같은 층에서 그리는 순서다(뒤에 있을수록 위).
enum R {
	# 인물 뒤
	BLAST_BACK, DUST_LAND, DUST_SKID, AIR_JUMP, GLIDE, DASH, STEAM,
	# 인물 앞
	SMOKE_POP, BLAST, DEATH, SHARDS, HIT_WALL, HIT_METAL, HIT_FLESH, HIT_SHIELD, SPARKS, SHOWER,
	SPLASH, MUZZLE, RING, PICKUP, LEVEL, ARC, BEAM,
	# 인물 뒤에 그리지만 번호는 끝에 붙인다. 번호가 조각을 흩는 씨앗이라 가운데에 끼우면 폭발의 모양까지 달라진다.
	DASH_KICK, DASH_JET, DUST_ROLL,
}

const BACK_LAST: int = R.STEAM
const BACK_TOO: Array = [R.DASH_KICK, R.DASH_JET, R.DUST_ROLL]

# spawn 의 방향 자리에 주면 좌우를 뒤집는다. 땅에 붙은 이펙트를 왼쪽으로 낼 때 쓴다.
const LEFT: float = 100.0

# 종류마다 전체 길이(초). 이 시간이 지나면 층이 인스턴스를 거둔다.
const LIFE: Dictionary = {
	R.BLAST_BACK: 0.60, R.DUST_LAND: 0.44, R.DUST_SKID: 0.40, R.AIR_JUMP: 0.34, R.GLIDE: 0.42, R.DASH: 0.40, R.DASH_KICK: 0.56, R.DASH_JET: 0.30,
	R.STEAM: 0.95,
	R.SMOKE_POP: 0.55, R.BLAST: 0.60, R.DEATH: 0.46, R.SHARDS: 0.48, R.HIT_WALL: 0.22, R.HIT_METAL: 0.20,
	R.HIT_FLESH: 0.20, R.HIT_SHIELD: 0.24, R.SPARKS: 0.24, R.SHOWER: 0.95, R.SPLASH: 0.40, R.MUZZLE: 0.09, R.RING: 0.30,
	R.DUST_ROLL: 1.15,
	R.PICKUP: 0.46, R.LEVEL: 0.85, R.ARC: 0.20, R.BEAM: 0.20,
}

class Builder:
	var rng := RandomNumberGenerator.new()
	var _v := PackedVector2Array()
	var _uv := PackedVector2Array()
	var _col := PackedColorArray()
	var _c0 := PackedFloat32Array()
	var _c1 := PackedFloat32Array()
	var _idx := PackedInt32Array()
	var _pid: int = 0

	func _init(seed_v: int) -> void:
		rng.seed = seed_v

	func r(a: float, b: float) -> float:
		return rng.randf_range(a, b)

	func add(kind: int, t0: float, life: float, p0: Vector2, vel: Vector2, drag: float, grav: float,
			s0: float, s1: float, col: Color, aspect: float = 1.0, flags: int = 0) -> void:
		var n: int = _v.size()
		var pack: int = clampi(int(round(aspect * 16.0)), 1, 31) + 32 * flags + 1024 * (_pid % 128)
		var base := Vector2(float(kind), float(pack)) * 4.0
		for c in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]:
			_v.append(vel)
			_uv.append(base + (c as Vector2))
			_col.append(col)
			_c0.append_array(PackedFloat32Array([p0.x, p0.y, drag, grav]))
			_c1.append_array(PackedFloat32Array([t0, maxf(0.01, life), s0, s1]))
		_idx.append_array(PackedInt32Array([n, n + 1, n + 2, n, n + 2, n + 3]))
		_pid += 1

	func mesh() -> ArrayMesh:
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = _v
		arr[Mesh.ARRAY_TEX_UV] = _uv
		arr[Mesh.ARRAY_COLOR] = _col
		arr[Mesh.ARRAY_CUSTOM0] = _c0
		arr[Mesh.ARRAY_CUSTOM1] = _c1
		arr[Mesh.ARRAY_INDEX] = _idx
		var fmt: int = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
			| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
		return m

static func build(id: int) -> ArrayMesh:
	var b := Builder.new(9100 + id * 77)
	match id:
		R.BLAST_BACK: _blast_back(b)
		R.BLAST: _blast(b)
		R.DUST_LAND: _dust_land(b)
		R.DUST_SKID: _dust_skid(b)
		R.DUST_ROLL: _dust_roll(b)
		R.AIR_JUMP: _air_jump(b)
		R.GLIDE: _glide(b)
		R.DASH: _dash(b)
		R.STEAM: _steam(b)
		R.SMOKE_POP: _smoke_pop(b)
		R.DEATH: _death(b)
		R.SHARDS: _shards(b)
		R.HIT_WALL: _hit_wall(b)
		R.HIT_METAL: _hit_metal(b)
		R.HIT_FLESH: _hit_flesh(b)
		R.HIT_SHIELD: _hit_shield(b)
		R.SPARKS: _sparks(b)
		R.SHOWER: _shower(b)
		R.SPLASH: _splash(b)
		R.MUZZLE: _muzzle(b)
		R.RING: _ring(b)
		R.PICKUP: _pickup(b)
		R.LEVEL: _level(b)
		R.ARC: _arc(b)
		R.BEAM: _beam(b)
		R.DASH_KICK: _dash_kick(b)
		R.DASH_JET: _dash_jet(b)
	return b.mesh()

static func _polar(ang: float, speed: float) -> Vector2:
	return Vector2(cos(ang), sin(ang)) * speed

# ── 폭발. 반지름 100 기준으로 만들고 크기로 늘린다. 고리가 다 펴진 자리가 곧 피해 반경이다. ──

static func _blast_back(b: Builder) -> void:
	# 주변 공기와 바닥에 번지는 빛, 바닥을 타고 밀려나는 먼지.
	b.add(K_GLOW, 0.0, 0.42, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 95.0, 165.0, Color(1.0, 0.52, 0.20, 0.50), 1.0, F_FLASH)
	b.add(K_GLOW, 0.0, 0.60, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 95.0, 190.0, Color(1.0, 0.55, 0.22, 0.95), 0.19, F_STICK)
	b.add(K_GLOW, 0.0, 0.30, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 40.0, 92.0, Color(1.0, 0.80, 0.50, 0.90), 0.13, F_STICK | F_FLASH)
	for i in 6:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		b.add(K_SMOKE, 0.03 + 0.012 * float(i), b.r(0.36, 0.48), Vector2(side * b.r(10.0, 26.0), 0.0),
			Vector2(side * b.r(230.0, 440.0), 0.0), 4.6, 0.0, 8.0, b.r(20.0, 29.0),
			Color(0.33, 0.30, 0.29, 0.34), 0.58, F_STICK | F_WORLD)

static func _blast(b: Builder) -> void:
	# 번쩍임, 본체, 잔재의 순서다. 그리는 순서는 뒤에서 앞으로: 연기, 고리, 파편, 불덩이, 하얀 심지, 불티.
	# 1) 연기 일곱 덩이: 불이 식을 무렵 위로 오른다. 옅게 겹쳐서 뒤의 적과 탄이 비친다.
	for i in 7:
		var a: float = TAU * float(i) / 7.0 + b.r(-0.3, 0.3)
		b.add(K_SMOKE, b.r(0.07, 0.10), b.r(0.42, 0.50), _polar(a, b.r(4.0, 16.0)), _polar(a, b.r(170.0, 330.0)) + Vector2(0.0, -110.0),
			5.0, -190.0, 24.0, b.r(44.0, 60.0), Color(0.215, 0.200, 0.205, 0.50), 1.0, F_GROUND)
	# 2) 충격파 고리: 0.25초 동안 피해 반경까지 퍼지며 얇아진다.
	b.add(K_RING, 0.0, 0.25, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 22.0, 100.0, Color(1.0, 0.58, 0.22, 1.0))
	# 3) 파편 여덟: 불덩이 뒤에서 태어나 불을 뚫고 나온다.
	for i in 8:
		var a5: float = -PI + PI * (float(i) + b.r(0.1, 0.9)) / 6.0 if i < 6 else b.r(0.0, TAU)
		b.add(K_SHARD, b.r(0.0, 0.02), b.r(0.42, 0.56), Vector2.ZERO, _polar(a5, b.r(300.0, 620.0)), 1.4, 980.0,
			b.r(2.6, 5.0), 0.0, Color(0.20, 0.19, 0.21, 1.0), b.r(0.45, 0.9), F_GROUND | F_WORLD)
	# 4) 불덩이: 겉은 붉고 속은 노랗다. 식으면서 어두운 연기로 넘어간다.
	for i in 10:
		var a2: float = TAU * float(i) / 10.0 + b.r(-0.28, 0.28)
		b.add(K_FIRE, b.r(0.0, 0.03), b.r(0.30, 0.44), Vector2.ZERO, _polar(a2, b.r(400.0, 600.0)), 8.0, -60.0,
			15.0, b.r(28.0, 40.0), Color(1.0, 0.97, 0.93, 1.0), 1.0, F_GROUND)
	for i in 7:
		var a3: float = b.r(0.0, TAU)
		b.add(K_FIRE, b.r(0.0, 0.02), b.r(0.26, 0.36), Vector2.ZERO, _polar(a3, b.r(90.0, 280.0)), 7.0, -90.0,
			17.0, b.r(34.0, 46.0), Color(1.0, 1.0, 1.0, 1.0), 1.0, F_GROUND)
	# 5) 하얀 심지: 한두 프레임만.
	b.add(K_CORE, 0.0, 0.050, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 30.0, 24.0, Color(1.0, 0.86, 0.52, 1.0), 1.0, F_FLASH)
	b.add(K_GLOW, 0.0, 0.15, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 58.0, 104.0, Color(1.0, 0.66, 0.30, 0.62), 1.0, F_FLASH)
	# 6) 불티: 바닥에 닿으면 튀어 오른다.
	for i in 16:
		var a4: float = TAU * float(i) / 16.0 + b.r(-0.18, 0.18)
		b.add(K_STREAK, b.r(0.0, 0.03), b.r(0.20, 0.42), Vector2.ZERO, _polar(a4, b.r(420.0, 980.0)), 4.2, 420.0,
			b.r(9.0, 18.0), b.r(1.3, 2.3), Color(1.0, 0.62, 0.24, 1.0), 1.0, F_GROUND)

# ── 발밑 먼지 ──

static func _dust_land(b: Builder) -> void:
	# 바닥을 타고 양옆으로 낮게 밀려난다. 알갱이가 아니라 이어진 띠로 보이게 크고 옅은 덩이 아홉을 겹친다.
	for i in 9:
		var f: float = float(i) / 8.0 * 2.0 - 1.0          # -1 왼쪽 끝, 1 오른쪽 끝
		var side: float = -1.0 if f < 0.0 else 1.0
		b.add(K_STEAM, b.r(0.0, 0.025), b.r(0.28, 0.42), Vector2(f * 9.0, -1.0), Vector2(side * (40.0 + 170.0 * f * f) + b.r(-25.0, 25.0), b.r(-34.0, -10.0)),
			5.6, -24.0, 7.0, b.r(14.0, 21.0), Color(1.0, 1.0, 1.0, 0.58), 0.46, F_GROUND | F_WORLD)

# 무거운 것이 깨진 자리의 먼지. 바닥을 타고 양옆으로 길게 굴러가다가 부풀며 가라앉고, 가운데에는 낮은 기둥이 잠깐 선다.
static func _dust_roll(b: Builder) -> void:
	for i in 16:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var u: float = float(i / 2) / 7.0                  # 0 뒤에 남는 쪽, 1 앞서가는 쪽
		b.add(K_STEAM, b.r(0.0, 0.05), lerpf(1.05, 0.62, u) * b.r(0.9, 1.05), Vector2(side * (4.0 + 10.0 * u), -3.0), Vector2(side * lerpf(45.0, 400.0, u) + b.r(-18.0, 18.0), b.r(-30.0, -6.0)),
			3.4, -13.0, 8.0, b.r(20.0, 30.0) * lerpf(1.0, 0.8, u), Color(1.0, 1.0, 1.0, lerpf(0.52, 0.40, u)), 0.50, F_GROUND | F_WORLD)
	for i in 6:
		b.add(K_STEAM, b.r(0.0, 0.04), b.r(0.55, 0.85), Vector2(b.r(-10.0, 10.0), -8.0), Vector2(b.r(-46.0, 46.0), b.r(-190.0, -70.0)), 4.6, -20.0,
			9.0, b.r(17.0, 27.0), Color(1.0, 1.0, 1.0, 0.40), 0.9, F_WORLD)

static func _dust_skid(b: Builder) -> void:
	for i in 6:
		b.add(K_STEAM, 0.014 * float(i), b.r(0.24, 0.36), Vector2(b.r(-6.0, 4.0), -1.0), Vector2(b.r(90.0, 250.0), b.r(-40.0, -8.0)),
			5.5, -26.0, 4.0, b.r(9.0, 14.0), Color(1.0, 1.0, 1.0, 0.80), 0.60, F_GROUND | F_WORLD)

static func _air_jump(b: Builder) -> void:
	# 발밑의 공기를 밟고 민다. 납작한 고리 둘과 옆으로 밀려나는 옅은 바람.
	for i in 6:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		b.add(K_STEAM, 0.008 * float(i / 2), b.r(0.22, 0.32), Vector2(side * b.r(3.0, 9.0), 1.0), Vector2(side * b.r(80.0, 210.0), b.r(0.0, 36.0)), 6.0, 0.0,
			6.0, b.r(11.0, 17.0), Color(1.0, 1.0, 1.0, 0.36), 0.50)
	b.add(K_RING, 0.0, 0.26, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 9.0, 38.0, Color(1.0, 1.0, 1.0, 1.0), 0.30)
	b.add(K_RING, 0.05, 0.24, Vector2(0.0, 5.0), Vector2(0.0, 40.0), 3.0, 0.0, 6.0, 25.0, Color(1.0, 1.0, 1.0, 0.65), 0.30, F_EVEN)
	b.add(K_GLOW, 0.0, 0.14, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 22.0, 34.0, Color(1.0, 1.0, 1.0, 0.45), 0.36)

static func _glide(b: Builder) -> void:
	# +x 가 나아가는 쪽. 날개 끝 두 곳에서 공기가 가늘게 말려 뒤로 풀어진다.
	for i in 2:
		b.add(K_WIND, 0.03 * float(i), 0.40, Vector2(-30.0 - 8.0 * float(i), -13.0 + 19.0 * float(i)), Vector2(24.0, 0.0), 2.0, 0.0,
			32.0, 6.5, Color(1.0, 1.0, 1.0, 0.46), 1.0, F_EVEN)

static func _dash(b: Builder) -> void:
	# +x 가 나아가는 쪽. 몸이 지나간 자리의 공기가 옅은 김이 되어 따라오다 풀어진다. 대시 한 번에 세 번 띄워 이어 붙인다.
	# 또렷한 줄기를 나란히 그으면 만화의 속도선이 되므로, 경계가 없는 큰 덩이를 옅게 겹친다.
	b.add(K_WIND, 0.000, 0.38, Vector2(-44.0, -31.0), Vector2(90.0, -10.0), 4.6, 0.0, 58.0, 15.0, Color(1.0, 1.0, 1.0, 0.34), 1.0, F_EVEN)
	b.add(K_WIND, 0.015, 0.34, Vector2(-34.0, -14.0), Vector2(120.0, 0.0), 4.6, 0.0, 50.0, 11.0, Color(1.0, 1.0, 1.0, 0.30), 1.0, F_EVEN)
	# 바닥에 닿아 있을 때는 발치의 먼지도 몇 걸음 끌려온다
	for i in 3:
		b.add(K_STEAM, 0.012 * float(i), b.r(0.26, 0.38), Vector2(b.r(-34.0, -8.0), 0.0), Vector2(b.r(90.0, 200.0), 0.0), 4.6, 0.0,
			6.0, b.r(10.0, 15.0), Color(0.88, 0.82, 0.78, 0.24), 1.0, F_STICK)

# 바닥을 박차고 나간 자리. 먼지가 뒤로 낮고 길게 밀려난다. 알갱이로 보이지 않게 크고 옅은 덩이를 겹친다.
static func _dash_kick(b: Builder) -> void:
	for i in 12:
		var f: float = float(i) / 11.0
		b.add(K_STEAM, 0.018 * f + b.r(0.0, 0.010), b.r(0.34, 0.54), Vector2(b.r(-20.0, -8.0), -2.0), Vector2(-20.0 - 330.0 * f * f + b.r(-20.0, 20.0), b.r(-84.0, -20.0) * (1.0 - 0.75 * f)),
			5.0, -20.0, 8.0, b.r(19.0, 31.0), Color(1.0, 1.0, 1.0, 0.46), 0.66, F_GROUND)

# 발목 분사구(dash_boost). 뜨거운 줄기 둘이 지나온 길에 남아 이글거리다 식는다. 가운데의 빛과 그것을 감싼 김을 겹친다.
static func _dash_jet(b: Builder) -> void:
	for i in 2:
		var y: float = -4.0 - 8.0 * float(i)
		b.add(K_GLOW, 0.0, 0.26 + 0.05 * float(i), Vector2(-34.0 - 10.0 * float(i), y), Vector2(30.0, 0.0), 4.0, 0.0, 34.0, 40.0, Color(0.30, 0.74, 1.0, 0.62), 0.125, F_EVEN)
		b.add(K_WIND, 0.0, 0.30, Vector2(-40.0 - 10.0 * float(i), y), Vector2(30.0, -6.0), 4.0, 0.0, 44.0, 6.5, Color(0.50, 0.86, 1.0, 0.85), 1.0, F_EVEN)

static func _steam(b: Builder) -> void:
	# 아홉 덩이. 크기와 수명이 제각각이라 줄지어 보이지 않는다.
	for i in 9:
		b.add(K_STEAM, 0.036 * float(i), b.r(0.46, 0.64), Vector2(0.0, b.r(-4.0, 4.0)), Vector2(b.r(110.0, 240.0), b.r(-34.0, 34.0)), 2.6, 0.0,
			8.0, b.r(18.0, 36.0), Color(1.0, 1.0, 1.0, 0.35))

static func _smoke_pop(b: Builder) -> void:
	for i in 6:
		var a: float = TAU * float(i) / 6.0 + b.r(-0.4, 0.4)
		b.add(K_SMOKE, b.r(0.0, 0.05), b.r(0.36, 0.48), Vector2.ZERO, _polar(a, b.r(60.0, 170.0)) + Vector2(0.0, -30.0), 5.0, -110.0,
			7.0, b.r(14.0, 23.0), Color(1.0, 1.0, 1.0, 0.42), 1.0, F_GROUND)

# ── 처치 ──

static func _death(b: Builder) -> void:
	for i in 6:
		var a: float = TAU * float(i) / 6.0 + b.r(-0.3, 0.3)
		b.add(K_SMOKE, b.r(0.03, 0.09), b.r(0.28, 0.36), Vector2.ZERO, _polar(a, b.r(100.0, 220.0)) + Vector2(0.0, -40.0), 5.4, -120.0,
			10.0, b.r(18.0, 27.0), Color(0.165, 0.155, 0.17, 0.46), 1.0, F_GROUND)
	for i in 7:
		var a3: float = TAU * float(i) / 7.0 + b.r(-0.4, 0.4)
		b.add(K_FIRE, b.r(0.0, 0.02), b.r(0.16, 0.26), Vector2.ZERO, _polar(a3, b.r(120.0, 260.0)), 7.0, -40.0,
			9.0, b.r(13.0, 20.0), Color(1.0, 0.97, 0.94, 0.95), 1.0, F_GROUND)
	b.add(K_GLOW, 0.0, 0.20, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 34.0, 60.0, Color(1.0, 0.72, 0.42, 0.50), 1.0, F_FLASH)
	b.add(K_STAR, 0.0, 0.07, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 30.0, 34.0, Color(1.0, 0.90, 0.72, 1.0), 1.0, F_FLASH)
	b.add(K_CORE, 0.0, 0.034, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 14.0, 10.0, Color(1.0, 0.92, 0.76, 1.0), 1.0, F_FLASH)
	for i in 12:
		var a2: float = TAU * float(i) / 12.0 + b.r(-0.2, 0.2)
		b.add(K_STREAK, b.r(0.0, 0.02), b.r(0.16, 0.32), Vector2.ZERO, _polar(a2, b.r(240.0, 560.0)), 4.6, 420.0,
			b.r(6.0, 11.0), b.r(1.1, 1.7), Color(1.0, 0.80, 0.52, 1.0), 1.0, F_GROUND)

static func _shards(b: Builder) -> void:
	for i in 7:
		var a: float = b.r(-PI, 0.0) if i < 5 else b.r(0.0, TAU)
		b.add(K_SHARD, 0.0, b.r(0.34, 0.47), _polar(a, 4.0), _polar(a, b.r(150.0, 360.0)) + Vector2(0.0, -110.0), 0.8, 980.0,
			b.r(2.6, 4.8), 0.0, Color(1.0, 1.0, 1.0, 1.0), b.r(0.45, 0.95), F_GROUND | F_WORLD)

# ── 명중. +x 가 튀어나오는 쪽(탄이 온 쪽)이다. ──

static func _hit_wall(b: Builder) -> void:
	for i in 5:
		b.add(K_SMOKE, b.r(0.0, 0.02), b.r(0.15, 0.20), Vector2.ZERO, _polar(b.r(-1.0, 1.0), b.r(60.0, 200.0)), 5.5, -30.0,
			4.0, b.r(9.0, 14.0), Color(0.44, 0.43, 0.44, 0.35))
	b.add(K_GLOW, 0.0, 0.10, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 16.0, 24.0, Color(1.0, 0.72, 0.36, 0.70))
	b.add(K_STAR, 0.0, 0.05, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 13.0, 15.0, Color(1.0, 0.82, 0.46, 1.0))
	b.add(K_CORE, 0.0, 0.020, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 6.0, 5.0, Color(1.0, 0.92, 0.76, 1.0))
	for i in 6:
		b.add(K_STREAK, 0.0, b.r(0.09, 0.17), Vector2.ZERO, _polar(lerpf(-1.15, 1.15, (float(i) + b.r(0.1, 0.9)) / 6.0), b.r(190.0, 420.0)), 5.0, 500.0,
			b.r(4.0, 7.5), b.r(0.9, 1.3), Color(1.0, 0.76, 0.40, 1.0))
	for i in 4:
		b.add(K_SHARD, 0.008, b.r(0.16, 0.20), Vector2.ZERO, _polar(b.r(-1.1, 1.1), b.r(110.0, 260.0)) + Vector2(0.0, -40.0), 1.0, 900.0,
			b.r(1.2, 2.2), 0.0, Color(0.46, 0.46, 0.49, 1.0), 0.75)

static func _hit_metal(b: Builder) -> void:
	b.add(K_GLOW, 0.0, 0.11, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 18.0, 27.0, Color(1.0, 0.78, 0.42, 0.75))
	b.add(K_STAR, 0.0, 0.05, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 16.0, 19.0, Color(1.0, 0.86, 0.54, 1.0))
	b.add(K_CORE, 0.0, 0.020, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 8.0, 7.0, Color(1.0, 0.93, 0.80, 1.0))
	for i in 8:
		b.add(K_STREAK, b.r(0.0, 0.012), b.r(0.10, 0.18), Vector2.ZERO, _polar(lerpf(-1.0, 1.0, (float(i) + b.r(0.1, 0.9)) / 8.0), b.r(260.0, 640.0)), 4.6, 620.0,
			b.r(5.0, 10.0), b.r(0.9, 1.5), Color(1.0, 0.80, 0.44, 1.0))

static func _hit_flesh(b: Builder) -> void:
	# 몸에 맞은 자리. 굵은 섬광 위로 짙은 조각이 튄다. 색은 부르는 쪽이 정한다.
	b.add(K_GLOW, 0.0, 0.12, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 18.0, 29.0, Color(1.0, 1.0, 1.0, 0.75))
	for i in 5:
		b.add(K_SHARD, 0.008, b.r(0.14, 0.18), Vector2.ZERO, _polar(b.r(-1.0, 1.0), b.r(150.0, 320.0)) + Vector2(0.0, -50.0), 1.0, 900.0,
			b.r(1.5, 2.7), 0.0, Color(0.50, 0.42, 0.42, 1.0), 0.8)
	for i in 8:
		b.add(K_STREAK, b.r(0.0, 0.012), b.r(0.09, 0.18), Vector2.ZERO, _polar(lerpf(-0.95, 0.95, (float(i) + b.r(0.1, 0.9)) / 8.0), b.r(230.0, 540.0)), 4.8, 480.0,
			b.r(4.5, 9.5), b.r(1.2, 2.0), Color(1.0, 1.0, 1.0, 1.0))
	b.add(K_STAR, 0.0, 0.06, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 17.0, 22.0, Color(1.0, 1.0, 1.0, 1.0))
	b.add(K_CORE, 0.0, 0.020, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 8.0, 7.0, Color(1.0, 0.95, 0.90, 1.0))

static func _hit_shield(b: Builder) -> void:
	# 막는 쪽의 호 하나와 맞은 자리의 물결 한 번.
	b.add(K_SHIELD, 0.0, 0.23, Vector2(-27.0, 0.0), Vector2.ZERO, 0.0, 0.0, 30.0, 32.0, Color(1.0, 1.0, 1.0, 0.95))
	b.add(K_RING, 0.0, 0.18, Vector2(1.0, 0.0), Vector2.ZERO, 0.0, 0.0, 4.0, 19.0, Color(1.0, 1.0, 1.0, 0.85), 1.6)
	b.add(K_GLOW, 0.0, 0.12, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 16.0, 26.0, Color(1.0, 1.0, 1.0, 0.65))
	b.add(K_CORE, 0.0, 0.034, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 7.0, 5.0, Color(1.0, 1.0, 1.0, 1.0))
	for i in 6:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		b.add(K_STREAK, 0.0, b.r(0.09, 0.17), Vector2.ZERO, _polar(side * b.r(0.7, 1.45), b.r(240.0, 460.0)), 5.0, 200.0,
			b.r(5.0, 9.0), b.r(0.9, 1.3), Color(1.0, 1.0, 1.0, 1.0))

# ── 불티 ──

static func _sparks(b: Builder) -> void:
	b.add(K_GLOW, 0.0, 0.13, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 15.0, 25.0, Color(1.0, 1.0, 1.0, 0.65))
	b.add(K_STAR, 0.0, 0.08, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 15.0, 18.0, Color(1.0, 1.0, 1.0, 1.0))
	for i in 11:
		var a: float = TAU * float(i) / 11.0 + b.r(-0.25, 0.25)
		b.add(K_STREAK, b.r(0.0, 0.02), b.r(0.12, 0.22), Vector2.ZERO, _polar(a, b.r(190.0, 470.0)) + Vector2(0.0, -40.0), 4.4, 620.0,
			b.r(4.5, 9.0), b.r(0.9, 1.5), Color(1.0, 1.0, 1.0, 1.0))

static func _shower(b: Builder) -> void:
	b.add(K_GLOW, 0.0, 0.20, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 14.0, 24.0, Color(1.0, 1.0, 1.0, 0.75))
	b.add(K_CORE, 0.0, 0.07, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 3.0, 6.0, Color(1.0, 1.0, 1.0, 0.95))
	for i in 20:
		b.add(K_STREAK, b.r(0.0, 0.30), b.r(0.36, 0.62), Vector2.ZERO, _polar(b.r(-2.75, -0.40), b.r(50.0, 210.0)), 0.9, 760.0,
			b.r(3.5, 7.0), b.r(0.8, 1.3), Color(1.0, 1.0, 1.0, 1.0), 1.0, F_WORLD)

static func _splash(b: Builder) -> void:
	# 물이 바닥을 때린 자리. 양옆으로 튀는 물방울과 낮은 물보라.
	b.add(K_RING, 0.0, 0.24, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 5.0, 26.0, Color(1.0, 1.0, 1.0, 0.75), 0.26)
	for i in 5:
		b.add(K_STEAM, b.r(0.0, 0.04), b.r(0.24, 0.36), Vector2(b.r(-6.0, 6.0), -2.0), Vector2(b.r(-70.0, 70.0), -b.r(30.0, 90.0)), 3.6, 60.0,
			5.0, b.r(10.0, 16.0), Color(1.0, 1.0, 1.0, 0.34), 0.80, F_WORLD)
	for i in 9:
		b.add(K_STREAK, b.r(0.0, 0.02), b.r(0.20, 0.36), Vector2.ZERO, _polar(lerpf(-PI + 0.25, -0.25, (float(i) + b.r(0.1, 0.9)) / 9.0), b.r(110.0, 260.0)), 1.4, 900.0,
			b.r(3.0, 5.5), b.r(1.0, 1.6), Color(1.0, 1.0, 1.0, 0.95), 1.0, F_GROUND | F_WORLD)

static func _muzzle(b: Builder) -> void:
	# 뿌리(총구)가 원점에 온다: 그림 중심을 반너비의 0.62만큼 앞에 둔다.
	b.add(K_FLARE, 0.0, 0.050, Vector2(14.0, 0.0), Vector2.ZERO, 0.0, 0.0, 22.5, 22.5, Color(1.0, 1.0, 1.0, 1.0), 0.8)
	for i in 3:
		b.add(K_STREAK, 0.0, b.r(0.05, 0.085), Vector2(8.0, 0.0), _polar(b.r(-0.5, 0.5), b.r(260.0, 460.0)), 5.0, 0.0,
			b.r(4.0, 7.0), 1.0, Color(1.0, 1.0, 1.0, 0.9))

static func _ring(b: Builder) -> void:
	b.add(K_RING, 0.0, 0.28, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 18.0, 100.0, Color(1.0, 1.0, 1.0, 1.0))
	b.add(K_GLOW, 0.0, 0.18, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 40.0, 84.0, Color(1.0, 1.0, 1.0, 0.22), 1.0, F_FLASH)

static func _pickup(b: Builder) -> void:
	b.add(K_GLOW, 0.0, 0.26, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 16.0, 34.0, Color(1.0, 1.0, 1.0, 0.50))
	b.add(K_RING, 0.0, 0.22, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 5.0, 24.0, Color(1.0, 1.0, 1.0, 0.75))
	b.add(K_CORE, 0.0, 0.07, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 6.0, 3.0, Color(1.0, 1.0, 1.0, 0.95))
	for i in 8:
		var a: float = TAU * float(i) / 8.0 + b.r(-0.3, 0.3)
		b.add(K_GEM, b.r(0.0, 0.05), b.r(0.28, 0.41), Vector2.ZERO, _polar(a, b.r(90.0, 210.0)) + Vector2(0.0, -45.0), 4.6, -140.0,
			b.r(4.0, 6.0), 0.6, Color(1.0, 1.0, 1.0, 1.0), 1.0, F_WORLD)

static func _level(b: Builder) -> void:
	# 발밑에서 번지는 띠 셋, 몸을 감싸고 오르는 빛기둥, 떠오르는 조각.
	b.add(K_GLOW, 0.0, 0.62, Vector2(0.0, -34.0), Vector2(0.0, -26.0), 0.0, 0.0, 22.0, 32.0, Color(1.0, 1.0, 1.0, 0.44), 1.94, F_FLASH | F_EVEN)
	b.add(K_GLOW, 0.0, 0.50, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 38.0, 74.0, Color(1.0, 1.0, 1.0, 0.75), 0.22)
	b.add(K_RING, 0.0, 0.40, Vector2(0.0, -2.0), Vector2.ZERO, 0.0, 0.0, 12.0, 62.0, Color(1.0, 1.0, 1.0, 0.95), 0.28)
	b.add(K_RING, 0.10, 0.44, Vector2(0.0, -8.0), Vector2(0.0, -74.0), 0.0, 0.0, 12.0, 44.0, Color(1.0, 1.0, 1.0, 0.70), 0.28, F_EVEN)
	b.add(K_RING, 0.22, 0.46, Vector2(0.0, -14.0), Vector2(0.0, -96.0), 0.0, 0.0, 10.0, 32.0, Color(1.0, 1.0, 1.0, 0.55), 0.28, F_EVEN)
	for i in 16:
		var x: float = lerpf(-24.0, 24.0, float(i) / 15.0)
		b.add(K_GEM if i % 3 == 0 else K_STREAK, b.r(0.0, 0.26), b.r(0.36, 0.56), Vector2(x, b.r(-14.0, 0.0)), Vector2(x * 0.5, -b.r(120.0, 230.0)), 1.4, 0.0,
			b.r(4.5, 8.0), 1.2, Color(1.0, 1.0, 1.0, 0.95), 1.0, F_WORLD | F_EVEN)

static func _arc(b: Builder) -> void:
	# 길이 1을 크기로 늘린다. 시작점이 원점이고 +x 로 뻗는다.
	b.add(K_ARC, 0.0, 0.18, Vector2(0.5, 0.0), Vector2.ZERO, 0.0, 0.0, 0.5, 22.0, Color(1.0, 1.0, 1.0, 1.0))
	b.add(K_ARC, 0.0, 0.18, Vector2(0.5, 0.0), Vector2.ZERO, 0.0, 0.0, 0.5, 30.0, Color(1.0, 1.0, 1.0, 0.45))

static func _beam(b: Builder) -> void:
	b.add(K_BEAM, 0.0, 0.18, Vector2(0.5, 0.0), Vector2.ZERO, 0.0, 0.0, 0.5, 8.0, Color(1.0, 1.0, 1.0, 1.0))
