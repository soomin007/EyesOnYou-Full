class_name CutRelay
extends Node2D

# VEIL 의 회선이 시설로 넘어가는 배전함. 왼쪽 케이블로 VEIL 의 하늘빛이 들어와 오른쪽 케이블로 나간다.
# 그냥 지나가면 이 역의 장치를 VEIL 이 계속 맡는다. 다른 배전함처럼 세 번 쏘면 VEIL 의 손도 여기서 끊긴다.
# 고르는 창은 없다. 지나가거나 쏘는 것이 곧 고르는 것이다(docs/design/new_spine.md 7절).
# 경비를 쏘며 달려오다가 모르고 맞히는 일이 있다. 첫 발에 VEIL 이 말을 하고, 거기서 멈추면 뚜껑이 도로 닫힌다.

const WIDE: float = 30.0                 # 기둥 가운데에서 케이블이 내려오는 자리까지
const PAUSE: float = 0.9                 # 첫 발을 맞고 잠깐은 더 맞아도 세지 않는다. 멈출 틈이다
const MEND: float = 3.0                  # 이만큼 쏘지 않으면 도로 닫힌다
const ROOF: float = -190.0               # 하역장의 천장은 화면 밖에 있다. 그림의 기둥도 화면 밖까지 올라간다

var stage: CutStage = null
var box: CutBox = null
var into: CutCable = null                # 열차 쪽에서 오는 케이블
var out: CutCable = null                 # 시설로 나가는 케이블
var _baked: bool = false

# near 는 왼쪽 케이블이 시작하는 자리, far 는 오른쪽 케이블이 끝나는 자리이다.
static func of(s: CutStage, at: Vector2, ceiling: float, near: float, far: float) -> CutRelay:
	var r := CutRelay.new()
	r.stage = s
	r.position = Vector2(at.x, 0.0)
	r.z_index = -1
	r.into = r._line(s, near, -1.0, at, ceiling)
	r.out = r._line(s, far, 1.0, at, ceiling)
	r.box = CutBox.of(at)
	r.box.tint = CutCable.CYAN
	r.box.plugs = [-9.0, 9.0]
	r.box.pause = PAUSE
	r.box.mend = MEND
	s.host.add_child(r.box)
	s.add_box(r.box)
	s.host.add_child(r)
	r.box.cut.connect(r.queue_redraw)
	return r

func _line(s: CutStage, end: float, side: float, at: Vector2, ceiling: float) -> CutCable:
	var x: float = at.x + WIDE * side
	var c: CutCable = CutCable.of([Vector2(end, ceiling), Vector2(x + 16.0 * side, ceiling), Vector2(x, ceiling + 16.0), Vector2(x, at.y - 74.0), Vector2(at.x + 9.0 * side, at.y - CutBox.SIZE.y * 0.5)], 3)
	c.tint = CutCable.CYAN
	c.outward = side > 0.0
	c.clip = false                       # 팔의 두 끝에 고리가 달려 있다
	c.z_index = -2
	s.host.add_child(c)
	return c

# ─── 정하는 일 ───
# 고르는 두 소리는 길이와 크기가 같고 곡도 똑같이 물러난다. 어느 쪽도 정답처럼 들리지 않게 한다.

# 요원이 그냥 지나갔다. 신뢰 눈금이 이 자리에서 움직인다.
func keep(devices: Array) -> void:
	GameState.hold(devices, 1)
	out.rush = 1.0
	SfxPlayer.play("station_wake")
	stage.hush_music(-9.0, 2.4)

# 요원이 쏘아 끊었다. 지나간 다음에 돌아서서 쏘아도 된다.
func lose(devices: Array) -> void:
	stage.on_cut(box, out)
	into.snap(signf(box.home.x - stage.agent().global_position.x))
	GameState.hold(devices, 2)
	SfxPlayer.play("station_rest")
	stage.hush_music(-9.0, 2.4)

# 방을 나선다. 이제 바뀌지 않으므로 VEIL 의 말투(trust_score)에도 적는다. 추천을 한 번 따른 것과 같은 크기이다.
static func settle(devices: Array, cut: bool) -> void:
	GameState.hold(devices, 2 if cut else 1)
	GameState.trust_score = maxi(0, GameState.trust_score + (-2 if cut else 2))

func _ready() -> void:
	_baked = BakedDevice.here(CutBox.PAGE)
	if _baked:
		CutPole.post(BakedDevice.new(), box.home.y - CutPole.KEEP, ROOF).commit(self, CutPole.BACK, "Post")
		BakedDevice.new().part("arm", Vector2(0.0, box.home.y - 92.0)).commit(self, 0, "Arm")

func _draw() -> void:
	if _baked:
		return
	var low: float = box.home.y - (CutPole.KEEP if box.done else 0.0)
	draw_rect(Rect2(-CutPole.HALF, -140.0, CutPole.HALF * 2.0, low + 140.0), Color(0.13, 0.14, 0.165))
	draw_rect(Rect2(-CutPole.HALF, -140.0, 2.0, low + 140.0), Color(0.30, 0.32, 0.37))
	draw_rect(Rect2(-WIDE - 6.0, box.home.y - 96.0, WIDE * 2.0 + 12.0, 8.0), Color(0.22, 0.235, 0.27))
