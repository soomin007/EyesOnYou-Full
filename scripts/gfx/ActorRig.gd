class_name ActorRig
extends Node2D

# 인물 겉모습의 바탕. CharacterArt 가 만들어 "Visual" 이라는 이름으로 주인 노드 밑에 붙인다.
#
# 주인(Player, Enemy, TutorialDummy, BossSentinel)의 속도와 상태를 읽기만 하고 스스로 자세를 잡는다. 판정은 건드리지 않는다.
# 몸은 메시 한 장이고 종류마다 한 번만 만들어 돌려쓴다. 매 프레임 바뀌는 것은 뼈 행렬 24개뿐이라
# 인물 하나가 그리기 호출 하나로 끝난다.
#
# 새 인물을 만들 때는 _paint(그리기)와 _pose(자세)만 덮어쓴다.
# 주인이 이 노드의 scale.x 부호로 좌우를 뒤집고 modulate 로 색을 바꾸는 약속은 예전 그대로다.

const SHADER_PATH: String = "res://assets/shaders/actor.gdshader"
const BAKED_SHADER: String = "res://assets/shaders/actor_baked.gdshader"
const BONES: int = 24

# 뼈 번호. 사람형은 이름대로, 기계는 자유롭게 쓴다.
const HIP: int = 0
const CHEST: int = 1
const HEAD: int = 2
const UARM_F: int = 3      # 앞(보는 사람 쪽) 위팔
const FARM_F: int = 4
const UARM_B: int = 5      # 뒤쪽 위팔
const FARM_B: int = 6
const THIGH_F: int = 7
const SHIN_F: int = 8
const FOOT_F: int = 9
const THIGH_B: int = 10
const SHIN_B: int = 11
const FOOT_B: int = 12
const GUN: int = 13
const TAIL: int = 14       # 옷자락, 가방처럼 늦게 따라오는 것
const X0: int = 16
const X1: int = 17
const X2: int = 18
const X3: int = 19
const X4: int = 20
const X5: int = 21
const AURA: int = 22       # 황금 개체의 빛무리
const MARK: int = 23       # 정예 계급장
const BAKED_BONES: int = 28            # 구운 몸은 뼈를 넷 더 쓴다
const HAND_F: int = 24     # 앞손. 구운 몸은 손도 따로 돈다
const HAND_B: int = 25
const TIPS: int = 26       # 총 밑을 받친 손가락. 받치지 않을 때 숨긴다
const SHADE: int = 27      # 발밑 그늘

const VIOLET := Color(0.72, 0.42, 1.0)

static var _meshes: Dictionary = {}
static var _overlay_names: Dictionary = {}     # 주인 스크립트의 내부 클래스 -> 이름. 덧그림 찾기용

