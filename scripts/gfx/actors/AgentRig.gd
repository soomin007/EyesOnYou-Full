class_name AgentRig
extends HumanRig

# 요원. 밝은 전투복에 검은 얼굴 가리개, 가슴에서 빛나는 푸른 장치.
# 밝은 몸은 어두운 시설에서 눈이 먼저 가게 하고, 검은 가리개와 총과 장화는 밝은 배경에서도 윤곽이 남게 한다.
# 총은 개머리판이 있는 짧은 소총이다. 달릴 때는 내려 들고, 쏠 때만 몸을 낮추며 어깨에 붙인다(docs/design/gfx_guide.md 의 "쏘는 자세").
# 총알이 태어나는 자리는 발에서 위로 31 이고 보이는 총구는 그보다 조금 높다. 그 사이는 총알의 그림(Bullet)이 잇는다.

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

# 난이도마다 다른 옷. 견습 요원은 연두색 훈련 조끼를 입고, 전설 요원은 검은 전투복에 쇠로 된 조끼와 보호대를 찬다(2027-01-01 사용자 제안).
# 그림을 따로 굽지 않고 셰이더가 물들인다(actor_baked 의 dye_). cloth 는 밝은 천에 곱하는 색, vest 는 조끼와 무릎 보호대의 색이고, a 는 그 정도다.
# 검은 옷은 어두운 방에서 윤곽의 17%가 배경에 묻혔다. 천을 조금 밝히고 윤곽에 빛(rim)을 걸어 8%로 줄였다. 흰 옷은 3%다(2027-01-02).
# 금색(GOLD)은 전설 요원으로 엔딩을 보고 설정에서 고른 사람이 난이도와 관계없이 입는다(GameState.gear).
const GOLD: int = 100
const CLOTHES: Dictionary = {
	Difficulty.STORY: {"vest": Vector4(0.30, 0.72, 0.16, 1.0)},
	Difficulty.LEGEND: {"cloth": Vector4(0.10, 0.11, 0.14, 1.0), "vest": Vector4(0.60, 0.66, 0.74, 1.0), "steel": 1.0, "rim": 1.8},
	GOLD: {"gold": 1.0},
}

const GUN_LEN: float = 15.8          # 손잡이에서 총구까지. 화력 강화로 조금 길어진다(_tip_x). 개머리까지 모두 24.6 이고, 사람 키로 치면 83cm 다
const BORE: float = -1.8             # 총에서 총열의 높이
const HOLD_AT := Vector2(6.8, -0.1)  # 받치는 손의 자리
const BUTT := Vector2(-8.8, -1.9)    # 개머리의 끝
const SIGHT := Vector2(-3.0, -4.6)   # 눈이 오는 자리
const ENDS: Array = [Vector2(-8.8, -2.9), Vector2(-8.8, 1.5), Vector2(GUN_LEN, -0.8), Vector2(GUN_LEN, -2.8), Vector2(4.6, 5.0), Vector2(2.0, -5.2), Vector2(-1.2, 3.4)]
const STRIDE: float = 112.0          # 달리기 한 바퀴(두 걸음)에 가는 거리. 초당 네 걸음쯤이다
const STALK: float = 70.0            # 겨누고 걸을 때의 한 바퀴. 보폭을 줄여 발을 자주 옮긴다
const WALK: float = 58.0             # 스틱을 조금만 기울여 천천히 걸을 때의 한 바퀴
const WALK_PACE: Vector2 = Vector2(100.0, 165.0)      # 이보다 느리면 걷고, 이보다 빠르면 뛴다
const HOLD: float = 0.50             # 마지막 발을 쏜 뒤 총을 어깨에 두는 시간. 쏘는 동안 느려지는 시간(Player._FIRE_SLOW_DURATION)보다 조금 길다
const WING_NEAR: int = X1
const WING_FAR: int = X2

const PART_SKILLS: Array = ["fire_boost", "multishot", "explosive", "glide", "dash_boost", "shield", "hp"]
var tiers: Dictionary = {}
var _arm: Dictionary = {}            # 주워 든 총(Arms.KINDS 의 한 줄). 비어 있으면 원래 총이다
var _worn: Dictionary = {}           # 마지막으로 입은 스킬
var _air: float = 0.0
var _dash: float = 0.0
var _hide: float = 0.0
var _aim: float = 0.0                # 총을 어깨에 올린 정도. 쏘는 순간 바로 1 이 된다
var _low: float = 0.0                # 겨누느라 몸을 낮춘 정도. 총보다 몇 프레임 늦게 따라온다
var _kick: float = 0.0
var _press: float = 0.0              # 앞의 벽이 총구를 밀어낸 거리
var _feel: PhysicsRayQueryParameters2D = null
var _run: float = 0.0
var _walk: float = 0.0               # 뛰지 않고 걷는 정도
var _land: float = 0.0
var _hop: float = 0.0
var _rise: float = 0.0               # 그림이 따라가는 세로 빠르기. 위가 음수다
var _drift: float = 0.0              # 그림이 따라가는 앞쪽 빠르기. 맞고 뒤로 밀려나면 음수다
var _reach: float = 0.0              # 곧 닿을 바닥으로 두 발을 뻗은 정도
var _gap: float = 0.0                # 발밑의 바닥까지 남은 거리
var _below: PhysicsRayQueryParameters2D = null
var _land_t: float = 9.0
var _land_k: float = 0.0
var _flip: float = 0.0               # 두 번째 도약의 공중제비. 0 에서 1 까지 한 바퀴다
var _jumps: int = 0
var _gait: Gait = Gait.new(2.0, 0.125, 0.045, 0.42, 0.30, 1.3)
var _creep: Gait = Gait.new(0.45, 0.23, 0.0, 0.05, 0.30, 1.2)       # 겨누고 걷기. 윗몸은 거의 그대로 있고 골반만 돈다
var _was_ground: bool = true
var _fall: float = 0.0
var _cd: float = 0.0
var _since: float = 9.0
var _wave: float = 0.0
var _glide: float = 0.0
var _jet: float = 0.0
var _windup: float = 0.0
var _toss: float = -1.0              # 던지는 단추를 놓은 뒤의 시간. 던지지 않으면 음수다
var _toss_from: float = 0.0          # 놓는 순간에 팔을 당기고 있던 정도
var _was_charging: bool = false
var _down: float = -1.0             # 0 이상이면 쓰러지는 중(실제 시간)
static var _to_warm: Array = ["patrol", "sniper", "drone", "bomber", "shield", "grenadier", "caller", "jammer", "swarm", "ace", "robo", "robo_big"]
var _glide_pose: Stance = Stance.new()
var _fell_pose: Stance = Stance.new()
var _club: float = 0.0               # 뛰어드는 동안 총을 돌려 잡은 정도(NightPounce)
var _fell: float = 0.0               # 개머리로 치는 자세
var _fell_t: float = 0.0             # 내리친 정도(0~1)
var _swept: SwingTrail = null
const FELL: float = 0.085            # 머리 위의 개머리가 앞에 닿기까지
const SPRING: float = 0.055          # 쇠나 방패에 닿은 총이 튕겨 오르기까지
var _sprung: float = 0.0             # 튕겨 오른 정도(0~1)
var _dash_pose: Stance = Stance.new()
var _hide_pose: Stance = Stance.new()        # 몸을 낮춘 자세. 스킬을 보여 주는 장면이 쓴다
var _bay_pose: Stance = Stance.new()         # 대피 칸의 뒷벽 앞에 선 자세
var _bay: float = 0.0
var _fire_pose: Stance = Stance.new()
var _tuck_pose: Stance = Stance.new()

