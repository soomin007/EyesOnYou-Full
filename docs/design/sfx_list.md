# 효과음 목록 (SFX)

`assets/sfx/<id>.mp3`로 채울 효과음 전수 목록. 코드에서는 `SfxPlayer.play(id)`로 호출.
각 항목은 짧은 단발(0.1~1.5s) 또는 명시된 loop. 볼륨은 `GameState.sfx_volume` 슬라이더 ×
`SfxPlayer.VOLUME_OFFSETS[id]` 보정으로 결정.

## 표기
- **상태**: ✅ 파일 존재 + 코드 wire-up 완료 / ⬜ 미작업 / ⚠ 파일은 있으나 미사용 또는 미연결
- **우선순위 P0~P2**: P0 핵심 피드백 / P1 시스템 보강 / P2 분위기 연출
- **트리거 코드**: 실제 `SfxPlayer.play()` 호출 위치 (파일:심볼 단위)

## ElevenLabs 사용 가이드
- 영문 prompt가 잘 먹힘. duration_seconds는 ElevenLabs UI에 그대로 입력. prompt_influence 0.4~0.6 권장.
- 게임 톤: **사이버펑크 / 시설 침투 / 정밀한 SF**. 음악적이지 않게, 무톤(non-tonal) 또는 짧은 sub-bass.
- 공통 prefix(원하면 모든 prompt 앞에 붙임): `cyberpunk infiltration game sfx, dry studio recording, no music, no reverb tail, mono`
- 실제 loop 처리: `drone_hover`만 (positional AudioStreamPlayer2D). 결과를 Audacity에서 zero-crossing trim. 그 외 alarm/beep 류는 단발 재생.
- 변주 필요한 SFX(`player_step`, `player_hurt`)는 같은 prompt로 N개 생성 → 코드가 자동으로 `<id>1`, `<id>2` … 인식.

### 청취 부담 원칙 (장시간 플레이 기준)
**고빈도 SFX는 "들리지만 거슬리지 않게"**. 매분 수십 번 듣는 항목(`xp_collect`, `ui_*`, `plate_step_*`, `terminal_typewrite`, `veil_subtitle_in`)은 다음 금지어를 피한다:
- `bright`, `high-frequency`, `sharp`, `metallic ring`, `crystalline`, `chime`, `sparkle`, `stab`, `ping`, `sizzle`
- 대신: `warm`, `muted`, `rounded`, `soft`, `low-mid`, `wooden`, `breath`, `dull`

이벤트성 SFX(`siren_flash`, `boss_*`, `challenge_*`, `levelup`)는 임팩트가 필요하지만 **harshness ≠ impact** · piercing high-freq 대신 **low-frequency 무게**로 임팩트를 만든다.

### 음악 해석 주의 (음 시퀀스가 들어가는 prompt)
ElevenLabs는 음악 용어를 그대로 해석한다 · **모호한 단어는 의도와 다르게 나온다**:
- `chord` = **동시 화음** (도-미-솔 동시 울림)
- `notes / tones` 만 쓰면 **동시인지 순차인지 불명확** → ElevenLabs는 화음으로 해석할 때가 많음
- 순차 멜로디를 원하면 **`sequential` / `played one after another` / `arpeggio`** 같이 명시
- 동시 화음을 원하면 **`chord` / `simultaneous`** 명시
- `two-tone` / `three-note` 같은 표현은 그 자체로 모호 · 항상 sequential/simultaneous 보강
- `phrase` / `sequence` 도 음악 해석상 약함 · sequential인지 다시 강조 필요

빈도 분류:
- **고빈도** (매 분 N회): xp_collect, ui_focus, ui_confirm, ui_slider_tick, plate_step_*, terminal_typewrite, veil_subtitle_in, skill_active_use
- **중빈도** (스테이지당 N회): hp_collect, skill_pick, lever_pull, hatch_open, spike_hit, bullet_impact_*
- **저빈도 / 이벤트** (한두 번): levelup, gate_unlock, siren_flash, challenge_*, stage_clear_chime, arcturus_enter, bestiary_first_seen, boss_alert_text, boss_*, blackout_fade_in

---

## 1. Player

### `player_jump` ✅ P0 (0.2s)
- **트리거**: `Player.gd::_do_jump` (첫 점프 + 더블 점프 둘 다 재사용)
- **현재 보정**: `-10dB` (사용자 피드백 · 너무 큼)
- **prompt**: Short pneumatic jump push, soft fabric whoosh with quick mechanical click at the attack, dry, no reverb.

### `player_land` ✅ P1 (0.25s)
- **트리거**: `Player.gd::_handle_input` floor 착지 순간
- **현재 보정**: `+5dB`
- **prompt**: Soft thud of boots landing on metal grating, low frequency thump with very short metallic tap, dry.

### `player_dash` ✅ P0 (0.35s)
- **트리거**: `Player.gd::_do_dash`
- **현재 보정**: `-8dB`
- **prompt**: Sharp horizontal whoosh with electric crackle layered, fast attack, very short tail, sci-fi dash.

### `player_hurt` ✅ P0 (0.3s, 3 variants)
- **트리거**: `Player.gd::take_hit`
- **prompt**: Quick masculine grunt cut short, layered with low metallic impact, no music, dry. (variant마다 grunt 톤 살짝 다르게)

### `player_death` ✅ P0 (0.7s)
- **트리거**: `Player.gd::take_hit` hp 0 분기
- **prompt**: Heavy body collapse on metal floor, single low thump fading into electronic data corruption glitch, no music.

### `player_step` ✅ P2 (0.15s, 4 variants)
- **트리거**: `Player.gd::_handle_input` 이동 중 timer
- **현재 보정**: `+6dB`
- **prompt**: Soft single boot step on metal grating walkway, dry, mono, no reverb tail.

---

## 2. Combat · 사격 / 폭발

### `bullet_fire` ✅ P0 (0.15s)
- **트리거**: `Player.gd::_try_attack` (multishot이어도 1회)
- **현재 보정**: `-8dB` (너무 큼 · 연발이라 더 부담)
- **prompt**: Suppressed pistol shot, quick metallic pew with subtle electronic snap, very dry, no echo. Tight low-mid body, no high sizzle.

### `bullet_impact_wall` ✅ P1 (0.1s)
- **트리거**: `Bullet.gd::_on_body_entered` StaticBody2D 충돌 (단, `boundary_wall` 그룹 제외 · 맵 끝 경계벽은 무음)
- **현재 보정**: `-5dB`
- **prompt**: Single sharp metallic ping of small caliber bullet hitting steel plate, very short tick, no decay, dry.

