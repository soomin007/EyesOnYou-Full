# 불 꺼진 방에서 하는 말

게임에서 뽑은 것이다. 손으로 고치지 않는다(`python tools/dialogue_doc.py`).

## `night/NightAlarm.gd`

들켰을 때의 차례(docs/design/dark_trial.md).

| 한국어 | English | 자리 |
|---|---|---|
| 저 경비가 무전으로 지원을 부르고 있어요. 끝나기 전에 쏘세요. | That guard is radioing for backup. Shoot before the call ends. | `calls` |
| 들켰어요! 5초만 버티세요. 불 끕니다! | They've seen you! Hold out for five seconds. I'll get the lights off. | `_raise` |
| 들켰어요! 10초만 버티세요. 불 끕니다! | They've seen you! Hold out for ten seconds. I'll get the lights off. | `_raise` |
| 밝아도 조준은 제가 할게요. 방탄조끼 틈이 보여서 앞에서 쏴도 한 발이면 됩니다. | I'll keep aiming even with the lights on. I can see the gaps in their armor, so one shot will do, even from the front. | `_send` |
| 불 껐습니다. 지금 자리를 옮기세요. | Lights are off. Move now. | `_cut` |
| VEIL이 불을 끄는 중 | VEIL is cutting lights | `_init` |

## `night/NightBlasts.gd`

어두운 방에서 터지는 것(docs/design/dark_rooms.md 의 격리 병동).

| 한국어 | English | 자리 |
|---|---|---|
| 방패에 총알 튕기는 소리도 커요. 자폭병이 그쪽으로 뛰어갑니다. | Bullets bouncing off a shield are loud, too. The bomber is running toward the noise. | `clang` |
| 자폭병이 이쪽으로 옵니다! 빨간 표시 밖으로 나가세요! | The bomber's coming this way. Get out of the red mark! | `speak` |
| 자폭병은 소리를 듣고 총알이 맞은 곳으로 뛰어갑니다. 그리고 폭발은 아군 적군을 가리지 않죠. | Bombers hear where your bullets land and run there. And the blast doesn't care whose side anyone's on. | `speak` |

## `night/NightBreaker.gd`

요원이 차단기를 내려서 어두워지는 방(변전소 셋째 칸, docs/design/dark_rooms.md).

| 한국어 | English | 자리 |
|---|---|---|
| 문 앞의 경비 셋은 자리를 안 비워요. 멀리서 한 발 쏘면 보러 나올 거예요. | The three guards at the door won't leave their post. Fire a shot from far away and they'll come to look. | `speak` |
| 경비가 차단기를 보러 옵니다. 지나가게 두고 뒤에서 쏘세요. 조준은 제가 합니다. | A guard's coming to check the breaker. Let them pass, then shoot from behind. I'll aim. | `speak` |

## `night/NightJam.gd`

방해 장치가 여럿인 어두운 방(통신 중계소의 둘째 칸, docs/design/dark_rooms.md).

| 한국어 | English | 자리 |
|---|---|---|
| 저 장치 옆은 저도 안 보여요. 장치부터 부수세요. | I can't see anything near that device. Break it, and I should be able to. | `tick` |
| 다시 연결됐습니다. 지금 쏘시면 한 번에 셋까지 맞습니다. | We're connected again. Shoot now, and I can hit up to three at once. | `_smashed` |

## `night/NightRadio.gd`

차단기가 내려간 방의 무전(변전소 셋째 칸).

| 한국어 | English | 자리 |
|---|---|---|
| 차단기를 내리셨으니까 경비들이 불을 못 켜요. 대신 더 몰려올 거예요. 자리부터 옮기세요. | With the breaker down, the guards can't turn the lights on. But more are coming. Change position first. | `_raise` |

## `night/NightRail.gd`

눈을 잃은 VEIL 과 지나는 방(정비 통로, docs/design/dark_rooms.md).

| 한국어 | English | 자리 |
|---|---|---|
| 서치라이트가 켜졌습니다. 누가 경보를 울린 것 같아요. 불빛 바로 뒤에 붙어 가세요. | The searchlight's on. I think someone raised the alarm. Stay right behind the light. | `_power` |
| 불빛이 따라붙었어요. 대시로 따돌리세요. | The light's on you. Dash to shake it off. | `_watch` |
| 불빛이 돌아와요. 파란 띠가 있는 칸에 숨거나, 대시로 뚫고 가세요. | The light's coming back. Hide in a blue-striped alcove, or dash through the light. | `_teach` |
| 뒤에서 발소리가 나요! 출구 쪽에서 소리를 낼 테니까 그쪽으로 뛰세요! | I hear footsteps behind you. I'll make a noise by the exit. Run toward it! | `_teach` |

