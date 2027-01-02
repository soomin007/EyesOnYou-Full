extends Node

# 게임 전체가 함께 쓰는 값과 규칙. 저장과 측정은 scripts/state/ 의 도우미가 맡고, 여기에는 값과 얇은 전달만 둔다.
# 바깥에서는 도우미를 직접 부르지 않고 늘 GameState 로 부른다.
#   SettingsStore     settings.cfg (환경 설정, 키, 만난 적과 완주 기록)
#   RivalMemory       settings.cfg 의 rival 절 (라이벌이 회차를 넘어 기억하는 것)
#   RunStore          run.cfg (이어하기) 와 런 상태의 필드 목록
#   PalimpsestStore   palimpsest.cfg (막 경계 스냅샷, 기록 재진입)
#   StageMetrics      스테이지 측정, 맵별 기록, 능숙도 판정
#   PlaystyleProfile  playstyle.cfg (플레이 습관. 봇이 읽는다)
var _metrics: StageMetrics = StageMetrics.new()
var _habits: PlaystyleProfile = PlaystyleProfile.new()

# 입력 모드 · 마지막으로 들어온 이벤트가 키보드/마우스인지 패드인지 추적.
# UI hint 라벨/키캡 표지가 이 값에 따라 실시간 swap된다.
# 변경 시 input_kind_changed 시그널 → 각 UI가 _refresh_hints 갱신.
signal input_kind_changed(kind: String)
# 스킬 티어가 바뀔 때 · Player가 캐릭터 부착물(파우치·윙 등) 외형을 갱신하는 데 사용.
signal skills_changed
const PAD_AXIS_DEADZONE: float = 0.4
var last_input_kind: String = "kb"  # "kb" | "pad"

const TOTAL_STAGES: int = 15   # 5막 골격(2026-07-07): 각 막 3스테이지 × 5 = 15. ACTS 합과 일치.
# 막(Act) 정의 · 가변 개수. 5막 재구조화(rival_veil_concept §6·§11 골격): 침투/잠입/핵심부(SENTINEL)/
# 추적/대면(회수·처리·탈출). 불변식: 각 막 stages 합 == TOTAL_STAGES. boss 필드는 문서용(스폰은 MapData 구동).
# 막 구조를 바꾸면 scripts/state/RunStore.gd 의 RUN_VERSION 도 올린다. 안 올리면 옛 이어하기가 새 구조로 열린다.
# 내부 스테이지(0-based): 막1 0-2 / 막2 3-5 / 막3 6-7 전투+8 SENTINEL(lab) / 막4 9-11 / 막5 12 전투+13 회수+14 탈출.
const ACTS: Array = [
	{"id": "act1", "name": "침투",   "bgm": "early",    "stages": 3, "boss": ""},
	{"id": "act2", "name": "잠입",   "bgm": "mid_late", "stages": 3, "boss": ""},
	{"id": "act3", "name": "핵심부", "bgm": "boss",     "stages": 3, "boss": "sentinel"},
	# 막4/5 bgm은 실데이터(2026-08-10, act4_bgm_plan §4) · Stage._apply_bgm_for_current_route가
	# 막4+에서 이 필드로 선곡한다(막1~3은 라우트 매핑 유지, 막1~3 bgm 필드는 문서용).
	{"id": "act4", "name": "추적",   "bgm": "pursuit",  "stages": 3, "boss": ""},
	{"id": "act5", "name": "대면",   "bgm": "confront", "stages": 3, "boss": ""},
]
const SCORE_THRESHOLD: int = 4
# QA 하니스(VerifyShots·BotRunner 등 도구 씬 직부팅)가 _ready에서 켠다 · user:// 저장 4종
# (settings/run/palimpsest/playstyle)과 run.cfg 삭제를 전면 차단해, 스테이징된 상태가
# 실사용자 저장 파일을 덮는 오염을 막는다(2026-08-24, "에디터마다 설정 리셋" 원인).
var persist_blocked: bool = false
# 디버그 파생 런(2026-08-25 상태 감사 A-9/B-1) · 연습장 "14-2 실런"·엔딩 미리보기처럼
# 디버그 탭에서 갈라져 나온 흐름. true인 동안 run.cfg 저장/삭제와 팔림프세스트 승격을 막아
# 실런 세이브·재진입 기록이 디버그 상태로 오염되지 않게 한다. reset()이 끈다.
var debug_preview_run: bool = false

# 디버그 탭에서 갈라져 나온 판인가(연습장, 검증 직행, 결말 미리보기). 이런 판은 저장 파일과 회차를 넘는 기록에 손대지 않는다.
# 저장하거나 기록을 남기는 코드는 위의 깃발을 하나씩 보지 말고 모두 이것에게 묻는다.
func is_side_trip() -> bool:
	return playground_active or debug_preview_run

# 막 시작 검문 스냅샷(2026-08-25 상태 감사 A-1/A-3/A-6) · 사망 = 막 되감기가 스테이지
# 파생 상태(선택 집계·1회성 보상·막 컷씬 플래그)도 함께 되감도록, 막 시작 시점 값을 보관한다.
# route_history 절단과 한 몸: 기록에서 지운 선택의 집계가 남으면 재선택이 이중 집계된다.
const ACT_CHECKPOINT_FIELDS: Array = [
	"rec_count", "followed_count", "aggression_score", "trust_score", "shared_hardship",
	"score", "rival_lure_shown", "rival_lure_followed",
	"veilsight_recon_active", "veilsight_recon_next", "recon_note_pending",
	"rival_lock_beat4_shown", "rival_lock_beat5_shown", "bonus_line_last_stage", "heal_shards", "held", "taken",
]
var act_checkpoint: Dictionary = {}

func capture_act_checkpoint() -> void:
	act_checkpoint = {}
	for f in ACT_CHECKPOINT_FIELDS:
		act_checkpoint[f] = get(f)

func _restore_act_checkpoint() -> void:
	for f in ACT_CHECKPOINT_FIELDS:
		if act_checkpoint.has(f):
			set(f, act_checkpoint[f])
# 플레이 피드백 설문(구글 폼). 첫 화면과 크레딧 끝의 "피드백 보내기"가 연다. 두 폼의 문항은 같다(docs/release/feedback_form.md).
# 한국어로 하는 사람에게는 한국어 폼을, 나머지 말로 하는 사람에게는 영문 폼을 연다.
const FEEDBACK_KO: String = "https://docs.google.com/forms/d/e/1FAIpQLSdoK0e8HgYJhIK7mGwBpJTK-GkhjrBy_qTARBJq4VSWwh-xpg/viewform"
const FEEDBACK_EN: String = "https://docs.google.com/forms/d/e/1FAIpQLSdRMlXfWgZDWDG8lc7P8mfN9CuPkj-uViQYwGGGiDLlnRIjpw/viewform"
# 모든 플레이어가 기본 보유하는 베이스라인 스킬 (트리 외)
# 자료형: Dictionary[String, int] · line_id → 보유 티어 (베이스라인은 항상 1).
const STARTING_SKILLS: Dictionary = {"dash": 1, "double_jump": 1}
# 표준 빌드(lv18 = 17픽 · "레벨 N = N-1픽" 계약 · 실런 14-1 도달 시점 근사) · 설정 디버그 "검증 직행"과
# SentinelAudit 하니스가 같은 배열을 참조한다(복제 드리프트 방지 · 2026-09-11). add_skill 경유로 쌓아
# 즉시 효과(hp 라인 최대 체력)도 실런과 같게 적용된다.
const STANDARD_BUILD_LV18: Array = [
	# 고르는 차례대로 적는다. 앞에서부터 몇 장을 떼어도 그 막에서 고를 수 있는 단계다(SkillTreeData.OPEN_ACT).
	"fire_boost", "multishot", "glide", "hp",                                                # 막 1에서 네 장, 첫 단계만
	"fire_boost", "multishot", "explosive", "hp", "dash_boost", "glide", "explosive", "dash_boost", "barrier",   # 막 2와 3에서 아홉 장, 둘째 단계까지
	"fire_boost", "multishot", "glide", "hp",                                                # 막 4와 5에서 네 장, 셋째 단계
]

var current_stage: int = 0
var death_count: int = 0
var score: int = 0

# --- 실력 추적 (VEIL 적응형 맵 추천) ---
# 피격·죽음을 스테이지 단위로 모아 "고전했나/잘했나"를 읽고 추천 톤을 정한다.
# baseline은 record_route_choice(스테이지 진입 직전)에서, 마감은 on_stage_clear에서.
# 죽음 재시도는 같은 baseline..clear 창에 누적돼 자연히 "고전" 신호가 된다.
# 재는 일은 StageMetrics 가 하고, 저장되는 결과만 여기 둔다.
var hits_taken: int = 0              # 누적 피격 수 (take_hit이 invuln 통과 시 +1)
var recent_stage_hits: Array = []    # 최근 스테이지별 피격 수 (최대 2)
var recent_stage_deaths: Array = []  # 최근 스테이지별 죽음 수 (최대 2)
var last_stage_secs: float = 0.0     # 직전 스테이지 소요 시간 (참고용)

# 어투 trust 재설계(2026-06-13, veil_trust_arc.md §3) · 따뜻함=관계, 0에서 climbing.
# 추천 따라 클리어 +2 / 함께 고비 +2 / 독립 성공 +0. 클리어 시점(on_stage_clear)에 적립.
var trust_score: int = 0
var aggression_score: int = 0
var shared_hardship: int = 0      # 함께 고비를 넘긴 횟수 · WARM 취약함 게이트(§3.5)
var rec_count: int = 0            # VEIL이 추천을 제시한 스테이지 수 · 엔딩 수용률 분모(§3.3)
var followed_count: int = 0       # 그중 추천을 따른 수 · 엔딩 수용률 분자
var route_history: Array = []
var last_veil_recommended_route: String = ""
var followed_veil_last_choice: bool = false

# VEIL 시야 붕괴(ACT3 degradation)가 한 번 시작되면 이후 맵에서도 계속 어두운 상태 유지.
# VeilSight.begin_degradation()에서 켜고, VeilSight._ready가 이 값을 보고 시작부터 degraded.
var veil_degraded: bool = false
# 시야 역전 onset 맵에서 "진입부터 붕괴" 처리를 위한 1회용 신호 · record_route_choice가 켜고
# Stage._ready가 진입 역전 멘트 1회 소비 후 끈다(중간 글리치·자막 겹침 제거, 사용자 보고).
var veil_reversal_pending: bool = false

# ??? 방문(진실 목격) · 막3 전투 풀의 ??? 분기를 클리어하면 켜진다. 특수 '진실' 엔딩(9개 중 +1)의 신호.
# 런 단위(run.cfg 영속) · reset()/start_main_game()에서 해제. 영속 카운트 hidden_visit_count(도감류)와는 별개.
var truth_seen: bool = false

