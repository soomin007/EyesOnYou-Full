class_name EscapeBackdrop
extends BackdropKit
# 탈출 계열 배경: 터널에서 도시로 이어지는 공통 뼈대, 처리 방식 네 가지의 색조, 붕괴 회랑(승강 샤프트와 정비 복도).
# 도시의 원근 이동과 터널을 나온 뒤의 음악 감쇠는 매 프레임 _tick_escape_transition 이 한다.

const MAPS: Dictionary = {
	# 방의 ambience 키
	"collapse_shaft": ["_ambience_collapse_shaft"],
	"collapse_mezz": ["_ambience_collapse_mezz"],
	# 라우트 id
	"route_escape": ["_ambience_escape"],
	"route_escape_extract": ["_ambience_escape"],
	"route_escape_destroy": ["_ambience_escape"],
	"route_escape_conceal": ["_ambience_escape"],
	"route_escape_leave": ["_ambience_escape"],
}
# 배경을 다 그린 뒤에 얹는 처리 방식별 색조. 적지 않은 키에는 얹지 않는다.
const TONES: Dictionary = {
	"collapse_shaft": ["_escape_tone_destroy"],
	"collapse_mezz": ["_escape_tone_destroy"],
	"route_escape_extract": ["_escape_tone_extract"],
	"route_escape_destroy": ["_escape_tone_destroy"],
	"route_escape_conceal": ["_escape_tone_conceal"],
	"route_escape_leave": ["_escape_tone_leave"],
}

func build(key: String) -> bool:
	if not _draw_from(MAPS, key):
		return false
	_draw_from(TONES, key)
	return true

func tick(delta: float) -> void:
	_tick_escape_transition(delta)

# route_escape · 카메라 진행률 따라 터널 → 도시 야경으로 cross-fade.
# 도시 야경은 3개 parallax sub-layer(far/mid/near)로 나뉨 · 거리감 표현용.
var _escape_tunnel_group: Node = null
var _escape_city_group: Node = null
var _escape_city_far: Node2D = null
var _escape_city_mid: Node2D = null
var _escape_city_near: Node2D = null

