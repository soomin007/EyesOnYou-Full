class_name TrainHazard
extends Node2D

# 폐쇄 지하철 시그니처 해저드 · 무인 화물 열차(map_identity_rework §4, 2026-08-16).
# 서사: 폐역이지만 선로는 살아 있다 · ARCTURUS가 발주한 무인 운행(MAINTENANCE ONLY 표지와 정합).
# 주기: 대기(interval) → 텔레그래프(신호등 적색 전환 + 경고음, telegraph초) → 고속 통과.
# 선로 대역(바닥 위 TRAIN_H)에 있으면 대뎀 + 진행 방향 넉백. 즉사 아님 · 반복 조우 해저드
# (사용자 확정 2026-08-16: 즉사 대신 대뎀+넉백). 대피 = 벽감(niche) 안 / 단차 위 / 타이밍 점프.
# 광과민: 점멸 없음 · 신호등은 색 전환 후 유지.
#
# 사용: MapData "train_hazard" = {interval?, telegraph?, speed?, dmg?, lights?: [x...], triggers?: [x...]}.
# 벽감은 기존 "cover_niches"/"niche_half"를 그대로 읽는다(시각 = StageTerrain._build_cover_niches).
#
# 조우 횟수 보장(2026-08-17): 주기식은 실주기 = interval + telegraph + 통과(~2.6s)라 빠른 주파
# (길이÷240)에선 조우가 계산보다 적게 나온다(known_issues "체류 시간" 규칙 · "4~5회라더니 2회").
# triggers = 플레이어가 그 x를 지나는 순간 다음 열차 예고를 즉시 시작하는 위치 트리거 ·
# 플레이 속도와 무관하게 트리거 수만큼의 조우를 보장한다. interval은 정지 시 배경 리듬용 폴백.

const TRAIN_W: float = 520.0
const TRAIN_H: float = 130.0     # 저상 화물 열차 · 이단 점프(~190px) 정점이면 넘을 수 있는 높이
const KNOCKBACK_X: float = 620.0
const KNOCKBACK_Y: float = -260.0

enum S { IDLE, TELEGRAPH, PASS }

var interval: float = 8.5
var telegraph: float = 2.2
var speed: float = 2400.0
var dmg: int = 2
var ground_y: float = 420.0
var x_min: float = -800.0        # 통과 시작/끝 x(맵 밖 여유)
var x_max: float = 6000.0
var niches: Array = []           # 세이프 벽감 x 중심들(cover_niches와 동일 값)
var niche_half: float = 90.0
var triggers: Array = []         # 조우 보장 위치 트리거 x들(오름차순) · 지나면 즉시 예고 시작

# 통과 후 최소 간격 · 위치 트리거가 연달아 걸려도 열차가 "거의 계속 지나다니는" 느낌이
# 안 나게 숨을 강제한다(사용자 2026-08-18). 조우 보장(트리거 수)은 그대로 · 리듬만 벌린다.
const MIN_GAP: float = 6.5
# 첫 열차는 신호가 이만큼 먼저 바뀐다. 방에 들어서면 VEIL 이 신호등과 대피 칸을 설명하는데, 다 읽기 전에 열차가 와서 처음 하는 사람이 치였다(2026-12-26).
const FIRST_MORE: float = 1.8
# 한 벽감으로 피한 적들이 나란히 서는 간격. 적은 자리에서 12px 안에 들면 서므로 이만큼 벌려야 양쪽에서 와도 겹치지 않는다.
const SHELTER_GAP: float = 48.0

var _trigger_idx: int = 0
var _state: int = S.IDLE
var _t: float = 0.0
var _gap_t: float = 0.0          # 직전 통과 후 남은 최소 간격
var _dir: int = 1                # 통과 방향 · 매회 교대
var _train_x: float = 0.0
var _hit_done: bool = false      # 통과당 플레이어 피해 1회
var _first: bool = true          # 이 방의 첫 열차인가
var _heard: bool = false         # 이번 열차가 다가오는 소리를 냈는가
var _hit_enemies: Dictionary = {}  # 통과당 개체별 피해 1회(instance_id)
var _lights: Array = []          # 신호등 램프 노드들

