class_name AgentRig
extends HumanRig

# 요원. 밝은 전투복에 검은 얼굴 가리개, 가슴에서 빛나는 푸른 장치.
# 밝은 몸은 어두운 시설에서 눈이 먼저 가게 하고, 검은 가리개와 총과 장화는 밝은 배경에서도 윤곽이 남게 한다.
# 총구는 판정과 같은 자리(앞으로 13, 발에서 위로 31)에 온다.

const SUIT := Color(0.755, 0.79, 0.84)          # 소매와 바지
const HOOD := Color(0.72, 0.755, 0.81)         # 두건과 옷자락
const SHELL := Color(0.86, 0.885, 0.915)           # 어깨 보호대
const VEST := Color(0.36, 0.40, 0.49)         # 조끼
const DARK := Color(0.195, 0.215, 0.28)          # 장갑, 띠
const BOOT := Color(0.33, 0.365, 0.45)
const GEAR := Color(0.55, 0.595, 0.68)            # 장비
const CORE := Color(0.42, 0.80, 1.0)
const VISOR := Color(0.52, 0.94, 1.0)

const HOT := Color(1.0, 0.56, 0.18)
const REVIVE := Color(0.35, 0.95, 0.60)

const MUZZLE := Vector2(13.0, -31.0)
const GUN_LEN: float = 9.6           # 손잡이에서 총구까지. 사격 강화로 총신이 길어져도 겨누는 기준은 이 길이다
const WING_NEAR: int = X1
const WING_FAR: int = X2

const PART_SKILLS: Array = ["fire_boost", "multishot", "explosive", "glide", "dash_boost", "shield", "hp"]
var tiers: Dictionary = {}
var _air: float = 0.0
var _dash: float = 0.0
var _hide: float = 0.0
var _aim: float = 0.0
var _kick: float = 0.0
var _run: float = 0.0
var _land: float = 0.0
var _hop: float = 0.0
var _turn: float = 0.0
var _side: float = 1.0
var _was_ground: bool = true
var _fall: float = 0.0
var _cd: float = 0.0
var _since: float = 9.0
var _wave: float = 0.0
var _glide: float = 0.0
var _jet: float = 0.0
var _windup: float = 0.0
var _throw: float = 0.0
var _was_charging: bool = false
var _down: float = -1.0             # 0 이상이면 쓰러지는 중(실제 시간)
static var _to_warm: Array = ["patrol", "sniper", "drone", "bomber", "shield", "grenadier", "caller", "jammer"]
var _glide_pose: Stance = Stance.new()
var _throw_pose: Stance = Stance.new()
var _dash_pose: Stance = Stance.new()
var _hide_pose: Stance = Stance.new()

func _init() -> void:
	keep_scale = true
	edge_light = Vector3(0.62, 1.30, 2.00)
	_dash_pose.hip = Vector2(-1.0, -18.0)
	_dash_pose.lean = 1.02
	_dash_pose.head = -0.62
	_dash_pose.ff = Vector2(8.0, -4.0)
	_dash_pose.fa = 0.10
	_dash_pose.bf = Vector2(-25.0, -4.6)
	_dash_pose.ba = 0.95
	_dash_pose.gun = Vector2(6.5, 6.0)
	_dash_pose.ga = 0.12
	_hide_pose.hip = Vector2(-1.5, -14.0)
	_hide_pose.lean = 0.42
	_hide_pose.head = 0.10
	_hide_pose.ff = Vector2(5.0, 0.0)
	_hide_pose.bf = Vector2(-5.5, 0.0)
	_hide_pose.ba = 0.55
	_hide_pose.gun = Vector2(4.5, 6.5)
	_hide_pose.ga = 0.75
	_glide_pose.hip = Vector2(-2.0, -25.5)
	_glide_pose.lean = 0.42
	_glide_pose.head = -0.20
	_glide_pose.ff = Vector2(-4.0, -6.0)
	_glide_pose.fa = 0.95
	_glide_pose.bf = Vector2(-11.0, -9.0)
	_glide_pose.ba = 1.25
	_glide_pose.gun = Vector2(6.4, 7.4)
	_glide_pose.ga = 0.30
	# 수류탄을 어깨 뒤로 당긴 자세. 뒤쪽 손이 던지고 앞쪽 손은 총을 내려 잡는다.
	_throw_pose.lean = -0.16
	_throw_pose.gun = Vector2(4.0, 10.6)
	_throw_pose.ga = 0.95
	_throw_pose.off = Vector2(-12.5, -6.0)
	_throw_pose.two = 0.0

func mount(parent: Node2D, key: String) -> ActorRig:
	super.mount(parent, key)
	if parent.has_signal("died"):
		parent.connect("died", func() -> void: _down = 0.0)
	if parent.has_signal("revived"):
		parent.connect("revived", func() -> void:
			_down = -1.0
			_drop = null)
	return self

func _process(delta: float) -> void:
	super._process(delta)
	if not _to_warm.is_empty() and clock > 0.25:
		_warm_next()

# 적의 몸은 처음 나오는 순간에 그려진다. 폰에서는 싸우는 도중에 화면이 멈칫할 수 있어서, 무대가 열린 직후에
# 한 프레임에 하나씩 미리 그려 둔다. 게임을 켠 뒤 한 번만 한다.
func _warm_next() -> void:
	var key: String = str(_to_warm.pop_front())
	match key:
		"patrol": ActorRig.warm(GuardRig.new(), key)
		"sniper": ActorRig.warm(SniperRig.new(), key)
		"drone": ActorRig.warm(DroneRig.new(), key)
		"bomber": ActorRig.warm(BomberRig.new(), key)
		"shield": ActorRig.warm(ShieldRig.new(), key)
		"grenadier": ActorRig.warm(GrenadierRig.new(), key)
		"caller": ActorRig.warm(CallerRig.new(), key)
		"jammer": ActorRig.warm(JammerRig.new(), key)

