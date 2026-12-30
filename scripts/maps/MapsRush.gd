class_name MapsRush

# 방마다 떼로 몰려오는 경비(scripts/stage/StageRush.gd). 이 표는 python tools/rush_plan.py 가 쓴다. 손으로 고치지 않는다.
# x 는 요원이 지나면 무리가 오는 선이고, men 은 한 사람씩 내려오는 자리다. 웨이브가 있는 방은 wave(첫 웨이브가 0)와 after(초)로 적는다.
# 방에 직접 "rush" 를 적으면 이 표보다 먼저 쓴다(MapData.room).

const ROWS: Dictionary = {
	"route_core_defense:0": [
		{"wave": 0, "after": 5.0, "men": [1790.0, 1840.0]},
		{"wave": 0, "after": 7.2, "men": [1790.0, 1840.0], "next": true},
		{"wave": 0, "after": 9.4, "men": [1790.0, 1840.0], "next": true},
		{"wave": 1, "after": 8.0, "men": [1790.0, 1840.0]},
		{"wave": 1, "after": 10.2, "men": [1790.0, 1840.0], "next": true},
		{"wave": 1, "after": 12.4, "men": [90.0, 140.0], "next": true},
		{"wave": 1, "after": 14.6, "men": [90.0, 140.0], "next": true},
		{"wave": 2, "after": 6.0, "men": [1790.0, 1840.0]},
		{"wave": 2, "after": 8.2, "men": [1790.0, 1840.0], "next": true},
		{"wave": 2, "after": 10.4, "men": [1790.0, 1840.0], "next": true},
		{"wave": 2, "after": 12.6, "men": [90.0, 140.0], "next": true},
		{"wave": 2, "after": 14.8, "men": [90.0, 140.0], "next": true},
		{"wave": 2, "after": 17.0, "men": [90.0, 140.0], "next": true},
		{"wave": 3, "after": 9.0, "men": [90.0, 140.0]},
		{"wave": 3, "after": 11.2, "men": [90.0, 140.0], "next": true},
		{"wave": 3, "after": 13.4, "men": [1790.0, 1840.0], "next": true},
		{"wave": 3, "after": 15.6, "men": [1790.0, 1840.0], "next": true},
		{"wave": 3, "after": 17.8, "men": [1790.0, 1840.0], "next": true},
		{"wave": 3, "after": 20.0, "men": [1790.0, 1840.0], "next": true},
		{"wave": 4, "after": 8.0, "men": [90.0, 140.0]},
		{"wave": 4, "after": 10.2, "men": [90.0, 140.0], "next": true},
		{"wave": 4, "after": 12.4, "men": [90.0, 140.0], "next": true},
		{"wave": 4, "after": 14.6, "men": [90.0, 140.0], "next": true},
		{"wave": 4, "after": 16.8, "men": [1790.0, 1840.0], "next": true},
		{"wave": 4, "after": 19.0, "men": [1790.0, 1840.0], "next": true},
		{"wave": 5, "after": 6.0, "men": [1790.0, 1840.0]},
		{"wave": 5, "after": 8.2, "men": [1790.0, 1840.0], "next": true},
		{"wave": 5, "after": 10.4, "men": [1790.0, 1840.0], "next": true},
		{"wave": 5, "after": 12.6, "men": [90.0, 140.0], "next": true},
		{"wave": 5, "after": 14.8, "men": [90.0, 140.0], "next": true},
		{"wave": 5, "after": 17.0, "men": [90.0, 140.0], "next": true},
		{"wave": 6, "after": 8.0, "men": [90.0, 140.0]},
		{"wave": 6, "after": 10.2, "men": [90.0, 140.0], "next": true},
		{"wave": 6, "after": 12.4, "men": [90.0, 140.0], "next": true},
		{"wave": 6, "after": 14.6, "men": [90.0, 140.0], "next": true},
		{"wave": 6, "after": 16.8, "men": [1790.0, 1840.0], "next": true},
		{"wave": 6, "after": 19.0, "men": [1790.0, 1840.0], "next": true},
		{"wave": 6, "after": 21.2, "men": [1790.0, 1840.0], "next": true},
		{"wave": 6, "after": 23.4, "men": [1790.0, 1840.0], "next": true},
	],
}