# ─── 붕괴 회랑 방1 · 격리 구획 승강 샤프트(VERTICAL_UP) 시그니처 배경 ───────────
# 지하 격리 구획에서 지상으로 오르는 콘크리트 샤프트: 양쪽 벽 + 이음매 + 배관 + 비상등(느린 맥동)
# + 아래쪽 소각 열기. 차오르는 붕괴 자체는 ChaseHazard(y_up)가 그린다.
func _ambience_collapse_shaft() -> void:
	var h: float = host._world_size.y
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 613 + 3
	var back := ColorRect.new()
	back.color = Color(0.085, 0.09, 0.11)
	back.position = Vector2(-200.0, -300.0)
	back.size = Vector2(1680.0, h + 600.0)
	back.z_index = -18
	host.add_child(back)
	for wx in [0.0, 1210.0]:
		var wall := ColorRect.new()
		wall.color = Color(0.14, 0.15, 0.17)
		wall.position = Vector2(float(wx), -300.0)
		wall.size = Vector2(70.0, h + 600.0)
		wall.z_index = -14
		host.add_child(wall)
	# 벽 이음매(수평 띠) · 층위감. 아래로 갈수록 그을음 톤.
	var sy: float = 240.0
	while sy < h:
		var seam := ColorRect.new()
		var soot: float = clampf((sy / h) * 0.05, 0.0, 0.05)
		seam.color = Color(0.06 + soot, 0.06, 0.07)
		seam.position = Vector2(0.0, sy)
		seam.size = Vector2(1280.0, 4.0)
		seam.z_index = -13
		host.add_child(seam)
		sy += 320.0
	for px in [110.0, 1170.0]:
		var pipe := ColorRect.new()
		pipe.color = Color(0.20, 0.21, 0.24)
		pipe.position = Vector2(float(px), -300.0)
		pipe.size = Vector2(8.0, h + 600.0)
		pipe.z_index = -12
		host.add_child(pipe)
	# 벽 균열 · 아래쪽일수록 잦다(붕괴가 아래에서 온다).
	var cy: float = h * 0.35
	while cy < h - 100.0:
		var crack := Line2D.new()
		crack.width = 2.0
		crack.default_color = Color(0.05, 0.05, 0.06, 0.7)
		var pts := PackedVector2Array()
		var cx: float = rng.randf_range(120.0, 1120.0)
		var yy: float = cy
		for i in 4:
			pts.append(Vector2(cx, yy))
			cx += rng.randf_range(-60.0, 60.0)
			yy += rng.randf_range(30.0, 70.0)
		crack.points = pts
		crack.z_index = -11
		host.add_child(crack)
		cy += rng.randf_range(240.0, 420.0)
	# 비상등 · 좌우 교대, 느린 맥동(광과민: 점멸 아님, 0.9~1.4s 왕복).
	var ly: float = 500.0
	var side: int = 0
	while ly < h - 200.0:
		var lamp := ColorRect.new()
		lamp.color = Color(0.9, 0.3, 0.2, 0.9)
		lamp.position = Vector2(84.0 if side % 2 == 0 else 1172.0, ly)
		lamp.size = Vector2(24.0, 10.0)
		lamp.z_index = -10
		host.add_child(lamp)
		var glow := ColorRect.new()
		glow.color = Color(0.9, 0.3, 0.2, 0.10)
		glow.position = lamp.position + Vector2(-60.0, -46.0)
		glow.size = Vector2(144.0, 102.0)
		glow.z_index = -10
		host.add_child(glow)
		var tl := glow.create_tween()
		tl.set_loops()
		tl.tween_property(glow, "modulate:a", 0.45, rng.randf_range(0.9, 1.4))
		tl.tween_property(glow, "modulate:a", 1.0, rng.randf_range(0.9, 1.4))
		ly += 520.0
		side += 1
	# 하부 소각 열기 · 샤프트 바닥 쪽에 잦아드는 주황 캐스트(정적, 붕괴 edge와 별개).
	var heat := ColorRect.new()
	heat.color = Color(0.55, 0.25, 0.12, 0.10)
	heat.position = Vector2(0.0, h - 700.0)
	heat.size = Vector2(1280.0, 700.0)
	heat.z_index = -9
	host.add_child(heat)
	_add_lore_label(Vector2(200.0, h - 260.0), "격리 구획 승강로 · B7", Color(0.9, 0.4, 0.25, 0.55), 15)
	_add_lore_label(Vector2(430.0, 400.0), "지상 방면 ↑", Color(0.55, 0.85, 0.95, 0.5), 15)

