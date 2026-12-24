class_name Bullet
extends Area2D

# 플레이어 사격으로 발생하는 총알. Player._try_attack에서 spawn.
# 적(layer 4) / 벽(layer 1)과 충돌. piercing 스킬 보유 시 적을 관통.

const BASE_SPEED: float = 900.0
const BASE_LIFETIME: float = 0.55

var dir: int = 1
var damage: int = 1
var pierce: bool = false
# fire_boost 티어 · 총알 외형(크기·색·잔상)으로 사격 성장 가시화. Player._spawn_bullet에서 전달.
var style_tier: int = 0
var speed_mult: float = 1.0
var lifetime_mult: float = 1.0
var lifetime: float = BASE_LIFETIME
var hit_enemies: Array = []
# 부채꼴 발사용 · 0이면 수평. radian, dir 기준 위/아래로 벌림.
var angle: float = 0.0
# 추적 · 가장 가까운 적 방향으로 휨. multishot T3=약한 추적(기본값), glide T3=강한 유도(값 상향).
var tracking: bool = false
const TRACKING_BLEND: float = 0.03  # 매 프레임 현재 방향과 타깃 방향을 lerp하는 비율
const TRACKING_MAX_ANGLE: float = 0.21  # ~12도. 이전 25도는 보스전 밸런스 붕괴로 축소.
var tracking_blend: float = TRACKING_BLEND
var tracking_max_angle: float = TRACKING_MAX_ANGLE
var _drawn_angle: float = 0.0   # 마지막으로 그린 각도(유도탄이 꺾일 때만 다시 그린다)
const TAIL_MAX: float = 52.0    # 가장 긴 꼬리(px). 셰이더(K_BOLT)의 숫자와 같다
var _flown: float = 0.0         # 날아온 거리. 꼬리는 이만큼까지만 자라서 총구 뒤로, 곧 요원의 등 뒤로 나오지 않는다
var _from: Vector2 = Vector2.ZERO   # 쏜 자리
# 판정은 몸 가까이, 발에서 31px 위에서 시작한다. 어깨에 올린 총의 총구는 그보다 앞에 있고 조금 높다. 그림만 그 총구에서 나와
# MERGE 를 나아가는 동안 판정의 선으로 모인다. 판정의 자리와 궤적은 그대로다.
const MERGE: float = 75.0
var muzzle: Callable = Callable()   # 보이는 총구의 자리를 묻는 곳(AgentRig.muzzle_at)
var _lead: float = 0.0          # 쏜 자리에서 보이는 총구까지. 가는 쪽으로 잰다
var _lift: Vector2 = Vector2.ZERO   # 보이는 총구가 판정의 선에서 벗어난 만큼
var volley: int = 0             # 어두운 방에서 한 번에 여러 갈래로 쏜 묶음의 번호. 0 이면 따로 쏜 것이다
var swift: bool = false         # 어두운 방의 총알. 한 프레임에 몸 하나보다 멀리 가므로 지나온 길을 훑는다(sweep)
var was: Vector2 = Vector2.INF  # 앞 프레임의 자리. 빠른 총알이 지나간 길을 재는 쪽이 읽는다

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 4 | 8  # 벽 + 적 + 14-1 P3 그려진 벽(레이어 8 · scripts/boss/DrawnWall.gd · 2회로 찢긴다)
	monitoring = not swift
	# 그림 상태의 눈·배웅 실루엣이 "탄이 통과하는 그림"임을 보여주기 위한 근접 감지용 그룹.
	add_to_group("player_bullet")
	body_entered.connect(_on_body_entered)
	z_index = 2
	lifetime = BASE_LIFETIME * lifetime_mult
	_from = global_position
	was = _from

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(14.0, 6.0)
	col.shape = shape
	add_child(col)

	material = Fx.material()

