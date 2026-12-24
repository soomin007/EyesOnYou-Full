class_name SkillArt
extends RefCounted

# 스킬마다 한 장씩 있는 작은 장면. 레벨업 카드와 스킬 트리의 그림 자리에 쓴다. 지금은 SkillScene 의 무대가 그 자리에 서고,
# 여기 있는 납작한 그림은 EOY_UI=0 일 때와 결말의 그림(EndingArt)에만 쓴다. 원점은 왼쪽 위, 크기는 w x h 이다.
# 인물은 관절 자리만 적어 두고 팔다리를 획으로 그린다. 키 100, 원점은 발밑, 오른쪽을 본다.
#
#   var m: Control = SkillArt.view("glide", "이동", Vector2(330, 128))

const POSES: Dictionary = {
	"shoot": {"head": [3, -91], "neck": [0, -80], "hip": [-3, -47], "hands": [[14, -72, 31, -71], [10, -66, 26, -69]], "feet": [[12, -25, 15, 0], [-10, -24, -18, 0]], "gun": [28, -73, 45, -73]},
	"throw": {"head": [4, -90], "neck": [1, -79], "hip": [-3, -47], "hands": [[18, -86, 30, -99], [-14, -70, -22, -56]], "feet": [[14, -26, 19, 0], [-12, -24, -22, 0]], "gun": []},
	"stand": {"head": [2, -92], "neck": [0, -81], "hip": [0, -47], "hands": [[9, -66, 12, -50], [-8, -66, -9, -50]], "feet": [[5, -24, 8, 0], [-6, -24, -8, 0]], "gun": [12, -52, 17, -38]},
	"glide": {"head": [10, -88], "neck": [6, -78], "hip": [-6, -50], "hands": [[-8, -88, -25, -96], [22, -86, 38, -92]], "feet": [[-10, -30, -30, -18], [-20, -34, -40, -29]], "gun": []},
	"dash": {"head": [30, -73], "neck": [21, -65], "hip": [-6, -45], "hands": [[8, -55, -9, -57], [14, -50, 1, -45]], "feet": [[16, -33, 7, -10], [-24, -36, -47, -31]], "gun": []},
	"walk": {"head": [6, -91], "neck": [2, -80], "hip": [-1, -47], "hands": [[10, -64, 20, -52], [-9, -64, -16, -50]], "feet": [[11, -25, 20, 0], [-9, -25, -21, -2]], "gun": []},
	"carry": {"head": [5, -91], "neck": [1, -80], "hip": [-1, -47], "hands": [[12, -64, 27, -61], [-8, -64, -13, -49]], "feet": [[10, -25, 18, 0], [-9, -25, -20, -2]], "gun": []},
	"sit": {"head": [3, -80], "neck": [-3, -70], "hip": [-7, -36], "hands": [[7, -53, 15, -43], [1, -52, 11, -41]], "feet": [[21, -37, 24, 0], [18, -35, 15, 0]], "gun": []},
	"kneel": {"head": [13, -65], "neck": [7, -55], "hip": [-5, -27], "hands": [[19, -38, 25, -3], [1, -38, 13, -28]], "feet": [[15, -26, 14, 0], [-9, -3, -31, -2]], "gun": []},
}

# tier 는 그 스킬의 몇 단계를 보여 주는가. 장비와 쏘는 빠르기가 달라진다.
static func view(id: String, family: String, s: Vector2, tier: int = 1) -> Control:
	if UiKit.steel():
		return SkillScene.of(id, family, tier, s)
	var c := Control.new()
	c.custom_minimum_size = s
	c.clip_contents = true
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := MeshPainter.new()
	draw(p, id, family, s.x, s.y)
	p.commit(c, 0, "Scene")
	return c

