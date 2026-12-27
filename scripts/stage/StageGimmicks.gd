class_name StageGimmicks
extends StageModule
# 맵마다 다른 장치: 추격 붕괴, 방어 코어, 스윕 빔, 열차, 수위, 탐조등, 돌풍, 감전 아크, 낙하 잔해, 컨베이어, 셔터, 낙수, 방류.
# 함수 하나가 MapData 의 키 하나를 읽어 장치 스크립트를 세우고, 키가 없는 맵에서는 아무것도 하지 않는다. 부르는 곳은 Stage._build_world.
# 새 장치는 장치 스크립트, MapData 의 키, 여기의 _build_ 함수, Stage._build_world 의 한 줄을 함께 더한다.
#
# - 추격 붕괴와 방어 코어는 클리어할 때 멈춰야 해서 StageClear 가 참조를 읽고, 스윕 빔은 중간 관문이 위치를 읽는다.

# 도착 비트(방 체인 페이오프) · MapData "arrival_beat" 구동. 표준 기법만 사용(화이트 인 +
# BGM 덕킹 + 등 뒤 굉음 · 자막은 route_lines가 맡는다). 2026-08-18 붕괴 회랑 "감동 없음"
# 피드백 대응 · 확산 배치의 다른 절정 방에도 재사용 가능.
func _play_arrival_beat() -> void:
	if str(host._map_data.get("arrival_beat", "")) != "surface_breakout":
		return
	var layer := CanvasLayer.new()
	layer.layer = 30
	host.add_child(layer)
	var white := ColorRect.new()
	white.color = Color(1.0, 1.0, 1.0, 1.0)
	white.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(white)
	# 정적 · 어둠에서 빛으로 나오는 1.2초 동안 소리를 낮춘다.
	BgmPlayer.set_ducked(true)
	var tw := white.create_tween()
	tw.tween_property(white, "color:a", 0.0, 1.2).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		# 등 뒤에서 무너지는 굉음 한 번 · 두고 온 것의 크기를 소리로만.
		# 낮고 느리게(pitch 0.62) · 플레이어 폭탄과 구분 + 멀고 큰 붕괴의 무게.
		SfxPlayer.play("bomb_explode", 0.0, 0.62, "collapse")
		BgmPlayer.set_ducked(false)
		if is_instance_valid(layer):
			layer.queue_free())

# 강제 전진 추격 붕괴(ChaseHazard 기믹) · MapData "chase_hazard" =
# {start_x, speed, max_gap?, stop_x?, axis?("x"/"y_up"), catchup?}. start_x·stop_x는 axis가
# "y_up"이면 y 좌표를 담는다. stop = 구조물 끝(붕괴는 구조 안까지만). 클리어/세그먼트 전환 시
# halt용으로 참조 보관.
var _chase_hazard: ChaseHazard = null

func _build_chase_hazard() -> void:
	var cfg: Dictionary = host._map_data.get("chase_hazard", {})
	if cfg.is_empty():
		return
	var hz := ChaseHazard.new()
	host.add_child(hz)
	hz.setup(float(cfg.get("start_x", -300.0)), float(cfg.get("speed", 210.0)), float(cfg.get("max_gap", 700.0)), float(cfg.get("stop_x", INF)), str(cfg.get("axis", "x")), float(cfg.get("catchup", 340.0)))
	_chase_hazard = hz

# 배웅하는 병사. MapData "fake_watchers": [Vector2]. 잔류 탈출의 정체성(§3.2): 옛 VEIL 이 그려 넣은 병사(DrawnWatcher)가
# 길가에 서서 요원을 겨눈 채 배웅한다. 판정이 없고, 쏘면 그림이 찢겼다가 다시 붙는다. 두 번 찢기면 흩어진다.
func _build_fake_watchers() -> void:
	var arr: Array = host._map_data.get("fake_watchers", [])
	if arr.is_empty() or GameState.story_mode:
		return
	for p in arr:
		var m := DrawnWatcher.new()
		m.lifetime = 99999.0
		m.position = p
		host.add_child(m)

