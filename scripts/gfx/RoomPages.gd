class_name RoomPages
extends Node

# 구운 그림을 미리 받아 풀어 두는 곳. 방마다 파일 하나(assets/baked/rooms/<방>.room)이고 자리표와 webp 그림 열 장 남짓이 들어 있다.
# 인물도 하나에 파일 하나(assets/baked/actors/<인물>.room)이고 그림 두 장이 들어 있다. 이름(id)은 "rooms/subway_0", "actors/guard" 꼴이다.
# 장치는 여러 방이 함께 쓰므로 판 몇 개로 나눈다(assets/baked/devices/<판>.room). 방 자료에 그 장치가 있을 때만 받는다(BakedDevice.needs).
#
# 2048x2048 한 장을 엔진이 그 자리에서 풀면 PC 의 브라우저에서 50ms 씩 화면이 멈추고 폰은 그 몇 배다. 그래서 웹에서는 브라우저의
# Worker 가 풀고, 웹이 아니면 일꾼 스레드가 푼다. 게임은 다 풀린 화소를 한 프레임에 한 장씩 옮기기만 한다(한 장에 1~5ms).
# 웹에서는 파일을 pck 에 넣지 않고 index.html 옆 baked/ 에 둔다(tools/web_files.py). 방에 들어가기 전에 그 방에 쓸 것만 받는다.
# 폰의 브라우저에서는 푸는 김에 가로세로를 반으로 줄인다. 그래픽 메모리가 4분의 1이 된다.
#
#   RoomPages.want(needs(rid, seg))         파일을 받아 둔다. 곧 갈지도 모르는 방에 쓴다
#   RoomPages.open(needs(rid, seg))         그림까지 풀어 둔다. 곧 들어갈 방에 쓴다
#   RoomPages.hold(needs(rid, seg), then)   아직인 것이 있으면 참을 돌려주고 화면을 가린 채 기다렸다가 then 을 부른다(웹에서만)
#   RoomPages.now(id)                       풀린 것을 돌려준다. 웹이 아니면 그 자리에서 다 풀고, 웹인데 아직이면 null 이다
#   RoomPages.arrive(rid, seg)              방에 들어섰다. 이 방에 쓰지 않는 그림을 놓고, 이어지는 방을 받아 둔다

enum { NONE, COMING, HERE, OPENING, READY, LOST }

const FILE: String = "res://assets/baked/%s.room"
# 적의 종류와 그림의 이름이 다른 것, 그리고 배치 자료에 적히지 않은 인물이 나오는 방. 없는 그림은 알아서 빠진다.
const SHEET: Dictionary = {"patrol": "guard"}
const ALSO: Dictionary = {
	"route_lab": ["sentinel"],
	"route_core_recovery": ["bare"],
}
# 방 자료의 열쇠 → 그 열쇠가 놓는 기계나 적의 그림. 어두운 방의 경비는 "enemies" 가 아니라 "night" 에 적혀 있다.
const GEAR: Dictionary = {"traps": "gear", "searchlights": "gear", "sweep_beam": "gear", "night_rail": "gear", "tripwires": "gear", "defense_core": "defense_core", "chase_hazard": "chase", "night": "ace"}
const MAGIC: int = 0x52594f45      # "EOYR"
const GIVE_UP: float = 15.0        # 이만큼 아무것도 오지 않으면 예전 그림으로 시작한다(초). 느려도 오고 있으면 기다린다

