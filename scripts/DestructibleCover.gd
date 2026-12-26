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
# 요원의 탄은 두 가지가 다르다(2026-12-23). 여러 발이 함께 나간 사격은 한 번으로 센다(hit_by_volley). 발마다 세었더니
# 다섯 발씩 쏘는 요원이 저지선의 방벽 넷을 6초 만에 제 손으로 다 부쉈다. 그리고 방벽에는 내다보는 틈이 있어서, 가까이
# 붙어 쏜 탄은 막지 않고 내보낸다(lets_out). 그러지 않으면 "엄폐 뒤에서 쏘라"는 안내대로 할 방법이 없다.
#
# 사용: MapData 맵의 "destructible_covers" 배열 항목 1개 = {pos(바닥 접점=하단 중앙), w, h, hp, style}.
# 그림은 DeviceArt.cover 가 그린다. 맞을 때만 다시 그린다.

const SLIT_REACH: float = 180.0   # 방벽 옆면에서 이 안에서 쏜 요원의 탄은 틈으로 나간다. 저지선의 안쪽 두 방벽 사이(348px)를 덮는다
const VOLLEY_FRAMES: int = 6      # 이만큼 안에 닿은 요원의 탄은 한 번의 사격이다. 가장 빠른 연사도 17프레임 간격이다
const WEAR_STEPS: int = 6         # 그림이 망가지는 단계. 내구가 이보다 크면 몇 발에 한 단계씩 망가지고, 마지막 단계에서 연기가 난다

var _volley_at: int = -VOLLEY_FRAMES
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
	set_meta("set_back", 16.0)   # 바닥보다 덜 나와 있다(BakedRoom.brink)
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
	var steps: int = mini(_max_hp, WEAR_STEPS)
	DeviceArt.cover(_art, _w, _h, _style, floori(float((_max_hp - _hp) * steps) / float(_max_hp)), steps, _key())

# 자리로 정하는 번호. 같은 자리의 엄폐물은 늘 같은 색과 방향이다.
func _key() -> int:
	return absi(int(position.x / 10.0))

# 요원이 from 에서 쏜 탄을 막지 않고 내보내는가.
func lets_out(from: Vector2) -> bool:
	return _style == "barricade" and absf(from.x - global_position.x) <= _w * 0.5 + SLIT_REACH

# 요원의 탄이 닿았을 때 Bullet 이 부른다.
func hit_by_volley() -> void:
	var now: int = Engine.get_physics_frames()
	if now - _volley_at < VOLLEY_FRAMES:
		return
	_volley_at = now
	hit_by_bullet()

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
	SfxPlayer.play_at("cover_break", global_position)
	# 강판과 윗단의 하얀 띠가 조각나 흩어지고 먼지가 깔린다. 남은 몸체는 그 뒤에서 짧게 주저앉는다.
	var body: Color = DeviceArt.cover_paint(_style, _key())
	Fx.rubble(get_parent(), global_position, 1.25, body.lightened(0.16))
	Fx.shards(get_parent(), global_position + Vector2(0.0, -_h * 0.62), body.lightened(0.10), 1.35, _h * 0.62)
	Fx.shards(get_parent(), global_position + Vector2(0.0, -_h * 0.85), DeviceArt.CHIP, 1.0, _h * 0.85)
	var tw := create_tween()
	if _art != null:
		tw.tween_property(_art, "modulate", DeviceArt.fade(0.0), 0.16)
		tw.parallel().tween_property(_art, "position:y", 14.0, 0.16)
	else:
		tw.tween_interval(0.16)
	tw.tween_callback(queue_free)