# 아레나 방어(DefenseCore 기믹) · MapData "defense_core" = {pos, hp?, radius?, interval?}.
# dome 안 적이 와인드업(예고 게이지) 후 코어를 직접 타격, 0이면 방어 실패. 웨이브 전멸이 클리어.
# (2026-08-12 재설계: 오라 드레인 → 이산 타격. 인과 가독 + 밀어내기 유효화.)
func _build_defense_core() -> void:
	var cfg: Dictionary = host._map_data.get("defense_core", {})
	if cfg.is_empty():
		return
	var core := DefenseCore.new()
	host.add_child(core)
	core.position = cfg.get("pos", Vector2(960.0, 820.0))
	core.reset_physics_interpolation()
	core.setup(float(cfg.get("hp", 14.0)), float(cfg.get("radius", 360.0)), float(cfg.get("interval", 1.5)))
	core.breached.connect(host.death._on_core_breached)
	_defense_core = core

# 감시 스위프 빔(SweepBeam 기믹) · MapData "sweep_beam" + "cover_niches".
# 수직 스캔 빔이 통로를 주기적으로 훑고, 니치(세이프 밴드) 밖에서 빔에 덮이면 피해.
func _build_sweep_beam() -> void:
	var cfg: Dictionary = host._map_data.get("sweep_beam", {})
	if cfg.is_empty():
		return
	var niches: Array = host._map_data.get("cover_niches", [])
	var s_half: float = float(host._map_data.get("niche_half", 90.0))
	var beam := SweepBeam.new()
	beam.foot = host.GROUND_Y
	host.add_child(beam)
	beam.setup(cfg, niches, s_half)
	_sweep_beam_node = beam   # 중간 관문 beam 모드가 빔 위치를 읽는다(페이싱 §1)

var _sweep_beam_node: SweepBeam = null

var _defense_core: DefenseCore = null  # 아레나 방어 맵의 코어(있을 때만)

# 무인 화물 열차(TrainHazard) · MapData "train_hazard" 키. 벽감(cover_niches) 값을 세이프존으로 공유.
func _build_train_hazard() -> void:
	var cfg: Dictionary = host._map_data.get("train_hazard", {})
	if cfg.is_empty():
		return
	var th := TrainHazard.new()
	host.add_child(th)
	var niche_xs: Array = host._map_data.get("cover_niches", [])
	th.setup(cfg, host.GROUND_Y, host.STAGE_LENGTH, niche_xs, float(host._map_data.get("niche_half", 90.0)))

# 수위 변화(WaterLevel) · MapData "water_level" 키. 하수도 시그니처(map_identity_rework §5).
func _build_water_level() -> void:
	var cfg: Dictionary = host._map_data.get("water_level", {})
	if cfg.is_empty() or host._map_data.has("night"):
		return             # 어두운 방에서는 물이 차오르지 않는다. 경비를 피하면서 물이 빠지기까지 기다리게 하면 느려지기만 한다. 물 그림은 낮은 채로 남는다
	var wl := WaterLevel.new()
	host.add_child(wl)
	wl.setup(cfg, host._world_size.x, host._world_size.y, host.GROUND_Y)

# 탐조등(Searchlight) · MapData "searchlights" 키. 감시탑 시그니처 · 경보 = 경비 증원
# (2026-08-17 사용자 확정 ⓑ · 즉시 피해 아님). 증원은 인간 경비만(막1 계약).
var _searchlight_reinforced: int = 0
var _searchlight_guard: Node2D = null   # 앞서 온 진압 경비
var _searchlight_line_shown: bool = false

func _build_searchlights() -> void:
	for entry in host._map_data.get("searchlights", []):
		var sl := Searchlight.new()
		host.add_child(sl)
		sl.setup(entry)
		sl.alerted.connect(_on_searchlight_alert)