### `bullet_impact_enemy` ✅ P0 (0.15s)
- **트리거**: `Enemy.gd::take_damage` / `TutorialDummy.gd::take_damage` (from_dir != 0, 방패 막힘 제외)
- **prompt**: Dull thud of bullet hitting armored synthetic body, low frequency punch with subtle soft impact, dry, no ring.

### `bullet_deflect_shield` ✅ P0 (0.25s)
- **트리거**: `enemy/ShieldBehavior.gd::blocks_hit` 정면 막힘과 엘리트의 폭발 무효 + `TutorialDummy.gd::take_damage` 스킬 더미 튕김
- **prompt**: Loud metallic clang of bullet ricocheting off heavy steel shield, bright high frequency ring with short tail, sci-fi armor deflect.

### `bomb_throw` ✅ P0 (0.2s) · **보스 전용**
- **트리거**: `BossSentinel.gd::_drop_bomb`. (드론은 `enemy_drone_drop`만 재생 · 음향 분리.)
- **현재 보정**: `-2dB`
- **prompt**: Heavy launch thunk of large ordnance leaving a turret · short pneumatic punch with low-mid metallic body, no whoosh tail. Distinctly boss-scale, not handheld.

### `bomb_explode` ✅ P0 (0.5s)
- **트리거**: `Bomb.gd::_explode`
- **현재 보정**: `+6dB`
- **prompt**: Compact close-range explosion, mid-low frequency thump with debris crackle and brief shrapnel hiss, short controlled tail, no big reverb.

---

## 3. Enemy

### `enemy_notice` ✅ P0 (0.26s, 직접 만든 wav, 2026-12-23)
- **트리거**: `enemy/EnemySenses.gd::notice` (적이 요원을 알아챈 순간, 느낌표와 함께)
- **소리**: 짧게 올라가는 두 음. 여럿이 한꺼번에 알아채도 거슬리지 않게 작고 둥글게 만들었다.

### `enemy_grenade_throw` ✅ P0 (0.34s, 직접 만든 wav, 2026-12-23)
- **트리거**: `enemy/GrenadierBehavior.gd::_throw` (유탄이 손을 떠나고 바닥에 표시가 뜨는 순간)
- **현재 보정**: `-3dB`
- **소리**: 안전 고리가 튕기는 쇳소리에 팔을 휘두르는 바람 소리를 겹쳤다. 터지는 소리는 `bomb_explode` 를 함께 쓴다.

### `enemy_patrol_fire` ✅ P0 (0.62s, 셋, 직접 만든 wav, 2026-12-24)
- **트리거**: `enemy/PatrolBehavior.gd::_fire` (Patrol FIRING 상태에서 `EnemyBullet` 발사 시), `BulletTrap.gd`
- **현재 보정**: `-10dB`
- **소리**: 요원의 총보다 낮고 마른 총성. 벽에서 돌아오는 짧은 메아리와 노리쇠 소리가 뒤따른다. 만드는 방법은 `tools/sfx_guard.py` 에 있다.
- 받아서 쓰던 파일은 가장 큰 순간도 요원의 총보다 20dB 작아서 게임에서는 들리지 않았다.

### `enemy_sniper_charge` ✅ P0 (0.45s)
- **트리거**: `enemy/SniperBehavior.gd::_start_aim` (조준선 생성 순간), `enemy/CallerBehavior.gd::_tick_cycle` (호출 예고 시작)
- **prompt**: Rising electric hum charge-up, faint pulsing rhythm at increasing rate, ends WITHOUT release/click, sci-fi targeting laser warming up. Should sound incomplete on its own · paired with sniper_fire.

### `enemy_sniper_fire` ✅ P0 (0.18s)
- **트리거**: `enemy/SniperBehavior.gd::_fire`
- **prompt**: Sharp cracking high-velocity rifle shot, bright snap with brief tail, distinctly louder and harsher than enemy_patrol_fire, single shot only.

### `enemy_drone_hover` ✅ P1 (3s seamless loop) · **positional, AudioStreamPlayer2D**
- **트리거**: `enemy/DroneBehavior.gd::_attach_hover_sound` · 드론 spawn 시 1회 attach 후 자동 loop. SfxPlayer 경유 안 함.
- **거리 감쇠**: `max_distance=900px`, `attenuation=1.6` (가까울수록 가속 커짐). base `volume_db=-14dB`에 `GameState.sfx_volume` 동기화.
- **prompt**: Steady low electric drone hum with quadcopter rotor whine layered on top, seamless 3-second loop, no variation across the loop. The loop must be cleanly cuttable · no fade in/out within the sample. Texture should be present but unobtrusive so multiple drones don't cumulatively overwhelm.

### `enemy_drone_drop` ✅ P1 (0.2s)
- **트리거**: `enemy/DroneBehavior.gd::_drop_bomb` (드론이 폭탄 투하 직전)
- **현재 보정**: `-8dB` (너무 큼)
- **prompt**: Brief mechanical release click followed by faint object detachment whoosh, dry, subtle. NOT explosive · just the moment of release.

### `enemy_bomber_beep` ✅ P0 (1.5s, loop+accelerating recommended)
- **트리거**: `enemy/BomberBehavior.gd::_tick_stalking` ARMING 진입 1회 (현재 단발 · 추후 loop 전환 검토)
- **prompt**: Electronic warning beep that accelerates from slow (≈3Hz) to fast (≈10Hz) over 1.5 seconds, single pulse tone, sci-fi proximity arming alarm. Each pulse should be very short and clean.

### `enemy_bomber_explode` ✅ P0 (0.6s)
- **트리거**: `enemy/BomberBehavior.gd::_explode`
- **prompt**: Closer compact explosion than bomb_explode, sharper attack, slight glass-and-metal debris crackle, brief sub-bass thump under, no long tail.

### `enemy_hurt` ✅ P0 (0.12s, variants OK)
- **트리거**: `Enemy.gd::take_damage` (hp > 0)
- **현재 보정**: `-4dB`
- **prompt**: Brief mechanical buzz layered with a subtle low robotic grunt, dry. Short · should not linger past 0.15s.

### `enemy_death` ✅ P0 (0.36s, 둘, 직접 만든 wav, 2026-12-24)
- **트리거**: `enemy/EnemyBehavior.gd::on_death` (Bomber 제외 · `BomberBehavior._explode`가 죽음 소리 역할)
- **현재 보정**: `-3.5dB`
- **소리**: 방탄판이 깨지는 짧은 소리와 가슴에 오는 울림. 만드는 방법은 `tools/sfx_down.py` 에 있다.
- 받아서 쓰던 파일은 21Hz 의 울림뿐이라 노트북과 폰에서는 들리지 않았고, 소리의 여유만 잡아먹어 다른 소리를 찌그러뜨렸다.