var host: Node2D = null
var mind: Object = null               # 주인의 종류별 행동 객체. 이 그림과 종류가 다르면 비어 있다
var body: MeshInstance2D = null
var mat: ShaderMaterial = null
var bones: PackedVector4Array = PackedVector4Array()
var clock: float = 0.0
var squash: Vector2 = Vector2.ONE      # 발밑 기준 눌림
var bulk: float = 1.0                  # 몸의 크기. 같은 뼈대와 그림을 발밑 기준으로 통째로 키운다(로봇, GuardRig). 자세의 치수는 키우기 전의 것이다
var shift: Vector2 = Vector2.ZERO      # 몸 전체 이동(떨림)
var glow: Vector4 = Vector4.ONE        # 빛 채널 네 개
var hurt: float = 0.0                  # 맞은 직후 1, 곧 0
var keep_scale: bool = false           # true 면 주인이 정한 크기를 그대로 받는다(숨기 때 작아지는 요원)
var flash_gain: float = 1.0            # 주인이 1 보다 큰 modulate 를 줄 때 몸이 그 색으로 번쩍이는 세기
var stark: bool = false                # 몸집이 이미 센 적이라고 말해 주는 정예. 보라색은 몸에 붙은 가는 선으로만 두르고 계급장도 작다. 넓게 번지면 앞을 지나는 탄이 묻힌다
var head_top: float = -56.0            # 머리 꼭대기. 계급장이 여기서 조금 위에 뜬다
var middle: float = -28.0              # 몸 가운데 높이
var bounds: Rect2 = Rect2(-90.0, -120.0, 180.0, 180.0)   # 뼈가 움직여 닿을 수 있는 범위. 화면 밖 판정에 쓴다
var _lit: RoomLight.Seat = null        # 구운 몸이 방에서 받는 빛
var baked: String = ""                 # 3D 로 구운 그림을 쓰면 그 이름. 비어 있으면 예전 그림이다
var edge_light: Vector3 = Vector3(1.55, 0.78, 0.52)      # 구운 몸의 윤곽에 걸리는 빛. 적은 달아오른 주황, 요원은 시안이라 멀리서도 갈린다
var ground_gap: float = 0.0            # 떨어져 누웠을 때 원점이 바닥에서 떠 있는 높이. 원점이 몸 가운데인 기계가 쓴다
var aside: float = 0.0                 # 요원의 줄보다 뒤로 물러나 선 깊이(_step_aside). 발밑의 그림자도 이만큼 물러난다
var _yield: float = 1.0                # 적의 줄에 서 있는 정도. 들이받으려고 달려드는 동안에는 0 으로 간다
var _small: float = 1.0                # 물러난 몸이 작아지는 배율
var _off: Vector2 = Vector2.ZERO       # 물러난 몸이 눈 쪽으로 당겨지는 거리. 이 노드의 좌우 뒤집힘에 맞춘 값이다
var _key: String = ""
var _elite: bool = false
var _shiny: bool = false
var _fake: float = 0.0
var _kids: int = -1
var _fake_node: Node = null                 # 거짓 모습 표시(EnemyGlitchTell). 보이는 박자를 여기서 이어받는다
var _dying: float = -1.0               # 0 이상이면 쓰러지는 중(지난 시간)
var _fall_v: Vector2 = Vector2.ZERO
var _floor: float = INF
var _steps: Flight = null              # 계단 위에서 쓰러졌으면 그 계단. 비탈을 따라 눕고 조금 미끄러져 내려간다
var _tilt: float = 0.0
var _basis: Transform2D = Transform2D.IDENTITY      # 눕기 전의 방향과 크기. 좌우로 뒤집힌 그림은 rotation 만 바꿔서는 바로 돌지 않는다
var _fell_forward: bool = false        # 등 뒤에서 맞으면 앞으로 넘어진다
var _burnt: bool = false               # 불덩이에 휩싸여 쓰러졌는가. 몸이 그을리고 가는 연기가 잠깐 오른다
var _wisps: int = 0                    # 지금까지 피어오른 연기의 수
var _smoke_in: Node = null             # 그 연기가 떠 있을 무대. 몸은 움직이는 발판에 실려 갈 수 있어 따로 적어 둔다
var thud: String = "body_fall"         # 바닥에 닿을 때 나는 소리
var thud_at: float = 0.34              # 선 채로 쓰러지면 이만큼 뒤에 몸이 바닥에 닿는다. 떨어지는 중이면 닿는 순간이다
var _thudded: bool = false
static var stay: bool = false          # 쓰러진 몸이 사라지지 않고 남는가(어두운 방, StageNight)
var _hp: float = INF
var _sight: Color = Color(0.0, 0.0, 0.0, 0.0)          # VEIL 이 지금 긋고 있는 윤곽의 색
var _sight_how: Vector4 = Vector4(1.0, 0.0, 1.5, 0.0)
var _slot: Vector2 = Vector2(-1000000.0, 1000000.0)
var flung: Flung = null                # 열차에 치여 벽 쪽으로 튕겨 나가는 중
var _shelter: float = 0.0              # 열차를 피해 대피 칸 속으로 물러선 정도(0~1)
var _niche: Vector2 = Vector2.ZERO     # 그 칸의 가운데와 반너비
var _spring_a: float = 0.0
var _spring_v: float = 0.0

# ── 덮어쓰는 것 ───────────────────────────────────────────

func _paint(_p: ActorPainter) -> void:
	pass

# 3D 로 구운 그림이 있는 인물은 그 이름(BakedParts 의 열쇠)을 돌려주고 _paint_baked 로 부품을 붙인다.
func _sheet() -> String:
	return ""

func _paint_baked(_p: BakedPainter) -> void:
	pass

# 구운 몸에만 있는 값을 셰이더에 넘긴다. 서로 드리우는 그늘과 몸에 달린 등이다.
func _dress_baked() -> void:
	pass

func _pose(_dt: float) -> void:
	pass

# 쓰러지는 자세. t 는 쓰러지기 시작한 뒤 지난 시간. 덮어쓰지 않으면 마지막 자세 그대로 기울어 넘어간다.
func _pose_dying(_t: float, _dt: float) -> void:
	pass

# 죽은 자리에 몸이 남는지. 제 폭탄에 터진 자폭병처럼 남을 몸이 없으면 false.
func _leaves_body() -> bool:
	return true

# ── 붙이기 ────────────────────────────────────────────────

func mount(parent: Node2D, key: String) -> ActorRig:
	name = "Visual"
	host = parent
	_key = key
	# 걷고 겨누는 상태는 적의 종류별 행동 객체(scripts/enemy/)가 들고 있다. 그림과 같은 종류일 때만 읽는다.
	var who: Object = parent.get("behavior") as Object
	if who != null and str(who.get("id")) == key:
		mind = who
	baked = _sheet_now()
	bones.resize(BAKED_BONES if baked != "" else BONES)
	for i in bones.size():
		bones[i] = Vector4(1.0, 0.0, 0.0, 0.0)
	mat = ShaderMaterial.new()
	mat.shader = load(BAKED_SHADER if baked != "" else SHADER_PATH) as Shader
	mat.set_shader_parameter("flash_gain", flash_gain)
	if baked != "":
		var tex: Dictionary = RoomPages.now("actors/" + baked).tex
		mat.set_shader_parameter("tex_a", tex["a"])
		mat.set_shader_parameter("tex_b", tex["b"])
		mat.set_shader_parameter("sheet", _sheet_size())
		mat.set_shader_parameter("tall", -head_top)
		_lit = RoomLight.Seat.new(mat, edge_light)
		_dress_baked()
	body = MeshInstance2D.new()
	body.name = "Torso"
	body.material = mat
	add_child(body)
	repaint(key)
	_ready_pose()
	_place_marks()                      # 방이 열린 첫 장면은 _process 가 돌기 전에 그려진다. 지금 감추지 않으면 그 장면에서 모두가 황금 개체로 보인다
	flush()
	parent.add_child(self)
	if parent.has_signal("killed"):
		parent.connect("killed", _on_killed)
	return self

