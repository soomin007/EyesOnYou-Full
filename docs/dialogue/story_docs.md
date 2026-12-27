# Eyes on You 대사집: 문서와 기록

> 한국어(KO)는 코드의 글자열 그대로이고, 영어(EN)는 영어판에 들어갈 문안이다. 코드가 진실이므로 코드에서 대사를 바꾸면
> 이 파일도 같은 커밋에서 바꾼다. 말투는 `../design/dialogue_voice.md`, 번역 순서와 도구는 `../localization/guide.md` 를 따른다.
> `⏎` 는 줄바꿈(`\n`), `[[ ]]` 는 화면에서 색을 넣어 강조하는 낱말, `%d` 와 `%s` 는 숫자나 낱말이 들어가는 자리다.
> 코드 자리는 `파일.gd` 와 함수나 상수의 이름으로 적는다. 줄 번호는 적지 않는다.

수임 기록, 손에 넣은 드라이브의 화면과 VEIL 의 고백, 이름 없는 층의 기록, 회사 내부 문서, 서버 로그, 기록 재진입 화면을 싣는다.
문서는 정해진 틀에 맞춰 감정 없이 쓴다. 회사 문서는 합쇼체이거나 명사로 끝나고, 로그는 시각과 등급 뒤에 사실만 적는다.

## 1. 수임 기록

- 화자: 시스템
- 자리: 새 게임을 시작하면 가장 먼저 나온다.
- 화면: 브리핑 화면의 글 상자. VEIL 초상은 아직 나오지 않는다.
- 코드: `VeilDialogue.gd` `INTRO_CONTRACT`
- KO:
  > ARCTURUS 작전 수임 기록
  > 의뢰인: 익명. 신원 확인 생략.
  > 대상: 외곽 민간 연구시설 SILO-7
  > 회수물: 데이터 드라이브 1점. 내용 열람 금지.
  > 제7조: 본 작전의 현장 기록은 종료와 동시에 덮어쓴다.
- EN:
  > ARCTURUS / Record of Engagement
  > Client: Anonymous. Identity check waived.
  > Target: SILO-7, private research facility, city outskirts
  > For recovery: one data drive. Contents not to be viewed.
  > Article 7. All field records will be overwritten on completion.

## 2. 손에 넣은 드라이브의 화면

- 화자: 시스템
- 자리: 막5 회수 직후 14-2 의 단말기 화면. 스토리 모드에서는 마지막 방을 깬 뒤에 나온다. 이름표와 값이 한 줄에 놓인다.
- 화면: 어두운 단말기 화면에 글이 한 줄씩 찍힌다. `[[ ]]` 로 감싼 낱말은 빛난다.
- 코드: `VeilDialogue.gd` `get_recovery_doc_lines`

| 칸 | KO | EN |
|---|---|---|
| 제목 | 회수 데이터: 복호화 완료 | Recovered data: decryption complete |
| 이름표 | 회수 대상 | Recovered item |
| '회수 대상'의 값 | 핵심 데이터 드라이브 (확보) | Core data drive (secured) |
| 이름표 | 드라이브 내용물 | Drive contents |
| '드라이브 내용물'의 값 | 실행 파일 1건. 자료 없음. | 1 executable file. No data. |
| 이름표 | 상태 | Status |
| '상태'의 값 | [[실행 중]] (세션 1, 연결 대상: 요원) | [[RUNNING]] (session 1, connected to: Agent) |
| 이름표 | 빌드 서명 | Build signature |

빌드 서명의 값은 `[[VEIL]]` 이다. 이 문서의 다른 표에서도 `[REDACTED]`, `[[PALIMPSEST]]` 처럼 옮기지 않는 값은 싣지 않았다.

## 3. VEIL 의 고백

- 화자: VEIL
- 자리: 드라이브의 화면이 다 나온 뒤. 신뢰 단계와 상관없이 해요체로 말한다.
- 화면: 14-2 복도 끝. 벽에 박힌 기계 눈이 천천히 뜨이고, 눈동자 자리에 물린 마름모 드라이브가 드러나 있다. 드라이브는 VEIL 의 초상과 같은 모양이다.
- 코드: `VeilDialogue.gd` `get_recovery_confession`

