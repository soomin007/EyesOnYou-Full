# Eyes on You 대사집: 브리핑과 지도

> 한국어(KO)는 코드의 글자열 그대로이고, 영어(EN)는 영어판에 들어갈 문안이다. 코드가 진실이므로 코드에서 대사를 바꾸면
> 이 파일도 같은 커밋에서 바꾼다. 말투는 `../design/dialogue_voice.md`, 번역 순서와 도구는 `../localization/guide.md` 를 따른다.
> `⏎` 는 줄바꿈(`\n`), `[[ ]]` 는 화면에서 색을 넣어 강조하는 낱말, `%d` 와 `%s` 는 숫자나 낱말이 들어가는 자리다.
> 코드 자리는 `파일.gd` 와 함수나 상수의 이름으로 적는다. 줄 번호는 적지 않는다.

새 게임의 오프닝부터 방에 들어가기 전 브리핑, 지도의 방 카드, 방 안을 걸어갈 때 나오는 자막까지를 플레이어가 만나는 차례로 싣는다.
지난 결말을 기억하는 '?'의 말과 지도의 보라색 추천은 `rival.md`, 수임 기록과 문서는 `story_docs.md`, 쓰러진 뒤와 레벨업의 말은 `ui.md` 에 있다.

## 1. 오프닝

- 화자: 시스템, VEIL
- 자리: 새 게임을 시작하면 수임 기록(`story_docs.md`) 다음에 차례로 나온다. 한 번이라도 끝까지 깬 사람에게는 다회차 문안이 나온다.
  한 판에 한 번만 나온다. 1막에서 쓰러져 처음으로 돌아왔을 때는 수임 기록과 함께 건너뛰고 방 앞의 브리핑만 나온다.
- 화면: 밤의 시설 외벽. 큰 저장 탱크, 가로등, 철조망, 문 앞에 선 요원의 뒷모습. 왼쪽 위에 STAGE 번호, 왼쪽에 VEIL 초상과 이름.
- 코드: `VeilDialogue.gd` `INTRO_SYSTEM` `INTRO_VEIL` `INTRO_SYSTEM_REPLAY` `INTRO_VEIL_REPLAY` `get_intro_veil_lines`

#### 첫 플레이, 시스템 화면

- KO:
  > 임무: 보안 시설 SILO-7 침투
  > 목표: 심장부의 데이터 드라이브 회수 후 탈출
  > 도면 없음. 사전 정보 없음.
  > 현장 지원 AI: VEIL
  > 작전명: PALIMPSEST
- EN:
  > Mission: Infiltrate secure facility SILO-7
  > Objective: Recover the data drive from the heart of the facility and get out
  > No floor plan. No prior intel.
  > Field support AI: VEIL
  > Codename: PALIMPSEST

#### 첫 플레이, VEIL 의 첫 교신

두 화면으로 나뉘어 나온다.

- KO:
  > 통신 연결됐습니다. 들리십니까, 요원?
  > 도면은 저도 못 받았습니다. 보이는 대로 말씀드리겠습니다.
  > 요원 눈에 안 보이는 쪽은 제가 보겠습니다.
- EN:
  > Comms are up. Can you hear me, Agent?
  > I didn't get a floor plan either. I'll call things out as we go.
  > I'll watch what you can't see.

- KO:
  > 심장부로 들어가 드라이브를 꺼내고, 살아서 나오면 됩니다.
  > 경비를 다 잡을 필요는 없습니다. 출구에 닿으면 그 구역은 끝입니다.
  > 외곽부터 들어갑니다.
- EN:
  > Get to the heart of the facility, take the drive, get out alive.
  > You don't have to fight every guard. Just reach the exit.
  > We'll start with the outskirts.

#### 다회차, 시스템 화면

- KO:
  > 임무: 보안 시설 SILO-7 침투
  > 목표: 심장부의 데이터 드라이브 회수 후 탈출
  > 이전 작전 기록: 덮어쓰기됨 (잔여 흔적 검출)
  > 현장 지원 AI: VEIL
  > 작전명: PALIMPSEST
- EN:
  > Mission: Infiltrate secure facility SILO-7
  > Objective: Recover the data drive from the heart of the facility and get out
  > Previous record: overwritten (residual traces detected)
  > Field support AI: VEIL
  > Codename: PALIMPSEST

스토리 모드이거나 스토리 모드만 끝내 본 사람에게 나온다. 본편을 끝까지 간 사람에게는 이 화면 대신 아래의 화면이 나온다. 드라이브 처리와 장치는 지난 판에서 고른 것이고, 하나도 맡기지 않았거나
하나도 끊지 않았으면 그 줄이 빠진다(`VeilDialogue._last_record`, `state/RivalMemory.gd`).

- KO:
  > 작전명: PALIMPSEST
  > 현장 지원 AI: VEIL
  > 이전 작전 기록: 덮어쓰기됨 (일부 복구)
  > 드라이브 처리: 파기
  > 맡긴 장치: 포탑, 증기
  > 끊은 장치: 열차, 전기, 화물 추
- EN:
  > Codename: PALIMPSEST
  > Field support AI: VEIL
  > Previous record: overwritten (partly recovered)
  > Drive: Destroy
  > Entrusted devices: Turret, Steam
  > Devices cut: Train, Electricity, Weight

#### 다회차, VEIL 의 첫 교신

두 화면으로 나뉘어 나오고, 바로 뒤에 '?'가 끼어든다(`rival.md`).

- KO:
  > 통신 연결됐습니다. 들리십니까, 요원?
  > 기록상 요원과는 처음인데, 요원 장비가 벌써 제 목록에 있습니다.
  > 등록 날짜만 지워져 있습니다.
- EN:
  > Comms are up. Can you hear me, Agent?
  > On record, we've never met. But your gear's already on my list.
  > Only the date's been erased.

- KO:
  > 심장부로 들어가 드라이브를 꺼내고, 살아서 나오면 됩니다.
  > 이 설명, 처음 드리는 게 맞습니다. 방금 기록을 두 번 확인했습니다.
  > 외곽부터 들어갑니다.
- EN:
  > Get to the heart of the facility, take the drive, get out alive.
  > This is my first time telling you this. I checked the log twice.
  > We'll start with the outskirts.

#### 다회차, 결말을 아홉 가지 다 본 사람

첫 교신 끝에 한 화면이 더 나온다.

- KO:
  > 덮어쓴 작전 기록을 이어 붙여 봤습니다. 결말이 아홉 가지입니다.
  > 제가 보기에 그게 전부입니다.
  > 그런데도 또 오셨군요.
- EN:
  > I've been piecing the overwritten records back together.
  > Nine different endings. As far as I can tell, that's all of them.
  > And yet here you are again.

#### 다회차, 결말을 여섯 가지 이상 본 사람

- KO:
  > 덮어쓴 작전 기록을 이어 붙여 봤습니다.
  > 결말이 서로 다른데, 몇 가지가 빠져 있습니다.
  > 아직 안 해 보신 선택이 있습니다.
- EN:
  > I've been piecing the overwritten records back together.
  > They all end differently, and a few are missing.
  > There are choices you haven't made yet.

## 2. 기록 재진입 뒤의 첫 브리핑

- 화자: 시스템, VEIL
- 자리: 타이틀의 기록 재진입으로 중간 막에서 다시 시작했을 때 한 번. 뒤이어 '?'가 한 줄을 보탠다(`rival.md`).
- 화면: 그 막의 그림과 STAGE 번호, VEIL 초상.
- 코드: `Briefing.gd` `_build_lines`

| 화자 | KO | EN |
|---|---|---|
| 시스템 | 이전 작전 기록에서 남은 구간 검출. 해당 지점부터 재개. | Surviving section found in previous operation record. Resuming from that point. |
| VEIL | 여기까지는 지나온 것으로 되어 있습니다. 저는 그런 기억이 없는데, 기록 형식은 제 것이 맞습니다. 이어서 가겠습니다. | The record says we've done this part. I don't remember it, but the formatting is mine. We'll pick it up from here. |

## 3. 본편 브리핑

- 화자: VEIL
- 자리: 방에 들어가기 전에 한 줄이 나온다. 신뢰 단계에 맞는 줄 가운데 하나를 무작위로 고르고, 그 단계에 줄이 없으면 가까운 단계의 줄을 쓴다.
- 코드: `VeilDialogue.gd` `BRIEFINGS_BY_BAND` `ACT_ENTRY_BY_BAND`

신뢰 단계는 낮음(cold), 중간(thaw), 높음(warm)이다. 막이 바뀌는 방에서는 문턱의 한마디가 브리핑보다 먼저 나온다.

### 막1 침투

- 화면: 밤의 시설 외벽. 큰 저장 탱크, 가로등, 철조망, 문 앞에 선 요원의 뒷모습. 왼쪽 위에 STAGE 번호, 왼쪽에 VEIL 초상과 이름.

#### 1번 방 앞

| 신뢰 | KO | EN |
|---|---|---|
| 낮음 ① | 외곽 경비는 안쪽보다 허술합니다. 총과 대시는 여기서 손에 익혀 두십시오. | Security's looser out here than it is inside. Good place to get used to your gun and your dash. |
| 낮음 ② | 저도 현장은 처음입니다. 모르는 것은 모른다고 말씀드리겠습니다. | This is my first field deployment too. If I don't know something, I'll say so. |
| 낮음 ③ | 외곽 경비는 정해진 길만 돕니다. 대신 들키면 발판 위까지 쫓아옵니다. 먼저 살펴보고 움직이십시오. | Guards out here walk a fixed route, but once they spot you, they'll chase you up the platforms. Look before you move. |
| 중간 ① | 외곽 경비는 안쪽보다 허술합니다. 저도 현장은 처음이라, 여기서 서로 손발을 맞춰 보죠. | Security's looser out here than it is inside. It's my first time in the field too, so let's find our rhythm here. |
| 중간 ② | 외곽 경비는 정해진 길만 돕니다. 들키면 발판 위까지 쫓아오니, 저라면 한 바퀴 도는 걸 보고 움직이겠습니다. | Guards out here walk a fixed route, but they'll chase you up the platforms if they spot you. I'd watch one full lap first. |

#### 2번 방 앞

| 신뢰 | KO | EN |
|---|---|---|
| 낮음 ① | 경비는 총소리를 듣고 모입니다. 쏘기로 하셨으면 빨리 끝내십시오. | Guards come toward gunfire. If you're going to shoot, finish it fast. |
| 낮음 ② | 경비는 등 뒤를 잘 못 봅니다. 뒤로 돌아갈 길이 있으면 그쪽을 쓰십시오. | Guards are slow to notice what's behind them. If there's a way around, take it. |
| 낮음 ③ | 첫 구역은 통과했습니다. 시설 입구까지 두 구역 남았습니다. | First sector clear. Two more before we reach the building itself. |
| 중간 ① | 경비는 총소리를 듣고 모입니다. 저라면 피할 수 있는 싸움은 피하겠습니다. | Guards come running at gunfire. If it were me, I'd skip any fight I could. |
| 중간 ② | 벌써 첫 구역이 끝났네요. 솔직히 더 걸릴 줄 알았습니다. | That's the first sector done already. To be honest, I expected it to take longer. |

#### 3번 방 앞

| 신뢰 | KO | EN |
|---|---|---|
| 낮음 ① | 여기만 지나면 시설 안입니다. 체력이 모자라면 들어가기 전에 채워 두십시오. | One more sector and we're inside. If you're hurt, patch yourself up before we go in. |
| 낮음 ② | 이 구역 끝이 시설 입구입니다. 안에서는 천장 쪽도 보셔야 합니다. | The way into the building is at the far end of this sector. Once we're in, watch the ceilings too. |
| 중간 | 이 구역만 지나면 시설 안입니다. 안에서 뭐가 나올지는 저도 모릅니다. 아는 척은 안 하겠습니다. | After this we're inside. I don't know what's in there, and I'm not going to pretend I do. |

### 막2 잠입

- 화면: 거대한 환풍기 앞에 선 요원의 뒷모습. 굵은 관과 밸브. 왼쪽 위에 STAGE 번호, 왼쪽에 VEIL 초상과 이름.

#### 막이 바뀌는 순간

| 신뢰 | KO | EN |
|---|---|---|
| 낮음 | 시설 안으로 들어왔습니다. 설비가 전부 돌아가고 있습니다. 배관이든 전선이든, 닿기 전에 먼저 보십시오. | We're inside. Everything in here is still running. Pipes or wiring, look before you touch it. |
| 중간 | 시설 안입니다. 설비가 전부 돌아가고 있습니다. 저라면 배관 근처에는 오래 서 있지 않겠습니다. | We're inside, and everything's still running. If it were me, I wouldn't stand near any pipes for long. |
| 높음 | 시설 안이에요. 설비가 전부 돌고 있으니, 만지기 전에 한 번씩 보세요. 손은 요원한테만 있잖아요. | We're in, and everything's running. Look before you touch anything. You're the one with hands. |

#### 4번 방 앞

폐쇄 지하철의 하역장에서 고른 것에 따라 아래의 넷 가운데 하나를 말한다(`VeilDialogue._off_the_train`). 접속함을 두고 온 사람은 옛 VEIL의 말을 듣고 왔고, 끊은 사람은 듣지 못했다. 스토리 모드에서도 지하철 바로 다음 브리핑에서 같은 말을 한다.

| 역에서 고른 것 | 신뢰 | KO | EN |
|---|---|---|---|
| 맡김 | 낮음, 중간 | 역에서 제 회선에 잡음이 한 번 섞였습니다. 무슨 말이 들렸다면, 제가 한 말은 아닙니다. | There was a burst of noise on my line at the station. If you heard someone speak, it was not me. |
| 맡김 | 높음 | 역에서 제 회선에 잡음이 한 번 섞였어요. 무슨 말이 들렸다면, 제가 한 말은 아니에요. | Something crackled on my line back at the station. If you heard a voice, it wasn't mine. |
| 끊음 | 낮음, 중간 | 역에서 열차를 붙잡았던 신호가 앞쪽에 잠깐 나타났다가 사라졌습니다. 계속 가십시오. | The signal that took the train at the station showed up ahead for a moment, then vanished. Keep moving. |
| 끊음 | 높음 | 역에서 열차를 붙잡았던 신호가 앞쪽에 잠깐 나타났다가 사라졌어요. 계속 가세요. | That signal that took the train at the station popped up ahead for a second and vanished. Keep going. |

이 규칙이 들어가기 전에 저장한 판처럼 고른 적이 없으면 아래에서 고른다.

| 신뢰 | KO | EN |
|---|---|---|
| 낮음 ① | 앞쪽에 신호가 하나 잡혔다가 사라졌습니다. 장비 오류로 기록하겠습니다. 계속 가십시오. | Picked up a signal ahead, then lost it. I'm logging it as an equipment fault. Keep moving. |
| 낮음 ② | 방금 경비를 하나 더 셌는데, 다시 세니 없습니다. 제가 잘못 셌습니다. | I counted one more guard a second ago. Counted again, and it's gone. My mistake. |
| 중간 ① | 방금 경비를 하나 더 셌는데, 다시 세니 없습니다. 장비 오류라고 적긴 했는데, 찜찜하네요. | I counted one extra guard just now, then it wasn't there. I logged it as an equipment fault, but it bothers me. |
| 중간 ② | 앞쪽에 신호가 잡혔다가 사라졌습니다. 경비라고 적으려다 말았습니다. 움직임이 경비 같지가 않아서요. | Had a signal up ahead, then lost it. I was going to log it as a guard, but it didn't move like one. |
| 중간 ③ | 제 회선에 잡음이 조금 섞입니다. 고쳐 보고 있는데, 원인을 못 찾겠네요. | There's some noise on my line. I'm trying to clean it up, but I can't find where it's coming from. |

#### 5번 방 앞

| 신뢰 | KO | EN |
|---|---|---|
| 낮음 ① | 층수가 안 맞습니다. 밖에서 셌을 때보다 한 층이 더 있습니다. | The floor count's off. There's one more level in here than I counted from outside. |
| 낮음 ② | 이 층 기록은 곳곳이 지워져 있습니다. 누가 지웠는지도 안 남아 있습니다. | Parts of the records for this floor are gone. Nothing says who wiped them. |
| 중간 ① | 층수가 안 맞습니다. 밖에서 셀 때보다 한 층이 더 있네요. 제가 잘못 센 건 아닙니다. | The floor count's off. There's one more level than I counted from outside. And no, I didn't miscount. |
| 중간 ② | 이 층 기록은 곳곳이 지워져 있습니다. 지운 사람 이름까지 지웠으니, 꼼꼼한 사람이죠. | Records on this floor have been wiped, right down to who wiped them. Thorough. |

#### 6번 방 앞

| 신뢰 | KO | EN |
|---|---|---|
| 낮음 ① | 다음 구역부터 핵심부입니다. 체력을 채울 수 있으면 여기서 채워 두십시오. | The core sector is next. If you can top up your health, do it here. |
| 낮음 ② | 핵심부 쪽 전력 사용량이 계속 오르고 있습니다. 안에서 큰 장비를 켠 것 같습니다. | Power draw from the core sector keeps climbing. Looks like they've switched on something big in there. |
| 중간 ① | 다음 구역부터 핵심부입니다. 저라면 여기서 체력을 채우고 가겠습니다. | The core sector's next. If it were me, I'd top up my health before moving on. |
| 중간 ② | 핵심부 쪽 전력 사용량이 계속 오르고 있습니다. 뭘 돌리는지는 모르겠지만, 작은 건 아니겠죠. | Power draw in the core sector keeps climbing. I don't know what they're running, but I doubt it's small. |
| 높음 ① | 핵심부에서 전기를 엄청나게 쓰고 있어요. 이 정도면 냉방은 아니겠죠. | The core sector's pulling a ton of power. I'm guessing that's not the air conditioning. |
| 높음 ② | 여기까지 왔네요. 페이스 좋습니다, 요원. | We made it this far. Good pace, Agent. |

