extends Node

# 적 시나리오 하니스(2026-12-22 신설). 봇 궤적(SimTrace)에 잘 안 나오는 적 행동을 빈 무대에서 직접 일으킨다.
# 호출병 증원, 둥지 저격, 엘리트 변형, 위장과 시선 거짓, 농성 사냥, 열차 대피, 방패병 호위와 방패 막기가 여기 있다.
# 진짜 Enemy.gd 와 대본대로 움직이는 가짜 요원을 돌리면서 물리 프레임마다 상태를 텍스트로 적는다.
# Enemy.gd 나 scripts/enemy/ 를 옮기기만 했다면 고치기 전과 후의 파일이 글자까지 같아야 한다.
# 줄마다 난수를 하나 뽑아 적으므로 난수 순서가 한 번이라도 어긋나면 그 프레임부터 바로 드러난다.
#
# 실행: godot --headless --path . --audio-driver Dummy --fixed-fps 60 tools/enemy_scenarios.tscn
# 환경 변수:
#   SCEN_OUT=<절대 경로>        저장 폴더(기본 user://enemy_scenarios)
#   SCEN_ONLY=patrol_roam,drone  이름이 이걸로 시작하는 시나리오만
#   SCEN_SHOTS=60               그 프레임 간격으로 화면도 찍는다(hidden_desktop.py 로 띄워야 그림이 나온다)
# 비교: diff -rq <전> <후>, 그림은 python tools/map_shots.py diff <전> <후>

const SEED: int = 20261222
const FLOOR_Y: float = 600.0
const ENEMY_SCRIPT: String = "res://scripts/Enemy.gd"
const ALL_IDS: Array = ["patrol", "sniper", "drone", "bomber", "shield", "jammer", "elite", "caller"]

const PATROL: int = 0
const SNIPER: int = 1
const DRONE: int = 2
const BOMBER: int = 3
const SHIELD: int = 4
const JAMMER: int = 5
const CALLER: int = 6

const CASES: Array = [
	"patrol_roam", "patrol_engage", "patrol_engage_elite", "patrol_elite_cut", "patrol_high_ground",
	"patrol_wall_charge", "patrol_feign", "patrol_hunt", "patrol_shelter", "patrol_shelter_charge", "patrol_escort",
	"sniper_stand", "sniper_dodge", "sniper_walk", "sniper_cover", "sniper_nest", "sniper_elite", "sniper_leaves",
	"drone_bomb", "drone_elite", "drone_roof",
	"bomber_chase", "bomber_elite", "bomber_stops", "bomber_hunt",
	"shield_turn", "shield_damage", "shield_damage_act4", "shield_damage_act5", "shield_elite", "shield_hunt", "shield_touch",
	"jammer", "caller_summon", "caller_flee", "caller_cut", "caller_late_death",
	"disguise_walk", "disguise_warm", "disguise_hit", "disguise_act",
	"row_harmless", "row_shiny", "row_elite", "row_act4", "row_act5",
	"pressure", "encounter", "no_player", "player_gone", "no_stage", "snap", "boss_minion", "leave_tree",
]

# 종류별로 적을 상태. [적는 이름, 행동 객체 쪽 이름]이고, 행동 객체에 없으면 Enemy 에서 적는 이름으로 찾는다.
const STATE_KEYS: Dictionary = {
	PATROL: [["patrol_state", "state"], ["patrol_state_timer", "state_timer"], ["patrol_fire_armed", "fire_armed"],
		["_feigning", "feigning"], ["edge_flip_cd", "edge_flip_cd"], ["wall_flip_cd", "wall_flip_cd"]],
	SNIPER: [["fire_timer", "fire_timer"], ["aim_los_clear", "aim_los_clear"], ["aim_lock_point", "aim_lock_point"],
		["_sniper_home_x", "home_x"]],
	DRONE: [["drone_bomb_cd", "bomb_cd"]],
	BOMBER: [["bomber_state", "state"], ["bomber_state_timer", "state_timer"], ["edge_flip_cd", "edge_flip_cd"]],
	SHIELD: [["shield_dir_lock_timer", "dir_lock_timer"]],
	JAMMER: [],
	CALLER: [["caller_cycle_t", "cycle_t"], ["caller_charging", "charging"], ["caller_charge_t", "charge_t"],
		["caller_calls", "caller_calls"]],
}
const COMMON_KEYS: Array = ["dir", "touch_cd", "origin_x", "encountered", "_disguised", "shelter_x", "env_killed"]

var _out: String = "user://enemy_scenarios"
var _only: PackedStringArray = PackedStringArray()
var _shots: int = 0
var _case: String = ""
var _world: World = null
var _player: Target = null
var _foes: Array = []                                  # 스폰 순서대로 담는다. 해제된 자리도 남겨 번호를 지킨다
var _lines: PackedStringArray = PackedStringArray()
var _notes: PackedStringArray = PackedStringArray()    # 이번 프레임의 소리, 자막, 피격

# 가짜 스테이지. Enemy 가 "stage" 그룹에서 찾아 부르는 두 함수만 있다.
class World extends Node2D:
	var note: Callable
	var summon: Callable
	func _show_veil_subtitle(text: String, dur: float) -> void:
		note.call("veil:%s/%.1f" % [text, dur])
	func request_caller_summon(caller: Node2D) -> void:
		summon.call(caller)

