# 구현 계획 · 담당 3갈래 · 커밋 5분할

## 담당 A · 보스 코드 (scripts/Enemy.gd · scripts/boss/* · scripts/FalseVeil.gd · Bomb.gd · Bullet.gd · FallingDebris.gd)

### 커밋 ① P1 · 덮개 폐지 + 데크 방전 + 꺼진 안테나 (≈ +190 / −120)
- Enemy.gd: L85~90 dome_* 5변수·시그널 삭제 · L844~845 틱 삭제 · L1612~1615 · L1654~1664 분기 삭제 · `take_damage` 최상단 `if has_meta("retracted"): return true`(SFX·스파크 없음) · `_check_touch_player` rival_node 제외(L1583) 유지.
- Bullet.gd L124~134 유도 스캔에 `has_meta("retracted")` 제외.
- scripts/boss/RivalDome.gd 삭제(+.uid).
- RivalBossDirector.gd: L46 · L52 · L141~166 삭제 · `_init_rival_boss` L109 `_rival_arm_dome` → 켜진 기 `collision_layer 4`, 대기 기 `collision_layer 0` + `set_meta("retracted")` + `modulate.a 0.35`(+8) · `_p1_activate_dormant` L185~188 dome 리셋 → `P1_RISE 0.8` 트윈 끝에 layer 4 + 메타 제거(+12) · 켜진 기마다 `RivalDeckDischarge` 생성(Stage 자식 · `killed`에서 `stop()` · +22) · `_p1_trickle_tick` L222 앞 드론 보장(`P1_DECK_DRONE_MIN` · +10) · 시그널 `p1_transfer` `p1_drone_forced` · `_on_discharge_telegraphed` 첫 1회 VEIL 줄(`_discharge_line_shown`).
- 신규 scripts/boss/RivalDeckDischarge.gd(≈ +130): 상수 11.4 · `setup(mast_x, deck_top)` · 상태 rest/tele/burst · 앵커 감지(요원 발 rect 위 · rest ∧ 직전 종료 ≥ 1.0) · `_check_hit`(ElectricArc.gd L52~60 문법 · `take_hit` 경유) · 가로 아크 6줄 렌더(300×300 · 알파 sin) · 계약 시그널 4종 + `get_rect()`.
- 검증: `--import` → RuleSmoke(⑩ 1차 재작성 동행) · BootSweep 61/0 · InvariantSweep · text_lint · spawn_lint.

### 커밋 ② P2 · 포탄 장판 + 스윕 재작성 + 격벽 삭제 (≈ +250 / −150)
- 신규 scripts/boss/RivalMortar.gd(≈ +140): `setup(pos, dir, platform_x0, platform_x1, surface_y)` · 주기 2.6 · 마크 0.7(FallingDebris TELE 어휘) · Bomb 투사(`leaves_fire = true` · `owner_kind = "mortar"` · `fire_surface_y = 1040` · 보라 틴트 · 비행 1.1 역산: vy0 = (Δy − 0.5·900·1.21)/1.1 · vx = Δx/1.1) · 조준 클램프 · `direction: Vector2`(RivalPowerLink L440 `trap_n.direction` 호환) · 메타 `powered_off` + `set_process(false)` · 계약 시그널.
- Bomb.gd: `fire_surface_y: float = NAN` · `signal exploded(pos, owner_kind, hit_player)` · `_on_body_entered`에서 FirePatch.setup 위치 y를 `fire_surface_y`가 유효하면 그 값으로(+6).
- RivalBossDirector.gd `_start_rival_p2` L346~370: BulletTrap → RivalMortar · 유예 `P2_MORTAR_ENABLE 1.4` · L372~376 위장 가시 삭제 · L385~397 sweep 설정(`cycle` 삭제 · `t = SWEEP_REST − 4.6`) · `_on_p2_node_down` L498~505에 `sweep.rest_dur = RivalSweep.SWEEP_REST_FAST` · `_rival_p2_cutscene` L483 VEIL 줄 교체 · `_p2_bulkhead_spoken` → `_p2_sweep_spoken`.
- RivalSweep.gd 재작성(≈ +90 / −70): SLOTS·active·bulkheads·cycle·소켓 draw 삭제 · 상태 rest → warn(1.2 · 밴드 샘플 `low_band = p.y > BAND_SPLIT` if `target_player_band`) → sweep(A 전연 + `TRAIL_LEN 320` 잔류 판정 · `_second_t` 0.45 뒤 B 벽 폭 ±34) → rest(`rest_dur`) · `_check_player` 3판정 합산 `_hit_done` · `_draw` 잔류 320 그라디언트 + B 얇은 선 · 계약 시그널 · `get_trail_rect()`. RivalSweepBulkhead.gd 삭제.
- 검증: ⑩ 2차 · TrapSweep(BulletTrap 14-1 사용 제거 확인) · BootSweep · InvariantSweep.

