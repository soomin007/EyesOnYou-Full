class_name CoreEnd
extends Node2D

# 마지막 복도의 끝 방. 드라이브를 모두 꺼내 간 보관실에 하나만 받침에 꽂혀 있다. 천장에 잘린 케이블도 늘어뜨렸는데, 왜 있는지 모르겠다는 말을 듣고 뺐다(2027-01-01).
# 그림은 요원이 걸음을 멈추는 자리(CoreTunnel.WITNESS_Z)에서 본 모습을 구운 것이다(tools/bake/story.py 의 core_end). 천장의 등이 켜질 때 떠오른다.
# 걸어가는 동안에는 복도의 셰이더(tunnel.gdshader)가 드라이브의 빛을 그린다. 멈춘 자리에서 두 그림의 드라이브는 꼭 겹친다.
# 멈춘 뒤에는 눈이 움직이지 않고 화각과 고개만 바뀌므로, 한 자리에서 구운 그림을 키우고 옮기는 것으로 충분하다.
#
# 요원의 손이 들어와 드라이브를 뽑아 든다. 손은 따로 구운 묶음(core_hand)이고, 얼마나 뻗고 당기고 들어 올렸는지는 DriveReveal 이 정한다.
# 손의 그림을 아직 받지 못했으면 드라이브만 솟는다.

const ID: String = "story/core_end"
const HAND: String = "story/core_hand"
const DRIVE_Z: float = 3026.0          # 셰이더의 DRIVE.z 와 같아야 한다
const UNIT: float = 6.857              # 복도의 1 이 그림의 몇 px 인가
const EYE: Vector2 = Vector2(640.0, 24.0)      # 그림에서 눈높이가 닿는 자리
const DRIVE: Rect2 = Rect2(544.0, 246.0, 192.0, 116.0)
const GLOW: float = 2.6
const FROM: Vector2 = Vector2(330.0, 262.0)    # 손이 들어오기 시작하는 자리. 팔뚝이 뻗은 쪽이다
const FREE: float = 15.0               # 이만큼 솟으면 받침의 턱에서 다 빠져나온다(px)
# 뽑아 든 드라이브가 놓이는 자리(화면의 비율). 고르는 화면의 드라이브(DisposalArt.C)와 같은 자리다
const HELD_AT: Vector2 = Vector2(0.5, 304.0 / 720.0)

var grab: float = 0.0                  # 손이 다가와 다 집을 때까지(0~1)
var up: float = 0.0                    # 드라이브가 솟은 높이(그림의 px)
var lift: float = 0.0                  # 눈앞으로 가져온 정도(0~1)
var held_k: float = 1.5                # 눈앞에 든 드라이브의 크기. 1 이면 고르는 화면의 드라이브와 같다
var live: float = 1.0                  # 드라이브의 틈에서 새는 빛의 세기. VEIL 이 말하면 오르내린다
var sway: Vector2 = Vector2.ZERO       # 당기느라 떨리거나 손에 들려 흔들리는 만큼(화면의 px)

var _sheet: BakedSheet = null
var _hand: BakedSheet = null
var _dark: ColorRect = null            # 그림 바깥. 옆으로 긴 화면에서 드러난다
var _n: Dictionary = {}                # 층의 이름 → Node2D

func _ready() -> void:
	name = "CoreEnd"
	visible = false
	_dark = ColorRect.new()
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.position = Vector2(-3000.0, -3000.0)
	_dark.size = Vector2(7300.0, 6600.0)
	add_child(_dark)
	# 방, 손과 드라이브, 받침의 턱, 드라이브를 가린 손가락의 차례로 겹친다. 손가락은 손과 똑같이 움직인다
	for e: Array in [["base", "", ["room", "shade", "pool"]], ["held", "", ["back", "card", "thread"]], ["edge", "", ["lip", "pool_lip"]], ["over", "", ["tips", "shine"]]]:
		var group := Node2D.new()
		group.name = str(e[0]).capitalize()
		add_child(group)
		_n[e[0]] = group
		for what: String in e[2]:
			var one := Node2D.new()
			group.add_child(one)
			_n[what] = one
	_sheet = BakedSheet.new(ID, _n["room"], _n["thread"])
	_sheet.also = _n
	add_child(_sheet)
	_sheet.open()
	BakedSheet.ahead([HAND])

