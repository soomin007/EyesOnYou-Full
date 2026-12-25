class_name DrillShard
extends Node2D

# 보스의 몸에서 뜯겨 나간 갑옷 한 장. 날아가 바닥에서 몇 번 튀고, 달아오른 채 연기를 피우며 그 자리에 남는다.
# 원점은 조각의 한가운데다. 그림은 DrillRig 가 준다.

const FALL: float = 1500.0

var kind: int = 0                        # 몇 번째로 떨어진 판인가
var v: Vector2 = Vector2.ZERO
var spin: float = 0.0
var ground: float = 0.0
var _still: bool = false
var _t: float = 0.0
var _puff: float = 0.0
var _hot: float = 1.0
var _glow: Node2D = null
var _low: float = 12.0                   # 누웠을 때 가운데가 바닥에서 떠 있는 높이

func _ready() -> void:
	z_index = 5
	if DrillRig.able():
		var art: Node2D = DrillRig.scrap(kind)
		_low = float(art.get_meta("low"))
		add_child(art)
	_glow = Fx.canvas(self, _draw_heat, 1)

func _process(delta: float) -> void:
	_t += delta
	_hot = maxf(0.0, 1.0 - _t / 4.5)
	_glow.queue_redraw()
	_puff -= delta
	if _puff <= 0.0:
		_puff = 0.05 if not _still else 0.42
		if not _still:
			Fx.smoke_pop(get_parent(), global_position, 0.34)
		elif _t < 14.0:
			Fx.smoke_pop(get_parent(), global_position + Vector2(8.0 * sin(_t * 3.0), -8.0), 0.42)
	if _still:
		return
	v.y += FALL * delta
	position += v * delta
	if v.y > 0.0:                          # 떨어지는 길에 발판이 있으면 그 윗면에 부딪힌다
		var under: float = Fx.ground_below(get_parent(), global_position, 900.0)
		if under != FxLayer.NO_GROUND:
			ground = position.y + under
	rotation += spin * delta
	if position.y < ground - _low or v.y < 0.0:
		return
	position.y = ground - _low
	var hard: float = v.y
	if hard > 140.0:
		Fx.impact(get_parent(), Vector2(position.x, ground), Vector2.UP, Fx.Mat.METAL, Color.WHITE, clampf(hard / 420.0, 0.6, 1.8))
		Fx.spark_shower(get_parent(), Vector2(position.x, ground - 6.0), clampf(hard / 520.0, 0.4, 1.3))
		SfxPlayer.play_at("bullet_deflect_shield", global_position, clampf(linear_to_db(hard / 700.0), -14.0, 2.0), 0.55, "drill_shard")
		v = Vector2(v.x * 0.52, -hard * 0.34)
		spin *= -0.55
		return
	# 다 튀었다. 볼록한 쪽을 위로 하고 눕는다.
	_still = true
	var lie: float = roundf(rotation / PI) * PI
	create_tween().tween_property(self, "rotation", lie + 0.05, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

func _draw_heat(ci: Node2D) -> void:
	if _hot > 0.0:
		Fx.shape(ci, FxRecipes.K_GLOW, Vector2(0.0, 2.0), Vector2(46.0, 24.0), Color(1.0, 0.42, 0.14, 0.55 * _hot))
		Fx.shape(ci, FxRecipes.K_GLOW, Vector2(30.0, 6.0), Vector2(14.0, 12.0), Color(1.0, 0.66, 0.30, 0.9 * _hot))
