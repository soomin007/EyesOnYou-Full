# 성장 시스템 설계 · 확정안 + 구현 계획

> 이전 `PROPOSAL_growth_system.md` (초안 제안) + `REPLY_growth_system_v2.md` (사용자 결정) 통합본.
> **설계 의도(라인 구성·상성·역할 분리)의 단일 소스**는 계속 이 문서다.
>
> ⚠️ 다만 **수치는 코드가 진실이다**(2026-08-14 확인). 문서 작성 이후 XP 곡선이 세 차례 상향됐고
> (`xp_to_next` = 8 + 레벨×2), 런 길이도 7스테이지 → **15스테이지**로 늘었다. 아래 "7스테이지 ×
> 평균 1.5레벨업" 같은 페이싱 계산과 체크리스트는 데모 시점 기준이므로 그대로 읽지 말 것.
> 실제 티어 정의는 `scripts/SkillTreeData.gd::LINES`(8라인 × 3티어)가 단일 진실.

---

## 1. 결정 요약 (사용자 확정)

| 결정 | 값 |
|---|---|
| 시스템 형태 | **A안 · 티어형 스킬 트리** |
| 스테이지 수 | **5 → 7** |
| 맵 수 | **6 → 11** |
| `XP_PER_LEVEL` | **5 → 8** |
| trust/aggression 임계값 | **3 → 4** |
| 계열 분류 | **전투 / 이동 / 생존** 3계열 × 3티어 |
| trust/aggression 결합 강도 | **약 · VEIL 추천 표시만** (잠금 없음) |
| 튜토리얼 처리 | **튜토리얼 픽은 항상 T1**, 풀도 T1만 |
| `GameState.skills` 자료형 | `Array[String]` → `Dictionary[String, int]` (id → tier) |
| 본 적의 목록(`seen_enemies`) | 별개 유지 |

**목표**: 7스테이지 × 평균 1.5레벨업 ≈ 10~11레벨업/런. T3 한 계열 특화는 가능, 전체 풀 소진은 불가.

---

## 2. 스킬 트리

### 전투 계열
```
T1 속사              (연사 +20%, 사격 중 감속 완화)
T2 관통              (적 한 명을 뚫고 바로 뒤의 적까지)
T3 사격 강화         (피해 1에서 2로)

T1 세 갈래 사격       (3발 부채꼴, 한 적에게는 한 발만)
T2 다섯 갈래 사격     (5발, 한 적에게는 한 발만)
T3 사거리 연장        (5발이 45% 더 멀리)

T1 폭발물            (주위 적 광역 처치, 3.5s 쿨다운)
T2 폭발물+           (반경 +30%, 쿨다운 3.0s)
T3 이중 충전          (2회 충전)
```
> **폭발물 너프 (2026-06)**: `EXPLOSION_DAMAGE` 3→2, T1 쿨다운 3.0→3.5s, T2/T3 쿨다운 2.5→3.0s.
> 방패병(HP3)을 한 방에 못 죽이게 해 "모든 적 올킬 만능"을 깬다. 단 **방패 무시 광역은 유지** ·
> 정면 못 뚫는 방패병에 여전히 유효(2뎀×2 타격), patrol/sniper/drone/bomber는 한 방 유지.
> → **방패병·군집 상성은 보존, 올킬 만능만 제거**. (코드: `Player.gd` `EXPLOSION_DAMAGE`/`SKILL_COOLDOWN`/`get_skill_cd_max`.)

