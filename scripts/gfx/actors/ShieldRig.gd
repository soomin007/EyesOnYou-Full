class_name ShieldRig
extends HumanRig

# 방패병. 네모난 방탄 방패를 앞에 세운 푸른 진압복의 거구.
# 순찰할 때는 방패를 턱 밑까지 내려 들고 걷고, 요원을 알아채면 눈높이로 들어 유리창 너머로 내다본다.
# 밀치고 나면 방패가 몸 뒤로 돌아가 가슴이 드러난다. 언제 막히고 언제 뚫리는지가 방패의 높이와 각도로 보인다.
# 막고 있는 동안 방패의 앞쪽 모서리는 판정이 탄을 막는 자리(앞으로 16)에 온다.
# 방패 앞면은 판정이 탄을 막는 자리(앞으로 16)에 온다.

const SUIT := Color(0.195, 0.315, 0.485)
const SUIT_DEEP := Color(0.13, 0.215, 0.34)
const ARMOR := Color(0.25, 0.405, 0.62)
const BLACK := Color(0.16, 0.185, 0.235)
const STEEL := Color(0.70, 0.745, 0.80)
const STEEL_DEEP := Color(0.43, 0.475, 0.545)
const PLATE := Color(0.265, 0.285, 0.325)
const RUBBER := Color(0.215, 0.225, 0.25)
const EYE := Color(1.0, 0.36, 0.30)

# 주인(ShieldBehavior.State)의 상태 번호
const GUARD: int = 0
const TELL: int = 1
const SHOVE: int = 2
const OPEN: int = 3

var _tell: float = 0.0
var _shove: float = 0.0
var _open: float = 0.0
var _glare: float = 0.0                  # 탐조등에 눈이 부신 정도
var _walk: float = 0.0
var _bash: float = 0.0
var _touch: float = 0.0
var _parry: float = 0.0
var _up: float = 0.0                 # 방패를 눈높이로 들어 올린 정도. 요원을 모르는 동안에는 턱 밑까지 내려 들고 걷는다
var _march: Gait = Gait.new(1.9, 0.05, 0.055, 0.24, 0.50, 1.4)      # 방패를 밀고 가는 걸음. 발이 닿을 때마다 온몸이 내려앉는다
var _ram: Gait = Gait.new(2.4, 0.125, 0.070, 0.28, 0.30, 1.6)       # 밀치기

func _init() -> void:
	head_top = -55.0
	middle = -28.0
	thigh = 11.8
	shin = 11.0
	neck = Vector2(1.0, -17.4)
	shoulder = Vector2(0.4, -14.0)
	uarm = 7.6
	farm = 7.6
	hip_gap = 3.6
	ball = 3.8
	heel = 2.4

func _paint(p: ActorPainter) -> void:
	_paint_arm(p, false, 0.74)
	_paint_baton(p)
	paint_leg(p, false, 0.74, SUIT, BLACK, Vector4(4.5, 3.2, 3.1, 2.4), SUIT_DEEP)
	_paint_torso(p)
	paint_leg(p, true, 1.0, SUIT, BLACK, Vector4(4.5, 3.2, 3.1, 2.4), ARMOR)
	_paint_head(p)
	_paint_arm(p, true, 1.0)
	_paint_shield(p)

# ── 3D 로 구운 몸 (assets/baked/actors/shield_*.webp) ─────

func _sheet() -> String:
	return "shield"