# VEIL 이 한 번 설명한 것들. 판이 바뀌어도 남아서, 이미 들은 사람에게는 되풀이하지 않는다(2026-12-26 "베일이 너무 열심히 알려주고,
# 쓸데없는 대사도 많아서"). 전에는 저마다 다른 변수로 한 판에 한 번씩 말해, 판을 새로 시작할 때마다 드론과 포탑을 처음부터 다시 배웠다.
# 훈련 구역을 다시 하면 비운다. 어두운 방에서 배운 것은 이름이 "dark_" 로 시작한다(StageNight.LESSONS).
var explained: Array = []
var _side_trip_topics: Array = []      # 시험판과 디버그 판에서 들은 것. 기록에는 남기지 않는다
# 이스터에그 · 평화주의(발포 0 클리어) VEIL 대사를 이번 런에 이미 띄웠는가(런당 1회). 비영속, reset에서 초기화.
var pacifist_line_shown: bool = false
# 한 판에 한 번만 하는 말의 이름. 설명이 아니라 그때의 사정을 알리는 말이라 다음 판에서는 다시 한다.
var said_this_run: Array = []
# 이번 판에서 황금색 적을 만났는가. 한 판에 한 번만 나온다. 쓰러져서 막을 다시 해도 또 나오지 않는다.
var shiny_met: bool = false
# 정찰 보상(reward_type "recon") · 클리어 시 next를 켜고, 다음 record_route_choice에서
# active로 승격(그 스테이지 전체 유효 · 사망 재시도 포함). run.cfg 저장으로 이어하기 생존.
var veilsight_recon_next: bool = false
var veilsight_recon_active: bool = false
var recon_note_pending: bool = false      # 발동 스테이지 진입 1회 안내 자막(맵당 1회, 재시도 제외)
# 클리어 화면 보상 안내 한 줄("기록 1칸 회복" 등) · on_stage_clear가 채우고 Stage가 소비.
var last_clear_reward_note: String = ""

# 막3 핵심부(lab) 보스 처치 후 데이터 회수 연출 → "처리 선택"(DisposalChoiceOverlay)에서 고른 값.
# 엔딩 9개의 처리 축(반출/파기/은닉/잔류). 런 단위 · reset()/start_main_game()에서 해제, run.cfg 영속.
const DISPOSAL_EXTRACT: String = "extract"   # 반출 · 의뢰대로 외부로 가지고 나간다(VEIL 폐기/노출).
const DISPOSAL_DESTROY: String = "destroy"   # 파기 · 드라이브를 소각한다(아무도 못 가짐).
const DISPOSAL_CONCEAL: String = "conceal"   # 은닉 · 빼돌려 요원이 보관한다(의뢰 배신).
const DISPOSAL_LEAVE: String = "leave"       # 잔류 · 건드리지 않고 그 자리에 둔다(시설에 남김).
var disposal_choice: String = ""
# 14-1 최종 보스전에서 닿은 단계(0~3, scripts/final/FinalRun.gd). 쓰러지면 처음이 아니라 닿은 단계의 처음부터 다시 한다.
# run.cfg 에 저장하고, 이어 해도 같은 단계에서 시작한다. 보스를 이기면(FinalStage)과 reset(), start_main_game() 에서 0 으로 돌린다.
var rival_phase_reached: int = 0
# 막 3의 보스 SENTINEL 에게서 닿은 페이즈(0~3)와, 이미 떨어뜨리느라 망가진 구멍의 x. 규칙은 위와 같다(SentinelDirector, SentinelSteam).
var boss_phase_reached: int = 0
var boss_holes: Array = []
# 14-2 코어 대면 터널 실런 모드(§7.1 ④) · Stage가 보스 클리어 → 터널 전환 직전에 켠다.
# CoreTunnel이 읽어 목격 비트에서 회수 리드아웃·고백·처리 선택을 실행(꺼져 있으면 연습장 프로토).
# 해제: 처리 선택 완료(터널 → 브리핑) + reset()/start_main_game().
var core_tunnel_live: bool = false
# §4 상충 추천 축적(§9 간파율 기초) · 막4+ 루트 선택에서 라이벌 유인이 떠 있던 횟수/따른 횟수.
# 런 단위(reset 초기화). 엔딩 게이트(§9.1 "거짓 많이 따름" 축)의 원료. run.cfg·스냅샷 영속.
var rival_lure_shown: int = 0
var rival_lure_followed: int = 0

# 기록 재진입(팔림프세스트, replay_support_plan §2) · 막 경계 스냅샷에서 재개한 런인가.
# reset()/start_main_game()에서 해제(지속 플래그 경계 원칙). reentry_line_pending은
# 재개 직후 첫 브리핑이 1회 소비(재진입 시스템/VEIL 멘트).
var reentry_run: bool = false
var reentry_act: int = -1
var reentry_line_pending: bool = false

# ─── 라이벌 기억(축 C, replay_support_plan §4) · settings.cfg rival/ 섹션 영속. ───
# 세계관 근거 = 관측 프레임의 팔림프세스트 비대칭(STORY.md): 라이벌은 시설 안에 있어 소거 권한
# 밖 · 유일하게 회차를 기억한다. §9 간파율 게이트의 데이터 기초를 겸한다(이중 목적).
var rival_last_disposal: String = ""          # 직전 완주 런의 처리 선택
var rival_disposal_counts: Dictionary = {}    # 처리 id → 누적 횟수
var rival_last_held: Dictionary = {}          # 직전 완주 런에서 맡기거나 끊은 장치(held 와 같은 꼴)
var rival_lure_shown_total: int = 0           # 상충 추천 누적 노출(간파율 분모)
var rival_lure_followed_total: int = 0        # 그중 따른 횟수(간파율 분자)
var rival_kills: int = 0                      # 14-1 처치 누적
var rival_reentry_count: int = 0              # 기록 재진입 사용 누적

var skills: Dictionary = {}
var current_route_id: String = ""
# 방 체인(map_identity_rework §2) · 현재 맵의 세그먼트 인덱스. MapData.get_layout이 읽어
# segments 배열에서 해당 방을 돌려준다. 세그먼트 전환(Stage)만 +1, 그 외(맵 선택·사망·리셋·
# 이어하기 로드·디버그 점프)는 전부 0으로 · "사망은 체인 첫 방부터" 문법. 직렬화 안 함
# (run.cfg 자동저장은 RouteMap 진입 시점이라 체인 중간 상태가 저장될 일 없음).
var current_segment: int = 0
var current_route_tags: Array = []
var current_route_risk: int = 1   # 1~3, 적 수 배율 + 행동 강화에 사용
# 보상 축 개편(2026-08-19): 클리어 XP = risk. reward_type은 부가 효과 종류
# ("xp" 경험치 +2 / "record" 기록 1칸 / "recon" 다음 구간 숨은 요소 표시(재정의 08-21) / "" 없음).
var current_route_reward_type: String = ""
# 사망 재개 방식 · register_death가 결정(true = 보스방에서 죽어 그 자리 처음부터). Death 씬은 이
# 플래그만 본다 · current_route_id로 판정하면 막 되감기 후 "직전에 깬 맵"이 보스방(lab)일 때
# 막4 사망이 SENTINEL로 끌려간다(2026-08-29 실사고 · 8/25 A-2 재고정 + lab 예외의 결합).
var death_restart_in_place: bool = false

# 시설의 장치 다섯. 앞의 둘은 지하철역에서, 뒤의 셋은 지하 승강장에서 맡길지 끊을지를 정한다.
const DEVICES: Array = ["gun", "train", "steam", "spark", "weight"]

# 시설의 장치를 VEIL 에게 맡겼는가. 장치의 이름(gun 포탑, train 열차) → 1 맡겼다, 2 끊었다. 없으면 아직 정하지 않았다.
# 막 끝의 배전함(CutRelay)을 지나가면 맡긴 것이고, 쏘아 끊으면 끊은 것이다. 맡긴 장치는 그 뒤의 방에서 처음부터 우리 편이고, 끊은 장치는 아무도 움직이지 못한다.
var held: Dictionary = {}

func hold(devices: Array, how: int) -> void:
	held = held.duplicate()              # 막 시작 때 담아 둔 사본(act_checkpoint)까지 바뀌지 않게 새로 만든다
	for d in devices:
		if how == 0:
			held.erase(str(d))           # 아직 정하지 않은 것으로 되돌린다(하역장에서 다시 할 때)
		else:
			held[str(d)] = how

# 이 판에서 VEIL 이 케이블을 끊고 이어받아 본 장치들(방 자료의 "boxes" 에 적힌 what). 막 2의 끝에서 맡길지 고를 것은 이 가운데에서만 나온다.
var taken: Array = []

func take(device: String) -> void:
	if device != "" and not taken.has(device):
		taken = taken + [device]         # 막 시작 때 담아 둔 사본과 섞이지 않게 새로 만든다

# 막 2의 마지막 장소를 나서면 지하 승강장으로 이어지고, 거기에서 열차를 타야 스테이지가 끝난다(scripts/cut/CutDock.gd).
# 지도에서 고르는 곳이 아니어서, 거기에 서 있는 동안만 current_route_id 를 바꿔 두고 지나온 장소를 여기에 적어 둔다.
const DOCK: String = "route_dock"
var dock_from: String = ""

func dock_due() -> bool:
	return dock_from == "" and not bot_headless and not is_side_trip() \
		and act_for_stage(current_stage) == 1 and act_for_stage(current_stage + 1) == 2

func enter_dock() -> void:
	dock_from = current_route_id
	current_route_id = DOCK
	current_segment = 0

# 열차를 타고 떠났다. 스테이지의 정산은 지나온 장소의 것이다.
func leave_dock() -> void:
	if dock_from != "":
		current_route_id = dock_from

# 승강장의 배전함에서 정한 것. 1 맡겼다, 2 끊었다, 0 맡길 장치가 없었다.
func dock_choice() -> int:
	for d in ["steam", "spark", "weight"]:
		if held.has(d):
			return int(held[d])
	return 0

# 이 방의 문 너머에 이어지는 방 [장소, 몇 번째 방]. 스테이지의 마지막 방이면 빈 배열이다.
func room_ahead() -> Array:
	if current_segment + 1 < MapData.segment_count(current_route_id):
		return [current_route_id, current_segment + 1]
	return [DOCK, 0] if dock_due() else []

# 이어지는 방으로 들고 가는 총 [총, 남은 탄, 길, 방](HeldArm.carry). 그 방에 들어설 때만 꺼내 쓴다. 저장하지 않는다.
var carried_arm: Array = []

# 방 하나가 통째로 한 장면인 곳(StageHall, scripts/cut/CutLine.gd)에서 쓰러졌을 때 다시 설 자리. 0 이면 보통 방이라 막의 첫 스테이지로 돌아간다.
# 저장하지 않는다. 게임을 껐다가 이어 하면 그 스테이지의 첫 방부터다.
var hall_place: int = 0
var hall_falls: int = 0                  # 그 장면에서 쓰러진 횟수
var hall_foes: Dictionary = {}           # 그 장면에서 만난 적 → 이미 값을 치렀는가. 다시 세운 적에게서 경험치를 또 벌지 못하고, 적의 수를 두 번 세지도 않는다

func leave_hall() -> void:
	hall_place = 0
	hall_falls = 0
	hall_foes = {}

# 레벨이 올랐는데 아직 고르지 못한 카드의 수. 달리는 열차에서는 카드를 미루므로(StageHall.busy) 그사이에 쓰러져도 잃지 않게 판에 둔다.
var cards_due: int = 0
var current_route_hidden: bool = false     # 히든 맵 여부 · 고비 판정용