# 가짜 요원. 맞은 것만 적는다. 층 2와 몸 크기는 진짜 요원과 같아 탄과 저격 레이에 똑같이 걸린다.
class Target extends CharacterBody2D:
	var note: Callable
	func _init() -> void:
		collision_layer = 2
		collision_mask = 0
		add_to_group("player")
		var col := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(24.0, 44.0)
		col.shape = box
		col.position = Vector2(0.0, -22.0)
		add_child(col)
	func take_hit(amount: int) -> void:
		note.call("hit:%d" % amount)
	func _draw() -> void:
		draw_rect(Rect2(-12.0, -44.0, 24.0, 44.0), Color(0.35, 0.75, 0.80), true)

func _ready() -> void:
	GameState.persist_blocked = true   # 하니스 의무 플래그(실사용자 저장 보호)
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_environment("SCEN_OUT") != "":
		_out = OS.get_environment("SCEN_OUT")
	if OS.get_environment("SCEN_ONLY") != "":
		_only = OS.get_environment("SCEN_ONLY").split(",")
	_shots = int(OS.get_environment("SCEN_SHOTS"))
	DirAccess.make_dir_recursive_absolute(_out)
	RenderingServer.set_default_clear_color(Color(0.13, 0.14, 0.18))
	SfxPlayer.sfx_played.connect(func(id: String) -> void: _notes.append("sfx:" + id))
	_run.call_deferred()

func _run() -> void:
	var n: int = 0
	for id in CASES:
		if not _picked(str(id)):
			continue
		_case = str(id)
		await _begin()
		await call("_sc_" + _case)
		await _finish()
		n += 1
	print("[SCEN] DONE cases=%d -> %s" % [n, _out])
	get_tree().quit()

func _picked(id: String) -> bool:
	if _only.is_empty():
		return true
	for o in _only:
		if id.begins_with(o):
			return true
	return false

# ─── 무대 ───

func _begin() -> void:
	GameState.start_main_game()
	GameState.player_level = 99
	GameState.seen_enemies = ALL_IDS.duplicate()
	GameState.current_stage = 1
	GameState.sfx_volume = 0.5
	_lines.clear()
	_notes.clear()
	_foes.clear()
	_world = World.new()
	_world.note = _note
	_world.summon = _on_summon
	_world.add_to_group("stage")
	add_child(_world)
	_player = Target.new()
	_player.note = _note
	_world.add_child(_player)
	_player.global_position = Vector2(4000.0, FLOOR_Y)
	_solid(-3000.0, FLOOR_Y, 8000.0, 80.0)
	await get_tree().physics_frame
	seed(SEED)

func _finish() -> void:
	var path: String = "%s/%s.txt" % [_out, _case]
	var fa := FileAccess.open(path, FileAccess.WRITE)
	if fa == null:
		print("[SCEN] FAIL open ", path)
	else:
		fa.store_string("\n".join(_lines) + "\n")
		fa.close()
	if is_instance_valid(_world):
		_world.queue_free()
	_world = null
	_player = null
	get_tree().paused = false
	Engine.time_scale = 1.0
	# 0.6초 뒤 스폰, 0.25초 뒤 두 번째 투하 같은 늦은 타이머가 다음 시나리오로 넘어가지 않게 기다린다.
	for i in 50:
		await get_tree().physics_frame

func _act(act_no: int) -> void:
	GameState.current_stage = GameState.act_start_stage(act_no - 1)

func _solid(x: float, y: float, w: float, h: float) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(w, h)
	col.shape = box
	body.add_child(col)
	var look := ColorRect.new()
	look.color = Color(0.30, 0.32, 0.38)
	look.size = Vector2(w, h)
	look.position = Vector2(-w * 0.5, -h * 0.5)
	look.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(look)
	body.position = Vector2(x + w * 0.5, y + h * 0.5)
	_world.add_child(body)

# StageWaves._spawn_enemy 와 같은 순서, 같은 충돌 크기. opts 의 "meta" 는 그쪽처럼 add_child 뒤에 붙인다.
func _spawn(kind: int, pos: Vector2, opts: Dictionary = {}) -> CharacterBody2D:
	var e := CharacterBody2D.new()
	e.set_script(load(ENEMY_SCRIPT))
	e.collision_layer = 4
	e.collision_mask = 1
	e.set("enemy_type", kind)
	var sizes: Dictionary = {PATROL: Vector2(36.0, 52.0), DRONE: Vector2(42.0, 32.0), SHIELD: Vector2(40.0, 56.0),
		JAMMER: Vector2(44.0, 44.0), CALLER: Vector2(32.0, 48.0)}
	var size: Vector2 = opts.get("box", sizes.get(kind, Vector2(28.0, 40.0)))
	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = size
	col.shape = box
	col.position = Vector2.ZERO if kind == DRONE else Vector2(0.0, -size.y * 0.5)
	e.add_child(col)
	for k in opts:
		if not (str(k) in ["meta", "box"]):
			e.set(str(k), opts[k])
	_world.add_child(e)
	e.global_position = pos
	if opts.has("meta"):
		e.set_meta(str(opts["meta"]), true)
	var idx: int = _foes.size()
	e.connect("killed", func(at: Vector2) -> void: _note("killed:#%d@%s" % [idx, _s(at)]))
	_foes.append(e)
	return e

func _on_summon(caller: Node2D) -> void:
	var calls: int = int(caller.get("caller_calls"))
	caller.set("caller_calls", calls + 1)
	_note("summon:%d" % calls)
	var kinds: Array = [[PATROL, PATROL], [PATROL, BOMBER]][calls % 2]
	var side: float = -1.0
	for k in kinds:
		var at := Vector2(caller.global_position.x + side * randf_range(120.0, 190.0), caller.global_position.y)
		side = -side
		get_tree().create_timer(0.6, false).timeout.connect(_summon_arrives.bind(int(k), at, caller))