func setup(cfg: Dictionary, g_y: float, stage_len: float, niche_xs: Array, n_half: float) -> void:
	interval = float(cfg.get("interval", 8.5))
	telegraph = float(cfg.get("telegraph", 2.2))
	speed = float(cfg.get("speed", 2400.0))
	dmg = int(cfg.get("dmg", 2))
	ground_y = g_y
	x_min = -TRAIN_W - 300.0
	x_max = stage_len + TRAIN_W + 300.0
	niches = niche_xs
	niche_half = n_half
	triggers = cfg.get("triggers", [])
	add_to_group("train_hazard")  # 조회용(하니스·향후 VEIL 콜아웃 연동)
	z_index = 6                   # 플레이어 위 · 치이면 차체가 덮는 그림
	_t = interval * 0.55          # 첫 열차는 조금 이르게 · 기믹을 초반에 한 번 보여준다
	for lx in cfg.get("lights", []):
		_spawn_light(float(lx))
	if TexLook.on():
		_ready_car()              # 구운 그림을 첫 열차가 들어오는 순간에 읽으면 화면이 멈칫한다. 스테이지를 지을 때 미리 만든다

# 선로 신호등 · 평시 녹색, 텔레그래프/통과 중 적색(점멸 없이 전환 유지).
func _spawn_light(lx: float) -> void:
	if BakedDevice.here("hazard"):
		DeviceBaked.track_signal(self, Vector2(lx, ground_y), -3)
	else:
		_draw_post(lx)
	var lamp := ColorRect.new()
	lamp.color = Color(0.25, 0.85, 0.45, 0.9)
	lamp.position = Vector2(lx - 8.0, ground_y - 266.0)
	lamp.size = Vector2(16.0, 16.0)
	lamp.z_index = -3
	lamp.visible = false          # 색만 들고 있다. 렌즈와 번짐은 아래 자식이 그린다
	add_child(lamp)
	_lights.append(lamp)
	Fx.canvas(self, _draw_lamp.bind(lamp), -3).name = "SignalLight%d" % _lights.size()

func _draw_post(lx: float) -> void:
	var p := MeshPainter.new()
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.6)
	p.rect_h(lx - 3.0, ground_y - 250.0, 6.0, 84.0, Color(0.25, 0.27, 0.31), Color(0.10, 0.11, 0.13))
	p.rect_v(lx - 13.0, ground_y - 273.0, 26.0, 30.0, Color(0.15, 0.16, 0.19), Color(0.08, 0.085, 0.10))
	p.rect(lx - 13.0, ground_y - 273.0, 26.0, 2.0, Color(0.36, 0.39, 0.45))
	p.rect(lx - 16.0, ground_y - 277.0, 32.0, 4.0, Color(0.20, 0.22, 0.26))
	p.rect_v(lx - 8.0, ground_y - 172.0, 16.0, 6.0, Color(0.22, 0.24, 0.28), Color(0.11, 0.12, 0.14))
	p.commit(self, -3, "SignalPost")

# x 에서 가장 가까운 신호등의 자리(세계 좌표). VEIL 이 신호등을 두고 말할 때 실이 닿는다.
func signal_near(x: float) -> Vector2:
	var best := Vector2(-9999.0, 0.0)
	for lamp in _lights:
		var at: Vector2 = global_position + (lamp as ColorRect).position + (lamp as ColorRect).size * 0.5
		if absf(at.x - x) < absf(best.x - x):
			best = at
	return best

func _draw_lamp(ci: Node2D, lamp: ColorRect) -> void:
	var c: Color = lamp.color
	var at: Vector2 = lamp.position + lamp.size * 0.5
	Fx.shape(ci, FxRecipes.K_GLOW, at, Vector2(58.0, 58.0), Color(c.r, c.g, c.b, 0.55))
	Fx.shape(ci, FxRecipes.K_DISC, at, Vector2(7.5, 7.5), Color(c.r, c.g, c.b, 1.0))
	Fx.shape(ci, FxRecipes.K_CORE, at + Vector2(-1.5, -1.5), Vector2(4.5, 4.5), Color(c.r, c.g, c.b, 0.8))

func _set_lights_red(red: bool) -> void:
	for i in _lights.size():
		_set_light(i, red)