# 몸 메시를 key 로 찾아 쓰고, 없으면 그려서 넣어 둔다.
func repaint(key: String) -> void:
	var id: String = _mesh_id(key)
	if not _meshes.has(id):
		_meshes[id] = _build(key)
	body.mesh = _meshes[id] as ArrayMesh

# 구운 그림을 붙인 몸과 예전 그림의 몸을 다른 이름으로 넣어 둔다. 웹에서는 그림이 늦게 와서 둘이 섞여 나올 수 있다.
func _mesh_id(key: String) -> String:
	return key if baked == "" else key + "@"

# 지금 쓸 수 있는 구운 그림의 이름. 스위치가 꺼졌거나 웹에서 아직 받는 중이면 빈 글자이고, 그러면 예전 그림으로 그린다.
func _sheet_now() -> String:
	return _sheet() if RoomPages.now("actors/" + _sheet()) != null else ""

# 자리표를 적을 때의 그림 크기. 기계는 자리표가 따로 있어 덮어쓴다(MachineRig).
func _sheet_size() -> Vector2:
	return BakedParts.SIZE[baked]

# ART_TIME=1 이면 그리는 데 걸린 시간을 찍는다.
func _build(key: String) -> ArrayMesh:
	var t0: int = Time.get_ticks_usec()
	var p: ActorPainter = BakedPainter.new(baked) if baked != "" else ActorPainter.new()
	_paint_aura(p)
	if baked != "":
		_paint_baked(p as BakedPainter)
	else:
		_paint(p)
	_paint_mark(p)
	var mesh: ArrayMesh = p.to_mesh(bounds)
	if OS.get_environment("ART_TIME") == "1":
		print("[ART] 인물 %s %.1f ms, 꼭짓점 %d개" % [key, float(Time.get_ticks_usec() - t0) / 1000.0, mesh.surface_get_array_len(0)])
	return mesh

# 이 몸이 이미 그려져 있는가. 없으면 처음 붙일 때 그리느라 몇 ms 가 든다.
static func is_drawn(key: String) -> bool:
	return _meshes.has(key) or _meshes.has(key + "@")

# 아직 나오지 않은 인물의 몸을 미리 그려 둔다. rig 는 그리기만 하고 버린다.
static func warm(rig: ActorRig, key: String) -> void:
	if RoomPages.known("actors/" + rig._sheet()):
		rig.baked = rig._sheet()               # 몸을 짓는 데에는 그림이 없어도 된다. 그림은 그 적이 나오는 방에서만 푼다
	var id: String = rig._mesh_id(key)
	if not _meshes.has(id):
		_meshes[id] = rig._build(key)
	rig.free()

func _ready_pose() -> void:
	_pose(0.0)

func _process(delta: float) -> void:
	if _dying >= 0.0:
		_advance_dying(delta)
		return
	if host == null or not _near_view():
		return
	advance(delta)

# 한 걸음 진행. 촬영용 인물 표는 이 함수를 직접 불러 원하는 시점의 자세를 만든다.
func advance(delta: float) -> void:
	clock += delta
	_watch_hp(delta)
	_watch_marks()
	_step_aside(delta)
	_draw_back(delta)
	_pose(delta)
	_roll()
	_place_marks()
	if _lit != null and (host.is_in_group("player") or host.is_in_group("enemy")):
		_lit.follow(global_position + Vector2(0.0, middle), delta)
	flush()

# 지도의 카드에 앉힌다. 거기에는 방이 없으므로 구운 몸은 앞쪽의 부드러운 빛을 받는다. 작은 그림에서도 종류가 읽혀야 한다.
func sit_for_card() -> void:
	if _lit != null:
		_lit.card()

# VEIL 이 이 몸의 둘레에 윤곽을 긋는다. 색의 a 가 0 이면 걷는다. drawn 은 머리부터 그어 내려온 만큼(0~1), broken 은 신호가 무너진 정도다.
# 구운 몸만 할 수 있다. 할 수 없으면 거짓을 돌려주고, 부른 쪽이 다른 표시를 쓴다.
func veil_line(col: Color, drawn: float = 1.0, broken: float = 0.0, thick: float = 1.5) -> bool:
	if baked == "" or _dying >= 0.0:
		return false
	if col != _sight:
		_sight = col
		mat.set_shader_parameter("veil", Vector4(col.r, col.g, col.b, col.a))
	var how := Vector4(drawn, broken, thick, 0.0)
	if how != _sight_how:
		_sight_how = how
		mat.set_shader_parameter("veil_how", how)
	return true

