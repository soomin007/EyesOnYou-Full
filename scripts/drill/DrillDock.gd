class_name DrillDock
extends DrillStage

# 둘째 방, 하역장. 벨트가 요원을 보스 쪽으로 되돌린다. 요원은 벨트를 거슬러 달리거나 발판으로 건너서 높은 문을 지난다.
# 보스는 요원이 있는 곳으로 곧장 오므로 문틈으로 몸을 밀어 넣는다. 그때 문 옆의 붉은 스위치를 쏘면 문이 떨어져 보스를 찍는다.
# 스위치는 보스가 문의 건너편에서 다가올 때 살아난다. 일찍 쏘면 문이 보스 앞을 막았다가 다시 올라가므로 한 번 더 할 수 있다.

const GATE: float = 2950.0
const CLEAR: float = DrillBoss.HULL + DrillGate.HALF     # 보스의 가운데가 문에서 이보다 가까우면 문에 찍힌다
const FRONT: float = 150.0               # 문틈으로 들어가기 전에 몸을 낮추는 자리
const SQUEEZE: float = 190.0             # 문틈을 지나는 빠르기
const WAKE: float = 430.0                # 보스가 이만큼 가까워지면 스위치가 살아난다
const WAKE_AGAIN: float = CLEAR + 10.0   # 문을 한 번 헛되이 떨어뜨린 다음에는 보스가 문 밑에 들어설 때 살아난다. 쉬지 않고 쏘는 사람도 두 번째에는 맞힌다
const PIN_T: float = 2.6
const RAM_T: float = 0.80                # 닫힌 문을 한 번 들이받는 데 걸리는 시간

var gate: DrillGate = null
var hits: int = 0                        # 문이 보스를 찍은 수
var shuts: int = 0                       # 문이 빈 바닥에 떨어진 수
var _cross: float = 0.0                  # 문틈을 지나가는 방향. 지나가는 중이 아니면 0 이다
var _rammed: bool = false
var _spark: float = 0.0

func furnish() -> void:
	barrier(330.0)
	gate = DrillGate.new()
	gate.stage = self
	gate.position = Vector2(GATE, host.GROUND_Y)
	host.add_child(gate)

func enter_boss(again: bool) -> void:
	if not await rest(0.6 if not again else 0.25):
		return
	var at := Vector2(span.x - 20.0, host.GROUND_Y - 190.0)
	Fx.explosion(host, at, 130.0)
	Fx.shards(host, at, Color(0.46, 0.48, 0.50), 2.2, 190.0)
	Fx.smoke_pop(host, at, 1.8, Color(0.40, 0.40, 0.40))
	SfxPlayer.play_at("cover_break", at, 2.0, 0.7, "boss_burst")
	quake(12.0, 0.5)
	boss.burst_in(at + Vector2(-120.0, 0.0), Vector2(1100.0, 0.0), 0.30)
	engage()

func hint() -> String:
	return "철문을 지나간 다음 돌아서십시오. SENTINEL이 문 밑에 들어왔을 때 붉은 스위치를 쏘면 문이 떨어집니다."

# ─── 보스가 묻는 것 ───

# 요원이 문의 어느 쪽에 있는가(-1 왼쪽, 1 오른쪽). 문 바로 밑이면 보스와 같은 쪽으로 친다.
func _side(p: Player) -> float:
	var x: float = p.global_position.x - GATE
	return signf(x) if absf(x) > 54.0 else signf(boss.global_position.x - GATE)

func via(p: Player) -> Vector3:
	var b: Vector2 = boss.global_position
	var low: float = host.GROUND_Y - DrillRig.FULL.y * 0.5 - 8.0
	if _cross != 0.0:                      # 문이 떨어지기 시작해도 하던 대로 밀고 들어온다. 여기서 물러서면 다 걸려든 몸이 문이 닿기 전에 빠져나간다
		if (gate.up() or gate.state == DrillGate.S.FALL) and (b.x - GATE) * _cross < CLEAR:
			return Vector3(GATE + _cross * (CLEAR + 120.0), low, SQUEEZE)
		_cross = 0.0
	var from: float = signf(b.x - GATE)
	if _side(p) == from:
		return Vector3.INF
	if gate.up():
		if absf(b.y - low) < 24.0 and absf(b.x - GATE) < FRONT + 20.0:
			_cross = -from
		return Vector3(GATE + from * FRONT, low, DrillBoss.FLY)
	# 문이 닫혔다. 물러났다가 들이받는다
	var near: float = GATE + from * (CLEAR + 6.0)
	if fmod(clock(), RAM_T) < RAM_T * 0.5:
		_rammed = false
		return Vector3(near + from * 80.0, low, DrillBoss.FLY)
	if not _rammed and absf(b.x - near) < 18.0:
		_rammed = true
		gate.bang(7.0)
		quake(6.0, 0.25)
		var at := Vector2(GATE + from * DrillGate.HALF, b.y)
		Fx.impact(host, at, Vector2(from, 0.0), Fx.Mat.METAL, Color.WHITE, 2.2)
		Fx.spark_shower(host, at, 1.3)
		SfxPlayer.play_at("bomb_explode", at, -6.0, 1.35, "boss_slam")
	return Vector3(near, low, 1300.0)