func _summon_arrives(kind: int, at: Vector2, caller: Variant) -> void:
	if _world == null:
		return
	var e := _spawn(kind, at)
	if is_instance_valid(caller) and (caller as Node).has_method("register_summon"):
		(caller as Node).call("register_summon", e)

func _place(x: float, y: float = FLOOR_Y) -> void:
	_player.global_position = Vector2(x, y)

# 꺾은선 길. 점은 [프레임, x] 또는 [프레임, x, y].
func _walk(path: Array, f: int) -> void:
	var a: Array = path[0]
	for raw in path:
		var b: Array = raw
		if f < int(b[0]):
			var span: float = maxf(1.0, float(int(b[0]) - int(a[0])))
			var k: float = clampf(float(f - int(a[0])) / span, 0.0, 1.0)
			_place(lerpf(float(a[1]), float(b[1]), k), lerpf(_y_of(a), _y_of(b), k))
			return
		a = b
	_place(float(a[1]), _y_of(a))

func _y_of(p: Array) -> float:
	return float(p[2]) if p.size() > 2 else FLOOR_Y

func _hit(i: int, amount: int, from_dir: int) -> void:
	var e := _foe(i)
	if e == null:
		return
	var blocked: Variant = e.call("take_damage", amount, from_dir)
	_note("dmg:#%d %d/%d=%s tg%s" % [i, amount, from_dir, str(blocked), _s(e.call("veil_is_telegraphing"))])

# 번호로 찾는다. 대본(람다)이 적을 직접 붙들면 그 적이 죽은 뒤 매 프레임 오류가 난다. 없으면 null.
func _foe(i: int) -> CharacterBody2D:
	if i < 0 or i >= _foes.size() or not is_instance_valid(_foes[i]):
		return null
	return _foes[i] as CharacterBody2D

func _alive(e: Node) -> bool:
	return e != null and not bool(e.get("dead"))

func _telegraphing(e: Node) -> bool:
	return _alive(e) and bool(e.call("veil_is_telegraphing"))

# 요원을 적의 옆 gap 만큼에 세운다. 적이 없으면 그 자리에 둔다.
func _beside(e: Node2D, gap: float) -> void:
	if e != null:
		_place(e.global_position.x + gap)

func _count_shots(path_tail: String) -> int:
	var n: int = 0
	for c in _world.get_children():
		var sc: Script = c.get_script()
		if sc != null and sc.resource_path.ends_with(path_tail):
			n += 1
	return n

# ─── 기록 ───

func _note(text: String) -> void:
	_notes.append(text)

# 매 프레임: 대본(step) → 물리 한 틱 → 적기. step 은 그 틱의 적보다 먼저 불린다.
func _play(frames: int, step: Callable = Callable()) -> void:
	for f in frames:
		if step.is_valid():
			step.call(f)
		if _shots > 0 and f % _shots == 0:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%04d.png" % [_out, _case, f])
		await get_tree().physics_frame
		_snapshot(f)

func _snapshot(f: int) -> void:
	_lines.append("f%d r%d P%s ts%.2f%s" % [f, randi(), _s(_player.global_position) if _player != null else "-",
		Engine.time_scale, " paused" if get_tree().paused else ""])
	if not _notes.is_empty():
		_lines.append("  ! " + " ".join(_notes))
		_notes.clear()
	for i in _foes.size():
		if is_instance_valid(_foes[i]):
			_lines.append("  #%d %s" % [i, _foe_line(_foes[i] as CharacterBody2D)])
	if _world == null:
		return
	for c in _world.get_children():
		var t: String = _loose_line(c)
		if t != "":
			_lines.append("  - " + t)

func _foe_line(e: CharacterBody2D) -> String:
	var kind: int = int(e.get("enemy_type"))
	var out: PackedStringArray = PackedStringArray()
	out.append("T%d %s v%s hp%s d%s fl%d wl%d tg%s" % [kind, _s(e.global_position), _s(e.velocity), _s(e.get("hp")),
		_s(e.get("dead")), int(e.is_on_floor()), int(e.is_on_wall()), _s(e.call("veil_is_telegraphing"))])
	for key in COMMON_KEYS:
		out.append("%s=%s" % [key, _s(e.get(str(key)))])
	var brain: Variant = e.get("behavior")
	for raw in STATE_KEYS.get(kind, []):
		var pair: Array = raw
		out.append("%s=%s" % [pair[0], _s(_field(e, brain, pair))])
	out.append("mod%s" % _s(e.modulate))
	var vis: Variant = e.get("visual")
	if vis is Node2D and is_instance_valid(vis):
		var v: Node2D = vis
		out.append("vis(%s %s kids%d)" % [_s(v.scale), _s(v.modulate), v.get_child_count()])
	var line: Variant = _field(e, brain, ["aim_line", "aim_line"])
	if line is Line2D and is_instance_valid(line):
		out.append("aim" + _line2d(line as Line2D))
	# 엘리트 계급장, 재밍 장, 지직거림 같은 표시는 전부 z 가 0이 아니다. 어떤 것이 몇 개 떠 있는지만 본다.
	var marks: PackedStringArray = PackedStringArray()
	for c in e.get_children():
		if c is CanvasItem and (c as CanvasItem).z_index != 0:
			marks.append("%s%d%s" % [c.get_class(), (c as CanvasItem).z_index, "" if (c as CanvasItem).visible else "h"])
		elif c is AudioStreamPlayer2D:
			marks.append("hum%.3f" % (c as AudioStreamPlayer2D).volume_db)
	out.append("[%s]" % ",".join(marks))
	if kind == JAMMER:
		out.append("jam%s" % _s(e.call("jam_radius")))
	return " ".join(out)

