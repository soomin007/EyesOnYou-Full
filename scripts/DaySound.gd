class_name DaySound
extends Node

# 밝은 방의 효과음(docs/design/sfx_list.md 의 "밝은 방의 효과음" 절). SfxPlayer 가 게임이 켜질 때 연다.
# 주소에 ?sfx=old 를 붙이거나 EOY_SFX=old 를 주면 열지 않는다. 그때는 게임이 예전 소리를 그대로 낸다.
#
# SfxPlayer 가 소리를 내기 직전에 swap 으로 묻는다. 여기서는 무엇을 틀지만 바꾼다. 언제, 어디서, 얼마나 크게 나는지와 소리 자막은 SfxPlayer 가 정한다.
# 소리 하나를 여러 자리에서 빌려 쓰던 곳은 자리의 이름(cue)을 보고 그 자리의 소리를 튼다(DayCues.LIKE).
# 게임의 주사위는 굴리지 않는다. 같은 판이 같은 차례로 흘러가므로 두 소리를 같은 장면으로 견줄 수 있다.
# 어두운 방에서는 어두운 방의 소리(NightSound)가 먼저 답한다. 그쪽이 맡지 않는 것(경험치, 메뉴)만 여기까지 온다.
#
# 파일은 tools/sfx_day.py 가 짓는다. 웹에서는 pck 에 넣지 않고 index.html 옆 bgm/ 에서 받는다. 받는 동안과 받지 못했을 때는 예전 소리가 난다.
# 묶음은 넷이다(DayCues.PACK). day_fx 는 게임이 켜진 뒤에 받는다. 나머지 셋은 그 소리가 나는 곳이 SfxPlayer.bring 으로 부를 때 받는다.
# day_line 은 케이블을 끊고 VEIL 이 잇는 소리(지하철 시험판과 최종 보스전), day_cut 은 지하철 시험판, day_thread 는 최종 보스전의 것이다.

# 예전 소리로 되돌릴 것. 사용자가 새것을 고르지 않은 소리의 이름을 여기에 적는다. 소리의 이름(예: "bullet_fire")과 자리의 이름(예: "boss_slam")을 모두 받는다
const SKIP: Array[String] = []
# 음이 있는 소리. 높이를 흔들면 음이 어긋난다
const TUNED: Array[String] = ["xp_collect", "lock_break", "levelup", "stage_clear_chime", "challenge_clear", "siren_flash",
	"enemy_notice", "enemy_sniper_charge", "enemy_call", "boss_alert_text", "ui_focus", "ui_confirm", "ui_cancel", "ui_pause_open",
	"thread_hit", "thread_cut", "letter_pluck", "last_thread", "eye_wake", "eyes_stand",
	"veil_take", "line_retake", "old_breath", "turret_turn", "turret_aim", "gun_ours", "train_call", "lamp_lit", "station_wake", "station_rest"]
# 싸우는 중에 처음 트는 순간 화면이 멈칫하지 않게 웹에서 미리 풀어 둘 소리. day_fx 를 모두 풀면 메모리를 37MB 쓰므로, 가끔 나는 것은 처음 틀 때 푼다.
# 나머지 세 묶음은 짧고 바로 쓸 것이라 받는 대로 모두 푼다
const FIRST: Array[String] = ["bullet_fire", "bullet_impact_wall", "bullet_impact_enemy", "enemy_hurt", "enemy_death", "body_fall", "shell_fall", "bullet_deflect_shield",
	"enemy_patrol_fire", "enemy_notice", "player_step", "player_jump", "player_jump_air", "player_land", "player_dash", "near_dodge", "player_hurt",
	"xp_collect", "heal_shard", "skill_active_use", "bomb_explode", "enemy_bomber_beep", "enemy_bomber_explode", "veil_subtitle_in"]
const WOBBLE: float = 0.03            # 틀 때마다 높이를 이만큼까지 흔든다. 같은 총을 되풀이해 쏴도 기계처럼 들리지 않는다
const SWAY: float = 1.0               # 크기는 이만큼까지(dB)
const CLIMB: int = 30                 # 경험치를 이 프레임 안에 이어서 주우면 음이 한 칸씩 올라간다(1초에 60)

# 묶음의 내용으로 지은 글자(MARK)를 주소에 붙여 받는다. 새 판을 올린 뒤에도 브라우저가 예전 파일을 쥐고 있으면, 표와 짝이 맞지 않아 엉뚱한 데서 잘린 소리가 난다
const JS: String = """
(function (name, mark, size) {
	var d = window.eoyDay;
	if (!d) {
		d = window.eoyDay = { at: {}, got: {} };
		d.state = function (k) { return d.at[k] || 0; };
		d.take = function (k) { var b = d.got[k]; delete d.got[k]; return b; };
	}
	if (d.at[name]) { return; }
	d.at[name] = 1;
	fetch('bgm/' + name + '.mp3?' + mark, { priority: 'low' }).then(function (r) {
		if (!r.ok) { throw new Error('HTTP ' + r.status); }
		return r.arrayBuffer();
	}).then(function (b) {
		if (b.byteLength !== size) { throw new Error('size ' + b.byteLength); }
		d.got[name] = b;
		d.at[name] = 2;
	}).catch(function (e) {
		console.warn('[sfx] ' + name + ' ' + e);
		d.at[name] = -1;
	});
})('%s', '%s', %d);
"""

