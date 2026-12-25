class_name DrillGrid
extends DrillStage

# 셋째 방, 변전소. 보스가 첫 자리를 겨누는 순간 VEIL 이 불을 끈다. 보스는 배에 켠 등불이 닿는 곳만 보고, VEIL 은 바닥과 보스를 그려 준다.
# 아무것도 모르는 보스에게는 첫 발이 네 배로 박히지만, 쏜 자리로 보스가 등불을 비추며 온다. 등불에 걸리면 언제나처럼 곧장 내려친다.
# 불을 밝히던 전기는 바닥의 전극으로 간다. 어두워진 방에서 전극의 푸른 불꽃이 눈에 띈다.
# 그 한 쌍 사이에 보스가 내려앉으면 몸이 두 극을 이어 감전된다. 한 쌍은 한 번만 쓸 수 있다.
# 총을 보스에게 겨누는 일은 이 방에서만 VEIL 이 맡는다(DecoyAim).

const GATE: float = 2440.0               # 오른쪽 끝의 닫힌 문. 전기로 잠겨 있어서 전극이 다 타면 열린다
const DROP: Vector2 = Vector2(2160.0, 600.0)
const ZAP_T: float = 1.5
const WAKE: float = 0.8                  # 불이 꺼진 뒤 전극이 살아날 때까지

var hits: int = 0
var poles: Array[DrillPoles] = []
var _aim: DecoyAim = null
var _lamp: DecoyLamp = null
var _dark_t: float = -1.0                # 불이 꺼진 뒤로 흐른 시간. 켜져 있으면 음수다
var _flare: float = 0.0                  # 전기가 튀어 방이 밝아진 정도(0~1)
var _glow: float = 0.24
var _gate: Node2D = null

func furnish() -> void:
	barrier(330.0)
	for a in host.get_tree().get_nodes_in_group("electric_arc"):
		(a as ElectricArc).cut()                 # 저절로 튀는 방전은 이 방에 없다
	for z: Dictionary in host._map_data.get("arc_zones", []):
		if float(z["x1"]) > span.x and float(z["x2"]) < span.y:
			var q := DrillPoles.new()
			q.setup(float(z["x1"]), float(z["x2"]), host.GROUND_Y)
			host.add_child(q)
			poles.append(q)
	var top: float = host.GROUND_Y - StageMidGate.GATE_H
	_gate = Node2D.new()
	_gate.position = Vector2(GATE, top)
	_gate.z_index = 3
	host.add_child(_gate)
	DeviceArt.gate_door(_gate, StageMidGate.GATE_H, top + 6.0)

func enter_boss(again: bool) -> void:
	if not await rest(0.5 if not again else 0.2):
		return
	boss.drop_in(DROP, 0.24)
	SfxPlayer.play_at("cover_break1", Vector2(DROP.x, sky()), 1.0, 0.7)
	engage()
	if again:
		_go_dark()

func hint() -> String:
	return "바닥에서 푸른 불꽃이 튀는 두 기둥 사이로 SENTINEL을 부르십시오. 그 사이에 내려앉으면 감전됩니다."

# ─── 불을 끄는 일 ───

func _go_dark() -> void:
	_dark_t = 0.0
	host.dark._said = true                       # 이 방에서 할 말은 여기서 따로 한다
	host.dark._warned = true
	host.dark.cut()
	boss.blind = true
	_duck_to = -16.0
	_lamp = DecoyLamp.new()
	_lamp.boss = boss
	host.add_child(_lamp)
	_aim = DecoyAim.new()
	_aim.player = host.player as Player
	_aim.boss = boss
	host.add_child(_aim)
	say("dark", "제가 불을 껐습니다. SENTINEL은 이제 등불이 닿는 곳만 봅니다.", 3.4, true)

func _paint(key: String, value: Variant) -> void:
	for m in BakedRoom.live._skins.values():
		(m as ShaderMaterial).set_shader_parameter(key, value)

func run(delta: float) -> void:
	if _dark_t < 0.0:
		if boss.act == DrillBoss.Act.LOCK:
			_go_dark()
		return
	if _dark_t < WAKE and _dark_t + delta >= WAKE:
		SfxPlayer.play("lamp_break", -6.0, 1.6)
		for q in poles:
			q.wake()
	_dark_t += delta
	if _dark_t > 1.7 and _duck_to < -4.0:
		_duck_to = -4.0
	LightsOut.lit = boss.act in [DrillBoss.Act.TRACK, DrillBoss.Act.LOCK]
	_flare = move_toward(_flare, 1.0 if boss.act == DrillBoss.Act.HELD else 0.0, delta / (0.06 if boss.act == DrillBoss.Act.HELD else 0.9))
	if _flare > 0.0:
		LightsOut.show(LightsOut.dark * (1.0 - 0.72 * _flare))
	_glow = move_toward(_glow, 0.75 if boss.act in [DrillBoss.Act.STUCK, DrillBoss.Act.HELD] else 0.24, delta * 5.0)
	if boss.rig.mat != null:
		boss.rig.mat.set_shader_parameter("night_lit", _glow)
	if BakedRoom.live != null:
		_paint("lamp_n", 1 if _lamp.visible else 0)
		if _lamp.visible:
			_paint("lamp_at", PackedVector4Array([_lamp.pool()]))
			_paint("lamp_on", PackedFloat32Array([boss.lamp]))

# ─── 전극 ───

func on_slam(at: Vector2, _hit: bool) -> bool:
	for q in poles:
		if q.holds(at):
			_zap(q)
			return true
	return false

func _zap(q: DrillPoles) -> void:
	hits += 1
	q.burn(boss)
	boss.heard = Vector2.INF
	boss.strike(DrillRun.CELL, ZAP_T)
	var mid: Vector2 = boss.global_position
	Fx.explosion(host, mid + Vector2(0.0, -10.0), 90.0)
	Fx.shockwave(host, Vector2(mid.x, host.GROUND_Y), 320.0, Fx.ARC_BLUE)
	Fx.spark_shower(host, mid, 2.4, Fx.ARC_BLUE)
	Fx.shards(host, mid, Color(0.62, 0.66, 0.74), 1.6, host.GROUND_Y - mid.y)
	FxLight.flash(mid, Fx.ARC_BLUE, 5.0, 900.0, 0.8, 80.0, 4.0)
	SfxPlayer.play_at("power_cut", mid, 3.0, 1.5, "drill_zap")
	SfxPlayer.play_at("lamp_break", mid, 2.0, 0.7)
	SfxPlayer.play_at("bomb_explode", mid, -1.0, 1.15, "boss_slam")
	quake(16.0, 0.6)
	freeze(0.10, 0.35, 0.35)
	if await rest(0.45):
		say("zap", "SENTINEL이 감전됐습니다. 고리가 하나 더 떨어졌습니다.", 2.8)

func on_free() -> void:
	for q in poles:
		q.rest()
	if boss.hp > aim_hp:
		super()
		return
	boss.blind = false
	boss.flee()
	clear_room(0.7)

func on_worn() -> void:
	boss.blind = false
	super()

# 잠금이 풀린 문이 올라가고 출구까지 길이 열린다.
func opened() -> void:
	_ends[1].queue_free()
	host.camera.limit_right = int(host._world_size.x)
	SfxPlayer.play("gate_unlock")
	var tw: Tween = _gate.create_tween()
	tw.tween_property(_gate, "position:y", _gate.position.y - 440.0, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
