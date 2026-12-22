class_name SettingsCreditsTab
extends MarginContainer

# 크레딧 탭 · 패널에서 직접 띄우는 오버레이. Settings를 닫지 않고 그 위에 겹쳐 띄움.

var host: Control   # 설정 창. 크레딧을 이 위에 겹쳐 띄운다

func _init(p_host: Control) -> void:
	host = p_host
	name = "크레딧"
	var v := SettingsWidgets.tab_body(self, 14)
	v.add_child(SettingsWidgets.header("크레딧"))
	v.add_child(SettingsWidgets.note("제작·음악·폰트 등 이 게임에 들어간 것들. 게임 마지막에도 자동으로 한 번 흐름.\n오버레이로 띄워서 ESC로 즉시 닫을 수 있어요."))
	var open_btn := SettingsWidgets.button("크레딧 보기", Vector2(220, 40), 14)
	open_btn.pressed.connect(_on_credits_open_pressed)
	v.add_child(open_btn)

var credits_overlay: Control = null

func _on_credits_open_pressed() -> void:
	if credits_overlay != null:
		return
	var packed := load(SceneRouter.CREDITS) as PackedScene
	if packed == null:
		return
	credits_overlay = packed.instantiate()
	credits_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	# overlay 모드 진입 · 닫혀도 scene 전환 없이 emit_signal("closed")만.
	if credits_overlay.has_method("open_as_overlay"):
		credits_overlay.open_as_overlay()
	host.add_child(credits_overlay)
	if credits_overlay.has_signal("closed"):
		credits_overlay.closed.connect(_on_credits_closed)

func _on_credits_closed() -> void:
	if credits_overlay != null:
		credits_overlay.queue_free()
		credits_overlay = null
