class_name RivalNodeBarUpdater
extends Node
# 원래 Stage.gd 내부 클래스(_RivalNodeBarUpdater) · 2026-09-11 분리.
# P1·P2 페이즈 목표 바 · rival_node(재밍 기둥/제어 노드) 합산 HP를 상단 보스 바 문법으로.
# 이름 라벨은 "?"(화자 불명 문법 공유). 페이즈가 넘어가면 바가 다시 차오른다(보스 페이즈 문법).

var host: Node = null
var fill: ColorRect = null
func _process(_delta: float) -> void:
	if host == null or fill == null or not is_instance_valid(host):
		return
	var tree := get_tree()
	if tree == null:
		return
	var phase: int = int(host.get("_rival_phase"))
	# 노드 HP가 레벨 스케일이라 바 최대치도 호스트 값에서 읽는다(하드코딩 시 바가 안 참).
	var per_node: int = int(host.get("_rival_node_hp_p1")) if phase == 0 else int(host.get("_rival_node_hp_p2"))
	var max_hp: float = 2.0 * float(per_node)
	var total: float = 0.0
	for e in tree.get_nodes_in_group("enemy"):
		var n := e as Node
		if n.has_meta("rival_node") and is_instance_valid(n) \
				and not n.is_queued_for_deletion() and not bool(n.get("dead")):
			total += maxf(0.0, float(n.get("hp")))
	fill.size.x = 400.0 * clampf(total / max_hp, 0.0, 1.0)
