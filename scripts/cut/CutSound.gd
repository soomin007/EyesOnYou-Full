class_name CutSound
extends Node

# 지하철 시험판에서 끊이지 않고 이어지는 소리. 한 번 나고 마는 소리는 저마다의 자리가 SfxPlayer 로 부르고, 여기서는 네 가지만 돌본다.
# 옛 VEIL 이 쥔 케이블의 거친 울림, 우리 VEIL 이 쥔 장치의 맑은 울림, 달리는 열차의 지붕, 제동하는 바퀴의 비명이다.
# 앞의 둘은 누가 그 장치를 쥐고 있는지를 색뿐 아니라 소리로도 늘 알게 한다(docs/design/sfx_map.md 의 "끊고 잇기").
#
# 판의 규칙은 읽기만 하고 하나도 바꾸지 않는다. 예전 소리로 듣거나 소리 묶음을 아직 받지 못했을 때는 아무 소리도 내지 않는다.

const NEAR: float = 80.0                 # 여기까지는 다 들린다. 그 밖에서는 거리가 두 배가 될 때마다 6dB 씩 작아진다
const IDLE_DB: float = -10.0             # 빛이 가끔 한 알씩 흐를 때. 잇달아 흐르면(CutCable.rush) 0dB 까지 커진다
const PULL: float = 0.5                  # 그때 보랏빛 울림이 높아지는 정도. 다섯 음 위까지 오른다
const WIDE: float = 300.0                # 열차는 큰 물건이라 이만큼 떨어질 때까지 다 들린다
const RISE: float = 260.0                # 1초에 커지는 폭(dB). 부른 열차의 제동은 0.5초뿐이라 그 안에 다 솟아야 한다
const SINK: float = 160.0                # 1초에 작아지는 폭(dB). 이보다 빨리 줄이면 뚝 잘린 것처럼 들린다
const MUTE: float = -48.0                # 이보다 작아지면 멈춘다

var stage: CutStage = null
var _cables: Array[CutCable] = []
var _guns: Array[CutGun] = []
var _train: CutTrain = null
var _on: Dictionary = {}                 # 이름 -> [재생기, 더하는 dB, 지금 크기(dB)]

static func of(s: CutStage) -> CutSound:
	var c := CutSound.new()
	c.stage = s
	return c

func _ready() -> void:
	for n in stage.host.get_children():
		if n is CutCable:
			_cables.append(n)
		elif n is CutGun:
			_guns.append(n)
		elif n is CutTrain:
			_train = n

func _physics_process(delta: float) -> void:
	var p: Player = stage.agent()
	if p == null:
		return
	var ear: Vector2 = p.global_position + Vector2(0.0, -28.0)
	var hush: float = MUTE if stage.falling else 0.0      # 쓰러지는 동안 방의 시간이 멎는다. 소리만 달리게 두지 않는다
	_hum("hum_violet", _loudest(ear, CutCable.VIOLET), PULL, hush, delta)
	_hum("hum_cyan", _loudest(ear, CutCable.CYAN), 0.0, hush, delta)
	if _train != null:
		_ride(ear, hush, delta)

# ear 에서 가장 크게 들리는 장치 하나. [자리, 크기(dB), 빛이 흐르는 정도] 이고, 없으면 빈 배열이다.
func _loudest(ear: Vector2, tint: Color) -> Array:
	var best: Array = []
	if stage is CutLine and (stage as CutLine).part == CutLine.LEFT:
		return best                      # VEIL 의 회선까지 끊은 역은 누구도 움직이지 못한다. 울림도 남지 않는다
	for c in _cables:
		if c.alive and c.tint == tint:
			best = _louder(best, ear, _beside(c.path, ear), c.rush)
	if tint == CutCable.CYAN:
		for g in _guns:
			if g.ours:
				best = _louder(best, ear, g.global_position, g.hum)
	if _train != null and _train.st >= CutTrain.S.COME and _train.ours == (tint == CutCable.CYAN):
		best = _louder(best, ear, _on_train(ear), 0.0 if _train.ours else 0.35)
	return best

