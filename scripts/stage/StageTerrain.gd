class_name StageTerrain
extends StageModule
# 지형: 바닥, 발판, 이동 발판, 부서지는 엄폐물, 장애물, 맵 양 끝의 벽, 가시와 발사 함정, 대피 칸.
# Stage._build_world 가 정해진 순서로 _build_ 함수를 부르고, _tick_hide_zone 은 Stage._process 가 매 프레임 부른다.
#
# - _build_platforms 가 host._map_data 를 채운다. 그보다 먼저 도는 _build_ground 에서는 맵 데이터가 아직 비어 있다.
# - 가시 하나(_build_spike)는 노드 여러 개를 Stage 에 바로 붙인다. 위장 가시와 껐다 켜는 가시는 방금 늘어난 자식을 세어
#   그 노드들을 찾으므로, _build_spike 안에서 Stage 가 아닌 곳에 노드를 붙이면 둘 다 깨진다.
# - 여기서는 부딪히는 자리만 만든다. 바닥, 발판, 벽의 겉모습은 RoomArt 가 그린다.

func _build_ground() -> void:
	var ground := StaticBody2D.new()
	ground.collision_layer = 1
	ground.collision_mask = 0
	ground.add_to_group("ground")
	host.add_child(ground)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(host.STAGE_LENGTH + 400.0, 200.0)
	col.shape = shape
	col.position = Vector2(host.STAGE_LENGTH * 0.5, host.GROUND_Y + 100.0)
	ground.add_child(col)
	_plain(Vector2(-200.0, host.GROUND_Y), Vector2(host.STAGE_LENGTH + 400.0, 300.0), Color(0.10, 0.12, 0.16))

# 그림을 맡은 방이 없는 시험 장면에서만 단색으로 자리를 보여 준다. 진짜 방의 바닥과 발판, 벽은 RoomArt 가 그린다.
func _plain(pos: Vector2, size: Vector2, col: Color) -> void:
	if host._room_art:
		return
	var r := ColorRect.new()
	r.color = col
	r.position = pos
	r.size = size
	host.add_child(r)

func _build_platforms() -> void:
	# MapData에서 platform/적/보상/함정 통합 명세를 가져온다 (docs/design/world_layout.md).
	host._map_data = MapData.get_layout(GameState.current_route_id)
	if host._map_data.is_empty():
		# 폴백 · 디버그/플레이그라운드 환경에서 route_id가 없을 때.
		_build_platforms_fallback()
		return
	for entry in host._map_data.get("platforms", []):
		var d: Dictionary = entry
		var p: Vector2 = d.get("pos", Vector2.ZERO)
		var w: float = float(d.get("w", 220.0))
		_build_platform(p.x, p.y, w)
	for d in host._map_data.get("flights", []):
		Flight.build(host, d)

# 이동 발판(MovingPlatform 기믹) · MapData "moving_platforms" 배열을 읽어 AnimatableBody2D 발판 생성.
# 각 항목 = {from, to, w, cycle, phase?}. 위에 탄 플레이어는 move_and_slide가 자동 운반.
func _build_moving_platforms() -> void:
	for entry in host._map_data.get("moving_platforms", []):
		var d: Dictionary = entry
		var mp := MovingPlatform.new()
		host.add_child(mp)
		mp.setup(
			d.get("from", Vector2.ZERO),
			d.get("to", Vector2.ZERO),
			float(d.get("w", 160.0)),
			float(d.get("cycle", 4.0)),
			float(d.get("phase", 0.0))
		)

