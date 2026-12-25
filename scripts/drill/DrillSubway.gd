class_name DrillSubway
extends DrillStage

# 첫째 방, 지하철 선로. 요원은 본편에서 하던 그대로 열차를 피해 대피 칸에 숨는다. 보스는 요원이 있는 곳으로 곧장 오므로
# 칸 앞의 선로에 내려와 눈을 들이밀고 들여다본다. 그때 열차가 보스를 들이받는다.
#
# 보스도 열차를 안다. 요원을 뒤쫓는 동안에는 열차가 올 때 알아서 높이 떠오른다. 들여다보거나 내려치느라 몸을 낮췄을 때만 치인다.

const DROP: Vector2 = Vector2(3820.0, 258.0)      # 보스가 천장을 부수고 떨어지는 자리(승강장 위)
const FIRST: float = 4.2                 # 보스가 내려온 뒤 첫 신호까지
const FIRST_AGAIN: float = 2.6           # 쓰러진 뒤에 다시 할 때
const PEEK: Vector2 = Vector2(98.0, 70.0)         # 들여다보는 보스의 자리. 요원에게서 옆으로, 바닥에서 위로
const CEILING: float = -96.0             # 화면에 보이는 천장의 아래쪽

var train: DrillTrain = null
var hits: int = 0
var _gaze: float = 0.0                   # 대피 칸을 비추는 눈빛의 세기(0~1)
var _cone: Node2D = null
var _hole: float = 0.0                   # 부서진 천장에서 새는 빛

func furnish() -> void:
	train = DrillTrain.new()
	train.stage = self
	host.add_child(train)
	var niches: Array = []
	for nx in host._map_data.get("cover_niches", []):
		if float(nx) > span.x and float(nx) < span.y:
			niches.append(float(nx))
	train.setup({"telegraph": 2.2, "dmg": 1, "lights": [3500.0, 4300.0]}, host.GROUND_Y, host.STAGE_LENGTH, niches, float(host._map_data.get("niche_half", 90.0)))
	# 왼쪽 끝은 켜져 있는 빛 차단막이 막는다. 열차는 빛을 그냥 지나간다.
	var at := Vector2(span.x + 4.0, host.GROUND_Y - 330.0)
	DeviceArt.gate_emitters(host, at, 330.0, -2)
	var field: Node2D = DeviceArt.gate_field(host, 330.0)
	field.position = at
	field.z_index = -2
	field.modulate = DeviceArt.DANGER
	_cone = Fx.canvas(host, _draw_gaze, 3)

func enter_boss(again: bool) -> void:
	if not again:
		if not await rest(0.55):
			return
		quake(4.0, 0.5)
		SfxPlayer.play_at("debris_near", Vector2(DROP.x, 0.0), 0.0, 0.9)
		for i in 3:
			Fx.smoke_pop(host, Vector2(DROP.x - 70.0 + 70.0 * float(i), CEILING), 0.8, Color(0.42, 0.41, 0.40))
	if not await rest(0.5 if not again else 0.25):
		return
	var top := Vector2(DROP.x, CEILING)
	Fx.explosion(host, top, 120.0)
	for i in 5:                          # 부서진 천장의 덩이가 보스와 함께 쏟아진다
		var x: float = DROP.x - 110.0 + 55.0 * float(i)
		Fx.shards(host, Vector2(x, CEILING + 12.0 * float(i % 3)), Color(0.50, 0.48, 0.46), 2.4 - 0.3 * float(i % 3), DROP.y - CEILING)
	SfxPlayer.play_at("cover_break1", top, 2.0, 0.7)
	_hole = 1.0
	boss.drop_in(DROP, 0.26)
	engage()
	if await rest(0.26):
		for i in 4:
			var side: float = -1.0 if i < 2 else 1.0
			Fx.smoke_pop(host, DROP + Vector2(side * (40.0 + 60.0 * float(i % 2)), -12.0), 1.5 - 0.3 * float(i % 2), Color(0.44, 0.42, 0.40), 12.0)
		Fx.rubble(host, DROP + Vector2(-70.0, 0.0), 1.6)
		Fx.rubble(host, DROP + Vector2(70.0, 0.0), 1.6)
		Fx.shockwave(host, DROP, 220.0, Color(1.0, 0.78, 0.55))
	train.call_in(FIRST if not again else FIRST_AGAIN)

func hint() -> String:
	return "대피 칸에 숨으면 SENTINEL이 들여다보려고 선로로 내려옵니다. 열차가 올 때 숨으십시오."

# ─── 보스가 묻는 것 ───

func peek_at(p: Player) -> Vector2:
	if not p.hiding or p.global_position.y < host.GROUND_Y - 40.0 or train.towing:
		return Vector2.INF
	var way: float = -1.0 if p.global_position.x > (span.x + span.y) * 0.5 else 1.0      # 넓은 쪽에서 들여다본다
	return Vector2(p.global_position.x + PEEK.x * way, host.GROUND_Y - PEEK.y)

func high() -> bool:
	return train.close()

func perch(down: float) -> float:
	return host.GROUND_Y - 236.0 if high() else down

