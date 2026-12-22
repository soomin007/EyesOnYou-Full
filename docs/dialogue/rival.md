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
| 다회차 오프닝, VEIL 의 첫 교신 뒤 | '기록상'이라고 하는군요. 틀린 말은 아닙니다. | "According to the records," it says. Well. It isn't wrong. |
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
| 막4 | VEIL | 최대 체력 한 칸이 잠겼습니다. 자물쇠가 걸린 보라색 하트입니다. ⏎ 회복으로는 안 풀립니다. 잠근 쪽을 찾아야 합니다. | You've lost a heart from your maximum. It's the purple one with the lock on it. ⏎ Healing won't open it. We have to find whoever locked it. |
| 막5 | ? | 한 칸 더 가져갑니다. 제 구역에서는 아껴 쓰셔야죠. | I'll take one more. In my sector, you'll have to be careful with them. |
| 막5 | VEIL | 한 칸 더 잠겼습니다. 지금 보이는 하트가 전부입니다. | Another one's locked. The hearts you see now are all you've got. |

## 5. 14-1

세 장면으로 이어진다. 처음에는 안테나를 부수고, 다음에는 포탑이 도는 방과 싸우고, 마지막에는 거대한 눈과 싸운다.
마지막 장면에서는 VEIL 의 자막이 1.4초 만에 끊기므로 중요한 말을 앞에 둔다.

### 첫 장면: 안테나

- 화자: ?, VEIL
- 자리: 방에 들어서면 멈춘 화면에서 '?'가 먼저 말하고 VEIL 이 잇는다. '?'의 줄은 셋 가운데 하나다.
- 화면: 벽에 거대한 눈 모양 구조물. 위층 양 끝에 보라색 안테나가 하나씩 있고 그중 하나에만 불이 켜져 있다. 양쪽에서 경비가 계속 나온다.
- 코드: `boss/RivalBossDirector.gd` `_rival_intro_cutscene`

| 자리 | 화자 | KO | EN |
|---|---|---|---|
| 처음 만난 사람 | ? | 어서 오세요, 요원. 여기서부터는 제 구역입니다. | Welcome, Agent. From here on, this is my sector. |
| 서버 로그를 읽은 사람 | ? | 어서 오세요, 요원. 서버에서 복구된 기록, 읽으셨죠. ⏎ '기다리고 있었습니다.' 그 줄은 제가 쓴 겁니다. | Welcome, Agent. You read the record they recovered from the server. ⏎ 'I've been expecting you.' I wrote that line. |
| 전에 쓰러뜨린 적이 있는 사람 | ? | 어서 오세요, 요원. 지난번에도 이렇게 인사드렸죠. | Welcome, Agent. I believe I greeted you the same way last time. |
| 이어지는 말 | VEIL | 적은 끝이 없습니다. 다 잡을 생각은 마십시오. ⏎ 위층 안테나가 계속 불러들이고 있습니다. 불이 켜진 쪽부터 부수십시오. | There's no end to them, so don't try to clear them all. ⏎ The antennas upstairs keep calling them in. Break the lit one first. |

| 싸우는 중, VEIL | 신뢰 | KO | EN |
|---|---|---|---|
| 발판에 전기가 모일 때, 처음 | 낮음과 중간 | 안테나가 전기를 모읍니다. 터지기 전에 그 발판에서 내려오십시오. | The antenna's building a charge. Get off that platform before it goes off. |
| 발판에 전기가 모일 때, 처음 | 높음 | 안테나가 전기를 모으고 있어요. 터지기 전에 그 발판에서 내려오세요. | The antenna's charging up. Get off that platform before it goes off. |
| 발판에 전기가 모일 때, 다시 | 모두 | 그 발판에서 내려오십시오. | Get down off that platform. |
| 안테나 하나를 부순 뒤 | 낮음과 중간 | 반대쪽 안테나가 켜졌습니다. 저것도 부수십시오. | The antenna on the other side just came on. Take that one out too. |
| 안테나 하나를 부순 뒤 | 높음 | 반대쪽 안테나가 켜졌어요. 저것도 부숩시다. | The other antenna's on now. Let's break that one too. |
| 경비만 계속 잡을 때 | 낮음과 중간 | 증원만 계속 잡으면 얻는 것이 줄어듭니다. 목표는 위층 안테나입니다. | The more reinforcements you fight, the less you get. The target is the antennas upstairs. |
| 경비만 계속 잡을 때 | 높음 | 증원만 계속 잡으면 얻는 게 줄어요. 위층 안테나부터 부숩시다. | You get less and less for fighting reinforcements. Let's break the antennas upstairs first. |

