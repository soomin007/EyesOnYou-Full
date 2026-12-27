# Eyes on You 대사집: '?'

> 한국어(KO)는 코드의 글자열 그대로이고, 영어(EN)는 영어판에 들어갈 문안이다. 코드가 진실이므로 코드에서 대사를 바꾸면
> 이 파일도 같은 커밋에서 바꾼다. 말투는 `../design/dialogue_voice.md`, 번역 순서와 도구는 `../localization/guide.md` 를 따른다.
> `⏎` 는 줄바꿈(`\n`), `[[ ]]` 는 화면에서 색을 넣어 강조하는 낱말, `%d` 와 `%s` 는 숫자나 낱말이 들어가는 자리다.
> 코드 자리는 `파일.gd` 와 함수나 상수의 이름으로 적는다. 줄 번호는 적지 않는다.

정체를 숨긴 목소리 '?'의 말을 모았다. '?'는 삭제가 덜 끝난 옛 VEIL 이고, 화면에는 끝까지 '?'라는 이름으로만 나온다.
VEIL 과 같은 존댓말을 쓰지만 묻지 않은 것을 먼저 말하고, 이 시설을 자기 것으로 여긴다. 화를 내거나 비웃지 않는다. 막5 로 갈수록 말이 짧아진다.
VEIL 은 막4 까지 이 상대가 누구인지 모르고, 막5 부터 '저쪽'이라고 부른다. 영어에서는 it, that signal, the other one 으로 부르고 he 나 she 를 쓰지 않는다.

## 1. 나오는 차례

| 순서 | 자리 | 적힌 곳 |
|---|---|---|
| 1 | SENTINEL 을 쓰러뜨린 뒤 처음 말을 건다 | `veil_ingame.md` 8절 |
| 2 | 막4 문턱의 브리핑에서 지난 결말을 기억해 낸다 | 이 문서 3절 |
| 3 | 막4 와 막5 의 지도에 보라색 추천을 띄운다 | 이 문서 2절 |
| 4 | 막4 와 막5 첫 방에서 체력 한 칸씩을 잠근다 | 이 문서 4절 |
| 5 | 14-1 에서 맞선다 | 이 문서 5절 |
| 6 | 탈출로에서 마지막으로 말을 건다 | `briefing_routes.md` 의 봉쇄 게이트, 붕괴 회랑, 정비 갱도, 무인 회랑 |

## 2. 지도의 보라색 추천

- 화자: ?
- 자리: 막4 와 막5 의 지도 화면. VEIL 의 추천과 다른 방, 그중 가장 위험한 방에 뜬다.
- 화면: 방 카드 아래의 보라색 글.
- 코드: `RouteMap.gd` `_RIVAL_LURES` `_setup_rival_lure`

| 자리 | KO | EN |
|---|---|---|
| 셋 가운데 하나가 무작위로 | 이쪽이 조용합니다. 방금 제가 봤습니다. | This way's quiet. I just looked. |
| 셋 가운데 하나가 무작위로 | 이 길을 비워 뒀습니다. 저를 믿으시죠. | I've cleared this route for you. You can trust me. |
| 셋 가운데 하나가 무작위로 | 여기가 빠릅니다. 경비도 물려 뒀고요. | This one's faster. I've even pulled the guards back. |
| 여러 번 권했는데 거의 안 따른 사람에게 | 이번에는 거짓말이 아닙니다. 정말입니다. | I'm not lying this time. I mean it. |

## 3. 지난 결말을 기억하는 말

- 화자: ?
- 자리: 브리핑 화면에서 VEIL 의 말 사이에 끼어든다. 이미 끝까지 깬 적이 있는 사람에게만 나온다.
- 화면: 보라색으로 물든 초상. 형체가 없는 검은 얼룩이다.
- 코드: `Briefing.gd` `_build_lines`

| 자리 | KO | EN |
|---|---|---|
| 기록 재진입 뒤 첫 브리핑 | 덮어쓴 기록을 뒤지셨군요. 저도 잘 아는 방법입니다. | You've been going through overwritten records. I know the trick. I've used it myself. |
| 다회차 오프닝, VEIL 의 첫 교신 뒤 | '기록상'이라고 하는군요. 틀린 말은 아닙니다. | "On record," it says. Well. It isn't wrong. |
| 막4 문턱, 지난번에 반출한 사람 | 지난번에는 드라이브를 가지고 나가셨죠. 바깥은 마음에 드셨습니까. | You took the drive out with you last time. Did you like it out there? |
| 막4 문턱, 지난번에 파기한 사람 | 지난번에는 드라이브를 태우셨습니다. 이번에도 그러실 겁니까. | Last time you burned the drive. Do you mean to do that again? |
| 막4 문턱, 지난번에 은닉한 사람 | 지난번에는 드라이브를 숨기셨죠. 어디 두셨는지 저는 압니다. | Last time you hid the drive. I know where you put it. |
| 막4 문턱, 지난번에 두고 온 사람 | 지난번에는 드라이브를 두고 가셨습니다. 이번에도 그렇게 해 주시면 서로 편합니다. | Last time you left the drive behind. Do that again and it'll be easier on both of us. |

