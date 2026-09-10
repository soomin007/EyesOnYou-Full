

# ===== A1 =====

# A1 · SENTINEL 보스 수치 지도 (코드 실측 · 2026-09-11)

읽은 파일: `C:\Users\soomi\Godot\EyesOnYou-Full\scripts\BossSentinel.gd`(954줄 전체), `scripts\Stage.gd` 6727~7234 · 11290~11299, `scripts\MapData.gd` 1258~1312(_lab), `scripts\Settings.gd` 336~552(검증 직행), `scripts\SteamVent.gd`, `scripts\ElectricArc.gd`, `scripts\FallingDebris.gd`, `scripts\Bomb.gd`, `scripts\BossMissile.gd`, `scripts\Bullet.gd` 136~158, `scripts\Player.gd` 13·46·49·521~568, `scripts\Enemy.gd` 상수부, `tools\BossTimeBench.gd`, `docs\design\sentinel_rework.md` §5~§8, `docs\design\final_boss_rework.md` 146~159.

---

## 0. 전제 · 검증 직행 표준 빌드가 보스에 주는 값

| 항목 | 값 | 근거 |
|---|---|---|
| 표준 빌드 공격 티어 합 | fire_boost 3 + multishot 3 + explosive 2 = **8** | Settings.gd:537~545, Stage.gd:6763 |
| HP 보너스 | `mini(off_tiers * 2, 16)` = **16 (상한)** | Stage.gd:6764 |
| 결과 max_hp | 52 + 16 = **68** | BossSentinel.gd:587 |
| P2 임계 | 36 + round(16·2/3) = 36 + 11 = **47** | :589 |
| P3 임계 | 19 + round(16/3) = 19 + 5 = **24** | :590 |
| 자폭 임계 | **8** (절대값 · 스케일 안 함) | :25, :640 |
| 창당 상한 cap | `maxi(4, ceil(68/3.8))` = ceil(17.89) = **18** | :615, :648 |
| 재점화 HP | `maxi(hp, ceil(68·0.18))` = ceil(12.24) = **13** | :783 |

보너스 0(기본 52)일 때: P2 36 · P3 19 · 자폭 8 · cap = ceil(52/3.8) = 14 · 재점화 10.

플레이어 쪽 화력 포인터(A2용): 사격 쿨 `ATTACK_COOLDOWN 0.42` × 0.70(fire_boost T2) = 0.294s (Player.gd:13, :538~539) · 탄당 피해 2(fire_boost T1+, :562) · multishot T2+ = 5발/회(:548~551) · fire_boost T3 관통(:563, 관통 시 다음 대상 피해 절반 Bullet.gd:158 · 단 같은 대상엔 1회만 hit_enemies Bullet.gd:140~142) · 수류탄 EXPLOSION_DAMAGE 2, 반경 180×1.3(T2) (Player.gd:46·49·660). 보스는 총알의 `take_damage(damage, dir)` 경로로 맞음(Bullet.gd:144~149 · enemy 그룹, BossSentinel.gd:179).

---

## 1. 페이즈 임계 · 전환 freeze

| 항목 | 값 | 파일:줄 |
|---|---|---|
| HP_MAX / P2 / P3 / 자폭 | 52 / 36(이하) / 19(이하) / 8(이하) | BossSentinel.gd:22~25 |
| 스토리 모드 | HP 8 · 자폭 2 · P2/P3·소환·배기·스윕·실속 전부 생략 | :26~28, :186~189, :302, :310, :585, :614, :633 |
| 전환 판정 | take_damage 안에서 `phase<2 and hp<=p2` → P2, `phase<3 and hp<=p3` → P3 (한 번에 한 단계만) | :633~637 |
| PHASE_FREEZE_DURATION | 1.2s · velocity 0 · take_damage 즉시 return(무적) | :29, :253~257, :596~597 |
| 전환 연출 | SFX boss_phase_change · 텔레그래프 리셋 · 틴트 P2 주황(1.2,0.85,0.65)/P3 빨강(1.4,0.55,0.55) · `_summon_minions` deferred · P3면 FallingDebris 2존 · phase_changed 시그널 | :658~690 |
| Stage 쪽 | boss_phase_reached 갱신 · 화면 플래시(빨강 a0.55 · 0.06/0.45) · 카메라 흔들림 8(P2)/14(P3) · 경보 문구 P2 "격납 개방. 시설 설비가 전투에 개입합니다." / P3 "코어가 불안정합니다. 거리 두고, 빠르게." · P2에서 `_summon_facility_hazards` deferred | Stage.gd:6834~6847 |
| 주의 | freeze 중에도 `_window_dmg`는 리셋되지 않음(창은 전환을 가로질러 이어짐). 창 가득 + freeze가 겹치면 배기는 freeze 뒤 다음 피격에서 건다 | :617~623, :647~649 |
| 사망 재시작 | `restore_phase(target)`: hp = 해당 임계, `maxi(hp, 9)` · 연출 없이 틴트·잔당·잔해만 재배치 · Stage가 시설 소환 재호출 | :695~711, Stage.gd:6767~6770 |

## 2. 창 상한 · 과부하 배기(vent)

| 항목 | 값 | 파일:줄 |
|---|---|---|
| VENT_DIVISOR | 3.8 → cap = `maxi(4, ceil(max_hp/3.8))` | :37, :615 |
| 창 처리 | `allowed = cap - _window_dmg`, 초과분 버림(`amount = mini(amount, allowed)`) · 한 발이 창을 넘기면 나머지는 소실 | :616~625 |
| 배기 진입 조건 | 피격 후 `_window_dmg >= cap` (단, 자폭 임계 판정이 먼저라 hp≤8이면 배기 대신 자폭) · 또는 가득 찬 창에 다시 맞을 때 | :640~649, :617~623 |
| VENT_DURATION | 2.6s · 감속 정지(420/s) · 공격 정지 · 청백 증기 puff 0.10s마다 2개 · 열 글로우 vent_t/2.6로 감소 · 라벨 "과열 · 열 배출 중" | :38, :279~291, :751~768, :224 |
| VENT_HIT_SHAVE | 배기 중 피격 1회당 vent_t -0.3 (바닥 0.05) · HP 무손실 · SFX bullet_deflect_shield | :42, :607~610 |
| 배기 종료 | `_window_dmg = 0`, 글로우 0, 라벨 소등 | :286~290 |
| 증원 | `_vent_summon` deferred · 조건 `phase >= 2` 그리고 생존 소환수 < VENT_SUMMON_CAP 4 · 종류 드론↔순찰 교대(초기값 드론=2) · 1기 | :43, :727, :730~747, :142 |
| 배기 시 스윕 취소 | `_cancel_sweep()` | :717 |
| Stage | 첫 배기 1회 VEIL 자막 "김을 빼는 동안엔 총알이 안 박힙니다. 대신 쏠수록 배출이 빨라집니다..." · HP바 청백 | Stage.gd:6937~6941, 6822~6826 |

핵심 함의(②): 표준 빌드 1회 사격 = 5발×2 = 10 피해 → cap 18은 사격 2회(≈0.3s)에 찬다. 배기 중 사격 1회(5발 명중) = 5×0.3 = 1.5s 단축 → 2.6s 배기는 두 번째 사격에 0.05로 바닥. 즉 "창 0.3s + 배기 ≈0.3~0.6s"가 반복되는 구조(정확 계산은 A2).

## 3. 증기 과열 실속(STALL)

| 항목 | 값 | 파일:줄 |
|---|---|---|
| 판정 | `_stall_cd<=0 and phase>=2` · steam_vent 그룹 중 `plume_height>0 and is_bursting()` · |dx|≤STALL_HALF_X 60 · 보스가 분출구 위 `height+plume`(220+620=840px) 안 | :53~55, :309~323 |
| STALL_DURATION / COOLDOWN | 2.4s / 9.0s | :53~54 |
| 실속 중 | 공격·이동 정지, 천천히 가라앉음(y 55/s) · 텔레그래프 취소 · 라벨 "과열 · 제어 불능" · take_damage가 **창 상한 우회 + 창 누적 안 함**(직결) | :260~277, :325~346, :614 |
| Stage | 카메라 흔들림 9 · 첫 회 VEIL "증기를 그대로 뒤집어썼습니다. 과열로 제어를 잃었습니다. 지금은 쏘는 만큼 전부 박힙니다." · HP바 금색 | Stage.gd:6926~6934, 6817~6821 |
| 발생 조건 요약 | 분출구 x=480 또는 1720(Stage.gd:6875) ±60 안에 보스가 있으면서 분출(PERIOD 3.2s 중 0.9s · SteamVent.gd:8~11)일 때. 보스 최저 호버 400이라 높이 조건은 항상 만족 | |

## 4. 공격(페이즈별)

| 공격 | P1 | P2 | P3 | 상세 | 파일:줄 |
|---|---|---|---|---|---|
| 이동 속도 | 77 (x 200↔2000 왕복) | 165 (플레이어 x 추적, dead zone 80) | 220 | 재점화 후 ×1.15 | :70~72, :85~86, :395~422, :47 |
| 고도 | HOVER_Y 520 고정 | `clamp(py-340, 400, 860)` 밴드 · 수직 ≤110/s | 동일 | P1 520 = 데크 2단 높이(528) | :84, :91~93, :425~429 |
| 폭탄 | 1.7s | 1.2s | 0.9s | 예고 0.5s(빨간 점 점멸) · 초기 bomb_cd 0.8 · 보스 위치 +20y에서 (0,60)으로 투하 · Bomb: 중력 900, 퓨즈 1.6, 반경 70, 피해 1 | :73~76, :122, :506~549, Bomb.gd:7~10 |
| 미사일 | 없음 | 3.5s | 2.5s | 예고 0.3s(날개 빨강 점멸) · 초기 missile_cd 3.0 · 좌우 2발 수평 380px/s · 피해 1 · 수명 4.0 · 1.4s 약유도 1.4rad/s | :77~80, :123, :521~562, BossMissile.gd:6~9 |
| 데크 스윕 | 없음 | 7.5s | 5.2s | 첫 스윕 유예 `_sweep_cd 5.0` · 예고 0.8s(날개 주황 점멸 + 붉은 경로선 x80~2120 · SFX) · 돌진 640px/s, 목표 y = clamp(py-42, 400, 1140) · 무대 끝(200/2000) 도달로 종료 · 피해 = 접촉 1 · **스윕 중 무적 아님**(take_damage에 스윕 분기 없음) · 배기/실속/전환/자폭이 취소 | :97~101, :145~150, :434~504, :292~296 |
| 접촉 | 1 | 1 | 1 | 거리 <50 · 쿨 1.0s | :66~67, :564~573 |
| Stage | 첫 스윕 예고 VEIL 1회 "적이 겨눈 건 요원이 선 높이입니다. 붉은 선을 따라 지나갑니다. 그 높이만 피하십시오." | Stage.gd:6919~6924 |

## 5. 자폭(위장 1회 + 진짜)

| 항목 | 값 | 파일:줄 |
|---|---|---|
| 트리거 | 피격 후 hp ≤ 8 → `_arm_self_destruct` (페이즈 전환 판정 뒤, 배기 판정 앞) | :640~643 |
| SELF_DESTRUCT_TIME | 3.6s | :57 |
| 카운트다운 중 | **take_damage 전부 무시(무적)** · x 추적 50px/s · 추락 가속 90px/s² · 바닥 1190(GROUND_Y_LAB 1220 - 30) 클램프 · 스파크 0.12s마다 3개 · 시각 진동 | :57~64, :243~251, :349~366, :601~602 |
| 링 | inner 280 빨강 · outer 700 노랑(보스 자식 노드라 보스와 함께 이동) · 펄스 0.4s | :58~59, :852~862 |
| _detonate 피해 | dist<280 → 3 · 280~700 선형 3→0(round) · ≥700 → 0 | :60~61, :884~900 |
| _detonate 연출 | Polygon2D 반경 480 주황 원, scale 0.1→1.0 0.5s, 페이드 0.7s. **SFX 호출 없음 · Stage 훅 없음(카메라 흔들림·플래시 없음)** | :901~917 (Stage에 detonate 시그널 미존재 · Stage.gd:6751~6757) |
| 위장 자폭 | `_fake_destruct_done==false and not story` → `_reignite()`: 링 제거 · `_window_dmg=0` · hp = max(hp, ceil(max_hp·0.18)) · `_speed_mul 1.15` · phase=3 · freeze 1.2 · SFX boss_self_destruct_disarm · self_destruct_disarmed 시그널 | :44~47, :918~922, :772~790 |
| 진짜 자폭 | 두 번째 `_detonate` → `_die`: 소환수·잔해·경로선 정리, disarmed+killed 시그널, 0.4s 페이드 | :923~954 |
| Stage 시작 | 붉은 비네트(a 0.10↔0.32 펄스) · 라벨 "SENTINEL OVERLOAD  5.0"(초깃값 · 다음 틱부터 `3.6 - self_destruct_t`로 갱신) · 안내 "노란 원 밖으로 멀어져요" | Stage.gd:7094~7133, 11290~11299 |
| Stage 해제 | 레이어 제거 · 보스 생존이면 VEIL "...자폭은 위장입니다. 코어가 다시 점화됩니다. 침착하게, 마무리하십시오." | Stage.gd:7135~7142 |
| Stage 격파 | boss_phase_reached=0 · `_on_enemy_killed` · 시설 정리 · 3밴드 순차 소등 · HP바 페이드 · reveal 컷씬 | Stage.gd:7144~7182 |

④ 연관 사실: 카운트다운 3.6s 동안 보스는 50px/s로만 따라오고 추락(3.6s에 약 0.5·90·3.6² ≈ 583px 하강)하므로 플레이어가 700px 밖으로 나가기 충분(플레이어 이동 속도는 미확인 · A2). 폭발 자체엔 소리·흔들림·플래시가 없고 원 하나가 0.5s 커지며 0.7s 사라진다.

## 6. 소환(잔당)

