extends Node

# 게임에서 난 소리를 모두 적는 귀. 시험판을 해 보는 하니스(CutPlay, FinalPlay)가 --ears 를 받으면 붙인다.
# 소리를 듣지 않고도 언제 무엇이 어디에서 얼마나 크게 났는지 알 수 있다. 섞인 소리 자체가 필요하면 두 하니스의 movie 명령을 쓴다.
#
#   [EAR] 때 이름 소리 크기(dB) 높이 자리 듣는자리 번호      자리가 없는 소리는 자리에 - 를 적는다
#   [EAR] 때 ~이름 크기(dB) 높이 자리 듣는자리               이어지는 소리(CutSound). 0.05초마다 적는다
#   [EAR] 때 x 번호                                          도중에 멎은 소리(SfxPlayer.hush)
#   [EAR] 때 # 말                                            하니스가 적은 말

var host: Node = null                    # 이어지는 소리를 돌보는 노드(CutSound)를 여기에서 찾는다
var _slip: int = 0                       # 앞서 들은 소리의 번호(SfxPlayer.play_at)
var _live: Dictionary = {}               # 재생기의 차례 -> [번호, 넉넉히 줄여 잡은 끝날 때(실제 시각, ms)]
var _n: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SfxPlayer.sfx_played.connect(_hear)

# 게임이 도는 빠르기와 상관없는 때(초). 재는 동안에는 한 프레임이 언제나 1/60초다.
func now() -> float:
	return float(Engine.get_process_frames()) / 60.0

func note(what: String) -> void:
	print("[EAR] %.3f # %s" % [now(), what])

# 방금 난 소리. 재생기가 쥔 것을 읽으므로 갈아 끼운 소리와 흔들린 높이까지 나온다.
func _hear(id: String) -> void:
	if SfxPlayer._slip != _slip:
		_slip = SfxPlayer._slip
		var i: int = posmod(SfxPlayer._next_idx2d - 1, SfxPlayer.POOL2D_SIZE)
		var p: AudioStreamPlayer2D = SfxPlayer._players2d[i]
		_live[i] = [_slip, Time.get_ticks_msec() + int(700.0 * p.stream.get_length() / p.pitch_scale)]
		print("[EAR] %.3f %s %s %.2f %.4f %s %s %d" % [now(), id, _clip(p.stream), p.volume_db, p.pitch_scale, _xy(p.global_position), _ear(), _slip])
	else:
		var p: AudioStreamPlayer = SfxPlayer._players[posmod(SfxPlayer._next_idx - 1, SfxPlayer.POOL_SIZE)]
		if p.stream != null:
			print("[EAR] %.3f %s %s %.2f %.4f - %s 0" % [now(), id, _clip(p.stream), p.volume_db, p.pitch_scale, _ear()])

func _physics_process(_delta: float) -> void:
	for i: int in _live.keys():
		var one: Array = _live[i]
		if SfxPlayer._slips[i] != one[0] or Time.get_ticks_msec() > int(one[1]):
			_live.erase(i)
		elif not SfxPlayer._players2d[i].playing:      # 끝날 때가 아닌데 멎었다
			_live.erase(i)
			print("[EAR] %.3f x %d" % [now(), one[0]])
	_n += 1
	if _n % 3 != 0 or not is_instance_valid(host):
		return
	for n in host.get_children():
		if n is CutSound:
			for id: String in n._on:
				var p: AudioStreamPlayer2D = n._on[id][0]
				if p.playing:
					print("[EAR] %.3f ~%s %.2f %.4f %s %s" % [now(), id, p.volume_db, p.pitch_scale, _xy(p.global_position), _ear()])

func _xy(at: Vector2) -> String:
	return "%.0f,%.0f" % [at.x, at.y]

func _ear() -> String:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	return _xy(p.global_position + Vector2(0.0, -28.0)) if p != null else "-"

# 소리의 이름. 묶음에서 자른 것은 "이름:몇 번째", 예전 파일은 파일의 이름이다.
func _clip(s: AudioStream) -> String:
	if s.resource_path != "":
		return s.resource_path.get_file()
	if SfxPlayer._day != null:
		var pack: Dictionary = (SfxPlayer._day as DaySound)._pack
		for id: String in pack:
			var takes: Array = pack[id]
			for i in takes.size():
				if takes[i][0] == s:
					return "%s:%d" % [id, i]
	return "?"