func _init() -> void:
	keep_scale = true
	limp = deg_to_rad(30.0)
	edge_light = Vector3(0.62, 1.30, 2.00)
	grip_b = HOLD_AT
	butt = BUTT
	gun_ends = ENDS
	# 겨눈 자세. 무릎을 굽혀 몸을 낮추고 앞으로 기댄다. 먼 쪽 어깨가 앞으로 나가 총열 덮개를 받친다.
	_fire_pose.hip = Vector2(0.2, -21.2)
	_fire_pose.lean = 0.35
	_fire_pose.head = 0.24
	_fire_pose.turn = -0.30
	_fire_pose.drop = 0.0
	_fire_pose.ff = Vector2(8.0, 0.0)
	_fire_pose.bf = Vector2(-12.0, 0.0)
	_fire_pose.ba = 0.40
	# 대시. 뒷발로 바닥을 밀어 몸을 앞으로 던지고, 낮게 뻗어 난다. 앞무릎은 접어 당기고 뒷다리는 곧게 남긴다.
	_dash_pose.hip = Vector2(1.0, -18.0)
	_dash_pose.lean = 0.92
	_dash_pose.pel = 0.85
	_dash_pose.head = 0.12
	_dash_pose.nod = Vector2(2.2, 0.8)
	_dash_pose.ff = Vector2(8.6, -3.4)
	_dash_pose.fa = 0.35
	_dash_pose.bf = Vector2(-25.8, -5.6)
	_dash_pose.ba = 1.25
	_dash_pose.gun = Vector2(8.2, 4.6)
	_dash_pose.ga = 0.22
	_hide_pose.hip = Vector2(-1.5, -14.0)
	_hide_pose.lean = 0.42
	_hide_pose.head = 0.10
	_hide_pose.ff = Vector2(5.0, 0.0)
	_hide_pose.bf = Vector2(-5.5, 0.0)
	_hide_pose.ba = 0.55
	_hide_pose.gun = Vector2(4.5, 6.5)
	_hide_pose.ga = 0.75
	# 두 발을 모으고 몸을 세워 벽 앞에 붙어 선다. 총은 총구를 위로 하여 가슴 앞에 세워 든다. 앞으로 뻗으면 칸 밖으로 나간 것처럼 보인다.
	_bay_pose.hip = Vector2(-0.4, -25.3)
	_bay_pose.lean = -0.05
	_bay_pose.head = 0.02
	_bay_pose.ff = Vector2(3.4, 0.0)
	_bay_pose.bf = Vector2(-3.6, 0.0)
	_bay_pose.ba = 0.06
	_bay_pose.gun = Vector2(5.2, 7.6)
	_bay_pose.ga = -1.36
	_bay_pose.off = Vector2(5.0, 3.0)
	_glide_pose.hip = Vector2(-2.0, -25.5)
	_glide_pose.lean = 0.42
	_glide_pose.head = 0.02
	_glide_pose.nod = Vector2(1.6, 0.8)
	_glide_pose.pel = 0.60
	_glide_pose.gun = Vector2(6.4, 7.4)
	_glide_pose.ga = 0.30
	_glide_pose.off = Vector2(4.0, 8.0)
	_tuck_pose.hip = Vector2(-1.5, -21.0)
	_tuck_pose.lean = 0.95
	_tuck_pose.head = 0.42
	_tuck_pose.ff = Vector2(8.0, -13.5)
	_tuck_pose.fa = 0.85
	_tuck_pose.bf = Vector2(4.6, -11.5)
	_tuck_pose.ba = 1.05
	_tuck_pose.gun = Vector2(2.6, 4.6)        # 총을 정강이에 붙여 안는다. 앞으로 들면 긴 총열이 공처럼 만 몸 밖으로 뻗는다
	_tuck_pose.ga = 1.85
	_tuck_pose.off = Vector2(6.0, 8.6)
	_tuck_pose.two = 0.0
	# 뛰어들어 총의 개머리로 치는 자세. 앞발을 깊이 딛고 가슴을 실어 두 손으로 내지른다.
	# 총열을 두 손으로 쥐고 개머리를 머리 위에서 앞으로 내리친다. 경비가 치는 자세(GuardRig._blow_pose)와 짝이 된다.
	_fell_pose.hip = Vector2(4.4, -21.8)
	_fell_pose.lean = 0.42
	_fell_pose.head = -0.04
	_fell_pose.turn = 0.44
	_fell_pose.ff = Vector2(13.4, 0.0)
	_fell_pose.bf = Vector2(-11.8, 0.0)
	_fell_pose.ba = 0.55
	_fell_pose.gun = Vector2(13.4, 0.2)
	_fell_pose.ga = 3.30
	_fell_pose.grasp = 1.0

func mount(parent: Node2D, key: String) -> ActorRig:
	super.mount(parent, key)
	if parent.has_signal("died"):
		parent.connect("died", func() -> void: _down = 0.0)
	if parent.has_signal("revived"):
		parent.connect("revived", rise)
	return self

# 쓰러졌다가 다시 선다.
func rise() -> void:
	_down = -1.0
	_drop = null

var _clad: int = Difficulty.FIELD      # 지금 입은 옷(CLOTHES 의 이름). 일시정지 화면에서 난이도나 스킨을 바꾸면 그 자리에서 갈아입는다

static func suit() -> int:
	return GOLD if GameState.gear == "gold" else GameState.level

func _clothe() -> void:
	_clad = suit()
	var how: Dictionary = CLOTHES.get(_clad, {})
	mat.set_shader_parameter("dye_cloth", how.get("cloth", Vector4.ZERO))
	mat.set_shader_parameter("dye_vest", how.get("vest", Vector4.ZERO))
	for k: String in ["steel", "gold", "rim"]:
		mat.set_shader_parameter("dye_" + k, float(how.get(k, 0.0)))

func _process(delta: float) -> void:
	if _clad != suit() and baked != "":
		_clothe()
	super._process(delta)
	if clock < 0.25:
		return
	if not _to_warm.is_empty():
		_warm_next()
	elif _warmed != _key and baked != "" and host.is_in_group("player") and not AgentAway.warm(_key, tiers):
		_warmed = _key

# 등을 돌리고 걸어 나가는 몸(ExitWalk). 있으면 자세와 그림을 이것이 정한다.
var away: AgentAway = null
var _warmed: String = ""

func flush() -> void:
	if away != null:
		away.dress(self)
	super.flush()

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
		"swarm":
			var guard := GuardRig.new()
			guard.light = true
			ActorRig.warm(guard, "patrol")
		"ace":
			var aimer := GuardRig.new()
			aimer.ace = true
			ActorRig.warm(aimer, "patrol")
		"robo", "robo_big":
			var robot := GuardRig.new()
			robot.make_robot(key == "robo_big")
			ActorRig.warm(robot, "patrol")

# 스킬에 따라 장비를 바꿔 그린다. 같은 조합은 한 번 그린 메시를 다시 쓴다.
func wear(skills: Dictionary) -> void:
	var kit: String = ""
	for id in PART_SKILLS:
		tiers[id] = int(skills.get(id, 0))
		kit += str(tiers[id])
	_worn = skills.duplicate()
	var key: String = "agent" if int(kit) == 0 else "agent" + kit
	if not _arm.is_empty():
		key += "/" + str(_arm["part"])
	if key != _key:
		_key = key
		repaint(key)

# 주운 총을 든다. 비우면 원래 총으로 돌아온다. 두 손과 어깨가 닿는 자리가 총마다 다르다.
func take_arm(row: Dictionary) -> void:
	_arm = row
	grip_b = row.get("hold", HOLD_AT)
	butt = row.get("butt", BUTT)
	sight = row.get("sight", SIGHT)
	gun_ends = row.get("ends", ENDS)
	wear(_worn)

func tier(id: String) -> int:
	return int(tiers.get(id, 0))

# 대시하는 동안 몸이 뒤로 번진다. 셔터를 이만큼(초) 열어 둔 사진과 같다.
const SHUTTER: float = 0.075
var _smear: BodySmear = null
var _blur: float = 0.0

func _smear_body(dt: float, v: Vector2) -> void:
	_blur = ease_to(_blur, _dash * clampf((v.length() - 260.0) / 380.0, 0.0, 1.0), 46.0, dt)
	if _smear == null:
		if _blur < 0.05 or baked == "":
			return
		_smear = BodySmear.new()
		add_child(_smear)
		move_child(_smear, 0)
	_smear.smear(body, -v * SHUTTER * _blur, 0.94 * _blur)