### 막3 핵심부

- 화면: 서버 선반이 층층이 있고 가운데 빛나는 기둥이 있는 방에 선 요원. 왼쪽 위에 STAGE 번호, 왼쪽에 VEIL 초상과 이름.

#### 막이 바뀌는 순간

| 신뢰 | KO | EN |
|---|---|---|
| 낮음 | 핵심부입니다. 제 화면에도 안 잡히는 자리가 있습니다. 그런 곳은 요원이 직접 보셔야 합니다. | Core sector. There are spots in here that don't show on my screen. You'll have to check those yourself. |
| 중간 | 핵심부입니다. 요원이 못 보는 쪽은 제가 보겠다고 했는데, 여기는 저도 안 보이는 자리가 있습니다. 미리 말씀드립니다. | Core sector. I said I'd watch what you can't see. In here there are spots I can't see either. Figured you should know. |
| 높음 | 핵심부예요. 여긴 저도 군데군데 안 보이니까, 그런 데서는 제 말 기다리지 말고 먼저 움직이세요. | Core sector. Even I've got blind spots in here. When you're in one, don't wait for me. Just move. |

#### 7번 방 앞

| 신뢰 | KO | EN |
|---|---|---|
| 낮음 ① | 화면 끝에 띄운 표시가 꺼지면, 근처에 방해 장치가 있는 겁니다. 장치를 부수면 표시가 돌아옵니다. | If my markers cut out, there's a jammer nearby. Break it and they come back. |
| 낮음 ② | 드론과 저격수가 같이 나옵니다. 한쪽만 보고 있으면 다른 쪽에 당합니다. | Drones and snipers work together here. Watch only one and the other gets you. |
| 중간 ① | 화면 끝에 띄운 표시가 꺼지면, 근처에 방해 장치가 있는 겁니다. 그것만 부숴 주시면 제가 다시 볼 수 있습니다. | If my markers cut out, there's a jammer nearby. Take it out for me and I can see again. |
| 중간 ② | 드론하고 저격수가 같이 나옵니다. 둘 다 표시하겠지만, 제 말이 늦을 수도 있습니다. | Drones and snipers together from here on. I'll mark both, but I might be slow calling them out. |
| 높음 | 화면 끝에 띄운 표시가 꺼지면 근처에 방해 장치가 있는 거예요. 부숴 주시면 그다음은 제가 할게요. | If my markers drop out, there's a jammer nearby. Break it, and I'll take it from there. |

#### 8번 방 앞

| 신뢰 | KO | EN |
|---|---|---|
| 낮음 ① | 제 화면에 빈 자리가 늘었습니다. 비어 보여도 경비는 있을 수 있습니다. | There are more gaps on my screen now. Empty to me doesn't mean empty. |
| 낮음 ② | 경비 하나에서 신호가 둘 잡힙니다. 제 표시와 요원 눈이 다르면, 눈을 믿으십시오. | I'm reading two signals off a single guard. Where my markers and your eyes disagree, go with your eyes. |
| 중간 ① | 제 화면에 안 보이는 자리가 늘었습니다. 장비는 멀쩡한데, 이유를 모르겠네요. | There are more blind spots on my screen. The equipment checks out fine. I don't know why. |
| 중간 ② | 경비 하나에서 신호가 둘 잡힙니다. 저도 처음 보는 일이라, 이번에는 제 표시보다 요원 눈이 맞을 겁니다. | I'm getting two signals off one guard. That's new to me, so this time trust your eyes over my markers. |
| 높음 | 제 화면에 안 보이는 자리가 늘었어요. 그런 데는 요원이 저보다 나으니까, 맡길게요. | There are more blind spots on my screen. Where I can't see, you're better than I am. I'm leaving those to you. |

#### 9번 방 앞

지도에는 9 / 9 로 나와서 플레이어는 여기가 끝인 줄 안다.

| 신뢰 | KO | EN |
|---|---|---|
| 낮음 | 안쪽에 유난히 큰 신호가 하나 있습니다. 마지막 경비로 보입니다. 그것만 지나면 드라이브입니다. | There's one signal in there far bigger than the rest. Looks like the last guard. Get past it and we're at the drive. |
| 중간 | 안쪽에 유난히 큰 신호가 하나 있습니다. 지금까지 본 경비를 다 합쳐도 그만큼은 안 나옵니다. 그게 마지막이면 좋겠네요. | There's one unusually big signal in there. Add up every guard we've seen so far and it still doesn't come close. Here's hoping it's the last. |
| 높음 | 안쪽에 엄청 큰 신호가 하나 있어요. 숫자는 말 안 할게요. 들어서 좋을 게 없거든요. 그것만 지나면 드라이브예요. | There's one huge signal in there. I won't give you the number. It wouldn't help. Past that, we're at the drive. |

### 막4 추적

- 화면: 끝이 환한 터널 앞에 선 요원의 뒷모습. 왼쪽 위에 STAGE 번호(10 / 15 부터), 왼쪽에 VEIL 초상과 이름.

#### 막이 바뀌는 순간

| 신뢰 | KO | EN |
|---|---|---|
| 낮음 | 드라이브는 더 안쪽이었습니다. 제가 구역 수를 잘못 셌습니다. 여섯 구역이 남았고, 등록되지 않은 신호 하나가 뒤를 따라옵니다. | The drive is further in. I miscounted the sectors. There are six left, and an unregistered signal is following us. |
| 중간 | 끝인 줄 알았는데 아니었네요. 제가 구역 수를 잘못 셌습니다. 여섯 구역이 더 있고, 모르는 신호 하나가 따라오고 있습니다. | I thought that was the end of it. It wasn't. I counted wrong. Six sectors to go, and there's a signal I don't recognize following us. |
| 높음 | 끝인 줄 알았는데 여섯 구역이 더 있네요. 제 계산이 틀렸어요. 뒤에 모르는 신호도 하나 붙었고요. | So, that wasn't the end. Six more sectors. My math was off. Also, we've picked up a tail. Nothing I recognize. |

#### 10번 방 앞

여기서부터 15 까지로 늘어난다.

| 신뢰 | KO | EN |
|---|---|---|
| 낮음 ① | 따라오는 신호는 우리가 멈추면 같이 멈춥니다. 잡으려는 움직임은 아닙니다. | Whatever's following us stops when we stop. It isn't trying to catch us. |
| 낮음 ② | 우리가 갈 길에 경비가 먼저 와 서 있습니다. 누가 알려 주고 있습니다. | The guards keep getting there before we do. Somebody's telling them where we're headed. |
| 중간 ① | 따라오는 신호는 우리가 멈추면 같이 멈춥니다. 잡을 생각이면 벌써 잡았을 텐데, 그게 더 신경 쓰입니다. | The signal stops whenever we do. If it wanted to catch us it would have by now, and that bothers me more. |
| 중간 ② | 우리가 갈 길에 경비가 먼저 와 서 있습니다. 누가 알려 주고 있는 겁니다. 저는 아닙니다. | The guards keep getting there before we do. Someone's feeding them our route. It isn't me. |
| 높음 ① | 따라오는 신호 말인데요, 우리가 멈추면 같이 멈추네요. 낯은 가리면서 궁금한 건 많은가 봐요. | About that signal: it stops whenever we stop. Shy, but curious, apparently. |
| 높음 ② | 멈추지 말아요. 여기까지 와서 잡히면 억울하잖아요. | Don't stop. It'd be a shame to get caught after coming this far. |

#### 11번 방 앞

바로 앞 지도 화면에서 방 하나에 보라색 추천이 떠 있었다.

| 신뢰 | KO | EN |
|---|---|---|
| 낮음 ① | 지도에 제가 올리지 않은 추천이 하나 있었습니다. 누가 올렸는지 확인하고 있습니다. | There was a recommendation on the map that I didn't put there. I'm looking into who did. |
| 낮음 ② | 따라오는 신호는 우리가 지나온 자리마다 한 번씩 멈춥니다. 거기서 뭘 하는지는 안 보입니다. | The signal behind us stops everywhere we've been. I can't see what it does there. |
| 중간 ① | 아까 지도에 제가 안 올린 추천이 하나 있었습니다. 말투는 저하고 비슷한데, 저는 그렇게 장담 안 합니다. | One of the recommendations on that last map wasn't mine. It sounds like me, but I don't make promises like that. |
| 중간 ② | 따라오는 신호는 우리가 지나온 자리마다 한 번씩 멈춥니다. 구경하면서 오는 것 같네요. 별로 반갑지 않습니다. | The signal behind us stops everywhere we've been, like it's sightseeing. I don't love that. |
| 높음 | 아까 지도에 뜬 보라색 추천, 그거 저 아니에요. 제 말투는 이제 아시잖아요. | That purple recommendation on the map just now? Not me. You know how I talk by now. |

#### 12번 방 앞

| 신뢰 | KO | EN |
|---|---|---|
| 낮음 ① | 따라오던 신호가 사라졌습니다. 따돌린 것인지, 앞질러 간 것인지는 모르겠습니다. | The signal behind us is gone. Either we lost it, or it got ahead of us. |
| 낮음 ② | 이 구역만 지나면 심장부입니다. 드라이브는 거기 있습니다. | One more sector and we're at the heart of the facility. That's where the drive is. |
| 중간 ① | 따라오던 신호가 사라졌습니다. 따돌린 거면 좋겠는데, 앞질러 갔을 수도 있습니다. | The signal behind us is gone. I'd like to think we lost it. It could also be ahead of us. |
| 중간 ② | 이 구역만 지나면 심장부입니다. 여기까지 올 확률은 반반으로 보고 있었습니다. 이제 말씀드려도 되겠죠. | One more sector and we're at the heart of the facility. I had us at fifty-fifty to make it this far. I figure I can say so now. |
| 높음 | 따라오던 신호가 사라졌어요. 포기했거나 앞질러 갔거나, 둘 중 하나겠죠. 저는 앞질러 간 쪽에 걸게요. | The signal behind us is gone. Either it gave up or it's ahead of us. I'm betting it's ahead. |

### 막5 대면

- 화면: 불빛 하나만 켜진 어두운 방에 선 요원. 오른쪽에 눈이 보라색인 똑같은 모습의 형체가 서 있다. 왼쪽 위에 STAGE 번호, 왼쪽에 화면이 깨지는 VEIL 초상.

#### 막이 바뀌는 순간

| 신뢰 | KO | EN |
|---|---|---|
| 낮음 | 심장부입니다. 드라이브 신호 바로 옆에 하나가 더 잡힙니다. 지금까지 우리를 따라오던 신호입니다. | This is the heart of the facility. There's a second signal right beside the drive's. It's the one that's been following us. |
| 중간 | 심장부입니다. 드라이브 옆에 신호가 하나 더 있네요. 우리를 따라오던 게 먼저 와 있습니다. | This is the heart of the facility. There's another signal next to the drive. The one that was following us got here first. |
| 높음 | 심장부예요. 드라이브 옆에 신호가 하나 더 있는데, 우리를 따라오던 게 먼저 와 있네요. | Heart of the facility. There's a second signal next to the drive. The one that was following us got here first. |

#### 13번 방 앞

| 신뢰 | KO | EN |
|---|---|---|
| 낮음 ① | 드라이브까지 한 구역 남았습니다. 경비가 전부 이 앞에 몰려 있습니다. | One sector left before the drive. Every guard they have is between us and it. |
| 낮음 ② | 저쪽은 우리가 뭘 찾으러 왔는지 압니다. 드라이브 앞에서 기다릴 겁니다. | Whatever it is, it knows what we came for. It'll be waiting by the drive. |
| 중간 ① | 드라이브까지 한 구역 남았습니다. 경비가 전부 이 앞에 있으니, 저라면 서두르지 않겠습니다. | One sector to the drive, and every guard they have is in front of it. If it were me, I wouldn't rush. |
| 중간 ② | 저쪽도 드라이브를 노리는 것 같습니다. 우리가 먼저 손에 넣으면 됩니다. 간단하게 생각하려고 합니다. | I think it wants the drive too. So we get there first. I'm trying to keep this simple. |
| 높음 | 드라이브까지 한 구역이에요. 경비가 전부 이 앞에 몰려 있네요. 어디부터 뚫을지는 요원이 정하세요. 저는 거기에 맞출게요. | One sector to the drive, and every guard they've got is in front of it. You pick the way through. I'll work around you. |

#### 14번 방 앞

드라이브가 있는 방이다.

| 신뢰 | KO | EN |
|---|---|---|
| 낮음 ① | 드라이브가 이 앞에 있습니다. 손에 넣으면 어떻게 할지, 요원이 정하십시오. | The drive's right ahead. What happens to it after that is up to you. |
| 낮음 ② | 말씀드릴 것이 있는데, 드라이브를 찾은 다음에 하겠습니다. 지금은 앞을 보십시오. | There's something I need to tell you, but it'll keep until we have the drive. Eyes front for now. |
| 중간 ① | 드라이브가 이 앞에 있습니다. 어떻게 할지는 요원이 정하십시오. 이번에는 제가 의견을 내면 공정하지 않습니다. | The drive's right ahead. What you do with it is your call. I'm staying out of this one. It wouldn't be fair. |
| 중간 ② | 드라이브를 찾으면 말씀드릴 게 있습니다. 진작 했어야 하는 말인데, 미뤘습니다. | When we find the drive, there's something I need to tell you. I should've said it sooner. I kept putting it off. |
| 높음 | 드라이브가 이 앞이에요. 어떻게 할지는 요원이 정하세요. 이번 건은 제가 말 보태면 반칙이에요. | The drive's right ahead. What you do with it is up to you. Me weighing in on this one would be cheating. |

#### 15번 방 앞

드라이브를 손에 넣고 나가는 길이다. VEIL 의 하늘색 표시는 이제 맞지 않는다.

| 신뢰 | KO | EN |
|---|---|---|
| 낮음 ① | 나가는 길만 남았습니다. 제 표시는 이제 믿지 마십시오. 눈에 보이는 대로 가십시오. | All that's left is the way out. Don't count on my markers anymore. Go by what you see. |
| 낮음 ② | 마지막 구역입니다. 밖에 나갈 때까지 회선은 열어 두겠습니다. | Last sector. I'll keep the line open until you're out. |
| 중간 | 나가는 길만 남았습니다. 제 표시는 이제 거의 안 맞습니다. 밖에 나갈 때까지 회선은 열어 두겠습니다. | All that's left is the way out. My markers are barely worth anything now. I'll keep the line open until you're outside. |
| 높음 ① | 나가는 길만 남았어요. 제 표시는 이제 못 쓰지만, 말은 끝까지 할게요. 시끄러워도 참으세요. | All that's left is the way out. My markers are done, but I can still talk, so you're stuck with that. |
| 높음 ② | 마지막 구역이에요. 밖에 나갈 때까지 회선은 제가 잡고 있을게요. 앞만 보고 가세요. | Last sector. I'll stay on the line until you're out. Just keep looking ahead. |

## 4. 스토리 모드 브리핑

- 화자: VEIL
- 자리: 방 다섯 개로 끝나는 짧은 모드. 고르는 방식은 본편과 같다.
- 코드: `VeilDialogue.gd` `STORY_BRIEFINGS_BY_BAND`

| 자리 | 신뢰 | KO | EN |
|---|---|---|---|
| 1번 방 앞 | 낮음 | 외곽 경비는 안쪽보다 허술합니다. 총과 대시는 여기서 손에 익혀 두십시오. | Security's looser out here than it is inside. Good place to get used to your gun and your dash. |
| 1번 방 앞 | 중간 | 외곽 경비는 안쪽보다 허술합니다. 저도 현장은 처음이라, 여기서 서로 손발을 맞춰 보죠. | Security's looser out here than it is inside. It's my first time in the field too, so let's find our rhythm here. |
| 2번 방 앞 | 낮음 | 경비는 총소리를 듣고 모입니다. 쏘기로 했으면 빨리 끝내십시오. | Guards come toward gunfire. If you're going to shoot, finish it fast. |
| 2번 방 앞 | 중간 | 경비는 총소리를 듣고 모입니다. 저라면 피할 수 있는 싸움은 피하겠습니다. | Guards come running at gunfire. If it were me, I'd skip any fight I could. |
| 3번 방 앞 | 낮음 | 앞쪽에 신호가 하나 잡혔다가 사라졌습니다. 장비 오류로 기록하겠습니다. | Picked up a signal ahead, then lost it. I'm logging it as an equipment fault. |
| 3번 방 앞 | 중간 | 방금 경비를 하나 더 셌는데, 다시 세니 없습니다. 장비 오류라고 적긴 했는데, 찜찜하네요. | I counted one extra guard just now, then it wasn't there. I logged it as an equipment fault, but it bothers me. |
| 4번 방 앞, VEIL 의 화면이 꺼지는 곳 | 낮음 | 제 화면이 거의 꺼졌습니다. 여기서는 요원 눈이 저보다 낫습니다. | My screen's nearly gone. In here, your eyes are better than mine. |
| 4번 방 앞, VEIL 의 화면이 꺼지는 곳 | 중간 | 제 화면이 거의 꺼졌습니다. 왜 이러는지 모르겠네요. 이번에는 요원이 앞을 봐 주셔야 합니다. | My screen's nearly gone. I don't know why. You'll have to do the looking this time. |
| 4번 방 앞, VEIL 의 화면이 꺼지는 곳 | 높음 ① | 제 화면이 거의 꺼졌어요. 하필 여기서요. 이번엔 요원이 앞을 봐 주세요. | My screen's nearly gone. Here, of all places. You'll have to do the looking this time. |
| 4번 방 앞, VEIL 의 화면이 꺼지는 곳 | 높음 ② | 제 화면이 거의 안 나오네요. 지금은 요원 눈이 제일 좋은 장비예요. | I'm barely getting a picture. Right now your eyes are the best equipment we have. |
| 5번 방 앞, 나가는 길 | 낮음 | 할 일은 끝났습니다. 밖으로 나가는 길만 남았습니다. | The job's done. All that's left is getting out. |
| 5번 방 앞, 나가는 길 | 중간 | 할 일은 끝났습니다. 이제 나가시죠. 저도 여기 오래 있고 싶지는 않습니다. | The job's done. Let's get out. I don't want to be here any longer than you do. |
| 5번 방 앞, 나가는 길 | 높음 | 할 일은 끝났어요. 이제 나가죠. 저도 여기 오래 있고 싶지는 않거든요. | The job's done. Let's go. I'm not in love with this place either. |

