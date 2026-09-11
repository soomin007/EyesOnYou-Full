# RivalAudit 스펙 · tools/RivalAudit.gd + tools/rival_audit.tscn (+ tools/AuditCommon.gd)

## 0. 전제
- `tools/SentinelAudit.gd`는 README 행만 있고 파일이 없다(tools/ 목록 · 심사 3 확인). 공통 골격 `tools/AuditCommon.gd`(`class_name` 없음 · `const Common = preload("res://tools/AuditCommon.gd")`로 참조 · 내부 `class` 보조)를 RivalAudit이 먼저 만들고 SentinelAudit이 나중에 재사용한다. tools/README.md의 SentinelAudit 행은 "미구현 · RivalAudit 골격 재사용 예정"으로 정정.
- 씬: `[node name="RivalAudit" type="Node"] script = res://tools/RivalAudit.gd`. `extends Node`. `_ready` 첫 줄 `GameState.persist_blocked = true` · 감시견 `create_timer(600.0)` → `quit(2)`.
- 실행: `godot --headless --path . --import`(새 class_name 4종: RivalDeckDischarge · RivalMortar · RivalGazeBeam · P3ErasedPlatform) 1회 선행 → `godot --headless --path . --audio-driver Dummy tools/rival_audit.tscn`. 종료 코드 0 = 전부 PASS · 1 = FAIL · 2 = 감시견.
- 옵션(환경 변수): `AUDIT_BUILDS=standard,weak,base`(기본 standard,base) · `AUDIT_CASES=A,B,C,D,E,F`(기본 전부) · `AUDIT_VERBOSE=1` · `AUDIT_TIME_SCALE=1.0`.

## 1. 부팅 · `_boot_rival(phase_reached: int, build: Dictionary) -> Node`
Settings._debug_jump_stage(Settings.gd L516~545)와 같은 세팅을 그대로 옮긴다:
1. `GameState.start_main_game()` · `playground_active = true` · `current_route_id = "route_core_recovery"` · `current_segment = 0` · `current_stage = 13` · RouteData.ALL_ROUTES에서 id 일치 route의 tags/risk/reward_type 복사 · `player_level = 18` · `player_xp = 0`.
2. 빌드: `skills = STARTING_SKILLS.duplicate()` · `player_max_hp = 3` · `overflow_hp_bonus = 0` · `for pick in build.picks: add_skill(pick)` · `player_hp = effective_max_hp()`. 표준 = `GameState.STANDARD_BUILD_LV18`(17픽) · weak = `["fire_boost","fire_boost","multishot","glide","hp","dash_boost"]` · base = `[]`. 표준의 실효 HP는 P1 3 / P2 4 / P3 5(잠금 2 · `_break_rival_lock`)임을 출력 줄에 박는다.
3. `rival_phase_reached = phase_reached`(0/1/2) · `rival_cutscenes_seen_run = ["intro", "p2", "p3"]`(RuleSmoke ⑩ L104~105 패턴 · 컷씬 정지 회피) · `seen_enemies` 전 종(도감 카드 pause 차단).
4. `stage = load("res://scenes/stage.tscn").instantiate()` · `add_child` · `get_tree().paused = false` 명시 · 40 process_frame · `director = stage.get("rival_director")` null이면 `[AUDIT] FAIL boot` 후 케이스 중단.
5. `p = get_first_node_in_group("player")` · `stage.death_transition_enabled = false`(Stage.gd L8227) · 케이스별 보호(`clear_protect`는 기본 false · 더미는 hp 복원 방식).
6. `_teardown`: `paused = false` · `Engine.time_scale = 1.0` · `restrict_combat_input = false` · `rival_phase_reached = 0` · `playground_active = false` · 봇 `_release_all()` · `stage.queue_free()` · 2 process_frame.

