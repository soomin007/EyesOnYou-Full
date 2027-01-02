# 방에서 하는 무전

게임에서 뽑은 것이다. 손으로 고치지 않는다(`python tools/dialogue_doc.py`).

## `BossSentinel.gd`

막 3의 보스 SENTINEL.

| 한국어 | English | 자리 |
|---|---|---|
| 보스의 내리찍기 | Boss's slam | `_lunge_slam` |
| 보스의 돌진 | Boss's charge | `_check_touch_player` |
| 보스의 자폭 | Boss's self-destruct | `_detonate` |
| 불길 | Fire | `_check_hit` |

## `VeilSight.gd`

| 한국어 | English | 자리 |
|---|---|---|
| 안 보이는 쪽은 제가 보고 있습니다. 화면 끝에 표시가 뜨면 거기 적이 있는 거예요. | I'll keep an eye on what you can't see. A marker at the edge of the screen means there's an enemy that way. | `_call_threat` |
| %s에 하나 있어요. 흐려서 뭔지는 모르겠네요. | There's one %s. It's too blurry to tell what it is. | `_call_threat` |
| 적 하나 | Enemy | `_kind_of` |
| 가까이 | close by | `_direction_word` |
| 오른쪽 | to the right | `_direction_word` |
| 오른쪽 아래 | to the lower right | `_direction_word` |
| 아래쪽 | below | `_direction_word` |
| 왼쪽 아래 | to the lower left | `_direction_word` |
| 왼쪽 | to the left | `_direction_word` |
| 왼쪽 위 | to the upper left | `_direction_word` |
| 위쪽 | above | `_direction_word` |
| 오른쪽 위 | to the upper right | `_direction_word` |

## `boss/SentinelDirector.gd`

막 3의 보스 SENTINEL 의 싸움을 방에 잇는다.

| 한국어 | English | 자리 |
|---|---|---|
| 저 빨간 선을 따라 돌진합니다! 위나 아래로 피하세요. | It's charging along that red line! Move above it or below it. | `_on_boss_sweep_telegraphed` |
| 또 옵니다! | Here it comes again! | `_on_boss_sweep_telegraphed` |
| 바닥에 떨어졌습니다! 지금 쏘세요! | It's down! Shoot it now! | `_on_boss_fell` |
| 이쪽은 이제 증기가 안 나와요. 반대쪽에 하나 더 있습니다. | No more steam from this vent. There's another one on the other side. | `_on_boss_rose` |
| 미등록 인원 1명 감지. 출입 권한 없음. | 1 unregistered person detected. No clearance. | `_run_boss_intro_beats` |
| 격리 장비 SENTINEL 기동. | Containment unit SENTINEL online. | `_run_boss_intro_beats` |
| 몸통 양쪽에 빨간불이 켜지면 곧 공격합니다. 먼저 피하고 쏘세요. | When the red lights on its sides come on, it's about to attack. Dodge first, then shoot. | `_run_boss_intro_beats` |
| 퇴거 불응. 제거 개시. | Failure to vacate. Commencing removal. | `_run_boss_intro_beats` |
| 빨간 선 위로 올라가세요 | Climb above the red line | `_on_boss_self_destruct_started` |
| 수고했어, 요원. 그건 문이나 지키던 기계야.<br>드라이브는 더 안쪽에 있어. 들어와. | Nice work, Agent. That machine only guarded the door.<br>The drive's further in. Come on in. | 옛 VEIL, `_on_boss_killed` |
| 방금 그 목소리, 제 통신으로 들어왔습니다.<br>...언제부터 듣고 있었던 거죠? | That voice just now came in over my line.<br>...How long has it been listening? | `_on_boss_killed` |

## `boss/SentinelSteam.gd`

막 3의 보스가 매달린 격납고의 증기.

| 한국어 | English | 자리 |
|---|---|---|
| 증기 구멍 옆 배전함에 손을 대세요. 그러면 제가 증기를 쓸 수 있습니다. | There's a junction box next to the steam vent. Touch it and I can use the steam. | `_remind` |

## `cut/CutDock.gd`

막 2의 끝에 있는 지하 승강장(MapsSubway._dock 의 "hall").

