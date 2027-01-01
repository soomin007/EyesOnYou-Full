extends Control

# 결말 화면. 결말마다 다른 그림(EndingArt)이 화면을 채우고, 말은 영화 자막처럼 아래 가운데에 한 줄씩 뜬다.
# 말이 모두 끝나면 이번 임무의 기록이 그 아래 드러난다.

const LINE_BLOCK: float = 0.765          # 자막이 앉는 높이. 화면 높이에 대한 비율이다

var _page: Control = null
var _speaker: Control = null             # 말하는 이가 VEIL 일 때만 보이는 얼굴과 이름
var _head: Control = null                # 결말의 이름. 말이 다 끝난 뒤에 보인다
var _art: EndingArt = null
var _first: FirstWords = null            # 잔류의 끝에서 다시 나오는, 임무를 처음 받을 때의 화면
var _record: Control = null              # 이번 임무의 기록
var _hold: Control = null                # 크레딧으로 가는 안내
var text_label: Label = null
var choice_box: HBoxContainer = null

const TYPE_INTERVAL: float = 0.045

const HOLD_TO_QUIT_DURATION: float = 3.0

var ending_id: String = ""
var lines: Array = []
var line_idx: int = 0
var revealed: int = 0
var t: float = 0.0
var typing_done: bool = false
var waiting_choice: bool = false
var sequence_complete: bool = false
var silent_timer: float = 0.0
var hold_progress: float = 0.0
var hold_hint: UiHint = null
var hold_progress_bar: ColorRect = null
# 입력 락아웃, 진입 후 1초 동안 ui_skip/jump 입력 무시. 점프 연타 사고 방지.
var input_lockout_t: float = GameState.INPUT_LOCKOUT_DURATION
# 안전판, _process가 어떤 이유로든 typing을 시작 못 하면 2초 후 첫 줄을 강제 표시.
# (사용자 보고: "결말 C 제목만 나오고 그 아래 비어있음" 추적용 fallback.)
var stall_watchdog_t: float = 0.0
# 씬 전환 이중 발화 가드, ESC 연타/홀드 완료가 같은 프레임에 겹쳐도 전환은 1회만.
var _leaving: bool = false

# 씬 전환은 deferred, 입력 콜백 안 동기 전환은 크래시 경로(2026-08-20 크레딧 사건과 동형).
func _goto_credits() -> void:
	if _leaving:
		return
	_leaving = true
	if ending_id == EndingResolver.ENDING_SWAP and not EndingBook.back and not GameState.debug_preview_run:
		SceneRouter.go(get_tree(), SceneRouter.STAGE)      # 마지막 케이블을 다시 끊을 수 있는 자리로 돌아간다
		return
	SceneRouter.go(get_tree(), SceneRouter.TITLE if EndingBook.back else SceneRouter.CREDITS)