# 벽의 구멍으로 보이는 가로의 자리. 그 밖은 벽에 가려 그리지 않는다(문 안으로 들어가는 요원).
func show_through(gap: Vector2) -> void:
	if gap != _slot:
		_slot = gap
		mat.set_shader_parameter("slot", gap)

func flush() -> void:
	mat.set_shader_parameter("bones", bones)
	mat.set_shader_parameter("root", _root())
	mat.set_shader_parameter("chan", glow)

# 몸 전체를 놓는 값. xy 는 크기이고 zw 는 옮기는 거리다.
func _root() -> Vector4:
	var k: Vector2 = unscale()
	return Vector4(squash.x * bulk * _small * k.x, squash.y * bulk * _small * k.y, (shift.x * _small + _off.x) * k.x, (shift.y * _small + _off.y) * k.y)

# ── 요원과 엇갈릴 때 ──────────────────────────────────────

# 적의 판정은 요원과 같은 줄에 있다. 그대로 그리면 둘이 엇갈릴 때 두 몸이 한자리에 겹친다. 그래서 그림에서는 적이 언제나 요원의 줄보다
# LANE 만큼 뒤에 서 있고, 요원은 그 앞을 지나간다. 물러난 몸은 구운 방의 원근대로 작아지고 눈 쪽으로 당겨져, 발이 요원의 발보다 뒤쪽 바닥을 딛는다.
# 처음에는 요원이 가까이 왔을 때만 물러나게 했다. 가만히 서 있는 적이 작아지며 위로 떠서, 뒤로 밀리는 것처럼 보인다는 말을 두 번 들었다
# (2026-12-27 재머, 12-31 저격수). 서 있는 몸은 요원이 다가온다고 움직이지 않는다.
# 들이받으려고 달려드는 적만 요원의 줄로 나온다. 그때는 부딪히는 것이 맞는 그림이다.
const LANE: float = 12.0
const RUSH: int = 2                               # 적의 행동(EnemyBehavior.Turn)에서 달려드는 차례의 번호
# 바닥에 박힌 물건은 처음부터 끝까지 이만큼 뒤에 서 있다. 구운 그림도 이 깊이로 지었다(JammerRig).
const ASIDE: float = 24.0
var rooted: bool = false
# 총을 내린 경비(Enemy.truce)는 요원이 다가오면 벽 쪽으로 걸어가서 길을 비켜 준다. 싸움이 시작되면 제 줄로 뛰어나온다.
const LET_BY: float = 130.0
const LET_BY_AT: Vector2 = Vector2(480.0, 600.0)  # 요원이 앞의 값보다 가까워지면 비키고, 뒤의 값보다 멀어지면 돌아온다
const LET_PACE: Vector2 = Vector2(125.0, 390.0)   # 비켜 줄 때와 싸우러 나올 때의 걸음
var _let: float = 0.0
var sidle: float = 0.0                            # 앞뒤로 걷는 빠르기. 옆모습의 다리도 이만큼 걷는다(GuardRig)

func _step_aside(delta: float) -> void:
	if rooted:
		_set_aside(ASIDE)
		return
	var acts: Object = host.get("behavior") as Object
	if acts == null or bool(acts.get("flies")) or not is_inside_tree():
		return
	_yield = move_toward(_yield, 0.0 if int(acts.call("turn")) == RUSH else 1.0, delta * 6.0)
	_let_by(delta)
	_set_aside(maxf(maxf(LANE * _yield, LET_BY * _let), _into))

# 문으로 뛰어 들어가는 몸. deep 은 물러난 깊이이고 gap 은 문설주에 가리지 않고 보이는 가로의 자리다(CutRoom.out_by_door).
var _into: float = 0.0

func go_in(deep: float, gap: Vector2) -> void:
	_into = deep
	show_through(gap)

func _let_by(delta: float) -> void:
	var calm: bool = host.get("truce") == true
	sidle = 0.0
	if delta <= 0.0 or not calm and _let <= 0.0:
		return
	var hero: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var far: float = absf(hero.global_position.x - global_position.x) if hero != null else INF
	var was: float = _let
	_let = move_toward(_let, 1.0 if calm and far < (LET_BY_AT.y if _let > 0.5 else LET_BY_AT.x) else 0.0,
		delta * (LET_PACE.x if calm else LET_PACE.y) / LET_BY)
	sidle = absf(_let - was) * LET_BY / delta

func _set_aside(deep: float) -> void:
	aside = deep
	if deep <= 0.0:
		_small = 1.0
		_off = Vector2.ZERO
		return
	var pull: float = Depth.pull(deep)
	_small = 1.0 - pull
	_off = (Depth.eye(host if host != null else self) - global_position) * pull * Vector2(face(), 1.0)

# ── 열차를 피하거나 치일 때 ───────────────────────────────

const FLUNG_PACE: float = 420.0        # 열차에 치여 쓰러진 몸이 날아가는 빠르기
const IN_NICHE: float = 88.0           # 대피 칸에 들어선 적이 서는 깊이. 차체의 뒤 옆구리(36)와 칸의 앞 모서리보다 안쪽이고 요원이 서는 줄(102)보다 앞이다

