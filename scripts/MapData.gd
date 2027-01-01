class_name MapData
extends RefCounted

# 방 61개의 크기, 발판, 적이 나오는 자리, 보상, 함정을 한 가지 형식으로 적은 자료다.
# 명세: docs/design/world_layout.md
# (A2 신규(2026-06-25): 막1 parking_lot/demolition_zone/pump_station/perimeter, 막2 substation/
#  testing_grounds/relay_station/warehouse/checkpoint/condenser/gauntlet, 막3 전투 control_corridor.)
#
# 배치 자료는 계열별로 scripts/maps/Maps*.gd 에 있다(2026-12-22 분리). 이 파일에는 게임이 부르는 함수와
# 라우트 id 를 자료 함수에 잇는 _layout_raw 만 둔다. 어느 계열에 있는지는 _layout_raw 에서 찾는다.
#
# 맵을 새로 넣는 순서:
#   1) 알맞은 계열 파일에 static func _새맵() -> Dictionary 를 쓴다. 방이 여러 개면 방마다 함수를 두고
#      {"segments": [_방1(), _방2()]} 를 돌려준다.
#   2) 아래 _layout_raw 에 "route_새맵": return MapsXxx._새맵() 한 줄을 넣는다.
#   3) RouteData.ALL_ROUTES 항목, Stage 의 배경 음악 매핑(_ROUTE_TRACKS), 전용 배경을 함께 넣는다
#      (known_issues 의 라우트 추가 체크리스트와 방 체인 체크리스트).
#   4) 계열 파일을 새로 만들었으면 godot --headless --path . --import 를 한 번 돌린다. 끝으로 python tools/qa.py.
#
# 각 layout 반환 구조:
#   "world_type":   String  ("HORIZONTAL" / "VERTICAL_UP" / "VERTICAL_DOWN" / "ARENA")
#   "world_size":   Vector2
#   "player_start": Vector2
#   "goal_type":    String  ("POSITION" / "ENEMY_CLEAR" / "SEQUENCE")
#   "goal_pos":     Vector2 (goal_type == POSITION일 때만 의미)
#   "camera_mode":  String  ("HORIZONTAL" / "VERTICAL" / "FIXED")
#   "platforms":    Array of {"pos": Vector2, "w": float}
#   "hurdles":      Array of {"x": 가운데, "w": 폭, "h": 높이}. 바닥에서 솟은 두 방향으로 단단한 덩어리.
#                     아무 표시가 없으면 넘어야 하는 잔해이고, "floor": true 면 딛고 다니는 바닥의 한 단이다(아래 terrace).
#   "ceilings":     Array of {"x0", "x1", "y"}. 머리 위를 막는 단단한 천장. y 가 밑면이고 위로는 화면 밖까지 꽉 차 있다.
#   "camera_steps": true 면 화면의 아래 끝이 요원이 딛고 선 단을 따라간다(가로 맵만).
#   "enemies":      Dictionary of {kind: Array}. 한 칸은 Vector2 하나거나, 성질을 붙인 사전이다.
#                     {"pos": Vector2, "face": -1 또는 1(처음 보는 쪽), "post": true(제자리 경비. 저격수는 아예 걷지 않는다),
#                      "deaf": true(소리를 못 들음), "range": 순찰 반경, "ace": 이 자리에 조준병, 곧 경비 로봇을 세울지(정찰병만. 적지 않으면 막의 비율로 정한다),
#                      "elite": true(대형 로봇인 정예병. 막 3부터)}
#                     통과형 방은 적힌 그대로 세우고, 웨이브만 위험 배율로 불린다(StageWaves).
#   "ambushes":     Array of {"x" 또는 "y": 요원이 지나면 터지는 선, "enemies": 위와 같은 사전}. 방마다 하나까지.
#                     배치 규칙과 방마다 묻는 것은 docs/design/encounters.md, 검사는 tools/PlacementRules.gd.
#   "deceits":      Array of {"pos": Vector2, "true": 참 종류, "as": 보이는 종류}. 위장한 적. face, post, range, deaf 도 적을 수 있다.
#   "feigns":       Array of {"pos": Vector2}. 못 본 척하는 경비. 바닥처럼 보이는 가시는 "deceit_spikes" 이다.
#                     세 이름 뒤에 _alt 를 붙인 것은 완주한 횟수가 홀수인 판의 자리다(StageWaves._deceit_slots).
#   "rush":         Array of {"x": 요원이 지나면 부르는 선, "men": 줄을 타고 내려올 자리들}. 위로 오르는 방은 {"y", "at", "from", "men"}(StageRush 의 머리말).
#                     사람 하나를 {"x": …, "elite": true}나 {"x": …, "ace": true}로 적으면 대형 로봇이나 경비 로봇이 그 무리의 앞장을 선다.
#                     "gate": true 를 적은 떼는 mid_gate 의 clear 문이 함께 센다. 적지 않은 방의 떼는 MapsRush.gd 의 표에서 온다.
#   "crowd_max":    한 화면에 서 있어도 되는 적의 수. 적지 않으면 막마다의 값이다(tools/PlacementRules.gd 의 CROWD_MAX).
#   "mid_gate":     길을 막는 문 하나. {"x", "mode": "lever" | "clear" | "beam", ...}(StageMidGate 의 머리말).
#                     "power": true 이면 배전함이 전기를 돌려줄 때까지 죽어 있다. 그 배전함에는 "gate": true 를 적는다.
#   "outage":       통신 두절 구역의 등. {"lamps": 묶음마다 가운데의 x, "tubes": 묶음마다 등이 달린 x 들, "y": 등의 높이}(StageOutage).
#   "boxes":        배전함과 거기에 매인 장치들(scripts/cut/CutRoom.gd 의 머리말).
#   "rewards":      Dictionary of {"xp_orbs": Array of Vector2, "hp_pickups": Array of Vector2}
#   "spikes":       Array of {"x": float, "y": float}  (y 생략 가능)
#   "waves":        Array of wave configs (ARENA 전용, 선택)
#   "boss":         Dictionary (lab 전용 · boss 행동 명세, 선택)
#   "easter_egg":   Dictionary (ward 전용 · 잠긴 문 트리거)

