class_name CutScan
extends CutPipes

# 케이블로 조종되는 스캔 빔. 옛 VEIL 이 쥐고 있는 동안에는 빛이 통로를 훑으며 숨지 않은 요원을 친다(SweepBeam 그대로). 케이블은 천장의 레일을 따라간다.
# 배전함이 뜯기면 빛이 꺼지고 대차가 그 자리에 선다. VEIL 의 빛이 레일을 타고 대차까지 가면 하늘빛으로 켜져서, 요원의 앞을 훑고 지나가며 경비의 눈을 부시게 한다.
# 눈이 부신 경비는 잠깐 쏘지 못하고 방패도 내린다. 빛의 바로 뒤를 따라 달리면 그사이에 지나갈 수 있다.
#
# 빔과 레일은 "sweep_beam" 이 이미 세워 두었다. 관문이 빔을 따라 열리는 방이면(mid_gate 의 mode 가 beam), 이어받은 다음에는 관문이 열린 채로 남는다.

const OVER: float = 15.0                 # 케이블은 레일의 이만큼 위를 지난다
const BLIND: float = 1.35                # 빛이 지나간 경비가 앞을 보지 못하는 시간
const BLIND_WIDE: float = 2.6            # 이어받고 처음 훑을 때
const GLOW := Color(0.72, 0.95, 1.0)     # 얼굴에 닿은 빛

var beam: SweepBeam = null
var _was: float = 0.0                    # 지난 틱에 빛이 있던 자리

# 본편의 방 자료 한 항목으로 세운다(항목의 뜻은 CutRoom 의 머리말).
static func place(s: CutStage, one: Dictionary) -> CutScan:
	var g := CutScan.new()
	g.stage = s
	g.beam = s.host.gimmicks._sweep_beam_node
	var at: Vector2 = one["box"]
	var run: float = g.beam.y_top - OVER
	var ends: Array[Node2D] = []
	for x: float in [g.beam.x_start, g.beam.x_end]:
		var tip := Node2D.new()
		tip.position = Vector2(x, run)
		s.host.add_child(tip)
		ends.append(tip)
	g._wire(at, run, run, at.y - 52.0, 27.0, ends)
	return g

func _ready() -> void:
	super()
	if BakedDevice.here(CutBox.PAGE):
		CutPole.post(BakedDevice.new(), stage.host.GROUND_Y - position.y, beam.y_top - 12.0 - position.y).commit(self, CutPole.BACK, "Post")
		_crown(Vector2(0.0, -92.0))

# 빔은 앞선 막에서 맡기거나 끊는 다섯 장치에 들지 않는다.
func _kind() -> String:
	return "scan"

func lend() -> void:
	pass

func lose() -> void:
	pass

# ─── 옛 VEIL ───

# 빛이 켜져 있는 동안 보랏빛이 레일의 케이블로 몰려간다.
func _beat(delta: float) -> void:
	for c in lines:
		c.rush = move_toward(c.rush, 1.0 if beam._phase != "rest" else 0.0, delta * 5.0)

func _halt(_end: Node2D) -> void:
	beam.halt()

# ─── VEIL ───

# 빛이 멎었으므로 빛을 따라 여닫히던 문도 열린 채로 남는다.
func _on_broken() -> void:
	super()
	stage.host.mid_gate.keep_open()

func _on_cut() -> void:
	super()
	# 빛은 레일의 끝까지 가지만, 대차가 선 자리에 닿으면 켜진다.
	for i in _ends.size():
		var c: CutCable = lines[_of[i]]
		_far[i] = minf(_far[i], absf(beam._head_x() - position.x) + position.y - _ends[i].position.y)

func _greet(_end: Node2D) -> void:
	if beam.ours:
		return
	beam.take(CutCable.CYAN)
	_was = beam._beam_x
	stage.host.mid_gate.keep_open()
	SfxPlayer.play_at("light_clunk", Vector2(beam._head_x(), beam.y_top))
	FxLight.flash(Vector2(beam._head_x(), beam.y_top + 18.0), CutCable.CYAN, 2.6, 300.0, 0.5, 60.0, 5.0)

func _work(_delta: float) -> void:
	if not beam.ours:
		return
	if beam._phase == "sweep":
		for e in stage.foes():
			var x: float = e.global_position.x
			if x > _was - beam.beam_half and x <= beam._beam_x + beam.beam_half and CutLight.KINDS.has(e.behavior.id) and not e.harmless and e.senses.dazed < BLIND - 0.2:
				e.dazzle(BLIND_WIDE if beam.wide else BLIND, x - 200.0)
				FxLight.flash(CutLight._face(e) + Vector2(-24.0, -10.0), GLOW, 1.8, 220.0, 0.35, 6.0, 6.0)
		_was = beam._beam_x
	else:
		_was = beam._from

func _draw() -> void:
	if _head == null:
		draw_rect(Rect2(-5.0, beam.y_top - 12.0 - position.y, 10.0, stage.host.GROUND_Y - beam.y_top + 12.0), Color(0.13, 0.14, 0.165))
		draw_rect(Rect2(-17.0, -118.0, 34.0, 52.0), Color(0.17, 0.18, 0.21))

# 이어받으면 눈을 부시게 할 적인가(CutRoom.covers).
func covers(e: Enemy) -> bool:
	return CutLight.KINDS.has(e.behavior.id)