# 브라우저 쪽 코드. KEEP 은 받아 둔 파일을 몇 바이트까지 들고 있는가이다(방 하나에 2~3MB, 인물 하나에 0.7MB). 죽고 다시 시작할 때 또 받지 않으려고 들고 있는다.
#   inside  Worker 속에서 돈다. 그림을 풀어 화소를 그대로 돌려주고, half 면 2x2 를 고르게 섞어 반으로 줄인다
#           다 푼 그림이 텅 비었으면(그래픽 메모리가 모자라 그림판을 잃은 기기) 압축된 그대로 넘겨 엔진이 풀게 한다
#   test    투명한 곳의 색까지 그대로 나오는 브라우저인지 작은 그림으로 먼저 본다. 아니면(plain) 압축된 그대로 넘겨 엔진이 풀게 한다
#   bring   받지 못했으면 2초마다 다시 받아 본다. GIVE_UP 이 다 되도록 안 되면 받지 못한 것으로 친다. 없는 파일(404)은 다시 물어도 없다
#   state   0 없음, 1 받는 중, 2 받음, 3 푸는 중, 5 받지 못함(8초 뒤에 지워 다시 받을 수 있게 한다)
const JS: String = """
(function () {
	if (window.eoyRooms) { return; }
	var KEEP = 32e6;
	var rooms = {}, order = [], jobs = {}, count = 0, worker = null, plain = false, ready = null;
	function inside() {
		var g = null, tex, small, fb;
		function make() {
			g = new OffscreenCanvas(4, 4).getContext('webgl2', { alpha: true, antialias: false, depth: false, premultipliedAlpha: false });
			if (!g) { throw new Error('webgl2'); }
			var p = g.createProgram();
			[[g.VERTEX_SHADER, '#version 300 es\\nout vec2 uv; void main() { vec2 p = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2)); uv = p; gl_Position = vec4(p * 2.0 - 1.0, 0.0, 1.0); }'],
			 [g.FRAGMENT_SHADER, '#version 300 es\\nprecision highp float; uniform sampler2D t; in vec2 uv; out vec4 c; void main() { c = texture(t, uv); }']].forEach(function (s) {
				var h = g.createShader(s[0]);
				g.shaderSource(h, s[1]);
				g.compileShader(h);
				g.attachShader(p, h);
			});
			g.linkProgram(p);
			g.useProgram(p);
			g.bindVertexArray(g.createVertexArray());
			tex = g.createTexture();
			small = g.createTexture();
			fb = g.createFramebuffer();
			g.disable(g.BLEND);
			g.disable(g.DITHER);
			g.pixelStorei(g.UNPACK_PREMULTIPLY_ALPHA_WEBGL, false);
			g.pixelStorei(g.UNPACK_COLORSPACE_CONVERSION_WEBGL, g.NONE);
		}
		function set(t) {
			g.bindTexture(g.TEXTURE_2D, t);
			g.texParameteri(g.TEXTURE_2D, g.TEXTURE_MIN_FILTER, g.LINEAR);
			g.texParameteri(g.TEXTURE_2D, g.TEXTURE_MAG_FILTER, g.LINEAR);
			g.texParameteri(g.TEXTURE_2D, g.TEXTURE_WRAP_S, g.CLAMP_TO_EDGE);
			g.texParameteri(g.TEXTURE_2D, g.TEXTURE_WRAP_T, g.CLAMP_TO_EDGE);
		}
		self.onmessage = function (e) {
			var m = e.data;
			createImageBitmap(new Blob([m.data], { type: 'image/webp' }), { premultiplyAlpha: 'none', colorSpaceConversion: 'none' }).then(function (b) {
				if (!g) { make(); }
				var w = b.width, h = b.height, from = tex;
				set(tex);
				g.texImage2D(g.TEXTURE_2D, 0, g.RGBA8, g.RGBA, g.UNSIGNED_BYTE, b);
				b.close();
				g.bindFramebuffer(g.FRAMEBUFFER, fb);
				if (m.half) {
					w = Math.max(w >> 1, 1);
					h = Math.max(h >> 1, 1);
					set(small);
					g.texImage2D(g.TEXTURE_2D, 0, g.RGBA8, w, h, 0, g.RGBA, g.UNSIGNED_BYTE, null);
					g.framebufferTexture2D(g.FRAMEBUFFER, g.COLOR_ATTACHMENT0, g.TEXTURE_2D, small, 0);
					g.bindTexture(g.TEXTURE_2D, tex);
					g.viewport(0, 0, w, h);
					g.drawArrays(g.TRIANGLES, 0, 3);
				} else {
					g.framebufferTexture2D(g.FRAMEBUFFER, g.COLOR_ATTACHMENT0, g.TEXTURE_2D, from, 0);
				}
				var out = new Uint8Array(w * h * 4);
				g.readPixels(0, 0, w, h, g.RGBA, g.UNSIGNED_BYTE, out);
				for (var any = 0, k = 0; k < out.length && !any; k += 1021) { any = out[k]; }
				if (!any || g.isContextLost()) { g = null; throw new Error('blank'); }
				self.postMessage({ n: m.n, w: w, h: h, data: out.buffer }, [out.buffer]);
			}).catch(function (err) { self.postMessage({ n: m.n, err: String(err) }); });
		};
	}
	function decode(data, half) {
		return new Promise(function (ok, no) {
			var n = ++count;
			jobs[n] = function (r) { delete jobs[n]; if (r.err) { no(new Error(r.err)); } else { ok(r); } };
			worker.postMessage({ n: n, data: data, half: half });
		});
	}
	function test() {
		if (ready) { return ready; }
		ready = new Promise(function (ok) {
			var end = setTimeout(function () { plain = true; ok(); }, 4000);
			try {
				worker = new Worker(URL.createObjectURL(new Blob(['(' + inside + ')()'], { type: 'text/javascript' })));
				worker.onmessage = function (e) { if (jobs[e.data.n]) { jobs[e.data.n](e.data); } };
				worker.onerror = function () { plain = true; ok(); };
				var s = atob('UklGRjwAAABXRUJQVlA4TDAAAAAvAUAAEB8gFEAkwsr/xZKGQIAIMKTeGoEAccKI/y0CEiLPPGN6/IdZIOIGDBH9DwE='), a = new Uint8Array(s.length);
				for (var i = 0; i < s.length; i++) { a[i] = s.charCodeAt(i); }
				var want = [200, 40, 90, 0, 10, 220, 30, 255, 255, 255, 255, 128, 0, 60, 120, 64];
				decode(a.buffer, false).then(function (r) {
					var got = new Uint8Array(r.data);
					plain = !want.every(function (v, k) { return Math.abs(v - got[k]) <= 3; });
					clearTimeout(end);
					ok();
				}).catch(function () { plain = true; clearTimeout(end); ok(); });
			} catch (e) { plain = true; clearTimeout(end); ok(); }
		});
		return ready;
	}
	function trim() {
		var sum = 0;
		order.slice().reverse().forEach(function (id) {
			var r = rooms[id];
			if (r && r.file) { sum += r.file.byteLength; }
			if (r && r.state === 2 && sum > KEEP) { delete rooms[id]; }
		});
		order = order.filter(function (id) { return rooms[id]; });
	}
	function lose(id, e) {
		console.warn('[rooms] ' + id + ': ' + e);
		if (rooms[id]) { rooms[id].state = 5; }
		setTimeout(function () { if (rooms[id] && rooms[id].state === 5) { delete rooms[id]; } }, 8000);
	}
	function start(id, half) {
		var r = rooms[id], names = Object.keys(r.head.files);
		r.state = 3;
		r.left = names.length;
		r.done = [];
		test().then(function () {
			names.forEach(function (name) {
				var at = r.head.files[name], part = r.file.slice(r.base + at[0], r.base + at[0] + at[1]);
				if (plain) { r.done.push({ name: name, w: 0, h: 0, data: part }); return; }
				decode(part.slice(0), half).then(function (p) { r.done.push({ name: name, w: p.w, h: p.h, data: p.data }); })
					.catch(function () { r.done.push({ name: name, w: 0, h: 0, data: part }); });
			});
		});
	}
	function bring(id, url, r, left) {
		r.got = 0;
		fetch(url).then(function (a) {
			if (!a.ok) { left = a.status < 500 ? 0 : left; throw new Error('HTTP ' + a.status); }
			if (!a.body || !a.body.getReader) { return a.arrayBuffer(); }
			var from = a.body.getReader(), parts = [];
			return (function next() {
				return from.read().then(function (c) {
					if (!c.done) { parts.push(c.value); r.got += c.value.length; return next(); }
					var all = new Uint8Array(r.got), at = 0;
					parts.forEach(function (p) { all.set(p, at); at += p.length; });
					return all.buffer;
				});
			})();
		}).then(function (b) {
			var v = new DataView(b);
			if (b.byteLength < 8 || v.getUint32(0, true) !== 0x52594f45) { throw new Error('format'); }
			var n = v.getUint32(4, true);
			r.text = new TextDecoder().decode(new Uint8Array(b, 8, n));
			r.head = JSON.parse(r.text);
			r.file = b;
			r.base = 8 + n;
			r.state = 2;
			if (r.eager) { start(id, r.half); }
			trim();
		}).catch(function (e) {
			if (left > 0) { setTimeout(function () { bring(id, url, r, left - 1); }, 2000); } else { lose(id, e); }
		});
	}
	window.eoyRooms = {
		fetch: function (id, url) {
			order = order.filter(function (k) { return k !== id; });
			order.push(id);
			if (rooms[id]) { return; }
			rooms[id] = { state: 1, got: 0 };
			bring(id, url, rooms[id], 7);
		},
		open: function (id, half) {
			var r = rooms[id];
			if (!r) { return; }
			if (r.state === 1) { r.eager = true; r.half = half; } else if (r.state === 2) { start(id, half); }
		},
		state: function (id) { return rooms[id] ? rooms[id].state : 0; },
		got: function (id) { return rooms[id] ? rooms[id].got : 0; },
		head: function (id) { return rooms[id].text; },
		has: function (id) { return !!(rooms[id] && rooms[id].done && rooms[id].done.length); },
		take: function (id) {
			var r = rooms[id];
			r.last = r.done.shift();
			if (--r.left === 0) { r.state = 2; r.done = null; r.eager = false; }
			return r.last.data;
		},
		last: function (id, k) { return rooms[id].last ? rooms[id].last[k] : 0; },
		drop: function (id) { if (rooms[id]) { rooms[id].last = null; } }
	};
})();
"""

