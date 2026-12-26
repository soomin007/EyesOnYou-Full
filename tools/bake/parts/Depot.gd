extends "res://tools/bake/parts/Train.gd"

# 막의 끝에 있는 역을 짓는 부품. 막 1의 하역장(rooms/cut_0.gd)과 막 2의 지하 승강장(rooms/dock_0.gd)이 함께 쓴다.
# 선로를 가로막는 벽과 문틀, VEIL 이 켜고 끄는 천장의 등, 천장을 지나는 케이블을 문 고리, 바닥에 묻은 선로, 선로를 달리는 량들이다.
#
#	var dp: RefCounted = Depot.new(kit)
#	dp.y = GROUND        침목의 윗면. 요원이 딛는 바닥이다
#	dp.z = TRACK_Z       두 레일의 가운데
#	dp.high = 130.0      바닥에서 열차의 지붕까지
#
# 등과 열차는 방 파일이 적는 값과 함께 움직인다. setting() 의 "again", beams() 의 "lit", rig() 의 "bulbs" 와 "loose" 와 "track", spots() 이고 cut_0 이 본보기다.

const WING: float = 62.0          # 문을 품은 벽기둥의 반 폭
const LINTEL: float = 20.0        # 문 위를 건너는 벽이 문짝의 반 두께보다 양옆으로 넓은 만큼
const FACE: float = -58.0         # 문을 품은 벽기둥의 앞면. 문짝의 뒤 끝(-56)이 여기에 닿는다
const GUIDE: float = -40.0        # 문짝을 양옆에서 무는 홈 기둥의 앞 끝. 차체의 옆구리에서 4 떨어져 있다
const SLAB: float = 58.0          # 선로를 얹은 콘크리트 바닥의 앞면
const SLEEPER: Color = Color(0.250, 0.222, 0.190)   # 쇳가루가 앉은 콘크리트 침목
const HUE: Color = Color(0.86, 0.97, 1.0)           # VEIL 이 켜는 등의 빛. 흰빛에 하늘색이 조금 섞였다

# ── 선로 ──────────────────────────────────────────────────

# 바닥에 묻은 침목과 그 위의 레일. 열려 있는 바닥 덩어리의 윗면에 함께 담는다. 침목의 윗면이 바닥과 같아서 어디를 밟아도 발이 뜨지 않는다
func sunk_track(a: float, b: float, seed_: int) -> void:
	var d := RandomNumberGenerator.new()
	d.seed = seed_
	var x: float = a + 9.6
	while x < b - 4.0:
		var tone: float = d.randf_range(0.78, 1.16)
		for s in [-1.0, 1.0]:
			k.put(Kit.S.BOX, Vector3(x, y + 2.2, z + 24.1 * float(s)), Vector3(4.6, 2.7, 13.0), Kit.M.CONCRETE, {"tint": SLEEPER * tone, "r": 0.5, "wear": 0.6, "b": Vector4(0.0, 0.0, 0.8, 0.5)})
		x += 19.2
	for s in [-1.0, 1.0]:
		var rz: float = z + 24.1 * float(s)
		_rail(a, b, y, rz, true)
		k.put(Kit.S.BOLTS, Vector3((a + b) * 0.5, y - 1.5, rz), Vector3((b - a) * 0.5, 4.2, 1.0), Kit.M.RUST, {"rot": Vector3(90.0, 0.0, 0.0), "tint": RUSTY, "a": Vector4(9.6, 7.0, 1.0, 0.0)})
		k.mark(Kit.K.SCUFF, Vector3((a + b) * 0.5, y, rz), Vector2((b - a) * 0.5, 13.0), Kit.F.TOP, Color(0.070, 0.046, 0.030), 0.5)

# ── 등 ────────────────────────────────────────────────────

