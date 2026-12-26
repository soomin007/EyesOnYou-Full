extends Node

# 접근성 오버레이 · autoload. scene 전환에도 살아남아 전 화면에 일괄 적용한다.
#   · 화면 밝기 (blend mode 오버레이 · 셰이더 불필요, GL Compatibility/웹 안전)
#   · 효과음 자막 (SfxPlayer.sfx_played 구독 → 의미 있는 효과음을 텍스트로)
# 색약 모드는 화면 post-process 셰이더가 필요해 별도 단계에서 추가 예정(layer 120 자리 예약).
#
# 레이어: 밝기 post-process = 120 (게임/HUD/오버레이 위), 자막 = 125 (항상 그 위 · 가독성 유지).
# 값의 단일 진실은 GameState (settings.cfg 영속). apply()가 GameState를 읽어 반영.

# ─── 밝기 ─────────────────────────────────────────────
var _fx_layer: CanvasLayer
var _brightness_rect: ColorRect
var _bright_mat: CanvasItemMaterial

# ─── 효과음 자막 ──────────────────────────────────────
var _caption_layer: CanvasLayer
var _caption_box: VBoxContainer
var _captions: Array = []  # [{box: Control, t: float, text: String, menu: 메뉴가 떠 있을 때 났는가}]

const CAPTION_LIFETIME: float = 2.4
const CAPTION_FADE: float = 0.6
const CAPTION_MAX: int = 4
const CAPTION_TOP: float = 122.0        # 터치 기기에서는 일시정지 단추 아래(CAPTION_TOP_TOUCH)
const CAPTION_TOP_TOUCH: float = 210.0
const CAPTION_DEDUP_WINDOW: float = 0.5  # 같은 자막 연속 발생 시 새 줄 대신 타이머만 리셋

