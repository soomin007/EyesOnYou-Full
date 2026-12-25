class_name SteamVent
extends Node2D

# 냉각 시설 시그니처 해저드 · 바닥/파이프에서 주기적으로 수직 증기 기둥이 분출한다.
# 사이클: 대기 → 텔레그래프(바닥 일렁임, 곧 분출 경고) → 분출(데미지) → 냉각(대기).
# 위상 오프셋으로 인접 분출구가 엇갈려 터져 "타이밍 보고 지나가기"를 만든다. 파괴 불가.

const TELEGRAPH: float = 0.7
const BURST: float = 0.9
const COOLDOWN: float = 1.6
const PERIOD: float = TELEGRAPH + BURST + COOLDOWN

const WIDTH: float = 64.0
const COL: Color = Color(0.62, 0.92, 1.0)   # 냉각 시안-화이트 증기
const WARN: Color = Color(1.0, 0.55, 0.2)   # 위험 경고색(호박/주황) · "기류"가 아니라 "해로움"으로 읽히게

@export var height: float = 260.0
@export var phase: float = 0.0   # 0~1 사이클 위상 오프셋 (분출구 엇갈림)
@export var damage: int = 1
# >0: 분출 시 증기 위로 이어지는 옅은 열기둥 높이 · 플레이어 피해는 없고(짙은 증기만 위험)
# 기계 과열 판정(SENTINEL 실속 유인, 2026-08-22 카운터플레이)에만 쓰인다. 판정에 쓰이는 만큼
# 화면에도 그린다(화면=판정 일치).
@export var plume_height: float = 0.0

var _t: float = 0.0
var _hit_this_burst: bool = false
var _plate: Node2D = null        # 노즐 철판(상시 실물). 캐릭터 뒤 z에 따로 그린다
var _plate_hot: float = -1.0
var _lamps: Node2D = null        # 구운 그림의 경고등(DeviceBaked.vent). 예전 그림이면 없다

func is_bursting() -> bool:
	var ct: float = fmod(_t, PERIOD)
	return ct >= TELEGRAPH and ct < TELEGRAPH + BURST

func _ready() -> void:
	z_index = 1
	add_to_group("steam_vent")
	_t = phase * PERIOD
	material = Fx.material()
	if BakedDevice.here("hazard"):
		var made: Array[Node2D] = DeviceBaked.vent(self, -2)
		_plate = made[0]
		_lamps = made[1]
		return
	_plate = Node2D.new()
	_plate.z_index = -2          # 상대 z. 부모 1에서 빼 실효 -1(ElectricArc의 포스트와 같은 층)
	_plate.draw.connect(_draw_plate.bind(_plate))
	add_child(_plate)

func _process(delta: float) -> void:
	_t += delta
	var ct: float = fmod(_t, PERIOD)
	var bursting: bool = ct >= TELEGRAPH and ct < TELEGRAPH + BURST
	if not bursting:
		_hit_this_burst = false
	elif not _hit_this_burst:
		_check_hit()
	var hot: float = 0.0
	if bursting:
		hot = 1.0
	elif ct < TELEGRAPH:
		hot = 0.4 + 0.6 * (ct / TELEGRAPH)
	if hot != _plate_hot:
		_plate_hot = hot
		if _lamps != null:
			_lamps.modulate = DeviceArt.fade(0.50 + 0.50 * hot)
		else:
			_plate.queue_redraw()
	queue_redraw()

func _check_hit() -> void:
	for n in get_tree().get_nodes_in_group("player"):
		if not (n is Node2D):
			continue
		var p: Node2D = n as Node2D
		var dx: float = absf(p.global_position.x - global_position.x)
		# 분출구는 global_position(바닥)에서 위로 height만큼이 위험 구간.
		var up: float = global_position.y - p.global_position.y
		if dx <= WIDTH * 0.5 and up >= -24.0 and up <= height:
			if p.has_method("take_hit"):
				p.take_hit(damage)
				_hit_this_burst = true
				SfxPlayer.play_at("spike_hit", global_position, 0.0, 1.0, "steam_hit")
			return

# 상시 지면 노즐과 호박색 위험 줄무늬. 분출하지 않을 때도 "여기가 위험하다"가 늘 보여야 한다
# (위치를 모르고 들어왔다가 맞았다는 지적이 있었다). 분출이 가까워지면 줄무늬가 밝아진다.
func _draw_plate(ci: CanvasItem) -> void:
	var hw: float = WIDTH * 0.5
	var steel := Color(0.19, 0.205, 0.24)
	ci.draw_polygon(PackedVector2Array([Vector2(-hw - 5.0, 0.0), Vector2(-hw, -9.0), Vector2(hw, -9.0), Vector2(hw + 5.0, 0.0)]),
		PackedColorArray([steel.darkened(0.45), steel.lightened(0.10), steel.lightened(0.10), steel.darkened(0.45)]))
	var a: float = 0.50 + 0.50 * maxf(_plate_hot, 0.0)
	for i in 5:
		var x: float = -hw + 3.0 + float(i) * 13.0
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x, -1.5), Vector2(x + 4.0, -7.5), Vector2(x + 10.0, -7.5), Vector2(x + 6.0, -1.5)]),
			Color(WARN.r, WARN.g, WARN.b, a))
	# 위로 열린 창살. 입구가 까맣게 비어 있어 "여기서 나온다"가 읽힌다.
	ci.draw_rect(Rect2(-hw + 2.0, -12.0, WIDTH - 4.0, 3.0), Color(0.04, 0.045, 0.06))
	for i in 6:
		ci.draw_rect(Rect2(-hw + 2.0 + float(i) * 11.6, -12.5, 2.4, 3.5), Color(0.33, 0.36, 0.42))
	ci.draw_line(Vector2(-hw, -9.0), Vector2(hw, -9.0), Color(0.50, 0.54, 0.62), 1.0)

