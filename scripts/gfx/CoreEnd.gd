class_name CoreEnd
extends Node2D

# 마지막 복도의 끝 방. 드라이브를 모두 꺼내 간 보관실에 하나만 받침에 꽂혀 있다. 천장에 잘린 케이블도 늘어뜨렸는데, 왜 있는지 모르겠다는 말을 듣고 뺐다(2027-01-01).
# 그림은 요원이 걸음을 멈추는 자리(CoreTunnel.WITNESS_Z)에서 본 모습을 구운 것이다(tools/bake/story.py 의 core_end). 천장의 등이 켜질 때 떠오른다.
# 걸어가는 동안에는 복도의 셰이더(tunnel.gdshader)가 드라이브의 빛을 그린다. 멈춘 자리에서 두 그림의 드라이브는 꼭 겹친다.
# 멈춘 뒤에는 눈이 움직이지 않고 화각과 고개만 바뀌므로, 한 자리에서 구운 그림을 키우고 옮기는 것으로 충분하다.

const ID: String = "story/core_end"
const DRIVE_Z: float = 3026.0          # 셰이더의 DRIVE.z 와 같아야 한다
const UNIT: float = 6.857              # 복도의 1 이 그림의 몇 px 인가
const EYE: Vector2 = Vector2(640.0, 24.0)      # 그림에서 눈높이가 닿는 자리
const GLOW: float = 2.6

var _sheet: BakedSheet = null
var _dark: ColorRect = null            # 그림 바깥. 옆으로 긴 화면에서 드러난다

func _ready() -> void:
	name = "CoreEnd"
	visible = false
	_dark = ColorRect.new()
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.position = Vector2(-3000.0, -3000.0)
	_dark.size = Vector2(7300.0, 6600.0)
	add_child(_dark)
	var far := Node2D.new()
	var near := Node2D.new()                  # 드라이브에서 새는 빛. 이 방에서 색이 있는 것은 이것뿐이라 구운 것보다 밝게 켠다
	near.modulate = Color(GLOW, GLOW, GLOW)
	add_child(far)
	add_child(near)
	_sheet = BakedSheet.new(ID, far, near)
	add_child(_sheet)
	_sheet.open()

# 눈의 자리와 화각에 맞춰 앉힌다. 그림이 화면을 다 덮었으면 참이다.
func seat(center: Vector2, focal: float, cam_z: float, lamp: float) -> bool:
	visible = lamp > 0.0 and _sheet.laid and not _sheet.waiting()
	if not visible:
		return false
	var k: float = focal / ((DRIVE_Z - cam_z) * UNIT)
	scale = Vector2(k, k)
	position = center - EYE * k
	_dark.color = Color(0.0, 0.0, 0.0, lamp)
	_sheet.to(lamp)
	return lamp >= 1.0
