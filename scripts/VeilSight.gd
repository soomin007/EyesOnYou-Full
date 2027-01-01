class_name VeilSight
extends Control

# ─── VEIL 시야 마킹 (시야=신뢰 파일럿, v3 §2) ───────────────────────
# "VEIL이 요원 대신 본다"를 *플레이로 실연*한다. 핵심은 레이더가 아니라
# "누군가 너를 위해 짚어준다"로 읽히게 하는 것:
#   - 적이 화면에 들어오면 조준틀이 조여들고, VEIL 이 그 몸의 윤곽을 머리부터 그어 내려온다 → "방금 VEIL이 짚었다"는 인상
#   - 새 화면 밖 위협은 VEIL이 *말로 방향을 짚는다*(veil_calls_threat) → 시스템 표시가 아닌 누군가의 봄
#   - ACT3 진입(begin_degradation)에 마커가 일제히 흔들리고 일부는 영영 꺼진다 → 역전이 화면에서
# 화면 안 = 몸을 따라 그은 시안 윤곽(요원도 봄), 화면 밖 = 적의 모습이 든 가장자리 표시(VEIL만 봄 ← 핵심 가치).
# 공격 임박(조준/돌진/폭탄)은 윤곽이 경고 주황으로 바뀌고 조준틀이 다시 붙는다.
#
# 마름모를 윤곽으로 바꾼 까닭(2026-12-24 사용자): VEIL 의 표시는 적을 또렷하게 보이게 하려고 있는 것인데 마름모는 적 옆에 도형을 하나 더
# 얹을 뿐이었다. 미군의 융합 야투경은 열이 나는 것의 가장자리를 밝게 긋는다. 윤곽은 ActorRig.veil_line 이 몸 뒤에 그리므로 자세를 그대로 따라간다.
#
# 확장 이력: 저격수·공중만 → 전 적 마킹 + 공격 경고 펄스. 그러나 "레이더로 읽힌다 / ACT3 역전을
# 모르겠다"는 피드백으로 (A) 작가성 입히기(페이드인·말걸기) + (B) degradation을 자막 트리거에
# 동기화해 같은 맵 안에서 안정→붕괴 대비를 만든다.

signal veil_calls_threat(text: String, who: Node2D)

var player: Node2D = null

const DETECT_RADIUS: float = 1400.0           # 이 안의 위협을 VEIL이 본다 (≈ 화면 한 칸)
# 정찰 보상 활성(이 스테이지 한정) · _ready에서 GameState 캡처.
# 재정의(2026-08-21 사용자 승인): 반경 확대(구 2.5배) 폐지 → 숨은 요소 표시("recon_poi" 그룹 =
# 레버·비밀 칸·미리 놓인 보급품)를 청색 POI 마커로 짚는다. 재밍·간섭·붕괴 관통은 유지
# (사전 좌표 확보 서사). 음성 위협 콜은 근접 밴드 규칙(240px) 그대로.
var _recon: bool = false
const POI: Color = Color(0.55, 0.85, 0.95)    # 정찰해 둔 것의 표식. VEIL 이 짚어 주는 것이라 VEIL 의 하늘색 갈래를 쓴다(레버 자체는 노랑이다)
# 전파 간섭 펄스(중계소 · Interference가 매 틱 세팅) · 0~1, 마커 알파를 깎는다. recon은 관통.
var interference: float = 0.0
const CALM: Color = Color(0.42, 0.86, 1.0)    # 평시 · VEIL 시안 (자막 색과 통일감)
const WARN: Color = Color(1.0, 0.55, 0.22)    # 공격 임박 · 경고 주황
const REACH: Color = Color(1.0, 0.80, 0.56)   # 어둠 속에서 적이 볼 수 있는 자리
const RIVAL: Color = Color(0.80, 0.34, 0.98)  # 재머 마커 · 라이벌 바이올렛(안티-VEIL, rival_veil_concept §5)
const EDGE_MARGIN: float = 24.0               # 화면 밖 표시가 가장자리에서 떨어지는 여백 (피드백: 더 붙게 48→24)
const PLATE: float = 14.5                     # 화면 밖의 적을 알리는 원의 반지름
const THREAD_IN: float = 0.34                 # 얼굴에서 뻗은 실이 짚는 것에 닿기까지
const THREAD_OUT: float = 0.55                # 다 짚은 실이 스러지는 시간
# 존재감 1차 패스(2026-08-21 사용자 "플레이 중 마커가 눈에 잘 안 들어온다" · 승인 방향 ⓐ):
# 크기 17→20 · 선 1.6→2.2 · 평시 알파 0.62→0.78 + 등장 핑 링 + 위험 이중 링. 재머·간섭·정찰
# 콘텐츠가 전부 "마커가 보인다/안 보인다"의 대비에 기대므로 기반 가시성이 먼저다.
const FADE_IN: float = 0.42                    # 윤곽이 머리부터 발끝까지 그어지는 시간
const FRAME_T: float = 0.95                    # 새로 짚은 적에게 조여드는 조준틀이 떠 있는 시간
const MARK_GAP: float = 0.13                   # 여럿이 한꺼번에 보이면 가까운 쪽부터 이 간격으로 하나씩 짚는다
const CALL_COOLDOWN: float = 18.0             # VEIL이 말로 짚는 최소 간격 (노이즈 방지)
const CALL_BAND: float = 240.0                # 위협 콜 대상 = 화면 밖 이 거리 이내(조우 직전만 말로)
const MIN_CALL_TIME: float = 7.0             # 맵 진입 멘트 보호 · 이 전엔 말 안 함
const CALLS: int = 1                          # 한 방에서 적을 말로 짚는 횟수. 화면 끝의 표시가 늘 알리고 있어 말까지 거듭하면 시끄럽다(2026-12-26)
const GLITCH_DUR: float = 1.2                # 역전 순간 일제 붕괴 연출 길이
const BLIND_PCT: int = 50                    # degradation 중 VEIL이 영영 못 보는 위협 비율(%) · 페널티 강화