# ── 외형: fire_boost 티어와 관통 여부로 탄과 꼬리가 달라진다(스킬 성장 가시화) ──
# T0 노랑 → T1 더 크고 짙은 금빛 → T2 긴 꼬리 → 관통(T3) 가늘고 긴 궤적탄. 강한 유도(활강 T3)는 시안.
# 밝은 심이 판정(14x6)과 겹친다. 사각형 한 장이라 여러 발이 떠도 한 번에 묶여 그려진다.
func _draw() -> void:
	var col: Color = Fx.PLAYER_SHOT
	var scl: float = 1.0
	var tail: float = 0.0
	if style_tier >= 1:
		col = Color(1.0, 0.80, 0.24)
		scl = 1.10
		tail = 0.20
	if style_tier >= 2:
		tail = 0.80
	if pierce:
		tail = 1.0
	if tracking and tracking_blend >= 0.1:
		col = Color(0.42, 0.90, 1.0)
		tail = maxf(tail, 0.7)
	var past: float = _flown - _lead          # 보이는 총구를 지나온 거리
	if past < 0.0:
		return
	var pull: float = 2.4 if swift else 1.0   # 빠른 총알은 한 프레임에 지나간 길만큼 늘어진 줄로 보인다
	var long: float = minf(36.0 + 16.0 * tail, (past + 4.0) / pull)
	var at: Vector2 = Fx.merge(_lift, past / MERGE)
	var along: Vector2 = _heading() * long * pull + at - Fx.merge(_lift, (past - long * pull) / MERGE)
	draw_set_transform(at, along.angle(), Vector2(scl * pull, scl * (0.7 if swift else 1.0)))
	Fx.shape(self, FxRecipes.K_BOLT, Vector2(-20.0, 0.0), Vector2(36.0, 10.0), col, long / TAIL_MAX, 1 if pierce else 0)
	_drawn_angle = angle

func _process(delta: float) -> void:
	# 진행 벡터는 수평 방향(dir)에 각도(angle)를 더한 것이다. 그림은 _draw가 같은 각도로 눕힌다.
	if tracking:
		_apply_tracking(delta)
		if absf(angle - _drawn_angle) > 0.02:
			queue_redraw()
	if muzzle.is_valid():
		# 몸은 쏜 다음의 그리기 박자에야 총을 어깨에 올린다. 그래서 총알이 처음 움직일 때 총구를 찾는다.
		var to: Vector2 = (muzzle.call() as Vector2) - _from
		_lead = clampf(to.dot(_heading()), 0.0, 40.0)
		_lift = (to - _heading() * to.dot(_heading())).limit_length(14.0)
	muzzle = Callable()
	if _flown < TAIL_MAX + _lead + MERGE:
		_flown += BASE_SPEED * speed_mult * delta
		queue_redraw()
	was = global_position
	if swift:
		sweep(self, _heading() * BASE_SPEED * speed_mult * delta)
		if is_queued_for_deletion():
			return
	else:
		var vx: float = cos(angle) * float(dir)
		var vy: float = sin(angle)
		position.x += BASE_SPEED * speed_mult * vx * delta
		position.y += BASE_SPEED * speed_mult * vy * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()

# 빠른 총알을 step 만큼 옮긴다. 한 프레임에 가는 길이 몸이나 발판보다 길어서 겹치는 것만 봐서는 그냥 지나친다.
# 지나갈 길에 걸리는 것을 가까운 차례로 찾아 _on_body_entered 에 넘긴다. 경비의 총알(EnemyBullet)도 쓴다.
static func sweep(shot: Area2D, step: Vector2) -> void:
	var ask := PhysicsRayQueryParameters2D.create(shot.global_position, shot.global_position + step, shot.collision_mask)
	ask.hit_from_inside = true           # 총구가 이미 상자나 몸 속에 들어가 있을 만큼 붙어서 쏠 때
	var met: Array[RID] = []
	for i in 8:
		ask.exclude = met
		var hit: Dictionary = shot.get_world_2d().direct_space_state.intersect_ray(ask)
		if hit.is_empty():
			break
		shot.global_position = hit["position"]
		shot.call("_on_body_entered", hit["collider"])
		if shot.is_queued_for_deletion():
			return
		met.append(hit["rid"])
	shot.global_position = ask.to