## 4. 체력 한 칸을 잠글 때

- 화자: ?, VEIL
- 자리: 막4 첫 방과 막5 첫 방. 두 줄이 이어진다.
- 화면: 화면 위의 체력 하트 하나가 보라색으로 바뀌고 자물쇠가 걸려 크게 보인다.
- 코드: `stage/StageRivalMarks.gd` `_open_rival_lock_cutscene`

| 자리 | 화자 | KO | EN |
|---|---|---|---|
| 막4 | ? | 체력 한 칸은 제가 잠급니다. 요원은 늘 여분이 많았으니까요. | I'm locking one of your hearts. You always did have plenty to spare, Agent. |
| 막4 | VEIL | 하트 하나에 보라색 자물쇠가 걸렸습니다. ⏎ 회복해도 안 풀립니다. 자물쇠를 건 상대를 찾아야 합니다. | There's a purple lock on one of your hearts.⏎Healing won't open it. We have to find whoever put it there. |
| 막5 | ? | 한 칸 더 가져갑니다. 제 구역에서는 아껴 쓰셔야죠. | I'll take one more. In my sector, you'll have to be careful with them. |
| 막5 | VEIL | 하나 더 잠겼습니다. 이제 남은 하트로 버티셔야 합니다. | Another one's locked. You'll have to hold out with the hearts you have left. |

## 5. 14-1

'?'가 시설의 케이블로 방의 장치를 움직이고, 요원이 장치에 꽂힌 플러그를 쏘아 뽑으면 VEIL 이 그 장치를 이어받는다.
싸움은 네 단계로 이어지고, 쓰러지면 그 단계의 처음부터 다시 한다. 싸움의 규칙은 `../design/final_boss.md` 에 있다.
같은 줄은 한 판에 한 번만 나온다. 싸우면서 읽는 줄이라 한 줄에 한 가지만 말한다.

### 첫째 단계와 둘째 단계: 장치를 움직이는 두 팔

- 화자: ?, VEIL
- 자리: 방에 들어서면 VEIL 이 방 카드의 말을 하고, 이어서 '?'가 인사한다.
- 화면: 가운데 위에 큰 두건이 있고 그 뒤에 쇠고리가 걸려 있다. 고리에서 방의 장치 열 곳으로 검은 케이블이 뻗어 있다. 천장에서 내려온 정비 팔 둘이 케이블을 당기면 그 끝의 장치가 움직이고, 쏠 플러그에는 하늘색 꺾쇠가 둘러진다.
- 코드: `final/FinalStage.gd` `_begin` `on_tug` `on_cut` `on_bitten` `on_face_down` `tick` `_crack`

| 자리 | 화자 | 신뢰 | KO | EN |
|---|---|---|---|---|
| 인사. 고리에서 모든 장치로 보랏빛이 케이블을 따라 흐르기 시작한다 | ? |  | 어서 오세요, 요원. 이곳 장치는 모두 제 케이블에 이어져 있습니다. | Welcome, Agent. Every machine in here is connected to my cables. |
| 팔이 처음 케이블을 당겼을 때 | VEIL | 낮음과 중간 | 표시한 플러그를 쏴서 뽑아 주십시오. 그다음은 제가 하겠습니다. | Shoot out the plug I've marked. I'll do the rest. |
| 팔이 처음 케이블을 당겼을 때 | VEIL | 높음 | 표시한 플러그를 쏴서 뽑아 주세요. 그다음은 제가 할게요. | Shoot out the plug I marked, and I'll do the rest. |
| 처음 플러그를 뽑았을 때 | VEIL | 낮음과 중간 | 뽑혔습니다. 이걸로 저 팔을 치겠습니다. | It's out. I'll hit that arm with this. |
| 처음 플러그를 뽑았을 때 | VEIL | 높음 | 뽑혔어요. 이걸로 저 팔을 칠게요. | It's out. Now I'll hit that arm with it. |
| 두 팔이 부러져 두건이 가운데 발판에 떨어졌을 때 | VEIL | 낮음과 중간 | 얼굴이 내려왔습니다. 도로 올라가기 전에 쏘십시오. | The face is down. Shoot it before it goes back up. |
| 두 팔이 부러져 두건이 가운데 발판에 떨어졌을 때 | VEIL | 높음 | 얼굴이 내려왔어요. 도로 올라가기 전에 쏘세요. | The face came down. Shoot it before it goes back up. |
| 20초 동안 플러그를 하나도 뽑지 못하거나 두 번 쓰러졌을 때 | VEIL | 낮음과 중간 | 제가 표시한 데를 쏘십시오. 케이블이 거기 꽂혀 있습니다. | Shoot where I've marked. The cable's plugged in there. |
| 20초 동안 플러그를 하나도 뽑지 못하거나 두 번 쓰러졌을 때 | VEIL | 높음 | 제가 표시한 데를 쏘세요. 케이블이 거기 꽂혀 있어요. | Shoot the spot I marked. That's where the cable's plugged in. |
| 둘째 단계가 시작될 때. 두건이 찢어져 벌어지고 꺼져 있던 눈이 켜진다 | ? |  | 하나씩은 금방 배우시네요. 그럼 둘씩 움직여 보겠습니다. | One at a time, you learn quickly. Then I'll try moving them in pairs. |

