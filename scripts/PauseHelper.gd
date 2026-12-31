class_name PauseHelper
extends RefCounted

# 일시정지 층을 만들어 돌려준다. 전투, 경로 지도, 튜토리얼이 같은 것을 쓴다.
# 알맹이는 PausePage 가 그린다. 닫고 멈춤을 푸는 일은 부른 쪽이 맡는다.
static func build(owner: Node, on_resume: Callable, on_settings: Callable, on_to_title: Callable) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 50
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	# 일시정지 동안 BGM 덕킹(-12dB 먹먹) · 사망 화면과 동일 문법(사용자 지적 2026-08-12:
	# 일시정지에 덕킹 부재). 해제는 tree_exited 훅 · 계속하기/설정/타이틀 등 어떤 경로로
	# 닫혀도(씬 전환 포함) 레이어가 트리를 떠나는 순간 원복이 보장된다(paused 안전판과 동형).
	BgmPlayer.set_ducked(true)
	layer.tree_exited.connect(func() -> void:
		var tree := Engine.get_main_loop() as SceneTree
		if tree == null or tree.root == null:
			return   # 앱 종료 중 · autoload가 먼저 해제됐을 수 있음
		var bgm := tree.root.get_node_or_null("BgmPlayer")
		if bgm != null:
			bgm.set_ducked(false)
	)
	var page := PausePage.new()
	page.layer = layer
	page.scene_kind = {SceneRouter.STAGE: "stage", SceneRouter.ROUTE_MAP: "map", SceneRouter.TUTORIAL: "tutorial"}.get(owner.scene_file_path, "map")
	# 스킬 트리는 일시정지 위에 얹혔다가 스스로 닫힌다. 멈춤은 건드리지 않는다.
	page.acts = [
		{"text": "계속하기", "cb": on_resume},
		{"text": "스킬 트리", "cb": func() -> void: SkillTreeOverlay.open(layer)},
		{"text": "설정", "cb": on_settings},
		{"text": "메인 메뉴로", "cb": on_to_title},
	]
	if NightRules.trial:               # 어두운 방 시험판에는 경험치도 스킬도 없다
		page.scene_kind = "trial"
		page.acts.remove_at(1)
	elif owner.scene_file_path in [SceneRouter.STAGE, SceneRouter.ROUTE_MAP]:
		var note: String = "체력은 바로, 적의 수는 다음 방부터 바뀝니다. 이미 얻은 점수는 그대로입니다." if page.scene_kind == "stage" else "이미 얻은 점수는 그대로입니다."
		page.acts.insert(2, {"text": "난이도", "level": true, "cb": func() -> void: LevelList.open(layer, note, func(fresh: bool) -> void:
			if fresh:
				page.renew()
				if owner.has_method("_on_level_changed"):
					owner.call("_on_level_changed"))})
	layer.add_child(page)
	return layer
