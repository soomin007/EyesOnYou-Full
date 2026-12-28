class_name DischargeJet
extends Node2D

# 배수 펌프장 시그니처 해저드 · 방류 사이클(2026-08-22 사용자 "펌프장 컨셉을 모르겠다" 3회째).
# 지면의 방류구(배관 입구)가 주기적으로 수평 물줄기를 뿜는다. "물을 퍼내는 시설"이 배경이
# 아니라 플레이가 된다. 사이클: 대기 → 예고(입구가 덜컹거리며 물이 샌다) → 방류(수평 물줄기,
# 지상 피해) → 대기. SteamVent(수직 상승)·CondensateDrip(수직 낙하)과 축이 다른 수평 문법 ·
# 회피 = 물길 밖으로 비키거나 발판 위로 오른다(펌프장의 상부 거치대가 회피처가 되는 이유).
# 시설 유닛은 방수 설계라 무피해(환경 내성 캐논 · ElectricArc 절연과 동일 결). 파괴 불가.
# 광과민: 점멸 없음 · 예고는 램프로 진해진다.
#
# 사용: MapData "discharge_jets" = [{x, dir(1|-1), len, phase?, dmg?}]. Stage가 ground_y 전달.

enum S { IDLE, TELE, JET }

const IDLE_DUR: float = 2.6
const TELE_DUR: float = 0.9
const JET_DUR: float = 1.3
const PERIOD: float = IDLE_DUR + TELE_DUR + JET_DUR

const MOUTH_Y: float = 46.0        # 물줄기 축(지면 위 높이) · 지상에 서 있으면 맞는 허리 높이
const MOUTH_X: float = 30.0        # 플랜지 입구 x(방류 방향 기준) · 물줄기 렌더와 판정이 여기서 시작
const BAND_H: float = 96.0         # 지상 판정 높이(이 위 발판은 안전)
const COL: Color = Color(0.62, 0.92, 1.0)   # 물(응축수 낙수와 동일 계열)
const WARN: Color = Color(1.0, 0.55, 0.2)   # 예고 경고색(증기 노즐과 동형)

var jet_dir: int = 1               # 1=오른쪽으로 뿜음, -1=왼쪽
var length: float = 480.0
var damage: int = 1

var _state: int = S.IDLE
var _t: float = 0.0
var _hit_this_jet: bool = false
var _housing: Node2D = null         # 방류구 하우징(상시 실물) · 캐릭터 뒤 z에 따로 그린다
var _flap: Node2D = null            # 구운 그림의 입구 철판과 경고등(DeviceBaked.outlet). 예전 그림이면 둘 다 없다
var _lamps: Node2D = null

func setup(cfg: Dictionary, g_y: float) -> void:
	position = Vector2(float(cfg.get("x", 0.0)), g_y)
	jet_dir = 1 if int(cfg.get("dir", 1)) >= 0 else -1
	length = maxf(float(cfg.get("len", 480.0)), 120.0)
	damage = int(cfg.get("dmg", 1))
	z_index = 1                        # 물줄기·예고 = 캐릭터(적 0) 위
	material = Fx.material()
	# 하우징(기단·급수관·플랜지)은 상시 실물이라 캐릭터 뒤(실효 z -1 · 배경 위)로 분리.
	# 한 노드 z 1로 다 그리면 순찰이 방류구 뒤로 숨는다(2026-08-29 사용자 지적).
	if BakedDevice.here("hazard"):
		var made: Array[Node2D] = DeviceBaked.outlet(self, float(jet_dir), -2)
		_housing = made[0]
		_flap = made[1]
		_lamps = made[2]
	else:
		_housing = Node2D.new()
		_housing.z_index = -2          # 상대 z · 부모 1 + (-2) = -1
		_housing.draw.connect(_draw_outlet.bind(_housing))
		add_child(_housing)
	add_to_group("discharge_jet")
	_t = fmod(float(cfg.get("phase", 0.0)), 1.0) * PERIOD
	# 위상 오프셋으로 임의 상태에서 시작해도 사이클 정합 유지.
	if _t >= IDLE_DUR + TELE_DUR:
		_state = S.JET
		_t -= IDLE_DUR + TELE_DUR
	elif _t >= IDLE_DUR:
		_state = S.TELE
		_t -= IDLE_DUR