func _set_light(i: int, red: bool) -> void:
	(_lights[i] as ColorRect).color = Color(0.95, 0.25, 0.2, 1.0) if red else Color(0.25, 0.85, 0.45, 0.9)
	(get_node("SignalLight%d" % (i + 1)) as CanvasItem).queue_redraw()

# 꼬리가 지나간 신호등은 곧바로 초록으로 돌아온다. 열차가 맵 끝까지 다 빠져나갈 때까지 켜 두면, 언제 나가도 되는지 신호만 보고는 알 수 없다.
func _clear_lights() -> void:
	var tail: float = _train_x - TRAIN_W * 0.5 * float(_dir)
	for i in _lights.size():
		var lamp := _lights[i] as ColorRect
		if lamp.color.r > lamp.color.g and (tail - lamp.position.x - 8.0) * float(_dir) > 0.0:
			_set_light(i, false)

func _physics_process(delta: float) -> void:
	if not is_inside_tree():
		return
	_t -= delta
	_gap_t = maxf(_gap_t - delta, 0.0)
	match _state:
		S.IDLE:
			# 위치 트리거 · 통과 중 지나쳤어도 IDLE 복귀 시 조건이 남아 있어 이어서 발동(누락 없음).
			if _trigger_idx < triggers.size():
				var p: Node = get_tree().get_first_node_in_group("player")
				if p is Node2D and (p as Node2D).global_position.x >= float(triggers[_trigger_idx]):
					_trigger_idx += 1
					_t = 0.0
			# 최소 간격(_gap_t)이 남았으면 예고를 미룬다 · 트리거 연쇄여도 숨은 보장.
			if _t <= 0.0 and _gap_t <= 0.0:
				_state = S.TELEGRAPH
				_t = telegraph + (FIRST_MORE if _first else 0.0)
				_set_lights_red(true)
				_heard = false
		S.TELEGRAPH:
			if not _heard and _t <= telegraph:
				_heard = true
				_first = false
				SfxPlayer.play("train_near")
				_assign_shelters()
			if _t <= 0.0:
				_state = S.PASS
				_hit_done = false
				_hit_enemies.clear()
				_train_x = x_min if _dir > 0 else x_max
				_show_car()
				SfxPlayer.play("train_pass")
				_assign_shelters()
		S.PASS:
			_train_x += speed * float(_dir) * delta
			_check_player_hit()
			_check_enemy_hits()
			_move_car(delta)
			_clear_lights()
			if (_dir > 0 and _train_x > x_max) or (_dir < 0 and _train_x < x_min):
				_state = S.IDLE
				_t = interval
				_gap_t = MIN_GAP
				_dir = -_dir
				_set_lights_red(false)
				_clear_shelters()
				_hide_car()

func _check_player_hit() -> void:
	if _hit_done:
		return
	var p: Node = get_tree().get_first_node_in_group("player")
	if p == null or not (p is Node2D):
		return
	if bool(p.get("clear_protect")):
		return   # 세그먼트 전환/클리어 연출 중 · 피해도 넉백도 없음
	var pos: Vector2 = (p as Node2D).global_position
	# 선로 대역 밖(단차 위·공중 점프 정점)이면 세이프.
	if pos.y < ground_y - TRAIN_H:
		return
	# 벽감 세이프(2026-08-22 능동 숨기로 개정) · 벽감 밴드 안 + 숨기(▼ 홀드)여야 안 치인다.
	if bool(p.get("hiding")):
		for nx in niches:
			if absf(pos.x - float(nx)) <= niche_half:
				return
	if absf(pos.x - _train_x) > TRAIN_W * 0.5:
		return
	_hit_done = true
	if p.has_method("apply_knockback"):
		p.call("apply_knockback", Vector2(KNOCKBACK_X * float(_dir), KNOCKBACK_Y), 0.28)
	if p.has_method("take_hit"):
		p.call("take_hit", dmg, false, "열차")
	if _art != null:
		p.set("flung", _throw(pos.x, KNOCKBACK_X))

# 앞얼굴에 부딪힌 몸을 벽 쪽으로 튕겨 내는 그림. x 는 몸의 자리, pace 는 판정이 밀려나는 빠르기이다.
func _throw(x: float, pace: float) -> Flung:
	return Flung.new(_art, _train_x, x, speed, pace)