class Page extends RefCounted:
	var bytes: PackedByteArray = PackedByteArray()
	var mips: bool = false
	var image: Image = null
	var task: int = -1

	func run() -> void:
		var i := Image.new()
		if i.load_webp_from_buffer(bytes) == OK:
			if mips:
				i.generate_mipmaps()
			image = i
		bytes = PackedByteArray()

class Room extends RefCounted:
	var id: String = ""
	var state: int = NONE
	var plan: Dictionary = {}
	var mips: bool = false            # 줄여 그리는 그림(인물)은 작은 판을 함께 만들어 둔다
	var tex: Dictionary = {}          # 그림 이름 → Texture2D
	var pages: Dictionary = {}        # 그림 이름 → Page. 일꾼 스레드가 푸는 중인 것
	var left: int = 0
	var total: int = 0

static var _me: RoomPages = null
static var _js: JavaScriptObject = null
# 이 기기에서 그려지지 않는 그림의 종류("actors", "devices"). 적힌 것은 없는 것으로 치고 예전 그림을 쓴다(LookTest).
static var blind_to: Array[String] = []
static var _proved: bool = false

var _rooms: Dictionary = {}           # 방 이름 → Room
var _next: Array[String] = []
var _next_in: float = 0.0
var _waiting: Array[String] = []
var _then: Callable = Callable()
var _still: float = 0.0               # 마지막으로 무엇이 온 다음에 흐른 시간
var _had: float = 0.0
var _cover: CanvasLayer = null
var _test: LookTest = null