var player_max_hp: int = 3
var player_hp: int = 3
var hurt_by: String = ""       # 마지막으로 맞은 것의 이름(Player.take_hit). 쓰러진 화면이 보여 준다
var core_lost: bool = false     # 요원이 아니라 지키던 코어가 부서져서 끝났다(StageDeath)
# 회복 조각(docs/design/fun_pass.md 3.4). 가까이에서 잡은 적이나 대시로 흘려보낸 공격에서 하나씩 얻고, 네 개가 체력 한 칸이다.
# 언제 얻는지는 HealShard 와 Player.take_hit 이, 언제 쓰는지는 Player 가 정한다. 여기서는 세기만 한다.
const HEAL_SHARDS_PER_HP: int = 4
var heal_shards: int = 0
var player_xp: int = 0
var player_level: int = 1
const XP_PER_LEVEL: int = 8
# 만렙(모든 스킬 라인 T3) 이후 레벨업 보상 · 15스테이지 확장으로 s10쯤 만렙에 닿으면 레벨업이
# 무보상이 되는 문제(사용자 보고 2026-08-10). 스킬 카드 대신 오버플로 카드 1장: 예비 체력
# (최대 체력 +1, 상한 OVERFLOW_HP_CAP회) → 상한 뒤엔 응급 처치(체력 회복) → 가득이면 점수 폴백
# (점수는 인게임에 안 보여 빈 보상이라는 피드백 2026-08-11 · 체감형 우선). 런 단위, run.cfg 영속.
var overflow_hp_bonus: int = 0
const OVERFLOW_HP_CAP: int = 2
const OVERFLOW_HEAL_AMOUNT: int = 2
const OVERFLOW_SCORE_BONUS: int = 500

# 노드맵 막4/5 반전 공개 · 막1~3 동안 노드맵·헤더가 막3 끝(9스테이지)까지만 보이다가 막4 진입 시
# 확장 구간이 드러난다(사용자 제안 2026-08-10). 첫 공개 글리치 연출을 1회만 틀기 위한 플래그.
# 런 단위, run.cfg 영속(이어하기 재진입 시 연출 반복 방지).
var map_extension_seen: bool = false

# 브리핑이 막의 문턱에서 하는 한마디를 어느 막까지 했는가. 쓰러지면 막의 처음으로 돌아오므로 이것이 없으면 쓰러질 때마다 되풀이한다.
var act_line_told: int = -1

# 보스 인트로(막3 lab, Violet Signal 빌드업 컷씬)를 이번 런에서 봤는가 · 죽고 재도전 시 인트로를
# 생략하고 음악만 비트 구간으로 점프하기 위한 세션 플래그. reset()/start_main_game()에서 해제.
var boss_intro_seen_run: bool = false

var tutorial_done: bool = false
var bgm_volume: float = 1.0
var sfx_volume: float = 1.0

# 접근성 · settings.cfg에 영속. reset()에서 안 지움(볼륨처럼 사용자 환경 설정).
var language: String = ""   # 고른 말(Loc.LANGS 의 코드). 비어 있으면 기기의 언어를 따른다.
var screen_brightness: float = 1.0   # 0.5~1.5 (1.0=기본). Accessibility 오버레이가 반영.
var sfx_captions: bool = false       # 효과음 자막 (무음 플레이 대응)
# 연출 강도(2026-08-14 사용자) · 광과민·멀미 대응. 끄면 카메라 흔들림/헤드밥, 화면 효과
# (글리치 셰이더·간섭 플래시·보스 지직임)를 생략한다. 게임 정보 전달엔 영향 없음.
var camera_shake_enabled: bool = true
var screen_fx_enabled: bool = true
var backdrop: float = 1.0                       # 배경 그림의 또렷함(0.5~1.5). 1 이 기본이고 낮출수록 배경이 가라앉는다(BakedRoom.calm)

# 디스플레이 · settings.cfg에 영속. 환경 설정이라 reset()에서 안 지움.
# 웹에선 창 크기는 브라우저 캔버스가 정하므로 무의미 → 전체화면 토글만 적용.
var fullscreen: bool = false
# 입력이 들어오면 자동으로 전체화면 전환(모바일 웹에서 브라우저 UI로 화면이 잘리는 것 완화).
# OrientationGuard._input이 이 값을 보고 입력마다(전체화면 아닐 때) 재시도. 기본 켜짐, 토글로 끔.
var auto_fullscreen: bool = true
var window_size_index: int = 1       # WINDOW_SIZES 인덱스 (창모드일 때만) · 기본 1280×720
# 전부 16:9(stretch aspect=keep와 한 세트 · 초광폭 시야 이득 차단, 사용자 2026-08-25).
# Settings가 현재 모니터보다 큰 항목은 숨긴다.
const WINDOW_SIZES: Array[Vector2i] = [
	Vector2i(960, 540),
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(3840, 2160),
]

# 난이도(Difficulty). 시작할 때 고르고 하는 도중에도 바꾼다. 판에 딸린 값이라 run.cfg 에 함께 적힌다.
var level: int = Difficulty.FIELD
var level_last: int = Difficulty.FIELD     # 지난번에 고른 난이도. 새로 시작할 때 거기부터 골라져 있다(settings.cfg)
var level_here: int = Difficulty.FIELD     # 지금 방에 들어설 때의 난이도. 방의 적은 이것을 따른다(Stage 가 적는다)
var _level_owed: int = 0                   # 난이도를 올릴 때 체력이 모자라 빼지 못한 칸
# "견습 요원"인가. 체력이 줄지 않고 적이 적고 순하다. 방과 이야기는 다른 난이도와 똑같다.
var story_mode: bool:
	get:
		return level == Difficulty.STORY
	set(_v):
		assert(false, "story_mode 는 읽기만 한다. level 을 바꾼다")

# 전설 요원이 열렸는가와, 열렸다고 제목 화면이 알렸는가. 둘 다 settings.cfg 에 남는다.
var legend_open: bool = false
var legend_told: bool = false
# 전설 요원으로 쓰러져 판이 끝났는가(settle_fall). 쓰러진 화면에서 다시 시작하면 첫 스테이지로 간다.
var run_over: bool = false

# 하는 도중에 난이도를 바꾼다. 전설 요원은 도중에 올라갈 수도, 내려올 수도 없다(2027-01-01 사용자 결정).
# 늘어난 하트는 찬 채로 늘고, 줄어들 때는 적어도 한 칸은 남긴다. 그때 빼지 못한 칸은 적어 두었다가 다시 낮출 때 그만큼 덜 준다.
# 오르내리기만 해서 체력이 차면 안 된다.
func change_level(to: int) -> void:
	if to == Difficulty.LEGEND or Difficulty.one_life():
		return
	var was: int = effective_max_hp()
	level = to
	var had: int = player_hp
	var more: int = effective_max_hp() - was
	if more > 0:
		player_hp += maxi(0, more - _level_owed)
		_level_owed = 0
	else:
		var off: int = mini(-more, maxi(0, player_hp - 1))
		player_hp -= off
		_level_owed += -more - off
	player_hp = mini(player_hp, effective_max_hp())
	if not is_side_trip():
		level_last = to
		save_settings()
		RunStore.save_level(player_hp - had)

# 점수를 얻는다. 얻는 순간의 난이도로 곱하므로, 도중에 난이도를 바꿔도 앞서 얻은 점수는 그대로다.
func earn(points: int) -> void:
	score += worth(points)

# 이 난이도에서 받는 점수. 화면에 적는 값도 이것이다.
func worth(points: int) -> int:
	return points * Difficulty.SCORE[level]

var best_score: int = 0        # 끝까지 간 판의 가장 높은 점수(settings.cfg)

# 디버그 연습장 모드 · Settings에서 진입. 영속화하지 않음.
var playground_active: bool = false

# 내려놓았던 판으로 방금 돌아왔는가(RunStore.continue_run 이 켠다). 막의 첫 방이라도 체력을 채우지 않고 멈춘 때 그대로 시작한다.
# Stage._ready 가 한 번 쓰고 끄고, reset() 도 끈다.
var resume_in_room: bool = false

# 엔딩 후 "다시 플레이하기"로 들어온 회차인가 · 물음표 방 첫 단말기 변형(VEIL-1 → 추가 풀)을 가른다.
# reset()/start_main_game()에서 일부러 안 지운다(크레딧 버튼이 set한 값이 새 런까지 살아남아야 함).
# 부스(기기≠사람)에서 새 사람이 VEIL-1 도입을 놓치는 걸 막으려 기기 영속 카운트 대신 명시적 신호로.
var replaying: bool = false

# 디버그 메뉴 잠금. 타이틀에서 비밀 키 시퀀스("snu")를 입력해야 활성. 영속화하지 않음.
# 부스/공유 환경에서 일반 플레이어가 디버그 기능에 접근하지 못하도록.
var debug_unlocked: bool = false
# 디버그 무적 · 테스트용(재머/맵 확인 등). 켜면 Player.take_hit이 데미지를 무시. 세션 한정, reset에서 안 지움
# (맵을 바꿔가며 테스트하는 동안 유지). debug_unlocked일 때만 Settings 디버그 탭에서 토글.
var debug_invincible: bool = false

# 디버그 엘리트 강제 · 연습장 한정(StageWaves._spawn_enemy가 playground_active일 때만 참조).
# 실런은 확률 램프(s9 5%→s12 30%)라 전 타입을 못 만날 수 있다는 피드백(2026-08-11) 보완.
# 무적과 같은 규칙: 세션 한정, reset에서 안 지움.
var debug_force_elite: bool = false

# ??? 맵 진행 중 Player 입력 제한 (이동/점프만 허용, 공격/대시/스킬 비활성)
var restrict_combat_input: bool = false

# 마주친 적 있는 적의 종류. 지도에서 물음표 대신 그 적의 그림이 나온다(RouteMap). 판이 바뀌어도 남는다.
var seen_enemies: Array = []

# ??? 맵 누적 방문 횟수 · settings.cfg에 영속.
# 첫 방문(0): 기존 VEIL-1/VEIL-2/VEIL 고백 고정.
# 이후 방문(>=1): 추가 풀에서 1개 랜덤 교체 (VEIL-1 단말기 자리).
var hidden_visit_count: int = 0
# 이스터에그 방(ARCTURUS 아카이브) 방문 여부 · 1회만 트리거되도록 영속.
var visited_arcturus: bool = false

# 본 엔딩 목록(A/B/C/D) · settings.cfg에 영속. 다회차 "엔딩 모으기" + 리플레이 대사 차별화의 토대.
var endings_seen: Array = []
# 마지막 케이블을 끊지 않아 옛 VEIL 이 자리를 차지했다(FinalClose). 엔딩 화면이 읽고 곧바로 끈다. 저장하지 않는다.
var swapped: bool = false
# 엔딩까지 도달한 완주 횟수 · settings.cfg에 영속.
var playthrough_count: int = 0
# 이번에 켠 뒤로 제목 화면을 지나왔는가. 저장하지 않는다. 게임에서 돌아왔을 때는 제목을 건너뛰고 메뉴부터 보인다.
var title_passed: bool = false
# 얻은 스킨. "sky"(하늘색)는 제목 화면에서 숨은 키 차례(Title._KONAMI)를 누르면, "gold"(금색)는 전설 요원으로 엔딩을 보면 얻는다. 회차를 넘어 남는다.
var gears: Array = []
# 지금 입은 스킨. 비어 있으면 난이도마다 정해진 옷이다. 설정에서 고르고, 얻었다고 저절로 바뀌지 않는다(숨은 키는 스스로 누른 것이라 바로 입는다).
var gear: String = ""
var gold_told: bool = false      # 금색 스킨을 얻었다고 제목 화면이 알렸는가
# 이스터에그 · 서버 복도 숨은 터미널 로그(라이벌 VEIL 복선)를 본 적 있는가(숨은 발견 기록). 영속.
var found_server_log: bool = false
# 첫 완주 스팅어(관측 로그, lore_expansion §3-4)를 본 적 있는가 · Credits 끝에서 1회만. 영속.
var observer_stinger_seen: bool = false