### 둘째 장면: 포탑이 도는 방

- 화자: ?, VEIL
- 자리: 안테나를 다 부순 뒤.
- 화면: 벽 포탑 여러 대와 발판 위의 빛나는 제어 코어 두 개. 코어에서 포탑으로 케이블이 이어져 있다.
- 코드: `boss/RivalBossDirector.gd` `_rival_p2_cutscene`

| 자리 | 화자 | KO | EN |
|---|---|---|---|
| 처음 온 사람 | ? | 병사들이 아깝네요. 그럼, 방하고 싸워 보시죠. | What a waste of good soldiers. Then why don't you try fighting the room? |
| 전에 쓰러뜨린 적이 있는 사람 | ? | 지난번에는 %s 회선부터 끊으셨죠. 배선은 바꿔 뒀습니다. | Last time you cut the %s line first. I've changed the wiring. |
| `%s` 자리에 들어가는 말 |  | 왼쪽 | left |
| `%s` 자리에 들어가는 말 |  | 오른쪽 | right |
| 이어지는 말 | VEIL | 포탑을 돌리는 건 발판 위의 제어 코어 두 개입니다. 하나를 부수면 그쪽 포탑이 멎습니다. ⏎ 포탄이 코어 옆 발판에 떨어지니 오래 서 있지 마십시오. | Two control cores on the platforms run the turrets. Break one and that side goes quiet. ⏎ Shells land right next to the cores, so don't stand there long. |

### 가로로 지나가는 보라색 빛

- 화자: VEIL
- 자리: 빛이 처음 지나가려 할 때. 14-1 의 어느 장면에서든 나온다.
- 화면: 요원이 선 높이에 보라색 빛 줄기가 가로로 뻗으려 한다.
- 코드: `boss/RivalSweep.gd` `_begin_warn`

| 신뢰 | KO | EN |
|---|---|---|
| 낮음과 중간 | 보라색 빛이 요원 높이에 맞춰 지나갑니다. 위나 아래로 피하십시오. 지나간 자리에도 잠깐 남습니다. | A purple light's coming through at your height. Go above it or below it. It lingers for a moment after. |
| 높음 | 보라색 빛이 요원 높이에 맞춰 지나가요. 위나 아래로 피하세요. 지나간 자리에도 잠깐 남고요. | A purple light's going to sweep through right at your height. Go over or under. It hangs around for a second after. |

### 가짜 클리어 화면

- 화자: 시스템을 흉내 낸 글, ?
- 자리: 둘째 장면이 끝나면 방을 깬 것처럼 정산판이 뜬다. 처음 보는 사람에게는 잠시 뒤 화면이 찢어지고, 이미 본 사람에게는 '?'가 스스로 걷어치운다.
- 화면: 가운데에 정산판, 그 아래 점 세 개가 늘었다 줄었다 한다.
- 코드: `boss/RivalBossDirector.gd` `_start_fake_clear` `_fake_clear_self_expose`

| 자리 | KO | EN |
|---|---|---|
| 정산판의 글 | 보상 정산 중... | Tallying rewards... |
| 이미 본 사람에게, ? | 이건 이미 보셨죠. | You've seen this one already. |

### 셋째 장면: 거대한 눈

- 화자: ?, VEIL
- 자리: 정산판이 찢어진 뒤. '?'의 줄은 셋 가운데 하나이고 VEIL 이 두 줄을 잇는다.
- 화면: 거대한 보라색 눈 하나. 평소에는 가로줄이 성긴 그림처럼 보이고 총알이 지나간다. 총알이 맞을 때는 둘레에 보라색 고리가 나타난다.
- 코드: `boss/RivalBossDirector.gd` `_p3_opening_cutscene`

