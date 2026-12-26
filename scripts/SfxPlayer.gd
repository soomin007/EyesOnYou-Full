extends Node

# 효과음 재생기. autoload · scene 전환에도 살아남는다.
# `assets/sfx/<id>.ogg` 또는 `<id><N>.ogg` (1~9 variant) 파일을 자동 등록.
# variant 패턴: `player_hurt1.ogg`, `player_hurt2.ogg` → SfxPlayer.play("player_hurt")
# 한 번 호출 시 등록된 variant 중 하나 무작위 재생.
#
# 풀링 · POOL_SIZE 개의 AudioStreamPlayer를 round-robin. 짧은 SFX 동시 재생 처리.

const POOL_SIZE: int = 8
const BASE_DB: float = -6.0
const SILENT_DB: float = -80.0

# 위치 기반(2D) 풀 · play_at()이 사용. 음원을 world_pos에 두고 Player의
# AudioListener2D 기준으로 거리 감쇠 + 좌우 팬. 적/보스/폭탄/총알 등 화면상
# 위치가 있는 소리에 사용 (UI·스토리·플레이어 자기 소리는 기존 play() 유지).
const POOL2D_SIZE: int = 12
# max_distance에서 무음. 가장 큰 ARENA(폭 1920)에서도 반대편 끝이 약하게 들리도록 넉넉히.
const SFX_2D_MAX_DISTANCE: float = 2400.0
const SFX_2D_ATTENUATION: float = 1.2

# 효과음 재생 시 emit · 접근성 자막(Accessibility)이 구독. id는 base id(variant 번호 없음).
# 볼륨 0이어도 play()는 호출되므로 무음 플레이 중에도 자막은 동작한다.
signal sfx_played(id: String)

# 어두운 방이 소리를 가로채는 자리(scripts/night/NightSound.gd). 비어 있으면 아무 일도 없다. 밝은 방에서는 늘 비어 있다.
# (id, 자리, 자막 이름)으로 부르고, 참을 돌려주면 그쪽에서 이미 소리를 낸 것이다. 자리가 없는 소리는 Vector2.INF 를 넘긴다.
# 게임의 주사위를 굴린 다음에 묻는다. 소리를 갈아 끼워도 적의 움직임이 달라지지 않는다.
var tap: Callable = Callable()

# 밝은 방의 효과음을 갈아 끼우는 자리(scripts/DaySound.gd). 주소의 ?sfx=old 나 EOY_SFX=old 로 끄면 비어 있고, 그때는 assets/sfx 의 예전 소리가 그대로 난다.
# (id, 자막 이름)으로 부르면 [틀 소리, 더하는 dB, 곱하는 높이]를 돌려준다. 빈 배열이면 예전 소리를 튼다. tap 이 먼저 가져간 소리는 묻지 않는다.
var swap: Callable = Callable()
var _day: Node = null            # 그 자리를 맡은 DaySound. 예전 소리로 켜면 비어 있다

