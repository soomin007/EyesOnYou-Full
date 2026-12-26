class_name BossSentinel
extends CharacterBody2D

# 핵심부(lab) ARENA 보스. 명세: docs/design/world_layout.md §2.10 · 2차 리워크 docs/design/drafts/sentinel_v2_spec_2026-09-11.md §9.
# 구조(§9.3): 보스전의 길이는 무적이 아니라 "플레이어가 피하느라 못 쏘는 시간"(위협 밀도)에서 얻는다.
#  P1 위용(x 추적 · 폭탄 쌍 + 잔류 불 · 열 방출) → P2 시설 + 2패스 스윕(김 꼬리 · 반환 미사일) → P3 누출(순찰 · 잔해)
#  → 위장 자폭(붉은 띠 · 낙석 박자) → 암전 → 재점화 → P4 폭주(급습 주기) → 진짜 자폭.
# 남는 무적 = 페이즈 freeze 1.2 × 2(P2·P3 진입 · P4는 암전+재점화) · 자폭 카운트다운 3.6 × 2(잔탄 즉사 방지 · 예외 명시)
#  · 암전 1.0 + 재점화 0.6.
# 노출 보장(§9.0 · 수정 1회차): 앵커 패턴은 시간이 아니라 행동으로 보장한다. P1 폭탄은 첫 프레임에 예고 시작 ·
#  전환 시 예고 중인 폭탄은 지우지 않고 즉시 투하 · 열 방출 중에도 폭탄은 계속 · 전환 직전에 시작된 열 방출은
#  freeze 동안 계속 뿜는다 · P2/P3 앵커 스윕의 예고(붉은 선 0.8s)는 freeze 마지막 0.8s와 겹쳐 돌고, freeze가 끝난
#  첫 프레임에 패스 1이 출발한다(3회차): 예고를 freeze 뒤에 두면 제자리 만렙 화력이 예고 0.6s 안에 몫을 비워 전환이
#  스윕을 끊고, 한 패스도 안 보고 자폭까지 간다(3회차 감사 · sweeps 2 · dash 0). 패스 중 바닥은 벽에서 처리(형태 2).
# 적 그룹("enemy")에 추가돼서 ARENA enemy_clear 카운트에 자연스럽게 포함된다. SentinelDirector가 killed 시그널을 받아 클리어 처리.

signal killed(at_position: Vector2)
signal phase_changed(new_phase: int)
signal self_destruct_started
signal self_destruct_disarmed
signal overheat_stalled
signal fell(pos: Vector2)                # 증기에 맞아 떨어진 몸이 바닥에 닿았다
signal sweep_telegraphed
# 2차 리워크 계측 계약(impl_plan) · 하니스(SentinelAudit)가 에지를 센다.
signal purge_started
signal purge_ended
signal sweep_pass_started(idx: int, y: float)
signal sweep_pass_ended(idx: int, completed: bool)
signal turn_missiles_fired
signal bomb_pair_dropped
signal fire_patch_ignited(pos: Vector2)
signal lunge_marker(pos: Vector2)
signal lunge_slam(pos: Vector2)
signal lunge_dwell_started
signal detonated(pos: Vector2, is_final: bool)
signal floor_reached(phase: int)

# ─── HP · 페이즈 임계(비율 · §9.4) ───
const HP_MAX: int = 58                # 52 → 58(2026-12-26). 망치도 총에 맞게 되어 싸움이 1할 넘게 짧아진 만큼 올렸다
const HP_PHASE2_RATIO: float = 0.70   # p2_threshold = round(max_hp × r) · HP바 70 눈금과 일치
const HP_PHASE3_RATIO: float = 0.35   # p3_threshold = round(max_hp × r) · HP바 35 눈금과 일치
const HP_SELF_DESTRUCT: int = 8       # 이 값 이하 시 자폭 카운트다운 시작(버퍼 · 잔탄 즉사 방지, 자폭 시퀀스 보장)
const HP_SELF_DESTRUCT_STORY: int = 2 # 스토리 보스(HP 8)는 더 낮게 · 충분히 싸운 뒤 자폭
const HP_MAX_STORY: int = 8           # 스토리 모드 · P2/P3 스킵, 자폭 트리거까지 짧게
const PHASE_FREEZE_DURATION: float = 1.2  # 페이즈 전환 시 정지 + 무적 시간(허용 형태 1)

# ─── 열 방출(PURGE) · 배기의 대체 공격(§9.5(c)) ───
# 피해는 그대로 HP에 박히고 _heat에 누적. 페이즈 몫의 절반에 닿으면 예고 0.5s 뒤 1.6s 동안 보스가 멈춰
# 아래로 증기 기둥 + 양옆으로 증기 구름을 뿜는다. 피격 가능 · 구름 안에서 쏘며 1~2 맞거나 밖에서 1/5로 쏘거나.
const HEAT_CAP_RATIO: float = 0.5     # heat_cap = maxi(4, ceil(phase_quota × r)) · 17픽 P1 10 · P2 12 · P3 8
const PURGE_TELEGRAPH: float = 0.5
const PURGE_DURATION: float = 1.6
const PURGE_COOLDOWN: float = 5.0     # 같은 페이즈 2회 억제
const PURGE_COLUMN_HALF_W: float = 70.0   # 기둥 반폭(그린 폭 = 판정 폭)
const PURGE_CLOUD_REACH: float = 260.0    # 구름 최대 도달(0→260 · 1.6s 팽창)
const PURGE_CLOUD_HALF_H: float = 40.0
const PURGE_TICK: float = 0.6
const PURGE_DAMAGE: int = 1
# 위장 자폭(1회) · 페이크 보스 서사(§7)의 전투 내 실연. 첫 자폭은 진짜처럼 터지지만 암전 뒤 재점화한다.
const REIGNITE_HP_RATIO: float = 0.30     # 재점화 몫(68 → 21) · 급습 1사이클이 실제로 존재
const REIGNITE_SPEED_MUL: float = 1.15
const BLACKOUT_DURATION: float = 1.0      # 위장 폭발 뒤 기만(HP바 0 · 글로우 소등)
const REIGNITE_RAMP: float = 0.6          # 글로우·HP바 램프업

# 증기 과열 실속(2026-08-22 카운터플레이) · 증기 기둥(분출 중 열기둥 포함)에 걸리면 잠깐 멎는다 = 보상 창.
const STALL_DURATION: float = 2.4      # 바닥에 닿은 때부터 센다. 위쪽 발판에 있던 요원이 내려오는 데 1초 남짓 걸린다
# 증기에 맞으면 그 자리의 바닥까지 떨어져 눕는다. 발판 사이에 떠 있으면 옆에서 쏠 자리가 없다
const FALL_JERK: float = 0.14          # 몸이 한 번 뒤틀리는 시간
const FALL_ACCEL: float = 4600.0
const FALL_MAX: float = 2000.0
const LIE_Y: float = 42.0              # 누웠을 때 바닥에서 몸 가운데까지. 바닥에 선 요원의 총구(31 위)가 몸통 상자에 든다
const RISE_T: float = 0.5              # 몸을 일으켜 떠오르는 시간. 아직 아프지 않다
const RISE_V: float = 420.0
const SHOVE_V: float = 330.0           # 떨어지는 몸에 닿은 요원이 옆으로 밀리는 빠르기
const STALL_COOLDOWN: float = 9.0     # 연쇄 스턴 방지(분출 주기 3.2s × 분출구 2기)
const STALL_HALF_X: float = 60.0      # 기둥 x 겹침 판정 반폭(기둥 32 + 몸체 35)

# ─── 자폭(§9.8) · 붉은 띠(높이만이 답) + 천장 낙석 박자 ───
# 4.2(3.6에서 · 3회차): 지면 → 스텝(1084) → 중층(940) → 상층(800) 3단은 단마다 136~144px라 전부 이단 점프가 필요하고
# 회피 봇 실측 순 등반 3.1s(spec 추정 2.4s는 낙관). 경보 읽는 반응 0.6 + 3.1 = 3.7 > 3.6이면 지면 시작 플레이어가
# 정직하게 움직여도 0.1s 차로 띠 안에서 맞는다. 실측 + 여유 0.5. HUD 초깃값·하니스는 이 상수를 읽는다.
const SELF_DESTRUCT_TIME: float = 4.2
const SELF_DESTRUCT_CHASE_SPEED: float = 140.0  # 착지 뒤 플레이어 쪽으로 기어 옴(연출 · 판정은 띠)
const SELF_DESTRUCT_FALL_ACCEL: float = 600.0   # 급강하 · 1190까지 ≤ 1.6s
const SD_BAND_Y: float = 900.0        # 플레이어 global_position.y ≥ 이 값 → SD_BAND_DAMAGE · 그 외 0(표시 = 판정)
const SD_BAND_DAMAGE: int = 3
const SD_BAND_X_MAX: float = 2200.0   # 띠 가로(무대 폭)
const SD_DEBRIS_DELAY: float = 0.3    # 폭발 뒤 낙석 박자
const SD_DEBRIS_COUNT: int = 4        # 상층 7곳 중 4곳 · 안전한 자리 = 남는 3곳 + 데크 2단 아래 (1100,800) 엄폐 발판 = 4곳
# 낙석 후보(lab 상층 발판 윗면 · MapData._lab platforms) · 812×2 · 668×2 · 600×2 · 528.
# (1100,800)은 데크 2단(1100,528 · 폭 320) 바로 아래라 후보에서 뺐다: 덩이는 낙하선 위 첫 발판(데크 2단)에서
# 부서지므로(관통 폐지 · FallingDebris) 그 자리는 언제나 엄폐처다. 낙하는 trigger_once에 발판 목록을 넘겨
# 착지면을 실제 최상단 발판으로 맞춘다(표시 = 판정).
const SD_DEBRIS_SPOTS: Array = [
	Vector2(560.0, 812.0), Vector2(1640.0, 812.0),
	Vector2(300.0, 668.0), Vector2(1900.0, 668.0), Vector2(700.0, 600.0), Vector2(1500.0, 600.0),
	Vector2(1100.0, 528.0),
]
const SPARK_INTERVAL: float = 0.12  # 파지직 파티클 간격

const TOUCH_DAMAGE: int = 1
const TOUCH_COOLDOWN: float = 1.0
const TOUCH_BODY: Vector2 = Vector2(80.0, 58.0)     # 요원을 다치게 하는 몸통의 상자. 그려진 몸통보다 조금 작다
const HERO_BOX: Vector2 = Vector2(28.0, 56.0)       # 요원의 몸. 발이 원점이다