# 새 그림을 쓰는 중이고 이 이름으로 구운 것이 있는가.
static func known(id: String) -> bool:
	return TexLook.on() and RoomList.FILES.has(id) and not blind_to.has(id.get_slice("/", 0))

# 이 방의 구운 그림 이름. 없거나, 구운 뒤에 방의 배치가 바뀌었으면(RoomMark) 빈 글자다.
static func id_of(rid: String, seg: int) -> String:
	var id: String = "rooms/" + RoomMark.look(rid, seg)
	return id if known(id) and RoomMark.fresh(rid, seg) else ""

# 방 하나에 쓰는 그림 모두: 방, 요원, 그 방에 나오는 적, 그 방의 장치. 훈련장은 맵 자료에 없으므로 따로 적는다.
const TRAINING: Array[String] = ["rooms/training_0", "actors/agent", "actors/agent_back", "actors/guard", "actors/dummy", "devices/common", "devices/still"]

# 지금 방의 문 너머에 이어지는 방이 쓰는 그림 모두.
static func ahead() -> Array[String]:
	var at: Array = GameState.room_ahead()
	var out: Array[String] = []
	return out if at.is_empty() else needs(str(at[0]), int(at[1]))

static func needs(rid: String, seg: int) -> Array[String]:
	var out: Array[String] = []
	if not TexLook.on():
		return out
	if rid == "tutorial":
		return TRAINING.filter(known)
	if rid == "" or seg >= MapData.segment_count(rid):
		return out
	if id_of(rid, seg) != "":
		out.append(id_of(rid, seg))
	var room: Dictionary = MapData.room(rid, seg)
	var foes: Array = _foes(room)
	# 정찰병이 서는 밝은 방에는 막 2부터 경비 로봇이 섞인다(StageWaves.ACE_SHARE). 떼의 앞장으로만 오는 로봇은 그 자리에 적혀 있다. 어두운 방의 경비는 사람이다
	# 기관총을 든 로봇은 로봇이 없는 "견습 요원"에도 나온다.
	if not room.has("night") and (str(room).contains("\"arms\": \"mg\"") or not GameState.story_mode and (foes.has("patrol") and GameState.act_for_stage(int(RouteData.get_route_by_id(rid).get("max_stage", 99))) > 0
			or str(room).contains("\"elite\": true") or str(room).contains("\"ace\": true"))):
		foes.append("robo")
	# 떼로 몰려오는 경비(Enemy.swarm). 줄을 타고 오는 떼이거나, 자리마다 "swarm" 이라고 적은 경비다
	if room.has("rush") or str(room).contains("\"swarm\": true"):
		foes.append("swarm")
	for kind in ["agent", "agent_back"] + foes + (ALSO.get(rid, []) as Array):
		var id: String = "actors/" + str(SHEET.get(kind, kind))
		if known(id) and not out.has(id):
			out.append(id)
	for page in BakedDevice.needs(room):
		if known("devices/" + page):
			out.append("devices/" + page)
	return out

