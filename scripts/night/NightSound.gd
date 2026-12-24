class_name NightSound
extends Node

# 어두운 방 시험판의 소리(docs/design/dark_trial.md 의 소리 절). 시험판(Trial)이 살아 있는 동안만 있다.
# 본편의 소리는 하나도 건드리지 않는다. 사는 동안 BgmPlayer 는 곡을 맡기고 비켜서고(aside), SfxPlayer 는 소리를 넘긴다(tap).
#
#   바탕     방의 공기만 흐른다. 아무도 모르게 지나가면 이것이 이 방의 음악이다. 물방울과 쇠가 우는 소리가 드물게 난다
#   긴장 1   경비가 수상히 여긴다. 낮은 울림이 깔린다
#   긴장 2   찾으러 온다. 맥박이 더해진다. 들켰다가 숨은 뒤라면 곡이 벽 너머로 물러나 남는다
#   긴장 3   들켰다. 막의 곡이 첫 박부터 들어온다
#
# 층은 경비가 아는 것만 따른다. 가까이 있다고 커지면 VEIL 도 모르는 경비를 소리가 일러 주게 된다. 어디 있는지는 발소리의 좌우와
# 크기가 알려 준다. 들어올 때는 0.3초에 들어오고, 빠질 때는 4초에 걸쳐 빠진다. 쓰러졌다 일어나도 바탕은 끊기지 않는다.
#
#   ?try=dark&sound=old 나 EOY_SOUND=old 로 열면 이 모든 것이 없던 때의 소리로 들린다.
#   EOY_SOUND=new 는 Trial 없이 방만 여는 도구(tools/night_play.py, tools/night_mix.py)에서도 새 소리를 켠다.
#
# 파일은 tools/night_sound.py 가 짓는다. 웹에서는 pck 에 넣지 않고 index.html 옆 bgm/ 에서 시험판을 열 때 받는다.
# 계속 도는 다섯은 브라우저에 맡긴다(JS). 엔진이 틀면 처음에 전체를 풀어 그동안 화면이 멈춘다. 효과음은 엔진이 튼다.

static var live: NightSound = null

enum { AIR, LOW, PULSE, SONG, DIM }
const NAMES: Array[String] = ["air", "low", "pulse", "song", "dim"]
const OFF: float = -60.0              # 이만큼 작으면 끈 것이다
# 층마다 더하는 크기(dB). 앞의 넷은 긴장 0~3 이고, 뒤의 셋은 한 번 들킨 뒤에 돌아온 긴장 0~2 다
const MIX: Array = [
	[-1.0, OFF, OFF, OFF, OFF],
	[-1.5, -5.0, OFF, OFF, OFF],
	[-3.0, -3.0, -2.0, OFF, OFF],
	[-7.0, -6.0, -6.0, 0.0, OFF],
	[-1.0, OFF, OFF, OFF, OFF],
	[-2.0, -5.0, OFF, OFF, -7.0],
	[-4.0, -4.0, -3.0, OFF, -2.0],
]
const RISE: float = 190.0             # 층이 들어오는 빠르기(dB/초). 0.3초에 다 들어온다
const LEAVE: float = 5.0              # 빠지는 빠르기. 바탕에 묻힐 때까지 3~4초 걸린다. 묻힌 다음(HID)에는 빨리 끈다
const HID: float = -24.0
const SWAP: float = 42.0              # 곡이 벽 너머로 물러날 때
const FALLEN: float = 30.0            # 쓰러졌을 때
const COOL: float = 7.0               # 조용해지고 이만큼 지나면 들켰던 일을 잊는다
const DEAF: float = 9.0               # 총을 쏜 바로 뒤에는 바탕이 이만큼 물러난다. 귀가 먹먹한 동안 방이 더 조용하다
const DEAF_TIME: float = 2.4

const FAR: float = 760.0              # 경비의 발소리가 들리는 거리
const SIDE: float = 460.0             # 좌우로 이만큼 떨어지면 소리가 한쪽으로 다 치우친다(화면의 반)
const PAN: float = 2.9                # 치우치는 정도. 화면 끝에서 한쪽 귀가 다른 쪽보다 크게 두드러지되 한쪽이 비지는 않는다

