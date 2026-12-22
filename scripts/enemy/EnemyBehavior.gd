class_name EnemyBehavior
extends RefCounted

# 적 한 종류의 행동. Enemy 하나에 하나씩 붙어서 종류마다 다른 수치와 그림, 상태와 판단을 맡는다.
# 체력과 피해, 낙하, 시야처럼 모든 적이 똑같이 하는 일은 Enemy.gd 에 있고 여기서는 e 로 부른다.
#
# 새 행동 패턴을 넣는 순서
#  1. 그 종류의 파일(PatrolBehavior.gd 등) 하나만 연다. 수치는 맨 위 const 에 있고, 지금 무엇을 하는지는 state 가 말한다.
#  2. State 에 이름을 더하고, 그 상태를 처리하는 함수를 만들고, tick() 의 match 에 한 줄을 넣는다.
#     언제 그 상태로 들어갈지는 평소 상태의 함수(_tick_roaming 등)에서 정한다.
#  3. 공격을 예고하는 상태라면 is_telegraphing() 에도 넣는다. VEIL 표식의 경고색과 위장 해제가 이 값을 본다.
#  4. 맞을 때, 막을 때, 죽을 때 끼어들려면 아래 훅을 덮어쓴다.
#  5. randf 는 게임 전체가 한 줄로 나눠 쓴다. 새로 부르면 그 뒤의 모든 우연이 달라지므로,
#     그 적이 나오는 맵은 봇 궤적과 기준 화면을 다시 떠야 한다(tools/README.md).
#  6. tools/EnemyScenarios.gd 에 새 행동을 일으키는 시나리오를 더하고, 다른 종류의 기록이 그대로인지 비교한다.
#
# e 에서 빌려 쓰는 공통 도구
#  find_player, dir_to, is_within, is_clear                     요원을 찾고 거리와 시야를 잰다
#  apply_gravity, has_ground_ahead, turn_at_edge, try_hunt_hop  걷고 떨어지고 발판 끝에서 돌아선다
#  flip_visual, blink, untint, flash_visual, show_glitch, unmask_flash        몸 그림을 바꾼다
#  pressure_interval_mul, reveal_disguise, die                  공격 간격 배수, 위장 벗기, 죽기

var e: Enemy = null

# ─── 종류별 기본값. 물려받은 파일이 _init 에서 채운다 ───
var id: String = ""                 # 도감과 첫 조우 기록에 쓰는 이름
var base_hp: int = 2
var hp_bonus_act4: int = 0          # 막4와 막5의 일반 개체가 더 받는 체력(이유는 Enemy._start_hp 주석)
var hp_bonus_act5: int = 0
var elite_hp: int = 0               # 엘리트 체력. 0이면 일반 개체와 같다
var flies: bool = false             # 늘 떠 있는 종류. 바닥에 붙이지 않고 표시를 몸 중심에 맞춘다
var trim_half_w: float = 16.0       # 엘리트 테두리 치수. StageWaves._spawn_enemy 의 충돌 상자와 맞춘다
var trim_top_y: float = -42.0
var trim_bot_y: float = 0.0
var touch_damage: int = 1
var touch_cooldown: float = 0.6

var shots: int = 0                  # 지금까지 쏜 횟수. 몸 그림이 보고 반동과 총구 불꽃을 낸다(HumanRig.just_fired)

# 이 종류의 그림을 e 에 붙이고 돌려준다. 다른 종류로 위장할 때는 그 종류의 이 함수를 빌려 쓴다.
func build_visual() -> Node2D:
	return null

# 스폰 때 한 번. 전용 노드(소리, 재밍 장, 표시)를 붙이고 첫 타이머를 채운다.
# 이때 e.elite 는 정해져 있지만 위치와 메타(둥지 저격수의 avoid_only 등)는 아직이다. StageWaves 가 바로 뒤에 넣는다.
func setup() -> void:
	pass

# 물리 틱마다 한 번. 움직이는 종류는 여기서 move_and_slide 까지 부른다.
func tick(_delta: float) -> void:
	pass

# 지금 공격을 예고하는 중인가.
func is_telegraphing() -> bool:
	return false

# 닿으면 아픈 종류인가. false 면 접촉 피해가 아예 없다.
func can_touch() -> bool:
	return true

# 지금 요원과 닿았는가.
func touches(player: Node2D) -> bool:
	return e.global_position.distance_to(player.global_position) < 36.0

# 이번 공격을 통째로 막는가. from_dir 은 탄이 날아가는 방향이고 0이면 폭발이나 스킬이다. 막는 연출과 소리도 여기서 낸다.
func blocks_hit(_from_dir: int) -> bool:
	return false

# 실제로 깎을 체력.
func damage_taken(amount: int, _from_dir: int) -> int:
	return amount

# 맞은 순간. 체력이 깎이기 직전에 불린다.
func on_damaged() -> void:
	pass

# 죽은 순간. killed 신호보다 먼저 불린다.
func on_death() -> void:
	SfxPlayer.play_at("enemy_death", e.global_position)

# 트리에서 빠질 때. 스테이지에 따로 붙여 둔 노드를 여기서 치운다.
func on_exit_tree() -> void:
	pass