# 지금 쥔 것이 키보드인지 컨트롤러인지 본다. 창이 받는 자리(root.window_input)에서 듣는다. _input 으로 들으면 화면이 먼저 먹은 것을 놓친다.
# 제목 화면에서 컨트롤러로 넘어온 사람에게 메뉴가 엔터를 누르라고 했다(2026-12-28 사용자 지적).
# 컨트롤러를 쥔 동안에는 마우스가 조금 밀린 것(책상의 흔들림, 진동)으로 바꾸지 않는다. MOUSE_WAKE 만큼 이어서 움직여야 마우스를 잡은 것이다.
const MOUSE_WAKE: float = 48.0
var pad_id: int = 0                 # 마지막으로 누른 컨트롤러. 그 위에 적힌 대로 버튼을 그린다(PadMark)
var _mouse_run: float = 0.0
var _mouse_at: int = 0

func _hear(event: InputEvent) -> void:
	# 패드 motion은 데드존 이상만 인정 (스틱 미세 떨림 무시).
	if event is InputEventKey and (KeyNames.learn(event as InputEventKey) or _hand_moved(event as InputEventKey)):
		input_kind_changed.emit.call_deferred(last_input_kind)   # 글자가 다른 자판이거나 다른 손으로 움직인다. 안내를 다시 그린다
	var kind: String = ""
	if event is InputEventMouseMotion and last_input_kind == "pad":
		var now: int = Time.get_ticks_msec()
		_mouse_run = (_mouse_run if now - _mouse_at < 250 else 0.0) + (event as InputEventMouseMotion).relative.length()
		_mouse_at = now
		if _mouse_run >= MOUSE_WAKE:
			_mouse_run = 0.0
			kind = "kb"
	elif event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion:
		kind = "kb"
	elif event is InputEventJoypadButton:
		kind = "pad"
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) < PAD_AXIS_DEADZONE:
			return
		kind = "pad"
	if kind == "pad" and event.device != pad_id:
		pad_id = event.device
		if last_input_kind == "pad":
			input_kind_changed.emit.call_deferred("pad")      # 다른 컨트롤러를 쥐었다. 버튼에 적힌 이름이 다를 수 있다
	if kind == "" or kind == last_input_kind:
		return
	last_input_kind = kind
	emit_signal("input_kind_changed", kind)

func is_pad_mode() -> bool:
	return last_input_kind == "pad"

# 화살표로 움직이는 사람은 왼손을 Z X C V 에 둔다. 한 동작에 글쇠가 여럿 묶여 있으면 그 사람에게는 이쪽을 적어 준다.
const ARROW_HAND: Dictionary = {KEY_LEFT: "←", KEY_RIGHT: "→", KEY_DOWN: "↓", KEY_Z: "", KEY_X: "", KEY_C: "", KEY_V: ""}
var arrow_hand: bool = false

# 요원을 움직이는 손이 바뀌었는가. 메뉴에서는 누구나 화살표를 쓰므로 요원을 움직일 때만 본다.
func _hand_moved(ev: InputEventKey) -> bool:
	if not ev.pressed or not (ev.is_action("move_left") or ev.is_action("move_right")):
		return false
	if get_tree().paused or get_tree().get_first_node_in_group("player") == null:
		return false
	var was: bool = arrow_hand
	arrow_hand = _spot(ev) == KEY_LEFT or _spot(ev) == KEY_RIGHT
	return arrow_hand != was

func _spot(ev: InputEventKey) -> int:
	return ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode

# 입력 락아웃 · 메뉴/오버레이 등장 직후 일정 시간 동안 첫 버튼 포커스를 보류.
# 사용자 피드백: 점프 연타로 메뉴를 본의 아니게 활성화시키는 사고 방지.
# release 대기보다 시간 기반(기본 1.0s)이 더 단순·예측 가능.
const INPUT_LOCKOUT_DURATION: float = 1.0

func arm_focus_with_delay(host: Node, first_btn: Button, delay: float = INPUT_LOCKOUT_DURATION, wire_sfx: bool = true) -> void:
	if first_btn == null:
		return
	# 메뉴 root 아래 모든 Button에 ui_focus / ui_confirm 자동 hook.
	# 게임 내 선택(LevelUpOverlay 카드)처럼 별도 SFX가 있는 곳은 wire_sfx=false.
	if wire_sfx and host != null:
		SfxPlayer.wire_ui_buttons(host)
	var btn_ref: WeakRef = weakref(first_btn)
	var host_ref: WeakRef = weakref(host)
	get_tree().create_timer(delay).timeout.connect(func() -> void:
		var b := btn_ref.get_ref() as Button
		if b == null or not b.is_inside_tree():
			return
		# 그사이 이 화면의 다른 단추가 초점을 가졌으면(위에 뜬 멈춤 메뉴, 마우스로 고른 칸) 빼앗지 않는다.
		var now: Control = b.get_viewport().gui_get_focus_owner()
		var here := host_ref.get_ref() as Node
		if now == null or here == null or not here.is_ancestor_of(now):
			b.grab_focus()
	)

# 짧은 헬퍼 · 입력 모드에 따라 둘 중 하나를 반환. UI 라벨에서 사용.
func hint(kb_text: String, pad_text: String) -> String:
	return pad_text if last_input_kind == "pad" else kb_text

# 액션의 대표 입력 라벨 · InputMap에서 첫 키(없으면 마우스)를 읽어 표시용 문자열로 만든다.
# 키 안내의 단일 소스: 기본 키를 바꾸거나 사용자가 설정에서 리매핑해도 안내가 자동으로 따라온다.
# (하드코딩 "J"/"Q" 등을 곳곳에 박지 말 것 · 키 변경 시 안내가 거짓말이 된다.)
func action_label(action: String, fallback: String = "?") -> String:
	if not InputMap.has_action(action):
		return fallback
	for ev in InputMap.action_get_events(action) if arrow_hand else []:
		if ev is InputEventKey and ARROW_HAND.has(_spot(ev as InputEventKey)):
			var here: int = _spot(ev as InputEventKey)
			return KeyNames.of(here) if str(ARROW_HAND[here]) == "" else str(ARROW_HAND[here])
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			var s: String = KeyNames.of(_spot(ev as InputEventKey))
			if s == "Escape":
				return "ESC"   # 다른 안내와 같은 이름
			if s != "":
				return s
		elif ev is InputEventMouseButton:
			match (ev as InputEventMouseButton).button_index:
				MOUSE_BUTTON_LEFT: return "마우스 왼쪽"
				MOUSE_BUTTON_RIGHT: return "마우스 오른쪽"
				MOUSE_BUTTON_MIDDLE: return "마우스 가운데"
	return fallback

# 조작 안내 한 줄 · 키 라벨을 action_label로 동적 조립(단일 소스). 첫 방, 튜토리얼, 일시정지가 UiHint 로 그린다.
# "키 : 하는 일" 을 띄어쓰기 세 칸으로 잇는다. 키 이름에 띄어쓰기가 있어도("마우스 왼쪽") 갈라지지 않는다.
func controls_hint_line() -> String:
	if is_pad_mode():
		return "왼쪽 스틱/D-Pad : 이동   A : 점프   ↓ : 내려가기   X/RT : 사격   B/RB : 대시   Y : 스킬   START : 일시정지"
	# 일시정지는 보조 키 P 병기 · 웹 전체화면에서 ESC는 브라우저가 먼저 소비(전체화면 해제)해
	# 한 번에 안 열리므로 P를 상시 보강(Main._bind_pause_fallback)하고 안내에도 노출.
	var stop: String = action_label("pause", "ESC")
	if stop != "P":
		stop += "/P"
	return Loc.t("%s/%s : 이동   %s : 점프   %s : 내려가기   %s : 사격   %s : 대시   %s : 스킬   %s : 일시정지") % [
		action_label("move_left", "A"), action_label("move_right", "D"),
		action_label("jump", "Space"), action_label("move_down", "S"),
		action_label("attack", "J"), action_label("dash", "K"),
		action_label("skill", "L"), stop]

func _ready() -> void:
	# 저장 설정을 진입 경로와 무관하게 가장 먼저 올린다 · F5(main.tscn)든 F6(현재 씬)이든
	# 도구 씬 직부팅이든. 과거엔 Main._ready만 호출해, main.tscn을 안 거치는 실행이 기본값
	# 메모리 상태로 save_settings()를 만나 실사용자 settings.cfg를 기본값으로 덮는 사고가
	# 반복됐다(2026-08-24 확정 · known_issues "하니스가 실저장을 덮는다" 항목).
	# 창 없이 도는 게임은 사람이 하는 게임이 아니다. tools/hidden_desktop.py 가 저장 폴더를 나눠 주면(EOY_TEST) 저장하고,
	# 도구를 거치지 않고 바로 돌린 것이면 진짜 저장 폴더를 보고 있으니 아무것도 쓰지 않는다.
	if DisplayServer.get_name() == "headless" and not OS.has_environment("EOY_TEST"):
		persist_blocked = true
	get_tree().root.window_input.connect(_hear)
	load_settings()
	Loc.boot(language)
	KeyNames.boot()
	# 에디터에서 실행하면 디버그 자동 해제 · 개발 중 매번 "snu" 시퀀스를 칠 필요 없게.
	# 내보낸 릴리스 빌드(웹 등)는 has_feature("editor")=false라 그대로 잠김(일반 플레이어 노출 방지).
	if OS.has_feature("editor"):
		debug_unlocked = true