# ─── 페이즈별 이동/공격 파라미터 ───
const SPEED_P1: float = 77.0   # P1 x 추적 속도(플레이어 240의 1/3 · 거리를 벌릴 수 있다)
const SPEED_P2: float = 165.0
const SPEED_P3: float = 220.0
const BOMB_INTERVAL_P1: float = 2.4   # 쌍 투하라 실효 밀도 유지(§9.4)
const BOMB_INTERVAL_P2: float = 2.0
const BOMB_INTERVAL_P3: float = 1.6
const BOMB_INTERVAL_P4: float = 1.4
const BOMB_TELEGRAPH: float = 0.5
const BOMB_SPAWN_DY: float = -40.0    # 보스 y-40에서 투하 · 데크 2단(528)에 떨어져 터진다(결함 (다) 해소)
const BOMB_PAIR_GAP: float = 0.45     # 두 번째 폭탄까지
const BOMB_PAIR_DX: float = 90.0      # 두 번째 폭탄은 진행 방향 +90px
# 잔류 불(FirePatch.gd와 같은 값 · 하니스 대조)
const FIRE_PATCH_W: float = 150.0
const FIRE_H: float = 36.0
const FIRE_DURATION: float = 2.2
const FIRE_TICK: float = 0.5
# 불 동시 존재 상한(FirePatch.MAX_TOTAL / MAX_SAME_SURFACE와 같은 값) · 초과분은 남은 수명이 짧은 것부터 즉시 소멸.
# 한 쌍 = 불 2라 같은 발판 2 = "새 쌍이 옛 쌍을 밀어낸다" · 17픽 밀도(쌍 + 불 2.2s)는 그대로, 약한 빌드에서 P1 장기
# 체류가 "설 자리 없음"으로 굳는 것만 막는다.
const FIRE_MAX_TOTAL: int = 4
const FIRE_MAX_SAME_SURFACE: int = 2
const MISSILE_INTERVAL_P2: float = 3.5
const MISSILE_INTERVAL_P3: float = 2.5
const MISSILE_TELEGRAPH: float = 0.3
const MISSILE_SPEED: float = 380.0
const MISSILE_SECOND_VOLLEY: float = 0.45  # 두 볼리 간격 < 표준 대시 재사용 0.56 · 두 번째만 유도
# P1 호버 = 데크 2단 사수가 수평 사격으로 닿는 높이. 데크 2단 발판(1100,528 · 두께 24)의 윗면은 516 → 발 516 ·
# 총구 516-31 = 485. 보스 콜리전 반높이 25라 520이면 상자 495~545 · 단발(부채꼴 없는 기본 빌드) 수평탄(y 482~488)이
# 10px 위로 비켜 120s 동안 한 발도 안 박혔다(3회차 감사 · base 봇 P1 체류 120s · purge 0). 500 → 상자 475~525 ✓.
# 데크 1단(윗면 656 · 총구 625)·연결 플레이트(588 · 557)에선 점프샷(점프 104 → 521/453이 상자를 지난다).
const HOVER_Y: float = 500.0
const HOVER_RANGE_X: Vector2 = Vector2(200.0, 2000.0)  # 좌/우 한계 (lab 2200 기준)
# 정지 거리 60 < min(기둥 반폭 70 · 폭탄 반경 70 · 불 반폭 75). 80이면 멈춘 보스의 아래 공격 3종이 제자리 표적을
# 5~10px 차이로 전부 비켜 갔다(2회차 감사 실측 · 데크 2단 고정 봇 bomb 0 · purge 0). 접촉 50은 여전히 밖(P1 데크 2단
# 사수 · dx 60 · dy 16 → 62 > 50).
# 물러남 40: 플레이어가 보스 바로 밑으로 들어오면(또는 보스 스폰 자리에 서 있으면) 60까지 물러난다. 안 물러나면 dead
# zone 안에 멈춘 보스가 접촉 1/1.0s를 반복하고 그 피격 무적(0.8~1.0s)이 폭탄·불·증기 판정을 전부 가려 "데크 2단
# 사수에게 닿는 것은 접촉뿐"이 된다(3회차 감사 · 스폰 x 위 고정 봇 bomb 0 · purge 0 · touch 2). 40~60 사이는 정지(이력).
const TRACK_DEAD_ZONE: float = 60.0
const TRACK_BACKOFF_ZONE: float = 40.0
# P2+ 고도 추적 · 플레이어 고도보다 TRACK_OFFSET_Y 위 밴드로 내려온다(상층 캠핑 해소 축).
const HOVER_Y_MIN: float = 400.0
const HOVER_Y_MAX: float = 860.0
const TRACK_OFFSET_Y: float = 340.0
const GROUND_Y_LAB: float = 1220.0   # 자폭 추락 바닥(콜리전 대신 수동 클램프 · 비행체는 발판 관통)
# ─── 데크 스윕 · 2패스(§9.6 P2) ───
# 예고 0.8(경로선 · 날개 주황) → 패스 1(640 · 김 꼬리) → 반환 0.5(벽에서 재조준 · 미사일 2발) → 패스 2 → 종료.
const SWEEP_INTERVAL_P2: float = 6.5
const SWEEP_INTERVAL_P3: float = 4.5
# 앵커 스윕 · 페이즈 진입 시 예고는 freeze 마지막 SWEEP_TELEGRAPH 동안 돌고(_anchor_sweep_armed) 패스 1은 freeze 종료
# 첫 프레임에 출발(시간이 아니라 행동으로 노출 보장 · §9.3). 17픽은 P2 몫 24를 0.6s에 비우므로 freeze 뒤에 예고를
# 두면(1·2회차) 예고 중 바닥 → 전환으로 스윕이 끊겼다. 0은 restore_phase(재시작 · freeze 없음) 경로의 첫 스윕용.
const SWEEP_FIRST_CD_P2: float = 0.0
const SWEEP_FIRST_CD_P3: float = 0.0
const SWEEP_TELEGRAPH: float = 0.8
const SWEEP_SPEED: float = 640.0
const SWEEP_Y_MAX: float = 1140.0   # 지면(1220) 위 여유 · 지면 깔기 금지
const SWEEP_TURN: float = 0.5
const TURN_MISSILES: int = 2
const TURN_MISSILE_GAP: float = 0.45
const SWEEP_LINE_FADE: float = 0.3     # 돌진 시작 시 경로선 페이드(인트로 "빨간 신호가 멎은 틈")
# 김 꼬리(_SweepTrail) · 지나간 경로에 y±45 · 2.0s · 1 · 패스당 플레이어 1회. 단일 점프(체공 0.77s)로 스윕이 공짜가
# 되는 구멍 봉쇄. 2.0 = 표준 빌드 삼단 점프 자유 낙하 체공 1.73s 위(1.4는 삼단 점프에 뚫렸다 · 수정 1회차).
# 활강 유지(체공 3.25s)는 그 동안 사격 불가라 가동률 비용으로 인정.
const TRAIL_HALF_H: float = 45.0
const TRAIL_LIFE: float = 1.0   # 2.0 → 1.0(2026-09-11 저녁 · "연기가 너무 오래 남아 피할 수 없다") · 첫 패스에만
const TRAIL_DAMAGE: int = 1
const TRAIL_SEG_W: float = 64.0
# ─── P4 급습(§9.6 P4) · 마커 0.7 → 1300px/s 돌입 → 슬램 반경 130 → 체류 0.8(5/5 자리) → 탈출 패스(김 꼬리) ───
const LUNGE_MARKER: float = 0.7
const LUNGE_SPEED: float = 1300.0
const LUNGE_SLAM_R: float = 130.0
const LUNGE_FLOOR: float = 420.0      # 뛰어오른 요원 밑에서 바닥을 찾는 깊이. 이보다 깊으면 발 자리를 그대로 찍는다
const LUNGE_SLAM_DAMAGE: int = 1
const LUNGE_DWELL: float = 0.8
const LUNGE_CYCLE: float = 4.5

# 페이즈 전환 시 소환되는 잔당 · 역할 고정(§9.10): P2 드론 2 = 데크 2단 정지 사격 금지 · P3 순찰 2 = 스윕 대피처 점거.
const SUMMON_OFFSET_X: float = 760.0
const SUMMON_DRONE_HP: int = 1
const SUMMON_PATROL_HP: int = 2
# 순찰 스폰 = 연결 플레이트(700,600)/(1500,600) 윗면. 데크 1단 렉 (300/1900,628)은 데크 2단 사수에서 ~800px라
# 8s 안 300px 접근을 못 해(하니스 minions_effective 2/4) 안쪽으로 당겼다. hunt라 가장자리에서 떨어져 내려온다.
const PATROL_SPAWN_POINTS: Array = [Vector2(700.0, 560.0), Vector2(1500.0, 560.0)]

var hp: int = HP_MAX
var max_hp: int = HP_MAX          # HP 게이지 분모 · 성장 스케일(apply_hp_bonus)·스토리 축소 반영
var p2_threshold: int = 36
var p3_threshold: int = 18
# 인트로 홀드 · Stage 보스 인트로 컷씬(BGM 빌드업 구간) 동안 AI 정지. Stage가 켜고 끈다.
var intro_hold: bool = false
var waking: int = 0       # 등장 장면에서 어디까지 깨어났나. 0 잠듦, 1 눈과 불이 켜짐, 2 울부짖음, 3 어깨의 등이 켜짐. 그림(HulkRig)만 본다
var phase: int = 1
# 스토리 모드 · _ready에서 GameState 보고 결정. true면 P2/P3 전환·소환·스윕·열 방출·급습 전부 생략.
var story_simplified: bool = false
var dir: int = 1  # 1=우, -1=좌
var dead: bool = false
var visual: Node2D
var touch_cd: float = TOUCH_COOLDOWN   # 등장 직후 접촉 유예 1.0s · 스폰 자리(데크 2단 위)에 겹친 플레이어를 첫 프레임에 치지 않는다
var bomb_cd: float = 0.0            # 0 = 첫 평시 프레임에 바로 예고(P1 폭탄 쌍이 17픽 0.6s 안에도 나오게) · 보류 상태에서도 흐른다
var _bomb_owed: bool = false        # 보류 상태(돌진·freeze·실속·급습 돌입/체류)에서 주기가 찼다 · 풀리는 첫 프레임에 예고 없이 1쌍 즉시
var missile_cd: float = 3.0
var bomb_telegraph_t: float = 0.0   # >0: 텔레그래프 진행 중
var pending_bomb_x: float = 0.0
var missile_telegraph_t: float = 0.0
var pending_missile_dir: int = 0
var _bomb_pair_t: float = 0.0       # >0: 두 번째 폭탄 대기
var _bomb_pair_dir: int = 1
var _missile_second_t: float = 0.0  # >0: 두 번째 볼리(유도) 대기
var self_destruct_active: bool = false
var self_destruct_t: float = 0.0
var phase_freeze_t: float = 0.0  # 페이즈 전환 시 잠깐 정지 (시각적 강조)
var summoned_minions: Array = []  # 페이즈 소환 잔당 · 보스 처치 시 함께 정리.
var self_destruct_fall_v: float = 0.0  # 자폭 중 추락 속도 누적 (gravity-like)
var spark_t: float = 0.0  # 파지직 spawn 타이머
var stall_t: float = 0.0            # >0: 증기에 맞아 멈춘 동안(공격 정지, 피격 가능). 떨어지는 동안에는 줄지 않는다
var down: int = 0                   # 0 아니다, 1 떨어진다, 2 누워 있다, 3 일어난다
var _down_t: float = 0.0
var _down_y: float = 0.0            # 몸 가운데가 멈출 높이
var _stall_cd: float = 0.0
var _fake_destruct_done: bool = false   # 위장 자폭 소진 여부(true = P4)
var _speed_mul: float = 1.0         # 재점화 후 이동 배속
var _debris_nodes: Array = []       # P3 낙하 잔해(§6-3) · 사망 시 정리
# 열 방출 상태
var _heat: int = 0                  # 이 페이즈에서 박힌 피해 누적 · heat_cap에 닿으면 열 방출
var heat_cap: int = 4
var _purge_t: float = 0.0           # >0: 열 방출 진행(예고 0.5 + 방출 1.6 · 카운트다운)
var _purge_cd: float = 0.0
var _purge_pending: bool = false    # 스윕/실속/freeze 중 도달 → 끝난 직후 개시
var _purge_tick_t: float = 0.0
var purge_column_len: float = 0.0   # 보스 아래 첫 발판/지면까지(레이캐스트 layer 1)
var purge_cloud_reach_now: float = 0.0
var _purge_clouds: Array = []       # _PurgeCloud 2개(좌/우)
var _purge_column: Node2D = null
# 페이즈 몫 바닥(§9.5(a)(b)) · 돌진 중 바닥 도달은 패스가 벽에 닿을 때 처리. 그 동안 floor_hold_t 누적.
var _transition_pending: int = 0
var _sd_pending: bool = false
var floor_hold_t: float = 0.0
var floor_hold_max: float = 0.0
# 위장 자폭 뒤 암전/재점화
var _blackout_t: float = 0.0
var _reignite_t: float = 0.0
var _reignite_target_hp: int = 0
var hp_display_zero: bool = false   # 암전 중 HP바 0 기만(디렉터가 읽는다)
# 스윕/급습 상태기 · 0 없음 · 1 예고 · 2 패스1 · 3 반환 · 4 패스2 · 5 급습 마커 · 6 돌입 · 7 체류 · 8 탈출 패스
var _sweep_state: int = 0
var _sweep_t: float = 0.0
var _sweep_y: float = 0.0
var _sweep_dir: int = 1
var _sweep_cd: float = 5.0
var _anchor_sweep_armed: bool = false   # 전환 직후 true · freeze 마지막 0.8s에 예고 시작(패스 1 = freeze 종료 첫 프레임)
var _sweep_line: Line2D = null
var _trail_last_x: float = 0.0
var _trail_pass_id: int = 0
var _turn_missiles_left: int = 0
var _turn_missile_t: float = 0.0
var _lunge_cd: float = 0.0
# 플레이어 마지막 착지 y(is_on_floor 프레임마다 갱신) · 스윕 조준 표본. 공중에서 샘플하면 점프 미끼에 걸려
# 패스 2가 빈 고도를 지나간다(수정 1회차). NAN = 아직 표본 없음 → 현재 y.
var _player_ground_y: float = NAN
var _lunge_target: Vector2 = Vector2.ZERO
var _lunge_marker_node: Node2D = null
# 자폭 띠
var _sd_band: ColorRect = null
# 과열 가독 · 열이 찰수록 몸체 주변이 달아오르고(예고 tell), 방출 중엔 라벨이 상태를 글자로 말한다.
var _heat_glow: Node2D = null
var _vent_label: Label = null

const LABEL_PURGE: String = "김을 뿜는 중"
const LABEL_STALL: String = "과열로 멈춤"

# 과열 글로우 · 열 누적(_heat/heat_cap)에 비례하는 주황 발광. modulate 틴트는 피격
# 플래시·페이즈 틴트가 덮어쓰므로(known_issues) 별도 자식 노드로 그린다.
class _HeatGlow extends Node2D:
	var heat: float = 0.0
	func _init() -> void:
		material = Fx.material()
	func _process(_delta: float) -> void:
		if heat > 0.02:
			queue_redraw()
	func _draw() -> void:
		if heat <= 0.02:
			return
		var a: float = clampf(heat, 0.0, 1.0)
		Fx.shape(self, FxRecipes.K_GLOW, Vector2.ZERO, Vector2(104.0, 86.0), Color(1.0, 0.36, 0.10, 0.55 * a))
		Fx.shape(self, FxRecipes.K_GLOW, Vector2.ZERO, Vector2(66.0, 54.0), Color(1.0, 0.56, 0.20, 0.65 * a))
		# 반 넘게 달아오르면 몸체 위로 아지랑이가 오른다.
		if a > 0.5:
			var t: float = Time.get_ticks_msec() * 0.001
			for i in 4:
				var f: float = fposmod(t * 0.8 + float(i) * 0.25, 1.0)
				Fx.shape(self, FxRecipes.K_STEAM, Vector2(sin(float(i) * 2.4) * 34.0, -20.0 - 58.0 * f), Vector2.ONE * (13.0 + 15.0 * f),
					Color(1.0, 0.76, 0.56, (a - 0.5) * 0.9), 0.08 + 0.8 * f, i * 13 + 5)

# 열 방출 구름 · 보스 높이 좌우로 팽창하는 증기(주황 섞인 흰색 · 실속 스파크와 구분). 보스 자식 · 그린 폭 = 판정 폭.
class _PurgeCloud extends Node2D:
	var side: int = 1
	var reach: float = 0.0
	var half_h: float = 40.0
	func _init() -> void:
		material = Fx.material()
	func _draw() -> void:
		if reach <= 4.0:
			return
		var s: float = float(side)
		var t: float = Time.get_ticks_msec() * 0.001
		# 해로운 폭과 높이를 옅은 빛으로 먼저 채운다. 덩이 사이 틈도 맞는 자리임을 알린다.
		var near := Color(1.0, 0.58, 0.30, 0.12)
		var far := Color(1.0, 0.80, 0.62, 0.05)
		Fx.haze(self, Vector2.ZERO, Vector2(reach * s, 0.0), half_h, near, far, 20.0)
		var n: int = clampi(int(reach / 26.0) + 3, 4, 13)
		for i in n:
			var f: float = fposmod(t * 1.5 + float(i) / float(n), 1.0)
			var r: float = minf(lerpf(20.0, half_h * 1.18, sqrt(f)), maxf(16.0, reach * 0.8))
			Fx.shape(self, FxRecipes.K_STEAM, Vector2(s * lerpf(16.0, maxf(18.0, reach - r * 0.45), f), sin(float(i) * 2.4 + t * 2.0) * half_h * 0.34 * f), Vector2(r * 1.2, r),
				Color(1.0, 0.84, 0.70, 0.40 * smoothstep(0.0, 0.22, f)), lerpf(0.10, 0.45, f), i * 7 + 2 + side)
		Fx.shape(self, FxRecipes.K_GLOW, Vector2(24.0 * s, 0.0), Vector2(48.0, 46.0), Color(1.0, 0.46, 0.15, 0.36))

