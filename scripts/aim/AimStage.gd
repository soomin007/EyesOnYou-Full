class_name AimStage
extends StageDecoy

# 총구를 겨눠 주는 시험판의 방 하나. AimTrial 이 연 방에서만 StageDecoy.of 가 이것을 세운다. 방과 적은 AimRooms 에 적혀 있다.
# 적은 본편의 것 그대로다. 방패병만 위에서 내려오는 총알에 맞는다(AimShield).
# 쓰러지면 사망 화면으로 가지 않고 그 방의 처음에서 다시 선다. 방을 새로 여는 것이라 적과 보상도 모두 제자리로 돌아온다.

const WARN: float = 0.85                 # 바닥의 예고가 뜨고 적이 들어서기까지. 본편의 증원과 같다
const DAWN: float = 0.18                 # 방을 새로 열 때 어둠이 걷히는 시간

static var live: AimStage = null

var eye: AimEye = null
var falling: bool = false
var _plate: AimPlate = null
var _late: Array = []                    # 나중에 들어올 무리 [선의 x, 적, 남은 시간(선을 넘기 전에는 INF)]
var _came: int = 0                       # 들어온 무리의 수
var _t: float = 0.0
var _hush: float = 0.0
var _volley: int = -1                    # 마지막으로 센 사격
var _landed: Dictionary = {}             # 한 갈래라도 맞은 사격

func place() -> bool:
	_put(host._map_data.get("enemies", {}))
	for a: Dictionary in host._map_data.get("ambushes", []):
		_late.append([float(a["x"]), a["enemies"], INF])
	return true

func open_room() -> bool:
	live = self
	AimRun.keep()
	var p := host.player as Player
	p.damaged.connect(AimRun.add.bind("hurt"))
	eye = AimEye.give(p, host)
	host.child_entered_tree.connect(_on_child)
	_plate = AimPlate.of(AimTrial.key_name())
	host.hud.strip.add_child(_plate)
	# 본편에서는 VEIL 이 등 뒤의 적을 말로도 알린다. 이 판에서는 할 말이 넷뿐이라 화면 끝의 화살표만 남긴다.
	var sight: VeilSight = host.veil_beats._veil_sight
	if sight != null:
		for c: Dictionary in sight.veil_calls_threat.get_connections():
			sight.veil_calls_threat.disconnect(c["callable"])
	# 점수와 스테이지 번호와 신뢰는 이 판에 없다.
	for c: Control in [host.hud.stage_label.get_parent(), host.hud.score_label, host.hud.trust_mark]:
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
	AimRun.add("secs", delta)
	_let_in(delta)
	_talk(delta)

# ─── 적 ───

func _put(enemies: Dictionary) -> void:
	for kind: String in enemies:
		for entry: Variant in enemies[kind]:
			var e := host.waves._spawn_enemy(int(StageWaves.KIND_IDS[kind]), MapData.enemy_pos(entry), -1, -1, false, false, MapData.enemy_traits(entry)) as Enemy
			if kind == "shield":
				AimShield.give(e)
			e.killed.connect(_on_killed.bind(e))

func _on_killed(_where: Vector2, e: Enemy) -> void:
	if not e.behavior.blew_up():
		AimRun.add("kills")

# 요원이 선을 넘으면 바닥에 예고를 띄우고, 조금 뒤에 적을 들인다. 이렇게 들어온 적은 처음부터 요원을 쫓는다.
func _let_in(delta: float) -> void:
	var x: float = host.player.global_position.x
	for g: Array in _late.duplicate():
		if is_inf(g[2]):
			if x < float(g[0]):
				continue
			g[2] = WARN
			for kind: String in g[1]:
				for entry: Variant in g[1][kind]:
					host.waves._new_wave_telegraph(WARN, MapData.enemy_pos(entry))
			SfxPlayer.play("hatch_open", 0.0, 1.0, "guards_in")
			continue
		g[2] = float(g[2]) - delta
		if float(g[2]) <= 0.0:
			_late.erase(g)
			_came += 1
			_put(g[1])

# ─── 켜고 끄기 ───

func flip() -> void:
	AimRun.on = not AimRun.on
	SfxPlayer.play("ui_confirm" if AimRun.on else "ui_cancel")
	_plate.follow()

# ─── 사격 세기 ───
# 여러 갈래로 나가도 방아쇠를 당긴 것이 한 번이면 한 번으로 센다. 한 갈래라도 적에게 박히면 맞은 것이다.