func _field(e: Object, brain: Variant, pair: Array) -> Variant:
	if brain is Object and str(pair[1]) in (brain as Object):
		return (brain as Object).get(str(pair[1]))
	return e.get(str(pair[0]))

# 스테이지에 바로 붙는 것들. 조준선, 예광선, 폭발 원, 방패 스파크, 탄, 폭탄, 파편.
func _loose_line(c: Node) -> String:
	if c is Line2D:
		return "line" + _line2d(c as Line2D)
	if c is Polygon2D:
		var g: Polygon2D = c
		return "poly(%s %s %s %s n%d)" % [_s(g.global_position), _s(g.scale), _s(g.color), _s(g.modulate), g.polygon.size()]
	if c is EnemyBullet or c is Bomb:
		return "%s(%s v%s)" % ["bullet" if c is EnemyBullet else "bomb", _s((c as Node2D).global_position), _s(c.get("velocity"))]
	if "parts" in c:
		return "burst(%s n%d)" % [_s((c as Node2D).global_position), (c.get("parts") as Array).size()]
	return ""

func _line2d(l: Line2D) -> String:
	var pts: PackedStringArray = PackedStringArray()
	for p in l.points:
		pts.append(_s(p))
	return "(w%.4f %s z%d %s)" % [l.width, _s(l.default_color), l.z_index, ">".join(pts)]

func _s(v: Variant) -> String:
	match typeof(v):
		TYPE_FLOAT:
			return "%.4f" % float(v)
		TYPE_VECTOR2:
			var p: Vector2 = v
			return "%.4f,%.4f" % [p.x, p.y]
		TYPE_COLOR:
			var c: Color = v
			return "c%.3f/%.3f/%.3f/%.3f" % [c.r, c.g, c.b, c.a]
		TYPE_BOOL:
			return "1" if bool(v) else "0"
	return str(v)

# ─── 순찰병 ───

func _sc_patrol_roam() -> void:
	_solid(100.0, 440.0, 200.0, 24.0)     # 좁은 발판. 끝에서 돌아선다
	_solid(500.0, 480.0, 40.0, 120.0)     # 기둥 사이. 벽에서 돌아선다
	_solid(690.0, 480.0, 40.0, 120.0)
	_spawn(PATROL, Vector2(200.0, 430.0))
	_spawn(PATROL, Vector2(610.0, 590.0))
	_spawn(PATROL, Vector2(755.0, 590.0))   # 기둥에 바싹 붙은 원점
	_spawn(PATROL, Vector2(1050.0, 590.0))
	await _play(900)

# 사격 거리(240~260)에 붙어 조준, 발사, 대기, 재조준을 보고 돌진 거리, 이탈, 몸이 닿는 거리로 옮긴다.
func _patrol_gap(f: int) -> float:
	if f >= 60 and f < 420:
		return 250.0
	if f >= 420 and f < 700:
		return 180.0
	return 20.0 if f >= 780 else 600.0

func _sc_patrol_engage() -> void:
	_spawn(PATROL, Vector2(300.0, 590.0))
	await _play(960, func(f: int) -> void: _beside(_foe(0), _patrol_gap(f)))

func _sc_patrol_engage_elite() -> void:
	_spawn(PATROL, Vector2(300.0, 590.0), {"elite": true})
	await _play(960, func(f: int) -> void: _beside(_foe(0), _patrol_gap(f)))

# 2연 사격의 첫 발 직후에 죽는다. 두 번째 발은 나가지 않아야 한다.
func _sc_patrol_elite_cut() -> void:
	_spawn(PATROL, Vector2(300.0, 590.0), {"elite": true})
	await _play(300, func(_f: int) -> void:
		_beside(_foe(0), 250.0)
		if _count_shots("EnemyBullet.gd") > 0:
			_hit(0, 99, 1))

# 높이 차 55. 감지는 되지만 쏘지 않는다. 가까워지면 돌진하다 발판 끝에서 멈춘다.
func _sc_patrol_high_ground() -> void:
	_solid(300.0, 545.0, 420.0, 55.0)
	_spawn(PATROL, Vector2(500.0, 535.0))
	await _play(700, func(f: int) -> void: _beside(_foe(0), 250.0 if f < 300 else 150.0))

func _sc_patrol_wall_charge() -> void:
	_solid(560.0, 500.0, 30.0, 100.0)
	_spawn(PATROL, Vector2(440.0, 590.0))
	_place(640.0)
	await _play(420)

func _sc_patrol_feign() -> void:
	_spawn(PATROL, Vector2(400.0, 590.0), {"feign_ambush": true})
	_spawn(PATROL, Vector2(1150.0, 590.0), {"feign_ambush": true})
	await _play(600, func(f: int) -> void:
		_walk([[0, 860], [60, 860], [260, 540], [420, 540], [540, 1040]], f)
		if f == 50:
			_hit(1, 1, 1))

func _sc_patrol_hunt() -> void:
	_solid(330.0, 520.0, 50.0, 80.0)
	_solid(600.0, 508.0, 60.0, 92.0)
	_spawn(PATROL, Vector2(60.0, 590.0), {"hunt": true})
	_spawn(PATROL, Vector2(180.0, 590.0), {"hunt": true, "elite": true})
	_place(1100.0)
	await _play(900)

func _shelter(i: int, x: float) -> void:
	if _foe(i) != null:
		_foe(i).set("shelter_x", x)

