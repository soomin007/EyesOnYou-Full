class_name FinalExit
extends Node2D

# 중앙 배선실에서 나가는 길. 이 방의 벽에는 문이 없다. 요원은 왼쪽 터널로 들어왔고, 이기면 오른쪽 터널로 걸어 나간다.
# 표지는 처음부터 위 발코니 밑에 꺼진 채로 걸려 있다. 마지막 케이블을 끊으면 표지와 터널 속의 등이 켜지고, 그때부터 나갈 수 있다.

const SIGN: Vector2 = Vector2(1147.0, 455.0)      # 표지의 한가운데
const MOUTH: Rect2 = Rect2(1236.0, 506.0, 90.0, 90.0)      # 여기에 들어서면 나간다
const LAMP: Vector2 = Vector2(1296.0, 548.0)
const WARM := Color(1.0, 0.76, 0.48)
const WAKE: float = 0.45                 # 등이 다 켜질 때까지

var stage: FinalStage = null
var open: bool = false
var _t: float = 0.0
var _sign: MeshInstance2D = null
var _glow: MeshInstance2D = null

func _ready() -> void:
	z_index = -5
	_hang(false)
	if BakedDevice.here("common"):
		var b := BakedDevice.new()
		b.halo(LAMP, 128.0, 92.0, Color(WARM, 0.42), 1.7)
		b.halo(Vector2(1252.0, FinalStage.FLOOR + 3.0), 150.0, 15.0, Color(WARM, 0.36), 1.5)
		b.halo(SIGN, 78.0, 40.0, Color(WARM, 0.15), 1.8)
		_glow = b.commit(self, 0, "Glow")
		_glow.visible = false

# 다른 방의 출구에 걸린 것과 같은 표지다. 화살표만 터널 쪽을 가리킨다.
func _hang(lit: bool) -> void:
	if _sign != null:
		_sign.queue_free()
		_sign = null
	if not BakedDevice.here("still"):
		return
	var word: String = Loc.t("출구")
	var half: float = maxf(37.0, (UiKit.text_width(word, 15, 1) + 43.0) * 0.5)
	var b := BakedDevice.new()
	b.strip("exit_sign", Vector2(SIGN.x - half, SIGN.y + 181.0), half * 2.0, 30.0, {"own": Color.WHITE if lit else Color(0.10, 0.10, 0.11)})
	_sign = b.commit(self, 0, "Sign")
	var ink := Color(0.10, 0.065, 0.02)
	var p := MeshPainter.new()
	p.text(SIGN + Vector2(-half + 10.0, -9.4), word, 14.5, ink, 0.0, 0.0, 0.45)
	p.poly(PackedVector2Array([SIGN + Vector2(half - 22.0, -6.5), SIGN + Vector2(half - 12.0, 0.0), SIGN + Vector2(half - 22.0, 6.5)]), ink, 0.7)
	p.commit(_sign, 0, "Word")

func unlock() -> void:
	open = true
	_hang(true)
	if _glow != null:
		_glow.visible = true
		_glow.modulate = DeviceArt.fade(0.0)
	SfxPlayer.play("gate_unlock")
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	area.position = MOUTH.get_center()
	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = MOUTH.size
	col.shape = box
	area.add_child(col)
	area.body_entered.connect(stage.host.stage_clear._on_goal_reached)
	add_child(area)

func _process(delta: float) -> void:
	if not open:
		return
	_t += delta
	var k: float = smoothstep(0.0, WAKE, _t)
	if _glow != null:
		_glow.modulate = DeviceArt.fade(k)
	FxLight.hold(LAMP, WARM, 1.5 * k, 210.0, 60.0)

# 터널 속으로 걸어 나가는 요원. 판은 끝났으므로 조작도 판정도 없다. 터널에는 문턱이 없어 옆모습 그대로 화면 밖까지 달린다.
class Leave extends ExitWalk:
	const LATE: float = 1.6                  # 이만큼 지나면 어디에 있든 나간 것으로 친다
	const STEP: float = 0.27

	var past: float = 0.0                    # 여기를 지나면 화면에서 사라진 것이다
	var _pace: float = 0.0

	static func by(p: Player, x: float) -> Leave:
		var w := Leave.new()
		w._p = p
		w.past = x
		p.leaving = w
		p.flung = null
		return w

	func _walking() -> bool:
		return true

	func step(dt: float) -> void:
		if inside:
			_p.velocity = Vector2.ZERO
			return
		spent += dt
		_p.facing = 1
		_p.velocity.x = lerpf(maxf(_p.velocity.x, 0.0), RUN, 1.0 - exp(-dt * 10.0))
		if _p.is_on_floor():
			_p.velocity.y = 0.0
			_p.global_position.x += _p.velocity.x * dt      # 화면 끝을 막은 벽을 그대로 지나간다
			_pace += dt
			if _pace >= STEP:
				_pace -= STEP
				_sound("player_step")
		else:
			_p.fall(dt)
			_p.move_and_slide()
		_p.lit_by = Color.WHITE.lerp(WARM, 0.7 * smoothstep(LAMP.x - 130.0, LAMP.x - 30.0, _p.global_position.x))
		if _p.global_position.x >= past or spent > LATE:
			inside = true
			gone = true
			_p.visual.visible = false
