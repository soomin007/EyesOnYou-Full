class_name MapsRush

# 방마다 떼로 몰려오는 경비(scripts/stage/StageRush.gd). 이 표는 python tools/rush_plan.py 가 쓴다. 손으로 고치지 않는다.
# x 는 요원이 지나면 무리가 오는 선이고, men 은 한 사람씩 내려오는 자리다. 웨이브가 있는 방은 wave(첫 웨이브가 0)와 after(초)로 적는다.
# 방에 직접 "rush" 를 적으면 이 표보다 먼저 쓴다(MapData.room).

const ROWS: Dictionary = {
	"route_core_defense:0": [
		{"wave": 0, "after": 6.0, "men": [500.0, 550.0, 600.0, 1480.0, 1530.0]},
		{"wave": 1, "after": 5.0, "men": [500.0, 550.0, 600.0, 1420.0, 1480.0, 1530.0]},
		{"wave": 2, "after": 5.0, "men": [500.0, 550.0, 600.0, 1420.0, 1480.0, 1530.0]},
		{"wave": 2, "after": 14.0, "men": [500.0, 550.0, 600.0, 1420.0, 1480.0, 1530.0]},
		{"wave": 3, "after": 6.0, "men": [500.0, 550.0, 600.0, 1420.0, 1480.0, 1530.0]},
	],
}