# 스킬에 따라 장비를 바꿔 그린다. 같은 조합은 한 번 그린 메시를 다시 쓴다.
func wear(skills: Dictionary) -> void:
	var kit: String = ""
	for id in PART_SKILLS:
		tiers[id] = int(skills.get(id, 0))
		kit += str(tiers[id])
	var key: String = "agent" if int(kit) == 0 else "agent" + kit
	if key != _key:
		_key = key
		repaint(key)

func tier(id: String) -> int:
	return int(tiers.get(id, 0))

# 대시 잔상. 지금 자세 그대로 하늘색 실루엣을 남긴다.
func leave_ghost(parent: Node, col: Color, life: float) -> void:
	if parent == null or not is_inside_tree():
		return
	var g := MeshInstance2D.new()
	g.name = "DashGhost"
	g.mesh = body.mesh
	var m := mat.duplicate() as ShaderMaterial
	m.set_shader_parameter("solid", Color(col.r, col.g, col.b, 0.88))
	m.set_shader_parameter("edge_col", Color(col.r, col.g, col.b, 0.0))
	g.material = m
	g.z_index = 1
	g.modulate.a = col.a
	parent.add_child(g)
	g.global_transform = global_transform
	# 물리 보간이 켜져 있어 리셋 없이는 첫 프레임이 원점에서 보간돼 공중에 그려진다.
	g.reset_physics_interpolation()
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, life)
	tw.tween_callback(g.queue_free)

func _paint(p: ActorPainter) -> void:
	_paint_wing(p, WING_FAR, 0.74)
	_paint_arm(p, UARM_B, FARM_B, 0.74)
	_paint_grenade(p)
	_paint_leg(p, THIGH_B, SHIN_B, FOOT_B, 0.74)
	_paint_tail(p)
	_paint_pack(p)
	_paint_wing(p, WING_NEAR, 1.0)
	_paint_leg(p, THIGH_F, SHIN_F, FOOT_F, 1.0)
	_paint_torso(p)
	_paint_head(p)
	_paint_gun(p)
	_paint_arm(p, UARM_F, FARM_F, 1.0)

# ── 3D 로 구운 몸 (assets/baked/actors/agent_*.webp) ──────

func _sheet() -> String:
	return "agent"

# 깊이(보는 쪽이 양수)는 그늘에 쓴다. 앞에 있는 팔과 총이 그 뒤의 몸통과 다리에 그늘을 드리운다.
func _paint_baked(p: BakedPainter) -> void:
	p.bone = SHADE
	p.shade(Vector2(0.0, 0.7), 22.0, 3.4, 0.80)
	_bake_wing(p, WING_FAR, -7.0)
	p.part("sleeve", UARM_B, FARM_B, uarm, -5.5, 1.8)
	p.part("palm", FARM_B, HAND_B, farm, -4.0, 1.2)
	p.bone = X3
	p.part("frag", X3, -1, 0.0, -3.5)
	p.part("leg_far", THIGH_B, SHIN_B, thigh, -4.5)
	p.part("boot", SHIN_B, FOOT_B, shin, -4.5, 1.6)
	_bake_jet(p, SHIN_B, -4.6)
	p.part("tail", TAIL, X0, 5.2, -3.0, 2.4)
	p.part("pack", CHEST, -1, 0.0, -2.5)
	if tier("shield") > 0:
		p.part("revive%d" % tier("shield"), CHEST, -1, 0.0, -2.4)
	_bake_wing(p, WING_NEAR, -1.5)
	p.part("torso", CHEST, HIP, 0.0, 0.0, 3.4, true)
	if tier("hp") >= 2:
		p.part("cuirass", CHEST, -1, 0.0, 1.0, 0.0, true)
	if tier("explosive") > 0:
		p.part("sash", CHEST, -1, 0.0, 1.2, 0.0, true)
	p.part("leg", THIGH_F, SHIN_F, thigh, 3.0, 2.6, true)
	p.part("boot", SHIN_F, FOOT_F, shin, 3.1, 1.6, true)
	if tier("hp") >= 2:
		p.part("cuisse", THIGH_F, -1, 0.0, 3.4, 0.0, true)
	_bake_jet(p, SHIN_F, 3.6)
	p.part("belt", HIP, -1, 0.0, 3.8, 0.0, true)
	for i in tier("explosive"):
		p.part_at("frag", HIP, Vector2(-4.6 + 3.4 * float(i), 0.6), 4.2, true)
	p.part("head", HEAD, -1, 0.0, 1.5, 0.0, true)
	if tier("hp") >= 3:
		p.part("casque", HEAD, -1, 0.0, 1.8, 0.0, true)
	p.part("cowl", CHEST, -1, 0.0, 2.2, 0.0, true)
	p.part("core", CHEST, -1, 0.0, 3.4)
	p.part("gun%d%d" % [tier("fire_boost"), tier("multishot")], GUN, -1, 0.0, 5.0, 0.0, true)
	p.part("tips", TIPS, -1, 0.0, 5.6)
	p.part("sleeve", UARM_F, FARM_F, uarm, 6.4, 1.8, true)
	if tier("hp") >= 1:
		p.part("bracer", FARM_F, -1, 0.0, 6.6, 0.0, true)
	p.part("grip", FARM_F, HAND_F, farm, 7.0, 1.2, true)
	p.part("pauldron_big" if tier("hp") >= 1 else "pauldron", UARM_F, -1, 0.0, 7.4, 0.0, true)
	_bake_lights(p)

func _bake_wing(p: BakedPainter, bone_id: int, z: float) -> void:
	var g: int = tier("glide")
	if g <= 0:
		return
	p.part("wing%d" % mini(g, 2), bone_id, -1, 0.0, z)
	if g >= 3:
		p.bone = bone_id
		p.chan = 3
		p.flare([Vector2(-13.0, 0.1), Vector2(-18.5, -1.2), Vector2(-29.5, 2.1), Vector2(-20.0, 3.7)], Vector2(-17.0, 0.0),
				Color(0.70, 0.94, 1.0, 0.75), Color(0.30, 0.70, 1.0, 0.0))
		p.chan = 0

