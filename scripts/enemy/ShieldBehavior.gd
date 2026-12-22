class_name ShieldBehavior
extends EnemyBehavior

# 방패병. 정면(facing dir)에서 오는 사격은 방패가 막는다. 측면/후면에서만 데미지 통함.
# 알아채면 방패를 앞세우고 다가와, 150px 안에서 방패를 뒤로 당겼다가 몸을 던져 밀친다.
# 밀친 뒤에는 방패가 처져 0.9초 동안 앞이 열린다. 답은 셋이다. 뒤로 돌거나, 수류탄을 쓰거나, 밀치기를 끌어내 피한 뒤 쏜다.
# 늘 요원 쪽으로 정면을 돌리지만 한 번 돌면 한동안 다시 못 돈다. 그 사이가 옆이나 뒤를 잡을 때다. 엘리트는 폭발도 막는다.
# 원래 Enemy.gd 의 _tick_shield, 2026-12-22 분리. 2026-12-23 에 밀치기를 넣었다(docs/design/fun_pass.md 3.2).

enum State { GUARD, TELL, SHOVE, OPEN }

const SPEED: float = 44.0                 # 요원을 모를 때의 순찰 걸음
const ADVANCE_SPEED: float = 78.0         # 다가오는 걸음. 요원의 3분의 1이라 도망칠 수는 있지만 서 있을 수는 없다
const SIGHT: float = 420.0
const CLOSE_GAP: float = 34.0             # 이만큼 붙으면 더 밀고 들어가지 않는다
const LEVEL_DY: float = 48.0              # 밀치기가 닿는 높이 차. 방패 높이만큼이다
const MELEE_RANGE: float = 42.0
const TOUCH_COOLDOWN: float = 0.8

# 밀치기
const SHOVE_RANGE: float = 150.0          # 밀치기가 실제로 닿는 거리(430 x 0.35초 = 150)
const SHOVE_TELL: float = 0.5             # 방패를 뒤로 당기는 예고. 요원의 점프(정점까지 0.39초)보다 길다
const SHOVE_TIME: float = 0.35
const SHOVE_SPEED: float = 430.0
const SHOVE_REACH: float = 46.0           # 방패 면이 닿는 거리
const SHOVE_DAMAGE: int = 1
const SHOVE_PUSH: Vector2 = Vector2(430.0, -190.0)   # 맞은 요원이 밀려나는 속도
const SHOVE_PUSH_TIME: float = 0.22
const OPEN_TIME: float = 0.9              # 앞이 열리는 시간. 사격 간격이 0.42초라 세 발이 들어간다
const SHOVE_REST: float = 1.3             # 자세를 고친 뒤 다시 밀치기까지
const REGRIP_TIME: float = 0.4            # 빈틈이 끝난 직후에는 몸이 닿아도 아프지 않다. 가까이서 쏘던 요원이 물러날 틈이다

# 방패병 정면 회전 지연 · 한 번 돈 뒤 일정 시간 다시 못 돌게.
# 대시 쿨다운(0.7s)보다 충분히 길어야 측면/후면 잡고 돌아갈 시간이 생김.
# 사용자 후속 피드백: 좀 더 늘려달라 → 2.0 → 2.8.
const DIR_LOCK_DURATION: float = 2.8
const ELITE_DIR_LOCK_DURATION: float = 2.2              # 대시 쿨(0.7)의 3배 유지 · 측면 창 보존

const IMMUNE_COLOR: Color = Color(0.72, 0.42, 1.0, 0.8)  # 라이벌 바이올렛 축(간섭 플래시와 동일)

var state: int = State.GUARD
var state_timer: float = 0.0
var dir_lock_timer: float = 0.0
var shove_cd: float = 0.0

func _init() -> void:
	id = "shield"
	base_hp = 3
	hp_bonus_act4 = 1
	hp_bonus_act5 = 2
	elite_hp = 7
	trim_half_w = 24.0
	trim_top_y = -60.0
	touch_cooldown = TOUCH_COOLDOWN
	wakes = true
	sight = SIGHT

func build_visual() -> Node2D:
	var v := CharacterArt.build_shield(e)
	# 사용자: shield 크기 키우기 · 콜리전과 함께 시각도 1.4배.
	if v != null:
		v.scale = Vector2(1.4, 1.4)
	return v

func is_telegraphing() -> bool:
	return state == State.TELL or state == State.SHOVE

func turn() -> int:
	return Turn.RUSH if state == State.TELL or state == State.SHOVE else Turn.NONE

func tick(delta: float) -> void:
	e.apply_gravity(delta)
	dir_lock_timer = maxf(dir_lock_timer - delta, 0.0)
	shove_cd = maxf(shove_cd - delta, 0.0)
	var p := e.find_player()
	match state:
		State.GUARD: _tick_guard(delta, p)
		State.TELL: _tick_tell(delta)
		State.SHOVE: _tick_shove(delta, p)
		State.OPEN: _tick_open(delta)
	e.flip_visual(e.dir < 0)
	e.move_and_slide()

# ─── 상태별 ───