# 대시로 공격을 흘려보냈을 때 남는 잔상. 지금 자세가 푸른 빛으로 그 자리에 얼었다가, 지나온 쪽으로 바람에 풀리듯 번지며 사라진다.
func leave_ghost(parent: Node, col: Color, life: float) -> void:
	if parent == null or not is_inside_tree():
		return
	var m := mat.duplicate() as ShaderMaterial
	m.set_shader_parameter("solid", Color(col.r, col.g, col.b, 0.88 if baked == "" else 0.62))
	m.set_shader_parameter("edge_col", Color(col.r, col.g, col.b, 0.0))
	if baked != "":
		var frozen := BodySmear.new()
		frozen.z_index = 1
		parent.add_child(frozen)
		frozen.freeze(global_transform, body.mesh, m, Vector2(-70.0 * signf(global_transform.determinant()), 0.0), life * 1.3)
		return
	var g := MeshInstance2D.new()
	g.name = "DashGhost"
	g.mesh = body.mesh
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
	_paint_ball(p)
	p.part("leg_far", THIGH_B, SHIN_B, thigh, -4.5)
	p.part("boot", SHIN_B, FOOT_B, shin, -4.5, 1.6)
	_bake_jet(p, SHIN_B, -4.6)
	p.part("tail", TAIL, X0, 5.2, -3.0, 2.4)
	p.part("pack", PACK, -1, 0.0, -2.5)
	if tier("shield") > 0:
		p.part("revive%d" % tier("shield"), PACK, -1, 0.0, -2.4)
	_bake_wing(p, WING_NEAR, -1.5)
	p.part("torso", CHEST, HIP, 0.0, 0.0, 3.4, true)
	if tier("hp") >= 2:
		p.part("cuirass", BREAST, -1, 0.0, 1.0, 0.0, true)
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
	p.part("core", BREAST, -1, 0.0, 3.4)
	p.part("gun%d%d" % [tier("fire_boost"), tier("multishot")] if _arm.is_empty() else str(_arm["part"]), GUN, -1, 0.0, 5.0, 0.0, true)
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
	p.bone = BREAST
	p.chan = 1
	p.glow(Vector2(7.0, -9.0), 46.0, 38.0, Color(0.16, 0.52, 0.70, 0.13), 2.0)
	p.glow(Vector2(4.6, -11.6), 8.5, 8.5, Color(CORE.r * 0.7, CORE.g, CORE.b, 0.42), 2.4)
	p.chan = 0
	p.bone = HEAD
	p.glow(Vector2(4.6, -6.0), 7.0, 4.6, Color(VISOR.r * 0.7, VISOR.g, VISOR.b, 0.42), 2.4)
	var fb: int = tier("fire_boost")
	if fb >= 1 and _arm.is_empty():
		var hot: Color = CORE if fb >= 3 else HOT
		p.bone = GUN
		p.glow(Vector2(_tip_x() - 1.6, BORE), 4.6, 3.8, Color(hot.r, hot.g, hot.b, 0.45))
	if tier("shield") > 0:
		p.bone = PACK
		p.glow(Vector2(-6.6, -15.6), 5.0, 5.0, Color(REVIVE.r, REVIVE.g, REVIVE.b, 0.40), 2.2)

func _dress_baked() -> void:
	# [뼈, 막대의 두 끝(뼈의 y 축. 100 을 더한 뼈는 x 축), 굵기], 깊이
	mat.set_shader_parameter("bars", PackedVector4Array([
		Vector4(UARM_F, -0.5, 7.8, 2.1), Vector4(FARM_F, 0.0, 7.6, 1.8), Vector4(100 + GUN, -7.0, 11.5, 1.4), Vector4(HEAD, -7.5, -2.0, 4.3),
		Vector4(THIGH_F, 0.5, 12.0, 2.9), Vector4(SHIN_F, 0.0, 11.0, 2.1), Vector4(CHEST, -14.0, -3.0, 4.0), Vector4(0, 0, 0, 0)]))
	mat.set_shader_parameter("bar_z", PackedVector4Array([Vector4(6.4, 6.6, 5.0, 1.5), Vector4(3.0, 3.0, 0.0, 0.0)]))
	mat.set_shader_parameter("worn_p", PackedVector4Array([Vector4(BREAST, 5.2, -11.6, 5.5), Vector4(HEAD, 5.2, -6.0, 4.0)]))
	_shine_core()

# 겨누면 두 팔이 가슴 장치 앞을 가린다. 가려진 빛이 팔을 뚫고 비치지 않게 줄인다.
func _fell_into(dt: float) -> void:
	_sprung = minf(_sprung + dt / SPRING, 1.0) if b("felling") and b("bounced") and _fell_t >= 1.0 else ease_to(_sprung, 0.0, 12.0, dt)
	if not b("felling"):
		_fell_t = 0.0
		_fell = ease_to(_fell, 0.0, 10.0, dt)
		return
	if _fell_t <= 0.0:
		if _swept == null:
			_swept = SwingTrail.on(self, Color(0.74, 0.94, 1.0, 0.85))
		_swept.clear()
	_fell_t = minf(_fell_t + dt / FELL, 1.0)
	_fell = pow(_fell_t, 1.4) * (1.0 - 0.72 * sin(_sprung * PI * 0.5))

func _shine_core() -> void:
	glow.x = 1.0 - 0.62 * _aim
	mat.set_shader_parameter("worn_c", PackedVector4Array([Vector4(0.30, 0.95, 1.35, 11.0) * Vector4(glow.x, glow.x, glow.x, 1.0), Vector4(0.30, 1.05, 1.15, 7.0)]))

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
# 구운 그림의 손에 쥔 폭발물. 던진 뒤의 그림(FxRecipes.K_ORB)과 같은 어두운 쇠구슬에 노란 불빛 띠다.
func _paint_ball(p: BakedPainter) -> void:
	p.bone = X3
	p.outline = true
	p.plate(1.4)
	p.puff = 1.0
	p.dome = 0.8
	p.disc(Vector2.ZERO, 3.1, 3.1, Color(0.20, 0.21, 0.25))
	p.outline = false
	p.lit(1.0)
	p.shape([Vector2(-2.9, 0.9), Vector2(2.9, 0.0), Vector2(2.9, -1.0), Vector2(-2.9, -0.1)], Color(1.0, 0.86, 0.40))
	p.disc(Vector2(-1.0, -1.7), 0.6, 0.45, Color(0.85, 0.88, 0.95), 0.0, 8)
	p.emit = 0.0
	p.outline = true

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
	p.bone = PACK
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
	p.bone = BREAST
	p.plate(0.8, Vector2(0.25, -0.2))
	if tier("hp") >= 2:
		p.shape(p.smooth([Vector2(0.6, -15.2), Vector2(5.0, -14.8), Vector2(6.8, -11.4), Vector2(5.8, -7.0), Vector2(1.4, -6.8)], 4), SHELL.darkened(0.14))
	else:
		p.shape(p.smooth([Vector2(1.4, -14.6), Vector2(4.6, -14.2), Vector2(5.9, -11.4), Vector2(5.0, -8.4), Vector2(1.8, -8.4)], 4), GEAR)
	# 목깃
	p.bone = CHEST
	p.cloth(1.3)
	p.shape(p.smooth([Vector2(-4.0, -17.4), Vector2(-0.4, -18.6), Vector2(3.4, -18.0), Vector2(4.4, -15.6), Vector2(1.0, -14.4), Vector2(-3.8, -14.8)], 3), HOOD)
	p.bone = BREAST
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
	var tip_x: float = _tip_x()
	p.sep = 0.45
	p.plate(0.7)
	# 개머리판. 뒤로 갈수록 아래로 넓어지고, 검은 뒤끝이 어깨에 닿는다.
	p.shape(p.rounded([Vector2(-2.0, -2.7), Vector2(-8.4, -3.0), Vector2(-8.4, 1.5), Vector2(-7.4, 1.4), Vector2(-4.4, -0.9), Vector2(-2.0, -1.2)], 0.4), col.darkened(0.30))
	p.shape(p.box(-8.9, -3.1, -7.9, 1.6, 0.4), col.darkened(0.60))
	# 탄창과 손잡이
	if fb >= 2:
		p.shape(p.disc_points(Vector2(4.3, 2.3), 2.6, 2.6), col.darkened(0.18))
	else:
		p.shape(p.rounded([Vector2(3.0, -0.6), Vector2(5.0, -0.6), Vector2(5.4, 2.4), Vector2(6.3, 4.8), Vector2(4.4, 5.3), Vector2(3.4, 2.8)], 0.5), col.darkened(0.35))
	if ms >= 1:
		# 다중 사격. 위아래로 벌어진 보조 총열이 부채꼴을 미리 보여 준다.
		var spread: float = 1.75 if ms == 1 else 2.55
		p.stroke([Vector2(8.2, -2.7), Vector2(tip_x - 0.5, BORE - spread)], 1.2, col.darkened(0.2))
		p.stroke([Vector2(8.2, -0.9), Vector2(tip_x - 0.5, BORE + spread)], 1.2, col.darkened(0.2))
	# 총열
	p.shape(p.box(10.5, -2.5, tip_x, -1.1, 0.4), col.darkened(0.30))
	p.shape(p.box(tip_x - 2.0, -2.8, tip_x, -0.8, 0.4), col.darkened(0.20))
	# 몸체와 총열 덮개
	p.shape(p.rounded([Vector2(-2.5, -3.1), Vector2(5.9, -3.1), Vector2(5.7, -0.4), Vector2(5.2, 0.4), Vector2(2.9, 0.4), Vector2(2.6, -0.1), Vector2(-2.3, -0.1)], 0.5), col)
	p.shape(p.box(5.6, -3.3, 14.9 if fb >= 3 else 11.5, -0.4, 0.5), col.lightened(0.06) if fb >= 3 else col.darkened(0.12))
	p.sep = 0.0
	p.outline = false
	p.shape(p.box(0.9, -3.9, 2.5, -3.0, 0.2), col.darkened(0.45))
	p.shape(p.box(0.0, -5.1, 3.4, -3.8, 0.4), col.darkened(0.45))
	p.shape(p.box(10.4, -4.2, 11.0, -3.1, 0.1), col.darkened(0.45))
	p.lit()
	p.shape(p.box(-2.0, -2.6, -0.1, -1.9, 0.2), CORE)
	if fb >= 1:
		var tip_col: Color = CORE if fb >= 3 else HOT
		p.shape(p.box(tip_x - 2.0, -3.0, tip_x - 1.0, -0.6, 0.2), tip_col)
		p.glow(Vector2(tip_x - 1.4, BORE), 3.6, 3.0, Color(tip_col.r, tip_col.g, tip_col.b, 0.40))
	if fb >= 2:
		p.shape(p.box(2.8, -2.5, 5.4, -1.8, 0.2), HOT if fb == 2 else CORE)
	p.outline = true