# 열 방출 기둥 · 보스 바로 아래로 첫 발판/지면까지 뻗는 증기. 보스 자식.
class _PurgeColumn extends Node2D:
	var half_w: float = 70.0
	var length: float = 0.0
	var k: float = 0.0   # 0→1 방출 진행(선명도)
	func _init() -> void:
		material = Fx.material()
	func _draw() -> void:
		if length <= 4.0:
			return
		var t: float = Time.get_ticks_msec() * 0.001
		var a: float = 0.32 + 0.08 * k
		var near := Color(1.0, 0.58, 0.30, 0.11 + 0.04 * k)
		var far := Color(1.0, 0.80, 0.62, 0.05 + 0.02 * k)
		Fx.haze(self, Vector2(0.0, 16.0), Vector2(0.0, length), half_w, near, far, 26.0)
		var n: int = clampi(int(length / 32.0) + 3, 5, 18)
		for i in n:
			var f: float = fposmod(t * 1.35 + float(i) / float(n), 1.0)
			var r: float = lerpf(40.0, half_w * 1.12, minf(1.0, f * 2.4))
			Fx.shape(self, FxRecipes.K_STEAM, Vector2(sin(float(i) * 2.4 + t * 2.3) * half_w * 0.20, lerpf(26.0, maxf(28.0, length - r * 0.5), f)), Vector2(r, r * 1.2),
				Color(1.0, 0.85, 0.72, a * smoothstep(0.0, 0.16, f)), lerpf(0.10, 0.42, f), i * 5 + 2)
		# 바닥에 부딪혀 양옆으로 깔리는 김. 판정 폭을 넘지 않는다.
		for i in 4:
			var f2: float = fposmod(t * 1.2 + float(i) * 0.25, 1.0)
			var s: float = -1.0 if i % 2 == 0 else 1.0
			Fx.shape(self, FxRecipes.K_STEAM, Vector2(s * half_w * (0.15 + 0.45 * f2), length - 10.0), Vector2(26.0 + 8.0 * f2, 15.0),
				Color(1.0, 0.90, 0.80, a), 0.12 + 0.70 * f2, i * 11 + 7)
		Fx.shape(self, FxRecipes.K_GLOW, Vector2(0.0, 34.0), Vector2(half_w * 1.05, 58.0), Color(1.0, 0.46, 0.15, 0.42))

# 김 꼬리 · 스윕 패스가 지나간 x 구간을 64px 단위 띠로 남긴다(y±45 · 1.4s · 1 · 패스당 플레이어 1회).
class _SweepTrail extends Node2D:
	var band_y: float = 0.0
	var half_h: float = 45.0
	var life_t: float = 1.4
	var life_max: float = 1.4
	var x0: float = 0.0
	var x1: float = 64.0
	var damage: int = 1
	var pass_id: int = 0
	var _hit_done: bool = false
	func _init() -> void:
		material = Fx.material()
	func _process(delta: float) -> void:
		life_t -= delta
		if life_t <= 0.0:
			queue_free()
			return
		if not _hit_done:
			_check_hit()
		queue_redraw()
	func _check_hit() -> void:
		var p: Node = get_tree().get_first_node_in_group("player")
		if p == null or not (p is Node2D):
			return
		var pos: Vector2 = (p as Node2D).global_position
		if pos.x < minf(x0, x1) or pos.x > maxf(x0, x1):
			return
		# 플레이어 몸통 [발-44, 발]과 띠 [band_y-half_h, band_y+half_h] 겹침.
		if pos.y < band_y - half_h or pos.y - 44.0 > band_y + half_h:
			return
		# 피격 무적 중이면 표식을 소모하지 않는다(take_hit이 무시하는데 패스 표식만 찍혀 "김에 한 번도 안 맞음"이 됐다 ·
		# 3회차 감사 · 통과 접촉 직후 김 위에 서 있는 봇 trail 0). 무적이 풀린 프레임에 다시 판정.
		var inv: Variant = p.get("invuln")
		if inv != null and float(inv) > 0.0:
			return
		if p.get("clear_protect") == true:
			return
		# 같은 패스의 띠 전체에 1회 표식 · 띠 여러 장에 연타로 맞지 않게.
		for n in get_tree().get_nodes_in_group("sweep_trail"):
			var pid = (n as Node).get("pass_id")
			if pid != null and int(pid) == pass_id:
				(n as Node).set("_hit_done", true)
		if p.has_method("take_hit"):
			p.call("take_hit", damage, false, "보스가 뿜은 김")
			SfxPlayer.play_at("spike_hit", pos, -6.0, 1.0, "steam_hit")
	func _draw() -> void:
		# 띠 하나가 64px이고 김 덩이는 그보다 커서 이웃 띠와 이어진 한 줄기로 보인다.
		# 사라질 때까지 맞기 때문에 서서히 옅어지지 않고 마지막 0.3초에만 걷힌다(표시 = 판정).
		var age: float = life_max - life_t
		var k: float = clampf(life_t / 0.30, 0.0, 1.0) * clampf(age / 0.08, 0.0, 1.0)
		var w: float = absf(x1 - x0)
		var lx: float = minf(x0, x1)
		var cell: int = int(floorf(lx / 64.0))
		Fx.shape(self, FxRecipes.K_GLOW, Vector2(lx + w * 0.5, band_y + half_h * 0.30), Vector2(w * 1.15, half_h * 1.05), Color(1.0, 0.48, 0.20, 0.40 * k))
		for i in 3:
			var s: float = float(cell * 3 + i)
			var r: float = half_h * (0.98 + 0.16 * sin(s * 3.1)) + 4.0 * age
			Fx.shape(self, FxRecipes.K_STEAM, Vector2(lx + w * (float(i) + 0.5) / 3.0 + sin(s * 2.4) * 9.0, band_y + sin(s * 1.9 + age * 1.7) * half_h * 0.30 - 5.0 * age), Vector2(r, r),
				Color(1.0, 0.92, 0.86, 0.38 * k), lerpf(0.12, 0.42, clampf(age / life_max, 0.0, 1.0)), posmod(cell * 17 + i * 23, 64))

# 급습 마커 · 플레이어 발밑 붉은 타원 + 보스 쪽 점선(잔해의 주황 호와 구분 · §9.14-8).
class _LungeMarker extends Node2D:
	var boss_ref: Node2D = null
	var k: float = 0.0   # 0→1 램프(점멸 없음 · 광과민)
	func _init() -> void:
		material = Fx.material()
	func _process(_delta: float) -> void:
		queue_redraw()
	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.32))
		Fx.shape(self, FxRecipes.K_GLOW, Vector2.ZERO, Vector2(150.0, 150.0), Color(1.0, 0.14, 0.12, 0.28 + 0.45 * k))
		draw_arc(Vector2.ZERO, 70.0, 0.0, TAU, 48, Color(1.0, 0.27, 0.2, 0.50 + 0.50 * k), 4.25, true)
		# 바깥 고리가 충격 반경(LUNGE_SLAM_R)이고, 남은 시간만큼 좁혀 드는 고리가 거기에 닿는 순간 떨어진다.
		draw_arc(Vector2.ZERO, 130.0, 0.0, TAU, 56, Color(1.0, 0.3, 0.25, 0.35 + 0.35 * k), 3.25, true)
		draw_arc(Vector2.ZERO, lerpf(230.0, 130.0, k), 0.0, TAU, 64, Color(1.0, 0.36, 0.28, 0.10 + 0.45 * k), 2.75, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if boss_ref != null and is_instance_valid(boss_ref):
			var to_b: Vector2 = boss_ref.global_position - global_position
			var n: int = int(to_b.length() / 28.0)
			var dash := PackedVector2Array()
			for i in n:
				dash.append(to_b * (float(i) / float(maxi(1, n))))
				dash.append(to_b * ((float(i) + 0.5) / float(maxi(1, n))))
			if dash.size() >= 2:
				draw_multiline(dash, Color(1.0, 0.3, 0.25, 0.40 + 0.40 * k), 2.0)

# 자폭 파편 · 포물선(중력 900) 0.9s 페이드.
class _Shard extends Node2D:
	var vel: Vector2 = Vector2.ZERO
	var life: float = 0.9
	var col: Color = Color(1.0, 0.6, 0.3)
	func _init() -> void:
		material = Fx.material()
	func _process(delta: float) -> void:
		life -= delta
		if life <= 0.0:
			queue_free()
			return
		vel.y += 900.0 * delta
		position += vel * delta
		queue_redraw()
	func _draw() -> void:
		# 달아오른 쇳조각과 그 뒤에 끌리는 불꼬리.
		var u: float = clampf(1.0 - life / 0.9, 0.0, 1.0)
		var back: Vector2 = vel.normalized() * clampf(vel.length() * 0.035, 6.0, 26.0)
		draw_set_transform(-back, vel.angle(), Vector2.ONE)
		Fx.shape(self, FxRecipes.K_STREAK, Vector2.ZERO, Vector2(back.length(), 4.5), Color(col.r, col.g, col.b, 0.9 * (1.0 - u)))
		draw_set_transform(Vector2.ZERO, u * 7.0 + col.g * 5.0, Vector2.ONE)
		Fx.shape(self, FxRecipes.K_SHARD, Vector2.ZERO, Vector2(8.0, 5.5) * (1.0 - 0.3 * u), Color(0.34, 0.31, 0.33).lerp(col, 0.75 * (1.0 - u)), u * 0.75, int(col.g * 60.0))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _set_heat(v: float) -> void:
	if _heat_glow == null:
		return
	(_heat_glow as _HeatGlow).heat = clampf(v, 0.0, 1.0)
	_heat_glow.queue_redraw()

func _heat_ratio() -> float:
	return clampf(float(_heat) / float(maxi(1, heat_cap)), 0.0, 1.0)

# 텔레그래프 시각 노드
var bomb_dot: ColorRect = null
var wing_l: Polygon2D = null
var wing_r: Polygon2D = null

func _ready() -> void:
	add_to_group("enemy")
	add_to_group("boss")
	collision_layer = 4
	# 비행체는 발판을 관통한다(mask 0). 고도 추적·스윕은 발판 밴드를 지나다녀 물리 충돌이 곧 낑김이다.
	# 자폭 추락의 착지는 GROUND_Y_LAB 수동 클램프가 대신한다.
	collision_mask = 0
	story_simplified = GameState.story_mode
	if story_simplified:
		max_hp = HP_MAX_STORY
		hp = HP_MAX_STORY
	_recalc_thresholds()
	heat_cap = _calc_heat_cap()
	# 콜리전 · 피격 면적 확대(피드백: 보스가 잘 안 맞음). 시각 2.5배와 같은 비율(56×40→70×50).
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(95.0, 68.0)   # 70×50 → ×1.36(2026-09-11 저녁 · 사용자 "보스 크기 키우자")
	col.shape = shape
	add_child(col)
	# 겉모습은 SentinelRig 가 실제 크기로 그린다. 가운데 몸이 판정(95x68)과 같고 둘레의 고리는 판정이 없다.
	visual = CharacterArt.build_sentinel(self)
	# 텔레그래프용 빨간 점 (폭탄 발사 직전)
	bomb_dot = ColorRect.new()
	bomb_dot.color = Color(1.0, 0.20, 0.20, 0.0)
	bomb_dot.position = Vector2(-3.0, 18.0)
	bomb_dot.size = Vector2(6.0, 6.0)
	add_child(bomb_dot)
	# 날개(좌/우) 깜빡임 · P2/P3 미사일 발사 텔레그래프
	wing_l = Polygon2D.new()
	wing_l.color = Color(1.0, 0.20, 0.20, 0.0)
	wing_l.polygon = PackedVector2Array([
		Vector2(-32, -2), Vector2(-20, -2), Vector2(-20, 2), Vector2(-32, 2),
	])
	add_child(wing_l)
	wing_r = Polygon2D.new()
	wing_r.color = Color(1.0, 0.20, 0.20, 0.0)
	wing_r.polygon = PackedVector2Array([
		Vector2(20, -2), Vector2(32, -2), Vector2(32, 2), Vector2(20, 2),
	])
	add_child(wing_r)
	# 과열 글로우(몸체 뒤) + 상태 라벨(몸체 위) · 열 방출의 "왜"를 화면이 말하게.
	_heat_glow = _HeatGlow.new()
	_heat_glow.z_index = -1
	add_child(_heat_glow)
	_vent_label = UiKit.ground(UiKit.label(LABEL_PURGE, UiKit.NOTE, Color(1.0, 0.74, 0.36), 1), 6, 0.86)
	_vent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vent_label.position = Vector2(-120.0, -112.0)   # 고리가 활짝 벌어져도 겹치지 않는 높이
	_vent_label.size = Vector2(240.0, 18.0)
	_vent_label.visible = false
	_vent_label.z_index = 4
	add_child(_vent_label)
	# 구운 방에서는 몸이 발판 뒤에 떠 있다가 때리러 올 때만 요원의 줄로 나온다(HulkRig.BEHIND). 판정의 자리는 그대로다
	if BakedRoom.live != null and visual is HulkRig and BakedRoom.live.decks_over(-1):
		z_index = -2

func _physics_process(delta: float) -> void:
	if dead:
		return
	_sync_arms()
	# 인트로 컷씬 동안 완전 정지 · 공격/이동/접촉 판정 없음(플레이어가 대사를 읽는 시간).
	if intro_hold:
		velocity = Vector2.ZERO
		return
	touch_cd = max(0.0, touch_cd - delta)
	_track_player_ground()
	# 몫 바닥 유지 누적(돌진 중 pending) · 하니스 불변식 floor_hold ≤ 3.0s.
	if _transition_pending != 0 or _sd_pending:
		floor_hold_t += delta
	# 위장 폭발 뒤 암전 → 재점화(형태 1 무적 · self_destruct_active 유지) · 자폭 분기보다 먼저.
	if _blackout_t > 0.0 or _reignite_t > 0.0:
		_blackout_process(delta)
		return
	# 자폭 카운트다운 진행 · 일반 AI 대신 급강하 뒤 기어 오며 파지직.
	if self_destruct_active:
		self_destruct_t += delta
		if self_destruct_t >= SELF_DESTRUCT_TIME:
			_detonate()
			return
		_self_destruct_motion(delta)
		_emit_sparks(delta)
		return
	# 페이즈 전환 정지. 전환 직전에 시작된 열 방출은 freeze 동안 계속 뿜는다(17픽은 첫 볼리에 열 방출이 서고 둘째
	# 볼리에 바닥이라 abort하면 P1 열 방출이 한 번도 안 닿는다 · §9.0). freeze가 끝나는 프레임에 남은 방출은
	# 마감해 앵커 스윕에 자리를 내준다(방출 시작 ≤ 전환이므로 여기까지 최소 2틱은 이미 나갔다).
	if phase_freeze_t > 0.0:
		phase_freeze_t -= delta
		# 앵커 스윕 예고 · freeze 마지막 SWEEP_TELEGRAPH 동안 붉은 선 + 날개 주황. 열 방출이 아직 뿜는 중이면 제자리에서
		# 예고만(고도는 패스 1이 돌진 중 맞춘다) · 아니면 조준 고도로 이동하며 예고.
		if _anchor_sweep_armed and _sweep_state == 0 and phase_freeze_t <= SWEEP_TELEGRAPH:
			_anchor_sweep_armed = false
			_begin_sweep()
		if _sweep_state == 1:
			_telegraph_step(delta, _purge_t <= 0.0)
		else:
			velocity = Vector2.ZERO
			move_and_slide()
		if _purge_t > 0.0:
			_purge_process(delta)
			if phase_freeze_t <= 0.0 and _purge_t > 0.0:
				_end_purge()
		_bomb_tick(delta, false)   # 무적 연출 중엔 보류 · 타이머만 누적
		return
	_stall_cd = maxf(0.0, _stall_cd - delta)
	if _purge_t <= 0.0:
		_purge_cd = maxf(0.0, _purge_cd - delta)
	# 증기에 맞아 떨어지고, 눕고, 일어난다. 공격이 멎고 피해는 그대로 박힌다(보상 창).
	if down != 0:
		_down_process(delta)
		_bomb_tick(delta, false)
		return
	# 열 방출 · 예고 0.5 + 방출 1.6 · 제자리 감속 · 피격 가능. 폭탄 쌍은 계속 떨어진다(제자리에서 아래로 투하 ·
	# 열 방출이 폭탄 주기를 잠식해 P1 폭탄 0이 되던 기아 해소). 접촉 판정은 쉰다: 멈춘 보스에 붙은 플레이어는 기둥·
	# 구름 틱이 이미 맞히는 자리이고, 접촉(1/1.0s)의 피격 무적이 증기 틱을 가려 "열 방출이 한 번도 안 닿음"으로
	# 읽혔다(3회차 감사 · 스폰 자리 고정 봇 purge 0 · touch 2).
	if _purge_t > 0.0:
		_purge_process(delta)
		_bomb_tick(delta, true)
		return
	# 스윕/급습 진행 중 · 일반 이동/공격 대신 상태기. 접촉 판정은 유지(관통이 곧 공격).
	# 폭탄 박자는 스윕 예고(1)·반환(3)·급습 마커(5)처럼 보스가 제자리인 동안 투하 가능 · 돌진 패스(2·4·8)·급습
	# 돌입/체류(6·7)에선 보류(타이머 누적) · 풀리면 밀린 1쌍 즉시. 스윕이 길어질수록 폭탄이 굶던 것(표준 제자리 봇
	# 22.5s 런에 쌍 1회) 해소.
	if _sweep_state != 0:
		_bomb_tick(delta, _sweep_state in [1, 3, 5])
		_sweep_process(delta)
		_check_touch_player()
		return
	# 평시 · 스윕이 예정돼 있으면(앵커 = freeze 종료 직후 cd 0 · 또는 실속 중 만료) 보류 열 방출보다 먼저 시작한다.
	# 스윕 우선(§9.3 "페이즈 진입 직후 앵커 패턴") · 열 방출은 스윕이 끝난 뒤 첫 평시 프레임에.
	if not story_simplified and not _fake_destruct_done and phase >= 2 and _sweep_cd <= 0.0:
		_begin_sweep()
		_check_touch_player()
		return
	# 보류된 열 방출은 여기서 개시(스윕/실속/freeze 종료 직후 첫 평시 프레임).
	if _purge_pending and _purge_cd <= 0.0:
		_begin_purge()
		return
	_move(delta)
	_attacks(delta)
	_check_touch_player()
	_check_steam_overheat()
	if story_simplified:
		return
	if _fake_destruct_done and phase >= 3:
		# P4 · 급습 주기. 일반 스윕·미사일·열 방출 없음.
		_lunge_cd -= delta
		if _lunge_cd <= 0.0:
			_begin_lunge()
	elif phase >= 2:
		_sweep_cd -= delta
		if _sweep_cd <= 0.0:
			_begin_sweep()

func _reset_label() -> void:
	if _vent_label == null:
		return
	_vent_label.visible = false
	_vent_label.text = LABEL_PURGE
	_vent_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.32))