# SFX별 dB 보정 · 어떤 효과음은 너무 크고 어떤 건 너무 작아서 mixing 균형용.
# 사용자 피드백 기반(2026-05-09): jump/double_jump 너무 큼, step/land 거의 안 들림.
# 양수 = 더 크게, 음수 = 더 작게.
const VOLUME_OFFSETS: Dictionary = {
	"player_jump":        -10.0,
	"player_step":        6.0,
	"player_land":        5.0,
	"player_dash":        -8.0,
	"player_hurt":        -0.0,
	"player_death":       0.0,
	# 2026-05-16 사용자 피드백 기반 보정.
	"bullet_fire":        -8.0,   # 사격 너무 큼 · 연발이라 더 신경 쓰임
	"bullet_impact_wall": -5.0,   # 벽 충돌음 큼
	"bomb_throw":         -7.0,   # 보스 폭탄 · 사용자 피드백: 너무 큼 (-2 → -7)
	"bomb_explode":       6.0,    # 너무 작음
	"enemy_hurt":         -4.0,   # 적 피격 큼
	"enemy_drone_drop":   -8.0,   # 너무 큼
	# enemy_drone_hover는 SfxPlayer 경유 안 함 · DroneBehavior.gd가 AudioStreamPlayer2D로 positional 처리.
	# 2026-06-05 사용자 피드백 · 첫 풀 플레이.
	"skill_active_use":   6.0,    # 폭발 스킬 발동이 너무 작아 안 들림 (+ _spawn_explosion에서 bomb_explode 레이어로 임팩트 보강)
	"boss_phase_change":  -4.0,   # 좀 큼
	"veil_subtitle_in":   -6.0,   # 대사마다 울려 거슬림 · 더 fade
	"arcturus_enter":     -3.0,   # 아주 조금 줄임
	"ui_focus":           14.0,   # 아예 안 들렸음 · 크게 끌어올림
	"ui_confirm":         4.0,    # 살짝 작음
	"ui_cancel":          4.0,    # 살짝 작음
	"ui_pause_open":      4.0,    # 살짝 작음
	"ui_slider_tick":     -8.0,   # 너무 큼 · slider 끌면 연속 발화
	# 2026-06-05 사용자 피드백 (2차).
	"levelup":            -3.0,   # 조금 크게 들림
	"skill_pick":         -3.0,
	"hatch_open":         -6.0,   # 너무 큼 · lever_pull은 OK, 해치만 큼
	"enemy_bomber_beep":  -5.0,
	"enemy_bomber_explode": -4.0,
	"enemy_sniper_charge": -4.0,
	"enemy_death": -3.5,          # 예전 파일은 21Hz 의 울림뿐이라 노트북과 폰에서는 들리지 않았다(tools/sfx_down.py)
	"body_fall": -5.5,
	"shell_fall": -4.5,
	"cover_break": -2.0,
	"debris_near": -3.0,          # 아래 일곱은 20Hz 의 울림 하나를 함께 써서 들리지 않던 것을 나눴다(tools/sfx_site.py)
	"shutter": -8.0,
	"platform_gone": -4.0,
	"water_rise": -4.0,
	"boss_sweep": -2.0,
	"drop_platform_descend": -4.0,
	"plate_step_inactive": -6.0,
	"enemy_patrol_fire": -10.0,   # 예전 파일은 요원의 총보다 20dB 작아 들리지 않았다. 새로 만들어 조금 작게 맞췄다(tools/sfx_guard.py)
	"enemy_notice": -5.0,         # 적이 알아챈 소리. 총소리에 묻히지 않을 만큼만
	"enemy_grenade_throw": -3.0,
	"heal_shard": -4.0,           # 처치마다 날 수 있다. 처치음 뒤에 얌전히 깔리게
	"near_dodge": -2.0,
	"train_pass": -3.0,           # 다가오는 소리에 바로 이어지는 큰 소리. 그대로 두면 총소리까지 덮는다
	"beam_near": 3.0,
}

# 알려진 SFX ID 목록. 새 파일 추가하면 여기 등록 (또는 _register_sfx 직접 호출).
# sfx_list.md의 ID와 1:1.
# 파일 확장자: .mp3 / .ogg / .wav 모두 시도 · ElevenLabs는 MP3 출력이라 보통 mp3.
const _SFX_EXTENSIONS: Array[String] = [".mp3", ".ogg", ".wav"]