# 화면 비네트 · 적 수가 적어 마커만으론 약하니 화면 전체로 "VEIL의 봄/안 봄"을 항상 체감시킨다.
# 기본: 테두리에 은은한 VEIL 시안(함께 본다). degradation: 어둡게 + 안쪽으로 좁아짐(시야 축소 = 페널티).
const VIG_RADIUS_FAR: float = 1.06            # 기본 · 화면 양옆과 모서리에만 걸리는 옅은 테두리
const VIG_INNER_FAR: float = 0.66             # 기본 · 이 안쪽은 투명하다. 배경 색을 물들이지 않는다(2026-12-22)
const VIG_RADIUS_NEAR: float = 0.32           # degradation · 반경 작음(중앙만 보이는 시야 축소)
const VIG_CALM_A: float = 0.10                # 기본 시안 테두리 알파 (은은하게 · 너무 진하지 않게)
const VIG_DARK_A: float = 0.66                # degradation 검정 비네트 알파
const VIG_LAMP_RADIUS: float = 0.34           # 스스로 빛나는 것의 둘레에서 어둠이 걷히는 반지름(화면 높이의 몫)

var _t: float = 0.0
var _seen: Dictionary = {}                    # instance_id → 처음 감지한 때(화면 밖 표시가 서서히 나온다)
var _met: Dictionary = {}                     # instance_id → 화면 안에서 짚은 때(윤곽과 조준틀이 여기서 시작한다)
var _told: Dictionary = {}                    # 말로 짚었거나 이미 화면에 나왔던 적. 다시 말하지 않는다
var _hot: Dictionary = {}                     # instance_id → 공격이 임박한 정도(0~1). 색이 툭 바뀌지 않게 잇는다
var _marks: Array[Dictionary] = []            # 이번 프레임에 그릴 것
var _called: int = 0                          # 이 방에서 적을 말로 짚은 횟수
var _mark_free: float = 0.0                   # 다음 적을 짚을 수 있는 때
var _key_next: int = 0                        # _marker_key 가 적에게 매기는 순번
var _degrade_t: float = -1.0                  # >=0 이면 ACT3 degradation 진행 중 (시작 시각)
var _jam_intro_called: bool = false           # 재밍 필드 첫 진입 시 VEIL 반응 1회(맵당)
var _held: Node2D = null                      # VEIL 이 실을 뻗어 짚고 있는 것
var _held_at: float = -1.0
var _held_for: float = 0.0
var _held_off: Vector2 = Vector2.ZERO       # 그것의 원점에서 짚을 자리까지
var _last_call_t: float = -999.0
var _vignette: ColorRect = null               # 비네트 표면 (셰이더가 색/반경/디더를 계산)
var _vig_mat: ShaderMaterial = null
var rim: float = 1.0                           # 테두리의 빛. VEIL 이 곁에 있다는 뜻이라, VEIL 이 끊기면 거둔다(FinalClose)
var away: float = 0.0                          # VEIL 의 신호가 멀어져 얼굴이 흐려지는 정도. 잔류의 마지막 골목에서 쓴다(CutParting)
var tone: Color = CALM                         # 그 빛의 색. 옛 VEIL 이 자리를 차지하면 보랏빛이 된다
var _vig: float = 0.0                          # 0=기본(시안 테두리) → 1=degradation(검정 축소)

func _ready() -> void:
	add_to_group("veil_sight")          # 적과 장치가 저를 두고 하는 말이 뜰 때 call_group 으로 point 를 부른다
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# CanvasLayer의 자식이라 anchor가 부모(레이어) 크기를 못 받는다 → 뷰포트 크기로 직접 맞춘다.
	# (안 하면 self.size=0 → 비네트 TextureRect가 늘어나지 못하고 native 320×200으로 좌상단에만 그려짐.)
	# 해상도 변경/창 리사이즈에도 size_changed로 다시 맞춘다.
	_fit_to_viewport()
	get_viewport().size_changed.connect(_fit_to_viewport)
	_build_vignette()
	# 정찰 보상(reward_type "recon") · 이 스테이지 한정: 숨은 요소(POI) 표시 +
	# 재밍·붕괴 블라인드 관통. GameState 플래그를 _ready에서 캡처(degraded와 동형 패턴).
	_recon = GameState.veilsight_recon_active
	# 이전 맵에서 이미 시야가 붕괴했다면 이 맵도 처음부터 어두운 상태로(전환 애니 없이 즉시).
	if GameState.veil_degraded:
		_degrade_t = _t
		_vig = 1.0
		_update_vignette(0.0)

func _fit_to_viewport() -> void:
	if not is_inside_tree():
		return
	position = Vector2.ZERO
	size = get_viewport_rect().size

# 화면 비네트 · 셰이더로 픽셀 단위 계산(텍스처 업스케일 밴딩 없음 + 디더).
# 기본=시안 테두리(VEIL이 함께 본다), degradation=검정 + 반경 축소(시야 좁아짐). vig 유니폼이 전환.
func _build_vignette() -> void:
	_vignette = still_rim()
	_vig_mat = _vignette.material
	add_child(_vignette)

# 아무 일도 없을 때의 바이저 테두리. 마지막 복도(DriveReveal)는 이것만 빌려 쓴다
static func still_rim() -> ColorRect:
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/veil_vignette.gdshader")
	m.set_shader_parameter("calm_color", Color(CALM.r, CALM.g, CALM.b, VIG_CALM_A))
	m.set_shader_parameter("dark_color", Color(0.0, 0.0, 0.02, VIG_DARK_A))
	m.set_shader_parameter("radius_far", VIG_RADIUS_FAR)
	m.set_shader_parameter("inner_far", VIG_INNER_FAR)
	m.set_shader_parameter("radius_near", VIG_RADIUS_NEAR)
	m.set_shader_parameter("vig", 0.0)
	m.set_shader_parameter("time", 0.0)
	r.material = m
	return r

# 무너져 있던 화면이 이 방에서만은 멀쩡하다. 최종 보스전(FinalStage)이 부른다. 가장자리가 어두우면 양쪽 벽의 장치와 케이블이 보이지 않는다.
func clear_up() -> void:
	_degrade_t = -1.0
	_vig = 0.0
	_update_vignette(0.0)