const GROUND_Y_DEFAULT: float = 600.0

# 시험판이 본편의 방에 적만 새로 세울 때 채운다(scripts/aim/AimRooms.gd). 방의 자료를 받아 고친 자료를 돌려준다. 본편에서는 비어 있다.
static var dress: Callable = Callable()

# 방 체인(map_identity_rework §2) · 라우트 layout이 "segments" 배열을 가지면 한 스테이지가
# 방 여러 개로 구성된다. GameState.current_segment가 가리키는 방의 layout을 돌려주고,
# segment_index/segment_count 메타를 얹는다(Stage가 골 도달 시 다음 방 전환 판단에 사용).
# 호출처(Stage 전역 다수)는 수정 없이 현재 방 기준으로 동작한다.
static func get_layout(route_id: String) -> Dictionary:
	var data: Dictionary = _layout_raw(route_id)
	var segs: Array = data.get("segments", [])
	if segs.is_empty():
		var one: Dictionary = _rushed(route_id, 0, data)
		if not dress.is_valid():
			return one
		one = one.duplicate()
		one.merge({"segment_index": 0, "segment_count": 1})      # 시험판은 이것이 있는지를 보고 방을 세우는 쪽에 주는 자료인지 안다
		return dress.call(route_id, 0, one)
	var idx: int = clampi(GameState.current_segment, 0, segs.size() - 1)
	var seg: Dictionary = segs[idx]
	var out: Dictionary = seg.duplicate()
	out["segment_index"] = idx
	out["segment_count"] = segs.size()
	out = _rushed(route_id, idx, out)
	return dress.call(route_id, idx, out) if dress.is_valid() else out

# 경로의 seg 번째 방. 지금 어느 방에 있는지와 상관없이 읽는다.
static func room(route_id: String, seg: int) -> Dictionary:
	var data: Dictionary = _layout_raw(route_id)
	var segs: Array = data.get("segments", [])
	var here: Dictionary = _rushed(route_id, seg, data if segs.is_empty() else segs[clampi(seg, 0, segs.size() - 1)])
	return dress.call(route_id, seg, here) if dress.is_valid() else here

# 떼로 몰려오는 경비(StageRush)의 자리는 방 자료와 따로 한 표(MapsRush)에 모아 둔다. 방에 직접 적은 것이 있으면 그것을 쓴다.
static func _rushed(route_id: String, seg: int, here: Dictionary) -> Dictionary:
	var key: String = "%s:%d" % [route_id, seg]
	if here.has("rush") or not MapsRush.ROWS.has(key):
		return here
	var out: Dictionary = here.duplicate()
	out["rush"] = MapsRush.ROWS[key]
	return out

# 라우트의 방 수(체인 아니면 1) · BotRunner가 방별 주파 루프를 돌 때 사용.
static func segment_count(route_id: String) -> int:
	var segs: Array = _layout_raw(route_id).get("segments", [])
	return maxi(1, segs.size())

# ─── 바닥의 높이 ───
# 보통 방의 바닥은 ground_y 하나로 평평하다. 높낮이가 있는 방은 그 위에 단을 쌓아 바닥을 올린다.
# 바닥이 어디인지 알아야 하는 쪽(골 받침, 카메라, 자막 자리, 봇, 배치 검사, 배경)은 모두 여기에 묻는다.

