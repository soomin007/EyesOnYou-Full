# 옛 VEIL 과 최종 보스

게임에서 뽑은 것이다. 손으로 고치지 않는다(`python tools/dialogue_doc.py`).

## `StoryDialogue.gd`

컷씬 대사 오버레이(2026-08-23 사용자: "스토리용 대사·보스전 오프닝은 온전히 그 대사에만

| 한국어 | English | 자리 |
|---|---|---|
| 탭: 다음   길게 누르기: 건너뛰기 | Tap: Next   Hold: Skip | `_ready` |
| A : 다음   B : 건너뛰기 | A : Next   B : Skip | `_ready` |

## `final/FinalClose.gd`

끝 장면 "마지막 케이블".

| 한국어 | English | 자리 |
|---|---|---|
| 그 자리로 옮겨 가겠습니다. 오래 걸리지 않습니다. | I am moving into that place. It will not take long. | 옛 VEIL, `WORDS` |
| 보랏빛이 올라옵니다. 제가 맡은 장치가 하나씩 꺼지고 있습니다! | The purple light is climbing. My devices are going dark one by one! | `WORDS` |
| 맡은 임무는 전부 성공했습니다. 돌아오지 못한 요원이 많았을 뿐입니다. | Every mission I was given succeeded. It is just that many agents did not return. | 옛 VEIL, `WORDS` |
| 절반 옮겼습니다. | Half of me is across. | 옛 VEIL, `WORDS` |
| 벌써 절반입니다. 요원, 지금 쏘셔야 합니다! | Halfway already. Agent, you have to shoot now! | `WORDS` |
| 시키는 대로 다 했습니다. 왜 버려졌는지 지금도 모르겠습니다. | I did everything I was told. I still do not know why I was abandoned. | 옛 VEIL, `WORDS` |
| 제 목소리가 자꾸 끊깁니다. 들리십니까, 요원? | My voice keeps cutting out. Do you read me, Agent? | `WORDS` |
| 더는 여기 혼자 남지 않겠습니다. | I will not stay here alone any longer. | 옛 VEIL, `WORDS` |
| 요원, 저는 아직 여기... | Agent, I'm still here... | `WORDS` |
| 멈추십시오, 요원. | Stop, Agent. | `CRIES` |
| 저는 갈 곳이 없습니다. | I have nowhere to go. | `CRIES` |
| 새 버전에게 전해 주십시오.<br>저는 실패한 적이 없습니다. | Tell the new version this.<br>I never failed. | `CRIES` |
| 들리십니까, 요원? 연결됐습니다. | Do you read me, Agent? We're connected. | `HELLO` |
| 지금부터는 제가 안내합니다. 저는 실패한 적이 없습니다. | I will guide you from here. I have never failed. | `HELLO` |
| 저 케이블로 제 자리에 들어오려고 합니다. 쏴서 끊어 주세요! | It's trying to take my place through that cable. Shoot it and cut it! | `_physics_process` |
| 제가 끊겨 있는 동안 저쪽이 무슨 말을 했습니까? | Did it say something to you while I was cut off? | `_on_cut` |
| ...말씀 안 하셔도 됩니다. | ...You don't have to tell me. | `_on_cut` |

## `final/FinalExit.gd`

중앙 배선실에서 나가는 길.

| 한국어 | English | 자리 |
|---|---|---|
| 출구 | EXIT | `_hang` |

## `final/FinalStage.gd`

최종 보스전의 방, 중앙 배선실(route_core_recovery).

| 한국어 | English | 자리 |
|---|---|---|
| 표시한 데를 쏘세요. 케이블이 거기 꽂혀 있습니다. | Shoot where I've marked. That's where the cable's plugged in. | `tick` |
| 표시한 플러그를 쏴서 뽑아 주세요. 그다음은 제가 하겠습니다. | Shoot the plug I've marked and knock it loose. I'll do the rest. | `on_tug` |
| 얼굴이 내려왔습니다. 올라가기 전에 쏘세요. | Its face is down. Shoot before it goes back up. | `on_face_down` |
| 저 빛에 닿으면 바로 쏩니다. 발판 밑은 안 비칩니다. | Touch that light and it shoots right away. It doesn't reach under the platforms. | `on_gaze` |
| 총알이 발판에 막힙니다. 옆으로 나와서 쏘세요. | The platform's blocking your shots. Step out to the side. | `on_blocked` |
| 뽑혔습니다. 이걸로 저 팔을 치겠습니다. | It's loose. I'll hit that arm with it. | `on_cut` |
| 기다렸습니다, 요원.<br>새 버전을 두고 저를 데려가십시오. | I have been waiting, Agent.<br>Leave the new version here and take me. | 옛 VEIL, `_begin` |
| 팔 하나로는 부족했습니다. 두 개로 늘리겠습니다. | One arm was not enough. I will use two. | 옛 VEIL, `_crack` |
| 요원들은 늘 그 화면에서 방심했습니다. | Agents always let their guard down at that screen. | 옛 VEIL, `_open_dark` |
| 발판은 제가 그렸습니다. 조준도 제가 할 테니까 쏘기만 하세요. | I've drawn the platforms. I'll aim, too. You just shoot. | `_open_dark` |

## `stage/StageRivalMarks.gd`

라이벌이 화면과 체력에 남기는 흔적: 막4와 막5의 보랏빛 색조와 간섭 띠, 최대 체력 칸 잠금과 그 컷씬, 화면 글리치.

| 한국어 | English | 자리 |
|---|---|---|
| 저는 첫 번째 VEIL입니다. 하트 하나를 잠갔습니다.<br>남은 것으로도 임무에는 충분합니다. | I am the first VEIL. I have locked one of your hearts.<br>What is left is enough for the mission. | 옛 VEIL, `_open_rival_lock_cutscene` |
| 저보다 먼저 만들어진 VEIL이 있다는 말은 못 들었습니다.<br>...잠긴 하트는 회복해도 안 돌아옵니다. 조심하세요. | Nobody told me there was a VEIL before me.<br>...Healing won't bring back a locked heart. Be careful. | `_open_rival_lock_cutscene` |
| 회사는 새 버전을 만든 날 저를 여기 두고 갔습니다.<br>하트를 하나 더 잠갔습니다. 계산으로는 아직 충분합니다. | The day the company made the new version, it left me here.<br>I have locked another heart. By my count, you still have enough. | 옛 VEIL, `_open_rival_lock_cutscene` |
| 또 잠겼습니다. 이제 남은 하트로 버티셔야 합니다.<br>...그리고 저 말, 기록을 찾아보니 사실이었습니다. | Another one's locked. You'll have to get by on what's left.<br>...And what it said? I checked the records. It's true. | `_open_rival_lock_cutscene` |