func _ready() -> void:
	# 안전망: 이전 scene에서 paused가 carry되어 Ending이 freeze되는 패턴 차단.
	get_tree().paused = false
	# 드라이브의 처리와 시설을 누가 쥐었는지로 여덟이 갈리고, 숨은 기록실을 본 결말이 하나 더 있다.
	ending_id = EndingResolver.resolve(GameState.disposal_choice, GameState.truth_seen, GameState.facility_kept())
	var swapped: bool = GameState.swapped
	GameState.swapped = false
	if swapped:
		ending_id = EndingResolver.ENDING_SWAP
		GameState.note_swap(ending_id)
	else:
		# 런 완주 1회 처리, 본 엔딩 기록(엔딩 모으기/리플레이 토대) + 완주 카운트 + 진행 저장(run.cfg) 삭제.
		GameState.record_ending(ending_id)
	# 맵별 소요 실측, 페이싱 진단용 콘솔 기록(웹 콘솔에서도 회수 가능).
	print("[RUN] 총 %s · 맵별 소요: %s" % [GameState.run_time_text(), " / ".join(GameState.stage_time_log)])
	# 파일로도 누적(2026-08-18), 세션 밖 도구(봇 캘리브레이션, 페이싱 밴드 검증)가 읽는다.
	# 데스크톱 한정 유효(웹 user://는 브라우저 저장소).
	var run_line: String = "[RUN] %s | ending=%s | total=%s | hits=%d kills=%d score=%d deaths=%d | maps: %s\n" % [
		Time.get_datetime_string_from_system(), ending_id, GameState.run_time_text(),
		GameState.hits_taken, GameState.kills_total, GameState.score, GameState.death_count,
		" / ".join(GameState.stage_time_log)]
	# 디버그 파생 런(연습장 실런, 엔딩 미리보기)도 실완주 실측에 섞지 않는다(감사 A-9).
	if not GameState.persist_blocked and not GameState.is_side_trip() and not swapped:
		var fa: FileAccess = FileAccess.open("user://run_history.log", FileAccess.READ_WRITE)
		if fa == null:
			fa = FileAccess.open("user://run_history.log", FileAccess.WRITE)
		if fa != null:
			fa.seek_end(0)
			fa.store_string(run_line)
			fa.close()
	# ??? 방 방문(hidden_visit_count > 0) 또는 ARCTURUS 아카이브 읽음(visited_arcturus) 시
	# 라이브 lore 라인을 보여주고, 미방문 시엔 짧고 호기심 hint 라인.
	var explored_lore: bool = GameState.hidden_visit_count > 0 or GameState.visited_arcturus
	_take(EndingResolver.get_ending_lines(ending_id, explored_lore))
	if lines.is_empty():
		push_warning("[Ending] lines is EMPTY for ending_id='%s' · fallback line 표시" % ending_id)
		# 안전판, 빈 결말이면 최소한 마무리 한 줄 보여주기.
		_take([{"speaker": "VEIL", "text": "임무 종료. 수고하셨습니다, 요원.", "delay": 3.0}])
	_art = EndingArt.new(ending_id)
	add_child(_art)
	# 진실 엔딩, 정적과 노이즈 분위기(구 결말 D 연출 재사용). "다 알고도" 톤에 맞음.
	if ending_id == EndingResolver.ENDING_TRUTH:
		_setup_ending_d_atmosphere()
	GameState.input_kind_changed.connect(_on_input_kind_changed)
	_layout()
	get_viewport().size_changed.connect(_layout)
	# 엔딩별 BGM, 9엔딩을 ending_a~d 4트랙으로 매핑(BgmPlayer는 4트랙뿐).
	BgmPlayer.play("ending_" + EndingResolver.get_ending_bgm_letter(ending_id))
	_start_line()

# 말은 받을 때 바로 옮겨 적는다. 드러낼 글자의 수를 이 글의 길이로 세므로, 원문을 들고 있으면 번역이 더 긴 말에서 문장이 중간에 끊긴다.
func _take(raw: Array) -> void:
	lines = []
	for r in raw:
		var one: Dictionary = (r as Dictionary).duplicate()
		one["text"] = Loc.t(str(one.get("text", "")))
		lines.append(one)

func _hold_hint_text() -> String:
	if EndingBook.back:
		return GameState.hint("SPACE : 3초 누르면 엔딩 기록", "A : 3초 누르면 엔딩 기록")
	if ending_id == EndingResolver.ENDING_SWAP:
		return GameState.hint("SPACE : 3초 누르면 마지막 장면부터 다시", "A : 3초 누르면 마지막 장면부터 다시")
	return GameState.hint("SPACE : 3초 누르면 크레딧", "A : 3초 누르면 크레딧")

func _on_input_kind_changed(_kind: String) -> void:
	if hold_hint != null:
		hold_hint.text = _hold_hint_text()

