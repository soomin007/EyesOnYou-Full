class_name SettingsCreditsTab
extends MarginContainer

# 크레딧 탭 · 패널에서 직접 띄우는 오버레이. Settings를 닫지 않고 그 위에 겹쳐 띄움.

var host: Control   # 설정 창. 크레딧을 이 위에 겹쳐 띄운다

func _init(p_host: Control) -> void:
	host = p_host
	name = "크레딧"
	add_theme_constant_override("margin_left", 16)
	add_theme_constant_override("margin_right", 16)
	add_theme_constant_override("margin_top", 18)
	add_theme_constant_override("margin_bottom", 18)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	add_child(v)
	v.add_child(SettingsWidgets.header("크레딧"))
	var note := Label.new()
	note.text = "제작·음악·폰트 등 이 게임에 들어간 것들. 게임 마지막에도 자동으로 한 번 흐름.\n오버레이로 띄워서 ESC로 즉시 닫을 수 있어요."
	note.add_theme_font_size_override("font_size", 13)
	note.add_theme_color_override("font_color", Color(0.62, 0.72, 0.85))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(note)
	var open_btn := Button.new()
	open_btn.text = "크레딧 보기"
	open_btn.custom_minimum_size = Vector2(220, 40)
	open_btn.add_theme_font_size_override("font_size", 14)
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
