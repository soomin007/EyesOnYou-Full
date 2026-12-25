extends Node

# 중앙 배선실(route_wiring)의 움직이는 조각을 게임 방에 놓고 몇 장면을 찍는다. 싸움의 규칙은 없고 그림이 맞물리는지만 본다.
# 조각의 이름과 기준점은 docs/design/final_boss.md 의 "무대의 부품" 절에 있고, 여기의 함수들이 그 절의 본보기다.
# 실행: python tools/map_shots.py run <출력 폴더> --scene wiring --shards 1 [--only rest,train] [--night] [--no-hud] [--size 1600x720 --touch]
#   --night 를 주면 불이 꺼진 방에 매듭의 실과 보스의 눈빛을 대신하는 빛만 얹는다. 보스는 자리를 보여 주는 대역이다(SHOT_BOSS=0 이면 빼고 찍는다).

const STAGE_SCENE: String = "res://scenes/stage.tscn"
const ROUTE: String = "route_wiring"
const FLOOR: float = 596.0
const DECK := Vector2(640.0, 404.0)
const XS: Array[float] = [440.0, 840.0]
const WINCH: float = 24.0                  # 도르래의 높이. 쇠줄이 여기서 내려온다
const HANG: float = 452.0                  # 추의 평소 윗면
const SOCKET: float = 14.0                 # 쇠줄이 추의 윗면보다 이만큼 위에서 끝난다
const ROPE: float = 300.0                  # 구운 쇠줄의 길이
const GUN := Vector2(60.0, 277.0)
const VALVE := Vector2(13.8, 574.1)
const KNOTS: Array[Vector2] = [Vector2(28.0, 565.0), Vector2(62.0, 469.0), Vector2(58.0, 373.0), Vector2(60.0, 277.0)]
const VIOLET: Color = Color(0.72, 0.42, 1.0)

# 그리는 차례. 방 그림은 -30, 기둥과 가새는 -15, 요원이 딛는 발판은 -6 이다. 그 사이에 보스와 열차와 추를 끼운다.
const Z_FIXED: int = -29                   # 벽과 천장에 붙은 밸브의 손잡이와 도르래
const Z_GUN: int = -5                      # 포탑. 위 발코니를 벽 위로 당기는 쇠막대(-6)보다 앞에 나와 있다
const Z_HEAD: int = -22
const Z_HAND: int = -18
const Z_TRAIN: int = -12
const Z_WEIGHT: int = -10
const Z_DECK: int = -4
const Z_THREAD: int = 4

# 장면마다 [추의 윗면 둘, 총구가 숙인 각 둘(도), 열차의 앞 끝과 방향(방향이 0 이면 없다), 발판(0~2, 3 이면 부서지는 중), 추가 부서진 정도]
# 도르래는 추가 오르내린 만큼 돌고, 밸브의 손잡이는 왼쪽 추가 움직인 장면에서 함께 돌려 본다.
const SCENES: Dictionary = {
	"rest": [HANG, HANG, 12.0, 12.0, 0.0, 0, 0, 0.0],
	"train_right": [HANG, HANG, 30.0, 12.0, 905.0, 1, 0, 0.0],
	"train_left": [HANG, HANG, 12.0, 30.0, 236.0, -1, 0, 0.0],
	"weights": [250.0, 544.0, 80.0, -9.0, 0.0, 0, 1, 0.0],
	"cracked": [HANG, HANG, -55.0, 45.0, 0.0, 0, 2, 0.0],
	"broken": [HANG, HANG, 20.0, 20.0, 0.0, 0, 3, 0.5],
}

var _out: String = "user://wiring_shots"
var _saved: int = 0

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_out = OS.get_environment("SHOT_OUT")
	if OS.get_environment("SHOT_TOUCH") == "1":
		OrientationGuard.set("_touch_cached", 1)
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()

func _run() -> void:
	var only: PackedStringArray = OS.get_environment("SHOT_ONLY").split(",", false)
	for id: String in SCENES:
		if only.is_empty() or only.has(id):
			await _shoot(id, SCENES[id])
	print("[SHOTS] DONE saved=", _saved)
	get_tree().quit()

