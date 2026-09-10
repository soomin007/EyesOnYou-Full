## 구현 계획 · 두 담당 병렬(파일 겹침 없음)

### 계약 (보스 코드 담당 → 하니스 담당 · 이름 고정 · 첫 커밋에서 먼저 추가)
**시그널(BossSentinel)**: 기존 `killed` · `phase_changed` · `self_destruct_started` · `self_destruct_disarmed` · `overheat_stalled` · `sweep_telegraphed` 유지 · `vent_started` 삭제 · 신설 `purge_started` · `purge_ended` · `sweep_pass_started(idx: int, y: float)` · `sweep_pass_ended(idx: int, completed: bool)` · `turn_missiles_fired` · `bomb_pair_dropped` · `fire_patch_ignited(pos: Vector2)`(Bomb 콜백 경유) · `lunge_marker(pos: Vector2)` · `lunge_slam(pos: Vector2)` · `lunge_dwell_started` · `detonated(pos: Vector2, is_final: bool)` · `floor_reached(phase: int)`.
**변수(읽기 전용)**: `hp` `max_hp` `p2_threshold` `p3_threshold` `phase` `_fake_destruct_done` `_speed_mul` `phase_freeze_t` `self_destruct_active` `self_destruct_t` `stall_t` `_sweep_state`(0 없음 · 1 예고 · 2 패스1 · 3 반환 · 4 패스2 · 5 급습 마커 · 6 돌입 · 7 체류 · 8 탈출 패스) `_sweep_y` `_heat: int` `heat_cap: int` `_purge_t` `_purge_cd` `_purge_pending: bool` `purge_column_len: float` `purge_cloud_reach_now: float` `_transition_pending: int` `_sd_pending: bool` `floor_hold_t: float`(현재 유지 누적 · 전환 시 `floor_hold_max`에 갱신) `floor_hold_max` `hp_display_zero: bool` `summoned_minions` `_debris_nodes`.
**그룹**: `fire_patch`(FirePatch) · `sweep_trail`(`_SweepTrail` · 필드 `band_y` `half_h` `life_t`) · `purge_cloud`(구름 노드 2개 · `reach`) · `boss_missile`(BossMissile.gd `_ready`에 `add_to_group`) · `bomb`(Bomb.gd `_ready`에 `add_to_group("bomb")` · 필드 `owner_kind: String` "boss"/"drone") · `sd_band`(띠 ColorRect).
**상수**: §9.4 이름 그대로 `const`로 두어 하니스가 `get_script_constant_map()`으로 읽는다. FirePatch.gd는 `const W/H/DURATION/TICK`를 BossSentinel 상수와 같은 값으로 두고 하니스가 대조.
**Stage**: `_on_boss_detonated` · `_flash_count: int`(하니스 대조용) · `death_transition_enabled`(기존) · `_boss_facility_nodes`(기존).
**GameState**: `STANDARD_BUILD_LV18: Array`(하니스 담당이 추가 · Settings.gd 참조 교체 · 보스 담당은 건드리지 않음).

