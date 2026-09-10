## tools/SentinelAudit.gd + tools/sentinel_audit.tscn 상세 스펙

### 0. 목적·실행
- 개정 원칙의 지표 5종을 실제 Stage 인스턴스 + 실제 Player 발사 경로로 측정해 PASS/FAIL을 낸다. `tools/BossTimeBench.gd`는 흡수하지 않고 유지(변형 5 "표준 17픽 살보" 추가 · README에 "전 시간 명중 하한 · 모델 교체" 명시). RuleSmoke의 기존 SENTINEL 단언(`_p3_chapters_case` lab: `phase == 3 and hp == p3_threshold and fac not empty`)은 비율 임계에서도 동적 비교라 그대로 유지하고, `restore_phase(4)` 단언 1개만 추가한다.
- 씬: `[node name="SentinelAudit" type="Node"] script = res://tools/SentinelAudit.gd` (boss_time_bench.tscn 골격). `extends Node` · `class_name` 없음 · 보조 클래스는 내부 `class`.
- 실행: `godot --headless --path . --audio-driver Dummy tools/sentinel_audit.tscn`. 종료 코드 0 = 전부 PASS · 1 = FAIL 있음 · 2 = 감시견(600s).
- 옵션(환경 변수): `AUDIT_BUILDS=standard,weak,base`(기본 standard,base) · `AUDIT_CASES=A,B,C,D,E`(기본 전부) · `AUDIT_VERBOSE=1`(프레임 로그).

### 1. 부팅 절차(`_boot_lab(phase_reached: int = 0) -> Node`)
1. `_ready` 첫 줄 `GameState.persist_blocked = true` · 감시견 `create_timer(600.0)` → `quit(2)`.
2. 빌드 적용 `_apply_build(b)`: `GameState.start_main_game()` → `skills = STARTING_SKILLS.duplicate()` · `player_max_hp = 3` · `overflow_hp_bonus = 0` → `for pick in picks: add_skill(pick)`(Settings.gd:549와 같은 경로) → `player_level = 99`(레벨업 pause 차단 · 보스 HP 보너스는 티어 합이라 무관) → `player_hp = effective_max_hp()`. 표준 픽 배열은 `GameState.STANDARD_BUILD_LV18` 상수(하니스 담당이 Settings.gd 지역 변수를 GameState 상수로 승격 · Settings는 그 상수를 참조 · 복제 드리프트 방지).
3. `seen_enemies` 8종(`"elite"` 포함 · 도감 카드 pause 차단) · `current_stage = 8` · `record_route_choice(route_lab, "")` · `current_segment = 0` · `boss_intro_seen_run = true`(인트로 경로 자체를 안 탄다) · `boss_phase_reached = phase_reached` · `playground_active = true`(씬 전환 차단 Stage.gd:10313 + 습관 프로필 제외).
4. `stage = load("res://scenes/stage.tscn").instantiate()` · `add_child` · `get_tree().paused = false` 명시 · 40 process_frame · `boss = stage.get("boss")` null이면 `[AUDIT] FAIL boot boss=null` 후 해당 케이스 중단.
5. 10 process_frame(`restore_phase`의 deferred 소환 완료) · `p = get_first_node_in_group("player")` · 케이스별 보호 설정.
6. `_teardown(stage)`: `paused = false` · `Engine.time_scale = 1.0` · `restrict_combat_input = false` · `boss_phase_reached = 0` · `playground_active = false` · 봇 `_release_all()` · `stage.queue_free()` · 2 process_frame.

### 2. 빌드 정의(상수)
```gdscript
const BUILDS: Array = [
	{"label": "standard_lv18", "picks": GameState.STANDARD_BUILD_LV18},
	{"label": "weak_6tier", "picks": ["fire_boost","fire_boost","multishot","glide","hp","dash_boost"]},  # 09-11 실플레이 당시 근사(6픽)
	{"label": "base", "picks": []},
]
```
(`const`에 오토로드 멤버를 못 담으면(known_issues 214) `var BUILDS`로 `_ready`에서 구성.)