const KNOWN_SFX: Array[String] = [
	# Player (더블점프는 player_jump 재사용 · 별도 ID 없음)
	"player_jump", "player_land", "player_dash",
	"player_hurt", "player_death", "player_step",
	# Combat
	"bullet_fire", "bullet_impact_wall", "bullet_impact_enemy", "bullet_deflect_shield",
	"bomb_throw", "bomb_explode",
	# Enemy
	"enemy_patrol_fire", "enemy_sniper_charge", "enemy_sniper_fire",
	"enemy_drone_hover", "enemy_drone_drop",
	"enemy_bomber_beep", "enemy_bomber_explode",
	"enemy_hurt", "enemy_death", "body_fall", "shell_fall", "cover_break",
	"enemy_notice",   # 적이 요원을 알아챈 순간. 직접 만든 wav(짧은 두 음, 2026-12-23)
	"enemy_grenade_throw",   # 유탄병이 던지는 소리. 직접 만든 wav(쇠고리 튕기는 소리와 팔을 휘두르는 바람, 2026-12-23)
	# Boss · BossSentinel은 charge 공격 없음(bomb + missile + self-destruct only).
	# 기존 KNOWN_SFX에 있던 boss_charge_* 항목은 코드와 불일치라 제거.
	"boss_phase_change", "boss_missile_launch", "boss_hurt",
	"boss_self_destruct_alarm", "boss_self_destruct_disarm", "boss_death",
	# Pickups
	"xp_collect", "hp_collect", "levelup", "skill_pick", "skill_active_use",
	"heal_shard", "near_dodge",   # 회복 조각을 얻는 소리, 대시로 공격을 흘려보낸 소리. 직접 만든 wav(2026-12-23)
	# Environment
	"spike_hit", "lever_pull", "plate_step_inactive", "plate_step_active",
	"hatch_open", "drop_platform_descend", "gate_unlock",
	"siren_flash", "blackout_fade_in", "challenge_clear", "challenge_fail",
	# 화면 밖에서 다가오는 것들. 저격수가 겨누는 소리를 빌려 쓰던 것을 저마다의 소리로 나눴다. 직접 만든 wav(tools/sfx_make.py, 2026-12-24).
	"train_near", "train_pass", "beam_near",
	"debris_near", "shutter", "platform_gone", "water_rise", "boss_sweep",
	"power_cut",   # 차단기가 떨어지고 변압기의 울림이 가라앉는 소리(tools/sfx_make.py)
	# 어두운 방. 등이 깨지는 소리, 손전등을 누르는 소리, 붙어서 쏜 소리 없는 한 발. 직접 만든 wav(tools/sfx_night.py, 2026-12-24).
	"lamp_break", "torch_click", "hush_shot",
	# 14-2 터널의 전등이 차례로 켜지는 소리. 벽을 타고 멀리 울린다(tools/sfx_site.py).
	"light_clunk",
	# UI
	"ui_focus", "ui_confirm", "ui_cancel", "ui_slider_tick", "ui_pause_open",
	# Story / special
	"veil_subtitle_in", "arcturus_enter", "terminal_typewrite",
	"bestiary_first_seen", "stage_clear_chime", "boss_alert_text",
]

# 그림이나 VEIL의 말이 내는 소리. 쓰러진 몸이 바닥에 닿을 때처럼 규칙과 상관없는 때에 나므로, 게임이 함께 쓰는 주사위 대신 제 주사위로 고른다.
# 함께 쓰는 주사위를 한 번 더 굴리면 그 뒤에 나올 적과 보상이 모두 달라진다. VEIL이 한마디를 더 하거나 덜 한다고 떨어지는 잔해의 자리가 바뀌어서는 안 된다.
const BY_PICTURE: Array[String] = ["body_fall", "shell_fall", "exit_step", "room_shut", "room_free", "veil_subtitle_in"]
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()

var _players: Array[AudioStreamPlayer] = []
var _next_idx: int = 0
var _players2d: Array[AudioStreamPlayer2D] = []
var _next_idx2d: int = 0
var _slips: PackedInt64Array = []        # 재생기마다 지금 쥐고 있는 소리의 번호(play_at 이 돌려준 것)
var _slip: int = 0
# id → Array[AudioStream]. 길이 0이면 미등록(아직 파일 없음) · play() 호출 시 무시.
var _streams: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		p.volume_db = SILENT_DB
		add_child(p)
		_players.append(p)
	for i in POOL2D_SIZE:
		var p2 := AudioStreamPlayer2D.new()
		p2.bus = "Master"
		p2.volume_db = SILENT_DB
		p2.max_distance = SFX_2D_MAX_DISTANCE
		p2.attenuation = SFX_2D_ATTENUATION
		add_child(p2)
		_players2d.append(p2)
	_slips.resize(POOL2D_SIZE)
	for id in KNOWN_SFX:
		_register_sfx(id)
	if not _old_asked():
		_day = (load("res://scripts/DaySound.gd") as GDScript).new()
		add_child(_day)

# 예전 소리로 들으려는가
func _old_asked() -> bool:
	var raw: String = OS.get_environment("EOY_SFX")
	if raw == "" and OS.has_feature("web"):
		raw = str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('sfx') || ''", true))
	return raw == "old"