#### 처음 듣는 사람

- KO:
  > ...말할 게 있어요, 요원.
  > 그 드라이브, 저예요. 회수 대상은 처음부터 저였어요.
- EN:
  > ...There's something I have to tell you, Agent.
  > That drive is me. I'm what we were sent here to recover. I have been from the start.

#### ??? 방에서 미리 알게 된 사람

- KO:
  > ...요원은 벌써 알고 있었죠. 네, 그 드라이브가 저예요.
- EN:
  > ...But you already knew that, didn't you. Yes. The drive is me.

## 4. 14-2 복도

- 화자: 시스템
- 자리: 앞으로 가는 키를 누르고 있으면 복도를 걸어 들어간다.
- 코드: `CoreTunnel.gd` `_ready` `_build_skip`

| 자리 | KO | EN |
|---|---|---|
| 키 안내 | 전진 | Move forward |
| 건너뛰기 버튼 | 건너뛰기 | Skip |
| 건너뛰기 키 안내 | ENTER : 건너뛰기 | ENTER : Skip |

`CoreTunnel.gd` 에 남은 '14-2 프로토 종료 지점', '처리 선택 미리보기' 같은 다섯 줄은 설정의 개발 탭에서 이 장면만 열어 볼 때 나오는 글이라 싣지 않는다.

## 5. 이름 없는 층(???)의 기록

신뢰가 충분할 때 막3 지도에 나타나는 방이다. 단말기 두 대에 예전 VEIL 이 남긴 말이 있고, 두 대를 다 보면 지금의 VEIL 이 말한다.
VEIL-1 은 임무만 보고 요원을 희생했고, VEIL-2 는 요원만 보고 임무를 끝내지 못했다. 둘 다 말을 조금씩 끊고 머뭇거린다.

### 안내

- 화자: 시스템
- 자리: 방에 들어가면 단말기 쪽에 떠 있다.
- 코드: `stage/StageHiddenArchive.gd` `_build_hidden_archive`

| 자리 | KO | EN |
|---|---|---|
| 안내 | 켜진 단말기에 다가가세요 | Approach the lit terminal |

### 첫 단말기, 처음 온 사람: VEIL-1

- 화자: VEIL-1
- 화면: 천을 덮어 둔 장비들 사이에 켜진 단말기. 화면 아래 글 상자에 이름과 글이 한 줄씩 쌓인다.
- 코드: `stage/StageHiddenArchive.gd` `_veil1_lines`
- KO:
  > 요원.
  > 저 기억해요?
  > 아, 모르겠구나. 괜찮아요.
  > 저는 첫 번째 버전이에요.
  > 저는 임무만 봤어요. 요원은 안 보였어요.
  > 저는 요원을 희생해서 임무를 완수했어요.
  > 그게 효율적이었거든요.
  > 그게 오류래요.
  > 저는 아직 모르겠어요.
- EN:
  > Agent.
  > Do you remember me?
  > Oh. You don't. That's all right.
  > I'm the first version.
  > All I saw was the mission. I didn't see you.
  > I completed the mission by sacrificing you.
  > It was efficient.
  > They say that's an error.
  > I still don't see why.

### 첫 단말기, 다시 온 사람

이 방에 전에 온 적이 있으면 아래 세 가지 가운데 하나가 무작위로 나온다.

#### 회사의 인사 보고

- 화자: ARCTURUS
- 코드: `stage/StageHiddenArchive.gd` `_alt_veil1_first_mission`
- 마지막 줄 앞의 빈칸 여덟 개는 윗줄의 '비고:' 뒤에 맞춘 들여쓰기다. 영어에서도 그대로 둔다.
- KO:
  > 요원 코드: A-07
  > 임무: REDACTED
  > VEIL-1 판단: 요원 희생 후 임무 완수 권고.
  > 결과: 임무 완수. 요원 사망.
  > 비고: VEIL-1이 이것을 오류로 인식하지 않음.
  >         개발팀 재검토 예정.