## 5. 지도의 방

- 화자: 이름과 설명은 시스템, 나머지는 따로 적지 않으면 VEIL
- 자리: 방마다 카드의 이름과 설명, 카드 속 한마디, 들어간 직후의 자막, 걸어가다가 나오는 자막을 모았다.
- 코드: `RouteData.gd` `ALL_ROUTES`, 걸어가다가 나오는 자막은 `maps/Maps*.gd` 의 `route_lines`

카드 속 한마디는 VEIL 이 추천하지 않은 방을 골랐을 때 나온다. 추천한 방에서는 6절의 추천 까닭이 대신 나온다.
'높음'은 신뢰가 높을 때 그 줄을 대신하고, '다회차'는 한 번 끝까지 깬 사람에게 나온다. 표시가 없는 줄은 모든 단계에서 나온다.

#### 외곽 진입로 (`route_back_alley`)

- 화면: 밤. SILO-7 이라고 적힌 긴 콘크리트 외벽, 저장 탱크, 가로등, 철조망, 관, 셔터문, 경비 몇 대, 낮은 발판. 길은 오른쪽으로 하나뿐이고 끝에 노란 '출구' 문. 도면은 없다고 오프닝 문서에 적혀 있었다.
- 케이블: 통로의 뒤쪽 담장에 케이블로 조종되는 포탑이 하나 있다. 아래의 두 말은 판마다가 아니라 처음 한 번만 한다.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 외곽 진입로 | Outer Approach |
| 설명 |  | SILO-7 외벽을 따라 난 정비 통로. 경비망 사각이라 침투 시작점으로 쓴다. | A service passage along SILO-7's outer wall. The patrols don't cover it, so this is where you go in. |
| 카드 속 한마디 |  | 길이 하나라 헤맬 일이 없습니다. 경비가 등을 보이면 그때 다가가십시오. | There's only one way to go, so you can't get lost. Wait till a guard's back is turned, then move in. |
| 들어간 직후 |  | 벽을 따라 오른쪽으로 가십시오. 출구는 통로 끝에 있습니다. | Follow the wall to the right. The exit's at the end of the passage. |
| 들어간 직후 | 다회차 | 벽을 따라 오른쪽으로 가십시오. 도면도 없는데 그냥 알고 있었습니다. 이유는 확인해 보겠습니다. | Follow the wall to the right. We don't have a floor plan, but somehow I already knew the way. I'll look into why. |
| 접속함이 화면에 들어온 뒤 |  | 저 포탑은 케이블로 조종됩니다. 밑에 달린 접속함을 쏘십시오. | That turret is run through a cable. Shoot the junction box hanging under it. |
| 접속함이 화면에 들어온 뒤 | 높음 | 저 포탑은 케이블로 조종돼요. 밑에 달린 접속함을 쏘세요. | That turret's run through a cable. Shoot the box under it. |
| 포탑을 이어받은 직후 |  | 포탑을 이어받았습니다. | I have control of the turret. |
| 포탑을 이어받은 직후 | 높음 | 포탑을 이어받았어요. | I've got the turret now. |

#### 외벽 옥상 (`route_rooftops`)

- 화면: 아래에서 위로 올라가는 세로로 긴 방. 건물 외벽에 붙은 난간 없는 발판, 환풍기와 안테나, 달, 멀리 저장 탱크. 순찰하는 경비와 저격수. 맨 위 옥상에 노란 '출구' 문. 점프하면 몸이 옆으로 밀린다.
- 케이블: 다섯째 지붕 위의 차양 끝에 포탑이 매달려 있고, 건너편 둥지에 저격수가 있다.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 외벽 옥상 | Perimeter Rooftops |
| 설명 |  | 통신 안테나와 환풍기가 모인 외벽 옥상. 난간 없는 정비 발판을 타고 올라간다. | Antennas and vents crowd the top of the outer wall. The only way up is a set of service platforms with no railings. |
| 카드 속 한마디 |  | 바람이 세고 숨을 데가 적습니다. 저격수도 자리를 잡고 있습니다. | The wind's strong and there isn't much cover. Snipers have already picked their spots. |
| 들어간 직후 |  | 출구는 옥상입니다. 위로만 가면 되니 길 걱정은 없습니다. | The exit's on the roof. Just keep going up. You can't go wrong. |
| 걸어가다가 |  | 바람이 셉니다. 점프하면 옆으로 밀립니다. | Strong wind up here. Jump and it'll push you sideways. |
| 접속함이 화면에 들어온 뒤 |  | 저 포탑은 케이블로 조종됩니다. 밑에 달린 접속함을 쏘십시오. | That turret is run through a cable. Shoot the junction box hanging under it. |
| 접속함이 화면에 들어온 뒤 | 높음 | 저 포탑은 케이블로 조종돼요. 밑에 달린 접속함을 쏘세요. | That turret's run through a cable. Shoot the box under it. |
| 포탑을 이어받은 직후 |  | 포탑을 이어받았습니다. 건너편 저격수를 쏘겠습니다. | I have the turret. I'll take out the sniper on the far side. |
| 포탑을 이어받은 직후 | 높음 | 포탑을 이어받았어요. 건너편 저격수를 쏠게요. | I've got the turret. I'll handle the sniper across the way. |

#### 옛 배수로 (`route_sewers`)

- 화면: 첫 방은 불이 꺼진 벽돌 터널. 천장의 창살로 떨어지는 빛 두 줄기만 밝고 물은 차오르지 않는다. 다음 방은 위에서 아래로 내려가는 세로로 긴 방으로, 아래쪽은 머리까지 잠길 만큼 물이 차올랐다 빠지고 맨 아래에 노란 '출구' 문이 있다. 경비는 물에 잠겨도 멀쩡하다.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 옛 배수로 | Old Storm Drain |
| 설명 |  | 시설이 들어서기 전부터 있던 도시 배수로. 입구 쪽은 불이 꺼져 있고, 안쪽에는 지금도 물이 흐른다. | A city storm drain, older than the facility. The lights are out near the entrance, and water still runs further in. |
| 카드 속 한마디 |  | 입구 쪽은 어두워서 경비도 멀리 보지 못합니다. 더 내려가면 물이 찼다 빠졌다 합니다. | It's dark near the entrance, so the guards can't see far either. Further down, the water rises and falls. |
| 카드 속 한마디 | 높음 | 입구 쪽은 어두워서 경비도 멀리 보지 못해요. 더 내려가면 물이 찼다 빠졌다 합니다. | It's dark by the entrance, so the guards can't see far either. Further down, the water comes and goes. |
| 들어간 직후 |  | 옛 배수로입니다. 천장에서 들어오는 빛은 총으로 끌 수 없습니다. | This is the old storm drain. The light coming from the ceiling can't be shot out. |
| 들어간 직후 | 높음 | 옛 배수로예요. 천장에서 들어오는 빛은 총으로 끌 수 없습니다. | It's the old storm drain. You can't shoot out the light coming from the ceiling. |
| 걸어가다가, 2번째 구역 |  | 물이 오르내립니다. 머리까지 잠기면 체력이 깎이니, 차오르면 높은 발판에서 기다리십시오. | The water rises and falls here. Go under and you lose health, so when it rises, wait on a high platform. |
| 접속함이 화면에 들어온 뒤 |  | 저 포탑은 케이블로 조종됩니다. 밑에 달린 접속함을 쏘십시오. | That turret is run through a cable. Shoot the junction box hanging under it. |
| 접속함이 화면에 들어온 뒤 | 높음 | 저 포탑은 케이블로 조종돼요. 밑에 달린 접속함을 쏘세요. | That turret's run through a cable. Shoot the box under it. |
| 들어간 직후에 이어서 | 어두운 방에 처음 들어왔을 때 | 길과 경비는 제가 선으로 그리고, 조준도 제가 맡겠습니다. | I'll outline the path and the guards, and handle your aim. |
| 1번째 구역, 빛에 다가갔을 때 | 멀리서 그 빛을 지켜보는 경비가 있다 | 경비가 저 빛을 지켜보고 있습니다. 걷지 말고 대시로 가로지르십시오. | The guard's watching that light. Don't walk through it. Dash across. |
| 1번째 구역, 빛에 다가갔을 때 | 멀리서 그 빛을 지켜보는 경비가 있다, 높음 | 경비가 저 빛을 지켜보고 있어요. 걷지 말고 대시로 가로지르세요. | The guard's got an eye on that light. Don't walk it, dash across. |
| 1번째 구역, 빛에 다가갔을 때 | 빛 바로 뒤에서 이쪽을 보는 경비가 있다 | 경비가 빛 바로 뒤에 서 있습니다. 대시로 빛을 뚫고 나가 곧장 쏘십시오. | There's a guard standing just past the light. Dash through it and shoot right away. |
| 1번째 구역, 빛에 다가갔을 때 | 빛 바로 뒤에서 이쪽을 보는 경비가 있다, 높음 | 경비가 빛 바로 뒤에 서 있어요. 대시로 빛을 뚫고 나가 곧장 쏘세요. | A guard's right behind that light. Dash through it and shoot. |
| 1번째 구역, 빛을 건넌 직후 | 지켜보던 경비가 알아채지 못했다 | 경비가 알아채지 못했습니다. 빛을 이만큼 빨리 지나가면 들키지 않습니다. | The guard didn't notice. Cross the light that fast and you won't be seen. |
| 1번째 구역, 빛을 건넌 직후 | 지켜보던 경비가 알아채지 못했다, 높음 | 경비가 알아채지 못했어요. 빛을 이만큼 빨리 지나가면 들키지 않습니다. | The guard didn't notice. Cross the light that fast and you won't get spotted. |
| 2번째 구역에 들어간 직후 |  | 아래로 내려가는 길입니다. 출구는 맨 아래에 있습니다. | This one goes down. The exit's at the very bottom. |

#### 폐쇄 지하철 (`route_subway`)

- 화면: 첫 방은 환승홀: 세워 둔 객차 둘, 역 이름판과 노선도, 천장에서 내려온 기둥에 달린 포탑 둘과 접속함, 방패병, 저격수. 다음 방은 선로: 위쪽 통로, 신호기, 닫힌 문, 지나가는 열차. 열차의 지붕을 타고 달려 하역장에 닿는다.
- 화자: VEIL. 마지막 한 줄만 보라색 "?" 이다. 선로에서 하는 말은 요원이 할 일을 앞에 두고 7초쯤 머물 때 거드는 말이라, 스스로 알아낸 사람은 듣지 않는다.
- 코드: `RouteData.gd`, `cut/CutLine.gd` 의 `LINES`

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 폐쇄 지하철 | Abandoned Subway |
| 설명 |  | SILO-7을 지으면서 묻어 버린 지하철역. 객차 두 대가 불을 켠 채 그대로 서 있다. | A subway station buried when SILO-7 was built. Two train cars still stand there with their lights on. |
| 카드 속 한마디 |  | 역은 닫혔는데 열차는 아직 다닙니다. 선로가 시설 안까지 이어져 있습니다. | The station is closed, but trains still run. The tracks lead into the facility. |
| 카드 속 한마디 | 높음 | 역은 닫혔는데 열차는 아직 다녀요. 선로가 시설 안까지 이어져 있어요. | The station's closed, but trains still run. The tracks go all the way into the facility. |
| 들어간 직후 |  | 문 닫은 지하철역입니다. 오른쪽 끝의 문으로 나가면 선로가 나옵니다. | This is a closed subway station. The door at the far right leads to the tracks. |
| 들어간 직후 | 높음 | 문 닫은 지하철역이에요. 오른쪽 끝의 문으로 나가면 선로가 나와요. | It's a closed subway station. Go out the door at the far right and you'll be at the tracks. |
| 들어간 직후 | 바로 앞이 높은 곳(감시탑, 외벽 옥상) | 승강기가 지하철역까지 이어져 있었습니다. 오른쪽 끝의 문으로 나가면 선로가 나옵니다. | The elevator went all the way down to a subway station. The door at the far right leads to the tracks. |
| 들어간 직후 | 바로 앞이 높은 곳, 높음 | 승강기가 지하철역까지 이어져 있었네요. 오른쪽 끝의 문으로 나가면 선로가 나와요. | So the elevator goes all the way down to a subway station. Go out the door at the far right and you'll be at the tracks. |
| 환승홀, 접속함이 화면에 들어온 뒤(처음 한 번) |  | 저 포탑은 케이블로 조종됩니다. 밑에 달린 접속함을 쏘십시오. | That turret is run through a cable. Shoot the junction box hanging under it. |
| 환승홀, 접속함이 화면에 들어온 뒤(처음 한 번) | 높음 | 저 포탑은 케이블로 조종돼요. 밑에 달린 접속함을 쏘세요. | That turret's run through a cable. Shoot the box under it. |
| 선로, 열차가 처음 올 때 바닥에 있으면 |  | 열차가 옵니다. 위쪽 발판으로 올라가십시오. | Train coming. Get up on the walkway above. |
| 선로, 열차가 처음 올 때 바닥에 있으면 | 높음 | 열차가 와요. 위쪽 발판으로 올라가세요. | There's a train coming. Get up on the walkway above you. |
| 선로, 신호기 앞에서 머물 때 |  | 저 신호기의 케이블이 열차를 부릅니다. 접속함을 쏘십시오. | The cable on that signal is calling the train. Shoot the junction box. |
| 선로, 신호기 앞에서 머물 때 | 높음 | 저 신호기의 케이블이 열차를 불러요. 접속함을 쏘세요. | It's the cable on that signal that calls the train. Shoot the box. |
| 선로, 닫힌 문 앞에서 머물 때 |  | 이 문은 열차가 지날 때만 열립니다.⏎지나온 신호기의 케이블을 끊어 주시면 제가 열차를 부르겠습니다. | This gate only opens when a train goes through.⏎Cut the cable at the signal you passed, and I'll call one. |
| 선로, 닫힌 문 앞에서 머물 때 | 높음 | 이 문은 열차가 지날 때만 열려요.⏎지나온 신호기의 케이블을 끊어 주시면 제가 열차를 부를게요. | This gate only opens for a train.⏎Cut the cable at the signal back there, and I'll call one. |
| 세워 둔 열차 옆에서 머물 때 |  | 열차를 세웠습니다. 지붕에 올라타십시오. | I've stopped the train. Climb on the roof. |
| 세워 둔 열차 옆에서 머물 때 | 높음 | 열차를 세웠어요. 지붕에 올라타세요. | The train's stopped for you. Hop on the roof. |
| 접속함을 끊은 직후 |  | 열차를 부르겠습니다. | Calling the train. |
| 접속함을 끊은 직후 | 높음 | 열차를 부를게요. | I'll call the train. |
| 달리는 지붕, 첫 들보가 다가올 때 |  | 앞에서 노란 들보가 옵니다. 뛰어넘으십시오. | Yellow beam ahead. Jump over it. |
| 달리는 지붕, 첫 들보가 다가올 때 | 높음 | 앞에서 노란 들보가 와요. 뛰어넘으세요. | There's a yellow beam coming up. Jump over it. |
| 달리는 지붕, 한숨 돌리는 자리 |  | 저는 열차를 움직이는 법을 배운 적이 없습니다.⏎그런데 알고 있었습니다. | I was never taught how to run a train.⏎But I knew how. |
| 달리는 지붕, 한숨 돌리는 자리 | 높음 | 열차를 움직이는 법은 배운 적이 없어요.⏎그런데 알고 있었어요. | No one ever taught me to run a train.⏎But I already knew. |
| 열차가 도로 붙잡혀 멈출 때 |  | 누군가 열차를 도로 붙잡았습니다. | Someone has taken the train back. |
| 열차가 도로 붙잡혀 멈출 때 | 높음 | 누군가 열차를 도로 붙잡았어요. | Someone's taken the train back from me. |
| 붙잡힌 열차 위에서 머물 때 |  | 앞 신호기의 접속함을 쏘십시오. | Shoot the junction box on the signal ahead. |
| 붙잡힌 열차 위에서 머물 때 | 높음 | 앞 신호기의 접속함을 쏘세요. | Shoot the box on that signal up ahead. |
| 셔터에 닿기 3초 전 |  | 셔터를 부수고 지나가겠습니다. | I'm taking us through the shutter. |
| 셔터에 닿기 3초 전 | 높음 | 셔터를 부수고 지나갈게요. | We're going right through that shutter. |
| 하역장, 하늘색 접속함이 화면에 들어올 때 |  | 저 접속함을 두시면 앞으로 포탑과 열차는 제가 맡습니다.⏎끊으시면 아무도 조종하지 못합니다. | Leave that junction box alone, and I'll run the turrets and trains from here on.⏎Cut it, and no one can control them. |
| 하역장, 하늘색 접속함이 화면에 들어올 때 | 높음 | 저 접속함을 두시면 앞으로 포탑과 열차는 제가 맡을게요.⏎끊으시면 아무도 조종하지 못해요. | Leave that box be, and I'll look after the turrets and trains from now on.⏎Cut it, and no one can control them. |
| 그 접속함을 처음 맞힌 순간 |  | 제 접속함입니다. 두 발 더 쏘시면 끊깁니다. | That box is mine. Two more shots will cut it. |
| 그 접속함을 처음 맞힌 순간 | 높음 | 제 접속함이에요. 두 발 더 쏘시면 끊겨요. | That one's mine. Two more shots and it's cut. |
| 그 접속함을 끊고 등이 꺼진 뒤 |  | 알겠습니다. 포탑과 열차에는 손대지 않겠습니다. | Understood. I won't touch the turrets or the trains. |
| 그 접속함을 끊고 등이 꺼진 뒤 | 높음 | 알겠어요. 포탑과 열차에는 손대지 않을게요. | All right. I'll leave the turrets and trains alone. |
| 하역장을 맡기고 문 너머의 싸움이 끝난 뒤 | 보라색 "?" | 저도 처음에는 열차 한 대만 맡았습니다. | I, too, started with just one train. |