### `body_fall` ✅ P0 (0.62s, 셋, 직접 만든 wav, 2026-12-24)
- **트리거**: `gfx/ActorRig.gd::_advance_dying` (쓰러진 몸이 바닥에 닿는 순간. 높은 데서 떨어지면 그만큼 늦게 난다)
- **현재 보정**: `-5.5dB`
- **소리**: 골반과 어깨가 차례로 바닥에 닿고, 놓친 총과 탄창이 달그락거린다.

### `shell_fall` ✅ P1 (0.80s, 둘, 직접 만든 wav, 2026-12-24)
- **트리거**: 위와 같은 자리에서 드론과 방해 장치가 낸다(`DroneRig.gd`, `JammerRig.gd` 의 `thud`)
- **현재 보정**: `-4.5dB`

### `cover_break` ✅ P1 (1.05s, 둘, 직접 만든 wav, 2026-12-24)
- **트리거**: `DestructibleCover.gd::_break` (엄폐물이 무너지는 순간)
- **현재 보정**: `-2dB`
- **소리**: 판이 갈라지고 조각이 바닥에 쏟아진다. 예전에는 `enemy_death` 를 빌려 써서 들리지 않았다.

---

## 4. Boss (SENTINEL)

### `boss_phase_change` ⬜ P0 (0.6s)
- **트리거**: `BossSentinel.gd::_transition_to` (P1→P2, P2→P3 진입 순간)
- **prompt**: Heavy mechanical impact with deep sub-bass slam, brief electronic surge tail, ominous sci-fi power-up. Should feel weighty and final · the boss is entering a new phase.

### `boss_missile_launch` ⬜ P1 (0.25s)
- **트리거**: `BossSentinel.gd::_fire_missiles` (좌/우 두 발이지만 1회 재생)
- **prompt**: Compact twin missile launch hiss with mechanical ka-chunk, dry, slight metallic resonance, no reverb. Two-burst feel implied even though it's a single sample.

### `boss_hurt` ⬜ P1 (0.2s)
- **트리거**: `BossSentinel.gd::take_damage` (hp > 0)
- **prompt**: Heavy metallic dull impact, deeper and more resonant than enemy_hurt, brief electronic shudder tail, NO grunt · purely mechanical.

### `boss_self_destruct_alarm` ⬜ P0 (3s seamless loop)
- **트리거**: `BossSentinel.gd::_arm_self_destruct` (HP가 HP_SELF_DESTRUCT 이하로 떨어진 순간 · 현재 단발 재생, 추후 loop 전환 검토)
- **prompt**: Loud urgent mechanical klaxon repeating roughly every 0.6s, slight metallic clang on each pulse, low-mid alarm tone, seamless 3-second loop, dread-inducing sci-fi self-destruct warning.

### `boss_self_destruct_disarm` ⬜ P1 (1.2s)
- **트리거**: `BossSentinel.gd::_die` (자폭 전 처치한 경우 · 카운트다운 진행 중)
- **prompt**: Power-down hum descending in pitch over 1 second, system relaxing, soft electronic sigh tail. Sense of relief · the threat just got neutralized.

### `boss_death` ⬜ P0 (1.6s)
- **트리거**: `BossSentinel.gd::_die`
- **prompt**: Massive mechanical explosion with prolonged metallic tearing tail, sub-bass slam followed by debris and brief electric arcs fading. Should sound bigger than enemy_bomber_explode.

> **제거됨**: `boss_charge_telegraph` / `boss_charge_dash` · BossSentinel은 charge 공격이 없음 (bomb + missile + self-destruct only). 기존 design doc 잔재.

---

## 5. Pickups / Skills

### `xp_collect` ✅ P0 (0.15s) · **고빈도 / poly**
- **트리거**: `ExpOrb.gd` magnet 흡수
- **prompt**: Single very soft brief pickup sound with warm low-mid body, like a muted soft impact or rounded thud (NOT a plucked string, NOT a chime, NOT a bell), no high sparkle, no metallic ring, decays naturally in 0.15s. Designed so many can overlap without harshness · must remain pleasant after hundreds of plays.

### `hp_collect` ✅ P0 (0.35s)
- **트리거**: `HpOrb.gd` 흡수
- **prompt**: Brief soft muted whoosh of warm air being absorbed, completely non-tonal · no pitch, no chord, no chime, no bell character. Single low-mid body like a cushioned cloth settling or a quiet exhale. Dry, 0.35s gentle decay.
- **참고**: "heal/restoration/health" 같은 단어는 ElevenLabs가 bright fantasy chime으로 해석함 → prompt에서 의도적으로 제거. 대신 물리적 이벤트(공기 흡수/천 접힘)로 묘사.

### `heal_shard` ✅ P0 (0.20s, 직접 만든 wav, 2026-12-23), 처치마다 날 수 있음
- **트리거**: `HealShard.gd::_arrive` (회복 조각이 요원에게 닿은 순간)
- **현재 보정**: `-4dB`. 모인 개수만큼 피치를 1.00, 1.09, 1.18, 1.27 로 올려서 몇 개째인지 귀로도 안다.
- **소리**: 나무 건반을 손가락으로 누른 듯한 짧고 낮은 울림에 숨소리를 조금 얹었다. 네 개가 차면 `hp_collect` 가 이어진다.

### `near_dodge` ✅ P0 (0.42s, 직접 만든 wav, 2026-12-23)
- **트리거**: `Player.gd::_near_dodge` (대시의 무적 시간에 적의 공격을 받아 낸 순간, 1.5초에 한 번까지)
- **현재 보정**: `-2dB`
- **소리**: 스쳐 간 바람이 낮아지며 멀어지고, 그 아래에서 낮은 울림이 한 번 눌린다.

### `levelup` ✅ P0 (0.7s) · **이벤트성**
- **트리거**: `LevelUpOverlay.gd` 진입
- **prompt**: Three warm rounded notes played sequentially one after another in rising pitch (like do-mi-sol arpeggio, NOT a chord), each note brief and clean, mid-low body without crystalline shimmer or high sparkle, decisive but not piercing, total duration 0.7s with gentle decay on the last note.
- **참고**: "chord" 쓰면 동시 화음으로 해석됨 → `sequentially one after another` + `NOT a chord` 명시.

### `skill_pick` ✅ P1 (0.22s)
- **트리거**: `LevelUpOverlay.gd` 카드 confirm
- **prompt**: Muted digital tap of selection, soft warm low-mid click, no holographic sweep or sparkle, dry and brief, 0.22s.

