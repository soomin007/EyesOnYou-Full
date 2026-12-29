class_name DroneBehavior
extends EnemyBehavior

# 공습 드론. 요원의 머리 위 옆자리에 떠 있다가, 폭탄이 준비되고 요원이 보이면 머리 위로 파고들어 떨어뜨린다.
# 요원이 서 있으면 선 자리로, 달리고 있으면 가는 쪽 앞으로 던진다. 하던 대로 있으면 맞고, 걸어 나가거나 멈추거나 대시하면 비껴간다.
# 요원이 딛고 선 바닥에서 220px 위에 뜨고, 요원이 뛰어도 따라 떠오르지 않는다. 옆으로 비껴서 두 번 뛰면 총구가 맞는다.
# 방에 처음부터 놓인 드론(Enemy.parked)은 요원이 다가올 때까지 제자리에 떠 있고, 한 번 깨면 끝까지 쫓아온다.
# 늘 떠 있어서 중력을 받지 않는다. 발판은 뚫지 않고 돌아간다(DroneWay).
# 원래 Enemy.gd 의 _tick_drone, 2026-12-22 분리.

# Drone · 머리 위 호버 후 폭탄 투하
const SPEED: float = 110.0
# hover 거리 · 요원이 딛고 선 바닥에서 220px 위. 두 번 뛴 요원의 총구(222px)와 맞는 높이라 늘리면 평지에서 못 맞힌다.
# 기존 -180은 플레이어가 플랫폼 바로 아래에 있을 때 드론이 그 플랫폼에 시각적으로 붙어 보였음.
const HOVER_OFFSET_Y: float = -220.0
const RISE_DY: float = 300.0          # 요원이 세 번 뛰어 오르는 높이(280)보다 높다. 그 안에서는 따라 떠오르지 않는다
const BOMB_INTERVAL: float = 2.5
const BOMB_X_BAND: float = 90.0
const BOMB_Y_MIN: float = 80.0
const BOMB_Y_MAX: float = 240.0
const LEAD: float = 0.8               # 폭탄이 떨어질 때까지 요원이 갈 거리의 이만큼을 앞질러 던진다. 조금 모자라 대시로는 늘 벗어난다
const LEAD_THROW_MAX: float = 220.0   # 옆으로 던지는 속도의 한계. 요원의 걸음(240)보다 느리다
const LEAD_FLY: float = 0.35          # 자리를 잡을 때도 요원이 이만큼 뒤에 있을 자리의 위로 간다(초)
# 처음 놓인 드론이 깨어나는 가로 거리. 화면 반 폭(640)보다 조금 길다. 방에 들어서자마자 쫓아오던 때는
# 뒤쪽 조우에 놓은 드론까지 모두 첫 조우에 모여서, 앞은 겹치고 뒤는 비었다.
const WAKE_DX: float = 700.0
const SPREAD: float = 60.0            # 기다리는 드론끼리 벌어지는 거리. 몸(폭 42)보다 넓어 둘이 하나로 보이지 않는다

# 엘리트 수치(elite_enemies_plan.md §2)
const ELITE_SPEED: float = 125.0
const ELITE_BOMB_INTERVAL: float = 2.8      # 2연 투하 보상으로 사이클은 완만
const ELITE_SECOND_DROP_GAP: float = 0.25
const ELITE_SECOND_DROP_SPREAD: float = 40.0  # 2발째 좌우 분산 · "그 자리 탈출"이 답

# 드론 호버 positional loop SFX · listener는 Player.AudioListener2D.
# 사용자 피드백(2026-05-16 #2): 거리 변화가 잘 안 느껴지고, 가까이 와도 별로 안 커짐.
# 원인: base가 너무 낮아 가까이서도 muted, attenuation 곡선이 완만(1.6)해 falloff 미묘.
# 조정: base 좀 올리고(가까이 잘 들리게), attenuation 가파르게(거리 변화 뚜렷), max_dist 키움(멀리서부터 미세하게 들림).
const HOVER_SOUND_PATH: String = "res://assets/sfx/enemy_drone_hover.mp3"
const HOVER_VOLUME_DB: float = -10.0       # 거리 0 기준 base
const HOVER_MAX_DIST: float = 1100.0       # 이 너머는 무음 · 화면 폭 1280의 86%
const HOVER_ATTENUATION: float = 2.0       # 클수록 가파른 falloff · 가까이 vs 멀리 차이 극적

