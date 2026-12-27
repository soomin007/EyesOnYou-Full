class_name CutShutter
extends Node2D

# 선로 끝을 막은 셔터. 시설 안으로 들어가는 길이다. 열차가 달려와 뚫는다.

const TOP: float = 120.0                 # 문틀의 아래. 지붕에서 뛰어도 머리가 닿지 않는다
const THICK: float = 30.0
const PANELS: int = 9
const FLAT: float = 9.0                  # 누운 판의 두께
const PAGE: String = "barrier"           # 구운 그림이 든 판
const FACES: Dictionary = {"front": "shut_front", "left": "shut_side", "right": "shut_side"}
const LEAF: Vector3 = Vector3(THICK, 300.0, 100.0)
const MID_Z: float = -6.0                # 문짝의 가운데가 요원보다 뒤에 있는 만큼. 앞 끝은 44 앞에 있다
const WIDE: float = 30.6                 # 날아가는 판의 너비. 판마다 길이는 다르다
const LANES: Array[float] = [-44.0, 30.0, -27.0, 24.0, -38.0, 34.0, -30.0, 27.0, -41.0]      # 판이 눕는 깊이. 요원이 걷는 줄은 비워 둔다

var stage: CutStage = null
var train: CutTrain = null
var gone: bool = false
var _wall: StaticBody2D = null
var _bits: Array = []                    # 날아가는 판 [자리, 빠르기, 각, 도는 빠르기, 크기]
var _leaf: MeshInstance2D = null         # 구운 문짝. 없으면 네모로 그린다
var _far: MeshInstance2D = null          # 요원의 뒤와 앞에 놓이는 판
var _near: MeshInstance2D = null
var _poses: Array = []                   # 판마다의 방향 [흐른 시간, 구르는 각, 구르는 빠르기, 누운 다음의 비스듬한 각, 바닥에 걸려 들린 높이]
var _rest: float = 0.0                   # 모두 멈춘 지 흐른 시간

# broken 이면 이미 뚫린 셔터다. 판들이 하역장 바닥에 누워 있다.
func setup(s: CutStage, at: float, broken: bool = false) -> void:
	stage = s
	position = Vector2(at, 0.0)
	z_index = -1
	if broken:
		gone = true
		for i in 4:
			var x: float = [612.0, 905.0, 968.0, 1090.0][i]
			_bits.append([Vector2(x, floor_at(x) - FLAT * 0.5), Vector2.ZERO, 0.0, 0.0, Vector2(96.0 - 9.0 * float(i), FLAT)])
			_poses.append([9.0, PI * (0.5 if i % 2 == 0 else -0.5), 0.0, [0.16, -0.24, 0.10, 0.30][i], 0.0])
		_strew()
		return
	_wall = StaticBody2D.new()
	_wall.collision_layer = 1
	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(THICK, 1400.0)
	col.shape = box
	_wall.add_child(col)
	_wall.position = Vector2(0.0, s.host.GROUND_Y - 700.0)
	add_child(_wall)
	if BakedDevice.here(PAGE):
		var mid := Vector3(0.0, TOP + LEAF.y * 0.5, MID_Z)
		_leaf = BakedDevice.new().block(FACES, Transform3D(Basis.IDENTITY, mid), LEAF, {"cut": Vector2i(3, 9)}).commit(self, 0, "Leaf")

# 날아가는 판을 담을 노드 둘. 판이 요원의 앞뒤로 흩어진다.
func _strew() -> void:
	if not BakedDevice.here(PAGE):
		return
	_far = BakedDevice.blank(self, 0, "Far")
	_near = BakedDevice.blank(self, 7, "Near")
	_far.z_as_relative = false
	_near.z_as_relative = false

func tall() -> float:
	return stage.host.GROUND_Y - TOP