### 3. 봇 2종(전용 · BotDriver 미사용)
BotDriver는 `enemy_bullet` 그룹 회피만 있고(BotDriver.gd:427~437) 보스 예고선·장판·띠를 모르므로 전용 내부 class `_SentinelBot`를 쓴다. `Input.action_press/release` 패턴(:475~480)과 `_release_all`(:667~670)만 차용. 사격은 실제 `attack` 액션(실탄 · 실제 피해 산식 · 탄 수).

**3.1 `_StandBot`(회피 안 함)**: 위치 고정(매 물리 프레임 `global_position = anchor; velocity = 0`) · `facing`을 보스 방향으로 직접 세팅 · `attack` 홀드 · 점프샷 모드(`AIRBORNE_SALVO = true`): 보스가 총구보다 80~140px 위면 `jump` 1틱 펄스. 기본 앵커 데크 2단 중앙 (1100, 524). `clear_protect = false` · `death_transition_enabled = false`(Stage 필드) · 사망 시 `GameState.player_hp`를 기록하고 즉시 `effective_max_hp()`로 복원(측정 계속 · "사망 시점" 1회 기록).

**3.2 `_DodgeBot`(회피 · 규칙 고정 · 봇 튠 = 지표 튠이 되지 않게 규칙을 상수로)**
- 평시: 보스와 수평 거리 120~400 유지 · 같은 높이(|총구 y - 보스 y| ≤ 40)면 지상 사격, 보스가 80~140 위면 점프샷 · 그 외 사격 안 함.
- `sweep_telegraphed` / `sweep_pass_started(idx, y)`: `|feet_y - (y+42)| < 60`이면 다른 발판으로(위 발판이 280px 안이면 점프 경로, 아니면 `drop_through`/가장자리 낙하) · 회피 중 사격 0.
- `sweep_trail` 그룹 노드: 밴드 `band_y ± half_h` 안이면 이탈(위 발판 우선).
- `fire_patch` 그룹 노드: 발밑 x±75 · y 범위면 수평 160px 이탈.
- `purge_started`: 보스 x ±280 안 같은 높이면 구름 밖으로(280px) · 기둥(보스 x±70 아래)이면 측면 140.
- `boss_missile` 그룹(BossMissile에 그룹 추가 · 계약): 200px 안 접근 중이면 `jump` 1틱(두 볼리면 두 번째에 `dash`가 아니라 `jump` · 대시는 쿨 0.56 미충족 확인).
- `self_destruct_started`: 0.6s 반응 뒤 `feet_y ≥ 900`이면 위로 3단 등반 경로(스텝 → 중층 → 상층 · 가장 가까운 x 열) · 이미 상층 이상이면 대기 · `debris` 마커(FallingDebris TELE 상태 · `_drop_x` 읽기)가 자기 발판이면 x 이탈 80.
- `lunge_marker(pos)`: 마커와 x 거리 < 170이면 반대 방향 `dash` 1회(쿨 확인) · 체류(`lunge_dwell_started`) 동안 같은 높이 사격 복귀.
- 입력 펄스: 액션은 1~2틱 press 후 release(`_dash_pulse` 방식) · 케이스 종료 `_release_all`.

### 4. 측정 5종

**① 회피 안 하는 봇 피해/분(`_audit_stand(build)`)**: `_StandBot` 데크 2단 중앙 · `GameState.damage_player` 훅 대신 `p.damaged` 시그널 + `player_hp` 차분으로 피해량 누적. **출처 분해**: 피해 프레임에 활성 위협을 역추적한다: 직전 0.05s 안 `Bomb._explode`(그룹 `bomb` 노드 소멸 + 거리 ≤ 70) → 폭탄 · `fire_patch` 노드 판정 안 → 불 · `_purge_t > 0` 겹침 → 열 방출 · 보스 거리 < 50 → 접촉 · `sweep_trail` 안 → 김 · `boss_missile` 소멸 근접 → 미사일 · `detonated` 같은 프레임 → 자폭 · `lunge_slam` 같은 프레임 → 급습 · 드론 폭탄(`Enemy` 소유 Bomb) → 증원 · 나머지 → 시설. 출력 `[AUDIT] stand dmg/min=%.1f src={bomb:%d fire:%d purge:%d touch:%d trail:%d missile:%d sd:%d lunge:%d minion:%d facility:%d} died_at=%.1fs`. PASS: `dmg_per_min > 0` · 첫 `self_destruct_started` 전 사망 = 참고 PASS(사망 없으면 경고 "위협 부족"). 출처별 ≥ 1 아니면 "닿지 않음" 경고(폭탄·불·열 방출·접촉·김은 표준 빌드에서 FAIL 수준으로 둔다 · 나머지는 경고).