# 자막을 띄울 소리만 적는다. 발소리, 요원의 사격, 메뉴 소리, 경험치처럼 잦은 소리와, 큰 글자가 함께 뜨는 소리(레벨 업, 클리어, 실패)는 뺀다.
# 소리를 끄고 하는 사람이 놓치면 곤란한 일을 "무엇이 어떻게 함"으로 짧게 적는다(docs/design/ui_text.md).
# 열쇠는 소리의 이름이거나, 다른 소리를 빌려 쓴 자리가 SfxPlayer 의 마지막 인자로 넘기는 이름이다. 여기 없는 이름은 자막이 뜨지 않는다.
const CAPTION_MAP: Dictionary = {
	# 적. 화면 밖에서 오는 위협
	"enemy_notice": "적에게 들킴",
	"enemy_patrol_fire": "적이 쏨",
	"turret_aim": "포탑이 겨눔",
	"turret_fire": "포탑이 쏨",
	"enemy_sniper_charge": "저격수가 겨눔",
	"sniper_quick": "저격수가 겨눔",
	"sniper_nest": "저격수가 겨눔",
	"enemy_sniper_fire": "저격수가 쏨",
	"enemy_call": "적이 증원을 부름",
	"guards_in": "적이 더 나타남",
	"enemy_drone_drop": "드론이 폭탄을 떨어뜨림",
	"enemy_grenade_throw": "유탄이 날아옴",
	"enemy_bomber_beep": "자폭병이 곧 터짐",
	"enemy_bomber_explode": "자폭병이 터짐",
	"enemy_death": "적이 쓰러짐",
	# 보스
	"boss_phase_change": "보스의 공격이 바뀜",
	"boss_windup": "보스가 곧 공격함",
	"boss_shot": "보스가 쏨",
	"boss_missile_launch": "보스가 미사일을 쏨",
	"bomb_throw": "보스가 폭탄을 떨어뜨림",
	"boss_shell": "포탄이 날아옴",
	"boss_dash": "보스가 돌진함",
	"boss_slam": "보스가 내리찍음",
	"boss_sweep": "보라색 빛이 훑고 지나감",
	"boss_steam": "보스가 김을 뿜음",
	"boss_stall": "보스가 멈춤",
	"boss_self_destruct_alarm": "보스가 곧 자폭함",
	"boss_self_destruct_disarm": "보스가 다시 떠오름",
	"boss_death": "보스가 부서짐",
	"antenna_on": "반대쪽 안테나가 켜짐",
	"core_up": "제어 코어가 올라옴",
	"spike_rise": "가시가 솟음",
	"platform_gone": "발판이 사라짐",
	# 케이블과, 그 끝에 매인 장치. 끊는 것은 요원이고 이어받는 것은 VEIL 이다
	"line_cut": "케이블이 끊김",
	"thread_cut": "케이블이 끊김",
	"last_thread": "케이블이 끊김",
	"veil_cut": "VEIL의 케이블이 끊김",
	"veil_take": "VEIL이 장치를 이어받음",
	"line_retake": "적이 장치를 도로 빼앗음",
	"boss_plug": "보스가 VEIL의 케이블을 꽂음",
	"boss_break": "보스의 팔이 부러짐",
	"head_fall": "두건이 떨어짐",
	"hood_shed": "두건이 벗겨짐",
	"lights_back": "불이 다시 켜짐",
	# 방 안의 위험과 장치
	"bomb_explode": "폭발",
	"bullet_deflect_shield": "총알이 튕김",
	"train_near": "열차가 다가옴",
	"train_call": "열차가 다가옴",
	"train_pass": "열차가 지나감",
	"beam_near": "수색등이 다가옴",
	"debris_near": "천장에서 잔해가 떨어짐",
	"water_rise": "물이 차오름",
	"collapse": "시설이 무너짐",
	"cover_break": "엄폐물이 부서짐",
	"lamp_break": "전등이 깨짐",
	"screen_break": "화면이 깨짐",
	"siren_flash": "경보가 울림",
	"blackout_fade_in": "불이 꺼짐",
	"gate_unlock": "문이 열림",
	"room_free": "문이 열림",      # 싸움터의 셔터(StageClear._bolt)
	"gate_down": "선로의 문이 내려옴",
	"shutter_burst": "셔터가 부서짐",
	"hatch_open": "해치가 열림",
	"lever_pull": "레버를 당김",
	"drop_platform_descend": "발판이 내려옴",
	# 요원
	"player_hurt": "요원이 다침",
	"player_death": "요원이 쓰러짐",
	"hp_collect": "체력을 회복함",
	"lock_break": "잠긴 체력 칸이 풀림",
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_brightness_overlay()
	_build_caption_overlay()
	if SfxPlayer.has_signal("sfx_played"):
		SfxPlayer.sfx_played.connect(_on_sfx_played)
	apply()

# Main.gd가 GameState.load_settings() 직후 호출. Settings에서 값 바꿀 때도 호출.
func apply() -> void:
	_apply_brightness()

# Settings에서 자막 토글을 켤 때 한 줄 예시를 띄워 위치/모양을 보여준다 (플래그와 무관하게 1회).
func preview_caption() -> void:
	_add_caption("효과음 자막 예시")

# ─── 밝기 구현 ────────────────────────────────────────
func _build_brightness_overlay() -> void:
	_fx_layer = CanvasLayer.new()
	_fx_layer.layer = 120
	add_child(_fx_layer)
	_brightness_rect = ColorRect.new()
	_brightness_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_brightness_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bright_mat = CanvasItemMaterial.new()
	_brightness_rect.material = _bright_mat
	_brightness_rect.visible = false
	_fx_layer.add_child(_brightness_rect)

func _apply_brightness() -> void:
	var b: float = clampf(GameState.screen_brightness, 0.5, 1.5)
	if absf(b - 1.0) < 0.005:
		_brightness_rect.visible = false
		return
	_brightness_rect.visible = true
	if b < 1.0:
		# 화면을 b배로 곱해 어둡게 (result = dst * b)
		_bright_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
		_brightness_rect.color = Color(b, b, b, 1.0)
	else:
		# (b-1)만큼 빛을 더해 밝게 (result = dst + add)
		_bright_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		var add: float = b - 1.0
		_brightness_rect.color = Color(add, add, add, 1.0)

# ─── 효과음 자막 구현 ─────────────────────────────────
func _build_caption_overlay() -> void:
	_caption_layer = CanvasLayer.new()
	_caption_layer.layer = 125
	add_child(_caption_layer)
	_caption_box = VBoxContainer.new()
	# 오른쪽 위, HUD 의 방 이름 판 아래에서 시작해 밑으로 쌓인다(최신 자막이 맨 아래).
	# 바닥 근처에 두면 다가오는 적과 터치 버튼을 가린다.
	_caption_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_caption_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_caption_box.offset_left = -16.0
	_caption_box.offset_right = -16.0
	_caption_box.offset_top = CAPTION_TOP
	_caption_box.offset_bottom = CAPTION_TOP
	_caption_box.add_theme_constant_override("separation", 5)
	_caption_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_layer.add_child(_caption_box)

func _on_sfx_played(id: String) -> void:
	if not GameState.sfx_captions:
		return
	if not CAPTION_MAP.has(id):
		return
	var text: String = str(CAPTION_MAP[id])
	# 같은 자막이 짧은 시간에 연속 발생하면 새 줄 대신 직전 줄 타이머만 리셋 (스팸 방지).
	if _captions.size() > 0:
		var last: Dictionary = _captions[_captions.size() - 1]
		if str(last.get("text", "")) == text and float(last.get("t", 99.0)) < CAPTION_DEDUP_WINDOW:
			last["t"] = 0.0
			var lb := last.get("box") as CanvasItem
			if lb != null and is_instance_valid(lb):
				lb.modulate.a = 1.0
			return
	_add_caption(text)

func _add_caption(text: String) -> void:
	_caption_box.offset_top = CAPTION_TOP_TOUCH if OrientationGuard.is_touch_device() else CAPTION_TOP
	_caption_box.offset_bottom = _caption_box.offset_top
	var pc := PanelContainer.new()
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.size_flags_horizontal = Control.SIZE_SHRINK_END
	pc.add_theme_stylebox_override("panel", UiKit.shade(12.0, 5.0, 0.84))
	var r: HBoxContainer = UiKit.row(8)
	pc.add_child(r)
	# 소리라는 표시. VEIL 의 자막과 헷갈리지 않게 이름 대신 울림 모양을 붙인다.
	var wave := Control.new()
	wave.custom_minimum_size = Vector2(16.0, 16.0)
	wave.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wave.draw.connect(func() -> void:
		wave.draw_circle(Vector2(3.0, 8.0), 2.4, UiKit.SOFT, true, -1.0, true)
		for k in 2:
			wave.draw_arc(Vector2(3.0, 8.0), 6.0 + 4.6 * k, -0.85, 0.85, 14, UiKit.SOFT, 3.05, true))
	r.add_child(wave)
	r.add_child(UiKit.label(text, UiKit.BODY, UiKit.TEXT))
	_caption_box.add_child(pc)
	_captions.append({"box": pc, "t": 0.0, "text": text, "menu": get_tree().paused})
	while _captions.size() > CAPTION_MAX:
		var old: Dictionary = _captions.pop_front()
		var ob := old.get("box") as Node
		if ob != null and is_instance_valid(ob):
			ob.queue_free()

func _process(delta: float) -> void:
	if _captions.is_empty():
		return
	var halted: bool = get_tree().paused
	var still: Array = []
	for c in _captions:
		var cc: Dictionary = c
		var box := cc.get("box") as CanvasItem
		if box == null or not is_instance_valid(box):
			continue
		# 판이 멈추면 그 전에 난 소리의 자막도 함께 멈춘다. 일시정지 창의 글을 덮지 않게 감추고,
		# 이어서 하면 남은 시간만큼 다시 보인다. 메뉴에서 난 소리의 자막은 멈추지 않는다.
		box.visible = not halted or bool(cc.get("menu", false))
		if not box.visible:
			still.append(cc)
			continue
		var t: float = float(cc.get("t", 0.0)) + delta
		cc["t"] = t
		if t >= CAPTION_LIFETIME:
			box.queue_free()
			continue
		var fade_start: float = CAPTION_LIFETIME - CAPTION_FADE
		if t > fade_start:
			box.modulate.a = clampf(1.0 - (t - fade_start) / CAPTION_FADE, 0.0, 1.0)
		still.append(cc)
	_captions = still
