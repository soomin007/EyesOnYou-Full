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

var stage: CutLine = null
var _met: Dictionary = {}
var _baked: bool = false

func _ready() -> void:
	_baked = BakedDevice.here(PAGE)
	if not _baked:
		return
	var top: float = rect().position.y
	var bar := Transform3D(Basis.IDENTITY, Vector3(0.0, top + TALL * 0.5, (FRONT + REAR) * 0.5))
	var size := Vector3(HALF * 2.0, TALL, FRONT - REAR)
	BakedDevice.new().block({"front": "girder_front"}, bar, size, {"own": AMBER, "gain": 0.45}) \
		.halo(Vector2(0.0, top + TALL * 0.5), 40.0, 40.0, Color(AMBER.r, AMBER.g, AMBER.b, 0.24), 2.4, {"deep": FRONT}).commit(self, 0, "Face")
	# 나머지는 요원과 열차의 뒤에 그린다. 들보를 뛰어넘는 요원의 발이 기둥에 가리지 않는다
	var b := BakedDevice.new().shade(Vector2(0.0, ROOF + 5.0), 34.0, 32.0, 0.62, 1.1, {"deep": POST_Z - 4.0})
	var y: float = ROOF + 14.0
	var skip: float = 16.0                                 # 첫 토막은 이음판의 아래 반을 건너뛰고 받침판의 밑에서 시작한다
	while y < top - 1.0:
		b.plane("girder_post", Transform3D(Basis.IDENTITY, Vector3(0.0, y, POST_Z)), {"crop": Rect2(-9.0, skip, 18.0, minf(64.0, top - y) - skip)})
		y += 64.0
		skip = 0.0
	b.plane("girder_head", Transform3D(Basis.IDENTITY, Vector3(0.0, ROOF, POST_Z)))
	b.block({"left": "girder_left", "right": "girder_right", "top": "girder_top"}, bar, size, {"cut": Vector2i(3, 2)})
	b.plane("girder_shoe", Transform3D(Basis.IDENTITY, Vector3(0.0, top, POST_Z + 4.0)))
	var knee := Vector3(0.0, top - 22.0, POST_Z + 24.0)
	b.plane("girder_knee", Transform3D(Basis(Vector3(0.0, 0.0, 1.0), Vector3(0.0, 1.0, 0.0), Vector3(-1.0, 0.0, 0.0)), knee))
	b.plane("girder_knee", Transform3D(Basis(Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0), Vector3(1.0, 0.0, 0.0)), knee), {"grow": Vector2(-1.0, 1.0)})
	var n: MeshInstance2D = b.commit(self, 0, "Post")
	n.z_as_relative = false

func rect() -> Rect2:
	var top: float = stage.train.roof() - LOW - TALL
	return Rect2(global_position.x - HALF, top, HALF * 2.0, TALL)

func _touches(at: Vector2, half: float) -> bool:
	var r: Rect2 = rect()
	return at.x + half > r.position.x and at.x - half < r.end.x and at.y > r.position.y + 5.0 and at.y - 52.0 < r.end.y

func _physics_process(_delta: float) -> void:
	if stage.falling or not stage.train.riding():
		return
	var p: Player = stage.agent()
	if not _met.has(0) and _touches(p.global_position, 12.0):
		_met[0] = true
		p.take_hit(1, true)
		SfxPlayer.play_at("beam_knock", p.global_position)
		p.apply_knockback(Vector2(-330.0, -250.0), 0.20)
		Fx.impact(stage.host, p.global_position + Vector2(10.0, -26.0), Vector2.LEFT, Fx.Mat.METAL)
	for e in stage.foes():
		if not _met.has(e.get_instance_id()) and absf(e.global_position.y - stage.train.roof()) < 60.0 and _touches(e.global_position, 14.0):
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
