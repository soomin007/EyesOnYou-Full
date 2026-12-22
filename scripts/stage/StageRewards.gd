class_name StageRewards
extends StageModule
# 줍는 것: 경험치 오브, 회복 오브, 맵에 미리 놓인 보상, 황금 개체를 잡았을 때의 보상.
# Stage._ready 가 _build_rewards 로 놓인 보상을 깔고, 처치 보상은 StageWaves._on_enemy_killed 가 부른다.

const SHINY_ORB_VALUE: int = 5
# 놓아 둔 경험치가 끌려오는 거리. 적이 떨어뜨린 것(220)보다 짧다. 220이면 발판 위에 놓은 보상이 아래를 지나는 요원에게
# 저절로 날아와서, 위험한 자리에 놓아도 뜻이 없었다. 회복은 HpOrb.PICKUP_RANGE 가 같은 값이다.
const PLACED_ATTRACT: float = 110.0

# 황금 희귀 개체 처치 보상 · 황금 보너스 오브 + 떠오르는 라벨 + 누적 카운터(영속).
func _reward_shiny_kill(pos: Vector2) -> void:
	_spawn_shiny_orb(pos)
	_show_shiny_toast(pos)
	GameState.shiny_kills += 1
	# 폰 경로 · 키보드 없는 기기에서도 코나미 대신 황금 3처치로 숨은 색 잠금 해제.
	if GameState.shiny_kills >= 3 and not GameState.alt_skin_unlocked:
		GameState.alt_skin_unlocked = true
		host.subtitles._show_veil_subtitle(VeilDialogue.banded("황금 개체, 세 번째 확인입니다. 보관해 둔 색을 하나 드리겠습니다.", "황금을 세 번 알아봤네요. 숨겨둔 색을 드릴게요."), 3.0)
	GameState.save_settings()
	SfxPlayer.play_at("bestiary_first_seen", pos)

func _spawn_shiny_orb(pos: Vector2) -> void:
	var orb := Node2D.new()
	orb.set_script(load("res://scripts/ExpOrb.gd"))
	var halo := ColorRect.new()
	halo.color = Color(1.0, 0.85, 0.35, 0.20)
	halo.position = Vector2(-15.0, -15.0)
	halo.size = Vector2(30.0, 30.0)
	halo.z_index = -1
	orb.add_child(halo)
	var sprite := ColorRect.new()
	sprite.name = "Sprite"
	sprite.color = Color(1.0, 0.82, 0.26)
	sprite.size = Vector2(16.0, 16.0)
	sprite.position = Vector2(-8.0, -8.0)
	sprite.pivot_offset = Vector2(8.0, 8.0)
	sprite.rotation = deg_to_rad(45.0)
	orb.add_child(sprite)
	host.add_child(orb)
	orb.global_position = pos
	orb.reset_physics_interpolation()
	orb.set("value", SHINY_ORB_VALUE)   # 일반 1 → 황금 5 (흡인/충돌은 일반 오브와 동일)

func _show_shiny_toast(pos: Vector2) -> void:
	var lbl := Label.new()
	lbl.text = "황금 개체"
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.z_index = 40
	host.add_child(lbl)
	lbl.global_position = pos + Vector2(-24.0, -40.0)
	lbl.reset_physics_interpolation()
	var tw := lbl.create_tween()
	tw.tween_property(lbl, "global_position:y", lbl.global_position.y - 26.0, 0.9)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.9)
	tw.tween_callback(lbl.queue_free)