# 열차를 피해 대피 칸 앞에 선 적은 칸 속으로 한 걸음 들어선다. 판정은 제자리에 있고, 열차가 지나가면 제 줄로 돌아온다.
func _draw_back(delta: float) -> void:
	if keep_scale:
		return                         # 요원의 몸은 요원이 직접 물린다(Player._update_visual)
	var go: bool = false
	var to: Variant = host.get("shelter_x")
	if to != null and is_finite(float(to)) and BakedRoom.live != null and host.has_meta("bay"):
		_niche = host.get_meta("bay")
		go = absf(host.global_position.x - float(to)) <= 13.0 and grounded()
	if go or _shelter > 0.0:
		_shelter = move_toward(_shelter, 1.0 if go else 0.0, delta * 4.0)
		_set_aside(maxf(aside, IN_NICHE * smoothstep(0.0, 1.0, _shelter)))
		show_through(BakedRoom.niche_gap(_niche, aside, Depth.eye(host)))
	if flung != null:
		if flung.step(delta, flung.t > 0.28 and absf(vel().x) > 20.0):
			_fly(global_position.x, flung.hop())
		else:
			flung = null

# 튕겨 나간 몸을 그 깊이와 자리에 놓는다. x 는 판정의 자리, high 는 그림만 떠 있는 높이이다.
func _fly(x: float, high: float) -> void:
	_set_aside(maxf(aside if host != null else 0.0, flung.deep()))
	_off += Vector2(flung.aside(x, true) * face(), Flung.SAG * flung.tuck() - high) * _small
	z_index = flung.over if flung.ahead(Depth.eye(host if host != null else self).x) else 0

func _roll() -> void:
	if flung != null:
		tumble(Vector2(0.0, maxf(middle, -23.0)), flung.spin(face()))

# 온몸을 at 둘레로 ang 만큼 돌린다. 공중제비에 쓴다. 바닥에 깔리는 그늘은 그대로 둔다.
func tumble(at: Vector2, ang: float) -> void:
	var r := Vector2.from_angle(ang)
	for i in bones.size():
		if i == SHADE or i == AURA or i == MARK:
			continue
		var m: Vector4 = bones[i]
		var d := Vector2(m.z, m.w) - at
		bones[i] = Vector4(m.x * r.x - m.y * r.y, m.y * r.x + m.x * r.y, at.x + d.x * r.x - d.y * r.y, at.y + d.x * r.y + d.y * r.x)

# 주인이 정한 크기를 되돌리는 배율. 몸은 주인의 scale 에서 좌우 부호만 받는다(keep_scale 이면 크기도 받는다).
func unscale() -> Vector2:
	return Vector2.ONE if keep_scale else Vector2(1.0 / maxf(absf(scale.x), 0.01), 1.0 / maxf(absf(scale.y), 0.01))

# 화면에서 멀리 떨어진 인물은 자세를 계산하지 않는다.
func _near_view() -> bool:
	if not is_inside_tree():
		return false
	# 지도의 카드처럼 따로 뜬 화면 층(CanvasLayer)에 놓인 그림도 화면 위의 자리로 잰다.
	var at: Vector2 = get_global_transform_with_canvas().origin
	var size: Vector2 = get_viewport().get_visible_rect().size
	return at.x > -160.0 and at.x < size.x + 160.0 and at.y > -160.0 and at.y < size.y + 220.0

func _watch_hp(delta: float) -> void:
	hurt = maxf(0.0, hurt - delta * 5.0)
	var raw: Variant = host.get("hp")
	if raw == null:
		return
	var now: float = float(raw)
	if now < _hp and _hp != INF:
		hurt = 1.0
	_hp = now

# ── 정예, 황금, 거짓 모습 ─────────────────────────────────

# 황금 개체의 빛무리. 몸 뒤에 깔린다.
func _paint_aura(p: ActorPainter) -> void:
	p.bone = AURA
	p.glow(Vector2.ZERO, 40.0, 40.0, Color(1.0, 0.76, 0.26, 0.42), 1.8, 20, 5)
	p.glow(Vector2.ZERO, 22.0, 24.0, Color(1.0, 0.86, 0.45, 0.34), 1.4, 20, 4)

# 정예 계급장. 깜빡이지 않는 갈매기 두 줄이다. 지직거리면 거짓이고 가만히 켜져 있으면 정예라는 약속을 지킨다.
func _paint_mark(p: ActorPainter) -> void:
	p.bone = MARK
	p.outline = true
	p.sep = 0.0
	p.lit()
	for i in 2:
		var y: float = -float(i) * 5.4
		p.shape(PackedVector2Array([Vector2(-6.4, y + 1.0), Vector2(0.0, y - 3.4), Vector2(6.4, y + 1.0), Vector2(6.4, y + 3.2),
				Vector2(0.0, y - 1.1), Vector2(-6.4, y + 3.2)]), Color(0.80, 0.55, 1.0))
	p.outline = false
	p.glow(Vector2(0.0, -2.6), 14.0, 11.0, Color(VIOLET.r, VIOLET.g, VIOLET.b, 0.34), 2.0)
	p.outline = true

