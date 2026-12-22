class_name Waterworks
extends RefCounted

# 옛 배수로 두 방, 배수 펌프장, 냉각 시설 세 방, 응축기 구역 세 방.

# 등록된 방이면 그리고 true 를 돌려준다.
static func build(_c: RoomCtx) -> bool:
	return false
