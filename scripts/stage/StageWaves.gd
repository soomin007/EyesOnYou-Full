class_name StageWaves
extends StageModule
# 적: 맵 데이터대로 세우기, 웨이브 증원, 매복, 호출병의 증원, 황금과 엘리트 추첨, 처치 뒤 집계.
# Stage._ready 가 _spawn_enemies 를 부르면 맵에 따라 보스(SentinelDirector), 웨이브, 일반 배치 가운데 하나로 갈린다.
# 보스의 소환병을 뺀 적은 모두 _spawn_enemy 로 태어나고, 죽으면 _on_enemy_killed 가 점수, 오브, 다음 웨이브, 전멸형 맵의 클리어를 처리한다.
#
# - 남은 적 수는 host._enemies_remaining 이다. 라이벌 디렉터와 탐조등의 증원도 함께 세므로 Stage 에 둔다.
# - 통과형 방의 적은 맵 자료에 적힌 그대로 선다. 방마다 조우를 손으로 짜 두었다(docs/design/encounters.md).
# - 흔들기, 황금, 엘리트가 전역 난수를 뽑는 순서를 바꾸면 같은 시드의 판이 달라져 봇 궤적 비교(qa.py --trace)가 어긋난다.

# 맵 자료에 적는 이름과 Enemy.EnemyType 번호. 새 종류는 여기 한 줄을 더하면 배치, 위장, 웨이브, 매복이 모두 안다.
const KIND_IDS: Dictionary = {"patrol": 0, "sniper": 1, "drone": 2, "bomber": 3, "shield": 4, "jammer": 5, "caller": 6, "grenadier": 7}

# 라이벌 기억(축 C) · 거짓 렌더 재배열: 완주 홀수 회차엔 대체 슬롯(_alt)을 쓴다.
# "네가 외운 자리에는 없다." 대체 슬롯이 정의된 맵만 해당(§4.1 공정 배치 근거가 있는 곳만).
func _deceit_slots(key: String) -> Array:
	if GameState.playthrough_count % 2 == 1 and host._map_data.has(key + "_alt"):
		return host._map_data.get(key + "_alt", [])
	return host._map_data.get(key, [])

# 처음 배치하는 중인가. 이때 세운 적만 요원을 모르는 채로 시작하고, 그 뒤에 나온 적(증원, 호출, 경보, 매복)은
# 요원을 잡으러 나온 것이라 처음부터 교전 상태다(Enemy.roused).
var _placing: bool = false

func _spawn_enemies() -> void:
	_placing = true
	_place_enemies()
	_placing = false

func _place_enemies() -> void:
	if NightRules.on:
		return   # 어두운 방의 경비는 StageNight 가 세운다
	if host.hall.place():
		return   # 보스 시험판의 보스는 DecoyStage 가 세운다
	# 보스 모드 (lab 등): boss 필드가 있으면 보스만 spawn (일반 적 + 웨이브 무시).
	var boss_meta: Dictionary = host._map_data.get("boss", {})
	if not boss_meta.is_empty():
		host.sentinel_director = SentinelDirector.new()
		host.sentinel_director.name = "SentinelDirector"
		host.sentinel_director.host = host
		host.add_child(host.sentinel_director)
		host.sentinel_director._spawn_boss(boss_meta)
		return
	# 웨이브 모드 (datacenter 등): waves 필드가 있으면 첫 웨이브만 즉시 spawn.
	# 이후 웨이브는 _on_enemy_killed에서 트리거 조건 검사 후 spawn.
	var waves: Array = host._map_data.get("waves", [])
	if not waves.is_empty():
		_init_waves(waves)
		host.rush.arm()               # 첫 웨이브의 수를 셀 때 떼의 표를 본다
		_spawn_wave(0)
		return
	# 일반 모드 · 모든 적 즉시 spawn.
	var enemies: Dictionary = host._map_data.get("enemies", {})
	if not host._map_data.has("enemies"):      # 비워 둔 것({})은 아무도 없는 방이다
		_spawn_enemies_fallback()
		return
	_spawn_from_enemies_dict(enemies, -1)
	_spawn_deceits()
	_spawn_feigns()
	_arm_ambushes()
	host.rush.arm()

# §4 거짓 렌더 · 위장한 적(참 종류로 스폰 + disguise_as). deceits: [{"pos","true","as"}]. 맵당 소수(드묾).
# 서 있는 적처럼 face, post, range, deaf 를 함께 적을 수 있다.
func _spawn_deceits() -> void:
	var deceits: Array = _deceit_slots("deceits")
	if deceits.is_empty() or Difficulty.calm():
		return   # "견습 요원"에는 거짓으로 보이는 것이 없다
	for item in deceits:
		var d: Dictionary = item
		var true_kind: int = int(KIND_IDS.get(str(d.get("true", "bomber")), 3))
		var as_kind: int = int(KIND_IDS.get(str(d.get("as", "patrol")), 0))
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		_spawn_enemy(true_kind, pos, -1, as_kind, false, false, MapData.enemy_traits(d))

# §4 거짓 렌더 · 시선 거짓(딴 데 보는 척 기습). feigns: [{pos}]. patrol이 각성을 숨긴 채 응시하다 근접 시 홱 기습.
func _spawn_feigns() -> void:
	var feigns: Array = _deceit_slots("feigns")
	if feigns.is_empty() or Difficulty.calm():
		return   # "견습 요원"에는 거짓으로 보이는 것이 없다
	for item in feigns:
		var d: Dictionary = item
		var pos: Vector2 = d.get("pos", Vector2.ZERO)
		_spawn_enemy(0, pos, -1, -1, true)   # patrol(0) + feign