# 증기 기둥 겹침 판정 · 분출 중인 SteamVent(짙은 증기 + 열기둥) 위에 겹치면 실속.
func _check_steam_overheat() -> void:
	if _stall_cd > 0.0 or phase < 2 or story_simplified:
		return
	for v in get_tree().get_nodes_in_group("steam_vent"):
		if not (v is SteamVent):
			continue
		var sv := v as SteamVent
		if sv.plume_height <= 0.0 or not sv.is_bursting():
			continue
		if absf(global_position.x - sv.global_position.x) > STALL_HALF_X:
			continue
		var up: float = sv.global_position.y - global_position.y
		if up >= 0.0 and up <= sv.height + sv.plume_height:
			_enter_stall()
			return

func _enter_stall() -> void:
	if down != 0 or _purge_t > 0.0 or self_destruct_active or dead or phase_freeze_t > 0.0:
		return
	_cancel_sweep()
	stall_t = STALL_DURATION
	down = 1
	_down_t = FALL_JERK
	velocity = Vector2(0.0, -70.0)
	_down_y = _floor_here() - LIE_Y
	_hold_debris(true)
	_clear_telegraphs(true)   # 폭탄 예고는 _bomb_tick 보류 분기가 밀린 쌍으로 돌린다(실속이 끝나면 즉시)
	SfxPlayer.play_at("boss_hurt", global_position)
	SfxPlayer.play_at("hatch_open", global_position, -4.0, 1.0, "boss_stall")
	_set_heat(1.0)
	if _vent_label != null:
		_vent_label.text = LABEL_STALL
		_vent_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))
		_vent_label.visible = true
	emit_signal("overheat_stalled")

# 그 자리의 바닥. 지면이거나 지면에 놓인 잔해 발판의 윗면이다. 위쪽 발판은 뒤로 지나간다
func _floor_here() -> float:
	var d: float = Fx.ground_below(get_parent(), Vector2(global_position.x, GROUND_Y_LAB - 60.0), 90.0)
	return GROUND_Y_LAB - 60.0 + d if d <= 90.0 else GROUND_Y_LAB

func _down_process(delta: float) -> void:
	match down:
		1:
			_down_t -= delta
			if _down_t <= 0.0:
				velocity = Vector2(0.0, minf(maxf(velocity.y, 0.0) + FALL_ACCEL * delta, FALL_MAX))
			move_and_slide()
			_shove_aside()
			if global_position.y >= _down_y:
				_touch_down()
		2:
			stall_t -= delta
			velocity = Vector2.ZERO
			if stall_t > STALL_DURATION - 0.25:
				_shove_aside()
			if stall_t <= 0.0:
				down = 3
				_down_t = RISE_T
				_reset_label()
				_set_heat(_heat_ratio())
				return
		3:
			# 두 팔로 바닥을 짚고 몸을 일으킨 다음 떠오른다
			_down_t -= delta
			velocity = Vector2(0.0, -RISE_V * smoothstep(0.65, 0.0, _down_t / RISE_T))
			move_and_slide()
			if _down_t <= 0.0:
				_end_down()
			return
	_emit_sparks(delta)
	_set_heat(1.0)

func _touch_down() -> void:
	down = 2
	global_position.y = _down_y
	velocity = Vector2.ZERO
	var at := Vector2(global_position.x, _down_y + LIE_Y)
	SfxPlayer.play_at("bomb_explode", at, -6.0, 1.0, "boss_slam")
	Fx.rubble(get_parent(), at, 0.9)
	for dx in [-62.0, 0.0, 62.0]:
		Fx.land_dust(get_parent(), at + Vector2(float(dx), 0.0), 1.5)
	emit_signal("fell", at)

# 다시 싸울 수 있게 된다. 일어나는 도중에 페이즈가 바뀌거나 자폭이 시작되어도 여기로 온다
func _end_down() -> void:
	if down == 0:
		return
	down = 0
	stall_t = 0.0
	_stall_cd = STALL_COOLDOWN
	touch_cd = maxf(touch_cd, 0.5)       # 바로 옆에서 쏘던 요원이 비켜날 틈
	# 누워 있는 동안 밀린 폭탄은 갚지 않는다. 예고 없이 떨어지면 다가와 있던 요원의 발밑에서 터진다. 예고부터 새로 한다
	_bomb_owed = false
	bomb_cd = 0.0
	_hold_debris(false)
	_set_heat(_heat_ratio())
	_reset_label()

# 누워 있는 동안에는 천장에서 새 잔해가 떨어지지 않는다. 다가가 쏠 바닥이 비어 있어야 한다
func _hold_debris(on: bool) -> void:
	for n in _debris_nodes:
		if is_instance_valid(n):
			(n as FallingDebris).hold = on

# 떨어지는 몸에 깔릴 요원을 옆으로 민다. 다치지는 않는다
func _shove_aside() -> void:
	var p: Node2D = _find_player()         # Player 라고 적으면 이 파일이 스테이지의 묶음에 끌려 들어간다(tools/load_order.py)
	if p == null or not p.has_method("apply_knockback"):
		return
	var gap: Vector2 = p.global_position + Vector2(0.0, -28.0) - global_position
	if absf(gap.x) < 66.0 and gap.y > -62.0 and gap.y < 120.0:
		p.call("apply_knockback", Vector2(SHOVE_V * (1.0 if gap.x >= 0.0 else -1.0), 0.0), 0.10)

# 플레이어 마지막 착지 y 표본 · 스윕 조준(_aim_y)이 공중 미끼 대신 이 값을 본다.
func _track_player_ground() -> void:
	var p: Node2D = _find_player()
	if p is CharacterBody2D and (p as CharacterBody2D).is_on_floor():
		_player_ground_y = p.global_position.y

# 스윕 조준 고도 · 플레이어의 마지막 착지 y - 42(보스 중심이 몸통 중심 높이) · 밴드 클램프.
func _aim_y(p: Node2D) -> float:
	var py: float = p.global_position.y if is_nan(_player_ground_y) else _player_ground_y
	return clampf(py - 42.0, HOVER_Y_MIN, SWEEP_Y_MAX)

# keep_bombs · 열 방출 개시 시엔 폭탄 예고/쌍 대기를 살려 둔다(방출 중에도 폭탄은 계속).
func _clear_telegraphs(keep_bombs: bool = false) -> void:
	missile_telegraph_t = 0.0
	_missile_second_t = 0.0
	if not keep_bombs:
		bomb_telegraph_t = 0.0
		_bomb_pair_t = 0.0
		_bomb_owed = false
		if bomb_dot != null:
			bomb_dot.color.a = 0.0
	if wing_l != null:
		wing_l.color = Color(1.0, 0.20, 0.20, 0.0)
	if wing_r != null:
		wing_r.color = Color(1.0, 0.20, 0.20, 0.0)

# ─── 열 방출(PURGE) ───

func _try_begin_purge() -> void:
	if story_simplified or _fake_destruct_done or dead or self_destruct_active:
		return
	if _purge_t > 0.0 or _heat < heat_cap:
		return
	# 쿨다운/스윕/실속/freeze 중이면 보류 · 풀린 직후 첫 평시 프레임에 개시(_physics_process의 pending 분기).
	# 쿨다운을 보류 없이 return하면 쿨다운 중 heat==cap에 닿은 뒤 추가 피격이 없을 때 영구 미개시(2회차 purge_probe).
	if _purge_cd > 0.0 or _sweep_state != 0 or down != 0 or phase_freeze_t > 0.0:
		_purge_pending = true
		return
	_begin_purge()

func _begin_purge() -> void:
	_purge_pending = false
	_purge_t = PURGE_TELEGRAPH + PURGE_DURATION
	_purge_tick_t = 0.0
	purge_cloud_reach_now = 0.0
	purge_column_len = 0.0
	# 돌진 잔여 속도(640)를 안고 시작하면 감속 420으로 487px를 더 나가 무대 밖(x -286)에서 숨은 무적이 된다 ·
	# 정지에서 시작(_begin_turn과 동형).
	velocity = Vector2.ZERO
	_clear_telegraphs(true)
	_set_heat(1.0)
	SfxPlayer.play_at("hatch_open", global_position, 0.0, 1.0, "boss_steam")
	if _vent_label != null:
		_vent_label.text = LABEL_PURGE
		_vent_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.32))
		_vent_label.visible = true
	emit_signal("purge_started")