## 2. 봇 2종 (AuditCommon 내부 class · BotDriver는 `enemy_bullet` 회피만 알아 미사용 · `Input.action_press/release` 펄스 패턴만 차용)
**2.1 `_StandBot`(회피 안 함)**: 매 물리 프레임 `global_position = anchor` · `velocity = 0` · `facing` = 표적 방향 · `attack` 홀드. 앵커: P1 `(520, 724)`(켜진 안테나 옆 5/5 자리 · rival_kills 0이면 왼쫙 450 데크) · P2 `(420, 1040)`(좌 코어 발판 · 코어 350에서 70px) · P3 1장 `(560, 1190)`. 사망 시 `player_hp`를 기록하고 `effective_max_hp()`로 즉시 복원(died_at 1회 기록 · 측정 계속). **hp 999 변형**: 표적(켜진 안테나 / 코어 / 눈)의 `hp`를 999로 세팅해 20s 동안 출처별 피해를 분리 측정(17픽은 0.96s에 표적을 죽여 패턴을 못 본다).
**2.2 `_DodgeBot`(회피 · 규칙 상수 고정)**:
- 평시: 표적 수평 거리 ≤ 69(5/5)를 목표로 접근 · 기하 조건(아래 ②)이 참이면 `attack`.
- `discharge_telegraphed(idx)` 수신 + 발이 데크 rect 안: 가까운 데크 가장자리로 이탈 후 낙하(계단 700/1700@880으로) · `discharge_ended` 뒤 복귀(점프 Δ156).
- 드론 폭탄(`bomb` 그룹 노드 · owner_kind "drone" · 머리 위 ≤ 240 · |dx| ≤ 90): 반대쪽으로 110px 이동.
- `shell_marked(x)`: 마크 x ± 75 안이면 틈(발판 끝 80px)으로 · 장판(`fire_patch` 그룹 · 발 범위 안)이면 틈 또는 발판 이탈(낙하) 후 2.2s 뒤 복귀.
- `sweep_warned(low_band)`: low_band면(지면) A 전연이 |dx| ≤ 180에 올 때 `jump` 2틱(지상 + 공중 · 정점 근처) · 아니면(상층) `drop_through`/가장자리 낙하로 지면 → 패스 종료 뒤 복귀.
- 2장 `front_wall` 존재: 벽 ≤ 300px 자리로 접근 · `attack` 3발 명중까지 · `beam_aimed`(조준선) 수신 시 수평 이탈 + 빔1 뒤 `jump` 2틱(이단) · 파문(`near_ring`) 직전 ≥ 110 유지 여부는 `AUDIT_P3_NEAR=1`로 근접/중거리 두 전략 중 택.
- 3장 `volley_fired(5)`: `jump` 1틱 · 잔해 TELE 마커(`falling_debris` 그룹 `_state == S.TELE` · `_drop_x`)가 자기 x ± 60이면 80px 이탈.
- 입력은 1~2틱 press 후 release · 케이스 종료 `_release_all`.

## 3. 계측 계약 (보스 코드 담당이 제공 · 없으면 해당 지표 SKIP 출력)
| 제공자 | 시그널 · 필드 · 상수 |
|---|---|
| RivalDeckDischarge | `signal discharge_telegraphed(idx)` · `discharge_started(idx)` · `discharge_ended(idx)` · `discharge_hit(idx)`(take_hit 직전 `p.invuln <= 0`일 때만) · `anchor_fired(idx)` · `func get_rect() -> Rect2` · `const RECT_W/RECT_H` · 그룹 `rival_discharge` |
| RivalMortar | `shell_marked(x)` · `shell_fired` · `patch_ignited(pos)`(Bomb.fire_cb 중계) · `const MORTAR_PERIOD/TELE/FLIGHT` · `func aim_clamp_range() -> Vector2`(x0+75, x1−75) · `func stop()`(마크 소거 + 정지 · 2026-09-11 검토) · 필드 `_tele_t`(< 0 = 마크 없음) · 메타 `powered_off` · 그룹 `rival_mortar` |
| Bomb | `signal exploded(pos, owner_kind, hit_player: bool)` · `owner_kind` "drone"/"mortar"/"boss" · `fire_surface_y` |
| FirePatch | 기존 그룹 `fire_patch` · `W/H/DURATION/TICK` |
| RivalSweep | `sweep_warned(low_band: bool)` · `sweep_pass_started(second: bool)` · `sweep_hit(kind: String)`(`"edge"`/`"trail"`/`"second"`) · `const TRAIL_LEN/SECOND_WALL_DELAY/BAND_SPLIT/BODY_H/SWEEP_WARN/SWEEP_REST/SWEEP_REST_FAST` · `var target_player_band` · `var rest_dur` · `var ground_low` `var ground_known` `var band_source`("ground"/"ground_last"/"alt" · 2026-09-11 검토) · `func get_trail_rect() -> Rect2` · `func body_in_band(feet_y) -> bool` |
| RivalBossDirector | `p1_transfer` · `p1_drone_forced` · `p3_front_wall_drawn(wall)` · `p3_front_wall_skipped` · `p3_platform_erased(idx)` · `p3_platform_restored(idx)` · 필드 `_p3_front_wall` · `_p3_erased` · 플래그 `_discharge_line_shown` `_p2_sweep_spoken` `_p3_beam_line_shown` `_p3_front_wall_line_shown` `_p3_erase_line_shown` |
| FalseVeil | `beam_aimed(idx)` · `beam_fired(idx, hit: bool)` · `near_ring(hit: bool)` · `volley_fired(count)` · `window_opened` · `floor_hold_started` · `floor_hold_ended(dur)` · 필드 `front_wall` · `floor_hold_t` · `func notify_wall_torn()` · `const FLOOR_HOLD_MAX/NEAR_RING_R/BEAM_SECOND_DELAY` |
| RivalGazeBeam | `const BEAM_LOCK/BEAM_THICK/BEAM_RANGE` · 그룹 `rival_beam` |
| DrawnWall | `signal torn_by_shot` |
| Enemy | 메타 `retracted` · `rival_node` 기존 |

