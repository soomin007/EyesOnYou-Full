class_name ElectricArc
extends Node2D

# 변전소 시그니처 해저드 · 바닥 통전 구간(map_identity_rework §5 확산, 2026-08-17).
# 두 절연 포스트 사이 바닥 전선이 주기적으로 통전한다. 사이클: 대기 → 예고(포스트 스파크
# 점등 + 낮은 지직 라인) → 방전(지그재그 아크, 구간 안 지상 피해). SteamVent와 동형 문법
# (타이밍 보고 지나가기)이되 축이 수평이라 "발판 위로 피한다"가 회피가 된다.
# 시설 유닛(기계)은 절연 설계라 무피해 · 환경 내성 캐논(방수와 동일 결).
# 광과민: 점멸 없음 · 방전은 일정 밝기 유지 + 완만한 웨이브.
#
# 사용: MapData "arc_zones" = [{x1, x2, phase?, dmg?}]. Stage가 ground_y에 배치.

const IDLE_DUR: float = 1.9
const TELE_DUR: float = 0.8
const BURST_DUR: float = 0.9
const PERIOD: float = IDLE_DUR + TELE_DUR + BURST_DUR
const BAND_H: float = 50.0    # 방전 시 지면 위 위험 대역
const TIP_Y: float = -29.0    # 절연 포스트 머리 높이
const WARN: Color = Color(1.0, 0.62, 0.22)
const LIVE: Color = Color(1.0, 0.78, 0.46)      # 흐르는 전기. 요원을 해치는 전기는 어디서나 주황이고, 하늘빛은 VEIL 이 이어받은 전기(CutArc)에만 쓴다

var half: float = 140.0       # 구간 반폭 · position = 구간 중앙(지면)
var damage: int = 1
var phase: float = 0.0

var _t: float = 0.0
var _hit_this_burst: bool = false
var _was_bursting: bool = false
var _posts: Node2D = null          # 절연 포스트·바닥 케이블(상시 실물) · 캐릭터 뒤 z에 따로 그린다

func setup(x1: float, x2: float, ground_y: float, ph: float = 0.0, dmg: int = 1) -> void:
	position = Vector2((x1 + x2) * 0.5, ground_y)
	half = absf(x2 - x1) * 0.5
	phase = ph
	damage = dmg
	_t = ph * PERIOD
	z_index = 1                        # 예고·방전 = 캐릭터(적 0) 위
	material = Fx.material()           # 예고와 방전은 빛이라 더하기 재질로 그린다(실물은 아래 _posts)
	# 포스트·케이블은 상시 실물이라 캐릭터 뒤(실효 z -1)로 분리 · 순찰이 포스트 뒤로 숨지 않게
	# (DischargeJet 하우징과 동형 · 2026-08-29).
	if DeviceArt.baked_in("arc"):
		_posts = DeviceArt._blank(self)  # 방 그림에 기둥과 전선이 들어 있다
		_posts.z_index = -2
	elif BakedDevice.here("hazard"):
		_posts = DeviceBaked.arc(self, half, -2)
	else:
		_posts = Node2D.new()
		_posts.z_index = -2            # 상대 z · 부모 1 + (-2) = -1
		_posts.draw.connect(_draw_static.bind(_posts))
		add_child(_posts)
	add_to_group("electric_arc")

# 전기가 끊겼다. 기둥과 전선은 남고 방전은 다시 일어나지 않는다.
func cut() -> void:
	_t = 0.0
	_was_bursting = false
	set_physics_process(false)
	queue_redraw()

func _cycle_t() -> float:
	return fmod(_t, PERIOD)

func _physics_process(delta: float) -> void:
	_t += delta
	var ct: float = _cycle_t()
	var bursting: bool = ct >= IDLE_DUR + TELE_DUR
	if bursting and not _was_bursting:
		for sx in [-half, half]:
			Fx.impact(get_parent(), global_position + Vector2(float(sx), TIP_Y), Vector2.UP, Fx.Mat.METAL)
	_was_bursting = bursting
	if not bursting:
		_hit_this_burst = false
	elif not _hit_this_burst:
		_check_hit()
	queue_redraw()

