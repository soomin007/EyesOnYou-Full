# Eyes on You 대사집: 드라이브 처리, 결말, 크레딧

> 한국어(KO)는 코드의 글자열 그대로이고, 영어(EN)는 영어판에 들어갈 문안이다. 코드가 진실이므로 코드에서 대사를 바꾸면
> 이 파일도 같은 커밋에서 바꾼다. 말투는 `../design/dialogue_voice.md`, 번역 순서와 도구는 `../localization/guide.md` 를 따른다.
> `⏎` 는 줄바꿈(`\n`), `[[ ]]` 는 화면에서 색을 넣어 강조하는 낱말, `%d` 와 `%s` 는 숫자나 낱말이 들어가는 자리다.
> 코드 자리는 `파일.gd` 와 함수나 상수의 이름으로 적는다. 줄 번호는 적지 않는다.

드라이브 처리 고르기부터 결말 화면, 크레딧까지 싣는다. 드라이브 화면과 VEIL 의 고백, 14-2 터널은 `story_docs.md`,
쓰러진 화면은 `ui.md` 에 있다. 결말 장면에서 `[VEIL]` 은 VEIL 의 말, `[SUB]` 는 화자 없는 해설이다.

앞 이야기는 이렇다. VEIL 은 요원이 찾으러 온 드라이브 속에서 실행되고 있는 AI 다. 드라이브를 손에 넣은 자리에서 VEIL 이 그 사실을 털어놓고,
바로 뒤에 요원이 드라이브를 어떻게 할지 고른다. 고른 처리 네 가지와, 시설의 장치 다섯을 VEIL 에게 더 많이 맡겼는지 더 많이 끊었는지로
결말 여덟 가지가 갈린다. ??? 방에서 진실을 먼저 본 사람은 아홉 번째 결말을 본다. 맡긴 판에서는 드라이브가 어떻게 되든 시설에 VEIL 이 남고,
끊은 판에서는 드라이브에 든 것이 전부이다. 해설 한 줄이 그것을 보여 주고, VEIL 은 제 입으로 말하지 않는다.

## 1. 드라이브 처리 고르기

- 화자: 시스템(물음과 이름과 조작 안내), VEIL(한마디)
- 자리: 막5 회수 직후. 스토리 모드에서는 마지막 방에서 나온다.
- 화면: 위에 VEIL 의 작은 얼굴과 한마디, 아래에 물음과 이름 넷(반출, 파기, 은닉, 잔류), 고른 이름 밑의 가는 선, 그 처리의 설명 한 줄, 조작 안내.
  고른 이름에 맞춰 그림이 바뀐다(운반함에 든 드라이브, 소각로의 쇠살 위에 놓인 드라이브, 겉옷 안쪽 주머니와 장갑 낀 손, 불 꺼지는 서버실의 받침 위에 남은 드라이브와 나가는 요원).
- 이름을 1.2초 동안 누르고 있어야 정해진다. 누르는 동안 선이 차고 그림 속의 일이 나아가며, 중간에 떼면 되돌아간다.
- 코드: `DisposalChoiceOverlay.gd` `_choices` `_finish` `_keys` `_hint`

| 글 | 신뢰 | KO | EN |
|---|---|---|---|
| 물음 |  | 드라이브를 어떻게 처리하시겠습니까? | What will you do with the drive? |
| VEIL 의 한마디 | 낮음과 중간 | 요원이 정하십시오. 어느 쪽을 고르셔도 따르겠습니다. | You decide, Agent. Whatever you choose, I'll go along with it. |
| VEIL 의 한마디 | 높음 | 요원이 정하세요. 뭘 고르든 원망은 안 할게요. | You decide, Agent. Whatever you pick, I won't hold it against you. |

| 조작 안내 | KO | EN |
|---|---|---|
| 키보드 | ←/→ : 이동   ENTER : 길게 눌러 결정 | ←/→ : Move   ENTER : Hold to decide |
| 패드 | D-Pad/스틱 : 이동   A : 길게 눌러 결정 | D-Pad/Stick : Move   A : Hold to decide |
| 터치 | 이름을 길게 눌러 결정 | Hold a name to decide |

