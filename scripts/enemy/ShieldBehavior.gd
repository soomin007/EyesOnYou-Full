class_name ShieldBehavior
extends EnemyBehavior

# 방패병. 정면(facing dir)에서 오는 사격은 방패가 막는다. 측면/후면에서만 데미지 통함.
# 근접 시 짧은 휘두르기 · 정면 일정 거리 안의 플레이어에게 1뎀.
# HP 3 · 단단하지만 측면 잡으면 빠르게 처치 가능.
# 늘 요원 쪽으로 정면을 돌리지만 한 번 돌면 한동안 다시 못 돈다. 그 사이가 옆이나 뒤를 잡을 때다. 엘리트는 폭발도 막는다.
# 원래 Enemy.gd 의 _tick_shield, 2026-12-22 분리.

# Shield · 정면 피격 무효, 측면/후면만 통하는 보병
const SPEED: float = 55.0
const DETECT_X: float = 180.0
const DETECT_Y: float = 60.0
const MELEE_RANGE: float = 42.0
const TOUCH_COOLDOWN: float = 0.8

# 방패병 정면 회전 지연 · 한 번 돈 뒤 일정 시간 다시 못 돌게.
# 대시 쿨다운(0.7s)보다 충분히 길어야 측면/후면 잡고 돌아갈 시간이 생김.
# 사용자 후속 피드백: 좀 더 늘려달라 → 2.0 → 2.8.
const DIR_LOCK_DURATION: float = 2.8
const ELITE_DIR_LOCK_DURATION: float = 2.2              # 대시 쿨(0.7)의 3배 유지 · 측면 창 보존

const IMMUNE_COLOR: Color = Color(0.72, 0.42, 1.0, 0.8)  # 라이벌 바이올렛 축(간섭 플래시와 동일)

var dir_lock_timer: float = 0.0

func _init() -> void:
	id = "shield"
	base_hp = 3
	hp_bonus_act4 = 1
	hp_bonus_act5 = 2
	elite_hp = 7
	trim_half_w = 24.0
	trim_top_y = -60.0
	touch_cooldown = TOUCH_COOLDOWN

func build_visual() -> Node2D:
	var v := CharacterArt.build_shield(e)
	# 사용자: shield 크기 키우기 · 콜리전과 함께 시각도 1.4배.
	if v != null:
		v.scale = Vector2(1.4, 1.4)
	return v

func tick(delta: float) -> void:
	e.apply_gravity(delta)
	if dir_lock_timer > 0.0:
		dir_lock_timer -= delta

	var p := e.find_player()
	var alert: bool = p != null and not e.harmless
	if alert:
		_face(p)
	# 근접 시에만 추격 이동. 그 외에는 좁은 범위 patrol.
	if alert and e.is_within(p, DETECT_X, DETECT_Y):
		var close: bool = e.global_position.distance_to(p.global_position) <= MELEE_RANGE * 0.8
		e.velocity.x = 0.0 if close else float(e.dir) * SPEED
	else:
		_walk_beat(alert)
	# 가장자리 · 추격이든 순찰이든 떨어지지 않게 정지 (방패병은 정면 잠김이라 dir 반전 어색).
	# 사냥 모드는 생략 · 평지 농성 맵 + 엄폐 꼭대기 통과 시 동결 방지.
	if not e.hunt and e.is_on_floor() and not e.has_ground_ahead(e.dir):
		e.velocity.x = 0.0

	e.flip_visual(e.dir < 0)
	e.move_and_slide()

# 방패병 정체성 = 정면으로 막기. 플레이어 방향으로 정면을 맞추되, 회전에 지연을 둠.
# 한 번 돈 뒤 DIR_LOCK_DURATION 동안 잠금 → 측면/후면 사격 윈도우 확보.
func _face(p: Node2D) -> void:
	var desired_dir: int = e.dir_to(p)
	if desired_dir != e.dir and dir_lock_timer <= 0.0:
		e.dir = desired_dir
		dir_lock_timer = ELITE_DIR_LOCK_DURATION if e.elite else DIR_LOCK_DURATION

# 평소 순찰. dir은 player 방향으로 잠겨 있으니, patrol_range를 벗어나면 제자리에 멈춤.
# 사냥 모드는 범위 무시하고 전진(정면 잠금 회전 로직은 위 공유), 벽(엄폐)은 타넘기.
func _walk_beat(alert: bool) -> void:
	var px: float = e.global_position.x
	if e.hunt and alert:
		e.velocity.x = float(e.dir) * SPEED * 0.8
		e.try_hunt_hop()
	elif (e.dir > 0 and px > e.origin_x + e.patrol_range) or (e.dir < 0 and px < e.origin_x - e.patrol_range):
		e.velocity.x = 0.0
	else:
		e.velocity.x = float(e.dir) * SPEED * 0.8
	if e.is_on_wall() and not e.hunt:
		e.velocity.x = 0.0

# Shield는 정면(dir 쪽) 근접거리 안에 있을 때만 데미지 · 등 뒤로 돌면 안전
func touches(player: Node2D) -> bool:
	var rel_x: float = player.global_position.x - e.global_position.x
	var dy: float = abs(player.global_position.y - e.global_position.y)
	var same_side: bool = (rel_x > 0.0 and e.dir > 0) or (rel_x < 0.0 and e.dir < 0)
	return same_side and abs(rel_x) <= MELEE_RANGE and dy <= 42.0

# ─── 막기와 피해 ───