# 대피 지시(2026-08-22 "적들이 다 치여 맵이 텅 빈다") · 예고가 뜨면 선로 대역의 순찰도 가까운
# 벽감으로 피한다(여기서 일하는 경비는 신호를 안다 · 08-19 "벽감 스폰"이 순찰 이동으로 무효화되던
# 것의 동적 완성). Enemy 쪽 규칙: ROAMING/FIRING만 대피, 이미 시작한 돌진은 못 멈춤 · 그래서
# "끌어내면 대신 치워 준다"는 자동 청소가 아니라 돌진을 유도해 성립시키는 전술로 남는다.
# 한 벽감에 여럿이 모이면 지금 선 차례대로 나란히 세운다. 한 점을 함께 주면 둘이 겹쳐 하나로 보인다.
func _assign_shelters() -> void:
	if niches.is_empty():
		return
	var inside: Dictionary = {}      # 벽감 중심 x -> 그리로 피할 적들
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or not (e is Node2D):
			continue
		var en: Node2D = e as Node2D
		# 보스/더미 가드(enemy_type 없음) · _check_enemy_hits와 동형.
		if en.get("enemy_type") == null or en.get("shelter_x") == null:
			continue
		if en.get("dead"):
			continue
		if en.global_position.y < ground_y - TRAIN_H:
			continue   # 선로 대역 밖(단차 위)은 이미 안전
		var best: float = float(niches[0])
		for nx in niches:
			if absf(float(nx) - en.global_position.x) < absf(best - en.global_position.x):
				best = float(nx)
		if not inside.has(best):
			inside[best] = []
		(inside[best] as Array).append(en)
	for nx in inside:
		var group: Array = inside[nx]
		group.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.x < b.global_position.x)
		var last: float = float(group.size() - 1)
		var gap: float = minf(SHELTER_GAP, (niche_half - 16.0) * 2.0 / maxf(last, 1.0))   # 끝에 선 적도 벽감 안에 든다
		for i in group.size():
			(group[i] as Node2D).set("shelter_x", float(nx) + (float(i) - last * 0.5) * gap)
			(group[i] as Node2D).set_meta("bay", Vector2(float(nx), niche_half))

func _clear_shelters() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and e.get("shelter_x") != null:
			e.set("shelter_x", INF)

# 열차는 누구 편도 아니다(사용자 2026-08-18 "왜 적은 안 치이지") · 선로 대역의 적도 대뎀.
# 환경 내성 캐논(물·감전 = 시설 유닛 설계 내성)과 구분: 열차는 물리 충돌이라 예외 없음.
# 전술 부가: 경보 끌고 선로에 세우면 열차가 대신 정리한다.
func _check_enemy_hits() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or not (e is Node2D):
			continue
		var en: Node2D = e as Node2D
		# 일반 Enemy만 · "enemy" 그룹의 보스/더미는 속성이 없어 bool(null) 크래시(2026-08-20
		# FallingDebris에서 실측된 동형 잠복 버그). truthiness로 전환 + enemy_type 게이트.
		if en.get("enemy_type") == null:
			continue
		if en.get("dead") or en.get("harmless"):
			continue
		if _hit_enemies.has(en.get_instance_id()):
			continue
		var pos: Vector2 = en.global_position
		if pos.y < ground_y - TRAIN_H:
			continue   # 단차·공중은 세이프(플레이어와 동일 규칙)
		var in_niche: bool = false
		for nx in niches:
			if absf(pos.x - float(nx)) <= niche_half:
				in_niche = true
				break
		if in_niche:
			continue
		if absf(pos.x - _train_x) > TRAIN_W * 0.5:
			continue
		_hit_enemies[en.get_instance_id()] = true
		if en.has_method("take_damage"):
			# 환경 처치 표식 · 이 타격으로 죽으면 XP·점수 없음. 살아남으면 즉시 해제해서
			# 나중에 플레이어가 마무리한 몫까지 삼키지 않게 한다.
			en.set("env_killed", true)
			var rig: ActorRig = en.get("visual") as ActorRig
			if _art != null and rig != null:
				rig.flung = _throw(pos.x, ActorRig.FLUNG_PACE if float(en.get("hp")) <= float(dmg) else 0.0)
			en.call("take_damage", BomberBehavior.SMASH if (en as Enemy).behavior is BomberBehavior else dmg, _dir)
			if is_instance_valid(en) and not en.get("dead") and not en.get("fuse_lit"):
				en.set("env_killed", false)