# 단 하나를 적은 자료. x0 에서 x1 까지 윗면이 top 이고, 그 밑은 방의 바닥 gy 까지 꽉 차 있다. "hurdles" 에 넣는다.
static func terrace(x0: float, x1: float, top: float, gy: float) -> Dictionary:
	return {"x": (x0 + x1) * 0.5, "w": x1 - x0, "h": gy - top, "floor": true}

static func ground_y(layout: Dictionary) -> float:
	var world: Vector2 = layout.get("world_size", Vector2(4400.0, 720.0))
	return float(layout.get("ground_y", world.y - 120.0))

# 방에 쌓은 단들의 자리(왼쪽 끝, 윗면, 폭, 높이).
static func terraces(layout: Dictionary) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var gy: float = ground_y(layout)
	for entry in layout.get("hurdles", []):
		var d: Dictionary = entry
		if bool(d.get("floor", false)):
			var w: float = float(d.get("w", 0.0))
			var h: float = float(d.get("h", 0.0))
			out.append(Rect2(float(d.get("x", 0.0)) - w * 0.5, gy - h, w, h))
	return out

# 그 x 에서 딛는 바닥의 윗면. 단이 없으면 방의 바닥이다.
static func floor_top(layout: Dictionary, x: float) -> float:
	var top: float = ground_y(layout)
	for t in terraces(layout):
		if x >= t.position.x and x <= t.end.x:
			top = minf(top, t.position.y)
	return top

# ─── 적 자료 읽기 ───
# 적 한 칸의 두 형식(Vector2 하나, 성질을 붙인 사전)을 여기서만 가른다. 자료를 읽는 쪽은 아래 함수를 쓴다.

static func enemy_pos(entry: Variant) -> Vector2:
	if entry is Dictionary:
		return (entry as Dictionary).get("pos", Vector2.ZERO)
	return entry if entry is Vector2 else Vector2.ZERO

# 사전으로 적은 성질. Vector2 하나로 적은 적은 빈 사전이다.
static func enemy_traits(entry: Variant) -> Dictionary:
	return entry if entry is Dictionary else {}

# 방 하나에 나오는 적을 종류별로 센다. 처음부터 서 있는 적과 웨이브와 매복과 어두운 방의 경비와 배전함을 끊으면 내려오는 적을 모두 더한다.
static func enemy_counts(layout: Dictionary) -> Dictionary:
	var night: Dictionary = layout.get("night", {})
	var groups: Array = [layout.get("enemies", {}), {"jammer": night_jammers(night)}]
	for g in night.get("guards", []):
		groups.append({str((g as Dictionary).get("kind", "patrol")): [g]})
	for key: String in ["waves", "ambushes"]:
		for w in layout.get(key, []):
			groups.append((w as Dictionary).get("enemies", {}))
	for r in layout.get("rush", []):                  # 떼로 줄을 타고 내려오는 경비(StageRush)
		for m in (r as Dictionary).get("men", []):
			groups.append({str((m as Dictionary).get("kind", "patrol")) if m is Dictionary else "patrol": [m]})
	for b in layout.get("boxes", []):                 # 장치를 이어받은 다음 줄을 타고 내려오는 적
		for c in (b as Dictionary).get("crowd", []):
			groups.append({str((c as Array)[0]): [c]})
	var out: Dictionary = {}
	for g in groups:
		var by_kind: Dictionary = g
		for kind in by_kind:
			var arr: Array = by_kind[kind]
			if not arr.is_empty():
				out[str(kind)] = int(out.get(str(kind), 0)) + arr.size()
	return out

# 어두운 방의 방해 장치들. 하나만 적은 자료(사전)와 여럿을 적은 자료(배열)를 여기서만 가른다.
static func night_jammers(plan: Dictionary) -> Array:
	var listed: Variant = plan.get("jammer", [])
	return listed if listed is Array else [listed]

# 이 라우트에 케이블을 끊어 빼앗을 장치가 있는가(scripts/cut).
static func cabled(route_id: String) -> bool:
	var raw: Dictionary = _layout_raw(route_id)
	return (raw.get("segments", [raw]) as Array).any(func(layout: Dictionary) -> bool: return layout.has("boxes") or layout.has("hall"))

# 이 라우트에 불이 꺼진 방이 있는가(StageNight). 지도가 어두운 길임을 알려 줄 때 쓴다. 요원이 스스로 불을 끄는 방("from")은 미리 알리지 않는다.
static func is_dark(route_id: String) -> bool:
	var raw: Dictionary = _layout_raw(route_id)
	return (raw.get("segments", [raw]) as Array).any(func(layout: Dictionary) -> bool: return layout.has("night") and not (layout["night"] as Dictionary).has("from"))