const JS: String = """
(function () {
	if (window.eoyNight) { return; }
	var Ctx = window.AudioContext || window.webkitAudioContext;
	var names = ['air', 'low', 'pulse', 'song', 'dim'];
	var ctx = null, state = 0, turn = 0, lead = 0, lens = {}, bufs = {}, gains = {}, nodes = {};
	function wake() {
		if (ctx && state >= 0 && !document.hidden && ctx.state !== 'running') {
			var p = ctx.resume();
			if (p && p.catch) { p.catch(function () {}); }
		}
	}
	['pointerdown', 'touchend', 'mousedown', 'keydown'].forEach(function (e) { window.addEventListener(e, wake, true); });
	document.addEventListener('visibilitychange', wake);
	function bytes(id) {
		return fetch('bgm/night_' + id + '.mp3').then(function (r) {
			if (!r.ok) { throw new Error('HTTP ' + r.status); }
			return r.arrayBuffer();
		});
	}
	function decode(data) {
		return new Promise(function (ok, no) {
			var p = ctx.decodeAudioData(data, ok, no);
			if (p && p.catch) { p.catch(no); }
		});
	}
	function play(id, when, skip) {
		var s = ctx.createBufferSource(), old = nodes[id];
		s.buffer = bufs[id];
		s.loop = true;
		s.loopStart = lead / 2;
		s.loopEnd = lead / 2 + lens[id];
		s.connect(gains[id]);
		s.start(when, lead + skip);
		nodes[id] = s;
		if (old) { old.stop(when); }
	}
	function begin(ids, half) {
		var when = ctx.currentTime + 0.03;
		ids.forEach(function (id) { play(id, when, half && id !== 'pulse' ? lens[id] / 2 : 0); });
	}
	window.eoyNight = {
		open: function (front, list) {
			if (state === 1 || state === 2) { return; }
			var mine = ++turn;
			lead = front;
			list.split(',').forEach(function (w) { var a = w.split(':'); lens[a[0]] = parseFloat(a[1]); });
			state = 1;
			try {
				ctx = ctx || new Ctx();
				names.forEach(function (id) {
					gains[id] = ctx.createGain();
					gains[id].gain.value = 0;
					gains[id].connect(ctx.destination);
				});
			} catch (e) { state = -1; return; }
			var got = {}, all = names.map(function (id) { return bytes(id).then(decode).then(function (b) { got[id] = b; }); });
			all.push(bytes('fx').then(function (b) { got.fx = b; }));
			Promise.all(all).then(function () {
				if (mine !== turn) { return; }
				bufs = got;
				state = 2;
				begin(names, false);
				wake();
			}).catch(function (e) {
				if (mine !== turn) { return; }
				console.warn('[night] ' + e);
				state = -1;
			});
		},
		state: function () { return state; },
		fx: function () { return bufs.fx; },
		mix: function (a, b, c, d, e) {
			[a, b, c, d, e].forEach(function (v, i) { gains[names[i]].gain.setTargetAtTime(v, ctx.currentTime, 0.015); });
		},
		restart: function (half) { begin(['pulse', 'song', 'dim'], half); },
		close: function () {
			turn += 1;
			names.forEach(function (id) {
				if (!nodes[id]) { return; }
				gains[id].gain.setTargetAtTime(0, ctx.currentTime, 0.12);
				nodes[id].stop(ctx.currentTime + 0.9);
			});
			nodes = {};
			bufs = {};
			state = 0;
		}
	};
})();
"""

var level: int = 0                    # 지금의 긴장(0~3)
var hot: bool = false                 # 이 만남에서 한 번 들켰다
var _half: bool = false               # 다음에 들키면 곡의 둘째 여덟 마디부터 들어온다. 들킬 때마다 같은 마디가 되풀이되지 않게 번갈아 쓴다
var gains: Array[float] = [OFF, OFF, OFF, OFF, OFF]