## 4. 측정 6종
**A ① 위협 실재(`_audit_stand`)**: `_StandBot` + hp 999 변형 · 페이즈별 20s(P1 앵커 · P2 `_boot_rival(1)` · P3 `_boot_rival(2)`). 피해 = `p.damaged` 시그널 + `player_hp` 차분. 출처 분해 = 직전 0.05s 안 수신한 `*_hit`/`exploded`/`beam_fired(hit)`/`near_ring(hit)`/`sweep_hit`로 귀속 · 잔여 → `other`. 출력 `[AUDIT] stand P1 dmg/min=%.1f src={discharge:%d drone_bomb:%d patrol:%d} died_at=%.1f` 등. PASS: P1 ≥ 12 · P2 ≥ 20 · P3 ≥ 6 · 표준 빌드에서 `discharge·drone_bomb·mortar·patch·sweep_edge·sweep_trail·sweep_second·beam·ring·volley5·debris` 각 ≥ 1(P2 더미는 지면 (600,1220) 변형 1회 추가로 하층 스윕 3종 측정 · P3 3장은 `debug_force_chapter(3)`). 0이면 FAIL · `sweep_second`는 경고 등급.
**B ② 딜 가동률(`_audit_dodge`)**: `_DodgeBot` · 표준 빌드 실격파. 매 물리 프레임 (a) 기하 사격 가능 = 표적 수평 d ≤ 718(ms3) ∧ |dy| ≤ 22 + d·tan 20° ∧ 표적 `collision_layer == 4` ∧ 봇이 회피 동작 중 아님 · (b) 실제 발사 = `attack_cd` 리셋 프레임. `UPTIME = a/전체` 페이즈별(`director._rival_phase` + `_false_veil.chapter`). PASS: 전체 ≤ 0.60 · P1 ≤ 0.35 · P2 ≤ 0.40 · P3 ≤ 0.45. 추정 0.11/0.16/0.14는 보고만(변별력 약함을 출력에 명시).
**C ③ 강제 회피/분**: 봇 규칙이 실제로 발동한 것 중 대시 1회로 안 풀리는 종류만: 데크 이탈(방전) · 폭탄 110px 이탈 · 장판 틈/낙하 · 스윕 층 변경/이단 점프 · 앞벽 찢기(행동) · 빔 2연 이단 점프 · 파문 거리 선택 · 5연 점프 · 잔해 이탈. PASS ≥ 6/분.
**D ④ 노출 보장(`_attach_counters`)**: B 런 공용 · 페이즈 종료 전 에지 카운트. PASS(어느 빌드든): P1 `discharges ≥ 1/안테나` · `anchor_fired ≥ 1` · `drone_spawn ≥ 1/안테나` · `p1_transfer == 1` · P2 `shell_marked ≥ 2/코어` · `patch_ignited ≥ 2` · `sweep_warned ≥ 1` · `trail_active ≥ 1` · `second_wall ≥ 1` · P3 `beam_fired ≥ 2`(1장) · `front_wall_drawn ≥ 1` · `platform_erased ≥ 1` · `torn → SOLID ≤ 0.1s` · `volley_fired(5) ≥ 1` · `debris_tele ≥ 1`. "노출" 정의 = 판정 rect 안 체류 ≥ 1 물리 프레임(`get_rect()`·`get_trail_rect()`·FirePatch 범위 대조) 또는 피격.
**E ⑤ 증원·포탑·스윕 정의**: `deck_drone_uptime ≥ 0.70` · `patch_coverage 0.6~0.9` · `sliver_min ≥ 80`(마크 x마다 `aim_clamp_range` 대조) · 코어 격파 뒤 그쪽 `shell_fired == 0` · `band_follow == 1.0`(warn마다 `low_band ==` 요원이 선 층 · 접지 중이면 지금 층, 공중이면 하니스가 따로 추적한 마지막 접지 층 · 2026-09-11 검토) · `air_warn_free == 0`(경고 순간 공중이었던 패스 중 요원 몸이 그 층에 한 번도 안 걸친 횟수) · `deck_bombs`(드론 폭탄이 데크 rect 안에서 터진 횟수 · 보고용) · 코어 1기 격파 뒤 `rest_dur == SWEEP_REST_FAST`.
**F 결과 시간(FAIL 아님)**: `_audit_dodge` 격파 시각(`defeated` 시그널 · 컷씬 `_play_story_dialogue`는 `rival_cutscenes_seen_run`으로 생략됨) · 표준 55~80 · weak 65~95 · base 140~200 밴드 밖이면 WARN.