func _watch_marks() -> void:
	if b("elite") != _elite:
		_elite = not _elite
		mat.set_shader_parameter("edge", 1.0 if _elite else 0.75)
		mat.set_shader_parameter("halo", 3.4 if _elite else 0.5)
		mat.set_shader_parameter("edge_col", Color(0.58, 0.32, 0.90, 0.80) if _elite else Color(0.02, 0.03, 0.05, 0.92))
		mat.set_shader_parameter("edge_glow", 0.7 if _elite else 0.0)
		mat.set_shader_parameter("rim_col", Color(0.78, 0.56, 1.0, 0.75) if _elite else Color(0.66, 0.82, 1.0, 0.55))
		mat.set_shader_parameter("lamp_tint", Vector4(0.80, 0.50, 1.0, 0.9) if _elite else Vector4.ZERO)
		if baked != "":
			# 구운 그림은 윤곽에서 4픽셀까지만 거리를 알므로 빛무리가 그 안에서 끝나야 한다.
			mat.set_shader_parameter("edge", ((0.50 if stark else 0.95) if _elite else 0.15) / bulk)
			mat.set_shader_parameter("halo", ((0.70 if stark else 2.75) if _elite else 1.1) / bulk)
			mat.set_shader_parameter("edge_glow", (0.25 if stark else 0.7) if _elite else 0.0)
			if not _elite:
				mat.set_shader_parameter("edge_col", Color(0.01, 0.015, 0.03, 0.42))
	if b("shiny") != _shiny:
		_shiny = not _shiny
		mat.set_shader_parameter("gild", 0.92 if _shiny else 0.0)
	if host.get_child_count() != _kids:
		_kids = host.get_child_count()
		_take_over_overlays()
	var fake: float = 0.0
	if _fake_node != null and is_instance_valid(_fake_node):
		# 1.4초마다 0.5초씩 지직거린다. EnemyGlitchTell 과 같은 박자다.
		var beat: float = fmod(float(_fake_node.get("t")), 1.4)
		fake = 1.0 - beat / 0.5 if beat < 0.5 else 0.0
	if fake != _fake:
		_fake = fake
		mat.set_shader_parameter("glitch", fake)

func _place_marks() -> void:
	if _elite:
		put(MARK, Vector2(0.0, head_top - 5.0 / bulk), 0.0, (0.6 if stark else 1.0) / bulk)      # 계급장은 몸이 커도 같은 크기다
	else:
		hide_bone(MARK)
	if _shiny:
		put(AURA, Vector2(0.0, middle), 0.0, 1.0 + 0.10 * sin(clock * 3.0))
	else:
		hide_bone(AURA)

# Enemy 가 몸통 네모에 맞춰 얹던 덧그림(정예 테두리, 황금 칠, 지직거림)은 사람 모양에 맞지 않아 네모로 뜬다.
# 같은 뜻을 이 그림이 몸에 맞춰 직접 그리므로 덧그림은 숨긴다. Enemy 쪽에서 덧그림을 걷어 내면 이 함수도 지워도 된다.
func _take_over_overlays() -> void:
	for c in host.get_children():
		var ci: CanvasItem = c as CanvasItem
		if ci == null or ci == self:
			continue
		match _overlay_name(ci):
			"EnemyEliteCrest", "EnemyEliteTrim", "EnemyShinyGlint", "EnemyShinyAura":
				ci.visible = false
			"EnemyGlitchTell":
				ci.visible = false
				_fake_node = ci

func _overlay_name(node: Node) -> String:
	var sc: Script = node.get_script() as Script
	if sc == null:
		return ""
	if sc.resource_path != "" and not sc.resource_path.contains("::"):
		return sc.resource_path.get_file().get_basename()
	var own: Script = host.get_script() as Script
	if own == null:
		return ""
	if not _overlay_names.has(own):
		var names: Dictionary = {}
		var consts: Dictionary = own.get_script_constant_map()
		for key in consts:
			if consts[key] is Script and str(key).begins_with("_"):
				names[consts[key]] = "Enemy" + str(key).substr(1)
		_overlay_names[own] = names
	var found: Dictionary = _overlay_names[own]
	return str(found.get(sc, ""))

# ── 쓰러짐 ────────────────────────────────────────────────