func _update_vignette(delta: float) -> void:
	if _vig_mat == null:
		return
	# 재밍 필드 안 = VEIL 없는 날것 시야 → 붕괴 비네트(어둠+시야 축소)를 켠다.
	var jam: float = _player_jam_intensity()
	if NightRules.on:
		# 어두운 방은 이미 어둡다. 화면을 더 좁히지 않고, VEIL 이 곁에 있다는 뜻인 테두리의 빛만 거둔다.
		_vig_mat.set_shader_parameter("vig", 0.0)
		_vig_mat.set_shader_parameter("calm_color", Color(CALM, VIG_CALM_A * (1.0 - jam)))
		_vig_mat.set_shader_parameter("calm_rim", 1.0 - jam)
		return
	var deg_target: float = 1.0 if _is_degraded() else 0.0
	var target: float = max(deg_target, jam)
	# 재밍 진입은 빠르게 붕괴시킨다 · 통과 중(빠르게 지나감)에도 확실히 어두워지게(피드백: 옅은 틴트만 보였음).
	var rate: float = 1.4
	if target > _vig and jam > deg_target:
		rate = 5.0
	_vig = move_toward(_vig, target, delta * rate)
	_vig_mat.set_shader_parameter("vig", _vig)
	_vig_mat.set_shader_parameter("time", _t)
	# 재밍이 자연 붕괴보다 지배적이면 어둠을 바이올렛으로(라이벌의 소행) + 자연 붕괴보다 진하게(블랙아웃 체감).
	var violet: float = clamp(jam - deg_target, 0.0, 1.0)
	var dc: Color = Color(0.0, 0.0, 0.02, VIG_DARK_A).lerp(Color(0.09, 0.01, 0.14, 0.80), violet)
	_vig_mat.set_shader_parameter("dark_color", dc)
	# 저-vig 색(calm_color)도 재밍 땐 어둠으로 당긴다 · 안 그러면 낮은 강도에서 시안(평시 VEIL색) 비네트가
	# 오히려 진해져 "VEIL이 강해진" 느낌이 든다(피드백). 재밍은 시안 단계를 건너뛰고 처음부터 어둡게.
	var base_calm: Color = Color(tone, VIG_CALM_A * rim)
	# smoothstep으로 재밍 들자마자(violet 0.10 이내) 시안→어둠 완료 · 테두리에서 시안이 강해지는 순간 제거(피드백).
	var cc: Color = base_calm.lerp(Color(0.09, 0.01, 0.14, VIG_DARK_A * 0.6), smoothstep(0.0, 0.10, violet))
	_vig_mat.set_shader_parameter("calm_color", cc)
	_vig_mat.set_shader_parameter("calm_rim", 1.0 - smoothstep(0.0, 0.10, violet))
	# 재밍은 시야를 조인다(사용자: "확 줄어들어야"). 전에는 0.24 로 요원의 몸 둘레만 남겼는데, 부숴야 할 재머까지 보이지 않았다.
	# 배전함을 쓰려면 재머에게 다가가야 하므로, 신호가 끊긴 것은 느껴지되 재머와 그 곁의 적은 보이는 만큼만 조인다(2026-12-28).
	_vig_mat.set_shader_parameter("radius_near", lerp(VIG_RADIUS_NEAR, 0.42, violet))
	# 붕괴 시 시야 중심을 화면 중심이 아니라 플레이어 캐릭터에 맞춘다(사용자 요청). vig만큼 화면중심→플레이어로 보간.
	var pc: Vector2 = Vector2(0.5, 0.5)
	var vsize: Vector2 = get_viewport_rect().size
	if vsize.y > 0.0:
		_vig_mat.set_shader_parameter("aspect", vsize.x / vsize.y)   # 원에 가깝게(가로 납작 보정)
		_vig_mat.set_shader_parameter("screen_px", vsize)
	if player != null and is_instance_valid(player) and vsize.x > 0.0 and vsize.y > 0.0:
		var sp: Vector2 = get_viewport().get_canvas_transform() * (player.global_position + Vector2(0.0, -24.0))
		pc = Vector2(0.5, 0.5).lerp(Vector2(sp.x / vsize.x, sp.y / vsize.y), _vig)
	_vig_mat.set_shader_parameter("vig_center", pc)
	# 스스로 빛나는 것(veil_lamp)의 둘레에서는 어둠이 옅다. 쏘라는 신호인 고리가 화면 어디에 떠도 보여야 한다.
	var lamp := Vector4.ZERO
	var lit: Node2D = get_tree().get_first_node_in_group("veil_lamp") as Node2D
	if lit != null and vsize.x > 0.0 and vsize.y > 0.0:
		var at: Vector2 = get_viewport().get_canvas_transform() * lit.global_position
		var reach: float = float(lit.call("lamp_reach")) if lit.has_method("lamp_reach") else VIG_LAMP_RADIUS
		lamp = Vector4(at.x / vsize.x, at.y / vsize.y, reach, float(lit.call("lamp_now")))
	_vig_mat.set_shader_parameter("lamp", lamp)

# ACT3 자막("여기서부터는 잘 안 보여요")과 동기 호출 · 그 순간 마커가 무너진다.
func begin_degradation() -> void:
	if _degrade_t >= 0.0:
		return
	_degrade_t = _t
	# 한 번 붕괴하면 이후 맵에서도 어두운 상태로 시작(사용자 피드백: 다음 맵 가도 어두운 채로).
	GameState.veil_degraded = true

func _is_degraded() -> bool:
	return _degrade_t >= 0.0

# VEIL 이 요원에게서 끊겼다가 돌아온다(StageOutage). 끊기면 몸에 그어 둔 윤곽까지 거두고, 돌아오면 처음 본 것처럼 하나씩 다시 짚는다.
func link(on: bool) -> void:
	visible = on
	set_process(on)
	_met.clear()
	if not on:
		for e in get_tree().get_nodes_in_group("enemy"):
			_lose((e as Node).get_node_or_null("Visual") as ActorRig)

func _process(delta: float) -> void:
	_t += delta
	_look(delta)
	_scan_for_call()
	_scan_for_jam()
	_update_vignette(delta)
	queue_redraw()

# 활성(미파괴) 재머 목록 · 마커 소등/서사 반응 판정용. group "jammer".
func _active_jammers() -> Array:
	var out: Array = []
	for j in get_tree().get_nodes_in_group("jammer"):
		if j is Node2D and is_instance_valid(j) and not (j as Node2D).get("dead"):
			out.append(j)
	return out

