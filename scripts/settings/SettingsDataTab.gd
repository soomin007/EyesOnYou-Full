class_name SettingsDataTab
extends MarginContainer

# 데이터 탭(모든 유저 노출) · 진행 데이터 초기화. 디버그 탭에만 있던 초기화를 일반 유저용으로
# 꺼낸 것(사용자 2026-08-14). 파괴적 동작이라 디버그와 달리 2단 확인: 한 번 누르면 확인 문구로
# 바뀌고, 제한 시간 안에 한 번 더 눌러야 실행. 키 바인드·볼륨·화면·접근성 설정은 유지한다.

var _data_status_label: Label = null
var _data_reset_btn: Button = null
var _data_reset_arm_t: float = 0.0
const DATA_RESET_ARM_WINDOW: float = 4.0
const DATA_RESET_LABEL: String = "진행 데이터 초기화"
const DATA_RESET_CONFIRM_LABEL: String = "정말 초기화할까요? 한 번 더 누르면 실행돼요"

func _init() -> void:
	name = "데이터"
	add_theme_constant_override("margin_left", 16)
	add_theme_constant_override("margin_right", 16)
	add_theme_constant_override("margin_top", 18)
	add_theme_constant_override("margin_bottom", 18)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	add_child(v)

	v.add_child(SettingsWidgets.header("진행 데이터"))
	_data_status_label = Label.new()
	_data_status_label.text = _data_status_text()
	_data_status_label.add_theme_font_size_override("font_size", 13)
	_data_status_label.add_theme_color_override("font_color", Color(0.62, 0.72, 0.85))
	_data_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_data_status_label)

	var note := Label.new()
	note.text = "엔딩·도감·이어하기·완주 기록 등 진행 데이터를 처음 상태로 되돌립니다. 키 설정·볼륨·화면·접근성 설정은 유지돼요."
	note.add_theme_font_size_override("font_size", 13)
	note.add_theme_color_override("font_color", Color(0.62, 0.72, 0.85))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(note)

	_data_reset_btn = Button.new()
	_data_reset_btn.text = DATA_RESET_LABEL
	_data_reset_btn.custom_minimum_size = Vector2(300, 40)
	_data_reset_btn.add_theme_font_size_override("font_size", 14)
	_data_reset_btn.pressed.connect(_on_data_reset_pressed)
	v.add_child(_data_reset_btn)

	var warn := Label.new()
	warn.text = "되돌릴 수 없어요. 초기화하면 타이틀 화면으로 돌아갑니다."
	warn.add_theme_font_size_override("font_size", 12)
	warn.add_theme_color_override("font_color", Color(0.95, 0.78, 0.5))
	warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(warn)

# 유저용 현황 요약. 디버그 현황(_meta_status_text)과 달리 라이벌 기억 등 숨김 시스템은 노출하지 않는다.
func _data_status_text() -> String:
	return "완주 %d회 · 엔딩 %d/9 · 도감 %d종 · 이어하기 %s" % [
		GameState.playthrough_count, GameState.endings_seen.size(), GameState.seen_enemies.size(),
		"있음" if GameState.has_run() else "없음"]

func refresh_status() -> void:
	if _data_status_label != null and is_instance_valid(_data_status_label):
		_data_status_label.text = _data_status_text()

func _process(delta: float) -> void:
	# 데이터 초기화 2단 확인: 제한 시간이 지나면 무장 해제(문구 원복).
	if _data_reset_arm_t > 0.0:
		_data_reset_arm_t -= delta
		if _data_reset_arm_t <= 0.0:
			disarm_reset()

func _on_data_reset_pressed() -> void:
	if _data_reset_arm_t <= 0.0:
		# 1단계: 무장. 확인 문구로 바꾸고 제한 시간 시작(시간이 지나면 _process가 원복).
		_data_reset_arm_t = DATA_RESET_ARM_WINDOW
		_data_reset_btn.text = DATA_RESET_CONFIRM_LABEL
		_data_reset_btn.add_theme_color_override("font_color", Color(0.95, 0.45, 0.4))
		return
	_data_reset_arm_t = 0.0
	# 진행 데이터만 초기화: run.cfg(이어하기)·palimpsest.cfg(재진입) 삭제 + 영속 메타를 메모리에서
	# 기본값으로 되돌린 뒤 save_settings로 덮어쓴다(settings.cfg의 키·볼륨·화면 값은 그대로 재기록).
	GameState.clear_run()
	remove_user_file("palimpsest.cfg")
	GameState.reset_meta_memory()
	GameState.save_settings()
	# 타이틀로 복귀: 런 도중 초기화해도 다음 RouteMap 자동저장이 run.cfg를 되살리는 누수를 막고,
	# 타이틀의 이어하기 버튼 표시도 새 상태로 갱신된다.
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred(SceneRouter.TITLE)

func disarm_reset() -> void:
	_data_reset_arm_t = 0.0
	if _data_reset_btn != null and is_instance_valid(_data_reset_btn):
		_data_reset_btn.text = DATA_RESET_LABEL
		_data_reset_btn.remove_theme_color_override("font_color")

static func remove_user_file(fname: String) -> void:
	var d := DirAccess.open("user://")
	if d != null and d.file_exists(fname):
		d.remove(fname)