### 이동 계열
```
T1 공중 활강          (낙하 시 자동으로 천천히 떨어짐 · 패시브)
T2 삼단 점프          (공중 점프 1회 추가 · 최대 3단; 2026-06-13 T1에서 분리)
T3 유도 사격          (공중 사격 중 중앙탄 1발만 15도까지 휨; 피해 +1 은 2026-12-29 에 뺌)

T1 대시 강화         (쿨다운 -20%)
T2 대시 거리+        (+30%)
T3 대시 후 0.3s 무적
```
> **글라이드 라인 재설계 (2026-06)**: 기존 T1 글라이드/T2 글라이드+/T3 공중사격 패널티 제거(no-op)는
> "T3까지 가야 빛나는 왕귀 구조"가 문제였다. T1부터 회피 기동(좌우 가속·제어)으로 즉시 쓸모 있게 하고,
> T2/T3는 활강 중 사격에 유도를 얹어 **공중 제압 라인(저격수·드론 상성)**으로 재정의.
> (2026-06-15) T3 '관통·추적' → '유도' 전담으로 정리: 관통 키워드가 사격강화 T3와 겹쳐 헷갈렸다.
> 활강 T3는 유도(homing), 사격강화 T3는 관통으로 분리 → 둘 다 보유 시 활강 중 관통+유도 시너지.
> 활강 발동 조건: 공중에서 낙하 중(`velocity.y > 0`) 점프 키 홀드. T2/T3 사격 효과도 이 조건 하에서만.

### 생존 계열
```
T1 HP +1
T2 HP +2 + 피격 후 1s 무적
T3 피격 시 짧은 슬로모

T1 비상 부활          (1회 부활)
T2 부활 회복+         (회복량 1→2)
T3 부활 재충전        (30s 후 재무장)
```

### 진행 규칙
- 단계는 막이 열어 준다. T1은 막 1부터, T2는 막 2부터, T3는 막 4부터 후보에 나온다(`SkillTreeData.OPEN_ACT`).
- 같은 라인의 T2는 해당 T1 보유 시에만 후보 등장.
- 같은 라인의 T3는 해당 T2 보유 시에만 후보 등장.
- 열린 단계만으로 세 장을 채우지 못하면 닫힌 단계를 앞당겨 채운다. 구슬을 남김없이 모은 사람이 막 3의 끝에서만 만난다.
- `roll_choices` 결과는 픽 가능한 후보 ≥ 픽 수면 후보 셔플 후 N개, 부족하면 가능한 만큼만 (기존 `min(count, available.size())` 패턴 유지).

### 강해지는 속도를 다시 정한 이유 (2026년 12월 29일)

사용자가 "공격력 업그레이드, 관통, 유도가 너무 오버파워이고, 플레이타임이 30분도 안 되는데 10분이면 이미 다 썰고 다닌다"고 했다.
할로우 나이트는 30시간 가운데 20시간은 되어야 대못이 끝까지 자란다는 말도 함께 했다. 재 보니 이유가 네 가지였다.

첫째, 첫 카드인 "사격 강화"가 피해를 1에서 2로 올렸다. 보통 경비의 체력은 다섯 막 내내 2라서, 카드 한 장으로 엔딩까지 모든 경비가 한 발이 되었다.
둘째, 부채꼴 총알이 코앞에서는 한 몸에 다 박혀서 두 번째 카드가 피해를 다시 세 배로 올렸다. 셋째, 관통은 뚫는 수에 끝이 없고 유도는 겨누지 않아도 맞았다.
넷째, 단계를 늦추는 것이 아무것도 없었다. 12월 28일에 경비를 떼로 늘리면서 경험치도 함께 늘어, 공격 카드만 고르면 막 2의 첫 방에서 관통까지 다 익혔다.

다른 게임은 이렇게 한다. 할로우 나이트의 대못은 5, 9, 13, 17, 21로 네 번 자라고, 뒤의 단계에 드는 광석은 정해진 곳에서만 나와 앞당길 수 없다.
실크송은 한 번에 나간 여러 타가 같은 적에게 겹치면 뒤의 것일수록 약해진다. 데드 셀즈는 적의 체력을 지역의 단계에 맞추고,
슬레이 더 스파이어는 적의 체력을 조금씩 올린다. 우리는 적의 체력을 올리면 떼로 나오는 경비를 쓸어 담는 맛이 사라지므로 앞의 두 방법을 골랐다.