# 플레이어가 재머 반경 안에 얼마나 깊이 있는가 (0=밖, 1=중심). 재머 = 라이벌이 강제하는 "VEIL 없는
# 날것 시야"(§3 진실의 삼각형: 블랙아웃) → 이 값으로 시야 붕괴 비네트를 켜고 마커를 지운다.
func _player_jam_intensity() -> float:
	if player == null or not is_instance_valid(player):
		return 0.0
	var out: float = 0.0
	var ppos: Vector2 = player.global_position
	for j in get_tree().get_nodes_in_group("jammer"):
		if not (j is Node2D) or not is_instance_valid(j) or (j as Node2D).get("dead"):
			continue
		var jn: Node2D = j as Node2D
		var r: float = 340.0
		# 더 멀리까지 막는 재머(방 자료의 reach)라도 화면이 어두워지는 것은 곁(340)에서만이다. 넓은 방의 반이 어두워지면 싸울 수 없다.
		if jn.has_method("jam_radius"):
			r = minf(r, jn.call("jam_radius"))
		# 반경 대부분을 "붕괴"로 평탄화 · 바깥 35%만 감쇠. 통과 중에도 확실히 붕괴에 든다(피드백).
		out = max(out, clamp((r - jn.global_position.distance_to(ppos)) / (r * 0.35), 0.0, 1.0))
	return out

# 적이 어떤 활성 재머의 반경 안인가 · 그 안 적은 VEIL이 못 봐서 마커를 그리지 않는다(플레이어 위치 무관).
func _enemy_in_jam(en: Node2D, jammers: Array) -> bool:
	if jammers.is_empty():
		return false
	var epos: Vector2 = en.global_position
	for j in jammers:
		var jn: Node2D = j as Node2D
		var r: float = 340.0
		if jn.has_method("jam_radius"):
			r = jn.call("jam_radius")
		if jn.global_position.distance_to(epos) <= r:
			return true
	return false

# 재밍 필드에 처음 들어서면 VEIL이 1회 반응(작가성) · "여기는 제 시야가 안 닿아요".
func _scan_for_jam() -> void:
	if _jam_intro_called or NightRules.on or player == null or not is_instance_valid(player):
		return
	if _t < MIN_CALL_TIME:
		return
	var jammers: Array = _active_jammers()
	if jammers.is_empty():
		return
	var ppos: Vector2 = player.global_position
	for j in jammers:
		var jn: Node2D = j as Node2D
		var r: float = 340.0
		if jn.has_method("jam_radius"):
			r = jn.call("jam_radius")
		if jn.global_position.distance_to(ppos) <= r * 0.88:       # 얼굴의 빛이 꺼진 다음에 말한다
			_jam_intro_called = true
			_last_call_t = _t   # 위협 콜과 겹치지 않게 쿨다운 공유
			var words: Array = VeilDialogue.JAM_NEAR
			get_tree().call_group("stage", "_tell", str(words[1]), float(words[2]), jn, {"first": true, "once": str(words[0])})
			return

# 화면 밖에 새로 나타난 위협을 VEIL이 말로 짚는다(레이더 아님의 핵심). 쿨다운/진입보호로 절제.
func _scan_for_call() -> void:
	if player == null or not is_instance_valid(player) or NightRules.on:
		return
	if _called >= CALLS or _t < MIN_CALL_TIME or (_t - _last_call_t) < CALL_COOLDOWN:
		return
	if _player_jam_intensity() > 0.35:
		return   # 재밍 구역 안 = VEIL 없음 → 말로도 못 짚는다
	if interference > 0.5 and not _recon:
		return   # 간섭 펄스 절정 · 마커와 같이 음성도 잠깐 끊긴다(무해 · 지나간다)
	var xform: Transform2D = get_viewport().get_canvas_transform()
	var view: Vector2 = get_viewport_rect().size
	var ppos: Vector2 = player.global_position
	for e in get_tree().get_nodes_in_group("enemy"):
		if not (e is Node2D):
			continue
		var en: Node2D = e as Node2D
		if not is_instance_valid(en) or bool(en.get("dead")):
			continue
		var wpos: Vector2 = en.global_position
		if ppos.distance_to(wpos) > DETECT_RADIUS:
			continue
		var id: int = en.get_instance_id()
		if _told.has(id):
			continue   # 이미 말했거나 화면에 나왔던 적이다. _seen 으로 거르면 안 된다. 1400px 에서 이미 채워져 걸어가며 만나는 적을 한 번도 말하지 않는다
		if en.is_in_group("jammer"):
			continue   # 재머 = VEIL 맹점(§1). 마커도 없고 말로도 안 짚는다
		if en.has_meta("no_marker"):
			continue   # 14-1 P3 무표시 위협(§7.2) · 거짓 VEIL이 가린 신호. 말로도 못 짚는다
		var spos: Vector2 = xform * wpos
		var off: bool = spos.x < 0.0 or spos.x > view.x or spos.y < 0.0 or spos.y > view.y
		# 곧 보일 것만 말로 짚는다(화면 밖 CALL_BAND px 이내) · 감지 반경(1400) 전체를 짚으면
		# 플레이어가 볼 수 없는 것을 너무 미리 처리해 대사가 헛돈다(2026-08-15 실플레이 지적).
		# 멀리 있는 위협은 화면 끝의 표시가 계속 알리고, 말은 조우 직전에 붙는다.
		var near_view: bool = spos.x > -CALL_BAND and spos.x < view.x + CALL_BAND \
			and spos.y > -CALL_BAND and spos.y < view.y + CALL_BAND
		if off and near_view and _unseen_side(en, spos, view):
			_told[id] = true
			VeilFace.glance(spos, 1.1)
			_call_threat(en, spos, xform * ppos)
			return   # 한 번에 하나만

# 요원이 스스로 알아챌 수 없는 적인가. 가는 쪽에서 걸어오는 적은 곧 눈에 들어오므로 말하지 않는다(말하면 같은 말만 되풀이된다).
# 등 뒤, 화면의 위와 아래, 그리고 보이지 않는 곳에서 이미 겨누고 있는 적만 말로 알린다.
func _unseen_side(en: Node2D, spos: Vector2, view: Vector2) -> bool:
	if spos.y < 0.0 or spos.y > view.y:
		return true
	if en.has_method("veil_is_telegraphing") and bool(en.call("veil_is_telegraphing")):
		return true
	return (spos.x - view.x * 0.5) * float(player.get("facing")) < 0.0

func _call_threat(who: Node2D, spos: Vector2, me: Vector2) -> void:
	_last_call_t = _t
	var dir_txt: String = Loc.t(_direction_word(spos - me))
	var line: String
	if not GameState.knows("marks"):
		GameState.learn("marks")
		line = "안 보이는 쪽은 제가 보고 있습니다. 화면 끝에 표시가 뜨면 거기 적이 있는 거예요."
	elif _is_degraded():
		_called += 1
		line = Loc.t("%s에 하나 있어요. 흐려서 뭔지는 모르겠네요.") % dir_txt
	else:
		_called += 1
		line = Loc.t("%s, %s.") % [dir_txt, Loc.t(_kind_of(who))]
	veil_calls_threat.emit(line, who)

