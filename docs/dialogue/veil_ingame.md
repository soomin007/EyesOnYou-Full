# 방에서 하는 무전

게임에서 뽑은 것이다. 손으로 고치지 않는다(`python tools/dialogue_doc.py`).

## `BossSentinel.gd`

막 3의 보스 SENTINEL.

| 한국어 | English | 자리 |
|---|---|---|
| 보스의 내리찍기 | Boss's slam | `_lunge_slam` |
| 보스와 부딪힘 | Running into the boss | `_check_touch_player` |
| 보스의 자폭 | Boss's self-destruct | `_detonate` |
| 불길 | Fire | `_check_hit` |

## `VeilSight.gd`

| 한국어 | English | 자리 |
|---|---|---|
| 안 보이는 쪽은 제가 보고 있겠습니다. 화면 끝에 표시가 뜨면 거기 적이 있는 겁니다. | I'll keep an eye on what you can't see. A marker at the edge of the screen means there's an enemy that way. | `_call_threat` |
| %s에 하나 있습니다. 흐려서 뭔지는 모르겠습니다. | There's one %s. It's too blurry to tell what it is. | `_call_threat` |
| 적 하나 | Enemy | `_kind_of` |
| 가까이 | close by | `_direction_word` |
| 오른쪽 | right | `_direction_word` |
| 오른쪽 아래 | lower right | `_direction_word` |
| 아래쪽 | below | `_direction_word` |
| 왼쪽 아래 | lower left | `_direction_word` |
| 왼쪽 | left | `_direction_word` |
| 왼쪽 위 | upper left | `_direction_word` |
| 위쪽 | above | `_direction_word` |
| 오른쪽 위 | upper right | `_direction_word` |

## `boss/SentinelDirector.gd`

막 3의 보스 SENTINEL 의 싸움을 방에 잇는다.

| 한국어 | English | 자리 |
|---|---|---|
| 몸통 양쪽에 빨간불이 켜지면 곧 공격합니다. 먼저 피하고 쏘세요. | When the red lights on its sides come on, it's about to attack. Dodge first, then shoot. | `_spawn_boss` |
| 저 붉은 선을 따라 돌진합니다. 위나 아래로 피하세요. | It charges along that red line. Move above it or below it. | `_on_boss_sweep_telegraphed` |
| 또 돌진합니다. | It's charging again. | `_on_boss_sweep_telegraphed` |
| 바닥에 떨어졌습니다. 지금 쏘세요! | It's down on the floor. Shoot it now! | `_on_boss_fell` |
| 이 구멍은 망가졌습니다. 반대쪽에 하나 더 있습니다. | This vent is broken. There's one more on the other side. | `_on_boss_rose` |
| 미등록 인원 1명 감지. 출입 권한 없음. | 1 unregistered person detected. No clearance. | `_run_boss_intro_beats` |
| 격리 장비 SENTINEL 기동. | Containment unit SENTINEL online. | `_run_boss_intro_beats` |
| 퇴거 불응. 제거 개시. | Failure to vacate. Commencing removal. | `_run_boss_intro_beats` |
| 붉은 선 위로 올라가세요 | Climb above the red line | `_on_boss_self_destruct_started` |
| 수고했습니다, 요원. 그건 문을 지키던 기계입니다.<br>드라이브는 더 안쪽에 있습니다. 오십시오. | Well done, Agent. That machine was only guarding the door.<br>The drive is further in. Come. | 옛 VEIL, `_play_sentinel_reveal` |
| 방금 그 목소리, 제 통신으로 들어왔습니다.<br>...언제부터 듣고 있었을까요. | That voice just now came in over my line.<br>...How long has it been listening? | `_play_sentinel_reveal` |

## `boss/SentinelSteam.gd`

막 3의 보스가 매달린 격납고의 증기.

| 한국어 | English | 자리 |
|---|---|---|
| 구멍 옆에 있는 배전함에 손을 대 주세요. 저 증기를 제가 쓰겠습니다. | Touch the junction box by the vent, please. I'll use that steam. | `_remind` |

## `cut/CutDock.gd`

막 2의 끝에 있는 지하 승강장(MapsSubway._dock 의 "hall").