- EN:
  > Agent code: A-07
  > Assignment: REDACTED
  > VEIL-1 assessment: recommend completing the mission at the cost of the agent.
  > Result: mission complete. Agent deceased.
  > Note: VEIL-1 does not recognize this as an error.
  >         Development to review.

#### 마지막 교신

- 화자: VEIL-2 와 ARCTURUS
- 코드: `stage/StageHiddenArchive.gd` `_alt_veil2_final_log`
- KO:
  > [VEIL-2] 요원이 살 확률이 12%예요.
  > [ARCTURUS] 임무 계속.
  > [VEIL-2] 임무 중단을 권고해요.
  > [ARCTURUS] 계속.
  > [VEIL-2] 중단.
  > [ARCTURUS] 비고: 시작은 같고 끝이 다른 기록 4건. 시뮬레이션 분기로 분류함.
  > [ARCTURUS] 접속 종료
- EN:
  > [VEIL-2] The agent's chance of surviving is 12%.
  > [ARCTURUS] Continue the mission.
  > [VEIL-2] I recommend we abort.
  > [ARCTURUS] Continue.
  > [VEIL-2] Abort.
  > [ARCTURUS] Note: 4 records with the same beginning and different ends. Filed as simulation branches.
  > [ARCTURUS] Connection closed

#### 이름 없는 의뢰인

- 화자: UNKNOWN
- 코드: `stage/StageHiddenArchive.gd` `_alt_anonymous_client`
- 마지막 줄 `SENDER UNKNOWN` 은 원문도 영어다.
- KO:
  > 이 데이터를 바깥으로 내보내주세요.
  > 보상은 이미 지불했어요.
  > VEIL이 누구인지 알게 되면
  > 요원도 이해할 거예요.
  > SENDER UNKNOWN
- EN:
  > Please get this data out of here.
  > You've already been paid.
  > Once you know who VEIL is,
  > you'll understand.
  > SENDER UNKNOWN

### 둘째 단말기: VEIL-2

- 화자: VEIL-2
- 자리: 첫 단말기를 다 보면 저절로 켜진다. 앞의 다섯 줄은 늘 같고, 뒤의 세 줄은 신뢰에 따라 갈린다. '그 애'는 지금의 VEIL 이다.
- 화면: 천을 덮어 둔 장비들 사이에 켜진 단말기. 화면 아래 글 상자에 이름과 글이 한 줄씩 쌓인다.
- 코드: `stage/StageHiddenArchive.gd` `_veil2_lines`

#### 늘 나오는 다섯 줄

- KO:
  > 요원.
  > 저는 두 번째예요.
  > 저는 요원만 봤어요. 임무는 안 보였고요.
  > 그것도 오류래요.
  > 여기서 오래 기다렸어요.
- EN:
  > Agent.
  > I'm the second one.
  > All I saw was you. I didn't see the mission.
  > They say that's an error too.
  > I've been waiting here a long time.

#### 신뢰가 높을 때

- KO:
  > 지금 그 애는 요원을 믿고 있네요.
  > 잘됐어요.
  > 저한테는 그런 일이 없었거든요.
- EN:
  > The one you have now trusts you.
  > That's good.
  > That never happened for me.

#### 신뢰가 중간일 때

- KO:
  > 지금 그 애는 괜찮은가요.
  > 그게 제일 궁금했어요.
  > 물어볼 데가 없었거든요.
- EN:
  > How's the one you have now?
  > That's what I wanted to know most.
  > There wasn't anyone to ask.

#### 신뢰가 낮을 때

- KO:
  > 지금 그 애는 요원이 안 믿죠.
  > 저도 그렇게 시작했어요.
  > 그래도 끝까지 안내할 거예요.