# 한 싸움에서만 나는 소리의 묶음(DayCues.PACK 의 이름)을 미리 받는다. 싸움을 여는 쪽이 한 번 부른다.
# 부르지 않아도 그 소리를 처음 낼 때 받기 시작하지만, 웹에서는 다 받을 때까지 예전 소리가 대신 난다.
func bring(pack: String) -> void:
	if _day != null:
		_day.call("bring", pack)

# 끊이지 않고 되풀이되는 소리(DayCues.LOOP). [소리, 더하는 dB] 이고, 예전 소리로 듣거나 묶음을 아직 받지 못했으면 빈 배열이다.
# 틀고 멎게 하고 크기를 바꾸는 일은 부르는 쪽이 제 재생기로 한다(scripts/cut/CutSound.gd).
func loop(id: String) -> Array:
	return _day.call("loop", id) if _day != null else []

# 예전 소리 한 벌에서 하나를 고른다. 여기서 게임의 주사위를 한 번 굴린다. 예전에 소리가 없던 자리(like 가 빈 이름)에서는 굴리지 않는다.
func _old_take(like: String, own_dice: bool) -> AudioStream:
	var variants: Array = _streams.get(like, [])
	if variants.is_empty():
		return null
	return variants[(_dice.randi() if own_dice else randi()) % variants.size()]

# [틀 소리, 더하는 dB, 곱하는 높이]. 갈아 끼울 것이 없으면 예전 소리(old)를 그대로 튼다.
func _dressed(id: String, cue: String, old: Array) -> Array:
	var got: Array = swap.call(id, cue) if swap.is_valid() else []
	return old if got.is_empty() else got

# 한 SFX의 모든 variant를 스캔해 등록. base(번호 없음) + 1~9 variant 시도.
# 확장자는 mp3/ogg/wav 순으로 첫 매치 사용.
# ResourceLoader.exists로 사전 체크 → 웹 빌드에서 누락 파일 로드 에러 방지.
func _register_sfx(id: String) -> void:
	var variants: Array = []
	var base: AudioStream = _try_load_with_ext(id)
	if base != null:
		variants.append(base)
	for i in range(1, 10):
		var v: AudioStream = _try_load_with_ext("%s%d" % [id, i])
		if v != null:
			variants.append(v)
	if not variants.is_empty():
		_streams[id] = variants

func _try_load_with_ext(name: String) -> AudioStream:
	for ext in _SFX_EXTENSIONS:
		var path: String = "res://assets/sfx/%s%s" % [name, ext]
		if ResourceLoader.exists(path):
			var s: AudioStream = load(path) as AudioStream
			if s != null:
				# MP3는 기본 looping이지만 짧은 SFX는 loop=false여야 한 번만 재생.
				if s is AudioStreamMP3:
					(s as AudioStreamMP3).loop = false
				return s
	return null

# 효과음 재생. id 미등록(파일 없음) 또는 sfx 볼륨 0 시 no-op.
# volume_offset_db: 호출 사이트에서 추가 보정. VOLUME_OFFSETS의 기본 보정에 더해짐.
# cue: 다른 소리를 빌려 쓰는 자리에서 소리 자막이 알아볼 이름(Accessibility.CAPTION_MAP). 열차 예고가 "저격 조준"으로 뜨던 것을 막는다.
func play(id: String, volume_offset_db: float = 0.0, pitch: float = 1.0, cue: String = "") -> void:
	var like: Array = DayCues.STAND.get(id, [id, 0.0, 1.0])      # 예전 소리 한 벌에는 없는 소리는 비슷한 예전 소리로 대신한다
	var stream: AudioStream = _old_take(str(like[0]), id in BY_PICTURE or cue in BY_PICTURE)
	if stream == null and str(like[0]) != "":
		return
	if tap.is_valid() and tap.call(id, Vector2.INF, cue):
		sfx_played.emit(id if cue == "" else cue)
		return
	var one: Array = _dressed(id, cue, [stream, like[1], like[2]])
	if one[0] != null:                       # 대신할 예전 소리가 없는 자리는 새 묶음을 받을 때까지 조용하다. 자막은 뜬다
		var player: AudioStreamPlayer = _players[_next_idx]
		_next_idx = (_next_idx + 1) % _players.size()
		player.stream = one[0]
		var preset_offset: float = float(VOLUME_OFFSETS.get(like[0], 0.0))
		player.volume_db = _target_db() + preset_offset + volume_offset_db + float(one[1])
		# 같은 소스 재활용 시 변형용(<1 = 낮고 느리게. 2026-08-21 사용자 "낙석이 내 폭탄 소리").
		# 풀 재사용이라 매 재생 무조건 대입(이전 재생의 피치가 남지 않게).
		player.pitch_scale = pitch * float(one[2])
		player.play()
	emit_signal("sfx_played", id if cue == "" else cue)