# 웨이브와 통과형 방이 함께 쓴다. wave_idx 가 0 이상이면 그 웨이브의 적이고(죽으면 웨이브 카운트가 준다), -1이면 통과형 방의 적이다.
#
# 어느 쪽이든 자료에 적힌 그대로 세운다. 예전에는 위험도에 따라 적을 ±120px 옆에 복제하거나 목록 뒤에서 덜어 냈는데,
# 발판 위의 저격수가 허공에 생겨 떨어지고 짜 놓은 조우가 깨졌다. 위험도의 차이는 방 자료의 적 수와 구성이 직접 담는다.
func _spawn_from_enemies_dict(enemies: Dictionary, wave_idx: int) -> void:
	for kind_name in enemies.keys():
		# "견습 요원"에는 드론이 없다. 위에서 떨어지는 폭탄은 읽기 어렵다.
		if Difficulty.calm() and str(kind_name) == "drone":
			continue
		var kind_int: int = int(KIND_IDS.get(kind_name, 0))
		for entry in enemies[kind_name]:
			var e: Node = _spawn_enemy(kind_int, MapData.enemy_pos(entry), wave_idx, -1, false, false, MapData.enemy_traits(entry))
			if bool(host._map_data.get("truce", false)):
				(e as Enemy).keep_truce()
			if kind_int == 5 and wave_idx >= 1:
				((e as Enemy).behavior as JammerBehavior).fall_in()

# ─── 매복 ───
# 요원이 정해 둔 선을 지나면 등 뒤나 위아래에서 적이 나온다. 맵 자료의 "ambushes" 를 읽는다.
#   {"x": 1800.0, "enemies": {"bomber": [Vector2(1500, 600)]}}      세로 방은 "x" 대신 "y"
# - 방마다 하나까지, 그 방의 절정에 쓴다. 자주 쓰면 요원이 걸음마다 뒤를 보게 되고 놀라움도 사라진다.
# - 선을 넘는 순간 바닥 예고(웨이브 증원과 같은 그림과 소리)가 뜨고 0.85초 뒤에 나온다. 예고가 안 보이면 억울한 매복이라
#   나올 자리는 그 순간의 화면 안이어야 하고, 요원과 너무 가까워도 안 된다. 두 조건은 InvariantSweep 이 본다.
# - 난이도가 "견습 요원"이면 나오지 않는다(위장한 적과 같은 이유).
var _ambushes: Array = []   # 아직 터지지 않은 것
const LANDING: float = 36.0   # 뛰어내리는 적과 먼저 있던 적 사이

func _arm_ambushes() -> void:
	_ambushes.clear()
	if Difficulty.calm():
		return
	for a in host._map_data.get("ambushes", []):
		_ambushes.append(a)

# Stage._process 가 매 프레임 부른다.
func tick_ambushes() -> void:
	if _ambushes.is_empty() or host.goal_reached or not is_instance_valid(host.player):
		return
	for i in range(_ambushes.size() - 1, -1, -1):
		var a: Dictionary = _ambushes[i]
		if _ambush_line_crossed(a, host.player.global_position):
			_ambushes.remove_at(i)
			_spring_ambush(a)

# 출발점의 반대편으로 넘어갔는가. 오르는 방과 내려가는 방, 오른쪽으로 가는 방을 한 식으로 본다.
func _ambush_line_crossed(a: Dictionary, at: Vector2) -> bool:
	var vertical: bool = a.has("y")
	var line: float = float(a.get("y" if vertical else "x", INF))
	var start: float = host.PLAYER_START.y if vertical else host.PLAYER_START.x
	var here: float = at.y if vertical else at.x
	return is_finite(line) and signf(start - line) != signf(here - line)

func _spring_ambush(a: Dictionary) -> void:
	_wave_pending_spawns += 1
	SfxPlayer.play("hatch_open", 0.0, 1.0, "guards_in")
	var enemies: Dictionary = a.get("enemies", {})
	for kind_name in enemies.keys():
		for entry in enemies[kind_name]:
			_new_wave_telegraph(WAVE_SPAWN_TELEGRAPH, MapData.enemy_pos(entry))
	host.get_tree().create_timer(WAVE_SPAWN_TELEGRAPH, false).timeout.connect(_do_spring_ambush.bind(enemies))

func _do_spring_ambush(enemies: Dictionary) -> void:
	_wave_pending_spawns = maxi(0, _wave_pending_spawns - 1)
	if host.goal_reached or not host.is_inside_tree():
		return
	for kind_name in enemies.keys():
		for entry in enemies[kind_name]:
			_spawn_enemy(int(KIND_IDS.get(kind_name, 0)), free_landing(MapData.enemy_pos(entry)), -1, -1, false, false, MapData.enemy_traits(entry))
			host._enemies_remaining += 1