# 걷다가, 조준하다가, 발판 위에서 대피 지시를 받는다. 발판 위의 적은 끝에서 멈춘다.
func _sc_patrol_shelter() -> void:
	_solid(60.0, 440.0, 160.0, 24.0)
	_spawn(PATROL, Vector2(340.0, 590.0))
	_spawn(PATROL, Vector2(900.0, 590.0))
	_spawn(PATROL, Vector2(140.0, 430.0))
	await _play(700, func(f: int) -> void:
		_beside(_foe(1), 250.0 if f > 30 else 500.0)
		if f == 90:
			_shelter(0, 600.0)
			_shelter(1, 1000.0)
			_shelter(2, 700.0)
		if f == 420:
			for i in 3:
				_shelter(i, INF))

# 이미 시작한 돌진은 대피 지시가 와도 끝까지 간다.
func _sc_patrol_shelter_charge() -> void:
	_spawn(PATROL, Vector2(500.0, 590.0))
	await _play(420, func(f: int) -> void:
		_beside(_foe(0), 170.0 if f < 200 else 700.0)
		if f < 200 and _telegraphing(_foe(0)):
			_shelter(0, 420.0))

func _sc_patrol_escort() -> void:
	_solid(450.0, 540.0, 40.0, 60.0)
	_spawn(SHIELD, Vector2(620.0, 590.0))
	_spawn(PATROL, Vector2(360.0, 590.0))
	_foe(1).set("escort_leader", _foe(0))
	_spawn(SHIELD, Vector2(1500.0, 590.0))
	_spawn(PATROL, Vector2(1650.0, 590.0), {"elite": true})
	_foe(3).set("escort_leader", _foe(2))
	_solid(-300.0, 440.0, 200.0, 24.0)       # 발판 위의 호위병. 리더를 따라가다 끝에서 멈춘다
	_spawn(PATROL, Vector2(-200.0, 430.0))
	_foe(4).set("escort_leader", _foe(0))
	await _play(900, func(f: int) -> void:
		_walk([[0, 1100], [200, 1000], [320, 150], [560, 150], [700, 1300]], f)
		if f == 260:
			_foe(2).queue_free()             # 죽음 표시 없이 사라진 리더
		if f == 480:
			_hit(0, 99, 0))

# ─── 저격수 ───

func _sc_sniper_stand() -> void:
	_spawn(SNIPER, Vector2(200.0, 590.0))
	_place(650.0)
	await _play(700)

# 조준이 고정된 순간부터 반 초 동안 위로 비킨다.
func _sc_sniper_dodge() -> void:
	_spawn(SNIPER, Vector2(200.0, 590.0))
	var up: Array = [0]
	await _play(700, func(_f: int) -> void:
		var e := _foe(0)
		var lock: Vector2 = _field(e, e.get("behavior"), ["aim_lock_point", "aim_lock_point"])
		if lock != Vector2.INF:
			up[0] = 30
		_place(650.0, FLOOR_Y - (150.0 if int(up[0]) > 0 else 0.0))
		up[0] = maxi(0, int(up[0]) - 1))

# 자기 발판에 가려 안 보이면 가장자리로 걸어간다. 둘째는 걷다가 벽을 만난다.
func _sc_sniper_walk() -> void:
	_solid(300.0, 400.0, 300.0, 24.0)
	_spawn(SNIPER, Vector2(470.0, 390.0))
	_solid(900.0, 400.0, 260.0, 24.0)
	_solid(1080.0, 340.0, 24.0, 60.0)
	_spawn(SNIPER, Vector2(1000.0, 390.0))
	await _play(1000, func(f: int) -> void:
		_walk([[0, 780], [420, 780], [421, 180], [700, 180], [701, 1220]], f))

func _sc_sniper_cover() -> void:
	_solid(520.0, 500.0, 24.0, 100.0)
	_spawn(SNIPER, Vector2(200.0, 590.0))
	await _play(900, func(f: int) -> void:
		var open: bool = (f / 70) % 2 == 0
		_place(620.0, 440.0 if open else FLOOR_Y)
		if f == 660 or f == 800:             # 조준선 없이 고정 창에 들어온 경우. 취소 뒤 재조준
			_poke(_foe(0), ["fire_timer", "fire_timer"], 0.25))

func _poke(e: Object, pair: Array, v: Variant) -> void:
	var brain: Variant = e.get("behavior")
	if brain is Object and str(pair[1]) in (brain as Object):
		(brain as Object).set(str(pair[1]), v)
	else:
		e.set(str(pair[0]), v)

# 둥지 저격수. 조준이 길고, 안 보여도 걷지 않는다. 둘째는 넓은 발판에 가려 끝까지 못 쏜다.
func _sc_sniper_nest() -> void:
	_solid(300.0, 380.0, 50.0, 24.0)
	_spawn(SNIPER, Vector2(330.0, 370.0), {"meta": "avoid_only"})
	_solid(900.0, 380.0, 200.0, 24.0)
	_spawn(SNIPER, Vector2(1000.0, 370.0), {"meta": "avoid_only"})
	await _play(1100, func(f: int) -> void: _walk([[0, 620], [500, 660], [640, 1010], [760, 1010], [800, 640]], f))

# 조준 중에 맞으면 조준이 끊긴다(체력 3이라 두 번은 버틴다).
func _sc_sniper_elite() -> void:
	_spawn(SNIPER, Vector2(200.0, 590.0), {"elite": true})
	_place(640.0)
	await _play(900, func(f: int) -> void:
		if f > 300 and _telegraphing(_foe(0)) and f % 40 == 0:
			_hit(0, 1, -1))