### `skill_active_use` ✅ P0 (0.25s) · **고빈도**
- **트리거**: `Player.gd::_try_skill` (액티브 스킬 발동 · 폭발물 등)
- **prompt**: Brief warm pneumatic release with muted low-mid punch, sci-fi gadget engaging, no electric zap or crackle, no high frequencies, dry and focused.

---

## 6. Environment / Hazards

### `spike_hit` ✅ P0 (0.18s)
- **트리거**: `StageTerrain.gd` spike 충돌 처리
- **prompt**: Single dull low-mid body impact with brief muted thud, mechanical NOT vocal, no metallic ring, no high-frequency stab, grounded and brief 0.18s.

### `lever_pull` ✅ P0 (0.35s)
- **트리거**: `LeverInteractable.gd::try_pull`
- **prompt**: Heavy mechanical lever motion, low-mid ratchet body with weighted contact thunk, dry industrial, no metallic resonance or high overtones.

### `plate_step_inactive` ✅ P2 (0.24s, 직접 만든 wav, 2026-12-24) · **고빈도**
- **트리거**: `PressurePlate.gd` armed=false 상태에서 step
- **소리**: 전기가 끊긴 발판이 둔하게 눌린다. 눈길을 끌지 않게 작다(`tools/sfx_site.py`).

### `plate_step_active` ✅ P0 (0.3s) · **고빈도**
- **트리거**: `PressurePlate.gd` armed plate stepped
- **prompt**: Soft pneumatic engage click followed by a single brief warm power-on hum in mid-low range (single sustained tone, not a melody), plate confirming under foot, no bright chime or sparkle, total 0.3s.

### `hatch_open` ✅ P1 (0.55s)
- **트리거**: `StageSecrets.gd::_open_hatch`
- **prompt**: Gentle pneumatic release with low-mid panel sliding, soft motor whir, dry and unobtrusive, no sharp hiss.

### `drop_platform_descend` ✅ P1 (1.0s, 직접 만든 wav, 2026-12-24)
- **트리거**: `StageSecrets.gd::_descend_drop_platform`
- **소리**: 유압이 빠지는 소리와 함께 발판이 내려와 자리를 잡는다.

### `debris_near`, `shutter`, `water_rise`, `boss_sweep` ✅ P1 (직접 만든 wav, 2026-12-24)
- **트리거**: 차례로 `FallingDebris.gd`(천장이 갈라짐), `CycleShutter.gd`(셔터가 내려옴), `WaterLevel.gd`(물이 차오름), `drill/DrillBoss.gd` 와 `final/FinalBare.gd`(보스가 자리를 옮김)
- 예전에는 모두 `drop_platform_descend` 를 작게 틀었는데, 그 파일이 20Hz 의 울림이라 노트북과 폰에서는 들리지 않았다. 만드는 방법은 `tools/sfx_site.py` 에 있다.

### `gate_unlock` ✅ P0 (0.55s) · **이벤트성**
- **트리거**: `StageChallenge.gd` 도전방 게이트 fade
- **prompt**: Warm low magnetic disengage with muted panel slide, sci-fi access tone in mid range, no electric click sparkle, satisfying without harshness.

### `siren_flash` ✅ P0 (0.8s) · **이벤트성**
- **트리거**: `StageChallenge.gd::_play_siren_flash`
- **prompt**: Two short mid-low alarm whoops in quick succession (≈0.3s apart), warm warning tone, urgent but NOT piercing · no high-frequency klaxon edge.

### `blackout_fade_in` ✅ P1 (1.2s) · **이벤트성**
- **트리거**: challenge_dark_root fade in
- **prompt**: Deep ominous sub-bass swell rising slowly, oppressive sci-fi atmosphere, no high frequencies, ends sustained in low register.

### `train_near` ✅ P0 (2.2s, 직접 만든 wav, 2026-12-24)
- **트리거**: `TrainHazard.gd` 의 예고가 시작되는 순간. 길이가 예고 시간과 같아 소리가 끝나는 때에 열차가 온다.
- **소리**: 레일이 먼저 가늘게 울고, 낮은 울림과 바퀴가 이음매를 밟는 소리가 두 번씩 짝지어 커진다. 폰의 작은 스피커에서는 낮은 울림이 사라지므로 바퀴 소리가 때를 알린다.

### `train_pass` ✅ P0 (1.6s, 직접 만든 wav, 2026-12-24)
- **트리거**: `TrainHazard.gd` 에서 열차가 지나가기 시작하는 순간. **보정** `-3dB`
- **소리**: 바람과 바퀴 소리가 한꺼번에 쏟아지고 0.6초 뒤부터 멀어진다.

### `beam_near` ✅ P0 (1.25s, 직접 만든 wav, 2026-12-24)
- **트리거**: `SweepBeam.gd` 에서 수색등이 켜질 때와 다시 훑으려고 예고할 때. **보정** `+3dB`, 자리마다 -6, -2dB
- **소리**: 접점이 붙는 철컥 소리 뒤에 안정기가 웅 하고 울리고, 등을 돌리는 모터가 따라 돈다.

### `challenge_clear` ✅ P0 (0.7s) · **이벤트성**
- **트리거**: 도전방 골 도달
- **prompt**: Two or three soft warm rounded tones played sequentially one after another in rising pitch (arpeggio style, NOT simultaneous chord), each tone brief with gentle attack, relieved feeling, no crystalline sparkle or high shimmer, total 0.7s with soft decay on the last tone.

### `challenge_fail` ✅ P0 (0.55s) · **이벤트성**
- **트리거**: `StageChallenge.gd::_challenge_fail`
- **prompt**: Low descending muted tone of failure, warm mid-low body, abrupt but not harsh, dry, no buzzer edge or high-frequency cut.

---

## 7. UI / Menu

### `ui_focus` ✅ P1 (0.06s) · **고빈도 / 거의 안 들릴 정도**
- **트리거**: 메뉴 버튼 focus_entered
- **prompt**: Almost imperceptible soft tap, very brief muted mid-tone tick, no high-frequency edge, designed to be felt more than heard.

### `ui_confirm` ✅ P0 (0.14s) · **고빈도**
- **트리거**: 메뉴 버튼 pressed
- **prompt**: Two soft warm muted tones played in very quick succession (one after another, NOT simultaneous), brief low-mid body, no chime brightness or sparkle, dry total 0.14s.

### `ui_cancel` ✅ P1 (0.12s)
- **트리거**: ESC / B
- **prompt**: Brief low descending muted click, soft negative tone, no sharp edge, dry 0.12s.