var bomb_cd: float = 1.2  # 스폰 직후 즉시 폭격 방지
var placed: bool = false  # 기다릴 옆자리를 정했는가
var aim_x: float = 0.0    # 폭탄을 떨어뜨릴 가로 자리. 첫 발을 놓는 순간에 정하고 정예의 둘째도 같은 자리를 쓴다
var way: DroneWay = null
var _hover_audio: AudioStreamPlayer2D = null

func _init() -> void:
	id = "drone"
	base_hp = 1        # 앞으로만 쏘는 총으로 두 번 뛰어 맞히는 적이다. 맞히기가 어려우므로 일반 모드에서도 한 발에 떨어진다
	elite_hp = 3
	easy_hp = Vector2i(1, 3)
	flies = true
	trim_half_w = 26.0
	trim_top_y = -18.0
	trim_bot_y = 18.0

func build_visual() -> Node2D:
	var v := CharacterArt.build_drone(e)
	# 사용자: drone 크기 키우기 · 콜리전과 함께 시각도 1.3배 (피드백: 드론이 잘 안 맞음).
	if v != null:
		v.scale = Vector2(1.3, 1.3)
	return v

func setup() -> void:
	way = DroneWay.new(e)
	_attach_hover_sound()

# 드론 산개/각 잡기(2026-08-11) · 전 드론이 플레이어 머리 바로 위 한 점에 정직하게 뭉쳐,
# 발판을 지붕 삼아 그 밑에서 수류탄으로 농사짓는 전략이 지배적이던 문제.
# ⓐ 평시(쿨다운)엔 개체별 측면 오프셋에서 대기 · 뭉침·광역 몰살 방지.
# ⓑ 폭탄이 준비되고 시야(LoS)가 열려 있을 때만 머리 위로 파고들어 투하 · "파고들면 온다"가 읽힘.
# ⓒ 플레이어가 지붕 아래면(LoS 차단) 투하 낭비 대신 측면 대기 · 지붕은 유효 엄폐로 유지하되
#    드론이 한 점에 떠 주는 공짜 표적은 없앤다. (스토리 모드는 드론 스폰 자체가 스킵이라 무관.)
# 개체별 측면과 거리는 Enemy.hover_side, Enemy.hover_gap 에 있다(거기 둔 이유는 그 주석).
func tick(delta: float) -> void:
	var p := e.find_player()
	if e.parked and not _wakes_to(p):
		_sync_hover_volume()
		return
	if bomb_cd > 0.0:
		bomb_cd -= delta
	if p == null:
		return
	# 호버 SFX는 AudioStreamPlayer2D loop라 매 tick 별도 트리거 불필요.
	# 슬라이더 볼륨만 동기화.
	_sync_hover_volume()
	if not placed:
		_take_place()
	e.senses.track_floor(p, RISE_DY)
	var armed: bool = bomb_cd <= 0.0 and not e.harmless and _sees(p)
	if armed and _is_over(p) and e.on_screen():
		e.velocity = Vector2.ZERO
		aim_x = p.global_position.x + _pace(p) * _fall_time(p) * LEAD
		_drop_bomb()
		# 엘리트 · 2연 투하(2발째 좌우 분산): "그 자리 탈출"이 답이 되게(§2). 둘째가 요원을 다시 겨누면 빨리 비킨 사람만 맞는다.
		if e.elite:
			e.get_tree().create_timer(ELITE_SECOND_DROP_GAP, false).timeout.connect(_drop_second_bomb)
		bomb_cd = ELITE_BOMB_INTERVAL if e.elite else BOMB_INTERVAL
	else:
		# 목표 · 투하 준비 + 시야 열림: 머리 위 / 그 외: 개체별 측면 오프셋 대기.
		var side: float = _pace(p) * LEAD_FLY if armed else e.hover_side * e.hover_gap
		var goal := Vector2(p.global_position.x + side, e.senses.player_floor + HOVER_OFFSET_Y)
		if armed and _at_roof_edge(goal.x, p, delta):
			goal.x = e.global_position.x
		_fly_to(way.perch(goal), p)
	e.move_and_slide()