# 주인이 죽으면 그림만 떨어져 나와 쓰러진 뒤 사라진다. 판정이 없고 어떤 그룹에도 들지 않는다.
func _on_killed(_at: Vector2) -> void:
	if _dying >= 0.0 or not is_inside_tree() or not _leaves_body():
		return
	var stage: Node = host.get_parent()
	if stage == null:
		return
	_smoke_in = stage
	var v: Vector2 = vel()
	var at: Vector2 = global_position
	var hero: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var side: float = face()          # 옮겨 단 뒤에는 scale.x 의 부호가 사라져 보는 쪽을 알 수 없다
	if host.get("arms") is String and host.get("arms") != "":
		set("disarmed", true)
	var away: float = -side
	if flung != null:
		away = flung.way
	elif hero != null:
		away = 1.0 if at.x >= hero.global_position.x else -1.0
	var probe: Vector2 = at + Vector2(0.0, middle)
	var ray := PhysicsRayQueryParameters2D.create(probe, probe + Vector2(0.0, 420.0), 1)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(ray)
	var keep: Transform2D = global_transform
	_dying = 0.0
	_fall_v = Vector2(away * 95.0 + clampf(v.x, -120.0, 120.0) * 0.35, minf(v.y, 0.0) * 0.4 - 60.0)
	if not hit.is_empty():
		var ground_at: Vector2 = hit["position"]
		_floor = ground_at.y - ground_gap
		if hit["collider"] is MovingPlatform:
			stage = hit["collider"]
	var feet: Flight.Feet = host.get("stairs")
	if feet != null and feet.on != null:
		_steps = feet.on
		_fall_v.x = _fall_v.x * 0.3 - signf(_steps.high.x - _steps.low.x) * 90.0
	if flung != null:
		_fall_v = Vector2(away * FLUNG_PACE, -230.0)
		flung.dead = true
	host.remove_child(self)
	host = null
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # 화면 프레임마다 직접 옮긴다
	stage.add_child(self)
	z_index = 0
	global_transform = keep
	modulate = Color.WHITE
	mat.set_shader_parameter("glitch", 0.0)
	mat.set_shader_parameter("veil", Vector4.ZERO)          # 쓰러진 적에게서는 VEIL 이 눈을 뗀다
	hide_bone(MARK)
	hide_bone(AURA)
	_fell_forward = away * side > 0.0
	_basis = Transform2D(keep.x, keep.y, Vector2.ZERO)
	_feel_fire.call_deferred()         # 불덩이는 이 신호를 함께 받는 무대가 그린다. 다 그려진 뒤에 묻는다

const HURL := Vector2(300.0, 400.0)     # 곁에서 터진 폭발에 날아가는 속도. 멀리 있던 몸일수록 덜 난다

# 곁에서 터진 폭발에 몸이 날아간다. 쓰러진 바로 그 틱에 부른다. near 는 터진 자리에 가까운 정도(0~1), looked 는 보고 있던 쪽이다.
func hurl(from: Vector2, near: float, looked: float) -> void:
	var way: float = 1.0 if global_position.x >= from.x else -1.0
	_fall_v = Vector2(way * HURL.x, -HURL.y) * lerpf(0.72, 1.0, clampf(near, 0.0, 1.0))
	_fell_forward = way * looked > 0.0

const LIE_TIME: float = 1.5
const WISPS: Array[float] = [0.30, 0.42, 0.56, 0.70, 0.86, 1.02]      # 쓰러지기 시작한 뒤 연기가 피어오르는 때

# 불이 없던 죽음에는 그을음을 입히지 않는다. 어두운 방에서 총이나 손에 쓰러진 적이 그렇다. 열차에 치인 몸은 불에서 곧바로 튕겨 나간다.
func _feel_fire() -> void:
	_burnt = flung == null and Fx.in_fire(global_position + Vector2(0.0, middle))

# 그을린 몸에서 오르는 연기. 가슴과 허리(기계는 몸통)에서 번갈아 가늘게 오른다.
func _smoulder() -> void:
	mat.set_shader_parameter("burnt", (0.7 if stay else 1.0) * smoothstep(0.0, 0.10, _dying))      # 어두운 방에서는 새까맣게 태우면 몸이 어디 있는지 보이지 않는다
	if _wisps < WISPS.size() and _dying >= WISPS[_wisps]:
		var from: Vector2 = tip(CHEST, Vector2(0.0, middle * 0.4)) if _wisps % 2 == 0 else tip(HIP, Vector2.ZERO)
		var r: Vector4 = _root()
		var at: Vector2 = global_transform * Vector2(from.x * r.x + r.z, from.y * r.y + r.w)
		Fx.steam_puff(_smoke_in, at, Vector2(0.10 - 0.16 * float(_wisps % 2), -1.0).normalized(), 0.46, Color(0.36, 0.35, 0.36, 0.55))
		_wisps += 1

func _advance_dying(delta: float) -> void:
	_dying += delta
	clock += delta
	var at: Vector2 = global_position
	_fall_v.y += 1250.0 * delta
	at += _fall_v * delta
	if _steps != null:
		_floor = _steps.line(at.x) - ground_gap
		_tilt = lerpf(_tilt, atan(_steps.slope()) if _steps.spans(at.x) else 0.0, 1.0 - exp(-delta * 8.0))
		global_transform = Transform2D(_tilt, at) * _basis
	if at.y >= _floor:
		at.y = _floor
		_fall_v.y = 0.0
		_fall_v.x *= exp(-delta * 7.0)
	else:
		_fall_v.x *= exp(-delta * 0.8)
	global_position = at
	if not _thudded and _dying >= thud_at and at.y >= _floor:
		_thudded = true
		SfxPlayer.play_at(thud, at)
	_pose_dying(_dying, delta)
	if flung != null:
		flung.step(delta, false)
		_fly(at.x, 0.0)
		_roll()
	else:
		_set_aside(aside)                  # 쓰러진 자리에 그대로 눕는다
	flush()
	# 쓰러진 몸은 어두워지며 빛을 잃고 사라진다.
	var dim: float = (0.22 if stay else 0.55) * smoothstep(0.15, 0.7, _dying)
	if _burnt:
		_smoulder()
		dim = 0.20 * smoothstep(0.15, 0.7, _dying) if baked != "" else 0.74 * smoothstep(0.0, 0.2, _dying)      # 옛 그림에는 그을음이 없어 어둡게만 한다
	mat.set_shader_parameter("solid", Color(0.05, 0.06, 0.08, dim))
	if stay:
		set_process(_dying < LIE_TIME or global_position.y < _floor)
		return
	mat.set_shader_parameter("fade", 1.0 - smoothstep(LIE_TIME - 0.6, LIE_TIME, _dying))
	if _dying >= LIE_TIME:
		queue_free()