# 새로 단 벽등. 짧은 형광등이다. at 은 벽의 앞면에서 등의 가운데 자리, half 는 반 길이다
func wall_tube(at: Vector3, half: float, power: float, group: int, col: Color = Color(0.86, 0.95, 1.0)) -> void:
	k.card(at.z + 13.0)
	p.plate(at + Vector3(-half - 3.0, -7.0, 0.0), at + Vector3(half + 3.0, -1.0, 13.0), Parts.STEEL * 0.8, 0.3)
	k.uncard()
	lens(at + Vector3(0.0, 1.0, 9.0), Vector3(half, 0.0, 0.0), Vector3(0.0, 1.8, -2.4), Vector3(0.0, 0.8, 0.6), power, {"group": group, "col": col, "shine": 5.0, "inner": 52.0, "outer": 86.0})

# 천장에 매단 등. VEIL 의 빛이 케이블을 타고 지나가면 하나씩 켜진다. at 은 유리의 높이, up 은 봉이 매달린 천장, group 은 그 등만의 빛 묶음이다
func highbay(x: float, at: float, up: float, power: float, group: int) -> void:
	var iron: Color = Color(0.092, 0.102, 0.108)
	k.card(12.0)
	for s in [-1.0, 1.0]:
		dull(Vector3(x + 15.0 * float(s), up, 0.0), Vector3(x + 15.0 * float(s), at - 18.0, 0.0), 1.1)
	k.put(Kit.S.CONE, Vector3(x, at - 10.0, 0.0), Vector3(27.0, 10.0, 18.0), Kit.M.PAINT, {"tint": iron, "wear": 0.4, "a": Vector4(10.0, 27.0, 1.2, 0.0), "b": Vector4(0.6, 0.0, 0.0, 0.0)})
	p.plate(Vector3(x - 17.0, at - 26.0, -8.0), Vector3(x + 17.0, at - 17.0, 8.0), iron * 0.8, 0.4)
	k.put(Kit.S.BALL, Vector3(x, at - 2.0, 0.0), Vector3(15.0, 5.0, 11.0), Kit.M.PANE, {"tint": Color(0.05, 0.055, 0.06), "b": Vector4(0.0, 0.0, 0.8, 1.0)})
	k.uncard()
	# 켜졌을 때의 유리는 켜진 모습에만 담겨 꺼진 유리를 덮는다
	var was: String = k.zone
	k.zone = "lit"
	k.card(13.0)
	k.kind = Kit.LENS
	k.put(Kit.S.BALL, Vector3(x, at - 1.6, 0.0), Vector3(15.8, 6.0, 11.8), Kit.M.LAMP, {"tint": HUE, "b": Vector4(7.0, 0.0, 0.0, 0.0), "r": 0.1})
	k.kind = Kit.SOLID
	k.uncard()
	k.rect_light(Vector3(x, at + 5.0, 0.0), Vector3(13.0, 0.0, 0.0), Vector3(0.0, 0.0, 9.0), Vector3(0.0, 1.0, 0.0), HUE, power, 58.0, 84.0, group)
	k.zone = was

# ── 문틀 ──────────────────────────────────────────────────