static func draw(p: MeshPainter, id: String, family: String, w: float, h: float) -> void:
	var tone: Color = SkillTreeData.FAMILY_COLORS.get(family, Color(0.72, 0.80, 0.90))
	var shot: Color = Color(1.0, 0.86, 0.42)
	var s: float = h / 128.0
	var gy: float = h - 15.0 * s                 # 바닥
	p.rect_v(0.0, 0.0, w, h, Color(0.036, 0.046, 0.062), Color(0.062, 0.076, 0.098))
	p.begin_light()
	p.glow(Vector2(w * 0.56, h * 0.62), w * 0.50, h * 0.66, Color(tone.r, tone.g, tone.b, 0.20), 1.7)
	p.end_light()
	# 뒤에 비껴 선 기둥 셋. 간격과 폭이 서로 다르다.
	for e in [[0.06, 22.0], [0.40, 11.0], [0.86, 30.0]]:
		p.rect_v(w * float(e[0]), 0.0, float(e[1]) * s, gy, Color(0.024, 0.031, 0.043), Color(0.044, 0.054, 0.071))
	p.rect_v(0.0, gy, w, h - gy, Color(0.090, 0.108, 0.134), Color(0.044, 0.054, 0.070))
	p.rect(0.0, gy, w, 1.2, Color(0.24, 0.28, 0.33))
	var k: float = 0.94 * s
	match id:
		"fire_boost":
			figure(p, "shoot", Vector2(w * 0.20, gy), k, tone)
			var y: float = gy - 73.0 * k
			_plate(p, Vector2(w * 0.83, gy), 15.0 * s, 88.0 * s)
			_tracer(p, Vector2(w * 0.20 + 47.0 * k, y), Vector2(w * 0.83, y), 7.0 * s, shot)
			_flash(p, Vector2(w * 0.20 + 48.0 * k, y), 21.0 * s, shot)
			_burst(p, Vector2(w * 0.83, y), 27.0 * s, shot, 9)
		"multishot":
			figure(p, "shoot", Vector2(w * 0.20, gy), k, tone)
			var from: Vector2 = Vector2(w * 0.20 + 47.0 * k, gy - 73.0 * k)
			for a in [-0.27, 0.0, 0.27]:
				_tracer(p, from, from + Vector2.from_angle(float(a)) * w * 0.56, 4.2 * s, shot)
			_flash(p, from, 24.0 * s, shot)
		"explosive":
			figure(p, "throw", Vector2(w * 0.18, gy), k, tone)
			var c: Vector2 = Vector2(w * 0.68, gy - 32.0 * s)
			var arc: PackedVector2Array = PackedVector2Array()
			for j in 15:
				var t: float = float(j) / 14.0
				arc.append(Vector2(w * 0.18 + 31.0 * k, gy - 99.0 * k).lerp(c, t) + Vector2(0.0, -26.0 * s * sin(PI * t)))
			for j in range(1, 11, 2):
				p.line(arc[j], arc[j + 1], 1.6 * s, Color(tone.r, tone.g, tone.b, 0.60))
			p.begin_light()
			p.glow(c, 92.0 * s, 74.0 * s, Color(1.0, 0.44, 0.18, 0.72), 1.7)
			p.end_light()
			_star(p, c, 48.0 * s, 27.0 * s, 13, Color(0.93, 0.36, 0.17))
			_star(p, c, 35.0 * s, 19.0 * s, 11, Color(1.0, 0.63, 0.25))
			_star(p, c, 21.0 * s, 12.0 * s, 9, Color(1.0, 0.92, 0.68))
			_burst(p, c, 64.0 * s, Color(1.0, 0.68, 0.34), 14)
		"glide", "double_jump":
			var at: Vector2 = Vector2(w * 0.50, gy - 19.0 * s)
			for e in [[-0.20, 0.0], [-0.13, 9.0], [0.17, 4.0], [0.24, 14.0]]:
				var x: float = w * (0.50 + float(e[0]))
				var pts: PackedVector2Array = PackedVector2Array([Vector2(x, gy - 6.0 * s), Vector2(x + 5.0 * s, gy - (38.0 + float(e[1])) * s), Vector2(x - 2.0 * s, gy - (74.0 + float(e[1])) * s)])
				UiInk.stroke(p, UiInk.curve(pts, false, 8), 2.4 * s, Color(tone.r, tone.g, tone.b, 0.55), 1.0)
			figure(p, "glide", at, k * 0.92, tone)
		"dash_boost", "dash":
			for j in 4:
				var x2: float = w * (0.24 + 0.115 * j)
				figure(p, "dash", Vector2(x2, gy), k, Color(tone.r, tone.g, tone.b, 0.16 + 0.10 * j), Color(tone.r * 0.30, tone.g * 0.34, tone.b * 0.42, 0.10 + 0.13 * j))
			for e in [[-62.0, 0.06, 0.46], [-44.0, 0.02, 0.40], [-27.0, 0.10, 0.44]]:
				var yy: float = gy + float(e[0]) * k
				p.rect_h(w * float(e[1]), yy, w * float(e[2]), 2.0 * s, Color(tone.r, tone.g, tone.b, 0.0), Color(tone.r, tone.g, tone.b, 0.75))
			figure(p, "dash", Vector2(w * 0.71, gy), k, tone)
		"hp":
			_heart(p, Vector2(w * 0.32, h * 0.47), 21.0 * s, tone, true)
			_heart(p, Vector2(w * 0.50, h * 0.47), 21.0 * s, tone, true)
			p.begin_light()
			p.glow(Vector2(w * 0.68, h * 0.47), 54.0 * s, 48.0 * s, Color(tone.r, tone.g, tone.b, 0.60), 1.8)
			p.end_light()
			_heart(p, Vector2(w * 0.68, h * 0.47), 26.0 * s, tone.lightened(0.16), true)
		"shield":
			p.begin_light()
			p.shaft(Vector2(w * 0.50, -8.0), PI * 0.5, gy + 8.0, 30.0 * s, 92.0 * s, Color(tone.r, tone.g, tone.b, 0.50), 1.5, 0.35)
			p.glow(Vector2(w * 0.50, gy), 82.0 * s, 12.0 * s, Color(tone.r, tone.g, tone.b, 0.85), 1.3)
			p.end_light()
			for e in [[-40.0, 60.0], [31.0, 84.0], [48.0, 44.0], [-22.0, 92.0]]:
				p.disc(Vector2(w * 0.50 + float(e[0]) * s, gy - float(e[1]) * s), 1.8 * s, tone.lightened(0.35))
			figure(p, "kneel", Vector2(w * 0.49, gy), k * 1.12, tone)
		"barrier":
			var c2: Vector2 = Vector2(w * 0.40, gy - 46.0 * s)
			figure(p, "stand", Vector2(w * 0.40, gy), k * 0.94, tone)
			p.begin_light()
			p.glow(c2, 80.0 * s, 74.0 * s, Color(tone.r, tone.g, tone.b, 0.34), 0.9)
			p.end_light()
			for r in [[62.0, 2.6, 1.0], [55.0, 1.0, 0.5]]:
				var hex: PackedVector2Array = PackedVector2Array()
				for j in 7:
					hex.append(c2 + Vector2.from_angle(PI / 6.0 + TAU * float(j) / 6.0) * float(r[0]) * s)
				UiInk.stroke(p, hex, float(r[1]) * s, Color(tone.r, tone.g, tone.b, float(r[2])))
			var hit: Vector2 = c2 + Vector2(54.0 * s, -8.0 * s)
			_tracer(p, Vector2(w, hit.y), hit, 4.0 * s, Color(1.0, 0.46, 0.32))
			_burst(p, hit, 24.0 * s, tone.lightened(0.35), 9)
		_:
			# 기록 한 장
			p.push(Vector2(w * 0.5, h * 0.48), Vector2(s, s), -0.06)
			p.rect_v(-32.0, -43.0, 64.0, 84.0, Color(0.66, 0.69, 0.72), Color(0.48, 0.51, 0.55))
			for e in [[-30.0, 40.0], [-20.0, 48.0], [-10.0, 34.0], [0.0, 46.0], [10.0, 26.0], [24.0, 18.0]]:
				p.rect(-24.0, float(e[0]), float(e[1]), 3.0, Color(0.20, 0.23, 0.27))
			p.pop()

