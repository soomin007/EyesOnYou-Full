extends Node

# 점프 도달 스윕(2026-08-25 사용자 "점프 최대 높이로만 아슬아슬하게 닿는 발판 완화").
# 전 라우트 × 전 방의 발판마다 "아래에서 올라올 최단 상승폭"을 계산해, 2단 점프 이론
# 최대(≈192px = 1단 104 + 2단 88)에 아슬아슬하게 걸리는 구간을 전수 보고한다.
# 실행: godot --headless --path . tools/jump_reach_sweep.tscn
#  - [TIGHT] 176~192px: 프레임 완벽에 가까운 입력만 닿는 구간(완화 대상)
#  - [OVER]  192px 초과: 맨 점프 불가(글라이드 T2/이동 발판/의도 확인 후 판단)
# 후보 판정: 아래 발판/지면의 x구간을 ±150px 넓혀 대상 x구간과 겹치면 도약 후보로 본다.

const APEX_DOUBLE: float = 192.0
const TIGHT_FROM: float = 176.0
const H_REACH: float = 150.0
const TRIALS: Array[String] = ["route_wiring", "route_subway_old"]      # 시험판이 쓰는 방. 본편의 길 목록에는 없다

func _ready() -> void:
	GameState.persist_blocked = true
	await get_tree().process_frame
	var tight: int = 0
	var over: int = 0
	var ids: Array[String] = TRIALS.duplicate()
	for r in RouteData.every_place():
		ids.append(str((r as Dictionary).get("id", "")))
	for rid in ids:
		for seg in MapData.segment_count(rid):
			GameState.current_segment = seg
			var layout: Dictionary = MapData.get_layout(rid)
			var plats: Array = layout.get("platforms", [])
			var ground_y: float = float(layout.get("ground_y", MapData.GROUND_Y_DEFAULT))
			var steps: Array[Rect2] = MapData.terraces(layout)
			var climbs: Dictionary = _check_steps(steps, ground_y, rid, seg)
			tight += int(climbs["tight"])
			over += int(climbs["over"])
			for i in plats.size():
				var p: Dictionary = plats[i]
				var pos: Vector2 = p.get("pos", Vector2.ZERO)
				var w: float = float(p.get("w", 100.0))
				var t_min: float = pos.x - w * 0.5 - H_REACH
				var t_max: float = pos.x + w * 0.5 + H_REACH
				# 지면에서의 상승폭이 기본 후보. 바닥에 단이 있으면 닿는 거리 안의 단 가운데 가장 높은 것에서 오른다.
				var best: float = ground_y - pos.y
				var best_from: String = "지면(y%.0f)" % ground_y
				for s in steps:
					if s.position.y > pos.y and s.end.x >= t_min and s.position.x <= t_max and s.position.y - pos.y < best:
						best = s.position.y - pos.y
						best_from = "단(y%.0f)" % s.position.y
				for j in plats.size():
					if j == i:
						continue
					var q: Dictionary = plats[j]
					var qpos: Vector2 = q.get("pos", Vector2.ZERO)
					if qpos.y <= pos.y:
						continue
					var qw: float = float(q.get("w", 100.0))
					if qpos.x + qw * 0.5 < t_min or qpos.x - qw * 0.5 > t_max:
						continue
					var climb: float = qpos.y - pos.y
					if climb < best:
						best = climb
						best_from = "발판(%.0f,%.0f)" % [qpos.x, qpos.y]
				if best > APEX_DOUBLE:
					over += 1
					print("[OVER]  %s seg%d 발판(%.0f,%.0f w%.0f) 최단 상승 %.0fpx ← %s" %
						[rid, seg, pos.x, pos.y, w, best, best_from])
				elif best > TIGHT_FROM:
					tight += 1
					print("[TIGHT] %s seg%d 발판(%.0f,%.0f w%.0f) 최단 상승 %.0fpx ← %s" %
						[rid, seg, pos.x, pos.y, w, best, best_from])
	print("[JUMP-SWEEP] tight=%d over=%d" % [tight, over])
	get_tree().quit(0)

# 단과 단 사이의 턱. 오른쪽으로 가는 길에 뛰어올라야 하는 것만 본다. 내려가는 턱은 뛰어내리면 된다.
func _check_steps(steps: Array[Rect2], ground_y: float, rid: String, seg: int) -> Dictionary:
	var found: Dictionary = {"tight": 0, "over": 0}
	for s in steps:
		var from: float = ground_y
		for o in steps:
			if o != s and absf(o.end.x - s.position.x) < 1.0:
				from = o.position.y
		var climb: float = from - s.position.y
		if s.position.x <= 0.0 or climb <= TIGHT_FROM:
			continue
		found["over" if climb > APEX_DOUBLE else "tight"] += 1
		print("[%s] %s seg%d 단(%.0f~%.0f, 윗면 %.0f) 턱 %.0fpx" % ["OVER" if climb > APEX_DOUBLE else "TIGHT", rid, seg, s.position.x, s.end.x, s.position.y, climb])
	return found