func _kind_of(who: Node2D) -> String:
	var foe := who as Enemy
	return "적 하나" if foe == null or foe.is_disguised() else (foe.title() if foe.robot else BestiaryData.title(foe.behavior.id))

# 요원이 선 자리에서 본 방향을 여덟 가지 말로 바꾼다(화면 좌표라 y 는 아래가 +). 화면 가운데를 기준으로 삼으면 안 된다.
# 카메라가 가는 쪽을 넓게 보여 주느라 요원은 가운데에 있지 않고, 바로 머리 위의 적이 "왼쪽 위"가 된다.
func _direction_word(d: Vector2) -> String:
	if d.length() < 1.0:
		return "가까이"
	var deg: float = rad_to_deg(atan2(d.y, d.x))
	if deg >= -22.5 and deg < 22.5:
		return "오른쪽"
	elif deg >= 22.5 and deg < 67.5:
		return "오른쪽 아래"
	elif deg >= 67.5 and deg < 112.5:
		return "아래쪽"
	elif deg >= 112.5 and deg < 157.5:
		return "왼쪽 아래"
	elif deg >= 157.5 or deg < -157.5:
		return "왼쪽"
	elif deg >= -157.5 and deg < -112.5:
		return "왼쪽 위"
	elif deg >= -112.5 and deg < -67.5:
		return "위쪽"
	else:
		return "오른쪽 위"

# VEIL 이 이번 프레임에 무엇을 보는지 정하고, 몸에 윤곽을 긋게 한다. 조준틀과 화면 끝의 표시는 _draw 가 _marks 를 읽어 그린다.
func _look(delta: float) -> void:
	_marks.clear()
	if player == null or not is_instance_valid(player):
		return
	var xform: Transform2D = get_viewport().get_canvas_transform()
	var view: Vector2 = get_viewport_rect().size
	var zoom: float = clampf(xform.get_scale().x, 0.5, 1.6)
	var ppos: Vector2 = player.global_position
	var degraded: bool = _is_degraded()
	# 역전 순간 일제 붕괴 · 전환 직후 잠깐 전체 마커가 강하게 흔들리고 흐려진다.
	var glitch: float = 0.0
	if degraded and _t - _degrade_t < GLITCH_DUR:
		glitch = 1.0 - (_t - _degrade_t) / GLITCH_DUR
	# 재밍 구역: 적이 그 안이면 VEIL이 못 봄(마커 없음, 플레이어 위치 무관) + 플레이어가 그 안이면 남은 마커도 사라짐.
	var jammers: Array = _active_jammers()
	var jam: float = _player_jam_intensity()
	var intf: float = 0.0 if _recon else interference   # 간섭 펄스 · 정찰 보상은 관통
	var alive: Dictionary = {}
	var fresh: Array = []                                # 이번에 처음 화면에 들어온 적 [요원과의 거리, 번호]
	for e in get_tree().get_nodes_in_group("enemy"):
		var en: Node2D = e as Node2D
		if en == null or not is_instance_valid(en) or bool(en.get("dead")):
			continue
		var rig: ActorRig = en.get_node_or_null("Visual") as ActorRig
		var key: int = _marker_key(en)
		var id: int = en.get_instance_id()
		var far: float = ppos.distance_to(en.global_position)
		var blind: bool = far > DETECT_RADIUS
		if not blind:
			alive[id] = true
			if not _seen.has(id):
				_seen[id] = _t
		if en.is_in_group("jammer"):
			blind = true   # 재머 = VEIL 맹점(§1). 마커 없음 · 밝은 본체+필드 링으로 직접 보인다
		elif en.has_meta("no_marker"):
			blind = true   # 14-1 P3 무표시 위협(§7.2) · 거짓 VEIL이 신호를 가림. 스프라이트로만 보인다
		elif not _recon and _enemy_in_jam(en, jammers):
			blind = true   # 재밍 구역 안 적은 VEIL이 못 봄 · 마커 없음. 정찰 보상은 관통(사전 좌표 확보 서사)
		elif degraded and (key % 100) < BLIND_PCT and not _recon:
			blind = true   # degradation 중 일부 위협은 VEIL이 영영 못 본다 = 요원이 직접 봐야 함 (역전의 실물)
		var phase: float = float(key % 997) * 0.0131
		if degraded and fmod(_t * 0.9 + phase, 1.0) < 0.45:
			blind = true   # 주기의 ~45%는 VEIL이 못 봄 → 마커 꺼짐 (평시 대비 확실히 더 자주)
		if not LightsOut.drawn(en.global_position):
			blind = true   # 불이 꺼진 직후. VEIL 이 훑고 지나갈 때 처음 본 것처럼 다시 긋는다
			_met.erase(id)
		if blind:
			if not en.has_meta("heard"):       # 눈을 잃은 VEIL 이 소리로 잠깐 짚은 몸은 NightRail 이 긋는다
				_lose(rig)
			continue
		var danger: bool = en.has_method("veil_is_telegraphing") and en.veil_is_telegraphing()
		var hot: float = move_toward(float(_hot.get(id, 0.0)), 1.0 if danger else 0.0, delta * (12.0 if danger else 4.0))
		_hot[id] = hot
		var col: Color = CALM.lerp(WARN, hot)
		var alpha: float = 1.0 - smoothstep(0.35, 0.95, maxf(jam, intf))
		var broken: float = maxf(maxf(jam, intf), glitch)
		if degraded:
			broken = maxf(broken, 0.42 + 0.22 * sin(_t * 6.0 + phase))
			alpha *= clampf(0.62 + 0.3 * sin(_t * 6.0 + phase), 0.35, 0.92)
		if en.has_meta("forged"):
			# 남이 그려 넣은 윤곽(StageNight). 들통나면 보라로 물들며 찢긴다. 주인이 따로 있는 것(NightStolen)은 떨릴 때마다 보라가 비친다
			var torn: float = en.get_meta("forged")
			var sway: float = en.get_meta("sway", 0.0)
			col = col.lerp(RIVAL, minf(maxf(torn * 4.0, sway * 1.5), 1.0))
			broken = maxf(broken, maxf(torn, sway))
			alpha *= 1.0 - smoothstep(0.55, 1.0, torn)
		if alpha <= 0.01:
			_lose(rig)
			continue
		var spos: Vector2 = xform * _body_mid(en)
		var on_screen: bool = spos.x >= 0.0 and spos.x <= view.x and spos.y >= 0.0 and spos.y <= view.y
		var age: float = _t - float(_seen[id])
		var body: bool = false
		if on_screen:
			_told[id] = true
			if not _met.has(id):
				fresh.append([far, id])
				_lose(rig)
				continue
			age = _t - float(_met[id])
			if age < 0.0:                                    # 차례를 기다리는 중이다
				_lose(rig)
				continue
			if rig != null:
				var line: Color = col
				line.a = lerpf(lerpf(0.66, 0.96, LightsOut.dark), 1.0, hot) * alpha
				if hot > 0.0:
					line.a *= 0.86 + 0.14 * sin(_t * 11.0)
				body = rig.veil_line(line, clampf(age / FADE_IN, 0.0, 1.0), broken, lerpf(1.5 + 0.35 * LightsOut.dark, 2.1, hot))
		else:
			_lose(rig)
			alpha *= clampf(age / 0.23, 0.0, 1.0)
		if degraded or glitch > 0.0:
			spos += Vector2(sin(_t * 37.0 + phase * 76.0), cos(_t * 41.0 + phase * 76.0)) * 6.0 * glitch
		_marks.append({"id": id, "who": en, "at": spos, "half": _body_half(en) * zoom, "col": Color(col, alpha), "hot": hot, "age": age, "on": on_screen, "body": body})
	# 여럿이 한꺼번에 보이면 가까운 쪽부터 하나씩 짚는다. 훑어보는 눈의 움직임이 여기서 나온다.
	fresh.sort()
	for f in fresh:
		_met[f[1]] = maxf(_t, _mark_free)
		_mark_free = float(_met[f[1]]) + MARK_GAP
	# 화면 귀퉁이의 눈도 같은 것을 본다. 공격하려는 적이 먼저이고, 없으면 방금 짚은 적이다.
	VeilFace.lose(maxf(smoothstep(0.0, 0.4, maxf(jam, intf)), away))
	var worst: float = 0.25
	for m in _marks:
		if m["on"] and float(m["hot"]) > worst:
			worst = float(m["hot"])
			VeilFace.glance(m["at"], 0.25, true)
	if worst <= 0.25:
		for m in _marks:
			if m["on"] and float(m["age"]) < 0.10:
				VeilFace.glance(m["at"], 0.60)
	# 사라진 적 정리 (메모리 · 무한 증가 방지)
	if _seen.size() > alive.size():
		for k in _seen.keys():
			if not alive.has(k):
				for book in [_seen, _met, _told, _hot]:
					(book as Dictionary).erase(k)