### 담당 A · 보스 코드 (파일: scripts/BossSentinel.gd · scripts/Stage.gd 보스 절 6727~7260 · 11290~11299 · scripts/Bomb.gd · scripts/FirePatch.gd(신규) · scripts/FallingDebris.gd · scripts/BossMissile.gd · scripts/Death.gd:125~135 · scripts/GameState.gd:149 주석만)
커밋 1 `refactor(boss): 배기 폐지 + 열 방출 + 페이즈 몫 바닥 + 비율 임계`
- BossSentinel.gd 상수부(:22~47): `HP_PHASE2/3` → `*_RATIO` · `VENT_*` 삭제 · `HEAT_CAP_RATIO` · `PURGE_*` 8개 · `REIGNITE_HP_RATIO 0.30`.
- `apply_hp_bonus`(:584~590) → `max_hp = HP_MAX + bonus; hp = max_hp; _recalc_thresholds()` · `_recalc_thresholds()`: `p2_threshold = round(max_hp×0.70)`, `p3_threshold = round(max_hp×0.35)` · `_ready`에서도 호출(보너스 0 경로).
- `_phase_floor() -> int` · `_phase_quota() -> int` · `heat_cap` 갱신(`_transition_to`·`_reignite`·`restore_phase`에서).
- `take_damage`(:592~649) 재작성: freeze/자폭 return 유지 · 배기·상한 분기 삭제 · `var before := hp; hp = maxi(_phase_floor(), hp - amount); var applied := before - hp; _heat += applied` · `_flash_hit` · 전환/자폭 판정을 `_request_transition(new_phase)` / `_request_self_destruct()`로(돌진 중이면 pending · `floor_reached` emit) · purge 트리거 `_try_begin_purge()`.
- `_physics_process`(:235~305): vent 분기 → `if _purge_t > 0: _purge_process(delta); return` · pending 처리 훅 · `floor_hold_t` 누적(pending 상태 프레임).
- `_begin_purge` / `_purge_process` / `_end_purge` / 내부 class `_PurgeCloud`(Node2D · `_draw` + `_check_hit` · SteamVent.gd:47~58 동형 · 플레이어만) / 기둥 판정(`purge_column_len` = 보스 아래 레이캐스트 layer 1 · 없으면 `GROUND_Y_LAB - y`) · 시각 `_emit_vent_steam` 색 변경 · 라벨 "과열 · 김 배출".
- `_enter_vent`·`_vent_summon`(:714~747) 삭제 · `_enter_stall`(:325) 조건에서 `vent_t` 제거 · 실속 "직결" 분기 삭제.
- Stage.gd: `vent_started` 연결(:6752) 삭제 → `boss.purge_started.connect(_on_boss_purge_started)` · `_on_boss_vent_started`(:6937~6941) → `_on_boss_purge_started`(새 자막) · `_boss_vent_line_shown` → `_boss_purge_line_shown` · `_refresh_boss_hp_bar`(:6808~6832) 청백 분기 삭제 · purge 주황(1.0,0.62,0.25) · `_build_boss_hp_bar`에 70/35 눈금 2개(ColorRect 2×8 · 흰 0.6) · 실속 자막 개정.
- 검증: RuleSmoke lab 케이스 PASS · 헤드리스 부팅 · 창모드 스크린샷 1장(열 방출).
커밋 2 `feat(boss): 2패스 스윕 + 김 꼬리 + 반환 미사일 + 폭탄 쌍·잔류 불 + 미사일 두 볼리 + P1 추적`
- 스윕(:434~504): 상태 3(반환 0.5 · 재조준 · 경로선 재표시 · `_fire_turn_missiles` 2발 0.45 간격 안쪽) · 4(패스 2) · `_sweep_pass` · 돌진 시작 시 `_sweep_line` 0.3s 페이드 · 패스 중 매 프레임 `_SweepTrail` 세그먼트 생성(보스가 지나간 x 구간을 64px 단위 띠로 · 부모에 `call_deferred` 추가 · 그룹 `sweep_trail` · 수명 1.4 · 플레이어당 1회 `_hit_done`) · `_end_pass(idx)`: `sweep_pass_ended` emit · pending 전환/자폭 있으면 처리 후 return · `_sweep_cd` P2 6.5 / P3 4.5 · 첫 스윕 `SWEEP_FIRST_CD` 전환 시 세팅.
- `_transition_to`(:658~690): `_cancel_sweep()` 유지(pending 경로는 패스 종료 뒤 호출되므로 이미 상태 0) · `_heat = 0` · `_purge_pending = false` · `_sweep_cd = SWEEP_FIRST_CD_*` · `emit phase_changed`.
- `_move`(:401~411): P1 분기를 x 추적(77 · dead zone 80)으로 · `HOVER_Y` 유지.
- `_attacks`(:506~536): 폭탄 쌍 타이머(`_bomb_pair_t`) · `_drop_bomb(dx)`: `global_position + Vector2(dx, -40)` · `bomb.leaves_bomb_fire = true` · `bomb.fire_cb = Callable(self, "_on_fire_patch")` · `bomb_pair_dropped` emit · 미사일 두 볼리 타이머(`_missile_second_t` 0.45 · 첫 볼리 `homing = false`).
- Bomb.gd: `var leaves_fire: bool = false` · `var fire_cb: Callable` · `var owner_kind: String = "drone"` · `_ready` `add_to_group("bomb")` · `_on_body_entered(body)`: body가 `player` 그룹이 아니고 `leaves_fire`면 `_spawn_fire.call_deferred(global_position)` → `FirePatch.new()` setup(x, y, W) · `fire_cb.call(pos)`.
- scripts/FirePatch.gd(신규 · `class_name FirePatch` · `--import` 선행): `setup(pos, width)` · `_process`에서 `life -= delta` · 0.5s마다 `_check_hit`(플레이어 feet x±75 · y ∈ [surface-36, surface+8]) · `_draw` 주황 일렁임(폭 150 × 높이 36 · 판정과 같은 상수) · 그룹 `fire_patch` · 적 무피해.
- BossMissile.gd: `add_to_group("boss_missile")` · `var homing: bool = true` 게이트.
- Stage.gd: `_on_boss_sweep_telegraphed` 자막 개정 · `fire_patch_ignited` 연결 → 첫 1회 자막 · P3 경보 문구 개정(:6847).
- 검증: 헤드리스 스모크(스윕 상태 1→2→3→4→0 · trail 노드 ≥ 1 · fire_patch ≥ 1) · 스크린샷 2장(2패스 예고 · 불 장판).
커밋 3 `feat(boss): 자폭 붉은 띠 + 낙석 박자 + 위장→암전→급습 P4 + restore(4)`
- 상수 `SELF_DESTRUCT_INNER/OUTER/DAMAGE_MIN` 삭제 · `CHASE 140` · `FALL_ACCEL 600` · `SD_BAND_Y/DAMAGE` · `SD_DEBRIS_*` · `BLACKOUT` · `REIGNITE_RAMP` · `LUNGE_*` · `BOMB_INTERVAL_P4`.
- `_arm_self_destruct`(:841~856): 링 → `_make_sd_band()`(부모에 ColorRect 0~2200 × 900~1220 · 알파 트윈 0.10↔0.22 0.8s · 윗선 Line2D · 그룹 `sd_band`) · pending 정리.
- `_self_destruct_motion`(:349~366): 값 교체(착지 후 x 추적 140).
- `_detonate`(:884~922): 띠 판정(`p.global_position.y >= SD_BAND_Y → take_hit(3)`) · 띠 안 적 env_killed 3(FallingDebris `_check_enemy_hits` 동형 · `enemy_type == null` 게이트) · 링 팽창 Line2D + 폴리곤 + 파편 10 · `detonated` emit · `_spawn_sd_debris.call_deferred()`(상층 8좌표 중 4곳 · `FallingDebris.trigger_once`) · 위장이면 `_blackout_then_reignite()` 아니면 `_die`.
- FallingDebris.gd: `func trigger_once(x: float, land_y: float) -> void`(1회성 · `_state = TELE` · IMPACT 뒤 `queue_free`) +12.
- `_blackout_then_reignite`: 1.0s 글로우 0 · `hp_display_zero = true` · 보스 정지 무적(`self_destruct_active` 유지) → 0.6s 램프(hp = ceil(max_hp×0.30) · `hp_display_zero = false` · SFX disarm · `self_destruct_disarmed` emit · `_speed_mul 1.15` · phase 3 · `_fake_destruct_done = true`) → `_begin_lunge()`.
- 급습 상태기: `_sweep_state` 5(마커 0.7 · `_LungeMarker` 노드 · `lunge_marker` emit) → 6(돌입 1300px/s → 마커 y-42) → 도착 `lunge_slam` emit · 반경 130 `take_hit(1)` → 7(체류 0.8 · `lunge_dwell_started` · 피격 가능 · pending 자폭이면 체류 끝에 arm) → 8(탈출 패스 · 상태 2 코드 재사용 · 김 꼬리 · 반환 없음) → 0 · `_lunge_cd = 4.5`. `_physics_process`: `_fake_destruct_done and phase == 3`이면 `_lunge_cd` 감소 · 폭탄 P4 1.4 · 미사일·열 방출·일반 스윕 없음.
- `restore_phase`(:695~711): `target = mini(target, 4)` · target 4 분기(위 값 · 잔해 2존 · 소환 없음) · 공통으로 `heat_cap` 갱신.
- Stage.gd: `boss.detonated.connect(_on_boss_detonated)`(플래시 1회 `screen_fx_enabled` 게이트 · 흔들림 18/0.6 · SFX · `_flash_count += 1`) · `_on_boss_self_destruct_started`(:7094~7133) 라벨 초깃값 `"%.1f" % BossSentinel.SELF_DESTRUCT_TIME` · 안내 "붉은 띠 위로 올라가십시오" · `is_final` 분기 자막 · `_on_boss_self_destruct_disarmed`(:7135~7142): 보스 생존이면 `GameState.boss_phase_reached = maxi(.., 4)` + 재점화 자막 개정 · `_spawn_boss`(:6767~6770) `boss_phase_reached >= 4` 경로 · `_refresh_boss_hp_bar` `hp_display_zero`면 0 · 낙석 자막 1회 · `_tick_boss`(:11290) 변경 없음.
- Death.gd:130~135: `ph == 4`면 "[ 보스전 재점화부터 재개 ]". GameState.gd:149 주석 "0~4".
- 검증: 헤드리스 스모크(띠 노드 · detonated 2회 · 급습 상태 에지 · restore(4)) · 스크린샷 2장(띠 · 급습 마커).
커밋 4 `docs(boss): sentinel_rework §9 · final_boss_rework §8 수치 정정 · known_issues 3건 · veil_ingame §7 · 구 주석 정리`(문서만 · push 모아서) · BossSentinel.gd:5·32·647·852·885 구주석 정리는 커밋 3에 포함.
대사 검수: 커밋 1·2·3 각각 커밋 전 무맥락 서브에이전트 검수(dialogue_lines 양식) · 결과 줄 수 커밋 본문.