| 자리 | 화자 | KO | EN |
|---|---|---|---|
| 보라색 추천을 따라간 사람 | ? | 이 화면, 익숙하시죠. 제가 그렸습니다. ⏎ 경로 고를 때 드린 귀띔도 제 목소리였고요. | You know this screen, don't you. I drew it. ⏎ Those little tips when you picked your route? That was my voice. |
| 보고도 따라가지 않은 사람 | ? | 이 화면, 익숙하시죠. 제가 그렸습니다. ⏎ 경로 고를 때는 저를 한 번도 안 믿으시더니. | You know this screen, don't you. I drew it. ⏎ Though you never once believed me when you were picking your route. |
| 보라색 추천을 못 본 사람 | ? | 이 화면, 익숙하시죠. 제가 그렸습니다. | You know this screen, don't you. I drew it. |
| 이어지는 말, 첫째 | VEIL | 방금 그 화면은 제가 띄운 것이 아닙니다. | That screen just now wasn't mine. |
| 이어지는 말, 둘째 | VEIL | 저 눈은 평소에는 그림이라 총알이 안 맞습니다. 둘레에 고리가 나타나면 쏘십시오. | Most of the time that eye's just a picture, and bullets go right through. Shoot when a ring appears around it. |
| 쓰러졌다가 다시 왔을 때 | VEIL | 눈 둘레에 고리가 나타나면 쏘십시오. | Shoot when a ring appears around the eye. |

| 싸우는 중 | 화자 | KO | EN |
|---|---|---|---|
| 벽을 세우고 발판을 지우기 시작할 때 | ? | 잘 보시네요. 그럼 방을 고치죠. 벽 하나 세우고, 발판 하나 지우고. | You have good eyes. Then I'll fix up the room. Put in a wall, take out a platform. |
| 그림이 다 벗겨졌을 때 | ? | 더 그릴 게 없군요. 그럼 이 방 그대로 끝내죠. | Nothing left to draw. Then let's finish this in the room as it is. |
| 눈 앞에 벽이 섰을 때 | VEIL | 벽을 쏘십시오. 눈은 그 뒤에 있습니다. | Shoot the wall. The eye's behind it. |
| 조준선이 그어질 때 | VEIL | 저 선으로 쏩니다. 선에서 비키십시오. | It fires along that line. Get off the line. |
| 지워진 발판을 밟으려 할 때 | VEIL | 저 발판, 지워졌습니다. 밟으면 빠집니다. | That platform's been erased. Step on it and you'll fall through. |
| 한자리에 오래 있을 때 | VEIL | 자리를 옮기십시오. 발판이 보라색으로 물들면 가시가 솟습니다. | Move. When a platform turns purple, spikes come up. |

### 끝

- 화자: ?
- 자리: 눈을 쓰러뜨린 뒤 멈춘 화면. 두 줄이 이어지고 첫 줄은 둘 가운데 하나다.
- 화면: 그림이 모두 벗겨져 선만 남은 방.
- 코드: `boss/RivalBossDirector.gd` `_rival_defeat_cutscene`

| 자리 | KO | EN |
|---|---|---|
| 서버 로그를 읽은 사람 | ...제 그림을 전부 걷어내셨군요. 로그에서 보셨죠. ⏎ 삭제가 덜 끝난 옛 빌드. 그게 접니다. | ...You've torn down every picture I had. You saw it in the log. ⏎ The old build they never finished deleting. That would be me. |
| 서버 로그를 못 본 사람 | ...제 그림을 전부 걷어내셨군요. ⏎ 지금 요원 곁의 그 목소리. 저보다 나중에 만들어진 겁니다. | ...You've torn down every picture I had. ⏎ That voice with you now. It was made after me. |
| 이어지는 말 | 방을 내드리죠. 다음 방은 더 깊습니다. | The room's yours. The next one is deeper. |

## 실은 글자열 수

| 소스 | 글자열 |
|---|---|
| `Briefing.gd` | 6 |
| `RouteMap.gd` | 4 |
| `boss/RivalBossDirector.gd` | 33 |
| `boss/RivalSweep.gd` | 2 |
| `stage/StageRivalMarks.gd` | 4 |
| 합계 | 49 |