func blocks_hit(from_dir: int) -> bool:
	# 방패병 · 정면(enemy.dir이 가리키는 쪽)으로 날아오는 사격은 막힘.
	# 즉 bullet의 진행 방향(from_dir)과 enemy의 dir이 반대 부호일 때 head-on이라 막음.
	# 예: enemy.dir=-1(왼쪽 향함), bullet.dir=+1(오른쪽으로 날아옴) → head-on → 막음.
	# enemy.dir=-1, bullet.dir=-1(같은 방향, 즉 뒤에서 옴) → 통과.
	if from_dir * e.dir < 0:
		e.reveal_disguise()   # 정찰병인 줄 알고 쏜 정면 사격이 튕김 = 정체 노출(§4 교전 리빌)
		_show_block_spark(from_dir)
		SfxPlayer.play_at("bullet_deflect_shield", e.global_position)
		return true
	# 엘리트 방패병 · 폭발 면역(§2, 사용자 제안: 만능이 된 수류탄을 라이벌이 학습해 카운터).
	# from_dir == 0 = 폭발/스킬류(수류탄. Bullet은 항상 dir을 넘긴다). 측면 사격 정답은 그대로.
	# tell = 방패 전체 바이올렛 번쩍 + deflect SFX · "안 통한다"가 즉시 읽히게.
	if e.elite and from_dir == 0:
		_show_explosion_immune_flash()
		SfxPlayer.play_at("bullet_deflect_shield", e.global_position)
		# 상황 멘트(런당 1회) · "저 방패병은 폭발 면역" 류의 맥락 안내(2026-08-11 사용자 제안).
		# 어투 = 간결한 전술 보고체(해요체 "흘려요"가 유치하다는 지적으로 재작성).
		if not GameState.shield_immune_line_shown:
			GameState.shield_immune_line_shown = true
			var sn := e.get_tree().get_first_node_in_group("stage")
			if sn != null:
				sn.call("_show_veil_subtitle", "폭발 피해 무효 확인. 저 방패병은 측면과 후방 사격만 유효합니다.", 3.8)
		return true
	return false

# 상성 명문화(2026-08-21 "폭탄 두 방에 안 죽는다" → 2026-08-22 "왜 한 방에 죽지"): 폭발
# (from_dir 0)은 방패병에게 정확히 2방 계약. +1 보정은 막 진행 상향분(hp > 3)에만 적용 ·
# 만피 3(막1~2)에 +1을 주면 폭탄(2+1=3) 한 방 즉사가 되어 EXPLOSION_DAMAGE 3→2 너프의
# 원 설계("방패병을 한 방에 못 죽이게")를 배신한다. 이 게이트로 어느 막이든 1방 생존·2방 처치:
# 막1~2(HP3) 2+2 · 막3(HP4) 3+2 · 막4~5(HP5) 3+3. (엘리트 방패는 위 폭발 무효 분기에서 걸러짐.)
func damage_taken(amount: int, from_dir: int) -> int:
	if from_dir == 0 and e.hp > 3:
		return amount + 1
	return amount

# ─── 막는 그림 ───

# 엘리트 방패병 폭발 무효 tell · 몸 전체 바이올렛 번쩍 + 확산 링 + "무효" 라벨.
# (플래시만으론 폭발 이펙트에 묻혀 안 읽힌다는 피드백 2026-08-11로 강화.)
func _show_explosion_immune_flash() -> void:
	var f := Polygon2D.new()
	f.color = IMMUNE_COLOR
	f.polygon = PackedVector2Array([
		Vector2(-20.0, -58.0), Vector2(20.0, -58.0), Vector2(20.0, 2.0), Vector2(-20.0, 2.0),
	])
	f.z_index = 4
	e.add_child(f)
	var tw := f.create_tween()
	tw.tween_property(f, "color:a", 0.0, 0.35)
	tw.tween_callback(f.queue_free)
	# 확산 링 · 폭발 연기 위에서도 "무효 판정"이 도드라지게.
	var ring := ShieldImmuneRing.new()
	ring.position = Vector2(0.0, -28.0)
	ring.z_index = 5
	e.add_child(ring)
	# "무효" 라벨 · 위로 떠오르며 사라짐.
	var lbl := Label.new()
	lbl.text = "무효"
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", Color(0.85, 0.55, 1.0))
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.position = Vector2(-18.0, -92.0)
	lbl.z_index = 5
	e.add_child(lbl)
	var ltw := lbl.create_tween()
	ltw.tween_property(lbl, "position:y", -116.0, 0.6)
	ltw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.6)
	ltw.tween_callback(lbl.queue_free)

func _show_block_spark(from_dir: int) -> void:
	# 방패 막힘 · 노란 짧은 라인이 방패 면(enemy.dir 쪽 외곽)에서 튀는 효과
	var spark := Line2D.new()
	spark.width = 2.0
	spark.default_color = Color(1.0, 0.85, 0.30, 0.9)
	spark.z_index = 4
	var face_x: float = e.global_position.x + (1.0 if e.dir > 0 else -1.0) * 16.0
	var y0: float = e.global_position.y - 26.0
	# 스파크는 방패 면 바깥쪽으로 튀는 모양. bullet이 들어온 방향의 반대로 흩어지게.
	var splash: float = -8.0 * float(from_dir)
	spark.add_point(Vector2(face_x, y0 - 4.0))
	spark.add_point(Vector2(face_x + splash, y0))
	spark.add_point(Vector2(face_x, y0 + 4.0))
	e.get_parent().add_child(spark)
	var tw := spark.create_tween()
	tw.tween_property(spark, "default_color", Color(1.0, 0.85, 0.30, 0.0), 0.18)
	tw.tween_callback(spark.queue_free)
