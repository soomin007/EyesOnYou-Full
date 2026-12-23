class_name FxSprite
extends Node2D

# 노드에 붙어 다니는 짧은 이펙트 한 장(총구 불빛, 방어막). play()를 부를 때마다 처음부터 다시 재생된다.
# 이펙트 층(FxLayer)에 띄우면 움직이는 몸보다 한 박자 뒤처지므로, 몸에 붙어야 하는 것만 이것으로 그린다.

var kind: int = FxRecipes.K_FLARE
var half: Vector2 = Vector2(20.0, 16.0)
var tint: Color = Color.WHITE
var life: float = 0.08
var grow: float = 1.0            # 끝날 때의 크기 배율
var fade: bool = false           # 모양이 스스로 사그라들지 않는 종류(막)는 이것으로 옅어지게 한다
var is_flash: bool = true        # 번쩍임이면 화면 효과를 껐을 때 옅어진다

var _t: float = 0.0
var _pattern: int = 0
var _once: bool = false
static var _rng := RandomNumberGenerator.new()

static func _static_init() -> void:
	_rng.seed = 4100

func _init() -> void:
	visible = false
	# 자리를 옮기자마자 그린다. 보간을 켜 두면 첫 프레임이 옛 자리(부모의 발밑)에 나온다.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func _ready() -> void:
	material = Fx.material()
	set_process(false)

func play() -> void:
	_t = 0.0
	_pattern = _rng.randi() & 63
	visible = true
	set_process(true)
	queue_redraw()

# 한 번 재생하고 스스로 사라진다.
func play_once() -> void:
	_once = true
	play()

func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		if _once:
			queue_free()
		visible = false
		set_process(false)
		return
	queue_redraw()

func _draw() -> void:
	if is_flash and _t <= 0.0:
		FxLight.flash(global_position, tint, 1.7, 90.0 + half.x * 4.0, 0.12, 40.0, 24.0)   # 총구와 막의 빛이 곁의 벽에 묻는다
	var u: float = clampf(_t / maxf(0.01, life), 0.0, 1.0)
	var c: Color = tint
	if is_flash and not GameState.screen_fx_enabled:
		c.a *= 0.4
	if fade:
		c.a *= 1.0 - u
	Fx.shape(self, kind, Vector2.ZERO, half * lerpf(1.0, grow, 1.0 - (1.0 - u) * (1.0 - u)), c, u, _pattern)