func _bake_jet(p: BakedPainter, shin_id: int, z: float) -> void:
	var j: int = tier("dash_boost")
	if j <= 0:
		return
	p.part("jet%d" % j, shin_id, -1, 0.0, z)
	p.bone = shin_id
	p.chan = 2
	var r: float = 1.3 + 0.35 * float(j)
	var fire: float = 5.0 + 2.5 * float(j)
	p.flare([Vector2(-2.0, 11.4), Vector2(-2.2, 13.6), Vector2(-3.4 - r * 0.6, 11.6 + fire), Vector2(-4.4 - r * 0.7, 13.2), Vector2(-4.6 - r * 0.5, 11.2)],
			Vector2(-3.4, 12.4), Color(0.82, 0.97, 1.0, 0.95), Color(0.30, 0.72, 1.0, 0.0))
	p.glow(Vector2(-3.4, 12.2), 4.5 + r, 5.5 + r, Color(CORE.r, CORE.g, CORE.b, 0.45))
	p.chan = 0

# 가슴 장치와 바이저와 배낭에서 번지는 빛
func _bake_lights(p: BakedPainter) -> void:
	p.bone = CHEST
	p.glow(Vector2(7.0, -9.0), 46.0, 38.0, Color(0.16, 0.52, 0.70, 0.13), 2.0)
	p.glow(Vector2(4.6, -11.6), 8.5, 8.5, Color(CORE.r * 0.7, CORE.g, CORE.b, 0.42), 2.4)
	p.bone = HEAD
	p.glow(Vector2(4.6, -6.0), 7.0, 4.6, Color(VISOR.r * 0.7, VISOR.g, VISOR.b, 0.42), 2.4)
	var fb: int = tier("fire_boost")
	if fb >= 1:
		var hot: Color = CORE if fb >= 3 else HOT
		p.bone = GUN
		p.glow(Vector2(GUN_LEN + (3.0 if fb >= 1 else 0.0) + (2.6 if fb >= 3 else 0.0) - 1.4, -1.8), 4.6, 3.8, Color(hot.r, hot.g, hot.b, 0.45))
	if tier("shield") > 0:
		p.bone = CHEST
		p.glow(Vector2(-6.6, -15.6), 5.0, 5.0, Color(REVIVE.r, REVIVE.g, REVIVE.b, 0.40), 2.2)

func _dress_baked() -> void:
	# [뼈, 막대의 두 끝(뼈의 y 축. 100 을 더한 뼈는 x 축), 굵기], 깊이
	mat.set_shader_parameter("bars", PackedVector4Array([
		Vector4(UARM_F, -0.5, 7.8, 2.1), Vector4(FARM_F, 0.0, 7.6, 1.8), Vector4(100 + GUN, -4.0, 8.0, 1.5), Vector4(HEAD, -7.5, -2.0, 4.3),
		Vector4(THIGH_F, 0.5, 12.0, 2.9), Vector4(SHIN_F, 0.0, 11.0, 2.1), Vector4(CHEST, -14.0, -3.0, 4.0), Vector4(0, 0, 0, 0)]))
	mat.set_shader_parameter("bar_z", PackedVector4Array([Vector4(6.4, 6.6, 5.0, 1.5), Vector4(3.0, 3.0, 0.0, 0.0)]))
	mat.set_shader_parameter("worn_p", PackedVector4Array([Vector4(CHEST, 5.2, -11.6, 5.5), Vector4(HEAD, 5.2, -6.0, 4.0)]))
	mat.set_shader_parameter("worn_c", PackedVector4Array([Vector4(0.30, 0.95, 1.35, 11.0), Vector4(0.30, 1.05, 1.15, 7.0)]))

func _paint_leg(p: ActorPainter, t: int, s: int, ft: int, tone: float) -> void:
	var front: bool = tone >= 1.0
	p.tone = tone
	p.sep = 0.5 if front else 0.0
	p.cloth()
	p.bone = s
	p.limb(Vector2(0.0, 0.0), Vector2(-0.3, shin - 1.5), 2.35, 1.6, SUIT)
	p.bone = t
	p.limb(Vector2(0.0, 0.2), Vector2(0.0, thigh), 3.3, 2.35, SUIT)
	# 장화. 발목 위까지 올라온다.
	p.bone = s
	p.shape(p.smooth([Vector2(-2.1, 6.2), Vector2(1.7, 5.6), Vector2(1.8, 9.0), Vector2(2.0, 12.4), Vector2(-2.3, 12.4), Vector2(-2.2, 9.0)], 3), BOOT)
	p.bone = ft
	p.sep = 0.0
	p.shape(p.smooth([Vector2(-2.3, -2.6), Vector2(1.8, -2.7), Vector2(3.0, -0.5), Vector2(5.0, 0.2),
			Vector2(5.8, 1.5), Vector2(5.4, 2.4), Vector2(0.4, 2.45), Vector2(-2.5, 2.4), Vector2(-2.9, 0.4)], 3), BOOT)
	# 무릎 보호대와 허벅지 띠
	p.outline = false
	p.bone = s
	p.plate(0.8)
	p.sep = 0.4 if front else 0.0
	p.shape(p.smooth([Vector2(-0.6, -1.7), Vector2(1.9, -1.9), Vector2(3.0, 0.4), Vector2(2.4, 3.2), Vector2(0.4, 3.0)], 3), GEAR.lightened(0.12))
	p.sep = 0.0
	if front:
		p.bone = t
		p.cloth(0.5)
		p.shape(p.box(-3.0, 4.6, 2.9, 6.2, 0.3), DARK)
		p.plate(0.6)
		p.shape(p.box(-1.6, 3.4, 1.3, 7.6, 0.6), VEST)
	if tier("hp") >= 2:
		p.bone = t
		p.plate(0.8, Vector2(0.2, -0.2))
		p.sep = 0.4
		p.shape(p.smooth([Vector2(0.4, 0.8), Vector2(3.2, 1.2), Vector2(3.4, 6.2), Vector2(2.4, 9.4), Vector2(0.4, 8.6)], 3), SHELL)
		p.sep = 0.0
	p.outline = true
	p.tone = 1.0
	var jet: int = tier("dash_boost")
	if jet > 0:
		# 발목 분사구. 불길은 움직일 때만 켜진다(빛 채널 2).
		p.bone = s
		p.tone = tone
		p.plate(0.7)
		var r: float = 1.3 + 0.35 * float(jet)
		p.shape(p.rounded([Vector2(-1.4, 5.6), Vector2(-3.0 - r * 0.6, 6.2), Vector2(-3.6 - r * 0.7, 10.6), Vector2(-1.5, 10.8)], 0.6), GEAR)
		p.tone = 1.0
		p.outline = false
		p.chan = 2
		var fire: float = 5.0 + 2.5 * float(jet)
		p.flare([Vector2(-1.8, 10.6), Vector2(-2.0, 13.0), Vector2(-3.2 - r * 0.6, 10.8 + fire), Vector2(-4.2 - r * 0.7, 12.6), Vector2(-4.0 - r * 0.7, 10.4)],
				Vector2(-2.9, 11.6), Color(0.82, 0.97, 1.0, 0.95), Color(0.30, 0.72, 1.0, 0.0))
		p.glow(Vector2(-3.0, 11.6), 4.5 + r, 5.5 + r, Color(CORE.r, CORE.g, CORE.b, 0.45))
		p.chan = 0
		p.outline = true