func _purge_process(delta: float) -> void:
	_purge_t -= delta
	velocity = velocity.move_toward(Vector2.ZERO, 420.0 * delta)
	move_and_slide()
	global_position.x = clampf(global_position.x, HOVER_RANGE_X.x, HOVER_RANGE_X.y)
	if _purge_t > PURGE_DURATION:
		# 예고 · 글로우 1.0 + 라벨 · 아직 증기 없음.
		_set_heat(1.0)
		return
	var k: float = clampf(1.0 - _purge_t / PURGE_DURATION, 0.0, 1.0)
	if _purge_clouds.is_empty():
		_build_purge_nodes()
		# 첫 틱을 반 박자 늦춘다(0.3 · 0.9 · 1.5 · 도달 49 · 146 · 244). 방출 첫 프레임 틱은 구름 도달 0이라 기둥 밖
		# 플레이어에겐 빈 틱이었고, 그 뒤 0.6 · 1.2 두 틱만 남아 피격 무적 0.8~1.0과 겹치면 한 번도 안 맞았다(3회차).
		_purge_tick_t = PURGE_TICK * 0.5
	purge_cloud_reach_now = PURGE_CLOUD_REACH * k
	purge_column_len = _measure_column_len()
	for c in _purge_clouds:
		if is_instance_valid(c):
			(c as _PurgeCloud).reach = purge_cloud_reach_now
			(c as _PurgeCloud).queue_redraw()
	if _purge_column != null and is_instance_valid(_purge_column):
		(_purge_column as _PurgeColumn).length = purge_column_len
		(_purge_column as _PurgeColumn).k = k
		_purge_column.queue_redraw()
	_emit_vent_steam(delta)
	# 방출이 진행될수록 달아오름이 식는다.
	_set_heat(1.0 - 0.6 * k)
	_purge_tick_t -= delta
	if _purge_tick_t <= 0.0:
		_purge_tick_t = PURGE_TICK
		_purge_check_hit()
	if _purge_t <= 0.0:
		_end_purge()

func _build_purge_nodes() -> void:
	for side in [-1, 1]:
		var c := _PurgeCloud.new()
		c.side = side
		c.half_h = PURGE_CLOUD_HALF_H
		c.z_index = 4
		c.add_to_group("purge_cloud")
		add_child(c)
		_purge_clouds.append(c)
	var col := _PurgeColumn.new()
	col.half_w = PURGE_COLUMN_HALF_W
	col.z_index = 4
	col.add_to_group("purge_column")
	add_child(col)
	_purge_column = col

# 보스 아래 첫 발판/지면(layer 1)까지 · 레이캐스트는 _physics_process 안에서만 유효. 없으면 지면.
func _measure_column_len() -> float:
	var fallback: float = maxf(0.0, GROUND_Y_LAB - global_position.y)
	var space := get_world_2d().direct_space_state
	if space == null:
		return fallback
	# 보스는 layer 4 · mask 1 레이에 안 잡히므로 exclude 불필요.
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0.0, 26.0), global_position + Vector2(0.0, 1400.0), 1)
	var hit: Dictionary = space.intersect_ray(q)
	if hit.is_empty():
		return fallback
	var hp_y: float = (hit.get("position", global_position) as Vector2).y
	return clampf(hp_y - global_position.y, 0.0, fallback)

# 판정 = 그린 것 · 기둥(x±70 · 보스 y~y+len) + 구름(|dx| ≤ reach · y±40). 플레이어만 · 몸통 [발-44, 발].
func _purge_check_hit() -> void:
	var p: Node2D = _find_player()
	if p == null:
		return
	var dx: float = absf(p.global_position.x - global_position.x)
	var top: float = p.global_position.y - 44.0
	var bot: float = p.global_position.y
	var hit: bool = false
	if dx <= PURGE_COLUMN_HALF_W and bot >= global_position.y and top <= global_position.y + purge_column_len:
		hit = true
	elif dx <= purge_cloud_reach_now and bot >= global_position.y - PURGE_CLOUD_HALF_H and top <= global_position.y + PURGE_CLOUD_HALF_H:
		hit = true
	if hit and p.has_method("take_hit"):
		p.call("take_hit", PURGE_DAMAGE, true, "보스가 뿜은 김")
		SfxPlayer.play_at("spike_hit", p.global_position, -4.0, 1.0, "steam_hit")

func _end_purge() -> void:
	_purge_t = 0.0
	_heat = 0
	_purge_cd = PURGE_COOLDOWN
	purge_cloud_reach_now = 0.0
	_set_heat(0.0)
	_reset_label()
	_free_purge_nodes()
	emit_signal("purge_ended")

# 자폭/사망이 열 방출을 끊을 때 · 시그널 없이 노드만 정리.
func _abort_purge() -> void:
	if _purge_t <= 0.0 and _purge_clouds.is_empty():
		return
	_purge_t = 0.0
	_purge_pending = false
	purge_cloud_reach_now = 0.0
	_free_purge_nodes()
	_reset_label()

func _free_purge_nodes() -> void:
	for c in _purge_clouds:
		if is_instance_valid(c):
			(c as Node).queue_free()
	_purge_clouds.clear()
	if _purge_column != null and is_instance_valid(_purge_column):
		_purge_column.queue_free()
	_purge_column = null

# 자폭 중 보스 거동 · 급강하(가속 600) 뒤 바닥에서 플레이어 쪽으로 140px/s 기어 온다(연출 · 판정은 띠).
func _self_destruct_motion(delta: float) -> void:
	var landed: bool = global_position.y >= GROUND_Y_LAB - 30.0
	var p: Node2D = _find_player()
	if landed and p != null:
		var dx: float = p.global_position.x - global_position.x
		velocity.x = sign(dx) * SELF_DESTRUCT_CHASE_SPEED if absf(dx) > 12.0 else 0.0
		dir = int(sign(dx)) if abs(dx) > 1.0 else dir
	else:
		velocity.x = 0.0
	self_destruct_fall_v += SELF_DESTRUCT_FALL_ACCEL * delta
	velocity.y = self_destruct_fall_v
	move_and_slide()
	if global_position.y >= GROUND_Y_LAB - 30.0:
		global_position.y = GROUND_Y_LAB - 30.0
		self_destruct_fall_v = 0.0
	global_position.x = clampf(global_position.x, HOVER_RANGE_X.x - 120.0, HOVER_RANGE_X.y + 120.0)
	if visual != null:
		visual.position = Vector2(randf_range(-2.0, 2.0), randf_range(-2.0, 2.0))

# 파지직(spark) · 0.12초 간격으로 보스 주변에 작은 노란/주황 라인 spawn. 0.25초 fade-out 후 자동 정리.
func _emit_sparks(delta: float) -> void:
	spark_t -= delta
	if spark_t > 0.0:
		return
	spark_t = SPARK_INTERVAL * (2.2 if down == 2 else 1.0)      # 누운 몸은 드문드문 튄다. 불꽃의 빛이 이어지면 몸이 통째로 노랗게 보인다
	var n: int = 3
	for i in n:
		var ang: float = randf() * TAU
		var len: float = randf_range(14.0, 26.0)
		var jx: float = randf_range(-18.0, 18.0)
		var jy: float = randf_range(-12.0, 12.0)
		var from: Vector2 = global_position + Vector2(jx, jy) * 1.8
		var col: Color = Color(1.0, 0.86, 0.42) if (i % 2 == 0) else Color(1.0, 0.58, 0.22)
		Fx.electric_arc(get_parent(), from, from + Vector2.from_angle(ang) * len * 1.9, col)
		if i == 0:
			Fx.impact(get_parent(), from, Vector2.from_angle(ang), Fx.Mat.METAL)

func _current_speed() -> float:
	var base: float = SPEED_P1
	match phase:
		2: base = SPEED_P2
		3: base = SPEED_P3
	return base * _speed_mul

func _move(_delta: float) -> void:
	var p: Node2D = _find_player()
	# X · 전 페이즈 플레이어 x 추적(P1은 77px/s · 데크 2단 정지 사격에도 폭탄 쌍·불이 닿게 · §9.4).
	if p == null:
		velocity.x = 0.0
	else:
		var dx: float = p.global_position.x - global_position.x
		if abs(dx) < TRACK_BACKOFF_ZONE:
			# 너무 가까움 · 플레이어를 보며 dead zone(60)까지 물러난다(접촉이 아래 공격 3종을 가리지 않게).
			var away: float = -sign(dx) if absf(dx) > 0.5 else -float(dir)
			velocity.x = away * _current_speed()
			if absf(dx) > 0.5:
				dir = int(sign(dx))
		elif abs(dx) < TRACK_DEAD_ZONE:
			velocity.x = 0.0
		else:
			velocity.x = sign(dx) * _current_speed()
			dir = int(sign(dx))
	# Y · P1은 HOVER_Y 라인, P2+는 플레이어보다 TRACK_OFFSET_Y 위 밴드로.
	var hover_target: float = HOVER_Y
	if phase >= 2 and p != null:
		hover_target = clampf(p.global_position.y - TRACK_OFFSET_Y, HOVER_Y_MIN, HOVER_Y_MAX)
	var dy: float = hover_target - global_position.y
	velocity.y = clamp(dy * 4.0, -110.0, 110.0)
	move_and_slide()
	global_position.x = clampf(global_position.x, HOVER_RANGE_X.x, HOVER_RANGE_X.y)

# ─── 데크 스윕 · 2패스(예고 → 패스1 → 반환 재조준 + 미사일 → 패스2) ───

func _begin_sweep() -> void:
	var p: Node2D = _find_player()
	if p == null:
		_sweep_cd = 2.0
		return
	_sweep_state = 1
	_sweep_t = SWEEP_TELEGRAPH
	_sweep_y = _aim_y(p)
	var dx: float = p.global_position.x - global_position.x
	_sweep_dir = 1 if dx >= 0.0 else -1
	# 진행 중이던 미사일 텔레그래프 취소(날개 점멸이 스윕 예고와 겹치면 신호가 안 읽힌다) · 폭탄 예고/쌍은 살려 둔다
	# (점 표식은 날개와 별개 · 예고 중에도 폭탄은 떨어진다 · 돌진이 시작되면 _bomb_tick 보류 분기가 밀린 것으로 돌린다).
	_clear_telegraphs(true)
	_show_sweep_line(SWEEP_TELEGRAPH * 0.85)
	SfxPlayer.play_at("enemy_sniper_charge", global_position, -4.0, 1.0, "boss_windup")
	# 첫 예고 해설은 디렉터가 이 시그널로.
	emit_signal("sweep_telegraphed")

# 경로 표시선 · 스윕 고도를 가로지르는 붉은 라인(fade_in 동안 점점 선명).
func _show_sweep_line(fade_in: float) -> void:
	_free_sweep_line(0.0)
	var parent: Node = get_parent()
	if parent == null:
		return
	_sweep_line = Line2D.new()
	_sweep_line.points = PackedVector2Array([
		Vector2(HOVER_RANGE_X.x - 120.0, _sweep_y), Vector2(HOVER_RANGE_X.y + 120.0, _sweep_y)])
	_sweep_line.width = 4.0
	_sweep_line.default_color = Color(1.0, 0.42, 0.30, 0.0)
	_sweep_line.z_index = 5
	parent.add_child(_sweep_line)
	var lt: Tween = _sweep_line.create_tween()
	lt.tween_property(_sweep_line, "default_color:a", 0.85, maxf(0.05, fade_in))

func _free_sweep_line(fade: float) -> void:
	if _sweep_line != null and is_instance_valid(_sweep_line):
		if fade <= 0.0:
			_sweep_line.queue_free()
		else:
			var lt: Tween = _sweep_line.create_tween()
			lt.tween_property(_sweep_line, "default_color:a", 0.0, fade)
			lt.tween_callback(_sweep_line.queue_free)
	_sweep_line = null

func _sweep_process(delta: float) -> void:
	match _sweep_state:
		1:
			_telegraph_step(delta, true)
		2, 4, 8:
			_dash_step(delta)
		3:
			_turn_step(delta)
		5:
			_lunge_marker_step(delta)
		6:
			_lunge_dive_step(delta)
		7:
			_lunge_dwell_step(delta)

# 예고 0.8 · 조준 고도로 이동(allow_move · freeze 중 열 방출과 겹치면 제자리) · 날개 주황 점멸 · 끝나면 패스 1.
func _telegraph_step(delta: float, allow_move: bool) -> void:
	_sweep_t -= delta
	if allow_move:
		var dy: float = _sweep_y - global_position.y
		velocity = Vector2(velocity.x * 0.82, clampf(dy * 6.0, -460.0, 460.0))
	else:
		velocity = Vector2.ZERO
	move_and_slide()
	var pulse: float = 0.5 + 0.5 * sin(_sweep_t * 18.0)
	for w in [wing_l, wing_r]:
		if w != null:
			w.color = Color(1.0, 0.62, 0.20, pulse)
	if _sweep_t <= 0.0:
		_start_pass(1)

func _start_pass(idx: int) -> void:
	_sweep_state = 2 if idx == 1 else (4 if idx == 2 else 8)
	_trail_pass_id += 1
	_trail_last_x = global_position.x
	# 돌진 시작 시 경로선 페이드 · 인트로 "빨간 신호가 멎은 틈에 쏘십시오"와 정합.
	_free_sweep_line(SWEEP_LINE_FADE)
	SfxPlayer.play_at("boss_missile_launch", global_position, -2.0, 1.0, "boss_dash")
	emit_signal("sweep_pass_started", idx, _sweep_y)

# 관통 돌진 · 수평 고속 통과 + 김 꼬리. 무대 경계 도달로 패스 종료.
func _dash_step(delta: float) -> void:
	velocity = Vector2(float(_sweep_dir) * SWEEP_SPEED, clampf((_sweep_y - global_position.y) * 8.0, -260.0, 260.0))
	move_and_slide()
	dir = _sweep_dir
	if _sweep_state == 2:   # 김 꼬리는 첫 패스에만(2026-09-11 저녁) · 두 번째 패스·탈출 패스는 전연만
		_emit_trail()
	if (_sweep_dir > 0 and global_position.x >= HOVER_RANGE_X.y) \
			or (_sweep_dir < 0 and global_position.x <= HOVER_RANGE_X.x):
		var idx: int = 1 if _sweep_state == 2 else (2 if _sweep_state == 4 else 3)
		_end_pass(idx)

# 김 꼬리 · 보스가 지나간 x 구간을 64px 단위 띠로(부모에 deferred 추가 · 그룹 sweep_trail).
func _emit_trail() -> void:
	var parent: Node = get_parent()
	if parent == null:
		return
	while (global_position.x - _trail_last_x) * float(_sweep_dir) >= TRAIL_SEG_W:      # 거리만 보면 몸이 반대쪽으로 옮겨졌을 때 끝나지 않는다
		var x1: float = _trail_last_x + TRAIL_SEG_W * float(_sweep_dir)
		var seg := _SweepTrail.new()
		seg.band_y = global_position.y
		seg.half_h = TRAIL_HALF_H
		seg.life_t = TRAIL_LIFE
		seg.life_max = TRAIL_LIFE
		seg.damage = TRAIL_DAMAGE
		seg.x0 = _trail_last_x
		seg.x1 = x1
		seg.pass_id = _trail_pass_id
		seg.z_index = 3
		seg.add_to_group("sweep_trail")
		parent.add_child.call_deferred(seg)
		_trail_last_x = x1