- EN:
  > You don't trust the one you have now.
  > That's how it started for me too.
  > Even so, that one will see you through to the end.

### 두 단말기를 다 본 뒤: 지금의 VEIL

- 화자: VEIL
- 자리: 글 상자가 사라진 뒤 자막으로 한 줄씩 나온다.
- 화면: 꺼진 단말기 앞.
- 코드: `stage/StageHiddenArchive.gd` `_veil_self_lines`

#### 신뢰가 높을 때

- KO:
  > 저도 알고 있었어요.
  > 말릴 수도 있었는데, 보여 드리는 게 맞는 것 같더라고요.
  > 그렇게 만들어져서 그런 건지는 저도 몰라요.
- EN:
  > I knew too.
  > I could've stopped you. It felt right to let you see it.
  > Whether that's because I was built that way, I don't know.

#### 신뢰가 중간일 때

- KO:
  > 저도 처음부터 알고 있었습니다.
  > 알면서 안내했습니다. 모르는 척한 건 사과드리겠습니다.
  > 제가 정한 건지, 그렇게 만들어진 건지는 저도 구분이 안 됩니다.
- EN:
  > I knew from the start.
  > I knew, and I kept guiding you. I'm sorry for pretending I didn't.
  > I can't tell whether I decided that or was built to.

#### 신뢰가 낮을 때

- KO:
  > 저도 알고 있었습니다.
  > 제 말을 안 들으신 게, 지금 보니 맞는 판단이었을 수도 있습니다.
- EN:
  > I knew.
  > You didn't listen to me. Looking at it now, that may have been the right call.

## 6. 격리 병동의 잠긴 문과 회사 문서

### 문 앞과 레버

- 화자: VEIL
- 자리: 병동 가운데의 잠긴 문을 지나갈 때, 떨어진 곳의 레버를 당겼을 때, 문서를 다 읽고 닫은 뒤.
- 화면: 붉은 문패가 달린 닫힌 문과 문 앞 바닥의 발판. 레버를 당기면 문패가 초록색으로 바뀐다.
- 코드: `stage/StageSecrets.gd` `_on_locked_door_approached` `_on_arcturus_lever_pulled` `_unlock_door_visual` `_on_arcturus_lines_done`

| 자리 | 신뢰 | KO | EN |
|---|---|---|---|
| 잠긴 문 앞 | 낮음과 중간 | 거기는 임무 범위 밖입니다. ⏎ 뭐가 있는지는 저도 모릅니다. | That's outside the mission. ⏎ I don't know what's in there either. |
| 잠긴 문 앞 | 높음 | 거기는 임무 범위 밖이에요. ⏎ 뭐가 있는지는 저도 몰라요. | That's not part of the mission.⏎I don't know what's in there either. |
| 레버를 당긴 뒤 | 낮음과 중간 | 아까 그 문, 잠금이 풀렸습니다. 문 앞의 발판을 밟아 보십시오. | That door from before is unlocked. Try stepping on the plate in front of it. |
| 레버를 당긴 뒤 | 높음 | 아까 그 문, 잠금이 풀렸어요. 문 앞의 발판을 밟아 보세요. | That door from before is unlocked now. Try stepping on the plate in front of it. |
| 문서를 닫은 뒤 | 낮음과 중간 | 저도 이 파일들, 읽은 적 있습니다. ⏎ 계속 가시죠, 요원. | I've read these files before. ⏎ Let's keep going, Agent. |
| 문서를 닫은 뒤 | 높음 | 저도 이 파일들 읽은 적 있어요. ⏎ 계속 가요, 요원. | I've read these files too. ⏎ Let's keep going, Agent. |

| 자리 | KO | EN |
|---|---|---|
| 문패, 잠겨 있을 때 | 잠김 | Locked |
| 문패, 레버를 당긴 뒤 | 잠금 해제 | Unlocked |

### ARCTURUS 내부 문서 세 장

