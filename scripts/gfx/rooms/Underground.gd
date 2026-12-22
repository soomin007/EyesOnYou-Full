class_name Underground
extends RefCounted

# 지하 주차장, 차량 엄폐 통로 두 방, 폐쇄 지하철 세 방.

# 등록된 방이면 그리고 true 를 돌려준다.
static func build(_c: RoomCtx) -> bool:
	return false