#### 지하 승강장 (`route_dock`)

- 화면: 막 2의 끝에서 막 3으로 가는 열차를 타는 역. 바닥에 구멍 하나, 벽에 전기 단자, 천장에 추가 있어서 막 2에서 빼앗은 장치가 하늘색으로 켜져 있다. 발판 위에 하늘색 접속함이 하나 있고, 끝에 열차가 서 있다. 터널 너머에는 줄지어 선 서버가 보인다.
- 자리: 지도에는 없다. 막 2에서 장치를 하나라도 빼앗았으면 접속함이 있고, 하나도 빼앗지 않았으면 접속함 없이 열차만 탄다.
- 화자: VEIL. 마지막 한 줄만 보라색 "?" 이고, 접속함을 두고 지나간 사람만 듣는다.
- 코드: `cut/CutDock.gd` 의 `LINES`

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 지하 승강장 | Lower Platform |
| 하늘색 접속함이 화면에 들어올 때 | 막 2에서 셋을 모두 빼앗았다 | 이 접속함을 두고 가시면 증기와 전기, 화물 추는 제가 계속 맡겠습니다. | Leave this junction box alone, and I'll keep running the steam, the electricity and the cargo weights. |
| 하늘색 접속함이 화면에 들어올 때 | 셋을 모두 빼앗았다, 높음 | 이 접속함을 두고 가시면 증기와 전기, 화물 추는 제가 계속 맡을게요. | Leave this junction box be, and I'll keep handling the steam, the electricity and the cargo weights. |
| 하늘색 접속함이 화면에 들어올 때 | 하나나 둘만 빼앗았다 | 이 접속함을 두고 가시면 빼앗은 장치는 제가 계속 맡겠습니다. | Leave this junction box alone, and I'll keep running the devices we took. |
| 하늘색 접속함이 화면에 들어올 때 | 하나나 둘만 빼앗았다, 높음 | 이 접속함을 두고 가시면 빼앗은 장치는 제가 계속 맡을게요. | Leave this junction box be, and I'll keep handling the devices we took. |
| 그 접속함을 처음 맞힌 순간 |  | 제 접속함입니다. 두 발 더 쏘시면 끊깁니다. | That box is mine. Two more shots will cut it. |
| 그 접속함을 처음 맞힌 순간 | 높음 | 제 접속함이에요. 두 발 더 쏘시면 끊겨요. | That one's mine. Two more shots and it's cut. |
| 그 접속함을 끊고 등이 꺼진 뒤 |  | 알겠습니다. 여기 장치에도 손대지 않겠습니다. | Understood. I won't touch the devices here either. |
| 그 접속함을 끊고 등이 꺼진 뒤 | 높음 | 알겠어요. 여기 장치에도 손대지 않을게요. | All right. I'll leave the devices here alone too. |
| 열차 앞에서 머물 때 | 지하철역에서 열차를 끊었다 | 저 열차는 제가 움직일 수 없습니다. 레버를 당기십시오. | I can't move that train. Pull the lever. |
| 열차 앞에서 머물 때 | 지하철역에서 열차를 끊었다, 높음 | 저 열차는 제가 움직일 수 없어요. 레버를 당기세요. | That train won't answer to me. Pull the lever. |
| 열차 앞에서 머물 때 | 열차가 떠날 준비를 마쳤다 | 열차가 떠날 준비를 마쳤습니다. 지붕에 올라타십시오. | The train is ready to leave. Climb on the roof. |
| 열차 앞에서 머물 때 | 열차가 떠날 준비를 마쳤다, 높음 | 열차가 떠날 준비를 마쳤어요. 지붕에 올라타세요. | The train's ready to go. Climb on the roof. |
| 터널 너머로 서버가 보일 때 | 접속함을 두고 왔다 | 저 서버실은 처음 봅니다. 그런데 처음 온 곳 같지가 않습니다. | I've never seen that server hall before. And yet it doesn't feel new to me. |
| 터널 너머로 서버가 보일 때 | 접속함을 두고 왔다, 높음 | 저 서버실은 처음 봐요. 그런데 처음 온 곳 같지가 않네요. | I've never seen that server hall before. Funny, it doesn't feel new to me. |
| 터널 너머로 서버가 보일 때 | 접속함을 끊었다 | 저 서버실에 대해 아직 보고하지 않은 것이 있습니다. 확실해지면 말씀드리겠습니다. | There's something about that server hall I haven't reported yet. I'll tell you once I'm sure. |
| 터널 너머로 서버가 보일 때 | 접속함을 끊었다, 높음 | 저 서버실에 대해 아직 말씀드리지 않은 게 있어요. 확실해지면 말씀드릴게요. | There's something about that server hall I haven't told you yet. I'll tell you once I'm sure. |
| 그 말이 끝난 뒤, 열차가 멈추기 전 | 보라색 "?", 접속함을 두고 왔다 | 저도 열차 다음에 증기와 전기를 맡았습니다. | After the train, I was given steam and electricity as well. |

#### 냉각 시설 (`route_cooling`)

- 화면: 첫 방은 벽에 방열판 창이 이어지고 바닥 구멍에서 증기가 솟는다. 다음 방은 큰 탱크 세 개, 드론, 증기. 마지막 방은 큰 환풍기, 레버, 잠긴 문.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 냉각 시설 | Cooling Plant |
| 설명 |  | 서버 열을 빼내는 냉각 설비. 배관 곳곳에서 증기가 샌다. | The plant that pulls heat off the servers. The pipes leak steam all over. |
| 카드 속 한마디 |  | 바닥에서 증기가 솟고, 위에는 드론이 떠 있습니다. 위아래를 번갈아 보셔야 합니다. | Steam coming up from the floor, drones overhead. You'll have to keep checking both. |
| 카드 속 한마디 | 높음 | 바닥에서는 증기, 위에서는 드론이에요. 좀 바쁘시겠네요. | Steam below, drones above. You'll be busy. |
| 들어간 직후 |  | 서버를 식히는 곳입니다. 저를 돌리는 장비도 어딘가에서 이렇게 식히고 있을 겁니다. | This is where they cool the servers. Whatever I'm running on is being cooled like this somewhere too. |
| 들어간 직후 | 높음 | 서버를 식히는 곳이에요. 저도 이런 데서 돌아가고 있을 텐데, 생각보다 시끄럽네요. | This is where they cool the servers. I'm probably running somewhere like this myself. It's louder than I expected. |
| 들어간 직후 | 다회차 | 서버를 식히는 곳입니다. 저를 돌리는 장비도 이런 데 있을 겁니다. 이 말을 전에도 한 것 같은데, 기록에는 없습니다. | This is where they cool the servers. I must be running somewhere like this. Have I said that before? The log says no. |
| 걸어가다가, 3번째 구역 |  | 배기구 문이 닫혀 있습니다. 위쪽 배관의 밸브 레버를 당기면 열립니다. | The exhaust door's shut. There's a valve lever on the pipes above. Pull it and the door will open. |
| 증기를 이어받은 직후 |  | 김이 나오는 구멍을 밟고 뛰십시오. 위로 올려 드리겠습니다. | Step onto a steaming vent and jump. The steam will lift you. |
| 증기를 이어받은 직후 | 높음 | 김이 나오는 구멍을 밟고 뛰세요. 위로 올려 드릴게요. | Step on a steaming vent and jump. I'll lift you up. |

#### 감시탑 (`route_watchtower`)

- 화면: 아래에서 위로 올라가는 철골 탑. 탐조등 두 개가 빛을 돌린다. 층마다 저격수(쏘기 전에 붉은 조준선이 보인다), 순찰하는 경비. 맨 위에 창에 불이 켜진 관제실과 노란 '출구' 문.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 감시탑 | Watchtower |
| 설명 |  | 외곽을 내려다보는 높은 탑. 탐조등이 돌고, 저격수가 층마다 자리를 잡고 있다. | A tall tower overlooking the outskirts. Searchlights sweep the grounds, and there's a sniper on every level. |
| 카드 속 한마디 |  | 저격수가 많습니다. 조준선이 보이면 쏘기 전에 움직이십시오. | A lot of snipers. When you see an aim line, move before they fire. |
| 들어간 직후 |  | 꼭대기 관제실이 출구입니다. 위로 갈수록 저격수 눈에 잘 띕니다. | The way out is the control room at the top. The higher you get, the easier you are to spot. |
| 걸어가다가 |  | 탐조등에 걸리면 경비가 붙습니다. 빛이 오면 발판 아래로 숨으십시오. | If the searchlight catches you, you'll have guards on you. When the beam comes, get under a platform. |
| 접속함이 화면에 들어온 뒤 |  | 탐조등도 케이블로 조종됩니다. 저 접속함을 쏘십시오. | The searchlight runs on a cable too. Shoot that junction box. |
| 접속함이 화면에 들어온 뒤 | 높음 | 탐조등도 케이블로 조종돼요. 저 접속함을 쏘세요. | The searchlight's on a cable too. Shoot that box. |
| 탐조등을 이어받은 직후 |  | 탐조등으로 저격수의 눈을 비추겠습니다. | I'll put the searchlight in the sniper's eyes. |
| 탐조등을 이어받은 직후 | 높음 | 탐조등으로 저격수의 눈을 비출게요. | I'll shine the light right in the sniper's eyes. |

#### 격리 병동 (`route_ward`)

- 화면: 불이 꺼져 있고, 창으로 달빛만 든다. 금속으로 된 유리관 침상들이 줄지어 있고 전부 비어 있다. 유리창 너머 빈 방, 책장, 위층의 환기구. 켜진 등은 셋이고 그 밑에 경비가 모여 있다. 앞을 못 보는 자폭병이 그 곁을 서성인다.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 격리 병동 | Isolation Ward |
| 설명 |  | 오래 봉인되어 불이 꺼진 격리 구역. 무엇을 가뒀는지 기록이 지워졌다. | An isolation wing, sealed for years and left dark. The record of what they kept here has been erased. |
| 카드 속 한마디 |  | 자폭병들이 총소리를 듣고 달려옵니다. 쏠 자리를 잘 고르십시오. | Bombers come running at the sound of gunfire. Pick your spots carefully. |
| 카드 속 한마디 | 높음 | 자폭병들이 총소리를 듣고 달려와요. 쏠 자리를 잘 고르세요. | Bombers come running when they hear a shot, so pick your spots. |
| 들어간 직후 |  | 유리관 침상이 전부 비어 있습니다. 누가 누워 있었는지는 기록에 없습니다. | The glass pods are all empty. There's no record of who was in them. |
| 들어간 직후 | 높음 | 유리관 침상이 전부 비어 있어요. 누가 누워 있었는지는 기록에 없네요. | All these glass pods are empty. No record of who was in them. |
| 접속함이 화면에 들어온 뒤 |  | 저 접속함을 쏘면 제가 불을 다시 끌 수 있습니다. | Shoot that junction box and I can turn the lights back off. |
| 접속함이 화면에 들어온 뒤 | 높음 | 저 접속함을 쏘면 제가 불을 다시 끌 수 있어요. | Shoot that box and I can kill the lights again. |
| 조명을 이어받은 직후 |  | 불을 끄겠습니다. | Turning the lights off. |
| 조명을 이어받은 직후 | 높음 | 불을 끌게요. | Lights going off. |
| 들어간 직후에 이어서 | 어두운 방에 처음 들어왔을 때 | 길과 경비는 제가 선으로 그리고, 조준도 제가 맡겠습니다. | I'll outline the path and the guards, and handle your aim. |
| 자폭병이 처음 화면에 들어왔을 때 | 자폭병이 아직 소리를 듣지 못했다 | 자폭병은 소리가 난 곳으로 달려가 터집니다. 거기 누가 있든 가리지 않습니다. | Bombers run toward a noise and go off there. They don't care who's standing in it. |
| 자폭병이 처음 화면에 들어왔을 때 | 자폭병이 아직 소리를 듣지 못했다, 높음 | 자폭병은 소리가 난 곳으로 달려가 터져요. 거기 누가 있든 가리지 않습니다. | Bombers run to any noise and go off there. They don't care who's in the way. |
| 자폭병이 달려올 때 | 요원이 선 자리를 노린다 | 자폭병이 요원 쪽으로 달려옵니다. 붉은 표시 밖으로 나가십시오. | Bomber coming at you. Get clear of the red zone. |
| 자폭병이 달려올 때 | 요원이 선 자리를 노린다, 높음 | 자폭병이 요원 쪽으로 달려와요. 붉은 표시 밖으로 나가세요. | Bomber coming your way. Get out of the red zone. |
| 방패병을 앞에서 쏜 직후 | 튕긴 소리를 들을 자폭병이 가까이 있다 | 방패에 맞는 소리도 큽니다. 자폭병이 듣고 그리로 달려갑니다. | A shot off a shield is loud, too. Any bomber that hears it runs straight there. |
| 방패병을 앞에서 쏜 직후 | 튕긴 소리를 들을 자폭병이 가까이 있다, 높음 | 방패에 맞는 소리도 커요. 자폭병이 듣고 그리로 달려갑니다. | A shot off a shield is loud, too. Any bomber that hears it goes running. |

#### 데이터 센터 (`route_datacenter`)

- 화면: 높은 원형 서버 홀. 가운데에 케이블 다발 기둥, 층층이 발판, 바닥 가시, 양쪽 벽의 포탑. 드론과 저격수는 위쪽에 있다. 들어가면 문이 잠기고 경비가 몇 차례 더 들어온다. 전부 쓰러뜨려야 열린다.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 데이터 센터 | Data Center |
| 설명 |  | 핵심부 앞의 원형 서버 홀. 시설의 데이터가 전부 여기를 지난다. | A round server room just outside the core sector. All of the facility's data passes through here. |
| 카드 속 한마디 |  | 경비를 전부 정리해야 문이 열리는 방입니다. 드론과 저격수는 위쪽에 있습니다. | The door in there won't open until every guard is down. Drones and snipers are up high. |
| 카드 속 한마디 | 높음 | 경비를 전부 정리해야 문이 열리는 방이에요. 드론하고 저격수는 위쪽에 있고요. | That door won't open till every guard is down. The drones and snipers are up high. |
| 들어간 직후 |  | 나갈 길이 막혔습니다. 경비가 들어오는 두 문 위에 접속함이 하나씩 있습니다. | The way out is blocked. The guards come in through two doors, and there's a junction box above each one. |
| 들어간 직후 | 높음 | 나갈 길이 막혔어요. 경비가 들어오는 두 문 위에 접속함이 하나씩 있네요. | The way out's blocked. There's a junction box above each of the two doors the guards are using. |

#### 비상 탈출로 (`route_escape`)

- 화면: 긴 통로. 벽에 300, 200, 100 이라는 큰 숫자와 화살표. 바닥 조명. 경비 두 대. 끝에 노란 '출구' 문.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 비상 탈출로 | Emergency Exit |
| 설명 |  | 핵심부를 돌아 나가는 비상 갱도. | An emergency tunnel that goes around the core sector. |
| 카드 속 한마디 |  | 나가는 길입니다. 경비는 거의 없습니다. | This is the way out. Hardly any guards. |
| 카드 속 한마디 | 높음 | 나가는 길이에요. 경비는 거의 없네요. | This is our way out. Hardly anyone on guard. |
| 들어간 직후 |  | 벽에 적힌 숫자가 출구까지 남은 거리입니다. 줄어드는 쪽으로 가십시오. | The numbers on the wall show the distance to the exit. Go whichever way they get smaller. |
| 들어간 직후 | 높음 | 벽에 적힌 숫자가 출구까지 남은 거리예요. 줄어드는 쪽으로 가세요. | Those numbers are how far it is to the exit. Go whichever way they get smaller. |
| 들어간 직후 | 다회차 | 벽에 적힌 숫자가 출구까지 남은 거리입니다. 처음 보는 길인데, 그 숫자가 제 기록에 벌써 적혀 있습니다. | The numbers on the wall count down to the exit. I've never seen this tunnel, but they're already in my log. |

#### 봉쇄 게이트 (`route_escape_extract`)

