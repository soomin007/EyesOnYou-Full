extends Node

# UI 화면과 캐릭터 결정적 촬영 하니스(2026-12-22 신설) · tools/MapShots.gd 의 짝.
# 타이틀, 노드맵, 브리핑, 레벨업, 스킬 트리, 설정, 사망, 엔딩, 크레딧, 튜토리얼, 코어 터널,
# 잠금 컷씬, 일시정지, 전투 장면, 적과 요원 확대 줄 세우기를 같은 조건으로 찍는다. 14-1 최종 보스전은 tools/final_play.py 로 찍는다.
# film_ 로 시작하는 것은 움직임을 여러 장 이어 붙인 띠다. 걸음, 대시, 사격, 쓰러짐이 실제 게임에서 어떻게 이어지는지 본다.
#
# 실행: python tools/map_shots.py run <출력 폴더> --scene ui [--only title,routemap]
# 환경 변수는 MapShots 와 같다(SHOT_OUT, SHOT_ONLY, SHOT_SHARD). SHOT_LIST=1 이면 이름만 찍고 끝낸다.

const SEED: int = 20261222
const STAGE_SCENE: String = "res://scenes/stage.tscn"

const JOBS: Array = [
	"title", "title_menu", "title_continue", "title_level", "title_level_rookie", "title_level_story", "title_level_veteran", "title_level_shut", "title_level_legend", "title_opened", "title_gold", "title_doors", "title_doors_again", "title_confirm", "title_language",
	"routemap_first", "routemap", "routemap_s2", "routemap_held", "routemap_act2", "routemap_outage", "routemap_act3", "routemap_lab", "routemap_act4",
	"routemap_lure", "routemap_act5", "routemap_exit", "routemap_names", "briefing_first", "briefing_last", "briefing_talk", "briefing_act2", "briefing_act3",
	"briefing_act4", "briefing_act5", "levelup", "levelup_first", "levelup_long", "levelup_overflow", "levelup_all", "skilltree",
	"skilltree_new", "skilltree_full", "skilltree_base", "wait_room", "wait_stall", "wait_lesson", "settings", "settings_av", "settings_access", "settings_data", "settings_credits",
	"settings_debug", "settings_debug_low", "settings_capture", "death", "death_over", "death_boss", "death_many", "death_rookie", "death_legend", "ending",
	"ending_extract_hi", "ending_extract_lo", "ending_destroy_hi", "ending_destroy_lo", "ending_conceal_hi", "ending_conceal_lo",
	"ending_leave_hi", "ending_leave_lo", "ending_truth", "ending_swap", "ending_choice", "credits", "credits_late", "credits_menu", "credits_log",
	"credits_over", "reentry", "reentry_last", "reentry_few", "endingbook", "endingbook_full", "ending_again", "disposal", "disposal_destroy", "disposal_conceal", "disposal_leave",
	"disposal_hold_extract", "disposal_hold_destroy", "disposal_hold_conceal", "disposal_hold_leave", "disposal_room", "archive",
	"archive_log", "tutorial", "core_tunnel", "core_tunnel_deep", "core_tunnel_ask", "core_tunnel_grab", "core_tunnel_pull", "core_tunnel_dark", "core_tunnel_wake", "core_tunnel_seek", "core_tunnel_talk",
	"lock_cutscene", "talk_veil", "talk_rival", "talk_long", "fake_clear", "doc_paper", "doc_terminal",
	"epilogue", "mid_gate", "shiny", "secret_door", "archive_hint", "lever_prompt", "core_tag", "playground", "playground_goal",
	"orientation", "caption", "tutorial_jump", "tutorial_attack", "tutorial_levelup", "tutorial_skill", "tutorial_dash", "tutorial_done", "pause",
	"pause_late", "clear_banner", "combat", "explosion", "hud_skills", "hud_first", "hud_low", "hud_bright", "hud_dawn", "hud_boss_room",
	"subs_long", "subs_rival", "subs_arena", "alert", "alert_long", "wave", "destruct", "outage_dark", "outage_voice", "outage_marks",
	"intro_alert", "lineup_ground", "lineup_elite", "lineup_guards", "lineup_player", "boss_sentinel", "fight_alley", "fight_roof",
	"fight_server", "fight_checkpoint", "fight_datacenter", "fight_holdout", "fight_robots", "fight_sentinel",
	"enemy_icons", "lineup_marks", "film_agent", "film_enemies", "film_enemies2", "film_robots", "film_grenade", "film_shard", "hud_shards", "film_death", "film_sentinel",
	"film_faces", "tutorial_double", "tutorial_double_pad", "kit", "skillart", "skillart_survival", "film_skillart",
	"pause_settings", "pause_tree", "pause_map", "pause_level", "pause_level_legend", "death_level",
]
# 이름을 콕 짚어 부를 때만 찍는 것. style_* 는 그림체를 재는 사진(tools/style_check.py), intro_sentinel 은 보스가 깨어나는 장면 열두 장,
# turn_faces 는 옛 VEIL 과 지금의 VEIL 의 얼굴이 고개를 끝에서 끝까지 돌리는 것을 늘어놓은 것이다.
# ending_tiles 는 결말 표(EndingBook)에 놓을 작은 그림 아홉 장이다. python tools/bake/story.py tiles <이 그림> 이 게임의 파일로 만든다.
# film_sentinel_near 는 요원이 보스의 몸에 닿아 있는 네 때(떠 있을 때, 김을 뿜을 때, 내리찍고 선 때, 바닥에서 터지기 전)를 석 장씩 찍는다.
# shot_look 은 적의 탄이 뒤의 그림에서 갈라져 보이는지, cable_glow 는 케이블의 빛이 얼마나 오르내리는지 잰다.
# film_jump 는 높은 데 선 요원에게 경비가 뛰어올라 쏘는 것, 발로 뛰어 오르는 것, 줄을 쏘아 오르는 것, 로봇이 불꽃을 뿜으며 뛰는 것이다. 한 장면이 사진 한 장이다.
# film_jab 은 요원이 붙은 적을 개머리로 치는 것이다.
# film_strike 는 붙은 요원을 경비, 떼, 조준병이 총을 들어 치는 것과, 달려든 경비가 치는 동작으로 끝나는 것이다.
# film_parting 은 드라이브를 두고 나온 판의 마지막 골목(CutParting)이다. 걸어 나가는 동안 표시가 꺼지고 마지막 말이 뜬 채로 끊기는 것을 차례로 찍는다.
const ASKED_JOBS: Array[String] = ["style_family", "style_small", "intro_sentinel", "turn_faces", "film_sentinel_near", "ending_tiles", "film_strike", "film_jab", "film_jump", "film_drop", "shot_look", "cable_glow", "film_parting", "film_ending_leave", "film_parting_lo"]

var _out: String = "user://ui_shots"
var _out_of_page: Array = []      # 화면 밖으로 나간 판. [나간 거리, 자리]
var _saved: int = 0
var _watch: Node = null           # FLASH_WATCH=1 이면 한두 장만 다르게 나오는 장면을 찾는다(tools/FlashWatch.gd)

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_environment("SHOT_LIST") == "1":
		print("[SHOTS] JOBS ", ",".join(PackedStringArray(JOBS)))
		get_tree().quit()
		return
	var o: String = OS.get_environment("SHOT_OUT")
	if o != "":
		_out = o
	DirAccess.make_dir_recursive_absolute(_out)
	if OS.get_environment("SHOT_PAD") != "":       # 컨트롤러를 쥔 사람의 화면. 값은 컨트롤러의 갈래(xbox, ps, nin)
		GameState.last_input_kind = "pad"
		PadMark.told = OS.get_environment("SHOT_PAD")
	if OS.get_environment("SHOT_TOUCH") == "1":
		OrientationGuard.set("_touch_cached", 1)   # 터치 기기인 척한다. 메뉴 배율 1.4 와 글쇠 안내 숨김이 따라온다.
		load("res://scripts/Title.gd").set("as_web", true)   # 폰은 웹으로 들어온다. 첫 화면에 게임 종료와 개발용 줄이 없다
	_run.call_deferred()

func _run() -> void:
	var only: PackedStringArray = PackedStringArray()
	if OS.get_environment("SHOT_ONLY") != "":
		only = OS.get_environment("SHOT_ONLY").split(",")
	var shard: PackedStringArray = OS.get_environment("SHOT_SHARD").split("/")
	var si: int = 0
	var sn: int = 1
	if shard.size() == 2:
		si = int(shard[0])
		sn = maxi(1, int(shard[1]))
	var picked: Array = []
	for id in ASKED_JOBS:
		if only.has(id):
			picked.append(id)
	for id in JOBS:
		if only.size() == 0 or only.has(str(id)):
			picked.append(id)
	if OS.get_environment("FLASH_WATCH") == "1":
		_watch = (load("res://tools/FlashWatch.gd") as GDScript).call("attach", self, _out)
	for i in picked.size():
		if i % sn == si:
			if _watch != null:
				_watch.call("cut", str(picked[i]))
			await _job(str(picked[i]))
	print("[SHOTS] DONE saved=", _saved)
	get_tree().quit()

# 창과 버튼과 말의 창을 상태마다 한 장에 모은다. 창의 모양을 고칠 때 이것부터 본다.
func _kit(id: String) -> void:
	var n := Control.new()
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var wall := ColorRect.new()
	wall.color = Color(0.23, 0.215, 0.19)
	wall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	n.add_child(wall)
	add_child(n)
	var box: PanelContainer = UiKit.panel(30.0, 24.0)
	box.position = Vector2(40.0, 24.0)
	n.add_child(box)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 12)
	box.add_child(grid)
	var states: Array = [["normal", "보통"], ["hover", "올림"], ["focus", "고름"], ["pressed", "누름"], ["disabled", "잠김"]]
	for kind in [UiKit.NORMAL, UiKit.STRONG, UiKit.RISKY, UiKit.QUIET]:
		for e in states:
			var b: Button = UiKit.button(str(e[1]), kind, UiKit.BODY, 190.0)
			b.add_theme_stylebox_override("normal", b.get_theme_stylebox(str(e[0])))
			b.disabled = str(e[0]) == "disabled"
			grid.add_child(b)
	for e in states:
		var c: Button = UiKit.chip(str(e[1]), str(e[0]) == "disabled")
		c.custom_minimum_size.x = 190.0
		c.add_theme_stylebox_override("normal", c.get_theme_stylebox(str(e[0])))
		grid.add_child(c)
	for k in 2:
		var rule: ColorRect = UiKit.divider()
		rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(rule)
	var held: Button = UiKit.button("열린 탭", UiKit.QUIET)
	held.add_theme_stylebox_override("normal", UiKit.open_tab(UiKit.S4, UiKit.S2))
	grid.add_child(held)
	grid.add_child(UiSwitch.of("끔", false, "꺼짐", "켜짐"))
	var on: UiSwitch = UiSwitch.of("켬", true, "꺼짐", "켜짐")
	on.add_theme_stylebox_override("pressed", UiKit.row_light(true))
	grid.add_child(on)
	var side: PanelContainer = UiKit.panel(20.0, 16.0, 1.0, false)
	side.position = Vector2(40.0, 440.0)
	var v: VBoxContainer = UiKit.column(UiKit.S3)
	v.custom_minimum_size.x = 420.0
	side.add_child(v)
	v.add_child(UiSlide.of("소리", 0.0, 1.0, 0.65))
	v.add_child(UiHint.two("←/→ : 이동   ENTER : 선택   ESC : 닫기", "D-Pad/스틱 : 이동   A : 선택   B : 닫기"))
	n.add_child(side)
	var glass: PanelContainer = UiKit.screen()
	glass.position = Vector2(40.0, 600.0)
	glass.add_child(UiKit.label("시설이 글을 띄우는 화면", UiKit.BODY))
	n.add_child(glass)
	n.add_child(KeySign.of(["A", "/", "SPACE"], [], [], "", Vector2(440.0, 650.0)))
	n.add_child(KeySign.press("SPACE", "A", "jump", Vector2(600.0, 650.0)))
	var y: float = 470.0
	for e in [[UiKit.VEIL, "VEIL", false], [UiKit.RIVAL, "?", true]]:
		var p: VisorPane = VisorPane.of(e[0], 24.0, 22.0, str(e[1]), e[2])
		p.body.add_child(UiKit.label("앞에 한 명 있습니다.", UiKit.HEAD))
		p.position = Vector2(700.0, y)
		p.custom_minimum_size = Vector2(520.0, 84.0)
		n.add_child(p)
		y += 132.0
	# 자막. 위는 말을 꺼내는 순간이라 조준틀이 보이고, 아래는 그 뒤의 모습이다
	y = 372.0
	for f in [0.42, 1.0]:
		var t: TalkLine = TalkLine.of("VEIL", "앞에 한 명 있습니다.", 600.0)
		t.modulate.a = 1.0
		t._frame = f
		t.position = Vector2(740.0, y)
		n.add_child(t)
		y += 48.0
	await _frames(20)
	await _save(id)
	await _clean(n)

# 스킬 그림(SkillScene)을 단계마다 한 장에 모은다. 앞의 둘은 멈춰 있는 모습이고, film_skillart 는 한 바퀴를 열둘로 나눈 것이다.
# 어느 스킬을 필름으로 볼지는 SKILL_FILM=fire_boost:2 처럼 준다.
func _skill_art(id: String) -> void:
	var n := Control.new()
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(n)
	var grid := GridContainer.new()
	grid.position = Vector2(24.0, 8.0)
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 14)
	n.add_child(grid)
	var cells: Array = []
	if id == "film_skillart":
		var want: PackedStringArray = (OS.get_environment("SKILL_FILM") if OS.get_environment("SKILL_FILM") != "" else "fire_boost:1").split(":")
		for i in 12:
			cells.append([want[0], int(want[1]), float(i) / 12.0])
	else:
		for sid in (["fire_boost", "multishot", "explosive", "glide"] if id == "skillart" else ["dash_boost", "hp", "shield", "barrier"]):
			for t in 3:
				cells.append([sid, t + 1, -1.0])
	var acts: Array = []
	for e in cells:
		var sid: String = str(e[0])
		var fam: String = str((SkillTreeData.BASELINE.get(sid, SkillTreeData.find_line(sid)) as Dictionary).get("family", SkillTreeData.FAMILY_SURVIVAL))
		var c: SkillScene = SkillScene.of(sid, fam, int(e[1]), Vector2(344.0, 158.0))
		acts.append(c)
		grid.add_child(c)
	await _frames(40)
	for i in acts.size():
		var c: SkillScene = acts[i]
		var left: float = float(cells[i][2]) * c._long
		while left > 0.0005:
			c._tick(minf(left, 0.0125))
			left -= 0.0125
	await _frames(4)
	await _save(id)
	await _clean(n)

# ─── 공용 ───

func _fresh(stage_idx: int = 1) -> void:
	GameState.title_passed = true
	GameState.start_main_game()
	GameState.player_level = 10 if OS.get_environment("UI_CLEAN") == "1" else 99
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.current_stage = stage_idx
	# 그때까지 지나온 막 끝에서 정한 것. 지하철역에서는 맡기고 승강장에서는 끊은 판으로 두어, 눈금의 두 모습이 함께 보이게 한다.
	if stage_idx >= GameState.act_start_stage(1):
		GameState.hold(["gun", "train"], 1)
	if stage_idx >= GameState.act_start_stage(2):
		GameState.hold(["steam", "spark", "weight"], 2)
	seed(SEED)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame

# LOC_LEAK=1 이면 찍을 때마다 화면에 보이는 글을 훑어 한국어가 남은 자리를 알린다. EOY_LANG 과 함께 쓴다.
const LocLeak = preload("res://tools/LocLeak.gd")
var _leaks: Dictionary = {}

# UI_CLEAN=1 이면 위쪽의 디버그 표시를 감춘다(소개용 사진).
# UI_AUDIT=1 이면 화면마다 글의 자리와 색, 제 칸을 넘치거나 단추나 다른 글과 겹친 글, 화면 밖으로 나간 판, 초점이 닿지 못하는 단추, 그리기 수를 <폴더>/audit/<화면>.json 에 적는다.
# python tools/ui_audit.py <폴더> 가 사진과 견주어 대비를 재고, 넘친 글을 모아 보여 준다. 다른 말은 EOY_LANG=de 처럼 켠다.
func _audit(id: String) -> void:
	var said: Array = []
	var seats: Array = []
	_out_of_page.clear()
	_audit_walk(get_tree().root, said, seats)
	var now: Control = get_viewport().gui_get_focus_owner()
	var seen: Dictionary = {}
	var line: Array = [now] if now != null else []
	while not line.is_empty():
		var c: Control = line.pop_back()
		if c == null or seen.has(c):
			continue
		seen[c] = true
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			line.append(c.find_valid_focus_neighbor(side))
	var inks: Array = []
	for s in said:
		var one: Control = (s as Dictionary)["node"]
		inks.append({"node": one, "at": _seen_at(one, _ink(one)), "page": _page_of(one)})
	for k in said.size():
		var row: Dictionary = said[k]
		row["under"] = _covered(inks[k], inks.slice(k + 1), seats)
		row.erase("node")
	var lost: Array = []
	for c in seats:
		if not seen.has(c):
			lost.append("%s %s" % [str((c as Node).get_path()).get_slice("/root/", 1), (c as Button).text if c is Button else (c as Node).get_class()])
	DirAccess.make_dir_recursive_absolute(_out + "/audit")
	var f: FileAccess = FileAccess.open("%s/audit/%s.json" % [_out, id], FileAccess.WRITE)
	var draws: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	f.store_string(JSON.stringify({"draws": draws, "size": [get_viewport().get_visible_rect().size.x, get_viewport().get_visible_rect().size.y], "focus": str(now.get_path()) if now != null else "", "seats": seats.size(), "reach": seen.size(), "lost": lost, "said": said, "out": _out_of_page}))
	f.close()

