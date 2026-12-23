class_name SettingsDataTab
extends MarginContainer

# 데이터 탭(모든 유저 노출) · 진행 데이터 초기화. 디버그 탭에만 있던 초기화를 일반 유저용으로
# 꺼낸 것(사용자 2026-08-14). 파괴적 동작이라 디버그와 달리 2단 확인: 한 번 누르면 확인 문구로
# 바뀌고, 제한 시간 안에 한 번 더 눌러야 실행. 키 바인드·볼륨·화면·접근성 설정은 유지한다.

var _facts: Array = []   # 완주, 엔딩, 도감, 이어하기의 값 라벨
var _data_reset_btn: Button = null
var _data_reset_arm_t: float = 0.0
const DATA_RESET_ARM_WINDOW: float = 4.0
const DATA_RESET_LABEL: String = "진행 기록 지우기"
const DATA_RESET_CONFIRM_LABEL: String = "정말 지울까요? 한 번 더 누르면 지워집니다."

func _init() -> void:
	name = "Data"
	var v := SettingsWidgets.tab_body(self, UiKit.S4)

	v.add_child(SettingsWidgets.header("진행 기록"))
	var box: VBoxContainer = SettingsWidgets.column(UiKit.S2)
	v.add_child(box)
	for word in ["완주", "결말", "도감", "이어하기"]:
		_facts.append(SettingsWidgets.fact(box, word))
	refresh_status()
	v.add_child(SettingsWidgets.divider())

	v.add_child(SettingsWidgets.note("완주 횟수와 결말, 도감, 이어하기 기록을 모두 지웁니다. 조작법과 화면, 소리, 접근성 설정은 그대로 둡니다."))

	_data_reset_btn = SettingsWidgets.button(DATA_RESET_LABEL, UiKit.RISKY)
	_data_reset_btn.pressed.connect(_on_data_reset_pressed)
	v.add_child(_data_reset_btn)

	v.add_child(SettingsWidgets.warn("지운 기록은 되살릴 수 없습니다. 지운 뒤에는 메인 메뉴로 돌아갑니다."))

# 유저용 현황 요약. 디버그 현황(_meta_status_text)과 달리 라이벌 기억 등 숨김 시스템은 노출하지 않는다.
func refresh_status() -> void:
	var now: Array = [Loc.t("%d회") % GameState.playthrough_count, "%d/9" % GameState.endings_seen.size(),
		Loc.t("%d종") % GameState.seen_enemies.size(), "기록 있음" if GameState.has_run() else "기록 없음"]
	for k in _facts.size():
		(_facts[k] as Label).text = str(now[k])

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
		return
	_data_reset_arm_t = 0.0
	# 진행 데이터만 초기화: run.cfg(이어하기)·palimpsest.cfg(재진입) 삭제 + 영속 메타를 메모리에서
	# 기본값으로 되돌린 뒤 save_settings로 덮어쓴다(settings.cfg의 키·볼륨·화면 값은 그대로 재기록).
	GameState.forget_run()
	PalimpsestStore.forget()
	SettingsStore.forget()   # 여벌에 지운 기록이 남지 않게. 설정값은 바로 아래에서 다시 적는다
	remove_user_file("playstyle.cfg")
	GameState.reset_meta_memory()
	GameState.save_settings()
	# 타이틀로 복귀: 런 도중 초기화해도 다음 RouteMap 자동저장이 run.cfg를 되살리는 누수를 막고,
	# 타이틀의 이어하기 버튼 표시도 새 상태로 갱신된다.
	SceneRouter.go(get_tree(), SceneRouter.TITLE)

func disarm_reset() -> void:
	_data_reset_arm_t = 0.0
	if _data_reset_btn != null and is_instance_valid(_data_reset_btn):
		_data_reset_btn.text = DATA_RESET_LABEL

static func remove_user_file(fname: String) -> void:
	if not GameState.persist_blocked:
		SaveFile.erase("user://" + fname)