# --- 사망 규칙(2026-08-23 통일 · "자원은 HP 하나로") · 덮어쓰기 한도 시스템 폐지 ---
# 사망 = 그 막 첫 스테이지에서 재개(성장·스킬 유지, 되감기는 위치·진행뿐). 예외 = 14-1
# 보스전(같은 스테이지의 닿은 단계부터, 보스 자체 체크포인트 문법, 08-15 확정 유지). 배경: 사용자
# 2026-08-23 "HP와 별개의 두 번째 자원은 첫 플레이어가 이해 불가 · 데모식 무페널티 회귀는
# 반려 · 어차피 깰 사람은 어려워도 깬다" · 자원은 HP 하나, 페널티는 막 되감기로 무겁게.
# 라이벌 강탈은 최대 HP 잠금으로 이식: 막4/5 진입 시 1칸씩 잠기고(보라 하트), 14-1 의 단계가
# 넘어갈 때마다 부순다. rival_locks_broken은 런 영속이다. 한 번 부순 잠금은 사망에도 다시
# 안 잠긴다(팔림프세스트: 지워도 흔적은 남는다). 연습장에는 없다.
var rival_locks_broken: int = 0
var rival_lock_beat4_shown: bool = false
var rival_lock_beat5_shown: bool = false
var last_clear_flawless: bool = false   # (2026-08-23 통일로 상시 false · 호환 위해 변수만 유지)
# 스테이지 수행 보너스(2026-08-23 사용자 "노히트·전원 사살에 추가 점수와 VEIL 멘트") ·
# 펌프장 양자택일 구조(무피격 vs 몰살)의 보상판. 판정·가산은 _finalize_stage_metrics.
var last_clear_nohit: bool = false      # 그 스테이지 피격 0
var last_clear_allkill: bool = false    # 스폰된 경비 전원 직접 처치(환경 처치 제외 · 스폰 0 맵 제외)
var bonus_line_last_stage: int = -9     # VEIL 수행 멘트 최근 발화 스테이지(도배 방지 간격용)

# --- 런 정산 통계(2026-08-15 사용자 제안) · 엔딩 정산 화면 + 페이싱 진단용 ---
var kills_total: int = 0        # 런 누적 처치
var run_play_secs: float = 0.0  # 런 누적 플레이 시간(스테이지 소요 합, 브리핑·맵선택 제외)
# 맵별 상세 기록(설계 진단): "번호|route|총초|seg:방별초|kill:처치/스폰|hit:피격|xp:획득".
# seg 항은 체인 맵만. 스폰 수는 스폰 이벤트 기준(사망 재시도 시 재스폰 포함 · 무사망이면 정확).
var stage_time_log: Array = []
var stage_enemies_spawned: int = 0
# risk 보너스 분수 캐리(add_xp) · 가치 1 오브의 +50%가 반올림으로 +100%가 되던 것 방지. 런 단위.
var _xp_risk_frac: float = 0.0

func note_segment_split() -> void:
	_metrics.note_segment_split()

# 처치 = 정산 카운트 + 실시간 점수(2026-08-15: 종전엔 점수가 클리어 시점에만 올라
# "실시간으로 안 오른다" 지적). 기본 10, 엘리트 +20, 황금 +40. 클리어 가산(100×스테이지)과 병행.
func register_kill(elite: bool = false, shiny: bool = false) -> void:
	kills_total += 1
	earn(10 + (20 if elite else 0) + (40 if shiny else 0))

func run_time_text() -> String:
	var total: int = int(run_play_secs)
	return "%d:%02d" % [total / 60, total % 60]

# 라이벌이 잠근 칸 수 · 막4부터 1, 막5부터 2. 부순 잠금(rival_locks_broken)만큼 돌아온다.
func rival_locks_active() -> int:
	var act: int = act_for_stage(current_stage)
	var locks: int = 0
	if act >= 3:
		locks += 1
	if act >= 4:
		locks += 1
	# 하한 가드(2026-08-25 사용자 보고): 최대 HP를 안 키운 런(기본 3)은 막5에서 3-2=1칸이
	# 되어 저격 밸런스와 겹쳐 즉사 루프였다. 잠금은 실효 최대가 2칸 밑으론 못 내려간다 ·
	# 안 걸린 잠금은 컷씬도 생략된다(StageRivalMarks._maybe_rival_lock_beat 게이트).
	locks = mini(locks, maxi(0, player_max_hp + Difficulty.hearts() - 2))
	return maxi(0, locks - rival_locks_broken)

# 실제로 채울 수 있는 하트의 수. 회복, 다시 시작, 화면의 하트가 모두 이 값을 쓴다. 난이도가 더 주는 칸이 들어가고 라이벌이 잠근 칸은 빠진다.
func effective_max_hp() -> int:
	return maxi(1, player_max_hp + Difficulty.hearts() - rival_locks_active())

func reset() -> void:
	current_stage = 0
	hurt_by = ""
	core_lost = false
	death_count = 0
	score = 0
	trust_score = 0
	aggression_score = 0
	shared_hardship = 0
	rec_count = 0
	followed_count = 0
	route_history = []
	last_veil_recommended_route = ""
	followed_veil_last_choice = false
	skills = STARTING_SKILLS.duplicate()
	current_route_id = ""
	current_segment = 0
	current_route_tags = []
	current_route_risk = 1
	current_route_reward_type = ""
	veilsight_recon_next = false
	veilsight_recon_active = false
	recon_note_pending = false
	last_clear_reward_note = ""
	current_route_hidden = false
	level = Difficulty.FIELD
	_level_owed = 0
	stage_before = {}
	stage_from = {}
	_fell = {}
	player_max_hp = 3
	player_hp = 3
	heal_shards = 0
	player_xp = 0
	player_level = 1
	_xp_risk_frac = 0.0
	overflow_hp_bonus = 0
	map_extension_seen = false
	act_line_told = -1
	boss_intro_seen_run = false
	veil_degraded = false
	veil_reversal_pending = false
	truth_seen = false
	pacifist_line_shown = false
	said_this_run = []
	shiny_met = false
	disposal_choice = ""
	rival_phase_reached = 0
	boss_phase_reached = 0
	boss_holes = []
	death_restart_in_place = false
	run_over = false
	held = {}
	taken = []
	dock_from = ""
	leave_hall()
	cards_due = 0
	core_tunnel_live = false
	rival_lure_shown = 0
	rival_lure_followed = 0
	reentry_run = false
	reentry_act = -1
	reentry_line_pending = false
	rival_locks_broken = 0
	rival_lock_beat4_shown = false
	rival_lock_beat5_shown = false
	last_clear_flawless = false
	kills_total = 0
	run_play_secs = 0.0
	stage_time_log = []
	# 디버그 연습장 플래그 누수 차단 · 연습장을 종료 버튼 아닌 경로(ESC→타이틀 등)로 빠져나오면
	# playground_active가 true로 남아, 다음 일반 모드 클리어가 _trigger_stage_clear에서 연습장 분기로
	# 빠져 패널만 뜨고 다음 맵으로 안 넘어가던 치명 버그. reset()은 타이틀 복귀/새 런마다 호출되므로 여기서 해제.
	playground_active = false
	# 런 스코프 잔여 정리(2026-08-25 상태 감사 A-4/B-4) · 수행 멘트 간격 기준이 전 런 값으로
	# 남으면 새 런 내내 침묵하고, 전투 입력 잠금이 남으면 해제처가 지역 코드뿐이다.
	bonus_line_last_stage = -9
	restrict_combat_input = false
	debug_preview_run = false
	resume_in_room = false
	_side_trip_topics = []
	act_checkpoint = {}
	_metrics.reset_perf_metrics()

# 튜토리얼 종료 후 본편 시작 시 호출. 진행/스킬/XP 모두 초기화 · 튜토리얼은
# 연습용이라 본편에 영향 없음. VEIL이 "잠깐 빌려드려요" 멘트로 명시.
# (이전엔 튜토리얼에서 고른 스킬을 본편에 들고갔지만, 사용자 피드백으로 분리)
func start_main_game() -> void:
	current_stage = 0
	carried_arm = []
	hurt_by = ""
	core_lost = false
	death_count = 0
	score = 0
	trust_score = 0
	aggression_score = 0
	shared_hardship = 0
	rec_count = 0
	followed_count = 0
	route_history = []
	last_veil_recommended_route = ""
	followed_veil_last_choice = false
	current_route_id = ""
	current_segment = 0
	current_route_tags = []
	current_route_risk = 1
	current_route_reward_type = ""
	veilsight_recon_next = false
	veilsight_recon_active = false
	recon_note_pending = false
	last_clear_reward_note = ""
	current_route_hidden = false
	player_max_hp = 3
	player_hp = effective_max_hp()
	_level_owed = 0
	heal_shards = 0
	player_xp = 0
	player_level = 1
	_xp_risk_frac = 0.0
	overflow_hp_bonus = 0
	map_extension_seen = false
	act_line_told = -1
	boss_intro_seen_run = false
	skills = STARTING_SKILLS.duplicate()
	veil_degraded = false
	veil_reversal_pending = false
	truth_seen = false
	pacifist_line_shown = false
	said_this_run = []
	shiny_met = false
	disposal_choice = ""
	rival_phase_reached = 0
	boss_phase_reached = 0
	boss_holes = []
	death_restart_in_place = false
	run_over = false
	held = {}
	taken = []
	dock_from = ""
	leave_hall()
	cards_due = 0
	core_tunnel_live = false
	rival_lure_shown = 0
	rival_lure_followed = 0
	reentry_run = false
	reentry_act = -1
	reentry_line_pending = false
	rival_locks_broken = 0
	rival_lock_beat4_shown = false
	rival_lock_beat5_shown = false
	last_clear_flawless = false
	kills_total = 0
	run_play_secs = 0.0
	stage_time_log = []
	clear_pending_snapshots()  # 완주 못 한 이전 런의 막 경계 스냅샷 폐기(승격 오염 방지)
	playground_active = false  # 연습장 플래그 누수 차단(디버그→일반 모드) · reset()과 동일 방어.
	bonus_line_last_stage = -9  # 수행 멘트 간격 기준 리셋(2026-08-25 감사 A-4 · 전 런 값 잔존 시 새 런 침묵)
	debug_preview_run = false
	resume_in_room = false
	_side_trip_topics = []
	restrict_combat_input = false
	_metrics.reset_perf_metrics()
	capture_act_checkpoint()   # 막0 시작 검문 · 사망 되감기의 파생 상태 복원 기준점

func record_route_choice(route: Dictionary, recommended_id: String) -> void:
	stage_before = _values()
	var rid: String = route.get("id", "")
	route_history.append(rid)
	current_route_id = rid
	current_segment = 0
	dock_from = ""
	leave_hall()
	current_route_tags = route.get("tags", [])
	current_route_risk = int(route.get("risk", 1))
	current_route_reward_type = str(route.get("reward_type", ""))
	# 정찰 보상 발동 · 직전 클리어가 recon이면 이번 스테이지 내내 숨은 요소 표시(+관통).
	veilsight_recon_active = veilsight_recon_next
	veilsight_recon_next = false
	recon_note_pending = veilsight_recon_active
	current_route_hidden = bool(route.get("hidden", false))
	# 비상 탈출로: 시야 붕괴 해제(끌려온 degradation 끔). 탈출=종착이라 이후 맵·엔딩 영향 없음.
	# 그 외, 보스/탈출 직전 첫 전투 맵(아직 안 붕괴)은 "진입부터 붕괴"
	# onset으로: VeilSight가 시작부터 어둡고 진입 시 역전 멘트 1회(Stage가 pending으로 처리). 중간 글리치·
	# 자막 겹침을 없애 "갑자기 와다닥" 느낌 제거(사용자 보고).
	if leaving():
		veil_degraded = false
		veil_reversal_pending = false
	elif not veil_degraded:
		var reversal_onset: bool = is_late_act(current_stage)
		if reversal_onset:
			veil_degraded = true
			veil_reversal_pending = true
	followed_veil_last_choice = (rid == recommended_id and recommended_id != "")
	# 엔딩 도덕 축 = 추천 수용률(§3.3). 선택 시점에 1회 집계. 사망 = 막 되감기(2026-08-23
	# 통일)에서는 RouteMap이 다시 열려 record가 재호출되지만, 막 검문 스냅샷 복원(2026-08-25
	# 감사 A-1)이 집계를 함께 되감아 재선택이 이중 집계되지 않는다.
	# (어투 trust는 클리어 시점에 적립 · on_stage_clear.)
	if recommended_id != "":
		rec_count += 1
		if followed_veil_last_choice:
			followed_count += 1
	# 공격성 · 전투 태그가 붙은 곳을 고른 횟수. 엔딩 축이며 어투 trust와는 무관(§2 두 축 분리).
	if "전투" in current_route_tags or "근접전" in current_route_tags:
		aggression_score += 1
	stage_from = _values()
	_metrics.begin_stage_metrics()