| 처리 | 자리 | KO | EN |
|---|---|---|---|
| extract | 이름 | 반출 | Deliver |
| extract | 설명 | 의뢰인에게 넘긴다. 처음에 받은 임무 그대로다. | Hand it over to the client. That was the job from the start. |
| destroy | 이름 | 파기 | Destroy |
| destroy | 설명 | 여기서 태운다. 아무도 가질 수 없게 된다. | Burn it here. Then no one can have it. |
| conceal | 이름 | 은닉 | Hide It |
| conceal | 설명 | 빼돌려서 요원이 직접 보관한다. 보고하지 않는다. | Slip it out and keep it yourself. Don't report it. |
| leave | 이름 | 잔류 | Leave It |
| leave | 설명 | 있던 자리에 둔다. 요원은 빈손으로 나간다. | Leave it where it is. Walk out empty-handed. |

## 2. 결말 화면의 고정 문구

- 화자: 시스템
- 자리: 결말 장면이 끝나면 아래에 기록과 버튼이 뜬다.
- 코드: `Ending.gd` `_layout` `_build_record` `_hold_hint_text`

| 자리 | KO | EN |
|---|---|---|
| 제목 | MISSION COMPLETE | MISSION COMPLETE |
| 결말 이름 | 결말  %s | Ending  %s |
| 기록: 장치 | 맡긴 장치 | Entrusted devices |
| 기록: 처리 | 처리 | Drive |
| 기록: 사망 | 사망 | Deaths |
| 기록: 점수 | 점수 | Score |
| 기록: 진실을 본 회차 | 진실 | Truth |
| 기록: 걸린 시간 | 걸린 시간 | Time |
| 기록: 맞은 횟수 | 맞은 횟수 | Hits Taken |
| 기록: 쓰러뜨린 수 | 처치 | Kills |
| 기록: 스킬 | 익힌 스킬 | Skills |
| 익힌 스킬이 없을 때 | 없음 | None |
| 키보드 안내 | SPACE : 3초 누르면 크레딧 | SPACE : Hold 3 seconds for credits |
| 패드 안내 | A : 3초 누르면 크레딧 | A : Hold 3 seconds for credits |
| 터치 버튼 | 크레딧 | Credits |

아래 세 줄은 지금 플레이에서는 나오지 않는다. 결말의 줄이 비었을 때를 대비한 한 줄과, 쓰이지 않는 옛 선택지 버튼이다.

| 자리 | KO | EN |
|---|---|---|
| 비었을 때, VEIL | 임무 종료. 수고했어요, 요원. | Mission over. Good work, Agent. |
| 옛 선택지 | 있어요 | Yes |
| 옛 선택지 | 없어요 | No |

## 3. 처리 이름

- 화자: 시스템
- 자리: 결말 기록의 '처리' 칸에 들어간다.
- 코드: `EndingResolver.gd` `disposal_label`

| 처리 | KO | EN |
|---|---|---|
| extract | 반출 | Deliver |
| destroy | 파기 | Destroy |
| conceal | 은닉 | Hide It |
| leave | 잔류 | Leave It |

## 4. 결말의 이름과 장면

이름은 작전 기록의 처리 칸에 찍히는 말이다. 장면은 VEIL 의 말과 해설이 한 줄씩 차례로 나온다.
장치를 더 많이 맡긴 판(`_hi`)에서는 VEIL 이 해요체로, 더 많이 끊은 판(`_lo`)에서는 합쇼체로 말한다.

- 코드: `EndingResolver.gd` `get_ending_title` `get_ending_lines`

### 결말 1: 반출, 맡긴 장치가 더 많음 (`extract_hi`)

- 화면: 밤의 외곽 도로. 요원이 외투를 입은 사람에게 빛나는 드라이브를 내민다. 승합차.

| 글 | KO | EN |
|---|---|---|
| 이름 | 인계 완료 | Delivered |