var _js: JavaScriptObject = null
var _up: bool = false                 # 파일이 다 와서 소리가 나고 있다
var _loops: Array[AudioStreamPlayer] = []
var _pack: Dictionary = {}            # 이름 -> [[소리, 크기를 맞추는 dB] ...]
var _flat: Array[AudioStreamPlayer] = []      # 요원에게서 나는 소리와 멀리서 나는 소리
var _spots: Array[AudioStreamPlayer2D] = []   # 자리가 있는 소리
var _last: Dictionary = {}            # 이름 -> 방금 튼 것. 같은 것을 잇달아 틀지 않는다
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()   # 소리만 고르는 주사위. 게임의 주사위는 굴리지 않는다
var _duck: float = 0.0
var _deaf: float = 0.0
var _calm_t: float = 0.0
var _down_t: float = 0.0              # 쓰러지고 다시 서는 동안. 치우는 총알이 벽에 맞는 소리를 내지 않는다
var _hush_t: float = 0.0              # 소리 없이 쓰러뜨린 뒤. 몸이 살며시 눕는다
var _next: float = 5.0                # 다음 물방울이나 쇠 소리까지
var _walled: int = -9                 # 총알이 벽에 맞는 소리를 낸 프레임
var _ear: Vector2 = Vector2.ZERO
var _beat: int = 0                    # 요원의 어느 발이 땅에 있는가
var _settle: float = 0.0              # 뛰었다 내려선 바로 뒤. 내려서는 소리에 발소리가 겹치지 않게 한다
var _aloft: Dictionary = {}           # 경비 -> 발이 뜬 지 몇 초인가
var _shots: Array = []                # 날고 있는 경비의 총알 [총알, 앞 프레임의 자리]
var _lamps: Dictionary = {}           # 등 -> 우는 소리
var _warm: Array = []                 # 웹에서 미리 풀어 둘 소리. 한 프레임에 하나씩 푼다
var _sent: Array = []
var _mute: bool = AudioServer.get_driver_name() == "Dummy"       # 시험용 웹 빌드는 소리를 내지 않는다
var _log: bool = OS.get_environment("EOY_SOUND_LOG") != ""        # 층과 낸 소리를 적는다(tools/night_mix.py)

# ─── 여닫기 ───

static func wanted() -> bool:
	var raw: String = OS.get_environment("EOY_SOUND")
	if raw == "" and OS.has_feature("web"):
		raw = str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('sound') || ''", true))
	return raw != "old" and (Trial.live != null or raw == "new")

static func open(tree: SceneTree) -> void:
	if live != null or not wanted():
		return
	live = NightSound.new()
	if BgmPlayer._current_track != "":       # 방이 먼저 선 도구에서는 막의 곡이 이미 흐르고 있다
		BgmPlayer.asked = BgmPlayer._current_track
		BgmPlayer.stop()
	BgmPlayer.aside = true
	tree.root.add_child.call_deferred(live)

# 시험판에서 나갈 때 부른다. 소리는 짧게 잦아들고, 다음 화면은 제 곡을 튼다.
static func close() -> void:
	if live != null:
		live._leave()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dice.randomize()
	SfxPlayer.tap = _tap
	get_tree().node_added.connect(_on_node_added)
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_flat.append(p)
	for i in 18:
		var s := AudioStreamPlayer2D.new()
		s.bus = "Master"
		s.max_distance = 1.0e6                # 거리에 따른 크기는 여기서 스스로 정한다
		s.attenuation = 1.0
		s.panning_strength = PAN
		add_child(s)
		_spots.append(s)
	if ResourceLoader.exists(_path("fx")):
		for i in NAMES.size():
			var m := load(_path(NAMES[i])) as AudioStreamMP3
			m.loop = true
			m.loop_offset = NightCues.LEAD
			var p := AudioStreamPlayer.new()
			p.bus = "Master"
			p.stream = m
			p.volume_db = -80.0
			add_child(p)
			_loops.append(p)
		_cut((load(_path("fx")) as AudioStreamMP3).data)
		_play_loops(0)
		_up = true
	elif OS.has_feature("web"):
		JavaScriptBridge.eval(JS, true)
		_js = JavaScriptBridge.get_interface("eoyNight")
		var list: PackedStringArray = []
		for n in NAMES:
			list.append("%s:%.6f" % [n, float(NightCues.LOOPS[n])])
		_js.open(NightCues.LEAD, ",".join(list))
	else:
		_give_up()