func _layout() -> void:
	if not is_inside_tree():
		return
	var view: Vector2 = get_viewport().get_visible_rect().size
	if view.x < 8.0:
		return
	if _page != null:
		remove_child(_page)
		_page.queue_free()
	_page = Control.new()
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	var tight: bool = view.y < 600.0
	var m: float = 64.0 if not tight else 30.0
	var quiet: bool = ending_id == EndingResolver.ENDING_TRUTH

	var head: VBoxContainer = UiKit.column(UiKit.S1)
	head.position = Vector2(m, 44.0 if not tight else 20.0)
	# 전에는 첫 줄부터 이 자리에 MISSION COMPLETE 와 결말의 이름이 크게 떠 있었다. 어떻게 끝나는지를 이야기보다 먼저 알려 주는 셈이라
	# 말이 다 끝난 뒤에 이름만 보인다(2027-01-01).
	head.add_child(UiKit.label(Loc.t("엔딩  %s") % Loc.t(EndingResolver.get_ending_title(ending_id)), UiKit.LOUD if not tight else UiKit.SAID, UiKit.SOFT if quiet else UiKit.TEXT, UiKit.SAY))
	# 처음 본 결말에서는 몇 개 가운데 하나인지 알리지 않는다. 그 사람에게는 그것이 진짜 결말이다. 둘째부터 센다(docs/design/new_spine.md 8절).
	var seen: int = EndingResolver.counted(GameState.endings_seen)
	if seen > 1 and not GameState.debug_preview_run and ending_id != EndingResolver.ENDING_SWAP:
		head.add_child(UiKit.label("%d / %d" % [seen, EndingBook.ORDER.size()], UiKit.SAID if not tight else UiKit.BODY, UiKit.SOFT, UiKit.SAY))
	_page.add_child(head)
	UiKit.fit(head.get_child(0) as Control, view.x * 0.5)
	head.visible = sequence_complete
	_head = head

	# 자막. 줄 전체의 자리를 먼저 잡고 글자만 드러내므로 가운데 정렬이 흔들리지 않는다.
	var talk := HBoxContainer.new()
	talk.add_theme_constant_override("separation", UiKit.S3)
	talk.alignment = BoxContainer.ALIGNMENT_CENTER
	talk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	talk.position = Vector2(m, view.y * LINE_BLOCK - 32.0)
	talk.size = Vector2(view.x - m * 2.0, 64.0)
	_page.add_child(talk)
	var who: HBoxContainer = UiKit.row(UiKit.S3)
	var old: bool = ending_id == EndingResolver.ENDING_SWAP
	who.add_child(UiKit.face("veil", 64.0 if not tight else 48.0))
	who.add_child(UiKit.label("VEIL", UiKit.SAID if not tight else UiKit.BODY, UiKit.RIVAL if old else UiKit.VEIL, UiKit.PRIOR if old else UiKit.SAY))
	if old:
		(who.get_child(0) as VeilFace).take()
	talk.add_child(who)
	_speaker = who
	text_label = UiKit.label("", UiKit.HEAD if not tight else UiKit.BODY, UiKit.TEXT)
	text_label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	text_label.add_theme_constant_override("line_spacing", 4)
	talk.add_child(text_label)

	choice_box = UiKit.row(UiKit.S4)
	choice_box.alignment = BoxContainer.ALIGNMENT_CENTER
	choice_box.position = Vector2(m, view.y * LINE_BLOCK + 44.0)
	choice_box.size = Vector2(view.x - m * 2.0, UiKit.touch())
	_page.add_child(choice_box)

	# 폰은 오른쪽 아래에 단추가 앉으므로 기록을 그만큼 좁힌다.
	var room: float = view.x - m * 2.0 - (152.0 if OrientationGuard.is_touch_device() else 0.0)
	_record = _build_record(tight, room)
	_record.position = Vector2(m, view.y * LINE_BLOCK + (50.0 if not tight else 36.0))
	_page.add_child(_record)
	UiKit.fit(_record.get_child(0) as Control, room)   # 이름이 긴 말에서 한 줄을 넘으면 글자를 줄인다
	_hold = _build_hold_hint(tight)
	_hold.position = Vector2(view.x - m - _hold.custom_minimum_size.x, view.y - (58.0 if not tight else 34.0) - (0.0 if not OrientationGuard.is_touch_device() else 20.0))
	_page.add_child(_hold)
	_record.visible = sequence_complete and GameState.run_play_secs > 0.0 and not old      # 본 결말을 다시 볼 때는 적을 기록이 없다
	_hold.visible = sequence_complete
	if line_idx < lines.size() or sequence_complete:
		_put_line(lines[mini(line_idx, lines.size() - 1)] if lines.size() > 0 else {}, revealed)
	if waiting_choice:
		_fill_choices()