func _check_hit() -> void:
	var p: Node = get_tree().get_first_node_in_group("player")
	if p == null or not (p is Node2D) or bool(p.get("clear_protect")):
		return
	var rel: Vector2 = (p as Node2D).global_position - global_position
	if absf(rel.x) <= half and rel.y > -BAND_H and rel.y <= 8.0:
		if p.has_method("take_hit"):
			p.call("take_hit", damage, false, "전기")
			_hit_this_burst = true
			SfxPlayer.play_at("spike_hit", (p as Node2D).global_position, 0.0, 1.0, "arc_hit")

# 상시 실물 · _posts 자식(z -1)의 draw 시그널에서 호출 · 그리기는 그 노드(ci)에 한다.
func _draw_static(ci: CanvasItem) -> void:
	# 바닥 전선. 두 포스트를 잇고 군데군데 고정쇠로 눌려 있다.
	ci.draw_rect(Rect2(Vector2(-half, -4.0), Vector2(half * 2.0, 4.0)), Color(0.075, 0.08, 0.095))
	ci.draw_rect(Rect2(Vector2(-half, -4.0), Vector2(half * 2.0, 1.0)), Color(0.34, 0.36, 0.41))
	var clamps: int = maxi(2, int(half * 2.0 / 70.0))
	for i in range(1, clamps):
		var cx: float = -half + half * 2.0 * float(i) / float(clamps)
		ci.draw_rect(Rect2(Vector2(cx - 4.0, -6.0), Vector2(8.0, 6.0)), Color(0.24, 0.255, 0.295))
		ci.draw_rect(Rect2(Vector2(cx - 4.0, -6.0), Vector2(8.0, 1.0)), Color(0.46, 0.49, 0.55))
	# 절연 포스트: 받침, 주름진 애자 세 겹, 쇠구슬 머리.
	for sx in [-half, half]:
		var x: float = float(sx)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 11.0, 0.0), Vector2(x - 7.0, -6.0), Vector2(x + 7.0, -6.0), Vector2(x + 11.0, 0.0)]),
			Color(0.20, 0.215, 0.25))
		ci.draw_line(Vector2(x - 7.0, -6.0), Vector2(x + 7.0, -6.0), Color(0.48, 0.52, 0.58), 1.0)
		ci.draw_rect(Rect2(Vector2(x - 2.5, -26.0), Vector2(5.0, 20.0)), Color(0.27, 0.19, 0.155))
		for i in 3:
			var y: float = -9.5 - float(i) * 5.4
			var w: float = 8.4 - float(i) * 0.9
			ci.draw_polygon(PackedVector2Array([Vector2(x - w, y), Vector2(x - w * 0.62, y - 3.8), Vector2(x + w * 0.62, y - 3.8), Vector2(x + w, y)]),
				PackedColorArray([Color(0.52, 0.34, 0.25), Color(0.66, 0.46, 0.35), Color(0.40, 0.255, 0.19), Color(0.27, 0.165, 0.125)]))
		ci.draw_circle(Vector2(x, TIP_Y), 4.6, Color(0.30, 0.33, 0.38))
		ci.draw_circle(Vector2(x - 1.2, TIP_Y - 1.4), 1.9, Color(0.66, 0.72, 0.80))