# 조준 중에 사거리 밖으로 나간다. 둘째는 조준 중에 사라진다. 조준선도 같이 없어져야 한다.
func _sc_sniper_leaves() -> void:
	_spawn(SNIPER, Vector2(200.0, 590.0))
	_spawn(SNIPER, Vector2(320.0, 590.0))
	var away: Array = [0]
	await _play(900, func(f: int) -> void:
		if f < 400 and _telegraphing(_foe(0)) and int(away[0]) == 0:
			away[0] = 40
		if int(away[0]) > 1:
			away[0] = int(away[0]) - 1
			_place(1500.0)
		else:
			_place(700.0)
		if f > 500 and _telegraphing(_foe(1)):
			_foe(1).queue_free())

# ─── 드론 ───

func _sc_drone_bomb() -> void:
	_spawn(DRONE, Vector2(640.0, 420.0))
	_spawn(DRONE, Vector2(900.0, 300.0))
	await _play(900, func(f: int) -> void:
		_walk([[0, 400], [500, 800], [700, 800], [900, 300]], f)
		if f == 300:
			GameState.sfx_volume = 0.0
		if f == 420:
			GameState.sfx_volume = 0.8)

# 둘째는 첫 투하 0.1초 뒤에 격추된다. 0.25초 뒤의 두 번째 폭탄은 없어야 한다.
func _sc_drone_elite() -> void:
	_spawn(DRONE, Vector2(560.0, 380.0), {"elite": true})
	_spawn(DRONE, Vector2(1000.0, 380.0), {"elite": true})
	var falling: Array = [0]
	await _play(800, func(f: int) -> void:
		_place(560.0 if f < 420 else 1000.0)
		if f > 440 and _count_shots("Bomb.gd") > 0:
			falling[0] = int(falling[0]) + 1
			if int(falling[0]) == 6:
				_hit(1, 99, 1))

func _sc_drone_roof() -> void:
	_solid(480.0, 480.0, 340.0, 24.0)
	_spawn(DRONE, Vector2(640.0, 300.0))
	await _play(700, func(f: int) -> void: _walk([[0, 650], [360, 650], [460, 1000]], f))

# ─── 폭탄병 ───

func _sc_bomber_chase() -> void:
	_spawn(BOMBER, Vector2(200.0, 590.0))
	_spawn(BOMBER, Vector2(1100.0, 590.0))
	_spawn(BOMBER, Vector2(100.0, 590.0))
	await _play(800, func(f: int) -> void:
		_walk([[0, 660], [240, 560], [420, 560], [520, 1500], [640, 1500], [700, 800]], f)
		if _telegraphing(_foe(1)):
			_hit(1, 1, 1)                    # 점멸 중에 맞으면 터지지 않고 죽는다
		if f == 600:
			_hit(2, 1, 0)
			_hit(2, 1, 0))                   # 같은 프레임의 두 번째 폭발. 아무 일도 없어야 한다

func _sc_bomber_elite() -> void:
	_spawn(BOMBER, Vector2(160.0, 590.0), {"elite": true})
	await _play(420, func(f: int) -> void: _walk([[0, 640], [200, 600], [330, 640]], f))

func _sc_bomber_stops() -> void:
	_solid(100.0, 440.0, 220.0, 24.0)
	_spawn(BOMBER, Vector2(200.0, 430.0))
	_solid(760.0, 520.0, 30.0, 80.0)
	_spawn(BOMBER, Vector2(660.0, 590.0))
	_solid(1010.0, 500.0, 30.0, 100.0)
	_spawn(BOMBER, Vector2(1080.0, 590.0))
	await _play(700, func(f: int) -> void: _walk([[0, 3000], [260, 3000], [261, 940], [480, 940], [481, 420, 440]], f))

func _sc_bomber_hunt() -> void:
	_solid(330.0, 520.0, 50.0, 80.0)
	_spawn(BOMBER, Vector2(80.0, 590.0), {"hunt": true})
	_solid(860.0, 508.0, 50.0, 92.0)
	_place(1150.0)
	await _play(900)

# ─── 방패병 ───

func _sc_shield_turn() -> void:
	_spawn(SHIELD, Vector2(640.0, 590.0))
	_solid(200.0, 440.0, 160.0, 24.0)
	_spawn(SHIELD, Vector2(280.0, 430.0))
	_solid(60.0, 500.0, 30.0, 100.0)
	_solid(170.0, 500.0, 30.0, 100.0)
	_spawn(SHIELD, Vector2(130.0, 590.0))    # 두 벽 사이
	await _play(900, func(f: int) -> void:
		var side: float = 1.0 if (f / 110) % 2 == 0 else -1.0
		_beside(_foe(0), side * (130.0 if f < 600 else 320.0)))

func _shield_script(i: int, f: int) -> void:
	if not _alive(_foe(i)):
		return
	var facing: int = int(_foe(i).get("dir"))
	match f:
		40, 60: _hit(i, 1, -facing)          # 정면. 막힌다
		90: _hit(i, 1, facing)               # 등 뒤. 박힌다
		130, 170, 210: _hit(i, 2, 0)         # 폭발. 두 방 계약

func _sc_shield_damage() -> void:
	_spawn(SHIELD, Vector2(400.0, 590.0))
	_spawn(SHIELD, Vector2(800.0, 590.0))
	_place(600.0)
	await _play(260, func(f: int) -> void:
		_shield_script(0, f)
		if f == 100 or f == 140:
			_hit(1, 2, 0))

func _sc_shield_damage_act4() -> void:
	_act(4)
	await _sc_shield_damage()

func _sc_shield_damage_act5() -> void:
	_act(5)
	await _sc_shield_damage()

