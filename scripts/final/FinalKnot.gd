class_name FinalKnot
extends AnimatableBody2D

# 케이블이 꽂힌 자리. 케이블에 빛이 흐르는 동안에만 총알에 맞고, 정한 만큼 맞으면 플러그가 뽑힌다.
# 총알의 세기는 세지 않는다. 한 발은 한 발이다. 스킬을 어떻게 키웠든 같은 손맛으로 뽑히게 하려는 것이다.
# solid 는 추처럼 요원이 딛고 다니는 단단한 물건이다. 그 몸은 빛이 흐르지 않을 때에도 벽 노릇을 한다.

signal cut
signal jolted
signal grazed                            # 방금 맞아서 세지 않은 총알

var solid: bool = false
var need: int = 0                        # 묶일 때 정한 수
var left: int = 0
var open: bool = false                   # 지금 총알에 맞는가
var glow: float = 0.0                    # 방금 맞은 빛(0~1)
var _box: CollisionShape2D = null
var _size: Vector2 = Vector2.ZERO
var gap: float = 0.0                     # 한 번 세고 나면 이만큼(초)은 다시 세지 않는다. 총알이 한꺼번에 여럿 나가는 스킬로도 차례를 건너뛰지 않는다
var _rest: float = 0.0

# shell 을 주면 네모 대신 그 볼록한 모양으로 맞는다.
static func of(size: Vector2, hard: bool = false, shell: PackedVector2Array = PackedVector2Array()) -> FinalKnot:
	var k := FinalKnot.new()
	k.solid = hard
	k.sync_to_physics = false
	k.collision_mask = 0
	k._box = CollisionShape2D.new()
	k._size = size
	if shell.is_empty():
		var r := RectangleShape2D.new()
		r.size = size
		k._box.shape = r
	else:
		var c := ConvexPolygonShape2D.new()
		c.points = shell
		k._box.shape = c
	k.add_child(k._box)
	k.loose()
	return k

# 볼록한 몸의 모양을 바꾼다. 점의 차례는 따지지 않고 모두를 두르는 모양으로 잡는다.
func mold(points: PackedVector2Array) -> void:
	(_box.shape as ConvexPolygonShape2D).set_point_cloud(points)

func size() -> Vector2:
	return _size

func tie(hits: int) -> void:
	need = hits
	left = hits
	open = true
	collision_layer = 5 if solid else 4
	add_to_group("boss_hittable")

func loose() -> void:
	open = false
	collision_layer = 1 if solid else 0
	if is_in_group("boss_hittable"):
		remove_from_group("boss_hittable")

func take_damage(_amount: int, _from_dir: int = 0) -> void:
	if not open:
		return
	glow = 1.0
	if _rest > 0.0:
		grazed.emit()
		return
	_rest = gap
	left -= 1
	if left > 0:
		SfxPlayer.play_at("thread_hit" if need > 1 else "cloth_hit", global_position, 0.0, pow(1.122, float(maxi(need - left - 1, 0))))      # 한 발에 뽑히는 것은 끝 장면의 두건뿐이고, 멀리서 쏘면 천에 맞는다
		jolted.emit()
		return
	loose()
	cut.emit()

func _physics_process(delta: float) -> void:
	glow = maxf(0.0, glow - delta * 5.0)
	_rest = maxf(0.0, _rest - delta)