| 한국어 | English | 자리 |
|---|---|---|
| 이번에도 요원이 정해 주세요.<br>배전함을 두고 가시면 증기하고 전기, 프레스까지 제가 씁니다. | This one's your call too, Agent.<br>If you leave the junction box alone, I'll use the steam, the current and the hanging weights as well. | `LINES` |
| 저 배전함을 두고 가시면 빼앗은 장치는 계속 제가 씁니다. | If you leave that junction box alone, I'll keep running what we've taken. | `LINES` |
| 잠깐만요, 그거 제 거예요! 두 발 더 맞으면 부서집니다. | Wait, that one's mine! Two more shots and it breaks. | `LINES` |
| ...알겠습니다. 여기 것도 안 쓰겠습니다. | ...Understood. I won't touch anything here, either. | `LINES` |
| 저 열차는 제가 못 움직여요. 레버를 당겨 주세요. | I can't move that train. Please pull the lever. | `LINES` |
| 열차 준비됐습니다. 지붕에 타세요. | The train's ready. Get on the roof. | `LINES` |
| 저 서버실에서 명령이 계속 나가고 있습니다. 포탑도 열차도 다 저기서 움직인 거예요. | Orders keep coming out of that server room. The turrets, the train, it all ran from there. | `LINES` |
| 저 서버실에서 명령이 계속 나가고 있습니다. 끊으신 장치도 다시 켜려고 하네요. | Orders keep coming out of that server room. It's even trying to restart the devices you cut. | `LINES` |
| 나도 열차 다음에는 증기하고 전기를 맡았어. | Me too. After the train it was steam and power. | `LINES` |

## `cut/CutLine.gd`

폐쇄 지하철의 둘째 방, 시설로 들어가는 선로.

| 한국어 | English | 자리 |
|---|---|---|
| 열차 옵니다! 위로 올라가세요! | Train coming. Get up high! | `LINES` |
| 저 신호등이 열차를 부릅니다. 배전함에 손을 대 주세요. 한 대 세워 보겠습니다. | That signal light is what calls the trains. Touch its junction box, and I'll try to stop one for you. | `LINES` |
| 열차가 와야 열리는 문입니다.<br>아까 그 신호등 배전함에 손을 대 주세요. 열차는 제가 부릅니다. | That gate only opens for a train.<br>Touch the junction box on the signal light we passed, and I'll call one. | `LINES` |
| 열차 세웠습니다. 지붕에 타세요. | I stopped it. Get on the roof. | `LINES` |
| 저 배전함이 열차를 붙잡고 있어요. 부숴 주세요! | That junction box is holding our train. Break it! | `LINES` |
| 노란 철골입니다. 점프하세요! | Yellow girder coming. Jump! | `LINES` |
| 열차 부릅니다. | Calling the train. | `LINES` |
| 열차는 처음 몰아 봅니다.<br>...좀 흔들릴 거예요. | It's my first time driving a train.<br>...Please bear with me if it's a bit shaky. | `LINES` |
| 열차를 뺏겼습니다! 여기 저 말고 누가 또 있어요. | I lost the train! There's somebody in here besides me. | `LINES` |
| 셔터는 그냥 뚫습니다. 꽉 잡으세요! | I'm going straight through the shutter. Hold on! | `LINES` |
| 저 배전함을 두고 갈지 부술지 정하세요.<br>두고 가시면 포탑하고 열차는 앞으로 제가 씁니다. | Decide whether to leave that box or break it.<br>Leave it, and I'll be using the turrets and trains from here on. | `LINES` |
| ...알겠습니다. 포탑하고 열차는 안 쓰겠습니다. | ...Understood. I won't touch the turrets or the trains. | `LINES` |
| 나도 처음에는 열차 한 대만 맡았어. | I started out with one train too. | `LINES` |

## `cut/CutParting.gd`

드라이브를 두고 나온 판의 마지막 방.

| 한국어 | English | 자리 |
|---|---|---|
| 처음에 이 길로 들어오셨죠. 제 신호는 저 끝까지만 닿아요. | This is the way you came in. My signal only reaches the far end. | `MET` |
| 이 길만 지나면 바깥이에요. 제 신호는 저 끝까지만 닿아요. | Past this stretch, you're outside. My signal only reaches the far end. | `ELSEWHERE` |
| 저는 정리할 게 좀 남아서요. 먼저 들어가세요, 요원. | I've got a few things left to finish up. You go on home, Agent. | `STAY` |
| 이유 적는 칸은 비워 뒀습니다. 조심히 들어가세요, 요원. | I left the reason blank. Get home safe, Agent. | `BLANK` |
| 저도 기록을 남겼어요. 결과, 요원 생존. | I left a record, too. Result: agent alive. | `RECORD` |
| 들리세요, 요원? | Do you read me, Agent? | `CALLING` |
| 연결됐습니다. ...두고 가신 거 있으세요? | We're connected. ...Did you forget something? | `RETURNED` |

## `cut/CutRoom.gd`

방에 놓인 배전함과 장치.