func _on_searchlight_alert(ppos: Vector2) -> void:
	SfxPlayer.play("siren_flash", -8.0)
	if not _searchlight_line_shown:
		_searchlight_line_shown = true
		# "감시등" = 감시탑 탐조등·순찰로 경계등의 상위 일상어(맵 공용 콜아웃).
		# 위압감 재작업(사용자 2026-08-17 "파밍용 졸개라 오히려 좋아") · 진압 경비 = 무보상 고지.
		host.subtitles.tell(VeilDialogue.banded("빛에 걸렸습니다. 경비가 더 옵니다. 잡아 봐야 나오는 것도 없으니 빛부터 피하십시오.", "빛에 걸렸네요. 경비가 더 와요. 잡아 봐야 나오는 것도 없으니까 빛부터 피하세요."), 3.8, null, {"first": true, "topic": "light_caught"})
	# 앞서 온 경비가 살아 있으면 더 보내지 않는다. 좁은 발판에서 방패 둘 사이에 끼면 빠져나갈 길이 없다.
	# 한 방에 둘까지 오고, VEIL 이 등을 이어받으면(CutLight) 하나까지만 온다.
	var most: int = 1 if host.get_tree().get_first_node_in_group("cut_light") != null else 2
	if _searchlight_reinforced >= most or (is_instance_valid(_searchlight_guard) and _searchlight_guard.get("dead") != true):
		return
	_searchlight_reinforced += 1
	# 증원 지점 · 플레이어보다 살짝 위의 넓은 발판(내려오며 압박 = 등반 저지 문법).
	var best := Vector2.ZERO
	var best_score: float = 1e12
	for entry in host._map_data.get("platforms", []):
		var d: Dictionary = entry
		var p: Vector2 = d.get("pos", Vector2.ZERO)
		if float(d.get("w", 0.0)) < 200.0:
			continue
		var score: float = absf(p.y - (ppos.y - 140.0)) + absf(p.x - ppos.x) * 0.35
		if score < best_score:
			best_score = score
			best = p
	if best == Vector2.ZERO:
		return
	var spawn_pos := Vector2(best.x, best.y - 30.0)
	var tel := StageWaves._WaveSpawnTelegraph.new()
	tel.lifetime = 0.7
	tel.position = spawn_pos
	host.add_child(tel)
	host.get_tree().create_timer(0.7, false).timeout.connect(_searchlight_do_spawn.bind(spawn_pos))

func _searchlight_do_spawn(pos: Vector2) -> void:
	if host.goal_reached or not host.is_inside_tree():
		return
	# 진압 경비 = 추격 방패병 + 무보상(점수·XP 0) · 정면 사격이 안 통하는 게 쫓아오고,
	# 잡아도 얻는 게 없어 "들키면 순손해"를 몸으로 학습(사용자 2026-08-17 위압감 재작업).
	# 막1 "인간 경비만" 계약 준수(방패병 = 인간 팔레트).
	var e := host.waves._spawn_enemy(4, pos, -1, -1, false, true)
	e.set("hunt", true)
	_searchlight_guard = e
	host._enemies_remaining += 1

# 돌풍(WindGust) · MapData "wind" 키. 옥상 시그니처 · 표류 보정형(2026-08-17 사용자 확정).
func _build_wind() -> void:
	var cfg: Dictionary = host._map_data.get("wind", {})
	if cfg.is_empty():
		return
	var wg := WindGust.new()
	host.add_child(wg)
	wg.setup(cfg, host._world_size.x, host._world_size.y)

# 감전 아크(ElectricArc) · MapData "arc_zones" 키. 변전소 시그니처(확산 4호).
func _build_arc_zones() -> void:
	for entry in host._map_data.get("arc_zones", []):
		var d: Dictionary = entry
		var arc := ElectricArc.new()
		host.add_child(arc)
		arc.setup(float(d.get("x1", 0.0)), float(d.get("x2", 100.0)), host.GROUND_Y,
			float(d.get("phase", 0.0)), int(d.get("dmg", 1)))

