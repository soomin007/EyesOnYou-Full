class_name FinalVoice
extends Node2D

# 옛 VEIL 의 말. 최종 보스의 방에서는 자막창에 담지 않고, 보스 곁의 어둠에 큰 글씨로 떠오른다. VEIL 의 무전과 섞이지 않고,
# 누가 이 방의 주인인지도 보인다. 한 글자씩 나타나고, 다 읽을 만큼 있다가 앞 글자부터 사라진다.
# 끝 장면에서 요원이 쏘면 하던 말이 부서져 바닥으로 떨어진다. 글자는 읽히는 동안 흔들리지 않는다(2026-08-14 "글씨를 읽을 수 없다").

# 지금의 VEIL 과 뼈대가 같은 각진 글씨를 세로로 길게 늘이고, 점 줄 사이를 어둡게 비운다(old_voice.gdshader). 앞 번호의 기계에 남은 낡은 화면의 글씨다.
const SIZE: int = 36                    # 점 글씨는 12의 배수에서만 점이 고르다
const ROW: float = 64.0                 # SIZE 일 때의 줄 사이
const PACE: float = 0.045               # 글자 하나가 나타나는 사이(초)
const OUT: float = 0.32
const FALL: float = 1300.0
const LIFE: float = 1.1                 # 부서진 글자가 떨어지며 사라지는 데 걸리는 시간
const INK := Color(0.91, 0.83, 1.0)
const BORN := Color(0.70, 0.36, 1.0)    # 막 나타난 글자. 곧 INK 로 밝아진다
const RIM := Color(0.025, 0.012, 0.05, 0.94)

class Glyph:
	var c: String = ""
	var px: int = SIZE
	var at := Vector2.ZERO              # 글자의 왼쪽 아래
	var half := Vector2.ZERO            # 돌 때의 축
	var age: float = 0.0                # 0 보다 작으면 아직 나타나지 않았다
	var end: float = INF
	var loose: bool = false
	var v := Vector2.ZERO
	var spin: float = 0.0
	var turn: float = 0.0

var pace: float = PACE
var row_wait: float = 0.0               # 줄이 바뀔 때 더 쉬는 시간
var px: int = SIZE                      # 다음 말의 크기
var real: bool = false                  # 화면이 느려져도 말은 제 빠르기로 나온다
var _glyphs: Array[Glyph] = []
var _font: Font = null
var _dice := RandomNumberGenerator.new()

func _init() -> void:
	z_index = 60
	z_as_relative = false
	_dice.seed = 71
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/old_voice.gdshader")
	m.set_shader_parameter("dot_tall", float(SIZE) / 12.0 * Loc.PRIOR_TALL)
	material = m

# at 은 첫 줄 글자의 아래 자리. way 가 0 이면 가운데에 맞추고, 1 이면 거기서 오른쪽으로, -1 이면 거기까지 왼쪽에 적는다.
func say(raw: String, at: Vector2, way: int, room: float, secs: float) -> void:
	leave()
	if OS.has_environment("EOY_SAY_LOG"):
		print("[SAY] ? %d %s" % [GameState.current_stage, Loc.t(raw)])
	_font = UiKit.font(UiKit.PRIOR)
	(material as ShaderMaterial).set_shader_parameter("dot_tall", float(px) / 12.0 * Loc.PRIOR_TALL)
	var rows: PackedStringArray = UiKit.by_sentence(raw, px, room, UiKit.PRIOR).split("\n")
	var due: float = 0.0
	var each: float = pace / float(Loc.pace())      # 글자가 많은 언어에서는 그만큼 빨리 적는다. 그러지 않으면 다 나오기 전에 말이 사라진다
	for k in rows.size():
		var wide: float = _font.get_string_size(rows[k], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var x: float = roundf(at.x - wide * (0.5 if way == 0 else 0.0 if way > 0 else 1.0))
		var n: int = 0
		for c in rows[k]:
			var g := Glyph.new()
			g.c = c
			g.px = px
			var w: float = _font.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			g.at = Vector2(x, roundf(at.y + ROW * float(px) / float(SIZE) * float(k)))
			g.half = Vector2(w * 0.5, -px / 9.0 * 4.0)      # 점 줄의 배수라야 가로줄이 점에 맞는다
			n += 1
			g.age = -due
			due += each + SayPace.rest(rows[k], n, each)
			g.end = secs
			x += w
			if c != " " and c != "\u200b":
				_glyphs.append(g)
		due += maxf(row_wait, each * 5.0)

# 하던 말을 거둔다. 부서져 떨어지는 글자는 그대로 떨어지게 둔다.
func leave() -> void:
	for g in _glyphs:
		if not g.loose:
			g.end = minf(g.end, maxf(g.age, 0.0)) if g.age >= 0.0 else -1.0
	_glyphs = _glyphs.filter(func(g: Glyph) -> bool: return g.loose or g.age >= 0.0)

# 총알이 와서 하던 말이 부서진다. from 은 총알이 날아온 쪽이다.
func shatter(from: Vector2, push: float = 1.0) -> void:
	for g in _glyphs:
		if g.loose or g.age < 0.0:
			continue
		g.loose = true
		g.age = 0.0
		var away: Vector2 = (g.at + g.half - from).normalized()
		g.v = Vector2(away.x * _dice.randf_range(70.0, 260.0), _dice.randf_range(-300.0, -60.0)) * push
		g.spin = _dice.randf_range(-7.0, 7.0)
	_glyphs = _glyphs.filter(func(g: Glyph) -> bool: return g.loose)

func busy() -> bool:
	return _glyphs.any(func(g: Glyph) -> bool: return not g.loose)

func _process(delta: float) -> void:
	if _glyphs.is_empty():
		return
	if real:
		delta /= maxf(Engine.time_scale, 0.04)
	for g in _glyphs:
		g.age += delta
		if g.loose:
			g.v.y += FALL * delta
			g.at += g.v * delta
			g.turn += g.spin * delta
			if g.at.y > FinalStage.FLOOR and g.v.y > 0.0:      # 바닥에 떨어져 한 번 튄다
				g.at.y = FinalStage.FLOOR
				g.v = Vector2(g.v.x * 0.5, -g.v.y * 0.28)
				g.spin *= 0.4
	_glyphs = _glyphs.filter(func(g: Glyph) -> bool: return g.age < (LIFE if g.loose else g.end + OUT))
	queue_redraw()

func _seen(g: Glyph) -> float:
	if g.loose:
		return 1.0 - smoothstep(LIFE * 0.45, LIFE, g.age)
	return smoothstep(0.0, 0.10, g.age) * (1.0 - smoothstep(g.end, g.end + OUT, g.age))

func _draw() -> void:
	if _font == null:
		return
	for pass_ in 2:
		for g in _glyphs:
			var a: float = _seen(g)
			if a <= 0.0:
				continue
			var rise: float = 0.0 if g.loose else 5.0 * (1.0 - smoothstep(0.0, 0.14, g.age))
			draw_set_transform(g.at + g.half + Vector2(0.0, rise), g.turn)
			if pass_ == 0:
				draw_char_outline(_font, -g.half, g.c, g.px, 10, Color(RIM, RIM.a * a))
			else:
				draw_char(_font, -g.half, g.c, g.px, Color(INK if g.loose else BORN.lerp(INK, smoothstep(0.02, 0.26, g.age)), a))
	draw_set_transform(Vector2.ZERO)
