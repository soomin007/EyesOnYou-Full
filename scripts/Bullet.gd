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

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 4 | 8  # 벽 + 적 + 14-1 P3 그려진 벽(레이어 8 · scripts/boss/DrawnWall.gd · 2회로 찢긴다)
	# 그림 상태의 눈·배웅 실루엣이 "탄이 통과하는 그림"임을 보여주기 위한 근접 감지용 그룹.
	add_to_group("player_bullet")
	body_entered.connect(_on_body_entered)
	z_index = 2
	lifetime = BASE_LIFETIME * lifetime_mult

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(14.0, 6.0)
	col.shape = shape
	add_child(col)

	# ── 외형: fire_boost 티어 + 관통 여부로 탄/잔상 모양 변화 (스킬 성장 가시화) ──
	# T0 노랑 → T1 더 크고 밝은 주황 → T2 긴 잔상 → 관통(T3/활강) 길쭉한 트레이서.
	var col_body: Color = Color(1.0, 0.95, 0.55, 1.0)
	var col_trail: Color = Color(1.0, 0.92, 0.45, 0.55)
	var body_w: float = 10.0
	var body_h: float = 4.0
	var trail_w: float = 20.0
	var trail_h: float = 2.0
	if style_tier >= 1:                       # 사격 강화 · 더 크고 밝은 주황 탄
		col_body = Color(1.0, 0.72, 0.32, 1.0)
		col_trail = Color(1.0, 0.62, 0.28, 0.6)
		body_w = 12.0
		body_h = 5.0
	if style_tier >= 2:                       # 속사 · 긴 잔상
		trail_w = 32.0
		col_trail.a = 0.7
	if pierce:                                # 관통(사격강화 T3) · 길쭉한 트레이서
		body_w = 18.0
		body_h = 3.0
		trail_w = max(trail_w, 34.0)
	if tracking and tracking_blend >= 0.1:    # 유도(활강 T3) · 시안 틴트 + 길쭉(약한 추적과 구분)
		col_body = Color(0.55, 0.95, 1.0, 1.0)
		col_trail = Color(0.5, 0.88, 1.0, 0.7)
		body_w = max(body_w, 16.0)
		trail_w = max(trail_w, 30.0)

	var trail := ColorRect.new()
	trail.color = col_trail
	trail.size = Vector2(trail_w, trail_h)
	if dir > 0:
		trail.position = Vector2(-trail_w, -trail_h * 0.5)
	else:
		trail.position = Vector2(0.0, -trail_h * 0.5)
	add_child(trail)

	var bullet := ColorRect.new()
	bullet.color = col_body
	bullet.size = Vector2(body_w, body_h)
	bullet.position = Vector2(-body_w * 0.5, -body_h * 0.5)
	add_child(bullet)

func _process(delta: float) -> void:
	# 진행 벡터 · 수평 베이스(dir) + 각도(angle) 적용. 시각적 회전은 생략(스프라이트가
	# 작아 어색하지 않음).
	if tracking:
		_apply_tracking(delta)
	var vx: float = cos(angle) * float(dir)
	var vy: float = sin(angle)
	position.x += BASE_SPEED * speed_mult * vx * delta
	position.y += BASE_SPEED * speed_mult * vy * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()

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
		# 명중/디플렉트 SFX는 Enemy.take_damage 안에서 방패 막힘 분기를 보고 결정.
		if body.has_method("take_damage"):
			# bullet의 진행 방향(dir)을 전달 · 방패 판정에 사용. 위치(global_position.x)는
			# 충돌 시점에 enemy 안쪽으로 이미 들어가 있어 부호가 어긋날 수 있음.
			# 반환 true = 방패에 막힘 → 관통이어도 탄 소멸("막혔는데 뒤가 죽는" 모순 차단
			# 2026-08-21 사용자 지적). 반환 없는 take_damage(보스류)는 null이라 무시.
			var blocked: Variant = body.take_damage(damage, dir)
			EnemySenses.make_noise(self, global_position, EnemySenses.HEAR_IMPACT)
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
		queue_free()
	elif body is StaticBody2D:
		EnemySenses.make_noise(self, global_position, EnemySenses.HEAR_IMPACT)
		# 부서지는 엄폐물(차량)은 내 탄에도 갉힌다(2026-08-21 사용자 "왜 적 탄에만 부서지냐" ·
		# 규칙 일관성: 탄이면 갉는다). 내 엄폐를 아끼는 것도, 일부러 사선을 여는 것도 판단이 된다.
		if body.has_method("hit_by_bullet"):
			body.call("hit_by_bullet")   # 자체 SFX·균열 처리
			queue_free()
			return
		# 벽/바닥 충돌 · 사라짐. 경계벽·바닥은 "수직 벽"이 아니라 impact SFX 생략.
		var skip_sfx: bool = body.is_in_group("boundary_wall") or body.is_in_group("ground")
		if not skip_sfx:
			SfxPlayer.play_at("bullet_impact_wall", global_position)
		queue_free()