# 총 기준으로 총구가 있는 자리
func _tip() -> Vector2:
	return Vector2(_tip_x(), BORE) if _arm.is_empty() else _arm["tip"]

func _tip_x() -> float:
	if not _arm.is_empty():
		return (_arm["tip"] as Vector2).x
	var fb: int = tier("fire_boost")
	return GUN_LEN + (1.0 if fb >= 1 else 0.0) + (1.0 if fb >= 3 else 0.0)

# 지금 그려진 총구의 자리(월드). 총알의 그림이 여기서 시작한다.
func muzzle_at() -> Vector2:
	return to_global(_on_body(tip(GUN, _tip())))

# 던지는 손에 쥔 것이 보이는 자리
func ball_at() -> Vector2:
	return to_global(_on_body(tip(HAND_B, Vector2(2.0, 1.8))))

func _pose(dt: float) -> void:
	if _down >= 0.0:
		# 사망 박자(Stage._play_death_beat)는 시간을 아주 느리게 돌린다. 쓰러지는 그림은 느려지지 않은 시간으로 진행해
		# 화면이 멈추기 전(약 0.9초)에 바닥에 닿게 한다.
		# 속도를 낮춘 바로 그 프레임의 dt 는 아직 낮추기 전 값이라, 그대로 나누면 0.33초를 건너뛴다. 그래서 한 번에 가는 시간을 묶는다.
		var real: float = minf(dt / maxf(Engine.time_scale, 0.02), 0.05)
		_down += real
		_pose_dying(_down * 0.62, real * 0.62)
		return
	var ground: bool = grounded()
	var v: Vector2 = read_stairs(vel(), dt)
	if ground:
		v.x -= f("floor_push_x")          # 움직이는 바닥에 서 있으면 발은 바닥과 함께 간다
	var fwd: float = v.x * face()
	var speed: float = absf(fwd)
	var moved: float = gone(v.x, dt) * face()
	var run_stride: float = stair_stride(STRIDE, 3.0)
	if speed > 8.0:
		# 뛰는 걸음을 느리게 돌리면 발이 떠 있는 시간이 길어져 다리를 저는 것처럼 보인다. 느릴 때는 걷는 걸음으로 바꾼다.
		var want: float = 1.0 - smoothstep(WALK_PACE.x, WALK_PACE.y, speed) if stairs == null else 0.0
		_walk = want if _run < 0.05 else ease_to(_walk, want, 12.0, dt)
	var easy: float = maxf(_low, _walk)
	var stalk_stride: float = lerpf(stair_stride(STALK, 2.0), WALK, _walk * (1.0 - _low))
	stir(fwd, lerpf(240.0, 100.0, _walk), true, lerpf(run_stride, stalk_stride, easy), ground, dt)
	_read_states(dt, v, ground)

	_stand_pose()
	stand_on_stairs(_g)
	# 땅을 막 떠난 동안에는 달리던 발을 그대로 두고 공중의 자세로 넘어간다. 선 자세로 되돌리면 끌어 올리던 무릎이 한 번 떨어진다.
	var leaving: bool = not ground and _air < 0.97
	if not leaving:
		_run = ease_to(_run, clampf(speed / lerpf(150.0, 40.0, _walk), 0.0, 1.0) if ground else 0.0, 20.0, dt)
	if ground or leaving:
		stride_between(_g, easy, moved if ground else 0.0, run_stride, stalk_stride, _run)
	var ahead: float = fore(speed > 30.0 and _walk < 0.5, run_stride, fwd, dt)
	if _run > 0.01:
		_run_pose(_run * (1.0 - easy), ahead)
		sway_into(_g, _creep, _run * easy)

	st.copy(_g)
	if _air > 0.002:
		_air_pose()
		st.toward(_a, _air)
		if _glide > 0.0:
			_glide_legs()
			st.toward(_glide_pose, _glide * _air)
		# 떠서 쏠 때도 윗몸은 땅에서와 같다. 골반을 낮춰 총구를 낮추되 다리는 떠 있는 모양 그대로다.
		var held: float = _low * _air
		st.lean = lerpf(st.lean, _fire_pose.lean - 0.06 + 0.10 * _glide - 0.20 * clampf(-_drift / 240.0, 0.0, 1.0), held)
		st.head = lerpf(st.head, _fire_pose.head, held)
		st.turn = lerpf(st.turn, _fire_pose.turn, held)
		st.drop = lerpf(st.drop, _fire_pose.drop, held)
	var free: float = _aim * (1.0 - _low)
	if free > 0.0:
		# 달리거나 떠 있는 채로 겨눈다. 두 손이 총을 잡고 있으므로 가슴은 표적 쪽에 머물고 고개는 조준경 뒤에 온다.
		st.turn = lerpf(st.turn, _fire_pose.turn, free * 0.85)
		st.head = lerpf(st.head, 0.06, free)
	st.toward(_dash_pose, _dash)
	if _club > 0.0:
		st.gun = st.gun.lerp(Vector2(-1.4, -13.0), _club)
		st.ga = lerpf(st.ga, 0.86, _club)
		st.grasp = lerpf(st.grasp, 1.0, _club)
		st.two = lerpf(st.two, 1.0, _club)
	if _fell > 0.0:
		var feet: Array = [st.ff, st.fa, st.bf, st.ba]
		st.toward(_fell_pose, _fell)
		if _air > 0.0:                    # 떠서 칠 때는 윗몸만 내지른다
			st.ff = st.ff.lerp(feet[0], _air)
			st.fa = lerpf(st.fa, feet[1], _air)
			st.bf = st.bf.lerp(feet[2], _air)
			st.ba = lerpf(st.ba, feet[3], _air)
	st.toward(_hide_pose, _hide)
	if _bay > 0.0:
		st.toward(_bay_pose, smoothstep(0.0, 1.0, _bay))
		# 칸으로 드나드는 동안에는 한 발씩 떼어 옮긴다
		st.ff.y -= 5.0 * maxf(0.0, sin(TAU * minf(_bay * 1.1, 0.5)))
		st.bf.y -= 5.0 * maxf(0.0, sin(TAU * clampf(_bay * 1.1 - 0.5, 0.0, 0.5)))
	flung = host.get("flung") as Flung
	_toss_body((1.0 - _run) * (1.0 - _air))

	brace(0.70 - 0.50 * _low)
	var pivot: float = turned * turned
	if ground and pivot > 0.0:
		# 총은 총구를 내려 몸 앞으로 끌어당겼다가 새 방향으로 편다. 그대로 뒤집으면 총이 몸을 뚫고 건너뛴 것처럼 보인다.
		st.gun = st.gun.lerp(Vector2(2.4, 10.4), pivot * 0.9)
		st.ga = lerpf(st.ga, 1.30, pivot * 0.9)
		st.off = st.off.lerp(Vector2(4.0, 10.5), pivot * 0.9)
	# 착지. 무릎이 접히며 몸이 가라앉았다가 다시 선다.
	st.hip.y += _land * (2.6 if speed > 60.0 and ground else 5.0)
	st.lean += _land * 0.15 * (1.0 - 0.7 * _low)
	st.head += _land * 0.08 * (1.0 - _low)
	st.lean -= hurt * 0.26
	st.head -= hurt * 0.19
	st.hip += Vector2(-hurt * 1.6, hurt * 0.8)

	if _sprung > 0.0:                    # 쇠를 친 몸은 뒤로 젖혀진다
		st.hip.x -= 2.4 * _sprung
		st.lean -= 0.20 * _sprung
	# 겨눔. 반동은 총과 어깨와 윗몸이 함께 뒤로 밀리며 받고, 총구는 조금만 들린다.
	if _aim > 0.0:
		_press = ease_to(_press, maxf(0.0, 13.0 + _tip_x() - _room_ahead(13.0 + _tip_x())), 30.0, dt)
		st.hip.x -= (_kick * 0.6 + _press * 0.28) * _aim
		st.lean -= (_kick * 0.045 + _press * 0.016) * _aim
		st.turn -= _kick * 0.08 * _aim
	# 총구를 위아래로 기울이면 허리와 고개가 함께 따라간다(어두운 방에서 VEIL 이 겨눌 때).
	var tilt: float = f("aim_tilt") * _aim
	if tilt != 0.0:
		st.lean += tilt * 0.24
		st.head += tilt * 0.62
	trail(dt, 1.0 - 0.75 * _low)
	# 겨눈 채 돌아서면 총구를 내렸다가 새 방향으로 다시 올린다. 막 쏘았으면 내리지 않는다.
	var jolt: float = _kick * float(_arm.get("kick", 1.0))
	shoulder_gun(_aim * (1.0 - pivot * 0.9 * smoothstep(0.0, 0.06, _since)), tilt - jolt * 0.05, jolt * 1.1 + _press * 0.42, 4.2)
	if away != null:
		st.turn = lerpf(st.turn, 0.55, away.turned)
	climb_into()
	# 뻗은 발이 몸보다 먼저 바닥에 닿으면 바닥 위에 남고 무릎이 접힌다.
	var under: float = 0.0 if ground else _gap
	st.ff.y = minf(st.ff.y, under)
	st.bf.y = minf(st.bf.y, under)
	plant(moved, dt, ground and _dash < 0.3)
	on_treads(ground and _dash < 0.3)
	solve()
	_toss_arm()
	if _swept != null:
		if _fell_t > 0.0 and _fell < 0.999 and _sprung <= 0.0 and b("felling"):      # 튕겨 오를 때에는 잔상을 남기지 않는다
			_swept.feed(_on_body(tip(HAND_F, Vector2.ZERO)), _on_body(tip(GUN, butt)))
		_swept.step(dt)

	shift = Vector2(0.0, Flung.SAG * flung.tuck()) if flung != null else Vector2.ZERO
	squash = Vector2(1.0 + _land * 0.03 - _hop * 0.03, 1.0 - _land * 0.03 + _hop * 0.03)
	_trail(dt, v, fwd)
	_smear_body(dt, v)
	if _flip > 0.0 and flung == null:
		tumble(Vector2(1.0, -25.0), _flip_angle())
	show_flash(_tip(), _kick, Fx.PLAYER_SHOT, 18.5 + 1.5 * float(tier("fire_boost")) if _arm.is_empty() else float(_arm["flash"]))