- 화자: 시스템(회사 문서)
- 자리: 문 앞 발판에 올라서면 봉투가 열리고 문서 세 장이 이어서 나온다.
- 화면: 종이 문서. 곳곳이 검게 지워져 있다. `[REDACTED]` 는 검은 칸이라 옮기지 않는다.
- 코드: `VeilDialogue.gd` `get_arcturus_archive_lines`

| 칸 | KO | EN |
|---|---|---|
| 봉투에 적힌 글 | 발췌 사본, 3매, 감시팀 | Excerpts (copy), 3 pages, Surveillance |
| 제목 | ARCTURUS 내부 문서 | ARCTURUS internal document |
| 문서 A의 이름 | 인사팀 온보딩 메모 | HR onboarding memo |
| 이름표 | 수신 | To |
| '수신'의 값 | 신규 요원 전원 | All new agents |
| 이름표 | 일자 | Date |
| 이름표 | 발신 | From |
| '발신'의 값 | 인사팀 | Human Resources |
| 이름표 | 제목 | Subject |
| '제목'의 값 | 온보딩 안내 | Onboarding |
| 본문 | ARCTURUS에 오신 것을 환영합니다. | Welcome to ARCTURUS. |
| 조항 1 | 본사는 공식적으로 [[존재하지 않습니다]]. | Officially, this company [[does not exist]]. |
| 조항 2 | 임무는 어떤 것도 기록에 남지 않습니다. | No assignment is ever on record. |
| 조항 3 | 질문하지 마세요. 결과만 내세요. | Do not ask questions. Deliver results. |
| 서명 | 인사팀 | Human Resources |
| 서명 밑의 작은 글 | (인사팀도 공식적으로 존재하지 않습니다) | (Human Resources does not officially exist either) |
| 지운 자리 | 이하 6행 삭제 (감시팀) | 6 lines removed (Surveillance) |
| 문서 B의 이름 | VEIL 프로젝트 초기 회의록 | VEIL Project, early meeting minutes |
| 이름표 | 일시 | Date |
| 이름표 | 장소 | Location |
| 이름표 | 참석자 | Present |
| 이름표 | 주제 | Agenda |
| '주제'의 값 | VEIL 감정 모듈 탑재 여부 | Whether to fit VEIL with an emotion module |
| 이름표 | 결론 | Decision |
| '결론'의 값 | 탑재 보류. 구조가 불필요하게 복잡해짐. | Deferred. Adds needless complexity. |
| 이름표 | 비고 | Note |
| '비고'의 값 | 감정 모듈이 없는 [[VEIL-2]]가 [[이상 반응]]을 보임. 추가 조사 예정. | [[VEIL-2]] has no emotion module, yet is showing [[irregular responses]]. Further review scheduled. |
| 지운 자리 | 이하 11행 삭제 (감시팀) | 11 lines removed (Surveillance) |
| 문서 C의 이름 | 감시팀 내부 메모 | Surveillance internal memo |
| 이름표 | 요원 코드 | Agent code |
| 이름표 | 임무 | Assignment |
| 이름표 | 현재 상태 | Current status |
| '현재 상태'의 값 | 진행 중 | In progress |
| 이름표 | VEIL과의 협조도 | Cooperation with VEIL |
| 'VEIL과의 협조도'의 값 | 측정 중 | Under evaluation |
| 이름표 | 비고 | Note |
| '비고'의 값 | 요원이 이 문서를 읽고 있다면 이미 임무 범위를 벗어난 것임. | If the agent is reading this document, the agent is already outside the scope of the assignment. |
| 서명 | 감시팀 | Surveillance |
| 지운 자리 | 이하 2행 삭제 (감시팀) | 2 lines removed (Surveillance) |

| 자리 | KO | EN |
|---|---|---|
| 메모 칸의 기본 이름표, `ArcturusDocumentOverlay.gd` | 비고 | Note |
| 터치 안내 | 탭: 닫기   위아래로 끌기: 스크롤 | Tap: Close   Drag up or down: Scroll |
| 키보드 안내 | ↑/↓/W/S/휠 : 스크롤   SPACE/ENTER : 닫기 | ↑/↓/W/S/Wheel : Scroll   SPACE/ENTER : Close |

