class_name NightLamp
extends StaticBody2D

# 천장에 매달린 등. 밑에 빛이 고이고, 한 발 맞으면 깨져서 꺼진다. 깨지는 소리에 경비가 살피러 온다.
# 빛이 닿는 자리는 딱 잘라 정한다. 바닥에 고인 빛의 가장자리가 곧 드러나고 숨는 경계다.

const TOP_HALF: float = 13.0         # 갓의 반너비. 빛은 여기서부터 벌어진다
const HOLD: float = 0.16             # 꺼질 때 남는 불씨가 사그라지는 시간

var reach: float = 120.0             # 바닥에 고인 빛의 반너비
var foot: float = 600.0              # 빛이 닿는 바닥의 윗면
var lit: bool = true
var watched: float = 0.0             # 이 빛 속을 지켜보는 경비가 있는 정도(0~1). 있으면 바닥의 줄이 주황이 된다
var glow: float = 1.0                # 눈에 보이는 밝기(0~1)
var bare: bool = false               # 구운 그림에 이 등이 없는가. 그러면 벽에서 굽어 나온 갓등을 여기서 그린다
var cue: String = ""                 # 깨질 때 뜨는 자막의 이름(Accessibility.CAPTION_MAP). 비워 두면 전등이다
var _shaft: MeshInstance2D = null

static func hang(host: Node, d: Dictionary) -> NightLamp:
	var l := NightLamp.new()
	l.name = "NightLamp"
	l.reach = float(d.get("reach", 120.0))
	l.foot = float(d.get("foot", 600.0))
	l.bare = bool(d.get("bare", false))
	l.position = d["pos"]
	host.add_child(l)
	l.reset_physics_interpolation()
	return l

func _ready() -> void:
	add_to_group("night_lamp")
	add_to_group("boss_hittable")    # 요원의 탄이 맞히는 것들의 이름이다(Bullet._on_body_entered)
	collision_layer = 4
	collision_mask = 0
	z_index = 1
	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(34.0, 20.0)
	col.shape = box
	add_child(col)
	_shaft = NightBeam.pool(self)
	add_child(_shaft)

func _process(delta: float) -> void:
	var to: float = 1.0 if lit else 0.0
	if glow != to:
		glow = move_toward(glow, to, delta / HOLD)
		_shaft.visible = glow > 0.0
		_shaft.modulate.a = glow
	queue_redraw()

# 이 자리에 빛이 드는 정도(0~1). 셰이더의 가장자리와 같은 폭으로 옅어지고, 0.5 가 경계다.
func light_at(at: Vector2) -> float:
	if not lit or at.y < position.y or at.y > foot + 6.0:
		return 0.0
	return smoothstep(6.0, -6.0, absf(at.x - position.x) - half_at(at.y))

func half_at(y: float) -> float:
	return lerpf(TOP_HALF, reach, clampf((y - position.y) / maxf(foot - position.y, 1.0), 0.0, 1.0))

# 탄에 맞았다. 이름은 Bullet 이 부르는 것과 같아야 한다.
func take_damage(_amount: int, _from_dir: int = 0) -> bool:
	if lit:
		smash()
	return false

func smash() -> void:
	lit = false
	set_deferred("collision_layer", 0)
	SfxPlayer.play_at("lamp_break", global_position, 0.0, 1.0, cue)
	Fx.impact(get_parent(), global_position + Vector2(0.0, 6.0), Vector2.DOWN, Fx.Mat.METAL, Color(1.0, 0.86, 0.58))
	EnemySenses.make_noise(self, Vector2(global_position.x, foot - 20.0), NightRules.HEAR_LAMP)
	if NightRules.stage != null:
		NightRules.stage.on_lamp_broken(self)

# VEIL 이 조명을 이어받아 껐다(StageNight.take_lights). 깨진 것이 아니라서 소리가 나지 않고, 경비가 살피러 오지도 않는다.
func douse() -> void:
	lit = false
	set_deferred("collision_layer", 0)

# 만남을 다시 시작할 때 제 모습으로 돌아온다.
func mend(whole: bool) -> void:
	lit = whole
	glow = 1.0 if whole else 0.0
	collision_layer = 4 if whole else 0
	_shaft.visible = whole
	_shaft.modulate.a = glow

func _draw() -> void:
	# 매단 줄과 갓은 방 그림이 없을 때만 여기서 그린다. 불이 드는 면은 늘 여기서 그린다.
	if BakedRoom.live == null:
		draw_line(Vector2(0.0, -300.0), Vector2(0.0, -10.0), Color(0.10, 0.12, 0.14), 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-6.0, -12.0), Vector2(6.0, -12.0), Vector2(17.0, 2.0), Vector2(-17.0, 2.0)]), Color(0.16, 0.18, 0.20))
	elif bare:
		var skin: Color = Color(0.055, 0.065, 0.080).lerp(Color(0.24, 0.25, 0.26), 1.0 - LightsOut.dark)
		draw_rect(Rect2(-6.0, -31.0, 12.0, 9.0), skin.darkened(0.25))
		draw_polyline(PackedVector2Array([Vector2(0.0, -26.0), Vector2(0.0, -15.0), Vector2(0.0, -7.0)]), skin, 3.0, true)
		draw_colored_polygon(PackedVector2Array([Vector2(-5.0, -9.0), Vector2(5.0, -9.0), Vector2(17.0, 2.0), Vector2(-17.0, 2.0)]), skin)
		draw_line(Vector2(-5.0, -9.0), Vector2(5.0, -9.0), skin.lightened(0.16), 1.5, true)
	var cold := Color(0.10, 0.11, 0.12)
	var hot := Color(1.0, 0.95, 0.82)
	draw_colored_polygon(PackedVector2Array([Vector2(-14.0, 1.0), Vector2(14.0, 1.0), Vector2(11.0, 5.0), Vector2(-11.0, 5.0)]), cold.lerp(hot, glow))