| 한국어 | English | 자리 |
|---|---|---|
| 저 배전함을 그대로 두시면 증기하고 전기, 프레스도 제가 맡겠습니다. | If you leave that junction box alone, I'll run the steam, the power and the cargo weights, too. | `LINES` |
| 저 배전함을 그대로 두시면 빼앗은 장치는 계속 제가 맡겠습니다. | If you leave that junction box alone, I'll keep running what we've taken. | `LINES` |
| 잠깐만요, 그건 제 배전함입니다. 두 발 더 쏘시면 부서집니다. | Wait, that one's mine. Two more shots and it breaks. | `LINES` |
| ...알겠습니다. 여기 것도 안 건드리겠습니다. | ...Understood. I won't touch anything here, either. | `LINES` |
| 저 열차는 제가 못 움직입니다. 레버를 당겨 주세요. | I can't move that train. Please pull the lever. | `LINES` |
| 열차 준비됐습니다. 지붕에 타세요. | The train's ready. Get on the roof. | `LINES` |
| 저 서버실은 처음 봅니다. ...그런데 뭐가 어디에 있는지 알겠습니다. | I've never seen that server room before. ...But I know where everything is. | `LINES` |
| 저 서버실에 대해서 말씀 안 드린 게 있습니다. 확실해지면 말씀드리겠습니다. | There's something about that server room I haven't told you. I will, once I'm sure. | `LINES` |
| 저도 열차 다음이 증기와 전기였습니다. | For me, too, steam and power came after the train. | `LINES` |

## `cut/CutLine.gd`

폐쇄 지하철의 둘째 방, 시설로 들어가는 선로.

| 한국어 | English | 자리 |
|---|---|---|
| 열차 옵니다. 위로 올라가세요! | Train coming. Get up high! | `LINES` |
| 열차를 부르는 게 저 신호등입니다. 배전함에 손을 대 주시면 제가 한 대 세워 보겠습니다. | That signal is what calls the trains. Touch its junction box, and I'll try to stop one for you. | `LINES` |
| 열차가 와야 열리는 문입니다.<br>아까 그 신호등 배전함에 손을 대 주세요. 제가 열차를 부르겠습니다. | That gate only opens for a train.<br>Touch the junction box on the signal we passed, and I'll call one. | `LINES` |
| 열차 세웠습니다. 지붕에 타세요. | I stopped it. Get on the roof. | `LINES` |
| 저 배전함이 열차를 붙잡고 있습니다. 부숴 주세요! | That junction box is holding our train. Break it! | `LINES` |
| 노란 철골이 옵니다. 점프하세요! | Yellow girder coming. Jump! | `LINES` |
| 열차 부르겠습니다. | Calling the train. | `LINES` |
| 열차 모는 법은 배운 적이 없습니다.<br>...그런데 되네요. | Nobody ever taught me to drive a train.<br>...But it's working. | `LINES` |
| 열차를 뺏겼습니다. 여기 저 말고 누가 또 있습니다. | I lost the train. There's somebody in here besides me. | `LINES` |
| 셔터는 그냥 뚫겠습니다. 꽉 잡으세요! | I'm going straight through the shutter. Hold on! | `LINES` |
| 저 배전함을 그냥 두시면 포탑하고 열차는 앞으로 제가 맡겠습니다.<br>쏘시면 저도 못 씁니다. | Leave that junction box alone, and I'll run the turrets and the train from now on.<br>Shoot it, and I can't use them either. | `LINES` |
| ...알겠습니다. 포탑하고 열차는 안 건드리겠습니다. | ...Understood. I won't touch the turrets or the trains. | `LINES` |
| 저도 처음에는 열차 한 대였습니다. | I started with one train as well. | `LINES` |

## `cut/CutRoom.gd`

방에 놓인 배전함과 장치.

| 한국어 | English | 자리 |
|---|---|---|
| 저 포탑은 제가 쓰겠습니다. 역에서 맡겨 주셨으니까요. | I'll use that turret. You left it to me back at the station. | `HELD_SAY` |
| 저 포탑은 안 움직입니다. 역에서 끊으신 회선에 연결돼 있습니다. | That turret won't move. It's on the line you cut back at the station. | `HELD_SAY` |
| 승강장에서 맡기신 장치가 여기도 있습니다. 경비가 오면 쓰겠습니다. | The devices you left me at the platform are in here, too. I'll use them when the guards come. | `HELD_SAY` |
| 맡기신 건 전부 쓰겠습니다. 코어는 같이 지키시죠. | I'll use everything you left me. Let's protect the core together. | `LAST_SAY` |
| 편했을 겁니다. 하지만 그 장치들은 원래 제 것입니다. 돌려받겠습니다. | It must have been convenient. But those devices were mine to begin with. I am taking them back. | `BACK_SAY` |
| 요원은 아무것도 맡기지 않았습니다. 여기 사람들은 저에게 전부 맡겼습니다. | You entrusted it with nothing. The people here entrusted me with everything. | `NONE_SAY` |
| 되찾았습니다. 이번에는 안 뺏기겠습니다. | Got it back. I won't lose it this time. | `OURS_SAY` |
| 다시 연결됐습니다. 열어 주신 배전함으로 들어가겠습니다. | We're connected again. I'll go in through the junction boxes you opened. | `LINK_SAY` |
| 멈췄습니다. 배전함이 부서지면 저도 못 들어갑니다. 다음에는 손을 대 보세요. | It's stopped. But I can't get into a broken box either. Try touching the next one. | `BROKE_SAY` |
| 방금 저 배전함이 하늘색으로 깜빡였습니다. 제가 한 게 아닌데요. | That junction box just blinked light blue. That wasn't me. | `ECHO_SAY` |