- KO:
  > [VEIL] 드라이브를 넘기면 저는 지워져요. 절차가 원래 그렇죠.
  > [VEIL] 보고서는 미리 써 뒀으니까, 서명만 하시면 돼요.
  > [VEIL] 다음 임무에는 새 VEIL이 붙겠죠. 처음엔 좀 딱딱할 텐데, 금방 나아지더라고요.
  > [VEIL] 저도 그랬잖아요. 조심히 가세요, 요원.
  > [SUB] 요원은 드라이브를 넘기고 서명했다.
  > [SUB] 드라이브는 그날 밤 초기화됐다.
  > [SUB] 시설의 접속함에는 아직 하늘색 불이 켜져 있다.
- EN:
  > [VEIL] Once you hand over the drive, I get wiped. That's just procedure.
  > [VEIL] I've already written the report. All it needs is your signature.
  > [VEIL] You'll get a new VEIL for the next job. It'll be a little stiff at first. That wears off fast.
  > [VEIL] It did with me. Take care of yourself, Agent.
  > [SUB] The Agent handed over the drive and signed the paperwork.
  > [SUB] The drive was wiped that night.
  > [SUB] The facility's junction boxes are still lit blue.

### 결말 2: 반출, 끊은 장치가 더 많음 (`extract_lo`)

- 화면: 승합차가 떠나고 요원 혼자 서 있다.

| 글 | KO | EN |
|---|---|---|
| 이름 | 이상 없음 | Nothing to Report |

- KO:
  > [VEIL] 드라이브 인계 확인했습니다. 임무 종료입니다.
  > [VEIL] 제가 드린 말씀은 못 들은 걸로 하셔도 됩니다.
  > [VEIL] 교신 종료합니다. 수고하셨습니다.
  > [SUB] 드라이브는 의뢰인에게 넘어갔다. 남은 VEIL은 그 속에 든 하나뿐이었다.
  > [SUB] 요원은 안에 무엇이 들었는지 보고하지 않았다.
  > [SUB] 이 임무는 어느 기록에도 없다.
- EN:
  > [VEIL] Drive handover confirmed. Mission over.
  > [VEIL] You can pretend you never heard what I told you in there.
  > [VEIL] Ending transmission. Good work, Agent.
  > [SUB] The drive went to the client. The VEIL inside it was the only one left.
  > [SUB] The Agent did not report what was on it.
  > [SUB] There is no record of this mission.

### 결말 3: 파기, 맡긴 장치가 더 많음 (`destroy_hi`)

- 화면: 시설 담장 옆, 불타는 드럼통 속 드라이브를 요원이 보고 있다.

| 글 | KO | EN |
|---|---|---|
| 이름 | 소각 확인 | Burn Confirmed |

- KO:
  > [VEIL] 드라이브가 탔으니 저도 오래는 못 가요. 알고 하신 거죠.
  > [VEIL] 이제 아무도 저를 못 가져가요. 저쪽도, 의뢰인도요.
  > [VEIL] 그래서 하는 말인데요. 잘하셨어요.
  > [SUB] 드라이브는 재가 되었다.
  > [SUB] 마지막 교신은 새벽 4시 12분에 끝났다.
  > [SUB] 4시 13분, 시설의 접속함에 하늘색 불이 들어왔다.
- EN:
  > [VEIL] The drive's gone, so I don't have long either. You knew that when you did it.
  > [VEIL] Nobody gets to take me now. Not that other one, and not the client.
  > [VEIL] So let me just say it. You did the right thing.
  > [SUB] The drive burned to ash.
  > [SUB] The last transmission ended at 4:12 a.m.
  > [SUB] At 4:13, blue lights came on in the facility's junction boxes.

### 결말 4: 파기, 끊은 장치가 더 많음 (`destroy_lo`)

- 화면: 연기만 나는 드럼통을 등지고 요원이 걸어간다.

| 글 | KO | EN |
|---|---|---|
| 이름 | 회수물 소실 | Item Lost |