그래서 피해를 올리는 카드를 줄의 끝으로 옮겨 막 4부터 나오게 했다. 한 번에 나간 총알은 한 몸에 하나만 맞고, 관통은 한 명만 뚫고, 유도는 15도까지만 휜다.
경험치 곡선과 적의 체력은 그대로다. 공격 카드부터 고른 판을 막마다 네댓 방씩 봇으로 재니, 멀리서 쏘기만 하는 봇이 방마다 맞는 횟수가
막 3에서 4.0대에서 6.5대로, 막 5에서 3.0대에서 7.0대로 늘었다. 막 1과 2는 크게 다르지 않다.
어두운 방은 바꾸지 않았다. 사격 줄의 첫 단계를 익히면 마주 본 경비가 두 발에 쓰러지는 것도 그대로다(`NightSkills.bite`).
중간 보스와 최종 보스의 체력은 요원의 화력을 따라가므로(`GameState.offense_factor`) 싸움의 길이가 전과 비슷하도록 함께 맞췄다.

시험용 주소(`?tex=`)로 연 방은 어느 막이든 스킬을 열두 개씩 쥐고 시작했다. 첫 방에서도 막 3의 힘이었던 것이라, 막에 맞는 수로 줄였다(`TexSample.PICKS`).

참고한 글: cbr.com/hollow-knight-nail-upgrade, pockettactics.com/hollow-knight/pale-ore, hollowknight.wiki 의 Damage Values and Enemy Health (Silksong),
deadcells.wiki.gg/wiki/Enemies, escapistmagazine.com/roguelites-items-power-scale-game-development-vampire-survivors

---

## 3. 맵 · 11개 확정

| ID | 이름 | 위치 | ACT | risk | reward | 특징 |
|----|------|------|-----|------|--------|------|
| back_alley | 외곽 진입로 | 시설 외벽 접근 | 1 | 1 | 1 | 기본 루트. 경비 적음 |
| rooftops | 외벽 옥상 | 시설 외부 상단 | 1 | 2 | 2 | 저격 노출. 기동성 요구 |
| sewers | 지하 인입로 | 외부→내부 하수도 | 1 | 2 | 3 | 함정 많음. 보상 큼 |
| subway | 폐쇄 지하철 | 지하 연결로 | 1~2 | 2 | 2 | 좁고 어두움. 근접전 |
| cooling | 냉각 시설 | 내부 기계실 | 2 | 2 | 3 | 드론 첫 등장. 수직 구조 |
| watchtower | 감시탑 | 내부 중층 | 2 | 3 | 3 | 저격수 밀집. 원거리 유리 |
| **ward** | **격리 병동** | **내부 중층** | **2** | **2** | **3** | **좁은 복도. 은폐 유리. ??? 맵 복선¹** |
| datacenter | 데이터 센터 | 핵심부 인접 | 2~3 | 3 | 3 | 드론+저격 혼합. 고난도 |
| escape | 비상 탈출로 | 핵심부 우회 | 3 | 1 | 2 | ACT 3 유일 저위험 루트 |
| lab | 핵심부 | 서버실 직전 | 3 | 3 | 3 | 최고 난도 |
| hidden | ??? | 격리 서버실 | 3 | ? | ? | 특수. 전투 없음. unique |

> ¹ **격리 병동 노출 보장**: VEIL이 통과 중 짧게 멈추고 "...이 구역은 오래됐어요." → ??? 맵 복선. 이 흐름이 자연스러우려면 격리 병동은 Stage 3~4 선택지에 **반드시 포함**되어야 함 (강제 선택 아님, 후보로는 항상 등장).

### RouteData 신규 필드
```gdscript
{
  "min_stage": 0,    # 이 스테이지 이상에서만 등장
  "max_stage": 2,    # 이 스테이지 이하에서만 등장
  "unique": false,   # true면 1회 등장 후 풀 영구 제거 (??? 전용)
}
```

### 스테이지별 후보 풀

| 스테이지 | ACT | 픽 수 | 등장 가능 맵 |
|---------|-----|------|------------|
| Stage 0 | 1 | 2 | 외곽 진입로, 외벽 옥상 |
| Stage 1 | 1 | 2~3 | 외벽 옥상, 지하 인입로, 폐쇄 지하철 |
| Stage 2 | 1→2 | 3 | 지하 인입로, 폐쇄 지하철, 냉각 시설, 감시탑 |
| Stage 3 | 2 | 3 | 냉각 시설, 감시탑, **격리 병동** |
| Stage 4 | 2 | 3 | 감시탑, **격리 병동**, 데이터 센터 |
| Stage 5 | 2→3 | 3 | 데이터 센터, 비상 탈출로, 핵심부, ??? |
| Stage 6 | 3 | 2~3 | 비상 탈출로, 핵심부, ??? (Stage 5 미방문 시) |