## 5. 불변식(FAIL)
1. `grep_purge`: FileAccess로 scripts/Enemy.gd · scripts/boss/*.gd · scripts/FalseVeil.gd를 읽어 `dome_|RIVAL_DOME|_rival_dome|RivalSweepBulkhead|DrawnPlatform|P3_FALSE_PLATFORM` 0건.
2. `retracted_silent`: 꺼진 안테나 `collision_layer == 0` ∧ `take_damage(3, 1)` 반환 true ∧ hp 불변 ∧ 14-1 중 `bullet_deflect_shield` 재생 0(SfxPlayer에 하니스용 재생 카운터 `debug_play_counts` 노출 · +4줄).
3. `hidden_invuln`: 켜진 rival_node·코어 `collision_layer == 4` ∧ `take_damage(1, 1)` → hp −1 · 눈 SOLID 중 `take_damage(1)` → hp −1(몫 바닥 제외).
4. `floor_hold`: `floor_hold_t` 최대 ≤ 0.5 · hold 중 `beam_fired` 진행 외 0.
5. `beam_fair`: `beam_aimed(idx)` → `beam_fired(idx)` 간격 ≥ 0.15 · 발판(layer 1)이 선분 위면 `hit == false`.
6. `geometry_eq`: `RivalDeckDischarge.get_rect().size == (RECT_W, RECT_H)` · `FirePatch.W == RivalMortar 장판 그림 폭` · `get_trail_rect().size.x == TRAIL_LEN` · 상수 대조는 `get_script().get_script_constant_map()`.
7. `dash_meet`: 지면 더미를 A 전연 마주 방향 720px/s로 강제 이동(상대 1770) → 피격 == 1(잔류 판정 실재).
8. `sliver`: 모든 `shell_marked(x)`에 대해 `x0 + 75 ≤ x ≤ x1 − 75`.
9. `erase_guard`: `p3_platform_erased(idx)`의 발판 ∉ {요원 발밑, 자리 발판, 700@892, 1700@892} ∧ 동시 지움 ≤ 1 ∧ 3장 진입 시 `_p3_erased == null`.
10. `front_wall_span`: 앞벽 x ∈ 자리 발판 span ∧ |x − perch.x| ∈ [60, 140] · 생략 시 `p3_front_wall_skipped` 1회.
11. `deferred_spawn`: 런 중 stderr에 `flushing queries` 0건(Godot 로그 캡처 · `OS.get_stderr` 불가면 `--log-file` 파싱) + 구조 검사(RivalBossDirector.gd의 물리 콜백 시그널 연결 전수가 CONNECT_DEFERRED인가). 검사 대상은 `torn_by_shot` `volley_started` `chapter_changed` `redraw_requested` `beam_aimed` `killed` `defeated` `hit_by_bullet`이고, `sig.connect(`와 `connect("sig"` 두 형식을 모두 매칭한다(2026-09-11 검토 · killed가 목록에 없어 여섯 자리가 거짓 PASS였다).
12. `restart_phases`: `_boot_rival(1)` → 코어 2기 즉시 layer 4 · 포탑 2 · 스윕 존재 · `_boot_rival(2)` → 1장 PHASED · `_p3_drawn` 비어 있음.

## 6. 출력
`[AUDIT] PASS|FAIL|WARN|SKIP <케이스.항목> <수치>` · 케이스 요약 `[AUDIT] build=standard_lv18 bot=dodge kill=%.1fs uptime=%.2f(p1 %.2f p2 %.2f p3 %.2f) forced/min=%.1f discharges=%d anchors=%d shells=%d patches=%d sweeps=%d trails=%d seconds=%d beams=%d walls=%d erased=%d volley5=%d debris=%d floor_hold_max=%.2f` · 정직 수학 검산 줄 `[AUDIT] math hp=(3,4,5) volley4=0.96 tele=0.7 mortar_first=3.2 fastest_core=3.55 trail_cover=0.337 band_jump=0.64 danger=0.515` · 마지막 `[AUDIT] ALL PASS` 또는 `[AUDIT] N FAIL (M WARN)`.

## 7. RuleSmoke ⑦·⑩ 재작성 목록 (tools/RuleSmoke.gd)
**⑩ `_rival_dome_case` → `_rival_p1p2_case`(L95~165)**: 삭제 = L103~109 `dome_dormant` 분기 · L116 cap · L120~128 창 상한·닫힘·2.7s 대기 · L141~146 `dome_cap > 0`. 교체/신설 = "P1 2기 = layer 4 1 + retracted(layer 0) 1" · "retracted take_damage(3,1) → true ∧ hp 불변 ∧ jammer 제외" · "켜진 기 take_damage(10,1) → false ∧ hp −10(전액)" · "RivalDeckDischarge 노드 1개 · 요원을 (520,724)에 세우면 ≤ 0.1s 안 `discharge_telegraphed`(앵커) · +0.7 `discharge_started` · rect 안 더미 hp −1 · get_rect().size == (300,300)" · "켜진 기 격파 → 0.3s 뒤 `_rival_phase == 0` ∧ 대기 기 retracted 유지 → 2.4s 뒤 layer 4 ∧ retracted 메타 없음 ∧ jammer 복귀"(대기 1.6 → 2.6) · "전파괴 → P2" · "코어 2기 layer 4 · `_p2_turrets`는 RivalMortar 2기 · 'dome_cap' not in node" · "요원 (350,1040) · 1.4s 뒤 ≤ 0.2s 안 `shell_marked` ∧ x ∈ [310, 390] · 3.3s 안 `fire_patch` 노드 ≥ 1 ∧ 발판 폭 − 장판 폭 ≥ 80" · "스윕: 요원 y 1040에서 warn → `low_band == false` · y 1220에서 warn → true · 공중에서 warn → 마지막 접지 층(`band_source == "ground_last"`) · 지면 더미 wall_x == px → 피격 1 · wall_x − 200(잔류) → 피격 1 · B 벽(+0.45) 판정 1" · "코어 접촉 0 · 격파 → 잔여 1 · `powered_off` · 마크 소거(`_tele_t < 0` · 정지) · `rest_dur == 1.4`" 유지. 약 22 단언.
**⑦ `_p3_chapters_case`(L443~603)**: 유지 = L448~477(등장·1장 SOLID·닿는 자리·시선·몫 소진) 단 SOLID 진입 ≤ 0.05s 안 `beam_aimed` 선행 확인 + `beam_fired(0)` 1회 + `take_damage(999)` 뒤 `floor_hold_t ≤ 0.5` 뒤 chapter 2. 교체 = L479~493 "벽 ≥ 1 + 발판 ≥ 1" → "4s 안 `_p3_front_wall` != null ∧ |x − perch.x| ∈ [60,140] ∧ `_p3_erased` != null ∧ 지운 발판 ∉ {발밑, 자리, 계단 2} ∧ `drawn_platform` 그룹 0" · L495~496 유지(FLEE layer 0) · L500~517 벽 2회 찢김 유지 + "찢김 ≤ 0.1s 안 state SOLID ∧ layer 4 ∧ +0.15 `beam_fired(0)`" · L519~534 거짓 발판 삭제 → "지워진 발판 위에 서면 낙하(y +20) ∧ hp 불변" · L536~546 사거리 → "벽 멀쩡 + perch ± 150 1.0s → FLEE 유지(안 열림)" · L548~564 캠핑 유지 · L566~575 3장에 "`_p3_erased == null` ∧ 착지 0.6s 안 `volley_fired(5)` ∧ 잔해 TELE 1.0s 안". 약 18 단언. VerifyShots p3_chase(`_p3_drawn` 대기)는 `_p3_front_wall` 대기로 교체.
**헤더 L13~27 · tools/README.md RuleSmoke·SentinelAudit 행 갱신.**