func _physics_process(delta: float) -> void:
	if not is_inside_tree():
		return
	_t += delta
	match _state:
		S.IDLE:
			if _t >= IDLE_DUR:
				_state = S.TELE
				_t = 0.0
		S.TELE:
			if _t >= TELE_DUR:
				_state = S.JET
				_t = 0.0
				_hit_this_jet = false
				SfxPlayer.play_at("hatch_open", global_position, -8.0, 1.0, "jet")   # 되풀이되는 물줄기. 눈에 보이므로 소리 자막은 두지 않는다
		S.JET:
			_check_hit()
			if _t >= JET_DUR:
				_state = S.IDLE
				_t = 0.0
	queue_redraw()
	if _lamps != null:
		_lamps.modulate = DeviceArt.fade(0.45 + 0.55 * _hot())
		_flap.rotation = -_open() * float(jet_dir)
	elif _housing != null:
		_housing.queue_redraw()

# 예고~방류 동안 경고등이 달아오른다(램프).
func _hot() -> float:
	if _state == S.TELE:
		return 0.4 + 0.6 * (_t / TELE_DUR)
	return 1.0 if _state == S.JET else 0.0

# 입구 철판이 들린 각도. 새는 물에 조금 들렸다가 물줄기에 밀려 젖혀지고, 물이 멎으면 제 무게로 닫힌다.
func _open() -> float:
	match _state:
		S.TELE:
			return 0.12 * (_t / TELE_DUR)
		S.JET:
			var bt: float = _t / JET_DUR
			return lerpf(0.12, 1.30, smoothstep(0.0, 0.10, bt)) - 0.55 * smoothstep(0.88, 1.0, bt)
	var fall: float = clampf(_t / 0.30, 0.0, 1.0)
	return 0.75 * (1.0 - fall * fall)

func _check_hit() -> void:
	if _hit_this_jet:
		return
	var p: Node = get_tree().get_first_node_in_group("player")
	if p == null or not (p is Node2D) or bool(p.get("clear_protect")):
		return
	var rel: Vector2 = (p as Node2D).global_position - global_position
	var along: float = rel.x * float(jet_dir)
	# 판정 구간 = 그려진 물줄기 길이(reach)와 동기 · 물이 아직 안 닿은 앞 구간은 안 맞는다
	# (2026-08-22 "물줄기가 나오기 전에 피격": 뻗어나가는 0.2s 동안 전체 구간 선판정이던 버그).
	var reach: float = length * minf(1.0, (_t / JET_DUR) * 6.0)
	# 판정 시작 = 플랜지 입구(MOUTH_X) · 방류구 하우징 자체는 물이 아니다. 종전 -10부터라
	# 기단·급수관 위 40px 구간이 물 없이 맞았다(2026-08-29 사용자 "펌프 기계에도 판정").
	# 끝도 렌더(mouth + reach)와 같은 자리.
	if along >= MOUTH_X and along <= MOUTH_X + reach and rel.y > -BAND_H and rel.y <= 8.0:
		if p.has_method("take_hit"):
			p.call("take_hit", damage, false, "배수관의 물줄기")
			_hit_this_jet = true
			SfxPlayer.play_at("spike_hit", (p as Node2D).global_position, 0.0, 1.0, "water_hit")

# ─── 렌더 ──────────────────────────────────────────────────────
func _draw() -> void:
	if _state == S.TELE:
		_draw_telegraph()
	elif _state == S.JET:
		_draw_jet()