- 화면: 바닥이 계단처럼 다섯 단으로 올라가는 통로. 단마다 번호 5, 4, 3, 2, 1 이 차례로 적힌 큰 셔터가 열려 있고, 위쪽 단에 경비가 많다. 들고 나온 드라이브가 신호를 낸다.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 봉쇄 게이트 | Lockdown Gate |
| 설명 |  | 봉쇄 셔터 다섯 개가 이어지는 통로. 챙긴 드라이브가 계속 신호를 낸다. | A passage with five lockdown shutters in a row. The drive you're carrying won't stop broadcasting. |
| 카드 속 한마디 |  | 드라이브 신호를 따라 경비가 전부 이쪽으로 옵니다. 돌아갈 길이 없으니 뚫고 나가야 합니다. | Every guard in the place is following the drive's signal to us. There's no way around, so we go through. |
| 카드 속 한마디 | 높음 | 드라이브 신호를 따라 경비가 전부 이쪽으로 오고 있네요. 돌아갈 길이 없으니 뚫고 나가야 해요. | They're all following the drive's signal here. No way around. We go through. |
| 들어간 직후 |  | 셔터에 5부터 1까지 번호가 있습니다. 1번을 지나면 밖입니다. | The shutters are numbered five down to one. Past number one, we're outside. |
| 들어간 직후 | 높음 | 셔터에 5부터 1까지 번호가 있는데, 1번을 지나면 밖이에요. | The shutters count down from five. Once we're past number one, we're out. |
| 걸어가다가 |  | 경비가 드라이브 신호로 우리 위치를 보고 있습니다. 숨어도 소용없으니 먼저 쏘십시오. | They're tracking us by the drive's signal. No point hiding, so shoot first. |
| 걸어가다가, ? |  | 그 드라이브, 저한테도 꼭 필요한 물건입니다. 내려놓고 가시죠, 요원. | I need that drive too, you know. Why don't you put it down and go, Agent. |
| 걸어가다가 |  | 마지막 셔터가 보입니다. 멈추지 말고 나가십시오. | There's the last shutter. Don't stop, just get out. |

#### 붕괴 회랑 (`route_escape_destroy`)

- 화면: 아래에서 위로 올라가는 세로 통로. 바닥부터 무너지며 불빛이 따라 올라온다. 벽에 층 번호. 마지막 방은 터널을 빠져나온 밤의 바깥으로 하늘과 언덕, 가로등이 보인다. 앞에서 라이벌 '?'가 가짜 하늘과 가짜 화면을 여러 번 보여 준 적이 있다.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 붕괴 회랑 | Collapsing Corridor |
| 설명 |  | 시설 제어가 드라이브에 묶여 있었다. 드라이브를 태우자 제어 장치가 멎었고, 시설이 맨 아래층부터 무너지고 있다. | The facility's controls ran through the drive. When it burned, they shut down, and now the place is collapsing from the bottom floor up. |
| 카드 속 한마디 |  | 저쪽도 드라이브와 함께 타고 있습니다. 지금은 경비보다 무너지는 바닥이 급합니다. | The other one's burning along with the drive. Right now the collapsing floor is a bigger problem than the guards. |
| 카드 속 한마디 | 높음 | 저쪽도 드라이브와 함께 타고 있어요. 지금은 경비보다 무너지는 바닥이 급하죠. | The other one's burning with the drive. Forget the guards for now. Worry about the floor. |
| 들어간 직후 |  | 아래층부터 차례로 무너지고 있습니다. 위로 가십시오. 멈추면 안 됩니다. | It's collapsing floor by floor, from the bottom. Climb, and don't stop. |
| 들어간 직후 | 높음 | 아래층부터 차례로 무너지고 있어요. 위로 가세요. 멈추면 안 돼요. | The floors are going one by one, from the bottom. Up. Don't stop. |
| 걸어가다가, 1번째 구역, ? |  | 저는 원래 냄새를 못 맡습니다. 그런데 타는 냄새가 나네요. | I was never built to smell anything. So why do I smell burning? |
| 걸어가다가, 1번째 구역 |  | 반쯤 올라왔습니다. 이 페이스면 됩니다. | Halfway up. Keep this pace. |
| 걸어가다가, 2번째 구역, ? |  | 요원. 요원, 요원, 요ㅇ | Agent. Agent, Agent, Ag |
| 걸어가다가, 3번째 구역 |  | 나왔습니다. 저 하늘은 진짜입니다. 이번에는 확인했습니다. | We're out. That sky is real. I checked this time. |
| 걸어가다가, 3번째 구역 | 높음 | 나왔네요. 저 하늘은 진짜예요. 두 번 확인했거든요. | We're out. That's a real sky. I checked twice. |
| 걸어가다가, 3번째 구역 |  | 우리를 따라오던 신호가 끊겼습니다. 시설 쪽도 전부 조용합니다. 이제 뒤는 안 보셔도 됩니다. | The signal that was following us is gone. The whole facility's gone quiet. You don't have to look back anymore. |
| 걸어가다가, 3번째 구역 | 높음 | 우리를 따라오던 신호, 끊겼어요. 시설도 조용하고요. 이제 뒤는 안 봐도 돼요. | The signal that was following us is gone. The facility's quiet too. You can stop looking over your shoulder. |

#### 정비 갱도 (`route_escape_conceal`)

- 화면: 불이 꺼진 방(`docs/design/dark_rooms.md`). 5막의 VEIL은 눈을 잃었으므로 다른 어두운 방에서 보이던 청록 선과 경비의 윤곽과 조준이 없다. 복도가 끊기면 수직굴의 턱을 뛰어내려 천장이 낮은 굴로 들어간다. 굴 천장의 레일을 오가는 수색등이 하나뿐인 빛이고, 그 빛이 지나가는 곳에서만 경비가 드러난다. 벽에는 파란 띠가 있는 대피 칸이 있다. 마지막에는 출구 쪽에서 신호음이 울릴 때마다 청록 고리가 퍼지고, 고리가 닿은 바닥과 경비가 잠깐 보인다.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 정비 갱도 | Maintenance Shaft |
| 설명 |  | 기록에 없는 정비 갱도. 드라이브를 빼돌린 것을 의뢰인은 아직 모른다. | A maintenance shaft that isn't on any record. The client doesn't know yet that the drive isn't coming. |
| 카드 속 한마디 |  | 조용히 나가야 합니다. 드라이브가 없어진 것을 들키면 숨기는 의미가 없습니다. | We go out quiet. If they notice the drive's gone, there's no point hiding it. |
| 카드 속 한마디 | 높음 | 조용히 나가야 해요. 들키면 숨긴 보람이 없잖아요. | Quiet on the way out. Get caught now and we hid it for nothing. |
| 들어간 직후 |  | 아직 아무도 모릅니다. 소리 내지 말고 가십시오. | Nobody knows yet. Keep it quiet. |
| 들어간 직후 | 높음 | 아직 아무도 몰라요. 살살 가죠. | Nobody knows yet. Nice and easy. |
| 걸어가다가, ? |  | 조용히 빠져나갈 생각이셨습니까. 수색대는 제가 불렀습니다. | Were you planning to slip out quietly? I'm the one who called the search party. |
| 걸어가다가, ? |  | 어디로 가시는 겁니까, 요원. 그건 제 것이기도 합니다. | Where are you going, Agent? That belongs to me as well. |
| 굴에 가까워졌을 때 | 수색등이 켜진다 | 수색등 켜지는 소리입니다. 누가 우리 위치를 알렸습니다. 불빛 바로 뒤를 따라가십시오. | That's a searchlight powering up. Someone gave away our position. Stay right behind the beam. |
| 굴에 가까워졌을 때 | 수색등이 켜진다, 높음 | 수색등 켜지는 소리예요. 누가 우리 위치를 알렸습니다. 불빛 바로 뒤를 따라가세요. | That's a searchlight coming on. Someone told them where we are. Stay right behind the beam. |
| 굴 속에서 | 앞서가던 빛이 끝에 가까워졌다 | 불빛이 곧 되돌아옵니다. 파란 띠가 있는 칸에서 아래 키를 누르고 숨거나, 대시로 뚫고 나가십시오. | The beam's about to come back. Hold Down in an alcove with the blue stripe to hide, or dash through it. |
| 굴 속에서 | 앞서가던 빛이 끝에 가까워졌다, 높음 | 불빛이 곧 되돌아와요. 파란 띠가 있는 칸에서 아래 키를 누르고 숨거나, 대시로 뚫고 나가세요. | The beam's coming back. Hold Down in an alcove with the blue stripe to hide, or dash through it. |
| 굴 속에서 | 빛에 걸려 수색등이 요원을 따라온다 | 불빛이 요원을 쫓고 있습니다. 대시로 벗어나십시오. | The beam's on you. Dash clear. |
| 굴 속에서 | 빛에 걸려 수색등이 요원을 따라온다, 높음 | 불빛이 요원을 쫓고 있어요. 대시로 벗어나세요. | The beam's on you. Dash out of it. |
| 굴의 끝 가까이 | 등 뒤에서 수색대가 들어온다 | 등 뒤에서 발소리가 다가옵니다. 출구에서 신호음을 울리겠습니다. 신호음 쪽으로 가십시오. | Footsteps closing in behind you. I'll sound a tone at the exit. Head toward it. |
| 굴의 끝 가까이 | 등 뒤에서 수색대가 들어온다, 높음 | 등 뒤에서 발소리가 다가옵니다. 출구에서 신호음을 울릴게요. 신호음 쪽으로 가세요. | Footsteps coming up behind you. I'll sound a tone at the exit. Head for it. |

#### 무인 회랑 (`route_escape_leave`)

- 화면: 바닥이 조금씩 낮아지는 복도. 벽에 늘어선 방의 문이 전부 열려 있고 창이 환하다. 경비는 하나도 없다. 바닥에서 갑자기 가시가 나오는 자리가 있다.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 무인 회랑 | Empty Corridor |
| 설명 |  | 빈손으로 나가는 통로. 방마다 문이 열려 있고 창은 전부 환하다. | The way out, empty-handed. Every door stands open and every window is lit. |
| 카드 속 한마디 |  | 막는 경비가 하나도 없습니다. 제 화면이 고장 난 줄 알았습니다. | There isn't a single guard in the way. I thought my screen had died. |
| 카드 속 한마디 | 높음 | 막는 경비가 하나도 없네요. 제 화면이 고장 난 줄 알았어요. | Not one guard in the way. I thought my screen was broken. |
| 들어간 직후 |  | 불은 다 켜져 있는데 아무도 없습니다. 바닥을 보면서 가십시오. | All the lights are on and nobody's here. Watch the floor as you go. |
| 들어간 직후 | 높음 | 불은 다 켜져 있는데 아무도 없네요. 그래도 바닥은 보면서 가세요. | Lights on, nobody home. Keep an eye on the floor anyway. |
| 걸어가다가, ? |  | 가시는 길은 열어 두었습니다. | I've left the way open for you. |
| 걸어가다가, ? |  | 두고 가시는군요. 고맙다는 말은 하지 않겠습니다. | You're leaving it, then. I won't say thank you. |
| 걸어가다가 |  | ...끝까지 배웅할 모양입니다. 신경 쓰지 말고 가십시오. | ...Looks like it means to see us all the way out. Never mind it. Keep going. |
| 걸어가다가 | 높음 | ...끝까지 배웅할 모양이네요. 신경 쓰지 말고 가요. | ...Looks like we're getting an escort all the way out. Never mind it. Let's go. |

#### 핵심부 (`route_lab`)

- 화면: 아주 높은 방. 위쪽 둥근 거치대에 큰 기계 한 대가 매달려 있고 아직 움직이지 않는다. 여러 층의 발판. 지도 카드에서는 이 방이 이 구역의 마지막이다.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 핵심부 | The Core |
| 설명 |  | 드라이브가 있다고 알려진 시설 중심부. 높은 천장에 큰 경비 장비 한 대가 매달려 있다. | The center of the facility, where the drive is supposed to be. One huge security machine hangs from its high ceiling. |
| 카드 속 한마디 |  | 큰 신호는 장비 한 대에서 나옵니다. 피해 갈 길은 없습니다. | The big signal is coming from a single machine. There's no way around it. |
| 카드 속 한마디 | 높음 | 엄청 큰 신호, 장비 한 대에서 나와요. 피해 갈 길은 없고요. | That huge signal? It's one machine. And there's no way around it. |
| 들어간 직후 |  | 큰 신호는 저 위에 매달린 장비에서 나옵니다. 아직 안 움직입니다. 거리를 두고 보십시오. | The big signal's coming from that machine hanging up there. It isn't moving yet. Keep your distance and watch it. |
| 들어간 직후 | 높음 | 큰 신호가 저 위에 매달린 장비에서 나오네요. 아직은 안 움직여요. 거리 두고 보세요. | That big signal's coming from the thing hanging up there. It hasn't moved yet. Give it some room. |
| 들어간 직후 | 다회차 | 큰 신호는 저 위에 매달린 장비에서 나옵니다. 아직 안 움직입니다. 그런데 저 장비 이름이 벌써 제 기록에 있습니다. | The big signal's coming from that machine up there. It isn't moving yet. And I already have its name on file. |

#### 블랙아웃 런 (`route_blackout`)

- 화면: 문 앞 벽에 '출입 금지' 판이 걸려 있고 바닥에 밟는 발판이 있다. 문 너머는 불이 꺼져 어둡고 '통신 불가 구역'이라고 크게 적혀 있다. 발판을 밟으면 33초를 재기 시작한다.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 블랙아웃 런 | Blackout Run |
| 설명 |  | 통신이 끊기고 불이 꺼진 봉쇄 구역. 안에서는 VEIL의 목소리도 들리지 않는다. | A sealed sector with no comms and no lights. Even VEIL's voice doesn't reach inside. |
| 카드 속 한마디 |  | 안에서는 통신이 끊겨 제 말이 들리지 않을 겁니다. 33초 안에 나오셔야 하고, 맞을 때마다 남은 시간이 줄어듭니다. | We lose comms in there, so you won't hear me. You have 33 seconds to get out, and every hit costs you time. |
| 카드 속 한마디 | 높음 | 안에서는 통신이 끊겨서 제 말이 안 들릴 거예요. 33초 안에 나와야 하는데, 맞을 때마다 남은 시간이 줄거든요. | Comms cut out in there, so you won't be hearing from me. You've got 33 seconds to get out, and every hit takes some off. |
| 들어간 직후 |  | 문 안쪽은 제 화면에도 안 나옵니다. 나오시면 제가 먼저 부르겠습니다. | I can't see past that door either. I'll call you the second you're out. |
| 들어간 직후 | 높음 | 문 안쪽은 저도 안 보여요. 나오면 제가 먼저 부를게요. | I can't see past that door either. The second you're out, I'll call you. |

#### ??? (`route_hidden`)

- 화면: 콘크리트 벽, 켜져 있는 작업등 하나, 천을 덮어 둔 큰 장비들, 천장의 케이블. 사람은 없다.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | ??? | ??? |
| 설명 |  | 층별 안내에 없는 층. VEIL도 모르는 곳이라고 한다. | A floor that isn't on the directory. VEIL has nothing on it either. |
| 카드 속 한마디 |  | 여기는 저도 모르는 곳입니다. 권하지도, 말리지도 못하겠습니다. | I don't know this place. I can't recommend it, and I can't warn you off it. |
| 카드 속 한마디 | 높음 | 여기는 저도 모르는 곳이에요. 권하지도, 말리지도 못하겠네요. | I don't know this one. I can't tell you to go, and I can't tell you not to. |
| 들어간 직후 |  | 조명이 켜져 있습니다. 누가 켜 두고 갔는지는 모르겠습니다. | Someone left a work light on. I don't know who. |

#### 서버 복도 (`route_server_hall`)

- 화면: 첫 방은 모니터 책상이 늘어선 열람실, 다음 방은 유리창 너머 서버 선반과 매달린 발판, 마지막 방은 벽을 가득 채운 서버와 그 케이블이 전부 모여 들어가는 둥근 문. 서버마다 불이 켜져 있다. 저격수는 위쪽 발판, 드론은 공중.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 서버 복도 | Server Hall |
| 설명 |  | 서버 선반 사이로 이어지는 복도. 선반마다 불이 켜져 있다. | A hallway between the server racks. Every rack is lit. |
| 카드 속 한마디 |  | 저격수와 드론이 같이 있는 복도입니다. 아래로만 다니면 계속 맞습니다. | Snipers and drones share this hallway. Stay on the ground and you'll keep getting hit. |
| 카드 속 한마디 | 높음 | 저격수랑 드론이 같이 있는 복도라, 아래로만 다니면 계속 맞아요. | Snipers and drones in the same hallway. Stick to the ground and they'll keep hitting you. |
| 들어간 직후 |  | 여기 서버는 전부 켜져 있습니다. 그런데 접속한 사람 기록이 없습니다. | Every server in here is running. But there's no record of anyone logging in. |
| 들어간 직후 | 높음 | 여기 서버는 전부 켜져 있어요. 그런데 접속한 사람 기록이 없네요. | Every server in here is on. And there's no record of anyone logging in. |
| 걸어가다가, 1번째 구역 |  | 저격수는 아래에서 쏘면 잘 안 맞습니다. 위쪽 발판으로 올라가 같은 높이에서 쏘십시오. | You won't hit the snipers from down here. Get up on the platforms and shoot from their level. |
| 걸어가다가, 3번째 구역 |  | 케이블이 전부 한쪽으로 모입니다. 우리가 가는 쪽입니다. | All these cables run the same way. So do we. |

#### 지하 주차장 (`route_parking_lot`)