func _audit_walk(n: Node, said: Array, seats: Array) -> void:
	if n is CanvasItem and not (n as CanvasItem).is_visible_in_tree():
		return
	if n is Control:
		var c: Control = n
		# 자리는 사진의 픽셀로 적는다. 폰처럼 옆에 검은 띠가 생기는 창에서는 띠의 폭을 뺀다.
		var box: Rect2 = c.get_viewport_transform() * (c.get_global_transform() * Rect2(Vector2.ZERO, c.size))
		box.position -= get_viewport().get_final_transform().origin
		var shade: float = 1.0
		var up: Node = c
		while up is CanvasItem:
			shade *= (up as CanvasItem).modulate.a
			up = up.get_parent()
		if c.focus_mode == Control.FOCUS_ALL and not (c is BaseButton and (c as BaseButton).disabled) and shade > 0.1:
			seats.append(c)
		if (c is PanelContainer or c is BaseButton) and shade > 0.1:
			_note_out(c)
		# 글쇠 안내(UiHint)는 글을 스스로 그리므로 색과 크기를 따로 묻는다.
		if (c is Label or c is Button or c is UiHint) and shade > 0.1 and str(c.get("text")).strip_edges() != "":
			var col: Color = (c as UiHint).say_col if c is UiHint else c.get_theme_color("font_focus_color" if c is Button and c.has_focus() else "font_color")
			said.append({"t": c.atr(str(c.get("text"))).left(60), "at": [box.position.x, box.position.y, box.size.x, box.size.y], "px": (c as UiHint).fs if c is UiHint else c.get_theme_font_size("font_size"), "col": [col.r, col.g, col.b, col.a * shade], "who": str(c.get_path()).get_slice("/root/", 1), "over": _spill(c), "node": c})
	for k in n.get_children():
		_audit_walk(k, said, seats)

# 화면 밖으로 조금 나간 판이나 단추를 적는다. 글이 길어 판이 늘어나면 글은 판 안에 있으므로 넘친 글로는 잡히지 않는다.
# 스크롤 안의 것은 잘려 보이는 것이 맞고, 방에 선 물건의 안내는 화면이 움직이면 나갔다 들어오므로 뺀다.
func _note_out(c: Control) -> void:
	var up: Node = c.get_parent()
	while up != null and not up is CanvasLayer and not up is Window:
		if up is Node2D or (up is Control and (up as Control).clip_contents):
			return
		up = up.get_parent()
	var at: Rect2 = c.get_viewport_transform() * (c.get_global_transform() * Rect2(Vector2.ZERO, c.size))
	var page: Rect2 = get_viewport().get_final_transform() * get_viewport().get_visible_rect()
	var far: float = maxf(maxf(page.position.x - at.position.x, page.position.y - at.position.y), maxf(at.end.x - page.end.x, at.end.y - page.end.y))
	if far > 1.5 and at.intersects(page):
		_out_of_page.append([far, str(c.get_path()).get_slice("/root/", 1)])

# 글이 실제로 적히는 자리. 단위는 그 칸의 픽셀이다.
func _ink(c: Control) -> Rect2:
	if c is UiHint:
		var h: UiHint = c
		var wide: float = minf(h.natural_width(), h.size.x) if h.size.x > 0.0 else h.natural_width()
		return Rect2((h.size.x - wide) * h.align, 0.0, wide, h.custom_minimum_size.y)
	var ink := Rect2(Vector2.ZERO, c.get_minimum_size())
	if c is Label:
		var l: Label = c
		if l.autowrap_mode != TextServer.AUTOWRAP_OFF:
			ink.size.x = c.size.x
		elif l.horizontal_alignment != HORIZONTAL_ALIGNMENT_LEFT:
			ink.position.x = (c.size.x - ink.size.x) * (0.5 if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER else 1.0)
	return ink

# 그 칸이 든 창. 화면을 거의 다 차지하는 가장 가까운 윗칸이다. 없으면 그 층이다.
func _page_of(c: Control) -> Node:
	var full: Vector2 = get_viewport().get_visible_rect().size * 0.9
	var up: Node = c.get_parent()
	while up is Control and ((up as Control).size.x < full.x or (up as Control).size.y < full.y):
		up = up.get_parent()
	return up

# 사진에서 차지하는 자리. 스크롤이나 잘라 보이는 칸 밖으로 나간 몫은 뺀다.
func _seen_at(c: Control, part: Rect2) -> Rect2:
	var at: Rect2 = c.get_viewport_transform() * (c.get_global_transform() * part)
	var up: Node = c.get_parent()
	while up is Control:
		if (up as Control).clip_contents:
			at = at.intersection((up as Control).get_viewport_transform() * ((up as Control).get_global_transform() * Rect2(Vector2.ZERO, (up as Control).size)))
		up = up.get_parent()
	return at

# 남의 단추나 다른 글과 겹친 글. [가로, 세로, 겹친 상대]이다. 같은 창 안에서만 견준다. 위에 뜬 창이 뒤의 글을 덮는 것은 괜찮다.
func _covered(me: Dictionary, others: Array, seats: Array) -> Array:
	var c: Control = me["node"]
	var at: Rect2 = me["at"]
	for o in others:
		if c is Button or (o as Dictionary)["node"] is Button or (o as Dictionary)["page"] != me["page"] or c.is_ancestor_of((o as Dictionary)["node"]):
			continue
		var both: Rect2 = at.intersection((o as Dictionary)["at"])
		if both.size.x > 3.0 and both.size.y > 5.0:
			return [snappedf(both.size.x, 0.1), snappedf(both.size.y, 0.1), "글 " + str(((o as Dictionary)["node"] as Control).get("text")).left(30)]
	for s in seats:
		if not s is Button or s == c or (s as Node).is_ancestor_of(c) or (s as Control).get_theme_stylebox("normal") is StyleBoxEmpty:
			continue
		var b: Button = s
		if _page_of(b) != me["page"]:
			continue
		var hit: Rect2 = at.intersection(_seen_at(b, Rect2(Vector2.ZERO, b.size)))
		if hit.size.x > 3.0 and hit.size.y > 3.0:
			return [snappedf(hit.size.x, 0.1), snappedf(hit.size.y, 0.1), "단추 " + (b.text if b.text != "" else str(b.get_path()).right(40))]
	return []

# 글이 제 칸을 얼마나 넘쳤는가. [가로, 세로, 넘친 틀]이고 단위는 그 칸의 픽셀이다. 넘치지 않으면 빈 배열이다.
# 틀은 글을 담은 판, 단추, 잘라 보이는 칸 가운데 가장 가까운 것이다. 없으면 화면이다. 스크롤 칸은 세로로는 넘쳐도 된다.
func _spill(c: Control) -> Array:
	var ink: Rect2 = _ink(c)
	if c is Button:
		var wide: Vector2 = ink.size - c.size
		return [snappedf(maxf(0.0, wide.x), 0.1), snappedf(maxf(0.0, wide.y), 0.1), "단추"] if wide.x > 1.0 or wide.y > 1.0 else []
	var inner: Transform2D = c.get_global_transform()
	var frame: Node = c.get_parent()
	while frame != null and not (frame is PanelContainer or frame is BaseButton or frame is ScrollContainer or (frame is Control and (frame as Control).clip_contents) or not frame is CanvasItem):
		frame = frame.get_parent()
	var hold: Rect2 = Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	if frame is Control:
		hold = (frame as Control).get_global_rect()
	else:
		inner = c.get_viewport_transform() * inner
		hold = get_viewport().get_final_transform() * hold
	var at: Rect2 = inner * ink
	var out := Vector2(maxf(0.0, maxf(hold.position.x - at.position.x, at.end.x - hold.end.x)), maxf(0.0, maxf(hold.position.y - at.position.y, at.end.y - hold.end.y)))
	if frame is ScrollContainer:
		out.y = 0.0
	return [snappedf(out.x, 0.1), snappedf(out.y, 0.1), frame.get_class() if frame is Control else "화면"] if out.x > 1.0 or out.y > 1.0 else []

func _save(id: String) -> void:
	if OS.get_environment("LOC_LEAK") == "1":
		LocLeak.scan(get_tree().root, id, _leaks)
	if OS.get_environment("UI_CLEAN") == "1":   # 소개용 사진. 디버그 표시를 감춘다
		(get_node("/root/DebugOverlay").get("_layer") as CanvasLayer).visible = false
	if OS.get_environment("UI_AUDIT") == "1":
		_audit(id)
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img != null and img.save_png("%s/%s.png" % [_out, id]) == OK:
		_saved += 1
	else:
		print("[SHOTS] FAIL ", id)

func _clean(n: Node) -> void:
	if n != null and is_instance_valid(n):
		n.queue_free()
	get_tree().paused = false
	Engine.time_scale = 1.0
	GameState.restrict_combat_input = false
	await get_tree().process_frame
	await get_tree().process_frame
	if _watch != null:
		_watch.call("cut", str(_watch.get("tag")))

func _scene(path: String) -> Node:
	var n: Node = (load(path) as PackedScene).instantiate()
	add_child(n)
	if _watch != null:
		_watch.call("hold", n)
	return n

# 이어하기와 기록 재진입이 열린 상태를 만든다. 저장 파일을 직접 쓰므로 촬영 도구가 나눠 준 폴더에서만 한다.
func _fake_saves(run: bool, acts: Array) -> void:
	if not OS.get_user_data_dir().contains("mapshots_"):
		push_error("[SHOTS] 나눠 받은 저장 폴더가 아니어서 가짜 저장을 만들지 않습니다: " + OS.get_user_data_dir())
		return
	for f in ["run.cfg", "palimpsest.cfg"]:
		SaveFile.erase("user://" + str(f))
	if run:
		var cf := ConfigFile.new()
		cf.set_value("meta", "version", RunStore.RUN_VERSION)
		cf.set_value("run", "current_stage", 4)
		cf.save(RunStore.RUN_PATH)
	if acts.size() > 0:
		var pf := ConfigFile.new()
		pf.set_value("meta", "version", RunStore.RUN_VERSION)
		for a in acts:
			var sec: String = "act%d" % int(a)
			pf.set_value(sec, "player_level", 2 + int(a) * 4)
			pf.set_value(sec, "player_max_hp", 3 + int(a))
			pf.set_value(sec, "skills", {"fire_boost": 1, "glide": 1, "hp": 1} if int(a) > 0 else {})
			pf.set_value(sec, "rec_count", int(a) * 3)
			pf.set_value(sec, "followed_count", int(a) * 2)
			pf.set_value(sec, "truth_seen", int(a) == 3)
			var kept: Dictionary = {}
			for k in GameState.DEVICES.slice(0, [0, 2, 5, 5, 5, 5][int(a)]):
				kept[k] = 1 if k in ["gun", "train", "spark"] else 2
			pf.set_value(sec, "held", kept)
		pf.save(PalimpsestStore.PALIMPSEST_PATH)

func _title(state_name: String, settle: int = 60) -> Node:
	_fresh(0)
	var n := _scene("res://scenes/title.tscn")
	await _frames(10)
	if state_name != "":
		n.call("_set_state", n.get(state_name))
	await _frames(settle)
	return n

# 경로 지도. 이력은 실제로 지나올 수 있는 순서로 채워 불변식(이력 수 == 스테이지 번호)을 지킨다.
# want 를 주면 그 맵이 후보에 드는 씨앗을 찾아 쓴다.
const WALK: Array = ["route_back_alley", "route_parking_lot", "route_subway", "route_warehouse", "route_checkpoint", "route_substation",
	"route_server_hall", "route_control_corridor", "route_lab", "route_freight_lift", "route_scanner_sweep", "route_collapse",
	"route_core_defense", "route_core_recovery"]

func _route_map(id: String, stage_idx: int, want: String) -> void:
	_fresh(stage_idx)
	GameState.player_level = 3
	if stage_idx == GameState.act_start_stage(1):      # 막 1의 끝에서 장치를 맡긴 다음이다
		GameState.hold(["gun", "train"], 1)
	GameState.map_extension_seen = id != "routemap_act4"      # 숨은 단계가 드러나는 연출은 막4 첫 지도에서만 찍는다
	GameState.route_history = WALK.slice(0, stage_idx)
	GameState.current_route_id = str(GameState.route_history.back()) if stage_idx > 0 else ""
	GameState.recent_stage_hits = [[], [2, 3, 1], [0, 1, 1]][mini(1, stage_idx) if stage_idx < 12 else 2]      # 앞의 방에서 맞은 횟수. VEIL 이 이것을 보고 권한다
	GameState.recent_stage_deaths = [0, 0, 0] if stage_idx > 0 else []
	GameState.rec_count = mini(5, stage_idx)
	GameState.followed_count = int(stage_idx * 0.6)
	# 하트. 막 안에서는 깎인 채로 보이고, 막이 바뀌는 지도에서는 깎인 채로 왔어도 가득 차 보여야 한다. 마지막 지도에는 가장 많은 일곱 칸을 놓는다.
	GameState.player_max_hp = 7 if stage_idx == 14 else (3 if stage_idx < 4 else 4)
	GameState.player_hp = int([3, 2, 1, 1, 2, 3, 1, 2, 1, 1, 2, 2, 1, 2, 3][stage_idx])
	GameState.rival_lock_beat4_shown = stage_idx > 9
	GameState.rival_lock_beat5_shown = stage_idx > 12
	if stage_idx == 0:
		GameState.seen_enemies = []
	elif stage_idx < 3:
		GameState.seen_enemies = ["patrol", "sniper"]
	var pick: int = SEED
	for k in 200:
		seed(SEED + k)
		var ids: Array = []
		for r in RouteData.get_route_pool_for_stage(stage_idx, GameState.route_history):
			ids.append(str((r as Dictionary).get("id", "")))
		if want == "" or want in ids:
			pick = SEED + k
			break
	seed(pick)
	var n := _scene("res://scenes/route_map.tscn")
	await _frames(90 if id != "routemap_act4" else 170)      # 숨은 단계가 다 드러날 때까지 기다린다
	if want != "":
		for i in (n.get("pool") as Array).size():
			if str(((n.get("pool") as Array)[i] as Dictionary).get("id", "")) == want:
				((n.get("buttons") as Array)[i] as Button).grab_focus()
		await _frames(24)
	if id == "routemap_lure":
		# 라이벌이 다른 길을 권하는 방. 설명 판에 두 사람의 말이 함께 들어가 가장 빽빽하다.
		for i in (n.get("pool") as Array).size():
			var rid: String = str(((n.get("pool") as Array)[i] as Dictionary).get("id", ""))
			if rid != str(n.get("recommended_id")):
				n.set("rival_rec_id", rid)
				n.set("rival_rec_line", "이 길에는 경비가 없습니다. 제가 다른 데로 보냈습니다.")
				n.call("_layout")       # 카드에 적힌 추천도 다시 적는다
				await _frames(3)
				((n.get("buttons") as Array)[i] as Button).grab_focus()
				n.call("_on_focus", i)
				break
		await _frames(24)
	await _save(id)
	await _clean(n)
	GameState.level = Difficulty.FIELD