# ── 인물 ──────────────────────────────────────────────────

# rim 은 등에서 받는 빛의 색. body 를 주면 몸 색을 바꾼다(잔상).
static func figure(p: MeshPainter, pose: String, at: Vector2, s: float, rim: Color, body: Color = Color(0.020, 0.026, 0.036), flip: bool = false, visor: Color = Color(0.42, 0.90, 1.0)) -> void:
	var d: Dictionary = POSES[pose]
	if body.a > 0.9:
		p.glow(at + Vector2(0.0, 1.0), 30.0 * s, 4.0 * s, Color(0, 0, 0, 0.75), 1.2)
	p.push(at, Vector2(-s if flip else s, s))
	for pass_k in 2:
		var col: Color = rim if pass_k == 0 else body
		var o: Vector2 = Vector2(1.5, -1.3) if pass_k == 0 else Vector2.ZERO
		var hip: Vector2 = _v(d["hip"], 0) + o
		var neck: Vector2 = _v(d["neck"], 0) + o
		for leg in d["feet"]:
			var knee: Vector2 = _v(leg, 0) + o
			var foot: Vector2 = _v(leg, 2) + o
			_limb(p, hip, knee, 11.5, 9.0, col)
			_limb(p, knee, foot + Vector2(0.0, -3.0), 8.6, 7.0, col)
			_limb(p, foot + Vector2(-1.5, -3.0), foot + Vector2(6.0, -2.4), 6.0, 5.0, col)
		_limb(p, hip, neck, 15.0, 18.5, col)
		_limb(p, hip.lerp(neck, 0.35) + Vector2(-7.0, 0.0), hip.lerp(neck, 0.88) + Vector2(-8.0, 0.0), 9.0, 10.0, col)
		for arm in d["hands"]:
			var elbow: Vector2 = _v(arm, 0) + o
			_limb(p, neck + Vector2(0.0, 5.0), elbow, 8.0, 6.6, col)
			_limb(p, elbow, _v(arm, 2) + o, 6.4, 5.0, col)
		if (d["gun"] as Array).size() == 4:
			_limb(p, _v(d["gun"], 0) + o, _v(d["gun"], 2) + o, 4.6, 4.0, col)
		p.disc(_v(d["head"], 0) + o, 9.4, col)
	if body.a > 0.9 and visor.a > 0.0:
		p.disc(_v(d["head"], 0) + Vector2(6.4, 0.6), 2.3, visor)
	p.pop()