### `ui_slider_tick` ✅ P2 (0.05s) · **최고빈도 / 가장 부드러워야**
- **트리거**: volume slider 값 변경
- **prompt**: Micro soft tick, single muted grain, extremely brief, no tonal character, nearly subliminal · many can fire in rapid succession without fatigue.

### `ui_pause_open` ✅ P2 (0.25s)
- **트리거**: pause overlay open
- **prompt**: Soft muffled woosh pulling inward, brief low-frequency dip, warm sci-fi pause-in, no sharp transient or high air.

---

## 8. Story / Special

### `veil_subtitle_in` ✅ P2 (0.12s) · **고빈도 / 대사마다**
- **트리거**: VEIL 자막 fade in
- **prompt**: Faintest soft data tick, very brief muted comm chirp at low volume, no high-frequency edge · must not interrupt the spoken line or fatigue the listener.

### `arcturus_enter` ✅ P1 (0.9s) · **이벤트성**
- **트리거**: `ArcturusDocumentOverlay.gd` 진입
- **prompt**: Deep ominous low swell with soft paper rustle and hush, warm mysterious archive opening, sense of stepping into something older, no high frequencies.

### `terminal_typewrite` ✅ P2 (0.05s, one-shot click; code loops per char) · **최고빈도 / 글자마다**
- **트리거**: ARCTURUS 문서 타자 per-char
- **prompt**: Very soft muted key tap, brief warm wooden-like click without mechanical edge or resonance, extremely short, designed to layer hundreds of times without becoming harsh.

### `bestiary_first_seen` ✅ P2 (0.35s) · **이벤트성**
- **트리거**: `BestiaryData.gd::mark_enemy_seen` 첫 조우
- **prompt**: Warm low resonant tone, single rounded note of catalog acknowledgment, brief weight without bell sparkle or high overtones.

### `stage_clear_chime` ✅ P1 (0.7s) · **이벤트성**
- **트리거**: `StageClear.gd::_begin_clear_sequence`
- **prompt**: Three soft warm notes played sequentially one after another in rising pitch (arpeggio style, NOT a chord), each note rounded and brief, mid-low warmth without crystalline ring or sparkle, satisfied accomplishment feeling, total 0.7s with gentle decay on the last note.

### `boss_alert_text` ✅ P1 (0.3s) · **이벤트성**
- **트리거**: `StageSubtitles.gd::_show_boss_alert`
- **prompt**: Low warm alarm sting with mid-range warning pulse, danger emphasis through weight not piercing edge, no high-frequency stab, brief 0.3s.

---

## 코드 연결 메모

- 파일 위치: `assets/sfx/<id>.mp3`. 확장자 mp3/ogg/wav 모두 가능 (`SfxPlayer._SFX_EXTENSIONS` 순서대로 시도).
- variant: `<id>1.mp3`, `<id>2.mp3` … 자동 등록. `SfxPlayer.play(id)`가 무작위 하나 재생.
- 볼륨 보정은 `scripts/SfxPlayer.gd::VOLUME_OFFSETS` 사전에 dB 값 추가.
- loop 처리: `drone_hover`만 `AudioStreamPlayer2D` positional loop (`enemy/DroneBehavior.gd::_attach_hover_sound`). `enemy_bomber_beep` / `boss_self_destruct_alarm`은 단발 재생 유지 결정.
- 신규 SFX ID 추가 시 `KNOWN_SFX` 배열에도 등록.

---

## 밝은 방의 효과음 (2026-12-25, 새로 지은 것이 기본이다)

사용자가 "예전 효과음들이 좀 구린 것 같다"고 해서 위의 목록 가운데 자주 나는 것들을 새로 지었다. 처음 지은 서른네 가지를 해 본 사용자가 대체로 더 낫다고 하면서도
소리들이 서로 비슷하고 다 총소리 같다고 해서, 소리마다의 모양을 먼저 정하고(`docs/design/sfx_map.md`) 일흔두 가지를 다시 지었다. 이제 이것이 기본이다.
12월 26일에는 사용자가 장면마다 골라 준 답을 읽고, 요원의 총과 발소리를 뺀 열세 장면의 소리를 한 번 더 다듬었다(`sfx_map.md` 의 "사용자가 들은 결과").

- 예전 소리는 웹에서 주소에 `?sfx=old` 를 붙이거나 컴퓨터에서 환경 변수 `EOY_SFX=old` 를 주면 들린다. 그때는 새 소리의 묶음을 받지 않는다.
  어두운 방에서는 `NightSound` 가 먼저 답하고, 거기서 맡지 않는 소리(경험치, 레벨업, 메뉴)만 이 묶음에서 난다.
- `tools/sfx_day.py` 가 소리를 지어 `assets/bgm/day/fx.mp3` 한 파일에 이어 붙이고 자리표를 `scripts/DayCues.gd` 에 적는다. `scripts/DaySound.gd` 가 튼다.
  소리마다 어떻게 지었는지는 `sfx_day.py` 의 함수 첫 줄에 있다. 두 파일은 손으로 고치지 않고 도구를 다시 돌린다.
- 바뀌는 것은 들리는 소리뿐이다. 언제 어디서 얼마나 크게 나는지와 소리 자막은 `SfxPlayer` 가 예전 그대로 정하고, 게임의 주사위는 굴리지 않는다(`RuleSmoke` 의 `new_sfx`).
- 크기는 `scripts/SfxTier.gd` 의 다섯 층이 정한다(2026-12-27 사용자 지시). 소리마다 예전 소리의 크기에 맞추던 것은 그만두었다. 층의 표는 `docs/design/sfx_map.md` 의 "크기의 층"에 있다.
  부르는 자리의 dB 는 0 이 기본이다. 멀거나 되풀이되어서 줄일 때만 음수를 적고, 키우려고 양수를 적지 않는다. 크게 들려야 하면 층을 옮긴다.
  새 소리를 더하면 층의 표에 이름을 넣고 `sfx_day.py` 로 짓는다. 옛 파일을 그대로 쓰는 소리는 `sfx_level.py --set` 이 `VOLUME_OFFSETS` 를 층에 맞춰 다시 쓴다.
  `python tools/sfx_day.py --table` 이 소리마다의 크기를 적는다.
- 소리 하나를 여러 자리에서 빌려 쓰던 곳은 자리의 이름(cue)으로 갈린다. 전기에 닿으면 `play_at("spike_hit", …, "arc_hit")` 처럼 부른다. 예전 소리를 켜면 빌린 소리가 그대로 나고,
  새 소리에서는 그 자리의 소리가 난다. 어느 자리가 무엇을 빌렸는지는 `DayCues.LIKE` 에 있다.