**② 회피 봇 딜 가동률(`_audit_dodge(build)`)**: 매 물리 프레임 두 비율을 센다. (a) **기하 사격 가능**: 보스 중심 ~ 총구 수평 거리 d ≤ 사거리(495 · ms3 718) 이고 `|dy| ≤ 28 + d·tan(20°)`(부채꼴 중 한 발이라도 닿는 조건 · Player.gd:585~588 step 10° · 보스 반높이 28) 이고 봇이 회피 동작 중이 아님. (b) **실제 발사**: 그 프레임에 `attack_cd`가 리셋됨(`get_attack_cd_max()`와 비교). `UPTIME = (a) 프레임 / 전체`, `FIRE_RATIO = (b)`. 페이즈별(1~4 · `boss.phase` + `_fake_destruct_done`로 P4 구분)과 스윕 구간(`_sweep_state != 0`) 별 출력. PASS: 전체 ≤ 0.60 · P1 ≤ 0.35 · 스윕 구간 ≤ 0.25.

**③ 분당 강제 회피(`_forced_dodges`)**: 봇 규칙이 실제로 발동한 회피 액션 중 "대시 한 번으로 안 풀리는 종류"만 카운트: 스윕 패스 높이 변경(패스당 1) · 김 꼬리 이탈 · 불 장판 이탈 · 열 방출 구름/기둥 이탈 · 미사일 두 볼리(쌍당 1) · 자폭 등반 · 급습 마커 이탈 · 잔해 마커 이탈. 격파(또는 TIME_CAP)까지 분당. PASS ≥ 6.

**④ 자폭 전 노출 카운트(`_attach_counters(stage, boss)` · ①② 런 공용)**: 시그널 에지 · 첫 `self_destruct_started` 전까지:
- `sweep_telegraphed` → sweeps · `sweep_pass_started(idx, y)` → sweep_dash(idx 1) / pass2 · `sweep_pass_ended(idx, completed: bool)` → pass_complete · `turn_missiles_fired` → turn_missiles · `sweep_trail` 그룹 노드 추가 수 → trails · `purge_started` → purges(+`purge_ended`로 실효 길이 합) · `bomb_pair_dropped` → bomb_pairs · `fire_patch` 그룹 추가 수 → fire_patches · `steam_vent` 그룹 `is_bursting()` false→true 에지(인스턴스별) → steam_bursts · `stage._boss_facility_nodes` 중 `ElectricArc` `_cycle_t() >= IDLE_DUR + TELE_DUR` 에지 → arc_bursts(상수는 클래스 상수로 읽기) · `boss._debris_nodes` 각 `_state == fd.S.FALL` 에지 → debris_falls(enum 참조 · 값 의존 금지) · `boss.summoned_minions` 신규 instance_id → minions · `lunge_marker` → lunges(P4 · 두 번째 자폭 전) · `overheat_stalled` → stalls(참고).
- 증원 유효성: 개체별 `{spawn_t, spawn_dist, min_dist, caused_hit, absorbed_volley}` · `caused_hit` = 그 개체 소유 Bomb 폭발 또는 접촉으로 피해 · `absorbed_volley` = 그 개체 `take_damage` 호출 ≥ 1(Enemy에 `damaged` 시그널 없으면 `hp` 감소 폴링). PASS: `minions == 4` · 4기 중 ≥ 3기가 (8s 안 300px 접근) 또는 (caused_hit or absorbed) · (a)만이면 경고.
- PASS(표준): sweep_dash ≥ 2 · pass_complete ≥ 2 · trails ≥ 2 · purges ≥ 1 · bomb_pairs ≥ 3 · fire_patches ≥ 3 · steam_bursts ≥ 2 · arc_bursts ≥ 1 · debris_falls ≥ 1 · lunges ≥ 1. 기본 빌드: turn_missiles ≥ 2 · purges 3~5 · steam ≥ 4 추가.

