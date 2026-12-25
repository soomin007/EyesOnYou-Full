class_name CutMark
extends Node2D

# VEIL 이 아직 끊지 않은 접속함에 그려 주는 표시. 네 모서리의 꺾쇠와, 남은 발 수만큼의 짧은 줄이다.
# 요원이 쏘아 맞힐 만한 거리에 들어와야 뜬다. 화면 밖의 것을 미리 알려 주지 않는다. VEIL 이 말로 가리키는 동안에는 멀리 있어도 뜬다.
# VEIL 의 회선이 지나는 하늘빛 접속함에는 꺾쇠를 그리지 않는다. 꺾쇠는 쏘아 달라는 표시인데, 그것은 요원이 정할 일이다. 요원이 쏘기
# 시작한 다음에만 남은 발 수를 보여 준다.

const NEAR: float = 760.0

var stage: CutStage = null
var _k: Dictionary = {}                  # 접속함의 번호 → 뜬 정도(0~1)
var _pop: Dictionary = {}                # 방금 맞아 벌어진 정도

func _ready() -> void:
	z_index = 6
	material = Fx.material()

func _process(delta: float) -> void:
	var p: Player = stage.agent()
	for b in stage.boxes:
		if not is_instance_valid(b):
			continue
		var id: int = b.get_instance_id()
		var on: bool = not b.done and p != null and (b.global_position.distance_to(p.global_position) < NEAR or stage.points_at(b)) \
			and (b.tint != CutCable.CYAN or b.left < CutBox.NEED)
		_k[id] = move_toward(float(_k.get(id, 0.0)), 1.0 if on else 0.0, delta * (5.0 if on else 9.0))
	queue_redraw()

func _draw() -> void:
	var c: Color = CutCable.CYAN
	for b in stage.boxes:
		if not is_instance_valid(b):
			continue
		var k: float = float(_k.get(b.get_instance_id(), 0.0))
		if k <= 0.01:
			continue
		var at: Vector2 = b.global_position
		var half: Vector2 = CutBox.SIZE * 0.5 + Vector2(9.0, 9.0) * (1.0 + (1.0 - k) * 1.6 + b.glow * 0.7)
		var col := Color(c.r, c.g, c.b, 0.85 * k)
		for sx: float in ([-1.0, 1.0] if b.tint != CutCable.CYAN else []):
			for sy: float in [-1.0, 1.0]:
				var corner: Vector2 = at + Vector2(half.x * sx, half.y * sy)
				Fx.thread(self, corner, corner - Vector2(11.0 * sx, 0.0), 2.6, col, 1.1)
				Fx.thread(self, corner, corner - Vector2(0.0, 11.0 * sy), 2.6, col, 1.1)
		for i in b.left:
			var x: float = at.x + (float(i) - float(CutBox.NEED - 1) * 0.5) * 11.0
			Fx.thread(self, Vector2(x - 3.0, at.y + half.y + 9.0), Vector2(x + 3.0, at.y + half.y + 9.0), 2.6, col, 1.2)