# 부서지는 엄폐물(DestructibleCover 기믹) · MapData "destructible_covers" 배열을 읽어 생성.
# 각 항목 = {pos(바닥 접점=하단 중앙), w, h, hp, style?("car"/"container"/"barricade")}. 솔리드 + 적탄
# 피격으로 파괴(엄폐 관리 = 이 맵 정체성). container = 키 큰 적재 컨테이너(고가 저격의 사각).
func _build_destructible_covers() -> void:
	for entry in host._map_data.get("destructible_covers", []):
		var d: Dictionary = entry
		var cover := DestructibleCover.new()
		host.add_child(cover)
		cover.position = d.get("pos", Vector2.ZERO)
		cover.reset_physics_interpolation()
		cover.z_index = -1  # 배우(플레이어/적) 뒤 · 항상 플레이어가 보이게
		# 농성장은 실내라 차가 아니라 방벽을 세운다.
		cover.setup(float(d.get("w", 96.0)), float(d.get("h", 72.0)), int(d.get("hp", 3)),
			str(d.get("style", "barricade" if GameState.current_route_id == "route_holdout" else "car")))

# 솔리드 장애물(붕괴 잔해 등) · MapData "hurdles" 배열. {x, w, h}. 두 방향 솔리드(넘어야 함).
# 강제 전진 맵에서 점프/등반을 강제해 시간 손실 → 추격 벽이 따라붙게 만드는 요소.
# "floor" 를 적은 것은 딛고 다니는 바닥의 한 단이다(MapData.terrace). 겉모습은 바닥과 함께 방 그림이 그린다.
func _build_hurdles() -> void:
	for entry in host._map_data.get("hurdles", []):
		var d: Dictionary = entry
		var hx: float = float(d.get("x", 0.0))
		var hw: float = float(d.get("w", 50.0))
		var hh: float = float(d.get("h", 100.0))
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		host.add_child(body)
		var col := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(hw, hh)
		col.shape = shape
		col.position = Vector2(hx, host.GROUND_Y - hh * 0.5)
		body.add_child(col)
		if bool(d.get("floor", false)):
			_plain(Vector2(hx - hw * 0.5, host.GROUND_Y - hh), Vector2(hw, hh), Color(0.13, 0.15, 0.19))
			continue
		body.set_meta("set_back", 19.0)      # 바닥보다 덜 나와 있다(BakedRoom.brink)
		# "배경 그림 같아 안 보인다"(사용자 2026-08-17 붕괴 갱도) · 판정 상자를 꽉 채운 덩어리에 호박색 윗변을 둘러
		# 밟고 넘는 실물임을 알린다(known_issues 솔리드 가시성 규칙).
		DeviceArt.hurdle(host, Vector2(hx, host.GROUND_Y), hw, hh, -1, int(hx / 10.0))

# 머리 위를 막는 단단한 천장. MapData "ceilings" 배열의 {x0, x1, y}. 겉모습은 방 그림이 그린다.
# 굴 위의 바위에는 이것을 꼭 둔다. 없으면 높은 데서 뛰어 활강한 요원이 바위 그림 속을 날아서 굴을 건너뛴다.
func _build_ceilings() -> void:
	for entry in host._map_data.get("ceilings", []):
		var d: Dictionary = entry
		var x0: float = float(d.get("x0", 0.0))
		var size := Vector2(float(d.get("x1", 0.0)) - x0, float(d.get("y", 0.0)) + 400.0)
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		host.add_child(body)
		var col := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = size
		col.shape = shape
		col.position = Vector2(x0, -400.0) + size * 0.5
		body.add_child(col)
		_plain(Vector2(x0, -400.0), size, Color(0.06, 0.07, 0.09))