# ── 폭발물 던지기 ──
# 당긴 동안에는 몸무게를 뒷발에 싣고 던지는 쪽 어깨를 물린다. 놓으면 골반과 가슴이 먼저 돌고, 팔꿈치가 넘어오고, 손이 머리 위를 지나 앞에 왔을 때 손에서 떠난다.
# 그다음에는 팔이 몸 앞으로 내려오며 힘을 뺀다. 2027-01-02 까지는 팔이 한 프레임 만에 뒤에서 앞으로 바뀌었고, 폭발물은 손이 아니라 배 앞에서 나왔다.
const LET_GO: float = 0.066                          # 단추를 놓고 손에서 떠나기까지(Player._lob_t 가 이만큼 기다린다)
const LET_GO_AT := Vector2(13.0, -47.0)              # 그때의 손. 발밑 기준
const TOSS_LEN: float = 0.46
# [시간, 위팔, 아래팔]. 늘어뜨린 팔이 0 이고 앞으로 들수록 크다. 뒤로 돌아 머리 위를 넘으므로 음수로 이어 적는다
const TOSS_ARM: Array[Vector3] = [Vector3(0.0, -1.95, -3.05), Vector3(0.033, -2.75, -2.75), Vector3(0.066, -3.62, -3.52), Vector3(0.10, -4.50, -4.60), Vector3(0.14, -4.98, -5.12), Vector3(0.22, -5.45, -5.15), Vector3(0.46, -5.75, -5.20)]
# [시간, 기울기, 가슴이 도는 각도]와 [시간, 골반이 앞으로, 골반이 아래로]
const TOSS_TURN: Array[Vector3] = [Vector3(0.0, -0.20, 0.50), Vector3(0.033, 0.02, 0.05), Vector3(0.067, 0.24, -0.42), Vector3(0.12, 0.38, -0.60), Vector3(0.21, 0.40, -0.55), Vector3(0.46, 0.20, -0.30)]
const TOSS_HIP: Array[Vector3] = [Vector3(0.0, -2.2, 1.6), Vector3(0.033, 0.8, 1.8), Vector3(0.067, 2.8, 1.9), Vector3(0.12, 3.6, 2.2), Vector3(0.21, 3.4, 2.1), Vector3(0.46, 1.4, 0.8)]

static func _swing(list: Array[Vector3], at: float) -> Vector2:
	for i in range(1, list.size()):
		if at <= list[i].x:
			var u: float = (at - list[i - 1].x) / (list[i].x - list[i - 1].x)
			return Vector2(lerpf(list[i - 1].y, list[i].y, u), lerpf(list[i - 1].z, list[i].z, u))
	return Vector2(list[-1].y, list[-1].z)

# 던진 팔이 내려오는 사이에 다시 당길 수도 있어서, 던지는 자세를 먼저 얹고 그 위에 당기는 자세를 얹는다.
# still 은 서 있는 정도다. 달리거나 떠 있으면 다리는 하던 대로 둔다.
func _toss_body(still: float) -> void:
	if _toss >= 0.0:
		_toss_pose(_toss, _toss_w(), still)
	if _windup > 0.001:
		_toss_pose(0.0, _windup, still)