func _exit_tree() -> void:
	if live == self:
		_let_go()

func _let_go() -> void:
	live = null
	BgmPlayer.aside = false
	SfxPlayer.tap = Callable()

func _leave() -> void:
	if live != self:
		return
	_let_go()
	set_process(false)
	if get_tree() == null:
		queue_free()
		return
	get_tree().node_added.disconnect(_on_node_added)
	if _js != null:
		_js.close()
	var tw: Tween = create_tween().set_parallel()
	tw.tween_interval(0.5)
	for p in _loops:
		tw.tween_property(p, "volume_db", -60.0, 0.45)
	for l in _lamps:
		(_lamps[l] as AudioStreamPlayer2D).queue_free()
	_lamps.clear()
	tw.chain().tween_callback(queue_free)

# 파일을 받지 못했다. 예전 소리로 돌아간다.
func _give_up() -> void:
	var asked: String = BgmPlayer.asked
	_let_go()
	if asked != "":
		BgmPlayer.play(asked)
	queue_free()

static func _path(id: String) -> String:
	return str(BgmPlayer.TRACKS["night_" + id])

# 한 파일에 이어 붙인 효과음을 표대로 자른다.
func _cut(all: PackedByteArray) -> void:
	for id: String in NightCues.PACK:
		var takes: Array = []
		for c: Array in NightCues.PACK[id]:
			var m := AudioStreamMP3.new()
			m.data = all.slice(int(c[0]), int(c[0]) + int(c[1]))
			takes.append([m, float(c[2])])
			if _js != null:
				_warm.append(m)
		_pack[id] = takes
	var b: Array = NightCues.BUZZ
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = int(b[2])
	w.data = all.slice(int(b[0]), int(b[0]) + int(b[1]))
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = int(b[1]) / 2
	_pack["buzz"] = [[w, 0.0]]

# from 번째 층부터 첫 박에서 함께 시작한다. half 면 곡과 벽 너머의 곡은 둘째 여덟 마디부터 흐른다.
# 섞는 스레드를 잠깐 세워야 한 표본도 어긋나지 않는다.
func _play_loops(from: int, half: bool = false) -> void:
	AudioServer.lock()
	for i in range(from, _loops.size()):
		_loops[i].play(NightCues.LEAD + (float(NightCues.LOOPS[NAMES[i]]) * 0.5 if half and i != PULSE else 0.0))
	AudioServer.unlock()

# ─── 층 ───

func _process(delta: float) -> void:
	delta = minf(delta / maxf(Engine.time_scale, 0.01), 0.1)       # 쓰러질 때 느려지는 시간과 상관없이 흐른다
	if not _up:
		var at: int = int(_js.state()) if _js != null else -1
		if at < 0:
			_give_up()
		elif at == 2:
			_cut(JavaScriptBridge.js_buffer_to_packed_byte_array(_js.fx()))
			_up = true
		return
	if _js != null and not _warm.is_empty():
		AudioServer.register_stream_as_sample(_warm.pop_back())     # 처음 쏘는 순간에 풀면 화면이 멈칫한다
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		_ear = p.global_position
	_layers(delta)
	_feet(p, delta)
	_murmur(delta)
	_buzz_lamps()
	_whizz()
	_hush_t = maxf(_hush_t - delta, 0.0)
	_down_t = maxf(_down_t - delta, 0.0)

# 지금 서 있는 어두운 방. 없으면 null 이다.
static func _room() -> StageNight:
	return NightRules.stage if NightRules.on and is_instance_valid(NightRules.stage) else null