# 모든 방의 카드를 셋이 나란히 설 때의 폭으로 늘어놓고, 글이 테두리를 넘으면 실패로 알린다. --touch 를 주면 폰 크기로 본다.
func _route_names(id: String) -> void:
	_fresh(1)
	var phone: bool = OrientationGuard.is_touch_device()
	var box: Vector2 = Vector2(290.0, 232.0) if phone else Vector2(376.0, 396.0)
	var page := ColorRect.new()
	page.color = Color(0.10, 0.12, 0.15)
	page.size = Vector2(3860.0, 2171.0) if not phone else Vector2(2990.0, 1682.0)
	page.scale = Vector2.ONE * (get_viewport().get_visible_rect().size.y / page.size.y)
	add_child(page)
	var cards: Array = []
	for k in RouteData.ALL_ROUTES.size():
		var route: Dictionary = RouteData.ALL_ROUTES[k]
		var rid: String = str(route.get("id", ""))
		if PlaceCard.picture(rid) == null:
			print("[SHOTS] FAIL 그림 없는 방 ", rid)
		var plain: bool = not bool(route.get("alone", false)) and not bool(route.get("hidden", false))      # 도전 방과 숨은 방은 아무도 권하지 않는다
		var c: PlaceCard = PlaceCard.of(route, ("rival" if rid.ends_with("n") else "veil") if plain else "", box, phone, 24 if not phone else 18)
		c.position = Vector2(8.0 + float(k % 10) * (box.x + 8.0), 8.0 + float(k / 10) * (box.y + 8.0))
		c.focus_mode = Control.FOCUS_NONE
		c.set_meta("rid", rid)
		page.add_child(c)
		c.lit(k % 2 == 0, 0.0)
		cards.append(c)
	await _frames(4)
	for c in cards:
		if (c as PlaceCard).spill() > 0.5:
			print("[SHOTS] FAIL 카드 넘침 %s %d" % [c.get_meta("rid"), int((c as PlaceCard).spill())])
	await _save(id)
	await _clean(page)

func _press(action: String) -> void:
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(2)

func _route(rid: String) -> Dictionary:
	for r in RouteData.ALL_ROUTES:
		var rd: Dictionary = r
		if str(rd.get("id", "")) == rid:
			return rd
	return {"id": rid}      # 갈림길에 나오지 않는 방

func _stage(rid: String, stage_idx: int, seg: int = 0) -> Node:
	_fresh(stage_idx)
	GameState.record_route_choice(_route(rid), "")
	GameState.current_segment = seg
	seed(SEED)
	return _scene(STAGE_SCENE)

func _player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

func _protect() -> void:
	var p: Node = _player()
	if p != null:
		p.set("clear_protect", true)

func _remove_enemies() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Node).queue_free()

# 카메라를 고정 확대 카메라로 바꾼다(캐릭터 근접 촬영).
func _zoom_cam(at: Vector2, zoom: float) -> Camera2D:
	var cam := Camera2D.new()
	cam.process_mode = Node.PROCESS_MODE_ALWAYS
	cam.zoom = Vector2(zoom, zoom)
	cam.global_position = at
	add_child(cam)
	cam.make_current()
	cam.reset_smoothing()
	cam.reset_physics_interpolation()
	return cam

func _hud_low() -> void:
	var p: Node = _player()
	GameState.player_hp = 1
	GameState.player_level = 11
	GameState.player_xp = int(float(GameState.xp_to_next()) * 0.62)
	p.set("dash_cd", 0.5)
	p.set("barrier_charge_t", 3.0)
	p.set("barrier_ready", false)
	p.set("shield_spent", true)
	p.set("shield_recharge_t", 21.0)
	p.set("skill_max_charges", 2)
	p.set("skill_charges", 1)
	await _frames(14)

func _hide_layers(stage: Node) -> void:
	for c in stage.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false

# 케이블과 배전함, 거기에 물린 장치를 감춘다. 케이블의 빛은 세계가 멈춰도 흘러서, 두 사진의 차이로 윤곽을 재는 일에 섞여 든다.
func _hide_cables(stage: Node) -> void:
	for n in stage.find_children("*", "Node2D", true, false):
		var of: Script = n.get_script() as Script
		if of != null and of.resource_path.begins_with("res://scripts/cut/"):
			(n as Node2D).visible = false

# 그림체 재기. 물건마다 제자리에 세워 두고 있는 사진(_a)과 없는 사진(_b)을 같은 자리에서 실제 크기로 찍는다.
# 두 장의 차이가 그 물건의 윤곽이다. 숫자는 tools/style_check.py 가 낸다.
func _style_family() -> void:
	# 사람과 기계. 보스전 방 한가운데 바닥에 하나씩 세운다.
	var s := _stage("route_lab", 8)
	await _frames(20)
	_protect()
	_hide_layers(s)
	_hide_cables(s)                  # 케이블을 따라 흐르는 빛도 두 장의 차이에 섞인다
	_remove_enemies()
	await _frames(4)
	var gy: float = float(s.get("GROUND_Y"))
	var at := Vector2(1290.0, gy)
	var p := _player()
	p.global_position = at
	await _frames(20)
	await _style_pair("agent", p, at + Vector2(0.0, -40.0))
	ExitWalk.lead(p as Player, at)            # 출구로 걸어 들어가며 등을 돌린 모습
	await _frames(16)
	await _style_pair("agent_back", p, at + Vector2(0.0, -40.0))
	p.visible = false
	for one in [[0, "guard"], [0, "ace"], [0, "swarm"], [0, "robo"], [0, "robo_big"], [1, "sniper"], [2, "drone"], [3, "bomber"], [4, "shield"], [5, "jammer"], [6, "caller"], [7, "grenadier"]]:
		var spec: Array = one
		var air: bool = int(spec[0]) == 2
		var e: Node2D = null
		if str(spec[1]) in ["ace", "swarm", "robo", "robo_big"]:      # 보스 방에는 나오지 않으므로 따로 세운다
			e = CharacterBody2D.new()
			e.set_script(load("res://scripts/Enemy.gd"))
			e.set("collision_mask", 1)
			for flag: String in {"robo": ["ace", "robot"], "robo_big": ["ace", "robot", "elite"]}.get(str(spec[1]), [str(spec[1])]):
				e.set(flag, true)
			s.add_child(e)
			e.global_position = at + Vector2(0.0, -4.0)
		else:
			e = s.call("_spawn_enemy", int(spec[0]), at + Vector2(0.0, -70.0 if air else -4.0), -1, -1) as Node2D
		e.set("harmless", true)
		await _frames(14)
		e.process_mode = Node.PROCESS_MODE_DISABLED
		# 전파 방해기는 둘레의 화면까지 물들이므로 몸만 껐다 켜서 잰다
		var body: Node2D = _rig_of(e) if str(spec[1]) == "jammer" else e
		await _style_pair(str(spec[1]), body, e.global_position + Vector2(0.0, 0.0 if air else -40.0))
		e.queue_free()
		await _frames(2)
	await _clean(s)
	# 보스는 제 방에서 뜬 채로.
	s = _stage("route_lab", 8)
	await _frames(30)
	_protect()
	_hide_layers(s)
	var sd: Node = s.get("sentinel_director")
	sd.set("_boss_intro_skip", true)
	var b: Node2D = sd.get("boss") as Node2D
	b.set("intro_hold", false)
	_player().global_position = Vector2(1290.0, gy)
	_player().visible = false
	b.global_position = Vector2(1290.0, gy - 330.0)
	await _frames(24)
	b.process_mode = Node.PROCESS_MODE_DISABLED
	await _style_pair("sentinel", b, b.global_position + Vector2(0.0, -10.0))
	await _clean(s)
	# 방마다 서 있는 장치. 무리의 이름으로 찾는다.
	for one in [["route_subway_old", 1, "train_hazard", "train"], ["route_pump_station", 0, "discharge_jet", "discharge_jet"], ["route_warehouse", 0, "conveyor_belt", "conveyor"],
			["route_gauntlet", 0, "bullet_trap", "turret"], ["route_watchtower", 0, "searchlight", "searchlight"], ["route_freight_lift", 0, "moving_platform", "lift"]]:
		var spec: Array = one
		s = _stage(str(spec[0]), 5, int(spec[1]))
		await _frames(30)
		_protect()
		_hide_layers(s)
		_hide_cables(s)
		_remove_enemies()
		_player().visible = false
		await _frames(4)
		var n: Node2D = get_tree().get_first_node_in_group(str(spec[2])) as Node2D
		if n != null:
			var who: Node2D = n
			var look: Vector2 = n.global_position + Vector2(0.0, -60.0)
			match str(spec[3]):               # 빛이나 김이 아니라 실물이 찍히게 한다
				"train":
					n.set("_train_x", 1500.0)
					n.call("_show_car")
					who = n.get("_car") as Node2D
					look = who.global_position + Vector2(0.0, -65.0)
				"searchlight":
					who = n.get("_kit") as Node2D
					look = n.global_position
				"conveyor":
					look = Vector2((float(n.get("x1")) + float(n.get("x2"))) * 0.5, float(n.get("ground_y")))
			await _style_pair(str(spec[3]), who, look)
		await _clean(s)

# 손바닥만 한 물건과 방에 붙은 작은 장치. 값은 재지 않고 묶음 사진으로만 본다. 하나하나는 점 몇 개라 수가 뜻이 없다.
func _style_small() -> void:
	var s := _stage("route_lab", 8)
	await _frames(20)
	_protect()
	_hide_layers(s)
	_remove_enemies()
	_player().visible = false
	await _frames(4)
	var at := Vector2(1290.0, float(s.get("GROUND_Y")) - 40.0)
	_player().global_position = at + Vector2(-900.0, 40.0)
	for id in ["orb", "gate_orb", "hp_orb", "heal_shard", "bomb", "grenade", "enemy_grenade", "missile", "shot", "enemy_shot", "fire"]:
		var n: Node2D = null
		match str(id):
			"orb":
				n = s.get("rewards").call("_spawn_orb", at, true) as Node2D
			"gate_orb":
				n = s.get("rewards").call("_spawn_orb", at, true, -1.0, true) as Node2D
			"hp_orb":
				n = s.get("rewards").call("_spawn_hp_orb", at) as Node2D
			"heal_shard":
				n = HealShard.new()
			"bomb":
				n = Bomb.new()
				n.set("velocity", Vector2(0.0, 220.0))
			"grenade":
				n = Grenade.new()
				n.set("velocity", Vector2(320.0, -120.0))
			"enemy_grenade":
				n = EnemyGrenade.new()
				n.set("from", at)
				n.set("to", at + Vector2(300.0, 40.0))
			"missile":
				n = Area2D.new()
				n.set_script(load("res://scripts/BossMissile.gd"))
				n.set("velocity", Vector2(-220.0, 0.0))
			"shot":
				n = Bullet.new()
			"enemy_shot":
				n = EnemyBullet.new()
				n.set("velocity", Vector2(-EnemyBullet.BASE_SPEED, 0.0))
			"fire":
				n = FirePatch.new()
		if n.get_parent() == null:
			n.position = at + (Vector2(0.0, 40.0) if str(id) == "fire" else Vector2.ZERO)
			s.add_child(n)
		await _frames(9 if str(id) != "fire" else 40)
		if is_instance_valid(n):
			n.process_mode = Node.PROCESS_MODE_DISABLED
			await _style_pair(str(id), n, n.global_position)
			n.queue_free()
		await _frames(3)
	await _clean(s)
	for one in [["route_gauntlet", 0, "laser_tripwire", "tripwire"], ["route_condenser", 0, "condensate_drip", "drip"], ["route_cooling", 1, "steam_vent", "steam_vent"],
			["route_substation", 1, "electric_arc", "electric_arc"], ["route_parking_lot", 0, "cycle_shutter", "shutter"], ["route_substation", 2, "lever", "lever"]]:
		var spec: Array = one
		s = _stage(str(spec[0]), 5, int(spec[1]))
		await _frames(30)
		_protect()
		_hide_layers(s)
		_remove_enemies()
		_player().visible = false
		await _frames(4)
		var n: Node2D = get_tree().get_first_node_in_group(str(spec[2])) as Node2D
		if n == null:
			print("[SHOTS] 없음 ", spec)
		else:
			var look: Vector2 = n.global_position + Vector2(0.0, -40.0)
			match str(spec[3]):
				"drip":
					look.y = float(n.get("src_y"))
				"shutter":
					look.y = float(n.get("ground_y")) - 230.0
			await _style_pair(str(spec[3]), n, look)
		await _clean(s)

func _rig_of(e: Node) -> Node2D:
	for c in e.find_children("*", "Node2D", true, false):
		if c is ActorRig:
			return c as Node2D
	return e as Node2D

func _style_pair(name_: String, who: Node2D, look: Vector2) -> void:
	var cam := _zoom_cam(look, 1.0)
	# 바닥에 누운 그림자는 물건의 겉면이 아니다. 따로 그리는 원은 감추고, 구운 바닥이 그리는 것은 몸 없는 윤곽으로 표시해 뺀다(BakedRoom._cast).
	for n in get_tree().root.find_children("*", "", true, false):
		if n is GroundShadow:
			(n as GroundShadow).visible = false
	for n in [who, who.get_parent()]:
		(n as Node).set_meta("forged", true)
	get_tree().paused = true
	await _frames(3)
	await _save("style_%s_a" % name_)
	who.visible = false
	await _frames(3)
	await _save("style_%s_b" % name_)
	who.visible = true
	get_tree().paused = false
	cam.queue_free()
	await _frames(1)

# 움직임을 한 장에 이어 붙인다. rows 의 한 줄은 [대상 또는 대상을 만드는 함수, 표본 수, 표본 사이 프레임, 매 프레임 할 일(프레임 번호)].
# 대상이 사라지면(처치) 마지막 자리를 계속 찍는다. 그 자리에 남는 쓰러짐까지 보려는 것이다.
func _film(id: String, rows: Array, cols: int, cell: Vector2i, zoom: float) -> void:
	var lines: int = 0
	for r in rows:
		lines += ceili(float((r as Array)[1]) / float(cols))
	var sheet := Image.create(cell.x * cols, cell.y * lines, false, Image.FORMAT_RGBA8)
	var line: int = 0
	for r in rows:
		var row: Array = r
		var who: Node2D = null
		if row[0] is Callable:
			who = (row[0] as Callable).call() as Node2D
			await _frames(2)
		else:
			who = row[0] as Node2D
		var n: int = row[1]
		var every: int = row[2]
		var act: Callable = row[3]
		var at: Vector2 = who.global_position
		var cam := _zoom_cam(at + Vector2(0.0, -26.0), zoom)
		var f: int = 0
		for i in int(row[5]) if row.size() > 5 else 0:      # 여섯째 값만큼 먼저 돌리고 찍기 시작한다
			act.call(f)
			f += 1
			await _frames(1)
		for i in n:
			for k in every:
				act.call(f)
				f += 1
				if is_instance_valid(who):
					at = who.global_position
				cam.global_position = row[4] if row.size() > 4 else at + Vector2(0.0, -26.0)      # 다섯째 값이 있으면 그 자리를 가만히 본다
				await _frames(1)
			await RenderingServer.frame_post_draw
			var img: Image = get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(img, Rect2i(Vector2i(img.get_width(), img.get_height()) / 2 - cell / 2, cell),
					Vector2i((i % cols) * cell.x, (line + i / cols) * cell.y))
		line += ceili(float(n) / float(cols))
		cam.queue_free()
	if sheet.save_png("%s/%s.png" % [_out, id]) == OK:
		_saved += 1
	else:
		print("[SHOTS] FAIL ", id)

# 지금의 VEIL 과 버려진 옛 VEIL 의 얼굴을 나란히 세운다. 한 핏줄로 보이는지, 작은 칸에서도 읽히는지 본다.
# 가운데 줄은 옛 VEIL 이 윤곽에서 드러나고, 말하고, 눈을 감았다 뜨는 차례다.
func _film_faces(id: String) -> void:
	GameState.veil_degraded = false              # 앞에 찍은 막 5의 방이 VEIL 의 한쪽 눈을 흐려 놓았을 수 있다
	var n := Control.new()
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var wall := ColorRect.new()
	wall.color = Color(0.052, 0.058, 0.070)
	wall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	n.add_child(wall)
	add_child(n)
	var put := func(tex: Texture2D, at: Rect2) -> void:
		var r := TextureRect.new()
		r.texture = tex
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.material = VeilFace.plain_film()
		r.position = at.position
		r.size = at.size
		n.add_child(r)
	var now_: VeilFace = VeilFace.film(n, 420.0)
	var old: OldVeilFace = OldVeilFace.film(n, 420.0, false)
	var dark: OldVeilFace = OldVeilFace.film(n, 420.0, true)
	var live: OldVeilFace = OldVeilFace.film(n, 420.0, true)
	now_.speak(true)
	old.speak(true, false)
	dark.speak(true, true)
	put.call(now_.film_texture(), Rect2(20.0, 0.0, 360.0, 360.0))
	put.call(old.film_texture(), Rect2(380.0, 0.0, 360.0, 360.0))
	put.call(dark.film_texture(), Rect2(740.0, 0.0, 360.0, 360.0))
	var x: float = 1110.0
	for f in [[VeilFace.small(StageHud.FACE), 20.0], [VeilFace.bust(56.0), 110.0], [VeilFace.bust(34.0), 180.0]]:
		((f as Array)[0] as Control).position = Vector2(x, (f as Array)[1])
		((f as Array)[0] as Control).size = ((f as Array)[0] as Control).custom_minimum_size
		n.add_child((f as Array)[0])
	for f in [[OldVeilFace.bust(56.0, false), 1110.0, 230.0], [OldVeilFace.bust(34.0, false), 1180.0, 241.0], [OldVeilFace.bust(56.0, true), 1110.0, 296.0], [OldVeilFace.bust(34.0, true), 1180.0, 307.0]]:
		((f as Array)[0] as Control).position = Vector2((f as Array)[1], (f as Array)[2])
		((f as Array)[0] as Control).size = ((f as Array)[0] as Control).custom_minimum_size
		n.add_child((f as Array)[0])
	await _frames(20)
	for i in 14:
		if i == 1:
			live.speak(true, false)
		if i == 8:
			live.set("_blink", OldVeilFace.BLINK)
		if i == 12:
			live.speak(false, false)
		await RenderingServer.frame_post_draw
		put.call(ImageTexture.create_from_image(live.film_texture().get_image()), Rect2(8.0 + 181.0 * float(i % 7), 364.0 + 178.0 * floorf(float(i) / 7.0), 176.0, 176.0))
		await _frames(6)
	await _save(id)
	await _clean(n)

