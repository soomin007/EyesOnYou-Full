class_name EnemyIcon
extends Control

# 적의 그림. 싸울 때 보는 몸 그림(scripts/gfx/actors/)을 그대로 쓰므로, 지도에서 본 적을 무대에서 바로 알아본다.
# 크게 놓으면 온몸이 서서 숨을 쉰다. 작게 놓으면 그 적을 알아보게 하는 자리(투구, 방패, 안테나)만 잘라 멈춘 그림으로 보여 준다.
# enemy_id 가 비어 있으면 아직 만나지 못한 적이라 물음표가 나온다.

const WHOLE_FROM: float = 60.0      # 짧은 변이 이보다 길면 온몸
const PLATE: Color = Color(0.043, 0.055, 0.075)

# 종류마다 [온몸이 담기는 네모, 작게 쓸 때 잘라 낼 네모]. 오른쪽을 볼 때의 인물 기준 좌표다. 발밑이 원점이고 드론은 몸 가운데가 원점이다.
const FRAMES: Dictionary = {
	"patrol": [Rect2(-30.0, -57.0, 60.0, 60.0), Rect2(-13.0, -55.0, 26.0, 26.0)],
	"sniper": [Rect2(-18.0, -45.0, 60.0, 48.0), Rect2(-12.0, -42.0, 26.0, 26.0)],
	"drone": [Rect2(-30.0, -28.0, 60.0, 56.0), Rect2(-27.0, -27.0, 54.0, 54.0)],
	"bomber": [Rect2(-30.0, -57.0, 60.0, 60.0), Rect2(-18.0, -52.0, 35.0, 35.0)],
	"shield": [Rect2(-30.0, -61.0, 64.0, 64.0), Rect2(-12.0, -59.0, 34.0, 34.0)],
	"jammer": [Rect2(-34.0, -61.0, 68.0, 64.0), Rect2(-24.0, -52.0, 48.0, 48.0)],
	"caller": [Rect2(-32.0, -61.0, 64.0, 64.0), Rect2(-20.0, -59.0, 36.0, 36.0)],
	"grenadier": [Rect2(-30.0, -57.0, 60.0, 60.0), Rect2(-15.0, -54.0, 31.0, 31.0)],
	"elite": [Rect2(-42.0, -88.0, 91.0, 91.0), Rect2(-17.0, -86.0, 38.0, 38.0)],
}

const WAIT: float = 4.0             # 이만큼 기다려도 그림이 오지 않으면 예전 그림으로 그린다(초)

static var _drew_on: int = -1       # 마지막으로 새 몸을 그린 프레임. 한 프레임에 하나씩만 그려 화면이 멈칫하지 않게 한다

var enemy_id: String = ""

var _pane: Control = null           # 테두리 안쪽만 남기고 잘라 내는 칸
var _stand: Stand = null
var _waited: float = 0.0

# 몸 그림이 올라서는 자리. 그림은 주인의 상태를 이름으로 읽으므로 필요한 것만 들고 있다.
class Stand extends Node2D:
	var elite: bool = false
	var ace: bool = false
	var robot: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pane = Control.new()
	_pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pane.clip_contents = true
	_pane.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 1)
	add_child(_pane)
	_pane.resized.connect(_fit)
	_place()

func _process(_delta: float) -> void:
	if _stand == null:
		_place()
	else:
		set_process(false)

func _place() -> void:
	if not FRAMES.has(enemy_id):
		var mark: UiMark = UiMark.of("unknown", 16.0, UiKit.SOFT)
		_pane.add_child(mark)
		mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 2)
		set_process(false)
		return
	var kind: String = "patrol" if enemy_id == "elite" else enemy_id
	if _waited < WAIT and RoomPages.late("actors/" + ("robo" if enemy_id == "elite" else str(RoomPages.SHEET.get(kind, kind)))):
		_waited += get_process_delta_time()
		return          # 웹에서 그림을 받는 중이다. 자리를 비워 두었다가 오면 그린다
	if not ActorRig.is_drawn(kind):
		if _drew_on == Engine.get_process_frames():
			return      # 이번 프레임에는 다른 적을 그렸다. 다음 프레임에 다시 온다
		_drew_on = Engine.get_process_frames()
	_stand = Stand.new()
	_stand.elite = enemy_id == "elite"      # 정예병은 대형 로봇이다
	_stand.ace = _stand.elite
	_stand.robot = _stand.elite
	_pane.add_child(_stand)
	var figure: ActorRig = _figure(kind)
	figure.sit_for_card()
	figure.advance(0.1)
	_fit()

func _figure(kind: String) -> ActorRig:
	match kind:
		"sniper": return CharacterArt.build_sniper(_stand) as ActorRig
		"drone": return CharacterArt.build_drone(_stand) as ActorRig
		"bomber": return CharacterArt.build_bomber(_stand) as ActorRig
		"shield": return CharacterArt.build_shield(_stand) as ActorRig
		"jammer": return CharacterArt.build_jammer(_stand) as ActorRig
		"caller": return CharacterArt.build_caller(_stand) as ActorRig
		"grenadier": return CharacterArt.build_grenadier(_stand) as ActorRig
	return CharacterArt.build_patrol(_stand) as ActorRig

func _whole() -> bool:
	return minf(size.x, size.y) >= WHOLE_FROM

func _fit() -> void:
	queue_redraw()
	if _stand == null:
		return
	var pair: Array = FRAMES[enemy_id]
	var r: Rect2 = pair[0 if _whole() else 1]
	var k: float = minf(_pane.size.x / r.size.x, _pane.size.y / r.size.y)
	# 요원은 왼쪽에서 오므로 적은 왼쪽을 본다. 몸은 오른쪽을 보고 서 있고 자리째로 뒤집는다.
	_stand.scale = Vector2(-k, k)
	_stand.position = _pane.size * 0.5 - r.get_center() * _stand.scale
	_stand.process_mode = Node.PROCESS_MODE_INHERIT if _whole() else Node.PROCESS_MODE_DISABLED

func _draw() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = PLATE
	box.border_color = UiKit.EDGE
	box.set_border_width_all(1)
	box.set_corner_radius_all(4)
	draw_style_box(box, Rect2(Vector2.ZERO, size))