# 이 방에 나올 수 있는 적과 기계의 종류. 서 있는 적과 웨이브와 매복 말고도, 위장한 적과 호출병이 부르는 병력과 탐조등에 들키면 오는 방패병이 있다.
static func _foes(room: Dictionary) -> Array:
	var out: Array = MapData.enemy_counts(room).keys()
	for key: String in ["deceits", "deceits_alt"]:
		for d in room.get(key, []):
			out.append_array([(d as Dictionary).get("true", "bomber"), (d as Dictionary).get("as", "patrol")])
	if room.has("feigns"):
		out.append("patrol")
	if room.has("searchlights"):
		out.append("shield")
	if out.has("caller"):
		out.append_array(["patrol", "bomber"])
	for key: String in GEAR:
		if room.has(key):
			out.append(GEAR[key])
	return out

# 이 방에서 불러 쓴 그림 가운데 needs 에 없는 것. 웹은 needs 에 있는 것만 미리 받으므로 빠진 것은 예전 그림으로 나온다. 검사 도구가 묻는다.
static func unlisted(rid: String, seg: int) -> Array:
	var listed: Array[String] = needs(rid, seg)
	return _it()._rooms.keys().filter(func(id: String) -> bool: return not listed.has(id))

static func want(ids: Array[String]) -> void:
	if _web():
		for id in ids:
			_it()._fetch(id)

static func open(ids: Array[String]) -> void:
	for id in ids:
		_open(id)

static func _open(id: String) -> void:
	var r: Room = _it()._room(id)
	if r.state == READY or r.state == OPENING:
		return
	if _web():
		_it()._fetch(id)
		_js.open(id, _half())
		r.state = OPENING
		r.left = -1
	else:
		_it()._open_here(r)

static func now(id: String) -> Room:
	if not known(id):
		return null
	_open(id)
	var me: RoomPages = _it()
	var r: Room = me._room(id)
	if r.state == OPENING and not _web():
		for k in r.pages:
			WorkerThreadPool.wait_for_task_completion((r.pages[k] as Page).task)
			me._put(r, str(k), (r.pages[k] as Page).image)
		r.pages.clear()
		r.state = READY
	return r if r.state == READY else null

# 방에 들어섰을 때 부른다. 이 방에 쓰지 않는 그림을 놓아 그래픽 메모리를 비우고, 이어지는 방의 파일을 이 방을 걷는 동안 받는다.
static func arrive(rid: String, seg: int) -> void:
	if not TexLook.on():
		return
	var here: Array[String] = needs(rid, seg)
	if not _web():
		open(here)
	var me: RoomPages = _it()
	me._next = needs(rid, seg + 1)
	me._next_in = 3.0
	for k in me._rooms.keys():
		var r: Room = me._rooms[k]
		if not here.has(str(k)) and r.state != OPENING:
			me._rooms.erase(k)
			if _js != null:
				_js.drop(str(k))

# 웹에서 아직 받거나 푸는 중인가. 처음 물으면 받기 시작한다. 그림이 올 때까지 자리를 비워 두려는 쪽이 묻는다.
static func late(id: String) -> bool:
	if not known(id) or not _web():
		return false
	_open(id)
	return _it()._room(id).state == OPENING