func _paint_arm(p: ActorPainter, u: int, a: int, tone: float) -> void:
	var front: bool = tone >= 1.0
	p.tone = tone
	p.sep = 0.55 if front else 0.0
	p.cloth()
	p.bone = u
	p.limb(Vector2(0.0, 0.0), Vector2(0.0, uarm), 2.25, 1.85, SUIT)
	p.bone = a
	p.limb(Vector2(0.0, 0.0), Vector2(0.0, farm - 1.2), 1.9, 1.5, SUIT)
	p.sep = 0.0
	p.shape(p.smooth([Vector2(-1.6, farm - 2.6), Vector2(1.6, farm - 2.7), Vector2(1.8, farm + 0.6), Vector2(0.2, farm + 1.7),
			Vector2(-1.6, farm + 0.8)], 3), DARK)
	p.bone = u
	p.plate(0.9)
	p.sep = 0.45 if front else 0.0
	if tier("hp") >= 1:
		# 체력 강화. 어깨판이 두 겹이 되고 팔뚝에도 판을 댄다.
		p.shape(p.rounded([Vector2(-3.1, 1.6), Vector2(3.1, 1.4), Vector2(2.5, 5.6), Vector2(-2.4, 5.8)], 0.9), GEAR)
		p.shape(p.smooth([Vector2(-3.4, 1.6), Vector2(-3.6, -1.6), Vector2(-0.9, -3.8), Vector2(2.4, -3.1), Vector2(3.6, 0.2), Vector2(2.8, 3.0), Vector2(-1.6, 3.2)], 3), SHELL)
		p.bone = a
		p.shape(p.smooth([Vector2(-0.6, 0.4), Vector2(-2.6, 1.0), Vector2(-2.4, farm - 3.4), Vector2(-0.6, farm - 2.8)], 3), SHELL)
		p.bone = u
	else:
		p.shape(p.smooth([Vector2(-2.5, 1.0), Vector2(-2.7, -1.4), Vector2(-0.5, -2.8), Vector2(2.0, -2.1), Vector2(2.6, 0.6),
				Vector2(1.5, 3.4), Vector2(-1.3, 3.3)], 3), SHELL)
	p.sep = 0.0
	p.tone = 1.0

# 던질 때만 뒤쪽 손에 보이는 수류탄
func _paint_grenade(p: ActorPainter) -> void:
	p.bone = X3
	p.plate(0.8)
	p.disc(Vector2.ZERO, 2.1, 2.3, Color(0.78, 0.40, 0.14))
	p.outline = false
	p.lamp(Vector2(0.4, -0.4), 0.8, HOT, 5.0, 0.6)
	p.outline = true

# 활강 날개. 접으면 등에 붙은 칼집처럼 보이고, 활강하면 뒤로 펴진 곧은 날개가 된다. 뿌리가 원점이고 왼쪽(뒤)으로 뻗는다.
func _paint_wing(p: ActorPainter, bone_id: int, tone: float) -> void:
	var g: int = tier("glide")
	if g <= 0:
		return
	p.bone = bone_id
	p.tone = tone
	var l: float = 18.0 if g == 1 else 25.0
	var w: float = 4.6 if g == 1 else 6.0
	p.plate(0.8, Vector2(0.0, -0.25))
	p.sep = 0.4
	# 곧은 앞전, 비스듬한 뒷전. 판 두 장을 이어 붙였다.
	p.shape(p.rounded([Vector2(1.0, -1.2), Vector2(-l * 0.52, -w * 0.62), Vector2(-l * 0.60, w * 0.10), Vector2(-l * 0.22, w * 0.50), Vector2(1.0, 1.4)], 0.7), GEAR)
	p.shape(p.rounded([Vector2(-l * 0.44, -w * 0.62), Vector2(-l * 0.92, -w * 1.10), Vector2(-l, -w * 1.02), Vector2(-l * 0.78, -w * 0.10), Vector2(-l * 0.50, w * 0.14)], 0.5), SHELL.darkened(0.08))
	p.sep = 0.0
	p.outline = false
	p.stroke([Vector2(-1.0, 0.2), Vector2(-l * 0.40, -w * 0.16)], 0.8, DARK)
	p.disc(Vector2(0.2, 0.1), 1.5, 1.5, DARK)
	if g >= 2:
		p.lit()
		p.stroke([Vector2(-l * 0.55, w * 0.04), Vector2(-l * 0.77, -w * 0.18), Vector2(-l * 0.96, -w * 0.92)], 0.8, CORE.darkened(0.25))
	if g >= 3:
		p.chan = 3
		p.flare([Vector2(-l * 0.52, w * 0.02), Vector2(-l * 0.74, -w * 0.20), Vector2(-l * 1.18, w * 0.35), Vector2(-l * 0.80, w * 0.62)], Vector2(-l * 0.68, 0.0),
				Color(0.70, 0.94, 1.0, 0.75), Color(0.30, 0.70, 1.0, 0.0))
		p.chan = 0
	p.emit = 0.0
	p.outline = true
	p.tone = 1.0