func _louder(best: Array, ear: Vector2, at: Vector2, rush: float) -> Array:
	var db: float = IDLE_DB * (1.0 - rush) - 20.0 * log(maxf(ear.distance_to(at), NEAR) / NEAR) / log(10.0)
	return [at, db, rush] if best.is_empty() or db > float(best[1]) else best

func _beside(path: PackedVector2Array, ear: Vector2) -> Vector2:
	var best := Vector2.INF
	for i in range(1, path.size()):
		var at: Vector2 = Geometry2D.get_closest_point_to_segment(ear, path[i - 1], path[i])
		if best == Vector2.INF or ear.distance_squared_to(at) < ear.distance_squared_to(best):
			best = at
	return best

func _on_train(ear: Vector2) -> Vector2:
	return Vector2(clampf(ear.x, _train.tail(), _train.front()), clampf(ear.y, _train.roof(), _train.ground()))

func _hum(id: String, one: Array, pull: float, hush: float, delta: float) -> void:
	if one.is_empty():
		_play(id, Vector2.INF, MUTE, 1.0, delta)
	else:
		_play(id, one[0], float(one[1]) + hush, 1.0 + pull * float(one[2]), delta)

# 구르는 바퀴와 바람은 빠르기를 따라 커지고 높아진다. 제동하는 동안에는 바퀴가 울고, 느려질수록 그 소리가 낮아진다.
# 옛 VEIL 의 열차(RUSH)는 지나가는 소리 하나(train_pass)에 다 들어 있어서 여기서는 내지 않는다.
func _ride(ear: Vector2, hush: float, delta: float) -> void:
	var v: float = absf(_train.v) if _train.st >= CutTrain.S.COME else 0.0
	var at: Vector2 = _on_train(ear)
	var far: float = -20.0 * log(maxf(ear.distance_to(at), WIDE) / WIDE) / log(10.0)
	var pace: float = v / CutTrain.RIDE_V
	_play("train_roll", at, (22.0 * log(maxf(pace, 0.02)) / log(10.0) + far + hush) if v > 20.0 else MUTE, clampf(sqrt(pace), 0.4, 1.8), delta)
	var bites: bool = _train.st == CutTrain.S.GRAB or _train.st == CutTrain.S.HALT or (_train.st == CutTrain.S.COME and v < CutTrain.COME_V * 0.9)
	_play("train_brake", at, (lerpf(-12.0, 0.0, clampf(v / 300.0, 0.0, 1.0)) + far + hush) if bites and v > 25.0 else MUTE, lerpf(0.72, 1.06, clampf(pace, 0.0, 1.0)), delta)

func _play(id: String, at: Vector2, db: float, pitch: float, delta: float) -> void:
	var one: Array = _on.get(id, [])
	if one.is_empty():
		if db <= MUTE:
			return
		var got: Array = SfxPlayer.loop(id)
		if got.is_empty():
			return
		var made := AudioStreamPlayer2D.new()
		made.stream = got[0]
		made.attenuation = 0.0               # 멀어지는 만큼은 위에서 셈했다. 재생기는 좌우만 나눈다
		made.max_distance = 100000.0
		add_child(made)
		one = [made, float(got[1]), MUTE]
		_on[id] = one
	var p: AudioStreamPlayer2D = one[0]
	one[2] = move_toward(float(one[2]), maxf(db, MUTE), (RISE if db > float(one[2]) else SINK) * delta)
	if float(one[2]) <= MUTE:
		if p.playing:
			p.stop()
		return
	if at != Vector2.INF:
		p.global_position = at if not p.playing else p.global_position.lerp(at, 1.0 - exp(-14.0 * delta))
	p.volume_db = SfxPlayer._target_db() + float(one[1]) + float(one[2])
	p.pitch_scale = pitch
	if not p.playing:
		p.play()