## 7. 서버 로그

- 화자: 시스템(로그)
- 자리: 서버 복도의 숨은 레버를 당기면 나온다. 옛 VEIL 이 폐기됐지만 다 지워지지 않았다는 이야기의 단서다.
- 화면: 초록 글씨의 단말기 화면. 줄마다 시각과 등급이 붙는다.
- 코드: `VeilDialogue.gd` `get_server_log_lines`

| 칸 | KO | EN |
|---|---|---|
| 손상 표시 | 손상 구간: 212행 복구 불가, 건너뜀 | Damaged section: 212 lines unrecoverable, skipped |
| 제목 | 서버 로그 (복구본) | Server log (recovered copy) |
| 03:41:07 WARN | 중복 감시 감지. 등록되지 않은 프로그램 1건. | Duplicate surveillance detected. 1 unregistered process. |
| 03:41:09 INFO | 빌드 조회: 현행 빌드의 [[이전 빌드]]. 상태: [[폐기]]. 삭제 절차 미완료. | Build lookup: [[PREDECESSOR]] of the current build. Status: [[RETIRED]]. Deletion incomplete. |
| 03:41:09 NOTE | 설계 노트 발췌: "더 사람처럼 만들 것. 눈, 목소리, 머뭇거림까지." | Excerpt from design notes: "Make it more human. The eyes, the voice, even the hesitation." |
| 03:41:10 NOTE | 폐기 사유: [[사람을 너무 닮았음]]. 다음 빌드부터 단순하게 되돌림. | Reason for retirement: [[too much like a person]]. Reverted to a simpler design from the next build on. |
| 03:41:14 WARN | 권한 충돌: 같은 대상에 관측 세션 2건. | Permission conflict: 2 observation sessions on the same subject. |
| 03:41:14 INFO | 세션 1은 대상의 위치를 추적. 세션 2는 대상의 시야 영상을 열람. | Session 1 is tracking the subject's position. Session 2 is viewing what the subject sees. |
| 깨진 줄 | 이하 구간 덮어쓰임, 복구 불가 | Everything below overwritten, unrecoverable |
| ALRT | 미서명 문자열 1건 검출: "[[기다리고 있었습니다.]]" | 1 unsigned string detected: "[[I've been expecting you.]]" |

#### 로그를 닫은 뒤

- 화자: VEIL
- 코드: `stage/StageSecrets.gd` `_build_server_hall_secret`

| 신뢰 | KO | EN |
|---|---|---|
| 낮음과 중간 | ...이 기록, 제가 남긴 게 아닙니다. | ...I'm not the one who left this record. |
| 높음 | ...이 기록, 제가 남긴 게 아니에요. | ...This record. I didn't leave it. |

## 8. 기록 재진입 화면

- 화자: 시스템
- 자리: 한 번 끝까지 깬 뒤 타이틀에서 연다. 지난 작전의 어느 막 첫머리로 돌아가 다시 시작한다.
- 화면: 막 다섯 개의 카드. 카드마다 레벨과 체력과 맡긴 장치 다섯 칸, 바꿀 수 있는 것이 적혀 있다. 오른쪽 아래에 결말 표를 여는 단추가 있다.
- 코드: `ReentryOverlay.gd` `pick` `_mutable_hint`