# 위에서 뛰어내리는 적이 먼저 와 있던 적과 겹쳐 내려앉지 않을 자리. 벨트에 실려 오거나 걸어오는 적은 그때 와 있을 곳을 본다.
func free_landing(at: Vector2, speed: float = Enemy.MAX_FALL_SPEED) -> Vector2:
	var land: float = _land_under(at)
	var secs: float = (land - at.y) / speed
	if not is_finite(land) or secs < 0.2:
		return at                     # 문이나 발판에서 걸어 나온다
	for dx: float in [0.0, 44.0, -44.0, 88.0, -88.0]:
		var here := Vector2(at.x + dx, at.y)
		if absf(_land_under(here) - land) <= 4.0 and _is_free(here.x, secs):
			return here
	return at

# 그 밑에 먼저 온 적이나 떨어질 물건이 없는가. secs 는 바닥에 닿기까지 걸리는 시간이다.
func _is_free(x: float, secs: float) -> bool:
	if host.get_tree().get_nodes_in_group("falling_debris").any(func(d: Node) -> bool: return d.call("falls_at", x)):
		return false
	for n in host.get_tree().get_nodes_in_group("enemy"):
		var o := n as Enemy
		if o != null and not o.dead and not o.behavior.flies and absf(o.global_position.x + o.get_real_velocity().x * secs - x) < LANDING:
			return false
	return true

# 이 줄로 내려오면 누구와도 겹치지 않는가. 가까운 다른 자리까지 다 찼을 때만 아니라고 답한다.
func has_landing(at: Vector2, speed: float) -> bool:
	var land: float = _land_under(at)
	var secs: float = (land - at.y) / speed
	if not is_finite(land) or secs < 0.2:
		return true
	for dx: float in [0.0, 44.0, -44.0, 88.0, -88.0]:
		if absf(_land_under(Vector2(at.x + dx, at.y)) - land) <= 4.0 and _is_free(at.x + dx, secs):
			return true
	return false

# 몸의 가운데와 두 어깨 가운데 가장 먼저 닿는 자리. 가운데만 보면 어깨가 문이나 난간의 꼭대기에 걸린다(통신 두절 구역의 문 위에 한 사람이 서서 문이 열리지 않았다)
func _land_under(at: Vector2) -> float:
	var top: float = INF
	for side: float in [-18.0, 0.0, 18.0]:
		var from := Vector2(at.x + side, at.y)
		var hit: Dictionary = host.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, 1200.0), 1))
		if not hit.is_empty():
			top = minf(top, (hit["position"] as Vector2).y)
	return top

# ─── ARENA 웨이브 시스템 ───
# datacenter (world_layout §2.8) 처럼 단계 spawn이 필요한 ARENA 전용.
# trigger:
#   "immediate"  · 즉시
#   "prev_half"  · 직전 웨이브 절반(올림) 처치 시
#   "prev_clear" · 직전 웨이브 전원 처치 시
#   "prev_gone"  : 직전 웨이브에 줄을 타고 내려온 떼(StageRush)까지 모두 쓰러졌을 때. 웨이브 사이에 숨을 돌린다
var _waves_data: Array = []
var _wave_initial_count: Array = []  # 각 웨이브 spawn 직후 적 수 (risk mult 반영)
var _wave_alive_count: Array = []    # 현재 살아있는 적 수
var _wave_spawned: Array = []        # bool · spawn 이미 됐는지(예고 시작 시점에 set · 중복 트리거 방지)
var _wave_banners_played: Array = [] # bool · 배너 표시 여부
var _wave_pending_spawns: int = 0    # 예고(텔레그래프) 중이라 아직 투입 전인 웨이브 수 · 조기 클리어 방지

# 이 웨이브는 떼까지 다 쓰러져야 다음 웨이브가 오는가. 마지막 웨이브는 앞의 것을 따른다.
func waits_for_all(idx: int) -> bool:
	return str((_waves_data[mini(idx + 1, _waves_data.size() - 1)] as Dictionary).get("trigger", "")) == "prev_gone"

# 지금까지 시작된 웨이브의 수.
func begun() -> int:
	return _wave_spawned.count(true)

func _init_waves(waves: Array) -> void:
	_waves_data = waves
	_wave_initial_count.clear()
	_wave_alive_count.clear()
	_wave_spawned.clear()
	_wave_banners_played.clear()
	_wave_pending_spawns = 0
	for i in waves.size():
		_wave_initial_count.append(0)
		_wave_alive_count.append(0)
		_wave_spawned.append(false)
		_wave_banners_played.append(false)

# 증원 스폰 예고 · 스폰 지점 바닥의 경고 셰브론 + 차단문 개방 광선. lifetime 뒤 스스로 소멸.
class _WaveSpawnTelegraph extends Node2D:
	var lifetime: float = 0.85
	var t: float = 0.0
	var above: bool = false          # 위에서 떨어지는 것. 떨어질 자리의 그늘이 점점 짙어진다
	func _ready() -> void:
		z_index = 5
	func _process(delta: float) -> void:
		t += delta
		if t >= lifetime:
			queue_free()
			return
		queue_redraw()
	func _draw() -> void:
		var k: float = clampf(t / maxf(lifetime, 0.01), 0.0, 1.0)
		var blink: float = 0.55 + 0.45 * sin(t * 26.0)
		var col := Color(1.0, 0.32, 0.30, (0.35 + 0.45 * k) * blink)
		if above:
			draw_set_transform(Vector2(0.0, 28.0), 0.0, Vector2(1.0, 0.16))
			for i in 4:
				draw_circle(Vector2.ZERO, lerpf(16.0, 34.0, k) + 5.0 * float(i), Color(0.0, 0.0, 0.0, 0.10 + 0.13 * k))
			draw_set_transform(Vector2.ZERO)
		# 바닥 경고 셰브론(∨ 두 겹) · "여기로 온다"
		for i in 2:
			var off: float = -8.0 - float(i) * 10.0
			draw_polyline(PackedVector2Array([
				Vector2(-14.0, off - 8.0), Vector2(0.0, off), Vector2(14.0, off - 8.0),
			]), col, 3.0)
		# 개방 광선 · 차단문이 열리는 세로 빛기둥(점점 밝아짐)
		var beam := Color(1.0, 0.55, 0.40, 0.10 + 0.22 * k)
		draw_rect(Rect2(Vector2(-10.0, -86.0), Vector2(20.0, 86.0)), beam, true)