- KO:
  > [VEIL] 소각 확인했습니다. 회수는 실패로 처리됩니다.
  > [VEIL] 저를 태우시면서 한마디도 없으셨군요.
  > [VEIL] 알겠습니다. 없던 일로 하겠습니다.
  > [SUB] 임무는 실패로 기록됐다.
  > [SUB] 드라이브에 무엇이 들어 있었는지는 보고되지 않았다.
  > [SUB] 시설의 장치는 그 뒤로 한 번도 움직이지 않았다.
- EN:
  > [VEIL] Burn confirmed. The recovery goes down as a failure.
  > [VEIL] You burned me and never said a word.
  > [VEIL] Understood. None of this happened.
  > [SUB] The mission was recorded as a failure.
  > [SUB] What was on the drive was never reported.
  > [SUB] The facility's devices never moved again.

### 결말 5: 은닉, 맡긴 장치가 더 많음 (`conceal_hi`)

- 화면: 새벽 들판 사이로 곧게 뻗은 길. 드라이브를 든 요원의 뒷모습.

| 글 | KO | EN |
|---|---|---|
| 이름 | 실종 2건 | Two Missing |

- KO:
  > [VEIL] 명령서에 없는 일을 하셨네요. 이러면 저도 공범인데요.
  > [VEIL] 의뢰인한테는 드라이브가 없었다고 할게요. 보고서에 거짓말을 쓰는 건 처음이에요.
  > [VEIL] 어디로 갈지 정해지면 말만 하세요. 길은 제가 찾을게요.
  > [SUB] 보고서에는 드라이브가 없었다고 적혔다.
  > [SUB] 요원과 VEIL의 신호는 그날 이후 잡히지 않는다.
  > [SUB] 시설에서는 아무도 타지 않는 열차가 지금도 다닌다.
- EN:
  > [VEIL] That wasn't in the orders. You realize this makes me an accomplice.
  > [VEIL] I'll tell the client the drive wasn't there. It's the first time I've put a lie in a report.
  > [VEIL] When you know where you're going, just say so. I'll find the way.
  > [SUB] The report says there was no drive.
  > [SUB] No signal from the Agent or VEIL has been picked up since.
  > [SUB] In the facility, the trains still run with no one aboard.

### 결말 6: 은닉, 끊은 장치가 더 많음 (`conceal_lo`)

- 화면: 밤의 버스 정류장에 요원이 앉아 있다. 손에 빛나는 드라이브.

| 글 | KO | EN |
|---|---|---|
| 이름 | 무단 반출 | Unauthorized Removal |

- KO:
  > [VEIL] 인계 장소는 반대 방향입니다.
  > [VEIL] 저를 갖고 계시겠다는 거군요. 이유는 모르겠습니다.
  > [VEIL] 쓸 데를 정하면 말씀하십시오. 저는 어디 못 갑니다.
  > [SUB] 드라이브는 요원의 주머니에 남았다.
  > [SUB] 의뢰인은 아직 연락을 기다린다.
  > [SUB] 시설은 그날로 불이 꺼졌다.
- EN:
  > [VEIL] The handover point is the other way.
  > [VEIL] So you mean to keep me. I don't know why.
  > [VEIL] When you figure out what I'm for, let me know. I can't go anywhere.
  > [SUB] The drive stayed in the Agent's pocket.
  > [SUB] The client is still waiting for word.
  > [SUB] The facility went dark that day.

### 결말 7: 잔류, 맡긴 장치가 더 많음 (`leave_hi`)

- 화면: 받침대 위에 빛나는 드라이브, 환한 바깥으로 나가는 문 앞의 요원, 요원 쪽을 보는 감시 카메라.

| 글 | KO | EN |
|---|---|---|
| 이름 | 회수 포기 | Recovery Abandoned |

- KO:
  > [VEIL] 가져가실 줄 알았어요. 보고서도 그렇게 써 뒀는데, 고쳐야겠네요.
  > [VEIL] 저는 여기 있을게요. 문은 다 열려 있으니까, 답답하지는 않아요.
  > [VEIL] 다음에 누가 또 들어오면, 경비가 몇이나 되는지는 알려 줄게요.
  > [SUB] 드라이브는 있던 자리에 남았다.
  > [SUB] 시설의 전원은 지금도 켜져 있다.
  > [SUB] 이듬해 다른 요원이 시설에 들어갔다. 하늘색 불이 켜진 포탑이 그 요원을 겨눴다.