# 차폐 니치 · 빔의 세이프존(비솔리드, 자유 이동). 통로 뒷벽의 오목한 차폐 벽감 + 발밑 사각 마킹.
# 세이프 판정은 SweepBeam이 x밴드로 하고, 여기선 "여기 서면 스캔 사각"을 읽히게 하는 시각만.
func _build_cover_niches() -> void:
	var niches: Array = host._map_data.get("cover_niches", [])
	if niches.is_empty():
		return
	var s_half: float = float(host._map_data.get("niche_half", 90.0))
	# 숨기 존 등록(2026-08-22 능동 숨기) · _tick_hide_zone이 매 틱 플레이어 밴드 판정에 쓴다.
	_hide_niche_xs = niches.duplicate()
	_hide_niche_half = s_half
	for nx_raw in niches:
		var nx: float = float(nx_raw)
		# 벽을 파낸 칸과 안전등, 바닥의 파란 띠. 대사가 "파란 띠가 칠해진 대피 칸"을 가리키므로 띠는 늘 또렷해야 한다.
		DeviceArt.niche(host, Vector2(nx, host.GROUND_Y), s_half, 210.0, -8, -2)

func _build_platforms_fallback() -> void:
	# 안전한 일자형 폴백 (튜토리얼/플레이그라운드용)
	var entries: Array = [
		{"pos": Vector2(700, 510), "w": 220.0},
		{"pos": Vector2(1100, 480), "w": 220.0},
		{"pos": Vector2(1500, 440), "w": 220.0},
		{"pos": Vector2(1900, 480), "w": 220.0},
		{"pos": Vector2(2400, 510), "w": 220.0},
		{"pos": Vector2(2900, 470), "w": 220.0},
		{"pos": Vector2(3400, 440), "w": 220.0},
		{"pos": Vector2(3900, 480), "w": 220.0},
	]
	for entry in entries:
		var d: Dictionary = entry
		var p: Vector2 = d.get("pos", Vector2.ZERO)
		_build_platform(p.x, p.y, float(d.get("w", 220.0)))

func _build_hazards() -> void:
	# §4 거짓 렌더 · 위장 함정(가시를 안전한 바닥으로 렌더 강탈). 일반 spikes와 독립이라 먼저.
	_build_disguised_spikes()
	# 가시 함정 · MapData가 명시한 (x, y) 좌표에 배치. y가 없으면 GROUND_Y 폴백.
	var spikes: Array = host._map_data.get("spikes", [])
	if not spikes.is_empty():
		for entry in spikes:
			var d: Dictionary = entry
			var sx: float = float(d.get("x", 0.0))
			var sy: float = float(d.get("y", host.GROUND_Y - 6.0))
			var sw: float = float(d.get("w", 90.0))
			var sd: int = int(d.get("dmg", 1))
			_build_spike(sx, sw, sy, sd)
		return
	# 폴백 (디버그/플레이그라운드)
	# 세그먼트가 명시 차단 가능 · 지하철 방2(선로)는 자동 가시가 벽감 세이프존 옆에 깔려
	# 열차 회피 동선을 오염시킨다(2026-08-16 스크린샷 검증에서 발견).
	if bool(host._map_data.get("no_spike_fallback", false)):
		return
	if not "함정" in GameState.current_route_tags:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 137 + 11 + hash(GameState.current_route_id)
	var count: int = 2 if GameState.current_stage <= 1 else 3
	for i in count:
		var base_x: float = lerp(900.0, host.STAGE_LENGTH - 600.0, float(i + 1) / float(count + 1))
		var x: float = base_x + rng.randf_range(-80.0, 80.0)
		_build_spike(x, 90.0, host.GROUND_Y - 6.0)