func _apply_tracking(delta: float) -> void:
	# 가장 가까운 적을 찾아 진행 방향을 살짝 그쪽으로 기울인다.
	# bullet의 진행은 (cos(angle)*dir, sin(angle)). 진행이 dir 부호를 따라가니까
	# x 축 부호 자체는 보존하고 y 성분(angle)만 천천히 조정한다.
	var nearest: Node2D = _find_nearest_enemy()
	if nearest == null:
		return
	var dx: float = nearest.global_position.x - global_position.x
	# 적이 진행 방향 반대편이면 추적 안 함 (이미 지나친 적).
	if dx * float(dir) <= 0.0:
		return
	var dy: float = (nearest.global_position.y - 28.0) - global_position.y  # 적 가슴 높이
	# 새 angle 계산: 진행 방향(+dir 쪽)에서 dy/dx 비율로 기울기.
	var target_angle: float = atan2(dy, abs(dx))
	target_angle = clamp(target_angle, -tracking_max_angle, tracking_max_angle)
	# 프레임 보정 지수 블렌드 · 상수 비율을 프레임마다 곱하면 수렴 속도가 렌더 fps에 비례한다
	# (144Hz 모니터에서 유도가 60Hz 대비 ~2.4배 강해지던 실결함, 2026-08-25).
	# 60fps 기준 tracking_blend와 같은 체감을 임의 fps에서 유지.
	var blend: float = 1.0 - pow(1.0 - tracking_blend, delta * 60.0)
	angle = lerp(angle, target_angle, blend)

func _find_nearest_enemy() -> Node2D:
	# "enemy" + "boss_hittable"(그룹 밖 보스체, 14-1 거짓 VEIL 실체 등) 둘 다 추적 대상.
	# 충돌(131행)·수류탄(Grenade)은 이미 두 그룹을 보는데 유도 타깃 스캔만 enemy뿐이라
	# P3 실체에 유도가 안 먹혔다(사용자 2026-08-16, 동형 오류 스윕으로 수정).
	# ("homing_decoy" 미끼 그룹은 2026-09-04 P3 B안 개편으로 소멸 · 가짜 눈·가짜 병사 폐지.)
	var nearest: Node2D = null
	var min_d: float = 99999.0
	for e in get_tree().get_nodes_in_group("enemy") + get_tree().get_nodes_in_group("boss_hittable"):
		if not (e is Node2D):
			continue
		if e in hit_enemies:
			continue
		# 꺼진 장치(14-1 가동 전 관측 안테나)는 탄이 통과한다 · 유도까지 빨려 들면 "안 맞는 표적"에
		# 화력을 버리게 된다(2026-09-11 덮개 폐지와 한 묶음).
		if (e as Node).has_meta("retracted"):
			continue
		var d: float = global_position.distance_to((e as Node2D).global_position)
		if d < min_d:
			min_d = d
			nearest = e as Node2D
	return nearest

