extends Node

# 적 시나리오 하니스(2026-12-22 신설). 봇 궤적(SimTrace)에 잘 안 나오는 적 행동을 빈 무대에서 직접 일으킨다.
# 호출병 증원, 둥지 저격, 엘리트 변형, 위장과 시선 거짓, 농성 사냥, 열차 대피, 방패병 호위와 방패 막기가 여기 있다.
# 진짜 Enemy.gd 와 대본대로 움직이는 가짜 요원을 돌리면서 물리 프레임마다 상태를 텍스트로 적는다.
# Enemy.gd 나 scripts/enemy/ 를 옮기기만 했다면 고치기 전과 후의 파일이 글자까지 같아야 한다.
# 줄마다 난수를 하나 뽑아 적으므로 난수 순서가 한 번이라도 어긋나면 그 프레임부터 바로 드러난다.
# 이름이 rule_ 로 시작하는 시나리오는 기록만 남기지 않고 새 규칙(docs/design/fun_pass.md 3장)이 지켜졌는지 스스로 판정한다.
# 어긋나면 [SCEN] FAIL 을 찍고, 끝줄의 fails 가 0이 아니게 된다. qa.py 가 이 판정을 함께 돌린다.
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

const PATROL: int = 0
const SNIPER: int = 1
const DRONE: int = 2
const BOMBER: int = 3
const SHIELD: int = 4
const JAMMER: int = 5
const CALLER: int = 6
const GRENADIER: int = 7

const CASES: Array = [
	"patrol_roam", "patrol_engage", "patrol_engage_elite", "patrol_elite_cut", "patrol_high_ground",
	"patrol_wall_charge", "patrol_feign", "patrol_hunt", "patrol_shelter", "patrol_shelter_charge", "patrol_escort",
	"sniper_stand", "sniper_dodge", "sniper_walk", "sniper_cover", "sniper_nest", "sniper_elite", "sniper_leaves",
	"drone_bomb", "drone_elite", "drone_roof",
	"bomber_chase", "bomber_elite", "bomber_stops", "bomber_hunt",
	"shield_turn", "shield_damage", "shield_damage_act4", "shield_damage_act5", "shield_elite", "shield_hunt", "shield_touch",
	"grenadier_throw", "grenadier_elite", "grenadier_hunt", "grenadier_shelter",
	"jammer", "caller_summon", "caller_flee", "caller_cut", "caller_late_death",
	"disguise_walk", "disguise_warm", "disguise_hit", "disguise_act",
	"row_harmless", "row_shiny", "row_elite", "row_act4", "row_act5",
	"pressure", "encounter", "no_player", "player_gone", "no_stage", "snap", "leave_tree",
	"rule_sight_front", "rule_sight_back", "rule_sight_wall", "rule_sight_height", "rule_hear", "rule_hear_gate", "rule_hear_shield",
	"rule_pain", "rule_flash", "rule_rush_wall", "rule_grief", "rule_lose", "rule_post", "rule_roused", "rule_offscreen",
	"rule_rush_ledge", "rule_rush_edge", "rule_rush_gap",
	"rule_shutter",
	"rule_shutter_wait",
	"rule_sniper_below", "rule_sniper_landing", "rule_sniper_foot", "rule_sniper_post",
	"rule_bomber_below",
	"rule_patrol_rhythm", "rule_patrol_rhythm_mid", "rule_patrol_rhythm_far", "rule_patrol_climb", "rule_patrol_hop", "rule_robot_climb", "rule_wire_fall", "rule_wire_bomber", "rule_patrol_descend", "rule_patrol_low_step", "rule_leap_shot", "rule_leap_down", "rule_leap_roof", "rule_leap_over", "rule_patrol_hunt_far", "rule_patrol_hunt_near", "rule_patrol_boxed", "rule_patrol_boxed_mid", "rule_patrol_boxed_far", "rule_turns_act1", "rule_turns_act5", "rule_turns_boss",
	"rule_touch", "rule_strike", "rule_strike_miss", "rule_strike_cut", "rule_strike_turns", "rule_shove", "rule_shove_jump", "rule_bomber", "rule_bomber_fuse", "rule_bomber_chain", "rule_bomber_near", "rule_bomber_story", "rule_bomber_climb",
	"rule_wall_join", "rule_wall_leave", "rule_wall_story", "rule_hop_far", "rule_hop_near",
	"rule_lean_stand", "rule_lean_walk", "rule_lean_first",
	"rule_apart_stand", "rule_apart_pair", "rule_apart_charge", "rule_apart_shove", "rule_apart_escort", "rule_apart_beat", "rule_apart_stuck", "rule_apart_train", "rule_apart_perch",
	"rule_drone_roof", "rule_drone_still", "rule_drone_pair", "rule_drone_wait", "rule_drone_gate", "rule_drone_jump", "rule_drone_follow", "rule_drone_spread",
	"rule_grenade_stand", "rule_grenade_leave", "rule_grenade_close", "rule_grenade_cover", "rule_grenade_roof", "rule_grenade_up",
	"rule_grenade_offscreen", "rule_grenade_elite", "rule_grenade_death",
]

# 종류별로 적을 상태. [적는 이름, 행동 객체 쪽 이름]이고, 행동 객체에 없으면 Enemy 에서 적는 이름으로 찾는다.
const STATE_KEYS: Dictionary = {
	PATROL: [["patrol_state", "state"], ["patrol_state_timer", "state_timer"], ["patrol_fire_armed", "fire_armed"],
		["fire_cd", "fire_cd"], ["volley", "volley"], ["cornered", "cornered"], ["crouching", "crouching"], ["_feigning", "feigning"]],
	SNIPER: [["fire_timer", "fire_timer"], ["aim_los_clear", "aim_los_clear"], ["aim_lock_point", "aim_lock_point"],
		["_sniper_home_x", "home_x"]],
	DRONE: [["drone_bomb_cd", "bomb_cd"], ["parked", "parked"]],
	BOMBER: [["bomber_state", "state"], ["bomber_state_timer", "state_timer"], ["sprinting", "sprinting"]],
	SHIELD: [["shield_state", "state"], ["shield_state_timer", "state_timer"], ["shield_dir_lock_timer", "dir_lock_timer"], ["shove_cd", "shove_cd"]],
	JAMMER: [],
	CALLER: [["caller_cycle_t", "cycle_t"], ["caller_charging", "charging"], ["caller_charge_t", "charge_t"],
		["caller_calls", "caller_calls"]],
	GRENADIER: [["grenadier_state", "state"], ["grenadier_state_timer", "state_timer"], ["throw_cd", "throw_cd"], ["gap_slot", "gap_slot"], ["crowded", "crowded"]],
}
const COMMON_KEYS: Array = ["dir", "origin_x", "encountered", "_disguised", "shelter_x", "env_killed"]

var _out: String = "user://enemy_scenarios"
var _only: PackedStringArray = PackedStringArray()
var _shots: int = 0
var _case: String = ""
var _world: World = null
var _player: Target = null
var _cam: Camera2D = null
var _foes: Array = []                                  # 스폰 순서대로 담는다. 해제된 자리도 남겨 번호를 지킨다
var _lines: PackedStringArray = PackedStringArray()
var _notes: PackedStringArray = PackedStringArray()    # 이번 프레임의 소리, 자막, 피격
var _marks: Dictionary = {}                            # rule_ 시나리오가 적어 두는 첫 프레임과 값
var _apart: Dictionary = {}                            # rule_apart 시나리오가 적어 두는 겹쳐 선 시간과 오락가락한 횟수
var _fails: int = 0

# 가짜 스테이지. Enemy 가 "stage" 그룹에서 찾아 부르는 함수만 있다. gate_x 는 닫힌 중간 관문의 자리(INF 면 없다).
class World extends Node2D:
	var note: Callable
	var summon: Callable
	var gate_x: float = INF
	func gate_blocks_sound(x0: float, x1: float) -> bool:
		return is_finite(gate_x) and (x0 - gate_x) * (x1 - gate_x) < 0.0
	func _show_veil_subtitle(text: String, dur: float) -> void:
		note.call("veil:%s/%.1f" % [text, dur])
	func _tell(text: String, secs: float, _about: Variant = null, _how: Dictionary = {}) -> void:
		note.call("veil:%s/%.1f" % [text, secs])
	func request_caller_summon(caller: Node2D) -> void:
		summon.call(caller)

# 가짜 요원. 맞은 것만 적는다. 층 2와 몸 크기는 진짜 요원과 같아 탄과 저격 레이에 똑같이 걸린다.
class Target extends CharacterBody2D:
	var note: Callable
	var hits: int = 0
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
	func take_hit(amount: int, _attack: bool = false, _by: String = "") -> void:
		hits += 1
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
	print("[SCEN] DONE cases=%d fails=%d -> %s" % [n, _fails, _out])
	get_tree().quit(1 if _fails > 0 else 0)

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
	GameState.seen_enemies = BestiaryData.all_ids()
	GameState.current_stage = 1
	GameState.sfx_volume = 0.5
	_lines.clear()
	_notes.clear()
	_marks.clear()
	_apart.clear()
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
	# 적은 화면에 보일 때만 공격한다. 게임처럼 요원을 따라다니는 화면을 둔다.
	_cam = Camera2D.new()
	_cam.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	_cam.position = Vector2(0.0, -200.0)
	_player.add_child(_cam)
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

# 아래에서 뛰어오르고 뚫고 내려갈 수 있는 발판. y 는 윗면이다(StageTerrain 의 발판과 같은 두께).
func _plank(x: float, y: float, w: float) -> void:
	_solid(x, y, w, 24.0)
	var body: StaticBody2D = _world.get_child(_world.get_child_count() - 1)
	body.add_to_group("platform")
	(body.get_child(0) as CollisionShape2D).one_way_collision = true

# StageWaves._spawn_enemy 와 같은 순서, 같은 충돌 크기. opts 의 "meta" 는 그쪽처럼 add_child 뒤에 붙인다.
func _spawn(kind: int, pos: Vector2, opts: Dictionary = {}) -> CharacterBody2D:
	var e := CharacterBody2D.new()
	e.set_script(load(ENEMY_SCRIPT))
	e.collision_layer = 4
	e.collision_mask = 1
	e.set("enemy_type", kind)
	var sizes: Dictionary = {PATROL: Vector2(36.0, 52.0), DRONE: Vector2(42.0, 32.0), SHIELD: Vector2(40.0, 56.0),
		JAMMER: Vector2(44.0, 44.0), CALLER: Vector2(32.0, 48.0), GRENADIER: Vector2(34.0, 52.0)}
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
	var senses := e.get("senses") as EnemySenses
	if senses != null and (e.get("behavior") as EnemyBehavior).wakes:
		out.append("mood%d sees%d" % [senses.mood, int(senses.sees)])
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
	if c is EnemyGrenade:
		return "grenade(%s to%s)" % [_s((c as EnemyGrenade).global_position), _s((c as EnemyGrenade).to)]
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

# 사격 거리(250)에 붙어 조준, 발사, 대기, 재조준을 보고, 돌진 거리(170 안쪽), 이탈, 개머리로 치는 거리로 옮긴다.
# 2026-12-23: 돌진 거리가 240에서 170으로 줄어 180이던 가운데 구간을 150으로 당겼다.
func _patrol_gap(f: int) -> float:
	if f >= 60 and f < 420:
		return 250.0
	if f >= 420 and f < 700:
		return 150.0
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

# 높이 차 55. 알아채지만 쏘지 않는다. 2026-12-23: 이제는 그 자리에서 버티지 않고 끝에서 뛰어내려 높이를 맞춘 뒤 싸운다.
func _sc_patrol_high_ground() -> void:
	_solid(300.0, 545.0, 420.0, 55.0)
	_spawn(PATROL, Vector2(500.0, 535.0), {"face": 1})
	_place(960.0)
	await _play(700)

# 돌진하다 벽에 부딪히면 멈춘다. 2026-12-23: 높은 벽 너머의 요원은 이제 보지 못하므로 눈높이보다 낮은 턱(30)으로 바꿨다.
func _sc_patrol_wall_charge() -> void:
	_solid(560.0, 570.0, 30.0, 30.0)
	_spawn(PATROL, Vector2(440.0, 590.0), {"roused": true})
	_place(600.0)
	await _play(420)

# 2026-12-23: 딴청을 피우다 맞으면(둘째) 들통나서 다른 순찰병처럼 알아채고 싸운다. 예전에는 맞고도 계속 딴청을 피웠다.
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
		_beside(_foe(0), 160.0 if f < 200 else 700.0)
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
			_hit(1, 1, 1)                    # 점멸 중에 맞아도 터진다. 남은 시간은 늘어나지 않는다
		if f == 600:
			_hit(2, 1, 0)
			_hit(2, 1, 0))                   # 같은 프레임의 두 번째 폭발. 이미 심지가 타므로 아무 일도 없어야 한다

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