func _toss_w() -> float:
	return lerpf(_toss_from, 1.0, smoothstep(0.0, 0.035, _toss)) * (1.0 - smoothstep(0.24, TOSS_LEN, _toss))

func _toss_pose(at: float, w: float, still: float) -> void:
	var twist: Vector2 = _swing(TOSS_TURN, at)
	st.lean += twist.x * w
	st.head -= twist.x * 0.62 * w
	st.turn = lerpf(st.turn, twist.y, w)
	st.hip += _swing(TOSS_HIP, at) * w * lerpf(0.35, 1.0, still)
	# 총을 든 손은 당길 때 앞으로 나가 균형을 잡고, 던질 때 허리로 당긴다
	var gone_by: float = smoothstep(0.0, 0.10, at)
	st.gun = st.gun.lerp(Vector2(8.6, 6.0).lerp(Vector2(1.2, 10.0), gone_by), w)
	st.ga = lerpf(st.ga, lerpf(0.55, 1.02, gone_by), w)
	st.two = lerpf(st.two, 0.0, w)
	if still > 0.0:
		var step: float = smoothstep(0.0, 0.05, at)
		st.ff = st.ff.lerp(Vector2(lerpf(6.4, 11.0, step), 0.0), w * still)
		st.bf = st.bf.lerp(Vector2(lerpf(-10.0, -8.6, step), 0.0), w * still)
		st.ba = lerpf(st.ba, lerpf(0.12, 0.85, smoothstep(0.04, 0.12, at)), w * still)

# 관절을 다 푼 다음에 던지는 팔을 각도로 다시 놓는다. 손의 자리로 적으면 팔꿈치가 늘 몸 아래로 꺾여, 손이 머리를 뚫고 지나간다.
func _toss_arm() -> void:
	if _toss < 0.0 and _windup <= 0.001:
		return
	var upper: float = -bone_angle(UARM_B)
	var lower: float = -bone_angle(FARM_B)
	if _toss >= 0.0:
		var now: Vector2 = _swing(TOSS_ARM, _toss)
		upper = lerp_angle(upper, now.x, _toss_w())
		lower = lerp_angle(lower, now.y, _toss_w())
	upper = lerp_angle(upper, TOSS_ARM[0].y, _windup)
	lower = lerp_angle(lower, TOSS_ARM[0].z, _windup)
	put(UARM_B, tip(UARM_B, Vector2.ZERO), -upper)
	put(FARM_B, tip(UARM_B, Vector2(0.0, uarm)), -lower)
	put(HAND_B, tip(FARM_B, Vector2(0.0, farm)), -lower)
	bones[TIPS] = bones[HAND_B]
	hide_bone(TIPS)

# 앞이 막혀 있으면 거기까지의 거리. 총구가 벽을 뚫고 나가 보이지 않게, 벽에 다가서면 총을 어깨 위로 물리고 몸을 뒤로 뺀다.
func _room_ahead(far: float) -> float:
	if host == null or not is_inside_tree():
		return far
	if _feel == null:
		_feel = PhysicsRayQueryParameters2D.new()
		_feel.collision_mask = 1
	_feel.from = global_position + Vector2(0.0, -32.0)
	_feel.to = _feel.from + Vector2(far * face(), 0.0)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(_feel)
	return far if hit.is_empty() else absf((hit["position"] as Vector2).x - _feel.from.x)

# 서 있기. 발을 벌리고 총구를 내린 낮은 준비 자세. 멈출 때 앞에 있던 발이 그대로 앞에 남는다.
# 쏘면 뒷발을 반걸음 물려 딛고 무릎을 굽혀 몸을 낮춘다.
func _stand_pose() -> void:
	var breath: float = sin(clock * 2.3)
	_g.hip = Vector2(-0.2, -24.2 + breath * 0.35)
	_g.lean = 0.07 + breath * 0.012
	_g.head = -breath * 0.010
	_g.ff = Vector2(6.0, 0.0)
	_g.fa = 0.0
	_g.bf = Vector2(-6.0, 0.0)
	_g.ba = 0.10
	_g.gun = Vector2(5.8, 9.4 + breath * 0.25)
	_g.ga = 0.62
	_g.off = Vector2(4.0, 9.0)
	_g.two = 1.0
	_g.turn = 0.0
	_g.hips = 0.0
	_g.drop = -breath * 0.35
	_g.nod = Vector2.ZERO
	_g.pel = 0.35
	if _low > 0.0:
		_fire_pose.gun = _g.gun
		_fire_pose.ga = _g.ga
		_fire_pose.off = _g.off
		_g.toward(_fire_pose, _low)
	if lead < 0.0:
		_g.swap_feet()

# 달리기의 윗몸. 총은 한 손에 들고 두 팔이 다리와 엇갈려 흔들린다. 팔이 가장 멀리 간 때는 발이 땅을 떠난 바로 뒤다.
func _run_pose(k: float, ahead: float) -> void:
	if k <= 0.0:
		return
	var s: float = cos(TAU * (phase - 0.32))             # 1 이면 총을 든 보는 쪽 팔이 앞, -1 이면 뒤
	var thud: float = cos(2.0 * TAU * (phase - 0.17))    # 디딜 때마다 아래팔이 덜컥 내려앉는다
	_g.hip = _g.hip.lerp(Vector2(ahead, -23.8), k)
	_g.lean = lerpf(_g.lean, 0.41, k)
	# 고개는 몸이 숙인 쪽을 절반쯤 따라간다. 땅과 수직으로 세워 두면 목이 뒤로 꺾인 것처럼 보인다.
	_g.head = lerpf(_g.head, 0.15, k)
	_g.nod = _g.nod.lerp(Vector2(1.9, 0.9), k)
	_g.pel = lerpf(_g.pel, 0.60, k)
	_g.turn = lerpf(_g.turn, 0.0, k)
	_g.drop *= 1.0 - k
	var near: float = 1.62 + 0.15 * s - 0.09 * thud
	var up: float = -0.17 + 0.50 * s
	_g.gun = _g.gun.lerp(hand_at(up, near), k)
	# 총구는 아래팔을 조금만 따라가고 늘 아래를 본다. 개머리판이 달린 총은 무거워 손목에서 까딱이지 않는다.
	_g.ga = lerpf(_g.ga, lerpf(PI * 0.5 - up - near, 0.52, 0.84), k)
	_g.off = _g.off.lerp(hand_at(-0.14 - 0.55 * s, 1.62 - 0.20 * s - 0.09 * thud), k)
	_g.two = lerpf(_g.two, 0.0, k)
	sway_into(_g, _gait, k)

# 공중의 다리. 한 칸은 (허벅지를 앞으로 든 각도, 무릎을 굽힌 각도, 발목을 편 각도)이고, 차례로 바닥을 찬 뒤, 꼭대기, 바닥을 찾을 때다.
# 발의 자리가 아니라 관절의 각도로 적는다. 자리로 적으면 겨누느라 골반을 낮춘 만큼 무릎이 더 접혀 의자에 앉은 몸이 된다.
const LEAP_FORE: Array[Vector3] = [Vector3(74.0, 92.0, 12.0), Vector3(56.0, 82.0, 10.0), Vector3(31.0, 20.0, 4.0)]        # 달리다 뛸 때 앞으로 나간 다리
const LEAP_HIND: Array[Vector3] = [Vector3(-24.0, 14.0, 42.0), Vector3(4.0, 66.0, 16.0), Vector3(-14.0, 52.0, 14.0)]     # 땅을 찬 다리
const HOP_FORE: Array[Vector3] = [Vector3(38.0, 58.0, 24.0), Vector3(44.0, 72.0, 14.0), Vector3(20.0, 20.0, 4.0)]        # 제자리에서 뛸 때
const HOP_HIND: Array[Vector3] = [Vector3(-7.0, 10.0, 42.0), Vector3(12.0, 62.0, 18.0), Vector3(-4.0, 34.0, 12.0)]
const SHOVED_FORE: Array[Vector3] = [Vector3(36.0, 26.0, 10.0), Vector3(40.0, 36.0, 8.0), Vector3(22.0, 24.0, 4.0)]      # 맞고 뒤로 밀려날 때. 두 다리가 몸보다 늦어 앞에 남는다
const SHOVED_HIND: Array[Vector3] = [Vector3(12.0, 30.0, 22.0), Vector3(14.0, 44.0, 14.0), Vector3(-14.0, 26.0, 10.0)]
const GLIDE_FORE: Vector3 = Vector3(8.0, 42.0, 18.0)      # 활강. 두 다리를 뒤로 늘어뜨린다
const GLIDE_HIND: Vector3 = Vector3(-14.0, 40.0, 22.0)

