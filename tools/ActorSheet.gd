extends Node2D

# 인물 표. 인물 하나의 자세를 크게, 실제 크기로, 여러 배경 위에 한 장으로 찍는다.
#   python tools/hidden_desktop.py --timeout 60 --env ACTOR_OUT=<png> --env ACTOR_JOB=agent -- \
#       --path . --audio-driver Dummy --windowed --resolution 1280x720 --fixed-fps 60 --disable-vsync res://tools/ActorSheet.tscn
# ACTOR_BG 에 배경 사진 경로를 쉼표로 넘기면 아래쪽에 실제 크기로 얹어 본다. ACTOR_ZOOM 은 위쪽 줄의 배율이다.

# 주인 노드 흉내. 겉모습이 읽는 속성만 갖고 있다.
class Puppet extends Node2D:
	var velocity: Vector2 = Vector2.ZERO
	var facing: int = 1
	var dir: int = 1
	var ground: bool = true
	var hp: int = 3
	var dash_timer: float = 0.0
	var attack_cd: float = 0.0
	var _hide_k: float = 0.0
	var aim_up: bool = false
	var aim_tilt: float = 0.0
	var jumps_used: int = 0
	var _charging: bool = false
	var _grenade_charge: float = 0.0
	var gliding: bool = false
	var dead: bool = false
	var enemy_type: int = 0
	# 적의 종류별 행동이 들고 있는 것. 표에서는 인형이 행동 객체 노릇까지 한다.
	var behavior: Object = null
	var id: String = ""
	var flies: bool = false
	var state_timer: float = 0.0
	var shots: int = 0
	var crouching: bool = false
	var sprinting: bool = false
	var crowded: bool = false
	var gaze: float = 0.0
	var startled: bool = false
	var alert: bool = false
	var glared: bool = false
	var reels: bool = false
	var elite: bool = false
	var ace: bool = false
	var robot: bool = false
	var swarm: bool = false
	var shiny: bool = false
	var harmless: bool = false
	var aim_line: Line2D = null
	var aim_lock_point: Vector2 = Vector2.INF
	var fire_timer: float = 0.0
	var charging: bool = false
	var bomb_cd: float = 0.0
	var winding: bool = false
	var swinging: bool = false
	var _disguised: bool = false
	var _feigning: bool = false
	var skill_only: bool = false
	var aim_at: Vector2 = Vector2.INF
	# 보스가 읽는 것
	var phase: int = 1
	var intro_hold: bool = false
	var phase_freeze_t: float = 0.0
	var stall_t: float = 0.0
	var down: int = 0
	var falls: int = 0
	var waking: int = 0
	var bomb_telegraph_t: float = 0.0
	var self_destruct_active: bool = false
	var self_destruct_t: float = 0.0
	var _sweep_state: int = 0
	var _sweep_dir: int = 1
	# 거짓 VEIL이 읽는 것
	var state: int = 0
	var chapter: int = 1
	var _state_t: float = 0.0
	var _lid: float = 0.0
	var _gaze: Vector2 = Vector2.ZERO
	var _die_t: float = 0.0
	# 라이벌의 안테나 탑과 제어 코어의 받침이 읽는 것
	var powered: bool = true
	var small: bool = false
	var _boot_t: float = 1.0
	var _spin: float = 0.0
	var _collapsed: bool = false
	var _col_t: float = 0.0
	var _jolt_t: float = 0.0

	signal killed(at_position: Vector2)
	signal died

	func is_on_floor() -> bool:
		return ground

	func turn() -> int:
		return 0

const DT: float = 1.0 / 60.0

var zoom: float = 5.0
var tall: float = 60.0      # 위쪽 줄에서 바닥선 위로 비워 두는 높이(게임 픽셀). 보스는 더 높다

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.105, 0.125, 0.155))
	zoom = float(OS.get_environment("ACTOR_ZOOM")) if OS.get_environment("ACTOR_ZOOM") != "" else 5.0
	var job: String = OS.get_environment("ACTOR_JOB")
	var poses: Array = _poses(job)
	tall = float((poses[0] as Dictionary).get("tall", 60.0))
	_big_row(poses)
	_small_rows(poses)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("ACTOR_OUT"))
	print("[ACTOR] saved ", OS.get_environment("ACTOR_OUT"))
	get_tree().quit()

