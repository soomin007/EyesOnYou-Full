class_name GunStage
extends StageHall

# 적의 총을 주워 쓰는 시험 방 하나. GunTrial 이 연 방에서만 StageHall.of 가 이것을 세운다. 방과 적은 GunRooms 에 적혀 있다.
# 총을 든 적이 쓰러지면 그 자리에 총을 떨어뜨리고(FallenArm), 무엇으로 몇을 쓰러뜨렸는지 센다.
# 쓰러지면 사망 화면으로 가지 않고 그 방의 처음에서 다시 선다. 방마다 원래 총으로 시작한다.

const DAWN: float = 0.18                 # 방을 새로 열 때 어둠이 걷히는 시간

static var live: GunStage = null

var falling: bool = false
var _shells: Array = []                  # 발사기로 쏜 유탄
var _t: float = 0.0
var _hush: float = 0.0
var _fell: bool = false                  # 이 방에서 총이 떨어진 적이 있는가

func place() -> bool:
	host.child_entered_tree.connect(_on_child)
	for kind: String in host._map_data.get("enemies", {}):
		for entry: Variant in host._map_data["enemies"][kind]:
			host.waves._spawn_enemy(int(StageWaves.KIND_IDS[kind]), MapData.enemy_pos(entry), -1, -1, false, false, MapData.enemy_traits(entry))
	host.rush.arm()                      # 방을 맡은 대본이 있으면 떼가 저절로 준비되지 않는다
	return true

func open_room() -> bool:
	live = self
	(host.player as Player).damaged.connect(GunRun.add.bind("hurt"))
	# 본편에서는 VEIL 이 등 뒤의 적을 말로도 알린다. 이 판에서는 화면 끝의 화살표만 남긴다.
	var sight: VeilSight = host.veil_beats._veil_sight
	if sight != null:
		for c: Dictionary in sight.veil_calls_threat.get_connections():
			sight.veil_calls_threat.disconnect(c["callable"])
	# 점수와 스테이지 번호와 신뢰와 경험치는 이 판에 없다.
	for c: Control in [host.hud.score_label.get_parent(), host.hud.trust_mark, host.hud.xp_bar.get_parent()]:
		c.visible = false
	_dawn()
	return true

func _exit_tree() -> void:
	if live == self:
		live = null
	if falling:
		Engine.time_scale = 1.0

func tick(delta: float) -> void:
	if falling or host.goal_reached or live != self:
		return
	_t += delta
	GunRun.add("secs", delta)
	_talk(delta)

# ─── 떨어지는 총 ───

func _on_child(n: Node) -> void:
	if n is Enemy:
		(n as Enemy).killed.connect(_on_killed.bind(n))
	elif n.get_script() != null and str((n.get_script() as Script).resource_path).ends_with("/ExpOrb.gd"):
		n.queue_free.call_deferred()         # 이 판에는 레벨이 없다
	elif n is Grenade:
		_shells.append(n)

func _on_killed(_where: Vector2, e: Enemy) -> void:
	if e.behavior.blew_up() or host.goal_reached:
		return
	GunRun.add(_by())
	if e.arms != "":
		_fell = true
		var p: Node2D = host.player
		FallenArm.drop.call_deferred(host, e.arms, e.global_position, 1.0 if p.global_position.x > e.global_position.x else -1.0)

# 방금 쓰러뜨린 것이 무엇인가. 유탄은 총을 버린 다음에 터지기도 하므로 터지는 중인 유탄부터 본다.
func _by() -> String:
	_shells = _shells.filter(func(s: Variant) -> bool: return is_instance_valid(s))
	if _shells.any(func(s: Grenade) -> bool: return s._dead):
		return Arms.TUBE
	var held := (host.player as Player).arm as HeldArm
	return "own" if held == null or held.kind == Arms.TUBE else held.kind

# ─── 쓰러짐과 끝 ───

func fall() -> bool:
	if not falling:
		falling = true
		GunRun.add("falls")
		host.subtitles.hush()
		for c in host.get_children():
			if c is CanvasLayer and c.layer == 35:
				c.queue_free()
		_beat()
	return true

