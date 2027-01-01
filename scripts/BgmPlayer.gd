extends Node

# 단일 BGM 재생기. autoload · scene 전환에도 살아남는다.
# 두 개의 AudioStreamPlayer로 crossfade. 트랙별 키:
#   main_theme    : Glass Protocol · 타이틀/튜토리얼/크레딧 (느린 BPM, 메인 테마)
#   early         : Cold Gear      · 외곽/외벽 초중반 맵 (BPM ↑)
#   mid_late      : Cold Wire      · 중후반 맵 (BPM ↑↑)
#   boss          : Chrome Grit    · 마지막 보스전(열네 번째 스테이지). lab 보스전은 confront 를 쓴다
#   pursuit       : Broken Wire    · 막4 추적(라이벌 영역, 쫓기는 결. 2026-08-10)과 막5 의 봉쇄 게이트
#   confront      : Violet Signal  · 막3 lab 보스전 + 막5 대면(0~25s 빌드업 = 보스 인트로 컷씬 구간)
#   hidden        : Gravity Static · ??? 방
#
# Suno로 생성된 트랙 시리즈 · 진행할수록 BPM이 빨라지고, 막4/5(라이벌 영역)는 같은 산업 전자 톤에
# 디튠·정전기 이질감을 섞은 변절 파트(act4_bgm_plan.md). 선곡: 막1~3=라우트 매핑, 막4+=막(ACTS.bgm) 기반.

const TRACKS: Dictionary = {
	"main_theme":    "res://assets/bgm/Glass Protocol.mp3",
	"early":         "res://assets/bgm/Cold Gear.mp3",
	"mid_late":      "res://assets/bgm/Cold Wire.mp3",
	"boss":          "res://assets/bgm/Chrome Grit.mp3",
	"pursuit":       "res://assets/bgm/Broken Wire.mp3",
	"confront":      "res://assets/bgm/Violet Signal.mp3",
	"hidden":        "res://assets/bgm/Gravity Static.mp3",
	"ending_a":      "res://assets/bgm/Ending A.mp3",
	"ending_b":      "res://assets/bgm/Ending B.mp3",
	"ending_c":      "res://assets/bgm/Ending C.mp3",
	"ending_d":      "res://assets/bgm/Ending D.mp3",
	# 어두운 방의 소리(tools/night_sound.py). NightSound 가 튼다. 여기 적어 두면 웹에서는 pck 에서 빠지고 bgm/ 에 놓인다(tools/web_files.py).
	"night_air":     "res://assets/bgm/night/air.mp3",
	"night_low":     "res://assets/bgm/night/low.mp3",
	"night_pulse":   "res://assets/bgm/night/pulse.mp3",
	"night_song":    "res://assets/bgm/night/song.mp3",
	"night_dim":     "res://assets/bgm/night/dim.mp3",
	"night_fx":      "res://assets/bgm/night/fx.mp3",
	# 밝은 방의 효과음(tools/sfx_day.py). DaySound 가 게임이 켜진 뒤에 받는다.
	"day_fx":        "res://assets/bgm/day/fx.mp3",
	"day_line":      "res://assets/bgm/day/line.mp3",        # 케이블을 끊고 VEIL 이 잇는 소리. 지하철 시험판과 최종 보스전이 시작될 때 받는다
	"day_cut":       "res://assets/bgm/day/cut.mp3",         # 지하철 시험판에서만 나는 소리(열차, 셔터, 역)
	"day_thread":    "res://assets/bgm/day/thread.mp3",      # 최종 보스전에서만 나는 소리. 그 싸움이 시작될 때 받는다
	"day_arms":      "res://assets/bgm/day/arms.mp3",        # 적의 총을 주워 쓰는 소리. 시험 방이 열릴 때 받는다
}

# 루프 복귀 지점(초) · confront는 0~25s가 조용한 빌드업(보스 인트로 전용)이라, 곡이 끝나고
# 반복될 때 빌드업으로 돌아가면 전투 중 김이 빠진다 → 비트 시작 지점으로 복귀.
const LOOP_OFFSETS: Dictionary = {
	"confront": 25.0,
}

# 웹에서는 곡을 쓸 때 하나씩 받는다(WebMusic). 한 곡이 시작되면 이어서 쓸 곡을 미리 받아 둔다.
const WARM_NEXT: Dictionary = {
	"main_theme": "early", "early": "mid_late", "mid_late": "confront", "confront": "pursuit", "pursuit": "boss",
}