# 피격 1회 등록 · Player.take_hit이 invuln을 통과한 실제 타격마다 호출.
# ("견습 요원"은 체력이 줄지 않지만 맞은 것은 센다. 실력을 보는 값이다.)
func register_hit() -> void:
	hits_taken += 1

func competence_tier() -> String:
	return _metrics.competence_tier()

# 신뢰 단계 · UI 톤색 + ??? 방 분기용. 어투 trust(0에서 climbing) 원값 기준(§3.4).
# 재설계(2026-06-13): trust는 음수가 안 되므로 "거리감"은 낮은 값(broken/cool)으로 표현.
# 신뢰의 세 단계는 veil_register_band() 가 따로 센다. 함께 넘긴 고비가 있어야 하는 조건이 더 붙는다.
func veil_trust_tier() -> String:
	var t: int = mini(trust_score, 7) if mostly_cut() else trust_score
	if t >= 12:
		return "high"
	if t >= 8:
		return "warm"
	if t >= 4:
		return "neutral"
	if t >= 2:
		return "cool"
	return "broken"

# 신뢰의 세 단계(cold, thaw, warm). VEIL 의 말투는 바꾸지 않는다(2026-12-28). 가장 가까운 warm 에서만 막의 첫머리에 한마디가 더 붙고
# (VeilDialogue.CLOSER), 숨은 가시와 딴 데 보는 척하는 경비의 표시가 조금 더 일찍 보인다.
# 점수가 충분해도 함께 고비를 넘긴 적이 없으면 thaw 에 머문다. 장치를 맡긴 것보다 많이 끊은 요원도 warm 에는 이르지 않는다.
# 막 4와 5는 위험한 방이 많아 누구나 점수가 차서, 끊은 판에서도 끝에 가면 살가워졌다(2026-12-27).
func veil_register_band() -> String:
	if trust_score >= 8 and shared_hardship >= 1 and not mostly_cut():
		return "warm"
	if trust_score >= 4:
		return "thaw"
	return "cold"

# 차가움(직업적)→따뜻함(유대) 그라데이션. 시작(trust 0)은 스틸블루(거리감) · 적대 빨강 아님.
func veil_tone_color() -> Color:
	match veil_trust_tier():
		"high":
			return Color(0.55, 0.97, 0.85)   # 따뜻한 청록 · 깊은 유대
		"warm":
			return Color(0.55, 0.90, 0.92)   # 청록 기운
		"neutral":
			return Color(0.72, 0.86, 0.92)   # 해빙 · 옅은 청
		"cool":
			return Color(0.64, 0.76, 0.86)   # 직업적 · 스틸블루
		"broken":
			return Color(0.60, 0.70, 0.80)   # 가장 차가움 · 거리감(적대 아님)
	return Color(0.64, 0.76, 0.86)

# (구 TONE_PREFIXES / veil_tone_prefix 제거 · 2026-06-13. 어투는 신뢰밴드 대사 풀로 운반,
#  레벨업 추천 앞 lead-in은 VeilDialogue.levelup_leadin. 미사용 dead code였음.)

# 장치를 끊은 쪽이 맡긴 쪽보다 많은가. 하나도 정하지 않았으면 아니다.
func mostly_cut() -> bool:
	return held.values().count(2) > held.values().count(1)

# 시설이 VEIL 의 손에 남는가. 결말을 가르는 두 물음 가운데 하나이다(다른 하나는 드라이브의 처리).
# 맡긴 장치가 끊은 장치보다 많으면 남는다. 정한 것이 없거나 수가 같으면 추천을 따른 비율이 절반을 넘는지로 가른다.
# 라이벌의 유인을 따른 것은 따르지 않은 것보다 한 번 더 깎는다(사용자 승인 2026-08-14).
func facility_kept() -> bool:
	var kept: int = held.values().count(1)
	var cut: int = held.values().count(2)
	if kept != cut:
		return kept > cut
	return rec_count > 0 and maxi(0, followed_count - rival_lure_followed) * 2 >= rec_count

# 장치 다섯을 어떻게 했는가. 0 아직 정하지 않았다, 1 맡겼다, 2 끊었다. 화면의 눈금(UiMark.devices)이 이 차례로 그린다.
# 눈금과 결말이 같은 것을 보아야 한다. 어긋나면 눈금을 보고 결말을 노린 사람이 속는다(2026-08-14 사용자 지적).
func device_marks(of_run: Dictionary = held) -> Array:
	return DEVICES.map(func(k: String) -> int: return int(of_run.get(k, 0)))

func is_high_risk() -> bool:
	return current_route_risk >= 3

# 레벨업 필요 XP · 8 + 레벨×2(2026-08-23 3차 상향 · XP 재캘리브레이션).
# 배경: 방 체인 확산 + 웨이브 3→6으로 런당 공급이 ~508 XP(08-22 [RUN] 실측)까지 불어
# 만렙(총 ~405)이 s12 전에 닿았다(사용자 보고). 새 곡선 만렙 총량 = 24×8 + 2×Σ(1..24) = 792.
# 공급 ~470(risk 반올림 수정 반영)이면 풀런 종료 ~L18 = "풀런에 절반만 T3"(08-18 결정) 밴드.
# L1=10(튜토리얼 스텝 보존), L5=18, L10=28, L15=38, L20=48, L24=56. 보스 HP 레벨 스케일은
# 도달 레벨이 낮아지는 만큼 자연 완화(봇 기준선 재계측은 balance_framework §13 트랙).
func xp_to_next() -> int:
	return XP_PER_LEVEL + player_level * 2

# 드라이브를 어떻게 할지 고르고 나가는 길. 새 스킬을 써 볼 시간이 없는데 레벨업 화면만 뛰는 흐름을 끊으므로
# 이 길에서는 경험치를 주지 않는다. 적을 잡으면 거리와 상관없이 회복 조각이 나온다(StageWaves, HealShard).
func leaving() -> bool:
	return current_route_id.begins_with("route_escape")

func add_xp(amount: int, apply_risk_bonus: bool = true) -> bool:
	if leaving():
		return false
	# high-risk 루트(risk=3)에서 적 처치 XP +50% (스테이지 클리어 보상은 apply_risk_bonus=false로 호출).
	# 반올림 함정 수정(2026-08-23): 가치 1 오브에 round(1.5)=2로 +100%가 되던 것을 분수 캐리로 ·
	# 기대값 정확히 +50%(2개당 1 추가). 사용자 "버블이 2씩 오르는 것 같다"의 정체.
	var gain: int = amount
	if apply_risk_bonus and current_route_risk >= 3:
		var bonus: float = float(amount) * 0.5 + _xp_risk_frac
		var bonus_i: int = int(floor(bonus))
		_xp_risk_frac = bonus - float(bonus_i)
		gain = amount + bonus_i
	player_xp += gain
	_metrics.stage_xp_gained += gain   # 맵별 상세 로그(XP 경제 캘리브레이션 실측)
	var need: int = xp_to_next()
	if player_xp >= need:
		player_xp -= need
		player_level += 1
		return true
	return false

# 보스 체력 배율(2026-09-11 저녁 · 사용자 "페이즈 3개 다 시시하고 금방 끝난다") · 기본 빌드 대비 기대 초당 화력.
# 근거: 컵헤드·할로우 나이트는 플레이어 화력을 좁게 묶고, 하데스·데드 셀즈·WoW는 적 체력을 빌드/공대 화력에 맞춰
# 처치 시간을 비슷하게 유지한다. 이 게임은 기본 2.4/s ↔ 17픽 34/s로 14배 벌어져 레벨 기준 체력(8+1.5lv)이나
# 상한 16 보너스로는 표적이 1초에 죽었다. 보스·목표물 체력 = 기본값 × 이 배율 → 어떤 빌드든 처치에 걸리는
# 시간이 비슷해지고, 강한 빌드의 보상은 일반 스테이지에서 받는다. 부채꼴 명중률은 65% 안팎으로 잡는다.
func offense_factor() -> float:
	var fb: int = get_skill_tier("fire_boost")
	var ms: int = get_skill_tier("multishot")
	var dmg: float = 2.0 if fb >= 3 else 1.0
	var rate: float = (1.0 / SkillTreeData.RAPID) if fb >= 1 else 1.0
	# 여러 갈래로 쏘아도 한 몸에는 한 발만 박힌다(Bullet.volley). 움직이는 보스를 조금 더 자주 맞힐 뿐이다.
	var shots: float = [1.0, 1.1, 1.2, 1.2][clampi(ms, 0, 3)]
	return dmg * rate * shots

func has_skill(id: String) -> bool:
	return int(skills.get(id, 0)) >= 1

# 해당 라인의 보유 티어 반환 (0=미보유, 1~3=보유).
func get_skill_tier(id: String) -> int:
	return int(skills.get(id, 0))

# 라인을 한 단계 업그레이드. 이미 T3면 무시.
# 즉시 효과(예: hp 라인의 max_hp 증가)는 여기서 처리.
func add_skill(id: String) -> void:
	var current: int = int(skills.get(id, 0))
	if current >= 3:
		return
	var new_tier: int = current + 1
	skills[id] = new_tier
	# 라인별 즉시 효과 · 티어 업 시점에 적용.
	# B-1 단계: hp 라인만 처리(기존 regen 동작 보존). 나머지 효과는 B-2에서 Player.gd가 티어를 읽어 분기.
	match id:
		"hp":
			# T1: max_hp +1, T2: 추가 +1 (총 +2), T3: max_hp 변화 없음 (슬로모만)
			# 즉시 회복 상한은 effective_max_hp · 잠금 활성 중 잠긴 칸 너머로 차지 않게.
			if new_tier == 1 or new_tier == 2:
				player_max_hp += 1
				player_hp = min(player_hp + 1, effective_max_hp())
	emit_signal("skills_changed")

func damage_player(amount: int) -> void:
	# "견습 요원"에서는 체력이 줄지 않는다. 맞는 모습과 잠깐의 무적(Player.take_hit)은 그대로다.
	if story_mode:
		return
	profile_note_damage(amount)   # 플레이 습관 프로필(실플레이만 · _ps_active 게이트)
	player_hp = max(0, player_hp - amount)

func heal_player(amount: int) -> void:
	# 상한 = 실효 최대(라이벌 잠금 반영) · 잠긴 칸은 회복으로도 안 찬다(잠금이 잠금이려면).
	player_hp = min(effective_max_hp(), player_hp + amount)