# 선로를 가로막는 벽과 거기에 난 문의 틀. 문짝은 게임의 장치다(깊이 -56 부터 44). x 는 문짝의 가운데, half 는 그 반 두께, top 은 열린 자리의 위 끝이다.
# 선로 뒤의 벽기둥, 선로 위를 건너는 벽, 문짝의 뒤 끝을 양옆에서 무는 홈 기둥, 문짝이 내려앉는 문턱으로 되어 있다.
# lid 는 벽기둥의 위 끝이고, crown 은 건너는 벽의 위 끝이다(적지 않으면 lid 와 같다). floor_ 는 문턱을 얹을 바닥 덩어리, lids 는 굽은 천장에 이어지는 평평한 판들의 번호다.
# 건너는 벽은 자리 "over" 에 담는다. 게임이 그 자리를 요원과 케이블보다 앞에 그리게 rig() 의 "floors" 에 {"over": 3} 을 적는다.
func frame(x: float, half: float, top: float, back: float, lid: float, floor_: int, body: Dictionary, over: Dictionary, crown: float = NAN, lids: PackedInt32Array = PackedInt32Array()) -> void:
	k.zone = "near"
	var iron: Dictionary = {"tint": Color(0.098, 0.108, 0.114), "wear": 0.5, "r": 0.8, "b": Vector4(0.8, 0.4, 0.0, 0.0), "takes": true}
	k.solid(Vector3(x - WING, lid, back), Vector3(x + WING, y, FACE), Kit.M.CONCRETE, body, {"sides": "lr"})
	for s in [-1.0, 1.0]:
		var a: float = x + (half + 2.6) * float(s)
		var b: float = x + (half + 12.0) * float(s)
		k.solid(Vector3(minf(a, b), top, FACE), Vector3(maxf(a, b), y, GUIDE), Kit.M.PAINT, iron, {"sides": "lr"})
	k.zone = "over"
	var w: float = half + LINTEL
	var up: float = lid if is_nan(crown) else crown
	k.mass(Vector3(x - w, up, FACE), Vector3(x + w, top, SLAB), {"sides": "lrb", "tol": 5.0, "past": _brow(x, lids)})
	k.block(Vector3(x - w, up, FACE), Vector3(x + w, top - 4.0, SLAB - 0.6), Kit.M.CONCRETE, over)
	k.block(Vector3(x - w - 1.0, top - 15.0, FACE), Vector3(x + w + 1.0, top, SLAB), Kit.M.PAINT, iron)
	k.close()
	for f in [[Vector3(x, top - 7.5, SLAB), Vector2(w, 5.4), Kit.F.WALL], [Vector3(x - w - 1.0, top - 7.5, 0.0), Vector2(56.0, 5.4), Kit.F.SIDE], [Vector3(x + w + 1.0, top - 7.5, 0.0), Vector2(56.0, 5.4), Kit.F.SIDE]]:
		k.mark(Kit.K.HAZARD, f[0], f[1], int(f[2]), Color(0.40, 0.30, 0.035), 0.75, Vector4(17.0, 1.0, 0.0, 0.0))
	k.zone = "near"
	k.reopen(floor_)
	k.block(Vector3(x - half - 9.0, y - 0.6, FACE), Vector3(x + half + 9.0, y + 1.0, SLAB - 5.0), Kit.M.STEEL, {"tint": Color(0.090, 0.092, 0.094), "r": 0.4, "b": Vector4(0.5, 0.0, 0.0, 0.0), "takes": true})
	k.close()

# 문 x 의 양옆에서 천장을 이루는 도형들의 번호. 문 위의 벽은 위로 갈수록 뒤쪽부터 굽은 천장에 묻히는데, 그냥 구우면 묻힌 몫이 검게 담겨 천장을 덮는다.
func _brow(x: float, lids: PackedInt32Array) -> PackedInt32Array:
	var out: PackedInt32Array = lids.duplicate()
	for i in k._p.size():
		var e: Dictionary = k._p[i]
		if int(e["s"]) == Kit.S.HOLED and absf((e["at"] as Vector3).x - x) < (e["h"] as Vector3).z + 200.0:
			out.append(i)
	return out

# ── 천장의 케이블 ─────────────────────────────────────────

# 케이블을 문 고리와 그것을 매단 봉. at 은 위 케이블의 높이, up 은 봉이 박힌 천장이다. two 면 12px 밑에 나란히 가는 둘째 케이블도 문다
func ring(x: float, at: float, up: float, two: bool) -> void:
	k.card(5.0)
	for on in [at, at + 12.0]:
		if on > at and not two:
			continue
		k.put(Kit.S.TUBE, Vector3(x, float(on), 0.0), Vector3(6.6, 2.6, 6.6), Kit.M.GALV, {"rot": Vector3(0.0, 0.0, 90.0), "tint": Parts.ZINC * 0.42, "a": Vector4(1.8, 0.0, 0.0, 0.0)})
	p.plate(Vector3(x - 2.4, up, -2.0), Vector3(x + 2.4, at - 5.0, 2.0), DARK * 1.3, 0.5)
	k.uncard()