### 커밋 ③ P3 · 앞벽 게이트 + 빔 + 파문 + 발판 지우기 (≈ +300 / −180)
- 신규 scripts/boss/RivalGazeBeam.gd(≈ +95): Node2D · `aim(from: Node2D, target: Node2D)` 추적 조준선 → `lock()` 0.15 → `fire()` 히트스캔(layer 1 레이캐스트 · 선분-점 거리 ≤ 21 · `take_hit(1)`) · 잔광 0.2 · 시그널 `aimed` `fired(hit)`.
- 신규 scripts/boss/P3ErasedPlatform.gd(≈ +65): `erase(plat: Dictionary)`: `platform` 그룹 StaticBody2D 중 자식 CollisionShape2D.position == (x, y) 매칭 → `disabled = true`(set_deferred) · 와이어 윤곽(P3Wire 문법) + 전이 0.35 · `mark_by_veil()` 시안 취소선 · `restore()`.
- FalseVeil.gd: `front_wall` · `notify_wall_torn()` · `_begin_gaze()`(빔1/파문/빔2 타이머) · `FLOOR_HOLD_MAX` + `_pending_chapter` · L332 `_fire_volley(3)` → `_begin_gaze()` · L358 FLEE 분기 torn 게이트 · L339 `CH2_SOLID_DUR 1.8` · L336 3.0 · 2장 PERCHED 700px 안 조준선 표시 · `_enter_chapter(3)` `_volley_t = CH3_VOLLEY_INTERVAL − 0.4` + 3장 5연/빔 교대 · 계약 시그널 · `_fire_volley(5)` 호출 시 `volley_fired(5)`.
- DrawnWall.gd: `signal torn_by_shot` · `tear(true)`에서 emit.
- FallingDebris.gd L54: `if cfg.has("first"): _t = interval − float(cfg["first"])`.
- RivalBossDirector.gd: L740~750 슬롯 상수 삭제 · `_p3_draw_region` L926~977 재작성(앞벽 1 클램프/생략 · 지우기 1 · 이전 복원 · torn 시그널 CONNECT_DEFERRED → `_false_veil.notify_wall_torn()` · `_false_veil.front_wall = wall`) · `_on_p3_chapter_changed` ch2 대사 교체 · ch3 `_p3_erased.restore()` · 잔해 cfg `"first": 0.8` · `_veil_assist_tick` 대상 → `_p3_erased`(VEIL 줄 교체) · `_p3_clear_stage_props` 복원 추가 · 첫 앞벽·첫 조준선 VEIL 1회 플래그. DrawnPlatform.gd 삭제.
- 검증: ⑦ 재작성 · VerifyShots p3_chase 대기 조건 교체 · BootSweep · InvariantSweep.

## 담당 B · 하니스 (tools/*)
### 커밋 ④ RivalAudit (≈ +520)
- tools/AuditCommon.gd(봇 2종 · 빌드 적용 · 카운터 · 출력 포맷 · 감시견) · tools/RivalAudit.gd · tools/rival_audit.tscn · SfxPlayer 재생 카운터(`debug_play_counts` · +4) · tools/README.md(RivalAudit 행 신설 · SentinelAudit 행 "미구현 · 골격 재사용 예정" 정정 · RuleSmoke 행 ⑦·⑩ 설명) · RuleSmoke 헤더 L13~27.
- 순서: 커밋 ①~③과 병행 착수 가능(계약 시그널이 없으면 SKIP 출력) · ③ 뒤 전 항목 PASS 확인 · 결과 시간·가동률 실측을 세션 로그에 기록.

## 담당 C · 문서
### 커밋 ⑤ 대사 + 문서 (코드 push와 함께)
- 대사 코드 문자열은 커밋 ①~③에 들어가므로 **각 코드 커밋 전에 무맥락 서브에이전트 검수**(dialogue_lines의 입력 양식 그대로) · 결과 줄 수를 커밋 본문에.
- docs/design/final_boss_rework.md §11(spec_markdown) · docs/dialogue/rival.md §5 P1 방전 줄 · §6 격벽 힌트 삭제 + 스윕 줄 + P2 안내 교체 · §8 #15 교체 · 앞벽 줄 · 조준선 줄 · 지각 보조 교체 · docs/dialogue/veil_ingame.md 40~41행 삭제 · 47행 교체 · 신설 4행 · docs/design/known_issues.md L1181 항목 개정 + 신규 3건("표적 피해 누적 트리거는 17픽에 죽은 기믹" · "앵커 예고는 4볼리 0.882보다 짧게" · "밴드 경계 1000은 지면 이단 점프 정점 1028 위라 강제 피해") · docs/design/backlog.md(안 2 접시 보조 표적 · 맵 레버 결정 · 빔 SFX 자산) · session_logs.

## 공통 규칙
- 물리 콜백 안 스폰 0: `Enemy.killed` · `DrawnWall.torn_by_shot` · `FalseVeil.volley_started/redraw_requested` 연결은 전부 CONNECT_DEFERRED · 해저드는 타이머 구동 Stage 자식 · Bomb FirePatch는 기존 call_deferred.
- 새 class_name 4종 → 모든 하니스 실행 전 `godot --headless --path . --import` 1회(known_issues 220~224).
- 그린 폭 = 판정 폭(상수 공유 · 하니스 geometry_eq).
- em dash 금지 · 대사 조어 금지(tools/text_lint.py 통과).
- push: 커밋 ①~④는 테스트 대상이라 각 커밋 검증 뒤 push · ⑤ 문서는 ④와 함께.
- 갤러리(검증 부담 상한): 카드 4장만 · "안테나 앞에서 선택을 했는가" · "포탄이 코어 옆에 서면 맞는다로 읽혔나" · "P2 화면이 읽히는가" · "벽 뒤의 눈이 이해되는가".