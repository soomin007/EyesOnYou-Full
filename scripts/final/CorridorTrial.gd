class_name CorridorTrial
extends RefCounted

# 마지막 복도부터 해 보는 곳. 주소 끝에 ?try=corridor 를 붙여 열었을 때만 Main 이 경로로 읽어 부른다(Main.TRIALS).
# 본편에서 최종 보스를 쓰러뜨린 바로 다음과 똑같이 열고, 드라이브를 어떻게 할지 고르면 탈출로 이어진다.
# 저장과 완주 횟수는 건드리지 않는다(debug_preview_run).

static func begin(tree: SceneTree) -> void:
	past_the_boss()
	GameState.core_tunnel_live = true
	SceneRouter.go(tree, SceneRouter.CORE_TUNNEL)

# 최종 보스를 쓰러뜨리고 여기까지 온 판. 옛 VEIL 이 잠갔던 체력 두 칸은 싸우는 동안 모두 풀렸다.
static func past_the_boss() -> void:
	GameState.debug_preview_run = true
	GameState.current_stage = 14
	GameState.rival_lock_beat4_shown = true
	GameState.rival_lock_beat5_shown = true
	GameState.rival_locks_broken = 2