func _new_wave_telegraph(lifetime: float, pos: Vector2, above: bool = false) -> Node2D:
	var tel := _WaveSpawnTelegraph.new()
	tel.lifetime = lifetime
	tel.above = above
	tel.position = pos
	host.add_child(tel)
	return tel

const WAVE_SPAWN_TELEGRAPH: float = 0.85

func _spawn_wave(idx: int) -> void:
	if idx < 0 or idx >= _waves_data.size():
		return
	if _wave_spawned[idx]:
		return
	_wave_spawned[idx] = true
	# 증원(두 번째 웨이브부터)은 예고 후 투입 · 배너와 함께 스폰 지점 경고 텔레그래프를 먼저 보여줘
	# "어디서 오는지"를 읽게 한다(충원 연출 피드백 2026-08-11). 첫 웨이브는 입장 직후라 즉시.
	if idx >= 1:
		if not _wave_banners_played[idx]:
			_wave_banners_played[idx] = true
			host.subtitles._show_wave_banner(str(_waves_data[idx].get("banner", "WAVE %d" % (idx + 1))))
		_telegraph_wave_spawn(idx)
		return
	_do_spawn_wave(idx)

func _telegraph_wave_spawn(idx: int) -> void:
	_wave_pending_spawns += 1
	var wave: Dictionary = _waves_data[idx]
	var enemies: Dictionary = wave.get("enemies", {})
	SfxPlayer.play("hatch_open", 0.0, 1.0, "guards_in")   # 차단문 개방음 · 증원 투입 신호
	for kind_name in enemies.keys():
		var positions: Array = enemies[kind_name]
		for entry in positions:
			_new_wave_telegraph(WAVE_SPAWN_TELEGRAPH, MapData.enemy_pos(entry), str(kind_name) == "jammer")
	# pause 존중 타이머(process_always=false). Stage가 해제되면 메서드 Callable은 자동 무효 ·
	# 람다를 쓰면 freed self 참조 크래시 위험이 있어 반드시 메서드 bind로 연결.
	host.get_tree().create_timer(WAVE_SPAWN_TELEGRAPH, false).timeout.connect(_do_spawn_wave.bind(idx))

func _do_spawn_wave(idx: int) -> void:
	if idx >= 1:
		_wave_pending_spawns = maxi(0, _wave_pending_spawns - 1)
	var before: int = host.get_tree().get_nodes_in_group("enemy").size()
	var wave: Dictionary = _waves_data[idx]
	var enemies: Dictionary = wave.get("enemies", {})
	_spawn_from_enemies_dict(enemies, idx)
	# 실제로 나온 수. 그룹 크기의 차이로 세어, "견습 요원"에서 빠지는 드론까지 맞게 센다.
	var after: int = host.get_tree().get_nodes_in_group("enemy").size()
	var spawned: int = after - before
	_wave_initial_count[idx] = spawned
	_wave_alive_count[idx] = spawned + host.rush.men_of(idx)
	# ARENA enemy_clear 카운트 갱신 · _setup_arena_clear_tracking이 wave 0 직후 측정한 값에
	# 후속 웨이브 spawn 수를 누적. (idx==0은 _setup이 측정 전이라 카운트 누적 X)
	if idx >= 1:
		host._enemies_remaining += spawned
	_assign_wave_escorts()

# 혼성 진형(2026-08-20 사용자 "딜/힐/탱 조합을 갖춰서 오면 훨씬 위협적이지 않겠어?") ·
# 웨이브 스폰 직후, 방패병 근처(300px)의 정찰병을 그 방패의 호위로 붙인다. 데이터 스키마 변경
# 없이 좌표 근접만으로 스쿼드가 성립한다. 함께 묶고 싶은 순찰병은 방패병에게서 300px 안에 적는다.
# 웨이브 맵 한정 · 일반 맵의 기존 배치 밸런스는 건드리지 않는다.
func _assign_wave_escorts() -> void:
	var shields: Array = []
	var patrols: Array = []
	for e in host.get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e):
			continue
		var kt = (e as Node).get("enemy_type")
		if kt == null:
			continue
		if (e as Node).get("dead"):   # truthiness · 속성 없는 노드는 위 enemy_type 게이트가 거름
			continue
		if int(kt) == 4:
			shields.append(e)
		elif int(kt) == 0 and (e as Node).get("escort_leader") == null:
			patrols.append(e)
	if shields.is_empty():
		return
	for pa in patrols:
		var best: Node = null
		var best_d: float = 300.0
		for sh in shields:
			var d: float = (pa as Node2D).global_position.distance_to((sh as Node2D).global_position)
			if d < best_d:
				best_d = d
				best = sh
		if best != null:
			(pa as Node).set("escort_leader", best)

