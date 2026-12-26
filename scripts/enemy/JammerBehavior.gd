class_name JammerBehavior
extends EnemyBehavior

# 교란기. 움직이지도 쏘지도 않고 둘레의 VEIL 표식을 끄는 장치다. 스폰 때 바닥에 한 번 붙은 뒤로는 중력도 받지 않는다.
# 원래 Enemy.gd 의 JAMMER 분기, 2026-12-22 분리.

# Jammer · 라이벌 VEIL의 '손'(rival_veil_concept §5 1단). 고정형 방출 장치: 순찰/사격 없이
# 자기 반경 안의 (재머 아닌) VEIL 마커를 소등한다(VeilSight가 이 반경을 읽어 마커를 끈다).
# 파괴하면 시야가 돌아온다 = "우선 표적". 능동 공격 없음, 접촉 데미지만(고정이라 회피 쉬움).
const RADIUS: float = 340.0   # VeilSight 마커 소등 반경 (재밍 필드 = 이 반경의 바이올렛 링)

func _init() -> void:
	id = "jammer"
	base_hp = 3

func build_visual() -> Node2D:
	return CharacterArt.build_jammer(e)

func setup() -> void:
	# VeilSight가 마커 소등 대상 재머를 값싸게 찾도록 전용 그룹에도 등록.
	e.add_to_group("jammer")
	var field := JammerField.new()
	field.name = "JamField"
	field.radius = RADIUS
	field.owner_ref = e
	field.z_index = -2   # 캐릭터 아트 뒤
	field.visible = not NightRules.on      # 어두운 방에서는 VEIL 이 그려 주던 것이 모두 사라지는 것으로 알 수 있다
	e.add_child(field)