func _lose(rig: ActorRig) -> void:
	if rig != null:
		rig.veil_line(Color(0.0, 0.0, 0.0, 0.0))

func _draw() -> void:
	if player == null or not is_instance_valid(player):
		return
	var view: Vector2 = get_viewport_rect().size
	# 세계가 멈춘 사이에는 _look 이 돌지 않는데 그리기는 다시 불릴 수 있다(고르는 창이 닫힐 때). 그동안 사라진 적은 여기에서 뺀다.
	_marks = _marks.filter(func(m: Dictionary) -> bool: return is_instance_valid(m["who"]))
	if LightsOut.hides() or NightRules.on:
		for m in _marks:
			if m["on"]:
				_draw_reach(m)
	for m in _marks:
		var col: Color = m["col"]
		var at: Vector2 = m["at"]
		if not m["on"]:
			# 어두운 방에서는 요원을 찾거나 겨누는 경비만 화면 끝에 알린다. 제자리를 지키는 경비까지 알리면 표시가 꺼지지 않는다.
			if NightRules.on and (m["who"] as Enemy).senses.mood == EnemySenses.Mood.UNAWARE:
				continue
			_draw_edge_mark(at, view, col, m["who"] as Node2D)   # 화면 밖 · VEIL의 봄이 빛나는 곳. 또렷하게.
		else:
			_draw_mark(m)
	_draw_thread(view)
	# ── 정찰 POI 마커(보상 재정의 2026-08-21) · 숨은 요소(레버·비밀 칸·미리 놓인 보급품)를
	# 청색으로 짚는다. 거리 제한 없음(사전 정찰 데이터 서사) + 재밍·간섭 관통(alpha 감쇠 없이).
	# 화면 밖은 가장자리의 작은 속빈 다이아 점 · 적을 알리는 표시와 모양을 갈라 혼동 방지.
	if _recon:
		var xform: Transform2D = get_viewport().get_canvas_transform()
		for p in get_tree().get_nodes_in_group("recon_poi"):
			if not (p is Node2D) or not is_instance_valid(p):
				continue
			var pn: Node2D = p as Node2D
			if pn.is_in_group("lever") and (pn.get("locked") or pn.get("active")):
				continue   # 이미 당긴 레버 · 발견이 끝난 요소는 짚지 않는다
			var pspos: Vector2 = xform * pn.global_position
			var on_scr: bool = pspos.x >= 0.0 and pspos.x <= view.x and pspos.y >= 0.0 and pspos.y <= view.y
			if on_scr:
				_draw_poi_marker(pspos)
			else:
				_draw_poi_edge_dot(pspos, view)

# 표식을 거는 자리는 몸 가운데다. 땅에 선 적은 원점이 발밑이라, 원점에 걸면 표식이 반쯤 바닥에 묻힌다.
# 판정 네모는 어깨 높이까지라, 머리까지 둘러싸이게 가운데를 조금(판정 높이의 1/8) 올린다.
func _body_mid(en: Node2D) -> Vector2:
	for c in en.get_children():
		if c is CollisionShape2D:
			var at: Vector2 = (c as CollisionShape2D).position
			return en.global_position + at * 1.25
	return en.global_position

# 적마다 고정된 값. 시야 붕괴 때 VEIL이 못 보는 적과 깜빡임 위상을 이 값으로 고른다.
# 객체 번호(get_instance_id)를 쓰면 부팅 때 만들어진 객체 수에 따라 고르는 적이 달라져,
# 코드 파일만 나눠도 화면 비교가 거짓으로 어긋난다(2026-12-22).
func _marker_key(en: Node2D) -> int:
	if not en.has_meta("veil_key"):
		_key_next += 1
		en.set_meta("veil_key", absi(hash(Vector2i(_key_next, GameState.current_stage * 16 + GameState.current_segment))))
	return int(en.get_meta("veil_key"))