# 공중. 바닥을 찬 다리를 곧게 펴 뒤에 남기고 반대쪽 무릎을 끌어 올린다. 꼭대기에서는 두 무릎이 가볍게 모이고, 떨어질 때는 앞다리를
# 바닥으로 뻗고 뒷다리를 조금 뒤에 둔다. 두 팔은 다리와 엇갈린다.
func _air_pose() -> void:
	var fast: float = clampf(_drift / 240.0, 0.0, 1.0)
	var aback: float = clampf(-_drift / 240.0, 0.0, 1.0)
	var top: float = maxf(smoothstep(-470.0, -40.0, _rise), _reach)
	var down: float = maxf(smoothstep(20.0, 430.0, _rise), _reach)
	_a.hip = Vector2(0.2 + 2.2 * fast - 2.2 * aback, lerpf(lerpf(-25.6, -24.2, top), -25.2, down) + 2.2 * _low)
	_a.lean = lerpf(lerpf(0.10, 0.14, top), 0.16, down) + fast * lerpf(lerpf(0.24, 0.16, top), 0.08, down) - aback * 0.24
	_a.head = lerpf(0.05, 0.10, down) + aback * 0.12
	_a.nod = Vector2(1.6, 0.7) * fast
	_a.pel = 0.35 + 0.25 * fast
	var tread := Vector3(sin(clock * 6.5) * 4.0, 0.0, 0.0) * smoothstep(420.0, 800.0, _rise) * (1.0 - _reach)       # 오래 떨어지면 두 다리가 허공을 조금씩 젓는다
	_put_legs(_a, _joints(HOP_FORE, top, down).lerp(_joints(LEAP_FORE, top, down), fast).lerp(_joints(SHOVED_FORE, top, down), aback) + tread,
			_joints(HOP_HIND, top, down).lerp(_joints(LEAP_HIND, top, down), fast).lerp(_joints(SHOVED_HIND, top, down), aback) - tread)
	# 팔은 다리와 엇갈린다. 보는 쪽 무릎이 앞에 있으면 총을 당기고 빈 팔을 앞으로 내밀며, 반대면 총을 앞으로 내밀고 빈 팔을 뒤로 젖힌다.
	var cross: float = lead * 0.5 + 0.5
	_a.gun = hand_at(lerpf(lerpf(0.50, 0.12, cross), lerpf(0.30, 0.06, cross), down), lerpf(1.90, 1.55, down))
	_a.ga = lerpf(-0.14, 0.14, down)
	_a.off = hand_at(lerpf(lerpf(-1.00, 0.86, cross), lerpf(-1.12, 1.02, cross), down), lerpf(lerpf(0.85, 1.20, cross), lerpf(0.42, 0.70, cross), down))
	_a.two = 0.0
	_a.turn = lerpf(0.06, -0.36, cross)
	_a.hips = 0.0
	_a.drop = lerpf(-0.6, -1.4, down)
	if _flip > 0.0:
		# 두 번째 도약. 몸을 말아 앞으로 한 바퀴 돈다. 겨눈 몸은 돌지 않으므로 무릎만 조금 당긴다.
		_a.toward(_tuck_pose, smoothstep(0.0, 0.22, _flip) * smoothstep(1.0, 0.66, _flip) * (1.0 - 0.70 * _aim))

# 활강. 두 다리를 뒤로 늘어뜨리고 바람에 조금씩 흔들린다. 바닥이 가까우면 앞다리를 내민다.
func _glide_legs() -> void:
	var sway: float = sin(clock * 2.6) * 3.0
	_glide_pose.hip.y = -25.4 + 2.2 * _low
	_put_legs(_glide_pose, (GLIDE_FORE + Vector3(sway, 0.0, 0.0)).lerp(LEAP_FORE[2], _reach), (GLIDE_HIND - Vector3(sway * 0.7, 0.0, 0.0)).lerp(LEAP_HIND[2], _reach))

# 세 때를 지금에 맞게 섞는다.
func _joints(keys: Array[Vector3], top: float, down: float) -> Vector3:
	return keys[0].lerp(keys[1], top).lerp(keys[2], down)

# 앞으로 나간 다리와 뒤에 남은 다리의 각도에서 두 발의 자리를 낸다. 어느 쪽 다리가 앞인지는 lead 가 정한다.
func _put_legs(s: Stance, fore: Vector3, hind: Vector3) -> void:
	for i in 2:
		var near: bool = i == 0
		var a: Vector3 = (fore if near == (lead > 0.0) else hind) * (PI / 180.0)
		var low: float = a.x - a.y                  # 정강이의 각도
		var ang: float = a.z - low
		var joint: Vector2 = s.hip + Vector2(hip_gap * (0.5 if near else -0.5), 0.0)
		var sole: Vector2 = joint + Vector2(sin(a.x), cos(a.x)) * thigh + Vector2(sin(low), cos(low)) * shin - _ankle_of(Vector2.ZERO, ang)
		if near:
			s.ff = sole
			s.fa = ang
		else:
			s.bf = sole
			s.ba = ang

# 발밑의 바닥까지 남은 거리를 재고, 곧 닿을 바닥이면 두 발을 뻗게 한다. 떨어지는 빠르기만 보면 높은 발판에 올라설 때와
# 활강으로 내려앉을 때 무릎을 접은 채 닿는다. 화면의 몸은 지난 물리 박자와 이번 물리 박자 사이에 그려지므로 더 낮은 쪽을 본다.
const REACH_FAR: float = 0.17        # 바닥에 닿기 이만큼(초) 앞에서 발을 뻗기 시작한다
const PULL: float = 1400.0           # 중력. Player.GRAVITY 와 같다. 그 스크립트를 여기서 부르면 그림이 스테이지까지 끌고 들어온다(load_order)
func _feel_below(v: Vector2, left: bool, dt: float) -> void:
	if left:
		_reach = 0.0
	_gap = maxf(_ground - global_position.y - maxf(-v.y, 0.0) * get_physics_process_delta_time(), 0.0)
	var near: float = 0.0
	if v.y > 0.0 and host != null and is_inside_tree():
		if _below == null:
			_below = PhysicsRayQueryParameters2D.new()
			_below.collision_mask = 1 | Flight.LAYER
		var deep: float = v.y * REACH_FAR + 0.5 * PULL * REACH_FAR * REACH_FAR
		_below.from = global_position + Vector2(8.0 * signf(v.x), -6.0)
		_below.to = _below.from + Vector2(0.0, 6.0 + deep)
		var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(_below)
		_gap = INF
		if not hit.is_empty():
			_gap = maxf((hit["position"] as Vector2).y - global_position.y, 0.0)
			var fall: float = (sqrt(v.y * v.y + 2.0 * PULL * _gap) - v.y) / PULL
			near = smoothstep(REACH_FAR, 0.05, fall)
	_reach = ease_to(_reach, near, 40.0, dt)

func _flip_angle() -> float:
	var t: float = _flip
	return TAU * (t * t * (3.0 - 2.0 * t)) * (1.0 - _aim)