# 회복 조각을 하나 얻는다. "견습 요원"은 체력이 줄지 않으므로 조각도 없다.
func gain_heal_shard() -> void:
	if not story_mode:
		heal_shards = mini(heal_shards + 1, HEAL_SHARDS_PER_HP)

# 조각 네 개를 체력 한 칸으로 바꾼다. 바꿨으면 true. 체력이 가득하면 그대로 모아 둔다.
func spend_heal_shards() -> bool:
	if heal_shards < HEAL_SHARDS_PER_HP or is_dead() or player_hp >= effective_max_hp():
		return false
	heal_shards -= HEAL_SHARDS_PER_HP
	heal_player(1)
	return true

func is_dead() -> bool:
	return player_hp <= 0

func register_death() -> void:
	death_count += 1
	if hall_place > 0 or leaving():
		hall_falls += 1       # 방 전체가 한 장면이면 닿은 자리부터 다시 한다(StageHall). 나가는 길에서는 쓰러진 방부터다
	else:
		current_segment = 0   # 이어진 방. 쓰러지면 첫 방부터 다시 한다(연습장도 같다)
	# 사망 = 그 막 첫 스테이지로 후퇴(2026-08-23 통일 · 자원은 HP 하나). 여기서 즉시 후퇴·저장을
	# 마쳐 타이틀 이탈 후 이어하기로도 무를 수 없게 한다(이어하기 무름 방지). 예외 = 보스전:
	# 같은 스테이지, 도달한 페이즈부터(§9.4 · rival_phase_reached/boss_phase_reached 유지).
	death_restart_in_place = false
	if playground_active:
		return
	_fell = {}
	for f: String in ACT_CHECKPOINT_FIELDS + ["current_stage", "route_history", "current_route_id", "rival_phase_reached", "boss_phase_reached", "boss_holes"]:
		_fell[f] = _copy(get(f))
	settle_fall()

var _fell: Dictionary = {}       # 쓰러진 순간의 값(settle_fall). 다시 서면 쓸모가 없다

static func _copy(v: Variant) -> Variant:
	return v.duplicate(true) if v is Array or v is Dictionary else v

# 어디부터 다시 할지 정하고 저장한다. 쓰러진 화면에서 난이도를 바꾸면 쓰러진 순간으로 돌려놓고 새 난이도로 다시 정한다.
func settle_fall() -> void:
	for f: String in _fell:
		set(f, _copy(_fell[f]))
	# 보스전 사망 = 그 자리(보스전 처음)부터 · 14-1과 SENTINEL(lab) 공통(2026-08-23 통일
	# "보스전만 같은 자리"가 14-1에만 구현돼 lab은 막3 처음으로 끌려갔다 · 7차 갤러리 지적).
	# 판정은 "죽은 맵"(되감기 전 current_route_id)으로만 · 결과는 플래그로 Death에 전달.
	# 드라이브 앞에서 처리만 다시 고른 판은 탈출로만 다시 한다. 막의 처음으로 보내면 이미 이긴 마지막 싸움을 또 해야 한다.
	# 이미 엔딩을 고르고 나가는 길도 같다. 되짚는 방이 넷이라, 막의 처음으로 보내면 마지막 싸움과 고른 것까지 다시 해야 한다(docs/design/escapes.md).
	# "견습 요원"과 신입 요원은 어느 스테이지에서든 그 스테이지부터 다시 한다(Difficulty.near_retry).
	var here: bool = hall_place > 0 or leaving() or current_route_id == "route_core_recovery" or current_route_id == "route_lab" or reentry_act == PalimpsestStore.DRIVE
	# 전설 요원은 어디에서 쓰러지든 판이 끝난다. 저장을 여기에서 바로 지우므로, 이 화면에서 게임을 꺼도 되돌아오지 못한다.
	run_over = Difficulty.one_life()
	if run_over:
		death_restart_in_place = false
		player_hp = effective_max_hp()
		clear_run()
		return
	death_restart_in_place = here or Difficulty.near_retry()
	if not here and death_restart_in_place:
		_put_back(stage_from)
	elif here and hall_place == 0:
		score = int(stage_from.get("score", score))          # 같은 방을 다시 하면서 같은 적으로 점수를 또 얻지 않게 한다
	if not death_restart_in_place:
		current_stage = act_start_stage(act_for_stage(current_stage))
		rival_phase_reached = 0
		boss_phase_reached = 0
		boss_holes = []
		# 진행 불가 소프트락 수정(2026-08-25 사용자 보고): 막 시작으로 후퇴하면서 그 막에서
		# 골랐던 경로 기록을 안 지우면 불변식(route_history.size == current_stage)이 깨지고,
		# RouteMap이 history 필터로 풀을 짜므로 죽을 때마다 실패한 시도의 맵이 영구 소모돼
		# 여러 번 죽으면 선택지가 말라붙었다. 되감은 스테이지 이후의 기록을 잘라 풀을 되돌린다.
		if route_history.size() > current_stage:
			route_history.resize(current_stage)
		# 파생 상태도 함께 되감기(2026-08-25 상태 감사 A-1/A-2/A-3) · 기록만 자르고 선택
		# 집계(rec/followed/공격성/유인)·1회성 보상(정찰)·막 컷씬 플래그를 남기면 재선택이
		# 이중 집계되고 정찰 보상이 증발한다. 막 시작 검문 스냅샷으로 복원.
		_restore_act_checkpoint()
		# 직전 맵 표지도 기록과 정합하게 · 잘려나간 맵을 가리키면 고도 인접 필터가
		# 존재하지 않는 "직전 맵" 기준으로 풀을 깎는다(불변식: current_route_id == 기록 끝).
		current_route_id = str(route_history.back()) if not route_history.is_empty() else ""
	player_hp = effective_max_hp()
	_save_fall()

# 이 스테이지를 고르기 직전과 직후의 값. 막의 처음 값(act_checkpoint)과 같은 것들이다.
var stage_before: Dictionary = {}
var stage_from: Dictionary = {}

func _values() -> Dictionary:
	var out: Dictionary = {}
	for f: String in ACT_CHECKPOINT_FIELDS:
		out[f] = _copy(get(f))
	return out

func _put_back(those: Dictionary) -> void:
	for f: String in those:
		set(f, _copy(those[f]))

# 이어하기는 스테이지를 고르는 지도에서 시작한다. 같은 스테이지를 다시 하는 판을 그대로 저장하면, 이어서 고를 때 추천을 따른 횟수 같은 것을
# 두 번 세게 된다. 그래서 파일에는 그 스테이지를 고르기 전의 값을 적는다.
func _save_fall() -> void:
	var now: Dictionary = _values()
	if death_restart_in_place:
		_put_back(stage_before)
	save_run()
	_put_back(now)

# ??? 방을 나설 때. 이 방은 클리어 보상도 실력 판정도 없지만, 머문 시간은 판의 총 시간에 들어가야 한다.
func on_archive_leave() -> void:
	_metrics.close_quiet_stage()
	current_stage += 1

func on_stage_clear() -> bool:
	# 반환: 보너스 XP로 인한 레벨업이 발생했는지. 호출자가 LevelUpOverlay를
	# 띄울지 판단할 수 있게 해 보너스 레벨업이 누락되지 않도록.
	# 방금 깬 스테이지의 실력 지표를 먼저 마감 (current_stage 증가 전).
	_metrics.finalize_stage_metrics()
	# 어투 trust 적립(§3.2) · 클리어 시점에만. 추천 따라 깼으면 +2.
	# 함께 고비 돌파(죽고 회복 / 고위험·히든 클리어) +2 = 따뜻함의 주 소스.
	# 독립적 성공(추천 무시하고 무난히 클리어)은 +0 · 따뜻함은 관계로만 번다(§3.5).
	var deaths_this_stage: int = max(0, death_count - _metrics.stage_deaths_base)
	if followed_veil_last_choice:
		trust_score += 2
	var hardship: bool = deaths_this_stage > 0 or current_route_risk >= 3 or current_route_hidden
	if hardship:
		trust_score += 2
		shared_hardship += 1
	current_stage += 1
	earn(100 * current_stage)
	var leveled: bool = false
	last_clear_reward_note = ""
	# 클리어 경험치 = 위험도(보상 축 개편 2026-08-19). 위험할수록 항상 더 번다 ·
	# "보상 같은데 위험만 높은" 열세 카드가 구조적으로 사라진다.
	if current_route_risk > 0:
		if add_xp(current_route_risk, false):
			leveled = true
	# 보상 종류별 부가 효과. 수치 총량은 종전 reward 1~3 체계와 같은 체급(경험치 축 최대
	# risk3+2 = 5 vs 종전 3+무사망2). XP 경제 조임은 확산 완료 후 일괄 캘리브레이션.
	match current_route_reward_type:
		"xp":
			if add_xp(2, false):
				leveled = true
		"record":
			# 회복 보상(2026-08-23 통일 · 종전 "기록 1칸 회복"의 HP판). 가득이면 경험치로 환산 ·
			# 카드가 약속한 보상이 조용히 증발하지 않게(정직 산수 규칙). id "record"는 유지
			# (route id 하드코딩 함정과 동형 · 라벨·효과만 바꾼다).
			if player_hp < effective_max_hp():
				player_hp = mini(player_hp + 1, effective_max_hp())
				last_clear_reward_note = "체력 한 칸 회복"
			else:
				if add_xp(2, false):
					leveled = true
		"recon":
			veilsight_recon_next = true
			last_clear_reward_note = "정찰 자료 획득\n다음 스테이지의 숨은 레버와 보급품 표시"
	# D축 "단일 기록" 보너스 폐지(2026-08-23 통일) · 사망 = 막 첫 스테이지 재시작 규칙에서는
	# 클리어한 스테이지가 언제나 그 시도 내 무사망이라 per-스테이지 무사망 보너스가 퇴화한다.
	# 무사망의 가치는 규칙 자체(막 되감기 회피)가 만들고, 솜씨 축은 무피격/전원 처치 보너스가 담당.
	last_clear_flawless = false
	# regen은 획득 시점에 max_hp +1 효과만 · 매 stage HP 풀 회복이라 heal_player 불필요
	# 막 경계 검문(2026-08-25 감사 A-1) · 이 클리어의 적립까지 전부 반영된 "막 진입 시점"을
	# 보관한다. 사망 = 막 되감기가 이 시점으로 파생 상태를 복원한다(record 이중 집계 차단).
	if not playground_active and is_act_start(current_stage):
		capture_act_checkpoint()
	return leveled

# 막(Act) 헬퍼 · 흩어진 stage 매직넘버 대신 막 경계로 판정.
# act_for_stage: stage가 속한 막 인덱스(0-based). ACTS의 stages 누적으로 계산.
func act_for_stage(stage: int) -> int:
	var acc: int = 0
	for i in ACTS.size():
		acc += int(ACTS[i]["stages"])
		if stage < acc:
			return i
	return ACTS.size() - 1

func act_def(stage: int) -> Dictionary:
	var d: Dictionary = ACTS[act_for_stage(stage)]
	return d

func act_start_stage(act_idx: int) -> int:
	var s: int = 0
	for i in range(clampi(act_idx, 0, ACTS.size())):
		var d: Dictionary = ACTS[i]
		s += int(d.get("stages", 0))
	return s