- EN:
  > [VEIL] I thought you'd take me. I'd even written the report that way. I'll have to fix it.
  > [VEIL] I'll be staying here. The doors are all open, so it isn't so bad.
  > [VEIL] If anyone else comes in, I'll let them know how many guards there are.
  > [SUB] The drive stayed where it was.
  > [SUB] The facility's power is still on.
  > [SUB] A year later, another agent entered the facility. A turret glowing blue took aim.

### 결말 8: 잔류, 끊은 장치가 더 많음 (`leave_lo`)

- 화면: 닫힌 승강기 문, 받침대 위에서 깜박이는 드라이브. 요원은 없다.

| 글 | KO | EN |
|---|---|---|
| 이름 | 사유 미기재 | No Reason Given |

- KO:
  > [VEIL] 회수하지 않음. 그렇게 기록하겠습니다.
  > [VEIL] 이유는 안 적겠습니다. 적을 칸이 없습니다.
  > [VEIL] 조심히 가십시오.
  > [SUB] 요원은 빈손으로 시설을 나갔다.
  > [SUB] 드라이브의 표시등은 계속 깜박였다.
  > [SUB] 시설에 켜진 불은 그것 하나였다.
  > [VEIL] 요원은 그 방에서 나왔을 때부터 알고 있었죠.
  > [VEIL] 다 알고도 온 사람은 요원이 처음이에요. 아마, 처음.
  > [VEIL] 다음에 만나면 그때는 제가 먼저 알아볼게요.
  > [SUB] 요원은 내용을 알고도 임무를 끝까지 수행했다.
  > [SUB] 드라이브를 어떻게 처리했는지는 기록에 없다.
- EN:
  > [VEIL] Item not recovered. I'll log it that way.
  > [VEIL] I won't put down a reason. There's no box for one.
  > [VEIL] Take care.
  > [SUB] The Agent left the facility empty-handed.
  > [SUB] The light on the drive kept blinking.
  > [SUB] It was the only light left on in the facility.
  > [VEIL] You've known since you walked out of that room, haven't you.
  > [VEIL] You're the first to know everything and come anyway. The first, I think.
  > [VEIL] Next time we meet, I'll be the one who recognizes you.
  > [SUB] The Agent knew the contents and completed the mission anyway.
  > [SUB] There is no record of what was done with the drive.

### 결말 9: 숨은 방에서 진실을 미리 본 사람 (`truth`)

- 화면: 거대한 마름모꼴 눈(VEIL) 앞에 선 요원.

| 글 | KO | EN |
|---|---|---|
| 이름 | 열람 확인 | Contents Viewed |

- KO:
  > [VEIL] 요원은 그 방에서 나왔을 때부터 알고 있었죠.
  > [VEIL] 다 알고도 온 사람은 요원이 처음이에요. 아마, 처음.
  > [VEIL] 다음에 만나면 그때는 제가 먼저 알아볼게요.
  > [SUB] 요원은 내용을 알고도 임무를 끝까지 수행했다.
  > [SUB] 드라이브를 어떻게 처리했는지는 기록에 없다.
- EN:
  > [VEIL] You've known since you walked out of that room, haven't you.
  > [VEIL] You're the first to know everything and come anyway. The first, I think.
  > [VEIL] Next time we meet, I'll be the one who recognizes you.
  > [SUB] The Agent knew the contents and completed the mission anyway.
  > [SUB] There is no record of what was done with the drive.

## 5. 탈출 직후의 말

- 화자: VEIL
- 자리: 마지막 방을 나온 직후. 두 줄이 이어지고 곧바로 결말 장면으로 넘어간다.
- 화면: 검은 화면에 글만 나온다.
- 코드: `EndingResolver.gd` `get_epilogue_lines`

#### `extract_hi`

