class_name StageRewards
extends StageModule
# 줍는 것: 경험치 오브, 회복 오브, 맵에 미리 놓인 보상, 황금 개체를 잡았을 때의 보상.
# Stage._ready 가 _build_rewards 로 놓인 보상을 깔고, 처치 보상은 StageWaves._on_enemy_killed 가 부른다.

const SHINY_ORB_VALUE: int = 5
# 놓아 둔 경험치가 끌려오는 거리. 적이 떨어뜨린 것(220)보다 짧다. 220이면 발판 위에 놓은 보상이 아래를 지나는 요원에게
# 저절로 날아와서, 위험한 자리에 놓아도 뜻이 없었다. 회복은 HpOrb.PICKUP_RANGE 가 같은 값이다.
const PLACED_ATTRACT: float = 110.0
const EXP_ORB: GDScript = preload("res://scripts/ExpOrb.gd")
const HP_ORB: GDScript = preload("res://scripts/HpOrb.gd")
const GOLD: Color = Color(1.0, 0.82, 0.26)

# 황금 희귀 개체 처치 보상 · 황금 보너스 오브 + 떠오르는 라벨 + 누적 카운터(영속).
func _reward_shiny_kill(pos: Vector2) -> void:
	_spawn_shiny_orb(pos)
	_show_shiny_toast(pos)
	GameState.shiny_kills += 1
	# 폰 경로 · 키보드 없는 기기에서도 코나미 대신 황금 3처치로 숨은 색 잠금 해제.
	if GameState.shiny_kills >= 3 and not GameState.alt_skin_unlocked:
		GameState.alt_skin_unlocked = true
		host.subtitles._show_veil_subtitle(VeilDialogue.banded("황금색 경비를 세 번째 잡으셨습니다. 장비 색을 하나 열어 드리겠습니다.", "황금색 경비만 벌써 세 번째네요. 장비 색 하나 열어 드릴게요."), 3.0)
	GameState.save_settings()
	SfxPlayer.play_at("bestiary_first_seen", pos)

# 구슬 하나를 놓는다. 색과 크기는 트리에 넣기 전에 정해야 첫 화면부터 맞게 그려진다.
func _put_orb(script: GDScript, pos: Vector2, tint: Color = Fx.XP_GREEN, half: float = 14.6) -> Node2D:
	var orb := Node2D.new()
	orb.set_script(script)
	if script == EXP_ORB:
		orb.set("tint", tint)
		orb.set("half", half)
	(orb as Node2D).position = pos      # 트리에 넣기 전에 놓아야 구슬마다 다른 때에 반짝인다(_ready 가 자리를 본다)
	host.add_child(orb)
	orb.global_position = pos
	orb.reset_physics_interpolation()
	return orb

func _spawn_shiny_orb(pos: Vector2) -> void:
	_put_orb(EXP_ORB, pos, GOLD, 19.5).set("value", SHINY_ORB_VALUE)   # 일반 1, 황금 5. 끌려오는 거리와 줍는 법은 같다

func _show_shiny_toast(pos: Vector2) -> void:
	var lbl: Label = UiKit.ground(UiKit.label("황금색 경비", UiKit.BODY, Color(1.0, 0.85, 0.35), 1), 6, 0.86)
	lbl.z_index = 40
	host.add_child(lbl)
	lbl.global_position = pos + Vector2(-lbl.get_combined_minimum_size().x * 0.5, -44.0)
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
	var orb: Node2D = _put_orb(EXP_ORB, pos, GOLD, 18.3) if is_gate else _put_orb(EXP_ORB, pos)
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

# 미리 배치된 체력 회복 아이템. 적을 잡아 얻는 회복 조각과는 다르다.
func _spawn_hp_orb(pos: Vector2) -> Node2D:
	return _put_orb(HP_ORB, pos)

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