func _big_row(poses: Array) -> void:
	var half := ColorRect.new()
	half.color = Color(0.46, 0.50, 0.55)
	half.position = Vector2(0.0, 330.0)
	half.size = Vector2(1280.0, 60.0)
	half.visible = false
	add_child(half)
	var step: float = 1280.0 / float(poses.size())
	for i in poses.size():
		var pose: Dictionary = poses[i]
		var hold := Node2D.new()
		hold.position = Vector2(step * (float(i) + 0.5) + float(pose.get("dx", 0.0)) * zoom, tall * zoom + 16.0)
		hold.scale = Vector2(zoom, zoom)
		add_child(hold)
		var line := ColorRect.new()
		line.color = Color(0.30, 0.34, 0.40)
		line.position = Vector2(-step * 0.5 / zoom, 0.0)
		line.size = Vector2(step / zoom, 0.4)
		hold.add_child(line)
		if OS.get_environment("ACTOR_BOX") != "":
			var sz: Vector2 = pose.get("box", Vector2(28.0, 56.0))
			var r := ReferenceRect.new()
			r.border_color = Color(1.0, 0.3, 0.3, 0.5)
			r.border_width = 0.25
			r.editor_only = false
			r.position = Vector2(-sz.x * 0.5, -sz.y) if not pose.has("lift") else Vector2(-sz.x * 0.5, float(pose["lift"]) - sz.y * 0.5)
			r.size = sz
			hold.add_child(r)
		_actor(hold, pose, 1)

func _small_rows(poses: Array) -> void:
	var shots: PackedStringArray = OS.get_environment("ACTOR_BG").split(",", false)
	var y0: float = tall * zoom + 40.0
	var h: float = 720.0 - y0
	if shots.is_empty():
		return
	var w: float = 1280.0 / float(shots.size())
	for i in shots.size():
		# 경로|왼쪽 x|바닥 y : 사진에서 잘라 올 자리
		var part: PackedStringArray = shots[i].split("|")
		var img: Image = Image.load_from_file(part[0])
		if img == null:
			continue
		var gx: float = float(part[1]) if part.size() > 1 else 300.0
		var gy: float = float(part[2]) if part.size() > 2 else 600.0
		var tex := AtlasTexture.new()
		tex.atlas = ImageTexture.create_from_image(img)
		tex.region = Rect2(gx, gy - h * 0.72, w, h)
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.centered = false
		sp.position = Vector2(w * float(i), y0)
		add_child(sp)
		var n: int = mini(poses.size(), int(w / (58.0 if tall <= 60.0 else 190.0)))
		for k in n:
			var hold := Node2D.new()
			hold.position = Vector2(w * float(i) + w * (float(k) + 0.5) / float(n), y0 + h * 0.72)
			add_child(hold)
			_actor(hold, poses[k], -1 if k % 2 == 1 else 1)