# 지금 방의 긴장. 경비들이 아는 것 가운데 가장 높은 것이다.
func _tension() -> int:
	var st: StageNight = _room()
	if st == null or (Trial.live != null and Trial.live.reading()):
		return 0
	if st._falling:
		_down_t = 0.5
		return 0
	var top: int = 0
	for e in st.living():
		if e.senses.engaged():
			return 3
		if e.senses.seeking():
			top = maxi(top, 2 if e.senses.seek_t >= NightRules.WONDER else 1)
		elif e.senses.noticing():
			top = maxi(top, 1)
	return top

func _layers(delta: float) -> void:
	var was: int = level
	level = _tension()
	if level == 3:
		if was != 3 and gains[SONG] <= OFF and gains[DIM] <= OFF:
			if _js != null:
				_js.restart(_half)
			else:
				_play_loops(PULSE, _half)          # 들킨 순간이 곡의 첫 박이 된다
			_half = not _half
		hot = true
	_calm_t = 0.0 if level > 0 else _calm_t + delta
	if _calm_t > COOL or _down_t > 0.0:
		hot = false
	var row: Array = MIX[4 + level if hot and level < 3 else level]
	for i in gains.size():
		gains[i] = move_toward(gains[i], float(row[i]), _speed(i, float(row[i])) * delta)
	if _log and (level != was or Engine.get_process_frames() % 6 == 0):
		print("[소리] %d %d %d %.1f %.1f %.1f %.1f %.1f" % [Engine.get_process_frames(), level, int(hot), gains[0], gains[1], gains[2], gains[3], gains[4]])
	_deaf = move_toward(_deaf, 0.0, delta / DEAF_TIME)
	_duck = move_toward(_duck, BgmPlayer.DUCKED_OFFSET_DB if BgmPlayer._ducked else 0.0, delta * 30.0)
	var vol: float = clampf(GameState.bgm_volume, 0.0, 1.0)
	var base: float = BgmPlayer.BASE_DB + linear_to_db(maxf(vol, 0.0001)) + _duck
	var out: Array = []
	for i in gains.size():
		var g: float = gains[i] - (DEAF * _deaf if i == AIR else 0.0)
		out.append(0.0 if gains[i] <= OFF or vol <= 0.001 else db_to_linear(base + g))
	if _js == null:
		for i in _loops.size():
			_loops[i].volume_db = linear_to_db(maxf(float(out[i]), 0.0001))
	elif out != _sent:
		_sent = out
		if not _mute:
			_js.mix(out[0], out[1], out[2], out[3], out[4])

# i 번째 층이 to 로 옮겨 가는 빠르기(dB/초)
func _speed(i: int, to: float) -> float:
	if to > gains[i]:
		if i != AIR:
			return RISE
		return 30.0 if gains[i] < -12.0 else 5.0      # 바탕은 처음에만 빨리 차오르고, 물러났다가는 천천히 돌아온다
	if _down_t > 0.0:
		return FALLEN
	if i == AIR or gains[i] < HID:
		return 24.0
	return SWAP if i == SONG and level > 0 else LEAVE

# ─── 방이 내는 소리 ───

# 물방울과 쇠가 우는 소리. 드물고 고르지 않게 난다. 누가 찾고 있을 때는 나지 않는다. 그때 들리는 소리는 모두 사람의 것이어야 한다.
func _murmur(delta: float) -> void:
	if level > 0 or _down_t > 0.0:
		_next = maxf(_next, 5.0)
		return
	_next -= delta
	if _next > 0.0:
		return
	_next = _dice.randf_range(4.5, 15.0)
	var roll: float = _dice.randf()
	var id: String = "drip" if roll < 0.62 else ("groan" if roll < 0.84 else "knock")
	var side: float = _dice.randf_range(0.35, 1.0) * (1.0 if _dice.randf() < 0.5 else -1.0)
	_cue(id, _dice.randf_range(-6.0, 0.0), _ear + Vector2(side * SIDE, 0.0), _dice.randf_range(0.90, 1.10))