static func hold(ids: Array[String], then: Callable) -> bool:
	open(ids)                                  # 웹이 아니면 화면이 바뀌는 동안 일꾼 스레드가 풀기 시작한다
	if ids.is_empty() or not _web():
		return false
	var me: RoomPages = _it()
	var late: Array[String] = ids.filter(func(id: String) -> bool: return me._room(id).state == OPENING)
	if late.is_empty() and _proved:
		return false
	me._wait(late, then)
	return true

static func _web() -> bool:
	if _js == null and OS.has_feature("web"):
		JavaScriptBridge.eval(JS, true)
		_js = JavaScriptBridge.get_interface("eoyRooms")
	return _js != null

# 패드의 브라우저는 컴퓨터용 페이지를 달라고 하면서 스스로를 리눅스나 맥이라고 알릴 때가 많다. 그대로 믿으면 큰 그림을 다 받아 그래픽 메모리가 넘친다.
# 그래서 손가락으로 쓰고 마우스가 없는 기기인지도 함께 묻는다.
const ASK_HAND: String = "((navigator.maxTouchPoints||0)>0&&window.matchMedia&&!matchMedia('(any-pointer: fine)').matches)?'1':'0'"
static var _small: int = -1

static func _half() -> bool:
	if _small < 0:
		var said: String = str(JavaScriptBridge.eval(ASK_HAND, true)) if OS.has_feature("web") else "0"
		_small = 1 if OS.has_feature("web_android") or OS.has_feature("web_ios") or said == "1" else 0
	return _small == 1

static func _it() -> RoomPages:
	if _me == null or not is_instance_valid(_me):
		_me = RoomPages.new()
		_me.name = "RoomPages"
		_me.process_mode = Node.PROCESS_MODE_ALWAYS
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_me)
	return _me

func _room(id: String) -> Room:
	if not _rooms.has(id):
		var r := Room.new()
		r.id = id
		_rooms[id] = r
	return _rooms[id]

func _fetch(id: String) -> void:
	var row: Array = RoomList.FILES[id]
	_js.fetch(id, "baked/%s.room?%s" % [id, str(row[1])])

# 웹이 아닐 때. 파일을 읽고 그림마다 일꾼 스레드에 맡긴다.
func _open_here(r: Room) -> void:
	var all: PackedByteArray = FileAccess.get_file_as_bytes(FILE % r.id)
	if all.size() < 8 or all.decode_u32(0) != MAGIC:
		push_warning("[rooms] 읽지 못했다: " + r.id)
		r.state = LOST
		return
	var n: int = all.decode_u32(4)
	var head: Dictionary = JSON.parse_string(all.slice(8, 8 + n).get_string_from_utf8())
	r.plan = head["plan"]
	r.mips = bool(head.get("mips", false))
	var blind: bool = DisplayServer.get_name() == "headless"
	for k in head["files"]:
		if blind:                                  # 그리지 않는 실행(검사 도구)에서는 풀 까닭이 없다
			r.tex[k] = PlaceholderTexture2D.new()
			continue
		var at: Array = (head["files"] as Dictionary)[k]
		var p := Page.new()
		p.mips = r.mips
		p.bytes = all.slice(8 + n + int(at[0]), 8 + n + int(at[0]) + int(at[1]))
		p.task = WorkerThreadPool.add_task(p.run)
		r.pages[k] = p
	r.state = READY if blind else OPENING

func _put(r: Room, k: String, i: Image) -> void:
	if i != null:
		r.tex[k] = ImageTexture.create_from_image(i)

func _process(delta: float) -> void:
	_move()
	if not _next.is_empty():
		_next_in -= delta
		if _next_in <= 0.0:
			want(_next)
			_next = []
	if _then.is_valid():
		_step_wait(delta)

# 풀린 그림을 옮긴다. 게임이 도는 중에는 한 프레임에 한 장만, 화면을 가린 채 기다릴 때는 온 것을 모두 옮긴다.
func _move() -> void:
	for id in _rooms:
		var r: Room = _rooms[id]
		while r.state == OPENING and (_step_here(r) if _js == null else _step_web(r)):
			if _waiting.is_empty():
				return