# 보스의 몸이 선로에 내려와 있는가. 쫓아다니며 스치는 것은 치이지 않는다.
func exposed(line: float) -> bool:
	return boss.act in [DrillBoss.Act.PEEK, DrillBoss.Act.LOCK, DrillBoss.Act.STUCK] and boss.global_position.y + 34.0 > line

# 조각은 열차 위로 높이 튀었다가, 짐차가 다 지나간 뒤 출구로 가는 길에 떨어진다.
func shed_way(_at: Vector2) -> Vector2:
	return Vector2(230.0, -880.0)

# ─── 열차 ───

func on_signal() -> void:
	pass

func on_passed() -> void:
	pass

# 열차가 보스를 들이받았다. 이 싸움에서 가장 먼저 나오는 큰 장면이다.
func on_hit(at: Vector2) -> void:
	hits += 1
	var mid: Vector2 = at + Vector2(-34.0, 6.0)
	boss.z_index = 4                                 # 차체(3) 앞에 꿰인다
	boss.rig.slant_to = -0.42
	boss.strike(DrillRun.CELL, 99.0)
	Fx.explosion(host, mid, 150.0)
	Fx.shockwave(host, mid, 340.0, Color(1.0, 0.72, 0.42))
	Fx.shards(host, mid, Color(0.62, 0.66, 0.74), 2.2, host.GROUND_Y - mid.y)
	Fx.spark_shower(host, mid, 2.6)
	Fx.spark_shower(host, mid + Vector2(30.0, -40.0), 1.8)
	FxLight.flash(mid, Color(1.0, 0.72, 0.42), 5.0, 760.0, 0.7, 70.0, 5.0)
	SfxPlayer.play_at("bomb_explode", mid, 3.0, 0.82, "boss_slam")
	SfxPlayer.play_at("cover_break2", mid, 3.0, 0.62)
	quake(20.0, 0.75)
	hush_music(-22.0, 2.6)
	freeze(0.12, 0.26, 0.85)

# 보스가 화면 밖으로 끌려 나갔다. 안 보이는 데서 한 번 더 부딪친다.
func on_gone() -> void:
	boss.vanish()
	if not await rest(0.32):
		return
	var edge := Vector2(view_x().y, host.GROUND_Y - 70.0)
	SfxPlayer.play("bomb_explode", -2.0, 0.62)
	Fx.explosion(host, edge + Vector2(70.0, 0.0), 190.0)
	Fx.smoke_pop(host, edge + Vector2(20.0, -10.0), 2.2, Color(0.32, 0.30, 0.30), 80.0)
	FxLight.flash(edge, Color(1.0, 0.55, 0.24), 5.0, 900.0, 0.9, 80.0, 3.2)
	quake(11.0, 0.7)
	clear_room(0.9)
	if await rest(1.0):
		say("rail", "SENTINEL이 열차에 정통으로 받혔습니다. 고리가 하나 떨어졌습니다.", 3.4)

# ─── 매 프레임 ───

func run(delta: float) -> void:
	var looks: bool = boss.act == DrillBoss.Act.PEEK or (boss.act == DrillBoss.Act.LOCK and (host.player as Player).hiding)
	_gaze = move_toward(_gaze, 1.0 if looks else 0.0, delta / (0.22 if looks else 0.12))
	_hole = move_toward(_hole, 0.0, delta / 2.4)
	if _hole > 0.0:
		FxLight.hold(Vector2(DROP.x, CEILING + 30.0), Color(0.62, 0.74, 0.92), 3.0 * _hole, 520.0, 60.0)
	if _gaze > 0.0:
		var lens: Color = SentinelRig.LENS[boss.phase - 1]
		FxLight.hold(_seen(), lens, 2.0 * _gaze, 250.0, 46.0)
	if _gaze > 0.0 or _hole > 0.0 or _cone.visible:
		_cone.visible = _gaze > 0.0 or _hole > 0.0
		_cone.queue_redraw()

# 눈빛이 닿는 자리. 숨은 요원의 몸이다.
func _seen() -> Vector2:
	return (host.player as Player).global_position + Vector2(0.0, -34.0)

# 칸 속으로 뻗은 눈빛과, 부서진 천장에서 내려오는 빛
func _draw_gaze(ci: Node2D) -> void:
	if _hole > 0.0:
		Fx.haze(ci, Vector2(DROP.x, CEILING - 20.0), Vector2(DROP.x, DROP.y), 90.0, Color(0.70, 0.82, 1.0, 0.34 * _hole), Color(0.70, 0.82, 1.0, 0.0), 40.0)
	if _gaze <= 0.0:
		return
	var lens: Color = SentinelRig.LENS[boss.phase - 1]
	var eye: Vector2 = boss.shown_at()
	var to: Vector2 = _seen()
	var far: Vector2 = eye + eye.direction_to(to) * (eye.distance_to(to) + 70.0)
	Fx.haze(ci, eye, far, 44.0, Color(lens.r, lens.g, lens.b, 0.50 * _gaze), Color(lens.r, lens.g, lens.b, 0.08 * _gaze), 26.0)
	Fx.shape(ci, FxRecipes.K_GLOW, to, Vector2(74.0, 62.0), Color(lens.r, lens.g, lens.b, 0.22 * _gaze))
