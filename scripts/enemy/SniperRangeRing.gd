class_name SniperRangeRing
extends Node2D
# 원래 Enemy.gd 의 _draw(저격수만 그렸다), 2026-12-22 분리.
# 저격수의 자식이고 show_behind_parent 로 몸 그림 뒤에 깔린다. 다시 그리라는 신호는 SniperBehavior.tick 끝에서 온다.
# 저격수의 사거리를 보인다. 사거리 안이고 사이가 트여 있으면 조준이 시작된다(겨눈 뒤에 비키면 빗나간다).
# "이 선을 넘으면 안전하다"가 읽혀야 한다(사용자 피드백 2026-06-13).
#
# 2026-12-26: 예전에는 원 전체를 점선으로 둘렀다. 반지름이 600이라 화면에는 원이 아니라 흩어진 빗금만 보였고,
# 처음 보는 사람은 그림에 난 흠집으로 읽었다. 이제 요원이 딛은 높이에서 물러나면 넘게 되는 자리에만 이어진 선으로 긋는다.
# 선은 요원의 발밑에서 끝난다. 바닥 밑이나 천장 위의 토막은 요원이 갈 수 없는 자리라 알려 주는 것이 없다.
#
# 그 뒤에도 처음 보는 사람은 이 선이 무엇인지 몰랐다. 요원이 사거리의 한가운데에 있을 때도 300px 뒤에 붉은 선이 떠 있었기 때문이다.
# 이제 선은 요원이 그 가까이에 있을 때만 뜬다. 넘어 들어가기 조금 전부터 보이므로, 넘는 순간 저격수가 겨누기 시작하는 것을 보고 뜻을 안다.
# 위험한 쪽에는 저격수를 향한 이가 돋는다. 군사 지도에서 전선을 그릴 때 이가 난 쪽이 적이 있는 쪽을 가리키는 것과 같은 문법이다.

const HALF: float = 0.36          # 넘게 되는 자리에서 위아래로 이만큼(라디안)만 긋고 끝으로 갈수록 옅어진다
const STEPS: int = 48
const BAND: float = 46.0          # 선에서 안쪽으로 번지는 띠
const OUTER: float = 130.0        # 선 밖에서 이만큼 다가오면 떠오르기 시작한다
const INNER: float = 250.0        # 선 안으로 이만큼 들어가면 사라진다. 물러나서 피할 거리가 아니다
const TEETH: int = 4              # 이만큼의 토막마다 이가 하나씩 난다
const TINT: Color = Color(1.0, 0.40, 0.34)

var sniper: SniperBehavior = null

func _draw() -> void:
	var e: Enemy = sniper.e
	if e.dead or e.harmless or e.reels:
		return
	var p := e.find_player()
	if p == null:
		return
	var rng: float = sniper.shot_range()
	var to: Vector2 = p.global_position - e.global_position
	var dist: float = to.length()
	# 선이 선 자리 = 실제로 겨누기 시작하는 거리. 이보다 멀면 안전하다.
	# (예전의 1.15배는 표시가 실제보다 넓어 "보이는데 쏘지 않는" 일이 생겼다. 사용자 피드백 2026-06-13.)
	var deep: float = rng - dist      # 선 안으로 들어간 깊이. 밖이면 음수다
	if deep <= -OUTER or deep >= INNER:
		return
	var a: float = (0.46 if deep > 0.0 else 0.40) * smoothstep(-OUTER, -OUTER * 0.35, deep) * (1.0 - smoothstep(INNER * 0.6, INNER, deep))
	if sniper.aim_line != null:
		a = minf(a * 1.45, 0.64)
	var c: Vector2 = Vector2(0, -20)  # 발사 원점과 맞춤
	var way: float = -1.0 if to.x < 0.0 else 1.0
	var mid: float = Vector2(way * sqrt(maxf(rng * rng - to.y * to.y, 0.0)), to.y).angle()
	var foot: float = to.y + 6.0      # 요원의 발밑
	var rim: PackedVector2Array = PackedVector2Array()
	var tone: PackedColorArray = PackedColorArray()
	for i in STEPS + 1:
		var u: float = float(i) / float(STEPS) * 2.0 - 1.0
		var at: Vector2 = c + Vector2.from_angle(mid + u * HALF) * rng
		rim.append(at)
		tone.append(Color(TINT, a * pow(1.0 - u * u, 1.2) * (1.0 - smoothstep(foot - 6.0, foot + 16.0, at.y))))
	for i in STEPS:
		var in_a: Vector2 = rim[i] - (rim[i] - c) / rng * BAND
		var in_b: Vector2 = rim[i + 1] - (rim[i + 1] - c) / rng * BAND
		draw_primitive(PackedVector2Array([rim[i], rim[i + 1], in_b, in_a]),
			PackedColorArray([Color(tone[i], tone[i].a * 0.60), Color(tone[i + 1], tone[i + 1].a * 0.60), Color(TINT, 0.0), Color(TINT, 0.0)]), PackedVector2Array())
	draw_polyline_colors(rim, tone, 2.25, true)
	for i in range(TEETH / 2, STEPS, TEETH):
		if tone[i].a > 0.03:
			var side: Vector2 = (rim[i + 1] - rim[i]).normalized() * 5.0
			draw_primitive(PackedVector2Array([rim[i] - side, rim[i] + side, rim[i] - (rim[i] - c) / rng * 9.0]),
				PackedColorArray([tone[i], tone[i], tone[i]]), PackedVector2Array())