| 시점 | 종류·수 | HP | 위치 | 파일:줄 |
|---|---|---|---|---|
| P2 전환 | drone ×2 | 1 | y=HOVER_Y 520 · x = 보스 ±760(160~2040 클램프) | :105~107, :795~810 |
| P3 전환 | patrol ×2 (`hunt=true`) | 2 | y = min(보스y+280, 1140) 공중 스폰 후 낙하(mask 1) · x 동일 | :795~810, :824~825 |
| 배기 증원 | drone↔patrol 교대 1기 · 조건 phase≥2 · 생존 <4 | 1 / 2 | drone y 520 / patrol 보스y+280 · x = 보스 ±760 랜덤 측 | :730~747 |
| 정리 | 보스 `_die`에서 queue_free · ARENA enemy_clear 카운트는 보스 killed로 | :934~938 |
| 드론 AI 참고 | 플레이어 위 -220 호버, 폭탄 2.5s 간격, 피해 1 | Enemy.gd:143~145 |

⑤ 연관 사실: 첫 배기는 P1에서 일어나므로(표준 빌드 hp 68→50 > P2 47 · 기본 52→38 > 36) `_vent_summon`은 `phase<2` return(:731) · 증원 없음. P2 전환 드론 2 + 2차 배기 드론 1 = 3 → P3 전환 순찰 2 추가로 5가 되면 3차 배기 증원은 상한(4)에 막힘. 전투 전체 최대 5기(드론 HP1은 오연사에 부수적으로 죽음). 순찰은 공중 스폰 후 낙하라 착지까지 시간이 들고, 보스가 고도 밴드에 있으면 플레이어와 다른 층.

## 7. 시설 소환(P2) · P3 잔해

| 항목 | 값 | 파일:줄 |
|---|---|---|
| 트리거 | P2 전환(deferred) · 재시작 복원 시 · 이미 있으면 skip · 스토리 skip | Stage.gd:6845, 6769, 6854~6858 |
| 해치 플래시 | 4곳 (480,1220)(1720,1220)(300,668)(1900,668) · 1.2s 페이드 | 6861~6871 |
| SteamVent | x 480(위상 0) · 1720(위상 0.5), 바닥 1220 · height 220(플레이어 피해 구간, 폭 64, 피해 1) · plume 620(보스 판정 전용) · 주기 0.7 예고 + 0.9 분출 + 1.6 냉각 = 3.2s | 6875~6883, SteamVent.gd:8~23, 47~58 |
| ElectricArc | 180~420 · 1780~2020, y 668(데크 1단) · 위상 0/0.5 · 주기 1.9+0.8+0.9 = 3.6s · 대역 50 · 피해 1 | 6887~6892, ElectricArc.gd:13~20 |
| VEIL 자막 | 1.2s 후 "증기와 방전, 지나온 설비들입니다..." · 6.2s 후 "저 기계는 열에 약합니다. 증기 기둥 위로 몰아넣으면 잠깐 멈춥니다." | 6894~6902 |
| FallingDebris(P3) | 존1 x350~900 interval 7.0 · 존2 x1300~1850 interval 8.0 phase 0.5 · 바닥 1220 · 피해 1 · 예고 0.9 · 첫 낙하 = 2.2 + phase·interval 후(존1 2.2s · 존2 6.2s) · 적 피해 3 | BossSentinel.gd:683~689, FallingDebris.gd:21~25, 44~54 |
| 정리 | 시설은 Stage `_clear_facility_hazards`(격파 즉시) · 잔해는 보스 `_die` | Stage.gd:6904~6910, BossSentinel.gd:939~942 |

## 8. 벤치 · 문서 현황

- `tools/BossTimeBench.gd`: 변형 4종(0.42s×1 · 0.24s×1 · 0.42s×2 · 0.24s×2 +16) · 이동 AI 없이 `take_damage(dmg)` 직접 호출 · 상한 300s (:10~16, :57~64). 2026-08-25 기록 33.9 / 25.6 / 24.0 / 22.4s (sentinel_rework.md:107~110). **표준 빌드(0.294s마다 5발×2 = 10/회)와 대응하는 변형이 없다** · 최대 변형 "만렙 근사"가 0.24s×2 = 8.3dps로 표준 빌드 명목 34dps의 1/4.
- 목표 전투 시간 문서 불일치: sentinel_rework.md:54 "60~90s" vs final_boss_rework.md:148 "목표 교전 40~60s"(같은 절 150~158이 구버전 수치 max_hp/8 · 3.0s · ~7회 · HP 28을 기술 · 갱신 안 됨).
- 코드 주석 구버전 잔존(수치 자체는 정상): BossSentinel.gd:5 "HP 12→8→4", :32 "배기 ~7회", :647 "무적 3s", :852~853 "inner(380)/outer(1200, 1뎀)", :885~886 "outer 너머=1뎀 · ARENA 1920", Stage.gd:7113 초기 라벨 "5.0".
- known_issues.md에 SENTINEL 항목은 1012(막4 사망 시 끌려감), 1182(14-1 미적용) 2건만 · 전투 시간/배기 단축 관련 항목 없음.

---

## 9. 타임라인 골격 (표준 빌드 · 플레이어가 전 시간 명중 가정 · 수치 계산은 A2)

창 번호는 `_window_dmg` 기준, cap 18.

0. **인트로**: 첫 진입 시 `intro_hold` + 입력 잠금, 미스킵 약 25s(BOSS_INTRO_MUSIC_KICK) · 재도전은 생략(Stage.gd:6960~7092).
1. **P1 (hp 68)**: 보스 y520, x 200↔2000 왕복 77px/s, 폭탄 1.7+0.5s.
   - 창1: 18 피해(68→50) → **배기1**(2.6s, 피격마다 -0.3) · 증원 없음(P1).
   - 창2 시작: 3 피해로 hp 47 → **P2 전환**(freeze 1.2 무적 · 드론 2 · 시설 소환 · 경보). 창2는 리셋 없이 15 남음.
2. **P2 (hp 47→)**: 추적 165px/s, 고도 밴드 py-340, 폭탄 1.2s, 미사일 3.5s(초기 3.0s), 첫 스윕 5.0s 후.
   - 창2 잔여 15 피해(47→32) → **배기2** · 증원 드론 1(생존 3).
   - 창3: 8 피해로 hp 24 → **P3 전환**(freeze 1.2 · 순찰 2 · 잔해 2존 · 경보). 창3 10 남음.
3. **P3 (hp 24→)**: 220px/s, 폭탄 0.9s, 미사일 2.5s, 스윕 5.2s, 잔해 2.2s/6.2s 후 시작.
   - 창3 잔여 10 피해(24→14) → **배기3** · 증원은 생존 5 ≥ 4라 없음(잡몹을 죽였으면 1기).
   - 창4: 6 피해로 hp 8 → **자폭 #1(위장)**: 3.6s 무적 카운트다운, 50px/s 추적 + 추락, 링 280/700, Stage 비네트·라벨. `_detonate`: 거리 피해 3→0, 원 폭발 시각(무음). `_reignite`: hp 13, 창 리셋, freeze 1.2, 속도 ×1.15, VEIL "자폭은 위장".
4. **P3 재점화 (hp 13)**:
   - 창5: 5 피해로 hp 8 → **자폭 #2(진짜)**: 3.6s 동일 시퀀스 → `_detonate` → `_die` → 잔당·잔해 정리, killed → Stage 시설 정리·소등·HP바 페이드·reveal 컷씬.

피해 수용 총량 = 18+18+18+6+5 = 65(68→8 = 60, 재점화 +5). 강제 닫힘 구간 = 배기 3회(각 ≤2.6s · 피격 단축으로 ≥0.05s) + freeze 3회(1.2s × 3 = 3.6s) + 자폭 카운트다운 2회(3.6s × 2 = 7.2s). 배기를 최대로 단축하면 보장되는 닫힘은 약 10.8s + 배기 잔여분이고, 열림 창에서 피해 65를 넣는 시간은 표준 빌드 기준 사격 7회 분량(≈2s대)이라 전투 길이는 거의 전부 강제 닫힘 시간이 만든다(① ③의 구조적 원인 · 정확 수치는 A2).

기본 빌드(보너스 0 · cap 14)도 골격은 같다: 52→38 배기1(P1) → 38→36 P2 → →24 배기2 → →19 P3 → →10 배기3 → →8 자폭1 → 재점화 10 → →8 자폭2. 배기 3회 · 전환 2회 · 자폭 2회로 동일.

미확인: 플레이어 이동·대시 속도(자폭 700px 탈출 소요), Enemy 드론·순찰의 실제 교전 기여(Enemy.gd AI 본문 미열람), 보스 인트로 중 BGM 위치에 따른 실제 대기 시간.


# ===== A2 =====

# 임무 A2 · 플레이어 화력 모델 + 정직한 시간 계산 (SENTINEL)

읽은 파일: scripts/Player.gd(13·522·533~590행), scripts/Bullet.gd(7~8·39·129~147행), scripts/GameState.gd(66·857~880행), scripts/Settings.gd(513~548행 · 구 빌드는 git show bdcb9dd 530~532행), scripts/BossSentinel.gd(20~47·119~149·192~194·584~649·714~718·772~786·841~884행), scripts/Stage.gd(6759~6764행), scripts/Grenade.gd(15~16·59~83행), scripts/Enemy.gd(81~90·1652~1664행), tools/BossTimeBench.gd, docs/design/sentinel_rework.md(107~113행).
검증 도구: 위 take_damage 로직을 그대로 옮긴 60Hz 틱 시뮬레이터를 짜서 돌렸다 (`C:\Users\soomi\AppData\Local\Temp\claude\C--Users-soomi-Godot-EyesOnYou-Full\1574605f-27cd-4d43-b5dc-017bd8447a1e\scratchpad\sentinel_sim.py`, 출력 `sim_out.txt`). **벤치 4변형의 기록값 33.9 / 25.6 / 24.0 / 22.4s를 소수 첫째 자리까지 전부 재현**했으므로 아래 빌드별 수치도 같은 정확도로 믿을 수 있다.

## 1. 플레이어 화력 모델 (코드 인용)

| 항목 | 값 · 출처 |
|---|---|
| 기본 사격 쿨다운 | `ATTACK_COOLDOWN = 0.42` (Player.gd 13행) |
| fire_boost T2 속사 | `cd_mult = 0.70` → 0.294s (Player.gd 538~539행) |
| 탄당 피해 | `b.damage = 2 if fb_tier >= 1 else 1` (Player.gd 562행). T2·T3는 피해 추가 없음 |
| fire_boost T3 관통 | `b.pierce = fb_tier >= 3` (563행) · 관통마다 다음 대상 피해 절반(Bullet.gd 147행). 보스 단일 대상엔 무의미 |
| multishot | T1 = 3발, T2/T3 = 5발 (Player.gd 546~551행). 부채꼴 10° 간격(585~588행): 3발 ±10°, 5발 ±20° |
| multishot T3 | 사거리만 ×1.45 (568행) · 추적 없음 |
| glide T3 유도 | `gl_tier >= 3 and not is_on_floor() and idx*2 == total-1` → **공중에서 중앙 1발만** +1 피해 + 유도(575~580행) |
| 수류탄 | `EXPLOSION_DAMAGE = 2`(Player.gd 51행) · 쿨 T1 3.5s / T2+ 3.0s(528~531행) · T3 2충전 · Grenade.explode는 보스에 take_damage **1회** 호출(Grenade.gd 83행) |
| 즉시 효과 | GameState.add_skill은 hp 라인만 즉시 효과(최대 체력 +1/+1), 화력 관련 즉시 효과 없음(GameState.gd 866~880행) |
| 틱 양자화 | attack_cd는 `_physics_process → _tick_timers`에서 감산(Player.gd 239·336~338행). 물리 60Hz(project.godot에 별도 설정 없음) → 0.42s = 26틱 = **0.433s**, 0.294s = 18틱 = **0.300s** |

**탄 화력 관점에서 표준 17픽 = 만렙 24픽.** 표준 빌드(Settings.gd 536~544행)가 이미 fire_boost3·multishot3·glide3·explosive2를 포함한다. 24픽이 더 갖는 것은 explosive T3(2충전), dash_boost T3, hp·barrier·shield 나머지 티어뿐이라 초당 피해는 동일하다.

### 빌드별 초당 기대 피해 (사격만 · 물리 양자화 간격 기준)

| 빌드 | 발사 간격 | 발/사격 | 탄당 피해 | 근접(전발 명중) | 중거리(5발 중 3발) | 참고: 중앙 1발만 |
|---|---|---|---|---|---|---|
| (1) 구 6티어 fb2 ms1 gl1 | 0.300s | 3 | 2 | 6/0.3 = **20.0/s** | 3발이 전부라 근접과 같음 (20.0/s) | 6.7/s |
| (2) 표준 17픽 fb3 ms3 gl3 ex2 | 0.300s | 5 | 2 (공중 중앙탄 3) | 10/0.3 = **33.3/s** (공중 36.7/s) | 6/0.3 = **20.0/s** | 6.7/s |
| (3) 만렙 24픽 | 0.300s | 5 | 2 | **33.3/s** · 수류탄 2충전 +1.3/s | 20.0/s | 6.7/s |
| 참고: 벤치 "기본" | 0.433s | 1 | 1 | 2.3/s | · | · |

수류탄은 T2 기준 2피해/3.0s = +0.67/s. 창당 상한(아래)에 같이 걸리고 호출 1회라 배기 단축 효과도 1발분이다.

### 부채꼴 명중 가정의 타당성 (보스 콜리전 기준)

- 보스 콜리전 `RectangleShape2D size (70, 50)` (BossSentinel.gd 192~194행), 탄 콜리전 14×6 (Bullet.gd 39행). 탄 중심이 보스 상하 끝에서 ±3px 안이면 닿으므로 유효 반높이 = 25 + 3 = **28px**.
- 5발 전부 명중(±20°): 보스 정면까지 거리 d ≤ 28 / tan20° = **77px**. 보스 반폭 35 + 플레이어 몸을 감안하면 사실상 접촉 거리(TOUCH_DAMAGE 범위 안).
- 3발 명중(중앙 ±10°): d ≤ 28 / tan10° = **159px**. 플레이어 속도 240px/s로 0.7초 거리.
- 그 밖(160px 이상)에서는 **중앙 1발만** 맞는다. 탄 사거리는 900×0.55 = 495px(T3 multishot 718px)라 "보이는 거리에서 쏘면 1/5" 가 정상 교전 거리다.
- P2+는 보스가 플레이어 x ±80(TRACK_DEAD_ZONE) · **y는 플레이어보다 340px 위**(TRACK_OFFSET_Y)에 머무는데 부채꼴은 수평 기준이라, 같은 높이 데크에 서지 않으면 역시 중앙 1발 위주다. 유도는 공중 중앙 1발만(0.42rad ≈ 24° 상한)이라 부채꼴 전체를 보정하지 않는다.
- **결론: "근접 5/5"는 화력 상한값이고, 임무가 준 "중거리 3/5"도 이미 160px 이내의 근접 가정이다.** 아래 시간표에 1/5 행을 함께 둔 이유.