func reach(p: Player) -> Vector2:
	if _side(p) > 0.0:
		return Vector2(GATE + CLEAR + 6.0, span.y - 60.0)
	return Vector2(span.x + 90.0, GATE - CLEAR - 6.0)

# ─── 문이 묻는 것 ───

# 문의 아래 끝이 바닥에서 edge 만큼 떠 있다. 보스의 몸에 닿았는가.
func under(edge: float) -> bool:
	if boss.act in [DrillBoss.Act.WAIT, DrillBoss.Act.HELD, DrillBoss.Act.FLEE, DrillBoss.Act.GONE]:
		return false
	return absf(boss.global_position.x - GATE) < CLEAR and edge <= host.GROUND_Y - boss.global_position.y + DrillBoss.BODY.y * 0.5 + 10.0

# 보스를 찍고 멈춘 문의 아래 끝
func pinned() -> float:
	return DrillBoss.SINK + DrillBoss.BODY.y * 0.5 + 4.0

func on_shut() -> void:
	shuts += 1
	quake(9.0, 0.3)
	SfxPlayer.play_at("bomb_explode", gate.position, -4.0, 0.9, "boss_slam")
	Fx.shockwave(host, gate.position, 150.0, Color(0.80, 0.78, 0.72))
	Fx.rubble(host, gate.position, 1.3)

# 문이 보스를 찍었다.
func on_crush() -> void:
	hits += 1
	_cross = 0.0
	var lean: float = signf(boss.global_position.x - GATE + 0.1)
	var free: float = DrillBoss.BODY.x * 0.5 - DrillGate.HALF - 8.0      # 몸이 문의 양쪽으로 삐져나와 있어야 어느 쪽에서 쏘아도 맞는다
	boss.global_position = Vector2(clampf(boss.global_position.x, GATE - free, GATE + free), host.GROUND_Y - DrillBoss.SINK)
	boss.rig.slant_to = 0.16 * lean
	boss.strike(DrillRun.CELL, PIN_T)
	var top := Vector2(GATE, host.GROUND_Y - gate.edge)
	Fx.explosion(host, top, 120.0)
	Fx.shockwave(host, gate.position, 300.0, Color(1.0, 0.76, 0.48))
	Fx.shards(host, top, Color(0.62, 0.66, 0.74), 2.0, gate.edge)
	Fx.spark_shower(host, top, 2.6)
	Fx.rubble(host, gate.position + Vector2(-60.0, 0.0), 1.8)
	Fx.rubble(host, gate.position + Vector2(60.0, 0.0), 1.8)
	FxLight.flash(top, Color(1.0, 0.72, 0.42), 5.0, 640.0, 0.6, 60.0, 5.0)
	SfxPlayer.play_at("bomb_explode", top, 3.0, 0.72, "boss_slam")
	SfxPlayer.play_at("cover_break", top, 3.0, 0.62, "boss_burst")
	quake(20.0, 0.6)
	hush_music(-14.0, 1.4)
	freeze(0.11, 0.35, 0.35)
	if await rest(0.45):
		say("dock", "SENTINEL이 문에 깔렸습니다. 지금은 움직이지 못합니다.", 2.6)

# 출구는 보스가 달아난 다음에 열린다. 요원이 서서 쏘는 자리가 출구 앞이라, 먼저 열면 쏘다 말고 나가 버린다.
func on_free() -> void:
	boss.rig.slant_to = 0.0
	Fx.explosion(host, boss.global_position, 80.0)
	quake(8.0, 0.3)
	gate.lift()
	boss.flee()
	clear_room(0.9)

# ─── 매 프레임 ───

func run(delta: float) -> void:
	var gap: float = boss.global_position.x - GATE
	var chasing: bool = boss.act in [DrillBoss.Act.COME, DrillBoss.Act.TRACK, DrillBoss.Act.LOCK, DrillBoss.Act.STUCK]
	var coming: bool = absf(gap) < (WAKE if shuts == 0 else WAKE_AGAIN) and _side(host.player as Player) != signf(gap)
	gate.wake(chasing and not done and gate.up() and (coming or absf(gap) < CLEAR))
	if gate.state == DrillGate.S.PIN:             # 깔린 동안 문과 몸 사이에서 불똥이 튄다
		_spark -= delta
		if _spark <= 0.0:
			_spark = 0.16
			gate.bang(1.6)
			Fx.spark_shower(host, Vector2(GATE + 26.0 * sin(clock() * 17.0), host.GROUND_Y - gate.edge), 0.9)