- 저격수의 겨눔과 호출병의 부름처럼 도중에 깨질 수 있는 예고는 깨지는 순간 소리도 멎는다. `SfxPlayer.play_at` 이 돌려준 번호로 `hush` 를 부른다.
  겨누는 소리는 조준 시간마다 하나씩이다(`enemy_sniper_charge`, `sniper_quick`, `sniper_nest`). `sfx_day.py` 가 `SniperBehavior.gd` 의 상수를 읽어 짓고, 상수를 고친 다음 다시 짓지 않으면 `--check` 가 알린다.
- 두 시험판에서만 나는 소리는 묶음이 다르다(아래 두 표). 예전 소리 한 벌에는 없는 이름이라서, 예전 소리로 들을 때와 묶음을 아직 받지 못했을 때는
  `DayCues.STAND` 에 적은 비슷한 예전 소리가 그 크기와 높이로 대신 난다. 예전에 소리가 없던 자리는 대신할 것도 없어서 조용하다.
- 끊이지 않고 이어지는 소리는 `SfxPlayer.loop` 로 받아 부르는 쪽이 제 재생기로 튼다. 되풀이할 때 틈이 생기지 않게 누르지 않은 채로 묶음의 끝에 붙여 두었다(`DayCues.LOOP`).
- 사용자가 새것을 고르지 않은 소리는 `DaySound.SKIP` 에 이름을 적으면 예전 소리로 돌아간다.
- 게임에서 나는 봉우리에는 층마다 천장이 있다(`sfx_day.py` 의 `CEILING`). 1층은 -5.5dB, 2층은 -6.5dB, 3층은 -8dB, 나머지는 -9dB 이다. 세 갈래로 쏘는 총은 한 프레임에 셋이
  벽이나 적에 맞으므로 그런 소리는 3dB 를 더 낮춘다. `sfx_day.py` 가 넘는 것의 꼭대기만 눌러 낮추고 크기를 다시 맞춘다.
- 묶음은 1057KB 이다. 웹에서는 게임이 켜진 다음 뒤에서 받고, 받는 동안에는 예전 소리가 난다. 처음에 받아야 게임이 켜지는 파일(wasm 과 pck)은 늘지 않았다.
  같은 때에 받는 다른 것은 조금 밀린다. 초당 20메가비트에서 세 번 재어 가운데 값을 보면 첫 방의 그림이 0.3초쯤, 타이틀 곡이 0.4초쯤 늦게 온다(타이틀을 거치지 않고 방으로 바로 들어갈 때).
  받는 주소에는 묶음의 내용으로 지은 글자(`DayCues.MARK`)가 붙어서, 소리를 고치면 브라우저가 쥐고 있던 것을 쓰지 않는다. 표와 크기가 다른 파일도 쓰지 않는다.
  나머지 셋은 그 시험판을 여는 쪽이 `SfxPlayer.bring` 으로 부를 때 받는다. 끊고 잇는 소리가 `day_line`(165KB), 지하철과 붕괴 갱도에서만 나는 소리가 `day_cut`(434KB), 최종 보스전에서만 나는 소리가 `day_thread`(323KB)이다.
  부르는 것을 잊으면 그 소리를 처음 낼 때 받기 시작한다.

지하철 시험판의 소리는 부르는 쪽이 크기를 적지 않아도(0 dB, 높이 1.0) 알맞게 난다. 왜 이렇게 지었는지는 `docs/design/sfx_map.md` 의 "끊고 잇기"에 있다.

| 이름 | 나는 순간 | 길이와 박자 |
|---|---|---|
| `box_knock` | 배전함이 첫 발을 맞는다. 두 발이 남았다 | 0.2초 |
| `box_loose` | 배전함이 둘째 발을 맞는다. 한 발이 남았다. 그만 쏘아 뚜껑이 도로 닫힐 때는 `light_clunk` 를 4dB 작고 높이 1.5 로 쓴다 | 0.3초. 뚜껑이 네 번 덜그럭거린다 |
| `line_cut` | 옛 VEIL 의 케이블이 끊긴다 | 큰 소리는 0.36초 만에 끝나고, 풀린 끝이 0.42초에 바닥을 때린다 |
| `veil_cut` | 우리 VEIL 의 케이블이 끊긴다. 지하철에서는 역의 회선을 끊을 때 한 번 난다 | 위와 같고, 꺼지는 울림이 맑다 |
| `veil_take` | 배전함의 등이 깜빡이다 하늘빛으로 켜지며 VEIL 이 장치를 이어받는다. `CutBox.wake` 와 함께 부른다 | 0.2초에 닿고 1초쯤 맑게 남는다 |
| `drive_grip` | 장갑 낀 손이 드라이브를 잡는다(`DriveReveal`) | 0.3초. 가죽이 두 번 닿고 짧게 눌린다 |
| `drive_out` | 드라이브가 빠지면서 VEIL 이 꺼진다 | 0.35초 만에 꺼지고 꼬리가 없다. 그다음 3초는 아무 소리도 내지 않는다 |
| `line_retake` | 옛 VEIL 이 장치를 도로 빼앗거나, 마지막 장면에서 VEIL 의 케이블을 제 머리에 꽂는다. `plug_in` 의 꽂히는 대목이다 | 첫머리에 한 번 물리고 0.25초에 끝난다 |
| `old_breath` | 옛 VEIL 이 처음으로 말을 건다 | 1.2초 동안 벌어졌다 닫힌다 |
| `box_drop`, `box_lid` | 뜯긴 함과 뚜껑이 바닥에 부딪힌다 | 함은 튈 때마다 부르는 쪽이 줄인다. 뚜껑은 0.4초 동안 튀다 눕는다 |
| `turret_turn` | 빼앗은 포탑이 깨어나 돌아선다 | 0.16초에 멎는다 |
| `turret_aim` | 옛 VEIL 의 포탑이 겨눈다. 겨눔이 깨지면 `hush` 로 멎게 한다 | 0.43초에 선이 굳고 0.62초에 쏜다 |
| `gun_ours` | VEIL 의 포탑이 쏜다. 자막 이름은 `turret_fire` 그대로이다 | 0.2초 |
| `train_call` | VEIL 이 부른 열차가 경적을 울린다 | 0.52초를 분다 |
| `train_stop`, `train_go` | 열차가 멎는다. 떠난다 | 멎을 때는 공기가 1초쯤 빠진다. 떠날 때는 0.26초부터 쇠고리가 차례로 당겨진다 |
| `train_grab` | 달리던 열차가 붙잡힌다. `line_retake` 와 함께 부른다 | 0.24초부터 다섯 번 들이받는다 |
| `train_slam` | 열차가 사람을 친다. 한 번 지나가는 동안 처음 한 번만 부른다 | 0.8초 |
| `shutter_burst`, `panel_fall` | 셔터가 뚫리고, 철판이 하나씩 바닥에 떨어진다 | 1.2초, 한 장에 0.6초 |
| `gate_up`, `gate_down`, `gate_land` | 선로의 문이 올라가고, 내려오고, 바닥에 닿는다 | 0.55초, 0.39초, 0.4초 |
| `beam_knock` | 열차 위에서 낮은 들보에 걸린다 | 두 번 맞고 1초쯤 운다 |
| `lamp_lit` | 등이 하나씩 켜진다. 부르는 쪽이 음을 올린다 | 0.4초 |
| `station_wake`, `station_rest` | 역을 맡긴다. 멈춘다. 둘 다 `hush_music` 으로 곡을 똑같이 물린다 | 3.2초, 3.4초 |
| `hum_violet`, `hum_cyan` | 보랏빛과 하늘빛 케이블의 울림(이어지는 소리) | 1초마다 되풀이 |
| `train_roll`, `train_brake` | 달리는 열차의 지붕과 제동(이어지는 소리) | 1.8초와 1초마다 되풀이 |
| `cave_creak` | 붕괴 갱도의 천장 한 칸이 처지기 시작한다. 이것을 듣고 뛴다. 열차로 달리는 동안에는 부르지 않는다 | 0초에 금이 가고, 점점 빠르게 울다가 0.75초에 부러진다. 칸은 1.25초 뒤부터 바닥에 닿는다 |
| `cave_fall` | 그 칸이 바닥을 때린다. 자막 이름은 `collapse` 이다 | 1.7초. 판이 떨어지고 덩이 다섯이 0.7초까지 포개지고 잔돌이 구른다 |
| `cave_rumble` | 무너지는 앞머리의 울림(이어지는 소리). `CutMineSound.gd` 가 요원과의 거리로 키운다 | 2.4초마다 되풀이 |

