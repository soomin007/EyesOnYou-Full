# Eyes on You 대사집: 방 안의 무전

> 한국어(KO)는 코드의 글자열 그대로이고, 영어(EN)는 영어판에 들어갈 문안이다. 코드가 진실이므로 코드에서 대사를 바꾸면
> 이 파일도 같은 커밋에서 바꾼다. 말투는 `../design/dialogue_voice.md`, 번역 순서와 도구는 `../localization/guide.md` 를 따른다.
> `⏎` 는 줄바꿈(`\n`), `[[ ]]` 는 화면에서 색을 넣어 강조하는 낱말, `%d` 와 `%s` 는 숫자나 낱말이 들어가는 자리다.
> 코드 자리는 `파일.gd` 와 함수나 상수의 이름으로 적는다. 줄 번호는 적지 않는다.

방 안에서 VEIL 이 요원에게 하는 무전과 SENTINEL 전투의 자막, 방을 깬 뒤의 정산판을 싣는다. 방마다 걸어가다가 나오는 자막은 `briefing_routes.md`,
'?'와 싸우는 14-1 의 말은 `rival.md`, 잠긴 문과 서버 기록 앞의 말은 `story_docs.md` 에 있다.

따로 적지 않으면 화자는 VEIL 이고, 자막은 화면 아래 글 상자에 잠깐 떴다가 사라진다. 신뢰 단계는 낮음(cold), 중간(thaw), 높음(warm)이며,
표에 단계가 둘로만 나뉘어 있으면 낮음과 중간이 같은 줄을 쓴다.

## 1. 처음 만나는 것들

### 화면 가장자리의 표시

- 자리: 화면 밖에 있는 적을 처음 알려 줄 때 한 번.
- 화면: 화면 가장자리에 적이 있는 방향을 가리키는 하늘색 표시가 떴다. 적은 아직 화면 밖에 있다.
- 코드: `VeilSight.gd` `_call_threat`

| 신뢰 | KO | EN |
|---|---|---|
| 낮음과 중간 | 화면 밖에 있는 적은 제가 화면 끝에 표시하겠습니다. | If an enemy's out of sight, I'll mark it at the edge of your screen. |
| 높음 | 위험한 건 화면 끝에 표시해 둘게요. 요원은 앞만 보세요. | I'll mark anything dangerous at the edge of your screen. You just look ahead. |

### 적의 방향 보고

- 자리: 등 뒤나 화면의 위아래, 또는 화면 밖에서 이미 겨누고 있는 적을 처음 표시할 때 한 방에 한 번. 앞의 `%s` 에는 아래 표의 방향이, 뒤의 `%s` 에는 적의 이름이 들어간다.
- 화면: 화면 가장자리의 하늘색 표시. 흐릴 때는 표시가 깜박인다.
- 코드: `VeilSight.gd` `_call_threat`

| 신뢰 | 조건 | KO | EN |
|---|---|---|---|
| 모두 | 표시가 또렷할 때 | %s, %s입니다. | Contact, %s. %s. |
| 낮음과 중간 | 표시가 흐릴 때 | %s에 하나 있는데, 저도 흐리게만 보입니다. 직접 보십시오. | Contact, %s. It's a blur to me. Check it yourself. |
| 높음 | 표시가 흐릴 때 | %s에 하나 있는데, 저도 흐리게만 보여요. 직접 봐 주세요. | Contact, %s. It's a blur on my end, so take a look for me. |

방향을 가리키는 말이다. 문장 안에 들어가므로 영어는 소문자로 시작한다.

| 자리 | KO | EN |
|---|---|---|
| 방향 | 가까이 | close by |
| 방향 | 오른쪽 | right |
| 방향 | 오른쪽 아래 | lower right |
| 방향 | 아래쪽 | below |
| 방향 | 왼쪽 아래 | lower left |
| 방향 | 왼쪽 | left |
| 방향 | 왼쪽 위 | upper left |
| 방향 | 위쪽 | above |
| 방향 | 오른쪽 위 | upper right |

### 방해 장치

- 자리: 방해 장치의 반원 안에 처음 들어섰을 때.
- 화면: 보라색 반원 안쪽에 들어왔고 화면 가장자리의 표시가 사라졌다. 근처 바닥에 안테나가 달린 작은 장치가 있다.
- 코드: `VeilSight.gd` `_scan_for_jam`

| 신뢰 | KO | EN |
|---|---|---|
| 낮음과 중간 | 제 화면이 꺼졌습니다. 근처에 방해 장치가 있을 겁니다. 찾아서 부수십시오. | My screen's out. There should be a jammer nearby. Find it and break it. |
| 높음 | 여기서는 제 화면이 안 나와요. 근처에 방해 장치가 있을 텐데, 찾아서 부숴 주세요. | I've got no picture in here. There must be a jammer nearby. Find it and break it for me. |

### 드론

- 자리: 드론이 처음 나오는 방에서 한 번.
- 화면: 공중에 떠서 따라오는 드론. 요원이 가는 쪽 앞에 폭탄을 떨어뜨린다.
- 코드: `stage/StageVeilBeats.gd` `_drone_intro_line`

| 신뢰 | KO | EN |
|---|---|---|
| 낮음 | 드론입니다. 달리면 가는 쪽 앞에, 서 있으면 그 자리에 폭탄을 떨어뜨립니다. 떨어지는 걸 보고 비키십시오. | That's a drone. Run, and it bombs ahead of you. Stand still, and it bombs you. Watch for the drop and move. |
| 중간 | 드론입니다. 요원이 움직이는 걸 보고 폭탄 떨어뜨릴 자리를 정합니다. 저라면 폭탄이 보이는 순간 방향부터 바꾸겠습니다. | That's a drone. It aims its bombs by the way you move. If it were me, I'd change direction the second I saw one drop. |
| 높음 | 드론이에요. 달리면 가는 쪽 앞에, 서 있으면 그 자리에 폭탄을 떨어뜨려요. 떨어지는 걸 보고 비키세요. | That's a drone. Run, and it bombs ahead of you. Stand still, and it bombs you. Watch for the drop, then move. |