# ─── 붕괴 회랑 방2 · 중층 정비 복도(HORIZONTAL) 시그니처 배경 ───────────
# 구조가 "무너지는 중": 기울어진 천장 패널 + 늘어진 케이블 + 균열 + 분진 + 비상등.
# 갱도(_ambience_collapse)와 같은 붕괴 문법이되 갱목·낙석 대신 시설 내장재.
func _ambience_collapse_mezz() -> void:
	var w: float = host.STAGE_LENGTH
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 677 + 9
	# 기울어진 천장 패널 · 한쪽 고정이 풀려 매달린 내장재.
	var px2: float = 350.0
	while px2 < w:
		var panel := ColorRect.new()
		panel.color = Color(0.17, 0.17, 0.19)
		panel.position = Vector2(px2, -40.0)
		panel.size = Vector2(rng.randf_range(120.0, 200.0), 16.0)
		panel.rotation = rng.randf_range(0.10, 0.28) * (1.0 if rng.randf() < 0.5 else -1.0)
		panel.z_index = -11
		host.add_child(panel)
		px2 += rng.randf_range(420.0, 700.0)
	# 늘어진 케이블 · 천장에서 처진 호.
	var kx: float = 250.0
	while kx < w:
		var cable := Line2D.new()
		cable.width = 2.0
		cable.default_color = Color(0.08, 0.08, 0.10, 0.85)
		var pts := PackedVector2Array()
		var span: float = rng.randf_range(120.0, 220.0)
		var sag: float = rng.randf_range(50.0, 110.0)
		for i in 7:
			var t: float = float(i) / 6.0
			pts.append(Vector2(kx + span * t, -60.0 + sag * sin(t * PI)))
		cable.points = pts
		cable.z_index = -10
		host.add_child(cable)
		kx += rng.randf_range(380.0, 640.0)
	# 벽 균열 + 분진(갱도 문법 재사용, 밀도 낮게).
	var cx2: float = 300.0
	while cx2 < w:
		var crack := Line2D.new()
		crack.width = 2.0
		crack.default_color = Color(0.05, 0.05, 0.06, 0.7)
		var pts2 := PackedVector2Array()
		var ccx: float = cx2
		var yy: float = rng.randf_range(-140.0, host.GROUND_Y - 160.0)
		for i in 5:
			pts2.append(Vector2(ccx, yy))
			ccx += rng.randf_range(20.0, 50.0)
			yy += rng.randf_range(-40.0, 60.0)
		crack.points = pts2
		crack.z_index = -13
		host.add_child(crack)
		cx2 += rng.randf_range(340.0, 560.0)
	for i in 6:
		var deb := ColorRect.new()
		deb.color = Color(0.20, 0.18, 0.16, 0.8)
		deb.position = Vector2(rng.randf_range(0.0, w), rng.randf_range(-200.0, 0.0))
		var ds: float = rng.randf_range(3.0, 6.0)
		deb.size = Vector2(ds, ds)
		deb.z_index = -5
		host.add_child(deb)
		var td := deb.create_tween()
		td.set_loops()
		td.tween_property(deb, "position:y", host.GROUND_Y, rng.randf_range(1.6, 3.2))
		td.tween_property(deb, "position:y", rng.randf_range(-200.0, -60.0), 0.0)
	var dust := ColorRect.new()
	dust.color = Color(0.30, 0.26, 0.22, 0.07)
	dust.position = Vector2(-200.0, -100.0)
	dust.size = Vector2(w + 400.0, 240.0)
	dust.z_index = -6
	host.add_child(dust)
	# 비상등 · 느린 맥동 2기. (알파 0.30은 실내 배경 위에서 빨간 기둥으로 읽혀 축소.)
	for lx2 in [700.0, 1700.0]:
		var light := ColorRect.new()
		light.color = Color(0.9, 0.25, 0.2, 0.16)
		light.position = Vector2(float(lx2) - 40.0, -100.0)
		light.size = Vector2(80.0, 640.0)
		light.z_index = -7
		host.add_child(light)
		var tl2 := light.create_tween()
		tl2.set_loops()
		tl2.tween_property(light, "modulate:a", 0.4, rng.randf_range(0.9, 1.3))
		tl2.tween_property(light, "modulate:a", 1.0, rng.randf_range(0.9, 1.3))
	_add_lore_label(Vector2(340.0, -20.0), "중층 정비 통로 · B2", Color(0.9, 0.4, 0.25, 0.55), 15)
	_add_lore_label(Vector2(float(int(w) - 560), -20.0), "지상 출구 →", Color(0.55, 0.85, 0.95, 0.5), 15)

# ─── 처리별 탈출 톤 오버레이(replay_support_plan §3.2) · _ambience_escape() 공통 뼈대 위에
# 처리별 색을 얹는다. 캐스트는 CanvasModulate 대신 MUL 블렌드 풀스크린(막5 라이벌 틴트
# CanvasModulate와의 중복 충돌 회피). 광과민 기준: 넓은 발광의 맥동은 얕고(±5%p) 느리게(1Hz 미만).

