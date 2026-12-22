extends Node

# 디버그 모드 표시등 (autoload). GameState.debug_unlocked가 켜지면 화면 위 가운데에 작은 칩을 띄운다.
# 전역 오버레이라 타이틀, 맵선택, 인게임, 설정 등 모든 씬에서 보인다(디버그가 켜져 있음을 항상 알림).
# debug_unlocked는 세션 한정(비영속)이라 새 세션엔 자동으로 사라진다.
# 자리가 가운데인 까닭: 네 모서리에는 체력, VEIL 의 눈, 버튼, 조작 안내가 있다. 위 가운데 18px 은 어느 화면에서도 비어 있다.

var _layer: CanvasLayer = null
var _chip: HBoxContainer = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = 127  # OrientationGuard(128) 바로 아래, 그 외 모든 오버레이 위
	add_child(_layer)
	_chip = UiKit.row(4)   # 입력은 막지 않는다
	_chip.add_child(UiMark.of("dot", 12.0, Color(0.98, 0.75, 0.25)))
	_chip.add_child(UiKit.ground(UiKit.label("DEBUG", UiKit.NOTE, Color(0.98, 0.75, 0.25)), 3, 0.9))
	_chip.visible = false
	_layer.add_child(_chip)
	_reposition()
	get_viewport().size_changed.connect(_reposition)

func _process(_delta: float) -> void:
	if _chip != null and _chip.visible != GameState.debug_unlocked:
		_chip.visible = GameState.debug_unlocked
		_reposition()

func _reposition() -> void:
	if _chip != null:
		_chip.position = Vector2((get_viewport().get_visible_rect().size.x - _chip.get_combined_minimum_size().x) * 0.5, -3.0)