func _actor(hold: Node2D, pose: Dictionary, side: int) -> void:
	var who := Puppet.new()
	hold.add_child(who)
	who.position.y = float(pose.get("lift", 0.0))
	who.enemy_type = int(pose.get("type", 0))
	for key: String in ["elite", "ace", "robot", "swarm"]:
		who.set(key, bool(pose.get(key, false)))
	who.shiny = bool(pose.get("shiny", false))
	who.skill_only = bool(pose.get("skill_only", false))
	var maker: String = pose["make"]
	who.id = maker.trim_prefix("build_")
	who.behavior = who
	var art: GDScript = load("res://scripts/CharacterArt.gd") as GDScript
	var rig: Node2D = art.call(maker, who)
	if pose.has("skills"):
		CharacterArt.attach_player_skill_parts(rig.get_node("Torso"), pose["skills"])
	rig.scale = Vector2(float(side), 1.0)
	who.facing = side
	who.dir = side
	if pose.has("aim"):
		# 저격수가 겨누는 선. 주인이 하듯 부모 좌표로 두 점을 준다.
		var ln := Line2D.new()
		var tgt: Vector2 = pose["aim"]
		ln.width = float(pose.get("aim_w", 2.0))
		ln.default_color = Color(1.0, 0.3, 0.3, 0.5)
		ln.visible = false
		hold.add_child(ln)
		ln.points = PackedVector2Array([Vector2(0.0, -20.0), who.global_position + Vector2(tgt.x * float(side), tgt.y)])
		who.aim_line = ln
		if bool(pose.get("lock", false)):
			who.aim_lock_point = ln.get_point_position(1)
	var script: Array = pose.get("script", [[30, {}]])
	for act in script:
		var n: int = act[0]
		var set_to: Dictionary = act[1]
		for key in set_to:
			var val: Variant = set_to[key]
			if val is Vector2 and str(key) == "velocity":
				var vv: Vector2 = val
				val = Vector2(vv.x * float(side), vv.y)
			who.set(str(key), val)
		for k in n:
			if act.size() > 2:
				who.velocity.y += float(act[2]) * DT
			if rig.has_method("advance"):
				rig.call("advance", DT)
			for t in ["attack_cd", "dash_timer"]:
				who.set(t, maxf(0.0, float(who.get(t)) - DT))
			if who._collapsed:
				who._col_t += DT
	if pose.has("dying"):
		# 쓰러짐은 주인에서 떨어져 나온 뒤의 일이라 직접 불러 준다.
		rig.set("_dying", 0.0)
		rig.set("_floor", rig.global_position.y)
		rig.set("_fell_forward", bool(pose.get("forward", false)))
		var steps: int = pose["dying"]
		for k in steps:
			rig.call("_pose_dying", float(k + 1) * DT, DT)
		rig.call("flush")
	if pose.has("tint"):
		rig.modulate = pose["tint"]
		if rig.has_method("advance"):
			rig.call("advance", 0.0)               # 비치는 정도를 보고 스스로 고쳐 그리는 몸이 있다(SentinelRig)
	rig.set_process(false)

func _with(base: Dictionary, script: Array) -> Dictionary:
	var out: Dictionary = base.duplicate()
	out["script"] = script
	return out

func _as_robot(pose: Dictionary, big: bool) -> Dictionary:
	var out: Dictionary = pose.duplicate()
	out.merge({"ace": true, "robot": true, "elite": big, "box": (pose["box"] as Vector2) * GuardRig.size_of(true, big), "tall": 78.0 if big else 66.0}, true)
	return out

# ── 자세 목록 ─────────────────────────────────────────────