func _tick_guard(delta: float, p: Node2D) -> void:
	if tick_calm(delta, SPEED) or p == null:
		return
	if not e.is_on_floor():
		e.velocity.x = stride   # 엄폐를 타넘는 중
		return
	_face(p)
	e.velocity.x = 0.0
	stride = 0.0
	var gap: float = absf(p.global_position.x - e.global_position.x)
	if e.dir != e.dir_to(p):
		return   # 등을 잡혔다. 다시 돌 수 있을 때까지 버틴다
	if gap <= SHOVE_RANGE and shove_cd <= 0.0 and absf(p.global_position.y - e.global_position.y) <= LEVEL_DY \
			and e.senses.sees and e.on_screen() and EnemyTurns.may_rush(e):
		state = State.TELL
		state_timer = SHOVE_TELL
	elif gap > CLOSE_GAP:
		_advance()

func _tick_tell(delta: float) -> void:
	e.velocity.x = 0.0
	state_timer -= delta
	# 순찰병의 돌진 예고와 같은 붉은 점멸. "곧 들이닥친다"는 뜻이 어느 적에게서나 같다.
	e.blink(int(state_timer * 10.0) % 2 == 0, Color(1.6, 0.55, 0.55))
	if state_timer <= 0.0:
		e.untint()
		state = State.SHOVE
		state_timer = SHOVE_TIME

func _tick_shove(delta: float, p: Node2D) -> void:
	e.velocity.x = float(e.dir) * SHOVE_SPEED
	state_timer -= delta
	var cliff: bool = e.is_on_floor() and not e.has_ground_ahead(e.dir)
	if _shove_lands(p) or e.is_on_wall() or cliff or state_timer <= 0.0:
		state = State.OPEN
		state_timer = OPEN_TIME
		e.velocity.x = 0.0

func _tick_open(delta: float) -> void:
	e.velocity.x = 0.0
	state_timer -= delta
	if state_timer <= 0.0:
		state = State.GUARD
		shove_cd = SHOVE_REST
		e.touch_cd = maxf(e.touch_cd, REGRIP_TIME)

# 방패 면이 요원을 쳤는가. 요원이 대시 무적으로 흘려보내면 맞지 않은 것이고 방패병은 그대로 지나간다.
func _shove_lands(p: Node2D) -> bool:
	if p == null or e.harmless or not p.has_method("take_hit"):
		return false
	var to: Vector2 = p.global_position - e.global_position
	if to.x * float(e.dir) < -8.0 or absf(to.x) > SHOVE_REACH or absf(to.y) > LEVEL_DY:
		return false
	var immune: Variant = p.get("invuln")
	p.call("take_hit", SHOVE_DAMAGE)
	if immune != null and float(immune) > 0.0:
		return false
	if p.has_method("apply_knockback"):
		p.call("apply_knockback", Vector2(SHOVE_PUSH.x * float(e.dir), SHOVE_PUSH.y), SHOVE_PUSH_TIME)
	return true

# 방패병 정체성 = 정면으로 막기. 플레이어 방향으로 정면을 맞추되, 회전에 지연을 둠.
# 한 번 돈 뒤 DIR_LOCK_DURATION 동안 잠금 → 측면/후면 사격 윈도우 확보.
func _face(p: Node2D) -> void:
	var desired_dir: int = e.dir_to(p)
	if desired_dir != e.dir and dir_lock_timer <= 0.0:
		e.dir = desired_dir
		dir_lock_timer = ELITE_DIR_LOCK_DURATION if e.elite else DIR_LOCK_DURATION

# 방패를 앞세우고 다가간다. 발판 끝에서는 멈추고, 낮은 엄폐는 넘는다. 제자리 경비는 지키던 자리 둘레에서만 움직인다.
# 사냥 모드는 끝을 보지 않는다(평지 농성 맵이라 엄폐 꼭대기에서 굳지 않게).
func _advance() -> void:
	if e.post and (e.global_position.x - e.home.x) * float(e.dir) > e.patrol_range:
		return
	if not e.hunt and not e.has_ground_ahead(e.dir):
		return
	stride = float(e.dir) * ADVANCE_SPEED
	e.velocity.x = stride
	if e.is_on_wall() and e.get_wall_normal().x * float(e.dir) < 0.0 and not e.try_hop(e.dir):
		e.velocity.x = 0.0

# Shield는 정면(dir 쪽) 근접거리 안에 있을 때만 데미지 · 등 뒤로 돌면 안전. 밀치는 동안은 _shove_lands 가 맡고,
# 밀친 뒤 앞이 열린 동안에는 부딪혀도 아프지 않다.
func touches(player: Node2D) -> bool:
	if state == State.SHOVE or state == State.OPEN:
		return false
	var rel_x: float = player.global_position.x - e.global_position.x
	var dy: float = abs(player.global_position.y - e.global_position.y)
	var same_side: bool = (rel_x > 0.0 and e.dir > 0) or (rel_x < 0.0 and e.dir < 0)
	return same_side and abs(rel_x) <= MELEE_RANGE and dy <= 42.0

# ─── 막기와 피해 ───

func blocks_hit(from_dir: int) -> bool:
	# 방패병 · 정면(enemy.dir이 가리키는 쪽)으로 날아오는 사격은 막힘. 밀친 뒤 앞이 열린 동안만 예외다.
	# 즉 bullet의 진행 방향(from_dir)과 enemy의 dir이 반대 부호일 때 head-on이라 막음.
	# 예: enemy.dir=-1(왼쪽 향함), bullet.dir=+1(오른쪽으로 날아옴) → head-on → 막음.
	# enemy.dir=-1, bullet.dir=-1(같은 방향, 즉 뒤에서 옴) → 통과.
	if from_dir * e.dir < 0 and state != State.OPEN:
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