# 몸으로는 때리지 않는다. 옆에서 뛰어올라 맞히는 것이 답인데, 그 사이에 머리 위로 파고들다 부딪히면 예고 없이 맞는 셈이다.
func can_touch() -> bool:
	return false

# 맞으면 거리에 상관없이 깨어난다.
func on_damaged() -> void:
	e.parked = false

# 처음 놓인 드론이 이제 깨어나는가. 닫힌 중간 관문 너머의 요원에게는 깨지 않는다. 깨 봐야 문에 붙어 기다리기만 한다.
func _wakes_to(p: Node2D) -> bool:
	if p == null:
		return false
	var at: float = e.global_position.x
	e.flip_visual(p.global_position.x < at)
	if absf(p.global_position.x - at) <= WAKE_DX and not EnemySenses.gate_between(e, p.global_position.x, at):
		e.parked = false
	return not e.parked

# 깨어난 순간 한 번, 먼저 깬 드론과 겹치지 않는 옆자리를 고른다. 찼으면 반대쪽을 보고, 거기도 찼으면 바깥으로 한 칸 나간다.
func _take_place() -> void:
	placed = true
	while not _is_free(e.hover_side):
		if _is_free(-e.hover_side):
			e.hover_side = -e.hover_side
			return
		e.hover_gap += SPREAD

func _is_free(side: float) -> bool:
	for node in e.get_tree().get_nodes_in_group("enemy"):
		var o := node as Enemy
		if o == null or o == e or o.dead or o.hover_side != side or absf(o.hover_gap - e.hover_gap) >= SPREAD:
			continue
		var other := o.behavior as DroneBehavior
		if other != null and other.placed:
			return false
	return true

func _fly_to(target: Vector2, p: Node2D) -> void:
	var to: Vector2 = way.toward(target) - e.global_position
	if (target - e.global_position).length() > 6.0 and to.length() > 1.0:
		e.velocity = to.normalized() * (ELITE_SPEED if e.elite else SPEED)
		e.flip_visual(p.global_position.x < e.global_position.x)
	else:
		e.velocity = Vector2.ZERO

# 떨어뜨리면 맞을 자리인가. 요원 바로 위의 좁은 띠이고, 너무 높거나 낮으면 아니다.
func _is_over(p: Node2D) -> bool:
	var dx: float = abs(p.global_position.x - e.global_position.x)
	var dy_above: float = p.global_position.y - e.global_position.y  # 양수면 드론이 위
	return dx <= BOMB_X_BAND and dy_above >= BOMB_Y_MIN and dy_above <= BOMB_Y_MAX

# 드론→플레이어 시야 · 사이에 지형(layer 1: 바닥/발판)이 있으면 폭탄이 지붕에 낭비된다.
func _sees(p: Node2D, ahead: float = 0.0) -> bool:
	return LightsOut.reveals(e.global_position, p.global_position) and e.is_clear(e.global_position + Vector2(ahead, 0.0), p.global_position + Vector2(0.0, -20.0))

# 한 걸음만 더 파고들면 지붕에 가려서 옆자리로 되돌아 나와야 하는가. 그 걸음을 떼면 들어갔다 나오기를 매 틱 되풀이해 몸이 떨린다.
func _at_roof_edge(goal_x: float, p: Node2D, delta: float) -> bool:
	var way: float = signf(goal_x - e.global_position.x)
	var back: float = p.global_position.x + e.hover_side * e.hover_gap - e.global_position.x
	return way * back < 0.0 and not _sees(p, way * (ELITE_SPEED if e.elite else SPEED) * delta)

