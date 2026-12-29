class_name CutCrumble
extends CutRoom

# 파기한 판의 정비 복도(MapsEscape._escape_destroy_mezz). 지나온 쪽에서 천장이 기둥 한 칸씩 내려앉으며 따라온다(CaveIn, 무너지는 터널와 같은 것).
# 남은 경비도 같은 쪽으로 달아난다. 요원을 보지도 쏘지도 않는다.

const POSTS: Array = [-320.0, 18.0, 212.0, 786.0, 1246.0, 1776.0, 2172.0]      # 천장을 받치는 기둥이 선 자리(tools/bake/rooms/escape_destroy_1.gd 의 POSTS)
const CEILING: float = 134.0
const START: float = -430.0
const PACE: float = 196.0
const GAP: float = 560.0
const RUN_AT: float = 560.0

var chase: CaveIn = null

func furnish() -> void:
	super()
	chase = CaveIn.of(self, POSTS, START, CEILING)      # 방에 들어가는 것까지 거기서 한다
	chase.max_gap = GAP
	chase.catchup = 330.0

func line_from() -> float:
	return chase.line()

func run(delta: float) -> void:
	super(delta)
	var p: Player = agent()
	chase.speed = PACE
	chase.press(p, delta)
	for e in foes():
		if not e.flees and e.global_position.x - p.global_position.x < RUN_AT:
			e.flees = true
			e.dir = 1
		elif e.flees and e.global_position.x > host._goal_pos.x - 14.0:
			e.queue_free()

func run_out(_delta: float) -> void:
	chase.speed = 0.0