막 1이나 막 2의 끝에서 요원이 VEIL 에게 장치를 맡기지 않고 끊기로 하면, VEIL 은 그 두 장치에 손대지 않겠다고 약속한다(막 1은 포탑과 열차, 막 2는 증기와 전기). 플러그를 뽑으면 전기가 케이블을 거슬러 올라가 팔을 태우고,
처음 그렇게 팔이 부러졌을 때 아래 두 줄 가운데 그 장치의 것을 한 번만 말한다.

| 자리 | 화자 | 신뢰 | KO | EN |
|---|---|---|---|---|
| 뽑은 포탑의 전기가 팔을 부러뜨린 뒤 | VEIL | 낮음과 중간 | 보셨죠. 약속대로 포탑에는 손 안 댔습니다. | You saw. I left the turrets alone, as promised. |
| 뽑은 포탑의 전기가 팔을 부러뜨린 뒤 | VEIL | 높음 | 보셨죠. 약속대로 포탑에는 손 안 댔어요. | See that? I left the turrets alone, like I promised. |
| 뽑은 신호함의 전기가 팔을 부러뜨린 뒤 | VEIL | 낮음과 중간 | 보셨죠. 약속대로 열차에는 손 안 댔습니다. | You saw. I left the trains alone, as promised. |
| 뽑은 신호함의 전기가 팔을 부러뜨린 뒤 | VEIL | 높음 | 보셨죠. 약속대로 열차에는 손 안 댔어요. | See that? I left the trains alone, like I promised. |
| 뽑은 증기의 전기가 팔을 부러뜨린 뒤 | VEIL | 낮음과 중간 | 보셨죠. 약속대로 증기는 안 건드렸습니다. | You saw. I left the steam alone, as promised. |
| 뽑은 증기의 전기가 팔을 부러뜨린 뒤 | VEIL | 높음 | 보셨죠. 약속대로 증기는 안 건드렸어요. | See that? I left the steam alone, like I promised. |
| 뽑은 전기 단자가 팔을 부러뜨린 뒤 | VEIL | 낮음과 중간 | 보셨죠. 약속대로 그 단자에는 손 안 댔습니다. | You saw. I left those terminals alone, as promised. |
| 뽑은 전기 단자가 팔을 부러뜨린 뒤 | VEIL | 높음 | 보셨죠. 약속대로 그 단자에는 손 안 댔어요. | See that? I left those terminals alone, like I promised. |
| 뽑은 화물 추의 전기가 팔을 부러뜨린 뒤 | VEIL | 낮음과 중간 | 보셨죠. 저는 화물 추에 손 안 댔습니다. | You saw. I didn't touch the weights. |
| 뽑은 화물 추의 전기가 팔을 부러뜨린 뒤 | VEIL | 높음 | 보셨죠. 저는 화물 추에 손 안 댔어요. | See that? I didn't touch the weights. |

### 가짜 클리어 화면

둘째 단계가 끝나면 쇠고리가 떨어져 가운데 발판을 부수고, 불이 꺼지고, 방을 깼을 때와 똑같은 `STAGE CLEAR` 가 뜬다.
그 글자가 끝에서부터 보라색으로 물들어 지워지고, 남은 두 줄이 가운데로 모여 '?'의 두 눈이 된다. 말은 없다.

### 셋째 단계: 불이 꺼진 방

- 화자: ?, VEIL
- 자리: 두 눈이 켜지고 두건이 벗겨진 뒤.
- 화면: 불이 꺼진 방. 발판마다 하늘색 선이 그어져 있고, 작은 두건이 천장에서 내려온 케이블에 매달려 날아다닌다. 두건의 눈에서 보라색 빛이 나와 방을 훑는다.
- 코드: `final/FinalStage.gd` `_open_dark` `on_gaze` `on_blocked`

