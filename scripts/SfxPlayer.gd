extends Node

# 효과음 재생기. autoload · scene 전환에도 살아남는다.
# `assets/sfx/<id>.ogg` 또는 `<id><N>.ogg` (1~9 variant) 파일을 자동 등록.
# variant 패턴: `player_hurt1.ogg`, `player_hurt2.ogg` → SfxPlayer.play("player_hurt")
# 한 번 호출 시 등록된 variant 중 하나 무작위 재생.
#
# 풀링 · POOL_SIZE 개의 AudioStreamPlayer를 round-robin. 짧은 SFX 동시 재생 처리.

const Tier: GDScript = preload("res://scripts/SfxTier.gd")      # 소리마다의 층과 그 층이 들릴 크기
const POOL_SIZE: int = 10
const BASE_DB: float = -6.0
const SILENT_DB: float = -80.0

# 위치 기반(2D) 풀 · play_at()이 사용. 음원을 world_pos에 두고 Player의
# AudioListener2D 기준으로 거리 감쇠 + 좌우 팬. 적/보스/폭탄/총알 등 화면상
# 위치가 있는 소리에 사용 (UI·스토리·플레이어 자기 소리는 기존 play() 유지).
const POOL2D_SIZE: int = 16
# max_distance에서 무음. 가장 큰 ARENA(폭 1920)에서도 반대편 끝이 약하게 들리도록 넉넉히. 멀어지며 작아지는 정도는 층마다 다르다(SfxTier.FADE).
const SFX_2D_MAX_DISTANCE: float = 2400.0

# 자리가 있는 소리는 두 귀에 절반씩 나뉘어 6dB 작게 난다. 그만큼 되돌려 준다. 돌려주지 않으면 같은 소리라도 play 로 부르면 크고 play_at 으로 부르면 작다.
const BOTH_EARS: float = 6.0
# 같은 소리가 CROWD_T 초 안에 또 나면 둘째부터 이만큼 줄인다. 세 갈래 총이 한 프레임에 보스를 다섯 번 맞히면 같은 파형 다섯이 겹쳐 14dB 가 솟고 소리가 찌그러졌다.
const CROWD_T: float = 0.05
const CROWD: Array[float] = [0.0, -8.0, -16.0]
# 큰 두 층의 서로 다른 소리가 STACK_T 초 안에 겹쳐도 하나마다 이만큼 줄인다. 장치가 팔을 부러뜨리는 순간에는 넷이 한꺼번에 난다. 먼저 난 것이 그 순간의 뜻이다.
const STACK_T: float = 0.12
const STACK: float = -2.5
const STACK_MOST: float = -6.0
# 큰 두 층이 나는 동안 음악이 물러났다가 돌아오는 때
const DIP_HOLD: float = 0.22             # 물러나 있는 시간(초)
const DIP_IN: float = 70.0               # 1초에 물러나는 폭(dB)
const DIP_OUT: float = 7.0               # 1초에 돌아오는 폭(dB). 이보다 빠르면 음악이 출렁거린다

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