# 막의 *첫* stage 판정 · 막 진입 카드(Briefing) 표시용. stage 0 또는 직전 stage와 막이 다르면 막 진입.
# ACTS stages 누적 경계와 자동 일치.
func is_act_start(stage: int) -> bool:
	if stage <= 0:
		return true
	return act_for_stage(stage) != act_for_stage(stage - 1)

# 시야붕괴 onset 막(마지막 막) 판정 · 보스/탈출 직전 첫 전투 맵에서 켜진다.
func is_late_act(stage: int) -> bool:
	return act_for_stage(stage) == ACTS.size() - 1

# 막1~3의 내부 stage 수(=막4 시작 index) · 노드맵 반전 공개의 기준점.
func stages_through_act3() -> int:
	var acc: int = 0
	for i in mini(3, ACTS.size()):
		acc += int(ACTS[i]["stages"])
	return acc

# 표시용 총 스테이지 · 막1~3 동안은 막3 끝(9)까지만 보여준다. 막4/5 확장 구간은 막4 진입에서야
# 드러난다(반전 공개, 사용자 제안 2026-08-10). UI(헤더/노드맵) 전용이고, 로직 판정은 TOTAL_STAGES 로 한다.
func displayed_total_stages() -> int:
	if current_stage >= stages_through_act3():
		return TOTAL_STAGES
	return stages_through_act3()

# 만렙 이후 레벨업 보상 지급 · LevelUpOverlay 오버플로 카드에서 호출. 반환: 지급 종류("hp"|"heal"|"score").
# 우선순위: 최대 체력(상한까지) → 응급 처치(회복 여지 있으면) → 점수(가득일 때만 폴백).
func grant_overflow_reward() -> String:
	# 상한은 항상 effective_max_hp(잠금 반영) · player_max_hp를 쓰면 잠금 활성 중
	# 잠긴 칸 너머로 채우거나(hp), 채울 수 없는데 회복을 지급했다고 알리는(heal) 오보가 난다.
	if overflow_hp_bonus < OVERFLOW_HP_CAP:
		overflow_hp_bonus += 1
		player_max_hp += 1
		player_hp = min(player_hp + 1, effective_max_hp())
		return "hp"
	if player_hp < effective_max_hp():
		heal_player(OVERFLOW_HEAL_AMOUNT)
		return "heal"
	earn(OVERFLOW_SCORE_BONUS)
	return "score"

func has_overflow_hp_room() -> bool:
	return overflow_hp_bonus < OVERFLOW_HP_CAP

func is_final_stage_done() -> bool:
	return current_stage >= TOTAL_STAGES

# VEIL 이 이것을 이미 설명했는가.
func knows(topic: String) -> bool:
	return topic in explained or topic in _side_trip_topics

func learn(topic: String) -> void:
	if topic == "" or knows(topic):
		return
	if is_side_trip():
		_side_trip_topics.append(topic)
		return
	explained.append(topic)
	save_settings()

# 다 하지 못한 설명은 듣지 않은 것으로 되돌린다.
func unlearn(topic: String) -> void:
	_side_trip_topics.erase(topic)
	if topic in explained:
		explained.erase(topic)
		save_settings()

# 연습장처럼 저장하지 않는 판에서는 적지 않는다.
func mark_enemy_seen(id: String) -> void:
	if id == "" or id in seen_enemies or is_side_trip():
		return
	seen_enemies.append(id)
	save_settings()

# 숨은 엔딩을 보았다. 판은 끝나지 않았으므로(보스의 끝 장면으로 돌아간다) 본 것만 적는다.
func note_swap(id: String) -> void:
	if is_side_trip() or id in endings_seen:
		return
	endings_seen.append(id)
	save_settings()

# 엔딩 도달 1회 처리 · 본 엔딩 기록(중복 제외) + 완주 카운트 + 진행 저장 삭제. Ending._ready에서 호출(런당 1회).
func record_ending(id: String) -> void:
	# 결말 미리보기와 14-2 직행처럼 디버그 탭에서 갈라져 나온 판은 아무것도 남기지 않는다(2026-12-23). 디버그 탭이 진행 데이터는
	# 바뀌지 않는다고 안내한다. 남기면 끝까지 가지 않은 막 스냅샷이 확정되고 진짜 이어하기가 지워진다(감사 A-9/B-1).
	if is_side_trip():
		return
	if id != "" and not (id in endings_seen):
		endings_seen.append(id)
	if level >= Difficulty.FIELD:
		legend_open = true
	if level == Difficulty.LEGEND and not gears.has("gold"):
		gears.append("gold")
	playthrough_count += 1
	best_score = maxi(best_score, score)
	# 라이벌 기억 적립(축 C) · 처리 이력 + 상충 추천 간파율(런 누적 → 영속 합산).
	RivalMemory.absorb_finished_run()
	save_settings()
	# 팔림프세스트 승격 · 완주한 런의 막 경계 스냅샷만 재진입 원료가 된다.
	promote_act_snapshots()
	clear_run()

# 다회차 · 완주 1회 이상(영속) 또는 즉시 리플레이(replaying). 오프닝/인게임 대사 변형의 단일 신호.
func is_replay_run() -> bool:
	return playthrough_count >= 1 or replaying

# 디버그 · 영속 메타를 "새 환경" 기본값으로 되돌린다(Settings 디버그 탭 초기화용).
# 키바인드·볼륨·디스플레이는 안 건드림 · 완전한 새 환경은 파일 삭제 + 재시작으로.
func reset_meta_memory() -> void:
	_habits.forget()
	tutorial_done = false
	explained = []
	seen_enemies = []
	_side_trip_topics = []
	hidden_visit_count = 0
	visited_arcturus = false
	endings_seen = []
	playthrough_count = 0
	legend_open = false
	legend_told = false
	gears = []
	gear = ""
	gold_told = false
	found_server_log = false
	observer_stinger_seen = false
	replaying = false
	RivalMemory.clear()

# --- 런 진행 저장(이어하기). 본문은 scripts/state/RunStore.gd ---
func _store_run_state(cf: ConfigFile, section: String) -> void:
	RunStore.store_run_state(cf, section)

func save_run() -> void:
	RunStore.save_run()

func has_run() -> bool:
	return RunStore.has_run()

func clear_run() -> void:
	RunStore.clear_run()

func forget_run() -> void:
	RunStore.forget_run()

# 디버그 탭이 다른 판으로 건너가기 직전에 하던 판을 담아 둔다. 타이틀의 "이어하기"(continue_run)가 되돌린다.
func hold_run() -> void:
	RunStore.hold_run(get_tree().current_scene)

func continue_run() -> String:
	return RunStore.continue_run()

func _restore_run_state(cf: ConfigFile, section: String) -> void:
	RunStore.restore_run_state(cf, section)

# --- 기록 재진입(팔림프세스트). 본문은 scripts/state/PalimpsestStore.gd ---

func save_act_snapshot() -> void:
	PalimpsestStore.save_act_snapshot()

func save_drive_snapshot() -> void:
	PalimpsestStore.save_drive_snapshot()

func promote_act_snapshots() -> void:
	PalimpsestStore.promote_act_snapshots()

func clear_pending_snapshots() -> void:
	PalimpsestStore.clear_pending_snapshots()

func has_any_confirmed_snapshot() -> bool:
	return PalimpsestStore.has_any_confirmed_snapshot()

func get_act_snapshot_summary(act: int) -> Dictionary:
	return PalimpsestStore.get_act_snapshot_summary(act)

func start_reentry(act: int) -> bool:
	return PalimpsestStore.start_reentry(act)

# --- 설정과 영속 기록 저장. 본문은 scripts/state/SettingsStore.gd ---
func load_settings() -> void:
	SettingsStore.load_settings()

func save_settings() -> void:
	SettingsStore.save_settings()

# 디스플레이 설정(전체화면/창 크기)을 DisplayServer에 즉시 반영.
# Main.gd가 load_settings 직후 호출, Settings에서 값 바꿀 때도 호출.
# 웹: 창 크기는 브라우저 캔버스가 정하므로 무시 · 전체화면만 적용(버튼 입력=사용자 제스처라 허용됨).
func apply_display_settings() -> void:
	if OS.has_feature("web"):
		OrientationGuard.set_web_fullscreen(fullscreen)
		return
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var idx: int = clampi(window_size_index, 0, WINDOW_SIZES.size() - 1)
	var sz: Vector2i = WINDOW_SIZES[idx]
	DisplayServer.window_set_size(sz)
	# 창 크기 변경 후 현재 모니터 중앙으로 재배치 (안 하면 좌상단으로 튐).
	var screen_idx: int = DisplayServer.window_get_current_screen()
	var screen_pos: Vector2i = DisplayServer.screen_get_position(screen_idx)
	var screen_size: Vector2i = DisplayServer.screen_get_size(screen_idx)
	DisplayServer.window_set_position(screen_pos + (screen_size - sz) / 2)

func open_feedback() -> void:
	open_page(FEEDBACK_KO if Loc.lang == "ko" else FEEDBACK_EN)

# 바깥 페이지를 브라우저(데스크톱)나 새 탭(웹)으로 연다. 웹의 window.open 은 사람이 누른 그 순간에만 열리므로 단추의 pressed 에서 부른다.
# 시험으로 돌리는 게임에서는 열지 않는다. 단추를 마구 누르는 검사가 사용자의 크롬에 탭을 끝없이 연 적이 있다(2026-12-23).
# 바깥을 여는 코드는 여기 하나뿐이다(tools/name_lint.py 가 본다).
func open_page(url: String) -> void:
	if persist_blocked or OS.has_environment("EOY_TEST") or DisplayServer.get_name() == "headless":
		print("[page] 시험 중이라 열지 않는다: ", url)
	elif OS.has_feature("web"):
		JavaScriptBridge.eval("window.open('%s', '_blank')" % url, true)
	else:
		OS.shell_open(url)

# --- 플레이 습관 프로필. 본문은 scripts/state/PlaystyleProfile.gd ---

# BotRunner 전용 · 방 체인 전환의 씬 교체(SceneRouter.go)가 러너 씬을 파괴하므로,
# 켜져 있으면 Stage가 씬 전환을 생략하고 러너가 다음 방을 직접 띄운다. 게임 플레이 무관.
var bot_headless: bool = false

func _process(delta: float) -> void:
	# 일시정지(레벨업 오버레이 등) 중엔 _process가 멈추므로 활동 시간만 쌓인다.
	_habits.tick(delta)
	# 스테이지/방 타이머도 같은 원리 · 일시정지·메모 시간은 [RUN] 기록에서 자동 제외.
	_metrics.tick(delta)

func get_playstyle() -> Dictionary:
	return _habits.get_playstyle()

func profile_stage_begin() -> void:
	_habits.profile_stage_begin()

func profile_stage_end(alive_enemies: int) -> void:
	_habits.profile_stage_end(alive_enemies)

func profile_note_dash() -> void:
	_habits.profile_note_dash()

func profile_note_jump() -> void:
	_habits.profile_note_jump()

func profile_note_shot(airborne: bool, fire_dist: float) -> void:
	_habits.profile_note_shot(airborne, fire_dist)

func profile_note_grenade() -> void:
	_habits.profile_note_grenade()

func profile_note_damage(amount: int) -> void:
	_habits.profile_note_damage(amount)