# 발사 함정 · MapData 레이아웃의 "traps" 배열에서 생성. 각 항목:
#   {x, y, dir("left"/"right"/"up"/"down"), interval, phase, telegraph(선택), dmg(선택)}
func _build_traps() -> void:
	for entry in host._map_data.get("traps", []):
		var d: Dictionary = entry
		var trap := BulletTrap.new()
		trap.position = Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)))
		trap.damage = int(d.get("dmg", 1))
		trap.burst = int(d.get("burst", 3))
		host.add_child(trap)
		trap.setup(_dir_from_str(str(d.get("dir", "left"))), float(d.get("interval", 1.6)),
			float(d.get("phase", 0.0)), float(d.get("telegraph", 0.5)),
			str(d.get("mode", "periodic")), str(d.get("trigger_id", "")))
		_traps_present = true
	# 레이저 탐지선 · 가로지르면 같은 trigger_id 포탑 발동(포탑과 분리 배치).
	for entry in host._map_data.get("tripwires", []):
		var d: Dictionary = entry
		var tw := LaserTripwire.new()
		tw.position = Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)))
		host.add_child(tw)
		tw.setup(_dir_from_str(str(d.get("dir", "down"))), float(d.get("len", 240.0)),
			str(d.get("trigger_id", "")), float(d.get("cooldown", 2.2)))
		_traps_present = true
	# 증기 분출구(냉각 시설) · 바닥에서 위로 h만큼 주기 분출. phase 생략 시 x로 위상 분산(엇갈림).
	for entry in host._map_data.get("steam_vents", []):
		var sv: Dictionary = entry
		var vent := SteamVent.new()
		var vx: float = float(sv.get("x", 0.0))
		vent.position = Vector2(vx, host.GROUND_Y)
		vent.height = float(sv.get("h", 260.0))
		vent.phase = float(sv.get("phase", fmod(vx * 0.0011, 1.0)))
		host.add_child(vent)
	# (증기 분출구는 자체 텔레그래프라 _traps_present "못 잡는 함정" 경고는 불필요.)

func _dir_from_str(s: String) -> Vector2:
	match s:
		"right": return Vector2.RIGHT
		"up":    return Vector2.UP
		"down":  return Vector2.DOWN
		_:       return Vector2.LEFT

func _build_spike(center_x: float, w: float, base_y: float = -1.0, dmg: int = 1) -> void:
	# base_y는 가시 받침의 y. 가시는 base_y 위로 20px 솟음.
	# 가시는 항상 바닥/플랫폼 위에 박힌 형태로만 등장(매다는 컨셉 폐지).
	# dmg: 가시 데미지(default 1, sewers 우측 등 강조 함정은 2).
	if base_y < 0.0:
		base_y = host.GROUND_Y - 6.0
	# 가시와 받침을 메시 한 장으로 그린다. 끝 높이는 base_y - 23 으로 판정과 맞춘다.
	DeviceArt.spikes(host, Vector2(center_x, base_y - 3.0), w, dmg >= 2)
	var zone := Area2D.new()
	zone.collision_layer = 0
	zone.collision_mask = 2  # 플레이어
	# 판정 = 보이는 가시와 일치(2026-08-21 사용자 "블랙아웃이 가시 판정 때문에 끊긴다"):
	# 종전 존(w × 36 · 중심 base_y-12)은 가시 끝(base_y-23)보다 7px 위 + 가시 없는 좌우
	# 베이스 여백까지 덮었다. → 세로는 끝높이까지만(24 · 중심 base_y-10), 가로는 14px 축소.
	zone.position = Vector2(center_x, base_y - 10.0)
	zone.set_meta("damage", dmg)
	host.add_child(zone)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(maxf(w - 14.0, 20.0), 24.0)
	col.shape = shape
	zone.add_child(col)
	zone.body_entered.connect(_on_spike_touched.bind(zone))

func _on_spike_touched(body: Node, zone: Area2D) -> void:
	if body == host.player and body.has_method("take_hit"):
		var d: int = 1
		if is_instance_valid(zone):
			d = int(zone.get_meta("damage", 1))
		SfxPlayer.play("spike_hit")
		body.take_hit(d)
		# §4 위장 함정 · 밟는 순간 거짓이 드러난다(하드 페널티 + 거짓 노출).
		if is_instance_valid(zone) and zone.has_meta("disguised_ref"):
			var ds: Node = zone.get_meta("disguised_ref")
			if is_instance_valid(ds) and ds.has_method("reveal"):
				ds.call("reveal")