### 유탄병

- 자리: 막2부터 나오는 유탄병에게 처음 가까이 갔을 때 한 번.
- 화면: 대여섯 걸음 앞에 두꺼운 방폭복을 입은 경비가 유탄을 들고 서 있다. 던지는 순간 떨어질 바닥에 주황색 표시가 뜨고 1초쯤 뒤에 터진다. 바싹 다가가면 던지지 못하고 물러난다.
- 코드: `VeilDialogue.gd` `get_grenadier_intro`, `Enemy.gd` `_check_first_encounter`

| 신뢰 | KO | EN |
|---|---|---|
| 낮음 | 유탄병입니다. 바닥에 주황색 표시가 뜨면 거기서 비키십시오. 바싹 붙으면 못 던집니다. | That's a grenadier. Get clear of any orange mark on the ground. Up close, it can't throw. |
| 중간 | 유탄병입니다. 바닥에 주황색 표시가 뜨면 그 자리에 유탄이 떨어집니다. 바싹 붙으면 못 던지니, 저라면 달려들겠습니다. | That's a grenadier. An orange mark means a grenade's about to land there. Get in close and it can't throw, so I'd rush it. |
| 높음 | 유탄병이에요. 바닥에 주황색 표시가 뜨면 거기서 비키세요. 바싹 붙으면 못 던지니까, 붙을지 피할지는 요원한테 맡길게요. | That's a grenadier. See an orange mark, get clear. Up close, it can't throw. Rush it or dodge, your call. |

### 회복 조각

- 자리: 가까이에서 잡은 적에게서 나온 조각을 처음 얻었을 때 한 번. 붙어서 싸우면 회복한다는 것을 플레이어는 이 줄로 안다.
- 화면: 쓰러진 적에게서 분홍빛 십자 조각이 튀어나와 요원에게 날아왔다. 요원 머리 위에 네 쪽으로 나뉜 작은 하트가 잠깐 뜨고 한 쪽이 찬다.
- 코드: `VeilDialogue.gd` `get_heal_shard_intro`, `HealShard.gd` `_introduce`

| 신뢰 | KO | EN |
|---|---|---|
| 낮음 | 회복 조각입니다. 적을 가까이에서 잡으면 나오고, 네 개가 모이면 체력이 한 칸 찹니다. | That's a heal shard. Take an enemy down at close range and it drops one. Four fill one heart. |
| 중간 | 회복 조각이네요. 적을 가까이에서 잡을 때 나옵니다. 네 개면 체력이 한 칸 차니, 위험해도 붙어 볼 만합니다. | That's a heal shard. Close kills drop them. Four fill a heart, so getting in close may be worth the risk. |
| 높음 | 회복 조각이에요. 적을 가까이에서 잡으면 나오고, 네 개면 체력이 한 칸 차죠. 조금 위험해도 붙어 보세요. | That's a heal shard. Close kills drop them, and four fill a heart. It's risky, but try getting in close. |

### 숨는 칸

- 자리: 파란 띠가 있는 칸에 처음 들어섰을 때.
- 화면: 벽에 움푹 파인 칸과 그 둘레의 파란 띠.
- 코드: `stage/StageTerrain.gd` `_tick_hide_zone`

| 신뢰 | KO | EN |
|---|---|---|
| 모두 | 파란 띠가 있는 칸에는 숨을 수 있습니다. 안에 들어가서 아래 키를 누르고 계십시오. | You can hide in the alcoves with the blue stripe. Step inside and hold Down. |

### 망루의 불빛

- 자리: 망루나 탐조등의 불빛에 몸이 닿았을 때.
- 화면: 불빛이 붉게 바뀌고 경비가 새로 나타난다. 이 경비를 쓰러뜨려도 경험치가 없다.
- 코드: `stage/StageGimmicks.gd` `_on_searchlight_alert`

| 신뢰 | KO | EN |
|---|---|---|
| 낮음과 중간 | 불빛에 걸렸습니다. 경비가 더 옵니다. 잡아도 얻는 게 없으니 불빛부터 피하십시오. | The light caught you. More guards on the way. You get nothing for fighting them, so get out of the light. |
| 높음 | 불빛에 걸려서 경비가 더 와요. 잡아도 얻는 게 없으니까 불빛부터 피하세요. | The light's got you, and more guards are coming. They're not worth the fight. Get out of the light first. |

## 2. 함정과 저격수

### 벽 포탑

- 자리: 발사 함정에 처음 가까이 갔을 때. 한 번 들은 사람에게는 다시 나오지 않는다.
- 화면: 벽이나 발판 밑에 붙어 일정한 박자로 쏘는 포탑. 케이블도 접속함도 없고, 총으로 부술 수 없다.
- 코드: `stage/StageVeilBeats.gd` `_tick_trap_warning`

| 신뢰 | KO | EN |
|---|---|---|
| 낮음과 중간 | 저 포탑은 케이블 없이 혼자 움직입니다. 쏘고 나서 잠깐 쉴 때 지나가십시오. | That turret runs on its own, no cable. It pauses after it fires. Go then. |
| 높음 | 저 포탑은 케이블 없이 혼자 움직여요. 쏘고 나서 잠깐 쉴 때 지나가세요. | That one's got no cable, it runs by itself. It rests a moment after firing. Slip through then. |

### 지난 판에 맡긴 장치의 접속함

- 자리: 본편을 끝까지 간 사람이 다시 시작한 판에서, 지난 판에 VEIL에게 맡긴 장치의 접속함을 처음 만났을 때. 깜박임은 장치마다 한 번이고 말은 한 판에 한 번만 나온다.
- 화면: 접속함의 불과 케이블이 0.6초 동안 하늘색으로 바뀌었다가 보라색으로 돌아온다. 그 직후에 말이 나오고, VEIL의 실이 그 접속함까지 뻗는다.
- 코드: `cut/CutRoom.gd` `ECHO_SAY`

