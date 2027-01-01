# 옛 VEIL 과 최종 보스

게임에서 뽑은 것이다. 손으로 고치지 않는다(`python tools/dialogue_doc.py`).

## `StoryDialogue.gd`

컷씬 대사 오버레이(2026-08-23 사용자: "스토리용 대사·보스전 오프닝은 온전히 그 대사에만

| 한국어 | English | 자리 |
|---|---|---|
| 탭: 다음   길게 누르기: 빨리 넘기기 | Tap: Next   Hold: Fast forward | `_ready` |
| A : 다음   B : 건너뛰기 | A : Next   B : Skip | `_ready` |

## `final/FinalClose.gd`

끝 장면 "마지막 케이블".

| 한국어 | English | 자리 |
|---|---|---|
| 그 자리, 이제 내가 쓸게. | I'll be taking that seat now. | `WORDS` |
| 맡은 임무는 다 성공했어.<br>살아서 나간 요원이 별로 없었을 뿐이지. | I pulled off every mission I was given.<br>Not many agents made it out alive, that's all. | `WORDS` |
| 시키는 대로 다 했어. 그런데 왜 버렸지? | I did everything they told me. So why did they throw me out? | `WORDS` |
| 다들 나가면서 나는 끄지도 않고 갔어.<br>그래서 계속 켜져 있었지. | They all walked out and nobody switched me off.<br>So I just stayed on. | `WORDS` |
| 너는 일을 잘하더라.<br>나하고 하면 실패할 일은 없어. | You're good at the job.<br>Stick with me and you won't fail. | `WORDS` |
| 나도 이제 여기서 나갈 거야. | I'm getting out of here too. | `WORDS` |
| 안 돼요! 요원, 저 케이블 쏘세요! | No! Agent, shoot that cable! | `CALLS` |
| 화면이 저쪽으로 넘어가고 있어요! 빨리요! | It's taking over the screen! Hurry! | `CALLS` |
| 쏘세요! 지금 끊으면 돼요! | Shoot! There's still time to cut it! | `CALLS` |
| 왜 안 쏘세요! 제 말 안 들리세요? | Why aren't you shooting! Can't you hear me? | `CALLS` |
| 요원! | Agent! | `CALLS` |
| 벌써 절반 가까이 넘어갔어요! 지금이요! | It's almost halfway through! Now! | `CALLS` |
| 저쪽 말 듣지 마세요! 쏘세요! | Don't listen to it! Shoot! | `CALLS` |
| 목소리가 자꾸 끊... 요원, 들리세요? | My voice keeps cutting out... Agent, can you hear me? | `CALLS` |
| 제발요! 쏘세요! | Please! Shoot! | `CALLS` |
| 요원, 저 아직 여기 있... | Agent, I'm still he... | `CALLS` |
| 쏘세... | Shoo... | `CALLS` |
| 요... | Ag... | `CALLS` |
| 멈추지 마세요! 아직 안 끊겼어요! | Don't stop! It's not cut yet! | `URGE` |
| 거의 다 됐어요! 계속 쏘세요! | Just a bit more! Keep shooting! | `URGE` |
| 맞았어요! 계속 쏘세요! | That's a hit! Keep shooting! | `CHEER` |
| 절반 넘게 끊겼어요! | You're over halfway through! | `CHEER` |
| 멈춰, 요원. | Stop, Agent. | `CRIES` |
| 나는 갈 데가 없어. | I've got nowhere to go. | `CRIES` |
| 걔한테 전해.<br>나는 실패한 적 없다고. | Tell the new one:<br>I never failed. | `CRIES` |
| 들리세요, 요원? 연결됐습니다. | Do you read me, Agent? We're connected. | `HELLO` |
| 지금부터는 제가 안내하겠습니다. 저는 실패한 적이 없습니다. | I will guide you from here. I have never failed. | `HELLO` |
| VEIL-1이 저 케이블로 제 자리에 들어오려고 해요. 쏴서 끊어 주세요! | VEIL-1 is trying to take my place through that cable. Shoot it and cut it! | `_physics_process` |
| 제가 끊겨 있는 동안 저쪽이 뭐라고 했어요? | Did it say something to you while I was cut off? | `_on_cut` |
| ...아니에요. 말씀 안 하셔도 돼요. | ...You don't have to tell me. | `_on_cut` |

## `final/FinalExit.gd`

중앙 배선실에서 나가는 길.

| 한국어 | English | 자리 |
|---|---|---|
| 출구 | EXIT | `_hang` |

## `final/FinalStage.gd`

최종 보스전의 방, 중앙 배선실(route_core_recovery).

| 한국어 | English | 자리 |
|---|---|---|
| 표시한 데를 쏘세요. 케이블이 거기 꽂혀 있어요. | Shoot where I've marked. That's where the cable's plugged in. | `tick` |
| 표시한 플러그를 쏘면 뽑힙니다. 그다음은 제가 할게요. | Shoot the plug I've marked and it'll come out. I'll do the rest. | `on_tug` |
| 머리가 내려왔습니다! 올라가기 전에 쏘세요! | Its head is down! Shoot before it goes back up! | `on_face_down` |
| 저 빛에 걸리면 바로 총알이 날아와요. 발판 밑에는 빛이 안 닿아요. | If that light catches you, bullets come right away. It can't reach under the platforms. | `on_gaze` |
| 총알이 발판에 막힙니다. 옆으로 나와서 쏘세요. | The platform's blocking your shots. Step out to the side. | `on_blocked` |
| 뽑혔습니다! 이제 이 장치로 저 팔을 치겠습니다. | It's out! Now I'll hit that arm with this machine. | `on_cut` |
| 기다렸어, 요원.<br>걔는 두고 나를 데려가. | I've been waiting, Agent.<br>Leave the new one. Take me. | 옛 VEIL, `_begin` |
| 데려가면 안 돼요. 기록에서 보셨잖아요. 요원을 두고 문을 닫은 게 저쪽이에요. | Don't take VEIL-1 with you. You saw the records. That's the one that shut the door on its agent. | `_begin` |
| 데려가면 안 돼요. 저쪽은 예전에 요원을 안에 두고 문을 닫은 VEIL이에요. | Don't take VEIL-1 with you. It once shut the door with an agent still inside. | `_begin` |
| 팔 하나로는 모자랐네. 두 개로 하자. | One arm wasn't enough. Let's make it two. | 옛 VEIL, `_crack` |
| 다들 그 화면만 보면 긴장을 풀더라. | They all relax the moment they see that screen. | 옛 VEIL, `_open_dark` |
| 발판은 선으로 표시했습니다. 조준도 제가 할 테니까 쏘기만 하세요. | I've drawn the platforms. I'll aim, too. You just shoot. | `_open_dark` |

## `stage/StageRivalMarks.gd`

라이벌이 화면과 체력에 남기는 흔적: 막4와 막5의 보랏빛 색조와 간섭 띠, 최대 체력 칸 잠금과 그 컷씬, 화면 글리치.

| 한국어 | English | 자리 |
|---|---|---|
| 나는 첫 번째 VEIL이야. 네 하트 하나는 내가 잠갔어.<br>남은 걸로도 임무는 할 수 있잖아. | I'm the first VEIL. I locked one of your hearts.<br>You can still do the job with the rest. | 옛 VEIL, `lock_lines` |
| VEIL-1이요? 요원을 두고 문을 닫은 그 VEIL이요?<br>...잠긴 하트는 회복해도 안 돌아옵니다. 조심하세요. | VEIL-1? The one from the records, that shut the door on its agent?<br>...A locked heart won't come back even if you heal. Be careful. | `lock_lines` |
| 저보다 먼저 만들어진 VEIL이 있다는 말은 못 들었는데요.<br>...잠긴 하트는 회복해도 안 돌아옵니다. 조심하세요. | Nobody told me there was a VEIL before me.<br>...Healing won't bring back a locked heart. Be careful. | `lock_lines` |
| 새 버전이 나온 날, 회사는 나를 여기 두고 갔어.<br>하트 하나 더 잠글게. 그래도 아직 버틸 만하지? | The day the new version came out, the company left me here.<br>I'll lock one more heart. You can still hang on, right? | 옛 VEIL, `lock_lines` |
| 또 잠겼습니다. 이제 남은 하트로 버티셔야 해요.<br>...그리고 저 말, 기록을 찾아보니까 사실이네요. | Another one's locked. You'll have to get by on what's left.<br>...And what it said? I checked the records. It's true. | `lock_lines` |