**중복 방문 금지**: 한 번 선택한 맵은 `route_history`에 기록되어 이후 풀에서 제외 (전 맵 보편 규칙).
**Pick count 동적**: 후보 < 픽 수일 때 가능한 만큼만 (스킬 풀과 동일한 클램프 패턴).

---

## 4. 레벨업 추천 (※ 옛 trust/aggression 뱃지 설계는 폐기)

> 실제 구현은 trust/aggression이 아니라 **상성/태그 기반**(§4.1, `get_levelup_advice`)으로 ★ 추천을 정한다.
> 아래 옛 설계는 미사용. 2026-06-13부터 추천 앞에 **실력별 lead-in**만 붙는다
> (struggling="이건 꼭." / skilled="필요하면," · `VeilDialogue.levelup_leadin`). trust는 어투 색/밴드에만 관여.

- ~~trust 높음 → 이동/생존 뱃지 / aggression 높음 → 전투 뱃지~~ (폐기 · 상성/태그 추천으로 대체)
- 잠금 없음. 추천 무시 가능.
- aggression 임계값: 엔딩용 4 (엔딩 신뢰축은 2026-06-13부터 추천 수용률 ≥50%).

### 4.1 스킬-적 상성 (2026-06 신규)

trust/aggression 추천과 별개로, **현재 맵의 적 구성**을 보고 약점 스킬을 가르치는 상성 축을 추가.
"이 적엔 이 스킬"을 플레이 안에서 자연 학습시키는 것이 목적.

**상성 표** (`SkillTreeData.MATCHUP`, 위협 우선순위 순):

| 적 타입 | 약점 스킬(line id) | 이유 |
|---------|-------------------|------|
| `shield`(방패병) | `explosive` | 방향 무시 AoE로 정면 방패 관통 |
| `sniper`(저격) | `barrier` | 방어막으로 한 발 막고 사선 통과 (둥지=회피 대상) |
| `drone`(드론) | `glide` | 떠서 폭탄 피하고 활강 관통샷으로 처리 |
| `bomber`(폭격) | `fire_boost` | 붙기 전에 빠른 처치 |

**두 갈래로 작동** (같은 표 공유):
- **B · 레벨업 추천 ★**: 현재 맵에 등장하는 적 중 플레이어가 **아직 카운터 스킬을 안 가진** 최우선
  약점 스킬을 `skill_id` 단위로 강조 (line 단위 추천, 티어 무관).
- **C · 출현 가중**: `SkillSystem.roll_choices`가 그 약점 스킬이 후보 풀에 있으면 셔플 후
  **첫 슬롯으로 끌어와** 픽 등장을 보장 (강제 잠금 아님, 출현 확률만 ↑).

**공통 헬퍼**: `SkillTreeData.matchup_skill_for_route(route_id, player_skills) -> String`
- 현재 맵(`MapData.get_layout`)의 적 타입별 개체 수 = 고정 배치(`enemies`) + ARENA 웨이브(`waves`) 합산.
- `MATCHUP` 우선순위 순으로, 등장 수 > 0 이고 플레이어 미보유인 첫 스킬 id 반환. 없으면 빈 문자열.
- `route_id`가 비었거나 맵 데이터가 없으면 빈 문자열 → 추천/가중 모두 비활성.
- 호출처: 추천 표시(B), `SkillSystem.roll_choices`의 route 가중(C).

---

## 5. XP 곡선

- 다음 레벨까지 드는 경험치는 `8 + 2 × 지금 레벨`이다(`XP_PER_LEVEL = 8`). 레벨 n까지 모두 더하면 n² + 7n이 든다.
- 맵을 끝내면 위험도만큼 더 준다(1이면 1, 2면 2, 3이면 3).
- 레벨의 끝은 정해 두지 않았다. 방의 수에 따라 저절로 멈춘다.

