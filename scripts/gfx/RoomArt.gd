class_name RoomArt
extends RefCounted

# 방 그림 배정. 계열 파일(scripts/gfx/rooms)에 차례로 물어 그릴 줄 아는 곳이 있으면 배경과 바닥, 발판, 벽의
# 겉모습을 새로 그리고 true 를 돌려준다. Stage 는 true 를 받으면 예전 배경을 건너뛴다.
# 판정(충돌)과 장치는 여전히 Stage 가 만든다. 쓰는 법과 규칙은 docs/design/gfx_guide.md.
# 환경 변수: OLD_ART=1 이면 예전 배경으로 그린다(비교용). ART_TIME=1 이면 만드는 데 걸린 시간을 찍는다.

static func build(stage: Node2D, layout: Dictionary, world: Vector2, ground_y: float, camera_mode: String) -> bool:
	if layout.is_empty() or OS.get_environment("OLD_ART") == "1":
		return false
	var t0: int = Time.get_ticks_usec()
	var c: RoomCtx = RoomCtx.make(stage, layout, world, ground_y, camera_mode)
	var done: bool = Outskirts.build(c) or Underground.build(c) or Waterworks.build(c) or Power.build(c) \
		or Cargo.build(c) or Security.build(c) or Servers.build(c) or Sealed.build(c) or Escapes.build(c) or CoreRooms.build(c)
	if done and OS.get_environment("ART_TIME") == "1":
		print("[ART] %s s%d %.1f ms" % [c.rid, c.seg, float(Time.get_ticks_usec() - t0) / 1000.0])
	return done
