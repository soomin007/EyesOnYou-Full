class_name CutMark
extends Node2D

# VEIL 이 아직 이어받지 않은 배전함에 그려 주는 표시. 네 모서리의 꺾쇠이고, 요원이 다가갈수록 함에 바짝 모인다. 손을 대 달라는 뜻이다.
# 총에 맞은 함에는 부서지기까지 남은 발 수만큼의 짧은 줄이 그 밑에 뜬다.
# 요원이 어느 만큼 가까이 와야 뜬다. 화면 밖의 것을 미리 알려 주지 않는다. VEIL 이 말로 가리키는 동안에는 멀리 있어도 뜬다.
# 다음에 손댈 것으로 정해진 배전함(CutBox.sought)은 화면 밖에 있어도 가장자리에 작은 꺾쇠와 화살촉으로 어느 쪽인지 알린다. 막 3의 보스 방에서 쓴다.
# VEIL 의 회선이 지나는 하늘빛 배전함에는 꺾쇠를 그리지 않는다. 그것을 끊을지는 요원이 정할 일이다. 쏘기 시작한 다음에만 남은 발 수를 보여 준다.

const NEAR: float = 760.0
const CLOSE: float = 70.0                # 이만큼 다가가면 꺾쇠가 다 모인다
const EDGE: Vector2 = Vector2(58.0, 150.0)      # 화면의 가장자리에서 이만큼 안쪽에 그린다. 위아래로는 체력 막대와 자막을 비킨다

var stage: CutStage = null
var _k: Dictionary = {}                  # 배전함의 번호 → 뜬 정도(0~1)
var _pop: Dictionary = {}                # 방금 맞아 벌어진 정도

func _ready() -> void:
	z_index = 6
	material = Fx.material()

func _process(delta: float) -> void:
	var p: Player = stage.agent()
	var blind: bool = stage.host.outage.unseen()      # VEIL 이 요원 곁에 없으면 그려 줄 수도 없다
	for b in stage.boxes:
		if not is_instance_valid(b):
			continue
		var id: int = b.get_instance_id()
		var on: bool = not blind and not b.done and p != null and (b.sought or b.global_position.distance_to(p.global_position) < NEAR or stage.points_at(b)) \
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
		if b.sought and _off_screen(at, k):
			continue
		var off: float = smoothstep(CLOSE, NEAR * 0.6, b.global_position.distance_to(stage.agent().global_position + Vector2(0.0, -28.0))) if b.hands else 1.0      # 끊기로 한 함은 쏘는 것이다
		var half: Vector2 = CutBox.SIZE * 0.5 + Vector2(7.0, 7.0) * (1.0 + (1.0 - k) * 1.6 + off * 1.8 + b.glow * 0.7)
		var col := Color(c.r, c.g, c.b, 0.85 * k)
		for sx: float in ([-1.0, 1.0] if b.tint != CutCable.CYAN else []):
			for sy: float in [-1.0, 1.0]:
				var corner: Vector2 = at + Vector2(half.x * sx, half.y * sy)
				Fx.thread(self, corner, corner - Vector2(11.0 * sx, 0.0), 2.6, col, 1.1)
				Fx.thread(self, corner, corner - Vector2(0.0, 11.0 * sy), 2.6, col, 1.1)
		for i in (b.left if b.left < CutBox.NEED or not b.hands else 0):
			var x: float = at.x + (float(i) - float(CutBox.NEED - 1) * 0.5) * 11.0
			Fx.thread(self, Vector2(x - 3.0, at.y + half.y + 9.0), Vector2(x + 3.0, at.y + half.y + 9.0), 2.6, col, 1.2)

# 화면 밖의 배전함이면 가장자리에 방향을 그리고 참을 준다. 크기는 화면에서 잰다.
func _off_screen(at: Vector2, k: float) -> bool:
	var inv: Transform2D = get_viewport().get_canvas_transform().affine_inverse()
	var seen: Rect2 = inv * get_viewport().get_visible_rect()
	if seen.has_point(at):
		return false
	var u: float = inv.get_scale().x
	var room: Rect2 = seen.grow_individual(-EDGE.x * u, -EDGE.y * u, -EDGE.x * u, -EDGE.y * u)
	var spot: Vector2 = at.clamp(room.position, room.end)
	var way: Vector2 = (at - spot).normalized()
	var beat: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)      # 1초에 한 번
	var c := Color(CutCable.CYAN.r, CutCable.CYAN.g, CutCable.CYAN.b, (0.62 + 0.30 * beat) * k)
	var half: Vector2 = Vector2(15.0, 17.0) * u
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var corner: Vector2 = spot + Vector2(half.x * sx, half.y * sy)
			Fx.thread(self, corner, corner - Vector2(8.0 * u * sx, 0.0), 2.6 * u, c, 1.1)
			Fx.thread(self, corner, corner - Vector2(0.0, 8.0 * u * sy), 2.6 * u, c, 1.1)
	var tip: Vector2 = spot + way * (34.0 + 5.0 * beat) * u
	for side: float in [-1.0, 1.0]:
		Fx.thread(self, tip, tip + way.rotated(side * PI * 0.76) * 15.0 * u, 3.4 * u, c, 1.3)
	return true