func _escape_cast(color: Color) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 8   # 월드 위, HUD(20+) 아래
	host.add_child(layer)
	var rect := ColorRect.new()
	rect.color = color
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	rect.material = mat
	layer.add_child(rect)

# 반출 = 총력 저지: 붉은 경보 캐스트 + 터널 벽면 경광 글로우(느린 호흡, 스트로브 아님).
# 글로우는 벽이 실제로 있는 터널 구간(x < _TUNNEL_END_X) 안에만 · 터널 밖까지 두면 벽 없는
# 야경 하늘에 민짜 빨간 원이 떠 "저게 뭐냐"가 된다(2026-08-15 사용자 보고). 야외 구간의
# 경보 톤은 _escape_cast(붉은 캐스트)가 담당.
func _escape_tone_extract() -> void:
	_escape_cast(Color(1.0, 0.86, 0.84))
	for x in [500.0, 1000.0, 1450.0]:
		var lamp := _AlarmGlow.new()
		lamp.position = Vector2(float(x), 120.0)
		host.add_child(lamp)

class _AlarmGlow extends Node2D:
	var _t: float = randf() * TAU
	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
	func _draw() -> void:
		# 민짜 원 대신 동심원 감쇠 · 벽에 번지는 광원으로 읽히게(하드 엣지 제거).
		var a: float = 0.10 + 0.04 * sin(_t * 2.4)   # 약 0.38Hz 왕복 · 저대비 완만
		for i in 4:
			var r: float = 150.0 - 34.0 * float(i)
			draw_circle(Vector2.ZERO, r, Color(0.95, 0.26, 0.21, a * (0.35 + 0.28 * float(i))))

# 파기 = 붕괴: 주황빛 재 캐스트 + 떨어지는 분진.
func _escape_tone_destroy() -> void:
	_escape_cast(Color(1.0, 0.90, 0.80))
	host.add_child(_AshFall.new())

class _AshFall extends Node2D:
	var _parts: Array = []
	func _ready() -> void:
		z_index = 5
		for i in 26:
			_parts.append({"x": randf() * 3800.0, "y": randf() * 720.0,
				"vy": 30.0 + randf() * 50.0, "r": 1.5 + randf() * 2.0})
	func _process(delta: float) -> void:
		for p in _parts:
			var d: Dictionary = p
			d["y"] = float(d["y"]) + float(d["vy"]) * delta
			if float(d["y"]) > 720.0:
				d["y"] = -10.0
				d["x"] = randf() * 3800.0
		queue_redraw()
	func _draw() -> void:
		for p in _parts:
			var d: Dictionary = p
			draw_circle(Vector2(float(d["x"]), float(d["y"])), float(d["r"]), Color(0.75, 0.62, 0.50, 0.35))

# 은닉 = 밀고당하는 잠입: 어둠 캐스트(수색 빔·니치 시각은 SweepBeam 기믹이 담당).
func _escape_tone_conceal() -> void:
	_escape_cast(Color(0.62, 0.66, 0.74))

# 잔류 = 거짓 평온: 옅은 바이올렛 캐스트(배웅 실루엣·위장 함정은 데이터 기믹이 담당).
func _escape_tone_leave() -> void:
	_escape_cast(Color(0.94, 0.88, 1.0))

func _ambience_escape() -> void:
	# 비상 탈출로 · 터널 walls(고정 구조물) + 항상 보이는 city group.
	# 터널 walls가 z=-10로 city group(z=-13~-20)을 가림 → 카메라가 터널 안에 있을 땐
	# 콘크리트만 보임. 카메라가 _TUNNEL_END_X 너머로 가면 wall이 없어 city 노출.
	# 사용자 요구: cross-fade가 아니라 딱 터널 끝나는 모서리에서 도시 등장.
	_escape_tunnel_group = Node2D.new()
	_escape_tunnel_group.name = "EscapeTunnel"
	host.add_child(_escape_tunnel_group)
	_escape_city_group = Node2D.new()
	_escape_city_group.name = "EscapeCity"
	# modulate.a = 1.0 (cross-fade 폐지). walls가 가시성 자체를 제어.
	host.add_child(_escape_city_group)
	_build_escape_tunnel(_escape_tunnel_group)
	_build_escape_city(_escape_city_group)