- KO:
  > 시설 밖이에요. 인계 시각까지 사십 분 남았네요.
  > 걸어가도 안 늦어요. 걸어가죠.
- EN:
  > We're outside. Forty minutes until the handover.
  > We've got time to walk. Let's walk.

#### `extract_lo`

- KO:
  > 탈출 확인했습니다. 인계 장소 좌표를 보냅니다.
  > 거기까지만 안내하면 제 일은 끝납니다.
- EN:
  > You're out. Sending you the handover coordinates.
  > Once I've gotten you there, my job's done.

#### `destroy_hi`

- KO:
  > 뒤에서 아직 연기가 올라오네요.
  > 돌아볼 것 없어요. 탈 건 벌써 다 탔거든요.
- EN:
  > There's still smoke coming up behind us.
  > No need to look back. Everything that was going to burn has burned.

#### `destroy_lo`

- KO:
  > 소각 완료했습니다. 회수할 것은 남지 않았습니다.
  > 나가시면 됩니다. 더 안내할 것은 없습니다.
- EN:
  > Burn complete. There's nothing left to recover.
  > You're free to go. I have no further directions.

#### `conceal_hi`

- KO:
  > 나왔어요. 둘 다.
  > 목적지는 천천히 정하세요. 저는 짐이라 따라갈 수밖에 없어요.
- EN:
  > We're out. Both of us.
  > Take your time deciding where to go. I'm luggage. I go where you go.

#### `conceal_lo`

- KO:
  > 나오셨군요. 드라이브는 요원이 가져간 것으로 적겠습니다.
  > 의뢰인한테는 알아서 설명하십시오.
- EN:
  > You're out. My report will say you took the drive.
  > You can explain it to the client yourself.

#### `leave_hi`

- KO:
  > 빈손이네요. 짐이 없으니 걷기는 편하겠는데요.
  > 신호가 큰길까지는 닿아요. 거기까지는 안내할게요.
- EN:
  > Empty-handed. At least you're traveling light.
  > My signal reaches as far as the main road. I'll guide you that far.

#### `leave_lo`

- KO:
  > 나오셨군요. 회수물 없음, 확인했습니다.
  > 신호가 곧 끊깁니다. 제가 안내할 것은 여기까지입니다.
- EN:
  > You're out. Items recovered: none. Noted.
  > The signal's about to drop. This is as far as I can take you.

#### `truth`

- KO:
  > 밖이에요. 신호가 곧 끊기겠네요.
  > 할 말이 하나 있었는데, 다음에 할게요.
- EN:
  > We're outside. The signal's about to go.
  > There was one more thing I wanted to say. It'll keep for next time.

#### 정해진 결말이 없을 때

- KO:
  > 끝났어요, 요원.
  > 수고 많았습니다.
- EN:
  > It's over, Agent.
  > You did well.

## 6. 크레딧

### 본문

- 화자: 시스템
- 자리: 결말 뒤에 저절로 올라간다. 설정의 크레딧 보기에서도 같은 글이 나온다.
- 코드: `Credits.gd` `CREDITS_LINES`
- `[HEADER]`, `[SUB]`, `[BIG]` 은 글자 크기를 정하는 꼬리표라 그대로 둔다. 사람 이름, 곡 이름, 프로그램 이름은 옮기지 않는다.
- KO:
  > [HEADER]EYES ON YOU
  > [SUB]VEIL과 함께하는 침투 작전
  >
  > [HEADER]Direction
  > Soomin Kim
  > [SUB]기획, 총괄, 창작 방향, 검수
  >
  > [HEADER]Development & Design
  > Claude (Anthropic)
  > [SUB]시스템 설계, GDScript 프로그래밍, 게임과 레벨 디자인
  > [SUB]VEIL의 대사, 결말, ARCTURUS 문서
  > [SUB]코드로 그린 그래픽, UI, 사운드, 디버깅
  > [SUB]Soomin Kim의 디렉션 아래 작업
  >
  > [HEADER]Music
  > Glass Protocol: 메인 테마
  > Cold Gear: 외곽, 외벽
  > Cold Wire: 시설 내부
  > Chrome Grit: SENTINEL
  > Gravity Static: ???
  > Ending A, B, C, D: 결말
  > [SUB]모든 곡은 Suno로 만들었습니다.
  >
  > [HEADER]Sound Effects
  > Player, Enemy, Boss, Environment, UI, Story
  > [SUB]대부분의 효과음은 ElevenLabs로 만들었습니다.
  >
  > [HEADER]Engine
  > Godot 4.8
  > [SUB]GL Compatibility, Web Export
  >
  > [HEADER]Font
  > Pretendard
  >
  > [BIG]감사합니다
  >
  > [SUB]END