func _paint_baked(p: BakedPainter) -> void:
	p.bone = SHADE
	p.shade(Vector2(0.0, 0.7), 25.0, 3.8, 0.80)
	p.tone = 0.8
	p.part("sleeve", UARM_B, FARM_B, uarm, -6.5, 1.9)
	p.part("pauldron", UARM_B, -1, 0.0, -6.2)
	p.part("baton", X1, -1, 0.0, -5.6)
	p.part("grip", FARM_B, HAND_B, farm, -5.0, 1.2)
	p.part("leg", THIGH_B, SHIN_B, thigh, -4.5)
	p.part("boot", SHIN_B, FOOT_B, shin, -4.5, 1.7)
	p.tone = 1.0
	p.part("torso", CHEST, HIP, 0.0, 0.0, 3.4, true)
	p.part("leg", THIGH_F, SHIN_F, thigh, 3.4, 2.6, true)
	p.part("boot", SHIN_F, FOOT_F, shin, 3.5, 1.7, true)
	p.part("belt", HIP, -1, 0.0, 4.2, 0.0, true)
	p.part("helmet", HEAD, -1, 0.0, 1.8, 0.0, true)
	p.part("sleeve", UARM_F, FARM_F, uarm, 7.0, 1.9, true)
	p.part("grip", FARM_F, HAND_F, farm, 7.6, 1.2, true)
	p.part("pauldron", UARM_F, -1, 0.0, 8.4, 0.0, true)
	p.pick("shield", GUN, 9.0, true)          # 앞면이 보는 사람 쪽으로 돌아선 각도마다 구웠다. TAIL 이 그 각도만큼 벌어진다
	# 눈에서 번지는 빛, 탄을 막은 순간 방패 앞면에 번지는 빛(채널 1)
	p.bone = HEAD
	p.glow(Vector2(5.2, -5.2), 7.0, 5.0, Color(EYE.r, EYE.g * 0.8, EYE.b * 0.7, 0.46), 2.2)
	p.bone = GUN
	p.chan = 1
	p.glow(Vector2(4.0, 1.0), 10.0, 21.0, Color(1.0, 0.90, 0.62, 0.80), 1.8)
	p.chan = 0

func _dress_baked() -> void:
	mat.set_shader_parameter("bars", PackedVector4Array([
		Vector4(UARM_F, -1.5, 7.2, 4.0), Vector4(FARM_F, 0.0, 7.6, 2.7), Vector4(GUN, -10.0, 15.0, 6.4), Vector4(HEAD, -8.0, -2.0, 5.0),
		Vector4(THIGH_F, 0.5, 11.4, 4.0), Vector4(SHIN_F, 0.0, 10.8, 3.0), Vector4(CHEST, -14.0, -3.0, 5.8), Vector4(0, 0, 0, 0)]))
	mat.set_shader_parameter("bar_z", PackedVector4Array([Vector4(7.0, 7.0, 9.0, 1.8), Vector4(3.4, 3.5, 0.0, 0.0)]))
	mat.set_shader_parameter("worn_p", PackedVector4Array([Vector4(HEAD, 5.9, -5.1, 4.5), Vector4.ZERO]))
	mat.set_shader_parameter("worn_c", PackedVector4Array([Vector4(1.50, 0.34, 0.22, 9.0), Vector4.ZERO]))

func _paint_arm(p: ActorPainter, front: bool, tone: float) -> void:
	paint_arm(p, front, tone, SUIT, BLACK, Vector4(3.0, 2.5, 2.6, 2.1))
	p.tone = tone
	p.bone = UARM_F if front else UARM_B
	p.plate(1.2)
	p.sep = 0.5 if front else 0.0
	p.shape(p.smooth([Vector2(-4.4, 2.6), Vector2(-4.6, -2.0), Vector2(-1.2, -4.8), Vector2(3.0, -4.0), Vector2(4.8, 0.0), Vector2(3.6, 4.0), Vector2(-1.0, 4.4)], 4), ARMOR)
	p.sep = 0.0
	p.tone = 1.0

# 뒤쪽 손에 든 진압봉
func _paint_baton(p: ActorPainter) -> void:
	p.bone = X1
	p.tone = 0.85
	p.plate(0.5)
	p.shape(p.box(-1.1, -3.0, 1.1, 13.0, 0.8), BLACK.lightened(0.25))
	p.shape(p.box(-1.1, 4.6, 1.1, 5.8, 0.2), STEEL)
	p.tone = 1.0

