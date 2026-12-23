class_name WebMusic
extends Node

# 웹에서 배경음악 한 줄을 브라우저의 <audio> 로 튼다. BgmPlayer 가 AudioStreamPlayer 자리에 끼워 쓴다.
#
# 엔진에 맡기면 곡을 처음 틀 때 전체를 한 번에 풀어 그동안 화면이 멈추고(PC 에서 0.5초, 폰은 그 몇 배),
# 5분짜리 한 곡이 메모리를 180MB 쯤 쓴다. 브라우저의 <audio> 는 조금씩 풀어 쓰므로 둘 다 없다.
# 곡은 pck 에 넣지 않고 index.html 옆 bgm/ 폴더에 둔다(tools/web_files.py 가 복사한다). 첫 로딩에서 60MB 가 빠지고,
# 곡은 쓸 때 하나씩 받는다. 받는 동안은 앞 곡이 이어진다.
#
# 음량은 이득 노드로 조절한다. 아이폰은 <audio> 의 volume 을 바꿀 수 없다.
# 브라우저는 사용자가 한 번 누르기 전에는 소리를 내지 않는다. 그래서 누를 때마다 멈춰 있는 곡을 다시 틀어 본다.

const JS: String = """
(function () {
	if (window.eoyMusic) { return; }
	var Ctx = window.AudioContext || window.webkitAudioContext;
	var ctx = null, files = {}, slots = [];
	function slot(i) {
		if (slots[i]) { return slots[i]; }
		var a = new Audio();
		var s = { a: a, g: null, want: false, from: 0, at: 0 };
		a.preload = 'auto';
		a.addEventListener('loadedmetadata', function () { if (s.at > 0) { a.currentTime = s.at; s.at = 0; } });
		a.addEventListener('ended', function () { if (s.want) { a.currentTime = s.from; start(s); } });
		try {
			if (Ctx) {
				ctx = ctx || new Ctx();
				var n = ctx.createMediaElementSource(a);
				s.g = ctx.createGain();
				s.g.gain.value = 0;
				n.connect(s.g);
				s.g.connect(ctx.destination);
			}
		} catch (e) { s.g = null; }
		slots[i] = s;
		return s;
	}
	function start(s) {
		var p = s.a.play();
		if (p && p.catch) { p.catch(function () {}); }
	}
	function wake() {
		if (document.hidden) { return; }
		if (ctx && ctx.state !== 'running') {
			var p = ctx.resume();
			if (p && p.catch) { p.catch(function () {}); }
		}
		slots.forEach(function (s) { if (s && s.want && s.a.paused) { start(s); } });
	}
	['pointerdown', 'touchend', 'mousedown', 'keydown'].forEach(function (e) { window.addEventListener(e, wake, true); });
	document.addEventListener('visibilitychange', function () {
		if (document.hidden) { slots.forEach(function (s) { if (s) { s.a.pause(); } }); } else { wake(); }
	});
	window.eoyMusic = {
		fetch: function (id) {
			if (files[id]) { return; }
			var f = files[id] = { state: 1, url: '' };
			fetch('bgm/' + id + '.mp3').then(function (r) {
				if (!r.ok) { throw new Error('HTTP ' + r.status); }
				return r.blob();
			}).then(function (b) {
				f.url = URL.createObjectURL(b);
				f.state = 2;
			}).catch(function (e) {
				console.warn('[bgm] ' + id + ': ' + e);
				setTimeout(function () { delete files[id]; }, 10000);
			});
		},
		state: function (id) { return files[id] ? files[id].state : 0; },
		play: function (i, id, from, at) {
			var s = slot(i);
			s.from = from;
			s.at = at;
			s.want = true;
			s.a.loop = from <= 0;
			s.a.src = files[id].url;
			wake();
		},
		stop: function (i) { var s = slot(i); s.want = false; s.a.pause(); },
		gain: function (i, v) { var s = slot(i); if (s.g) { s.g.gain.value = v; } else { s.a.volume = v; } },
		seek: function (i, t) { slot(i).a.currentTime = t; },
		pos: function (i) { return slot(i).a.currentTime || 0; }
	};
})();
"""

static var _js: JavaScriptObject = null

var slot: int = 0
var playing: bool = false
var volume_db: float = -80.0:
	set(v):
		volume_db = v
		_push_gain()

var _sent: float = -1.0
var _mute: bool = AudioServer.get_driver_name() == "Dummy"      # 시험용 빌드(tools/web_check.py)는 소리를 내지 않는다

func _init(index: int = 0) -> void:
	slot = index

# 곡이 pck 에 없을 때만 쓴다. 편집기에서 곡까지 묶어 내보낸 빌드는 예전처럼 엔진이 튼다.
static func open(sample_path: String) -> bool:
	if not OS.has_feature("web") or ResourceLoader.exists(sample_path):
		return false
	JavaScriptBridge.eval(JS, true)
	_js = JavaScriptBridge.get_interface("eoyMusic")
	return _js != null

static func fetch(id: String) -> void:
	if _js != null and id != "":
		_js.fetch(id)

static func has(id: String) -> bool:
	return _js != null and int(_js.state(id)) == 2

func play_track(id: String, loop_from: float, at: float) -> void:
	_sent = -1.0
	_push_gain()
	_js.play(slot, id, loop_from, at)
	playing = true

func stop() -> void:
	_js.stop(slot)
	playing = false

func seek(sec: float) -> void:
	_js.seek(slot, sec)

func get_playback_position() -> float:
	return float(_js.pos(slot))

func _push_gain() -> void:
	var v: float = 0.0 if _mute or volume_db <= -79.0 else db_to_linear(volume_db)
	if _js != null and absf(v - _sent) > 0.0005:
		_sent = v
		_js.gain(slot, v)