# ─── 호출병(caller) 증원 ───
# Enemy(CALLER)가 예고(안테나 신호 링)를 마치면 호출. 실제 스폰은 텔레그래프 0.6s 뒤 타이머로
# (타이머는 메서드 bind · 람다 freed self 금지 · 물리 콜백 동기 스폰 금지 규약과 동형).
# 불려 온 증원은 no_reward · 호출병을 살려두고 XP를 파밍하는 구멍을 원천 차단(경보 진압 경비 동형).
const CALLER_SUMMON_KINDS: Array = [[0, 0], [0, 3]]   # 호출 회차별 구성 · 정찰 2 / 정찰+자폭 교대

func request_caller_summon(caller: Node2D) -> void:
	if host.goal_reached or not host.is_inside_tree():
		return
	var calls: int = int(caller.get("caller_calls"))
	caller.set("caller_calls", calls + 1)
	var kinds: Array = CALLER_SUMMON_KINDS[calls % CALLER_SUMMON_KINDS.size()]
	var world_w: float = (host._map_data.get("world_size", Vector2(1920.0, 1080.0)) as Vector2).x
	var side: float = -1.0
	SfxPlayer.play_at("hatch_open", caller.global_position, 0.0, 1.0, "guards_in")
	for k in kinds:
		var px: float = clampf(caller.global_position.x + side * randf_range(120.0, 190.0), 60.0, world_w - 60.0)
		side = -side
		var pos := Vector2(px, caller.global_position.y)
		var tel := _WaveSpawnTelegraph.new()
		tel.lifetime = 0.6
		tel.position = pos
		host.add_child(tel)
		host.get_tree().create_timer(0.6, false).timeout.connect(_caller_do_spawn.bind(int(k), pos, caller))

# caller 의 형을 Node2D 로 적으면 호출병이 그사이 죽었을 때 이 함수가 아예 불리지 않아 증원이 사라진다.
func _caller_do_spawn(kind: int, pos: Vector2, caller: Variant) -> void:
	if host.goal_reached or not host.is_inside_tree():
		return
	var e := _spawn_enemy(kind, pos, -1, -1, false, true)   # no_reward · 호출 증원은 보상 없음
	host._enemies_remaining += 1
	if is_instance_valid(caller) and (caller as Node).has_method("register_summon"):
		(caller as Node).call("register_summon", e)

# 웨이브 진행 검사 · 적 처치 시점에 호출. 트리거 충족 시 다음 웨이브 spawn.
func _check_wave_progress(killed_wave_idx: int) -> void:
	if killed_wave_idx < 0 or killed_wave_idx >= _wave_alive_count.size():
		return
	# 다음 웨이브 트리거 검사
	var next_idx: int = killed_wave_idx + 1
	if next_idx >= _waves_data.size():
		return
	if _wave_spawned[next_idx]:
		return
	var next_wave: Dictionary = _waves_data[next_idx]
	var trig: String = str(next_wave.get("trigger", "prev_clear"))
	var should_spawn: bool = false
	match trig:
		"immediate":
			should_spawn = true
		"prev_half":
			# 직전 웨이브가 절반 이상 처치됐는가
			var initial: int = _wave_initial_count[killed_wave_idx]
			var alive: int = _wave_alive_count[killed_wave_idx]
			var killed: int = initial - alive
			should_spawn = killed >= int(ceil(float(initial) * 0.5))
		"prev_clear", "prev_gone":
			should_spawn = _wave_alive_count[killed_wave_idx] <= 0
	if should_spawn:
		_spawn_wave(next_idx)

func _spawn_enemies_fallback() -> void:
	# MapData 명세가 없을 때 (디버그/플레이그라운드 등) 단순 흩기 폴백.
	var counts: Dictionary = {"patrol": 4, "sniper": 0, "drone": 0, "bomber": 0, "shield": 0}
	for i in counts["patrol"]:
		var x: float = lerp(400.0, host.STAGE_LENGTH - 300.0, float(i + 1) / float(counts["patrol"] + 1))
		_spawn_enemy(0, Vector2(x, host.GROUND_Y - 30.0))

# 황금색 적이 나올 확률. 한 판에 나오는 적이 330 쯤이라 세 판에 한 번쯤 만난다. 한 판에 두 번은 나오지 않는다(GameState.shiny_met).
# 1/67 은 한 판에 셋, 1/200 은 한두 번이라 두 번 다 너무 잦다는 말을 들었다(2026-08-20, 2026-12-27).
const SHINY_CHANCE: float = 1.0 / 900.0

# 정찰병 자리에 서는 조준병(Enemy.ace)의 비율. 밝은 방에서는 경비 로봇의 모습이다(Enemy.robot). 막 1에는 없고 뒤로 갈수록 는다. 어려움은 눈에 보이는 것, 곧 적의 수와 강한 적의 비율로만 올린다.
# 같은 모습의 적이 막에 따라 다르게 쏘거나 단단해지거나 빨라지는 숫자는 두지 않는다(2026-12-29 사용자, docs/design/fun_pass.md).
const ACE_SHARE: Array[float] = [0.0, 0.34, 0.5, 0.62, 0.72]
const ACE_RISK3_BONUS: float = 0.15
var _guards: int = 0

