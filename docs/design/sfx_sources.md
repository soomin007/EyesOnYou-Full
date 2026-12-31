# 녹음한 효과음의 출처

2026-12-28에 자폭병, 자폭 경보, 무너지는 터널, 최종 보스의 소리를 컴퓨터로 지은 것에서 실제 녹음으로 바꿨다.
녹음은 모두 서던캘리포니아 대학(USC)이 인터넷 아카이브에 공개한 [USC Optical Sound Effects Library](https://archive.org/details/usc-sound-effect-archive)에서 가져왔다.
항목마다 CC0 1.0(누구나 허락 없이 쓰고 고칠 수 있다)이 적혀 있고, 어떻게 공개됐는지는 [인터넷 아카이브의 글](https://blog.archive.org/2023/05/20/crash-bark-boom-the-usc-sound-effects-library/)에 있다.
원본 80개(129MB)는 저장소에 넣지 않는다. 게임에 쓰는 토막만 `tools/sounds/usc/` 에 있고, 어느 자리를 잘랐는지는 `tools/sfx_rec.py` 의 표가 정한다.

| 게임에서 나는 때 | 이름 | 원본 녹음 | 모음 | 자른 자리 |
|---|---|---|---|---|
| 자폭병이 터지기 직전 | `enemy_bomber_beep` | FIRESizz_Fuse burning_CS_USC | [SSE_Library_FIRE](https://archive.org/details/SSE_Library_FIRE) | 0.5초 |
| 자폭병이 터질 때 | `enemy_bomber_explode` | EXPLReal_Dull explosion_CS_USC | [SSE_Library_EXPLOSIONS](https://archive.org/details/SSE_Library_EXPLOSIONS) | 0초 |
| 보스의 자폭 경보 | `boss_self_destruct_alarm` | G45-02-Short Bursts Sub Alarms | [GOLD_TAPE_45_Submarine_Effects](https://archive.org/details/GOLD_TAPE_45_Submarine_Effects) | 0.03초 |
| 경보 | `siren_flash` | G44-07-Emergency Siren | [GOLD_TAPE_44_Sirens](https://archive.org/details/GOLD_TAPE_44_Sirens) | 2.1초 |
| 터널 천장에 금이 갈 때 | `cave_creak` | DESTRClpse_Mine tunnel collapsing; wooden beams_CS_USC | [SSE_Library_DESTRUCTION](https://archive.org/details/SSE_Library_DESTRUCTION) | 1.93, 2.4, 4.85초 |
| 터널 천장이 떨어질 때 | `cave_fall` | DESTRClpse_Wall falls down from fire damage_CS_USC | [SSE_Library_DESTRUCTION](https://archive.org/details/SSE_Library_DESTRUCTION) | 3.49초. 사용자가 고른 소리(2026-12-28) |
| 최종 보스의 팔이 움직일 때 | `arm_run` | CHAINMvmt_Chains moving on deck of ship; waves_CS_USC | [SSE_Library_CHAINS](https://archive.org/details/SSE_Library_CHAINS) | 2.455초 |
| 팔이 바닥을 쓸 때 | `arm_sweep` | METLMvmt_Moving large metal objects around in building;_CS_USC | [SSE_Library_METAL](https://archive.org/details/SSE_Library_METAL) | 5.175초 |
| 팔이 바닥을 내리칠 때 | `hand_slam` | METLCrsh_Heavy metal objets crashing on stone floor;_CS_USC | [SSE_Library_METAL](https://archive.org/details/SSE_Library_METAL) | 0, 2.19초 |
| 팔이 부서질 때 | `hand_break` | METLImpt_Metal objects hitting and fall_CS_USC | [SSE_Library_METAL](https://archive.org/details/SSE_Library_METAL) | 3.18초 |
| 두건이 찢길 때 | `mask_crack` | METLMvmt-GIRDERS_Steel girders wrench and tear; creaking metal_CS_USC | [SSE_Library_METAL](https://archive.org/details/SSE_Library_METAL) | 2.22초 |
| 두건이 떨어질 때 | `head_fall` | R28-55-Thumps on Large Hollow Wooden Surface | [Red_Library_Impacts](https://archive.org/details/Red_Library_Impacts) | 9.13초 |
| 배선 고리가 끊길 때 | `ring_snap` | R16-31-Metal Clank and Ring | [Red_Library_Metal](https://archive.org/details/Red_Library_Metal) | 0.29초 |
| 배선 고리가 무대를 부술 때 | `ring_smash` | DESTRCrsh_Big heavy car crash_CS_USC | [SSE_Library_DESTRUCTION](https://archive.org/details/SSE_Library_DESTRUCTION) | 0.195초 |
| 배선 고리가 바닥에 떨어질 때 | `ring_land` | METLImpt_Car crash metal sweetener_CS_USC | [SSE_Library_METAL](https://archive.org/details/SSE_Library_METAL) | 0.42초 |
| 화물을 끌어 올릴 때 | `weight_hoist` | METLMvmt-GIRDERS_Steel girders wrench and tear; creaking metal_CS_USC | [SSE_Library_METAL](https://archive.org/details/SSE_Library_METAL) | 0.05초 |
| 케이블이 끊어질 때 | `thread_cut` | R25-12-Large Plucked Bow on Wood | [Red_Library_Foley_Props_3](https://archive.org/details/Red_Library_Foley_Props_3) | 9.69, 38.7초 |
| 케이블에서 불꽃이 튈 때 | `thread_burn` | G32-08-Buzzing Sparks | [GOLD_TAPE_32_Electricity](https://archive.org/details/GOLD_TAPE_32_Electricity) | 2.65초 |
| 붙은 적을 개머리판으로 칠 때 | `takedown` | R29-27-Short Impact Sweeteners | [Red_Library_Impacts](https://archive.org/details/Red_Library_Impacts) | 0.69초. 빠르기만 조금씩 달리한 세 가지 |
| 로봇이 불꽃을 뿜으며 뛸 때 | `robot_jump` | FRWKComr_Fireworks rocket launching_CS_USC | [SSE_Library_FIREWORKS](https://archive.org/details/SSE_Library_FIREWORKS) | 0.07초. 빠르기만 조금씩 달리한 세 가지 |
| 적이 쏜 고리가 발판에 걸릴 때 | `hook_catch` | MECHClik_Metal clicks; several takes_CS_USC | [SSE_Library_MECHANICAL](https://archive.org/details/SSE_Library_MECHANICAL) | 19.495, 15.835, 12.685초 |
| 마지막 케이블이 끊어질 때 | `last_thread` | ELECSprk_Loud electrical effect; sparks and hum_CS_USC | [SSE_Library_ELECTRICITY](https://archive.org/details/SSE_Library_ELECTRICITY) | 0.04초 |
| 무너지는 터널이 쫓아올 때(이어지는 소리) | `cave_rumble` | NATDAval_Boulders crashing down mountain [two speeds]_CS_USC | [SSE_Library_NATURAL_DISASTER](https://archive.org/details/SSE_Library_NATURAL_DISASTER) | 2.2초 |

## 받을 때 확인한 것

- 모음의 항목마다 적힌 사용 조건을 확인하고, CC0 가 아닌 것과 조건이 적히지 않은 것은 받지 않았다.
  인터넷 아카이브에는 파는 효과음 모음을 공공 저작물이라고 잘못 적어 올린 것도 있어서, 올린 곳이 대학인 것만 골랐다.
- 받은 파일이 정말 소리 파일인지 앞머리를 확인하고, 윈도우 보안(Defender)으로 검사했다.
- 원본을 묶어 다시 나눠 주는 것을 막는 조건이 있는 모음(Sonniss 등)은 저장소가 공개라서 쓰지 않았다.

## 사용자가 듣고 답한 것 (2026-12-28 밤)

- 자폭병의 폭발과 경고, 자폭 경보는 지금 소리가 좋다고 했다. 다시 바꾸지 않는다.
- 터널 천장이 떨어지는 소리는 2번(벽이 무너지는 소리)을 골랐다.
- 보스가 팔을 내려찍는 소리는 1번을 골랐지만 날카로운 음이 섞여 있어 자주 들으면 귀가 아플 것 같다고 했다. 2200Hz 위를 10dB 줄였다(`sfx_rec.py` 의 `SOFT`).
- 케이블이 끊기는 소리 셋(전기가 튀는 소리, 쇠고리, 불꽃)은 모두 별로라고 했다. 팽팽하던 굵은 줄이 튕기는 소리로 바꾸었다.
  채찍 소리도 넣어 보았으나 폭발음과 너무 가깝게 재어졌다. 비교할 수 있게 듣기 페이지에 함께 두었다.

## 사용자가 듣고 답한 것 (2026-12-31)

- 마지막 장면에서 케이블이 꽂힐 때의 소리(`line_retake`)가 "thirty"라는 말처럼 들리고, 보라색이 다 넘어온 다음에 한 번 더 나서 이상하다고 했다.
  R16-35-Metal Thump 의 1.27초 자리였는데, 재어 보니 0.16초 사이로 두 번 울린다. 사람 말의 음절이 그만큼 떨어져 있어서 두 음절짜리 낱말로 들린다.
  최종 보스가 장치에 플러그를 꽂을 때의 소리(`plug_in`)에서 날아오는 대목을 뺀 것으로 바꾸었고, 다 넘어온 다음에는 아무 소리도 내지 않는다.
  새 소리를 고를 때는 몇 번 솟는지부터 센다. 같은 녹음의 4.17초 자리는 한 번만 울리지만 경비의 총소리와 너무 가까워서(0.58) 쓰지 않았다.
- 케이블이 끊기는 소리(`thread_cut`, `last_thread`)는 조금만 줄여 달라고 해서 3dB 줄였다(`SfxTier.NUDGE`).