**⑤ 자폭 치명성 + 급습 + 격파 시간(`_audit_detonation()` · 표준 빌드 · 시나리오마다 새 부팅 `_boot_lab(3)`)**:
- 준비: `restore_phase(3)` 상태에서 위협 제거: `for m in boss.summoned_minions: m.set("harmless", true)` · `stage.call("_clear_facility_hazards")` · `for fd in boss._debris_nodes: fd.queue_free(); _debris_nodes.clear()` · `p.clear_protect = false` · `p.barrier_ready = false` · `stage.death_transition_enabled = false` · `player_hp = effective_max_hp()`.
- 배치 1.5s 선행 대기(게임 시간 `create_timer`) 후 `boss.call("_arm_self_destruct")` 직접 호출 · `create_timer(3.7)` 동안 매 프레임 `p.invuln = 0.0` · `barrier_ready = false`.
- 시나리오: (i) 지면 (1100,1220) 고정 → 3 · (ii) 중층 (1290,960) 고정 → 3 · (iii) 상층 (1100,800) 고정 → 0 (낙석 박자: 1.5s 더 기다려 `debris_falls_sd == 4` · 마커 발판이면 피해 1 참고 출력) · (iv) 데크 2단 (1100,524) 고정 → 0 · (v) 지면 중앙에서 0.6s 반응 뒤 보스 반대쪽 `move` + 0.56s마다 `dash` 펄스 수평 도주 → **3**(거리 회피 폐지 단언) · (vi) 지면 중앙에서 0.6s 반응 뒤 3단 등반(스텝 1100,1096 → 중층 1290,960 → 상층 1100,800) → 0 · 등반 완료 시각 < 3.6 기록.
- 급습: (vii) 위장 자폭을 상층 (1100,800)에서 받은 뒤 `lunge_marker` 수신 → 제자리 → `lunge_slam` 피해 == 1 · (viii) 마커 수신 즉시 `dash` 1회 → 0. 체류 중 `boss.hp` 감소 가능(피격 가능 단언 · `take_damage(1)` 1회 → hp -1).
- 격파 시간(결과 · FAIL 아님): `_audit_dodge`의 `killed` 도달 시각(진짜 자폭 전 `boss.killed.disconnect(stage._on_boss_killed)`으로 reveal 컷씬 차단) · 표준 28~45 / 약한 빌드 40~70 / 기본 70~120 밴드 밖이면 경고 출력.

### 5. 불변식(FAIL)
- `floor_hold`: `boss.floor_hold_t`(바닥 도달 뒤 전환까지 누적) 최대 ≤ 3.0s · `floor_hold_t > 0`인 프레임에 `_sweep_state not in [2, 4, 7(탈출)]`이면 FAIL.
- `purge_deadlock`: `_heat >= heat_cap and _purge_cd <= 0 and _sweep_state == 0 and phase_freeze_t <= 0 and not self_destruct_active`가 0.1s 이상 지속되며 `_purge_t == 0` → FAIL.
- `hidden_invuln`: `take_damage(1)` 호출 뒤 hp 불변인데 `phase_freeze_t <= 0 and not self_destruct_active and hp > _phase_floor()` → FAIL(①② 런에서 실탄 피격 프레임 표본).
- `story_simple`: `GameState.story_mode = true`로 별도 부팅 → 30s 동안 sweeps == 0 · purges == 0 · lunges == 0 · 총 격파(전 시간 명중) ≤ 25s.
- `geometry_eq`: `FirePatch.W == BossSentinel.FIRE_PATCH_W` 류 · `_SweepTrail.half_h == TRAIL_HALF_H` · 구름 `reach` · 기둥 `half_w` · 띠 `SD_BAND_Y` = 노드 rect.y · 모두 같은 상수 참조인지 `boss.get_script().get_script_constant_map()`으로 대조.
- `grep_purge`: 소스 grep `vent_t|_window_dmg|VENT_|SELF_DESTRUCT_OUTER` 0건(`FileAccess`로 BossSentinel.gd·Stage.gd 읽어 검사).
- `flash_rate`: `detonated`당 `_screen_flash` 호출 ≤ 1(Stage에 카운터 노출 또는 `screen_fx_enabled=false`로 한 번 더 돌려 플래시 0 확인).
- `restore4`: `_boot_lab(4)` → `phase == 3 and _fake_destruct_done and hp == ceil(max_hp*0.30) and _speed_mul == 1.15 and _debris_nodes.size() == 2 and summoned_minions.is_empty()`.