func _sc_shield_elite() -> void:
	_act(4)
	_spawn(SHIELD, Vector2(420.0, 590.0), {"elite": true})
	_spawn(SHIELD, Vector2(900.0, 590.0), {"elite": true})
	_place(640.0)
	await _play(420, func(f: int) -> void:
		_shield_script(0, f)
		if f == 150:
			_hit(1, 2, 0)                    # 두 번째부터는 자막 없이 튕기기만 한다
		if f >= 240 and f % 12 == 0 and _alive(_foe(0)):
			_hit(0, 1, int(_foe(0).get("dir"))))

func _sc_shield_hunt() -> void:
	_solid(330.0, 520.0, 50.0, 80.0)
	_spawn(SHIELD, Vector2(100.0, 590.0), {"hunt": true})
	_place(900.0)
	await _play(900)

func _sc_shield_touch() -> void:
	_spawn(SHIELD, Vector2(640.0, 590.0))
	await _play(420, func(f: int) -> void:
		var side: float = float(int(_foe(0).get("dir")))
		if f >= 200 and f < 330:
			side = -side                     # 등 뒤에 붙으면 안전
		_beside(_foe(0), side * 34.0))

# ─── 교란기 ───

func _sc_jammer() -> void:
	_spawn(JAMMER, Vector2(300.0, 590.0))
	_spawn(JAMMER, Vector2(620.0, 590.0), {"meta": "rival_node"})
	_spawn(JAMMER, Vector2(900.0, 560.0), {"meta": "retracted"})
	await _play(420, func(f: int) -> void:
		_walk([[0, 310], [120, 310], [150, 630], [230, 630], [260, 900]], f)
		if f == 100 or f == 200:
			_hit(0, 1, 1)
			_hit(2, 1, 1)
			_hit(2, 2, 0)
		if f == 280:
			_foe(2).remove_meta("retracted")
			_hit(2, 1, -1)
		if f == 300:
			_hit(0, 3, 0))

# ─── 호출병 ───

# 요원은 불려 온 적이 안 붙게 높은 곳에 선다. 상한(4)에 닿은 뒤 하나씩 줄여 다시 부르게 한다.
func _sc_caller_summon() -> void:
	_spawn(CALLER, Vector2(200.0, 590.0))
	_place(720.0, 200.0)
	await _play(2100, func(f: int) -> void:
		if f >= 1300 and f % 120 == 0:
			for i in range(1, _foes.size()):
				if _alive(_foe(i)):
					_hit(i, 99, 1)
					break)

func _sc_caller_flee() -> void:
	_solid(60.0, 480.0, 30.0, 120.0)
	_spawn(CALLER, Vector2(400.0, 590.0))
	_solid(900.0, 400.0, 260.0, 24.0)
	_spawn(CALLER, Vector2(1030.0, 390.0))
	await _play(900, func(f: int) -> void: _walk([[0, 1700], [120, 1700], [420, 620], [640, 200], [900, 640]], f))

# 예고 중에 맞아도 버티면 부르고, 죽으면 무산된다. 요원이 인지 범위를 벗어나면 호출 시계가 멈춘다.
func _sc_caller_cut() -> void:
	_spawn(CALLER, Vector2(250.0, 590.0))
	_spawn(CALLER, Vector2(1000.0, 590.0))
	await _play(700, func(f: int) -> void:
		_place(640.0 if f < 420 else 2600.0)
		if _telegraphing(_foe(0)) and f % 30 == 0:
			_hit(0, 1, -1)
		if f == 60:
			_hit(1, 1, 1))

# 부른 직후, 증원이 오기 전에 죽는다.
func _sc_caller_late_death() -> void:
	_spawn(CALLER, Vector2(300.0, 590.0))
	_place(900.0, 200.0)
	await _play(420, func(_f: int) -> void:
		if _alive(_foe(0)) and int(_foe(0).get("caller_calls")) > 0:
			_hit(0, 9, 1))

# ─── 위장 ───

const MASKS: Array = [[PATROL, SHIELD], [SNIPER, PATROL], [DRONE, JAMMER], [BOMBER, CALLER], [SHIELD, PATROL], [JAMMER, DRONE],
	[CALLER, SNIPER], [PATROL, BOMBER]]

func _spawn_masked(harmless: bool) -> void:
	for i in MASKS.size():
		var m: Array = MASKS[i]
		var y: float = 590.0 if int(m[0]) != DRONE else 540.0
		_spawn(int(m[0]), Vector2(120.0 + float(i) * 150.0, y), {"disguise_as": int(m[1]), "harmless": harmless})

func _sc_disguise_walk() -> void:
	_spawn_masked(true)
	await _play(600, func(f: int) -> void: _walk([[0, -200], [560, 1300]], f))

# 신뢰가 높으면 40px 먼저 알아본다.
func _sc_disguise_warm() -> void:
	GameState.trust_score = 9
	GameState.shared_hardship = 1
	_spawn_masked(true)
	await _play(600, func(f: int) -> void: _walk([[0, -200], [560, 1300]], f))

func _sc_disguise_hit() -> void:
	_spawn_masked(true)
	_place(3000.0)
	await _play(300, func(f: int) -> void:
		if f >= 30 and f % 30 == 0 and _alive(_foe(f / 30 - 1)):
			_hit(f / 30 - 1, 1, -int(_foe(f / 30 - 1).get("dir"))))

# 무장한 채로 다가온다. 조준, 점멸, 돌진 준비가 정체를 드러낸다.
func _sc_disguise_act() -> void:
	_spawn_masked(false)
	await _play(700, func(f: int) -> void: _walk([[0, 2400], [300, 1500], [500, 1000], [700, 200]], f))

# ─── 종류 줄 세우기 ───

func _spawn_row(opts: Dictionary) -> void:
	for k in 7:
		_spawn(k, Vector2(140.0 + float(k) * 165.0, 590.0 if k != DRONE else 420.0), opts)

