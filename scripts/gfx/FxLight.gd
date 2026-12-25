class_name FxLight

# 잠깐 켜지는 빛. 폭발과 총구와 전기가 벽과 인물을 비춘다.
#
# 빛을 따로 띄울 일은 거의 없다. FxLayer 가 살아 있는 이펙트에서 빛을 뽑아 매 프레임 넘긴다(아래 OF).
# 이펙트 층을 거치지 않는 빛(요원 총구, 계속 타는 불)만 flash 와 hold 를 직접 부른다.
# 셰이더 쪽은 assets/shaders/fx_light.gdshaderinc 이고 project.godot 의 [shader_globals] 에 자리가 적혀 있다.
# 그림일 뿐이라 게임의 판정과 난수에 닿지 않는다.

const SEATS: int = 6

# 이펙트 종류마다 [빛 색, 세기, 닿는 거리(크기 1 기준), 벽에서 나온 높이, 사그라드는 빠르기]
# 거리는 이펙트의 크기에 비례한다. 세기는 나이가 0 일 때의 값이고 exp(-나이 * 빠르기)로 준다.
const OF: Dictionary = {
	FxRecipes.R.BLAST: [Color(1.0, 0.55, 0.24), 4.6, 380.0, 85.0, 5.0],
	FxRecipes.R.DEATH: [Color(1.0, 0.62, 0.34), 2.2, 210.0, 55.0, 9.0],
	FxRecipes.R.MUZZLE: [Color(1.0, 0.70, 0.36), 2.4, 170.0, 40.0, 26.0],
	FxRecipes.R.HIT_METAL: [Color(1.0, 0.80, 0.46), 1.5, 110.0, 34.0, 18.0],
	FxRecipes.R.HIT_WALL: [Color(1.0, 0.80, 0.46), 1.3, 100.0, 30.0, 18.0],
	FxRecipes.R.HIT_SHIELD: [Color(0.74, 0.88, 1.0), 1.8, 130.0, 40.0, 16.0],
	FxRecipes.R.SPARKS: [Color(1.0, 0.78, 0.42), 1.4, 110.0, 36.0, 14.0],
	FxRecipes.R.SHOWER: [Color(1.0, 0.72, 0.38), 1.6, 160.0, 50.0, 4.0],
	FxRecipes.R.ARC: [Color(0.62, 0.78, 1.0), 3.0, 260.0, 60.0, 10.0],
	FxRecipes.R.LEVEL: [Color(0.40, 0.95, 0.60), 1.5, 230.0, 70.0, 3.5],
	FxRecipes.R.PICKUP: [Color(0.40, 0.95, 0.60), 0.7, 110.0, 40.0, 7.0],
	FxRecipes.R.DASH_JET: [Color(0.36, 0.76, 1.0), 0.55, 130.0, 34.0, 9.0],
}

static var _now: Array = []          # 이번 프레임에 모인 빛. [자리, 색, 거리, 높이, 세기]
static var _flash: Array = []        # 스스로 사그라드는 빛. 위의 다섯에 [나이, 길이, 빠르기]를 더한 것
static var _lit: int = 0             # 지난 프레임에 채운 자리 수

# 스스로 사그라드는 빛을 하나 켠다.
static func flash(at: Vector2, col: Color, power: float, reach: float, secs: float = 0.2, height: float = 45.0, decay: float = 14.0) -> void:
	if (Engine.get_main_loop() as SceneTree).paused:
		return                 # 방은 멈춰 있다. 카드의 작은 무대(SkillScene)에서 쏜 불빛이 방의 벽에 묻지 않게 한다
	if _flash.size() >= 24:
		_flash.pop_front()
	_flash.append([at, col, reach, height, power, 0.0, secs, decay])

# 이번 프레임에만 켜져 있는 빛. 계속 타는 불처럼 매 프레임 부르는 쪽에서 쓴다.
static func hold(at: Vector2, col: Color, power: float, reach: float, height: float = 50.0) -> void:
	_now.append([at, col, reach, height, power])

# 살아 있는 이펙트 하나가 내는 빛. FxLayer 가 부른다.
static func from_effect(id: int, at: Vector2, age: float, scl: float, tint: Color) -> void:
	if age < 0.0:
		return
	var o: Array = OF[id]
	var col: Color = o[0]
	if id == FxRecipes.R.ARC or id == FxRecipes.R.MUZZLE or id == FxRecipes.R.HIT_SHIELD or id == FxRecipes.R.PICKUP or id == FxRecipes.R.LEVEL:
		col = tint
	_now.append([at, col, float(o[2]) * (scl if id != FxRecipes.R.ARC else 1.0), float(o[3]), float(o[1]) * exp(-age * float(o[4]))])

# 모인 빛을 셰이더로 넘긴다. FxLayer 의 _process 끝에서 한 번 부른다. eye 는 화면 가운데의 월드 자리다.
static func commit(delta: float, eye: Vector2) -> void:
	var i: int = _flash.size() - 1
	while i >= 0:
		var f: Array = _flash[i]
		f[5] = float(f[5]) + delta
		if float(f[5]) >= float(f[6]):
			_flash.remove_at(i)
		else:
			_now.append([f[0], f[1], f[2], f[3], float(f[4]) * exp(-float(f[5]) * float(f[7]))])
		i -= 1
	if _now.is_empty() and _lit == 0:
		return
	var calm: float = 1.0 if GameState.screen_fx_enabled else 0.35
	var seats: Array = []
	for e in _now:
		var one: Array = e
		var far: float = maxf(0.0, (one[0] as Vector2).distance_to(eye) - float(one[2]))
		if far < 900.0 and float(one[4]) > 0.02:
			seats.append([float(one[4]) * float(one[2]), one])
	_now.clear()
	seats.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var n: int = mini(seats.size(), SEATS)
	for k in maxi(n, _lit):
		if k < n:
			var one: Array = (seats[k] as Array)[1]
			var at: Vector2 = one[0]
			var col: Color = one[1]
			var p: float = float(one[4]) * calm
			RenderingServer.global_shader_parameter_set("fxl_p%d" % k, Vector4(at.x, at.y, float(one[2]), float(one[3])))
			RenderingServer.global_shader_parameter_set("fxl_c%d" % k, Vector4(col.r * p, col.g * p, col.b * p, 0.0))
		else:
			RenderingServer.global_shader_parameter_set("fxl_p%d" % k, Vector4.ZERO)
			RenderingServer.global_shader_parameter_set("fxl_c%d" % k, Vector4.ZERO)
	_lit = n

# 스테이지가 끝날 때 켜져 있던 빛을 모두 끈다.
static func clear() -> void:
	_now.clear()
	_flash.clear()
	commit(0.0, Vector2.ZERO)