# 몸에 얹힌 것들. 배낭은 어깨를 타고 덜컥거리고, 옷자락은 가는 쪽 반대로 날리며 걸음마다 펄럭인다.
func _trail(dt: float, v: Vector2, fwd: float) -> void:
	if _windup > 0.5 or (_toss >= 0.0 and _toss < LET_GO):
		put(X3, tip(FARM_B, Vector2(0.4, farm + 1.6)) if baked == "" else tip(HAND_B, Vector2(2.0, 1.8)), 0.0)
	else:
		hide_bone(X3)
	var late: float = haul(5.3, 5.2, 0.42, dt)
	put(BREAST, tip(CHEST, Vector2(4.55 * (cos(FACE - st.turn) - cos(FACE)), 0.0)) + Vector2(0.0, late * 0.12), bone_angle(CHEST))
	# 날개. 접으면 등을 따라 내려오고, 활강하면 뒤로 펴져 바람에 조금씩 흔들린다.
	var open: float = _glide * _glide * (3.0 - 2.0 * _glide)
	if tier("glide") > 0:
		var flutter: float = sin(clock * 9.0) * 0.05 * open
		var hinge: Vector2 = tip(PACK, Vector2(-5.6, -12.6))
		put(WING_NEAR, hinge, lerpf(-1.30, 0.30, open) + st.lean * (1.0 - open) + flutter, lerpf(0.62, 1.0, open))
		put(WING_FAR, hinge + Vector2(1.6, -0.8), lerpf(-1.12, 0.62, open) + st.lean * (1.0 - open) - flutter, lerpf(0.58, 0.94, open))
	glow.y = _jet * (0.92 + 0.08 * sin(clock * 41.0))
	glow.z = maxf(open, 0.25)
	# 옷자락. 가는 쪽 반대로, 떨어질 때는 위로 날린다.
	var drag: float = spring(clampf(fwd * 0.0030, -0.8, 1.15) + clampf(v.y * 0.0016, -0.45, 1.0) - clampf(late * 0.22, -0.4, 0.4), 150.0, 11.0, dt)
	put(TAIL, tip(CHEST, Vector2(-2.6, -1.6)), 0.12 + drag * 0.72)
	_wave = ease_to(_wave, drag, 9.0, dt)
	put(X0, tip(TAIL, Vector2(0.0, 5.2)), 0.10 + drag * 0.5 + _wave * 0.55 + sin(clock * 17.0) * 0.16 * clampf(absf(drag), 0.0, 1.0))

func _pose_dying(t: float, dt: float) -> void:
	super._pose_dying(t, dt)
	hide_bone(X3)
	# 코트 자락은 몸을 따라 눕는다. 바닥 밑으로 처지지 않게 가슴과 같은 각도까지 돌린다.
	var lie: float = bone_angle(CHEST) * lerpf(0.5, 1.04, clampf(t / 0.40, 0.0, 1.0))
	put(TAIL, tip(CHEST, Vector2(-1.0, -1.6)), lie)
	put(X0, tip(TAIL, Vector2(0.0, 5.2)), lie)
	var hinge: Vector2 = tip(CHEST, Vector2(-5.6, -12.6))
	put(WING_NEAR, hinge, bone_angle(CHEST) - 1.30, 0.62)
	put(WING_FAR, hinge, bone_angle(CHEST) - 1.12, 0.58)
	glow.y = 0.0

func _read_states(dt: float, v: Vector2, ground: bool) -> void:
	_land_t += dt
	_hop = maxf(0.0, _hop - dt * 7.0)
	_kick = maxf(0.0, _kick - dt * 9.0 * float(_arm.get("settle", 1.0)))
	var left: bool = not ground and _was_ground
	if ground and not _was_ground:
		_land_t = 0.0
		_land_k = clampf(_fall / 640.0, 0.30, 1.0)
		# 뻗은 발이 먼저 닿는다. 걸음은 그 발이 놓인 자리에서 이어진다.
		var duty: float = lerpf(RUN_DUTY, STALK_DUTY, _low)
		var half: float = lerpf(STRIDE, STALK, _low) * duty * 0.5
		var x: float = clampf((st.ff.x if lead > 0.0 else st.bf.x) / half, 0.0, 1.0)
		phase = (1.0 - x) * duty * 0.5 + (0.0 if lead > 0.0 else 0.5)
	elif left:
		if _run > 0.35:
			lead = -1.0 if phase < 0.5 else 1.0         # 땅을 딛던 발이 밀고, 반대쪽 무릎이 앞으로 나간다
		if v.y < -100.0:
			_hop = 1.0
	_land = _land_k * _land_t * 17.0 * exp(1.0 - _land_t * 17.0) if _land_t < 0.6 else 0.0
	_was_ground = ground
	var used: int = int(f("jumps_used"))
	if not ground and used > maxi(_jumps, 1) and v.y < -100.0:
		_flip = 0.001
	_jumps = used
	if _flip > 0.0:
		_flip += dt / 0.38
		if _flip >= 1.0 or ground or _glide > 0.3 or _dash > 0.3:
			_flip = 0.0
	if not ground:
		_fall = maxf(v.y, 0.0)
		# 두 번째 도약과 대시는 빠르기를 한 박자에 바꾼다. 그림은 조금 늦게 따라가 자세가 튀지 않는다.
		_rise = v.y if left else ease_to(_rise, v.y, 28.0, dt)
		_drift = v.x * face() if left else ease_to(_drift, v.x * face(), 14.0, dt)
		_feel_below(v, left, dt)
	_air = ease_to(_air, 0.0 if ground else 1.0, 26.0 if ground else lerpf(18.0, 30.0, _hop), dt)
	var rush: bool = f("dash_timer") > 0.0 or b("pouncing")
	_dash = ease_to(_dash, 1.0 if rush else 0.0, 52.0 if rush else (34.0 if b("felling") else 14.0), dt)
	var lift: bool = b("pouncing") or (b("felling") and (_fell_t < 0.55 or _sprung > 0.0))      # 뛰어드는 동안, 그리고 내리치기 시작할 때 개머리를 머리 위로 든다. 튕기면 다시 올라온다
	_club = ease_to(_club, 1.0 if lift else 0.0, 48.0 if lift else 26.0, dt)
	_fell_into(dt)
	_hide = clampf(f("_hide_k"), 0.0, 1.0)
	_bay = clampf(f("_bay_k"), 0.0, 1.0)
	var cd: float = f("attack_cd")
	if cd > _cd + 0.02 and not b("pouncing") and not b("felling"):      # 개머리로 치는 것은 쏜 것이 아니다
		_kick = 1.0
		_since = 0.0
		_aim = 1.0                  # 첫 발부터 총구가 제자리에 있어야 한다. 불꽃이 자세가 바뀌는 것을 가린다
	_cd = cd
	_since += dt
	var glide_on: bool = b("gliding")
	_glide = clampf(_glide + (dt * 7.0 if glide_on else -dt * 5.0), 0.0, 1.0)
	var push: float = 1.0 if rush else clampf((v.length() - 60.0) / 180.0, 0.0, 1.0) * 0.4
	_jet = move_toward(_jet, push, dt * 9.0)
	var charging: bool = b("_charging")
	if _was_charging and not charging and not b("aim_dropped"):
		_toss = 0.0
		_toss_from = _windup
		_windup = 0.0                    # 여기서부터는 던지는 자세가 이어받는다
	elif _toss >= 0.0:
		_toss = _toss + dt if _toss < TOSS_LEN else -1.0
	_was_charging = charging
	_windup = ease_to(_windup, 1.0 if charging else 0.0, 14.0, dt)
	# 쏘는 동안에는 총을 어깨에 올리고 몸을 낮춰 짧게 걷는다. VEIL 이 겨눠 줄 적이 있으면 쏘지 않아도 총을 올려 그 적을 따라가되,
	# 다리는 하던 대로 달린다. 멈춰 서면 그때 몸을 낮춘다.
	var firing: bool = _since < HOLD
	var up: bool = (firing or b("aim_up")) and not b("pouncing") and not b("felling")
	var low: bool = firing or (up and ground and absf(v.x) < 60.0)
	_aim = ease_to(_aim, 1.0 if up else 0.0, 70.0 if firing else (16.0 if up else 8.0), dt)
	_low = ease_to(_low, 1.0 if low else 0.0, 16.0 if low else 8.0, dt)
	_aim = minf(_aim, 1.0 - maxf(_club, _fell))
	if not up and _low < 0.002:
		_aim = 0.0
		_low = 0.0
	if baked != "" and absf(glow.x - (1.0 - 0.62 * _aim)) > 0.01:
		_shine_core()