# assets/sfx 의 소리마다 더하는 dB. 저마다의 층(SfxTier)이 들릴 크기에 맞춘 값이고, python tools/sfx_level.py --set 이 쓴다. 손으로 고치지 않는다.
# 처음에는 사용자가 귀로 하나씩 맞춘 값이었다(2026-05-09 부터 06-05 까지). 하나씩 맞추다 보니 소리끼리의 차례가 무너져서,
# 최종 보스의 소리가 다 작다는 지적(2026-12-27) 뒤로는 층을 정하고 그 크기에 맞춘다. 어떤 소리의 크기가 마음에 들지 않으면 SfxTier 에서 층이나 벗어난 만큼을 고친다.
const VOLUME_OFFSETS: Dictionary = {
	"arcturus_enter": 2.9,
	"beam_near": 5.3,
	"bestiary_first_seen": -0.5,
	"blackout_fade_in": 3.0,
	"body_fall": -16.0,
	"bomb_explode": 5.7,
	"bomb_throw": -14.2,
	"boss_alert_text": -0.8,
	"boss_death": 0.9,
	"boss_hurt": -3.2,
	"boss_missile_launch": -0.0,
	"boss_phase_change": -1.7,
	"boss_self_destruct_alarm": -0.5,
	"boss_sweep": 1.8,
	"bullet_deflect_shield": -10.0,
	"bullet_fire": -10.9,
	"bullet_impact_enemy": 1.8,
	"bullet_impact_wall": -24.7,
	"challenge_clear": -4.6,
	"challenge_fail": 1.8,
	"cover_break": -3.5,
	"debris_near": 5.6,
	"drop_platform_descend": 0.2,
	"enemy_bomber_beep": -0.3,
	"enemy_bomber_explode": -7.2,
	"enemy_death": -2.9,
	"enemy_drone_drop": -0.9,
	"enemy_drone_hover": -16.4,
	"enemy_grenade_throw": -5.3,
	"enemy_hurt": -5.2,
	"enemy_notice": 5.3,
	"enemy_patrol_fire": -8.6,
	"enemy_sniper_charge": 1.5,
	"enemy_sniper_fire": -8.4,
	"gate_unlock": -1.9,
	"hatch_open": 4.3,
	"heal_shard": 3.5,
	"hp_collect": -1.9,
	"lamp_break": -6.3,
	"levelup": -2.3,
	"lever_pull": -9.3,
	"light_clunk": 2.2,
	"near_dodge": 0.9,
	"plate_step_active": 1.4,
	"plate_step_inactive": -2.3,
	"player_dash": -13.3,
	"player_death": -6.8,
	"player_hurt": 0.5,
	"player_jump": -18.2,
	"player_land": 5.2,
	"player_step": 6.5,
	"power_cut": -2.7,
	"shell_fall": -20.2,
	"shutter": -0.2,
	"siren_flash": 3.2,
	"skill_active_use": 0.2,
	"skill_pick": -13.4,
	"spike_hit": 1.5,
	"stage_clear_chime": 3.3,
	"takedown": 0.3,
	"takedown_rush": -7.0,
	"terminal_typewrite": -12.1,
	"torch_click": -2.6,
	"train_near": 0.3,
	"train_pass": -6.6,
	"ui_cancel": 6.8,
	"ui_confirm": 12.7,
	"ui_focus": 23.7,
	"ui_pause_open": 9.8,
	"ui_slider_tick": -20.7,
	"veil_subtitle_in": -1.5,
	"water_rise": -0.6,
	"xp_collect": 12.0,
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
	"boss_self_destruct_alarm", "boss_death",
	# Pickups
	"xp_collect", "hp_collect", "levelup", "skill_pick", "skill_active_use",
	"heal_shard", "near_dodge",   # 회복 조각을 얻는 소리, 대시로 공격을 흘려보낸 소리. 직접 만든 wav(2026-12-23)
	# Environment
	"spike_hit", "lever_pull", "plate_step_inactive", "plate_step_active",
	"hatch_open", "drop_platform_descend", "gate_unlock",
	"siren_flash", "blackout_fade_in", "challenge_clear", "challenge_fail",
	# 화면 밖에서 다가오는 것들. 저격수가 겨누는 소리를 빌려 쓰던 것을 저마다의 소리로 나눴다. 직접 만든 wav(tools/sfx_make.py, 2026-12-24).
	"train_near", "train_pass", "beam_near",
	"debris_near", "shutter", "water_rise", "boss_sweep",
	"power_cut",   # 차단기가 떨어지고 변압기의 울림이 가라앉는 소리(tools/sfx_make.py)
	# 어두운 방. 등이 깨지는 소리, 손전등을 누르는 소리, 뛰어들어 치는 소리. 직접 만든 wav(tools/sfx_night.py, 2026-12-24).
	"lamp_break", "torch_click", "takedown_rush", "takedown",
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
var _tier: Dictionary = {}               # 소리의 이름 -> 층(0 이 가장 큰 층)
var _clock: float = 0.0                  # 게임이 켜진 뒤로 흐른 시간. 멈춘 화면에서도 흐른다
var _busy: Array = [[], []]              # 재생기마다 [끝날 때, 층, 시작한 때]. 앞의 것은 자리 없는 소리, 뒤의 것은 자리 있는 소리
var _crowd: Dictionary = {}              # 소리의 이름 -> [처음 난 때, 그 뒤로 겹친 수]
var _stack_at: float = -1.0              # 큰 두 층의 소리가 마지막으로 난 때와 그 뒤로 겹친 만큼(dB)
var _stack: float = 0.0
var _stack_low: bool = false             # 겹친 것이 모두 2층인가
var _dip: float = 0.0                    # 지금 음악이 물러나 있는 만큼(dB)
var _dip_to: float = 0.0
var _dip_left: float = 0.0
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
		add_child(p2)
		_players2d.append(p2)
	_slips.resize(POOL2D_SIZE)
	for k in 2:
		for i in [POOL_SIZE, POOL2D_SIZE][k]:
			_busy[k].append([0.0, 0, 0.0])
	for i in Tier.LAYERS.size():
		for id: String in Tier.LAYERS[i]:
			_tier[id] = i
	for id in KNOWN_SFX:
		_register_sfx(id)
	if not _old_asked():
		_day = (load("res://scripts/DaySound.gd") as GDScript).new()
		add_child(_day)

func _process(delta: float) -> void:
	_clock += delta
	if _left_pace > 0.0:          # 방이 지워지면 _left 는 null 과 같아지므로 그것으로 재지 않는다
		_sink(delta)
	if _dip_left <= 0.0 and _dip <= 0.0:
		return
	_dip_left -= delta
	_dip = move_toward(_dip, _dip_to, DIP_IN * delta) if _dip_left > 0.0 else move_toward(_dip, 0.0, DIP_OUT * delta)
	BgmPlayer.lean(-_dip)

# 요원이 문으로 나가면 방에서 나던 소리를 화면과 함께 줄인다. 요원은 이미 떠났는데 드론의 날개 소리만 검은 화면 위에 남아 있으면
# 거슬린다(2027-01-01 사용자). 다음 장면이 열리면 저절로 돌아온다. 발소리와 메뉴의 소리처럼 자리 없이 나는 것은 그대로 둔다.
const GONE_DB: float = -46.0             # 이만큼 줄면 내지 않는다
var _left: Variant = null                # 나가고 있는 방
var _left_db: float = 0.0
var _left_pace: float = 0.0              # 1초에 줄이는 만큼(dB)

func leave_room(room: Node, secs: float) -> void:
	_left = room
	_left_pace = maxf(_left_pace, -GONE_DB / maxf(secs, 0.05))

# 방에서 나는 소리에 더할 크기(dB). 이어지는 소리를 제 재생기로 내는 쪽(드론, CutSound)도 이것을 더한다.
func room_db() -> float:
	return _left_db

func _sink(delta: float) -> void:
	if not is_instance_valid(_left) or not (_left as Node).is_inside_tree():
		_left = null
		_left_db = 0.0
		_left_pace = 0.0
		return
	var was: float = _left_db
	_left_db = maxf(_left_db - _left_pace * delta, GONE_DB)
	for p in _players2d:
		if p.playing:
			p.volume_db += _left_db - was

# 그 소리의 층. 남의 소리를 빌려 쓰는 자리는 자리의 이름으로 찾는다. 적어 두지 않은 소리는 총과 같은 가운데 층으로 친다.
func tier_of(id: String, cue: String = "") -> int:
	return int(_tier.get(cue if str(DayCues.LIKE.get(cue, "")) == id else id, 2))

# 소리를 낼 재생기 하나를 고른다. 빈 것이 없으면 가장 덜 중요한 것, 그 가운데 가장 오래된 것을 빼앗는다. 차례대로만 돌리면 연발하는 총이 보스의 예고를 끊는다.
# 모두 더 중요한 소리를 내고 있으면 -1 이다.
func _seat(k: int, from: int, tier: int, secs: float) -> int:
	var rows: Array = _busy[k]
	var best: int = -1
	for j in rows.size():
		var i: int = (from + j) % rows.size()
		if float(rows[i][0]) <= _clock:
			best = i
			break
		if int(rows[i][1]) < tier:
			continue
		if best < 0 or int(rows[i][1]) > int(rows[best][1]) or (int(rows[i][1]) == int(rows[best][1]) and float(rows[i][2]) < float(rows[best][2])):
			best = i
	if best >= 0:
		rows[best] = [_clock + secs, tier, _clock]
	return best

# 거의 한꺼번에 나는 소리들 가운데 뒤의 것을 줄일 만큼(dB).
func _crowded(id: String, cue: String, tier: int) -> float:
	var key: String = id + ":" + cue
	var one: Array = _crowd.get(key, [-1.0, 0])
	if _clock - float(one[0]) <= CROWD_T and float(one[0]) >= 0.0:
		one[1] = int(one[1]) + 1
		return CROWD[mini(int(one[1]), CROWD.size() - 1)]
	_crowd[key] = [_clock, 0]
	if tier > 1 or cue in Tier.OFTEN:
		return 0.0
	if tier == 0 and _stack_low:             # 앞의 것이 덜 중요한 층이면 줄이지 않는다
		_stack_at = -1.0
	_stack_low = tier == 1 and (_stack_low or _clock - _stack_at > STACK_T or _stack_at < 0.0)
	_stack = maxf(_stack + STACK, STACK_MOST) if _clock - _stack_at <= STACK_T and _stack_at >= 0.0 else 0.0
	_stack_at = _clock
	return _stack

# 음악이 비켜 준다.
func _make_room(tier: int, cue: String) -> void:
	var deep: float = 0.0 if cue in Tier.OFTEN else Tier.DIP[tier]
	if deep <= 0.0 or GameState.sfx_volume <= 0.001:
		return
	_dip_to = maxf(deep, _dip_to if _dip_left > 0.0 else 0.0)
	_dip_left = DIP_HOLD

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
	var tier: int = tier_of(id, cue)
	var i: int = _seat(0, _next_idx, tier, one[0].get_length() / (pitch * float(one[2]))) if one[0] != null else -1
	if i >= 0:                               # 대신할 예전 소리가 없는 자리는 새 묶음을 받을 때까지 조용하다. 자막은 뜬다
		var player: AudioStreamPlayer = _players[i]
		_next_idx = (i + 1) % _players.size()
		player.stream = one[0]
		var preset_offset: float = float(VOLUME_OFFSETS.get(like[0], 0.0))
		player.volume_db = _target_db() + preset_offset + volume_offset_db + float(one[1]) + _crowded(id, cue, tier)
		# 같은 소스 재활용 시 변형용(<1 = 낮고 느리게. 2026-08-21 사용자 "낙석이 내 폭탄 소리").
		# 풀 재사용이라 매 재생 무조건 대입(이전 재생의 피치가 남지 않게).
		player.pitch_scale = pitch * float(one[2])
		player.play()
		_make_room(tier, cue)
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
	var tier: int = tier_of(id, cue)
	var i: int = _seat(1, _next_idx2d, tier, one[0].get_length() / (pitch * float(one[2]))) if one[0] != null and _left_db > GONE_DB else -1
	if i < 0:
		sfx_played.emit(id if cue == "" else cue)
		return 0
	var player: AudioStreamPlayer2D = _players2d[i]
	_slip += 1
	_slips[i] = _slip
	_next_idx2d = (i + 1) % _players2d.size()
	player.stream = one[0]
	player.attenuation = Tier.FADE[tier]
	player.global_position = world_pos
	var preset_offset: float = float(VOLUME_OFFSETS.get(like[0], 0.0))
	player.volume_db = _target_db() + BOTH_EARS + preset_offset + volume_offset_db + float(one[1]) + _crowded(id, cue, tier) + _left_db
	player.pitch_scale = pitch * float(one[2])   # 풀 재사용 · 매 재생 무조건 대입
	player.play()
	_make_room(tier, cue)
	emit_signal("sfx_played", id if cue == "" else cue)
	return _slip

# play_at 이 돌려준 번호의 소리를 멎게 한다. 겨누기나 호출처럼 도중에 깨질 수 있는 예고는 깨지는 순간 소리도 멎어야 한다. 남아 있으면 아직 오는 줄 안다.
# 그사이에 재생기를 다른 소리가 가져갔으면 아무 일도 없다.
func hush(slip: int) -> void:
	var i: int = _slips.find(slip) if slip > 0 else -1
	if i >= 0:
		_players2d[i].stop()
		_busy[1][i][0] = 0.0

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
			b.focus_entered.connect(_on_ui_button_focus)
			b.pressed.connect(_on_ui_button_pressed.bind(str(b.get_meta("ui_press", "ui_confirm"))))      # 잠긴 단추처럼 눌러도 넘어가지 않는 것은 소리를 따로 적어 둔다
			b.set_meta("ui_sfx_wired", true)
	for c in node.get_children():
		_wire_recursive(c)

func _on_ui_button_focus() -> void:
	play("ui_focus")

func _on_ui_button_pressed(id: String) -> void:
	play(id)