const _TUNNEL_END_X: float = 1600.0   # 터널이 물리적으로 끝나는 x. 그 너머는 city 노출.
# BGM 페이드아웃 · player가 터널 출구를 통과한 순간(_TUNNEL_END_X 도달)부터 점진 감쇠 시작.
# 골(STAGE_LENGTH)에 닿을 즈음 -60dB(거의 무음). 사용자: "터널 나오는 순간부터".
const _BGM_FADE_FLOOR_DB: float = -60.0

func _build_escape_tunnel(root: Node) -> void:
	# 솔리드 회색 콘크리트 벽 · x = -200 ~ _TUNNEL_END_X 까지만. 그 이후엔 벽 없음.
	# 사용자: 터널 배경은 cross-fade가 아니라 그냥 "딱 끝나야" 함. 터널 빠져나간 느낌.
	# city group은 항상 보임(modulate.a=1.0)이지만 z_index가 더 깊어 walls에 가려짐.
	# 카메라가 _TUNNEL_END_X 너머로 가면 walls가 없어 city가 자연스럽게 노출됨.
	var tunnel_w: float = _TUNNEL_END_X + 200.0  # 좌측 -200부터 시작
	var wall := ColorRect.new()
	wall.color = Color(0.18, 0.19, 0.22, 1.0)
	wall.position = Vector2(-200.0, -300.0)
	wall.size = Vector2(tunnel_w, 1100.0)
	wall.z_index = -10
	root.add_child(wall)
	# 수직 grain 라인 · 콘크리트 panel 분리 효과. 80px 간격.
	var grain_count: int = int(tunnel_w / 80.0)
	for i in grain_count:
		var line := ColorRect.new()
		line.color = Color(0.10, 0.11, 0.13, 0.7)
		line.position = Vector2(-200.0 + float(i) * 80.0, -300.0)
		line.size = Vector2(1.0, 1100.0)
		line.z_index = -9
		root.add_child(line)
	# 상단 진하게(천장 그림자).
	var top_dark := ColorRect.new()
	top_dark.color = Color(0.05, 0.06, 0.08, 0.85)
	top_dark.position = Vector2(-200.0, -300.0)
	top_dark.size = Vector2(tunnel_w, 220.0)
	top_dark.z_index = -8
	root.add_child(top_dark)
	# 터널 출구 프레임 · 끝 부분에 옅은 진한 라인으로 "벽이 끝나는 모서리"를 강조.
	var edge := ColorRect.new()
	edge.color = Color(0.05, 0.06, 0.08, 1.0)
	edge.position = Vector2(_TUNNEL_END_X - 6.0, -300.0)
	edge.size = Vector2(6.0, 1100.0)
	edge.z_index = -7
	root.add_child(edge)
	# 천장 형광등 + 글로우. 터널 안에서만 등장.
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 191 + 37
	var x: float = 360.0
	while x < _TUNNEL_END_X - 80.0:
		var lamp := ColorRect.new()
		lamp.color = Color(0.78, 0.88, 0.95, 0.85)
		lamp.size = Vector2(120.0, 4.0)
		lamp.position = Vector2(x - 60.0, -180.0)
		lamp.z_index = -6
		root.add_child(lamp)
		var glow := ColorRect.new()
		glow.color = Color(0.85, 0.92, 1.0, 0.15)
		glow.size = Vector2(160.0, 60.0)
		glow.position = Vector2(x - 80.0, -176.0)
		glow.z_index = -7
		root.add_child(glow)
		x += rng.randf_range(420.0, 680.0)
	# 바닥 안개도 터널 안에서만.
	var fog := ColorRect.new()
	fog.color = Color(0.30, 0.32, 0.36, 0.10)
	fog.position = Vector2(-200.0, host.GROUND_Y - 60.0)
	fog.size = Vector2(tunnel_w, 80.0)
	fog.z_index = -3
	root.add_child(fog)
	# 출구 표지판 · 터널 끝 직전에 녹색 EXIT 패널. 천장 아래쪽, 플레이어 시야 안.
	_build_escape_exit_sign(root, _TUNNEL_END_X - 120.0, host.GROUND_Y - 220.0)