# 낙하 잔해(FallingDebris) · MapData "debris_zones" 키. 철거구역 시그니처(확산 5호).
# 발판 예고(2026-08-20)는 맵 platforms에서 자동 파생 · 데이터 추가 없이 모든 잔해 맵에 적용.
const LEDGE: float = 101.0                   # 뜯긴 끝의 가운데 높이(tools/bake/Devices.gd 의 LEDGE_Y 가 밑면이다)

func _build_debris_zones() -> void:
	var plats: Array = _debris_mark_platforms()
	for entry in host._map_data.get("debris_zones", []):
		var fd := FallingDebris.new()
		fd.from_y = LEDGE                    # 구간의 위에는 앞이 뜯긴 층 바닥이 구워져 있다. 덩이는 거기서 떨어져 나온다
		host.add_child(fd)
		fd.setup(entry, host.GROUND_Y, plats)

# 맵 platforms → FallingDebris 발판 예고 목록 [{x_min, x_max, y}].
func _debris_mark_platforms() -> Array:
	var out: Array = []
	for p_entry in host._map_data.get("platforms", []):
		var pd: Dictionary = p_entry
		var pp: Vector2 = pd.get("pos", Vector2.ZERO)
		var pw: float = float(pd.get("w", 0.0))
		out.append({"x_min": pp.x - pw * 0.5, "x_max": pp.x + pw * 0.5, "y": pp.y})
	return out

# 컨베이어(ConveyorBelt) · MapData "conveyors" 키. 물류 창고 시그니처(확산 6호).
func _build_conveyors() -> void:
	for entry in host._map_data.get("conveyors", []):
		var cb := ConveyorBelt.new()
		host.add_child(cb)
		cb.setup(entry, host.GROUND_Y)

# 차단 셔터(CycleShutter) · MapData "shutters" 키. 지하 주차장 시그니처(확산 7호).
func _build_shutters() -> void:
	for entry in host._map_data.get("shutters", []):
		var sh := CycleShutter.new()
		host.add_child(sh)
		sh.setup(entry, host.GROUND_Y)

# 응축수 낙수(CondensateDrip) · MapData "drips" 키. 응축기 시그니처(확산 8호 · 증기 교체).
# 착지면 = 낙수점 아래 첫 표면. 발판이 낙수점 x를 덮으면 그 발판 위에서 튀고, 발판 아래는
# 비 그늘(안전)이 된다 · 물이 발판을 뚫고 지나가지 않는다(사용자 2026-08-22 지적).
func _build_drips() -> void:
	for entry in host._map_data.get("drips", []):
		var d: Dictionary = entry
		var dx: float = float(d.get("x", 0.0))
		var src: float = float(d.get("src_y", 210.0))
		var land: float = host.GROUND_Y
		for pf in host._map_data.get("platforms", []):
			var p: Dictionary = pf
			var pos: Vector2 = p.get("pos", Vector2.ZERO)
			var half: float = float(p.get("w", 220.0)) * 0.5
			if dx >= pos.x - half and dx <= pos.x + half and pos.y > src and pos.y - FallingDebris.DECK_HALF < land:
				land = pos.y - FallingDebris.DECK_HALF
		var dp := CondensateDrip.new()
		host.add_child(dp)
		dp.setup(d, land)

# 방류 사이클(DischargeJet) · MapData "discharge_jets" 키. 펌프장 시그니처(2026-08-22) ·
# "물을 퍼내는 시설"의 기믹 실물. 수평 물줄기라 회피 = 발판 위(펌프장 거치대의 존재 이유).
func _build_discharge_jets() -> void:
	for entry in host._map_data.get("discharge_jets", []):
		var d: Dictionary = entry
		var dj := DischargeJet.new()
		host.add_child(dj)
		dj.setup(d, host.GROUND_Y)