func _end_pass(idx: int) -> void:
	emit_signal("sweep_pass_ended", idx, true)
	# 바닥 도달이 보류돼 있으면 여기서 처리(반환·패스 2 생략 · §9.5(b)).
	if _transition_pending != 0 or _sd_pending:
		_end_sweep()
		_resolve_pending()
		return
	if idx == 1:
		_begin_turn()
		return
	_end_sweep()
	if idx == 3:
		_lunge_cd = LUNGE_CYCLE
	# 보류된 열 방출은 다음 평시 프레임(_physics_process)에서 개시.

# 반환 · 벽에서 0.5s 정지 · 플레이어 마지막 착지 고도로 재조준(반환 0.5s 동안 매 프레임 갱신 · 패스 2 시작 값이 최종) ·
# 경로선 재표시 · 안쪽으로 미사일 2발(두 번째만 유도). 한 번 샘플하면 삼단 점프 정점(발 py-241)에 걸려 패스 2가
# HOVER_Y_MIN 400으로 빈 고도를 지나갔다(수정 1회차).
func _begin_turn() -> void:
	_sweep_state = 3
	_sweep_t = SWEEP_TURN
	_sweep_dir = -_sweep_dir
	dir = _sweep_dir
	velocity = Vector2.ZERO
	_retarget_sweep()
	_show_sweep_line(0.2)
	_turn_missiles_left = TURN_MISSILES
	_turn_missile_t = 0.0
	SfxPlayer.play_at("enemy_sniper_charge", global_position, -6.0, 1.0, "boss_windup")

# 재조준 · 마지막 착지 y 기준 · 경로선도 같이 옮긴다.
func _retarget_sweep() -> void:
	var p: Node2D = _find_player()
	if p == null:
		return
	var ny: float = _aim_y(p)
	if is_equal_approx(ny, _sweep_y):
		return
	_sweep_y = ny
	if _sweep_line != null and is_instance_valid(_sweep_line):
		_sweep_line.points = PackedVector2Array([
			Vector2(HOVER_RANGE_X.x - 120.0, _sweep_y), Vector2(HOVER_RANGE_X.y + 120.0, _sweep_y)])

func _turn_step(delta: float) -> void:
	_sweep_t -= delta
	velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
	move_and_slide()
	_retarget_sweep()
	var pulse: float = 0.5 + 0.5 * sin(_sweep_t * 18.0)
	for w in [wing_l, wing_r]:
		if w != null:
			w.color = Color(1.0, 0.62, 0.20, pulse)
	if _turn_missiles_left > 0:
		_turn_missile_t -= delta
		if _turn_missile_t <= 0.0:
			_turn_missile_t = TURN_MISSILE_GAP
			var second: bool = _turn_missiles_left < TURN_MISSILES
			SfxPlayer.play_at("boss_missile_launch", global_position, -3.0)
			_spawn_missile(global_position + Vector2(30.0 * float(_sweep_dir), -2.0), _sweep_dir, second)
			if not second:
				emit_signal("turn_missiles_fired")
			_turn_missiles_left -= 1
	if _sweep_t <= 0.0:
		_start_pass(2)

func _end_sweep() -> void:
	_sweep_state = 0
	_sweep_cd = SWEEP_INTERVAL_P3 if phase >= 3 else SWEEP_INTERVAL_P2
	velocity = Vector2.ZERO   # 돌진 잔여 속도가 다음 상태(열 방출·freeze)로 새지 않게
	for w in [wing_l, wing_r]:
		if w != null:
			w.color = Color(1.0, 0.20, 0.20, 0.0)   # 미사일 텔레그래프의 원래 빨강으로 복원
	_free_sweep_line(0.3)
	_free_lunge_marker()

# 열 방출/실속/자폭/페이즈 전환이 스윕·급습을 끊을 때 · 예고선 잔존·스테일 고도로의 재개를 막는다.
func _cancel_sweep() -> void:
	if _sweep_state == 0:
		return
	_end_sweep()

func _in_dash() -> bool:
	return _sweep_state in [2, 4, 6, 7, 8]

# ─── P4 급습 ───

func _begin_lunge() -> void:
	var p: Node2D = _find_player()
	if p == null:
		_lunge_cd = 1.0
		return
	_clear_telegraphs(true)   # 마커 0.7s 동안 폭탄 박자는 계속 · 돌입부터 보류
	_sweep_state = 5
	_sweep_t = LUNGE_MARKER
	_lunge_target = p.global_position
	_free_lunge_marker()
	var parent: Node = get_parent()
	# 요원이 뛰어오른 순간이면 바로 밑의 발판이나 지면을 찍는다. 발 자리를 그대로 쓰면 허공을 찍고 허공에서 먼지가 인다.
	var drop: float = Fx.ground_below(parent, _lunge_target, LUNGE_FLOOR)
	if drop <= LUNGE_FLOOR:
		_lunge_target.y += drop
	if parent != null:
		var m := _LungeMarker.new()
		m.boss_ref = self
		m.global_position = _lunge_target
		m.z_index = 4
		parent.add_child(m)
		_lunge_marker_node = m
	SfxPlayer.play_at("enemy_sniper_charge", global_position, -4.0, 1.0, "boss_windup")
	emit_signal("lunge_marker", _lunge_target)

func _lunge_marker_step(delta: float) -> void:
	_sweep_t -= delta
	velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
	move_and_slide()
	if _lunge_marker_node != null and is_instance_valid(_lunge_marker_node):
		(_lunge_marker_node as _LungeMarker).k = clampf(1.0 - _sweep_t / LUNGE_MARKER, 0.0, 1.0)
	if _sweep_t <= 0.0:
		_sweep_state = 6
		SfxPlayer.play_at("boss_missile_launch", global_position, -2.0, 1.0, "boss_dash")

func _lunge_dive_step(delta: float) -> void:
	var target: Vector2 = Vector2(_lunge_target.x, _lunge_target.y - 42.0)
	var to_t: Vector2 = target - global_position
	var step: float = LUNGE_SPEED * delta
	if to_t.length() <= step + 4.0:
		global_position = target
		velocity = Vector2.ZERO
		_lunge_slam()
		return
	velocity = to_t.normalized() * LUNGE_SPEED
	dir = 1 if to_t.x >= 0.0 else -1
	move_and_slide()

func _lunge_slam() -> void:
	var slam_pos: Vector2 = Vector2(_lunge_target.x, _lunge_target.y)
	SfxPlayer.play_at("bomb_explode", slam_pos, -3.0, 1.0, "boss_slam")
	var p: Node2D = _find_player()
	if p != null and p.global_position.distance_to(slam_pos) <= LUNGE_SLAM_R and p.has_method("take_hit"):
		p.call("take_hit", LUNGE_SLAM_DAMAGE, true, "보스의 내리찍기")
	Fx.shockwave(get_parent(), slam_pos, LUNGE_SLAM_R, Color(1.0, 0.40, 0.26))
	Fx.rubble(get_parent(), slam_pos, 1.25)
	Fx.impact(get_parent(), slam_pos + Vector2(0.0, -8.0), Vector2.UP, Fx.Mat.METAL, Color.WHITE, 2.0)
	_free_lunge_marker()
	emit_signal("lunge_slam", slam_pos)
	_sweep_state = 7
	_sweep_t = LUNGE_DWELL
	emit_signal("lunge_dwell_started")

# 체류 0.8 · 같은 높이 · 정지 · 피격 가능(5/5 자리). 보류된 자폭은 체류 끝에 진입(탈출 패스 생략).
func _lunge_dwell_step(delta: float) -> void:
	_sweep_t -= delta
	velocity = Vector2.ZERO
	move_and_slide()
	if _sweep_t > 0.0:
		return
	if _transition_pending != 0 or _sd_pending:
		_end_sweep()
		_resolve_pending()
		return
	# 탈출 패스 · 가까운 벽으로 640 · 김 꼬리 · 반환 없음.
	var center: float = (HOVER_RANGE_X.x + HOVER_RANGE_X.y) * 0.5
	_sweep_dir = -1 if global_position.x < center else 1
	_sweep_y = global_position.y
	_start_pass(3)

func _free_lunge_marker() -> void:
	if _lunge_marker_node != null and is_instance_valid(_lunge_marker_node):
		_lunge_marker_node.queue_free()
	_lunge_marker_node = null

# ─── 공격 ───

func _attacks(delta: float) -> void:
	_bomb_tick(delta, true)
	_missile_attack(delta)

# 폭탄 쌍 박자 · 모든 페이즈 공통(간격만 다름). 타이머(bomb_cd)는 보스가 살아 움직이는 모든 상태에서 흐르고, 투하는
# can_drop인 상태(평시 · 열 방출 · 스윕 예고 · 반환 · 급습 마커)에서만: 예고 0.5 → 첫 폭탄 → 0.45s 뒤 플레이어 쪽 +90에
# 두 번째. 보류 상태(돌진 패스 · freeze · 실속 · 급습 돌입/체류)에서 주기가 차면 _bomb_owed로 적어 두고, 진행 중이던 예고는
# 밀린 것으로 돌리고(점 소등) 첫 폭탄이 이미 떨어진 쌍의 둘째는 그 자리에서 바로 떨어뜨린다. 보류가 풀리는 첫 프레임에
# 밀린 1쌍을 예고 없이 즉시 투하(밀린 박자는 1쌍까지만 갚는다 · 쌍이 연달아 쏟아지지 않게).
func _bomb_tick(delta: float, can_drop: bool) -> void:
	if not can_drop:
		if bomb_telegraph_t > 0.0:
			bomb_telegraph_t = 0.0
			_bomb_owed = true
			if bomb_dot != null:
				bomb_dot.color.a = 0.0
		if _bomb_pair_t > 0.0:
			_bomb_pair_t = 0.0
			_drop_bomb(BOMB_PAIR_DX * float(_bomb_pair_dir))
			emit_signal("bomb_pair_dropped")
		bomb_cd -= delta
		if bomb_cd <= 0.0:
			_bomb_owed = true
		return
	if _bomb_pair_t > 0.0:
		_bomb_pair_t -= delta
		if _bomb_pair_t <= 0.0:
			_drop_bomb(BOMB_PAIR_DX * float(_bomb_pair_dir))
			emit_signal("bomb_pair_dropped")
	if bomb_telegraph_t > 0.0:
		bomb_telegraph_t -= delta
		bomb_dot.color.a = 0.6 + 0.4 * sin(bomb_telegraph_t * 18.0)   # 초당 2.9회. 광과민 한도(초당 3회) 아래
		if bomb_telegraph_t <= 0.0:
			_begin_bomb_pair()
		return
	bomb_cd -= delta
	if bomb_cd <= 0.0:
		if _bomb_owed:
			_begin_bomb_pair()   # 밀린 쌍 · 예고 생략
		else:
			bomb_telegraph_t = BOMB_TELEGRAPH
			pending_bomb_x = global_position.x

# 첫 폭탄 투하 + 둘째 예약 · 주기 재장전.
func _begin_bomb_pair() -> void:
	_bomb_owed = false
	_drop_bomb(0.0)
	_bomb_pair_t = BOMB_PAIR_GAP
	_bomb_pair_dir = _bomb_pair_side()
	if bomb_dot != null:
		bomb_dot.color.a = 0.0
	bomb_cd = _bomb_interval()

# 미사일 · P2/P3(P4 · 스토리 없음) · 두 볼리(첫 볼리 직진 · 0.45s 뒤 두 번째 유도).
func _missile_attack(delta: float) -> void:
	if phase >= 2 and not _fake_destruct_done and not story_simplified:
		if _missile_second_t > 0.0:
			_missile_second_t -= delta
			if _missile_second_t <= 0.0:
				_fire_missiles(true)
		if missile_telegraph_t > 0.0:
			missile_telegraph_t -= delta
			var pulse: float = 0.5 + 0.5 * sin(missile_telegraph_t * 18.0)
			wing_l.color.a = pulse
			wing_r.color.a = pulse
			if missile_telegraph_t <= 0.0:
				_fire_missiles(false)
				_missile_second_t = MISSILE_SECOND_VOLLEY
				wing_l.color.a = 0.0
				wing_r.color.a = 0.0
				missile_cd = (MISSILE_INTERVAL_P3 if phase == 3 else MISSILE_INTERVAL_P2)
		else:
			missile_cd -= delta
			if missile_cd <= 0.0:
				missile_telegraph_t = MISSILE_TELEGRAPH

# 두 번째 폭탄이 떨어지는 쪽 · 플레이어 쪽(추적 중이면 진행 방향과 같다). dead zone 안에서 멈춘 뒤엔 dir이
# 스테일이라 둘째가 플레이어 반대쪽 +90에 떨어져 빈 자리를 쳤다(2회차 실측 · 첫 폭탄 dx 36 · 둘째 dx 126).
# 플레이어 쪽이면 두 불 띠(각 ±75 · 중심 90 간격)가 플레이어를 가운데 둔 240px 띠가 돼 "서 있던 자리"를 확실히 덮는다.
func _bomb_pair_side() -> int:
	var p: Node2D = _find_player()
	if p == null:
		return dir
	var dx: float = p.global_position.x - global_position.x
	if absf(dx) < 4.0:
		return dir
	return 1 if dx > 0.0 else -1

func _bomb_interval() -> float:
	if _fake_destruct_done:
		return BOMB_INTERVAL_P4
	match phase:
		2: return BOMB_INTERVAL_P2
		3: return BOMB_INTERVAL_P3
	return BOMB_INTERVAL_P1

func _drop_bomb(dx: float) -> void:
	var parent: Node = get_parent()
	if parent == null or dead or not is_inside_tree():
		return
	SfxPlayer.play_at("bomb_throw", global_position)
	var bomb := Bomb.new()
	bomb.global_position = global_position + Vector2(dx, BOMB_SPAWN_DY)
	bomb.velocity = Vector2(0, 60.0)
	bomb.leaves_fire = true
	bomb.owner_kind = "boss"
	bomb.fire_cb = Callable(self, "_on_fire_patch")
	parent.add_child(bomb)