| 신뢰 | KO | EN |
|---|---|---|
| 낮음과 중간 | 저 접속함에 방금 하늘색 불이 잠깐 들어왔습니다. 저는 아직 저기에 연결한 적이 없습니다. | A blue light just came on in that junction box for a moment. I haven't connected to it yet. |
| 높음 | 저 접속함에 방금 하늘색 불이 잠깐 들어왔어요. 저는 아직 저기에 연결한 적이 없는데요. | A blue light just came on in that junction box for a second. Thing is, I haven't connected to it yet. |

### 지하철역에서 맡기거나 끊은 포탑

- 자리: 막 2의 방에서 천장에 매달린 포탑이 화면에 들어왔을 때. 한 판에 한 번만 나온다.
- 화면: 맡긴 판에서는 포탑의 총열이 들리고 하늘색 불이 들어와 앞의 경비들을 쏘기 시작한다. 끊은 판에서는 불이 꺼진 채 총열을 늘어뜨리고 있다. VEIL의 실이 그 포탑까지 뻗는다.
- 코드: `cut/CutRoom.gd` `HELD_SAY`

| 고른 것 | 신뢰 | KO | EN |
|---|---|---|---|
| 맡김 | 낮음과 중간 | 지하철역에서 맡기신 대로 저 포탑은 제가 움직입니다. 엄호하겠습니다. | You left it to me at the station, so that turret's mine to run. I'll cover you. |
| 맡김 | 높음 | 지하철역에서 맡기신 대로 저 포탑은 제가 움직여요. 엄호할게요. | You trusted me with it back at the station, so that turret's mine now. I've got you covered. |
| 끊음 | 낮음과 중간 | 지하철역에서 접속함을 끊으셔서 저 포탑은 아무도 조종하지 못합니다. | You cut the junction box at the station, so no one can control that turret. |
| 끊음 | 높음 | 지하철역에서 접속함을 끊으셔서 저 포탑은 아무도 조종하지 못해요. | You cut that box back at the station, so nobody's able to run that turret now. |

### 막 4에서 도로 빼앗기는 장치

- 자리: 막 4에 들어선 다음. 앞의 두 줄은 옛 VEIL 이, 나머지는 VEIL 이 한다. 모두 한 판에 한 번만 나온다.
- 화면: 맡긴 장치가 하늘색으로 서 있다가 눈앞에서 보라색으로 바뀐다. 접속함을 쏘면 다시 하늘색이 된다. 끊기로 한 장치의 접속함을 쏘면 하늘색으로 바뀌지 않고 전기가 튀며 부서진다.
- 코드: `cut/CutRoom.gd` `BACK_SAY` `NONE_SAY` `OURS_SAY` `LINK_SAY`, `VeilDialogue.gd` `KEPT`

| 자리 | 화자 | 신뢰 | KO | EN |
|---|---|---|---|---|
| 맡긴 장치를 처음 되빼앗을 때 | 보라색 "?" | 모두 | 그 장치들은 원래 제가 맡던 것입니다. 돌려받겠습니다. | Those devices were mine to begin with. I'm taking them back. |
| 아무것도 맡기지 않은 요원이 막 4의 첫 장치를 볼 때 | 보라색 "?" | 모두 | 아무것도 맡기지 않으셨군요. 이 시설의 사람들은 저에게 모두 맡겼습니다. | So you entrusted nothing. The people of this facility entrusted everything to me. |
| VEIL 이 처음 되찾았을 때 | VEIL | 낮음과 중간 | 장치를 되찾았습니다. 이번에는 빼앗기지 않겠습니다. | I have the devices back. I won't lose them this time. |
| VEIL 이 처음 되찾았을 때 | VEIL | 높음 | 장치를 되찾았어요. 이번에는 안 뺏겨요. | Got the devices back. Nobody's taking them from me this time. |
| 통신 중계소에서 차단기를 내려 통신이 돌아왔을 때 | VEIL | 낮음과 중간 | 다시 연결됐습니다. 끊어 두신 장치는 제가 모두 이어받겠습니다. | I'm connected again. I'll take over every device you cut loose. |
| 통신 중계소에서 차단기를 내려 통신이 돌아왔을 때 | VEIL | 높음 | 다시 연결됐어요. 끊어 두신 장치는 제가 다 이어받을게요. | I'm back. Every device you cut loose is mine now. |

끊기로 한 장치가 부서졌을 때의 "약속대로 ..." 는 최종 보스전과 같은 말이라 `rival.md` 의 최종 보스전에 있다.

### 높은 자리의 저격수

- 자리: 아래에서 쏴도 맞지 않는 저격수에 처음 가까이 갔을 때.
- 화면: 높은 발판 위의 저격수와 붉은 조준선.
- 코드: `stage/StageVeilBeats.gd` `_tick_avoid_warning`

| 신뢰 | KO | EN |
|---|---|---|
| 모두 | 저 저격수는 아래에서 쏴도 안 맞습니다. 조준선을 피해 지나가거나, 활강으로 위에서 덮치십시오. | You can't hit that sniper from down here. Slip past its aim line, or glide in from above. |

## 3. VEIL 의 화면이 무너지는 비트

### 병동의 낌새

- 자리: 격리 병동을 지나는 중. ??? 방이 있다는 것을 넌지시 알린다.
- 화면: 유리관 침상이 있는 어두운 병동. 눈에 띄게 달라지는 것은 없다.
- 코드: `stage/StageVeilBeats.gd` `_on_ward_foreshadow_zone`