func _row_play(frames: int) -> void:
	await _play(frames, func(f: int) -> void:
		_walk([[0, 2600], [100, 2600], [101, 60], [frames - 120, 1250]], f)
		if f == 60 or f == frames - 60:
			for i in _foes.size():
				_hit(i, 1 if f == 60 else 99, 0))

func _sc_row_harmless() -> void:
	_spawn_row({"harmless": true})
	await _row_play(500)

func _sc_row_shiny() -> void:
	_spawn_row({"shiny": true})
	await _row_play(500)

func _sc_row_elite() -> void:
	_spawn_row({"elite": true})
	await _row_play(500)

func _sc_row_act4() -> void:
	_act(4)
	_spawn_row({})
	await _row_play(420)

func _sc_row_act5() -> void:
	_act(5)
	_spawn_row({})
	await _row_play(420)

# ─── 공통 규칙 ───

# 막5와 위험도 3. 사격과 투하 간격, 돌진 예고가 짧아진다.
func _sc_pressure() -> void:
	_act(5)
	GameState.current_route_risk = 3
	_spawn(PATROL, Vector2(300.0, 590.0))
	_spawn(SNIPER, Vector2(60.0, 590.0))
	_spawn(DRONE, Vector2(800.0, 380.0))
	await _play(900, func(f: int) -> void: _beside(_foe(0), 250.0 if f < 450 else 170.0))

# 도감 첫 조우. 카드가 뜨면 게임이 멈춘다. 5프레임 뒤에 닫는다.
func _sc_encounter() -> void:
	GameState.seen_enemies = []
	_spawn(PATROL, Vector2(300.0, 590.0), {"shiny": true})
	_spawn(SNIPER, Vector2(700.0, 590.0), {"elite": true})
	_spawn(PATROL, Vector2(900.0, 590.0), {"elite": true})
	_spawn(DRONE, Vector2(1000.0, 300.0), {"disguise_as": PATROL})
	_spawn(JAMMER, Vector2(1100.0, 590.0), {"meta": "rival_node"})
	_spawn(JAMMER, Vector2(1200.0, 590.0))
	var open: Array = [0]
	await _play(700, func(f: int) -> void:
		_walk([[0, -400], [300, 500], [600, 1300]], f)
		if BestiaryOverlay.is_active():
			open[0] = int(open[0]) + 1
			if int(open[0]) == 1:
				_note("card seen=%s" % ",".join(PackedStringArray(GameState.seen_enemies)))
			if int(open[0]) >= 5:
				open[0] = 0
				for c in _world.get_children():
					if c is CanvasLayer:
						c.queue_free())

func _sc_no_player() -> void:
	_player.queue_free()
	_player = null
	_spawn_row({})
	_spawn(PATROL, Vector2(1300.0, 590.0), {"feign_ambush": true})
	_spawn(PATROL, Vector2(1400.0, 590.0), {"hunt": true})
	await _play(200)

# 한창 싸우는 중에 요원이 사라진다(씬 전환). 전부 오류 없이 평소 상태로 돌아가야 한다.
func _sc_player_gone() -> void:
	_spawn(PATROL, Vector2(300.0, 590.0))
	_spawn(SNIPER, Vector2(80.0, 590.0))
	_spawn(BOMBER, Vector2(980.0, 590.0))
	_spawn(DRONE, Vector2(700.0, 420.0))
	_spawn(CALLER, Vector2(1200.0, 590.0))
	_spawn(SHIELD, Vector2(420.0, 590.0))
	_place(550.0)
	await _play(300, func(f: int) -> void:
		if f == 112:
			_player.queue_free()
			_player = null)

func _sc_no_stage() -> void:
	_world.remove_from_group("stage")
	_spawn_row({"shiny": true})
	_place(700.0)
	await _play(300)

func _sc_snap() -> void:
	var heights: Array = [-260.0, -230.0, -100.0, -10.0, 0.0, 12.0]
	for i in heights.size():
		var kind: int = [PATROL, SNIPER, BOMBER, SHIELD, JAMMER, CALLER][i]
		_spawn(kind, Vector2(150.0 + float(i) * 180.0, FLOOR_Y + float(heights[i])))
	_spawn(DRONE, Vector2(1230.0, 330.0))
	_place(3000.0)
	await _play(120)

# SENTINEL 소환수. 체력을 먼저 넣고 붙이며 순찰병도 작은 충돌 상자를 쓴다(BossSentinel._spawn_minion).
func _sc_boss_minion() -> void:
	_spawn(PATROL, Vector2(200.0, 500.0), {"hp": 9, "hunt": true, "box": Vector2(28.0, 40.0)})
	_spawn(DRONE, Vector2(900.0, 300.0), {"hp": 9})
	_place(640.0)
	await _play(420)

# 스테이지가 통째로 사라진다. 조준선과 늦은 타이머가 오류 없이 정리되어야 한다.
func _sc_leave_tree() -> void:
	_spawn(SNIPER, Vector2(200.0, 590.0))
	_spawn(PATROL, Vector2(400.0, 590.0), {"elite": true})
	_spawn(DRONE, Vector2(650.0, 380.0), {"elite": true})
	_spawn(CALLER, Vector2(1000.0, 590.0))
	_place(650.0)
	_spawn(PATROL, Vector2(1200.0, 590.0))
	_world.remove_child(_foe(4))             # 바닥에 붙기 전에 트리에서 빠진 적
	await _play(150)
	(_foes[4] as Node).free()
	_world.queue_free()
	_player = null
	_world = null
	await _play(60)
