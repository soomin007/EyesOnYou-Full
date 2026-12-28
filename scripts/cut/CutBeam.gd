class_name CutBeam
extends Node2D

# 선로 위를 낮게 가로지른 들보. 열차의 지붕보다 조금 높아서, 지붕에 선 사람은 뛰어넘어야 한다. 경비도 여기에 걸리면 떨어진다.

const LOW: float = 4.0                   # 지붕에서 들보의 아래까지
const TALL: float = 26.0
const HALF: float = 13.0
const PAGE: String = "barrier"           # 구운 그림이 든 판
const FRONT: float = 18.0                # 그림의 들보가 놓인 깊이. 앞 끝은 요원보다 앞에, 뒤 끝은 열차보다 뒤에 있다
const REAR: float = -60.0
const POST_Z: float = -50.0              # 천장에서 내려와 들보를 문 기둥
const ROOF: float = -53.0                # 굴의 천장이 굽어 내려온 높이. 기둥이 선 깊이에서 잰다
const AMBER: Color = Color(1.0, 0.50, 0.12)
const FLANGE: float = 4.4                # H 형강의 위아래 판의 두께와 가운데 판의 반 두께, 버팀쇠의 깊이. tools/bake/Barrier.gd 의 beam 과 같다
const WEB: float = 2.3
const RIBS: Array[float] = [-19.0, 17.0]
const GLOW: float = 0.8                  # 띠등의 밝기와 높이. 높이는 들보의 가운데에서 잰다
const LAMP: float = 11.05

var stage: CutStage = null
var train: CutTrain = null
var _met: Dictionary = {}
var _baked: bool = false

func _ready() -> void:
	add_to_group("cut_beam")
	_baked = BakedDevice.here(PAGE)
	if not _baked:
		return
	var top: float = rect().position.y
	# 잘린 앞 끝. 위아래의 판과 가운데 판만 놓고 양옆은 비워 둔다. 그 사이로 뒤의 버팀쇠와 아래 판의 윗면이 보인다
	var mid: float = top + TALL * 0.5
	var in_: float = TALL * 0.5 - FLANGE         # 가운데에서 두 판의 안쪽 면까지
	var out: float = TALL * 0.5 + BakedDevice.RIM
	var bands: Array[Rect2] = [Rect2(-out, in_, out * 2.0, out - in_), Rect2(-WEB, -in_, WEB * 2.0, in_ * 2.0), Rect2(-out, -out, out * 2.0, out - in_)]
	var f := BakedDevice.new()
	for r in bands:
		f.plane("girder_front", Transform3D(Basis.IDENTITY, Vector3(0.0, mid, FRONT)), {"own": AMBER, "gain": GLOW, "crop": r})
	f.halo(Vector2(0.0, top + TALL - 2.0), 38.0, 17.0, Color(AMBER.r, AMBER.g, AMBER.b, 0.30), 2.0, {"deep": FRONT}).commit(self, 0, "Face")
	# 나머지는 요원과 열차의 뒤에 그린다. 들보를 뛰어넘는 요원의 발이 기둥에 가리지 않는다
	var b := BakedDevice.new().shade(Vector2(0.0, ROOF + 5.0), 34.0, 32.0, 0.62, 1.1, {"deep": POST_Z - 4.0})
	var y: float = ROOF + 14.0
	var skip: float = 16.0                                 # 첫 토막은 이음판의 아래 반을 건너뛰고 받침판의 밑에서 시작한다
	while y < top - 1.0:
		b.plane("girder_post", Transform3D(Basis.IDENTITY, Vector3(0.0, y, POST_Z)), {"crop": Rect2(-9.0, skip, 18.0, minf(64.0, top - y) - skip)})
		y += 64.0
		skip = 0.0
	b.plane("girder_head", Transform3D(Basis.IDENTITY, Vector3(0.0, ROOF, POST_Z)))
	_bar(b, Vector3(0.0, mid, (FRONT + REAR) * 0.5), in_, out)
	b.plane("girder_shoe", Transform3D(Basis.IDENTITY, Vector3(0.0, top, POST_Z + 4.0)))
	var knee := Vector3(0.0, top - 22.0, POST_Z + 24.0)
	b.plane("girder_knee", Transform3D(Basis(Vector3(0.0, 0.0, 1.0), Vector3(0.0, 1.0, 0.0), Vector3(-1.0, 0.0, 0.0)), knee))
	b.plane("girder_knee", Transform3D(Basis(Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0), Vector3(1.0, 0.0, 0.0)), knee), {"grow": Vector2(-1.0, 1.0)})
	var n: MeshInstance2D = b.commit(self, 0, "Post")
	n.z_as_relative = false

