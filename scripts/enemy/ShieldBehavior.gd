class_name ShieldBehavior
extends EnemyBehavior

# 방패병의 기본값과 그림, 접촉. 움직임과 막기는 아직 Enemy.gd 에 있다.

func _init() -> void:
	id = "shield"
	base_hp = 3
	hp_bonus_act4 = 1
	hp_bonus_act5 = 2
	elite_hp = 7
	trim_half_w = 24.0
	trim_top_y = -60.0
	touch_cooldown = Enemy.SHIELD_TOUCH_COOLDOWN

func build_visual() -> Node2D:
	var v := CharacterArt.build_shield(e)
	# 사용자: shield 크기 키우기 · 콜리전과 함께 시각도 1.4배.
	if v != null:
		v.scale = Vector2(1.4, 1.4)
	return v

func tick(delta: float) -> void:
	e._tick_shield(delta)

# Shield는 정면(dir 쪽) 근접거리 안에 있을 때만 데미지 · 등 뒤로 돌면 안전
func touches(player: Node2D) -> bool:
	var rel_x: float = player.global_position.x - e.global_position.x
	var dy: float = abs(player.global_position.y - e.global_position.y)
	var same_side: bool = (rel_x > 0.0 and e.dir > 0) or (rel_x < 0.0 and e.dir < 0)
	return same_side and abs(rel_x) <= Enemy.SHIELD_MELEE_RANGE and dy <= 42.0

func blocks_hit(from_dir: int) -> bool:
	# 방패병 · 정면(enemy.dir이 가리키는 쪽)으로 날아오는 사격은 막힘.
	# 즉 bullet의 진행 방향(from_dir)과 enemy의 dir이 반대 부호일 때 head-on이라 막음.
	if from_dir != 0 and e._shield_blocks(from_dir):
		e.reveal_disguise()   # 정찰병인 줄 알고 쏜 정면 사격이 튕김 = 정체 노출(§4 교전 리빌)
		e._show_block_spark(from_dir)
		SfxPlayer.play_at("bullet_deflect_shield", e.global_position)
		return true
	# 엘리트 방패병 · 폭발 면역(§2, 사용자 제안: 만능이 된 수류탄을 라이벌이 학습해 카운터).
	# from_dir == 0 = 폭발/스킬류(수류탄. Bullet은 항상 dir을 넘긴다). 측면 사격 정답은 그대로.
	# tell = 방패 전체 바이올렛 번쩍 + deflect SFX · "안 통한다"가 즉시 읽히게.
	if e.elite and from_dir == 0:
		e._show_explosion_immune_flash()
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