func _shoot(id: String, how: Array) -> void:
	GameState.start_main_game()
	GameState.playground_active = true          # 이야기의 장면이 끼어들어 불을 끄지 않게 한다(Trial.arm 과 같다)
	GameState.rival_lock_beat4_shown = true
	GameState.rival_lock_beat5_shown = true
	GameState.player_level = 99
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.current_stage = 3
	GameState.record_route_choice({"id": ROUTE, "tags": [], "risk": 1}, "")
	GameState.current_segment = 0
	seed(20261222)
	var stage: Node = (load(STAGE_SCENE) as PackedScene).instantiate()
	add_child(stage)
	for i in 30:
		await get_tree().physics_frame
	var night: bool = OS.get_environment("SHOT_NIGHT") == "1"
	if night:
		(stage.get("dark") as StageDark).cut()
		for i in 260:
			await get_tree().physics_frame
	get_tree().paused = true
	for e in get_tree().get_nodes_in_group("enemy"):      # 적을 적지 않은 방에 채워 넣는 졸병이다. 싸움의 코드는 이들을 부르지 않는다
		(e as CanvasItem).visible = false
	if OS.get_environment("SHOT_HUD") == "0":
		for c in stage.get_children():
			if c is CanvasLayer:
				(c as CanvasLayer).visible = false
	if BakedRoom.live == null:
		print("[SHOTS] FAIL 구운 방이 없다")
		stage.queue_free()
		return
	_fixed(stage, float(how[2]), float(how[3]), [float(how[0]) - HANG, float(how[1]) - HANG])
	for i in 2:
		_weight(stage, i, float(how[i]), float(how[7]))
	if int(how[5]) != 0:
		_train(stage, float(how[4]), int(how[5]))
	_deck(stage, int(how[6]))
	if OS.get_environment("SHOT_BOSS") != "0":
		_stand_in(stage, night)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img != null and img.save_png("%s/%s.png" % [_out, id]) == OK:
		_saved += 1
	stage.queue_free()
	get_tree().paused = false
	await get_tree().process_frame
	await get_tree().process_frame

# 조각 하나를 놓는다. at 은 조각의 기준점이 올 자리다. 앞뒤로 보이는 정도는 셰이더가 자리에 맞춰 고친다.
func _put(stage: Node, who: String, at: Vector2, z: int) -> Node2D:
	var n: Node2D = BakedRoom.live.loose(who)
	n.position = at
	n.z_index = z
	stage.add_child(n)
	return n

# 벽과 천장에 붙은 것. lean 은 총구가 수평에서 숙인 각(도)이고 음수면 위를 본다. 오른쪽 포탑은 반대로 돌린다.
func _fixed(stage: Node, lean_l: float, lean_r: float, fell: Array) -> void:
	for i in 2:
		var end: String = ["_l", "_r"][i]
		var way: float = [1.0, -1.0][i]
		var lean: float = deg_to_rad([lean_l, lean_r][i] as float) * way
		_put(stage, "sheave" + end, Vector2(_flip(418.0, i), WINCH), Z_FIXED).rotation = (fell[i] as float) / 22.0 * way
		_put(stage, "wheel" + end, Vector2(_flip(VALVE.x, i), VALVE.y), Z_FIXED).rotation = (fell[0] as float) * 0.0025 * way
		_put(stage, "gun_barrel" + end, Vector2(_flip(GUN.x, i), GUN.y), Z_GUN).rotation = lean
		_put(stage, "gun_body" + end, Vector2(_flip(GUN.x, i), GUN.y), Z_GUN).rotation = lean

func _flip(x: float, i: int) -> float:
	return x if i == 0 else 1280.0 - x

# 추와 쇠줄. gone 이 0 보다 크면 줄이 끊기고 추가 부서진 뒤의 모습이다.
func _weight(stage: Node, i: int, top: float, gone: float) -> void:
	var rope: Node2D = _put(stage, "rope", Vector2(XS[i], WINCH), Z_WEIGHT)
	if gone > 0.0:
		rope.scale.y = 96.0 / ROPE
		_put(stage, "rope_end", Vector2(XS[i], WINCH + 95.0), Z_WEIGHT)
		for j in 4:
			var home := Vector2(XS[i], 0.0) + ([Vector2(-25.0, 26.0), Vector2(24.0, 26.0), Vector2(-1.0, 13.0), Vector2(-2.0, 39.0)][j] as Vector2)
			var off := Vector2([-20.0, 24.0, 6.0, -4.0][j] as float, [14.0, 26.0, -22.0, 40.0][j] as float) * gone
			_put(stage, "weight_chip_%d" % j, home + Vector2(0.0, HANG + 46.0) + off, Z_WEIGHT).rotation = [-0.5, 0.35, 0.8, -0.2][j] * gone
		return
	rope.scale.y = (top - SOCKET - WINCH) / ROPE
	_put(stage, ["weight_l", "weight_r"][i], Vector2(XS[i], top), Z_WEIGHT)

