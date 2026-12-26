extends Node

# 한두 장만 다르게 나오고 마는 장면을 찾는다. 화면이 바뀐 첫 장면에 빛이 통째로 켜지거나 그림이 비어 있는 일이 그렇다.
# 초당 60장으로 도는 이 컴퓨터에서는 눈에 띄지 않지만, 웹에서는 화면이 바뀐 첫 장면이 0.1초 가까이 머물러 번쩍임으로 보인다.
#
# FLASH_WATCH=1 을 주고 사진을 찍으면 UiShots 와 MapShots 가 켠다.
#   FLASH_WATCH=1 python tools/map_shots.py run <폴더> --scene ui --shards 3      화면
#   FLASH_WATCH=1 python tools/map_shots.py run <폴더> --shards 3                방이 열린 뒤 40장
# 화면을 16x9 칸으로 나누어 칸마다 밝기를 재고, 앞뒤 장면보다 한꺼번에 밝거나 어두운 칸이 여럿이면 <폴더>/flash/ 에 앞, 그 장면, 뒤를 나란히 남긴다.

const GRID: Vector2i = Vector2i(16, 9)
const DOTS: Vector2i = Vector2i(64, 36)      # 칸마다 이 점들을 읽어 평균을 낸다
const STEP: float = 0.09                     # 앞뒤보다 이만큼 밝거나 어두우면 튄 것이다(0~1)
const CELLS: int = 5                         # 튄 칸이 이만큼은 되어야 적는다
const LONG: int = 3                          # 길어야 이만큼 이어지고 마는 것만 찾는다

var on: bool = true
var out: String = ""
var tag: String = ""
var found: int = 0
var _ring: Array = []                        # [밝기 배열, 그림] 최근 다섯 장
var _frame: int = 0
var _rest: int = 0                           # 방금 적었으면 잠깐 쉰다

static func attach(host: Node, folder: String) -> Node:
	var w: Node = (load("res://tools/FlashWatch.gd") as GDScript).new()
	w.set("out", folder + "/flash")
	w.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(w)
	return w

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.frame_post_draw.connect(_look)

# 게임에서 화면이 바뀌면 새 화면은 _process 가 한 번도 돌기 전에 먼저 그려진다. 그 첫 장면까지 보려고, 그려질 때까지 세워 둔다.
static func hold(n: Node) -> void:
	var was: Node.ProcessMode = n.process_mode
	n.process_mode = Node.PROCESS_MODE_DISABLED
	await RenderingServer.frame_post_draw
	if is_instance_valid(n):
		n.process_mode = was

# 여기서부터 다른 화면이다. 앞 화면과 견주지 않는다.
func cut(what: String) -> void:
	on = true
	tag = what
	_ring.clear()
	_frame = 0

func _look() -> void:
	if not on:
		return
	var img: Image = get_viewport().get_texture().get_image()
	if img == null:
		return
	_frame += 1
	_rest -= 1
	_ring.append([_cells(img), img])
	if _ring.size() > LONG + 2:
		_ring.pop_front()
	if _rest > 0:
		return
	for n in range(1, LONG + 1):
		if (_ring.size() >= n + 2 or _frame == n + 1) and _odd(n):
			return

func _cells(img: Image) -> PackedFloat32Array:
	var data: PackedByteArray = img.get_data()
	var w: int = img.get_width()
	var h: int = img.get_height()
	var by: int = data.size() / (w * h)
	var v := PackedFloat32Array()
	v.resize(GRID.x * GRID.y)
	for y in DOTS.y:
		var row: int = int((float(y) + 0.5) * float(h) / float(DOTS.y)) * w
		for x in DOTS.x:
			var at: int = (row + int((float(x) + 0.5) * float(w) / float(DOTS.x))) * by
			v[(y * GRID.y / DOTS.y) * GRID.x + x * GRID.x / DOTS.x] += float(data[at]) * 0.3 + float(data[at + 1]) * 0.59 + float(data[at + 2]) * 0.11
	var many: float = 255.0 * float(DOTS.x * DOTS.y) / float(GRID.x * GRID.y)
	for i in v.size():
		v[i] /= many
	return v