# 허리 뒤로 늘어진 옷자락. 달리고 뛸 때 늦게 따라와 움직임을 읽게 한다.
func _paint_tail(p: ActorPainter) -> void:
	p.cloth(1.0)
	p.bone = X0
	p.shape(p.smooth([Vector2(-1.7, -0.9), Vector2(1.6, -0.9), Vector2(1.5, 2.6), Vector2(0.6, 6.4), Vector2(-0.5, 7.6), Vector2(-1.5, 3.4)], 3), HOOD.darkened(0.30))
	p.bone = TAIL
	p.shape(p.smooth([Vector2(-1.9, -0.8), Vector2(2.6, -1.4), Vector2(2.3, 2.4), Vector2(1.7, 5.6), Vector2(-1.7, 5.6), Vector2(-2.1, 2.0)], 3), HOOD.darkened(0.20))

func _paint_pack(p: ActorPainter) -> void:
	p.bone = CHEST
	p.plate(1.0)
	p.shape(p.rounded([Vector2(-3.6, -14.4), Vector2(-6.6, -13.4), Vector2(-7.4, -8.8), Vector2(-6.4, -5.6), Vector2(-3.2, -5.4)], 1.2), GEAR)
	p.outline = false
	p.lit()
	p.shape(p.box(-6.9, -11.6, -6.0, -8.2, 0.3), CORE.darkened(0.12))
	p.glow(Vector2(-6.6, -9.8), 3.2, 4.4, Color(CORE.r, CORE.g, CORE.b, 0.35))
	p.outline = true
	var sh: int = tier("shield")
	if sh > 0:
		# 비상 부활. 등 위쪽에 초록 등이 켜진 상자, 3단계는 고리가 둘린다.
		var k: float = 0.86 + 0.14 * float(sh)
		p.plate(0.8)
		p.shape(p.rounded([Vector2(-2.6, -18.2 * k + 1.2), Vector2(-7.4 * k, -17.4 * k + 1.0), Vector2(-7.8 * k, -13.0), Vector2(-3.0, -12.6)], 1.0), GEAR.darkened(0.2))
		if sh >= 3:
			p.outline = false
			p.lit()
			p.stroke([Vector2(-8.6, -17.2), Vector2(-9.8, -14.8), Vector2(-8.8, -12.6)], 0.8, REVIVE)
			p.outline = true
		p.lamp(Vector2(-5.6 * k, -15.0), 1.1 + 0.15 * float(sh), REVIVE, 4.6, 0.6)

func _paint_torso(p: ActorPainter) -> void:
	p.bone = HIP
	p.cloth(2.0)
	p.shape(p.smooth([Vector2(-3.9, -3.4), Vector2(3.4, -3.4), Vector2(3.8, 0.6), Vector2(1.0, 2.4), Vector2(-2.4, 2.4), Vector2(-4.3, 0.8)], 4), SUIT)
	p.bone = CHEST
	p.sep = 0.4
	p.cloth(2.4)
	p.shape(p.smooth([Vector2(-1.8, -17.0), Vector2(-4.7, -15.2), Vector2(-5.0, -10.4), Vector2(-3.6, -5.0), Vector2(-3.8, -1.6),
			Vector2(3.3, -1.4), Vector2(3.2, -5.0), Vector2(4.7, -9.6), Vector2(4.5, -13.8), Vector2(2.2, -17.0)], 4), VEST)
	p.sep = 0.0
	p.outline = false
	# 조끼 아래로 보이는 허리 옷감
	p.cloth(1.2)
	p.shape(p.smooth([Vector2(-3.6, -5.6), Vector2(3.1, -5.8), Vector2(3.4, -2.4), Vector2(-3.8, -2.4)], 3), HOOD)
	# 띠와 주머니
	p.plate(0.6)
	p.shape(p.box(-4.2, -3.5, 3.8, -1.4, 0.5), DARK)
	p.shape(p.box(-4.8, -3.8, -2.0, 0.4, 0.7), GEAR.darkened(0.22))
	p.shape(p.box(2.2, -3.2, 3.8, -0.2, 0.5), GEAR.darkened(0.22))
	var ex: int = tier("explosive")
	if ex > 0:
		# 폭발물. 어깨에서 허리로 두른 띠와 허리춤의 주황 수류탄이 단계만큼 늘어난다.
		p.stroke([Vector2(-3.8, -14.4), Vector2(-0.6, -9.4), Vector2(3.6, -4.4)], 1.6, DARK)
		for i in ex:
			var at := Vector2(-4.4 + 3.1 * float(i), -0.6)
			p.plate(0.8)
			p.outline = true
			p.disc(at, 1.75, 2.0, Color(0.80, 0.42, 0.15))
			p.outline = false
			p.lit()
			p.shape(p.box(at.x - 0.6, at.y - 2.6, at.x + 0.6, at.y - 1.7, 0.2), HOT)
	# 가슴 앞쪽 판과 푸른 장치. 앞으로 내밀어 팔이 총을 들어도 가려지지 않는다.
	p.outline = true
	p.plate(0.8, Vector2(0.25, -0.2))
	if tier("hp") >= 2:
		p.shape(p.smooth([Vector2(0.6, -15.2), Vector2(5.0, -14.8), Vector2(6.8, -11.4), Vector2(5.8, -7.0), Vector2(1.4, -6.8)], 4), SHELL.darkened(0.14))
	else:
		p.shape(p.smooth([Vector2(1.4, -14.6), Vector2(4.6, -14.2), Vector2(5.9, -11.4), Vector2(5.0, -8.4), Vector2(1.8, -8.4)], 4), GEAR)
	# 목깃
	p.cloth(1.3)
	p.shape(p.smooth([Vector2(-4.0, -17.4), Vector2(-0.4, -18.6), Vector2(3.4, -18.0), Vector2(4.4, -15.6), Vector2(1.0, -14.4), Vector2(-3.8, -14.8)], 3), HOOD)
	p.outline = false
	p.lamp(Vector2(4.3, -11.5), 1.55, CORE, 5.0, 0.62)
	p.outline = true