# 이번 임무의 기록. 이름은 흐리게, 값은 밝게 적고 항목 사이는 빈칸으로만 나눈다.
func _build_record(tight: bool, width: float) -> Control:
	var fs: int = UiKit.read_size(tight)
	var box: VBoxContainer = UiKit.column(UiKit.S2 if not tight else UiKit.S1)
	box.custom_minimum_size.x = width
	var facts: HBoxContainer = UiKit.row(UiKit.S6 if not tight else UiKit.S4)
	facts.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(facts)
	var items: Array = [["처리", EndingResolver.disposal_label(GameState.disposal_choice)], ["사망", str(GameState.death_count)], ["점수", str(GameState.score)]]
	if not GameState.held.is_empty():
		items.push_front(["맡긴 장치", ""])
	items.push_front(["난이도", Loc.t(Difficulty.NAMES[GameState.level])])
	if GameState.best_score > GameState.score:
		items.append(["최고 점수", str(GameState.best_score)])
	if GameState.truth_seen:
		items.append(["진실", ""])
	items.append_array([["걸린 시간", GameState.run_time_text()], ["맞은 횟수", str(GameState.hits_taken)], ["처치", str(GameState.kills_total)]])
	for e in items:
		var pair: HBoxContainer = UiKit.row(UiKit.S2)
		pair.add_child(UiKit.label(str(e[0]), fs, UiKit.SOFT))
		if str(e[0]) == "맡긴 장치":
			pair.add_child(UiMark.devices(15.0 if not tight else 12.0, UiKit.TEXT))
		elif str(e[0]) == "진실":
			pair.add_child(UiMark.of("dot", 14.0 if not tight else 11.0, UiKit.VEIL))
		else:
			pair.add_child(UiKit.label(str(e[1]), fs, UiKit.TEXT, 1))
		facts.add_child(pair)
	# 런 정산(2026-08-15 사용자 제안), 시간, 피격, 처치, 스킬을 결말과 함께 남긴다.
	var names: Array = []
	for sid in GameState.skills:
		if SkillTreeData.BASELINE.has(str(sid)):
			continue
		var tier: int = int(GameState.skills[sid])
		var sk: Dictionary = SkillSystem.find_by_id(str(sid), tier)
		var nm: String = Loc.t(str(sk.get("name", sid)))
		names.append(nm + (" T%d" % tier if tier > 1 else ""))
	var gear: HBoxContainer = UiKit.row(UiKit.S2)
	gear.alignment = BoxContainer.ALIGNMENT_CENTER
	var cap: Label = UiKit.label("익힌 스킬", fs, UiKit.SOFT)
	cap.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	gear.add_child(cap)
	var body: String = Loc.row(names) if names.size() > 0 else Loc.t("없음")
	# 이름표의 폭은 언어마다 다르므로 재서 뺀다.
	var most: float = width - UiKit.font(0).get_string_size(Loc.t(cap.text), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x - float(UiKit.S4)
	var wide: bool = UiKit.font(0).get_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > most
	if wide:
		# 두 줄로 나뉠 때 이름과 단계가 갈라지지 않게 쉼표 뒤에서만 끊는다.
		body = body.replace(", ", "|").replace(" ", char(0xA0)).replace("|", ", ")
	gear.add_child(UiKit.para(body, fs, UiKit.TEXT, most) if wide else UiKit.label(body, fs, UiKit.TEXT))
	box.add_child(gear)
	return box

func _build_hold_hint(tight: bool) -> Control:
	# 우측 하단 안내, 시퀀스 완료 후에만 표시. SPACE를 3초간 누르고 있어야 크레딧으로 이동.
	var box := Control.new()
	box.custom_minimum_size = Vector2(260.0, 40.0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold_hint = null
	hold_progress_bar = null
	if OrientationGuard.is_touch_device():
		# 폰은 화면 어디를 눌러도 넘어간다. 눌러야 할 자리가 보이도록 단추 모양만 둔다.
		var b: Button = UiKit.button("크레딧" if not EndingBook.back else "엔딩 기록", UiKit.NORMAL, UiKit.BODY, 132.0)
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.position = Vector2(260.0 - 132.0, -26.0)
		box.add_child(b)
		return box
	hold_hint = UiHint.of(_hold_hint_text(), 1.0, UiKit.NOTE if tight else UiKit.BODY)
	hold_hint.size = Vector2(260.0, 28.0)
	box.add_child(hold_hint)
	var rail := ColorRect.new()
	rail.color = UiKit.EDGE
	rail.position = Vector2(0.0, 34.0)
	rail.size = Vector2(260.0, 4.0)
	box.add_child(rail)
	hold_progress_bar = ColorRect.new()
	hold_progress_bar.color = UiKit.VEIL
	hold_progress_bar.size = Vector2(0.0, 4.0)
	rail.add_child(hold_progress_bar)
	return box

func _setup_ending_d_atmosphere() -> void:
	# 진실 엔딩 분위기, 잔잔한 정적 노이즈. 점마다 다른 값이라 화면 전체 밝기는 흔들리지 않는다
	# (사용자 보고 2026-06-25: 번쩍거림 → 전면 밝기 트윈 대신 점 단위 노이즈 셰이더).
	var noise := ColorRect.new()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/static_noise.gdshader")
	noise.material = mat
	noise.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	noise.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(noise)

# 자막 한 줄을 놓는다. shown 은 드러난 글자 수다.
func _put_line(line: Dictionary, shown: int) -> void:
	if text_label == null:
		return
	var full: String = str(line.get("text", ""))
	var veil: bool = str(line.get("speaker", "")) == "VEIL"
	if veil and _first != null:
		_speaker.visible = false
		text_label.text = ""
		_first.put(full, shown)
		return
	# 처음의 그림에서는 요원이 가운데에서 조금 오른쪽에 서 있으므로 지문을 왼쪽에 붙인다
	(text_label.get_parent() as HBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER if _first == null else BoxContainer.ALIGNMENT_BEGIN
	_speaker.visible = veil and full != ""
	var old: bool = ending_id == EndingResolver.ENDING_SWAP
	var ink: int = (UiKit.PRIOR if old else UiKit.SAY) if veil else 0
	var fs: int = text_label.get_theme_font_size("font_size")
	var room: float = _page.size.x - (128.0 if fs >= UiKit.HEAD else 60.0) - (_speaker.get_combined_minimum_size().x + float(UiKit.S3) if veil else 0.0)
	text_label.text = UiKit.by_sentence(full, fs, room - 2.0, ink)      # 말이 긴 언어에서는 두 줄이 된다
	text_label.visible_characters = clampi(shown, 0, full.length())
	# VEIL 은 시안이 도는 밝은 글자, 지문은 한 톤 낮은 글자로 적는다.
	text_label.add_theme_font_override("font", UiKit.font(ink))
	text_label.add_theme_color_override("font_color", UiKit.TEXT.lerp(UiKit.RIVAL if old else UiKit.VEIL, 0.30) if veil else UiKit.TEXT.lerp(UiKit.SOFT, 0.45))

func _start_line() -> void:
	# 매 새 라인마다 watchdog reset, 첫 라인뿐 아니라 followup, 이후 라인 모두 보호.
	stall_watchdog_t = 0.0
	if line_idx >= lines.size():
		_on_sequence_done()
		return
	var line: Dictionary = lines[line_idx]
	revealed = 0
	t = 0.0
	typing_done = false
	silent_timer = 0.0
	if line.has("first"):
		_open_first()
		_first.rise()
	if line.has("art"):
		_art.go(float(line["art"]))
	if line.get("silent", false):
		_put_line({}, 0)
		typing_done = true
		return
	_put_line(line, 0)

# 임무를 처음 받을 때의 화면을 지금 그림 위에 얹는다
func _open_first() -> void:
	if _first != null:
		return
	_first = FirstWords.new()
	add_child(_first)
	move_child(_first, _art.get_index() + 1)

func _process(delta: float) -> void:
	if input_lockout_t > 0.0:
		input_lockout_t -= delta
	# Stall watchdog, typing이 시작되지 않으면 짧은 시간 후 강제 표시.
	# 매 _start_line에서 reset되므로 모든 라인에 대해 보호 작동.
	if not sequence_complete and not waiting_choice and lines.size() > 0 and revealed == 0 and not typing_done:
		stall_watchdog_t += delta
		if stall_watchdog_t > 0.6:
			push_warning("[Ending] stall watchdog 발동 line_idx=%d/%d" % [line_idx, lines.size()])
			var line: Dictionary = lines[line_idx] if line_idx < lines.size() else {}
			revealed = str(line.get("text", "")).length()
			_put_line(line, revealed)
			typing_done = true
			silent_timer = 0.0
			# 한 라인만 보호 (stall이 잡힌 라인). 다음 _start_line이 다시 0으로 reset.
			stall_watchdog_t = -999.0
	# 시퀀스 완료 후엔 SPACE 누른 시간 누적 → 3초 채우면 타이틀로.
	if sequence_complete:
		if Input.is_action_pressed("jump") or Input.is_action_pressed("ui_skip"):
			hold_progress += delta
			if hold_progress_bar != null:
				hold_progress_bar.size.x = 260.0 * clamp(hold_progress / HOLD_TO_QUIT_DURATION, 0.0, 1.0)
			if hold_progress >= HOLD_TO_QUIT_DURATION:
				# 결말 → 크레딧. 크레딧 종료 시 GameState.reset() 후 타이틀로.
				_goto_credits()
				return
		else:
			hold_progress = max(0.0, hold_progress - delta * 1.5)  # 손 떼면 빠르게 줄어듦
			if hold_progress_bar != null:
				hold_progress_bar.size.x = 260.0 * clamp(hold_progress / HOLD_TO_QUIT_DURATION, 0.0, 1.0)
		return
	if line_idx >= lines.size():
		return
	var line: Dictionary = lines[line_idx]
	if line.get("silent", false):
		silent_timer += delta
		if silent_timer >= float(line.get("delay", 0.0)):
			line_idx += 1
			_start_line()
		return
	if not typing_done:
		t += delta
		if t >= TYPE_INTERVAL + SayPace.rest(str(line.get("text", "")), revealed, TYPE_INTERVAL):
			t = 0.0
			revealed += Loc.pace()
			var full: String = str(line.get("text", ""))
			if revealed >= full.length():
				revealed = full.length()
				typing_done = true
				silent_timer = 0.0
			_put_line(line, revealed)
		return
	if line.get("choice", false):
		# choice 라인은 사용자가 선택할 때까지 진행 멈춤, silent_timer로 자동 line_idx
		# 진행되어 _on_sequence_done이 먼저 호출되던 버그(사용자 보고: choice 누른 뒤
		# followup 안 나옴) 차단.
		if not waiting_choice:
			_show_choice()
		return
	silent_timer += delta
	if silent_timer >= float(line.get("delay", 1.5)):
		line_idx += 1
		_start_line()

func _show_choice() -> void:
	waiting_choice = true
	_fill_choices()

func _fill_choices() -> void:
	for c in choice_box.get_children():
		c.queue_free()
	var b1: Button = UiKit.button("있어요", UiKit.NORMAL, UiKit.BODY, 150.0)
	b1.pressed.connect(_pick_choice.bind(true))
	choice_box.add_child(b1)
	var b2: Button = UiKit.button("없어요", UiKit.NORMAL, UiKit.BODY, 150.0)
	b2.pressed.connect(_pick_choice.bind(false))
	choice_box.add_child(b2)
	UiKit.ring_focus([b1, b2], false)
	GameState.arm_focus_with_delay(self, b1)

func _pick_choice(asked: bool) -> void:
	waiting_choice = false
	# 이전 choice 버튼 명시 정리, 잔재 노드가 layout에 영향 주는 일 차단.
	for c in choice_box.get_children():
		c.queue_free()
	var explored_lore: bool = GameState.hidden_visit_count > 0 or GameState.visited_arcturus
	_take(EndingResolver.get_ending_c_followup(asked, explored_lore))
	line_idx = 0
	# typing 상태 변수 다시 정렬, _start_line이 처리하지만 명시.
	revealed = 0
	t = 0.0
	typing_done = false
	silent_timer = 0.0
	stall_watchdog_t = 0.0
	# 안전판, 어떤 경로로든 sequence_complete=true가 됐으면 다시 풀어줘야
	# _process의 typing 분기가 동작함 (이전 버그: hold_to_quit 분기로만 감).
	sequence_complete = false
	_head.visible = false
	_record.visible = false
	_hold.visible = false
	_start_line()

func _on_sequence_done() -> void:
	sequence_complete = true
	if lines.any(func(l: Dictionary) -> bool: return l.has("first")):
		_open_first()
		_first.settle()
	# 건너뛰어 끝냈으면 마지막 줄을 남긴다.
	if lines.size() > 0:
		var last: Dictionary = lines[lines.size() - 1]
		revealed = str(last.get("text", "")).length()
		_put_line(last, revealed)
	for l in lines:
		if (l as Dictionary).has("art"):
			_art.go(float(l["art"]))          # 건너뛴 사람에게도 그림은 끝까지 나아간다
	for c in [_head, _record, _hold] if GameState.run_play_secs > 0.0 and ending_id != EndingResolver.ENDING_SWAP else [_head, _hold]:
		(c as Control).visible = true
		(c as Control).modulate.a = 0.0
		(c as Control).create_tween().tween_property(c, "modulate:a", 1.0, 0.6)

# 모바일: 화면 탭이 UI Control에 먹히기 전에 받으려 _unhandled_input 대신 _input을 쓴다.
# 선택지(있어요/없어요) 버튼은 waiting_choice에서 return하므로 버튼 gui_input으로 정상 전달된다.
func _input(event: InputEvent) -> void:
	# ESC는 최우선, 결말 연출을 건너뛴다(입력 락아웃 무관). 선택지(있어요/없어요)는
	# 서사 분기라 ESC로 건너뛰지 않는다(그 경우 버튼으로만 진행).
	if event.is_action_pressed("ui_cancel") and not waiting_choice:
		get_viewport().set_input_as_handled()
		if sequence_complete:
			_goto_credits()  # 종료 프롬프트 → 바로 크레딧
		else:
			line_idx = lines.size()   # 내러티브 즉시 종료
			_on_sequence_done()       # 종료 프롬프트 노출
		return
	if waiting_choice:
		return
	# 시퀀스 완료 후엔 SPACE 단발은 무시, 길게 누르기로만 타이틀 이동 (process에서 처리).
	if sequence_complete:
		# 폰: '길게 눌러 종료'를 탭으로 대체, hold를 채워 다음 _process에서 크레딧으로 넘어간다.
		if OrientationGuard.is_tap(event):
			hold_progress = HOLD_TO_QUIT_DURATION
		return
	if input_lockout_t > 0.0:
		# 진입 직후 1초 동안 입력 무시, 점프 연타 사고 방지.
		return
	if event.is_action_pressed("ui_skip") or event.is_action_pressed("jump") or OrientationGuard.is_tap(event):
		# 한 줄 즉시 완성
		if line_idx < lines.size():
			var line: Dictionary = lines[line_idx]
			if line.get("silent", false):
				return  # 정적은 스킵 불가 (의도된 연출)
			if not typing_done:
				revealed = str(line.get("text", "")).length()
				_put_line(line, revealed)
				typing_done = true
				silent_timer = 0.0
			else:
				silent_timer = 999.0