# 두 얼굴이 고개를 끝에서 끝까지 돌리는 것. 위가 지금의 VEIL, 아래가 옛 VEIL 이다
func _turn_faces(id: String) -> void:
	GameState.veil_degraded = false
	var n := Control.new()
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var wall := ColorRect.new()
	wall.color = Color(0.052, 0.058, 0.070)
	wall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	n.add_child(wall)
	add_child(n)
	for j in 2:
		for i in 4:
			var u: float = float(i) / 1.5 - 1.0
			var f: Control = VeilFace.film(n, 420.0) if j == 0 else OldVeilFace.film(n, 420.0, false)
			f.set("pose", Vector2(u, 0.0))
			f.set_process(true)
			var r := TextureRect.new()
			r.texture = f.call("film_texture")
			r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			r.material = VeilFace.plain_film()
			r.position = Vector2(8.0 + 318.0 * float(i), 2.0 + 360.0 * float(j))
			r.size = Vector2(310.0, 356.0)
			r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			n.add_child(r)
	await _frames(150)
	await _save(id)
	await _clean(n)

# ─── 화면별 ───

func _job(id: String) -> void:
	match id:
		"turn_faces":
			await _turn_faces(id)
		"title", "title_menu", "title_level", "title_doors", "title_language":
			_fake_saves(false, [])
			GameState.playthrough_count = 0
			var n: Node = await _title({"title": "STATE_PRESS", "title_menu": "", "title_level": "STATE_LEVEL", "title_doors": "STATE_DOORS", "title_language": "STATE_LANGUAGE"}[id])
			await _save(id)
			await _clean(n)
		"title_continue", "title_confirm":
			_fake_saves(true, [0, 1, 2, 3])
			GameState.playthrough_count = 1
			var n: Node = await _title("STATE_NEWGAME_CONFIRM" if id == "title_confirm" else "")
			await _save(id)
			await _clean(n)
			_fake_saves(false, [])
			GameState.playthrough_count = 0
		"title_level_rookie", "title_level_story", "title_level_veteran", "title_level_shut", "title_level_legend":
			GameState.legend_open = id == "title_level_legend"      # 닫혀 있으면(shut) 이름을 글리치로 가린다
			GameState.legend_told = true
			var n: Node = await _title("STATE_LEVEL")
			for k in (1 if id.ends_with("rookie") or id.ends_with("veteran") else 2):
				await _press("ui_up" if id.ends_with("rookie") or id.ends_with("story") else "ui_down")
			await _frames(40)
			await _save(id)
			await _clean(n)
			GameState.legend_open = false
		"title_opened":                             # 엔딩을 보고 메뉴에 처음 돌아온 때
			_fake_saves(false, [])
			GameState.legend_open = true
			GameState.legend_told = false
			var n: Node = await _title("")
			await _save(id)
			await _clean(n)
			GameState.legend_open = false
		"title_gold":                               # 전설 요원으로 엔딩을 보고 메뉴에 처음 돌아온 때
			_fake_saves(false, [])
			GameState.gears = ["gold"]
			GameState.gold_told = false
			var n: Node = await _title("")
			await _save(id)
			await _clean(n)
			GameState.gears = []
		"title_doors_again":
			GameState.tutorial_done = true        # 튜토리얼을 마친 사람에게는 "바로 시작"을 먼저 권한다
			var n: Node = await _title("STATE_DOORS")
			await _frames(20)
			await _save(id)
			await _clean(n)
			GameState.tutorial_done = false
		"routemap_names":
			await _route_names(id)
		"routemap_first":
			await _route_map(id, 0, "")
		"routemap":
			await _route_map(id, 1, "")
		"routemap_s2":
			await _route_map(id, 2, "")
		"routemap_held":                       # 장치를 맡긴 바로 다음의 지도. 그것이 엔딩과 이어진다고 적는다
			await _route_map(id, 3, "")
		"routemap_act2":                       # 체력이 깎인 채로 회복이 있는 길을 보는 자리
			await _route_map(id, 4, "route_testing_grounds")
		"routemap_outage":
			await _route_map(id, 5, "route_blackout")
		"routemap_act3":
			await _route_map(id, 7, "route_hidden")
		"routemap_lab":
			await _route_map(id, 8, "")
		"routemap_act4":
			await _route_map(id, 9, "")
		"routemap_lure":
			await _route_map(id, 9, "")
		"routemap_act5":
			await _route_map(id, 12, "")
		"routemap_exit":
			await _route_map(id, 14, "")
		"briefing_first", "briefing_act2", "briefing_act3", "briefing_act4", "briefing_act5":
			# 막 카드를 먼저 찍고, 이어서 첫 말이 다 찍힌 모습을 찍는다.
			var act: int = {"briefing_act2": 1, "briefing_act3": 2, "briefing_act4": 3, "briefing_act5": 4}.get(id, 0)
			_fresh(GameState.act_start_stage(act))
			GameState.rec_count = 5
			GameState.followed_count = act
			GameState.veil_degraded = act >= 3
			GameState.playthrough_count = 1 if act >= 3 else 0
			GameState.rival_last_disposal = "destroy" if act == 3 else ""
			var n := _scene("res://scenes/briefing.tscn")
			await _frames(60)
			await _save(id + "_card")
			await _frames(330)
			if act == 3:
				n.call("_advance")
				await _frames(150)
			await _save(id)
			await _clean(n)
			GameState.veil_degraded = false
			GameState.playthrough_count = 0
			GameState.rival_last_disposal = ""
		"briefing_last":                       # 끝까지 가 본 사람의 의뢰서 뒷장. 지난 판의 처리와 장치가 적혀 있다
			_fresh(0)
			GameState.playthrough_count = 1
			GameState.rival_last_disposal = "destroy"
			GameState.rival_last_held = {"gun": 1, "train": 2, "steam": 1, "spark": 2, "weight": 2}
			var n := _scene("res://scenes/briefing.tscn")
			await _frames(30)
			n.call("_finish_card")
			await _frames(40)
			for page in 3:
				n.call("_show_all", str((n.get("lines") as Array)[int(n.get("line_idx"))]["text"]))
				await _frames(20)
				if page > 0:
					await _save("%s_%d" % [id, page + 1])
				n.call("_advance")
				await _frames(20)
			await _clean(n)
			GameState.playthrough_count = 0
			GameState.rival_last_disposal = ""
			GameState.rival_last_held = {}
		"briefing_talk":
			_fresh(0)
			var n := _scene("res://scenes/briefing.tscn")
			await _frames(6)
			n.call("_finish_card")
			# 마지막 장까지만 넘긴다. 한 장을 더 넘기면 지도로 넘어가면서 촬영이 멈춘다.
			while int(n.get("line_idx")) < (n.get("lines") as Array).size() - 1:
				n.call("_advance")
			await _frames(300)
			await _save(id)
			await _clean(n)
		"kit":
			await _kit(id)
		"skillart", "skillart_survival", "film_skillart":
			await _skill_art(id)
		"levelup", "levelup_first", "levelup_long", "levelup_overflow", "levelup_all":
			_fresh(1)
			GameState.player_level = 3
			var host := _stage_bare()
			await _frames(30)
			GameState.skills["fire_boost"] = 1
			GameState.rec_count = 5
			GameState.followed_count = 3
			var picks: Array = []
			var advice: Dictionary = {"line": "자폭병이 있습니다. 가까이 오기 전에 잡을 수 있게 공격 스킬을 고르세요.", "family": "", "skill_id": "fire_boost"}
			match id:
				"levelup_first":
					advice = {}
					picks = [SkillTreeData.make_card("glide", 1)]                    # 튜토리얼의 한 장짜리
				"levelup_long":
					advice = {"line": "드론이 폭탄을 떨어뜨립니다. 활강을 고르세요. 공중에서 피할 수 있어요.", "family": SkillTreeData.FAMILY_MOBILITY}
					picks = [SkillTreeData.make_card("glide", 3), SkillTreeData.make_card("fire_boost", 3), SkillTreeData.make_card("dash_boost", 2)]
				"levelup_overflow":
					for l in SkillTreeData.LINES:
						GameState.skills[str((l as Dictionary).get("id", ""))] = 3
				"levelup_all":
					advice = {}
					picks = [SkillTreeData.make_card("shield", 2), SkillTreeData.make_card("barrier", 1), SkillTreeData.make_card("multishot", 1)]
			seed(SEED)
			LevelUpOverlay.show(host, advice, func(_p: Variant) -> void: pass, picks)
			await _frames(80)
			await _save(id)
			await _clean(host)
		"wait_room", "wait_stall", "wait_lesson":
			_fresh(3)
			var cover: WaitCover = WaitCover.of("tutorial" if id == "wait_lesson" else "route_subway")
			add_child(cover)
			for i in 360 if id == "wait_stall" else 120:
				cover.step(1.0 if id == "wait_lesson" else 0.52, 1.0 / 60.0, id == "wait_stall")
				await get_tree().process_frame
			await _save(id)
			await _clean(cover)
		"skilltree", "skilltree_new", "skilltree_full", "skilltree_base":
			_fresh(3)
			var have: Array = [["fire_boost", 2], ["glide", 1], ["hp", 1], ["multishot", 1]]
			if id == "skilltree_new":
				have = []
			elif id == "skilltree_full":
				have = []
				for l in SkillTreeData.LINES:
					have.append([str((l as Dictionary).get("id", "")), 3])
			for pair in have:
				GameState.skills[str((pair as Array)[0])] = int((pair as Array)[1])
			var o: Node = SkillTreeOverlay.open(self)
			await _frames(40)
			# 고른 가지가 저마다 다른 상태를 찍는다. 이름은 가지 버튼의 sid 이다.
			var want: String = {"skilltree_full": "explosive", "skilltree_base": "dash"}.get(id, "")
			if want != "":
				for b in o.find_children("*", "Button", true, false):
					if str((b as Button).get_meta("sid", "")) == want:
						(b as Button).grab_focus()
				await _frames(6)
			await _save(id)
			await _clean(o)
		"settings", "settings_av", "settings_access", "settings_data", "settings_credits", "settings_debug", "settings_debug_low", "settings_capture":
			_fresh(0)
			GameState.debug_unlocked = id.begins_with("settings_debug")
			if id == "settings_av":
				GameState.gears = ["sky", "gold"]
				GameState.gear = "gold"
			var n := _scene("res://scenes/settings.tscn")
			await _frames(20)
			var t: TabContainer = n.get("tabs") as TabContainer
			var at: int = int({"settings_av": 1, "settings_access": 2, "settings_data": 3, "settings_credits": 4, "settings_debug": 5, "settings_debug_low": 5}.get(id, 0))
			if at > 0:
				n.call("_go_tab", at)
			else:
				(n.get("keybind_tab") as SettingsKeybindTab).first_button().grab_focus()
			await _frames(6)
			if id == "settings_debug_low":
				(t.get_current_tab_control() as ScrollContainer).scroll_vertical = 100000
				await _frames(4)
			if id == "settings_capture":
				(n.get("keybind_tab") as SettingsKeybindTab).first_button().pressed.emit()
				await _frames(4)
			await _save(id)
			GameState.gears = []
			GameState.gear = ""
			await _clean(n)
		"death", "death_boss", "death_many", "death_rookie", "death_legend", "death_level":
			_fresh(3)
			GameState.death_count = 1
			GameState.hurt_by = "저격수"
			match id:
				"death_boss":
					_fresh(8)
					GameState.hurt_by = "보스의 내리찍기"
					GameState.death_count = 4
					GameState.current_route_id = "route_lab"
					GameState.boss_phase_reached = 3
					GameState.boss_holes = [480, 1720]
					GameState.death_restart_in_place = true
				"death_many":
					_fresh(12)
					GameState.core_lost = true
					GameState.death_count = 27
				"death_rookie":
					_fresh(6)
					GameState.death_count = 2
					GameState.level = Difficulty.ROOKIE
					GameState.death_restart_in_place = true
				"death_legend":
					_fresh(6)
					GameState.legend_open = true
					GameState.level = Difficulty.LEGEND
					GameState.run_over = true
			seed(SEED)
			var n := _scene("res://scenes/death.tscn")
			if id != "death":
				await _frames(20)
				n.call("_finish_text")
				await _frames(40)
			else:
				await _frames(260)
			if id == "death_level":
				n.call("_change_level")
				await _frames(40)
			await _save(id)
			await _clean(n)
			GameState.death_restart_in_place = false
			GameState.run_over = false
			GameState.legend_open = false
			GameState.level = Difficulty.FIELD
		"death_over":
			# 플레이 중의 진짜 사망. 한 박자 느려진 뒤 멈춘 화면 위에 스스로 얹힌다.
			_fresh(1)
			var host := _stage_bare()
			await _frames(40)
			var pl: Node = get_tree().get_first_node_in_group("player")
			GameState.player_hp = 1
			pl.set("invuln", 0.0)
			pl.call("take_hit", 1)
			var over: Node = null
			for k in 400:
				await _frames(1)
				for d in host.find_children("*", "Control", true, false):
					if d.get("overlay_mode") == true:
						over = d
				if over != null:
					break
			if over != null:
				await _frames(10)
				over.call("_finish_text")
				await _frames(40)
			await _save(id)
			get_tree().paused = false
			Engine.time_scale = 1.0
			await _clean(host)
		"ending", "ending_extract_hi", "ending_extract_lo", "ending_destroy_hi", "ending_destroy_lo", "ending_conceal_hi", "ending_conceal_lo", "ending_leave_hi", "ending_leave_lo", "ending_truth", "ending_swap", "ending_choice":
			_fresh(14)
			var bits: PackedStringArray = id.split("_")
			GameState.disposal_choice = bits[1] if bits.size() == 3 else "extract"
			GameState.truth_seen = id == "ending_truth"
			GameState.swapped = id == "ending_swap"
			# 기록 줄은 숫자가 길 때 넘치는지 본다. 모두 0 이면 넘침이 드러나지 않는다.
			GameState.death_count = 14
			GameState.score = 12840
			GameState.hits_taken = 128
			GameState.kills_total = 306
			GameState.run_play_secs = 6157.0
			GameState.hold(GameState.DEVICES, 1 if id.ends_with("_hi") or id == "ending_truth" else 2)
			GameState.debug_preview_run = true
			if id == "ending_truth":
				for l in SkillTreeData.LINES:
					GameState.skills[str((l as Dictionary).get("id", ""))] = 3
			var n := _scene("res://scenes/ending.tscn")
			await _frames(90)
			if id == "ending_choice":
				var last: Dictionary = (n.get("lines") as Array)[0]
				last["choice"] = true
				n.set("revealed", 99)
				await _frames(40)
			elif id != "ending":
				await _save(id)
				n.call("_on_sequence_done")
				await _frames(70)
				await _save(id + "_done")
			if id == "ending" or id == "ending_choice":
				await _save(id)
			await _clean(n)
			GameState.debug_preview_run = false
			GameState.truth_seen = false
			GameState.disposal_choice = ""
		"credits", "credits_late", "credits_menu", "credits_log", "credits_over":
			_fresh(14)
			GameState.disposal_choice = "conceal"
			GameState.rec_count = 12
			GameState.followed_count = 11
			var seen0: bool = GameState.observer_stinger_seen
			var runs0: int = GameState.playthrough_count
			GameState.observer_stinger_seen = id != "credits_log"
			GameState.playthrough_count = 1
			var n: Node = (load("res://scenes/credits.tscn") as PackedScene).instantiate()
			if id == "credits_over":
				n.call("open_as_overlay")
			get_tree().root.add_child(n)
			await _frames(12)
			match id:
				"credits":
					n.set("_scroll_y", 600.0)
				"credits_late":
					n.set("_scroll_y", 1560.0)
				"credits_over":
					n.set("_scroll_y", 980.0)
				"credits_menu", "credits_log":
					n.set("_scroll_y", 300.0)
					await _frames(4)
					n.call("_leave")
					await _frames(90)
			await _frames(4)
			await _save(id)
			n.queue_free()
			await _frames(2)
			GameState.observer_stinger_seen = seen0
			GameState.playthrough_count = runs0
			GameState.disposal_choice = ""
		"reentry", "reentry_last", "reentry_few":
			_fake_saves(id == "reentry", [0, 1, 2, 3, 4] if id != "reentry_few" else [0, 1])
			var seen1: Array = GameState.endings_seen.duplicate()
			GameState.endings_seen.assign(["extract_hi"])
			var t: Node = await _title("", 20)
			var ov: CanvasLayer = ReentryOverlay.show(t)
			await _frames(30)
			if id == "reentry_last":
				for b in ov.find_children("*", "Button", true, false):
					if int((b as Button).get_meta("act", -1)) == 4:
						(b as Button).grab_focus()
			elif id == "reentry_few":
				for b in ov.find_children("*", "Button", true, false):
					if int((b as Button).get_meta("act", -1)) == 1:
						(b as Button).grab_focus()
			await _frames(70)      # 처음 1초는 누름을 받지 않고, 그 뒤에 막의 그림이 0.3초 동안 떠오른다
			await _save(id)
			GameState.endings_seen.assign(seen1)
			await _clean(t)
			_fake_saves(false, [])
		"endingbook", "endingbook_full":
			# 셋을 본 표와 다 본 표. 앞의 것은 하던 판이 없고 드라이브 앞의 기록이 있다
			_fake_saves(id != "endingbook", [0, 1, 2, 3, 4, 5])
			var seen2: Array = GameState.endings_seen.duplicate()
			var went: int = GameState.hidden_visit_count
			var bt: Node = await _title("", 20)
			GameState.endings_seen.assign(EndingBook.ORDER + [EndingResolver.ENDING_SWAP] if id != "endingbook" else ["extract_hi", "conceal_hi", "destroy_lo"])
			GameState.hidden_visit_count = 0 if id == "endingbook" else 1
			EndingBook.show(bt)
			await _frames(60)
			await _save(id)
			GameState.endings_seen.assign(seen2)
			GameState.hidden_visit_count = went
			await _clean(bt)
			_fake_saves(false, [])
		"ending_again":
			# 표에서 고른 결말을 다시 볼 때. 기록 줄이 없어야 한다
			_fresh(0)
			GameState.debug_preview_run = true
			GameState.disposal_choice = "leave"
			GameState.hold(GameState.DEVICES, 2)
			var again := _scene("res://scenes/ending.tscn")
			await _frames(20)
			again.call("_on_sequence_done")
			await _frames(70)
			await _save(id)
			await _clean(again)
			GameState.debug_preview_run = false
			GameState.disposal_choice = ""
		"ending_tiles":
			(get_node("/root/DebugOverlay").get("_layer") as CanvasLayer).visible = false
			var to := Vector2i(EndingBook.TILE)
			var sheet := Image.create(to.x * 3, to.y * 3, false, Image.FORMAT_RGB8)
			for k in EndingBook.ORDER.size():
				var pic := EndingArt.new(str(EndingBook.ORDER[k]))
				get_tree().root.add_child(pic)
				await _frames(100)
				await RenderingServer.frame_post_draw
				var one: Image = get_viewport().get_texture().get_image()
				one.convert(Image.FORMAT_RGB8)
				one.resize(to.x, to.y, Image.INTERPOLATE_LANCZOS)
				sheet.blit_rect(one, Rect2i(Vector2i.ZERO, to), Vector2i(k % 3, int(k / 3.0)) * to)
				pic.queue_free()
				await _frames(2)
			sheet.save_png("%s/%s.png" % [_out, id])
			_saved += 1
		"disposal", "disposal_destroy", "disposal_conceal", "disposal_leave":
			_fresh(13)
			var dc: CanvasLayer = DisposalChoiceOverlay.show(self, Callable())
			await _frames(60)
			var at: int = ["disposal", "disposal_destroy", "disposal_conceal", "disposal_leave"].find(id)
			var cards: Array = dc.find_children("*", "Button", true, false)
			(cards[at] as Button).grab_focus()
			await _frames(60)
			await _save(id)
			await _clean(dc)
		"disposal_hold_extract", "disposal_hold_destroy", "disposal_hold_conceal", "disposal_hold_leave":
			# 이름을 누르고 있는 동안. 뒤의 두 장은 다 누른 뒤 화면이 어두워지는 동안이다
			_fresh(13)
			var hc: CanvasLayer = DisposalChoiceOverlay.show(self, Callable())
			await _frames(64)
			var who: int = ["extract", "destroy", "conceal", "leave"].find(id.trim_prefix("disposal_hold_"))
			(hc.find_children("*", "Button", true, false)[who] as Button).grab_focus()
			await _frames(40)
			var push := InputEventAction.new()
			push.action = "ui_accept"
			push.pressed = true
			Input.parse_input_event(push)
			var hp: Node = hc.get_child(0)
			for stop in [0.2, 0.4, 0.6, 0.8, 0.98, 1.35, 1.7]:
				while is_instance_valid(hp) and float(hp.get("_p")) < float(stop):
					await _frames(1)
				await _save("%s_%03d" % [id, int(roundf(float(stop) * 100.0))])
			push.pressed = false
			Input.parse_input_event(push)
			await _clean(hc)
		"disposal_room":
			# 스토리 모드에서는 보스를 이긴 방 위에 바로 뜬다. 폰에서는 방의 배율이라 글과 단추의 칸이 메뉴에서 뜰 때와 다르다
			var lab: Node = _stage("route_hidden", 6)
			await _frames(30)
			var rc: CanvasLayer = DisposalChoiceOverlay.show(lab, Callable())
			await _frames(60)
			(rc.find_children("*", "Button", true, false)[2] as Button).grab_focus()
			await _frames(60)
			await _save(id)
			await _clean(lab)
		"archive", "archive_log":
			# 단말기 앞에 선 요원과, 기록이 재생되는 동안의 네 순간. 그다음은 다시 보기의 안내이고, 둘째 단말기에서는 문이 열리는 것도 찍는다
			var room: Node = _stage("route_hidden", 6)
			await _frames(30)
			var talk: StageHiddenArchive = room.get("archive") as StageHiddenArchive
			var second: bool = id == "archive_log"
			if second:
				talk.archive_term1_done = true
				talk._light_terminal(StageHiddenArchive.SPOTS[1], "term_2", RecordGhost.SECOND)
			(room.get("player") as Node2D).global_position.x = StageHiddenArchive.SPOTS[1 if second else 0] - 30.0
			var ar: ArchiveOverlay = room.get_node("ArchiveOverlay") as ArchiveOverlay
			for stop in [[2, 0.8], [3, 1.6], [4, 0.6], [6, 0.7]] if not second else [[1, 0.6], [5, 2.2], [7, 2.4], [8, 1.4]]:
				while ar.line_idx < int(stop[0]) or (ar.line_idx == int(stop[0]) and ar.typing and ar.t < float(stop[1])):
					await _frames(1)
				await _save("%s_%d" % [id, int(stop[0])])
			ar._end()
			if second:
				while not talk.door_open:
					await _frames(1)
				await _frames(20)
				await _save("%s_door" % id)
				while talk.archive_active_term != "":
					await _frames(1)
			await _frames(60)
			await _save("%s_again" % id)
			talk._play_record("term_2" if second else "term_1")
			while ar.line_idx < 1 or ar.t < 0.8:
				await _frames(1)
			await _save("%s_next" % id)
			await _clean(room)
		"tutorial":
			_fresh(0)
			var n := _scene("res://scenes/tutorial.tscn")
			await _frames(95)
			await _save(id)
			await _clean(n)
		"core_tunnel", "core_tunnel_deep":
			_fresh(14)
			var n := _scene("res://scenes/core_tunnel.tscn")
			if id == "core_tunnel":
				await get_tree().create_timer(1.6).timeout
				n.set("_elapsed", 5.0)   # 4초를 머뭇거리면 조작 표지가 뜬다
			await _frames(100)
			if id == "core_tunnel_deep":
				n.set("player_z", CoreTunnel.WITNESS_Z)
				n.set("_phase", "witness")
				n.set("_end_on", true)
				n.set("_witness_t", CoreTunnel.WITNESS_TIME - 0.15)
				await _frames(3)
			await _save(id)
			await _clean(n)
		"core_tunnel_ask", "core_tunnel_grab", "core_tunnel_pull", "core_tunnel_dark", "core_tunnel_wake", "core_tunnel_seek", "core_tunnel_talk":
			# 본편에서 드라이브를 뽑는 장면을 정해진 때에 멈춰 놓고 찍는다. 다회차라 건너뛰기 안내도 함께 뜬다.
			_fresh(14)
			GameState.core_tunnel_live = true
			var was: int = GameState.playthrough_count
			GameState.playthrough_count = 1
			var n := _scene("res://scenes/core_tunnel.tscn")
			await _frames(20)
			n.set("player_z", float(n.get("WITNESS_Z")) - 4.0)
			n.set("debug_auto_walk", true)
			var r: DriveReveal = n.get("_reveal")
			for k in 3000:
				if r.part == "ask" and id == "core_tunnel_ask":      # 절반쯤 눌렀을 때의 모습
					r.by_itself = false
					await _frames(30)
					r._hold = 0.6
					r.set_process(false)
					r._sign.fill(0.6)
					break
				if (id == "core_tunnel_grab" and r._p >= 0.20) or (id == "core_tunnel_pull" and r._p >= 0.80):
					break
				if (id == "core_tunnel_dark" and r.part == "dark" and r._t >= 2.7) or (id == "core_tunnel_wake" and r.part == "dark" and r._t >= 3.9):
					break
				if (id == "core_tunnel_seek" and r._seek >= 1.25) or (id == "core_tunnel_talk" and r._at == 4 and r._wait < 2.2):
					break
				await _frames(1)
			r.process_mode = Node.PROCESS_MODE_DISABLED
			await _frames(2)
			await _save(id)
			GameState.playthrough_count = was
			GameState.core_tunnel_live = false
			await _clean(n)
		"enemy_icons":
			# 지도에 나오는 적 그림. 위에서부터 온몸, 지도 크기, 좁은 지도 크기이고, 아래 두 줄은 작은 것을 네 배로 키운 것이다.
			var sheet := ColorRect.new()
			sheet.color = UiKit.PLATE
			sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			add_child(sheet)
			var kinds: Array = ["patrol", "sniper", "drone", "bomber", "shield", "jammer", "caller", "grenadier", "elite", ""]
			var rows: Array = [[Vector2(132.0, 104.0), 1.0, 30.0], [Vector2(40.0, 40.0), 1.0, 160.0], [Vector2(30.0, 30.0), 1.0, 226.0],
				[Vector2(40.0, 40.0), 3.2, 290.0], [Vector2(30.0, 30.0), 3.2, 450.0]]
			for r in rows:
				var box: Vector2 = r[0]
				for i in kinds.size():
					var ic := EnemyIcon.new()
					ic.enemy_id = str(kinds[i])
					ic.size = box
					ic.scale = Vector2.ONE * float(r[1])
					ic.position = Vector2(20.0 + 139.0 * float(i), float(r[2]))
					sheet.add_child(ic)
			await _frames(30)
			await _save(id)
			await _clean(sheet)
		"talk_veil", "talk_rival", "talk_long":
			var s := _stage("route_lab", 8)
			await _frames(30)
			_protect()
			GameState.rival_kills = 1
			var dlg := StoryDialogue.new()
			var lines: Array = {
				"talk_veil": [{"who": "veil", "text": "저보다 먼저 만들어진 VEIL이 있다는 말은 못 들었는데요.\n...잠긴 하트는 회복해도 안 돌아옵니다. 조심하세요."}, {"who": "veil", "text": "하트가 또 잠겼습니다. 남은 하트로 버티세요.\n...그리고 방금 그 말, 기록을 찾아보니까 사실이네요."}],
				"talk_rival": [{"who": "rival", "text": "나는 첫 번째 VEIL이야. 네 하트 하나는 내가 잠갔어.\n남은 걸로도 임무는 할 수 있잖아."}, {"who": "rival", "text": "새 버전이 나온 날, 회사는 나를 여기 두고 갔어.\n하트 하나 더 잠글게. 그래도 아직 버틸 만하지?"}],
				"talk_long": [{"who": "veil", "text": "저보다 먼저 만들어진 VEIL이 있다는 말은 못 들었는데요.\n...잠긴 하트는 회복해도 안 돌아옵니다. 조심하세요."}],
			}[id]
			dlg.open(lines)
			s.add_child(dlg)
			await _frames(30)
			for k in lines.size() - 1:
				dlg.call("_advance")
				dlg.call("_advance")
			await _frames(100)
			await _save(id)
			GameState.rival_kills = 0
			await _clean(s)
		"fake_clear":
			_fresh(13)
			GameState.record_route_choice(_route("route_core_recovery"), "")
			GameState.rival_phase_reached = 1
			seed(SEED)
			var s := _scene(STAGE_SCENE)
			var fight := s.get("hall") as FinalStage
			for i in 300:
				if not fight.scene:
					break
				await _frames(1)
			_protect()
			fight.boss.hurt(9999, Vector2(640.0, 300.0), true)      # 둘째 장이 끝난다. 고리가 다 떨어진 다음에 뜬다
			await _frames(330)
			await _save(id)
			await _clean(s)
			GameState.rival_phase_reached = 0
		"doc_paper", "doc_terminal":
			var s := _stage("route_server_hall", 7)
			await _frames(30)
			_protect()
			var doc := ArcturusDocumentOverlay.new()
			doc.style = {"doc_paper": "paper", "doc_terminal": "terminal"}[id]
			s.add_child(doc)
			doc.show_doc({"doc_paper": VeilDialogue.get_arcturus_archive_lines(), "doc_terminal": VeilDialogue.get_server_log_lines()}[id])
			await _frames(100)
			Engine.time_scale = 10.0
			for k in 5000:
				if bool(doc.get("reading_done")):
					break
				await _frames(1)
			Engine.time_scale = 1.0
			await _frames(120)
			await _save(id)
			doc.set("paper_target_y", 64.0)
			await _frames(120)
			await _save(id + "_top")
			doc.queue_free()
			await _clean(s)
		"epilogue":
			var s := _stage("route_escape_extract", 14)
			await _frames(30)
			_protect()
			GameState.disposal_choice = "extract"
			(s.get("stage_clear") as Object).call("_play_final_epilogue")
			await _frames(260)
			await _save(id)
			await _clean(s)
		"mid_gate":
			var s := _stage("route_checkpoint", 4)
			await _frames(30)
			_protect()
			_player().global_position = Vector2(2900.0, 560.0)
			_player().reset_physics_interpolation()
			await _frames(70)
			await _save(id)
			await _clean(s)
		"shiny":
			var s := _stage("route_back_alley", 1)
			await _frames(30)
			_protect()
			(s.get("rewards") as Object).call("_show_shiny_toast", _player().global_position + Vector2(180.0, -20.0))
			await _frames(14)
			await _save(id)
			await _clean(s)
		"secret_door":
			var s := _stage("route_ward", 10)
			await _frames(20)
			_protect()
			_remove_enemies()
			var door: Label = (s.get("secrets") as Object).get("arcturus_door_label") as Label
			if door != null:
				_player().global_position = Vector2(door.global_position.x - 40.0, float(s.get("GROUND_Y")) - 40.0)
				_player().reset_physics_interpolation()
			await _frames(60)
			await _save(id)
			await _clean(s)
		"archive_hint":
			var s := _stage("route_hidden", 6)
			await _frames(170)
			await _save(id)
			await _clean(s)
		"lever_prompt":
			var s := _stage("route_server_hall", 7)
			await _frames(20)
			_protect()
			var lev := LeverInteractable.new()
			lev.position = Vector2(420.0, float(s.get("GROUND_Y")) - 20.0)
			s.add_child(lev)
			_player().global_position.x = 400.0
			_player().reset_physics_interpolation()
			await _frames(60)
			await _save(id)
			await _clean(s)
		"core_tag":
			var s := _stage("route_core_defense", 12)
			await _frames(40)
			_protect()
			var core: Node2D = (s.get("gimmicks") as Object).get("_defense_core") as Node2D
			if core != null:
				_player().global_position = core.global_position + Vector2(-120.0, -20.0)
				_player().reset_physics_interpolation()
			await _frames(70)
			await _save(id)
			await _clean(s)
		"playground", "playground_goal":
			_fresh(1)
			GameState.playground_active = true
			var s := _stage("route_back_alley", 1)
			GameState.playground_active = true
			var pg := PlaygroundOverlay.new()
			s.add_child(pg)
			await _frames(40)
			if id == "playground":
				pg.call("_toggle_panel")
			else:
				(s.get("stage_clear") as Object).call("_on_goal_reached", _player())
			await _frames(40)
			await _save(id)
			GameState.playground_active = false
			await _clean(s)
		"orientation":
			var card := ColorRect.new()
			card.set_anchors_preset(Control.PRESET_FULL_RECT)
			card.color = Color.BLACK
			var holder := CanvasLayer.new()
			holder.layer = 120
			add_child(holder)
			holder.add_child(card)
			card.draw.connect(func() -> void: OrientationGuard.call("_render", card))
			await _frames(10)
			await _save(id)
			await _clean(holder)
		"caption":
			var s := _stage("route_back_alley", 1)
			await _frames(30)
			_protect()
			GameState.sfx_captions = true
			for cap in ["enemy_sniper_charge", "gate_unlock", "boss_missile_launch"]:
				SfxPlayer.sfx_played.emit(str(cap))
			await _frames(20)
			await _save(id)
			GameState.sfx_captions = false
			await _clean(s)
		"tutorial_double", "tutorial_double_pad":
			# 첫 발판에 올라서서 더블 점프를 배우는 순간
			_fresh(0)
			var kind: String = GameState.last_input_kind
			GameState.last_input_kind = "pad" if id == "tutorial_double_pad" else "kb"
			var n := _scene("res://scenes/tutorial.tscn")
			await _frames(40)
			n.call("_advance_to", 1)
			var me: Node2D = n.get("player") as Node2D
			me.global_position = Vector2(1080.0, 500.0)
			me.reset_physics_interpolation()
			await _frames(220)
			await _save(id)
			await _clean(n)
			GameState.last_input_kind = kind
		"tutorial_jump", "tutorial_attack", "tutorial_levelup", "tutorial_skill", "tutorial_dash", "tutorial_done":
			_fresh(0)
			var n := _scene("res://scenes/tutorial.tscn")
			await _frames(40)
			var to: int = {"tutorial_jump": 1, "tutorial_attack": 2, "tutorial_levelup": 3, "tutorial_skill": 4, "tutorial_dash": 5, "tutorial_done": 6}[id]
			var me: Node2D = n.get("player") as Node2D
			for k in range(1, to + 1):
				if k == 4:
					n.call("_on_levelup_picked", "explosive")   # 레벨업에서 폭발물을 받은 뒤의 표지
				else:
					n.call("_advance_to", k)
			if id == "tutorial_skill":
				n.call("_show_skill_hint_toast")
			me.global_position.x = {1: 900.0, 2: 1500.0, 3: 2100.0, 4: 2750.0, 5: 3400.0, 6: 3560.0}[to]
			me.reset_physics_interpolation()
			await _frames(110)
			await _save(id)
			await _clean(n)
		"lock_cutscene":
			var s := _stage("route_pump_station", GameState.act_start_stage(3))
			await _frames(40)
			_protect()
			s.call("_play_rival_lock_beat", 4, 0)
			await _frames(170)
			await _save(id)
			await _clean(s)
		"pause", "pause_late":
			var s := _stage("route_back_alley" if id == "pause" else "route_server_hall", 1 if id == "pause" else 7)
			GameState.player_level = 4
			GameState.player_xp = 9
			if id == "pause_late":
				for pair in [["fire_boost", 3], ["multishot", 2], ["explosive", 1], ["glide", 3], ["dash_boost", 2], ["hp", 3], ["shield", 1], ["barrier", 2]]:
					GameState.skills[str((pair as Array)[0])] = int((pair as Array)[1])
				GameState.player_level = 17
			else:
				GameState.skills["fire_boost"] = 1
			await _frames(40)
			_protect()
			s.call("_show_pause")
			await _frames(30)
			await _save(id)
			await _clean(s)
		"pause_level", "pause_level_legend":      # 전설 요원으로 하는 판에는 난이도를 누르는 줄이 없으므로 일시정지 화면이 그대로 찍힌다
			var s := _stage("route_back_alley", 1)
			if id == "pause_level_legend":
				GameState.legend_open = true
				GameState.level = Difficulty.LEGEND
			await _frames(40)
			_protect()
			s.call("_show_pause")
			await _frames(10)
			for b in (s.get("pause_overlay") as Node).find_children("*", "Button", true, false):
				if (b as Button).text.contains(Loc.t("난이도")):
					(b as Button).pressed.emit()
			await _frames(40)
			await _save(id)
			await _clean(s)
			GameState.legend_open = false
			GameState.level = Difficulty.FIELD
		"pause_settings", "pause_tree":
			# 방에서 일시정지를 거쳐 여는 설정과 스킬 트리. 폰에서는 메뉴에서 열 때와 배율이 달라 자리가 다르다
			var s := _stage("route_back_alley", 1)
			for l in SkillTreeData.LINES:
				GameState.skills[str((l as Dictionary).get("id", ""))] = 2
			GameState.skills["explosive"] = 3
			await _frames(40)
			_protect()
			s.call("_show_pause")
			await _frames(10)
			if id == "pause_settings":
				s.call("_on_pause_settings")
			else:
				var o: Node = SkillTreeOverlay.open(s.get("pause_overlay") as Node)
				await _frames(40)
				for b in o.find_children("*", "Button", true, false):
					if str((b as Button).get_meta("sid", "")) == "explosive":
						(b as Button).grab_focus()       # 설명이 가장 긴 가지
			await _frames(40)
			await _save(id)
			await _clean(s)
		"pause_map":
			_fresh(3)
			for l in SkillTreeData.LINES:
				GameState.skills[str((l as Dictionary).get("id", ""))] = 2
			var m := _scene("res://scenes/route_map.tscn")
			await _frames(40)
			m.call("_show_pause")
			await _frames(30)
			await _save(id)
			await _clean(m)
		"clear_banner":
			var s := _stage("route_back_alley", 1)
			await _frames(40)
			_protect()
			GameState.score = 1450
			s.call("_do_clear_fade", 0.8)
			s.call("_show_clear_banner", [
				{"text": "한 번도 맞지 않음  +150", "perf": true},
				{"text": "경비 모두 처치  +150", "perf": true},
			], "한 대도 안 맞으셨네요. 보고서에 그대로 적겠습니다.")
			await _frames(55)
			await _save(id)
			await _clean(s)
		"combat":
			# 다중사격 부채꼴 + 명중 불꽃 + 적 사격이 한 화면에.
			var s := _stage("route_back_alley", 1)
			GameState.skills["multishot"] = 2
			GameState.skills["fire_boost"] = 1
			await _frames(36)
			_protect()
			var p := _player()
			var target: Node2D = _nearest_enemy(p)
			if target != null and p != null:
				p.set("facing", 1)
				p.global_position = target.global_position + Vector2(-230.0, 0.0)
				p.reset_physics_interpolation()
				await _frames(40)
				p.call("_try_attack")
				await _frames(7)
				p.call("_try_attack")
				await _frames(3)
			await _save(id)
			await _clean(s)
		"fight_alley": await _fight(id, "route_back_alley")
		"fight_roof": await _fight(id, "route_rooftops")
		"fight_server": await _fight(id, "route_server_hall")
		"fight_checkpoint": await _fight(id, "route_checkpoint")
		"fight_datacenter": await _fight(id, "route_datacenter")
		"fight_holdout": await _fight(id, "route_holdout")
		"fight_robots": await _fight(id, "route_freight_lift", true)      # 대형 로봇이 떼를 이끄는 막 4의 방
		"fight_sentinel":
			var s := _stage("route_lab", 8)
			var sd: Node = s.get("sentinel_director")
			sd.set("_boss_intro_skip", true)
			await _frames(30)
			var b: Node = sd.get("boss")
			b.set("intro_hold", false)
			await _boss_fight(id, s)
		"explosion":
			var s := _stage("route_back_alley", 1)
			await _frames(30)
			_protect()
			var p := _player()
			var bomb := Bomb.new()
			bomb.global_position = p.global_position + Vector2(190.0, -60.0)
			s.add_child(bomb)
			for i in 90:
				await _frames(1)
				if not is_instance_valid(bomb):
					break
			await _frames(5)
			await _save(id)
			await _clean(s)
		"hud_skills":
			_fresh(7)
			var s := _stage("route_server_hall", 7)
			for pair in [["fire_boost", 3], ["multishot", 3], ["glide", 2], ["explosive", 2], ["hp", 3], ["barrier", 2], ["dash_boost", 2]]:
				GameState.skills[str((pair as Array)[0])] = int((pair as Array)[1])
			await _frames(20)
			_protect()
			s.call("_refresh_hud")
			await _frames(30)
			await _save(id)
			await _clean(s)
		"hud_first":
			var s := _stage("route_back_alley", 0)
			await _frames(70)
			await _save(id)
			await _clean(s)
		"hud_low":
			# 급한 상태가 한꺼번에: 체력 한 칸, 잠긴 두 칸, 방어막과 부활이 차는 중, 폭탄 한 발.
			var s := _stage("route_pump_station", GameState.act_start_stage(3))
			for pair in [["fire_boost", 1], ["explosive", 3], ["barrier", 1], ["shield", 3], ["dash_boost", 1], ["hp", 2]]:
				GameState.skills[str((pair as Array)[0])] = int((pair as Array)[1])
			await _frames(20)
			_protect()
			await _hud_low()
			await _save(id)
			await _clean(s)
		"hud_bright", "hud_dawn", "hud_boss_room":
			# 가장 밝은 자리에서 글자가 읽히는지 본다. 데이터 센터의 천창, 새벽빛이 드는 방, 바닥이 낮은 방.
			var s := _stage({"hud_bright": "route_datacenter", "hud_dawn": "route_escape_leave", "hud_boss_room": "route_lab"}[id], 8 if id == "hud_boss_room" else 14)
			for pair in [["fire_boost", 1], ["explosive", 2], ["barrier", 2], ["dash_boost", 1]]:
				GameState.skills[str((pair as Array)[0])] = int((pair as Array)[1])
			await _frames(20)
			_protect()
			_remove_enemies()
			var p := _player()
			if id == "hud_dawn" and p != null:
				p.global_position.x = float(s.get("STAGE_LENGTH")) - 900.0
				p.reset_physics_interpolation()
			await _frames(40)
			s.call("_purge_subtitles")
			s.call("_show_veil_subtitle", "몸통 양쪽에 빨간불이 켜지면 곧 공격합니다. 먼저 피하고 쏘세요.", 6.0)
			await _frames(70)
			await _save(id)
			await _clean(s)
		"subs_long", "subs_rival", "subs_arena":
			var s := _stage("route_datacenter" if id == "subs_arena" else "route_back_alley", 1)
			await _frames(30)
			_protect()
			s.call("_purge_subtitles")
			s.call("_show_veil_subtitle", "SENTINEL은 요원을 따라옵니다. 이 구멍 위로 유인해 주세요. 증기로 떨어뜨리겠습니다.", 6.0)
			await _frames(70)
			if id == "subs_rival":
				(s.get("subtitles") as Object).call("_show_rival_subtitle", "새 버전이 나온 날, 회사는 나를 여기 두고 갔어.\n하트 하나 더 잠글게. 그래도 아직 버틸 만하지?", 6.0)
			else:
				s.call("_show_veil_subtitle", "파란 띠가 있는 칸에는 숨을 수 있어요. 거기서 아래를 누르고 계세요.", 6.0)
			await _frames(90)
			await _save(id)
			await _clean(s)
		"alert", "alert_long", "wave", "destruct":
			var s := _stage("route_lab", 8)
			await _frames(30)
			_protect()
			var boss: Object = s.get("sentinel_director") as Object
			if boss != null:
				boss.set("_boss_intro_skip", true)
			await _frames(60)
			match id:
				"alert": s.call("_show_boss_alert", "미등록 인원 1명 감지. 출입 권한 없음.", Color(1.0, 0.45, 0.40), 3.2, "SENTINEL")
				"alert_long": s.call("_show_boss_alert", "몸통 양쪽에 빨간불이 켜지면 곧 공격합니다. 먼저 피하고 쏘세요.", Color(0.95, 0.55, 0.55), 4.0)
				"wave": (s.get("subtitles") as Object).call("_show_wave_banner", "WAVE 2")
				"destruct": boss.call("_on_boss_self_destruct_started")
			await _frames(45)
			await _save(id)
			await _clean(s)
		"intro_alert":
			var s := _stage("route_lab", 8)
			GameState.boss_intro_seen_run = false
			await _frames(330)
			await _save(id)
			await _clean(s)
		"outage_dark", "outage_voice", "outage_marks":
			# 통신 두절 구역. 불이 막 나갔을 때, 첫 배전함과 둘째 배전함에서 VEIL 이 돌아왔을 때
			var s := _stage("route_blackout", 5)
			await _frames(20)
			_protect()
			var gone: StageOutage = s.get("outage") as StageOutage
			gone.cut()
			var n: int = ["outage_dark", "outage_voice", "outage_marks"].find(id)
			var me := _player()
			me.global_position.x = [700.0, 1010.0, 2690.0][n]
			me.reset_physics_interpolation()
			await _frames(50)
			for k in n:
				gone.relight([k * 2, k * 2 + 1], true)
				await _frames(150)
			await _save(id)
			await _clean(s)
		"lineup_guards":
			# 정찰병의 뼈대를 쓰는 넷을 요원과 나란히 세운다. 떼, 경비, 경비 로봇, 대형 로봇. 센 적일수록 크고 사람에서 멀다
			var s := _stage("route_back_alley", 1)
			await _frames(12)
			_remove_enemies()
			_protect()
			var gy: float = float(s.get("GROUND_Y"))
			var row: Array = [{"swarm": true}, {}, {"ace": true}, {"elite": true}]
			for i in row.size():
				var e: Node = (s as Stage).waves._spawn_enemy(0, Vector2(925.0 + float(i) * 96.0, gy), -1, -1, false, true, row[i])
				e.set("harmless", true)
				e.set("dir", -1)
				e.set_physics_process(false)
			await _frames(2)
			for e in get_tree().get_nodes_in_group("enemy"):
				(e as CharacterBody2D).velocity = Vector2(0.0, 120.0)
				(e as CharacterBody2D).move_and_slide()
				(e as CharacterBody2D).velocity = Vector2.ZERO
				(e as Enemy).flip_visual(true)
			var p := _player()
			p.global_position = Vector2(838.0, gy)
			p.reset_physics_interpolation()
			await _frames(14)
			_hide_layers(s)
			var cam := _zoom_cam(Vector2(1030.0, gy - 50.0), 2.6)
			await _frames(40)                       # VEIL 이 윤곽을 다 그을 때까지
			await _save(id)
			cam.queue_free()
			await _clean(s)
		"lineup_ground", "lineup_elite":
			var s := _stage("route_back_alley", 1)
			await _frames(12)
			_remove_enemies()
			_protect()
			var gy: float = float(s.get("GROUND_Y"))
			var kinds: Array = [0, 1, 4, 3, 7, 6, 5, 2]
			for i in kinds.size():
				var k: int = int(kinds[i])
				if id == "lineup_elite":
					GameState.playground_active = true
					GameState.debug_force_elite = true
				var e: Node = s.call("_spawn_enemy", k, Vector2(890.0 + float(i) * 56.0, gy if k != 2 else gy - 44.0))
				GameState.playground_active = false
				GameState.debug_force_elite = false
				if e != null:
					e.set("harmless", true)
					e.set_physics_process(false)
			await _frames(2)
			# 한 번 바닥에 내려놓는다. 그래야 그림이 공중이 아니라 서 있는 자세를 잡는다.
			for e in get_tree().get_nodes_in_group("enemy"):
				if int(e.get("enemy_type")) != 2:
					var body: CharacterBody2D = e as CharacterBody2D
					body.velocity = Vector2(0.0, 120.0)
					body.move_and_slide()
					body.velocity = Vector2.ZERO
			var p := _player()
			if p != null:
				p.global_position = Vector2(838.0, gy)
				p.reset_physics_interpolation()
			await _frames(14)
			_hide_layers(s)
			var cam := _zoom_cam(Vector2(1064.0, gy - 50.0), 2.5)
			await _frames(3)
			await _save(id)
			cam.queue_free()
			await _clean(s)
		"style_family":
			await _style_family()
		"style_small":
			await _style_small()
		"intro_sentinel":
			GameState.boss_intro_seen_run = false
			var s := _stage("route_lab", 8)
			GameState.boss_intro_seen_run = false
			var ages: Array = [24, 60, 96, 130, 190, 250, 420, 700, 1000, 1330, 1400, 1460]
			var now: int = 0
			for i in ages.size():
				await _frames(int(ages[i]) - now)
				now = int(ages[i])
				await _save("intro_%02d" % i)
			await _clean(s)
		"lineup_marks":
			# 왼쪽부터 황금 개체 둘, 다른 적의 모습을 쓴 적 둘(방패병이 정찰병으로, 정찰병이 호출병으로), 막 맞은 적 셋이다.
			var s := _stage("route_back_alley", 1)
			await _frames(12)
			_remove_enemies()
			_protect()
			var gy: float = float(s.get("GROUND_Y"))
			var plan: Array = [[0, -1, "shiny"], [1, -1, "shiny"], [4, 0, ""], [0, 6, ""], [4, -1, "hurt"], [0, -1, "hurt"], [2, -1, "hurt"]]
			var made: Array = []
			for i in plan.size():
				var one: Array = plan[i]
				var k: int = int(one[0])
				var e: Node = s.call("_spawn_enemy", k, Vector2(880.0 + float(i) * 62.0, gy if k != 2 else gy - 44.0), -1, int(one[1]))
				e.set("harmless", true)
				e.set_physics_process(false)
				if str(one[2]) == "shiny":
					e.set("shiny", true)
				if str(one[2]) == "hurt":
					e.set("hp", 9)
				made.append(e)
			await _frames(2)
			for e in made:
				if int(e.get("enemy_type")) != 2:
					var body: CharacterBody2D = e as CharacterBody2D
					body.velocity = Vector2(0.0, 120.0)
					body.move_and_slide()
					body.velocity = Vector2.ZERO
			await _frames(20)
			_hide_layers(s)
			var cam := _zoom_cam(Vector2(1064.0, gy - 50.0), 2.5)
			await _frames(3)
			for i in plan.size():
				if str((plan[i] as Array)[2]) == "hurt":
					(made[i] as Node).call("take_damage", 1, -1)
			await _frames(2)
			await _save(id)
			cam.queue_free()
			await _clean(s)
		"lineup_player":
			# 요원 · 맨몸과 스킬 부착물 전부를 나란히(왼쪽 = 기본).
			var s := _stage("route_back_alley", 1)
			await _frames(12)
			_remove_enemies()
			_protect()
			var gy: float = float(s.get("GROUND_Y"))
			var p := _player()
			for i in 4:
				var holder := Node2D.new()
				holder.position = Vector2(980.0 + float(i) * 70.0, gy)
				s.add_child(holder)
				var v: Node2D = CharacterArt.build_player(holder)
				if i > 0:
					var sk: Dictionary = {}
					for line in ["fire_boost", "multishot", "explosive", "glide", "dash_boost", "hp", "barrier"]:
						sk[line] = i
					CharacterArt.attach_player_skill_parts(v.get_node("Torso") as Node2D, sk)
			if p != null:
				p.global_position = Vector2(900.0, gy)
				p.reset_physics_interpolation()
			await _frames(14)
			_hide_layers(s)
			var cam := _zoom_cam(Vector2(1050.0, gy - 40.0), 3.4)
			await _frames(3)
			await _save(id)
			cam.queue_free()
			await _clean(s)
		"film_agent":
			var s := _stage("route_back_alley", 1)
			await _frames(20)
			_remove_enemies()
			var p := _player()
			p.global_position = Vector2(900.0, float(s.get("GROUND_Y")))
			p.reset_physics_interpolation()
			await _frames(10)
			_hide_layers(s)
			# 오른쪽 달리기, 점프, 달리며 사격, 대시, 멈춰 사격, 왼쪽으로 돌아 달리기
			var keys: Dictionary = {
				1: ["+move_right"], 34: ["+jump"], 40: ["-jump"], 92: ["+attack"], 96: ["-attack"], 116: ["+dash"], 118: ["-dash"],
				140: ["-move_right"], 158: ["+attack"], 160: ["-attack"], 176: ["+move_left"], 206: ["-move_left"],
			}
			await _film(id, [[p, 40, 5, func(f: int) -> void:
				for k in keys.get(f, []):
					if str(k).begins_with("+"):
						Input.action_press(str(k).substr(1))
					else:
						Input.action_release(str(k).substr(1))]], 8, Vector2i(160, 136), 1.6)
			await _clean(s)
		"film_parting", "film_parting_lo":
			_fresh(14)
			GameState.disposal_choice = GameState.DISPOSAL_LEAVE
			GameState.rival_locks_broken = 2
			GameState.held = {"train": 1, "steam": 1, "gun": 1} if id == "film_parting" else {"train": 2, "steam": 2, "gun": 2}
			GameState.record_route_choice(_route("route_escape_leave"), "")
			GameState.current_segment = 2
			seed(SEED)
			var s := _scene(STAGE_SCENE)
			await _frames(30)
			var p := _player()
			var room: CutParting = s.get("hall") as CutParting
			var at: Array = [4640.0, 3300.0, 2420.0, 1950.0, 1500.0, 1180.0, 980.0, 700.0]
			var n: int = 0
			for i in 3000:
				Input.action_press("move_left")
				if p.is_on_floor() and p.is_on_wall():
					Input.action_press("jump")
				elif p.velocity.y > 0.0:
					Input.action_release("jump")
				await _frames(1)
				if n < at.size() and p.global_position.x < float(at[n]):
					await _save("%s_%02d" % [id, n])
					n += 1
				if room.part == CutParting.CUT:
					break
			for wait: int in [4, 30]:            # 끊긴 바로 다음과 반 초 뒤
				await _frames(wait)
				await _save("%s_%02d" % [id, n])
				n += 1
			for i in 400:
				if bool(s.get("goal_reached")):
					break
				await _frames(1)
			Input.action_release("move_left")
			Input.action_release("jump")
			await _frames(70)                    # 요원이 나간 뒤의 빈 골목
			await _save("%s_%02d" % [id, n])
			await _clean(s)
		"film_ending_leave":             # 잔류 엔딩을 처음부터 끝까지. 임무를 처음 받을 때의 화면으로 돌아오는 것을 본다
			_fresh(14)
			GameState.disposal_choice = GameState.DISPOSAL_LEAVE
			GameState.hold(GameState.DEVICES, 1)
			GameState.debug_preview_run = true
			var n := _scene("res://scenes/ending.tscn")
			for i in 30:
				await _frames(40)
				await _save("%s_%02d" % [id, i])
				if bool(n.get("sequence_complete")) and i > 4:
					await _frames(70)
					await _save(id + "_done")
					break
			await _clean(n)
			GameState.debug_preview_run = false
			GameState.disposal_choice = ""
		"film_jab":                      # 요원이 붙은 적을 개머리로 치는 것. 서서, 달리며, 떠서
			var s := _stage("route_back_alley", 1)
			await _frames(20)
			_remove_enemies()
			_protect()
			_hide_layers(s)
			var gy: float = float(s.get("GROUND_Y"))
			var p := _player()
			var rows: Array = []
			for one: Array in [[0.0, 0.0], [240.0, 0.0], [0.0, -60.0]]:
				rows.append([func() -> Node2D:
					_remove_enemies()
					p.global_position = Vector2(900.0, gy + float(one[1]))
					p.velocity = Vector2(float(one[0]), 0.0)
					p.reset_physics_interpolation()
					var e: Enemy = (s.get("waves") as StageWaves)._spawn_enemy(0, Vector2(938.0, gy), -1, -1, false, true, {"elite": true}) as Enemy
					e.harmless = false
					return p,
					18, 1, func(f: int) -> void:
						p.set("facing", 1)
						if f == 3:
							p.call("_jab"), Vector2(916.0, gy - 34.0 + float(one[1]) * 0.5)])
			await _film(id, rows, 9, Vector2i(240, 236), 3.0)
			await _clean(s)
		"film_strike":
			var s := _stage("route_back_alley", 1)
			await _frames(20)
			_remove_enemies()
			_protect()
			_hide_layers(s)
			var gy: float = float(s.get("GROUND_Y"))
			var p := _player()
			var rows: Array = []
			for one: Array in [[{"ace": false}, 38.0, 26], [{"swarm": true}, 38.0, 26], [{"ace": true}, 38.0, 32], [{"elite": true}, 38.0, 32], [{"ace": false}, 150.0, 48]]:
				GameState.shiny_met = true
				rows.append([func() -> Node2D:
					_remove_enemies()
					EnemyTurns._struck_at = -9999
					p.global_position = Vector2(900.0, gy)
					p.reset_physics_interpolation()
					var e: Enemy = (s.get("waves") as StageWaves)._spawn_enemy(0, Vector2(900.0 + float(one[1]), gy), -1, -1, false, true, one[0]) as Enemy
					e.senses.rouse()
					return e,
					18, 2, func(_f: int) -> void:
						p.set("facing", 1), Vector2(916.0, gy - 34.0), one[2]])
			await _film(id, rows, 9, Vector2i(240, 236), 3.0)
			await _clean(s)
		"film_jump":
			await _film_jump(id)
		"shot_look":
			await _shot_look(id)
		"cable_glow":
			await _cable_glow(id)
		"film_enemies", "film_enemies2":
			var s := _stage("route_back_alley", 1)
			await _frames(20)
			_remove_enemies()
			_protect()
			var gy: float = float(s.get("GROUND_Y"))
			var p := _player()
			_hide_layers(s)
			# 종류, 요원과의 거리, 띄울 높이, 표본 간격, 쓰러뜨릴 프레임
			var cast: Array = [[0, 200.0, 0.0, 16, 210], [0, 420.0, 0.0, 14, 190], [1, 420.0, 0.0, 12, 160], [2, 150.0, -150.0, 12, 150]] \
					if id == "film_enemies" else [[3, 260.0, 0.0, 12, 60], [3, 150.0, 0.0, 9, 9999], [4, 120.0, 0.0, 12, 150], [6, 330.0, 0.0, 14, 190]]
			var rows: Array = []
			for one in cast:
				var c: Array = one
				rows.append([func() -> Node2D:
					_remove_enemies()
					p.global_position = Vector2(900.0, gy)
					p.reset_physics_interpolation()
					return s.call("_spawn_enemy", int(c[0]), Vector2(900.0 + float(c[1]), gy + float(c[2]))) as Node2D,
					16, int(c[3]), func(f: int) -> void:
						if f == int(c[4]):
							for e in get_tree().get_nodes_in_group("enemy"):
								(e as Node).call("take_damage", 99, 1)])
			await _film(id, rows, 8, Vector2i(160, 112), 1.5)
			await _clean(s)
		"film_robots":
			# 경비 로봇과 대형 로봇이 걷고, 겨눠 쏘고, 쓰러져 꺼진다. 셋째 줄은 떼의 앞장으로 뛰어내려 무릎으로 받는 모습이다
			var s := _stage("route_back_alley", 1)
			await _frames(20)
			_remove_enemies()
			_protect()
			var gy: float = float(s.get("GROUND_Y"))
			var p := _player()
			_hide_layers(s)
			var rows: Array = []
			for one: Array in [["ace", 10, 90], ["elite", 10, 90], ["elite", 4, 9999]]:
				rows.append([func() -> Node2D:
					_remove_enemies()
					p.global_position = Vector2(900.0, gy)
					p.reset_physics_interpolation()
					var falls: bool = int(one[1]) == 4
					var e: Enemy = (s as Stage).waves._spawn_enemy(0, Vector2(1150.0, gy - 700.0 if falls else gy), -1, -1, false, true, {str(one[0]): true})
					if falls:
						CutWire.of(s, e, gy - 700.0).pace = StageRush.PACE
					return e,
					32 if int(one[1]) == 4 else 16, int(one[1]), func(f: int) -> void:
						if f == int(one[2]):
							for e in get_tree().get_nodes_in_group("enemy"):
								(e as Node).call("take_damage", 99, 1)])
			await _film(id, rows, 8, Vector2i(160, 150), 1.5)
			await _clean(s)
		"film_drop":
			# 떼의 경비가 천장에서 줄을 타고 내려와 선다. 줄은 발이 닿으면 풀려 위로 말려 올라간다
			var s := _stage("route_back_alley", 1)
			await _frames(20)
			_remove_enemies()
			_protect()
			var gy: float = float(s.get("GROUND_Y"))
			var p := _player()
			_hide_layers(s)
			p.global_position = Vector2(1060.0, gy)
			p.reset_physics_interpolation()
			var e: Enemy = (s as Stage).waves._spawn_enemy(0, Vector2(1310.0, gy - 330.0), -1, -1, false, true, {"swarm": true})
			CutWire.of(s, e, gy - 700.0).pace = StageRush.PACE
			await _film(id, [[e, 14, 6, func(_f: int) -> void: pass, Vector2(1310.0, gy - 130.0)]], 7, Vector2i(260, 660), 2.6)
			await _clean(s)
		"film_grenade":
			# 유탄병이 팔을 들고, 던지고, 터질 때까지. 위의 세 줄은 보통 개체이고 아래 세 줄은 두 발을 던지는 정예다.
			var s := _stage("route_back_alley", 1)
			await _frames(20)
			_remove_enemies()
			_protect()
			_hide_layers(s)
			var gy: float = float(s.get("GROUND_Y"))
			var p := _player()
			var mid := Node2D.new()
			mid.position = Vector2(1080.0, gy - 70.0)
			s.add_child(mid)
			var rows: Array = []
			for strong in [false, true]:
				rows.append([func() -> Node2D:
					_remove_enemies()
					p.global_position = Vector2(900.0, gy)
					p.reset_physics_interpolation()
					GameState.playground_active = strong
					GameState.debug_force_elite = strong
					var g: Node = s.call("_spawn_enemy", 7, Vector2(1290.0, gy))
					GameState.playground_active = false
					GameState.debug_force_elite = false
					((g as Enemy).senses as EnemySenses).rouse()
					return mid,
					9, 11, func(_f: int) -> void: pass])
			await _film(id, rows, 3, Vector2i(560, 250), 1.0)
			await _clean(s)
		"film_shard":
			# 첫 두 줄은 가까이에서 잡은 적이 네 번째 회복 조각을 내고 그것이 체력 한 칸이 될 때까지, 다음 두 줄은 대시로 탄을 흘려보낼 때다.
			var s := _stage("route_back_alley", 1)
			await _frames(20)
			_remove_enemies()
			_hide_layers(s)
			var gy: float = float(s.get("GROUND_Y"))
			var p := _player()
			var mid := Node2D.new()
			s.add_child(mid)
			var ready_at := func(x: float) -> void:
				_remove_enemies()
				p.global_position = Vector2(900.0, gy)
				p.reset_physics_interpolation()
				mid.global_position = Vector2(x, gy - 24.0)
			await _film(id, [[func() -> Node2D:
					ready_at.call(960.0)
					GameState.player_hp = 1
					GameState.heal_shards = 3
					(s.call("_spawn_enemy", 0, Vector2(1010.0, gy)) as Node).set("harmless", true)
					return mid,
					18, 4, func(f: int) -> void:
						if f == 6:
							for e in get_tree().get_nodes_in_group("enemy"):
								(e as Node).call("take_damage", 99, 1)],
				[func() -> Node2D:
					ready_at.call(920.0)
					GameState.player_hp = 3
					GameState.heal_shards = 1
					var b := EnemyBullet.new()
					b.velocity = Vector2(-EnemyBullet.BASE_SPEED, 0.0)
					b.position = Vector2(1080.0, gy - 26.0)
					s.add_child(b)
					return mid,
					18, 2, func(f: int) -> void:
						if f == 18:
							p.set("facing", 1)
							p.call("_try_dash")]], 9, Vector2i(210, 170), 1.5)
			await _clean(s)
		"hud_shards":
			# 왼쪽 위 판. 조각 0~4개, 막 하나 얻은 순간, 체력이 한 칸 남았을 때.
			var s := _stage("route_back_alley", 1)
			await _frames(20)
			_remove_enemies()
			_protect()
			var cut := Vector2i(300, 130)
			var sheet := Image.create(cut.x * 4, cut.y * 2, false, Image.FORMAT_RGBA8)
			for i in 8:
				GameState.player_hp = 1 if i == 6 else 3
				GameState.player_max_hp = 5 if i == 7 else 3
				GameState.heal_shards = [0, 1, 2, 3, 4, 2, 2, 3][i]
				await _frames(40)
				if i == 5:
					GameState.gain_heal_shard()
					await _frames(4)
				await RenderingServer.frame_post_draw
				var img: Image = get_viewport().get_texture().get_image()
				img.convert(Image.FORMAT_RGBA8)
				sheet.blit_rect(img, Rect2i(Vector2i.ZERO, cut), Vector2i((i % 4) * cut.x, (i / 4) * cut.y))
			if sheet.save_png("%s/%s.png" % [_out, id]) == OK:
				_saved += 1
			await _clean(s)
		"film_death":
			var s := _stage("route_back_alley", 1)
			await _frames(20)
			_remove_enemies()
			var p := _player()
			p.global_position = Vector2(900.0, float(s.get("GROUND_Y")))
			p.reset_physics_interpolation()
			await _frames(10)
			s.set("death_transition_enabled", false)
			await _film(id, [[p, 16, 4, func(f: int) -> void:
				if f == 6:
					GameState.player_hp = 1
					p.set("invuln", 0.0)
					p.call("take_hit", 1)]], 8, Vector2i(160, 136), 1.6)
			await _clean(s)
		"film_sentinel":
			# 급습, 돌진(예고부터), 증기에 맞아 떨어짐, 자폭 카운트다운을 차례로 찍는다.
			var s := _stage("route_lab", 8)
			await _frames(30)
			_protect()
			_hide_layers(s)
			var sd: Node = s.get("sentinel_director")
			sd.set("_boss_intro_skip", true)
			var b: Node2D = sd.get("boss") as Node2D
			b.set("intro_hold", false)
			var p := _player()
			p.global_position = Vector2(1290.0, 930.0)
			await _frames(20)
			var steps: Array = [["_begin_lunge", 14], ["_begin_sweep", 13], ["scald", 30], ["_arm_self_destruct", 30]]
			var rows: Array = []
			for one in steps:
				var c: Array = one
				rows.append([b, 8, int(c[1]), func(f: int) -> void:
					if f == 1 and is_instance_valid(b):
						if str(c[0]) == "scald":
							b.call("scald", b.global_position.x)
						else:
							b.call(str(c[0]))])
			await _film(id, rows, 4, Vector2i(320, 236), 1.0)
			await _clean(s)
		"film_sentinel_near":
			var s := _stage("route_lab", 8)
			await _frames(30)
			_protect()
			_hide_layers(s)
			var sd: Node = s.get("sentinel_director")
			sd.set("_boss_intro_skip", true)
			var b: Node2D = sd.get("boss") as Node2D
			b.set("intro_hold", false)
			var p := _player()
			var pose := func(at: Vector2, body: Vector2) -> void:
				p.global_position = at
				p.set("velocity", Vector2.ZERO)
				b.global_position = body
				b.set("touch_cd", 100.0)
				b.set("bomb_cd", 100.0)
			var rows: Array = [
				[b, 3, 34, func(f: int) -> void:
					if f == 0:
						pose.call(Vector2(1130.0, 510.0), Vector2(1060.0, 500.0))],
				[b, 3, 30, func(f: int) -> void:
					if f == 0:
						pose.call(Vector2(1080.0, 510.0), Vector2(1110.0, 500.0))
						b.call("_begin_sweep")],
				[b, 3, 16, func(f: int) -> void:
					if f == 0:
						b.call("_cancel_sweep")
						pose.call(Vector2(1330.0, 940.0), Vector2(1290.0, 700.0))
						b.call("_begin_lunge")
						b.set("_lunge_target", Vector2(1290.0, 948.0))
						b.set("_sweep_t", 0.0)
					if f == 14:
						Input.action_press("move_left")
					if f == 40:
						Input.action_release("move_left")],
				[b, 3, 30, func(f: int) -> void:
					if f == 0:
						b.call("_cancel_sweep")
						pose.call(Vector2(1000.0, 1215.0), Vector2(1080.0, 1150.0))
						b.call("_arm_self_destruct")]]
			await _film(id, rows, 3, Vector2i(500, 330), 1.0)
			await _clean(s)
		"film_faces":
			await _film_faces(id)
		"boss_sentinel":
			var s := _stage("route_lab", 8)
			await _frames(30)
			_protect()
			var sd: Node = s.get("sentinel_director")
			if sd != null:
				sd.set("_boss_intro_skip", true)
				var b: Node = sd.get("boss")
				if b != null:
					b.set("intro_hold", false)
					b.call("_transition_to", 2)
			var p := _player()
			if p != null:
				p.global_position = Vector2(1290.0, 930.0)
			await _frames(110)
			await _save(id)
			await _clean(s)