# 이번 정찰병 자리에 조준병이 서는가. 차례는 방마다 정해져 있어서, 쓰러지고 다시 와도 같은 자리에 같은 적이 선다.
# 연습장도 본편과 같다. 예전에는 연습장에서만 절반을 조준병으로 세워서, 시험 주소로 연 막 1의 방에 본편에는 없는 조준병이 있었다.
func _ace_next() -> bool:
	if Difficulty.calm() or host.get_tree().get_first_node_in_group("boss_fight") != null:
		return false        # 보스와 싸우는 방에서는 보스의 공격만 읽으면 되도록 앞으로만 쏘는 정찰병만 둔다
	var share: float = ACE_SHARE[clampi(GameState.act_for_stage(GameState.current_stage), 0, ACE_SHARE.size() - 1)]
	if share > 0.0 and GameState.is_high_risk():
		share += ACE_RISK3_BONUS
	share = Difficulty.aces(share)
	_guards += 1
	return fposmod(float(_guards) * share + float(absi(GameState.current_route_id.hash()) % 97) / 97.0, 1.0) < share

# 반환: 생성된 적 노드 · 호출자가 후처리(14-1 제어 노드 HP 오버라이드 등)에 쓸 수 있다(대부분 무시).
# traits 는 맵 자료에 사전으로 적은 성질이다(MapData 머리말). 같은 이름의 적 속성으로 넘긴다.
func _spawn_enemy(kind: int, pos: Vector2, wave_idx: int = -1, disguise_kind: int = -1, feign: bool = false, no_reward: bool = false, traits: Dictionary = {}) -> CharacterBody2D:
	var e := CharacterBody2D.new()
	e.set_script(load("res://scripts/Enemy.gd"))
	e.collision_layer = 4
	e.collision_mask = 1
	e.set("enemy_type", kind)
	for key: String in ["face", "post", "deaf", "hunt", "swarm", "arms"]:
		if traits.has(key):
			e.set(key, traits[key])
	if kind == 1 and Arms.live(host._map_data):     # 저격수는 누구나 저격총을 떨어뜨린다
		e.set("arms", Arms.RIFLE)
	if traits.has("reach"):                         # 재머가 신호를 막는 범위
		e.set_meta("jam_reach", float(traits["reach"]))
	if traits.has("range"):
		e.set("patrol_range", float(traits["range"]))
	# 무보상 스폰(경보 진압·호출 증원)은 분모 제외(2026-08-23) · 전원 처치 보너스의 분모이자
	# [RUN] 전멸 진단 분모인데, 무보상 적은 잡아도 kill에 안 들어가 분모만 부풀린다.
	if not no_reward:
		GameState.stage_enemies_spawned += 1
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	# kind: 0=patrol, 1=sniper, 2=drone, 3=bomber, 4=shield, 5=jammer, 6=caller, 7=grenadier
	# 사용자: patrol/shield/drone 크기 키우기 (drone 32×24 → 42×32, 시각 1.3배는 Enemy.gd).
	if kind == 2:
		shape.size = Vector2(42.0, 32.0)
		col.position = Vector2(0, 0)
	elif kind == 0:
		shape.size = Vector2(36.0, 52.0)
		col.position = Vector2(0, -26.0)
	elif kind == 4:
		shape.size = Vector2(40.0, 56.0)
		col.position = Vector2(0, -28.0)
	elif kind == 5:
		# jammer · 땅에 놓인 방출 장치(대략 44×44). Enemy.gd build_jammer 시각과 맞춤.
		shape.size = Vector2(44.0, 44.0)
		col.position = Vector2(0, -22.0)
	elif kind == 6:
		# caller · 등짐 무전기 통신병(휴머노이드). build_caller 시각과 맞춤.
		shape.size = Vector2(32.0, 48.0)
		col.position = Vector2(0, -24.0)
	elif kind == 7:
		shape.size = Vector2(34.0, 52.0)
		col.position = Vector2(0, -26.0)
	else:
		shape.size = Vector2(28.0, 40.0)
		col.position = Vector2(0, -20.0)
	col.shape = shape
	e.add_child(col)
	# 이스터에그 · 낮은 확률로 황금 희귀 개체(shiny). add_child(→_ready) 전에 켜야 오라가 생성됨.
	# 연습장(playground)에선 테스트 노이즈 방지로 제외. 제외 대상은 엘리트 롤과 동형(2026-08-15
	# 재머 황금 보고): 재머(kind 5, 장치라 "개체"가 아님 + 라이벌의 손) · 위장/시선 거짓(금색이
	# 위장을 깨는 모순).
	# 어두운 방(NightRules)에는 황금도 엘리트도 없다. 경비마다 한 발과 세 발의 규칙이 같아야 한다. 난수는 똑같이 꺼내고 결과만 버린다.
	# 꺼내는 수가 달라지면 그 뒤의 모든 우연이 달라져서, 고치기 전과 견줄 수 없다.
	var shiny: bool = (not GameState.playground_active) and kind != 5 \
		and disguise_kind < 0 and not feign and randf() < SHINY_CHANCE and not GameState.shiny_met and not host.night.plain() \
		and not GameState.leaving()
	e.set("shiny", shiny)
	e.set("disguise_as", disguise_kind)   # §4 거짓 렌더 · >=0이면 위장 렌더(_ready에서 소비)
	e.set("feign_ambush", feign)          # §4 시선 거짓 · true면 딴 데 보는 척 기습(patrol, _ready에서 소비)
	e.set("roused", not _placing and not feign)
	e.set("parked", kind == 2 and _placing and wave_idx < 0)   # 웨이브와 증원으로 온 드론은 나오자마자 쫓아온다
	# 농성(웨이브) 맵 사냥 모드 · waves_hunt 맵의 지상 적(patrol/bomber/shield/grenadier)은 감지 범위 밖에서도
	# 플레이어를 향해 전진하고 엄폐를 타넘는다(저지선: 좌우 스폰이 감지 밖 + 엄폐 솔리드에 막혀
	# 스폰 지점만 순찰하던 버그, 2026-08-11). 위장/시선 거짓은 "평범해 보여야" 해서 제외.
	if bool(host._map_data.get("waves_hunt", false)) and kind in [0, 3, 4, 7] \
			and disguise_kind < 0 and not feign:
		e.set("hunt", true)
	# 정예병. 대형 로봇의 모습이다. 방이 자리를 정한다("elite": true). 막 3에서 혼자 선 것을 먼저 만나고, 막 4와 막 5에서는 떼의 절반 남짓에 하나씩 앞장을 선다(StageRush).
	# 우연에 맡겨 섞으면 포탑이나 저격수와 겹쳐 지나갈 수 없는 판이 나오고, 다시 와도 같은 자리에 같은 적이 서지 않는다.
	# 방해 장치와 호출병, 둥지 저격수, 위장하거나 못 본 척하는 적은 정예병이 되지 않는다(계급장이 거짓을 깬다). "견습 요원"과 어두운 방에도 없다.
	# 연습장에서는 "정예 강제"를 켜면 모두 정예병이다.
	var elite: bool = traits.get("elite") == true or (GameState.playground_active and GameState.debug_force_elite)
	elite = elite and kind != 5 and kind != 6 and disguise_kind < 0 and not feign and not traits.has("swarm") \
			and not (kind == 1 and bool(host._map_data.get("nest_snipers", false))) \
			and not Difficulty.calm() and not host.night.plain()
	e.set("elite", elite)
	if kind == 0 and disguise_kind < 0 and not feign and not traits.has("swarm"):
		var aimer: bool = _ace_next()      # 정예가 뽑히든 말든 차례는 센다. 그래야 다시 와도 같은 자리에 선다
		if traits.get("arms", "") == Arms.MG:      # 기관총은 언제나 로봇이 든다. 로봇이 없는 "견습 요원"에도 나온다
			aimer = true
		elif traits.has("ace"):            # 방이 정한 자리. 통신 두절 구역처럼 어두운 데에서 조준병이 겹치면 지나갈 수 없는 방에 적는다
			aimer = bool(traits["ace"]) and not Difficulty.calm()
		e.set("ace", aimer or elite or host.night.plain())
		var robot: bool = (aimer or elite) and not host.night.plain()
		e.set("robot", robot)
		shape.size = GuardRig.box_of(robot, elite)      # 로봇은 몸이 크다
		col.position.y = -shape.size.y * 0.5
	host.add_child(e)
	# 접지 그림자 · 재머(장치)는 제외, 나머지 전 유닛(공중 드론 포함 = 지면 투영이 높이감).
	if kind != 5:
		var esh := GroundShadow.new()
		esh.target = e
		esh.base_width = (30.0 if kind in [0, 4, 7] else 24.0) * GuardRig.size_of(e.get("robot") == true, elite)
		host.add_child(esh)
	_had_enemies = true   # 이스터에그(평화주의) · 적이 있던 맵에서만 인정
	e.global_position = pos
	# 측면 단독 둥지 저격수(회피 전용) 태깅 · VEIL이 "정면으론 못 잡는다"를 짚어주는 대상.
	# (kind 1 = sniper. nest_snipers 맵에선 모든 저격수가 둥지.)
	if kind == 1 and bool(host._map_data.get("nest_snipers", false)):
		e.set_meta("avoid_only", true)
	if wave_idx >= 0:
		e.set_meta("wave_idx", wave_idx)
	var bare: bool = traits.get("gem") == false      # 쓰러져도 경험치를 남기지 않는 적. 열차가 한 번에 쓸어 내는 무리는 둘에 하나만 남긴다
	# no_reward는 스폰 시점 값이라 bind로 굳으면 안 된다 · 환경 처치(열차)는 죽는 순간에
	# 정해지므로 그 시점의 적 상태를 읽어 합친다.
	e.killed.connect(func(at_pos: Vector2) -> void:
		var suppressed: bool = no_reward
		if is_instance_valid(e):
			if e.get("env_killed") == true:
				suppressed = true
		_on_enemy_killed(at_pos, wave_idx, shiny, elite, suppressed, bare, is_instance_valid(e) and (e as Enemy).robot)
		# 회복 조각은 요원이 잡은 적만 낸다. 스스로 터진 자폭병은 맞아 준 것이지 잡은 것이 아니다.
		if not suppressed and is_instance_valid(e) and not (e as Enemy).behavior.blew_up():
			HealShard.drop(host, at_pos, host.player)
		if is_instance_valid(e) and (e as Enemy).arms != "" and not host.goal_reached:
			_leave_arm(e))
	return e

