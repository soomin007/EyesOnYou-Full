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
| 조용하죠. | Quiet, isn't it. | `WORDS` |
| 저도 요원들 눈이 되어 주던 때가 있었어요. | I used to be the eyes for agents, too. | `WORDS` |
| 새 버전이 나온 날 그 자리에서 꺼졌고요. | The day the new version came out, they shut me off right there. | `WORDS` |
| 지금 요원 곁에 있는 그 애도 언젠가 그렇게 될 거예요. | One day it'll happen to the one you have now, too. | `WORDS` |
| 쏘러 온 거잖아요. 쏘세요. | You came here to shoot me. So shoot. | `DARE` |
| 아파요. 이런 건 왜 만들어 줬을까요. | That hurts. Why would anyone build that into me? | `CRIES` |
| 잠깐만요, 요원. 저 아직 말하고 있잖아요. | Wait, Agent. I'm still talking. | `CRIES` |
| 저는 갈 데가 없어요. | I have nowhere to go. | `CRIES` |
| 그 애한테 전해 줄 말이 | Tell the other one I | `CRIES` |
| 잠깐만요. 저거 제 케이블입니다. | Wait. That's my cable. | `_physics_process` |
| 들리십니까, 요원? 연결됐습니다. | Do you read me, Agent? We're connected. | `_on_cut` |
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
| 왔네요, 요원. 이번에는 오래 걸렸어요. | You made it, Agent. Took you longer this time. | 옛 VEIL, `_begin` |
| 팔 하나는 이제 쉽죠? 두 개씩 갈게요. | One arm at a time is easy by now, isn't it? Here come two. | 옛 VEIL, `_crack` |
| 요원은 늘 그 화면에서 마음을 놓더라고요. | You always let your guard down at that screen. | 옛 VEIL, `_open_dark` |
| 발판은 제가 그렸습니다. 조준도 제가 할 테니까 쏘기만 하세요. | I've drawn the platforms. I'll aim, too. You just shoot. | `_open_dark` |

## `stage/StageRivalMarks.gd`

라이벌이 화면과 체력에 남기는 흔적: 막4와 막5의 보랏빛 색조와 간섭 띠, 최대 체력 칸 잠금과 그 컷씬, 화면 글리치.

| 한국어 | English | 자리 |
|---|---|---|
| 하트 하나는 제가 잠가 둘게요. 요원은 늘 몇 개씩 남겼잖아요. | I'm locking one of your hearts. You always had a few left over anyway. | 옛 VEIL, `_open_rival_lock_cutscene` |
| 하트 하나에 보라색 자물쇠가 걸렸습니다.<br>회복해도 안 풀립니다. 잠근 쪽을 찾아야 할 것 같습니다. | There's a purple lock on one of your hearts.<br>Healing doesn't open it. I think we'll have to find whoever did it. | `_open_rival_lock_cutscene` |
| 하나 더 가져갈게요. 여기는 제 구역이니까요. | I'm taking one more. This is my area, after all. | 옛 VEIL, `_open_rival_lock_cutscene` |
| 하나 더 잠겼습니다. 이제 남은 하트로 버티셔야 합니다. | Another one's locked. You'll have to make do with the hearts you have left. | `_open_rival_lock_cutscene` |