## 2. 보스 현행 수치와 빌드별 상한·임계 (apply_hp_bonus 반영)

Stage.gd 6762~6764행: `off_tiers = fire_boost + multishot + explosive 티어 합`, `apply_hp_bonus(min(off_tiers*2, 16))`. BossSentinel.gd 584~590행: `max_hp = 52 + bonus`, `p2 = 36 + round(bonus*2/3)`, `p3 = 19 + round(bonus/3)`. 창 상한 `cap = max(4, ceil(max_hp / 3.8))` (615행).

| 빌드 | off_tiers | bonus | max_hp | 창 상한 cap | P2 임계 | P3 임계 | 자폭 임계 | 재점화 HP ceil(0.18·max) |
|---|---|---|---|---|---|---|---|---|
| 벤치(보너스 0) | · | 0 | 52 | 14 | 36 | 19 | 8 | 10 |
| (1) 구 6티어 | 2+1+0 = 3 | 6 | 58 | 16 | 40 | 21 | 8 | 11 |
| (2) 표준 17픽 | 3+3+2 = 8 | 16 | 68 | 18 | 47 | 24 | 8 | 13 |
| (3) 만렙 | 3+3+3 = 9 → 상한 | 16 | 68 | 18 | 47 | 24 | 8 | 13 |

임무 본문의 "cap 14"는 보너스 0(벤치) 값이고, 실제 검증 직행 빌드에서는 **18**이다.

## 3. 배기 단축 수식 ("맞을수록 빨리 끝나는 배기")

BossSentinel.gd 607~610행: 배기 중 `take_damage` **호출 1회마다** `vent_t = max(0.05, vent_t - 0.3)`. 총알은 한 발마다 따로 `take_damage`를 부르므로(Bullet.gd 139행) 오연사 한 번에 **5회 호출 = 1.5s 단축**이다. 또 창을 채운 탄이 배기를 켠 직후, 같은 사격의 나머지 탄(r발)이 같은 틱에 들어와 즉시 0.3r을 깎는다.

배기 남은 시간: `vent(t) = 2.6 − t − 0.3·N(t)`, `N(t) = r + k·floor(t/Δ)` (k = 사격당 명중 수, Δ = 발사 간격). 연속 근사로 풀면

**실제 배기 ≈ (2.6 − 0.3·r) / (1 + 0.3·k/Δ)**, 즉 배기 타이머가 `(1 + 0.3k/Δ)` 배속으로 돈다.

| 사격 | k/Δ | 배속 | 실제 배기(60Hz 시뮬) |
|---|---|---|---|
| 기본 단발 0.433s (벤치 "기본") | 2.3 | 1.7배 | **1.72s** (설계 주석 "≈1.8s"와 일치) |
| 단발 0.25s (벤치 "연사"·"만렙 근사") | 4.0 | 2.2배 | **1.32s** |
| 구 6티어 삼연사 0.30s, k=3 | 10 | 4.0배 | **0.67~0.82s** (r=2 / r=0) |
| 표준 17픽 오연사 0.30s, k=5 | 16.7 | 6.0배 | **0.37~0.67s** (r=4 / r=0) |

즉 "배기 2.6s"는 문서상 숫자일 뿐, 표준 빌드가 근접 사격을 이어가면 **0.4초 안에 끝난다.** 벤치는 간격당 `take_damage` 1회만 불러(BossTimeBench.gd 61~63행) 다발 탄의 배기 단축을 전혀 모델하지 않았다. 그래서 "만렙 근사"가 실제 만렙보다 배기가 2~3.5배 길게 나온다.

비교: 14-1 덮개 창(Enemy.gd 1652~1664행)은 `dome_vent 2.4s` 고정 · 닫힌 동안 단축 없음 · 전부 튕김. SENTINEL 배기는 정확히 그 반대 설계다.

## 4. 전 시간 명중 모델 · 빌드별 페이즈 체류와 총 격파 시간

시뮬 규칙 = take_damage(592~649행) 그대로: 페이즈 freeze 1.2s 무적(`PHASE_FREEZE_DURATION`) · 자폭 카운트다운 3.6s 무적(`SELF_DESTRUCT_TIME`) · 위장 자폭 1회 후 재점화(`_reignite`, 창 리셋 + freeze 1.2s) · 자폭 임계 8.

| 빌드 · 명중 | P1 | P2 | P3 | 자폭(위장) | P3 재점화 후 | 자폭(진짜) | **총** | 배기 3회 실제 길이 |
|---|---|---|---|---|---|---|---|---|
| 벤치 기본 0.42×1 | 8.2 | 9.5 | 6.9 | 3.6 | 2.0 | 3.6 | **33.9s** (기록 33.9 일치) | 1.72×3 |
| 벤치 연사 0.24×1 | 5.2 | 6.5 | 5.0 | 3.6 | 1.6 | 3.6 | **25.6s** (기록 25.6 일치) | 1.32×3 |
| 벤치 고화력 0.42×2 | 4.8 | 6.1 | 4.3 | 3.6 | 1.6 | 3.6 | **24.0s** (기록 24.0 일치) | 1.72×3 |
| 벤치 만렙 근사 0.24×2 +16 | 4.0 | 5.0 | 4.3 | 3.6 | 1.9 | 3.6 | **22.4s** (기록 22.4 일치) | 1.32×3 |
| (1) 구 6티어 · 근접 3/3 | 1.8 | 2.7 | 2.4 | 3.6 | 1.5 | 3.6 | **15.6s** | 0.67×3 |
| (1) 구 6티어 · 중앙 1/3 | 3.9 | 5.1 | 3.9 | 3.6 | 1.8 | 3.6 | **21.9s** | 1.42×3 |
| (2) 표준 17픽 · 근접 5/5 지상 | 1.5 | 2.1 | 2.1 | 3.6 | 1.5 | 3.6 | **14.4s** | 0.67 / 0.37 / 0.67 |
| (2) 표준 17픽 · 근접 5/5 공중(유도 +1) | 1.2 | 2.1 | 2.1 | 3.6 | 1.5 | 3.6 | **14.1s** | 0.52 / 0.37 / 0.67 |
| (2) 표준 17픽 · 중거리 3/5 | 1.8 | 3.0 | 2.4 | 3.6 | 1.5 | 3.6 | **15.9s** | 0.82 / 0.67 / 0.67 |
| (2) 표준 17픽 · 원거리 1/5 | 4.5 | 5.4 | 4.5 | 3.6 | 2.1 | 3.6 | **23.7s** | 1.42×3 |
| (3) 만렙 24픽 · 근접 5/5 | (2)와 동일 | | | | | | **14.4s** | |

표준 빌드 타임라인(근접 5/5 지상): 0.60s 첫 배기(hp 50) → 1.50s P2(46) → 3.00s 배기(32) → 3.60s P3(24) → 4.80s 배기(14) → **5.70s 자폭 카운트다운 진입** → 9.32s 위장 폭발·재점화 hp 13 → 10.80s 두 번째 자폭 → 14.42s 격파. `take_damage` 240회 호출 중 피해로 들어간 것은 33회(66피해), 배기 중 튕긴 것이 29회.

### 고정 비용 분해 (화력과 무관)
- 자폭 카운트다운 3.6 × 2 = 7.2s + 페이즈 freeze 1.2 × 3(P2·P3·재점화) = 3.6s → **10.8s는 어떤 빌드든 보스가 무적인 연출 시간.**
- 표준 빌드 14.4s 중 실제로 피해가 들어가거나 배기 중인 시간 = 3.6s. 보스가 "평시 AI"(이동·폭탄·미사일·스윕)를 돌릴 수 있는 시간은 P1 ~0.8s + P2 ~0.5s + P3 ~0.2s + 재점화 후 ~0.3s ≈ **1.8s**.
- 그 1.8s 동안 가능한 패턴: 폭탄(bomb_cd 초기 0.8 + 예고 0.5 → 첫 투하 1.3s, P1 종료 1.5s)은 0~1발. 미사일은 `missile_cd` 초기 3.0(123행)이 P2+ 평시에만 감소 → **0회**. 데크 스윕은 `_sweep_cd` 초기 5.0(149행)이 평시에만 감소 → **0회**(원거리 1/5 가정에서도 평시 합 ≈ 5.6s라 격파 직전 최대 1회). 배기 증원은 `_vent_summon`이 `phase < 2`면 반환(731행)이라 P1 배기는 소환 없음 · P2·P3 배기 각 1기 = 최대 2기이고, 그 배기가 0.4~0.7s라 "무방비를 증원이 메운다"가 성립할 시간이 없다. 여기까지가 사용자 판정 ②(앞 페이즈 쑥 지나감) ③(함정 기믹 못 느낌) ⑤(소환 의미 불명)의 수치적 원인이다. (실측 아님 · 타이머 초기값과 체류 시간 대조로 추정.)

## 5. 결론 · 현행 구조의 시간 하한이 무너지는 이유

SENTINEL의 시간 하한은 "창당 상한 × 창 수 + 닫힘 시간"이어야 하는데(dwell-time-honest-math), 현행 구조에서 그 두 항이 모두 화력에 비례해 **0으로 수축한다.** 첫째, 창 상한 18은 표준 빌드 한 사격(10피해)의 두 번 분량이라 창 하나를 채우는 데 0.6s면 끝나고, 상한은 "즉사 방지"만 할 뿐 시간을 만들지 않는다. 둘째, 닫힘 시간인 배기 2.6s가 `take_damage` 호출마다 0.3s씩 깎이는데 오연사는 호출을 사격당 5회 만들어 배기가 6배속으로 돌아 0.37~0.67s가 된다. 즉 "쏘면 빨리 끝나는 창"은 화력이 셀수록 닫힘 시간까지 비례해 사라지는 구조라, 정직한 하한의 두 변수(창 채우기 시간·닫힘 시간)를 둘 다 플레이어 화력이 결정하게 만들었다. 결과로 빌드 간 격차(6티어 15.6s vs 만렙 14.4s)는 1초 남짓이고, 남는 14s 중 10.8s는 자폭 2회·freeze 3회의 무적 연출이며 보스의 실제 행동 시간은 2초 안쪽이라 스윕·미사일·증원이 단 한 번도 발동할 수 없다. 08-25 벤치가 22~34s를 보고한 것은 간격당 1회 호출 모델이 다발 탄의 배기 단축을 빠뜨린 결과이며, 실제 표준 빌드의 하한은 근접 14s · 정상 교전 거리(중앙 1발)에서도 24s로 목표 60~90s의 1/4 이하다. 배기 빈도 재상향(최후 수단) 없이 하한을 되찾으려면 닫힘 시간이 피격으로 줄지 않아야 하고(14-1 덮개처럼 고정, 또는 단축을 사격 단위·상한부로 묶기), 창 상한이 한 사격분보다 커야 하며, 고정 연출 10.8s를 하한에 포함해 계산하는 벤치로 갱신해야 한다(다발 탄을 사격당 k회 호출로 모델링).

## 미확인 사항
- 실기기에서 오연사 5발이 정확히 같은 물리 틱에 충돌하는지(각도 차로 1틱 이내 어긋날 수 있음 · 결과 차이는 0.02s 수준).
- 실플레이의 실제 명중 분포(1/5~5/5 중 어디인지)는 봇·리플레이 계측이 없어 미확인. 위 표는 상·하한을 모두 제공.
- 구 6티어 빌드는 `GameState.skills[...]` 직접 대입(bdcb9dd 530~532행)이라 hp 즉시 효과 없음 · 화력 계산엔 영향 없음.


# ===== A3 =====


# 임무 A3 · SENTINEL 자동 점검 자산 조사 + `tools/SentinelAudit.gd` 설계안

읽은 파일: `tools/README.md` · `tools/BossTimeBench.gd`(71줄) · `tools/RuleSmoke.gd`(724줄) · `tools/VerifyShots.gd` · `tools/InvariantSweep.gd` · `tools/BootSweep.gd` · `tools/TrapSweep.gd` · `tools/JumpReachSweep.gd` · `scripts/BotRunner.gd`(179줄) · `scripts/BotDriver.gd`(493줄) · `scripts/BossSentinel.gd`(954줄 전체) · `scripts/Stage.gd` 6730~7260 · 10252~10430 · 10585~10660 · 11290~11300 · `scripts/Player.gd`(상수·_try_attack·_spawn_bullet·take_hit) · `scripts/Bullet.gd` · `scripts/Grenade.gd` · `scripts/SteamVent.gd` · `scripts/ElectricArc.gd` · `scripts/FallingDebris.gd` · `scripts/Enemy.gd`(take_damage·_die) · `scripts/GameState.gd`(start_main_game·add_skill·profile 게이트) · `scripts/Settings.gd` 513~553 · `scripts/MapData.gd` 1254~1312(_lab) · `docs/design/known_issues.md` 해당 항목 · `docs/design/sentinel_rework.md` §8 · `docs/design/final_boss_rework.md` §8·§10 · `docs/design/balance_framework.md` §2.

실행 확인: `Godot_v4.6.1-stable_win64_console.exe --headless --path . --audio-driver Dummy tools/boss_time_bench.tscn` 을 HEAD에서 돌려 `[BENCH] 기본 33.9s · 연사 25.6s · 고화력 24.0s · 만렙 근사 22.4s · DONE` (08-25 기록과 동일) 을 재현했다. 부팅 절차가 현재도 살아 있고, 헤드리스 카메라 backtrace(BossTimeBench.gd:39 지점)가 찍혀도 `stage.boss` 는 정상 생성된다.

---

## 0. 조사에서 드러난 핵심 사실 (하니스 설계의 전제)