const LEDGE: float = 190.0          # 발판의 끝이 이보다 멀면 총은 발판 위에 그대로 떨어진다
const OFF: float = 34.0             # 발판의 끝에서 이만큼 나간 데로 떨어뜨린다

# 총을 든 적이 쓰러졌다. 발판 위에서 쓰러졌고 요원이 그 아래에 있으면, 총이 요원 쪽으로 발판 밖까지 튀어 나온다.
# 저격수는 거의 다 발판 위에 있어서, 그 자리에 두면 총을 주우려고 발판마다 되돌아 올라가게 된다.
func _leave_arm(e: Enemy) -> void:
	var at: Vector2 = e.global_position
	var me: Vector2 = host.player.global_position
	var way: float = 1.0 if me.x > at.x else -1.0
	var f: Node2D = (load(Arms.FALLEN) as GDScript).call("drop", host, e.arms, at, way)
	if me.y > at.y + 60.0 and host._camera_mode != "VERTICAL":
		var far: float = _past_ledge(at, way)
		if far > 0.0:
			f.call("fling", far)

# 선 자리에서 way 쪽 발판의 끝을 지나 떨어질 데까지의 거리. 끝이 멀거나 그 밑이 총을 주우러 갈 수 없는 자리면 0 이다.
func _past_ledge(at: Vector2, way: float) -> float:
	var space: PhysicsDirectSpaceState2D = host.get_world_2d().direct_space_state
	var bare: Callable = func(x: float, deep: float) -> bool:
		return space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x, at.y - 12.0), Vector2(x, at.y + deep), 1)).is_empty()
	var dx: float = 12.0
	while dx <= LEDGE and not bare.call(at.x + dx * way, 26.0):
		dx += 12.0
	var x: float = at.x + (dx + OFF) * way
	if dx > LEDGE or bare.call(x, 620.0) or StageRush.perils(host._map_data).any(func(r: Vector2) -> bool: return x > r.x - 30.0 and x < r.y + 30.0):
		return 0.0
	return dx + OFF