# 2026-12-23: 방패병이 다가와 밀치면 앞이 열려 막기 판정이 달라진다. 피해 규칙만 보려고 요원을 멀리 두고 제자리 경비로 세웠다.
func _sc_shield_damage() -> void:
	_spawn(SHIELD, Vector2(400.0, 590.0), {"post": true, "face": 1})
	_spawn(SHIELD, Vector2(900.0, 590.0), {"post": true, "face": -1})
	_place(650.0, 200.0)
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
	_spawn(SHIELD, Vector2(420.0, 590.0), {"elite": true, "post": true, "face": 1})
	_spawn(SHIELD, Vector2(900.0, 590.0), {"elite": true, "post": true, "face": -1})
	_place(660.0, 200.0)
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
	_spawn(JAMMER, Vector2(900.0, 590.0))
	await _play(420, func(f: int) -> void:
		_walk([[0, 310], [120, 310], [260, 900]], f)
		if f == 100 or f == 200:
			_hit(0, 1, 1)
		if f == 280:
			_hit(1, 1, -1)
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

# ─── 유탄병 ───

func _sc_grenadier_throw() -> void:
	_spawn(GRENADIER, Vector2(300.0, 590.0))
	await _play(1000, func(f: int) -> void: _walk([[0, 1400], [120, 760], [420, 760], [520, 480], [700, 480], [860, 1100]], f))

func _sc_grenadier_elite() -> void:
	_act(5)
	_spawn(GRENADIER, Vector2(300.0, 590.0), {"elite": true, "roused": true})
	await _play(700, func(f: int) -> void: _walk([[0, 760], [420, 760], [520, 480], [700, 900]], f))

# 농성 맵. 멀리서도 다가오고, 낮은 턱은 넘는다.
func _sc_grenadier_hunt() -> void:
	_solid(620.0, 560.0, 60.0, 40.0)
	_spawn(GRENADIER, Vector2(300.0, 590.0), {"hunt": true})
	_place(1500.0)
	await _play(900)

func _sc_grenadier_shelter() -> void:
	_spawn(GRENADIER, Vector2(600.0, 590.0), {"roused": true})
	_place(1000.0)
	await _play(420, func(f: int) -> void:
		if f == 15:
			_foe(0).set("shelter_x", 420.0)
		if f == 300:
			_foe(0).set("shelter_x", INF))

# ─── 위장 ───

const MASKS: Array = [[PATROL, SHIELD], [SNIPER, PATROL], [DRONE, JAMMER], [BOMBER, CALLER], [SHIELD, PATROL], [JAMMER, DRONE],
	[CALLER, SNIPER], [PATROL, BOMBER], [GRENADIER, PATROL]]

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
	for k in 8:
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
	await _play(900, func(f: int) -> void: _beside(_foe(0), 250.0 if f < 450 else 150.0))

# 처음 마주친 적. 가까이 온 종류만 만난 것으로 적고, 게임은 멈추지 않는다.
func _sc_encounter() -> void:
	GameState.seen_enemies = []
	_spawn(PATROL, Vector2(300.0, 590.0), {"shiny": true})
	_spawn(SNIPER, Vector2(700.0, 590.0), {"elite": true})
	_spawn(PATROL, Vector2(900.0, 590.0), {"elite": true})
	_spawn(DRONE, Vector2(1000.0, 300.0), {"disguise_as": PATROL})
	_spawn(JAMMER, Vector2(1200.0, 590.0))
	var said: Array = [0]
	await _play(700, func(f: int) -> void:
		_walk([[0, -400], [300, 500], [600, 1300]], f)
		if GameState.seen_enemies.size() > int(said[0]):
			said[0] = GameState.seen_enemies.size()
			_note("seen=%s" % ",".join(PackedStringArray(GameState.seen_enemies)))
	)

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

# ─── 새 규칙 (docs/design/fun_pass.md 3.1 부터 3.3) ───
# 여기부터는 기록만 남기지 않고 규칙이 지켜졌는지 스스로 판정한다. 어긋나면 [SCEN] FAIL 을 찍는다.

const UNAWARE: int = EnemySenses.Mood.UNAWARE
const NOTICING: int = EnemySenses.Mood.NOTICING
const ENGAGED: int = EnemySenses.Mood.ENGAGED
const LOST: int = EnemySenses.Mood.LOST

func _expect(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
		print("[SCEN] FAIL %s: %s" % [_case, what])

# 어떤 일이 처음 일어난 프레임을 적어 둔다. 대본은 물리 틱보다 먼저 불리므로 보이는 것은 앞 틱의 결과다.
func _mark(key: String, happened: bool, f: int) -> void:
	if happened and not _marks.has(key):
		_marks[key] = f

func _at(key: String) -> int:
	return int(_marks.get(key, -1))

func _brain(i: int) -> EnemyBehavior:
	var e := _foe(i) as Enemy
	return e.behavior if e != null else null

func _mood(i: int) -> int:
	var e := _foe(i) as Enemy
	return e.senses.mood if e != null else -1

func _state(i: int) -> int:
	var b := _brain(i)
	return int(b.get("state")) if b != null else -1

func _gap(i: int) -> float:
	var e := _foe(i)
	return absf(_player.global_position.x - e.global_position.x) if e != null else INF

func _sc_rule_sight_front() -> void:
	_spawn(PATROL, Vector2(300.0, 590.0), {"post": true, "face": 1})
	await _play(260, func(f: int) -> void:
		if not _marks.has("notice"):
			_note("gap=%.1f" % _gap(0))
		if _mood(0) == NOTICING and not _marks.has("notice"):
			_marks["gap"] = _gap(0)
		_mark("notice", _mood(0) == NOTICING, f)
		_mark("engage", _mood(0) == ENGAGED, f)
		_mark("tell", _telegraphing(_foe(0)), f)
		_place(300.0 + maxf(EnemySenses.SIGHT_AHEAD + 40.0 - float(f), 400.0)))
	_expect(_at("notice") > 0 and absf(float(_marks.get("gap", 0.0)) - EnemySenses.SIGHT_AHEAD) <= 1.5, "앞쪽 시야 끝에서 알아채야 한다. 실제 %s" % str(_marks.get("gap")))
	_expect(absi(_at("engage") - _at("notice") - 21) <= 1, "느낌표는 0.35초(21프레임)여야 한다. 실제 %d" % (_at("engage") - _at("notice")))
	_expect(_at("tell") >= _at("engage"), "느낌표가 떠 있는 동안 공격을 예고했다")

func _sc_rule_sight_back() -> void:
	_spawn(PATROL, Vector2(300.0, 590.0), {"post": true, "face": -1})
	await _play(260, func(f: int) -> void:
		if _mood(0) == NOTICING and not _marks.has("notice"):
			_marks["gap"] = _gap(0)
			_marks["dir"] = int(_foe(0).get("dir"))
		_mark("notice", _mood(0) == NOTICING, f)
		_place(300.0 + maxf(300.0 - float(f), 100.0)))
	_expect(absf(float(_marks.get("gap", 0.0)) - EnemySenses.SIGHT_BEHIND) <= 1.5, "등 뒤는 140px 에서 알아채야 한다. 실제 %s" % str(_marks.get("gap")))
	_expect(int(_marks.get("dir", 0)) == 1, "알아챈 순간 요원 쪽으로 돌아서야 한다")

func _sc_rule_sight_wall() -> void:
	_solid(450.0, 480.0, 20.0, 120.0)
	_spawn(PATROL, Vector2(300.0, 590.0), {"post": true, "face": 1})
	await _play(200, func(f: int) -> void:
		_mark("notice", _mood(0) != UNAWARE, f)
		_place(600.0 if f < 120 else 430.0))
	_expect(_at("notice") >= 120, "벽 너머의 요원을 봤다(%d프레임)" % _at("notice"))

func _sc_rule_sight_height() -> void:
	_spawn(PATROL, Vector2(300.0, 590.0), {"post": true, "face": 1})
	await _play(160, func(f: int) -> void:
		_mark("notice", _mood(0) != UNAWARE, f)
		_place(500.0, FLOOR_Y - (184.0 if f < 80 else 168.0)))
	_expect(_at("notice") >= 80, "위아래 176px 밖의 요원을 봤다(%d프레임)" % _at("notice"))

# 총소리 340, 수류탄 520. 소리를 못 듣는 적은 어느 쪽에도 깨지 않는다. 총알이 날아오는 동안에는 아무도 돌아보지 않는다.
func _sc_rule_hear() -> void:
	for x in [630.0, 650.0, 600.0]:
		_spawn(PATROL, Vector2(float(x), 590.0), {"post": true, "face": 1, "deaf": float(x) == 600.0})
	_place(300.0)
	var after: Array = []
	await _play(110, func(f: int) -> void:
		if f == 20:
			EnemySenses.make_noise(_player, _player.global_position, EnemySenses.HEAR_SHOT)
		if f == 70:
			EnemySenses.make_noise(_player, _player.global_position, EnemySenses.HEAR_BLAST)
		if f == 42 or f == 52 or f == 102:      # 총알은 330px 를 22프레임에 난다
			after.append([_mood(0), _mood(1), _mood(2)]))
	_expect(EnemySenses.SHOT_SPEED == Bullet.BASE_SPEED, "총알의 빠르기가 두 곳에서 다르다")
	_expect(after[0] == [UNAWARE, UNAWARE, UNAWARE], "총알이 닿기 전에 돌아봤다. 실제 %s" % str(after[0]))
	_expect(after[1] == [NOTICING, UNAWARE, UNAWARE], "총소리는 340px 안의 귀 있는 적만 듣는다. 실제 %s" % str(after[1]))
	_expect(after[2] == [ENGAGED, NOTICING, UNAWARE], "수류탄은 520px 까지 들린다. 실제 %s" % str(after[2]))

func _sc_rule_hear_gate() -> void:
	_spawn(PATROL, Vector2(560.0, 590.0), {"post": true, "face": 1})
	_place(300.0)
	_world.gate_x = 430.0
	await _play(80, func(f: int) -> void:
		_mark("notice", _mood(0) != UNAWARE, f)
		if f == 20 or f == 50:
			EnemySenses.make_noise(_player, _player.global_position, EnemySenses.HEAR_SHOT)
		if f == 40:
			_world.gate_x = INF)
	_expect(_at("notice") > 50, "닫힌 관문 너머로 소리가 갔다(%d프레임)" % _at("notice"))

# 등을 보인 방패병은 첫 발을 등에 맞고 나서 방패를 돌린다.
func _sc_rule_hear_shield() -> void:
	_spawn(SHIELD, Vector2(600.0, 590.0), {"post": true, "face": 1})
	_place(300.0)
	var hp: Array = []
	await _play(60, func(f: int) -> void:
		if f == 20:
			EnemySenses.make_noise(_player, _player.global_position, EnemySenses.HEAR_SHOT)
		if f == 40:      # 총알이 300px 를 날아온 때다
			hp.append(int(_foe(0).get("hp")))
			_hit(0, 1, 1)
			hp.append(int(_foe(0).get("hp"))))
	_expect(int(hp[1]) < int(hp[0]), "등에 쏜 첫 발을 방패로 막았다")
	_expect(int(_foe(0).get("dir")) == -1, "맞은 다음에는 쏜 쪽으로 방패를 돌려야 한다")

func _sc_rule_pain() -> void:
	_spawn(PATROL, Vector2(500.0, 590.0), {"post": true, "face": -1})
	_place(900.0)
	await _play(60, func(f: int) -> void:
		if f == 20:
			_hit(0, 1, -1)
			_expect(_mood(0) == NOTICING and int(_foe(0).get("dir")) == 1, "맞고 살아남으면 쏜 쪽으로 돌아봐야 한다"))

# 모르고 있던 적도 첫 발에 하얗게 번쩍인다. 맞은 자리에서 알아채며 자세를 고치느라 그 색이 지워지면 맞았는지 알 수 없다.
func _sc_rule_flash() -> void:
	var kinds: Array = [PATROL, SHIELD, GRENADIER]   # 맞고도 살아 있는 종류만 본다
	for i in kinds.size():
		_spawn(int(kinds[i]), Vector2(500.0 + 130.0 * float(i), 590.0), {"post": true, "face": -1})
	_place(1500.0)
	await _play(30, func(f: int) -> void:
		if f == 20:
			for i in kinds.size():
				_hit(i, 1, -1)
				_expect(_alive(_foe(i)) and _mood(i) == NOTICING, "%d번 종류가 맞고 살아남아 알아채야 시험이 된다" % int(kinds[i]))
				var look: Color = (_foe(i).get("visual") as Node2D).modulate
				_expect(look == Enemy.HIT_FLASH, "%d번 종류가 첫 발에 번쩍이지 않았다. 실제 색 %s" % [int(kinds[i]), str(look)]))

# 벽에 부딪힌 뒤 등을 벽에 댄 채 돌아서 달려들어도 끝까지 달린다. 등 뒤의 벽은 앞을 막은 벽이 아니다.
func _sc_rule_rush_wall() -> void:
	_solid(620.0, 300.0, 40.0, 300.0)
	_solid(1620.0, 300.0, 40.0, 300.0)
	for i in 2:
		var act: int = 3 if i == 0 else 2    # 돌진, 밀치기
		var base: float = 1000.0 * float(i)
		_spawn(PATROL if i == 0 else SHIELD, Vector2(base + 490.0, 590.0), {"roused": true, "face": 1})
		var seen: Array = [0, 0, 0.0, -1]      # 달려든 횟수, 앞 프레임의 상태, 둘째 돌진을 시작한 자리, 둘째에 달린 거리
		await _play(420, func(f: int) -> void:
			var st: int = _state(i)
			if st == act and int(seen[1]) != act:
				seen[0] = int(seen[0]) + 1
				seen[2] = _foe(i).global_position.x
				_note("start%d=%.4f wall=%s" % [i, float(seen[2]), str(_foe(i).is_on_wall())])
			elif st != act and int(seen[1]) == act and int(seen[0]) == 2:
				seen[3] = int(absf(_foe(i).global_position.x - float(seen[2])))
			seen[1] = st
			# 처음에는 벽 쪽에 서서 달려들게 하고, 달려드는 동안 위로 비켰다가 반대편에 내려선다.
			if int(seen[0]) == 0:
				_place(base + 595.0)
			elif int(seen[0]) == 1 and st == act:
				_place(base + 595.0, 300.0)
			else:
				_place(base + 455.0)
				if i == 1 and int(seen[0]) == 1:
					_brain(1).set("shove_cd", 0.0))
		_expect(int(seen[0]) >= 2, "%d번째 적이 두 번 달려들지 않아 시험이 되지 않는다" % i)
		_expect(int(seen[3]) >= 60, "%d번째 적이 등 뒤의 벽에 걸려 달리다 말았다. 실제 %dpx" % [i, int(seen[3])])

# 높이가 같은 옆 발판에 요원이 서 있다. 건너갈 수 없으니 달려들지 말고 쏘아야 한다. 지하 주차장 위층의 두 발판과 같은 자리다.
func _sc_rule_rush_ledge() -> void:
	_plank(1090.0, 350.0, 220.0)
	_plank(1350.0, 350.0, 220.0)
	_spawn(PATROL, Vector2(1400.0, 340.0), {"post": true, "roused": true, "face": -1})
	_place(1280.0, 350.0)
	var red: Array = [0, 0]      # 붉게 번쩍인 횟수, 앞 프레임의 상태
	await _play(480, func(_f: int) -> void:
		if _state(0) == PatrolBehavior.State.TELEGRAPH and int(red[1]) != PatrolBehavior.State.TELEGRAPH:
			red[0] = int(red[0]) + 1
		red[1] = _state(0))
	_expect(_brain(0).shots >= 2, "옆 발판의 요원을 8초 동안 %d번 쏘았다. 달려들 자리가 없는데 번쩍이기만 %d번 했다" % [_brain(0).shots, int(red[0])])

# 발판 끝 앞에서 달려드는 적. 번쩍였으면 끝까지 달리고, 떨어지지 않으며, 달릴 자리가 없으면 아예 번쩍이지 않는다.
# 번쩍인 뒤 몇 걸음 만에 멈춰 1초를 서 있으면, 공격이 고장 난 것처럼 보이고 끝에 선 요원은 아무것도 하지 않아도 산다.
func _sc_rule_rush_edge() -> void:
	var edge: float = 1500.0
	_plank(900.0, 350.0, 600.0)
	_plank(1540.0, 350.0, 400.0)
	for back in [60.0, 90.0, 120.0, 160.0]:      # 순찰병이 선 자리. 끝에서 이만큼 안쪽이다. 60이면 물러나 자리를 벌린 뒤에 달려든다
		_place(edge - 20.0, 350.0)
		var i: int = _foes.size()
		_spawn(PATROL, Vector2(edge - back, 340.0), {"roused": true, "face": 1})
		var run: Array = [INF, -INF, 0]          # 달리기 시작한 자리, 달려간 가장 먼 자리, 요원이 맞은 횟수
		run[2] = _player.hits
		await _play(110, func(_f: int) -> void:
			if _state(i) in [PatrolBehavior.State.CHARGING, PatrolBehavior.State.STRIKING]:      # 60 과 90 은 요원의 바로 앞이라 거의 달리지 않고 친다
				run[0] = minf(float(run[0]), _foe(i).global_position.x)
			if is_finite(float(run[0])):
				run[1] = maxf(float(run[1]), _foe(i).global_position.x))
		_expect(float(run[1]) >= edge - 20.0 - EnemyStrike.REACH, "끝에서 %.0fpx 안쪽에서 번쩍이고 요원에게서 %.0fpx 앞에 멈췄다" % [back, edge - 20.0 - float(run[1])])
		_expect(float(run[1]) <= edge - 20.0 and _foe(i).global_position.y < 352.0, "발판 끝에서 떨어졌다. x=%.0f" % float(run[1]))
		_expect(_player.hits == int(run[2]) + 1, "발판 끝에 가만히 선 요원을 한 번 치지 못했다(%d번). 끝에서 %.0fpx 앞에 멈췄다" % [_player.hits - int(run[2]), edge - float(run[1])])
		_foe(i).queue_free()
		await _play(2)
	# 방패병이 끝에 서 있고 요원은 건너편 발판에 있다. 밀칠 자리가 없으니 번쩍이지 않고 버틴다.
	_place(edge + 60.0, 350.0)
	var s: int = _foes.size()
	_spawn(SHIELD, Vector2(edge - 40.0, 340.0), {"roused": true, "face": 1})
	var tells: Array = [0]
	await _play(240, func(_f: int) -> void:
		if _state(s) != ShieldBehavior.State.GUARD:
			tells[0] = int(tells[0]) + 1)
	_expect(int(tells[0]) == 0, "밀칠 자리가 없는 방패병이 턱 끝에서 %d프레임 동안 방패를 당기거나 앞을 열고 서 있었다" % int(tells[0]))
	_foe(s).queue_free()
	await _play(2)
	# 폭탄병은 끝까지 달려와 선다.
	_place(edge + 240.0, 350.0)
	var b: int = _foes.size()
	_spawn(BOMBER, Vector2(edge - 420.0, 340.0), {"roused": true, "face": 1})
	await _play(300)
	_expect(_alive(_foe(b)) and _foe(b).global_position.y < 352.0, "폭탄병이 발판에서 떨어졌다")
	var left: float = edge - _foe(b).global_position.x
	_expect(left < 45.0, "달려오던 폭탄병이 턱에서 %.0fpx 나 앞에 멈췄다" % left)

# 두 발판 사이의 틈. 감시탑의 두 층처럼 10px 벌어진 곳은 몸이 걸쳐 지나가므로 달리던 적이 멈추지 않는다.
# 40px 은 눈에도 끊겨 보이는 틈이다. 어디에 서 있든 번쩍이지 않는다. 드문드문 살피면 사이에 낀 틈을 놓친다.
func _sc_rule_rush_gap() -> void:
	var edge: float = 1000.0
	_plank(600.0, 350.0, edge - 600.0)
	_plank(edge + 10.0, 350.0, 500.0)
	for back in [37.0, 44.0, 70.0, 100.0]:
		_place(edge - back + 168.0, 350.0)
		var i: int = _foes.size()
		_spawn(PATROL, Vector2(edge - back, 340.0), {"roused": true, "face": 1})
		var run: Array = [INF, -INF]
		await _play(80, func(_f: int) -> void:
			if _state(i) == PatrolBehavior.State.CHARGING:
				run[0] = minf(float(run[0]), _foe(i).global_position.x)
				run[1] = maxf(float(run[1]), _foe(i).global_position.x))
		_expect(float(run[1]) > edge, "틈에서 %.0fpx 앞에 선 순찰병이 %.0fpx 만 달리고 멈췄다" % [back, float(run[1]) - float(run[0])])
		_foe(i).queue_free()
		await _play(2)
	_place(edge + 80.0, 350.0)
	var s: int = _foes.size()
	_spawn(SHIELD, Vector2(edge - 50.0, 340.0), {"roused": true, "face": 1})
	var hits: int = _player.hits
	await _play(80)
	_expect(_player.hits > hits and _foe(s).global_position.x > edge, "방패병이 틈 앞에서 밀치기를 멈췄다. x=%.0f" % _foe(s).global_position.x)
	_foe(s).queue_free()
	await _play(2)
	_place(edge + 260.0, 350.0)
	var b: int = _foes.size()
	_spawn(BOMBER, Vector2(edge - 150.0, 340.0), {"roused": true, "face": 1})
	await _play(150)
	_expect(not _alive(_foe(b)) or _foe(b).global_position.x > edge + 20.0, "폭탄병이 틈 앞에서 멈췄다. x=%.0f" % (_foe(b).global_position.x if _alive(_foe(b)) else 0.0))
	if _alive(_foe(b)):
		_foe(b).queue_free()
	await _play(2)
	_plank(2000.0, 350.0, 300.0)
	_plank(2340.0, 350.0, 400.0)
	for back in [40.0, 48.0, 56.0, 64.0, 72.0, 80.0, 88.0, 96.0, 104.0]:
		_place(2360.0, 350.0)
		var w: int = _foes.size()
		_spawn(PATROL, Vector2(2300.0 - back, 340.0), {"roused": true, "face": 1})
		var red: Array = [0]
		await _play(40, func(_f: int) -> void:
			if _state(w) == PatrolBehavior.State.TELEGRAPH:
				red[0] = int(red[0]) + 1)
		_expect(int(red[0]) == 0, "40px 벌어진 틈에서 %.0fpx 앞에 선 순찰병이 건너편 요원에게 달려들려고 번쩍였다" % back)
		_foe(w).queue_free()
		await _play(2)

# 내려오는 셔터 밑에 적이 서 있으면 셔터가 기다린다. 그대로 내려오면 적이 바닥 속으로 밀려 들어간다.
# 닫히는 문의 옆에 붙어 선 적은 문을 붙들지 않는다.
func _sc_rule_shutter() -> void:
	var door := CycleShutter.new()
	_world.add_child(door)
	door.setup({"x": 600.0, "open": 0.5, "closed": 30.0}, FLOOR_Y)
	_spawn(PATROL, Vector2(600.0, 590.0), {"post": true, "face": 1})
	_place(-900.0)
	var low: Array = [0.0]
	await _play(180, func(_f: int) -> void:
		low[0] = maxf(float(low[0]), _foe(0).global_position.y - FLOOR_Y))
	_expect(float(low[0]) < 2.0, "셔터가 밑에 선 적을 바닥 속으로 %dpx 밀어 넣었다" % int(low[0]))
	_foe(0).global_position.x = 600.0 - CycleShutter.DOOR_W * 0.5 - 19.0
	await _play(120)
	_expect(door.position.y + CycleShutter.DOOR_H * 0.5 > FLOOR_Y - 1.0, "문 옆에 붙어 선 적 때문에 셔터가 %dpx 떠 있다" % int(FLOOR_Y - door.position.y - CycleShutter.DOOR_H * 0.5))

# 반쯤 내려온 셔터에 붙어 서서 기다려도 셔터는 마저 닫혔다가 다시 열린다. 밑에 서 있으면 내려오지 않는다.
func _sc_rule_shutter_wait() -> void:
	var half: float = CycleShutter.DOOR_H * 0.5
	var door := CycleShutter.new()
	_world.add_child(door)
	door.setup({"x": 600.0, "open": 0.5, "closed": 1.0}, FLOOR_Y)
	_place(200.0)
	await _play(420, func(f: int) -> void:
		var bottom: float = door.position.y + half
		_mark("low", bottom > FLOOR_Y - 40.0, f)
		_mark("shut", bottom > FLOOR_Y - 1.0, f)
		_mark("again", _at("shut") >= 0 and bottom < FLOOR_Y - 200.0, f)
		if _at("low") >= 0 and _at("again") < 0:
			_place(600.0 - CycleShutter.DOOR_W * 0.5 - 14.0))   # 요원의 몸이 문 옆면에 닿는 자리
	_expect(_at("again") >= 0, "문에 붙어 기다리는 동안 셔터가 바닥에서 %dpx 뜬 채 멈춰 있다" % int(FLOOR_Y - door.position.y - half))
	var least: Array = [INF]
	_place(600.0)
	await _play(240, func(_f: int) -> void:
		least[0] = minf(float(least[0]), FLOOR_Y - door.position.y - half))
	_expect(float(least[0]) >= 56.0, "요원이 밑에 서 있는데 셔터가 바닥에서 %dpx 까지 내려왔다" % int(least[0]))

# 발판 바로 밑에 선 요원 위에서 저격수가 좌우로 떨지 않는다.
func _sc_rule_sniper_below() -> void:
	_plank(400.0, 440.0, 400.0)
	_spawn(SNIPER, Vector2(560.0, 430.0), {"face": 1})
	_place(600.5)
	var seen: Array = [0, 0.0]   # 몸을 뒤집은 횟수, 앞 프레임의 좌우
	await _play(240, func(_f: int) -> void:
		var way: float = signf((_foe(0).get("visual") as Node2D).scale.x)
		if way != float(seen[1]):
			seen[0] = int(seen[0]) + 1
		seen[1] = way)
	_expect(int(seen[0]) <= 3, "요원이 바로 밑에 서 있는 4초 동안 몸을 %d번 뒤집었다" % int(seen[0]))

# 저지선의 저격 발판과 디딤판을 옮겨 놓은 자리(발판 255~425, 디딤판 465~575).
func _nest_and_step() -> void:
	_plank(255.0, FLOOR_Y - 300.0, 170.0)
	_plank(465.0, FLOOR_Y - 132.0, 110.0)
	_spawn(SNIPER, Vector2(340.0, FLOOR_Y - 330.0))

# 저격수가 지키는 발판 끝에 올라선 요원은 그의 몸에 닿아도 다치지 않고, 저격수는 요원이 다가와도 뒤로 물러나지 않는다.
func _sc_rule_sniper_landing() -> void:
	_nest_and_step()
	var top: float = FLOOR_Y - 300.0
	var step: float = FLOOR_Y - 132.0
	var near: Array = [INF, 0.0, 0.0, 0]      # 가장 가까웠던 거리, 디딤판에 오를 때 저격수의 자리, 그 뒤로 물러난 거리, 그때까지 맞은 횟수
	await _play(420, func(f: int) -> void:
		_walk([[0, 800], [200, 800], [245, 620], [256, 580, step - 24.0], [267, 530, step], [279, 480, top - 20.0], [290, 437, top], [330, 400, top], [420, 400, top]], f)
		if f == 245:
			near[1] = _foe(0).global_position.x
			near[3] = _player.hits
		if f >= 267:
			near[0] = minf(float(near[0]), _foe(0).global_position.distance_to(_player.global_position))
			near[2] = maxf(float(near[2]), float(near[1]) - _foe(0).global_position.x))
	_expect(float(near[1]) > 400.0, "저격수가 발판 끝에 서 있지 않아 시험이 되지 않는다. x=%.0f" % float(near[1]))
	_expect(float(near[0]) < 30.0, "요원이 저격수에게 닿지 않아 시험이 되지 않는다. 가장 가까운 거리 %.0f" % float(near[0]))
	_expect(float(near[2]) < 4.0, "저격수가 다가온 요원 앞에서 뒤로 %.0fpx 물러났다" % float(near[2]))
	_expect(_player.hits - int(near[3]) <= _brain(0).shots, "저격수의 몸에 닿아 다쳤다. 맞은 횟수 %d, 쏜 횟수 %d" % [_player.hits - int(near[3]), _brain(0).shots])
	var before: int = _brain(0).shots
	_place(800.0)
	await _play(300)
	_expect(_brain(0).shots >= before + 2, "요원이 멀어졌는데 다시 쏘지 않는다. x=%.0f, 5초 동안 쏜 횟수 %d" % [
			_foe(0).global_position.x, _brain(0).shots - before])

# 디딤판에 서 있거나 그 언저리에서 뛰기만 하는 요원 위에서 저격수가 왔다 갔다 하지 않는다.
func _sc_rule_sniper_foot() -> void:
	_nest_and_step()
	for spot in [[470.0, 132.0, 0.0], [530.0, 132.0, 0.0], [500.0, 0.0, 192.0]]:     # 자리, 바닥에서 띄운 높이, 뛰는 높이
		var x: float = spot[0]
		var up: float = spot[1]
		var leap: float = spot[2]
		_place(800.0)
		await _play(150)
		var seen: Array = [0, 0.0]   # 걷는 쪽을 바꾼 횟수, 마지막으로 걸은 쪽
		await _play(420, func(f: int) -> void:
			var k: float = float(f % 46) / 46.0      # 0.77초마다 한 번 뛴다
			_place(x, FLOOR_Y - up - leap * 4.0 * k * (1.0 - k))
			var way: float = signf(_foe(0).velocity.x)
			if way != 0.0 and way != float(seen[1]):
				seen[0] = int(seen[0]) + 1
				seen[1] = way)
		_expect(int(seen[0]) <= 2, "요원이 (%.0f, %.0f)에 머문 7초 동안 걷는 쪽을 %d번 바꾸었다" % [x, up, int(seen[0])])

# 붙박이로 세운 저격수는 정해 준 쪽을 보고 서서, 발판 밑으로 지나가는 요원을 따라 걷지 않는다. 올라온 요원은 쏜다.
func _sc_rule_sniper_post() -> void:
	_plank(500.0, 440.0, 560.0)
	_spawn(SNIPER, Vector2(980.0, 430.0), {"face": -1, "post": true})
	var rig: ActorRig = _foe(0).get("visual") as ActorRig
	_expect(rig.scale.x * rig.squash.x < 0.0, "왼쪽을 지키는 저격수가 처음에 오른쪽을 보고 있다")
	var far: Array = [0.0]
	await _play(300, func(f: int) -> void:
		_walk([[0, 420], [240, 1380]], f)
		far[0] = maxf(float(far[0]), absf(_foe(0).global_position.x - 980.0)))
	_expect(float(far[0]) < 1.0, "붙박이 저격수가 밑을 지나가는 요원을 따라 %.0fpx 걸었다" % float(far[0]))
	_expect(_brain(0).shots == 0, "발판에 가린 요원을 쏘았다")
	_place(520.0, 440.0)
	await _play(120)
	_expect(_brain(0).shots >= 1, "발판 끝에 올라온 요원을 2초 동안 쏘지 않았다")

# 곧게 뛰어오른 요원 밑에 들어온 폭탄병이 좌우로 떨지 않는다. 저격수와 같은 까닭이다.
func _sc_rule_bomber_below() -> void:
	_spawn(BOMBER, Vector2(900.0, 590.0), {"roused": true})
	var seen: Array = [0, 0.0]   # 몸을 뒤집은 횟수, 앞 프레임의 좌우
	await _play(150, func(_f: int) -> void:
		_place(600.5, 480.0 if _gap(0) < 150.0 else FLOOR_Y)   # 층은 바닥 그대로이고 몸만 공중에 있다
		var way: float = signf((_foe(0).get("visual") as Node2D).scale.x)
		if way != float(seen[1]):
			seen[0] = int(seen[0]) + 1
		seen[1] = way)
	_expect(_gap(0) < 10.0, "폭탄병이 요원 밑까지 오지 않아 시험이 되지 않는다. %.0fpx" % _gap(0))
	_expect(int(seen[0]) <= 3, "요원이 머리 위에 떠 있는 동안 몸을 %d번 뒤집었다" % int(seen[0]))

func _sc_rule_grief() -> void:
	for x in [300.0, 580.0, 640.0]:
		_spawn(PATROL, Vector2(float(x), 590.0), {"post": true, "face": 1})
	_place(-900.0)
	await _play(90, func(f: int) -> void:
		_mark("near", _mood(1) == NOTICING, f)
		_mark("far", _mood(2) != UNAWARE, f)
		if f == 20:
			_hit(0, 9, 1))
	_expect(absi(_at("near") - 36) <= 1, "280px 옆의 동료는 0.25초 뒤에 알아채야 한다. 실제 %d프레임" % (_at("near") - 20))
	_expect(_at("far") < 0, "340px 떨어진 적까지 알아챘다")

# 놓치면 자리로 돌아가 다시 순찰한다.
func _sc_rule_lose() -> void:
	_solid(1100.0, 300.0, 30.0, 300.0)
	_spawn(PATROL, Vector2(300.0, 590.0), {"face": 1})
	await _play(1300, func(f: int) -> void:
		_mark("engage", _mood(0) == ENGAGED, f)
		_mark("lost", _mood(0) == LOST, f)
		if _marks.has("lost"):
			_mark("home", _mood(0) == UNAWARE, f)
			if _at("home") == f:
				_marks["x"] = _foe(0).global_position.x
		_place(640.0 if f < 60 else 2300.0))
	_expect(_at("lost") - 60 >= 239 and _at("lost") - 60 <= 262, "4초 동안 안 보이면 놓쳐야 한다. 실제 %.1f초" % (float(_at("lost") - 60) / 60.0))
	_expect(_at("home") > 0 and absf(float(_marks.get("x", 0.0)) - 300.0) <= 15.0, "처음 자리로 돌아와야 한다. 실제 %s" % str(_marks.get("x")))

func _sc_rule_post() -> void:
	_plank(420.0, 470.0, 260.0)
	_spawn(PATROL, Vector2(300.0, 590.0), {"post": true, "face": -1})
	_place(1200.0)
	var off: Array = [0.0, 0.0]
	await _play(560, func(f: int) -> void:
		if f == 200:
			off[0] = absf(_foe(0).global_position.x - 300.0)
			_hit(0, 1, -1)
		if f > 200:
			_place(660.0, 470.0)
			off[1] = maxf(float(off[1]), FLOOR_Y - _foe(0).global_position.y))
	_expect(float(off[0]) < 1.0, "제자리 경비가 순찰했다")
	_expect(_mood(0) == ENGAGED and float(off[1]) < 4.0, "제자리 경비는 층을 옮기지 않는다. 오른 높이 %.0f" % float(off[1]))

# 혼자 있는 순찰병의 박자. 조준 0.7초, 두 번 쏜 뒤에는 거리를 좁혀 들이받는다. 멀리 서 있었으면 다가가다가 한 번 더 쏜다.
# 처음에 지키는 거리는 경비마다 다르므로(PatrolBehavior.GAPS) 셋을 다 본다.
func _sc_rule_patrol_rhythm() -> void:
	await _patrol_rhythm(0)

func _sc_rule_patrol_rhythm_mid() -> void:
	await _patrol_rhythm(1)

func _sc_rule_patrol_rhythm_far() -> void:
	await _patrol_rhythm(2)

func _patrol_rhythm(slot: int) -> void:
	_spawn(PATROL, Vector2(300.0, 590.0), {"roused": true})
	(_brain(0) as PatrolBehavior).gap_slot = slot
	_place(640.0)
	var log: Dictionary = {"aim": -1, "shots": [], "short": 0, "tell": -1, "rush": -1}
	await _play(900, func(f: int) -> void:
		if not _alive(_foe(0)):
			return
		var st: int = _state(0)
		if st == PatrolBehavior.State.FIRING and (_brain(0) as PatrolBehavior).fire_armed:
			if int(log["aim"]) < 0:
				log["aim"] = f
		elif int(log["aim"]) >= 0:
			(log["shots"] as Array).append(f)
			log["short"] = maxi(int(log["short"]), 42 - (f - int(log["aim"])))
			log["aim"] = -1
		if st == PatrolBehavior.State.TELEGRAPH and int(log["tell"]) < 0:
			log["tell"] = f
			log["n"] = (log["shots"] as Array).size()
		if st == PatrolBehavior.State.CHARGING and int(log["rush"]) < 0:
			log["rush"] = f)
	var shots: Array = log["shots"]
	_expect(shots.size() >= 2 and int(log["short"]) <= 1, "조준은 0.7초 이상이어야 한다. 모자란 프레임 %d" % int(log["short"]))
	_expect(shots.size() >= 2 and int(shots[1]) - int(shots[0]) >= 126, "사격 간격이 2.1초보다 짧다")
	_expect(int(log["tell"]) > 0 and int(log.get("n", 0)) in [2, 3], "두세 번 쏜 뒤 들이받아야 한다. 실제 %s번" % str(log.get("n")))
	_expect(int(log["rush"]) - int(log["tell"]) >= 26, "돌진 예고는 0.45초 이상이어야 한다. 실제 %d프레임" % (int(log["rush"]) - int(log["tell"])))

# 요원이 발판 위에 있으면 웅크렸다가 뛰어오른다. 요원에게서 110px 안쪽에는 내려서지 않는다.
func _sc_rule_patrol_climb() -> void:
	_plank(560.0, 460.0, 420.0)
	_spawn(PATROL, Vector2(300.0, 590.0), {"roused": true})
	_place(950.0, 460.0)
	await _play(700, func(f: int) -> void:
		var e := _foe(0)
		var foot: EnemyFooting = (_brain(0) as PatrolBehavior).foot
		_mark("throw", foot.roping, f)
		_mark("pull", foot.step == EnemyFooting.Step.WIRE, f)
		_mark("over", _marks.has("pull") and foot.step != EnemyFooting.Step.WIRE, f)
		_expect(not (foot.roping and _brain(0).is_telegraphing()), "줄에 매달린 채 겨눴다")
		if e.is_on_floor() and absf(e.global_position.y - 460.0) < 3.0 and not _marks.has("land"):
			_marks["land"] = f
			_marks["gap"] = _gap(0))
	_expect(_at("throw") > 0, "140px 높은 발판에 줄을 쏘지 않았다")
	_expect(_at("pull") - _at("throw") >= 18, "줄을 쏘고 %d프레임 만에 끌려 올라갔다" % (_at("pull") - _at("throw")))
	_expect(_at("over") - _at("pull") >= 34 and _at("over") - _at("pull") <= 56, "끌려 올라가는 데 %d프레임이 걸렸다" % (_at("over") - _at("pull")))
	_expect(_at("land") > 0, "발판 위의 요원을 따라 오르지 못했다")
	_expect(float(_marks.get("gap", 0.0)) >= 105.0, "요원에게 너무 가까이 내려섰다(%s)" % str(_marks.get("gap")))

# 사람은 86px 까지의 발판에만 발로 뛰어오른다. 뜨는 높이는 요원의 한 번 점프를 넘지 않는다. 로봇은 170px 까지 뛰어오르고 줄을 쓰지 않는다.
func _climb_by_foot(up: float, robot: bool, most: float) -> void:
	_plank(560.0, FLOOR_Y - up, 420.0)
	_spawn(PATROL, Vector2(300.0, 590.0), {"roused": true, "robot": robot})
	_place(950.0, FLOOR_Y - up)
	var top: Array = [0.0]
	await _play(500, func(f: int) -> void:
		var e := _foe(0)
		var foot: EnemyFooting = (_brain(0) as PatrolBehavior).foot
		_mark("crouch", (_brain(0) as PatrolBehavior).crouching, f)
		_mark("rope", foot.roping, f)
		if _marks.has("crouch"):
			_mark("leap", not e.is_on_floor(), f)
		_mark("land", _marks.has("leap") and e.is_on_floor() and absf(e.global_position.y - (FLOOR_Y - up)) < 3.0, f)
		if not _marks.has("land"):
			top[0] = maxf(float(top[0]), FLOOR_Y - e.global_position.y))
	_expect(_at("leap") - _at("crouch") >= 14, "웅크린 시간이 0.25초보다 짧다")
	_expect(_at("land") > 0, "%.0fpx 높은 발판으로 뛰어오르지 못했다" % up)
	_expect(not _marks.has("rope"), "발로 오를 수 있는데 줄을 쏘았다")
	_expect(float(top[0]) <= most, "%.0fpx 까지 떴다" % float(top[0]))

func _sc_rule_patrol_hop() -> void:
	await _climb_by_foot(80.0, false, 105.0)

func _sc_rule_robot_climb() -> void:
	await _climb_by_foot(150.0, true, 190.0)

# 줄에 매달린 경비를 개머리나 불빛으로 끊으면 줄을 놓치고 떨어진다. 줄은 남지 않는다.
func _sc_rule_wire_fall() -> void:
	_plank(560.0, 460.0, 420.0)
	_spawn(PATROL, Vector2(300.0, 590.0), {"roused": true})
	_place(950.0, 460.0)
	var foot: EnemyFooting = (_brain(0) as PatrolBehavior).foot
	await _play(500, func(f: int) -> void:
		if foot.step == EnemyFooting.Step.WIRE and foot.hauled > 0.4 and not _marks.has("cut"):
			_marks["cut"] = f
			_foe(0).call("shove", -1, 30.0, 1)
		if _marks.has("cut") and f == _at("cut") + 45:
			_marks["low"] = _foe(0).global_position.y
			_marks["wires"] = _world.get_children().filter(func(n: Node) -> bool: return n is EnemyWire).size())
	_expect(_marks.has("cut"), "줄을 타지 않았다")
	_expect(float(_marks.get("low", 0.0)) > FLOOR_Y - 5.0, "줄을 끊었는데 떨어지지 않았다(%s)" % str(_marks.get("low")))
	_expect(int(_marks.get("wires", 1)) == 0, "놓친 줄이 남아 있다")

# 자폭병도 사람이라 높은 발판에는 줄로 오른다.
func _sc_rule_wire_bomber() -> void:
	_plank(560.0, 460.0, 420.0)
	_spawn(BOMBER, Vector2(300.0, 590.0), {"roused": true})
	_place(950.0, 460.0)
	await _play(300, func(f: int) -> void:
		if _alive(_foe(0)):
			_mark("rope", (_brain(0) as BomberBehavior).foot.roping, f))
	_expect(_marks.has("rope"), "자폭병이 줄을 쏘지 않았다")

# 발판 위에서 요원을 내려다보면 쏘지 않고 먼저 내려온다. 발판을 뚫거나 끝에서 뛰어내린다.
func _sc_rule_patrol_descend() -> void:
	_plank(150.0, 460.0, 340.0)
	_spawn(PATROL, Vector2(300.0, 450.0), {"roused": true})
	_place(760.0)
	await _play(600, func(f: int) -> void:
		var e := _foe(0)
		_mark("down", e.is_on_floor() and e.global_position.y > 595.0, f)
		_mark("aim", _telegraphing(e), f))
	_expect(_at("down") > 0, "아래에 있는 요원을 따라 내려오지 못했다")
	_expect(_at("aim") > _at("down"), "높이가 다른데 겨눴다")

# 오를 자리가 없는 좁은 발판에 요원이 서 있다. 순찰병은 낮은 데서 뛰어올라 쏜다(EnemyLeap). 쳐다보고 서 있기만 하지 않는다.
# 요원 쪽으로 걸어 나가 떨어졌다가 같은 발판으로 다시 뛰어오르기를 되풀이하지도 않는다. 블랙아웃의 발판과 같은 자리다.
func _sc_rule_patrol_low_step() -> void:
	_plank(570.0, FLOOR_Y - 132.0, 100.0)
	_plank(830.0, FLOOR_Y - 72.0, 140.0)
	for from in [700.0, 760.0, 1100.0]:
		_place(620.0, FLOOR_Y - 132.0)
		var i: int = _foes.size()
		_spawn(PATROL, Vector2(from, 590.0), {"roused": true})
		var perched: Array = [0, false]
		await _play(600, func(_f: int) -> void: _count_perch(i, perched))
		_expect(int(perched[0]) <= 1, "x=%.0f 에서 온 순찰병이 10초 동안 발판에 %d번 올라섰다" % [from, int(perched[0])])
		_expect(_brain(i).shots >= 3, "x=%.0f 에서 온 순찰병이 10초 동안 %d번밖에 쏘지 않았다" % [from, _brain(i).shots])
		# 요원이 바닥으로 내려오면 붙들려 있지 않고 따라 내려온다.
		_place(420.0)
		await _play(180)
		_expect(_foe(i).global_position.y > FLOOR_Y - 5.0, "요원이 바닥에 내려왔는데 낮은 발판에 그대로 서 있다")
		_foe(i).queue_free()
		await _play(2)

# 바닥이 아닌 발판에 새로 올라선 횟수. 뛰어올라 쏘고 제자리에 내려온 것은 세지 않는다.
func _count_perch(i: int, seen: Array) -> void:
	var e := _foe(i)
	if e == null or not e.is_on_floor():
		return
	var up: bool = e.global_position.y < FLOOR_Y - 40.0
	if up and not bool(seen[1]):
		seen[0] = int(seen[0]) + 1
	seen[1] = up

# 낮은 데 선 순찰병이 뛰어올라 쏜다. 겨누기 시작해서 쏠 때까지 0.7초는 걸리고, 총알은 선 요원의 몸을 지나는 높이로 나오고, 뛴 자리에 내려온다.
func _sc_rule_leap_shot() -> void:
	for up: float in [24.0, 40.0, 90.0, 118.0, 132.0, 160.0]:      # 118 까지는 사람, 그 위는 로봇이다
		_solid(640.0, FLOOR_Y - up, 100.0, 24.0)
		var plank: Node = _world.get_child(_world.get_child_count() - 1)
		_place(690.0, FLOOR_Y - up)
		var i: int = _foes.size()
		_spawn(PATROL, Vector2(330.0, 590.0), {"roused": true, "robot": up > 120.0})
		var log: Dictionary = {"top": 0.0, "aim": -1, "short": 0, "high": -INF, "low": INF, "drift": 0.0, "x": 0.0, "fired": 0}
		await _play(600, func(f: int) -> void:
			var brain := _brain(i) as PatrolBehavior
			log["top"] = maxf(float(log["top"]), FLOOR_Y - _foe(i).global_position.y)
			if brain.fire_armed and int(log["aim"]) < 0:
				log["aim"] = f
				log["x"] = _foe(i).global_position.x
			elif not brain.fire_armed and int(log["aim"]) >= 0:
				if brain.shots > int(log["fired"]):
					log["fired"] = brain.shots
					log["short"] = maxi(int(log["short"]), 42 - (f - int(log["aim"])))
					var over: float = FLOOR_Y - up - (_foe(i).global_position.y - brain.leap.gun())      # 총알의 높이. 요원의 발에서 잰다
					log["high"] = maxf(float(log["high"]), over)
					log["low"] = minf(float(log["low"]), over)
					log["drift"] = maxf(float(log["drift"]), absf(_foe(i).global_position.x - float(log["x"])))
				log["aim"] = -1)
		_expect(_brain(i).shots >= 3, "높이가 %.0fpx 다른 요원에게 10초 동안 %d번밖에 쏘지 않았다" % [up, _brain(i).shots])
		_expect(int(log["short"]) <= 3, "뛰어서 쏠 때의 예고가 0.7초보다 %d프레임 짧다(높이 %.0f)" % [int(log["short"]), up])
		_expect(float(log["low"]) > 8.0 and float(log["high"]) < 46.0, "총알이 요원의 몸을 벗어난다. 발에서 %.0f~%.0fpx(높이 %.0f)" % [float(log["low"]), float(log["high"]), up])
		_expect(float(log["top"]) <= (182.0 if up > 120.0 else 105.0), "높이가 %.0fpx 다른 요원을 쏘려고 %.0fpx 까지 떴다" % [up, float(log["top"])])
		_expect((float(log["top"]) > 12.0) == (up > 30.0), "높이가 %.0fpx 다른 요원에게 %.0fpx 떴다" % [up, float(log["top"])])
		_expect(float(log["drift"]) < 3.0, "뛰면서 옆으로 %.0fpx 흘렀다" % float(log["drift"]))
		_foe(i).queue_free()
		plank.queue_free()
		await _play(2)

# 요원보다 41px 높은 단에 선 경비 셋. 그 높이에서는 서로 맞힐 수 없으므로 내려와서 쏜다. 자리를 지키는 경비도 2초쯤 지나면 자리를 뜬다.
# 첫 방의 트럭 지붕과 문 앞의 단이 이렇게 놓여 있다(2026-12-31 사용자의 화면).
func _sc_rule_leap_down() -> void:
	_solid(423.0, FLOOR_Y - 99.0, 140.0, 24.0)
	_plank(740.0, FLOOR_Y - 140.0, 200.0)
	_place(470.0, FLOOR_Y - 111.0)
	_spawn(PATROL, Vector2(740.0, FLOOR_Y - 160.0), {"post": true, "face": -1, "roused": true})
	_spawn(PATROL, Vector2(700.0, FLOOR_Y - 160.0), {"roused": true})
	_spawn(PATROL, Vector2(800.0, FLOOR_Y - 160.0), {"roused": true})
	var log: Dictionary = {"quiet": 0, "most": 0, "shots": 0}
	await _play(720, func(_f: int) -> void:
		var shots: int = 0
		for k in 3:
			shots += _brain(k).shots
		log["quiet"] = 0 if shots > int(log["shots"]) else int(log["quiet"]) + 1
		log["shots"] = shots
		log["most"] = maxi(int(log["most"]), int(log["quiet"])))
	_expect(int(log["shots"]) >= 4, "12초 동안 셋이 %d번밖에 쏘지 않았다" % int(log["shots"]))
	_expect(int(log["most"]) <= 270, "%.1f초 동안 아무도 쏘지 않고 서 있었다" % (float(log["most"]) / 60.0))
	for k in 3:
		_expect(_brain(k).shots > 0, "%d번 경비는 한 번도 쏘지 않았다" % k)

# 뛰어올라도 머리 위가 막힌 자리에서는 트인 데로 걸어 나와 뛴다.
func _sc_rule_leap_roof() -> void:
	_plank(660.0, FLOOR_Y - 100.0, 90.0)
	_solid(330.0, FLOOR_Y - 96.0, 300.0, 24.0)
	_place(690.0, FLOOR_Y - 112.0)
	_spawn(PATROL, Vector2(300.0, 590.0), {"roused": true})
	await _play(600)
	_expect(_brain(0).shots >= 2, "머리 위가 막힌 자리에서 10초 동안 %d번 쏘았다" % _brain(0).shots)

# 차 곁에 붙은 요원을 떼로 온 경비가 지붕에서 내려다본다. 바라보기만 하지 않고 요원의 머리를 넘어 반대쪽에 내려선다.
# 차와 차 사이처럼 좁으면 요원의 앞으로 뛰어내린다. 어느 쪽이든 먼저 웅크리고, 내려서는 동안 요원의 몸에 닿지 않는다.
func _sc_rule_leap_over() -> void:
	for narrow: bool in [false, true]:
		_solid(400.0, FLOOR_Y - 64.0, 150.0, 64.0)
		var cars: Array = [_world.get_child(_world.get_child_count() - 1)]
		if narrow:
			_solid(664.0, FLOOR_Y - 72.0, 168.0, 72.0)
			cars.append(_world.get_child(_world.get_child_count() - 1))
		var stand: float = 645.0 if narrow else 600.0
		_place(stand)
		var i: int = _foes.size()
		_spawn(PATROL, Vector2(500.0, FLOOR_Y - 70.0), {"roused": true, "swarm": true})
		var log: Dictionary = {"bent": 0, "near": INF, "at": -1, "x": 0.0, "hit": 0}
		await _play(420, func(f: int) -> void:
			var brain := _brain(i) as PatrolBehavior
			var e := _foe(i)
			if int(log["at"]) >= 0:
				log["hit"] = int(log["hit"]) + int(brain.state in [PatrolBehavior.State.CHARGING, PatrolBehavior.State.STRIKING])
			elif brain.foot.step == EnemyFooting.Step.CROUCH:
				log["bent"] = int(log["bent"]) + 1
			elif brain.foot.step == EnemyFooting.Step.AIR:
				log["near"] = minf(float(log["near"]), e.global_position.distance_to(Vector2(stand, FLOOR_Y)))
			elif e.global_position.y > FLOOR_Y - 5.0:
				log["at"] = f
				log["x"] = e.global_position.x)
		var way: String = "차 사이" if narrow else "트인 데"
		_expect(int(log["at"]) >= 0 and int(log["at"]) < 260, "%s에서 %.1f초가 지나도록 지붕에 서 있었다" % [way, 7.0 if int(log["at"]) < 0 else float(log["at"]) / 60.0])
		_expect(int(log["bent"]) >= 12, "%s에서 웅크리지 않고 뛰었다(%d프레임)" % [way, int(log["bent"])])
		_expect(float(log["near"]) > 40.0, "%s에서 뛰는 동안 요원에게 %.0fpx까지 붙었다" % [way, float(log["near"])])
		_expect((float(log["x"]) < stand) == narrow, "%s에서 %.0f에 내려섰다(요원 %.0f)" % [way, float(log["x"]), stand])
		_expect(int(log["hit"]) > 0, "%s에서 내려선 다음 달려들거나 치지 않았다" % way)
		_foe(i).queue_free()
		for c: Node in cars:
			c.queue_free()
		await _play(2)

# 농성 맵에서 요원이 멀리 있는 발판 위에 서 있다. 순찰병은 곁의 발판에 올라가 버리지 않고, 길을 막은 엄폐를 넘어 사거리 안까지 다가온다.
# 요원과 높이가 같다는 까닭으로 먼 발판에 오르면, 그 발판을 걸어 내려왔다가 다시 뛰어오르기를 되풀이하며 다가오지 못한다.
func _sc_rule_patrol_hunt_far() -> void:
	_plank(240.0, FLOOR_Y - 132.0, 120.0)
	_solid(500.0, FLOOR_Y - 78.0, 84.0, 78.0)
	_plank(1150.0, FLOOR_Y - 132.0, 110.0)
	_place(1205.0, FLOOR_Y - 132.0)
	_spawn(PATROL, Vector2(100.0, 590.0), {"hunt": true, "roused": true})
	var climbs: Array = [0, false]
	await _play(720, func(_f: int) -> void: _count_climb(0, climbs))
	_expect(int(climbs[0]) == 0, "사거리 밖의 발판에 %d번 뛰어올랐다" % int(climbs[0]))
	_expect(_gap(0) <= PatrolBehavior.FIRE_RANGE, "12초가 지나도 요원에게서 %.0fpx 떨어져 있다" % _gap(0))

# 농성 맵에서 요원이 가까운 엄폐 위에 서 있다. 순찰병은 같은 높이의 엄폐에 올라 거기서 쏜다. 물러서다 떨어져 다시 뛰어오르기를 되풀이하지 않는다.
# 요원이 바닥으로 내려오면 엄폐 꼭대기에 붙들려 있지 않고 따라 내려온다.
func _sc_rule_patrol_hunt_near() -> void:
	_solid(300.0, FLOOR_Y - 78.0, 84.0, 78.0)
	_solid(620.0, FLOOR_Y - 92.0, 92.0, 92.0)
	_place(666.0, FLOOR_Y - 92.0)
	_spawn(PATROL, Vector2(120.0, 590.0), {"hunt": true, "roused": true})
	var climbs: Array = [0, false]
	await _play(900, func(_f: int) -> void: _count_climb(0, climbs))
	_expect(int(climbs[0]) == 1, "15초 동안 엄폐에 %d번 뛰어올랐다" % int(climbs[0]))
	_expect(_brain(0).shots >= 5, "15초 동안 %d번밖에 쏘지 않았다" % _brain(0).shots)
	_place(760.0)
	await _play(180)
	_expect(_foe(0).global_position.y > FLOOR_Y - 5.0, "요원이 바닥에 내려왔는데 엄폐 위에 그대로 서 있다. x=%.0f" % _foe(0).global_position.x)

# 순찰병이 층을 옮기려고 뛰어오른 횟수를 센다. seen 은 [횟수, 앞 틱에 공중에 있었는가].
func _count_climb(i: int, seen: Array) -> void:
	var up: bool = (_brain(i) as PatrolBehavior).foot.step in [EnemyFooting.Step.AIR, EnemyFooting.Step.WIRE]
	if up and not bool(seen[1]):
		seen[0] = int(seen[0]) + 1
	seen[1] = up

# 앞뒤가 다 막힌 좁은 발판에서 건너편의 요원과 맞섰다. 쏘고 나서 다음에 쏠 때까지 자리를 한 번 옮길 뿐, 끝에서 끝으로 거듭 오가지 않는다.
func _sc_rule_patrol_boxed() -> void:
	await _patrol_boxed(0)

func _sc_rule_patrol_boxed_mid() -> void:
	await _patrol_boxed(1)

func _sc_rule_patrol_boxed_far() -> void:
	await _patrol_boxed(2)

func _patrol_boxed(slot: int) -> void:
	_plank(700.0, 460.0, 100.0)
	_plank(400.0, 460.0, 100.0)
	_spawn(PATROL, Vector2(750.0, 450.0), {"roused": true})
	(_brain(0) as PatrolBehavior).gap_slot = slot
	_place(450.0, 460.0)
	var seen: Array = [0, 0.0, 0, 0]          # 이번 발 뒤로 걷는 쪽을 바꾼 횟수, 마지막으로 걸은 쪽, 가장 많았던 횟수, 쏜 횟수
	var span: Array = [INF, -INF]
	await _play(1200, func(_f: int) -> void:
		var way: float = signf(_foe(0).velocity.x)
		if _brain(0).shots != int(seen[3]):
			seen[3] = _brain(0).shots
			seen[0] = 0
			seen[1] = 0.0
		if way != 0.0 and way != float(seen[1]):
			if float(seen[1]) != 0.0:
				seen[0] = int(seen[0]) + 1
			seen[1] = way
		seen[2] = maxi(int(seen[2]), int(seen[0]))
		if int(seen[3]) >= 3:
			span[0] = minf(float(span[0]), _foe(0).global_position.x)
			span[1] = maxf(float(span[1]), _foe(0).global_position.x))
	_expect(float(span[1]) - float(span[0]) >= 25.0, "세 발을 쏜 뒤로는 한자리에 붙박여 쏜다(오간 폭 %.0fpx)" % (float(span[1]) - float(span[0])))
	_expect(int(seen[3]) >= 7, "20초 동안 %d번밖에 쏘지 않았다" % int(seen[3]))
	_expect(int(seen[2]) <= 1, "한 발과 다음 발 사이에 걷는 쪽을 %d번 바꾸었다" % int(seen[2]))

func _turn_count(kind: int) -> int:
	var n: int = 0
	for i in _foes.size():
		var b := _brain(i)
		if b != null and _alive(_foe(i)) and b.turn() == kind:
			n += 1
	return n

func _watch_turns(frames: int) -> Array:
	var top: Array = [0, 0]
	await _play(frames, func(f: int) -> void:
		_place(640.0 + 60.0 * sin(float(f) * 0.02))
		top[0] = maxi(int(top[0]), _turn_count(EnemyBehavior.Turn.AIM))
		top[1] = maxi(int(top[1]), _turn_count(EnemyBehavior.Turn.RUSH)))
	return top

func _sc_rule_turns_act1() -> void:
	for x in [240.0, 330.0, 960.0, 1060.0]:
		_spawn(PATROL, Vector2(float(x), 590.0), {"roused": true})
	var top: Array = await _watch_turns(900)
	_expect(top == [1, 1], "막 1은 겨누는 적 하나, 달려드는 적 하나까지다. 실제 %s" % str(top))

func _sc_rule_turns_act5() -> void:
	_act(5)
	for x in [240.0, 330.0, 420.0, 960.0, 1060.0]:
		_spawn(PATROL, Vector2(float(x), 590.0), {"roused": true})
	_spawn(BOMBER, Vector2(150.0, 590.0), {"roused": true})
	_spawn(BOMBER, Vector2(1150.0, 590.0), {"roused": true})
	_spawn(SHIELD, Vector2(880.0, 590.0), {"roused": true})
	_spawn(GRENADIER, Vector2(200.0, 590.0), {"roused": true})
	_spawn(GRENADIER, Vector2(1100.0, 590.0), {"roused": true})
	var top: Array = await _watch_turns(900)
	_expect(int(top[0]) >= 2 and int(top[0]) <= 3 and int(top[1]) == 1, "막 5는 겨누는 적 셋, 달려드는 적 하나까지다. 실제 %s" % str(top))

# 보스와 싸우는 방에서는 막 5라도 졸병이 한 번에 하나만 겨눈다.
func _sc_rule_turns_boss() -> void:
	_act(5)
	var fight := SentinelDirector.new()
	add_child(fight)
	for x in [240.0, 330.0, 960.0, 1060.0]:
		_spawn(PATROL, Vector2(float(x), 590.0), {"roused": true})
	var top: Array = await _watch_turns(900)
	fight.free()
	_expect(top == [1, 1], "보스 방은 겨누는 적 하나, 달려드는 적 하나까지다. 실제 %s" % str(top))

# 화면 밖의 적은 겨누지 않는다. 화면을 옆으로 밀어 두었다가 되돌린다.
func _sc_rule_offscreen() -> void:
	_spawn(PATROL, Vector2(300.0, 590.0), {"roused": true, "post": true, "patrol_range": 0.0})
	_place(700.0)
	_cam.position.x = 420.0
	await _play(260, func(f: int) -> void:
		_mark("aim", _telegraphing(_foe(0)), f)
		if f == 140:
			_cam.position.x = 0.0)
	_expect(_at("aim") >= 140, "화면 밖에서 겨눴다(%d프레임)" % _at("aim"))

# 몸이 겹쳐 있기만 해서는 어느 적에게도 다치지 않는다. 경비가 겨누지도 치지도 못하게 해 두고 10초 동안 몸을 겹쳐 본다.
func _sc_rule_touch() -> void:
	for kind: int in [PATROL, SNIPER, DRONE, SHIELD, JAMMER, CALLER, GRENADIER]:
		for off: float in [0.0, 24.0, -24.0]:
			_place(400.0)
			var i: int = _foes.size()
			_spawn(kind, Vector2(400.0 + off, 566.0 if kind == DRONE else 590.0), {"roused": true})
			var was: int = _player.hits
			await _play(120, func(_f: int) -> void:
				var brain := _brain(i)
				match kind:
					PATROL:
						(brain as PatrolBehavior).fire_cd = 9.0
						(brain as PatrolBehavior).strike.cd = 9.0
					SNIPER: (brain as SniperBehavior).fire_timer = 9.0
					DRONE: (brain as DroneBehavior).bomb_cd = 9.0
					SHIELD: (brain as ShieldBehavior).shove_cd = 9.0
					GRENADIER: (brain as GrenadierBehavior).throw_cd = 9.0
				_place(_foe(i).global_position.x + off))
			_expect(_player.hits == was, "%s와 %.0fpx 떨어져 겹쳐 있었더니 %d번 다쳤다" % [_brain(i).id, off, _player.hits - was])
			_foe(i).queue_free()
			await _play(2)

# 붙어 선 요원을 총을 들었다가 친다. 드는 시간은 종류마다 정한 만큼이고, 한 번 들면 한 번 때리며, 다시 들기까지 쉬는 틈이 있다.
# 두 번째로 치는 자리까지 보아야 하므로 겨누기를 막고, 물러서는 경비를 요원이 따라붙는다. 마지막에는 따라붙지 않고 떨어져 서는 거리를 본다.
func _sc_rule_strike() -> void:
	for one: Array in [["경비", {}, EnemyStrike.WIND], ["떼", {"swarm": true}, EnemyStrike.WIND], ["조준병", {"ace": true}, EnemyStrike.HARD_WIND], ["정예병", {"elite": true}, EnemyStrike.HARD_WIND],
			["\"이야기\"의 경비", {}, EnemyStrike.WIND + EnemyStrike.STORY_WIND]]:
		GameState.level = Difficulty.STORY if str(one[0]).contains("이야기") else Difficulty.FIELD
		_place(400.0)
		var i: int = _foes.size()
		var o: Dictionary = {"roused": true}
		o.merge(one[1])
		_spawn(PATROL, Vector2(436.0, 590.0), o)
		var log: Dictionary = {"lift": [], "hit": [], "was": _player.hits, "up": false, "near": INF, "red": 0}
		await _play(300, func(f: int) -> void:
			var brain := _brain(i) as PatrolBehavior
			brain.fire_cd = 9.0
			if f < 200 and not brain.strike.winding and not brain.strike.swinging:
				_place(_foe(i).global_position.x - 36.0)
			if brain.strike.winding and not log["up"]:
				(log["lift"] as Array).append(f)
			log["up"] = brain.strike.winding
			if _player.hits > int(log["was"]) and not brain.strike.rushed:      # 떨어지고 나서 달려들어 친 것은 세지 않는다
				(log["hit"] as Array).append(f)
			log["was"] = _player.hits
			if brain.state == PatrolBehavior.State.ROAMING and f > 200:
				log["near"] = minf(float(log["near"]), absf(_foe(i).global_position.x - _player.global_position.x))
			log["red"] = maxi(int(log["red"]), int(brain.is_telegraphing())))
		var lift: Array = log["lift"]
		var hit: Array = log["hit"]
		_expect(lift.size() >= 2 and hit.size() >= 2, "%s: 5초 동안 %d번 들고 %d번 때렸다" % [one[0], lift.size(), hit.size()])
		if lift.size() >= 2 and hit.size() >= 2:
			var wind: int = int(hit[0]) - int(lift[0])
			_expect(absi(wind - roundi((float(one[2]) + EnemyStrike.LAND * 0.8) * 60.0)) <= 2, "%s: 들고 나서 %d프레임 만에 때렸다" % [one[0], wind])
			_expect(int(hit[1]) - int(hit[0]) >= 84, "%s: %d프레임 만에 또 때렸다" % [one[0], int(hit[1]) - int(hit[0])])
			_expect(hit.size() <= lift.size(), "%s: %d번 들고 %d번 때렸다" % [one[0], lift.size(), hit.size()])
		_expect(int(log["red"]) == 1, "%s: 드는 동안 VEIL 의 윤곽이 바뀌지 않는다" % one[0])
		_expect(float(log["near"]) >= 20.0, "%s: 치지 않을 때 요원과 %.0fpx 까지 붙어 있다" % [one[0], float(log["near"])])
		_foe(i).queue_free()
		await _play(40)
	GameState.level = Difficulty.FIELD

# 피하는 방법 셋 가운데 둘. 물러서거나 등 뒤로 지나가면 맞지 않는다. 벽 너머의 요원에게는 총을 들지 않는다.
func _sc_rule_strike_miss() -> void:
	for how: String in ["물러선 요원", "뒤로 지나간 요원", "뛰어오른 요원", "가만히 선 요원", "벽 너머의 요원"]:
		if how == "벽 너머의 요원":
			_solid(414.0, 480.0, 8.0, 120.0)
		_place(400.0)
		var i: int = _foes.size()
		_spawn(PATROL, Vector2(444.0, 590.0), {"roused": true})
		var log: Dictionary = {"since": -1, "swung": false, "was": _player.hits}
		await _play(70, func(f: int) -> void:
			var brain := _brain(i) as PatrolBehavior
			brain.fire_cd = 9.0
			if int(log["since"]) < 0 and brain.strike.winding:
				log["since"] = f
			log["swung"] = log["swung"] or brain.strike.swinging
			var past: float = float(f - int(log["since"]) - 12) if int(log["since"]) >= 0 else 0.0      # 0.2초 만에 알아챈다
			if past > 0.0 and how == "물러선 요원":
				_place(400.0 - 4.0 * minf(past, 30.0))
			elif past > 0.0 and how == "뒤로 지나간 요원":
				_place(400.0 + 12.0 * minf(past, 8.0))
			elif past > 0.0 and how == "뛰어오른 요원":
				_place(400.0, FLOOR_Y - minf(8.0 * past, 80.0)))
		var got: int = _player.hits - int(log["was"])
		if how == "벽 너머의 요원":
			_expect(int(log["since"]) < 0, "벽 너머의 요원을 치려고 했다")
		else:
			_expect(log["swung"], "%s: 치지 않았다" % how)
			_expect(got == int(how == "가만히 선 요원"), "%s이 %d번 맞았다" % [how, got])
		_foe(i).queue_free()
		await _play(40)

# 나머지 하나는 먼저 치기다. 드는 동안 개머리에 맞으면 끊기고, 한동안 다시 들지 못한다. 총알은 맞아도 끊기지 않는다. 겨눌 때와 같은 규칙이다.
func _sc_rule_strike_cut() -> void:
	for butt: bool in [true, false]:
		_place(400.0)
		var i: int = _foes.size()
		_spawn(PATROL, Vector2(440.0, 590.0), {"roused": true, "elite": true})      # 한 대에 쓰러지지 않는 적으로 본다
		var log: Dictionary = {"since": -1, "again": -1, "was": _player.hits}
		await _play(66, func(f: int) -> void:
			var brain := _brain(i) as PatrolBehavior
			brain.fire_cd = 9.0
			if int(log["since"]) < 0 and brain.strike.winding:
				log["since"] = f
			elif int(log["since"]) >= 0 and f == int(log["since"]) + 10:
				if butt:
					(_foe(i) as Enemy).shove(1, 54.0, 1)
				else:
					(_foe(i) as Enemy).take_damage(1, 1)
			elif int(log["since"]) >= 0 and f > int(log["since"]) + 12 and butt and brain.strike.winding and int(log["again"]) < 0:
				log["again"] = f - int(log["since"]) - 10)
		var got: int = _player.hits - int(log["was"])
		_expect(int(log["since"]) >= 0, "총을 들지 않았다")
		_expect(got == int(not butt), "드는 동안 %s에 맞은 경비가 %d번 때렸다" % ["개머리" if butt else "총알", got])
		_expect(int(log["again"]) < 0 or int(log["again"]) >= 36, "끊긴 지 %d프레임 만에 다시 들었다" % int(log["again"]))
		_foe(i).queue_free()
		await _play(40)

# 여럿이 둘러싸도 한 번에 하나만 치고, 맞는 때와 맞는 때 사이에 1초쯤 틈이 있다. 달려드는 적도 같은 차례를 쓴다.
func _sc_rule_strike_turns() -> void:
	_place(400.0)
	for x: float in [360.0, 330.0, 440.0, 470.0, 290.0]:
		_spawn(PATROL, Vector2(x, 590.0), {"roused": true, "swarm": true})
	var log: Dictionary = {"most": 0, "at": [], "was": 0}
	await _play(900, func(f: int) -> void:
		var busy: int = 0
		for i in 5:
			var brain := _brain(i) as PatrolBehavior
			brain.fire_cd = 9.0
			busy += int(brain.turn() == EnemyBehavior.Turn.RUSH)
		log["most"] = maxi(int(log["most"]), busy)
		if _player.hits > int(log["was"]):
			(log["at"] as Array).append(f)
		log["was"] = _player.hits)
	var at: Array = log["at"]
	var least: int = 9999
	for k in range(1, at.size()):
		least = mini(least, int(at[k]) - int(at[k - 1]))
	_expect(int(log["most"]) == 1, "한꺼번에 %d명이 치거나 달려들었다" % int(log["most"]))
	_expect(at.size() >= 6, "다섯이 둘러쌌는데 15초 동안 %d번 때렸다" % at.size())
	_expect(least >= 50, "%d프레임 만에 다른 경비가 또 때렸다" % least)

# 밀치기: 예고 0.5초, 돌진 0.35초, 빈틈 0.9초. 빈틈 동안에는 정면 사격이 통한다.
func _shove_watch(frames: int, dodge: bool) -> void:
	_spawn(SHIELD, Vector2(400.0, 590.0), {"roused": true, "face": 1})
	await _play(frames, func(f: int) -> void:
		var st: int = _state(0)
		_mark("tell", st == ShieldBehavior.State.TELL, f)
		_mark("shove", st == ShieldBehavior.State.SHOVE, f)
		_mark("open", st == ShieldBehavior.State.OPEN, f)
		if _marks.has("open") and st == ShieldBehavior.State.GUARD and not _marks.has("close"):
			_marks["close"] = f
			_marks["hits"] = _player.hits
		var up: bool = dodge and st == ShieldBehavior.State.SHOVE
		_place(540.0, FLOOR_Y - (70.0 if up else 0.0))
		if f == 4 or (_marks.has("open") and f == _at("open") + 10):
			var hp0: int = int(_foe(0).get("hp"))
			_hit(0, 1, -1)
			_marks["hurt%d" % (0 if f == 4 else 1)] = hp0 - int(_foe(0).get("hp")))

func _sc_rule_shove() -> void:
	await _shove_watch(200, false)
	_expect(_at("hurt0") == 0, "방패를 든 정면이 뚫렸다")
	_expect(_at("shove") - _at("tell") >= 29, "밀치기 예고는 0.5초 이상이어야 한다. 실제 %d프레임" % (_at("shove") - _at("tell")))
	_expect(_at("hits") == 1, "서 있으면 밀치기에 한 번 맞아야 한다. 실제 %d번" % _at("hits"))
	_expect(_at("hurt1") == 1, "밀친 뒤 빈틈에 정면 사격이 통하지 않았다")
	_expect(absi(_at("close") - _at("open") - 54) <= 1, "빈틈은 0.9초여야 한다. 실제 %d프레임" % (_at("close") - _at("open")))

func _sc_rule_shove_jump() -> void:
	await _shove_watch(150, true)
	_expect(_at("shove") > 0 and _at("hits") == 0, "뛰어넘었는데 맞았다. 실제 %d번" % _at("hits"))

func _sc_rule_bomber() -> void:
	_spawn(BOMBER, Vector2(100.0, 590.0), {"roused": true})
	_place(760.0)
	var top: Array = [0.0, 0.0]
	await _play(420, func(f: int) -> void:
		if not _alive(_foe(0)):
			_mark("gone", true, f)
			return
		var v: float = absf(_foe(0).velocity.x)
		var far: int = 0 if _gap(0) > 335.0 else 1
		top[far] = maxf(float(top[far]), v)
		_mark("arm", _telegraphing(_foe(0)), f))
	_expect(absf(float(top[0]) - 150.0) < 1.0 and absf(float(top[1]) - 222.0) < 1.0, "달리기 150, 달려들기 222이어야 한다. 실제 %s" % str(top))
	_expect(_at("gone") - _at("arm") >= 41, "터지기까지 0.7초보다 짧다")
	_expect(_player.hits == 1, "서 있으면 폭발에 맞아야 한다")

# 총에 맞은 자폭병은 그 자리에서 사라지지 않는다. 심지가 타는 0.55초 동안 요원 쪽으로 더 오다가 터진다. 멀리에서 쏘았으면 다치지 않는다.
func _sc_rule_bomber_fuse() -> void:
	_spawn(BOMBER, Vector2(100.0, 590.0), {"roused": true})
	_place(700.0)
	var at: Array = [0.0, 0.0]
	await _play(260, func(f: int) -> void:
		if not _alive(_foe(0)):
			_mark("gone", true, f)
			return
		if _at("hit") < 0 and _gap(0) <= 260.0:
			at[0] = _foe(0).global_position.x
			_hit(0, 1, -1)
			_hit(0, 1, -1)
			_mark("hit", true, f)
		at[1] = _foe(0).global_position.x
		if _at("hit") >= 0:
			_mark("told", _telegraphing(_foe(0)) and _foe(0).collision_layer == 0, f))
	_expect(absi(_at("gone") - _at("hit") - 33) <= 2, "맞고 0.55초 뒤에 터져야 한다. 실제 %d프레임" % (_at("gone") - _at("hit")))
	_expect(float(at[1]) - float(at[0]) > 45.0, "심지가 타는 동안 더 다가와야 한다. 실제 %.0fpx" % (float(at[1]) - float(at[0])))
	_expect(_at("told") >= 0, "심지가 타는 동안 위험 표시가 없거나 총알이 막힌다")
	_expect(_player.hits == 0, "260px 밖에서 쏘았는데 폭발에 맞았다")

# 폭발은 편을 가리지 않는다. 곁의 정찰병은 쓰러지고, 방패병은 다치고, 곁의 자폭병은 조금 뒤에 이어 터진다. 멀리 선 적은 그대로다.
func _sc_rule_bomber_chain() -> void:
	_spawn(BOMBER, Vector2(300.0, 590.0), {"post": true, "face": 1})
	_spawn(PATROL, Vector2(370.0, 590.0), {"post": true, "face": 1})
	_spawn(SHIELD, Vector2(240.0, 590.0), {"post": true, "face": -1})
	_spawn(BOMBER, Vector2(395.0, 590.0), {"post": true, "face": 1})
	_spawn(PATROL, Vector2(480.0, 590.0), {"post": true, "face": 1})
	_spawn(PATROL, Vector2(660.0, 590.0), {"post": true, "face": 1})
	_place(-900.0)
	await _play(120, func(f: int) -> void:
		if f == 10:
			_hit(0, 1, 1)
		_mark("first", not _alive(_foe(0)), f)
		_mark("second", not _alive(_foe(3)), f)
		if f == 10:
			_mark("shield", true, int(_foe(2).get("hp"))))
	_expect(not _alive(_foe(1)), "폭발 곁의 정찰병이 서 있다")
	_expect(_alive(_foe(2)) and int(_foe(2).get("hp")) == _at("shield") - 2, "방패병은 둘을 잃고 서 있어야 한다. 전 %d, 뒤 %s" % [_at("shield"), str(_foe(2).get("hp")) if _alive(_foe(2)) else "없음"])
	_expect(_at("second") - _at("first") >= 9 and _at("second") - _at("first") <= 13, "곁의 자폭병은 0.18초 뒤에 이어 터져야 한다. 실제 %d프레임" % (_at("second") - _at("first")))
	_expect(not _alive(_foe(4)) and _alive(_foe(5)), "이어진 폭발은 105px 안에만 닿아야 한다")

# 코앞에서 쏘면 요원도 다친다. 물러서면 다치지 않는다.
func _sc_rule_bomber_near() -> void:
	_spawn(BOMBER, Vector2(300.0, 590.0), {"roused": true})
	_place(760.0)
	await _play(300, func(f: int) -> void:
		if _at("hit") < 0 and _alive(_foe(0)) and _gap(0) <= 130.0:
			_hit(0, 1, -1)
			_mark("hit", true, f))
	_expect(_at("hit") >= 0 and _player.hits == 1, "130px 에서 쏘고 서 있으면 폭발에 맞아야 한다. 맞은 횟수 %d" % _player.hits)

func _sc_rule_bomber_story() -> void:
	GameState.level = Difficulty.STORY
	await _sc_story_bomber()
	GameState.level = Difficulty.FIELD

func _sc_story_bomber() -> void:
	_spawn(BOMBER, Vector2(300.0, 590.0), {"roused": true})
	_place(760.0)
	var top: Array = [0.0]
	await _play(300, func(f: int) -> void:
		if not _alive(_foe(0)):
			return
		top[0] = maxf(float(top[0]), absf(_foe(0).velocity.x))
		if _at("hit") < 0 and _gap(0) <= 130.0:
			_hit(0, 1, -1)
			_mark("hit", true, f))
	_expect(_at("hit") >= 0 and _player.hits == 0, "\"이야기\"에서는 쏘아 터뜨린 폭발에 다치지 않는다. 맞은 횟수 %d" % _player.hits)
	_expect(float(top[0]) < 211.0, "\"이야기\"의 자폭병은 예전 빠르기여야 한다. 실제 %.0f" % float(top[0]))

# 방패보다 앞에 나와 있던 순찰병이 방패 뒤로 물러나 붙고, 자폭병도 그 뒤를 따라오다가 가까워지면 튀어나온다.
func _sc_rule_wall_join() -> void:
	_spawn(SHIELD, Vector2(760.0, 590.0), {"roused": true})
	_spawn(PATROL, Vector2(640.0, 590.0), {"roused": true})
	_spawn(BOMBER, Vector2(1000.0, 590.0), {"roused": true})
	_place(120.0)
	var close: Array = [9999.0, 0]
	await _play(540, func(f: int) -> void:
		if not _alive(_foe(0)) or not _alive(_foe(1)):
			return
		_mark("hid", _foe(1).global_position.x > _foe(0).global_position.x + 50.0, f)
		if _alive(_foe(2)) and _gap(2) > 230.0 and f > 60:
			close[0] = minf(float(close[0]), _foe(2).global_position.x - _foe(0).global_position.x)
		_mark("burst", _alive(_foe(2)) and _foe(2).global_position.x < _foe(0).global_position.x, f)
		_mark("boom", not _alive(_foe(2)), f))
	_expect(_at("hid") > 0 and _at("hid") < 240, "순찰병이 4초 안에 방패 뒤로 가지 않았다. %d프레임" % _at("hid"))
	_expect(float(close[0]) > 30.0, "자폭병이 방패보다 먼저 나섰다. 가장 가까울 때 %.0fpx" % float(close[0]))
	_expect(_at("burst") > 0 and _at("boom") > _at("burst"), "자폭병이 방패 뒤에서 튀어나와 터지지 않았다. %d, %d" % [_at("burst"), _at("boom")])

# 요원이 방패병의 등 뒤로 넘어가 방패가 딴 데를 보면, 숨을 것이 없으므로 떨어져 나온다.
func _sc_rule_wall_leave() -> void:
	_spawn(SHIELD, Vector2(620.0, 590.0), {"roused": true})
	_spawn(PATROL, Vector2(720.0, 590.0), {"roused": true})
	_place(160.0)
	var over: Array = [-1]
	await _play(260, func(f: int) -> void:
		if int(over[0]) < 0:
			_mark("joined", _foe(1).get("escort_leader") == _foe(0), f)
			if f > 90 and _idle(_foe(1)):
				over[0] = f
				(_foe(0).get("behavior") as ShieldBehavior).dir_lock_timer = ShieldBehavior.DIR_LOCK_DURATION
				_place(1100.0)
		else:
			_mark("left", _foe(1).get("escort_leader") == null, f))
	_expect(_at("joined") >= 0, "곁의 방패병을 앞세우지 않았다")
	_expect(_at("left") > 0 and _at("left") - int(over[0]) < 5, "방패가 등을 돌렸는데도 그 뒤에 남았다. %d, %d" % [int(over[0]), _at("left")])

func _sc_rule_wall_story() -> void:
	GameState.level = Difficulty.STORY
	_spawn(SHIELD, Vector2(620.0, 590.0), {"roused": true})
	_spawn(PATROL, Vector2(720.0, 590.0), {"roused": true})
	_place(160.0)
	await _play(120, func(f: int) -> void: _mark("joined", _foe(1).get("escort_leader") != null, f))
	GameState.level = Difficulty.FIELD
	_expect(_at("joined") < 0, "\"이야기\"에서도 방패 뒤에 숨는다")

# 겨누거나 달려들지 않는 순간의 순찰병인가. 이때만 총알을 피할 수 있다.
func _idle(e: CharacterBody2D) -> bool:
	return (e.get("behavior") as PatrolBehavior).state == PatrolBehavior.State.ROAMING

func _shoot(x: float) -> void:
	var b := Bullet.new()
	b.dir = 1
	_world.add_child(b)
	b.global_position = Vector2(x, FLOOR_Y + Player.ATTACK_MUZZLE_Y)

# 조준병은 멀리에서 쏜 첫 총알을 뛰어서 피하고, 바로 뒤의 총알은 맞는다.
# 발판 위의 경비와 그 아래에 선 요원. 줄이 멈춘 다음부터 요원이 한 프레임에 step 만큼 걷는다. 맞은 횟수를 돌려준다.
func _lean(aimer: bool, step: float) -> int:
	_act(2 if aimer else 5)
	_plank(700.0, 470.0, 300.0)
	_spawn(PATROL, Vector2(722.0, 460.0), {"roused": true, "face": -1, "ace": aimer})
	_place(470.0)
	await _play(135, func(f: int) -> void:
		var mind: PatrolBehavior = _foe(0).get("behavior")
		_mark("line", mind.line != null, f)
		_mark("lock", mind.line != null and mind.state_timer <= PatrolBehavior.SLANT_LOCK, f)
		_mark("shot", mind.shots > 0, f)
		if _at("lock") > 0:
			_place(470.0 - step * float(f - _at("lock"))))
	return _player.hits

func _sc_rule_lean_stand() -> void:
	var hits: int = await _lean(true, 0.0)
	_expect(_at("line") > 0 and _at("shot") - _at("line") >= 42, "줄을 보인 다음 0.7초가 지나기 전에 쏘았다. 줄 %d, 발사 %d" % [_at("line"), _at("shot")])
	_expect(hits == 1, "아래에 서 있는 요원이 맞지 않았다. 맞은 횟수 %d" % hits)

func _sc_rule_lean_walk() -> void:
	var hits: int = await _lean(true, 4.0)
	_expect(_at("shot") > 0 and hits == 0, "줄이 멈춘 다음 걸어갔는데 맞았다. 발사 %d, 맞은 횟수 %d" % [_at("shot"), hits])

# 정찰병은 막 5에서도 다른 층으로 쏘지 않는다. 겨눠 쏘는 것은 모습이 다른 조준병뿐이다.
func _sc_rule_lean_first() -> void:
	await _lean(false, 0.0)
	_expect(_at("line") < 0, "정찰병이 다른 층으로 쏘았다. 줄 %d" % _at("line"))

func _sc_rule_hop_far() -> void:
	var was: int = GameState.current_stage
	GameState.current_stage = 5
	_spawn(PATROL, Vector2(760.0, 590.0), {"roused": true, "ace": true})
	_place(330.0)
	var hp: Array = [0, 0, 0]
	await _play(220, func(f: int) -> void:
		var e := _foe(0)
		_mark("idle", f > 20 and _alive(e) and _idle(e), f)
		if _at("idle") < 0:
			return
		var since: int = f - _at("idle")
		if since == 0:
			hp[0] = int(e.get("hp"))
			_shoot(e.global_position.x - 380.0)
		if since > 0 and since < 40:
			_mark("hop", not e.is_on_floor() and e.velocity.y < 0.0, f)
		if since == 45:
			hp[1] = int(e.get("hp"))
			_shoot(e.global_position.x - 380.0)
		if since == 85:
			hp[2] = int(e.get("hp")) if _alive(e) else 0)
	GameState.current_stage = was
	_expect(_at("hop") > 0 and int(hp[1]) == int(hp[0]), "멀리에서 온 총알을 피하지 못했다. 체력 %s" % str(hp))
	_expect(int(hp[2]) == int(hp[1]) - 1, "바로 뒤의 총알까지 피했다. 체력 %s" % str(hp))

func _sc_rule_hop_near() -> void:
	var was: int = GameState.current_stage
	GameState.current_stage = 5
	_spawn(PATROL, Vector2(760.0, 590.0), {"roused": true, "ace": true})
	_place(540.0)
	var hp: Array = [0, 0]
	await _play(160, func(f: int) -> void:
		var e := _foe(0)
		_mark("idle", f > 20 and _alive(e) and _idle(e), f)
		if _at("idle") < 0:
			return
		var since: int = f - _at("idle")
		if since == 0:
			hp[0] = int(e.get("hp"))
			_place(e.global_position.x - 280.0)
			_shoot(e.global_position.x - 260.0)
		if since == 30:
			hp[1] = int(e.get("hp")))
	GameState.current_stage = was
	_expect(int(hp[1]) == int(hp[0]) - 1, "가까이에서 쏜 총알을 피했다. 체력 %s" % str(hp))

# 요원이 발판 위에 있으면 뛰어올라 쫓아온다. 머리 위로 떨어지지는 않는다.
func _sc_rule_bomber_climb() -> void:
	_plank(560.0, 460.0, 420.0)
	_spawn(BOMBER, Vector2(300.0, 590.0), {"roused": true})
	_place(950.0, 460.0)
	await _play(420, func(f: int) -> void:
		if _alive(_foe(0)):
			_mark("up", _foe(0).is_on_floor() and absf(_foe(0).global_position.y - 460.0) < 4.0, f)
		_mark("boom", not _alive(_foe(0)), f))
	_expect(_at("up") > 0, "발판 위의 요원에게 뛰어오르지 않았다")
	_expect(_at("boom") > 0, "발판 위의 요원에게 가서 터지지 않았다")

# ─── 겹쳐 서지 않기 ───

# 두 적이 같은 자리에 서서 하나로 보인 가장 긴 시간(프레임)과, 12프레임 안에 걷는 쪽을 되바꾼 횟수를 적는다.
func _watch_apart() -> void:
	for i in _foes.size():
		var a := _foe(i) as Enemy
		if a == null or a.dead:
			continue
		var way: float = signf(a.velocity.x) if absf(a.velocity.x) > 1.0 else 0.0
		var last: Array = _apart.get("way%d" % i, [0.0, 99])
		last[1] = int(last[1]) + 1
		if way != 0.0 and way != float(last[0]):
			if float(last[0]) != 0.0 and int(last[1]) < 12:
				_apart["shake"] = int(_apart.get("shake", 0)) + 1
			last = [way, 0]
		_apart["way%d" % i] = last
		for j in range(i + 1, _foes.size()):
			var b := _foe(j) as Enemy
			if b == null or b.dead:
				continue
			var off: Vector2 = a.global_position - b.global_position
			var one: bool = absf(off.x) < 20.0 and absf(off.y) < 24.0 and absf(a.velocity.x) <= 1.0 and absf(b.velocity.x) <= 1.0
			var key: String = "%d+%d" % [i, j]
			_apart[key] = int(_apart.get(key, 0)) + 1 if one else 0
			_apart["longest"] = maxi(int(_apart.get("longest", 0)), int(_apart[key]))

func _expect_apart(most: int) -> void:
	_expect(int(_apart.get("longest", 0)) <= most, "두 적이 %.2f초 동안 한자리에 겹쳐 서 있었다" % (float(_apart.get("longest", 0)) / 60.0))
	_expect(int(_apart.get("shake", 0)) == 0, "제자리에서 %d번 오락가락했다" % int(_apart.get("shake", 0)))
	_apart.clear()

# 순찰병이 거리를 맞춰 서려는 자리마다 다른 적이 서 있다. 비켜서서 쏘고, 비켜선다고 덜 쏘지 않는다.
func _sc_rule_apart_stand() -> void:
	for spot in [560.0, 600.0, 604.0, 610.0, 640.0]:
		_place(900.0)
		var i: int = _foes.size()
		_spawn(JAMMER, Vector2(spot, 590.0))
		_spawn(CALLER, Vector2(900.0 - 366.0, 590.0), {"harmless": true})
		_spawn(PATROL, Vector2(300.0, 590.0), {"roused": true})
		await _play(780, func(_f: int) -> void: _watch_apart())
		_expect_apart(6)
		_expect(_brain(i + 2).shots >= 3, "x=%.0f: 13초 동안 %d번밖에 쏘지 않았다" % [spot, _brain(i + 2).shots])
		for k in 3:
			_foe(i + k).queue_free()
		await _play(2)

# 요원 가까이에 있던 순찰병 둘이 같은 거리로 물러난다. 한자리에 모여 서지 않고, 비켜서다가 둘이 함께 걸어 다니지도 않는다.
func _sc_rule_apart_pair() -> void:
	for apart in [0.0, 6.0, 24.0]:
		_place(900.0)
		var i: int = _foes.size()
		for k in 2:
			_spawn(PATROL, Vector2(700.0 - apart * float(k), 590.0), {"roused": true})
			(_brain(i + k) as PatrolBehavior).gap_slot = 2
			(_brain(i + k) as PatrolBehavior).fire_cd = 3.0
		var near: Array = [0]
		await _play(600, func(_f: int) -> void:
			_watch_apart()
			if absf(_foe(i).global_position.x - _foe(i + 1).global_position.x) < 20.0:
				near[0] = int(near[0]) + 1)
		_expect_apart(12)
		_expect(int(near[0]) <= 150, "10초 가운데 %.1f초를 겹쳐 있었다" % (float(int(near[0])) / 60.0))
		for k in 2:
			_foe(i + k).queue_free()
		await _play(2)
	# 이미 한자리에 서 있던 둘이면 나중에 온 쪽만 비켜선다. 먼저 온 쪽은 제자리를 지킨다.
	var last: int = _foes.size()
	for k in 2:
		_spawn(PATROL, Vector2(560.0, 590.0), {"roused": true})
		(_brain(last + k) as PatrolBehavior).gap_slot = 1
		(_brain(last + k) as PatrolBehavior).fire_cd = 9.0
	await _play(120, func(_f: int) -> void: _watch_apart())
	_expect(absf(_foe(last).global_position.x - 560.0) <= 2.0, "먼저 와 있던 순찰병이 자리를 떴다. x=%.0f" % _foe(last).global_position.x)
	_expect(absf(_foe(last + 1).global_position.x - 560.0) >= EnemyBehavior.BODY_GAP, "나중에 온 순찰병이 비켜서지 않았다")

# 돌진이 끝나는 자리에 다른 적이 서 있다. 그 앞에서 멈춘다. 지나쳐 갈 만큼 남았으면 그대로 지나간다.
func _sc_rule_apart_charge() -> void:
	for spot in [390.0, 405.0, 420.0, 435.0]:
		_place(380.0)
		var i: int = _foes.size()
		_spawn(JAMMER, Vector2(spot, 590.0), {"harmless": true})
		_spawn(PATROL, Vector2(250.0, 590.0), {"roused": true})
		_marks.clear()
		var was: int = _player.hits
		await _play(150, func(f: int) -> void:
			_watch_apart()
			_mark("rush", _state(i + 1) == PatrolBehavior.State.CHARGING, f)
			if _state(i + 1) == PatrolBehavior.State.RECOVERING and not _marks.has("stop"):
				_marks["stop"] = f
				_marks["x"] = _foe(i + 1).global_position.x)
		_expect(_at("stop") > 0 and _player.hits > was, "x=%.0f: 돌진이 요원에게 닿지 못했다(멈춘 자리 %s)" % [spot, str(_marks.get("x"))])
		_expect_apart(6)
		for k in 2:
			_foe(i + k).queue_free()
		await _play(2)
	_place(410.0)
	_spawn(JAMMER, Vector2(310.0, 590.0), {"harmless": true})
	_spawn(PATROL, Vector2(250.0, 590.0), {"roused": true})
	var last: int = _foes.size() - 1
	await _play(60)
	_expect(_foe(last).global_position.x > 350.0, "길 가운데에 선 적 앞에서 돌진을 그만뒀다. x=%.0f" % _foe(last).global_position.x)

# 방패병의 밀치기가 끝나는 자리에 다른 적이 서 있다. 앞을 열고 서 있는 0.9초 동안 겹쳐 보이지 않게 그 앞에서 멈춘다.
func _sc_rule_apart_shove() -> void:
	for spot in [385.0, 400.0, 415.0]:
		_place(385.0)
		var i: int = _foes.size()
		_spawn(JAMMER, Vector2(spot, 590.0), {"harmless": true})
		_spawn(SHIELD, Vector2(250.0, 590.0), {"roused": true})
		await _play(120, func(_f: int) -> void:
			_watch_apart()
			if _state(i + 1) == ShieldBehavior.State.SHOVE:
				_place(900.0))
		_expect(_state(i + 1) == ShieldBehavior.State.OPEN or _foe(i + 1).global_position.x > 330.0, "밀치지 않았다")
		_expect_apart(6)
		for k in 2:
			_foe(i + k).queue_free()
		await _play(2)

# 방패병 하나를 따라가는 순찰병 셋이 방패 뒤의 한 점에 모이지 않고 줄을 선다. 방패 앞쪽에서 돌아올 때도, 이미 뒤에 몰려 있을 때도
# 지금 선 차례대로 자리를 잡는다. 태어난 차례로 세우면 앞자리의 임자가 뒷자리의 임자 뒤에서 비켜 주기를 영영 기다린다.
func _sc_rule_apart_escort() -> void:
	for starts in [[530.0, 560.0, 590.0], [590.0, 560.0, 530.0], [330.0, 335.0, 379.0], [379.0, 335.0, 330.0]]:
		_place(860.0)
		var i: int = _foes.size()
		_spawn(SHIELD, Vector2(500.0, 590.0), {"roused": true, "post": true, "patrol_range": 0.0})
		for k in 3:
			_spawn(PATROL, Vector2(float(starts[k]), 590.0), {"roused": true})
			_foe(i + k + 1).set("escort_leader", _foe(i))
			(_brain(i + k + 1) as PatrolBehavior).fire_cd = 3.0
		await _play(400, func(_f: int) -> void: _watch_apart())
		_expect_apart(15)                    # 제자리로 가는 길에 잠깐 스치는 것은 괜찮다
		for k in 3:
			_expect(absf(_foe(i + k + 1).global_position.x - _foe(i).global_position.x) <= 220.0, "%s: 호위가 방패에서 너무 멀다" % str(starts))
		for k in 4:
			_foe(i + k).queue_free()
		await _play(2)

# 요원을 모르는 순찰병의 순찰 길 끝에 방해 장치가 서 있다. 조금 더 걸어가서 멈추고 돌아선다.
func _sc_rule_apart_beat() -> void:
	_spawn(JAMMER, Vector2(500.0 + 94.0, 590.0), {"harmless": true})
	_spawn(PATROL, Vector2(500.0, 590.0), {"face": 1})
	_place(3000.0)
	await _play(900, func(f: int) -> void:
		_watch_apart()
		_mark("turn", _foe(1).velocity.x < -1.0, f))
	_expect_apart(6)
	_expect(_at("turn") > 0, "순찰 길 끝에서 돌아서지 않았다")
	# 나란히 걷는 둘은 겹쳤다고 치지 않는다. 치면 둘이 함께 길 끝을 지나 한없이 걸어간다.
	_spawn(PATROL, Vector2(-600.0, 590.0), {"dir": 1})
	_spawn(BOMBER, Vector2(-596.0, 590.0), {"dir": 1})
	var far: Array = [0.0, 0.0]
	await _play(600, func(_f: int) -> void:
		for k in 2:
			far[k] = maxf(float(far[k]), absf(_foe(2 + k).global_position.x + 598.0)))
	_expect(float(far[0]) <= 130.0 and float(far[1]) <= 130.0, "순찰 길을 벗어나 %s 만큼 걸어갔다" % str(far))

# 갈 곳이 없는 좁은 발판에서 다른 적과 겹쳤다. 비켜설 자리가 없으면 겹친 채로라도 쏜다.
func _sc_rule_apart_stuck() -> void:
	_plank(480.0, 460.0, 70.0)
	_spawn(JAMMER, Vector2(515.0, 450.0), {"harmless": true})
	_spawn(PATROL, Vector2(515.0, 450.0), {"roused": true})
	_plank(780.0, 460.0, 120.0)
	_place(840.0, 460.0)
	await _play(600, func(_f: int) -> void: _watch_apart())
	_expect(_brain(1).shots >= 3, "10초 동안 %d번밖에 쏘지 않았다" % _brain(1).shots)
	_expect(int(_apart.get("shake", 0)) == 0, "제자리에서 %d번 오락가락했다" % int(_apart.get("shake", 0)))

# 요원과 같은 높이의 발판에 다른 적이 먼저 서 있다. 순찰병은 그 옆으로 뛰어오른다. 옆에 설 데가 없는 좁은 발판이면 오르지 않는다.
# 같은 좁은 발판이라도 아무도 없으면 오른다.
func _sc_rule_apart_perch() -> void:
	_plank(700.0, 460.0, 200.0)
	_place(735.0, 460.0)        # 올라선 데서 총이 닿는 거리
	for one in [[300.0, true, true], [40.0, true, false], [40.0, false, true]]:   # 너비, 먼저 온 적이 있는가, 올라야 하는가
		var what: String = "너비 %.0f, %s" % [float(one[0]), "먼저 온 적이 있다" if bool(one[1]) else "비어 있다"]
		var i: int = _foes.size()
		_plank(300.0, 460.0, float(one[0]))
		var plank: Node = _world.get_child(-1)
		if bool(one[1]):
			_spawn(CALLER, Vector2(320.0, 450.0), {"harmless": true})
		_spawn(PATROL, Vector2(320.0, 590.0), {"roused": true})
		await _play(150, func(_f: int) -> void: _watch_apart())
		var up: bool = _foe(_foes.size() - 1).global_position.y < 470.0
		_expect(up == bool(one[2]), "%s: %s" % [what, "뛰어올라 겹쳐 섰다" if up else "발판에 오르지 못했다"])
		_expect_apart(0)
		for k in range(i, _foes.size()):
			_foe(k).queue_free()
		plank.queue_free()
		await _play(2)

# 열차를 피해 한 벽감으로 모인 순찰병들이 한 점에 겹치지 않고 나란히 선다. 벽감 밖으로 밀려나 치이지도 않는다.
func _sc_rule_apart_train() -> void:
	var train := TrainHazard.new()
	add_child(train)
	train.set_physics_process(false)         # 붙이기 전에 끄면 준비될 때 다시 켜져서 열차가 제멋대로 달린다
	train.ground_y = 600.0
	train.niches = [600.0, 1400.0]
	for starts in [[300.0, 420.0], [596.0, 604.0], [598.0, 600.0, 602.0], [560.0, 700.0, 640.0, 520.0, 800.0]]:
		_place(1100.0)
		var i: int = _foes.size()
		for x in starts:
			_spawn(PATROL, Vector2(float(x), 590.0), {"roused": true})
		await _play(20)
		train._assign_shelters()
		await _play(100)
		train._assign_shelters()             # 열차가 들어오는 순간 한 번 더 부른다. 이미 선 적들이 자리를 바꾸지 않아야 한다
		await _play(60, func(_f: int) -> void: _watch_apart())
		_expect_apart(0)
		for k in starts.size():
			var x: float = _foe(i + k).global_position.x
			_expect(absf(x - 600.0) <= train.niche_half, "%s: 대피 자리 밖에 서 있다. x=%.0f" % [str(starts), x])
			for j in k:
				_expect((float(starts[k]) - float(starts[j])) * (x - _foe(i + j).global_position.x) > 0.0, "%s: 대피하며 서로 엇갈렸다" % str(starts))
		for k in starts.size():
			_foe(i + k).queue_free()
		await _play(2)
	train.queue_free()

func _shells() -> Array:
	return get_tree().get_nodes_in_group("enemy_grenade").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())

# 유탄 하나를 지켜본다. 팔을 든 때(tell), 표시가 뜬 때(throw), 터진 때(burst)와 던진 횟수(n), 떨어질 자리(to)를 적는다.
func _watch_shells(f: int) -> void:
	_mark("tell", _telegraphing(_foe(0)), f)
	var now: Array = _shells()
	if now.size() > int(_marks.get("alive", 0)):
		_marks["n"] = int(_marks.get("n", 0)) + 1
		_marks["throw"] = f
		_marks["to"] = (now[0] as EnemyGrenade).to
	elif now.is_empty() and int(_marks.get("alive", 0)) > 0:
		_marks["burst"] = f
	if not now.is_empty():
		_marks["at"] = (now[0] as Node2D).global_position
	_marks["alive"] = now.size()

# 팔을 0.5초 들고, 표시가 뜬 뒤 0.9초에 표시한 바로 그 자리에서 터진다. 서 있으면 한 번 맞는다.
func _sc_rule_grenade_stand() -> void:
	_spawn(GRENADIER, Vector2(300.0, 590.0), {"roused": true})
	_place(720.0)
	await _play(170, _watch_shells)
	_expect(_at("throw") - _at("tell") >= 29, "팔을 드는 시간은 0.5초 이상이어야 한다. 실제 %d프레임" % (_at("throw") - _at("tell")))
	_expect(absi(_at("burst") - _at("throw") - 54) <= 1, "표시가 뜨고 0.9초 뒤에 터져야 한다. 실제 %d프레임" % (_at("burst") - _at("throw")))
	var to: Vector2 = _marks.get("to", Vector2.INF)
	var last: Vector2 = _marks.get("at", Vector2.ZERO)
	_expect(to.distance_to(Vector2(720.0, FLOOR_Y - EnemyGrenade.BODY)) < 1.0, "요원이 선 자리를 겨눠야 한다. 실제 %s" % str(to))
	_expect(last.distance_to(to) < 16.0, "표시한 자리와 터진 자리가 다르다. %.1fpx" % last.distance_to(to))
	_expect(_player.hits == 1, "서 있으면 한 번 맞아야 한다. 실제 %d번" % _player.hits)

# 표시를 보고 0.25초 뒤에 걸어 나가도 맞지 않는다. 다음 유탄은 뛰어올라 넘긴다. 제자리에서 뛰어도 산다.
func _sc_rule_grenade_leave() -> void:
	_spawn(GRENADIER, Vector2(300.0, 590.0), {"roused": true, "post": true, "patrol_range": 0.0})
	var x: Array = [640.0]
	await _play(380, func(f: int) -> void:
		_watch_shells(f)
		var since: int = f - _at("throw") if int(_marks.get("alive", 0)) > 0 else -1
		if int(_marks.get("n", 0)) == 1 and since >= 15:
			x[0] = float(x[0]) + 4.0
		var up: float = 0.0
		if int(_marks.get("n", 0)) == 2 and since >= 32:
			var t: float = float(since - 32) / 60.0
			up = maxf(540.0 * t - 700.0 * t * t, 0.0)      # 요원의 한 번 뛰기(Player.JUMP_VELOCITY, GRAVITY)
		_place(float(x[0]), FLOOR_Y - up))
	_expect(int(_marks.get("n", 0)) == 2, "두 번 던져야 한다. 실제 %d번" % int(_marks.get("n", 0)))
	_expect(_player.hits == 0, "비켰는데 맞았다. 실제 %d번" % _player.hits)

# 200px 안에서는 겨누지 않고 물러난다. 겨누는 중에 파고들면 내려놓는다.
func _sc_rule_grenade_close() -> void:
	_spawn(GRENADIER, Vector2(600.0, 590.0), {"roused": true})
	await _play(420, func(f: int) -> void:
		_watch_shells(f)
		if f < 150:
			_beside(_foe(0), 150.0)
			_mark("early", _telegraphing(_foe(0)) and _gap(0) < 199.0, f)
			_marks["back"] = maxf(float(_marks.get("back", 0.0)), 600.0 - _foe(0).global_position.x)
		elif not _marks.has("rushed"):
			_place(_foe(0).global_position.x + 420.0)
			if _telegraphing(_foe(0)):
				_marks["rushed"] = f + 10
		elif f >= _at("rushed"):
			_beside(_foe(0), 150.0)
			_mark("still", _telegraphing(_foe(0)) and f > _at("rushed") + 2, f))
	_expect(_at("early") < 0, "가까운데 겨눴다")
	_expect(float(_marks.get("back", 0.0)) > 40.0, "가까우면 물러나야 한다. 실제 %.0fpx" % float(_marks.get("back", 0.0)))
	_expect(_marks.has("rushed") and _at("still") < 0, "파고들었는데도 계속 겨눴다")
	_expect(int(_marks.get("n", 0)) == 0, "가까운데 던졌다")

# 엄폐물 바로 뒤에 붙어 있어도 날아온다.
func _sc_rule_grenade_cover() -> void:
	_solid(640.0, 530.0, 40.0, 70.0)
	_spawn(GRENADIER, Vector2(300.0, 590.0), {"roused": true})
	_place(700.0)
	await _play(170, _watch_shells)
	_expect(_player.hits == 1, "벽을 넘겨 던져야 한다. 던진 횟수 %d, 맞은 횟수 %d" % [int(_marks.get("n", 0)), _player.hits])

# 천장이 낮아 길이 막히면 팔을 들지 않는다.
func _sc_rule_grenade_roof() -> void:
	_solid(-400.0, 500.0, 2400.0, 20.0)
	_spawn(GRENADIER, Vector2(300.0, 590.0), {"roused": true})
	_place(720.0)
	await _play(300, _watch_shells)
	_expect(_at("tell") < 0 and int(_marks.get("n", 0)) == 0, "천장에 막히는데 던졌다")

# 요원이 발판 위에 있으면 유탄도 그 발판에 떨어진다. 뛰어오른 요원도 발판 위의 자리를 겨눈다.
func _sc_rule_grenade_up() -> void:
	_plank(600.0, 460.0, 260.0)
	_spawn(GRENADIER, Vector2(300.0, 590.0), {"roused": true, "post": true, "patrol_range": 0.0})
	await _play(170, func(f: int) -> void:
		_watch_shells(f)
		_place(730.0, 460.0 - (60.0 if f < 40 else 0.0)))
	var to: Vector2 = _marks.get("to", Vector2.INF)
	_expect(absf(to.y - (460.0 - EnemyGrenade.BODY)) < 1.0, "발판 위에 떨어져야 한다. 실제 %s" % str(to))
	_expect(_player.hits == 1, "발판 위에서도 맞아야 한다. 실제 %d번" % _player.hits)

func _sc_rule_grenade_offscreen() -> void:
	_spawn(GRENADIER, Vector2(300.0, 590.0), {"roused": true, "post": true, "patrol_range": 0.0})
	_place(700.0)
	_cam.position.x = 420.0
	await _play(260, func(f: int) -> void:
		_watch_shells(f)
		if f == 140:
			_cam.position.x = 0.0)
	_expect(_at("tell") >= 140 and int(_marks.get("n", 0)) == 1, "화면 밖에서 던졌다(%d프레임)" % _at("tell"))

# 정예는 두 발을 함께 던진다. 둘째는 요원의 뒤쪽 150px 이다. 서 있으면 한 번만 맞고, 앞으로 나가면 맞지 않는다.
func _sc_rule_grenade_elite() -> void:
	_spawn(GRENADIER, Vector2(300.0, 590.0), {"roused": true, "elite": true, "post": true, "patrol_range": 0.0})
	var spots: Array = []
	await _play(380, func(f: int) -> void:
		_watch_shells(f)
		if spots.is_empty() and _shells().size() == 2:
			spots.append_array([(_shells()[0] as EnemyGrenade).to.x, (_shells()[1] as EnemyGrenade).to.x])
		if int(_marks.get("n", 0)) == 1 and int(_marks.get("alive", 0)) == 0 and not _marks.has("first"):
			_marks["first"] = _player.hits
		var on: bool = int(_marks.get("n", 0)) == 2 and int(_marks.get("alive", 0)) > 0
		_place(700.0 - (4.0 * float(maxi(f - _at("throw") - 15, 0)) if on else 0.0)))
	_expect(spots.size() == 2 and absf(float(spots[1]) - float(spots[0]) - 150.0) < 1.0, "두 발이 150px 떨어져야 한다. 실제 %s" % str(spots))
	_expect(int(_marks.get("first", -1)) == 1, "서 있으면 한 번만 맞아야 한다. 실제 %s번" % str(_marks.get("first")))
	_expect(int(_marks.get("n", 0)) == 2 and _player.hits == int(_marks.get("first", -1)), "앞으로 나갔는데 맞았다")

# 팔을 들고 있을 때 쓰러뜨리면 유탄은 나오지 않는다.
func _sc_rule_grenade_death() -> void:
	_spawn(GRENADIER, Vector2(300.0, 590.0), {"roused": true})
	_place(700.0)
	await _play(120, func(f: int) -> void:
		_watch_shells(f)
		if _marks.has("tell") and f == _at("tell") + 20:
			_hit(0, 9, -1))
	_expect(_at("tell") >= 0 and int(_marks.get("n", 0)) == 0, "쓰러진 유탄병이 던졌다")

# 처음 놓인 드론은 요원이 가로 700px 안에 들어와야 움직이고, 한 번 깨면 요원이 멀어져도 쫓아온다.
# 둘째는 멀리서 맞고 깨어난다. 셋째는 웨이브나 증원으로 온 드론이라 나오자마자 쫓아온다.
func _sc_rule_drone_wait() -> void:
	_spawn(DRONE, Vector2(1500.0, 380.0), {"parked": true})
	_spawn(DRONE, Vector2(-1100.0, 380.0), {"parked": true, "elite": true})
	_spawn(DRONE, Vector2(2400.0, 380.0))
	var left_at: Array = [0.0]
	await _play(400, func(f: int) -> void:
		for i in 3:
			_mark("move%d" % i, _foe(i).velocity != Vector2.ZERO, f)
		if _at("move0") == f:
			_marks["gap"] = _gap(0)
		if f == 40:
			_hit(1, 1, -1)
		if f == 240:
			left_at[0] = _foe(0).global_position.x
		_walk([[0, 400], [60, 400], [180, 880], [220, 880], [221, 200]], f))
	_expect(absf(float(_marks.get("gap", 0.0)) - DroneBehavior.WAKE_DX) <= 8.0, "가로 700px 에서 깨어나야 한다. 실제 %s" % str(_marks.get("gap")))
	_expect(float(left_at[0]) - _foe(0).global_position.x > 200.0, "깨어난 드론은 멀어져도 쫓아와야 한다. 따라온 거리 %.0f" % (float(left_at[0]) - _foe(0).global_position.x))
	_expect(_at("move1") > 40 and _at("move1") <= 42, "멀리서 맞은 드론은 바로 깨어나야 한다. 실제 %d프레임" % _at("move1"))
	_expect(_at("move2") >= 0 and _at("move2") <= 2, "웨이브로 온 드론은 나오자마자 쫓아와야 한다. 실제 %d프레임" % _at("move2"))

# 닫힌 관문 너머의 드론은 요원이 가까이 와도 깨지 않고, 관문이 열리면 깬다.
func _sc_rule_drone_gate() -> void:
	_spawn(DRONE, Vector2(700.0, 380.0), {"parked": true})
	_place(300.0)
	_world.gate_x = 500.0
	await _play(100, func(f: int) -> void:
		_mark("move", _foe(0).velocity != Vector2.ZERO, f)
		if f == 60:
			_world.gate_x = INF)
	_expect(_at("move") > 60 and _at("move") <= 62, "관문이 열릴 때 깨어나야 한다. 실제 %d프레임" % _at("move"))

# 두 번 뛰기를 진짜 요원과 같은 순서로 셈한다(바닥을 떠나는 틱에는 중력이 없다). 발이 191px 까지 오른다.
# arc 는 [발 높이, 위아래 속도, 뛴 횟수]이고, 두 번째 정점에 닿은 틱에만 true 를 준다.
func _leap(arc: Array) -> bool:
	if int(arc[2]) == 1 and float(arc[1]) >= 0.0:
		arc[1] = Player.JUMP_VELOCITY * 0.92
		arc[2] = 2
	if float(arc[0]) < FLOOR_Y:
		arc[1] = float(arc[1]) + Player.GRAVITY / 60.0
	arc[0] = minf(float(arc[0]) + float(arc[1]) / 60.0, FLOOR_Y)
	if int(arc[2]) == 2 and float(arc[1]) >= 0.0:
		arc[2] = 3
		return true
	return false

# 평지에서 옆으로 비껴 서서 두 번 뛰어 쏘면 맞는다. 드론은 요원이 뛰어도 따라 떠오르지 않는다.
# 그다음 둘째를 머리 바로 위로 불러 다시 뛰어오른다. 몸이 닿아도 다치지 않는다. 두 드론 모두 폭탄은 비워 둔다.
func _sc_rule_drone_jump() -> void:
	_spawn(DRONE, Vector2(420.0, 380.0), {"hover_side": 1.0, "hover_gap": 130.0})
	_spawn(DRONE, Vector2(180.0, 380.0), {"hover_side": -1.0, "hover_gap": 130.0})
	for i in 2:
		_brain(i).set("bomb_cd", 99.0)
	var arc: Array = [FLOOR_Y, 0.0, 0]
	await _play(360, func(f: int) -> void:
		if f == 60 or f == 260:
			arc[1] = Player.JUMP_VELOCITY
			arc[2] = 1
		if f == 160:
			_foe(1).set("hover_gap", 0.0)
		if _leap(arc) and f < 160:
			_marks["rose"] = 380.0 - _foe(0).global_position.y
			var b := Bullet.new()
			b.global_position = Vector2(300.0 + Player.ATTACK_MUZZLE_X, float(arc[0]) + Player.ATTACK_MUZZLE_Y)
			_world.add_child(b)
		_place(300.0, float(arc[0]))
		_marks["near"] = minf(float(_marks.get("near", INF)), _foe(1).global_position.distance_to(_player.global_position)))
	_expect(absf(float(_marks.get("rose", INF))) <= 8.0, "요원이 뛰는 동안 드론이 따라 떠올랐다. %.0fpx" % float(_marks.get("rose", INF)))
	_expect(not _alive(_foe(0)), "옆에서 두 번 뛰어 쏜 탄이 드론에 맞지 않았다")
	_expect(float(_marks["near"]) < 36.0, "둘째 드론에 몸이 닿지 않아 시험이 되지 않는다. %.0fpx" % float(_marks["near"]))
	_expect(_player.hits == 0, "뛰어오르다 드론의 몸에 닿아 다쳤다")

# 드론은 요원이 공중에 있을 때 깨어나면 그 높이에서 시작하고, 요원이 활강으로 내려오면 함께 내려온다.
# 활강(130)이 드론(110)보다 빨라 조금 뒤처지지만, 제자리에 남아 있었다면 520px 까지 벌어진다.
func _sc_rule_drone_follow() -> void:
	_spawn(DRONE, Vector2(700.0, 180.0), {"parked": true, "hover_side": 1.0, "hover_gap": 130.0})
	_brain(0).set("bomb_cd", 99.0)
	await _play(300, func(f: int) -> void:
		var above: float = _player.global_position.y - _foe(0).global_position.y
		if f > 100:
			_marks["high"] = maxf(float(_marks.get("high", 0.0)), above)
		_place(300.0, minf(300.0 + 130.0 * float(f) / 60.0, FLOOR_Y)))
	_expect(float(_marks.get("high", INF)) <= 360.0, "활강하는 요원을 두고 드론이 위에 남았다. 가장 멀 때 %.0fpx" % float(_marks.get("high", INF)))
	_expect(absf(FLOOR_Y - 220.0 - _foe(0).global_position.y) <= 8.0, "요원이 내려선 바닥에서 220px 위에 떠야 한다. 실제 %.0fpx" % (FLOOR_Y - _foe(0).global_position.y))

# 같은 쪽 같은 거리를 뽑은 드론 다섯도 겹쳐서 하나로 보이지 않는다.
func _sc_rule_drone_spread() -> void:
	for i in 5:
		_spawn(DRONE, Vector2(700.0 + 40.0 * float(i), 380.0), {"hover_side": 1.0, "hover_gap": 130.0})
		_brain(i).set("bomb_cd", 99.0)
	await _play(420, func(_f: int) -> void: _place(300.0))
	var xs: Array[float] = []
	for i in 5:
		xs.append(_foe(i).global_position.x)
	xs.sort()
	for i in 4:
		_expect(xs[i + 1] - xs[i] >= 48.0, "드론 둘이 %.0fpx 로 겹쳐 떠 있다" % (xs[i + 1] - xs[i]))
	_expect(xs[4] - 300.0 <= 320.0 and 300.0 - xs[0] <= 320.0, "너무 멀리서 기다린다. %.0f~%.0f" % [xs[0], xs[4]])

# 지붕 밑에 선 요원을 지붕 끝에서 기다리는 드론은 떨지 않는다. 요원이 나오면 그대로 파고들어 떨어뜨린다.
func _sc_rule_drone_roof() -> void:
	_plank(560.0, 500.0, 80.0)
	_spawn(DRONE, Vector2(430.0, 380.0), {"hover_side": -1.0, "hover_gap": 170.0})
	var seen: Array = [0.0, 0]              # 지난 틱의 옆 속도, 되돌아선 횟수
	await _play(300, func(f: int) -> void:
		var vx: float = _foe(0).velocity.x
		if f > 100 and vx * float(seen[0]) < 0.0:
			seen[1] = int(seen[1]) + 1
		seen[0] = vx
		_mark("early", _count_shots("Bomb.gd") > 0, f)
		_place(600.0))
	_expect(int(seen[1]) <= 4, "지붕 밑에 선 요원 앞에서 드론이 3.3초 동안 %d번 되돌아섰다" % int(seen[1]))
	_expect(_at("early") < 0, "지붕에 가려진 요원에게 폭탄을 버렸다")
	await _play(150, func(f: int) -> void:
		_mark("drop", _count_shots("Bomb.gd") > 0, f)
		_place(480.0))
	_expect(_at("drop") >= 0, "지붕 밖으로 나온 요원에게 드론이 파고들지 않는다")

# 가만히 서 있으면 선 자리로 떨어져 맞는다. 떨어지는 것을 보고 0.3초 뒤에 걷기 시작하면 어느 쪽으로 가도 비껴간다.
func _sc_rule_drone_still() -> void:
	_spawn(DRONE, Vector2(700.0, 380.0), {"hover_side": 1.0, "hover_gap": 130.0})
	var got: Array = []                     # 폭탄마다 맞은 횟수. 첫 발은 서서 받고, 둘째는 오른쪽으로, 셋째는 왼쪽으로 걷는다
	var x: Array = [500.0]
	await _play(620, func(f: int) -> void:
		var falling: bool = _count_shots("Bomb.gd") > 0
		if falling and not bool(_marks.get("falling", false)):
			_marks["drop"] = f
			_marks["before"] = _player.hits
		elif not falling and bool(_marks.get("falling", false)):
			got.append(_player.hits - int(_marks["before"]))
		_marks["falling"] = falling
		if falling and got.size() > 0 and f - _at("drop") >= 18:
			x[0] = float(x[0]) + (4.0 if got.size() == 1 else -4.0)
		_place(float(x[0])))
	_expect(got.size() >= 3 and got[0] == 1, "가만히 서 있으면 드론의 폭탄에 맞아야 한다. 폭탄마다 맞은 횟수 %s" % str(got))
	_expect(got.size() >= 3 and got[1] == 0 and got[2] == 0, "보고 걸어서 비켰는데 맞았다. 폭탄마다 맞은 횟수 %s" % str(got))

# 정예는 두 발을 같은 자리에 이어 떨어뜨린다. 첫 발을 보자마자 걸어 나가면 둘째도 맞지 않는다. 빨리 비킨 사람이 손해 보지 않는다.
func _sc_rule_drone_pair() -> void:
	_spawn(DRONE, Vector2(700.0, 380.0), {"elite": true, "hover_side": 1.0, "hover_gap": 130.0})
	var x: Array = [500.0]
	await _play(200, func(f: int) -> void:
		var n: int = _count_shots("Bomb.gd")
		_mark("drop", n > 0, f)
		_marks["most"] = maxi(int(_marks.get("most", 0)), n)
		var walking: bool = _at("drop") >= 0 and f - _at("drop") >= 6
		_player.velocity.x = 240.0 if walking else 0.0
		if walking:
			x[0] = float(x[0]) + 4.0
		_place(float(x[0])))
	_expect(int(_marks["most"]) == 2 and _at("drop") <= 130, "두 발을 이어 떨어뜨리는 것을 끝까지 보아야 한다. 폭탄 %d, 첫 발 %d프레임" % [int(_marks["most"]), _at("drop")])
	_expect(_player.hits == 0, "첫 발을 보자마자 비켰는데 맞았다. 실제 %d번" % _player.hits)

# 처음부터 교전 상태로 나온 적은 느낌표 없이 움직이고, 배치된 적은 요원을 모른다.
func _sc_rule_roused() -> void:
	_spawn(PATROL, Vector2(300.0, 590.0), {"roused": true})
	_spawn(PATROL, Vector2(300.0, 590.0), {"hunt": true})
	_spawn(PATROL, Vector2(300.0, 590.0), {"post": true, "face": -1})
	_place(900.0)
	await _play(3)
	_expect([_mood(0), _mood(1), _mood(2)] == [ENGAGED, ENGAGED, UNAWARE], "증원과 농성 맵의 적만 교전으로 시작한다. 실제 %s" % str([_mood(0), _mood(1), _mood(2)]))