# 몸을 감싸는 틀의 반너비와 반높이. 판정 네모에 머리와 총이 나오는 만큼을 더한다.
func _body_half(en: Node2D) -> Vector2:
	if not en.has_meta("veil_half"):
		var half := Vector2(18.0, 28.0)
		for c in en.get_children():
			if c is CollisionShape2D and (c as CollisionShape2D).shape != null:
				half = (c as CollisionShape2D).shape.get_rect().size * 0.5 * (c as CollisionShape2D).scale.abs()
				break
		en.set_meta("veil_half", Vector2(maxf(half.x, 12.0) + 9.0, maxf(half.y, 12.0) * 1.12 + 7.0))
	return en.get_meta("veil_half") as Vector2

# 정찰 POI · 화면 안: 작은 틀 + 중심점 + 느린 맥동(점멸 아님 · 광과민 배려).
# 위협 표시보다 작고 차분한 청색 · "위험"이 아니라 "챙길 것"으로 읽히게. 마름모는 줍는 경험치 조각의 모양이라 쓰지 않는다.
func _draw_poi_marker(pos: Vector2) -> void:
	var pulse: float = 0.72 + 0.18 * sin(_t * 2.6)
	var r: float = 12.0 + 1.5 * sin(_t * 2.6)
	_draw_frame(pos, Vector2(r, r), Color(POI, pulse), 1.6)
	draw_circle(pos, 2.2, Color(POI, pulse * 0.9))

# 정찰 POI · 화면 밖: 가장자리에 작은 고리(방향만, 적을 알리는 표시와 구분).
func _draw_poi_edge_dot(spos: Vector2, view: Vector2) -> void:
	var edge: Vector2 = Vector2(
		clamp(spos.x, EDGE_MARGIN, view.x - EDGE_MARGIN),
		clamp(spos.y, EDGE_MARGIN, view.y - EDGE_MARGIN))
	draw_arc(edge, 5.0, 0.0, TAU, 20, Color(POI, 0.75), 1.6, true)

# 화면 안의 적 하나. 윤곽은 몸이 스스로 그리고 여기서는 조준틀만 그린다. 틀은 새로 짚은 순간에 조여들었다가 사라지고,
# 공격이 임박하면 다시 붙어 맥박친다. 색만으로 위험을 알리지 않기 위해서이기도 하다.
func _draw_mark(m: Dictionary) -> void:
	if (m["who"] as Node).has_meta("known"):       # 거짓인 줄 알므로 짚어 주지 않는다(NightStolen)
		return
	var col: Color = m["col"]
	var hot: float = m["hot"]
	var age: float = m["age"]
	var show: float = clampf(age * 7.0, 0.0, 1.0) * (1.0 - smoothstep(FRAME_T * 0.62, FRAME_T, age))
	if not m["body"]:
		show = maxf(show, 0.55)                    # 윤곽을 그을 수 없는 몸은 틀이 계속 남는다
	show = maxf(show, hot)
	if show <= 0.01:
		return
	var close: float = 1.0 - clampf(age / FADE_IN, 0.0, 1.0)
	var grow: float = 1.0 + close * close * 0.85 + 0.05 * hot * sin(_t * 11.0)
	_draw_frame(m["at"], (m["half"] as Vector2) * grow, Color(col, col.a * show * lerpf(0.8, 1.0, hot)), lerpf(1.6, 2.4, hot))

# 어둠 속에서 이 적이 볼 수 있는 자리(LightsOut.in_view 와 같은 모양). 여기 들어가지 않으면 들키지 않는다.
# 부채꼴의 아랫부분은 적이 딛고 선 바닥에서 자른다. 늘 요원을 아는 종류와 이미 싸우는 적에게는 그리지 않는다.
# 손전등을 켠 경비에게도 그리지 않는다. 비추는 빛이 곧 그 경비가 보는 자리다(EnemySenses._in_view).
func _draw_reach(m: Dictionary) -> void:
	var en := m["who"] as Enemy
	if en == null or en.senses == null or en.lantern or not en.behavior.wakes or (en.harmless and not en.has_meta("forged")) or en.senses.engaged() or en.senses.dazed > 0.0:
		return
	if en.has_meta("known"):           # 거짓인 줄 아는 윤곽에는 시선이 없다(NightStolen)
		return
	var xform: Transform2D = get_viewport().get_canvas_transform()
	var eye: Vector2 = xform * (en.global_position + Vector2(0.0, EnemySenses.EYE_Y))
	var foot: float = (xform * en.global_position).y
	var far: float = (NightRules.stage.reach if NightRules.on else LightsOut.SEE) * xform.get_scale().x
	var wide: float = atan(LightsOut.SLOPE)
	var a: float = (m["col"] as Color).a * clampf(float(m["age"]) * 2.0 - 0.6, 0.0, 1.0)
	var pts := PackedVector2Array([eye])
	var cols := PackedColorArray([Color(REACH, 0.30 * a)])
	var ask: PhysicsRayQueryParameters2D = null
	if NightRules.on:                  # 벽과 발판과 상자에 가린 곳은 비워 그린다. 그 뒤에 서면 안 보인다
		ask = PhysicsRayQueryParameters2D.new()
		ask.collision_mask = 1
		ask.from = xform.affine_inverse() * eye
	for i in 13:
		var ray: Vector2 = Vector2.from_angle(lerpf(-wide, wide, i / 12.0)) * far
		var at := eye + Vector2(ray.x * en.dir, ray.y)
		if ask != null:
			ask.to = xform.affine_inverse() * at
			var hit: Dictionary = player.get_world_2d().direct_space_state.intersect_ray(ask)
			if not hit.is_empty():
				at = xform * (hit["position"] as Vector2)
		if at.y > foot:
			at = eye.lerp(at, (foot - eye.y) / (at.y - eye.y))
		pts.append(at)
		cols.append(Color(REACH, 0.05 * a))
	draw_polygon(pts, cols)
	draw_polyline(pts.slice(1), Color(REACH, 0.42 * a), 1.4, true)

# 네 모서리만 있는 틀
func _draw_frame(at: Vector2, half: Vector2, col: Color, width: float) -> void:
	var arm := Vector2(minf(half.x * 0.55, 12.0), minf(half.y * 0.45, 12.0))
	for k in 4:
		var side := Vector2(1.0 if k & 1 else -1.0, 1.0 if k & 2 else -1.0)
		var c: Vector2 = at + half * side
		draw_polyline(PackedVector2Array([c - Vector2(arm.x * side.x, 0.0), c, c - Vector2(0.0, arm.y * side.y)]), col, width, true)