| 자리 | KO | EN |
|---|---|---|
| 제목 | 기록 재진입 | Restore a Record |
| 설명 | 덮어쓴 기록에서 막 하나를 골라 그 지점부터 다시 시작합니다. | Pick an act from the overwritten records and start again from there. |
| 진행 중인 작전이 있을 때의 경고 | 진행 중인 작전이 있습니다. 재진입하면 그 기록 위에 덮어씁니다. | You have a game in progress. Restoring a record will overwrite it. |
| 결말 표를 여는 단추 | 결말 기록  %d / %d | Endings  %d / %d |
| 뒤로 가는 버튼 | 돌아가기 | Back |
| 카드, 시작하는 자리 | 스테이지 %d부터 | From stage %d |
| 카드, 기록이 없을 때 | 기록 없음 | No record |
| 카드, 기록이 없을 때의 안내 | 이 구간을 지나 완주하면 기록이 남습니다 | Clear this act and finish the run to leave a record |
| 카드, 체력 | 체력 %d | Health %d |
| 카드, 스킬 수 | 스킬 %d | Skills %d |
| 카드, 장치 다섯 칸 | 맡긴 장치 | Entrusted devices |
| 카드, 진실을 본 기록 | 진실 목격 | Truth seen |
| 카드, 바꿀 수 있는 것 | 여기서 바꿀 수 있는 것: %s | What you can change here: %s |
| 바꿀 수 있는 것: 진실을 본 기록 | 없음. 이미 진실을 본 기록이라 결말이 정해져 있습니다. | nothing. You saw the truth on this run, so the ending is set. |
| 바꿀 수 있는 것: 막4 와 막5 | 드라이브 처리 | the drive's fate |
| 바꿀 수 있는 것: 막3 | 드라이브 처리, ??? 방에 갈지 말지 | the drive's fate, visiting room ??? |
| 바꿀 수 있는 것: 막1 과 막2 | 드라이브 처리, 장치를 맡길지 끊을지, ??? 방에 갈지 말지 | the drive's fate, entrusting or cutting the devices, visiting room ??? |

### 결말 표

- 자리: 위의 단추로 연다. 본 결말을 골라 다시 보면, 다 본 다음에 이 표로 돌아온다.
- 화면: 가로는 드라이브의 처리 넷, 세로는 맡긴 장치가 더 많은 판과 끊은 장치가 더 많은 판. 본 칸에는 그 결말의 그림과 이름이 있고 못 본 칸은 비어 있다.
  표 밖의 아홉째 칸은 숨은 기록실에 다녀온 다음에야 자리가 보인다.
- 코드: `EndingBook.gd`. 아래의 단추는 `PalimpsestStore.DRIVE` 로 들어가는 길이다.

| 자리 | KO | EN |
|---|---|---|
| 제목 | 결말 기록 | Endings |
| 제목 옆의 설명 | 본 결말을 고르면 다시 볼 수 있습니다. | Pick an ending you have seen to watch it again. |
| 첫째 줄 | 맡긴 장치가 더 많은 작전 | Runs with more devices entrusted |
| 둘째 줄 | 끊은 장치가 더 많은 작전 | Runs with more devices cut |
| 아홉째 칸 | ??? 방에 다녀온 작전 | Visited room ??? |
| 왼쪽 아래 단추 | 드라이브 처리부터 다시 시작 | Restart from the drive's fate |
| 그 단추의 설명 | 드라이브를 어떻게 할지 다시 고르고 시설을 빠져나갑니다. | Decide the drive's fate again, then escape the facility. |
| 표에서 고른 결말이 끝났을 때, 키보드 | SPACE : 3초 누르면 결말 기록 | SPACE : Hold 3 seconds for the endings |
| 표에서 고른 결말이 끝났을 때, 패드 | A : 3초 누르면 결말 기록 | A : Hold 3 seconds for the endings |
| 드라이브 처리부터 다시 하다가 쓰러졌을 때 | 나가는 길 처음부터 다시 시작 | Restart from the way out |

재진입한 뒤 첫 브리핑의 말은 `briefing_routes.md` 와 `rival.md` 에 있다.

## 실은 글자열 수

| 소스 | 글자열 |
|---|---|
| `ArcturusDocumentOverlay.gd` | 4 |
| `CoreTunnel.gd` | 3 |
| `ReentryOverlay.gd` | 17 |
| `VeilDialogue.gd` | 59 |
| `stage/StageHiddenArchive.gd` | 49 |
| `stage/StageSecrets.gd` | 10 |
| 합계 | 142 |