static func _v(a: Array, i: int) -> Vector2:
	return Vector2(float(a[i]), float(a[i + 1]))

static func _limb(p: MeshPainter, a: Vector2, b: Vector2, wa: float, wb: float, col: Color) -> void:
	var o: Vector2 = (b - a).normalized().orthogonal()
	if col.a > 0.9:
		p.disc(a, wa * 0.5, col)
		p.disc(b, wb * 0.5, col)
	p.poly(PackedVector2Array([a + o * wa * 0.5, b + o * wb * 0.5, b - o * wb * 0.5, a - o * wa * 0.5]), col, 0.5)

# ── 효과 ──────────────────────────────────────────────────

static func _tracer(p: MeshPainter, a: Vector2, b: Vector2, w: float, col: Color) -> void:
	p.begin_light()
	p.glow((a + b) * 0.5, a.distance_to(b) * 0.56, w * 3.4, Color(col.r, col.g, col.b, 0.40), 1.5)
	p.end_light()
	var o: Vector2 = (b - a).normalized().orthogonal() * w * 0.5
	p.quad(a + o * 0.2, b + o, b - o, a - o * 0.2, Color(col.r, col.g, col.b, 0.10), col, col, Color(col.r, col.g, col.b, 0.10))
	p.quad(a.lerp(b, 0.4), b + o * 0.45, b - o * 0.45, a.lerp(b, 0.4), Color(1, 1, 1, 0.0), Color(1.0, 0.98, 0.90), Color(1.0, 0.98, 0.90), Color(1, 1, 1, 0.0))

static func _flash(p: MeshPainter, c: Vector2, r: float, col: Color) -> void:
	p.begin_light()
	p.glow(c, r * 1.9, r * 1.6, Color(col.r, col.g, col.b, 0.65), 1.8)
	p.end_light()
	p.poly(PackedVector2Array([c + Vector2(-r * 0.12, -r * 0.24), c + Vector2(r * 0.36, -r * 0.62), c + Vector2(r * 0.44, -r * 0.18), c + Vector2(r * 1.15, 0.0), c + Vector2(r * 0.44, r * 0.18), c + Vector2(r * 0.36, r * 0.62), c + Vector2(-r * 0.12, r * 0.24)]), Color(1.0, 0.95, 0.78), 0.7)

# 튀는 불티. 길이와 각도가 고르지 않다.
static func _burst(p: MeshPainter, c: Vector2, r: float, col: Color, n: int) -> void:
	for k in n:
		var a: float = TAU * float(k) / float(n) + 0.37 * sin(k * 2.3)
		var far: float = r * (0.72 + 0.28 * sin(k * 4.1 + 1.0))
		var d: Vector2 = Vector2.from_angle(a)
		p.line(c + d * far * 0.42, c + d * far, 2.0, col, Color(col.r, col.g, col.b, 0.0))

static func _star(p: MeshPainter, c: Vector2, r1: float, r0: float, n: int, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for k in n * 2:
		var r: float = (r1 * (0.86 + 0.14 * sin(k * 3.7))) if k % 2 == 0 else r0
		pts.append(c + Vector2.from_angle(PI * float(k) / float(n) - 0.4) * r)
	p.poly(pts, col, 0.8)

static func _plate(p: MeshPainter, foot: Vector2, w: float, h: float) -> void:
	p.rect_h(foot.x, foot.y - h, w, h, Color(0.30, 0.34, 0.39), Color(0.13, 0.155, 0.185))
	p.rect(foot.x, foot.y - h, w, 1.4, Color(0.44, 0.49, 0.55))

static func _heart(p: MeshPainter, c: Vector2, r: float, col: Color, full: bool) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for k in 40:
		var t: float = TAU * float(k) / 40.0
		pts.append(c + Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) * r / 16.0)
	p.poly_v(pts, c.y - r, col.lightened(0.10), c.y + r, col.darkened(0.45 if full else 0.75), 0.9)
	p.oval(c + Vector2(-r * 0.42, -r * 0.40), r * 0.22, r * 0.13, Color(1, 1, 1, 0.45))