### 담당 B · 하니스 (파일: tools/SentinelAudit.gd(신규) · tools/sentinel_audit.tscn(신규) · tools/BossTimeBench.gd · tools/README.md · tools/RuleSmoke.gd(restore4 1항목) · scripts/GameState.gd `STANDARD_BUILD_LV18` 상수 1개 · scripts/Settings.gd:536~548 참조 교체)
커밋 H0 `refactor(debug): 표준 빌드 배열을 GameState.STANDARD_BUILD_LV18로 승격`(Settings가 참조 · 동작 불변 · 먼저 push).
커밋 H1 `feat(tools): SentinelAudit 골격 + 부팅 + ① 제자리 봇 + ④ 카운터`: 계약 시그널은 담당 A 커밋 1·2가 올라올 때까지 `has_signal` 가드로 WARN 처리(미구현 항목 = "SKIP").
커밋 H2 `feat(tools): ② 회피 봇 + ③ 강제 회피 + 불변식 8종`.
커밋 H3 `feat(tools): ⑤ 자폭·급습 시나리오 + BossTimeBench 살보 변형 + README + RuleSmoke restore4`.
순서 의존: H3의 ⑤와 불변식 `restore4`는 담당 A 커밋 3 이후 실행 가능 · 그 전까지 SKIP 출력.

### 별도 담당(범위 밖 · 두 담당 완료 후)
- GameInfo.gd 패치 노트(:179 "SENTINEL은 열이 약점" 문구는 유지 가능 · "SENTINEL 재공사" 항목 갱신 · 배기 설명 제거) · docs 미러(README/갤러리 카드 1장 "SENTINEL 한 판 · 돌진이 끝나길 기다리는 느낌 · 김 또 나오네 체감") · 세션 로그.
- 실플레이 전 `godot --headless --import` 1회(FirePatch class_name).