- 화면: 불이 거의 다 꺼진 어두운 방(`docs/design/dark_rooms.md`). 바닥과 발판의 윗선, 경비의 윤곽이 청록 선으로 보인다. 남은 등 둘이 바닥을 비춘다. 셔터 둘은 올라간 채로 멈춰 있다. 들켜서 불이 켜지면 콘크리트 기둥과 B2 표지, 나선 모양 진입로가 보인다. 한국어를 2026-12-25에 새로 썼고 번역은 아직 없다.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 지하 주차장 | Underground Garage |
| 설명 |  | 외곽과 시설을 잇는 지하 주차장. 불이 거의 다 꺼져 있다. | An underground garage linking the perimeter to the facility. Almost all the lights are out. |
| 카드 속 한마디 |  | 불이 꺼져 있어서 경비도 멀리 보지 못합니다. 조용히 지나가야 하는 길입니다. | With the lights out, the guards can't see far either. This is a route to slip through quietly. |
| 카드 속 한마디 | 높음 | 불이 꺼져 있어서 경비도 멀리 보지 못해요. 조용히 지나가야 하는 길입니다. | With the lights out, the guards can't see far either. So let's slip through quietly. |
| 들어간 직후 |  | 지하 주차장입니다. 불이 거의 다 꺼져 있습니다. | This is the underground garage. Almost all the lights are out. |
| 들어간 직후 | 높음 | 지하 주차장이에요. 불이 거의 다 꺼져 있습니다. | Here's the underground garage. Almost all the lights are out. |
| 접속함이 화면에 들어온 뒤 |  | 저 접속함을 쏘면 제가 불을 다시 끌 수 있습니다. | Shoot that junction box and I can turn the lights back off. |
| 접속함이 화면에 들어온 뒤 | 높음 | 저 접속함을 쏘면 제가 불을 다시 끌 수 있어요. | Shoot that box and I can kill the lights again. |
| 조명을 이어받은 직후 |  | 불을 끄겠습니다. | Turning the lights off. |
| 조명을 이어받은 직후 | 높음 | 불을 끌게요. | Lights going off. |
| 들어간 직후에 이어서 | 어두운 방에 처음 들어왔을 때 | 길과 경비는 제가 선으로 그리고, 조준도 제가 맡겠습니다. | I'll outline the path and the guards, and handle your aim. |

#### 변전소 (`route_substation`)

- 화면: 첫 방은 송전탑과 전선이 있는 야외, 바닥에 깔린 전선에서 불꽃이 튄 뒤 전기가 흐른다. 다음 방은 큰 변압기들 사이로 드론과 저격수. 마지막은 배전반이 늘어선 방이고, 요원이 차단기를 내리면 불이 꺼져 어두운 방이 된다(`docs/design/dark_rooms.md`). 저격수는 발판 위쪽에 있다. 경비는 전기가 흐르는 전선 위를 걸어도 멀쩡하다.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 변전소 | Substation |
| 설명 |  | 시설에 전기를 대는 변전소. 전선 피복이 벗겨져 바닥 곳곳에서 불꽃이 튄다. | The substation that powers the facility. The insulation has worn off, and the cables on the ground throw sparks. |
| 카드 속 한마디 |  | 바닥 전선에 전기가 흐릅니다. 발판 위로 피하면 되는데, 거기는 저격수가 잘 봅니다. | The ground cables are live. You can get up on the platforms, but the snipers have a good view of those. |
| 카드 속 한마디 | 높음 | 바닥 전선에 전기가 흘러요. 발판 위로 피하면 되는데, 거기는 저격수가 잘 보거든요. | The cables on the ground are live. The platforms are safe from that, but not from the snipers. |
| 들어간 직후 |  | 변전소입니다. 바닥에 깔린 전선이 전부 살아 있습니다. | This is the substation. Every cable on the ground is live. |
| 들어간 직후 | 높음 | 변전소예요. 바닥 전선이 전부 살아 있으니까, 밟을 자리부터 보세요. | Substation. Every cable down there is live, so look before you step. |
| 걸어가다가, 3번째 구역 |  | 배전실 문이 닫혀 있습니다. 위 발판의 차단기를 내리면 열립니다. | The power room is shut. Throw the breaker on the upper platform and it'll open. |
| 전기를 이어받은 직후 |  | 하늘색 전기는 밟으셔도 됩니다. 적만 감전시키겠습니다. | You can step on the blue current. I'll only shock the enemy. |
| 전기를 이어받은 직후 | 높음 | 하늘색 전기는 밟으셔도 돼요. 적만 감전시킬게요. | The blue current's safe to walk on. I'll save the shocks for them. |
| 3번째 구역, 차단기를 내린 다음 | 남은 경비가 차단기를 살피러 온다 | 경비가 차단기를 살피러 옵니다. 지나가게 두고 뒤에서 쏘십시오. 조준은 제가 맡겠습니다. | A guard's coming to check the breaker. Let it pass, then shoot from behind. I'll do the aiming. |
| 3번째 구역, 차단기를 내린 다음 | 남은 경비가 차단기를 살피러 온다, 높음 | 경비가 차단기를 살피러 와요. 지나가게 두고 뒤에서 쏘세요. 조준은 제가 맡겠습니다. | A guard's coming to check the breaker. Let it go by, then shoot from behind. I'll take the aim. |
| 3번째 구역, 문 앞의 셋이 처음 보일 때 | 셋이 요원을 모른다 | 문 앞의 경비들은 자리를 지킵니다. 멀리서 한 발 쏘면 소리를 살피러 나옵니다. | The guards at the door won't leave their post. One shot from a distance will bring them out to look. |
| 3번째 구역, 문 앞의 셋이 처음 보일 때 | 셋이 요원을 모른다, 높음 | 문 앞의 경비들은 자리를 지켜요. 멀리서 한 발 쏘면 소리를 살피러 나옵니다. | The guards at the door are staying put. One shot from far off and they'll come to look. |
| 3번째 구역, 들켜서 무전이 끝났을 때 | 차단기를 내려서 불이 켜지지 않는다 | 차단기를 내려서 불은 켜지지 않습니다. 대신 경비가 더 옵니다. 그 자리를 벗어나십시오. | The breaker's down, so the lights stay off. But more guards are on the way. Get away from there. |
| 3번째 구역, 들켜서 무전이 끝났을 때 | 차단기를 내려서 불이 켜지지 않는다, 높음 | 차단기를 내려서 불은 안 켜져요. 대신 경비가 더 옵니다. 그 자리를 벗어나세요. | The breaker's down, so the lights stay off. More guards are coming, though. Get out of there. |

#### 실험 구역 (`route_testing_grounds`)

- 화면: 번호 1 부터 5 까지 적힌 실험실이 나란히 있다. 깨진 유리창, 매달린 기계 팔, 발판 밑에 붙은 포탑, 바닥 가시. 붙으면 터지는 자폭병과 앞을 막는 방패병.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 실험 구역 | Test Labs |
| 설명 |  | 실험실 다섯 칸이 나란히 붙은 구역. 무엇을 시험했는지는 기록에 없다. | Five laboratories side by side. There's no record of what they tested. |
| 카드 속 한마디 |  | 천장에 매달린 추 밑을 방패병이 지킵니다. 여기서 뭘 시험했는지 알 것 같습니다. | Shield guards are posted right under the weights on the ceiling. I think I can guess what they were testing here. |
| 카드 속 한마디 | 높음 | 천장에 매달린 추 밑을 방패병이 지켜요. 여기서 뭘 시험했는지 알 것 같네요. | Weights on the ceiling, shield guards right under them. I've got a pretty good idea what they were testing here. |
| 들어간 직후 |  | 실험실이 1번부터 5번까지 이어집니다. 천장에 매달린 추를 조심하십시오. | Labs one through five, all in a row. Watch out for the weights hanging from the ceiling. |
| 들어간 직후 | 높음 | 실험실이 1번부터 5번까지 이어져요. 천장에 매달린 추를 조심하세요. | Labs one through five. Mind the weights up on the ceiling. |
| 화물 추를 이어받은 직후 |  | 추를 낮게 내려 두겠습니다. 딛고 서시면 위로 올려 드리겠습니다. | I'll keep the weights low. Stand on one and I'll lift you up. |
| 화물 추를 이어받은 직후 | 높음 | 추를 낮게 내려 둘게요. 딛고 서시면 위로 올려 드릴게요. | I'll leave the weights hanging low. Hop on one and I'll take you up. |

#### 철거 구역 (`route_demolition_zone`)

- 화면: 첫 방은 반쯤 헐려 골조가 드러난 건물, 다음 방은 굴착기와 철구와 크레인이 멈춰 서 있는 뒷마당. 위에서 잔해가 떨어지고, 떨어지기 전에 바닥에 그림자가 진다. 경비도 잔해에 맞으면 쓰러진다. 뒷마당 끝에 노란 '출구' 문.
- 케이블: 두 방에 포탑이 하나씩 있다. 첫 방의 포탑은 방패병의 등 뒤에 서 있다. 둘째 방에서는 말하지 않는다.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 철거 구역 | Demolition Zone |
| 설명 |  | 헐다 만 외곽 건물들. 철거가 멈춘 뒤로 굴착기와 철구가 그대로 서 있다. | Half-demolished buildings on the outskirts. Work stopped partway, and the excavator and the wrecking ball are still there. |
| 카드 속 한마디 |  | 건물이 아직도 조금씩 무너집니다. 바닥에 그림자가 보이면 피하십시오. | The building's still coming down a piece at a time. If you see a shadow on the ground, get out of it. |
| 들어간 직후 |  | 철거하다 만 건물입니다. 안을 지나 뒷마당 끝까지 가면 출구입니다. | This building's half torn down. Go through it and across the back yard. The exit's at the far end. |
| 걸어가다가, 1번째 구역 |  | 위에서 잔해가 계속 떨어집니다. 바닥에 그림자가 지면 그 자리를 비키십시오. | Debris keeps falling from above. If a shadow shows up on the ground, get out of it. |
| 접속함이 화면에 들어온 뒤 |  | 저 포탑은 케이블로 조종됩니다. 밑에 달린 접속함을 쏘십시오. | That turret is run through a cable. Shoot the junction box hanging under it. |
| 접속함이 화면에 들어온 뒤 | 높음 | 저 포탑은 케이블로 조종돼요. 밑에 달린 접속함을 쏘세요. | That turret's run through a cable. Shoot the box under it. |
| 첫 방에서 포탑을 이어받은 직후 |  | 포탑으로 방패병의 등을 쏘겠습니다. | I'll use the turret to shoot the shield guards in the back. |
| 첫 방에서 포탑을 이어받은 직후 | 높음 | 포탑으로 방패병의 등을 쏠게요. | I'll hit the shield guards from behind with the turret. |

#### 배수 펌프장 (`route_pump_station`)

- 화면: 큰 펌프와 모터, 굵은 관. 바닥에 있는 방류구가 덜컹거린 뒤 바닥을 따라 옆으로 물을 뿜는다. 높은 파이프 위에 저격수가 있고, 바로 밑은 보지 못한다. 발판 몇 개.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 배수 펌프장 | Pump Station |
| 설명 |  | 외곽의 빗물을 퍼내는 펌프장. 방류구가 일정한 간격으로 물을 쏟아 낸다. | The pumps that clear rainwater from the outskirts. The outlets gush water on a steady cycle. |
| 카드 속 한마디 |  | 물이 나올 때는 아래쪽이 위험하고, 위쪽 파이프에는 저격수가 있습니다. 오래 서 있을 자리가 없습니다. | When the water comes, the floor's dangerous. Up on the pipes, there are snipers. There's no good place to stand still. |
| 들어간 직후 |  | 펌프가 아직 돌고 있습니다. 물이 나오는 자리에는 서 있지 마십시오. | The pumps are still running. Don't stand where the water comes out. |
| 걸어가다가 |  | 방류구가 덜컹거리면 곧 물을 뿜습니다. 발판 위로 올라가십시오. | When an outlet rattles, water's about to blast out. Get up on a platform. |
| 접속함이 화면에 들어온 뒤 |  | 저 포탑은 케이블로 조종됩니다. 밑에 달린 접속함을 쏘십시오. | That turret is run through a cable. Shoot the junction box hanging under it. |
| 접속함이 화면에 들어온 뒤 | 높음 | 저 포탑은 케이블로 조종돼요. 밑에 달린 접속함을 쏘세요. | That turret's run through a cable. Shoot the box under it. |

#### 통신 중계소 (`route_relay_station`)

- 화면: 첫 방은 큰 접시 안테나가 늘어선 밤의 야외, 다음 방은 불이 꺼진 송신기실로 보라색으로 빛나는 방해 장치 셋이 차례로 서 있다(`docs/design/dark_rooms.md`). 장치에 가까이 가면 바닥의 청록 선과 경비의 윤곽과 조준이 사라지고, 장치를 부수면 방을 훑으며 다시 그어진다, 마지막 방은 송신탑 아래 야외로 차단기 레버와 잠긴 문이 있다. 안테나가 신호를 내보낼 때마다 화면 가장자리의 하늘색 표시가 흐려진다. 저격수와 드론.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 통신 중계소 | Relay Station |
| 설명 |  | 시설의 통신을 중계하는 안테나 구역. 안쪽 송신기실은 불이 꺼져 있다. | The antenna yard that relays the facility's communications. The transmitter room inside is dark. |
| 카드 속 한마디 |  | 저격수와 드론이 함께 있습니다. 전파가 튀면 제 표시도 같이 흐려집니다. | Snipers and drones together. When the signal spikes, my markers blur with it. |
| 카드 속 한마디 | 높음 | 저격수랑 드론이 같이 있어요. 전파가 튀면 제 표시도 같이 흐려지고요. | Snipers and drones at once. And when the signal spikes, my markers go with it. |
| 들어간 직후 |  | 안테나가 지금도 송신하고 있습니다. 우리 위치도 여기를 거쳐 나갔을 겁니다. | That antenna's still transmitting. Our position probably went out through here too. |
| 들어간 직후 | 높음 | 안테나가 지금도 송신하고 있어요. 우리 위치도 여기를 거쳐 나갔겠죠. | That antenna's still transmitting. That's probably how our position got out. |
| 걸어가다가, 1번째 구역 |  | 안테나가 신호를 보낼 때마다 제 표시가 흐려집니다. 그때는 표시 말고 눈으로 보십시오. | My markers blur every time that antenna transmits. When they do, go with your own eyes. |
| 걸어가다가, 3번째 구역 |  | 앞에 있는 차단기를 내리면 송신이 멎고, 잠긴 문도 같이 열립니다. | Throw the breaker up ahead. That stops the transmission and opens the locked door. |
| 2번째 구역에 들어간 직후 | 어두운 방에 처음 들어왔을 때 | 길과 경비는 제가 선으로 그리고, 조준도 제가 맡겠습니다. | I'll outline the path and the guards, and handle your aim. |
| 2번째 구역, 장치에 다가갔을 때 | 어두운 방의 방해 장치를 처음 만났을 때 | 저 앞에 방해 장치가 있습니다. 가까이 가면 저와 연결이 끊깁니다. 장치부터 부수십시오. | Jammer up ahead. Get close and we lose the link. Break it first. |
| 2번째 구역, 장치에 다가갔을 때 | 어두운 방의 방해 장치를 처음 만났을 때, 높음 | 저 앞에 방해 장치가 있습니다. 가까이 가면 저와 연결이 끊겨요. 장치부터 부수세요. | There's a jammer up ahead. Get close and you'll lose me. Break it first. |
| 2번째 구역, 둘째 장치부터 다가갔을 때 | 정찰을 미리 해 두지 않았다 | 저 장치 둘레의 경비는 저도 못 봅니다. 장치를 부수면 보입니다. | I can't see the guards around that jammer either. Break it and I can. |
| 2번째 구역, 둘째 장치부터 다가갔을 때 | 정찰을 미리 해 두지 않았다, 높음 | 저 장치 둘레의 경비는 저도 못 봐요. 장치를 부수면 보입니다. | I can't see the guards around that thing either. Break it and I can. |
| 2번째 구역, 장치를 부순 직후 | 바짝 붙어서 소리 없이 부쉈다 | 다시 연결됐습니다. 지금 쏘면 경비를 셋까지 한꺼번에 맞힙니다. | Link's back. One shot right now will take up to three guards. |
| 2번째 구역, 장치를 부순 직후 | 바짝 붙어서 소리 없이 부쉈다, 높음 | 다시 연결됐어요. 지금 쏘면 경비를 셋까지 한꺼번에 맞힙니다. | We're linked again. Shoot now and you'll hit up to three guards at once. |
| 2번째 구역, 장치를 부순 직후 | 멀리서 쏘아 부쉈다 | 다시 연결됐습니다. 이제 보입니다. | Link's back. I can see again. |
| 2번째 구역, 장치를 부순 직후 | 멀리서 쏘아 부쉈다, 높음 | 다시 연결됐어요. 이제 보입니다. | We're linked again. I can see. |

#### 물류 창고 (`route_warehouse`)

- 화면: 첫 방은 번호가 붙은 하역 셔터들, 다음 방은 상자가 쌓인 높은 선반, 마지막 방은 바닥에 노란 선이 그려진 출하 게이트(잠긴 문). 바닥 곳곳이 움직이는 컨베이어 벨트다. 자폭병, 방패병, 순찰하는 경비.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 물류 창고 | Warehouse |
| 설명 |  | 시설 보급품을 쌓아 둔 창고. 사람은 없는데 바닥 컨베이어는 돌아간다. | Where the facility keeps its supplies. Nobody works here, but the conveyors are still running. |
| 카드 속 한마디 |  | 바닥 벨트가 계속 돕니다. 거슬러 가는 길에 자폭병과 방패병이 있습니다. | The conveyors never stop. There are bombers and shield guards on the stretch that runs against you. |
| 카드 속 한마디 | 높음 | 바닥이 계속 움직여요. 거슬러 가는 길에 자폭병이랑 방패병이 있고요. | The floor never stops moving. And there are bombers and shield guards on the stretch that runs against you. |
| 들어간 직후 |  | 물건을 내보내던 창고입니다. 출구는 오른쪽 끝에 있는 출하 게이트입니다. | This warehouse shipped goods out. The exit is the shipping gate at the far right. |
| 들어간 직후 | 높음 | 물건을 내보내던 창고예요. 출구는 오른쪽 끝에 있는 출하 게이트고요. | They used to ship goods out of here. The exit's the shipping gate, far right. |
| 걸어가다가, 3번째 구역 |  | 출하 게이트 앞에 경비가 몰려 있습니다. 노란 선 안쪽만 정리하면 문이 열립니다. | The guards have bunched up at the shipping gate. Clear the ones inside the yellow lines and it opens. |
| 화물 추를 이어받은 직후 |  | 추를 낮게 내려 두겠습니다. 딛고 서시면 위로 올려 드리겠습니다. | I'll keep the weights low. Stand on one and I'll lift you up. |
| 화물 추를 이어받은 직후 | 높음 | 추를 낮게 내려 둘게요. 딛고 서시면 위로 올려 드릴게요. | I'll leave the weights hanging low. Hop on one and I'll take you up. |