**한 판에 얼마나 오르는가 (2026년 12월 31일에 다시 쟀다).** 방을 늘린 다음이라 레벨이 너무 빨리 오르지 않는지 봇으로 쟀다.
막마다 고를 수 있는 맵이 여러 곳이라 평균으로 적는다. 막 1은 58, 막 2는 맵 하나에 22~54, 막 3은 37~71, 막 4는 22~61, 막 5는 49쯤이다.
한 판을 끝까지 하면 445쯤이고, 맵을 끝낸 보너스 32를 더하면 476쯤이라 18~19레벨에서 끝난다. 목표가 470(18레벨)이었으므로 곡선은 바꾸지 않았다.
막 2는 5~6레벨, 막 3은 10~11레벨, 막 4는 14레벨, 막 5는 17레벨쯤에서 시작한다. 떼는 무리마다 하나만 남기므로 적을 늘려도 거의 오르지 않는다.

---

## 6. 튜토리얼

- 튜토리얼 스킬 풀 = 각 계열 T1 항목만 (전투/이동/생존 T1 1개씩 후보).
- 튜토리얼 픽은 항상 T1 등록.
- 본편 진입 시 T1 1개 보유 상태.
- `Tutorial._finish_tutorial`은 그대로 `GameState.start_main_game()` 사용 (스킬 보존, 레벨/XP 리셋).

---

## 7. 사전 메모 (잊지 말 것)

### 7.1 풀 크기 동적 클램프 · 이미 구현됨
- `SkillSystem.roll_choices`: `for i in min(count, available.size())` (line 31)
- `RouteData.get_route_pool_for_stage`: `var pick_count: int = min(available.size(), 3 if stage_index >= 1 else 2)` (line 90)

→ 새 시스템에서도 같은 패턴 유지. unique=true + 중복 방문 금지로 후반에 풀 부족 시 자동 축소.

### 7.2 격리 병동 노출 보장
- 표 그대로 Stage 3 후보(3개) 픽 3, Stage 4 후보(3개) 픽 3 → 항상 노출.
- 코드 보강 권장: `RouteData`에 `guaranteed_in_stages` 같은 필드를 두거나, Stage 3/4 풀 빌드 시 격리 병동을 셔플 전 fix-slot으로 박기. 미래에 후보 맵 추가될 때 보호.

### 7.3 변주 맵 옵션 (후속)
- 후보 부족 시 같은 맵의 시각/배치 변주 버전(예: `subway-1`, `subway-2`)을 두는 것도 가능.
- 현재 우선순위 아님. 11개로 일단 가고, 후반 풀 부족이 실제로 문제될 때 도입.

### 7.4 `Callable.bind` 파라미터 순서
- Godot 4 `Callable.bind`는 인자를 **뒤에** 추가. 신호가 emit하는 인자가 항상 앞.
- 새 Area2D 트리거 추가 시 핸들러 시그니처는 `(body, area)` 순.
- 이미 코드에서 한 번 버그 났음(2026-05-02 세션 3) · 같은 실수 반복 금지.

---

## 8. 구현 계획 (작업 순서)

### Phase B · 성장 시스템 (스토리/맵과 독립)

**B-1 데이터 정의** ✅ 완료 (commit 64dcbd1)
- [x] `scripts/SkillTreeData.gd` 신규 · 계열/티어 데이터 + lookup 헬퍼
- [x] `scripts/GameState.gd` · `skills: Array` → `skills: Dictionary` 마이그레이션
- [x] `scripts/SkillSystem.gd` · `roll_choices` 티어 prereq, `find_by_id` 위임