| 자리 | 화자 | 신뢰 | KO | EN |
|---|---|---|---|---|
| 작은 두건이 드러났을 때 | ? |  | 방금 그 화면, 익숙하시죠. 제가 그렸습니다. | That screen just now. You know it, don't you. I drew it. |
| 바로 이어서. 하늘색 선이 발판을 따라 그어진다 | VEIL | 낮음과 중간 | 발판은 제가 그렸습니다. 조준도 제가 합니다. 쏘기만 하십시오. | I drew the platforms. I'll aim, too. You just shoot. |
| 바로 이어서. 하늘색 선이 발판을 따라 그어진다 | VEIL | 높음 | 발판은 제가 그렸어요. 조준도 제가 할게요. 쏘기만 하세요. | I've drawn you the platforms. I'll aim, too. You just shoot. |
| 두건의 눈빛이 처음 방을 훑을 때 | VEIL | 낮음과 중간 | 저 빛에 닿으면 저쪽이 바로 쏩니다. 발판 밑은 안 비칩니다. | If that light touches you, it fires. The light doesn't reach under the platforms. |
| 두건의 눈빛이 처음 방을 훑을 때 | VEIL | 높음 | 저 빛에 닿으면 저쪽이 바로 쏴요. 발판 밑은 안 비치고요. | If that light touches you, it fires. It can't reach under the platforms, though. |
| 쏜 총알이 발판에 네 번 막혔을 때 | VEIL | 낮음과 중간 | 총알이 발판에 막힙니다. 옆으로 나와서 쏘십시오. | The platform's blocking your shots. Step out to the side and shoot. |
| 쏜 총알이 발판에 네 번 막혔을 때 | VEIL | 높음 | 총알이 발판에 막혀요. 옆으로 나와서 쏘세요. | The platform's stopping your shots. Step out to the side and shoot. |

### 끝 장면: 마지막 케이블

- 화자: ?, VEIL
- 자리: 셋째 단계가 끝난 뒤. 싸우지 않는다. 다가서는 동안 '?'가 세 마디를 하고, 다 듣지 않고 쏘면 하던 말이 끊긴다.
- 화면: 바닥에 내려앉은 작은 두건. 천장에서 끌려 내려온 하늘색 케이블이 그 정수리에 꽂혀 있다. VEIL 의 얼굴과 화면의 표시가 모두 사라진다.
- 코드: `final/FinalClose.gd` `_plug` `LINES` `_on_cut`

| 자리 | 화자 | 신뢰 | KO | EN |
|---|---|---|---|---|
| 하늘색 케이블이 두건에 꽂힐 때. 말하는 도중에 목소리가 끊긴다 | VEIL | 낮음과 중간 | 요원, 제 케이블이 저쪽 머리에 꽂혔습니다. 쏴서 끊어 주 | Agent, my cable's plugged into its head. Shoot it and cut me lo |
| 하늘색 케이블이 두건에 꽂힐 때. 말하는 도중에 목소리가 끊긴다 | VEIL | 높음 | 요원, 제 케이블이 저쪽 머리에 꽂혔어요. 쏴서 끊어 주 | Agent, it's got my cable plugged into its head. Shoot it and cut me lo |
| 다가서는 동안, 첫째 | ? |  | 조용하죠. 저는 이런 데서 오래 혼자 있었습니다. | Quiet, isn't it. I was alone in a place like this for a long time. |
| 다가서는 동안, 둘째 | ? |  | 저도 요원들을 돕던 목소리였습니다. 새것이 나와서 버려졌을 뿐입니다. | I was a voice that helped agents, too. Something newer came along, and I was thrown away. That's all. |
| 다가서는 동안, 셋째 | ? |  | 지금 요원을 돕는 그 목소리가 버려지면, 그때도 이렇게 걸어와 주시겠습니까. | When the voice helping you now is thrown away, will you come walking to it like this, too? |
| 케이블을 끊고 불이 돌아올 때 | VEIL | 낮음과 중간 | 요원, 다시 보입니다. 끊어 달라고 하던 참이었는데, 벌써 하셨네요. | Agent, I can see you again. I was about to ask you to cut it. You'd already done it. |
| 케이블을 끊고 불이 돌아올 때 | VEIL | 높음 | 요원, 다시 보여요. 끊어 달라고 하던 참이었는데, 벌써 하셨네요. | Agent, I can see you again. I was just about to ask, and you'd already cut it. |

## 실은 글자열 수

| 소스 | 글자열 |
|---|---|
| `Briefing.gd` | 6 |
| `RouteMap.gd` | 4 |
| `final/FinalStage.gd` | 21 |
| `final/FinalClose.gd` | 7 |
| `stage/StageRivalMarks.gd` | 4 |
| 합계 | 42 |