# ── 달리는 량 ─────────────────────────────────────────────

const ROOM: AABB = AABB(Vector3(-700.0, -120.0, -176.0), Vector3(2400.0, 540.0, 576.0))      # 량들을 지어 둔 자리를 두른 바닥과 벽과 천장. 그늘과 되비친 빛만 준다
const WALL: float = -76.0

# 게임이 이름으로 꺼내 달리게 하는 량들과 꼬리의 발판이다. 방의 어느 자리에서나 같은 그림을 쓰므로 방의 등이 아니라 제 등(group)만 받는다.
# at 은 방의 어디에서도 보이지 않는 자리, cars 는 [그림 이름, at 에서 잰 가운데, 길이] 의 배열이고 첫째가 앞머리다. 발판은 at + 1000 에 짓는다. skin_ 은 둘레의 콘크리트다
func cars(at: float, list: Array, group: int, skin_: Dictionary) -> void:
	k.zone = "train"
	k.kind = Kit.MOVER
	for i in list.size():
		var x: float = at + float(list[i][1])
		var half: float = float(list[i][2]) * 0.5
		k.sprite = str(list[i][0])
		if i == 0:
			head(x - half, x + half)
		else:
			wagon(x - half, x + half, {"tint": NAVY if i == 1 else BRICK})
	k.sprite = "train_step"
	step(at + 1000.0 - CutTrain.STAIR.x * 0.5, at + 1000.0 + CutTrain.STAIR.x * 0.5, CutTrain.STAIR.y)
	k.sprite = ""
	k.kind = Kit.SOLID
	var a: float = at + ROOM.position.x
	var b: float = at + ROOM.end.x
	var lid: float = ROOM.position.y
	k.unseen()
	k.block(Vector3(a, y + 0.5, ROOM.position.z), Vector3(b, y + 20.0, ROOM.end.z), Kit.M.CONCRETE, skin_)
	k.block(Vector3(a, lid, WALL - 20.0), Vector3(b, y, WALL), Kit.M.CONCRETE, skin_)
	k.block(Vector3(a, lid - 20.0, WALL), Vector3(b, lid, ROOM.end.z), Kit.M.CONCRETE, skin_)
	k.unfold()
	var mid: float = (a + b) * 0.5
	k.rect_light(Vector3(mid, lid + 40.0, 170.0), Vector3(1150.0, 0.0, 0.0), Vector3(0.0, 0.0, 40.0), Vector3(0.0, 1.0, -0.42).normalized(), Color(0.80, 0.90, 1.0), 9.0, 60.0, 88.0, group)
	k.rect_light(Vector3(mid, y - 60.0, 420.0), Vector3(1150.0, 0.0, 0.0), Vector3(0.0, 60.0, 0.0), Vector3(0.0, -0.1, -1.0).normalized(), Color(1.0, 0.86, 0.70), 1.1, 70.0, 89.0, group)
	for s in [-1.0, 1.0]:      # 량마다 앞뒤에서 스치는 빛. 앞얼굴과 뒷면이 옆구리와 다른 밝기로 보인다
		for e in list + [["train_step", 1000.0, 46.0]]:
			k.rect_light(Vector3(at + float(e[1]) + 190.0 * float(s), y - 190.0, 30.0), Vector3(0.0, 0.0, 50.0), Vector3(0.0, 40.0, 0.0), Vector3(-float(s), 0.5, 0.0).normalized(), Color(0.86, 0.92, 1.0), 6.0, 56.0, 84.0, group)
	k.zone = "near"