## `night/NightShafts.gd`

천장의 창살로 떨어지는 빛줄기.

| 한국어 | English | 자리 |
|---|---|---|
| 안 들켰습니다. | They didn't notice you. | `_slip` |
| 빛 바로 뒤에 경비가 있습니다. 대시로 뚫고 나가서 바로 쏘세요. | There's a guard right behind the light. Dash through and shoot right away. | `_teach` |
| 저 빛을 지켜보는 경비가 있습니다. 걷지 말고 대시로 건너세요. | There's a guard watching that light. Don't walk. Dash across. | `_teach` |

## `night/NightStolen.gd`

남이 빼앗아 간 윤곽(통제실 복도의 첫 방).

| 한국어 | English | 자리 |
|---|---|---|
| 방금 그 표시, 제가 한 게 아니에요. 속이 비어 있으면 가짜입니다. | That outline just now. I didn't draw that. If it's hollow, it's fake. | `speak` |
| 저 빈 표시를 쏘면 숨어 있던 경비들이 뛰어나옵니다. 나오는 대로 쏘세요. | Shoot that hollow outline, and the hidden guards will come running out. Shoot them as they come. | `speak` |
| 저 경비, 이제 제대로 보여요. 앞에서 쏴도 한 발이면 됩니다. | I can see that guard properly now. One shot will do, even from the front. | `speak` |

## `night/VeilAim.gd`

VEIL 의 조준.

| 한국어 | English | 자리 |
|---|---|---|
| 제압 | Take down | `_draw_quiet` |

## `stage/StageDark.gd`

방의 불이 꺼지는 장면.

| 한국어 | English | 자리 |
|---|---|---|
| 불이 나갔어요. 어두우니까 경비도 멀리는 못 봅니다. 길은 선으로 표시할게요. | The lights went out. In the dark, the guards can't see far either. I'll draw the path for you. | `LINE_DARK` |
| 문은 열렸는데 불이 나갔어요. 길은 선으로 표시할게요. | The door's open, but the lights went out. I'll draw the path for you. | `LINE_DOOR` |
| 총구 불빛 때문에 들켰습니다. 자리를 옮기면 못 찾을 거예요. | They saw the muzzle flash. Move, and they'll lose you. | `_speak` |

## `stage/StageNight.gd`

어두운 방의 진행(docs/design/dark_rooms.md, dark_trial.md).

| 한국어 | English | 자리 |
|---|---|---|
| 다시 연결됐습니다. 이제 보여요. | We're connected again. I can see now. | `_back` |
| 앞에 방해 장치가 있습니다. 가까이 가면 저하고 연결이 끊기니까, 그것부터 부수세요. | There's a jammer ahead. Get close and you'll lose me, so break it first. | `_cut_off` |
| 보입니다. 조준은 제가 합니다. | I see them. I'm aiming now. | `_carry` |
| 경비가 쓰러진 동료를 봤습니다. 저 근처를 뒤질 거예요. | They found the downed guard. They'll search around there. | `_find_bodies` |
| 방금 그 표시, 제가 한 게 아니에요. | That outline just now. I didn't draw that. | `_tear` |
| 문 엽니다. 그동안 주위를 봐 주세요. | I'll open the door. Keep an eye out while I do, please. | `_open_door` |
| 앞에서 쏘면 방탄조끼에 막혀요. 뒤에서는 한 발이면 됩니다. | From the front, the vest stops your shots. From behind, one is enough. | `on_held` |
| 경비가 등을 돌리고 있어요. '제압'이 뜰 때까지 다가가서 공격하세요. | The guard's back is turned. Get close until you see "Take down," then attack. | `finish` |
| 경비가 소리를 들은 것 같아요. 이쪽으로 오니까 자리를 옮기세요. | I think a guard heard that. They're coming this way, so move somewhere else. | `_speak` |
| 저 화면을 쏘면 어두워져요. 대신 깨지는 소리가 큽니다. | Shoot that screen and it'll be dark. But it's loud when it breaks. | `_speak` |
| 저 전등을 쏘면 어두워져요. 대신 깨지는 소리가 큽니다. | Shoot that lamp and it'll be dark. But it's loud when it breaks. | `_speak` |
| 발소리는 나는데 저한테는 안 보여요. 손전등으로 비춰 주세요. | I can hear footsteps, but I can't see anyone. Shine your flashlight over there, please. | `_speak` |