# ─── 그림 ──────────────────────────────────────────────────
# 차체는 메시 한 장, 불빛과 흐르는 줄기와 바퀴 먼지는 이펙트 재질의 자식이 그린다. 판정 상자는 TRAIN_W x TRAIN_H 그대로다.
const LAMP_WARM: Color = Color(1.0, 0.92, 0.70)
const RAIL_DUST: Color = Color(0.40, 0.40, 0.43)
const HERO_Z: int = 2             # 요원을 그리는 차례(Player._ready)
var _car: Node2D = null
var _car_light: Node2D = null
var _art: TrainArt = null         # 구운 방에서 달리는 입체 열차. 그 그림이 없는 방이면 null 이고, 예전 그림의 납작한 차체를 쓴다
var _dust_left: float = 0.0

# 앞머리부터 적은 량들. 세 량의 길이가 TRAIN_W 와 같다.
func _cars() -> Array[String]:
	return ["train_head", "train_a", "train_b"]

func _ready_car() -> void:
	_art = TrainArt.make(_cars(), TRAIN_W * 0.5)
	if _art != null:
		_car = _art
		add_child(_art)
		return
	_car = Node2D.new()
	_car.name = "Car"
	_car.visible = false
	add_child(_car)
	_build_car()
	_car_light = Fx.canvas(_car, _draw_car_light)

func _show_car() -> void:
	if _car == null:
		_ready_car()
	_car.position = Vector2(_train_x, ground_y)
	_car.scale = Vector2(float(_dir), 1.0)
	_car.visible = true
	_car.reset_physics_interpolation()

func _hide_car() -> void:
	_car.visible = false
	_lift_hero(false)

# 지붕보다 높이 뛴 요원은 열차보다 앞에 그린다. 요원의 줄은 지붕의 앞 모서리와 뒤 모서리 사이에 있다.
func _lift_hero(over: bool) -> void:
	var p: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if p != null:
		var hit: Flung = p.get("flung") as Flung
		p.z_index = z_index + 1 if over and (hit.ahead(Depth.eye(self).x) if hit != null else p.global_position.y < ground_y - TRAIN_H) else HERO_Z

# 전조등은 열차가 화면에 들어오기 전부터 레일을 타고 먼저 온다. 어느 쪽에서 오는지도 이것으로 안다.
func _process(_delta: float) -> void:
	if _art == null or _state == S.IDLE:
		return
	var s: float = float(_dir)
	var half: float = get_viewport_rect().size.x * 0.5 / get_viewport().get_canvas_transform().get_scale().x
	var edge: float = Depth.eye(self).x - half * s
	var nose: float = (_art.shown() if _state == S.PASS else (x_min if _dir > 0 else x_max) - speed * maxf(_t, 0.0) * s) + TRAIN_W * 0.5 * s
	var gap: float = (edge - nose) * s
	TrainArt.glow(edge, ground_y, s, TrainArt.ahead_of(gap) if gap > 0.0 else clampf(1.0 + gap / 500.0, 0.0, 1.0))
	if gap < 0.0:
		FxLight.hold(Vector2(nose + 150.0 * s, ground_y - 60.0), TrainArt.GLARE, 1.5, 520.0, 80.0)

func _move_car(delta: float) -> void:
	_car.position.x = _train_x
	_lift_hero(true)
	if _car_light != null:
		_car_light.queue_redraw()
	# 지나간 자리에 남는 먼지와 바퀴 불티. 요원 둘레에서만 피운다.
	_dust_left -= speed * delta
	if _dust_left > 0.0:
		return
	_dust_left = 190.0
	var tail: float = _train_x - float(_dir) * TRAIN_W * 0.42
	var p: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if p != null and absf(p.global_position.x - tail) < 900.0:
		Fx.smoke_pop(get_parent(), Vector2(tail, ground_y - 14.0), 0.9, RAIL_DUST, ground_y)
		Fx.spark_shower(get_parent(), Vector2(tail, ground_y - 5.0), 0.7)