1. **BossTimeBench의 화력 모델은 사용자 ② 관찰("맞을수록 배기 단축")을 구조적으로 못 본다.**
   `BossTimeBench.gd:66~68` 은 `interval` 마다 `take_damage(dmg, 0)` **1회** 호출이다. 그러나 `BossSentinel.gd:607~610` 은 배기 중 **피격 1발당** `vent_t -= VENT_HIT_SHAVE(0.3)` 이고, 표준 빌드(multishot3)는 `Player.gd:545~552` 에 따라 **한 방아쇠에 탄 5발**이다. 즉 한 번 사격이 배기를 1.5s 깎는다. `VENT_DURATION 2.6s`(`:38`)는 두 번 사격(0.294s 간격 · `Player.gd:522` ATTACK_COOLDOWN 0.42 × 0.70)에 사실상 끝난다. 새 하니스는 **탄 1발 = take_damage 1회**로 넣어야 한다.
2. **표준 빌드에서 실제 보스 수치** (`Stage.gd:6762~6764` bonus = min((3+3+2)×2, 16) = 16 · `BossSentinel.gd:584~590`): max_hp 68 · P2 임계 47 · P3 임계 24 · 자폭 임계 8(`HP_SELF_DESTRUCT` 절대값) · 창당 상한 cap = max(4, ceil(68/3.8)) = **18** · 재점화 HP = ceil(68×0.18) = 13. 공중 살보(glide3 중앙탄 +1 · `Player.gd:575~577`) = 2+2+3+2+2 = **11/0.294s**.
3. **자폭 피해 판정**은 `BossSentinel.gd:884~900` `_detonate()` 한 곳: 플레이어와의 거리 d · d < 280 → 3 · 280~700 선형(round) · ≥ 700 → 0. 자폭 중 보스는 `_self_destruct_motion`(`:349~366`)으로 x는 플레이어 쪽 50px/s, y는 가속 90px/s²로 추락(1190 클램프). 첫 자폭은 위장(`:920~922` `_reignite`) · 피해·시각은 진짜와 동일하므로 **치명성 측정은 1차(위장) 자폭에서 하면 씬 전환 위험 없이 된다.**
4. **씬 전환 차단기**: `Stage._trigger_stage_clear`(`:10308~10318`)는 `GameState.playground_active == true` 이면 `_show_playground_clear_msg()` 후 return → 보스 진짜 사망 뒤에도 씬이 바뀌지 않는다. BotRunner(`:85`)도 같은 플래그를 쓴다. 단 `_on_boss_killed`(`:7144`) → `_play_sentinel_reveal` 컷씬(StoryDialogue · 트리 pause)은 그대로 타므로, 진짜 자폭까지 가는 케이스는 사전에 `boss.killed.disconnect(stage._on_boss_killed)` 로 끊는다.
5. **기믹 카운트용 훅이 이미 전부 있다**: 시그널 `vent_started`·`sweep_telegraphed`·`phase_changed`·`self_destruct_started`·`self_destruct_disarmed`·`overheat_stalled`(`BossSentinel.gd:9~15`) · 그룹 `steam_vent`(`SteamVent.gd:34`) · `falling_debris`(`FallingDebris.gd:52`) · 배열 `boss.summoned_minions`(`:131`) · `boss._debris_nodes`(`:143`) · `stage._boss_facility_nodes`(`Stage.gd:6852`). ElectricArc 는 그룹이 없고 `_t`/`_cycle_t()` 공개 상태로만 읽는다(`ElectricArc.gd:42~48`).
6. **known_issues 701~712 "헤드리스에서 `_build_camera` 가 `_ready` 를 중단시킨다"는 현재와 상충**: `_spawn_enemies`(`Stage.gd:154`)는 `_build_camera`(`:153`) 뒤인데 BossTimeBench·BootSweep 61/0 이 헤드리스로 boss·player 를 찾는다. 오래된 항목으로 보인다(미확인: 언제 해소됐는지는 추적 안 했다). 하니스 설계에서는 무시해도 되지만, 체크리스트엔 "backtrace는 찍히나 진행은 된다"로 적는다.

---

## 1. 재사용할 기존 자산

| 자산 | 위치 | 재사용 방식 |
|---|---|---|
| 부팅 절차 | `BossTimeBench.gd:30~52` · `RuleSmoke.gd:37~55 _boot` | `start_main_game` → `player_level 99`(레벨업 pause 차단) → `seen_enemies` 8종(도감 카드 pause 차단) → `current_stage 8` → `record_route_choice(route_lab)` → `stage.tscn` 인스턴스 → 40 process_frame → `stage.get("boss")` |
| 인트로 우회 | `BossTimeBench.gd:47~48` (`intro_hold=false` + `_boss_intro_skip=true`) 또는 `RuleSmoke.gd:589~591` (`GameState.boss_intro_seen_run = true` 사전 세팅 → `_play_boss_intro` `:6960~6967` 이 즉시 return) | **후자 권장**: 레터박스·BGM seek 경로 자체를 안 탄다 |
| 플레이어 보호 | `clear_protect = true`(`Player.gd:809`) | (a)(b)(d) 에서 켠다 · (c) 치명성 측정 구간에서만 끈다 |
| 하니스 의무 플래그 | `GameState.persist_blocked = true`(README 규칙) | `_ready` 첫 줄 |
| PASS/FAIL·종료 코드 | `RuleSmoke.gd:32~35 _check` · `:74~75 quit(0/1)` · 감시견 `:60~62` | 그대로 복사 |
| 시간 대기 규칙 | known_issues 985~990 · README | `create_timer`(게임 시간) · 상태 폴링 · 프레임 루프는 초기화 대기만 |
| 표준 빌드 정의 | `Settings.gd:531~549 standard_build_lv18`(17픽 · `add_skill` 경유) | 하니스에 **같은 배열을 복사하지 말고** `Settings` 스크립트에서 읽을 수 없으므로(지역 변수) 한 곳으로 승격 권장: `GameState.STANDARD_BUILD_LV18: Array` 상수로 옮기고 Settings·하니스가 둘 다 참조(미승격 시 복제 드리프트 위험) |
| 봇 입력 주입 | `BotDriver.gd:475~480 Input.action_press/release` · `_release_all :667~670` | (c)(ii) 도주 시뮬레이션에 필요한 최소 부분만 차용(BotDriver 자체는 보스전 내비가 없어 부적합) |
| 적 상태 읽기 | `BotRunner._alive_enemies :174~179` | (d) 생존 수 |

---

## 2. `tools/SentinelAudit.gd` + `tools/sentinel_audit.tscn` 설계

### 2.1 씬
`boss_time_bench.tscn` 과 동일 골격: `[node name="SentinelAudit" type="Node"] script = res://tools/SentinelAudit.gd`. 실행: `godot --headless --path . --audio-driver Dummy tools/sentinel_audit.tscn` (종료 코드 0 = 전부 PASS · 1 = FAIL 있음 · 2 = 감시견).

### 2.2 상수(목표값 · 한 곳에 모아 튜닝 시 여기만 고친다)
```gdscript
const BUILDS: Array = [
	{"label": "standard_lv18", "picks": GameState.STANDARD_BUILD_LV18, "level": 18},   # 검증 직행과 동일
	{"label": "weak_6tier",    "picks": ["fire_boost","fire_boost","multishot","multishot","glide","hp"], "level": 18},  # 09-11 사용자 실플레이 당시 빌드 근사
	{"label": "base",          "picks": [], "level": 1},
]
const AIRBORNE_SALVO: bool = true        # 하한 = 최대 화력 가정(glide3 중앙탄 +1)
const USE_GRENADE: bool = true           # explosive 보유 빌드는 get_skill_cd_max 주기로 Grenade.damage 추가
const TIME_CAP: float = 240.0
# (a) 체류 시간 하한 · sentinel_rework §8 목표 60~90s의 하한은 실플레이가 만들지만,
#     전 시간 명중 하한이 이 밑이면 "하한 장치(배기)가 작동 안 함"으로 본다.
const MIN_TOTAL_TO_ALARM: float = 40.0   # 첫 자폭 경보까지(표준 빌드) · 현 예측 ~10s
const MIN_PHASE_S: Dictionary = {1: 8.0, 2: 12.0, 3: 10.0}   # 페이즈별 체류 하한(경보 전)
# (b) 기믹 노출 하한 · 자폭 경보 전에 최소 한 번은 "본다"
const MIN_SWEEPS: int = 2
const MIN_STEAM_BURSTS: int = 3          # 분출구 2기 합
const MIN_ARC_BURSTS: int = 2
const MIN_DEBRIS_FALLS: int = 1
const MIN_VENTS: int = 3                 # 08-25 설계값 "~3회"
const MAX_VENTS: int = 5                 # ⓖ 재상향 지적 재발 방지 상한
const MIN_VENT_EFFECTIVE_S: float = 1.2  # 배기 1회 실효 길이(표준 빌드 피격 단축 반영) · 현 예측 ~0.6s
# (c) 자폭 치명성
const EXPECT_DMG_STAND: int = 2          # 제자리 ≥ 2
const EXPECT_DMG_FLEE: int = 0           # 0.6s 반응 + 최고 속도 도주 = 0 (회피 가능해야 한다)
const EXPECT_DMG_DECK: int = 1           # 데크 2단 대기 ≥ 1 (상층이 안전지대가 아니어야 한다)
# (d) 증원
const MIN_MINIONS_SPAWNED: int = 4       # P2 2 + P3 2 + 배기 증원
const MAX_MINION_SPAWN_DIST: float = 900.0   # 스폰 시 플레이어와 거리 상한(구석 방치 감시 · 클램프 160~2040)
const MIN_MINION_APPROACH: float = 300.0     # 생존 중 최소 접근 거리가 이 밑으로 한 번은 내려와야 "의미 있는 압박"
```
수치는 목표값 제안이다. 특히 `MIN_TOTAL_TO_ALARM 40` 은 §8 "60~90s" 에서 회피·이동 몫을 뺀 추정이지 확정값이 아니다 · 사용자 확정 후 고정.

### 2.3 함수 단위 설계

**공통 · 부팅/정리**
- `_ready()`: `persist_blocked = true` → 감시견 `create_timer(600)` → `for b in BUILDS: await _audit_build(b)` → `_cases_c()` (빌드 무관) → 요약 print → `quit(0/1)`.
- `_apply_build(b: Dictionary)`: `GameState.skills = STARTING_SKILLS.duplicate()` · `player_max_hp = 3` · `overflow_hp_bonus = 0` → `for pick: add_skill(pick)` (Settings.gd:549와 동일 경로) → `player_level = 99` (레벨업 pause 차단 · 보스 HP 보너스는 레벨이 아니라 티어 합이라 영향 없음 `Stage.gd:6763`) → `player_hp = effective_max_hp()`.
- `_boot_lab(phase_reached: int = 0) -> Node`: RuleSmoke `_boot` 복사 + `GameState.boss_intro_seen_run = true` · `GameState.boss_phase_reached = phase_reached` · `GameState.playground_active = true`(씬 전환 차단 + 습관 프로필 제외 `GameState.gd:1676~1679`) → stage 인스턴스 → `get_tree().paused = false` 명시 → 40 process_frame → `boss = stage.get("boss")` null 이면 FAIL 후 반환 → `p.clear_protect = true` → 10 process_frame(`restore_phase` 의 deferred 소환 완료 대기).
- `_teardown(stage)`: `paused=false` · `time_scale=1.0` · `restrict_combat_input=false` · `boss_phase_reached = 0` · `playground_active=false` · `queue_free` · 2 process_frame (BossTimeBench :63~69 와 동일).

**(a) 체류 시간 하한 · `_audit_dwell(build) -> Dictionary`**
- 화력 표본 `_sample_salvo(p: Node) -> Array[int]`: `p.set("attack_cd", 0.0)` → (AIRBORNE_SALVO 면 `p.global_position.y -= 40; p.velocity = Vector2(0,-50)` 후 1 physics_frame 으로 `is_on_floor()==false` 확보) → `GameState.restrict_combat_input=false` → `p.call("_try_attack")` → 직후 `stage.get_children()` 에서 `Bullet` 인스턴스를 모아 `b.damage` 를 읽고 전부 `queue_free` → 반환. 이렇게 하면 **Player.gd:558~577 의 실제 피해 산식과 탄 수를 그대로 읽는다**(하니스에 티어 표를 복제하지 않는다). 주기 = `p.call("get_attack_cd_max")`(`Player.gd:521`). 수류탄은 `Grenade.damage` 기본값(`Grenade.gd:15` = 2)·주기 `p.call("get_skill_cd_max")`(T2 = 3.0) · 보스 단일 대상이라 `take_damage(2, 0)` 1회.
  - 간격/피해 파라미터 모델(BossTimeBench 방식)과의 차이: 탄 수를 살려 `VENT_HIT_SHAVE` 누적을 정확히 재현한다는 점 하나. 다발 빌드에서 이 차이가 결과를 지배한다(0절 1항). 결론: **실제 GameState 스킬 세팅 + Player 에서 살보를 표본 추출하는 방식이 맞다.** `_try_attack` 이 `SfxPlayer.play`·`profile_note_shot`(playground_active 로 게이트) 을 부르지만 무해.
- 루프(물리 프레임 누적 · BossTimeBench :54~62 와 동일): `while not alarm and t < TIME_CAP: await physics_frame; t += dt; acc += dt; if acc >= cd: for d in salvo: boss.take_damage(d, 1)` · 수류탄도 자기 acc. 매 프레임 `phase_t[boss.phase] += dt` · `if boss.vent_t > 0: vent_t_total += dt` · `if boss.phase_freeze_t > 0: freeze_total += dt` · `if boss.stall_t > 0: stall_total += dt`.
- 종료 조건 = `self_destruct_started` 1회째(`alarm_t`). 경보 뒤 3.6s 위장 자폭 → `self_destruct_disarmed` → 재점화 후 계속 때려 2회째 경보(`alarm2_t`)까지 재면 전체 하한 = `alarm2_t + 3.6`. 2회째 경보 전에 `boss.killed.disconnect(stage._on_boss_killed)` 해 두고 `_die` 까지 가게 하거나, 경보에서 멈추고 teardown(권장: 멈춤 · 사망 연출 불필요).
- 산출: `{alarm_t, alarm2_t, phase_t{1,2,3}, vents, vent_t_total, vent_avg = vent_t_total/vents, freeze_total, shots, salvo}`.
- 판정: `alarm_t >= MIN_TOTAL_TO_ALARM` · 각 `phase_t[k] >= MIN_PHASE_S[k]` · `vent_avg >= MIN_VENT_EFFECTIVE_S` · `MIN_VENTS <= vents <= MAX_VENTS`.
- 정직한 수학 검산(메모리 dwell-time-honest-math): 창 수 N = ceil((max_hp - 8)/cap) 을 print 하고, `alarm_t` 와 "N × (살보 수 × cd) + (N-1) × vent_avg + freeze 2.4" 의 합을 나란히 찍어 하한이 어디서 새는지 보인다.