# 칸을 통째로 잰 밝기. 점으로 읽는 것보다 느려서, 튄 것 같을 때만 부른다.
func _whole(img: Image) -> PackedFloat32Array:
	var small: Image = img.duplicate()
	while small.get_width() > 320:
		small.shrink_x2()
	var w: int = small.get_width()
	var h: int = small.get_height()
	var v := PackedFloat32Array()
	var many := PackedInt32Array()
	v.resize(GRID.x * GRID.y)
	many.resize(v.size())
	for y in h:
		for x in w:
			var i: int = (y * GRID.y / h) * GRID.x + x * GRID.x / w
			v[i] += small.get_pixel(x, y).get_luminance()
			many[i] += 1
	for i in v.size():
		v[i] /= float(many[i])
	return v

# 앞과 뒤와 그 사이의 장면들을 차례로 받아 [밝아진 칸, 어두워진 칸, 가장 큰 차이]를 낸다.
func _judge(v: Array) -> Array:
	var a: PackedFloat32Array = v[0]
	var e: PackedFloat32Array = v[1]
	var up: int = 0
	var down: int = 0
	var most: float = 0.0
	for i in a.size():
		var low: float = INF
		var high: float = -INF
		for k in range(2, v.size()):
			var m: float = (v[k] as PackedFloat32Array)[i]
			low = minf(low, m)
			high = maxf(high, m)
		var over: float = low - maxf(a[i], e[i])
		var under: float = minf(a[i], e[i]) - high
		up += 1 if over > STEP else 0
		down += 1 if under > STEP else 0
		most = maxf(most, maxf(over, under))
	return [up, down, most]

# 맨 뒤의 장면 바로 앞에 n 장짜리로 튄 것이 있는가. 화면이 막 바뀌어 앞 장면이 없으면 뒤와만 견준다.
func _odd(n: int) -> bool:
	var last: int = _ring.size() - 1
	var first: int = maxi(0, last - n - 1) if _frame > n + 1 else last
	var at: Array = [first, last] + range(last - n, last)
	var got: Array = _judge(at.map(func(i: int) -> PackedFloat32Array: return _ring[i][0]))
	var up: int = got[0]
	var down: int = got[1]
	var most: float = got[2]
	if maxi(up, down) < CELLS:
		return false
	# 점으로 읽은 밝기는 가는 빛줄기가 점과 점 사이를 오갈 때에도 튄다(흔들리는 화면 속의 레이저). 칸을 통째로 재어도 달라졌을 때만 적는다.
	if float(_judge(at.map(func(i: int) -> PackedFloat32Array: return _whole(_ring[i][1])))[2]) < STEP * 0.5:
		return false
	found += 1
	_rest = 6
	var name_: String = "%s_%03d" % [tag, _frame - n]
	print("[FLASH] %s %d번째 장면부터 %d장, %s 칸 %d개, 가장 큰 차이 %.2f" % [tag, _frame - n, n, "밝아진" if up >= down else "어두워진", maxi(up, down), most])
	var one := Vector2i(640, 640 * int(_ring[last][1].get_height()) / int(_ring[last][1].get_width()))
	var sheet: Image = Image.create_empty(one.x * 3, one.y, false, Image.FORMAT_RGBA8)
	for k in 3:
		var pic: Image = (_ring[[first, last - n, last][k]][1] as Image).duplicate()
		pic.convert(Image.FORMAT_RGBA8)
		pic.resize(one.x, one.y, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(pic, Rect2i(Vector2i.ZERO, one), Vector2i(one.x * k, 0))
	sheet.save_png("%s/%s.png" % [out, name_])
	return true