# 켜진 등은 가까이 가면 우웅거린다. 깨지면 그 소리도 끊긴다.
func _buzz_lamps() -> void:
	var st: StageNight = _room()
	var hung: Array = st.lamps if st != null else []
	for l in _lamps.keys():
		if not is_instance_valid(l) or not hung.has(l):
			(_lamps[l] as AudioStreamPlayer2D).queue_free()
			_lamps.erase(l)
	for l: NightLamp in hung:
		if not _lamps.has(l):
			var s := AudioStreamPlayer2D.new()
			s.bus = "Master"
			s.max_distance = 1.0e6
			s.panning_strength = PAN
			s.stream = (_pack["buzz"][0] as Array)[0]
			s.volume_db = -80.0
			add_child(s)
			s.play()
			_lamps[l] = s
		var p: AudioStreamPlayer2D = _lamps[l]
		var gap: float = absf(l.global_position.x - _ear.x)
		p.global_position = _beside(l.global_position)
		p.volume_db = SfxPlayer._target_db() + _duck + NightCues.BUZZ[3] - 30.0 * smoothstep(40.0, 420.0, gap) if l.lit and gap < 420.0 else -80.0

# ─── 효과음 ───

# SfxPlayer 가 소리를 내기 전에 묻는다. 참을 돌려주면 여기서 이미 낸 것이다. 자막은 SfxPlayer 가 예전 이름 그대로 띄운다.
# at 이 INF 면 자리가 없는 소리, 곧 요원의 소리다.
func _tap(id: String, at: Vector2, cue: String) -> bool:
	if not _up or _room() == null:
		return false
	match id:
		"player_step":
			if cue == "guard_step":
				_guard_step(at)             # 요원의 것은 _feet 가 낸다
		"player_land":
			_cue("land")
			_settle = 0.12
			if _on_stairs():
				_cue("tread", -1.0)
			elif _on_box(_ear):
				_cue("box", -7.0, Vector2.INF, 0.72)
		"player_jump":
			_cue("jump")
		"player_dash":
			_cue("dash")
		"bullet_fire":
			_cue("shot")
			_deaf = 1.0
		"hush_shot":
			_hush_t = 1.4
			_cue("hush")
			_cue("body", -9.0)
		"enemy_patrol_fire":
			_cue("gshot", _fade(at, 90.0, 640.0, 9.0), at)
			_cue("gtail", _fade(at, 220.0, 1000.0, 5.0), at)
			_deaf = maxf(_deaf, 0.8)
		"bullet_impact_enemy":
			pass                            # 뚫었는지 막혔는지는 바로 뒤에 오는 아래 둘이 안다
		"enemy_hurt":
			_cue("vest", _fade(at, 80.0, 640.0, 9.0), at)
		"enemy_death":
			_cue("body", _fade(at, 80.0, 640.0, 9.0), at)
		"body_fall":
			_cue("fall", _fade(at, 80.0, 640.0, 12.0) - (6.0 if _hush_t > 0.0 else 0.0), at)
		"bullet_impact_wall":
			_wall(at)
		"lamp_break":
			_cue("lamp", _fade(at, 120.0, 900.0, 10.0), at)
		"enemy_notice":
			_cue("notice", _fade(at, 200.0, 800.0, 4.0), at)
		"bestiary_first_seen":
			_cue("tear", _fade(at, 200.0, 800.0, 6.0), at)        # 거짓 윤곽이 찢긴다(StageNight._tear)
		"gate_unlock":
			_cue("gate")
		"player_hurt":
			_cue("hurt")
			_deaf = 1.0
		"player_death":
			_cue("down")
			_deaf = 1.0
		_:
			return false
	return true

