class_name CutBeam
extends Node2D

# 선로 위를 낮게 가로지른 들보. 열차의 지붕보다 조금 높아서, 지붕에 선 사람은 뛰어넘어야 한다. 경비도 여기에 걸리면 떨어진다.

const LOW: float = 4.0                   # 지붕에서 들보의 아래까지
const TALL: float = 26.0
const HALF: float = 13.0

var stage: CutLine = null
var _met: Dictionary = {}

func rect() -> Rect2:
	var top: float = stage.train.roof() - LOW - TALL
	return Rect2(global_position.x - HALF, top, HALF * 2.0, TALL)

func _touches(at: Vector2, half: float) -> bool:
	var r: Rect2 = rect()
	return at.x + half > r.position.x and at.x - half < r.end.x and at.y > r.position.y + 5.0 and at.y - 52.0 < r.end.y

func _physics_process(_delta: float) -> void:
	if stage.falling or not stage.train.riding():
		return
	var p: Player = stage.agent()
	if not _met.has(0) and _touches(p.global_position, 12.0):
		_met[0] = true
		p.take_hit(1, true)
		p.apply_knockback(Vector2(-330.0, -250.0), 0.20)
		Fx.impact(stage.host, p.global_position + Vector2(10.0, -26.0), Vector2.LEFT, Fx.Mat.METAL)
	for e in stage.foes():
		if not _met.has(e.get_instance_id()) and absf(e.global_position.y - stage.train.roof()) < 60.0 and _touches(e.global_position, 14.0):
			_met[e.get_instance_id()] = true
			CutStage.strike(e, 99, 0, true)
			stage.quake(5.0, 0.16)

func _draw() -> void:
	var r: Rect2 = rect()
	r.position -= global_position
	draw_rect(r, Color(0.30, 0.31, 0.34))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 4.0)), Color(0.85, 0.66, 0.20))
	draw_rect(r, Color(0.85, 0.66, 0.20), false, 2.0)