func _draw() -> void:
	var ct: float = fmod(_t, PERIOD)
	if ct < TELEGRAPH:
		# 예고: 입구가 주황으로 달아오르고 김이 조금씩 샌다. 흰 김만으로는 바람으로 읽혀 위험하다는 뜻이 약하다.
		var k: float = ct / TELEGRAPH
		Fx.shape(self, FxRecipes.K_GLOW, Vector2(0.0, -12.0), Vector2(WIDTH * 0.95, 34.0 + 26.0 * k), Color(WARN.r, WARN.g, WARN.b, 0.35 + 0.50 * k))
		for i in 6:
			var f: float = fposmod(_t * 1.7 + float(i) / 6.0, 1.0)
			var x: float = sin(float(i) * 2.4 + 0.7) * 20.0
			Fx.shape(self, FxRecipes.K_STEAM, Vector2(x * (1.0 + 0.25 * f), -12.0 - f * (26.0 + 34.0 * k)), Vector2.ONE * (8.0 + 11.0 * f),
				Color(1.0, 0.74, 0.52, 0.45 + 0.35 * k), 0.08 + 0.80 * f, i * 9 + 3)
		return
	if ct >= TELEGRAPH + BURST:
		return
	# 분출: 밑동은 주황, 위로 갈수록 청백으로 식는 김 아홉 덩이가 서로 다른 크기로 밀려 올라간다.
	# 피해를 주는 0.9초 내내 또렷하게 보이도록 처음과 끝에서만 짧게 여리다(표시 = 판정).
	var bt: float = (ct - TELEGRAPH) / BURST
	var power: float = smoothstep(0.0, 0.05, bt) * (1.0 - 0.70 * smoothstep(0.88, 1.0, bt))
	Fx.shape(self, FxRecipes.K_GLOW, Vector2(0.0, -height * 0.44), Vector2(WIDTH * 0.80, height * 0.62), Color(COL.r, COL.g, COL.b, 0.20 * power))
	for i in 9:
		var f: float = fposmod(_t * 1.45 + float(i) / 9.0, 1.0)
		var rise: float = 1.0 - pow(1.0 - f, 1.45)
		var r: float = lerpf(24.0, 41.0, rise)
		var x: float = sin(float(i) * 2.4 + _t * 2.6) * lerpf(2.0, 9.0, rise)
		var tint: Color = Color(1.0, 0.76, 0.56).lerp(Color(0.80, 0.93, 1.0), smoothstep(0.02, 0.24, rise))
		Fx.shape(self, FxRecipes.K_STEAM, Vector2(x, -6.0 - rise * (height - r * 0.55)), Vector2(r, r * 1.30),
			Color(tint.r, tint.g, tint.b, 0.55 * power), lerpf(0.12, 0.50, f), i * 7 + 2)
	# 입구에서 치솟는 흰 줄기 셋. 바람이 아니라 압력으로 뿜는다는 힘을 준다.
	for i in 3:
		var lean: float = (float(i) - 1.0) * 0.10
		var reach: float = 46.0 + 9.0 * sin(_t * 15.0 + float(i) * 2.1)
		draw_set_transform(Vector2((float(i) - 1.0) * 15.0 + lean * reach, -8.0 - reach), PI * 0.5 + lean, Vector2.ONE)
		Fx.shape(self, FxRecipes.K_STREAK, Vector2.ZERO, Vector2(reach, 13.0), Color(0.82, 0.92, 1.0, 0.34 * power), 0.0, i)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Fx.shape(self, FxRecipes.K_GLOW, Vector2(0.0, -4.0), Vector2(WIDTH * 0.95, 32.0), Color(WARN.r, WARN.g, WARN.b, 0.80 * power))
	# 열기둥: 짙은 김 위로 이어지는 옅은 아지랑이. 요원에게는 해가 없고 기계만 과열되는 구간이라
	# 폭이 좁고 훨씬 옅지만, 어디까지 닿는지는 보여야 한다.
	if plume_height > 0.0:
		Fx.shape(self, FxRecipes.K_GLOW, Vector2(0.0, -height - plume_height * 0.46), Vector2(WIDTH * 0.42, plume_height * 0.70), Color(COL.r, COL.g, COL.b, 0.20 * power))
		for i in 7:
			var f2: float = fposmod(_t * 0.95 + float(i) / 7.0, 1.0)
			Fx.shape(self, FxRecipes.K_STEAM, Vector2(sin(float(i) * 1.9 + _t * 1.8) * 9.0, -height - plume_height * f2), Vector2(17.0 + 6.0 * f2, 34.0),
				Color(COL.r, COL.g, COL.b, 0.26 * power), lerpf(0.14, 0.55, f2), i * 8 + 5)
