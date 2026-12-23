class_name RoomArt
extends RefCounted

# 방 그림 배정. 계열 파일(scripts/gfx/rooms)에 차례로 물어 그릴 줄 아는 곳이 있으면 배경과 바닥, 발판, 벽의
# 겉모습을 그리고 true 를 돌려준다. 맡은 곳이 없으면 false 이고, Stage 는 단색으로 자리만 보여 준다.
# 판정(충돌)과 장치는 여전히 Stage 가 만든다. 쓰는 법과 규칙은 docs/design/gfx_guide.md.

const KEEP: int = 4   # 최근에 그린 방 메시를 이만큼 들고 있는다. 죽고 다시 시작할 때 새로 그리지 않는다.

static var _kept: Dictionary = {}
static var _order: Array[String] = []

static func build(stage: Node2D, layout: Dictionary, world: Vector2, ground_y: float, camera_mode: String) -> bool:
	if layout.is_empty():
		return false
	var c: RoomCtx = RoomCtx.make(stage, layout, world, ground_y, camera_mode)
	RoomPages.arrive(c.rid, c.seg)
	if BakedRoom.build(c):   # 3D 로 구운 그림이 있는 방(견본). 스위치가 꺼져 있으면 늘 거짓이다
		return true
	var key: String = "%s:%d:%d:%s" % [c.rid, c.seg, c.act, c.view]
	if _kept.has(key):
		for part in _kept[key]:
			var a: Array = part
			MeshPainter.mount(stage, a[0], a[1], a[2])
		return true
	MeshPainter.tape = []
	MeshPainter.taping = true
	var done: bool = Outskirts.build(c) or Grounds.build(c) or Underground.build(c) or Waterworks.build(c) or Power.build(c) \
		or Cargo.build(c) or Security.build(c) or Servers.build(c) or Sealed.build(c) or Escapes.build(c) or CoreRooms.build(c)
	MeshPainter.taping = false
	if done:
		_kept[key] = MeshPainter.tape
		_order.append(key)
		if _order.size() > KEEP:
			_kept.erase(_order.pop_front())
	MeshPainter.tape = []
	return done

# 저장해 둔 메시를 버린다(시간을 재거나 비교할 때).
static func forget() -> void:
	_kept.clear()
	_order.clear()