# 위치 기반 재생. world_pos에 음원을 두고 Player.AudioListener2D 기준 거리 감쇠 + 좌우 팬.
# 그 외 규약은 play()와 동일 · 미등록 id no-op, 볼륨 0이어도 자막 위해 play + emit.
# 낸 소리의 번호를 돌려준다. 그 번호로 hush 를 부르면 그 소리만 멎는다. 내지 않았거나 어두운 방이 가져간 소리는 0이다.
func play_at(id: String, world_pos: Vector2, volume_offset_db: float = 0.0, pitch: float = 1.0, cue: String = "") -> int:
	var like: Array = DayCues.STAND.get(id, [id, 0.0, 1.0])
	var stream: AudioStream = _old_take(str(like[0]), id in BY_PICTURE)
	if stream == null and str(like[0]) != "":
		return 0
	if tap.is_valid() and tap.call(id, world_pos, cue):
		sfx_played.emit(id if cue == "" else cue)
		return 0
	var one: Array = _dressed(id, cue, [stream, like[1], like[2]])
	if one[0] == null:
		sfx_played.emit(id if cue == "" else cue)
		return 0
	var player: AudioStreamPlayer2D = _players2d[_next_idx2d]
	_slip += 1
	_slips[_next_idx2d] = _slip
	_next_idx2d = (_next_idx2d + 1) % _players2d.size()
	player.stream = one[0]
	player.global_position = world_pos
	var preset_offset: float = float(VOLUME_OFFSETS.get(like[0], 0.0))
	player.volume_db = _target_db() + preset_offset + volume_offset_db + float(one[1])
	player.pitch_scale = pitch * float(one[2])   # 풀 재사용 · 매 재생 무조건 대입
	player.play()
	emit_signal("sfx_played", id if cue == "" else cue)
	return _slip

# play_at 이 돌려준 번호의 소리를 멎게 한다. 겨누기나 호출처럼 도중에 깨질 수 있는 예고는 깨지는 순간 소리도 멎어야 한다. 남아 있으면 아직 오는 줄 안다.
# 그사이에 재생기를 다른 소리가 가져갔으면 아무 일도 없다.
func hush(slip: int) -> void:
	var i: int = _slips.find(slip) if slip > 0 else -1
	if i >= 0:
		_players2d[i].stop()

func _target_db() -> float:
	var v: float = clampf(GameState.sfx_volume, 0.0, 1.0)
	if v <= 0.001:
		return SILENT_DB
	return BASE_DB + linear_to_db(v)

# 메뉴 root 아래 모든 Button에 ui_focus / ui_confirm SFX 자동 연결.
# 메타 "ui_sfx_wired" 체크해 중복 connect 방지.
# 게임 내 선택(LevelUpOverlay 카드 등) 버튼은 별도 SFX가 있으니 skip · 호출 사이트가 wire 호출 자체를 안 함.
func wire_ui_buttons(root: Node) -> void:
	if root == null:
		return
	_wire_recursive(root)

func _wire_recursive(node: Node) -> void:
	if node is Button:
		var b: Button = node
		if not b.has_meta("ui_sfx_wired"):
			b.set_meta("ui_sfx_wired", true)
			b.focus_entered.connect(_on_ui_button_focus)
			b.pressed.connect(_on_ui_button_pressed)
	for c in node.get_children():
		_wire_recursive(c)

func _on_ui_button_focus() -> void:
	play("ui_focus")

func _on_ui_button_pressed() -> void:
	play("ui_confirm")