func _drop_bomb(offset_x: float = 0.0) -> void:
	SfxPlayer.play_at("enemy_drone_drop", e.global_position)
	var b := Bomb.new()
	b.global_position = e.global_position + Vector2(offset_x, 8)
	b.velocity.x = _throw_speed()
	e.get_parent().add_child(b)

# 요원이 지금 좌우로 가고 있는 속도. 대시처럼 짧게 빠른 순간은 걸음 속도까지만 친다.
func _pace(p: Node2D) -> float:
	var v: Variant = p.get("velocity")
	return clampf((v as Vector2).x, -240.0, 240.0) if v is Vector2 else 0.0

# 지금 놓은 폭탄이 요원의 몸에 닿을 때까지 걸리는 시간.
func _fall_time(p: Node2D) -> float:
	return sqrt(2.0 * maxf(p.global_position.y - e.global_position.y - 20.0, 40.0) / Bomb.GRAVITY)

# 겨눈 자리에 떨어지게 던지는 속도. 바로 밑으로 떨어뜨리던 때는 가로 90px 옆에서 놓은 폭탄이 반경(70) 밖에서 터져,
# 드론 밑에 가만히 서 있는 것이 가장 안전했다.
func _throw_speed() -> float:
	var p := e.find_player()
	if p == null:
		return 0.0
	return clampf((aim_x - e.global_position.x) / _fall_time(p), -LEAD_THROW_MAX, LEAD_THROW_MAX)

# 짧은 지연 뒤에 불린다. 그 사이 격추됐거나 트리에서 빠졌으면 떨어뜨리지 않는다(콜백 안전 가드, known_issues).
func _drop_second_bomb() -> void:
	if not is_instance_valid(e) or e.dead or not e.is_inside_tree():
		return
	_drop_bomb(randf_range(-ELITE_SECOND_DROP_SPREAD, ELITE_SECOND_DROP_SPREAD))

# ─── 호버 소리 ───

# 드론 spawn 시 한 번만 호출 · AudioStreamPlayer2D를 자식으로 부착하고 loop 재생 시작.
# 노드가 free될 때 자식 audio도 함께 정리되므로 별도 cleanup 불필요.
func _attach_hover_sound() -> void:
	if not ResourceLoader.exists(HOVER_SOUND_PATH):
		return
	var stream: AudioStream = load(HOVER_SOUND_PATH) as AudioStream
	if stream == null:
		return
	# SfxPlayer는 단발 SFX라 loop=false로 강제하지만, 호버는 loop가 정체성.
	# duplicate() 안 하면 다른 드론들과 stream 인스턴스 공유 · Godot에서는 same stream이
	# 동시 재생되어도 문제 없지만 loop 플래그 변경이 공유될 수 있어 안전하게 복제.
	stream = stream.duplicate()
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	_hover_audio = AudioStreamPlayer2D.new()
	_hover_audio.stream = stream
	_hover_audio.bus = "Master"
	_hover_audio.max_distance = HOVER_MAX_DIST
	_hover_audio.attenuation = HOVER_ATTENUATION
	_hover_audio.autoplay = true
	e.add_child(_hover_audio)
	_sync_hover_volume()

func _sync_hover_volume() -> void:
	if _hover_audio == null:
		return
	# 슬라이더 0이면 -80dB로 완전 무음. 그 외엔 HOVER_VOLUME_DB + linear_to_db(slider).
	var v: float = clampf(GameState.sfx_volume, 0.0, 1.0)
	if v <= 0.001:
		_hover_audio.volume_db = -80.0
	else:
		_hover_audio.volume_db = HOVER_VOLUME_DB + linear_to_db(v)