func _on_child(n: Node) -> void:
	var b := n as Bullet
	if b == null:
		return
	var now: int = (host.player as Player).shots_fired
	if now != _volley:
		_volley = now
		AimRun.add("shots")
	b.tree_exiting.connect(_on_spent.bind(b, now, AimRun.on))

func _on_spent(b: Bullet, volley: int, aim: bool) -> void:
	if b.hit_enemies.is_empty() or b.has_meta("stopped") or _landed.has(volley):
		return
	_landed[volley] = true
	AimRun.add("landed", 1.0, aim)

# ─── 쓰러짐과 끝 ───

func fall() -> bool:
	if not falling:
		falling = true
		AimRun.add("falls")
		host.subtitles.hush()
		# 맞은 순간 가장자리에 도는 붉은 빛은 느려진 동안 함께 늘어난다. 자주 쓰러지는 판이라 걷어 낸다.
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
	AimRun.rewind()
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

# 출구에 닿았다. 본편의 방 옮기기(StageClear._begin_segment_transition)와 같은 차례로 떠난다.
func finish() -> bool:
	host.subtitles.hush()
	GameState.restrict_combat_input = true
	(host.player as Player).clear_protect = true
	for o in host.get_tree().get_nodes_in_group("exp_orb"):
		if not o.is_queued_for_deletion() and not o.get("placed"):
			o.set("spawn_anim_t", 1.0)
			o.set("attract_range", 999999.0)
	SfxPlayer.play("hatch_open")
	_walk_on()
	return true

func _walk_on() -> void:
	if not AimRun.is_last():
		var r: Dictionary = AimRooms.ROOMS[AimRun.at + 1]
		RoomPages.open(RoomPages.needs(str(r["route"]), int(r["seg"])))     # 화면이 어두워지는 동안 다음 방의 그림을 푼다
	if not await host.stage_clear._leave(0.55):
		return
	for o in host.get_tree().get_nodes_in_group("exp_orb"):
		if not o.is_queued_for_deletion() and not o.get("placed"):
			o.call("_collect")
	if not await until_calm():
		return
	if AimRun.is_last():
		_go("end")
	else:
		AimRun.enter(AimRun.at + 1)
		_go("next")

# 재는 도구는 다음 방을 스스로 연다. 여기서 장면을 바꾸면 도구가 함께 사라진다.
func _go(what: String) -> void:
	AimRun.want = what
	if GameState.bot_headless:
		return
	if what == "end":
		(Trial.live as AimTrial).over()
	else:
		SceneRouter.go(host.get_tree(), SceneRouter.STAGE)

# ─── VEIL 의 말 ───
# 한 판에 많아야 넷이다. 조준을 켜고 끄는 데 따라 할 말이 달라지는 자리는 그때의 상태로 고른다.

func _talk(delta: float) -> void:
	_hush = maxf(0.0, _hush - delta)
	if _hush > 0.0 or _t < 0.7:
		return
	if AimRun.at == 0 and AimRun.on:
		_say("hello", "총구는 제가 돌리겠습니다. 요원은 멈추지 말고 달리면서 쏘십시오.", 4.2)
	elif AimRun.at == 1 and _shield_ahead():
		_say("shield", "방패병은 앞이 막혀 있습니다. 뛰어넘으면서 위에서 쏘십시오." if AimRun.on
			else "방패병은 앞이 막혀 있습니다. 뛰어넘은 다음 돌아서서 등을 쏘십시오.", 4.2)
	elif AimRun.at == 2 and _came > 0:
		_say("rush", "경비가 앞뒤에서 함께 달려옵니다. 서 있지 말고 사이로 빠져나가십시오.", 4.0)
	elif not AimRun.on and _t > 1.5:
		_say("off", "총구를 돌리지 않겠습니다. 이제 총알은 똑바로만 나갑니다.", 3.6)

func _shield_ahead() -> bool:
	for n in host.get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e != null and e.behavior is AimShield and absf(e.global_position.x - host.player.global_position.x) < 560.0:
			return true
	return false

func _say(key: String, line: String, secs: float) -> void:
	if AimRun.told.has(key):
		return
	AimRun.told[key] = true
	_hush = secs + 0.8
	host.subtitles._show_veil_subtitle(line, secs, false, true)