func _paint_torso(p: ActorPainter) -> void:
	p.bone = HIP
	p.cloth(2.4)
	p.shape(p.smooth([Vector2(-5.8, -3.8), Vector2(5.4, -3.8), Vector2(6.0, 0.6), Vector2(1.8, 3.2), Vector2(-3.0, 3.2), Vector2(-6.2, 0.8)], 4), SUIT)
	p.bone = CHEST
	p.sep = 0.4
	p.cloth(3.4)
	p.shape(p.smooth([Vector2(-2.8, -17.6), Vector2(-7.6, -15.0), Vector2(-8.4, -9.0), Vector2(-6.4, -3.4), Vector2(-6.0, -0.8),
			Vector2(5.8, -0.8), Vector2(5.8, -4.0), Vector2(8.2, -8.6), Vector2(7.8, -13.8), Vector2(3.8, -17.6)], 4), SUIT)
	p.sep = 0.3
	p.outline = false
	# 등판 이음매와 가슴판. 등에는 판이 없다.
	p.plate(1.3)
	p.shape(p.rounded([Vector2(-0.8, -15.8), Vector2(5.2, -15.6), Vector2(8.0, -12.0), Vector2(7.2, -6.6), Vector2(1.4, -6.0), Vector2(-1.8, -10.0)], 1.4), ARMOR)
	p.sep = 0.0
	p.stroke([Vector2(-5.6, -14.6), Vector2(-6.2, -9.0), Vector2(-4.8, -3.6)], 0.7, SUIT_DEEP)
	p.plate(0.6)
	p.shape(p.box(-6.2, -3.4, 6.0, -1.0, 0.5), BLACK)
	p.shape(p.box(-4.6, -4.4, -1.2, 1.0, 0.7), SUIT_DEEP)
	p.outline = true

func _paint_head(p: ActorPainter) -> void:
	p.bone = HEAD
	p.sep = 0.5
	p.cloth(1.2)
	p.shape(p.smooth([Vector2(-3.4, 1.0), Vector2(-3.6, -2.4), Vector2(3.2, -2.4), Vector2(3.8, 1.0)], 3), BLACK)
	# 목까지 덮는 둥근 투구
	p.cloth(3.0)
	p.dome = 0.62
	p.shape(p.smooth([Vector2(-4.6, 0.0), Vector2(-6.0, -4.4), Vector2(-4.8, -9.0), Vector2(-0.8, -11.4), Vector2(3.6, -10.4), Vector2(6.0, -7.0), Vector2(6.0, -2.8), Vector2(3.6, -0.6), Vector2(-0.6, 0.6)], 4), ARMOR)
	# 앞을 가린 어두운 투명 가리개
	p.plate(0.9)
	p.shape(p.smooth([Vector2(1.0, -8.4), Vector2(5.4, -7.8), Vector2(6.9, -5.0), Vector2(6.0, -1.8), Vector2(2.6, -0.8), Vector2(0.4, -3.6)], 4), Color(0.06, 0.075, 0.105))
	p.sep = 0.0
	p.outline = false
	p.lit()
	p.shape(p.rounded([Vector2(2.0, -5.9), Vector2(6.8, -5.9), Vector2(6.6, -4.3), Vector2(2.2, -4.5)], 0.5), EYE)
	p.glow(Vector2(5.2, -5.2), 6.0, 4.2, Color(EYE.r, EYE.g, EYE.b, 0.42), 2.2)
	p.outline = true