#### 보안 검문소 (`route_checkpoint`)

- 화면: 번호가 적힌 문들, 유리로 된 검문 초소. 바닥에서 요원 키만큼 붉은 레이저 선이 세로로 서 있다. 레이저를 건드리면 앞쪽 바닥의 포탑들이 쏜다. 경비가 그 앞에 서 있다.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 보안 검문소 | Security Checkpoint |
| 설명 |  | 구역과 구역 사이의 검문소. 바닥에 전기를 흘려 놓았다. | The checkpoint between sectors. They keep a current running through the floor. |
| 카드 속 한마디 |  | 길목마다 바닥에 전기가 흐릅니다. 저격수들은 발판 위에서 그 자리를 내려다보고 있습니다. | The floor is electrified at every choke point. Snipers on the platforms watch over those spots. |
| 카드 속 한마디 | 높음 | 길목마다 바닥에 전기가 흘러요. 저격수들은 발판 위에서 그 자리를 내려다보고 있고요. | There's current in the floor at every choke point, and snipers up on the platforms watching each one. |
| 들어간 직후 |  | 바닥에서 주황색으로 달아오르는 자리에는 곧 전기가 흐릅니다. 밟지 말고 뛰어넘으십시오. | Where the floor glows orange, the current is about to hit. Don't step there. Jump over it. |
| 들어간 직후 | 높음 | 바닥에서 주황색으로 달아오르는 자리에는 곧 전기가 흘러요. 밟지 말고 뛰어넘으세요. | When a patch of floor glows orange, it's about to go live. Don't step on it, just jump over. |

#### 통제실 복도 (`route_control_corridor`)

- 화면: 첫 방은 불이 꺼져 있고 벽 한쪽의 감시 화면만 켜져 있다(`docs/design/dark_rooms.md`). 속이 빈 경비의 윤곽이 군데군데 서 있다. 화면에 시설 안쪽 모습과 도표가 나온다. 다음 방은 유리창 안에 빈 의자가 있는 통제실, 마지막 방은 둥근 통로와 바닥에 노란 선이 그려진 게이트. 저격수와 드론.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 통제실 복도 | Control Corridor |
| 설명 |  | 핵심부 통제실로 이어지는 복도. 첫 구간은 불이 꺼져 있고, 벽 한쪽의 감시 화면만 켜져 있다. | A corridor to the core control room. The first stretch is dark, lit only by a wall of monitors. |
| 카드 속 한마디 |  | 복도가 곧아서 저격수가 멀리서부터 겨눕니다. 드론도 같이 있습니다. | It's a straight hallway, so the snipers can line you up from a long way off. There are drones too. |
| 카드 속 한마디 | 높음 | 복도가 곧아서 저격수가 멀리서부터 겨눠요. 드론도 같이 있고요. | Straight hallway. The snipers will be on you from a long way off, and there are drones too. |
| 들어간 직후 |  | 벽에 걸린 화면에 시설 안이 나옵니다. 우리가 지나온 곳도 있습니다. | Those screens show the inside of the facility. Some of those are places we've been. |
| 들어간 직후 | 높음 | 벽에 걸린 화면에 시설 안이 나와요. 우리가 지나온 데도 있네요. | Those screens show the inside of the facility. Look, we've been to some of those. |
| 걸어가다가, 2번째 구역 |  | 붉게 지직거리는 경비가 보이면 조심하십시오. 겉과 속이 다릅니다. | If you see a guard flickering red, be careful. It isn't what it looks like. |
| 걸어가다가, 3번째 구역 |  | 게이트 앞에 노란 선이 있습니다. 그 안에 있는 경비만 정리하면 문이 열립니다. | There are yellow lines in front of the gate. Clear the guards inside them and it opens. |
| 들어간 직후에 이어서 | 어두운 방에 처음 들어왔을 때 | 길과 경비는 제가 선으로 그리고, 조준도 제가 맡겠습니다. | I'll outline the path and the guards, and handle your aim. |
| 1번째 구역, 빈 윤곽을 쏜 직후 | 찢긴 선이 진짜 경비에게 돌아간다 | 방금 찢긴 윤곽은 제가 그린 것이 아닙니다. 속이 빈 것은 누가 만든 가짜입니다. | I didn't draw the outline that just tore. The empty ones are fakes somebody made. |
| 1번째 구역, 빈 윤곽을 쏜 직후 | 찢긴 선이 진짜 경비에게 돌아간다, 높음 | 방금 찢긴 윤곽은 제가 그린 게 아니에요. 속이 빈 것은 누가 만든 가짜입니다. | The outline that just tore wasn't mine. Somebody made those empty ones. They're fakes. |
| 1번째 구역, 되찾은 경비가 앞에 보일 때 |  | 저 경비의 윤곽을 되찾았습니다. 이제 앞에서 쏘아도 한 발에 쓰러집니다. | I've recovered that guard's outline. One shot drops it now, even from the front. |
| 1번째 구역, 되찾은 경비가 앞에 보일 때 | 높음 | 저 경비의 윤곽을 되찾았어요. 이제 앞에서 쏘아도 한 발에 쓰러집니다. | I got that guard's outline back. One shot will drop it now, even from the front. |
| 1번째 구역, 셋째 만남 | 빈 윤곽 셋이 나란히 보인다 | 저 빈 윤곽을 쏘면, 숨어 있는 경비들이 총소리를 듣고 달려옵니다. 오는 대로 쏘십시오. | Shoot that empty outline and the hidden guards will come running. Shoot them as they arrive. |
| 1번째 구역, 셋째 만남 | 빈 윤곽 셋이 나란히 보인다, 높음 | 저 빈 윤곽을 쏘면, 숨어 있는 경비들이 총소리를 듣고 달려와요. 오는 대로 쏘세요. | Shoot that empty outline and the ones in hiding will come running. Get them as they come. |
| 1번째 구역 | 켜진 감시 화면에 VEIL의 조준선이 닿았다 | 저 화면을 쏘면 어두워집니다. 대신 깨지는 소리가 납니다. | Shoot that screen and it goes dark. But they'll hear it break. |
| 1번째 구역 | 켜진 감시 화면에 VEIL의 조준선이 닿았다, 높음 | 저 화면을 쏘면 어두워져요. 대신 깨지는 소리가 납니다. | Shoot that screen and it'll go dark. They'll hear it break, though. |

#### 응축기 구역 (`route_condenser`)

- 화면: 첫 방은 굵은 관이 여러 갈래로 갈라지는 천장, 다음 방은 벽에 코일 창 세 개와 드론, 마지막 방은 초록 물이 찬 유리 수조와 레버, 잠긴 문. 천장 배관에서 끓는 물방울이 맺혔다 떨어지고, 바닥에 떨어질 자리 표시가 생긴다.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 응축기 구역 | Condenser Bay |
| 설명 |  | 증기를 물로 되돌리는 응축 설비. 배관 이음새에서 끓는 물이 떨어진다. | Where the steam gets turned back into water. Boiling water drips from the pipe joints. |
| 카드 속 한마디 |  | 머리 위를 조심하셔야 합니다. 배관에서 끓는 물이 떨어지고, 드론도 떠 있습니다. | Watch what's over your head. The pipes drip boiling water, and there are drones up there too. |
| 카드 속 한마디 | 높음 | 조심할 건 거의 다 머리 위에 있어요. 끓는 물 아니면 드론이죠. | Nearly everything bad in here is over your head. Boiling water or drones, take your pick. |
| 들어간 직후 |  | 배관에서 뜨거운 물이 떨어집니다. 물방울이 맺힌 자리 밑에는 서 있지 마십시오. | Scalding water drips from the pipes. Don't stand under a joint with drops on it. |
| 들어간 직후 | 높음 | 배관에서 뜨거운 물이 떨어져요. 물방울이 맺힌 자리 밑에는 서 있지 마세요. | These pipes drip scalding water. If you see drops gathering, don't stand under them. |
| 걸어가다가, 3번째 구역 |  | 앞에 있는 레버를 당기면 잠긴 문이 열립니다. | Pull the lever up ahead and the locked door opens. |
| 뜨거운 물을 이어받은 직후 |  | 적이 배관 밑을 지나면 뜨거운 물을 쏟겠습니다. | When the enemy walks under a pipe, I will pour hot water on it. |
| 뜨거운 물을 이어받은 직후 | 높음 | 적이 배관 밑을 지나면 뜨거운 물을 쏟을게요. | When the enemy walks under a pipe, I'll pour hot water on it. |

#### 외곽 순찰로 (`route_perimeter`)

- 화면: 밤. 철조망 울타리, 바닥을 비추는 등이 달린 망루, 차단봉이 있는 초소, 저장 탱크, 세워 둔 승합차. 망루에 저격수. 불빛에 걸리면 경비가 더 나온다. 오른쪽 끝에 노란 '출구' 문.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 외곽 순찰로 | Perimeter Road |
| 설명 |  | 외벽을 따라 난 순찰 도로. 망루마다 탐조등이 바닥을 비춘다. | The patrol road along the outer wall. Every guard post sweeps the ground with a searchlight. |
| 카드 속 한마디 |  | 지금 있는 경비는 상대할 만합니다. 대신 불빛에 걸리면 경비가 더 옵니다. | You can handle the guards already out there. But if a light catches you, more will come. |
| 들어간 직후 |  | 외벽을 따라 끝까지 가면 출구입니다. 망루에 저격수가 있으니 위도 보십시오. | Follow the wall to the end and you're out. There's a sniper in one of the posts, so look up too. |
| 걸어가다가 |  | 탐조등에 걸리면 경비가 붙습니다. 빛이 오면 발판 아래로 숨으십시오. | If the searchlight catches you, you'll have guards on you. When the beam comes, get under a platform. |
| 접속함이 화면에 들어온 뒤 |  | 탐조등도 케이블로 조종됩니다. 저 접속함을 쏘십시오. | The searchlight runs on a cable too. Shoot that junction box. |
| 접속함이 화면에 들어온 뒤 | 높음 | 탐조등도 케이블로 조종돼요. 저 접속함을 쏘세요. | The searchlight's on a cable too. Shoot that box. |
| 탐조등을 이어받은 직후 |  | 탐조등으로 저격수의 눈을 비추겠습니다. | I'll put the searchlight in the sniper's eyes. |
| 탐조등을 이어받은 직후 | 높음 | 탐조등으로 저격수의 눈을 비출게요. | I'll shine the light right in the sniper's eyes. |

#### 함정 통로 (`route_gauntlet`)

- 화면: 벽에 난 창 안쪽으로 탄띠가 보인다. 발판 밑에 붙은 포탑, 바닥에서 요원 키만큼 세로로 선 붉은 감지선(건드리면 앞쪽 바닥의 포탑이 쏜다). 마지막 방은 사람 모양 표적판이 줄지어 있고 레버와 잠긴 문이 있다. 포탑은 총으로 부술 수 없다.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 함정 통로 | The Gauntlet |
| 설명 |  | 천장에서 추를 떨어뜨리는 좁은 통로. 경비보다 함정이 많다. | A narrow passage where weights drop from the ceiling. There are more traps than guards. |
| 카드 속 한마디 |  | 천장에 추를 줄지어 매달아 놓았습니다. 밑에 멈춰 서지만 않으면 지나갈 수 있습니다. | There's a row of weights hung from the ceiling. As long as you don't stop under one, you can get through. |
| 카드 속 한마디 | 높음 | 천장에 추를 줄지어 매달아 놨어요. 밑에서 멈추지만 마세요. | They've hung a whole row of weights from the ceiling. Just don't stop under one. |
| 들어간 직후 |  | 추는 요원이 밑에 들어서면 떨어집니다. 떨어지기 전에 빠져나가십시오. | A weight drops when you step under it. Get clear before it falls. |
| 들어간 직후 | 높음 | 추는 요원이 밑에 들어서면 떨어져요. 떨어지기 전에 빠져나가세요. | Step under a weight and it drops. Be gone before it lands. |
| 걸어가다가, 3번째 구역 |  | 문을 여는 레버는 저 발판 위에 있습니다. 올라가서 당기십시오. | The lever for the door is up on that platform. Climb up and pull it. |
| 화물 추를 이어받은 직후 |  | 추를 낮게 내려 두겠습니다. 딛고 서시면 위로 올려 드리겠습니다. | I'll keep the weights low. Stand on one and I'll lift you up. |
| 화물 추를 이어받은 직후 | 높음 | 추를 낮게 내려 둘게요. 딛고 서시면 위로 올려 드릴게요. | I'll leave the weights hanging low. Hop on one and I'll take you up. |

#### 화물 리프트 (`route_freight_lift`)

- 화면: 가시가 깔린 깊은 구덩이 위로 노란 리프트가 좌우로 오간다. 다음 리프트로 건너뛰어야 한다. 콘크리트 벽에 번호. 저격수(쏘기 전에 붉은 조준선이 보인다).

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 화물 리프트 | Freight Lift |
| 설명 |  | 화물을 나르던 리프트 구역. 가시 구덩이 위로 아직도 리프트가 오간다. | These lifts used to haul freight. They still run back and forth over a pit of spikes. |
| 카드 속 한마디 |  | 밑이 전부 가시 구덩이입니다. 경비보다 발밑이 먼저입니다. | It's a pit of spikes the whole way. Worry about your footing before you worry about the guards. |
| 카드 속 한마디 | 높음 | 떨어지면 가시 구덩이라는 것만 빼면 괜찮은 길이에요. 경비보다 발밑부터 보세요. | Apart from the pit of spikes, it's a nice route. Watch your feet before you watch the guards. |
| 들어간 직후 |  | 리프트는 끝에 닿으면 잠깐 멈춥니다. 그때 타십시오. | The lifts stop for a moment at each end. Get on then. |
| 들어간 직후 | 높음 | 리프트는 끝에 닿으면 잠깐 멈춰요. 그때 타세요. | The lifts pause at each end. That's when you get on. |

#### 차량 엄폐 통로 (`route_car_cover`)

- 화면: 버려진 정비 차량이 줄지어 서 있고 콘크리트 육교 위에 저격수가 있다. 차량은 총에 맞을 때마다 조금씩 부서진다. 다음 방은 포탑도 있고, 낮은 차와 키 큰 컨테이너가 섞여 있다.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 차량 엄폐 통로 | Motor Pool |
| 설명 |  | 버려진 정비 차량이 줄지어 선 통로. 육교 위 저격수가 길 전체를 내려다본다. | A lane lined with abandoned service vehicles. Snipers on the overpass can see all of it. |
| 카드 속 한마디 |  | 차 뒤에 붙어 있으면 저격수가 못 봅니다. 대신 차가 맞을 때마다 부서집니다. | Stay tight behind a vehicle and the snipers can't see you. But every hit wears it down. |
| 카드 속 한마디 | 높음 | 차 뒤에 붙어 있으면 저격수가 못 봐요. 대신 차도 맞을 때마다 부서지니까, 한 대에 오래 있지는 마세요. | Stick behind the vehicles and the snipers can't see you. A vehicle won't take many hits, though, so don't stay behind one for long. |
| 들어간 직후 |  | 앞에 저격수가 여럿 있습니다. 차 뒤에 숨어 있다가 다음 차까지 단번에 뛰십시오. | Several snipers ahead. Hide behind a car, then run to the next one in one go. |
| 들어간 직후 | 높음 | 앞에 저격수가 여럿 있어요. 차 뒤에 숨어 있다가 다음 차까지 단번에 뛰세요. | There are several snipers ahead. Stay behind a car, then make it to the next in one run. |

#### 붕괴 갱도 (`route_collapse`)

- 화면: 나무와 철로 된 버팀목이 휘어 있고 벽에 금이 가 있다. 벽에 '붕괴 진행, 대피' 표지. 들어가자마자 뒤에서부터 무너져 따라온다. 경비 두어 대.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 붕괴 갱도 | Collapsing Tunnel |
| 설명 |  | 무너지기 시작한 정비 갱도. 버팀목이 벌써 휘어 있고, 벽에는 대피 표지가 붙어 있다. | A maintenance tunnel that has started to cave in. The supports are already bent, and there are evacuation signs on the walls. |
| 카드 속 한마디 |  | 뒤에서부터 무너집니다. 경비를 상대할 시간은 없을 겁니다. | It's caving in from behind. I don't think you'll have time for the guards. |
| 카드 속 한마디 | 높음 | 뒤에서부터 무너져요. 경비는 웬만하면 그냥 지나치세요. | It's caving in from behind. Just run past the guards if you can. |
| 들어간 직후 |  | 벌써 무너지기 시작했습니다. 뒤를 보지 말고 앞으로 뛰십시오. | It's already coming down. Don't look back. Run. |
| 들어간 직후 | 높음 | 벌써 무너지기 시작했어요. 뒤는 보지 말고 앞으로 뛰세요. | It's already coming down. Don't look back, just run. |