**(b) 기믹 노출 횟수 · (a) 루프에 계측기를 붙여 같은 런에서 센다 · `_attach_counters(stage, boss)`**
- 데크 스윕: `boss.sweep_telegraphed.connect(func(): c.sweeps += 1)` (예고 = 노출 1회 · `BossSentinel.gd:463`). 관통 도달 여부는 별도로 `_sweep_state` 가 1→2 로 바뀌는 프레임을 세어 `sweep_dashes` (예고가 배기/전환에 취소된 수 = sweeps - dashes).
- 배기: `boss.vent_started.connect(...)` (`:724`) · 실효 길이는 (a) 의 `vent_t_total`.
- 증기 분출 사이클: 시그널이 없다 → 매 물리 프레임 `for v in get_nodes_in_group("steam_vent"): var b = v.is_bursting()` 의 **false→true 에지**를 노드 인스턴스별로 센다(`SteamVent.gd:28~30` · PERIOD 3.2s). 시설은 `phase_changed(2)` 의 deferred 소환 뒤에 생기므로 그룹을 매 프레임 다시 읽는다.
- 방전 아크 활성 수: 그룹 없음 → `stage.get("_boss_facility_nodes")` 중 `ElectricArc` 인스턴스에 대해 `_cycle_t() >= IDLE_DUR + TELE_DUR`(`ElectricArc.gd:45~48` · 1.9+0.8) 의 false→true 에지 카운트. 상수는 `ElectricArc.IDLE_DUR` 등 클래스 상수로 읽는다(복제 금지).
- P3 잔해 낙하 수: `boss.get("_debris_nodes")` 각 노드의 `_state` 가 `S.FALL`(=2 로 추정 · `FallingDebris.gd:36` enum 순서 미확인 → `fd.get("_state") == fd.S.FALL` 처럼 스크립트 enum 참조로 쓴다)로 바뀌는 에지 수 = `debris_falls`. 예고만 센 수는 `S.TELE` 에지.
- 실속: `overheat_stalled` 카운트(전 시간 명중 모델에선 0이 정상 · 참고치).
- 판정: `sweeps >= MIN_SWEEPS` · `steam_bursts >= MIN_STEAM_BURSTS` · `arc_bursts >= MIN_ARC_BURSTS` · `debris_falls >= MIN_DEBRIS_FALLS` · 전부 **첫 경보 전까지**.

**(c) 자폭 치명성 · `_audit_detonation() -> void` (빌드 무관 · 표준 빌드로 1회 부팅 · 3 시나리오 각각 새 부팅)**
- 준비: `_boot_lab(3)` (`boss_phase_reached=3` → `restore_phase(3)` · HP 24 · 시설·잔해 복원) → 모든 위협 제거: `for m in boss.summoned_minions: m.set("harmless", true)` · `stage.call("_clear_facility_hazards")` · `for fd in boss._debris_nodes: fd.queue_free()`; `_debris_nodes.clear()` → 이제 플레이어를 때릴 수 있는 것은 자폭만. `p.clear_protect = false` · `p.barrier_ready = false` · `p.invuln = 0` · `GameState.player_hp = effective_max_hp()` (표준 빌드 5 · 최대 피해 3 이라 사망 경로 안 탄다 · 그래도 `stage.death_transition_enabled = false`).
- 플레이어 배치 후 `boss.take_damage(99, 1)` 대신 **`boss.call("_arm_self_destruct")` 직접 호출**(`:841`) · 경보 시점 `boss_pos0`·`p_pos0` 기록. 보스를 경보 시점 위치에 두는 법: P3 호버는 `p.y - 340` 클램프(400~860 · `:427`)라 시나리오마다 보스가 자연히 플레이어 고도 밴드에 와 있게 **1.5s 선행 대기** 후 arm(스윕 중이면 `_cancel_sweep` 가 arm 안에서 호출됨 `:844`).
- 시나리오별 3.6s(`create_timer(3.7)` 게임 시간 · 프레임 수 금지) 동안 매 물리 프레임 `p.invuln = 0; p.barrier_ready = false` 유지:
  - (i) 제자리: 위치 고정(매 프레임 `p.global_position = p_pos0; p.velocity = 0`) · 지면 (1100, 1220) 과 중층 (1290, 960) 두 지점.
  - (ii) 0.6s 반응 뒤 최고 속도 도주: `create_timer(0.6)` 뒤 보스 반대쪽으로 `Input.action_press("move_left"/"move_right")` + 0.56s 마다 `Input.action_press("dash")` 1틱 펄스(BotDriver `_dash_pulse` 방식 · `Player.get_dash_cd_max` 0.56) · 무대 끝(160/2040) 도달 시 정지. 시작점 2종: 중앙 지면 (1100,1220) 과 **구석 지면 (300,1220)** (구석은 도주 거리가 0에 가까워 "벽에 몰리면 맞는다"가 설계 의도인지 판정 대상). 끝나면 `_release_all` 동형으로 액션 전부 release.
  - (iii) 데크 2단 대기: `(1100, 524)` 부근(플랫폼 `MapData.gd:1283` pos (1100,528) 윗면 · 실측 시 `is_on_floor()` 로 확인) 고정.
- 판정 경로: `_detonate`(`:887~900`)가 `p.take_hit(dmg)` → `GameState.damage_player` → `player_hp` 감소. 측정 = `hp_before - GameState.player_hp` · 같은 프레임 `dist = p.global_position.distance_to(boss_pos_at_detonate)` 도 찍어 산식과 대조. 위장 자폭이라 `self_destruct_disarmed` 가 오고 보스는 살아 있다 → teardown.
- 판정: (i) ≥ EXPECT_DMG_STAND · (ii) 중앙 == 0, 구석은 참고치(print 만) · (iii) ≥ EXPECT_DMG_DECK. 부가로 **경보→폭발 동안 플레이어가 이동 가능한 최대 거리**(240×3.0 + 대시 이득)와 `SELF_DESTRUCT_OUTER + 50×3.6` 을 같이 print 해 "도망치면 항상 0"인 구조인지 숫자로 남긴다.

**(d) 증원 유효성 · (a)(b) 런에 `_track_minions(boss, p)` 를 붙인다**
- 매 물리 프레임 `boss.summoned_minions` 를 순회해 `instance_id` 가 새로우면 `{spawn_t, spawn_dist = dist(p), kind = enemy_type, min_dist = INF, alive_t}` 등록 · 살아 있으면(`dead == false` 이고 `is_instance_valid`) `min_dist = min(min_dist, dist)` · `alive_t += dt`. 죽거나 free 되면 `died_t` 기록. (전 시간 명중 모델에선 플레이어가 잡몹을 안 쏘니 생존 시간 = 경보까지 시간이 된다 · 이것은 "보스만 패면 증원이 몇 기 쌓이나"의 측정이고, 표준 빌드가 증원을 처리하는 비용은 별도 런 `--kill-minions` 옵션으로 살보를 잡몹에게 먼저 배분해 재측정.)
- 경보 시점 스냅숏: `alive_at_alarm`, 누적 `spawned`, `VENT_SUMMON_CAP`(4) 도달 횟수(= `_vent_summon` 이 스킵한 배기 수 · `:737` 분기 · 직접 신호가 없으니 "vent_started 수 - 배기 후 summoned_minions 증가 수").
- 판정: `spawned >= MIN_MINIONS_SPAWNED` · 전 개체 `spawn_dist <= MAX_MINION_SPAWN_DIST` · 개체 중 `min_dist <= MIN_MINION_APPROACH` 인 비율 ≥ 50% (드론은 추적형, 순찰은 hunt=true `:824~825` 라 접근해야 정상 · 접근 못 하면 "구석 방치" 재발).

### 2.4 출력 형식
`[AUDIT] PASS|FAIL <항목> <수치>` 줄 + 빌드별 요약 한 줄 `[AUDIT] build=standard_lv18 alarm=%.1fs p1=%.1f p2=%.1f p3=%.1f vents=%d vent_avg=%.2f sweeps=%d steam=%d arc=%d debris=%d minions=%d/%d` · 마지막 `[AUDIT] ALL PASS` 또는 `N FAIL` → `quit(0/1)`. README 표에 한 행 추가.

---

## 3. 실측 전 예측 (하니스가 확인할 가설 · 표준 빌드 · 공중 살보 11/0.294s)

- 창 1: 68→50 (살보 2회 ≈ 0.3s) → 배기 · 살보 2회에 단축돼 ≈ 0.6s 뒤 종료.
- 창 2: 50→32, 47 통과 시 P2 freeze 1.2s(`:658~660`) → 배기 ≈ 0.6s. **P1 체류 ≈ 1s 내외.**
- 창 3: 32→14, 24 통과 시 P3 freeze 1.2s → 배기 ≈ 0.6s.
- 창 4: 14→8 → 경보. **첫 경보까지 ≈ 9~11s**, 그중 freeze 2.4s + 배기 ≈ 1.8s · 실제 사격 노출 ≈ 3s.
- 데크 스윕: `_sweep_cd` 초기 5.0(`:149`) · P2 진입→경보 ≈ 4.5s → **스윕 0회** 예측. 증기 분출(PERIOD 3.2) 1~2회 · 아크(PERIOD 3.6) 1회 · 잔해(첫 낙하 zone1 = P3 진입 +2.2s 예고 +0.9s 낙하 `FallingDebris.gd:55`) 0~1회.
- 배기 3회이지만 **실효 배기 시간 합 ≈ 1.8s** · 08-25 벤치(1발 모델)의 "강제 무적 바닥"보다 훨씬 얇다 → 사용자 ①②③ 전부 수치로 설명된다. ⓖ(배기 빈도 재상향 금지)를 지키려면 지렛대는 **`VENT_HIT_SHAVE` 를 발당이 아니라 "사격 1회당" 또는 "배기당 단축 상한"으로 바꾸는 것**이 첫 후보다(하니스 `vent_avg` 가 그 효과를 직접 잰다). 이 부분은 A3 범위 밖이라 제안만 남긴다.
- 자폭 (iii) 데크 2단: P3 호버 y = max(400, 528-340) = 400 → 3.6s 추락 ≈ 583px → 보스 y ≈ 983, 플레이어 528 → d ≈ 455 → dmg = round(3×(1-(455-280)/420)) = **2** 예측(수평 어긋남 0 가정). (ii) 중앙에서 도주 가능 거리 ≈ 240×3.0 + 대시 이득 ≈ 1300px > 필요 700+180 → **0** 예측 · 구석(300)에서 왼쪽 벽은 140px 뿐이라 오른쏙으로 보스를 지나쳐야 함 → 피해 예측 불가(하니스가 재는 항목).

---

## 4. 헤드리스 함정 체크리스트 (known_issues 인용)

