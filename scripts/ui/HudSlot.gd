class_name HudSlot
extends Control

# 전투 화면 왼쪽 위의 기술 한 칸. 아이콘을 둘러싼 고리가 재사용 시간만큼 차오른다.
# 다 찼을 때 번쩍이지 않는다. 고리와 아이콘이 제 색으로 돌아오는 것으로만 알린다(전투 중에 눈을 빼앗지 않게).
# 오래 걸리는 기술(방어막, 부활)은 남은 초를 아이콘 자리에 숫자로 쓴다.

const SIDE: float = 34.0
const ICON_BASE: float = 52.0      # SkillIcon 의 선 굵기가 맞는 크기. 여기서 줄여 쓴다
const ICON_K: float = 0.52

var accent: Color = Color.WHITE
var ratio: float = 1.0
var secs: int = 0                  # 0 이면 숫자를 쓰지 않는다
var charges: int = 0
var max_charges: int = 0           # 2 이상일 때만 점으로 센다
var calm: bool = false             # 연달아 쓰는 기술(사격). 초당 네댓 번 어두워졌다 밝아지면 눈이 간다. 고리만 옅게 돈다
var _icon: SkillIcon = null

static func of(line: String, col: Color) -> HudSlot:
	var s := HudSlot.new()
	s.accent = col
	s.custom_minimum_size = Vector2(SIDE, SIDE)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := SkillIcon.new()
	ic.skill_id = line
	ic.tint = col
	ic.size = Vector2(ICON_BASE, ICON_BASE)
	ic.scale = Vector2.ONE * ICON_K
	ic.position = Vector2.ONE * (SIDE - ICON_BASE * ICON_K) * 0.5
	s.add_child(ic)
	s._icon = ic
	return s

# 남은 시간과 전체 시간. show_secs 는 숫자로도 셀 것인지.
func cooldown(remaining: float, full: float, show_secs: bool = false) -> void:
	var r: float = 1.0 if full <= 0.0 else 1.0 - clampf(remaining / full, 0.0, 1.0)
	_apply(r, int(ceil(remaining)) if show_secs and r < 1.0 else 0, charges, max_charges)

func hold(cur: int, most: int) -> void:
	_apply(ratio, secs, cur, most)

func _apply(r: float, s: int, c: int, m: int) -> void:
	# 고리는 1/60 바퀴 단위로만 다시 그린다. 가만히 있을 때는 그리지 않는다.
	if int(r * 60.0) == int(ratio * 60.0) and s == secs and c == charges and m == max_charges:
		return
	ratio = r
	secs = s
	charges = c
	max_charges = m
	_icon.modulate = Color(1, 1, 1, 1.0 if calm or r >= 1.0 or c > 0 else (0.0 if s > 0 else 0.5))
	queue_redraw()

func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = SIDE * 0.5 - 2.0
	var track: Color = Color(accent.r, accent.g, accent.b, 0.42) if calm else Color(UiKit.SOFT.r, UiKit.SOFT.g, UiKit.SOFT.b, 0.30)
	draw_arc(c, r, 0.0, TAU, 40, track, 3.25, true)
	if ratio >= 1.0:
		draw_arc(c, r, 0.0, TAU, 40, Color(accent.r, accent.g, accent.b, 0.90), 3.25, true)
	elif ratio > 0.01:
		draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * ratio, 40, Color(accent.r, accent.g, accent.b, 0.70), 3.25, true)
	if secs > 0 and charges <= 0:
		var f: Font = UiKit.font(1)
		var w: float = f.get_string_size(str(secs), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.NOTE).x
		draw_string(f, c + Vector2(-w * 0.5, UiKit.NOTE * 0.36), str(secs), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.NOTE, UiKit.TEXT)
	if max_charges > 1:
		for k in max_charges:
			var at: Vector2 = c + Vector2((k - (max_charges - 1) * 0.5) * 8.0, r)
			draw_circle(at, 4.0, UiKit.INK, true, -1.0, true)
			draw_circle(at, 2.6, accent if k < charges else UiKit.FAINT, true, -1.0, true)