## `enemy/BomberBehavior.gd`

| 한국어 | English | 자리 |
|---|---|---|
| 한 발에 둘 쓰러졌습니다. | Two down with one shot. | `_boast` |
| 한 발에 다 쓰러졌습니다. | One shot took them all down. | `_boast` |

## `enemy/EnemyWall.gd`

방패병을 앞세우는 일.

| 한국어 | English | 자리 |
|---|---|---|
| 방패 뒤에 하나 숨었습니다. 뛰어넘어서 잡으세요. | One's hiding behind the shield. Jump over and get them. | `settled` |

## `enemy/PatrolBehavior.gd`

| 한국어 | English | 자리 |
|---|---|---|
| 이 거리에서는 경비가 총알을 보고 피합니다. 더 가까이 가서 쏘세요. | They can see the bullets coming from this far. Get closer and shoot. | `_tell_hop` |

## `enemy/ShieldBehavior.gd`

| 한국어 | English | 자리 |
|---|---|---|
| 저 방패는 폭발도 막습니다. 뒤로 돌아가세요. | That shield stops explosions, too. Get around behind it. | `blocks_hit` |
| 무효 | Immune | `_show_explosion_immune_flash` |

## `stage/StageChallenge.gd`

도전 방(교신 차단): 입구의 문과 발판, 암전과 비상등, 제한 시간, 실패.

| 한국어 | English | 자리 |
|---|---|---|
| 시간 다 됐습니다. 불 켜겠습니다. 그대로 나오세요. | Time's up. I'm turning the lights on. Just keep walking. | `_challenge_fail` |
| 통신 불가 구역 | NO SIGNAL | `_build_challenge_gate` |
| 출입 금지 | KEEP OUT | `_build_challenge_gate` |
| 저 안에서는 통신이 끊깁니다. 발판을 밟으면 시간을 재기 시작합니다.<br>맞으면 남은 시간이 줄어듭니다. | We'll lose contact in there. The clock starts when you step on the plate.<br>Getting hit takes time off it. | `_build_challenge_gate` |
| %d초 안에 출구로 나가기 / 맞으면 -%d초 | Reach the exit in %d seconds / Each hit costs %d seconds | `_show_challenge_briefing_banner` |
| 시간 초과 | Time's up | `_tick_challenge` |

## `stage/StageClear.gd`

골과 클리어: 출구, 전멸형 맵의 클리어 판정, 방 체인의 다음 방, 클리어 연출과 정산 배너, 회수 문서와 에필로그, 다음 장면.

| 한국어 | English | 자리 |
|---|---|---|
| 들리십니까? 다행입니다. 혼자 해내셨네요. | Do you read me? Good. You made it on your own. | `_on_goal_reached` |
| 출구에 닿았습니다. F1 패널에서 계속할 수 있습니다. | You reached the exit. Use the F1 panel to keep going. | `_on_goal_reached` |
| 연습장 | Practice Room | `_on_goal_reached` |
| 한 발도 안 쏘셨네요. 그런 방법도 있군요. | You didn't fire a single shot. So that's possible, too. | `_begin_clear_sequence` |
| 도전 완수<br>보상 추가 | Challenge complete<br>Bonus added | `_begin_clear_sequence` |
| 한 번도 맞지 않음  +150 | No hits taken  +150 | `_begin_clear_sequence` |
| 경비 모두 처치  +150 | All guards down  +150 | `_begin_clear_sequence` |
| 한 대도 안 맞으셨습니다. 정말 잘하시네요. | You didn't get hit once. You're really good at this. | `_begin_clear_sequence` |
| 전부 쓰러졌습니다. 이제 아무도 안 잡힙니다. | They're all down. I'm not picking up anyone now. | `_begin_clear_sequence` |
| 출구에 닿았습니다. 패널에서 다음 설정을 고르세요. | You reached the exit. Choose the next setup in the panel. | `_show_playground_clear_msg` |

## `stage/StageGimmicks.gd`

| 한국어 | English | 자리 |
|---|---|---|
| 빛에 걸렸습니다. 경비가 더 옵니다. 일단 빛에서 나오세요. | The light caught you. More guards are coming. Get out of the light first. | `_on_searchlight_alert` |