func _draw() -> void:
	var ct: float = _cycle_t()
	if ct < IDLE_DUR:
		return
	var step: int = int(_t * 10.0)          # 꺾인 모양이 바뀌는 박자. 밝기는 바뀌지 않는다(광과민)
	if ct < IDLE_DUR + TELE_DUR:
		# 예고: 전선이 주황으로 달아오르고 포스트 머리에서 짧은 전기가 샌다. 켜졌다 꺼지지 않고 진해지기만 한다.
		var k: float = (ct - IDLE_DUR) / TELE_DUR
		Fx.shape(self, FxRecipes.K_GLOW, Vector2(0.0, -4.0), Vector2(half * 1.10, 15.0), Color(WARN.r, WARN.g, WARN.b, 0.20 + 0.50 * k))
		draw_line(Vector2(-half, -2.5), Vector2(half, -2.5), Color(WARN.r, WARN.g, WARN.b, 0.25 + 0.65 * k), 2.0)
		for sx in [-half, half]:
			var x: float = float(sx)
			var side: float = 1.0 if x < 0.0 else -1.0
			Fx.shape(self, FxRecipes.K_GLOW, Vector2(x, TIP_Y), Vector2.ONE * (16.0 + 12.0 * k), Color(WARN.r, WARN.g, WARN.b, 0.40 + 0.45 * k))
			Fx.shape(self, FxRecipes.K_CORE, Vector2(x, TIP_Y), Vector2.ONE * (3.5 + 3.0 * k), Color(WARN.r, WARN.g, WARN.b, 0.60 + 0.40 * k))
			Fx.bolt(self, Vector2(x, TIP_Y), Vector2(x + side * (18.0 + 14.0 * k), -4.0), 7.0, Color(1.0, 0.82, 0.55, 0.35 + 0.50 * k), step + (3 if x > 0.0 else 0))
		return
	# 방전: 두 머리를 잇는 전기와 바닥을 기는 전기. 위험한 높이(BAND_H)만큼 달아오른 기운이 찬다.
	var bt: float = (ct - IDLE_DUR - TELE_DUR) / BURST_DUR
	var on: float = smoothstep(0.0, 0.05, bt) * (1.0 - 0.80 * smoothstep(0.92, 1.0, bt))
	var live: Color = LIVE
	draw_polygon(PackedVector2Array([Vector2(-half, 0.0), Vector2(-half, -BAND_H), Vector2(half, -BAND_H), Vector2(half, 0.0)]),
		PackedColorArray([Color(live.r, live.g, live.b, 0.30 * on), Color(live.r, live.g, live.b, 0.07 * on), Color(live.r, live.g, live.b, 0.07 * on), Color(live.r, live.g, live.b, 0.30 * on)]))
	Fx.shape(self, FxRecipes.K_GLOW, Vector2(0.0, -4.0), Vector2(half * 1.08, 20.0), Color(WARN.r, WARN.g, WARN.b, 0.70 * on))
	var n: int = maxi(2, int(round(half * 2.0 / 105.0)))
	var span: float = half * 2.0 / float(n)
	for i in n:
		var a := Vector2(-half + span * float(i), -9.0 if i > 0 else TIP_Y)
		var b := Vector2(-half + span * float(i + 1), -9.0 if i < n - 1 else TIP_Y)
		Fx.bolt(self, a, b, 13.0, Color(live.r, live.g, live.b, on), step + i * 7)
	var m: int = maxi(2, n - 1)
	var span2: float = half * 2.0 / float(m)
	for i in m:
		Fx.bolt(self, Vector2(-half + span2 * float(i), TIP_Y - 4.0 * sin(float(i) * 2.1)), Vector2(-half + span2 * float(i + 1), TIP_Y - 4.0 * sin(float(i + 1) * 2.1)),
			14.0, Color(live.r, live.g, live.b, 0.72 * on), int(_t * 7.0) + i * 11 + 29)
	for sx in [-half, half]:
		Fx.shape(self, FxRecipes.K_GLOW, Vector2(float(sx), TIP_Y), Vector2(34.0, 34.0), Color(live.r, live.g, live.b, 0.85 * on))
		Fx.shape(self, FxRecipes.K_CORE, Vector2(float(sx), TIP_Y), Vector2(8.0, 8.0), Color(live.r, live.g, live.b, on))