# 방패. 모서리를 굴린 네모난 방탄판을 비스듬히 본 모양이다. 손잡이가 원점이다.
func _paint_shield(p: ActorPainter) -> void:
	p.bone = GUN
	p.sep = 0.6
	p.plate(1.2)
	# 가장자리를 감싼 고무 테
	p.shape(p.rounded([Vector2(-5.4, -15.0), Vector2(8.8, -16.8), Vector2(9.0, 19.4), Vector2(-5.4, 21.4)], 3.0), RUBBER)
	# 바깥 판과 푸른 띠
	p.sep = 0.0
	p.outline = false
	p.plate(0.8)
	p.dome = 0.3
	p.shape(p.rounded([Vector2(-3.8, -13.4), Vector2(7.7, -14.9), Vector2(7.9, 18.0), Vector2(-3.8, 19.6)], 1.8), PLATE)
	p.shape(p.rounded([Vector2(-3.8, 12.2), Vector2(7.8, 11.0), Vector2(7.8, 13.6), Vector2(-3.8, 14.8)], 0.2), ARMOR.darkened(0.12))
	for y in [-2.8, 2.6, 8.0]:
		p.disc(Vector2(-2.2, float(y)), 0.7, 0.7, STEEL_DEEP, 0.0, 8)
		p.disc(Vector2(6.4, float(y) - 0.8), 0.6, 0.7, STEEL_DEEP, 0.0, 8)
	# 눈높이의 가로로 긴 유리창
	p.shape(p.rounded([Vector2(-2.9, -11.4), Vector2(7.0, -12.6), Vector2(7.0, -5.8), Vector2(-2.9, -5.0)], 1.2), RUBBER.lightened(0.10))
	p.plate(0.3)
	p.dome = 0.0
	p.shape(p.rounded([Vector2(-1.8, -10.2), Vector2(6.0, -11.2), Vector2(6.0, -7.0), Vector2(-1.8, -6.2)], 0.7), Color(0.055, 0.07, 0.085))
	p.shape(PackedVector2Array([Vector2(3.0, -10.6), Vector2(4.2, -10.8), Vector2(5.6, -7.1), Vector2(4.4, -7.0)]), Color(0.16, 0.20, 0.23))
	# 탄을 막은 순간 앞면에 번지는 빛(채널 1)
	p.chan = 1
	p.glow(Vector2(4.0, 1.0), 10.0, 21.0, Color(1.0, 0.90, 0.62, 0.80), 1.8)
	p.chan = 0
	p.emit = 0.0
	p.outline = true

# 정면 사격을 막았을 때 주인이 불러 주면 방패가 밀리며 번쩍인다. 부르지 않아도 나머지는 그대로 움직인다.
func parry() -> void:
	_parry = 1.0

