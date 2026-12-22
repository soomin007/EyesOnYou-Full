class_name DestructibleCover
extends StaticBody2D

# 부서지는 엄폐물(정비차, 적재함, 방벽) · 적 탄을 막지만 맞을 때마다 내구가 줄고 탄흔이 늘며, 0에서 파괴된다.
#
# 솔리드(layer 1): 플레이어·양측 탄이 모두 막힌다. 저격수 LoS(SniperBehavior._has_line_of_sight, raycast mask 1)를
# 차단하므로 엄폐 뒤에 붙으면 저격이 발사를 보류(안전) → 넘어갈 때만 노출된다. 발사 함정(BulletTrap) 탄이
# LoS 무관하게 통로를 훑어 먼 쪽 차량부터 침식 → "머물면 엄폐가 깨진다" 압박(목표 근처가 점점 노출).
#
# 데미지 채널: 탄이 StaticBody2D에 부딪히면 hit_by_bullet() · 적 탄(EnemyBullet)과 플레이어 탄
# (Bullet) **양쪽 다**(2026-08-21 일관성: "탄이면 갉는다" · 종전엔 적 탄만이라 비대칭이 어색하다는
# 지적). 원웨이 발판이 아니라 두 방향 솔리드라 "platform" 그룹엔 넣지 않는다(넣으면 원웨이
# 통과가 되어 탄·플레이어가 뚫음).
#
# 사용: MapData 맵의 "destructible_covers" 배열 항목 1개 = {pos(바닥 접점=하단 중앙), w, h, hp, style}.
# 그림은 DeviceArt.cover 가 그린다. 맞을 때만 다시 그린다.

var _hp: int = 3
var _max_hp: int = 3
var _w: float = 96.0
var _h: float = 72.0
# 스타일(2026-08-22 고가 저격 도입): "car" = 낮은 정비 차량(지상 사선 차단) /
# "container" = 키 큰 적재 컨테이너(고가 저격 사선까지 차단 · 그 사각이 답) / "barricade" = 농성장의 방벽.
var _style: String = "car"
var _art: Node2D = null
var _col: CollisionShape2D = null
var _dead: bool = false
var _shake_tw: Tween = null

func setup(w: float, h: float, hp: int, style: String = "car") -> void:
	_w = maxf(w, 32.0)
	_h = maxf(h, 32.0)
	_max_hp = maxi(hp, 1)
	_hp = _max_hp
	_style = style
	collision_layer = 1   # 월드 · 플레이어·적탄·플레이어탄(모두 mask 1)이 충돌
	collision_mask = 0
	_build_collision()
	_build_art()

func _build_collision() -> void:
	_col = CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(_w, _h)
	_col.shape = shape
	_col.position = Vector2(0.0, -_h * 0.5)  # origin=바닥 접점, 위로 _h 뻗음
	add_child(_col)

func _build_art() -> void:
	_art = Node2D.new()   # 흔들림 오프셋을 그림에만 주려고 따로 둔다
	add_child(_art)
	_paint()

func _paint() -> void:
	for c in _art.get_children():
		c.queue_free()
	DeviceArt.cover(_art, _w, _h, _style, _max_hp - _hp, _max_hp, _key())

# 자리로 정하는 번호. 같은 자리의 엄폐물은 늘 같은 색과 방향이다.
func _key() -> int:
	return absi(int(position.x / 10.0))

# EnemyBullet이 StaticBody 충돌 시 호출 · 데미지 1 + 균열/흔들림, 0에서 파괴.
func hit_by_bullet() -> void:
	if _dead:
		return
	_hp -= 1
	SfxPlayer.play_at("bullet_impact_wall", global_position)
	if _art != null:
		_paint()
		# 짧은 피격 흔들림(아트만).
		if _shake_tw != null and _shake_tw.is_valid():
			_shake_tw.kill()
		_art.position = Vector2(3.0, 0.0)
		_shake_tw = _art.create_tween()
		_shake_tw.tween_property(_art, "position", Vector2.ZERO, 0.12)
	if _hp <= 0:
		_break()

func _break() -> void:
	_dead = true
	# 즉시 차단 해제 · 더는 엄폐/충돌하지 않게. 물리 flush 중 충돌 회피 위해 disabled는 deferred.
	collision_layer = 0
	if _col != null:
		_col.set_deferred("disabled", true)
	SfxPlayer.play_at("enemy_death", global_position, 0.0, 1.0, "cover_break")  # 붕괴음(기존 sfx 재사용)
	# 강판과 앰버 띠가 조각나 흩어지고 먼지가 깔린다. 남은 몸체는 그 뒤에서 짧게 주저앉는다.
	var body: Color = DeviceArt.cover_paint(_style, _key())
	Fx.rubble(get_parent(), global_position, 1.25, body.lightened(0.16))
	Fx.shards(get_parent(), global_position + Vector2(0.0, -_h * 0.62), body.lightened(0.10), 1.35, _h * 0.62)
	Fx.shards(get_parent(), global_position + Vector2(0.0, -_h * 0.85), DeviceArt.AMBER, 1.0, _h * 0.85)
	var tw := create_tween()
	if _art != null:
		tw.tween_property(_art, "modulate", DeviceArt.fade(0.0), 0.16)
		tw.parallel().tween_property(_art, "position:y", 14.0, 0.16)
	else:
		tw.tween_interval(0.16)
	tw.tween_callback(queue_free)