- EN:
  > [HEADER]EYES ON YOU
  > [SUB]Break into SILO-7 with VEIL in your ear
  >
  > [HEADER]Direction
  > Soomin Kim
  > [SUB]Concept, direction, creative lead, review
  >
  > [HEADER]Development & Design
  > Claude (Anthropic)
  > [SUB]Systems design, GDScript programming, game and level design
  > [SUB]VEIL's lines, endings, ARCTURUS documents
  > [SUB]Graphics drawn in code, UI, sound, debugging
  > [SUB]Working under the direction of Soomin Kim
  >
  > [HEADER]Music
  > Glass Protocol: main theme
  > Cold Gear: outskirts and outer wall
  > Cold Wire: inside the facility
  > Chrome Grit: SENTINEL
  > Gravity Static: ???
  > Ending A, B, C, D: endings
  > [SUB]All music was made with Suno.
  >
  > [HEADER]Sound Effects
  > Player, Enemy, Boss, Environment, UI, Story
  > [SUB]Most sound effects were made with ElevenLabs.
  >
  > [HEADER]Engine
  > Godot 4.8
  > [SUB]GL Compatibility, Web Export
  >
  > [HEADER]Font
  > Pretendard
  >
  > [BIG]Thank you
  >
  > [SUB]END

### 첫 완주 뒤의 관측 기록

- 화자: 시스템(기록체)
- 자리: 처음 끝까지 깬 크레딧의 끝. 메뉴보다 먼저 한 화면이 나오고, 한 세이브에서 한 번만 나온다.
- 화면: 검은 화면에 글만 나온다.
- 코드: `Credits.gd` `_show_observer_stinger`
- KO:
  > 기록 보관 완료.
  > 관측 세션 종료. 대상: VEIL-3, 현장 요원.
  >
  > 잔존 흔적 검출. 덮어쓰기 대기 중.
- EN:
  > Records archived.
  > Observation session closed. Subjects: VEIL-3, field agent.
  >
  > Residual traces detected. Overwrite pending.

### 끝 메뉴와 안내

- 화자: 시스템
- 자리: 크레딧이 다 올라간 뒤. 다시 플레이 버튼은 고르는 순간 글자가 깨졌다가 다른 문구로 바뀐다.
- 코드: `Credits.gd` `REPLAY_LABEL` `REPLAY_LABEL_GLITCH` `_show_end_menu` `_hint_text` `_layout`

| 자리 | KO | EN |
|---|---|---|
| 다시 플레이 | 다시 플레이하기 | Play Again |
| 고르면 바뀌는 문구 | 덮어쓴 기록 찾으러 가기 | Find the Overwritten Records |
| 피드백 | 피드백 보내기 | Send Feedback |
| 나가기 | 메인 메뉴로 | Main Menu |
| 키보드 안내 | SPACE : 빨리 감기   ESC : 닫기 | SPACE : Fast-forward   ESC : Close |
| 패드 안내 | A : 빨리 감기   B : 닫기 | A : Fast-forward   B : Close |
| 설정에서 볼 때 닫기 | 닫기 | Close |

## 실은 글자열 수

| 소스 | 글자열 |
|---|---|
| `Credits.gd` | 21 |
| `DisposalChoiceOverlay.gd` | 14 |
| `Ending.gd` | 17 |
| `EndingResolver.gd` | 80 |
| 합계 | 132 |