# 방류구 하우징(상시) · 콘크리트 기단 + 수직 급수관 + 입구 플랜지. 위치가 항상 보인다.
# _housing 자식(z -1)의 draw 시그널에서 호출 · 그리기는 그 노드(ci)에 한다.
func _draw_outlet(ci: CanvasItem) -> void:
	var d: float = float(jet_dir)
	var hot: float = _hot()
	var stone := Color(0.215, 0.23, 0.25)
	ci.draw_polygon(PackedVector2Array([Vector2(-31.0, 0.0), Vector2(-26.0, -14.0), Vector2(26.0, -14.0), Vector2(31.0, 0.0)]),
		PackedColorArray([stone.darkened(0.5), stone, stone, stone.darkened(0.5)]))
	ci.draw_line(Vector2(-26.0, -14.0), Vector2(26.0, -14.0), Color(0.46, 0.50, 0.54), 1.0)
	_tube(ci, Vector2(0.0, -90.0), Vector2(0.0, -14.0), 12.0)
	_tube(ci, Vector2(0.0, -MOUTH_Y), Vector2(d * 25.0, -MOUTH_Y), 14.0)
	for y in [-86.0, -22.0]:
		ci.draw_rect(Rect2(Vector2(-15.0, float(y)), Vector2(30.0, 6.0)), Color(0.16, 0.20, 0.22))
		ci.draw_rect(Rect2(Vector2(-15.0, float(y)), Vector2(30.0, 1.2)), Color(0.42, 0.51, 0.55))
	# 입구 플랜지와 그 둘레의 경고 줄무늬. 늘 보이되 임박하면 밝아진다.
	var fx: float = minf(d * 24.0, d * MOUTH_X)
	ci.draw_rect(Rect2(Vector2(fx, -MOUTH_Y - 19.0), Vector2(6.0, 38.0)), Color(0.25, 0.31, 0.34))
	ci.draw_rect(Rect2(Vector2(fx, -MOUTH_Y - 19.0), Vector2(6.0, 1.5)), Color(0.55, 0.65, 0.69))
	for i in 4:
		ci.draw_rect(Rect2(Vector2(fx + 1.0, -MOUTH_Y - 15.0 + float(i) * 8.6), Vector2(4.0, 5.0)), Color(WARN.r, WARN.g, WARN.b, 0.45 + 0.55 * hot))

# 둥근 관. 빛을 왼쪽 위에서 받도록 한쪽은 밝고 가장자리로 갈수록 어둡다.
func _tube(ci: CanvasItem, a: Vector2, b: Vector2, r: float) -> void:
	var n: Vector2 = (b - a).normalized().orthogonal()
	if n.x > 0.01 or n.y > 0.01:
		n = -n
	var at: PackedFloat32Array = [1.0, 0.45, -0.15, -1.0]
	var tone: PackedColorArray = [Color(0.105, 0.14, 0.16), Color(0.37, 0.47, 0.51), Color(0.20, 0.26, 0.29), Color(0.06, 0.08, 0.10)]
	for i in 3:
		var p: Vector2 = n * r * at[i]
		var q: Vector2 = n * r * at[i + 1]
		ci.draw_polygon(PackedVector2Array([a + p, b + p, b + q, a + q]), PackedColorArray([tone[i], tone[i], tone[i + 1], tone[i + 1]]))

func _draw_telegraph() -> void:
	var d: float = float(jet_dir)
	var k: float = _t / TELE_DUR
	# 플랜지 앞에서 물이 새어 흘러내린다. 켜졌다 꺼지지 않고 새는 양만 는다.
	for i in 4:
		var f: float = fposmod(_t * 1.9 + float(i) * 0.27, 1.0)
		if float(i) > 1.0 + 3.0 * k:
			continue
		Fx.shape(self, FxRecipes.K_DROP, Vector2(d * (33.0 + 7.0 * f + 2.0 * float(i % 2)), -MOUTH_Y + 6.0 + 34.0 * f * f), Vector2(7.0, 14.0),
			Color(COL.r, COL.g, COL.b, 0.85), 0.0, 1)
	for i in 3:
		var f2: float = fposmod(_t * 1.5 + float(i) / 3.0, 1.0)
		Fx.shape(self, FxRecipes.K_STEAM, Vector2(d * (36.0 + 26.0 * f2), -MOUTH_Y + 2.0), Vector2(9.0 + 13.0 * f2, 8.0 + 9.0 * f2), Color(COL.r, COL.g, COL.b, 0.55 * k), 0.10 + 0.80 * f2, i * 9 + 1)
	# 물길 예고: 뿜을 구간이 바닥에 칠해진다. 어디까지 오는지 미리 보이고 점점 진해진다.
	var from: float = d * MOUTH_X
	var to: float = d * (MOUTH_X + length)
	Fx.shape(self, FxRecipes.K_GLOW, Vector2((from + to) * 0.5, -4.0), Vector2(length * 0.54, 16.0), Color(WARN.r, WARN.g, WARN.b, 0.16 + 0.34 * k))
	draw_line(Vector2(from, -3.0), Vector2(to, -3.0), Color(WARN.r, WARN.g, WARN.b, 0.30 + 0.60 * k), 2.5)
	draw_line(Vector2(to, -3.0), Vector2(to, -20.0), Color(WARN.r, WARN.g, WARN.b, 0.30 + 0.60 * k), 2.5)