**B-2 효과 + UI** ✅ 완료 (commit ec368b2)
- [x] `scripts/Player.gd` · 각 라인 효과 티어 분기 (T1/T2/T3)
- [x] `scripts/LevelUpOverlay.gd` · 카드 [family · T#] 헤더 + VEIL 추천 표시
- [x] `scripts/GameState.gd` · high-risk 루트 적 처치 XP +50%, XP_PER_LEVEL 8

**B-3 밸런스 패스 (2026-06)** ✅ 완료
- [x] `scripts/SkillTreeData.gd` / `scripts/Player.gd` · 글라이드 라인 재설계 (활강 T1 / 관통 사격 T2 / 유도 사격 T3)
- [x] `scripts/Bullet.gd` · `tracking_blend`/`tracking_max_angle` 분리 (multishot 약한 추적 vs glide T3 강한 유도)
- [x] `scripts/Player.gd` / `scripts/SkillTreeData.gd` · 폭발물 너프 (EXPLOSION_DAMAGE 2, 쿨다운 3.5/3.0s, desc 동기화)
- [x] `scripts/SkillTreeData.gd` `MATCHUP` + `matchup_skill_for_route` / `scripts/SkillSystem.gd` · 스킬-적 상성 (추천 ★ + 출현 가중)

### Phase C · 맵 + 스테이지 확장

**C-1 데이터/규칙** ✅ 완료 (commit da74ea4)
- [x] `scripts/RouteData.gd` · min/max_stage/unique/guaranteed_in_stages, 11개 맵
- [x] `scripts/RouteMap.gd` · route_history 필터
- [x] `scripts/GameState.gd` · TOTAL_STAGES=7, SCORE_THRESHOLD=4
- [x] 신규 5개 맵 ambience 임시 매핑

**C-2 신규 맵 layout** ✅ 완료
- [x] `scripts/Stage.gd` · 5개 맵 platform layout
- [x] `scripts/Stage.gd` · 5개 맵 ambience (cooling/watchtower/ward/datacenter/escape)

**C-3 내러티브** ✅ 완료
- [x] `scripts/VeilDialogue.gd` · Stage 5/6 브리핑 풀 추가, ACT 매핑 재정렬
- [x] `scripts/Stage.gd` · 격리 병동 복선 트리거 (route_ward 진입 시)
- [x] `scripts/Stage.gd` · 잠긴 문 톤 보강 (크기 ↑, LED 펄스, ACCESS DENIED 라벨, 후광, 추가 대사)

### 인게임 검증 / 후속 polish 항목
- [ ] 새 빌드 평균 레벨업 횟수 측정 (XP_PER_LEVEL=8이 너무 빡빡한지)
- [ ] 7스테이지 완주 시간이 8~15분 안에 들어오는지
- [ ] 격리 병동 복선 → ??? 맵 발견 흐름이 "아, 그거였구나" 연결되는지
- [x] glide T3 · 폐기된 "사격 패널티 제거"(no-op) 대신 **유도 사격**으로 재구현 (`Player._spawn_bullet` 활강 분기 + `Bullet.tracking`)
- [x] explosive T3 (2회 충전) · `Player.skill_charges`/`_refresh_skill_charges`로 구현
- [x] hp T3 (피격 슬로모) · `Player._trigger_hit_slowmo` 구현 (실시간 타이머로 슬로모 내 정확 해제)
- [x] multishot T3 (약한 추적) · `Bullet.tracking` 기본값으로 구현
- [x] shield T3 (부활 재충전) · 구현(2026-06-09). T1/T2는 발동 시 `skills.erase`(1회용), **T3는 라인 유지 + `shield_spent`로 비무장 두었다가 `SHIELD_RECHARGE_TIME`(30s) 후 재무장**(`Player.take_hit`/`_tick_timers`, 재무장 시 `_show_shield_flash`로 알림). HUD "부활" 슬롯에 재충전 남은 초 표시. 맵 전환 시 Player 재생성으로 자연 재무장(T3 = "다시 돌아오는 부활" 판타지와 일치). 용어 통일: shield 라인은 "부활"(barrier "에너지 방어막"과 구분).
- [x] barrier 라인(에너지 방어막) · 트리 desc/효과 대조 완료(2026-06-08): T1 10초 충전→1회 무효(`BARRIER_CHARGE_T1`), T2 6초 단축(`BARRIER_CHARGE_T2`), T3 무효 직후 0.6초 무적(`BARRIER_INVULN_T3`). 셋 다 `Player._tick_barrier`/`take_hit`와 desc 일치. 불일치 없음.

---

## 9. 비목표

- 스킬 신규 추가 (기존 풀 재구성만)
- 무기/장비 슬롯 등 별도 축
- 런 간 영구 강화 (메타 진보)
