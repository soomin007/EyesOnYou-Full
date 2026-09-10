class_name FalseVeilBarUpdater
extends Node
# 원래 Stage.gd 내부 클래스(_FvBarUpdater) · 2026-09-11 분리.
# P3 보스 체력바 · SENTINEL 바 문법 재사용. 그림/실체는 텍스트 라벨 대신 본체의 시각 언어
# (그림 = 스캔라인 짜임 + 탄 통과 파문 / 실체 = 꽉 찬 몸 + 링)와 바 밝기로만 전달
# ("실체 없음" 라벨은 작위적 · 실플레이 반려 2026-08-13). 장 경계(70%·30%)는 눈금으로.

var fv: Node2D = null
var fill: ColorRect = null
func _process(_delta: float) -> void:
	if fv == null or not is_instance_valid(fv) or fill == null:
		return
	var ratio: float = clampf(float(fv.get("hp")) / maxf(1.0, float(fv.get("max_hp"))), 0.0, 1.0)
	fill.size.x = 400.0 * ratio
	var st: int = int(fv.get("state"))
	if st == 2:   # SOLID · 피격 가능(밝음)
		fill.color = Color(0.85, 0.55, 1.0)
	else:         # 그림/워프/소멸 · 흐림
		fill.color = Color(0.45, 0.38, 0.55)