적의 총을 주워 쓰는 시험 방(`?try=guns`)의 소리는 묶음 `day_arms`(27KB)에 있고 `tools/sfx_arms.py` 가 짓는다.
저격총과 유탄 발사기는 적이 쓸 때와 같은 소리(`enemy_sniper_fire`, `bomb_throw`)를 낸다.

| 이름 | 나는 순간 | 길이와 박자 |
|---|---|---|
| `mg_fire` | 기관총 한 발. 0.1초마다 난다 | 힘이 0.04초 안에 거의 끝나고, 탄띠가 걸리는 쇳소리가 바로 뒤를 따른다 |
| `arms_pick` | 총을 줍는다. 바꿔 들 때도 난다 | 노리쇠를 당겼다 놓는다. 0.13초에 닫힌다 |
| `arms_out` | 마지막 탄을 쏘고 총을 던진다 | 빈 약실을 때린 다음 휙 하고 던져진다. 0.46초 |
| `arms_drop` | 총이 바닥에 떨어진다 | 덜그럭거리고 0.2초에 한 번 더 튄다 |

최종 보스전의 소리도 부르는 쪽이 크기를 적지 않아도 알맞게 난다. 왜 이렇게 지었는지는 `docs/design/sfx_map.md` 의 "최종 보스전의 케이블"에 있다.
이 싸움은 `day_line` 도 함께 받는다. 플러그가 뽑힌 다음의 `veil_take`, 포탑의 `turret_aim` 과 `gun_ours`, 끝 장면의 `line_retake` 가 거기에 있다.

| 이름 | 나는 순간 | 길이와 박자 |
|---|---|---|
| `thread_tug` | 로봇 팔이 케이블을 잡아챈다. 이 싸움에서 가장 자주 나는 예고 | 0초에 물고, 0.29초에 팽팽해지고, 0.55초에 보랏빛이 플러그에 닿는다 |
| `letter_pluck` | 접점 하나가 붙거나 떨어진다. 배선 고리의 소켓에 불이 들어올 때, 보랏빛이 플러그에 닿을 때, 집게가 집어 든 플러그에 보랏빛이 되살아날 때(높이 0.9), 가짜 완료 화면의 글자가 지워질 때 부른다 | 0.03초에 닿고 0.2초에 끝난다. 높이 1.0 이 레(587Hz)이고, 음은 부르는 쪽이 정한다 |
| `plug_in` | 감겨 있던 플러그가 날아와 장치에 꽂힌다. 셋째 장의 두건이 케이블을 던져 걸 때는 높이 1.3 으로, 떨어진 큰 두건에 새 다발이 내려와 꽂힐 때는 0.9 로 쓴다 | 0.3초에 꽂힌다 |
| `thread_hit` | 플러그가 총알에 맞아 조금 뽑혀 나온다 | 0.3초. 부르는 쪽이 맞을 때마다 높이를 1.122배씩 올린다 |
| `cloth_hit` | 두건의 늘어진 천에 총알이 맞는다. 상하지 않았다 | 0.3초 |
| `thread_cut` | 플러그가 뽑히고 장치의 케이블이 죽는다. 셋째 장의 끝에 두건이 매달린 케이블이 끊길 때와, 큰 두건을 매단 마지막 다발이 끊길 때(높이 0.72)도 난다 | 큰 소리는 0.36초 만에 끝나고, 케이블의 끝이 0.43초에 바닥을 때린다 |
| `thread_line` | 팔 둘이 케이블을 가로로 팽팽히 당긴다 | 0초, 0.22초, 0.43초에 당기고 0.65초에 뚝 멎는다 |
| `thread_burn` | 그 케이블에 전기가 탄다. 닿으면 다친다 | 0.3초 |
| `last_thread` | 끝 장면에서 VEIL 의 빛이 흐르던 케이블이 뽑힌다 | 0.4초 뒤로는 맑은 음만 남아 2초쯤 멀어진다 |
| `arm_run` | 팔이 천장 레일을 타고 요원의 위로 달려온다. 바닥을 쓸려고 방의 끝으로 갈 때는 높이 0.88 로 쓴다 | 0.6초에 멎고, 걸쇠 소리(`boss_lock`)가 이어진다 |
| `arm_sweep` | 팔이 집게를 바닥에 대고 방을 가로지른다 | 1.37초 동안 긁는다 |
| `hand_slam` | 쇠집게가 바닥을 찍는다 | 쾅 한 번 뒤에 기둥의 마디 셋이 0.6초까지 내려앉는다 |
| `hand_break` | 로봇 팔이 부러진다. 두 팔이 레일에서 떨어질 때는 6dB 작게 쓴다 | 기둥이 0.1초부터 0.36초까지 네 번 주저앉고, 조각이 1초까지 쏟아진다 |
| `mask_crack` | 첫째 장의 끝에 두건의 천이 찢긴다. 자리 없이 귀 앞에서 난다 | 짧게 한 번, 0.29초부터 0.71초까지 길게 한 번 찢긴다 |
| `eye_wake` | 얼굴을 가린 팔이 내려가고, 꺼져 있던 눈이 켜진다 | 0초와 0.15초에 헛켜지고 0.4초부터 켜져 있다 |
| `head_fall` | 큰 두건과 케이블 다발이 발판에 떨어져 얹힌다. 셋째 장의 끝에 작은 두건이 바닥에 떨어질 때는 2dB 작고 높이 1.15 로 쓴다 | 1초 |
| `hood_shed` | 셋째 장이 열리고, 껴입은 천이 한 겹씩 흘러내려 작은 두건이 나온다 | 0초, 0.2초, 0.4초에 한 겹씩 미끄러지고 1.2초와 1.6초에 바닥에 쌓인다 |
| `ring_snap` | 배선 고리를 매단 쇠줄이 끊어진다. 큰 두건을 매단 케이블 다발 셋 가운데 앞의 둘이 끊어질 때는 높이 0.64 로 쓴다 | 0초와 0.32초에 한쪽씩 끊긴다. 0.64 로 낮추면 두 번째가 0.5초 뒤에 온다 |
| `ring_smash` | 떨어진 고리가 가운데 발판을 부순다. 자막 이름은 `collapse` 이다 | 1.3초 동안 운다 |
| `ring_land` | 고리가 바닥에 닿아 갈라진다 | 쪼개진 쇠테가 1.4초까지 떨다 눕는다 |
| `eyes_stand` | 가짜 완료 화면의 두 줄이 일어서서 눈이 된다 | 0.62초에 두 음이 만난다 |
| `eye_gaze` | 타는 눈에 빛이 차오른다 | 0.4초 동안 올라가다 뚝 멎는다. 멎으면 쏜다 |
| `head_swoop` | 셋째 장의 두건이 케이블에 매달려 덮친다 | 0.42초에 가장 크다 |
| `weight_hoist` | 천장의 권양기가 추를 감아올린다 | 0.15초부터 톱니가 드문드문, 0.5초부터 빠르게 걸리고 1.3초에 잠긴다 |