func _on_body_entered(body: Node) -> void:
	# boss_hittable = "enemy" 그룹 밖 보스체(FalseVeil 등). 그룹 스캔 데미지 경로(Grenade)만
	# 뚫려 있고 총알이 조용히 통과하던 버그 수정(2026-08-13 실플레이 "보스가 공격을 안 받아").
	if body.is_in_group("enemy") or body.is_in_group("boss_hittable"):
		if body in hit_enemies:
			return
		hit_enemies.append(body)
		# 여러 갈래로 쏜 것 가운데 한 몸에는 하나만 박힌다. 코앞에서 셋이 다 박히면 방탄조끼가 소용없어져 등 뒤로 돌아갈 까닭이 사라진다.
		if volley > 0:
			if int(body.get_meta("volley", 0)) == volley:
				if not pierce:
					queue_free()
				return
			body.set_meta("volley", volley)
		# 명중/디플렉트 SFX는 Enemy.take_damage 안에서 방패 막힘 분기를 보고 결정.
		if body.has_method("take_damage"):
			# bullet의 진행 방향(dir)을 전달 · 방패 판정에 사용. 위치(global_position.x)는
			# 충돌 시점에 enemy 안쪽으로 이미 들어가 있어 부호가 어긋날 수 있음.
			# 반환 true = 방패에 막힘 → 관통이어도 탄 소멸("막혔는데 뒤가 죽는" 모순 차단
			# 2026-08-21 사용자 지적). 반환 없는 take_damage(보스류)는 null이라 무시.
			var sparks_before: int = Fx.hit_serial
			Fx.contact = global_position   # 맞은 쪽이 그리는 불꽃이 탄이 닿은 높이에서 튀게
			var blocked: Variant = body.take_damage(damage, dir)
			EnemySenses.make_noise(self, global_position, EnemySenses.HEAR_IMPACT)
			Fx.contact = Vector2.INF
			_show_enemy_hit(body, blocked == true, Fx.hit_serial != sparks_before)
			if blocked == true:
				queue_free()
				return
		if not pierce:
			queue_free()
		else:
			# A안 곱 차단(2026-08-18): 관통마다 다음 대상 피해 절반(최소 1). "줄 세우면
			# 이득" 정체성은 유지하되 관통×다발이 무비용 광역이 되는 것을 끊는다.
			damage = maxi(1, ceili(damage * 0.5))
	elif body.is_in_group("platform"):
		# 원웨이 발판도 탄을 막는다(관통 포함). 경위: 데모 초기 "코앞 사격이 발판에 막힌다"로
		# 전면 통과(c46b8ce) → 유도 T3로 "지형 무시"로 읽혀 차단(2026-08-16) → 관통 스킬로
		# 승격 시도 → 오연사+유도와 겹치면 지형 무시 전천후 사격 = 밸런스 붕괴(사용자 재지적,
		# 같은 날) · 최종 철회. 관통은 적 관통만 담당한다.
		SfxPlayer.play_at("bullet_impact_wall", global_position)
		EnemySenses.make_noise(self, global_position, EnemySenses.HEAR_IMPACT)
		_show_wall_hit(Fx.Mat.METAL)
		queue_free()
	elif body is StaticBody2D:
		var cover := body as DestructibleCover
		if cover != null and cover.lets_out(_from):
			return
		EnemySenses.make_noise(self, global_position, EnemySenses.HEAR_IMPACT)
		# 부서지는 엄폐물(차량)은 내 탄에도 갉힌다(2026-08-21 사용자 "왜 적 탄에만 부서지냐" ·
		# 규칙 일관성: 탄이면 갉는다). 내 엄폐를 아끼는 것도, 일부러 사선을 여는 것도 판단이 된다.
		if body.has_method("hit_by_bullet"):
			if cover != null:
				cover.hit_by_volley()
			else:
				body.call("hit_by_bullet")   # 소리와 균열은 그쪽에서 처리한다
			_show_wall_hit(Fx.Mat.METAL)
			queue_free()
			return
		# 벽/바닥 충돌 · 사라짐. 경계벽·바닥은 "수직 벽"이 아니라 impact SFX 생략.
		var skip_sfx: bool = body.is_in_group("boundary_wall") or body.is_in_group("ground")
		if not skip_sfx:
			SfxPlayer.play_at("bullet_impact_wall", global_position)
		if not body.is_in_group("boundary_wall"):
			_show_wall_hit(Fx.Mat.WALL)
		queue_free()

func _heading() -> Vector2:
	return Vector2(cos(angle) * float(dir), sin(angle))

# 벽이나 발판에 박힌 자리. 한 프레임에 15px씩 날아가 이미 벽 속에 들어와 있으므로, 온 길을 되짚어 겉면을 찾는다.
func _show_wall_hit(mat: int) -> void:
	var fwd: Vector2 = _heading()
	var at: Vector2 = global_position
	var out: Vector2 = -fwd
	var q := PhysicsRayQueryParameters2D.create(at - fwd * 26.0, at + fwd * 12.0, 1)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(q)
	if not hit.is_empty() and (hit["normal"] as Vector2) != Vector2.ZERO:
		at = hit["position"]
		out = fwd.bounce(hit["normal"]).lerp(hit["normal"], 0.5)
	Fx.impact(get_parent(), at, out, mat)

# 맞은 쪽(Enemy)은 스스로 불꽃을 그린다. 방패에 막혔거나, 불꽃을 그리지 않는 보스류를 맞혔을 때만 여기서 채운다.
func _show_enemy_hit(body: Node, blocked: bool, already: bool) -> void:
	if already or body.has_meta("retracted") or not (body is Node2D):
		return
	if blocked:
		var col: Color = Fx.ELITE_ACCENT if body.get("elite") == true else Fx.SHIELD_STEEL
		var face: float = (body as Node2D).global_position.x - float(dir) * 25.0
		Fx.impact(get_parent(), Vector2(face, global_position.y), -_heading(), Fx.Mat.SHIELD, col)
	else:
		Fx.impact(get_parent(), global_position - _heading() * 6.0, -_heading(), Fx.Mat.METAL)