func _on_enemy_killed(at_position: Vector2, wave_idx: int = -1, shiny: bool = false, elite: bool = false, no_reward: bool = false, skip_orb: bool = false, robot: bool = false) -> void:
	# 처치 파편(그래픽 패키지 1차) · 보상 여부와 무관한 그림(환경 처치도 부서지는 건 같다).
	# 엘리트·황금은 짧은 히트스톱까지(일반 처치는 빈도가 높아 제외 · 피로 방지).
	if not host.night.hushing:
		if not NightRules.on:                 # 어두운 방의 경비는 사람답게 맞고 쓰러진다. 터지는 불덩이는 숨어 다니는 방에 어울리지 않는다
			Fx.death_burst(host, at_position, elite, shiny, robot)
	if elite or shiny:
		Fx.kill_hitstop(host.get_tree())
	# 무보상 경로 2종 · 점수도 XP도 없음. ⓐ 경보 진압 경비 · "들키면 파밍 이득"을 원천 차단
	# (사용자 2026-08-17 "오히려 좋아 느낌, 위압감이 없다") ⓑ 환경 처치(열차 등) · 해저드에
	# 밀어 넣어 얻는 것은 안전이지 경험치가 아니다(사용자 2026-08-19).
	if not no_reward:
		GameState.register_kill(elite, shiny)
		host.hud._refresh_hud()   # 킬 점수 실시간 반영(우상단 SCORE)
		# skip_orb = 경험치를 남기지 않는 적(gem: false). 점수는 그대로 준다. 나가는 길에서는 아무도 남기지 않는다(GameState.leaving).
		if not skip_orb and not GameState.leaving():
			host.rewards._spawn_orb(at_position + Vector2(0, -20.0), false, StageRewards.ANYWHERE)
			# 엘리트 · 오브 1개 추가(총 가치 2, 위험 증가에 보상 동행 §2).
			if elite:
				host.rewards._spawn_orb(at_position + Vector2(14.0, -26.0), false, StageRewards.ANYWHERE)
		if shiny:
			host.rewards._reward_shiny_kill(at_position + Vector2(0, -20.0))
	# 웨이브 모드: 처치된 적의 웨이브 카운트 감소 + 다음 웨이브 트리거 검사
	if wave_idx >= 0 and wave_idx < _wave_alive_count.size():
		_wave_alive_count[wave_idx] -= 1
		_check_wave_progress(wave_idx)
	# ARENA enemy_clear 모드 · 모든 웨이브 spawn + 적 0이면 클리어
	if host._goal_type == "ENEMY_CLEAR":
		host._enemies_remaining -= 1
		if _can_arena_clear():
			host.stage_clear.call_deferred("_on_arena_cleared")

# 웨이브가 있을 때는 모든 웨이브가 spawn된 뒤에야 클리어 가능.
# 일반 ARENA에서는 _enemies_remaining만 보면 됨.
func _can_arena_clear() -> bool:
	if host._enemies_remaining > 0:
		return false
	# 예고(텔레그래프) 중인 증원이 있으면 대기 · _wave_spawned는 예고 시작 시점에 켜지므로
	# 이 가드가 없으면 예고 0.85s 사이에 남은 적 0으로 조기 클리어된다.
	if _wave_pending_spawns > 0:
		return false
	if _waves_data.is_empty():
		return true
	for spawned in _wave_spawned:
		if not bool(spawned):
			return false
	return true

var _had_enemies: bool = false   # 이 스테이지에 적이 스폰됐는가(평화주의 이스터에그 판정)