func _paint_head(p: ActorPainter) -> void:
	p.bone = HEAD
	p.push(Vector2(0.1, 0.0), 0.0, Vector2(0.92, 0.93))
	p.sep = 0.5
	p.cloth(3.2)
	# 두건. 뒤가 살짝 뾰족하고 목 뒤로 흘러내린다.
	p.shape(p.smooth([Vector2(2.8, -0.4), Vector2(-1.4, 0.6), Vector2(-4.7, -0.8), Vector2(-5.2, -4.4), Vector2(-5.5, -8.4), Vector2(-3.2, -11.2),
			Vector2(0.6, -11.7), Vector2(3.8, -10.4), Vector2(5.0, -7.6), Vector2(4.6, -3.2)], 5), HOOD)
	p.sep = 0.0
	# 검은 얼굴 가리개
	p.plate(1.0)
	p.shape(p.smooth([Vector2(1.6, -8.7), Vector2(4.5, -8.9), Vector2(5.9, -6.0), Vector2(5.0, -2.4), Vector2(3.2, -1.0), Vector2(1.0, -2.2), Vector2(0.3, -5.6)], 4), Color(0.05, 0.06, 0.09))
	p.outline = false
	p.stroke([Vector2(1.5, -9.0), Vector2(-0.3, -5.8), Vector2(0.7, -1.6)], 0.5, Color(0.86, 0.89, 0.93, 0.8))
	# 눈높이의 빛나는 띠
	p.lit()
	p.shape(p.smooth([Vector2(1.5, -6.5), Vector2(4.0, -6.8), Vector2(6.0, -5.9), Vector2(5.8, -4.8), Vector2(3.8, -5.3), Vector2(1.6, -5.3)], 3), VISOR)
	p.glow(Vector2(4.6, -5.7), 6.0, 4.2, Color(VISOR.r, VISOR.g, VISOR.b, 0.42), 2.2)
	p.outline = true
	if tier("hp") >= 3:
		# 체력 강화 3단계. 관자놀이를 덮는 판과 푸른 심, 눈 위의 챙.
		p.plate(0.8)
		p.sep = 0.4
		p.shape(p.rounded([Vector2(-3.4, -8.8), Vector2(0.4, -9.2), Vector2(0.0, -4.4), Vector2(-1.6, -2.4), Vector2(-3.8, -3.4)], 1.0), SHELL)
		p.shape(p.rounded([Vector2(0.4, -10.6), Vector2(4.6, -9.9), Vector2(6.2, -7.4), Vector2(1.2, -8.0)], 0.6), SHELL)
		p.sep = 0.0
		p.lamp(Vector2(-1.8, -6.2), 0.95, CORE, 3.6, 0.5)
	p.pop()

func _paint_gun(p: ActorPainter) -> void:
	p.bone = GUN
	var fb: int = tier("fire_boost")
	var ms: int = tier("multishot")
	var col := Color(0.30, 0.33, 0.395)
	var tip_x: float = GUN_LEN + (3.0 if fb >= 1 else 0.0) + (2.6 if fb >= 3 else 0.0)
	p.sep = 0.45
	p.plate(0.7)
	# 탄창과 손잡이
	p.shape(p.rounded([Vector2(1.9, -0.6), Vector2(4.0, -0.6), Vector2(4.8, 4.2), Vector2(2.8, 4.6)], 0.5), col.darkened(0.35))
	if ms >= 1:
		# 다중 사격. 위아래로 벌어진 보조 총열이 부채꼴을 미리 보여 준다.
		var spread: float = 1.7 if ms == 1 else 2.6
		p.stroke([Vector2(4.6, -2.6), Vector2(tip_x - 0.4, -1.8 - spread)], 1.3, col.darkened(0.2))
		p.stroke([Vector2(4.6, -1.0), Vector2(tip_x - 0.4, -1.8 + spread)], 1.3, col.darkened(0.2))
	# 총열
	p.shape(p.box(5.0, -2.7, tip_x, -0.9, 0.5), col.darkened(0.30))
	# 몸체
	p.shape(p.rounded([Vector2(-5.6, -2.7), Vector2(-3.0, -3.2), Vector2(5.4, -3.2), Vector2(5.8, -0.4), Vector2(-1.4, -0.1), Vector2(-5.8, 0.4)], 0.7), col)
	if fb >= 2:
		p.shape(p.disc_points(Vector2(3.4, 1.8), 2.5, 2.5), col.darkened(0.18))
	if fb >= 3:
		p.shape(p.rounded([Vector2(5.0, -3.6), Vector2(tip_x - 3.0, -3.3), Vector2(tip_x - 3.0, -0.3), Vector2(5.0, 0.0)], 0.6), col.lightened(0.06))
	p.sep = 0.0
	p.outline = false
	p.shape(p.box(-1.2, -4.2, 2.0, -3.0, 0.3), col.darkened(0.45))
	p.lit()
	p.shape(p.box(-3.6, -2.3, -1.8, -1.6, 0.2), CORE)
	if fb >= 1:
		var tip_col: Color = CORE if fb >= 3 else HOT
		p.shape(p.box(tip_x - 1.7, -2.9, tip_x - 0.5, -0.7, 0.2), tip_col)
		p.glow(Vector2(tip_x - 1.0, -1.8), 3.6, 3.0, Color(tip_col.r, tip_col.g, tip_col.b, 0.40))
	if fb >= 2:
		p.shape(p.box(0.6, -2.2, 4.2, -1.5, 0.2), HOT if fb == 2 else CORE)
	p.outline = true