### 물건이 움직이는 소리로 다시 지은 열다섯 (2026-12-27)

사용자가 아직도 유치한 소리가 있다고 해서 고른 것들이다. 짓는 법은 `tools/sfx_gear.py` 에 있다. 가락을 만들지 않고, 요원의 손이나 기계가 움직인 소리로만 짓는다.

| 이름 | 무엇이 유치했는가 | 지금 |
|---|---|---|
| `enemy_bomber_beep` | 2kHz 의 맑은 삐가 열두 번 울려 벨소리 같았다 | 안전핀이 빠지고 접점이 점점 빠르게 떨며 심지가 탄다. 음이 없다 |
| `enemy_bomber_explode` | 앞머리를 죽여 둥글기만 했다 | 사용자가 고른 폭탄만큼 앞머리를 세우고 뒤엉켜 으르렁거리는 찢긴 공기를 얹었다. 끝에 붙던 틱 소리도 없앴다 |
| `boss_self_destruct_alarm` | 전자음이 가락처럼 또르르 내려갔다 | 과열된 펌프가 치솟고 볼트가 튀고 진동판 경적이 점점 급하게 운다 |
| `siren_flash` | 700Hz 의 맑은 음 하나가 위아래로 미끄러졌다 | 계전기가 붙고 옥상의 모터 사이렌이 공기를 썰며 돈다 |
| `levelup` | 건반 네 음이 차례로 올라가고 유리가 반짝였다 | 축전기가 차고 걸쇠 둘이 잠기고 낮은 화음이 받친다 |
| `skill_pick` | 자물쇠 위에 건반 두 음을 얹었다 | 두툼한 모듈이 홈을 따라 밀려 들어가 맞물린다 |
| `stage_clear_chime` | 건반 네 음이 넓게 올라갔다 | 등 뒤에서 철문이 닫히고 빗장이 걸린다 |
| `challenge_clear` | 위의 것의 앞 토막이었다 | 빗장 둘이 물러나고 눌린 공기가 빠진다 |
| `challenge_fail` | 맑은 음이 11반음을 주르륵 내려갔다 | 차단기가 떨어지고 기계가 덜컹거리다 멎는다 |
| `hp_collect` | 화음이 차오르고 두 음이 올라갔다 | 주입기가 닿고 압축 공기가 빠지고 심장이 두 번 뛴다 |
| `heal_shard` | 건반 두 음이었다 | 약병이 쇠틀에 꽂히고 약이 찰랑한다 |
| `xp_collect` | 배음이 거의 없는 건반 한 음이었다 | 쇠 조각이 자석에 붙는다. 이어서 주우면 조각이 작아져 높아지는 것은 그대로다 |
| `lever_pull` | 전자음이 섞인 짧은 딸깍이었다 | 톱니가 네 번 걸리고 쇠막대가 끝까지 넘어가 받힌다 |
| `bestiary_first_seen` | 1.7kHz 의 종 하나가 길게 울렸다 | 사진기의 셔터가 끊고 필름이 한 칸 감긴다 |
| `veil_subtitle_in` | 삐삐 하는 전자음이 여러 번이었다 | 무전기의 단추가 눌리고 짧은 잡음이 열렸다 닫힌다 |

아직 옛 파일 그대로인 것은 `arcturus_enter`, `terminal_typewrite`, `ui_slider_tick`, `enemy_drone_hover` 이다.

예전 소리를 재어 보고 알게 된 것은 다음과 같다. 새로 지을 때 이것을 고쳤고, 앞으로 소리를 더할 때도 같은 것을 본다.

- 사용자가 크게 키운 소리(폭탄, 폭발물, 발소리, 내려앉기)는 모두 힘이 150Hz 아래에 몰려 있었고, 작게 줄인 소리(총, 벽, 대시, 출구의 문)에는 모두 높은 쇳소리가 많았다. 크기가 아니라 음의 높이가 문제였다.
- 총은 한 발에 0.1초 간격으로 두 번 터졌고, 저격수의 총과 체력 줍기와 뛰기는 나야 할 순간보다 0.06초에서 0.15초 늦게 커졌다.
- 발소리는 네 파일의 크기가 13dB 까지 달랐고, 0.33초마다 나는데 꼬리가 0.6초였다.
- 1분에 백 번 가까이 나는 총과 벽의 소리가 파일 하나뿐이었다. 자주 나는 것은 셋 이상으로 가른다.