1. **Stage 단독 부팅은 트리 paused 로 남을 수 있다**(known_issues 760~766) → `add_child(stage)` 직후 `get_tree().paused = false` 명시. `Stage._ready:124` 도 풀지만 하니스 쪽 안전망을 둔다.
2. **`--script`/`-s` 모드는 autoload 부재**(783~786) → 반드시 `.tscn` 래퍼로 실행(`tools/*.tscn` 패턴).
3. **새 `class_name` 은 `--import` 선행**(220~224 · 1131~1136) → SentinelAudit 은 `extends Node` 만 쓰고 `class_name` 을 두지 않는다(RuleSmoke·BossTimeBench 와 동일). 보조 클래스가 필요하면 내부 `class` 로.
4. **물리 콜백 중 동기 스폰 = flushing queries**(104~109) → 하니스가 `take_damage` 를 **physics_frame await 직후**(콜백 밖) 에서 호출하므로 보스의 `call_deferred("_summon_minions")`·`_vent_summon` 이 다음 프레임에 돈다 · 카운터는 그래서 **소환 후 1 프레임 지연**을 감안해 `summoned_minions` 를 매 프레임 다시 읽는다. 하니스 자신이 노드를 스폰할 일은 없다.
5. **프레임 수 ≠ 게임 초**(985~990) → 자폭 3.6s·배기 2.6s·선행 대기 전부 `create_timer(초)` · 상태는 폴링.
6. **헤드리스 카메라 backtrace 는 무해**(701~703) · 단 "이후 `_ready` 가 중단된다"(705~712)는 현재 BossTimeBench/BootSweep 결과와 상충 → 무시하되 `stage.get("boss") == null` 이면 즉시 FAIL 출력으로 방어.
7. **하니스 코루틴은 씬 전환에 조용히 죽는다**(912~920) → `playground_active = true`(`_trigger_stage_clear :10313` 차단) + `clear_protect` + (c) 구간은 `death_transition_enabled=false` + 진짜 사망 경로 전 `boss.killed.disconnect(stage._on_boss_killed)`. 도감 카드 pause 는 `seen_enemies` 8종(`"elite"` 포함 · 920 항목).
8. **`player_level = 99`** 로 레벨업 오버레이 pause 차단(BootSweep 주석) · 보스 HP 보너스는 레벨 무관이라 계측 오염 없음.
9. **여러 하니스 동시 실행 금지**(919~920 · user:// 공유) → BossTimeBench 와 같은 시각에 돌리지 않는다.
10. **Input.action_press 는 헤드리스에서 동작**(BotDriver/BotRunner 가 헤드리스 가능) · 터치 주입만 불가(194~198). (c)(ii) 끝에 액션 release 누락 시 다음 케이스가 계속 달린다 → `_release_all` 패턴 필수.
11. **teardown 은 pause·time_scale·restrict_combat_input·boss_phase_reached·playground_active 전부 복원**(BootSweep :39~42 · RuleSmoke :602).

---

## 5. 미확인 · 사용자 결정 필요

- `FallingDebris.S` enum 의 값 순서(IDLE/TELE/FALL/IMPACT 추정) · 구현 시 `fd.S.FALL` 로 참조해 값 의존 제거.
- `MIN_TOTAL_TO_ALARM 40` 등 목표 상수는 제안값 · §8 "60~90s" 중 전 시간 명중 하한에 배정할 비율은 사용자 확정 사항.
- 표준 빌드 배열을 `GameState` 상수로 승격할지(권장) · 안 하면 Settings.gd 와 하니스에 같은 17픽이 두 벌 존재.
- known_issues 701~712 항목의 현재 유효성(헤드리스 `_ready` 중단 주장)은 상충 증거만 확인 · 항목 정정은 별도.



# ===== A4 =====

# 임무 A4 · SENTINEL 보스전 수정 시 제약 목록

출처: `docs/design/known_issues.md`(1184줄 전체), 메모리 디렉터리 18개 .md 전부, `docs/design/sentinel_rework.md` §5~§8, `scripts/BossSentinel.gd` 상수·분기 줄, 세션 로그 08-19~09-11의 SENTINEL 관련 항목. 줄 번호는 2026-09-11 현재 파일 기준.

## 1. 규칙 표 (위반 금지)

| # | 규칙 | 근거 (파일:줄 또는 메모리) | SENTINEL 보스전에 적용하면 뜻하는 바 |
|---|---|---|---|
| 1 | **체류 시간 하한은 체력 스폰지가 아니라 "창당 피해 상한 × 창 수 + 닫힘 시간"으로 정직하게 둔다. 전투 배수·"신중히 간다" 가정 금지. 수치 주장엔 계산식 주석.** | known_issues.md:311~318 · 1180~1184 · 메모리 `dwell-time-honest-math` · session_logs/2026-08-19.md:163~166("lab 확대는 HP가 아니라 창으로") · BossSentinel.gd:37(`VENT_DIVISOR 3.8`)·38(`VENT_DURATION 2.6`)·614~627 | HP_MAX 52(:22) 상향으로 길이를 벌면 "평소와 같음"으로 반려된다. 시간을 늘리려면 창 수·창당 상한·닫힘 시간(배기)을 식으로 세우고, BossTimeBench 하한(08-25 실측 22.4~33.9s)으로 검증한다. 17픽 빌드에서는 창당 상한이 곧 창 길이이므로 "창 = 몇 초"를 실제 DPS로 계산해 적어야 한다. |
| 2 | **창이 가득 찬 뒤의 타격도 전이(배기)를 걸어야 한다 · 페이즈 freeze와 겹쳐 보류되면 영구 무적 데드락.** | known_issues.md:904~909 · BossSentinel.gd:617~624(`allowed <= 0` 분기에서 `_enter_vent()`) | 배기·덮개 문법을 손대면 `allowed<=0` 분기와 `phase_freeze_t` 게이트(:648)를 함께 보고, 하니스로 "창 가득 + 배기 없음" 상태가 안 남는지 단언한다. `vent_t` 바닥 0.05 클램프(:608)도 같은 이유로 유지. |
| 3 | **배기 빈도 단순 재상향은 "과열 패턴만 잦고 귀찮다" 지적 재발 = 최후 수단.** | sentinel_rework.md §8 :83~112(특히 :112) · session_logs/2026-08-25.md:76 · known_issues.md:1180~1184 | "앞 페이즈가 쑥 지나감"을 배기 5회 복귀로 풀지 않는다. 허용된 지렛대 순서는 §8 기록대로 ① 분모 3.8→4.2(소폭) ② P3 스윕 주기 5.2→4.2 ③ 그 다음에야 빈도. 대신 "창 안에서 할 일"(회피 부하·상호작용)을 늘려 시간이 명중률 하락에서 나오게 한다. |
| 4 | **배기 중 피격 시 배출 단축(VENT_HIT_SHAVE)은 사용자 요청("버려지는 시간")으로 들어간 것 · 제거·역전은 의도 설명 후 결정.** | session_logs/2026-08-20.md:144~149 · BossSentinel.gd:42·606~610 · 메모리 `explain-intent-before-replacing` | 사용자가 09-11에 "요상한 컨셉"이라 했어도 그것은 의도 설명 요청이다. ① 원 의도(대기 시간 제거) ② 왜 지금은 P1을 무의미하게 만드는지(17픽 화력이면 배기가 0.7s 미만으로 사라짐) ③ 발전안 2개 이상+추천을 내고 결정받은 뒤 건드린다. |
| 5 | **보스 페이즈는 "기존 유닛 재활용 + 수치 상향"이 아니라 룰 변화여야 하고, 만렙 빌드 기준으로 설계한다. 보스체는 체력바 + 피격 가능 상태 표시 필수. Bullet·Grenade 데미지 경로 체크리스트.** | known_issues.md:352~364 · 메모리 `named-effect-standard` 항목 2·3 | 드론·순찰 소환 수를 늘리는 식(⑤ 지적)은 반려 유형. 소환은 "사선 분산·목표형 조건" 같은 룰 역할이 있어야 하며, 17픽(fire_boost3·multishot3·explosive2) 기준으로 무력화되지 않는지 먼저 계산. 새 피격 대상·덮개를 추가하면 `boss_hittable`/enemy 분기·체력바·실탄 충돌 검증까지. |
| 6 | **명명 연출은 표준 기법 수준으로(글리치 = 셰이더·변위·RGB 분리). 토큰 흉내·라벨 흔들기 반려. 레퍼런스 게임은 실물 스크린샷 실측.** | known_issues.md:366~370 · 957~963 · 메모리 `named-effect-standard` · Stage.gd:7221~7224(`_boss_glitch_flash`) | "자폭이 시시하다"(④)를 화면 흔들기·라벨 점멸로 때우면 반려. 자폭 연출은 충격파·잔해·사운드·카메라 킥 등 관용 문법을 갖추되 규칙 7 한도 안에서. |
| 7 | **광과민: 초당 3회 이상 고대비 밝기 교차 금지, 넓은 면적 글로우 맥동은 ±5% 내·느리게, `GameState.screen_fx_enabled` 존중.** | known_issues.md:372~377 · 754~758 · GameState.gd:237 · Stage.gd:4506·7224·7907(screen_fx 게이트 선례) | 자폭 카운트다운(SELF_DESTRUCT_TIME 3.6, :57)·스윕 예고(날개 점멸)·과열 글로우를 강화할 때 스트로브 금지. 풀스크린 연출은 `screen_fx_enabled` 분기 + pause 중 자기 정리(PROCESS_MODE_ALWAYS·빨리감기) 필수. |
| 8 | **플레이어 노출 문구: 설계 조어 금지, 화면에 그려진 것만 지칭, VEIL = 전술 AI 보고체 합쇼체, "-어요" 연속 2줄 금지, 커밋 전 무맥락 서브에이전트 검수 의무 + 금지어 grep + 대사집 동기.** | CLAUDE.md 대사 검수 루틴 · known_issues.md:281~291 · 328~334 · 880~885 · 925~932 · 메모리 `korean-dialogue-register`·`player-facing-plain-words` | 배기 라벨·자폭 경고·VEIL 해설을 바꾸면 "과부하·격벽·실체화" 류 내부 용어 금지. 화면 목록(보스 몸체 주황 발광·흰 증기·데크·경로선)을 뽑아 서브에이전트 검수 PASS를 커밋 본문에 남긴다. EN 병기. |
| 9 | **구조/스토리 비트는 StoryDialogue 컷씬, 전투 조언은 자막. "적만 멈춤 유예"·흐르는 자막 설명은 반려됨.** | known_issues.md:297~309 | 페이즈 전환·자폭 개시 같은 비트 설명을 자막으로 길게 흘리지 않는다. 자폭 단계를 강화할 때 "설명 읽을 시간"을 적 정지로 만들지 않는다. |
| 10 | **보스전 사망 = 도달 페이즈 재시작 유지(`boss_phase_reached` · `restore_phase`). 재개 판정은 `death_restart_in_place` 플래그만, route_id로 판정 금지.** | known_issues.md:1011~1020 · GameState.gd:149·902~913 · Death.gd:114~130 · BossSentinel.gd:695~704 · Stage.gd:6767~6768·6836·7145 · session_logs/2026-09-03.md:46 | 페이즈 구조(HP_PHASE2 36 / HP_PHASE3 19, :23~24)나 페이즈 번호 체계를 바꾸면 `restore_phase`가 소환·틴트·시설까지 복원하는지, 클리어 시 `boss_phase_reached = 0`(Stage.gd:7145) 해제 경계가 유지되는지 같은 커밋에서 확인. InvariantSweep "보스방 밖 사망 = 플래그 꺼짐" 단언 유지. |
| 11 | **스토리 모드(`story_simplified` · HP 8)는 단순 유지.** | BossSentinel.gd:26·28·117·186~187·302·310·585·614·633·640·696 | 새 기믹(덮개·스윕·소환 변경)은 전부 `not story_simplified` 게이트 뒤에. 스토리 HP 8 / 자폭 2 임계는 건드리지 않는다. |
| 12 | **물리 콜백(take_damage·body_entered) 안 동기 스폰 금지 · `call_deferred` 또는 `CONNECT_DEFERRED`.** | known_issues.md:104~109 · BossSentinel.gd:680·704·727(`call_deferred("_summon_minions"/"_vent_summon")`) · session_logs/2026-08-20.md:14 | 소환 로직을 재작성해도 take_damage → 스폰 경로는 deferred 유지. "피격 반응으로 뭔가를 낳는" 새 구조(자폭 파편·덮개 파열 등)도 같은 함정을 기본으로 의심. |
| 13 | **이동체(보스) 기준 상대 오프셋 스폰은 아레나 경계로 클램프 · 소환수가 구석에 끼지 않게 hunt 모드.** | known_issues.md:482~485 · BossSentinel.gd:105(`SUMMON_OFFSET_X 760`)·85(`HOVER_RANGE_X 200~2000`) · session_logs/2026-08-14.md:100 | 소환 위치·수를 바꾸면 lab 2200 폭 기준 최악 위치(보스가 한쪽 끝)에서 스폰점을 좌표로 확인. 소환이 "의미 있는지"(⑤)를 묻기 전에 실제 도달 여부(감지 범위·경로 솔리드)를 확인해야 한다(known_issues.md:554~561 농성 맵 동형). |
| 14 | **pause / `Engine.time_scale` carry 금지 · 연출 체인 중 모달(도감·레벨업)이 뜨면 pausable 타이머 동결 · 메뉴 씬은 `_ready`에서 paused=false + time_scale 1.0.** | known_issues.md:742~758 · 1153~1165 · 메모리 project-runtime-safety 참조 | 자폭 연출·페이즈 전환 정지에 time_scale 감속이나 pause를 쓰면 해제 안전판을 같은 커밋에 둔다. 보스 소환수가 도감 첫 조우 카드를 띄워 체인을 멈추지 않는지(보스 목표물은 도감 조우 제외 원칙) 확인. |
| 15 | **지속 틴트는 `visual.modulate`/`self_modulate`에 걸지 말 것 · 피격 플래시가 흰색으로 덮어쓴다. 별도 자식 노드(`_HeatGlow`)로.** | known_issues.md:379~386 · BossSentinel.gd:156~170(`_HeatGlow` 주석 "modulate 틴트는 피격 플래시·페이즈 틴트가 덮어쓰므로 별도 자식") · :654~656(`_flash_hit` modulate) · :675~677·703(페이즈 `self_modulate`) | 과열·자폭 예열 시각을 강화할 때 modulate에 얹지 말고 `_HeatGlow`류 자식 노드 또는 ADD 블렌드 오버레이(known_issues.md:619~622)로. 현재 페이즈 틴트는 self_modulate, 피격은 modulate로 분리돼 있으니 그 분리를 깨지 않는다. |
| 16 | **시각(Visual scale)과 피격 판정(CollisionShape)은 따로 · 크기 바꾸면 둘 다. 소환 드론 콜리전은 Stage·BossSentinel 두 곳 중복 정의.** | known_issues.md:521~527 | 자폭 연출용으로 보스를 키우거나 소환수 크기를 바꾸면 `_spawn_minion`과 Stage `_spawn_enemy` 콜리전을 같은 비율로. |
| 17 | **"enemy" 그룹을 도는 데미지 루프는 `enemy_type == null` 게이트 · 보스가 자기 해저드(잔해·증기)에 맞지 않게. `bool(null)` 금지.** | known_issues.md:114~127 · session_logs/2026-08-20.md:139~143 | 자폭 충격파·낙석·신규 해저드가 BossSentinel을 스캔하지 않도록. 하니스는 창모드 부팅까지(import 캐시가 놓침). |
| 18 | **보스가 그린/소환한 장애물을 레이어 1에 두면 제 탄이 찢는다 · 전용 레이어(8).** | known_issues.md:1123~1129 | SENTINEL에 벽·덮개·차폐물을 추가하면 레이어 8 계열로. `hit_by_bullet` 계약은 발사 주체를 구분 못 한다. |
| 19 | **해저드 판정은 렌더 진행(reach)과 동기 · 주기 해저드의 즉시 리셋은 점프 연타로 무효화 · 표시 사거리 = 실제 사거리.** | known_issues.md:934~938 · 342~345 · 456~461 | 자폭 반경(SELF_DESTRUCT_INNER 280 / OUTER 700, :58~59)을 키우거나 충격파를 만들면 화면에 그려진 반경 = 피해 반경. 누적형 게이지는 이탈 시 감쇠로. |
| 20 | **바닥 함정·지형은 주 동선과 교차해야 의미가 있다 · 드론형 보스 + 상층 발판 플레이어면 바닥 함정 무의미. 지형 요소마다 "여기 서는 적이 있는가".** | known_issues.md:420~423 · 887~890 · sentinel_rework.md §8 ⓐ(:83~92) · 메모리 `no-vertical-stripe-habit` | "함정 기믹을 느끼기도 전에"(③)를 풀 때 증기·아크를 지면에 더 깔아선 안 된다. 플레이어가 실제로 서는 데크 고도(668/528)와 고도 추적 밴드(TRACK_OFFSET_Y 340, HOVER_Y_MIN/MAX 400~860, :91~93)에 교차하도록 좌표로 확인. |
| 21 | **배경·목표물에 등간격 수직 기둥 반복 금지 · 페이즈마다 실루엣 어휘 변경 · 무릎 높이 솔리드 금지.** | known_issues.md:320~326 · 메모리 `no-vertical-stripe-habit` | 격납고 배경에 수직 격자를 되살리지 않는다(08-25에 폐지). 새 페이즈 목표물을 만들면 마스트형 금지. |
| 22 | **적 배치·소환 규칙을 바꿀 때 "플레이어가 그 창 안에 핵심 동사를 수행할 수 있는가"를 이동 속도 × 창 길이 ≥ 거리로 먼저 계산.** | known_issues.md:1057~1064 | 배기 창·덮개 창을 짧게 하거나 보스를 멀리 보내면 17픽 빌드라도 사격 가능 시간을 계산. 캠핑 억제는 "동사를 남기는" 수단(스윕·낙하 잔해)으로. |
| 23 | **증기 유인 실속(stall)은 관찰 유지 · "존재감 없으면 강화/철회" 결정 보류 상태.** | session_logs/2026-08-25.md:(결정 사항 "증기 유인 기믹은 관찰 유지") · BossSentinel.gd:53~55·310 | 실속을 지우거나 핵심 축으로 승격하려면 의도 설명 + 사용자 결정. 실속 중엔 창당 상한을 안 거친다(:614)는 현 계약을 기억. |
| 24 | **같은 유형 오류는 전수 스윕 · 지적된 한 지점만 고치지 않는다. 반복 지적은 화면 기준으로 재검증.** | known_issues.md:40~45 · 814~819 · 1167~1172 · 메모리 `same-type-error-sweep`·`repeated-report-recheck-onscreen` | "P1이 무의미"를 고치면 P2·P3·자폭 단계도 같은 계산(17픽 DPS ÷ 창 상한)으로 전수 점검. "자폭이 아무 피해 없다"는 실제 반경·추적 속도(:62)·플레이어 위치로 좌표 검증 후 판단. |
| 25 | **검증 부담 상한: 튜닝값은 추천값으로 닫고 카드는 설계 판단만(상한 6장) · 직행 경로 없는 항목은 카드 금지 · 디버그 표준 빌드는 실제 진행 API로 17픽.** | known_issues.md:1142~1149 · 1174~1178 · 메모리 `verification-burden-limit` | 사용자 ⑥("자동 점검 방법")의 답은 BossTimeBench·RuleSmoke 확장(17픽 빌드로 시간 하한·배기 횟수·자폭 피해 단언)이어야 하고, 실플레이 카드는 "SENTINEL 한 판" 1장으로. |
| 26 | **설계 제안의 근거 시스템은 "지금도 존재하는지" grep + 최신 세션 로그로 확인.** | known_issues.md:21~27 | 예: "덮개(dome)"는 Enemy.dome_*에만 있고 BossSentinel엔 배기 문법 · 둘을 통일하려면 코드 실존부터 확인. |
| 27 | **em dash 금지 · 커밋은 작게, 테스트 대상 코드는 push, 문서만은 모아서.** | 메모리 `no-em-dash`·`push-only-when-important` | 보스 수정 커밋은 기능 단위로 끊고 바로 push(사용자 실플레이 필요). |

## 2. 과거에 이미 시도했다가 철회·반려·기각된 것 (SENTINEL 관련 · 세션 로그 grep)

| 시도 | 결과 | 출처 |
|---|---|---|
| HP 상향만으로 보스전 연장 (08-10 "막3 보스전 너무 빨리 깨짐") | "평소와 같음" 규칙으로 폐기 · 창 상한(배기) 문법으로 전환 | session_logs/2026-08-19.md:163~166 · known_issues.md:352~355 |
| 배기 = 3s 무적 대기 (상한 max_hp/8 · 7회) | 사용자 "공격 두 번이면 충전 · 버려지는 시간" → VENT_DIVISOR 8→5.5, 강제 배출(VENT_HIT_SHAVE 0.3) 도입 | session_logs/2026-08-20.md:144~149 |
| 배기 5회 유지 (분모 5.5) | 5차 갤러리 "체력이 적어 과열 패턴만 잦고 귀찮다" → 분모 3.8, ~3회, 2.6s로 완화 | sentinel_rework.md:83~86·104~106 · session_logs/2026-08-25.md:76 |
| 확대 패스(배기 + 위장 자폭)만으로 재미 확보 | 08-21 "확대로도 부족 · 별도 리워크 세션 필요" | session_logs/2026-08-21.md:198 |
| 지면 바닥 함정(증기·아크 지면 배치) | 5차 갤러리 "드론형 보스라 플레이어는 상층 발판, 바닥 함정 무의미" → 아크를 데크 1단 위로, 고도 추적 도입 | sentinel_rework.md:83~92 |
| 방전 아크 카운터플레이(아크 통전 활용) | 기각 · 절연 캐논(시설 유닛 무피해) 모순 + 지상 밴드 vs 호버 280 기하 불성립 → 증기 하나만 | session_logs/2026-08-22.md:150~151 |
| 무대 확장 (08-22 1차) | 보류(FIXED 카메라 = 화면 축소) → 08-25 ARENA_FOLLOW 이식으로 해소 | sentinel_rework.md:74~75·86~88 |
| P3 배기 전용화 | 보류 · 전 페이즈 시간 하한 역할이 커서 유지 | sentinel_rework.md:75 |
| P1 호버 400 | 구현 중 철회 → 520 (데크 1단 점프샷 + 2단 수평 사격권) | session_logs/2026-08-25.md:결정 사항 |
| 고도 추적 초기값(오프셋 260) | 7차 갤러리 지적 → 오프셋 340·하한 860·수직 110으로 완화 | session_logs/2026-08-25.md:202 · BossSentinel.gd:91~93 |
| 보스 콜리전 기본 mask | 고도 추적·스윕이 발판에 낑김 → mask 0 + 자폭 착지 수동 클램프 | session_logs/2026-08-25.md:결정 사항 · BossSentinel.gd:94 |
| 설비 페이드 정리 | 격파 프레임에서 트윈 완주 불보장(스모크 실측) → 즉시 제거로 | session_logs/2026-08-22.md:68~70 |
| 자폭 OUTER 1200 | ARENA에서 사실상 회피 불가 → 700 | BossSentinel.gd:59 주석 |
| 자폭 진입 직후 잔탄 즉사 | 카운트다운 안 보임(사용자 보고) → 자폭 중 무적 | BossSentinel.gd:598~603 |
| SENTINEL 사망 = 막 첫 스테이지 | 7차 갤러리 지적 → 보스전 제자리(08-25) → 09-03 도달 페이즈 재시작으로 재개정 | session_logs/2026-08-25.md:200 · 2026-09-03.md:46 |
| 배기 "김 나는 이펙트" 무설명 | 08-20 "뭔지 모르겠다 · 뜬금없이 무적" → _HeatGlow 예고 + 라벨 + VEIL 해설 1회 | BossSentinel.gd:150~153 · session_logs/2026-08-20.md:14~16·33 |
| 흐르는 자막으로 보스 비트 설명 · 적 정지 유예 | 08-23 "대사가 전투랑 겹쳐 읽을 수 없다" + "적 정지는 기습이 정답" 재반려 → StoryDialogue 컷씬으로 이관 | known_issues.md:297~309 · session_logs/2026-08-23.md:111·150 |

미확인: 09-11 덮개 창(Enemy.dome_*)이 SENTINEL에도 적용됐는지는 grep 결과 BossSentinel.gd에 dome 참조가 없어 "14-1 전용"으로 판단(BossSentinel은 배기 문법 그대로).


# ===== A5 =====

# A5 · SENTINEL 설계 이력 + 비교 대상 정리

읽은 파일: `docs/design/sentinel_rework.md`(전체 113줄), `docs/design/final_boss_rework.md` §8(143~167)·§9.4(217~226)·§9.6(233~255)·§10(257~303), `docs/design/balance_framework.md` §13(244~270), `docs/dialogue/veil_ingame.md` §7(287~360) + 36~39행, `docs/design/known_issues.md` 904~909·1180~1184, `scripts/BossSentinel.gd`(상수 22~107 · take_damage 592~649 · _enter_vent 714~727 · _vent_summon 730~747 · _reignite 772~790 · _summon_minions 795~810 · _detonate 884~922), `scripts/Stage.gd`(_spawn_boss 6742~6777 · _on_boss_phase_changed 6834~6847 · 6919~6941 · 7094~7142 · 11290~11299), `scripts/FalseVeil.gd`(30~39 · 66~67 · 104~109 · 422~439), `scripts/Enemy.gd`(81~90 · 1612 · 1652~1664), `tools/BossTimeBench.gd`, git log(BossSentinel.gd·sentinel_rework.md).

---

## (1) SENTINEL 리워크 결정 이력 (시간순)

| 날짜 | 커밋 | 무엇이 바뀌었나 | 왜 (사용자 판정·확정) |
|---|---|---|---|
| 08-10 | 2b744b5 | 인트로 컷씬 + `apply_hp_bonus`(공격 티어 합 ×2, 캡 12→16 08-11) + 페이즈 임계를 보너스의 2/3·1/3로 동반 이동(BossSentinel 584~590) | "15스테이지 확장으로 s8 화력이 높아 보스가 너무 빨리 녹는다" |
| 08-19 | 6ac24b1 | **과부하 배기 도입**: 창당 피해 상한 `maxi(4, max_hp/8)`, 도달 시 3.0s 무적 + 증기 + 증원 1기(드론↔순찰 교대, 동시 상한 4). HP 24→28. **위장 자폭 1회**(재점화 HP 18% · 속도 1.15). P3 낙하 잔해 2존 | §8 "lab 실측 20.4s, 실효 교전 5초 미만 · 만렙 DPS가 HP 35 즉시 소진". FalseVeil 창 문법 이식 = "어떤 화력이든 배기 ~7회" 시간 하한. 목표 40~60s |
| 08-20 | 5b77b4e | **배기 재해석(강제 배출)**: `VENT_DIVISOR` 8→5.5(배기 7→5회) + **`VENT_HIT_SHAVE` 0.3**(배기 중 피격 1발당 -0.3s, 바닥 0.05). 첫 배기 VEIL 해설 1회 + "과열 · 열 배출 중" 라벨 + 달아오름 글로우 | 사용자 "공격 두 번이면 충전 · 버려지는 시간" + "뭐라도 이해가 되게". 주석(BossSentinel 39~41): "기본 연사 3s 배기 ≈ 1.8s 종료 · 오연사 만렙 ≈ 0.7s" |
| 08-21 | (진단) | sentinel_rework.md 작성 | 사용자 "패턴 단순 · 재미 없음 · 반복 · 서사 없음 · 연출 시시 · 중간보스로도 안 느껴짐" → 확대 패스로는 부족 판정 |
| 08-22 | 3d0e033·3dd3513 | **1차 리워크**: 인트로 무대 연출(소등→셔터→점등) · P2 시설 소환(SteamVent 2 + ElectricArc 2) · HP 28→36(P2 25/P3 13/자폭 7) · 격파 순차 소등 | §5 사용자 확정: P2 = 증기+방전(추천안) · 목표 전투 시간 = 현 최종보스전 수준 60~90s · 14-1은 그보다 더 길게 · 재도전 인트로 생략. 보류: 무대 확장(카메라) · P3 배기 전용화("전 페이즈 시간 하한 역할이 커서 유지") |
| 08-22 | fd97f71 | **증기 과열 실속**(STALL 2.4s · 쿨 9.0s): 보스를 증기 기둥 위로 유인하면 실속 = 창당 상한 없이 직결 | 카운터플레이 · "잘하면 빨라지는" 경로 |
| 08-25 | 82bbf4c | **전면 리워크 C안**: 무대 1920x900 FIXED → 2200x1300 ARENA_FOLLOW(데크 1단 668 · 2단 528) · P2+ 고도 추적(플레이어 -340 밴드) · 아크를 데크 1단 위로 · **데크 스윕**(P2 7.5s/P3 5.2s · 예고 0.8s · 640px/s · 접촉 1) · **HP 36→52(P2 36/P3 19/자폭 8) + `VENT_DIVISOR` 5.5→3.8(배기 ~5→~3회) + 배기 3.0→2.6s** | 5차 갤러리 지적 ⓐ "바닥 함정 무의미" ⓑ **"체력이 적어 과열 패턴만 잦고 귀찮다"** ⓒ "보스전 재미없다" |
| 08-25 | 226f1f0 | `tools/BossTimeBench.gd` 신설 · 하한 실측 기본 33.9s / 연사 25.6s / 고화력 24.0s / 만렙 근사 22.4s | §8 말미: "실플레이가 60s 못 미치면 분모 3.8→4.2 또는 P3 스윕 5.2→4.2 · 배기 재상향은 최후 수단" |
| 09-04 | 9eebdca | §9.4 **보스전 사망 = 도달 페이즈 재시작**(`boss_phase_reached` · `restore_phase` HP를 진입 임계로 복원, 695~711) | 전 보스 공통 규약 |
| 09-11 | (14-1만) | 14-1 덮개 창 도입 · SENTINEL은 **미변경** | known_issues 1180: "같은 진단을 SENTINEL §8에서 이미 했는데 14-1엔 적용하지 않았다" |

핵심: 08-19 "창으로 하한" 원칙을 세운 뒤, 08-20(강제 배출)·08-25(분모 3.8·배기 3회)가 연속으로 **그 하한을 깎는 방향**으로만 움직였다. sentinel_rework §8 자체가 "강제 무적 바닥이 얇아져(구 확대 패스 만렙 31s보다 짧음) 시간은 실전의 명중률 하락이 만들어야 한다"고 적어 두었다 = 하한 보장을 포기하고 회피 부하에 기대기로 한 결정.

---

## (2) 현재 SENTINEL VEIL·시스템 문구 전부 (코드 앵커)

| 앵커 | 화자/채널 | KO(기본) | 비고 |
|---|---|---|---|
| Stage `_run_boss_intro_beats`(경보) | 시설 경보 | "침입자 식별. 회수 권한: 없음." / "격리 프로토콜 SENTINEL, 기동." / (SENTINEL) "제거를 시작한다." | veil_ingame 296~298 |
| Stage 7005 `_run_boss_intro_beats` | VEIL 자막 | "상대가 큽니다. 눈은 제가 맡습니다. 빨간 신호가 멎은 틈에 쏘십시오." (warm: "상대가 커요. 그래도 눈은 제가 돼 드릴게요. 빨간 신호가 멎은 틈에 쏴요.") | 5.4s |
| Stage 6774 `_spawn_boss` | 경보 배너 | "빨간 불빛이 번뜩이면 그 자리를 비키십시오. 신호가 멎은 틈이 사격 타이밍입니다." | **스토리 모드 전용**(story_mode 분기) |
| Stage 6844 `_on_boss_phase_changed` P2 | 경보 배너 | "격납 개방. 시설 설비가 전투에 개입합니다." | 3.2s |
| Stage 6847 P3 | 경보 배너 | "코어가 불안정합니다. 거리 두고, 빠르게." | 3.0s |
| Stage 6896 `_summon_facility_hazards` | VEIL | "증기와 방전, 지나온 설비들입니다. 리듬은 이미 배우셨습니다. 위쪽 발판의 방전을 조심하십시오." | 1회 · 4.2s |
| Stage 6902 (+6.2s) | VEIL | "저 기계는 열에 약합니다. 증기 기둥 위로 몰아넣으면 잠깐 멈춥니다." | 1회 · 실속 티칭 |
| Stage 6924 `_on_boss_sweep_telegraphed` | VEIL | "적이 겨눈 건 요원이 선 높이입니다. 붉은 선을 따라 지나갑니다. 그 높이만 피하십시오." | 1회(`_boss_sweep_line_shown`) |
| Stage 6934 `_on_boss_overheat_stalled` | VEIL | "증기를 그대로 뒤집어썼습니다. 과열로 제어를 잃었습니다. 지금은 쏘는 만큼 전부 박힙니다." | 1회 |
| Stage 6941 `_on_boss_vent_started` | VEIL | **"김을 빼는 동안엔 총알이 안 박힙니다. 대신 쏠수록 배출이 빨라집니다. 그 사이 증원부터 정리하십시오."** | 1회 · 4.2s · 사용자가 "요상한 컨셉"이라 한 규칙을 그대로 설명 |
| Stage 7142 `_on_boss_self_destruct_disarmed` | VEIL | "...자폭은 위장입니다. 코어가 다시 점화됩니다. 침착하게, 마무리하십시오." | 보스 생존 시만 |
| Stage 7113·11299 | HUD 라벨 | "SENTINEL OVERLOAD  %.1f" | 3.6s 카운트다운 |
| Stage 7125 | HUD 라벨 | "노란 원 밖으로 멀어져요" | 대사집도 "ui.md 이동 후보"로 표시 · **해요체 단독 잔존**(보고체 규약과 불일치) |
| BossSentinel 224·275·343 | 보스 머리 위 라벨 | "과열 · 열 배출 중" / "과열 · 제어 불능" | |

대사집(veil_ingame.md)과 코드 문구는 전부 일치 확인. 인트로 "빨간 신호가 멎은 틈에 쏘십시오"는 P1 폭탄 텔레그래프 문법 설명인데, 현 빌드에서 P1이 수 초면 끝나 첫 플레이어가 그 문법을 확인할 시간이 없다(아래 표 ②와 연결).

---

## (3) 14-1 덮개 창 문법의 정확한 규칙 vs SENTINEL 배기

**14-1 덮개(Enemy.gd 81~90 · 1612 · 1652~1664, final_boss_rework §10.2):**
- `dome_cap = 체력/5`(최소 4) · 창 수 **5개 고정**(체력 `8+1.5lv`·`10+1.5lv`는 "창 수의 분모일 뿐").
- 한 창에 cap까지만 박힘: `eff = mini(eff, maxi(0, dome_cap - dome_acc))` · 같은 프레임 오연사의 초과분도 튕김(버림).
- 상한 도달 && `hp - eff > 0` → `dome_acc = 0`, `dome_t = dome_vent(2.4s 고정)`, `dome_closed` 시그널. 마지막 창은 남은 체력이 상한보다 적으면 그대로 죽음.
- 닫힌 동안(`dome_dormant or dome_t > 0`, 1612) **탄·폭발 전부 튕김**. 닫힘 시간은 게임 시간으로만 감소(844~845) · **피격과 무관**.
- 하한 = 4 × 2.4 + 사격 ≈ 12s/목표물(§10.2). 첫 닫힘 VEIL 1회(Stage 7765 "덮개가 닫힌 동안엔 총알이 안 박힙니다. 곧 다시 열립니다.").

**SENTINEL 배기(BossSentinel 592~649 · 714~727):**
- cap = `maxi(4, ceil(max_hp / 3.8))` · max_hp는 보너스로 변동(52~68) → 창 수가 고정이 아니라 결과적으로 `(max_hp - 8) / cap` ≈ 3.1~3.3 → 배기 3회.
- 초과분 흘려보내기(`amount = mini(amount, allowed)`, 624)는 14-1과 동형.
- 상한 도달 → `_enter_vent` 2.6s 무적. 그러나 **`VENT_HIT_SHAVE`(607~610): 배기 중 피격 1발당 vent_t -= 0.3**, 바닥 0.05. 14-1에는 이 규칙이 없다. lv18 17픽(multishot3)이면 발당 탄이 여러 개라 배기가 사실상 몇 프레임 안에 0.05로 떨어진다(추정 · 정확한 탄 수는 Player 코드 미확인).
- 실속(`stall_t > 0`)이면 상한 자체를 안 거침(614) · 14-1에 없는 우회 경로.
- 자폭 카운트다운 중 무적(601) · 재점화 후 HP = `ceil(max_hp × 0.18)`(783) → 68 기준 13 → 자폭 임계 8까지 5 피해 = 창 하나(18)보다 작아 **재점화 후 배기 0회**.
- 페이즈 freeze 1.2s와 겹치면 배기 보류(known_issues 904 데드락 함정 · 조기 return 분기에 트리거).

정리: 이름은 "같은 문법"(§10.2 "SENTINEL 배기와 같은 문법")이지만, 14-1은 "닫힘 2.4s × 4회"가 **누구에게나 고정**이고, SENTINEL은 강제 배출 때문에 **화력이 셀수록 닫힘이 0에 수렴**한다. 하한이 "존재하되 고화력에선 소멸"하는 구조.

---

## (4) §8이 남긴 튠 지렛대와 한계

남긴 지렛대(sentinel_rework 111~112): ⓐ `VENT_DIVISOR` 3.8→4.2(배기 소폭 증가) ⓑ `SWEEP_INTERVAL_P3` 5.2→4.2 ⓒ 배기 빈도 재상향은 최후 수단.

수치 검산(lv18 17픽 · 공격 티어 3+3+2=8 → 보너스 16 → max_hp 68 · P2 임계 36+11=47 · P3 19+5=24 · 자폭 8):
- 현재 cap = ceil(68/3.8) = 18. 자폭까지 60 피해 = 창 4개 = 배기 3회. **P1 구간(68→47 = 21)은 창 1.2개** → P1에서 배기 1회, 그 다음 창 도중에 P2 진입. P2(47→24 = 23) 창 1.3개, P3(24→8 = 16) 창 1개 미만.
- ⓐ 4.2 적용 시 cap = ceil(68/4.2) = 17 → 60/17 = 3.5 → 여전히 창 4개 · 배기 3회. **분모 4.2는 68 HP에서 배기 횟수를 바꾸지 못한다**(52 HP에서도 ceil(52/4.2)=13 → 44/13=3.4 → 4창). 지렛대로 작동하려면 분모 5 이상이 필요하고 그건 ⓒ(지적 재발)와 충돌.
- 배기 시간 자체는 강제 배출 때문에 2.6s가 보장되지 않으므로, 횟수를 늘려도 고화력 빌드에서 하한이 늘지 않는다. §8의 "시간은 실전의 명중률 하락이 만들어야 한다"는 전제가 고도 추적(보스가 눈앞까지 내려옴)과 모순된다: 추적이 명중률을 **올려** 준다.
- ⓑ 스윕 주기 단축은 회피 부하만 올리고 체류 하한엔 기여 없음(스윕은 배기·실속·자폭·전환에 취소됨, 661·717·844).
- BossTimeBench 한계: 변형 최대 "0.24s × 2뎀 + 보너스 16"(8.3 DPS) · multishot·explosive 미모델 → 현재 표준 빌드의 하한은 **미측정**. 22.4s라는 "만렙 근사"가 실제 만렙보다 한참 약한 모델이었을 가능성이 크다(미확인 · Player 발사 코드 대조 필요).
- 자폭 피해: `_detonate`(884~900) inner 280 full 3 / outer 700 너머 0(`SELF_DESTRUCT_DAMAGE_MIN = 0`) · 3.6s 카운트다운 중 추적 속도 50. 2200 폭 무대에서 700은 한 번 대시로 벗어나는 거리 → "아무 피해 없이 끝남"은 수치상 설계 그대로다.
- 증원: P2 전환 드론 2(HP 1) · P3 순찰 2(HP 2) · 배기마다 1기(상한 4). 배기 3회 전체에서 증원 최대 3기, 배기가 0.5s 만에 끝나면 "배기 중 무방비를 잡몹이 메운다"는 역할 시간이 없다.

---

## (5) 14-1 FalseVeil 장별 HP 몫 구조를 SENTINEL에 이식하면 얻는 것

FalseVeil(30~33 · 104~109 · 422~435): `_t2 = round(max_hp × 0.7)`, `_t3 = round(max_hp × 0.3)`. `hp = maxi(floor_hp, hp - amount)` → **이번 장의 몫을 넘는 피해는 버림**. 장 전환 `_enter_chapter`가 시그널로 무대 변형을 건다. 장 길이는 HP가 아니라 장의 리듬(1장 잠복 3.2 + 예고 0.7 + 창 3.4 · 2장 도망 + 사거리 창 2.8 · 3장 상시 SOLID + 4.4s 워프)이 만든다.

SENTINEL에 이식할 때 얻는 것:
1. **P1 관통 차단**: 현재는 P1 임계(47)를 한 창(18)이 넘어서면 그 창의 피해가 그대로 P2 HP까지 깎인다. 몫 구조면 P1 몫(예: 30%) 이상은 버려지고, P2는 항상 자기 시작점에서 시작 → "앞 페이즈 쑥 지나감"의 수치적 원인 제거.
2. **페이즈별 최소 창 수 보장**: 각 페이즈 몫을 그 페이즈 cap의 정수 배로 두면(예: P1 = 창 2개, P2 = 창 3개, P3 = 창 2개) 빌드와 무관하게 페이즈마다 배기·스윕·시설 기믹을 최소 N회 겪는다. 14-1 §10.2 "창 5개 고정"과 같은 사고.
3. **강제 배출을 제거할 명분**: 하한이 구조(몫 × 창)로 보장되면 "쏠수록 빨라진다"는 예외 규칙 없이도 08-20 지적("버려지는 시간")에 답할 수 있다 · 배기 시간을 14-1과 같은 2.4s 고정으로 통일(known_issues 1184 "규칙은 한 문법으로 통일").
4. **재점화 구간도 한 장으로**: 현재 재점화 HP 13→8은 창 미만. 4장(재점화)에 몫을 주면 "진짜 발악 30~40s"(sentinel_rework §3)가 실제로 존재하게 된다.
5. **실속 보상의 정의 가능**: 실속 중 직결은 유지하되 "이번 장 몫 안에서"로 한정(floor_hp) → 유인 플레이가 장을 건너뛰지는 못하고 장 안에서 빨라진다.
대가: `apply_hp_bonus`의 임계 2/3·1/3 스케일(589~590)과 `restore_phase`(700)를 몫 기준으로 재작성해야 하고, 장별 몫/창 수를 HP 바 눈금(FalseVeil은 70/30% 눈금 있음)으로 보여 줘야 한다.

---

## 사용자 5가지 지적 ↔ 원인이 된 결정

| 지적 | 원인 결정 | 근거(코드·문서) |
|---|---|---|
| ① 너무 쉽게 통과 | 08-20 강제 배출 + 08-25 분모 3.8(배기 3회) · 두 번 연속 하한을 깎음 · 벤치가 multishot 미모델 | BossSentinel 37·42 · sentinel_rework 107~112 · BossTimeBench 10~15 |
| ② 앞 페이즈 쑥 지나감(맞을수록 빨리 충전) | 08-20 `VENT_HIT_SHAVE`(고화력일수록 배기 소멸) + 08-10 임계가 보너스와 함께 이동해도 창이 임계를 관통(몫 구조 없음) + P1 몫 21이 창 1.2개 | BossSentinel 607~610 · 624~637 · 589 |
| ③ 뒤 페이즈도 체력 적어 함정 기믹 전에 자폭 | 08-25 HP 52(P3 구간 19→8 = 11 · 68 기준 16)이 창 1개 미만 · 잔해 interval 7.0/8.0은 첫 낙하 전에 P3가 끝남 · 재점화 HP 18%도 창 미만 | BossSentinel 24~25 · 46 · 684~685 · 783 |
| ④ 자폭 시시, 피해 없음 | 08-19 이전부터의 outer 700 = 0뎀 · 추적 50px/s · 카운트다운 3.6s · 재점화 후 2차 자폭이 같은 연출 반복 | BossSentinel 57~62 · 884~900 · 918~922 |
| ⑤ 증원 의미 불명 | 08-19 "배기 중 무방비를 잡몹이 메운다" 전제가 08-20 강제 배출로 무너짐(배기 0.5s면 메울 시간 없음) · 배기 3회 = 증원 최대 3기 · 전환 소환 드론 HP 1/순찰 HP 2 | BossSentinel 43 · 106~107 · 730~747 · 795~810 |
| ⑥ 자동 점검 | BossTimeBench가 단발 직접 take_damage 모델 · 표준 빌드(lv18 17픽 · `Settings.gd` add_skill 경유)를 실제 Player 발사 경로로 재는 변형 없음 | BossTimeBench 28~71 · final_boss_rework 298 |

미확인 항목: lv18 17픽의 실제 초당 피해(Player 발사 코드 미대조) · "만렙 근사" 벤치 모델과 실빌드의 차이 폭 · 스토리 모드(HP 8 · 배기 미적용)의 현 체감.