# 봇이 실제로 싸우는 장면을 방마다 네 번 찍는다. 화면 안의 적과 탄이 많은 순간을 고르고, 안 나오면 기준을 조금씩 낮춘다.
# 자세를 하나씩 만들어 찍는 표로는 보이지 않는, 몸과 이펙트와 배경이 겹쳤을 때의 모습을 본다.
const FIGHT_SHOTS: int = 4

# led 면 대형 로봇이 앞장선 떼가 오는 선 앞에서 시작하고, 그 로봇이 화면에 있을 때만 찍는다.
func _fight(id: String, rid: String, led: bool = false) -> void:
	var at: int = 1
	for i in 15:
		if RouteData._stage_in_range(_route(rid), i):
			at = i
			break
	var s := _stage(rid, at)
	for pair in [["fire_boost", 1], ["multishot", 1], ["explosive", 1], ["dash", 1], ["double_jump", 1]]:
		GameState.skills[str((pair as Array)[0])] = int((pair as Array)[1])
	if led:
		for row: Dictionary in (s.get("_map_data") as Dictionary).get("rush", []):
			if (row["men"] as Array).any(func(m: Variant) -> bool: return m is Dictionary and (m as Dictionary).has("elite")):
				_player().global_position = Vector2(float(row["x"]) - 60.0, float(s.get("GROUND_Y")) - 2.0)
				_player().reset_physics_interpolation()
				break
	GameState.bot_headless = true
	var bot := BotDriver.new()
	bot.setup(s)
	add_child(bot)
	var shot: int = 0
	var rest: int = 60
	var need: float = 8.0
	for f in 2400:
		await _frames(1)
		if not is_instance_valid(s) or bool(s.get("goal_reached")) or shot >= FIGHT_SHOTS:
			break
		GameState.player_xp = 0
		GameState.player_hp = GameState.player_max_hp
		rest -= 1
		RenderingServer.render_loop_enabled = rest < 12      # 찍기 직전에만 그려서 오래 걸리지 않게 한다
		if rest > 0:
			continue
		need = maxf(2.0, need - 0.04)
		if led and not get_tree().get_nodes_in_group("enemy").any(func(e: Node) -> bool: return e.get("elite") == true and (e as Enemy).on_screen(-60.0) and (e as Enemy).is_on_floor()):
			continue
		if _busy() >= need:
			shot += 1
			await _save("%s_%d" % [id, shot])
			rest = 90
			need = 8.0
	RenderingServer.render_loop_enabled = true
	bot.stop()
	bot.queue_free()
	GameState.bot_headless = false
	await _clean(s)