# 소리 하나를 튼다. at 이 INF 면 한가운데에서 난다.
func _cue(id: String, gain: float = 0.0, at: Vector2 = Vector2.INF, pitch: float = 1.0) -> void:
	var takes: Array = _pack.get(id, [])
	if takes.is_empty():
		return
	var pick: int = _dice.randi() % takes.size()
	if takes.size() > 1 and pick == int(_last.get(id, -1)):
		pick = (pick + 1) % takes.size()
	_last[id] = pick
	var one: Array = takes[pick]
	if _log:
		print("[낸 소리] %d %s %.1f %d" % [Engine.get_process_frames(), id, gain, 0 if at == Vector2.INF else int(at.x - _ear.x)])
	var vol: float = SfxPlayer._target_db() + float(one[1]) + gain
	if at == Vector2.INF:
		var p := _free(_flat) as AudioStreamPlayer
		p.stream = one[0]
		p.volume_db = vol
		p.pitch_scale = pitch * _dice.randf_range(0.97, 1.03)
		p.play()
	else:
		var s := _free(_spots) as AudioStreamPlayer2D
		s.stream = one[0]
		s.volume_db = vol + 6.0             # 자리가 있는 소리는 한가운데에서 두 귀에 반씩 나뉜다
		s.pitch_scale = pitch * _dice.randf_range(0.97, 1.03)
		s.global_position = _beside(at)
		s.play()

# 쉬고 있는 것을 고른다. 없으면 맨 앞, 곧 가장 오래된 것을 쓴다.
func _free(pool: Array) -> Node:
	for i in pool.size():
		if not pool[i].playing:
			pool.append(pool.pop_at(i))
			return pool[-1]
	pool.append(pool.pop_front())
	return pool[-1]

# 소리를 놓을 자리. 좌우만 남기고 화면의 반 너머는 그 끝에 둔다.
func _beside(at: Vector2) -> Vector2:
	return _ear + Vector2(clampf(at.x - _ear.x, -SIDE, SIDE), 0.0)

# 귀까지의 거리. 층이 다르면 바닥이 가로막는 만큼 더 멀게 친다.
func _reach(at: Vector2) -> float:
	return at.distance_to(_ear) + (130.0 if absf(at.y - _ear.y) > 90.0 else 0.0)

# near 까지는 그대로 들리고 far 에서 drop dB 만큼 작아진다.
func _fade(at: Vector2, near: float, far: float, drop: float) -> float:
	return -drop * smoothstep(near, far, _reach(at))

func _on_stairs() -> bool:
	var p := get_tree().get_first_node_in_group("player") as Player
	return p != null and p.stairs.on != null

# 요원의 발소리와, 상자를 넘어온 경비의 발이 땅에 닿는 소리.
# 요원의 발소리는 그림의 발이 땅을 딛는 순간에 난다. 본편은 0.32초마다 내는데, 조용한 방에서는 발과 소리가 어긋나는 것이 드러난다.
func _feet(p: Player, delta: float) -> void:
	var st: StageNight = _room()
	if st == null or _down_t > 0.0:
		return
	_settle -= delta
	var rig: HumanRig = p.visual as HumanRig if p != null else null
	if rig != null:
		var beat: int = int(rig.phase * 2.0)
		if beat != _beat and _settle <= 0.0 and p.is_on_floor() and absf(p.velocity.x) > 30.0:
			_agent_step(p)
		_beat = beat
	for e in st.living():
		if not e.is_on_floor():
			_aloft[e] = float(_aloft.get(e, 0.0)) + delta
		elif _aloft.has(e):
			if float(_aloft[e]) > 0.15:
				_guard_step(e.global_position, 2.0)
				if _on_box(e.global_position):
					_cue("box", _fade(e.global_position, 60.0, 640.0, 14.0) - 7.0, e.global_position, 0.72)
			_aloft.erase(e)

# 뛰면 크고 천천히 가면 작다. 쇠 계단은 콘크리트보다 조금 크게 울린다.
func _agent_step(p: Player) -> void:
	var metal: bool = p.stairs.on != null
	var fast: float = absf(p.velocity.x) / (Flight.PACE if metal else 1.0)
	var pace: float = -15.0 * (1.0 - clampf((fast - 50.0) / 190.0, 0.0, 1.0))
	if metal:
		_cue("tread", pace - 2.0, Vector2.INF, 1.05)
	else:
		_cue("step", pace)