| 한국어 | English | 자리 |
|---|---|---|
| 저 포탑은 제가 씁니다. 역에서 맡겨 주신 거예요. | I'll use that turret. You left it to me back at the station. | `HELD_SAY` |
| 저 포탑은 안 움직여요. 역에서 끊으신 회선에 연결돼 있거든요. | That turret won't move. It's on the line you cut back at the station. | `HELD_SAY` |
| 승강장에서 맡기신 장치가 여기도 있네요. 경비가 오면 쓰겠습니다. | The devices you left me at the platform are in here, too. I'll use them when the guards come. | `HELD_SAY` |
| 맡기신 장치는 제가 다 쓰겠습니다. 요원은 코어부터 지키세요. | I'll use everything you left me. You protect the core first. | `LAST_SAY` |
| 그동안 잘 썼지? 그 장치들, 원래 다 내 거야. 이제 돌려받을게. | Handy, weren't they? Those machines were mine to begin with. I'm taking them back now. | `BACK_SAY` |
| 너는 아무것도 안 맡겼네. 여기 사람들은 나한테 다 맡겼는데. | You haven't trusted it with a thing. People here trusted me with everything. | `NONE_SAY` |
| 되찾았습니다. 또 뺏기지는 않을 거예요. | Got it back. I won't lose it this time. | `OURS_SAY` |
| 다시 연결됐습니다. 열어 주신 배전함으로 들어왔어요. | We're connected again. I'll go in through the junction boxes you opened. | `LINK_SAY` |
| 멈췄네요. 부서진 배전함에는 저도 못 들어갑니다. 다음에는 손을 대 보세요. | It's stopped. But I can't get into a broken box either. Try touching the next one. | `BROKE_SAY` |
| 방금 저 배전함이 하늘색으로 깜빡였어요. 제가 한 게 아닌데요. | That junction box just blinked light blue. That wasn't me. | `ECHO_SAY` |

## `enemy/BomberBehavior.gd`

| 한국어 | English | 자리 |
|---|---|---|
| 한 발에 둘을 잡았습니다! | Two with one shot! | `_boast` |
| 한 발에 다 잡았습니다! | All of them with one shot! | `_boast` |

## `enemy/EnemyWall.gd`

방패병을 앞세우는 일.

| 한국어 | English | 자리 |
|---|---|---|
| 방패 뒤에 하나 숨었어요. 뛰어넘어서 잡으세요. | One's hiding behind the shield. Jump over and get them. | `settled` |

## `enemy/PatrolBehavior.gd`

| 한국어 | English | 자리 |
|---|---|---|
| 이 거리에서는 로봇이 총알을 보고 피합니다. 더 가까이 가서 쏘세요. | At this range the robot sees bullets coming and dodges. Get closer and shoot. | `_tell_hop` |

## `enemy/ShieldBehavior.gd`

| 한국어 | English | 자리 |
|---|---|---|
| 저 방패는 폭발도 막습니다. 뒤로 돌아가세요. | That shield stops explosions, too. Get around behind it. | `blocks_hit` |
| 무효 | Immune | `_show_explosion_immune_flash` |

## `stage/StageClear.gd`

골과 클리어: 출구, 전멸형 맵의 클리어 판정, 방 체인의 다음 방, 클리어 연출과 정산 배너, 회수 문서와 에필로그, 다음 장면.

| 한국어 | English | 자리 |
|---|---|---|
| 이 방은 여기까지입니다. F1을 누르면 다른 방을 고를 수 있습니다. | That's it for this room. Press F1 to pick another one. | `_on_goal_reached` |
| 연습장 | Practice Room | `_on_goal_reached` |
| 한 발도 안 쏘셨네요. 이렇게도 지나갈 수 있군요. | You didn't fire a single shot. So that's possible, too. | `_begin_clear_sequence` |
| 한 번도 맞지 않음 | No hits taken | `_begin_clear_sequence` |
| 경비 모두 처치 | All guards down | `_begin_clear_sequence` |
| 한 대도 안 맞으셨네요. 보고서에 그대로 적겠습니다. | Not a single hit on you. I'll put that in the report exactly as it is. | `_begin_clear_sequence` |
| 전부 쓰러졌어요. 이제 신호가 하나도 없습니다. | They're all down. I'm not picking up anyone now. | `_begin_clear_sequence` |
| 이 방은 여기까지입니다. 패널에서 다른 방을 고르세요. | That's it for this room. Pick another one in the panel. | `_show_playground_clear_msg` |

## `stage/StageGimmicks.gd`

| 한국어 | English | 자리 |
|---|---|---|
| 서치라이트에 걸렸어요. 경비가 더 옵니다. 일단 빛 밖으로 나오세요. | The searchlight caught you. More guards are coming. Get out of the light first. | `_on_searchlight_alert` |

## `stage/StageHud.gd`

전투 화면의 정보.

| 한국어 | English | 자리 |
|---|---|---|
| 하늘색 하트 두 칸은 제가 드린 거예요. 빨간 하트보다 먼저 깎입니다. | The two light-blue hearts are from me. You lose those before the red ones. | `tell_gift` |