func burst(v: float) -> void:
	gone = true
	_wall.queue_free()
	z_index = 7
	if _leaf != null:
		_leaf.queue_free()
		_strew()
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var h: float = tall() / float(PANELS)
	for i in PANELS:
		var y: float = TOP + h * (float(i) + 0.5)
		_bits.append([Vector2(0.0, y), Vector2(v * rng.randf_range(1.05, 1.9), rng.randf_range(-520.0, -60.0)), 0.0, rng.randf_range(-9.0, 9.0), Vector2(rng.randf_range(70.0, 130.0), h * 0.92)])
	for i in PANELS:
		_poses.append([0.0, 0.0, rng.randf_range(5.0, 11.0) * (1.0 if i % 3 != 1 else -1.0), rng.randf_range(-0.34, 0.34), 0.0])
	# 문에서 크게 터지고, 열차가 나아가는 쪽으로 작은 것이 잇달아 터진다. 열차가 그 불을 뚫고 나오도록 모두 열차보다 뒤에 그린다
	train.behind(func() -> void:
		for d: Array in [[Vector2(-10.0, -100.0), 165.0, 0.0], [Vector2(96.0, -172.0), 100.0, 0.08], [Vector2(204.0, -112.0), 68.0, 0.18]]:
			Fx.explosion(stage.host, Vector2(global_position.x, ground()) + (d[0] as Vector2), float(d[1]), Color(1.0, 0.86, 0.70), float(d[2])))
	train.clash(-70.0, 3.4)
	Fx.shards(stage.host, Vector2(global_position.x, ground() - 150.0), Color(0.55, 0.57, 0.62), 2.2, 150.0)
	Fx.spark_shower(stage.host, Vector2(global_position.x, ground() - 120.0), 3.0)
	Fx.smoke_pop(stage.host, Vector2(global_position.x, ground() - 40.0), 2.4, Color(0.34, 0.33, 0.34), ground())
	FxLight.flash(Vector2(global_position.x, ground() - 140.0), Color(1.0, 0.82, 0.58), 5.0, 900.0, 0.8, 90.0, 4.0)
	SfxPlayer.play("shutter_burst")
	stage.quake(18.0, 0.7)
	stage.freeze(0.10, 0.32, 0.50)

func ground() -> float:
	return stage.host.GROUND_Y

# 셔터에서 x 만큼 떨어진 자리의 바닥. 하역 승강장 위에서는 그 윗면이다.
func floor_at(x: float) -> float:
	var at: float = global_position.x + x
	return CutLine.DOCK_TOP if at > CutLine.DOCK and at < CutLine.DOCK_END else ground()

func _physics_process(delta: float) -> void:
	if not gone:
		return
	for b: Array in _bits:
		var vel: Vector2 = b[1]
		vel.y += 1500.0 * delta
		var at: Vector2 = b[0]
		var low: float = floor_at(at.x)
		at += vel * delta
		if floor_at(at.x) < low and at.y > floor_at(at.x) + 6.0:      # 승강장의 옆면에 부딪힌다
			at.x -= vel.x * delta
			vel.x *= -0.25
		low = floor_at(at.x) - FLAT * 0.5
		if at.y > low:
			if vel.y > 320.0:                     # 판마다 처음 떨어질 때만 난다. 튀어 오른 다음에는 이보다 느리다
				SfxPlayer.play_at("panel_fall", global_position + at, linear_to_db(clampf(vel.y / 900.0, 0.3, 1.0)))
			at.y = low
			vel = Vector2(vel.x * 0.55, -absf(vel.y) * 0.28)
			b[3] = float(b[3]) * 0.4
			if absf(vel.x) < 40.0:
				vel.x = 0.0
		if at.y > low - 26.0 and absf(vel.y) < 160.0:      # 다 떨어진 판은 넘어져 눕는다. 요원이 밟고 지나갈 만큼 얇아진다
			var s: Vector2 = b[4]
			b[4] = Vector2(s.x, move_toward(s.y, FLAT, 130.0 * delta))
			b[3] = 0.0
			b[2] = lerp_angle(float(b[2]), roundf(float(b[2]) / PI) * PI, 1.0 - exp(-11.0 * delta))
		b[0] = at
		b[1] = vel
		b[2] = float(b[2]) + float(b[3]) * delta
	if _far != null:
		_tumble(delta)
	else:
		queue_redraw()