### 6. 출력 형식
- 줄 형식 `[AUDIT] PASS|FAIL|WARN <케이스.항목> <수치>` · 케이스 요약 `[AUDIT] build=standard_lv18 bot=dodge kill=%.1fs uptime=%.2f(p1 %.2f sweep %.2f) forced/min=%.1f sweeps=%d pass=%d trails=%d purges=%d pairs=%d fire=%d steam=%d arc=%d debris=%d lunges=%d minions=%d/4 floor_hold_max=%.2f` · 마지막 `[AUDIT] ALL PASS` 또는 `[AUDIT] N FAIL (M WARN)` → `quit(0/1)`.
- 정직 수학 검산 줄: `[AUDIT] math quota=(20,24,16,13) heat_cap=(10,12,8) pass_len=2.81s climb_est=4.5s` 와 실측 페이즈 체류를 나란히.

### 7. 헤드리스 함정 대응(known_issues 인용)
1. Stage 단독 부팅 paused 잔존(760~766) → `add_child` 직후 `paused = false`.
2. `--script` 모드 autoload 부재(783~786) → `.tscn` 래퍼 필수.
3. 새 `class_name`(FirePatch.gd)은 `--import` 선행(220~224) → 하니스 실행 스크립트에 `godot --headless --import` 1회 선행 명시 · 하니스 자신은 `class_name` 없음.
4. 물리 콜백 중 스폰 금지(104~109) → 하니스는 노드를 스폰하지 않고 `_arm_self_destruct` 등은 `physics_frame` await 직후(콜백 밖) 호출 · 보스의 deferred 스폰은 1프레임 뒤 반영되므로 카운터는 매 프레임 재스캔.
5. 프레임 수 ≠ 게임 초(985~990) → 모든 대기 `create_timer` · 상태 폴링.
6. 헤드리스 카메라 backtrace 무해(701~703) · BossTimeBench·BootSweep이 헤드리스로 boss를 찾는다 · `boss == null`만 FAIL 방어.
7. 씬 전환에 코루틴이 죽는다(912~920) → `playground_active` + `death_transition_enabled=false` + `killed.disconnect(stage._on_boss_killed)` · `seen_enemies` 8종.
8. `bool(null)` 금지(114~127) → `get()` 결과는 truthiness · 존재 불확실 속성은 `has_method`/`in`으로 확인.
9. 레이캐스트(열 방출 기둥 길이)는 `direct_space_state`가 물리 프레임 안에서만 유효 · 보스 코드가 `_physics_process`에서 계산하므로 하니스는 `purge_column_len` 변수만 읽는다.
10. 동시 실행 금지(user:// 공유) · `Input.action_press`는 헤드리스 동작 · 케이스 끝 `_release_all`.
11. 드론 LOS 레이(Enemy.gd:1274)가 헤드리스에서도 동작하는지 ① 런의 `minion` 출처 ≥ 1로 간접 확인 · 0이면 경고 "드론 폭탄 미확인".

### 8. BossTimeBench · RuleSmoke · README
- BossTimeBench: `VARIANTS`에 `{"label":"표준 17픽 살보(0.30s × [2,2,3,2,2] +16)", "interval":0.30, "salvo":[2,2,3,2,2], "bonus":16}` 추가 · `salvo` 키가 있으면 한 프레임에 발수만큼 `take_damage` · 주석 "배기 폐지 후 = 상시 개방 전 시간 명중 하한 · 08-25 기록과 비교 불가". 상한 300 유지.
- RuleSmoke: 기존 lab 단언 유지 + `restore_phase(4)` 1항목.
- README: 표에 SentinelAudit 행 추가(실행 · 잡는 것 = 지표 5종 + 불변식 8종) · BossTimeBench 행 설명 갱신 · 규칙 절에 "새 `class_name` 추가 시 `--import` 선행" 재확인.