# 보스전은 붐비는 때를 고르지 않고 2.5초마다 여덟 번 찍는다. 봇이 이기거나 문이 열리면 거기서 끝낸다.
func _boss_fight(id: String, s: Node) -> void:
	for pair in [["fire_boost", 2], ["multishot", 1], ["dash", 2], ["double_jump", 1], ["barrier", 1]]:
		GameState.skills[str((pair as Array)[0])] = int((pair as Array)[1])
	GameState.bot_headless = true
	GameState.player_max_hp = 6
	var bot := BotDriver.new()
	bot.setup(s)
	add_child(bot)
	for f in 1260:
		await _frames(1)
		if not is_instance_valid(s) or bool(s.get("goal_reached")):
			break
		GameState.player_xp = 0
		GameState.player_hp = GameState.player_max_hp
		RenderingServer.render_loop_enabled = f % 150 > 135
		if f > 0 and f % 150 == 0:
			RenderingServer.render_loop_enabled = true
			await _save("%s_%d" % [id, floori(f / 150.0)])
	RenderingServer.render_loop_enabled = true
	bot.stop()
	bot.queue_free()
	GameState.bot_headless = false
	await _clean(s)

# 지금 화면이 얼마나 붐비는가. 적 하나에 1, 적의 탄 하나에 2, 요원의 탄 하나에 1.
# 요원을 높은 발판에 세우고, 밑의 적이 움직이기 시작하면 카메라를 세워 두고 찍는다. 발판은 여기서 세운 회색 판이다.
func _film_jump(id: String) -> void:
	# 이름, 발판의 높이와 왼쪽 끝과 너비, 요원의 x, 적의 x, 로봇인가, 표본 간격, 적의 종류, 떼인가
	for one: Array in [["shot", 110.0, 1000.0, 130.0, 1060.0, 1300.0, false, 4, 0, false], ["hop", 80.0, 900.0, 420.0, 960.0, 1290.0, false, 4, 0, false],
			["wire", 150.0, 900.0, 380.0, 960.0, 1300.0, false, 5, 0, false], ["robot", 150.0, 900.0, 420.0, 960.0, 1290.0, true, 4, 0, false],
			["wire_mask", 172.0, 900.0, 380.0, 960.0, 1300.0, false, 5, 0, true], ["wire_bomber", 150.0, 900.0, 380.0, 960.0, 1300.0, false, 5, 3, false]]:
		var s := _stage("route_back_alley", 1)
		await _frames(20)
		_remove_enemies()
		_protect()
		_hide_layers(s)
		var gy: float = float(s.get("GROUND_Y"))
		var plank := StaticBody2D.new()
		plank.add_to_group("platform")
		plank.collision_layer = 1
		var cs := CollisionShape2D.new()
		cs.shape = RectangleShape2D.new()
		(cs.shape as RectangleShape2D).size = Vector2(float(one[3]), 24.0)
		cs.one_way_collision = true
		cs.position = Vector2(float(one[3]) * 0.5, 12.0)
		plank.add_child(cs)
		var look := ColorRect.new()
		look.color = Color(0.42, 0.45, 0.50)
		look.size = Vector2(float(one[3]), 9.0)
		plank.add_child(look)
		plank.position = Vector2(float(one[2]), gy - float(one[1]))
		s.add_child(plank)
		var p := _player()
		p.global_position = Vector2(float(one[4]), gy - float(one[1]))
		GameState.shiny_met = true
		var e: Enemy = (s.get("waves") as StageWaves)._spawn_enemy(int(one[8]), Vector2(float(one[5]), gy), -1, -1, false, true, {"swarm": true} if bool(one[9]) else {"ace": bool(one[6])}) as Enemy
		e.senses.rouse()
		var foot := e.behavior.get("foot") as EnemyFooting
		for f in 400:
			await _frames(1)
			if (bool(e.behavior.get("raised")) if str(one[0]) == "shot" else foot.step != EnemyFooting.Step.NONE):
				break
		await _film("%s_%s" % [id, one[0]], [[e, 18, int(one[7]), func(_f: int) -> void: pass, Vector2(e.global_position.x - 30.0, gy - float(one[1]) * 0.5 - 40.0)]], 6, Vector2i(300, 440), 1.7)
		await _clean(s)