# ── 구운 그림 ─────────────────────────────────────────────
# 판은 셔터의 한 층으로 붙어 있다가(길이가 앞뒤로 놓인다) 뜯기면서 옆으로 돌아 길이가 가로로 놓이고, 길이를 축으로 구르다가 납작하게 눕는다.
# 자리와 화면 속에서 도는 각은 위에서 셈한 그대로다. 구르는 각과 깊이는 그림에만 있고 판정에는 쓰지 않는다.

func _tumble(delta: float) -> void:
	if _rest > 0.4:
		return
	var still: bool = true
	for i in _bits.size():
		var b: Array = _bits[i]
		var p: Array = _poses[i]
		var lying: bool = (b[4] as Vector2).y <= FLAT
		p[0] = float(p[0]) + delta
		if lying or (b[4] as Vector2).y < WIDE - 0.1:                      # 눕기 시작하면 가까운 쪽으로 엎어지거나 젖혀진다
			var flat: float = (roundf(float(p[1]) / PI - 0.5) + 0.5) * PI
			p[1] = lerpf(float(p[1]), flat, 1.0 - exp(-13.0 * delta))
			still = still and absf(float(p[1]) - flat) < 0.01
		else:
			p[1] = float(p[1]) + float(p[2]) * delta
		still = still and lying and absf((b[1] as Vector2).x) < 1.0 and float(p[0]) > 0.6
	_rest = _rest + delta if still else 0.0
	var eye: Vector2 = Depth.eye(self) - global_position
	var from: Vector3 = Vector3(eye.x, eye.y, Depth.EYE_D) if _rest <= 0.4 else Vector3.INF      # 다 멈추면 여섯 면을 모두 놓고 다시 짓지 않는다
	var far := BakedDevice.new()
	var near := BakedDevice.new()
	for i in _bits.size():
		var b: Array = _bits[i]
		var p: Array = _poses[i]
		var size: Vector2 = b[4]
		var out: float = smoothstep(0.0, 1.0, clampf(float(p[0]) / 0.34, 0.0, 1.0))
		var turn: Basis = Basis(Vector3(0.0, 0.0, 1.0), float(b[2])) * Basis(Vector3(0.0, 1.0, 0.0), lerpf(-PI * 0.5, float(p[3]), out)) * Basis(Vector3(1.0, 0.0, 0.0), float(p[1]))
		var at: Vector2 = b[0]
		var need: float = (absf(turn.x.y) * size.x + absf(turn.y.y) * WIDE + absf(turn.z.y) * FLAT) * 0.5      # 도는 판의 아래 끝까지
		p[4] = move_toward(float(p[4]), maxf(0.0, at.y + need - floor_at(at.x)), 1200.0 * delta)
		var z: float = lerpf(MID_Z, LANES[i], out)
		var kind: int = 2 if i == PANELS - 1 or (_bits.size() < PANELS and i == 0) else (0 if size.x < 100.0 else 1)
		at.x += (1.0 - out) * (10.4 if i % 2 == 0 else -10.4)              # 두 겹의 겉판이 갈라져 나온다
		(far if z < 0.0 else near).block({"front": "plank_%d_front" % kind, "back": "plank_%d_back" % kind, "top": "plank_edge", "bottom": "plank_edge", "left": "plank_end", "right": "plank_end"},
			Transform3D(turn, Vector3(at.x, at.y - float(p[4]), z)), Vector3(size.x, WIDE, FLAT), {}, from)
	far.into(_far)
	near.into(_near)

func _draw() -> void:
	if _leaf != null or _far != null:
		return
	if not gone:
		var h: float = tall() / 14.0
		for i in 14:
			draw_rect(Rect2(-THICK * 0.5, TOP + h * float(i), THICK, h - 2.0), Color(0.27, 0.285, 0.32))
			draw_rect(Rect2(-THICK * 0.5, TOP + h * float(i), THICK, 2.0), Color(0.44, 0.46, 0.52))
		return
	for b: Array in _bits:
		draw_set_transform(b[0], float(b[2]))
		var s: Vector2 = b[4]
		draw_rect(Rect2(-s * 0.5, s), Color(0.27, 0.285, 0.32))
		draw_rect(Rect2(-s * 0.5, Vector2(s.x, 2.0)), Color(0.50, 0.52, 0.58))
	draw_set_transform(Vector2.ZERO)
