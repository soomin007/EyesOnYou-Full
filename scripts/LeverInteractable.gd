class_name LeverInteractable
extends Area2D

# 환경 퍼즐용 레버. 플레이어가 영역 안에 있을 때 attack 키로 한 번 당겨진다.
# - body_entered/exited로 player.nearby_lever를 세팅 → Player._try_attack이 사격 대신 레버를 흡수.
# - try_pull()이 실제 활성화. one_shot=true(기본)면 한 번 당기고 잠김.
# - signal pulled(lever_id)로 Stage가 효과(발판 내림 / 환기구 열림 등)를 trigger.

signal pulled(lever_id: String)

@export var lever_id: String = ""
@export var one_shot: bool = true
@export var hint_color: Color = Color(0.55, 0.85, 0.95):  # ARCTURUS 청색 · 기본 hint. 만든 뒤에 바꿔도 손잡이 색에 반영된다
	set(v):
		hint_color = v
		if not active:
			DeviceArt.set_lamp(_knob, v)

var active: bool = false
var locked: bool = false  # one_shot 후 다시 못 당기게

var _handle: Node2D
var _knob: Node2D
var _prompt: Label  # 근접 시 "공격으로 당기기" 안내 (피드백: 레버를 못 알아봄)

func _ready() -> void:
	add_to_group("lever")
	# 정찰 POI(보상 재정의 2026-08-21) · 정찰 보상 활성 시 VeilSight가 위치를 청색으로 짚는다.
	# 당겨진 레버는 try_pull에서 그룹 제거(발견이 끝난 요소는 안 짚음).
	add_to_group("recon_poi")
	collision_layer = 0
	collision_mask = 2  # 플레이어 layer (Player.gd 기준 layer 2)
	monitoring = true
	monitorable = true

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(40.0, 64.0)
	col.shape = shape
	add_child(col)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	_build_visual()

func _build_visual() -> void:
	# 스위치 함과 손잡이. 손잡이 끝의 공이 천천히 밝아졌다 어두워지며 만질 수 있음을 알린다.
	DeviceArt.lever_base(self, -1)
	var parts: Array[Node2D] = DeviceArt.lever_handle(self)
	_handle = parts[0]
	_knob = parts[1]
	_handle.rotation = deg_to_rad(-26.0)
	DeviceArt.set_lamp(_knob, hint_color)
	# 근접 안내 프롬프트(평소 숨김) · 레버가 상호작용 대상임을 글자로 명시(피드백: "정체불명 상자").
	_prompt = Label.new()
	_prompt.text = "공격으로 당기기"
	_prompt.add_theme_font_size_override("font_size", 14)
	_prompt.add_theme_color_override("font_color", Color(0.85, 0.95, 1.0))
	_prompt.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	_prompt.add_theme_constant_override("outline_size", 4)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.position = Vector2(-70.0, -64.0)
	_prompt.size = Vector2(140.0, 20.0)
	_prompt.modulate.a = 0.0
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_prompt)

func _show_prompt(show_it: bool) -> void:
	if _prompt == null or not is_instance_valid(_prompt):
		return
	var tw := _prompt.create_tween()
	tw.tween_property(_prompt, "modulate:a", 1.0 if show_it else 0.0, 0.18)

func _on_body_entered(body: Node) -> void:
	if locked:
		return
	if body.is_in_group("player"):
		body.set("nearby_lever", self)
		_show_prompt(true)

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		if body.get("nearby_lever") == self:
			body.set("nearby_lever", null)
		_show_prompt(false)

func try_pull() -> bool:
	if locked:
		return false
	if active and one_shot:
		return false
	active = true
	remove_from_group("recon_poi")   # 정찰 표식 해제 · 이미 찾은 요소
	if one_shot:
		locked = true
		# 플레이어가 이 레버를 더 이상 참조하지 않도록 정리
		for n in get_tree().get_nodes_in_group("player"):
			if n.get("nearby_lever") == self:
				n.set("nearby_lever", null)
	SfxPlayer.play("lever_pull")
	_animate_pull()
	pulled.emit(lever_id)
	return true

func _animate_pull() -> void:
	# 손잡이가 넘어가고 공이 초록으로 바뀐다. 안내 글은 할 일이 끝났으니 사라진다.
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_handle, "rotation", deg_to_rad(38.0), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_knob, "modulate", DeviceArt.GO, 0.18)
	_show_prompt(false)
