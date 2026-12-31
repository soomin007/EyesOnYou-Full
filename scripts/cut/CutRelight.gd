class_name CutRelight
extends Node2D

# 통신 두절 구역의 등과 통신을 함께 쥔 케이블(StageOutage). 배전함 하나가 등 몇 개를 맡는다. 손을 대면 VEIL 의 빛이 케이블을 타고
# 천장으로 올라가 등이 하나씩 켜지고, 부수면 케이블이 끊어지면서 켜진다. 어느 쪽이든 VEIL 이 잃었던 것을 한 가지 되찾는다.
#   lamps  맡은 등이 방 자료 "outage" 의 몇 번째인가
#   gun    같은 배전함에 포탑이 매여 있다

const UP: float = 98.0                  # 천장 밑 케이블 선반의 높이

var stage: CutStage = null
var box: CutBox = null
var cable: CutCable = null
var lamps: Array = []
var gun: bool = false

# 방 자료의 한 항목으로 세운다(항목의 뜻은 CutRoom 의 머리말). 다른 장치의 배전함에 함께 달려 있을 때가 많다("with").
static func place(s: CutStage, one: Dictionary) -> CutRelight:
	var g := CutRelight.new()
	g.stage = s
	g.lamps = one["lamps"]
	g.gun = bool(one.get("gun", false))
	g.box = s.box_of(one)
	var plug: Vector2 = one["box"]
	var plan: Dictionary = s.host._map_data["outage"]
	var lamp := Vector2(INF, plan["y"])      # 맡은 등 가운데 배전함에 가장 가까운 것에서 케이블이 내려온다
	for i: int in g.lamps:
		for x: float in plan["tubes"][i]:
			if absf(x - plug.x) < absf(lamp.x - plug.x):
				lamp.x = x
	var down: float = plug.x - (22.0 if one.has("share") else 0.0)      # 다른 장치의 신호등과 케이블이 가운데에 있으면 그 옆으로 내려온다
	g.position = lamp
	g.cable = CutCable.out({"box": plug, "feed": [lamp, Vector2(lamp.x, UP), Vector2(down, UP)]})
	g.cable.poles = []
	s.host.add_child(g.cable)
	if not g.box.is_inside_tree():
		s.host.add_child(g.box)
		g.box.stand(s.host.GROUND_Y)
	g.box.cut.connect(g._on_cut)
	g.box.broken.connect(g._on_broken)
	s.host.add_child(g)
	return g

func _on_cut() -> void:
	if await stage.refill(box, cable):
		stage.host.outage.relight(lamps, gun)
		stage.on_taken(self)

func _on_broken() -> void:
	stage.on_cut(box, cable)
	stage.host.outage.relight(lamps, false)
	stage.on_broken(self)