func _spawn_orb(pos: Vector2, static_placement: bool = false, attract_range: float = -1.0, is_gate: bool = false) -> Node2D:
	# static_placement=true면 bounce 스킵 · 분기 보상으로 미리 배치된 orb는 그 자리에 그대로 둠.
	# is_gate=true면 글라이드 게이트 전용 보상 · 일반 오브와 성질이 다름을 모양·색으로 구분하고
	# 개당 가치를 높인다(글라이드 투자 보상). 흡인은 작게 + 벽/바닥 너머론 안 끌려옴(ExpOrb LoS).
	# 반환값은 정찰 POI 등록용(_build_rewards) · 다른 호출처는 무시해도 된다.
	var orb := Node2D.new()
	orb.set_script(load("res://scripts/ExpOrb.gd"))
	var sprite := ColorRect.new()
	sprite.name = "Sprite"
	if is_gate:
		# 황금 마름모(45° 회전) + 옅은 후광 · 멀리서도 "글라이드로만 닿는 특별 보상"으로 읽히게.
		sprite.color = Color(1.0, 0.82, 0.26)
		sprite.size = Vector2(15.0, 15.0)
		sprite.position = Vector2(-7.5, -7.5)
		sprite.pivot_offset = Vector2(7.5, 7.5)
		sprite.rotation = deg_to_rad(45.0)
		var halo := ColorRect.new()
		halo.color = Color(1.0, 0.82, 0.26, 0.16)
		halo.position = Vector2(-13.0, -13.0)
		halo.size = Vector2(26.0, 26.0)
		halo.z_index = -1
		orb.add_child(halo)
	else:
		# 마름모 + 옅은 후광 + 완만한 숨쉬기(2026-08-17 폴리시 · 플랫 정사각 탈피).
		sprite.color = Color(0.4, 0.95, 0.6)
		sprite.position = Vector2(-6.0, -6.0)
		sprite.size = Vector2(12.0, 12.0)
		sprite.pivot_offset = Vector2(6.0, 6.0)
		sprite.rotation = deg_to_rad(45.0)
		var halo_n := ColorRect.new()
		halo_n.color = Color(0.4, 0.95, 0.6, 0.14)
		halo_n.position = Vector2(-10.0, -10.0)
		halo_n.size = Vector2(20.0, 20.0)
		halo_n.pivot_offset = Vector2(10.0, 10.0)
		halo_n.rotation = deg_to_rad(45.0)
		halo_n.z_index = -1
		orb.add_child(halo_n)
	orb.add_child(sprite)
	host.add_child(orb)
	orb.global_position = pos
	orb.reset_physics_interpolation()
	# 숨쉬기 · 느린 스케일 맥동(점멸 아님).
	var breathe := orb.create_tween()
	breathe.set_loops()
	breathe.tween_property(orb, "scale", Vector2(1.12, 1.12), 0.9).set_trans(Tween.TRANS_SINE)
	breathe.tween_property(orb, "scale", Vector2(1.0, 1.0), 0.9).set_trans(Tween.TRANS_SINE)
	if static_placement:
		# bounce 스킵 · 즉시 attract 단계로. placed = 클리어 환급 제외(가서 먹어야 하는 보상).
		orb.set("spawn_anim_t", 1.0)
		orb.set("bounce_velocity", Vector2.ZERO)
		orb.set("placed", true)
	if is_gate:
		orb.set("is_gate", true)
		orb.set("value", 3)          # 일반 1 → 게이트 3 (게이트당 6 ≈ 거의 1레벨)
		orb.set("attract_range", 44.0)
	elif attract_range > 0.0:
		orb.set("attract_range", attract_range)
	return orb

func _spawn_hp_orb(pos: Vector2) -> Node2D:
	# 분기 보상으로 미리 배치된 HP 회복 픽업 (적 처치 드롭과 별개).
	var orb := Node2D.new()
	orb.set_script(load("res://scripts/HpOrb.gd"))
	# 빨간 십자 모양 · 멀리서도 HP 회복임을 인지할 수 있게.
	var sprite := ColorRect.new()
	sprite.name = "Sprite"
	sprite.color = Color(0.95, 0.30, 0.30, 0.0)
	sprite.size = Vector2.ZERO
	orb.add_child(sprite)
	# 십자 가로
	var bar_h := ColorRect.new()
	bar_h.color = Color(0.95, 0.30, 0.30)
	bar_h.position = Vector2(-9.0, -2.0)
	bar_h.size = Vector2(18.0, 4.0)
	orb.add_child(bar_h)
	# 십자 세로
	var bar_v := ColorRect.new()
	bar_v.color = Color(0.95, 0.30, 0.30)
	bar_v.position = Vector2(-2.0, -9.0)
	bar_v.size = Vector2(4.0, 18.0)
	orb.add_child(bar_v)
	# 옅은 후광 (시선 끌기용)
	var halo := ColorRect.new()
	halo.color = Color(0.95, 0.30, 0.30, 0.18)
	halo.position = Vector2(-12.0, -12.0)
	halo.size = Vector2(24.0, 24.0)
	halo.z_index = -1
	orb.add_child(halo)
	host.add_child(orb)
	orb.global_position = pos
	orb.reset_physics_interpolation()
	# 깜빡임 (시선 끌기)
	var tw := halo.create_tween()
	tw.set_loops()
	tw.tween_property(halo, "modulate:a", 0.4, 0.7)
	tw.tween_property(halo, "modulate:a", 1.0, 0.7)
	return orb

func _build_rewards() -> void:
	# MapData에 명시된 분기 보상 (XP 다발 + HP 픽업)을 미리 배치.
	# 적 처치 드롭과 달리 bounce 없이 그 자리에 그대로 떠 있다 (분기 도달 보상이라 위치가 의미).
	# 미리 배치된 보상은 정찰 POI 그룹에 등록 · 정찰 보상(재정의 2026-08-21) 활성 시 VeilSight가
	# 청색 표식으로 짚는다. 적 처치 드롭은 제외(숨은 요소가 아님).
	var rewards: Dictionary = host._map_data.get("rewards", {})
	for pos in rewards.get("xp_orbs", []):
		_spawn_orb(pos, true, PLACED_ATTRACT).add_to_group("recon_poi")
	# 글라이드 게이트 보상 · is_gate로 황금 마름모 + 가치 3 + 흡인 44px + LoS 차단.
	# 실제 알코브에 삼단점프로 도달해야만 획득 → 게이트 의미 보존(아래/옆 메인 경로에서 안 빨려옴).
	for pos in rewards.get("gate_orbs", []):
		_spawn_orb(pos, true, -1.0, true).add_to_group("recon_poi")
	for pos in rewards.get("hp_pickups", []):
		_spawn_hp_orb(pos).add_to_group("recon_poi")