func _build_escape_exit_sign(root: Node, x: float, y: float) -> void:
	var holder := Node2D.new()
	holder.position = Vector2(x, y)
	holder.z_index = -5  # walls(-10)보다 앞, lamp(-6/-7)와 비슷한 깊이
	root.add_child(holder)
	# 베젤 · 어두운 금속 프레임
	var bezel := ColorRect.new()
	bezel.color = Color(0.10, 0.11, 0.13, 1.0)
	bezel.position = Vector2(-46.0, -22.0)
	bezel.size = Vector2(92.0, 44.0)
	holder.add_child(bezel)
	# 본체 · 비상 녹색
	var body := ColorRect.new()
	body.color = Color(0.20, 0.85, 0.35, 1.0)
	body.position = Vector2(-42.0, -18.0)
	body.size = Vector2(84.0, 36.0)
	holder.add_child(body)
	# EXIT 텍스트
	var label := Label.new()
	label.text = "EXIT →"
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color(0.05, 0.08, 0.06))
	label.position = Vector2(-42.0, -18.0)
	label.size = Vector2(84.0, 36.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	holder.add_child(label)
	# 매다는 끈 · 천장에서 살짝 늘어진 회색 라인 두 줄
	for sx in [-30.0, 30.0]:
		var rope := ColorRect.new()
		rope.color = Color(0.20, 0.21, 0.24, 1.0)
		rope.position = Vector2(sx - 1.0, -42.0)
		rope.size = Vector2(2.0, 22.0)
		holder.add_child(rope)
	# 옅은 글로우 · 비상 녹색 후광
	var halo := ColorRect.new()
	halo.color = Color(0.30, 0.95, 0.45, 0.18)
	halo.position = Vector2(-72.0, -42.0)
	halo.size = Vector2(144.0, 84.0)
	halo.z_index = -6
	holder.add_child(halo)
	# 살짝 깜빡 · 비상등 톤
	var tw := body.create_tween()
	tw.set_loops()
	tw.tween_property(body, "modulate:a", 0.85, 0.9)
	tw.tween_property(body, "modulate:a", 1.0, 0.9)

# scroll_factor: 1.0=foreground(world와 같이 스크롤), 0.0=화면 고정(UI 같음).
# 0과 1 사이 값 = parallax. 작을수록 멀어 보임.
# _tick_escape_transition이 매 프레임 layer.position.x = camera.x * (1 - scroll_factor)로 갱신.
func _build_escape_city(root: Node) -> void:
	# 도시 야경 · 3개 parallax sub-layer로 거리감 표현.
	#   far(0.15):  하늘 + 별 + 가장 먼 빌딩 실루엣 (거의 안 움직임)
	#   mid(0.45):  중간 빌딩 + 창문 (절반 속도)
	#   near(0.80): 가까운 빌딩 (거의 카메라 따라감)
	# 모두 root(_escape_city_group) 자식 · modulate.a로 fade-in 조절은 그대로 group에서.
	_escape_city_far = Node2D.new()
	_escape_city_far.name = "CityFar"
	_escape_city_far.set_meta("scroll_factor", 0.15)
	root.add_child(_escape_city_far)
	_escape_city_mid = Node2D.new()
	_escape_city_mid.name = "CityMid"
	_escape_city_mid.set_meta("scroll_factor", 0.45)
	root.add_child(_escape_city_mid)
	_escape_city_near = Node2D.new()
	_escape_city_near.name = "CityNear"
	_escape_city_near.set_meta("scroll_factor", 0.80)
	root.add_child(_escape_city_near)
	var rng := RandomNumberGenerator.new()
	rng.seed = GameState.current_stage * 211 + 43
	# ── FAR (0.15) · 하늘 / 별 / 작은 먼 빌딩 ─────────────────────
	# 하늘 · 화면 한 번에 안 끊기게 매우 넓게 (parallax 적용 후에도 항상 가시 영역 덮음).
	# 카메라 가능 범위(0~stage_length) × (1-scroll) ≈ 0.85*stage_length 만큼 layer가 이동하므로
	# 하늘 너비가 stage + 그 만큼 + 여유 필요.
	var sky_w: float = host.STAGE_LENGTH * 1.9 + 400.0
	var sky_x: float = -host.STAGE_LENGTH * 0.5
	var sky_top := ColorRect.new()
	sky_top.color = Color(0.05, 0.06, 0.12, 1.0)
	sky_top.position = Vector2(sky_x, -240.0)
	sky_top.size = Vector2(sky_w, 280.0)
	sky_top.z_index = -20
	_escape_city_far.add_child(sky_top)
	var sky_bottom := ColorRect.new()
	sky_bottom.color = Color(0.10, 0.14, 0.22, 1.0)
	sky_bottom.position = Vector2(sky_x, 40.0)
	sky_bottom.size = Vector2(sky_w, 200.0)
	sky_bottom.z_index = -20
	_escape_city_far.add_child(sky_bottom)
	# 별 · 하늘 layer와 같이 천천히 이동.
	for i in 60:
		var s := ColorRect.new()
		s.color = Color(0.85, 0.92, 1.0, rng.randf_range(0.3, 0.7))
		s.size = Vector2(2, 2)
		s.position = Vector2(rng.randf_range(sky_x, sky_x + sky_w), rng.randf_range(-220.0, -80.0))
		s.z_index = -19
		_escape_city_far.add_child(s)
	# 가장 먼 빌딩 · 작고 옅음. layer 너비에 맞춰 폭넓게 spawn.
	var fbx: float = sky_x
	while fbx < sky_x + sky_w:
		var fbw: float = rng.randf_range(40.0, 90.0)
		var fbh: float = rng.randf_range(120.0, 220.0)
		var fb := ColorRect.new()
		fb.color = Color(0.06, 0.08, 0.13, 1.0)
		fb.position = Vector2(fbx, host.GROUND_Y - fbh - 40.0)
		fb.size = Vector2(fbw, fbh + 80.0)
		fb.z_index = -18
		_escape_city_far.add_child(fb)
		fbx += fbw + rng.randf_range(40.0, 100.0)
	# ── MID (0.45) · 메인 빌딩 + 창문 ───────────────────────────
	var mid_w: float = host.STAGE_LENGTH * 1.55 + 400.0
	var mid_x: float = -host.STAGE_LENGTH * 0.3
	var bx: float = mid_x
	while bx < mid_x + mid_w:
		var bw: float = rng.randf_range(60.0, 140.0)
		var bh: float = rng.randf_range(180.0, 360.0)
		var building := ColorRect.new()
		building.color = Color(0.04, 0.05, 0.09, 1.0)
		building.position = Vector2(bx, host.GROUND_Y - bh - 40.0)
		building.size = Vector2(bw, bh + 80.0)
		building.z_index = -16
		_escape_city_mid.add_child(building)
		# 창문 빛 · 빌딩 안에 작은 점들. 일부 깜빡이도록.
		var win_x: float = bx + 8.0
		while win_x < bx + bw - 4.0:
			var win_y: float = host.GROUND_Y - bh - 20.0
			while win_y < host.GROUND_Y - 50.0:
				if rng.randf() < 0.45:
					var win := ColorRect.new()
					var warm: bool = rng.randf() < 0.7
					if warm:
						win.color = Color(0.95, 0.85, 0.55, rng.randf_range(0.55, 0.95))
					else:
						win.color = Color(0.55, 0.78, 0.95, rng.randf_range(0.45, 0.85))
					win.size = Vector2(2.0, 3.0)
					win.position = Vector2(win_x, win_y)
					win.z_index = -14
					_escape_city_mid.add_child(win)
					if rng.randf() < 0.18:
						var tw := win.create_tween()
						tw.set_loops()
						tw.tween_property(win, "modulate:a", 0.2, rng.randf_range(0.8, 2.2))
						tw.tween_property(win, "modulate:a", 1.0, rng.randf_range(0.8, 2.2))
				win_y += 8.0
			win_x += 6.0
		bx += bw + rng.randf_range(20.0, 80.0)
	# ── NEAR (0.80) · 가까운 키 큰 빌딩 한 줄 ───────────────────
	var near_w: float = host.STAGE_LENGTH * 1.2 + 400.0
	var near_x: float = -host.STAGE_LENGTH * 0.1
	var nx: float = near_x
	while nx < near_x + near_w:
		var nw: float = rng.randf_range(100.0, 200.0)
		var nh: float = rng.randf_range(140.0, 280.0)
		var near_b := ColorRect.new()
		near_b.color = Color(0.02, 0.03, 0.06, 1.0)
		near_b.position = Vector2(nx, host.GROUND_Y - nh - 20.0)
		near_b.size = Vector2(nw, nh + 60.0)
		near_b.z_index = -15
		_escape_city_near.add_child(near_b)
		nx += nw + rng.randf_range(140.0, 280.0)

func _tick_escape_transition(_delta: float) -> void:
	# Tunnel/city alpha fade 폐지 · walls 자체가 가시성 결정 (사용자: 터널이 딱 끝나야 함).
	# 매 프레임 city sub-layer에 parallax offset만 적용.
	if _escape_city_group == null or not is_instance_valid(_escape_city_group):
		return
	if host.camera == null:
		return
	# IMPORTANT: camera.global_position.x는 player 위치를 따라가지만 limit_right로 clamp되지
	# 않은 raw 값이라, 플레이어가 맵 끝에 닿아 카메라가 멈춰도 계속 증가함.
	# get_screen_center_position()은 limit이 적용된 실제 화면 중심 · 이걸 써야
	# "맵 스크롤이 멈춘 순간 배경도 멈춤" (사용자 요구).
	var cam_x: float = host.camera.get_screen_center_position().x
	for layer in [_escape_city_far, _escape_city_mid, _escape_city_near]:
		if layer == null or not is_instance_valid(layer):
			continue
		var sf: float = float(layer.get_meta("scroll_factor", 1.0))
		layer.position.x = cam_x * (1.0 - sf)
	# BGM 페이드아웃 · 터널 출구 통과 순간부터 점진 감쇠, 골 도달 시 거의 무음.
	# 사용자: "탈출로에서 터널을 나오는 순간부터 점진적으로 줄어들게".
	if host.player != null and is_instance_valid(host.player):
		var px: float = host.player.global_position.x
		if px >= _TUNNEL_END_X:
			var fade_range: float = host.STAGE_LENGTH - _TUNNEL_END_X
			var t: float = clamp((px - _TUNNEL_END_X) / fade_range, 0.0, 1.0)
			BgmPlayer.set_extra_attenuation_db(lerp(0.0, _BGM_FADE_FLOOR_DB, t))
		else:
			BgmPlayer.set_extra_attenuation_db(0.0)