| 신뢰 | KO | EN |
|---|---|---|
| 낮음과 중간 | 이 근처에 전기를 쓰는 층이 하나 더 있습니다. 그런데 가는 길이 안 보입니다. | I'm picking up power on one more floor near here. I can't see a way to it. |
| 높음 | 전기를 쓰는 층이 하나 더 있어요. 그런데 가는 길이 안 보이네요. 신경 쓰이게. | There's one more floor drawing power. I can't see how you'd get to it. It's bugging me. |

### 본편에서 화면이 무너질 때

- 자리: 막5 어느 방에서 한 번. 첫 교신에서 한 약속('요원 눈에 안 보이는 쪽은 제가 보겠습니다')을 되받는 말이다.
- 화면: 화면이 한 번 지직거리고 가장자리의 하늘색 표시가 흐트러지며 사라진다.
- 코드: `stage/StageVeilBeats.gd` `_act3_vision_line`

| 자리 | 신뢰 | KO | EN |
|---|---|---|---|
| 막5 첫 방 | 낮음과 중간 | 요원 눈에 안 보이는 쪽은 제가 보겠다고 했는데, 여기서는 못 합니다. 표시가 거의 안 잡힙니다. | I said I'd watch what you can't see. In here, I can't. I can barely get a marker up. |
| 막5 첫 방 | 높음 | 요원 눈에 안 보이는 쪽은 제가 보겠다고 했는데, 여기서는 못 하겠네요. 표시가 거의 안 잡혀요. | I said I'd watch what you can't see. I can't do it in here. I can barely get a marker up. |
| 마지막 방 | 낮음과 중간 | 제 화면이 꺼졌습니다. 소리는 들리니, 앞은 요원이 보십시오. | My screen's gone dark. I can still hear, so you do the looking. |
| 마지막 방 | 높음 | 제 화면이 꺼졌어요. 소리는 들리니까, 앞은 요원한테 맡길게요. | My screen just went dark. I can still hear, so I'm leaving the looking to you. |

### 스토리 모드에서 화면이 무너질 때

- 자리: 스토리 모드의 3번 방과 4번 방.
- 화면: 본편과 같다.
- 코드: `stage/StageVeilBeats.gd` `_act3_vision_line`

| 자리 | 신뢰 | KO | EN |
|---|---|---|---|
| 보스 바로 앞 방 | 낮음과 중간 | 여기부터는 제 표시를 너무 믿지 마십시오. | From here on, don't count on my markers. |
| 보스 바로 앞 방 | 높음 | 여기부터는 제 표시를 너무 믿지 마세요. | From here on, don't lean on my markers too much. |
| 보스가 있는 방 | 낮음과 중간 | 제 화면이 꺼졌습니다. 소리는 들리니, 앞은 요원이 보십시오. | My screen's gone dark. I can still hear, so you do the looking. |
| 보스가 있는 방 | 높음 | 제 화면이 꺼졌어요. 소리는 들리니까, 앞은 요원한테 맡길게요. | My screen just went dark. I can still hear, so I'm leaving the looking to you. |

### 화면이 무너진 뒤에 들어간 방

- 자리: 들어가고 6초쯤 지나서.
- 화면: 보통 방과 같아 보이지만 하늘색 표시가 뜨지 않는다.
- 코드: `stage/StageVeilBeats.gd` `_arm_degraded_hazard_warning`

| 자리 | 신뢰 | KO | EN |
|---|---|---|---|
| 함정이 있는 방 | 낮음과 중간 | 여기는 함정이 있어도 제 화면에 안 잡힐 수 있습니다. 발밑과 천장을 직접 보십시오. | There could be traps in here that don't show on my screen. Check the floor and the ceiling yourself. |
| 함정이 있는 방 | 높음 | 여기는 함정이 있어도 제 화면에 안 잡힐 수 있어요. 발밑이랑 천장을 직접 봐 주세요. | There could be traps here that I won't catch. Keep checking the floor and ceiling. |
| 저격수가 자리 잡은 방 | 낮음과 중간 | 여기는 저격수가 있어도 제 화면에 안 잡힐 수 있습니다. 높은 곳을 직접 보십시오. | There could be snipers in here that don't show on my screen. Check the high spots yourself. |
| 저격수가 자리 잡은 방 | 높음 | 여기는 저격수가 있어도 제 화면에 안 잡힐 수 있어요. 높은 데를 직접 봐 주세요. | There could be snipers I won't catch. Keep an eye on the high spots. |

## 4. 게이트와 레버

### 방 중간의 게이트

- 자리: 잠긴 게이트에 가까이 갔을 때 한 번.
- 화면: 빨간 등이 달린 세로 게이트. 경비를 정리하는 게이트 앞에는 바닥에 노란 선으로 그린 구역이 있다.
- 코드: `stage/StageMidGate.gd` `_tick_mid_gate`

| 게이트 | 신뢰 | KO | EN |
|---|---|---|---|
| 레버로 여는 게이트 | 낮음과 중간 | 게이트가 잠겨 있습니다. 근처 동력 레버를 찾으십시오. | The gate's locked. Look for a power lever nearby. |
| 레버로 여는 게이트 | 높음 | 게이트가 잠겨 있어요. 근처 동력 레버를 찾으세요. | The gate's locked. There's a power lever around here somewhere. |
| 경비를 정리하면 열리는 게이트 | 낮음과 중간 | 게이트가 잠겨 있습니다. 바닥의 노란 선 안에 있는 경비만 정리하면 열립니다. | The gate's locked. Clear the guards inside the yellow lines on the floor and it'll open. |
| 경비를 정리하면 열리는 게이트 | 높음 | 게이트가 잠겨 있는데, 바닥의 노란 선 안에 있는 경비만 정리하면 열려요. | The gate's locked. Just clear the guards inside the yellow lines and it'll open. |
| 스캔 빔이 지나갈 때 열리는 게이트 | 낮음과 중간 | 게이트는 스캔 빔이 지날 때만 열립니다. 빔 뒤에 붙어 통과하십시오. | The gate only opens when the scan beam passes. Stay right behind the beam and go through. |
| 스캔 빔이 지나갈 때 열리는 게이트 | 높음 | 게이트는 스캔 빔이 지나갈 때만 열려요. 빔을 뒤따라 통과하세요. | The gate only opens when the scan beam goes by. Follow it through. |