func _beat() -> void:
	host._death_beat_active = true
	host.player.call("cancel_hit_slowmo")
	Engine.time_scale = 0.22
	var veil: ColorRect = _cover(0.0)
	if not await _real(0.48):
		return
	veil.create_tween().set_ignore_time_scale(true).tween_property(veil, "color:a", 1.0, 0.14)
	if not await _real(0.18):
		return
	GunRun.enter(GunRun.at)
	_go("again")

# 체력과 자막은 남기고 방만 덮는 어둠.
func _cover(a: float) -> ColorRect:
	var layer := CanvasLayer.new()
	layer.layer = 17
	host.add_child(layer)
	var veil := ColorRect.new()
	veil.color = Color(0.012, 0.018, 0.028, a)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(veil)
	return veil

func _dawn() -> void:
	var veil: ColorRect = _cover(1.0)
	var tw: Tween = veil.create_tween()
	tw.tween_property(veil, "color:a", 0.0, DAWN)
	tw.tween_callback(veil.get_parent().queue_free)

# 늦춘 속도와 상관없이 secs 초를 기다린다.
func _real(secs: float) -> bool:
	await host.get_tree().create_timer(secs, false, false, true).timeout
	return host.is_inside_tree()

# 출구에 도착했다. 주운 총은 문 앞에 버리고, 본편의 방 옮기기(StageClear._begin_segment_transition)와 같은 차례로 떠난다.
func finish() -> bool:
	host.subtitles.hush()
	GameState.restrict_combat_input = true
	var p := host.player as Player
	p.clear_protect = true
	if p.arm != null:
		(p.arm as HeldArm).let_go()
	SfxPlayer.play("hatch_open")
	_walk_on()
	return true

func _walk_on() -> void:
	if not GunRun.is_last():
		var r: Dictionary = GunRooms.ROOMS[GunRun.at + 1]
		RoomPages.open(RoomPages.needs(str(r["route"]), int(r["seg"])))     # 화면이 어두워지는 동안 다음 방의 그림을 푼다
	if not await host.stage_clear._leave(0.55):
		return
	if not await until_calm():
		return
	if GunRun.is_last():
		_go("end")
	else:
		GunRun.enter(GunRun.at + 1)
		_go("next")

# 재는 도구는 다음 방을 스스로 연다. 여기서 장면을 바꾸면 도구가 함께 사라진다.
func _go(what: String) -> void:
	GunRun.want = what
	if GameState.bot_headless:
		return
	if what == "end":
		(Trial.live as GunTrial).over()
	else:
		SceneRouter.go(host.get_tree(), SceneRouter.STAGE)

# ─── VEIL 의 말 ───
# 방마다 한 줄, 총이 처음 떨어졌을 때 한 줄이다.

const FIRST: Array[String] = [
	"앞에 있는 로봇이 기관총을 들고 있습니다. 쓰러뜨리면 그 총을 쓸 수 있어요.",
	"저격총은 방패도 뚫고, 한 발에 적을 셋까지 맞힙니다. 적이 일렬로 섰을 때 쏘세요.",
	"유탄은 뭉쳐 있는 적을 한꺼번에 잡습니다. 방패로도 못 막아요.",
	"이번 방에는 세 가지 총을 든 적이 모두 나옵니다.",
]

func _talk(delta: float) -> void:
	_hush = maxf(0.0, _hush - delta)
	if _hush > 0.0 or _t < 0.7:
		return
	_say("room%d" % GunRun.at, FIRST[GunRun.at], 4.2)
	if _fell and _hush <= 0.0:
		_say("drop", "총의 잠금은 제가 풀었습니다. 지나가면서 주우세요.", 3.8)

func _say(key: String, line: String, secs: float) -> void:
	if GunRun.told.has(key):
		return
	GunRun.told[key] = true
	_hush = secs + 0.6
	host.subtitles._show_veil_subtitle(line, secs, false, true)