# §4 거짓 렌더 · 위장 함정 빌더. deceit_spikes: [{x, y?, w?, dmg?}]. 진짜 가시(시각+데미지 zone)를
# _build_spike로 만든 뒤 시각만 숨기고(DisguisedSpike), 항상 켜진 지직거림 tell + 근접/밟기 리빌.
func _build_disguised_spikes() -> void:
	var arr: Array = host.waves._deceit_slots("deceit_spikes")
	if arr.is_empty() or GameState.story_mode:
		return   # 스토리 모드는 단순화 · 거짓 렌더 제외(deceits와 동형)
	for entry in arr:
		var d: Dictionary = entry
		_spawn_disguised_spike(float(d.get("x", 0.0)), float(d.get("y", host.GROUND_Y - 6.0)),
			float(d.get("w", 120.0)), int(d.get("dmg", 2)))   # 하드 페널티 기본 dmg2(§4.1)

# 위장 함정 1개 스폰 · 맵 빌드(deceit_spikes)와 런타임 소환(14-1 P2 빙의) 공용.
# 반환 [zone(Area2D), ds(DisguisedSpike)] · 런타임 소환자는 이걸로 종료 시 해제한다.
func _spawn_disguised_spike(sx: float, sy: float, sw: float, sd: int) -> Array:
	# 진짜 가시를 만들고, _build_spike가 Stage에 붙인 자식(시각 + Area2D zone)을 캡처.
	var before: int = host.get_child_count()
	_build_spike(sx, sw, sy, sd)
	var visuals: Array = []
	var zone: Area2D = null
	for i in range(before, host.get_child_count()):
		var n: Node = host.get_child(i)
		if n is Area2D:
			zone = n
		else:
			visuals.append(n)
	# 위장 컨트롤러 · 시각 숨김 + tell + 리빌.
	var ds := DisguisedSpike.new()
	host.add_child(ds)
	ds.position = Vector2(sx, sy)   # Stage는 원점이라 position=global
	ds.reset_physics_interpolation()
	ds.setup(visuals, sw)
	# 밟는 순간 정체 노출 · zone에 컨트롤러 참조.
	if zone != null:
		zone.set_meta("disguised_ref", ds)
	return [zone, ds]

# 토글 가능한 가시 · 시각 + 콜리전을 그룹으로 묶어 한 번에 on/off.
# datacenter 측면 레버에서 메인 통로 가시를 끄는 데 사용.
# 반환된 Node2D를 _set_spike_group_active(node, false)로 끄면 모든 시각이 어두워지고
# 콜리전이 disabled 된다.
func _spawn_toggleable_spike(center_x: float, w: float, base_y: float, dmg: int = 1) -> Node2D:
	var group := Node2D.new()
	group.name = "ToggleableSpike"
	host.add_child(group)
	# 마커 위치 · 시각/zone은 절대좌표로 add_child하던 _build_spike와 다르게 group 자식으로 이전.
	var children_before: Array = host.get_children()
	_build_spike(center_x, w, base_y, dmg)
	# _build_spike가 Stage에 자식으로 붙인 노드들을 group으로 reparent.
	# 마지막 N개 (children_before 이후)가 새로 추가된 것들.
	var current: Array = host.get_children()
	var added: Array = []
	for i in range(children_before.size(), current.size()):
		added.append(current[i])
	for n in added:
		host.remove_child(n)
		group.add_child(n)
	# 그룹 자식 중 Area2D를 zone meta로 보관 (toggle 시 disabled 적용).
	for n in group.get_children():
		if n is Area2D:
			group.set_meta("zone", n)
			break
	group.set_meta("active", true)
	return group