### 노란 선으로 그린 구역의 이름표

- 화자: 시스템
- 자리: 구역 위에 늘 떠 있다.
- 코드: `stage/StageMidGate.gd` `_build_mid_gate_zone` `_set_mid_gate_zone_count`

| 자리 | KO | EN |
|---|---|---|
| 구역 이름 | 노란 선 안 | Inside the yellow lines |
| 남은 수 | 남은 경비 %d | Guards left %d |
| 다 정리했을 때 | 모두 처치 | All clear |

### 잠긴 칸의 레버, 외곽 진입로

- 자리: 레버를 당겼을 때.
- 화면: 오른쪽 위에 막혀 있던 작은 칸의 문이 열렸다.
- 코드: `stage/StageSecrets.gd` `_build_back_alley_secret`

| 신뢰 | KO | EN |
|---|---|---|
| 모두 | 오른쪽 위의 잠긴 칸이 열렸습니다. 올라가 보십시오. | That locked compartment just opened, up and to the right. Go take a look. |

### 데이터 센터의 레버

- 자리: 레버를 당겨 바닥 가시의 전원을 껐을 때.
- 화면: 바닥 가시가 붉은색에서 어두운 회색으로 바뀌었다. 가시는 그대로 서 있지만 닿아도 다치지 않는다.
- 코드: `stage/StageSecrets.gd` `_build_datacenter_secret`

| 신뢰 | KO | EN |
|---|---|---|
| 낮음과 중간 | 전기가 끊겼습니다. 이제 바닥 가시 위로 지나가셔도 됩니다. | Power's off. You can walk over those floor spikes now. |
| 높음 | 전기가 끊겼으니까, 이제 바닥 가시 위로 지나가도 돼요. | Power's off. Those floor spikes won't hurt you now. |

### 냉각 시설의 레버

- 자리: 레버를 당겼을 때.
- 화면: 레버에서 경험치 구슬이 여러 개 튀어나온다.
- 코드: `stage/StageSecrets.gd` `_build_cooling_secret`

| 신뢰 | KO | EN |
|---|---|---|
| 낮음과 중간 | 레버에서 경험치가 튀어나왔습니다. 챙기십시오. | The lever threw out some XP. Grab it. |
| 높음 | 레버에서 경험치가 나왔어요. 놓치지 말고 챙기세요. | That lever had XP in it. Don't leave it behind. |

### 정찰 보상

- 자리: 앞 방에서 정찰 보상을 받고 다음 방에 들어섰을 때.
- 화면: 숨은 레버와 보급품이 있는 쪽을 가리키는 파란 표시.
- 코드: `Stage.gd` `_ready`

| 신뢰 | KO | EN |
|---|---|---|
| 낮음과 중간 | 정찰해 둔 자료가 있습니다. 숨은 레버와 보급품을 파란색으로 표시하겠습니다. | We've got recon on this sector. I'm marking the hidden levers and supplies in blue. |
| 높음 | 정찰해 둔 자료가 있어요. 숨은 레버랑 보급품을 파란색으로 표시해 둘게요. | We've got recon on this one. Hidden levers and supplies will show up in blue. |

## 5. 특별한 경비

- 자리: 처음 가까이 갔을 때 한 번씩. 방패병의 줄은 폭발이 통하지 않는 정예 방패병을 수류탄으로 맞혔을 때 나온다.
- 화면: 온몸이 황금색으로 빛나는 적, 머리 위에 보라색 계급장이 뜬 적, 방패가 보라색으로 번쩍이는 방패병.
- 코드: `Enemy.gd` `_check_first_encounter`, `enemy/ShieldBehavior.gd` `blocks_hit`

신뢰 단계를 나누지 않고 언제나 같은 보고로 말한다. 황금색과 계급장은 드론에게도 붙으므로 두 줄은 그 적을 경비라고 부르지 않는다.

| 자리 | KO | EN |
|---|---|---|
| 황금색으로 빛나는 적 | 저 황금색은 제 목록에 없는 기종입니다. 드문 만큼, 잡으면 경험치도 많이 나올 겁니다. | That gold one isn't on my list. Something that rare should be worth a lot of XP if you take it down. |
| 보라색 계급장을 단 적 | 저 계급장은 이 시설 것이 아닙니다. 다른 데서 명령을 받는 적입니다. 조심하십시오. | That insignia isn't from this facility. Whatever's wearing it answers to someone else. Be careful. |
| 폭발이 안 통하는 방패병 | 저 방패병에게는 폭발이 안 통합니다. 뒤로 돌아가서 쏘십시오. | Explosives don't work on that shield guard. Get behind it and shoot. |
| 방패병 위에 뜨는 글자 | 무효 | Immune |

### 황금색 경비를 세 번째 잡았을 때

- 자리: 세 번째로 쓰러뜨린 순간. 요원 장비의 색을 바꾸는 꾸미기 하나가 열린다.
- 화면: 황금색 경비가 쓰러진 자리에 '황금색 경비'라는 글자가 떴다.
- 코드: `stage/StageRewards.gd` `_reward_shiny_kill`

| 신뢰 | KO | EN |
|---|---|---|
| 낮음과 중간 | 황금색 경비를 세 번째 잡으셨습니다. 장비 색을 하나 열어 드리겠습니다. | That's your third gold guard. I'm unlocking a gear color for you. |
| 높음 | 황금색 경비만 벌써 세 번째네요. 장비 색 하나 열어 드릴게요. | Three gold guards already. Here, I'll unlock a gear color for you. |

| 자리 | KO | EN |
|---|---|---|
| 쓰러뜨릴 때마다 뜨는 글자 | 황금색 경비 | Gold guard |

## 6. 방을 깬 뒤