# ── 주인 읽기 ─────────────────────────────────────────────

func f(prop: StringName, fallback: float = 0.0) -> float:
	var v: Variant = host.get(prop)
	return fallback if v == null else float(v)

func b(prop: StringName) -> bool:
	var v: Variant = host.get(prop)
	return false if v == null else bool(v)

# 종류별 행동 객체에서 읽는다. 다른 적으로 위장한 동안에는 mind 가 비어 있어 평소 자세가 나온다.
func mf(prop: StringName, fallback: float = 0.0) -> float:
	var v: Variant = mind.get(prop) if mind != null else null
	return fallback if v == null else float(v)

func mb(prop: StringName) -> bool:
	var v: Variant = mind.get(prop) if mind != null else null
	return false if v == null else bool(v)

func vel() -> Vector2:
	var v: Variant = host.get("velocity")
	if v == null:
		return Vector2.ZERO
	var out: Vector2 = v
	return out

func grounded() -> bool:
	return bool(host.call("is_on_floor")) if host.has_method("is_on_floor") else true

func face() -> float:
	return -1.0 if scale.x < 0.0 else 1.0

# ── 뼈 ────────────────────────────────────────────────────

func put(i: int, at: Vector2, ang: float = 0.0, s: float = 1.0) -> void:
	bones[i] = Vector4(cos(ang) * s, sin(ang) * s, at.x, at.y)

func hide_bone(i: int) -> void:
	bones[i] = Vector4(0.0, 0.0, bones[i].z, bones[i].w)

# 뼈에 붙은 점이 지금 어디 있는지(인물 기준 좌표).
func tip(i: int, local: Vector2) -> Vector2:
	var m: Vector4 = bones[i]
	return Vector2(local.x * m.x - local.y * m.y + m.z, local.x * m.y + local.y * m.x + m.w)

# 몸에 붙는 이펙트(FxSprite)를 인물 기준 좌표 at 에 ang 방향으로 놓는다. 셰이더의 root 와 같은 계산이라 몸과 함께 뒤집히고 눌린다.
func seat(n: Node2D, at: Vector2, ang: float) -> void:
	var r: Vector4 = _root()
	n.position = Vector2(at.x * r.x + r.z, at.y * r.y + r.w)
	n.rotation = Vector2(cos(ang) * signf(squash.x), sin(ang)).angle()
	n.scale = unscale() * _small * bulk

func bone_angle(i: int) -> float:
	return atan2(bones[i].y, bones[i].x)

# 두 마디 팔다리. from 에서 to 까지 la, lb 길이로 닿게 하고, 두 뼈 번호에 자세를 적는다.
# bend 가 1 이면 무릎처럼 앞으로, -1 이면 팔꿈치처럼 아래뒤로 접힌다. 끝점(손목, 발목)을 돌려준다.
func reach(ia: int, ib: int, from: Vector2, to: Vector2, la: float, lb: float, bend: float) -> Vector2:
	# 인물마다 한 프레임에 네 번 부르므로 각도로 바꾸지 않고 방향만으로 센다.
	var d: Vector2 = to - from
	var far: float = d.length()
	var u: Vector2 = d / far if far > 0.0001 else Vector2.RIGHT
	var l: float = clampf(far, absf(la - lb) + 0.2, la + lb - 0.02)
	var ca: float = clampf((la * la + l * l - lb * lb) / (2.0 * la * l), -1.0, 1.0)
	var sa: float = sqrt(1.0 - ca * ca) * bend
	var a: Vector2 = Vector2(u.x * ca + u.y * sa, u.y * ca - u.x * sa)
	var mid: Vector2 = from + a * la
	var end: Vector2 = from + u * l
	var c: Vector2 = (end - mid).normalized()
	bones[ia] = Vector4(a.y, -a.x, from.x, from.y)
	bones[ib] = Vector4(c.y, -c.x, mid.x, mid.y)
	return end

# 늦게 따라오는 것(옷자락, 가방끈)의 각도. 감쇠 용수철.
func spring(target: float, stiff: float, damp: float, dt: float) -> float:
	var h: float = minf(dt, 0.033)
	_spring_v += ((target - _spring_a) * stiff - _spring_v * damp) * h
	_spring_a = clampf(_spring_a + _spring_v * h, -1.7, 1.7)
	return _spring_a

static func ease_to(cur: float, target: float, rate: float, dt: float) -> float:
	return lerpf(cur, target, 1.0 - exp(-rate * dt))