# Bomb이 발판/지면 착탄에서 FirePatch를 남긴 뒤 부른다(deferred) · 디렉터 첫 해설용 중계.
func _on_fire_patch(pos: Vector2) -> void:
	if dead:
		return
	emit_signal("fire_patch_ignited", pos)

func _fire_missiles(homing: bool) -> void:
	# 좌/우 두 발 · 수평 이동, 양방향으로 압박.
	SfxPlayer.play_at("boss_missile_launch", global_position)
	_spawn_missile(global_position + Vector2(-30.0, -2.0), -1, homing)
	_spawn_missile(global_position + Vector2(30.0, -2.0), 1, homing)

func _spawn_missile(pos: Vector2, side: int, homing: bool) -> void:
	var parent: Node = get_parent()
	if parent == null:
		return
	var m := Area2D.new()
	m.set_script(load("res://scripts/BossMissile.gd"))
	m.global_position = pos
	m.set("velocity", Vector2(MISSILE_SPEED * float(side), 0.0))
	m.set("homing", homing)
	parent.add_child(m)

func _check_touch_player() -> void:
	if touch_cd > 0.0:
		return
	var p: Node2D = _find_player()
	if p == null:
		return
	if _overlaps(p.global_position) and p.has_method("take_hit"):
		p.take_hit(TOUCH_DAMAGE, false, "보스와 부딪힘")
		touch_cd = TOUCH_COOLDOWN

# 발이 foot 에 있는 요원의 몸이 보이는 몸통이나 망치와 겹치는가
func _overlaps(foot: Vector2) -> bool:
	var hero := Rect2(foot - Vector2(HERO_BOX.x * 0.5, HERO_BOX.y), HERO_BOX)
	if hero.intersects(Rect2(global_position - TOUCH_BODY * 0.5, TOUCH_BODY)):
		return true
	var man := RectangleShape2D.new()
	man.size = HERO_BOX
	for c in _arms:
		if c.shape.collide(global_transform * c.transform, man, Transform2D(0.0, hero.get_center())):
			return true
	return false

# 망치의 판정을 그려진 자리로 옮긴다(HulkRig.arms). 새 몸이 없으면 몸통만 남는다. 시험판의 보스들은 제 규칙이 있어 부르지 않는다
var _arms: Array[CollisionShape2D] = []

func _sync_arms() -> void:
	var rig := visual as HulkRig
	if rig == null:
		return
	var boxes: Array[Array] = rig.arms()
	while _arms.size() < boxes.size():
		var c := CollisionShape2D.new()
		c.shape = RectangleShape2D.new()
		add_child(c)
		_arms.append(c)
	for i in boxes.size():
		_arms[i].transform = Transform2D(float(boxes[i][1]), boxes[i][0] as Vector2)
		(_arms[i].shape as RectangleShape2D).size = boxes[i][2]

# 맞지 않는 때에 맞은 총알은 튕겨 나간다
func _deflect(from_dir: int) -> void:
	var at: Vector2 = Fx.contact if Fx.contact.is_finite() else global_position
	Fx.impact(get_parent(), at, Vector2(-float(from_dir), -0.5).normalized(), Fx.Mat.SHIELD, Fx.SHIELD_STEEL)
	SfxPlayer.play_at("bullet_deflect_shield", at)

func _find_player() -> Node2D:
	for n in get_tree().get_nodes_in_group("player"):
		if n is Node2D:
			return n as Node2D
	return null

# ─── HP · 임계 · 몫 ───

# 플레이어 성장 스케일(2026-08-10) · 공격 계열 티어에 비례한 HP 가산. 임계는 비율(0.70/0.35)로 재계산.
# 자폭 버퍼(HP_SELF_DESTRUCT)는 절대값 유지 · 연출 보장 목적이라 스케일 불필요.
func apply_hp_bonus(bonus: int) -> void:
	if bonus <= 0 or story_simplified:
		return
	max_hp = HP_MAX + bonus
	hp = max_hp
	_recalc_thresholds()
	heat_cap = _calc_heat_cap()

func _recalc_thresholds() -> void:
	p2_threshold = int(round(float(max_hp) * HP_PHASE2_RATIO))
	p3_threshold = int(round(float(max_hp) * HP_PHASE3_RATIO))

# 페이즈 몫 바닥. 한 볼리가 페이즈를 관통하지 못한다(§9.5(a)).
func _phase_floor() -> int:
	if story_simplified:
		return HP_SELF_DESTRUCT_STORY
	match phase:
		1: return p2_threshold
		2: return p3_threshold
	return HP_SELF_DESTRUCT

func _phase_quota() -> int:
	if story_simplified:
		return maxi(1, max_hp - HP_SELF_DESTRUCT_STORY)
	if _fake_destruct_done:
		return maxi(1, int(ceil(float(max_hp) * REIGNITE_HP_RATIO)) - HP_SELF_DESTRUCT)
	match phase:
		1: return maxi(1, max_hp - p2_threshold)
		2: return maxi(1, p2_threshold - p3_threshold)
	return maxi(1, p3_threshold - HP_SELF_DESTRUCT)

func _calc_heat_cap() -> int:
	return maxi(4, int(ceil(float(_phase_quota()) * HEAT_CAP_RATIO)))

func take_damage(amount: int, _from_dir: int = 0) -> void:
	if dead:
		return
	# 페이즈 전환 동안은 무적 · 플레이어가 페이즈 연출을 인지할 시간 보장(형태 1).
	if phase_freeze_t > 0.0:
		_deflect(_from_dir)
		return
	# 자폭 카운트다운(+암전·재점화) 중에는 무적 · 잔탄에 즉사시키지 않고 자폭 시퀀스를 끝까지 보여준다
	# (사용자 보고 기원 · 형태 1 한도를 넘는 예외로 명시 · §9.7).
	if self_destruct_active:
		if _blackout_t <= 0.0:
			_deflect(_from_dir)
		return
	var before: int = hp
	hp = maxi(_phase_floor(), hp - amount)
	var applied: int = before - hp
	_flash_hit()
	SfxPlayer.play_at("boss_hurt", global_position)
	if not story_simplified and not _fake_destruct_done and stall_t <= 0.0:
		_heat += applied
		if _purge_t <= 0.0:
			_set_heat(_heat_ratio())
	# 몫 바닥 도달 → 전환/자폭 요청(돌진 중이면 보류 · 패스가 벽에 닿을 때).
	if hp <= _phase_floor():
		if story_simplified:
			_request_self_destruct()
		elif phase == 1:
			_request_transition(2)
		elif phase == 2:
			_request_transition(3)
		else:
			_request_self_destruct()
		return
	if hp <= 0:
		_die()
		return
	_try_begin_purge()

func _request_transition(new_phase: int) -> void:
	if _transition_pending != 0 or _sd_pending:
		return
	emit_signal("floor_reached", phase)
	if _in_dash():
		_transition_pending = new_phase
		return
	_transition_to(new_phase)

func _request_self_destruct() -> void:
	if _sd_pending or self_destruct_active:
		return
	emit_signal("floor_reached", phase)
	if _in_dash():
		_sd_pending = true
		return
	_arm_self_destruct()

func _resolve_pending() -> void:
	floor_hold_max = maxf(floor_hold_max, floor_hold_t)
	floor_hold_t = 0.0
	if _sd_pending:
		_sd_pending = false
		_transition_pending = 0
		_arm_self_destruct()
		return
	if _transition_pending != 0:
		var np: int = _transition_pending
		_transition_pending = 0
		_transition_to(np)

func _flash_hit() -> void:
	if visual == null:
		return
	visual.modulate = Color(1.4, 1.0, 1.0, 1.0)
	var tw := visual.create_tween()
	tw.tween_property(visual, "modulate", Color(1, 1, 1, 1), 0.18)

func _transition_to(new_phase: int) -> void:
	phase = new_phase
	phase_freeze_t = PHASE_FREEZE_DURATION
	_cancel_sweep()
	_end_down()
	# 진행 중인 열 방출은 끊지 않는다(freeze 동안 계속 · _physics_process freeze 분기). 보류분만 버린다.
	_heat = 0
	_purge_pending = false
	heat_cap = _calc_heat_cap()
	if _purge_t <= 0.0:
		_set_heat(0.0)
	_sweep_cd = SWEEP_FIRST_CD_P3 if new_phase >= 3 else SWEEP_FIRST_CD_P2
	# 앵커 스윕 · 예고를 freeze 마지막 0.8s에 겹쳐 돌린다(_physics_process freeze 분기 · 스토리 제외).
	_anchor_sweep_armed = not story_simplified and new_phase >= 2
	SfxPlayer.play_at("boss_phase_change", global_position)
	# 예고 중인 폭탄은 지우지 않고 즉시 투하(P1 몫 20은 17픽 0.6s면 바닥이라 예고 0.5s를 못 채운다 · §9.0).
	# take_damage(물리 콜백) 경로라 스폰은 deferred.
	# 보류 중 밀린 쌍(_bomb_owed · 돌진 중 바닥 도달 → 벽에서 전환)도 같은 규칙으로 즉시. 투하했으면 새 페이즈 주기로 재장전
	# (재장전 없이 두면 cd ≤ 0인 채 freeze에 들어가 다시 밀린 쌍이 되고, 풀리는 순간 쌍이 겹쳐 떨어진다).
	if bomb_telegraph_t > 0.0 or _bomb_owed:
		call_deferred("_drop_bomb", 0.0)
		call_deferred("_drop_bomb", BOMB_PAIR_DX * float(_bomb_pair_side()))
		call_deferred("emit_signal", "bomb_pair_dropped")
		bomb_cd = _bomb_interval()
	elif _bomb_pair_t > 0.0:
		call_deferred("_drop_bomb", BOMB_PAIR_DX * float(_bomb_pair_dir))
		call_deferred("emit_signal", "bomb_pair_dropped")
	_clear_telegraphs()
	# deferred · take_damage(물리 콜백) 경로에서 동기 스폰하면 "flushing queries" 에러로
	# 콜리전 설정이 거부된다(2026-08-20 실플레이 로그 실측, known_issues).
	call_deferred("_summon_minions", new_phase)
	# P3 불안정 구간 · 낙하 잔해 2존(final_boss_rework §6-3 · 첫 낙하 3.1s · 스윕 패스 1 도중).
	if new_phase == 3:
		call_deferred("_spawn_debris_zones")
	emit_signal("phase_changed", new_phase)

func _spawn_debris_zones() -> void:
	if dead or story_simplified or not _debris_nodes.is_empty():
		return
	var parent: Node = get_parent()
	if parent == null:
		return
	var plats: Array = _debris_platforms()
	for cfg0 in [{"x_min": 350.0, "x_max": 900.0, "interval": 7.0},
			{"x_min": 1300.0, "x_max": 1850.0, "interval": 8.0, "phase": 0.5}]:
		var fd := FallingDebris.new()
		parent.add_child(fd)
		fd.setup(cfg0, GROUND_Y_LAB, plats)
		_debris_nodes.append(fd)

# 잔해 착지면 후보 · 맵 platforms → [{x_min, x_max, y}] (StageGimmicks._debris_mark_platforms와 같은 형식). 관통 폐지
# (2026-08-23 · 표시 = 판정)를 보스 잔해(P3 2존 · 자폭 낙석)에도 적용 · 없이 부르면 덩이가 데크를 뚫고 내려갔다.
func _debris_platforms() -> Array:
	var parent: Node = get_parent()
	if parent != null and parent.has_method("_debris_mark_platforms"):
		var from_stage: Array = parent.call("_debris_mark_platforms")
		return from_stage
	var out: Array = []
	var layout: Dictionary = MapData.get_layout("route_lab")
	for p_entry in layout.get("platforms", []):
		var pd: Dictionary = p_entry
		var pp: Vector2 = pd.get("pos", Vector2.ZERO)
		var pw: float = float(pd.get("w", 0.0))
		out.append({"x_min": pp.x - pw * 0.5, "x_max": pp.x + pw * 0.5, "y": pp.y})
	return out

# 페이즈 재시작(final_boss_rework §9.4 · 2026-09-04) · 사망 후 도달했던 페이즈부터. HP를 그 페이즈의
# 진입 임계로 복원하고 전환 연출(freeze·플래시·자막) 없이 상태만 맞춘다. 디렉터가 apply_hp_bonus 뒤에 호출.
# 4 = 재점화 구간(위장 자폭 소진 · hp 30% · 배속 1.15 · 잔해 2존 · 소환 없음).
func restore_phase(target: int) -> void:
	if story_simplified or dead or target < 2:
		return
	target = mini(target, 4)
	if target >= 4:
		phase = 3
		_fake_destruct_done = true
		_speed_mul = REIGNITE_SPEED_MUL
		hp = int(ceil(float(max_hp) * REIGNITE_HP_RATIO))
		_lunge_cd = 1.5
	else:
		phase = target
		hp = p3_threshold if target >= 3 else p2_threshold
		call_deferred("_summon_minions", target)
		_sweep_cd = SWEEP_FIRST_CD_P3 if target >= 3 else SWEEP_FIRST_CD_P2
	hp = maxi(hp, HP_SELF_DESTRUCT + 1)   # 자폭 임계 위(복원 직후 즉시 자폭 방지)
	heat_cap = _calc_heat_cap()
	# 폭탄 박자는 전환 뒤와 같은 상태로 · 첫 쌍은 그 페이즈 주기 뒤. 초기값 0(첫 프레임 예고)은 P1 전용(17픽 0.6s 안에
	# P1 쌍 1회 보장 · §9.4)이라 재시작 페이즈에 그대로 두면 스폰 x(1100) 바로 아래 상층 발판에 첫 프레임부터 쌍이
	# 떨어진다(SentinelAudit 자폭 시나리오 iii_upper · 핀 봇 발밑 불이 자폭 판정 창까지 남아 dmg 2). 앵커 스윕(cd 0)이
	# 재시작의 첫 행동이고 폭탄은 그 뒤 박자로 이어진다.
	bomb_cd = _bomb_interval()
	bomb_telegraph_t = 0.0
	_bomb_owed = false
	if target >= 3:
		call_deferred("_spawn_debris_zones")