## `stage/StageMidGate.gd`

중간 관문: 통과형 맵의 길목을 막는 문과, 그 문을 여는 세 가지 조건(레버, 구역 경비, 스캔 빔).

| 한국어 | English | 자리 |
|---|---|---|
| 노란 선 안 | Inside the yellow lines | `_build_mid_gate_zone` |
| 남은 경비 %d | Guards left: %d | `_set_mid_gate_zone_count` |
| 모두 처치 | All clear | `_set_mid_gate_zone_count` |
| 전기가 끊겨서 문이 안 열려요. 근처에 배전함이 하나 더 있을 거예요. | The power's out, so the door won't open. There should be one more junction box nearby. | `_tick_mid_gate` |
| 차단기는 왼쪽 발판 위에 있습니다. | The breaker's up on the platform to the left. | `_tick_mid_gate` |
| 문이 잠겼네요. 근처에 레버가 있을 거예요. | The door's locked. There should be a lever nearby. | `_tick_mid_gate` |
| 빔이 지나갈 때만 열리는 문입니다. 빔 바로 뒤에 붙어 가세요. | That door only opens while the beam goes by. Stay right behind the beam. | `_tick_mid_gate` |

## `stage/StageOutage.gd`

통신 두절 구역(route_blackout).

| 한국어 | English | 자리 |
|---|---|---|
| 요원? 아, 다행이다. 이제 들리시죠? 그런데 저는 아직 앞이 안 보여요. | Agent? Thank goodness, you can hear me now, right? I still can't see anything, though. | `BACK` |
| 보여요! 경비 위치 다시 표시합니다. | I can see! I'll point out the guards for you now. | `BACK` |
| 연결이 완전히 돌아왔습니다. 저는 기다리기만 했네요. 포탑은 이제 제가 씁니다. | We're fully connected again. All I did was wait. I'll use the turret now. | `BACK` |
| 연결이 완전히 돌아왔습니다. 저는 기다리기만 했네요. | We're fully connected again. All I did was wait. | `NO_GUN` |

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
| 파란 띠가 있는 칸에서 아래를 누르고 계세요. 숨어 있으면 총에도 안 맞아요. | Hold the down button in a blue-striped alcove. Bullets can't hit you while you hide. | `_tick_hide_zone` |

## `stage/StageVeilBeats.gd`

맵을 지나며 나오는 VEIL 의 말과 VEIL 의 시야: 진입 멘트, 첫 드론, 격리 병동 복선, 시야 붕괴, 위협 표식(VeilSight)과 전파 간섭,

| 한국어 | English | 자리 |
|---|---|---|
| 전기를 쓰는 층이 하나 더 있습니다. 층별 안내에는 없는 층이에요. | There's one more floor drawing power. It isn't on the directory. | `_setup_veil_mistakes` |
| 드론입니다. 달리는 방향 앞쪽에 폭탄을 떨어뜨려요. 폭탄이 보이면 방향을 바꾸세요. | That's a drone. It drops bombs ahead of where you're running. When you see one fall, change direction. | `_setup_veil_mistakes` |
| 이제 저한테는 소리만 들려요. 앞은 요원이 봐 주세요. | All I have now is sound. You'll have to be the one who looks. | `_act3_vision_line` |
| 안 보이는 쪽은 제가 보겠다고 했는데... 여기서는 저도 안 보여요. 이번에는 요원이 봐 주세요. | I said I'd watch what you can't see, but... I can't see in here, either. This time you'll have to look for me. | `_act3_vision_line` |
| 함정이 있어도 저한테는 안 보여요. 발밑하고 천장을 봐 주세요. | If there are traps, I can't see them. Please watch the floor and the ceiling. | `_arm_degraded_hazard_warning` |
| 저격수가 있어도 저한테는 안 보여요. 높은 데를 봐 주세요. | If there's a sniper, I can't see them. Please watch the high spots. | `_arm_degraded_hazard_warning` |
| 저 포탑은 케이블이 없어서 저도 못 꺼요. 사격이 멈췄을 때 지나가세요. | That turret has no cable, so I can't shut it off. Go past when it stops firing. | `_warn_gun` |
| 저 레이저를 건드리면 포탑이 쏩니다. 뛰어넘으세요. | Touch that laser and the turret fires. Jump over it. | `_warn_wire` |
| 저 레이저를 건드리면 포탑이 쏴요. 일부러 한 번 건드리고, 포탑이 다 쏘고 나면 지나가세요. | Touch that laser and the turret fires. Trip it once on purpose, then go through when the turret's done shooting. | `_warn_wire` |
| 위에 있는 저격수는 밑에서 못 잡아요. 조준선만 피하면서 지나가세요. | You can't get the sniper up there from down here. Just dodge the laser sight and keep going. | `_tick_avoid_warning` |