# wait 는 그림이 움직이기 시작하기까지의 시간이다(레버에서 떠난 빛이 닿는 때). 판정은 부른 때에 곧바로 바뀐다.
func _set_spike_group_active(group: Node2D, active: bool, wait: float = 0.0) -> void:
	if group == null or not is_instance_valid(group):
		return
	group.set_meta("active", active)
	# 가시가 홈으로 들어가고 구멍 난 판만 남는다. 판이 없는 예전 그림은 어두운 회색으로 가라앉힌다.
	var tw := group.create_tween()
	tw.tween_interval(wait)
	var beds: Array = group.get_children().filter(func(c: Node) -> bool: return c.has_meta("spikes"))
	for e in beds:
		var bed: Node2D = e
		tw.tween_method(func(v: float) -> void: DeviceArt.raise(bed, v), 0.0 if active else 1.0, 1.0 if active else 0.0, 0.45)
	if beds.is_empty():
		tw.tween_property(group, "modulate", Color(1, 1, 1, 1) if active else Color(0.30, 0.30, 0.32, 0.45), 0.45)
	# 콜리전 · Area2D 자식의 CollisionShape2D를 disabled 토글.
	var zone: Area2D = group.get_meta("zone", null)
	if zone != null and is_instance_valid(zone):
		for c in zone.get_children():
			if c is CollisionShape2D:
				(c as CollisionShape2D).set_deferred("disabled", not active)

func _build_platform(x: float, y: float, w: float) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.add_to_group("platform")
	host.add_child(body)
	var col := CollisionShape2D.new()
	col.one_way_collision = true  # 위에서만 착지 가능 · 아래에서 점프 시 통과
	var shape := RectangleShape2D.new()
	shape.size = Vector2(w, 24.0)
	col.shape = shape
	col.position = Vector2(x, y)
	body.add_child(col)
	_plain(Vector2(x - w * 0.5, y - 12.0), Vector2(w, 24.0), Color(0.30, 0.34, 0.40))

func _build_wall(x: float) -> void:
	# 세로 맵에서도 벽이 월드 전체 높이를 덮도록 height를 동적으로.
	var wall_height: float = host._world_size.y + 400.0
	var body := StaticBody2D.new()
	body.collision_layer = 1
	# 맵 경계벽 · 게임 내 "실제 벽"이 아니라 월드 끝 가드. Bullet은 여기 맞아도 impact SFX 안 냄.
	body.add_to_group("boundary_wall")
	host.add_child(body)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(60.0, wall_height)
	col.shape = shape
	col.position = Vector2(x, host._world_size.y * 0.5)
	body.add_child(col)
	_plain(Vector2(x - 30.0, -200.0), Vector2(60.0, wall_height), Color(0.06, 0.07, 0.09))

var _traps_present: bool = false

# ─── 대피 칸 숨기 존(2026-08-22 사용자 안: "뒤로 숨는 공간" + 능동 입력) ───
# 칠해진 칸 x밴드 안이면 Player.hide_zone을 켠다 · ▼ 홀드로 숨기(판정·연출은 Player).
# 첫 진입 1회 티칭: 어느 칸에서든 조작을 모른 채 빔/열차를 맞는 일이 없게.
var _hide_niche_xs: Array = []
var _hide_niche_half: float = 90.0
var _hide_hint_shown: bool = false

func _tick_hide_zone() -> void:
	if _hide_niche_xs.is_empty() or host.player == null or not is_instance_valid(host.player):
		return
	var px: float = host.player.global_position.x
	var inz: bool = false
	for nx in _hide_niche_xs:
		if absf(px - float(nx)) <= _hide_niche_half:
			inz = true
			(host.player as Player).bay = Vector2(float(nx), _hide_niche_half)
			break
	host.player.set("hide_zone", inz)
	if inz and not _hide_hint_shown:
		_hide_hint_shown = true
		# EN: "You can hide in the alcoves with the blue stripe. Step inside and hold Down."
		host.subtitles.tell("파란 띠가 있는 칸에는 숨을 수 있습니다. 안에 들어가서 아래 키를 누르고 계십시오.", 3.6, null, {"first": true, "topic": "bay", "wait": 5.0})