var _js: JavaScriptObject = null
var _asked: Array[String] = []        # 부른 묶음. 두 번 받지 않는다
var _due: Array[String] = []          # 그 가운데 웹에서 아직 오는 중인 것
var _pack: Dictionary = {}            # 이름 -> [[소리, 크기를 맞추는 dB] ...]
var _loops: Dictionary = {}           # 되풀이되는 소리의 이름 -> [소리, 더하는 dB]
var _warm: Array = []                 # 웹에서 미리 풀어 둘 소리. 한 프레임에 하나씩 푼다
var _last: Dictionary = {}            # 이름 -> 방금 튼 것. 같은 것을 잇달아 틀지 않는다
var _rung: int = 0                    # 경험치의 음이 몇 칸 올라왔는가
var _rung_at: int = -1000
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()   # 소리만 고르는 주사위. 게임의 주사위는 굴리지 않는다

func _enter_tree() -> void:
	SfxPlayer.swap = _swap

func _exit_tree() -> void:
	SfxPlayer.swap = Callable()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dice.randomize()
	set_process(false)
	bring("day_fx")

# 묶음 하나를 가져온다. 웹에서는 받기 시작하고, 그 밖에서는 바로 자른다.
func bring(pack: String) -> void:
	if pack in _asked:
		return
	_asked.append(pack)
	var path: String = BgmPlayer.TRACKS[pack]
	if ResourceLoader.exists(path):
		_cut(pack, (load(path) as AudioStreamMP3).data)
	elif OS.has_feature("web"):
		JavaScriptBridge.eval(JS % [pack, str(DayCues.MARK[pack]), int(DayCues.BYTES[pack])], true)
		_js = JavaScriptBridge.get_interface("eoyDay")
		_due.append(pack)
		set_process(true)

# 웹에서만 돈다. 다 받으면 자르고, 싸움에서 자주 나는 것을 하나씩 미리 푼다.
func _process(_delta: float) -> void:
	if not _warm.is_empty():
		AudioServer.register_stream_as_sample(_warm.pop_back())
		return
	for pack: String in _due:
		var state: int = int(_js.state(pack))
		if state != 1:
			_due.erase(pack)
			if state == 2:
				_cut(pack, JavaScriptBridge.js_buffer_to_packed_byte_array(_js.take(pack)))
			return
	set_process(not _due.is_empty())

# 한 파일에 이어 붙인 효과음을 표대로 자른다.
func _cut(pack: String, all: PackedByteArray) -> void:
	var table: Dictionary = DayCues.PACK[pack]
	for id: String in table:
		var takes: Array = []
		for c: Array in table[id]:
			var m := AudioStreamMP3.new()
			m.data = all.slice(int(c[0]), int(c[0]) + int(c[1]))
			takes.append([m, float(c[2])])
			if _js != null and (id in FIRST or pack != "day_fx"):
				_warm.append(m)
		_pack[id] = takes
	var loops: Dictionary = DayCues.LOOP.get(pack, {})
	for id: String in loops:                  # mp3 로 눌러 담으면 끝과 처음 사이에 틈이 생긴다. 그대로 붙여 둔 것을 쓴다
		var c: Array = loops[id]
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = int(c[2])
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = int(c[1]) / 2
		w.data = all.slice(int(c[0]), int(c[0]) + int(c[1]))
		_loops[id] = [w, float(c[3])]
		if _js != null:
			_warm.append(w)

# 되풀이되는 소리 하나. 아직 받지 못했으면 빈 배열이다.
func loop(id: String) -> Array:
	return _loops.get(id, [])

# [틀 소리, 더하는 dB, 곱하는 높이]. 빈 배열을 돌려주면 SfxPlayer 가 예전 소리를 그대로 튼다.
func _swap(id: String, cue: String) -> Array:
	if id in SKIP or cue in SKIP:
		return []
	if DayCues.STAND.has(id):             # 싸움을 여는 쪽이 부르는 것을 잊어도 늦게나마 받는다
		for pack: String in DayCues.PACK:
			if (DayCues.PACK[pack] as Dictionary).has(id):
				bring(pack)
	var key: String = _key(id, cue)
	var takes: Array = _pack.get(key, [])
	if takes.is_empty():
		return []
	var one: Array = takes[_climb(takes.size()) if key == "xp_collect" else _pick(key, takes.size())]
	if key in TUNED:
		return one + [1.0]
	return [one[0], float(one[1]) + _dice.randf_range(-SWAY, SWAY), _dice.randf_range(1.0 - WOBBLE, 1.0 + WOBBLE)]

# 어느 소리를 틀 것인가. 크기는 빌려 쓰던 소리에 맞춰 두었으므로, 자리의 이름이 같아도 빌린 소리가 다르면 바꾸지 않는다.
func _key(id: String, cue: String) -> String:
	if str(DayCues.LIKE.get(cue, "")) == id:
		return cue
	return "player_jump_air" if id == "player_jump" and _aloft() else id

func _pick(key: String, count: int) -> int:
	var i: int = _dice.randi() % count
	if count > 1 and i == int(_last.get(key, -1)):
		i = (i + 1) % count
	_last[key] = i
	return i

# 경험치를 이어서 주우면 음이 차례로 올라갔다가 내려온다. 잠깐 쉬면 첫 음으로 돌아간다.
func _climb(count: int) -> int:
	var now: int = Engine.get_physics_frames()
	_rung = _rung + 1 if now - _rung_at <= CLIMB else 0
	_rung_at = now
	return count - 1 - absi(_rung % (2 * count - 2) - (count - 1))

# 공중에서 한 번 더 뛰는 중인가. 두 번째 뛰기는 옷자락 소리는 같고 바닥을 차는 소리만 없다.
func _aloft() -> bool:
	var p: Node = get_tree().get_first_node_in_group("player")      # Player 라고 적으면 첫 화면이 스테이지의 스크립트까지 읽는다
	return p != null and int(p.get("jumps_used")) >= 2