# 적의 탄이 뒤의 그림에서 갈라져 보이는가. 다섯 자리에서 탄이 없는 사진과 있는 사진을 함께 찍는다. 줄마다 자리가 하나이고,
# 칸은 탄 없음, 정찰병의 탄, 조준병의 탄이다. 색의 차이는 tools/shot_look.py 가 잰다.
func _shot_look(id: String) -> void:
	const CELL := Vector2i(300, 150)
	const ZOOM: float = 5.0
	var sheet := Image.create(CELL.x * 3, CELL.y * 5, false, Image.FORMAT_RGBA8)
	for i in 5:
		var rid: String = ["route_blackout", "route_lab", "route_back_alley", "route_back_alley", "route_back_alley"][i]
		var s := _stage(rid, [9, 7, 1, 1, 1][i])
		await _frames(20)
		_remove_enemies()
		_protect()
		_hide_layers(s)
		_hide_cables(s)
		var gy: float = float(s.get("GROUND_Y"))
		var p := _player()
		p.global_position = Vector2(700.0, gy)
		var at := Vector2(1000.0, gy - 31.0)
		var cam := _zoom_cam(at, ZOOM)
		await _frames(8)
		match i:
			2:
				GameState.shiny_met = true
				var e: Enemy = (s.get("waves") as StageWaves)._spawn_enemy(0, Vector2(at.x + 2.0, gy), -1, -1, false, true, {"ace": false}) as Enemy
				e.harmless = true
				await _frames(12)
				cam.global_position.x = e.global_position.x
			4:
				var c: CutCable = CutCable.of([at + Vector2(-500.0, 0.0), at + Vector2(-90.0, 0.0), at + Vector2(500.0, 0.0)], 1)
				c.tint = CutCable.CYAN
				c.rush = 1.0
				s.add_child(c)
				await _frames(30)
		at.x = cam.global_position.x
		s.process_mode = Node.PROCESS_MODE_PAUSABLE
		get_tree().paused = i != 3
		for k in 3:
			var b: EnemyBullet = null
			if k > 0:
				b = EnemyBullet.new()
				b.velocity = Vector2(-1.0, 0.0)
				b.muzzle_flash = false
				b.ace = k == 2
				b._flown = 400.0
				b.global_position = at
				s.add_child(b)
				b.set_process(false)
			if i == 3:
				Fx.muzzle(s, at + Vector2(14.0, 0.0), Vector2.LEFT, Fx.ENEMY_FLASH, 1.0)
			for w in 2:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img: Image = get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(img, Rect2i(Vector2i(img.get_width(), img.get_height()) / 2 - CELL / 2, CELL), Vector2i(k * CELL.x, i * CELL.y))
			if b != null:
				b.free()
		get_tree().paused = false
		cam.queue_free()
		await _clean(s)
	if sheet.save_png("%s/%s.png" % [_out, id]) == OK:
		_saved += 1