# 예전 그림의 무인 저상 화물 열차. 원점은 바닥 한가운데이고 오른쪽이 앞이다(왼쪽으로 갈 때는 노드를 뒤집는다).
func _build_car() -> void:
	var p := MeshPainter.new()
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.28)
	var half: float = TRAIN_W * 0.5
	var iron := Color(0.075, 0.080, 0.098)
	var edge := Color(0.46, 0.50, 0.58)
	# 대차와 바퀴
	p.rect_v(-half + 6.0, -30.0, TRAIN_W - 22.0, 24.0, Color(0.050, 0.052, 0.062), Color(0.026, 0.027, 0.032))
	for bx in [-206.0, -76.0, 34.0, 190.0]:
		p.rect_v(float(bx) - 38.0, -28.0, 76.0, 14.0, Color(0.13, 0.14, 0.165), iron)
		for s in [-21.0, 21.0]:
			var w := Vector2(float(bx) + float(s), -11.0)
			p.disc(w, 11.0, Color(0.045, 0.047, 0.056))
			p.ring(w, 8.0, 10.6, Color(0.27, 0.29, 0.335))
			p.disc(w, 3.4, Color(0.22, 0.24, 0.28))
	# 짐칸 둘. 골이 진 화물 상자라 세로 골의 밝기가 번갈아 바뀐다.
	_crate(p, -half + 2.0, 160.0, Color(0.150, 0.185, 0.225))
	_crate(p, -half + 174.0, 156.0, Color(0.235, 0.160, 0.125))
	p.rect(-half + 162.0, -44.0, 12.0, 12.0, iron)
	p.rect(-half + 330.0, -44.0, 12.0, 12.0, iron)
	# 앞머리(기관부). 앞이 비스듬히 깎였다.
	var x0: float = -half + 342.0
	var hull := PackedVector2Array([Vector2(x0, -122.0), Vector2(x0 + 8.0, -128.0), Vector2(192.0, -128.0), Vector2(232.0, -112.0), Vector2(half, -56.0), Vector2(half, -26.0), Vector2(x0, -26.0)])
	p.poly_v(hull, -128.0, Color(0.235, 0.260, 0.310), -26.0, Color(0.085, 0.093, 0.115), 1.0)
	p.poly_v(PackedVector2Array([Vector2(192.0, -128.0), Vector2(232.0, -112.0), Vector2(half, -56.0), Vector2(half, -26.0), Vector2(238.0, -26.0), Vector2(206.0, -106.0)]), -128.0, Color(0.33, 0.36, 0.42), -26.0, Color(0.115, 0.125, 0.15), 1.0)
	p.path(PackedVector2Array([Vector2(x0 + 8.0, -127.0), Vector2(192.0, -127.0), Vector2(232.0, -111.0), Vector2(half - 1.0, -56.0)]), 2.4, edge)
	# 앞 유리 자리의 검은 감지 창
	p.poly(PackedVector2Array([Vector2(214.0, -103.0), Vector2(229.0, -99.0), Vector2(249.0, -64.0), Vector2(236.0, -64.0)]), Color(0.020, 0.022, 0.028), 1.0)
	# 옆면 판 이음과 환기창
	for vx in [x0 + 26.0, x0 + 74.0, x0 + 118.0]:
		p.rect(float(vx), -120.0, 1.6, 90.0, Color(0.055, 0.060, 0.075))
		p.rect(float(vx) + 1.6, -120.0, 1.0, 90.0, Color(0.27, 0.30, 0.35))
	for i in 5:
		p.rect(x0 + 34.0, -74.0 + 7.0 * float(i), 32.0, 3.6, Color(0.045, 0.049, 0.060))
		p.rect(x0 + 34.0, -70.4 + 7.0 * float(i), 32.0, 1.0, Color(0.25, 0.27, 0.32))
	# 아래 받침의 주의 줄무늬
	p.rect(x0, -40.0, half - x0, 14.0, Color(0.055, 0.058, 0.070))
	var sx: float = x0 + 6.0
	while sx < half - 12.0:
		p.poly(PackedVector2Array([Vector2(sx, -27.0), Vector2(sx + 9.0, -39.0), Vector2(sx + 17.0, -39.0), Vector2(sx + 8.0, -27.0)]), Color(0.62, 0.45, 0.15), 0.8)
		sx += 20.0
	# 배장기: 바닥에 닿을 듯한 앞 삽
	p.poly_v(PackedVector2Array([Vector2(204.0, -26.0), Vector2(half, -26.0), Vector2(half, -14.0), Vector2(248.0, -3.0), Vector2(204.0, -3.0)]), -26.0, Color(0.24, 0.26, 0.30), -3.0, Color(0.07, 0.075, 0.09), 1.0)
	# 지붕의 낮은 상자
	p.rect_v(x0 + 30.0, -130.0, 60.0, 3.5, Color(0.30, 0.33, 0.38), Color(0.18, 0.20, 0.23))
	p.commit(_car, 0, "Hull")

