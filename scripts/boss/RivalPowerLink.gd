class_name RivalPowerLink
extends Node2D
# 원래 Stage.gd 내부 클래스(_P2PowerLink) · 2026-09-11 분리.
# P2 전원 배선 · 노드→바닥 덕트→벽면 런으로 포탑까지 잇는 바이올렛 라인 + 흐르는 전류 펄스.
# power_off로 소등.

# 배선 리워크(15차 판정 부속 · 2026-09-03): 종전엔 노드→포탑을 처진 대각 케이블 하나로 이어
# 케이블 끝이 포탑 발사 높이(사선)에 겹쳤다. 그 높이에서 날아온 포탑 탄 피격이 "회선에 닿아
# 맞았다"로 읽히는 오인(회선 자체는 판정 없는 시각 전용)과, 포탑이 제 회선을 관통해 쏘는
# 배치 모순의 공통 원인. 이제 노드에서 수직 강하 → 바닥 덕트 → 포탑 뒤 벽면 수직 런으로
# 둘러 사선 높이를 비운다(경유점은 호출자가 계산).
var pts: PackedVector2Array = PackedVector2Array()   # 전역 경유점 · 노드→바닥→벽→포탑 순
var _t: float = 0.0
var _off: bool = false
var _off_t: float = 0.0

func power_off() -> void:
	_off = true

func _ready() -> void:
	z_index = 1
	material = Fx.material()

func _process(delta: float) -> void:
	_t += delta
	if _off:
		_off_t += delta
		if _off_t > 0.6:
			queue_free()
			return
	queue_redraw()

func _draw() -> void:
	if pts.size() < 2:
		return
	var a: float = 0.55
	if _off:
		a *= maxf(0.0, 1.0 - _off_t / 0.6)
	var col := Color(0.72, 0.42, 1.0, a)
	var local_pts := PackedVector2Array()
	for p in pts:
		local_pts.append(to_local(p))
	draw_polyline(local_pts, Color(col.r, col.g, col.b, a * 0.30), 8.25, true)
	draw_polyline(local_pts, col, 3.25, true)
	# 모서리 정션 점 · 직선 런들이 "설치된 배선"으로 읽히게(케이블이 아니라 덕트 문법).
	for i in range(1, local_pts.size() - 1):
		Fx.shape(self, FxRecipes.K_DISC, local_pts[i], Vector2(3.5, 3.5), Color(col.r, col.g, col.b, a))
	if not _off:
		# 전류 펄스 · 노드에서 포탑 쪽으로 경유점을 따라 흐른다(전원 방향, ~240px/s).
		var total: float = 0.0
		for i in range(pts.size() - 1):
			total += pts[i].distance_to(pts[i + 1])
		if total <= 0.0:
			return
		var dist: float = fmod(_t * 240.0, total)
		for i in range(pts.size() - 1):
			var seg_len: float = pts[i].distance_to(pts[i + 1])
			if dist <= seg_len:
				var pp: Vector2 = pts[i].lerp(pts[i + 1], dist / maxf(seg_len, 0.001))
				var at: Vector2 = to_local(pp)
				Fx.shape(self, FxRecipes.K_GLOW, at, Vector2(22.0, 22.0), Color(0.72, 0.42, 1.0, 0.85))
				Fx.shape(self, FxRecipes.K_CORE, at, Vector2(4.0, 4.0), Color(0.90, 0.70, 1.0, 1.0))
				break
			dist -= seg_len