# 케이블의 빛이 얼마나 오르내리는가. 한가할 때와 달아오를 때, 보라와 하늘빛을 4초 동안 재어 한 점의 밝기와 1초에 밝아지는 횟수를 적는다.
func _cable_glow(id: String) -> void:
	var s := _stage("route_back_alley", 1)
	await _frames(20)
	_remove_enemies()
	_protect()
	_hide_layers(s)
	_hide_cables(s)
	var gy: float = float(s.get("GROUND_Y"))
	var at := Vector2(1000.0, gy - 90.0)
	_player().global_position = Vector2(600.0, gy)
	var cam := _zoom_cam(at, 3.0)
	var strip := Image.create(960, 4 * 6 * 40, false, Image.FORMAT_RGBA8)
	var line: int = 0
	var said := FileAccess.open("%s/%s.txt" % [_out, id], FileAccess.WRITE)
	for tint: Color in [CutCable.VIOLET, CutCable.CYAN]:
		for rush: float in [0.0, 1.0]:
			var c: CutCable = CutCable.of([at + Vector2(-700.0, 0.0), at + Vector2(-420.0, 0.0), at + Vector2(700.0, 0.0)], 1)
			c.tint = tint
			c.rush = rush
			s.add_child(c)
			await _frames(20)
			var seen: Array = [[], [], []]
			for f in 240:
				await _frames(1)
				await RenderingServer.frame_post_draw
				var img: Image = get_viewport().get_texture().get_image()
				var mid := Vector2i(img.get_width(), img.get_height()) / 2
				for k in 3:
					var sum: float = 0.0
					for y in range(-24, 25, 3):
						sum += img.get_pixelv(mid + Vector2i((k - 1) * 260, y)).get_luminance()
					(seen[k] as Array).append(sum / 17.0)
				if f % 6 == 0 and f < 36:
					img.convert(Image.FORMAT_RGBA8)
					strip.blit_rect(img, Rect2i(mid - Vector2i(480, 20), Vector2i(960, 40)), Vector2i(0, (line * 6 + f / 6) * 40))
			for k in 3:
				var v: Array = seen[k]
				var lo: float = v.min()
				var hi: float = v.max()
				var ups: int = 0
				var up: bool = v[0] > (lo + hi) * 0.5
				for x: float in v:
					var now: bool = x > (lo + hi) * 0.5
					ups += 1 if now and not up else 0
					up = now
				var step: float = 0.0
				for n in range(1, v.size()):
					step = maxf(step, absf(float(v[n]) - float(v[n - 1])))
				said.store_line("%s rush %.0f 자리 %d 밝기 %.3f ~ %.3f, 1초에 %.2f번, 한 프레임에 가장 크게 바뀐 폭 %.3f" % ["보라" if tint == CutCable.VIOLET else "하늘빛", rush, k, lo, hi, float(ups) / 4.0, step])
			c.queue_free()
			await _frames(2)
			line += 1
	cam.queue_free()
	if strip.save_png("%s/%s.png" % [_out, id]) == OK:
		_saved += 1
	await _clean(s)

func _busy() -> float:
	var view: Rect2 = Rect2(Vector2(60.0, 60.0), get_viewport().get_visible_rect().size - Vector2(120.0, 120.0))
	var sum: float = 0.0
	for pair in [["enemy", 1.0], ["enemy_bullet", 2.0], ["player_bullet", 1.0]]:
		for n in get_tree().get_nodes_in_group(str((pair as Array)[0])):
			if n is Node2D and view.has_point((n as Node2D).get_global_transform_with_canvas().origin):
				sum += float((pair as Array)[1])
	return sum

func _stage_bare() -> Node:
	return _stage("route_back_alley", 1)

func _nearest_enemy(p: Node2D) -> Node2D:
	var best: Node2D = null
	if p == null:
		return null
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is Node2D and int(e.get("enemy_type")) == 0:
			if best == null or p.global_position.distance_to((e as Node2D).global_position) < p.global_position.distance_to(best.global_position):
				best = e as Node2D
	return best