# 운반 상자의 위에 서 있는가.
func _on_box(at: Vector2) -> bool:
	var host: Stage = _room().host
	for h: Dictionary in host._map_data.get("hurdles", []):
		if absf(at.x - float(h["x"])) < float(h["w"]) * 0.5 + 16.0 and absf(at.y - (host.GROUND_Y - float(h["h"]))) < 10.0:
			return true
	return false

func far_step(e: Enemy) -> void:
	if _up:
		_guard_step(e.global_position)

# 경비의 발소리. 가까우면 군화가 또렷하고, 멀어지면 높은 소리부터 사라지고 방의 울림이 남는다. 두 판을 거리로 엇바꾸되
# 힘의 합이 고르게 섞는다. 그러지 않으면 가운데에서 한 번 작아져, 다가오는 사람이 물러나는 것처럼 들린다.
func _guard_step(at: Vector2, more: float = 0.0) -> void:
	var metal: bool = false
	var haste: float = 0.0
	var st: StageNight = _room()
	for e in st.living():
		if e.global_position.distance_squared_to(at) < 4.0:
			metal = e.stairs.on != null
			haste = more + (2.0 if absf(e.velocity.x) > NightRules.WALK + 15.0 else 0.0)
	var far: float = _reach(at)
	if far > FAR:
		return
	var near: float = 1.0 - smoothstep(120.0, 440.0, far)
	if near > 0.03:
		_cue("tread" if metal else "gstep", linear_to_db(sqrt(near)) + haste + (2.0 if metal else 0.0), at, 0.9 if metal else 1.0)
	if near < 0.97:
		_cue("tfar" if metal else "gfar", linear_to_db(sqrt(1.0 - near)) + haste - 10.0 * smoothstep(300.0, FAR, far), at, 0.9 if metal else 1.0)

# 총알이 벽이나 상자에 박혔다.
func _wall(at: Vector2) -> void:
	_walled = Engine.get_process_frames()
	var steel: bool = false
	var st: StageNight = _room()
	if at.y > st.host.GROUND_Y - 80.0:
		for h: Dictionary in st.host._map_data.get("hurdles", []):
			steel = steel or absf(at.x - float(h["x"])) < float(h["w"]) * 0.5 + 12.0
	_cue("box" if steel else "wall", _fade(at, 60.0, 700.0, 12.0), at)

# 본편은 총알이 바닥과 방 끝의 벽에 맞을 때, 그리고 경비의 총알이 어디에 맞든 소리를 내지 않는다. 조용한 방에서는 그 빈자리가 드러난다.
func _on_node_added(n: Node) -> void:
	if n is EnemyBullet or n is Bullet:
		n.tree_exiting.connect(_gone.bind(n))
		if n is EnemyBullet:
			_shots.append([n, Vector2.INF])

func _gone(n: Node2D) -> void:
	if not _up or _room() == null or _down_t > 0.0 or not n.is_queued_for_deletion() or float(n.get("lifetime")) <= 0.0:
		return
	if Engine.get_process_frames() - _walled <= 1:
		return
	if n is Bullet and not (n as Bullet).hit_enemies.is_empty():
		return
	if n is EnemyBullet and n.global_position.distance_to(_ear + Vector2(0.0, -28.0)) < 46.0:
		return                               # 요원이 맞았다
	_wall(n.global_position)

# 경비의 총알이 요원의 곁을 스치고 지나갔다.
func _whizz() -> void:
	var head: Vector2 = _ear + Vector2(0.0, -34.0)
	for i in range(_shots.size() - 1, -1, -1):
		var one: Array = _shots[i]
		if not is_instance_valid(one[0]) or (one[0] as Node).is_queued_for_deletion():
			_shots.remove_at(i)
			continue
		var now: Vector2 = (one[0] as Node2D).global_position
		var was: Vector2 = one[1]
		one[1] = now
		if was == Vector2.INF or signf(was.x - head.x) == signf(now.x - head.x):
			continue
		if Geometry2D.get_closest_point_to_segment(head, was, now).distance_to(head) < 90.0:
			_cue("whiz", 0.0, now)