### 한 발도 안 쏘고 지나왔을 때

- 자리: 경비가 있던 방을 총을 쏘지 않고 지나왔을 때. 한 번 시작한 작전에서 한 번만 나온다.
- 화면: 출구 앞. 화면이 천천히 어두워진다.
- 코드: `stage/StageClear.gd` `_begin_clear_sequence`

| 신뢰 | KO | EN |
|---|---|---|
| 낮음과 중간 | 한 발도 안 쏘고 지나오셨습니다. 탄약 기록이 깨끗합니다. | You got through without firing a shot. The ammo log's blank. |
| 높음 | 한 발도 안 쏘고 지나왔네요. 보고서에 쓸 게 없어졌어요. | Not a single shot. Now I've got nothing to put in the report. |

### 정산판 아래의 한마디

- 자리: 수행 보너스가 있을 때. 적어도 세 방 간격으로 나온다.
- 화면: '무피격 통과 +150' 같은 줄이 적힌 정산판.
- 코드: `stage/StageClear.gd` `_begin_clear_sequence`

| 조건 | 신뢰 | KO | EN |
|---|---|---|---|
| 한 대도 안 맞음 | 낮음과 중간 | 이번 구역에서 한 대도 안 맞으셨습니다. | You didn't take a single hit in that sector. |
| 한 대도 안 맞음 | 높음 | 한 대도 안 맞았네요. 제가 할 말이 없는데요. | Not one hit. I've got nothing to say. |
| 경비를 전부 정리함 | 낮음과 중간 | 구역 경비를 전부 정리했습니다. 뒤에 남은 적은 없습니다. | Every guard in the sector's down. No one left to come up behind us. |
| 경비를 전부 정리함 | 높음 | 경비를 전부 정리했네요. 뒤는 안 봐도 되겠어요. | You cleared out every guard. Don't think we need to watch our backs. |

### 정산판의 글자

- 화자: 시스템
- 자리: 방을 깬 직후.
- 코드: `stage/StageClear.gd` `_begin_clear_sequence`

| 자리 | KO | EN |
|---|---|---|
| 도전방을 깼을 때 | 도전 완수 ⏎ 보상 추가 | Challenge complete ⏎ Bonus added |
| 한 대도 안 맞았을 때 | 한 번도 맞지 않음  +150 | No hits taken  +150 |
| 경비를 전부 정리했을 때 | 경비 모두 처치  +150 | All guards down  +150 |

두 칸 띄운 자리에서 이름과 점수가 갈라지므로, 옮길 때도 빈칸 두 개를 그대로 둔다.

## 7. 도전방

도전방 '블랙아웃 런'에서는 통신이 끊겨 VEIL 이 말하지 않는다. 들어가기 직전과 나온 뒤에만 말한다. 카드의 글은 `briefing_routes.md` 에 있다.

### 입구

- 화자: 표지와 글은 시스템, 안내는 VEIL
- 자리: 발판을 밟기 전과 밟은 순간.
- 화면: 문 앞 벽에 '출입 금지'라고 적힌 붉은 판이 걸려 있고 바닥에 밟는 발판이 있다. 문 너머는 불이 꺼져 어둡고, 그 어둠 위에 '통신 불가 구역'이라고 크게 적혀 있다.
- 코드: `stage/StageChallenge.gd` `_build_challenge_gate` `_show_challenge_briefing_banner`

| 자리 | KO | EN |
|---|---|---|
| 문 너머의 큰 글 | 통신 불가 구역 | NO SIGNAL |
| 문 앞 벽의 붉은 판 | 출입 금지 | KEEP OUT |
| 발판 앞의 안내 | 이 안은 통신이 끊깁니다. 발판을 밟으면 시간을 잽니다. ⏎ 맞으면 남은 시간이 깎입니다. | We lose comms in there. Step on the plate and the clock starts. ⏎ Every hit takes time off it. |
| 시작할 때 뜨는 제목 | 블랙아웃 런 | Blackout Run |
| 시작할 때 뜨는 글. 빗금에서 두 줄로 갈라진다 | %d초 안에 출구로 나가기 / 맞으면 -%d초 | Reach the exit in %d seconds / Each hit costs %d seconds |

### 시간을 넘겼을 때

- 자리: 남은 시간이 0이 된 순간.
- 화면: 불이 켜지고 시계가 멈춘다.
- 코드: `stage/StageChallenge.gd` `_challenge_fail`

| 신뢰 | KO | EN |
|---|---|---|
| 낮음과 중간 | 시간 초과입니다. 통신 복구, 조명 켭니다. 출구까지 그대로 가십시오. | Time's up. Comms restored, lights coming on. Keep going, straight to the exit. |
| 높음 | 시간이 다 됐어요. 통신 돌아왔고 불도 켰으니, 출구까지 그대로 가세요. | Time's up. Comms are back and the lights are on, so just keep going to the exit. |

### 혼자 빠져나왔을 때

- 자리: 시간 안에 출구에 닿은 순간.
- 화면: 밝은 출구 앞.
- 코드: `stage/StageClear.gd` `_on_goal_reached`

| 신뢰 | KO | EN |
|---|---|---|
| 낮음과 중간 | 통신 돌아왔습니다. 혼자서 빠져나오셨네요. | Comms are back. You got out of there on your own. |
| 높음 | 통신 돌아왔어요. 저 없이도 잘하시네요. 그래도 저는 계속 말할 거예요. | Comms are back. You do fine without me. I'm going to keep talking anyway. |

## 8. SENTINEL

막3 마지막 방에서 만나는 큰 경비 장비다. SENTINEL 의 통보는 감정이 없는 설비 경보문이고, 화면 위쪽에 큰 글씨로 뜬다.
몸 양쪽의 등은 평소에는 꺼져 있다가 공격 직전에만 빨갛게 켜지고, 공격이 시작되면 꺼진다.
SENTINEL 이 몸에서 뿜는 것은 '김'이라고 부르고, 바닥 설비에서 솟는 것은 '증기'라고 부른다.

