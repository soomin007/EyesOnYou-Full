class_name SceneRouter
extends RefCounted

const TITLE: String     = "res://scenes/title.tscn"
const TUTORIAL: String  = "res://scenes/tutorial.tscn"
const BRIEFING: String  = "res://scenes/briefing.tscn"
const ROUTE_MAP: String = "res://scenes/route_map.tscn"
const STAGE: String     = "res://scenes/stage.tscn"
# (LEVELUP 제거 · 레벨업은 levelup.tscn 씬이 아니라 LevelUpOverlay 오버레이 방식이라 미사용.
#  존재하지 않는 res://scenes/levelup.tscn을 가리키던 죽은 상수였음.)
const DEATH: String     = "res://scenes/death.tscn"
const ENDING: String    = "res://scenes/ending.tscn"
const SETTINGS: String  = "res://scenes/settings.tscn"
const CREDITS: String   = "res://scenes/credits.tscn"
# 코어로 들어가는 복도(원근 화면). 본편에서는 열네 번째 스테이지의 싸움이 끝나고 문을 지나면 나온다.
const CORE_TUNNEL: String = "res://scenes/core_tunnel.tscn"

static func go(tree: SceneTree, path: String) -> void:
	# 안전망: scene 전환 시 paused 무조건 해제 · 직전 scene의 LevelUpOverlay/도전방 fail 등에서
	# 해제 누락 시 새 scene이 freeze되는 패턴 차단.
	tree.paused = false
	# 느린 화면도 여기서 푼다. 되돌리는 타이머가 앞 장면과 함께 사라지면 다음 장면이 계속 느리다.
	Engine.time_scale = maxf(Engine.time_scale, 1.0)
	# 씬 전환은 항상 deferred · 입력 전파/물리 콜백 중 동기 전환은 현재 씬을 그 자리에서
	# 트리에서 떼어내 엔진 크래시까지 간다(2026-08-20 크레딧 ESC 연타 사건, known_issues).
	# 구운 방 그림을 아직 받는 중이면(웹) 다 받은 다음에 넘어간다.
	var rid: String = "tutorial" if path == TUTORIAL else GameState.current_route_id
	RoomPages.cover = func() -> CanvasLayer: return WaitCover.of(rid)
	if path in [STAGE, TUTORIAL] and RoomPages.hold(RoomPages.needs(rid, GameState.current_segment),
			func() -> void: _turn.call_deferred(tree, path)):
		return
	_turn.call_deferred(tree, path)

static func _turn(tree: SceneTree, path: String) -> void:
	OrientationGuard.fit(path in [STAGE, TUTORIAL])
	tree.change_scene_to_file(path)

# 브리핑이 끝나면 지도에서 길을 고른다. 게임을 처음 켠 사람만은 첫 스테이지에서 지도를 거치지 않는다. 두 길을 견줄 것을 아직
# 아무것도 모르고, VEIL 의 첫인사도 "외곽부터 들어갑니다"로 끝난다. 고르는 일은 길이 셋으로 늘어나는 둘째 스테이지부터 한다.
const FIRST_ROUTE: String = "route_back_alley"

static func straight_in() -> bool:
	return GameState.current_stage == 0 and GameState.death_count == 0 and GameState.seen_enemies.is_empty() and not GameState.is_replay_run()

static func after_briefing(tree: SceneTree) -> void:
	if not straight_in():
		go(tree, ROUTE_MAP)
		return
	GameState.save_run()             # 지도가 뜰 때 하던 저장(RouteMap)을 여기서 한다
	GameState.save_act_snapshot()
	GameState.record_route_choice(RouteData.get_route_by_id(FIRST_ROUTE), "")
	go(tree, STAGE)

static func start_after_title(tree: SceneTree) -> void:
	if not GameState.tutorial_done:
		go(tree, TUTORIAL)
	else:
		go(tree, BRIEFING)