# VEIL 의 얼굴에서 who 까지 실을 뻗어 secs 초 동안 짚는다. "저 포탑"처럼 말로 가리킬 때만 쓴다. 말 없이 뻗거나 다른 말을 하는 동안 뻗으면,
# 처음 하는 사람은 그 말이 실이 닿은 것의 이야기인 줄 안다(2026-12-26). 화면에 있는 것만 짚고, 화면에서 벗어나면 거둔다.
# 전에는 첫 적의 옆에 "VEIL"이라고 적었다. 처음 보는 사람은 그것을 적의 이름으로 읽었다(2026-12-26).
func point(who: Node2D, secs: float, off: Vector2 = Vector2.ZERO) -> void:
	if who == null or VeilFace.seat == Vector2.INF:
		return
	_held = who
	_held_at = _t
	_held_for = secs
	_held_off = off

# 짚던 것을 놓는다.
func let_go() -> void:
	_held_for = minf(_held_for, maxf(0.0, _t - _held_at))

# 실은 얼굴에서 뻗어 나가 짚는 것의 몸에 닿고, 살짝 처진 채로 떨리다가 스러진다. 빛알 하나가 실을 타고 간다.
func _draw_thread(view: Vector2) -> void:
	if _held_at < 0.0:
		return
	var age: float = _t - _held_at
	if age > _held_for + THREAD_OUT or not is_instance_valid(_held) or VeilFace.seat == Vector2.INF:
		_held_at = -1.0
		return
	var fade: float = 1.0 - clampf((age - _held_for) / THREAD_OUT, 0.0, 1.0)
	var from: Vector2 = VeilFace.seat + Vector2(-6.0, 18.0)          # 두건의 턱 밑
	var mid: Vector2 = get_viewport().get_canvas_transform() * (_body_mid(_held) + _held_off)
	if not Rect2(Vector2.ZERO, view).has_point(mid):
		let_go()
	var to: Vector2 = mid.clamp(Vector2(40.0, 40.0), view - Vector2(40.0, 40.0))
	var shy: float = _body_half(_held).length() * 0.62 if _held is Enemy else 5.0      # 적은 몸의 둘레에서 멎고, 장치와 빛줄기에는 닿는다
	to += (from - to).normalized() * minf(shy, from.distance_to(to) * 0.5)
	var run: float = 1.0 - pow(1.0 - clampf(age / THREAD_IN, 0.0, 1.0), 3.0)
	var sag: float = clampf(from.distance_to(to) * 0.055, 8.0, 44.0) * (1.0 + 0.35 * exp(-age * 2.2) * sin(age * 13.0))
	var pts: PackedVector2Array = PackedVector2Array()
	for i in 29:
		var u: float = float(i) / 28.0 * run
		pts.append(from.lerp(to, u) + Vector2(0.0, sag * 4.0 * u * (1.0 - u)))
	draw_polyline(pts, Color(CALM, 0.10 * fade), 6.0, true)
	draw_polyline(pts, Color(CALM, 0.62 * fade), 1.4, true)
	if run > 0.98:
		draw_circle(to, 3.0, Color(CALM, 0.85 * fade))
		var bead: Vector2 = pts[int(fposmod(age - THREAD_IN, 0.9) / 0.9 * 28.0)]
		draw_circle(bead, 2.2, Color(0.86, 0.97, 1.0, 0.9 * fade))

# 화면 밖에 적이 있다는 표시. 바깥을 가리키는 부리가 달린 원 안에 적의 모습을 넣는다.
# 전에는 화살표만 두었다. 처음 보는 사람은 그것을 "저리로 가라"로 읽었다(2026-12-26).
func _draw_edge_mark(spos: Vector2, view: Vector2, col: Color, who: Node2D) -> void:
	var dir: Vector2 = spos - view * 0.5
	if dir.length() < 1.0:
		return
	dir = dir.normalized()
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var pad: float = EDGE_MARGIN + 3.0
	var at: Vector2 = spos.clamp(Vector2(pad, pad), view - Vector2(pad, pad))
	for plate: Rect2 in VeilFace.plates:               # 구석의 정보 칸에 깔리면 칸의 아래나 옆으로 비킨다
		var box: Rect2 = plate.grow(PLATE + 11.0)
		if box.has_point(at):
			if absf(dir.x) * view.y > absf(dir.y) * view.x:
				at.y = box.end.y
			else:
				at.x = box.position.x if box.get_center().x > view.x * 0.5 else box.end.x
	draw_colored_polygon(PackedVector2Array([at + dir * (PLATE + 9.0), at + dir * (PLATE - 1.0) + perp * 7.5, at + dir * (PLATE - 1.0) - perp * 7.5]), col)
	draw_circle(at, PLATE, Color(0.02, 0.05, 0.07, 0.78 * col.a))
	draw_arc(at, PLATE, 0.0, TAU, 40, col, 1.8, true)
	var one := who as Enemy
	if one != null and one.behavior != null and one.behavior.flies:
		draw_colored_polygon(PackedVector2Array([at + Vector2(-4.5, -1.5), at + Vector2(4.5, -1.5), at + Vector2(3.0, 4.0), at + Vector2(-3.0, 4.0)]), col)
		for s: float in [-1.0, 1.0]:
			draw_line(at + Vector2(3.5 * s, -0.5), at + Vector2(7.0 * s, -4.0), col, 1.8, true)
			draw_line(at + Vector2(3.4 * s, -4.6), at + Vector2(10.4 * s, -4.6), col, 1.8, true)
	else:
		# 총을 든 사람. 총구는 요원이 있는 쪽을 본다
		var s: float = -1.0 if dir.x > 0.0 else 1.0
		draw_circle(at + Vector2(-1.6 * s, -4.4), 3.9, col, true, -1.0, true)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-7.4 * s, 9.4), at + Vector2(-7.0 * s, 3.2), at + Vector2(-4.4 * s, 0.8),
			at + Vector2(1.4 * s, 0.8), at + Vector2(3.4 * s, 2.6), at + Vector2(3.4 * s, 9.4)]), col)
		draw_line(at + Vector2(1.0 * s, 3.4), at + Vector2(12.0 * s, 1.0), col, 2.6, true)