### 등장

- 화자: SENTINEL, VEIL
- 자리: 차례로 이어진다.
- 화면: 불이 꺼졌다가 위쪽 거치대에서 큰 기계가 내려온다. 몸에 붉은 불빛.
- 코드: `boss/SentinelDirector.gd` `_run_boss_intro_beats`

| 화자 | 신뢰 | KO | EN |
|---|---|---|---|
| SENTINEL |  | 미등록 인원 1명 감지. 출입 권한 없음. | 1 unregistered person detected. No clearance. |
| SENTINEL |  | 격리 장비 SENTINEL 기동. | Containment unit SENTINEL online. |
| VEIL | 낮음과 중간 | 몸통 양쪽에 빨간불이 켜지면 곧 공격합니다. 피한 다음에 쏘십시오. | When the red lights on its sides come on, it's about to attack. Dodge first, then shoot. |
| VEIL | 높음 | 몸통 양쪽에 빨간불이 켜지면 곧 공격해요. 피한 다음에 쏘세요. | Red lights on its sides mean it's about to attack. Dodge first, then shoot. |
| SENTINEL |  | 퇴거 불응. 제거 개시. | Failure to vacate. Commencing removal. |

### 스토리 모드의 첫 안내

- 자리: 스토리 모드에는 등장 장면이 없어서 이 줄이 대신 나온다.
- 코드: `boss/SentinelDirector.gd` `_spawn_boss`

| 신뢰 | KO | EN |
|---|---|---|
| 모두 | 적 몸통 양쪽에 빨간불이 켜지면 곧 공격이 옵니다. 먼저 피하고, 그다음에 쏘십시오. | When its sides light up red, an attack's coming. Dodge first, then shoot. |

### 단계가 바뀔 때

- 자리: SENTINEL 의 체력이 줄어 움직임이 바뀔 때. 화면 위쪽에 큰 글씨로 뜬다.
- 화면: 바닥 덮개 네 개가 열린다. 다음 단계에서는 돌진이 잦아지고 천장에서 잔해가 떨어진다.
- 코드: `boss/SentinelDirector.gd` `_on_boss_phase_changed`

| 자리 | KO | EN |
|---|---|---|
| 2단계 | 바닥 덮개가 열리고 있습니다. 물러나십시오. | The floor hatches are opening. Step back. |
| 3단계 | 움직임이 거칠어졌습니다. 더 자주 돌진하고, 천장에서도 잔해가 떨어집니다. | It's getting wilder. It'll charge more often, and there's debris coming off the ceiling. |

### 싸우는 중에 처음 한 번씩

- 자리: 상황이 처음 일어난 순간.
- 화면: 여러 층 발판이 있는 높은 방. 바닥에서 증기 기둥이 솟고 위쪽 발판 두 곳에 전기가 흐른다. 돌진하기 전에는 붉은 선이 그어진다.
- 코드: `boss/SentinelDirector.gd` `_summon_facility_hazards` `_on_boss_sweep_telegraphed` `_on_boss_overheat_stalled` `_on_boss_purge_started` `_on_boss_fire_patch_ignited`

| 상황 | 신뢰 | KO | EN |
|---|---|---|---|
| 바닥에서 증기가 처음 올라올 때 | 낮음과 중간 | 바닥에서 증기가 올라옵니다. 적을 그 위로 끌어들이면 떨어집니다. | Steam is coming up through the floor. Lure it over a vent and it'll drop. |
| 바닥에서 증기가 처음 올라올 때 | 높음 | 바닥에서 증기가 올라와요. 적을 그 위로 끌어들이면 떨어져요. | There's steam coming up through the floor. Draw it over a vent and it'll drop. |
| 첫 돌진 예고 | 낮음과 중간 | 붉은 선 높이로 돌진합니다. 다른 높이로 피하십시오. | It charges along the red line. Get above or below it. |
| 첫 돌진 예고 | 높음 | 붉은 선 높이로 돌진해요. 다른 높이로 피하세요. | It's going to charge along that red line. Get above or below it. |
| 증기를 맞고 바닥에 처음 떨어졌을 때 | 낮음과 중간 | 바닥에 떨어졌습니다. 지금 쏘십시오. | It's down. Shoot now. |
| 증기를 맞고 바닥에 처음 떨어졌을 때 | 높음 | 바닥에 떨어졌어요. 지금 쏘세요. | It's on the floor. Take your shot. |
| 첫 김 뿜기 예고 | 낮음과 중간 | 밑과 양옆으로 김을 뿜습니다. 비키십시오. | It vents steam below and to both sides. Get clear. |
| 첫 김 뿜기 예고 | 높음 | 밑과 양옆으로 김을 뿜어요. 비키세요. | It's venting steam below and to both sides. Step clear. |

### 같은 상황이 되풀이될 때

- 자리: 두 번째부터는 짧게 외친다.
- 코드: `boss/SentinelDirector.gd` `_on_boss_sweep_telegraphed` `_on_boss_purge_started`

| 상황 | KO | EN |
|---|---|---|
| 돌진 예고 | 높이를 바꾸십시오. | Move up or down. |
| 김 뿜기 예고 | 밑과 양옆을 피하십시오. | Don't stand under it or beside it. |

### 자폭

- 자리: 처음은 자폭하는 척하다가 다시 떠오르고, 두 번째가 진짜다.
- 화면: 화면 아래쪽에 붉은 띠가 깔리고 남은 시간이 뜬다. 띠 위로 올라가면 산다.
- 코드: `boss/SentinelDirector.gd` `_on_boss_self_destruct_disarmed` `_on_boss_self_destruct_started`