func _draw_jet() -> void:
	var d: float = float(jet_dir)
	var bt: float = _t / JET_DUR
	# 맞는 동안에는 늘 또렷하다. 처음과 끝에서만 짧게 여리다(표시 = 판정).
	var power: float = smoothstep(0.0, 0.05, bt) * (1.0 - 0.75 * smoothstep(0.90, 1.0, bt))
	var mouth := Vector2(d * MOUTH_X, -MOUTH_Y)
	var reach: float = length * minf(1.0, bt * 6.0)   # 첫 0.2s에 물줄기가 뻗어나간다
	var endp := Vector2(mouth.x + d * reach, mouth.y + 5.0)
	Fx.shape(self, FxRecipes.K_GLOW, Vector2(mouth.x + d * reach * 0.5, -26.0), Vector2(reach * 0.56, 44.0), Color(COL.r, COL.g, COL.b, 0.22 * power))
	# 바닥을 따라 깔리는 물안개. 물줄기 아래로 지나가도 맞기 때문에 바닥까지 위험해 보여야 한다.
	var mists: int = maxi(2, int(reach / 62.0))
	for i in mists:
		var f: float = fposmod(_t * 0.9 + float(i) * 0.37, 1.0)
		Fx.shape(self, FxRecipes.K_STEAM, Vector2(mouth.x + d * reach * (float(i) + 0.6) / float(mists), -8.0 - 6.0 * f), Vector2(58.0, 17.0 + 6.0 * f),
			Color(COL.r, COL.g, COL.b, 0.30 * power), 0.12 + 0.55 * f, i * 7 + 3)
	# 물줄기 몸통. 사각형 한 장이고 흐름은 무늬가 흘러가며 보인다.
	draw_set_transform(Vector2(mouth.x + d * reach * 0.5, mouth.y), 0.0, Vector2(d, 1.0))
	Fx.shape(self, FxRecipes.K_JET, Vector2(0.0, 1.0), Vector2(reach * 0.5, 27.0), Color(COL.r, COL.g, COL.b, power), fposmod(_t * 2.4, 1.0), 5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Fx.shape(self, FxRecipes.K_GLOW, mouth, Vector2(26.0, 30.0), Color(0.80, 0.97, 1.0, 0.60 * power))
	# 물줄기 끝: 흩어진 물이 바닥으로 떨어진다. 어디까지 위험한지가 여기서 끝난다.
	for i in 5:
		var f3: float = fposmod(_t * 2.1 + float(i) * 0.2, 1.0)
		Fx.shape(self, FxRecipes.K_STEAM, endp + Vector2(d * (20.0 * f3 - 16.0), -4.0 + 40.0 * f3 * f3), Vector2(17.0 + 17.0 * f3, 16.0 + 14.0 * f3),
			Color(0.74, 0.94, 1.0, 0.40 * power), 0.12 + 0.72 * f3, i * 11 + 4)
	for i in 6:
		var f4: float = fposmod(_t * 2.6 + float(i) * 0.171, 1.0)
		var vel := Vector2(d * (26.0 + 12.0 * float(i % 3)), -26.0 - 9.0 * float(i % 2) + 124.0 * f4)
		draw_set_transform(endp + Vector2(d * (26.0 + 12.0 * float(i % 3)) * f4, (-26.0 - 9.0 * float(i % 2)) * f4 + 62.0 * f4 * f4), vel.angle(), Vector2.ONE)
		Fx.shape(self, FxRecipes.K_STREAK, Vector2.ZERO, Vector2(6.5, 1.5), Color(0.80, 0.96, 1.0, power * (1.0 - f4 * 0.6)), 0.0, i)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