# 열 방출 증기 · 몸체 좌우로 증기 사각이 흩어진다(주황 섞인 흰색 · 실속 스파크와 구분 · 피격 플래시(modulate)와
# 겹치지 않게 따로 그린다. known_issues 의 틴트 충돌 규칙).
func _emit_vent_steam(delta: float) -> void:
	spark_t -= delta
	if spark_t > 0.0:
		return
	spark_t = 0.10
	for i in 2:
		var sz: float = randf_range(6.0, 14.0)
		var at := Vector2(randf_range(-46.0, 46.0), randf_range(-16.0, 16.0))
		var drift: float = randf_range(-40.0, 40.0)
		Fx.steam_puff(get_parent(), global_position + at, Vector2(drift, 70.0).normalized(), 0.55 + sz * 0.045, Color(1.0, 0.80, 0.64, 0.8))

# ─── 소환 ───

# 페이즈 전환 시 잔당 2마리 spawn · P2 = drone 2(보스 ±760 · 호버 라인) · P3 = patrol 2(데크 1단 렉 윗면 · hunt).
func _summon_minions(new_phase: int) -> void:
	if dead:
		return
	# 0=patrol, 2=drone (StageWaves._spawn_enemy의 kind와 일치)
	var kind: int = 2 if new_phase == 2 else 0
	var hp_for: int = SUMMON_DRONE_HP if kind == 2 else SUMMON_PATROL_HP
	var positions: Array = []
	if kind == 2:
		# X는 ARENA(2200) 안쪽으로 클램프 · 보스 기준 ±760이 벽 밖으로 나가 구석에 끼던 사고(2026-08-14).
		positions = [
			Vector2(clampf(global_position.x - SUMMON_OFFSET_X, 160.0, 2040.0), HOVER_Y),
			Vector2(clampf(global_position.x + SUMMON_OFFSET_X, 160.0, 2040.0), HOVER_Y),
		]
	else:
		# 순찰 = 스윕 대피처(데크 1단) 점거(§9.10).
		positions = PATROL_SPAWN_POINTS.duplicate()
	for pos in positions:
		var m: CharacterBody2D = _spawn_minion(kind, pos, hp_for)
		if m != null:
			summoned_minions.append(m)

func _spawn_minion(kind: int, pos: Vector2, hp_value: int) -> CharacterBody2D:
	var parent: Node = get_parent()
	if parent == null:
		return null
	var e := CharacterBody2D.new()
	e.set_script(load("res://scripts/Enemy.gd"))
	e.collision_layer = 4
	e.collision_mask = 1
	e.set("enemy_type", kind)
	e.set("hp", hp_value)
	# patrol 소환수는 사냥 모드 · 감지 범위 밖 스폰이 제자리 순찰로 "끼어 있다"로 읽히는 것 방지.
	if kind == 0:
		e.set("hunt", true)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	if kind == 2:
		shape.size = Vector2(42.0, 32.0)  # 일반 drone과 동일 (시각 1.3배는 DroneBehavior.gd)
		col.position = Vector2(0, 0)
	else:
		shape.size = Vector2(28.0, 40.0)
		col.position = Vector2(0, -20.0)
	col.shape = shape
	e.add_child(col)
	parent.add_child(e)
	e.global_position = pos
	e.reset_physics_interpolation()
	return e

# ─── 자폭 ───

func _arm_self_destruct() -> void:
	if self_destruct_active or dead:
		return
	self_destruct_active = true
	self_destruct_t = 0.0
	self_destruct_fall_v = 0.0
	_transition_pending = 0
	_sd_pending = false
	_anchor_sweep_armed = false
	_cancel_sweep()
	_abort_purge()
	_end_down()                # 자폭 뒤(재점화 포함)에 누운 자세가 되살아나지 않게
	_clear_telegraphs()
	_reset_label()
	SfxPlayer.play_at("boss_self_destruct_alarm", global_position)
	_make_sd_band()
	emit_signal("self_destruct_started")

# 붉은 띠 · 보스가 부모(Stage)에 추가하는 월드 ColorRect(x 0~2200 · y 900~1220) · 알파 0.10↔0.22 0.8s 주기 ·
# 윗 경계선 1줄(표시 = 판정 · "중층도 맞는다" 오해 방지). 그룹 sd_band.
func _make_sd_band() -> void:
	_free_sd_band(0.0)
	var parent: Node = get_parent()
	if parent == null:
		return
	var band := ColorRect.new()
	band.color = Color(0.95, 0.18, 0.18, 0.10)
	band.position = Vector2(0.0, SD_BAND_Y)
	band.size = Vector2(SD_BAND_X_MAX, GROUND_Y_LAB - SD_BAND_Y)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.z_index = 1
	band.add_to_group("sd_band")
	parent.add_child(band)
	var tw: Tween = band.create_tween()
	tw.set_loops()
	tw.tween_property(band, "color:a", 0.22, 0.4)
	tw.tween_property(band, "color:a", 0.10, 0.4)
	_sd_band = band
	var lit := _SdBand.new()
	lit.w = SD_BAND_X_MAX
	lit.h = GROUND_Y_LAB - SD_BAND_Y
	lit.z_index = 4
	band.add_child(lit)

func _free_sd_band(fade: float) -> void:
	if _sd_band != null and is_instance_valid(_sd_band):
		if fade <= 0.0:
			_sd_band.queue_free()
		else:
			var tw: Tween = _sd_band.create_tween()
			tw.tween_property(_sd_band, "modulate:a", 0.0, fade)
			tw.tween_callback(_sd_band.queue_free)
	_sd_band = null

# 자폭 띠의 빛. 위 경계선이 곧 판정선이므로 가장 밝고, 그 아래로 붉은 빛이 스러진다. 빗금 띠와 불티는 이어서 흐르므로 점멸이 없다.
class _SdBand extends Node2D:
	var w: float = 2200.0
	var h: float = 320.0
	var _t: float = 0.0

	func _ready() -> void:
		material = Fx.material()

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var red := Color(1.0, 0.24, 0.18)
		var hot := Color(red.r, red.g, red.b, 0.20)
		var low := Color(red.r, red.g, red.b, 0.015)
		var pts := PackedVector2Array([Vector2.ZERO, Vector2(w, 0.0), Vector2(w, 96.0), Vector2(0.0, 96.0), Vector2(w, h), Vector2(0.0, h)])
		var cols := PackedColorArray([hot, hot, low, low, Color(red.r, red.g, red.b, 0.07), Color(red.r, red.g, red.b, 0.07)])
		var idx := PackedInt32Array([0, 1, 2, 0, 2, 3, 3, 2, 4, 3, 4, 5])
		# 경계선 밑을 흐르는 빗금
		var tape := Color(1.0, 0.46, 0.24, 0.50)
		var x: float = fposmod(_t * 26.0, 44.0) - 44.0
		while x < w:
			var o: int = pts.size()
			pts.append_array(PackedVector2Array([Vector2(x + 12.0, 5.0), Vector2(x + 32.0, 5.0), Vector2(x + 20.0, 17.0), Vector2(x, 17.0)]))
			cols.append_array(PackedColorArray([tape, tape, tape, tape]))
			idx.append_array(PackedInt32Array([o, o + 1, o + 2, o, o + 2, o + 3]))
			x += 44.0
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols)
		Fx.thread(self, Vector2.ZERO, Vector2(w, 0.0), 15.0, Color(1.0, 0.36, 0.26, 0.95), 3.0)
		# 바닥에서 올라오는 불티
		for i in 40:
			var a: float = fposmod(sin(float(i) * 12.9898) * 43758.5453, 1.0)
			var f: float = fposmod(_t * (0.16 + 0.14 * a) + a * 7.0, 1.0)
			var at := Vector2((float(i) + 0.5) * w / 40.0 + 22.0 * sin(f * 5.0 + a * 6.0), h * (1.0 - f))
			Fx.shape(self, FxRecipes.K_CORE, at, Vector2.ONE * (1.5 + 1.6 * a), Color(1.0, 0.50, 0.26, 0.9 * sin(f * PI)))

func _detonate() -> void:
	var pos: Vector2 = global_position
	var is_final: bool = _fake_destruct_done or story_simplified
	# 피해 = 붉은 띠 안 전부 3 · 거리 무관 · 위로 두 층이 유일한 답.
	for n in get_tree().get_nodes_in_group("player"):
		if not (n is Node2D):
			continue
		var p := n as Node2D
		if p.global_position.y >= SD_BAND_Y and p.has_method("take_hit"):
			p.take_hit(SD_BAND_DAMAGE, false, "보스의 자폭")
	# 띠 안 소환수도 정리(env_killed · XP 없음) · P4 무대를 비운다. 일반 Enemy만(enemy_type 게이트 · bool(null) 금지).
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or not (e is Node2D):
			continue
		var en := e as Node2D
		if en.get("enemy_type") == null or en.get("dead"):
			continue
		if en.global_position.y >= SD_BAND_Y and en.has_method("take_damage"):
			en.set("env_killed", true)
			en.call("take_damage", SD_BAND_DAMAGE, 0)
			if is_instance_valid(en) and not en.get("dead"):
				en.set("env_killed", false)
	# 연출: 연쇄 폭발과 충격파, 불꼬리를 끄는 파편 열 개, 띠 0.4초 페이드. 플래시와 흔들림과 소리는 디렉터가 맡는다(detonated).
	Fx.chain_blast(get_parent(), pos, 320.0)
	var parent: Node = get_parent()
	if parent != null:
		for i in 10:
			var sh := _Shard.new()
			sh.global_position = pos + Vector2(randf_range(-20.0, 20.0), -20.0)
			sh.vel = Vector2(randf_range(-520.0, 520.0), randf_range(-900.0, -420.0))
			sh.col = Color(1.0, 0.6, 0.3) if i % 2 == 0 else Color(1.0, 0.85, 0.45)
			sh.z_index = 8
			parent.add_child(sh)
	_free_sd_band(0.4)
	emit_signal("detonated", pos, is_final)
	# 두 번째 박자 · 0.3s 뒤 상층 7곳 중 4곳 1회성 낙석(스토리 제외).
	if not story_simplified:
		get_tree().create_timer(SD_DEBRIS_DELAY, false).timeout.connect(_spawn_sd_debris)
	if is_final:
		_die()
		return
	_begin_blackout()

func _spawn_sd_debris() -> void:
	var parent: Node = get_parent()
	if parent == null or not is_inside_tree():
		return
	var spots: Array = SD_DEBRIS_SPOTS.duplicate()
	spots.shuffle()
	var plats: Array = _debris_platforms()
	for i in mini(SD_DEBRIS_COUNT, spots.size()):
		var sp: Vector2 = spots[i]
		var fd := FallingDebris.new()
		parent.add_child(fd)
		fd.trigger_once(sp.x, sp.y, plats)

# 위장 폭발 직후 암전 1.0s · 글로우 소등 · HP바 0 기만 · 정지 · 무적(self_destruct_active 유지).
func _begin_blackout() -> void:
	_blackout_t = BLACKOUT_DURATION
	hp_display_zero = true
	velocity = Vector2.ZERO
	_set_heat(0.0)
	if visual != null:
		visual.position = Vector2.ZERO
		var tw := visual.create_tween()
		tw.tween_property(visual, "modulate:a", 0.18, 0.25)

func _blackout_process(delta: float) -> void:
	if _blackout_t > 0.0:
		_blackout_t -= delta
		velocity = Vector2.ZERO
		if _blackout_t <= 0.0:
			_start_reignite()
		return
	_reignite_t -= delta
	var k: float = clampf(1.0 - _reignite_t / REIGNITE_RAMP, 0.0, 1.0)
	hp = maxi(1, int(ceil(float(_reignite_target_hp) * k)))
	_set_heat(k * 0.6)
	if visual != null:
		visual.modulate.a = 0.18 + 0.82 * k
	velocity = Vector2(0.0, -90.0)
	move_and_slide()
	if _reignite_t <= 0.0:
		_finish_reignite()

# 재점화 0.6s 시작 · HP바 램프 · SFX · disarmed emit(디렉터가 자막 + boss_phase_reached 4 기록).
func _start_reignite() -> void:
	_reignite_t = REIGNITE_RAMP
	_reignite_target_hp = int(ceil(float(max_hp) * REIGNITE_HP_RATIO))
	hp_display_zero = false
	hp = 1
	_fake_destruct_done = true
	phase = 3
	_speed_mul = REIGNITE_SPEED_MUL
	_heat = 0
	heat_cap = _calc_heat_cap()
	SfxPlayer.play_at("boss_self_destruct_disarm", global_position)
	emit_signal("self_destruct_disarmed")

# 재점화 완료 · 무적 해제 · 즉시 P4 첫 급습(노출을 행동으로 보장).
func _finish_reignite() -> void:
	_reignite_t = 0.0
	hp = _reignite_target_hp
	self_destruct_active = false
	self_destruct_t = 0.0
	self_destruct_fall_v = 0.0
	_set_heat(0.0)
	if visual != null:
		visual.modulate.a = 1.0
	_lunge_cd = 0.0
	_begin_lunge()

# 처치는 카운트다운 종료 → _detonate(진짜) → _die로만 일어난다(자폭 중 무적 · 잔탄 즉사 방지).
func _die() -> void:
	if dead:
		return
	dead = true
	SfxPlayer.play_at("boss_death", global_position)
	# 보스가 죽으면 소환된 잔당도 함께 정리 · ARENA에 잔존 적이 남아 클리어 흐름이 어색해지는 것 방지.
	for m in summoned_minions:
		if is_instance_valid(m):
			m.queue_free()
	summoned_minions.clear()
	for fd in _debris_nodes:
		if is_instance_valid(fd):
			(fd as Node).queue_free()
	_debris_nodes.clear()
	_free_sweep_line(0.0)
	_free_lunge_marker()
	_free_purge_nodes()
	_free_sd_band(0.4)
	emit_signal("self_destruct_disarmed")
	emit_signal("killed", global_position)
	# 시각적 사라짐
	var tw := visual.create_tween() if visual != null else null
	if tw != null:
		tw.tween_property(visual, "modulate:a", 0.0, 0.4)
		tw.tween_callback(queue_free)
	else:
		queue_free()