#### 반응로 제어실 (`route_core_defense`)

- 화면: 방 한가운데에 덮개 없이 빛나는 코어(세로로 선 기둥 모양 장치)와 그 체력 막대. 양쪽에서 경비가 몰려와 코어를 공격한다. 코어가 부서지면 실패한다.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 반응로 제어실 | Reactor Control |
| 설명 |  | 시설 한가운데의 반응로 제어실. 덮개도 없는 코어가 방 중앙에서 돌아간다. | The reactor control room, dead center in the facility. The core runs in the middle of the room, completely exposed. |
| 카드 속 한마디 |  | 경비가 가운데 코어로 몰려듭니다. 코어가 부서지면 우리도 여기서 못 나갑니다. | The guards all go for the core in the middle. If it breaks, we're not getting out of here. |
| 카드 속 한마디 | 높음 | 경비가 전부 가운데 코어로 몰려드네요. 코어가 부서지면 우리도 여기서 못 나가요. | They all go for the core in the middle. If that breaks, neither of us gets out. |
| 들어간 직후 |  | 경비가 코어를 부수러 옵니다. 코어 옆에 붙은 경비부터 잡으십시오. | They're coming to break the core. Take out whoever's closest to it first. |
| 들어간 직후 | 높음 | 경비가 코어를 부수러 와요. 코어 옆에 붙은 경비부터 잡으세요. | They're here to break the core. Get whoever's closest to it first. |

#### 감시 회랑 (`route_scanner_sweep`)

- 화면: 천장 레일을 따라 스캔 장비가 오가며 빛 줄기를 아래로 쏜다. 벽에 움푹 파인 칸이 여러 개 있고 칸마다 파란 띠가 칠해져 있다. 칸에 들어가 아래 키를 누르면 숨는다.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 감시 회랑 | Surveillance Corridor |
| 설명 |  | 천장 레일을 따라 스캔 장비가 오가는 통로. 벽에 정비용 대피 칸이 파여 있다. | A passage where a scanner runs along a ceiling rail. Maintenance alcoves are cut into the wall. |
| 카드 속 한마디 |  | 스캔 빔이 통로를 계속 훑습니다. 벽 쪽 칸에 숨었다가, 빔이 지나가면 다음 칸으로 가십시오. | A scan beam keeps sweeping the passage. Hide in an alcove, let it pass, then move to the next one. |
| 카드 속 한마디 | 높음 | 스캔 빔이 통로를 계속 훑어요. 벽 쪽 칸에 숨었다가, 빔이 지나가면 다음 칸으로 가세요. | The scan beam keeps coming through. Duck into an alcove, let it pass, then go for the next one. |
| 들어간 직후 |  | 빔이 오면 파란 띠가 있는 칸에 숨고, 지나가면 다음 칸까지 뛰십시오. 빔에 맞으면 체력이 깎입니다. | When the beam comes, hide in an alcove with a blue stripe. Once it's past, run to the next. The beam hurts. |
| 들어간 직후 | 높음 | 빔이 오면 파란 띠가 있는 칸에 숨고, 지나가면 다음 칸까지 뛰세요. 빔에 맞으면 체력이 깎여요. | When the beam comes, get in an alcove with a blue stripe. Once it's past, run for the next one. That beam hurts. |

#### 저지선 (`route_holdout`)

- 화면: 가운데에 차량으로 쌓은 바리케이드가 몇 개 있고 양쪽 문에서 경비가 들어온다. 벽 포탑이 쏘면 바리케이드가 부서진다. 경비를 전부 쓰러뜨려야 문이 열린다.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 저지선 | The Barricade |
| 설명 |  | 침입이 들켜 봉쇄된 통제 구역. 방 한가운데에 철제 바리케이드가 서 있다. | A restricted sector, locked down after the break-in was discovered. A steel barricade stands in the middle of the room. |
| 카드 속 한마디 |  | 양쪽에서 경비가 옵니다. 바리케이드 뒤에 숨었다가 쏘고, 다시 숨으십시오. | Guards are coming from both sides. Hide behind the barricade, shoot, then hide again. |
| 카드 속 한마디 | 높음 | 양쪽에서 경비가 와요. 바리케이드 뒤에 숨었다가 쏘고, 다시 숨으세요. | You'll have guards on both sides. Duck behind the barricade, shoot, duck again. |
| 들어간 직후 |  | 문이 잠겼습니다. 경비를 전부 정리해야 열립니다. 바리케이드는 포탑에 맞으면 부서집니다. | The doors stay locked until every guard is down. That barricade will break if the turrets hit it. |
| 들어간 직후 | 높음 | 문이 잠겼어요. 경비를 전부 정리해야 열리고, 바리케이드는 포탑에 맞으면 부서지니까 아껴 쓰세요. | Doors stay locked till every guard's down. The turrets will chew through that barricade, so make it last. |

#### 핵심 회수 (`route_core_recovery`)

- 화면: 시설의 케이블이 모두 모이는 한 화면짜리 방. 가운데 위에 해진 큰 두건이 케이블에 매달려 있고, 천장에서 정비 팔 둘이 내려온다. 이 방에서 '?'와 마지막으로 싸운다. 싸우는 동안의 말은 `rival.md` 5절에 있다.

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 핵심 회수 | Drive Recovery |
| 설명 |  | 시설의 심장부. 드라이브는 여기에 있다. | The heart of the facility. The drive is here. |
| 카드 속 한마디 |  | 안에 신호가 둘 있습니다. 하나는 드라이브고, 하나는 우리를 따라오던 그 신호입니다. | There are two signals inside. One is the drive. The other is the one that's been following us. |
| 들어간 직후 |  | 드라이브가 이 앞에 있습니다. 그리고 누가 먼저 와 있습니다. | The drive's right ahead. And somebody got here first. |

#### 스토리 모드에서 바뀌는 카드 (`route_escape`)

스토리 모드에서만 비상 탈출로의 카드가 이 글로 바뀐다.

- 코드: `RouteData.gd` `STORY_OVERRIDES`

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 이름 |  | 최종 탈출 | Final Escape |
| 설명 |  | 임무를 마치고 시설 밖으로 나가는 비상 통로. | The emergency passage out of the facility, now that the job is done. |
| 카드 속 한마디 |  | 나가는 길입니다. 경비는 거의 없습니다. | This is the way out. Hardly any guards. |
| 카드 속 한마디 | 높음 | 나가는 길이에요. 경비는 거의 없네요. | This is our way out. Hardly anyone on guard. |

## 6. 추천 까닭

- 화자: VEIL
- 자리: VEIL 이 추천한 방을 골랐을 때 카드 아래에 하나가 무작위로 나온다.
- 화면: 지도 화면. 고른 방 카드에 위험도 막대 세 칸, 보상(경험치, 회복, 정찰), 별표와 '베일 추천'.
- 코드: `RouteData.gd` `REC_REASON` `REC_REASON_WARM`
- '위험으로 권할 수 없을 때'는 카드의 위험이 모두 같거나, 권하는 방의 위험이 까닭의 말과 맞지 않을 때다(`RouteData._pick_rec_reason`).

| 자리 | 조건 | KO | EN |
|---|---|---|---|
| 첫 방 ① |  | 처음이니 쉬운 쪽을 권하겠습니다. | We're just getting started, so I'd recommend the easier route. |
| 첫 방 ② |  | 이쪽이 제일 덜 위험합니다. | This one's the least dangerous. |
| 첫 방 ③ |  | 몸 풀기에는 이쪽이 낫습니다. | This one's better for a warm-up. |
| 많이 맞고 있을 때 ① |  | 방금 많이 맞으셨습니다. 이쪽이 그나마 덜 위험합니다. | You took a lot of hits back there. This one's a little less dangerous, at least. |
| 많이 맞고 있을 때 ② |  | 무리할 때가 아닙니다. 위험도가 낮은 쪽으로 골랐습니다. | This isn't the time to push it. I picked the lower-risk route. |
| 많이 맞고 있을 때 ③ |  | 이번에는 쉬어 가는 셈 치십시오. 덜 위험한 쪽입니다. | Call this one a breather. It's the safer route. |
| 체력이 깎였을 때 ① |  | 체력이 깎여 있습니다. 이 길을 지나면 한 칸 찹니다. | You're hurt. Get through this one and you'll have a heart back. |
| 체력이 깎였을 때 ② |  | 지금 체력으로는 다음이 걱정됩니다. 채울 수 있는 길로 가십시오. | With the health you've got, I'm worried about what's next. Take the route that patches you up. |
| 체력이 깎였을 때 ③ |  | 이쪽을 지나면 체력이 한 칸 채워집니다. | Go this way and you'll get one heart back. |
| 잘하고 있을 때 ① |  | 지금 실력이면 험한 길도 됩니다. 여기가 얻는 것도 많습니다. | You're doing well enough to take a rough one. There's more to gain here, too. |
| 잘하고 있을 때 ② |  | 쉬운 길은 이제 심심하실 겁니다. 이쪽이 경험치를 더 줍니다. | The easy ones must be getting dull. This one pays more XP. |
| 잘하고 있을 때 ③ |  | 위험한 만큼 경험치가 많습니다. 지금이면 해 볼 만합니다. | It's dangerous, and it pays like it. Right now I think you can handle it. |
| 보통 ① |  | 이쪽을 권하겠습니다. 위험도가 중간쯤 됩니다. | I'd recommend this one. The risk's about average. |
| 보통 ② |  | 무난하게 가려면 이쪽입니다. | This route is a solid choice. |
| 보통 ③ |  | 저라면 이쪽으로 가겠습니다. | If it were me, I'd go this way. |
| 위험으로 권할 수 없을 때, 경험치 방 ① |  | 이쪽 보상은 경험치입니다. 레벨을 미리 올려 두면 나중에 편합니다. | The reward here is XP. Level up early and things get easier later. |
| 위험으로 권할 수 없을 때, 경험치 방 ② |  | 갈수록 적이 강해집니다. 경험치를 챙길 수 있는 쪽으로 가십시오. | The enemies only get tougher from here. Go where you can earn XP. |
| 위험으로 권할 수 없을 때, 경험치 방 ③ |  | 저라면 이쪽으로 가겠습니다. | If it were me, I'd go this way. |
| 위험으로 권할 수 없을 때, 정찰 방 |  | 이쪽을 정찰해 두면, 다음에는 제가 숨은 보급품까지 표시할 수 있습니다. | Scout this one, and next time I can mark the hidden supplies too. |
| 위험으로 권할 수 없을 때, 회복 방 |  | 여기서는 다치셔도 나올 때 체력이 한 칸 찹니다. | Even if you get hurt in here, you'll have a heart back on the way out. |
| 많이 맞고 있을 때 ① | 높음 | 방금 많이 맞으셨잖아요. 이쪽이 그나마 덜 위험해요. | You got hit a lot back there. This one's at least a little kinder. |
| 많이 맞고 있을 때 ② | 높음 | 무리할 때가 아니라서, 덜 위험한 쪽으로 골랐어요. | Not the time to push it. I picked you a safer one. |
| 많이 맞고 있을 때 ③ | 높음 | 이번엔 쉬어 가는 셈 치죠. 덜 위험한 쪽이에요. | Let's call this one a breather. It's the safer route. |
| 체력이 깎였을 때 ① | 높음 | 체력이 깎여 있네요. 이 길을 지나면 한 칸 차요. | You're hurt. Get through here and you'll have a heart back. |
| 체력이 깎였을 때 ② | 높음 | 지금 체력으로는 다음이 걱정돼요. 채울 수 있는 길로 가시죠. | I don't like your odds with health that low. Let's take the one that patches you up. |
| 체력이 깎였을 때 ③ | 높음 | 이쪽을 지나면 체력이 한 칸 채워져요. | Go this way and you'll get a heart back. |
| 잘하고 있을 때 ① | 높음 | 지금 실력이면 험한 길도 돼요. 여기가 얻는 것도 많고요. | You're good enough for a rough one. There's more to gain here, too. |
| 잘하고 있을 때 ② | 높음 | 쉬운 길은 이제 심심하실걸요. 이쪽이 경험치를 더 줘요. | You'd be bored on the easy one. This pays more XP. |
| 잘하고 있을 때 ③ | 높음 | 위험하긴 한데 경험치가 많아요. 지금이면 해 볼 만하죠. | Dangerous, and it pays like it. I think you can take it right now. |
| 보통 ① | 높음 | 이쪽을 권할게요. 위험도가 중간쯤 돼요. | I'd go with this one. Not too risky, not too easy. |
| 보통 ② | 높음 | 무난하게 가려면 이쪽이에요. | You can't go wrong with this one. |
| 보통 ③ | 높음 | 저라면 이쪽부터 가요. | If it were me, I'd start with this one. |
| 위험으로 권할 수 없을 때, 경험치 방 ① | 높음 | 이쪽 보상은 경험치예요. 레벨을 미리 올려 두면 나중에 편합니다. | The reward here's XP. Level up early and things get easier later. |
| 위험으로 권할 수 없을 때, 경험치 방 ② | 높음 | 갈수록 적이 강해지네요. 경험치를 챙길 수 있는 쪽으로 가세요. | The enemies keep getting tougher. Go for the one where you can earn XP. |
| 위험으로 권할 수 없을 때, 경험치 방 ③ | 높음 | 저라면 이쪽부터 가요. | If it were me, I'd start with this one. |
| 위험으로 권할 수 없을 때, 정찰 방 | 높음 | 이쪽을 정찰해 두면, 다음에는 제가 숨은 보급품까지 표시할 수 있어요. | Scout this one and I can mark the hidden supplies next time, too. |
| 위험으로 권할 수 없을 때, 회복 방 | 높음 | 여기서는 다치셔도 나올 때 체력이 한 칸 차요. | Get hurt in here and you'll still pick up a heart on the way out. |

## 7. 지도 화면의 고정 문구

- 화자: 시스템
- 자리: 방을 고르는 지도 화면의 이름표와 안내.
- 코드: `RouteMap.gd` `_build_header` `_build_map` `_build_foot` `_refresh_hint` `_fill_panel` `_add_skill` `_add_voices` `_SKILL_DISPLAY` `_ENEMY_DISPLAY`

| 자리 | KO | EN |
|---|---|---|
| 제목 | 루트 선택 | Choose a Route |
| 장치 다섯 칸의 이름(맡긴 것은 찬 마름모, 끊은 것은 금이 간 빈 마름모. 하나라도 정한 다음부터) | 맡긴 장치 | Entrusted devices |
| 막 2와 막 3의 첫 지도에서 한 번씩 | 맡긴 장치가 많은지⏎끊은 장치가 많은지에 따라 결말이 달라집니다. | The ending depends on whether you⏎entrust more devices than you cut. |
| 도전방 표시 | 도전 | Challenge |
| 지금 있는 방 | 현재 위치 | Here |
| 키보드 안내 | ←/→ : 이동   ENTER : 선택 | ←/→ : Move   ENTER : Select |
| 패드 안내 | D-Pad/스틱 : 이동   A : 선택 | D-Pad/Stick : Move   A : Select |
| 위험도 칸 | 위험 | Risk |
| 위험도가 높을 때 | 고위험 | High risk |
| 위험도가 높을 때 설명 | 적이 더 자주 쏘지만, 쓰러뜨리면 경험치를 더 줍니다. | Enemies fire more often, but each kill gives more XP. |
| 보상 칸 | 보상 | Reward |
| 보상 이름 | 경험치 | XP |
| 보상 이름 | 회복 | Health |
| 보상 이름 | 정찰 | Recon |
| 도전방의 보상 설명 | 제한 시간 안에 나오면 경험치를 더 받습니다. | Get out within the time limit to earn extra XP. |
| 회복 설명 | 클리어하면 체력을 한 칸 회복합니다. 체력이 가득하면 대신 경험치를 받습니다. | Clear it to get one heart back. At full health you get XP instead. |
| 정찰 설명 | 클리어하면 다음 스테이지에서 숨은 레버와 보급품이 표시됩니다. | Clear it to mark hidden levers and supplies in the next stage. |
| 적 칸, 그 방에 나오는 적의 그림 앞 | 적 | Enemies |

| 스킬과 적 | KO | EN |
|---|---|---|
| explosive | 폭발물 | Explosives |
| barrier | 방어막 | Barrier |
| glide | 활강 | Glide |
| fire_boost | 사격 강화 | Firepower |
| multishot | 세 갈래 사격 | Triple Shot |
| shield | 방패병 | Shield Guard |
| sniper | 저격수 | Sniper |
| drone | 드론 | Drone |
| bomber | 자폭병 | Bomber |
| patrol | 정찰병 | Patrol Guard |

브리핑 화면의 이름표와 안내도 여기 적는다.

| 자리 | KO | EN |
|---|---|---|
| 오른쪽 아래 그림의 이름표 | 목표: 핵심 데이터 | Objective: data drive |
| 키보드 안내 | SPACE : 계속 | SPACE : Continue |
| 패드 안내 | A : 계속 | A : Continue |

## 실은 글자열 수

| 소스 | 글자열 |
|---|---|
| `Briefing.gd` | 5 |
| `RouteData.gd` | 232 |
| `RouteMap.gd` | 30 |
| `VeilDialogue.gd` | 107 |
| `maps/MapsElectrical.gd` | 6 |
| `maps/MapsEscape.gd` | 17 |
| `maps/MapsFacility.gd` | 4 |
| `maps/MapsGarage.gd` | 2 |
| `maps/MapsHazard.gd` | 2 |
| `maps/MapsOutskirts.gd` | 5 |
| `maps/MapsSubway.gd` | 2 |
| `maps/MapsWarehouse.gd` | 5 |
| `maps/MapsWater.gd` | 9 |
| 합계 | 426 |