func _pose(dt: float) -> void:
	if _down >= 0.0:
		# 사망 박자(Stage._play_death_beat)는 시간을 아주 느리게 돌린다. 쓰러지는 그림은 느려지지 않은 시간으로 진행해
		# 화면이 멈추기 전(약 0.9초)에 바닥에 닿게 한다.
		# 속도를 낮춘 바로 그 프레임의 dt 는 아직 낮추기 전 값이라, 그대로 나누면 0.33초를 건너뛴다. 그래서 한 번에 가는 시간을 묶는다.
		var real: float = minf(dt / maxf(Engine.time_scale, 0.02), 0.05)
		_down += real
		_pose_dying(_down * 0.62, real * 0.62)
		return
	var v: Vector2 = vel()
	var side: float = face()
	if side != _side:
		_side = side
		_turn = 1.0
		phase = fposmod(phase + 0.5, 1.0)
	var fwd: float = v.x * side
	var ground: bool = grounded()
	var speed: float = absf(fwd)
	_read_states(dt, v, ground)

	# 서 있기. 발을 벌리고 총구를 내린 낮은 준비 자세.
	var breath: float = sin(clock * 2.3)
	_g.hip = Vector2(-0.2, -24.2 + breath * 0.35)
	_g.lean = 0.07 + breath * 0.008
	_g.head = 0.0
	_g.ff = Vector2(6.0, 0.0)
	_g.fa = 0.0
	_g.bf = Vector2(-6.0, 0.0)
	_g.ba = 0.10
	_g.gun = Vector2(5.8, 9.4 + breath * 0.25)
	_g.ga = 0.62
	_g.two = 1.0
	# 달리기. 한 바퀴에 112픽셀을 가므로 초당 네 걸음쯤이다.
	_run = ease_to(_run, clampf(speed / 150.0, 0.0, 1.0) if ground else 0.0, 16.0, dt)
	if ground:
		stride_into(_g, true, fwd * dt, 112.0, _run)
	if _run > 0.01:
		var beat: float = cos(TAU * 2.0 * (phase - 0.125))
		var sway: float = cos(TAU * (phase - 0.125))
		_g.hip = _g.hip.lerp(Vector2(1.0, -23.6 + beat * 1.7), _run)
		_g.lean = lerpf(_g.lean, 0.27 + sway * 0.03, _run)
		_g.head = lerpf(_g.head, -0.10, _run)
		_g.gun = _g.gun.lerp(Vector2(6.2 + sway * 1.1, 8.4 - beat * 0.8), _run)
		_g.ga = lerpf(_g.ga, 0.30 + sway * 0.06, _run)

	# 공중. 올라갈 때는 앞무릎을 당기고, 내려올 때는 발을 뻗어 땅을 찾는다.
	var down: float = smoothstep(-260.0, 320.0, v.y)
	_a.hip = Vector2(0.4, lerpf(-26.0, -27.0, down))
	_a.lean = lerpf(0.20, 0.03, down) + clampf(speed / 240.0, 0.0, 1.0) * 0.10
	_a.head = lerpf(-0.12, 0.14, down)
	_a.ff = Vector2(lerpf(7.5, 4.6, down), lerpf(-10.5, -3.4, down))
	_a.fa = lerpf(0.35, 0.22, down)
	_a.bf = Vector2(lerpf(-6.0, -6.4, down), lerpf(-3.0, -8.4, down))
	_a.ba = lerpf(0.95, 1.05, down)
	_a.gun = Vector2(6.4, lerpf(8.6, 5.6, down))
	_a.ga = lerpf(0.42, 0.16, down)
	_a.two = 1.0

	st.copy(_g)
	st.toward(_a, _air)
	st.toward(_glide_pose, _glide)
	st.toward(_dash_pose, _dash)
	st.toward(_hide_pose, _hide)
	if _windup > 0.0 or _throw > 0.0:
		# 당겼다가 놓으면 팔이 앞으로 넘어간다. 다리는 하던 대로 둔다.
		var swing: float = 1.0 - _throw
		var arm: Vector2 = _throw_pose.off if _throw <= 0.0 else _throw_pose.off.lerp(Vector2(11.0, -3.0), 1.0 - swing * swing) if swing < 0.5 else Vector2(9.0, 4.0)
		var w: float = maxf(_windup, minf(_throw * 2.0, 1.0))
		st.lean = lerpf(st.lean, st.lean + (_throw_pose.lean if _throw <= 0.0 else 0.22), w)
		st.gun = st.gun.lerp(_throw_pose.gun, w)
		st.ga = lerpf(st.ga, _throw_pose.ga, w)
		st.off = arm
		st.two = lerpf(st.two, 0.0, w)

	# 겨눔. 총구를 판정 자리에 맞춘다. 몸이 어디 있든 총은 (13, -31) 을 향한다.
	if _aim > 0.0:
		var hipb: Vector2 = st.hip
		var sh: Vector2 = hipb + shoulder.rotated(st.lean)
		var want: Vector2 = MUZZLE - Vector2(GUN_LEN, -1.8) - sh + Vector2(-_kick * 2.6, -_kick * 0.6)
		st.gun = st.gun.lerp(want, _aim)
		st.ga = lerpf(st.ga, -_kick * 0.20, _aim)
		st.lean = lerpf(st.lean, st.lean + 0.03 - _kick * 0.07, _aim)
		st.head = lerpf(st.head, 0.06, _aim)
	# 맞으면 윗몸이 뒤로 젖혀지고, 돌아설 때는 잠깐 무게가 남는다.
	st.lean -= hurt * 0.34 + _turn * 0.22
	st.head -= hurt * 0.25
	st.hip += Vector2(-hurt * 1.6 - _turn * 1.0, _land * 5.2 + hurt * 0.8)
	st.gun.y += _land * 1.6
	solve()

	squash = Vector2(1.0 + _land * 0.07 - _hop * 0.05, 1.0 - _land * 0.07 + _hop * 0.05)
	show_flash(Vector2(GUN_LEN + (3.0 if tier("fire_boost") >= 1 else 0.0) + (2.6 if tier("fire_boost") >= 3 else 0.0), -1.8), _kick,
			Fx.PLAYER_SHOT, 22.5 + 1.5 * float(tier("fire_boost")))
	if _windup > 0.5 and _throw <= 0.0:
		put(X3, tip(FARM_B, Vector2(0.4, farm + 1.6)) if baked == "" else tip(HAND_B, Vector2(1.4, 3.2)), 0.0 if baked == "" else bone_angle(HAND_B), 1.0 if baked == "" else 1.2)
	else:
		hide_bone(X3)
	# 날개. 접으면 등을 따라 내려오고, 활강하면 뒤로 펴져 바람에 조금씩 흔들린다.
	var open: float = _glide * _glide * (3.0 - 2.0 * _glide)
	var flutter: float = sin(clock * 9.0) * 0.05 * open
	var hinge: Vector2 = tip(CHEST, Vector2(-5.6, -12.6))
	put(WING_NEAR, hinge, lerpf(-1.30, 0.30, open) + st.lean * (1.0 - open) + flutter, lerpf(0.62, 1.0, open))
	put(WING_FAR, hinge + Vector2(1.6, -0.8), lerpf(-1.12, 0.62, open) + st.lean * (1.0 - open) - flutter, lerpf(0.58, 0.94, open))
	glow.y = _jet * (0.92 + 0.08 * sin(clock * 41.0))
	glow.z = maxf(open, 0.25)
	# 옷자락. 가는 쪽 반대로, 떨어질 때는 위로 날린다.
	var drag: float = spring(clampf(fwd * 0.0030, -0.8, 1.15) + clampf(v.y * 0.0016, -0.45, 1.0), 150.0, 13.0, dt)
	var root_at: Vector2 = tip(CHEST, Vector2(-2.6, -1.6))
	put(TAIL, root_at, 0.12 + drag * 0.72)
	_wave = ease_to(_wave, drag, 9.0, dt)
	put(X0, tip(TAIL, Vector2(0.0, 5.2)), 0.10 + drag * 0.5 + _wave * 0.55 + sin(clock * 17.0) * 0.16 * clampf(absf(drag), 0.0, 1.0))

