class_name SkillArt
extends RefCounted

# 엔딩의 그림(EndingArt)에 작게 서 있는 사람. 관절 자리만 적어 두고 팔다리를 획으로 그린다.
# 키 100, 원점은 발밑, 오른쪽을 본다. 스킬의 그림은 SkillScene 이 맡는다.

const POSES: Dictionary = {
	"stand": {"head": [2, -92], "neck": [0, -81], "hip": [0, -47], "hands": [[9, -66, 12, -50], [-8, -66, -9, -50]], "feet": [[5, -24, 8, 0], [-6, -24, -8, 0]], "gun": [12, -52, 17, -38]},
	"carry": {"head": [5, -91], "neck": [1, -80], "hip": [-1, -47], "hands": [[12, -64, 27, -61], [-8, -64, -13, -49]], "feet": [[10, -25, 18, 0], [-9, -25, -20, -2]], "gun": []},
	"sit": {"head": [3, -80], "neck": [-3, -70], "hip": [-7, -36], "hands": [[7, -53, 15, -43], [1, -52, 11, -41]], "feet": [[21, -37, 24, 0], [18, -35, 15, 0]], "gun": []},
}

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