func _pose(dt: float) -> void:
	var v: Vector2 = vel()
	var fwd: float = v.x * face()
	var ground: bool = grounded()
	soar(v, ground, dt)
	_parry = maxf(0.0, _parry - dt * 6.0)
	_bash = maxf(0.0, _bash - dt * 3.4)
	var touch: float = f("touch_cd")
	if touch > _touch + 0.05:
		_bash = 1.0
	_touch = touch
	_walk = ease_to(_walk, clampf(absf(fwd) / 30.0, 0.0, 1.0) if ground else 0.0, 10.0, dt)
	var state: int = int(mf("state"))
	_tell = ease_to(_tell, 1.0 if state == TELL else 0.0, 13.0 if state == TELL else 26.0, dt)
	_shove = ease_to(_shove, 1.0 if state == SHOVE else 0.0, 30.0, dt)
	_open = ease_to(_open, 1.0 if state == OPEN else 0.0, 12.0, dt)
	_glare = ease_to(_glare, 1.0 if b("reels") else 0.0, 16.0 if b("reels") else 7.0, dt)
	read_mood(dt)
	var ready: bool = b("startled") or b("alert") or state != GUARD
	_up = ease_to(_up, 1.0 if ready else 0.0, 15.0 if ready else 6.0, dt)
	var moved: float = gone(v.x, dt) * face()
	var run: bool = _shove > 0.5
	var stride: float = 104.0 if run else 44.0
	stir(fwd, 430.0 if run else 50.0, run, stride, ground, dt)

	# 요원을 모르는 동안에는 서서 방패를 내려 들고, 알아채면 방패 뒤로 몸을 낮추고 버틴다.
	var breath: float = sin(clock * 1.8)
	_g.hip = Vector2(lerpf(-2.4, -5.8, _up), lerpf(-23.2, -21.0, _up) + breath * 0.3)
	_g.lean = lerpf(0.06, 0.27, _up) + breath * 0.01
	_g.head = lerpf(0.03, -0.06, _up)
	_g.ff = Vector2(lerpf(4.2, 3.6, _up), 0.0)
	_g.fa = 0.0
	_g.bf = Vector2(lerpf(-6.8, -12.4, _up), 0.0)
	_g.ba = lerpf(0.06, 0.18, _up)
	_g.turn = 0.0
	_g.hips = 0.0
	_g.drop = 0.0
	if lead < 0.0:
		_g.swap_feet()
	if ground:
		stride_into(_g, run, moved, stride, _walk)
	# 뒷발로 밀 때 방패째 앞으로 나가고, 발이 닿는 순간 방패가 덜컥 내려앉는다.
	var s: float = cos(TAU * (phase - (0.32 if run else 0.54)))      # 1 이면 보는 쪽 팔이 앞, -1 이면 뒤
	var push_off: float = cos(2.0 * TAU * (phase - 0.40)) * _walk * (1.0 - _shove)
	var u: float = fposmod(phase * 2.0 - 0.02, 1.0)
	var clank: float = smoothstep(0.0, 0.12, u) * exp(-u * 4.0) * _walk * (1.0 - _shove)
	var ahead: float = fore(run, stride, fwd, dt)
	_g.hip = _g.hip.lerp(Vector2(lerpf(-1.8, -4.8, _up), lerpf(-22.8, -20.8, _up)), _walk)
	_g.hip.x += push_off * lerpf(0.7, 1.3, _up)
	_g.lean += 0.05 * _walk
	_g.ff.x -= lerpf(1.2, 3.6, _up) * _walk
	_g.bf.x -= lerpf(1.2, 3.6, _up) * _walk
	st.copy(_g)
	hover(22.6, 0.7, 0.6, -3.4)
	# 들이받기. 몸을 실어 방패를 내밀었다가 거둔다.
	var push: float = sin(clampf(_bash, 0.0, 1.0) * PI) if _bash < 0.5 else 1.0 - pow(1.0 - (1.0 - _bash) * 2.0, 3.0)
	st.hip.x += push * 3.6 - _parry * 1.4 - hurt * 1.4
	st.lean += push * 0.20 - _parry * 0.07 - hurt * 0.28
	st.head -= hurt * 0.25
	var at := Vector2(lerpf(7.4, 9.6, _up) + push * 6.0 - _parry * 2.0 - turned * 8.0 + push_off * 1.5 + go * 1.6 - halt * 1.4,
			lerpf(-24.8, -32.6, _up) - turned * 1.0 - push * 1.5 - 0.7 * _walk * (1.0 - _shove) + clank * lerpf(1.8, 3.0, _up) + absf(halt) * 1.4)
	var wide: float = lerpf(1.02, 0.76, _up)          # 방패의 앞면이 보는 사람 쪽으로 돌아선 각도
	wide = lerpf(wide, 1.57, turned)
	# 솟을 때는 방패가 처졌다가 떨어질 때 떠오르고, 내려앉는 순간 바닥을 찍는다.
	at.y += lerpf(1.4, -3.4, sink) * lifted + land * 3.0
	st.ga = land * 0.10 - lifted * 0.08 + 0.02 + push * 0.12 - _parry * 0.05 + breath * 0.004 - turned * 0.18 + push_off * 0.04 - clank * 0.09 - halt * 0.07
	look_after(1.0 - maxf(maxf(_tell, _shove), _open), 0.0)
	# 막 알아챘다. 방패를 세워 올리며 눈을 든다.
	st.hip += Vector2(-1.2, -1.4) * start
	st.lean -= 0.09 * start
	st.head -= 0.10 * start
	at.y -= 2.0 * start
	# 밀치기 준비. 방패를 가슴까지 당기고 몸을 뒤로 깊이 웅크린다.
	if _tell > 0.01:
		var coil: float = sin(clock * 44.0) * 0.4 * _tell
		st.hip = st.hip.lerp(Vector2(-13.0 + coil, -15.6), _tell)
		st.lean = lerpf(st.lean, -0.20, _tell)
		st.head = lerpf(st.head, 0.06, _tell)
		st.bf.x = lerpf(st.bf.x, -19.0, _tell)
		at = at.lerp(Vector2(-1.0 + coil, -26.0), _tell)
		st.ga = lerpf(st.ga, -0.34, _tell)
		wide = lerpf(wide, 0.95, _tell)
	# 밀치기. 온몸을 실어 방패를 앞으로 뻗는다.
	if _shove > 0.01:
		st.hip = st.hip.lerp(Vector2(-0.6 + ahead, -19.0), _shove)
		st.lean = lerpf(st.lean, 0.72, _shove)
		st.head = lerpf(st.head, -0.40, _shove)
		at = at.lerp(Vector2(19.0, -29.0 + cos(2.0 * TAU * (phase - 0.17)) * 1.6 * _walk), _shove)
		st.ga = lerpf(st.ga, 0.12, _shove)
		wide = lerpf(wide, 0.70, _shove)
	# 빈틈. 내지른 힘에 방패를 든 팔이 문처럼 열려 뒤로 돌아가고, 가슴이 드러난 채 어깨로 숨을 쉰다.
	if _open > 0.01:
		var pant: float = sin(clock * 8.4)
		st.hip = st.hip.lerp(Vector2(-4.0, -20.6 + pant * 0.6), _open)
		st.lean = lerpf(st.lean, 0.40 + pant * 0.035, _open)
		st.head = lerpf(st.head, 0.16 - pant * 0.05, _open)
		st.turn = lerpf(st.turn, -0.45, _open)
		at = at.lerp(Vector2(-12.0, -23.0 + pant * 0.5), _open)
		st.ga = lerpf(st.ga, 0.26, _open)
		wide = lerpf(wide, 1.48, _open)
	# 탐조등에 눈이 부시다. 앞이 열린 채로 윗몸을 젖히고 진압봉을 든 팔로 눈을 가린다.
	if _glare > 0.01:
		st.lean = lerpf(st.lean, -0.06 + breath * 0.02, _glare)
		st.head = lerpf(st.head, 0.32 + sin(clock * 3.1) * 0.05, _glare)
	sway_into(st, _march, _walk * (1.0 - _shove))
	sway_into(st, _ram, _walk * _shove)
	brace(0.7)
	trail(dt, 0.8)
	st.gun = at - (st.hip + shoulder.rotated(st.lean))
	st.two = 0.0
	# 진압봉을 든 팔은 걸음과 엇갈려 흔들린다. 밀칠 때는 뒤로 크게 젓는다.
	st.off = Vector2(-9.0 - push * 3.0, 8.4 + breath * 0.2) + Vector2(-2.2 * s, 0.7 * s + clank * 0.9) * _walk * (1.0 - _shove)
	if _glare > 0.01:
		st.off = st.off.lerp(Vector2(8.4, -11.0 + sin(clock * 3.1 + 0.6) * 0.5), _glare)
	st.off = st.off.lerp(hand_at(-0.75 - 0.85 * s, 0.85 - 0.25 * s), _walk * _shove)
	st.off.y -= lerpf(-1.0, 4.0, sink) * lifted
	plant(moved, dt, ground)
	solve()
	# 방패는 팔 길이에 묶이지 않고 제자리를 지킨다.
	put(GUN, at, st.ga)
	put(TAIL, at, st.ga + wide)
	put(X1, tip(FARM_B, Vector2(0.2, farm)), 0.95 + s * 0.14 * _walk + clank * 0.16 + push * 0.5)
	if baked != "":
		# 뒤쪽 손은 진압봉과 같은 각도로 서고, 봉은 손아귀를 지난다. 눈을 가릴 때는 손목을 펴고 봉을 팔뚝에 붙인다.
		var stick: float = lerp_angle(bone_angle(X1), bone_angle(FARM_B) + PI - 0.25, _glare)
		put(HAND_B, tip(FARM_B, Vector2(0.0, farm)), lerp_angle(bone_angle(X1), bone_angle(FARM_B), _glare))
		put(X1, tip(HAND_B, Vector2(1.1, 1.2)), stick)
	glow.x = _parry

func _pose_dying(t: float, dt: float) -> void:
	super._pose_dying(t, dt)
	glow.x = 0.0
	hide_bone(X1)
	# 방패는 앞으로 넘어져 바닥에 눕는다.
	var k: float = clampf(t / 0.55, 0.0, 1.0)
	k = k * k
	var after: float = maxf(0.0, t - 0.55)
	var hop: float = absf(sin(after * 16.0)) * exp(-after * 9.0) * 2.0
	put(GUN, Vector2(lerpf(12.0, 34.0, k), lerpf(-25.0, -4.6, k) - hop), lerpf(0.02, 1.50, k))
	put(TAIL, Vector2.ZERO, bone_angle(GUN) + lerpf(0.76, 0.25, k))