func _pose_dying(t: float, dt: float) -> void:
	super._pose_dying(t, dt)
	hide_bone(X3)
	# 코트 자락은 몸을 따라 눕는다. 바닥 밑으로 처지지 않게 가슴과 같은 각도까지 돌린다.
	var limp: float = bone_angle(CHEST) * lerpf(0.5, 1.04, clampf(t / 0.40, 0.0, 1.0))
	put(TAIL, tip(CHEST, Vector2(-1.0, -1.6)), limp)
	put(X0, tip(TAIL, Vector2(0.0, 5.2)), limp)
	var hinge: Vector2 = tip(CHEST, Vector2(-5.6, -12.6))
	put(WING_NEAR, hinge, bone_angle(CHEST) - 1.30, 0.62)
	put(WING_FAR, hinge, bone_angle(CHEST) - 1.12, 0.58)
	glow.y = 0.0

func _read_states(dt: float, v: Vector2, ground: bool) -> void:
	_turn = maxf(0.0, _turn - dt * 9.0)
	_land = maxf(0.0, _land - dt * 6.5)
	_hop = maxf(0.0, _hop - dt * 7.0)
	_kick = maxf(0.0, _kick - dt * 9.0)
	if ground and not _was_ground:
		_land = clampf(_fall / 720.0, 0.25, 1.0)
	elif not ground and _was_ground and v.y < -100.0:
		_hop = 1.0
	_was_ground = ground
	if not ground:
		_fall = maxf(v.y, 0.0)
	_air = ease_to(_air, 0.0 if ground else 1.0, 26.0 if ground else 18.0, dt)
	_dash = ease_to(_dash, 1.0 if f("dash_timer") > 0.0 else 0.0, 30.0 if f("dash_timer") > 0.0 else 14.0, dt)
	_hide = clampf(f("_hide_k"), 0.0, 1.0)
	var cd: float = f("attack_cd")
	if cd > _cd + 0.02:
		_kick = 1.0
		_since = 0.0
	_cd = cd
	_since += dt
	var glide_on: bool = b("gliding")
	_glide = clampf(_glide + (dt * 7.0 if glide_on else -dt * 5.0), 0.0, 1.0)
	var push: float = 1.0 if f("dash_timer") > 0.0 else clampf((v.length() - 60.0) / 180.0, 0.0, 1.0) * 0.4
	_jet = move_toward(_jet, push, dt * 9.0)
	var charging: bool = b("_charging")
	if _was_charging and not charging:
		_throw = 1.0
	_was_charging = charging
	_windup = ease_to(_windup, 1.0 if charging else 0.0, 22.0, dt)
	_throw = maxf(0.0, _throw - dt * 4.5)
	_aim = ease_to(_aim, 1.0 if _since < 0.9 else 0.0, 40.0 if _since < 0.9 else 7.0, dt)