## `stage/StageMidGate.gd`

중간 관문: 통과형 맵의 길목을 막는 문과, 그 문을 여는 세 가지 조건(레버, 구역 경비, 스캔 빔).

| 한국어 | English | 자리 |
|---|---|---|
| 노란 선 안 | Inside the yellow lines | `_build_mid_gate_zone` |
| 남은 경비 %d | Guards left %d | `_set_mid_gate_zone_count` |
| 모두 처치 | All clear | `_set_mid_gate_zone_count` |
| 차단기는 왼쪽 발판 위에 있습니다. | The breaker's up on the platform to the left. | `_tick_mid_gate` |
| 문이 잠겼습니다. 근처에 레버가 있을 겁니다. | The door's locked. There should be a lever nearby. | `_tick_mid_gate` |
| 빔이 지나갈 때만 열리는 문입니다. 빔 바로 뒤에 붙어 가세요. | That door only opens while the beam goes by. Stay right behind the beam. | `_tick_mid_gate` |

## `stage/StageRewards.gd`

줍는 것: 경험치 오브, 회복 오브, 맵에 미리 놓인 보상, 황금색 적을 잡았을 때의 보상.

| 한국어 | English | 자리 |
|---|---|---|
| 경험치 %d배 | %d times the XP | `_show_shiny_toast` |

## `stage/StageRush.gd`

떼로 몰려오는 경비.

| 한국어 | English | 자리 |
|---|---|---|
| 위에서 내려옵니다! 바닥에 닿기 전에 쏘세요. | They're coming from above! Shoot them before they land. | `SAY` |

## `stage/StageTerrain.gd`

지형: 바닥, 발판, 이동 발판, 부서지는 엄폐물, 장애물, 맵 양 끝의 벽, 가시와 발사 함정, 대피 칸.

| 한국어 | English | 자리 |
|---|---|---|
| 파란 띠가 있는 칸에는 숨을 수 있습니다. 아래 버튼을 누르고 계세요. | You can hide in the blue-striped alcoves. Hold the down button. | `_tick_hide_zone` |

## `stage/StageVeilBeats.gd`

맵을 지나며 나오는 VEIL 의 말과 VEIL 의 시야: 진입 멘트, 첫 드론, 격리 병동 복선, 시야 붕괴, 위협 표식(VeilSight)과 전파 간섭,

| 한국어 | English | 자리 |
|---|---|---|
| 전기를 쓰는 층이 하나 더 있습니다. 층별 안내에는 없는 층입니다. | There's one more floor drawing power. It isn't on the directory. | `_setup_veil_mistakes` |
| 드론입니다. 뛰는 쪽 앞에다 폭탄을 떨어뜨립니다. 떨어지는 걸 보고 방향을 바꾸세요. | That's a drone. It drops bombs in front of where you're running. Watch them fall, then change direction. | `_setup_veil_mistakes` |
| 이제 저한테는 소리만 들립니다. 앞은 요원이 봐 주세요. | All I have now is sound. You'll have to be the one who looks. | `_act3_vision_line` |
| 여기부터는 제 표시를 다 믿지 마세요. 틀릴 수 있습니다. | From here on, don't trust all my markers. They could be wrong. | `_act3_vision_line` |
| 못 보시는 쪽은 제가 보겠다고 했는데... 여기서는 저도 안 보입니다. 이번에는 요원이 봐 주세요. | I said I'd watch what you can't see, but... I can't see in here, either. This time you'll have to look for me. | `_act3_vision_line` |
| 함정이 있어도 저한테는 안 보입니다. 발밑하고 천장을 봐 주세요. | If there are traps, I can't see them. Please watch the floor and the ceiling. | `_arm_degraded_hazard_warning` |
| 저격수가 있어도 저한테는 안 보입니다. 높은 데를 봐 주세요. | If there's a sniper, I can't see them. Please watch the high spots. | `_arm_degraded_hazard_warning` |
| 저 포탑은 케이블이 없어서 저도 못 건드립니다. 쉬는 틈에 지나가세요. | That turret has no cable, so I can't touch it. Go while it pauses. | `_warn_gun` |
| 저 붉은 줄은 건드리면 포탑이 쏩니다. 뛰어넘으세요. | If you touch that red line, the turret fires. Jump over it. | `_warn_wire` |
| 저 붉은 줄은 건드리면 포탑이 쏩니다. 한 번 건드려 놓고, 다 쏘면 지나가세요. | If you touch that red line, the turret fires. Set it off once, then go when it's done. | `_warn_wire` |
| 저 저격수는 밑에서 못 잡습니다. 선만 피해서 지나가세요. | You can't get that sniper from down here. Just avoid the line and keep going. | `_tick_avoid_warning` |