# 한 장을 옮겼으면 참.
func _step_here(r: Room) -> bool:
	for k in r.pages:
		var p: Page = r.pages[k]
		if WorkerThreadPool.is_task_completed(p.task):
			WorkerThreadPool.wait_for_task_completion(p.task)
			_put(r, str(k), p.image)
			r.pages.erase(k)
			if r.pages.is_empty():
				r.state = READY
			return true
	return false

func _step_web(r: Room) -> bool:
	var s: int = int(_js.state(r.id))
	if s == LOST or s == NONE:
		r.state = LOST
		return false
	if not bool(_js.has(r.id)):
		return false
	if r.left < 0:
		var head: Dictionary = JSON.parse_string(str(_js.head(r.id)))
		r.plan = head["plan"]
		r.mips = bool(head.get("mips", false))
		r.left = (head["files"] as Dictionary).size()
		r.total = r.left
	var bytes: PackedByteArray = JavaScriptBridge.js_buffer_to_packed_byte_array(_js.take(r.id) as JavaScriptObject)
	var w: int = int(_js.last(r.id, "w"))
	var h: int = int(_js.last(r.id, "h"))
	var i: Image = null
	if w > 0:
		i = Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, bytes)
	else:
		i = Image.new()                            # 브라우저가 화소를 그대로 내주지 않으면 엔진이 푼다
		if i.load_webp_from_buffer(bytes) != OK:
			i = null
		elif _half():
			i.shrink_x2()
	if r.mips and i != null:
		i.generate_mipmaps()
	_put(r, str(_js.last(r.id, "name")), i)
	r.left -= 1
	if r.left == 0:
		_js.drop(r.id)
		r.state = READY
	return true

# 화면을 가리고 기다린다. 대개 앞 화면이 이미 어두워진 뒤라 보이지 않게 지나간다. 오래 걸리면 곧 들어갈 방의 그림이 뜬다.
# 가리는 화면은 글쇠 이름과 방 이름까지 쓴다. 여기서 부르면 스크립트가 서로 물려 웹에서 읽는 차례가 길어지므로 SceneRouter 가 만드는 법을 건네준다.
static var cover: Callable = Callable()

func _wait(ids: Array[String], then: Callable) -> void:
	_waiting = ids
	_then = then
	_still = 0.0
	_had = -1.0
	if _cover != null:
		_cover.queue_free()
	_cover = cover.call()
	add_child(_cover)
	if is_inside_tree():
		get_tree().paused = true

# 첫 방에 들어서기 전에 한 번, 인물과 장치가 이 기기에서 그려지는지 본다. 다 보았으면 참이다.
func _prove() -> bool:
	if _test == null:
		var kinds: Array[String] = []
		for e: Array in [["actors", "actors/agent"], ["devices", "devices/common"]]:
			if known(str(e[1])) and _room(str(e[1])).state == READY:
				kinds.append(str(e[0]))
		if kinds.is_empty():
			return true                 # 아직 볼 그림이 없다. 다음 방에 들어설 때 다시 본다
		_test = LookTest.new()
		_test.kinds = kinds
		add_child(_test)
		return false
	if not _test.done:
		return false
	blind_to = _test.failed
	_test.queue_free()
	_test = null
	_proved = true
	return true

func _step_wait(delta: float) -> void:
	var whole: float = 0.0
	var got: float = 0.0
	var late: bool = false
	var far: bool = false                      # 아직 다 오지 않은 파일이 있다
	for id in _waiting:
		var size: float = float((RoomList.FILES[id] as Array)[0])
		var r: Room = _room(id)
		whole += size
		if r.state != OPENING:
			got += size
			continue
		late = true
		far = far or int(_js.state(id)) == COMING
		var opened: float = 1.0 - float(r.left) / maxf(float(r.total), 1.0) if r.left >= 0 else 0.0
		got += size * (0.6 * minf(float(_js.got(id)) / size, 1.0) + 0.4 * opened)      # 받는 데 든 만큼과 푸는 데 든 만큼
	_still = 0.0 if got > _had else _still + delta
	_had = maxf(_had, got)
	_cover.call("step", got / maxf(whole, 1.0), delta, far)
	if late and _still < GIVE_UP:
		return
	for id in _waiting:
		if _room(id).state == OPENING:
			_room(id).state = LOST
	if not _proved and not _prove():
		return
	_waiting = []
	get_tree().paused = false
	var then: Callable = _then
	_then = Callable()
	then.call()
	_cover.call("leave")
	_cover = null