# 지도에 나온 길 가운데 이 판에서 처음 만나는 불 꺼진 방. 이미 한 곳을 지나갔거나 고를 길이 하나뿐이면 없다.
static func first_dark(pool: Array, passed: Array) -> String:
	if passed.any(func(id: Variant) -> bool: return is_dark(str(id))):
		return ""
	var open: Array = pool.filter(func(r: Dictionary) -> bool: return not bool(r.get("hidden", false)) and not bool(r.get("alone", false)))
	if open.size() < 2:
		return ""
	for r in open:
		var id: String = str((r as Dictionary).get("id", ""))
		if is_dark(id):
			return id
	return ""

# 라우트 하나에 나오는 적. 방 체인이면 모든 방을 더한다. 경로 지도의 적 표시와 스킬 추천이 쓴다.
static func route_enemy_counts(route_id: String) -> Dictionary:
	var raw: Dictionary = _layout_raw(route_id)
	var out: Dictionary = {}
	for room in raw.get("segments", [raw]):
		var counts: Dictionary = enemy_counts(room)
		for kind in counts:
			out[kind] = int(out.get(kind, 0)) + int(counts[kind])
	return out

# 라우트 id 와 자료 함수를 잇는 줄. 호출할 때마다 사전을 새로 만들어 돌려주므로 받은 쪽이 고쳐 써도 된다.
static func _layout_raw(route_id: String) -> Dictionary:
	match route_id:
		# 외곽과 거리
		"route_back_alley": return MapsOutskirts._back_alley()
		"route_rooftops": return MapsOutskirts._rooftops()
		"route_watchtower": return MapsOutskirts._watchtower()
		"route_ward": return MapsOutskirts._ward()
		"route_blackout": return MapsOutskirts._blackout()
		"route_demolition_zone": return MapsOutskirts._demolition_zone()
		"route_perimeter": return MapsOutskirts._perimeter()
		# 차고와 검문
		"route_parking_lot": return MapsGarage._parking_lot()
		"route_checkpoint": return MapsGarage._checkpoint()
		"route_car_cover": return MapsGarage._car_cover()
		# 물
		"route_sewers": return MapsWater._sewers()
		"route_cooling": return MapsWater._cooling()
		"route_pump_station": return MapsWater._pump_station()
		"route_condenser": return MapsWater._condenser()
		# 전기와 통신
		"route_substation": return MapsElectrical._substation()
		"route_relay_station": return MapsElectrical._relay_station()
		# 물류
		"route_warehouse": return MapsWarehouse._warehouse()
		"route_freight_lift": return MapsWarehouse._freight_lift()
		# 시설과 데이터
		"route_datacenter": return MapsFacility._datacenter()
		"route_lab": return MapsFacility._lab()
		"route_hidden": return MapsFacility._hidden()
		"route_server_hall": return MapsFacility._server_hall()
		"route_control_corridor": return MapsFacility._control_corridor()
		# 지하철
		"route_subway": return MapsSubway._subway()
		"route_dock": return MapsSubway._dock()                   # 막 2의 마지막 장소에 이어지는 승강장. 지도에 나오지 않는다(GameState.enter_dock)
		"route_subway_old": return MapsSubway._subway_old()      # 갈림길에 나오지 않는다. 시험판이 빌려 쓰고, 막 4에서 다시 쓰려고 빼 두었다
		# 위험 시설
		"route_testing_grounds": return MapsHazard._testing_grounds()
		"route_core_recovery": return MapsHazard._core_recovery()
		"route_gauntlet": return MapsHazard._gauntlet()
		"route_collapse": return MapsHazard._collapse()
		"route_core_defense": return MapsHazard._core_defense()
		"route_scanner_sweep": return MapsHazard._scanner_sweep()
		"route_holdout": return MapsHazard._holdout()
		# 탈출
		"route_escape": return MapsEscape._escape()
		"route_escape_extract": return MapsEscape._escape_extract()
		"route_escape_destroy": return MapsEscape._escape_destroy()
		"route_escape_conceal": return MapsEscape._escape_conceal()
		"route_escape_leave": return MapsEscape._escape_leave()
		# 계측용
		"route_bot_bench": return MapsBench._bot_bench()
		"route_bot_bench_late": return MapsBench._bot_bench_late()
		# 어두운 방 시험판(scripts/night)
		"route_dark_trial": return MapsTrial._dark_trial()
		"route_dark_alley": return MapsTrial._dark_alley()
	return {}

# 보스 감사 도구(SentinelAudit)가 무대 배치를 바로 읽을 때 부르는 이름.
static func _lab() -> Dictionary:
	return MapsFacility._lab()