# 들보의 몸. 판마다 제 깊이에 세워서, 카메라가 지나가면 위아래 판 사이의 빈 데가 진짜로 열리고 닫힌다. 먼 것부터 놓는다.
func _bar(b: BakedDevice, mid: Vector3, in_: float, out: float) -> void:
	var long: float = (FRONT - REAR) * 0.5 + BakedDevice.RIM
	var flat := Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, -1.0, 0.0))      # 위를 보는 면
	var sides: Array = [["girder_left", -1.0, Basis(Vector3(0.0, 0.0, 1.0), Vector3(0.0, 1.0, 0.0), Vector3(-1.0, 0.0, 0.0))],
		["girder_right", 1.0, Basis(Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0), Vector3(1.0, 0.0, 0.0))]]
	b.plane("girder_low", Transform3D(flat, mid + Vector3(0.0, in_, 0.0)), {"cut": Vector2i(2, 3)})
	for e: Array in sides:
		b.plane(str(e[0]), Transform3D(e[2] as Basis, mid + Vector3(WEB * float(e[1]), 0.0, 0.0)), {"crop": Rect2(-long, -in_, long * 2.0, in_ * 2.0), "cut": Vector2i(3, 1)})
	for z in RIBS:
		b.plane("girder_rib", Transform3D(Basis.IDENTITY, mid + Vector3(0.0, 0.0, z + 0.9)))
	for y: float in [in_, -out]:
		for e: Array in sides:
			b.plane(str(e[0]), Transform3D(e[2] as Basis, mid + Vector3(HALF * float(e[1]), 0.0, 0.0)), {"crop": Rect2(-long, y, long * 2.0, out - in_), "cut": Vector2i(3, 1), "own": AMBER, "gain": GLOW})
	for e: Array in sides:
		b.plane("girder_lamp", Transform3D(e[2] as Basis, mid + Vector3((HALF + 0.2) * float(e[1]), LAMP, 0.0)), {"cut": Vector2i(3, 1), "own": AMBER, "gain": GLOW})
	b.plane("girder_top", Transform3D(flat, mid + Vector3(0.0, -HALF, 0.0)), {"cut": Vector2i(2, 3)})

func rect() -> Rect2:
	var top: float = train.roof() - LOW - TALL
	return Rect2(global_position.x - HALF, top, HALF * 2.0, TALL)

func _touches(at: Vector2, half: float) -> bool:
	var r: Rect2 = rect()
	return at.x + half > r.position.x and at.x - half < r.end.x and at.y > r.position.y + 5.0 and at.y - 52.0 < r.end.y

func _physics_process(_delta: float) -> void:
	if stage.falling or not train.riding():
		return
	var p: Player = stage.agent()
	if not _met.has(0) and _touches(p.global_position, 12.0):
		_met[0] = true
		p.take_hit(1, true, "노란 철골")
		SfxPlayer.play_at("beam_knock", p.global_position)
		var way: float = train.way()           # 들보는 열차가 달려가는 쪽에서 온다
		p.apply_knockback(Vector2(-330.0 * way, -250.0), 0.20)
		Fx.impact(stage.host, p.global_position + Vector2(10.0 * way, -26.0), Vector2(-way, 0.0), Fx.Mat.METAL)
	for e in stage.foes():
		if not _met.has(e.get_instance_id()) and absf(e.global_position.y - train.roof()) < 60.0 and _touches(e.global_position, 14.0):
			_met[e.get_instance_id()] = true
			SfxPlayer.play_at("beam_knock", e.global_position)
			CutStage.strike(e, 99, 0, true)
			stage.quake(5.0, 0.16)

func _draw() -> void:
	if _baked:
		return
	var r: Rect2 = rect()
	r.position -= global_position
	draw_rect(r, Color(0.30, 0.31, 0.34))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 4.0)), Color(0.85, 0.66, 0.20))
	draw_rect(r, Color(0.85, 0.66, 0.20), false, 2.0)