# 드라이브가 받침에 꽂혀 있고 손이 없는 처음으로 돌린다
func put_back() -> void:
	grab = 0.0
	up = 0.0
	lift = 0.0
	held_k = 1.5
	live = 1.0
	sway = Vector2.ZERO

# 눈의 자리와 화각에 맞춰 앉힌다. 그림이 화면을 다 덮었으면 참이다.
func seat(center: Vector2, focal: float, cam_z: float, lamp: float) -> bool:
	visible = lamp > 0.0 and _sheet.laid and not _sheet.waiting()
	if not visible:
		return false
	if _hand == null:
		_hand = BakedSheet.new(HAND, _n["back"], _n["tips"])
		_hand.also = _n
		add_child(_hand)
		_hand.open()
	var k: float = focal / ((DRIVE_Z - cam_z) * UNIT)
	scale = Vector2(k, k)
	position = center - EYE * k
	_dark.color = Color(0.0, 0.0, 0.0, lamp)
	_sheet.to(lamp)
	_hand.to(grab)
	_pose(k)
	return lamp >= 1.0

func _pose(k: float) -> void:
	var mid: Vector2 = DRIVE.get_center()
	var s: float = lerpf(1.0, held_k / k, lift)
	var at: Vector2 = (mid + Vector2(0.0, -up)).lerp((get_viewport_rect().size * HELD_AT - position) / k, lift) + sway / k
	for g: String in ["held", "over"]:
		(_n[g] as Node2D).scale = Vector2(s, s)
		(_n[g] as Node2D).position = at - mid * s
	var away: float = 1.0 - smoothstep(0.0, 0.66, grab)
	var near: float = 1.0 + 0.14 * away
	for h: String in ["back", "tips"]:
		var n: Node2D = _n[h]
		n.visible = grab > 0.0
		n.scale = Vector2(near, near)
		n.position = mid + FROM * away - mid * near
	# 턱에서 빠져나온 다음에는 드라이브가 턱보다 앞에 있다
	if up >= FREE and (_n["edge"] as Node2D).get_index() > (_n["held"] as Node2D).get_index():
		move_child(_n["edge"], (_n["held"] as Node2D).get_index())
	elif up < FREE and (_n["edge"] as Node2D).get_index() < (_n["held"] as Node2D).get_index():
		move_child(_n["edge"], (_n["held"] as Node2D).get_index())
	# 눈앞의 것을 보는 동안 뒤의 방은 어두워진다
	var back: float = lerpf(1.0, 0.40, lift)
	for g: String in ["base", "edge"]:
		(_n[g] as Node2D).modulate = Color(back, back, back)
	var apart: float = smoothstep(0.0, 70.0, up)
	(_n["shade"] as Node2D).modulate.a = 1.0 - smoothstep(4.0, 46.0, up)
	# 이 방에서 색이 있는 것은 드라이브의 빛뿐이라 구운 것보다 밝게 켠다
	for e: Array in [["thread", 1.0], ["shine", 1.0], ["pool", 1.0 - apart], ["pool_lip", 1.0 - apart]]:
		var g: float = GLOW * live * float(e[1]) * (1.0 - lift if e[0] in ["pool", "pool_lip"] else 1.0)
		(_n[e[0]] as Node2D).modulate = Color(g, g, g)

# 화면에서 드라이브가 놓인 자리. VEIL 이 여기를 짚는다
func drive_on_screen() -> Rect2:
	var g: Node2D = _n["held"]
	var to: Transform2D = transform * g.transform
	return Rect2(to * DRIVE.position, DRIVE.size * to.get_scale())