# 열차. front 는 앞머리의 앞 끝이고 way 는 달리는 쪽이다. 왼쪽으로 달릴 때는 좌우로 뒤집는다.
func _train(stage: Node, front: float, way: int) -> void:
	var x: float = front - 88.0 * float(way)
	for who: String in ["loco", "car_reel", "car_box", "car_tarp", "car_scrap"]:
		_put(stage, who, Vector2(x, FLOOR), Z_TRAIN).scale.x = float(way)
		x -= (184.0 if who == "loco" else 176.0) * float(way)

func _deck(stage: Node, hurt: int) -> void:
	if hurt < 3:
		_put(stage, "deck_%d" % hurt, DECK, Z_DECK)
		return
	for i in 9:
		var home: Vector2 = _chip(i)
		var side: float = signf(home.x - DECK.x + 0.1)
		var drop: float = 96.0 - absf(home.x - DECK.x) * 0.42 + 9.0 * float(i % 3)
		_put(stage, "chip_%d" % i, home + Vector2(-side * drop * 0.16, drop), Z_DECK).rotation = side * drop * -0.0052

# 조각이 도는 축의 제자리
func _chip(i: int) -> Vector2:
	return [Vector2(528.0, 417.0), Vector2(580.0, 417.0), Vector2(622.5, 417.0), Vector2(658.5, 417.0), Vector2(702.5, 417.0), Vector2(753.5, 417.0),
		Vector2(626.0, 412.0), Vector2(646.0, 424.0), Vector2(612.0, 434.0)][i]

# 보스의 자리와 실. 불이 꺼졌을 때 무엇이 남는지 보려고 단순한 도형으로 세운다.
func _stand_in(stage: Node, night: bool) -> void:
	var p := Polygon2D.new()
	var ring := PackedVector2Array()
	for i in 48:
		ring.append(Vector2(640.0, 188.0) + Vector2.from_angle(TAU * float(i) / 48.0) * 93.0)
	p.polygon = ring
	p.color = Color(0.055, 0.045, 0.075)
	p.z_index = Z_HEAD
	stage.add_child(p)
	for s in [-1.0, 1.0]:
		var hand := Polygon2D.new()                # 쉬는 손. 깊이 150 에 떠 있으므로 맨 위 발판과 기둥의 뒤에 그려져야 한다
		var x: float = 640.0 + 250.0 * float(s)
		hand.polygon = PackedVector2Array([Vector2(x - 30.0, 262.0), Vector2(x + 30.0, 262.0), Vector2(x + 34.0, 330.0), Vector2(x + 22.0, 384.0), Vector2(x - 22.0, 384.0), Vector2(x - 34.0, 330.0)])
		hand.color = Color(0.62, 0.61, 0.60)
		hand.z_index = Z_HAND
		stage.add_child(hand)
		var e := Polygon2D.new()
		var o := PackedVector2Array()
		for i in 20:
			o.append(Vector2(640.0 + 20.0 * float(s), 188.0) + Vector2.from_angle(TAU * float(i) / 20.0) * Vector2(9.0, 6.0))
		e.polygon = o
		e.color = VIOLET
		e.z_index = Z_HEAD + 1
		stage.add_child(e)
	for i in 8:
		var k: Vector2 = KNOTS[i % 4]
		var to := Vector2(k.x if i < 4 else 1280.0 - k.x, k.y)
		var l := Line2D.new()
		l.width = 1.6
		l.default_color = Color(VIOLET, 0.75 if night else 0.45)
		var from := Vector2(640.0 + (110.0 if i >= 4 else -110.0), 150.0)
		for j in 13:
			var u: float = float(j) / 12.0
			l.add_point(from.lerp(to, u) + Vector2(0.0, 46.0 * sin(PI * u)))
		l.z_index = Z_THREAD
		stage.add_child(l)