const FADE_IN: float = 1.2
const FADE_OUT: float = 0.9
const BASE_DB: float = -8.0     # 1.0 master에서 적당히 들리도록
const SILENT_DB: float = -80.0
# 사망 화면 등에서 BGM을 dB 감쇠로 먹먹하게 · 트랙 전환 없이 즉시 ducking.
const DUCKED_OFFSET_DB: float = -12.0
const DUCK_FADE: float = 0.4

var _players: Array[Node] = []          # AudioStreamPlayer 둘. 곡을 밖에 둔 웹 빌드에서는 WebMusic 둘
var _web: bool = false
var _waiting: String = ""               # 웹에서 아직 받는 중인 곡
var _wait_t: float = 0.0
var _active_idx: int = 0
var _current_track: String = ""
var _tween_in: Tween = null
var _tween_out: Tween = null
var _ducked: bool = false
var _tween_duck: Tween = null
# 현재 트랙에 누적되는 추가 감쇠 dB (양수 = 감쇠 안 함, 음수 = 더 작게).
# 맵 진행률 따라 BGM 페이드아웃 같은 점진 효과에 사용. 트랙이 바뀌면 0으로 리셋.
var _extra_db: float = 0.0
# 어두운 방에서 NightSound 가 곡까지 맡는 동안 참이다. 그동안 부른 곡은 틀지 않고 이름만 적어 둔다. 밝은 방에서는 늘 거짓이다.
var aside: bool = false
var asked: String = ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	_web = WebMusic.open(TRACKS["main_theme"])
	WebMusic.fetch("main_theme")           # 첫 화면이 뜨기 전부터 받는다. 웹이 아니면 아무 일도 없다
	for i in 2:
		var p: Node = null
		if _web:
			p = WebMusic.new(i)
		else:
			p = AudioStreamPlayer.new()
			p.bus = "Master"
		p.volume_db = SILENT_DB
		add_child(p)
		_players.append(p)

# 웹에서 곡을 다 받으면 그때 넘어간다. 그동안은 앞 곡이 이어진다.
func _process(delta: float) -> void:
	_wait_t += delta
	if WebMusic.has(_waiting):
		play(_waiting)
	else:
		WebMusic.fetch(_waiting)

# 트랙 전환. 같은 트랙이면 재시작하지 않음 (장면 전환 시 끊기지 않게).
func play(track_id: String) -> void:
	if aside:
		asked = track_id
		return
	if track_id == _current_track and _players[_active_idx].playing:
		_waiting = ""   # 받던 곡을 남겨 두면, 다 받는 순간 그 곡을 부르지 않은 화면에서 흐른다
		set_process(false)
		return
	if not TRACKS.has(track_id):
		stop()
		return
	if _web and not WebMusic.has(track_id):
		if _waiting != track_id:
			_waiting = track_id
			_wait_t = 0.0
			WebMusic.fetch(track_id)
			set_process(true)
		return
	# 앞머리가 연출에 맞춰진 곡(보스 등장)은 받느라 늦은 만큼 건너뛰고 시작한다.
	var late: float = _wait_t if _waiting == track_id and LOOP_OFFSETS.has(track_id) else 0.0
	_waiting = ""
	set_process(false)
	# 트랙이 바뀌면 누적 감쇠 리셋 · 다음 트랙(엔딩 등)이 silent에서 시작하지 않도록.
	_extra_db = 0.0
	var stream: AudioStream = null
	if not _web:
		stream = load(TRACKS[track_id]) as AudioStream
		if stream == null:
			return
	# MP3는 명시적으로 loop=true 지정해야 자동 반복. 트랙별 루프 복귀 지점(LOOP_OFFSETS) 반영.
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
		(stream as AudioStreamMP3).loop_offset = float(LOOP_OFFSETS.get(track_id, 0.0))
	_current_track = track_id
	var next_idx: int = (_active_idx + 1) % 2
	var prev: Node = _players[_active_idx]
	var next: Node = _players[next_idx]
	if _tween_in != null and _tween_in.is_valid():
		_tween_in.kill()
	if _tween_out != null and _tween_out.is_valid():
		_tween_out.kill()
	next.volume_db = SILENT_DB
	if _web:
		(next as WebMusic).play_track(track_id, float(LOOP_OFFSETS.get(track_id, 0.0)), late)
		WebMusic.fetch(str(WARM_NEXT.get(track_id, "")))
	else:
		(next as AudioStreamPlayer).stream = stream
		(next as AudioStreamPlayer).play()
	_tween_in = create_tween()
	_tween_in.tween_property(next, "volume_db", _target_db(), FADE_IN)
	if prev.playing:
		_tween_out = create_tween()
		_tween_out.tween_property(prev, "volume_db", SILENT_DB, FADE_OUT)
		_tween_out.tween_callback(Callable(prev, "stop"))
	_active_idx = next_idx