func _poses(job: String) -> Array:
	var run := Vector2(240.0, 0.0)
	match job:
		"agent":
			return [
				{"make": "build_player", "script": [[40, {}]]},
				{"make": "build_player", "script": [[40, {}], [2, {"attack_cd": 0.42}]]},
				{"make": "build_player", "script": [[40, {"velocity": run}]]},
				{"make": "build_player", "script": [[47, {"velocity": run}]]},
				{"make": "build_player", "script": [[30, {"velocity": run}], [7, {"velocity": Vector2(240, -540), "ground": false}, 1400.0]]},
				{"make": "build_player", "script": [[30, {"velocity": run}], [38, {"velocity": Vector2(240, -540), "ground": false}, 1400.0]]},
				{"make": "build_player", "dx": -6.0, "script": [[30, {"velocity": run}], [6, {"velocity": Vector2(720, 0), "dash_timer": 0.18}]]},
			]
		"agent_run":
			var out: Array = []
			for i in 8:
				out.append({"make": "build_player", "script": [[40 + i * 3, {"velocity": run}]]})
			return out
		"agent_kit":
			var glide := Vector2(240.0, 200.0)
			var full := {"fire_boost": 3, "multishot": 3, "explosive": 3, "glide": 3, "dash_boost": 3, "shield": 3, "hp": 3}
			return [
				{"make": "build_player", "skills": {"fire_boost": 1, "explosive": 1, "hp": 1}, "script": [[40, {}]]},
				{"make": "build_player", "skills": {"fire_boost": 2, "multishot": 1, "shield": 2, "hp": 2, "dash_boost": 1}, "script": [[40, {}], [2, {"attack_cd": 0.42}]]},
				{"make": "build_player", "skills": full, "script": [[40, {}]]},
				{"make": "build_player", "skills": full, "script": [[40, {"velocity": run}]]},
				{"make": "build_player", "skills": {"glide": 1, "explosive": 2}, "script": [[30, {"velocity": glide, "ground": false, "gliding": true}]]},
				{"make": "build_player", "skills": full, "script": [[30, {"velocity": glide, "ground": false, "gliding": true}]]},
				{"make": "build_player", "skills": {"explosive": 2}, "script": [[20, {}], [14, {"_charging": true}]]},
				{"make": "build_player", "skills": {"dash_boost": 3}, "dx": -6.0, "script": [[30, {"velocity": run}], [6, {"velocity": Vector2(720, 0), "dash_timer": 0.18}]]},
			]
		"agent_more":
			return [
				{"make": "build_player", "script": [[40, {"_hide_k": 1.0}]]},
				{"make": "build_player", "script": [[40, {}], [3, {"hp": 2}]]},
				{"make": "build_player", "script": [[20, {"velocity": Vector2(0, 700), "ground": false}], [3, {"velocity": Vector2.ZERO, "ground": true}]]},
				{"make": "build_player", "script": [[20, {}], [14, {"_charging": true}], [4, {"_charging": false}]]},
				{"make": "build_player", "script": [[40, {"velocity": run}], [2, {"attack_cd": 0.42}]]},
				{"make": "build_player", "script": [[40, {}]], "dying": 14},
				{"make": "build_player", "script": [[40, {}]], "dying": 40},
			]
		"patrol":
			var bx := Vector2(36.0, 52.0)
			var walk := Vector2(70.0, 0.0)
			return [
				{"make": "build_patrol", "box": bx, "script": [[40, {}]]},
				{"make": "build_patrol", "box": bx, "script": [[40, {"velocity": walk}]]},
				{"make": "build_patrol", "box": bx, "script": [[50, {"velocity": walk}]]},
				{"make": "build_patrol", "box": bx, "script": [[40, {"state": 1}], [2, {"shots": 1}]]},
				{"make": "build_patrol", "box": bx, "script": [[40, {"state": 2}]]},
				{"make": "build_patrol", "box": bx, "script": [[40, {"state": 3, "velocity": Vector2(280, 0)}]]},
				{"make": "build_patrol", "box": bx, "script": [[40, {"state": 4}]]},
			]
		"robo":                      # 경비 로봇. robo_fight 는 싸우는 자세이고, big 과 big_fight 는 대형 로봇이다
			return _poses("patrol").map(func(d: Dictionary) -> Dictionary: return _as_robot(d, false))
		"robo_fight":
			return _poses("patrol_fight").map(func(d: Dictionary) -> Dictionary: return _as_robot(d, false))
		"big":
			return _poses("patrol").map(func(d: Dictionary) -> Dictionary: return _as_robot(d, true))
		"big_fight":
			return _poses("patrol_fight").map(func(d: Dictionary) -> Dictionary: return _as_robot(d, true))
		"guards":                    # 정찰병의 뼈대를 쓰는 다섯을 나란히 세운다
			var one: Dictionary = _poses("patrol_fight")[2]
			var rush := _with(one, one["script"])
			rush["swarm"] = true
			var aimer := _with(one, one["script"])
			aimer["ace"] = true
			rush["tall"] = 78.0
			return [rush, one, aimer, _as_robot(one, false), _as_robot(one, true)]
		"patrol_fight":
			var bf := Vector2(36.0, 52.0)
			return [
				{"make": "build_patrol", "box": bf, "script": [[40, {}], [5, {"startled": true}]]},
				{"make": "build_patrol", "box": bf, "script": [[40, {}], [18, {"startled": true}]]},
				{"make": "build_patrol", "box": bf, "script": [[40, {"alert": true}]]},
				{"make": "build_patrol", "box": bf, "script": [[46, {"alert": true, "velocity": Vector2(115, 0)}]]},
				{"make": "build_patrol", "box": bf, "script": [[46, {"alert": true, "velocity": Vector2(-115, 0)}]]},
				{"make": "build_patrol", "box": bf, "script": [[30, {"alert": true}], [13, {"crouching": true}]]},
				{"make": "build_patrol", "box": bf, "script": [[30, {"alert": true}], [12, {"velocity": Vector2(90, -300), "ground": false}]]},
			]
		"patrol_strike":
			var bs2 := Vector2(28.0, 40.0)
			var stand := [40, {"alert": true}]
			var lift := [24, {"state": 5, "winding": true}]
			var hit := {"state": 5, "winding": false, "swinging": true}
			return [
				{"make": "build_patrol", "box": bs2, "script": [stand]},
				{"make": "build_patrol", "box": bs2, "script": [stand, [6, {"state": 5, "winding": true}]]},
				{"make": "build_patrol", "box": bs2, "script": [stand, lift]},
				{"make": "build_patrol", "box": bs2, "script": [stand, lift, [2, hit]]},
				{"make": "build_patrol", "box": bs2, "script": [stand, lift, [6, hit]]},
				{"make": "build_patrol", "box": bs2, "script": [stand, lift, [6, hit], [10, {"state": 4, "swinging": false}]]},
				{"make": "build_patrol", "box": bs2, "script": [stand, lift, [6, hit], [40, {"state": 4, "swinging": false}]]},
			]
		"shield_fight":
			var bg := Vector2(40.0, 56.0)
			return [
				{"make": "build_shield", "type": 4, "box": bg, "dx": -4.0, "script": [[40, {}], [18, {"startled": true}]]},
				{"make": "build_shield", "type": 4, "box": bg, "dx": -4.0, "script": [[40, {}], [10, {"state": 1}]]},
				{"make": "build_shield", "type": 4, "box": bg, "dx": -4.0, "script": [[40, {}], [29, {"state": 1}]]},
				{"make": "build_shield", "type": 4, "box": bg, "dx": -6.0, "script": [[40, {}], [29, {"state": 1}], [12, {"state": 2, "velocity": Vector2(430, 0)}]]},
				{"make": "build_shield", "type": 4, "box": bg, "dx": -6.0, "script": [[40, {}], [29, {"state": 1}], [20, {"state": 2, "velocity": Vector2(430, 0)}]]},
				{"make": "build_shield", "type": 4, "box": bg, "dx": -6.0, "script": [[40, {}], [20, {"state": 2, "velocity": Vector2(430, 0)}], [8, {"state": 3, "velocity": Vector2.ZERO}]]},
				{"make": "build_shield", "type": 4, "box": bg, "dx": -6.0, "script": [[40, {}], [20, {"state": 2, "velocity": Vector2(430, 0)}], [40, {"state": 3, "velocity": Vector2.ZERO}]]},
			]
		"bomber_fight":
			var bk := Vector2(28.0, 40.0)
			return [
				{"make": "build_bomber", "type": 3, "box": bk, "script": [[40, {}], [18, {"startled": true}]]},
				{"make": "build_bomber", "type": 3, "box": bk, "script": [[42, {"velocity": Vector2(135, 0), "state": 1}]]},
				{"make": "build_bomber", "type": 3, "box": bk, "script": [[42, {"velocity": Vector2(210, 0), "state": 1, "sprinting": true}]]},
				{"make": "build_bomber", "type": 3, "box": bk, "script": [[50, {"velocity": Vector2(210, 0), "state": 1, "sprinting": true}]]},
				{"make": "build_bomber", "type": 3, "box": bk, "script": [[42, {"velocity": Vector2(210, 0), "state": 1, "sprinting": true}], [5, {"state": 2, "state_timer": 0.62, "sprinting": false, "velocity": Vector2(140, 0)}]]},
				{"make": "build_bomber", "type": 3, "box": bk, "script": [[42, {"velocity": Vector2(210, 0), "state": 1, "sprinting": true}], [10, {"state": 2, "state_timer": 0.7, "sprinting": false, "velocity": Vector2(140, 0)}], [24, {"state_timer": 0.12, "velocity": Vector2.ZERO}]]},
			]
		"sniper":
			var bs := Vector2(28.0, 40.0)
			return [
				{"make": "build_sniper", "type": 1, "box": bs, "dx": -4.0, "script": [[40, {}]]},
				{"make": "build_sniper", "type": 1, "box": bs, "dx": -4.0, "aim": Vector2(300, -28), "aim_w": 2.0, "script": [[40, {}]]},
				{"make": "build_sniper", "type": 1, "box": bs, "dx": -4.0, "aim": Vector2(300, 160), "aim_w": 4.5, "lock": true, "script": [[40, {}]]},
				{"make": "build_sniper", "type": 1, "box": bs, "dx": -4.0, "aim": Vector2(260, -240), "aim_w": 4.0, "script": [[40, {}]]},
				{"make": "build_sniper", "type": 1, "box": bs, "dx": -4.0, "script": [[40, {"velocity": Vector2(42, 0)}]]},
				{"make": "build_sniper", "type": 1, "box": bs, "dx": -4.0, "elite": true, "script": [[40, {}]]},
				{"make": "build_sniper", "type": 1, "box": bs, "script": [[40, {}]], "dying": 40},
			]
		"drone":
			var bd := Vector2(42.0, 32.0)
			return [
				{"make": "build_drone", "type": 2, "box": bd, "lift": -26.0, "script": [[40, {}]]},
				{"make": "build_drone", "type": 2, "box": bd, "lift": -26.0, "script": [[60, {"velocity": Vector2(110, 0)}]]},
				{"make": "build_drone", "type": 2, "box": bd, "lift": -26.0, "script": [[60, {"velocity": Vector2(-110, 0)}]]},
				{"make": "build_drone", "type": 2, "box": bd, "lift": -26.0, "script": [[40, {}], [6, {"bomb_cd": 1.6}]]},
				{"make": "build_drone", "type": 2, "box": bd, "lift": -26.0, "elite": true, "script": [[40, {}]]},
				{"make": "build_drone", "type": 2, "box": bd, "lift": -26.0, "script": [[40, {}]], "tint": Color(1.6, 1.6, 1.6)},
				{"make": "build_drone", "type": 2, "box": bd, "lift": -26.0, "script": [[40, {}]], "dying": 14},
				{"make": "build_drone", "type": 2, "box": bd, "lift": -26.0, "script": [[40, {}]], "dying": 40},
			]
		"bomber":
			var bb := Vector2(28.0, 40.0)
			return [
				{"make": "build_bomber", "type": 3, "box": bb, "script": [[40, {}]]},
				{"make": "build_bomber", "type": 3, "box": bb, "script": [[44, {"velocity": Vector2(58, 0)}]]},
				{"make": "build_bomber", "type": 3, "box": bb, "script": [[42, {"velocity": Vector2(93, 0), "state": 1}]]},
				{"make": "build_bomber", "type": 3, "box": bb, "script": [[52, {"velocity": Vector2(93, 0), "state": 1}]]},
				{"make": "build_bomber", "type": 3, "box": bb, "script": [[2, {"state": 2, "state_timer": 1.0}], [20, {"state_timer": 0.15}]]},
				{"make": "build_bomber", "type": 3, "box": bb, "elite": true, "script": [[40, {}]]},
				{"make": "build_bomber", "type": 3, "box": bb, "script": [[40, {}]], "dying": 40},
			]
		"shield":
			var bh := Vector2(40.0, 56.0)
			return [
				{"make": "build_shield", "type": 4, "box": bh, "script": [[40, {}]]},
				{"make": "build_shield", "type": 4, "box": bh, "script": [[44, {"velocity": Vector2(55, 0)}]]},
				{"make": "build_shield", "type": 4, "box": bh, "script": [[62, {"velocity": Vector2(55, 0)}]]},
				{"make": "build_shield", "type": 4, "box": bh, "elite": true, "script": [[40, {}]]},
				{"make": "build_shield", "type": 4, "box": bh, "script": [[40, {}]], "dying": 40},
			]
		"caller":
			var bc := Vector2(32.0, 48.0)
			return [
				{"make": "build_caller", "type": 6, "box": bc, "script": [[40, {}]]},
				{"make": "build_caller", "type": 6, "box": bc, "script": [[40, {"charging": true}]]},
				{"make": "build_caller", "type": 6, "box": bc, "script": [[44, {"velocity": Vector2(-95, 0)}]]},
				{"make": "build_caller", "type": 6, "box": bc, "script": [[52, {"velocity": Vector2(-95, 0)}]]},
				{"make": "build_caller", "type": 6, "box": bc, "script": [[40, {}]], "dying": 14},
				{"make": "build_caller", "type": 6, "box": bc, "script": [[40, {}]], "dying": 40},
			]
		"grenadier":
			var bg2 := Vector2(34.0, 52.0)
			return [
				{"make": "build_grenadier", "type": 7, "box": bg2, "script": [[40, {}]]},
				{"make": "build_grenadier", "type": 7, "box": bg2, "script": [[118, {}]]},
				{"make": "build_grenadier", "type": 7, "box": bg2, "script": [[40, {"velocity": Vector2(52, 0)}]]},
				{"make": "build_grenadier", "type": 7, "box": bg2, "script": [[56, {"velocity": Vector2(52, 0)}]]},
				{"make": "build_grenadier", "type": 7, "box": bg2, "elite": true, "script": [[40, {"alert": true}]]},
				{"make": "build_grenadier", "type": 7, "box": bg2, "script": [[40, {}]], "dying": 14},
				{"make": "build_grenadier", "type": 7, "box": bg2, "script": [[40, {}]], "dying": 40},
			]
		"grenadier_fight":
			var bg3 := Vector2(34.0, 52.0)
			var ready := [40, {"alert": true}]
			var wind := [30, {"state": 1}]
			return [
				{"make": "build_grenadier", "type": 7, "box": bg3, "script": [[40, {}], [16, {"startled": true}]]},
				{"make": "build_grenadier", "type": 7, "box": bg3, "script": [ready]},
				{"make": "build_grenadier", "type": 7, "box": bg3, "script": [ready, wind]},
				{"make": "build_grenadier", "type": 7, "box": bg3, "script": [ready, wind, [4, {"state": 2, "shots": 1}]]},
				{"make": "build_grenadier", "type": 7, "box": bg3, "script": [ready, wind, [15, {"state": 2, "shots": 1}]]},
				{"make": "build_grenadier", "type": 7, "box": bg3, "script": [ready, wind, [30, {"state": 2, "shots": 1}], [36, {"state": 0}]]},
				{"make": "build_grenadier", "type": 7, "box": bg3, "script": [ready, [50, {"crowded": true, "velocity": Vector2(-112, 0)}]]},
			]
		"fixtures":
			var bj := Vector2(44.0, 44.0)
			var bm := Vector2(28.0, 40.0)
			return [
				{"make": "build_jammer", "type": 5, "box": bj, "script": [[40, {}]]},
				{"make": "build_jammer", "type": 5, "box": bj, "script": [[90, {}]]},
				{"make": "build_jammer", "type": 5, "box": bj, "script": [[40, {}]], "dying": 40},
				{"make": "build_tutorial_dummy", "box": bm, "script": [[40, {}]]},
				{"make": "build_tutorial_dummy", "box": bm, "script": [[40, {}], [6, {"hp": 2}]]},
				{"make": "build_tutorial_dummy", "box": bm, "skill_only": true, "script": [[40, {}]]},
				{"make": "build_tutorial_dummy", "box": bm, "script": [[40, {}]], "dying": 40},
			]
		"sentinel":
			var q := {"make": "build_sentinel", "type": 0, "box": Vector2(95.0, 68.0), "lift": -84.0, "tall": 172.0}
			return [_with(q, [[60, {}]]), _with(q, [[60, {"bomb_telegraph_t": 0.4}]]), _with(q, [[60, {"phase": 2, "_sweep_state": 1}]]),
					_with(q, [[60, {"phase": 3, "_sweep_state": 2, "velocity": Vector2(640, 0)}]])]
		"hulk":
			var h := {"make": "build_sentinel", "type": 0, "box": Vector2(95.0, 68.0), "lift": -170.0, "tall": 330.0}
			return [_with(h, [[60, {}]]), _with(h, [[60, {"_sweep_state": 1, "_sweep_dir": -1}]]), _with(h, [[60, {"_sweep_state": 2, "_sweep_dir": -1, "velocity": Vector2(-640, 0)}]]),
					_with(h, [[60, {"phase": 2, "_sweep_state": 5}]]), _with(h, [[60, {"phase": 2, "_sweep_state": 6, "velocity": Vector2(-400, 1200)}]]), _with(h, [[60, {"phase": 2, "_sweep_state": 7}]])]
		"hulk_more":
			var h := {"make": "build_sentinel", "type": 0, "box": Vector2(95.0, 68.0), "lift": -170.0, "tall": 330.0}
			return [_with(h, [[60, {"phase": 3}]]), _with(h, [[60, {"phase": 3, "falls": 2, "down": 2, "stall_t": 2.0}]]), _with(h, [[60, {"phase": 3, "falls": 2, "bomb_telegraph_t": 0.4}]]),
					_with(h, [[60, {"phase": 2, "phase_freeze_t": 1.0}]]), _with(h, [[60, {"phase": 3, "falls": 2, "self_destruct_active": true}]]), _with(h, [[60, {"intro_hold": 1.0}]])]
		"sentinel_more":
			var q := {"make": "build_sentinel", "type": 0, "box": Vector2(95.0, 68.0), "lift": -84.0, "tall": 172.0}
			return [_with(q, [[60, {"intro_hold": true}]]), _with(q, [[60, {"phase": 2, "falls": 1, "down": 2, "stall_t": 2.0}]]), _with(q, [[60, {"phase": 3, "bomb_telegraph_t": 0.4}]]), _with(q, [[60, {"phase": 3, "self_destruct_active": true}]])]
		"dazzled":      # 탐조등을 얼굴에 받은 적. 서 있다가, 겨누다가, 방패를 세우고 있다가 눈을 가린다
			var lit := {"glared": true, "reels": true}
			return [
				{"make": "build_sniper", "type": 1, "script": [[40, {}], [40, lit]]},
				{"make": "build_sniper", "type": 1, "elite": true, "script": [[40, {}], [90, lit]]},
				{"make": "build_patrol", "script": [[40, {"alert": true}], [40, lit]]},
				{"make": "build_shield", "type": 4, "dx": -4.0, "script": [[40, {}]]},
				{"make": "build_shield", "type": 4, "dx": -4.0, "script": [[40, {"alert": true}], [6, lit.merged({"state": 3})]]},
				{"make": "build_shield", "type": 4, "dx": -4.0, "script": [[40, {"alert": true}], [40, lit.merged({"state": 3})]]},
			]
		"patrol_more":
			var bx2 := Vector2(36.0, 52.0)
			return [
				{"make": "build_patrol", "box": bx2, "elite": true, "script": [[40, {}]]},
				{"make": "build_patrol", "box": bx2, "elite": true, "script": [[40, {"state": 3, "velocity": Vector2(280, 0)}]]},
				{"make": "build_patrol", "box": bx2, "shiny": true, "tint": Color(1.0, 1.0, 1.0), "script": [[40, {}]]},
				{"make": "build_patrol", "box": bx2, "script": [[40, {}]], "tint": Color(1.6, 1.6, 1.6)},
				{"make": "build_patrol", "box": bx2, "script": [[40, {"state": 2}]], "tint": Color(1.6, 0.55, 0.55)},
				{"make": "build_patrol", "box": bx2, "script": [[40, {}]], "dying": 14},
				{"make": "build_patrol", "box": bx2, "script": [[40, {}]], "dying": 40},
				{"make": "build_patrol", "box": bx2, "script": [[40, {}]], "dying": 40, "forward": true},
			]
	return []