| 상황 | 신뢰 | KO | EN |
|---|---|---|---|
| 속임수가 끝났을 때 | 낮음과 중간 | 속임수였습니다. 다시 떠오릅니다. | It was a trick. It's getting back up. |
| 속임수가 끝났을 때 | 높음 | 속임수였네요. 다시 떠올라요. | That was a trick. It's coming back up. |
| 진짜 자폭 뒤의 잔해 | 낮음과 중간 | 터진 뒤 주황 표시가 뜨면 피하십시오. 잔해가 떨어집니다. | After the blast, debris falls on the orange marks. Stay off them. |
| 진짜 자폭 뒤의 잔해 | 높음 | 터진 뒤 주황 표시가 뜨면 피하세요. 잔해가 떨어져요. | Once it blows, watch for orange marks and stay off them. Debris lands there. |
| 진짜 자폭 | 낮음과 중간 | 이번에는 진짜입니다. 붉은 띠 위로 올라가십시오. | This time it's real. Get above the red band. |
| 진짜 자폭 | 높음 | 이번에는 진짜예요. 붉은 띠 위로 올라가세요. | It's real this time. Get above the red band. |

| 자리 | KO | EN |
|---|---|---|
| 붉은 띠 옆의 이름표, 시스템 | 붉은 띠 위로 올라가십시오 | Get above the red band |

### 쓰러뜨린 뒤

- 화자: ?, VEIL
- 자리: '?'가 처음으로 말을 거는 장면. 두 줄이 이어진다.
- 화면: 멈춘 화면. 바닥에 쓰러진 큰 기계. 왼쪽에 형체 없이 지직거리는 검은 얼룩(이름은 '?'), 다음 줄에서는 VEIL 초상.
- 코드: `boss/SentinelDirector.gd` `_play_sentinel_reveal`

| 화자 | KO | EN |
|---|---|---|
| ? | 수고하셨습니다, 요원. 그건 문 앞에 세워 둔 경비 장비입니다. ⏎ 드라이브는 더 안쪽에 있습니다. 천천히 오십시오. | Nicely done, Agent. That was just a machine I left by the door. ⏎ The drive is further in. Take your time. |
| VEIL | 방금 그 목소리는 제 회선으로 들어왔는데, 제 목록에 없는 상대입니다. ⏎ 언제부터 듣고 있었는지도 모르겠습니다. | That voice came in on my line. It isn't on any list I have. ⏎ I don't know how long it's been listening. |

## 부록. 배경의 표지판

방 그림 속에 그려 넣은 글이다. 그림의 일부라서 번역하지 않는다(`tools/i18n_rules.json` 의 `skip_files`). 표지판을 고칠 때 방 이름과 어긋나지 않는지 보려고 모아 둔다.
아래는 한글이 든 표지판이고, `EXIT` 처럼 원래 영어인 글은 싣지 않았다.

| 그림 파일 | 적힌 말 |
|---|---|
| `gfx/rooms/Cargo.gd` | 하역 도크, 반입 관리, 출하 구역, 검수 대기 |
| `gfx/rooms/Cooling.gd` | 흡기 라인, 필터 구역, 배기 스택, 밸브 제어, 응축 인입, 매니폴드, 집수조, 배수 밸브 |
| `gfx/rooms/CoreRooms.gd` | 반응로 제어실, 코어 방어, 코어 관제홀, 최상위 권한 구역 |
| `gfx/rooms/Hauling.gd` | 차량 야적장, 검수 대기 |
| `gfx/rooms/LastLine.gd` | 붕괴 진행, 대피, 통제 구역 봉쇄, 저지선 |
| `gfx/rooms/Outskirts.gd` | 정비 통로 07, 시험 단계 |
| `gfx/rooms/Power.gd` | 고압 위험, 변전 구역, 인입 개폐소, 활선 주의, 배전, 제어실, 차단기 |
| `gfx/rooms/Relay.gd` | 중계 설비, 출력 점검 중, 중계 홀, 회선 점검, 송신탑 기단, 출입 통제 |
| `gfx/rooms/Ruins.gd` | 격리 구획 승강로, 지상 방면, 중층 정비 통로, 지상 출구 |
| `gfx/rooms/Sealed.gd` | 실험 구역, 관측 |
| `gfx/rooms/Security.gd` | 보안 검문, 신원 확인, 사로 진입, 통제 구역, 함정 통로, 경고 |
| `gfx/rooms/Servers.gd` | 서버 열람실, 접근 기록, 서버실 07, 코어 접근, C 구역, 코어, 코어 스위치룸, 무전 끊김 |
| `gfx/rooms/Underground.gd` | SILO-7 접근 통로, 폐쇄: 2025.11, 선로 방면, 선로 진입 금지, 무인 운행 중, ARCTURUS 발주, 환승, 지상, 개찰 구역, 통행 기록 없음, 주차 구역 |
| `gfx/rooms/Vaults.gd` | 제7 격납고, 출입 통제 |
| `gfx/rooms/Watch.gd` | 모니터 전실, 무인 감시, 통제실, 감시망, 검증 게이트, 통행 대조, 보안 스캔, 감시 활성 |
| `gfx/rooms/Waterworks.gd` | 구 배수 간선, 펌프 가동 중, 정션 P-3, 만수위 주의, 배수 펌프 |

## 실은 글자열 수

| 소스 | 글자열 |
|---|---|
| `Enemy.gd` | 2 |
| `Stage.gd` | 2 |
| `VeilDialogue.gd` | 6 |
| `VeilSight.gd` | 17 |
| `boss/SentinelDirector.gd` | 31 |
| `enemy/ShieldBehavior.gd` | 2 |
| `stage/StageChallenge.gd` | 7 |
| `stage/StageClear.gd` | 11 |
| `stage/StageGimmicks.gd` | 2 |
| `stage/StageMidGate.gd` | 9 |
| `stage/StageRewards.gd` | 3 |
| `stage/StageSecrets.gd` | 5 |
| `stage/StageTerrain.gd` | 1 |
| `stage/StageVeilBeats.gd` | 21 |
| 합계 | 119 |