# 현재 트랙의 재생 위치 이동/조회 · 보스 인트로 스킵·재도전 시 빌드업(0~25s) 건너뛰기용.
func seek_current(sec: float) -> void:
	if _waiting != "":
		_wait_t = sec
		return
	if _current_track == "" or _active_idx >= _players.size():
		return
	var p: Node = _players[_active_idx]
	if p.playing:
		p.seek(sec)

func get_current_position() -> float:
	if _waiting != "":
		return _wait_t
	if _current_track == "" or _active_idx >= _players.size():
		return 0.0
	var p: Node = _players[_active_idx]
	return float(p.get_playback_position()) if p.playing else 0.0

func stop() -> void:
	_waiting = ""
	set_process(false)
	_current_track = ""
	if _tween_in != null and _tween_in.is_valid():
		_tween_in.kill()
	if _tween_out != null and _tween_out.is_valid():
		_tween_out.kill()
	for p in _players:
		if p.playing:
			var tw := create_tween()
			tw.tween_property(p, "volume_db", SILENT_DB, FADE_OUT)
			tw.tween_callback(Callable(p, "stop"))

# 마스터 볼륨 슬라이더 변경 시 호출 · 현재 재생 중인 트랙 dB만 즉시 갱신.
func refresh_volume() -> void:
	if _current_track == "":
		return
	if _active_idx >= _players.size():
		return
	var active: Node = _players[_active_idx]
	# 페이드인 진행 중이면 tween을 죽이고 곧장 목표 dB로.
	if _tween_in != null and _tween_in.is_valid():
		_tween_in.kill()
	active.volume_db = _target_db()

func _target_db() -> float:
	var v: float = clampf(GameState.bgm_volume, 0.0, 1.0)
	if v <= 0.001:
		return SILENT_DB
	# linear → dB. 0.5 master ≈ -6dB on top of BASE_DB. ducked일 때 추가 감쇠.
	var base: float = BASE_DB + linear_to_db(v)
	if _ducked:
		base += DUCKED_OFFSET_DB
	base += _extra_db
	return base

# 점진 감쇠 · 매 프레임 호출 가능. 맵 끝 가까워질수록 BGM 페이드아웃 같은 효과에.
# db_offset = 0 이면 감쇠 없음. -60 정도면 거의 무음.
# 즉시 active player의 volume_db 반영 · 트윈 없이 매끄러운 슬라이드는 호출자가 매 프레임 누적.
func set_extra_attenuation_db(db_offset: float) -> void:
	if is_equal_approx(_extra_db, db_offset):
		return
	_extra_db = db_offset
	if _current_track == "" or _active_idx >= _players.size():
		return
	# 진행 중인 fade-in 트윈은 죽이고 즉시 새 dB로. (지속 호출 시 자연스럽게 슬라이드됨)
	if _tween_in != null and _tween_in.is_valid():
		_tween_in.kill()
	_players[_active_idx].volume_db = _target_db()

# 큰 효과음이 나는 동안 음악이 잠깐 비켜 준다. SfxPlayer 가 물러난 만큼(음수 dB)을 프레임마다 준다. 0 이면 제자리다.
# 곡이 바뀌거나 먹먹해지는 중에는 그 트윈이 음량을 쥐고 있으므로 건드리지 않는다.
func lean(db: float) -> void:
	if aside or _current_track == "" or _active_idx >= _players.size():
		return
	for tw: Tween in [_tween_in, _tween_duck]:
		if tw != null and tw.is_valid() and tw.is_running():
			return
	_players[_active_idx].volume_db = _target_db() + db

# 사망 같은 임시 상황에서 BGM을 살짝 죽임. 트랙 전환은 안 하고 dB만 천천히 깎음.
# 다시 stage로 복귀할 때 set_ducked(false)로 원복.
func set_ducked(value: bool) -> void:
	if _ducked == value:
		return
	_ducked = value
	if _current_track == "":
		return
	if _active_idx >= _players.size():
		return
	var active: Node = _players[_active_idx]
	if _tween_duck != null and _tween_duck.is_valid():
		_tween_duck.kill()
	# 곡이 막 바뀌어 커지는 중이면 그 트윈도 끊는다. 둘이 함께 돌면 늦게 끝나는 쪽의 음량으로 남는다.
	if _tween_in != null and _tween_in.is_valid():
		_tween_in.kill()
	_tween_duck = create_tween()
	_tween_duck.tween_property(active, "volume_db", _target_db(), DUCK_FADE)