func _crate(p: MeshPainter, x: float, w: float, col: Color) -> void:
	p.rect_v(x, -124.0, w, 86.0, col.lightened(0.10), col.darkened(0.42))
	var n: int = int(w / 13.0)
	for i in n:
		var gx: float = x + 7.0 + float(i) * ((w - 14.0) / float(n))
		p.rect_v(gx, -117.0, 4.6, 72.0, col.darkened(0.42), col.darkened(0.62))
		p.rect_v(gx + 4.6, -117.0, 1.6, 72.0, col.lightened(0.24), col.darkened(0.10))
	for cx in [x, x + w - 6.0]:
		p.rect_v(float(cx), -124.0, 6.0, 86.0, col.lightened(0.05), col.darkened(0.5))
	p.rect(x, -124.0, w, 2.4, Color(0.44, 0.48, 0.55))
	p.rect_v(x, -45.0, w, 7.0, col.darkened(0.30), col.darkened(0.60))
	p.rect_v(x - 2.0, -38.0, w + 4.0, 12.0, Color(0.15, 0.16, 0.19), Color(0.07, 0.075, 0.09))

func _draw_car_light(ci: Node2D) -> void:
	var half: float = TRAIN_W * 0.5
	# 뒤로 흐르는 줄기. 빠르기를 말해 준다.
	for i in 7:
		var y: float = -118.0 + 16.0 * float(i)
		var long: float = 190.0 + 60.0 * float((i * 5) % 4)
		var warm: bool = i == 2 or i == 5
		var c: Color = Color(1.0, 0.80, 0.44, 0.40) if warm else Color(0.52, 0.60, 0.74, 0.26)
		Fx.shape(ci, FxRecipes.K_STREAK, Vector2(-half - long + 40.0, y), Vector2(long, 2.6 if warm else 5.0), c)
	# 옆 표시등
	for wx in [-half + 82.0, -half + 252.0, -half + 440.0]:
		var at := Vector2(float(wx), -52.0)
		Fx.shape(ci, FxRecipes.K_GLOW, at, Vector2(40.0, 24.0), Color(1.0, 0.72, 0.34, 0.60))
		ci.draw_line(at - Vector2(9.0, 0.0), at + Vector2(9.0, 0.0), Color(1.0, 0.86, 0.56, 0.95), 4.0)
	# 전조등: 두 알과 앞을 비추는 번짐, 바닥에 깔린 빛
	Fx.shape(ci, FxRecipes.K_GLOW, Vector2(half + 150.0, -52.0), Vector2(270.0, 74.0), Color(LAMP_WARM.r, LAMP_WARM.g, LAMP_WARM.b, 0.42))
	Fx.shape(ci, FxRecipes.K_GLOW, Vector2(half + 170.0, -3.0), Vector2(290.0, 20.0), Color(LAMP_WARM.r, LAMP_WARM.g, LAMP_WARM.b, 0.60))
	for spot in [Vector2(half - 6.0, -47.0), Vector2(half - 28.0, -88.0)]:
		var lamp: Vector2 = spot
		Fx.shape(ci, FxRecipes.K_GLOW, lamp, Vector2(44.0, 44.0), Color(LAMP_WARM.r, LAMP_WARM.g, LAMP_WARM.b, 0.55))
		Fx.shape(ci, FxRecipes.K_CORE, lamp, Vector2(6.0, 6.0), Color(LAMP_WARM.r, LAMP_WARM.g, LAMP_WARM.b, 1.0))
